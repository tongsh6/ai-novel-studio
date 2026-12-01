defmodule NovelCommon.Contracts.ToolOutputContractTest do
  use ExUnit.Case, async: true

  alias NovelCommon.Contracts.CreativeItemAttributes
  alias NovelCommon.Contracts.CreativeSelfReport
  alias NovelCommon.Contracts.ToolArgumentSchema
  alias NovelCommon.Contracts.ToolOutputContract

  test "FactInventory 已有内部 skeleton 槽保留，不因此授权普通创作 schema" do
    assert {:ok, [item]} =
             ToolOutputContract.validate_creative_items([
               %{
                 artifact_type: "work_skeleton_suggestion",
                 item_id: "skeleton-target",
                 title: "目标体量",
                 body: "建议十万字。",
                 skeleton_field: "target_length",
                 skeleton_value: 100_000
               }
             ])

    assert item.skeleton_field == "target_length"
    assert item.skeleton_value == 100_000
  end

  test "内部候选章引用与应用生成溯源通过共同校验时原样保留" do
    raw = %{
      "item_id" => "outline-existing",
      "title" => " 旧章 Ω ",
      "body" => " \r\n章功能定位：推进章。\n\t",
      "rationale" => "保留旧章身份。",
      "chapter_ref" => "chapter:11111111-1111-1111-1111-111111111111",
      "provider_call_ref" => "provider_call:application-owned"
    }

    assert {:ok, [item]} = ToolOutputContract.validate_creative_items([raw])
    assert Map.get(item, :chapter_ref) == "chapter:11111111-1111-1111-1111-111111111111"
    assert item.provider_call_ref == "provider_call:application-owned"
    assert item.title == " 旧章 Ω "
    assert item.body == " \r\n章功能定位：推进章。\n\t"
    assert item.rationale == "保留旧章身份。"
  end

  test "内部候选非法章引用拒绝，不能通过重建静默丢弃" do
    assert {:error, %{code: "invalid_chapter_ref"}} =
             ToolOutputContract.validate_creative_items([
               %{
                 item_id: "outline-invalid",
                 title: "旧章",
                 body: "章功能定位：推进章。",
                 chapter_ref: "chapter:not-a-uuid"
               }
             ])
  end

  @tag :source_interval_mapping
  test "区间映射保留原始 ID 顺序与正文，不猜测或修复绑定" do
    body = " \r\n锚句保持。\n\n第二个自然段。\t\r\n"
    ids = [" seg_10_hash ", "seg_2_hash"]
    raw = %{"item_id" => "interval", "title" => "修订", "body" => body}

    assert {:ok, [plain]} = ToolOutputContract.validate_creative_items([raw])
    refute Map.has_key?(plain, :target_segment_ids)

    assert {:ok, [mapped]} =
             ToolOutputContract.validate_creative_items([
               Map.put(raw, "target_segment_ids", ids)
             ])

    assert Map.get(mapped, :target_segment_ids) == ids
    assert mapped.body == body
  end

  @tag :source_interval_mapping
  test "区间映射的非法形状或重复 ID 整体拒绝，不丢字段后接受" do
    item = %{item_id: "interval", title: "修订", body: "保留正文。"}

    invalid = [
      nil,
      [],
      "seg_1_hash",
      [""],
      [" \t"],
      [1],
      [:segment],
      [%{}],
      ["seg_1_hash", "seg_1_hash"]
    ]

    for ids <- invalid do
      assert {:error, %{code: code}} =
               ToolOutputContract.validate_creative_items([
                 Map.put(item, :target_segment_ids, ids)
               ])

      assert is_binary(code)
    end
  end

  @tag :source_interval_mapping
  test "同一主项列表的重复 item_id 继续由既有唯一性契约拒绝" do
    assert {:error, %{code: "duplicate_item_id"}} =
             ToolOutputContract.validate_unique_item_ids(
               [%{item_id: "same"}, %{item_id: "same"}],
               []
             )
  end

  @tag :source_interval_mapping
  test "现役创作目录声明 v2 输出，prose 输入职责仍为 v1" do
    for tool <- ~w(world_building character_design character_evolution plot_outline prose_writing) do
      entry = NovelCommon.CapabilityRegistry.get(tool)
      assert entry.output_contract_ref == "tentative_artifact_v2"
      assert entry.tool_version == "1.0.0"
    end

    assert NovelCommon.CapabilityRegistry.get("prose_writing").input_contract_ref ==
             "prose_writing_v1"
  end

  test "validates prose companion artifacts and preserves existing seed semantics" do
    assert {:ok,
            [
              %{
                artifact_type: :character_seed,
                item_id: "char-new",
                title: "岑雾",
                body: "新登场的巡夜人",
                rationale: "正文中首次出场",
                narrative_role: "SUPPORTING"
              },
              %{
                artifact_type: :constraint_seed,
                item_id: "constraint-night",
                title: "夜间约束",
                body: "日落后不得点灯",
                rationale: "作者明确要求"
              }
            ]} =
             ToolOutputContract.validate_prose_companion_artifacts([
               %{
                 "artifact_type" => "character_seed",
                 "item_id" => "char-new",
                 "title" => "岑雾",
                 "body" => "新登场的巡夜人",
                 "rationale" => "正文中首次出场",
                 "narrative_role" => "SUPPORTING"
               },
               %{
                 "artifact_type" => "constraint_seed",
                 "item_id" => "constraint-night",
                 "title" => "夜间约束",
                 "body" => "日落后不得点灯",
                 "rationale" => "作者明确要求"
               }
             ])

    assert {:error, %{code: "invalid_companion_artifact"}} =
             ToolOutputContract.validate_prose_companion_artifacts([
               %{
                 artifact_type: "style_rule_seed",
                 item_id: "style",
                 title: "风格",
                 body: "短句",
                 rationale: nil
               }
             ])
  end

  test "rejects duplicate item ids across prose and companions" do
    primary = [%{item_id: "same"}]
    companions = [%{item_id: "same", artifact_type: :world_rule_seed}]

    assert {:error, %{code: "duplicate_item_id"}} =
             ToolOutputContract.validate_unique_item_ids(primary, companions)
  end

  test "accepts explicit archive artifact types" do
    assert {:ok, :foreshadowing_seed} =
             ToolOutputContract.normalize_artifact_type("foreshadowing_seed")

    assert {:ok, :world_rule_seed} =
             ToolOutputContract.normalize_artifact_type(:world_rule_seed)

    assert {:ok, :style_rule_seed} =
             ToolOutputContract.normalize_artifact_type("style_rule_seed")

    assert {:ok, :constraint_seed} =
             ToolOutputContract.normalize_artifact_type(:constraint_seed)
  end

  test "normalizes creative output self report as non-authoritative signal" do
    assert {:ok,
            %{
              assumptions: ["按章计划处理"],
              intended_reader_effect: "紧张、期待",
              used_context_refs: ["reader_effect_brief", "target_structure"],
              risk_flags: ["章尾钩子需作者确认"],
              quality_action: :confirm
            }} =
             CreativeSelfReport.normalize_creative_self_report(%{
               "assumptions" => ["按章计划处理", ""],
               "intended_reader_effect" => " 紧张、期待 ",
               "used_context_refs" => ["reader_effect_brief", "target_structure"],
               "risk_flags" => ["章尾钩子需作者确认"]
             })
  end

  test "drops empty or invalid self report" do
    assert {:ok, nil} = CreativeSelfReport.normalize_creative_self_report(%{})
    assert {:ok, nil} = CreativeSelfReport.normalize_creative_self_report("not-a-map")
  end

  test "引用声明的坏形状整体拒绝，合法引用不裁剪或丢项" do
    for refs <- [
          nil,
          false,
          7,
          "chapter:one",
          %{"ref" => "chapter:one"},
          ["chapter:one", nil],
          ["chapter:one", 7],
          ["chapter:one", ""],
          ["chapter:one", "  "]
        ] do
      assert {:error, %{code: "invalid_used_context_refs"}} =
               CreativeSelfReport.normalize_creative_self_report(%{"used_context_refs" => refs})
    end

    assert {:ok, %{used_context_refs: [" chapter:one ", "chapter:one"]}} =
             CreativeSelfReport.normalize_creative_self_report(%{
               used_context_refs: [" chapter:one ", "chapter:one"]
             })

    assert {:ok, %{used_context_refs: []}} =
             CreativeSelfReport.normalize_creative_self_report(%{used_context_refs: []})

    assert {:ok, %{used_context_refs: nil, assumptions: ["候选假设"]}} =
             CreativeSelfReport.normalize_creative_self_report(%{assumptions: ["候选假设"]})
  end

  test "候选说明使用作者语言契约；正文不套用说明校验且逐字保留" do
    body = "铭牌上刻着 chapter:story-object。\n原文不改。"
    item = %{item_id: "prose", title: "铭牌", body: body, rationale: "保留迟疑。\n让动作承接对白。"}

    assert {:ok, [^item]} = ToolOutputContract.validate_creative_items([item])

    assert {:error, %{code: "author_visible_narrative_invalid"}} =
             ToolOutputContract.validate_creative_items([
               %{item | rationale: "采用 chapter:internal-target 的材料。"}
             ])

    for rationale <- [false, 7, %{}, []] do
      assert {:error, %{code: "invalid_item_field"}} =
               ToolOutputContract.validate_creative_items([%{item | rationale: rationale}])
    end

    assert {:ok, [%{rationale: nil}]} =
             ToolOutputContract.validate_creative_items([Map.delete(item, :rationale)])

    assert {:error, %{code: "author_visible_narrative_invalid"}} =
             ToolOutputContract.validate_prose_companion_artifacts([
               item
               |> Map.put(:artifact_type, "character_seed")
               |> Map.put(:rationale, "来自 character:private-source。")
             ])
  end

  test "maps risk flags to quality actions" do
    assert CreativeSelfReport.self_report_quality_action([]) == :proceed
    assert CreativeSelfReport.self_report_quality_action(["节奏偏弱"]) == :warn
    assert CreativeSelfReport.self_report_quality_action(["需要作者确认主线承诺"]) == :confirm
    assert CreativeSelfReport.self_report_quality_action(["严重冲突，禁止采纳"]) == :block
  end

  describe "narrative_role 流转（AU-09 角色类型/主角语义）" do
    test "保留合法 canonical 叙事角色到 item" do
      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{item_id: "i1", title: "林烬", body: "稽查官", narrative_role: "PROTAGONIST"}
               ])

      assert item.narrative_role == "PROTAGONIST"
    end

    test "把中文角色类型同义词归一化到枚举" do
      assert CreativeItemAttributes.normalize(%{narrative_role: "主角"}) == %{
               narrative_role: "PROTAGONIST"
             }

      assert CreativeItemAttributes.normalize(%{narrative_role: "反派"}) == %{
               narrative_role: "ANTAGONIST"
             }

      assert CreativeItemAttributes.normalize(%{narrative_role: "配角"}) == %{
               narrative_role: "SUPPORTING"
             }

      assert CreativeItemAttributes.normalize(%{narrative_role: "群像视角"}) == %{
               narrative_role: "ENSEMBLE_POV"
             }

      assert CreativeItemAttributes.normalize(%{narrative_role: "protagonist"}) == %{
               narrative_role: "PROTAGONIST"
             }
    end

    test "无法识别的叙事角色与缺省时为 nil，不写入 item" do
      assert CreativeItemAttributes.normalize(%{narrative_role: "不知道"}) == %{}
      assert CreativeItemAttributes.normalize(%{narrative_role: nil}) == %{}

      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{item_id: "i2", title: "无名", body: "身份不明"}
               ])

      refute Map.has_key?(item, :narrative_role)
    end

    # AU12 CP2 角色主体输入面：role/aliases 是重建式白名单的显式 opt-in 键——
    # 不加白名单模型输出会被静默丢弃（narrative_role 同先例）。
    test "role/aliases 收敛后保留到 item；空壳与非法形状整键丢弃" do
      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{
                   item_id: "i1",
                   title: "云栖",
                   body: "关键配角",
                   role: "  旧机房维护者 ",
                   aliases: ["栖姐", " 栖姐 ", "", 42, "云姨"]
                 }
               ])

      assert item.role == "旧机房维护者"
      assert item.aliases == ["栖姐", "云姨"]

      assert {:ok, [bare]} =
               ToolOutputContract.validate_creative_items([
                 %{item_id: "i2", title: "无名", body: "身份不明", role: "  ", aliases: ["", 1]}
               ])

      refute Map.has_key?(bare, :role)
      refute Map.has_key?(bare, :aliases)
    end

    # VS00F 刀④：伏笔预期回收槽——预期归伏笔自己，不合法整键丢弃（机器不发明预期）。
    test "planned_reveal 收敛为 kind/seq 结构；whole_book 不带 seq；不合法丢弃" do
      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{
                   item_id: "f1",
                   title: "矿区旧账",
                   body: "编号伏笔",
                   planned_reveal: %{"kind" => "Volume", "seq" => "3"}
                 }
               ])

      assert item.planned_reveal == %{"kind" => "volume", "seq" => 3}

      assert {:ok, [whole]} =
               ToolOutputContract.validate_creative_items([
                 %{
                   item_id: "f2",
                   title: "身世之谜",
                   body: "贯穿全书",
                   planned_reveal: %{"kind" => "whole_book"}
                 }
               ])

      assert whole.planned_reveal == %{"kind" => "whole_book"}

      for bad <- [
            %{"kind" => "chapter"},
            %{"kind" => "sometime", "seq" => 3},
            %{"seq" => 5},
            "第三卷"
          ] do
        assert {:ok, [dropped]} =
                 ToolOutputContract.validate_creative_items([
                   %{item_id: "f3", title: "x", body: "y", planned_reveal: bad}
                 ])

        refute Map.has_key?(dropped, :planned_reveal)
      end
    end

    # VS00F 刀④ CP3：回收提案槽——resolution_target 必须锚定账面引用，防臆造。
    test "resolution_target/resolved_at_seq 收敛；非 foreshadow_ 引用整键丢弃" do
      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{
                   item_id: "r1",
                   title: "矿区旧账",
                   body: "第7章已兑现",
                   resolution_target: " foreshadow_abc ",
                   resolved_at_seq: "7"
                 }
               ])

      assert item.resolution_target == "foreshadow_abc"
      assert item.resolved_at_seq == 7

      assert {:ok, [bad]} =
               ToolOutputContract.validate_creative_items([
                 %{item_id: "r2", title: "x", body: "y", resolution_target: "memory_item:1"}
               ])

      refute Map.has_key?(bad, :resolution_target)
    end

    test "memory_subtype 仅保留 canonical 角色 MemoryType 子集（D3）" do
      for subtype <- ["RELATIONSHIP", "CURRENT_STATE", "CHARACTER_PROFILE"] do
        assert CreativeItemAttributes.normalize(%{memory_subtype: subtype}) == %{
                 memory_subtype: subtype
               }
      end

      for invalid <- ["relationship", "结盟反目", "当前状态", "黑化", "不知道", nil] do
        assert CreativeItemAttributes.normalize(%{memory_subtype: invalid}) == %{}
      end

      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{
                   item_id: "evo1",
                   title: "林烬：演化",
                   body: "黑化转向",
                   memory_subtype: "CHARACTER_PROFILE"
                 }
               ])

      assert item.memory_subtype == "CHARACTER_PROFILE"
    end

    test "narrative_role 不影响 I1（title/body/rationale）契约校验" do
      assert {:ok, [item]} =
               ToolOutputContract.validate_creative_items([
                 %{
                   item_id: "i3",
                   title: "苏晚",
                   body: "并列视角主角",
                   rationale: "群像结构",
                   narrative_role: "乱填"
                 }
               ])

      assert item.title == "苏晚"
      assert item.body == "并列视角主角"
      assert item.rationale == "群像结构"
      refute Map.has_key?(item, :narrative_role)
    end
  end

  @tag :s4_d3
  test "D3 one explicit canonical evolution event is the whole adoption unit" do
    type = :character_evolution_seed

    item = %{
      item_id: "e1",
      title: "林烬的变化",
      body: "  原因与结果。\r\n\t ",
      memory_subtype: "CURRENT_STATE"
    }

    other = %{item | item_id: "e2", memory_subtype: "RELATIONSHIP"}
    companion = %{item_id: "new-role", title: "新角色", body: "新档案", artifact_type: :character_seed}
    schema = ToolOutputContract.creative_output_schema(type, nil)

    for valid <- ["CURRENT_STATE", "RELATIONSHIP", "CHARACTER_PROFILE"] do
      event = %{item | memory_subtype: valid}
      assert ToolArgumentSchema.valid?(%{items: [event]}, schema)
      assert :ok = ToolOutputContract.validate_artifact_shape(type, [event], [], nil)
      assert :ok = ToolOutputContract.validate_adoption_unit(type, [event])
    end

    for invalid <- [
          [],
          [item, other],
          [item, %{item | item_id: "same-type"}],
          [Map.delete(item, :memory_subtype)],
          [%{item | memory_subtype: nil}],
          [%{item | memory_subtype: "relationship"}],
          [%{item | memory_subtype: "世界规则"}]
        ] do
      refute ToolArgumentSchema.valid?(%{items: invalid}, schema)
      assert {:error, _} = ToolOutputContract.validate_artifact_shape(type, invalid, [], nil)
      assert {:error, _} = ToolOutputContract.validate_adoption_unit(type, invalid)
    end

    refute ToolArgumentSchema.valid?(%{items: [item], companion_artifacts: [companion]}, schema)

    assert {:error, _} =
             ToolOutputContract.validate_artifact_shape(type, [item], [companion], nil)

    assert ToolArgumentSchema.valid?(%{items: [item], companion_artifacts: []}, schema)
  end

  @tag :s4_d1
  test "D1 whole chapter schema and receiving shape require exactly one complete item" do
    task = %{
      kind: :revision,
      operation_effect: :revise_candidate,
      scope: %{modification_scope: :whole_chapter}
    }

    body = "  甲。\r\n\r\n乙😀。\t "
    first = %{item_id: "whole-a", title: "完整稿", body: body}
    distinct = %{item_id: "whole-b", title: "另一稿", body: "另一个完整替换稿。"}
    identical = %{first | item_id: "whole-copy"}

    schema = ToolOutputContract.creative_output_schema(:prose_fragment, task)
    assert schema.properties.items.minItems == 1
    assert schema.properties.items.maxItems == 1

    for items <- [[], [first, distinct], [first, identical]] do
      refute ToolArgumentSchema.valid?(%{items: items}, schema)

      assert {:error, _} =
               ToolOutputContract.validate_artifact_shape(:prose_fragment, items, [], task)
    end

    assert ToolArgumentSchema.valid?(%{items: [first]}, schema)
    assert :ok = ToolOutputContract.validate_artifact_shape(:prose_fragment, [first], [], task)
    assert {:ok, [%{body: ^body}]} = ToolOutputContract.validate_creative_items([first])
  end

  @tag :s4_d1
  test "D1 leaves lawful local intervals and non-whole creative units plural" do
    first = %{item_id: "one", title: "第一项", body: "第一项正文。"}
    second = %{item_id: "two", title: "第二项", body: "第二项正文。"}

    local = %{
      kind: :revision,
      operation_effect: :revise_candidate,
      scope: %{modification_scope: :target_segments}
    }

    mapped = [
      Map.put(first, :target_segment_ids, ["s1"]),
      Map.put(second, :target_segment_ids, ["s3"])
    ]

    schema = ToolOutputContract.creative_output_schema(:prose_fragment, local)
    assert ToolArgumentSchema.valid?(%{items: mapped}, schema)
    assert :ok = ToolOutputContract.validate_artifact_shape(:prose_fragment, mapped, [], local)

    for type <- [:prose_fragment, :outline_draft] do
      schema = ToolOutputContract.creative_output_schema(type, nil)
      assert ToolArgumentSchema.valid?(%{items: [first, second]}, schema)
      assert :ok = ToolOutputContract.validate_artifact_shape(type, [first, second], [], nil)
    end
  end

  test "分段计划保留因果字节，拒绝注入正文、非法行数和伴生产物" do
    raw = %{
      "item_id" => "plan-1",
      "title" => " 分段 ",
      "body" => "说明\n",
      "rationale" => " 原因 ",
      "line_break_changes" => [%{"boundary_id" => "break_1_hash", "lines" => 2}]
    }

    assert {:ok, [item]} = ToolOutputContract.validate_creative_items([raw])
    for key <- [:title, :body, :rationale], do: assert(item[key] == raw[to_string(key)])
    assert item.line_break_changes == [%{boundary_id: "break_1_hash", lines: 2}]
    task = %{scope: %{modification_scope: :format_only}}

    assert :ok =
             ToolOutputContract.validate_artifact_shape(:prose_formatting_plan, [item], [], task)

    assert {:error, _} =
             ToolOutputContract.validate_artifact_shape(
               :prose_formatting_plan,
               [item, item],
               [],
               task
             )

    assert {:error, _} =
             ToolOutputContract.validate_artifact_shape(
               :prose_formatting_plan,
               [item],
               [%{}],
               task
             )

    for change <- [
          %{boundary_id: "b", lines: 2, text: "改字"},
          %{boundary_id: "b", lines: 2.0},
          %{boundary_id: "b", lines: 3}
        ] do
      assert {:error, %{code: "invalid_formatting_plan"}} =
               ToolOutputContract.validate_creative_items([
                 Map.put(raw, "line_break_changes", [change])
               ])
    end
  end
end

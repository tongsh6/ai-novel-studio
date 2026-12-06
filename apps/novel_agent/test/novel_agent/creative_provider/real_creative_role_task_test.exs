defmodule NovelAgent.CreativeProvider.RealCreativeRoleTaskTest do
  use ExUnit.Case, async: true

  alias NovelAgent.CreativeProvider.Real
  alias NovelAgent.Provider.Execution
  alias NovelAgent.TestSupport.AuthoringTaskFixtures
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.CreativeRequest
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelTest.TestProviderPrompt

  defp captured_prompt(request) do
    assert {:ok, ir} = Real.request_ir(request)
    assert :ok = RequestIR.validate(ir)
    scope = TestProviderPrompt.scope_content(ir)

    assert scope["authoring_task"] ==
             request.task
             |> AuthoringTask.to_map()
             |> Map.drop(["author_words", "goal_source_ref"])
             |> Jason.encode!()
             |> Jason.decode!()

    assert scope["operation"]["creative_brief"] == request.creative_brief
    assert scope["operation"]["context_text"] == request.context_text
    assert scope["operation"]["revision"] == request.revision
    assert TestProviderPrompt.author_text(ir) == request.task.author_words
    ir
  end

  defp request(tool, artifact_type, task) do
    %CreativeRequest{
      request_id: "req-#{tool}",
      tool_name: tool,
      artifact_type: artifact_type,
      creative_brief: "用户创作简述占位",
      context_text: "上下文占位",
      source_turn_ref: "turn-1",
      source_input_ref: task.source.ref,
      task: task,
      provider_hints: %{}
    }
  end

  defp assert_task_prompt(ir, task, operation_marker) do
    prompt = AuthoringTaskFixtures.prompt_text(ir)
    assert String.split(prompt, AuthoringSemantics.static_block(task)) |> length() == 2
    assert String.split(prompt, "## 创作协作共同规则") |> length() == 2
    assert prompt =~ operation_marker
    assert TestProviderPrompt.author_text(ir) == task.author_words

    assert TestProviderPrompt.scope_content(ir)["authoring_task"]["author_goal"] ==
             task.author_goal

    assert prompt =~ "submit_tentative_artifact"
    refute prompt =~ "只返回 JSON 数组"
    refute prompt =~ "本次你承担创作助手的角色"
    refute prompt =~ "用户创作简述："
    refute Map.has_key?(TestProviderPrompt.scope_content(ir)["authoring_task"], "author_words")
  end

  @tag :s4_d1
  test "D1 N4 whole chapter rejects two complete versions and corrects the original native call" do
    task = AuthoringTaskFixtures.task(:revision)

    task = %{
      task
      | scope: Map.merge(task.scope, %{modification_scope: :whole_chapter, coverage: :complete})
    }

    body = "  新章开头。\r\n\r\n新章结尾。\t "
    item = %{item_id: "complete-one", title: "整章", body: body, rationale: "整章替换"}
    other = %{item | item_id: "complete-two", title: "备选"}
    {:ok, calls} = Agent.start_link(fn -> [] end)

    execution = %Execution{
      result_fn: fn ir ->
        previous = Agent.get_and_update(calls, &{&1, &1 ++ [ir]})
        items = if previous == [], do: [item, other], else: [item]

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "whole-call-#{length(previous) + 1}",
               name: "submit_tentative_artifact",
               arguments: %{items: items}
             }
           ]
         }}
      end
    }

    assert {%{status: :ok, items: [accepted]}, session} =
             Real.generate_with_session(
               request("prose_writing", :prose_fragment, task),
               execution
             )

    assert session.provider_call_count == 2
    assert accepted.body == body
    [first, correction] = Agent.get(calls, & &1)
    [native] = RequestIR.Tools.tool_specs(first)
    assert native.input_schema["properties"]["items"]["maxItems"] == 1
    assert Enum.take(correction.messages, length(first.messages)) == first.messages
    blocks = Enum.flat_map(correction.messages, & &1.blocks)
    rejected = Enum.find(blocks, &(&1.type == "tool_call" and &1.call_id == "whole-call-1"))

    assert Enum.map(RequestIR.json_value(rejected.arguments)["items"], & &1["item_id"]) ==
             ["complete-one", "complete-two"]

    assert Enum.any?(
             blocks,
             &(&1.type == "validation_result" and &1.call_id == "whole-call-1" and
                 &1.status == "failed")
           )
  end

  @tag :source_interval_mapping
  test "目标修订缺映射时闭合原调用并纠错，成功 item 保留映射及正文原字节" do
    task = AuthoringTaskFixtures.task(:revision)
    task = %{task | scope: Map.put(task.scope, :modification_scope, :target_segments)}
    assert {:ok, ^task} = AuthoringSemantics.validate(task)

    body = " \r\n锚句不变。\n\n合并后的叙述。\t\r\n"
    ids = ["seg_1_source", "seg_2_source"]
    item = %{item_id: "merged", title: "修订", body: body, rationale: "保留锚句并压缩重复。"}
    {:ok, calls} = Agent.start_link(fn -> [] end)

    execution = %Execution{
      result_fn: fn ir ->
        previous = Agent.get_and_update(calls, &{&1, &1 ++ [ir]})
        arguments = if previous == [], do: item, else: Map.put(item, :target_segment_ids, ids)

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "interval-call-#{length(previous) + 1}",
               name: "submit_tentative_artifact",
               arguments: %{items: [arguments]}
             }
           ]
         }}
      end
    }

    assert {%{status: :ok, items: [accepted]}, session} =
             Real.generate_with_session(
               request("prose_writing", :prose_fragment, task),
               execution
             )

    assert session.provider_call_count == 2
    assert accepted.body == body
    assert Map.get(accepted, :target_segment_ids) == ids

    [first, correction] = Agent.get(calls, & &1)
    assert Enum.take(correction.messages, length(first.messages)) == first.messages
    blocks = Enum.flat_map(correction.messages, & &1.blocks)
    original = Enum.find(blocks, &(&1.type == "tool_call" and &1.call_id == "interval-call-1"))
    [raw_item] = RequestIR.json_value(original.arguments)["items"]
    assert raw_item["body"] == body
    refute Map.has_key?(raw_item, "target_segment_ids")

    assert Enum.any?(blocks, fn block ->
             block.type == "validation_result" and block.call_id == "interval-call-1" and
               block.status == "failed"
           end)
  end

  @tag :source_interval_mapping
  test "其它范围或产物不声明也不接受目标映射，包括 null" do
    revision = AuthoringTaskFixtures.task(:revision)

    whole = %{
      revision
      | scope:
          Map.merge(revision.scope, %{modification_scope: :whole_chapter, coverage: :complete})
    }

    formatting = %{revision | scope: Map.put(revision.scope, :modification_scope, :format_only)}

    world = %{
      revision
      | scope: Map.put(revision.scope, :modification_scope, :target_segments),
        output_contract: AuthoringTaskFixtures.contract_for(:world_building)
    }

    first_draft = AuthoringTaskFixtures.prose_task()

    first_draft_with_target_marker = %{
      first_draft
      | scope: Map.put(first_draft.scope, :modification_scope, :target_segments)
    }

    cases = [
      {"prose_writing", :prose_fragment, first_draft, %{}},
      {"prose_writing", :prose_fragment, first_draft_with_target_marker, %{}},
      {"prose_writing", :prose_fragment, whole, %{}},
      {"prose_writing", :prose_formatting_plan, formatting,
       %{line_break_changes: [%{boundary_id: "break_1_hash", lines: 1}]}},
      {"world_building", :world_setting, world, %{}}
    ]

    for {tool, type, task, extra} <- cases do
      assert {:ok, ^task} = AuthoringSemantics.validate(task)
      request = request(tool, type, task)
      ir = captured_prompt(request)
      [native] = RequestIR.Tools.tool_specs(ir)
      item_schema = native.input_schema["properties"]["items"]["items"]
      refute Map.has_key?(item_schema["properties"], "target_segment_ids")
      refute "target_segment_ids" in item_schema["required"]
      item = Map.merge(%{item_id: "plain", title: "候选", body: "正文保留。"}, extra)

      generate = fn output_item ->
        execution = %Execution{
          result_fn: fn _ ->
            {:ok,
             %{
               content: "",
               tool_calls: [
                 %{
                   id: "scope-call",
                   name: "submit_tentative_artifact",
                   arguments: %{items: [output_item]}
                 }
               ]
             }}
          end
        }

        Real.generate_with_session(request, execution, max_provider_calls: 1)
      end

      assert {%{status: :ok}, _session} = generate.(item)

      for ids <- [nil, ["seg_1_source"]] do
        assert {%{status: :error}, session} =
                 generate.(Map.put(item, :target_segment_ids, ids))

        assert session.provider_call_count == 1
      end
    end
  end

  @tag :source_interval_mapping
  test "目标正文的伴生设定不能继承正文映射资格" do
    task = AuthoringTaskFixtures.task(:revision)
    task = %{task | scope: Map.put(task.scope, :modification_scope, :target_segments)}

    execution = %Execution{
      result_fn: fn _ ->
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "companion-mapping",
               name: "submit_tentative_artifact",
               arguments: %{
                 items: [
                   %{
                     item_id: "prose",
                     title: "正文",
                     body: "正文。",
                     target_segment_ids: ["seg_1_source"]
                   }
                 ],
                 companion_artifacts: [
                   %{
                     artifact_type: "world_rule_seed",
                     item_id: "rule",
                     title: "规则",
                     body: "日落后熄灯。",
                     target_segment_ids: ["seg_1_source"]
                   }
                 ]
               }
             }
           ]
         }}
      end
    }

    assert {%{status: :error}, session} =
             Real.generate_with_session(
               request("prose_writing", :prose_fragment, task),
               execution,
               max_provider_calls: 1
             )

    assert session.provider_call_count == 1
  end

  test "R05: 只有 observation 元数据与来源引用时不能升为 Base 材料" do
    task =
      AuthoringTaskFixtures.task(:outline, %{
        materials: [%{kind: :observation, ref: "chapter:metadata-only", complete?: true}],
        source_refs: ["scope:lineage-only"]
      })

    ir = captured_prompt(request("plot_outline", :outline_draft, task))
    refute Enum.any?(ir.refs.base_refs, &(&1.ref == "chapter:metadata-only"))
    refute Enum.any?(ir.refs.base_refs, &(&1.ref == "scope:lineage-only"))
    assert ir.refs.observation_refs == []
  end

  test "R05: 卷级目标使用通用大纲规则，卷蓝图与章计划均有独立合法形状" do
    goal = "只规划第一卷的目标冲突和人物弧光，不新建章节。"
    task = AuthoringTaskFixtures.task(:outline, %{author_goal: goal})
    ir = captured_prompt(request("plot_outline", :outline_draft, task))
    rules = Projection.system_text(ir.system)

    assert TestProviderPrompt.scope_content(ir)["authoring_task"]["author_goal"] == goal
    assert rules =~ "卷蓝图"
    assert rules =~ "序号"
    assert rules =~ "章功能定位："
    refute rules =~ "本次你承担章计划助手的角色"
    refute rules =~ ~s(- "title"：章节标题)
    refute rules =~ ~s(- "body"：该章的结构化方向，必须)
  end

  test "大纲、角色设计及修订统一保留实际操作类型和作者材料" do
    for {kind, capability, artifact_type} <- [
          {:outline, "plot_outline", :outline_draft},
          {:character_design, "character_design", :character_seed}
        ],
        operation <- [kind, :revision] do
      task =
        AuthoringTaskFixtures.task(operation, %{
          output_contract: AuthoringTaskFixtures.contract_for(kind),
          preserve: ["未要求修改的内容逐字保留"]
        })

      ir = captured_prompt(request(capability, artifact_type, task))
      scope = TestProviderPrompt.scope_content(ir)
      assert scope["operation"]["capability"] == capability
      assert scope["operation"]["artifact_type"] == Atom.to_string(artifact_type)
      assert scope["authoring_task"]["kind"] == Atom.to_string(operation)
    end
  end

  @tag :s4_d3
  test "D3 invalid event groups and subtypes are rejected on the original native call" do
    task = AuthoringTaskFixtures.task(:character_evolution)
    body = "  右臂重伤，暂不能持剑。\r\n\t "
    event = %{item_id: "injury", title: "林烬：伤势", body: body, memory_subtype: "CURRENT_STATE"}

    relationship = %{
      item_id: "relation",
      title: "关系",
      body: "林烬与苏晚反目。",
      memory_subtype: "RELATIONSHIP"
    }

    companion = %{item_id: "new", title: "新角色", body: "新档案", artifact_type: "character_seed"}

    for invalid <- [
          %{items: [event, relationship]},
          %{items: [Map.delete(event, :memory_subtype)]},
          %{items: [%{event | memory_subtype: nil}]},
          %{items: [%{event | memory_subtype: "关系"}]},
          %{items: [event], companion_artifacts: [companion]}
        ] do
      {:ok, calls} = Agent.start_link(fn -> [] end)

      execution = %Execution{
        result_fn: fn ir ->
          previous = Agent.get_and_update(calls, &{&1, &1 ++ [ir]})
          args = if previous == [], do: invalid, else: %{items: [event]}

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "evolution-#{length(previous) + 1}",
                 name: "submit_tentative_artifact",
                 arguments: args
               }
             ]
           }}
        end
      }

      assert {%{
                status: :ok,
                items: [%{body: ^body, memory_subtype: "CURRENT_STATE"}],
                companion_artifacts: []
              }, session} =
               Real.generate_with_session(
                 request("character_evolution", :character_evolution_seed, task),
                 execution
               )

      assert session.provider_call_count == 2
      [first, corrected] = Agent.get(calls, & &1)
      [native] = RequestIR.Tools.tool_specs(first)
      items_schema = native.input_schema["properties"]["items"]
      assert items_schema["maxItems"] == 1
      assert "memory_subtype" in items_schema["items"]["required"]
      assert Enum.take(corrected.messages, length(first.messages)) == first.messages
      blocks = Enum.flat_map(corrected.messages, & &1.blocks)
      original = Enum.find(blocks, &(&1.type == "tool_call" and &1.call_id == "evolution-1"))
      assert RequestIR.json_value(original.arguments) == RequestIR.json_value(invalid)

      assert Enum.any?(
               blocks,
               &(&1.type == "validation_result" and &1.call_id == "evolution-1" and
                   &1.status == "failed")
             )
    end
  end

  test "角色演化出站工具保留独立事件类型" do
    task = AuthoringTaskFixtures.task(:character_evolution)
    ir = captured_prompt(request("character_evolution", :character_evolution_seed, task))
    scope = TestProviderPrompt.scope_content(ir)
    assert scope["operation"]["capability"] == "character_evolution"
    assert scope["operation"]["artifact_type"] == "character_evolution_seed"
  end

  @tag :r08_world_body
  test "world_building creation keeps default domain guidance without requiring prose columns" do
    for {type, title, dimensions} <- [
          {:world_setting, "世界设定标题", "设定内容 / 适用范围"},
          {:foreshadowing_seed, "伏笔标题", "伏笔线索 / 首次出现位置"},
          {:world_rule_seed, "世界规则标题", "世界规则 / 适用范围"},
          {:style_rule_seed, "风格规则标题", "风格规则 / 适用文本范围"},
          {:constraint_seed, "约束标题", "约束内容 / 适用范围"}
        ] do
      task =
        AuthoringTaskFixtures.task(:world_building, %{
          output_contract:
            AuthoringTaskFixtures.contract_for(:world_building)
            |> Map.put(:artifact_type, type)
        })

      ir = captured_prompt(request("world_building", type, task))
      prompt = AuthoringTaskFixtures.prompt_text(ir)

      assert_task_prompt(ir, task, "本轮为世界观/设定提案")
      assert prompt =~ "本次草稿类型：#{type}"
      assert prompt =~ title
      assert prompt =~ dimensions
      assert prompt =~ "本次你承担小说设定与连续性设计助手的角色"
      refute prompt =~ "逐行包含："
      refute prompt =~ "缺少上下文支撑的字段写“（待定）”"
    end
  end

  @tag :r08_world_body
  test "R08 新建设定的实际请求尊重明确一句正文，单句与来源说明由原接收门保字节" do
    words = "生成一条设定候选，正文只放一句话，不加栏目、不扩写；不要保存。"
    body = "夜航的钟只在满潮时响起一次。"
    rationale = "这句话由助手拟定，供作者决定是否采纳。"
    task = AuthoringTaskFixtures.task(:world_building, %{author_words: words, author_goal: words})
    request = %{request("world_building", :world_setting, task) | creative_brief: words}
    owner = self()

    execution = %Execution{
      result_fn: fn ir ->
        send(owner, {:single_sentence_request, ir})

        {:ok,
         %{
           provider_call_ref: "pcall-world-sentence",
           provider_run_ref: "prun-world-sentence",
           content: "",
           tool_calls: [
             %{
               id: "world-sentence-call",
               name: "submit_tentative_artifact",
               arguments: %{
                 items: [
                   %{item_id: "sentence", title: "夜航钟", body: body, rationale: rationale}
                 ]
               }
             }
           ]
         }}
      end
    }

    assert {%{status: :ok, items: [accepted]}, session} =
             Real.generate_with_session(request, execution, max_provider_calls: 1)

    assert accepted.body == body
    assert accepted.rationale == rationale
    assert session.provider_call_count == 1
    assert_received {:single_sentence_request, actual}
    refute_received {:single_sentence_request, _}
    assert :ok = RequestIR.validate(actual)
    assert TestProviderPrompt.author_text(actual) == words
    scope = TestProviderPrompt.scope_content(actual)
    assert scope["authoring_task"]["kind"] == "world_building"
    assert scope["authoring_task"]["operation_effect"] == "create_candidate"
    assert scope["operation"]["revision"] == nil
    assert scope["operation"]["creative_brief"] == words

    [native] = RequestIR.Tools.tool_specs(actual)
    item_schema = native.input_schema["properties"]["items"]["items"]
    assert item_schema["properties"]["body"] == %{"type" => "string", "minLength" => 1}
    assert item_schema["required"] == ["item_id", "title", "body"]

    instructions = Projection.system_text(actual.system)
    assert instructions =~ "正文形式与范围服从作者明确要求"
    assert instructions =~ "不因默认领域维度补栏目或扩写"
    assert instructions =~ "设定内容 / 适用范围"
    refute instructions =~ "逐行包含："
    refute instructions =~ "缺少上下文支撑的字段写“（待定）”"
  end

  @tag :r08_world_body
  test "R08 合法单句形式不使作者来源 ref 获得 used_context_refs 资格" do
    task =
      AuthoringTaskFixtures.task(:world_building, %{
        author_words: "生成一句设定候选，不加栏目，不保存。",
        author_goal: "生成一句设定候选"
      })

    body = "旧航标只在无人靠岸时亮起。"
    author_ref = task.source.ref

    execution = %Execution{
      result_fn: fn _ir ->
        {:ok,
         %{
           provider_call_ref: "pcall-world-invalid-source",
           provider_run_ref: "prun-world-invalid-source",
           content: "",
           tool_calls: [
             %{
               id: "world-invalid-source",
               name: "submit_tentative_artifact",
               arguments: %{
                 items: [%{item_id: "sentence", title: "旧航标", body: body}],
                 self_report: %{used_context_refs: [author_ref]}
               }
             }
           ]
         }}
      end
    }

    assert {%{status: :error, items: [], errors: [%{code: "used_context_refs_invalid"}]}, session} =
             Real.generate_with_session(
               request("world_building", :world_setting, task),
               execution,
               max_provider_calls: 1
             )

    assert session.provider_call_count == 1
    assert {:ok, []} = RequestIR.pending_call_ids(session.request_ir)
    blocks = Enum.flat_map(session.request_ir.messages, & &1.blocks)
    call = Enum.find(blocks, &(&1.type == "tool_call" and &1.call_id == "world-invalid-source"))
    arguments = RequestIR.json_value(call.arguments)
    assert arguments["items"] |> hd() |> Map.fetch!("body") == body
    assert arguments["self_report"]["used_context_refs"] == [author_ref]

    assert Enum.any?(blocks, fn block ->
             block.type == "validation_result" and block.call_id == "world-invalid-source" and
               block.status == "failed" and block.reason_code == "used_context_refs_invalid"
           end)
  end

  test "unsupported creative tool fails explicitly" do
    request = request("creative_generation", :world_setting, AuthoringTaskFixtures.prose_task())

    execution = %Execution{
      result_fn: fn _ -> flunk("unsupported tool must not call provider") end
    }

    result = Real.generate(request, execution)
    assert result.status == :error
    assert [%{code: "unsupported_creative_tool"}] = result.errors
  end

  test "prose revision uses shared semantics and preserves actual revision material" do
    task = AuthoringTaskFixtures.task(:revision)
    revision = "  finding:original：把结尾改得更简洁。\r\n"
    request = %{request("prose_writing", :prose_fragment, task) | revision: revision}
    ir = captured_prompt(request)
    prompt = AuthoringTaskFixtures.prompt_text(ir)

    assert_task_prompt(ir, task, "本轮为修订")
    assert prompt =~ "本任务实际目标范围的完整替换内容"
    assert prompt =~ "修改依据放 rationale"
    assert TestProviderPrompt.scope_content(ir)["operation"]["revision"] == revision

    for retired <- ["目标段定位", "七成改六成", "不得新增或删除段落/空行", "B28 format_only"] do
      refute prompt =~ retired
    end
  end

  test "不同章级修订范围只消费原任务范围与有序版本" do
    for {modification_scope, author_brief, refs} <- [
          {:format_only, "只调整第一章的换行，不改文字。", ["draft:d1", "draft:d2"]},
          {:whole_chapter, "重写第一章全文，保留原有线索。", ["draft:d1", "draft:d2"]},
          {:target_segments, "把第一章正文第一段改得更紧张，其他段落别动。", ["draft:d1"]}
        ] do
      task =
        AuthoringTaskFixtures.task(:revision, %{
          scope: %{
            refs: refs,
            coverage: :complete,
            target_chapter_ref: "chapter:ch01",
            object_kind: :chapter_prose,
            modification_scope: modification_scope,
            expected_base_versions: Enum.map(refs, &%{ref: &1, version: 2})
          }
        })

      base_request = request("prose_writing", :prose_fragment, task)
      ir = captured_prompt(%{base_request | creative_brief: author_brief})
      scope = TestProviderPrompt.scope_content(ir)
      assert scope["authoring_task"]["scope"]["refs"] == refs

      assert scope["authoring_task"]["scope"]["modification_scope"] ==
               Atom.to_string(modification_scope)

      assert scope["operation"]["creative_brief"] == author_brief
    end
  end
end

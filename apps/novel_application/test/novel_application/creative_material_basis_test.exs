defmodule NovelApplication.CreativeMaterialBasisTest do
  use ExUnit.Case, async: true

  alias NovelApplication.{AgentTools, CreativeMaterialBasis, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelDomain.Outline
  alias NovelPersistence.CreativeMaterialRepo

  test "an existing waiting question does not advertise a delivery confirmation entry" do
    alias NovelApplication.{DeliveryConfirmationTool, QuestionInput}

    assert DeliveryConfirmationTool.offer(%{
             open_questions: [%{"question_ref" => "question:one"}],
             waiting: nil
           }) == nil

    assert DeliveryConfirmationTool.offer(%{
             open_questions: [],
             waiting: %{"question_refs" => ["question:one"], "after_answer" => "continue"}
           }) == nil

    assert DeliveryConfirmationTool.offer(%{
             open_questions: [],
             waiting: nil,
             preview_only: true
           }) == nil

    offered =
      DeliveryConfirmationTool.offer(%{open_questions: [], waiting: nil, preview_only: false})

    assert offered.name == "request_delivery_confirmation"

    # 普通提问不再提供正式确认字段或分支。
    ordinary = QuestionInput.spec(["artifact:first", "artifact:second"], true)
    refute Map.has_key?(ordinary.input_schema["properties"], "confirmation_mode")

    refute Enum.any?(
             ordinary.input_schema["oneOf"],
             &(&1["required"] == [
                 "question",
                 "confirmation_mode",
                 "material_refs",
                 "after_answer"
               ])
           )

    busy = QuestionInput.spec(["artifact:first", "artifact:second"], false)
    refute Map.has_key?(busy.input_schema["properties"], "confirmation_mode")
  end

  test "a single person delivery requests the same confirmation as prose without creating a second artifact" do
    alias NovelApplication.AgentTools
    context = %{work_id: "work", turn_id: "turn"}
    args = %{"changes" => %{"name" => "陈九"}, "used_materials" => []}

    direct =
      AgentTools.execute(
        "propose_new_character",
        Map.put(args, "request_confirmation", false),
        "deliver",
        context
      )

    assert direct.question == nil
    assert direct.observation.content["summary"] =~ "未登记确认题"
    assert direct.artifact["payload"]["name"] == "陈九"

    wanted = Map.merge(args, %{"request_confirmation" => true, "after_answer" => "finish"})
    result = AgentTools.execute("propose_new_character", wanted, "confirm", context)
    ref = "artifact:" <> result.artifact["artifact_id"]
    assert result.observation.status == "ok"
    assert result.question["material_refs"] == [ref]
    refute Map.has_key?(result.question, "confirmation_ref")
    assert result.observation.content["confirmation"] == "registered"
    assert result.observation.content["production_write_performed"] == false

    assert hd(result.question["options"])["candidate_effect"]["target_ref"] ==
             result.artifact["artifact_id"]

    refute Map.has_key?(result.artifact["payload"], "request_confirmation")
    refute Map.has_key?(result.artifact["payload"], "after_answer")

    invalid = AgentTools.execute("propose_new_character", args, "missing-choice", context)
    assert invalid.artifact == nil
    assert invalid.observation.content["error_code"] == "invalid_delivery_confirmation"

    busy =
      AgentTools.execute(
        "propose_new_character",
        wanted,
        "busy",
        Map.put(context, :open_questions, [%{}])
      )

    assert busy.artifact == nil
    assert busy.observation.content["error_code"] == "confirmation_unavailable"
  end

  @run %{
    work_id: "work",
    session_id: "session",
    run_id: "run",
    parent_turn_ref: "turn"
  }

  defp request(reads, tail \\ [], run \\ @run) do
    messages =
      [
        RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
        RequestIR.message(:user, :author, [RequestIR.text_block("续写渡口")], %{
          source_refs: [%{ref: "author_input:turn"}]
        })
      ] ++
        Enum.flat_map(reads, fn {name, args, schema, observation} ->
          call = observation.call_id

          [
            RequestIR.message(:assistant, :model, [
              RequestIR.tool_call_block(name, args, call, schema)
            ]),
            RequestIR.message(:tool, :tool_result, [
              RequestIR.Observation.block(call, observation)
            ])
          ]
        end) ++ tail

    source =
      RequestIR.new(%{
        context_scope: :session,
        run: run,
        system: RequestIR.system_envelope("创作"),
        messages: MessageCoverage.annotate(messages, run),
        tools: AgentTools.specs()
      })

    assert {:ok, selected} = RequestIR.Transcript.select_supply(source)
    {source, selected}
  end

  defp selection(call, ref),
    do: %{"observation_ref" => "observation:" <> call, "source_ref" => ref}

  defp hit(id, title, body, seq) do
    %{
      chapter_id: id,
      chapter_title: title,
      chapter_seq: seq,
      source_hash: :crypto.hash(:sha256, body) |> Base.encode16(case: :lower),
      literal_match_count: 1,
      snippet: body
    }
  end

  test "chapter design links only a supplied source and the same chapter target" do
    alias NovelApplication.{MaterialPage, ChapterWork}
    target = %{"kind" => "opening", "volume_title" => "夜航", "chapter_title" => "空票"}
    design = %{"summary" => "夜渡与抉择", "scene_plans" => [%{"title" => "船头", "turn" => "改变决定"}]}

    value = %{
      "target" => target,
      "design" => design,
      "material_basis" => [],
      "work_id" => "work",
      "source_session_id" => "session"
    }

    ref = "observation:plan"

    observation = %{
      call_id: "plan",
      status: "ok",
      source_refs: [],
      versions: RequestIR.Observation.version_binding("plan", MaterialPage.version(value)),
      content:
        Map.merge(value, %{
          "material_kind" => "chapter_working_design",
          "summary" => "已准备章设计，未交稿。",
          "working_design_ref" => ref
        })
    }

    {_, selected} =
      request([
        {"prepare_chapter_work",
         %{"target" => target, "design" => design, "used_materials" => []}, "propose_outline/v9",
         observation}
      ])

    args = %{"target" => target, "working_design_ref" => ref}
    context = %{work_id: "work", actual_request: selected}
    assert {:ok, plan, []} = ChapterWork.bind(args, %{}, context)
    assert plan["working_design"]["design"] == design
    assert plan["working_design"]["ref"] == ref

    assert {:ok, _, []} =
             ChapterWork.bind(put_in(args, ["target", "chapter_title"], "新章名"), %{}, context)

    assert {:error, :working_design_unavailable} =
             ChapterWork.bind(
               Map.put(args, "target", %{
                 "kind" => "after_chapter",
                 "after_chapter_ref" => "chapter:other",
                 "chapter_title" => "另一章"
               }),
               %{},
               context
             )

    assert {:error, :working_design_unavailable} =
             ChapterWork.bind(
               Map.put(args, "working_design_ref", "observation:unknown"),
               %{},
               context
             )

    assert {:ok, %{}, []} =
             ChapterWork.bind(Map.delete(args, "working_design_ref"), %{}, context)

    assert {:error, :working_design_unavailable} =
             ChapterWork.bind(args, %{}, %{context | work_id: "other"})
  end

  test "a real search observation binds only selected hits and not all material supplied" do
    a = hit("a", "渡口", "雨打船篷。", 1)
    b = hit("b", "客栈", "雨落旧灯。", 2)

    observation =
      AgentTools.search_observation("雨", "search", %{
        hits: [a, b],
        more_chapters: true,
        source_version: "actual-search-version"
      })

    read = {"search_prose", %{"query" => "雨"}, "tools/v1", observation}
    {unsupplied, selected} = request([read])

    assert {:ok, [basis]} =
             CreativeMaterialBasis.bind("work", selected, [selection("search", "chapter:a")])

    assert basis["kind"] == "search_excerpt"
    assert basis["ref"] == "chapter:a"
    assert basis["observation_refs"] == ["observation:search"]
    assert basis["version"] == CreativeMaterialRepo.version("search_excerpt", a)

    refute basis["version"] == CreativeMaterialRepo.version("search_excerpt", b)
    assert {:ok, []} = CreativeMaterialBasis.bind("work", selected, [])

    assert {:error, :creative_material_required} =
             CreativeMaterialBasis.bind("work", unsupplied, [selection("search", "chapter:a")])

    assert {:error, :creative_material_required} =
             CreativeMaterialBasis.bind("other", selected, [selection("search", "chapter:a")])

    assert {:error,
            {:creative_material_required,
             [{0, :source_ref_unavailable}, {1, :observation_unavailable}]}} =
             CreativeMaterialBasis.bind("work", selected, [
               selection("search", "chapter:unknown"),
               selection("guessed", "chapter:a")
             ])

    revoked =
      RequestIR.message(:scope_update, :application, [
        %{
          type: "scope",
          content: %{
            "work_id" => "work",
            "coverage" => %{"observation:search" => %{"status" => "stale"}}
          }
        }
      ])

    {_, stale} = request([read], [revoked])
    assert CreativeMaterialBasis.choices(stale) == %{}

    assert {:error, {:creative_material_required, [{0, :observation_unavailable}]}} =
             CreativeMaterialBasis.bind("work", stale, [selection("search", "chapter:a")])
  end

  test "同一读取换轮、重排保号，同章重读和其他作品或会话不复用" do
    hit = hit("a", "渡口", "伞下落着雨。", 1)

    read = fn query, id ->
      obs =
        AgentTools.search_observation(query, id, %{
          hits: [hit],
          more_chapters: false,
          source_version: "same"
        })

      {"search_prose", %{"query" => query}, "tools/v1", obs}
    end

    a = read.("伞", "umbrella")
    b = read.("雨", "rain")
    {source, request1} = request([a, b])
    {_, request2} = request([b, a])
    choices = CreativeMaterialBasis.choices(request1)
    assert map_size(choices) == 2
    assert Map.keys(choices) == Map.keys(CreativeMaterialBasis.choices(request2))

    assert [key] =
             for(
               {key, %{selection: %{"observation_ref" => "observation:rain"}}} <- choices,
               do: key
             )

    assert {:ok, [%{"kind" => "search_excerpt", "observation_refs" => ["observation:rain"]}]} =
             CreativeMaterialBasis.bind_used("work", request2, [key])

    # 即使原始定位对有效，也不能替代 used_materials 中实际声明的短引用。
    assert {:error, {:creative_material_required, [{0, :unavailable_material}]}} =
             CreativeMaterialBasis.bind_used("work", request1, [choices[key].selection])

    # 下一轮仍实际供应同一次读取。只有当前清单中的短引用可以取材。
    run = %{@run | run_id: "run-2", parent_turn_ref: "turn-2"}

    feedback =
      RequestIR.message(:user, :author, [RequestIR.text_block("保留那场雨。")], %{
        source_refs: [%{ref: "author_input:turn-2"}]
      })

    messages = MessageCoverage.annotate(source.messages ++ [feedback], run)

    assert {:ok, next} =
             RequestIR.Transcript.select_supply(%{source | run: run, messages: messages})

    assert CreativeMaterialBasis.choices(next) == choices

    assert {:ok, [%{"observation_refs" => ["observation:rain"]}]} =
             CreativeMaterialBasis.bind_used("work", next, [key])

    {_, other} = request([b], [], %{@run | session_id: "other"})
    {_, another_book} = request([b], [], %{@run | work_id: "another"})
    {_, reread} = request([read.("雨", "read-again")])

    for invalid <- [other, another_book, reread] do
      assert {:error, {:creative_material_required, [{0, :unavailable_material}]}} =
               CreativeMaterialBasis.bind_used(invalid.run.work_id, invalid, [key])
    end

    assert {:error, {:creative_material_required, [{1, :unavailable_material}]}} =
             CreativeMaterialBasis.bind_used("work", request1, [key, "Mforged"])
  end

  test "a long targeted design is qualified by actual continuous pages, not a directory or a partial page" do
    snapshot = %{
      work_id: "work",
      main_outline: %{"synopsis" => String.duplicate("甲", 6005), "source_ref" => "artifact:a"},
      volumes: [],
      chapters: [],
      scenes: [],
      slots: []
    }

    ref = Outline.main_ref(snapshot)
    args = %{"facet" => "outline", "target_ref" => ref}

    page_read = fn page, call, request_args, selected ->
      page =
        Map.merge(page, %{
          facet: "outline",
          target_ref: request_args["target_ref"],
          work_id: "work"
        })

      assert {:ok, obs} = AgentTools.archive_observation(page, request_args, selected, call)
      {"read_archive", request_args, "read_archive/v12", obs}
    end

    assert {:ok, first} = WorkArchiveService.outline_page(snapshot, ref, 0)
    assert {:ok, last} = WorkArchiveService.outline_page(snapshot, ref, first.next_offset)
    assert {:ok, directory} = WorkArchiveService.outline_page(snapshot, nil, 0)

    r1 = page_read.(first, "first", args, nil)
    {_, partial} = request([r1])
    r2 = page_read.(last, "last", Map.put(args, "offset", first.next_offset), partial)
    rd = page_read.(directory, "directory", %{"facet" => "outline"}, nil)
    assert first.status == "partial"
    assert last.next_offset == nil
    assert first.source_version == last.source_version
    parts = first.facts ++ last.facts

    assert Enum.filter(parts, &(&1["path"] == ["design", "synopsis"]))
           |> Enum.map_join(& &1["value"]) == snapshot.main_outline["synopsis"]

    assert {:error, {:creative_material_required, [{0, :outline_incomplete}]}} =
             CreativeMaterialBasis.bind("work", partial, [selection("first", ref)])

    assert CreativeMaterialBasis.choices(partial) == %{}
    {_, complete} = request([r1, r2, rd])
    choices = CreativeMaterialBasis.choices(complete)
    assert map_size(choices) == 2

    refute Enum.any?(choices, fn {_, x} ->
             x.selection["observation_ref"] == "observation:directory"
           end)

    rejected =
      AgentTools.execute(
        "propose_prose",
        %{
          "mode" => "create",
          "purpose" => "deliver",
          "request_confirmation" => false,
          "target" => %{
            "kind" => "empty_chapter",
            "chapter_ref" => "chapter:actual",
            "base_hash" => "existing",
            "scene_title" => "开场"
          },
          "body" => "新正文。",
          "used_materials" => Map.keys(choices)
        },
        "rejected-material",
        %{work_id: "work", actual_request: partial}
      )

    assert rejected.artifact == nil
    assert rejected.observation.retryable == false
    assert rejected.observation.content["error_code"] == "creative_material_required"
    assert rejected.observation.content["summary"] =~ "used_materials[0]"
    assert rejected.observation.content["summary"] =~ "used_materials[1]"

    assert {:error,
            {:creative_material_required,
             [{0, :outline_incomplete}, {1, :observation_unavailable}]}} =
             CreativeMaterialBasis.bind("work", partial, [
               selection("first", ref),
               selection("not-supplied", ref)
             ])

    assert {:ok, [basis]} = CreativeMaterialBasis.bind("work", complete, [selection("last", ref)])
    assert basis["version"] == first.source_version
    assert basis["kind"] == "outline"
    assert basis["observation_refs"] == ["observation:first", "observation:last"]

    # 同版末页仍在，但补齐它的首页已换成另一次读取，旧号不能改绑这组新证据。
    again = page_read.(first, "first-again", args, nil)
    {_, recombined} = request([again, r2])

    assert {:ok, [%{"observation_refs" => ["observation:first-again", "observation:last"]}]} =
             CreativeMaterialBasis.bind("work", recombined, [selection("last", ref)])

    assert MapSet.disjoint?(
             MapSet.new(Map.keys(choices)),
             MapSet.new(Map.keys(CreativeMaterialBasis.choices(recombined)))
           )

    assert {:error, {:creative_material_required, [{0, :outline_target_required}]}} =
             CreativeMaterialBasis.bind("work", complete, [selection("directory", ref)])
  end

  test "literary versions distinguish actual content from passive numbering and unrelated facts" do
    chapter = %{
      id: "chapter",
      title: "渡口",
      base_hash: "real-body-and-draft-version",
      summary: "抵达渡口",
      reachable: true,
      seq: 3,
      position_label: "第3章"
    }

    original = CreativeMaterialRepo.version("chapter", chapter)

    assert CreativeMaterialRepo.version("chapter", %{chapter | seq: 8, position_label: "第8章"}) ==
             original

    assert CreativeMaterialRepo.version("chapter", Map.put(chapter, :chapter_summary, "雨夜登船")) ==
             original

    for {key, value} <- [
          base_hash: "revised-body",
          title: "另一处渡口",
          summary: "留在客栈",
          reachable: false
        ] do
      refute CreativeMaterialRepo.version("chapter", Map.put(chapter, key, value)) == original
    end

    rule = %{
      id: "rule",
      type: "constraint",
      scope: "WORK",
      summary: "夜禁",
      content: "夜间禁航",
      version: 1
    }

    refute CreativeMaterialRepo.version("memory", %{rule | content: "允许夜航", version: 2}) ==
             CreativeMaterialRepo.version("memory", rule)

    assert CreativeMaterialRepo.version("memory", Map.put(rule, :unrelated, "other fact")) ==
             CreativeMaterialRepo.version("memory", rule)
  end

  test "character profile versions include narrative role and field patches preserve other facts" do
    alias NovelPersistence.Schemas.Character

    old = %Character{
      id: "character-a",
      work_id: "work",
      name: "沈砚",
      role: "掌柜",
      summary: "原简介",
      narrative_role: "SUPPORTING",
      aliases: ["阿砚"],
      status: "ACCEPTED"
    }

    version = CreativeMaterialRepo.version("character", old)

    for {key, value} <- [
          name: "沈石",
          role: "捕快",
          summary: "新简介",
          narrative_role: "PROTAGONIST",
          aliases: ["石"]
        ] do
      refute CreativeMaterialRepo.version("character", Map.put(old, key, value)) == version
    end

    assert {:ok, patch} = Character.profile_patch(%{"summary" => "新  简介"})
    assert patch == %{"summary" => "新  简介"}
    change = Character.changeset(old, patch)
    assert change.valid?

    for status <- ~w(TENTATIVE DISCARDED SUPERSEDED INVALIDATED ARCHIVED) do
      refute Character.changeset(old, %{status: status}).valid?
    end

    assert Character.changeset(old, %{status: "EDITED_ACCEPTED"}).valid?
    assert change.changes == %{summary: "新  简介"}
    assert Ecto.Changeset.apply_changes(change).narrative_role == "SUPPORTING"
    assert Ecto.Changeset.apply_changes(change).aliases == ["阿砚"]
    assert {:ok, clear} = Character.profile_patch(%{"aliases" => [], "role" => nil})
    assert Character.changeset(old, clear).changes == %{aliases: [], role: nil}

    assert {:error, :invalid_character_fields} =
             Character.profile_patch(%{"narrative_role" => "invalid"})
  end

  test "character update requires a supplied revision target; creation has distinct scope" do
    context = %{work_id: "work", turn_id: "turn"}

    create =
      AgentTools.execute(
        "propose_new_character",
        %{
          "changes" => %{"name" => "沈砚"},
          "used_materials" => [],
          "request_confirmation" => false
        },
        "new",
        context
      )

    assert create.artifact["payload"] == %{
             "name" => "沈砚",
             "mode" => "create",
             "material_basis" => []
           }

    wrong =
      AgentTools.execute(
        "propose_new_character",
        %{
          "changes" => %{"name" => "沈砚"},
          "character_id" => "invented",
          "used_materials" => [],
          "request_confirmation" => false
        },
        "old",
        context
      )

    assert wrong.artifact == nil

    revise =
      AgentTools.execute(
        "propose_existing_character_profile",
        %{
          "changes" => %{"summary" => "修订"},
          "request_confirmation" => false,
          "used_materials" => [],
          "character_ref" => "character:missing"
        },
        "revise",
        context
      )

    assert revise.artifact == nil
    assert revise.observation.content["error_code"] == "character_revision_source_required"
  end

  test "all non-prose deliveries share explicit confirmation intent, without leaking it to domain payloads" do
    names =
      ~w(propose_new_character propose_existing_character_profile propose_world_setting propose_new_world_rule propose_world_rule_replacement propose_style_rule propose_writing_constraint propose_work_profile propose_outline propose_structure)

    context = %{work_id: "work", turn_id: "turn"}

    for name <- names do
      spec = Enum.find(AgentTools.specs(), &(&1.name == name))
      assert "request_confirmation" in spec.input_schema["required"]
      assert spec.input_schema["properties"]["after_answer"]

      assert AgentTools.question_count([
               %{name: name, arguments: %{"request_confirmation" => true}}
             ]) == 1

      assert AgentTools.question_count([
               %{name: name, arguments: %{"request_confirmation" => false}}
             ]) == 0

      assert AgentTools.execute(name, %{}, "missing", context).observation.content["error_code"] ==
               "invalid_delivery_confirmation"

      assert AgentTools.execute(
               name,
               %{"request_confirmation" => false, "after_answer" => "finish"},
               "contradiction",
               context
             ).observation.content["error_code"] == "invalid_delivery_confirmation"
    end

    outline = Enum.find(AgentTools.specs(), &(&1.name == "propose_outline"))

    refute Map.has_key?(
             outline.input_schema["properties"]["structure"]["properties"],
             "request_confirmation"
           )

    refute Map.has_key?(
             outline.input_schema["properties"]["volume_plan"]["properties"],
             "after_answer"
           )

    for {name, payload} <- [
          {"propose_new_world_rule",
           %{
             "title" => "钟声",
             "content" => "子夜鸣钟。",
             "used_materials" => []
           }},
          {"propose_style_rule",
           %{
             "title" => "钟声写法",
             "content" => "写钟响时先写听者的反应。",
             "used_materials" => []
           }},
          {"propose_work_profile", %{"planned_volumes" => 2}}
        ] do
      direct =
        AgentTools.execute(
          name,
          Map.put(payload, "request_confirmation", false),
          "direct",
          context
        )

      assert direct.artifact
      refute direct.question
      refute Map.has_key?(direct.artifact["payload"], "request_confirmation")

      input = Map.merge(payload, %{"request_confirmation" => true, "after_answer" => "finish"})
      waiting = AgentTools.execute(name, input, "waiting", context)
      assert waiting.artifact

      if name == "propose_work_profile" do
        # This isolated input has no actual work profile version. A requested
        # confirmation cannot manufacture current qualification.
        refute waiting.question
        assert waiting.observation.content["confirmation"] == "unavailable"
      else
        assert waiting.question["material_refs"] == [
                 "artifact:" <> waiting.artifact["artifact_id"]
               ]

        assert waiting.observation.content["confirmation"] == "registered"
      end

      refute Map.has_key?(waiting.artifact["payload"], "after_answer")
    end
  end

  test "a new setting needs a supported category even when the prose names a world rule" do
    args = %{
      "content" => "她说：“这可是全城的规矩。”",
      "used_materials" => [],
      "request_confirmation" => false
    }

    context = %{work_id: "work", turn_id: "turn"}

    for extra <- [%{}, %{"category" => "idea"}, %{"category" => "不确定"}] do
      result = AgentTools.execute("propose_world_setting", Map.merge(args, extra), "new", context)
      assert result.artifact == nil
      assert result.observation.content["error_code"] == "setting_category_required"
    end
  end

  test "new customs and people can be proposed without any prior novel text, but not with invented evidence" do
    context = %{work_id: "work", turn_id: "turn"}

    for {tool, payload} <- [
          {"propose_new_character",
           %{
             "changes" => %{"name" => "陆远", "summary" => "离乡多年的船匠"},
             "request_confirmation" => false
           }},
          {"propose_new_world_rule",
           %{
             "title" => "送桨",
             "content" => "下葬前把船桨挂在门外。",
             "request_confirmation" => false
           }}
        ] do
      result = AgentTools.execute(tool, Map.put(payload, "used_materials", []), "new", context)
      refute Map.has_key?(result.artifact, "delivery_status")
      assert result.artifact["payload"]["material_basis"] == []
      refute Map.has_key?(result.artifact["payload"], "used_materials")

      absent = AgentTools.execute(tool, payload, "missing", context)
      assert absent.artifact == nil
      assert absent.observation.content["error_code"] == "creative_material_required"

      fabricated =
        AgentTools.execute(
          tool,
          Map.put(payload, "used_materials", [selection("missing", "chapter:fake")]),
          "invented",
          context
        )

      assert fabricated.artifact == nil
      assert fabricated.observation.content["error_code"] == "creative_material_required"

      injected =
        AgentTools.execute(
          tool,
          Map.merge(payload, %{
            "used_materials" => [],
            "material_basis" => [%{"ref" => "chapter:fake"}]
          }),
          "injected",
          context
        )

      assert injected.artifact == nil
    end
  end

  test "profile supplies actual versioned fields while statistics never grant literary material" do
    profile = %{
      id: "work",
      title: "同名\r\n**原文**",
      genre: "",
      core_selling_point: nil,
      premise: "真实前提",
      theme: nil,
      main_goal: nil,
      target_reader: nil,
      tone_preference: "克制",
      main_outline_text: "不属于概况依据的大纲",
      updated_at: "internal"
    }

    fact = WorkArchiveService.profile_fact(profile)
    assert fact["data"]["title"] == profile.title
    assert fact["data"]["genre"] == ""
    assert Map.has_key?(fact["data"], "core_selling_point")
    assert fact["data"]["core_selling_point"] == nil
    refute Map.has_key?(fact["data"], "main_outline_text")
    refute Map.has_key?(fact["data"], "updated_at")
    assert fact["material_version"] == CreativeMaterialRepo.version("profile", profile)
    assert WorkArchiveService.profile_fact(%{profile | updated_at: "later"}) == fact

    refute WorkArchiveService.profile_fact(%{profile | premise: "新前提"})["material_version"] ==
             fact["material_version"]

    stats = %{
      "ref" => "archive:stats",
      "data" => %{"words_total" => 0, "chapters_with_prose" => 0}
    }

    reads =
      for {facet, entry} <- [{"profile", fact}, {"stats", stats}] do
        assert {:ok, page} = WorkArchiveService.fact_page([entry], 0)

        assert {:ok, obs} =
                 AgentTools.archive_observation(
                   Map.merge(page, %{facet: facet, work_id: "work"}),
                   %{"facet" => facet},
                   nil,
                   facet
                 )

        {"read_archive", %{"facet" => facet}, "read_archive/v12", obs}
      end

    {_, actual} = request(reads)

    assert {:ok, [basis]} =
             CreativeMaterialBasis.bind("work", actual, [selection("profile", "archive:profile")])

    assert basis["version"] == fact["material_version"]

    assert {:error, {:creative_material_required, [{0, :not_literary_material}]}} =
             CreativeMaterialBasis.bind("work", actual, [selection("stats", "archive:stats")])

    {"read_archive", _, _, obs} = hd(reads)

    record = %{
      :recorded_at => ~U[2026-12-11 01:00:00Z],
      "role" => "tool",
      "provenance" => "tool_result",
      "blocks" => [RequestIR.json_value(RequestIR.Observation.block("profile", obs))]
    }

    assert [%{available: true, facts: [^fact]}] =
             CreativeMaterialBasis.evidence([basis], %{@run.session_id => [record]})
  end

  test "actual asset facts keep same-name objects, original fields, local versions and evidence distinct" do
    original = "沈砚\r\n\n\"引号\" **原字** e\u0301"

    row = %{
      id: "a",
      name: "同名",
      role: nil,
      narrative_role: "SUPPORTING",
      summary: original,
      aliases: ["旧名、甲", ""],
      updated_at: "internal",
      status: "ACCEPTED"
    }

    other = %{row | id: "b", summary: "独立人物"}
    alias NovelApplication.{CharacterRead, MaterialPage}
    [a, b] = Enum.map([row, other], &CharacterRead.profile_fact(&1, nil, true))
    a = Map.delete(a, "kind")
    b = Map.delete(b, "kind")
    assert a["ref"] == "character:a"
    assert b["ref"] == "character:b"
    assert a["data"]["summary"] == original
    assert a["data"]["aliases"] == ["旧名、甲", ""]
    assert a["data"]["role"] == nil
    refute Map.has_key?(a["data"], "updated_at")
    assert a["material_version"] == CreativeMaterialRepo.version("character", row)

    {_, initial} = request([])
    entries = [a, b]

    reads =
      for {fact, call} <- [{a, "assets"}, {b, "other"}] do
        args = %{"character_ref" => fact["ref"]}
        assert {:ok, page} = MaterialPage.page([fact], 0)

        observation =
          CharacterRead.observation(
            "read_character_profile",
            page,
            args,
            MaterialPage.version([fact]),
            initial,
            call
          )

        assert observation.coverage["kind"] == "character_read_range"
        {"read_character_profile", args, "read_character_profile/v1", observation}
      end

    obs = elem(hd(reads), 3)
    {_, actual} = request(reads)

    assert {:ok, [basis]} =
             CreativeMaterialBasis.bind("work", actual, [selection("assets", "character:a")])

    assert basis["version"] == a["material_version"]

    by_ref =
      Map.new(CreativeMaterialBasis.choices(actual), fn {key, choice} ->
        {choice.selection["source_ref"], {key, choice.label}}
      end)

    assert %{"character:a" => {key_a, label_a}, "character:b" => {_, label_b}} = by_ref
    refute label_a == label_b
    assert {:ok, [^basis]} = CreativeMaterialBasis.bind_used("work", actual, [key_a])

    assert {:error, :creative_material_required} =
             CreativeMaterialBasis.bind("wrong-work", actual, [selection("assets", "character:a")])

    assert {:error, {:creative_material_required, [{0, :source_ref_unavailable}]}} =
             CreativeMaterialBasis.bind("work", actual, [selection("assets", "character:missing")])

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:ok, wire} = RequestIR.Projection.project(actual, target)

      wire_results =
        case target do
          "chat_completions" ->
            for %{role: "tool", content: text} <- wire.messages, do: text

          "anthropic_messages" ->
            for message <- wire.messages,
                %{type: "tool_result", content: text} <- message.content,
                do: text

          "responses_api" ->
            for %{type: "function_call_output", output: text} <- wire.input, do: text
        end

      assert length(wire_results) == 2

      assert Enum.flat_map(wire_results, &Jason.decode!(&1)["data"]["content"]["facts"]) ==
               entries
    end

    record = %{
      :recorded_at => ~U[2026-12-11 01:00:00Z],
      "role" => "tool",
      "provenance" => "tool_result",
      "blocks" => [RequestIR.json_value(RequestIR.Observation.block("assets", obs))]
    }

    assert [%{available: true, facts: [^a]} = evidence] =
             CreativeMaterialBasis.evidence([basis], %{@run.session_id => [record]})

    refute Map.has_key?(evidence, :text)
  end

  test "long asset fragments require the real preceding page and complete same-version coverage" do
    body = String.duplicate("甲\r\n\"e\u0301", 4000)
    alias_value = String.duplicate("别名", 3500)

    row = %{
      id: "long",
      name: "沈砚",
      role: nil,
      narrative_role: nil,
      summary: body,
      aliases: [alias_value, "短名"]
    }

    alias NovelApplication.{CharacterRead, MaterialPage}
    entries = [CharacterRead.profile_fact(row, nil, true)]
    args = %{"character_ref" => "character:long"}
    {_, initial} = request([])

    page_read = fn offset, selected, entries ->
      assert {:ok, page} = MaterialPage.page(entries, offset)
      assert byte_size(Jason.encode!(page.entries)) <= 18_000
      call = "page-" <> Integer.to_string(offset)

      observation =
        CharacterRead.observation(
          "read_character_profile",
          page,
          args,
          MaterialPage.version(entries),
          selected,
          call
        )

      {page, observation}
    end

    {first, obs} = page_read.(0, initial, entries)
    assert first.next_offset > 0
    assert obs.source_refs == []
    first_read = {"read_character_profile", args, "read_character_profile/v1", obs}
    {_, first_selected} = request([first_read])

    assert {:error, {:creative_material_required, [{0, :asset_incomplete}]}} =
             CreativeMaterialBasis.bind("work", first_selected, [
               selection(obs.call_id, "character:long")
             ])

    assert {:error, :invalid_character_cursor} =
             CharacterRead.read(
               "read_character_profile",
               "work",
               %{"cursor" => obs.content["next_cursor"]},
               initial,
               "unknown-cursor"
             )

    modified = [CharacterRead.profile_fact(%{row | name: "变化"}, nil, true)]
    {_, changed} = page_read.(first.next_offset, first_selected, modified)

    {_, mixed} =
      request([
        first_read,
        {"read_character_profile", %{"cursor" => obs.content["next_cursor"]},
         "read_character_profile/v1", changed}
      ])

    assert {:error, {:creative_material_required, [{0, :asset_incomplete}]}} =
             CreativeMaterialBasis.bind("work", mixed, [selection(obs.call_id, "character:long")])

    reads =
      Stream.unfold({first.next_offset, [first_read]}, fn
        {nil, _} ->
          nil

        {offset, previous} ->
          {_, selected} = request(previous)
          prior = previous |> List.last() |> elem(3)
          {page, observation} = page_read.(offset, selected, entries)

          read =
            {"read_character_profile", %{"cursor" => prior.content["next_cursor"]},
             "read_character_profile/v1", observation}

          {read, {page.next_offset, previous ++ [read]}}
      end)
      |> Enum.to_list()

    all = [first_read | reads]
    facts = Enum.flat_map(all, fn {_, _, _, observation} -> observation.content["facts"] end)
    parts = Enum.filter(facts, &(&1["ref"] == "character:long"))
    assert Enum.map(parts, & &1["part_index"]) == Enum.to_list(0..(length(parts) - 1))
    assert Enum.all?(parts, &(&1["part_count"] == length(parts)))

    assert Enum.filter(parts, &(&1["path"] == ["summary"])) |> Enum.map_join(& &1["value"]) ==
             body

    assert Enum.filter(parts, &(&1["path"] == ["aliases", 0])) |> Enum.map_join(& &1["value"]) ==
             alias_value

    assert Enum.all?(facts, &(&1["ref"] == "character:long"))

    {_, complete} = request(all)

    assert {:ok, [basis]} =
             CreativeMaterialBasis.bind("work", complete, [
               selection(obs.call_id, "character:long")
             ])

    assert length(basis["observation_refs"]) > 1
    assert basis["version"] == CreativeMaterialRepo.version("character", row)

    stale =
      RequestIR.message(:scope_update, :application, [
        RequestIR.Scope.block(%{
          "work_id" => "work",
          "coverage" => %{("observation:" <> obs.call_id) => %{"status" => "stale"}}
        })
      ])

    {_, revoked} = request(all, [stale])
    last_call = all |> List.last() |> elem(3) |> Map.fetch!(:call_id)

    assert {:error, {:creative_material_required, [{0, :asset_incomplete}]}} =
             CreativeMaterialBasis.bind("work", revoked, [selection(last_call, "character:long")])
  end

  test "author evidence exposes the actual selected historical text, not another hit or a summary masquerading as prose" do
    a = hit("a", "渡口", "雨打船篷。", 1)
    b = hit("b", "客栈", "无关旧灯。", 2)

    obs =
      AgentTools.search_observation("雨", "search", %{
        hits: [a, b],
        more_chapters: true,
        source_version: "search-v"
      })

    read = {"search_prose", %{"query" => "雨"}, "tools/v1", obs}
    {_, selected} = request([read])

    assert {:ok, bases} =
             CreativeMaterialBasis.bind("work", selected, [selection("search", "chapter:a")])

    record = %{
      :recorded_at => ~U[2026-12-11 01:00:00Z],
      "role" => "tool",
      "provenance" => "tool_result",
      "blocks" => [
        RequestIR.json_value(RequestIR.Observation.block("search", obs))
      ]
    }

    assert [%{available: true, label: "渡口", text: "雨打船篷。", read_status: "partial"}] =
             CreativeMaterialBasis.evidence(bases, %{@run.session_id => [record]})

    assert [%{available: false}] = CreativeMaterialBasis.evidence(bases, %{})

    assert [%{available: false}] =
             CreativeMaterialBasis.evidence([Map.put(hd(bases), "version", "wrong")], %{
               @run.session_id => [record]
             })

    chapter = %{
      call_id: "chapter",
      status: "ok",
      source_refs: [%{ref: "chapter:c", label: "未写章", material_version: "v"}],
      coverage: %{"offset" => 0, "returned" => 0, "total" => 0},
      content: %{"tool" => "read_chapter", "summary" => "【章摘要】拟议故事", "segments" => []}
    }

    {_, selected} = request([{"read_chapter", %{"chapter_id" => "c"}, "tools/v1", chapter}])

    assert {:ok, bases} =
             CreativeMaterialBasis.bind("work", selected, [selection("chapter", "chapter:c")])

    record = %{
      :recorded_at => ~U[2026-12-11 01:00:00Z],
      "role" => "tool",
      "provenance" => "tool_result",
      "blocks" => [
        RequestIR.json_value(RequestIR.Observation.block("chapter", chapter))
      ]
    }

    assert [%{available: true, text: "", chapter_context: "【章摘要】拟议故事"}] =
             CreativeMaterialBasis.evidence(bases, %{@run.session_id => [record]})
  end

  defp declared_prose_context(review \\ nil) do
    {source, _} = request([])

    assert {:ok, selected} =
             RequestIR.Transcript.select_supply(%{source | tools: AgentTools.specs(review)})

    %{work_id: "work", actual_request: selected}
  end

  test "选段修订列明多交的整稿参数，不能借此换稿" do
    args = %{
      "mode" => "replace_selection",
      "purpose" => "deliver",
      "request_confirmation" => false,
      "body" => "踩上跳板。",
      "used_materials" => [],
      "candidate_ref" => "artifact:draft",
      "candidate_base_hash" => "prior"
    }

    context = %{
      work_id: "work",
      material_reference: %{
        "selection" => %{"start_byte" => 0, "end_byte" => 3},
        "candidate_ref" => "artifact:draft",
        "version" => "prior"
      }
    }

    context = Map.merge(context, declared_prose_context(context.material_reference))
    result = AgentTools.execute("propose_prose", args, "wrong-fields", context)
    assert is_nil(result.artifact)
    assert result.observation.content["error_code"] == "invalid_prose_input"
    assert result.observation.content["summary"] =~ "candidate_base_hash, candidate_ref"
  end

  test "交稿选择必须明确，漏填或冲突不创建稿件或题目" do
    for fields <- [
          %{},
          %{"purpose" => "deliver"},
          %{"request_confirmation" => false},
          %{"purpose" => "draft", "request_confirmation" => true, "after_answer" => "finish"},
          %{"purpose" => "deliver", "request_confirmation" => "false"},
          %{
            "purpose" => "deliver",
            "request_confirmation" => false,
            "after_answer" => "continue"
          },
          %{"purpose" => "deliver", "request_confirmation" => true},
          %{"purpose" => "deliver", "request_confirmation" => true, "after_answer" => "resume"}
        ] do
      fields = Map.put(fields, "mode", "create")

      result =
        AgentTools.execute("propose_prose", fields, "invalid-delivery", declared_prose_context())

      assert result.observation.content["error_code"] == "invalid_prose_delivery"
      assert result.artifact == nil and result.question == nil and result[:wait] == nil
    end

    confirm = %{
      "mode" => "create",
      "purpose" => "deliver",
      "request_confirmation" => true,
      "after_answer" => "finish"
    }

    for context <- [
          %{open_questions: [%{"question_ref" => "first"}]},
          %{wait_requested: true},
          %{preview_only: true}
        ] do
      result =
        AgentTools.execute(
          "propose_prose",
          confirm,
          "wrong-group",
          Map.merge(context, declared_prose_context())
        )

      assert result.observation.content["error_code"] == "confirmation_unavailable"
      assert result.artifact == nil and result.question == nil and result[:wait] == nil
    end

    failed = AgentTools.execute("propose_prose", confirm, "no-body", declared_prose_context())
    assert failed.observation.status == "unavailable"
    assert failed.artifact == nil and failed.question == nil and failed[:wait] == nil
  end

  test "prose creation rejects incomplete material declarations and invalid mode fields before storage" do
    cases = [
      {%{"mode" => "create"}, ["used_materials"]},
      {%{"mode" => "create", "chapter_seq" => 3, "body" => "旧格式", "used_materials" => []},
       ["chapter_seq"]},
      {%{
         "mode" => "create",
         "chapter_ref" => "chapter:actual",
         "chapter_id" => "actual",
         "chapter_seq" => "7",
         "body" => "新正文。",
         "used_materials" => []
       }, ["target", "chapter_id, chapter_ref, chapter_seq"]}
    ]

    for {args, expected_fields} <- cases do
      args = Map.merge(args, %{"purpose" => "deliver", "request_confirmation" => false})

      result =
        AgentTools.execute("propose_prose", args, "invalid-prose", declared_prose_context())

      assert result.artifact == nil
      assert result.observation.status == "unavailable"
      assert result.observation.retryable == false
      assert result.observation.content["error_code"] == "invalid_prose_input"

      summary = result.observation.content["summary"]
      assert Enum.all?(expected_fields, &String.contains?(summary, &1))
      refute summary =~ "已有正文"
    end
  end

  test "all revisions bind actual source coverage and share one executable candidate version" do
    alias NovelApplication.ProseTool
    alias NovelCommon.RequestIR.Observation
    alias NovelDomain.{ProseCandidate, ProseRevision}

    text = String.duplicate("甲", 6_005) <> "\n末句。"

    chapter = %{
      id: "chapter",
      work_id: @run.work_id,
      title: "渡口",
      seq: 3,
      base_hash: "actual-chapter-base",
      summary: nil,
      content: text,
      scenes: [
        %{
          id: "scene",
          seq: 1,
          draft_id: "draft",
          revision: 1,
          content: text,
          document: NovelDomain.ProseDocument.from_text(text)
        }
      ]
    }

    read = fn offset, call ->
      assert {:ok, page} = ProseRevision.page(chapter, offset)
      args = %{"chapter_id" => chapter.id, "offset" => offset}

      observation = %{
        call_id: call,
        status: if(page.offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
        source_refs: [
          %{
            ref: "chapter:" <> chapter.id,
            label: chapter.title,
            material_version: CreativeMaterialRepo.version("chapter", chapter)
          }
        ],
        versions:
          Observation.version_binding(
            call,
            NovelApplication.ReadingProjectionService.material_version(chapter)
          ),
        coverage: %{
          "kind" => "character_range",
          "offset" => offset,
          "returned" => (page.next_offset || page.total_chars) - offset,
          "total" => page.total_chars
        },
        next_offset: page.next_offset,
        content: %{
          "tool" => "read_chapter",
          "chapter_id" => chapter.id,
          "summary" => "《第3章 #{chapter.title}》",
          "base_hash" => chapter.base_hash,
          "segments" => RequestIR.json_value(page.segments)
        }
      }

      {"read_chapter", args, "tools/v1", observation}
    end

    first = read.(0, "first-body")
    last = read.(6_000, "last-body")
    {unsupplied, partial} = request([last])
    {_, full} = request([first, last])

    pages = CreativeMaterialBasis.choices(full)
    assert map_size(pages) == 2

    assert [last_page] =
             for({key, %{label: label}} <- pages, String.contains?(label, "[6000,"), do: key)

    assert {:ok, [%{"kind" => "chapter", "observation_refs" => ["observation:last-body"]}]} =
             CreativeMaterialBasis.bind_used("work", full, [last_page])

    args = %{"chapter_id" => chapter.id, "base_hash" => chapter.base_hash}
    append = Map.merge(args, %{"mode" => "append", "body" => "续写。"})
    replace = Map.merge(args, %{"mode" => "replace_scope", "body" => "新章。"})
    [first_ref | _] = ProseRevision.references(chapter)

    local =
      Map.merge(args, %{
        "mode" => "replace_segments",
        "items" => [
          %{"operation" => "replace_text", "target_segment_refs" => [first_ref], "body" => "换句。"}
        ]
      })

    assert {:error, :prose_read_required} =
             ProseTool.prepare_revision(append, chapter, unsupplied)

    assert {:error, :prose_read_required} = ProseTool.prepare_revision(replace, chapter, partial)
    assert {:error, :prose_read_required} = ProseTool.prepare_revision(local, chapter, partial)

    for {input, actual, expected} <- [
          {append, partial, ["observation:last-body"]},
          {replace, full, ["observation:first-body", "observation:last-body"]},
          {local, full, ["observation:first-body"]}
        ] do
      assert {:ok, plan} = ProseTool.prepare_revision(input, chapter, actual)
      assert plan["observation_refs"] == expected
      assert {:ok, current} = ProseCandidate.build(plan, [])
      assert current["schema_version"] == "prose-candidate/v3"
      assert ProseCandidate.qualified?(current)
      refute ProseCandidate.qualified?(Map.delete(current, "schema_version"))
      refute ProseCandidate.qualified?(Map.put(current, "schema_version", "prose-candidate/v2"))
      refute ProseCandidate.qualified?(Map.delete(current, "material_basis"))
      refute ProseCandidate.qualified?(Map.delete(current, "observation_refs"))
    end

    assert {:error, :stale_prose_base} =
             ProseTool.prepare_revision(Map.put(append, "base_hash", "old-base"), chapter, full)
  end

  test "whole-chapter input binds complete actual scene coverage into one revision candidate" do
    alias NovelApplication.{ProseInput, ProseTool}
    alias NovelCommon.Contracts.ToolArgumentSchema
    alias NovelCommon.RequestIR.Observation
    alias NovelDomain.{ProseCandidate, ProseDocument, ProseRevision}

    a = String.duplicate("甲", 6_005) <> "\n重复。"
    b = "# 作者标题\n重复。"

    chapter = %{
      id: "multi",
      work_id: @run.work_id,
      title: "跨场",
      seq: 1,
      base_hash: "multi-base",
      summary: nil,
      content: a <> "\n\n" <> b,
      scenes: [
        %{
          id: "first",
          seq: 1,
          draft_id: "a",
          revision: 1,
          content: a,
          document: ProseDocument.from_text(a)
        },
        %{
          id: "second",
          seq: 2,
          draft_id: "b",
          revision: 1,
          content: b,
          document: ProseDocument.from_text(b)
        }
      ]
    }

    read = fn offset, call ->
      assert {:ok, page} = ProseRevision.page(chapter, offset)
      args = %{"chapter_id" => chapter.id, "offset" => offset}

      observation = %{
        call_id: call,
        status: "partial",
        source_refs: [
          %{
            ref: "chapter:" <> chapter.id,
            label: chapter.title,
            material_version: CreativeMaterialRepo.version("chapter", chapter)
          }
        ],
        versions:
          Observation.version_binding(
            call,
            NovelApplication.ReadingProjectionService.material_version(chapter)
          ),
        coverage: %{
          "kind" => "character_range",
          "offset" => offset,
          "returned" => (page.next_offset || page.total_chars) - offset,
          "total" => page.total_chars
        },
        next_offset: page.next_offset,
        content: %{
          "tool" => "read_chapter",
          "chapter_id" => chapter.id,
          "base_hash" => chapter.base_hash,
          "segments" => RequestIR.json_value(page.segments)
        }
      }

      {"read_chapter", args, "tools/v1", observation}
    end

    first = read.(0, "whole-first")
    last = read.(6_000, "whole-last")
    {_, partial} = request([first])
    {_, full} = request([first, last])

    fields = %{
      "mode" => "replace_scope",
      "chapter_id" => chapter.id,
      "base_hash" => chapter.base_hash,
      "used_materials" => []
    }

    replacements = [
      %{"scene_ref" => "scene:second", "body" => "# 作者标题\n乙。"},
      %{"scene_ref" => "scene:first", "body" => "新开篇。"}
    ]

    input = Map.put(fields, "scene_replacements", replacements)
    call = fn args -> %{name: "propose_prose", arguments: args} end
    spec = ProseInput.spec()
    deliver = Map.merge(input, %{"purpose" => "deliver", "request_confirmation" => false})

    assert :ok = ToolArgumentSchema.validate(call.(deliver), [spec])
    assert :ok = ProseInput.validate_input(input)

    assert {:error, _} =
             ToolArgumentSchema.validate(call.(Map.put(deliver, "body", "不许混传")), [spec])

    assert {:error, _} =
             ToolArgumentSchema.validate(call.(input |> Map.put("purpose", "draft")), [spec])

    assert {:error, :prose_read_required} = ProseTool.prepare_revision(input, chapter, partial)

    assert {:error, :multi_scene_scope_required} =
             ProseTool.prepare_revision(Map.put(fields, "body", "不可压平"), chapter, full)

    assert {:ok, plan} = ProseTool.prepare_revision(input, chapter, full)
    assert plan["mode"] == "replace_segments"
    assert plan["revision_scope"] == "whole_chapter"
    assert plan["observation_refs"] == ["observation:whole-first", "observation:whole-last"]
    assert Enum.map(plan["items"], & &1["body"]) == ["新开篇。", "# 作者标题\n乙。"]
    assert {:ok, candidate} = ProseCandidate.build(plan, [])
    assert ProseCandidate.qualified?(candidate)
  end

  test "format-only plan needs the complete current chapter and actual supplied sites, never model replacement text" do
    alias NovelApplication.ProseTool
    alias NovelCommon.RequestIR.Observation
    alias NovelDomain.{ProseCandidate, ProseDocument, ProseRevision}

    text = String.duplicate("甲", 6_005) <> "。后句。"

    chapter = %{
      id: "chapter",
      work_id: @run.work_id,
      title: "渡口",
      seq: 3,
      base_hash: "current",
      summary: nil,
      content: text,
      scenes: [
        %{
          id: "scene",
          seq: 1,
          draft_id: "draft",
          revision: 1,
          content: text,
          document: ProseDocument.from_text(text)
        }
      ]
    }

    read = fn offset, call, formatting ->
      assert {:ok, page} = ProseRevision.page(chapter, offset)
      args = %{"chapter_id" => chapter.id, "offset" => offset, "formatting" => formatting}

      content = %{
        "tool" => "read_chapter",
        "chapter_id" => chapter.id,
        "base_hash" => chapter.base_hash,
        "segments" => RequestIR.json_value(page.segments)
      }

      content =
        if formatting,
          do:
            Map.put(
              content,
              "formatting_boundaries",
              RequestIR.json_value(ProseRevision.formatting_page(chapter, page))
            ),
          else: content

      observation = %{
        call_id: call,
        status: if(page.next_offset, do: "partial", else: "ok"),
        source_refs: [%{ref: "chapter:" <> chapter.id, label: chapter.title}],
        versions:
          Observation.version_binding(
            call,
            NovelApplication.ReadingProjectionService.material_version(chapter)
          ),
        coverage: %{
          "kind" => "character_range",
          "offset" => offset,
          "returned" => (page.next_offset || page.total_chars) - offset,
          "total" => page.total_chars
        },
        next_offset: page.next_offset,
        content: content
      }

      {"read_chapter", args, "tools/v1", observation}
    end

    first = read.(0, "first", true)
    last = read.(6_000, "last", true)
    {_, full} = request([first, last])
    {_, partial} = request([last])
    {_, ordinary} = request([first, read.(6_000, "ordinary", false)])

    args = %{
      "mode" => "format_only",
      "chapter_id" => chapter.id,
      "base_hash" => chapter.base_hash,
      "line_break_changes" => [%{"boundary_id" => "f1", "lines" => 2}]
    }

    assert {:error, :formatting_read_required} =
             ProseTool.prepare_revision(args, chapter, partial)

    assert {:error, :formatting_read_required} =
             ProseTool.prepare_revision(args, chapter, ordinary)

    assert {:error, :stale_prose_base} =
             ProseTool.prepare_revision(Map.put(args, "base_hash", "old"), chapter, full)

    assert {:ok, plan} = ProseTool.prepare_revision(args, chapter, full)
    expected = String.duplicate("甲", 6_005) <> "。\n\n后句。"
    assert plan["formatting_preview"] == expected
    assert plan["preview_hash"] == ProseCandidate.body_hash(expected)
    assert plan["observation_refs"] == ["observation:first", "observation:last"]
    refute Map.has_key?(plan, "body")
    assert {:ok, candidate} = ProseCandidate.build(plan, [])
    refute ProseCandidate.qualified?(Map.put(candidate, "formatting_preview", "换字"))
    refute ProseCandidate.qualified?(Map.put(candidate, "body", "换字"))

    entry = %{"artifact_id" => "layout", "title" => "换行", "payload" => candidate}
    assert {:ok, left} = ProseTool.candidate_observation(entry, "preview-1", 0)
    assert {:ok, right} = ProseTool.candidate_observation(entry, "preview-2", left.next_offset)
    assert left.content["mode"] == "format_only"

    assert Enum.map_join(left.content["segments"] ++ right.content["segments"], & &1["text"]) ==
             expected

    assert {:error, :candidate_revision_unavailable} = ProseCandidate.revision_body(candidate)

    assert nil ==
             NovelDomain.AuthorActionInput.editable_field(%{
               "artifact_type" => "prose_fragment",
               "payload" => candidate
             })

    # Actual tool admission rejects a conflicting body before reading the DB.
    invalid =
      args
      |> Map.put("body", "换字")
      |> Map.put("used_materials", [])
      |> Map.merge(%{"purpose" => "deliver", "request_confirmation" => false})

    result =
      AgentTools.execute("propose_prose", invalid, "illegal-format", declared_prose_context())

    assert result.artifact == nil
    assert result.observation.content["error_code"] == "invalid_prose_input"
  end

  test "pending local prose pages preserve the exact proposed text without granting whole-body editing" do
    alias NovelApplication.ProseTool
    alias NovelDomain.ProseCandidate

    body = String.duplicate("渡口。", 2400)

    item = %{
      "item_id" => "item-1",
      "operation" => "replace_text",
      "target_segment_refs" => ["t1"],
      "before" => "船开了。",
      "body" => body
    }

    plan = %{
      "mode" => "replace_segments",
      "chapter_id" => "c",
      "base_hash" => "prior",
      "observation_refs" => ["observation:formal"],
      "items" => [item]
    }

    assert {:ok, payload} = ProseCandidate.build(plan, [])

    entry = %{
      "artifact_id" => "edit",
      "artifact_type" => "prose_fragment",
      "title" => "渡铃",
      "pending" => true,
      "outcome" => nil,
      "work_id" => "work",
      "payload" => payload
    }

    assert {:ok, first} = ProseTool.candidate_observation(entry, "first", 0)
    assert first.status == "partial"
    assert {:ok, last} = ProseTool.candidate_observation(entry, "last", first.next_offset)
    assert last.status == "partial"
    assert is_nil(last.next_offset)
    assert first.versions["observation:first"] == last.versions["observation:last"]

    assert for(
             %{"path" => ["items", 0, "body"], "value" => part} <-
               first.content["facts"] ++ last.content["facts"],
             into: "",
             do: part
           ) == body

    assert {:error, :invalid_prose_offset} = ProseTool.candidate_observation(entry, "bad", -1)

    {_, supplied} =
      request([
        {"read_delivery", %{"candidate_ref" => "artifact:edit"}, "read_delivery/v2", first}
      ])

    attempt = %{
      "mode" => "replace_candidate",
      "candidate_ref" => "artifact:edit",
      "candidate_base_hash" => "prior",
      "body" => "另写一章。",
      "used_materials" => []
    }

    assert {:error, :candidate_revision_unavailable} =
             ProseTool.prepare_candidate_revision(attempt, entry, supplied, [])
  end

  test "pending-body revision binds same-work, exact candidate and current supplied segments" do
    alias NovelApplication.ProseTool
    alias NovelDomain.{ProseCandidate, ProseRevision}
    body = "开篇。\r\n重复。\r\n重复。\r\n末尾。"

    old_basis = %{
      "kind" => "chapter",
      "ref" => "chapter:a",
      "version" => "v",
      "observation_refs" => ["observation:prior"]
    }

    plan = %{
      "mode" => "append",
      "chapter_id" => "chapter-a",
      "chapter_title" => "第一章",
      "base_hash" => "formal-base",
      "observation_refs" => ["observation:formal-read"],
      "body" => body
    }

    assert {:ok, payload} = ProseCandidate.build(plan, [old_basis])

    entry = %{
      "artifact_id" => "pending-a",
      "artifact_type" => "prose_fragment",
      "pending" => true,
      "outcome" => nil,
      "work_id" => @run.work_id,
      "source_session_id" => @run.session_id,
      "source_turn_ref" => "earlier-turn",
      "source_tool_result_ref" => "earlier-call",
      "title" => "第一章",
      "payload" => payload
    }

    assert {:ok, obs} = ProseTool.candidate_observation(entry, "candidate-read", 0)

    read =
      {"read_delivery", %{"candidate_ref" => "artifact:pending-a"}, "read_delivery/v2", obs}

    {unsupplied, supplied} = request([read])

    input = %{
      "mode" => "revise_candidate_segments",
      "candidate_ref" => "artifact:pending-a",
      "candidate_base_hash" => ProseCandidate.body_hash(body),
      "used_materials" => [],
      "items" => [
        %{"operation" => "replace_text", "target_segment_refs" => ["t3"], "body" => "新句。"}
      ]
    }

    assert {:ok, new} = ProseTool.prepare_candidate_revision(input, entry, supplied, [])
    assert new["body"] == "开篇。\r\n重复。\r\n新句。\r\n末尾。"
    assert new["base_hash"] == "formal-base"
    assert new["material_basis"] == [Map.put(old_basis, "source_session_id", @run.session_id)]
    assert new["observation_refs"] == ["observation:formal-read"]
    assert new["revision_of"]["observation_refs"] == ["observation:candidate-read"]
    assert payload["body"] == body

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(input, entry, unsupplied, [])

    assert {:error, :stale_candidate_base} =
             ProseTool.prepare_candidate_revision(
               Map.put(input, "candidate_base_hash", "stale"),
               entry,
               supplied,
               []
             )

    assert {:error, :candidate_revision_unavailable} =
             ProseTool.prepare_candidate_revision(
               input,
               Map.put(entry, "pending", false),
               supplied,
               []
             )

    assert {:error, :candidate_revision_unavailable} =
             ProseTool.prepare_candidate_revision(
               input,
               Map.put(entry, "work_id", "another"),
               supplied,
               []
             )

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(
               input,
               Map.put(entry, "source_session_id", "another"),
               supplied,
               []
             )

    other = Map.put(entry, "artifact_id", "pending-b")

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(
               Map.put(input, "candidate_ref", "artifact:pending-b"),
               other,
               supplied,
               []
             )

    {_, prior_turn} =
      request([read], [RequestIR.message(:user, :author, [RequestIR.text_block("新一轮")])])

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(input, entry, prior_turn, [])

    assert {:error, :invalid_prose_segments} =
             ProseTool.prepare_candidate_revision(
               Map.update!(input, "items", &(&1 ++ &1)),
               entry,
               supplied,
               []
             )

    assert {:ok, deleted} =
             ProseTool.prepare_candidate_revision(
               Map.put(input, "items", [
                 %{
                   "operation" => "replace_range",
                   "target_segment_refs" => ["t3", "b3"],
                   "body" => ""
                 }
               ]),
               entry,
               supplied,
               []
             )

    assert deleted["body"] == "开篇。\r\n重复。\r\n末尾。"

    assert {:error, :empty_prose} =
             ProseRevision.apply(body, [
               %{
                 "operation" => "replace_range",
                 "target_segment_refs" => ProseRevision.references(body),
                 "body" => ""
               }
             ])

    assert {:error, :candidate_revision_no_change} =
             ProseTool.prepare_candidate_revision(
               put_in(input, ["items", Access.at(0), "body"], "重复。"),
               entry,
               supplied,
               []
             )

    assert {:error, {:creative_material_required, _}} =
             CreativeMaterialBasis.bind(@run.work_id, supplied, [
               selection("candidate-read", "artifact:pending-a")
             ])
  end

  test "whole pending rewrite needs complete current pages, and local edit cannot use an unread page" do
    alias NovelApplication.ProseTool
    alias NovelDomain.ProseCandidate
    body = String.duplicate("甲", 6_005) <> "\n末句。"

    plan = %{
      "mode" => "replace_scope",
      "chapter_id" => "a",
      "base_hash" => "formal",
      "observation_refs" => ["observation:formal"],
      "body" => body
    }

    assert {:ok, payload} = ProseCandidate.build(plan, [])

    entry = %{
      "artifact_id" => "long",
      "artifact_type" => "prose_fragment",
      "pending" => true,
      "outcome" => nil,
      "work_id" => @run.work_id,
      "source_session_id" => @run.session_id,
      "source_turn_ref" => "prev",
      "source_tool_result_ref" => "prev-call",
      "title" => "长稿",
      "payload" => payload
    }

    assert {:ok, first} = ProseTool.candidate_observation(entry, "first", 0)
    assert {:ok, last} = ProseTool.candidate_observation(entry, "last", first.next_offset)

    read = fn o ->
      {"read_delivery", %{"candidate_ref" => "artifact:long", "offset" => o.content["offset"]},
       "read_delivery/v2", o}
    end

    {_, partial} = request([read.(last)])
    {_, full} = request([read.(first), read.(last)])

    input = %{
      "mode" => "replace_candidate",
      "candidate_ref" => "artifact:long",
      "candidate_base_hash" => first.content["base_hash"],
      "body" => "作者要求的全新整稿。",
      "used_materials" => []
    }

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(input, entry, partial, [])

    assert {:ok, replacement} = ProseTool.prepare_candidate_revision(input, entry, full, [])
    assert replacement["body"] == "作者要求的全新整稿。"
    assert replacement["mode"] == "replace_scope" and replacement["base_hash"] == "formal"

    local =
      input
      |> Map.delete("body")
      |> Map.put("mode", "revise_candidate_segments")
      |> Map.put("items", [
        %{"operation" => "replace_text", "target_segment_refs" => ["t1"], "body" => "首段。"}
      ])

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(local, entry, partial, [])

    assert {:ok, local_result} = ProseTool.prepare_candidate_revision(local, entry, full, [])
    assert local_result["body"] == "首段。" <> String.duplicate("甲", 4_805) <> "\n末句。"
  end

  test "cross-session derivation retains each selected observation owner through later revisions" do
    alias NovelApplication.ProseTool
    alias NovelDomain.ProseCandidate

    old_run = %{@run | session_id: "old-session", run_id: "old-run"}
    new_run = %{@run | session_id: "new-session", run_id: "new-run"}
    third_run = %{@run | session_id: "third-session", run_id: "third-run"}
    old_hit = hit("a", "渡口", "从前的雨打船篷。", 1)
    new_hit = hit("b", "客栈", "今夜的灯影。", 2)

    old_observation =
      AgentTools.search_observation("雨", "shared-call", %{
        hits: [old_hit],
        more_chapters: false,
        source_version: "old-search"
      })

    new_observation =
      AgentTools.search_observation("灯", "shared-call", %{
        hits: [new_hit],
        more_chapters: false,
        source_version: "new-search"
      })

    {_, old_request} =
      request([{"search_prose", %{"query" => "雨"}, "tools/v1", old_observation}], [], old_run)

    assert {:ok, [old_basis]} =
             CreativeMaterialBasis.bind("work", old_request, [
               selection("shared-call", "chapter:a")
             ])

    assert old_basis["source_session_id"] == "old-session"

    body = "开篇。\r\n旧句。\r\n末尾。"
    # Existing authoritative single-session records did not need an explicit owner.
    plan = %{
      "mode" => "append",
      "chapter_id" => "chapter-target",
      "base_hash" => "formal-v",
      "observation_refs" => ["observation:old-formal-read"],
      "body" => body
    }

    assert {:ok, original} =
             ProseCandidate.build(plan, [Map.delete(old_basis, "source_session_id")])

    entry = %{
      "artifact_id" => "old-candidate",
      "artifact_type" => "prose_fragment",
      "pending" => true,
      "outcome" => nil,
      "work_id" => "work",
      "source_session_id" => "old-session",
      "source_turn_ref" => "old-turn",
      "source_tool_result_ref" => "old-result",
      "title" => "续稿",
      "payload" => original
    }

    assert {:ok, obs} = ProseTool.candidate_observation(entry, "candidate-read", 0)

    reads = [
      {"read_delivery", %{"candidate_ref" => "artifact:old-candidate"}, "read_delivery/v2", obs},
      {"search_prose", %{"query" => "灯"}, "tools/v1", new_observation}
    ]

    {_, actual} = request(reads, [], new_run)

    selected = selection("shared-call", "chapter:b")

    [key] =
      for {key, %{selection: ^selected}} <- CreativeMaterialBasis.choices(actual), do: key

    assert {:ok, new_basis} = CreativeMaterialBasis.bind_used("work", actual, [key])

    assert {:error, {:creative_material_required, _}} =
             CreativeMaterialBasis.bind("work", actual, [selection("shared-call", "chapter:a")])

    args = %{
      "mode" => "revise_candidate_segments",
      "candidate_ref" => "artifact:old-candidate",
      "candidate_base_hash" => obs.content["base_hash"],
      "items" => [
        %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "新句。"}
      ],
      "used_materials" => [key]
    }

    assert {:ok, revised} = ProseTool.prepare_candidate_revision(args, entry, actual, new_basis)
    assert revised["body"] == "开篇。\r\n新句。\r\n末尾。"
    assert revised["material_basis"] == [old_basis | new_basis]
    assert revised["observation_refs"] == original["observation_refs"]
    assert revised["base_hash"] == original["base_hash"]
    assert revised["revision_of"]["source_session_id"] == "old-session"
    assert original["body"] == body

    record = fn observation, at ->
      %{
        :recorded_at => at,
        "role" => "tool",
        "provenance" => "tool_result",
        "blocks" => [
          RequestIR.json_value(RequestIR.Observation.block(observation.call_id, observation))
        ]
      }
    end

    first = ~U[2026-12-11 01:00:00Z]
    second = ~U[2026-12-12 12:50:02Z]

    rows = %{
      "old-session" => [record.(old_observation, first)],
      "new-session" => [record.(new_observation, second)]
    }

    assert [
             %{available: true, text: "从前的雨打船篷。", recorded_at: ^first},
             %{available: true, text: "今夜的灯影。", recorded_at: ^second}
           ] = CreativeMaterialBasis.evidence(revised["material_basis"], rows)

    assert [%{available: false}, %{available: true, text: "今夜的灯影。"}] =
             CreativeMaterialBasis.evidence(
               revised["material_basis"],
               Map.delete(rows, "old-session")
             )

    # A subsequent session reads the new candidate, not a reconstructed old conversation.
    entry2 = %{
      entry
      | "artifact_id" => "new-candidate",
        "source_session_id" => "new-session",
        "source_turn_ref" => "new-turn",
        "source_tool_result_ref" => "new-result",
        "payload" => revised
    }

    assert {:ok, obs2} = ProseTool.candidate_observation(entry2, "second-candidate-read", 0)

    {_, actual2} =
      request(
        [
          {"read_delivery", %{"candidate_ref" => "artifact:new-candidate"}, "read_delivery/v2",
           obs2}
        ],
        [],
        third_run
      )

    args2 = %{
      args
      | "candidate_ref" => "artifact:new-candidate",
        "candidate_base_hash" => obs2.content["base_hash"],
        "items" => [
          %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "再次修订。"}
        ],
        "used_materials" => []
    }

    assert {:ok, twice} = ProseTool.prepare_candidate_revision(args2, entry2, actual2, [])
    assert twice["body"] == "开篇。\r\n再次修订。\r\n末尾。"
    assert twice["material_basis"] == revised["material_basis"]
    assert twice["revision_of"]["source_session_id"] == "new-session"

    assert CreativeMaterialBasis.evidence(twice["material_basis"], rows) ==
             CreativeMaterialBasis.evidence(revised["material_basis"], rows)

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(args2, entry2, actual, [])

    assert {:error, :candidate_revision_unavailable} =
             ProseTool.prepare_candidate_revision(
               args2,
               Map.put(entry2, "work_id", "other"),
               actual2,
               []
             )

    assert {:error, :candidate_read_required} =
             ProseTool.prepare_candidate_revision(
               args2,
               Map.put(entry2, "source_session_id", "forged"),
               actual2,
               []
             )
  end
end

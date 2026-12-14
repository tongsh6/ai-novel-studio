defmodule NovelApplication.WorkArchiveDirectoryTest do
  use ExUnit.Case, async: true

  alias NovelApplication.WorkArchiveService

  defp chapter(id, slot, volume, seq, present) do
    %{
      id: id,
      ref: if(id, do: "chapter:" <> id, else: slot),
      slot_ref: slot,
      volume_ref: "volume:" <> volume,
      seq: seq,
      local_seq: seq,
      chapter_seq_complete: true,
      position_label: "第#{seq}章",
      title: if(id, do: "渡口", else: "空章位置"),
      occupancy: if(id, do: :occupied, else: :empty),
      has_prose: present,
      scene_coverage:
        if(id, do: %{known: 2, attached: 1, with_prose: if(present, do: 1, else: 0)})
    }
  end

  defp volume(id, seq, chapters) do
    %{
      id: id,
      slot_ref: "slot:volume:v#{seq}",
      seq: seq,
      position_label: "第#{seq}卷",
      title: if(id, do: "卷#{seq}", else: "空卷位置"),
      children_known: id != nil,
      occupancy: if(id, do: :occupied, else: :empty),
      chapters: chapters
    }
  end

  test "actual directory projection preserves stable parents, order and empty volumes without presenting prose or designs" do
    c1 = chapter("c1", "slot:chapter:s1", "v1", 1, false)
    c2 = chapter("c2", "slot:chapter:s2", "v1", 2, true)
    c3 = chapter("c3", "slot:chapter:s3", "v3", 3, false)
    snapshot = %{volumes: [volume("v1", 1, [c1, c2]), volume("v2", 2, []), volume("v3", 3, [c3])]}
    assert {:ok, page} = WorkArchiveService.position_page(snapshot, nil, 0)

    assert Enum.map(page.facts, & &1["ref"]) == [
             "volume:v1",
             "chapter:c1",
             "chapter:c2",
             "volume:v2",
             "volume:v3",
             "chapter:c3"
           ]

    chapters =
      page.facts |> Enum.map(& &1["data"]) |> Enum.filter(&Map.has_key?(&1, "chapter_seq"))

    assert Enum.map(chapters, &{&1["chapter_seq"], &1["volume_ref"]}) ==
             [{1, "volume:v1"}, {2, "volume:v1"}, {3, "volume:v3"}]

    assert Enum.map(chapters, & &1["has_prose"]) == [false, true, false]
    assert Enum.all?(chapters, &(&1["title"] == "渡口"))

    assert [%{"data" => %{"position_label" => "第2卷", "title" => "卷2", "children_known" => true}}] =
             Enum.filter(page.facts, &(&1["ref"] == "volume:v2"))

    refute Map.has_key?(page, :text)
    refute Enum.any?(page.facts, &Map.has_key?(&1, "material_version"))
  end

  test "relative position exposes gaps and existing later prose, not invented chapter identity or authorization" do
    first = chapter("c1", "slot:chapter:s1", "v1", 1, true)
    gap = chapter(nil, "slot:chapter:gap", "v1", 2, false)
    unwritten = chapter("c3", "slot:chapter:s3", "v1", 3, false)
    target = chapter(nil, "slot:chapter:target", "v1", 4, false)
    later = chapter("c5", "slot:chapter:s5", "v1", 5, true)

    rows =
      Enum.map([first, gap, unwritten, target, later], fn c ->
        %{c | chapter_seq_complete: false, position_label: "卷内第#{c.seq}章（全书章号未确定）"}
      end)

    snapshot = %{
      volumes: [volume(nil, 1, []), volume("v1", 2, rows), volume(nil, 3, [])],
      known_chapter_positions: 5,
      unknown_volume_positions: 2
    }

    assert {:ok, page} = WorkArchiveService.position_page(snapshot, target.slot_ref, 0)

    assert [
             %{
               "ref" => "slot:chapter:target",
               "data" => %{
                 "object_ref" => nil,
                 "chapter_seq_complete" => false,
                 "occupancy" => "empty",
                 "has_prose" => false,
                 "relative_position" => facts,
                 "position_label" => label
               }
             }
           ] = page.facts

    assert facts["prior_empty"] == 1
    assert facts["prior_unwritten"] == 1
    assert facts["prior_with_prose"] == 1
    assert facts["following_with_prose"] == 1
    assert facts["unknown_volumes_before"] == 1 and facts["unknown_volumes_after"] == 1
    assert facts["nearest_prior_prose"]["ref"] == "chapter:c1"
    assert facts["nearest_following_prose"]["ref"] == "chapter:c5"
    assert label =~ "全书章号未确定"
    refute Map.has_key?(page, :text)
    refute Enum.any?(page.facts, &Map.has_key?(&1, "material_version"))

    assert {:error, :structure_target_unavailable} =
             WorkArchiveService.position_page(snapshot, "chapter:missing", 0)

    assert {:ok, changed} =
             WorkArchiveService.position_page(
               put_in(
                 snapshot,
                 [:volumes, Access.at(1), :chapters, Access.at(4), :has_prose],
                 false
               ),
               target.slot_ref,
               0
             )

    refute changed.source_version == page.source_version
  end

  test "explicit writing target is supplied under the real goal and only its actual local context qualifies the proposal" do
    alias NovelApplication.{AgentTools, SessionHistory}
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.MessageCoverage
    alias NovelPersistence.ReadingProjectionRepo

    a = chapter("a", "slot:chapter:a", "v1", 1, true)
    preceding = chapter(nil, "slot:chapter:gap", "v1", 2, false)
    target = chapter(nil, "slot:chapter:target", "v1", 3, false)
    b = chapter("b", "slot:chapter:b", "v1", 4, true)

    snapshot = %{
      volumes: [volume("v1", 1, [a, preceding, target, b])],
      known_chapter_positions: 4,
      unknown_volume_positions: 0
    }

    assert {:ok, page} = WorkArchiveService.position_page(snapshot, target.slot_ref, 0)
    page = Map.merge(page, %{facet: "chapters", target_ref: target.slot_ref, work_id: "work"})
    goal = %{text: "补写中间的空位", source_ref: "author_input:t", version: 1}

    run = %{
      run_id: "run",
      work_id: "work",
      workspace_id: "work",
      session_id: "session",
      parent_turn_ref: "t",
      goal: goal
    }

    source =
      RequestIR.new(%{
        run: run,
        system: RequestIR.system_envelope(instructions: "创作", run_role: "authoring_agent"),
        messages: [],
        tools: AgentTools.specs()
      })

    args = %{
      "facet" => "chapters",
      "target_ref" => target.slot_ref,
      "for_operation" => "propose_prose"
    }

    assert {:ok, observation} =
             AgentTools.archive_observation(page, args, source, "position-read")

    assert observation.content["creation_target"]["goal_version"] == 1
    assert observation.content["creation_target"]["goal_source_ref"] == "author_input:t"
    assert observation.content["creation_target"]["position_label"] == "第3章"

    assert {:ok, ordinary} =
             AgentTools.archive_observation(
               page,
               Map.delete(args, "for_operation"),
               source,
               "ordinary"
             )

    refute Map.has_key?(ordinary.content, "creation_target")

    assert {:error, :prose_position_stale} =
             AgentTools.archive_observation(
               page,
               Map.put(args, "expected_chapter_seq", 4),
               source,
               "wrong-number"
             )

    messages = [
      RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
      RequestIR.message(:user, :author, [RequestIR.text_block(goal.text)], %{
        source_refs: [%{ref: goal.source_ref}]
      }),
      RequestIR.message(:assistant, :model, [
        RequestIR.tool_call_block("read_archive", args, "position-read", "read_archive/v11")
      ]),
      RequestIR.message(:tool, :tool_result, [
        RequestIR.observation_block("position-read", observation)
      ])
    ]

    source = %{source | messages: MessageCoverage.annotate(messages, run)}
    assert {:ok, selected} = RequestIR.select_supply(source)

    supplied_target = SessionHistory.supplied_creation_target(source, selected)

    assert Map.delete(supplied_target, "relative_position") ==
             observation.content["creation_target"]

    assert supplied_target["relative_position"]["prior_empty"] == 1
    assert supplied_target["relative_position"]["prior_unwritten"] == 0
    assert supplied_target["relative_position"]["following_with_prose"] == 1
    assert supplied_target["relative_position"]["nearest_prior_prose"]["position_label"] == "第1章"

    assert supplied_target["relative_position"]["nearest_following_prose"]["position_label"] ==
             "第4章"

    payload = %{
      "chapter_id" => "new",
      "mode" => "create",
      "target_path" => [
        %{"object_ref" => "chapter:new", "binding" => %{"slot_ref" => target.slot_ref}}
      ]
    }

    assert {:ok, bound} = NovelApplication.ProseTool.bind_prose_position(payload, selected)

    assert bound["position_basis"]["slot_ref"] == target.slot_ref
    assert :ok = ReadingProjectionRepo.verify_position_basis(snapshot, bound["position_basis"])
    assert :ok = NovelApplication.ProseTool.qualify_position_context(snapshot, bound, selected)

    assert {:error, {:prose_position_required, _}} =
             NovelApplication.ProseTool.qualify_position_context(snapshot, payload, selected)

    different_target = Map.put(payload, "target_path", [])

    assert {:ok, ^different_target} =
             NovelApplication.ProseTool.bind_prose_position(different_target, selected)

    refute Map.has_key?(different_target, "position_basis")

    assert :ok =
             NovelApplication.ProseTool.qualify_position_context(
               %{volumes: [], known_chapter_positions: 0},
               different_target,
               selected
             )

    # Passive ordinal changes far from the actual neighborhood are not a new
    # creative dependency. Moving the real following chapter before the target is.
    far_gap = chapter(nil, "slot:chapter:far-gap", "v1", 1, false)

    renumber = fn rows ->
      Enum.with_index(rows, 1)
      |> Enum.map(fn {row, seq} ->
        %{row | seq: seq, local_seq: seq, position_label: "第#{seq}章"}
      end)
    end

    shifted = %{
      snapshot
      | volumes: [volume("v1", 1, renumber.([far_gap, a, preceding, target, b]))],
        known_chapter_positions: 5
    }

    assert :ok = ReadingProjectionRepo.verify_position_basis(shifted, bound["position_basis"])

    assert {:ok, number_observation} =
             AgentTools.archive_observation(
               page,
               Map.put(args, "expected_chapter_seq", 3),
               source,
               "number"
             )

    assert {:error, :prose_position_stale} =
             ReadingProjectionRepo.verify_position_basis(
               shifted,
               number_observation.content["creation_target"]["basis"]
             )

    moved = %{snapshot | volumes: [volume("v1", 1, renumber.([b, a, preceding, target]))]}

    assert {:error, :prose_position_stale} =
             ReadingProjectionRepo.verify_position_basis(moved, bound["position_basis"])

    revoke =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            "work_id" => run.work_id,
            "coverage" => %{"observation:position-read" => %{"status" => "stale"}}
          })
        ],
        %{versions: %{"change_reason" => "observation_qualification_changed"}}
      )

    assert {:ok, _, revoked} = RequestIR.extend_supply(source, revoke)
    assert SessionHistory.supplied_creation_target(source, revoked) == nil

    assert {:ok, ^payload} = NovelApplication.ProseTool.bind_prose_position(payload, revoked)

    assert {:error, {:prose_position_required, _}} =
             NovelApplication.ProseTool.qualify_position_context(snapshot, payload, revoked)

    steered_source = put_in(source.run.goal["version"], 2)
    assert {:ok, steered} = RequestIR.select_supply(steered_source)
    assert SessionHistory.supplied_creation_target(source, steered) == nil

    assert {:error, {:prose_position_required, _}} =
             NovelApplication.ProseTool.qualify_position_context(snapshot, bound, steered)

    assert {:ok, rebound} = NovelApplication.ProseTool.bind_prose_position(payload, steered)

    assert {:error, {:prose_position_required, _}} =
             NovelApplication.ProseTool.qualify_position_context(snapshot, rebound, steered)

    refute Map.has_key?(
             NovelApplication.ProseTool.spec().input_schema["properties"],
             "position_observation_ref"
           )
  end

  test "explicit chapter selectors cannot silently resolve conflicting identities and ordinals" do
    alias NovelApplication.AgentTools
    current = chapter("c9", "slot:chapter:s9", "v1", 9, true)
    assert :ok = AgentTools.validate_read_chapter_selector(current, %{"chapter_id" => "c9"})

    assert :ok =
             AgentTools.validate_read_chapter_selector(current, %{
               "chapter_id" => "c9",
               "chapter_seq" => 9
             })

    assert {:error, {:chapter_selector_conflict, "第9章 渡口"}} =
             AgentTools.validate_read_chapter_selector(current, %{
               "chapter_id" => "c9",
               "chapter_seq" => 4
             })

    assert {:error, {:chapter_selector_conflict, _}} =
             AgentTools.validate_read_chapter_selector(
               %{current | chapter_seq_complete: false},
               %{"chapter_seq" => 9}
             )

    assert {:error, :invalid_chapter_seq} =
             AgentTools.validate_read_chapter_selector(current, %{
               "chapter_id" => "c9",
               "chapter_seq" => "9"
             })
  end

  test "backfill requires current supplied position while sequential and genuinely new targets remain available" do
    alias NovelApplication.ProseTool
    prior = chapter("c1", "slot:chapter:s1", "v1", 1, true)
    target = chapter("c2", "slot:chapter:s2", "v1", 2, false)
    later = chapter("c3", "slot:chapter:s3", "v1", 3, true)
    snapshot = %{volumes: [volume("v1", 1, [prior, target, later])], known_chapter_positions: 3}
    plan = %{"chapter_id" => "c2", "mode" => "create"}

    assert {:error, {:prose_position_required, "slot:chapter:s2"}} =
             ProseTool.qualify_position_context(snapshot, plan, nil)

    sequential = %{
      snapshot
      | volumes: [volume("v1", 1, [prior, target])],
        known_chapter_positions: 2
    }

    assert :ok = ProseTool.qualify_position_context(sequential, plan, nil)

    assert :ok =
             ProseTool.qualify_position_context(
               snapshot,
               %{"chapter_id" => "new", "mode" => "create"},
               nil
             )
  end

  test "structured position continuation is bound to the exact supplied selector, including aliases of the same target" do
    alias NovelApplication.AgentTools
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.MessageCoverage

    target = %{
      chapter("long", "slot:chapter:long", "v1", 1, false)
      | title: String.duplicate("甲\r\n", 5000)
    }

    snapshot = %{
      volumes: [volume("v1", 1, [target])],
      known_chapter_positions: 1,
      unknown_volume_positions: 0
    }

    first_page = fn selector, offset ->
      assert {:ok, page} = WorkArchiveService.position_page(snapshot, selector, offset)
      Map.merge(page, %{facet: "chapters", work_id: "work", target_ref: selector})
    end

    first = first_page.(target.ref, 0)
    assert first.next_offset > 0
    assert first.status == "partial"
    args = %{"facet" => "chapters", "target_ref" => target.ref}
    assert {:ok, observation} = AgentTools.archive_observation(first, args, nil, "first")

    run = %{
      work_id: "work",
      workspace_id: "work",
      session_id: "session",
      run_id: "run",
      parent_turn_ref: "turn"
    }

    messages = [
      RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
      RequestIR.message(:user, :author, [RequestIR.text_block("查看这一章的位置")]),
      RequestIR.message(:assistant, :model, [
        RequestIR.tool_call_block("read_archive", args, "first", "read_archive/v11")
      ]),
      RequestIR.message(:tool, :tool_result, [RequestIR.observation_block("first", observation)])
    ]

    request =
      RequestIR.new(%{
        context_scope: :session,
        run: run,
        system: RequestIR.system_envelope(run_role: "authoring_agent", instructions: "创作"),
        messages: MessageCoverage.annotate(messages, run),
        tools: AgentTools.specs()
      })

    assert {:ok, selected} = RequestIR.select_supply(request)
    alias_page = first_page.(target.slot_ref, first.next_offset)
    assert alias_page.source_version == first.source_version

    assert {:error, :archive_continuation_unavailable} =
             AgentTools.archive_observation(
               alias_page,
               Map.put(args, "target_ref", target.slot_ref),
               selected,
               "wrong"
             )

    next = first_page.(target.ref, first.next_offset)

    assert {:ok, next_observation} =
             AgentTools.archive_observation(
               next,
               Map.put(args, "offset", first.next_offset),
               selected,
               "next"
             )

    assert next_observation.content["facts"] == next.facts
    assert next_observation.content["target_ref"] == target.ref
    refute Map.has_key?(next_observation.content, "creation_target")
  end

  test "empty directory expresses actual absence rather than creating a volume reference" do
    assert {:ok, page} = WorkArchiveService.position_page(%{volumes: []}, nil, 0)
    assert page.facts == [] and page.refs == []
    assert page.status == "ok" and page.total == 0 and is_nil(page.next_offset)
  end

  test "outline modification requires actually supplied complete owner material, not a guessed ref" do
    alias NovelApplication.{AgentTools, OutlineTool}
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation
    alias NovelDomain.{Outline, OutlineProposal}

    snapshot = %{
      work_id: "work-1",
      main_outline: %{"synopsis" => "原大纲", "source_ref" => "artifact:a"},
      volumes: [],
      chapters: [],
      scenes: [],
      slots: []
    }

    target = Outline.main_ref(snapshot)

    {:ok, plan} =
      OutlineProposal.prepare(snapshot, %{
        "main_outline" => %{"target_ref" => target, "synopsis" => "修改大纲"}
      })

    basis = plan.payload["basis"]

    assert {:error, {:outline_read_required, ^target}} =
             OutlineTool.bind_basis(snapshot, basis, nil)

    {:ok, page} = WorkArchiveService.outline_page(snapshot, target, 0)
    call = "actual-outline-read"

    result = fn version, returned ->
      RequestIR.observation_block(call, %{
        status: if(returned == page.total, do: "ok", else: "partial"),
        source_refs: Enum.take(page.refs, returned),
        versions: Observation.version_binding(call, version),
        coverage: %{
          "kind" => "archive_fact_range",
          "offset" => 0,
          "returned" => returned,
          "total" => page.total
        },
        content: %{
          "tool" => "read_archive",
          "facet" => "outline",
          "target_ref" => target,
          "facts" => Enum.take(page.facts, returned)
        }
      })
    end

    request = fn observation ->
      source =
        RequestIR.new(%{
          run: %{run_id: "run-outline", work_id: snapshot.work_id, goal: %{text: "修改大纲"}},
          system: RequestIR.system_envelope(instructions: "基于实际材料创作", run_role: "creation_run"),
          messages: [
            RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
            RequestIR.message(:user, :author, [RequestIR.text_block("修改大纲")]),
            RequestIR.message(:assistant, :model, [
              RequestIR.tool_call_block(
                "read_archive",
                %{"facet" => "outline", "target_ref" => target},
                call,
                "read_archive/v11"
              )
            ]),
            RequestIR.message(:tool, :tool_result, [observation])
          ],
          tools: AgentTools.specs()
        })

      assert {:ok, actual} = RequestIR.select_supply(source)
      actual
    end

    assert {:ok, [%{"observation_refs" => ["observation:actual-outline-read"]}]} =
             OutlineTool.bind_basis(
               snapshot,
               basis,
               request.(result.(page.source_version, page.total))
             )

    assert {:error, {:outline_read_required, ^target}} =
             OutlineTool.bind_basis(
               snapshot,
               basis,
               request.(result.("stale-version", page.total))
             )

    assert {:error, {:outline_read_required, ^target}} =
             OutlineTool.bind_basis(
               snapshot,
               basis,
               request.(result.(page.source_version, 0))
             )
  end

  test "creation overview is navigation only, preserving empty positions and existing prose counts" do
    alias NovelApplication.{AgentTools, SessionHistory}
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.MessageCoverage
    alias NovelPersistence.WorkArchiveRepo

    first = chapter("c1", "slot:chapter:s1", "v1", 1, true)
    gap = chapter(nil, "slot:chapter:gap", "v1", 2, false)
    third = chapter("c3", "slot:chapter:s3", "v1", 3, false)

    snapshot = %{
      volumes: [volume("v1", 1, [first, gap, third]), volume(nil, 2, [])],
      known_chapter_positions: 3,
      unknown_volume_positions: 1
    }

    assert progress = WorkArchiveRepo.creation_progress(snapshot)

    assert progress == %{
             volumes: 1,
             volume_positions: 2,
             chapters: 2,
             chapter_positions: 3,
             unknown_volume_positions: 1,
             chapters_with_prose: 1
           }

    overview =
      Map.merge(progress, %{
        title: "雾渡",
        genre: nil,
        profile_configured: false,
        characters: 2,
        memory_items: 2,
        pending_decision_groups: 45
      })

    run = %{
      run_id: "new-run",
      work_id: "work",
      workspace_id: "work",
      session_id: "new-session",
      parent_turn_ref: "new-turn",
      goal: %{text: "写到哪儿了？", source_ref: "author_input:new-turn", version: 1}
    }

    messages =
      SessionHistory.minimal_base_messages("work", "new-turn", overview) ++
        [
          RequestIR.message(:user, :author, [RequestIR.text_block("写到哪儿了？")], %{
            source_refs: [%{ref: "author_input:new-turn"}]
          })
        ]

    assert length(messages) == 3

    ir =
      RequestIR.new(%{
        run: run,
        system: RequestIR.system_envelope(instructions: "创作", run_role: "authoring_agent"),
        messages: MessageCoverage.annotate(messages, run),
        tools: AgentTools.specs(),
        refs: %{base_refs: [%{ref: "work:work"}], observation_refs: []}
      })

    assert {:ok, selected} = RequestIR.select_supply(ir)
    assert selected.run.session_id == "new-session"
    [_, scope, _] = selected.messages
    [block] = scope.blocks

    assert block.content["facts"]["work"]["overview"] == %{
             "volumes" => 1,
             "volume_positions" => 2,
             "chapters" => 2,
             "chapter_positions" => 3,
             "unknown_volume_positions" => 1,
             "chapters_with_prose" => 1,
             "profile_configured" => false,
             "characters" => 2,
             "memory_items" => 2,
             "pending_decision_groups" => 45
           }

    assert block.content["operation_materials"] == %{}
    assert block.content["facts"]["work"]["ref"] == "work:work"
    refute Map.has_key?(block.content["facts"], "chapters")
    refute Map.has_key?(block.content["facts"], "characters")
    assert RequestIR.usable_observations(selected) == []
  end

  test "structured pending detail supplies the original idea but never formal literary material" do
    alias NovelApplication.AgentTools

    candidate = %{
      "artifact_id" => "old-setting",
      "artifact_type" => "world_setting",
      "adoption_status" => "TENTATIVE",
      "title" => "未定谜底",
      "source_session_id" => "old-session",
      "source_turn_ref" => "old-turn",
      "payload" => %{"title" => "未定谜底", "content" => "旧稿原文。\r\n未确认。"}
    }

    assert {:ok, page} = WorkArchiveService.pending_detail_page(candidate, 0)
    assert [%{"ref" => "artifact:old-setting", "data" => ^candidate} = fact] = page.facts
    assert page.refs == [%{"ref" => "artifact:old-setting"}]
    refute Map.has_key?(fact, "material_version")
    refute Map.has_key?(page, :text)

    page =
      Map.merge(page, %{facet: "pending", work_id: "work", target_ref: "artifact:old-setting"})

    args = %{"facet" => "pending", "target_ref" => "artifact:old-setting"}
    assert {:ok, observation} = AgentTools.archive_observation(page, args, nil, "old-read")
    assert observation.content["material_kind"] == "candidate_detail"
    assert observation.content["target_ref"] == "artifact:old-setting"

    assert NovelApplication.MaterialSource.key(observation) ==
             {:archive, "pending", "artifact:old-setting"}
  end

  test "a long pending original fragments its actual fields without granting canon or a complete object ref" do
    body = String.duplicate("甲\r\n\"e\u0301", 4000)

    candidate = %{
      "artifact_id" => "long-setting",
      "artifact_type" => "world_setting",
      "adoption_status" => "TENTATIVE",
      "title" => "旧稿",
      "source_session_id" => "old-session",
      "source_turn_ref" => "old-turn",
      "payload" => %{"content" => body, "tags" => ["甲、乙", ""], "title" => "旧稿"}
    }

    pages =
      Stream.unfold(0, fn
        nil ->
          nil

        offset ->
          assert {:ok, page} = WorkArchiveService.pending_detail_page(candidate, offset)
          {page, page.next_offset}
      end)
      |> Enum.to_list()

    assert length(pages) > 1
    assert Enum.all?(pages, &(&1.refs == [] and byte_size(Jason.encode!(&1.facts)) <= 18_000))
    assert length(Enum.uniq(Enum.map(pages, & &1.source_version))) == 1
    parts = Enum.flat_map(pages, & &1.facts)
    assert Enum.map(parts, & &1["part_index"]) == Enum.to_list(0..(length(parts) - 1))

    assert Enum.all?(
             parts,
             &(&1["ref"] == "artifact:long-setting" and not Map.has_key?(&1, "material_version"))
           )

    assert Enum.filter(parts, &(&1["path"] == ["payload", "content"]))
           |> Enum.map_join(& &1["value"]) == body

    assert [%{"value" => "甲、乙"}] = Enum.filter(parts, &(&1["path"] == ["payload", "tags", 0]))
    assert [%{"value" => ""}] = Enum.filter(parts, &(&1["path"] == ["payload", "tags", 1]))
  end

  test "revision families require actual parent proof and retain separate author options" do
    alias NovelPersistence.AdoptionRepository
    alias NovelDomain.ProseCandidate

    root = %{
      "artifact_id" => "root",
      "artifact_type" => "prose_fragment",
      "title" => "同名正文",
      "adoption_status" => "TENTATIVE",
      "source_session_id" => "session",
      "source_turn_ref" => "turn-root",
      "source_tool_result_ref" => "call-root",
      "payload" => %{
        "schema_version" => "prose-candidate/v3",
        "mode" => "append",
        "chapter_id" => "chapter-a",
        "base_hash" => "formal-base",
        "observation_refs" => ["observation:chapter-read"],
        "material_basis" => [],
        "body" => "原稿。"
      }
    }

    child = fn id, body ->
      root
      |> Map.merge(%{
        "artifact_id" => id,
        "source_turn_ref" => "turn-" <> id,
        "source_tool_result_ref" => "call-" <> id
      })
      |> Map.update!(
        "payload",
        &Map.merge(&1, %{
          "body" => body,
          "revision_of" => %{
            "artifact_ref" => "artifact:root",
            "base_hash" => ProseCandidate.body_hash("原稿。"),
            "source_session_id" => "session",
            "source_turn_ref" => "turn-root",
            "source_tool_result_ref" => "call-root"
          }
        })
      )
    end

    a = child.("a", "方案甲。")
    b = child.("b", "方案乙。")

    wrong_source =
      put_in(child.("c", "另一个版本。"), ["payload", "revision_of", "source_tool_result_ref"], "wrong")

    independent =
      root
      |> Map.put("artifact_id", "independent")
      |> put_in(["payload", "chapter_id"], "chapter-b")

    inbox = AdoptionRepository.inbox_projection([root, a, b, wrong_source, independent])
    assert inbox.current_decision_count == 3
    assert length(inbox.pending_adoptions) == 5
    assert inbox.resolved_adoptions == []
    groups = Map.new(inbox.pending_adoptions, &{&1["artifact_id"], &1["decision_group_ref"]})

    assert groups == %{
             "root" => "artifact:root",
             "a" => "artifact:root",
             "b" => "artifact:root",
             "c" => "artifact:c",
             "independent" => "artifact:independent"
           }

    assert Enum.all?(inbox.pending_adoptions, &(&1["adoption_status"] == "TENTATIVE"))
  end

  test "author attention changes only the current decision projection, never the original candidate" do
    alias NovelPersistence.AdoptionRepository

    entry = %{
      "artifact_id" => "idea",
      "artifact_type" => "world_setting",
      "title" => "未定构想",
      "adoption_status" => "TENTATIVE",
      "requires_adoption" => true,
      "source_interaction_id" => "row",
      "source_session_id" => "source-session",
      "source_turn_ref" => "turn",
      "payload" => %{"content" => "原始构想。"},
      "available_actions" => [%{"action_id" => "accept:idea", "action_type" => "accept"}]
    }

    initial = AdoptionRepository.inbox_projection([entry])
    assert initial.current_decision_count == 1
    [offered] = initial.pending_adoptions
    defer = Enum.find(offered["available_actions"], &(&1["action_type"] == "defer_candidate"))

    choice = %{
      "artifact_ref" => "artifact:idea",
      "source_interaction_id" => "row",
      "source_session_id" => "source-session",
      "source_turn_ref" => "turn",
      "action_id" => defer["action_id"],
      "action_type" => "defer_candidate",
      "deferred" => true,
      "revision" => 1,
      "decision_ref" => "interaction:defer",
      "session_id" => "active-session"
    }

    other = Map.merge(entry, %{"artifact_id" => "new-idea", "source_interaction_id" => "new-row"})

    pending =
      AdoptionRepository.inbox_projection([entry, other], MapSet.new(), %{
        "artifact:idea" => choice
      })

    assert pending.current_decision_count == 1
    assert pending.deferred_candidate_count == 1
    assert pending.reference_candidate_count == 0
    assert pending.resolved_adoptions == []
    [paused, fresh] = pending.pending_adoptions
    assert paused["attention_reason"] == "author_deferred"
    assert paused["adoption_status"] == "TENTATIVE"
    assert paused["payload"] == entry["payload"]
    assert Enum.any?(paused["available_actions"], &(&1["action_id"] == "accept:idea"))
    refute fresh["attention_reason"]
    resume = Enum.find(paused["available_actions"], &(&1["action_type"] == "resume_candidate"))
    assert String.ends_with?(resume["action_id"], "interaction:defer")
    assert resume["action_id"] != defer["action_id"]

    resumed = %{
      choice
      | "deferred" => false,
        "revision" => 2,
        "action_id" => resume["action_id"],
        "action_type" => "resume_candidate",
        "decision_ref" => "interaction:resume"
    }

    result =
      AdoptionRepository.inbox_projection([entry], MapSet.new(), %{"artifact:idea" => resumed})

    assert result.current_decision_count == 1
    assert result.deferred_candidate_count == 0
    [active] = result.pending_adoptions
    refute active["attention_reason"]
    next_defer = Enum.find(active["available_actions"], &(&1["action_type"] == "defer_candidate"))
    assert next_defer["action_id"] != defer["action_id"]

    wrong_source = Map.put(choice, "source_interaction_id", "different-row")

    assert AdoptionRepository.inbox_projection([entry], MapSet.new(), %{
             "artifact:idea" => wrong_source
           }).current_decision_count == 1

    resolved = Map.merge(entry, %{"adoption_status" => "DISCARDED", "available_actions" => []})

    ended =
      AdoptionRepository.inbox_projection([resolved], MapSet.new(), %{"artifact:idea" => choice})

    assert ended.current_decision_count == 0
    assert ended.deferred_candidate_count == 0
    assert ended.pending_adoptions == []
    assert [closed] = ended.resolved_adoptions
    assert closed["adoption_status"] == "DISCARDED"
  end

  test "a selected adopted solution ends attention only after explicit author closure" do
    alias NovelPersistence.AdoptionRepository

    entry = %{
      "artifact_id" => "old",
      "artifact_type" => "world_setting",
      "adoption_status" => "TENTATIVE",
      "requires_adoption" => true,
      "source_interaction_id" => "row",
      "source_session_id" => "session",
      "source_turn_ref" => "turn",
      "payload" => %{"content" => "旧构想。"},
      "available_actions" => [%{"action_id" => "accept:old", "action_type" => "accept"}]
    }

    solution = %{
      "artifact_ref" => "artifact:new",
      "decision_ref" => "interaction:adopted",
      "title" => "已采纳方案",
      "source_delivered_at" => "2026-12-11T12:00:00Z"
    }

    independent =
      Map.merge(entry, %{"artifact_id" => "independent", "source_interaction_id" => "other-row"})

    source = %{
      "candidate_ref" => "artifact:old",
      "source_interaction_ref" => "interaction:row",
      "source_session_id" => "session",
      "source_turn_ref" => "turn",
      "action_id" => "discuss_candidate:old",
      "action_type" => "discuss_candidate"
    }

    submitted = %{
      {"book", "next", "review"} => %{
        "agent_run_id" => "run",
        "submission" => %{
          "kind" => "adoption_reconsideration",
          "source" => Map.put(source, "work_id", "book")
        }
      }
    }

    successor = %{
      "artifact_id" => "new",
      "title" => "已采纳方案",
      "artifact_type" => "world_setting",
      "payload" => %{"content" => "新方案。"},
      "adoption_status" => "ACCEPTED",
      "source_session_id" => "next",
      "source_interaction_id" => "proposal",
      "source_turn_ref" => "review",
      "source_tool_result_ref" => "call",
      "source_delivered_at" => "2026-12-11T12:00:00Z",
      "reconsideration_context" => %{
        "work_id" => "book",
        "session_id" => "next",
        "turn_ref" => "review",
        "run_id" => "run",
        "source" => source
      }
    }

    decisions = %{
      "artifact:new" => %{
        "decision_id" => "adopted",
        "action_type" => "accept",
        "adoption_status" => "ACCEPTED",
        "source_session_id" => "next",
        "source_interaction_id" => "proposal",
        "source_turn_ref" => "review",
        "source_tool_result_ref" => "call",
        "adopted_effect" => %{"kind" => "world_setting"}
      }
    }

    records = [entry, independent, successor]
    missing = AdoptionRepository.inbox_projection(records, MapSet.new(), %{}, %{}, decisions)

    refute Enum.any?(
             hd(missing.pending_adoptions)["available_actions"],
             &(&1["action_type"] == "close_candidate")
           )

    before =
      AdoptionRepository.inbox_projection(records, MapSet.new(), %{}, submitted, decisions)

    assert [reviewed] = before.resolved_adoptions
    assert reviewed["discussion_source"]["artifact_ref"] == "artifact:old"
    assert reviewed["decision_group_ref"] == "artifact:new"
    refute reviewed["revision_source"]

    # 讨论规则时顺带形成的人物创意有讨论来历，不能用它的采纳回执结束规则。
    character =
      Map.merge(successor, %{
        "artifact_type" => "character_seed",
        "payload" => %{"name" => "守桥人", "mode" => "create"}
      })

    character_receipt =
      put_in(decisions, ["artifact:new", "adopted_effect"], %{"kind" => "character"})

    related =
      AdoptionRepository.inbox_projection(
        [entry, character],
        MapSet.new(),
        %{},
        submitted,
        character_receipt
      )

    assert [person] = related.resolved_adoptions
    assert person["discussion_source"]["artifact_ref"] == "artifact:old"
    assert person["decision_group_ref"] == "artifact:new"

    refute Enum.any?(
             hd(related.pending_adoptions)["available_actions"],
             &(&1["action_type"] == "close_candidate")
           )

    assert before.current_decision_count == 2
    [offered, other] = before.pending_adoptions
    refute offered["attention_reason"]

    assert [close] =
             Enum.filter(offered["available_actions"], &(&1["action_type"] == "close_candidate"))

    assert close["solution"] == solution
    refute Enum.any?(other["available_actions"], &(&1["action_type"] == "close_candidate"))

    closure = %{
      "artifact_ref" => "artifact:old",
      "source_interaction_id" => "row",
      "source_session_id" => "session",
      "source_turn_ref" => "turn",
      "action_id" => close["action_id"],
      "action_type" => "close_candidate",
      "revision" => 1,
      "deferred" => false,
      "decision_ref" => "interaction:closure",
      "session_id" => "active",
      "solution" => solution
    }

    after_close =
      AdoptionRepository.inbox_projection(
        records,
        MapSet.new(),
        %{"artifact:old" => closure},
        submitted,
        decisions
      )

    assert after_close.current_decision_count == 1
    assert after_close.reference_candidate_count == 1
    assert after_close.resolved_adoptions == [reviewed]
    [closed, unaffected] = after_close.pending_adoptions
    assert closed["adoption_status"] == "TENTATIVE"
    assert closed["attention_reason"] == "author_resolved_by_successor"
    assert closed["payload"] == entry["payload"]
    assert closed["author_attention"]["solution"] == solution
    assert Enum.map(closed["available_actions"], & &1["action_type"]) == ["discuss_candidate"]
    refute unaffected["attention_reason"]
  end

  test "pending directory discovers distinct same-title candidates from multiple sessions without losing entries at page boundaries" do
    alias NovelApplication.{AgentTools, CreativeMaterialBasis}
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.MessageCoverage

    records =
      for i <- 1..45 do
        %{
          "artifact_id" => "candidate-#{i}",
          "artifact_type" => "prose_fragment",
          "adoption_status" => "TENTATIVE",
          "available_actions" => [],
          "title" => "还",
          "source_delivered_at" =>
            DateTime.to_iso8601(DateTime.add(~U[2026-12-11 04:32:00Z], i, :second)),
          "source_session_id" => "9e8e8395-5da7-492c-9ddc-d2eba27e1ed#{rem(i, 2)}",
          "source_turn_ref" =>
            "message_fb4d7bd0-262f-49c9-a970-#{String.pad_leading(Integer.to_string(i), 12, "0")}",
          "payload" => %{
            "mode" => "create",
            "chapter_title" => "还",
            "chapter_seq" => 5,
            "chapter_seq_complete" => true,
            "chapter_id" => "unmaterialized-#{i}",
            "body" => "不得供应的正文#{i}"
          }
        }
      end

    original =
      hd(records)
      |> Map.put("source_tool_result_ref", "first-call")
      |> Map.put("payload", %{
        "schema_version" => "prose-candidate/v3",
        "mode" => "append",
        "chapter_seq" => 5,
        "chapter_seq_complete" => true,
        "chapter_title" => "还",
        "material_basis" => [],
        "observation_refs" => ["observation:read"],
        "chapter_id" => "chapter",
        "base_hash" => "first-version",
        "body" => "未定稿。"
      })

    revised =
      records
      |> Enum.at(1)
      |> Map.put("payload", Map.put(original["payload"], "body", "另一版。"))
      |> put_in(["payload", "revision_of"], %{
        "artifact_ref" => "artifact:candidate-1",
        "base_hash" => NovelDomain.ProseCandidate.body_hash("未定稿。"),
        "source_session_id" => original["source_session_id"],
        "source_turn_ref" => original["source_turn_ref"],
        "source_tool_result_ref" => "first-call"
      })

    records = [original, revised | Enum.drop(records, 2)]
    inbox = NovelPersistence.AdoptionRepository.inbox_projection(records)
    [first, second, third | _] = inbox.pending_adoptions
    refute Map.has_key?(first, "revision_source")
    refute Map.has_key?(third, "revision_source")

    assert second["revision_source"] == %{
             "artifact_ref" => "artifact:candidate-1",
             "title" => "还",
             "source_delivered_at" => original["source_delivered_at"]
           }

    entries = WorkArchiveService.pending_entries(inbox.pending_adoptions)

    pages =
      Stream.unfold(0, fn
        nil ->
          nil

        offset ->
          assert {:ok, page} = WorkArchiveService.fact_page(entries, offset)
          {page, page.next_offset}
      end)
      |> Enum.to_list()

    assert length(pages) > 1

    assert Enum.flat_map(pages, & &1.facts) == entries

    assert Enum.flat_map(pages, &Enum.map(&1.refs, fn ref -> ref["ref"] end)) ==
             Enum.map(1..45, &"artifact:candidate-#{&1}")

    assert Enum.uniq(Enum.map(pages, & &1.source_version)) |> length() == 1
    assert Enum.at(entries, 0)["data"]["source_delivered_at"] == "2026-12-11T04:32:01Z"
    assert Enum.at(entries, 1)["data"]["source_delivered_at"] == "2026-12-11T04:32:02Z"
    assert Enum.at(entries, 1)["data"]["revision_source"] == second["revision_source"]
    assert Enum.count(entries, &is_map(&1["data"]["revision_source"])) == 1

    for page <- pages do
      refute Map.has_key?(page, :text)

      for fact <- page.facts do
        assert fact["data"]["adoption_status"] == "TENTATIVE"
        assert fact["data"]["chapter_seq_at_proposal"] == 5
        assert is_binary(fact["data"]["source_delivered_at"])
        refute Map.has_key?(fact["data"], "payload")
        refute Map.has_key?(fact, "material_version")
        refute Jason.encode!(fact) =~ "不得供应的正文"
        refute Jason.encode!(fact) =~ "unmaterialized"
      end
    end

    assert {:ok, empty} = WorkArchiveService.fact_page(WorkArchiveService.pending_entries([]), 0)
    assert empty.facts == [] and empty.refs == []
    assert empty.total == 0 and empty.status == "ok"

    first = hd(pages) |> Map.merge(%{facet: "pending", work_id: "work"})
    args = %{"facet" => "pending"}
    assert {:ok, observation} = AgentTools.archive_observation(first, args, nil, "pending-read")
    assert observation.content["material_kind"] == "candidate_directory"

    run = %{
      run_id: "run-pending",
      work_id: "work",
      workspace_id: "work",
      session_id: "new-session",
      parent_turn_ref: "turn",
      goal: %{text: "之前有没有草稿？", source_ref: "author_input:turn", version: 1}
    }

    messages = [
      RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
      RequestIR.message(:user, :author, [RequestIR.text_block("之前有没有草稿？")], %{
        source_refs: [%{ref: "author_input:turn"}]
      }),
      RequestIR.message(:assistant, :model, [
        RequestIR.tool_call_block("read_archive", args, "pending-read", "read_archive/v11")
      ]),
      RequestIR.message(:tool, :tool_result, [
        RequestIR.observation_block("pending-read", observation)
      ])
    ]

    request =
      RequestIR.new(%{
        run: run,
        system: RequestIR.system_envelope(instructions: "创作", run_role: "authoring_agent"),
        messages: MessageCoverage.annotate(messages, run),
        tools: AgentTools.specs()
      })

    assert {:ok, supplied} = RequestIR.select_supply(request)

    assert {:error, {:creative_material_required, _}} =
             CreativeMaterialBasis.bind("work", supplied, [
               %{
                 "observation_ref" => "observation:pending-read",
                 "source_ref" => "artifact:candidate-1"
               }
             ])
  end
end

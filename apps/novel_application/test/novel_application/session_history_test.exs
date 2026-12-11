defmodule NovelApplication.SessionHistoryTest do
  use ExUnit.Case, async: true

  alias NovelApplication.SessionHistory
  alias NovelCommon.RequestIR

  test "fact pages keep short independent objects whole, preserve original bytes and bind the full snapshot" do
    alias NovelApplication.WorkArchiveService

    entries = [
      %{
        "ref" => "character:first",
        "material_version" => "v1",
        "data" => %{"name" => "沈砚", "summary" => String.duplicate("甲", 5200) <> "\r"}
      },
      %{
        "ref" => "character:second",
        "material_version" => "v2",
        "data" => %{"name" => "沈砚", "summary" => String.duplicate("乙", 1800) <> "\r\n[id=作者原文]"}
      },
      %{
        "ref" => "character:last",
        "material_version" => "v3",
        "data" => %{"name" => "另一位", "summary" => "原文e\u0301"}
      }
    ]

    assert {:ok, first} = WorkArchiveService.fact_page(entries, 0)
    assert first.facts == [hd(entries)]
    assert first.status == "partial" and first.next_offset == 1
    assert first.refs == [Map.take(hd(entries), ["ref", "material_version"])]
    assert {:ok, last} = WorkArchiveService.fact_page(entries, first.next_offset)
    assert last.facts == tl(entries)
    assert last.status == "partial" and is_nil(last.next_offset)
    assert last.source_version == first.source_version
    assert first.facts ++ last.facts == entries
    assert first.returned + last.returned == first.total
    assert first.total == 3
    refute Map.has_key?(first, :text)

    changed = List.update_at(entries, 2, &put_in(&1, ["data", "summary"], "另一位的新设定"))
    assert {:ok, page} = WorkArchiveService.fact_page(changed, 0)
    assert page.facts == first.facts
    refute page.source_version == first.source_version
    assert {:error, :offset_out_of_range} = WorkArchiveService.fact_page(entries, first.total)

    assert {:ok, whole} = WorkArchiveService.fact_page([List.last(entries)], 0)
    assert whole.status == "ok" and is_nil(whole.next_offset)
    assert whole.refs == [Map.take(List.last(entries), ["ref", "material_version"])]
  end

  test "search observation keeps actual hit identity, name, chapter sequence and exact snippet together" do
    alias NovelApplication.AgentTools

    hits = [
      %{
        chapter_id: "a",
        chapter_title: "渡口",
        chapter_seq: 1,
        chapter_seq_complete: true,
        position_label: "第1章",
        slot_ref: "slot:chapter:a",
        literal_match_count: 2,
        snippet: "「信」[id=作者原文]",
        source_hash: :crypto.hash(:sha256, "信，作者原文，另一封信") |> Base.encode16(case: :lower)
      },
      %{
        chapter_id: "b",
        chapter_title: "渡口",
        chapter_seq: 2,
        chapter_seq_complete: true,
        position_label: "第2章",
        slot_ref: "slot:chapter:b",
        literal_match_count: 1,
        snippet: "另一封「信」",
        source_hash: :crypto.hash(:sha256, "另一封信") |> Base.encode16(case: :lower)
      }
    ]

    observation =
      AgentTools.search_observation("信", "search", %{
        hits: hits,
        more_chapters: true,
        source_version: "version-1"
      })

    assert observation.status == "partial"

    assert observation.coverage == %{
             "kind" => "search_snippets",
             "returned" => 2,
             "more_chapters" => true
           }

    assert Enum.map(observation.source_refs, &Map.delete(&1, :material_version)) == [
             %{
               ref: "chapter:a",
               label: "渡口",
               chapter_seq: 1,
               chapter_seq_complete: true,
               position_label: "第1章",
               slot_ref: "slot:chapter:a"
             },
             %{
               ref: "chapter:b",
               label: "渡口",
               chapter_seq: 2,
               chapter_seq_complete: true,
               position_label: "第2章",
               slot_ref: "slot:chapter:b"
             }
           ]

    assert [first, second] = Enum.map(observation.source_refs, & &1.material_version)
    assert is_binary(first) and is_binary(second) and first != second

    assert observation.content["hits"] == [
             %{
               "ref" => "chapter:a",
               "literal_match_count" => 2,
               "position_label" => "第1章",
               "snippet" => "「信」[id=作者原文]"
             },
             %{
               "ref" => "chapter:b",
               "literal_match_count" => 1,
               "position_label" => "第2章",
               "snippet" => "另一封「信」"
             }
           ]

    refute observation.content["summary"] =~ "chapter:"
    assert observation.versions == %{"observation:search" => "version-1"}

    block = RequestIR.observation_block("search", observation)
    assert :ok = RequestIR.Observation.validate(block)
    encoded = RequestIR.Projection.structured_content(block) |> Jason.decode!()
    assert encoded["data"]["source_refs"] == RequestIR.json_value(observation.source_refs)
    assert encoded["data"]["content"]["hits"] == observation.content["hits"]

    empty =
      AgentTools.search_observation("信", "empty", %{
        hits: [],
        more_chapters: false,
        source_version: "version-1"
      })

    assert empty.source_refs == []
    assert empty.content["hits"] == []
    assert empty.content["hit_count"] == 0
    assert empty.versions == %{"observation:empty" => "version-1"}
  end

  test "unchanged material feedback follows actual supplied exchanges and never infers progress from identity alone" do
    alias NovelApplication.AgentTools
    alias NovelCommon.RequestIR.Observation

    run = %{
      work_id: "work-1",
      workspace_id: "work-1",
      session_id: "session-1",
      run_id: "run-1",
      parent_turn_ref: "turn-1"
    }

    select = fn history ->
      {source, _} = history_source(run, "逐项核查正文线索", history)
      {:ok, selected} = RequestIR.select_supply(source)
      selected
    end

    exchange = fn calls, observations ->
      [
        RequestIR.message(:assistant, :model, calls),
        RequestIR.message(:tool, :tool_result, observations)
      ]
    end

    search = fn id, query, version ->
      call = RequestIR.tool_call_block("search_prose", %{"query" => query}, id)

      block =
        RequestIR.observation_block(
          id,
          AgentTools.search_observation(query, id, %{
            hits: [],
            more_chapters: false,
            source_version: version
          })
        )

      {call, block}
    end

    {a, oa} = search.("a", "线索", "v1")
    {b, ob} = search.("b", "线索", "v1")
    {c, oc} = search.("c", "线索", "v1")
    prior = exchange.([a], [oa])

    # A verification read is allowed; identical outcome does not mean completion.
    assert {[marked], nil} = AgentTools.repeat_feedback(select.(prior), [b], [ob])
    assert marked.content["progress_feedback"]["previous_call_ref"] == "a"
    assert Observation.source_version(marked) == "v1"
    assert Map.delete(marked.content, "progress_feedback") == ob.content

    history = prior ++ exchange.([b], [marked])
    actual = select.(history)

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:ok, wire} = RequestIR.Projection.project(actual, target)
      assert Jason.encode!(wire) =~ "progress_feedback"
    end

    assert {[final],
            [
              %{
                "call_ref" => "c",
                "previous_call_ref" => "b",
                "tool" => "search_prose",
                "kind" => "unchanged_read"
              }
            ]} =
             AgentTools.repeat_feedback(actual, [c], [oc])

    assert final.content["progress_feedback"]["previous_call_ref"] == "b"

    # The same zero-hit result for a different query, version or coverage is not
    # evidence of a loop; a new candidate alongside a repeat is independent progress.
    for {call, obs} <- [
          search.("c", "另一条线索", "v1"),
          search.("c", "线索", "v2"),
          {c, put_in(oc, [:coverage, "more_chapters"], true)},
          {c, %{oc | versions: %{}}}
        ] do
      assert {[obs], nil} == AgentTools.repeat_feedback(actual, [call], [obs])
    end

    proposal =
      AgentTools.execute(
        "propose_character",
        %{"name" => "沈砚", "summary" => "第二版", "used_materials" => []},
        "candidate",
        %{work_id: "work-1", turn_id: "turn-1"}
      )

    proposal_call =
      RequestIR.tool_call_block(
        "propose_character",
        %{"name" => "沈砚", "summary" => "第二版", "used_materials" => []},
        "candidate"
      )

    proposal_obs = RequestIR.observation_block("candidate", proposal.observation)

    assert {[_repeat, ^proposal_obs], nil} =
             AgentTools.repeat_feedback(actual, [c, proposal_call], [oc, proposal_obs])

    new_author =
      RequestIR.message(:user, :author, [RequestIR.text_block("请重新确认")], %{
        source_refs: [%{ref: "author_input:turn-2"}]
      })

    assert {[oc], nil} == AgentTools.repeat_feedback(select.(history ++ [new_author]), [c], [oc])

    # Deterministic rejection comes from the tool's actual validation, not its
    # natural-language error similarity or transport uncertainty.
    invalid = fn id, facet ->
      args = %{"facet" => facet}
      call = RequestIR.tool_call_block("read_archive", args, id)
      obs = AgentTools.execute("read_archive", args, id, %{work_id: "work-1"}).observation
      {call, RequestIR.observation_block(id, obs)}
    end

    {ea, eoa} = invalid.("error-a", "not-a-facet")
    {eb, eob} = invalid.("error-b", "not-a-facet")
    {ec, eoc} = invalid.("error-c", "not-a-facet")
    errors = exchange.([ea], [eoa])
    assert eoa.retryable == false
    assert {[marked_error], nil} = AgentTools.repeat_feedback(select.(errors), [eb], [eob])
    actual_error = select.(errors ++ exchange.([eb], [marked_error]))

    assert {[_], [%{"kind" => "unchanged_rejection", "call_ref" => "error-c"}]} =
             AgentTools.repeat_feedback(actual_error, [ec], [eoc])

    {changed, changed_obs} = invalid.("error-c", "another-facet")

    assert {[changed_obs], nil} ==
             AgentTools.repeat_feedback(actual_error, [changed], [changed_obs])

    unknown_retry = %{eoc | retryable: nil}

    assert {[unknown_retry], nil} ==
             AgentTools.repeat_feedback(actual_error, [ec], [unknown_retry])
  end

  test "candidate receipt describes only the generated event and keeps the actual title and identity" do
    alias NovelApplication.AgentTools

    result =
      AgentTools.execute(
        "propose_character",
        %{"name" => "沈砚", "summary" => "原话：ref 与 UUID", "used_materials" => []},
        "candidate-call",
        %{work_id: "work-1", turn_id: "turn-1"}
      )

    assert result.artifact["title"] == "沈砚"
    assert result.artifact["payload"]["summary"] == "原话：ref 与 UUID"
    assert result.artifact["adoption_status"] == "TENTATIVE"
    id = result.artifact["artifact_id"]
    assert result.observation.source_refs == [%{ref: "artifact:#{id}", label: "沈砚"}]
    assert result.observation.content["artifact_id"] == id
    assert result.observation.content["artifact_type"] == "character_seed"
    assert result.observation.content["material_kind"] == "proposal_receipt"
    assert result.observation.content["status"] == "tentative_created"
    refute Map.has_key?(result.observation.content, "tool")
    refute result.observation.content["summary"] =~ id
    assert AgentTools.mutable_source(result.observation) == nil
  end

  test "summary maintenance reads the actual committed version and skips obsolete, empty and already summarized bodies" do
    alias NovelApplication.ChapterSummaryMaintenance

    chapter = %{
      id: "actual",
      title: "渡口",
      source_hash: "current",
      content: "  原文。\r\n",
      chapter_summary: nil
    }

    assert {:ok, %{prose_text: "  原文。\r\n", source_hash: "current", source_ref: "chapter:actual"}} =
             ChapterSummaryMaintenance.maintenance_input(chapter, "current")

    assert {:error, :stale_prose_base} =
             ChapterSummaryMaintenance.maintenance_input(chapter, "old")

    assert {:error, :summary_already_current} =
             ChapterSummaryMaintenance.maintenance_input(
               %{chapter | chapter_summary: "已有效"},
               "current"
             )

    assert {:error, :empty_prose} =
             ChapterSummaryMaintenance.maintenance_input(
               %{chapter | content: "\r\n  "},
               "current"
             )
  end

  test "automatic chapter summary is an application task, not a fabricated author message" do
    alias NovelApplication.ChapterSummaryMaintenance

    prose = "沈砚读信。\r\n原文保留 ref、[id=合法设定]。"
    hash = :crypto.hash(:sha256, prose) |> Base.encode16(case: :lower)

    request =
      ChapterSummaryMaintenance.summary_request(%{
        chapter_title: "渡口",
        prose_text: prose,
        source_ref: "chapter:actual",
        source_hash: hash
      })

    assert request.context_scope == :operation
    assert request.run[:profile_ref] == "chapter_summarizer"
    refute Map.has_key?(request.run, :run_id)

    assert [
             %{
               role: "scope_update",
               provenance: "application",
               blocks: [%{type: "scope", content: material}],
               source_refs: refs,
               base_refs: refs
             }
           ] = request.messages

    assert refs == [%{ref: "chapter:actual", label: "渡口", version: hash}]

    assert material == %{
             "facts" => %{
               "chapters" => [
                 %{
                   "ref" => "chapter:actual",
                   "title" => "渡口",
                   "source_hash" => hash,
                   "prose_text" => prose
                 }
               ]
             },
             "coverage" => %{"chapter:actual" => %{"status" => "complete"}}
           }

    assert request.tools == []
    assert :ok = RequestIR.validate(request)
    assert {:ok, selected} = RequestIR.select_supply(request)

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:error, :unselected_request} = RequestIR.Projection.project(request, target)
      assert {:ok, wire} = RequestIR.Projection.project(selected, target)
      assert {:ok, ^wire} = RequestIR.Projection.project(selected, target)

      [item] =
        case target do
          "chat_completions" -> Enum.filter(wire.messages, &(&1.role == "user"))
          "anthropic_messages" -> wire.messages
          "responses_api" -> wire.input
        end

      text =
        case item.content do
          text when is_binary(text) -> text
          [%{text: text}] -> text
        end

      assert text =~ "应用数据"
      assert Jason.decode!(List.last(String.split(text, "\n"))) == material
    end
  end

  test "chapter observation version includes supplied metadata, not just prose bytes" do
    alias NovelApplication.AgentTools

    chapter = %{
      base_hash: "draft-v1",
      seq: 1,
      title: "旧账",
      summary: "旧纲",
      chapter_summary: "旧摘要",
      scenes: [%{id: "scene1", seq: 1}]
    }

    baseline = AgentTools.chapter_material_version(chapter)

    for {key, value} <- [
          {:title, "新名"},
          {:summary, "新纲"},
          {:chapter_summary, "新摘要"},
          {:seq, 2},
          {:base_hash, "draft-v2"},
          {:scenes, [%{id: "scene1", seq: 2}]}
        ] do
      refute AgentTools.chapter_material_version(Map.put(chapter, key, value)) == baseline
    end
  end

  test "author decision delivery follows actual session and supplied proposal identity, preserves history and Base" do
    alias NovelApplication.AgentTools

    run = %{
      run_id: "run-a",
      work_id: "work-1",
      workspace_id: "work-1",
      session_id: "session-a",
      parent_turn_ref: "turn-a"
    }

    args = %{"name" => "沈砚", "summary" => "35岁", "used_materials" => []}

    proposal =
      AgentTools.execute("propose_character", args, "proposal", %{
        work_id: "work-1",
        turn_id: "turn-a"
      })

    id = proposal.artifact["artifact_id"]
    ref = "artifact:#{id}"

    {source, messages} =
      history_source(run, "讨论人物", [
        RequestIR.message(:assistant, :model, [
          RequestIR.tool_call_block("propose_character", args, "proposal")
        ]),
        RequestIR.message(:tool, :tool_result, [
          RequestIR.observation_block("proposal", proposal.observation)
        ])
      ])

    action = %{
      "decision_id" => "decision-1",
      "work_id" => "work-1",
      "session_id" => "session-b",
      "source_session_id" => "session-a",
      "source_turn_ref" => "turn-a",
      "source_interaction_id" => "source-interaction",
      "source_tool_result_ref" => "proposal",
      "artifact_ref" => ref,
      "title" => "沈砚",
      "artifact_type" => "character_seed",
      "action_id" => "edit_then_accept:#{id}",
      "action_type" => "edit_then_accept",
      "adoption_status" => "EDITED_ACCEPTED",
      "edited_content" => "42岁\r\n作者原话",
      "adopted_effect" => %{"kind" => "character", "character_id" => "character-1"},
      "occurred_at" => "2026-12-08T12:00:00Z"
    }

    parent = self()

    read = fn "work-1", "session-a", proposals, delivered ->
      assert proposals == [
               %{
                 artifact_ref: ref,
                 source_session_id: "session-a",
                 source_turn_ref: "turn-a",
                 source_tool_result_ref: "proposal"
               }
             ]

      send(parent, {:decision_read, delivered})
      {:ok, if(ref in delivered, do: [], else: [action])}
    end

    commit = fn sequence, message ->
      send(parent, {:decision_commit, sequence, message})
      {:ok, 1}
    end

    no_mutable = fn _, _ -> flunk("proposal is not a mutable work read") end

    assert {:ok, actual, _} =
             SessionHistory.prepare_execution(
               source,
               commit,
               no_mutable,
               read,
               &fixed_formal_basis/1
             )

    assert_receive {:decision_read, []}
    assert_receive {:decision_commit, 5, supplied}
    assert supplied.canonical_ref.sequence == 6
    assert supplied.source_refs == [%{ref: "interaction:decision-1"}]
    assert hd(supplied.blocks).content["author_decisions"] == [action]
    assert_receive {:decision_commit, 6, basis_message}

    assert hd(basis_message.blocks).content["formal_context_basis"] ==
             elem(fixed_formal_basis("work-1"), 1)

    assert RequestIR.Scope.active_supply(actual) == Enum.at(messages, 1)
    assert source.messages == messages

    assert RequestIR.Observation.visible_observations(actual)
           |> Enum.map(& &1.content["artifact_id"]) == [id]

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:ok, body} = RequestIR.Projection.project(actual, target)
      wire = Jason.encode!(body)
      assert wire =~ "已提交的真实作者裁决"
      assert wire =~ "EDITED_ACCEPTED"
      assert wire =~ "42岁"
      assert wire =~ "35岁"
      assert wire =~ "session-b"
    end

    next = %{source | messages: messages ++ [supplied, basis_message]}

    assert {:ok, again, _} =
             SessionHistory.prepare_execution(
               next,
               commit,
               no_mutable,
               read,
               &fixed_formal_basis/1
             )

    assert_receive {:decision_read, [^ref]}
    refute_receive {:decision_commit, _, _}, 0

    assert Enum.count(
             again.messages,
             &(get_in(&1, [:versions, "change_reason"]) == "author_decision_committed")
           ) == 1

    recorded =
      NovelPersistence.InteractionRepo.adoption_resolution_fact(
        %{
          id: "source-interaction",
          workspace_id: "work-1",
          session_id: "session-a",
          turn_id: "turn-a"
        },
        proposal.artifact,
        "DISCARDED",
        %{}
      )

    assert recorded["material_kind"] == "recorded_resolution"
    refute Map.has_key?(recorded, "decision_id")
    refute Map.has_key?(recorded, "session_id")
    refute Map.has_key?(recorded, "occurred_at")

    assert {:ok, historical, _} =
             SessionHistory.prepare_execution(
               source,
               commit,
               no_mutable,
               fn _, _, _, _ ->
                 {:ok, [recorded]}
               end,
               &fixed_formal_basis/1
             )

    assert_receive {:decision_commit, 5, stored_resolution}
    assert stored_resolution.source_refs == [%{ref: "interaction:source-interaction"}]
    assert hd(stored_resolution.blocks).content["author_decisions"] == [recorded]
    assert_receive {:decision_commit, 6, _}

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:ok, body} = RequestIR.Projection.project(historical, target)
      wire = Jason.encode!(body)
      assert wire =~ "recorded_resolution"
      assert wire =~ "DISCARDED"
      refute wire =~ "occurred_at"
      refute wire =~ "decision-1"
    end

    assert {:error, :session_history_changed} =
             SessionHistory.prepare_execution(
               source,
               fn _, _ -> {:error, :session_history_changed} end,
               no_mutable,
               read,
               &fixed_formal_basis/1
             )
  end

  test "actual preparation commits only changes; version lookup is once per supplied source" do
    run = %{
      run_id: "run-1",
      work_id: "work-1",
      workspace_id: "work-1",
      session_id: "session-1",
      parent_turn_ref: "turn-1"
    }

    reads = [
      {"old", "read_archive", %{"facet" => "characters"}, "v1", "旧年龄35", "partial"},
      {"fresh", "read_archive", %{"facet" => "characters"}, "v2", "当前年龄42", "ok"},
      {"missing", "read_chapter", %{"chapter_id" => "chapter-1"}, nil, "无版本正文", "ok"},
      {"search", "search_prose", %{"query" => "某人"}, "index-v1", "没有命中", "ok"},
      {"history", "session_message_read", %{"run_id" => "older", "run_sequence" => 1}, nil,
       "历史原文35", "ok"}
    ]

    pairs =
      Enum.flat_map(reads, fn {id, tool, args, version, summary, status} ->
        [
          RequestIR.message(:assistant, :model, [RequestIR.tool_call_block(tool, args, id)]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.observation_block(id, %{
              status: status,
              source_refs: [],
              versions: if(version, do: %{"observation:#{id}" => version}, else: %{}),
              content: Map.merge(args, %{"tool" => tool, "summary" => summary})
            })
          ])
        ]
      end)

    {source, messages} = history_source(run, "继续讨论", pairs)

    {_refs, versions} =
      RequestIR.Compaction.evidence(source.messages, %{
        call_ids: ["old", "fresh", "search"],
        message_refs: []
      })

    assert versions == %{
             "observation:old" => "v1",
             "observation:fresh" => "v2",
             "observation:search" => "index-v1"
           }

    tail = length(messages)
    parent = self()

    resolve = fn "work-1", key ->
      send(parent, {:resolve, key})

      case key do
        {:archive, "characters"} -> {:ok, "v2"}
        :prose_search -> {:ok, "index-v2"}
        other -> flunk("unexpected source lookup #{inspect(other)}")
      end
    end

    commit = fn sequence, message ->
      send(parent, {:commit, sequence, message})
      {:ok, 1}
    end

    assert {:ok, actual, preflight} =
             SessionHistory.prepare_execution(
               source,
               commit,
               resolve,
               fn _, _, _, _ ->
                 {:ok, []}
               end,
               &fixed_formal_basis/1
             )

    assert is_function(preflight, 1)
    assert_receive {:resolve, {:archive, "characters"}}
    assert_receive {:resolve, :prose_search}
    refute_receive {:resolve, _}, 0
    assert_receive {:commit, ^tail, qualifier}
    assert qualifier.canonical_ref.sequence == tail + 1
    assert_receive {:commit, next_tail, basis_message}
    assert next_tail == tail + 1

    assert hd(qualifier.blocks).content["coverage"] == %{
             "observation:old" => %{"status" => "stale"},
             "observation:missing" => %{"status" => "unavailable"},
             "observation:search" => %{"status" => "stale"}
           }

    assert Enum.map(RequestIR.Observation.usable_observations(actual), & &1.call_id) == [
             "fresh",
             "history"
           ]

    assert source.messages == messages
    refute Enum.any?(source.messages, &(&1 == qualifier))

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:ok, wire} = RequestIR.Projection.project(actual, target)
      encoded = Jason.encode!(wire)
      assert encoded =~ "observation:old"
      assert encoded =~ "stale"
      refute encoded =~ "旧年龄35"
      assert encoded =~ "当前年龄42"
    end

    # On an unchanged subsequent request, revoked reads never re-enter the lookup set.
    qualified = %{source | messages: source.messages ++ [qualifier, basis_message]}

    assert {:ok, again, _} =
             SessionHistory.prepare_execution(
               qualified,
               commit,
               resolve,
               fn _, _, _, _ ->
                 {:ok, []}
               end,
               &fixed_formal_basis/1
             )

    assert_receive {:resolve, {:archive, "characters"}}
    refute_receive {:resolve, _}, 0
    refute_receive {:commit, _, _}, 0

    assert Enum.map(RequestIR.Observation.usable_observations(again), & &1.call_id) == [
             "fresh",
             "history"
           ]

    assert {:error, :session_history_changed} =
             SessionHistory.prepare_execution(
               source,
               fn _, _ -> {:error, :session_history_changed} end,
               resolve,
               fn _, _, _, _ -> {:ok, []} end,
               &fixed_formal_basis/1
             )
  end

  test "formal prose evolution distinguishes later accepted prose from empty positions and derived facts" do
    alias NovelPersistence.CreativeMaterialRepo

    first = %{
      id: "chapter-1",
      title: "第一章",
      scene_positions: [
        %{id: "scene-1", draft_id: "draft-1", revision: 1, has_prose: true}
      ]
    }

    second = %{
      id: "chapter-2",
      title: "第二章",
      scene_positions: [
        %{id: "scene-2", draft_id: "draft-2", revision: 1, has_prose: true}
      ]
    }

    empty = %{
      id: "empty-chapter",
      title: "预留",
      scene_positions: [
        %{id: "empty-scene", draft_id: nil, revision: nil, has_prose: false}
      ]
    }

    position = fn chapters ->
      %{volumes: [%{id: "volume-1", title: "卷", chapters: chapters}]}
    end

    initial = CreativeMaterialRepo.formal_prose_basis(position.([first]))
    assert initial["chapter_count"] == 1
    # New empty positions or derived metadata are not formal prose evolution.
    non_literary = Map.merge(first, %{summary: "new summary", pending_count: 90, seq: 17})
    assert CreativeMaterialRepo.formal_prose_basis(position.([empty, non_literary])) == initial

    later = CreativeMaterialRepo.formal_prose_basis(position.([first, second]))
    assert later["chapter_count"] == 2
    assert initial["version"] != later["version"]

    reordered = CreativeMaterialRepo.formal_prose_basis(position.([second, first]))
    assert reordered != later

    revised =
      put_in(first.scene_positions, [
        %{id: "scene-1", draft_id: "draft-1b", revision: 2, has_prose: true}
      ])

    assert CreativeMaterialRepo.formal_prose_basis(position.([revised])) != initial
  end

  test "formal context separates unselected creative facts from display and derived changes" do
    alias NovelPersistence.CreativeMaterialRepo

    input = %{
      positions: %{volumes: []},
      profile: %{id: "work", title: "旧书名"},
      characters: [
        %{
          id: "character-a",
          name: "甲",
          role: nil,
          summary: "捕快",
          narrative_role: nil,
          aliases: []
        }
      ],
      rules: [
        %{
          id: "rule-a",
          type: "world_rule",
          scope: "work",
          summary: "铜秤",
          content: "旧设定",
          version: 1,
          tags: []
        }
      ],
      foreshadowing: [],
      outline: %{main_outline: %{}, volumes: [], chapters: []}
    }

    baseline = CreativeMaterialRepo.formal_context_basis(input)

    non_literary = %{
      input
      | characters: Enum.map(input.characters, &Map.put(&1, :updated_at, "later")),
        rules: Enum.map(input.rules, &Map.merge(&1, %{reference_count: 10, updated_at: "later"})),
        outline: %{
          input.outline
          | chapters: [
              %{id: "empty", title: "空章", status: "PLANNED", plan_direction: %{}, summary: nil}
            ]
        }
    }

    assert CreativeMaterialRepo.formal_context_basis(non_literary) == baseline

    another = %{hd(input.characters) | id: "character-b"}

    changed = %{
      input
      | characters: [another | input.characters],
        rules: [%{hd(input.rules) | content: "不同设定", version: 2}],
        outline: %{input.outline | main_outline: %{"ending" => "新结局"}}
    }

    current = CreativeMaterialRepo.formal_context_basis(changed)

    assert CreativeMaterialRepo.formal_context_changes(baseline, {:ok, current}) ==
             {:changed, ["characters", "rules", "outline"]}

    assert CreativeMaterialRepo.formal_context_basis(%{
             changed
             | characters: Enum.reverse(changed.characters)
           }) == current

    assert CreativeMaterialRepo.formal_context_changes(current, {:ok, current}) == :unchanged
    assert CreativeMaterialRepo.formal_context_changes(nil, {:ok, current}) == :unknown
    incomplete = update_in(current["versions"], &Map.delete(&1, "rules"))
    assert CreativeMaterialRepo.formal_context_changes(incomplete, {:ok, current}) == :unknown

    assert CreativeMaterialRepo.formal_context_changes(baseline, {:error, :unavailable}) ==
             :unknown

    assert CreativeMaterialRepo.formal_context_changes(
             baseline,
             {:ok,
              CreativeMaterialRepo.formal_context_basis(%{
                input
                | profile: %{input.profile | title: "新书名"}
              })}
           ) ==
             {:changed, ["profile"]}
  end

  test "structured candidate retains the basis actually supplied before judgment, including unknown" do
    alias NovelApplication.AgentTools
    alias NovelPersistence.CreativeMaterialRepo

    run = %{
      run_id: "run-prose-basis",
      work_id: "work-1",
      workspace_id: "work-1",
      session_id: "session-1",
      parent_turn_ref: "turn-1"
    }

    {source, messages} = history_source(run, "给我一个人物构想", [])
    parent = self()

    commit = fn sequence, message ->
      send(parent, {:basis_commit, sequence, message})
      {:ok, 1}
    end

    resolve = fn _, _ -> flunk("no mutable observations in this source") end
    decisions = fn _, _, _, _ -> {:ok, []} end
    first = elem(fixed_formal_basis("work-1"), 1)

    assert {:ok, actual, _} =
             SessionHistory.prepare_execution(
               source,
               commit,
               resolve,
               decisions,
               &fixed_formal_basis/1
             )

    assert_receive {:basis_commit, 3, basis_message}
    bound = SessionHistory.supplied_formal_context_basis(actual)
    assert Map.delete(bound, "source") == first

    assert bound["source"] == %{
             "work_id" => run.work_id,
             "session_id" => run.session_id,
             "run_id" => run.run_id,
             "run_sequence" => 4
           }

    assert RequestIR.Scope.active_supply(actual) == Enum.at(messages, 1)

    for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
      assert {:ok, wire} = RequestIR.Projection.project(actual, target)
      assert Enum.all?(Map.values(first["versions"]), &String.contains?(Jason.encode!(wire), &1))
    end

    args = %{"name" => "新角色", "summary" => "未采纳构想", "used_materials" => []}

    context = %{
      work_id: run.work_id,
      turn_id: run.parent_turn_ref,
      session_id: run.session_id,
      actual_request: actual
    }

    result = AgentTools.execute("propose_character", args, "call-new-character", context)
    assert result.observation.status == "ok"
    assert result.artifact["formal_context_basis"] == bound
    assert result.artifact["adoption_status"] == "TENTATIVE"

    # A later read cannot overwrite the earlier candidate's evidence.
    next = %{source | messages: messages ++ [basis_message]}

    assert {:ok, unknown, _} =
             SessionHistory.prepare_execution(next, commit, resolve, decisions, fn _ ->
               {:error, :unavailable}
             end)

    assert_receive {:basis_commit, 4, _}
    unknown_basis = SessionHistory.supplied_formal_context_basis(unknown)
    assert unknown_basis["status"] == "unavailable"
    refute Map.has_key?(unknown_basis, "versions")
    assert CreativeMaterialRepo.formal_context_changes(unknown_basis, {:ok, first}) == :unknown
    assert result.artifact["formal_context_basis"] == bound
    assert SessionHistory.supplied_formal_context_basis(source) == nil
  end

  test "reconsideration provenance binds only the actual supplied initial author goal" do
    alias NovelApplication.AgentTools

    run = %{
      run_id: "run-reconsideration",
      work_id: "work-1",
      workspace_id: "work-1",
      session_id: "session-1",
      parent_turn_ref: "turn-1",
      goal: %{text: "重新讨论原候选", version: 1, source_ref: "author_input:turn-1"}
    }

    intent = %{
      "work_id" => run.work_id,
      "candidate_ref" => "artifact:old",
      "source_interaction_ref" => "interaction:old-row",
      "source_session_id" => "old-session",
      "source_turn_ref" => "old-turn",
      "action_id" => "discuss_candidate:old",
      "action_type" => "discuss_candidate"
    }

    {plain, messages} = history_source(run, "重新讨论原候选", [])
    assert {:ok, plain_actual} = RequestIR.select_supply(plain)
    assert SessionHistory.supplied_reconsideration(plain_actual) == nil

    scope =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            "work_id" => run.work_id,
            "turn_id" => run.parent_turn_ref,
            "context" => %{"author_adoption_intent" => intent}
          })
        ],
        %{
          source_refs: [%{ref: intent["candidate_ref"]}, %{ref: intent["source_interaction_ref"]}]
        }
      )

    messages =
      messages
      |> List.insert_at(2, scope)
      |> Enum.with_index(1)
      |> Enum.map(fn {message, n} ->
        Map.put(
          message,
          :canonical_ref,
          Map.merge(run, %{run_sequence: n, sequence: n, run_status: "running"})
        )
      end)

    source = SessionHistory.build_request_ir(run, messages, AgentTools.specs())

    assert {:ok, actual, _} =
             SessionHistory.prepare_execution(
               source,
               fn _, _ -> {:ok, 1} end,
               fn _, _ -> flunk("no mutable materials") end,
               fn _, _, _, _ -> {:ok, []} end,
               &fixed_formal_basis/1
             )

    origin = SessionHistory.supplied_reconsideration(actual)
    assert origin["source"]["candidate_ref"] == "artifact:old"
    assert origin["turn_ref"] == run.parent_turn_ref
    assert origin["run_id"] == run.run_id

    context = %{
      work_id: run.work_id,
      session_id: run.session_id,
      turn_id: run.parent_turn_ref,
      actual_request: actual
    }

    proposal =
      AgentTools.execute(
        "propose_character",
        %{"name" => "新角色", "summary" => "新方案", "used_materials" => []},
        "proposal",
        context
      )

    assert proposal.artifact["reconsideration_context"] == origin
    assert proposal.artifact["adoption_status"] == "TENTATIVE"

    changed = %{
      actual
      | run:
          Map.put(actual.run, :goal, %{
            "text" => "独立目标",
            "version" => 2,
            "source_ref" => "author_input:other"
          })
    }

    assert SessionHistory.supplied_reconsideration(changed) == nil
    assert SessionHistory.supplied_reconsideration(source) == nil
  end

  test "exact repetition within the same author goal reuses the actual pending proposal, not a new decision" do
    alias NovelApplication.AgentTools

    run = %{
      run_id: "run-repeat",
      work_id: "work-1",
      workspace_id: "work-1",
      session_id: "session-1",
      parent_turn_ref: "turn-1",
      goal: %{text: "提出一个角色", version: 1, source_ref: "author_input:turn-1"}
    }

    {source, _} = history_source(run, "提出一个角色", [])
    parent = self()

    commit = fn sequence, message ->
      send(parent, {:repeat_basis_commit, sequence, message})
      {:ok, 1}
    end

    resolve = fn _, _ -> flunk("no mutable observations") end
    decisions = fn _, _, _, _ -> {:ok, []} end

    assert {:ok, actual, _} =
             SessionHistory.prepare_execution(
               source,
               commit,
               resolve,
               decisions,
               &fixed_formal_basis/1
             )

    assert_receive {:repeat_basis_commit, 3, original_basis_message}

    context = %{
      work_id: run.work_id,
      session_id: run.session_id,
      turn_id: run.parent_turn_ref,
      actual_request: actual
    }

    args = %{"name" => "甲", "summary" => "一个尚未确认的构想", "used_materials" => []}
    first = AgentTools.execute("propose_character", args, "first-proposal", context)
    assert first.observation.content["status"] == "tentative_created"
    id = first.artifact["artifact_id"]

    repeated_context = Map.put(context, :new_artifacts, [first.artifact])
    repeated = AgentTools.execute("propose_character", args, "repeat-proposal", repeated_context)
    assert repeated.artifact == nil
    assert repeated.observation.content["status"] == "proposal_reused"
    assert repeated.observation.content["artifact_id"] == id
    assert repeated.observation.content["adoption_status"] == "TENTATIVE"

    different =
      AgentTools.execute(
        "propose_character",
        Map.put(args, "summary", "独立构想"),
        "different-proposal",
        repeated_context
      )

    assert different.artifact["artifact_id"] != id
    assert different.artifact["payload"]["summary"] == "独立构想"

    {:ok, no_basis} = RequestIR.select_supply(source)
    unavailable = put_in(repeated_context.actual_request, no_basis)

    fresh = AgentTools.execute("propose_character", args, "missing-basis", unavailable)
    assert fresh.artifact["artifact_id"] != id
    assert fresh.artifact["formal_context_basis"] == nil

    next_source = %{source | messages: source.messages ++ [original_basis_message]}
    before_basis = SessionHistory.supplied_formal_context_basis(actual) |> Map.delete("source")
    changed_basis = put_in(before_basis["versions"]["rules"], String.duplicate("a", 64))

    assert {:ok, changed_actual, _} =
             SessionHistory.prepare_execution(
               next_source,
               commit,
               resolve,
               decisions,
               fn _ -> {:ok, changed_basis} end
             )

    assert_receive {:repeat_basis_commit, 4, _}
    changed_context = put_in(repeated_context.actual_request, changed_actual)
    changed = AgentTools.execute("propose_character", args, "changed-basis", changed_context)
    assert changed.artifact["artifact_id"] != id
    assert Map.delete(changed.artifact["formal_context_basis"], "source") == changed_basis

    # The actual goal receipt limits persisted reuse to proposals after that author input.
    exchange = [
      RequestIR.message(:assistant, :model, [
        RequestIR.tool_call_block("propose_character", args, "first-proposal")
      ]),
      RequestIR.message(:tool, :tool_result, [
        RequestIR.observation_block("first-proposal", first.observation)
      ])
    ]

    {prior, _} = history_source(run, "提出一个角色", exchange)
    assert {:ok, prior_actual} = RequestIR.select_supply(prior)

    assert [%{artifact_ref: ref, source_tool_result_ref: "first-proposal"}] =
             SessionHistory.current_goal_proposals(prior_actual)

    assert ref == "artifact:" <> id

    later =
      RequestIR.message(:user, :author, [RequestIR.text_block("另一个独立方向")], %{
        source_refs: [%{ref: "author_input:turn-2"}]
      })

    next_run = %{run | goal: %{text: "另一个独立方向", version: 2, source_ref: "author_input:turn-2"}}
    {next, _} = history_source(next_run, "提出一个角色", exchange ++ [later])
    assert {:ok, next_actual} = RequestIR.select_supply(next)
    assert SessionHistory.current_goal_proposals(next_actual) == []
  end

  test "checkpoint read exposes the exact covered messages, not matches in surrounding text" do
    {rows, locator, observation} = history()
    assert {:ok, page} = SessionHistory.history_page(rows, locator, 0)
    assert page.status == "ok"
    assert page.source_refs == [%{ref: "session_message:compact:1", version: 1}]
    assert page.next_offset == nil

    [record, block | directory] = page.content["entries"]

    assert record == %{
             "kind" => "record",
             "block_count" => 1,
             "covered_source_count" => 2,
             "data" =>
               rows |> Enum.at(4) |> Map.take(~w(role provenance source_refs base_refs versions))
           }

    assert block == %{"kind" => "block", "index" => 0, "data" => hd(Enum.at(rows, 4)["blocks"])}
    assert Enum.map(directory, & &1["kind"]) == ["covered_source", "covered_source"]
    sources = Enum.map(directory, & &1["data"])

    assert [
             %{
               "role" => "assistant",
               "locator" => %{"run_id" => "old", "run_sequence" => 4},
               "calls" => [
                 %{"call_id" => "old-read", "name" => "read_archive"},
                 %{"call_id" => "old-chapter", "name" => "read_chapter"}
               ]
             },
             %{
               "role" => "tool",
               "locator" => %{"run_id" => "old", "run_sequence" => 5},
               "calls" => [
                 %{"call_id" => "old-read", "name" => "read_archive"},
                 %{"call_id" => "old-chapter", "name" => "read_chapter"}
               ],
               "source_refs" => ["archive:profile", "chapter:1"]
             }
           ] = sources

    refute Jason.encode!(page.content["entries"]) =~ "三条旧驿道"

    locator_from_directory = List.last(sources)["locator"]

    assert {:ok, original} =
             SessionHistory.history_page(
               rows,
               %{
                 run_id: locator_from_directory["run_id"],
                 run_sequence: locator_from_directory["run_sequence"]
               },
               0
             )

    assert locator_from_directory ==
             RequestIR.json_value(Map.take(observation.canonical_ref, [:run_id, :run_sequence]))

    assert Jason.encode!(original.content["entries"]) =~ "三条旧驿道"
    refute Jason.encode!(original.content["entries"]) =~ "两条现行驿道"
    assert original.source_refs == [%{ref: "session_message:old:5", version: 1}]
    refute Enum.any?(original.content["entries"], &(&1["kind"] == "covered_source"))

    assert {:error, :history_message_not_found} =
             SessionHistory.history_page(rows, %{run_id: "foreign", run_sequence: 5}, 0)
  end

  test "large covered directory and message selectors use stable bounded pages" do
    ids = Enum.map(1..100, &"old-read-#{&1}")

    exchanges =
      Enum.flat_map(Enum.with_index(ids, 1), fn {id, n} ->
        [
          row(
            :assistant,
            :model,
            [RequestIR.tool_call_block("read_archive", %{"facet" => "profile"}, id)],
            "old",
            2 * n
          ),
          row(
            :tool,
            :tool_result,
            [
              RequestIR.observation_block(id, %{
                source_refs: ["archive:profile"],
                content: %{"summary" => "早期只读资料"}
              })
            ],
            "old",
            2 * n + 1
          )
        ]
      end)

    discussion = row(:assistant, :model, [RequestIR.text_block("已整理的早期讨论")], "old", 202)
    ref = %{run_id: "old", run_sequence: 202, role: "assistant", source_refs: [], versions: %{}}

    block =
      RequestIR.checkpoint_block(
        %{call_ids: ids, message_refs: [ref], turn_range: "turn-old"},
        ["archive:profile", %{ref: "session_message:old:202", version: 1}],
        %{},
        ["原文可回查"],
        "旧只读交换与讨论已整理"
      )

    rows =
      [row(:user, :author, [RequestIR.text_block("查阅旧资料")], "old", 1)] ++
        exchanges ++
        [discussion, row(:checkpoint, :application, [block], "compact", 1)]

    locator = %{run_id: "compact", run_sequence: 1}

    pages =
      Stream.unfold(0, fn
        nil ->
          nil

        offset ->
          assert {:ok, page} = SessionHistory.history_page(rows, locator, offset)
          {page, page.next_offset}
      end)
      |> Enum.to_list()

    assert length(pages) > 1
    assert hd(pages).status == "partial"
    assert List.last(pages).next_offset == nil
    entries = Enum.flat_map(pages, & &1.content["entries"])
    assert length(entries) == hd(pages).content["total"]
    assert Enum.all?(pages, &(byte_size(Jason.encode!(&1.content["entries"])) <= 18_000))
    assert Enum.map(pages, & &1.source_version) |> Enum.uniq() |> length() == 1
    [record, original | directory] = entries
    assert record["block_count"] == 1
    assert record["covered_source_count"] == 201
    assert original["data"] == RequestIR.json_value(block)
    sources = Enum.map(directory, & &1["data"])

    assert Enum.map(sources, & &1["locator"]) ==
             Enum.map(2..202, &%{"run_id" => "old", "run_sequence" => &1})

    assert List.last(sources) == %{
             "role" => "assistant",
             "locator" => %{"run_id" => "old", "run_sequence" => 202},
             "calls" => [],
             "source_refs" => []
           }

    refute Jason.encode!(entries) =~ "已整理的早期讨论"
    refute Jason.encode!(entries) =~ "早期只读资料"

    appended = rows ++ [row(:user, :author, [RequestIR.text_block("后续提到 old-read-1")], "new", 1)]

    for page <- pages do
      assert {:ok, ^page} = SessionHistory.history_page(appended, locator, page.content["offset"])
    end

    assert {:error, :invalid_history_offset} =
             SessionHistory.history_page(rows, locator, hd(pages).content["total"])
  end

  test "history discovery matches actual literal values, not JSON syntax or provider private state" do
    text = "原文：\"雨\"\r\n落。 e\u0301"
    author = row(:user, :author, [RequestIR.text_block(text)], "old", 1)
    author = Map.put(author, "provider_state", %{"private" => "不应出现在回查的值"})
    quoted = row(:assistant, :model, [RequestIR.text_block("另一个原文")], "old", 2)
    rows = [author, quoted]
    query = "\"雨\"\r\n落。"

    assert {:ok, result} = SessionHistory.history_search(rows, query, 0)
    assert result.source_refs == []

    assert [
             %{
               run_id: "old",
               run_sequence: 1,
               role: "user",
               path: ["blocks", 0, "text"],
               snippet: ^text
             }
           ] = result.content["matches"]

    for nonmatch <- ["provenance", "不应出现在回查的值", "\\r\\n落。"] do
      assert {:ok, %{content: %{"matches" => []}, source_refs: []}} =
               SessionHistory.history_search(rows, nonmatch, 0)
    end

    assert {:ok, page} = SessionHistory.history_page(rows, %{run_id: "old", run_sequence: 1}, 0)
    assert [_, %{"data" => %{"type" => "text", "text" => ^text}}] = page.content["entries"]
    refute Jason.encode!(page.content["entries"]) =~ "不应出现在回查的值"
  end

  test "long native observations preserve nested paths, empty values and exact field bytes" do
    literal = String.duplicate("字面 \"引号\" e\u0301\r\n", 2_400) <> "末尾 "

    obs =
      RequestIR.observation_block("real-call", %{
        content: %{
          "facts" => [
            %{
              "text" => literal,
              "empty_map" => %{},
              "empty_array" => [],
              "null_value" => nil,
              "flag" => false,
              "count" => 0
            }
          ]
        },
        source_refs: ["chapter:actual"]
      })

    history = [row(:tool, :tool_result, [obs], "old", 1)]
    locator = %{run_id: "old", run_sequence: 1}

    pages =
      Stream.unfold(0, fn
        nil ->
          nil

        offset ->
          assert {:ok, page} = SessionHistory.history_page(history, locator, offset)
          {page, page.next_offset}
      end)
      |> Enum.to_list()

    assert length(pages) > 1
    assert Enum.all?(pages, &(byte_size(Jason.encode!(&1.content["entries"])) <= 18_000))
    [record | parts] = Enum.flat_map(pages, & &1.content["entries"])
    assert record["block_count"] == 1
    assert Enum.all?(parts, &(&1["kind"] == "block" and &1["index"] == 0))
    assert Enum.map(parts, & &1["part_index"]) == Enum.to_list(0..(length(parts) - 1))
    assert Enum.all?(parts, &(&1["part_count"] == length(parts)))
    by_path = Enum.group_by(parts, & &1["path"])
    text_parts = Map.fetch!(by_path, ["content", "facts", 0, "text"])
    assert Enum.map_join(text_parts, & &1["value"]) == literal
    assert Enum.all?(text_parts, &(&1["text_total"] == byte_size(literal)))

    {end_offset, _} =
      Enum.reduce(text_parts, {0, 0}, fn part, {offset, n} ->
        assert part["text_offset"] == offset
        {offset + byte_size(part["value"]), n + 1}
      end)

    assert end_offset == byte_size(literal)

    for {field, value} <- [
          {"empty_map", %{}},
          {"empty_array", []},
          {"null_value", nil},
          {"flag", false},
          {"count", 0}
        ] do
      assert [%{"value" => ^value}] = Map.fetch!(by_path, ["content", "facts", 0, field])
    end

    assert [%{"value" => "real-call"}] = Map.fetch!(by_path, ["call_id"])
    assert [%{"value" => "chapter:actual"}] = Map.fetch!(by_path, ["source_refs", 0])
  end

  defp fixed_formal_basis(work_id) do
    {:ok,
     NovelPersistence.CreativeMaterialRepo.formal_context_basis(%{
       positions: %{volumes: []},
       profile: %{id: work_id, title: "测试作品"},
       characters: [],
       rules: [],
       foreshadowing: [],
       outline: %{main_outline: %{}, volumes: [], chapters: []}
     })}
  end

  defp history_source(run, author_text, history) do
    work_ref = %{ref: "work:" <> run.work_id}

    messages =
      [
        RequestIR.message(:application_base, :application, [
          RequestIR.text_block(RequestIR.application_base_text())
        ]),
        RequestIR.message(
          :scope_update,
          :application,
          [
            RequestIR.scope_block(%{
              work_id: run.work_id,
              facts: %{work: Map.put(work_ref, :work_id, run.work_id)},
              operation_materials: %{},
              coverage: %{work_ref.ref => %{status: "complete"}}
            })
          ],
          %{source_refs: [work_ref], base_refs: [work_ref]}
        ),
        RequestIR.message(:user, :author, [RequestIR.text_block(author_text)], %{
          source_refs: [%{ref: "author_input:" <> run.parent_turn_ref}]
        })
      ] ++ history

    messages =
      messages
      |> Enum.with_index(1)
      |> Enum.map(fn {message, n} ->
        Map.put(
          message,
          :canonical_ref,
          Map.merge(run, %{run_sequence: n, sequence: n, run_status: "running"})
        )
      end)

    {SessionHistory.build_request_ir(run, messages, NovelApplication.AgentTools.specs()),
     messages}
  end

  defp history do
    calls = [
      RequestIR.tool_call_block("read_archive", %{"facet" => "profile"}, "old-read"),
      RequestIR.tool_call_block("read_chapter", %{"chapter_seq" => 1}, "old-chapter")
    ]

    observation =
      row(
        :tool,
        :tool_result,
        [
          RequestIR.observation_block("old-read", %{
            source_refs: ["archive:profile"],
            content: %{"summary" => "三条旧驿道"}
          }),
          RequestIR.observation_block("old-chapter", %{
            source_refs: ["chapter:1"],
            content: %{"summary" => "旧章正文"}
          })
        ],
        "old",
        5
      )

    checkpoint =
      RequestIR.checkpoint_block(
        %{call_ids: ["old-read", "old-chapter"], message_refs: [], turn_range: "turn-old"},
        ["archive:profile", "chapter:1"],
        %{},
        ["原文仍可回查"],
        "旧只读交换已整理"
      )

    rows = [
      row(:user, :author, [RequestIR.text_block("old-read 是讨论中的文字，不是工具调用")], "old", 3),
      row(:assistant, :model, calls, "old", 4),
      observation,
      row(:user, :author, [RequestIR.text_block("两条现行驿道")], "current", 1),
      row(:checkpoint, :application, [checkpoint], "compact", 1),
      row(:assistant, :model, [RequestIR.text_block("后续提到 old-read")], "new", 1)
    ]

    {rows, %{run_id: "compact", run_sequence: 1}, observation}
  end

  defp row(role, provenance, blocks, owner, sequence) do
    RequestIR.message(role, provenance, blocks)
    |> RequestIR.json_value()
    |> Map.put(:canonical_ref, %{run_id: owner, run_sequence: sequence})
  end
end

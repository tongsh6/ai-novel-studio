defmodule NovelWeb.WorkspaceChannelTest do
  use ExUnit.Case, async: false
  import Phoenix.ChannelTest

  @endpoint NovelWeb.Endpoint

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub
  alias NovelApplication.{WorkService, WorkSessionService}
  alias NovelPersistence.Repo

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    prev_provider = Application.get_env(:novel_agent, :provider)
    Application.put_env(:novel_agent, :provider, default: :stub)
    Stub.clear_handler()

    on_exit(fn ->
      Stub.clear_handler()
      if prev_provider, do: Application.put_env(:novel_agent, :provider, prev_provider)
      Sandbox.stop_owner(pid)
    end)

    {:ok, work} = WorkService.create(%{title: "通道集成测试"})
    {:ok, session} = WorkSessionService.ensure_active(work.id)

    {:ok, %{session_id: session_id}, socket} =
      subscribe_and_join(
        socket(NovelWeb.UserSocket, "user", %{}),
        NovelWeb.WorkspaceChannel,
        "workspace:#{work.id}",
        %{"work_id" => work.id, "session_id" => session.id}
      )

    %{socket: socket, work: work, session_id: session_id}
  end

  test "author removes the actual erroneous thirteenth chapter without deleting assets or calling the model",
       %{
         socket: socket,
         work: work,
         session_id: sid
       } do
    alias NovelFoundation.{ID, Enums}
    alias NovelPersistence.{AdoptionRepository, ReadingProjectionRepo, WorkStructureRepo}
    alias NovelPersistence.Schemas.Draft

    volume = %{
      id: ID.uuid(),
      work_id: work.id,
      title: "卷",
      status: Enums.StructureStatus.planned()
    }

    volume_slot = {:slot, :volume, ID.uuid()}

    entries =
      Enum.map(1..13, fn n ->
        chapter = %{
          id: ID.uuid(),
          work_id: work.id,
          title: "章#{n}",
          status: Enums.StructureStatus.planned()
        }

        scene = %{
          id: ID.uuid(),
          work_id: work.id,
          title: "场#{n}",
          status: Enums.StructureStatus.planned()
        }

        %{
          chapter: chapter,
          scene: scene,
          cs: {:slot, :chapter, ID.uuid()},
          ss: {:slot, :scene, ID.uuid()},
          n: n
        }
      end)

    ops =
      [{:reserve, volume_slot, {:work, work.id}, :last}, {:create_attach, volume_slot, volume}] ++
        Enum.flat_map(entries, fn e ->
          [
            {:reserve, e.cs, {:volume, volume.id}, :last},
            {:create_attach, e.cs, e.chapter},
            {:reserve, e.ss, {:chapter, e.chapter.id}, :last},
            {:create_attach, e.ss, e.scene}
          ]
        end)

    assert {:ok, {:ok, _}} =
             Repo.transaction(fn -> WorkStructureRepo.apply_slots(work.id, ops, []) end)

    for e <- Enum.take(entries, 12) do
      %Draft{}
      |> Draft.changeset(%{
        work_id: work.id,
        scene_id: e.scene.id,
        document: NovelDomain.ProseDocument.from_text("已采纳正文#{e.n}。"),
        status: Enums.AdoptionStatus.accepted(),
        revision: 1
      })
      |> Repo.insert!()
    end

    Stub.set_handler(fn _ -> flunk("deterministic correction must not invoke a model") end)
    assert {:ok, before} = ReadingProjectionRepo.snapshot(work.id)
    before_chapters = Enum.take(before.chapters, 12)
    removed = List.last(entries)

    toc_ref = push(socket, "get_toc", %{})
    assert_reply(toc_ref, :ok, %{volumes: [%{chapters: rows}]})
    assert length(rows) == 13
    assert Enum.all?(Enum.take(rows, 12), &(&1.available_actions == []))
    assert [action] = List.last(rows).available_actions

    act = push(socket, "author_action", %{"action" => action})

    assert_reply(act, :ok, %{
      received: true,
      action_status: "corrected",
      duplicate: false,
      decision_ref: decision_ref
    })

    assert_broadcast("session_facts_changed", %{kind: "adoption"})

    assert {:ok, after_correction} = ReadingProjectionRepo.snapshot(work.id)
    assert after_correction.chapters == before_chapters
    assert after_correction.toc.known_chapter_positions == 12
    assert {:ok, detached} = ReadingProjectionRepo.chapter_content(removed.chapter.id, work.id)
    assert detached.reachable == false and detached.content == ""
    assert [%{id: kept_scene}] = detached.scenes
    assert kept_scene == removed.scene.id

    replay = push(socket, "author_action", %{"action" => action})

    assert_reply(replay, :ok, %{
      action_status: "corrected",
      duplicate: true,
      decision_ref: ^decision_ref
    })

    forged =
      push(socket, "author_action", %{
        "action" => Map.put(action, "target_ref", "chapter:" <> hd(entries).chapter.id)
      })

    assert_reply(forged, :error, %{reason: "submission_conflict"})

    assert {:ok, [fact]} = AdoptionRepository.decision_materials(work.id, sid, [], [])
    assert fact["decision_ref"] == decision_ref
    assert fact["material_kind"] == "committed_structure_correction"
    refute Map.has_key?(fact, "artifact_ref")
    assert {:ok, []} = AdoptionRepository.decision_materials(work.id, sid, [], [decision_ref])

    assert {:ok, %{transcript: [], deliveries: []}} =
             WorkSessionService.show(work.id, sid)
  end

  test "empty manual compaction is a real owner operation, not an author turn or success receipt",
       %{
         socket: socket,
         work: work,
         session_id: session_id
       } do
    assert_push("agent_runtime", %{kind: "snapshot", state: nil, events: []})
    ref = push(socket, "agent_command", %{"command" => "compact"})
    assert_reply(ref, :ok, %{received: true, operation_id: id})

    assert_push("agent_runtime", %{
      kind: "snapshot",
      state: %{"run_id" => ^id, "operation_kind" => "compaction", "runtime_live" => true},
      events: []
    })

    assert_push(
      "agent_runtime",
      %{
        kind: "state",
        state: %{
          "run_id" => ^id,
          "operation_kind" => "compaction",
          "runtime_live" => false,
          "operation_result" => "no_change"
        }
      },
      2_000
    )

    assert {:ok, %{transcript: []}} = WorkSessionService.show(work.id, session_id)
    assert NovelPersistence.AuthoringSessionLog.fetch_segment(id) == nil
  end

  test "commands cannot retarget a subscribed session", %{
    socket: socket,
    work: work,
    session_id: sid
  } do
    wrong = push(socket, "user_message", %{"session_id" => "other-session", "text" => "不属于当前讨论"})
    assert_reply(wrong, :error, %{reason: "scope_mismatch"})

    stale =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "author_choice",
          "payload" => %{
            "run_id" => "ended-run",
            "submission_id" => "stale-answer",
            "text" => "过期回复"
          }
        }
      })

    assert_reply(stale, :error, %{reason: "not_found"})
    assert {:ok, %{transcript: []}} = WorkSessionService.show(work.id, sid)
  end

  test "reattaching the active session receives the actual writing target; steering replaces it before the next provider request",
       %{
         socket: socket,
         work: work,
         session_id: session_id
       } do
    alias NovelCommon.RequestIR
    alias NovelPersistence.DataCase

    {:ok, %{"chapter_id" => first}} =
      DataCase.adopt_fixture(work.id, DataCase.initial_prose_fixture(work.id, "旧渡口", "旧渡口正文。"))

    {:ok, %{"chapter_id" => second}} =
      DataCase.adopt_fixture(work.id, DataCase.initial_prose_fixture(work.id, "新山道", "新山道正文。"))

    author = self()

    Stub.set_handler(fn ir ->
      goal = ir.run[:goal]
      version = goal["version"]

      {chapter, call} =
        if version == 1, do: {first, "read-old-position"}, else: {second, "read-new-position"}

      ids = RequestIR.call_ids(ir.messages)

      if call in ids do
        assert [%{content: %{"creation_target" => target, "facts" => [%{"data" => position}]}}] =
                 for(
                   obs <- RequestIR.Observation.usable_observations(ir),
                   target = obs.content["creation_target"],
                   is_map(target) and target["goal_version"] == version,
                   do: obs
                 )

        assert target["basis"]["object_ref"] == "chapter:" <> chapter
        assert target["goal_source_ref"] == goal["source_ref"]
        facts = position["relative_position"]
        assert facts["following_with_prose"] == if(version == 1, do: 1, else: 0)
        assert facts["prior_unwritten"] == 0
        if version == 1, do: assert(facts["nearest_following_prose"]["position_label"] == "第2章")

        send(
          author,
          {:actual_target, version, Map.put(target, "relative_position", facts), self()}
        )

        receive do
          :proceed ->
            if version == 1 do
              {:ok,
               %{
                 content: "",
                 tool_calls: [
                   %{
                     id: "obsolete-proposal",
                     name: "propose_character",
                     arguments: %{
                       "name" => "过期人物",
                       "summary" => "不应被执行",
                       "used_materials" => [],
                       "request_confirmation" => false
                     }
                   }
                 ]
               }}
            else
              {:ok, %{content: "已按新的写作位置继续。", tool_calls: []}}
            end
        after
          5_000 -> flunk("provider was not released")
        end
      else
        if version == 2, do: send(author, {:new_goal_unbound, goal})

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: call,
               name: "read_archive",
               arguments: %{
                 "facet" => "chapters",
                 "target_ref" => "chapter:" <> chapter,
                 "for_operation" => "propose_prose",
                 "expected_chapter_seq" => version
               }
             }
           ]
         }}
      end
    end)

    ref = push(socket, "user_message", %{"text" => "续写旧渡口", "turn_id" => "target-first"})

    assert_reply(
      ref,
      :ok,
      %{received: true, run_id: acknowledged_run} = ack
    )

    refute Map.has_key?(ack, :runtime_live)
    refute Map.has_key?(ack, :run_mode)
    refute Map.has_key?(ack, :agent_run_state)
    assert_receive {:actual_target, 1, first_target, old_worker}, 5_000

    assert_push(
      "agent_runtime",
      %{
        kind: "state",
        state:
          %{
            "run_id" => run_id,
            "runtime_live" => true,
            "goal" => %{"version" => 1, "target" => ^first_target}
          } = live
      },
      2_000
    )

    assert acknowledged_run == run_id
    refute Map.has_key?(live, "workspace_id")
    refute Map.has_key?(live, "run_mode")

    {:ok, _, restored} =
      subscribe_and_join(
        socket(NovelWeb.UserSocket, "restored-user", %{}),
        NovelWeb.WorkspaceChannel,
        "workspace:#{work.id}",
        %{"work_id" => work.id, "session_id" => session_id}
      )

    assert_push(
      "agent_runtime",
      %{
        kind: "snapshot",
        state: %{"run_id" => ^run_id, "goal" => %{"version" => 1, "target" => ^first_target}}
      },
      2_000
    )

    steer =
      push(restored, "agent_command", %{
        "command" => "steer",
        "run_id" => run_id,
        "turn_id" => "target-steered",
        "expected_goal_version" => 1,
        "text" => "改为续写新山道"
      })

    assert_reply(
      steer,
      :ok,
      %{
        run_id: ^run_id,
        goal_version: 2
      } = steered
    )

    refute Map.has_key?(steered, :resolved_run_id)
    refute Map.has_key?(steered, :agent_run_state)

    assert_push(
      "agent_runtime",
      %{
        kind: "state",
        state: %{"run_id" => ^run_id, "goal" => %{"version" => 2, "target" => nil}}
      },
      2_000
    )

    send(old_worker, :proceed)

    assert_receive {:new_goal_unbound,
                    %{"version" => 2, "source_ref" => "author_input:target-steered"}},
                   5_000

    assert_receive {:actual_target, 2, new_target, new_worker}, 5_000
    refute new_worker == old_worker
    refute new_target == first_target

    assert_push(
      "agent_runtime",
      %{
        kind: "state",
        state: %{"run_id" => ^run_id, "goal" => %{"version" => 2, "target" => ^new_target}}
      },
      2_000
    )

    send(new_worker, :proceed)

    assert_push(
      "agent_runtime",
      %{kind: "state", state: %{"run_id" => ^run_id, "status" => "completed"}},
      5_000
    )

    assert {:ok, snapshot} = WorkSessionService.show(work.id, session_id)
    assert Enum.filter(snapshot.deliveries, & &1["pending"]) == []
    assert NovelApplication.WorkArchiveService.characters(work.id) == []
  end

  test "只交稿时旧档案动作被拒，主对话明确采用后可以阅读和导出", %{
    socket: socket,
    work: work,
    session_id: session_id
  } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)
    author = self()
    decision = "把刚才这份开篇原样写入第一章。"

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-empty-structure",
                 name: "read_archive",
                 arguments: %{"facet" => "structure"}
               }
             ]
           }}

        2 ->
          assert Enum.any?(
                   NovelCommon.RequestIR.Observation.usable_observations(ir),
                   &(&1.content["facet"] == "structure")
                 )

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-ch-1",
                 name: "propose_prose",
                 arguments:
                   NovelPersistence.DataCase.initial_prose_args(
                     work.id,
                     "风起北境",
                     "雪幕压低，哨塔上的铜铃发出一声闷响。"
                   )
               }
             ]
           }}

        3 ->
          send(author, {:next_model_request, self()})

          receive do
            :proceed -> :ok
          after
            5_000 -> flunk("author did not release the next request")
          end

          {:ok, %{content: "第一章开篇已交付。", tool_calls: []}}

        4 ->
          [draft] = NovelApplication.SessionHistory.proposal_receipts(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "adopt-opening",
                 name: "apply_author_answer",
                 arguments: %{
                   "author_input_ref" => ir.run.goal["source_ref"],
                   "decision_quote" => decision,
                   "action_type" => "accept",
                   "artifact_ref" => draft.artifact_ref
                 }
               }
             ]
           }}

        5 ->
          {:ok, %{content: "已写入第一章。", tool_calls: []}}
      end
    end)

    ref = push(socket, "user_message", %{"text" => "写第一章开篇", "turn_id" => "turn-ws-1"})
    assert_reply(ref, :ok, %{received: true, turn_id: "turn-ws-1"})
    input = %{"text" => "写第一章开篇", "turn_id" => "turn-ws-1"}
    found = push(socket, "get_submission_receipt", input)
    assert_reply(found, :ok, %{turn_id: "turn-ws-1", action_status: "received"})
    changed = push(socket, "get_submission_receipt", %{input | "text" => "另一段正文"})
    assert_reply(changed, :error, %{reason: "submission_conflict"})
    absent = push(socket, "get_submission_receipt", %{input | "turn_id" => "unseen"})
    assert_reply(absent, :error, %{reason: "not_found"})
    wrong = push(socket, "get_submission_receipt", Map.put(input, "session_id", "other"))
    assert_reply(wrong, :error, %{reason: "scope_mismatch"})

    assert_push("session_facts_changed", %{kind: "author_input", session_id: ^session_id})
    assert_push("session_facts_changed", %{kind: "result", session_id: ^session_id}, 2_000)
    assert_receive {:next_model_request, worker}, 2_000

    assert {:ok, snapshot} = WorkSessionService.show(work.id, session_id)

    assert [
             %{text: "写第一章开篇"},
             %{
               text: "",
               turn_result: %{"status" => "running"} = public_result
             }
           ] = snapshot.transcript

    refute Map.has_key?(public_result, "deliveries")
    refute Map.has_key?(public_result, "truthfulness")

    assert [%{"artifact_id" => art_id} = art] =
             Enum.filter(snapshot.deliveries, & &1["pending"])

    assert art["payload"]["schema_version"] == "prose-candidate/v3"

    assert %{"chapter_id" => proposed_chapter_id, "scene_id" => proposed_scene_id} =
             art["payload"]

    # 未采纳前目录为空
    toc_ref = push(socket, "get_toc", %{"work_id" => work.id})
    assert_reply(toc_ref, :ok, %{volumes: []})

    # 交付与确认分开，旧请求不能代替作者输入。
    act_ref =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "accept",
          "action_id" => "accept:#{art_id}",
          "source_turn_ref" => "turn-ws-1",
          "target_ref" => art_id
        }
      })

    assert_reply(act_ref, :error, %{reason: "adoption_action_unavailable"})
    send(worker, :proceed)
    assert_push("agent_runtime", %{kind: "state", state: %{"status" => "completed"}}, 2_000)
    assert {:ok, original} = WorkSessionService.show(work.id, session_id)
    assert original.open_author_question_turn_results == []

    assert [%{"artifact_id" => ^art_id}] = Enum.filter(original.deliveries, & &1["pending"])

    assert Enum.filter(original.deliveries, &(not &1["pending"])) == []
    toc = push(socket, "get_toc", %{"work_id" => work.id})
    assert_reply(toc, :ok, %{volumes: []})

    approval = push(socket, "user_message", %{"text" => decision, "turn_id" => "use-opening"})
    assert_reply(approval, :ok, %{received: true, run_id: approval_id})

    assert_push(
      "agent_runtime",
      %{kind: "state", state: %{"run_id" => ^approval_id, "status" => "completed"}},
      2_000
    )

    assert {:ok, finished} = WorkSessionService.show(work.id, session_id)
    assert Enum.filter(finished.deliveries, & &1["pending"]) == []

    assert [
             %{
               "artifact_id" => ^art_id,
               "outcome" => "accepted",
               "pending" => false,
               "adopted_effect" => %{"chapter_id" => ch_id}
             }
           ] = Enum.filter(finished.deliveries, &(not &1["pending"]))

    assert ch_id == proposed_chapter_id

    assert {:ok, actual} =
             NovelApplication.ReadingProjectionService.chapter_content(ch_id, work.id)

    assert [%{id: ^proposed_scene_id}] = actual.scenes

    assert Agent.get(step_counter, & &1) == 5

    assert %{turn_result: %{"status" => "completed"} = finished_result} =
             List.last(finished.transcript)

    refute Map.has_key?(finished_result, "deliveries")
    refute Map.has_key?(finished_result, "truthfulness")

    # 同一真实作者输入可查回执；废弃的独立稿件裁决即使原稿已处理也不得重新执行。
    replay =
      push(socket, "get_submission_receipt", %{"text" => decision, "turn_id" => "use-opening"})

    assert_reply(replay, :ok, %{turn_id: "use-opening", action_status: "received"})

    dup_ref =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "accept",
          "action_id" => "accept:#{art_id}",
          "source_turn_ref" => "turn-ws-1",
          "target_ref" => art_id
        }
      })

    assert_reply(dup_ref, :error, %{reason: "adoption_action_unavailable"})

    # 采纳后阅读投影 & 导出可用
    ch_ref = push(socket, "get_chapter_content", %{"work_id" => work.id, "chapter_id" => ch_id})
    assert_reply(ch_ref, :ok, %{content: "雪幕压低，哨塔上的铜铃发出一声闷响。"})

    stats_ref = push(socket, "get_work_stats", %{"work_id" => work.id})
    assert_reply(stats_ref, :ok, %{chapters: 1, drafts_accepted: 1})

    export_dir = Path.join(System.tmp_dir!(), "ws_export_#{System.unique_integer([:positive])}")
    on_exit(fn -> File.rm_rf!(export_dir) end)
    exp_ref = push(socket, "export_work", %{"work_id" => work.id, "export_dir" => export_dir})
    assert_reply(exp_ref, :ok, %{chapter_count: 1, path: export_path})
    assert File.exists?(export_path)
    original_export = File.read!(export_path)

    # A real occupied directory/filename fails without killing the author channel.
    blocked = Path.join(export_dir, "occupied")
    File.write!(blocked, "keep")
    failed = push(socket, "export_work", %{"work_id" => work.id, "export_dir" => blocked})
    assert_reply(failed, :error, %{reason: "export_write_failed"})
    assert File.read!(blocked) == "keep"
    assert File.read!(export_path) == original_export

    # The final target is a directory. Staging must be reclaimed after rename failure.
    other_dir = Path.join(export_dir, "other")
    collision = Path.join(other_dir, Path.basename(export_path))
    File.mkdir_p!(collision)
    File.write!(Path.join(collision, "keep"), "keep")
    failed = push(socket, "export_work", %{"work_id" => work.id, "export_dir" => other_dir})
    assert_reply(failed, :error, %{reason: "export_write_failed"})
    assert File.ls!(other_dir) == [Path.basename(collision)]
    assert File.read!(Path.join(collision, "keep")) == "keep"

    check = push(socket, "get_chapter_content", %{"work_id" => work.id, "chapter_id" => ch_id})
    assert_reply(check, :ok, %{content: "雪幕压低，哨塔上的铜铃发出一声闷响。"})
    retry = push(socket, "export_work", %{"work_id" => work.id, "export_dir" => export_dir})
    assert_reply(retry, :ok, %{path: ^export_path, chapter_count: 1})
    assert File.read!(export_path) =~ "雪幕压低，哨塔上的铜铃发出一声闷响。"

    assert Enum.sort(File.ls!(export_dir)) ==
             Enum.sort([Path.basename(export_path), "other", "occupied"])

    Agent.stop(step_counter)
  end
end

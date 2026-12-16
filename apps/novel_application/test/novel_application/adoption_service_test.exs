defmodule NovelApplication.AdoptionServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub

  alias NovelApplication.{
    AdoptionService,
    AuthoringAgent,
    ReadingProjectionService,
    WorkService
  }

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

    {:ok, work} = WorkService.create(%{title: "采纳门禁验证"})
    {:ok, _} = AuthoringAgent.subscribe(work.id)
    %{work: work}
  end

  test "只交稿时档案只能查阅，作者在主对话明确采用后能立即回读且重放不重复写入",
       %{
         work: work
       } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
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
          {:ok,
           %{
             content: "",
             tool_calls: [
               first_prose_call(work.id, "call-prose-1", "初入雾港", "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。")
             ]
           }}

        3 ->
          {:ok, %{content: "请审阅第一章正文候选。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "写第一章"})
    assert turn.turn_result["adoption_state"]["pending"] == []
    assert [pending] = NovelPersistence.AdoptionRepository.inbox(work.id).pending_adoptions
    assert pending["source_turn_ref"] == turn.turn_id
    art_id = pending["artifact_id"]

    assert {:error, :artifact_not_found} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:missing",
               "target_ref" => "missing",
               "source_turn_ref" => turn.turn_id
             })

    assert {:error, :adoption_source_changed} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:#{art_id}",
               "target_ref" => art_id,
               "source_turn_ref" => "another-discussion"
             })

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "not-offered",
               "target_ref" => art_id,
               "source_turn_ref" => turn.turn_id
             })

    for action <- pending["available_actions"],
        action["action_type"] in ~w(accept edit_then_accept discard) do
      input =
        if action["action_type"] == "edit_then_accept",
          do: Map.put(action, "payload", %{"edited_content" => "不应由档案写入。"}),
          else: action

      assert {:error, :adoption_action_unavailable} =
               AdoptionService.handle_action(work.id, turn.session_id, input)
    end

    assert ReadingProjectionService.chapter_directory(work.id) == []

    assert {:ok, %{inbox_pending_adoptions: [original], open_author_question_turn_results: []}} =
             NovelApplication.WorkSessionService.show(work.id, turn.session_id)

    assert original["artifact_id"] == art_id
    assert original["payload"]["body"] == "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。"
    assert original["available_actions"] == []

    action = Enum.find(pending["available_actions"], &(&1["action_type"] == "accept"))
    approve = NovelPersistence.DataCase.prose_approval_fixture(work.id, turn.session_id, action)

    assert {:ok, %{"action_status" => "adopted", "duplicate" => false, "effect" => effect}} =
             approve.()

    chapter_id = effect["chapter_id"]

    assert {:ok, chapter} = ReadingProjectionService.chapter_content(chapter_id, work.id)
    assert chapter.content == "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。"
    assert effect["source_hash"] == chapter.source_hash
    refute Map.has_key?(effect, "summary_targets")

    %{observation: page} =
      NovelApplication.AgentTools.execute(
        "read_chapter",
        %{"chapter_id" => chapter_id},
        "read",
        %{
          work_id: work.id
        }
      )

    assert page.status == "ok"
    assert page.content["summary"] =~ "初入雾港"
    refute page.content["summary"] =~ "【章摘要】"
    assert Enum.map_join(page.content["segments"], "", & &1["text"]) == chapter.content
    assert NovelCommon.RequestIR.Observation.usable?(page)

    assert {:ok, %{"duplicate" => true, "effect" => ^effect}} = approve.()
    assert Agent.get(step_counter, & &1) == 3
    Agent.stop(step_counter)
  end

  test "a late reconsideration keeps its original basis and a busy retry consumes no edit", %{
    work: work
  } do
    alias NovelApplication.{SessionHistory, WorkArchiveService}
    alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo, DataCase, InteractionRepo}

    {row, _} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "character_seed",
        title: "送信人",
        payload: %{"name" => "送信人"}
      })

    inbox = fn -> AdoptionRepository.inbox(work.id).pending_adoptions end
    [idea] = inbox.()

    action = fn entry, type ->
      Enum.find(entry["available_actions"], &(&1["action_type"] == type))
    end

    {_, profile} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "work_profile",
        payload: %{"title" => "潮汐", "premise" => "镇上最后一班船停航了。"}
      })

    author = self()
    step = :atomics.new(1, [])

    Stub.set_handler(fn request ->
      n = :atomics.add_get(step, 1, 1)

      if n in [1, 2] do
        send(author, {:waiting, n, self(), SessionHistory.supplied_formal_context_basis(request)})

        receive do
          :proceed -> :ok
        after
          5_000 -> flunk("author did not release request #{n}")
        end
      end

      if n == 1 do
        call = %{
          id: "late-letter",
          name: "propose_character",
          arguments: %{"name" => "阿芦", "summary" => "每天搭船送信。", "used_materials" => []}
        }

        {:ok, %{content: "", tool_calls: [call]}}
      else
        {:ok, %{content: "送信人的去向留待商量。", tool_calls: []}}
      end
    end)

    scope = {work.id, row.session_id}
    handle = &AdoptionService.handle_action(work.id, row.session_id, &1)
    discuss = Map.put(action.(idea, "discuss_candidate"), "discussion_submission_id", "review-1")
    assert {:ok, %{action_status: "discussion_started", run_id: run}} = handle.(discuss)
    assert_receive {:waiting, 1, first, basis}, 5_000
    assert {:ok, %{action_status: "adopted"}} = handle.(profile)
    current = CreativeMaterialRepo.formal_context_basis(work.id)
    assert {:changed, ["profile"]} = CreativeMaterialRepo.formal_context_changes(basis, current)
    send(first, :proceed)

    assert_receive {:waiting, 2, second, _}, 5_000
    pending = inbox.()
    late = Enum.find(pending, &(&1["source_turn_ref"] == "review-1"))
    assert late["formal_context_basis"] == basis
    text = "雨里  灯亮了。\r\n她沿岸走了三十里。"
    edit = Map.put(action.(late, "edit_then_accept"), "payload", %{"edited_content" => text})
    retry = Map.put(edit, "discussion_submission_id", "review-2")
    assert {_, ^run} = owner = AuthoringAgent.runtime_owner(scope)
    assert {:ok, %{action_status: "discussion_required"}} = handle.(edit)
    assert {:ok, %{action_status: "discussion_required"}} = handle.(retry)
    assert {:ok, %{duplicate: true, run_id: ^run}} = handle.(discuss)
    assert AuthoringAgent.runtime_owner(scope) == owner
    assert InteractionRepo.author_submission(scope, "review-2") == nil
    assert inbox.() == pending
    assert WorkArchiveService.characters(work.id) == []
    send(second, :proceed)
    assert_receive {:turn_result, %{"turn_id" => "review-1", "status" => "completed"}}, 5_000

    assert {:ok, %{action_status: "discussion_started", run_id: next}} = handle.(retry)
    assert_receive {:turn_result, %{"turn_id" => "review-2", "status" => "completed"}}, 5_000
    source = InteractionRepo.author_submission(scope, "review-2").content["submission"]["source"]
    assert source["reason"] == "formal_context_basis_changed"
    assert source["changed_scopes"] == ["profile"]
    assert source["author_edit"] == %{"edited_content" => text}
    assert {:ok, %{duplicate: true, run_id: ^next}} = handle.(retry)
    changed = put_in(retry, ["payload", "edited_content"], "改稿")
    assert {:error, :submission_conflict} = handle.(changed)
    assert WorkArchiveService.characters(work.id) == []
  end

  test "a literal successor keeps both author bytes and the discussion it can resolve", %{
    work: work
  } do
    alias NovelPersistence.{AdoptionRepository, DataCase}

    Stub.set_handler(fn _ -> {:ok, %{content: "名字先留在讨论里。", tool_calls: []}} end)
    {:ok, turn} = run_turn(%{work_id: work.id, text: "名字我选“周苇”。"})

    # A retained idea without a current execution basis can still be discussed.
    DataCase.propose_fixture(work.id, %{
      artifact_type: "character_seed",
      title: "送信人",
      payload: %{"name" => "送信人"}
    })

    [idea] = AdoptionRepository.inbox(work.id).pending_adoptions
    discuss = Enum.find(idea["available_actions"], &(&1["action_type"] == "discuss_candidate"))

    request = "请按我选的名字原样登记。"

    call = %{
      id: "literal-name",
      name: "register_author_content",
      arguments: %{
        "registration_request" => %{
          "source_ref" => "author_input:confirm-name",
          "quote" => request
        },
        "artifact_type" => "character_seed",
        "author_content_source_ref" => "author_input:" <> turn.turn_id,
        "source_fields" => %{"name" => %{"quote" => "周苇"}},
        "payload" => %{}
      }
    }

    step = :atomics.new(1, [])

    parent = self()

    Stub.set_handler(fn ir ->
      case :atomics.add_get(step, 1, 1) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "ask_author",
                 id: "which-name",
                 arguments: %{
                   "mode" => "ask_and_wait",
                   "delivery" => "unchanged",
                   "after_answer" => "continue",
                   "question" => "这次沿用以前选的名字，还是另起一个？"
                 }
               }
             ]
           }}

        2 ->
          send(parent, {:immediate, ir})
          {:ok, %{content: "", tool_calls: [call]}}

        _ ->
          {:ok, %{content: "请核对名字。", tool_calls: []}}
      end
    end)

    handle = &AdoptionService.handle_action(work.id, turn.session_id, &1)
    action = Map.put(discuss, "discussion_submission_id", "discuss-name")
    assert {:ok, %{action_status: "discussion_started", run_id: run}} = handle.(action)
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    ref = q["question_ref"]

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               run,
               %{
                 action_id: "reply:" <> ref,
                 question_ref: ref,
                 target_ref: ref,
                 expected_goal_version: q["goal_version"],
                 source_turn_ref: q["source_turn_ref"],
                 text: request,
                 turn_id: "confirm-name"
               },
               {work.id, turn.session_id}
             )

    assert_receive {:turn_result, %{"turn_id" => "discuss-name", "status" => "completed"}}, 5_000

    inbox = AdoptionRepository.inbox(work.id)

    [successor] =
      Enum.filter(inbox.pending_adoptions, &(&1["source_turn_ref"] == "discuss-name"))

    assert_receive {:immediate, ir}

    assert %{"run_id" => ^run, "turn_ref" => "discuss-name"} =
             NovelApplication.SessionHistory.supplied_reconsideration(ir)

    assert %{"run_id" => ^run, "turn_ref" => "discuss-name"} =
             successor["reconsideration_context"]

    assert is_map(successor["discussion_source"])
    assert successor["payload"]["name"] == "周苇"
    assert successor["payload"]["author_source"]["ref"] == "author_input:" <> turn.turn_id

    original = fn ->
      Enum.find(AdoptionRepository.inbox(work.id).pending_adoptions, fn entry ->
        entry["artifact_id"] == idea["artifact_id"]
      end)
    end

    close = fn ->
      Enum.find(original.()["available_actions"], &(&1["action_type"] == "close_candidate"))
    end

    refute close.()
    accept = Enum.find(successor["available_actions"], &(&1["action_type"] == "accept"))
    assert {:ok, %{action_status: "adopted", decision_ref: receipt}} = handle.(accept)
    assert %{"solution" => %{"decision_ref" => ^receipt}} = closure = close.()
    assert closure["solution"]["artifact_ref"] == "artifact:" <> successor["artifact_id"]
    assert {:ok, %{action_status: "closed"}} = handle.(closure)
    assert original.()["payload"] == idea["payload"]
    assert original.()["attention_reason"] == "author_resolved_by_successor"
  end

  test "edit_then_accept saves author edited content and discard writes nothing to canon", %{
    work: work
  } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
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
          {:ok,
           %{
             content: "",
             tool_calls: [
               first_prose_call(work.id, "call-p1", "雨夜", "AI 原稿。"),
               %{
                 id: "call-c1",
                 name: "propose_character",
                 arguments: %{"name" => "舍弃角色", "summary" => "不会入库", "used_materials" => []}
               }
             ]
           }}

        3 ->
          {:ok, %{content: "已生成两项候选。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "起草并建人物"})
    assert turn.turn_result["adoption_state"]["pending"] == []

    assert [prose_art, char_art] =
             NovelPersistence.AdoptionRepository.inbox(work.id).pending_adoptions

    accept = Enum.find(prose_art["available_actions"], &(&1["action_type"] == "accept"))

    approve =
      NovelPersistence.DataCase.prose_approval_fixture(
        work.id,
        turn.session_id,
        accept,
        "作者亲手改写的定稿正文。"
      )

    assert {:ok, %{"effect" => %{"chapter_id" => chapter_id}}} = approve.()

    assert {:ok, %{content: "作者亲手改写的定稿正文。"}} =
             ReadingProjectionService.chapter_content(chapter_id, work.id)

    assert {:ok, discarded} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "discard",
               "action_id" => "discard:#{char_art["artifact_id"]}",
               "target_ref" => char_art["artifact_id"],
               "source_turn_ref" => turn.turn_id
             })

    assert discarded.action_status == "discarded"
    assert NovelApplication.WorkArchiveService.characters(work.id) == []

    facts =
      NovelPersistence.InteractionRepo.committed_adoption_decisions(
        work.id,
        turn.session_id,
        [],
        []
      )

    by_status = Map.new(facts, &{&1["adoption_status"], &1})
    assert map_size(by_status) == 2
    edited_fact = by_status["EDITED_ACCEPTED"]
    assert edited_fact["edited_content"] == "作者亲手改写的定稿正文。"
    assert edited_fact["adopted_effect"]["chapter_id"] == chapter_id
    refute Map.has_key?(edited_fact["adopted_effect"], "prose_text")
    assert by_status["DISCARDED"]["adopted_effect"] == nil
    assert Agent.get(step_counter, & &1) == 3

    # Actual later provider preparation consumes the committed decisions,
    # not a new model inference about the original proposal.
    Stub.set_handler(fn request ->
      supplied =
        for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => decisions}}]} <-
              request.messages,
            decision <- decisions,
            do: decision

      assert MapSet.new(supplied) == MapSet.new(facts)
      {:ok, %{content: "已按你的决定继续讨论。", tool_calls: []}}
    end)

    assert {:ok, _} =
             run_turn(%{work_id: work.id, session_id: turn.session_id, text: "继续讨论刚才的决定。"})

    Agent.stop(step_counter)
  end

  test "each closed exchange delivers only its own candidate; author decisions during the run feed later requests",
       %{work: work} do
    author = self()
    {:ok, steps} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn request ->
      step = Agent.get_and_update(steps, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "candidate-a",
                 name: "propose_character",
                 arguments: %{"name" => "沈砚", "summary" => "第一版人物", "used_materials" => []}
               }
             ]
           }}

        2 ->
          send(author, {:waiting, self(), 2})

          receive do
            :proceed -> :ok
          after
            5_000 -> flunk("author did not release the second request")
          end

          {:ok,
           %{
             content: "另一种人物设定。",
             tool_calls: [
               %{
                 id: "candidate-b",
                 name: "propose_character",
                 arguments: %{"name" => "沈砚", "summary" => "第二版人物", "used_materials" => []}
               }
             ]
           }}

        3 ->
          assert Jason.encode!(request.messages) =~ "\"adoption_status\":\"ACCEPTED\""
          assert Jason.encode!(request.messages) =~ "candidate-a"
          send(author, {:waiting, self(), 3})

          receive do
            :proceed -> :ok
          after
            5_000 -> flunk("author did not release the third request")
          end

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-after-decision",
                 name: "read_archive",
                 arguments: %{"facet" => "characters"}
               }
             ]
           }}

        4 ->
          facts =
            for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => decisions}}]} <-
                  request.messages,
                fact <- decisions,
                do: {fact["source_tool_result_ref"], fact["adoption_status"]}

          assert MapSet.new(facts) ==
                   MapSet.new([{"candidate-a", "ACCEPTED"}, {"candidate-b", "DISCARDED"}])

          {:ok, %{content: "已按作者选择保留第一版。", tool_calls: []}}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "给我两个不同的人物版本。"})
    run_id = started.run_id
    session_id = started.session_id
    turn_id = started.turn_id

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "assistant_message" => %{"text" => ""} = message,
                      "adoption_state" => %{"pending" => [a]}
                    }},
                   5_000

    refute Map.has_key?(message, "provider_call_ref")
    assert_receive {:waiting, worker_a, 2}, 5_000
    assert {_owner, ^run_id} = AuthoringAgent.runtime_owner({work.id, session_id})
    assert NovelApplication.WorkArchiveService.characters(work.id) == []
    assert [offered_a] = NovelPersistence.AdoptionRepository.inbox(work.id).pending_adoptions
    assert offered_a["artifact_id"] == a["artifact_id"]
    assert offered_a["source_tool_result_ref"] == "candidate-a"

    accept = Enum.find(offered_a["available_actions"], &(&1["action_type"] == "accept"))

    assert {:ok, %{action_status: "adopted"}} =
             AdoptionService.handle_action(work.id, session_id, accept)

    send(worker_a, :proceed)

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "assistant_message" => %{"text" => "另一种人物设定。"},
                      "adoption_state" => %{"pending" => [b]}
                    }},
                   5_000

    assert_receive {:waiting, worker_b, 3}, 5_000
    assert b["artifact_id"] != a["artifact_id"]
    assert {_owner, ^run_id} = AuthoringAgent.runtime_owner({work.id, session_id})
    assert [offered_b] = NovelPersistence.AdoptionRepository.inbox(work.id).pending_adoptions
    assert offered_b["artifact_id"] == b["artifact_id"]
    assert offered_b["source_tool_result_ref"] == "candidate-b"

    discard = Enum.find(offered_b["available_actions"], &(&1["action_type"] == "discard"))

    assert {:ok, %{action_status: "discarded"}} =
             AdoptionService.handle_action(work.id, session_id, discard)

    send(worker_b, :proceed)

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "completed",
                      "adoption_state" => %{"pending" => [], "resolved" => []},
                      "available_actions" => []
                    }},
                   5_000

    assert Agent.get(steps, & &1) == 4

    assert %{pending_adoptions: [], resolved_adoptions: resolved} =
             NovelPersistence.AdoptionRepository.inbox(work.id)

    assert MapSet.new(resolved, &{&1["artifact_id"], &1["adoption_status"]}) ==
             MapSet.new([{a["artifact_id"], "ACCEPTED"}, {b["artifact_id"], "DISCARDED"}])

    assert [%{name: "沈砚", summary: "第一版人物"}] =
             NovelApplication.WorkArchiveService.characters(work.id)

    # Count actual stored candidate occurrences, not a deduplicated inbox projection.
    delivered =
      for row <- NovelPersistence.WorkSessionRepo.transcript(session_id),
          kind <- ["pending", "resolved"],
          entry <- get_in(row.content, ["turn_result", "adoption_state", kind]) || [],
          do: entry["artifact_id"]

    assert Enum.sort(delivered) == Enum.sort([a["artifact_id"], b["artifact_id"]])
  end

  defp first_prose_call(work_id, call, title, body) do
    %{
      id: call,
      name: "propose_prose",
      arguments: NovelPersistence.DataCase.initial_prose_args(work_id, title, body)
    }
  end

  defp run_turn(params) do
    assert {:ok, started} = AuthoringAgent.start_turn(params)
    turn_id = started.turn_id

    assert_receive {:turn_result, %{"turn_id" => ^turn_id, "status" => status} = result}
                   when status != "running",
                   5_000

    {:ok, Map.put(started, :turn_result, result)}
  end
end

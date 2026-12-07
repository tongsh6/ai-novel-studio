defmodule NovelApplication.AuthoringAgentTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub

  alias NovelApplication.{
    AuthoringAgent,
    ReadingProjectionService,
    SessionHistory,
    WorkArchiveService,
    WorkService
  }

  alias NovelPersistence.{AuthoringSessionLog, Repo}
  import NovelPersistence.DataCase, only: [adopt_fixture: 2]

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

    {:ok, work} = WorkService.create(%{title: "青冥纪", genre: "仙侠"})
    {:ok, _} = AuthoringAgent.subscribe(work.id)
    %{work: work}
  end

  test "completes plain conversation turn and persists canonical history", %{work: work} do
    Stub.set_handler(fn _ir ->
      {:ok, %{content: "我们可以先定下主角的处境。", tool_calls: []}}
    end)

    assert {:ok, res} =
             run_turn(%{
               work_id: work.id,
               text: "  帮我构思开篇  "
             })

    assert res.turn_result["status"] == "completed"
    assert res.turn_result["assistant_message"]["text"] == "我们可以先定下主角的处境。"
    assert res.turn_result["adoption_state"]["pending"] == []

    history = SessionHistory.load_messages(work.id, res.session_id)
    assert Enum.map(history, & &1.canonical_ref.run_sequence) == [1, 2, 3, 4]

    assert Enum.all?(
             history,
             &(&1.canonical_ref.run_id == res.run_id and
                 &1.canonical_ref.run_status == "completed")
           )

    assert Enum.find(history, &(&1.role == "user")).blocks == [
             %{type: "text", text: "  帮我构思开篇  "}
           ]

    assert AuthoringSessionLog.fetch_segment(res.run_id).header["status"] == "completed"
  end

  test "executes native read_archive & propose_prose loop while enforcing tentative-first gate",
       %{
         work: work
       } do
    {:ok, other_work} = WorkService.create(%{title: "隔壁作品"})

    {:ok, _} =
      adopt_fixture(other_work.id, %{
        artifact_type: "character_seed",
        payload: %{"name" => "他作机密人物", "summary" => "不可跨作品读取"}
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "character_seed",
        payload: %{"name" => "沈砚", "role" => "账房学徒", "summary" => "熟知旧账"}
      })

    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "call-read-1", name: "read_archive", arguments: %{"facet" => "characters"}}
             ]
           }}

        2 ->
          encoded = Jason.encode!(ir.messages)
          assert encoded =~ "沈砚"
          refute encoded =~ "他作机密人物"

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-propose-1",
                 name: "propose_prose",
                 arguments: %{
                   "chapter_seq" => 1,
                   "chapter_title" => "寒夜清账",
                   "body" => "沈砚拨开油灯灯芯，在旧账册夹缝里摸到一张残页。"
                 }
               }
             ]
           }}

        _ ->
          {:ok, %{content: "已为你起草第一章候选正文，请决定是否采纳。", tool_calls: []}}
      end
    end)

    assert {:ok, res} =
             run_turn(%{
               work_id: work.id,
               text: "结合已有角色写第一章开头"
             })

    Agent.stop(step_counter)

    tr = res.turn_result
    assert tr["status"] == "completed"
    assert [pending] = tr["adoption_state"]["pending"]
    assert pending["artifact_type"] == "prose_fragment"
    assert pending["adoption_status"] == "TENTATIVE"
    assert length(tr["available_actions"]) == 3

    # 严格不变量：未采纳前权威章节表为零
    assert ReadingProjectionService.chapter_directory(work.id) == []
    assert WorkArchiveService.stats(work.id).words_total == 0
  end

  test "pauses on ask_author and resumes when author answers", %{work: work} do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-ask-1",
                 name: "ask_author",
                 arguments: %{
                   "question" => "第一章希望以什么基调切入？",
                   "options" => [
                     %{"label" => "冷峻悬疑", "value" => "冷峻悬疑"},
                     %{"label" => "轻松市井", "value" => "轻松市井"}
                   ]
                 }
               }
             ]
           }}

        _ ->
          assert Jason.encode!(ir.messages) =~ "冷峻悬疑"
          {:ok, %{content: "明白，接下来按冷峻悬疑基调推进。", tool_calls: []}}
      end
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "准备开篇"})

    assert_receive {:turn_result, %{"status" => "awaiting_author", "author_question" => q}}, 2_000
    assert q["question"] == "第一章希望以什么基调切入？"
    assert length(q["options"]) == 2
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "awaiting_author"

    answer = %{
      text: "冷峻悬疑",
      turn_id: "reply-question-1",
      question_ref: q["question_ref"],
      target_ref: q["question_ref"],
      source_turn_ref: q["source_turn_ref"],
      action_id: "reply:#{q["question_ref"]}",
      expected_goal_version: q["goal_version"]
    }

    scope = {work.id, started.session_id}

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               %{answer | expected_goal_version: 2},
               scope
             )

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, answer, scope)

    assert_receive {:turn_result,
                    %{"status" => "completed", "assistant_message" => %{"text" => text}}},
                   2_000

    assert text =~ "冷峻悬疑"
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "completed"

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "user")
           ) == 2

    Agent.stop(step_counter)
  end

  test "a failed run retains its real tool exchange and the next turn can continue", %{work: work} do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      if step == 1 do
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "call-history-1", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      else
        {:error, %{type: :provider_internal, message: "本地模型临时失败"}}
      end
    end)

    assert {:ok, first} =
             run_turn(%{work_id: work.id, text: "查一下概况"})

    Agent.stop(step_counter)
    assert first.turn_result["status"] == "failed"

    Stub.set_handler(fn ir ->
      assert "call-history-1" in NovelCommon.RequestIR.call_ids(ir.messages)
      assert Enum.any?(ir.messages, &(&1.role == "tool"))
      {:ok, %{content: "继续。", tool_calls: []}}
    end)

    assert {:ok, next} =
             run_turn(%{
               work_id: work.id,
               session_id: first.session_id,
               text: "后续问题"
             })

    assert next.turn_result["status"] == "completed"
    assert AuthoringSessionLog.fetch_segment(first.run_id).header["status"] == "failed"
    assert AuthoringSessionLog.fetch_segment(next.run_id).header["status"] == "completed"

    assert {:ok, %{source_refs: [], content: %{"matches" => [_ | _]}}} =
             SessionHistory.read_history(work.id, first.session_id, %{"query" => "查一下概况"})

    assert {:ok, %{status: "ok", source_refs: [%{ref: ref}], content: %{"summary" => text}}} =
             SessionHistory.read_history(work.id, first.session_id, %{
               "run_id" => first.run_id,
               "run_sequence" => 3
             })

    assert ref == "session_message:#{first.run_id}:3"
    assert text =~ "查一下概况"
  end

  test "control remains responsive while provider is blocked and late cancelled result cannot execute tools",
       %{work: work} do
    author = self()

    Stub.set_handler(fn _ir ->
      send(author, {:provider_waiting, self()})

      receive do
        :release_provider ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "late-proposal",
                 name: "propose_prose",
                 arguments: %{"chapter_seq" => 1, "body" => "不能执行的旧候选"}
               }
             ]
           }}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先生成，再取消"})
    assert_receive {:provider_waiting, worker}, 2_000
    worker_ref = Process.monitor(worker)
    scope = {work.id, started.session_id}

    assert {owner, run_id} = AuthoringAgent.runtime_owner(scope)
    assert run_id == started.run_id
    owner_ref = Process.monitor(owner)

    assert %{state: %{"phase" => "calling_model", "runtime_live" => true}, events: events} =
             AuthoringAgent.runtime_snapshot(owner)

    assert Enum.any?(events, &(&1.event_type == "run_started"))

    assert {:error, :session_busy} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               session_id: started.session_id,
               text: "重复发起"
             })

    assert AuthoringAgent.runtime_owner(scope) == {owner, started.run_id}

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "user")
           ) == 1

    assert {:ok, %{"phase" => "cancelling", "status" => "running"}} =
             AuthoringAgent.cancel(started.run_id, scope)

    assert Process.alive?(worker)
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "running"
    refute_receive {:turn_result, %{"status" => "cancelled"}}, 50

    send(worker, :release_provider)
    assert_receive {:DOWN, ^worker_ref, :process, ^worker, :normal}, 2_000

    assert_receive {:turn_result,
                    %{"status" => "cancelled", "adoption_state" => %{"pending" => []}}},
                   2_000

    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "cancelled"

    refute Enum.any?(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "tool")
           )

    assert_receive {:DOWN, ^owner_ref, :process, ^owner, :normal}, 2_000
    assert AuthoringAgent.runtime_owner(scope) == nil
    Stub.set_handler(fn _ir -> {:ok, %{content: "原会话继续", tool_calls: []}} end)
    assert {:ok, next} = run_turn(%{work_id: work.id, session_id: started.session_id, text: "继续"})
    assert next.turn_result["status"] == "completed"
  end

  test "steer persists author input before ending the old execution and resumes the same run", %{
    work: work
  } do
    author = self()

    Stub.set_handler(fn ir ->
      if Jason.encode!(ir.messages) =~ "不用打斗，改用对话" do
        send(author, {:new_execution, self()})
        {:ok, %{content: "以对话解决冲突。", tool_calls: []}}
      else
        send(author, {:old_execution, self()})

        receive do
          :release_old ->
            {:ok,
             %{
               content: "旧目标不应采用",
               tool_calls: [
                 %{
                   id: "stale-call",
                   name: "propose_prose",
                   arguments: %{"chapter_seq" => 1, "body" => "旧目标"}
                 }
               ]
             }}
        end
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "写打斗"})
    assert_receive {:old_execution, worker}, 2_000
    ref = Process.monitor(worker)
    scope = {work.id, started.session_id}

    assert {:ok, %{run_id: run_id, goal_version: 2, agent_run_state: %{"phase" => "steering"}}} =
             AuthoringAgent.steer(
               started.run_id,
               "不用打斗，改用对话",
               %{expected_goal_version: 1, turn_id: "steer-input"},
               scope
             )

    assert run_id == started.run_id

    assert Enum.any?(SessionHistory.load_messages(work.id, started.session_id), fn m ->
             m.role == "user" and m.blocks == [%{type: "text", text: "不用打斗，改用对话"}]
           end)

    refute_receive {:new_execution, _}, 50

    send(worker, :release_old)
    assert_receive {:DOWN, ^ref, :process, ^worker, :normal}, 2_000
    assert_receive {:new_execution, next_worker}, 2_000
    refute next_worker == worker

    assert_receive {:turn_result,
                    %{
                      "status" => "completed",
                      "assistant_message" => %{"text" => "以对话解决冲突。"},
                      "adoption_state" => %{"pending" => []}
                    }},
                   2_000

    assert AuthoringSessionLog.fetch_segment(run_id).header["status"] == "completed"
  end

  test "an actual execution process exit records a failed run and does not kill the run owner before closure",
       %{work: work} do
    author = self()

    Stub.set_handler(fn _ir ->
      send(author, {:worker_ready, self()})

      receive do
        :exit_worker -> exit(:provider_worker_failed)
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "异常退出"})
    assert_receive {:worker_ready, worker}, 2_000
    ref = Process.monitor(worker)
    send(worker, :exit_worker)
    assert_receive {:DOWN, ^ref, :process, ^worker, :provider_worker_failed}, 2_000
    assert_receive {:turn_result, %{"status" => "failed"}}, 2_000
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "failed"
  end

  defp run_turn(params) do
    assert {:ok, started} = AuthoringAgent.start_turn(params)
    turn_id = started.turn_id
    assert_receive {:turn_result, %{"turn_id" => ^turn_id} = result}, 5_000
    {:ok, Map.put(started, :turn_result, result)}
  end
end

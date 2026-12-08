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
                   "mode" => "create",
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
                 arguments: %{"mode" => "create", "chapter_seq" => 1, "body" => "不能执行的旧候选"}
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
                   arguments: %{"mode" => "create", "chapter_seq" => 1, "body" => "旧目标"}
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

  test "manual compaction commits only a measured checkpoint and continues from the reduced window",
       %{work: work} do
    {scope, original, marker} = compaction_history(work)
    {work_id, sid} = scope
    {:ok, %{transcript: transcript}} = NovelApplication.WorkSessionService.show(work_id, sid)

    # A provider without a count-only boundary must not generate instead.
    assert "count_unavailable" == compact_and_wait(scope)
    assert SessionHistory.load_messages(work_id, sid) == original

    count_provider(fn _body -> {:ok, 200, %{"input_tokens" => 1000}} end)
    assert "no_change" == compact_and_wait(scope)
    assert SessionHistory.load_messages(work_id, sid) == original

    test_pid = self()

    count_provider(fn body ->
      contains_original = Jason.encode!(body) =~ marker
      send(test_pid, {:measured_original, contains_original})
      {:ok, 200, %{"input_tokens" => if(contains_original, do: 2000, else: 1000)}}
    end)

    assert {:ok, %{operation_id: id, pid: pid}} = AuthoringAgent.start_compaction(work_id, sid)
    assert "compacted" == await_compaction(id, pid)
    assert_receive {:measured_original, true}
    assert_receive {:measured_original, false}

    committed = SessionHistory.load_messages(work_id, sid)
    assert Enum.drop(committed, -1) == original

    assert %{
             role: "checkpoint",
             canonical_ref: %{run_id: ^id, parent_turn_ref: nil, operation_kind: "compaction"}
           } =
             List.last(committed)

    segment = AuthoringSessionLog.fetch_segment(id)
    assert segment.parent_turn_ref == nil
    assert segment.header["before_tokens"] == 2000
    assert segment.header["after_tokens"] == 1000
    assert segment.message_count == 1

    assert {:ok, %{transcript: ^transcript}} =
             NovelApplication.WorkSessionService.show(work_id, sid)

    context = %{work_id: work_id, session_id: sid}

    assert %{observation: directory, artifact: nil, question: nil} =
             NovelApplication.AgentTools.execute(
               "session_message_read",
               %{"run_id" => id, "run_sequence" => 1},
               "read-compaction-directory",
               context
             )

    assert directory.status == "ok"
    assert directory.source_refs == [%{ref: "session_message:#{id}:1", version: 1}]
    refute directory.content["summary"] =~ marker

    assert %{"covered_sources" => sources} = Jason.decode!(directory.content["summary"])
    old_observation = Enum.find(original, &(&1.role == "tool"))
    ref = old_observation.canonical_ref

    assert %{"locator" => locator} = Enum.find(sources, &(&1["role"] == "tool"))
    assert locator == %{"run_id" => ref.run_id, "run_sequence" => ref.run_sequence}

    assert %{observation: page, artifact: nil, question: nil} =
             NovelApplication.AgentTools.execute(
               "session_message_read",
               locator,
               "read-original",
               context
             )

    assert page.content["summary"] =~ marker

    assert page.source_refs == [
             %{ref: "session_message:#{ref.run_id}:#{ref.run_sequence}", version: 1}
           ]

    assert "no_change" == compact_and_wait(scope)
    refute_received {:measured_original, _}
    assert SessionHistory.load_messages(work_id, sid) == committed

    Application.put_env(:novel_agent, :provider, default: :stub)

    Stub.set_handler(fn ir ->
      encoded = Jason.encode!(ir.messages)
      refute encoded =~ marker
      assert encoded =~ "查一下人物档案"
      refute encoded =~ "\"covered_sources\":"
      assert encoded =~ "继续讨论"
      {:ok, %{content: "已继续创作。", tool_calls: []}}
    end)

    assert {:ok, next} = run_turn(%{work_id: work_id, session_id: sid, text: "继续创作"})
    assert next.turn_result["status"] == "completed"
  end

  test "manual compaction releases ownership after cancellation and cannot commit into an exited session",
       %{work: work} do
    {scope, original, marker} = compaction_history(work)
    {work_id, sid} = scope
    test_pid = self()

    count_provider(fn body ->
      if Jason.encode!(body) =~ marker do
        send(test_pid, {:count_waiting, self()})

        receive do
          :finish_count -> {:ok, 200, %{"input_tokens" => 2000}}
        after
          5000 -> flunk("count-only test did not release its request")
        end
      else
        {:ok, 200, %{"input_tokens" => 1000}}
      end
    end)

    assert {:ok, %{operation_id: id, pid: pid}} = AuthoringAgent.start_compaction(work_id, sid)
    assert_receive {:count_waiting, counter}, 2000
    counter_ref = Process.monitor(counter)
    assert {:error, :session_busy} = AuthoringAgent.start_compaction(work_id, sid)

    assert {:error, :session_busy} =
             AuthoringAgent.start_turn(%{work_id: work_id, session_id: sid, text: "继续"})

    assert {:ok, _} = AuthoringAgent.cancel(id, scope)
    assert "cancelled" == await_compaction(id, pid)
    assert_receive {:DOWN, ^counter_ref, :process, ^counter, _}, 2000
    assert AuthoringAgent.runtime_owner(scope) == nil
    assert AuthoringSessionLog.fetch_segment(id) == nil
    assert SessionHistory.load_messages(work_id, sid) == original

    assert {:ok, %{operation_id: next_id, pid: next_pid}} =
             AuthoringAgent.start_compaction(work_id, sid)

    assert_receive {:count_waiting, next_counter}, 2000
    assert {:ok, _} = NovelApplication.WorkSessionService.create(work_id, %{title: "新的创作会话"})
    send(next_counter, :finish_count)
    assert "session_read_only" == await_compaction(next_id, next_pid)
    assert AuthoringSessionLog.fetch_segment(next_id) == nil
    assert SessionHistory.load_messages(work_id, sid) == original
    assert {:error, :session_read_only} = AuthoringAgent.start_compaction(work_id, sid)
  end

  defp compaction_history(work) do
    old = Application.get_env(:novel_application, :auto_maintenance)
    old_splash = Application.get_env(:novel_agent, NovelAgent.Provider.Splash)

    on_exit(fn ->
      Application.put_env(:novel_application, :auto_maintenance, old)

      if old_splash,
        do: Application.put_env(:novel_agent, NovelAgent.Provider.Splash, old_splash),
        else: Application.delete_env(:novel_agent, NovelAgent.Provider.Splash)
    end)

    Application.put_env(:novel_application, :auto_maintenance,
      enabled: false,
      keep_recent_turns: 1
    )

    marker = "只有旧人物查阅才能取得的完整材料"

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "character_seed",
        payload: %{"name" => "沈砚", "summary" => marker}
      })

    Stub.set_handler(fn ir ->
      if "compact-old-read" in NovelCommon.RequestIR.call_ids(ir.messages) do
        {:ok, %{content: "人物档案已查阅。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "compact-old-read",
               name: "read_archive",
               arguments: %{"facet" => "characters"}
             }
           ]
         }}
      end
    end)

    assert {:ok, first} = run_turn(%{work_id: work.id, text: "查一下人物档案"})
    scope = {work.id, first.session_id}
    await_idle(scope)

    Stub.set_handler(fn _ir -> {:ok, %{content: "继续讨论。", tool_calls: []}} end)
    assert {:ok, _} = run_turn(%{work_id: work.id, session_id: first.session_id, text: "继续讨论"})
    await_idle(scope)

    messages = SessionHistory.load_messages(work.id, first.session_id)
    assert Enum.any?(messages, &(&1.role == "tool" and Jason.encode!(&1) =~ marker))
    {scope, messages, marker}
  end

  defp count_provider(count) do
    Application.put_env(:novel_agent, :provider, default: :splash)

    Application.put_env(:novel_agent, NovelAgent.Provider.Splash,
      endpoint: "http://localhost:9999/v1",
      model: "count-model",
      get_fn: fn "http://localhost:9999/v1/models", _ ->
        {:ok, 200, %{"data" => [%{"id" => "count-model", "context_length" => 32_000}]}}
      end,
      http_fn: fn "http://localhost:9999/v1/chat/completions/count_tokens", body, _ ->
        count.(body)
      end,
      eventsource_fn: fn _, _, _, _ -> flunk("manual compaction must not generate") end
    )
  end

  defp compact_and_wait({work_id, sid}) do
    assert {:ok, %{operation_id: id, pid: pid}} = AuthoringAgent.start_compaction(work_id, sid)
    await_compaction(id, pid)
  end

  defp await_compaction(id, pid) do
    monitor = Process.monitor(pid)

    assert_receive {:agent_run_state,
                    %{"run_id" => ^id, "runtime_live" => false, "operation_result" => result}},
                   5000

    assert_receive {:DOWN, ^monitor, :process, ^pid, _}, 2000
    result
  end

  defp await_idle(scope) do
    case AuthoringAgent.runtime_owner(scope) do
      nil ->
        :ok

      {pid, _} ->
        ref = Process.monitor(pid)
        assert_receive {:DOWN, ^ref, :process, ^pid, _}, 2000
    end
  end

  test "actual owner revokes a previously read profile after author adoption and accepts a fresh read",
       %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "work_profile",
               payload: %{"premise" => "青松渡旧地图记载三条驿道。"}
             })

    Stub.set_handler(fn request ->
      if "qualification-old" in RequestIR.call_ids(request.messages) do
        assert [%{status: "ok"} = old] =
                 Observation.usable_observations(request)

        assert is_binary(Observation.source_version(old))
        assert old.content["summary"] =~ "三条驿道"
        {:ok, %{content: "已查阅旧概况。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "qualification-old", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, first} = run_turn(%{work_id: work.id, text: "查阅当前概况。"})
    assert first.turn_result["status"] == "completed"
    await_idle({work.id, first.session_id})

    before = SessionHistory.load_messages(work.id, first.session_id)

    [old_record] =
      for %{role: "tool", blocks: blocks} <- before,
          %{call_id: "qualification-old"} = block <- blocks,
          do: block

    old_version = Observation.source_version(old_record)
    assert old_record.status == "ok"
    assert is_binary(old_version)

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "work_profile",
               payload: %{"premise" => "青松渡现行地图记载两条驿道。"}
             })

    Stub.set_handler(fn request ->
      observations = Observation.visible_observations(request)
      old = Enum.find(observations, &(&1.call_id == "qualification-old"))
      assert old.status == "stale"
      assert old.content["material_kind"] == "historical_reference"
      refute old.content["summary"] =~ "三条驿道"
      assert Observation.source_version(old) == old_version

      if "qualification-new" in RequestIR.call_ids(request.messages) do
        assert [%{call_id: "qualification-new", status: "ok"} = fresh] =
                 Observation.usable_observations(request)

        assert fresh.content["summary"] =~ "两条驿道"
        refute Observation.source_version(fresh) == old_version
        {:ok, %{content: "已核对现行概况。", tool_calls: []}}
      else
        assert Observation.usable_observations(request) == []

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "qualification-new", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, second} =
             run_turn(%{work_id: work.id, session_id: first.session_id, text: "核对现行概况。"})

    assert second.turn_result["status"] == "completed"
    await_idle({work.id, first.session_id})
    after_turn = SessionHistory.load_messages(work.id, first.session_id)

    assert Enum.take(after_turn, length(before)) == before

    assert [qualifier] =
             Enum.filter(after_turn, fn message ->
               message.role == "scope_update" and
                 get_in(message, [:versions, "change_reason"]) ==
                   "observation_qualification_changed"
             end)

    assert qualifier.canonical_ref.run_id == second.run_id

    assert hd(qualifier.blocks).content["coverage"] ==
             %{"observation:qualification-old" => %{"status" => "stale"}}
  end

  test "local proposal uses source coordinates actually delivered to the model", %{work: work} do
    original = "开篇。\n重复。\n末尾。"

    assert {:ok, %{chapter_id: chapter_id}} =
             adopt_fixture(work.id, %{
               artifact_type: "prose_fragment",
               payload: %{"mode" => "create", "chapter_seq" => 1, "body" => original}
             })

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "local-revision-propose" in ids ->
          {:ok, %{content: "局部候选已准备，等待采纳。", tool_calls: []}}

        "local-revision-read" in ids ->
          observation =
            Enum.find(
              NovelCommon.RequestIR.Observation.current_turn_observations(ir),
              &(&1.content["tool"] == "read_chapter")
            )

          assert observation.content["chapter_id"] == chapter_id
          assert Enum.map_join(observation.content["segments"], & &1["text"]) == original

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "local-revision-propose",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "replace_segments",
                   "chapter_id" => chapter_id,
                   "base_hash" => observation.content["base_hash"],
                   "items" => [%{"target_segment_refs" => ["s2"], "body" => "新句。\n"}]
                 }
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "local-revision-read",
                 name: "read_chapter",
                 arguments: %{"chapter_id" => chapter_id}
               }
             ]
           }}
      end
    end)

    assert {:ok, res} =
             run_turn(%{work_id: work.id, text: "只修订第二行，不保存。"})

    assert [%{"payload" => %{"mode" => "replace_segments", "items" => [item]}}] =
             res.turn_result["adoption_state"]["pending"]

    assert item["before"] == "重复。\n"
    assert item["body"] == "新句。\n"

    assert {:ok, %{content: ^original}} =
             ReadingProjectionService.chapter_content(chapter_id, work.id)
  end

  test "public narration and final reply own distinct actual provider calls, even with identical text",
       %{work: work} do
    text = "同一段公开叙事。\n\n    保留缩进。"

    Stub.set_handler(fn ir ->
      if "read-before-reply" in NovelCommon.RequestIR.call_ids(ir.messages) do
        {:ok, %{content: text, tool_calls: []}}
      else
        {:ok,
         %{
           content: text,
           tool_calls: [
             %{id: "read-before-reply", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先读后答"})
    turn_id = started.turn_id

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "assistant_message" => %{"text" => ^text, "provider_call_ref" => first},
                      "adoption_state" => %{"pending" => []},
                      "available_actions" => []
                    }},
                   5_000

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "completed",
                      "assistant_message" => %{"text" => ^text, "provider_call_ref" => second}
                    }},
                   5_000

    assert is_binary(first) and first != ""
    assert is_binary(second) and second != first
    assert receive_narration(first) == text
    assert receive_narration(second) == text

    assert {:ok, %{transcript: transcript}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    assert [a, b] = Enum.filter(transcript, &(&1.role == "assistant"))
    assert a.id != b.id
    assert a.text == b.text and a.text == text
    assert get_in(a.turn_result, ["assistant_message", "provider_call_ref"]) == first
    assert get_in(b.turn_result, ["assistant_message", "provider_call_ref"]) == second

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "assistant")
           ) == 2
  end

  test "public narrative and a structured author question commit as different records in one exchange",
       %{work: work} do
    text = "我先确认方向。"
    question = "选择什么基调？"

    Stub.set_handler(fn _ir ->
      {:ok,
       %{
         content: text,
         tool_calls: [
           %{
             id: "ask-after-narration",
             name: "ask_author",
             arguments: %{
               "question" => question,
               "options" => [%{"label" => "克制", "value" => "克制"}]
             }
           }
         ]
       }}
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "讨论基调"})

    assert_receive {:turn_result,
                    %{
                      "status" => "running",
                      "assistant_message" => %{"text" => ^text, "provider_call_ref" => ref}
                    }},
                   5_000

    assert_receive {:turn_result,
                    %{
                      "status" => "awaiting_author",
                      "assistant_message" => %{"text" => ^question} = message,
                      "author_question" => %{"provider_call_ref" => ^ref}
                    }},
                   5_000

    refute Map.has_key?(message, "provider_call_ref")
    assert receive_narration(ref) == text

    assert {:ok, %{transcript: transcript, open_author_question_turn_results: [open]}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    assert [a, b] = Enum.filter(transcript, &(&1.role == "assistant"))
    assert a.id != b.id
    assert [a.text, b.text] == [text, question]
    assert open["author_question"]["question"] == question
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "awaiting_author"
  end

  defp receive_narration(ref, chunks \\ []) do
    receive do
      {:agent_event,
       %{event_type: "provider_progress", payload: %{provider_call_ref: ^ref, delta: delta}}} ->
        receive_narration(ref, [delta | chunks])

      {:agent_event, %{event_type: "turn_result_ready", payload: %{provider_call_ref: ^ref}}} ->
        chunks |> Enum.reverse() |> Enum.join()
    after
      2_000 -> flunk("missing committed narrative for actual provider call #{ref}")
    end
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

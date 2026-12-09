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
    prev_sync = Application.get_env(:novel_application, :sync_chapter_summary_maintenance)
    Application.put_env(:novel_agent, :provider, default: :stub)
    Application.put_env(:novel_application, :sync_chapter_summary_maintenance, true)
    Stub.clear_handler()

    on_exit(fn ->
      Stub.clear_handler()
      if prev_provider, do: Application.put_env(:novel_agent, :provider, prev_provider)
      Application.put_env(:novel_application, :sync_chapter_summary_maintenance, prev_sync)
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

  test "ping echoes payload", %{socket: socket} do
    assert_push("agent_runtime", %{kind: "snapshot", state: nil, events: []})
    ref = push(socket, "ping", %{"hello" => "world"})
    assert_reply(ref, :ok, %{event: "pong", echo: %{"hello" => "world"}})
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

  test "full dialogue -> tentative prose -> accept -> toc/chapter/export flow", %{
    socket: socket,
    work: work,
    session_id: session_id
  } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)
    author = self()

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-ch-1",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "create",
                   "chapter_seq" => 1,
                   "chapter_title" => "风起北境",
                   "body" => "雪幕压低，哨塔上的铜铃发出一声闷响。"
                 }
               }
             ]
           }}

        2 ->
          send(author, {:next_model_request, self()})

          receive do
            :proceed -> :ok
          after
            5_000 -> flunk("author did not release the next request")
          end

          {:ok, %{content: "第一章正文候选已生成，请审阅。", tool_calls: []}}

        _ ->
          {:ok, %{content: "北境雪夜哨塔铜铃示警。", tool_calls: []}}
      end
    end)

    ref = push(socket, "user_message", %{"text" => "写第一章开篇", "turn_id" => "turn-ws-1"})
    assert_reply(ref, :ok, %{received: true, turn_id: "turn-ws-1"})

    assert_push("session_facts_changed", %{kind: "author_input", session_id: ^session_id})
    assert_push("session_facts_changed", %{kind: "result", session_id: ^session_id}, 2_000)
    assert_receive {:next_model_request, worker}, 2_000

    assert {:ok, snapshot} = WorkSessionService.show(work.id, session_id)

    assert [
             %{text: "写第一章开篇"},
             %{
               text: "",
               turn_result: %{"status" => "running", "adoption_state" => %{"pending" => [art]}}
             }
           ] = snapshot.transcript

    assert [%{"artifact_id" => art_id}] = snapshot.inbox_pending_adoptions
    assert art["artifact_id"] == art_id

    # 未采纳前目录为空
    toc_ref = push(socket, "get_toc", %{"work_id" => work.id})
    assert_reply(toc_ref, :ok, %{volumes: []})

    # 采纳候选
    act_ref =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "accept",
          "action_id" => "accept:#{art_id}",
          "source_turn_ref" => "turn-ws-1",
          "target_ref" => art_id
        }
      })

    assert_reply(act_ref, :ok, %{
      received: true,
      action_status: "adopted",
      effect: %{chapter_id: ch_id}
    })

    assert_broadcast("session_facts_changed", %{kind: "adoption"})
    assert {:ok, adopted} = WorkSessionService.show(work.id, session_id)
    assert adopted.inbox_pending_adoptions == []
    assert [%{"artifact_id" => ^art_id}] = adopted.inbox_resolved_adoptions

    send(worker, :proceed)
    assert_push("session_facts_changed", %{kind: "result", session_id: ^session_id}, 2_000)
    assert {:ok, finished} = WorkSessionService.show(work.id, session_id)
    assert finished.inbox_pending_adoptions == []

    assert [%{"artifact_id" => ^art_id, "adoption_status" => "ACCEPTED"}] =
             finished.inbox_resolved_adoptions

    assert %{turn_result: %{"status" => "completed", "adoption_state" => %{"pending" => []}}} =
             List.last(finished.transcript)

    # 重复采纳幂等
    dup_ref =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "accept",
          "action_id" => "accept:#{art_id}",
          "source_turn_ref" => "turn-ws-1",
          "target_ref" => art_id
        }
      })

    assert_reply(dup_ref, :ok, %{action_status: "already_resolved", duplicate: true})

    # 采纳后阅读投影 & 导出可用
    ch_ref = push(socket, "get_chapter_content", %{"work_id" => work.id, "chapter_id" => ch_id})
    assert_reply(ch_ref, :ok, %{content: "雪幕压低，哨塔上的铜铃发出一声闷响。"})

    stats_ref = push(socket, "get_work_stats", %{"work_id" => work.id})
    assert_reply(stats_ref, :ok, %{chapters: 1, drafts_accepted: 1})

    export_dir = Path.join(System.tmp_dir!(), "ws_export_#{System.unique_integer([:positive])}")
    exp_ref = push(socket, "export_work", %{"work_id" => work.id, "export_dir" => export_dir})
    assert_reply(exp_ref, :ok, %{chapter_count: 1, path: export_path})
    assert File.exists?(export_path)
    File.rm_rf!(export_dir)
    Agent.stop(step_counter)
  end
end

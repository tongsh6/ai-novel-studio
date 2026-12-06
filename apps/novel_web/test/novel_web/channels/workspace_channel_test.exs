defmodule NovelWeb.WorkspaceChannelTest do
  use ExUnit.Case, async: false
  import Phoenix.ChannelTest

  @endpoint NovelWeb.Endpoint

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub
  alias NovelApplication.WorkService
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

    {:ok, _, socket} =
      subscribe_and_join(
        socket(NovelWeb.UserSocket, "user", %{}),
        NovelWeb.WorkspaceChannel,
        "workspace:#{work.id}",
        %{}
      )

    %{socket: socket, work: work}
  end

  test "ping echoes payload", %{socket: socket} do
    ref = push(socket, "ping", %{"hello" => "world"})
    assert_reply(ref, :ok, %{event: "pong", echo: %{"hello" => "world"}})
  end

  test "full dialogue -> tentative prose -> accept -> toc/chapter/export flow", %{
    socket: socket,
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
                 id: "call-ch-1",
                 name: "propose_prose",
                 arguments: %{
                   "chapter_seq" => 1,
                   "chapter_title" => "风起北境",
                   "body" => "雪幕压低，哨塔上的铜铃发出一声闷响。"
                 }
               }
             ]
           }}

        2 ->
          {:ok, %{content: "第一章正文候选已生成，请审阅。", tool_calls: []}}

        _ ->
          {:ok, %{content: "北境雪夜哨塔铜铃示警。", tool_calls: []}}
      end
    end)

    ref = push(socket, "user_message", %{"text" => "写第一章开篇", "turn_id" => "turn-ws-1"})
    assert_reply(ref, :ok, %{received: true, turn_id: "turn-ws-1"})

    assert_push(
      "turn_result",
      %{"turn_id" => "turn-ws-1", "adoption_state" => %{"pending" => [art]}},
      2_000
    )

    art_id = art["artifact_id"]

    # 未采纳前目录为空
    toc_ref = push(socket, "get_toc", %{"work_id" => work.id})
    assert_reply(toc_ref, :ok, %{volumes: []})

    # 采纳候选
    act_ref =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "accept",
          "source_turn_ref" => "turn-ws-1",
          "target_ref" => art_id
        }
      })

    assert_reply(act_ref, :ok, %{
      received: true,
      action_status: "adopted",
      effect: %{chapter_id: ch_id}
    })

    assert_broadcast("action_result", %{action_status: "adopted"})

    # 重复采纳幂等
    dup_ref =
      push(socket, "author_action", %{
        "action" => %{
          "action_type" => "accept",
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

defmodule NovelWeb.WorkspaceChannelPlanNextVolumeTest do
  @moduledoc """
  U3-B4：下一卷范围随 TOC 只读提供；作者原话与范围通过普通 user_message 提交。
  """
  use NovelPersistence.DataCase, async: false

  import Phoenix.ChannelTest

  alias NovelApplication.WorkService
  alias NovelApplication.WorkSessionService
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Chapter, Volume}
  alias NovelWeb.{UserSocket, WorkspaceChannel}

  @endpoint NovelWeb.Endpoint
  @run_stopped_events ["run_completed", "awaiting_author", "run_failed", "run_cancelled"]
  @agent_run_timeout 45_000

  setup do
    previous = Application.get_env(:novel_web, :persistence, [])

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(previous, :inject_real_persistence, true)
    )

    on_exit(fn -> Application.put_env(:novel_web, :persistence, previous) end)
    :ok
  end

  @scope %{
    next_seq: 3,
    current_volume_seq: 2,
    current_volume_title: "第二卷·裂变",
    next_chapter_seq: 5,
    existing_volume_count: 2,
    existing_chapter_count: 4
  }

  test "目录只提供范围，作者发送原话与范围才启动主 Agent；重传不可改变授权" do
    {work_id, session_id, socket} = join_work_with_volumes()
    ref = push(socket, "get_toc", %{"work_id" => work_id})
    assert_reply(ref, :ok, %{work_id: ^work_id, next_volume_scope: @scope})
    refute_push("agent_run_state", _, 50)
    assert [] == NovelPersistence.MemoryLog.transcript(session_id)

    text = "  请规划第三卷，保留悬念。\n不要重写前两卷。  "

    submission = %{
      "work_id" => work_id,
      "session_id" => session_id,
      "turn_id" => "author-volume-target",
      "text" => text,
      "volume_scope" => Jason.decode!(Jason.encode!(@scope))
    }

    ref = push(socket, "user_message", submission)
    assert_reply(ref, :ok, %{turn_id: "author-volume-target", run_id: run_id}, @agent_run_timeout)
    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_push("agent_event", %{run_id: ^run_id, event_type: "run_started"}, @agent_run_timeout)

    assert %{content: content} =
             Enum.find(NovelPersistence.MemoryLog.transcript(session_id), &(&1.role == "user"))

    assert content["text"] == text
    assert content["volume_scope"] == submission["volume_scope"]

    ref = push(socket, "user_message", submission)

    assert_reply(
      ref,
      :ok,
      %{run_id: ^run_id, turn_id: "author-volume-target"},
      @agent_run_timeout
    )

    for changed <- [
          Map.delete(submission, "volume_scope"),
          put_in(submission["volume_scope"]["next_seq"], 4)
        ] do
      ref = push(socket, "user_message", changed)
      assert_reply(ref, :error, %{reason: "input_identity_conflict"})
    end

    await_run_stopped(run_id, System.monotonic_time(:millisecond) + @agent_run_timeout)
  end

  test "无已采纳卷时目录没有下一卷范围，伪造范围拒收且不启动 run" do
    {:ok, work} = WorkService.create(%{title: "尚无卷的作品"})
    {:ok, %{active_session: %{id: session_id}}} = WorkSessionService.resume(work.id)

    {:ok, _, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session_id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)
    ref = push(socket, "get_toc", %{"work_id" => work.id})
    assert_reply(ref, :ok, %{next_volume_scope: nil})

    ref =
      push(socket, "user_message", %{
        "work_id" => work.id,
        "session_id" => session_id,
        "text" => "规划下一卷",
        "volume_scope" => @scope
      })

    assert_reply(ref, :error, %{reason: "planning_volume_scope_stale"})
    refute_push("agent_run_state", _, 50)
    assert [] == NovelPersistence.MemoryLog.transcript(session_id)
  end

  test "范围过期、错误作品/会话和无真实作品的提交不得授权" do
    {work_id, session_id, socket} = join_work_with_volumes()
    {:ok, foreign} = WorkService.create(%{title: "另一作品"})
    {:ok, %{active_session: %{id: foreign_session}}} = WorkSessionService.resume(foreign.id)

    base = %{
      "work_id" => work_id,
      "session_id" => session_id,
      "text" => "规划下一卷",
      "volume_scope" => @scope
    }

    for wrong <- [
          Map.put(base, "work_id", foreign.id),
          Map.put(base, "session_id", foreign_session)
        ] do
      ref = push(socket, "user_message", wrong)
      assert_reply(ref, :error, %{reason: "message_scope_mismatch"})
    end

    ref = push(socket, "user_message", put_in(base["volume_scope"][:next_chapter_seq], 6))
    assert_reply(ref, :error, %{reason: "planning_volume_scope_stale"})
    refute_push("agent_run_state", _, 50)
    assert [] == NovelPersistence.MemoryLog.transcript(session_id)

    {:ok, _, lobby} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

    ref = push(lobby, "user_message", %{"text" => "规划下一卷", "volume_scope" => @scope})
    assert_reply(ref, :error, %{reason: "message_scope_mismatch"})
  end

  defp join_work_with_volumes do
    {:ok, work} = WorkService.create(%{title: "开新卷动作作品"})
    {:ok, %{active_session: %{id: session_id}}} = WorkSessionService.resume(work.id)

    volume_one = insert_volume(work.id, "第一卷·觉醒", 1)
    volume_two = insert_volume(work.id, "第二卷·裂变", 2)

    insert_chapter(work.id, volume_one.id, "第01章：起", 1)
    insert_chapter(work.id, volume_one.id, "第02章：承", 2)
    insert_chapter(work.id, volume_two.id, "第03章：转", 3)
    insert_chapter(work.id, volume_two.id, "第04章：合", 4)

    {:ok, _, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session_id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)
    {work.id, session_id, socket}
  end

  defp insert_volume(work_id, title, seq) do
    %Volume{}
    |> Volume.changeset(%{work_id: work_id, title: title, seq: seq})
    |> Repo.insert!()
  end

  defp insert_chapter(work_id, volume_id, title, seq) do
    %Chapter{}
    |> Chapter.changeset(%{work_id: work_id, volume_id: volume_id, title: title, seq: seq})
    |> Repo.insert!()
  end

  defp await_run_stopped(run_id, deadline) do
    remaining = max(deadline - System.monotonic_time(:millisecond), 0)

    receive do
      %Phoenix.Socket.Broadcast{
        event: "agent_event",
        payload: %{run_id: ^run_id, event_type: event_type}
      }
      when event_type in @run_stopped_events ->
        :ok
    after
      remaining -> :timeout
    end
  end
end

defmodule NovelWeb.WorkspaceChannelAdoptionCommitTest do
  use NovelPersistence.DataCase, async: false

  import Ecto.Query
  import Phoenix.ChannelTest

  alias NovelApplication.WorkSessionService
  alias NovelPersistence.{MemoryLog, ReadingProjectionRepo, TraceRepository, WorkSessionRepo}

  alias NovelPersistence.Schemas.{
    AuthorActionReceipt,
    Chapter,
    Draft,
    Mutation,
    Scene,
    Volume,
    Work
  }

  alias NovelWeb.{UserSocket, WorkspaceChannel}

  @endpoint NovelWeb.Endpoint
  @base "初始正文。"
  @addition "  唯一一次追加。\n"

  setup do
    previous = Application.fetch_env(:novel_web, :persistence)

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(
        Application.get_env(:novel_web, :persistence, []),
        :inject_real_persistence,
        true
      )
    )

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:novel_web, :persistence, value)
        :error -> Application.delete_env(:novel_web, :persistence)
      end
    end)

    :ok
  end

  for {table, predicate} <- [
        {"author_action_receipts", "NEW.action_type = 'accept'"},
        {"interactions", "NEW.turn_id LIKE 'turn_adopt_%'"},
        {"decision_traces", "NEW.turn_id LIKE 'turn_adopt_%'"}
      ] do
    @tag :k10_ca07
    test "rejecting #{table} rolls back the entire append and permits one real retry" do
      c = seed()
      before = snapshot(c)
      table = unquote(table)
      predicate = unquote(predicate)

      Repo.query!(
        "CREATE TEMP TRIGGER reject_k10 BEFORE INSERT ON #{table} WHEN #{predicate} BEGIN SELECT RAISE(ABORT, 'injected K10 rejection'); END"
      )

      response =
        try do
          submit(c.socket, c.action)
        rescue
          error -> {:raised, error.__struct__}
        after
          Repo.query!("DROP TRIGGER reject_k10")
        end

      assert snapshot(c) == before
      assert {:reply, {:error, _}, _} = response
      refute_broadcast("action_result", %{}, 50)
      refute_broadcast("turn_result", %{}, 50)

      # A fresh connection has no local action ledger to hide a second write.
      socket = join_scope(c.work, c.session)

      assert {:reply, {:ok, %{action_status: "accepted", receipt_id: receipt_id, turn_id: child}},
              _} =
               submit(socket, c.action)

      assert_committed(c, receipt_id, child)
    end
  end

  @tag :k10_ca07
  test "the committed result is replayed exactly; a different target with the same key is not a duplicate" do
    c = seed()

    assert {:reply,
            {:ok,
             %{
               action_status: "accepted",
               receipt_id: receipt_id,
               turn_id: child,
               turn_results: [ack_result]
             }}, _} = submit(c.socket, c.action)

    assert_committed(c, receipt_id, child)
    row = WorkSessionRepo.assistant_entry(c.work.id, c.session.id, child)
    assert ack_result.interaction_id == row.id
    assert_broadcast("turn_result", %{turn_id: ^child, interaction_id: identity})
    assert identity == row.id
    committed = snapshot(c)
    socket = join_scope(c.work, c.session)

    assert {:reply,
            {:ok,
             %{duplicate: true, receipt_id: ^receipt_id, turn_id: ^child, turn_results: [result]}},
            _} =
             submit(socket, c.action)

    assert result["turn_id"] == child
    assert snapshot(c) == committed
    assert result["interaction_id"] == row.id
    refute_broadcast("turn_result", %{}, 50)
    changed = put_in(c.action, ["action", "target_ref"], "as-unrelated")

    assert {:reply, {:error, %{reason: :idempotency_payload_conflict}}, _} =
             submit(socket, changed)

    assert snapshot(c) == committed
  end

  @tag :k10_ca07
  test "edit and discard commit the actual outcome, and their exact replays do not write again" do
    for type <- ["edit_then_accept", "discard"] do
      c = seed(type)
      edited = "  作者修改后的追加。\n"

      action =
        if type == "edit_then_accept",
          do: put_in(c.action, ["action", "payload"], %{"edited_content" => edited}),
          else: c.action

      status = if type == "discard", do: "discarded", else: "accepted"

      assert {:reply, {:ok, %{action_status: ^status, receipt_id: receipt_id, turn_id: child}}, _} =
               submit(c.socket, action)

      assert_broadcast("turn_result", %{turn_id: ^child})
      assert %{pending: false, receipts: 1, results: 2, traces: 1} = committed = snapshot(c)

      if type == "discard" do
        assert committed.mutations == 0
        assert committed.reading == @base
      else
        assert committed.mutations == 1
        assert committed.reading == @base <> "\n\n" <> edited
      end

      assert {:reply, {:ok, %{duplicate: true, receipt_id: ^receipt_id, turn_id: ^child}}, _} =
               submit(join_scope(c.work, c.session), action)

      assert snapshot(c) == committed
      refute_broadcast("turn_result", %{}, 50)
    end
  end

  @tag :k10_ca07
  test "B46 active session resolves a real work-wide pending candidate; old session cannot write it" do
    c = seed()
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: c.work.id, title: "新会话"})
    assert {:reply, {:error, _}, _} = submit(c.socket, c.action)

    assert {:reply, {:ok, %{action_status: "accepted", receipt_id: receipt_id, turn_id: child}},
            _} =
             submit(join_scope(c.work, session), c.action)

    receipt = Repo.get!(AuthorActionReceipt, receipt_id)
    assert receipt.session_id == session.id
    assert receipt.source_turn_ref == c.action["action"]["source_turn_ref"]
    assert [trace] = TraceRepository.list_by_turn(child)
    assert trace.session_id == session.id
    refute WorkSessionService.pending_artifact_available?(c.work.id, session.id, c.artifact_id)

    assert ReadingProjectionRepo.accepted_chapter_prose(c.work.id, c.chapter_ref) ==
             @base <> "\n\n" <> @addition

    assert length(MemoryLog.transcript(c.session.id)) == 1
  end

  @tag :k10_ca07
  test "a receipt missing its actual trace cannot replay success or execute a second effect" do
    c = seed()

    assert {:reply, {:ok, %{action_status: "accepted", receipt_id: receipt_id, turn_id: child}},
            _} =
             submit(c.socket, c.action)

    assert_broadcast("turn_result", %{turn_id: ^child})
    receipt = Repo.get!(AuthorActionReceipt, receipt_id)
    [trace] = TraceRepository.list_by_turn(child)
    assert receipt.result["trace_ref"] == trace.trace_id
    Repo.delete!(trace)
    committed = snapshot(c)
    assert {:reply, {:error, _}, _} = submit(join_scope(c.work, c.session), c.action)
    refute_broadcast("turn_result", %{}, 50)
    assert snapshot(c) == committed
  end

  defp seed(type \\ "accept") do
    work = Repo.insert!(%Work{title: "K10 append"})
    volume = Repo.insert!(%Volume{work_id: work.id, title: "卷", seq: 1})
    chapter = Repo.insert!(%Chapter{work_id: work.id, volume_id: volume.id, title: "章", seq: 1})
    scene = Repo.insert!(%Scene{work_id: work.id, chapter_id: chapter.id, title: "场景1", seq: 1})

    Repo.insert!(%Draft{
      work_id: work.id,
      scene_id: scene.id,
      content: @base,
      status: "ACCEPTED",
      revision: 1
    })

    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "K10"})
    ref = "chapter:#{chapter.id}"
    aid = "as-k10-append"
    turn = "turn-k10-source"

    artifact = %{
      artifact_id: aid,
      artifact_type: :prose_fragment,
      adoption_status: "TENTATIVE",
      requires_adoption: true,
      source_tool_result_ref: "tr-k10",
      work_id: work.id,
      target_chapter: chapter.title,
      target_chapter_ref: ref,
      authoring_intent: "continuation",
      payload: %{items: [%{item_id: "i1", title: chapter.title, body: @addition}]}
    }

    action = %{
      action_id: type <> ":" <> aid,
      action_type: type,
      target_ref: aid,
      source_turn_ref: turn,
      idempotency_key: "idem-k10",
      enabled: true
    }

    source = %{
      turn_id: turn,
      work_id: work.id,
      session_id: session.id,
      assistant_message: %{text: "待采纳候选"},
      adoption_state: %{pending: [artifact], resolved: []},
      available_actions: [action]
    }

    {:ok, _} =
      MemoryLog.record(%{
        workspace_id: work.id,
        session_id: session.id,
        turn_id: turn,
        role: "assistant",
        content: %{text: "待采纳候选", turn_result: source},
        source_ref: turn,
        scope_ref: work.id
      })

    %{
      work: work,
      session: session,
      chapter_ref: ref,
      artifact_id: aid,
      socket: join_scope(work, session),
      action: %{"action" => Jason.decode!(Jason.encode!(action))}
    }
  end

  defp join_scope(work, session) do
    {:ok, _, socket} =
      UserSocket
      |> socket("author", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)
    socket
  end

  defp submit(socket, action), do: WorkspaceChannel.handle_in("author_action", action, socket)

  defp snapshot(c) do
    work_id = c.work.id

    %{
      mutations:
        Repo.aggregate(
          from(m in Mutation, where: m.target_scope == ^("work:" <> work_id)),
          :count
        ),
      drafts: Repo.aggregate(from(d in Draft, where: d.work_id == ^work_id), :count),
      receipts:
        Repo.aggregate(from(r in AuthorActionReceipt, where: r.work_id == ^work_id), :count),
      results: length(MemoryLog.transcript(c.session.id)),
      traces: length(TraceRepository.list_by_workspace(work_id)),
      reading: ReadingProjectionRepo.accepted_chapter_prose(work_id, c.chapter_ref),
      pending:
        WorkSessionService.pending_artifact_available?(work_id, c.session.id, c.artifact_id)
    }
  end

  defp assert_committed(c, receipt_id, child) do
    assert %{
             mutations: 1,
             drafts: 2,
             receipts: 1,
             traces: 1,
             results: 2,
             pending: false,
             reading: reading
           } = snapshot(c)

    assert reading == @base <> "\n\n" <> @addition
    receipt = Repo.get!(AuthorActionReceipt, receipt_id)
    assert receipt.result["turn_id"] == child
    assert receipt.result["admission_version"] == 2
    result = WorkSessionService.turn_result(c.work.id, child)
    assert result["turn_id"] == child
    assert [resolved] = result["adoption_state"]["resolved"]
    assert resolved["artifact_id"] == c.artifact_id
    assert [trace] = TraceRepository.list_by_turn(child)
    assert result["trace_summary"]["trace_ref"] == trace.trace_id
    assert trace.turn_result_ref == child
    assert receipt.result["persistence"]["mutation_id"] == resolved["mutation_ref"]
  end
end

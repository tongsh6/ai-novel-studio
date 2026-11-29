defmodule NovelWeb.WorkspaceChannelDirectionCommitTest do
  use NovelPersistence.DataCase, async: false

  import Ecto.Query
  import Phoenix.ChannelTest

  alias NovelApplication.{MemoryManagementService, WorkSessionService}
  alias NovelPersistence.{MemoryLog, TraceRepository, WorkSessionRepo}

  alias NovelPersistence.Schemas.{
    AuthorActionReceipt,
    MemoryItem,
    Mutation,
    ProviderRunRecord,
    Work
  }

  alias NovelWeb.{UserSocket, WorkspaceChannel}

  @endpoint NovelWeb.Endpoint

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
        {"author_action_receipts", "NEW.action_type = 'choose_candidate'"},
        {"interactions", "NEW.turn_id != 'turn-k10-direction'"},
        {"decision_traces", "1 = 1"}
      ] do
    @tag :k10_direction
    test "direction #{table} failure leaves no half committed memory; retry binds the actual decision" do
      c = seed()
      before = snapshot(c)
      table = unquote(table)
      predicate = unquote(predicate)

      Repo.query!(
        "CREATE TEMP TRIGGER reject_direction BEFORE INSERT ON #{table} WHEN #{predicate} BEGIN SELECT RAISE(ABORT, 'direction delivery failure'); END"
      )

      response =
        try do
          submit(c.socket, c.action)
        rescue
          error -> {:raised, error.__struct__}
        after
          Repo.query!("DROP TRIGGER reject_direction")
        end

      assert snapshot(c) == before
      assert {:reply, {:error, _}, _} = response
      refute_broadcast("action_result", %{}, 50)
      refute_broadcast("turn_result", %{}, 50)

      assert {:reply, {:ok, %{action_status: "accepted", receipt_id: receipt, turn_id: child}}, _} =
               submit(join_scope(c.work, c.session), c.action)

      assert_committed(c, receipt, child)
    end
  end

  @tag :k10_direction
  test "CA09 same key and payload cannot authorize a different candidate" do
    c = seed()
    assert {:reply, {:ok, %{action_status: "accepted"}}, _} = submit(c.socket, c.action)
    assert_broadcast("turn_result", %{})
    before = snapshot(c)
    changed = put_in(c.action, ["action", "candidate_ref"], "wrong-direction")

    assert {:reply, {:error, %{reason: :idempotency_payload_conflict}}, _} =
             submit(join_scope(c.work, c.session), changed)

    assert snapshot(c) == before
  end

  @tag :k10_direction
  test "CA09 wrong candidate identity is rejected, and exact replay returns the original decision and result" do
    c = seed()

    assert {:reply,
            {:ok,
             %{
               action_status: "accepted",
               receipt_id: receipt,
               turn_id: child,
               turn_results: [ack_result]
             }}, _} =
             submit(c.socket, c.action)

    result = assert_committed(c, receipt, child)
    row = WorkSessionRepo.assistant_entry(c.work.id, c.session.id, child)
    assert ack_result.interaction_id == row.id
    assert result["interaction_id"] == row.id
    assert_broadcast("turn_result", %{turn_id: ^child, interaction_id: identity})
    assert identity == row.id
    committed = snapshot(c)
    socket = join_scope(c.work, c.session)

    assert {:reply,
            {:ok,
             %{duplicate: true, receipt_id: ^receipt, turn_id: ^child, turn_results: [^result]}},
            _} =
             submit(socket, c.action)

    for field <- ["candidate_ref", "candidate_set_ref", "target_ref", "behavior_ref"] do
      changed = put_in(c.action, ["action", field], "wrong-direction")

      assert {:reply, {:error, %{reason: :idempotency_payload_conflict}}, _} =
               submit(socket, changed)
    end

    assert snapshot(c) == committed
    refute_broadcast("turn_result", %{}, 50)
  end

  @tag :k10_direction
  test "a historical direction effect without a committed receipt is not re-adopted or assigned a new decision" do
    c = seed()
    # This is an actual old governed-memory mutation, not a fake receipt.
    assert {:ok, _} =
             NovelPersistence.AdoptionRepository.persist(%{
               actor_ref: "author",
               work_id: c.work.id,
               source_turn_ref: "turn-k10-direction",
               artifact_id: "dir-k10",
               artifact_type: :work_direction,
               content: "主动追查旧账。",
               summary: "追查旧账",
               extra_tags: ["candidate:dir-k10", "candidate_set:cs-k10", "decision:old-actual"]
             })

    before = snapshot(c)
    assert {:reply, {:error, _}, _} = submit(c.socket, c.action)
    assert snapshot(c) == before
    refute_broadcast("turn_result", %{}, 50)
  end

  @tag :k10_direction
  test "a high risk direction retains a no-write decision and exact receipt" do
    c = seed("high")

    assert {:reply,
            {:ok, %{action_status: "needs_confirmation", receipt_id: receipt_id, turn_id: child}},
            _} =
             submit(c.socket, c.action)

    assert_broadcast("turn_result", %{turn_id: ^child})

    assert %{memories: [], mutations: [], receipts: [receipt], traces: [trace], providers: 0} =
             committed = snapshot(c)

    assert receipt.id == receipt_id
    assert trace.turn_id == child

    assert {:reply,
            {:ok,
             %{duplicate: true, action_status: "needs_confirmation", receipt_id: ^receipt_id}}, _} =
             submit(join_scope(c.work, c.session), c.action)

    assert snapshot(c) == committed
    refute_broadcast("turn_result", %{}, 50)
  end

  @tag :k10_direction
  test "a later deprecated direction stays deprecated when the original choice is replayed" do
    c = seed()

    assert {:reply, {:ok, %{action_status: "accepted", receipt_id: receipt_id, turn_id: child}},
            _} =
             submit(c.socket, c.action)

    assert_committed(c, receipt_id, child)
    assert_broadcast("turn_result", %{turn_id: ^child})
    [memory] = snapshot(c).memories
    assert {:ok, _} = MemoryManagementService.unlock(c.work.id, memory.id)
    assert {:ok, _} = MemoryManagementService.deprecate(c.work.id, memory.id)
    committed = snapshot(c)
    assert [%{status: "DEPRECATED"}] = committed.memories

    assert {:reply, {:ok, %{duplicate: true, receipt_id: ^receipt_id, turn_id: ^child}}, _} =
             submit(join_scope(c.work, c.session), c.action)

    assert snapshot(c) == committed
    assert [] = NovelPersistence.MemoryRecallRepo.recall(c.work.id, "追查旧账", limit: 10)
    refute_broadcast("turn_result", %{}, 50)
  end

  @tag :k10_direction
  test "a direction receipt whose real memory decision tag no longer matches cannot replay success" do
    c = seed()

    assert {:reply, {:ok, %{action_status: "accepted", receipt_id: receipt_id, turn_id: child}},
            _} =
             submit(c.socket, c.action)

    assert_committed(c, receipt_id, child)
    assert_broadcast("turn_result", %{turn_id: ^child})
    [memory] = snapshot(c).memories
    tags = Enum.reject(memory.tags, &String.starts_with?(&1, "decision:")) ++ ["decision:other"]
    Repo.update!(Ecto.Changeset.change(memory, tags: tags))
    before = snapshot(c)
    assert {:reply, {:error, _}, _} = submit(join_scope(c.work, c.session), c.action)
    assert snapshot(c) == before
    refute_broadcast("turn_result", %{}, 50)
  end

  @tag :k10_direction
  test "an active new session cannot borrow an old conversation's offered direction action" do
    c = seed()
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: c.work.id, title: "新会话"})
    before = snapshot(c)
    assert {:reply, {:error, _}, _} = submit(c.socket, c.action)
    assert {:reply, {:error, _}, _} = submit(join_scope(c.work, session), c.action)
    assert snapshot(c) == before
  end

  test "persisted source identity comes from the row; equal payloads never select an ambiguous source" do
    c = seed()
    turn = "turn-k10-direction"
    row = WorkSessionRepo.assistant_entry(c.work.id, c.session.id, turn)
    refute Map.has_key?(row.content["turn_result"], "interaction_id")

    assert {:ok, projected} =
             NovelApplication.AuthorActionAdmission.source_turn_result(
               c.work.id,
               c.session.id,
               turn
             )

    assert projected["interaction_id"] == row.id
    assert WorkSessionService.turn_result(c.work.id, turn)["interaction_id"] == row.id

    assert {:ok, another} =
             MemoryLog.record(%{
               workspace_id: c.work.id,
               session_id: c.session.id,
               turn_id: turn,
               role: "assistant",
               source_ref: turn,
               scope_ref: c.work.id,
               content: row.content
             })

    assert another.id != row.id

    assert {:error, :source_turn_result_ambiguous} =
             NovelApplication.AuthorActionAdmission.source_turn_result(
               c.work.id,
               c.session.id,
               turn
             )

    before = snapshot(c)
    assert {:reply, {:error, _}, _} = submit(c.socket, c.action)
    assert snapshot(c) == before
    refute_broadcast("turn_result", %{}, 50)
  end

  defp seed(risk \\ "low") do
    work = Repo.insert!(%Work{title: "K10方向"})
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "方向选择"})

    action = %{
      "action_id" => "choose_candidate:dir-k10",
      "action_type" => "choose_candidate",
      "source_turn_ref" => "turn-k10-direction",
      "target_ref" => "dir-k10",
      "candidate_ref" => "dir-k10",
      "candidate_set_ref" => "cs-k10",
      "idempotency_key" => "idem-k10-direction"
    }

    source = %{
      turn_id: "turn-k10-direction",
      work_id: work.id,
      session_id: session.id,
      frame_ref: "frame-k10-direction",
      frame_summary: %{frame_type: "creative_exploration"},
      phase: "dialogue",
      status: "conversational",
      assistant_message: %{text: "候选方向"},
      candidate_directions: [
        %{
          direction_id: "dir-k10",
          kind: "creative_direction",
          title: "追查旧账",
          pitch: "主动追查旧账。",
          work_id: work.id,
          risk_hint: risk
        }
      ],
      available_actions: [Map.put(action, "enabled", true)]
    }

    {:ok, _} =
      MemoryLog.record(%{
        workspace_id: work.id,
        session_id: session.id,
        turn_id: source.turn_id,
        role: "assistant",
        content: %{text: "候选方向", turn_result: source},
        source_ref: source.turn_id,
        scope_ref: work.id
      })

    %{
      work: work,
      session: session,
      socket: join_scope(work, session),
      action: %{"action" => action}
    }
  end

  defp join_scope(work, session) do
    {:ok, _, socket} =
      UserSocket
      |> socket("author", %{})
      |> subscribe_and_join(
        WorkspaceChannel,
        "workspace:#{work.id}",
        %{"work_id" => work.id, "session_id" => session.id}
      )

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)
    socket
  end

  defp submit(socket, action), do: WorkspaceChannel.handle_in("author_action", action, socket)

  defp snapshot(c) do
    work = c.work.id

    %{
      memories:
        Repo.all(from(m in MemoryItem, where: m.work_id == ^work and m.type == "WORK_DIRECTION")),
      mutations: Repo.all(from(m in Mutation, where: m.target_scope == ^("work:" <> work))),
      receipts: Repo.all(from(r in AuthorActionReceipt, where: r.work_id == ^work)),
      results: MemoryLog.transcript(c.session.id),
      traces: TraceRepository.list_by_workspace(work),
      providers: Repo.aggregate(from(r in ProviderRunRecord, where: r.work_id == ^work), :count)
    }
  end

  defp assert_committed(c, receipt_id, child) do
    assert %{
             memories: [memory],
             mutations: [mutation],
             receipts: [receipt],
             traces: [trace],
             results: [_, _],
             providers: 0
           } = snapshot(c)

    assert receipt.id == receipt_id
    assert receipt.result["admission_version"] == 2
    assert receipt.result["turn_id"] == child
    assert receipt.result["candidate_ref"] == "dir-k10"
    result = WorkSessionService.turn_result(c.work.id, child)
    assert [%{"card_type" => "result_card", "title" => "已设为后续方向"} = card] = result["ui_cards"]
    refute Map.has_key?(card, "body")

    assert result["assistant_message"]["text"] ==
             "已将「追查旧账」写入创作方向记忆，后续创作可召回；不会写入章节正文。"

    decision = result["adoption_decision"]
    assert decision == receipt.result["adoption_decision"]
    assert "decision:#{decision["adoption_decision_id"]}" in memory.tags
    assert "candidate:dir-k10" in memory.tags
    assert memory.source_id == mutation.id
    assert mutation.target_object_ref == "dir-k10"
    assert memory.content == "主动追查旧账。"
    assert memory.status == "CONFIRMED"
    assert decision["adopted_state_ref"] == memory.id
    assert result["truthfulness"]["state_persisted"] == true
    assert result["truthfulness"]["mutation_ref"] == mutation.id
    assert receipt.result["persistence"]["memory_item_id"] == memory.id
    assert trace.turn_id == child
    assert trace.turn_result_ref == child
    assert trace.trace_id == result["trace_summary"]["trace_ref"]

    assert Enum.any?(
             trace.state_trace_refs,
             &(&1["mutation_ref"] == mutation.id and &1["adopted_state_ref"] == memory.id)
           )

    result
  end
end

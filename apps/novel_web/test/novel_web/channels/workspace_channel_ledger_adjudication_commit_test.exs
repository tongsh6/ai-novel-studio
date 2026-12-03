defmodule NovelWeb.WorkspaceChannelLedgerAdjudicationCommitTest do
  use NovelPersistence.DataCase, async: false

  import Phoenix.ChannelTest

  alias NovelPersistence.{LedgerRepository, ReconciliationReportRepo, WorkRepo, WorkSessionRepo}
  alias NovelPersistence.Schemas.AuthorActionReceipt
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

    {:ok, work} = WorkRepo.create(%{title: "PA04 审读面板"})
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "创作"})

    {:ok, entry} =
      LedgerRepository.upsert(%{
        work_id: work.id,
        ledger: "arc",
        subject_kind: "character",
        subject_ref: "character:lin",
        subject_label: "林烬",
        status: "STALLED",
        payload: %{"last_seen_seq" => 3},
        source_refs: ["chapter_summary:ch-3"],
        revision: 1
      })

    {:ok, report} =
      ReconciliationReportRepo.insert_superseding(%{
        work_id: work.id,
        findings: %{
          "items" => [
            %{
              "rule" => "arc_stalled",
              "ledger" => "arc",
              "entry_ref" => entry.id,
              "severity" => "warn",
              "signal" => "弧光停滞"
            }
          ]
        },
        finding_count: 1,
        scanned_at_seq: 10
      })

    action = %{
      "action" => %{
        "source_turn_ref" => "panel",
        "action_id" => "adjudicate-#{report.id}-0",
        "action_type" => "adjudicate_finding",
        "idempotency_key" => "adjudicate-#{report.id}-0-accept_drift",
        "payload" => %{
          "report_id" => report.id,
          "finding_index" => 0,
          "disposition" => "accept_drift"
        }
      }
    }

    %{
      work: work,
      session: session,
      report: report,
      action: action,
      socket: join_scope(work, session)
    }
  end

  for {operation, table, predicate} <- [
        {"UPDATE", "ledger_entries", "NEW.status = 'DRIFTED'"},
        {"UPDATE", "reconciliation_reports", "NEW.adoption_status = 'ACCEPTED'"},
        {"INSERT", "author_action_receipts", "NEW.action_type = 'adjudicate_finding'"}
      ] do
    test "PA04 #{table} rejection leaves no committed effect or success receipt", c do
      before = snapshot(c)
      operation = unquote(operation)
      table = unquote(table)
      predicate = unquote(predicate)

      Repo.query!(
        "CREATE TEMP TRIGGER pa04_reject BEFORE #{operation} ON #{table} WHEN #{predicate} BEGIN SELECT RAISE(ABORT, 'PA04 injected write failure'); END"
      )

      response =
        try do
          WorkspaceChannel.handle_in("author_action", c.action, c.socket)
        rescue
          error -> {:raised, error.__struct__}
        after
          Repo.query!("DROP TRIGGER pa04_reject")
        end

      assert snapshot(c) == before
      assert {:reply, {:error, _}, _} = response
      refute_broadcast("action_result", %{}, 50)

      assert {:reply, {:ok, %{action_status: "applied"}}, _} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 c.action,
                 join_scope(c.work, c.session)
               )

      assert_committed(c)
      assert_broadcast("action_result", %{status: "applied"})
    end
  end

  test "same panel action replay returns original receipt without changing ledger again", c do
    assert {:reply, {:ok, %{action_status: "applied", receipt_id: id}}, _} =
             WorkspaceChannel.handle_in("author_action", c.action, c.socket)

    assert_committed(c)
    before = snapshot(c)

    assert {:reply,
            {:ok,
             %{
               duplicate: true,
               action_status: "applied",
               receipt_id: ^id,
               report_status: "ACCEPTED"
             }}, _} =
             WorkspaceChannel.handle_in("author_action", c.action, join_scope(c.work, c.session))

    assert snapshot(c) == before
  end

  test "same semantic key cannot authorize a different finding decision or target", c do
    assert {:reply, {:ok, %{action_status: "applied"}}, _} =
             WorkspaceChannel.handle_in("author_action", c.action, c.socket)

    before = snapshot(c)

    for changed <- [
          put_in(c.action, ["action", "payload", "disposition"], "dismiss"),
          put_in(c.action, ["action", "target_ref"], "another-finding")
        ] do
      assert {:reply, {:error, %{reason: :idempotency_payload_conflict}}, _} =
               WorkspaceChannel.handle_in("author_action", changed, join_scope(c.work, c.session))
    end

    assert snapshot(c) == before
  end

  for disposition <- ["dismiss", "revise_design", "revise_prose"] do
    test "real panel #{disposition} commits only the report and preserves its follow-up receipt",
         c do
      disposition = unquote(disposition)

      action =
        c.action
        |> put_in(["action", "payload", "disposition"], disposition)
        |> put_in(["action", "idempotency_key"], "adjudicate-#{c.report.id}-0-#{disposition}")

      follow_up = if disposition == "dismiss", do: nil, else: disposition

      assert {:reply, {:ok, %{action_status: "applied", receipt_id: id, follow_up: ^follow_up}},
              _} =
               WorkspaceChannel.handle_in("author_action", action, c.socket)

      assert %{
               ledger: [%{status: "STALLED", revision: 1}],
               report: %{adoption_status: "ACCEPTED", findings: [finding]},
               receipts: [receipt]
             } =
               snapshot(c)

      assert finding["disposition"] == disposition
      assert receipt.result["ledger_effect"] == nil

      assert {:reply, {:ok, %{duplicate: true, receipt_id: ^id, follow_up: ^follow_up}}, _} =
               WorkspaceChannel.handle_in("author_action", action, join_scope(c.work, c.session))
    end
  end

  test "新讨论不能引用另一个会话的审读裁决", c do
    action =
      c.action
      |> put_in(["action", "payload", "disposition"], "revise_design")
      |> put_in(["action", "idempotency_key"], "adjudicate-#{c.report.id}-0-revise_design")

    assert {:reply, {:ok, %{receipt_id: receipt}}, _} =
             WorkspaceChannel.handle_in("author_action", action, c.socket)

    {:ok, other} = WorkSessionRepo.create(%{work_id: c.work.id})
    socket = join_scope(c.work, other)

    submission = %{
      "text" => "按这条意见修订",
      "turn_id" => "wrong-session",
      "finding_receipt_ref" => receipt
    }

    assert {:reply, {:error, %{reason: "finding_revision_source_unavailable"}}, _} =
             WorkspaceChannel.handle_in("user_message", submission, socket)

    refute Repo.exists?(
             from(i in NovelPersistence.Schemas.Interaction, where: i.turn_id == "wrong-session")
           )
  end

  test "a receipt without its original committed finding cannot replay success", c do
    assert {:reply, {:ok, %{action_status: "applied"}}, _} =
             WorkspaceChannel.handle_in("author_action", c.action, c.socket)

    assert %{receipts: [receipt]} = snapshot(c)

    receipt
    |> Ecto.Changeset.change(result: Map.put(receipt.result, "dispositioned_at", "unrelated"))
    |> Repo.update!()

    before = snapshot(c)

    assert {:reply, {:error, %{reason: "committed_finding_result_missing_or_misbound"}}, _} =
             WorkspaceChannel.handle_in("author_action", c.action, join_scope(c.work, c.session))

    assert snapshot(c) == before
  end

  @tag :finding_revision_read
  test "重开时同一作品会话保留已裁决修订；末项关闭报告后仍可读取原 signal 和各自回执", c do
    alias NovelApplication.LedgerViewService
    original = "  守灯人的承诺尚未兑现。\r\n"

    {:ok, report} =
      ReconciliationReportRepo.insert_superseding(%{
        work_id: c.work.id,
        findings: %{
          "items" =>
            Enum.map([original, "新线索提前出现", "已记账"], fn text ->
              %{
                "rule" => "arc_stalled",
                "ledger" => "arc",
                "severity" => "warn",
                "signal" => text
              }
            end)
        },
        finding_count: 3,
        scanned_at_seq: 11
      })

    panel = fn socket, params ->
      assert {:reply, {:ok, data}, _} =
               WorkspaceChannel.handle_in("get_review_report", params, socket)

      data
    end

    assert %{report: %{id: id}, revision_follow_ups: []} = panel.(c.socket, %{})
    assert id == report.id

    apply_action = fn index, disposition ->
      action =
        c.action
        |> put_in(["action", "action_id"], "adjudicate-#{report.id}-#{index}")
        |> put_in(
          ["action", "idempotency_key"],
          "adjudicate-#{report.id}-#{index}-#{disposition}"
        )
        |> put_in(["action", "payload"], %{
          "report_id" => report.id,
          "finding_index" => index,
          "disposition" => disposition
        })

      assert {:reply, {:ok, %{action_status: "applied", receipt_id: receipt}}, _} =
               WorkspaceChannel.handle_in("author_action", action, c.socket)

      receipt
    end

    first = apply_action.(0, "revise_design")

    expected = %{
      receipt_id: first,
      report_id: report.id,
      finding_index: 0,
      disposition: "revise_design",
      signal: original
    }

    assert %{report: %{adoption_status: "TENTATIVE"}, revision_follow_ups: [^expected]} =
             panel.(c.socket, %{})

    assert {:reply, {:error, %{reason: "review_scope_mismatch"}}, _} =
             WorkspaceChannel.handle_in(
               "get_review_report",
               %{"session_id" => Ecto.UUID.generate()},
               c.socket
             )

    dismissed = apply_action.(2, "dismiss")
    last = apply_action.(1, "revise_prose")
    reopened = join_scope(c.work, c.session)

    assert %{report: nil, revision_follow_ups: follow_ups} =
             panel.(reopened, %{"work_id" => c.work.id, "session_id" => c.session.id})

    final = %{
      receipt_id: last,
      report_id: report.id,
      finding_index: 1,
      disposition: "revise_prose",
      signal: "新线索提前出现"
    }

    assert MapSet.new(follow_ups) == MapSet.new([expected, final])
    assert length(follow_ups) == 2
    assert {:ok, ^final} = LedgerViewService.revision_follow_up(c.work.id, c.session.id, last)

    assert {:error, :finding_revision_source_unavailable} =
             LedgerViewService.revision_follow_up(c.work.id, c.session.id, dismissed)

    {:ok, other} = WorkRepo.create(%{title: "另一作品"})
    {:ok, foreign_session} = WorkSessionRepo.create_active(%{work_id: other.id, title: "另一会话"})
    {:ok, second} = WorkSessionRepo.create_active(%{work_id: c.work.id, title: "同作另一会话"})
    assert %{revision_follow_ups: []} = panel.(join_scope(c.work, second), %{})
    assert %{revision_follow_ups: []} = panel.(join_scope(other, foreign_session), %{})

    for params <- [%{"work_id" => other.id}, %{"session_id" => second.id}] do
      assert {:reply, {:error, %{reason: "review_scope_mismatch"}}, _} =
               WorkspaceChannel.handle_in("get_review_report", params, reopened)
    end

    for {work, session, ref} <- [
          {other.id, foreign_session.id, last},
          {c.work.id, second.id, last},
          {c.work.id, c.session.id, "bogus"}
        ] do
      assert {:error, :finding_revision_source_unavailable} =
               LedgerViewService.revision_follow_up(work, session, ref)
    end
  end

  @tag :finding_revision_read
  test "读取和显式绑定都拒绝其它动作、已失配的回执及缺少裁决证据的历史记录", c do
    action =
      c.action
      |> put_in(["action", "payload", "disposition"], "revise_design")
      |> put_in(["action", "idempotency_key"], "revise-once")

    assert {:reply, {:ok, %{receipt_id: id}}, _} =
             WorkspaceChannel.handle_in("author_action", action, c.socket)

    receipt = Repo.get!(AuthorActionReceipt, id)
    stored = receipt.result

    for {type, row} <- [
          {"start_fact_inventory", stored},
          {receipt.action_type, Map.put(stored, "follow_up", "revise_prose")},
          {receipt.action_type, Map.put(stored, "action_type", "start_fact_inventory")},
          {receipt.action_type, Map.put(stored, "dispositioned_by", "model")},
          {receipt.action_type, Map.put(stored, "dispositioned_at", "unrelated")},
          {receipt.action_type, Map.put(stored, "finding_index", 1)},
          {receipt.action_type, Map.put(stored, "report_id", Ecto.UUID.generate())},
          {receipt.action_type, Map.delete(stored, "admission_version")}
        ] do
      Repo.update_all(from(r in AuthorActionReceipt, where: r.id == ^id),
        set: [action_type: type, result: row]
      )

      assert {:reply, {:ok, %{revision_follow_ups: []}}, _} =
               WorkspaceChannel.handle_in("get_review_report", %{}, c.socket)

      assert {:error, :finding_revision_source_unavailable} =
               NovelApplication.LedgerViewService.revision_follow_up(c.work.id, c.session.id, id)
    end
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

  defp snapshot(c) do
    %{
      ledger: LedgerRepository.list_all(c.work.id),
      report: ReconciliationReportRepo.get(c.work.id, c.report.id),
      receipts: Repo.all(from(r in AuthorActionReceipt, where: r.work_id == ^c.work.id))
    }
  end

  defp assert_committed(c) do
    assert %{
             ledger: [%{status: "DRIFTED", revision: 2}],
             report: %{adoption_status: "ACCEPTED", findings: [finding]},
             receipts: [receipt]
           } = snapshot(c)

    assert finding["disposition"] == "accept_drift"
    assert receipt.result["report_id"] == c.report.id
    assert receipt.result["finding_index"] == 0
    assert receipt.result["dispositioned_at"] == finding["dispositioned_at"]
    assert receipt.result["dispositioned_by"] == "author"
    assert receipt.result["admission_version"] == 2
    assert is_binary(receipt.result["semantic_digest"])
    assert %{"status" => "DRIFTED", "revision" => 2, "id" => id} = receipt.result["ledger_effect"]
    assert id == finding["entry_ref"]
    refute Map.has_key?(receipt.result, "run_id")
    refute Map.has_key?(receipt.result, "turn_id")
    assert receipt.status == "applied"
  end
end

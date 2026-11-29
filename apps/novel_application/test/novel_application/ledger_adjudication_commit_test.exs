defmodule NovelApplication.LedgerAdjudicationCommitTest do
  use NovelPersistence.DataCase, async: false

  alias NovelApplication.LedgerAdjudicationService
  alias NovelPersistence.{LedgerRepository, ReconciliationReportRepo, WorkRepo}

  setup do
    {:ok, work} = WorkRepo.create(%{title: "PA04 作者裁决"})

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
              "signal" => "主角弧光停滞"
            }
          ]
        },
        finding_count: 1,
        scanned_at_seq: 10
      })

    input = %{
      work_id: work.id,
      report_id: report.id,
      finding_index: 0,
      disposition: "accept_drift",
      actor_ref: "author",
      note: "确认保留这一段停滞"
    }

    %{
      work: work,
      entry: entry,
      report: report,
      input: input,
      deps: LedgerAdjudicationService.persistence_deps()
    }
  end

  test "真实账面与报告同时提交，一次裁决只推进一次 revision", c do
    assert {:ok, %{report: %{adoption_status: "ACCEPTED"}}} =
             LedgerAdjudicationService.adjudicate(c.input, c.deps)

    assert [%{id: id, status: "DRIFTED", revision: 2, payload: payload}] =
             LedgerRepository.list_all(c.work.id)

    assert id == c.entry.id
    assert payload["adjudication_note"] == c.input.note

    assert %{adoption_status: "ACCEPTED", findings: [finding]} =
             ReconciliationReportRepo.get(c.work.id, c.report.id)

    assert finding["disposition"] == "accept_drift"
    assert finding["dispositioned_by"] == "author"

    assert {:error, {:report_not_active, "ACCEPTED"}} =
             LedgerAdjudicationService.adjudicate(c.input, c.deps)

    assert [%{revision: 2}] = LedgerRepository.list_all(c.work.id)
  end

  test "真实账面更新被拒绝时报告仍待裁决", c do
    deps = put_in(c.deps, [:ledger_repo, :upsert], fn _ -> {:error, :stale_ledger_revision} end)

    assert {:error, :stale_ledger_revision} =
             LedgerAdjudicationService.adjudicate(c.input, deps)

    assert_uncommitted(c)
  end

  test "真实报告写入被拒绝时已执行的账面更新必须回滚", c do
    deps =
      put_in(c.deps, [:report_repo, :update_findings], fn _, _, _ ->
        {:error, :report_write_failed}
      end)

    assert {:error, :report_write_failed} =
             LedgerAdjudicationService.adjudicate(c.input, deps)

    assert_uncommitted(c)

    assert {:ok, _} = LedgerAdjudicationService.adjudicate(c.input, c.deps)
    assert [%{status: "DRIFTED", revision: 2}] = LedgerRepository.list_all(c.work.id)
  end

  test "无可变更条目的合法裁决仍记录处置而不改账面", c do
    {:ok, report} =
      ReconciliationReportRepo.insert_superseding(%{
        work_id: c.work.id,
        findings: %{
          "items" => [%{"rule" => "planned_info_leak", "severity" => "warn", "signal" => "留档"}]
        },
        finding_count: 1,
        scanned_at_seq: 11
      })

    assert {:ok, %{report: %{adoption_status: "ACCEPTED", findings: [finding]}}} =
             LedgerAdjudicationService.adjudicate(%{c.input | report_id: report.id}, c.deps)

    assert finding["disposition"] == "accept_drift"
    assert [%{status: "STALLED", revision: 1}] = LedgerRepository.list_all(c.work.id)
  end

  defp assert_uncommitted(c) do
    assert [%{id: id, status: "STALLED", revision: 1, payload: payload}] =
             LedgerRepository.list_all(c.work.id)

    assert id == c.entry.id
    refute Map.has_key?(payload, "adjudication_note")

    assert %{adoption_status: "TENTATIVE", findings: [finding]} =
             ReconciliationReportRepo.get(c.work.id, c.report.id)

    refute Map.has_key?(finding, "disposition")
  end
end

defmodule NovelApplication.LedgerViewService do
  @moduledoc """
  「脉络」面板读投影 + 裁决入口（VS-00F CP4c / ui43 §5 模块 9 / AU-13）。

  只读投影：五账分组条目 + 最新审读报告；裁决转发 LedgerAdjudicationService
  （作者授权路径，I-L2）。本服务输出内部 canonical 值（arc/STALLED/...），
  用户可见命名（脉络/审读/停滞）统一在前端 copy 层（ui43 §5.0.1）。
  """

  alias NovelApplication.{
    ActionIdempotencyLedger,
    ActionIdempotencyService,
    LedgerAdjudicationService
  }

  alias NovelPersistence.{AuthorActionReceiptRepo, ReconciliationReportRepo}

  @ledgers ~w(arc conflict promise information emotion_curve)

  @doc "五账分组条目（面板 L2 进度态列表；空账诚实为空列表，不伪造）。"
  @spec threads(String.t()) :: map()
  def threads(work_id) when is_binary(work_id) do
    entries = NovelPersistence.LedgerRepository.list_all(work_id)

    Map.new(@ledgers, fn ledger ->
      {ledger, entries |> Enum.filter(&(&1.ledger == ledger)) |> Enum.map(&thread_entry/1)}
    end)
  end

  @doc "当前作品活跃报告及本会话已裁决的修订。报告结案后修订仍可读取。"
  @spec review_report(String.t(), String.t() | nil) :: map()
  def review_report(work_id, session_id) do
    {active, sources} = ReconciliationReportRepo.review_sources(work_id, session_id)

    items =
      for {receipt, report} <- sources, {:ok, item} <- [follow_up(receipt, report)], do: item

    %{report: active, revision_follow_ups: items}
  end

  @doc "为作者显式发送的裁决来源定位同作品会话中的原条目。"
  def revision_follow_up(work_id, session_id, receipt_id) do
    with %{result: %{"report_id" => id}} = receipt when is_binary(id) <-
           AuthorActionReceiptRepo.finding_revision_receipt(work_id, session_id, receipt_id),
         {:ok, _} = verified <- follow_up(receipt, ReconciliationReportRepo.get(work_id, id)) do
      verified
    else
      _ -> {:error, :finding_revision_source_unavailable}
    end
  end

  defp follow_up(
         %{
           result:
             %{"follow_up" => kind, "disposition" => kind, "dispositioned_by" => "author"} =
               result
         } = receipt,
         report
       )
       when kind in ["revise_design", "revise_prose"] do
    with {:supported, _} <- ActionIdempotencyLedger.admission_version(result),
         {:ok, %{"signal" => signal}} when is_binary(signal) <-
           ActionIdempotencyService.committed_finding(receipt, report),
         true <- String.trim(signal) != "" do
      {:ok,
       %{
         receipt_id: receipt.id,
         report_id: report.id,
         finding_index: result["finding_index"],
         disposition: kind,
         signal: signal
       }}
    else
      _ -> :error
    end
  end

  defp follow_up(_, _), do: :error

  @doc "逐项裁决（四处置；revise_* 返回 follow_up 供前端回对话流发起修订意图）。"
  @spec adjudicate(map()) :: {:ok, map()} | {:follow_up, atom(), map()} | {:error, term()}
  def adjudicate(input) when is_map(input) do
    LedgerAdjudicationService.adjudicate(input, LedgerAdjudicationService.persistence_deps())
  end

  @doc "Panel finding action with its durable author receipt."
  def adjudicate_action(input, action, scope) do
    LedgerAdjudicationService.adjudicate_action(
      input,
      action,
      scope,
      LedgerAdjudicationService.persistence_deps()
    )
  end

  @doc "读取仍可处置的报告条目，供 finding 绑定的后续作者动作做服务端反查。"
  @spec active_finding(map()) :: {:ok, map()} | {:error, term()}
  def active_finding(input) when is_map(input) do
    LedgerAdjudicationService.active_finding(
      input,
      LedgerAdjudicationService.persistence_deps()
    )
  end

  defp thread_entry(entry) do
    Map.take(entry, [
      :id,
      :ledger,
      :subject_label,
      :subject_ref,
      :status,
      :payload,
      :source_refs,
      :last_event_chapter
    ])
  end
end

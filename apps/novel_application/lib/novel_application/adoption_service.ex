defmodule NovelApplication.AdoptionService do
  @moduledoc """
  作者采纳门禁。消费真实候选动作，由 AdoptionRepository 在一个事务内
  提交作品事实与候选裁决；提交成功后才执行派生维护和返回回执。
  """

  alias NovelApplication.{ChapterSummaryMaintenance, CreativeMaterialBasis}
  alias NovelFoundation.ID
  alias NovelPersistence.{AdoptionRepository, AuthoringSessionLog}

  @spec handle_action(String.t(), String.t(), map()) :: {:ok, map()} | {:error, term()}
  def handle_action(work_id, session_id, action)
      when is_binary(work_id) and is_binary(session_id) and is_map(action) do
    with {:ok, receipt} <- AdoptionRepository.decide(work_id, session_id, action) do
      if receipt.action_status == "adopted", do: maybe_schedule_summary(work_id, receipt.effect)

      {:ok, receipt |> Map.put(:received, true) |> Map.put_new(:receipt_id, ID.unique("rcpt"))}
    end
  end

  @doc "Inspect the actual historical material selected by a candidate in this work."
  def materials(work_id, artifact_id) do
    with {:ok, session, bases} <- AdoptionRepository.candidate_materials(work_id, artifact_id) do
      bases = CreativeMaterialBasis.with_source_session(bases, session)

      rows_by_session =
        bases
        |> Enum.map(& &1["source_session_id"])
        |> Enum.uniq()
        |> Map.new(fn source_session ->
          {source_session, AuthoringSessionLog.fetch_session_messages(work_id, source_session)}
        end)

      evidence = CreativeMaterialBasis.evidence(bases, rows_by_session)

      {:ok, %{work_id: work_id, artifact_id: artifact_id, evidence: evidence}}
    end
  end

  defp maybe_schedule_summary(work_id, %{summary_targets: targets}) do
    Enum.each(targets, fn target ->
      ChapterSummaryMaintenance.schedule(Map.put(target, :work_id, work_id))
    end)
  end

  defp maybe_schedule_summary(_work_id, _effect), do: :ok
end

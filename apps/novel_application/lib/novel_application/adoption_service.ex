defmodule NovelApplication.AdoptionService do
  @moduledoc """
  作者采纳门禁。消费真实候选动作，由 AdoptionRepository 在一个事务内
  提交作品事实与候选裁决；提交成功后才执行派生维护和返回回执。
  """

  alias NovelApplication.ChapterSummaryMaintenance
  alias NovelFoundation.ID
  alias NovelPersistence.AdoptionRepository

  @spec handle_action(String.t(), String.t(), map()) :: {:ok, map()} | {:error, term()}
  def handle_action(work_id, session_id, action)
      when is_binary(work_id) and is_binary(session_id) and is_map(action) do
    with {:ok, receipt} <- AdoptionRepository.decide(work_id, session_id, action) do
      if receipt.action_status == "adopted", do: maybe_schedule_summary(work_id, receipt.effect)

      {:ok, Map.merge(receipt, %{received: true, receipt_id: ID.unique("rcpt")})}
    end
  end

  defp maybe_schedule_summary(
         work_id,
         %{kind: :prose, chapter_id: ch_id, prose_text: text, draft_ids: [_ | _]} = effect
       ) do
    ChapterSummaryMaintenance.schedule(%{
      work_id: work_id,
      chapter_id: ch_id,
      chapter_title: Map.get(effect, :chapter_title),
      prose_text: text
    })
  end

  defp maybe_schedule_summary(_work_id, _effect), do: :ok
end

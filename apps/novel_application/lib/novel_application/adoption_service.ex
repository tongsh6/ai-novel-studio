defmodule NovelApplication.AdoptionService do
  @moduledoc """
  正式资产直接操作入口。稿件确认、舍弃与讨论由统一问答或作者原话处理。
  """

  alias NovelApplication.CreativeMaterialBasis
  alias NovelFoundation.ID
  alias NovelPersistence.{AdoptionRepository, AuthoringSessionLog}

  @spec handle_action(String.t(), String.t(), map()) :: {:ok, map()} | {:error, term()}
  def handle_action(work_id, session_id, action)
      when is_binary(work_id) and is_binary(session_id) and is_map(action) do
    case AdoptionRepository.decide(
           work_id,
           session_id,
           action,
           NovelApplication.AuthoringHooks.person_job()
         ) do
      {:ok, receipt} ->
        {changes, receipt} = Map.pop(receipt, :committed_decisions, [])
        review_ready = NovelApplication.AuthoringHooks.publish_committed(work_id, changes)

        if review_ready or
             (!receipt.duplicate and
                receipt.action_status in ["adopted", "profile_saved", "corrected"]),
           do: NovelApplication.ReviewDispatch.wake()

        {:ok, receipt |> Map.put(:received, true) |> Map.put_new(:receipt_id, ID.unique("rcpt"))}

      {:error, _} = error ->
        error
    end
  end

  @doc "Inspect the actual historical material selected by a candidate in this work."
  def materials(work_id, artifact_id) do
    with {:ok, session, bases} <- AdoptionRepository.candidate_materials(work_id, artifact_id) do
      bases = CreativeMaterialBasis.with_source_session(bases, session)

      sessions = bases |> Enum.map(& &1["source_session_id"]) |> Enum.uniq()

      rows_by_session =
        Map.merge(
          AuthoringSessionLog.fetch_tool_records(work_id, sessions),
          AuthoringSessionLog.fetch_scope_records(work_id, bases),
          fn _session, tool, scope -> tool ++ scope end
        )

      evidence = CreativeMaterialBasis.evidence(bases, rows_by_session)

      {:ok, %{work_id: work_id, artifact_id: artifact_id, evidence: evidence}}
    end
  end
end

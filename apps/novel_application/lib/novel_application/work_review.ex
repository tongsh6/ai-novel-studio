defmodule NovelApplication.WorkReview do
  @moduledoc "从真实提交核对作品变化，按实际处理范围完成任务。"
  alias NovelPersistence.{AdoptionRepository, ReviewFindings, WorkArchiveRepo, WorkReviewQueue}

  alias NovelApplication.{
    ReviewAnalysis,
    MaterialSource,
    ReadingProjectionService
  }

  alias NovelAgent.Provider.{CancellationToken, Execution}

  def run(batch, execute \\ &local_request(&1, nil, &2)) do
    case process(batch, scope(hd(batch.jobs)), execute) do
      {:ok, outcome} = result ->
        NovelApplication.AuthoringHooks.publish_result(batch.work_id, outcome)
        result

      {:error, reason} when reason in [:retry, :offline] ->
        WorkReviewQueue.release(batch, reason)
        {:ok, reason}

      error ->
        error
    end
  end

  def local_request(ir, token, admission, selected_route \\ nil) do
    opts = [
      local_only: true,
      resource_priority: :background,
      purpose: :tool,
      cancellation_token: token,
      execution_admission: admission,
      owner_refs: Map.take(ir.run, [:work_id, :run_id])
    ]

    opts = if selected_route, do: Keyword.put(opts, :selected_route, selected_route), else: opts
    result = Execution.execute(ir, opts)

    if CancellationToken.cancelled?(token), do: {:error, :yield}, else: result
  end

  defp scope(%{kind: :chapter, target: ref}), do: {:chapter, ref}
  defp scope(job), do: NovelApplication.AuthoringHooks.review_scope(job) || :direct

  defp process(batch, :direct, _) do
    WorkReviewQueue.finish(batch, fn ->
      writes = WorkReviewQueue.sources(batch, [:profile, :character])
      AdoptionRepository.reconcile_fulfilled(batch.work_id, writes)
    end)
  end

  defp process(%{work_id: work} = batch, {kind, ref} = target, execute) do
    case needed(work, target) do
      :skip ->
        WorkReviewQueue.finish(batch, fn -> :unchanged end)

      {:read, offset} ->
        guard = fn source, version ->
          cond do
            not WorkReviewQueue.owned?(batch) ->
              {:error, :lease_lost}

            MaterialSource.version(work, source) != {:ok, version} ->
              {:error, :review_source_changed}

            kind == :person and not person_eligible?(work, ref) ->
              {:error, :review_source_changed}

            true ->
              :ok
          end
        end

        case ReviewAnalysis.analyze(work, {kind, ref, offset}, execute, guard) do
          {:ok, analysis} ->
            WorkReviewQueue.finish(batch, fn -> save_if_current(work, target, analysis) end)

          {:error, :review_source_changed} ->
            WorkReviewQueue.finish(batch, fn -> :stale end)

          error ->
            error
        end
    end
  end

  defp person_eligible?(work, "character:" <> id = ref),
    do: ReviewFindings.for_target(work, ref) == nil and WorkArchiveRepo.characters(work, id) == []

  defp needed(work, {:person, ref}) do
    with true <- person_eligible?(work, ref),
         {:ok, _} <- ReviewAnalysis.settings(work, ref) do
      {:read, 0}
    else
      _ -> :skip
    end
  end

  defp needed(work, {:chapter, "chapter:" <> id = ref}) do
    case ReadingProjectionService.chapter_content(id, work) do
      {:ok, %{reachable: true, has_prose: true}} ->
        case ReviewFindings.for_target(work, ref) do
          nil -> {:read, 0}
          %{basis: %{"next_offset" => nil}} -> :skip
          %{basis: %{"next_offset" => offset}} -> {:read, offset}
        end

      _ ->
        :skip
    end
  end

  defp save_if_current(work, {kind, ref}, analysis) do
    with {:ok, version} <- MaterialSource.version(work, analysis.source),
         true <- version == analysis.version,
         true <- kind != :person or person_eligible?(work, ref) do
      result = merge(work, ref, analysis)
      basis = Map.put(analysis.evidence, "version", version)
      ReviewFindings.save(work, ref, basis, result)
      if basis["next_offset"], do: :continue, else: :updated
    else
      _ -> :stale
    end
  end

  defp merge(work, ref, %{content: %{"passages" => page} = result, version: current}) do
    case ReviewFindings.for_target(work, ref) do
      %{basis: %{"version" => ^current}, result: %{"passages" => previous}} ->
        %{"passages" => previous ++ page}

      _ ->
        result
    end
  end

  defp merge(_, _, analysis), do: analysis.content
end

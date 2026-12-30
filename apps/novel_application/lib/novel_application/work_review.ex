defmodule NovelApplication.WorkReview do
  @moduledoc "从真实提交核对作品变化，按实际处理范围完成任务。"
  alias NovelPersistence.{AdoptionRepository, ReviewFindings, WorkArchiveRepo, WorkReviewQueue}

  alias NovelApplication.{
    ReviewAnalysis,
    MaterialSource,
    ReadingProjectionService
  }

  alias NovelAgent.Provider.{CancellationToken, Execution}

  def run(batch, execute \\ &local_request(&1, nil)) do
    groups = batch.jobs |> Enum.group_by(&scope/1) |> Enum.sort_by(fn {k, _} -> k end)

    Enum.reduce_while(groups, {:ok, []}, fn {target, jobs}, {:ok, done} ->
      scope = %{batch | jobs: jobs}

      case process(scope, target, execute) do
        {:ok, outcome} ->
          publish_result(batch.work_id, outcome)
          {:cont, {:ok, [outcome | done]}}

        {:error, reason} when reason in [:retry, :offline] ->
          WorkReviewQueue.release(scope, reason)
          {:cont, {:ok, [reason | done]}}

        error ->
          {:halt, error}
      end
    end)
  end

  # Each completed transaction owns its result. A later group can fail or yield
  # without hiding an earlier commit; skipped/stale work publishes no update.
  defp publish_result(work, outcome)
       when outcome in [:updated, :continue] or (is_list(outcome) and outcome != []) do
    Registry.dispatch(NovelApplication.AgentEventRegistry, {:workspace, work}, fn entries ->
      for {pid, _} <- entries, do: send(pid, {:work_reviewed, work})
    end)
  end

  defp publish_result(_, _), do: :ok

  def local_request(ir, token) do
    result =
      Execution.execute(ir,
        local_only: true,
        purpose: :tool,
        cancellation_token: token,
        owner_refs: Map.take(ir.run, [:work_id, :run_id])
      )

    if CancellationToken.cancelled?(token), do: {:error, :yield}, else: result
  end

  defp scope(%{kind: kind, target: ref}) when kind == :decision, do: {:person, ref}
  defp scope(%{kind: :chapter, target: ref}), do: {:chapter, ref}
  defp scope(_), do: :direct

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
        with {:ok, analysis} <- ReviewAnalysis.analyze(work, {kind, ref, offset}, execute) do
          WorkReviewQueue.finish(batch, fn -> save_if_current(work, target, analysis) end)
        end
    end
  end

  defp needed(work, {:person, "character:" <> id = ref}) do
    with nil <- ReviewFindings.for_target(work, ref),
         [] <- WorkArchiveRepo.characters(work, id),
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
         true <- kind != :person or needed(work, {kind, ref}) != :skip do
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

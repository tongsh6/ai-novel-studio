defmodule NovelApplication.WorkDecisionTargets do
  @moduledoc "修订或撤回当前作者取舍的共用资格：本次实际作者发言，以及已读全且仍有效的当前取舍。"
  alias NovelApplication.AuthorInput
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo

  @doc "本次实际提交、当前创作目标内且用途为决策的作者发言。"
  def sources(request, answers) do
    request
    |> AuthorInput.committed_sources()
    |> Map.filter(fn {_, {_, row}} ->
      AuthorInput.for_goal?(row.content, request.run, answers, :decision)
    end)
  end

  @doc "同书经 read_author_decisions 或当前有效方向实际完整提供、版本仍有效的已定取舍。"
  def list(%RequestIR{run: %{work_id: work}} = request) do
    facts =
      for obs <- RequestIR.Observation.usable_observations(request),
          obs.content["tool"] == "read_author_decisions",
          fact <- NovelApplication.AuthorDecisionRead.facts(obs, "decisions"),
          do: fact

    direction =
      case RequestIR.Scope.current_work_direction(request.messages) do
        %{"decisions" => items} when is_list(items) -> items
        _ -> []
      end

    (facts ++ direction)
    |> Enum.flat_map(fn
      %{"ref" => ref, "material_version" => version, "data" => %{"statement" => statement} = data}
      when is_binary(ref) and is_binary(version) and is_binary(statement) ->
        case WorkDecisionRepo.find(work, ref) do
          %WorkDecision{version: ^version} ->
            [%{"value" => ref, "label" => label(data), "version" => version}]

          _ ->
            []
        end

      _ ->
        []
    end)
    |> Enum.uniq_by(& &1["value"])
  end

  defp label(%{"scope" => %{"kind" => "chapter"}, "statement" => statement}),
    do: "章内 · " <> String.slice(statement, 0, 60)

  defp label(%{"statement" => statement}), do: "全书 · " <> String.slice(statement, 0, 60)
  defp label(_), do: "全书 · 取舍"
end

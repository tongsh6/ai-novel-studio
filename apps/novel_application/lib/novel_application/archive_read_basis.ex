defmodule NovelApplication.ArchiveReadBasis do
  @moduledoc "Only actual supplied pages of one selector/version can qualify a complete archive material."
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  @doc "在本次请求的有效档案观察中选取人物身份。已读设定中出现的所指可定位人物，不取得原决定的改写权。"
  def person(
        %RequestIR{supply: %{}, run: %{work_id: work}} = request,
        work,
        %{"source_ref" => "character:" <> _ = ref, "observation_ref" => origin} = choice
      )
      when map_size(choice) == 2 do
    with %{content: %{"tool" => "read_archive", "facet" => facet, "facts" => facts}}
         when facet in ["decisions", "characters"] <-
           Enum.find(
             RequestIR.Observation.usable_observations(request),
             &(Observation.identity(&1) == origin)
           ) do
      Enum.find_value(facts, &NovelDomain.WorkDecisionSubject.identity(&1, ref))
    else
      _ -> nil
    end
  end

  def person(_, _, _), do: nil

  @doc "Resolve an actual whole asset or all its supplied same-snapshot field fragments."
  def asset_refs(%RequestIR{supply: %{}} = request, selected, source) do
    content = selected.content
    facet = content["facet"]
    snapshot = Observation.source_version(selected)

    with true <- is_binary(snapshot),
         "archive_fact_range" <- selected.coverage["kind"],
         %{"material_version" => version} = fact <-
           Enum.find(content["facts"] || [], &(&1["ref"] == source)),
         true <- is_binary(version) do
      case fact do
        %{"data" => data} when is_map(data) ->
          {:ok, version, [Observation.identity(selected)]}

        %{"part_count" => count} when is_integer(count) and count > 0 ->
          observations = [selected | RequestIR.Observation.usable_observations(request)]

          parts =
            for obs <- observations,
                obs.content["tool"] == "read_archive",
                obs.content["facet"] == facet,
                obs.content["target_ref"] == content["target_ref"],
                obs.coverage["kind"] == "archive_fact_range",
                Observation.source_version(obs) == snapshot,
                %{
                  "ref" => ^source,
                  "material_version" => ^version,
                  "part_count" => ^count,
                  "part_index" => index
                } <- obs.content["facts"] || [],
                is_integer(index) and index >= 0 and index < count,
                do: {index, Observation.identity(obs)}

          by_index = parts |> Enum.uniq_by(&elem(&1, 0)) |> Enum.sort_by(&elem(&1, 0))

          if length(by_index) == count do
            {:ok, version, by_index |> Enum.map(&elem(&1, 1)) |> Enum.uniq()}
          else
            {:error, :asset_incomplete}
          end

        _ ->
          {:error, :source_ref_unavailable}
      end
    else
      _ -> {:error, :source_ref_unavailable}
    end
  end

  def refs(%RequestIR{supply: %{}} = request, work_id, facet, target, %{total: total} = page) do
    if request.run[:work_id] == work_id do
      ranges =
        request
        |> RequestIR.Observation.usable_observations()
        |> Enum.flat_map(fn obs ->
          content = obs.content
          coverage = obs.coverage

          if content["tool"] == "read_archive" and content["facet"] == facet and
               content["target_ref"] == target and
               Observation.source_version(obs) == page.source_version and
               coverage["kind"] == "archive_fact_range" and coverage["total"] == total and
               is_integer(coverage["offset"]) and is_integer(coverage["returned"]) and
               coverage["offset"] >= 0 and coverage["returned"] > 0 and
               coverage["offset"] + coverage["returned"] <= total and
               is_list(content["facts"]) and length(content["facts"]) == coverage["returned"] do
            [
              {coverage["offset"], coverage["offset"] + coverage["returned"],
               Observation.identity(obs)}
            ]
          else
            []
          end
        end)
        |> Enum.sort()

      {covered, refs} =
        Enum.reduce(ranges, {0, []}, fn {start, stop, ref}, {end_offset, refs} ->
          if start <= end_offset and stop > end_offset and is_binary(ref),
            do: {stop, [ref | refs]},
            else: {end_offset, refs}
        end)

      if covered == total and refs != [], do: Enum.reverse(refs), else: nil
    end
  end

  def refs(_, _, _, _, _), do: nil
end

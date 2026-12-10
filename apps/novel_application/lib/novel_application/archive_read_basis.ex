defmodule NovelApplication.ArchiveReadBasis do
  @moduledoc "Only actual supplied pages of one selector/version can qualify a complete archive material."
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  def refs(%RequestIR{} = request, work_id, facet, target, page) do
    if request.run[:work_id] == work_id do
      ranges =
        request
        |> RequestIR.usable_observations()
        |> Enum.flat_map(fn obs ->
          content = obs.content
          coverage = obs.coverage

          if content["tool"] == "read_archive" and content["facet"] == facet and
               content["target_ref"] == target and
               Observation.source_version(obs) == page.source_version and
               coverage["kind"] == "character_range" and coverage["total"] == page.total_chars and
               is_integer(coverage["offset"]) and is_integer(coverage["returned"]) and
               coverage["offset"] >= 0 and coverage["returned"] > 0 and
               coverage["offset"] + coverage["returned"] <= page.total_chars do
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

      if covered == page.total_chars and refs != [], do: Enum.reverse(refs), else: nil
    end
  end

  def refs(_, _, _, _, _), do: nil
end

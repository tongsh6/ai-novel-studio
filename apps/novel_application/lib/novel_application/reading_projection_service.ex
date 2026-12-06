defmodule NovelApplication.ReadingProjectionService do
  @moduledoc """
  阅读模式与目录投影用例层（只暴露已采纳作品结构与正文）。
  """

  alias NovelPersistence.ReadingProjectionRepo

  @spec toc(String.t()) :: map()
  def toc(work_id) when is_binary(work_id), do: ReadingProjectionRepo.toc(work_id)

  @spec toc_for_display(String.t()) :: map()
  def toc_for_display(work_id) when is_binary(work_id) do
    data = toc(work_id)

    volumes =
      Enum.map(data.volumes, fn vol ->
        %{vol | chapters: Enum.map(vol.chapters, &display_chapter/1)}
      end)

    %{data | volumes: volumes}
  end

  @spec chapter_content(String.t(), String.t()) :: {:ok, map()} | {:error, :not_found}
  def chapter_content(chapter_id, work_id) when is_binary(chapter_id) and is_binary(work_id) do
    ReadingProjectionRepo.chapter_content(chapter_id, work_id)
  end

  @spec accepted_chapter_prose(String.t(), String.t() | pos_integer()) :: String.t()
  def accepted_chapter_prose(work_id, ref),
    do: ReadingProjectionRepo.accepted_chapter_prose(work_id, ref)

  @spec chapter_directory(String.t()) :: [map()]
  def chapter_directory(work_id) when is_binary(work_id),
    do: ReadingProjectionRepo.chapter_directory(work_id)

  @spec current_writing_coordinate(String.t(), [map()]) :: map() | nil
  def current_writing_coordinate(work_id, turn_results \\ []) when is_binary(work_id) do
    volumes = work_id |> toc() |> Map.get(:volumes, [])

    case latest_turn_coordinate(turn_results) do
      %{volume_ref: vol_ref, matched_chapter: chapter_title} when is_binary(vol_ref) ->
        case Enum.find(volumes, &(to_string(&1.id) == vol_ref)) do
          nil ->
            toc_fallback(volumes)

          vol ->
            %{
              volume_ref: vol_ref,
              volume_title: vol.title,
              chapter_title: chapter_title,
              source: "writing_coordinate"
            }
        end

      _ ->
        toc_fallback(volumes)
    end
  end

  defp display_chapter(chapter) do
    title = String.trim(to_string(Map.get(chapter, :title) || ""))

    display =
      cond do
        title == "" or Regex.match?(~r/^as_\d+$/i, title) -> "第#{chapter.seq}章"
        Regex.match?(~r/^第\s*\d+\s*章/, title) -> title
        true -> "第#{chapter.seq}章 #{title}"
      end

    Map.put(chapter, :title, display)
  end

  defp latest_turn_coordinate(turn_results) when is_list(turn_results) do
    turn_results
    |> Enum.map(fn tr ->
      coord = Map.get(tr, :writing_coordinate) || Map.get(tr, "writing_coordinate")
      produced_at = Map.get(tr, :produced_at) || Map.get(tr, "produced_at") || ""
      {coord, produced_at}
    end)
    |> Enum.filter(fn {coord, _} ->
      is_map(coord) and is_binary(coord[:volume_ref] || coord["volume_ref"])
    end)
    |> Enum.max_by(fn {_, ts} -> ts end, fn -> nil end)
    |> case do
      nil ->
        nil

      {coord, _} ->
        %{
          volume_ref: coord[:volume_ref] || coord["volume_ref"],
          matched_chapter: coord[:matched_chapter] || coord["matched_chapter"]
        }
    end
  end

  defp latest_turn_coordinate(_), do: nil

  defp toc_fallback([]), do: nil

  defp toc_fallback(volumes) do
    target =
      volumes
      |> Enum.reverse()
      |> Enum.find(&(List.wrap(&1.chapters) != [])) || List.last(volumes)

    %{
      volume_ref: target.id,
      volume_title: target.title,
      chapter_title: nil,
      source: "toc_fallback"
    }
  end
end

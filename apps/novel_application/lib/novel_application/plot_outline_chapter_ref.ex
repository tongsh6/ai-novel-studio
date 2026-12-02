defmodule NovelApplication.PlotOutlineChapterRef do
  @moduledoc """
  Validate outline chapter bindings against the current work's trusted index.

  A missing index cannot authorize an existing chapter. Validation runs inside
  the original native exchange, before the candidate can be published.
  """

  alias NovelApplication.ChapterDisplay
  alias NovelCommon.Contracts.CreativeItemAttributes
  alias NovelCommon.Contracts.ToolResult
  alias NovelDomain.VolumeScope
  alias NovelPersistence.ChapterPlanParser

  @spec validate_result(ToolResult.t(), [map()] | nil, {map(), map()} | nil) ::
          :ok | {:error, map()}
  def validate_result(result, known_chapters, next_volume \\ nil)

  def validate_result(
        %ToolResult{tool_name: "plot_outline", status: :succeeded, output: %{items: items}},
        known_chapters,
        next_volume
      ) do
    with :ok <- validate_work_scope(items, known_chapters),
         :ok <- validate_next_volume(items, next_volume) do
      :ok
    else
      {:error, {code, ref}} ->
        {:error,
         %{
           reason_code: Atom.to_string(code),
           detail: %{chapter_ref: ref},
           message: rejection_message(code, ref)
         }}
    end
  end

  def validate_result(_result, _known_chapters, _next_volume), do: :ok

  @doc "Explicit next-volume action cannot rewrite existing objects or plan another volume."
  def validate_next_volume(_items, nil), do: :ok

  def validate_next_volume(items, {scope, toc}) do
    with %{} = expected <- VolumeScope.normalize(scope),
         {:ok, ^expected} <- VolumeScope.from_toc(toc),
         [] <- chapter_refs(items),
         %{chapters: chapters, volume_blueprints: [blueprint]} <-
           items
           |> CreativeItemAttributes.render_content()
           |> ChapterPlanParser.parse_with_volumes(),
         true <- blueprint.seq == expected.next_seq,
         true <- new_volume_title?(blueprint.title, toc),
         true <- new_volume_chapters?(chapters, blueprint.title, expected, toc) do
      :ok
    else
      _ -> {:error, {:next_volume_scope_mismatch, scope}}
    end
  end

  defp new_volume_title?(title, toc) do
    Enum.all?(toc.volumes, &(&1.title != title))
  end

  defp new_volume_chapters?(chapters, volume_title, scope, toc) do
    existing_titles =
      toc.volumes |> Enum.flat_map(& &1.chapters) |> Enum.map(& &1.title) |> MapSet.new()

    chapters != [] and
      chapters
      |> Enum.with_index(scope.next_chapter_seq)
      |> Enum.all?(fn {chapter, seq} ->
        is_nil(chapter.chapter_ref) and
          chapter.volume_title == volume_title and
          not MapSet.member?(existing_titles, chapter.title) and
          ChapterDisplay.title_number(chapter.title) == seq
      end)
  end

  @doc "Validate existing chapter refs; nil means the work index was unavailable."
  @spec validate_work_scope([map()], [map()] | nil) :: :ok | {:error, {atom(), term()}}
  def validate_work_scope(items, known_chapters) when is_list(items) do
    refs = chapter_refs(items)

    cond do
      refs == [] ->
        :ok

      Enum.any?(refs, &(not CreativeItemAttributes.valid_chapter_ref?(&1))) ->
        {:error,
         {:invalid_chapter_ref,
          Enum.find(refs, &(not CreativeItemAttributes.valid_chapter_ref?(&1)))}}

      length(refs) != length(Enum.uniq(refs)) ->
        {:error, {:duplicate_chapter_ref, List.first(refs -- Enum.uniq(refs))}}

      true ->
        validate_against_work(refs, known_chapters)
    end
  end

  def validate_work_scope(_items, _known_chapters), do: :ok

  defp validate_against_work(refs, known_chapters) when is_list(known_chapters) do
    known =
      known_chapters
      |> Enum.filter(&is_map/1)
      |> Enum.map(&Map.get(&1, :id))
      |> Enum.filter(&is_binary/1)
      |> MapSet.new()

    case Enum.find(refs, &(not MapSet.member?(known, chapter_id(&1)))) do
      nil -> :ok
      ref -> {:error, {:cross_work_chapter_ref, ref}}
    end
  end

  defp validate_against_work([ref | _], _unavailable),
    do: {:error, {:chapter_index_unavailable, ref}}

  defp chapter_refs(items) do
    items
    |> Enum.map(&Map.get(&1, :chapter_ref, Map.get(&1, "chapter_ref")))
    |> Enum.reject(&(&1 in [nil, ""]))
  end

  defp chapter_id("chapter:" <> id), do: id

  defp rejection_message(:next_volume_scope_mismatch, _scope),
    do: "本轮下一卷范围已变化或候选超出新卷、新章授权，已拒绝该候选。"

  defp rejection_message(:cross_work_chapter_ref, ref),
    do: "plot_outline chapter_ref 不属于当前作品索引，已拒绝该候选：#{ref}"

  defp rejection_message(:chapter_index_unavailable, ref),
    do: "当前作品章节索引不可用，无法核验 chapter_ref，已拒绝该候选：#{ref}"

  defp rejection_message(:invalid_chapter_ref, ref),
    do: "plot_outline chapter_ref 必须形如 chapter:<uuid>：#{inspect(ref)}"

  defp rejection_message(:duplicate_chapter_ref, ref),
    do: "plot_outline 同一章不能被多个条目重复绑定 chapter_ref：#{ref}"
end

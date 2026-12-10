defmodule NovelDomain.ProseRevision do
  @moduledoc """
  当前章节阅读投影的可编辑原文区间。引用只在实际章基线内有效，
  所有替换按真实 Draft 的原始字节坐标执行，不改变 Scene 归属。
  """

  alias NovelDomain.ProseText

  @page_chars 6_000
  @segment_chars 1_200

  @doc "按阅读正文的 grapheme 偏移分页；仅完整供应的 Draft 区间可选。"
  def page(%{content: content} = chapter, offset)
      when is_integer(offset) and offset >= 0 do
    total = String.length(content)

    if offset < total or (offset == 0 and total == 0) do
      left = byte_size(String.slice(content, 0, offset))
      slice = String.slice(content, offset, @page_chars)
      right = left + byte_size(slice)
      next = offset + String.length(slice)

      segments =
        for part <- source_parts(chapter),
            part.start < right and part.stop > left do
          start = max(part.start, left)
          stop = min(part.stop, right)
          full? = start == part.start and stop == part.stop

          %{
            ref: if(full?, do: part.ref),
            scene_seq: part.scene_seq,
            text: binary_part(content, start, stop - start)
          }
        end

      {:ok,
       %{
         segments: segments,
         offset: offset,
         total_chars: total,
         next_offset: if(next < total, do: next)
       }}
    else
      {:error, :invalid_prose_offset}
    end
  end

  def page(_chapter, _offset), do: {:error, :invalid_prose_offset}

  @doc "该章版本的全部实际可编辑原文引用，按来源顺序。"
  def references(chapter) do
    for %{ref: ref} <- source_parts(chapter), is_binary(ref), do: ref
  end

  @doc "核定各候选项的连续真实源区间；派生 before 和机器绑定。"
  def prepare(chapter, items) when is_list(items) and items != [] do
    index =
      chapter
      |> source_parts()
      |> Enum.reject(&is_nil(&1.ref))
      |> Map.new(&{&1.ref, &1})

    prepared = Enum.map(items, &prepare_item(index, &1))

    with true <- Enum.all?(prepared, &match?({:ok, _}, &1)),
         values = Enum.map(prepared, &elem(&1, 1)),
         refs = Enum.flat_map(values, & &1.target_segment_refs),
         true <- length(refs) == MapSet.size(MapSet.new(refs)) do
      {:ok, values}
    else
      _ -> {:error, :invalid_prose_segments}
    end
  end

  def prepare(_chapter, _items), do: {:error, :invalid_prose_segments}

  @doc "重新解析实际源区间并生成各被修改 Draft 的完整正文。"
  def apply(chapter, items) do
    with {:ok, prepared} <- prepare(chapter, items) do
      drafts = Map.new(chapter.scenes, &{&1.draft_id, &1.content})

      result =
        prepared
        |> Enum.group_by(& &1.draft_id)
        |> Map.new(fn {draft_id, edits} ->
          original = Map.fetch!(drafts, draft_id)

          revised =
            edits
            |> Enum.sort_by(& &1.start, :desc)
            |> Enum.reduce(original, fn edit, text ->
              tail = edit.start + edit.length

              binary_part(text, 0, edit.start) <>
                edit.body <> binary_part(text, tail, byte_size(text) - tail)
            end)

          {draft_id, revised}
        end)

      {:ok, result}
    end
  end

  defp prepare_item(index, item) when is_map(item) do
    refs = field(item, :target_segment_refs)
    body = field(item, :body)

    with true <- is_list(refs) and refs != [] and Enum.all?(refs, &is_binary/1),
         true <- ProseText.present?(body),
         selected = Enum.map(refs, &Map.get(index, &1)),
         true <- Enum.all?(selected, &is_map/1),
         [first | _] <- selected,
         true <- Enum.all?(selected, &(&1.draft_id == first.draft_id)),
         true <- contiguous?(selected) do
      before = Enum.map_join(selected, & &1.text)

      {:ok,
       %{
         target_segment_refs: refs,
         body: body,
         before: before,
         scene_seq: first.scene_seq,
         draft_id: first.draft_id,
         start: first.draft_start,
         length: byte_size(before)
       }}
    else
      _ -> {:error, :invalid_prose_segments}
    end
  end

  defp prepare_item(_index, _item), do: {:error, :invalid_prose_segments}

  defp contiguous?(parts) do
    parts
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.all?(fn [left, right] ->
      left.draft_start + byte_size(left.text) == right.draft_start
    end)
  end

  defp source_parts(%{scenes: scenes, content: content}) do
    boundaries =
      content
      |> String.graphemes()
      |> Enum.chunk_every(@page_chars)
      |> Enum.scan(0, fn page, position -> position + IO.iodata_length(page) end)

    {groups, _position} =
      scenes
      |> ProseText.sections()
      |> Enum.with_index()
      |> Enum.map_reduce(0, fn {scene, index}, position ->
        separator =
          if index == 0 do
            []
          else
            [part(ProseText.separator(), position, nil, nil, nil)]
          end

        start = position + if(index == 0, do: 0, else: byte_size(ProseText.separator()))

        {pieces, _} =
          scene.content
          |> lines()
          |> Enum.flat_map(fn line ->
            line
            |> String.graphemes()
            |> Enum.chunk_every(@segment_chars)
            |> Enum.map(&Enum.join/1)
          end)
          |> Enum.map_reduce(0, fn text, local ->
            {part(text, start + local, scene.draft_id, scene.seq, local), local + byte_size(text)}
          end)

        {separator ++ pieces, start + byte_size(scene.content)}
      end)

    {parts, _} =
      groups
      |> List.flatten()
      |> Enum.flat_map(&split_at_pages(&1, boundaries))
      |> Enum.map_reduce(1, fn
        %{draft_id: nil} = piece, number ->
          {Map.put(piece, :ref, nil), number}

        piece, number ->
          {Map.put(piece, :ref, "s#{number}"), number + 1}
      end)

    parts
  end

  defp lines(text), do: Regex.scan(~r/[^\n]*\n|[^\n]+/u, text) |> List.flatten()

  defp part(text, start, draft_id, scene_seq, draft_start) do
    %{
      text: text,
      start: start,
      stop: start + byte_size(text),
      draft_id: draft_id,
      scene_seq: scene_seq,
      draft_start: draft_start
    }
  end

  defp split_at_pages(piece, boundaries) do
    inside = Enum.filter(boundaries, &(&1 > piece.start and &1 < piece.stop))

    [piece.start | inside ++ [piece.stop]]
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.map(fn [start, stop] ->
      offset = start - piece.start
      local = if piece.draft_id, do: piece.draft_start + offset

      part(
        binary_part(piece.text, offset, stop - start),
        start,
        piece.draft_id,
        piece.scene_seq,
        local
      )
    end)
  end

  defp field(map, key), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
end

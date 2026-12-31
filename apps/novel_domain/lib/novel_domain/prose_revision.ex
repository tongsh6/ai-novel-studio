defmodule NovelDomain.ProseRevision do
  @moduledoc """
  正式章节或独立候选正文的可编辑原文区间。引用仅在对应来源基线内有效；
  所有替换按原始字节坐标执行，正式正文不改变 Scene 归属。
  """

  alias NovelDomain.{ProseDocument, ProseText}

  @page_chars 6_000
  @segment_chars 1_200

  @doc "按正文 grapheme 偏移分页；只有完整供应的真实文本区间可选。"
  def page(%{content: content} = chapter, offset), do: page_source(chapter, content, offset)

  def page(body, offset) when is_binary(body),
    do: page_source(ProseDocument.from_text(body), body, offset)

  def page(_, _), do: {:error, :invalid_prose_offset}

  @doc "Locate a bounded actual suffix by the same grapheme budget as ordinary pages."
  def ending_offset(body) when is_binary(body), do: max(String.length(body) - @page_chars, 0)

  defp page_source(source, content, offset) when is_integer(offset) and offset >= 0 do
    total = String.length(content)

    if offset < total or (offset == 0 and total == 0) do
      left = byte_size(String.slice(content, 0, offset))
      slice = String.slice(content, offset, @page_chars)
      right = left + byte_size(slice)
      next = offset + String.length(slice)

      segments =
        for part <- source_parts(source),
            part.start < right and part.stop > left do
          start = max(part.start, left)
          stop = min(part.stop, right)
          full? = start == part.start and stop == part.stop

          %{
            ref: if(full?, do: part.ref),
            kind: part.kind,
            scene_seq: part.scene_seq,
            text: binary_part(part.text, start - part.start, stop - start)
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

  defp page_source(_, _, _), do: {:error, :invalid_prose_offset}

  @doc "把作者在一份原稿上划定的连续字节映射到现有可读段落，含同段中没有被选中的两端。"
  def selection(body, %{"start_byte" => start, "end_byte" => finish}) do
    parts = Enum.filter(source_parts(body), &(&1.start < finish and &1.stop > start))
    [first | _] = parts
    last = List.last(parts)

    marked =
      Map.new(parts, fn part ->
        a = max(part.start, start)
        {part.ref, binary_part(body, a, min(part.stop, finish) - a)}
      end)

    %{
      marked: marked,
      refs: Enum.map(parts, & &1.ref),
      prefix: binary_part(body, first.start, start - first.start),
      suffix: binary_part(body, finish, last.stop - finish)
    }
  end

  @doc "引用完整的正文段。分片、省略内容及换行都不能充当人物言行的原文。"
  def text_segments(source) do
    source |> source_parts() |> Enum.filter(&(&1.kind == "text" and is_binary(&1.ref)))
  end

  @doc "按来源顺序取实际区间，接点前的原文及跨接点区间不开放。"
  def references(source, from_byte \\ 0) do
    for %{ref: ref, start: start} <- source_parts(source),
        is_binary(ref) and start >= from_byte,
        do: ref
  end

  @doc "Expand an explicit whole-chapter rewrite to one full-source range per existing prose scene."
  def whole_chapter_items(%{scenes: scenes} = chapter, replacements) when is_list(replacements) do
    sources = ProseText.sections(scenes)
    expected = Enum.map(sources, &("scene:" <> &1.id))

    with true <- length(sources) > 1,
         true <-
           Enum.all?(replacements, fn
             %{"scene_ref" => ref, "body" => body} = replacement ->
               map_size(replacement) == 2 and is_binary(ref) and ProseText.present?(body)

             _ ->
               false
           end),
         refs = Enum.map(replacements, & &1["scene_ref"]),
         true <- Enum.sort(refs) == Enum.sort(expected) do
      bodies = Map.new(replacements, &{&1["scene_ref"], &1["body"]})

      source_refs =
        chapter
        |> source_parts()
        |> Enum.reject(&is_nil(&1.ref))
        |> Enum.group_by(& &1.source_id, & &1.ref)

      {:ok,
       Enum.map(sources, fn scene ->
         %{
           "operation" => "replace_range",
           "target_segment_refs" => Map.fetch!(source_refs, scene.draft_id),
           "body" => Map.fetch!(bodies, "scene:" <> scene.id)
         }
       end)}
    else
      _ -> {:error, :invalid_scene_replacements}
    end
  end

  def whole_chapter_items(_, _), do: {:error, :invalid_scene_replacements}

  @doc "核定各候选项的连续真实源区间；派生 before 和机器绑定。"
  def prepare(source, items) when is_list(items) and items != [] do
    index =
      source
      |> source_parts()
      |> Enum.reject(&is_nil(&1.ref))
      |> Map.new(&{&1.ref, &1})

    prepared = Enum.map(items, &prepare_item(index, &1, match?(%ProseDocument{}, source)))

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

  @doc "重新解析真实源区间；正式章返回被修改文档，独立候选返回修改后的原文。"
  def apply(body, items) when is_binary(body) do
    document = ProseDocument.from_text(body)

    with {:ok, prepared} <- prepare(document, items),
         {:ok, revised} <- ProseDocument.replace(document, prepared),
         true <- ProseText.present?(revised) || {:error, :empty_prose} do
      {:ok, ProseDocument.to_text(revised)}
    end
  end

  def apply(chapter, items) do
    with {:ok, prepared} <- prepare(chapter, items) do
      drafts = Map.new(chapter.scenes, &{&1.draft_id, &1.document})

      prepared
      |> Enum.group_by(& &1.source_id)
      |> Enum.reduce_while({:ok, %{}}, fn {draft_id, edits}, {:ok, changes} ->
        with {:ok, revised} <- ProseDocument.replace(Map.fetch!(drafts, draft_id), edits),
             true <- ProseText.present?(revised) || {:error, :empty_prose} do
          {:cont, {:ok, Map.put(changes, draft_id, revised)}}
        else
          error -> {:halt, error}
        end
      end)
    end
  end

  @doc "按稿件的接法追加到最后一个有正文的场。"
  def append(chapter, %{"body" => body} = payload) do
    scene = chapter.scenes |> ProseText.sections() |> List.last()

    existing_break =
      String.ends_with?(scene.content, ["\r", "\n"]) or String.starts_with?(body, ["\r", "\n"])

    # 已交付的历史追加稿没有接法字段，仍按该稿原有的段间分隔生效。
    separator =
      if payload["join"] == "paragraph" and existing_break, do: "", else: ProseText.separator()

    %{scene.draft_id => ProseDocument.append(scene.document, separator, body)}
  end

  @doc "按正式场序拼合应用修改后的实际章稿。"
  def preview(chapter, documents) do
    chapter.scenes
    |> Enum.map(fn scene ->
      case Map.fetch(documents, scene.draft_id) do
        {:ok, document} -> %{scene | content: ProseDocument.to_text(document)}
        :error -> scene
      end
    end)
    |> ProseText.join()
  end

  defp prepare_item(index, item, allow_empty) when is_map(item) do
    refs = field(item, :target_segment_refs)
    body = field(item, :body)
    operation = field(item, :operation)

    with true <- is_list(refs) and refs != [] and Enum.all?(refs, &is_binary/1),
         true <- is_binary(body),
         selected = Enum.map(refs, &Map.get(index, &1)),
         true <- Enum.all?(selected, &is_map/1),
         [first | _] <- selected,
         true <- Enum.all?(selected, &(&1.source_id == first.source_id)),
         true <- contiguous?(selected),
         before = Enum.map_join(selected, & &1.text),
         true <- ProseDocument.replacement_allowed?(operation, before, body),
         true <-
           allow_empty or ProseText.present?(body) or
             Enum.all?(selected, &(&1.kind == "line_break")) do
      {:ok,
       %{
         operation: operation,
         target_segment_refs: refs,
         body: body,
         before: before,
         scene_seq: first.scene_seq,
         source_id: first.source_id,
         start: first.source_start,
         length: byte_size(before)
       }}
    else
      _ -> {:error, :invalid_prose_segments}
    end
  end

  defp prepare_item(_index, _item, _allow_empty), do: {:error, :invalid_prose_segments}

  defp contiguous?(parts) do
    parts
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.all?(fn [left, right] ->
      left.source_start + byte_size(left.text) == right.source_start
    end)
  end

  @doc "Version-local formatting sites supplied only with the actual visible chapter page."
  def formatting_page(chapter, page) do
    left = byte_size(String.slice(chapter.content, 0, page.offset))
    right = byte_size(String.slice(chapter.content, 0, page.next_offset || page.total_chars))

    for site <- formatting_sites(chapter),
        site.chapter_offset >= left,
        site.chapter_offset + byte_size(site.before) <= right do
      before_size = site.chapter_offset - left
      after_start = site.chapter_offset + byte_size(site.before)

      %{
        boundary_id: site.boundary_id,
        byte_offset: site.chapter_offset,
        scene_seq: site.scene_seq,
        before: site.before,
        left: chapter.content |> binary_part(left, before_size) |> String.slice(-16..-1//1),
        right:
          chapter.content |> binary_part(after_start, right - after_start) |> String.slice(0, 16)
      }
    end
  end

  @doc "Only the model's explicit boundary and desired line count belong to a formatting plan."
  def formatting_changes?(changes) when is_list(changes) and changes != [] do
    Enum.all?(changes, fn
      %{"boundary_id" => id, "lines" => lines} = change ->
        map_size(change) == 2 and is_binary(id) and id != "" and lines in [0, 1, 2]

      _ ->
        false
    end) and
      length(changes) == MapSet.size(MapSet.new(changes, & &1["boundary_id"]))
  end

  def formatting_changes?(_), do: false

  @doc "Derive the actual changed documents and the complete same-source chapter preview."
  def format(chapter, changes) do
    index = Map.new(formatting_sites(chapter), &{&1.boundary_id, &1})

    with true <- formatting_changes?(changes) || {:error, :invalid_formatting_plan},
         true <-
           Enum.all?(changes, &Map.has_key?(index, &1["boundary_id"])) ||
             {:error, :invalid_formatting_plan} do
      selected =
        changes
        |> Enum.map(fn change ->
          Map.put(Map.fetch!(index, change["boundary_id"]), :lines, change["lines"])
        end)
        |> Enum.group_by(& &1.draft_id)

      result =
        Enum.reduce_while(chapter.scenes, {:ok, %{}}, fn scene, {:ok, documents} ->
          case Map.fetch(selected, scene.draft_id) do
            :error ->
              {:cont, {:ok, documents}}

            {:ok, sites} ->
              case ProseDocument.format_line_breaks(scene.document, sites) do
                {:ok, document} when document == scene.document -> {:cont, {:ok, documents}}
                {:ok, document} -> {:cont, {:ok, Map.put(documents, scene.draft_id, document)}}
                error -> {:halt, error}
              end
          end
        end)

      with {:ok, documents} <- result,
           true <- map_size(documents) > 0 || {:error, :formatting_no_change} do
        {:ok, %{documents: documents, preview: preview(chapter, documents)}}
      end
    end
  end

  defp formatting_sites(chapter) do
    {groups, _} =
      chapter.scenes
      |> ProseText.sections()
      |> Enum.with_index()
      |> Enum.map_reduce(0, fn {scene, index}, offset ->
        start = offset + if(index == 0, do: 0, else: byte_size(ProseText.separator()))

        sites =
          for {local, before} <- ProseDocument.line_break_sites(scene.document) do
            %{
              draft_id: scene.draft_id,
              scene_seq: scene.seq,
              start: local,
              before: before,
              chapter_offset: start + local
            }
          end

        {sites, start + byte_size(scene.content)}
      end)

    groups
    |> List.flatten()
    |> Enum.with_index(1)
    |> Enum.map(fn {site, number} -> Map.put(site, :boundary_id, "f#{number}") end)
  end

  defp source_parts(body) when is_binary(body),
    do: body |> ProseDocument.from_text() |> source_parts()

  defp source_parts(%ProseDocument{} = document),
    do: document |> text_parts(0, :body, nil) |> finalize_parts(ProseDocument.to_text(document))

  defp source_parts(%{scenes: scenes, content: content}) do
    {groups, _position} =
      scenes
      |> ProseText.sections()
      |> Enum.with_index()
      |> Enum.map_reduce(0, fn {scene, index}, position ->
        separator =
          if index == 0 do
            []
          else
            [part("scene_separator", ProseText.separator(), position, nil, nil, nil)]
          end

        start = position + if(index == 0, do: 0, else: byte_size(ProseText.separator()))

        pieces = text_parts(scene.document, start, scene.draft_id, scene.seq)
        {separator ++ pieces, start + byte_size(scene.content)}
      end)

    groups |> List.flatten() |> finalize_parts(content)
  end

  defp text_parts(document, start, source_id, scene_seq) do
    {pieces, _} =
      document
      |> ProseDocument.blocks()
      |> Enum.flat_map(fn block ->
        block.text
        |> String.graphemes()
        |> Enum.chunk_every(@segment_chars)
        |> Enum.map(&{block.kind, IO.iodata_to_binary(&1)})
      end)
      |> Enum.map_reduce(0, fn {kind, text}, local ->
        {part(kind, text, start + local, source_id, scene_seq, local), local + byte_size(text)}
      end)

    pieces
  end

  defp finalize_parts(pieces, content) do
    boundaries =
      content
      |> String.graphemes()
      |> Enum.chunk_every(@page_chars)
      |> Enum.scan(0, fn page, position -> position + IO.iodata_length(page) end)

    {parts, _} =
      pieces
      |> Enum.flat_map(&split_at_pages(&1, boundaries))
      |> Enum.map_reduce(%{"text" => 1, "line_break" => 1}, fn
        %{source_id: nil} = piece, counts ->
          {Map.put(piece, :ref, nil), counts}

        %{kind: kind} = piece, counts ->
          number = Map.fetch!(counts, kind)
          prefix = if kind == "text", do: "t", else: "b"

          {Map.put(piece, :ref, prefix <> Integer.to_string(number)),
           Map.put(counts, kind, number + 1)}
      end)

    parts
  end

  defp part(kind, text, start, source_id, scene_seq, source_start) do
    %{
      kind: kind,
      text: text,
      start: start,
      stop: start + byte_size(text),
      source_id: source_id,
      scene_seq: scene_seq,
      source_start: source_start
    }
  end

  defp split_at_pages(piece, boundaries) do
    inside = Enum.filter(boundaries, &(&1 > piece.start and &1 < piece.stop))

    [piece.start | inside ++ [piece.stop]]
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.map(fn [start, stop] ->
      offset = start - piece.start
      local = if piece.source_id, do: piece.source_start + offset

      part(
        piece.kind,
        binary_part(piece.text, offset, stop - start),
        start,
        piece.source_id,
        piece.scene_seq,
        local
      )
    end)
  end

  defp field(map, key), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))

  @doc "当前章实际正文、位置及结构版本，与读取和后台激活共用。"
  def material_version(chapter) do
    material =
      {chapter.base_hash, chapter.seq, Map.get(chapter, :chapter_seq_complete),
       Map.get(chapter, :slot_ref), Map.get(chapter, :volume_ref),
       Map.get(chapter, :scene_positions), chapter.title, chapter.summary,
       Map.get(chapter, :design_presence), Enum.map(chapter.scenes, &{&1.id, &1.seq})}

    :crypto.hash(:sha256, :erlang.term_to_binary(material, [:deterministic]))
    |> Base.encode16(case: :lower)
  end
end

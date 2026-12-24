defmodule NovelDomain.CharacterPassage do
  @moduledoc "创作伙伴选中的书中言行。核原段及称呼出处，不把语义整理变成正式身份。"
  alias NovelDomain.{AuthorLiteral, ProseRevision}
  @tool "record_character_passage"
  @facet "character_passages"
  def tool, do: @tool
  def facet, do: @facet

  def select(chapter, segment, anchor, name, event, origin) do
    parts = ProseRevision.text_segments(chapter)

    with true <- chapter.reachable,
         true <- String.trim(name) != "" and String.trim(event) != "",
         true <- String.contains?(anchor["text"], name),
         {part, index} <- supplied_part(parts, segment),
         {name_part, anchor_index} <- supplied_part(parts, anchor) do
      note = %{
        "tool" => @tool,
        "name" => name,
        "event" => event,
        "quote" => part.text,
        "chapter_id" => chapter.id,
        "source_hash" => chapter.source_hash,
        "segment_ref" => part.ref,
        "source_observation" => origin
      }

      if index == anchor_index do
        {:ok, note}
      else
        {:ok,
         Map.put(note, "context_basis", %{
           "anchor_offset" => anchor_index - index,
           "hash" => context_hash(chapter, part, name_part)
         })}
      end
    else
      _ -> {:error, :invalid_passage}
    end
  end

  defp supplied_part(parts, %{"ref" => ref, "text" => text}) do
    Enum.find(Enum.with_index(parts), fn {part, _} -> part.ref == ref and part.text == text end)
  end

  @doc "同一章更新后，仅在原段和必要上下文都仍完整、且能唯一定位时重用选段。"
  def project(chapter, notes) do
    for %{state: :active, passage: passage} <- adjudicate(chapter, notes), do: passage
  end

  @doc "同一实际言行的人工纠正优先于自动整理；不把否定解释为另一个人物。"
  def adjudicate(%{reachable: true} = chapter, notes) do
    parts = ProseRevision.text_segments(chapter)
    indexed = Enum.with_index(parts)
    by_ref = Map.new(indexed, fn {part, i} -> {part.ref, {part, i}} end)
    by_text = Enum.group_by(indexed, fn {part, _} -> part.text end)

    located =
      for receipt <- notes,
          note <- attribution_effects(receipt),
          {part, anchor} <- [locate(chapter, note, parts, by_ref, by_text)] do
        {present(chapter, note, part, anchor), note,
         %{segment_ref: part.ref, name_ref: anchor.ref}}
      end

    groups = Enum.group_by(located, fn {passage, _, _} -> passage["ref"] end)

    located
    |> Enum.uniq_by(fn {passage, _, _} -> passage["ref"] end)
    |> Enum.map(fn {current, _, _} ->
      entries = Map.fetch!(groups, current["ref"])

      {passage, basis, location} =
        Enum.find(entries, fn {_, note, _} -> is_map(note["author_source"]) end) ||
          Enum.find(entries, fn {_, note, _} -> note["operation"] == "retract" end) ||
          hd(entries)

      state = if basis["operation"] == "retract", do: :rejected, else: :active
      %{state: state, passage: passage, basis: basis, location: location}
    end)
  end

  def adjudicate(_, _), do: []

  # 一次替换只有一个真实回执；读取时投影旧归属的否定和作者确认的新归属。
  # 两端都沿用原段和原语境，而非用新名字伪造正文中的名称出处。
  defp attribution_effects(
         %{"operation" => "replace", "replacement_name" => replacement} = receipt
       ) do
    old = receipt |> Map.delete("replacement_name") |> Map.put("operation", "retract")
    new = old |> Map.put("operation", "restore") |> Map.put("attributed_name", replacement)
    [old, new]
  end

  defp attribution_effects(note), do: [note]

  defp locate(
         chapter,
         %{"source_hash" => hash, "segment_ref" => ref, "quote" => quote} = note,
         parts,
         by_ref,
         by_text
       ) do
    candidates =
      if chapter.source_hash == hash do
        case by_ref[ref] do
          {%{text: ^quote}, _} = item -> [item]
          _ -> []
        end
      else
        Map.get(by_text, quote, [])
      end

    entries =
      for {part, index} <- candidates,
          {:ok, anchor} <- [valid_anchor(chapter, note, parts, part, index)],
          do: {part, anchor}

    case entries do
      [entry] -> entry
      _ -> nil
    end
  end

  defp valid_anchor(
         chapter,
         %{"context_basis" => %{"anchor_offset" => offset, "hash" => hash}, "name" => name},
         parts,
         part,
         index
       ) do
    anchor_index = index + offset

    with true <- anchor_index >= 0,
         %{text: text} = anchor <- Enum.at(parts, anchor_index),
         true <- String.contains?(text, name),
         true <- context_hash(chapter, part, anchor) == hash do
      {:ok, anchor}
    else
      _ -> :invalid
    end
  end

  defp valid_anchor(_, %{"name" => name}, _, part, _) do
    if String.contains?(part.text, name), do: {:ok, part}, else: :invalid
  end

  defp context_hash(chapter, part, anchor) do
    first = min(part.start, anchor.start)
    last = max(part.stop, anchor.stop)
    AuthorLiteral.hash(binary_part(chapter.content, first, last - first))
  end

  defp present(chapter, note, part, anchor) do
    name = Map.get(note, "attributed_name", note["name"])
    prior = binary_part(chapter.content, 0, part.start)
    id = AuthorLiteral.hash(:erlang.term_to_binary({chapter.id, part.ref, name, part.text}))

    result = %{
      "ref" => "character_passage:" <> id,
      "name" => name,
      "event" =>
        if(name != note["name"] and note["author_source"],
          do: note["correction"],
          else: note["event"]
        ),
      "quote" => part.text,
      "chapter_id" => chapter.id,
      "title" => chapter.title,
      "position_label" => chapter.position_label,
      "source_hash" => chapter.source_hash,
      "quote_ordinal" => length(:binary.matches(prior, part.text))
    }

    result =
      if name != note["name"], do: Map.put(result, "source_name", note["name"]), else: result

    result =
      if note["author_source"] && note["operation"] != "retract",
        do: Map.put(result, "author_correction", note["correction"]),
        else: result

    if part.ref == anchor.ref, do: result, else: Map.put(result, "anchor_quote", anchor.text)
  end
end

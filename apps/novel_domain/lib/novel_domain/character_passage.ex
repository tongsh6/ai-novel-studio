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

  @doc "基于已核当前归属，只为存在独立 AI 概括的一处生成更正回执，不修改归属或作者纠正。"
  def correct_summary(
        %{
          state: :active,
          passage: %{"summary_editable" => true} = passage,
          basis: basis,
          location: location
        },
        event,
        origin
      )
      when is_binary(event) and is_binary(origin) do
    if String.trim(event) != "" and event != passage["event"] do
      receipt =
        basis
        |> Map.take(~w(tool name quote chapter_id context_basis attributed_name))
        |> Map.merge(%{
          "operation" => "correct_summary",
          "event" => event,
          "source_hash" => passage["source_hash"],
          "segment_ref" => location.segment_ref,
          "source_observation" => origin,
          "summary_target_ref" => passage["ref"]
        })

      {:ok, receipt}
    else
      {:error, :invalid_passage}
    end
  end

  def correct_summary(_, _, _), do: {:error, :invalid_passage}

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

      editable = state == :active and passage["event_source"] == "ai"

      # 概括更正不参加归属裁决。仅在同一有效归属的 event 仍是独立 AI 概括时，
      # 最新已提交更正优于迟到选段；作者原话或已撤归属不能被其覆盖。
      passage =
        if editable do
          case Enum.find(entries, fn {_, note, _} -> note["operation"] == "correct_summary" end) do
            {corrected, _, _} -> Map.put(passage, "event", corrected["event"])
            nil -> passage
          end
        else
          passage
        end

      %{
        state: state,
        passage: Map.put(passage, "summary_editable", editable),
        basis: basis,
        location: location
      }
    end)
  end

  def adjudicate(_, _), do: []

  @doc "同一归属链的有效操作，与当前完整章的裁决结果一起计算，不能用搜索过滤结果授权。"
  def author_operations(%{state: :active}, _), do: ~w(retract replace)

  def author_operations(%{state: :rejected} = record, records) do
    related_active? =
      Enum.any?(records, fn other ->
        other.state == :active and other.location == record.location and
          other.passage["chapter_id"] == record.passage["chapter_id"] and
          other.basis["name"] == record.basis["name"] and
          other.passage["ref"] != record.passage["ref"]
      end)

    if(is_nil(record.basis["author_source"]), do: ["retract"], else: []) ++
      if related_active?, do: [], else: ~w(replace restore)
  end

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

    author_event = name != note["name"] and is_map(note["author_source"])

    result = %{
      "ref" => "character_passage:" <> id,
      "name" => name,
      "event" => if(author_event, do: note["correction"], else: note["event"]),
      "event_source" => if(author_event, do: "author", else: "ai"),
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

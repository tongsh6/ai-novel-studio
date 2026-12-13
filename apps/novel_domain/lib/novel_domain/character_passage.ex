defmodule NovelDomain.CharacterPassage do
  @moduledoc "创作伙伴选中的书中言行。姓名只定位原文，不能为人物授权或推断正式身份。"
  alias NovelDomain.{AuthorLiteral, ProseRevision}
  @tool "record_character_passage"
  @facet "character_passages"
  def tool, do: @tool
  def facet, do: @facet

  def select(chapter, segment, name, event, origin) do
    with true <- chapter.reachable,
         true <- String.trim(name) != "" and String.trim(event) != "",
         true <- String.contains?(segment["text"], name),
         %{text: text, ref: ref} <-
           Enum.find(ProseRevision.text_segments(chapter), &(&1.ref == segment["ref"])),
         true <- text == segment["text"] do
      {:ok,
       %{
         "tool" => @tool,
         "name" => name,
         "event" => event,
         "quote" => text,
         "chapter_id" => chapter.id,
         "source_hash" => chapter.source_hash,
         "segment_ref" => ref,
         "source_observation" => origin
       }}
    else
      _ -> {:error, :invalid_passage}
    end
  end

  @doc "同一章更新后，仅在原段仍完整、且能唯一定位时重用选段。"
  def project(%{reachable: true} = chapter, notes) do
    parts = ProseRevision.text_segments(chapter)
    by_ref = Map.new(parts, &{&1.ref, &1})
    by_text = Enum.group_by(parts, & &1.text)

    for note <- notes, part = locate(chapter, note, by_ref, by_text) do
      present(chapter, note, part)
    end
  end

  def project(_, _), do: []

  defp locate(
         %{source_hash: hash},
         %{"source_hash" => hash, "segment_ref" => ref, "quote" => quote},
         by_ref,
         _
       ) do
    case by_ref[ref] do
      %{text: ^quote} = part -> part
      _ -> nil
    end
  end

  defp locate(_, note, _, by_text) do
    case by_text[note["quote"]] do
      [part] -> part
      _ -> nil
    end
  end

  defp present(chapter, note, part) do
    name = note["name"]
    prior = binary_part(chapter.content, 0, part.start)
    id = AuthorLiteral.hash(:erlang.term_to_binary({chapter.id, part.ref, name, part.text}))

    %{
      "ref" => "character_passage:" <> id,
      "name" => name,
      "event" => note["event"],
      "quote" => part.text,
      "chapter_id" => chapter.id,
      "title" => chapter.title,
      "position_label" => chapter.position_label,
      "source_hash" => chapter.source_hash,
      "ordinal" => length(:binary.matches(prior, name))
    }
  end
end

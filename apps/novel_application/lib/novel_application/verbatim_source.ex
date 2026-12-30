defmodule NovelApplication.VerbatimSource do
  @moduledoc """
  原文交付的短引用投影。只从实际请求已提交的作者原话生成；不推断作者意图。
  引用按作品、会话、目标与原文绑定，无独立存储。
  """
  alias NovelApplication.{AuthorInput, MaterialPage}
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorSelection

  @doc "Separate eligible present instructions and complete content sources."
  def catalog(%RequestIR{run: run} = request, answers) do
    sources =
      for {ref, {input, row}} <- AuthorInput.committed_sources(request),
          key = short("S", {run.work_id, run.session_id, run[:goal], ref, row.id, input.text}),
          into: %{} do
        {key, %{input: input, row: row}}
      end

    requests =
      for {key, %{row: row, input: input}} <- sources,
          is_map(run[:goal]),
          AuthorInput.for_goal?(row.content, run, answers),
          is_nil(row.content["candidate_ref"]),
          into: %{},
          do: {short("R", key), %{key: key, input: input}}

    %{requests: requests, sources: sources}
  end

  def catalog(_, _), do: %{requests: %{}, sources: %{}}

  @doc "Resolve explicit request and content independently; omission is allowed only for one source."
  def resolve(%{requests: requests, sources: sources}, request_ref, source_ref) do
    source_ref =
      if is_nil(source_ref) and map_size(sources) == 1,
        do: hd(Map.keys(sources)),
        else: source_ref

    with %{key: instruction_key, input: instruction} <- Map.get(requests, request_ref),
         source when is_map(source) <- Map.get(sources, source_ref) do
      {:ok, Map.put(source, :parts, parts(source_ref, source.input.text)), instruction,
       source_ref != instruction_key}
    else
      _ -> {:error, :author_source_required}
    end
  end

  @doc "Return only real short part references; the source already appears in the actual request."
  def parts(key, text) do
    for {{start, length}, index} <- Enum.with_index(AuthorSelection.line_spans(text), 1),
        original = binary_part(text, start, length),
        String.trim(original) != "",
        into: %{} do
      {key <> "P" <> Integer.to_string(index),
       %{range: [start, start + length], label: preview(original)}}
    end
  end

  @doc "Translate a model-visible selector to the existing exact original byte selection."
  def selector(%{input: %{text: text}, parts: parts}, selection, whole?) do
    with {:ok, internal} <- translate(parts, selection, whole?),
         {:ok, _, _} <- AuthorSelection.select(text, internal, []) do
      {:ok, internal}
    end
  end

  defp translate(parts, %{"ref" => ref} = selected, _) when map_size(selected) == 1 do
    case Map.get(parts, ref) do
      %{range: range} -> {:ok, %{"byte_range" => range}}
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp translate(parts, %{"ref" => ref, "end_ref" => last} = selected, _)
       when map_size(selected) == 2 do
    with %{range: [start, first_end]} <- Map.get(parts, ref),
         %{range: [last_start, finish]} <- Map.get(parts, last),
         true <- last_start >= first_end do
      {:ok, %{"byte_range" => [start, finish]}}
    else
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp translate(_, %{"quote" => quote} = selected, _)
       when map_size(selected) == 1 and is_binary(quote) and quote != "",
       do: {:ok, selected}

  defp translate(_, %{"whole" => true} = selected, true) when map_size(selected) == 1,
    do: {:ok, selected}

  defp translate(_, _, _), do: {:error, :invalid_author_selection}

  @doc "Bounded actual matching positions and neighboring original text; never pick one arbitrarily."
  def matches(key, text, quote) do
    spans = AuthorSelection.quote_spans(text, quote, 13)

    if length(spans) > 1 do
      matches =
        for {start, length} <- Enum.take(spans, 12), into: %{} do
          finish = start + length

          before =
            binary_part(text, 0, start) |> String.graphemes() |> Enum.take(-24) |> Enum.join()

          following = binary_part(text, finish, byte_size(text) - finish) |> String.slice(0, 24)

          {short(key <> "Q", {quote, start, finish}),
           %{range: [start, finish], label: (before || "") <> quote <> following}}
        end

      %{matches: matches, truncated: length(spans) > 12}
    else
      %{matches: %{}, truncated: false}
    end
  end

  defp short(prefix, value), do: prefix <> String.slice(MaterialPage.version(value), 0, 12)

  defp preview(text) do
    if String.length(text) <= 48,
      do: text,
      else: String.slice(text, 0, 32) <> "…" <> String.slice(text, -12, 12)
  end
end

defmodule NovelCommon.ProseEvidence do
  @moduledoc """
  Mechanical prose evidence coordinates shared by form recall, deterministic
  validators and the native quality receiver. This does not judge literary quality.
  Sentence indices count nonblank segments of the supplied source, split on the
  existing Chinese sentence punctuation, ASCII !/? and line boundaries.
  Offsets are UTF-8 bytes in the unchanged source, end-exclusive.
  """

  @sentence_pattern ~r/[^。！？!?\r\n]+[。！？!?]*/u

  def sentences(text) when is_binary(text) do
    @sentence_pattern
    |> Regex.scan(text, return: :index)
    |> Enum.map(fn [{offset, length}] ->
      raw = binary_part(text, offset, length)
      trimmed = String.trim(raw)
      start = offset + byte_size(raw) - byte_size(String.trim_leading(raw))
      %{text: trimmed, start_offset: start, end_offset: start + byte_size(trimmed)}
    end)
    |> Enum.reject(&(&1.text == ""))
    |> Enum.with_index(1)
    |> Enum.map(fn {sentence, index} -> Map.put(sentence, :sentence_index, index) end)
  end

  def sentences(_text), do: []

  def index(text), do: Map.new(sentences(text), &{&1.sentence_index, &1})

  @doc "Resolve model quotes against the supplied source; coordinates are application-owned."
  def resolve_finding(finding, text, index, candidates)
      when is_map(finding) and is_binary(text) do
    form_ref = finding["form_candidate_ref"]

    with false <- Map.has_key?(finding, "candidate_id"),
         {:ok, bounds} <- quote_bounds(form_ref, candidates, text, index),
         {:ok, spans} <- resolve_quotes(finding["evidence_spans"], text, index, bounds) do
      resolved = finding |> Map.delete("form_candidate_ref") |> Map.put("evidence_spans", spans)

      resolved =
        if is_nil(form_ref), do: resolved, else: Map.put(resolved, "candidate_id", form_ref)

      case bind_finding(resolved, text, index, candidates) do
        {:ok, bound} -> {:ok, bound}
        {:error, _} -> {:error, [:invalid_bound_evidence]}
      end
    else
      {:error, defects} when is_list(defects) -> {:error, defects}
      _ -> {:error, [:invalid_form_candidate_ref]}
    end
  end

  def resolve_finding(_finding, _text, _index, _candidates),
    do: {:error, [:invalid_quality_evidence]}

  defp quote_bounds(nil, _candidates, text, _index), do: {:ok, [{0, byte_size(text)}]}

  defp quote_bounds(ref, candidates, text, index) when is_binary(ref) and is_list(candidates) do
    case candidate_bounds(ref, candidates, text, index) do
      {:ok, spans} -> {:ok, Enum.map(spans, &{&1["start_offset"], &1["end_offset"]})}
      _ -> :error
    end
  end

  defp quote_bounds(_ref, _candidates, _text, _index), do: :error

  defp resolve_quotes([_ | _] = quotes, text, index, bounds) do
    sentences = index |> Map.values() |> Enum.sort_by(& &1.sentence_index)

    {spans, defects} =
      Enum.reduce(quotes, {[], []}, fn quote, {spans, defects} ->
        case resolve_quote(quote, text, sentences, bounds) do
          {:ok, span} -> {[span | spans], defects}
          :error -> {spans, [:unresolved_quote | defects]}
        end
      end)

    if defects == [], do: {:ok, Enum.reverse(spans)}, else: {:error, defects}
  end

  defp resolve_quotes(_quotes, _text, _index, _bounds),
    do: {:error, [:missing_quote]}

  defp resolve_quote(%{"text" => quote} = input, text, sentences, bounds)
       when map_size(input) == 1 and is_binary(quote) and quote != "" do
    with false <- String.trim(quote) == "",
         {:ok, start} <- locate_quote(text, quote, bounds),
         %{} = span <- span_at(text, sentences, start, byte_size(quote)) do
      {:ok, Map.delete(span, "location")}
    else
      _ -> :error
    end
  end

  defp resolve_quote(_input, _text, _sentences, _bounds), do: :error

  # Search only the eligible intervals. A unique byte match outside a supplied form
  # candidate cannot lend that candidate's identity; overlapping occurrences are ambiguous.
  defp locate_quote(text, quote, bounds) do
    bounds
    |> Enum.reduce_while(nil, fn interval, found ->
      case interval_match(text, quote, interval) do
        :nomatch -> {:cont, found}
        {:ok, start} when is_nil(found) or found == start -> {:cont, start}
        _ -> {:halt, :ambiguous}
      end
    end)
    |> case do
      start when is_integer(start) -> {:ok, start}
      _ -> :error
    end
  end

  defp interval_match(text, quote, {from, to}) do
    case :binary.match(text, quote, scope: {from, to - from}) do
      :nomatch ->
        :nomatch

      {start, _} ->
        if :binary.match(text, quote, scope: {start + 1, to - start - 1}) == :nomatch,
          do: {:ok, start},
          else: :ambiguous
    end
  end

  @doc "Revalidate application-owned coordinates against the exact source and form-candidate bounds."
  def bind_finding(finding, text, index, candidates) when is_map(finding) do
    with {:ok, spans} <- bind_spans(finding["evidence_spans"], text, index),
         true <- candidate_matches?(finding["candidate_id"], spans, candidates, text, index) do
      {:ok, Map.put(finding, "evidence_spans", spans)}
    else
      _ -> {:error, :invalid_quality_evidence}
    end
  end

  def bind_finding(_finding, _text, _index, _candidates), do: {:error, :invalid_quality_evidence}

  defp bind_spans([_ | _] = spans, text, index) when is_binary(text) do
    spans
    |> Enum.reduce_while({:ok, []}, fn span, {:ok, acc} ->
      case bind_span(span, text, index) do
        {:ok, bound} -> {:cont, {:ok, [bound | acc]}}
        :error -> {:halt, :error}
      end
    end)
    |> case do
      {:ok, reversed} -> {:ok, Enum.reverse(reversed)}
      :error -> :error
    end
  end

  defp bind_spans(_spans, _text, _index), do: :error

  defp bind_span(
         %{"text" => quote, "sentence_start" => first, "sentence_end" => last} = span,
         text,
         index
       )
       when is_binary(quote) and quote != "" and is_integer(first) and is_integer(last) and
              first <= last do
    with false <- String.trim(quote) == "",
         %{start_offset: from, end_offset: first_end} <- Map.get(index, first),
         %{start_offset: last_start, end_offset: to} <- Map.get(index, last),
         {:ok, start} <- quote_offset(span, text, quote, from, to),
         finish = start + byte_size(quote),
         true <- start < first_end and finish > last_start do
      {:ok, Map.merge(span, %{"start_offset" => start, "end_offset" => finish})}
    else
      _ -> :error
    end
  end

  defp bind_span(_span, _text, _index), do: :error

  defp quote_offset(span, text, quote, from, to) do
    size = byte_size(quote)

    case {Map.fetch(span, "start_offset"), Map.fetch(span, "end_offset")} do
      {{:ok, start}, {:ok, finish}} when is_integer(start) and is_integer(finish) ->
        if start >= from and finish <= to and finish == start + size and
             binary_part(text, start, size) == quote, do: {:ok, start}, else: :error

      {:error, :error} ->
        unique_offset(text, quote, from, to)

      _ ->
        :error
    end
  end

  defp unique_offset(text, quote, from, to), do: locate_quote(text, quote, [{from, to}])

  defp candidate_matches?(nil, _spans, _candidates, _text, _index), do: true

  # An evaluator may narrow a recalled run to the sentences that actually
  # constitute a finding, but cannot borrow that candidate's identity for other text.
  defp candidate_matches?(id, spans, candidates, text, index) when is_list(candidates) do
    case candidate_bounds(id, candidates, text, index) do
      {:ok, bounds} -> Enum.all?(spans, &inside_bounds?(&1, bounds))
      _ -> false
    end
  end

  defp candidate_matches?(_id, _spans, _candidates, _text, _index), do: false

  defp candidate_bounds(id, candidates, text, index) do
    with [%{"evidence_spans" => expected}] <- Enum.filter(candidates, &(&1["candidate_id"] == id)),
         {:ok, bounds} <- bind_spans(expected, text, index) do
      {:ok, bounds}
    else
      _ -> :error
    end
  end

  defp inside_bounds?(span, bounds) do
    Enum.any?(bounds, fn bound ->
      span["start_offset"] >= bound["start_offset"] and span["end_offset"] <= bound["end_offset"]
    end)
  end

  defp location(first, first), do: "正文第 #{first} 句"
  defp location(first, last), do: "正文第 #{first}–#{last} 句"

  @doc "Locate an application-owned exact byte interval on the same sentence index."
  def span_at(text, sentences, start, size) when is_integer(start) and start >= 0 and size > 0 do
    finish = start + size
    touched = Enum.filter(sentences, &(&1.start_offset < finish and &1.end_offset > start))

    case touched do
      [] ->
        nil

      [first | _] ->
        last = List.last(touched)

        %{
          "text" => binary_part(text, start, size),
          "sentence_start" => first.sentence_index,
          "sentence_end" => last.sentence_index,
          "location" => location(first.sentence_index, last.sentence_index),
          "start_offset" => start,
          "end_offset" => finish
        }
    end
  end
end

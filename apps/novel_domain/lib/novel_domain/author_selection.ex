defmodule NovelDomain.AuthorSelection do
  @moduledoc "在作者原文中定位连续片段，统一候选登记和作品决定的字节语义。"
  @doc "按原句取一项决定。整条或整行收录属于作者原稿登记。"
  def excerpt(text, selector)
      when is_map_key(selector, "quote") or is_map_key(selector, "byte_range"),
      do: select(text, selector, [])

  def excerpt(_, _), do: {:error, :invalid_author_selection}

  @doc "从实际原文选择连续字节，返回原句和可重核的半开区间。"
  def select(text, selector, path) do
    with {:ok, {start, length}} <- span(text, selector),
         value <- binary_part(text, start, length),
         true <- String.valid?(value) and String.trim(value) != "" do
      {:ok, value, %{"path" => path, "start_byte" => start, "end_byte" => start + length}}
    else
      {:error, :ambiguous_author_selection} -> {:error, {:ambiguous_author_selection, path}}
      _ -> {:error, :invalid_author_selection}
    end
  end

  @doc "Physical original line spans, including their actual delimiters."
  def line_spans(text) do
    Regex.scan(~r/[^\r\n]*(?:\r\n|\r|\n|$)/, text, return: :index)
    |> Enum.map(&hd/1)
    |> Enum.reject(fn {_, length} -> length == 0 end)
  end

  @doc "Retrieve bounded exact matches, including overlapping occurrences, for caller-side disambiguation."
  def quote_spans(text, quote, limit)
      when is_binary(quote) and quote != "" and is_integer(limit) and limit > 0 do
    Stream.unfold(0, fn offset ->
      case occurrence(text, quote, offset, 1) do
        {:ok, {start, _} = match} -> {match, start + 1}
        _ -> nil
      end
    end)
    |> Enum.take(limit)
  end

  def quote_spans(_, _, _), do: []

  defp span(text, %{"whole" => true} = selector) when map_size(selector) == 1,
    do: {:ok, {0, byte_size(text)}}

  defp span(text, %{"lines" => [first, last]} = selector)
       when map_size(selector) == 1 and is_integer(first) and is_integer(last) and first > 0 and
              last >= first do
    # Keep line terminators, including CRLF, blank lines and a final line
    # without a terminator. Regex offsets are byte coordinates.
    lines = line_spans(text)

    with {start, _} <- Enum.at(lines, first - 1),
         {finish, length} <- Enum.at(lines, last - 1) do
      {:ok, {start, finish + length - start}}
    else
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp span(text, %{"quote" => quote} = selector)
       when map_size(selector) == 1 and is_binary(quote) and quote != "" do
    with {:ok, {start, _}} = found <- occurrence(text, quote, 0, 1) do
      case occurrence(text, quote, start + 1, 1) do
        {:ok, _} -> {:error, :ambiguous_author_selection}
        _ -> found
      end
    end
  end

  defp span(text, %{"quote" => quote, "occurrence" => n} = selector)
       when map_size(selector) == 2 and is_binary(quote) and quote != "" and is_integer(n) and
              n > 0,
       do: occurrence(text, quote, 0, n)

  defp span(text, %{"byte_range" => [start, finish]} = selector)
       when map_size(selector) == 1 and is_integer(start) and is_integer(finish) and
              start >= 0 and finish > start and finish <= byte_size(text),
       do: {:ok, {start, finish - start}}

  defp span(_, _), do: {:error, :invalid_author_selection}

  # 从命中起点的下一字节继续，连续重复的引文也可能重叠。
  defp occurrence(text, quote, offset, n) do
    case :binary.match(text, quote, scope: {offset, byte_size(text) - offset}) do
      :nomatch -> {:error, :invalid_author_selection}
      match when n == 1 -> {:ok, match}
      {start, _} -> occurrence(text, quote, start + 1, n - 1)
    end
  end
end

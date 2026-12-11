defmodule NovelDomain.ProseDocument do
  @moduledoc """
  Lossless document value for actual prose content and explicit line boundaries.
  A Draft owns this value; storage and display are separate encodings.
  Literary meaning and the containing Scene stay independent.
  """
  defstruct blocks: []
  @opaque t :: %__MODULE__{blocks: [map()]}
  @operations ~w(replace_text replace_range)
  @schema_version "prose-document/v1"

  def operations, do: @operations

  @doc "Import actual CRLF/CR/LF and original text bytes without inferring literary structure."
  def from_text(text) when is_binary(text) do
    blocks =
      Regex.scan(~r/(?:\r\n|\r|\n)+|[^\r\n]+/u, text)
      |> Enum.map(fn [bytes] ->
        %{kind: if(line_break?(bytes), do: "line_break", else: "text"), text: bytes}
      end)

    %__MODULE__{blocks: blocks}
  end

  def blocks(%__MODULE__{blocks: blocks}), do: blocks
  def to_text(%__MODULE__{blocks: blocks}), do: text(blocks)

  @doc "The single persisted structure, independent of JSON transport."
  def to_data(%__MODULE__{blocks: blocks}) do
    %{
      "schema_version" => @schema_version,
      "blocks" => Enum.map(blocks, &%{"kind" => &1.kind, "text" => &1.text})
    }
  end

  @doc "Load the stored blocks as a document; do not infer structure from rendered prose."
  def from_data(%{"schema_version" => @schema_version, "blocks" => blocks} = data)
      when is_list(blocks) and map_size(data) == 2 do
    if Enum.all?(blocks, &valid_data_block?/1) and
         Enum.all?(Enum.chunk_every(blocks, 2, 1, :discard), fn [a, b] ->
           a["kind"] != b["kind"]
         end) do
      {:ok, %__MODULE__{blocks: Enum.map(blocks, &%{kind: &1["kind"], text: &1["text"]})}}
    else
      :error
    end
  end

  def from_data(_), do: :error

  @doc "Append explicit separator and incoming prose to the existing document value."
  def append(%__MODULE__{} = document, separator, body)
      when is_binary(separator) and is_binary(body) do
    %__MODULE__{
      blocks:
        merge_adjacent(document.blocks ++ from_text(separator).blocks ++ from_text(body).blocks)
    }
  end

  defp valid_data_block?(%{"kind" => kind, "text" => bytes} = block)
       when is_binary(bytes) and bytes != "" and map_size(block) == 2 do
    String.valid?(bytes) and
      case kind do
        "text" -> not line_break?(bytes)
        "line_break" -> Regex.match?(~r/\A[\r\n]+\z/, bytes)
        _ -> false
      end
  end

  defp valid_data_block?(_), do: false

  @doc "A text edit cannot select or introduce an explicit line boundary."
  def replacement_allowed?("replace_text", before, body)
      when is_binary(before) and is_binary(body),
      do: body != "" and String.valid?(body) and not line_break?(before) and not line_break?(body)

  def replacement_allowed?("replace_range", before, body)
      when is_binary(before) and is_binary(body),
      do: String.valid?(body)

  def replacement_allowed?(_, _, _), do: false

  @doc "Apply disjoint, original-source byte ranges; each edit retains its explicit operation."
  def replace(%__MODULE__{} = document, edits) do
    edits
    |> Enum.sort_by(& &1.start, :desc)
    |> Enum.reduce_while({:ok, document.blocks}, fn edit, {:ok, blocks} ->
      {prefix, rest} = split(blocks, edit.start)
      {selected, suffix} = split(rest, edit.length)
      before = text(selected)

      if before == edit.before and replacement_allowed?(edit.operation, before, edit.body) do
        {:cont, {:ok, prefix ++ from_text(edit.body).blocks ++ suffix}}
      else
        {:halt, {:error, :invalid_prose_segments}}
      end
    end)
    |> case do
      {:ok, blocks} -> {:ok, %__MODULE__{blocks: merge_adjacent(blocks)}}
      error -> error
    end
  end

  @doc "Actual existing break runs and permitted new sentence-end insertion sites."
  def line_break_sites(%__MODULE__{blocks: blocks}) do
    {groups, _} =
      Enum.map_reduce(blocks, 0, fn block, offset ->
        sites =
          case block.kind do
            "line_break" ->
              [{offset, block.text}]

            "text" ->
              # A sentence-end punctuation boundary includes its closing quotes.
              # Do not split a Unicode grapheme, or infer a literary paragraph.
              grapheme_ends =
                block.text
                |> String.graphemes()
                |> Enum.scan(0, fn g, n -> n + byte_size(g) end)
                |> MapSet.new()

              Regex.scan(~r/(?:[。！？!?]+|\.{1,3}(?=$|[\s"'”’」』）】》])|…+)[”’」』）】》"']*/u, block.text,
                return: :index
              )
              |> Enum.flat_map(fn [{start, size}] ->
                stop = start + size
                if MapSet.member?(grapheme_ends, stop), do: [{offset + stop, ""}], else: []
              end)
          end

        {sites, offset + byte_size(block.text)}
      end)

    # An existing break at the end of a sentence owns that location.
    groups |> List.flatten() |> Map.new() |> Enum.sort_by(&elem(&1, 0))
  end

  @doc "Apply only actual selected line-break sites; keep all other original bytes."
  def format_line_breaks(%__MODULE__{} = document, sites) do
    edits =
      Enum.map(sites, fn %{start: start, before: before, lines: lines} ->
        endings = Regex.scan(~r/\r\n|\r|\n/, before) |> Enum.map(&hd/1)
        ending = List.last(endings) || "\n"

        body =
          endings
          |> Enum.take(lines)
          |> Kernel.++(List.duplicate(ending, max(lines - length(endings), 0)))
          |> IO.iodata_to_binary()

        %{
          operation: "replace_range",
          start: start,
          length: byte_size(before),
          before: before,
          body: body
        }
      end)
      |> Enum.reject(&(&1.before == &1.body))

    with {:ok, revised} <- replace(document, edits),
         true <- non_break_text(document) == non_break_text(revised) do
      {:ok, revised}
    else
      _ -> {:error, :invalid_formatting_plan}
    end
  end

  defp non_break_text(document) do
    document.blocks
    |> Enum.filter(&(&1.kind == "text"))
    |> Enum.map_join(& &1.text)
  end

  defp line_break?(text), do: String.contains?(text, ["\r", "\n"])
  defp text(blocks), do: Enum.map_join(blocks, & &1.text)

  defp split(blocks, 0), do: {[], blocks}

  defp split([block | rest], bytes) when bytes >= byte_size(block.text) do
    {head, tail} = split(rest, bytes - byte_size(block.text))
    {[block | head], tail}
  end

  defp split([block | rest], bytes) do
    {[%{block | text: binary_part(block.text, 0, bytes)}],
     [%{block | text: binary_part(block.text, bytes, byte_size(block.text) - bytes)} | rest]}
  end

  defp merge_adjacent(blocks) do
    blocks
    |> Enum.reduce([], fn
      %{kind: kind, text: current}, [%{kind: kind, text: previous} = block | rest] ->
        [%{block | text: previous <> current} | rest]

      block, acc ->
        [block | acc]
    end)
    |> Enum.reverse()
  end
end

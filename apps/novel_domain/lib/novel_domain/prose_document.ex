defmodule NovelDomain.ProseDocument do
  @moduledoc """
  Lossless document value for actual prose content and explicit line boundaries.
  The current text storage is an import/export encoding, not an editable
  paragraph model. Literary meaning and the containing Scene stay independent.
  """

  defstruct blocks: []
  @opaque t :: %__MODULE__{blocks: [map()]}
  @operations ~w(replace_text replace_range)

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

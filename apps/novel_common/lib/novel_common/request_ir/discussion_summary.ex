defmodule NovelCommon.RequestIR.DiscussionSummary do
  @moduledoc """
  R03 讨论摘要的纯来源/字节契约。摘要是模型派生历史，不是 canon 或执行权限。
  原响应只存一份；解析后的条目只作校验与投影。语义完整性需真实模型验收。
  """
  alias NovelCommon.RequestIR.MessageCoverage

  @version "authoring-discussion-summary/v3"
  @discussion_keys ~w(response_text response_sha256 provider_call_ref provider_run_ref)a
  @max_response_bytes 131_072
  # The same exact original message claims survive grouping; no claim is acquired for context.
  defp source_records(units) when is_list(units) do
    units
    |> Enum.flat_map(fn %{messages: messages} ->
      for %{source_index: index, source: source, blocks: blocks} <- messages do
        %{source_index: index, source: source, text: Enum.map_join(blocks, "", & &1.text)}
      end
    end)
    |> Enum.sort_by(& &1.source_index)
  end

  def validate(nil, []), do: :ok
  def validate(_discussion, []), do: {:error, :checkpoint_unexpected_discussion}

  def validate(discussion, [_ | _] = sources) when is_map(discussion) do
    with :ok <- validate_source(discussion),
         {:ok, data} <- decode(discussion.response_text),
         true <- Enum.all?(sources, &match?(%{author: %{}, messages: [_ | _]}, &1)),
         records = source_records(sources),
         entries = data["entries"],
         true <- length(entries) == length(records),
         true <- Enum.all?(Enum.zip(entries, records), &valid_entry?/1) do
      :ok
    else
      {:error, :unsupported_discussion_protocol} = error -> error
      _ -> {:error, :checkpoint_invalid_discussion}
    end
  end

  def validate(_discussion, _sources), do: {:error, :checkpoint_discussion_required}

  def projection(nil, _references), do: nil

  def projection(discussion, sources) do
    :ok = validate(discussion, sources)
    {:ok, data} = decode(discussion.response_text)

    retained =
      data["entries"]
      |> Enum.zip(source_records(sources))
      |> Enum.flat_map(fn {entry, source} ->
        case source_fragments(entry, source) do
          [] ->
            []

          fragments ->
            [
              %{
                source: MessageCoverage.source_ref(source.source),
                locator: Map.take(source.source, [:run_id, :run_sequence]),
                retained_source_fragments: fragments
              }
            ]
        end
      end)

    %{
      provenance: "model_derived_history",
      authority: "none",
      summary: data["summary"],
      retained_sources: retained
    }
  end

  defp validate_source(discussion) do
    valid =
      Enum.sort(Map.keys(discussion)) == Enum.sort(@discussion_keys) and
        Enum.all?(@discussion_keys, &nonblank?(Map.get(discussion, &1))) and
        byte_size(discussion.response_text) <= @max_response_bytes and
        discussion.response_sha256 == sha256(discussion.response_text)

    if valid, do: :ok, else: {:error, :invalid_discussion_source}
  end

  defp decode(text) do
    case Jason.decode(text) do
      {:ok, %{"version" => @version, "summary" => summary, "entries" => [_ | _]} = value}
      when map_size(value) == 3 ->
        if nonblank?(summary),
          do: {:ok, value},
          else: {:error, :invalid_discussion_output}

      {:ok, %{"version" => version}} when version != @version ->
        {:error, :unsupported_discussion_protocol}

      _ ->
        {:error, :invalid_discussion_output}
    end
  end

  defp valid_entry?({entry, source}) when is_map(entry) do
    Enum.sort(Map.keys(entry)) == ~w(retained_fragment_indices source_index) and
      entry["source_index"] === source.source_index and
      valid_indices?(entry["retained_fragment_indices"], fragments(source.text))
  end

  defp valid_entry?(_entry), do: false

  defp valid_indices?(indices, fragments) when is_list(indices) do
    indices == Enum.sort(Enum.uniq(indices)) and
      Enum.all?(indices, &(is_integer(&1) and &1 >= 0 and &1 < length(fragments)))
  end

  defp valid_indices?(_, _), do: false

  # Split only at complete line boundaries, never between CR and LF.
  defp fragments(text), do: Regex.split(~r/(?<=\n)|(?<=\r)(?!\n)/, text, trim: true)

  defp source_fragments(entry, source) do
    lines = fragments(source.text)

    entry["retained_fragment_indices"]
    |> Enum.reduce([], fn index, groups ->
      case groups do
        [{last, text} | rest] when index == last + 1 ->
          [{index, text <> Enum.at(lines, index)} | rest]

        _ ->
          [{index, Enum.at(lines, index)} | groups]
      end
    end)
    |> Enum.reverse()
    |> Enum.map(&elem(&1, 1))
  end

  defp nonblank?(value) when is_binary(value),
    do: String.valid?(value) and String.trim(value) != ""

  defp nonblank?(_value), do: false
  defp sha256(text), do: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower)
end

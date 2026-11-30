defmodule NovelApplication.AgentNarrativeSource do
  @moduledoc """
  Builds and verifies provider-output byte bindings for author-facing narratives.

  N-NARR only allows an author-visible process narrative when the exact bytes are
  present in the model output for the same provider execution. Application
  summaries, event summaries, parsed JSON maps, and frontend copy are not valid
  sources.
  """

  alias NovelAgent.Provider
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.RequestIR

  @type source :: %{
          required(:source_type) => String.t(),
          required(:provider_run_ref) => String.t(),
          required(:provider_call_ref) => String.t(),
          required(:provider_output_ref) => String.t(),
          required(:source_hash) => String.t(),
          required(:source_byte_range) => %{
            required(:start) => non_neg_integer(),
            required(:length) => non_neg_integer()
          },
          required(:narrative_hash) => String.t(),
          # tool-call 叙事绑定额外携带定位字段（tool_call_name / narrative_field）。
          optional(atom()) => term()
        }

  @spec from_provider_result(map(), String.t()) :: {:ok, source()} | {:error, term()}
  def from_provider_result(provider_result, narrative)
      when is_map(provider_result) and is_binary(narrative) do
    with :ok <- require_narrative(narrative),
         {:ok, output} <- provider_output(provider_result),
         {:ok, source_text} <- provider_output_text(output),
         :ok <- result_content_matches_output(provider_result, source_text),
         {:ok, %{start: start, length: length}} <- source_byte_range(source_text, narrative) do
      {:ok,
       %{
         source_type: "provider_output",
         provider_run_ref: output.provider_run_ref,
         provider_call_ref: output.provider_call_ref,
         provider_output_ref: output.provider_run_ref,
         source_hash: sha256(source_text),
         source_byte_range: %{start: start, length: length},
         narrative_hash: sha256(narrative)
       }}
    end
  end

  def from_provider_result(_provider_result, _narrative), do: {:error, :invalid_provider_result}

  @doc """
  绑定原生工具响应中的作者叙事（如强制 tool_choice 时 assistant content 为空）。
  ProviderOutput 保留原始 tool calls，叙事必须与指定调用的指定字段逐字一致。
  默认绑定 author_reasoning；ask_author 显式绑定 question，校验时沿同一字段回查。
  """
  @spec from_tool_call_narrative(map(), String.t(), String.t()) ::
          {:ok, source()} | {:error, term()}
  @spec from_tool_call_narrative(map(), String.t(), String.t(), atom() | String.t()) ::
          {:ok, source()} | {:error, term()}
  def from_tool_call_narrative(
        provider_result,
        tool_name,
        narrative,
        narrative_field \\ :author_reasoning
      )

  def from_tool_call_narrative(provider_result, tool_name, narrative, narrative_field)
      when is_map(provider_result) and is_binary(tool_name) and is_binary(narrative) do
    with :ok <- require_narrative(narrative),
         {:ok, output} <- provider_output(provider_result),
         {:ok, source_text} <- tool_narrative_text(output, tool_name, narrative_field),
         :ok <- narrative_matches_tool_source(source_text, narrative) do
      {:ok,
       %{
         source_type: "provider_output_tool_narrative",
         provider_run_ref: output.provider_run_ref,
         provider_call_ref: output.provider_call_ref,
         provider_output_ref: output.provider_run_ref,
         tool_call_name: tool_name,
         tool_call_narrative_field: to_string(narrative_field),
         source_hash: sha256(source_text),
         source_byte_range: %{start: 0, length: byte_size(narrative)},
         narrative_hash: sha256(narrative)
       }}
    end
  end

  def from_tool_call_narrative(_provider_result, _tool_name, _narrative, _field),
    do: {:error, :invalid_provider_result}

  @doc """
  Verify a schema-accepted single call against the original ProviderOutput.
  A control operation still requires exactly one original call.
  """
  @spec verify_tool_call(map(), map()) :: :ok | {:error, term()}
  def verify_tool_call(provider_result, call), do: verify_tool_calls(provider_result, [call])

  @doc """
  Bind the complete ordered native call group to the same original ProviderOutput.
  Canonical IDs may differ from provider IDs; explicit nil preserves a missing
  provider ID. Count, order, names, raw argument bytes and decoded values must
  all match. No extra, dropped or substituted call is accepted.
  """
  @spec verify_tool_calls(map(), [map()]) :: :ok | {:error, term()}
  def verify_tool_calls(provider_result, calls) when is_list(calls) and calls != [] do
    with {:ok, output} <- provider_output(provider_result),
         :ok <- result_content_matches_output(provider_result, map_get(output.content, :text)),
         originals = provider_tool_calls(output),
         true <- length(originals) == length(calls),
         true <- Enum.all?(Enum.zip(originals, calls), &same_tool_call?/1) do
      :ok
    else
      _ -> {:error, :tool_call_not_bound_to_provider_output}
    end
  end

  def verify_tool_calls(_provider_result, _calls),
    do: {:error, :tool_call_not_bound_to_provider_output}

  defp same_tool_call?({original, call}) when is_map(original) and is_map(call) do
    original_id =
      Map.get(call, :provider_call_id, Map.get(call, "provider_call_id", map_get(call, :id)))

    original_id == map_get(original, :id) and
      map_get(original, :name) == map_get(call, :name) and
      same_tool_arguments?(original, call)
  end

  defp same_tool_call?(_pair), do: false

  defp same_tool_arguments?(original, call) do
    source = source_tool_arguments(original)
    original_args = Provider.decode_tool_arguments(map_get(original, :arguments))
    arguments = Provider.decode_tool_arguments(map_get(call, :arguments))

    is_map(source) and is_map(original_args) and is_map(arguments) and
      map_get(original, :raw_arguments) == map_get(call, :raw_arguments) and
      RequestIR.json_value(original_args) == RequestIR.json_value(source) and
      RequestIR.json_value(arguments) == RequestIR.json_value(source)
  end

  @source_types ["provider_output", "provider_output_tool_narrative"]

  @spec provider_output_source?(map()) :: boolean()
  def provider_output_source?(source) when is_map(source) do
    with type when type in @source_types <- map_get(source, :source_type),
         {:ok, _provider_run_ref} <- required_string(source, :provider_run_ref),
         {:ok, _provider_call_ref} <- required_string(source, :provider_call_ref),
         {:ok, _provider_output_ref} <- required_string(source, :provider_output_ref),
         {:ok, _source_hash} <- required_string(source, :source_hash),
         {:ok, _narrative_hash} <- required_string(source, :narrative_hash),
         {:ok, _range} <- byte_range(source) do
      true
    else
      _ -> false
    end
  end

  def provider_output_source?(_source), do: false

  @spec verify(String.t(), map(), %{String.t() => ProviderOutput.t() | String.t() | map()}) ::
          :ok | {:error, term()}
  def verify(narrative, source, provider_outputs)
      when is_binary(narrative) and is_map(source) and is_map(provider_outputs) do
    with :ok <- require_source_type(source),
         {:ok, output_ref} <- required_string(source, :provider_output_ref),
         {:ok, source_text} <- lookup_source_text(provider_outputs, output_ref, source),
         :ok <- verify_hash(:source_hash, source, source_text),
         :ok <- verify_hash(:narrative_hash, source, narrative),
         {:ok, range} <- byte_range(source) do
      verify_range(source_text, narrative, range)
    end
  end

  def verify(_narrative, _source, _provider_outputs), do: {:error, :invalid_narrative_source}

  defp require_narrative(text),
    do: if(String.trim(text) == "", do: {:error, :empty_author_narrative}, else: :ok)

  defp provider_output(provider_result) do
    case map_get(provider_result, :provider_output) do
      %ProviderOutput{status: :ok} = output -> {:ok, output}
      %ProviderOutput{} -> {:error, :provider_output_not_ok}
      _ -> {:error, :provider_output_required}
    end
  end

  defp provider_output_text(%ProviderOutput{content: content}) when is_map(content) do
    case map_get(content, :text) do
      text when is_binary(text) and text != "" -> {:ok, text}
      _ -> {:error, :provider_output_text_required}
    end
  end

  defp provider_output_text(_output), do: {:error, :provider_output_text_required}

  defp result_content_matches_output(provider_result, source_text) do
    content = map_get(provider_result, :content)

    cond do
      content in [nil, ""] and source_text in [nil, ""] -> :ok
      is_binary(content) and content == source_text -> :ok
      true -> {:error, :provider_result_content_mismatch}
    end
  end

  defp source_byte_range(source_text, narrative) do
    case :binary.match(source_text, narrative) do
      {start, length} -> {:ok, %{start: start, length: length}}
      :nomatch -> {:error, :narrative_not_bound_to_provider_output}
    end
  end

  defp require_source_type(source) do
    case map_get(source, :source_type) do
      type when type in @source_types -> :ok
      _ -> {:error, :source_type_must_be_provider_output}
    end
  end

  defp lookup_source_text(provider_outputs, output_ref, source) do
    provider_outputs
    |> Map.get(output_ref)
    |> case do
      %ProviderOutput{} = output -> output_source_text(output, source)
      text when is_binary(text) -> {:ok, text}
      %{text: text} when is_binary(text) -> {:ok, text}
      %{"text" => text} when is_binary(text) -> {:ok, text}
      _ -> {:error, {:provider_output_not_found, output_ref}}
    end
  end

  defp output_source_text(%ProviderOutput{} = output, source) do
    case map_get(source, :source_type) do
      "provider_output_tool_narrative" ->
        with {:ok, tool_name} <- required_string(source, :tool_call_name) do
          tool_narrative_text(
            output,
            tool_name,
            map_get(source, :tool_call_narrative_field) || :author_reasoning
          )
        end

      _ ->
        provider_output_text(output)
    end
  end

  defp tool_narrative_text(%ProviderOutput{content: content} = output, tool_name, narrative_field)
       when is_map(content) and
              narrative_field in [
                :author_reasoning,
                "author_reasoning",
                :author_narrative,
                "author_narrative",
                :question,
                "question",
                :reason,
                "reason"
              ] do
    with {:ok, call} <- provider_tool_call(output, tool_name),
         do: tool_call_narrative(source_tool_arguments(call), narrative_field)
  end

  defp tool_narrative_text(_output, _tool_name, _field),
    do: {:error, :tool_narrative_text_required}

  defp provider_tool_call(output, tool_name) do
    case Enum.filter(provider_tool_calls(output), &(map_get(&1, :name) == tool_name)) do
      [call] -> {:ok, call}
      [] -> {:error, :tool_call_not_in_provider_output}
      _ -> {:error, :ambiguous_tool_call_in_provider_output}
    end
  end

  defp provider_tool_calls(%ProviderOutput{content: content}) when is_map(content),
    do: List.wrap(map_get(content, :tool_calls))

  defp provider_tool_calls(_output), do: []

  defp source_tool_arguments(call),
    do: Provider.decode_tool_arguments(map_get(call, :raw_arguments) || map_get(call, :arguments))

  defp tool_call_narrative(args, field) when is_map(args) do
    key =
      case to_string(field) do
        "question" -> :question
        "reason" -> :reason
        "author_narrative" -> :author_narrative
        _ -> :author_reasoning
      end

    case map_get(args, key) do
      text when is_binary(text) and text != "" -> {:ok, text}
      _ -> {:error, :tool_narrative_text_required}
    end
  end

  defp tool_call_narrative(_args, _field), do: {:error, :tool_narrative_text_required}

  defp narrative_matches_tool_source(source_text, narrative) do
    if source_text == narrative do
      :ok
    else
      {:error, :narrative_not_bound_to_tool_call}
    end
  end

  defp verify_hash(key, source, text) do
    case required_string(source, key) do
      {:ok, expected} ->
        if expected == sha256(text), do: :ok, else: {:error, {:hash_mismatch, key}}

      error ->
        error
    end
  end

  defp byte_range(source) do
    range = map_get(source, :source_byte_range)

    start = map_get(range, :start)
    length = map_get(range, :length)

    if is_integer(start) and start >= 0 and is_integer(length) and length >= 0 do
      {:ok, %{start: start, length: length}}
    else
      {:error, :source_byte_range_required}
    end
  end

  defp verify_range(source_text, narrative, %{start: start, length: length}) do
    if start + length <= byte_size(source_text) and
         binary_part(source_text, start, length) == narrative do
      :ok
    else
      {:error, :source_byte_range_mismatch}
    end
  end

  defp required_string(map, key) do
    case map_get(map, key) do
      value when is_binary(value) and value != "" -> {:ok, value}
      _ -> {:error, {key, :required}}
    end
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil

  defp sha256(value) when is_binary(value) do
    :crypto.hash(:sha256, value)
    |> Base.encode16(case: :lower)
  end
end

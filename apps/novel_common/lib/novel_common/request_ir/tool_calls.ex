defmodule NovelCommon.RequestIR.ToolCalls do
  @moduledoc """
  Canonical identity and argument facts of actual native model tool calls.
  Preserves provider IDs, raw argument bytes and rejected argument shapes; never
  grants permission or decides whether a call may execute.
  """

  alias NovelCommon.RequestIR

  @doc "Validate one canonical native-call block without interpreting its business arguments."
  def validate_block(%{call_id: call_id, name: name, arguments: _arguments} = block)
      when is_binary(call_id) and is_binary(name) and name != "" do
    # 模型的错误请求也是事实；原生字符串参数非法时保留原字节和 nil 解析值。
    cond do
      not valid_source_id?(call_id) -> {:error, :invalid_call_id}
      not tool_arguments_fact?(block) -> {:error, :invalid_tool_call_block}
      true -> validate_provider_call_id(block)
    end
  end

  def validate_block(_block), do: {:error, :invalid_tool_call_block}

  defp tool_arguments_fact?(%{arguments: arguments, raw_arguments: raw}) when is_binary(raw),
    do: decode_provider_arguments(raw) == arguments

  defp tool_arguments_fact?(%{raw_arguments: _raw}), do: false
  defp tool_arguments_fact?(%{arguments: arguments}) when is_map(arguments), do: true
  defp tool_arguments_fact?(_block), do: false

  defp decode_provider_arguments(raw) do
    case Jason.decode(raw) do
      {:ok, value} when is_map(value) -> value
      _ -> nil
    end
  end

  # provider_call_id 是原 id 来源标记：缺 key 表示原 id 与 canonical 相同；
  # nil 表示 Provider 未提供原 id；字符串表示重复原 id 的私有映射。空白/非法
  # 值不能被解释成“未提供”，必须显式拒绝。
  defp validate_provider_call_id(block) do
    case fetch_field(block, :provider_call_id) do
      :error ->
        :ok

      {:ok, nil} ->
        :ok

      {:ok, id} when is_binary(id) ->
        if valid_source_id?(id),
          do: :ok,
          else: {:error, :invalid_provider_call_id}

      _ ->
        {:error, :invalid_provider_call_id}
    end
  end

  @doc """
  Materialize the actual adapter calls once. The complete source history reserves
  canonical identities; the supplied request determines each tool schema version.
  """
  def blocks(%RequestIR{} = request, existing_call_ids, calls) when is_list(calls) do
    {blocks, _used} =
      Enum.map_reduce(calls, MapSet.new(existing_call_ids), fn call, used ->
        provider_id = field(call, :id)
        name = field(call, :name)

        # Native adapters reject missing/invalid identities before successful delivery.
        unless valid_source_id?(provider_id) and valid_source_id?(name),
          do: raise(ArgumentError, "invalid provider tool call identity")

        id = available_call_id(provider_id, used, 1)

        block =
          RequestIR.tool_call_block(
            name,
            field(call, :arguments),
            id,
            RequestIR.Tools.schema_version(request, name)
          )

        block =
          case fetch_field(call, :raw_arguments) do
            {:ok, raw} -> Map.put(block, :raw_arguments, raw)
            :error -> block
          end

        block =
          if id == provider_id, do: block, else: Map.put(block, :provider_call_id, provider_id)

        {block, MapSet.put(used, id)}
      end)

    blocks
  end

  defp available_call_id(base, used, suffix) do
    candidate = if suffix == 1, do: base, else: "#{base}:#{suffix}"

    if MapSet.member?(used, candidate),
      do: available_call_id(base, used, suffix + 1),
      else: candidate
  end

  defp valid_source_id?(id) when is_binary(id), do: String.valid?(id) and String.trim(id) != ""
  defp valid_source_id?(_id), do: false

  defp fetch_field(map, key) when is_map(map) do
    case Map.fetch(map, key) do
      {:ok, value} -> {:ok, value}
      :error -> Map.fetch(map, to_string(key))
    end
  end

  defp fetch_field(_map, _key), do: :error

  defp field(map, key) do
    case fetch_field(map, key) do
      {:ok, value} -> value
      :error -> nil
    end
  end
end

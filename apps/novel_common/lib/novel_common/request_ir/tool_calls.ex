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

  @doc "统一分配一次响应内的 run 调用 ID，保留重复 Provider ID 的私有映射。"
  @spec normalize_provider_result([String.t()], map()) :: map()
  def normalize_provider_result(existing_call_ids, result) when is_list(existing_call_ids) do
    {calls, _used} =
      result
      |> field(:tool_calls)
      |> List.wrap()
      |> Enum.map_reduce(existing_call_ids, fn call, used ->
        {id, call} = normalize_provider_call(call, used)
        {call, used ++ [id]}
      end)

    put_field(result, :tool_calls, calls)
  end

  defp normalize_provider_call(call, used) when is_map(call) do
    case fetch_field(call, :provider_call_id) do
      {:ok, provider_call_id} ->
        normalize_marked_provider_call(call, provider_call_id, used)

      :error ->
        normalize_raw_provider_call(call, used)
    end
  end

  defp normalize_provider_call(_call, _used) do
    raise ArgumentError, "invalid provider tool call"
  end

  # 已归一结果再次归一：canonical 也要让位于当前 run 与同响应已占用集合；
  # 只有冲突才改号，稳定输入重复归一保持同一 id。原 id 来源始终保留。
  defp normalize_marked_provider_call(call, provider_call_id, used) do
    provider_call_id = validated_provider_call_id!(provider_call_id)
    canonical_id = canonical_provider_call_id!(call)
    id = available_call_id(canonical_id, used, 1)

    {id, call |> put_field(:id, id) |> put_field(:provider_call_id, provider_call_id)}
  end

  defp normalize_raw_provider_call(call, used) do
    case raw_provider_id(call) do
      {:provided, provider_id} ->
        id = available_call_id(provider_id, used, 1)
        call = put_field(call, :id, id)

        call =
          if provider_id == id,
            do: drop_field(call, :provider_call_id),
            else: put_field(call, :provider_call_id, provider_id)

        {id, call}

      :not_provided ->
        id = available_call_id("call_#{field(call, :name)}", used, 1)
        {id, call |> put_field(:id, id) |> put_field(:provider_call_id, nil)}

      :invalid ->
        raise ArgumentError, "invalid provider tool call id"
    end
  end

  defp raw_provider_id(call) do
    case fetch_field(call, :id) do
      :error ->
        :not_provided

      {:ok, nil} ->
        :not_provided

      {:ok, id} when is_binary(id) ->
        if valid_source_id?(id), do: {:provided, id}, else: :invalid

      {:ok, _invalid} ->
        :invalid
    end
  end

  defp canonical_provider_call_id!(call) do
    case field(call, :id) do
      id when is_binary(id) ->
        if valid_source_id?(id),
          do: id,
          else: raise(ArgumentError, "invalid normalized provider tool call id")

      _invalid ->
        raise ArgumentError, "invalid normalized provider tool call id"
    end
  end

  defp validated_provider_call_id!(nil), do: nil

  defp validated_provider_call_id!(id) when is_binary(id) do
    if valid_source_id?(id),
      do: id,
      else: raise(ArgumentError, "invalid provider tool call id")
  end

  defp validated_provider_call_id!(_invalid) do
    raise ArgumentError, "invalid provider tool call id"
  end

  @doc "Project normalized actual calls into their canonical transcript blocks."
  def blocks(result) do
    result
    |> field(:tool_calls)
    |> List.wrap()
    |> Enum.map(&provider_tool_call/1)
  end

  defp available_call_id(base, used, suffix) do
    candidate = if suffix == 1, do: base, else: "#{base}:#{suffix}"
    if candidate in used, do: available_call_id(base, used, suffix + 1), else: candidate
  end

  defp provider_tool_call(call) do
    name = field(call, :name)
    call_id = field(call, :id)
    arguments = field(call, :raw_arguments) || field(call, :arguments)

    block = provider_tool_call_block(name, arguments, call_id)

    case fetch_field(call, :provider_call_id) do
      {:ok, provider_call_id} -> Map.put(block, :provider_call_id, provider_call_id)
      :error -> block
    end
  end

  defp provider_tool_call_block(name, arguments, call_id) when is_binary(arguments) do
    RequestIR.tool_call_block(name, decode_provider_arguments(arguments), call_id)
    |> Map.put(:raw_arguments, arguments)
  end

  defp provider_tool_call_block(name, arguments, call_id) when is_map(arguments),
    do: RequestIR.tool_call_block(name, RequestIR.json_value(arguments), call_id)

  defp provider_tool_call_block(name, _arguments, call_id),
    do: RequestIR.tool_call_block(name, nil, call_id)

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

  defp put_field(map, key, value) do
    map |> drop_field(key) |> Map.put(key, value)
  end

  defp drop_field(map, key), do: map |> Map.delete(key) |> Map.delete(to_string(key))
end

defmodule NovelCommon.Contracts.ToolArgumentSchema do
  @moduledoc """
  按本次原生工具实际声明校验 JSON 输入，不转换参数，不解释业务权限。
  路径为从根开始的字段名和从零开始的数组下标。错误只报告约束和实际类型，不回显原文。
  """

  def validate(call, specs) do
    case Enum.find(specs, &(&1.name == call.name)) do
      nil ->
        :not_offered

      spec ->
        case diagnostics(check(arguments(call), spec.input_schema, [])) do
          [] -> :ok
          issues -> {:error, issues}
        end
    end
  end

  # 不要求给本分支禁止的字段补内容，也不以某个分支的单值覆盖外层的完整可选列表。
  defp diagnostics(issues) do
    omitted = for %{"rule" => "additionalProperties", "path" => path} <- issues, do: path

    issues
    |> Enum.reject(fn issue ->
      issue["rule"] != "additionalProperties" and
        Enum.any?(omitted, &List.starts_with?(issue["path"], &1))
    end)
    |> Enum.uniq_by(&{&1["path"], &1["rule"]})
  end

  # 原生字符串参数解码失败和合法的非对象，在调用记录里都用 nil 表示。
  defp arguments(%{arguments: nil, raw_arguments: raw}) do
    case Jason.decode(raw) do
      {:ok, value} -> value
      _ -> :invalid_json
    end
  end

  defp arguments(call), do: call.arguments

  defp check(value, schema, path) do
    actual = kind(value)
    type = schema["type"]

    if type && actual not in List.wrap(type) do
      [issue(path, "type", type, actual)]
    else
      fields(value, schema, path) ++
        Enum.flat_map(schema, fn
          {"enum", choices} when is_list(choices) ->
            if value in choices, do: [], else: [issue(path, "enum", choices, actual)]

          {"const", expected} when value !== expected ->
            [issue(path, "const", expected, actual)]

          {"minimum", n} when is_number(value) and value < n ->
            [issue(path, "minimum", n, actual)]

          {"maximum", n} when is_number(value) and value > n ->
            [issue(path, "maximum", n, actual)]

          {"minLength", n} when is_binary(value) ->
            if String.length(value) < n, do: [issue(path, "minLength", n, actual)], else: []

          {"minProperties", n} when is_map(value) and map_size(value) < n ->
            [issue(path, "minProperties", n, actual)]

          {"minItems", n} when is_list(value) and length(value) < n ->
            [issue(path, "minItems", n, actual)]

          {"maxItems", n} when is_list(value) and length(value) > n ->
            [issue(path, "maxItems", n, actual)]

          {"uniqueItems", true} when is_list(value) ->
            if Enum.uniq(value) == value, do: [], else: [issue(path, "uniqueItems", true, actual)]

          {"items", item} when is_list(value) ->
            value
            |> Enum.with_index()
            |> Enum.flat_map(fn {v, i} -> check(v, item, path ++ [i]) end)

          {"required", keys} when is_map(value) ->
            for key <- keys,
                not Map.has_key?(value, key),
                do: issue(path ++ [key], "required", true, "missing")

          {key, variants} when key in ["anyOf", "oneOf"] ->
            alternatives(value, path, key, variants)

          {"not", excluded} ->
            if check(value, excluded, path) == [], do: forbidden(value, path, excluded), else: []

          _ ->
            []
        end)
    end
  end

  defp fields(value, schema, path) when is_map(value) do
    properties = Map.get(schema, "properties", %{})

    Enum.flat_map(value, fn {key, v} ->
      case Map.get(properties, key, schema["additionalProperties"]) do
        false -> [issue(path ++ [key], "additionalProperties", false, kind(v))]
        child when is_map(child) -> check(v, child, path ++ [key])
        _ -> []
      end
    end)
  end

  defp fields(_, _, _), do: []

  # 所有分支均不匹配时，优先说明符合已选枚举的分支，避免建议把操作换成另一项。
  defp alternatives(value, path, key, variants) do
    results = Enum.map(variants, &check(value, &1, path))

    case Enum.count(results, &(&1 == [])) do
      0 ->
        Enum.min_by(results, fn issues ->
          {Enum.count(issues, &(&1["rule"] == "enum" and length(&1["path"]) == length(path) + 1)),
           length(issues)}
        end)

      n when key == "oneOf" and n > 1 ->
        [issue(path, key, 1, kind(value))]

      _ ->
        []
    end
  end

  defp forbidden(value, path, %{"required" => [key]}) do
    [issue(path ++ [key], "not", "omitted", kind(value[key]))]
  end

  defp forbidden(value, path, %{"anyOf" => variants}) do
    for variant <- variants,
        check(value, variant, path) == [],
        issue <- forbidden(value, path, variant),
        do: issue
  end

  defp issue(path, rule, expected, actual),
    do: %{"path" => path, "rule" => rule, "expected" => expected, "actual_type" => actual}

  defp kind(:invalid_json), do: "invalid_json"
  defp kind(nil), do: "null"
  defp kind(v) when is_boolean(v), do: "boolean"
  defp kind(v) when is_integer(v), do: "integer"
  defp kind(v) when is_float(v), do: "number"
  defp kind(v) when is_binary(v), do: "string"
  defp kind(v) when is_list(v), do: "array"
  defp kind(v) when is_map(v), do: "object"
end

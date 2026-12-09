defmodule NovelCommon.RequestIR.Tools do
  @moduledoc """
  canonical Request IR 的工具目录视图与本次选择查询（VS-00L §19.1）。

  `tools` 与 `projection.tool_choice` 是唯一来源；本模块只做规范化与
  provider-neutral 查询，不查 Gateway、不猜实际路由或本阶段意图。投影与
  执行边界消费同一视图，避免各自复制工具判定。
  """

  alias NovelCommon.RequestIR

  @type tool_spec :: %{
          required(:name) => String.t(),
          required(:input_schema) => map(),
          optional(:description) => String.t()
        }

  @doc "按显式名称选择原目录条目，保留目录顺序与原 schema；nil 表示整个目录。"
  @spec select(RequestIR.t(), [String.t()] | nil) :: {:ok, [map()]} | {:error, term()}
  def select(ir, nil), do: {:ok, ir.tools}

  def select(ir, names) when is_list(names) do
    known = MapSet.new(ir.tools, &name/1)
    unknown = Enum.reject(names, &MapSet.member?(known, &1))

    if unknown == [] do
      {:ok, Enum.filter(ir.tools, &(name(&1) in names))}
    else
      {:error, {:unknown_tool_names, unknown}}
    end
  end

  @doc "读取原目录条目的合法名称，不从规范化视图过滤或补造条目。"
  @spec name(term()) :: String.t() | nil
  def name(%{name: name}) when is_binary(name) and name != "", do: name
  def name(%{"name" => name}) when is_binary(name) and name != "", do: name
  def name(_tool), do: nil

  @doc "从本次实际工具定义读取契约版本；未知调用不冒充已声明工具的版本。"
  @spec schema_version(RequestIR.t(), String.t()) :: String.t() | nil
  def schema_version(%RequestIR{tools: tools}, tool_name) do
    case Enum.find(tools, &(name(&1) == tool_name)) do
      nil ->
        nil

      tool ->
        case field(tool, :schema_version) do
          nil -> "tools/v1"
          version when is_binary(version) and version != "" -> version
          _ -> nil
        end
    end
  end

  @doc "本次请求声明的工具目录（规范化视图；`tools` 是唯一来源）。"
  @spec tool_specs(RequestIR.t()) :: [tool_spec()]
  def tool_specs(%RequestIR{tools: tools}), do: normalize_tool_specs(tools)

  @doc "本次请求的 `projection.tool_choice`；未声明时为 nil。"
  @spec tool_choice(RequestIR.t()) :: String.t() | nil
  def tool_choice(%RequestIR{projection: projection}), do: Map.get(projection, :tool_choice)

  @doc "工具调用模式：目录非空且未被 `tool_choice: none` 显式禁用。"
  @spec tool_call_prompt?(RequestIR.t()) :: boolean()
  def tool_call_prompt?(%RequestIR{} = ir),
    do: tool_specs(ir) != [] and tool_choice(ir) != "none"

  @doc """
  本次请求明确选中的唯一工具。

  多工具 `auto`/`required`、禁用或未声明的选择都返回 nil；这里不猜 provider
  路由或本阶段意图。
  """
  @spec active_tool_name(RequestIR.t()) :: String.t() | nil
  def active_tool_name(%RequestIR{} = ir) do
    names = Enum.map(tool_specs(ir), & &1.name)

    case tool_choice(ir) do
      choice when choice in [nil, "auto", "required"] -> single_tool_name(names)
      "none" -> nil
      name -> if name in names, do: name
    end
  end

  # 工具目录的唯一规范化视图：只保留 Provider 可投影的字段，schema 键统一为
  # 字符串；非法条目丢弃而不是伪造默认 schema（目录事实由 RequestIR.validate/1
  # 校验，本模块不重复报错）。
  defp normalize_tool_specs(specs) when is_list(specs) do
    Enum.flat_map(specs, fn spec ->
      name = field(spec, :name)
      schema = field(spec, :input_schema) || field(spec, :parameters)

      if is_binary(name) and name != "" and is_map(schema) do
        [
          %{
            name: name,
            description: to_string(field(spec, :description) || ""),
            input_schema: RequestIR.json_value(schema)
          }
        ]
      else
        []
      end
    end)
  end

  defp normalize_tool_specs(_specs), do: []

  defp single_tool_name([name]), do: name
  defp single_tool_name(_names), do: nil

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, to_string(key))

  defp field(_map, _key), do: nil
end

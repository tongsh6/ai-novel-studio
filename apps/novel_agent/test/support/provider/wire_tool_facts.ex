defmodule NovelAgent.Test.WireToolFacts do
  @moduledoc "测试替身直接消费 canonical RequestIR 的实际工具事实，不解析旧 wire 格式。"

  alias NovelCommon.RequestIR

  @spec specs(RequestIR.t()) :: [map()]
  def specs(%RequestIR{} = ir), do: RequestIR.Tools.tool_specs(ir)

  @spec choice(RequestIR.t()) :: String.t() | nil
  def choice(%RequestIR{} = ir), do: RequestIR.Tools.tool_choice(ir)

  @spec active_tool_name(term()) :: String.t() | nil
  def active_tool_name(prompt) do
    names = Enum.map(specs(prompt), & &1.name)

    case choice(prompt) do
      nil -> single_tool_name(names)
      "auto" -> single_tool_name(names)
      "required" -> single_tool_name(names)
      "none" -> nil
      name -> if name in names, do: name
    end
  end

  @spec tool_call?(term()) :: boolean()
  def tool_call?(prompt), do: specs(prompt) != [] and choice(prompt) != "none"

  @doc "Fixture planning phase must be selected by the current operation scope and advertised tool."
  def planning_tool(prompt) do
    names = if tool_call?(prompt), do: Enum.map(specs(prompt), & &1.name), else: []
    materials = NovelTest.TestProviderPrompt.scope_content(prompt)["operation_materials"] || %{}

    cond do
      "planning_mission" in names and get_in(materials, ["mission_inputs", "mode"]) == "planning" ->
        "planning_mission"

      "plot_outline" in names and is_map(materials["planning_mission"]) ->
        "plot_outline"

      true ->
        nil
    end
  end

  defp single_tool_name([name]), do: name
  defp single_tool_name(_names), do: nil
end

defmodule NovelApplication.ChapterMissionService do
  @moduledoc """
  主 Agent 的章节与规划使命工具契约及接收（VS-00E §16）。
  按该次真实请求和原生响应绑定作者说明、可见字段与材料依据。
  """

  alias NovelApplication.{AgentNarrativeSource, AuthoringReadMaterials}
  alias NovelCommon.AuthorVisible.Text
  alias NovelCommon.Contracts.ToolArgumentSchema
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Scope
  alias NovelDomain.ChapterMission

  @tool_names %{prose: "chapter_mission", planning: "planning_mission"}

  @spec tool_name(:prose | :planning) :: String.t()
  def tool_name(kind \\ :prose), do: Map.fetch!(@tool_names, kind)

  @doc false
  @spec mission_tool(:prose | :planning) :: map()
  def mission_tool(kind \\ :prose) do
    item_schema = %{
      type: "object",
      required: ["text", "basis_ref"],
      additionalProperties: false,
      properties: %{
        text: %{type: "string", minLength: 1},
        basis_ref: %{type: "string", minLength: 1}
      }
    }

    %{
      name: tool_name(kind),
      description: "Return the mission derived only from the listed materials.",
      input_schema: %{
        type: "object",
        required: ["author_reasoning", "statement", "must_advance", "must_avoid", "confidence"],
        additionalProperties: false,
        properties: %{
          author_reasoning: %{type: "string", minLength: 1},
          statement: %{type: "string", minLength: 1},
          must_advance: %{type: "array", items: item_schema},
          must_avoid: %{type: "array", items: item_schema},
          confidence: %{type: "number", minimum: 0, maximum: 1}
        }
      }
    }
  end

  @doc "按本次调用原始字节核对结构、来源和依据，返回已接收的使命及作者叙事。"
  def accept_native(provider_result, actual_request, kind \\ :prose) do
    with {:ok, args} <- tool_arguments(provider_result, kind),
         {:ok, narrative, source} <- narrative(provider_result, args, tool_name(kind)),
         :ok <- validate_mission_text(args),
         {:ok, mission} <- bound_mission(args, source, actual_request) do
      {:ok, mission,
       %{
         narrative: narrative,
         narrative_source: source,
         provider_call_ref: source.provider_call_ref
       }}
    end
  end

  defp bound_mission(args, source, actual_request) do
    materials =
      AuthoringReadMaterials.from_request(actual_request) ++ initial_materials(actual_request)

    args
    |> ChapterMission.new()
    |> Map.put(:mission_id, NovelFoundation.ID.unique("cm"))
    |> Map.put(:provider_call_ref, source.provider_call_ref)
    |> ChapterMission.bind(materials)
  end

  defp initial_materials(actual_request) do
    case Scope.active_supply(actual_request) do
      %{blocks: [%{type: "scope", content: content}], base_refs: base_refs} ->
        qualified = MapSet.new(RequestIR.usable_base_refs(actual_request), &map_get(&1, :ref))
        refs = base_refs |> MapSet.new(&map_get(&1, :ref)) |> MapSet.intersection(qualified)
        items = get_in(content, ["operation_materials", "mission_inputs", "items"]) || []

        for item <- items, MapSet.member?(refs, item["ref"]) do
          %{ref: item["ref"], basis_label: item["text"]}
        end

      _ ->
        []
    end
  end

  # 原生交换维护名称与单调用边界；接收方核闭合 schema 与同一原始工具调用。
  defp tool_arguments(%{tool_calls: [call]} = provider_result, kind) do
    with {:ok, args} <- decode_arguments(map_get(call, :arguments)),
         true <- ToolArgumentSchema.valid?(args, mission_tool(kind).input_schema),
         :ok <- AgentNarrativeSource.verify_tool_call(provider_result, call) do
      {:ok, args}
    else
      false -> {:error, :invalid_mission_tool_arguments}
      {:error, reason} -> {:error, reason}
    end
  end

  defp tool_arguments(_result, kind),
    do: {:error, {:native_tool_call_required, tool_name(kind)}}

  defp decode_arguments(args) when is_map(args), do: {:ok, args}

  defp decode_arguments(args) when is_binary(args) do
    case Jason.decode(args) do
      {:ok, %{} = decoded} -> {:ok, decoded}
      _ -> {:error, :native_tool_call_arguments_invalid}
    end
  end

  defp decode_arguments(_args), do: {:error, :native_tool_call_arguments_required}

  defp narrative(provider_result, args, tool_name) do
    content = map_get(provider_result, :content)
    reasoning = map_get(args, :author_reasoning)

    if content in [nil, ""] do
      with :ok <- Text.validate_narrative(reasoning),
           {:ok, source} <-
             AgentNarrativeSource.from_tool_call_narrative(provider_result, tool_name, reasoning) do
        {:ok, reasoning, source}
      end
    else
      {:error, :author_narrative_content_conflict}
    end
  end

  defp validate_mission_text(args) do
    items = map_get(args, :must_advance) ++ map_get(args, :must_avoid)
    texts = [map_get(args, :statement) | Enum.map(items, &map_get(&1, :text))]

    Enum.reduce_while(texts, :ok, fn text, :ok ->
      case Text.validate_narrative(text) do
        :ok -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil
end

defmodule NovelCommon.RequestIR.Projection.ResponsesAPI do
  @moduledoc """
  B71 CP2：Request IR → Responses API body 投影（VS-00L §6.3）。

  - system → `instructions`（稳定前缀）
  - assistant tool calls → `function_call` input items
  - observation/validation → `function_call_output` input items（call_id 关联）
  - `previous_response_id` 只作优化，不进入本地 IR 事实源
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Content

  @spec project(struct(), keyword()) :: map()
  def project(ir, _opts \\ []) do
    %{
      instructions: RequestIR.SystemEnvelope.system_text(ir.system),
      input:
        Enum.flat_map(ir.messages, fn message ->
          projected = project_message(message)

          case Content.author_source_text(message, ir) do
            nil ->
              projected

            text ->
              [
                %{type: "message", role: "user", content: [%{type: "input_text", text: text}]}
                | projected
              ]
          end
        end),
      stream: RequestIR.usage_streaming?(ir)
    }
    |> put_tools(Enum.map(ir.tools, &tool_schema/1))
    |> put_tool_choice(RequestIR.Tools.tool_choice(ir))
  end

  defp put_tools(body, []), do: body
  defp put_tools(body, tools), do: Map.put(body, :tools, tools)

  defp put_tool_choice(body, nil), do: body
  defp put_tool_choice(body, "none"), do: Map.put(body, :tool_choice, "none")
  defp put_tool_choice(body, "auto"), do: Map.put(body, :tool_choice, "auto")
  defp put_tool_choice(body, "required"), do: Map.put(body, :tool_choice, "required")

  defp put_tool_choice(body, name) when is_binary(name),
    do: Map.put(body, :tool_choice, %{type: "function", name: name})

  defp project_message(%{role: "system"} = message),
    do: message_item("system", message.blocks, nil)

  defp project_message(%{role: role} = message)
       when role in ["application_base", "application_notice"],
       do: message_item("user", message.blocks, role)

  defp project_message(%{role: "checkpoint"} = message) do
    case Content.checkpoint_text(message.blocks) do
      "" ->
        []

      text ->
        [
          %{
            type: "message",
            role: "user",
            content: [
              %{type: "input_text", text: Content.provenance_header("checkpoint") <> text}
            ]
          }
        ]
    end
  end

  defp project_message(%{role: "scope_update"} = message) do
    [
      %{
        type: "message",
        role: "user",
        content: [%{type: "input_text", text: Content.scope_update_text(message)}]
      }
    ]
  end

  defp project_message(%{role: "user"} = message), do: message_item("user", message.blocks, nil)

  defp project_message(%{role: "assistant"} = message) do
    text = Content.text_of(message.blocks)

    message_items =
      case text do
        "" ->
          []

        text ->
          [%{type: "message", role: "assistant", content: [%{type: "output_text", text: text}]}]
      end

    call_items =
      message.blocks
      |> Enum.filter(&(Map.get(&1, :type) == "tool_call"))
      |> Enum.map(fn block ->
        %{
          type: "function_call",
          call_id: Map.get(block, :call_id),
          name: Map.get(block, :name),
          arguments:
            Map.get(block, :raw_arguments) ||
              Jason.encode!(RequestIR.json_value(Map.get(block, :arguments, %{})))
        }
      end)

    message_items ++ call_items
  end

  defp project_message(%{role: "tool"} = message) do
    message.blocks
    |> Enum.filter(&(Map.get(&1, :type) == "observation"))
    |> Enum.map(fn block ->
      %{
        type: "function_call_output",
        call_id: Map.get(block, :call_id),
        output: Content.structured_content(block)
      }
    end)
  end

  defp project_message(_message), do: []

  defp message_item(role, blocks, provenance) do
    text = Content.text_of(blocks)

    case text do
      "" ->
        []

      text ->
        content =
          case provenance do
            nil -> text
            kind -> Content.provenance_header(kind) <> text
          end

        [%{type: "message", role: role, content: [%{type: "input_text", text: content}]}]
    end
  end

  # 禁止 Responses 默认 strict 规范化把可选字段变成必填；实际接收由应用契约校验。
  defp tool_schema(tool) do
    %{
      type: "function",
      strict: false,
      name: RequestIR.Tools.name(tool),
      description: RequestIR.Tools.description(tool),
      parameters: RequestIR.Tools.input_schema(tool)
    }
  end
end

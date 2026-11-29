defmodule NovelAgent.Provider.SSEStream.ResponsesDecoder do
  @moduledoc """
  Responses API SSE decoder（VS-00L §6.3 / §19.1，B71 R2）。

  Responses 流式事件分三类：

  - 输出项生命周期：`response.output_item.added/.done` 携带完整 item（message 或
    function_call）；`response.content_part.*` 只是子结构，最终事实以 done item 为准；
  - 文本增量：`response.output_text.delta` → 作者可见正文增量；
    `response.output_text.done` 提供完整文本（用于最终内容校验/回退）；
  - 工具参数增量：`response.function_call_arguments.delta/.done`；参数原始字节按
    item 累积，结束后用与 `ResponsesWire.function_call_item/1` 同一解析归一。
    Responses 的 item `id` 与工具 `call_id` 分属不同用途，本模块只用 call_id 作
    canonical 工具调用身份。
  - 终止：`response.completed` 携带完整 response（含 usage/output）作为最终事实；
    `response.failed` / `error` 是 provider 显式失败，不能当成功结果下传。
  """

  @behaviour NovelAgent.Provider.SSEStream

  alias NovelAgent.Provider.ResponsesWire
  alias NovelAgent.Provider.SSEStream
  alias NovelAgent.Provider.Usage

  @impl true
  def init(_state) do
    %{
      text: [],
      text_done: nil,
      items: %{},
      arguments: %{},
      usage: nil,
      model: nil,
      native_group_error: nil,
      error: nil,
      terminal_event: nil,
      incomplete_reason: nil
    }
  end

  @impl true
  def decode(state, decoded) do
    {state, tool_arguments_delta} = apply_event(state, decoded)

    {state,
     %{
       text: text_delta(decoded),
       activity?: activity?(decoded),
       tool_arguments_delta: tool_arguments_delta
     }}
  end

  @impl true
  def finalize(state) do
    error = state.error || terminal_error(state)

    indexed_items =
      state.items
      |> Enum.sort_by(fn {index, _item} -> index end)

    output_items = Enum.map(indexed_items, fn {_index, item} -> item end)

    content =
      case state.text do
        [] -> state.text_done || content_from_items(output_items)
        _deltas -> state.text |> Enum.reverse() |> Enum.join()
      end

    %{
      content: content,
      tool_calls: tool_calls(indexed_items, state.arguments),
      usage: state.usage,
      model: state.model,
      termination: termination(state),
      native_group_error: state.native_group_error,
      error: error
    }
  end

  # Responses SSE 以 response.completed / response.incomplete 作为正常终止事实；
  # 流提前结束（wire 断开/截断）时不能把已收到的半截增量冒充完整响应。
  defp terminal_error(%{terminal_event: event}) when is_binary(event), do: nil

  defp terminal_error(_state) do
    %{type: :parse, message: "响应流未正常终止（缺少 response.completed/incomplete）"}
  end

  @impl true
  def usage(nil, model, duration), do: Usage.new(nil, nil, model, duration)

  def usage(usage, model, duration) when is_map(usage) do
    ResponsesWire.usage(%{"usage" => usage, "model" => model}, model, duration)
  end

  defp termination(state) do
    %{
      wire: "responses",
      event: state.terminal_event,
      reason: state.incomplete_reason,
      completion: completion(state.terminal_event)
    }
  end

  defp completion("response.completed"), do: "complete"
  defp completion("response.incomplete"), do: "incomplete"
  defp completion(event) when event in ["response.failed", "error"], do: "failed"
  defp completion(_event), do: "unknown"

  defp incomplete_reason(%{"incomplete_details" => %{"reason" => reason}})
       when is_binary(reason) and reason != "",
       do: reason

  defp incomplete_reason(_response), do: nil

  # ── 事件处理 ──────────────────────────────────────────────────────────────

  defp apply_event(state, %{"type" => "response.created", "response" => response})
       when is_map(response) do
    {merge_model(state, Map.get(response, "model")), ""}
  end

  defp apply_event(state, %{"type" => "response.output_item.added"} = decoded) do
    {put_item(state, output_index(decoded), Map.get(decoded, "item"), :added), ""}
  end

  defp apply_event(state, %{"type" => "response.output_item.done"} = decoded) do
    {put_item(state, output_index(decoded), Map.get(decoded, "item"), :done), ""}
  end

  defp apply_event(state, %{"type" => "response.output_text.delta"} = decoded) do
    case Map.get(decoded, "delta") do
      text when is_binary(text) and text != "" ->
        {%{state | text: [text | state.text]}, ""}

      _other ->
        {state, ""}
    end
  end

  defp apply_event(state, %{"type" => "response.output_text.done"} = decoded) do
    case Map.get(decoded, "text") do
      text when is_binary(text) -> {%{state | text_done: text}, ""}
      _other -> {state, ""}
    end
  end

  defp apply_event(state, %{"type" => "response.function_call_arguments.delta"} = decoded) do
    accumulate_arguments(state, decoded, :delta, Map.get(decoded, "delta"))
  end

  defp apply_event(state, %{"type" => "response.function_call_arguments.done"} = decoded) do
    accumulate_arguments(state, decoded, :done, Map.get(decoded, "arguments"))
  end

  defp apply_event(state, %{"type" => event, "response" => response})
       when event in ["response.completed", "response.incomplete"] and is_map(response) do
    {state
     |> merge_model(Map.get(response, "model"))
     |> merge_usage(Map.get(response, "usage"))
     |> merge_completed_output(Map.get(response, "output"))
     |> Map.put(:terminal_event, event)
     |> Map.put(:incomplete_reason, incomplete_reason(response)), ""}
  end

  defp apply_event(state, %{"type" => "response.failed", "response" => response})
       when is_map(response) do
    {state
     |> merge_model(Map.get(response, "model"))
     |> merge_usage(Map.get(response, "usage"))
     |> Map.put(:error, normalize_error(Map.get(response, "error") || response))
     |> Map.put(:terminal_event, "response.failed"), ""}
  end

  defp apply_event(state, %{"type" => "error"} = decoded) do
    {%{state | error: normalize_error(decoded), terminal_event: "error"}, ""}
  end

  defp apply_event(state, _decoded), do: {state, ""}

  defp put_item(state, index, item, phase)
       when is_integer(index) and index >= 0 and is_map(item) do
    previous = Map.get(state.items, index, %{})

    cond do
      conflicting_item_identity?(previous, item) or duplicate_item_id?(state, index, item["id"]) ->
        mark_native_group_error(state, "conflicting_output_item_identity")

      function_item?(previous) or function_item?(item) ->
        merged = Map.merge(previous, item, &merge_observed_field/3)

        state = %{state | items: Map.put(state.items, index, merged)}
        reconcile_item_arguments(state, index, item["arguments"], phase)

      true ->
        %{state | items: Map.put(state.items, index, item)}
    end
  end

  defp put_item(state, _index, _item, _phase),
    do: mark_native_group_error(state, "invalid_output_item_index")

  # A later event omitting a field is not a new observation of that field.
  defp merge_observed_field(_key, old, nil), do: old
  defp merge_observed_field(_key, _old, new), do: new

  defp conflicting_item_identity?(previous, item) do
    if function_item?(previous) or function_item?(item) do
      Enum.any?(["type", "id", "call_id", "name"], fn key ->
        old = previous[key]
        new = item[key]
        not is_nil(old) and not is_nil(new) and old != new
      end)
    else
      false
    end
  end

  defp duplicate_item_id?(state, index, id) when is_binary(id) and id != "" do
    Enum.any?(state.items, fn {other_index, item} -> other_index != index and item["id"] == id end)
  end

  defp duplicate_item_id?(_state, _index, _id), do: false

  defp function_item?(%{"type" => "function_call"}), do: true
  defp function_item?(_), do: false

  defp reconcile_item_arguments(state, _index, nil, _phase), do: state
  defp reconcile_item_arguments(state, _index, "", :added), do: state

  defp reconcile_item_arguments(state, index, raw, phase) when is_binary(raw) do
    case Map.get(state.arguments, index) do
      nil ->
        put_arguments(state, index, raw, phase != :added)

      %{raw: ^raw, complete?: complete?} ->
        put_arguments(state, index, raw, complete? or phase != :added)

      _ ->
        mark_native_group_error(state, "conflicting_tool_arguments")
    end
  end

  defp reconcile_item_arguments(state, _index, _raw, _phase),
    do: mark_native_group_error(state, "invalid_tool_arguments_frame")

  defp accumulate_arguments(state, decoded, phase, raw) do
    index = output_index(decoded)

    if is_integer(index) and index >= 0 and is_binary(raw) and
         argument_item_matches?(state, index, decoded) do
      update_argument_evidence(state, index, phase, raw)
    else
      {mark_native_group_error(state, "orphan_or_conflicting_tool_arguments"), ""}
    end
  end

  defp argument_item_matches?(state, index, decoded) do
    item = Map.get(state.items, index)
    id = Map.get(decoded, "item_id")
    function_item?(item) and (is_nil(id) or id == item["id"])
  end

  defp update_argument_evidence(state, index, :delta, fragment) do
    case Map.get(state.arguments, index) do
      %{complete?: true} ->
        {mark_native_group_error(state, "tool_arguments_after_done"), ""}

      previous ->
        raw = if previous, do: previous.raw, else: ""
        {put_arguments(state, index, raw <> fragment, false), fragment}
    end
  end

  defp update_argument_evidence(state, index, :done, raw),
    do: {reconcile_item_arguments(state, index, raw, :done), ""}

  defp put_arguments(state, index, raw, complete?),
    do: %{state | arguments: Map.put(state.arguments, index, %{raw: raw, complete?: complete?})}

  # A present final output list must reconcile every observed tool position.
  # Complete items observed only in that list still constitute real provider evidence.
  defp merge_completed_output(state, output) when is_list(output) do
    if missing_tool_item?(state.items, length(output)) do
      mark_native_group_error(state, "missing_final_tool_item")
    else
      Enum.reduce(Enum.with_index(output), state, fn {item, index}, current ->
        put_item(current, index, item, :terminal)
      end)
    end
  end

  defp merge_completed_output(state, _output), do: state

  defp missing_tool_item?(items, count),
    do: Enum.any?(items, fn {index, item} -> index >= count and function_item?(item) end)

  defp output_index(decoded), do: Map.get(decoded, "output_index")

  defp mark_native_group_error(state, reason),
    do: SSEStream.mark_native_group_error(state, reason)

  defp text_delta(%{"type" => "response.output_text.delta"} = decoded) do
    case Map.get(decoded, "delta") do
      text when is_binary(text) -> text
      _other -> ""
    end
  end

  defp text_delta(_decoded), do: ""

  defp activity?(%{"type" => type})
       when type in [
              "response.output_text.delta",
              "response.output_item.added",
              "response.function_call_arguments.delta"
            ],
       do: true

  defp activity?(_decoded), do: false

  defp content_from_items(output_items) do
    {content, _calls} = ResponsesWire.output(output_items)
    content
  end

  defp tool_calls(indexed_items, arguments) do
    indexed_items
    |> Enum.map(fn {index, item} -> merge_arguments(item, arguments, index) end)
    |> Enum.flat_map(&ResponsesWire.function_call_item/1)
  end

  # Argument bytes are accumulated by the validated output position. An item
  # with omitted final arguments may use only the actual evidence for its slot.
  defp merge_arguments(%{"type" => "function_call"} = item, arguments, index) do
    case Map.get(arguments, index) do
      %{raw: raw} -> Map.put(item, "arguments", raw)
      nil -> item
    end
  end

  defp merge_arguments(item, _arguments, _index), do: item

  defp merge_usage(state, usage) when is_map(usage), do: %{state | usage: usage}
  defp merge_usage(state, _usage), do: state

  defp merge_model(state, model) when is_binary(model) and model != "",
    do: %{state | model: model}

  defp merge_model(state, _model), do: state

  defp normalize_error(error) when is_map(error) do
    type = Map.get(error, "type") || Map.get(error, "code") || "provider_error"
    message = Map.get(error, "message") || inspect(error)
    %{type: provider_error_type(to_string(type)), message: message}
  end

  defp normalize_error(error) do
    %{type: :provider_internal, message: inspect(error)}
  end

  defp provider_error_type(type)
       when type in ["authentication_error", "invalid_api_key", "permission_denied"],
       do: :auth

  defp provider_error_type(type) when type in ["rate_limit_exceeded", "rate_limit_error"],
    do: :rate_limit

  defp provider_error_type(type)
       when type in ["invalid_request_error", "invalid_prompt", "invalid_request"],
       do: :invalid_request

  defp provider_error_type(_type), do: :provider_internal
end

defmodule NovelAgent.Provider.SSEStream.AnthropicDecoder do
  @moduledoc """
  Anthropic Messages SSE decoder（VS-00L §6.2 / I-ART-8）。

  Anthropic 流式用命名事件 + content blocks：
  - `content_block_delta(delta.text)` → 正文增量；
  - `content_block_start(tool_use)` 给出 id/name，后续
    `content_block_delta(input_json_delta.partial_json)` 分片发送参数；
  - `message_start` / `message_delta` 给出 usage 与 model；
  - `error` 是 provider 显式失败事实，不能当成功结果下传。
  """

  @behaviour NovelAgent.Provider.SSEStream

  alias NovelAgent.Provider.SSEStream
  alias NovelAgent.Provider.Usage

  @impl true
  def init(_state) do
    %{
      content: [],
      tool_calls: %{},
      usage: nil,
      model: nil,
      native_group_error: nil,
      error: nil,
      terminal?: false,
      stop_reason: nil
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
    %{
      content: state.content |> Enum.reverse() |> Enum.join(),
      tool_calls: completed_tool_calls(state.tool_calls),
      usage: state.usage,
      model: state.model,
      termination: termination(state),
      native_group_error: state.native_group_error,
      error: state.error || terminal_error(state)
    }
  end

  @impl true
  def usage(nil, model, duration), do: Usage.new(nil, nil, model, duration)

  def usage(usage, model, duration) when is_map(usage) do
    Usage.from_anthropic_response(%{"usage" => usage, "model" => model}, model, duration)
  end

  defp termination(state) do
    %{
      wire: "anthropic_messages",
      event: if(state.terminal?, do: "message_stop"),
      reason: state.stop_reason,
      completion: completion(state.terminal?, state.stop_reason)
    }
  end

  defp completion(true, reason) when reason in ["end_turn", "stop_sequence", "tool_use"],
    do: "complete"

  defp completion(true, reason)
       when reason in ["max_tokens", "pause_turn", "refusal", "model_context_window_exceeded"],
       do: "incomplete"

  defp completion(_terminal, _reason), do: "unknown"

  defp merge_stop_reason(state, reason) when is_binary(reason) and reason != "",
    do: %{state | stop_reason: reason}

  defp merge_stop_reason(state, _reason), do: state

  defp terminal_error(%{terminal?: true}), do: nil

  defp terminal_error(_state),
    do: %{type: :parse, message: "响应流未正常终止（缺少 message_stop）"}

  # ── 事件处理 ──────────────────────────────────────────────────────────────

  defp apply_event(state, %{"type" => "message_start", "message" => message})
       when is_map(message) do
    {state
     |> merge_usage(Map.get(message, "usage"))
     |> merge_model(Map.get(message, "model")), ""}
  end

  defp apply_event(state, %{"type" => "content_block_start", "content_block" => block} = decoded) do
    if Map.get(block, "type") == "tool_use" do
      entry = %{
        id: present_string(Map.get(block, "id")),
        name: present_string(Map.get(block, "name")),
        input: Map.get(block, "input"),
        partial_json: ""
      }

      {start_tool_call(state, tool_call_index(decoded), entry), ""}
    else
      index = tool_call_index(decoded)

      if Map.has_key?(state.tool_calls, index),
        do: {mark_native_group_error(state, "conflicting_tool_identity"), ""},
        else: {state, ""}
    end
  end

  defp apply_event(state, %{"type" => "content_block_delta"} = decoded) do
    {state, partial} =
      case decoded do
        %{"delta" => %{"type" => "input_json_delta", "partial_json" => partial}} ->
          append_tool_argument(state, tool_call_index(decoded), partial)

        _other ->
          {state, ""}
      end

    {state |> append_content(text_delta(decoded)), partial}
  end

  defp apply_event(state, %{"type" => "message_delta"} = decoded) do
    {state
     |> merge_usage(Map.get(decoded, "usage"))
     |> merge_stop_reason(get_in(decoded, ["delta", "stop_reason"])), ""}
  end

  defp apply_event(state, %{"type" => "error", "error" => error}) when is_map(error) do
    {%{
       state
       | error: %{
           type: provider_error_type(Map.get(error, "type")),
           message: error_message(error)
         }
     }, ""}
  end

  defp apply_event(state, %{"type" => "message_stop"}),
    do: {%{state | terminal?: true}, ""}

  defp apply_event(state, _decoded), do: {state, ""}

  defp text_delta(%{"delta" => %{"text" => text}}) when is_binary(text), do: text
  defp text_delta(_decoded), do: ""

  defp activity?(%{"type" => "content_block_delta"}), do: true
  defp activity?(%{"type" => "content_block_start"}), do: true
  defp activity?(_decoded), do: false

  defp append_content(state, ""), do: state
  defp append_content(%{content: content} = state, text), do: %{state | content: [text | content]}

  defp merge_usage(state, usage) when is_map(usage) do
    merged = (state.usage || %{}) |> Map.merge(usage)
    %{state | usage: merged}
  end

  defp merge_usage(state, _usage), do: state

  defp merge_model(state, model) when is_binary(model) and model != "",
    do: %{state | model: model}

  defp merge_model(state, _model), do: state

  defp tool_call_index(decoded), do: Map.get(decoded, "index")

  defp present_string(value) when is_binary(value) and value != "", do: value
  defp present_string(_value), do: nil

  defp start_tool_call(state, index, entry) when is_integer(index) and index >= 0 do
    if Map.has_key?(state.tool_calls, index),
      do: mark_native_group_error(state, "conflicting_tool_identity"),
      else: put_tool_call(state, index, entry)
  end

  defp start_tool_call(state, _index, _entry),
    do: mark_native_group_error(state, "invalid_tool_index")

  defp append_tool_argument(state, index, partial)
       when is_integer(index) and index >= 0 and is_binary(partial) do
    case Map.fetch(state.tool_calls, index) do
      {:ok, entry} ->
        {put_tool_call(state, index, %{entry | partial_json: entry.partial_json <> partial}),
         partial}

      :error ->
        {mark_native_group_error(state, "orphan_tool_arguments"), ""}
    end
  end

  defp append_tool_argument(state, _index, _partial),
    do: {mark_native_group_error(state, "invalid_tool_arguments_frame"), ""}

  defp mark_native_group_error(state, reason),
    do: SSEStream.mark_native_group_error(state, reason)

  defp put_tool_call(%{tool_calls: entries} = state, index, entry),
    do: %{state | tool_calls: Map.put(entries, index, entry)}

  defp completed_tool_calls(entries) do
    entries
    |> Enum.sort_by(fn {index, _entry} -> index end)
    |> Enum.map(fn {_index, entry} ->
      arguments = if entry.partial_json == "", do: entry.input, else: entry.partial_json
      NovelAgent.Provider.native_tool_call(entry.id, entry.name, arguments)
    end)
  end

  defp error_message(error) do
    Map.get(error, "message") || inspect(error)
  end

  defp provider_error_type(type) when type in ["authentication_error", "permission_error"],
    do: :auth

  defp provider_error_type(type) when type in ["rate_limit_error", "overloaded_error"],
    do: :rate_limit

  defp provider_error_type("invalid_request_error"), do: :invalid_request
  defp provider_error_type(_type), do: :provider_internal
end

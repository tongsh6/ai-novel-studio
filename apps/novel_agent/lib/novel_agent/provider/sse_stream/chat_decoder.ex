defmodule NovelAgent.Provider.SSEStream.ChatDecoder do
  @moduledoc """
  OpenAI-compatible Chat Completions SSE decoder（VS-00L §6.1 / I-ART-8）。

  逐帧累积正文与原生工具调用。工具调用按 choice/index 拼接原始参数字节，
  每个成员交给 Provider 共同归一；非法成员不能在解析时消失。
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
      private_reasoning: [],
      finish_reasons: [],
      terminal?: false,
      native_group_error: nil,
      error: nil
    }
  end

  @impl true
  def decode(state, :done), do: {%{state | terminal?: true}, %{text: "", activity?: false}}

  def decode(state, %{"error" => _error}) do
    {%{state | error: %{type: :invalid_response, message: "响应流包含供应商错误"}},
     %{text: "", activity?: false}}
  end

  def decode(%{terminal?: true} = state, _decoded) do
    {%{state | error: state.error || %{type: :parse, message: "响应流终止后仍收到数据"}},
     %{text: "", activity?: false}}
  end

  def decode(state, decoded) do
    {state, tool_arguments_delta} =
      state
      |> merge_usage(Map.get(decoded, "usage"))
      |> merge_model(Map.get(decoded, "model"))
      |> merge_private_reasoning(decoded)
      |> collect_finish_reasons(decoded)
      |> merge_tool_calls(decoded)

    text = delta_content(decoded)
    state = append_content(state, text)

    {state,
     %{
       text: text,
       activity?: text != "" or tool_call_delta?(decoded),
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
      private_reasoning: state.private_reasoning |> Enum.reverse() |> Enum.join(),
      termination: termination(state),
      native_group_error: state.native_group_error,
      error: state.error || terminal_error(state)
    }
  end

  @impl true
  def usage(nil, model, duration), do: Usage.new(nil, nil, model, duration)

  def usage(usage, model, duration) when is_map(usage) do
    Usage.from_openai_response(%{"usage" => usage, "model" => model}, model, duration)
  end

  defp collect_finish_reasons(state, %{"choices" => choices}) when is_list(choices) do
    reasons =
      for %{"finish_reason" => reason} = choice <- choices,
          is_binary(reason) and reason != "",
          do: %{index: Map.get(choice, "index"), reason: reason}

    %{state | finish_reasons: Enum.reverse(reasons, state.finish_reasons)}
  end

  defp collect_finish_reasons(state, _decoded), do: state

  defp termination(state) do
    choices = Enum.reverse(state.finish_reasons)
    reasons = choices |> Enum.map(& &1.reason) |> Enum.uniq()
    reason = if length(reasons) == 1, do: hd(reasons)

    %{
      wire: "chat_completions",
      event: if(state.terminal?, do: "[DONE]"),
      reason: reason,
      choice_finish_reasons: choices,
      completion: completion(state.terminal?, reasons)
    }
  end

  defp completion(false, _reasons), do: "unknown"

  defp completion(true, reasons) do
    cond do
      Enum.any?(reasons, &(&1 in ["length", "content_filter"])) -> "incomplete"
      reasons != [] and Enum.all?(reasons, &(&1 in ["stop", "tool_calls"])) -> "complete"
      true -> "unknown"
    end
  end

  defp terminal_error(%{terminal?: true}), do: nil

  defp terminal_error(_state),
    do: %{type: :parse, message: "响应流未正常终止（缺少 [DONE]）"}

  # ── delta 解析 ────────────────────────────────────────────────────────────

  defp append_content(state, ""), do: state

  defp append_content(%{content: content} = state, text) when is_binary(text),
    do: %{state | content: [text | content]}

  defp delta_content(%{"choices" => choices}) when is_list(choices) do
    Enum.map_join(choices, "", &choice_delta/1)
  end

  defp delta_content(_decoded), do: ""

  defp choice_delta(%{"delta" => %{"content" => content}}) when is_binary(content), do: content
  defp choice_delta(%{"message" => %{"content" => content}}) when is_binary(content), do: content
  defp choice_delta(_choice), do: ""

  defp tool_call_delta?(%{"choices" => choices}) when is_list(choices) do
    Enum.any?(choices, fn
      %{"delta" => %{"tool_calls" => calls}} -> is_list(calls) and calls != []
      _other -> false
    end)
  end

  defp tool_call_delta?(_decoded), do: false

  defp merge_usage(state, usage) when is_map(usage), do: %{state | usage: usage}
  defp merge_usage(state, _usage), do: state

  defp merge_model(state, model) when is_binary(model) and model != "",
    do: %{state | model: model}

  defp merge_model(state, _model), do: state

  # 供应商私有推理增量（如 DeepSeek reasoning_content）：只在流内累积为私有事实，
  # 由 adapter 决定是否绑定 provider_state 回放；不进入正文/作者可见事件。
  defp merge_private_reasoning(%{private_reasoning: parts} = state, %{"choices" => choices})
       when is_list(choices) do
    case choice_reasoning_fragments(choices) do
      [] -> state
      fragments -> %{state | private_reasoning: [Enum.join(fragments) | parts]}
    end
  end

  defp merge_private_reasoning(state, _decoded), do: state

  defp choice_reasoning_fragments(choices) do
    Enum.flat_map(choices, fn choice ->
      payloads = [Map.get(choice, "delta", %{}), Map.get(choice, "message", %{})]
      Enum.flat_map(payloads, &reasoning_fragment/1)
    end)
  end

  defp reasoning_fragment(payload) do
    case Map.get(payload, "reasoning_content") do
      text when is_binary(text) -> [text]
      _other -> []
    end
  end

  defp merge_tool_calls(state, %{"choices" => choices}) when is_list(choices) do
    {state, fragments} =
      Enum.reduce(choices, {state, []}, fn choice, {current, fragments} ->
        choice
        |> Map.get("delta", %{})
        |> Map.get("tool_calls", [])
        |> Enum.reduce({current, fragments}, fn delta, {current, fragments} ->
          {next_state, fragment} =
            merge_tool_call_delta(delta, Map.get(choice, "index"), current)

          {next_state, [fragment | fragments]}
        end)
      end)

    {state, fragments |> Enum.reverse() |> Enum.reject(&(&1 == "")) |> Enum.join("")}
  end

  defp merge_tool_calls(state, _decoded), do: {state, ""}

  defp merge_tool_call_delta(%{"index" => index} = delta, choice_index, state)
       when is_integer(index) and index >= 0 and is_integer(choice_index) and choice_index >= 0 do
    slot = {choice_index, index}
    entry = Map.get(state.tool_calls, slot, %{id: nil, name: nil, arguments: nil})
    merge_identified_delta(state, slot, entry, delta)
  end

  defp merge_tool_call_delta(_delta, _choice_index, state),
    do: reject_native_group(state, "invalid_tool_index")

  defp merge_identified_delta(state, slot, entry, delta) do
    function = Map.get(delta, "function") || %{}
    id = present_string(Map.get(delta, "id"))
    name = present_string(Map.get(function, "name"))

    case identity_violation(entry, id, name) do
      nil ->
        arguments = Map.get(function, "arguments")

        entry = %{
          id: entry.id || id,
          name: entry.name || name,
          arguments: merge_arguments(entry.arguments, arguments)
        }

        {%{state | tool_calls: Map.put(state.tool_calls, slot, entry)},
         arguments_fragment(arguments)}

      reason ->
        reject_native_group(state, reason)
    end
  end

  defp identity_violation(%{id: nil, name: nil}, nil, nil), do: "orphan_tool_arguments"

  defp identity_violation(entry, id, name) do
    if identity_conflict?(entry.id, id) or identity_conflict?(entry.name, name),
      do: "conflicting_tool_identity"
  end

  defp identity_conflict?(previous, current),
    do: not is_nil(previous) and not is_nil(current) and previous != current

  defp reject_native_group(state, reason),
    do: {SSEStream.mark_native_group_error(state, reason), ""}

  defp present_string(value) when is_binary(value) and value != "", do: value
  defp present_string(_value), do: nil

  defp merge_arguments(previous, fragment) when is_binary(fragment),
    do: (previous || "") <> fragment

  defp merge_arguments(previous, _fragment), do: previous

  defp arguments_fragment(arguments) when is_binary(arguments), do: arguments
  defp arguments_fragment(_arguments), do: ""

  defp completed_tool_calls(entries) do
    entries
    |> Enum.sort_by(fn {index, _entry} -> index end)
    |> Enum.map(fn {_index, entry} ->
      NovelAgent.Provider.native_tool_call(entry.id, entry.name, entry.arguments)
    end)
  end
end

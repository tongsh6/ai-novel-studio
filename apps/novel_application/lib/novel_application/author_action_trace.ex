defmodule NovelApplication.AuthorActionTrace do
  @moduledoc "Project existing author-action TurnResult evidence into its one formal DecisionTrace."

  def attrs(scope, turn_result) do
    trace_summary = map_field(turn_result, :trace_summary)
    trace_ref = map_field(trace_summary, :trace_ref)

    if is_binary(trace_ref) and trace_ref != "" do
      turn_id = map_field(turn_result, :turn_id)

      {:ok,
       %{
         workspace_id: scope.work_id,
         session_id: scope.session_id,
         trace_id: trace_ref,
         turn_id: turn_id,
         frame_ref:
           map_field(turn_result, :frame_ref) ||
             map_field(trace_summary, :frame_ref) ||
             "author_action:#{turn_id}",
         plan_ref:
           map_field(turn_result, :plan_ref) ||
             map_field(trace_summary, :plan_ref),
         decision_type: string_field(trace_summary, :decision_type, "author_action"),
         no_tool_reason:
           string_field(trace_summary, :no_tool_reason, "author_action_does_not_call_tool"),
         no_behavior_reason:
           string_field(trace_summary, :no_behavior_reason, "author_action_resolved"),
         no_write_reason: string_field(trace_summary, :no_write_reason, "no production write"),
         turn_result_ref: turn_id,
         replay_policy:
           map_field(trace_summary, :replay_policy) ||
             %{use_recorded_frame: true, recall_provider: false},
         redaction_level: "author_safe",
         tool_trace_refs: trace_ref_list(trace_summary, :tool_trace_refs),
         behavior_trace_refs: trace_ref_list(trace_summary, :behavior_trace_refs),
         state_trace_refs: trace_ref_list(trace_summary, :state_trace_refs),
         event_order: trace_event_order(trace_summary)
       }}
    else
      :skip
    end
  end

  defp trace_ref_list(trace_summary, key) do
    trace_summary
    |> map_field(key)
    |> List.wrap()
    |> Enum.filter(&is_map/1)
  end

  defp trace_event_order(trace_summary) do
    case map_field(trace_summary, :event_order) do
      [_ | _] = events -> Enum.map(events, &to_string/1)
      _ -> ["author_action_received", "turn_result_emitted"]
    end
  end

  defp string_field(map, key, default) do
    case map_field(map, key) do
      value when is_binary(value) and value != "" -> value
      value when is_atom(value) -> Atom.to_string(value)
      value when not is_nil(value) -> to_string(value)
      _ -> default
    end
  end

  defp map_field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_field(_, _), do: nil
end

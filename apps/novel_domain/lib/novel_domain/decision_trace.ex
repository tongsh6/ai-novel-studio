defmodule NovelDomain.DecisionTrace do
  @moduledoc """
  v3 决策追溯。覆盖 reply_only、exploration、tool_dispatched、downgrade、confirmation 等全部决策类型。

  字段规格见 docs/design/contracts/VS-00-reply-only-contract-pack.md §3。
  """

  @type t :: %__MODULE__{
          trace_id: String.t(),
          turn_id: String.t(),
          frame_ref: String.t(),
          plan_ref: String.t() | nil,
          decision_type: atom(),
          no_tool_reason: String.t(),
          no_behavior_reason: String.t(),
          no_write_reason: String.t(),
          turn_result_ref: String.t(),
          replay_policy: %{use_recorded_frame: boolean(), recall_provider: boolean()},
          redaction_level: :author_safe | :developer,
          gate_order_version: String.t() | nil,
          gate_result_refs: [map()],
          tool_trace_refs: [map()],
          behavior_trace_refs: [map()],
          state_trace_refs: [map()],
          event_order: [atom()]
        }

  defstruct [
    :trace_id,
    :turn_id,
    :frame_ref,
    :plan_ref,
    :decision_type,
    :no_tool_reason,
    :no_behavior_reason,
    :no_write_reason,
    :turn_result_ref,
    :replay_policy,
    :redaction_level,
    :gate_order_version,
    gate_result_refs: [],
    tool_trace_refs: [],
    behavior_trace_refs: [],
    state_trace_refs: [],
    event_order: []
  ]

  @doc "Read a recorded trace reference field in its in-memory or persisted shape."
  def ref_value(ref, key) when is_map(ref), do: Map.get(ref, key) || Map.get(ref, to_string(key))
  def ref_value(_ref, _key), do: nil

  @doc "Recognize an admitted profile-execution reference, not an ordinary ToolRequest."
  def profile_execution_ref?(ref),
    do: ref_value(ref, :trace_status) in [:profile_execution, "profile_execution"]
end

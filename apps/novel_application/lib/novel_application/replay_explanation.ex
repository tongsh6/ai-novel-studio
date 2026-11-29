defmodule NovelApplication.ReplayExplanation do
  @moduledoc """
  Answer the six VS-06 replay questions using the recorded trace and the same
  replay evidence requirements used for chain completeness. No provider call,
  new authorization, or inferred write is allowed here.
  """

  import NovelDomain.DecisionTrace, only: [profile_execution_ref?: 1, ref_value: 2]
  alias NovelDomain.DecisionTrace

  def required_questions(%DecisionTrace{} = trace, evidence) do
    [
      question(
        :decision_reason,
        "本轮为什么是 reply-only / require confirmation / tool dispatch / adoption",
        "OrchestratorDecision / gate trace",
        decision_reason_answer(trace)
      ),
      question(
        :planner_vs_decision,
        "Planner 建议和最终 decision 有什么差异",
        "MicroPlan / DecisionTrace",
        planner_vs_decision_answer(trace, evidence.plan_required?)
      ),
      question(
        :tool_approval,
        "哪个 tool 被批准、使用哪个 registry version、返回什么结果",
        "ToolTrace",
        tool_approval_answer(trace, evidence.tool_required?)
      ),
      question(
        :adoption_boundary,
        "为什么 ToolResult 没有直接成为 adopted state",
        "AdoptionDecision / StateTrace",
        adoption_boundary_answer(trace, evidence.adoption_refs, evidence.state_required?)
      ),
      question(
        :behavior_lifecycle,
        "哪个 behavior 被打开、如何关闭",
        "BehaviorTrace / DecisionTrace",
        behavior_lifecycle_answer(trace, evidence.behavior_required?)
      ),
      question(
        :turn_result_surface,
        "TurnResult 为什么可以展示这些 action / cards / trace summary",
        "TurnResultViewModel / TraceSummaryView",
        turn_result_surface_answer(trace)
      )
    ]
  end

  defp question(id, question, source, {status, answer}) do
    %{id: id, question: question, source: source, status: status, answer: answer}
  end

  defp decision_reason_answer(%DecisionTrace{} = trace) do
    {:answered,
     "decision=#{trace.decision_type}; no_tool=#{trace.no_tool_reason}; no_behavior=#{trace.no_behavior_reason}; no_write=#{trace.no_write_reason}" <>
       gate_order_suffix(trace)}
  end

  # ADR-0005 Replay：六问契约不变（VS-06），gate order version / 第一个阻断 gate
  # 并入 decision_reason 回答；无 gate lineage 的历史 trace 追加 not_recorded 诚实标注。
  defp gate_order_suffix(%DecisionTrace{gate_result_refs: results} = trace)
       when is_list(results) and results != [] do
    first_blocking =
      Enum.find_value(results, fn result ->
        if ref_value(result, :outcome) in ["soft_block", "hard_block", "recoverable_failure"] do
          ref_value(result, :gate)
        end
      end) || "none"

    outcomes =
      Enum.map_join(results, ",", fn result ->
        "#{ref_value(result, :gate)}=#{ref_value(result, :outcome)}"
      end)

    "; gate_order_version=#{trace.gate_order_version}; first_blocking_gate=#{first_blocking}; gate_outcomes=#{outcomes}"
  end

  defp gate_order_suffix(%DecisionTrace{}), do: "; gate_order=not_recorded"

  defp planner_vs_decision_answer(%DecisionTrace{} = trace, plan_required?) do
    cond do
      is_binary(trace.plan_ref) and trace.plan_ref != "" ->
        {:answered, "plan=#{trace.plan_ref}; final_decision=#{trace.decision_type}"}

      plan_required? ->
        {:missing, "DecisionTrace requires a MicroPlan ref but plan_ref is missing."}

      true ->
        {:not_applicable, "This trace did not record a MicroPlan-mediated decision."}
    end
  end

  defp tool_approval_answer(%DecisionTrace{tool_trace_refs: [ref | _]}, _required?) do
    if profile_execution_ref?(ref) do
      profile = ref_value(ref, :profile_snapshot) || %{}

      {:answered,
       "profile=#{ref_value(profile, :profile_id)}; tool=#{ref_value(ref, :tool_name)}; status=#{ref_value(ref, :tool_status)}; admitted_step=#{ref_value(ref, :step_ref)}; ordinary ToolRequest approval not asserted"}
    else
      ordinary_tool_approval_answer(ref)
    end
  end

  defp tool_approval_answer(%DecisionTrace{}, required?) do
    if required? do
      {:missing, "Tool dispatch was recorded but tool_trace_refs are missing."}
    else
      {:not_applicable, "No tool was approved for this trace."}
    end
  end

  defp ordinary_tool_approval_answer(ref) do
    registry = ref_value(ref, :registry_snapshot) || %{}
    contracts = ref_value(ref, :contract_refs) || %{}
    grants = ref_value(ref, :grant_summary) || %{}
    result = ref_value(ref, :result_summary) || %{}

    {:answered,
     "tool=#{ref_value(ref, :tool_name)}; version=#{ref_value(ref, :tool_version)}; status=#{ref_value(ref, :tool_status)}; registry_status=#{ref_value(registry, :status)}; input_contract=#{ref_value(contracts, :input_contract_ref)}; output_contract=#{ref_value(contracts, :output_contract_ref)}; grants_within_registry=#{ref_value(grants, :grants_within_registry)}; output_keys=#{join_keys(ref_value(result, :keys))}; raw_io_stored=false"}
  end

  defp adoption_boundary_answer(%DecisionTrace{} = trace, adoption_refs, state_required?) do
    case adoption_refs do
      [ref | _] ->
        {:answered,
         "state_event=#{ref_value(ref, :event_type)}; adopted_state_ref=#{ref_value(ref, :adopted_state_ref)}; projection_ref=#{ref_value(ref, :projection_ref)}"}

      [] ->
        cond do
          state_required? ->
            {:missing, "State-changing trace requires committed adoption state_trace_refs."}

          trace.tool_trace_refs != [] ->
            {:answered,
             "ToolResult remained non-adopted; adoption requires a separate StateTrace."}

          true ->
            {:not_applicable, "This trace did not change adopted production state."}
        end
    end
  end

  defp behavior_lifecycle_answer(%DecisionTrace{behavior_trace_refs: [ref | _]}, _required?) do
    {:answered,
     "behavior=#{ref_value(ref, :behavior_ref)}; event=#{ref_value(ref, :event_type)}; status=#{ref_value(ref, :next_status)}; resolution=#{ref_value(ref, :resolution_ref)}"}
  end

  defp behavior_lifecycle_answer(%DecisionTrace{}, required?) do
    if required? do
      {:missing, "Behavior decision was recorded but behavior_trace_refs are missing."}
    else
      {:not_applicable, "No durable behavior was opened or closed for this trace."}
    end
  end

  defp turn_result_surface_answer(%DecisionTrace{turn_result_ref: ref}) when is_binary(ref) do
    {:answered, "TurnResult ref #{ref} was emitted with the trace summary."}
  end

  defp turn_result_surface_answer(_trace) do
    {:missing, "No verified TurnResult reference, so the UI surface cannot be fully replayed."}
  end

  defp join_keys(keys) when is_list(keys), do: Enum.join(keys, ",")
  defp join_keys(_keys), do: ""
end

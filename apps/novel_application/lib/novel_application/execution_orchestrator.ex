defmodule NovelApplication.ExecutionOrchestrator do
  @moduledoc """
  v3 Execution Orchestrator — 执行权唯一门禁。Planner 不能批准自己的 MicroPlan。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelApplication.CapabilityRegistry
  alias NovelApplication.GateOrder
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelDomain.OrchestratorDecision
  alias NovelTelemetry.LogContext

  @gate_decision_types %{
    behavior_compatibility: :require_clarification,
    authority: :reject,
    budget: :fail_with_recovery,
    toolbox_availability: :fail_with_recovery,
    missing_policy: :require_clarification
  }
  @default_gate_decision_type :reject

  # decision_type → TurnResult 真实性约束。
  @truthfulness_constraints %{
    downgrade_to_dialogue: ["no_action_executed", "downgraded_to_conversation"],
    require_clarification: ["no_action_executed", "author_clarification_required"],
    reject: ["no_action_executed", "blocked_by_policy"],
    fail_with_recovery: ["no_action_executed", "system_recovery_needed"]
  }
  @default_truthfulness_constraints ["no_action_executed"]

  @doc """
  裁决 MicroPlan。返回 `{decision, nil}`。

  opts 可带 `:gate_context`（`:behavior_snapshot`、`:read_behavior_snapshot`、
  `:run_allowed_tools`、`:budget`、`:prepare_execution`、`:missing_policy`）。
  """
  @spec decide(DialogueFrame.t(), MicroPlan.t(), keyword()) ::
          {OrchestratorDecision.t(), nil}
  def decide(frame, plan, opts \\ [])

  def decide(%DialogueFrame{} = frame, %MicroPlan{} = plan, opts) do
    {decision, behavior, _facts} = decide_with_context(frame, plan, opts)
    {decision, behavior}
  end

  @doc "Same single decision with the execution facts prepared within the gate chain."
  def decide_with_context(%DialogueFrame{} = frame, %MicroPlan{} = plan, opts) do
    gate_context = build_gate_context(opts)
    decision_id = NovelFoundation.ID.unique("decision")
    t0 = System.monotonic_time(:millisecond)
    LogEmit.emit(:orchestrator, :decide, :start, %{})

    {result, facts} = GateOrder.evaluate_with_context(plan, nil, gate_context)
    decision = decision_from_gate_result(result, decision_id, frame, plan)

    LogContext.put_decision(decision_id)

    duration = System.monotonic_time(:millisecond) - t0

    LogEmit.emit(:orchestrator, :decide, :done, %{
      decision_type: decision.decision_type,
      decision_id: decision_id,
      has_behavior: false,
      first_blocking_gate: decision.first_blocking_gate,
      gate_order_version: decision.gate_order_version,
      gate_count: length(decision.gate_results),
      # LogEmit 经 Jason 编码落 JSONL：tuple 无 Encoder 会让整行静默丢弃，这里用
      # JSON-safe map lineage（也是 verifier 断言的稳定形态）。
      gate_outcomes: NovelDomain.GateResult.lineage(decision.gate_results),
      duration_ms: duration
    })

    {decision, nil, facts}
  end

  defp build_gate_context(opts) do
    opts
    |> Keyword.get(:gate_context, %{})
    |> Map.new()
  end

  @doc """
  从 AgentRun 运行态派生当前工具权限和预算事实（ADR-0005）。
  Provider 的物理派发仍由其真实 owner 原子核准；不用其它资源耗尽来阻断
  一个不消费该资源的工具动作。
  """
  @spec gate_context_for_run(map()) :: map()
  def gate_context_for_run(run) when is_map(run) do
    budget = Map.get(run, :budget) || %{}
    consumed = Map.get(run, :consumed_budget) || %{}

    %{
      run_allowed_tools: NovelDomain.AgentRun.allowed_tools(run),
      budget: %{
        remaining: %{
          steps: remaining_budget(budget, consumed, :max_steps, :execution_steps),
          tool_calls: NovelApplication.AgentRunBudget.remaining_tool_calls(run),
          provider_calls: remaining_budget(budget, consumed, :max_provider_calls, :provider_calls)
        }
      }
    }
    |> attach_behavior_reader(run)
  end

  defp attach_behavior_reader(context, run) do
    case {Map.get(run, :work_id), Map.get(run, :session_id)} do
      {work_id, session_id}
      when is_binary(work_id) and work_id != "" and is_binary(session_id) and session_id != "" ->
        reader = NovelApplication.persistence_behavior_snapshot_reader()
        Map.put(context, :read_behavior_snapshot, fn -> reader.(work_id, session_id) end)

      _ ->
        context
    end
  end

  defp remaining_budget(budget, consumed, max_key, consumed_key) do
    max = budget_value(budget, max_key)
    used = budget_value(consumed, consumed_key)

    if is_integer(max) and is_integer(used), do: max(max - used, 0), else: nil
  end

  defp budget_value(map, key) when is_map(map) do
    case Map.get(map, key) do
      value when is_integer(value) -> value
      _ -> Map.get(map, Atom.to_string(key))
    end
  end

  defp budget_value(_map, _key), do: nil

  # ── gate result handling ──────────────────────

  defp decision_from_gate_result({:pass, results}, decision_id, frame, plan) do
    if allow_tool_dispatch?(plan) do
      build_allow_decision(decision_id, frame, plan, results)
    else
      build_gate_passed_downgrade(decision_id, frame, plan, results)
    end
  end

  defp decision_from_gate_result(
         {:block, gate_name, reason, results},
         decision_id,
         frame,
         plan
       ) do
    decision_type =
      case List.last(results) do
        %{gate: :authority, outcome: :hard_block} -> :reject
        _ -> gate_to_decision_type(gate_name)
      end

    build_decision(decision_type, decision_id, frame, plan, reason, gate_name, results)
  end

  # ── tool dispatch ─────────────────────────────

  defp allow_tool_dispatch?(%MicroPlan{proposed_actions: [action]}) do
    tool_dispatchable?(action)
  end

  defp allow_tool_dispatch?(_plan), do: false

  defp tool_dispatchable?(action) do
    tool_name = tool_name_from_action(action)
    tool_name != nil and CapabilityRegistry.dispatchable?(tool_name)
  end

  defp tool_name_from_action(%{action_type: :capability_invocation} = action) do
    Map.get(action, :target_ref) || action[:capability_name]
  end

  defp tool_name_from_action(_), do: nil

  # ── decision builders ─────────────────────────

  defp build_gate_passed_downgrade(decision_id, frame, plan, results) do
    %OrchestratorDecision{
      decision_id: decision_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_type: :downgrade_to_dialogue,
      decision_status: :decided,
      approved_actions: [],
      rejected_actions: [],
      downgraded_actions: action_refs(plan.proposed_actions),
      required_author_action: nil,
      first_blocking_gate: nil,
      reason_codes: [
        "gates_passed",
        "no_dispatchable_action",
        "downgraded_to_dialogue"
      ],
      turn_result_policy: %{
        truthfulness_constraints: truthfulness_constraints_for(:downgrade_to_dialogue)
      },
      gate_order_version: GateOrder.gate_order_version(),
      gate_results: results
    }
  end

  defp build_allow_decision(decision_id, frame, plan, results) do
    action = hd(plan.proposed_actions)
    tool_name = tool_name_from_action(action)

    %OrchestratorDecision{
      decision_id: decision_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_type: :allow_tool,
      decision_status: :decided,
      approved_actions: action_refs(plan.proposed_actions),
      rejected_actions: [],
      downgraded_actions: [],
      required_author_action: nil,
      first_blocking_gate: nil,
      reason_codes: ["gates_passed", "single_step_low_risk", "tool:#{tool_name}"],
      turn_result_policy: %{truthfulness_constraints: ["tool_dispatched", "result_not_adoption"]},
      gate_order_version: GateOrder.gate_order_version(),
      gate_results: results
    }
  end

  defp build_decision(decision_type, decision_id, frame, plan, reason, gate_name, results) do
    %OrchestratorDecision{
      decision_id: decision_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_type: decision_type,
      decision_status: :decided,
      approved_actions: [],
      rejected_actions: action_refs(plan.proposed_actions),
      downgraded_actions: action_refs(plan.proposed_actions),
      required_author_action: author_action_for(decision_type, reason),
      first_blocking_gate: to_string(gate_name),
      reason_codes: [to_string(decision_type), reason],
      turn_result_policy: %{truthfulness_constraints: truthfulness_constraints_for(decision_type)},
      gate_order_version: GateOrder.gate_order_version(),
      gate_results: results
    }
  end

  # ── helpers ───────────────────────────────────

  defp gate_to_decision_type(gate_name),
    do: Map.get(@gate_decision_types, gate_name, @default_gate_decision_type)

  defp truthfulness_constraints_for(decision_type),
    do: Map.get(@truthfulness_constraints, decision_type, @default_truthfulness_constraints)

  defp action_refs(actions) do
    Enum.map(actions, fn action ->
      %{
        action_id: action_ref_text(action[:action_id]),
        action_type: action_ref_action_type(action[:action_type]),
        summary: action_ref_text(action[:summary])
      }
    end)
  end

  # action_ref 的字段类型是 String.t()/atom()：proposed_action map 在恢复/降级路径上
  # 可能缺键（历史 TurnResult），这里做类型收敛，避免用 any() 拼接 struct 字段。
  defp action_ref_text(value) when is_binary(value), do: value
  defp action_ref_text(_value), do: ""

  defp action_ref_action_type(value) when is_atom(value), do: value
  defp action_ref_action_type(_value), do: :unknown

  defp author_action_for(type, reason) do
    %{action_type: type, summary: reason, source: :orchestrator_decision}
  end
end

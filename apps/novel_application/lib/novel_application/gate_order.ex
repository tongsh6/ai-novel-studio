defmodule NovelApplication.GateOrder do
  @moduledoc """
  Execution Gate Order — 按顺序评估 MicroPlan 的 5 道真实运行门禁。

  顺序固定：

     1 behavior_compatibility 当前 open behavior 是否匹配本轮输入
     2 authority              运行工具许可与高风险确认
     3 budget                 run 工具预算余量（真实 run budget）
     4 toolbox_availability   capability 是否已注册可派发
     5 missing_policy         实际执行材料资格（前置门禁通过后延迟准备）

  确认 re-gate（ADR-0009 / VS-03 §5）：作者确认后必须重新跑全部 gate；携带有效
  ConfirmationBinding（answer_type=confirm）时，匹配当前行为的 behavior_compatibility
  与高风险 authority 视为确认已满足而放行，其余 gate（工具许可、预算、能力可用性、
  材料资格等）照常评估。
  """

  alias NovelApplication.CapabilityRegistry
  alias NovelDomain.BehaviorState
  alias NovelDomain.ConfirmationBinding
  alias NovelDomain.GateResult
  alias NovelDomain.MicroPlan
  alias NovelDomain.MissingPolicyResult

  @gate_order_version "runtime-5-gates"

  @gates [
    {1, :behavior_compatibility},
    {2, :authority},
    {3, :budget},
    {4, :toolbox_availability},
    {5, :missing_policy}
  ]

  @doc "Gate order version recorded on DecisionTrace / TurnResult trace summary."
  @spec gate_order_version() :: String.t()
  def gate_order_version, do: @gate_order_version

  @doc "Stable gate specs `%{order, gate}` in evaluation order."
  @spec gate_specs() :: [%{order: non_neg_integer(), gate: atom()}]
  def gate_specs do
    Enum.map(@gates, fn {order, gate} -> %{order: order, gate: gate} end)
  end

  @doc "Gate names in evaluation order."
  @spec gate_names() :: [atom()]
  def gate_names, do: Enum.map(@gates, fn {_order, gate} -> gate end)

  @doc """
  Run runtime gates in order.

  Returns:

  - `{:pass, results}` — all gates passed（含 pass_with_note）；
  - `{:block, gate_name, reason, results}` — first blocking gate, results include it。

  `context` 支持的可选键：

  - `:read_behavior_snapshot` — 在行为门到达时读取当前 work/session 的明确行为快照；
  - `:behavior_snapshot` — 已读取的 `BehaviorState.snapshot_read()`；
  - `:run_allowed_tools` — 当前运行实际工具许可；接线时缺失/空许可不授权任何业务工具；
  - `:budget` — `%{remaining: %{tool_calls:, provider_calls:}}`；
  - `:capability_resolver` — 可选能力可用性解析回调（默认 `CapabilityRegistry.dispatchable?/1`）；
  - `:prepare_execution` — TES 单次延迟准备；仅在缺失门实际到达时调用，结果随裁决返回；
  - `:missing_policy` — 已准备的 MissingPolicyResult（非 TES 入口可显式提供）。
  """
  @type gate_results :: [GateResult.t()]
  @type eval_result ::
          {:pass, gate_results()}
          | {:block, atom(), String.t(), gate_results()}
  @spec evaluate(MicroPlan.t(), ConfirmationBinding.t() | nil, map()) :: eval_result()
  def evaluate(%MicroPlan{} = plan, binding \\ nil, context \\ %{}) do
    {result, _context} = evaluate_with_context(plan, binding, context)
    result
  end

  @doc "Evaluate one gate chain and return the actual execution facts prepared inside it."
  def evaluate_with_context(%MicroPlan{} = plan, binding, context) do
    run_gates(@gates, plan, binding, normalize_context(context), [])
  end

  defp run_gates([], _plan, _binding, context, results),
    do: {{:pass, Enum.reverse(results)}, context}

  defp run_gates([{order, gate} | rest], plan, binding, context, results) do
    context = prepare_gate_context(gate, context)
    result = evaluate_gate(gate, order, plan, binding, context)

    if GateResult.blocking?(result) do
      {{:block, gate, result.reason, Enum.reverse([result | results])}, context}
    else
      run_gates(rest, plan, binding, context, [result | results])
    end
  end

  defp prepare_gate_context(:behavior_compatibility, %{read_behavior_snapshot: read} = context)
       when is_function(read, 0) do
    context
    |> Map.delete(:read_behavior_snapshot)
    |> Map.put(:behavior_snapshot, read.())
  end

  defp prepare_gate_context(:missing_policy, %{prepare_execution: prepare} = context)
       when is_function(prepare, 0) do
    %{missing: %MissingPolicyResult{} = missing} = prepared = prepare.()

    context
    |> Map.delete(:prepare_execution)
    |> Map.put(:missing_policy, missing)
    |> Map.put(:prepared_execution, prepared)
  end

  defp prepare_gate_context(_gate, context), do: context

  # ── gate 1: behavior compatibility ──────────────

  defp evaluate_gate(:behavior_compatibility, order, _plan, binding, context) do
    case Map.fetch(context, :behavior_snapshot) do
      {:ok, {:ok, %BehaviorState{} = behavior}} ->
        if BehaviorState.open?(behavior),
          do: behavior_compatibility_resolution(order, behavior, binding),
          else: GateResult.pass(:behavior_compatibility, order)

      {:ok, {:ok, nil}} ->
        GateResult.pass(:behavior_compatibility, order)

      {:ok, :absent} ->
        GateResult.pass_with_note(:behavior_compatibility, order, "no_explicit_behavior_snapshot")

      :error ->
        GateResult.pass_with_note(
          :behavior_compatibility,
          order,
          "behavior_snapshot_not_attached"
        )
    end
  end

  # ── gate 2: authority ───────────────────────────

  defp evaluate_gate(:authority, order, plan, binding, context) do
    capabilities = capability_names(plan)
    allowed = Map.get(context, :run_allowed_tools)
    attached? = Map.has_key?(context, :run_allowed_tools)
    grants = if is_list(allowed), do: allowed, else: []
    denied = if attached?, do: capabilities -- grants, else: []
    refs = %{capabilities: capabilities, risk_hint: plan.risk_hint}
    refs = if attached?, do: Map.put(refs, :allowed_tools, grants), else: refs

    if denied != [] do
      GateResult.block(
        :authority,
        order,
        :hard_block,
        "run_tool_not_allowed",
        "当前运行未获得工具授权：#{Enum.join(denied, ", ")}",
        input_refs: Map.put(refs, :denied_tools, denied),
        author_visible: true
      )
    else
      evaluate_risk_authority(order, plan, binding, attached?, refs)
    end
  end

  # ── gate 3: budget ──────────────────────────────

  defp evaluate_gate(:budget, order, plan, _binding, context) do
    case Map.get(context, :budget) do
      nil ->
        GateResult.pass_with_note(:budget, order, "run_budget_not_attached")

      %{} = budget ->
        budget_gate_result(order, plan, budget)
    end
  end

  # ── gate 4: toolbox availability ────────────────

  defp evaluate_gate(:toolbox_availability, order, plan, _binding, context) do
    resolver = Map.get(context, :capability_resolver) || (&CapabilityRegistry.dispatchable?/1)

    capability_names = capability_names(plan)
    unknown = Enum.reject(capability_names, fn name -> resolver.(name) end)

    if unknown == [] do
      GateResult.pass(:toolbox_availability, order, input_refs: %{capabilities: capability_names})
    else
      GateResult.block(
        :toolbox_availability,
        order,
        :recoverable_failure,
        "capability_not_registered",
        "capability not registered: #{Enum.join(unknown, ", ")}",
        input_refs: %{capabilities: unknown}
      )
    end
  end

  # ── gate 5: actual missing material ────────────

  defp evaluate_gate(:missing_policy, order, _plan, _binding, context) do
    case Map.get(context, :missing_policy) do
      %MissingPolicyResult{severity: :block, missing: [%{what: what, reason: reason} | _]} =
          missing ->
        code = "#{what}_#{reason}"

        GateResult.block(:missing_policy, order, :soft_block, code, code,
          input_refs: %{missing: missing.missing},
          author_visible: true
        )

      %MissingPolicyResult{severity: :block} = missing ->
        GateResult.block(
          :missing_policy,
          order,
          :soft_block,
          "material_policy_blocked",
          "material_policy_blocked",
          input_refs: %{missing: missing.missing},
          author_visible: true
        )

      %MissingPolicyResult{severity: :ok} ->
        GateResult.pass(:missing_policy, order)

      %MissingPolicyResult{severity: severity} ->
        GateResult.pass_with_note(:missing_policy, order, "material_policy:#{severity}")

      nil ->
        GateResult.pass_with_note(:missing_policy, order, "missing_policy_not_attached")
    end
  end

  # ── helpers ─────────────────────────────────────

  defp behavior_compatibility_resolution(order, behavior, binding) do
    behavior_ref = behavior.behavior_id

    if confirmed?(binding) and binding.behavior_ref == behavior_ref do
      GateResult.pass_with_note(
        :behavior_compatibility,
        order,
        "behavior_resolved_by_confirmation_binding",
        input_refs: %{behavior_ref: behavior_ref}
      )
    else
      GateResult.block(
        :behavior_compatibility,
        order,
        :soft_block,
        "open_behavior_requires_resolution",
        "an open author-blocking behavior must be resolved before a new action scope",
        input_refs: %{behavior_ref: behavior_ref}
      )
    end
  end

  defp evaluate_risk_authority(order, plan, binding, attached?, refs) do
    cond do
      not MicroPlan.high_risk?(plan) and attached? ->
        GateResult.pass(:authority, order, input_refs: refs)

      not MicroPlan.high_risk?(plan) ->
        GateResult.pass_with_note(:authority, order, "run_authority_not_attached",
          input_refs: refs
        )

      confirmed?(binding) ->
        GateResult.pass_with_note(:authority, order, "high_risk_resolved_by_confirmation_binding",
          input_refs: refs
        )

      true ->
        action_summaries = Enum.map_join(plan.proposed_actions, "；", & &1.summary)

        GateResult.block(
          :authority,
          order,
          :soft_block,
          "high_risk_requires_author_confirmation",
          "检测到高风险行动，需作者确认：#{action_summaries}",
          input_refs: refs,
          author_visible: true
        )
    end
  end

  defp capability_names(plan) do
    plan.proposed_actions
    |> Enum.filter(fn action ->
      is_map(action) and action[:action_type] == :capability_invocation
    end)
    |> Enum.map(fn action -> action[:target_ref] || action[:capability_name] end)
    |> Enum.reject(&blank?/1)
    |> Enum.uniq()
  end

  defp needs_tool?(plan) do
    Enum.any?(plan.proposed_actions, fn action ->
      is_map(action) and action[:action_type] == :capability_invocation
    end)
  end

  defp budget_gate_result(order, plan, budget) do
    remaining = map_get(budget, :remaining) || %{}
    tool_calls = map_get(remaining, :tool_calls)

    if needs_tool?(plan) and (not is_integer(tool_calls) or tool_calls <= 0) do
      GateResult.block(
        :budget,
        order,
        :recoverable_failure,
        "run_budget_tool_calls_exhausted",
        "agent run tool budget is exhausted or unavailable",
        input_refs: %{remaining: remaining}
      )
    else
      GateResult.pass_with_note(:budget, order, "run_budget_remaining",
        input_refs: %{remaining: remaining}
      )
    end
  end

  defp confirmed?(%ConfirmationBinding{} = binding), do: ConfirmationBinding.confirm?(binding)
  defp confirmed?(_binding), do: false

  defp normalize_context(context) when is_map(context), do: context
  defp normalize_context(_context), do: %{}

  defp map_get(map, key) when is_map(map) do
    case map do
      %{^key => value} -> value
      _ -> Map.get(map, Atom.to_string(key))
    end
  end

  defp map_get(_map, _key), do: nil

  defp blank?(nil), do: true
  defp blank?(""), do: true
  defp blank?(value) when is_binary(value), do: String.trim(value) == ""
  defp blank?(_value), do: false
end

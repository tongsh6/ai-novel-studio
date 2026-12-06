defmodule NovelApplication.AgentRunBudget do
  @moduledoc """
  唯一 run 入场资源政策与显式作者扩额。

  入场 grant 不由模型计划、局部交换次数或路由切换重新授予。
  既有实际入口数值见 UA-01 §6.1 / B91 §10.3。
  """

  alias NovelApplication.ContextPressure
  alias NovelApplication.ProviderActivityProjector
  alias NovelCommon.Contracts.ProviderRun
  alias NovelDomain.AgentRun
  alias NovelPersistence.ProviderRunLog

  @doc "执行动作共享当前 step owner，不把旧快照变成新授权。"
  def require_execution_owner(state, caller, %AgentRun{} = expected) do
    cond do
      not current_execution_task?(state, caller) ->
        {:error, :execution_task_not_current}

      not same_execution_scope?(state.run, expected) ->
        {:error, :execution_scope_stale}

      not execution_run_active?(state.run) ->
        {:error, :execution_run_interrupted}

      true ->
        :ok
    end
  end

  @doc "Measured maintenance shares the actual current worker and its frozen direction."
  def require_maintenance_owner(
        %{current_task_kind: %{type: :step}, run: %{phase: :executing}} = state,
        caller,
        expected
      ),
      do: require_execution_owner(state, caller, expected)

  def require_maintenance_owner(
        %{current_task_kind: %{type: :transcript_maintenance} = owner} = state,
        caller,
        expected
      ) do
    run = state.run

    cond do
      state.current_task_pid != caller or is_nil(state.current_task_ref) ->
        {:error, :execution_task_not_current}

      not same_run_scope?(run, expected) or run.status != owner.status ->
        {:error, :execution_scope_stale}

      run.interrupt_state.status in [:pause_requested, :cancel_requested] ->
        {:error, :execution_run_interrupted}

      true ->
        :ok
    end
  end

  def require_maintenance_owner(_state, _caller, _expected),
    do: {:error, :execution_task_not_current}

  @doc "新执行单位只由当前 task 的真实入场决定。"
  def admit_execution_unit(state, caller, %AgentRun{} = expected) do
    with :ok <- require_execution_owner(state, caller, expected) do
      admit_unit(state)
    end
  end

  defp admit_unit(state) do
    run = state.run

    cond do
      unit_admitted?(state) ->
        {:error, :execution_unit_already_admitted}

      AgentRun.execution_scope_exhausted?(run) ->
        {:error, :execution_budget_exhausted}

      true ->
        {:ok, put_in(run.consumed_budget.execution_steps, AgentRun.execution_steps(run) + 1)}
    end
  end

  @doc "实际工具动作由当前 task 按真实引用原子准入，不采用结果自报。"
  def admit_tool_actions(state, caller, %AgentRun{} = expected, actions) do
    with :ok <- require_execution_owner(state, caller, expected),
         {:ok, refs} <- tool_action_refs(actions),
         :ok <- require_new_tool_refs(state.events, refs),
         :ok <- require_tool_capacity(state.run, length(refs)),
         {:ok, run} <- ensure_tool_unit(state) do
      {:ok, update_in(run.consumed_budget.tool_calls, &(&1 + length(refs)))}
    end
  end

  # Native judgment does not reserve an execution unit for a possible action.
  # The first actual tool admission owns the unit; planned steps already own theirs.
  defp ensure_tool_unit(state) do
    if unit_admitted?(state), do: {:ok, state.run}, else: admit_unit(state)
  end

  defp unit_admitted?(state) do
    Enum.any?(
      state.events,
      &(&1.event_type == :execution_unit_admitted and &1.step_ref == state.run.current_step_ref)
    )
  end

  defp tool_action_refs(actions) when is_list(actions) and actions != [] do
    refs = Enum.map(actions, &map_get(&1, :ref))

    if Enum.all?(actions, &valid_tool_action?/1) and Enum.uniq(refs) == refs,
      do: {:ok, refs},
      else: {:error, :invalid_tool_admission}
  end

  defp tool_action_refs(_actions), do: {:error, :invalid_tool_admission}

  defp valid_tool_action?(%{ref: ref, tool_name: name}),
    do: is_binary(ref) and ref != "" and is_binary(name) and name != ""

  defp valid_tool_action?(_action), do: false

  defp require_new_tool_refs(events, refs) do
    if Enum.any?(
         events,
         &(&1.event_type == :tool_admitted and Enum.any?(refs, fn ref -> ref in &1.refs end))
       ),
       do: {:error, :tool_already_admitted},
       else: :ok
  end

  @doc "应用侧直接执行的读取/盘点/批量动作复用同一 runtime 准入；无 runtime 的独立操作无伪 run。"
  def admit_tools(snapshot, actions) when is_map(snapshot) do
    case Map.get(snapshot, :tool_admission) do
      admit when is_function(admit, 1) -> admit.(actions)
      nil -> :ok
    end
  end

  def admit_tool(snapshot, ref, tool_name),
    do: admit_tools(snapshot, [%{ref: ref, tool_name: tool_name}])

  @doc "函数只进入本地执行 options，不进入 ToolRequest 或模型 IR。"
  def tool_execution_options(snapshot, opts \\ []) do
    case Map.get(snapshot || %{}, :tool_admission) do
      admit when is_function(admit, 1) -> Keyword.put(opts, :tool_admission, admit)
      nil -> opts
    end
  end

  @doc "运行时实际 Provider 准入回调；额度由当前 Server 命令序决定。"
  def provider_owner?(snapshot) when is_map(snapshot),
    do: is_function(Map.get(snapshot, :provider_admission), 3)

  @doc "重规划额度只约束真实计划修订，不阻断普通执行/终局。"
  def replan_available?(%AgentRun{} = run),
    do: run.consumed_budget.replans < run.budget.max_replans

  def consume_replan(%AgentRun{} = run) do
    if replan_available?(run),
      do: {:ok, update_in(run.consumed_budget.replans, &(&1 + 1))},
      else: {:error, :replan_budget_exhausted}
  end

  defp current_execution_task?(state, caller),
    do: caller == state.current_task_pid and match?(%{type: :step}, state.current_task_kind)

  defp same_execution_scope?(run, expected),
    do: same_run_scope?(run, expected) and expected.current_step_ref == run.current_step_ref

  defp execution_run_active?(run),
    do:
      run.status == :running and
        run.interrupt_state.status not in [:pause_requested, :cancel_requested]

  @doc "当前 task 的真实 Provider 准入由所属 AgentRunServer 同步裁决。"
  def admission_callback(server, %AgentRun{} = expected) do
    fn initialized, context, source_check ->
      GenServer.call(
        server,
        {:admit_provider, expected, initialized, context, source_check},
        :infinity
      )
    end
  end

  @doc "只在 Server 的当前命令序中消费有效 grant；不能依赖调用方旧预算。"
  def admit_provider(
        state,
        caller,
        %AgentRun{} = expected,
        %ProviderRun{} = initialized,
        context,
        source_check
      ) do
    run = state.run

    cond do
      caller != state.current_task_pid or is_nil(state.current_task_ref) ->
        {:error, :provider_task_not_current}

      not same_run_goal?(run, expected, context) ->
        {:error, :provider_scope_stale}

      run.interrupt_state.status in [:pause_requested, :cancel_requested] ->
        {:error, :provider_run_interrupted}

      true ->
        with :ok <- ProviderActivityProjector.require_round_owner(state, initialized, context),
             {:ok, initialized} <- ContextPressure.admit_prepared(initialized) do
          admit_current_task(
            state.current_task_kind,
            run,
            expected,
            initialized,
            context,
            source_check
          )
        end
    end
  end

  defp admit_current_task(%{type: :step}, run, expected, initialized, context, nil) do
    if run.status == :running and run.phase == :executing and
         expected.current_step_ref == run.current_step_ref and
         context[:step_id] == run.current_step_ref do
      ProviderRunLog.admit_execution(initialized, context, run.budget.max_provider_calls)
    else
      {:error, :provider_task_not_current}
    end
  end

  # A source-owned summary may execute inside the current business worker,
  # but never takes that worker's physical call identity or its last grant.
  defp admit_current_task(%{type: :step}, run, expected, initialized, context, source_check)
       when is_function(source_check, 0) do
    refs = initialized.owner_refs

    if run.status == :running and run.phase == :executing and
         expected.current_step_ref == run.current_step_ref and
         is_nil(context[:step_id]) and
         refs[:operation] == "transcript_compaction" and
         refs[:maintenance_origin] == "request_preflight" do
      admit_preflight_summary(run, initialized, context, source_check)
    else
      {:error, :provider_task_not_current}
    end
  end

  defp admit_current_task(
         %{type: :transcript_maintenance} = task,
         run,
         _expected,
         initialized,
         context,
         source_check
       )
       when is_function(source_check, 0) do
    if is_nil(context[:step_id]) and task.goal_version == run.goal.version and
         task.status == run.status do
      ProviderRunLog.admit_operation(
        initialized,
        context,
        run.budget.max_provider_calls,
        source_check
      )
    else
      {:error, :provider_task_not_current}
    end
  end

  defp admit_current_task(_kind, _run, _expected, _initialized, _context, _source_check),
    do: {:error, :provider_task_not_current}

  defp admit_preflight_summary(run, initialized, context, source_check) do
    # The source claim and budget ceiling are checked in the same write
    # transaction. The current ordinary request keeps one actual slot.
    case ProviderRunLog.admit_operation(
           initialized,
           context,
           max(run.budget.max_provider_calls - 1, 0),
           source_check
         ) do
      {:error, :provider_budget_exhausted} -> {:error, :maintenance_provider_budget_exhausted}
      result -> result
    end
  end

  defp same_run_goal?(run, expected, context) do
    same_run_scope?(run, expected) and context[:agent_run_id] == run.run_id and
      Enum.all?([:workspace_id, :work_id, :session_id, :parent_turn_ref], fn key ->
        Map.get(context, key) == Map.get(run, key)
      end)
  end

  defp same_run_scope?(run, expected) do
    expected.goal.version == run.goal.version and expected.run_id == run.run_id and
      Enum.all?([:workspace_id, :work_id, :session_id, :parent_turn_ref], fn key ->
        Map.get(expected, key) == Map.get(run, key)
      end)
  end

  @doc "实际 Provider 资源状态；未知派发占用与消费分离，缺少根授权时可用额度保持未知。"
  @spec provider_usage(String.t(), map()) ::
          {:ok, map()} | {:error, :provider_accounting_unavailable}
  def provider_usage(run_id, budget) when is_binary(run_id) do
    %{consumed: consumed, reserved: reserved} = usage = ProviderRunLog.budget_usage(run_id)
    limit = map_get(budget, :max_provider_calls)
    available = if is_integer(limit) and limit >= 0, do: max(limit - consumed - reserved, 0)
    {:ok, Map.put(usage, :available, available)}
  rescue
    _error in [DBConnection.ConnectionError, DBConnection.OwnershipError, Exqlite.Error] ->
      {:error, :provider_accounting_unavailable}
  end

  @doc "消费快照只是同一次账本读取的投影，不能作为派发授权。"
  @spec reconcile_provider_usage(AgentRun.t()) ::
          {:ok, AgentRun.t(), map()} | {:error, :provider_accounting_unavailable}
  def reconcile_provider_usage(%AgentRun{} = run) do
    with {:ok, usage} <- provider_usage(run.run_id, run.budget) do
      {:ok, %{run | consumed_budget: %{run.consumed_budget | provider_calls: usage.consumed}},
       usage}
    end
  end

  @doc "当前执行单位交付与累计预算从同一次真实 Provider 事实读取派生。"
  def reconcile_step_usage(%AgentRun{} = run, step_ref) do
    %{budget: usage, step: step} =
      ProviderRunLog.execution_usage(run.run_id, step_ref)

    {:ok, put_in(run.consumed_budget.provider_calls, usage.consumed), step}
  rescue
    _error in [DBConnection.ConnectionError, DBConnection.OwnershipError, Exqlite.Error] ->
      {:error, :provider_accounting_unavailable}
  end

  @doc "工具预算仅供实际工具动作准入；串行 run 内批量调用按实际需要的槽位数核定。"
  def remaining_tool_calls(run) when is_map(run) do
    budget = map_get(run, :budget) || %{}
    consumed = map_get(run, :consumed_budget) || %{}
    limit = map_get(budget, :max_tool_calls)
    used = map_get(consumed, :tool_calls)
    if is_integer(limit) and is_integer(used), do: max(limit - used, 0)
  end

  @spec require_tool_capacity(map(), non_neg_integer()) ::
          :ok | {:error, {:tool_budget_exhausted, pos_integer()}}
  def require_tool_capacity(_run, 0), do: :ok

  def require_tool_capacity(run, demand) when is_integer(demand) and demand > 0 do
    remaining = remaining_tool_calls(run)

    if is_integer(remaining) and remaining >= demand,
      do: :ok,
      else: {:error, {:tool_budget_exhausted, demand}}
  end

  @default_hard_caps %{
    max_steps: 50,
    max_tool_calls: 50,
    max_provider_calls: 100,
    max_replans: 1
  }

  # CP0 已核定的实际入场额度；不是任务必须消费的调用次数。
  # tuple: {execution units, tools, providers, replans, pending artifacts}
  @entry_grants %{
    profile_routing: {28, 6, 33, 1, 3},
    tool_confirmation: {4, 1, 15, 0, 3},
    tool_confirmation_action: {4, 1, 14, 0, 3},
    ledger_reconciliation: {4, 4, 6, 1, 1},
    fact_inventory: {4, 2, 7, 1, 60}
  }

  @doc "Validate the actual author restriction; malformed limits must not silently grant defaults."
  def qualify_author_limits(nil), do: {:ok, nil}

  def qualify_author_limits(limits) when is_map(limits) and map_size(limits) == 1 do
    case map_get(limits, :max_steps) do
      value when is_integer(value) and value > 0 -> {:ok, %{max_steps: value}}
      _ -> {:error, :invalid_author_limits}
    end
  end

  def qualify_author_limits(_), do: {:error, :invalid_author_limits}

  @doc "根任务已准入额度；作者显式执行单位限制可以收紧，不由自然语言猜测。"
  @spec entry(atom(), map() | nil) :: map()
  def entry(profile, author_limits \\ nil) do
    {steps, tools, providers, replans, pending} = Map.fetch!(@entry_grants, profile)

    grant = %{
      max_steps: steps,
      max_tool_calls: tools,
      max_provider_calls: providers,
      max_replans: replans,
      max_pending_artifacts: pending
    }

    case map_get(author_limits, :max_steps) do
      value when is_integer(value) and value > 0 ->
        grant
        |> Map.put(:author_max_steps, value)
        |> Map.put(:max_steps, min(steps, value))

      _ ->
        grant
    end
  end

  @doc "作者在真实停等点补充方向的既有一次 retry 授权，不越根硬帽。"
  def authorized_steer_retry(%AgentRun{} = run) do
    added = %{max_replans: 1, max_provider_calls: 3, max_tool_calls: 1}
    target = Map.merge(run.budget, added, fn _key, current, delta -> current + delta end)

    if within_hard_caps?(target),
      do: {:ok, target, added},
      else: {:error, :hard_cap_reached}
  end

  @doc "扩额以现根授权及持久物理占用为事实，不把未知占用写成已消费。"
  @spec authorized_expand(AgentRun.t(), [map()], term(), non_neg_integer()) ::
          {:ok, map()} | {:error, term()}
  def authorized_expand(%AgentRun{} = run, plan_steps, mode, required_tools \\ 0) do
    with {:ok, usage} <- provider_usage(run.run_id, run.budget) do
      authorized_expand(run.budget, run.consumed_budget, usage, plan_steps, mode, required_tools)
    end
  end

  defguardp non_negative_count(value) when is_integer(value) and value >= 0

  @doc """
  Expand a run budget after an explicit author recovery action.

  Recovery modes retain the existing grant policy for execution and closure.
  The actual blocked batch demand is the minimum tool grant. All grants are
  absolute-hard-cap checked and leave `max_replans` unchanged. The returned budget carries an override marker so a later plan
  patch does not re-apply an older author step cap.
  """
  @spec authorized_expand(
          map(),
          map(),
          map(),
          [map()],
          :next_step
          | :remaining_plan
          | {:steps, pos_integer()}
          | {:single_step, pos_integer()},
          non_neg_integer()
        ) ::
          {:ok, map()} | {:error, :hard_cap_reached | :invalid_recovery_mode}
  def authorized_expand(
        existing,
        consumed,
        %{consumed: actual, reserved: reserved},
        plan_steps,
        mode,
        required_tools \\ 0
      )
      when is_map(existing) and is_map(consumed) and is_list(plan_steps) and
             non_negative_count(actual) and non_negative_count(reserved) and
             non_negative_count(required_tools) do
    with {:ok, {step_delta, tool_delta, provider_delta}} <- recovery_delta(plan_steps, mode) do
      steps = consumed_value(consumed, :execution_steps)
      tools = consumed_value(consumed, :tool_calls)
      providers = actual + reserved

      target =
        expanded_grant(
          existing,
          mode,
          {steps + step_delta, tools + max(tool_delta, required_tools),
           providers + provider_delta}
        )

      if within_hard_caps?(target) do
        {:ok, Map.merge(existing, target)}
      else
        {:error, :hard_cap_reached}
      end
    end
  end

  defp expanded_grant(existing, mode, {steps, tools, providers}) do
    %{
      max_steps: max(map_get(existing, :max_steps) || 0, steps),
      max_tool_calls: max(map_get(existing, :max_tool_calls) || 0, tools),
      max_provider_calls: max(map_get(existing, :max_provider_calls) || 0, providers),
      max_replans: map_get(existing, :max_replans) || @default_hard_caps.max_replans,
      author_budget_override: true,
      author_budget_override_mode: NovelApplication.AgentRunRecoveryPolicy.mode_label(mode)
    }
  end

  # step delta 额外 +1：执行完选中步骤后还要一次收束/完成判断。
  defp recovery_delta(_plan_steps, :next_step), do: {:ok, {2, 2, 3}}
  defp recovery_delta([], _mode), do: {:error, :invalid_recovery_mode}

  defp recovery_delta(_plan_steps, {:steps, count})
       when is_integer(count) and count > 0 do
    {:ok, {count + 1, count + 1, count * 2 + 1}}
  end

  defp recovery_delta(_plan_steps, {:single_step, count})
       when is_integer(count) and count > 0 do
    {:ok, {2, 1, 2}}
  end

  defp recovery_delta(plan_steps, :remaining_plan) do
    count = length(plan_steps)
    {:ok, {count + 1, count + 1, count * 2 + 1}}
  end

  defp recovery_delta(_plan_steps, _mode), do: {:error, :invalid_recovery_mode}

  defp consumed_value(map, key) do
    case map_get(map, key) do
      value when is_integer(value) and value >= 0 -> value
      _ -> 0
    end
  end

  defp within_hard_caps?(budget) do
    budget.max_steps <= @default_hard_caps.max_steps and
      budget.max_tool_calls <= @default_hard_caps.max_tool_calls and
      budget.max_provider_calls <= @default_hard_caps.max_provider_calls
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil
end

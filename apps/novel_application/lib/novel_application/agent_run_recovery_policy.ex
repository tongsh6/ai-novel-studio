defmodule NovelApplication.AgentRunRecoveryPolicy do
  @moduledoc """
  Pure checkpoint, scope, version and author continuation semantics shared by recovery consumers.
  Execution ownership and persistence remain with the recovery orchestrator.
  """

  alias NovelApplication.ActionValidator
  alias NovelApplication.AgentRunFlows.TurnBinding
  alias NovelCommon.Contracts.AgentEvent
  alias NovelDomain.AuthorActionInput

  @doc "Budget actions are offered for the actual stopped round, never a consumed counter."
  def budget_action(run, anchor, mode) when is_integer(anchor) and anchor > 0 do
    {type, label} = action_names(mode)
    id = "#{type}:#{run.run_id}:#{anchor}"
    turn_ref = TurnBinding.checkpoint_turn_id(run, :budget)

    %{
      action_id: id,
      action_type: type,
      label_key: label,
      source_turn_ref: turn_ref,
      target_ref: run.run_id,
      enabled: true,
      idempotency_key: "idem:#{turn_ref}:#{id}",
      trace_ref: "decision_trace:#{turn_ref}"
    }
  end

  defp action_names(:next_step), do: {"agent_run_budget_next_step", "agentRunBudget.next_step"}

  defp action_names(:remaining_plan),
    do: {"agent_run_budget_remaining_plan", "agentRunBudget.remaining_plan"}

  defp action_names(:selected_steps),
    do: {"agent_run_budget_selected_steps", "agentRunBudget.selected_steps"}

  defp action_names({:selected_steps, _refs}), do: action_names(:selected_steps)

  defp action_names({:steps, count}),
    do: {"agent_run_budget_next_steps_#{count}", "agentRunBudget.next_steps"}

  defp action_names({:single_step, count}),
    do: {"agent_run_budget_single_step_#{count}", "agentRunBudget.single_step"}

  def budget_action_type?("agent_run_budget_" <> _suffix), do: true
  def budget_action_type?(_other), do: false

  def budget_mode(%AuthorActionInput{action_type: "agent_run_budget_next_step"}), do: :next_step

  def budget_mode(%AuthorActionInput{action_type: "agent_run_budget_remaining_plan"}),
    do: :remaining_plan

  def budget_mode(%AuthorActionInput{
        action_type: "agent_run_budget_selected_steps",
        payload: payload
      })
      when is_map(payload) do
    case Map.get(payload, "step_refs", Map.get(payload, :step_refs)) do
      refs when is_list(refs) and refs != [] ->
        if Enum.all?(refs, &(is_binary(&1) and &1 != "")) and Enum.uniq(refs) == refs,
          do: {:selected_steps, refs},
          else: :invalid_recovery_mode

      _ ->
        :invalid_recovery_mode
    end
  end

  def budget_mode(%AuthorActionInput{action_type: "agent_run_budget_next_steps_" <> count}),
    do: count_mode(:steps, count)

  def budget_mode(%AuthorActionInput{action_type: "agent_run_budget_single_step_" <> count}),
    do: count_mode(:single_step, count)

  def budget_mode(_input), do: :invalid_recovery_mode

  defp count_mode(kind, count) do
    case Integer.parse(count) do
      {number, ""} when number > 0 -> {kind, number}
      _ -> :invalid_recovery_mode
    end
  end

  @doc "The live owner's actual offered decision surface and stopped round authorize continuation."
  def validate_budget_action(state, input, mode) do
    with {"stopped", anchor} <- AgentEvent.latest_round(state.events),
         expected <- budget_action(state.run, anchor, mode),
         true <- input.action_id == expected.action_id,
         true <- input.idempotency_key == expected.idempotency_key,
         true <-
           input.source_turn_ref == expected.source_turn_ref and
             input.target_ref == expected.target_ref,
         :ok <- ActionValidator.validate(input, state.final_turn_result) do
      :ok
    else
      _ -> {:error, :stale_budget_action}
    end
  end

  @doc "The author continuation descriptor supplies the receipt and committed event, not execution authority."
  def continuation(mode) do
    {summary, reasons, count, payload} =
      case mode do
        :next_step ->
          {"已按你的授权再执行一步。", ["next_step"], 1, %{mode: "next_step"}}

        :remaining_plan ->
          {"已按你的授权执行当前计划的剩余步骤。", ["remaining_plan"], nil, %{mode: "remaining_plan"}}

        {:steps, count} ->
          {"已按你的授权执行接下来 #{count} 步。", ["steps", "step_count_#{count}"], count,
           %{mode: "steps", step_count: count}}
      end

    %{
      label: mode_label(mode),
      summary: summary,
      reasons: reasons,
      step_count: count,
      payload: payload
    }
  end

  def selection(mode, count) do
    {label, summary, reasons} =
      case mode do
        "selected_steps" ->
          {"selected_steps", "已按你的授权执行选中的 #{count} 个步骤。", ["selected_steps"]}

        {:single_step, index} ->
          {"single_step", "已按你的授权只执行第 #{index} 步。", ["single_step", "step_index_#{index}"]}
      end

    %{
      label: label,
      summary: summary,
      reasons: reasons,
      step_count: count,
      payload: %{mode: label, step_count: count}
    }
  end

  def mode_label({:steps, count}), do: "steps:#{count}"
  def mode_label({:single_step, count}), do: "single_step:#{count}"
  def mode_label(mode), do: Atom.to_string(mode)

  def latest_awaiting_reason_codes(events) when is_list(events) do
    case Enum.reverse(events) |> Enum.find(&(&1.event_type == :awaiting_author)) do
      nil -> []
      event -> event.reason_codes || []
    end
  end

  def stale_waiting?(events), do: "stale_resume" in latest_awaiting_reason_codes(events)

  def reason(record, task, opts) do
    forced = Map.get(opts, :force_stale, false)
    runtime_live? = Map.get(opts, :runtime_live?, false)
    ref_reason = stale_ref_mismatch_reason(record, opts)
    checkpoint_reason = stale_checkpoint_version_reason(task)
    fact_reason = stale_fact_revision_reason(task, opts)
    version_reason = stale_version_mismatch_reason(record, task, opts)

    cond do
      forced ->
        "forced_stale_recovery"

      is_binary(ref_reason) ->
        ref_reason

      is_binary(checkpoint_reason) ->
        checkpoint_reason

      is_binary(fact_reason) ->
        fact_reason

      is_binary(version_reason) ->
        version_reason

      not runtime_live? ->
        "durable_runtime_not_live"

      true ->
        nil
    end
  end

  defp stale_ref_mismatch_reason(record, opts) do
    cond do
      ref_mismatch?(Map.get(opts, :requested_work_id), record.work_id) ->
        "work_ref_mismatch"

      ref_mismatch?(Map.get(opts, :requested_session_id), record.session_id) ->
        "session_ref_mismatch"

      true ->
        nil
    end
  end

  defp stale_checkpoint_version_reason(task) do
    task_run = task.checkpoint_data && task.checkpoint_data["agent_run"]

    case task_run && task_run["checkpoint_version"] do
      version when version in [2, 3] -> nil
      nil -> "checkpoint_version_missing"
      _other -> "checkpoint_version_mismatch"
    end
  end

  defp stale_fact_revision_reason(task, opts) do
    task_run = (task.checkpoint_data && task.checkpoint_data["agent_run"]) || %{}

    cond do
      version_mismatch?(Map.get(opts, :work_revision), Map.get(task_run, "work_revision")) ->
        "work_revision_mismatch"

      version_mismatch?(Map.get(opts, :target_revision), Map.get(task_run, "target_revision")) ->
        "target_revision_mismatch"

      target_ref_missing?(Map.get(task_run, "target_revision_ref"), opts) ->
        "target_ref_missing"

      true ->
        nil
    end
  end

  defp stale_version_mismatch_reason(record, task, opts) do
    record_goal_version = record_goal_version(record)
    task_run = task.checkpoint_data && task.checkpoint_data["agent_run"]

    cond do
      version_mismatch?(Map.get(opts, :goal_version), record_goal_version) ->
        "goal_version_mismatch"

      version_mismatch?(task_run && task_run["goal_version"], record_goal_version) ->
        "checkpoint_goal_version_mismatch"

      version_mismatch?(task_run && task_run["plan_version"], record.plan_version) ->
        "checkpoint_plan_version_mismatch"

      true ->
        nil
    end
  end

  def label("durable_runtime_not_live"),
    do: "后端运行进程已不存在，已从检查点恢复并等待作者确认"

  def label("goal_version_mismatch"),
    do: "恢复目标版本已变化，等待作者确认"

  def label("checkpoint_goal_version_mismatch"),
    do: "检查点目标版本与运行记录不一致，等待作者确认"

  def label("checkpoint_version_missing"),
    do: "恢复检查点缺少版本信息，等待作者确认"

  def label("checkpoint_version_mismatch"),
    do: "恢复检查点版本与当前运行语义不一致，等待作者确认"

  def label("work_revision_mismatch"),
    do: "恢复时作品事实版本已变化，等待作者确认"

  def label("target_revision_mismatch"),
    do: "恢复目标版本已变化，等待作者确认"

  def label("target_ref_missing"),
    do: "恢复目标已不存在，等待作者确认"

  def label("forced_stale_recovery"),
    do: "恢复状态需要作者重新确认"

  def label("work_ref_mismatch"),
    do: "恢复目标作品与运行记录不一致，等待作者确认"

  def label("session_ref_mismatch"),
    do: "恢复目标会话与运行记录不一致，等待作者确认"

  def label(_reason), do: "恢复状态已过期，等待作者确认"

  defp record_goal_version(%{goal_version: version}) when is_integer(version), do: version

  defp record_goal_version(%{goal: %{"version" => version}}) when is_integer(version),
    do: version

  defp record_goal_version(%{goal: %{version: version}}) when is_integer(version), do: version
  defp record_goal_version(_record), do: nil

  defp version_mismatch?(expected, actual) do
    case {integer_value(expected), integer_value(actual)} do
      {expected_int, actual_int} when is_integer(expected_int) and is_integer(actual_int) ->
        expected_int != actual_int

      _other ->
        false
    end
  end

  defp target_ref_missing?(target_ref, opts) do
    target_ref = nonblank(target_ref)

    cond do
      is_nil(target_ref) ->
        false

      Map.has_key?(opts, :target_ref_exists?) ->
        Map.get(opts, :target_ref_exists?) == false

      is_list(Map.get(opts, :available_target_refs)) ->
        target_ref not in Map.get(opts, :available_target_refs)

      true ->
        false
    end
  end

  defp integer_value(value) when is_integer(value), do: value

  defp integer_value(value) when is_binary(value) do
    case Integer.parse(value) do
      {parsed, ""} -> parsed
      _other -> nil
    end
  end

  defp integer_value(_value), do: nil

  defp ref_mismatch?(expected, actual)
       when is_binary(expected) and expected != "" and is_binary(actual) and actual != "",
       do: expected != actual

  defp ref_mismatch?(_expected, _actual), do: false

  defp nonblank(value) when is_binary(value) do
    if String.trim(value) == "", do: nil, else: value
  end

  defp nonblank(_value), do: nil
end

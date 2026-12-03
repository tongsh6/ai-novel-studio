defmodule NovelApplication.AgenticNextStepPlanner do
  @moduledoc """
  将主 Agent 的实际工具决策转换为受限 MicroPlan。固定维护流程使用本模块挂载计划元数据，
  保存真实程序导航位置；创作计划按已提交的读取与交付回执投影进度。
  """

  alias NovelAgent.AgentTaskProfileRegistry
  alias NovelDomain.{AgentNextStepDecision, MicroPlan}

  @doc "把已验证的执行建议和真实步骤 Frame 转为现役 MicroPlan；仍须经过后续执行门。"
  def micro_plan(
        run,
        sequence,
        %AgentNextStepDecision{decision_type: :execute_step} = decision,
        frame
      ) do
    tool = decision.target_tool_ref

    if AgentTaskProfileRegistry.allowed_tool?(run.profile_ref, tool) do
      action =
        Map.merge(
          %{
            action_id: "act_#{run.run_id}_#{sequence}_#{tool}",
            action_type: :capability_invocation,
            summary: decision.summary,
            target_ref: tool,
            write_intent: decision.write_intent,
            risk_hint: decision.risk_hint
          },
          AgentNextStepDecision.execution_parameters(decision)
        )

      {:ok,
       %MicroPlan{
         plan_id: "mp_#{run.run_id}_#{sequence}",
         turn_id: frame.turn_id,
         frame_ref: frame.frame_id,
         plan_goal: %{summary: decision.summary},
         risk_hint: decision.risk_hint,
         proposed_actions: [action],
         required_capabilities: [tool]
       }}
    else
      {:error, {:tool_not_allowed_by_profile, tool}}
    end
  end

  def micro_plan(_run, _sequence, _decision, _frame), do: {:error, :execution_decision_required}

  @doc "仅机械流程实际提供导航位置时写入/恢复游标。"
  def checkpoint_cursor(%{profile_ref: "judgment_loop_v1"}, _stage), do: nil

  def checkpoint_cursor(_run, stage) when is_map(stage) do
    case Map.get(stage, :agent_plan_cursor, Map.get(stage, "agent_plan_cursor")) do
      cursor when is_integer(cursor) and cursor >= 0 -> cursor
      _ -> nil
    end
  end

  def checkpoint_cursor(_run, _stage), do: nil

  @doc "当前机械计划导航位置。"
  @spec plan_cursor(map() | nil) :: non_neg_integer()
  def plan_cursor(stage_state) when is_map(stage_state) do
    case Map.get(stage_state, :agent_plan_cursor) || Map.get(stage_state, "agent_plan_cursor") do
      value when is_integer(value) and value >= 0 ->
        value

      value when is_binary(value) ->
        case Integer.parse(value) do
          {cursor, ""} when cursor >= 0 -> cursor
          _ -> 0
        end

      _ ->
        0
    end
  end

  def plan_cursor(_stage_state), do: 0

  def with_plan_meta({:execute, step_fun, decision}, meta),
    do: {:execute, step_fun, decision, planner_meta(meta)}

  def with_plan_meta({:execute, step_fun, decision, existing_meta}, meta),
    do: {:execute, step_fun, decision, merge_meta(existing_meta, meta)}

  def with_plan_meta({:complete, decision}, meta),
    do: {:complete, decision, planner_meta(meta)}

  def with_plan_meta({:complete, decision, existing_meta}, meta),
    do: {:complete, decision, merge_meta(existing_meta, meta)}

  def with_plan_meta({:await_author, decision}, meta),
    do: {:await_author, decision, planner_meta(meta)}

  def with_plan_meta({:await_author, decision, existing_meta}, meta),
    do: {:await_author, decision, merge_meta(existing_meta, meta)}

  def with_plan_meta(result, _meta), do: result

  # Only plan metadata belongs here. Local request counts are neither a plan
  # decision nor an actual resource fact.
  defp planner_meta(meta) when is_map(meta),
    do:
      Map.drop(meta, [
        :provider_call_count,
        "provider_call_count",
        :tool_call_count,
        "tool_call_count"
      ])

  defp planner_meta(_meta), do: %{}

  defp merge_meta(existing_meta, meta),
    do: Map.merge(planner_meta(existing_meta), planner_meta(meta))
end

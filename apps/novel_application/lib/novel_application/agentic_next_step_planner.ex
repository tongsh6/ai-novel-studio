defmodule NovelApplication.AgenticNextStepPlanner do
  @moduledoc """
  AgentRun next-step 结果的计划元数据挂载工具。

  帧纪元退役（2026-07-18 回顾 B-2）：原"模型逐步选步"决策器（`next_decision` 族，
  ADR-0023 逐步选步模式）随判断纪元被机械 cursor + 判断②取代，生产零消费后删除；
  本模块持有计划导航读取及各 flow next_step_planner 出口的共用元数据挂载。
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

  @doc "当前计划导航位置。独立于 run 的累计资源消费。"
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

  @doc "A genuine model question or capability gap ends the revision exchange, not a plan revision."
  def revision_terminal(run, sequence, judgment, meta) do
    gap? = judgment.action == "capability_gap"
    {result, trace} = NovelApplication.AuthorQuestion.turn_result(run, judgment)

    codes =
      if(gap?, do: ["goal_unfulfilled", "capability_gap"], else: ["plan_revision_await_author"]) ++
        Map.get(meta, :reason_codes, []) ++ judgment.reason_codes

    with {:ok, decision} <-
           AgentNextStepDecision.new(%{
             decision_id: "and_#{run.run_id}_#{sequence}_revision_terminal",
             run_ref: run.run_id,
             sequence: sequence,
             decision_type: if(gap?, do: :no_progress, else: :await_author),
             summary: judgment.narrative,
             target_tool_ref: nil,
             write_intent: :none,
             risk_hint: :medium,
             reason_codes: Enum.uniq(Enum.reject(codes, &(&1 == "agent_plan_revised"))),
             observation_refs: [],
             evaluation_of_last: %{advanced: false, plan_holds: false, new_constraint: nil},
             confidence: 1.0
           }) do
      meta =
        Map.merge(meta, %{
          turn_result: result,
          decision_trace: trace,
          author_narrative_source: judgment.narrative_source
        })

      {if(gap?, do: :complete, else: :await_author), decision, planner_meta(meta)}
    end
  end

  @spec with_plan_meta(term(), map() | nil) :: term()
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

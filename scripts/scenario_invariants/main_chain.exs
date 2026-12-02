defmodule ScenarioInvariants.MainChain do
  @moduledoc """
  三个内容不变量共用的真实主链入口和正式交付事件收集。
  不合并结果、不从最后一句回复推断产物，也不消费其它 run 的事件。
  """

  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelPersistence.PlanningMissionRepo

  @timeout_ms 120_000

  def run(input, provider_execution) do
    # These scenarios create real isolated works. The accepted mission belongs
    # to the same run transaction, so use the real work-level read/write ports.
    input =
      input
      |> Map.put_new(:planning_mission_reader, &PlanningMissionRepo.get_mission/1)
      |> Map.put_new(:planning_mission_writer, &PlanningMissionRepo.put_tentative/2)

    with {:ok, spec} <-
           DialoguePlanningService.plan_agent_run(
             input,
             NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
             provider_execution
           ),
         :ok <-
           AgentRunService.subscribe_events(spec.run_attrs.work_id, spec.run_attrs.session_id),
         {:ok, run_id} <-
           AgentRunService.start_bounded(
             spec.run_attrs,
             interaction_input: spec.interaction_input,
             interaction_store: spec.interaction_store,
             next_step_planner: spec.next_step_planner
           ) do
      await_deliveries(run_id, @timeout_ms)
    end
  end

  def await_deliveries(run_id, timeout_ms) do
    deadline = System.monotonic_time(:millisecond) + timeout_ms
    receive_deliveries(run_id, deadline, [])
  end

  defp receive_deliveries(run_id, deadline, deliveries) do
    remaining = max(deadline - System.monotonic_time(:millisecond), 0)

    receive do
      {:agent_event, %{run_ref: ^run_id, event_type: type} = event}
      when type in [:run_failed, :run_cancelled] ->
        {:error, {type, Map.get(event, :summary)}}

      {:agent_event, %{run_ref: ^run_id, event_type: type} = event}
      when type in [:artifact_created, :turn_result_ready] ->
        case Map.get(event, :payload) do
          %{turn_result: result} when is_map(result) ->
            receive_deliveries(run_id, deadline, [result | deliveries])

          _ ->
            {:error, :missing_delivery_result}
        end

      {:agent_event, %{run_ref: ^run_id, event_type: type}}
      when type in [:run_completed, :awaiting_author] ->
        {:ok, Enum.reverse(deliveries)}

      {:agent_event, %{run_ref: ^run_id}} ->
        receive_deliveries(run_id, deadline, deliveries)
    after
      remaining -> {:error, :agent_run_timeout}
    end
  end
end

defmodule NovelApplication.AgentFinalizer do
  @moduledoc """
  TurnResult 的运行事实白名单投影。运行态与身份只来自实际 AgentRun 或持久行，
  业务回应、调用方摘要和旧交付都不能预测或覆盖运行事实。
  """

  alias NovelDomain.AgentRun
  alias NovelPersistence.Schemas.AgentRunRecord

  @run_fields ~w(run_mode status phase parent_turn_ref profile_ref trigger
                 long_run_task_ref plan_ref plan_version)a

  @spec attach_run_summary(map() | nil, AgentRun.t() | AgentRunRecord.t()) :: map() | nil
  def attach_run_summary(nil, _run), do: nil

  def attach_run_summary(turn_result, %AgentRun{run_id: id} = run) when is_map(turn_result),
    do: put_summary(turn_result, run, id)

  def attach_run_summary(turn_result, %AgentRunRecord{id: id} = run) when is_map(turn_result),
    do: put_summary(turn_result, run, id)

  @doc "A later finalizer is not the producer of an already executed tool result."
  def execution_step_ref({:ok, %{turn_result: %{trace_summary: trace}}}, current, events)
      when is_map(trace) do
    request_id = Map.get(trace, :tool_request_id) || Map.get(trace, "tool_request_id")

    Enum.find_value(events, current, fn
      %{event_type: :tool_admitted, step_ref: ref, refs: refs} when is_binary(ref) ->
        if is_binary(request_id) and request_id in refs, do: ref

      _ ->
        nil
    end)
  end

  def execution_step_ref(_result, current, _events), do: current

  @doc "Replace the local exchange estimate before the actual result is committed."
  def attach_step_execution(
        {:ok, %{turn_result: turn_result} = facts},
        step_ref,
        provider_usage,
        events
      )
      when is_map(turn_result) and is_binary(step_ref) do
    tool_calls =
      events
      |> Enum.filter(&(&1.event_type == :tool_admitted and &1.step_ref == step_ref))
      |> Enum.flat_map(& &1.refs)
      |> Enum.uniq()
      |> length()

    trace = Map.get(turn_result, :trace_summary) || %{}

    trace =
      trace
      |> Map.drop(["execution_counts", "execution_count_scope"])
      |> Map.put(:execution_counts, Map.put(provider_usage, :tool_calls, tool_calls))
      |> Map.put(:execution_count_scope, %{kind: "agent_step", step_ref: step_ref})

    {:ok, %{facts | turn_result: Map.put(turn_result, :trace_summary, trace)}}
  end

  def attach_step_execution(result, _step_ref, _usage, _events), do: result

  defp put_summary(turn_result, run, id) do
    summary = run |> Map.take(@run_fields) |> Map.put(:run_id, id)

    turn_result
    |> Map.delete("agent_run")
    |> Map.put(:agent_run, summary)
  end
end

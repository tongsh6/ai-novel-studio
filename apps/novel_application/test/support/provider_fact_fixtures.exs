defmodule NovelApplication.TestProviderFactFixtures do
  @moduledoc false
  import ExUnit.Assertions

  def record_source_attempt!(run_id, step_ref) do
    record = NovelPersistence.AgentRunLog.get_run(run_id)

    record_dispatched_fixture!(%{
      run_id: record.id,
      workspace_id: record.workspace_id,
      work_id: record.work_id,
      session_id: record.session_id,
      parent_turn_ref: record.parent_turn_ref,
      current_step_ref: step_ref,
      goal: %{version: record.goal["version"]},
      budget: %{max_provider_calls: record.budget["max_provider_calls"]}
    })
  end

  # Result-commit fixtures seed an explicit admitted physical attempt before returning a step.
  # No production result count is used to construct these facts; Gateway behavior has separate tests.
  def reserve_fixture!(run, purpose \\ :planner) do
    alias NovelCommon.Contracts.ProviderRun
    alias NovelPersistence.ProviderRunLog

    context = %{
      agent_run_id: run.run_id,
      workspace_id: run.workspace_id,
      work_id: run.work_id,
      session_id: run.session_id,
      parent_turn_ref: run.parent_turn_ref,
      step_id: run.current_step_ref,
      purpose: purpose
    }

    call_ref = NovelFoundation.ID.unique("pcall")

    physical = %ProviderRun{
      provider_run_id: NovelFoundation.ID.unique("prun"),
      provider_call_ref: call_ref,
      purpose: purpose,
      execution_mode: :event_stream,
      status: :initialized,
      provider_id: "deterministic-fixture",
      model: "fixture-model",
      owner_refs:
        Map.merge(context, %{
          goal_version: run.goal.version,
          runtime_admission: "agent_run",
          logical_step_ref: call_ref,
          attempt_index: 1
        })
    }

    assert :ok = ProviderRunLog.admit_execution(physical, context, run.budget.max_provider_calls)
    {physical, context}
  end

  def record_dispatched_fixture!(run, purpose \\ :planner) do
    alias NovelCommon.Contracts.ProviderEvent
    alias NovelPersistence.ProviderRunLog
    {physical, context} = reserve_fixture!(run, purpose)

    {:ok, dispatch} =
      ProviderEvent.new(%{
        event_id: physical.provider_run_id <> ":1",
        provider_run_ref: physical.provider_run_id,
        sequence: 1,
        event_type: :progress,
        visibility: :developer,
        summary: "fixture: observed transport dispatch",
        payload: %{phase: "request_dispatched"},
        refs: [physical.provider_call_ref]
      })

    assert :ok =
             ProviderRunLog.record_execution(
               %{provider_run: %{physical | status: :completed}, events: [dispatch]},
               context
             )

    physical
  end
end

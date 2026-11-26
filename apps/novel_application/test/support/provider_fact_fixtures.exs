defmodule NovelApplication.TestProviderFactFixtures do
  @moduledoc false
  import ExUnit.Assertions

  # Result-commit fixtures seed an explicit admitted physical attempt before returning a step.
  # No production result count is used to construct these facts; Gateway behavior has separate tests.
  def record_dispatched_fixture!(run, purpose \\ :planner) do
    alias NovelCommon.Contracts.{ProviderEvent, ProviderRun}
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

    physical = %ProviderRun{
      provider_run_id: NovelFoundation.ID.unique("prun"),
      provider_call_ref: NovelFoundation.ID.unique("pcall"),
      purpose: purpose,
      execution_mode: :event_stream,
      status: :initialized,
      provider_id: "deterministic-fixture",
      model: "fixture-model",
      owner_refs:
        Map.merge(context, %{goal_version: run.goal.version, runtime_admission: "agent_run"})
    }

    assert :ok = ProviderRunLog.admit_execution(physical, context, run.budget.max_provider_calls)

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

  # 正式流程测试除应用态断言外，还要核对唯一事实边界真实落下的 run/event/output
end

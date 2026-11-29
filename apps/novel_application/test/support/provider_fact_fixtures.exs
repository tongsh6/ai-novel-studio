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

  # Real Gateway fixtures share the same observed admission/settlement contract.
  def start_run(run, planner) do
    parent = self()

    attrs =
      NovelApplication.TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        if event.event_type in [:run_completed, :run_failed, :awaiting_author],
          do: send(parent, {:terminal, event.event_type})
      end)

    assert {:ok, run_id} =
             NovelApplication.AgentRunService.start_bounded(attrs, next_step_planner: planner)

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
  end

  def capture(callback) do
    Application.put_env(:novel_application, :compaction_summary_test_provider, fn _ir,
                                                                                  _params,
                                                                                  ctx ->
      assert %{status: "initialized"} =
               NovelPersistence.ProviderRunLog.get_run(ctx.provider_run_id)

      callback.(ctx)
    end)
  end

  def complete_decision(run, sequence) do
    {:ok, decision} =
      NovelDomain.AgentNextStepDecision.new(%{
        decision_id: "settlement-" <> run.run_id,
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :goal_satisfied,
        summary: "test goal complete",
        reason_codes: ["test_goal_satisfied"]
      })

    decision
  end

  def assert_usage(run, consumed, reserved) do
    assert NovelPersistence.ProviderRunLog.budget_usage(run.run_id) == %{
             consumed: consumed,
             reserved: reserved
           }

    assert {:ok, state} = NovelApplication.AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.provider_calls == consumed

    assert NovelPersistence.AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] ==
             consumed
  end

  # 配对：同一次调用的 event 与 output 必须指向同一 run 和 provider_call_ref。
  def assert_provider_fact_pairs(agent_run_id) when is_binary(agent_run_id) do
    runs = NovelPersistence.ProviderRunLog.list_runs(agent_run_id)
    assert runs != []

    Enum.each(runs, fn run ->
      assert run.agent_run_id == agent_run_id

      events = NovelPersistence.ProviderRunLog.list_events(run.id)
      output = NovelPersistence.ProviderRunLog.get_output(run.id)

      Enum.each(events, fn event ->
        assert event.provider_run_id == run.id
        assert event.provider_call_ref == run.provider_call_ref
        assert event.agent_run_id == agent_run_id
      end)

      assert is_map(output)
      assert output.provider_run_id == run.id
      assert output.provider_call_ref == run.provider_call_ref
      assert output.agent_run_id == agent_run_id
    end)

    runs
  end

  def assert_step_execution_counts(turn_result, state, calls, model_steps) do
    trace = turn_result.trace_summary

    assert trace.execution_counts == %{
             provider_calls: calls,
             provider_attempts: calls,
             provider_reserved: 0,
             model_steps: model_steps,
             tool_calls: 1
           }

    # The third unit generated the result; the fourth is only finalization.
    assert trace.execution_count_scope ==
             %{kind: "agent_step", step_ref: Enum.at(state.run.completed_step_refs, 2)}
  end
end

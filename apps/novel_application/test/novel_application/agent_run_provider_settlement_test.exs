Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunProviderSettlementTest do
  @moduledoc "CP1b.2: real Gateway and persistent execution facts, independent of planner result counters."
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.{AdapterExecution, Execution, Result}

  alias NovelApplication.{
    AgentRunService,
    ProviderActivityProjector,
    TestAgentEventRelay,
    TestAgentRunCleanup,
    TestTranscriptCompaction
  }

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Operation
  alias NovelDomain.AgentNextStepDecision
  alias NovelPersistence.{AgentRunLog, ProviderRunLog}

  # Reuse the existing deterministic Gateway adapter and shared sandbox fixture.
  setup do: TestTranscriptCompaction.setup()

  test "terminal settlement ignores a contradictory result count", %{
    run: run,
    dependency: dependency
  } do
    capture(fn ctx ->
      AdapterExecution.materialize_result({:ok, Result.new("one response")}, ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    start_run(run, fn active, sequence, snapshot ->
      assert {:ok, _} = execute(active, snapshot, dependency)
      {:complete, complete_decision(active, sequence), %{provider_call_count: 7}}
    end)

    assert_receive {:terminal, :run_completed}, 2_000
    assert_usage(run, 1, 0)
  end

  test "ordinary task death after dispatch preserves the actual consumed slot", %{
    run: run,
    dependency: dependency
  } do
    capture(fn ctx ->
      AdapterExecution.emit_events(ctx, AdapterExecution.initial_events(ctx), :running)
      exit(:test_transport_task_lost)
    end)

    start_run(run, fn active, _sequence, snapshot ->
      execute(active, snapshot, dependency)
      flunk("lost task unexpectedly returned")
    end)

    assert_receive {:terminal, :run_failed}, 2_000
    assert_usage(run, 1, 0)
  end

  test "unknown attempt remains occupied but is not reported as consumed", %{
    run: run,
    dependency: dependency
  } do
    capture(fn ctx ->
      AdapterExecution.emit_events(ctx, AdapterExecution.prepared_events(ctx), :running)
      exit(:test_transport_outcome_unknown)
    end)

    start_run(run, fn active, _sequence, snapshot ->
      execute(active, snapshot, dependency)
      flunk("lost task unexpectedly returned")
    end)

    assert_receive {:terminal, :run_failed}, 2_000
    assert_usage(run, 0, 1)
  end

  test "local rejection before dispatch cannot consume a slot even when result claims one", %{
    run: run,
    dependency: dependency
  } do
    capture(fn ctx ->
      AdapterExecution.materialize_not_dispatched(
        {:error, %{type: :invalid_request, message: "rejected locally", retryable: false}},
        ctx
      )
    end)

    start_run(run, fn active, _sequence, snapshot ->
      assert {:error, _} = execute(active, snapshot, dependency)
      {:error, :local_rejection, %{provider_call_count: 1}}
    end)

    assert_receive {:terminal, :run_failed}, 2_000
    assert_usage(run, 0, 0)
  end

  test "live state projects actual admission and dispatch before task completion",
       %{run: run, dependency: dependency} do
    parent = self()
    run = %{run | budget: %{run.budget | max_provider_calls: 2}}

    capture(fn ctx ->
      prepared = AdapterExecution.prepared_events(ctx)
      AdapterExecution.emit_events(ctx, prepared, :running)
      send(parent, {:prepared, self()})

      receive do
        :dispatch -> :ok
      end

      initial = AdapterExecution.initial_events(ctx)
      AdapterExecution.emit_events(ctx, Enum.drop(initial, length(prepared)), :running)
      send(parent, :dispatched)

      receive do
        :finish -> :ok
      end

      AdapterExecution.materialize_result({:ok, Result.new("one response")}, ctx,
        initial_events: initial,
        emit: :terminal
      )
    end)

    start_run(run, fn active, sequence, snapshot ->
      assert {:ok, _} = execute(active, snapshot, dependency)
      {:complete, complete_decision(active, sequence)}
    end)

    assert_receive {:prepared, worker}, 2_000

    try do
      assert {:ok, before} = AgentRunService.state(run.run_id)
      assert before.current_task?
      assert before.provider_usage == %{consumed: 0, reserved: 1, available: 1}
      assert before.run.consumed_budget.provider_calls == 0

      send(worker, :dispatch)
      assert_receive :dispatched, 2_000
      assert {:ok, after_dispatch} = AgentRunService.state(run.run_id)
      assert after_dispatch.current_task?
      assert after_dispatch.provider_usage == %{consumed: 1, reserved: 0, available: 1}
      assert after_dispatch.run.consumed_budget.provider_calls == 1
      assert AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] == 0
    after
      send(worker, :dispatch)
      send(worker, :finish)
    end

    assert_receive {:terminal, :run_completed}, 2_000
    assert_usage(run, 1, 0)
  end

  defp start_run(run, planner) do
    parent = self()

    attrs =
      TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        if event.event_type in [:run_completed, :run_failed],
          do: send(parent, {:terminal, event.event_type})
      end)

    assert {:ok, run_id} = AgentRunService.start_bounded(attrs, next_step_planner: planner)
    TestAgentRunCleanup.register_run(run_id)
  end

  defp capture(callback) do
    Application.put_env(:novel_application, :compaction_summary_test_provider, fn _ir,
                                                                                  _params,
                                                                                  ctx ->
      assert %{status: "initialized"} = ProviderRunLog.get_run(ctx.provider_run_id)
      callback.(ctx)
    end)
  end

  defp execute(run, snapshot, dependency) do
    request =
      Operation.text_operation(%{
        profile_ref: "conversation_turn_v1",
        run: RequestIR.run_envelope(run),
        text: "test persistent provider settlement"
      })

    dependency
    |> ProviderActivityProjector.with_stage_sink(snapshot, purpose: :planner)
    |> Execution.execute(request)
  end

  defp complete_decision(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "settlement-" <> run.run_id,
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :goal_satisfied,
        summary: "test goal complete",
        reason_codes: ["test_goal_satisfied"]
      })

    decision
  end

  defp assert_usage(run, consumed, reserved) do
    assert ProviderRunLog.budget_usage(run.run_id) == %{consumed: consumed, reserved: reserved}
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.provider_calls == consumed
    assert AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] == consumed
  end
end

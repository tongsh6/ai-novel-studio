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

  alias NovelApplication.AgentRunFlows.ReadonlyBatchContext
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

  test "explicit recovery grants additional capacity above unresolved occupancy", %{
    run: run,
    dependency: dependency
  } do
    parent = self()

    plan = %{
      plan_id: "budget-plan",
      steps: [
        %{step_id: "first", target_tool_ref: "read_character", description: "read"},
        %{step_id: "second", target_tool_ref: "read_character", description: "continue"}
      ]
    }

    run = %{
      run
      | plan: plan,
        plan_ref: plan.plan_id,
        budget: %{run.budget | max_provider_calls: 1, max_steps: 4, max_tool_calls: 4}
    }

    capture(fn _ -> flunk("denied reservation reached provider") end)

    start_run(run, fn active, sequence, snapshot ->
      if sequence == 1 do
        {:ok, decision} =
          AgentNextStepDecision.new(%{
            decision_id: "reserve-" <> active.run_id,
            run_ref: active.run_id,
            sequence: sequence,
            decision_type: :execute_step,
            summary: "prepare",
            target_tool_ref: "read_character",
            write_intent: :none,
            risk_hint: :low,
            reason_codes: ["test_execution"]
          })

        step = fn current, _, _ ->
          NovelApplication.TestProviderFactFixtures.reserve_fixture!(current)
          {:ok, %{stage_state: %{agent_plan_cursor: 1}}}
        end

        {:execute, step, decision}
      else
        if active.budget.max_provider_calls == 1 do
          assert {:error,
                  %{
                    error: %{
                      type: :provider_execution_not_admitted,
                      reason: :provider_budget_exhausted
                    }
                  }} =
                   execute(active, snapshot, dependency)

          {:error, :requested_provider_not_admitted}
        else
          send(parent, {:continued, active.budget.max_provider_calls})
          {:complete, complete_decision(active, sequence)}
        end
      end
    end)

    assert_receive {:terminal, :awaiting_author}, 2_000
    assert {:ok, stopped} = AgentRunService.state(run.run_id)
    assert stopped.provider_usage == %{consumed: 0, reserved: 1, available: 0}

    assert {:ok, %{budget: budget}} =
             AgentRunService.author_budget_action(
               run.run_id,
               run.work_id,
               run.session_id,
               :next_step
             )

    # The existing next-step grant covers three more calls, not three including the old reservation.
    assert budget.max_provider_calls == 4
    assert_receive {:continued, 4}, 2_000
    assert_receive {:terminal, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.provider_usage == %{consumed: 0, reserved: 1, available: 3}
  end

  test "provider quota zero does not block a real readonly batch and its zero-tool finalization",
       %{run: run} do
    assert_readonly_batch(run, 4)
  end

  test "readonly batch requires all four tool slots before the first read", %{run: run} do
    assert_readonly_batch(run, 3)
  end

  defp assert_readonly_batch(run, tool_limit) do
    parent = self()

    readers =
      Map.new([:work_profile, :characters, :rules, :stats], fn key ->
        {key,
         fn ->
           send(parent, {:read, key})
           %{}
         end}
      end)

    plan = %{
      plan_id: "read-only",
      steps: [
        %{step_id: "read", target_tool_ref: "readonly_batch", description: "read"},
        %{step_id: "finalize", target_tool_ref: "readonly_batch", description: "finalize"}
      ]
    }

    run = %{
      run
      | profile_ref: "readonly_batch_context_v1",
        plan: plan,
        plan_ref: plan.plan_id,
        authority_scope: %{production_write: false, allowed_tools: ["readonly_batch"]},
        budget: %{run.budget | max_provider_calls: 0, max_tool_calls: tool_limit, max_steps: 4}
    }

    start_run(
      run,
      ReadonlyBatchContext.next_step_planner(%{readers: readers})
    )

    if tool_limit < 4 do
      assert_receive {:terminal, :awaiting_author}, 2_000
      refute_receive {:read, _}, 20
      assert {:ok, state} = AgentRunService.state(run.run_id)
      assert state.run.consumed_budget.tool_calls == 0

      assert {:ok, %{budget: budget}} =
               AgentRunService.author_budget_action(
                 run.run_id,
                 run.work_id,
                 run.session_id,
                 :next_step
               )

      assert budget.max_tool_calls == 4
    end

    for key <- [:work_profile, :characters, :rules, :stats],
        do: assert_receive({:read, ^key}, 2_000)

    assert_receive {:terminal, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 4
    assert state.provider_usage.consumed == 0
    assert state.provider_usage.reserved == 0
    assert ProviderRunLog.list_runs(run.run_id) == []
  end

  test "zero tool quota still allows an actual model-only action", %{
    run: run,
    dependency: dependency
  } do
    run = %{run | budget: %{run.budget | max_provider_calls: 1, max_tool_calls: 0}}

    capture(fn ctx ->
      AdapterExecution.materialize_result({:ok, Result.new("answer")}, ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    start_run(run, fn active, sequence, snapshot ->
      assert {:ok, _} = execute(active, snapshot, dependency)
      {:complete, complete_decision(active, sequence)}
    end)

    assert_receive {:terminal, :run_completed}, 2_000
    assert_usage(run, 1, 0)
  end

  defp start_run(run, planner) do
    parent = self()

    attrs =
      TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        if event.event_type in [:run_completed, :run_failed, :awaiting_author],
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

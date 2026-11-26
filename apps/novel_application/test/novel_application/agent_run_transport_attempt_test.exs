Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunTransportAttemptTest do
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
  alias NovelPersistence.{AgentRunLog, ProviderRunLog, Repo}

  setup do: TestTranscriptCompaction.setup()

  test "proved non-dispatch can retry within a single logical request and the original grant", %{
    run: run,
    dependency: dependency
  } do
    run =
      start(run, dependency, 1, fn
        1, ctx -> not_dispatched(ctx)
        2, ctx -> success(ctx)
      end)

    assert_receive {:terminal, :run_completed}, 2_000
    assert_receive {:request, first}
    assert_receive {:request, second}
    assert first == second
    refute_receive {:request, _}, 30

    [one, two] = attempts(run)
    assert one.status == "failed"
    assert two.status == "completed"
    assert one.owner_refs["logical_step_ref"] == one.provider_call_ref
    assert two.owner_refs["logical_step_ref"] == one.provider_call_ref
    assert one.provider_call_ref != two.provider_call_ref
    assert_usage(run, 1)
    assert one.owner_refs["round_start_sequence"] == 1
    assert two.owner_refs["round_start_sequence"] == 1
  end

  test "same non-dispatch evidence does not produce an unbounded free retry loop", %{
    run: run,
    dependency: dependency
  } do
    run = start(run, dependency, 1, fn _, ctx -> not_dispatched(ctx) end)

    assert_receive {:terminal, :run_failed}, 2_000
    [first, second] = attempts(run)
    assert first.owner_refs["logical_step_ref"] == second.owner_refs["logical_step_ref"]
    assert_usage(run, 0)
  end

  test "a dispatched timeout is not evidence of safe replay", %{run: run, dependency: dependency} do
    run =
      start(run, dependency, 3, fn _, ctx ->
        AdapterExecution.materialize_result(
          {:error, %{type: :timeout, message: "unknown remote result", retryable: true}},
          ctx,
          initial_events: AdapterExecution.initial_events(ctx)
        )
      end)

    assert_receive {:terminal, :run_failed}, 2_000
    [only] = attempts(run)
    assert only.owner_refs["logical_step_ref"] == only.provider_call_ref
    assert_usage(run, 1)
  end

  test "a safe connection failure that actually started is charged and retry must reenter admission",
       %{
         run: run,
         dependency: dependency
       } do
    run = start(run, dependency, 1, fn _, ctx -> refused(ctx) end)

    assert_receive {:terminal, :awaiting_author}, 2_000
    [only] = attempts(run)
    assert only.status == "failed"
    assert_usage(run, 1)
  end

  test "a separate new semantic request has a separate logical identity", %{
    run: run,
    dependency: dependency
  } do
    capture(fn _, ctx -> success(ctx) end)

    run =
      launch(run, 2, fn active, sequence, snapshot ->
        assert {:ok, _} = execute(active, snapshot, dependency, "first request")
        assert {:ok, _} = execute(active, snapshot, dependency, "second request")
        {:complete, complete_decision(active, sequence)}
      end)

    assert_receive {:terminal, :run_completed}, 2_000
    [one, two] = ProviderRunLog.list_runs(run.run_id)

    for attempt <- [one, two] do
      assert attempt.owner_refs["logical_step_ref"] == attempt.provider_call_ref
      assert attempt.owner_refs["attempt_index"] == 1
    end

    assert one.provider_call_ref != two.provider_call_ref
    assert_usage(run, 2)
  end

  test "known connection failure can be retried but response evidence overrides a claimed safe failure",
       %{
         run: run,
         dependency: dependency
       } do
    run =
      start(run, dependency, 3, fn
        1, ctx ->
          refused(ctx)

        2, ctx ->
          initial = AdapterExecution.initial_events(ctx)
          chunk = AdapterExecution.chunk_event!(ctx, length(initial) + 1, content_length: 2)

          AdapterExecution.materialize_result({:error, refusal_error()}, ctx,
            initial_events: initial ++ [chunk]
          )
      end)

    assert_receive {:terminal, :run_failed}, 2_000
    [first, second] = attempts(run)
    assert first.owner_refs["logical_step_ref"] == second.owner_refs["logical_step_ref"]
    assert_usage(run, 2)
  end

  test "a failed attempt must be durably settled before replay is admitted", %{
    run: run,
    dependency: dependency
  } do
    run =
      start(run, dependency, 3, fn _, ctx ->
        # The adapter can return proof to its caller without publishing it to the
        # real persistent event sink. This must not authorize another attempt.
        AdapterExecution.materialize_result(
          {:error, %{type: :connection_refused, message: "not dispatched", retryable: true}},
          ctx,
          initial_events: AdapterExecution.not_dispatched_events(ctx),
          emit: :none
        )
      end)

    assert_receive {:terminal, :run_failed}, 2_000
    [only] = attempts(run)
    assert only.status == "initialized"
    assert ProviderRunLog.budget_usage(run.run_id) == %{consumed: 0, reserved: 1}
    assert_receive {:request, _}
    refute_receive {:request, _}, 30
  end

  test "cancellation after proven failure prevents replay", %{run: run, dependency: dependency} do
    run =
      start(run, dependency, 3, fn _, ctx ->
        failure = not_dispatched(ctx)
        Execution.cancel(ctx.cancellation_token)
        failure
      end)

    assert_receive {:terminal, :run_failed}, 2_000
    [_only] = attempts(run)
    assert_usage(run, 0)
  end

  test "real provider attempts join distinct persisted rounds without resetting the grant", %{
    run: run,
    dependency: dependency
  } do
    parent = self()

    capture(fn _, ctx ->
      row = ProviderRunLog.get_run(ctx.provider_run_id)
      anchor = row.owner_refs["round_start_sequence"]
      events = AgentRunLog.list_events(run.run_id)
      start = Enum.find(events, &(&1.sequence == anchor))
      send(parent, {:round_at_dispatch, anchor, start && start.payload["round_boundary"]})
      success(ctx)
    end)

    run =
      launch(run, 3, fn active, sequence, snapshot ->
        if active.goal.version == 1 do
          assert {:ok, _} = execute(active, snapshot, dependency, "first request")
          assert {:ok, _} = execute(active, snapshot, dependency, "second request")

          decision =
            %{complete_decision(active, sequence) | decision_type: :await_author}

          {:await_author, decision}
        else
          assert {:ok, _} = execute(active, snapshot, dependency, "third request")
          {:complete, complete_decision(active, sequence)}
        end
      end)

    assert_receive {:terminal, :awaiting_author}, 2_000
    assert_receive {:round_at_dispatch, 1, "started"}
    assert_receive {:round_at_dispatch, 1, "started"}
    assert {:ok, %{goal_version: 2}} = AgentRunService.steer(run.run_id, "新的创作方向")
    assert_receive {:round_at_dispatch, next_anchor, "started"}, 2_000
    assert next_anchor > 1
    assert_receive {:terminal, :run_completed}, 2_000

    events = AgentRunLog.list_events(run.run_id)
    boundaries = Enum.filter(events, &Map.has_key?(&1.payload, "round_boundary"))

    assert Enum.map(
             boundaries,
             &{&1.event_type, &1.payload["round_boundary"], &1.payload["round_start_sequence"]}
           ) == [
             {"run_started", "started", 1},
             {"awaiting_author", "stopped", 1},
             {"run_resumed", "started", next_anchor},
             {"run_completed", "stopped", next_anchor}
           ]

    assert Enum.frequencies_by(
             ProviderRunLog.list_runs(run.run_id),
             & &1.owner_refs["round_start_sequence"]
           ) ==
             %{1 => 2, next_anchor => 1}

    assert_usage(run, 3)
    assert AgentRunLog.get_run(run.run_id).budget["max_provider_calls"] == 3
  end

  test "a zero-provider round still has start and stop facts", %{run: run} do
    run =
      launch(run, 1, fn active, sequence, _ ->
        {:complete, complete_decision(active, sequence)}
      end)

    assert_receive {:terminal, :run_completed}, 2_000
    assert ProviderRunLog.list_runs(run.run_id) == []

    boundaries = AgentRunLog.list_events(run.run_id)

    assert Enum.any?(
             boundaries,
             &(&1.event_type == "run_started" and &1.payload["round_boundary"] == "started")
           )

    assert %{
             event_type: "run_completed",
             payload: %{"round_boundary" => "stopped", "round_start_sequence" => 1}
           } =
             AgentRunLog.latest_round_boundary(run.run_id)

    assert_usage(run, 0)
  end

  test "a physical provider dispatch is refused without its persisted round boundary", %{
    run: run,
    dependency: dependency
  } do
    Repo.query!("""
    CREATE TRIGGER reject_round_start BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'run_started'
    BEGIN SELECT RAISE(ABORT, 'round start unavailable'); END
    """)

    try do
      run = start(run, dependency, 1, fn _, ctx -> success(ctx) end)
      assert_receive {:terminal, :run_failed}, 2_000
      refute_receive {:request, _}, 30
      assert ProviderRunLog.list_runs(run.run_id) == []
    after
      Repo.query!("DROP TRIGGER reject_round_start")
    end
  end

  defp start(run, dependency, grant, responder) do
    capture(responder)

    launch(run, grant, fn active, sequence, snapshot ->
      case execute(active, snapshot, dependency, "original request") do
        {:ok, _} -> {:complete, complete_decision(active, sequence)}
        {:error, %{error: reason}} -> {:error, reason}
      end
    end)
  end

  defp capture(responder) do
    parent = self()
    counter = :counters.new(1, [])

    Application.put_env(:novel_application, :compaction_summary_test_provider, fn ir,
                                                                                  _params,
                                                                                  ctx ->
      assert %{status: "initialized"} = ProviderRunLog.get_run(ctx.provider_run_id)
      send(parent, {:request, ir})
      :counters.add(counter, 1, 1)
      responder.(:counters.get(counter, 1), ctx)
    end)
  end

  defp launch(run, grant, planner) do
    parent = self()
    run = %{run | budget: %{run.budget | max_provider_calls: grant}}

    attrs =
      TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        if event.event_type in [:run_completed, :run_failed, :awaiting_author],
          do: send(parent, {:terminal, event.event_type})
      end)

    assert {:ok, run_id} = AgentRunService.start_bounded(attrs, next_step_planner: planner)
    TestAgentRunCleanup.register_run(run_id)
    run
  end

  defp execute(run, snapshot, dependency, text) do
    request =
      Operation.text_operation(%{
        profile_ref: "conversation_turn_v1",
        run: RequestIR.run_envelope(run),
        text: text
      })

    dependency
    |> ProviderActivityProjector.with_stage_sink(snapshot, purpose: :planner)
    |> Execution.execute(request)
  end

  defp complete_decision(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "transport-" <> run.run_id,
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :goal_satisfied,
        summary: "test goal complete",
        reason_codes: ["test_goal_satisfied"]
      })

    decision
  end

  defp not_dispatched(ctx) do
    AdapterExecution.materialize_not_dispatched(
      {:error, %{type: :connection_refused, message: "failed before transport", retryable: true}},
      ctx
    )
  end

  defp refusal_error do
    %{
      type: :connection_refused,
      message: "connection was not established",
      retryable: true,
      details: %{transport_outcome: :connection_not_established}
    }
  end

  defp refused(ctx) do
    AdapterExecution.materialize_result({:error, refusal_error()}, ctx,
      initial_events: AdapterExecution.initial_events(ctx)
    )
  end

  defp success(ctx) do
    AdapterExecution.materialize_result({:ok, Result.new("one response")}, ctx,
      initial_events: AdapterExecution.initial_events(ctx)
    )
  end

  defp attempts(run) do
    rows = ProviderRunLog.list_runs(run.run_id) |> Enum.sort_by(& &1.owner_refs["attempt_index"])
    assert Enum.map(rows, & &1.owner_refs["attempt_index"]) == Enum.to_list(1..length(rows))
    rows
  end

  defp assert_usage(run, consumed) do
    assert ProviderRunLog.budget_usage(run.run_id) == %{consumed: consumed, reserved: 0}
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.provider_calls == consumed
    assert AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] == consumed
  end
end

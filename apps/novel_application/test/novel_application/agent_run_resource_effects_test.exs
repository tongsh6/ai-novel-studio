Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunResourceEffectsTest do
  use ExUnit.Case, async: false

  alias NovelApplication.{
    AgentRunService,
    TestAgentEventRelay,
    TestAgentRunCleanup,
    TestTranscriptCompaction
  }

  alias NovelDomain.AgentNextStepDecision
  alias NovelPersistence.{AgentRunLog, Repo}

  setup do: TestTranscriptCompaction.setup()

  test "actual revision is committed before the revised execution and survives worker loss", %{
    run: run
  } do
    parent = self()
    run = %{run | budget: %{run.budget | max_replans: 1}}

    start_run(run, fn current, sequence, _ ->
      {:execute, blocking_step(parent), revision(current, sequence)}
    end)

    assert_receive {:entered, worker}, 2_000

    try do
      record = AgentRunLog.get_run(run.run_id)
      assert record.consumed_budget["replans"] == 1
      assert record.plan_version == 2
      assert [event] = revision_events(run)
      assert event.payload["plan_version"] == 2
    after
      send(worker, :die)
    end

    assert_receive {:event, :run_failed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.replans == 1
    assert length(revision_events(run)) == 1
  end

  test "a proposed revision cannot start work when its own grant is exhausted", %{run: run} do
    parent = self()
    run = %{run | budget: %{run.budget | max_replans: 0}}

    start_run(run, fn current, sequence, _ ->
      step = fn _, _, _ ->
        send(parent, :revised_effect)
        {:ok, %{loop_status: :completed}}
      end

      {:execute, step, revision(current, sequence)}
    end)

    assert_receive {:event, :awaiting_author, event}, 2_000
    assert "replan_budget_exhausted" in event.reason_codes
    refute_receive :revised_effect, 30
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.plan_version == 1
    assert state.run.consumed_budget.replans == 0
    assert revision_events(run) == []

    assert {:ok, _} = AgentRunService.steer(run.run_id, "confirm a further revision")
    assert_receive {:event, :budget_expanded, grant}, 2_000
    assert grant.payload.budget.max_replans == 1
    assert_receive :revised_effect, 2_000
    assert_receive {:event, :run_completed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.replans == 1
    assert state.run.plan_version == 2
  end

  test "revision transaction failure does not admit its action or consume a revision", %{run: run} do
    parent = self()

    Repo.query!("""
    CREATE TRIGGER reject_replan_admission BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'plan_revised'
    BEGIN SELECT RAISE(ABORT, 'replan admission unavailable'); END
    """)

    try do
      start_run(run, fn current, sequence, _ ->
        {:execute, blocking_step(parent), revision(current, sequence)}
      end)

      assert_receive {:event, :run_failed, _}, 2_000
      refute_receive {:entered, _}, 30
      assert {:ok, state} = AgentRunService.state(run.run_id)
      assert state.run.consumed_budget.replans == 0
      assert state.run.plan_version == 1
      assert revision_events(run) == []
    after
      Repo.query!("DROP TRIGGER reject_replan_admission")
    end
  end

  test "step result cannot manufacture replan consumption", %{run: run} do
    start_run(run, fn current, sequence, _ ->
      step = fn _, _, _ -> {:ok, %{loop_status: :completed, replan_count: 99}} end
      {:execute, step, decision(current, sequence)}
    end)

    assert_receive {:event, :run_completed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.replans == 0
    assert revision_events(run) == []
  end

  test "candidate cap leaves a real read and subsequent goal decision available", %{run: run} do
    parent = self()
    run = capped_run(run)

    start_run(run, fn current, sequence, _ ->
      step = fn _, _, _ ->
        send(parent, :read_executed)
        {:ok, %{loop_status: :completed}}
      end

      {:execute, step, decision(current, sequence)}
    end)

    assert_receive :read_executed, 2_000
    assert_receive {:event, :run_completed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.pending_artifact_refs == ["pending-existing"]
  end

  test "candidate cap stops an additional tentative write without inventing goal satisfaction", %{
    run: run
  } do
    parent = self()

    start_run(capped_run(run), fn current, sequence, _ ->
      step = fn _, _, _ ->
        send(parent, :extra_candidate)
        {:ok, %{loop_status: :completed}}
      end

      {:execute, step, %{decision(current, sequence) | write_intent: :tentative}}
    end)

    assert_receive {:event, :awaiting_author, event}, 2_000
    assert "candidate_budget_exhausted" in event.reason_codes
    refute_receive :extra_candidate, 30
    refute_receive {:event, :run_completed, _}, 30
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.pending_artifact_refs == ["pending-existing"]
    assert state.run.consumed_budget.execution_steps == 0
  end

  defp capped_run(run),
    do: %{
      run
      | pending_artifact_refs: ["pending-existing"],
        budget: %{run.budget | max_pending_artifacts: 1}
    }

  defp blocking_step(parent) do
    fn _, _, _ ->
      send(parent, {:entered, self()})

      receive do
        :die -> exit(:revision_worker_lost)
      end
    end
  end

  defp decision(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "effect-#{run.run_id}-#{sequence}",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :execute_step,
        summary: "test operation",
        target_tool_ref: "read_character",
        write_intent: :none,
        risk_hint: :low,
        reason_codes: ["effect_test"]
      })

    decision
  end

  defp revision(run, sequence) do
    %{
      decision(run, sequence)
      | evaluation_of_last: %{advanced: false, plan_holds: false, new_constraint: "new evidence"},
        plan_revision: %{plan_version: 2, revision_reason: "new evidence"}
    }
  end

  defp start_run(run, planner) do
    parent = self()

    attrs =
      TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        send(parent, {:event, event.event_type, event})
      end)

    assert {:ok, id} = AgentRunService.start_bounded(attrs, next_step_planner: planner)
    TestAgentRunCleanup.register_run(id)
  end

  defp revision_events(run),
    do: Enum.filter(AgentRunLog.list_events(run.run_id), &(&1.event_type == "plan_revised"))
end

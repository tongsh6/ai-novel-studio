Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunExecutionUnitsTest do
  @moduledoc "B91: execution units are admitted facts, not plan cursor values."
  use ExUnit.Case, async: false

  alias NovelApplication.{
    AgentRunService,
    TestAgentEventRelay,
    TestAgentRunCleanup,
    TestTranscriptCompaction
  }

  alias NovelDomain.{AgentNextStepDecision, AgentStep}
  alias NovelPersistence.{AgentRunLog, LongRunTaskLog, Repo}

  setup do: TestTranscriptCompaction.setup()

  test "a unit is committed before its effect and remains consumed after task death", %{run: run} do
    parent = self()
    run = with_plan(run, ["a"], 1)

    start_run(run, fn active, sequence, _snapshot ->
      step = fn current, _, _ ->
        send(parent, {:entered, current.current_step_ref, self()})

        receive do
          :die -> exit(:unit_worker_lost)
        end
      end

      {:execute, step, decision(active, sequence, :execute_step)}
    end)

    assert_receive {:entered, step_ref, worker}, 2_000

    try do
      assert AgentRunLog.get_run(run.run_id).consumed_budget["execution_steps"] == 1
      assert [admission] = admitted_events(run.run_id)
      assert admission.step_id == step_ref
      assert admission.payload["execution_steps"] == 1
    after
      send(worker, :die)
    end

    assert_receive {:run_event, :run_failed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.execution_steps == 1
    assert state.run.completed_step_refs == []
    assert AgentRunLog.get_run(run.run_id).consumed_budget["execution_steps"] == 1
    assert length(admitted_events(run.run_id)) == 1
  end

  test "author-selected plans retain cumulative consumption and navigate the new plan", %{
    run: run
  } do
    parent = self()
    run = with_plan(run, ["a", "b", "c", "d"], 1)
    start_run(run, navigation_planner(parent))

    assert_receive {:executed, "a"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 1, ["b", "c", "d"])

    assert {:ok, %{budget: grant}} = recover(run, {:selected_steps, ["c"]})
    assert grant.max_steps == 3
    assert_receive {:executed, "c"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 2, ["b", "d"])

    assert {:ok, %{budget: grant}} = recover(run, {:single_step, 2})
    assert grant.max_steps == 4
    assert_receive {:executed, "d"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 3, ["b"])

    assert {:ok, _} = recover(run, :next_step)
    assert_receive {:executed, "b"}, 2_000
    assert_receive {:run_event, :run_completed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.execution_steps == 4
    assert AgentRunLog.get_run(run.run_id).consumed_budget["execution_steps"] == 4
    assert length(admitted_events(run.run_id)) == 4
    refute_receive {:executed, _}, 30
  end

  for {mode, plan, expected, terminal} <- [
        {:next_step, ["a", "b"], ["b"], :run_completed},
        {{:selected_steps, ["b", "c"]}, ["a", "b", "c"], ["b", "c"], :run_completed},
        {{:single_step, 2}, ["a", "b", "c"], ["c"], :awaiting_author}
      ] do
    test "author budget transition rolls back on round commit failure: #{inspect(mode)}", %{
      run: run
    } do
      plan = unquote(plan)
      expected = unquote(expected)
      terminal = unquote(terminal)
      run = with_plan(run, plan, 1)
      start_run(run, navigation_planner(self()), :durable)
      assert_receive {:executed, "a"}, 2_000
      assert_receive {:run_event, :awaiting_author, _}, 2_000
      assert_checkpoint(run, 1, tl(plan))
      assert {:ok, before} = AgentRunService.state(run.run_id)
      persisted = AgentRunLog.get_run(run.run_id)
      task = LongRunTaskLog.get(before.run.long_run_task_ref)
      events = AgentRunLog.list_events(run.run_id)

      Repo.query!("""
      CREATE TRIGGER reject_author_round BEFORE INSERT ON agent_events
      WHEN NEW.event_type = 'budget_expanded'
      BEGIN SELECT RAISE(ABORT, 'author round commit unavailable'); END
      """)

      try do
        assert {:error, :checkpoint_persistence_failed} =
                 recover(run, unquote(Macro.escape(mode)))

        assert {:ok, ^before} = AgentRunService.state(run.run_id)
        assert AgentRunLog.get_run(run.run_id) == persisted
        assert LongRunTaskLog.get(task.id).checkpoint_data == task.checkpoint_data
        assert AgentRunLog.list_events(run.run_id) == events
        refute_receive {:executed, "b"}, 30
        refute_receive {:run_event, :budget_expanded, _}, 30
      after
        Repo.query!("DROP TRIGGER reject_author_round")
      end

      assert {:ok, _} = recover(run, unquote(Macro.escape(mode)))
      for step <- expected, do: assert_receive({:executed, ^step}, 2_000)
      assert_receive {:run_event, ^terminal, _}, 2_000
      assert {:ok, final} = AgentRunService.state(run.run_id)
      assert final.run.consumed_budget.execution_steps == 1 + length(expected)

      assert Enum.count(
               AgentRunLog.list_events(run.run_id),
               &(&1.payload["round_boundary"] == "started")
             ) == 2
    end
  end

  test "last admitted unit may complete by a zero-unit terminal decision", %{run: run} do
    parent = self()
    run = with_plan(run, ["a"], 1)
    start_run(run, navigation_planner(parent))
    assert_receive {:executed, "a"}, 2_000
    assert_receive {:run_event, :run_completed, _}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.execution_steps == 1
    assert length(admitted_events(run.run_id)) == 1
  end

  test "failed admission persistence does not start a unit or consume a slot", %{run: run} do
    parent = self()
    run = with_plan(run, ["a"], 1)

    Repo.query!("""
    CREATE TRIGGER reject_unit_admission BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'execution_unit_admitted'
    BEGIN SELECT RAISE(ABORT, 'unit admission unavailable'); END
    """)

    try do
      start_run(run, navigation_planner(parent))
      assert_receive {:run_event, :run_failed, _}, 2_000
      refute_receive {:executed, _}, 30
      assert {:ok, state} = AgentRunService.state(run.run_id)
      assert state.run.consumed_budget.execution_steps == 0
      assert AgentRunLog.get_run(run.run_id).consumed_budget["execution_steps"] == 0
      assert admitted_events(run.run_id) == []
    after
      Repo.query!("DROP TRIGGER reject_unit_admission")
    end
  end

  test "durable selection checkpoint preserves cumulative units separately from cursor", %{
    run: run
  } do
    parent = self()
    run = with_plan(run, ["a", "b", "c"], 1)
    pid = start_run(run, navigation_planner(parent), :durable)

    assert_receive {:executed, "a"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 1, ["b", "c"])
    assert {:ok, _} = recover(run, {:selected_steps, ["c"]})
    assert_receive {:executed, "c"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 2, ["b"])

    assert {:ok, state} = AgentRunService.state(run.run_id)
    refute state.current_task?
    task = LongRunTaskLog.get(state.run.long_run_task_ref)
    checkpoint = task.checkpoint_data["agent_run"]
    assert checkpoint["plan_version"] == state.run.plan_version
    assert checkpoint["agent_plan_cursor"] == 0
    assert checkpoint["consumed_budget"]["execution_steps"] == 2

    assert :ok = DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, pid)
    assert {:ok, [recovered]} = AgentRunService.recover_durable(run.work_id, run.session_id)
    refute recovered.runtime_live?
    assert recovered.stage_state.agent_plan_cursor == 0
    assert recovered.run.consumed_budget.execution_steps == 2
    assert length(admitted_events(run.run_id)) == 2
    refute_receive {:executed, _}, 30
  end

  test "abnormal durable owner loss must not replay a previously admitted unit", %{run: run} do
    run = with_plan(run, ["a", "b"], 1)
    pid = start_run(run, navigation_planner(self()), :durable)

    assert_receive {:executed, "a"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 1, ["b"])

    monitor = Process.monitor(pid)
    Process.exit(pid, :kill)
    assert_receive {:DOWN, ^monitor, :process, ^pid, :killed}, 2_000

    try do
      refute_receive {:executed, _}, 250
      assert {:error, :not_found} = AgentRunService.state(run.run_id)
      assert {:ok, [recovered]} = AgentRunService.recover_durable(run.work_id, run.session_id)
      refute recovered.runtime_live?
      assert recovered.run.status == :awaiting_author
      assert recovered.run.consumed_budget.execution_steps == 1
      assert recovered.run.completed_step_refs == ["step_#{run.run_id}_1"]
      assert length(admitted_events(run.run_id)) == 1
    after
      # If the old supervisor policy restarts this exact run, release only its replacement.
      case Registry.lookup(NovelApplication.AgentRunRegistry, run.run_id) do
        [{replacement, _}] when replacement != pid ->
          TestAgentRunCleanup.release_run(replacement)

        _ ->
          :ok
      end
    end
  end

  test "live reconnect owns one committed event sequence and does not start a round", %{run: run} do
    run = with_plan(run, ["a", "b"], 1)
    start_run(run, navigation_planner(self()), :durable)

    assert_receive {:executed, "a"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 1, ["b"])
    assert {:ok, before} = AgentRunService.state(run.run_id)

    assert {:ok, [observed]} = AgentRunService.recover_durable(run.work_id, run.session_id)
    assert observed.runtime_live?
    assert observed.run == before.run
    assert {:ok, owner} = AgentRunService.state(run.run_id)
    assert observed.recovery_event == List.last(owner.events)
    assert {:ok, [again]} = AgentRunService.recover_durable(run.work_id, run.session_id)
    assert again.recovery_event.event_id == observed.recovery_event.event_id

    assert {:ok, _} = recover(run, :next_step)
    assert_receive {:executed, "b"}, 2_000
    assert_receive {:run_event, :run_completed, _}, 2_000
    assert {:ok, final} = AgentRunService.state(run.run_id)
    persisted = AgentRunLog.list_events(run.run_id)

    assert Enum.map(persisted, & &1.id) ==
             final.events
             |> Enum.reject(&(&1.event_type == :provider_progress))
             |> Enum.map(& &1.event_id)

    assert length(Enum.filter(persisted, &(&1.payload["round_boundary"] == "started"))) == 2
    assert final.run.consumed_budget.execution_steps == 2
    refute_receive {:executed, _}, 30
  end

  test "live stale recovery commits status and notification through the owner or neither", %{
    run: run
  } do
    run = with_plan(run, ["a", "b"], 1)
    start_run(run, navigation_planner(self()), :durable)
    assert_receive {:executed, "a"}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert_checkpoint(run, 1, ["b"])
    assert {:ok, before} = AgentRunService.state(run.run_id)
    events = AgentRunLog.list_events(run.run_id)
    task = LongRunTaskLog.get(before.run.long_run_task_ref)

    Repo.query!("""
    CREATE TRIGGER reject_live_recovery BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'run_resumed'
    BEGIN SELECT RAISE(ABORT, 'live recovery event unavailable'); END
    """)

    try do
      assert {:error, _} =
               AgentRunService.recover_durable(run.work_id, run.session_id, goal_version: 2)

      assert {:ok, ^before} = AgentRunService.state(run.run_id)
      assert AgentRunLog.get_run(run.run_id).failure_ref == before.run.failure_ref
      assert LongRunTaskLog.get(task.id).checkpoint_data == task.checkpoint_data
      assert AgentRunLog.list_events(run.run_id) == events
    after
      Repo.query!("DROP TRIGGER reject_live_recovery")
    end

    assert {:ok, [observed]} =
             AgentRunService.recover_durable(run.work_id, run.session_id, goal_version: 2)

    assert {:ok, owner} = AgentRunService.state(run.run_id)
    assert owner.run.status == :awaiting_author
    assert owner.run.failure_ref == "goal_version_mismatch"
    assert observed.run == owner.run
    assert List.last(owner.events) == observed.recovery_event
    assert AgentRunLog.get_run(run.run_id).failure_ref == owner.run.failure_ref
    assert LongRunTaskLog.get(task.id).checkpoint_data["stale_reason"] == "goal_version_mismatch"
    assert owner.run.consumed_budget == before.run.consumed_budget
    assert is_nil(owner.final_turn_result)

    input =
      NovelApplication.TestAgenticLoopFixtures.budget_input(before.final_turn_result, :next_step)

    assert {:error, :stale_recovery_requires_direction} =
             AgentRunService.author_budget_action(run.run_id, run.work_id, run.session_id, input)

    refute_receive {:executed, "b"}, 30
  end

  test "active stale recovery holds execution until the real safe point", %{run: run} do
    parent = self()
    run = with_plan(run, ["a", "b"], 2)

    start_run(
      run,
      fn
        %{goal: %{version: 2, text: text}} = active, sequence, _ ->
          send(parent, {:recovered_goal, text})
          {:complete, decision(active, sequence, :goal_satisfied)}

        active, sequence, _ ->
          step = fn _current, _, snapshot ->
            send(parent, {:recovery_worker, self()})

            receive do
              :release ->
                result =
                  snapshot.tool_admission.([
                    %{ref: "after-recovery-hold", tool_name: "read_character"}
                  ])

                send(parent, {:late_admission, result})
                {:ok, %{loop_status: :completed}}
            end
          end

          {:execute, step, decision(active, sequence, :execute_step)}
      end,
      :durable
    )

    assert_receive {:recovery_worker, worker}, 2_000

    try do
      assert {:ok, [live]} = AgentRunService.recover_durable(run.work_id, run.session_id)
      assert live.runtime_live?
      assert live.recovered?
      assert live.run.status == :running
      assert live.current_task?

      assert {:ok, [pending]} =
               AgentRunService.recover_durable(run.work_id, run.session_id, goal_version: 2)

      assert pending.run.status == :pausing
      assert pending.current_task?
      refute pending.recovered?
      assert pending.recovery_event.event_type == :interrupt_requested
      assert AgentRunLog.get_run(run.run_id).status == "pausing"

      assert {:error, :durable_recovery_pending_safe_point} =
               AgentRunService.steer(run.run_id, "new direction")
    after
      send(worker, :release)
    end

    assert_receive {:late_admission, {:error, _}}, 2_000
    assert_receive {:run_event, :awaiting_author, _}, 2_000
    assert {:ok, stopped} = AgentRunService.state(run.run_id)
    assert stopped.run.status == :awaiting_author
    refute stopped.current_task?
    assert stopped.run.failure_ref == "goal_version_mismatch"
    assert stopped.run.consumed_budget.execution_steps == 1
    assert stopped.run.completed_step_refs == []

    assert persisted = AgentRunLog.get_run(run.run_id)
    assert persisted.status == "awaiting_author"
    assert persisted.consumed_budget["execution_steps"] == 1

    boundaries =
      AgentRunLog.list_events(run.run_id)
      |> Enum.filter(&Map.has_key?(&1.payload, "round_boundary"))

    assert Enum.map(boundaries, &{&1.event_type, &1.payload["round_boundary"]}) ==
             [{"run_started", "started"}, {"awaiting_author", "stopped"}]

    refute_receive {:run_event, :run_completed, _}, 30
    refute_receive {:recovery_worker, _}, 30

    assert {:ok, %{goal_version: 2}} = AgentRunService.steer(run.run_id, "new direction")
    assert_receive {:recovered_goal, "new direction"}, 2_000
    assert_receive {:run_event, :run_completed, _}, 2_000
    assert {:ok, final} = AgentRunService.state(run.run_id)
    assert final.run.status == :completed
    assert is_nil(final.run.failure_ref)
    assert final.run.consumed_budget.execution_steps == 1

    assert Enum.count(
             AgentRunLog.list_events(run.run_id),
             &(&1.payload["round_boundary"] == "started")
           ) == 2

    refute_receive {:recovery_worker, _}, 30
  end

  defp with_plan(run, refs, limit) do
    plan = %{
      plan_id: "unit-plan",
      version: 1,
      steps: Enum.map(refs, &%{step_id: &1, target_tool_ref: "read_character", description: &1})
    }

    %{run | plan: plan, plan_ref: plan.plan_id, budget: %{run.budget | max_steps: limit}}
  end

  defp navigation_planner(parent) do
    fn run, sequence, snapshot ->
      cursor = Map.get(snapshot.stage_state, :agent_plan_cursor, 0)

      case Enum.at(run.plan.steps, cursor) do
        nil ->
          {:complete, decision(run, sequence, :goal_satisfied)}

        %{step_id: ref} ->
          step = navigation_step_fun(parent, ref, cursor)

          {:execute, step, decision(run, sequence, :execute_step), %{agent_plan_cursor: cursor}}
      end
    end
  end

  defp navigation_step_fun(parent, ref, cursor),
    do: fn current, seq, _ -> navigation_step(parent, current, seq, ref, cursor) end

  defp navigation_step(parent, current, seq, ref, cursor) do
    send(parent, {:executed, ref})

    {:ok, step} =
      AgentStep.new(%{
        step_id: current.current_step_ref,
        run_ref: current.run_id,
        sequence: seq,
        goal: ref,
        status: :completed,
        idempotency_key: current.current_step_ref
      })

    {:ok, %{step: step, stage_state: %{agent_plan_cursor: cursor + 1}}}
  end

  defp decision(run, sequence, kind) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "unit-#{run.run_id}-#{sequence}",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: kind,
        summary: "test unit",
        target_tool_ref: "read_character",
        write_intent: :none,
        risk_hint: :low,
        reason_codes: ["unit_test"]
      })

    decision
  end

  defp start_run(run, planner, mode \\ :bounded) do
    parent = self()

    attrs =
      TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        send(parent, {:run_event, event.event_type, event})
      end)

    result =
      case mode do
        :bounded ->
          AgentRunService.start_bounded(attrs, next_step_planner: planner)

        :durable ->
          AgentRunService.start_durable(Map.delete(attrs, :long_run_task_ref),
            next_step_planner: planner
          )
      end

    assert {:ok, id} = result
    TestAgentRunCleanup.register_run(id)
  end

  defp recover(run, mode),
    do: NovelApplication.TestAgenticLoopFixtures.continue_budget(run, mode)

  defp assert_checkpoint(run, consumed, remaining) do
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.execution_steps == consumed
    assert AgentRunLog.get_run(run.run_id).consumed_budget["execution_steps"] == consumed
    assert Enum.map(state.final_turn_result.plan_step_selection, & &1.step_ref) == remaining
  end

  defp admitted_events(id),
    do: Enum.filter(AgentRunLog.list_events(id), &(&1.event_type == "execution_unit_admitted"))
end

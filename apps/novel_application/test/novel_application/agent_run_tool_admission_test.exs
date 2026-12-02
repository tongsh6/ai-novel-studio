Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunToolAdmissionTest do
  use ExUnit.Case, async: false

  alias NovelAgent.AuthorizedToolExecutor

  alias NovelApplication.{
    AgentRunService,
    TestAgentEventRelay,
    TestAgentRunCleanup,
    TestTranscriptCompaction
  }

  alias NovelApplication.AgentRunFlows.TurnBinding
  alias NovelCommon.Contracts.ToolRequest
  alias NovelDomain.AgentNextStepDecision
  alias NovelPersistence.{AgentRunLog, Repo}

  setup do: TestTranscriptCompaction.setup()

  test "real adapter invocation is accounted before its result and survives worker loss", %{
    run: run
  } do
    parent = self()

    start_run(run, fn current, sequence, snapshot ->
      step = fn active, _, _ ->
        result = invoke(active, snapshot, "tool-one")
        send(parent, {:executed, result.status, self()})

        receive do
          :die -> exit(:tool_worker_lost)
        end
      end

      {:execute, step, decision(current, sequence)}
    end)

    assert_receive {:executed, :succeeded, worker}, 2_000

    try do
      assert AgentRunLog.get_run(run.run_id).consumed_budget["tool_calls"] == 1
      assert [event] = tool_events(run)
      assert event.refs == ["tool-one"]
    after
      send(worker, :die)
    end

    assert_receive {:event, :run_failed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 1
  end

  test "last slot is not reused by another tool or duplicate request in the same step", %{
    run: run
  } do
    parent = self()
    run = %{run | budget: %{run.budget | max_tool_calls: 2}}

    start_run(run, fn current, sequence, snapshot ->
      step = fn active, _, _ ->
        results =
          Enum.map(["first", "first", "second", "third"], &invoke(active, snapshot, &1).status)

        send(parent, {:statuses, results})
        {:error, :tool_execution_stopped}
      end

      {:execute, step, decision(current, sequence)}
    end)

    assert_receive {:statuses, [:succeeded, :failed, :succeeded, :failed]}, 2_000
    assert_receive {:event, :awaiting_author}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 2
    assert Enum.flat_map(tool_events(run), & &1.refs) == ["first", "second"]
    assert state.run.consumed_budget.execution_steps == 1
    assert [_] = unit_events(run)
  end

  test "invalid registry options and authorization consume no tool slots", %{run: run} do
    parent = self()

    start_run(run, fn current, sequence, snapshot ->
      step = fn active, _, _ ->
        results = [
          invoke(active, snapshot, "invalid-opts", max_provider_calls: 1),
          invoke(active, snapshot, "invalid-auth", invalid_authorization: true),
          invoke(active, snapshot, "valid")
        ]

        send(parent, {:statuses, Enum.map(results, & &1.status)})
        {:ok, %{loop_status: :completed, tool_call_count: 99}}
      end

      {:execute, step, decision(current, sequence)}
    end)

    assert_receive {:statuses, [:failed, :failed, :succeeded]}, 2_000
    assert_receive {:event, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 1
    assert [event] = tool_events(run)
    assert event.refs == ["valid"]
  end

  test "admission persistence failure does not start adapter", %{run: run} do
    parent = self()

    Repo.query!("""
    CREATE TRIGGER reject_tool_admission BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'tool_admitted'
    BEGIN SELECT RAISE(ABORT, 'tool admission unavailable'); END
    """)

    try do
      start_run(run, fn current, sequence, snapshot ->
        step = fn active, _, _ ->
          result = invoke(active, snapshot, "blocked")
          send(parent, {:status, result.status})
          {:error, :tool_execution_stopped}
        end

        {:execute, step, decision(current, sequence)}
      end)

      assert_receive {:status, :failed}, 2_000
      assert_receive {:event, :run_failed}, 2_000
      assert {:ok, state} = AgentRunService.state(run.run_id)
      assert state.run.consumed_budget.tool_calls == 0
      assert tool_events(run) == []
    after
      Repo.query!("DROP TRIGGER reject_tool_admission")
    end
  end

  test "unreserved judgment admits one unit with multiple actual tools", %{run: run} do
    parent = self()
    run = %{run | budget: %{run.budget | max_steps: 1, max_tool_calls: 2}}

    start_run(run, fn current, sequence, snapshot ->
      step = fn active, _, _ ->
        results = Enum.map(["first", "second"], &invoke(active, snapshot, &1).status)
        send(parent, {:statuses, results})
        {:ok, %{loop_status: :completed}}
      end

      {:execute, step, decision(current, sequence), %{execution_unit?: false}}
    end)

    assert_receive {:statuses, [:succeeded, :succeeded]}, 2_000
    assert_receive {:event, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.execution_steps == 1
    assert state.run.consumed_budget.tool_calls == 2
    assert [unit] = unit_events(run)
    assert [first, second] = tool_events(run)
    assert unit.step_id == first.step_id
    assert unit.step_id == second.step_id
    assert unit.sequence < first.sequence
  end

  test "unreserved judgment rolls back unit when tool admission fails to persist", %{run: run} do
    parent = self()

    Repo.query!("""
    CREATE TRIGGER reject_native_tool_admission BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'tool_admitted'
    BEGIN SELECT RAISE(ABORT, 'tool admission unavailable'); END
    """)

    try do
      start_run(run, fn current, sequence, snapshot ->
        step = fn active, _, _ ->
          result = invoke(active, snapshot, "blocked-native")
          send(parent, {:status, result.status})
          {:error, :tool_execution_stopped}
        end

        {:execute, step, decision(current, sequence), %{execution_unit?: false}}
      end)

      assert_receive {:status, :failed}, 2_000
      assert_receive {:event, :run_failed}, 2_000
      assert {:ok, state} = AgentRunService.state(run.run_id)
      assert state.run.consumed_budget.execution_steps == 0
      assert state.run.consumed_budget.tool_calls == 0
      assert AgentRunLog.get_run(run.run_id).consumed_budget["execution_steps"] == 0
      assert unit_events(run) == []
      assert tool_events(run) == []
    after
      Repo.query!("DROP TRIGGER reject_native_tool_admission")
    end
  end

  test "a goal change supersedes late completion even without another tool admission", %{run: run} do
    assert_goal_supersedes(run, :completed)
  end

  test "a goal change supersedes a late worker failure", %{run: run} do
    assert_goal_supersedes(run, :worker_down)
  end

  test "author cancellation takes precedence over a late worker failure", %{run: run} do
    parent = self()

    start_run(run, fn current, sequence, snapshot ->
      step = fn active, _, _ ->
        result = invoke(active, snapshot, "before-cancel")
        send(parent, {:cancellable_worker, self(), result.status})

        receive do
          :die -> exit(:cancelled_worker_lost)
        end
      end

      {:execute, step, decision(current, sequence)}
    end)

    assert_receive {:cancellable_worker, worker, :succeeded}, 2_000

    try do
      assert :ok = AgentRunService.cancel(run.run_id)
      assert_receive {:event, :interrupt_requested}, 2_000
    after
      send(worker, :die)
    end

    assert_receive {:event, :run_cancelled}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.status == :cancelled
    assert state.run.consumed_budget.tool_calls == 1
    assert AgentRunLog.get_run(run.run_id).consumed_budget["tool_calls"] == 1
    refute Enum.any?(AgentRunLog.list_events(run.run_id), &(&1.event_type == "run_failed"))
  end

  defp assert_goal_supersedes(run, outcome) do
    parent = self()

    start_run(run, fn current, sequence, snapshot ->
      step = fn active, _, _ -> goal_version_step(active, snapshot, parent, outcome) end

      {:execute, step, decision(current, sequence)}
    end)

    assert_receive {:old_goal_waiting, worker, :succeeded}, 2_000

    try do
      assert {:ok, %{goal_version: 2}} = AgentRunService.steer(run.run_id, "新的创作方向")
    after
      send(worker, :return_old_goal)
    end

    assert_receive {:new_goal_running, "新的创作方向"}, 2_000
    assert_receive {:event, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.goal.version == 2
    assert state.run.consumed_budget.tool_calls == 1
    assert AgentRunLog.get_run(run.run_id).consumed_budget["tool_calls"] == 1
    assert Enum.flat_map(tool_events(run), & &1.refs) == ["before-steer"]

    events = AgentRunLog.list_events(run.run_id)
    assert [superseded] = Enum.filter(events, &("goal_version_superseded" in &1.reason_codes))
    assert superseded.payload["goal_version"] == 1
    assert superseded.payload["current_goal_version"] == 2
    assert [before] = Enum.filter(events, &(&1.summary == "old goal current stage"))
    assert [afterward] = Enum.filter(events, &(&1.summary == "new goal current stage"))
    assert before.visibility == "author"
    assert afterward.visibility == "author"
    assert before.payload["goal_version"] == 1
    assert afterward.payload["goal_version"] == 2
    assert before.payload["round_start_sequence"] == 1
    assert afterward.payload["round_start_sequence"] == 1
    assert before.step_id != afterward.step_id

    refute Enum.any?(
             events,
             &(&1.summary == "superseded stage must not be attributed to new goal")
           )

    refute Enum.any?(events, &(&1.event_type == "run_failed"))
  end

  defp goal_version_step(%{goal: %{version: 1}} = active, snapshot, parent, outcome) do
    result = invoke(active, snapshot, "before-steer")
    stage_event(snapshot, "old goal current stage")
    assert {:ok, _} = AgentRunService.state(active.run_id)
    send(parent, {:old_goal_waiting, self(), result.status})
    await_old_goal_result(outcome, snapshot)
  end

  defp goal_version_step(%{goal: %{version: 2, text: text}}, snapshot, parent, _) do
    stage_event(snapshot, "new goal current stage")
    send(parent, {:new_goal_running, text})
    {:ok, %{loop_status: :completed}}
  end

  defp await_old_goal_result(outcome, snapshot) do
    receive do
      :return_old_goal ->
        stage_event(snapshot, "superseded stage must not be attributed to new goal")
        old_goal_result(outcome)
    end
  end

  defp stage_event(snapshot, summary) do
    snapshot.stage_sink.(%{event_type: :evaluation_made, visibility: :author, summary: summary})
  end

  defp old_goal_result(:completed), do: {:ok, %{loop_status: :completed}}
  defp old_goal_result(:worker_down), do: exit(:superseded_worker_lost)

  defp invoke(run, snapshot, ref, opts \\ []) do
    frame = %NovelDomain.DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-#{run.run_id}-#{run.current_step_ref || run.goal.version}",
      turn_id:
        TurnBinding.turn_id(
          run,
          length(run.completed_step_refs) + 1
        ),
      workspace_id: run.workspace_id,
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{},
      dialogue_goal: %{summary: "actual adapter"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "测试步骤"},
      evidence_summary: %{},
      uncertainty: []
    }

    req = %ToolRequest{
      tool_request_id: ref,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      decision_ref:
        if(Keyword.get(opts, :invalid_authorization), do: nil, else: "decision:" <> ref),
      tool_name: "text_analysis",
      tool_version: "v1",
      input: %{"text" => "original text"},
      idempotency_key: ref
    }

    opts =
      opts
      |> Keyword.delete(:invalid_authorization)
      |> Keyword.put(:tool_admission, Map.get(snapshot, :tool_admission))

    {result, _session} = AuthorizedToolExecutor.execute_with_session(req, nil, opts)
    result
  end

  defp decision(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "tool-#{run.run_id}-#{sequence}",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :execute_step,
        summary: "actual adapter",
        target_tool_ref: "text_analysis",
        write_intent: :none,
        risk_hint: :low,
        reason_codes: ["tool_test"]
      })

    decision
  end

  defp start_run(run, planner) do
    parent = self()
    run = %{run | authority_scope: %{production_write: false, allowed_tools: ["text_analysis"]}}

    attrs =
      TestAgentEventRelay.observe(Map.from_struct(run), fn event ->
        send(parent, {:event, event.event_type})
      end)

    assert {:ok, id} = AgentRunService.start_bounded(attrs, next_step_planner: planner)
    TestAgentRunCleanup.register_run(id)
  end

  defp unit_events(run),
    do:
      Enum.filter(
        AgentRunLog.list_events(run.run_id),
        &(&1.event_type == "execution_unit_admitted")
      )

  defp tool_events(run),
    do: Enum.filter(AgentRunLog.list_events(run.run_id), &(&1.event_type == "tool_admitted"))
end

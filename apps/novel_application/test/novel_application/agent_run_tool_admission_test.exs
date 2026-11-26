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

  defp invoke(run, snapshot, ref, opts \\ []) do
    req = %ToolRequest{
      tool_request_id: ref,
      turn_id: run.parent_turn_ref,
      frame_ref: run.origin_frame_ref,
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

  defp tool_events(run),
    do: Enum.filter(AgentRunLog.list_events(run.run_id), &(&1.event_type == "tool_admitted"))
end

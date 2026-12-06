Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.TranscriptCompactionRuntimeTest do
  @moduledoc "讨论摘要维护在真实 AgentRunService 中的取消、转向、任务死亡与预算生命周期。"
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL
  alias NovelAgent.Provider.{AdapterExecution, Execution, Result, Usage}

  alias NovelApplication.{
    AgentRunService,
    AuthoringTranscript,
    TestAgentRunCleanup,
    TestAuthoringSessionFixtures,
    TestTranscriptCompaction
  }

  alias NovelCommon.Contracts.{ProviderEvent, ProviderRun}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{Compaction, Operation}
  alias NovelDomain.AgentNextStepDecision
  alias NovelPersistence.{AgentRunLog, ProviderRunLog, Repo}

  setup do: TestTranscriptCompaction.setup()

  test "explicit discussion maintenance commits one author event and keeps canonical sources",
       %{run: run, dependency: dependency} do
    prior = seed_discussions(run, 5)
    run = seed_prior_usage(run, dependency)
    Application.put_env(:novel_application, :auto_maintenance, %{enabled: true})
    start_waiting_run(run, measured_summary_dependency(run, :complete))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))
    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(run.run_id)

    assert_receive {:runtime_summary_started, _worker, ctx}, 2_000

    state =
      wait_for_state(
        run.run_id,
        &(&1.current_task? == false and checkpoint_events(run.run_id) != [])
      )

    assert state.run.status == :awaiting_author
    assert state.run.consumed_budget.provider_calls == 2
    assert state.run.consumed_budget.execution_steps == 0
    assert state.run.consumed_budget.tool_calls == 0
    assert state.run.consumed_budget.replans == 0
    assert state.run.completed_step_refs == []
    assert_receive {:summary_planner_called, 1}
    refute_received {:summary_planner_called, 2}

    assert [event] = checkpoint_events(run.run_id)

    assert event.payload["covered_counts"] == %{
             "tool_exchanges" => 0,
             "scope_updates" => 0,
             "discussion_messages" => 1
           }

    assert event.payload["history_target"] == %{
             "session_id" => run.session_id,
             "turn_id" => prior.run.parent_turn_ref
           }

    restored = TestAuthoringSessionFixtures.persisted_transcript(run.run_id)
    checkpoint = Enum.find(restored.messages, &(&1.role == "checkpoint"))
    assert hd(checkpoint.blocks).discussion.provider_run_ref == ctx.provider_run_id

    assert TestAuthoringSessionFixtures.persisted_transcript(prior.run.run_id).messages ==
             prior.messages

    assert Enum.any?(restored.messages, fn message ->
             message.role == "user" and Enum.any?(message.blocks, &(&1.text == "现在只讨论方向。"))
           end)

    assert {:ok, %{compacted: false, reason: :nothing_to_compact}} =
             AgentRunService.compact_transcript(run.run_id)

    refute_received {:runtime_summary_started, _, _}
    assert AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] == 2
  end

  test "runtime remains cancellable and rejects a late successful summary without losing call usage",
       %{run: run} do
    prior = seed_discussions(run, 5)
    start_waiting_run(run, measured_summary_dependency(run, :after_response))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))

    caller = Task.async(fn -> AgentRunService.compact_transcript(run.run_id) end)
    assert_receive {:runtime_summary_started, worker, ctx}, 2_000
    assert {:error, :execution_in_progress} = AgentRunService.compact_transcript(run.run_id)
    assert :ok = AgentRunService.cancel(run.run_id)

    assert {:ok, %{run: %{status: :cancelling}, current_task?: true}} =
             AgentRunService.state(run.run_id)

    send(worker, :finish_summary)

    assert {:error, :provider_run_interrupted} = Task.await(caller)
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.status == :cancelled
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.execution_steps == 0
    assert state.run.consumed_budget.replans == 0
    assert AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] == 1
    assert checkpoint_events(run.run_id) == []
    assert ProviderRunLog.get_output(ctx.provider_run_id).status == "ok"

    assert TestAuthoringSessionFixtures.persisted_transcript(prior.run.run_id).messages ==
             prior.messages
  end

  test "author steering during maintenance rejects stale output and resumes the new direction",
       %{run: run} do
    _prior = seed_discussions(run, 5)
    start_waiting_run(run, measured_summary_dependency(run, :after_response))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))
    caller = Task.async(fn -> AgentRunService.compact_transcript(run.run_id) end)
    assert_receive {:runtime_summary_started, worker, _ctx}, 2_000

    assert {:ok, %{goal_version: 2}} =
             AgentRunService.steer(run.run_id, "保留原设定，先比较两种动机。")

    assert {:ok, %{run: %{status: :running}, current_task?: true}} =
             AgentRunService.state(run.run_id)

    refute_received {:summary_new_direction, 2, _text}
    send(worker, :finish_summary)
    assert {:error, :execution_scope_stale} = Task.await(caller)
    assert_receive {:summary_new_direction, 2, "保留原设定，先比较两种动机。"}, 2_000

    state =
      wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))

    assert state.run.goal.version == 2
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.execution_steps == 0
    assert checkpoint_events(run.run_id) == []
    assert state.run.goal.text == "保留原设定，先比较两种动机。"
  end

  test "provider task death retains unknown attempt and forbids automatic or explicit redispatch",
       %{run: run, dependency: dependency} do
    prior = seed_discussions(run, 5)
    run = seed_prior_usage(run, dependency)
    start_waiting_run(run, measured_summary_dependency(run, :crash))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))

    assert {:error, :maintenance_task_down} = AgentRunService.compact_transcript(run.run_id)
    assert_receive {:runtime_summary_started, _worker, ctx}
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.status == :awaiting_author
    assert state.run.consumed_budget.provider_calls == 2
    assert state.run.consumed_budget.execution_steps == 0
    assert ProviderRunLog.get_run(ctx.provider_run_id).status in ["initialized", "running"]
    assert ProviderRunLog.get_output(ctx.provider_run_id) == nil

    assert {:ok, %{compacted: false, reason: :nothing_to_compact}} =
             AgentRunService.compact_transcript(run.run_id)

    refute_received {:runtime_summary_started, _, _}
    assert checkpoint_events(run.run_id) == []

    assert TestAuthoringSessionFixtures.persisted_transcript(prior.run.run_id).messages ==
             prior.messages
  end

  test "unavailable accounting after task death stops execution without inventing zero calls",
       %{run: run, dependency: dependency} do
    _prior = seed_discussions(run, 5)
    run = seed_prior_usage(run, dependency)
    start_waiting_run(run, measured_summary_dependency(run, :inflight))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))

    caller = Task.async(fn -> AgentRunService.compact_transcript(run.run_id) end)
    assert_receive {:runtime_summary_started, worker, ctx}, 2_000
    # Shadow the read target on this Sandbox connection only; never rename the
    # borrowed development database's actual accounting table.
    SQL.query!(Repo, """
    CREATE TEMP VIEW provider_runs AS SELECT * FROM temp.unavailable_provider_runs
    """)

    try do
      Process.exit(worker, :kill)
      assert {:error, :provider_accounting_unavailable} = Task.await(caller)
      assert {:error, :provider_accounting_unavailable} = AgentRunService.state(run.run_id)
    after
      SQL.query!(Repo, "DROP VIEW temp.provider_runs")
    end

    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.status == :failed
    # 恢复可读后按最新事实投影，而不是重写故障发生时的旧快照。
    assert state.run.consumed_budget.provider_calls == 2
    assert state.provider_usage.consumed == 2
    assert AgentRunLog.get_run(run.run_id).consumed_budget["provider_calls"] == 1
    assert ProviderRunLog.get_run(ctx.provider_run_id).status in ["initialized", "running"]
    assert ProviderRunLog.get_output(ctx.provider_run_id) == nil
    assert checkpoint_events(run.run_id) == []
    assert_receive {:summary_planner_called, 1}
    refute_received {:summary_planner_called, 2}
  end

  test "a failed old source stays original while a newly eligible source can still be summarized",
       %{run: run, dependency: dependency} do
    prior = seed_discussions(run, 6)
    run = seed_prior_usage(run, dependency)

    Application.put_env(:novel_application, :auto_maintenance, %{
      enabled: true,
      keep_recent_items: 5
    })

    start_waiting_run(run, measured_summary_dependency(run, :crash))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))
    assert {:error, :maintenance_task_down} = AgentRunService.compact_transcript(run.run_id)
    assert_receive {:runtime_summary_started, _worker, first_ctx}, 2_000

    wait_for_state(
      run.run_id,
      &(&1.current_task? == false and &1.run.consumed_budget.provider_calls == 2)
    )

    assert checkpoint_events(run.run_id) == []

    # A new completed foreign run advances the recency boundary; the unknown
    # attempt still owns its original source, which must not be retried.
    newer =
      AuthoringTranscript.new(
        Map.from_struct(%{run | run_id: run.run_id <> "-newer", parent_turn_ref: "turn-newer"}),
        base_text: "作者保留最终裁决",
        author_text: "补充一个方向。",
        author_turn_ref: "turn-newer"
      )
      |> AuthoringTranscript.append_assistant("新增讨论，尚待作者确认。", [])

    :ok = TestAuthoringSessionFixtures.append_segment!(newer, status: "completed")
    measured_summary_dependency(run, :complete)

    assert {:ok, %{covered_counts: %{discussion_messages: 1}}} =
             AgentRunService.compact_transcript(run.run_id)

    assert_receive {:runtime_summary_started, _worker, second_ctx}
    refute second_ctx.provider_call_ref == first_ctx.provider_call_ref
    assert ProviderRunLog.get_output(first_ctx.provider_run_id) == nil
    assert ProviderRunLog.get_output(second_ctx.provider_run_id).status == "ok"

    assert {:ok, %{run: %{consumed_budget: %{provider_calls: 3}}}} =
             AgentRunService.state(run.run_id)

    assert [event] = checkpoint_events(run.run_id)
    assert event.payload["covered_counts"]["discussion_messages"] == 1

    assert TestAuthoringSessionFixtures.persisted_transcript(prior.run.run_id).messages ==
             prior.messages

    restored = TestAuthoringSessionFixtures.persisted_transcript(run.run_id)
    checkpoint = Enum.find(restored.messages, &(&1.role == "checkpoint"))
    [covered] = hd(checkpoint.blocks).covers.message_refs
    assert covered.run_sequence == 5
    refute_received {:runtime_summary_started, _, _}
  end

  test "maintenance obeys the same run provider budget before a second eligible summary batch",
       %{run: run, dependency: dependency} do
    _prior = seed_discussions(run, 9)
    run = seed_prior_usage(run, dependency)
    run = %{run | budget: %{run.budget | max_provider_calls: 2}}
    Application.put_env(:novel_application, :auto_maintenance, %{enabled: true})
    start_waiting_run(run, measured_summary_dependency(run, :complete))
    wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))
    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(run.run_id)

    assert_receive {:runtime_summary_started, _worker, _ctx}, 2_000

    state =
      wait_for_state(
        run.run_id,
        &(&1.current_task? == false and checkpoint_events(run.run_id) != [])
      )

    assert state.run.consumed_budget.provider_calls == 2
    assert [event] = checkpoint_events(run.run_id)
    assert event.payload["covered_counts"]["discussion_messages"] == 4

    assert {:error, :maintenance_provider_budget_exhausted} =
             AgentRunService.compact_transcript(run.run_id)

    refute_received {:runtime_summary_started, _, _}
  end

  test "confirmed non-dispatch releases the last slot for the live run and maintenance",
       %{run: run} do
    _prior = seed_discussions(run, 5)
    run = %{run | budget: %{run.budget | max_provider_calls: 1}}

    context = %{
      agent_run_id: run.run_id,
      workspace_id: run.workspace_id,
      work_id: run.work_id,
      session_id: run.session_id,
      parent_turn_ref: run.parent_turn_ref,
      step_id: "step-released-" <> run.run_id,
      purpose: :planner
    }

    first = %ProviderRun{
      provider_run_id: "prun-released-" <> run.run_id,
      provider_call_ref: "pcall-released-" <> run.run_id,
      purpose: :planner,
      execution_mode: :event_stream,
      status: :initialized,
      provider_id: "compaction_summary_test",
      model: "summary-model",
      owner_refs:
        Map.merge(context, %{
          goal_version: run.goal.version,
          runtime_admission: "agent_run",
          logical_step_ref: "pcall-released-" <> run.run_id,
          attempt_index: 1
        })
    }

    assert :ok = ProviderRunLog.admit_execution(first, context, 1)

    {:ok, not_dispatched} =
      ProviderEvent.new(%{
        event_id: first.provider_run_id <> ":1",
        provider_run_ref: first.provider_run_id,
        sequence: 1,
        event_type: :progress,
        visibility: :developer,
        summary: "local rejection before dispatch",
        payload: %{phase: "request_not_dispatched"},
        refs: [first.provider_call_ref]
      })

    assert :ok =
             ProviderRunLog.record_execution(
               %{provider_run: %{first | status: :failed}, events: [not_dispatched]},
               context
             )

    assert ProviderRunLog.budget_usage(run.run_id) == %{consumed: 0, reserved: 0}

    start_waiting_run(run, measured_summary_dependency(run, :complete))
    assert_receive {:summary_planner_called, 1}, 2_000

    state =
      wait_for_state(run.run_id, &(&1.run.status == :awaiting_author and not &1.current_task?))

    assert state.run.consumed_budget.provider_calls == 0

    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(run.run_id)
    assert_receive {:runtime_summary_started, _, _}

    assert ProviderRunLog.budget_usage(run.run_id) == %{consumed: 1, reserved: 0}
    assert length(ProviderRunLog.list_runs(run.run_id)) == 2

    assert {:ok, %{run: %{consumed_budget: %{provider_calls: 1}}}} =
             AgentRunService.state(run.run_id)
  end

  defp seed_discussions(run, count) do
    identity =
      Map.from_struct(%{run | run_id: run.run_id <> "-prior", parent_turn_ref: "turn-prior"})

    initial =
      AuthoringTranscript.new(identity,
        base_text: "作者保留最终裁决",
        author_text: "先讨论第 1 个方向。",
        author_turn_ref: "turn-prior-1"
      )
      |> AuthoringTranscript.append_assistant("第 1 项建议仅供讨论。\n稍后我会确认动机。", [])

    prior =
      Enum.reduce(2..count, initial, fn index, transcript ->
        transcript
        |> AuthoringTranscript.append_author_turn("先讨论第 #{index} 个方向。", "turn-prior-#{index}")
        |> AuthoringTranscript.append_assistant("第 #{index} 项建议仅供讨论。\n稍后我会确认动机。", [])
      end)

    :ok = TestAuthoringSessionFixtures.append_segment!(prior, status: "completed")
    prior
  end

  defp seed_prior_usage(run, dependency) do
    Application.put_env(:novel_application, :compaction_summary_test_provider, fn _ir,
                                                                                  _params,
                                                                                  ctx ->
      usage = Usage.new(24_000, 20, "summary-model", 1)

      AdapterExecution.materialize_result({:ok, Result.new("讨论中。", usage)}, ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    request =
      Operation.text_operation(%{
        profile_ref: "conversation_turn_v1",
        run: RequestIR.run_envelope(run),
        text: "已发生的前序调用，仅用于预算结算"
      })

    context =
      run
      |> Map.from_struct()
      |> Map.take([:workspace_id, :work_id, :session_id, :parent_turn_ref])
      |> Map.put(:agent_run_id, run.run_id)

    execution = dependency |> Execution.with_owner_refs(context) |> Execution.execute(request)
    assert {:ok, _facts} = execution
    assert :ok = ProviderRunLog.record_execution(execution, context)
    %{run | consumed_budget: %{run.consumed_budget | provider_calls: 1}}
  end

  defp start_waiting_run(run, dependency) do
    parent = self()

    transcript =
      AuthoringTranscript.new(Map.from_struct(run),
        base_text: "作者保留最终裁决",
        author_text: "现在只讨论方向。",
        author_turn_ref: run.parent_turn_ref
      )

    planner = fn active, sequence, snapshot ->
      send(parent, {:summary_planner_called, sequence})

      if active.goal.version > 1,
        do: send(parent, {:summary_new_direction, active.goal.version, active.goal.text})

      active_transcript =
        Map.get(Map.get(snapshot, :stage_state, %{}), :judgment_transcript, transcript)

      {:ok, decision} =
        AgentNextStepDecision.new(%{
          decision_id: "await-" <> active.run_id,
          run_ref: active.run_id,
          sequence: sequence,
          decision_type: :await_author,
          summary: "等待作者继续讨论。",
          reason_codes: ["discussion_wait"]
        })

      {:await_author, decision, %{provider_call_count: 0, judgment_transcript: active_transcript}}
    end

    assert {:ok, run_id} =
             AgentRunService.start_bounded(Map.from_struct(run),
               next_step_planner: planner,
               provider_execution: dependency
             )

    TestAgentRunCleanup.register_run(run_id)
  end

  # Real Gateway/Splash preparation and SSE. Count fixtures deliberately
  # distinguish expendable historical detail from retained obligations.
  defp measured_summary_dependency(run, mode) do
    parent = self()

    TestTranscriptCompaction.measured_dependency(
      fn body -> measured_summary_count(body, run, mode, parent) end,
      fn _, body, options, emit -> summary_stream(body, options, emit, mode, parent) end
    )
  end

  defp measured_summary_count(body, run, mode, parent) do
    text = Jason.encode!(body.messages)

    if text =~ "quoted_discussion_sources" do
      2_000
    else
      await_pending_summary(run, mode, parent)
      remaining = Regex.scan(~r/第 \d+ 项建议仅供讨论。/, text) |> length()
      5_000 + remaining * 4_500
    end
  end

  defp await_pending_summary(run, :after_response, parent) do
    pending =
      Enum.find(ProviderRunLog.list_runs(run.run_id), fn record ->
        record.owner_refs["operation"] == "transcript_compaction" and
          record.status == "completed" and not is_nil(record.operation_checkpoint)
      end)

    if pending do
      send(parent, {:runtime_summary_started, self(), summary_ref(pending)})
      await_summary_release()
    end
  end

  defp await_pending_summary(_run, _mode, _parent), do: :ok

  defp summary_stream(body, options, emit, mode, parent) do
    assert %{"sources" => [_ | _] = sources} = summary_material(body)
    Keyword.fetch!(options, :on_request_attempt).()

    # The Gateway's active physical identity, not any older unresolved run.
    ref = Keyword.fetch!(Logger.metadata(), :provider_run_ref)
    record = ProviderRunLog.get_run(ref)
    assert record.owner_refs["operation"] == "transcript_compaction"
    assert record.status in ["initialized", "running"]
    assert record.provider_call_ref == Keyword.fetch!(Logger.metadata(), :provider_call_ref)

    if mode != :after_response,
      do: send(parent, {:runtime_summary_started, self(), summary_ref(record)})

    case mode do
      :inflight -> await_summary_release()
      :crash -> Process.exit(self(), :kill)
      _ -> :ok
    end

    emit.(
      "data: " <>
        Jason.encode!(%{
          model: body.model,
          choices: [%{delta: %{content: summary_response(sources)}, finish_reason: "stop"}],
          usage: %{prompt_tokens: 2_000, completion_tokens: 40}
        }) <> "\n\n"
    )

    emit.("data: [DONE]\n\n")
    {:ok, 200, ""}
  end

  defp summary_material(body) do
    Enum.find_value(body.messages, fn message ->
      content = Map.get(message, :content, "")
      header = RequestIR.Projection.provenance_header("application_base")

      case Jason.decode(String.replace_prefix(content, header, "")) do
        {:ok, %{"material_kind" => "quoted_discussion_sources"} = value} -> value
        _ -> nil
      end
    end)
  end

  defp summary_response(sources) do
    Jason.encode!(%{
      version: Compaction.discussion_version(),
      entries:
        Enum.map(sources, fn source ->
          %{
            source_index: source["source_index"],
            summary: "早期 AI 提出讨论建议，动机尚待确认。",
            retained_fragment_indices: [1]
          }
        end)
    })
  end

  defp summary_ref(record),
    do: %{provider_run_id: record.id, provider_call_ref: record.provider_call_ref}

  defp await_summary_release do
    receive do
      :finish_summary -> :ok
    after
      5_000 -> flunk("summary barrier was not released")
    end
  end

  defp checkpoint_events(run_id) do
    run_id
    |> AgentRunLog.list_author_events()
    |> Enum.filter(&(&1.event_type == "checkpoint_created"))
  end

  defp wait_for_state(run_id, predicate, remaining \\ 200)
  defp wait_for_state(_run_id, _predicate, 0), do: flunk("runtime state did not settle")

  defp wait_for_state(run_id, predicate, remaining) do
    {:ok, state} = AgentRunService.state(run_id)

    if predicate.(state) do
      state
    else
      Process.sleep(10)
      wait_for_state(run_id, predicate, remaining - 1)
    end
  end
end

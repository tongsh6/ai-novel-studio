Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.PreparedMaintenanceTest do
  use ExUnit.Case, async: false

  import NovelApplication.TestProviderFactFixtures,
    only: [start_run: 2, complete_decision: 2, assert_usage: 3]

  alias Ecto.Adapters.SQL
  alias NovelAgent.Provider.{Execution, InferenceParams, RuntimeConfig}

  alias NovelApplication.{
    AgentRunService,
    AuthoringSessionHistory,
    AuthoringTranscript,
    JudgmentProtocol,
    ProviderActivityProjector,
    TestAuthoringSessionFixtures,
    TestTranscriptCompaction
  }

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelPersistence.{AgentRunLog, ProviderRunLog, Repo}

  @old_material String.duplicate("旧章节原始材料不可直接丢弃。", 400)
  @discussion_material String.duplicate("旧讨论细节须可回查。", 500)
  @reply "我建议先讨论人物动机，不生成候选。"

  setup tags do
    context = TestTranscriptCompaction.setup()
    prior = RuntimeConfig.provider_config(:splash)
    on_exit(fn -> RuntimeConfig.put_provider_config(:splash, prior) end)

    Application.put_env(:novel_application, :auto_maintenance, %{
      enabled: true,
      keep_recent_items: 0
    })

    case tags[:history] do
      :discussion ->
        seed_discussion(context.run)

      :protected_only ->
        :ok

      :short_discussion ->
        seed_discussion(context.run, "run-old-maintenance", "已核对第03章正文及张小葵、韩岳勋的角色资料，暂不修改设定。")

      _ ->
        seed_history(context.run)
    end

    if tags[:history] == :mixed,
      do: seed_discussion(context.run, "run-old-discussion", @discussion_material)

    context
  end

  test "explicit maintenance uses the same prepared route, without dispatching business generation",
       %{run: run} do
    dependency = capacity_dependency(run, 25_000, 12_000)
    start_waiting_with_history(run, dependency)

    assert {:ok, %{compacted: true, covered_counts: %{tool_exchanges: 1}}} =
             AgentRunService.compact_transcript(run.run_id)

    assert_receive {:counted, original}
    assert_receive {:counted, candidate}
    assert Jason.encode!(original) =~ @old_material
    refute Jason.encode!(candidate) =~ @old_material
    refute_received {:dispatched, _, _}
    assert_usage(run, 0, 0)
    assert length(checkpoints(run)) == 1

    assert {:ok, %{compacted: false, reason: :nothing_to_compact}} =
             AgentRunService.compact_transcript(run.run_id)

    assert length(checkpoints(run)) == 1
  end

  @tag history: :discussion
  test "explicit maintenance uses the same source grant and does not reserve a nonexistent business call",
       %{run: run} do
    run = put_in(run.budget.max_provider_calls, 1)
    dependency = capacity_dependency(run, 25_000, 12_000)
    start_waiting_with_history(run, dependency)

    assert {:ok, %{compacted: true, covered_counts: %{discussion_messages: 1}}} =
             AgentRunService.compact_transcript(run.run_id)

    assert_receive {:counted, _original}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, _candidate}
    refute_received {:dispatched, _, _}
    assert_usage(run, 1, 0)
    assert length(checkpoints(run)) == 1
    assert [record] = ProviderRunLog.list_runs(run.run_id)
    assert record.operation_checkpoint == nil
  end

  defp start_waiting_with_history(run, dependency) do
    parent = self()

    planner = fn active, sequence, _snapshot ->
      transcript =
        AuthoringTranscript.new(active,
          base_text: "保留当前任务",
          author_text: active.goal.text,
          author_turn_ref: active.parent_turn_ref
        )

      {:ok, decision} =
        NovelDomain.AgentNextStepDecision.new(%{
          decision_id: "wait-" <> active.run_id,
          run_ref: active.run_id,
          sequence: sequence,
          decision_type: :await_author,
          summary: "等待作者",
          reason_codes: ["wait"]
        })

      send(parent, :awaiting_planned)
      {:await_author, decision, %{judgment_transcript: transcript}}
    end

    {:ok, id} =
      AgentRunService.start_bounded(Map.from_struct(run),
        next_step_planner: planner,
        provider_execution: dependency
      )

    NovelApplication.TestAgentRunCleanup.register_run(id)
    assert_receive :awaiting_planned
    wait_awaiting(id, 200)
  end

  defp wait_awaiting(_id, 0), do: flunk("awaiting author run did not settle")

  defp wait_awaiting(id, remaining) do
    {:ok, state} = AgentRunService.state(id)

    if state.run.status != :awaiting_author or state.current_task? do
      Process.sleep(10)
      wait_awaiting(id, remaining - 1)
    end
  end

  test "real judgment consumes the committed and remeasured request, with exactly one dispatch",
       %{run: run} do
    dependency = capacity_dependency(run, 25_000, 12_000)
    parent = self()

    start_run(run, fn active, sequence, snapshot ->
      input = NovelApplication.TestAgenticLoopFixtures.judgment_input(plan_run: active)

      input = %{
        input
        | author_text: active.goal.text,
          source_input_ref: active.parent_turn_ref,
          scope: %{input.scope | work_id: active.work_id, facts: %{}},
          supplied_context_refs: []
      }

      assert {:ok, judgment} = JudgmentProtocol.request_judgment(dependency, snapshot, input)
      send(parent, {:judgment, judgment})

      {:complete, complete_decision(active, sequence),
       %{judgment_transcript: judgment.transcript}}
    end)

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:judgment, judgment}
    assert judgment.narrative == @reply
    assert judgment.provider_call_count == 1
    assert Enum.count(judgment.transcript.messages, &(&1.role == "checkpoint")) == 1
    assert_compacted_request(run)
  end

  test "the initial physical overflow can be reduced before any provider admission", %{run: run} do
    parent = self()

    dependency =
      capacity_dependency(run, 70_000, 12_000,
        log_fn: fn _, _, body, _, _ ->
          send(parent, {:logged_request, body, NovelTelemetry.LogContext.provider_request_refs()})
          :ok
        end
      )

    execute_once(run, dependency)
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, transcript}
    assert_receive {:logged_request, logged_body, logged_refs}
    assert logged_refs == actual.refs
    refute Enum.any?(logged_refs.observation_refs, &(&1.ref == "character:1"))
    assert {:ok, projected} = RequestIR.Projection.project(actual, "chat_completions")
    assert logged_body.messages == projected.messages
    assert_receive {:committed_history, [%{role: "checkpoint"} = committed]}
    assert Enum.count(transcript.messages, &(&1.role == "checkpoint")) == 1

    assert MessageCoverage.strip(committed) ==
             MessageCoverage.strip(List.last(transcript.messages))

    assert_compacted_request(run)
  end

  test "equal measurements do not create a checkpoint or send the candidate", %{run: run} do
    dependency = capacity_dependency(run, 25_000, 25_000)
    execute_once(run, dependency)
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, transcript}
    assert_receive {:committed_history, []}
    assert Enum.all?(transcript.messages, &(&1.role != "checkpoint"))
    assert_fallback(run, actual, "no_benefit")
  end

  test "checkpoint transaction failure keeps the original request and never publishes success",
       %{run: run} do
    SQL.query!(Repo, """
    CREATE TEMP TRIGGER reject_prepared_maintenance BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'checkpoint_created'
    BEGIN SELECT RAISE(ABORT, 'maintenance unavailable'); END
    """)

    try do
      dependency = capacity_dependency(run, 25_000, 12_000)
      execute_once(run, dependency)
      assert_receive {:terminal, :run_completed}, 3_000
      assert_receive {:request_result, {:ok, _}, actual, transcript}
      assert Enum.all?(transcript.messages, &(&1.role != "checkpoint"))
      assert_fallback(run, actual, "commit_failed")
    after
      SQL.query(Repo, "DROP TRIGGER IF EXISTS reject_prepared_maintenance")
    end
  end

  test "low pressure sends once without measuring a candidate", %{run: run} do
    execute_once(run, capacity_dependency(run, 10_000, 5_000))
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:counted, original}
    assert_receive {:dispatched, ^original, false}
    refute_received {:counted, _}
    assert_usage(run, 1, 0)
    assert checkpoints(run) == []
  end

  @tag history: :protected_only
  test "protected input over the physical limit stops without generation and explains the capacity boundary",
       %{run: fixture} do
    parent = self()
    author_text = "保留全部作者原话，只讨论人物动机。"
    {:ok, work} = NovelPersistence.WorkRepo.create(%{title: "容量边界验收"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.create(%{work_id: work.id})
    dependency = capacity_dependency(fixture, 70_000, 70_000)

    assert {:ok, spec} =
             NovelApplication.DialoguePlanningService.plan_agent_run(
               %{
                 text: author_text,
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: "capacity-protected-turn"
               },
               nil,
               dependency
             )

    attrs =
      NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
        if event.event_type == :run_failed, do: send(parent, {:capacity_failure_event, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:counted, original}
    assert Jason.encode!(original) =~ author_text
    assert_receive {:capacity_failure_event, delivered}, 3_000
    assert "context_capacity_exceeded" in delivered.reason_codes
    assert delivered.summary =~ "容量不足"
    text = get_in(delivered.payload, [:turn_result, :assistant_message, :text])
    assert text =~ "本次请求未发送"
    assert text =~ "历史记录仍保留"
    refute text =~ "无法连接"

    assert Enum.any?(NovelPersistence.WorkSessionRepo.transcript(session.id), fn entry ->
             entry.role == "user" and entry.content["text"] == author_text
           end)

    refute_received {:dispatched, _, _}
    refute_received {:summary_counted, _}
    refute_received {:summary_dispatched, _}
    refute_received {:counted, _}
    assert_usage(%{run_id: run_id}, 0, 0)
    assert checkpoints(%{run_id: run_id}) == []
  end

  test "a smaller but still over-limit candidate cannot acquire a grant", %{run: run} do
    execute_once(run, capacity_dependency(run, 70_000, 68_000))

    assert_receive {:request_result, {:error, %{reason: :context_capacity_exceeded}}, actual,
                    transcript},
                   3_000

    assert_receive {:terminal, :run_failed}, 3_000
    assert_receive {:counted, _original}
    assert_receive {:counted, _candidate}
    refute_received {:dispatched, _, _}
    # A proven useful intermediate checkpoint remains canonical, but it
    # does not authorize a request which still exceeds the actual hard limit.
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 1
    assert Enum.count(transcript.messages, &(&1.role == "checkpoint")) == 1
    assert_usage(run, 0, 0)
    assert length(checkpoints(run)) == 1
    refute_received {:counted, _}
    refute_received {:summary_dispatched, _}
  end

  @tag history: :mixed
  test "deterministic progress above the low target continues to a necessary summary without a new business attempt",
       %{run: run} do
    count = fn body ->
      json = Jason.encode!(body)

      cond do
        String.contains?(json, @old_material) -> 25_000
        String.contains?(json, @discussion_material) -> 21_000
        true -> 12_000
      end
    end

    execute_once(run, capacity_dependency(run, 25_000, count, business_count: count))
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, transcript}
    assert_receive {:counted, original}
    assert_receive {:counted, deterministic}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, final}
    assert_receive {:dispatched, ^final, _}
    assert Jason.encode!(original) =~ @old_material
    refute Jason.encode!(deterministic) =~ @old_material
    assert Jason.encode!(deterministic) =~ @discussion_material
    refute Jason.encode!(final) =~ @discussion_material
    assert Jason.encode!(final) =~ run.goal.text
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 2
    assert Enum.count(transcript.messages, &(&1.role == "checkpoint")) == 2
    assert length(checkpoints(run)) == 2
    assert_usage(run, 2, 0)
    refute_received {:dispatched, _, _}
    refute_received {:summary_dispatched, _}
    refute_received {:counted, _}

    business =
      Enum.find(
        ProviderRunLog.list_runs(run.run_id),
        &(&1.owner_refs["runtime_admission"] == "agent_run")
      )

    assert business.metadata["maintenance_preflight"]["before_input_tokens"] == 25_000
    assert business.metadata["maintenance_preflight"]["after_input_tokens"] == 12_000
    assert business.metadata["maintenance_preflight"]["status"] == "compacted"
  end

  @tag history: :mixed
  test "a strictly smaller but still overflowing intermediate request can be reduced again before any business grant",
       %{run: run} do
    count = fn body ->
      json = Jason.encode!(body)

      cond do
        String.contains?(json, @old_material) -> 72_000
        String.contains?(json, @discussion_material) -> 68_000
        true -> 12_000
      end
    end

    execute_once(run, capacity_dependency(run, 72_000, count, business_count: count))
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, _}
    assert_receive {:counted, _original}
    assert_receive {:counted, _deterministic}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, final}
    assert_receive {:dispatched, ^final, _}
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 2
    assert_receive {:committed_history, [%{role: "checkpoint"}, %{role: "checkpoint"}] = commits}
    assert Enum.all?(commits, &match?([%{type: "checkpoint"}], &1.blocks))

    assert Enum.all?(
             Enum.filter(actual.messages, &(&1.role == "checkpoint")),
             &match?([%{type: "text"}], &1.blocks)
           )

    assert length(checkpoints(run)) == 2
    assert_usage(run, 2, 0)
    refute_received {:dispatched, _, _}
  end

  @tag history: :mixed
  test "a nonbeneficial second candidate keeps the last committed request and stops",
       %{run: run} do
    count = fn body -> if Jason.encode!(body) =~ @old_material, do: 25_000, else: 21_000 end

    execute_once(run, capacity_dependency(run, 25_000, count, business_count: count))
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, _}
    assert_receive {:counted, _original}
    assert_receive {:counted, deterministic}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, _rejected}
    assert_receive {:dispatched, ^deterministic, true}
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 1
    assert length(checkpoints(run)) == 1
    assert_usage(run, 2, 0)
    refute_received {:counted, _}
    refute_received {:summary_dispatched, _}

    business =
      Enum.find(
        ProviderRunLog.list_runs(run.run_id),
        &(&1.owner_refs["runtime_admission"] == "agent_run")
      )

    assert business.metadata["maintenance_preflight"]["status"] == "partially_compacted"
    assert business.metadata["maintenance_preflight"]["stop_reason"] == "no_benefit"
    assert business.metadata["maintenance_preflight"]["before_input_tokens"] == 25_000
    assert business.metadata["maintenance_preflight"]["after_input_tokens"] == 21_000
  end

  test "a concurrent session append invalidates the measured candidate inside the write transaction",
       %{run: run} do
    probe = fn ->
      late = %{run | run_id: "run-late-maintenance", parent_turn_ref: "turn-late-maintenance"}

      AuthoringTranscript.new(late,
        base_text: "并发轮",
        author_text: "其他任务的新作者决定",
        author_turn_ref: late.parent_turn_ref
      )
      |> TestAuthoringSessionFixtures.append_segment!(status: "completed")
    end

    execute_once(run, capacity_dependency(run, 25_000, 12_000, candidate_probe: probe))
    assert_receive {:request_result, {:error, %{reason: :maintenance_view_changed}}, _, _}, 3_000
    assert_receive {:terminal, :run_failed}, 3_000
    assert_receive {:counted, _original}
    assert_receive {:counted, _candidate}
    refute_received {:dispatched, _, _}
    assert_usage(run, 0, 0)
    assert checkpoints(run) == []

    assert TestAuthoringSessionFixtures.persisted_transcript("run-late-maintenance").messages !=
             []
  end

  test "cancel during candidate measurement stops the owned probe without a checkpoint or grant",
       %{run: run} do
    parent = self()

    probe = fn ->
      send(parent, {:candidate_waiting, self()})

      receive do
        :never -> :ok
      end
    end

    execute_once(run, capacity_dependency(run, 25_000, 12_000, candidate_probe: probe))
    assert_receive {:candidate_waiting, worker}, 3_000
    monitor = Process.monitor(worker)
    assert :ok = AgentRunService.cancel(run.run_id)
    assert_receive {:DOWN, ^monitor, :process, ^worker, _}, 2_000
    wait_cancelled(run.run_id, 200)
    refute_received {:dispatched, _, _}
    assert_usage(run, 0, 0)
    assert checkpoints(run) == []
  end

  test "a proven connection refusal retries only the committed request, not its original history",
       %{run: run} do
    {:ok, listener} = :gen_tcp.listen(0, [:binary, ip: {127, 0, 0, 1}, active: false])
    {:ok, {_address, port}} = :inet.sockname(listener)
    :ok = :gen_tcp.close(listener)

    dependency =
      capacity_dependency(run, 25_000, 12_000,
        endpoint: "http://127.0.0.1:#{port}/v1",
        eventsource_fn: nil
      )

    execute_once(run, dependency)
    assert_receive {:request_result, {:error, _}, actual, transcript}, 3_000
    assert_receive {:terminal, :run_failed}, 3_000
    assert_receive {:counted, original}
    assert_receive {:counted, candidate}
    assert_receive {:counted, ^candidate}
    refute_received {:counted, _}
    assert Jason.encode!(original) =~ @old_material
    refute Jason.encode!(candidate) =~ @old_material
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 1
    assert_receive {:committed_history, [%{role: "checkpoint"}]}
    assert Enum.count(transcript.messages, &(&1.role == "checkpoint")) == 1
    assert length(checkpoints(run)) == 1

    records = ProviderRunLog.list_runs(run.run_id)
    assert length(records) == 2
    [first, second] = Enum.sort_by(records, & &1.owner_refs["attempt_index"])
    assert second.owner_refs["previous_attempt_ref"] == first.id

    assert first.metadata["request_capacity"]["body_sha256"] ==
             second.metadata["request_capacity"]["body_sha256"]
  end

  defp wait_cancelled(_run_id, 0), do: flunk("cancelled runtime did not settle")

  defp wait_cancelled(run_id, remaining) do
    {:ok, state} = AgentRunService.state(run_id)

    if state.run.status != :cancelled or state.current_task? do
      Process.sleep(10)
      wait_cancelled(run_id, remaining - 1)
    end
  end

  test "a new native tool obtains maintenance from its ordinary runtime execution and keeps the full catalog",
       %{run: run} do
    alias NovelAgent.Provider.NativeToolExchange

    parent = self()
    dependency = capacity_dependency(run, 25_000, 12_000, reply_tool: "report_new_tool")

    start_run(run, fn active, sequence, snapshot ->
      transcript =
        AuthoringTranscript.new(active,
          base_text: "保留当前任务",
          author_text: active.goal.text,
          author_turn_ref: active.parent_turn_ref,
          tools: [
            %{name: "report_new_tool", description: "新业务工具", input_schema: %{type: "object"}},
            %{name: "another_tool", description: "同一会话另一工具", input_schema: %{type: "object"}}
          ]
        )
        |> AuthoringSessionHistory.compose(snapshot.initial_session_history)

      {:ok, source} = AuthoringTranscript.to_request_ir(transcript)

      execution =
        ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :writer)

      {parsed, session} =
        NativeToolExchange.run(
          source,
          execution,
          "report_new_tool",
          fn _result, _attempt, actual ->
            send(parent, {:actual_native_request, actual})
            %{status: :ok}
          end,
          fn code, detail -> %{status: :error, code: code, detail: detail} end
        )

      assert parsed.status == :ok, inspect(parsed)
      assert Enum.map(session.request_ir.tools, & &1.name) == ["report_new_tool", "another_tool"]

      closed =
        RequestIR.append_validation_result(
          session.request_ir,
          "new-native-call",
          "passed",
          "accepted"
        )

      {:ok, updated} = AuthoringTranscript.from_request_ir(closed)
      {:complete, complete_decision(active, sequence), %{judgment_transcript: updated}}
    end)

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:actual_native_request, actual}
    assert Enum.map(actual.tools, & &1.name) == ["report_new_tool"]
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 1
    assert RequestIR.usable_observation_refs(actual) == []
    assert_compacted_request(run)
    persisted = TestAuthoringSessionFixtures.persisted_transcript(run.run_id)

    assert Enum.map(persisted.tools, &RequestIR.Tools.name/1) == [
             "report_new_tool",
             "another_tool"
           ]
  end

  test "an independent operation with the same run identity is not a session maintenance request",
       %{run: run} do
    dependency = capacity_dependency(run, 25_000, 12_000)
    parent = self()

    start_run(run, fn active, sequence, snapshot ->
      request =
        RequestIR.Operation.text_operation(%{
          profile_ref: "independent_material",
          run: RequestIR.run_envelope(active),
          text: @old_material
        })

      execution =
        ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :planner)

      assert {:ok, facts} = Execution.execute(execution, request)
      send(parent, {:independent_facts, facts})
      {:complete, complete_decision(active, sequence), %{}}
    end)

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:independent_facts, facts}
    assert facts.provider_run.metadata.maintenance_preflight.status == :not_applicable
    assert_receive {:counted, original}
    assert_receive {:dispatched, ^original, false}
    refute_received {:counted, _}
    assert_usage(run, 1, 0)
    assert checkpoints(run) == []
  end

  @tag history: :discussion
  test "necessary summary is an operation of the current task, not a second business step", %{
    run: run
  } do
    execute_once(run, capacity_dependency(run, 25_000, 12_000))

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, transcript}
    assert_receive {:counted, original}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, candidate}
    assert_receive {:dispatched, ^candidate, true}
    assert Jason.encode!(original) =~ @old_material
    refute Jason.encode!(candidate) =~ @old_material
    assert Jason.encode!(candidate) =~ "旧讨论摘要"
    assert Jason.encode!(candidate) =~ run.goal.text
    assert length(checkpoints(run)) == 1
    assert Enum.count(transcript.messages, &(&1.role == "checkpoint")) == 1
    assert Enum.count(actual.messages, &(&1.role == "checkpoint")) == 1
    assert_usage(run, 2, 0)
    refute_received {:summary_dispatched, _}
    refute_received {:dispatched, _, _}

    records = ProviderRunLog.list_runs(run.run_id)
    summary_record = Enum.find(records, &(&1.owner_refs["operation"] == "transcript_compaction"))
    business = Enum.find(records, &(&1.owner_refs["runtime_admission"] == "agent_run"))
    assert summary_record.owner_refs["maintenance_origin"] == "request_preflight"
    assert summary_record.step_id == nil
    assert summary_record.operation_checkpoint == nil
    assert is_binary(business.step_id)
    assert business.metadata["maintenance_preflight"]["status"] == "compacted"
    assert business.metadata["maintenance_preflight"]["kind"] == "summary"
    checkpoint = Enum.find(transcript.messages, &(&1.role == "checkpoint"))
    assert hd(checkpoint.blocks).discussion.provider_run_ref == summary_record.id
    assert hd(checkpoint.blocks).discussion.response_text == summary_response()

    assert Jason.encode!(
             TestAuthoringSessionFixtures.persisted_transcript("run-old-maintenance").messages
           ) =~ @old_material
  end

  @tag history: :discussion
  test "the remaining business grant is not spent on a summary", %{run: run} do
    run = put_in(run.budget.max_provider_calls, 1)
    execute_once(run, capacity_dependency(run, 25_000, 12_000))

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:counted, original}
    assert_receive {:dispatched, ^original, false}
    refute_received {:summary_counted, _}
    refute_received {:summary_dispatched, _}
    refute_received {:counted, _}
    assert_usage(run, 1, 0)
    assert checkpoints(run) == []
    assert [record] = ProviderRunLog.list_runs(run.run_id)

    assert record.metadata["maintenance_preflight"]["status"] ==
             "maintenance_provider_budget_exhausted"
  end

  @tag history: :discussion
  test "a low pressure discussion does not spend a summary call", %{run: run} do
    execute_once(run, capacity_dependency(run, 10_000, 6_000))
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:counted, original}
    assert_receive {:dispatched, ^original, false}
    refute_received {:summary_counted, _}
    refute_received {:summary_dispatched, _}
    assert_usage(run, 1, 0)
    assert checkpoints(run) == []
  end

  @tag history: :short_discussion
  test "soft pressure retains a short old discussion rather than spending a summary call", %{
    run: run
  } do
    short = "已核对第03章正文及张小葵、韩岳勋的角色资料，暂不修改设定。"

    dependency =
      capacity_dependency(run, 34_164, 34_806,
        business_count: fn body ->
          if Jason.encode!(body) =~ short, do: 34_164, else: 34_806
        end
      )

    execute_once(run, dependency)
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:counted, original}
    assert_receive {:dispatched, ^original, false}
    assert Jason.encode!(original) =~ "已核对第03章正文及张小葵、韩岳勋的角色资料，暂不修改设定。"
    refute_received {:summary_counted, _}
    refute_received {:summary_dispatched, _}
    refute_received {:counted, _}
    assert_usage(run, 1, 0)
    assert checkpoints(run) == []
  end

  @tag history: :short_discussion
  test "an older low-value pending response does not block a new beneficial summary", %{run: run} do
    previous = %{run | run_id: "run-short-maintenance", parent_turn_ref: "turn-short-maintenance"}

    execute_once(previous, capacity_dependency(previous, 70_000, 70_000))
    assert_receive {:terminal, :run_failed}, 3_000
    assert_receive {:request_result, {:error, %{reason: :context_capacity_exceeded}}, _, _}
    assert_receive {:counted, _}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, _}
    refute_received {:dispatched, _, _}
    assert checkpoints(previous) == []

    assert [%{id: previous_ref, operation_checkpoint: %{} = original_response}] =
             ProviderRunLog.list_runs(previous.run_id)

    seed_discussion(run, "run-later-discussion", @discussion_material)

    dependency =
      capacity_dependency(run, 25_000, 12_000,
        business_count: fn body ->
          if Jason.encode!(body) =~ @discussion_material, do: 25_000, else: 12_000
        end
      )

    execute_once(run, dependency)
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, _, transcript}
    assert_receive {:counted, original}
    assert_receive {:summary_counted, next_summary}
    assert_receive {:summary_dispatched, ^next_summary}
    assert_receive {:counted, candidate}
    assert_receive {:dispatched, ^candidate, true}
    assert Jason.encode!(original) =~ @discussion_material
    refute Jason.encode!(candidate) =~ @discussion_material
    assert Jason.encode!(candidate) =~ "已核对第03章正文及张小葵、韩岳勋的角色资料，暂不修改设定。"

    assert [%{blocks: [%{discussion: discussion}]}] =
             Enum.filter(transcript.messages, &(&1.role == "checkpoint"))

    refute discussion.provider_run_ref == previous_ref
    assert ProviderRunLog.get_run(discussion.provider_run_ref).operation_checkpoint == nil
    assert ProviderRunLog.get_run(previous_ref).operation_checkpoint == original_response
    assert_usage(run, 2, 0)
    refute_received {:summary_dispatched, _}
    refute_received {:counted, _}
  end

  @tag history: :discussion
  test "a measured nonbeneficial summary cannot be committed by the old safe point", %{run: run} do
    execute_once(run, capacity_dependency(run, 25_000, 25_000))
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, _}
    assert_receive {:counted, original}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, _candidate}
    assert_receive {:dispatched, ^original, false}
    assert Enum.all?(actual.messages, &(&1.role != "checkpoint"))
    assert checkpoints(run) == []
    assert_usage(run, 2, 0)

    assert {:ok, pending} = NovelApplication.TranscriptCompactionSummary.pending_plan(run)
    assert pending.discussion.response_text == summary_response()

    assert ProviderRunLog.get_run(pending.discussion.provider_run_ref).operation_checkpoint[
             "response_text"
           ] == summary_response()
  end

  @tag history: :discussion
  test "a later prepared request recovers the same pending summary without consuming its final business grant",
       %{run: run} do
    run = put_in(run.budget.max_provider_calls, 3)
    marker = "复核当前任务的第二次请求"
    parent = self()

    candidate_count = fn body ->
      if Jason.encode!(body) =~ marker, do: 12_000, else: 25_000
    end

    dependency = capacity_dependency(run, 25_000, candidate_count)

    start_run(run, fn active, sequence, snapshot ->
      transcript =
        AuthoringTranscript.new(active,
          base_text: "保留当前任务",
          author_text: active.goal.text,
          author_turn_ref: active.parent_turn_ref
        )
        |> AuthoringSessionHistory.compose(snapshot.initial_session_history)

      {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)

      execution =
        ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :planner)

      assert {:ok, first} = Execution.execute(execution, ir)
      assert first.provider_run.metadata.maintenance_preflight.status == :no_benefit

      assert {:ok, pending} = NovelApplication.TranscriptCompactionSummary.pending_plan(active)
      ref = pending.discussion.provider_run_ref

      assert ProviderRunLog.get_run(ref).operation_checkpoint["response_text"] ==
               summary_response()

      first_source = RequestIR.append_committed_messages(ir, first.committed_messages)

      second_source =
        RequestIR.append_scope_update(
          first_source,
          %{work_id: active.work_id, operation: %{role: "continuation", note: marker}},
          %{
            "scope_revision" => RequestIR.next_scope_revision(first_source),
            "change_reason" => "continuation"
          },
          [],
          []
        )

      assert {:ok, second} = Execution.execute(execution, second_source)
      assert second.provider_run.metadata.maintenance_preflight.kind == :recovered
      assert second.provider_run.metadata.maintenance_preflight.status == :compacted
      assert ProviderRunLog.get_run(ref).operation_checkpoint == nil
      canonical = RequestIR.append_committed_messages(second_source, second.committed_messages)
      {:ok, updated} = AuthoringTranscript.from_request_ir(canonical)
      checkpoint = Enum.find(updated.messages, &(&1.role == "checkpoint"))
      assert hd(checkpoint.blocks).discussion.provider_run_ref == ref
      assert hd(checkpoint.blocks).discussion.response_text == summary_response()
      send(parent, {:recovered, ref})
      {:complete, complete_decision(active, sequence), %{judgment_transcript: updated}}
    end)

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:recovered, ref}
    assert_receive {:counted, first_original}
    assert_receive {:summary_counted, summary}
    assert_receive {:summary_dispatched, ^summary}
    assert_receive {:counted, _first_candidate}
    assert_receive {:dispatched, ^first_original, false}
    assert_receive {:counted, second_original}
    assert_receive {:counted, second_candidate}
    assert_receive {:dispatched, ^second_candidate, true}
    assert Jason.encode!(second_original) =~ marker
    assert Jason.encode!(second_candidate) =~ marker
    refute Jason.encode!(second_candidate) =~ @old_material
    assert first_original != second_original
    refute_received {:summary_counted, _}
    refute_received {:summary_dispatched, _}
    refute_received {:dispatched, _, _}
    assert length(checkpoints(run)) == 1
    assert_usage(run, 3, 0)

    summaries =
      Enum.filter(
        ProviderRunLog.list_runs(run.run_id),
        &(&1.owner_refs["operation"] == "transcript_compaction")
      )

    assert [%{id: ^ref}] = summaries
  end

  @tag history: :discussion
  test "a source that becomes active during summary measurement invalidates the original request before admission",
       %{run: run} do
    change_source = fn ->
      assert {:ok, _} =
               AgentRunLog.upsert_run(%{
                 id: "run-old-maintenance",
                 status: "running",
                 phase: "executing"
               })
    end

    execute_once(run, capacity_dependency(run, 25_000, 12_000, summary_probe: change_source))

    assert_receive {:request_result, {:error, %{reason: :discussion_summary_source_mismatch}}, _,
                    _},
                   3_000

    assert_receive {:terminal, :run_failed}, 3_000
    assert_receive {:counted, _original}
    assert_receive {:summary_counted, _summary}
    refute_received {:summary_dispatched, _}
    refute_received {:dispatched, _, _}
    assert_usage(run, 0, 0)
    assert checkpoints(run) == []
  end

  defp execute_once(run, dependency) do
    parent = self()

    start_run(run, fn active, sequence, snapshot ->
      transcript =
        AuthoringTranscript.new(active,
          base_text: "保留当前任务",
          author_text: active.goal.text,
          author_turn_ref: active.parent_turn_ref
        )
        |> AuthoringSessionHistory.compose(snapshot.initial_session_history)

      assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)

      execution =
        ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :planner)

      {status, facts} = result = Execution.execute(execution, ir)
      committed_messages = Execution.committed_messages(result)
      send(parent, {:committed_history, facts.committed_messages})
      actual = Execution.actual_request(result, ir)
      canonical = RequestIR.append_committed_messages(ir, committed_messages)
      assert Enum.take(canonical.messages, length(ir.messages)) == ir.messages
      assert canonical.refs == ir.refs
      assert canonical.tools == ir.tools
      {:ok, updated} = AuthoringTranscript.from_request_ir(canonical)
      result = if status == :ok, do: {:ok, facts.result}, else: {:error, facts.error}

      send(parent, {:request_result, result, actual, updated})

      case result do
        {:ok, _} ->
          {:complete, complete_decision(active, sequence), %{judgment_transcript: updated}}

        {:error, reason} ->
          {:error, reason, %{judgment_transcript: updated}}
      end
    end)
  end

  defp assert_compacted_request(run) do
    assert_receive {:counted, original}
    assert_receive {:counted, candidate}
    assert_receive {:dispatched, body, true}
    assert body == candidate
    assert Jason.encode!(original) =~ @old_material
    refute Jason.encode!(body) =~ @old_material
    assert Jason.encode!(body) =~ "旧作者原话"
    assert Jason.encode!(body) =~ run.goal.text
    assert byte_size(Jason.encode!(body)) < byte_size(Jason.encode!(original))
    refute_received {:counted, _}
    refute_received {:dispatched, _, _}
    assert_usage(run, 1, 0)
    assert [record] = ProviderRunLog.list_runs(run.run_id)
    assert record.metadata["request_capacity"]["input_tokens"] == 12_000
    assert record.metadata["maintenance_preflight"]["status"] == "compacted"
    assert record.metadata["maintenance_preflight"]["before_input_tokens"] > 12_000
    assert record.metadata["maintenance_preflight"]["after_input_tokens"] == 12_000
    assert length(checkpoints(run)) == 1

    persisted = TestAuthoringSessionFixtures.persisted_transcript(run.run_id)
    assert Enum.count(persisted.messages, &(&1.role == "checkpoint")) == 1
    old = TestAuthoringSessionFixtures.persisted_transcript("run-old-maintenance")
    assert Jason.encode!(old.messages) =~ @old_material
  end

  defp assert_fallback(run, actual, status) do
    assert_receive {:counted, original}
    assert_receive {:counted, candidate}
    assert_receive {:dispatched, body, false}
    assert body == original
    refute body == candidate
    assert Jason.encode!(body) =~ @old_material
    assert Enum.all?(actual.messages, &(&1.role != "checkpoint"))
    refute_received {:counted, _}
    refute_received {:dispatched, _, _}
    assert_usage(run, 1, 0)
    assert [record] = ProviderRunLog.list_runs(run.run_id)
    assert record.metadata["maintenance_preflight"]["status"] == status
    assert checkpoints(run) == []
  end

  defp checkpoints(run) do
    Enum.filter(
      AgentRunLog.list_events(run.run_id),
      &(&1.event_type in ["checkpoint_created", :checkpoint_created])
    )
  end

  defp seed_history(run) do
    previous = %{run | run_id: "run-old-maintenance", parent_turn_ref: "turn-old-maintenance"}

    transcript =
      AuthoringTranscript.new(previous,
        base_text: "旧轮任务",
        author_text: "旧作者原话",
        author_turn_ref: previous.parent_turn_ref,
        tools: [%{name: "read_character", description: "读取", input_schema: %{type: "object"}}]
      )
      |> AuthoringTranscript.append_assistant("旧材料读取", [
        RequestIR.tool_call_block(
          "read_character",
          %{"character_ref" => "character:1"},
          "old-exchange"
        )
      ])
      |> AuthoringTranscript.append_observation("old-exchange", %{
        status: "ok",
        content: %{summary: @old_material},
        source_refs: [%{ref: "character:1", version: 2}],
        versions: %{"character:1" => 2}
      })

    TestAuthoringSessionFixtures.append_segment!(transcript, status: "completed")
  end

  defp seed_discussion(run, id \\ "run-old-maintenance", text \\ @old_material) do
    previous = %{run | run_id: id, parent_turn_ref: "turn-" <> id}

    AuthoringTranscript.new(previous,
      base_text: "旧轮任务",
      author_text: "旧作者原话",
      author_turn_ref: previous.parent_turn_ref
    )
    |> AuthoringTranscript.append_assistant(text, [])
    |> TestAuthoringSessionFixtures.append_segment!(status: "completed")
  end

  defp summary_request?(body),
    do:
      Enum.any?(body.messages, fn msg ->
        msg.role == "system" and String.contains?(msg.content, "你正在整理本作品会话中较早的历史工作单元。")
      end)

  defp summary_response do
    Jason.encode!(%{
      version: "authoring-discussion-summary/v3",
      summary: "旧讨论摘要，原材料仍可回查",
      entries: [%{source_index: 0, retained_fragment_indices: []}]
    })
  end

  defp reply_choice(opts) do
    case Keyword.get(opts, :reply_tool) do
      nil ->
        %{"delta" => %{"content" => @reply}}

      name ->
        %{
          "delta" => %{
            "tool_calls" => [
              %{
                "index" => 0,
                "id" => "new-native-call",
                "type" => "function",
                "function" => %{"name" => name, "arguments" => "{}"}
              }
            ]
          },
          "index" => 0,
          "finish_reason" => "tool_calls"
        }
    end
  end

  defp fixture_count(count, body) when is_function(count, 1), do: count.(body)
  defp fixture_count(count, _body), do: count

  defp capacity_dependency(run, before, after_count, opts \\ []) do
    parent = self()

    RuntimeConfig.put_provider_config(:splash,
      endpoint: Keyword.get(opts, :endpoint, "http://fixture.invalid/v1"),
      model: "fixture",
      timeout: 1000,
      max_tokens: 100,
      log_fn: Keyword.get(opts, :log_fn),
      get_fn: fn _, _ ->
        {:ok, 200, %{"data" => [%{"id" => "fixture", "context_length" => 65_536}]}}
      end,
      http_fn: fn _, body, _ ->
        if summary_request?(body) do
          send(parent, {:summary_counted, body})
          Keyword.get(opts, :summary_probe, fn -> :ok end).()
          {:ok, 200, %{"input_tokens" => 2_000}}
        else
          send(parent, {:counted, body})

          count =
            if is_function(opts[:business_count], 1) do
              opts[:business_count].(body)
            else
              if String.contains?(Jason.encode!(body), @old_material) do
                before
              else
                Keyword.get(opts, :candidate_probe, fn -> :ok end).()
                fixture_count(after_count, body)
              end
            end

          {:ok, 200, %{"input_tokens" => count}}
        end
      end,
      eventsource_fn: fn _, body, _, on_data ->
        if summary_request?(body) do
          send(parent, {:summary_dispatched, body})

          on_data.(
            "data: " <>
              Jason.encode!(%{
                "choices" => [
                  %{
                    "index" => 0,
                    "delta" => %{"content" => summary_response()},
                    "finish_reason" => "stop"
                  }
                ],
                "model" => "fixture",
                "usage" => %{"prompt_tokens" => 2_000, "completion_tokens" => 40}
              }) <> "\n\n"
          )
        else
          send(parent, {:dispatched, body, length(checkpoints(run)) == 1})

          on_data.(
            "data: " <>
              Jason.encode!(%{
                "choices" => [reply_choice(opts)],
                "model" => "fixture",
                "usage" => %{
                  "prompt_tokens" =>
                    if is_function(opts[:business_count], 1) do
                      opts[:business_count].(body)
                    else
                      if(String.contains?(Jason.encode!(body), @old_material),
                        do: before,
                        else: fixture_count(after_count, body)
                      )
                    end,
                  "completion_tokens" => 10
                }
              }) <> "\n\n"
          )
        end

        on_data.("data: [DONE]\n\n")
        {:ok, 200, ""}
      end
    )

    if Keyword.has_key?(opts, :eventsource_fn) do
      RuntimeConfig.put_provider_config(
        :splash,
        Keyword.put(
          RuntimeConfig.provider_config(:splash),
          :eventsource_fn,
          opts[:eventsource_fn]
        )
      )
    end

    Execution.dependency(provider: :splash, params: InferenceParams.new(max_tokens: 100))
  end
end

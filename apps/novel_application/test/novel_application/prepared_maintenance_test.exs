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
  alias NovelPersistence.{AgentRunLog, ProviderRunLog, Repo}

  @old_material String.duplicate("旧章节原始材料不可直接丢弃。", 400)
  @reply "我建议先讨论人物动机，不生成候选。"

  setup do
    context = TestTranscriptCompaction.setup()
    prior = RuntimeConfig.provider_config(:splash)
    on_exit(fn -> RuntimeConfig.put_provider_config(:splash, prior) end)

    Application.put_env(:novel_application, :auto_maintenance, %{
      enabled: true,
      keep_recent_items: 0
    })

    seed_history(context.run)
    context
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
    dependency = capacity_dependency(run, 70_000, 12_000)
    execute_once(run, dependency)
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, _actual, transcript}
    assert Enum.count(transcript.messages, &(&1.role == "checkpoint")) == 1
    assert_compacted_request(run)
  end

  test "equal measurements do not create a checkpoint or send the candidate", %{run: run} do
    dependency = capacity_dependency(run, 25_000, 25_000)
    execute_once(run, dependency)
    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:request_result, {:ok, _}, actual, transcript}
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

  test "a smaller but still over-limit candidate cannot acquire a grant", %{run: run} do
    execute_once(run, capacity_dependency(run, 70_000, 68_000))

    assert_receive {:request_result, {:error, %{reason: :context_capacity_exceeded}}, actual,
                    transcript},
                   3_000

    assert_receive {:terminal, :run_failed}, 3_000
    assert_receive {:counted, _original}
    assert_receive {:counted, _candidate}
    refute_received {:dispatched, _, _}
    assert Enum.all?(actual.messages, &(&1.role != "checkpoint"))
    assert Enum.all?(transcript.messages, &(&1.role != "checkpoint"))
    assert_usage(run, 0, 0)
    assert checkpoints(run) == []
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

      {status, facts} = Execution.execute(execution, ir)
      actual = Map.get(facts, :actual_request, ir)
      {:ok, updated} = AuthoringTranscript.from_request_ir(actual)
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

  defp capacity_dependency(run, before, after_count, opts \\ []) do
    parent = self()

    RuntimeConfig.put_provider_config(:splash,
      endpoint: Keyword.get(opts, :endpoint, "http://fixture.invalid/v1"),
      model: "fixture",
      timeout: 1000,
      max_tokens: 100,
      log_fn: nil,
      get_fn: fn _, _ ->
        {:ok, 200, %{"data" => [%{"id" => "fixture", "context_length" => 65_536}]}}
      end,
      http_fn: fn _, body, _ ->
        send(parent, {:counted, body})

        count =
          if String.contains?(Jason.encode!(body), @old_material) do
            before
          else
            Keyword.get(opts, :candidate_probe, fn -> :ok end).()
            after_count
          end

        {:ok, 200, %{"input_tokens" => count}}
      end,
      eventsource_fn: fn _, body, _, on_data ->
        send(parent, {:dispatched, body, length(checkpoints(run)) == 1})

        on_data.(
          "data: " <>
            Jason.encode!(%{
              "choices" => [reply_choice(opts)],
              "model" => "fixture",
              "usage" => %{
                "prompt_tokens" =>
                  if(String.contains?(Jason.encode!(body), @old_material),
                    do: before,
                    else: after_count
                  ),
                "completion_tokens" => 10
              }
            }) <> "\n\n"
        )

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

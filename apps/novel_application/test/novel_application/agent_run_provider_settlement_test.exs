Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunProviderSettlementTest do
  @moduledoc "CP1b.2: real Gateway and persistent execution facts, independent of planner result counters."
  use ExUnit.Case, async: false

  import NovelApplication.TestProviderFactFixtures,
    only: [start_run: 2, capture: 1, complete_decision: 2, assert_usage: 3]

  alias NovelAgent.Provider.{AdapterExecution, Execution, Result}

  alias NovelApplication.{
    AgentRunService,
    ProviderActivityProjector,
    TestTranscriptCompaction
  }

  alias NovelApplication.AgentRunBudget
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Operation
  alias NovelDomain.AgentNextStepDecision
  alias NovelPersistence.{AgentRunLog, ProviderRunLog}

  # Reuse the existing deterministic Gateway adapter and shared sandbox fixture.
  setup do: TestTranscriptCompaction.setup()

  test "prepared soft pressure is persisted with the actual call without an extra grant", %{
    run: run
  } do
    dependency = capacity_dependency(65_536, 25_000)

    start_run(run, fn active, sequence, snapshot ->
      assert {:ok, _facts} = execute(active, snapshot, dependency)
      {:complete, complete_decision(active, sequence), %{}}
    end)

    assert_receive {:terminal, :run_completed}, 2_000
    assert_usage(run, 1, 0)
    assert_receive {:capacity_dispatch, _body}
    refute_received {:capacity_dispatch, _}
    assert [record] = ProviderRunLog.list_runs(run.run_id)
    assert record.metadata["request_capacity"]["input_tokens"] == 25_000
    assert record.metadata["context_pressure"]["decision"] == "maintenance_due"
    assert record.metadata["context_pressure"]["hard_status"] == "within_reported_limit"
    assert record.metadata["context_pressure"]["maintenance_trigger"] == 22_400
    assert record.metadata["context_pressure"]["maintenance_target"] == 19_200
    assert record.metadata["maintenance_preflight"]["status"] == "not_applicable"

    assert record.metadata["maintenance_preflight"]["body_sha256"] ==
             record.metadata["request_capacity"]["body_sha256"]
  end

  test "application safety margin blocks the actual prepared request before physical admission",
       %{run: run} do
    dependency = capacity_dependency(1_000, 895)
    parent = self()

    start_run(run, fn active, _sequence, snapshot ->
      assert {:error, facts} = execute(active, snapshot, dependency)
      send(parent, {:capacity_rejection, facts.error})
      {:error, :context_capacity_exceeded}
    end)

    assert_receive {:capacity_rejection,
                    %{type: :provider_execution_not_admitted, reason: :context_capacity_exceeded}},
                   2_000

    assert_receive {:terminal, :run_failed}, 2_000
    assert_usage(run, 0, 0)
    assert ProviderRunLog.list_runs(run.run_id) == []
    refute_received {:capacity_dispatch, _}
  end

  test "physical overflow reaches the application maintenance preflight before any grant", %{
    run: run
  } do
    dependency = capacity_dependency(1_000, 950)
    parent = self()

    start_run(run, fn active, _sequence, snapshot ->
      assert {:error, facts} = execute(active, snapshot, dependency)
      send(parent, {:overflow_facts, facts})
      {:error, :context_capacity_exceeded}
    end)

    assert_receive {:overflow_facts, facts}, 2_000
    assert facts.error.reason == :context_capacity_exceeded
    assert facts.provider_run.metadata.request_capacity.assessment == :exceeded
    assert facts.provider_run.metadata.context_pressure.hard_status == :exceeded
    assert facts.provider_run.metadata.maintenance_preflight.status == :not_applicable
    assert facts.events == []
    assert facts.output == nil
    assert_receive {:terminal, :run_failed}, 2_000
    assert_usage(run, 0, 0)
    assert ProviderRunLog.list_runs(run.run_id) == []
    refute_received {:capacity_dispatch, _}
  end

  test "active prepared maintenance rejects a candidate without measured benefit",
       %{run: run} do
    alias NovelApplication.AuthoringTranscript

    Application.put_env(:novel_application, :auto_maintenance, %{
      enabled: true,
      keep_recent_items: 0
    })

    dependency = capacity_dependency(65_536, 25_000)

    start_run(run, fn active, sequence, snapshot ->
      transcript =
        AuthoringTranscript.new(active,
          base_text: "当前测试任务",
          author_text: "旧作者原话",
          author_turn_ref: "turn-old",
          tools: [%{name: "read_character", description: "读取", input_schema: %{type: "object"}}]
        )
        |> AuthoringTranscript.append_assistant("旧操作", [
          RequestIR.tool_call_block(
            "read_character",
            %{"character_ref" => "character:1"},
            "old-exchange"
          )
        ])
        |> AuthoringTranscript.append_observation("old-exchange", %{
          status: "ok",
          content: %{summary: "真实旧材料"},
          source_refs: [%{ref: "character:1", version: 2}],
          versions: %{"character:1" => 2}
        })
        |> AuthoringTranscript.append_author_turn("当前作者原话", active.parent_turn_ref)

      assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)

      assert {:ok, facts} =
               dependency
               |> ProviderActivityProjector.with_stage_sink(snapshot, purpose: :planner)
               |> Execution.execute(ir)

      assert facts.provider_run.metadata.maintenance_preflight.status == :no_benefit
      assert facts.committed_messages == []
      assert facts.actual_request.messages == ir.messages
      assert facts.actual_request.tools == ir.tools
      assert facts.actual_request.run == ir.run
      assert facts.actual_request.system == ir.system
      assert facts.actual_request.supply != nil
      assert {:error, :selected_request_not_history} = RequestIR.validate(facts.actual_request)
      {:complete, complete_decision(active, sequence), %{}}
    end)

    assert_receive {:terminal, :run_completed}, 2_000
    assert_usage(run, 1, 0)
    assert_receive {:capacity_dispatch, body}
    assert Jason.encode!(body) =~ "真实旧材料"
    assert Jason.encode!(body) =~ "当前作者原话"
    refute_received {:capacity_dispatch, _}
    assert [record] = ProviderRunLog.list_runs(run.run_id)
    assert record.metadata["maintenance_preflight"]["status"] == "no_benefit"

    refute Enum.any?(
             AgentRunLog.list_events(run.run_id),
             &(&1.event_type in [:checkpoint_created, "checkpoint_created"])
           )
  end

  defp capacity_dependency(window, input_tokens) do
    alias NovelAgent.Provider.{InferenceParams, RuntimeConfig}
    prior = RuntimeConfig.provider_config(:splash)
    on_exit(fn -> RuntimeConfig.put_provider_config(:splash, prior) end)
    parent = self()

    RuntimeConfig.put_provider_config(:splash,
      endpoint: "http://fixture.invalid/v1",
      model: "fixture",
      timeout: 100,
      max_tokens: 100,
      log_fn: nil,
      get_fn: fn _, _ ->
        {:ok, 200, %{"data" => [%{"id" => "fixture", "context_length" => window}]}}
      end,
      http_fn: fn _, _, _ -> {:ok, 200, %{"input_tokens" => input_tokens}} end,
      eventsource_fn: fn _, body, _, on_data ->
        send(parent, {:capacity_dispatch, body})

        on_data.(
          "data: " <>
            Jason.encode!(%{
              "choices" => [%{"delta" => %{"content" => "ok"}}],
              "model" => "fixture",
              "usage" => %{"prompt_tokens" => input_tokens, "completion_tokens" => 1}
            }) <> "\n\n"
        )

        on_data.("data: [DONE]\n\n")
        {:ok, 200, ""}
      end
    )

    Execution.dependency(provider: :splash, params: InferenceParams.new(max_tokens: 100))
  end

  test "planning metadata does not invent or aggregate local request counts" do
    alias NovelApplication.AgenticNextStepPlanner

    assert AgenticNextStepPlanner.with_plan_meta({:complete, :decision}, nil) ==
             {:complete, :decision, %{}}

    assert AgenticNextStepPlanner.with_plan_meta(
             {:complete, :decision, %{provider_call_count: 9, suppress_plan_event: true}},
             %{provider_call_count: 7, summary: "plan"}
           ) == {:complete, :decision, %{summary: "plan", suppress_plan_event: true}}
  end

  test "failure diagnostics cannot become accumulated execution state", %{
    run: run,
    dependency: dependency
  } do
    capture(fn ctx ->
      AdapterExecution.materialize_result({:ok, Result.new("actual response")}, ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    start_run(run, fn active, _sequence, snapshot ->
      assert {:ok, _} = execute(active, snapshot, dependency)

      {:error, :actual_step_failed,
       %{
         provider_call_count: 99,
         tool_call_count: 99,
         stage_state: %{provider_call_count: 88, actual_business_fact: "preserved"}
       }}
    end)

    assert_receive {:terminal, :run_failed}, 2_000
    assert_usage(run, 1, 0)
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.stage_state.actual_business_fact == "preserved"
    refute Map.has_key?(state.stage_state, :provider_call_count)
    refute Map.has_key?(state.stage_state, :tool_call_count)
  end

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
             NovelApplication.TestAgenticLoopFixtures.continue_budget(run, :next_step)

    # The existing next-step grant covers three more calls, not three including the old reservation.
    assert budget.max_provider_calls == 4
    assert_receive {:continued, 4}, 2_000
    assert_receive {:terminal, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.provider_usage == %{consumed: 0, reserved: 1, available: 3}
  end

  test "provider quota zero does not block an already authorized group of read actions",
       %{run: run} do
    assert_read_group_admission(run, 4)
  end

  test "an authorized tool group is admitted atomically before any read", %{run: run} do
    assert_read_group_admission(run, 3)
  end

  test "selected-step recovery retains the actual blocked tool-group demand", %{run: run} do
    assert_read_group_admission(run, 3, {:selected_steps, ["characters", "rules"]})
  end

  # 只验证同一运行的原子工具准入，从真实作品读回结果；本例不调用模型。
  defp assert_read_group_admission(run, tool_limit, mode \\ :next_step) do
    parent = self()
    refs = ["profile", "characters", "rules", "stats"]
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "按真实额度读取档案组"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    {:ok, plan} =
      NovelDomain.AgentPlan.new(%{
        plan_id: "plan-#{run.run_id}",
        run_ref: run.run_id,
        version: 1,
        goal_version: run.goal.version,
        steps:
          for(
            query <- ["characters", "rules"],
            do: %{
              step_id: query,
              kind: :explore,
              target_tool_ref: "archive_read",
              exploration_query: query,
              description: "读取档案 #{query}"
            }
          )
      })

    run = %{
      run
      | profile_ref: "judgment_loop_v1",
        work_id: work.id,
        workspace_id: work.id,
        session_id: session.id,
        plan: plan,
        plan_ref: plan.plan_id,
        plan_version: plan.version,
        authority_scope: %{production_write: false, allowed_tools: ["archive_read"]},
        budget: %{run.budget | max_provider_calls: 0, max_tool_calls: tool_limit, max_steps: 4}
    }

    start_run(run, fn active, sequence, snapshot ->
      read_group_next_step(active, sequence, snapshot, parent, refs)
    end)

    if tool_limit < 4 do
      assert_receive {:terminal, :awaiting_author}, 2_000
      refute_receive {:read, _}, 20
      assert {:ok, state} = AgentRunService.state(run.run_id)
      assert state.run.consumed_budget.tool_calls == 0

      assert {:ok, %{budget: budget}} =
               NovelApplication.TestAgenticLoopFixtures.continue_budget(run, mode)

      assert budget.max_tool_calls == 4
    end

    for ref <- refs, do: assert_receive({:read, ^ref}, 2_000)

    assert_receive {:terminal, :run_completed}, 2_000
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 4

    assert Enum.map(state.run.plan.steps, &{&1.step_id, &1.status}) == [
             {"characters", :done},
             {"rules", :done}
           ]

    assert state.provider_usage.consumed == 0
    assert state.provider_usage.reserved == 0
    assert ProviderRunLog.list_runs(run.run_id) == []
  end

  defp read_group_next_step(
         run,
         sequence,
         %{stage_state: %{read_group_completed: true}},
         _parent,
         _refs
       ),
       do: {:complete, complete_decision(run, sequence)}

  defp read_group_next_step(run, sequence, _snapshot, parent, refs) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "read-group-#{sequence}",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :execute_step,
        summary: "执行已授权读取组",
        target_tool_ref: "archive_read",
        write_intent: :none,
        risk_hint: :low
      })

    step = fn current, seq, snapshot ->
      execute_read_group(current, seq, snapshot, parent, refs)
    end

    {:execute, step, decision}
  end

  defp execute_read_group(run, sequence, snapshot, parent, refs) do
    actions = Enum.map(refs, &%{ref: "#{run.current_step_ref}:#{&1}", tool_name: "archive_read"})

    with :ok <- AgentRunBudget.admit_tools(snapshot, actions) do
      observations =
        Enum.map(refs, fn query ->
          {:ok, actual} =
            NovelApplication.ExplorationService.run(
              run.work_id,
              "archive_read",
              query,
              run.session_id
            )

          send(parent, {:read, query})

          {:ok, obs} =
            NovelDomain.AgentObservation.new(%{
              observation_id: "#{run.current_step_ref}:observation:#{query}",
              run_ref: run.run_id,
              step_ref: run.current_step_ref,
              observation_type: :custom,
              summary: actual.summary,
              source_ref: "#{run.current_step_ref}:#{query}",
              evidence_refs: ["#{run.current_step_ref}:#{query}" | actual.refs],
              structured_payload: %{
                stage: :exploration_observed,
                tool: actual.tool,
                query: actual.query,
                outcome: to_string(actual.outcome),
                goal_version: run.goal.version,
                next_offset: Map.get(actual, :next_offset)
              }
            })

          obs
        end)

      {:ok, step} =
        NovelDomain.AgentStep.new(%{
          step_id: run.current_step_ref,
          run_ref: run.run_id,
          sequence: sequence,
          goal: run.goal.text,
          status: :completed,
          idempotency_key: run.current_step_ref
        })

      {:ok,
       %{
         step: step,
         observations: observations,
         stage_state: %{read_group_completed: true},
         progress_signature: "read-group-completed"
       }}
    end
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

  test "judgment repairs two distinct invalid responses then replies within the same root grant",
       %{run: run, dependency: dependency} do
    assert_judgment_feedback(run, dependency, 3, :different, :run_completed, 3)
  end

  test "judgment uses actual admission when the next corrective response has no capacity", %{
    run: run,
    dependency: dependency
  } do
    assert_judgment_feedback(run, dependency, 2, :different, :awaiting_author, 2)
  end

  test "judgment repeated invalid response identities are not new progress", %{
    run: run,
    dependency: dependency
  } do
    assert_judgment_feedback(run, dependency, 5, :repeated, :run_failed, 2)
  end

  defp assert_judgment_feedback(run, dependency, limit, variation, terminal, expected) do
    parent = self()
    run = %{run | budget: %{run.budget | max_provider_calls: limit, max_tool_calls: 0}}
    calls = :counters.new(1, [])

    capture(fn ctx ->
      :counters.add(calls, 1, 1)

      text =
        case {:counters.get(calls, 1), variation} do
          {1, _} -> ""
          {2, :different} -> "内部字段 narrative_role 不得成为作者说明。"
          {2, :repeated} -> ""
          _ -> "我建议先讨论人物动机，不生成候选。"
        end

      AdapterExecution.materialize_result({:ok, Result.new(text)}, ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    start_run(run, fn active, sequence, snapshot ->
      input = NovelApplication.TestAgenticLoopFixtures.judgment_input(plan_run: active)

      input = %{
        input
        | author_text: active.goal.text,
          source_input_ref: active.parent_turn_ref,
          scope: %{input.scope | work_id: active.work_id, facts: %{}},
          supplied_context_refs: []
      }

      case NovelApplication.JudgmentProtocol.request_judgment(dependency, snapshot, input) do
        {:ok, judgment} ->
          send(parent, {:accepted_judgment, judgment})

          {:complete, complete_decision(active, sequence),
           %{judgment_transcript: judgment.transcript}}

        {:error, reason, facts} ->
          send(parent, {:rejected_judgment, reason, facts})
          {:error, reason, facts}
      end
    end)

    assert_receive {:terminal, ^terminal}, 3_000
    assert :counters.get(calls, 1) == expected
    assert_usage(run, expected, 0)
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 0
    assert state.run.consumed_budget.execution_steps == 0

    transcript =
      if terminal == :run_completed do
        assert_receive {:accepted_judgment, judgment}
        assert judgment.narrative == "我建议先讨论人物动机，不生成候选。"
        assert judgment.provider_call_count == expected
        judgment.transcript
      else
        assert_receive {:rejected_judgment, _reason, facts}
        assert facts.provider_call_count == expected
        facts.judgment_transcript
      end

    assert length(Enum.filter(transcript.messages, &(&1.role == "assistant"))) == expected
    assert length(Enum.filter(transcript.messages, &(&1.role == "user"))) == 1

    if variation == :repeated do
      last_receipt = transcript.messages |> List.last() |> Map.fetch!(:blocks) |> List.last()
      assert last_receipt.retryable == false
      assert last_receipt.detail["stop_reason"] == "no_progress"
    end

    assert {:ok, ir} = NovelApplication.AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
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
end

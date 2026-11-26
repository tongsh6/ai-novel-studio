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

  test "selected read and finalization retain the actual four-slot shortfall", %{run: run} do
    assert_readonly_batch(run, 3, {:selected_steps, ["read", "finalize"]})
  end

  defp assert_readonly_batch(run, tool_limit, mode \\ :next_step) do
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
                 mode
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

  test "run-owned revision consults actual Gateway grant, not a stale exhausted projection", %{
    run: run,
    dependency: dependency
  } do
    assert_revision_capacity(run, dependency, 1)
  end

  test "run-owned revision with no actual Provider capacity stops at Gateway", %{
    run: run,
    dependency: dependency
  } do
    assert_revision_capacity(run, dependency, 0)
  end

  test "two distinct rejected responses permit a third valid Writer step under the same grant", %{
    run: run,
    dependency: dependency
  } do
    assert_revision_correction(run, dependency, 3, :different, :run_completed, 3)
  end

  test "identical rejected arguments with fresh response identities stop without consuming another slot",
       %{run: run, dependency: dependency} do
    assert_revision_correction(run, dependency, 5, :repeated, :run_failed, 2)
  end

  test "a third corrective request denied by the real grant stops for author without another dispatch",
       %{run: run, dependency: dependency} do
    assert_revision_correction(run, dependency, 2, :different, :awaiting_author, 2)
  end

  defp assert_revision_correction(run, dependency, limit, variation, terminal, expected_calls) do
    {run, input, judgment, context} = revision_fixture(run, limit)
    parent = self()
    calls = :counters.new(1, [])

    capture(fn ctx ->
      :counters.add(calls, 1, 1)
      attempt = :counters.get(calls, 1)
      send(parent, {:revision_attempt, attempt})

      args =
        case {attempt, variation} do
          {1, _} ->
            %{items: []}

          {2, :repeated} ->
            %{items: []}

          {2, :different} ->
            %{items: [%{item_id: "revised", title: "", body: "林渡经营旧书铺。", rationale: nil}]}

          _ ->
            %{items: [%{item_id: "revised", title: "修订", body: "林渡经营旧书铺。", rationale: nil}]}
        end

      native_calls =
        NovelApplication.TestAgenticLoopFixtures.native_tool_calls(
          "submit_tentative_artifact",
          args
        )

      native_calls = Enum.map(native_calls, &Map.put(&1, :id, "revision-attempt-#{attempt}"))

      AdapterExecution.materialize_result(
        {:ok, Result.new("", nil, tool_calls: native_calls)},
        ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    start_run(run, fn active, sequence, _snapshot ->
      decision = %{
        complete_decision(active, sequence)
        | decision_type: :execute_step,
          target_tool_ref: "world_building",
          write_intent: :tentative
      }

      step = revision_correction_step(parent, dependency, judgment, input, context)

      {:execute, step, decision}
    end)

    assert_receive {:terminal, ^terminal}, 3_000
    assert :counters.get(calls, 1) == expected_calls
    assert_usage(run, expected_calls, 0)
    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.execution_steps == 1
    assert length(ProviderRunLog.list_runs(run.run_id)) == expected_calls

    transcript = state.stage_state.judgment_transcript

    assistant_calls =
      for message <- transcript.messages,
          message.role == "assistant",
          block <- message.blocks,
          Map.get(block, :type) == "tool_call",
          do: block.call_id

    assert length(assistant_calls) == expected_calls
    assert length(Enum.uniq(assistant_calls)) == expected_calls
    assert length(Enum.filter(transcript.messages, &(&1.role == "user"))) == 1
    assert {:ok, ir} = NovelApplication.AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    if terminal == :run_completed do
      assert_receive {:revision_result, result}
      assert result.turn_result.truthfulness.production_write_performed == false
      assert length(result.artifact_refs) == 1
      assert length(state.run.pending_artifact_refs) == 1
    else
      refute_receive {:revision_result, _}, 30
    end
  end

  defp revision_correction_step(parent, dependency, judgment, input, context) do
    fn current, _seq, snapshot ->
      provider = ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :writer)

      case NovelApplication.PendingArtifactWorkflow.run(
             judgment,
             input,
             current,
             context,
             provider,
             snapshot
           ) do
        {:ok, result} ->
          send(parent, {:revision_result, result})
          {:ok, Map.put(result, :loop_status, :completed)}

        {:error, reason, facts} ->
          {:error, reason, facts}
      end
    end
  end

  defp assert_revision_capacity(run, dependency, limit) do
    {run, input, judgment, context} = revision_fixture(run, limit)
    parent = self()

    capture(fn ctx ->
      send(parent, :revision_writer_invoked)

      calls =
        NovelApplication.TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
          items: [%{item_id: "revised", title: "修订", body: "林渡经营旧书铺。", rationale: nil}]
        })

      AdapterExecution.materialize_result({:ok, Result.new("", nil, tool_calls: calls)}, ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    start_run(run, fn active, sequence, snapshot ->
      # Deliberately contradictory, read-only projection. The real server grant stays unchanged.
      stale = %{
        active
        | consumed_budget: %{active.consumed_budget | provider_calls: 99, tool_calls: 99}
      }

      provider = ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :writer)

      case NovelApplication.PendingArtifactWorkflow.run(
             judgment,
             input,
             stale,
             context,
             provider,
             snapshot
           ) do
        {:ok, result} ->
          send(parent, {:revision_result, result})
          {:complete, complete_decision(active, sequence)}

        {:error, reason, state} ->
          {:error, reason, state}
      end
    end)

    if limit == 1 do
      assert_receive :revision_writer_invoked, 2_000
      assert_receive {:revision_result, _result}, 2_000
      assert_receive {:terminal, :run_completed}, 2_000
      assert_usage(run, 1, 0)
    else
      assert_receive {:terminal, :awaiting_author}, 2_000
      refute_receive :revision_writer_invoked, 30
      assert_usage(run, 0, 0)
    end

    assert {:ok, state} = AgentRunService.state(run.run_id)
    assert state.run.consumed_budget.tool_calls == 1
  end

  defp revision_fixture(run, limit) do
    {:ok, work} = NovelApplication.WorkService.create(%{title: "runtime revision"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    {:ok, artifact} =
      NovelApplication.ArtifactAssembler.assemble_author_content(
        "source-turn",
        "沈砚经营旧书铺。",
        "original"
      )

    frame = %NovelDomain.DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-source",
      turn_id: "source-turn",
      workspace_id: work.id,
      primary: true,
      frame_type: :capability_gap,
      source_refs: %{author_input_ref: "source-turn"},
      dialogue_goal: %{summary: "保存原文"},
      tool_need: %{needs_tool: false, reason_code: :capability_gap},
      execution_readiness: :not_applicable,
      author_visible_draft: %{message: "原文待采纳"},
      evidence_summary: %{},
      uncertainty: []
    }

    result =
      NovelApplication.TurnResultBuilder.build(frame, %{})
      |> NovelApplication.TurnResultBuilder.attach_author_artifact(artifact)

    assert {:ok, _} =
             NovelPersistence.MemoryLog.record(%{
               workspace_id: work.id,
               session_id: session.id,
               turn_id: result.turn_id,
               role: "assistant",
               content: %{text: result.assistant_message.text, turn_result: result},
               source_ref: result.turn_id,
               scope_ref: work.id
             })

    input = %{turn_id: "revision-request", text: "把沈砚改成林渡，其余不变。"}

    run = %{
      run
      | workspace_id: work.id,
        work_id: work.id,
        session_id: session.id,
        parent_turn_ref: input.turn_id,
        goal: %{text: input.text, version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["world_building"]},
        budget: %{run.budget | max_provider_calls: limit, max_tool_calls: 3}
    }

    judgment = %{
      capability: "revise_pending_artifact",
      pending_artifact_ref: artifact.artifact_set_id,
      dialogue_goal: input.text,
      narrative: "修订已有候选，不自动保存。"
    }

    context = %NovelDomain.DialogueContext{work_id: work.id, interaction_state: %{}}

    {run, input, judgment, context}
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

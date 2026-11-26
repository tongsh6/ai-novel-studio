Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.AgentRunRevisionAccountingTest do
  use ExUnit.Case, async: false

  import NovelApplication.TestProviderFactFixtures,
    only: [start_run: 2, capture: 1, complete_decision: 2, assert_usage: 3]

  alias NovelAgent.Provider.{AdapterExecution, Result}
  alias NovelApplication.{AgentRunService, ProviderActivityProjector, TestTranscriptCompaction}
  alias NovelCommon.RequestIR
  alias NovelPersistence.ProviderRunLog

  setup do: TestTranscriptCompaction.setup()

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

  test "delivered trace separates logical steps, admitted attempts and charged physical calls", %{
    run: run,
    dependency: dependency
  } do
    assert_revision_trace_counts(run, dependency, :connection_refused, 2)
  end

  test "released pre-dispatch attempt is not reported as a model call", %{
    run: run,
    dependency: dependency
  } do
    assert_revision_trace_counts(run, dependency, :not_dispatched, 1)
  end

  defp assert_revision_trace_counts(run, dependency, failure, charged) do
    {run, input, judgment, context} = revision_fixture(run, 2)
    parent = self()
    counter = :counters.new(1, [])

    capture(fn ctx ->
      :counters.add(counter, 1, 1)
      revision_trace_response(ctx, :counters.get(counter, 1), failure)
    end)

    start_run(run, fn active, sequence, _snapshot ->
      decision = %{
        complete_decision(active, sequence)
        | decision_type: :execute_step,
          target_tool_ref: "world_building",
          write_intent: :tentative
      }

      {:execute, revision_correction_step(parent, dependency, judgment, input, context), decision}
    end)

    assert_receive {:terminal, :run_completed}, 3_000
    assert_receive {:revision_result, _result}
    assert :counters.get(counter, 1) == 2
    assert_usage(run, charged, 0)
    assert {:ok, state} = AgentRunService.state(run.run_id)
    summary = state.final_turn_result.trace_summary

    assert summary.execution_counts == %{
             provider_calls: charged,
             provider_attempts: 2,
             model_steps: 1,
             provider_reserved: 0,
             tool_calls: 1
           }

    assert summary.execution_count_scope == %{
             kind: "agent_step",
             step_ref: state.run.current_step_ref
           }
  end

  defp revision_trace_response(ctx, 1, :not_dispatched) do
    AdapterExecution.materialize_not_dispatched(
      {:error, %{type: :connection_refused, message: "before transport", retryable: true}},
      ctx
    )
  end

  defp revision_trace_response(ctx, 1, :connection_refused) do
    AdapterExecution.materialize_result(
      {:error,
       %{
         type: :connection_refused,
         message: "refused",
         retryable: true,
         details: %{transport_outcome: :connection_not_established}
       }},
      ctx,
      initial_events: AdapterExecution.initial_events(ctx)
    )
  end

  defp revision_trace_response(ctx, 2, _failure) do
    calls =
      NovelApplication.TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
        items: [%{item_id: "revised", title: "修订", body: "林渡经营旧书铺。", rationale: nil}]
      })

    AdapterExecution.materialize_result({:ok, Result.new("", nil, tool_calls: calls)}, ctx,
      initial_events: AdapterExecution.initial_events(ctx)
    )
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
end

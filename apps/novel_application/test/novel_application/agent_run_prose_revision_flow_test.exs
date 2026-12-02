defmodule NovelApplication.AgentRunProseRevisionFlowTest do
  use NovelPersistence.DataCase, async: false

  import NovelApplication.TestProseRevisionEvidenceFixtures

  alias NovelApplication.{
    AgentRunService,
    AuthorActionAdmission,
    TestAuthoringSessionFixtures,
    TraceReplayService
  }

  alias NovelPersistence.{AgentRunLog, MemoryLog, ProviderRunLog, Repo, TraceRepository}

  @quality_revision_retry_env "SLICE_VERIFY_QUALITY_REVISION_RETRY"

  setup do
    setup_revision_fixture()
  end

  test "real Gateway explicit quality action creates one independent candidate and closes native review",
       %{dir: dir, work: work, session: session} do
    {source_run, source, _author_text} = run_persisted_slice_verify_source(work, session)
    assert source.agent_run.profile_ref == "judgment_loop_v1"
    assert source.agent_run.run_id == source_run
    [source_pending] = source.adoption_state.pending
    original_body = prose_body(source_pending)

    {run_id, revision, state} =
      run_slice_verify_revision(source, work_id: work.id, session_id: session.id)

    [pending] = revision.adoption_state.pending

    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.parent_turn_ref == source.turn_id
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 2
    assert state.run.consumed_budget.tool_calls == 1
    assert pending.artifact_id != source_pending.artifact_id
    assert pending.adoption_status == "TENTATIVE"
    assert revision.trace_summary.revision_base == source_pending.artifact_id

    assert revision.trace_summary.quality_finding_refs ==
             revise_action(source).quality_finding_refs

    [record] = revision_patch_records(dir, run_id)
    assert real_execution_refs?(record)
    grant = quality_grant(record)
    assert grant["target_artifact_ref"] == source_pending.artifact_id
    assert grant["base_body"] == original_body
    assert grant["source"]["kind"] == "author_action"
    assert grant["quality_finding_refs"] == revise_action(source).quality_finding_refs
    [segment] = grant["target_segments"]
    [native] = record["response"]["body"]["tool_calls"]
    [patch] = native["arguments"]["items"]
    prefix = binary_part(original_body, 0, segment["byte_start"])

    suffix =
      binary_part(
        original_body,
        segment["byte_end"],
        byte_size(original_body) - segment["byte_end"]
      )

    assert patch["target_segment_ids"] == [segment["segment_id"]]
    assert prose_body(pending) == prefix <> patch["body"] <> suffix
    assert prose_body(pending) != original_body

    assert {:ok, actual_source} =
             AuthorActionAdmission.source_turn_result(work.id, session.id, source.turn_id)

    [stored_source] = get_in(actual_source, ["adoption_state", "pending"])
    assert prose_body(stored_source) == original_body
    assert stored_source["artifact_id"] == source_pending.artifact_id
    refute revision.truthfulness.artifact_adopted
    refute revision.truthfulness.production_write_performed

    transcript = TestAuthoringSessionFixtures.persisted_transcript(run_id)

    assert [%{name: "revise_pending_artifact"}, %{name: "report_quality_findings"}] =
             tool_call_blocks(transcript)

    assert [%{status: "passed"}, %{status: "passed"}] = validation_blocks(transcript)
    [assistant, evaluator] = Enum.filter(transcript.messages, &(&1.role == "assistant"))
    assert assistant.provider_call_ref == record["provider_call_ref"]
    assert assistant.provider_run_ref == record["provider_run_ref"]
    assert_real_revision_review(revision, run_id, evaluator, dir)
    refute Enum.any?(transcript.messages, &(&1.role == "user"))

    assert [trace] = TraceRepository.list_by_scope(work.id, session.id, revision.turn_id)
    assert trace.trace_id == revision.trace_summary.trace_ref
    assert trace.trace_id == revision.orchestrator_decision.decision_trace_ref
    assert trace.decision_type == "tool_dispatched"
    refute trace.replay_policy["recall_provider"]
    before_replay = length(llm_records(dir))

    assert {:ok, replay} =
             TraceReplayService.fetch_turn_report(work.id, session.id, revision.turn_id)

    refute replay.replay_report.provider_called
    assert length(llm_records(dir)) == before_replay
  end

  test "actual owner budget exhausted after native revision keeps candidate without inventing review",
       %{dir: dir, work: work, session: session} do
    {_source_run, source, _author_text} = run_persisted_slice_verify_source(work, session)

    assert {:ok, original_result} =
             AuthorActionAdmission.source_turn_result(work.id, session.id, source.turn_id)

    run_id =
      start_slice_verify_revision(source,
        work_id: work.id,
        session_id: session.id,
        provider_budget: 1
      )

    assert_receive {:agent_event, :artifact_created,
                    %{run_ref: ^run_id, payload: %{turn_result: revision}}},
                   5_000

    assert_receive {:agent_event, :awaiting_author, %{run_ref: ^run_id, reason_codes: reasons}},
                   5_000

    assert "provider_budget_exhausted" in reasons
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author

    assert {:ok, ^original_result} =
             AuthorActionAdmission.source_turn_result(work.id, session.id, source.turn_id)

    refute_received {:agent_event, :run_completed, %{run_ref: ^run_id}}
    refute_received {:agent_event, :artifact_created, %{run_ref: ^run_id}}

    assert state.run.budget.max_provider_calls == 1
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1
    assert revision.quality_review.review_status == "unavailable"
    assert revision.trace_summary.quality_review_failure_reason == "evaluator_not_admitted"
    assert [pending] = revision.adoption_state.pending
    assert pending.adoption_status == "TENTATIVE"
    refute Map.has_key?(revision.trace_summary, :evaluator_provider_call_ref)
    assert revision_evaluator_records(dir, run_id) == []
    assert [_record] = revision_patch_records(dir, run_id)
    assert [_provider_run] = ProviderRunLog.list_runs(run_id)

    assert [%{name: "revise_pending_artifact"}] =
             tool_call_blocks(TestAuthoringSessionFixtures.persisted_transcript(run_id))

    refute revision.truthfulness.production_write_performed
  end

  test "real child trace SQL rejection retains physical calls and canonical failed facts without delivery",
       %{dir: dir, work: work, session: session} do
    System.put_env(@quality_revision_retry_env, "1")
    {_source_run, source, _author_text} = run_persisted_slice_verify_source(work, session)
    source_traces = TraceRepository.list_by_workspace(work.id)
    before_messages = MemoryLog.transcript(session.id)
    trigger_name = "reject_revision_trace_#{System.unique_integer([:positive, :monotonic])}"

    try do
      run_id =
        start_slice_verify_revision(source,
          work_id: work.id,
          session_id: session.id,
          planner_hook: fn _run, sequence, _snapshot ->
            if sequence == 1 do
              Repo.query!("""
              CREATE TEMP TRIGGER #{trigger_name} BEFORE INSERT ON decision_traces
              BEGIN SELECT RAISE(ABORT, 'injected revision decision trace rejection'); END
              """)
            end
          end
        )

      assert_receive {:agent_event, :run_failed, %{run_ref: ^run_id} = failed}, 5_000
      assert "interaction_persistence_failed" in failed.reason_codes
      refute_received {:agent_event, :artifact_created, %{run_ref: ^run_id}}
      refute_received {:agent_event, :run_completed, %{run_ref: ^run_id}}
      assert {:ok, live} = AgentRunService.state(run_id)
      assert live.run.status == :failed
      assert live.run.consumed_budget.provider_calls == 3
      assert live.run.consumed_budget.tool_calls == 1

      run = AgentRunLog.get_run(run_id)
      assert run.status == "failed"
      assert run.consumed_budget["provider_calls"] == 3
      assert run.consumed_budget["tool_calls"] == 1
      restored = TestAuthoringSessionFixtures.persisted_transcript(run)
      assert restored.run.run_id == run_id

      assert [
               %{name: "revise_pending_artifact"},
               %{name: "revise_pending_artifact"},
               %{name: "report_quality_findings"}
             ] = tool_call_blocks(restored)

      assert [
               %{status: "failed", reason_code: "capability_not_available"},
               %{status: "passed"},
               %{status: "passed"}
             ] = validation_blocks(restored)

      assert length(restored.call_ids) == 3
      assert TraceRepository.list_by_workspace(work.id) == source_traces

      events = AgentRunLog.list_events(run_id) |> Enum.map(& &1.event_type)
      assert "run_failed" in events
      refute "turn_result_ready" in events
      refute "artifact_created" in events
      after_messages = MemoryLog.transcript(session.id)
      # The original quality card and all prior author/history entries are immutable.
      assert Enum.all?(before_messages, &(&1 in after_messages))
      assert [failed_entry] = after_messages -- before_messages
      assert failed_entry.turn_id != source.turn_id
      assert failed_entry.role == "assistant"
      failed_result = failed_entry.content["turn_result"]
      assert get_in(failed_result, ["agent_run", "run_id"]) == run_id
      assert get_in(failed_result, ["agent_run", "status"]) == "failed"
      assert get_in(failed_result, ["adoption_state", "pending"]) in [nil, []]
      refute get_in(failed_result, ["truthfulness", "artifact_adopted"])
      refute get_in(failed_result, ["truthfulness", "production_write_performed"])
      assert length(revision_patch_records(dir, run_id)) == 2
      assert length(revision_evaluator_records(dir, run_id)) == 1
      assert length(ProviderRunLog.list_runs(run_id)) == 3
    after
      Repo.query!("DROP TRIGGER IF EXISTS #{trigger_name}")
    end
  end
end

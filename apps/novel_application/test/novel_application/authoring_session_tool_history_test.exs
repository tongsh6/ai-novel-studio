defmodule NovelApplication.AgentRunFlows.AuthoringSessionToolHistoryTest do
  @moduledoc """
  首次工具请求承接已提交会话历史的回归。

  同时核对请求视图、真实父子运行的纠错与提交，以及真正重复调用编号的拒绝边界。
  真实 Gateway 用例复用现有 SliceVerify、事件转发与运行清理，不另建测试运行框架。
  """

  use NovelPersistence.DataCase, async: false
  import NovelApplication.TestProseRevisionEvidenceFixtures

  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AgentRunPersistence
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringCheckpoint
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.TestAuthoringSessionFixtures
  alias NovelApplication.TraceReplayService
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelDomain.AgentRun

  alias NovelPersistence.{
    AgentRunLog,
    AuthoringSessionLog,
    InteractionLifecycle,
    MemoryLog,
    TraceRepository
  }

  @quality_revision_retry_env "SLICE_VERIFY_QUALITY_REVISION_RETRY"

  # 作者中文、全角空格、制表符、行尾空格都必须逐字保留。
  @author_text "　第一章\t \n  连续  空格与结尾空格  \n"

  test "首次工具绑定承接父会话原文，父历史只进入请求视图" do
    run = agent_run()
    parent_run_id = "run-bind-parent"

    author =
      RequestIR.message(:user, :author, [RequestIR.text_block(@author_text)], %{
        source_refs: [%{ref: "turn-bind-parent"}]
      })

    history = %{
      rows: [
        %{
          run_id: parent_run_id,
          run_sequence: 1,
          sequence: 1,
          workspace_id: run.workspace_id,
          work_id: run.work_id,
          session_id: run.session_id,
          parent_turn_ref: "turn-bind-parent",
          run_status: "completed",
          role: "user",
          message: author
        }
      ],
      refs: %{base_refs: [], observation_refs: [], used_refs: []}
    }

    snapshot = %{run: run, stage_state: %{}, initial_session_history: history}
    bound = AuthoringSession.bind_tool_request(tool_request(), run, snapshot)

    ir = bound.input["request_ir"]
    assert %RequestIR{} = ir
    assert ir.run.run_id == run.run_id
    assert author_text(ir) == @author_text
    assert Enum.count(ir.messages, &(&1.role == "application_base")) == 1

    assert [%{canonical_ref: %{run_id: ^parent_run_id}}] =
             Enum.filter(ir.messages, &(&1.role == "user"))

    assert {:ok, transcript} = AuthoringTranscript.from_request_ir(ir)
    segment = AuthoringCheckpoint.checkpoint(transcript).transcript
    refute Enum.any?(segment.messages, &(&1.role == "user"))
    refute Enum.any?(segment.messages, &Map.has_key?(&1, :session_history_run_id))

    assert AuthoringSession.bind_tool_request(tool_request(), run, %{stage_state: %{}}).input[
             "request_ir"
           ] == nil
  end

  describe "real Gateway + SliceVerify quality finding revision" do
    setup do
      setup_revision_fixture()
    end

    test "已提交父段进入修订首请求及纠错请求，最终只提交 child 执行段",
         %{dir: dir, work: work, session: session} do
      System.put_env(@quality_revision_retry_env, "1")
      {parent_run_id, source, author_text} = run_persisted_slice_verify_source(work, session)
      parent_segment = TestAuthoringSessionFixtures.persisted_segment(parent_run_id)
      parent_transcript = TestAuthoringSessionFixtures.persisted_transcript(parent_run_id)
      [source_pending] = source.adoption_state.pending
      original_body = prose_body(source_pending)
      parent = self()

      run_id =
        start_slice_verify_revision(source,
          work_id: work.id,
          session_id: session.id,
          interaction_store: &InteractionLifecycle.call/2,
          forward: fn event ->
            if event.event_type == :artifact_created,
              do: send(parent, {:parented_revision_artifact, event})

            if event.event_type in [:run_completed, :run_failed],
              do: send(parent, {:parented_revision_terminal, event})
          end
        )

      assert_receive {:parented_revision_terminal, %{run_ref: ^run_id} = terminal}, 5_000
      [first_record, second_record] = revision_patch_records(dir, run_id)
      first_messages = first_record["request_body"]["messages"]
      second_messages = second_record["request_body"]["messages"]

      # 现请求日志只裁这两个私有回放字段，其余父消息仍全字段、原序比较。
      expected_history =
        parent_transcript.messages
        |> Enum.reject(&(&1.role == "application_base"))
        |> Enum.map(&Map.drop(&1, [:provider_state, :provider_session]))
        |> Jason.encode!()
        |> Jason.decode!()

      actual_history =
        first_messages
        |> Enum.slice(1, length(expected_history))
        |> Enum.map(&Map.drop(&1, ["canonical_ref", "session_history_run_id"]))

      assert actual_history == expected_history,
             inspect(
               %{actual_history: actual_history, expected_history: expected_history},
               limit: :infinity,
               printable_limit: :infinity
             )

      assert Enum.count(first_messages, &(&1["role"] == "application_base")) == 1

      assert Enum.any?(first_messages, fn message ->
               message["role"] == "user" and
                 Enum.any?(message["blocks"], &(&1["text"] == author_text))
             end)

      assert quality_grant(first_record)["target_artifact_ref"] == source_pending.artifact_id
      assert quality_grant(first_record)["base_body"] == original_body
      assert Enum.take(second_messages, length(first_messages)) == first_messages
      [failed_call, failed_result] = Enum.drop(second_messages, length(first_messages))
      assert [%{"type" => "tool_call", "arguments" => %{}}] = failed_call["blocks"]

      assert [%{"status" => "failed", "reason_code" => "capability_not_available"}] =
               failed_result["blocks"]

      assert terminal.event_type == :run_completed
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.consumed_budget.provider_calls == 3
      assert state.run.consumed_budget.tool_calls == 1
      child_transcript = TestAuthoringSessionFixtures.persisted_transcript(run_id)
      child_calls = tool_call_blocks(child_transcript)
      assert [first, second, evaluator] = child_calls

      assert Enum.all?(
               [first, second],
               &(Map.get(&1, :provider_call_id, &1.call_id) == "native-revision")
             )

      assert evaluator.name == "report_quality_findings"

      all_ids = Enum.map(tool_call_blocks(parent_transcript) ++ child_calls, & &1.call_id)
      assert length(all_ids) == length(Enum.uniq(all_ids))
      assert Enum.at(child_calls, 0).arguments == %{}
      assert is_list(Enum.at(child_calls, 1).arguments["items"])

      assert [%{status: "failed"}, %{status: "passed"}, %{status: "passed"}] =
               validation_blocks(child_transcript)

      refute Enum.any?(child_transcript.messages, &(&1.role == "user"))
      assert TestAuthoringSessionFixtures.persisted_segment(parent_run_id) == parent_segment

      assert_receive {:parented_revision_artifact,
                      %{run_ref: ^run_id, payload: %{turn_result: revision}}},
                     1_000

      assert revision.parent_turn_id == source.turn_id
      [revision_pending] = revision.adoption_state.pending
      outside = original_body |> String.split("\n") |> Enum.drop(3) |> Enum.join("\n")
      assert outside != ""
      assert String.ends_with?(prose_body(revision_pending), "\n" <> outside)
      assert prose_body(source_pending) == original_body
      refute revision.truthfulness.artifact_adopted
      refute revision.truthfulness.production_write_performed

      assert [trace] = TraceRepository.list_by_scope(work.id, session.id, revision.turn_id)
      assert trace.trace_id == revision.trace_summary.trace_ref

      assert Enum.any?(MemoryLog.transcript(session.id), fn entry ->
               entry.role == "assistant" and entry.turn_id == revision.turn_id
             end)

      before_replay = length(llm_records(dir))

      assert {:ok, replay} =
               TraceReplayService.fetch_turn_report(work.id, session.id, revision.turn_id)

      refute replay.replay_report.provider_called
      assert length(llm_records(dir)) == before_replay
    end

    test "新 child 段真正复用父 canonical call_id 时原提交事务仍拒绝",
         %{dir: dir, work: work, session: session} do
      {parent_run_id, source, _author_text} = run_persisted_slice_verify_source(work, session)
      parent_transcript = TestAuthoringSessionFixtures.persisted_transcript(parent_run_id)

      [parent_call] =
        Enum.filter(
          tool_call_blocks(parent_transcript),
          &(&1.name == "prose_writing")
        )

      child_run_id = "run-duplicate-child-#{System.unique_integer([:positive, :monotonic])}"

      assert {:ok, child} =
               AgentRun.new(%{
                 run_id: child_run_id,
                 run_mode: :bounded,
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 parent_turn_ref: source.turn_id,
                 origin_frame_ref: "frame-duplicate-child",
                 profile_ref: "judgment_loop_v1",
                 goal: %{text: "只修订所选质量问题", version: 1},
                 authority_scope: %{production_write: false, allowed_tools: ["prose_writing"]}
               })

      transcript =
        child
        |> AuthoringTranscript.new(
          base_text: RequestIR.application_base_text(),
          allow_authorless: true
        )
        |> AuthoringTranscript.append_assistant("", [parent_call])

      assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)

      ir =
        RequestIR.append_validation_result(
          ir,
          parent_call.call_id,
          "passed",
          "tentative_artifact_validated",
          %{adoption_required: true, canon_written: false},
          %{retryable: false, budget_after: nil}
        )

      assert {:ok, transcript} = AuthoringTranscript.from_request_ir(ir)
      state = %{stage_state: %{judgment_transcript: transcript}, events: [], event_sequence: 0}
      assert {:ok, snapshot} = AgentRunPersistence.snapshot(child, state, :delivery)
      before_history = AuthoringSessionLog.fetch_session(session.id)
      before_messages = MemoryLog.transcript(session.id)
      before_traces = TraceRepository.list_by_workspace(work.id)
      before_calls = length(llm_records(dir))

      assert {:error, :duplicate_call_id} = AgentRunPersistence.commit(snapshot)
      assert AgentRunLog.get_run(child_run_id) == nil
      assert AgentRunLog.list_steps(child_run_id) == []
      assert AgentRunLog.list_events(child_run_id) == []
      assert AuthoringSessionLog.fetch_session(session.id) == before_history
      assert MemoryLog.transcript(session.id) == before_messages
      assert TraceRepository.list_by_workspace(work.id) == before_traces
      assert length(llm_records(dir)) == before_calls
    end
  end

  defp authoring_task_map do
    %AuthoringTask{
      kind: :revision,
      author_goal: "只改第二段，其余逐字保留",
      author_words: @author_text,
      source: %{kind: :author_action, ref: "turn-session"},
      operation_effect: :revise_candidate,
      scope: %{refs: ["artifact:one"], coverage: :single, base_ref: "artifact:one"},
      preserve: ["其余逐字保留"],
      output_contract: %{
        kind: :json,
        artifact_type: "prose_fragment",
        required_keys: ["items"]
      },
      source_refs: ["turn-session"]
    }
    |> AuthoringTask.to_map()
  end

  defp tool_request do
    %ToolRequest{
      tool_request_id: "tq-session",
      turn_id: "turn-session",
      frame_ref: "frame-session",
      plan_ref: "plan-session",
      decision_ref: "decision-session",
      tool_name: "prose_writing",
      tool_version: "prose/v1",
      input: %{
        "revision" => "只改第二段，其余逐字保留",
        "authoring_task" => authoring_task_map(),
        "source_input_ref" => "turn-session",
        "context_text" => "原候选全文"
      },
      read_scope_grants: ["author_text", "chapter_structure"],
      write_scope_grants: [],
      idempotency_key: "turn-session:revise:candidate",
      trace_policy: %{level: "standard"},
      created_at: ~U[2026-11-01 00:00:00Z]
    }
  end

  defp author_text(ir) do
    ir.messages
    |> Enum.filter(&(&1.role == "user"))
    |> Enum.map_join("", fn message -> Projection.text_of(message.blocks) end)
  end

  defp agent_run do
    {:ok, run} =
      AgentRun.new(%{
        run_id: "run-bind",
        run_mode: :bounded,
        workspace_id: "workspace-bind",
        work_id: "work-bind",
        session_id: "session-bind",
        parent_turn_ref: "turn-bind",
        origin_frame_ref: "frame-bind",
        profile_ref: "profile-bind",
        goal: %{text: "按作者要求修订候选", version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["prose_writing"]}
      })

    run
  end
end

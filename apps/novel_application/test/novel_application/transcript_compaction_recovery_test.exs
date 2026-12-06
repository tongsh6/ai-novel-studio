Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.TranscriptCompactionRecoveryTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL
  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.AuthoringSession

  alias NovelApplication.{
    AgentRunService,
    AuthoringSessionHistory,
    CompactionRecord,
    ProviderActivityProjector,
    TestAgentRunCleanup,
    TestTranscriptCompaction,
    TranscriptCompactionSummary
  }

  alias NovelApplication.{AuthoringTranscript, TestAuthoringSessionFixtures}
  alias NovelCommon.Contracts.{ProviderOutput, ProviderRun}
  alias NovelCommon.RequestIR
  alias NovelDomain.{AgentNextStepDecision, AgentRun}
  alias NovelPersistence.{AgentRunLog, ProviderRunLog, Repo}

  @author "  先比较，不要执行；风险表还没完成。\r\n"
  @early_detail String.duplicate("早期建议仍是暂定方案。", 120)
  @discussion @early_detail <> "\n稍后我会逐项比较风险。"
  @response " \n" <>
              ~s({"version":"authoring-discussion-summary/v2","entries":[{"source_index":0,"summary":"早期 AI 提出暂定方案，比较风险尚未完成。","retained_fragment_indices":[1]}]}) <>
              "\r\n"

  setup tags do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    old = Application.get_env(:novel_application, :auto_maintenance)
    Application.put_env(:novel_application, :auto_maintenance, %{enabled: true})

    on_exit(fn ->
      if old == nil,
        do: Application.delete_env(:novel_application, :auto_maintenance),
        else: Application.put_env(:novel_application, :auto_maintenance, old)
    end)

    prior = transcript("history", @author) |> AuthoringTranscript.append_assistant(@discussion)
    :ok = TestAuthoringSessionFixtures.append_segment!(prior, status: "completed")
    state = state("owner")

    {execution, context} =
      received_response(state.run,
        response: tags[:response] || @response,
        historical: tags[:historical]
      )

    %{state: state, prior: prior, execution: execution, context: context}
  end

  @tag historical: true,
       response:
         ~s({"version":"authoring-discussion-summary/v1","entries":[{"source_index":0,"summary":"早期建议仍待确认","retained_obligations":["稍后我会逐项比较风险。"]}]})
  test "pre-upgrade v1 request recovers original bytes and stays valid after canonical transfer",
       facts do
    original = ProviderRunLog.get_run("prun-recovery")
    assert {:ok, plan} = TranscriptCompactionSummary.pending_plan(facts.state.run)
    assert plan.discussion.response_text == original.operation_checkpoint["response_text"]

    id = start_live(facts.state)
    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(id)

    restored = TestAuthoringSessionFixtures.persisted_transcript("owner")
    checkpoint = Enum.find(restored.messages, &(&1.role == "checkpoint"))

    assert hd(checkpoint.blocks).discussion.response_text ==
             original.operation_checkpoint["response_text"]

    assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)

    assert ProviderRunLog.get_run("prun-recovery").operation_checkpoint == nil
    assert length(ProviderRunLog.list_runs("owner")) == 1
    assert {:ok, nil} = TranscriptCompactionSummary.pending_plan(facts.state.run)
  end

  @tag historical: true, response: "{ malformed historical response"
  test "malformed v1 response uses frozen request version and preserves the claim", facts do
    original = ProviderRunLog.get_run("prun-recovery")
    assert {:ok, nil} = TranscriptCompactionSummary.pending_plan(facts.state.run)
    assert ProviderRunLog.get_run("prun-recovery") == original

    id = start_live(facts.state)
    assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)

    assert length(ProviderRunLog.list_runs("owner")) == 1
  end

  @tag response:
         ~s({"version":"authoring-discussion-summary/v2","entries":[{"source_index":0,"summary":"早期讨论","retained_fragment_indices":[2]}]})
  test "a verified invalid response preserves source ownership but does not block later recovery",
       facts do
    original = ProviderRunLog.get_run("prun-recovery")

    # The original owner is a persisted-only fixture; end it before starting
    # a real consumer. Never rewrite a live server's authoritative run state.
    assert {:ok, _} = AgentRunLog.upsert_run(%{id: "owner", status: "failed", phase: "stopped"})
    consumer = state("initial-consumer")
    id = start_live(consumer)
    before = live_state(id)

    for _ <- 1..2 do
      assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)
      assert live_state(id).stage_state == before.stage_state
      assert checkpoints(id) == []
      assert ProviderRunLog.list_runs(id) == []
      assert length(ProviderRunLog.list_runs("owner")) == 1
    end

    assert {:ok, nil} = TranscriptCompactionSummary.pending_plan(consumer.run)
    assert ProviderRunLog.get_run("prun-recovery") == original

    assert TestAuthoringSessionFixtures.persisted_transcript("history").messages ==
             facts.prior.messages

    later_history =
      transcript("history-later", @author) |> AuthoringTranscript.append_assistant(@discussion)

    :ok = TestAuthoringSessionFixtures.append_segment!(later_history, status: "completed")
    target = state("later-owner")
    received_response(target.run, history: "history-later", suffix: "-later")

    valid_checkpoint = ProviderRunLog.get_run("prun-recovery-later").operation_checkpoint
    tampered = Map.update!(valid_checkpoint, "response_text", &(&1 <> " "))

    SQL.query!(Repo, "UPDATE provider_runs SET operation_checkpoint = ? WHERE id = ?", [
      Jason.encode!(tampered),
      "prun-recovery-later"
    ])

    assert {:error, :discussion_summary_persistence_mismatch} =
             TranscriptCompactionSummary.pending_plan(target.run)

    SQL.query!(Repo, "UPDATE provider_runs SET operation_checkpoint = ? WHERE id = ?", [
      Jason.encode!(valid_checkpoint),
      "prun-recovery-later"
    ])

    assert {:ok, plan} = TranscriptCompactionSummary.pending_plan(target.run)
    assert plan.discussion.provider_run_ref == "prun-recovery-later"

    id = start_live(target)
    before_calls = ProviderRunLog.list_runs(id)
    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(id)
    assert Enum.map(ProviderRunLog.list_runs(id), & &1.id) == Enum.map(before_calls, & &1.id)
    assert live_state(id).run.consumed_budget.provider_calls == 1
    assert ProviderRunLog.get_run("prun-recovery") == original
    assert ProviderRunLog.get_run("prun-recovery-later").operation_checkpoint == nil
    assert length(ProviderRunLog.list_runs("owner")) == 1
    assert length(ProviderRunLog.list_runs("later-owner")) == 1

    assert TestAuthoringSessionFixtures.persisted_transcript("history").messages ==
             facts.prior.messages
  end

  @tag response:
         ~s({"version":"authoring-discussion-summary/v2","entries":[{"source_index":0,"summary":"早期讨论","retained_fragment_indices":[0,0]}]})
  test "invalid model content cannot hide an unverified persisted response", facts do
    original = ProviderRunLog.get_run("prun-recovery").operation_checkpoint
    changed = Map.update!(original, "response_text", &(&1 <> " "))

    SQL.query!(Repo, "UPDATE provider_runs SET operation_checkpoint = ? WHERE id = ?", [
      Jason.encode!(changed),
      "prun-recovery"
    ])

    assert {:error, :discussion_summary_persistence_mismatch} =
             TranscriptCompactionSummary.pending_plan(facts.state.run)

    assert pending_text() == changed["response_text"]
    assert checkpoints("owner") == []
  end

  @tag response:
         ~s({"version":"authoring-discussion-summary/v2","entries":[{"source_index":0,"summary":"早期讨论","retained_fragment_indices":[0,0]}]})
  test "duplicate v2 fragment selection preserves immutable response and permanent ownership",
       facts do
    original = ProviderRunLog.get_run("prun-recovery")
    assert {:ok, nil} = TranscriptCompactionSummary.pending_plan(facts.state.run)

    id = start_live(facts.state)
    assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)

    assert ProviderRunLog.get_run("prun-recovery") == original
    assert length(ProviderRunLog.list_runs("owner")) == 1
  end

  test "failed canonical commit retains the original response; retry submits without a provider",
       facts do
    id = start_live(facts.state)
    before = live_state(id)

    SQL.query!(Repo, """
    CREATE TEMP TRIGGER reject_recovery_checkpoint BEFORE INSERT ON authoring_session_messages
    WHEN NEW.role = 'checkpoint'
    BEGIN SELECT RAISE(ABORT, 'checkpoint unavailable'); END
    """)

    try do
      assert {:error, :checkpoint_persistence_failed} = AgentRunService.compact_transcript(id)
      assert live_state(id).stage_state == before.stage_state
      assert checkpoints(facts.state.run.run_id) == []
      assert pending_text() == @response
    after
      SQL.query!(Repo, "DROP TRIGGER reject_recovery_checkpoint")
    end

    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(id)
    assert live_state(id).run.consumed_budget.provider_calls == 1
    assert [event] = checkpoints(facts.state.run.run_id)
    assert event.payload["covered_counts"]["discussion_messages"] == 1
    refute inspect(event) =~ @response
    restored = TestAuthoringSessionFixtures.persisted_transcript(facts.state.run.run_id)
    checkpoint = Enum.find(restored.messages, &(&1.role == "checkpoint"))
    assert hd(checkpoint.blocks).discussion.response_text == @response
    assert ProviderRunLog.get_run("prun-recovery").operation_checkpoint == nil

    assert TestAuthoringSessionFixtures.persisted_transcript("history").messages ==
             facts.prior.messages

    assert :ok = ProviderRunLog.record_execution(facts.execution, facts.context)
    assert ProviderRunLog.get_run("prun-recovery").operation_checkpoint == nil

    assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)

    assert length(checkpoints(facts.state.run.run_id)) == 1
    assert length(ProviderRunLog.list_runs(facts.state.run.run_id)) == 1
  end

  test "a later run recovers an ended owner's exact response without pressure or model budget",
       facts do
    assert {:ok, _} = AgentRunLog.upsert_run(%{id: "owner", status: "failed", phase: "stopped"})
    target = state("later")
    target = put_in(target.run.budget.max_provider_calls, 1)
    # A distinct, genuinely settled prior operation exhausts the consumer's
    # budget. It must not be mistaken for a new grant or for the recovered call.
    budget_history =
      transcript("budget-history", @author) |> AuthoringTranscript.append_assistant(@discussion)

    :ok = TestAuthoringSessionFixtures.append_segment!(budget_history, status: "completed")

    received_response(target.run,
      history: "budget-history",
      suffix: "-budget",
      response: "{invalid response"
    )

    id = start_live(target)
    assert live_state(id).provider_usage.available == 0
    before_calls = ProviderRunLog.list_runs(id)
    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(id)
    assert [_] = checkpoints("later")
    assert live_state(id).provider_usage.available == 0
    assert ProviderRunLog.list_runs(id) == before_calls
    restored = TestAuthoringSessionFixtures.persisted_transcript("later")
    checkpoint = Enum.find(restored.messages, &(&1.role == "checkpoint"))
    assert hd(checkpoint.blocks).discussion.provider_run_ref == "prun-recovery"
    assert hd(checkpoint.blocks).discussion.response_text == @response

    assert TestAuthoringSessionFixtures.persisted_transcript("history").messages ==
             facts.prior.messages
  end

  test "another active run, cancellation and changed direction never acquire a pending response",
       _facts do
    other = state("other")
    id = start_live(other)
    assert {:ok, nil} = TranscriptCompactionSummary.pending_plan(other.run)
    assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)

    for attrs <- [
          %{status: "cancelled", phase: "stopped"},
          %{status: "paused", phase: "stopped"},
          %{status: "failed", phase: "stopped", goal_version: 2}
        ] do
      assert {:ok, _} = AgentRunLog.upsert_run(Map.put(attrs, :id, "owner"))
      assert {:ok, nil} = TranscriptCompactionSummary.pending_plan(other.run)
      assert {:ok, %{compacted: false}} = AgentRunService.compact_transcript(id)
      assert pending_text() == @response
      assert checkpoints("other") == []
    end

    assert ProviderRunLog.list_runs("other") == []

    assert ProviderRunLog.get_run("prun-recovery").operation_checkpoint["response_text"] ==
             @response
  end

  test "private transfer failure rolls back the checkpoint and author event together", facts do
    id = start_live(facts.state)
    before = live_state(id)

    SQL.query!(Repo, """
    CREATE TEMP TRIGGER reject_private_transfer BEFORE UPDATE OF operation_checkpoint ON provider_runs
    WHEN json_type(OLD.operation_checkpoint) = 'object'
      AND (NEW.operation_checkpoint IS NULL OR json_type(NEW.operation_checkpoint) = 'null')
    BEGIN SELECT RAISE(ABORT, 'private transfer unavailable'); END
    """)

    try do
      assert {:error, :checkpoint_persistence_failed} = AgentRunService.compact_transcript(id)
      assert live_state(id).stage_state == before.stage_state
      assert checkpoints("owner") == []

      refute Enum.any?(
               TestAuthoringSessionFixtures.persisted_transcript("owner").messages,
               &(&1.role == "checkpoint")
             )

      assert pending_text() == @response
    after
      SQL.query!(Repo, "DROP TRIGGER reject_private_transfer")
    end
  end

  test "corrupt response, source coordinates and unknown selection fields fail closed", facts do
    id = start_live(facts.state)
    before = live_state(id)
    original = ProviderRunLog.get_run("prun-recovery").operation_checkpoint

    changes = [
      Map.put(original, "response_text", @response <> " "),
      put_in(original, ["plan", "covers", "message_refs", Access.at(0), "run_sequence"], 999),
      put_in(original, ["plan", "covers", "unknown_selection"], true)
    ]

    for changed <- changes do
      SQL.query!(Repo, "UPDATE provider_runs SET operation_checkpoint = ? WHERE id = ?", [
        Jason.encode!(changed),
        "prun-recovery"
      ])

      assert {:error, _} = AgentRunService.compact_transcript(id)
      assert live_state(id).stage_state == before.stage_state
      assert checkpoints("owner") == []
    end

    assert length(ProviderRunLog.list_runs("owner")) == 1
  end

  test "a cancelled consumer cannot apply a different run's pending response", _facts do
    assert {:ok, _} = AgentRunLog.upsert_run(%{id: "owner", status: "failed", phase: "stopped"})
    id = start_live(state("cancelled-consumer"))
    assert :ok = AgentRunService.cancel(id)
    assert live_state(id).run.status == :cancelled
    assert {:error, :maintenance_interrupted} = AgentRunService.compact_transcript(id)

    assert checkpoints("cancelled-consumer") == []
    assert pending_text() == @response
  end

  test "a stale snapshot cannot overwrite a newer original direction before validating recovery",
       facts do
    assert {:ok, plan} =
             TranscriptCompactionSummary.pending_plan(facts.state.run)

    {proposed, compacted, candidate} = prepared_candidate(facts.state, plan)

    assert {:ok, _} =
             AgentRunLog.upsert_run(%{id: "owner", goal_version: 2, goal_text: "作者已改变方向"})

    assert {:error, :provider_operation_checkpoint_mismatch} =
             CompactionRecord.commit(proposed, plan, compacted, candidate)

    assert AgentRunLog.get_run("owner").goal_version == 2
    assert checkpoints("owner") == []
    assert pending_text() == @response
  end

  test "a stale receiving snapshot cannot overwrite a persisted stop or new goal", _facts do
    assert {:ok, _} = AgentRunLog.upsert_run(%{id: "owner", status: "failed", phase: "stopped"})

    for {id, attrs} <- [
          {"cancelled-target", %{status: "cancelled", phase: "stopped"}},
          {"paused-target", %{status: "paused", phase: "stopped"}},
          {"changed-target", %{goal_version: 2, goal_text: "新的作者方向"}}
        ] do
      target = state(id)
      assert {:ok, plan} = TranscriptCompactionSummary.pending_plan(target.run)
      {proposed, compacted, candidate} = prepared_candidate(target, plan)
      assert {:ok, persisted} = AgentRunLog.upsert_run(Map.put(attrs, :id, id))

      assert {:error, :provider_operation_checkpoint_mismatch} =
               CompactionRecord.commit(proposed, plan, compacted, candidate)

      assert AgentRunLog.get_run(id) == persisted
      assert checkpoints(id) == []
      assert pending_text() == @response
    end
  end

  test "two prepared consumers cannot both publish the same response", _facts do
    assert {:ok, _} = AgentRunLog.upsert_run(%{id: "owner", status: "failed", phase: "stopped"})
    first = state("first-consumer")
    second = state("second-consumer")
    assert {:ok, plan} = TranscriptCompactionSummary.pending_plan(first.run)

    assert {:ok, same_plan} =
             TranscriptCompactionSummary.pending_plan(second.run)

    assert plan == same_plan

    {proposed, compacted, candidate} = prepared_candidate(second, same_plan)
    id = start_live(first)
    assert {:ok, %{compacted: true}} = AgentRunService.compact_transcript(id)

    assert {:error, :checkpoint_protected_or_repeated_message} =
             CompactionRecord.commit(proposed, same_plan, compacted, candidate)

    assert checkpoints("second-consumer") == []
    assert length(checkpoints("first-consumer")) == 1
    assert ProviderRunLog.get_run("prun-recovery").operation_checkpoint == nil
  end

  test "the real bounded runtime recovers before a low-pressure business request, without a new summary",
       _facts do
    assert {:ok, _} = AgentRunLog.upsert_run(%{id: "owner", status: "failed", phase: "stopped"})
    target = state("runtime-consumer")
    parent = self()

    dependency =
      TestTranscriptCompaction.measured_dependency(
        fn body -> max(1, div(byte_size(Jason.encode!(body)), 4)) end,
        fn _, body, options, emit ->
          send(
            parent,
            {:business_dispatched, body, checkpoints(target.run.run_id),
             ProviderRunLog.get_run("prun-recovery").operation_checkpoint}
          )

          Keyword.fetch!(options, :on_request_attempt).()

          emit.(
            "data: " <>
              Jason.encode!(%{
                model: body.model,
                choices: [%{delta: %{content: "继续讨论。"}, finish_reason: "stop"}],
                usage: %{prompt_tokens: 1_000, completion_tokens: 10}
              }) <> "\n\n"
          )

          emit.("data: [DONE]\n\n")
          {:ok, 200, ""}
        end
      )

    id = start_live(target, dependency: dependency, business: true)
    assert_receive {:business_dispatched, body, [_], nil}, 2_000
    refute Jason.encode!(body.messages) =~ @early_detail
    assert Jason.encode!(body.messages) =~ "稍后我会逐项比较风险。"
    assert [record] = ProviderRunLog.list_runs(id)
    assert record.owner_refs["operation"] != "transcript_compaction"
    assert live_state(id).run.consumed_budget.provider_calls == 1
    assert ProviderRunLog.get_run("prun-recovery").operation_checkpoint == nil
    assert length(checkpoints(id)) == 1
  end

  # Persistence-level race probe: freeze the complete candidate before the
  # competing write. The ordinary runtime tests separately prove measurement.
  defp prepared_candidate(state, plan) do
    assert {:ok, history} = AuthoringSessionHistory.fetch(state.run)

    assert {:ok, compacted} =
             AuthoringSession.compact(state.stage_state.judgment_transcript, plan)

    assert {:ok, candidate} =
             compacted
             |> AuthoringSessionHistory.compose(history)
             |> AuthoringTranscript.to_request_ir()

    {put_in(state.stage_state.judgment_transcript, compacted), compacted, candidate}
  end

  # Real runtime command ownership; the historical rows are isolated fixtures,
  # never an alternate maintenance execution path.
  defp start_live(state, opts \\ []) do
    parent = self()
    transcript = state.stage_state.judgment_transcript

    dependency =
      Keyword.get_lazy(opts, :dependency, fn ->
        TestTranscriptCompaction.deterministic_maintenance_dependency()
      end)

    planner = fn run, sequence, snapshot ->
      current =
        if opts[:business] do
          view =
            AuthoringSessionHistory.compose(
              transcript,
              Map.get(snapshot, :initial_session_history)
            )

          {:ok, source} = AuthoringTranscript.to_request_ir(view)

          execution =
            ProviderActivityProjector.with_stage_sink(dependency, snapshot, purpose: :planner)

          {:ok, facts} = Execution.execute(execution, source)
          canonical = RequestIR.append_committed_messages(source, facts.committed_messages)
          {:ok, updated} = AuthoringTranscript.from_request_ir(canonical)
          updated
        else
          transcript
        end

      {:ok, decision} =
        AgentNextStepDecision.new(%{
          decision_id: "wait-" <> run.run_id,
          run_ref: run.run_id,
          sequence: sequence,
          decision_type: :await_author,
          summary: "等待作者继续。",
          reason_codes: ["wait"]
        })

      send(parent, {:recovery_planned, run.run_id})
      {:await_author, decision, %{judgment_transcript: current}}
    end

    run = %{state.run | status: :running, phase: :executing}

    assert {:ok, id} =
             AgentRunService.start_bounded(Map.from_struct(run),
               next_step_planner: planner,
               provider_execution: dependency
             )

    TestAgentRunCleanup.register_run(id)
    assert_receive {:recovery_planned, ^id}, 2_000
    await_author(id, 200)
    id
  end

  defp live_state(id) do
    assert {:ok, state} = AgentRunService.state(id)
    state
  end

  defp await_author(_id, 0), do: flunk("recovery runtime did not settle")

  defp await_author(id, remaining) do
    state = live_state(id)

    if state.run.status != :awaiting_author or state.current_task? do
      Process.sleep(10)
      await_author(id, remaining - 1)
    end
  end

  defp received_response(run, opts) do
    history = Keyword.get(opts, :history, "history")
    suffix = Keyword.get(opts, :suffix, "")
    response = Keyword.get(opts, :response, @response)

    protocol =
      if opts[:historical],
        do: "authoring-discussion-summary/v1",
        else: "authoring-discussion-summary/v2"

    source = %{
      "source_index" => 0,
      "source" => %{"run_id" => history, "run_sequence" => 3},
      "text" => @discussion,
      "author_text" => @author
    }

    digest =
      {protocol, "ws-recovery", "work-recovery", "session-recovery", [source]}
      |> :erlang.term_to_binary([:deterministic])
      |> sha()

    plan = %{
      "covers" => %{
        "call_ids" => [],
        "message_refs" => [
          %{
            "run_id" => history,
            "run_sequence" => 3,
            "role" => "assistant",
            "source_refs" => [],
            "versions" => %{}
          }
        ],
        "turn_range" => "turn-" <> history
      },
      "source_refs" => [%{"ref" => "session_message:#{history}:3", "version" => 1}],
      "versions" => %{},
      "omissions" => ["原文保留，摘要不代表作者授权。"],
      "summary" => "较早讨论整理",
      "history_target" => %{"session_id" => run.session_id, "turn_id" => "turn-" <> history}
    }

    context = %{
      agent_run_id: run.run_id,
      workspace_id: run.workspace_id,
      work_id: run.work_id,
      session_id: run.session_id,
      parent_turn_ref: run.parent_turn_ref,
      purpose: :other,
      step_id: nil
    }

    provider = %ProviderRun{
      provider_run_id: "prun-recovery" <> suffix,
      provider_call_ref: "pcall-recovery" <> suffix,
      purpose: :other,
      execution_mode: :event_stream,
      status: :initialized,
      provider_id: "fixture",
      model: "fixture",
      owner_refs:
        Map.merge(context, %{
          operation: "transcript_compaction",
          coverage_key: digest,
          discussion_source_keys: [
            "authoring-session-source/v1:" <>
              Jason.encode!([run.workspace_id, run.work_id, run.session_id, history, 3])
          ]
        })
    }

    checkpoint = %{
      "version" => "provider-operation-checkpoint/v2",
      "discussion_protocol_version" => "authoring-discussion-summary/v2",
      "goal_version" => 1,
      "plan" => plan
    }

    assert :ok =
             ProviderRunLog.admit_operation(
               provider,
               Map.put(context, :operation_checkpoint, checkpoint),
               run.budget.max_provider_calls,
               fn -> :ok end
             )

    output = %ProviderOutput{
      provider_run_ref: provider.provider_run_id,
      provider_call_ref: provider.provider_call_ref,
      status: :ok,
      content: %{text: response}
    }

    execution =
      {:ok, %{provider_run: %{provider | status: :completed}, output: output, events: []}}

    assert :ok = ProviderRunLog.record_execution(execution, context)
    # Reconstruct a pre-upgrade persisted capsule without allowing v1 through new admission.
    if opts[:historical] do
      old =
        checkpoint
        |> Map.delete("discussion_protocol_version")
        |> Map.put("version", "provider-operation-checkpoint/v1")
        |> Map.put("response_text", response)

      SQL.query!(Repo, "UPDATE provider_runs SET operation_checkpoint = ? WHERE id = ?", [
        Jason.encode!(old),
        provider.provider_run_id
      ])
    end

    {execution, context}
  end

  defp state(id) do
    transcript = transcript(id, "保持之前的待办，继续讨论。")
    :ok = TestAuthoringSessionFixtures.append_segment!(transcript, status: "awaiting_author")

    {:ok, run} =
      AgentRun.new(
        Map.merge(transcript.run, %{
          run_mode: :bounded,
          origin_frame_ref: "frame-" <> id,
          profile_ref: "conversation_turn_v1",
          status: :awaiting_author,
          goal: %{text: "继续讨论", version: 1},
          authority_scope: %{production_write: false, allowed_tools: ["read_character"]}
        })
      )

    %{
      run: run,
      stage_state: %{judgment_transcript: transcript},
      events: [],
      event_sequence: 0,
      current_task_ref: nil,
      current_task_pid: nil,
      current_task_kind: nil,
      provider_execution: nil,
      provider_cancellation_token: nil
    }
  end

  defp transcript(id, author) do
    AuthoringTranscript.new(
      %{
        run_id: id,
        workspace_id: "ws-recovery",
        work_id: "work-recovery",
        session_id: "session-recovery",
        parent_turn_ref: "turn-" <> id
      },
      base_text: "作者保留最终裁决。",
      author_text: author,
      author_turn_ref: "turn-" <> id
    )
  end

  defp checkpoints(id),
    do: Enum.filter(AgentRunLog.list_author_events(id), &(&1.event_type == "checkpoint_created"))

  defp pending_text,
    do: ProviderRunLog.get_run("prun-recovery").operation_checkpoint["response_text"]

  defp sha(text), do: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower)
end

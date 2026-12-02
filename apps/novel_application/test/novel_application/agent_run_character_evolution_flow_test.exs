defmodule NovelApplication.AgentRunCharacterEvolutionFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.Schemas.Character

  test "主 Agent 原生交付一个角色演化事件，不接管角色主档案" do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "统一角色演化"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    character =
      %Character{}
      |> Character.changeset(%{
        work_id: work.id,
        name: "林烬",
        summary: "守卫矿区的主角。",
        narrative_role: "PROTAGONIST",
        status: AdoptionStatus.accepted()
      })
      |> NovelPersistence.Repo.insert!()

    text = "记录已有角色林烬在矿区冲突后右臂重伤的当前状态，只生成一个待采纳演化事件。"

    item = %{
      item_id: "native-evolution",
      title: "林烬：右臂重伤",
      body: "  林烬在矿区冲突后右臂重伤。\r\n",
      memory_subtype: "CURRENT_STATE",
      rationale: "该状态限制后续行动，并推动他转向策略布局。"
    }

    call = %{id: "direct-evolution", name: "character_evolution", arguments: %{items: [item]}}

    execution = %Execution{
      result_fn: fn request ->
        send(parent, {:evolution_request, request})
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-main-evolution")}
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-native-evolution",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    attrs =
      spec.run_attrs
      |> put_in([:budget, :max_provider_calls], 1)
      |> NovelApplication.TestAgentEventRelay.observe(fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:evolution_request, request}, 2_000
    assert "character_evolution" in Enum.map(request.tools, & &1.name)
    assert request.run.run_id == run_id
    assert NovelTest.TestProviderPrompt.author_text(request) == text

    gate = receive_agent_event(:gate_decided, 5_000)
    assert gate.payload.decision_type == :allow_tool
    started = receive_agent_event(:tool_started)
    assert started.payload.tool_name == "character_evolution"
    completed = receive_agent_event(:tool_completed)
    assert completed.payload.tool_name == "character_evolution"
    artifact_event = receive_agent_event(:artifact_created)
    receive_agent_event(:run_completed, 5_000)

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1
    refute_receive {:evolution_request, _}, 20

    result = state.final_turn_result
    assert result.agent_run.run_id == run_id
    assert result.tool_result.tool_name == "character_evolution"
    assert result.tool_result.status == :succeeded
    assert result.tool_result.output.artifact_type == :character_evolution_seed
    assert completed.payload.tool_result_ref == result.tool_result.tool_result_id

    assert artifact_event.payload.turn_result.tool_result.tool_result_id ==
             result.tool_result.tool_result_id

    assert Enum.any?(state.observations, &(&1.observation_type == :artifact_created))
    refute Map.has_key?(result, :quality_review)
    assert result.truthfulness.production_write_performed == false
    assert result.truthfulness.artifact_adopted == false

    assert [%{artifact_type: :character_evolution_seed, adoption_status: "TENTATIVE"} = artifact] =
             result.adoption_state.pending

    assert completed.payload.artifact_refs == [artifact.artifact_id]
    assert result.trace_summary.writer_provider_call_ref == "pc-main-evolution"

    assert trace =
             NovelPersistence.TraceRepository.get_by_trace_id(result.trace_summary.trace_ref)

    assert trace.workspace_id == work.id
    assert trace.session_id == session.id
    assert trace.turn_id == result.turn_id
    assert trace.tool_trace_refs != []

    assert [item] ==
             Enum.map(
               result.tool_result.output.items,
               &Map.take(&1, [:item_id, :title, :body, :memory_subtype, :rationale])
             )

    assert NovelPersistence.Repo.get!(Character, character.id) ==
             character

    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)

    assert [
             %{
               artifact_type: "character_evolution_seed",
               adoption_status: "TENTATIVE",
               artifact_id: restored_id
             }
           ] =
             restored.pending_adoptions

    assert restored_id == artifact.artifact_id

    assert {:ok, transcript} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               state.stage_state.judgment_transcript
             )

    assert transcript.system == request.system
    assert Enum.take(transcript.messages, length(request.messages)) == request.messages

    receipts =
      for message <- transcript.messages,
          block <- message.blocks,
          block.type == "validation_result",
          do: block

    assert [
             %{
               call_id: "direct-evolution",
               status: "passed",
               reason_code: "tentative_artifact_validated"
             }
           ] =
             receipts

    assert {:ok, []} = NovelCommon.RequestIR.pending_call_ids(transcript)
  end

  defp receive_agent_event(type, timeout \\ 1_000) do
    receive do
      {:agent_event, ^type, event} ->
        event

      {:agent_event, :run_failed, event} ->
        flunk("run failed: #{inspect(event.payload)}")

      {:agent_event, :awaiting_author, event} ->
        flunk("unexpected author wait: #{inspect(event.payload)}")

      {:agent_event, _other_type, _event} ->
        receive_agent_event(type, timeout)
    after
      timeout -> flunk("expected #{inspect(type)} agent event")
    end
  end
end

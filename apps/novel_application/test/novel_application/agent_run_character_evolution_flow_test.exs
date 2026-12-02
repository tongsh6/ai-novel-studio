defmodule NovelApplication.AgentRunCharacterEvolutionFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.CharacterEvolutionWithContext
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.DialogueContext
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.Schemas.Character

  @work "work-agent-character-evolution-flow"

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
      memory_subtype: "CURRENT_STATE"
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

    receive do
      {:agent_event, terminal, event}
      when terminal in [:run_completed, :run_failed, :run_cancelled, :awaiting_author] ->
        assert terminal == :run_completed, inspect(event.reason_codes)
    after
      5_000 -> flunk("character evolution did not reach a terminal state")
    end

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1
    refute_receive {:evolution_request, _}, 20

    result = state.final_turn_result
    assert result.tool_result.tool_name == "character_evolution"
    assert result.truthfulness.production_write_performed == false
    assert result.truthfulness.artifact_adopted == false

    assert [%{artifact_type: :character_evolution_seed, adoption_status: "TENTATIVE"}] =
             result.adoption_state.pending

    assert [item] ==
             Enum.map(
               result.tool_result.output.items,
               &Map.take(&1, [:item_id, :title, :body, :memory_subtype])
             )

    assert NovelPersistence.Repo.get!(Character, character.id) ==
             character

    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)

    assert [%{artifact_type: "character_evolution_seed", adoption_status: "TENTATIVE"}] =
             restored.pending_adoptions

    assert {:ok, transcript} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               state.stage_state.judgment_transcript
             )

    assert transcript.system == request.system
    assert Enum.take(transcript.messages, length(request.messages)) == request.messages
    assert {:ok, []} = NovelCommon.RequestIR.pending_call_ids(transcript)
  end

  test "bounded character evolution run uses a model-drafted plan before context and character evolution execution" do
    parent = self()

    result_fn = fn prompt ->
      if plan_draft_prompt?(prompt) do
        {:ok,
         Map.put(
           character_evolution_plan_draft(),
           :provider_call_id,
           "pc-agent-character-evolution-planner"
         )}
      else
        send(parent, {:provider_prompt, prompt})

        {:ok,
         TestAgenticLoopFixtures.native_artifact_result(
           [
             %{
               "item_id" => "evo-lin-current-state",
               "title" => "林烬：右臂重伤",
               "body" => "林烬在矿区冲突后右臂重伤，短期内无法继续正面突袭。",
               "memory_subtype" => "CURRENT_STATE",
               "rationale" => "该状态限制后续行动方式，并推动他转向策略布局。"
             }
           ],
           provider_call_id: "pc-agent-character-evolution-writer"
         )}
      end
    end

    input = %{
      text: "更新林烬的当前状态：他在这一章右臂重伤了。",
      workspace_id: @work,
      work_id: @work,
      session_id: "11111111-1111-4111-8111-111111111122",
      turn_id: "turn-agent-character-evolution-flow",
      # RP10: observe trace in the same result registration, not an early write.
      interaction_store: TestAgenticLoopFixtures.observe_result_trace(parent)
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :character_evolution_with_context,
        input,
        context(),
        %Execution{result_fn: result_fn}
      )

    assert planned.run_attrs.profile_ref == CharacterEvolutionWithContext.profile_ref()

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               interaction_store: planned.interaction_store,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_started, _}
    # CP2b：机械步序不发 plan_drafted（付费伪计划已消灭），
    # 无计划 run 的轨道 = judgment 事件链。

    assert_receive {:agent_event, :goal_understood, context_event}, 500
    assert context_event.summary =~ "角色演化上下文"
    assert_receive {:agent_event, :exploration_observed, context_observation}, 500
    assert context_observation.summary =~ "已组装角色演化上下文"
    assert_receive {:agent_event, :evaluation_made, context_decision}, 500
    assert "agent_step_evaluated" in context_decision.reason_codes

    assert_receive {:agent_event, :evaluation_made, plan_event}, 500
    assert "agent_step_evaluated" in plan_event.reason_codes
    assert plan_event.payload.target_tool_ref == "character_evolution"
    assert_receive {:agent_event, :gate_decided, gate_event}, 500
    assert gate_event.summary =~ "系统已完成下一步执行裁决"
    assert_receive {:agent_event, :tool_started, tool_started}, 500
    assert tool_started.summary =~ "角色演化能力"
    assert_receive {:provider_prompt, provider_prompt}, 500
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "当前 AgentStep"
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "角色演化"
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "林烬"
    assert_receive {:agent_event, :tool_completed, tool_completed}, 500
    assert tool_completed.summary =~ "角色演化记忆草稿已生成"
    assert_receive {:agent_event, :exploration_observed, tool_observation}, 500
    assert tool_observation.summary =~ "待采纳角色演化记忆草稿"

    assert_receive {:agent_event, :exploration_observed, artifact_observation}, 500
    assert artifact_observation.summary =~ "角色演化记忆草稿"
    assert_receive {:agent_event, :artifact_created, artifact_event}, 500
    assert_receive {:agent_event, :evaluation_made, evolution_decision}, 500
    assert evolution_decision.payload.loop_decision_type == :goal_satisfied
    assert_receive {:agent_event, :run_completed, _}, 500

    # B59 CP1：character_evolution 工具步 trace 落库。
    assert_receive {:step_trace, @work, trace_attrs}, 500
    assert trace_attrs.turn_id =~ ":agent:"
    assert trace_attrs.session_id == "11111111-1111-4111-8111-111111111122"
    assert is_list(trace_attrs.tool_trace_refs) and trace_attrs.tool_trace_refs != []

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    TestAgenticLoopFixtures.assert_authoring_transcript(state, run_id)
    assert length(state.run.completed_step_refs) == 2
    assert state.run.consumed_budget.steps == 2
    assert state.run.consumed_budget.tool_calls == 1
    # CP2b：机械计划 0 调用，仅 writer 1 调用。
    assert state.run.consumed_budget.provider_calls == 1
    assert Enum.any?(state.observations, &(&1.observation_type == :artifact_created))

    turn_result = artifact_event.payload.turn_result
    assert turn_result.agent_run.run_id == run_id
    assert turn_result.agent_run.profile_ref == "character_evolution_with_context_v1"
    assert turn_result.tool_result.tool_name == "character_evolution"
    assert turn_result.tool_result.output.artifact_type == :character_evolution_seed
    assert turn_result.truthfulness.artifact_adopted == false
    assert turn_result.truthfulness.production_write_performed == false
    refute Map.has_key?(turn_result, :quality_review)

    assert [%{adoption_status: "TENTATIVE", artifact_type: :character_evolution_seed} = pending] =
             turn_result.adoption_state.pending

    [item] = pending.payload.items
    assert item.memory_subtype == "CURRENT_STATE"

    assert turn_result.trace_summary.writer_provider_call_ref ==
             "pc-agent-character-evolution-writer"

    assert turn_result.trace_summary.provider_call_budget.writer == 2
    assert turn_result.trace_summary.provider_call_budget.evaluator == 0
  end

  defp plan_draft_prompt?(prompt),
    do: TestAgenticLoopFixtures.prompt_text(prompt) =~ "AgentRun 计划起草器"

  defp character_evolution_plan_draft do
    TestAgenticLoopFixtures.plan_tool_call_result(
      "先读取角色演化上下文，再生成角色演化记忆草稿。",
      [
        TestAgenticLoopFixtures.plan_step(
          "context_assemble",
          "context_assemble",
          "先读取角色演化上下文。",
          success_criteria: ["character_evolution_context_observation_created"]
        ),
        TestAgenticLoopFixtures.plan_step(
          "character_evolution",
          "character_evolution",
          "基于已读取的角色上下文生成角色演化记忆草稿。",
          kind: "act",
          write_intent: "tentative",
          success_criteria: ["tentative_character_evolution_seed_created"]
        )
      ],
      reason_codes: ["agent_plan_drafted", "character_evolution_plan_drafted"]
    )
  end

  defp context do
    %DialogueContext{
      work_id: @work,
      current_chapters: [],
      structured_chapters: [
        %{
          title: "第01章：矿区冲突",
          seq: 1,
          summary: "林烬在冲突中为保护同伴受伤。",
          has_prose: true
        }
      ],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }
  end
end

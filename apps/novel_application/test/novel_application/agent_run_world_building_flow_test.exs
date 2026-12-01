defmodule NovelApplication.AgentRunWorldBuildingFlowTest do
  use NovelPersistence.DataCase, async: false
  alias NovelCommon.RequestIR

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.WorldBuildingWithContext
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.ContextSourceRef
  alias NovelDomain.DialogueContext

  @work "work-agent-world-flow"

  test "普通作者消息由同一主 Agent 直接交付世界设定候选，不再调用 Writer" do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "统一创作候选测试"})
    body = " \r\n旧灯楼的每一层都有一册独立账簿。\n\t"
    title = " 灯楼账簿 "
    rationale = " 供作者审阅。\n"

    call = %{
      id: "direct-world-call",
      name: "world_building",
      arguments: %{
        artifact_type: "world_setting",
        items: [%{item_id: "world-direct-one", title: title, body: body, rationale: rationale}]
      }
    }

    execution = %Execution{
      result_fn: fn prompt ->
        send(parent, {:direct_prompt, prompt})
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-main-world")}
      end
    }

    input = %{
      text: "设计一下灯楼的账簿制度，只给待审阅的设定候选。",
      workspace_id: work.id,
      work_id: work.id,
      session_id: "session-direct-world-creation",
      turn_id: "turn-direct-world-creation"
    }

    assert {:ok, spec} = DialoguePlanningService.plan_agent_run(input, nil, execution)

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
    assert_receive {:direct_prompt, actual}, 2_000
    assert Enum.any?(actual.tools, &(&1.name == "world_building"))
    assert actual.run.run_id == run_id
    receive_agent_event(:run_completed, 5_000)
    refute_receive {:direct_prompt, _}, 20

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.goal.version == 1
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1

    result = state.final_turn_result
    assert result.tool_result.tool_name == "world_building"
    assert result.tool_result.status == :succeeded

    assert [
             %{
               title: ^title,
               body: ^body,
               rationale: ^rationale,
               provider_call_ref: "pc-main-world"
             }
           ] =
             result.tool_result.output.items

    assert [%{adoption_status: "TENTATIVE", artifact_type: :world_setting}] =
             result.adoption_state.pending

    assert result.truthfulness.artifact_adopted == false
    assert result.truthfulness.production_write_performed == false
    assert result.trace_summary.execution_counts.provider_calls == 1

    assert {:ok, ir} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               state.stage_state.judgment_transcript
             )

    assert ir.system == actual.system
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert Enum.take(ir.messages, length(actual.messages)) == actual.messages

    receipts =
      for message <- ir.messages,
          block <- message.blocks,
          block.type == "validation_result",
          do: block

    assert [
             %{
               call_id: "direct-world-call",
               status: "passed",
               reason_code: "tentative_artifact_validated"
             }
           ] =
             receipts
  end

  test "bounded world building run uses a model-drafted plan before context and world building execution" do
    parent = self()

    result_fn = fn prompt ->
      if plan_draft_prompt?(prompt) do
        {:ok, Map.put(world_building_plan_draft(), :provider_call_id, "pc-agent-world-planner")}
      else
        send(parent, {:provider_prompt, prompt})

        {:ok,
         TestAgenticLoopFixtures.native_artifact_result(
           [
             %{
               "item_id" => "foreshadowing-star-bridge",
               "title" => "星桥旧账",
               "body" => "一条跨三卷回收的伏笔线索，先以商队账册出现，后续牵出星桥封锁真相。",
               "rationale" => "让世界设定、角色债务和后续悬念共享同一条因果线。"
             }
           ],
           provider_call_id: "pc-agent-world-writer"
         )}
      end
    end

    input = %{
      text: "请设计一个跨三卷回收的伏笔线索。",
      artifact_type: "foreshadowing_seed",
      workspace_id: @work,
      work_id: @work,
      session_id: "11111111-1111-4111-8111-111111111113",
      turn_id: "turn-agent-world-flow",
      # RP10: observe trace in the same result registration, not an early write.
      interaction_store: TestAgenticLoopFixtures.observe_result_trace(parent)
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :world_building_with_context,
        input,
        context(),
        %Execution{result_fn: result_fn}
      )

    assert planned.run_attrs.profile_ref == WorldBuildingWithContext.profile_ref()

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
    assert context_event.summary =~ "世界设定上下文"
    assert_receive {:agent_event, :exploration_observed, context_observation}, 500
    assert context_observation.summary =~ "已组装世界设定上下文"
    assert_receive {:agent_event, :evaluation_made, context_decision}, 500
    assert "agent_step_evaluated" in context_decision.reason_codes

    assert_receive {:agent_event, :evaluation_made, plan_event}, 500
    assert "agent_step_evaluated" in plan_event.reason_codes
    assert plan_event.payload.target_tool_ref == "world_building"
    assert_receive {:agent_event, :gate_decided, gate_event}, 500
    assert gate_event.summary =~ "系统已完成下一步执行裁决"
    assert_receive {:agent_event, :tool_started, tool_started}, 500
    assert tool_started.summary =~ "世界设定能力"
    assert_receive {:provider_prompt, provider_prompt}, 500
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "当前 AgentStep"
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "伏笔"
    assert_receive {:agent_event, :tool_completed, tool_completed}, 500
    assert tool_completed.summary =~ "世界设定草稿已生成"
    assert_receive {:agent_event, :exploration_observed, tool_observation}, 500
    assert tool_observation.summary =~ "待采纳世界设定候选"

    assert_receive {:agent_event, :exploration_observed, artifact_observation}, 500
    assert artifact_observation.summary =~ "世界设定草稿"
    assert_receive {:agent_event, :artifact_created, artifact_event}, 500
    assert_receive {:agent_event, :evaluation_made, world_decision}, 500
    assert world_decision.payload.loop_decision_type == :goal_satisfied
    assert_receive {:agent_event, :run_completed, _}, 500

    # B59 CP1：world_building 工具步 trace 落库（step turn_id + tool_trace_refs）。
    assert_receive {:step_trace, @work, trace_attrs}, 500
    assert trace_attrs.turn_id =~ ":agent:"
    assert trace_attrs.workspace_id == @work
    assert trace_attrs.session_id == "11111111-1111-4111-8111-111111111113"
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
    assert turn_result.agent_run.profile_ref == "world_building_with_context_v1"
    assert turn_result.tool_result.tool_name == "world_building"
    assert turn_result.tool_result.output.artifact_type == :foreshadowing_seed
    assert turn_result.truthfulness.artifact_adopted == false
    assert turn_result.truthfulness.production_write_performed == false

    assert [%{adoption_status: "TENTATIVE", artifact_type: :foreshadowing_seed}] =
             turn_result.adoption_state.pending

    assert turn_result.trace_summary.writer_provider_call_ref == "pc-agent-world-writer"
    assert turn_result.trace_summary.provider_call_budget.writer == 2
  end

  test "bounded world building run keeps writing rule artifact type through the same loop" do
    parent = self()

    result_fn = fn prompt ->
      if plan_draft_prompt?(prompt) do
        {:ok,
         Map.put(
           world_building_plan_draft(),
           :provider_call_id,
           "pc-agent-world-style-rule-planner"
         )}
      else
        send(parent, {:provider_prompt, prompt})

        {:ok,
         %{
           provider_call_id: "pc-agent-world-style-rule-writer",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls(
               "submit_tentative_artifact",
               %{
                 items: [
                   %{
                     "item_id" => "style-rule-cold-clue",
                     "title" => "风格规则：冷线索优先",
                     "body" => "风格规则：后续创作先呈现可验证线索，再解释情绪判断。\n适用文本范围：悬疑推进段落。\n禁止事项：不得直接替角色下结论。",
                     "rationale" => "让后续写作保持冷峻、可追踪的叙事质感。"
                   }
                 ]
               }
             )
         }}
      end
    end

    input = %{
      text: "请制定一条后续创作必须遵守的写作规则和文风约束。",
      artifact_type: "style_rule_seed",
      workspace_id: @work,
      work_id: @work,
      session_id: "11111111-1111-4111-8111-111111111114",
      turn_id: "turn-agent-world-style-rule-flow"
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :world_building_with_context,
        input,
        context(),
        %Execution{result_fn: result_fn}
      )

    assert planned.run_attrs.profile_ref == WorldBuildingWithContext.profile_ref()

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    artifact_event = receive_agent_event(:artifact_created)
    assert_receive {:provider_prompt, provider_prompt}, 500

    assert NovelTest.TestProviderPrompt.scope_content(provider_prompt)["operation"][
             "artifact_type"
           ] ==
             "style_rule_seed"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "写作规则"
    receive_agent_event(:run_completed)

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.consumed_budget.steps == 2
    assert state.run.consumed_budget.tool_calls == 1
    # CP2b：机械计划 0 调用，仅 writer 1 调用。
    assert state.run.consumed_budget.provider_calls == 1

    turn_result = artifact_event.payload.turn_result
    assert turn_result.agent_run.run_id == run_id
    assert turn_result.agent_run.profile_ref == "world_building_with_context_v1"
    assert turn_result.tool_result.tool_name == "world_building"
    assert turn_result.tool_result.output.artifact_type == :style_rule_seed
    assert turn_result.truthfulness.artifact_adopted == false
    assert turn_result.truthfulness.production_write_performed == false

    assert [%{adoption_status: "TENTATIVE", artifact_type: :style_rule_seed}] =
             turn_result.adoption_state.pending

    assert turn_result.trace_summary.writer_provider_call_ref ==
             "pc-agent-world-style-rule-writer"
  end

  defp plan_draft_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "agent_plan_draft")
      )

  defp world_building_plan_draft do
    TestAgenticLoopFixtures.plan_tool_call_result(
      "先读取世界设定上下文，再生成世界设定、伏笔或规则草稿。",
      [
        TestAgenticLoopFixtures.plan_step(
          "context_assemble",
          "context_assemble",
          "先读取世界设定上下文。",
          success_criteria: ["world_building_context_observation_created"]
        ),
        TestAgenticLoopFixtures.plan_step(
          "world_building",
          "world_building",
          "基于已读取的世界设定上下文生成世界设定、伏笔或规则草稿。",
          kind: "act",
          write_intent: "tentative",
          success_criteria: ["tentative_world_building_seed_created"]
        )
      ],
      reason_codes: ["agent_plan_drafted", "world_building_plan_drafted"]
    )
  end

  defp context do
    %DialogueContext{
      work_id: @work,
      current_chapters: [],
      structured_chapters: [
        %{
          title: "第00章：星桥旧账",
          seq: 0,
          summary: "主角所在商队持有一份来源不明的星桥账册。",
          has_prose: false
        }
      ],
      context_refs: [
        %ContextSourceRef{
          context_ref: "world-setting-star-bridge",
          source_type: :current_work,
          source_id: "world-setting-star-bridge",
          summary: "星桥被帝国封锁，普通商队只能通过灰市航线绕行。"
        }
      ],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }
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

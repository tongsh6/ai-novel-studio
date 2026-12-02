defmodule NovelApplication.AgentRunWorldBuildingFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelCommon.RequestIR

  # Preserve the original three independently typed delivery obligations. The
  # author enters the main Agent; neither the test nor a mechanical plan chooses
  # an old execution profile or supplies artifact_type as run metadata.
  for {type, text, item} <- [
        {:world_setting, "设计一下灯楼的账簿制度，只给待审阅的设定候选。",
         %{
           item_id: "world-direct-one",
           title: " 灯楼账簿 ",
           body: " \r\n旧灯楼的每一层都有一册独立账簿。\n\t",
           rationale: " 供作者审阅。\n"
         }},
        {:foreshadowing_seed, "请设计一个跨三卷回收的伏笔线索。",
         %{
           item_id: "foreshadowing-star-bridge",
           title: "星桥旧账",
           body: "一条跨三卷回收的伏笔线索，先以商队账册出现，后续牵出星桥封锁真相。",
           rationale: "让世界设定、角色债务和后续悬念共享同一条因果线。"
         }},
        {:style_rule_seed, "请制定一条后续创作必须遵守的写作规则和文风约束。",
         %{
           item_id: "style-rule-cold-clue",
           title: "风格规则：冷线索优先",
           body: "风格规则：后续创作先呈现可验证线索，再解释情绪判断。\n适用文本范围：悬疑推进段落。\n禁止事项：不得直接替角色下结论。",
           rationale: "让后续写作保持冷峻、可追踪的叙事质感。"
         }}
      ] do
    test "普通作者消息通过主 Agent 交付 #{type}，真实回执和持久候选同源" do
      assert_native_world_delivery(unquote(type), unquote(text), unquote(Macro.escape(item)))
    end
  end

  defp assert_native_world_delivery(type, text, item) do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "统一创作候选测试"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    provider_call_ref = "pc-main-world-#{type}"
    call_id = "direct-world-#{type}"

    call = %{
      id: call_id,
      name: "world_building",
      arguments: %{artifact_type: Atom.to_string(type), items: [item]}
    }

    execution = %Execution{
      result_fn: fn request ->
        send(parent, {:direct_prompt, request})
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], provider_call_ref)}
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-native-world-#{type}",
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
    assert_receive {:direct_prompt, actual}, 2_000
    assert Enum.any?(actual.tools, &(&1.name == "world_building"))
    assert actual.run.run_id == run_id
    assert NovelTest.TestProviderPrompt.author_text(actual) == text
    gate = receive_agent_event(:gate_decided, 5_000)
    assert gate.payload.decision_type == :allow_tool
    started = receive_agent_event(:tool_started)
    assert started.payload.tool_name == "world_building"
    completed = receive_agent_event(:tool_completed)
    assert completed.payload.tool_name == "world_building"
    artifact_event = receive_agent_event(:artifact_created)
    receive_agent_event(:run_completed, 5_000)
    refute_receive {:direct_prompt, _}, 20

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.status == :completed
    assert state.run.goal.version == 1
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1
    assert Enum.any?(state.observations, &(&1.observation_type == :artifact_created))

    result = state.final_turn_result
    assert result.agent_run.run_id == run_id
    assert result.tool_result.tool_name == "world_building"
    assert result.tool_result.status == :succeeded
    assert result.tool_result.output.artifact_type == type
    assert completed.payload.tool_result_ref == result.tool_result.tool_result_id
    assert [created] = result.tool_result.output.items
    assert Map.take(created, [:item_id, :title, :body, :rationale]) == item
    assert created.provider_call_ref == provider_call_ref

    assert [%{adoption_status: "TENTATIVE", artifact_type: ^type} = artifact] =
             result.adoption_state.pending

    assert artifact_event.payload.turn_result.tool_result.tool_result_id ==
             result.tool_result.tool_result_id

    assert completed.payload.artifact_refs == [artifact.artifact_id]
    refute result.truthfulness.artifact_adopted
    refute result.truthfulness.production_write_performed
    assert result.trace_summary.execution_counts.provider_calls == 1
    assert result.trace_summary.writer_provider_call_ref == provider_call_ref

    assert trace =
             NovelPersistence.TraceRepository.get_by_trace_id(result.trace_summary.trace_ref)

    assert trace.workspace_id == work.id
    assert trace.session_id == session.id
    assert trace.turn_id == result.turn_id
    assert trace.tool_trace_refs != []

    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)

    assert [
             %{
               artifact_id: restored_id,
               artifact_type: restored_type,
               adoption_status: "TENTATIVE"
             }
           ] =
             restored.pending_adoptions

    assert restored_id == artifact.artifact_id
    assert restored_type == Atom.to_string(type)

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

    assert [%{call_id: ^call_id, status: "passed", reason_code: "tentative_artifact_validated"}] =
             receipts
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

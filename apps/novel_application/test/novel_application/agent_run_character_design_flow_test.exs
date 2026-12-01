defmodule NovelApplication.AgentRunCharacterDesignFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelCommon.RequestIR
  alias NovelTest.TestProviderPrompt

  test "新角色创作由同一主 Agent 直接交付，保留独立候选与原始字节" do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "统一角色创作"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    text = "为这部作品设计两个有不同作用的角色，只给待审候选。"

    items = [
      %{
        item_id: "direct-role-one",
        title: " 林舟 ",
        body: "  他欠下一笔旧债。\r\n",
        narrative_role: "PROTAGONIST"
      },
      %{item_id: "direct-role-two", title: "顾衡", body: "他掌管渡口。", narrative_role: "SUPPORTING"}
    ]

    call = %{id: "direct-characters", name: "character_design", arguments: %{items: items}}

    execution = %Execution{
      result_fn: fn prompt ->
        send(parent, {:main_character_request, prompt})
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-main-characters")}
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-native-character",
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

    assert_receive {:main_character_request, request}, 2_000
    assert "character_design" in Enum.map(request.tools, & &1.name)
    assert request.run.run_id == run_id
    assert TestProviderPrompt.author_text(request) == text

    receive do
      {:agent_event, terminal, event}
      when terminal in [:run_completed, :run_failed, :run_cancelled, :awaiting_author] ->
        assert terminal == :run_completed, inspect(event.reason_codes)
    after
      5_000 -> flunk("character creation did not reach a terminal state")
    end

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1
    refute_receive {:main_character_request, _}, 20

    result = state.final_turn_result
    assert result.tool_result.tool_name == "character_design"
    assert result.truthfulness.production_write_performed == false
    assert result.truthfulness.artifact_adopted == false

    assert Enum.map(
             result.tool_result.output.items,
             &Map.take(&1, [:item_id, :title, :body, :narrative_role])
           ) == items

    assert length(result.adoption_state.pending) == 2

    assert Enum.all?(
             result.adoption_state.pending,
             &(&1.artifact_type == :character_seed and &1.adoption_status == "TENTATIVE")
           )

    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)
    assert length(restored.pending_adoptions) == 2

    assert {:ok, transcript} =
             AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

    assert transcript.system == request.system
    assert Enum.take(transcript.messages, length(request.messages)) == request.messages
    assert {:ok, []} = RequestIR.pending_call_ids(transcript)
  end

  test "bounded roster-to-character-design run executes two re-gated steps and keeps artifact tentative" do
    parent = self()
    {:ok, prompts} = Agent.start_link(fn -> [] end)

    result_fn = agentic_result_fn(parent, prompts)
    provider_execution = %Execution{result_fn: result_fn}

    input = %{
      text: "  先看看当前已有角色，再帮我设计一个与主角形成镜像冲突的主要反派。R05ROSTERAUTHOR91\r\n",
      workspace_id: "work-agent-flow",
      work_id: "work-agent-flow",
      session_id: "11111111-1111-4111-8111-111111111118",
      turn_id: "turn-agent-flow",
      # RP10: observe trace in the same result registration, not an early write.
      interaction_store: TestAgenticLoopFixtures.observe_result_trace(parent)
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        input,
        nil,
        provider_execution
      )

    next_step_planner =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        Map.put(input, :character_reader, fn _work_id -> characters() end),
        nil,
        provider_execution
      ).next_step_planner

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               interaction_store: planned.interaction_store,
               next_step_planner: next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_started, _}

    assert_receive {:agent_event, :exploration_observed, roster_event}
    assert roster_event.summary =~ "林烬"
    assert_receive {:provider_prompt, provider_prompt}, 500

    assert_roster_request(
      provider_prompt,
      input.work_id,
      "turn-agent-flow",
      input.text,
      "R05ROSTERAUTHOR91"
    )

    assert_receive {:agent_event, :artifact_created, artifact_event}, 500
    assert_receive {:agent_event, :run_completed, _}, 500

    # B59 CP1：两个内部工具步各持久化一条 DecisionTrace（step turn_id + tool_trace_refs）。
    assert_receive {:step_trace, "work-agent-flow", trace_attrs}, 500
    assert trace_attrs.turn_id =~ ":agent:"
    assert trace_attrs.workspace_id == "work-agent-flow"
    assert trace_attrs.session_id == "11111111-1111-4111-8111-111111111118"
    assert is_list(trace_attrs.tool_trace_refs) and trace_attrs.tool_trace_refs != []
    assert_receive {:step_trace, "work-agent-flow", _}, 500

    # CP2b：机械步序不发 plan_drafted（无计划 run 的轨道 = judgment 事件链）。
    refute_receive {:agent_event, :plan_drafted, _}, 10

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert length(state.run.completed_step_refs) == 2
    assert state.run.consumed_budget.steps == 2
    assert state.run.consumed_budget.tool_calls == 2

    # CP2b：机械计划 0 调用（付费伪计划已消灭），只剩 design writer 1 调用。
    assert state.run.consumed_budget.provider_calls == 1
    TestAgenticLoopFixtures.assert_authoring_transcript(state, run_id)

    assert Enum.any?(state.observations, &(&1.observation_type == :character_roster))
    assert Enum.any?(state.observations, &(&1.observation_type == :artifact_created))

    turn_result = artifact_event.payload.turn_result
    assert turn_result.agent_run.run_id == run_id
    assert turn_result.tool_result.tool_name == "character_design"
    assert turn_result.truthfulness.artifact_adopted == false
    assert turn_result.truthfulness.production_write_performed == false
    assert [%{adoption_status: "TENTATIVE"}] = turn_result.adoption_state.pending
  end

  test "角色创作调用失败仍计入工具预算并保留原生失败历史" do
    parent = self()

    execution = %Execution{
      result_fn: fn _prompt ->
        {:error, %{type: :provider_error, message: "模型调用未完成"}}
      end
    }

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        %{
          text: "先看看当前已有角色，再帮我设计反派。",
          workspace_id: "work-agent-failed-character",
          work_id: "work-agent-failed-character",
          session_id: "11111111-1111-4111-8111-111111111119",
          turn_id: "turn-agent-failed-character",
          character_reader: fn _work_id -> characters() end
        },
        nil,
        execution
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               next_step_planner: spec.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _}, 2000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.consumed_budget.tool_calls == 2
    assert state.run.consumed_budget.provider_calls == 0
    assert NovelPersistence.ProviderRunLog.budget_usage(run_id) == %{consumed: 0, reserved: 1}
    assert state.stage_state.judgment_transcript
  end

  test "原生候选校验最终失败后每个调用只保留一个拒绝结果" do
    parent = self()

    execution = %Execution{
      result_fn: fn _prompt ->
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "invalid-artifact-#{System.unique_integer([:positive])}",
               name: "submit_tentative_artifact",
               arguments: %{"items" => []}
             }
           ]
         }}
      end
    }

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        %{
          text: "先看看当前已有角色，再帮我设计反派。",
          workspace_id: "work-agent-invalid-character",
          work_id: "work-agent-invalid-character",
          session_id: "11111111-1111-4111-8111-111111111120",
          turn_id: "turn-agent-invalid-character",
          character_reader: fn _work_id -> characters() end
        },
        nil,
        execution
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               next_step_planner: spec.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _}, 2000
    assert {:ok, state} = AgentRunService.state(run_id)
    transcript = state.stage_state.judgment_transcript
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
    assert :ok = RequestIR.validate(ir)

    blocks = Enum.flat_map(transcript.messages, & &1.blocks)
    calls = Enum.filter(blocks, &(&1.type == "tool_call"))
    validations = Enum.filter(blocks, &(&1.type == "validation_result"))
    assert length(calls) == 2
    assert length(validations) == length(calls)
    assert Enum.all?(validations, &(&1.status == "failed"))

    assert Enum.sort(Enum.map(calls, & &1.call_id)) ==
             Enum.sort(Enum.map(validations, & &1.call_id))

    assert state.run.consumed_budget.tool_calls == 2
    assert state.run.consumed_budget.provider_calls == 2
  end

  test "steer updates the following character design step input" do
    parent = self()
    {:ok, work} = NovelPersistence.WorkRepo.create(%{title: "角色改向原文"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.create(%{work_id: work.id})

    result_fn = agentic_result_fn(parent, nil)
    provider_execution = %Execution{result_fn: result_fn}

    input = %{
      text: "先看看当前已有角色，再帮我设计一个主要反派。",
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-agent-steer",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        input,
        nil,
        provider_execution
      )

    next_step_planner =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        Map.put(input, :character_reader, fn _work_id ->
          send(parent, :roster_reader_started)
          Process.sleep(80)
          characters()
        end),
        nil,
        provider_execution
      ).next_step_planner

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               interaction_store: planned.interaction_store,
               next_step_planner: next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive :roster_reader_started
    raw_steer = "  改成政治操盘者，不做武力型反派 Ω R05STEERGOAL91\n  "
    assert {:ok, _} = AgentRunService.steer(run_id, raw_steer)
    assert_receive {:agent_event, :plan_adjusted, _}

    assert_receive {:agent_event, :evaluation_made, %{reason_codes: ["goal_version_superseded"]}},
                   1_000

    assert_receive {:provider_prompt, provider_prompt}, 1_000

    assert %{
             source_refs: [%{ref: "turn-agent-steer:steer:2"}],
             blocks: [%{type: "text", text: ^raw_steer}]
           } =
             provider_prompt.messages
             |> Enum.filter(&(&1.role == "user" and &1.provenance == "author"))
             |> List.last()

    assert_roster_request(
      provider_prompt,
      work.id,
      "turn-agent-steer:steer:2",
      raw_steer,
      "R05STEERGOAL91"
    )
  end

  defp assert_roster_request(request, work_id, goal_ref, author_text, author_nonce) do
    assert :ok = RequestIR.validate(request)
    assert TestProviderPrompt.author_text(request) == author_text
    scope = TestProviderPrompt.scope_content(request)
    task = scope["authoring_task"]
    assert task["author_goal"] == %{"source_input_ref" => goal_ref}

    assert scope["operation"]["context_text"] =~
             "- 林烬（主角）：以底层债务驱动行动 R05ROSTERFACT91\n- 白玄（师父）：维持旧秩序的守门人"

    refute scope["operation"]["creative_brief"] =~ "R05ROSTERFACT91"
    refute Jason.encode!(scope) =~ author_nonce

    assert [%{"ref" => material_ref, "version" => version}] =
             Enum.filter(task["materials"], &(&1["kind"] == "character_roster"))

    assert material_ref == "character_roster:work:#{work_id}:sha256:#{version}"
    assert byte_size(version) == 64
    assert %{ref: material_ref, version: version} in RequestIR.usable_base_refs(request)

    assert Enum.any?(request.refs.base_refs, &(&1.ref == material_ref))
    refute Enum.any?(request.refs.observation_refs, &(&1.ref == material_ref))

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = RequestIR.Projection.project(request, wire)
      encoded = Jason.encode!(body)
      assert length(String.split(encoded, "R05ROSTERFACT91")) == 2
      assert length(String.split(encoded, author_nonce)) == 2
    end
  end

  defp characters do
    [
      %{name: "林烬", role: "主角", summary: "以底层债务驱动行动 R05ROSTERFACT91"},
      %{name: "白玄", role: "师父", summary: "维持旧秩序的守门人"}
    ]
  end

  defp character_seed_item do
    %{
      "item_id" => "mirror-antagonist",
      "title" => "谢无衡",
      "body" => "政治操盘者，和林烬形成镜像冲突。",
      "rationale" => "以制度手段压迫主角的反向理想。"
    }
  end

  defp agentic_result_fn(parent, prompts) do
    fn prompt ->
      prompt_text = prompt_text(prompt)

      cond do
        String.contains?(prompt_text, "AgentRun 计划起草器") ->
          {:ok, character_design_plan_draft()}

        Enum.any?(
          RequestIR.Tools.tool_specs(prompt),
          &(&1.name == "submit_tentative_artifact")
        ) ->
          complete_character_design_prompt(parent, prompts, prompt)
      end
    end
  end

  defp character_design_plan_draft do
    TestAgenticLoopFixtures.plan_tool_call_result(
      "先读取角色阵容，再基于阵容设计新的角色候选。",
      [
        TestAgenticLoopFixtures.plan_step(
          "character_roster",
          "character_roster",
          "读取当前作品已确认角色阵容。",
          success_criteria: ["character_roster_observation_exists"]
        ),
        TestAgenticLoopFixtures.plan_step(
          "character_design",
          "character_design",
          "基于已读取的角色阵容设计新的主要反派。",
          kind: "act",
          write_intent: "tentative",
          success_criteria: ["tentative_character_seed_created"]
        )
      ],
      reason_codes: ["agent_plan_drafted", "character_design_plan_drafted"]
    )
  end

  defp complete_character_design_prompt(parent, prompts, prompt) do
    if prompts, do: Agent.update(prompts, &[prompt | &1])
    send(parent, {:provider_prompt, prompt})

    {:ok, TestAgenticLoopFixtures.native_artifact_result([character_seed_item()])}
  end

  defp prompt_text(prompt), do: TestAgenticLoopFixtures.prompt_text(prompt)
end

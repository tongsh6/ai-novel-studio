defmodule NovelApplication.DialoguePlanningServiceTest do
  use ExUnit.Case, async: true

  import NovelApplication.TestAgenticLoopFixtures, only: [drive_judgment: 3]

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.CharacterEvolutionWithContext
  alias NovelApplication.AgentRunFlows.PlotOutlineWithContext
  alias NovelApplication.AgentRunFlows.WorldBuildingWithContext
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures, as: Fixtures
  alias NovelApplication.TurnInteractionService
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelDomain.AgentRun
  alias NovelPersistence.{InteractionLifecycle, Repo, WorkRepo, WorkSessionRepo}
  alias NovelTest.TestProviderPrompt

  # 判断执行会经 ProviderActivityProjector 提交真实 Provider 事实；本测试必须
  # 显式持有 Sandbox 连接，否则事实写入被 OwnershipError 拒绝后只剩日志噪音。
  setup do
    :ok = Sandbox.checkout(Repo)
  end

  test "立项候选 rationale 只消费同次完整 content，结构参数不再携带作者正文" do
    narrative = "  主角需要主动追查旧账，我先提出这一调整供你决定。\r\n"

    args = %{
      title: "主线目标",
      body: "在巡检收网前主动拿到暗抽主账。",
      field: "main_goal",
      value: "拿到暗抽主账"
    }

    response =
      Fixtures.judgment_response(
        narrative,
        [Fixtures.judgment_call("propose_work_profile_revision", args)],
        Fixtures.unique_provider_call_id("profile-rationale")
      )

    execution = %Execution{result_fn: fn _request -> {:ok, response} end}

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "把主线目标调整为主动拿到暗抽主账，先给我候选。",
                 workspace_id: "ws-profile-rationale",
                 work_id: "work-profile-rationale",
                 session_id: "session-profile-rationale",
                 turn_id: "turn-profile-rationale"
               },
               nil,
               execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context, result} = drive_judgment(spec, run, fn _event -> :ok end)
    assert result.provider_call_count == 1
    assert result.turn_result.assistant_message.text == narrative
    assert [pending] = result.turn_result.adoption_state.pending
    assert result.turn_result.adoption_state.resolved == []
    assert [item] = pending.payload.items
    assert item.title == args.title
    assert item.body == args.body
    assert item.rationale == narrative
    assert item.skeleton_field == args.field
    assert item.skeleton_value == args.value
  end

  test "普通用户输入先规划为 bounded profile routing AgentRun，不在 run 外调用 provider" do
    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "聊聊这个故事的创作方向",
                 workspace_id: "ws-agent",
                 work_id: "work-agent",
                 session_id: "session-agent",
                 turn_id: "turn-agent"
               },
               nil,
               fn _prompt -> flunk("planning must not call provider before AgentRun starts") end
             )

    assert spec.route == :agent_run_start
    assert spec.decision.decision_type == :allow_agent_run
    assert spec.run_attrs.profile_ref == "judgment_loop_v1"
    assert spec.run_attrs.authority_scope.allowed_tools == ["judgment"]
    assert spec.run_attrs.parent_turn_ref == "turn-agent"
    assert spec.run_attrs.goal.text == "聊聊这个故事的创作方向"
    assert is_function(spec.next_step_planner, 3)
    refute Map.has_key?(spec, :steps)
  end

  test "判断 reply 内联终结：简单对话恰 1 次调用产出 casual_reply TurnResult" do
    narrative = "你想聊聊创作方向；当前信息足够，我直接回应你。\n\n可以从主角的日常细节切入，先立住人物再展开冲突。"

    provider_execution =
      judgment_execution("reply", nil, narrative: narrative, reply_included: true)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "聊聊这个故事的创作方向",
                 workspace_id: "ws-agent",
                 work_id: "work-agent",
                 session_id: "session-agent",
                 turn_id: "turn-agent"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end

    {context_result, judgment_result} = drive_judgment(spec, run, sink)

    # 简单对话 = 判断①单调用恰 1 次调用；无 profile 切换
    assert judgment_result.provider_call_count == 1
    refute Map.get(judgment_result, :run_patch)

    turn_result = judgment_result.turn_result
    assert turn_result.assistant_message.text == narrative
    assert turn_result.frame_summary.frame_type == :casual_reply
    assert turn_result.agent_run.run_id == run.run_id
    assert turn_result.truthfulness.tool_called == false
    # B43 CP2：普通 reply 回合也产生统一 reply_only 裁决，trace/结果同源。
    assert turn_result.orchestrator_decision.decision_type == :reply_only

    assert turn_result.orchestrator_decision.decision_trace_ref ==
             turn_result.trace_summary.trace_ref

    assert turn_result.truthfulness.decision_type == :reply_only

    # 收束：判断已终结 → 下一迭代 complete（0 调用）
    merged = Map.merge(context_result.stage_state, judgment_result.stage_state)

    assert {:complete, _decision, complete_meta} =
             spec.next_step_planner.(run, 3, %{
               stage_state: merged,
               observations: [],
               events: [],
               stage_sink: sink
             })

    assert complete_meta.provider_call_count == 0
  end

  test "awaiting_author steer 后判断使用当前 receipt 的原文与来源" do
    parent = self()
    original_text = "第一章字数太少了"
    steered_text = "  直接在现有正文基础上扩写，保持现有结构与情节不变。\r\n保留 Ω。  "
    {:ok, work} = WorkRepo.create(%{title: "判断 steer 来源"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})
    store = &InteractionLifecycle.call/2

    provider_execution =
      judgment_execution("reply", nil,
        narrative: "已收到明确方向，我会按现有结构扩写。",
        reply_included: true,
        on_prompt: fn request -> send(parent, {:judgment_request, request}) end
      )

    input = %{
      text: original_text,
      workspace_id: "ws-awaiting-steer",
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-awaiting-steer",
      interaction_store: store
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(input, nil, provider_execution)

    {:ok, run} = AgentRun.new(spec.run_attrs)
    assert {:ok, _} = TurnInteractionService.receive_input(run, store, input)

    steered_run = %{
      run
      | goal: %{run.goal | text: "应用目标：按现有结构扩写", version: 2}
    }

    assert {:ok, _} =
             TurnInteractionService.record_steer(steered_run, steered_text, store, "dps-steer-2")

    {_context_result, _judgment_result} =
      drive_judgment(spec, steered_run, fn _event -> :ok end)

    assert_receive {:judgment_request, request}
    refute_receive {:judgment_request, _}, 10
    expected_ref = "turn-awaiting-steer:steer:2"

    assert [
             %{
               blocks: [%{type: "text", text: ^steered_text}],
               source_refs: [%{ref: ^expected_ref}]
             }
           ] =
             Enum.filter(request.messages, &(&1.role == "user" and &1.provenance == "author"))

    scope = TestProviderPrompt.scope_content(request)

    assert scope["goal"] == %{
             "provenance" => "application",
             "version" => 2,
             "source_input_ref" => expected_ref
           }

    refute Jason.encode!(scope) =~ steered_run.goal.text
    refute Jason.encode!(scope) =~ steered_text
    refute TestProviderPrompt.author_text(request) == original_text
  end

  test "judgment reads the run work when workspace and captured input work differ" do
    parent = self()
    work_id = "work-current-run"
    author_text = "核对当前作品后继续讨论。"

    context_fetcher = fn fetched_work_id, text, session_id ->
      send(parent, {:work_identity_context_read, fetched_work_id, text, session_id})

      {:ok,
       %NovelDomain.DialogueContext{
         work_id: fetched_work_id,
         current_work_snapshot: %{title: "当前 run 的作品", revision: 1},
         source_status: %{work: :ok, chapters: :empty}
       }}
    end

    input = %{
      text: author_text,
      workspace_id: "workspace-work-identity",
      work_id: "work-stale-input",
      session_id: "session-work-identity",
      turn_id: "turn-work-identity"
    }

    execution =
      judgment_execution("reply", nil,
        on_prompt: fn request -> send(parent, {:work_identity_judgment_request, request}) end
      )

    assert {:ok, spec} = DialoguePlanningService.plan_agent_run(input, context_fetcher, execution)
    assert {:ok, run} = spec.run_attrs |> Map.put(:work_id, work_id) |> AgentRun.new()

    {context_result, judgment_result} = drive_judgment(spec, run, fn _event -> :ok end)

    assert_receive {:work_identity_context_read, ^work_id, ^author_text, "session-work-identity"}
    refute_receive {:work_identity_context_read, _, _, _}, 10
    assert context_result.stage_state.judgment_context.work_id == work_id
    assert judgment_result.provider_call_count == 1

    assert_receive {:work_identity_judgment_request, request}
    assert request.run.work_id == work_id
    scope = TestProviderPrompt.scope_content(request)
    assert scope["work_id"] == work_id
    assert scope["facts"]["work"]["work_id"] == work_id
  end

  test "判断 reply 的非探索 frame 语义机械进入 TurnResult" do
    narrative = "胜利过轻会让阻力失去可信度，读者也感受不到代价递增。"

    provider_execution =
      judgment_execution("reply", nil,
        narrative: narrative,
        reply_included: true,
        frame_type: "question_answer",
        dialogue_goal: "解释胜利过轻削弱张力的原因"
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "这一章赢得太轻，为什么会削弱张力？",
                 workspace_id: "ws-question",
                 work_id: "work-question",
                 session_id: "session-question",
                 turn_id: "turn-question"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context_result, judgment_result} = drive_judgment(spec, run, fn _event -> :ok end)

    assert judgment_result.turn_result.frame_summary.frame_type == :casual_reply
    assert judgment_result.turn_result.frame_summary.model_interpretation_status == "not_provided"
    refute Map.has_key?(judgment_result.turn_result.frame_summary, :dialogue_goal)

    assert judgment_result.turn_result.trace_summary.dialogue_goal == "这一章赢得太轻，为什么会削弱张力？"

    assert judgment_result.turn_result.assistant_message.text == narrative
  end

  test "await_author 产出 require_clarification 统一裁决而非 reply_only" do
    narrative = "需要你确认：这一章要按现有大纲扩写，还是先调整冲突方向？"

    provider_execution =
      judgment_execution("await_author", nil, narrative: narrative, reply_included: true)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "这一章接下来怎么改？",
                 workspace_id: "ws-await",
                 work_id: "work-await",
                 session_id: "session-await",
                 turn_id: "turn-await"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context_result, judgment_result} = drive_judgment(spec, run, fn _event -> :ok end)

    turn_result = judgment_result.turn_result
    assert turn_result.orchestrator_decision.decision_type == :require_clarification
    assert turn_result.trace_summary.decision_type == :clarification_required

    assert turn_result.orchestrator_decision.required_author_action.action_type ==
             "answer_author_question"

    assert turn_result.author_question != nil
  end

  test "判断 reply 可携带候选方向（S2 候选随判断结构携带）" do
    narrative = "你在比较方向；我给你两个可选切入。\n\n方向一从底层账单切入，方向二从矿区追击切入。"

    provider_execution =
      judgment_execution("reply", nil,
        narrative: narrative,
        reply_included: true,
        frame_type: "creative_exploration",
        candidate_directions: [
          %{"title" => "底层账单切入", "pitch" => "从灵气欠费的日常压迫感开场", "tone_tags" => ["压抑"]},
          %{"title" => "矿区追击切入", "pitch" => "从一场短促追击直接进入冲突", "tone_tags" => ["紧张"]}
        ]
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "我想写赛博修仙方向，给我几个切入候选",
                 workspace_id: "ws-cand",
                 work_id: "work-cand",
                 session_id: "session-cand",
                 turn_id: "turn-cand"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end
    {_context_result, judgment_result} = drive_judgment(spec, run, sink)

    turn_result = judgment_result.turn_result
    assert turn_result.frame_summary.frame_type == :creative_exploration
    assert turn_result.orchestrator_decision.decision_type == :exploration
    assert turn_result.trace_summary.decision_type == :exploration
    assert [first, second] = turn_result.candidate_directions
    assert first.title == "底层账单切入"
    assert second.title == "矿区追击切入"
    assert first.adoption_status == :not_adopted
  end

  test "能力缺口的最近路径保留在叙事中，不生成方向卡或方向动作" do
    narrative =
      "你要把这份内容直接写入作品档案；我现在没有直接写入档案的能力。最近的路径是先整理成待采纳候选。"

    provider_execution =
      judgment_execution("reply", nil,
        narrative: narrative,
        reply_included: true,
        frame_type: "capability_gap",
        dialogue_goal: "把作者提供的内容登记进作品档案",
        candidate_directions: []
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "把这份大纲直接存档为作品设定",
                 workspace_id: "ws-gap",
                 work_id: "work-gap",
                 session_id: "session-gap",
                 turn_id: "turn-gap"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end
    {_context_result, judgment_result} = drive_judgment(spec, run, sink)

    turn_result = judgment_result.turn_result
    assert turn_result.frame_summary.frame_type == :capability_gap
    assert turn_result.orchestrator_decision.decision_type == :capability_gap
    assert turn_result.trace_summary.decision_type == :capability_gap

    assert "capability_gap_unfulfilled" in turn_result.trace_summary.reason_codes

    assert Map.get(turn_result, :candidate_directions, []) == []
    assert turn_result.available_actions == []
    assert turn_result.assistant_message.text == narrative
  end

  test "复合角色任务在 AgentRun 内路由到角色 profile" do
    {_spec, routed_run, _route_result} =
      assert_user_message_routes_to(
        %{
          text: "先看看现有角色阵容，然后设计一个反派",
          workspace_id: "ws-character",
          work_id: "work-character",
          session_id: "session-character",
          turn_id: "turn-character"
        },
        "character_design_with_context_v1"
      )

    assert routed_run.authority_scope.allowed_tools == ["character_roster", "character_design"]
  end

  test "无过程说明的合法判断进入角色执行路由，不生成虚假模型叙事" do
    input = %{
      text: "设计一个调查员角色。",
      workspace_id: "ws-character-no-narrative",
      work_id: "work-character-no-narrative",
      session_id: "session-character-no-narrative",
      turn_id: "turn-character-no-narrative"
    }

    provider = judgment_execution("execute", "character_design", narrative: nil)
    assert {:ok, spec} = DialoguePlanningService.plan_agent_run(input, nil, provider)
    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context, result} = drive_judgment(spec, run, fn event -> send(self(), {:stage, event}) end)
    assert result.provider_call_count == 1
    assert result.run_patch.profile_ref == "character_design_with_context_v1"
    assert [%{summary: "已形成执行判断。"}] = result.observations

    assert_received {:stage,
                     %{event_type: :judgment_decided, visibility: :developer, payload: payload}}

    assert payload.author_narrative == nil
    assert payload.author_narrative_source == nil
  end

  test "user_message 判断不接受客户端 profile_ref 覆盖" do
    narrative = "你想随便聊聊；不需要动用创作能力。\n\n今天可以放松节奏，先聊聊你想推进的段落。"

    provider_execution =
      judgment_execution("reply", nil, narrative: narrative, reply_included: true)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "随便聊聊今天的创作节奏",
                 profile_ref: "prose_drafting_with_quality_v1",
                 agent_profile: "character_design_with_context_v1",
                 workspace_id: "ws-profile-causal",
                 work_id: "work-profile-causal",
                 session_id: "session-profile-causal",
                 turn_id: "turn-profile-causal"
               },
               nil,
               provider_execution
             )

    assert spec.run_attrs.profile_ref == "judgment_loop_v1"

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end
    {_context_result, judgment_result} = drive_judgment(spec, run, sink)

    # 客户端 profile_ref 覆盖被忽略：判断 reply 终结，无 profile 切换
    refute Map.get(judgment_result, :run_patch)
    assert judgment_result.turn_result.assistant_message.text == narrative
  end

  test "正文草稿任务在 AgentRun 内路由到正文质量 profile" do
    {_spec, routed_run, _route_result} =
      assert_user_message_routes_to(
        %{
          text: "写下一章",
          workspace_id: "ws-prose",
          work_id: "work-prose",
          session_id: "session-prose",
          turn_id: "turn-prose"
        },
        "prose_drafting_with_quality_v1"
      )

    # B91：入场 grant 保持；选定专业角色不重新授予或缩减根任务资源。
    assert routed_run.budget.max_steps == 28
    assert routed_run.budget.max_tool_calls == 6
    assert routed_run.budget.max_provider_calls == 33
    assert routed_run.budget.max_pending_artifacts == 1
    assert routed_run.plan.steps == []
  end

  test "B91 路由保留作者明确限制和已准入 Provider 额度" do
    {spec, routed, _} =
      assert_user_message_routes_to(
        %{
          text: "写下一章",
          workspace_id: "ws-b91-author-cap",
          work_id: "work-b91-author-cap",
          session_id: "session-b91-author-cap",
          turn_id: "turn-b91-author-cap",
          author_limits: %{max_steps: 1}
        },
        "prose_drafting_with_quality_v1"
      )

    assert spec.run_attrs.budget.max_provider_calls == 33
    assert routed.budget.max_provider_calls == 33
    assert routed.budget.max_steps == 1
    assert routed.budget.author_max_steps == 1
    assert routed.budget.max_pending_artifacts == 1
    assert routed.authority_scope.allowed_tools == ["prose_writing"]
  end

  test "B91 十二种真实入场规格保留核定的既有 grant 和结构化作者限额" do
    # CP0 已封存的实际入场数值；独立期望不由 AgentRunBudget 反推。
    grants = [
      {:profile_routing, {28, 6, 33, 1, 3}},
      {:character_design_with_context, {5, 5, 8, 1, 1}},
      {:prose_drafting_with_quality, {6, 3, 11, 1, 1}},
      {:judgment_plan, {7, 6, 17, 1, 3}},
      {:plot_outline_with_context, {5, 3, 10, 1, 1}},
      {:character_evolution_with_context, {5, 3, 10, 1, 1}},
      {:world_building_with_context, {5, 3, 10, 1, 1}},
      {:prose_revision_from_findings, {6, 3, 8, 1, 3}},
      {:tool_confirmation, {4, 1, 15, 0, 3}},
      {:readonly_batch_context, {4, 6, 7, 1, 3}},
      {:ledger_reconciliation, {4, 4, 6, 1, 1}},
      {:fact_inventory, {4, 2, 7, 1, 60}}
    ]

    input = %{
      text: "实际规格检查",
      workspace_id: "ws-b91",
      work_id: "work-b91",
      session_id: "session-b91",
      turn_id: "turn-b91"
    }

    execution = %Execution{result_fn: fn _ -> flunk("入场规格不应调用模型") end}

    for {profile, {steps, tools, providers, replans, pending}} <- grants,
        limit <- [nil, 1, 3] do
      attrs = if limit, do: Map.put(input, :author_limits, %{max_steps: limit}), else: input
      spec = DialoguePlanningService.run_spec_for_profile(profile, attrs, nil, execution)

      expected = %{
        max_steps: if(limit, do: min(limit, steps), else: steps),
        max_tool_calls: tools,
        max_provider_calls: providers,
        max_replans: replans,
        max_pending_artifacts: pending
      }

      expected = if limit, do: Map.put(expected, :author_max_steps, limit), else: expected
      assert spec.run_attrs.budget == expected
    end
  end

  test "正文草稿意图优先于章节计划上下文词" do
    {_spec, routed_run, _route_result} =
      assert_user_message_routes_to(
        %{
          text: "请根据已采纳章节计划生成第02章：矿区追击战：主角在废弃矿区遭遇巡检傀儡。正文草稿，保持为待采纳草稿。",
          workspace_id: "ws-prose-from-plan",
          work_id: "work-prose-from-plan",
          session_id: "session-prose-from-plan",
          turn_id: "turn-prose-from-plan"
        },
        "prose_drafting_with_quality_v1"
      )

    assert routed_run.authority_scope.allowed_tools == ["prose_writing"]
  end

  test "章节大纲规划任务在 AgentRun 内路由到大纲 profile" do
    {_spec, routed_run, _route_result} =
      assert_user_message_routes_to(
        %{
          text: "请基于当前作品规划十二章章节大纲",
          workspace_id: "ws-outline",
          work_id: "work-outline",
          session_id: "session-outline",
          turn_id: "turn-outline"
        },
        PlotOutlineWithContext.profile_ref()
      )

    assert routed_run.authority_scope.allowed_tools == ["plot_outline"]
    assert routed_run.budget.max_steps == 28
    assert routed_run.budget.max_tool_calls == 6
    assert routed_run.budget.max_provider_calls == 33
    assert routed_run.budget.max_pending_artifacts == 1

    assert [
             %{step_id: "assemble_outline_context", kind: :explore},
             %{step_id: "plan_gate_and_generate_outline", kind: :act},
             %{step_id: "confirm_outline_goal", kind: :explore}
           ] = routed_run.plan.steps
  end

  test "角色演化任务在 AgentRun 内路由到角色演化 profile" do
    {_spec, routed_run, _route_result} =
      assert_user_message_routes_to(
        %{
          text: "更新林烬的当前状态：他在这一章右臂重伤了",
          workspace_id: "ws-evolution",
          work_id: "work-evolution",
          session_id: "session-evolution",
          turn_id: "turn-evolution"
        },
        CharacterEvolutionWithContext.profile_ref()
      )

    assert routed_run.authority_scope.allowed_tools == ["character_evolution"]
    assert routed_run.budget.max_steps == 28
    assert routed_run.budget.max_tool_calls == 6
    assert routed_run.budget.max_provider_calls == 33
    assert routed_run.budget.max_pending_artifacts == 1

    assert [
             %{step_id: "assemble_character_evolution_context", kind: :explore},
             %{step_id: "plan_gate_and_generate_character_evolution", kind: :act},
             %{step_id: "confirm_character_evolution_goal", kind: :explore}
           ] = routed_run.plan.steps
  end

  test "世界设定和伏笔任务在 AgentRun 内路由到世界设定 profile" do
    {_spec, routed_run, _route_result} =
      assert_user_message_routes_to(
        %{
          text: "设计一个跨三卷回收的伏笔线索",
          workspace_id: "ws-world",
          work_id: "work-world",
          session_id: "session-world",
          turn_id: "turn-world"
        },
        WorldBuildingWithContext.profile_ref()
      )

    assert routed_run.authority_scope.allowed_tools == ["world_building"]
    assert routed_run.budget.max_steps == 28
    assert routed_run.budget.max_tool_calls == 6
    assert routed_run.budget.max_provider_calls == 33
    assert routed_run.budget.max_pending_artifacts == 1

    assert [
             %{step_id: "mech_context", kind: :explore, artifact_type: nil},
             %{step_id: "mech_world", kind: :act, artifact_type: "foreshadowing_seed"}
           ] = routed_run.plan.steps
  end

  test "无工具问答也先进入 profile routing AgentRun，不保留同步 TurnResult 回退" do
    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "现在写了多少章了，下一章从哪里开始写",
                 workspace_id: "ws-q",
                 work_id: "work-q",
                 session_id: "session-q",
                 turn_id: "turn-q"
               },
               nil,
               fn _prompt -> flunk("planning must not call provider before AgentRun starts") end
             )

    assert spec.run_attrs.profile_ref == "judgment_loop_v1"
    assert spec.run_attrs.authority_scope.allowed_tools == ["judgment"]
    assert spec.run_attrs.parent_turn_ref == "turn-q"
  end

  test "只读操作按能力授权，不因作者说明含否定保存或写入而误拒" do
    narrative = "只核对已有资料，不会保存或写入作品"
    provider = judgment_execution("execute", "work_archive_read", narrative: narrative)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核对已有作品资料，保持内容不变。",
                 workspace_id: "ws-readonly-narrative",
                 work_id: "work-readonly-narrative",
                 session_id: "session-readonly-narrative",
                 turn_id: "turn-readonly-narrative"
               },
               nil,
               provider
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context, judgment} = drive_judgment(spec, run, fn _event -> :ok end)

    assert judgment.provider_call_count == 1
    routed = apply_run_patch(run, judgment.run_patch)
    assert routed.profile_ref == "readonly_batch_context_v1"
    assert routed.authority_scope.production_write == false
  end

  test "空文本被拒绝，不走非 agent 回退" do
    assert DialoguePlanningService.agent_run_candidate?("测试") == true
    assert DialoguePlanningService.agent_run_candidate?("") == false
    assert DialoguePlanningService.plan_agent_run(%{text: ""}) == {:error, :empty_text}
  end

  # 判断循环（ADR-0025 CP1）：机械准备（0 调用）→ 判断①单调用（1 调用）→
  # execute/plan 切换到能力 profile（等价旧路由语义）。
  defp assert_user_message_routes_to(input, expected_profile_ref) do
    capability = capability_for_profile_ref(expected_profile_ref)
    opts = if capability == "world_building", do: [artifact_type: "foreshadowing_seed"], else: []
    provider_execution = judgment_execution("execute", capability, opts)

    assert {:ok, spec} = DialoguePlanningService.plan_agent_run(input, nil, provider_execution)
    assert spec.run_attrs.profile_ref == "judgment_loop_v1"
    assert is_function(spec.next_step_planner, 3)
    refute Map.has_key?(spec, :steps)

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end
    {_context_result, judgment_result} = drive_judgment(spec, run, sink)

    assert judgment_result.provider_call_count == 1

    routed_run = apply_run_patch(run, judgment_result.run_patch)
    assert routed_run.profile_ref == expected_profile_ref
    assert routed_run.authority_scope.profile_selection.profile_ref == expected_profile_ref
    assert routed_run.authority_scope.profile_selection.source == "judgment_loop"
    assert "model_profile_selected" in routed_run.authority_scope.profile_selection.reason_codes

    {spec, routed_run, judgment_result}
  end

  defp capability_for_profile_ref("character_design_with_context_v1"), do: "character_design"
  defp capability_for_profile_ref("prose_drafting_with_quality_v1"), do: "prose_writing"
  defp capability_for_profile_ref("plot_outline_with_context_v1"), do: "plot_outline"

  defp capability_for_profile_ref("character_evolution_with_context_v1"),
    do: "character_evolution"

  defp capability_for_profile_ref("world_building_with_context_v1"), do: "world_building"

  # 判断①替身：正文按实际来源绑定；ask_author 仅在 question 中提供原文。
  defp judgment_execution(action, capability, opts) do
    narrative = Keyword.get(opts, :narrative, "这是一个明确的创作动作，准备生成待采纳候选。")
    on_prompt = Keyword.get(opts, :on_prompt, fn _ -> :ok end)
    goal = Keyword.get(opts, :dialogue_goal, "推进作者本轮创作目标")

    {content, calls} =
      cond do
        opts[:frame_type] == "capability_gap" ->
          {narrative,
           [
             %{
               name: "report_capability_gap",
               arguments: %{
                 dialogue_goal: goal,
                 missing_effect: narrative
               }
             }
           ]}

        action == "reply" and opts[:candidate_directions] not in [nil, []] ->
          {narrative,
           [
             %{
               name: "propose_creative_directions",
               arguments: %{
                 candidate_directions: opts[:candidate_directions]
               }
             }
           ]}

        action == "reply" ->
          {narrative, []}

        action == "await_author" ->
          {"", [%{name: "ask_author", arguments: %{question: narrative, options: []}}]}

        true ->
          {narrative,
           [
             %{
               name: "judgment_decision",
               arguments:
                 %{
                   action: action,
                   capability: capability,
                   dialogue_goal: goal
                 }
                 |> Map.merge(Map.new(Keyword.take(opts, [:artifact_type])))
                 |> then(fn args ->
                   if capability == "prose_writing" and action == "execute",
                     do: Map.put(args, :authoring_intent, Keyword.get(opts, :authoring_intent)),
                     else: args
                 end)
             }
           ]}
      end

    %Execution{
      result_fn: fn prompt ->
        on_prompt.(prompt)

        {:ok,
         %{
           content: content,
           tool_calls: calls,
           provider_output: %ProviderOutput{
             provider_run_ref: Fixtures.unique_provider_call_id("prun-judgment"),
             provider_call_ref: Fixtures.unique_provider_call_id("pcall-judgment"),
             status: :ok,
             content: %{text: content, tool_calls: calls}
           }
         }}
      end
    }
  end

  defp apply_run_patch(run, patch) do
    %{
      run
      | profile_ref: Map.get(patch, :profile_ref) || run.profile_ref,
        authority_scope: Map.get(patch, :authority_scope) || run.authority_scope,
        plan: Map.get(patch, :plan) || run.plan,
        plan_ref: Map.get(patch, :plan_ref) || run.plan_ref,
        plan_version: Map.get(patch, :plan_version) || run.plan_version,
        budget:
          if(patch[:budget_profile],
            do:
              NovelApplication.AgentRunBudget.restrict_for_profile(
                run.budget,
                patch.budget_profile
              ),
            else: run.budget
          )
    }
  end
end

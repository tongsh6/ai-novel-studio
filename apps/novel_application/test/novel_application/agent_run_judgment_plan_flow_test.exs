defmodule NovelApplication.AgentRunJudgmentPlanFlowTest do
  @moduledoc """
  主 Agent 的按需计划、真实读取、修订和独立交付。正文用例同时验证已有内容、
  最新卷章材料与作者采纳边界。外部桌面证据由 b71-authoring-planning 承接。
  """
  use NovelPersistence.DataCase, async: false
  alias NovelCommon.RequestIR

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Test.Provider.SliceVerify
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelFoundation.Enums.AdoptionStatus

  @budget_author_text "设计角色、大纲和正文改写计划，测试预算余量不足"

  test "D5 桌面替身读取一次，等待实际授权后交付大纲和试写候选，仍留角色步骤" do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "预算验收起点"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()

    provider = %Execution{
      result_fn: fn ir ->
        assert {:ok, response} = SliceVerify.complete(nil, nil, ir, %{})
        ref = TestAgenticLoopFixtures.unique_provider_call_id("pc-budget")

        {:ok,
         TestAgenticLoopFixtures.judgment_response(response.content, response.tool_calls, ref)}
      end
    }

    input = %{
      text: @budget_author_text,
      work_id: work.id,
      workspace_id: work.id,
      session_id: session.id,
      turn_id: "budget-input",
      author_limits: %{max_steps: 1},
      quality_provider_execution: provider,
      ledger_reader: &NovelPersistence.LedgerRepository.list_all/1,
      character_reader: &NovelPersistence.WorkArchiveRepo.characters/1,
      written_progress_reader: &NovelPersistence.LedgerRepository.written_progress/1,
      planning_mission_reader: &NovelPersistence.PlanningMissionRepo.get_mission/1,
      planning_mission_writer: &NovelPersistence.PlanningMissionRepo.put_tentative/2,
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               provider
             )

    attrs =
      NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    assert {:ok, run} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run)

    first_events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    assert {:ok, first} = AgentRunService.state(run)
    assert first.run.profile_ref == "judgment_loop_v1"
    assert first.run.consumed_budget.execution_steps == 1
    assert first.run.consumed_budget.tool_calls == 1
    assert first.run.pending_artifact_refs == []

    assert Enum.map(first.final_turn_result.plan_step_selection, & &1.step_ref) ==
             ~w(plot_outline prose_writing character_evolution)

    assert Enum.count(first_events, fn {kind, _} -> kind == :plan_drafted end) == 1

    assert {:ok, grant} =
             TestAgenticLoopFixtures.continue_budget(
               first.run,
               {:selected_steps, ~w(plot_outline prose_writing)}
             )

    assert grant.selected_step_refs == ~w(plot_outline prose_writing)

    selected_events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    assert {:ok, second} = AgentRunService.state(run)
    assert second.run.profile_ref == "judgment_loop_v1"
    assert second.run.consumed_budget.execution_steps == 3
    assert second.run.consumed_budget.tool_calls == 3
    assert length(second.run.pending_artifact_refs) == 2

    assert [:outline_draft, :prose_fragment] ==
             for(
               {:artifact_created, e} <- selected_events,
               p <- e.payload.turn_result.adoption_state.pending,
               do: p.artifact_type
             )

    assert Enum.map(second.final_turn_result.plan_step_selection, & &1.step_ref) == [
             "character_evolution"
           ]

    assert {:ok, ir} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               second.stage_state.judgment_transcript
             )

    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert %{status: :awaiting_author, plan_version: 1} = second.run
    assert_budget_checkpoint_sources(selected_events, second.final_turn_result, work.id)
  end

  defp assert_budget_checkpoint_sources(events, checkpoint, work) do
    inbox = NovelPersistence.WorkSessionRepo.adoption_inbox(work).pending_adoptions

    for {:artifact_created, e} <- events do
      child = e.payload.turn_result
      [original] = child.adoption_state.pending
      ref = original.artifact_id
      assert [entry] = Enum.filter(checkpoint.adoption_state.pending, &(&1.artifact_id == ref))
      assert [persisted] = Enum.filter(inbox, &(&1["artifact_id"] == ref))

      for type <- ~w(accept discard edit_then_accept) do
        assert [offer] =
                 Enum.filter(
                   child.available_actions,
                   &(&1.target_ref == ref and &1.action_type == type)
                 )

        assert [copy] =
                 Enum.filter(
                   checkpoint.available_actions,
                   &(&1.target_ref == ref and &1.action_type == type)
                 )

        assert copy == offer
      end

      assert entry.source_turn_ref == child.turn_id
      assert persisted["source_turn_ref"] == child.turn_id
      assert persisted["source_tool_result_ref"] == original.source_tool_result_ref
    end
  end

  test "D4-2 主 Agent 混合计划修订、读取与两次独立候选交付在同一运行收束" do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "同一主 Agent 的混合创作"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)
    text = "先查看已有角色，按实际材料调整方案，设计一个新角色和一条与他相关的叙事风格规则，只交付待审候选。"

    read =
      Map.put(
        plan_step("read", "archive_read", "explore", "读取已有角色"),
        "exploration_query",
        "characters"
      )

    role = plan_step("role", "character_design", "act", "设计一个角色")

    world =
      Map.put(
        plan_step("world", "world_building", "act", "设计相关风格候选"),
        "artifact_type",
        "style_rule_seed"
      )

    execution = %Execution{
      result_fn: fn request ->
        index = Agent.get_and_update(calls, &{&1, &1 + 1})
        send(parent, {:main_mixed_request, index, request})
        response = main_mixed_response(index, [read, role], [read, role, world])

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           response.content,
           response.tool_calls,
           TestAgenticLoopFixtures.unique_provider_call_id("pc-main-mixed")
         )}
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-main-mixed-plan",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:main_mixed_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store,
               next_step_planner: spec.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    requests =
      for index <- 0..5 do
        assert_receive {:main_mixed_request, ^index, request}, 5_000
        request
      end

    assert_main_mixed_requests!(requests, run_id, text)
    assert_receive {:main_mixed_event, :plan_drafted, draft}, 5_000
    assert_receive {:main_mixed_event, :plan_revised, revised}, 5_000
    assert draft.payload.plan_ref == revised.payload.plan_ref
    assert revised.payload.plan_version == draft.payload.plan_version + 1
    assert_receive {:main_mixed_event, :run_completed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.provider_calls == 6
    assert state.run.consumed_budget.tool_calls == 3
    assert state.run.consumed_budget.replans == 1
    assert length(state.run.pending_artifact_refs) == 2
    assert state.final_turn_result.assistant_message.text == "两个候选均已交付，等待作者审阅。"
    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)

    assert Enum.sort(Enum.map(restored.pending_adoptions, & &1.artifact_id)) ==
             Enum.sort(state.run.pending_artifact_refs)

    assert Enum.all?(restored.pending_adoptions, &(&1.adoption_status == "TENTATIVE"))

    assert Enum.sort(Enum.map(restored.pending_adoptions, &to_string(&1.artifact_type))) == [
             "character_seed",
             "style_rule_seed"
           ]

    assert_main_delivery_boundaries!(state, run_id, read, role, world)

    assert NovelPersistence.WorkArchiveRepo.characters(work.id) == []

    assert {:ok, ir} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               state.stage_state.judgment_transcript
             )

    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    refute_receive {:main_mixed_request, _, _}, 20
  end

  defp assert_main_delivery_boundaries!(state, run_id, read, role, world) do
    alias NovelApplication.AgenticPlanDraftPlanner, as: Planner
    alias NovelApplication.AgentObservationAssembler, as: Delivery

    run = state.run
    observations = state.observations
    deliveries = Delivery.current_deliveries(run, observations)
    assert length(deliveries) == 2
    refute Delivery.incomplete_plan_delivery?(run, observations)
    assert Delivery.incomplete_plan_delivery?(run, [])

    assert {:error, :plan_step_ref_invalid} =
             Delivery.candidate_plan_ref(
               run,
               observations,
               "character_design",
               "character_seed",
               "role"
             )

    assert {:error, :plan_step_ref_invalid} =
             Delivery.candidate_plan_ref(
               run,
               observations,
               "world_building",
               "style_rule_seed",
               "unknown-step"
             )

    assert :ok = Delivery.validate_delivered_plan_revision(run, run.plan, observations)
    changed = %{run.plan | steps: Enum.reject(run.plan.steps, &(&1.step_id == "role"))}

    assert {:error, :completed_plan_delivery_changed} =
             Delivery.validate_delivered_plan_revision(run, changed, observations)

    records = NovelPersistence.AgentRunLog.list_steps(run_id)
    persisted = Enum.flat_map(records, &(get_in(&1.observation || %{}, ["items"]) || []))
    persisted_deliveries = for %{"main_delivery" => receipt} <- persisted, do: receipt

    assert Enum.sort(Enum.map(persisted_deliveries, & &1["tool_result_ref"])) ==
             Enum.sort(Enum.map(deliveries, & &1["tool_result_ref"]))

    next_goal = %{run | goal: %{run.goal | version: run.goal.version + 1}}
    assert Planner.current_goal_plan(next_goal) == nil
    assert Delivery.current_deliveries(next_goal, observations) == []

    assert {:error, :plan_step_ref_invalid} =
             Delivery.candidate_plan_ref(
               next_goal,
               observations,
               "character_design",
               "character_seed",
               "role"
             )

    response = main_mixed_response(0, [read, role, world], [])

    result =
      TestAgenticLoopFixtures.judgment_response(
        response.content,
        response.tool_calls,
        TestAgenticLoopFixtures.unique_provider_call_id("pc-main-new-goal")
      )

    assert {:ok, new_plan, _} = Planner.plan_from_result(next_goal, result)
    assert new_plan.goal_version == next_goal.goal.version
    assert new_plan.version == run.plan_version + 1
  end

  defp main_mixed_response(0, initial, _revised),
    do: TestAgenticLoopFixtures.plan_tool_call_result("先核对已有角色，再创作。", initial)

  defp main_mixed_response(1, _initial, _revised),
    do: %{
      content: "",
      tool_calls:
        TestAgenticLoopFixtures.native_tool_calls(
          "judgment_decision",
          %{action: "explore", explore_request: %{tool: "archive_read", query: "characters"}}
        )
    }

  defp main_mixed_response(2, _initial, revised),
    do:
      TestAgenticLoopFixtures.plan_tool_call_result("核对后增加相关世界设定。", revised,
        tool_name: "agent_plan_revision",
        reason_codes: ["agent_plan_revised"]
      )

  defp main_mixed_response(3, _initial, _revised),
    do: %{
      content: "",
      tool_calls:
        TestAgenticLoopFixtures.native_tool_calls(
          "character_design",
          %{
            items: [
              %{
                item_id: "mixed-role",
                title: "林舟",
                body: "追寻沉没城的地图师。",
                narrative_role: "PROTAGONIST"
              }
            ]
          }
        )
    }

  defp main_mixed_response(4, _initial, _revised),
    do: %{
      content: "",
      tool_calls:
        TestAgenticLoopFixtures.native_tool_calls(
          "world_building",
          %{
            artifact_type: "style_rule_seed",
            items: [%{item_id: "mixed-world", title: "沉没城", body: "潮水退去时显现旧城航路。"}]
          }
        )
    }

  defp main_mixed_response(5, _initial, _revised),
    do: %{content: "两个候选均已交付，等待作者审阅。", tool_calls: []}

  defp assert_main_mixed_requests!(
         [first, reading, revision, role, world, final] = requests,
         run_id,
         text
       ) do
    for request <- requests do
      assert request.system == first.system
      assert request.run.run_id == run_id
      assert request.run.profile_ref == "judgment_loop_v1"
      assert NovelTest.TestProviderPrompt.author_text(request) == text
    end

    assert RequestIR.visible_observations(reading) == []
    assert [observation] = RequestIR.visible_observations(revision)
    assert observation.content["tool"] == "archive_read"
    assert "agent_plan_revision" in Enum.map(revision.tools, & &1.name)

    assert get_in(NovelTest.TestProviderPrompt.scope_content(role), [
             "operation",
             "current_plan",
             "plan_version"
           ]) == 2

    assert "character_design" in Enum.map(role.tools, & &1.name)
    assert "world_building" in Enum.map(world.tools, & &1.name)
    assert "judgment_decision" in Enum.map(final.tools, & &1.name)

    world_operation = NovelTest.TestProviderPrompt.scope_content(world)["operation"]
    final_operation = NovelTest.TestProviderPrompt.scope_content(final)["operation"]

    assert [%{"tool_name" => "character_design", "plan_step_ref" => "role"} = role_delivery] =
             world_operation["delivered_candidates"]

    assert [
             ^role_delivery,
             %{"tool_name" => "world_building", "plan_step_ref" => "world"} = world_delivery
           ] =
             final_operation["delivered_candidates"]

    assert role_delivery["turn_ref"] != world_delivery["turn_ref"]
    assert role_delivery["artifact_refs"] != world_delivery["artifact_refs"]
    assert Enum.all?(final_operation["current_plan"]["steps"], &(&1["status"] == "done"))

    refute Enum.any?(
             requests,
             &Enum.any?(&1.tools, fn tool -> tool.name == "submit_tentative_artifact" end)
           )

    for request <- [world, final] do
      assert {:ok, []} = RequestIR.pending_call_ids(request)
    end
  end

  test "旧任务的计划耗尽标记不能改写当前问题回复的单产物目标" do
    previous = System.get_env("SLICE_VERIFY_PLAN_EXHAUST")
    System.put_env("SLICE_VERIFY_PLAN_EXHAUST", "1")

    on_exit(fn ->
      if previous,
        do: System.put_env("SLICE_VERIFY_PLAN_EXHAUST", previous),
        else: System.delete_env("SLICE_VERIFY_PLAN_EXHAUST")
    end)

    author_text =
      "确认第一卷；当前还没有章节，请先为第一卷生成12章的待采纳章节计划，供后续结构维护使用，暂不采纳。"

    prompt =
      NovelTest.TestRequestIR.ir(
        [
          NovelTest.TestRequestIR.base("另一个任务仍在等待：先核对正文再调整大纲，UA01PLANEXHAUST-older-run。"),
          NovelTest.TestRequestIR.scope(%{
            operation: %{available_operations: ["plot_outline"]}
          }),
          NovelTest.TestRequestIR.author(author_text)
        ],
        system: RequestIR.system_envelope(instructions: "本次你承担创作判断器的角色。"),
        tools: NovelApplication.JudgmentToolContract.tools(:judgment)
      )

    assert {:ok, result} = SliceVerify.complete(nil, nil, prompt, %{})
    assert [%{"name" => "judgment_decision", "arguments" => args}] = result.tool_calls
    assert args["action"] == "execute"
    assert args["capability"] == "plot_outline"

    own_prompt =
      NovelTest.TestRequestIR.put_message_text(
        prompt,
        2,
        author_text <> "UA01PLANEXHAUST-current-run"
      )

    assert {:ok, own} = SliceVerify.complete(nil, nil, own_prompt, %{})

    assert [%{"name" => "agent_plan_draft", "arguments" => own_args}] = own.tool_calls
    assert own_args.plan.steps != []
    assert own.content == ""
  end

  test "B31 原生前提原话经真实只读计划取证后诚实停等，不重复读取或声称已产出" do
    previous = System.get_env("SLICE_VERIFY_PLAN_EXHAUST")
    System.put_env("SLICE_VERIFY_PLAN_EXHAUST", "1")

    on_exit(fn ->
      if previous,
        do: System.put_env("SLICE_VERIFY_PLAN_EXHAUST", previous),
        else: System.delete_env("SLICE_VERIFY_PLAN_EXHAUST")
    end)

    parent = self()
    suffix = System.unique_integer([:positive])
    work_id = Ecto.UUID.generate()

    execution = %Execution{
      result_fn: fn prompt ->
        ref = "b31-plan-call-#{System.unique_integer([:positive])}"
        assert {:ok, result} = SliceVerify.complete(nil, nil, prompt, %{})

        output = %ProviderOutput{
          provider_run_ref: ref,
          provider_call_ref: ref,
          status: :ok,
          content: %{text: result.content, tool_calls: result.tool_calls}
        }

        {:ok, result |> Map.from_struct() |> Map.put(:provider_output, output)}
      end
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "先读完第01章正文，再调整章节大纲，最后更新主角当前状态，UA01PLANEXHAUST-T3-1f6aa2bb",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-b31-plan-#{suffix}",
                 turn_id: "turn-b31-plan-#{suffix}",
                 chapter_prose_reader:
                   NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _, _ -> "" end),
                 chapter_summary_reader: %{},
                 character_reader: fn _ -> [] end
               },
               nil,
               execution
             )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:b31_plan_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               next_step_planner: spec.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:b31_plan_event, :awaiting_author, awaiting}, 3_000
    assert "model_question" in awaiting.reason_codes
    assert awaiting.summary =~ "尚未生成大纲或角色状态修改候选"
    assert awaiting.summary =~ "请确认"
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.status == :awaiting_author
    assert state.run.goal.version == 1
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.provider_calls == 3
    assert state.run.consumed_budget.replans == 0

    assert Enum.map(state.stage_state.judgment_explorations, & &1.tool) ==
             ["prose_search", "chapter_read"]

    transcript = state.stage_state.judgment_transcript
    assert transcript.run.run_id == run_id

    calls =
      for message <- transcript.messages,
          block <- message.blocks,
          block.type == "tool_call",
          do: block.name

    assert calls == ["agent_plan_draft", "judgment_decision", "judgment_decision", "ask_author"]
    assert {:ok, ir} = NovelApplication.AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    refute_receive {:b31_plan_event, :run_failed, _}
  end

  for {mode, revision_count, total} <- [
        {"同批计划", 0, 5},
        {"另行起草计划", 0, 5},
        {"先核对再补齐计划", 1, 6}
      ] do
    test "#{mode} 从真实判断入口进入同一计划运行，按实际调用计数并保留待采纳边界" do
      parent = self()
      suffix = System.unique_integer([:positive])
      {:ok, work} = NovelApplication.WorkService.create(%{"title" => "计划模式 #{suffix}"})
      {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

      execution = %Execution{
        result_fn: fn prompt ->
          ref = "plan-call-#{System.unique_integer([:positive])}"
          {:ok, result} = SliceVerify.complete(nil, nil, prompt, %{})
          send(parent, {:plan_request, prompt, ref, result.tool_calls})

          output = %ProviderOutput{
            provider_run_ref: ref,
            provider_call_ref: ref,
            status: :ok,
            content: %{text: result.content, tool_calls: result.tool_calls}
          }

          {:ok, result |> Map.from_struct() |> Map.put(:provider_output, output)}
        end
      }

      assert {:ok, spec} =
               DialoguePlanningService.plan_agent_run(
                 %{
                   text: "请按#{unquote(mode)}设计一个角色，再设计相关世界设定。",
                   workspace_id: work.id,
                   work_id: work.id,
                   session_id: session.id,
                   turn_id: "turn-plan-#{suffix}",
                   interaction_store: &NovelPersistence.InteractionLifecycle.call/2
                 },
                 NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
                 execution
               )

      assert {:ok, run_id} =
               AgentRunService.start_bounded(
                 NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                   send(parent, {:plan_event, event.event_type, event})
                 end),
                 interaction_input: spec.interaction_input,
                 next_step_planner: spec.next_step_planner
               )

      _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

      # 根因是 cold test-env 首跑缺 sandbox 共享所有权（见上），已修；等待保留 5s 防御高负载，
      # 断言语义不变（仍要求 plan_drafted 到达）。
      assert_receive {:plan_event, :plan_drafted, event}, 5_000
      assert_receive {:plan_event, :run_completed, _}, 3_000
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.profile_ref == "judgment_loop_v1"
      assert state.run.status == :completed

      assert {:ok, ir} =
               NovelApplication.AuthoringTranscript.to_request_ir(
                 state.stage_state.judgment_transcript
               )

      assert {:ok, []} = RequestIR.pending_call_ids(ir)
      assert length(state.run.pending_artifact_refs) >= 2
      assert state.run.consumed_budget.tool_calls == 3
      assert state.run.consumed_budget.provider_calls == unquote(total)
      assert state.run.consumed_budget.replans == unquote(revision_count)

      requests =
        Enum.map(1..unquote(total), fn _ ->
          assert_receive {:plan_request, prompt, ref, calls}, 100
          {prompt, ref, calls}
        end)

      {first, judgment_ref, _} = hd(requests)

      assert Enum.all?(requests, fn {request, _, _} ->
               request.system == first.system and request.run.run_id == run_id and
                 request.run.profile_ref == "judgment_loop_v1"
             end)

      names =
        Enum.flat_map(requests, fn {_, _, calls} ->
          Enum.map(calls || [], &Map.get(&1, :name, Map.get(&1, "name")))
        end)

      assert names ==
               ["agent_plan_draft", "judgment_decision"] ++
                 List.duplicate("agent_plan_revision", unquote(revision_count)) ++
                 ["character_design", "world_building"]

      assert event.payload.plan_steps != []
      assert event.payload.author_narrative_source.provider_call_ref == judgment_ref

      refute_receive {:plan_request, _, _, _}, 30
    end
  end

  test "shared execution conversion preserves risk, exact parameters and permission across restoration" do
    alias NovelApplication.AgenticNextStepPlanner
    alias NovelDomain.{AgentNextStepDecision, MicroPlan}

    ref = "chapter:11111111-1111-4111-8111-111111111111"

    step = %{
      "authoring_intent" => "rewrite",
      "target_chapter" => "海港",
      "target_chapter_ref" => ref,
      "requested_chapter_raw" => "第二章",
      "target_word_count" => 900,
      "risk_hint" => "high"
    }

    assert {:ok, decision} =
             AgentNextStepDecision.new(
               Map.merge(AgentNextStepDecision.execution_parameters(step), %{
                 decision_id: "decision-jp03",
                 run_ref: "run-jp03",
                 sequence: 2,
                 decision_type: :execute_step,
                 summary: "改写第二章",
                 target_tool_ref: "prose_writing",
                 write_intent: :tentative,
                 risk_hint: :high
               })
             )

    expected = %{
      authoring_intent: :rewrite,
      target_chapter: "海港",
      target_chapter_ref: ref,
      requested_chapter_raw: "第二章",
      target_word_count: 900
    }

    assert AgentNextStepDecision.execution_parameters(decision) == expected
    assert decision.risk_hint == :high

    frame = %{turn_id: "actual-step-turn", frame_id: "actual-step-frame"}
    run = %{run_id: "run-jp03", profile_ref: "judgment_loop_v1"}
    assert {:ok, plan} = AgenticNextStepPlanner.micro_plan(run, 2, decision, frame)
    assert plan.turn_id == frame.turn_id
    assert plan.frame_ref == frame.frame_id
    assert MicroPlan.high_risk?(plan)
    assert plan.required_capabilities == ["prose_writing"]

    restored = MicroPlan.from_map(Jason.decode!(Jason.encode!(Map.from_struct(plan))))
    assert [action] = restored.proposed_actions
    assert action.risk_hint == :high
    assert AgentNextStepDecision.execution_parameters(action) == expected

    assert {:error, {:tool_not_allowed_by_profile, "prose_writing"}} =
             AgenticNextStepPlanner.micro_plan(
               %{run | profile_ref: "fact_inventory_v1"},
               2,
               decision,
               frame
             )

    assert {:error, {:tool_not_allowed_by_profile, "prose_writing"}} =
             AgenticNextStepPlanner.micro_plan(
               %{run | profile_ref: "unknown-profile"},
               2,
               decision,
               frame
             )

    assert {:error, :execution_decision_required} =
             AgenticNextStepPlanner.micro_plan(
               run,
               2,
               %{decision | decision_type: :goal_satisfied},
               frame
             )
  end

  test "S2 actual Writer distinguishes accepted draft revisions, exact tail coverage and missing baseline" do
    alias NovelApplication.TurnExecutionService

    alias NovelDomain.{
      AssemblyPolicy,
      DialogueContext,
      DialogueFrame,
      MicroPlan
    }

    alias NovelPersistence.{ReadingProjectionRepo, Repo, WorkspaceContext}
    alias NovelPersistence.Schemas.{Chapter, Draft, Scene}

    target = seed_prose_target("正文版本资格")
    first = Repo.get_by!(Draft, work_id: target.work_id)
    early = String.duplicate("早", 2100)
    first |> Ecto.Changeset.change(content: early) |> Repo.update!()
    chapter_id = String.replace_prefix(target.ref, "chapter:", "")
    chapter = Repo.get!(Chapter, chapter_id)

    scene =
      Repo.insert!(%Scene{work_id: target.work_id, chapter_id: chapter_id, title: "末场", seq: 2})

    tail = String.duplicate("后", 2000)

    late =
      Repo.insert!(%Draft{
        work_id: target.work_id,
        scene_id: scene.id,
        content: tail,
        revision: 1,
        status: "ACCEPTED"
      })

    ledger_attrs = %{
      work_id: target.work_id,
      ledger: "arc",
      subject_kind: "character",
      subject_ref: "character:ledger-fixture",
      subject_label: "实际账面角色",
      status: "STALLED",
      payload: %{"last_seen_seq" => 1},
      source_refs: ["draft:#{first.id}"]
    }

    assert {:ok, ledger} = NovelPersistence.LedgerRepository.upsert(ledger_attrs)

    parent = self()

    execute = fn reader ->
      turn_id = TestAgenticLoopFixtures.unique_provider_call_id("s2-prose-material")

      frame = %DialogueFrame{
        schema_version: "3.0-draft",
        frame_id: "frame-#{turn_id}",
        turn_id: turn_id,
        workspace_id: target.work_id,
        primary: true,
        frame_type: :execution_candidate,
        source_refs: %{},
        dialogue_goal: %{summary: "接着本章写"},
        tool_need: %{needs_tool: true, reason_code: :tool_needed},
        execution_readiness: :ready,
        author_visible_draft: %{message: "继续正文"},
        evidence_summary: %{},
        uncertainty: []
      }

      plan = %MicroPlan{
        plan_id: "plan-#{turn_id}",
        turn_id: turn_id,
        frame_ref: frame.frame_id,
        plan_goal: %{summary: "续写"},
        risk_hint: :low,
        proposed_actions: [
          %{
            action_id: "act-#{turn_id}",
            action_type: :capability_invocation,
            summary: "续写目标章",
            target_ref: "prose_writing",
            target_chapter_ref: target.ref,
            authoring_intent: :continuation,
            target_word_count: 900,
            write_intent: :tentative,
            risk_hint: :low
          }
        ]
      }

      context = %DialogueContext{
        work_id: target.work_id,
        assembly_policy: AssemblyPolicy.for_tier(:floor),
        structured_chapters: [
          %{id: chapter.id, title: chapter.title, seq: chapter.seq, has_prose: true}
        ]
      }

      provider = %Execution{
        result_fn: fn request ->
          send(parent, {:actual_versioned_writer, request})

          {:ok,
           TestAgenticLoopFixtures.native_artifact_result(
             [%{item_id: "s2-actual", title: "续写", body: "新段落。", rationale: nil}],
             provider_call_id: TestAgenticLoopFixtures.unique_provider_call_id("pc-s2-versioned"),
             call_id: "call-#{turn_id}"
           )}
        end
      }

      TurnExecutionService.execute(%{
        frame: frame,
        plan: plan,
        context: context,
        author_input: %{text: "接着本章写", turn_id: turn_id},
        provider_execution: provider,
        chapter_index_reader: WorkspaceContext.chapter_index_reader(),
        chapter_prose_reader: reader,
        ledger_reader: &NovelPersistence.LedgerRepository.list_all/1
      })
    end

    {result, _, _} = execute.(&ReadingProjectionRepo.accepted_chapter_material/2)
    assert result.tool_result.status == :succeeded
    assert_receive {:actual_versioned_writer, old}
    scope = NovelTest.TestProviderPrompt.scope_content(old)
    coverage = scope["coverage"]["prior_prose"]
    assert coverage["status"] == "partial"
    assert coverage["total"] == 4102
    assert coverage["returned"] == 2000
    assert coverage["offset"] == 2102
    assert coverage["versions"] == %{"draft:#{late.id}" => 1}

    assert coverage["source_hash"] ==
             NovelDomain.ProseFormatting.source_hash(early <> "\n\n" <> tail)

    assert scope["operation"]["context_text"] =~ tail
    refute scope["operation"]["context_text"] =~ String.duplicate("早", 5)

    [old_material] =
      Enum.filter(scope["authoring_task"]["materials"], &(&1["kind"] == "prior_prose"))

    assert old_material["complete?"] == false

    [old_progress] =
      Enum.filter(scope["authoring_task"]["materials"], &(&1["kind"] == "progress_state"))

    assert scope["coverage"]["progress_state"]["versions"] == %{
             "ledger:arc:character:ledger-fixture" => ledger.revision
           }

    assert scope["operation"]["progress_state"] =~ "实际账面角色"
    assert {:ok, updated_ledger} = NovelPersistence.LedgerRepository.upsert(ledger_attrs)
    assert updated_ledger.id == ledger.id
    assert updated_ledger.revision == ledger.revision + 1

    new =
      Repo.insert!(%Draft{
        work_id: target.work_id,
        scene_id: scene.id,
        content: tail,
        revision: 2,
        status: "ACCEPTED"
      })

    {result, _, _} = execute.(&ReadingProjectionRepo.accepted_chapter_material/2)
    assert result.tool_result.status == :succeeded
    assert_receive {:actual_versioned_writer, fresh}
    fresh_scope = NovelTest.TestProviderPrompt.scope_content(fresh)
    assert fresh_scope["coverage"]["prior_prose"]["versions"] == %{"draft:#{new.id}" => 2}
    assert fresh_scope["coverage"]["prior_prose"]["source_hash"] == coverage["source_hash"]

    [fresh_material] =
      Enum.filter(fresh_scope["authoring_task"]["materials"], &(&1["kind"] == "prior_prose"))

    refute old_material["ref"] == fresh_material["ref"]

    [fresh_progress] =
      Enum.filter(fresh_scope["authoring_task"]["materials"], &(&1["kind"] == "progress_state"))

    assert fresh_scope["coverage"]["progress_state"]["versions"] == %{
             "ledger:arc:character:ledger-fixture" => updated_ledger.revision
           }

    assert fresh_scope["operation"]["progress_state"] == scope["operation"]["progress_state"]
    refute old_progress["ref"] == fresh_progress["ref"]

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = RequestIR.Projection.project(fresh, wire)
      assert Jason.encode!(body) =~ "draft:#{new.id}"
      refute Jason.encode!(body) =~ "draft:#{late.id}"
    end

    for {reader, code} <- [
          {fn _, _ -> {:error, :not_found} end, "prior_prose_unavailable"},
          {fn _, _ -> raise "read failed" end, "prior_prose_unavailable"},
          {fn _, ref -> TestAgenticLoopFixtures.prose_material("foreign-work", ref, tail) end,
           "prior_prose_unavailable"},
          {fn work, ref -> TestAgenticLoopFixtures.prose_material(work, ref, "") end,
           "prior_prose_stale"},
          {nil, "prior_prose_not_read"}
        ] do
      {blocked, trace, _} = execute.(reader)
      assert blocked.trace_summary.no_tool_reason == code
      assert trace.no_tool_reason == code
      assert blocked.assistant_message.text =~ "没有生成候选"
      refute Map.has_key?(blocked, :adoption_state)
      refute_received {:actual_versioned_writer, _}
    end
  end

  @tag :jp03_native_prose
  @tag :s4_k09
  test "主 Agent 续写同名章：未见末页拒收，作者修改后按当前卷章材料交付与采纳" do
    alias NovelApplication.TestChapterReadFixtures, as: Chapters

    alias NovelPersistence.{
      AdoptionRepository,
      ReadingProjectionRepo,
      Repo,
      WorkSessionRepo,
      WorkspaceContext
    }

    alias NovelPersistence.Schemas.{Chapter, Volume}
    parent = self()
    head = String.duplicate("浪", 6000)
    tail = "第二卷末页独有的铜哨。"
    {work, other_id} = Chapters.seed_work_with_chapter("海港", "第一卷的船仍在港口。")

    {^work, id} =
      Chapters.seed_work_with_chapter("海港", head <> tail,
        work_id: work,
        seq: 2,
        new_volume: true,
        plan_direction: %{"plot_progress" => "先找旧航线"}
      )

    chapter = Repo.get!(Chapter, id)
    volume = Repo.get!(Volume, chapter.volume_id)
    blueprint = %{"goal_conflict" => "核对旧海图", "status" => "CONFIRMED"}
    volume = volume |> Ecto.Changeset.change(seq: 2, blueprint: blueprint) |> Repo.update!()
    ref = "chapter:#{id}"
    text = "第一卷同名章只作参考。续写第二卷《海港》约900字，接住最后一句。"

    update = fn ->
      chapter
      |> Ecto.Changeset.change(plan_direction: %{"plot_progress" => "追上红色渡船"})
      |> Repo.update!()

      volume
      |> Ecto.Changeset.change(blueprint: %{blueprint | "goal_conflict" => "取回新版海图"})
      |> Repo.update!()
    end

    calls = :counters.new(1, [])

    provider = %Execution{
      result_fn: fn req ->
        :counters.add(calls, 1, 1)
        n = :counters.get(calls, 1)
        send(parent, {:jp03_native, n, req})

        pages =
          Enum.filter(RequestIR.usable_observations(req), &(&1.coverage["chapter_ref"] == ref))

        claim = Enum.map(pages, & &1.content["observation_ref"])

        {name, args} =
          case n do
            1 ->
              jp03_read(ref, 0)

            2 ->
              jp03_propose(ref, claim)

            3 ->
              update.()
              jp03_read(ref, hd(pages).next_offset)

            4 ->
              jp03_read(ref, 0)

            5 ->
              jp03_propose(ref, claim)
          end

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           "",
           [%{id: "call-jp03-#{n}", name: name, arguments: args}],
           "pc-jp03-native-#{n}"
         )}
      end
    }

    evaluator = %Execution{
      result_fn: fn req ->
        send(parent, {:jp03_quality, req})

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           "",
           TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{findings: []}),
           "pc-review-jp03"
         )}
      end
    }

    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work)

    input = %{
      text: text,
      work_id: work,
      workspace_id: work,
      session_id: session.id,
      turn_id: "author-jp03",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
      quality_provider_execution: evaluator
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               WorkspaceContext.context_fetcher_with_query(),
               provider
             )

    assert {:ok, run} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn e ->
                 send(parent, {:agent_event, e.event_type, e})
               end),
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store,
               next_step_planner: spec.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run)
    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)
    assert {:ok, state} = AgentRunService.state(run)
    assert_receive {:jp03_native, 2, first}
    assert_receive {:jp03_native, 3, correction}
    assert_receive {:jp03_native, 5, final}
    assert_receive {:jp03_quality, review}
    assert first.system == final.system
    assert final.run.profile_ref == "judgment_loop_v1"
    assert NovelTest.TestProviderPrompt.author_text(final) == text
    [old] = RequestIR.usable_observations(first)
    assert old.next_offset == 6000
    assert old.content["summary"] =~ "核对旧海图"
    assert old.content["summary"] =~ "先找旧航线"
    refute old.content["summary"] =~ tail

    assert [%{status: "failed", reason_code: "native_prose_baseline_unavailable"}] =
             for(
               m <- correction.messages,
               b <- m.blocks,
               b.type == "validation_result" and b.call_id == "call-jp03-2",
               do: b
             )

    pages = RequestIR.usable_observations(final)
    assert length(pages) == 2
    assert Enum.all?(pages, &(&1.coverage["chapter_ref"] == ref))

    assert Enum.any?(
             pages,
             &(Map.get(&1.coverage, "prose_range") == %{
                 "start" => 6001,
                 "end" => String.length(head <> tail)
               } and &1.content["summary"] =~ tail)
           )

    assert Enum.any?(
             pages,
             &(&1.content["summary"] =~ "追上红色渡船" and &1.content["summary"] =~ "取回新版海图")
           )

    assert {:error, _} = RequestIR.validate_used_refs(final, [old.content["observation_ref"]])

    assert Enum.any?(
             RequestIR.visible_observations(final),
             &(&1.content["observation_ref"] == old.content["observation_ref"])
           )

    result = state.final_turn_result

    assert [
             %{
               arguments: %{
                 "target_word_count" => 900,
                 "target_chapter_ref" => ^ref,
                 "authoring_intent" => "continuation"
               }
             }
           ] =
             for(
               m <- state.stage_state.judgment_transcript.messages,
               m[:provider_call_ref] == "pc-jp03-native-5",
               b <- m.blocks,
               b.type == "tool_call" and b.name == "prose_writing",
               do: b
             )

    assert [candidate] = result.adoption_state.pending
    assert candidate.target_chapter_ref == ref
    assert candidate.authoring_intent == :continuation
    assert result.writing_coordinate.volume_ref == volume.id
    assert result.quality_review.review_status == "completed"
    assert result.trace_summary.evaluator_provider_call_ref == "pc-review-jp03"
    assert [%{body: body, provider_call_ref: "pc-jp03-native-5"}] = candidate.payload.items

    assert get_in(NovelTest.TestProviderPrompt.scope_content(review), ["operation", "prose_text"]) ==
             body

    assert ReadingProjectionRepo.accepted_chapter_prose(work, ref) == head <> tail

    assert {:ok, _, _} =
             NovelApplication.AdoptionWorkflow.handle_adopt(
               result,
               %{"artifact_id" => candidate.artifact_id, "work_id" => work},
               &AdoptionRepository.persist/1
             )

    assert ReadingProjectionRepo.accepted_chapter_prose(work, ref) ==
             head <> tail <> "\n\n" <> body

    assert ReadingProjectionRepo.accepted_chapter_prose(work, "chapter:#{other_id}") ==
             "第一卷的船仍在港口。"
  end

  defp jp03_read(ref, offset),
    do:
      {"judgment_decision",
       %{
         action: "explore",
         explore_request: %{
           tool: "chapter_read",
           query: Jason.encode!(%{chapter_ref: ref, offset: offset})
         }
       }}

  defp jp03_propose(ref, claim),
    do:
      {"prose_writing",
       %{
         authoring_intent: "continuation",
         target_chapter_ref: ref,
         target_word_count: 900,
         items: [%{item_id: "jp03-new", title: "海港", body: "铜哨响起，红色渡船靠岸。"}],
         self_report: %{used_context_refs: claim}
       }}

  defp seed_prose_target(title) do
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Draft, Scene, Volume, Work}

    work = Repo.insert!(%Work{title: title})
    volume = Repo.insert!(%Volume{work_id: work.id, title: "卷一", seq: 1})

    chapter =
      Repo.insert!(%Chapter{work_id: work.id, volume_id: volume.id, title: "第02章：海港", seq: 2})

    scene = Repo.insert!(%Scene{work_id: work.id, chapter_id: chapter.id, title: "场景", seq: 1})

    Repo.insert!(%Draft{
      work_id: work.id,
      scene_id: scene.id,
      content: "原已采纳正文：潮水拍打码头。",
      revision: 1,
      status: AdoptionStatus.accepted()
    })

    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    ref = "chapter:#{chapter.id}"

    %{
      work_id: work.id,
      session_id: session.id,
      ref: ref,
      title: chapter.title,
      reader: fn w, r ->
        NovelPersistence.ReadingProjectionRepo.accepted_chapter_material(w, r)
      end
    }
  end

  defp plan_step(id, target, kind, description) do
    step = %{
      "step_id" => id,
      "kind" => kind,
      "description" => description,
      "success_criteria" => ["step_completed"],
      "depends_on" => [],
      "target_tool_ref" => target,
      "write_intent" => if(kind == "act", do: "tentative", else: "none"),
      "risk_hint" => "low"
    }

    # 写作步由各场景明确提供 intent/目标字段，不能在通用 fixture 默认 rewrite。
    step
  end
end

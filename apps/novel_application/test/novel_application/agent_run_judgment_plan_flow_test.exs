defmodule NovelApplication.AgentRunJudgmentPlanFlowTest do
  @moduledoc """
  CP4（ADR-0025 决策 2 计划按需）：跨能力真计划执行 flow 的 focused runtime 证明。

  计划由模型基于能力目录制定（plan_drafted 照发——真计划）；机械 cursor 逐步、
  每步过 Orchestrator gate；多产物逐个进待采纳区；完成收束停 S1/S2。
  外部页面级验收由场景 `judgment-plan-multi-step` 驱动。
  """
  use NovelPersistence.DataCase, async: false
  alias NovelCommon.RequestIR

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Test.Provider.SliceVerify
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TestProviderFactFixtures
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelFoundation.Enums.AdoptionStatus

  test "D4-2 主 Agent 混合计划修订、读取与两次独立候选交付在同一运行收束" do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "同一主 Agent 的混合创作"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)
    text = "先查看已有角色，按实际材料调整方案，设计一个新角色和与他相关的世界设定，只交付待审候选。"

    read =
      Map.put(
        plan_step("read", "archive_read", "explore", "读取已有角色"),
        "exploration_query",
        "characters"
      )

    role = plan_step("role", "character_design", "act", "设计一个角色")

    world =
      Map.put(
        plan_step("world", "world_building", "act", "设计相关世界设定"),
        "artifact_type",
        "world_setting"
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
             "world_setting"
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
               "world_setting",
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
            artifact_type: "world_setting",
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

  @tag :s4_k09
  test "judgment plan run drafts a model plan and executes capability steps into pending artifacts" do
    parent = self()
    target = seed_prose_target("混合计划")

    result_fn = fn prompt ->
      text = prompt_text(prompt)

      if plan_draft_prompt?(prompt) do
        send(parent, :plan_draft_called)

        {:ok,
         %{
           content: "",
           provider_call_id: "pc-jp-plan",
           tool_calls: [
             %{
               "name" => "agent_plan_draft",
               "arguments" => %{
                 "author_reasoning" => "先读取上下文，再完成大纲与正文两步产出。",
                 "plan" => %{
                   "steps" => [
                     plan_step("s1", "context_assemble", "explore", "读取当前作品上下文。"),
                     plan_step("s2", "plot_outline", "act", "调整章节大纲。"),
                     plan_step("s3", "prose_writing", "act", "重写目标章节正文。")
                     |> Map.merge(prose_target_parameters(target, "rewrite"))
                   ]
                 },
                 "reason_codes" => ["agent_plan_drafted", "judgment_plan_drafted"],
                 "confidence" => 1.0
               }
             }
           ]
         }}
      else
        send(parent, {:tool_prompt, text})

        {:ok,
         %{
           provider_call_id: TestAgenticLoopFixtures.unique_provider_call_id("pc-jp-tool"),
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls(
               "submit_tentative_artifact",
               %{
                 items: [
                   %{
                     item_id: "jp-item-#{System.unique_integer([:positive])}",
                     title: "计划步骤产出",
                     body: "按计划步骤生成的候选内容。",
                     rationale: "多步计划产出。"
                   }
                 ]
               }
             )
         }}
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :judgment_plan,
        %{
          text: "把前两章的伏笔梳理一遍，按结果调整大纲并重写第02章结尾。",
          workspace_id: target.work_id,
          work_id: target.work_id,
          session_id: target.session_id,
          turn_id: "turn-jp",
          chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
          chapter_prose_reader: target.reader,
          chapter_summary_reader: %{},
          character_reader: fn _work_id -> [] end,
          quality_provider_execution: %Execution{
            result_fn: fn ir ->
              send(parent, {:actual_evaluator_request, ir})

              {:ok,
               %{
                 provider_call_ref: "pc-jp-quality",
                 content: "",
                 tool_calls:
                   TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
                     "findings" => []
                   })
               }}
            end
          },
          # RP10: observe trace in the same result registration, not an early write.
          interaction_store: TestAgenticLoopFixtures.observe_result_trace(parent)
        },
        nil,
        %Execution{result_fn: result_fn}
      )

    assert spec.run_attrs.profile_ref == "judgment_plan_v1"

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store,
               next_step_planner: spec.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive :plan_draft_called, 500

    # 真计划：plan_drafted 照发（模型自产步序，非 app 预制轨道）。
    assert_receive {:agent_event, :plan_drafted, plan_event}, 500

    assert [
             %{target_tool_ref: "context_assemble"},
             %{target_tool_ref: "plot_outline"},
             %{target_tool_ref: "prose_writing"}
           ] = plan_event.payload.plan_steps

    assert_receive {:agent_event, :run_completed, terminal}, 3_000
    assert "goal_satisfied" in terminal.reason_codes

    # B59 CP1：两个 act 步的 trace 各落库（step turn_id + tool_trace_refs）。
    work_id = target.work_id
    assert_receive {:step_trace, ^work_id, first_trace}, 1_000
    assert first_trace.turn_id =~ ":agent:"
    assert first_trace.workspace_id == work_id
    assert first_trace.session_id == target.session_id
    assert is_list(first_trace.tool_trace_refs) and first_trace.tool_trace_refs != []
    assert_receive {:step_trace, ^work_id, _second_trace}, 1_000

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    # 多产物：两个 act 步各产一个待采纳候选。
    assert length(state.run.pending_artifact_refs) == 2
    assert state.run.consumed_budget.steps == 3
    assert state.run.consumed_budget.tool_calls == 2

    # One planner, two writers, one independent evaluator. Only the prose step reviews.
    assert state.run.consumed_budget.provider_calls == 4
    assert_receive {:actual_evaluator_request, evaluator_ir}, 500
    refute_receive {:actual_evaluator_request, _}, 30
    assert state.final_turn_result.quality_review.review_status == "completed"
    assert state.final_turn_result.quality_review.status == "passed"
    assert state.final_turn_result.trace_summary.evaluator_provider_call_ref == "pc-jp-quality"
    [pending] = state.final_turn_result.adoption_state.pending
    [item] = pending.payload.items
    evaluation_scope = NovelTest.TestProviderPrompt.scope_content(evaluator_ir)
    assert evaluation_scope["operation"]["prose_text"] == item.body
    assert pending.artifact_id in evaluation_scope["authoring_task"]["scope"]["refs"]

    assert state.final_turn_result.trace_summary.quality_review_source.artifact_ref ==
             pending.artifact_id

    assert state.final_turn_result.trace_summary.quality_review_source.prose_sha256 ==
             :crypto.hash(:sha256, item.body) |> Base.encode16(case: :lower)

    assert Enum.count(
             TestProviderFactFixtures.assert_provider_fact_pairs(run_id),
             &(&1.purpose == "evaluator")
           ) == 1

    # EX07: the actual committed step records, delivery observations and terminal
    # decision must join on their identities, not just candidate count.
    assert_plan_delivery_evidence(state, run_id, terminal)

    # 每次实际调用必须有独立身份，并真实落成 run/event/output 配对事实。
    assert TestProviderFactFixtures.assert_provider_fact_pairs(run_id) != []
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
             AgentNextStepDecision.from_plan_step(step, %{
               decision_id: "decision-jp03",
               run_ref: "run-jp03",
               sequence: 2,
               decision_type: :execute_step,
               summary: "改写第二章",
               target_tool_ref: "prose_writing",
               write_intent: :tentative
             })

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
    run = %{run_id: "run-jp03", profile_ref: "judgment_plan_v1"}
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

  test "JP03 mixed plan preserves the chosen chapter, continuation and length into actual Writer and candidate" do
    parent = self()
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Draft, Scene, Volume, Work}

    work = Repo.insert!(%Work{title: "JP03 同源"})

    volume =
      Repo.insert!(%Volume{
        work_id: work.id,
        title: "卷一",
        seq: 1,
        blueprint: %{
          "goal_conflict" => "第一卷专属蓝图",
          "status" => "CONFIRMED",
          "source_ref" => "artifact:volume-one"
        }
      })

    target_volume =
      Repo.insert!(%Volume{
        work_id: work.id,
        title: "卷二",
        seq: 2,
        blueprint: %{
          "goal_conflict" => "第二卷专属蓝图",
          "status" => "CONFIRMED",
          "source_ref" => "artifact:volume-two"
        }
      })

    other =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: volume.id,
        title: "海港",
        seq: 1,
        summary: "第一章专属结构材料"
      })

    chapter =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: target_volume.id,
        title: "海港",
        seq: 2,
        summary: "第二章专属结构材料"
      })

    chapter_ref = "chapter:#{chapter.id}"
    prior_prose = "海港的第二盏灯亮起，守夜人把钥匙放回原处。"

    for {target, prose} <- [{other, "第一章独有内容，不是续写目标。"}, {chapter, prior_prose}] do
      scene = Repo.insert!(%Scene{work_id: work.id, chapter_id: target.id, title: "场景", seq: 1})

      Repo.insert!(%Draft{
        work_id: work.id,
        scene_id: scene.id,
        content: prose,
        status: AdoptionStatus.accepted(),
        revision: 1
      })
    end

    author = "调整大纲，再接着第二章写约900字，第一章只作参考。"

    parameters = %{
      "authoring_intent" => "continuation",
      "target_chapter" => "海港",
      "target_chapter_ref" => chapter_ref,
      "requested_chapter_raw" => "第二章",
      "target_word_count" => 900
    }

    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    index_reader = NovelPersistence.WorkspaceContext.chapter_index_reader()

    result_fn = fn prompt ->
      if plan_draft_prompt?(prompt) do
        step = plan_step("s3", "prose_writing", "act", "续写选定正文。") |> Map.merge(parameters)

        {:ok,
         %{
           content: "",
           provider_call_id: "pc-jp03-plan",
           tool_calls: [
             %{
               "name" => "agent_plan_draft",
               "arguments" => %{
                 "author_reasoning" => "先整理大纲，再续写第二章。",
                 "plan" => %{
                   "steps" => [
                     plan_step("s1", "context_assemble", "explore", "读取上下文。"),
                     plan_step("s2", "plot_outline", "act", "调整大纲。"),
                     step
                   ]
                 },
                 "reason_codes" => ["agent_plan_drafted"],
                 "confidence" => 1.0
               }
             }
           ]
         }}
      else
        task = NovelTest.TestProviderPrompt.scope_content(prompt)["authoring_task"]
        send(parent, {:jp03_writer, task["kind"], prompt})

        if task["kind"] != "continuation" do
          # Simulate a real author edit between the first actual writer and
          # the next planned step, not a manufactured alternate context.
          target_volume
          |> Ecto.Changeset.change(
            blueprint: Map.put(target_volume.blueprint, "goal_conflict", "第二卷作者更新蓝图")
          )
          |> Repo.update!()

          chapter |> Ecto.Changeset.change(summary: "第二章作者更新结构") |> Repo.update!()
        end

        {:ok,
         %{
           content: "",
           provider_call_id: TestAgenticLoopFixtures.unique_provider_call_id("pc-jp03-writer"),
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
               items: [
                 %{item_id: "jp03-item", title: "海港", body: "守夜人沿堤岸继续巡查。", rationale: "待采纳候选。"}
               ]
             })
         }}
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :judgment_plan,
        %{
          text: author,
          workspace_id: work.id,
          work_id: work.id,
          session_id: session.id,
          turn_id: "turn-jp03",
          chapter_index_reader: index_reader,
          context_fetcher: NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
          chapter_prose_reader:
            NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _work_id, ref ->
              send(parent, {:jp03_prose_read, ref})
              if ref == chapter_ref, do: prior_prose, else: ""
            end),
          chapter_summary_reader: %{},
          character_reader: fn _ -> [] end
        },
        nil,
        %Execution{result_fn: result_fn}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:jp03_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               next_step_planner: spec.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:jp03_writer, first_kind, earlier_prompt}, 3_000
    refute first_kind == "continuation"
    earlier_scope = NovelTest.TestProviderPrompt.scope_content(earlier_prompt)
    assert earlier_scope["operation"]["context_text"] =~ "第二卷专属蓝图"
    refute earlier_scope["operation"]["context_text"] =~ "第二卷作者更新蓝图"

    assert_receive {:jp03_writer, "continuation", prompt}, 3_000
    scope = NovelTest.TestProviderPrompt.scope_content(prompt)
    assert scope["authoring_task"]["scope"]["target_chapter_ref"] == chapter_ref
    assert scope["authoring_task"]["output_contract"]["target_word_count"] == 900
    assert NovelTest.TestProviderPrompt.author_text(prompt) == author
    assert scope["operation"]["creative_brief"] =~ "900"
    material = scope["operation"]["context_text"]
    assert material =~ "第二章作者更新结构"
    refute material =~ "第二章专属结构材料"
    refute material =~ "第一章专属结构材料"
    assert material =~ "第二卷作者更新蓝图"
    refute material =~ "第二卷专属蓝图"
    refute material =~ "第一卷专属蓝图"

    [old_blueprint] =
      Enum.filter(
        earlier_scope["authoring_task"]["materials"],
        &(&1["kind"] == "current_volume_blueprint")
      )

    [new_blueprint] =
      Enum.filter(
        scope["authoring_task"]["materials"],
        &(&1["kind"] == "current_volume_blueprint")
      )

    refute old_blueprint["ref"] == new_blueprint["ref"]

    assert %{ref: old_blueprint["ref"], version: old_blueprint["version"]} in prompt.refs.base_refs

    assert %{ref: new_blueprint["ref"], version: new_blueprint["version"]} in NovelCommon.RequestIR.usable_base_refs(
             prompt
           )

    assert {:error, _} = NovelCommon.RequestIR.validate_used_refs(prompt, [old_blueprint["ref"]])
    assert :ok = NovelCommon.RequestIR.validate_used_refs(prompt, [new_blueprint["ref"]])
    assert prompt_text(prompt) =~ prior_prose
    refute prompt_text(prompt) =~ "第一章独有内容"
    assert_receive {:jp03_prose_read, ^chapter_ref}, 1_000

    assert_receive {:jp03_event, :artifact_created,
                    %{
                      payload: %{
                        turn_result: %{tool_result: %{tool_name: "prose_writing"}} = result
                      }
                    }},
                   3_000

    assert [pending] = result.adoption_state.pending
    assert pending.target_chapter_ref == chapter_ref
    assert pending.authoring_intent == :continuation
    assert result.writing_coordinate.volume_ref == target_volume.id

    assert_receive {:jp03_event, :run_completed, _}, 3_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert length(state.run.pending_artifact_refs) == 2
    assert state.run.consumed_budget.provider_calls == 4
    assert result.quality_review.review_status == "completed"
    assert Repo.aggregate(Draft, :count) == 2
  end

  test "world_building in a real model plan preserves explicit artifact type into the pending result" do
    parent = self()

    result_fn = fn prompt ->
      if plan_draft_prompt?(prompt) do
        step =
          plan_step("s2", "world_building", "act", "生成世界观候选。")
          |> Map.put("artifact_type", "style_rule_seed")

        {:ok,
         %{
           content: "",
           provider_call_id: "pc-jp-world-plan",
           tool_calls: [
             %{
               "name" => "agent_plan_draft",
               "arguments" => %{
                 "author_reasoning" => "先读取上下文，再生成设定候选。",
                 "plan" => %{
                   "steps" => [plan_step("s1", "context_assemble", "explore", "读取上下文。"), step]
                 },
                 "reason_codes" => ["agent_plan_drafted"],
                 "confidence" => 1.0
               }
             }
           ]
         }}
      else
        send(parent, :world_writer_called)

        {:ok,
         %{
           content: "",
           provider_call_id: TestAgenticLoopFixtures.unique_provider_call_id("pc-jp-world-write"),
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
               items: [
                 %{
                   item_id: "jp-world-item",
                   title: "叙述风格",
                   body: "以克制的叙述表达世界观。",
                   rationale: "作者需要风格候选。"
                 }
               ]
             })
         }}
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :judgment_plan,
        %{
          text: "设计一个世界设定。",
          workspace_id: "ws-jp-world",
          work_id: "work-jp-world",
          session_id: "session-jp-world",
          turn_id: "turn-jp-world"
        },
        nil,
        %Execution{result_fn: result_fn}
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
    assert_receive {:agent_event, :plan_drafted, event}, 1_000

    assert [_, %{target_tool_ref: "world_building", artifact_type: "style_rule_seed"}] =
             event.payload.plan_steps

    assert_receive :world_writer_called, 1_000
    assert_receive {:agent_event, :artifact_created, artifact_event}, 1_000
    assert artifact_event.payload.turn_result.tool_result.output.artifact_type == :style_rule_seed
    assert_receive {:agent_event, :run_completed, _}, 3_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert length(state.run.pending_artifact_refs) == 1
    assert state.run.consumed_budget.provider_calls == 2
  end

  test "judgment plan executes an in-plan retrieval step inline with zero provider calls (CP5b)" do
    parent = self()
    target = seed_prose_target("检索后补写")

    result_fn = fn prompt ->
      if plan_draft_prompt?(prompt) do
        {:ok,
         %{
           content: "",
           provider_call_id: "pc-jp-explore-plan",
           tool_calls: [
             %{
               "name" => "agent_plan_draft",
               "arguments" => %{
                 "author_reasoning" => "先看作品统计，再补写正文。",
                 "plan" => %{
                   "steps" => [
                     plan_step("s1", "context_assemble", "explore", "读取当前作品上下文。"),
                     %{
                       "step_id" => "s2",
                       "kind" => "explore",
                       "description" => "读取作品统计确认现状。",
                       "success_criteria" => ["统计观察"],
                       "target_tool_ref" => "archive_read",
                       "exploration_query" => "stats"
                     },
                     plan_step("s3", "prose_writing", "act", "补写目标章节正文。")
                     |> Map.merge(prose_target_parameters(target, "continuation"))
                   ]
                 },
                 "reason_codes" => ["agent_plan_drafted", "judgment_plan_drafted"],
                 "confidence" => 1.0
               }
             }
           ]
         }}
      else
        {:ok,
         %{
           provider_call_id: "pc-jp-explore-tool",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls(
               "submit_tentative_artifact",
               %{
                 items: [
                   %{
                     item_id: "jp-explore-item-#{System.unique_integer([:positive])}",
                     title: "计划步骤产出",
                     body: "按计划步骤生成的候选内容。",
                     rationale: "检索步之后的产出。"
                   }
                 ]
               }
             )
         }}
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :judgment_plan,
        %{
          text: "先确认写作现状，然后补写第02章结尾。",
          workspace_id: target.work_id,
          work_id: target.work_id,
          session_id: target.session_id,
          turn_id: "turn-jp-explore",
          chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
          chapter_prose_reader: target.reader,
          chapter_summary_reader: %{},
          character_reader: fn _work_id -> [] end
        },
        nil,
        %Execution{result_fn: result_fn}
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

    # 计划带检索步（模型自产，exploration_query 随步）
    assert_receive {:agent_event, :plan_drafted, plan_event}, 500

    assert [
             %{target_tool_ref: "context_assemble"},
             %{target_tool_ref: "archive_read"},
             %{target_tool_ref: "prose_writing"}
           ] = plan_event.payload.plan_steps

    # 检索步内联执行：author 侧 exploration_observed 阶段事件带 tool/query/观察摘要
    # stats 读取隔离库真实作品，仍保持零提供者调用。
    # 注：runtime 另有 developer 侧同名观察事实回显（agent_observation_fact），按载荷区分。
    explore_event = await_exploration_stage_event()
    assert explore_event.payload.tool == "archive_read"
    assert explore_event.payload.query == "stats"
    assert explore_event.payload.summary =~ "总字数"

    # B28 T4 R10：计划内检索步同样携带结构化观察分类（no_progress 澄清派生同源）
    assert explore_event.payload.outcome == "observed"
    assert is_map(explore_event.payload.facts)

    assert_receive {:agent_event, :run_completed, _}, 3_000

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert length(state.run.pending_artifact_refs) == 1

    # 3 steps: context + retrieval + prose. Provider calls: planner + writer + evaluator.
    # Retrieval itself still consumes zero provider calls.
    assert state.run.consumed_budget.steps == 3
    assert state.run.consumed_budget.tool_calls == 2
    assert state.run.consumed_budget.provider_calls == 3
  end

  test "judgment plan revises its own plan when exhausted before the goal is met" do
    parent = self()
    target = seed_prose_target("计划修订")

    result_fn = fn prompt ->
      cond do
        revision_prompt?(prompt) ->
          send(parent, :plan_revision_called)

          {:ok,
           %{
             content: "",
             provider_call_id: "pc-jp-revise",
             tool_calls: [
               %{
                 "name" => "agent_plan_revision",
                 "arguments" => %{
                   "author_reasoning" => "计划走完但正文还没产出，我补上正文步继续完成。",
                   "plan" => %{
                     "steps" => [
                       plan_step("s1", "context_assemble", "explore", "读取当前作品上下文。"),
                       plan_step("s2", "prose_writing", "act", "重写目标章节正文。")
                       |> Map.merge(prose_target_parameters(target, "rewrite"))
                     ]
                   },
                   "reason_codes" => ["agent_plan_revised"],
                   "confidence" => 1.0
                 }
               }
             ]
           }}

        plan_draft_prompt?(prompt) ->
          # CP4b 诱导：起草短计划（只读上下文，漏产出步）。
          {:ok,
           %{
             content: "",
             provider_call_id: "pc-jp-short-plan",
             tool_calls: [
               %{
                 "name" => "agent_plan_draft",
                 "arguments" => %{
                   "author_reasoning" => "先读取上下文再看下一步。",
                   "plan" => %{
                     "steps" => [
                       plan_step("s1", "context_assemble", "explore", "读取当前作品上下文。")
                     ]
                   },
                   "reason_codes" => ["agent_plan_drafted"],
                   "confidence" => 1.0
                 }
               }
             ]
           }}

        true ->
          {:ok,
           %{
             provider_call_id: "pc-jp-tool2",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       item_id: "jp-rev-item-#{System.unique_integer([:positive])}",
                       title: "修订后计划产出",
                       body: "按修订后计划生成的正文候选。",
                       rationale: "真计划修订闭环。"
                     }
                   ]
                 }
               )
           }}
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :judgment_plan,
        %{
          text: "把伏笔梳理后重写第02章结尾。",
          workspace_id: target.work_id,
          work_id: target.work_id,
          session_id: target.session_id,
          turn_id: "turn-jp2",
          chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
          chapter_prose_reader: target.reader,
          chapter_summary_reader: %{},
          character_reader: fn _work_id -> [] end
        },
        nil,
        %Execution{result_fn: result_fn}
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

    assert_receive {:agent_event, :plan_drafted, _}, 500
    assert_receive :plan_revision_called, 2_000

    # 真计划修订：plan_revised 照发（模型修订自己的计划——D 系真计划形态）。
    assert_receive {:agent_event, :plan_revised, revised_event}, 500

    assert Enum.any?(
             revised_event.payload.plan_steps,
             &(&1.target_tool_ref == "prose_writing")
           )

    assert_receive {:agent_event, :run_completed, _}, 3_000

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.consumed_budget.replans == 1
    assert length(state.run.pending_artifact_refs) == 1

    assert TestProviderFactFixtures.assert_provider_fact_pairs(run_id) != []
  end

  test "plan exhaustion surfaces structural author reasons without provider raw payload (B23 CP3)" do
    parent = self()
    raw_sentinel = "RAW-JP-CP3-#{System.unique_integer([:positive])}"

    result_fn = fn prompt ->
      text = prompt_text(prompt)

      cond do
        revision_prompt?(prompt) ->
          send(parent, :plan_revision_called)

          {:ok,
           %{
             content: "",
             provider_call_id: "pc-b23-cp3-revise",
             tool_calls: [
               %{
                 "name" => "agent_plan_revision",
                 "arguments" => %{
                   "author_reasoning" => "修订后仍需核对上下文，#{raw_sentinel}-revision。",
                   "plan" => %{
                     "steps" => [
                       plan_step("s1", "context_assemble", "explore", "读取当前作品上下文。"),
                       plan_step("s2", "context_assemble", "explore", "复核目标章节上下文。")
                     ]
                   },
                   "reason_codes" => ["agent_plan_revised"],
                   "confidence" => 1.0
                 }
               }
             ]
           }}

        plan_draft_prompt?(prompt) ->
          {:ok,
           %{
             content: "",
             provider_call_id: "pc-b23-cp3-plan",
             tool_calls: [
               %{
                 "name" => "agent_plan_draft",
                 "arguments" => %{
                   "author_reasoning" => "先只读核对，必要时再修订计划，#{raw_sentinel}-draft。",
                   "plan" => %{
                     "steps" => [
                       plan_step("s1", "context_assemble", "explore", "读取当前作品上下文。"),
                       plan_step("s2", "context_assemble", "explore", "复核目标章节上下文。")
                     ]
                   },
                   "reason_codes" => ["agent_plan_drafted", "judgment_plan_drafted"],
                   "confidence" => 1.0
                 }
               }
             ]
           }}

        true ->
          flunk("unexpected provider call in plan-exhausted CP3 fixture: #{text}")
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :judgment_plan,
        %{
          text: "先梳理前两章伏笔再重写第02章结尾，但这次只做只读核对。",
          workspace_id: "ws-jp-cp3",
          work_id: "work-jp-cp3",
          session_id: "session-jp-cp3",
          turn_id: "turn-jp-cp3",
          chapter_prose_reader:
            NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _work_id, _chapter -> "" end),
          chapter_summary_reader: %{},
          character_reader: fn _work_id -> [] end
        },
        nil,
        %Execution{result_fn: result_fn}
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

    assert_receive {:agent_event, :plan_drafted, _}, 500
    assert_receive :plan_revision_called, 2_000
    assert_receive {:agent_event, :awaiting_author, awaiting}, 2_000

    assert "plan_exhausted_without_completion" in awaiting.reason_codes

    summary = awaiting.summary
    # 五个骨架事实（外部 driver 按同一字面断言页面可见文本）。
    assert summary =~ "计划共 2 步，已完成 2 步"
    assert summary =~ "目标产出尚未完成"
    assert summary =~ "已核对："
    assert summary =~ "下一步："
    # 已核对步骤用模型 plan description 原话（限量），不是机械句。
    assert summary =~ "读取当前作品上下文"
    assert summary =~ "复核目标章节上下文"
    # 缺口：计划里没有产出步。
    assert summary =~ "计划中没有产出步"

    # 零 provider 原文：只有 app 结构词 + plan description；不含模型正文/占位载荷。
    refute summary =~ raw_sentinel
    refute summary =~ "assistant_message"
    refute summary =~ "raw_prompt"
    refute summary =~ "{"

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
  end

  defp await_exploration_stage_event do
    receive do
      {:agent_event, :exploration_observed, %{payload: %{tool: _}} = event} -> event
      {:agent_event, _type, _event} -> await_exploration_stage_event()
    after
      3_000 -> flunk("no exploration stage event with tool payload received")
    end
  end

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

  defp prose_target_parameters(target, intent) do
    %{
      "authoring_intent" => intent,
      "target_chapter_ref" => target.ref,
      "target_chapter" => target.title,
      "requested_chapter_raw" => "第02章"
    }
  end

  defp assert_plan_delivery_evidence(state, run_id, terminal) do
    deliveries =
      for %{structured_payload: %{plan_delivery: delivery}} = observation <- state.observations,
          do: {observation, delivery}

    assert Enum.sort(Enum.map(deliveries, fn {_, delivery} -> delivery.tool_name end)) ==
             ["plot_outline", "prose_writing"]

    refs = Enum.map(deliveries, fn {observation, _} -> observation.observation_id end)
    [decision_ref] = terminal.refs

    evaluation =
      Enum.find(state.events, &(&1.event_type == :evaluation_made and decision_ref in &1.refs))

    assert MapSet.new(evaluation.payload.observation_refs) == MapSet.new(refs)

    steps = NovelPersistence.AgentRunLog.list_steps(run_id)

    Enum.each(deliveries, fn {observation, delivery} ->
      step = Enum.find(steps, &(&1.id == observation.step_ref))
      assert step.tool_result_ref == delivery.tool_result_ref
      assert observation.observation_id in step.observation_refs

      record =
        Enum.find(
          step.observation["items"],
          &(&1["observation_id"] == observation.observation_id)
        )

      assert record["plan_delivery"]["plan_step_ref"] == delivery.plan_step_ref
      assert record["plan_delivery"]["goal_version"] == state.run.goal.version
      assert record["plan_delivery"]["tool_result_ref"] == step.tool_result_ref
    end)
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

  defp plan_draft_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "agent_plan_draft")
      )

  defp revision_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "agent_plan_revision")
      )

  defp prompt_text(prompt), do: TestAgenticLoopFixtures.prompt_text(prompt)
end

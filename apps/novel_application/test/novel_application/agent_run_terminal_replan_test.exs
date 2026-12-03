defmodule NovelApplication.AgentRunTerminalReplanTest do
  use NovelPersistence.DataCase, async: false

  alias NovelApplication.{
    AgentRunService,
    AuthoringTranscript,
    DialoguePlanningService,
    TestAgenticLoopFixtures
  }

  alias NovelCommon.RequestIR

  test "修订到只剩已完成的读取，主 Agent 可以询问作者并保留已接收的版本和历史" do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "读完再计划"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    read =
      TestAgenticLoopFixtures.plan_step("read", "archive_read", "核查角色")
      |> Map.put("exploration_query", "characters")

    draft =
      TestAgenticLoopFixtures.plan_step("make", "character_design", "创建待审角色",
        kind: "act",
        write_intent: "tentative"
      )

    start = TestAgenticLoopFixtures.plan_tool_call_result("先查角色，有依据再做候选。", [read, draft])

    revision =
      TestAgenticLoopFixtures.plan_tool_call_result("本次先保留已经完成的查档，设定由作者决定。", [read],
        tool_name: "agent_plan_revision"
      )

    question = "作品还没有已采纳的角色。希望我从哪种人物开始？"

    calls = [
      start.tool_calls,
      [
        TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
          action: "explore",
          explore_request: %{tool: "archive_read", query: "characters"}
        })
      ],
      revision.tool_calls,
      [TestAgenticLoopFixtures.judgment_call("ask_author", %{question: question, options: []})]
    ]

    run = start!(work, session, calls, "先看看我的角色，在没有依据时允许改计划并停下来问我。")

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    assert [{:plan_revised, revised}] = Enum.filter(events, fn {t, _} -> t == :plan_revised end)
    assert revised.payload.plan_version == 2
    assert Enum.any?(events, fn {t, e} -> t == :awaiting_author and e.summary == question end)
    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.status == :awaiting_author
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.plan_version == 2
    assert state.run.consumed_budget.replans == 1
    assert state.run.consumed_budget.provider_calls == 4
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.pending_artifact_refs == []
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    assert ["agent_plan_draft", "judgment_decision", "agent_plan_revision", "ask_author"] ==
             for(m <- ir.messages, b <- m.blocks, b.type == "tool_call", do: b.name)
  end

  test "主 Agent 用完最后一个执行名额时，只提供尚未兑现的步骤" do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "读完再计划"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    read =
      TestAgenticLoopFixtures.plan_step("read", "archive_read", "查现有角色")
      |> Map.put("exploration_query", "characters")

    world =
      TestAgenticLoopFixtures.plan_step("world", "world_building", "创建设定",
        kind: "act",
        write_intent: "tentative"
      )
      |> Map.put("artifact_type", "world_setting")

    plan = TestAgenticLoopFixtures.plan_tool_call_result("先查角色再创建设定。", [read, world])

    archive =
      TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
        action: "explore",
        explore_request: %{tool: "archive_read", query: "characters"}
      })

    create =
      TestAgenticLoopFixtures.judgment_call("world_building", %{
        artifact_type: "world_setting",
        items: [%{item_id: "setting", title: "店规", body: "日落后关店。"}]
      })

    run =
      start!(work, session, [plan.tool_calls, [archive], [create]], "先查角色，再设计一个世界设定。",
        author_limits: %{max_steps: 1},
        run_mode: :durable
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.budget.max_steps == 1
    assert state.run.consumed_budget.execution_steps == 1
    assert state.run.consumed_budget.tool_calls == 1

    assert Enum.any?(events, fn {type, e} ->
             type == :exploration_observed and e.payload[:tool] == "archive_read"
           end)

    current = NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(state.run)

    assert Enum.map(current.steps, &{&1.step_id, &1.status}) == [
             {"read", "done"},
             {"world", "pending"}
           ]

    assert state.run.pending_artifact_refs == []
    assert Enum.map(state.final_turn_result.plan_step_selection, & &1.step_ref) == ["world"]
    task = NovelPersistence.LongRunTaskLog.get(state.run.long_run_task_ref)
    checkpoint = task.checkpoint_data["agent_run"]
    refute Map.has_key?(checkpoint, "agent_plan_cursor")
    assert checkpoint["plan_version"] == state.run.plan_version
    assert checkpoint["consumed_budget"]["execution_steps"] == 1

    # 同一隔离库旧记录携带的机械游标既不能变更实际计划，也不能授予离线继续执行。
    [{owner, _}] = Registry.lookup(NovelApplication.AgentRunRegistry, run)
    assert :ok = DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, owner)
    legacy = put_in(task.checkpoint_data, ["agent_run", "agent_plan_cursor"], 2)
    assert {:ok, _task} = NovelPersistence.LongRunTaskLog.update(task, %{checkpoint_data: legacy})
    assert {:ok, [recovered]} = AgentRunService.recover_durable(work.id, session.id)
    refute recovered.runtime_live?
    refute Map.has_key?(recovered.stage_state, :agent_plan_cursor)
    assert recovered.run.consumed_budget.execution_steps == 1
    assert recovered.run.plan_version == state.run.plan_version
    assert recovered.run.pending_artifact_refs == []

    assert {:ok, []} =
             RequestIR.pending_call_ids(
               elem(AuthoringTranscript.to_request_ir(recovered.authoring_transcript), 1)
             )
  end

  for fault <- [:other_capability, :other_step, :replan] do
    test "作者选步拒绝 #{fault}，完成后由下一次授权继续剩余目标" do
      assert_selected_delivery!(unquote(fault))
    end
  end

  defp assert_selected_delivery!(fault) do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "作者选定的交付范围"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    read =
      TestAgenticLoopFixtures.plan_step("read", "archive_read", "读取作品角色")
      |> Map.put("exploration_query", "characters")

    role =
      TestAgenticLoopFixtures.plan_step("role", "character_design", "待审角色",
        kind: "act",
        write_intent: "tentative"
      )

    world =
      TestAgenticLoopFixtures.plan_step("world", "world_building", "待审设定",
        kind: "act",
        write_intent: "tentative"
      )
      |> Map.merge(%{"artifact_type" => "world_setting", "depends_on" => ["read"]})

    remaining =
      if fault == :other_step,
        do: %{world | "step_id" => "second-world", "description" => "另一份独立的设定"},
        else: role

    plan =
      TestAgenticLoopFixtures.plan_tool_call_result("先核角色，随后创建设定和角色。", [read, world, remaining])

    lookup =
      TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
        action: "explore",
        explore_request: %{tool: "archive_read", query: "characters"}
      })

    create_world =
      TestAgenticLoopFixtures.judgment_call("world_building", %{
        artifact_type: "world_setting",
        items: [%{item_id: "chosen-world", title: "鸽塔", body: "夜间由信鸽传信。"}]
      })

    create_role =
      TestAgenticLoopFixtures.judgment_call("character_design", %{
        items: [
          %{item_id: "other-role", title: "钟十三", body: "看守鸽塔的信使。", narrative_role: "PROTAGONIST"}
        ]
      })

    create_world = put_in(create_world, [:arguments, :plan_step_ref], "world")

    other =
      if fault == :other_step do
        put_in(create_world, [:arguments, :plan_step_ref], "second-world")
        |> put_in([:arguments, :items], [
          %{item_id: "second-setting", title: "塔楼", body: "塔楼底层封闭。"}
        ])
      else
        put_in(create_role, [:arguments, :plan_step_ref], "role")
      end

    bad =
      if fault == :replan do
        TestAgenticLoopFixtures.plan_tool_call_result("扩大到现在所有目标。", [read, world, remaining],
          tool_name: "agent_plan_revision"
        ).tool_calls
      else
        [other]
      end

    run =
      start!(
        work,
        session,
        [
          plan.tool_calls,
          [lookup],
          [create_world],
          bad,
          [create_world],
          [other],
          {:reply, "设定与剩余候选已经交付。"}
        ],
        "先核角色再起草设定与人物，等我选择下一步。",
        author_limits: %{max_steps: 1}
      )

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)
    assert {:ok, first} = AgentRunService.state(run)

    assert {:error, :step_selection_invalid} =
             TestAgenticLoopFixtures.continue_budget(first.run, {:selected_steps, ["read"]})

    assert {:ok, receipt} =
             TestAgenticLoopFixtures.continue_budget(first.run, {:selected_steps, ["world"]})

    assert receipt.selected_step_refs == ["world"]

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    assert {:ok, stopped} = AgentRunService.state(run)

    new_candidates =
      for {:artifact_created, e} <- events,
          p <- e.payload.turn_result.adoption_state.pending,
          do: p.artifact_type

    assert new_candidates == [:world_setting]

    assert Enum.map(stopped.final_turn_result.plan_step_selection, & &1.step_ref) == [
             remaining["step_id"]
           ]

    assert stopped.run.consumed_budget.tool_calls == 2
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(stopped.stage_state.judgment_transcript)

    assert [%{call_id: rejected}] =
             for(
               m <- ir.messages,
               b <- m.blocks,
               b.type == "validation_result" and
                 b.reason_code == "budget_selection_scope_conflict",
               do: b
             )

    assert Enum.any?(ir.messages, fn m ->
             Enum.any?(m.blocks, &(&1.type == "tool_call" and &1.call_id == rejected))
           end)

    assert stopped.run.plan_version == first.run.plan_version

    assert Enum.map(stopped.run.plan.steps, & &1.step_id) == [
             "read",
             "world",
             remaining["step_id"]
           ]

    assert {:ok, _} = TestAgenticLoopFixtures.continue_budget(stopped.run, :next_step)

    final_events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert [{:artifact_created, last}] =
             Enum.filter(final_events, fn {t, _} -> t == :artifact_created end)

    [last_pending] = last.payload.turn_result.adoption_state.pending

    assert last_pending.artifact_type ==
             if(fault == :other_step, do: :world_setting, else: :character_seed)

    assert {:ok, final} = AgentRunService.state(run)
    assert final.run.consumed_budget.tool_calls == 3
    assert length(final.run.pending_artifact_refs) == 2
    assert length(NovelPersistence.WorkSessionRepo.adoption_inbox(work.id).pending_adoptions) == 2
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  for {lookup, selected_done?} <- [{"characters", true}, {"chapters", false}] do
    @tag :selected_read_binding
    test "作者只选第二个查角色步骤时，实际读取 #{lookup} 的回执只兑现授权范围", %{test: label} do
      {:ok, work} = NovelApplication.WorkService.create(%{title: Atom.to_string(label)})
      {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

      steps =
        Enum.map(
          [
            {"stats", "stats", "核对作品统计"},
            {"names", "characters", "此前待核对角色命名"},
            {"chosen", "characters", "本轮核对角色阵容"},
            {"chapters", "chapters", "下一轮再整理章节目录"}
          ],
          fn {id, facet, description} ->
            TestAgenticLoopFixtures.plan_step(id, "archive_read", description)
            |> Map.put("exploration_query", facet)
          end
        )

      world =
        TestAgenticLoopFixtures.plan_step("world", "world_building", "待审设定",
          kind: "act",
          write_intent: "tentative"
        )
        |> Map.put("artifact_type", "world_setting")

      plan = TestAgenticLoopFixtures.plan_tool_call_result("先核资料，再据此起草设定。", steps ++ [world])

      read = fn facet ->
        [
          TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
            action: "explore",
            explore_request: %{tool: "archive_read", query: facet}
          })
        ]
      end

      propose = [
        TestAgenticLoopFixtures.judgment_call("world_building", %{
          artifact_type: "world_setting",
          items: [%{item_id: "setting", title: "规则", body: "尚待核对。"}]
        })
      ]

      ask = [
        TestAgenticLoopFixtures.judgment_call("ask_author", %{
          question: "请确认下一次查档范围。",
          options: []
        })
      ]

      run =
        start!(
          work,
          session,
          [plan.tool_calls, read.("stats"), propose, read.(unquote(lookup)), ask],
          "先做统计；之后分别核对命名、角色阵容和章节，再给设定候选。", author_limits: %{max_steps: 1})

      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)
      assert {:ok, before} = AgentRunService.state(run)

      assert Enum.map(before.final_turn_result.plan_step_selection, & &1.step_ref) ==
               ~w(names chosen chapters world)

      assert {:ok, %{selected_step_refs: ["chosen"]}} =
               TestAgenticLoopFixtures.continue_budget(before.run, {:selected_steps, ["chosen"]})

      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)
      assert {:ok, after_read} = AgentRunService.state(run)
      assert after_read.run.consumed_budget.tool_calls == 2

      assert [%{structured_payload: actual}] =
               Enum.filter(
                 after_read.observations,
                 &(&1.structured_payload[:query] == unquote(lookup))
               )

      expected = if unquote(selected_done?), do: "chosen", else: nil
      assert get_in(actual, [:plan_read, :plan_step_ref]) == expected

      assert Enum.map(after_read.run.plan.steps, &{&1.step_id, &1.status}) == [
               {"stats", :done},
               {"names", :pending},
               {"chosen", if(unquote(selected_done?), do: :done, else: :pending)},
               {"chapters", :pending},
               {"world", :pending}
             ]
    end
  end

  defp start!(work, session, calls, goal, opts \\ []) do
    {:ok, seq} = Agent.start_link(fn -> calls end)

    execution = %NovelAgent.Provider.Execution{
      result_fn: fn _ ->
        action = Agent.get_and_update(seq, fn [now | rest] -> {now, rest} end)

        {content, calls} =
          case action do
            {:reply, text} -> {text, []}
            tools -> {"", tools}
          end

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           content,
           calls,
           TestAgenticLoopFixtures.unique_provider_call_id("pc-revise-terminal")
         )}
      end
    }

    parent = self()

    input =
      Map.merge(
        %{
          text: goal,
          work_id: work.id,
          workspace_id: work.id,
          session_id: session.id,
          turn_id: "turn-terminal-plan",
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2
        },
        Map.new(opts)
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    attrs =
      NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn e ->
        send(parent, {:agent_event, e.event_type, e})
      end)

    start =
      if spec.run_attrs.run_mode == :durable,
        do: &AgentRunService.start_durable/2,
        else: &AgentRunService.start_bounded/2

    assert {:ok, run} =
             start.(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_store: spec.interaction_store,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run)

    run
  end
end

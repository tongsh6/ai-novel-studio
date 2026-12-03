defmodule NovelApplication.AgenticPlanCompletedPrefixTest do
  use NovelPersistence.DataCase, async: false

  alias NovelApplication.{
    AgentRunService,
    AuthoringTranscript,
    DialoguePlanningService,
    TestAgenticLoopFixtures
  }

  alias NovelCommon.RequestIR

  test "实际完成的计划读取不得在修订时被删除，目标仍可调整剩余步骤" do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "计划读取保真"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    read =
      TestAgenticLoopFixtures.plan_step("read", "archive_read", "先核对已有角色")
      |> Map.put("exploration_query", "characters")

    second_read = %{read | "step_id" => "second-read", "description" => "再次核对已有角色"}

    world =
      TestAgenticLoopFixtures.plan_step("world", "world_building", "设定工作室",
        kind: "act",
        write_intent: "tentative"
      )
      |> Map.put("artifact_type", "world_setting")

    parent = self()
    counter = :counters.new(1, [])

    provider = %NovelAgent.Provider.Execution{
      result_fn: fn ir ->
        :counters.add(counter, 1, 1)
        index = :counters.get(counter, 1)
        send(parent, {:sent, index, ir})

        {content, calls} =
          case index do
            1 ->
              plan("agent_plan_draft", [read, second_read, world], "先查现有角色，再决定设定。")

            2 ->
              {"",
               [
                 TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
                   action: "explore",
                   explore_request: %{tool: "archive_read", query: "characters"}
                 })
               ]}

            3 ->
              plan("agent_plan_revision", [world], "只保留还没做完的设定。")

            4 ->
              plan(
                "agent_plan_revision",
                [read, %{world | "description" => "基于已核对的事实补充设定"}],
                "保留已完成的读取，调整待交付设定。"
              )

            5 ->
              {"",
               [
                 TestAgenticLoopFixtures.judgment_call("world_building", %{
                   artifact_type: "world_setting",
                   items: [%{item_id: "room", title: "店规", body: "入夜后闭店。"}]
                 })
               ]}

            6 ->
              {"设定已经交付，请审阅。", []}
          end

        {:ok,
         TestAgenticLoopFixtures.judgment_response(content, calls, "pc-read-revision-#{index}")}
      end
    }

    input = %{
      text: "先查现有角色，再修订计划并写一个本店设定。",
      work_id: work.id,
      workspace_id: work.id,
      session_id: session.id,
      turn_id: "turn-read-revision",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               provider
             )

    attrs =
      NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn e ->
        send(parent, {:agent_event, e.event_type, e})
      end)

    assert {:ok, run} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_store: spec.interaction_store,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run)
    assert_receive {:sent, 3, before_revision}, 5_000

    current_plan =
      NovelTest.TestProviderPrompt.scope_content(before_revision)["operation"]["current_plan"]

    assert Enum.map(current_plan["steps"], &{&1["step_id"], &1["status"]}) ==
             [{"read", "done"}, {"second-read", "pending"}, {"world", "pending"}]

    assert_receive {:sent, 4, corrected}, 5_000
    assert [page] = RequestIR.usable_observations(corrected)
    assert page.content["query"] == "characters"

    assert Enum.any?(corrected.messages, fn m ->
             Enum.any?(m.blocks, &(&1.type == "validation_result" and &1.status == "failed"))
           end)

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.replans == 1
    assert state.run.consumed_budget.provider_calls == 6
    assert state.run.consumed_budget.tool_calls == 2
    assert [{:plan_revised, _}] = Enum.filter(events, fn {t, _} -> t == :plan_revised end)
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  defp plan(tool, steps, summary) do
    result = TestAgenticLoopFixtures.plan_tool_call_result(summary, steps, tool_name: tool)
    {result.content, result.tool_calls}
  end
end

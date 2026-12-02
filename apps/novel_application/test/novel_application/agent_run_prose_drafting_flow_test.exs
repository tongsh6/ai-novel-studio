defmodule NovelApplication.AgentRunProseDraftingFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution

  alias NovelApplication.{
    AgentRunService,
    AuthoringTranscript,
    DialoguePlanningService,
    TestAgenticLoopFixtures,
    WorkService
  }

  alias NovelCommon.RequestIR
  alias NovelPersistence.{ProviderRunLog, WorkSessionRepo, WorkspaceContext}
  alias NovelTest.TestProviderPrompt

  test "先纠正坏计划，再核对实际作品目录：目标章不在作品时向作者问清，按真实请求计费" do
    parent = self()
    counter = :counters.new(1, [])
    goal = "请先核对我的章节目录，再接着第99章写；如果找不到，请告诉我做了什么并问我选哪一章。"
    question = "已核对当前作品的章节目录，没有找到第99章，也没有生成正文。请确认从哪一章继续？"

    execution = %Execution{
      result_fn: fn req ->
        :counters.add(counter, 1, 1)
        index = :counters.get(counter, 1)
        send(parent, {:request, req})
        {tool, args} = plan_lookup_response(index, question)
        call = %{id: "plan-lookup-#{index}", name: tool, arguments: args}
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-plan-lookup-#{index}")}
      end
    }

    {run, work} = start_prose_goal!(goal, execution)

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    [first, correction, lookup, answer] =
      for _ <- 1..4 do
        assert_receive {:request, req}
        req
      end

    assert Enum.all?([first, correction, lookup, answer], fn req ->
             TestProviderPrompt.author_text(req) == goal and req.system == first.system and
               req.run.run_id == run
           end)

    assert RequestIR.Tools.tool_choice(first) == "auto"
    assert RequestIR.Tools.tool_choice(correction) == "auto"
    assert [%{status: "failed"}] = receipts(correction, "plan-lookup-1")
    assert [%{status: "passed"}] = receipts(lookup, "plan-lookup-2")
    assert [page] = RequestIR.usable_observations(answer)
    assert page.content["tool"] == "archive_read"
    assert page.content["query"] == "chapters"
    assert page.status == "ok"
    assert page.coverage["kind"] == "directory"
    assert page.source_refs == []
    refute page.content["summary"] =~ "第99章"
    assert [{:plan_drafted, _}] = Enum.filter(events, fn {type, _} -> type == :plan_drafted end)

    assert [{:awaiting_author, event}] =
             Enum.filter(events, fn {type, _} -> type == :awaiting_author end)

    assert event.summary == question
    refute "writer_timeout" in event.reason_codes
    refute event.summary =~ "plan-lookup-1"
    refute_received {:request, _}
    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.consumed_budget.replans == 0
    assert state.run.consumed_budget.provider_calls == 4
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.pending_artifact_refs == []
    assert WorkSessionRepo.adoption_inbox(work).pending_adoptions == []
    assert ProviderRunLog.budget_usage(run) == %{consumed: 4, reserved: 0}
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  test "真实读取后传输失败保留已花额度和来源，不补造正文执行、复核或交付" do
    parent = self()

    exec = %Execution{
      result_fn: fn request ->
        case RequestIR.usable_observations(request) do
          [] ->
            call =
              TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
                action: "explore",
                explore_request: %{tool: "archive_read", query: "chapters"}
              })

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-before-outage")}

          [_actual_read] ->
            send(parent, :transport_failure)
            {:error, %{type: :provider_error, retryable: false, message: "上游传输失败"}}
        end
      end
    }

    {run, work} = start_prose_goal!("先查作品目录，再写正文草稿。", exec)
    events = NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.status == :failed
    assert state.run.consumed_budget.replans == 0
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.provider_calls == 1
    assert ProviderRunLog.budget_usage(run) == %{consumed: 1, reserved: 1}
    assert_received :transport_failure
    refute_received :transport_failure
    assert state.run.pending_artifact_refs == []
    assert WorkSessionRepo.adoption_inbox(work).pending_adoptions == []
    refute Enum.any?(events, fn {type, _} -> type in [:plan_revised, :artifact_created] end)
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert [observation] = RequestIR.usable_observations(ir)
    assert observation.content["tool"] == "archive_read"
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  defp plan_lookup_response(1, _question),
    do: {"agent_plan_draft", %{plan: %{steps: []}, author_reasoning: "先查目录。"}}

  defp plan_lookup_response(2, _question) do
    read =
      TestAgenticLoopFixtures.plan_step("read", "archive_read", "查看章节目录")
      |> Map.put("exploration_query", "chapters")

    %{tool_calls: [call]} = TestAgenticLoopFixtures.plan_tool_call_result("先核对章节目录。", [read])
    {"agent_plan_draft", call["arguments"]}
  end

  defp plan_lookup_response(3, _question),
    do:
      {"judgment_decision",
       %{action: "explore", explore_request: %{tool: "archive_read", query: "chapters"}}}

  defp plan_lookup_response(4, question), do: {"ask_author", %{question: question, options: []}}

  defp receipts(req, id) do
    for m <- req.messages, b <- m.blocks, b.type == "validation_result" and b.call_id == id, do: b
  end

  defp start_prose_goal!(text, execution) do
    {:ok, work} = WorkService.create(%{title: "缺章与故障不产正文"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()

    input = %{
      text: text,
      work_id: work.id,
      workspace_id: work.id,
      session_id: session.id,
      turn_id: "turn-prose-lookup",
      quality_provider_execution: %Execution{result_fn: fn _ -> flunk("没有正文候选，不应调用质量复核") end},
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    assert spec.run_attrs.profile_ref == "judgment_loop_v1"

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
    {run, work.id}
  end
end

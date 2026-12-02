defmodule NovelApplication.AgentRunProseContinuationTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.RequestIR
  alias NovelTest.TestProviderPrompt

  for {name, terminal} <- [
        {"prose_writing", :awaiting_author},
        {"character_design", :run_failed},
        {nil, :run_failed}
      ] do
    test "主 Agent 超时只按实际收到的正文调用身份停等 (#{inspect(name)})" do
      assert_interrupted_call(unquote(name), unquote(terminal))
    end
  end

  defp assert_interrupted_call(name, terminal) do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "正文在途超时"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()

    details =
      if name, do: %{observed_tool_call: %{id: "interrupted-native", name: name}}, else: %{}

    execution = %Execution{
      result_fn: fn ir ->
        assert Enum.any?(ir.tools, &(&1.name == "prose_writing"))
        send(parent, :provider_attempt)
        {:error, %{type: :timeout, retryable: false, details: details, message: "响应中断"}}
      end
    }

    input = %{
      text: "写第一章正文。",
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-timeout",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    attrs =
      NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    assert {:ok, run_id} =
             NovelApplication.AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    events = NovelApplication.TestAgentEventRelay.collect_agent_events_until(terminal, 2_000)
    event = NovelApplication.TestAssertions.find_event!(events, terminal)
    assert {:ok, state} = NovelApplication.AgentRunService.state(run_id)
    assert_receive :provider_attempt
    refute_received :provider_attempt
    usage = NovelPersistence.ProviderRunLog.budget_usage(run_id)
    assert usage.consumed + usage.reserved == 1
    assert state.run.consumed_budget.provider_calls == usage.consumed
    assert state.run.consumed_budget.tool_calls == 0
    assert state.run.pending_artifact_refs == []

    if terminal == :awaiting_author do
      assert event.summary =~ "正文写作调用超时"
      assert "writer_timeout" in event.reason_codes
      assert Enum.any?(state.observations, &(&1.source_ref == "interrupted-native"))

      assert {:ok, ir} =
               AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

      refute "interrupted-native" in RequestIR.call_ids(ir.messages)
    else
      refute "writer_timeout" in event.reason_codes
    end
  end

  test "本次请求未开放正文工具时，响应片段不能授予正文重试" do
    reason = %{
      type: :timeout,
      details: %{observed_tool_call: %{id: "unoffered", name: "prose_writing"}}
    }

    input = TestAgenticLoopFixtures.judgment_input(capabilities: [])

    execution = %Execution{
      result_fn: fn request ->
        refute Enum.any?(request.tools, &(&1.name == "prose_writing"))
        {:error, reason}
      end
    }

    assert {:error, ^reason, %{provider_call_count: 1}} =
             NovelApplication.JudgmentProtocol.request_judgment(execution, %{}, input)
  end

  for mode <- [:single, :continuing, :companions, :notification_only, :plan_done, :plan_open] do
    test "作者采纳只在本轮已履约后收束，未尽义务继续 (#{mode})" do
      exercise_adopted_feedback!(unquote(mode))
    end
  end

  defp exercise_adopted_feedback!(mode) do
    alias NovelApplication.{AgentRunService, AuthorActionCommit, TestChapterReadFixtures}
    alias NovelDomain.AuthorActionInput
    parent = self()
    {work, chapter} = TestChapterReadFixtures.seed_work_with_chapter("旧账", "小镇的钟声还没停。")
    ref = "chapter:#{chapter}"
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work)
    original = Application.get_env(:novel_web, :persistence, [])

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(original, :inject_real_persistence, true)
    )

    on_exit(fn -> Application.put_env(:novel_web, :persistence, original) end)

    execution = feedback_execution(parent, ref, mode)

    review = %Execution{
      result_fn: fn _ ->
        send(parent, {:review_started, self()})

        receive do
          :review_finished -> :ok
        after
          5_000 -> flunk("未释放受控质量复核")
        end

        call =
          TestAgenticLoopFixtures.judgment_call("report_quality_findings", %{
            findings: [
              %{
                quality_finding_id: "qf-m0",
                quality_gate_ref: "quality_gate.rule_consistency",
                validator_ref: "validator.rule_conflict",
                severity: "warn",
                action: "warn",
                summary: "门前动作缺少承接",
                reasoning: "应说明线索为何指向此处。",
                evidence_spans: [%{text: "翻开账簿"}],
                impact_scope: "paragraph",
                revision_scope: "paragraph",
                confidence: 0.92
              }
            ]
          })

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-m0-review")}
      end
    }

    input = %{
      text: "接着旧账写一段正文。",
      work_id: work,
      workspace_id: work,
      session_id: session.id,
      turn_id: "turn-m0",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
      quality_provider_execution: review
    }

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

    assert {:ok, run} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run)
    assert_receive {:review_started, worker}, 5_000
    assert :ok = AgentRunService.pause(run)
    assert_receive {:agent_event, :interrupt_requested, _}, 5_000
    send(worker, :review_finished)
    assert_receive {:agent_event, :run_paused, _}, 5_000
    assert {:ok, snapshot} = AgentRunService.state(run)
    source = snapshot.final_turn_result
    [entry | _] = source.adoption_state.pending

    if mode != :notification_only do
      action =
        Enum.find(
          source.available_actions,
          &(&1.action_type == "accept" and &1.target_ref == entry.artifact_id)
        )

      actor_input = %AuthorActionInput{
        input_id: "m0-input",
        source_turn_ref: source.turn_id,
        action_type: "accept",
        action_id: action.action_id,
        target_ref: entry.artifact_id,
        idempotency_key: action.idempotency_key
      }

      assert {:ok, %{status: "accepted"}, _} =
               AuthorActionCommit.execute(actor_input, %{work_id: work, session_id: session.id})
    end

    assert :ok = AgentRunService.notify_artifact_resolved(run, entry.artifact_id)
    assert_receive {:agent_event, :artifact_resolved, e}, 5_000
    assert entry.artifact_id in e.refs

    if mode == :single do
      assert {:ok, accepted} = AgentRunService.state(run)
      owner = accepted.run

      assert :review ==
               NovelApplication.ProseQualityDelivery.adopted_feedback_outcome(accepted, %{
                 owner
                 | run_id: "other-run"
               })

      assert :review ==
               NovelApplication.ProseQualityDelivery.adopted_feedback_outcome(accepted, %{
                 owner
                 | goal: %{owner.goal | version: owner.goal.version + 1}
               })

      assert :review ==
               NovelApplication.ProseQualityDelivery.adopted_feedback_outcome(
                 %{accepted | observations: []},
                 owner
               )

      assert :review ==
               NovelApplication.ProseQualityDelivery.adopted_feedback_outcome(
                 put_in(
                   accepted,
                   [:final_turn_result, :trace_summary, :quality_review_source],
                   nil
                 ),
                 owner
               )
    end

    assert :ok = AgentRunService.resume(run)

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert {:ok, finished} = AgentRunService.state(run)

    case mode do
      done when done in [:single, :plan_done] ->
        assert finished.run.consumed_budget.provider_calls ==
                 snapshot.run.consumed_budget.provider_calls

        refute_received {:feedback_called, _}

        assert Enum.any?(events, fn {_type, e} -> "author_adopted_candidate" in e.reason_codes end)

      :continuing ->
        assert_received :continued_goal
        refute_received {:feedback_called, _}

      :plan_open ->
        assert_received :remaining_world
        assert_received :continued_goal
        assert length(finished.run.pending_artifact_refs) == 1

        assert finished.run.consumed_budget.provider_calls ==
                 snapshot.run.consumed_budget.provider_calls + 2

      _ ->
        assert_receive {:feedback_called, feedback}
        refute feedback["revision_allowed"]

        assert finished.run.consumed_budget.provider_calls ==
                 snapshot.run.consumed_budget.provider_calls + 1
    end
  end

  defp feedback_execution(parent, ref, mode) do
    %Execution{
      result_fn: fn req ->
        feedback = TestProviderPrompt.scope_content(req)["operation"]["quality_feedback"]

        calls =
          for message <- req.messages,
              block <- message.blocks,
              block.type == "tool_call",
              do: block.name

        cond do
          feedback ->
            send(parent, {:feedback_called, feedback})
            {:ok, TestAgenticLoopFixtures.judgment_response("当前运行已结束，保留此前候选。", [], "pc-feedback")}

          mode in [:plan_open, :plan_done] and calls == [] ->
            feedback_plan(ref, mode)

          world_still_requested?(mode, calls) ->
            assert Enum.any?(req.tools, &(&1.name == "world_building"))
            send(parent, :remaining_world)

            call =
              TestAgenticLoopFixtures.judgment_call("world_building", %{
                artifact_type: "world_setting",
                items: [%{item_id: "world", title: "账页的规矩", body: "墨迹不会在雨里褪色。"}]
              })

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-m0-world")}

          "prose_writing" in calls ->
            send(parent, :continued_goal)
            {:ok, TestAgenticLoopFixtures.judgment_response("此前要求已处理。", [], "pc-m0-finish")}

          true ->
            delivered_prose(req, ref, mode)
        end
      end
    }
  end

  defp world_still_requested?(:plan_open, calls),
    do: "prose_writing" in calls and "world_building" not in calls

  defp world_still_requested?(_, _), do: false

  defp feedback_plan(ref, mode) do
    prose =
      TestAgenticLoopFixtures.plan_step("prose", "prose_writing", "续写目标章",
        kind: "act",
        write_intent: "tentative",
        authoring_intent: "continuation",
        target_chapter_ref: ref
      )

    world =
      TestAgenticLoopFixtures.plan_step("world", "world_building", "生成相关设定",
        kind: "act",
        write_intent: "tentative"
      )
      |> Map.put("artifact_type", "world_setting")

    steps = if mode == :plan_done, do: [prose], else: [prose, world]
    packet = TestAgenticLoopFixtures.plan_tool_call_result("先完成旧账正文。", steps)
    {:ok, TestAgenticLoopFixtures.judgment_response("", packet.tool_calls, "pc-m0-plan")}
  end

  defp delivered_prose(req, ref, mode) do
    case RequestIR.usable_observations(req) do
      [] ->
        call =
          TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
            action: "explore",
            explore_request: %{tool: "chapter_read", query: Jason.encode!(%{chapter_ref: ref})}
          })

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-m0-read")}

      [read] ->
        args = %{
          authoring_intent: "continuation",
          target_chapter_ref: ref,
          items: [%{item_id: "m0-prose", title: "旧账", body: "他翻开账簿，灯一直亮着。"}],
          self_report: %{used_context_refs: [read.content["observation_ref"]]},
          continue_after_delivery: mode == :continuing
        }

        args =
          if mode == :companions,
            do:
              Map.put(args, :companion_artifacts, [
                %{
                  item_id: "m0-rule",
                  artifact_type: "world_rule_seed",
                  title: "账页",
                  body: "雨水不能漂洗这些墨迹。",
                  rationale: "留作设定。"
                }
              ]),
            else: args

        call = TestAgenticLoopFixtures.judgment_call("prose_writing", args)
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-m0-prose")}
    end
  end

  test "continuation keeps supplied facts separate from linked plan and observation evidence" do
    parent = self()
    author_text = "继续完成当前章正文。"

    execution = %Execution{
      result_fn: fn request ->
        assert Enum.any?(
                 RequestIR.Tools.tool_specs(request),
                 &(&1.name == "agent_plan_revision")
               )

        send(parent, {:continuation_lineage_request, request})
        text = "我先停下来，需要作者确认后继续。"

        calls =
          TestAgenticLoopFixtures.native_tool_calls("ask_author", %{
            "question" => text,
            "options" => []
          })

        {:ok,
         %{
           content: "",
           tool_calls: calls,
           provider_output: %ProviderOutput{
             provider_run_ref:
               TestAgenticLoopFixtures.unique_provider_call_id("prun-continuation"),
             provider_call_ref:
               TestAgenticLoopFixtures.unique_provider_call_id("pcall-continuation"),
             status: :ok,
             content: %{text: "", tool_calls: calls}
           }
         }}
      end
    }

    input = TestAgenticLoopFixtures.judgment_input()
    base_run = input.options[:plan_run]

    {:ok, plan} =
      NovelDomain.AgentPlan.new(%{
        plan_id: "plan-continuation-lineage",
        run_ref: base_run.run_id,
        steps: [
          %{
            step_id: "context-completed",
            kind: :explore,
            status: :completed,
            description: "读取正文写作上下文",
            target_tool_ref: "context_assemble"
          }
        ]
      })

    run = %{
      base_run
      | plan: plan,
        plan_ref: plan.plan_id,
        plan_version: 1,
        goal: %{text: author_text, version: 1}
    }

    previous =
      AuthoringTranscript.new(run,
        base_text: "已实际提供的作品背景。",
        base_refs: [%{ref: "work:supplied-base", version: 3}],
        author_text: author_text,
        author_turn_ref: "turn-continuation-lineage",
        tools: NovelApplication.JudgmentToolContract.tools(:judgment)
      )
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block(
          "judgment_decision",
          %{
            "action" => "explore",
            "author_reasoning" => "读取第一章正文，核对已写内容。",
            "explore_request" => %{"tool" => "chapter_read", "query" => "第01章"}
          },
          "call-actually-read"
        )
      ])
      |> AuthoringTranscript.append_observation("call-actually-read", %{
        status: "ok",
        source_refs: [%{ref: "chapter:actually-read", version: 2}],
        content: %{text: "正文中已读到的真实事实。"}
      })

    assert {:ok, previous_ir} = AuthoringTranscript.to_request_ir(previous)

    observations =
      Enum.map(1..8, fn index ->
        {:ok, observation} =
          NovelDomain.AgentObservation.new(%{
            observation_id: "obs-linked-#{index}",
            run_ref: run.run_id,
            step_ref: "step-linked-#{index}",
            observation_type: :custom,
            source_ref: "source:linked-#{index}",
            summary: "观察摘要 #{index}",
            evidence_refs: ["evidence:unread-#{index}"]
          })

        observation
      end)

    replay_input =
      %{
        input
        | author_text: author_text,
          source_input_ref: "turn-continuation-lineage",
          options: [plan_run: run]
      }
      |> Map.merge(%{
        transcript: previous,
        observations: observations,
        stage_state: %{agent_plan_cursor: 1}
      })

    assert {:halt, %{action: "await_author"}, meta} =
             TestAgenticLoopFixtures.revision_exchange(replay_input, execution)

    assert_receive {:continuation_lineage_request, request}
    refute_receive {:continuation_lineage_request, _}, 10

    assert request.refs.base_refs == previous_ir.refs.base_refs
    assert request.refs.observation_refs == previous_ir.refs.observation_refs
    assert Enum.take(request.messages, length(previous_ir.messages)) == previous_ir.messages

    scope = TestProviderPrompt.scope_content(request)

    assert Enum.map(scope["context"]["observations"], & &1["summary"]) ==
             Enum.map(1..8, &"观察摘要 #{&1}")

    scope_message = request.messages |> Enum.filter(&(&1.role == "scope_update")) |> List.last()
    scope_refs = Enum.map(scope_message.source_refs, & &1.ref)
    base_refs = Enum.map(request.refs.base_refs, & &1.ref)
    observed_refs = Enum.map(request.refs.observation_refs, & &1.ref)

    linked_refs =
      [run.plan_ref | Enum.flat_map(observations, &[&1.observation_id | &1.evidence_refs])]

    for ref <- linked_refs do
      assert ref in scope_refs
      refute ref in base_refs
      refute ref in observed_refs
    end

    transcript = meta.judgment_transcript

    assert {:ok, _} =
             transcript
             |> AuthoringTranscript.declare_used_refs([
               "work:supplied-base",
               "chapter:actually-read"
             ])
             |> AuthoringTranscript.to_request_ir()

    assert {:error, {:used_refs_out_of_scope, ["plan-continuation-lineage", "evidence:unread-1"]}} =
             transcript
             |> AuthoringTranscript.declare_used_refs([run.plan_ref, "evidence:unread-1"])
             |> AuthoringTranscript.to_request_ir()
  end
end

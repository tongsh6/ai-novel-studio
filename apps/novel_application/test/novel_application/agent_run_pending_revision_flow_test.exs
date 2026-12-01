defmodule NovelApplication.AgentRunPendingRevisionFlowTest do
  @moduledoc """
  B71 CP4b：真实 AgentRun + DialoguePlanningService 的候选修订接线回归。

  只证明 run snapshot/预算/会话确实进入 pending_artifact_step，且该步返回的
  canonical transcript 不会被 planner 的旧 metadata 覆盖；不冒充真实 UI/实模。
  """

  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Test.Provider.SliceVerify

  alias NovelApplication.{
    ArtifactAssembler,
    DialoguePlanningService,
    TestAgenticLoopFixtures,
    TestAuthoringSessionFixtures,
    TurnResultBuilder,
    WorkService
  }

  alias NovelApplication.AgentRunService

  alias NovelCommon.RequestIR.Observation
  alias NovelCommon.RequestIR.Tools, as: RequestTools
  alias NovelDomain.DialogueFrame
  alias NovelPersistence.{AgentRunLog, MemoryLog, ProviderRunLog, WorkSessionRepo}

  setup do
    {:ok, work} = WorkService.create(%{title: "B71 修订接线"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)

    %{work: work, session: session}
  end

  test "主 Agent 直接提交候选局部修订，拒绝越界后原范围保真且不调用 Writer", c do
    base = "第一段文字。\r\n\r\n第二段文字。\n\n“改第一段”是书中的一句台词。\n\t"
    valid = "第一段文字。\r\n\r\n第二段新文字。\n\n“改第一段”是书中的一句台词。\n\t"
    goal = "把第二段改成第二段新文字，原稿中的改第一段只是台词，其余保留。"
    [first, second, _third] = NovelPersistence.LocalizedRevision.segment(base)

    artifact_id = record_pending_candidate(c, base)
    parent = self()
    revision_calls = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn prompt ->
        tool_names =
          prompt
          |> Map.get(:tools, [])
          |> Enum.map(&(Map.get(&1, :name) || Map.get(&1, "name")))

        cond do
          "judgment_decision" in tool_names ->
            assert "revise_pending_artifact" in tool_names
            send(parent, {:main_system, prompt.system})
            pages = Observation.current_turn_observations(prompt)

            if pages == [] do
              send(parent, {:provider_call, :explore})

              {:ok,
               %NovelAgent.Provider.Result{
                 content: "",
                 tool_calls:
                   TestAgenticLoopFixtures.native_tool_calls("judgment_decision", %{
                     "action" => "explore",
                     "explore_request" => %{
                       "tool" => "session_adoptions",
                       "query" => Jason.encode!(%{artifact_ref: artifact_id, offset: 0})
                     }
                   }),
                 provider_call_ref: "pcall-run-candidate-read"
               }}
            else
              [page] = pages
              assert page.coverage["artifact_ref"] == artifact_id

              assert Enum.any?(
                       page.content["target_segments"],
                       &(&1["segment_id"] == second.segment_id)
                     )

              :counters.add(revision_calls, 1, 1)
              count = :counters.get(revision_calls, 1)
              send(parent, {:provider_call, {:revision, count, tool_names}})
              send(parent, {:source_observation, page.content["observation_ref"]})

              arguments = %{
                pending_artifact_ref: artifact_id,
                modification_scope: "target_segments",
                target_segment_ids: [second.segment_id],
                self_report: %{used_context_refs: [page.content["observation_ref"]]},
                items: [
                  %{
                    item_id: "agent-run-revision-#{count}",
                    title: "修订稿",
                    body: "第二段新文字。",
                    target_segment_ids: [
                      if(count == 1, do: first.segment_id, else: second.segment_id)
                    ],
                    rationale: nil
                  }
                ]
              }

              {:ok,
               %NovelAgent.Provider.Result{
                 content: "",
                 tool_calls:
                   TestAgenticLoopFixtures.native_tool_calls("revise_pending_artifact", arguments),
                 provider_call_ref: "pcall-run-revision-#{count}"
               }}
            end

          "submit_tentative_artifact" in tool_names ->
            flunk("普通待采纳正文修订不得调用独立 Writer")

          true ->
            flunk("unexpected provider call tools: #{inspect(tool_names)}")
        end
      end
    }

    evaluator = %Execution{
      result_fn: fn prompt ->
        assert RequestTools.tool_choice(prompt) == "report_quality_findings"
        send(parent, {:review_system, prompt.system})

        assert NovelTest.TestProviderPrompt.scope_content(prompt)["operation"]["prose_text"] ==
                 valid

        send(parent, {:provider_call, :evaluator})

        {:ok,
         %NovelAgent.Provider.Result{
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
               "findings" => []
             }),
           provider_call_ref: "pcall-run-evaluator"
         }}
      end
    }

    context_fetcher = fn workspace_id, _author_text, _session_id ->
      {:ok, shown} = NovelApplication.WorkSessionService.show(c.work.id, c.session.id)

      {:ok,
       %NovelDomain.DialogueContext{
         work_id: workspace_id,
         current_work_snapshot: nil,
         conversation_summary: nil,
         memory_summary: nil,
         open_behavior_summary: nil,
         structured_chapters: [],
         interaction_state: %{
           pending_adoptions: shown.pending_adoptions,
           resolved_adoptions: shown.resolved_adoptions
         },
         source_status: %{
           work: :empty,
           conversation: :empty,
           memory: :empty,
           behavior: :empty,
           chapters: :empty,
           interaction: :ok
         }
       }}
    end

    input = %{
      text: goal,
      workspace_id: c.work.id,
      work_id: c.work.id,
      session_id: c.session.id,
      turn_id: "turn-agent-run-pending-revision",
      quality_provider_execution: evaluator
    }

    assert {:ok, spec} = DialoguePlanningService.plan_agent_run(input, context_fetcher, execution)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               next_step_planner: spec.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:provider_call, :explore}, 3_000
    assert_receive {:provider_call, {:revision, 1, _tools}}, 3_000
    assert_receive {:provider_call, {:revision, 2, _tools}}, 3_000
    assert_receive {:provider_call, :evaluator}, 3_000
    assert_receive {:agent_event, :run_completed, _event}, 5_000

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 4
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.tool_calls == 2
    assert_receive {:main_system, first_system}
    assert_receive {:main_system, ^first_system}
    assert_receive {:main_system, ^first_system}
    assert_receive {:review_system, ^first_system}
    transcript = state.stage_state.judgment_transcript

    tool_names =
      for message <- transcript.messages,
          block <- message.blocks,
          block.type == "tool_call",
          do: block.name

    assert "judgment_decision" in tool_names
    assert Enum.count(tool_names, &(&1 == "revise_pending_artifact")) == 2
    refute "submit_tentative_artifact" in tool_names
    assert Enum.count(tool_names, &(&1 == "report_quality_findings")) == 1

    assert Enum.any?(
             transcript.messages,
             &match?(
               %{role: "user", provenance: "author", blocks: [%{type: "text", text: ^goal}]},
               &1
             )
           )

    validations =
      for message <- transcript.messages,
          block <- message.blocks,
          block.type == "validation_result",
          do: block

    assert Enum.any?(
             validations,
             &(&1.reason_code == "native_candidate_invalid" and &1.status == "failed")
           )

    assert Enum.any?(
             validations,
             &(&1.reason_code == "tentative_artifact_validated" and &1.status == "passed")
           )

    assert Map.get(state.stage_state, :pending_artifact_request) == nil
    assert Map.get(state.stage_state, :pending_artifact_tool) == nil
    assert Map.get(state.stage_state, :judgment_settled) == "completed"

    [pending] = state.run.pending_artifact_refs
    assert is_binary(pending)

    # 内部 canonical 留在 stage_state；作者侧最终 TurnResult 不得夹带私有会话。
    assert get_in(state.final_turn_result, [:trace_summary, :reply_record, :observation_refs]) ==
             [artifact_id]

    refute_private_keys(state.final_turn_result)
    assert state.run.consumed_budget.provider_calls == 4
    assert state.final_turn_result.quality_review.review_status == "completed"

    assert state.final_turn_result.trace_summary.evaluator_provider_call_ref ==
             "pcall-run-evaluator"

    assert_receive {:source_observation, source}
    assert_receive {:source_observation, ^source}
    trace = state.final_turn_result.trace_summary
    assert trace.used_context_refs == [source]
    assert trace.execution_source_observation_refs == [source]
    assert trace.used_context_refs_validation == "ok"
    assert trace.used_context_refs_provider_call_ref == "pcall-run-revision-2"

    assert state.final_turn_result.trace_summary.quality_review_source.artifact_ref == pending
    [entry] = state.final_turn_result.adoption_state.pending
    assert NovelApplication.TurnInteractionService.artifact_body(entry) == valid
    assert entry.payload.revision_of == artifact_id
    [item] = entry.payload.items
    assert item.title == "候选"
    refute Map.has_key?(item, :target_segment_ids)
    {:ok, shown} = NovelApplication.WorkSessionService.show(c.work.id, c.session.id)
    source = Enum.find(shown.pending_adoptions, &(&1.artifact_id == artifact_id))
    assert NovelApplication.TurnInteractionService.artifact_body(source) == base

    refute_receive {:provider_call, :evaluator}, 50
  end

  for outcome <- [:invalid_refs, :valid_whole] do
    @tag outcome: outcome
    test "主 Agent 整份候选提交与真实引用资格 #{outcome}", %{outcome: outcome} = c do
      base = "第一段文字。\n\n第二段文字。\n\n第三段文字。"
      body = "第一段新文字。\n\n第二段新文字。\n\n第三段新文字。"
      goal = "请通读后重写整份候选，先不要保存。"

      artifact_id = record_pending_candidate(c, base)
      parent = self()

      execution = %Execution{
        result_fn: fn prompt ->
          tool_names =
            prompt
            |> Map.get(:tools, [])
            |> Enum.map(&(Map.get(&1, :name) || Map.get(&1, "name")))

          cond do
            "judgment_decision" in tool_names ->
              assert "revise_pending_artifact" in tool_names

              case Observation.current_turn_observations(prompt) do
                [] ->
                  send(parent, {:provider_call, :explore})

                  {:ok,
                   %NovelAgent.Provider.Result{
                     content: "",
                     tool_calls:
                       TestAgenticLoopFixtures.native_tool_calls("judgment_decision", %{
                         "action" => "explore",
                         "explore_request" => %{
                           "tool" => "session_adoptions",
                           "query" => Jason.encode!(%{artifact_ref: artifact_id, offset: 0})
                         }
                       }),
                     provider_call_ref: "pcall-failure-read"
                   }}

                [page] ->
                  assert page.content["summary"] == base
                  send(parent, {:provider_call, :revision})

                  arguments = %{
                    pending_artifact_ref: artifact_id,
                    modification_scope: "whole_candidate",
                    items: [
                      %{
                        item_id: "agent-run-whole-revision",
                        title: "修订稿",
                        body: body,
                        rationale: nil
                      }
                    ]
                  }

                  arguments =
                    Map.put(arguments, :self_report, %{
                      used_context_refs:
                        if(outcome == :invalid_refs,
                          do: ["observation:not-supplied"],
                          else: [page.content["observation_ref"]]
                        )
                    })

                  {:ok,
                   %NovelAgent.Provider.Result{
                     content: "",
                     tool_calls:
                       TestAgenticLoopFixtures.native_tool_calls(
                         "revise_pending_artifact",
                         arguments
                       ),
                     provider_call_ref:
                       "pcall-whole-revision-#{System.unique_integer([:positive])}"
                   }}
              end

            "submit_tentative_artifact" in tool_names ->
              flunk("普通候选不得回退到 Writer")

            true ->
              flunk("unexpected provider call tools: #{inspect(tool_names)}")
          end
        end
      }

      context_fetcher = fn workspace_id, _author_text, _session_id ->
        {:ok, shown} = NovelApplication.WorkSessionService.show(c.work.id, c.session.id)

        {:ok,
         %NovelDomain.DialogueContext{
           work_id: workspace_id,
           current_work_snapshot: nil,
           conversation_summary: nil,
           memory_summary: nil,
           open_behavior_summary: nil,
           structured_chapters: [],
           interaction_state: %{
             pending_adoptions: shown.pending_adoptions,
             resolved_adoptions: shown.resolved_adoptions
           },
           source_status: %{
             work: :empty,
             conversation: :empty,
             memory: :empty,
             behavior: :empty,
             chapters: :empty,
             interaction: :ok
           }
         }}
      end

      input = %{
        text: goal,
        workspace_id: c.work.id,
        work_id: c.work.id,
        session_id: c.session.id,
        quality_provider_execution: %Execution{
          result_fn: fn _prompt ->
            assert outcome == :valid_whole
            send(parent, {:provider_call, :evaluator})

            {:ok,
             %NovelAgent.Provider.Result{
               content: "",
               tool_calls:
                 TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
                   "findings" => []
                 }),
               provider_call_ref: "pcall-whole-review"
             }}
          end
        },
        turn_id: "turn-agent-run-pending-failure"
      }

      assert {:ok, spec} =
               DialoguePlanningService.plan_agent_run(input, context_fetcher, execution)

      assert {:ok, run_id} =
               AgentRunService.start_bounded(
                 NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                   send(parent, {:agent_event, event.event_type, event})
                 end),
                 interaction_input: spec.interaction_input,
                 next_step_planner: spec.next_step_planner
               )

      _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

      assert_receive {:provider_call, :explore}, 3_000
      assert_receive {:provider_call, :revision}, 3_000

      if outcome == :invalid_refs do
        assert_receive {:provider_call, :revision}, 3_000
        assert_receive {:agent_event, :run_failed, _event}, 5_000
        refute_received {:agent_event, :run_completed, _}
      else
        assert_receive {:provider_call, :evaluator}, 3_000
        assert_receive {:agent_event, :run_completed, _event}, 5_000
      end

      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.consumed_budget.provider_calls == 3
      assert state.run.profile_ref == "judgment_loop_v1"
      transcript = state.stage_state.judgment_transcript
      tool_names = for call <- transcript_blocks(transcript, "tool_call"), do: call.name
      assert Enum.count(tool_names, &(&1 == "judgment_decision")) == 1
      refute "submit_tentative_artifact" in tool_names

      if outcome == :invalid_refs do
        assert state.run.status == :failed
        assert state.run.consumed_budget.tool_calls == 1
        assert Enum.count(tool_names, &(&1 == "revise_pending_artifact")) == 2
        validations = transcript_blocks(transcript, "validation_result")

        assert Enum.count(
                 validations,
                 &(&1.reason_code == "native_candidate_invalid" and &1.status == "failed")
               ) == 2

        assert state.run.pending_artifact_refs == []
      else
        assert state.run.status == :completed
        assert state.run.consumed_budget.tool_calls == 2
        assert Enum.count(tool_names, &(&1 == "revise_pending_artifact")) == 1
        [entry] = state.final_turn_result.adoption_state.pending
        assert entry.payload.revision_of == artifact_id
        assert NovelApplication.TurnInteractionService.artifact_body(entry) == body
      end

      assert length(Enum.filter(transcript.messages, &(&1.role == "assistant"))) == 3
      assert is_map(state.final_turn_result)
      refute_private_keys(state.final_turn_result)
      {:ok, shown} = NovelApplication.WorkSessionService.show(c.work.id, c.session.id)
      source = Enum.find(shown.pending_adoptions, &(&1.artifact_id == artifact_id))
      assert NovelApplication.TurnInteractionService.artifact_body(source) == base
    end
  end

  describe "真实 Gateway 判断负例" do
    setup do
      old_extra = Application.get_env(:novel_agent, :extra_providers)
      old_log_dir = Application.get_env(:novel_telemetry, :llm_log_dir)
      old_invalid_ref = System.get_env("SLICE_VERIFY_PENDING_INVALID_REF")

      dir =
        Path.join(
          System.tmp_dir!(),
          "b71-judgment-failure-#{System.unique_integer([:positive, :monotonic])}"
        )

      Application.put_env(
        :novel_agent,
        :extra_providers,
        Map.put(old_extra || %{}, :slice_verify, SliceVerify)
      )

      Application.put_env(:novel_telemetry, :llm_log_dir, dir)
      System.put_env("SLICE_VERIFY_PENDING_INVALID_REF", "1")

      on_exit(fn ->
        restore_app_env(:novel_agent, :extra_providers, old_extra)
        restore_app_env(:novel_telemetry, :llm_log_dir, old_log_dir)
        restore_env("SLICE_VERIFY_PENDING_INVALID_REF", old_invalid_ref)
        File.rm_rf(dir)
      end)

      %{dir: dir}
    end

    test "两次非法 pending ref 的真实 run 失败后 DB/ProviderRun/同次日志保留同一会话", c do
      base = "第一段文字。\n第二段文字。"
      goal = "请修改现有候选 B71_INVALID_PENDING_REF：保留其余内容。"
      artifact_id = record_pending_candidate(c, base)
      parent = self()

      execution =
        Execution.dependency(
          provider: :slice_verify,
          model: "fixture-model",
          purpose: :planner
        )

      context_fetcher = fn workspace_id, _author_text, _session_id ->
        {:ok, shown} = NovelApplication.WorkSessionService.show(c.work.id, c.session.id)

        {:ok,
         %NovelDomain.DialogueContext{
           work_id: workspace_id,
           current_work_snapshot: nil,
           conversation_summary: nil,
           memory_summary: nil,
           open_behavior_summary: nil,
           structured_chapters: [],
           interaction_state: %{
             pending_adoptions: shown.pending_adoptions,
             resolved_adoptions: shown.resolved_adoptions
           },
           source_status: %{
             work: :empty,
             conversation: :empty,
             memory: :empty,
             behavior: :empty,
             chapters: :empty,
             interaction: :ok
           }
         }}
      end

      input = %{
        text: goal,
        workspace_id: c.work.id,
        work_id: c.work.id,
        session_id: c.session.id,
        turn_id: "turn-b71-judgment-failure"
      }

      assert {:ok, spec} =
               DialoguePlanningService.plan_agent_run(input, context_fetcher, execution)

      assert {:ok, run_id} =
               AgentRunService.start_bounded(
                 NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                   send(parent, {:agent_event, event.event_type, event})
                 end),
                 interaction_input: spec.interaction_input,
                 next_step_planner: spec.next_step_planner
               )

      run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

      assert_receive {:agent_event, :run_failed, failed}, 5_000
      refute_received {:agent_event, :artifact_created, _}
      refute_received {:agent_event, :run_completed, _}

      assert {:ok, state} = AgentRunService.state(run_id)
      :ok = NovelApplication.TestAgentRunCleanup.release_run(run_pid)
      assert state.run.status == :failed
      assert state.run.consumed_budget.provider_calls == 2
      assert state.run.consumed_budget.tool_calls == 0
      assert state.run.pending_artifact_refs == []

      # 真实 DB 私有列不是 null；canonical 与 ProviderRun/同次日志引用同一批调用。
      run = AgentRunLog.get_run(run_id)
      assert run.status == "failed"
      transcript = TestAuthoringSessionFixtures.persisted_transcript(run)
      assert transcript.run.run_id == run_id

      assistants =
        Enum.filter(transcript.messages, &(Map.get(&1, :role) == "assistant"))

      assert length(assistants) == 2

      calls = transcript_blocks(transcript, "tool_call")
      assert length(calls) == 2
      assert Enum.all?(calls, &(&1.name == "judgment_decision"))

      # 显式受控注入：目标目录里存在合法候选，provider 在 env+标记下返回一个
      # 非空但不在真实 targets 中的 ref。这样失败仍来自产品 ref 校验，而不是
      # 旧 fixture 的误路由/null target。
      invalid_refs = Enum.map(calls, & &1.arguments["pending_artifact_ref"])
      assert Enum.all?(invalid_refs, &is_binary/1)
      assert Enum.all?(invalid_refs, &(&1 != artifact_id))
      assert length(Enum.uniq(invalid_refs)) == 1

      refute Enum.any?(calls, &(&1.name == "submit_tentative_artifact"))

      validations = transcript_blocks(transcript, "validation_result")
      assert length(validations) == 2
      assert Enum.all?(validations, &(&1.status == "failed"))
      assert Enum.all?(validations, &(&1.reason_code == "target_not_available"))
      assert Enum.map(validations, & &1.call_id) == Enum.map(calls, & &1.call_id)

      provider_runs = ProviderRunLog.list_runs(run_id)
      assert length(provider_runs) == 2
      assert Enum.all?(provider_runs, &(&1.purpose == "planner" and &1.status == "completed"))

      provider_refs = Enum.map(provider_runs, & &1.provider_call_ref)
      assert Enum.sort(provider_refs) == Enum.sort(Enum.map(assistants, & &1.provider_call_ref))

      records = llm_records(c.dir)
      assert length(records) == 2
      assert Enum.all?(records, &(&1["provider"] == "slice_verify"))
      assert Enum.sort(Enum.map(records, & &1["provider_call_ref"])) == Enum.sort(provider_refs)

      # 作者可见事件/TurnResult 不含私有会话或私有marker；零 writer/canon。
      assert failed.reason_codes == ["step_failed"]
      refute inspect(failed.payload) =~ "B71_INVALID_PENDING_REF"
      refute inspect(failed.payload) =~ "judgment_transcript"
      assert is_map(state.final_turn_result)
      refute inspect(state.final_turn_result) =~ "B71_INVALID_PENDING_REF"
      refute inspect(state.final_turn_result) =~ "judgment_transcript"

      truthfulness = failed.payload.turn_result.truthfulness
      refute truthfulness.tool_called
      refute truthfulness.artifact_adopted
      refute truthfulness.production_write_performed

      assert {:ok, shown} = NovelApplication.WorkSessionService.show(c.work.id, c.session.id)
      assert Enum.any?(shown.pending_adoptions, &(&1[:adoption_status] == "TENTATIVE"))
    end
  end

  defp transcript_blocks(%{messages: messages}, type) do
    for message <- messages,
        block <- message.blocks,
        Map.get(block, :type) == type,
        do: block
  end

  defp llm_records(dir) do
    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

    if File.exists?(path) do
      path
      |> File.stream!()
      |> Enum.map(&Jason.decode!/1)
    else
      []
    end
  end

  defp restore_app_env(app, key, nil), do: Application.delete_env(app, key)
  defp restore_app_env(app, key, value), do: Application.put_env(app, key, value)

  defp restore_env(name, nil), do: System.delete_env(name)
  defp restore_env(name, value), do: System.put_env(name, value)

  @private_turn_result_keys ~w(
    stage_state judgment_transcript request_ir provider_session provider_result
    reasoning_content provider_state raw_arguments call_ids base_refs
    observation_refs used_refs
  )

  defp refute_private_keys(value, path \\ [])

  defp refute_private_keys(value, ["trace_summary", "reply_record", "observation_refs"]) do
    # 公开来源坐标不等于内部 RequestIR 观察块；调用方断言精确 ref。
    assert is_list(value) and Enum.all?(value, &is_binary/1)
  end

  defp refute_private_keys(value, path) do
    refute List.last(path) in @private_turn_result_keys,
           "作者可见 TurnResult 泄露私有键 #{Enum.join(path, ".")}"

    cond do
      is_map(value) ->
        Enum.each(value, fn {key, child} ->
          refute_private_keys(child, path ++ [to_string(key)])
        end)

      is_list(value) ->
        value
        |> Enum.with_index()
        |> Enum.each(fn {child, index} ->
          refute_private_keys(child, path ++ [Integer.to_string(index)])
        end)

      true ->
        :ok
    end
  end

  defp record_pending_candidate(c, body) do
    item = %{item_id: "item-agent-run-revision", title: "候选", body: body, rationale: nil}
    turn_id = "turn-pending-agent-run-revision"

    tool_result = %NovelCommon.Contracts.ToolResult{
      tool_result_id: "tr-agent-run-revision",
      tool_request_ref: "tq-agent-run-revision",
      tool_name: "prose_writing",
      status: :succeeded,
      output: %{
        artifact_type: :prose_fragment,
        item_count: 1,
        items: [item],
        companion_item_count: 0,
        companion_artifacts: []
      },
      artifact_refs: [item.item_id],
      state_delta: [],
      usage: %{duration_ms: 0, tool: "prose_writing", version: "1.0.0"},
      trace_refs: [],
      completed_at: DateTime.utc_now()
    }

    {:ok, artifact_set} = ArtifactAssembler.assemble(tool_result, turn_id)

    frame = %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-agent-run-revision",
      turn_id: turn_id,
      workspace_id: c.work.id,
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{author_input_ref: turn_id},
      dialogue_goal: %{summary: "生成候选"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "候选待采纳"},
      evidence_summary: %{},
      uncertainty: []
    }

    result = TurnResultBuilder.build(frame, %{}, [], nil, nil, artifact_set)

    {:ok, _} =
      MemoryLog.record(%{
        workspace_id: c.work.id,
        session_id: c.session.id,
        turn_id: result.turn_id,
        role: "assistant",
        content: %{text: result.assistant_message.text, turn_result: result},
        source_ref: result.turn_id,
        scope_ref: c.work.id
      })

    [pending] = result.adoption_state.pending
    pending.artifact_id
  end
end

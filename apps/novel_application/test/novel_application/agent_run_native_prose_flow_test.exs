defmodule NovelApplication.AgentRunNativeProseFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution

  alias NovelApplication.{
    AgentRunService,
    AuthoringTranscript,
    DialoguePlanningService,
    TestAgenticLoopFixtures,
    TestChapterReadFixtures,
    WorkService
  }

  alias NovelCommon.RequestIR
  alias NovelPersistence.{AdoptionRepository, Repo, WorkSessionRepo, WorkspaceContext}
  alias NovelPersistence.Schemas.{Draft, Scene, Volume}
  alias NovelTest.TestProviderPrompt

  @new_body "  雨落在账册封面。\r\n\r\n顾青压住纸页，听见门外的脚步。\n"

  for kind <- [:first_draft, :continuation, :unbound] do
    @tag native_kind: kind
    test "普通作者创作由同一主 Agent 直接交付 #{kind}", %{native_kind: kind} do
      {work, chapter} = seed(kind)
      ref = chapter && "chapter:#{chapter}"
      before = if ref, do: AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref})
      parent = self()
      execution = main_execution(parent, ref, kind)
      evaluator = evaluator(parent)

      run_id = start_run(work, author_words(kind), execution, evaluator)

      events =
        NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

      assert Enum.any?(events, fn {type, _} -> type == :run_completed end)

      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.status == :completed
      assert state.run.profile_ref == "judgment_loop_v1"
      assert state.run.budget.max_provider_calls == 10
      assert state.run.consumed_budget.provider_calls == if(ref, do: 3, else: 2)
      assert state.run.consumed_budget.tool_calls == if(ref, do: 2, else: 1)
      result = state.final_turn_result
      assert result.tool_result.tool_name == "prose_writing"
      assert result.tool_result.status == :succeeded

      assert [%{body: @new_body, provider_call_ref: "pc-native-prose"}] =
               result.tool_result.output.items

      assert [%{artifact_type: :prose_fragment, adoption_status: "TENTATIVE"} = pending] =
               result.adoption_state.pending

      assert pending.target_chapter_ref == ref
      assert result.truthfulness.artifact_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert result.trace_summary.quality_review_status == "completed"
      assert_receive {:main_ir, first}

      if ref do
        assert_receive {:main_ir, next}
        assert next.system == first.system
        assert Enum.take(next.messages, length(first.messages)) == first.messages
        [page] = RequestIR.Observation.current_turn_observations(next)
        source = page.content["observation_ref"]
        assert result.trace_summary.used_context_refs == [source]
        assert result.trace_summary.used_context_refs_validation == "ok"
        assert result.trace_summary.execution_source_observation_refs == [source]
        assert result.trace_summary.used_context_refs_provider_call_ref == "pc-native-prose"
      else
        assert result.trace_summary.used_context_refs_validation == "unknown"
        refute Map.has_key?(result.trace_summary, :used_context_refs)
        refute Map.has_key?(result.trace_summary, :execution_source_observation_refs)
      end

      assert_receive {:quality_ir, quality}
      assert quality.system == first.system
      assert TestProviderPrompt.scope_content(quality)["operation"]["prose_text"] == @new_body

      assert {:ok, final} =
               AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

      assert final.system == first.system
      assert {:ok, []} = RequestIR.pending_call_ids(final)

      assert Enum.count(
               for(m <- final.messages, b <- m.blocks, b.type == "tool_call", do: b.name),
               &(&1 == "prose_writing")
             ) == 1

      refute Enum.any?(final.messages, fn m ->
               Enum.any?(
                 m.blocks,
                 &(&1.type == "tool_call" && &1.name == "submit_tentative_artifact")
               )
             end)

      refute_received {:unexpected_writer, _}
      if ref, do: assert(AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref}) == before)
    end
  end

  for {author_mission?, invalid_mission?, mission_calls} <- [
        {false, false, 1},
        {true, false, 0},
        {false, true, 2}
      ] do
    test "明确选章的使命和正文候选在同一主 Agent 交付（作者版=#{author_mission?}, 拒收=#{invalid_mission?}）" do
      {work, chapter} = seed(:first_draft)
      ref = "chapter:#{chapter}"
      parent = self()
      author_mission? = unquote(author_mission?)
      invalid_mission? = unquote(invalid_mission?)
      mission_calls = unquote(mission_calls)

      if author_mission? do
        assert {:ok, _} =
                 NovelPersistence.ChapterMissionRepo.rewrite(work, chapter, %{
                   statement: "作者已定：保留账册的秘密。"
                 })
      end

      execution = %Execution{
        result_fn: fn request ->
          send(parent, {:draft_ir, request})
          operation = TestProviderPrompt.scope_content(request)["operation"]
          tools = Enum.map(request.tools, & &1.name)
          assert request.run.profile_ref == "judgment_loop_v1"
          refute "agent_plan_draft" in tools
          refute "submit_tentative_artifact" in tools

          cond do
            "chapter_mission" in tools ->
              refute author_mission?
              refute "prose_writing" in tools
              assert operation["mission_inputs"]["chapter"]["chapter_ref"] == ref

              item =
                Enum.find(
                  operation["mission_inputs"]["items"],
                  &(&1["ref"] == "plan:1:plot_progress")
                )

              assert item["text"] =~ "顾青发现账册"

              attempt =
                Enum.count(
                  for(m <- request.messages, b <- m.blocks, b.type == "tool_call", do: b.name),
                  &(&1 == "chapter_mission")
                ) + 1

              call = %{
                id: "native-mission-#{attempt}",
                name: "chapter_mission",
                arguments: %{
                  author_reasoning: "我会先推进账册的发现。",
                  statement:
                    if(invalid_mission?, do: "本章先读取 chapter:22660419。", else: "完成账册发现，保留秘密。"),
                  must_advance: [%{text: "发现账册", basis_ref: item["ref"]}],
                  must_avoid: [],
                  confidence: 0.9
                }
              }

              {:ok,
               TestAgenticLoopFixtures.judgment_response("", [call], "pc-main-mission-#{attempt}")}

            "prose_writing" in tools ->
              mission = operation["chapter_mission"]

              if invalid_mission? do
                assert mission["degraded"] == true
              else
                assert mission["statement"] ==
                         if(author_mission?, do: "作者已定：保留账册的秘密。", else: "完成账册发现，保留秘密。")
              end

              if declared_read_refs(request, ref) == [] do
                read_chapter(ref)
              else
                # The author already selected the chapter: no repeated target parameter is needed.
                proposal(
                  nil,
                  :first_draft,
                  "pc-main-chapter-prose",
                  declared_read_refs(request, ref)
                )
              end

            true ->
              flunk("显式章节创作缺少使命/正文能力")
          end
        end
      }

      run_id =
        start_run(work, author_words(:first_draft), execution, evaluator(parent),
          draft_chapter_ref: ref,
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2
        )

      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.status == :completed
      assert state.run.profile_ref == "judgment_loop_v1"

      assert state.run.consumed_budget.provider_calls == 3 + mission_calls

      assert [%{target_chapter_ref: ^ref, adoption_status: "TENTATIVE"}] =
               state.final_turn_result.adoption_state.pending

      assert state.final_turn_result.trace_summary.quality_review_status == "completed"
      assert state.final_turn_result.truthfulness.production_write_performed == false
      assert Repo.aggregate(Draft, :count) == 0
      assert {:ok, %{mission: stored}} = NovelPersistence.ChapterMissionRepo.get(work, chapter)

      if invalid_mission? do
        assert is_nil(stored)
        assert state.stage_state.chapter_mission["degraded"] == true
      else
        assert stored["status"] == if(author_mission?, do: "AUTHOR_EDITED", else: "TENTATIVE")

        assert stored["statement"] ==
                 state.final_turn_result.trace_summary.chapter_mission_statement
      end

      assert_receive {:draft_ir, first}

      for _ <- 1..(1 + mission_calls) do
        assert_receive {:draft_ir, next}
        assert next.system == first.system
        assert Enum.take(next.messages, length(first.messages)) == first.messages
      end

      assert_receive {:quality_ir, quality}
      assert quality.system == first.system
      assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
      assert {:ok, []} = RequestIR.pending_call_ids(ir)

      assert Enum.count(
               for(m <- ir.messages, b <- m.blocks, b.type == "tool_call", do: b.name),
               &(&1 == "chapter_mission")
             ) == mission_calls
    end
  end

  test "未读或过期章不能提交候选，旧 execute 不能交给 Writer" do
    {work, chapter} = seed(:continuation)
    ref = "chapter:#{chapter}"
    parent = self()
    attempts = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn prompt ->
        assert Enum.any?(prompt.tools, &(&1.name == "prose_writing"))
        :counters.add(attempts, 1, 1)
        n = :counters.get(attempts, 1)

        case n do
          1 ->
            proposal(ref, :continuation, "pc-unread")

          2 ->
            read_chapter(ref)

          3 ->
            scene = Repo.get_by!(Scene, chapter_id: chapter)
            draft = Repo.get_by!(Draft, scene_id: scene.id)

            draft
            |> Ecto.Changeset.change(content: "作者另行修改了正文。", revision: draft.revision + 1)
            |> Repo.update!()

            proposal(ref, :continuation, "pc-stale")

          4 ->
            call = %{
              id: "old-execute",
              name: "judgment_decision",
              arguments: %{
                action: "execute",
                capability: "prose_writing",
                authoring_intent: "continuation",
                target_chapter_ref: ref,
                dialogue_goal: "续写"
              }
            }

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-old-route")}

          _ ->
            flunk("unexpected generation after rejected proposal")
        end
      end
    }

    run_id =
      start_run(work, author_words(:continuation), execution, %Execution{
        result_fn: fn _ ->
          send(parent, :unexpected_quality)
          flunk("rejected proposal cannot reach review")
        end
      })

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.provider_calls == 4
    refute_received :unexpected_quality
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    rejected =
      for m <- ir.messages,
          b <- m.blocks,
          b.type == "validation_result" && b.status == "failed",
          do: b

    assert length(rejected) == 3
    assert Enum.any?(rejected, &(&1.reason_code == "direct_candidate_required"))
  end

  test "实际读页不等于模型已声明使用：缺失及仅供应的无关 ref 均拒绝" do
    {work, chapter} = seed(:continuation)
    ref = "chapter:#{chapter}"
    parent = self()
    attempts = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn prompt ->
        :counters.add(attempts, 1, 1)

        case :counters.get(attempts, 1) do
          1 ->
            read_chapter(ref)

          2 ->
            proposal(ref, :continuation, "pc-missing-claim")

          3 ->
            assert :ok = RequestIR.validate_used_refs(prompt, ["work:" <> work])
            proposal(ref, :continuation, "pc-unrelated-claim", ["work:" <> work])

          _ ->
            flunk("must not accept missing or unrelated source declaration")
        end
      end
    }

    run_id =
      start_run(work, author_words(:continuation), execution, %Execution{
        result_fn: fn _ ->
          send(parent, :unexpected_quality)
          flunk("rejected source claim cannot reach review")
        end
      })

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.provider_calls == 3
    assert state.run.consumed_budget.tool_calls == 1
    refute_received :unexpected_quality
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    rejected =
      for m <- ir.messages,
          b <- m.blocks,
          b.type == "validation_result" && b.status == "failed",
          do: b

    assert length(rejected) == 2
    assert Enum.all?(rejected, &(inspect(&1.detail) =~ "source_context_claim_required"))
  end

  test "真实质量发现回到同一主 Agent，多次自主修订已登记候选" do
    {work, nil} = seed(:unbound)
    parent = self()
    attempts = :counters.new(1, [])
    quality_calls = :counters.new(1, [])
    revised_once = "雨停了。顾青听见门外的脚步，压住账册。"
    revised = "雨停了。顾青压住账册，等脚步声远去。"

    execution = %Execution{
      result_fn: fn prompt ->
        send(parent, {:quality_loop_ir, prompt})
        :counters.add(attempts, 1, 1)
        attempt = :counters.get(attempts, 1)

        case attempt do
          1 ->
            proposal(nil, :unbound, "pc-feedback-first")

          n when n in [2, 4] ->
            feedback = TestProviderPrompt.scope_content(prompt)["operation"]["quality_feedback"]
            assert feedback["review"]["policy_action"] == "proceed_with_warning"
            ref = feedback["source"]["artifact_ref"]
            pending = WorkSessionRepo.adoption_inbox(work).pending_adoptions
            assert length(pending) == div(n, 2)
            persisted = Enum.find(pending, &(&1["artifact_id"] == ref))
            assert persisted["adoption_status"] == "TENTATIVE"
            expected = if n == 2, do: @new_body, else: revised_once
            assert NovelApplication.TurnInteractionService.artifact_body(persisted) == expected
            assert feedback["candidate_available"] == true
            assert feedback["revision_allowed"] == true
            assert "revise_pending_artifact" in Enum.map(prompt.tools, & &1.name)
            refute "world_building" in Enum.map(prompt.tools, & &1.name)
            send(parent, {:reviewed_candidate, ref})

            call = %{
              id: "feedback-read-#{n}",
              name: "judgment_decision",
              arguments: %{
                action: "explore",
                explore_request: %{
                  tool: "session_adoptions",
                  query: Jason.encode!(%{artifact_ref: ref, offset: 0})
                }
              }
            }

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-feedback-read-#{n}")}

          n when n in [3, 5] ->
            [ref] =
              TestProviderPrompt.scope_content(prompt)["operation"][
                "pending_prose_revision_targets"
              ]

            page =
              Enum.find(
                RequestIR.Observation.current_turn_observations(prompt),
                &(&1.coverage["artifact_ref"] == ref)
              )

            assert page.content["summary"] == if(n == 3, do: @new_body, else: revised_once)

            call = %{
              id: "feedback-revision-#{n}",
              name: "revise_pending_artifact",
              arguments: %{
                pending_artifact_ref: ref,
                modification_scope: "whole_candidate",
                items: [
                  %{
                    item_id: "feedback-revision-item-#{n}",
                    title: "灯楼修订稿",
                    body: if(n == 3, do: revised_once, else: revised)
                  }
                ],
                self_report: %{used_context_refs: [page.content["observation_ref"]]}
              }
            }

            {:ok,
             TestAgenticLoopFixtures.judgment_response("", [call], "pc-feedback-revision-#{n}")}

          _ ->
            flunk("无待处理发现时不应追加无意义模型回合")
        end
      end
    }

    evaluator = %Execution{
      result_fn: fn prompt ->
        send(parent, {:quality_loop_ir, prompt})
        :counters.add(quality_calls, 1, 1)
        count = :counters.get(quality_calls, 1)
        findings = if count < 3, do: [feedback_finding()], else: []

        call = %{
          id: "feedback-review-#{count}",
          name: "report_quality_findings",
          arguments: %{findings: findings}
        }

        {:ok,
         TestAgenticLoopFixtures.judgment_response("", [call], "pc-feedback-review-#{count}")}
      end
    }

    run_id =
      start_run(work, author_words(:unbound), execution, evaluator,
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 8
    assert state.run.consumed_budget.tool_calls == 5
    assert_receive {:reviewed_candidate, source}
    assert_receive {:reviewed_candidate, middle}
    [entry] = state.final_turn_result.adoption_state.pending
    assert entry.payload.revision_of == middle
    assert NovelApplication.TurnInteractionService.artifact_body(entry) == revised
    assert state.final_turn_result.quality_review.findings == []
    {:ok, session} = NovelApplication.WorkSessionService.show(work, state.run.session_id)
    assert length(session.pending_adoptions) == 3
    original = Enum.find(session.pending_adoptions, &(&1.artifact_id == source))
    intermediate = Enum.find(session.pending_adoptions, &(&1.artifact_id == middle))
    final = Enum.find(session.pending_adoptions, &(&1.artifact_id == entry.artifact_id))
    assert length(Enum.uniq(Enum.map([original, intermediate, final], & &1.source_turn_ref))) == 3

    deliveries =
      for {:artifact_created, event} <- events do
        result = event.payload.turn_result
        assert is_binary(result.interaction_id)
        assert event.payload.interaction_id == result.interaction_id
        assert [artifact] = result.adoption_state.pending
        {event.event_id, result.interaction_id, artifact.artifact_id}
      end

    assert Enum.map(deliveries, &elem(&1, 2)) == [source, middle, entry.artifact_id]
    assert length(Enum.uniq(Enum.map(deliveries, &elem(&1, 1)))) == 3

    persisted = NovelPersistence.AgentRunLog.list_events(run_id)

    for {event_id, interaction_id, _artifact_id} <- deliveries do
      assert row = Enum.find(persisted, &(&1.id == event_id))
      assert row.payload["interaction_id"] == interaction_id
      refute Map.has_key?(row.payload, "turn_result")
    end

    assert NovelApplication.TurnInteractionService.artifact_body(original) == @new_body
    assert NovelApplication.TurnInteractionService.artifact_body(intermediate) == revised_once

    assert Enum.sort(state.run.pending_artifact_refs) ==
             Enum.sort([source, middle, entry.artifact_id])

    assert Repo.aggregate(Draft, :count) == 0
    assert_receive {:quality_loop_ir, initial}

    for _ <- 1..7 do
      assert_receive {:quality_loop_ir, next}
      assert next.system == initial.system
      assert Enum.take(next.messages, length(initial.messages)) == initial.messages
    end

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  test "质量发现不能授予另起正文的权限，主 Agent 可以直接说明并结束" do
    {work, nil} = seed(:unbound)
    attempts = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn prompt ->
        :counters.add(attempts, 1, 1)

        case :counters.get(attempts, 1) do
          1 ->
            proposal(nil, :unbound, "pc-boundary-original")

          2 ->
            feedback = TestProviderPrompt.scope_content(prompt)["operation"]["quality_feedback"]
            assert feedback["revision_allowed"]
            refute "prose_writing" in Enum.map(prompt.tools, & &1.name)
            proposal(nil, :unbound, "pc-boundary-forbidden")

          3 ->
            {:ok,
             TestAgenticLoopFixtures.judgment_response(
               "待审稿已保留，质量发现需要处理。",
               [],
               "pc-boundary-reply"
             )}

          _ ->
            flunk("不应继续请求模型")
        end
      end
    }

    evaluator = %Execution{
      result_fn: fn _prompt ->
        call = %{
          id: "boundary-review",
          name: "report_quality_findings",
          arguments: %{findings: [feedback_finding()]}
        }

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-boundary-review")}
      end
    }

    run_id =
      start_run(work, author_words(:unbound), execution, evaluator,
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2
      )

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 4
    assert [persisted] = WorkSessionRepo.adoption_inbox(work).pending_adoptions
    assert NovelApplication.TurnInteractionService.artifact_body(persisted) == @new_body
    assert state.run.pending_artifact_refs == [persisted["artifact_id"]]
    assert Repo.aggregate(Draft, :count) == 0
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    assert Enum.any?(for(m <- ir.messages, b <- m.blocks, do: b), fn block ->
             block.type == "validation_result" && block.status == "failed"
           end)
  end

  for boundary <- [:budget, :interrupt] do
    @tag feedback_boundary: boundary
    test "质量反馈尊重 #{boundary}，保留已经交付的候选", %{feedback_boundary: boundary} do
      {work, nil} = seed(:unbound)
      parent = self()
      attempts = :counters.new(1, [])

      execution = %Execution{
        result_fn: fn prompt ->
          :counters.add(attempts, 1, 1)

          case :counters.get(attempts, 1) do
            1 ->
              proposal(nil, :unbound, "pc-stop-original")

            2 ->
              feedback = TestProviderPrompt.scope_content(prompt)["operation"]["quality_feedback"]
              assert feedback["candidate_available"]

              case boundary do
                :budget ->
                  refute feedback["revision_allowed"]
                  refute "revise_pending_artifact" in Enum.map(prompt.tools, & &1.name)

                  {:ok,
                   TestAgenticLoopFixtures.judgment_response(
                     "已到候选预算，待审稿保留。",
                     [],
                     "pc-stop-budget"
                   )}

                :interrupt ->
                  assert feedback["revision_allowed"]
                  send(parent, {:quality_continuation_started, self()})

                  receive do
                    :release_feedback ->
                      {:ok,
                       TestAgenticLoopFixtures.judgment_response("已取消后到达的回复。", [], "pc-stop-late")}
                  after
                    5_000 -> flunk("测试未释放模型响应")
                  end
              end

            _ ->
              flunk("不应继续请求模型")
          end
        end
      }

      evaluator = %Execution{
        result_fn: fn _prompt ->
          call = %{
            id: "stop-review",
            name: "report_quality_findings",
            arguments: %{findings: [feedback_finding()]}
          }

          {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-stop-review")}
        end
      }

      budget = if boundary == :budget, do: %{max_pending_artifacts: 1}, else: %{}

      run_id =
        start_run(work, author_words(:unbound), execution, evaluator,
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
          budget: budget
        )

      if boundary == :interrupt do
        assert_receive {:quality_continuation_started, worker}, 5_000
        assert :ok = AgentRunService.cancel(run_id)
        assert {:ok, %{run: %{status: :cancelling}}} = AgentRunService.state(run_id)
        send(worker, :release_feedback)
      end

      terminal = if boundary == :interrupt, do: :run_cancelled, else: :run_completed
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(terminal, 5_000)
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.status == if(boundary == :interrupt, do: :cancelled, else: :completed)
      assert [persisted] = WorkSessionRepo.adoption_inbox(work).pending_adoptions
      assert NovelApplication.TurnInteractionService.artifact_body(persisted) == @new_body
      assert Repo.aggregate(Draft, :count) == 0
    end
  end

  defp feedback_finding do
    %{
      quality_finding_id: "qf_feedback",
      quality_gate_ref: "quality_gate.rule_consistency",
      validator_ref: "validator.rule_conflict",
      severity: "warn",
      action: "warn",
      summary: "行动需要交代",
      reasoning: "脚步出现后缺少顾青接下来的反应。",
      evidence_spans: [%{text: "听见门外的脚步"}],
      impact_scope: "paragraph",
      revision_scope: "paragraph",
      confidence: 0.94
    }
  end

  defp declared_read_refs(_prompt, nil), do: nil

  defp declared_read_refs(prompt, ref) do
    prompt
    |> RequestIR.usable_observations()
    |> Enum.filter(&(&1.coverage["chapter_ref"] == ref))
    |> Enum.map(& &1.content["observation_ref"])
  end

  defp seed(:continuation),
    do:
      TestChapterReadFixtures.seed_work_with_chapter("灯楼", "顾青走到灯下。",
        plan_direction: %{"plot_progress" => "顾青在灯楼发现账册"}
      )

  defp seed(kind) do
    {:ok, work} = WorkService.create(%{"title" => "正文原生交付"})

    if kind == :unbound do
      {work.id, nil}
    else
      volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "卷一"})

      chapter =
        TestChapterReadFixtures.insert_chapter(work.id, volume.id, "灯楼", 1, %{
          "plot_progress" => "顾青发现账册"
        })

      {work.id, chapter.id}
    end
  end

  defp main_execution(parent, ref, kind) do
    %Execution{
      result_fn: fn prompt ->
        send(parent, {:main_ir, prompt})
        tools = Enum.map(prompt.tools, & &1.name)
        assert "prose_writing" in tools
        refute "submit_tentative_artifact" in tools

        if ref && RequestIR.Observation.current_turn_observations(prompt) == [],
          do: read_chapter(ref),
          else: proposal(ref, kind, "pc-native-prose", declared_read_refs(prompt, ref))
      end
    }
  end

  defp read_chapter(ref) do
    call = %{
      id: "native-chapter-read",
      name: "judgment_decision",
      arguments: %{
        action: "explore",
        explore_request: %{
          tool: "chapter_read",
          query: Jason.encode!(%{chapter_ref: ref, offset: 0})
        }
      }
    }

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-chapter-read")}
  end

  defp proposal(ref, kind, provider_ref), do: proposal(ref, kind, provider_ref, nil)

  defp proposal(ref, kind, provider_ref, claim) do
    args = %{
      authoring_intent: if(kind == :continuation, do: "continuation", else: "none"),
      items: [%{item_id: "new-prose", title: "灯楼", body: @new_body}]
    }

    args = if ref, do: Map.put(args, :target_chapter_ref, ref), else: args

    args =
      if is_list(claim), do: Map.put(args, :self_report, %{used_context_refs: claim}), else: args

    call = %{id: provider_ref <> "-call", name: "prose_writing", arguments: args}
    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], provider_ref)}
  end

  defp evaluator(parent) do
    %Execution{
      result_fn: fn prompt ->
        send(parent, {:quality_ir, prompt})
        assert RequestIR.Tools.tool_choice(prompt) == "report_quality_findings"

        call = %{
          id: "native-quality-call",
          name: "report_quality_findings",
          arguments: %{findings: []}
        }

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-native-quality")}
      end
    }
  end

  defp author_words(:first_draft), do: "写灯楼这一章的首稿，只给待审稿。"
  defp author_words(:continuation), do: "接着灯楼这一章的现有正文写下去，先给待审稿。"
  defp author_words(:unbound), do: "写一个雨夜灯楼的短片段，不需要归入章节，先给待审稿。"

  defp start_run(work, text, execution, evaluator, opts \\ []) do
    parent = self()
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work)

    input = %{
      text: text,
      workspace_id: work,
      work_id: work,
      session_id: session.id,
      turn_id: "native-prose-author",
      quality_provider_execution: evaluator,
      draft_chapter_ref: Keyword.get(opts, :draft_chapter_ref),
      chapter_mission_writer: &NovelPersistence.ChapterMissionRepo.put_tentative/3
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    attrs =
      spec.run_attrs
      |> put_in([:budget, :max_provider_calls], 10)
      |> Map.update!(:budget, &Map.merge(&1, Keyword.get(opts, :budget, %{})))
      |> NovelApplication.TestAgentEventRelay.observe(fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: Keyword.get(opts, :interaction_store, spec.interaction_store)
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    run_id
  end
end

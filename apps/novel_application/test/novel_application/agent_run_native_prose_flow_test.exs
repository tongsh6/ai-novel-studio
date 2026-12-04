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

  @author_mission %{
    "statement" => " \t这一章只写主角找到出口；chapter:22660419 是作者保留的技术备注。\r\n",
    "must_advance" => [%{"text" => " \n找到出口。\t"}],
    "must_avoid" => [%{"text" => "\t不解释房间来历。\n"}]
  }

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
                 NovelPersistence.ChapterMissionRepo.rewrite(work, chapter, @author_mission)
      end

      {:ok, %{mission: initial_mission}} = NovelPersistence.ChapterMissionRepo.get(work, chapter)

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
                         if(author_mission?,
                           do: @author_mission["statement"],
                           else: "完成账册发现，保留秘密。"
                         )

                if author_mission?,
                  do: assert(Map.take(mission, Map.keys(@author_mission)) == @author_mission)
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

      if author_mission? do
        assert stored == initial_mission
        summary = state.final_turn_result.trace_summary
        assert summary.chapter_mission_ref == "mission:" <> stored["mission_id"]
        assert Map.take(summary.chapter_mission, Map.keys(@author_mission)) == @author_mission
        refute_receive {:agent_event, :mission_derived, _}, 10
      end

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

  test "使命在途时作者修改已选章设计，旧使命闭合拒收，作家保有新设计" do
    {work, chapter} = seed(:first_draft)
    ref = "chapter:#{chapter}"
    parent = self()

    execution = %Execution{
      result_fn: fn request ->
        assert Enum.any?(request.tools, &(&1.name == "chapter_mission"))
        inputs = TestProviderPrompt.scope_content(request)["operation"]["mission_inputs"]
        assert Enum.any?(inputs["items"], &(&1["text"] =~ "顾青发现账册"))
        row = Repo.get!(NovelPersistence.Schemas.Chapter, chapter)

        row
        |> Ecto.Changeset.change(
          plan_direction: Map.put(row.plan_direction, "plot_progress", "改去西门")
        )
        |> Repo.update!()

        send(parent, :mission_attempt)
        qualified_mission("plan:1:plot_progress")
      end
    }

    run_id =
      start_run(work, author_words(:first_draft), execution, evaluator(parent),
        draft_chapter_ref: ref
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 5_000)

    assert_received :mission_attempt
    refute_received :mission_attempt

    assert Enum.any?(events, fn {type, e} ->
             type == :awaiting_author and "mission_basis_stale" in e.reason_codes
           end)

    refute Enum.any?(events, fn {type, _e} -> type in [:artifact_created, :mission_derived] end)
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 0
    assert state.run.pending_artifact_refs == []
    assert {:ok, %{mission: nil}} = NovelPersistence.ChapterMissionRepo.get(work, chapter)

    assert Repo.get!(NovelPersistence.Schemas.Chapter, chapter).plan_direction["plot_progress"] ==
             "改去西门"

    assert_mission_receipt(state, "failed")
    refute_received {:quality_ir, _}
  end

  for change_at <- [:unrelated_before_writer, :supplied_before_writer, :supplied_during_quality] do
    test "真实读取的前文章摘要与使命资格、交付时点 (#{change_at})" do
      assert_related_read!(unquote(change_at))
    end
  end

  defp assert_related_read!(change_at) do
    alias NovelPersistence.Schemas.Chapter
    parent = self()
    text = "顾青按住潮汐账页，听见楼下门闩落下。"
    {work, prior} = TestChapterReadFixtures.seed_work_with_chapter("潮汐账页", text)
    volume = Repo.get!(Chapter, prior).volume_id

    target =
      TestChapterReadFixtures.insert_chapter(work, volume, "夜雨", 2, %{"plot_progress" => "雨夜巡灯"})

    {^work, other} =
      TestChapterReadFixtures.seed_work_with_chapter("远灯", "远处灯火未灭。", work_id: work, seq: 3)

    prior_ref = "chapter:#{prior}"
    target_ref = "chapter:#{target.id}"

    exec = related_execution(parent, change_at, work, prior, other, target_ref)
    review = related_review(parent, change_at, work, prior)

    run =
      start_run(work, "承接潮汐账页，写夜雨的首稿。", exec, review,
        draft_chapter_ref: target_ref,
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2
      )

    blocked? = change_at == :supplied_before_writer
    terminal = if blocked?, do: :awaiting_author, else: :run_completed
    events = NovelApplication.TestAgentEventRelay.collect_agent_events_until(terminal, 5_000)
    assert_receive {:mission_request, mission}
    [original] = RequestIR.usable_observations(mission)
    assert original.coverage["chapter_ref"] == prior_ref
    assert original.coverage["chapter_summary"]["status"] == "unavailable"
    assert {:ok, current} = NovelApplication.AuthoringOperation.qualify_observations(mission)
    old_basis = NovelApplication.ChapterMissionQualification.basis(mission)
    new_basis = NovelApplication.ChapterMissionQualification.basis(current)
    assert old_basis.inputs == new_basis.inputs
    assert old_basis.goal_version == new_basis.goal_version
    assert length(old_basis.observations) == 1

    assert new_basis.observations ==
             if(change_at == :unrelated_before_writer, do: old_basis.observations, else: [])

    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.consumed_budget.replans == 0
    assert NovelPersistence.ReadingProjectionRepo.accepted_chapter_prose(work, prior_ref) == text
    assert NovelPersistence.ReadingProjectionRepo.accepted_chapter_prose(work, target_ref) == ""
    refute Enum.any?(events, fn {type, _} -> type == :artifact_superseded end)

    if blocked? do
      assert Enum.any?(events, fn {type, e} ->
               type == :awaiting_author and "mission_basis_stale" in e.reason_codes
             end)

      assert state.run.pending_artifact_refs == []
      assert state.run.consumed_budget.provider_calls == 2
      assert state.run.consumed_budget.tool_calls == 1
      refute_received {:actual_writer, _}
      refute_received {:quality_ir, _}
      assert_mission_receipt(state, "failed")
    else
      assert_receive {:actual_writer, writer}
      assert_receive {:quality_ir, _}

      assert [{:artifact_created, delivered}] =
               Enum.filter(events, fn {type, _} -> type == :artifact_created end)

      result = delivered.payload.turn_result
      assert [%{target_chapter_ref: ^target_ref} = pending] = result.adoption_state.pending

      assert {:ok, %{mission: retained}} =
               NovelPersistence.ChapterMissionRepo.get(work, target.id)

      assert [%{"basis_ref" => ^prior_ref}] = retained["must_advance"]
      assert result.quality_review.policy_action == "confirm"
      assert result.trace_summary.evaluator_provider_call_ref == "pc-qualified-evaluator"
      assert state.run.pending_artifact_refs == [pending.artifact_id]
      assert length(RequestIR.usable_observations(writer)) == 2
      assert state.run.consumed_budget.tool_calls == 3
      assert state.run.consumed_budget.provider_calls == 6
      assert_mission_receipt(state, "passed")
    end

    assert NovelApplication.TestProviderFactFixtures.assert_provider_fact_pairs(run) != []
  end

  defp related_execution(parent, change_at, work, prior, other, target_ref) do
    prior_ref = "chapter:#{prior}"

    %Execution{
      result_fn: fn request ->
        cond do
          has_native_tool?(request, "chapter_mission") and
              declared_read_refs(request, prior_ref) == [] ->
            read_chapter(prior_ref)

          has_native_tool?(request, "chapter_mission") ->
            send(parent, {:mission_request, request})

            change_during_mission!(change_at, work, prior, other)

            [_actual_page] = declared_read_refs(request, prior_ref)
            qualified_mission(prior_ref)

          TestProviderPrompt.scope_content(request)["operation"]["quality_feedback"] ->
            {:ok, TestAgenticLoopFixtures.judgment_response("请审阅当前候选。", [], "pc-reviewed")}

          declared_read_refs(request, target_ref) == [] ->
            read_chapter(target_ref)

          true ->
            send(parent, {:actual_writer, request})

            proposal(
              target_ref,
              :first_draft,
              "pc-qualified",
              declared_read_refs(request, target_ref) ++ declared_read_refs(request, prior_ref)
            )
        end
      end
    }
  end

  defp change_during_mission!(:unrelated_before_writer, work, _prior, other),
    do: add_summary!(work, other)

  defp change_during_mission!(:supplied_before_writer, work, prior, _other),
    do: add_summary!(work, prior)

  defp change_during_mission!(:supplied_during_quality, _work, _prior, _other), do: :ok

  defp related_review(parent, change_at, work, prior) do
    %Execution{
      result_fn: fn request ->
        if change_at == :supplied_during_quality, do: add_summary!(work, prior)
        send(parent, {:quality_ir, request})
        finding = %{feedback_finding() | severity: "high", action: "confirm"}

        call =
          TestAgenticLoopFixtures.judgment_call("report_quality_findings", %{findings: [finding]})

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-qualified-evaluator")}
      end
    }
  end

  defp has_native_tool?(request, name), do: Enum.any?(request.tools, &(&1.name == name))

  defp qualified_mission(ref) do
    call =
      TestAgenticLoopFixtures.judgment_call("chapter_mission", %{
        author_reasoning: "据已读材料推进本章。",
        statement: "让顾青主动寻找出口。",
        must_advance: [%{text: "顾青行动。", basis_ref: ref}],
        must_avoid: [],
        confidence: 0.9
      })

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-qualified-mission")}
  end

  defp add_summary!(work, chapter) do
    assert {:ok, _} =
             NovelPersistence.ChapterSummaryRepo.insert(%{
               work_id: work,
               chapter_id: chapter,
               status: "ACCEPTED",
               summary_text: "根据已采纳正文补做的摘要。",
               material_scope: "chapter",
               source_ref: "summary_repair:#{chapter}"
             })
  end

  defp assert_mission_receipt(state, status) do
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    blocks = Enum.flat_map(ir.messages, & &1.blocks)

    assert [call] =
             Enum.filter(blocks, &(&1.type == "tool_call" and &1.name == "chapter_mission"))

    assert [%{status: ^status}] =
             Enum.filter(blocks, &(&1.type == "validation_result" and &1.call_id == call.call_id))
  end

  test "模型漏报续写意图时保留已采纳前文，纠正后才交付正确章节的追加候选" do
    {work, chapter} = seed(:continuation)
    ref = "chapter:#{chapter}"
    parent = self()
    before = NovelPersistence.ReadingProjectionRepo.accepted_chapter_prose(work, ref)
    text = "续写《灯楼》约900字，接着已有正文写，先给候选。"
    attempts = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn req ->
        case declared_read_refs(req, ref) do
          [] ->
            read_chapter(ref)

          [source] ->
            :counters.add(attempts, 1, 1)
            count = :counters.get(attempts, 1)
            assert TestProviderPrompt.author_text(req) == text
            assert [%{content: %{"summary" => summary}}] = RequestIR.usable_observations(req)
            assert summary =~ before

            args = %{
              target_chapter_ref: ref,
              target_word_count: 900,
              items: [%{item_id: "append", title: "灯楼", body: @new_body}],
              self_report: %{used_context_refs: [source]}
            }

            args = if count == 1, do: args, else: Map.put(args, :authoring_intent, "continuation")
            call = %{id: "append-call-#{count}", name: "prose_writing", arguments: args}
            send(parent, {:append_prompt, req})
            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-append-#{count}")}
        end
      end
    }

    run =
      start_run(work, text, execution, evaluator(parent),
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2
      )

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)
    assert {:ok, state} = AgentRunService.state(run)
    assert :counters.get(attempts, 1) == 2
    assert_receive {:append_prompt, _}
    assert_receive {:append_prompt, corrected}

    assert [%{status: "failed"}] =
             for(
               m <- corrected.messages,
               b <- m.blocks,
               b.type == "validation_result" and b.call_id == "append-call-1",
               do: b
             )

    assert [p] = state.final_turn_result.adoption_state.pending
    assert p.authoring_intent == :continuation
    assert p.target_chapter_ref == ref
    assert p.target_chapter == "灯楼"
    assert [%{provider_call_ref: "pc-append-2", body: @new_body}] = p.payload.items
    assert state.run.consumed_budget.tool_calls == 2
    assert state.run.consumed_budget.provider_calls == 4
    assert NovelPersistence.ReadingProjectionRepo.accepted_chapter_prose(work, ref) == before

    assert {:ok, _, adopted} =
             NovelApplication.AdoptionWorkflow.handle_adopt(
               state.final_turn_result,
               %{"artifact_id" => p.artifact_id, "work_id" => work},
               &AdoptionRepository.persist/1
             )

    assert adopted.truthfulness.production_write_performed
    after_adopt = NovelPersistence.ReadingProjectionRepo.accepted_chapter_prose(work, ref)
    assert String.starts_with?(after_adopt, before)
    assert String.contains?(after_adopt, @new_body)
  end

  test "正文和四种伴生候选共享真实交付来源、工件卡、独立质量复核与作品边界" do
    {work, chapter} = seed(:first_draft)
    ref = "chapter:#{chapter}"
    parent = self()
    types = ~w(character_seed foreshadowing_seed world_rule_seed constraint_seed)

    companions =
      Enum.map(types, fn type ->
        %{
          artifact_type: type,
          item_id: "#{type}-item",
          title: "灯楼余波#{type}",
          body: "门后灯影尚未熄灭。",
          rationale: "伴随本章生成待审材料。"
        }
      end)

    exec = %Execution{
      result_fn: fn req ->
        send(parent, {:companion_main_system, req.system})
        operation = TestProviderPrompt.scope_content(req)["operation"]

        cond do
          has_native_tool?(req, "chapter_mission") ->
            call =
              TestAgenticLoopFixtures.judgment_call("chapter_mission", %{
                author_reasoning: "我核对了真实章节材料。",
                statement: "顾青主动寻找出口。",
                must_advance: [
                  %{text: "推进账册发现。", basis_ref: "plan:1:plot_progress"},
                  %{text: "无依据的主张。", basis_ref: "chapter:nonexistent"}
                ],
                must_avoid: [%{text: "不提前解释秘密。", basis_ref: "plan:1:plot_progress"}],
                confidence: 0.9
              })

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-companion-mission")}

          operation["quality_feedback"] ->
            {:ok,
             TestAgenticLoopFixtures.judgment_response("正文和伴生材料已经待审。", [], "pc-companion-reply")}

          declared_read_refs(req, ref) == [] ->
            read_chapter(ref)

          true ->
            assert req.run.work_id == work
            assert operation["chapter_mission"]["statement"] == "顾青主动寻找出口。"
            refute inspect(operation["chapter_mission"]) =~ "无依据的主张"

            call =
              TestAgenticLoopFixtures.judgment_call("prose_writing", %{
                authoring_intent: "none",
                target_chapter_ref: ref,
                items: [%{item_id: "prose", title: "灯楼", body: @new_body}],
                companion_artifacts: companions,
                self_report: %{used_context_refs: declared_read_refs(req, ref)}
              })

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-prose-companions")}
        end
      end
    }

    review = %Execution{
      result_fn: fn request ->
        assert request.run.work_id == work
        assert TestProviderPrompt.scope_content(request)["operation"]["prose_text"] == @new_body
        finding = %{feedback_finding() | action: "adoption_review"}

        call =
          TestAgenticLoopFixtures.judgment_call("report_quality_findings", %{findings: [finding]})

        send(parent, {:evaluated, request.system})
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-companions-review")}
      end
    }

    reader = fn name, port ->
      fn id ->
        send(parent, {:work_reader, name, id})
        port.(id)
      end
    end

    run =
      start_run(work, "写灯楼首稿，提炼人物、伏笔、设定与约束，先给待采纳材料。", exec, review,
        workspace_id: "workspace-writing",
        draft_chapter_ref: ref,
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
        ledger_reader: reader.(:ledger, &NovelPersistence.LedgerRepository.list_all/1),
        character_reader: reader.(:characters, &NovelPersistence.WorkArchiveRepo.characters/1),
        written_progress_reader:
          reader.(:progress, &NovelPersistence.LedgerRepository.written_progress/1)
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert [{:artifact_created, event}] =
             Enum.filter(events, fn {type, _} -> type == :artifact_created end)

    # 后续普通答复与作者可采纳的实际交付有各自的 turn。
    result = event.payload.turn_result
    assert result.tool_result.tool_name == "prose_writing"

    assert Enum.map(result.adoption_state.pending, &to_string(&1.artifact_type)) == [
             "prose_fragment" | types
           ]

    assert Enum.all?(result.adoption_state.pending, &(&1.adoption_status == "TENTATIVE"))
    assert Enum.count(result.ui_cards, &(&1.card_type == "candidate_set")) == 5
    assert Enum.any?(result.available_actions, &(&1.action_type == "revise_from_findings"))
    assert length(result.available_actions) >= 15
    assert result.quality_review.review_status == "completed"
    assert result.quality_review.findings != []
    assert result.trace_summary.writer_provider_call_ref == "pc-prose-companions"
    assert result.trace_summary.evaluator_provider_call_ref == "pc-companions-review"
    assert result.truthfulness.artifact_adopted == false
    assert result.truthfulness.production_write_performed == false
    assert_receive {:work_reader, :ledger, ^work}
    assert_receive {:work_reader, :characters, ^work}
    assert_receive {:work_reader, :progress, ^work}
    refute_received {:work_reader, _, "workspace-writing"}

    assert [{:mission_derived, m}] =
             Enum.filter(events, fn {type, _} -> type == :mission_derived end)

    assert m.visibility == :author
    assert m.payload.author_narrative == "我核对了真实章节材料。"
    assert m.payload.author_narrative_source.provider_call_ref == "pc-companion-mission"
    assert m.payload.dropped_unbound_count == 1

    assert {:ok, %{mission: stored_mission}} =
             NovelPersistence.ChapterMissionRepo.get(work, chapter)

    refute inspect(stored_mission) =~ "无依据的主张"
    refute inspect(result.trace_summary.chapter_mission) =~ "无依据的主张"
    assert result.trace_summary.chapter_mission_statement == "顾青主动寻找出口。"
    assert_receive {:companion_main_system, system}
    assert_receive {:evaluated, ^system}
    refute_received {:evaluated, _}
    assert {:ok, state} = AgentRunService.state(run)
    assert state.run.workspace_id == "workspace-writing"
    assert state.run.work_id == work
    assert m.payload.must_advance_count == 1
    assert m.payload.must_avoid_count == 1
    assert m.payload.basis_refs == ["plan:1:plot_progress"]

    assert trace =
             NovelPersistence.TraceRepository.get_by_trace_id(result.trace_summary.trace_ref)

    assert result.agent_run.run_id == run
    assert trace.workspace_id == work
    assert trace.turn_result_ref == result.turn_id
    assert trace.session_id != nil

    assert Enum.sort(
             Enum.map(WorkSessionRepo.adoption_inbox(work).pending_adoptions, & &1["artifact_id"])
           ) ==
             Enum.sort(Enum.map(result.adoption_state.pending, & &1.artifact_id))

    assert Repo.aggregate(Draft, :count) == 0
  end

  test "从真实档案读取的材料进入使命及正文三种请求，纠正越界引用后交付" do
    {work, chapter} = seed(:first_draft)
    ref = "chapter:#{chapter}"
    parent = self()
    attempts = :counters.new(1, [])

    exec = %Execution{
      result_fn: fn req ->
        stats =
          Enum.find(RequestIR.usable_observations(req), &(&1.content["tool"] == "archive_read"))

        cond do
          is_nil(stats) ->
            call =
              TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
                action: "explore",
                explore_request: %{tool: "archive_read", query: "stats"}
              })

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-archive-stats")}

          has_native_tool?(req, "chapter_mission") ->
            send(parent, {:stats_mission, req})
            qualified_mission("archive:stats")

          declared_read_refs(req, ref) == [] ->
            read_chapter(ref)

          true ->
            :counters.add(attempts, 1, 1)
            n = :counters.get(attempts, 1)
            send(parent, {:stats_prose, req})
            good = [stats.content["observation_ref"] | declared_read_refs(req, ref)]

            if n == 1,
              do: proposal(ref, :first_draft, "pc-bad-claim", ["chapter:invented" | good]),
              else: proposal(ref, :first_draft, "pc-good-claim", good)
        end
      end
    }

    run =
      start_run(work, "先查作品统计，再写灯楼这一章并复核。", exec, evaluator(parent),
        draft_chapter_ref: ref,
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert_receive {:stats_mission, mission}
    assert_receive {:stats_prose, initial}
    assert_receive {:stats_prose, corrected}
    refute_received {:stats_prose, _}
    assert :counters.get(attempts, 1) == 2
    assert [page] = RequestIR.usable_observations(mission)
    assert page.source_refs == ["archive:stats"]
    # 引用必须来自真实工具回执，不能从初始目录猜测。
    stat_ref = page.content["observation_ref"]
    material = page.content["summary"]
    assert material =~ "已采纳正文总字数 0"

    assert Enum.any?(events, fn {type, e} ->
             type == :exploration_observed and e.visibility == :author and
               e.payload[:tool] == "archive_read"
           end)

    assert {:ok, %{mission: stored}} = NovelPersistence.ChapterMissionRepo.get(work, chapter)
    assert [%{"basis_ref" => "archive:stats"}] = stored["must_advance"]

    for req <- [mission, initial, corrected] do
      assert Enum.count(
               RequestIR.usable_observations(req),
               &(&1.content["observation_ref"] == stat_ref)
             ) == 1

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = RequestIR.Projection.project(req, wire)
        assert length(String.split(Jason.encode!(body), material)) == 2
      end
    end

    assert {:ok, state} = AgentRunService.state(run)
    summary = state.final_turn_result.trace_summary
    assert summary.used_context_refs_validation == "ok"

    assert Enum.sort(summary.used_context_refs) ==
             Enum.sort([stat_ref | declared_read_refs(corrected, ref)])

    assert summary.used_context_refs_provider_call_ref == "pc-good-claim"
    assert state.run.consumed_budget.tool_calls == 3
    assert state.run.consumed_budget.provider_calls == 6

    assert [%{body: @new_body, provider_call_ref: "pc-good-claim"}] =
             state.final_turn_result.tool_result.output.items

    assert [%{status: "failed"}] =
             for(
               m <- corrected.messages,
               b <- m.blocks,
               b.type == "validation_result" and b.call_id == "pc-bad-claim-call",
               do: b
             )

    assert {:ok, final} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(final)
    assert NovelApplication.TestProviderFactFixtures.assert_provider_fact_pairs(run) != []
  end

  for {decision, meta_risk?} <- [{"confirm", false}, {"block", false}, {"confirm", true}] do
    test "真实章的重写候选遇到 #{decision} 复核，按披露效果及正文实际风险交作者决定（元标签=#{meta_risk?}）" do
      decision = unquote(decision)
      meta_risk? = unquote(meta_risk?)
      candidate_body = if meta_risk?, do: @new_body <> "她指向纸上“待采纳”的字样。", else: @new_body
      {work, chapter} = seed(:continuation)
      ref = "chapter:#{chapter}"
      parent = self()
      before = AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref})

      exec = %Execution{
        result_fn: fn req ->
          cond do
            has_native_tool?(req, "submit_tentative_artifact") ->
              send(parent, :rewrite_call)

              {:ok,
               TestAgenticLoopFixtures.native_artifact_result(
                 [%{item_id: "rewrite", title: "灯楼", body: candidate_body, rationale: "重写候选。"}],
                 provider_call_id: "pc-real-rewrite"
               )}

            declared_read_refs(req, ref) == [] ->
              read_chapter(ref)

            true ->
              call =
                TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
                  action: "execute",
                  capability: "revise_adopted_content",
                  adopted_content_ref: ref,
                  modification_scope: "whole_chapter",
                  dialogue_goal: "通读并重写灯楼这一章"
                })

              {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-bind-rewrite")}
          end
        end
      }

      review = %Execution{
        result_fn: fn req ->
          assert TestProviderPrompt.scope_content(req)["operation"]["prose_text"] ==
                   candidate_body

          finding = %{feedback_finding() | severity: "high", action: decision}

          call =
            TestAgenticLoopFixtures.judgment_call("report_quality_findings", %{
              findings: [finding]
            })

          send(parent, :rewrite_review)
          {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-review-rewrite")}
        end
      }

      run =
        start_run(work, "通读并重写《灯楼》这一章，先交我审阅。", exec, review,
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2
        )

      events =
        NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

      assert [{:artifact_created, e}] =
               Enum.filter(events, fn {type, _} -> type == :artifact_created end)

      refute Enum.any?(events, fn {type, _} -> type == :artifact_superseded end)
      result = e.payload.turn_result
      assert result.quality_review.policy_action == decision
      assert [pending] = result.adoption_state.pending
      assert pending.target_chapter_ref == ref
      assert pending.payload.modification_scope == "whole_chapter"
      assert pending.payload.adoption_effect["mode"] == "replace_scope"

      assert {:ok, state} = AgentRunService.state(run)
      assert state.run.pending_artifact_refs == [pending.artifact_id]
      assert AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref}) == before

      assert {:ok, attempted, saved} =
               NovelApplication.AdoptionWorkflow.handle_adopt(
                 result,
                 %{
                   "artifact_id" => pending.artifact_id,
                   "work_id" => work,
                   "session_id" => state.run.session_id,
                   "action_type" => "accept",
                   "action_id" => "accept:#{pending.artifact_id}"
                 },
                 &AdoptionRepository.persist/1,
                 AdoptionRepository.overwrite_reader(),
                 fn _ -> :ok end,
                 nil,
                 &AdoptionRepository.canon_snapshot/2
               )

      assert attempted.status == "needs_confirmation"
      refute attempted.persistence.persisted
      assert "overwrite_existing_canon" in attempted.decision.reason_codes
      assert saved.phase == "awaiting_author"
      assert saved.adoption_decision.decision_type == :require_confirmation
      refute saved.truthfulness.production_write_performed
      assert saved.assistant_message.text =~ "全部正文"
      actions = Enum.map(saved.available_actions, & &1.action_type)
      assert "confirm_before_execute" in actions
      assert "reject_or_cancel_confirmation" in actions
      assert AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref}) == before

      if meta_risk? do
        assert "meta_leak_detected" in attempted.decision.reason_codes
        assert saved.assistant_message.text =~ "待采纳"
      else
        refute "meta_leak_detected" in attempted.decision.reason_codes

        assert {:ok, %{status: "accepted"}, confirmed} =
                 NovelApplication.AdoptionWorkflow.handle_adopt(
                   result,
                   %{
                     "artifact_id" => pending.artifact_id,
                     "work_id" => work,
                     "session_id" => state.run.session_id,
                     "confirmed_risks" =>
                       saved.behavior_state.active.constraints.confirmation_risks
                   },
                   &AdoptionRepository.persist/1,
                   AdoptionRepository.overwrite_reader(),
                   fn _ -> :ok end,
                   nil,
                   &AdoptionRepository.canon_snapshot/2
                 )

        assert confirmed.truthfulness.production_write_performed

        assert NovelPersistence.ReadingProjectionRepo.accepted_chapter_prose(work, ref) ==
                 candidate_body
      end

      assert_received :rewrite_call
      refute_received :rewrite_call
      assert_received :rewrite_review
      refute_received :rewrite_review
      assert NovelApplication.TestProviderFactFixtures.assert_provider_fact_pairs(run) != []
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
    verify_quality_loop(:unbound)
  end

  test "章节续写质量反馈修订保留同源追加效果" do
    verify_quality_loop(:continuation)
  end

  defp verify_quality_loop(kind) do
    {work, chapter} = seed(kind)
    chapter_ref = chapter && "chapter:#{chapter}"
    initial_drafts = Repo.aggregate(Draft, :count)

    initial_canon =
      if chapter_ref, do: AdoptionRepository.canon_snapshot(work, {:chapter_prose, chapter_ref})

    revised_once = "雨停了。顾青听见门外的脚步，压住账册。"
    revised = "雨停了。顾青压住账册，等脚步声远去。"

    execution = quality_loop_execution(kind, chapter_ref, work, revised_once, revised)
    evaluator = quality_loop_evaluator()

    run_id =
      start_run(work, author_words(kind), execution, evaluator,
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == if(chapter_ref, do: 9, else: 8)
    assert state.run.consumed_budget.tool_calls == if(chapter_ref, do: 6, else: 5)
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

    assert length(Enum.uniq(Enum.map([original, intermediate, final], & &1.source_turn_ref))) ==
             3

    assert_revision_effects([original, intermediate, final], chapter_ref)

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

    assert_canon_unchanged(work, chapter_ref, initial_drafts, initial_canon)

    assert_receive {:quality_loop_ir, initial}

    for _ <- 1..if(chapter_ref, do: 8, else: 7) do
      assert_receive {:quality_loop_ir, next}
      assert next.system == initial.system
      assert Enum.take(next.messages, length(initial.messages)) == initial.messages
    end

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  defp quality_loop_execution(kind, chapter_ref, work, revised_once, revised) do
    parent = self()
    attempts = :counters.new(1, [])

    %Execution{
      result_fn: fn prompt ->
        send(parent, {:quality_loop_ir, prompt})
        :counters.add(attempts, 1, 1)
        attempt = :counters.get(attempts, 1) - if(chapter_ref, do: 1, else: 0)

        case attempt do
          0 ->
            read_chapter(chapter_ref)

          1 ->
            proposal(
              chapter_ref,
              kind,
              "pc-feedback-first",
              declared_read_refs(prompt, chapter_ref)
            )

          n when n in [2, 4] ->
            quality_loop_read(prompt, n, work, parent, revised_once)

          n when n in [3, 5] ->
            quality_loop_revision(prompt, n, revised_once, revised)

          _ ->
            flunk("无待处理发现时不应追加无意义模型回合")
        end
      end
    }
  end

  defp quality_loop_read(prompt, n, work, parent, revised_once) do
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
  end

  defp quality_loop_revision(prompt, n, revised_once, revised) do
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

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-feedback-revision-#{n}")}
  end

  defp quality_loop_evaluator do
    parent = self()
    quality_calls = :counters.new(1, [])

    %Execution{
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
  end

  defp assert_revision_effects(candidates, chapter_ref) do
    for candidate <- candidates do
      normalized = RequestIR.json_value(candidate)
      payload = normalized["payload"]
      assert normalized["target_chapter_ref"] == chapter_ref

      if chapter_ref do
        assert payload["adoption_effect"] == %{"mode" => "append"}
        assert normalized["authoring_intent"] == "continuation"
        assert :ok = NovelApplication.AdoptionWorkflow.validate_b28_contract(candidate)
      else
        refute Map.has_key?(payload, "adoption_effect")
      end
    end
  end

  defp assert_canon_unchanged(work, chapter_ref, initial_drafts, initial_canon) do
    assert Repo.aggregate(Draft, :count) == initial_drafts

    if chapter_ref do
      assert AdoptionRepository.canon_snapshot(work, {:chapter_prose, chapter_ref}) ==
               initial_canon
    end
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
      id: "native-read-#{ref}",
      name: "judgment_decision",
      arguments: %{
        action: "explore",
        explore_request: %{
          tool: "chapter_read",
          query: Jason.encode!(%{chapter_ref: ref, offset: 0})
        }
      }
    }

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-read-#{ref}")}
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
      workspace_id: Keyword.get(opts, :workspace_id, work),
      work_id: work,
      session_id: session.id,
      turn_id: "native-prose-author",
      quality_provider_execution: evaluator,
      draft_chapter_ref: Keyword.get(opts, :draft_chapter_ref),
      chapter_mission_writer: &NovelPersistence.ChapterMissionRepo.put_tentative/3
    }

    input =
      Map.merge(
        input,
        Map.new(Keyword.take(opts, [:ledger_reader, :character_reader, :written_progress_reader]))
      )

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

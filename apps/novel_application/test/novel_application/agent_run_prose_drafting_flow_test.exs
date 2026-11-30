defmodule NovelApplication.AgentRunProseDraftingFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.ProseDraftingWithQuality
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringCheckpoint
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TestProviderFactFixtures
  alias NovelCommon.RequestIR
  alias NovelTest.TestProviderPrompt

  @work "work-agent-prose-flow"

  test "使命生成后作者修改真实章设计，正文等待作者而不消费旧使命" do
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Volume, Work}

    parent = self()
    work = Repo.insert!(%Work{title: "使命当前资格"})
    volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "第一卷"})
    direction = %{"plot_progress" => "主角前往东门", "information_release" => "旧公司实验暂不揭示"}

    chapter =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: volume.id,
        seq: 1,
        title: "第01章：开端",
        summary: "寻找出口",
        plan_direction: direction
      })

    chapter_ref = "chapter:#{chapter.id}"
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    fetcher = NovelPersistence.WorkspaceContext.context_fetcher_with_query()

    writer = fn prompt ->
      cond do
        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt, target_chapter_ref: chapter_ref),
             "pc-mission-stale-plan"
           )}

        mission_prompt?(prompt) ->
          send(parent, {:old_mission_request, prompt})

          Repo.get!(Chapter, chapter.id)
          |> Ecto.Changeset.change(plan_direction: Map.put(direction, "plot_progress", "主角前往西门"))
          |> Repo.update!()

          {:ok, with_provider_call(mission_result(), "pc-mission-stale-derived")}

        true ->
          send(parent, {:unexpected_writer, prompt})
          {:error, %{type: :provider_error, message: "must not dispatch writer"}}
      end
    end

    run_id =
      start_prose_run!(
        %{
          work_id: work.id,
          workspace_id: work.id,
          session_id: session.id,
          turn_id: "turn-mission-stale",
          context_fetcher: fetcher,
          context_override: TestAgenticLoopFixtures.prose_drafting_context(work.id, chapter.id),
          chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
          ledger_reader: fn _ -> [] end,
          written_progress_reader: fn _ -> nil end,
          quality_provider_execution: %Execution{
            result_fn: fn _ -> flunk("stale mission must not dispatch evaluator") end
          }
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 3_000)

    assert_receive {:old_mission_request, old_request}
    assert prompt_text(old_request) =~ "主角前往东门"
    refute prompt_text(old_request) =~ "主角前往西门"
    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "mission_basis_stale" in awaiting.reason_codes
    gate = NovelApplication.TestAssertions.find_event!(events, :gate_decided)
    assert gate.payload.first_blocking_gate == "missing_policy"
    assert gate.payload.decision_type == :require_clarification
    assert gate.payload.gate_order_version == "adr-0005-v2"

    assert awaiting.summary =~ "没有生成候选"
    refute Enum.any?(events, fn {type, _event} -> type == :artifact_created end)
    refute_received {:unexpected_writer, _}
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.provider_calls == 2
    assert state.run.consumed_budget.tool_calls == 0
    assert state.stage_state.agent_plan_cursor == 2
    assert Repo.get!(Chapter, chapter.id).plan_direction["plot_progress"] == "主角前往西门"
  end

  for change_at <- [:unrelated_before_writer, :supplied_before_writer, :supplied_during_quality] do
    @tag mission_change_at: change_at
    test "实际章读与使命资格：#{change_at} 不误伤、不越过门禁、不撤销交付", %{
      mission_change_at: change_at
    } do
      alias NovelApplication.{AuthoringOperation, ChapterMissionQualification}
      alias NovelApplication.TestChapterReadFixtures
      alias NovelPersistence.{ChapterSummaryRepo, ReadingProjectionRepo, Repo}
      alias NovelPersistence.Schemas.Chapter

      parent = self()
      prior_text = "顾青按住潮汐账页，听见楼下门闩落下。"

      {work_id, prior_id} =
        TestChapterReadFixtures.seed_work_with_chapter("第01章：潮汐账页", prior_text)

      prior_ref = "chapter:#{prior_id}"
      volume_id = Repo.get!(Chapter, prior_id).volume_id

      target =
        TestChapterReadFixtures.insert_chapter(work_id, volume_id, "第02章：夜雨", 2, %{
          "plot_progress" => "雨夜巡灯"
        })

      target_ref = "chapter:#{target.id}"

      {^work_id, other_id} =
        TestChapterReadFixtures.seed_work_with_chapter("第03章：远灯", "远处灯火未灭。",
          work_id: work_id,
          seq: 3
        )

      {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work_id)

      add_summary = fn chapter_id ->
        assert {:ok, summary} =
                 ChapterSummaryRepo.insert(%{
                   work_id: work_id,
                   chapter_id: chapter_id,
                   status: "ACCEPTED",
                   summary_text: "根据已采纳正文补做的派生摘要。",
                   material_scope: "chapter",
                   source_ref: "summary_repair:#{chapter_id}"
                 })

        send(parent, {:summary_added, summary.id})
      end

      body = "顾青推开灯楼的门，把账册摊在灯下。"

      writer = fn prompt ->
        cond do
          plan_draft_prompt?(prompt) ->
            {:ok,
             with_provider_call(
               TestAgenticLoopFixtures.prose_plan_draft(prompt,
                 target_chapter: target.title,
                 target_chapter_ref: target_ref,
                 requested_chapter_raw: "第02章",
                 exploration: {"chapter_read", prior_ref}
               ),
               "pc-qualified-plan"
             )}

          mission_prompt?(prompt) ->
            send(parent, {:mission_request, prompt})

            case change_at do
              :unrelated_before_writer -> add_summary.(other_id)
              :supplied_before_writer -> add_summary.(prior_id)
              :supplied_during_quality -> :ok
            end

            {:ok,
             with_provider_call(
               TestAgenticLoopFixtures.mission_tool_call_result(
                 "已读前章正文，本章承接账页和门闩线索。",
                 "雨夜巡灯，保留账页线索。",
                 must_advance: [%{"text" => "承接门闩线索", "basis_ref" => prior_ref}]
               ),
               "pc-qualified-mission"
             )}

          revision_prompt?(prompt) ->
            flunk("不应为本次材料停等或已交付候选追加计划修订")

          true ->
            send(parent, {:actual_writer, prompt})

            {:ok,
             with_provider_call(
               %{
                 content: "",
                 tool_calls:
                   TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
                     items: [
                       %{
                         item_id: "qualified-prose",
                         title: target.title,
                         body: body,
                         rationale: "承接实际前文。"
                       }
                     ],
                     self_report: %{
                       assumptions: [],
                       intended_reader_effect: "悬疑",
                       used_context_refs: [prior_ref],
                       risk_flags: []
                     }
                   })
               },
               "pc-qualified-writer"
             )}
        end
      end

      evaluator = fn _prompt ->
        send(parent, :actual_evaluator)
        if change_at == :supplied_during_quality, do: add_summary.(prior_id)

        {:ok,
         %{
           provider_call_ref: "pc-qualified-evaluator",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
               "findings" => [
                 %{
                   "quality_finding_id" => "qf_qualified",
                   "quality_gate_ref" => "quality_gate.rule_consistency",
                   "validator_ref" => "validator.rule_conflict",
                   "severity" => "high",
                   "action" => "confirm",
                   "summary" => "需要作者审阅",
                   "reasoning" => "这句交代的行动需要核对。",
                   "evidence_spans" => [%{"text" => body}],
                   "impact_scope" => "paragraph",
                   "revision_scope" => "paragraph",
                   "confidence" => 0.94
                 }
               ]
             })
         }}
      end

      run_id =
        start_prose_run!(
          %{
            text: "写第02章的正文草稿，再复核。",
            work_id: work_id,
            workspace_id: work_id,
            session_id: session.id,
            turn_id: "turn-mission-qualification",
            context_fetcher: NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
            context_override: TestAgenticLoopFixtures.prose_drafting_context(work_id, target.id),
            chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
            chapter_prose_reader: NovelApplication.persistence_chapter_prose_reader(),
            ledger_reader: fn _ -> [] end,
            written_progress_reader: fn _ -> nil end,
            quality_provider_execution: %Execution{result_fn: evaluator}
          },
          writer,
          parent
        )

      blocked? = change_at == :supplied_before_writer
      terminal = if blocked?, do: :awaiting_author, else: :run_completed
      events = NovelApplication.TestAgentEventRelay.collect_agent_events_until(terminal, 8_000)

      assert_receive {:mission_request, mission_request}, 1_000
      assert_receive {:summary_added, _id}
      assert [original] = RequestIR.usable_observations(mission_request)
      assert original.coverage["chapter_ref"] == prior_ref
      assert original.coverage["chapter_summary"]["status"] == "unavailable"
      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, prior_ref) == prior_text
      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, target_ref) == ""

      # Re-read the exact supplied observation against the persisted change, not a mocked stale flag.
      assert {:ok, current} = AuthoringOperation.qualify_observations(mission_request)
      old_basis = ChapterMissionQualification.basis(mission_request)
      new_basis = ChapterMissionQualification.basis(current)
      assert old_basis.inputs == new_basis.inputs
      assert old_basis.goal_version == new_basis.goal_version
      assert length(old_basis.observations) == 1

      assert new_basis.observations ==
               if(change_at == :unrelated_before_writer, do: old_basis.observations, else: [])

      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.consumed_budget.replans == 0
      refute Enum.any?(events, fn {type, _event} -> type == :artifact_superseded end)

      if blocked? do
        awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
        assert "mission_basis_stale" in awaiting.reason_codes
        assert awaiting.summary =~ "没有生成候选"
        assert state.run.status == :awaiting_author
        assert state.run.pending_artifact_refs == []
        assert state.run.consumed_budget.provider_calls == 2
        assert state.run.consumed_budget.tool_calls == 1
        refute_received {:actual_writer, _}
        refute_received :actual_evaluator
        refute Enum.any?(events, fn {type, _event} -> type == :artifact_created end)
      else
        assert_receive {:actual_writer, writer_request}
        assert_receive :actual_evaluator
        assert length(RequestIR.usable_observations(writer_request)) == 1

        assert [{:artifact_created, event}] =
                 Enum.filter(events, fn {type, _event} -> type == :artifact_created end)

        result = event.payload.turn_result
        assert result.quality_review.policy_action == "confirm"
        assert [pending] = result.adoption_state.pending
        assert pending.target_chapter_ref == target_ref
        assert state.run.pending_artifact_refs == [pending.artifact_id]
        assert state.run.status == :completed
        assert state.run.consumed_budget.tool_calls == 2
        assert state.run.consumed_budget.provider_calls == 4
        assert state.final_turn_result == result
        refute_received {:actual_writer, _}
        refute_received :actual_evaluator
      end

      assert TestProviderFactFixtures.assert_provider_fact_pairs(run_id) != []
    end
  end

  test "bounded prose run uses run work identity for reads, persistence, quality and finalization" do
    parent = self()
    read_counts = :atomics.new(2, [])

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt),
             "pc-agent-prose-planner"
           )}

        true ->
          send(parent, {:writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-prose-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       item_id: "agent-prose-item",
                       title: "第01章：开端",
                       body: TestAgenticLoopFixtures.prose_drafting_body(),
                       rationale: "首稿候选。"
                     }
                   ],
                   companion_artifacts: [
                     %{
                       artifact_type: "character_seed",
                       item_id: "agent-prose-character",
                       title: "岑雾",
                       body: "巡夜人，负责追查灵气账单异常。",
                       rationale: "正文中首次出场。",
                       narrative_role: "SUPPORTING"
                     },
                     %{
                       artifact_type: "foreshadowing_seed",
                       item_id: "agent-prose-foreshadow",
                       title: "账单上的蓝灰",
                       body: "被抹除的账目都会留下蓝灰。",
                       rationale: "正文新埋且尚未回收的线索。"
                     },
                     %{
                       artifact_type: "world_rule_seed",
                       item_id: "agent-prose-world-rule",
                       title: "账目抹除规则",
                       body: "灵气账目不能被无痕删除。",
                       rationale: "正文建立的持续世界规则。"
                     },
                     %{
                       artifact_type: "constraint_seed",
                       item_id: "agent-prose-constraint",
                       title: "暂不揭示账单来源",
                       body: "前三章不解释异常账单的制造者。",
                       rationale: "作者本轮明确要求。"
                     }
                   ],
                   self_report: %{
                     assumptions: [],
                     intended_reader_effect: "压迫感",
                     used_context_refs: [],
                     risk_flags: []
                   }
                 }
               )
           }}
      end
    end

    evaluator = fn prompt ->
      send(parent, {:evaluator_prompt, prompt})

      {:ok,
       %{
         provider_call_ref: "pc-agent-prose-evaluator",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls(
             "report_quality_findings",
             %{
               "findings" => [
                 %{
                   "quality_finding_id" => "qf_agent_character_agency",
                   "quality_gate_ref" => "quality_gate.character_logic",
                   "validator_ref" => "validator.character_agency",
                   "severity" => "warn",
                   "action" => "adoption_review",
                   "summary" => "主角缺乏主动目标",
                   "reasoning" => "正文只罗列被动动作，没有呈现主角的目标或选择。",
                   "evidence_spans" => [
                     %{
                       "text" => "他走进房间，看了看四周，坐了下来。"
                     }
                   ],
                   "impact_scope" => "paragraph",
                   "revision_scope" => "paragraph",
                   "confidence" => 0.84
                 }
               ]
             }
           )
       }}
    end

    input = %{
      text: "先写第01章正文草稿，再做质量复核，检查是否有问题。",
      workspace_id: "workspace-agent-prose-flow",
      work_id: "work-stale-prose-input",
      session_id: "session-agent-prose-flow",
      turn_id: "turn-agent-prose-flow",
      trigger: %{kind: "user_message"},
      draft_chapter_ref: "chapter:77777777-7777-4777-8777-777777777777",
      interaction_store: fn
        :receive, attrs ->
          send(parent, {:recorded_prose_input, attrs.text})
          {:ok, %{run_id: attrs.run_id, duplicate?: false}}

        :result, attrs ->
          send(
            parent,
            {:recorded_prose_turn, attrs.workspace_id, attrs.turn_result, attrs[:decision_trace]}
          )

          {:ok, :recorded}

        _operation, _attrs ->
          {:ok, :recorded}
      end,
      quality_provider_execution: %Execution{result_fn: evaluator},
      chapter_prose_reader:
        NovelApplication.TestAgenticLoopFixtures.prose_reader(fn work_id, _chapter ->
          send(parent, {:prose_reader_work_id, :chapter_prose, work_id})
          ""
        end),
      chapter_summary_reader: %{},
      character_reader: fn work_id ->
        send(parent, {:prose_reader_work_id, :character, work_id})
        n = :atomics.add_get(read_counts, 1, 1)

        if n <= 2,
          do: [%{name: "同源主角", narrative_role: "PROTAGONIST", summary: "当前档案", work_id: work_id}],
          else: [%{name: "后读冲突角色", narrative_role: "MINOR"}]
      end,
      ledger_reader: fn work_id ->
        send(parent, {:prose_reader_work_id, :ledger, work_id})
        n = :atomics.add_get(read_counts, 2, 1)

        [
          %{
            id: "ledger-shared",
            work_id: work_id,
            ledger: "arc",
            subject_ref: "character:shared",
            subject_label: if(n <= 2, do: "同源弧光", else: "后读冲突弧光"),
            status: "STALLED",
            revision: 3,
            payload: %{"last_seen_seq" => 1}
          }
        ]
      end,
      written_progress_reader: fn work_id ->
        send(parent, {:prose_reader_work_id, :written_progress, work_id})
        nil
      end,
      # WR01b：明确作者目标的使命由结果事务落暂定（作者版仍由端口保护）。
      chapter_mission_writer: fn work_id, chapter_id, mission_map ->
        send(parent, {:mission_persisted, work_id, chapter_id, mission_map})
        {:ok, :stored, mission_map}
      end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        input,
        context(),
        %Execution{result_fn: writer}
      )

    assert planned.run_attrs.profile_ref == ProseDraftingWithQuality.profile_ref()
    run_attrs = Map.put(planned.run_attrs, :work_id, @work)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               next_step_planner: planned.next_step_planner,
               interaction_store: planned.interaction_store,
               interaction_input: planned.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_started, _}
    assert_receive {:agent_event, :plan_drafted, context_step}
    assert context_step.summary =~ "读取正文写作上下文"
    assert context_step.payload.target_tool_ref == "context_assemble"
    assert is_list(context_step.payload.plan_steps)

    NovelApplication.TestAssertions.assert_provider_output_narrative_source(
      context_step.payload.author_narrative_source,
      "provider_output_tool_narrative"
    )

    assert context_step.payload.author_narrative_source.tool_call_name == "agent_plan_draft"

    assert context_step.payload.author_narrative_source.tool_call_narrative_field ==
             "author_reasoning"

    assert_receive {:agent_event, :goal_understood, context_event}, 500
    assert context_event.summary =~ "正文写作上下文"
    assert_receive {:agent_event, :exploration_observed, context_observation}, 500
    assert context_observation.summary =~ "已组装正文写作上下文"
    assert_receive {:agent_event, :evaluation_made, context_decision}, 500
    assert "agent_step_evaluated" in context_decision.reason_codes

    # WR01 写前推理步：模型原话进作者可见事件（N-NARR 绑定），观察进流。
    assert_receive {:agent_event, :mission_derived, mission_event}, 1_000
    assert mission_event.visibility == :author
    assert mission_event.payload.author_narrative =~ "我核对了第01章计划与作品脉络"

    NovelApplication.TestAssertions.assert_provider_output_narrative_source(
      mission_event.payload.author_narrative_source,
      "provider_output_tool_narrative"
    )

    assert mission_event.payload.must_advance_count == 1
    assert mission_event.payload.must_avoid_count == 1
    assert mission_event.payload.dropped_unbound_count == 1

    assert_receive {:mission_persisted, @work, "77777777-7777-4777-8777-777777777777",
                    persisted_mission},
                   500

    assert persisted_mission["statement"] == "本章必须让主角从被动观察转向主动寻找出口。"
    refute Map.has_key?(persisted_mission, "dropped")

    assert mission_event.payload.basis_refs == [
             "plan:1:plot_progress",
             "plan:1:information_release"
           ]

    assert_receive {:agent_event, :exploration_observed, mission_observation}, 500
    assert mission_observation.summary =~ "已完成写前推理"
    assert_receive {:agent_event, :evaluation_made, mission_decision}, 500
    assert mission_decision.payload.loop_decision_type == :execute_step

    assert_receive {:agent_event, :evaluation_made, plan_event}, 500
    assert "agent_step_evaluated" in plan_event.reason_codes
    assert_receive {:agent_event, :gate_decided, gate_event}, 500
    assert gate_event.summary =~ "系统已完成下一步执行裁决"

    # B39 CP1d/A0：Base 已足够、计划无探索步时准备判断直接 ready，不强制调用工具。
    assert_receive {:agent_event, :preparation_decided, prep_event}, 500
    assert prep_event.payload.status == :ready_to_write
    assert prep_event.payload.reason == :base_sufficient
    assert prep_event.payload.observation_count == 0
    assert prep_event.payload.mission_present == true

    assert_receive {:agent_event, :tool_started, tool_started}, 500
    assert tool_started.summary =~ "正文写作能力"
    assert_receive {:writer_prompt, writer_prompt}, 500
    writer_scope = TestProviderPrompt.scope_content(writer_prompt)
    assert is_binary(writer_scope["operation"]["creative_brief"])
    assert writer_scope["operation"]["creative_brief"] != ""
    assert writer_scope["operation"]["execution_brief"] =~ "场级执行简述"
    assert writer_scope["operation"]["context_text"] =~ "同源主角"
    assert writer_scope["operation"]["progress_state"] =~ "同源弧光"
    refute writer_scope["operation"]["context_text"] =~ "后读冲突角色"
    refute writer_scope["operation"]["context_text"] =~ "承重事实缺席提示"
    refute writer_scope["operation"]["progress_state"] =~ "后读冲突弧光"
    assert writer_scope["coverage"]["character_roster"]["status"] == "partial"
    assert writer_scope["coverage"]["progress_state"]["status"] == "partial"

    # B27/R02：共享规则保持静态，任务与覆盖从原生 Scope 读取；作者原文独立保留。
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~ "## 创作协作共同规则"
    assert %{"kind" => "first_draft", "materials" => [_ | _]} = writer_scope["authoring_task"]
    refute Map.has_key?(writer_scope["authoring_task"], "author_words")
    assert TestProviderPrompt.author_text(writer_prompt) == input.text

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~
             "companion_artifacts"

    # WR01：使命随简报进 writer prompt，带依据文本；越界条目不得出现。
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~
             "本章使命：本章必须让主角从被动观察转向主动寻找出口。"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~
             "· 必须推进：让主角进入异常房间并找到压力来源（依据：情节推进：主角进入异常房间并发现压力来源）"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~
             "· 不得：不直接点破旧公司实验"

    refute NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~ "不存在的伏笔"
    assert_receive {:evaluator_prompt, evaluator_prompt}, 500

    calls_before_quality =
      for message <- evaluator_prompt.messages,
          block <- Map.get(message, :blocks, []),
          block.type == "tool_call",
          do: block.name

    assert "agent_plan_draft" in calls_before_quality
    assert "chapter_mission" in calls_before_quality
    assert "submit_tentative_artifact" in calls_before_quality

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(evaluator_prompt) =~ "质量评审"
    # B71 CP4a：质量 scope 追加在同一 canonical transcript 中，不重复创作输入。
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(evaluator_prompt) =~ "## 创作协作共同规则"

    assert Enum.any?(
             RequestIR.Tools.tool_specs(evaluator_prompt),
             &(&1.name == "report_quality_findings")
           )

    assert evaluator_prompt.system.run_role == "quality_evaluation"
    assert evaluator_prompt.system.instructions =~ "本次你承担小说正文质量评审助手的角色"
    refute evaluator_prompt.system.instructions =~ "本次你承担小说正文写作助手的角色"
    refute evaluator_prompt.system.instructions =~ "AgentRun 计划起草器"

    refute Enum.any?(evaluator_prompt.messages, fn message ->
             message.role == "application_notice" and
               Enum.any?(message.blocks, &(&1.type == "text"))
           end)

    assert length(
             String.split(
               TestAgenticLoopFixtures.prompt_text(evaluator_prompt),
               NovelCommon.AuthoringSemantics.shared_rules()
             )
           ) == 2

    quality_scope = TestProviderPrompt.scope_content(evaluator_prompt)
    assert quality_scope["authoring_task"]["kind"] == "quality_evaluation"
    assert quality_scope["authoring_task"]["scope"]["coverage"] == "single"

    assert quality_scope["operation"]["prose_text"] ==
             TestAgenticLoopFixtures.prose_drafting_body()

    refute Map.has_key?(quality_scope["operation"], "creative_brief")
    assert_receive {:agent_event, :tool_completed, tool_completed}, 500
    assert tool_completed.summary =~ "质量复核已完成"
    assert_receive {:agent_event, :exploration_observed, quality_event}, 500
    assert quality_event.summary =~ "质量复核已完成"
    assert_receive {:agent_event, :exploration_observed, observation_event}, 500
    assert observation_event.summary =~ "正文草稿"
    assert_receive {:agent_event, :artifact_created, artifact_event}, 500
    assert_receive {:recorded_prose_input, recorded_text}, 500
    assert recorded_text == input.text
    assert_receive {:recorded_prose_turn, @work, recorded_result, trace}, 500
    assert recorded_result.turn_id == artifact_event.payload.turn_result.turn_id
    assert trace.trace_id == recorded_result.trace_summary.trace_ref
    assert trace.turn_result_ref == recorded_result.turn_id
    assert trace.workspace_id == @work
    assert trace.session_id == input.session_id
    assert_receive {:agent_event, :evaluation_made, prose_decision}, 500
    assert prose_decision.payload.loop_decision_type == :goal_satisfied
    assert_receive {:agent_event, :run_completed, _}, 500

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.workspace_id == "workspace-agent-prose-flow"
    assert state.run.work_id == @work
    assert_receive {:prose_reader_work_id, :character, @work}
    assert_receive {:prose_reader_work_id, :ledger, @work}
    assert_receive {:prose_reader_work_id, :written_progress, @work}
    # One physical read in the mission step, one in actual execution shared
    # by qualification, Writer and its presence check. No third read.
    assert :atomics.get(read_counts, 1) == 2
    assert :atomics.get(read_counts, 2) == 2
    refute_receive {:prose_reader_work_id, _, "work-stale-prose-input"}, 10
    refute_receive {:prose_reader_work_id, _, "workspace-agent-prose-flow"}, 10
    # WR01：context + chapter_mission + prose_writing 三步；写前推理 +1 调用。
    assert length(state.run.completed_step_refs) == 3
    assert state.run.consumed_budget.steps == 3
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.provider_calls == 4
    assert Enum.any?(state.observations, &(&1.observation_type == :artifact_created))
    assert Enum.any?(state.observations, &(&1.observation_type == :quality_review))

    turn_result = artifact_event.payload.turn_result
    assert turn_result.agent_run.run_id == run_id
    assert turn_result.agent_run.profile_ref == "prose_drafting_with_quality_v1"
    assert turn_result.tool_result.tool_name == "prose_writing"
    assert turn_result.truthfulness.artifact_adopted == false
    assert turn_result.truthfulness.production_write_performed == false

    assert String.starts_with?(
             Map.get(turn_result.trace_summary, :chapter_mission_ref),
             "mission:"
           )

    assert Enum.map(turn_result.adoption_state.pending, & &1.artifact_type) == [
             :prose_fragment,
             :character_seed,
             :foreshadowing_seed,
             :world_rule_seed,
             :constraint_seed
           ]

    assert Enum.all?(turn_result.adoption_state.pending, &(&1.adoption_status == "TENTATIVE"))
    assert length(turn_result.ui_cards) == 5
    assert Enum.all?(turn_result.ui_cards, &(&1.card_type == "candidate_set"))
    assert length(turn_result.available_actions) >= 15

    assert turn_result.quality_review.review_status == "completed"
    assert turn_result.quality_review.findings != []
    assert turn_result.trace_summary.writer_provider_call_ref == "pc-agent-prose-writer"
    assert turn_result.trace_summary.evaluator_provider_call_ref == "pc-agent-prose-evaluator"
    assert turn_result.trace_summary.provider_call_budget.writer == 2
    assert turn_result.trace_summary.provider_call_budget.evaluator == 2
    assert Enum.any?(turn_result.available_actions, &(&1.action_type == "revise_from_findings"))
  end

  test "作者已定使命在场：推理步 0 调用直取作者版进简报，不推导不覆盖（WR01b I-M6）" do
    parent = self()

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          flunk("author version present: chapter_mission must not be derived by the model")

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt),
             "pc-author-mission-planner"
           )}

        true ->
          send(parent, {:writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-author-mission-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       item_id: "author-mission-item",
                       title: "第01章：开端",
                       body: "沈洛按作者定下的使命，只做一件事：找到出口。",
                       rationale: "首稿候选。"
                     }
                   ],
                   companion_artifacts: [],
                   self_report: %{
                     assumptions: [],
                     intended_reader_effect: "压迫感",
                     used_context_refs: [],
                     risk_flags: []
                   }
                 }
               )
           }}
      end
    end

    evaluator = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-author-mission-evaluator",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls(
             "report_quality_findings",
             %{"findings" => []}
           )
       }}
    end

    author_mission = %{
      "mission_id" => "cm_author_test",
      "statement" => " \t这一章只写主角找到出口；chapter:22660419 是作者保留的技术备注。\r\n",
      "must_advance" => [%{"text" => " \n找到出口。\t"}],
      "must_avoid" => [%{"text" => "\t不解释房间来历。\n"}],
      "status" => "AUTHOR_EDITED",
      "source" => "author"
    }

    base_context = context()

    context_with_author_mission = %{
      base_context
      | structured_chapters:
          Enum.map(base_context.structured_chapters, fn chapter ->
            Map.update!(chapter, :plan_direction, &Map.put(&1, "chapter_mission", author_mission))
          end)
    }

    run_id =
      start_prose_run!(
        %{
          text: "先写第01章正文草稿，再做质量复核。",
          session_id: "session-author-mission",
          turn_id: "turn-author-mission",
          quality_provider_execution: %Execution{result_fn: evaluator},
          context_override: context_with_author_mission,
          chapter_mission_writer: fn _work_id, _seq, _map ->
            flunk("author version present: tentative mission must not be persisted")
          end
        },
        writer,
        parent
      )

    assert_receive {:writer_prompt, writer_prompt}, 2_000

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~
             "本章使命（作者已定）"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~
             "chapter:22660419"

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 3_000)

    refute Enum.any?(events, fn {event_type, _event} -> event_type == :mission_derived end)

    author_observation =
      Enum.find(events, fn {event_type, event} ->
        event_type == :exploration_observed and event.summary =~ "作者已定版"
      end)

    assert author_observation

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed

    assert Map.get(state.final_turn_result.trace_summary, :chapter_mission_ref) ==
             "mission:cm_author_test"

    assert Map.get(state.final_turn_result.trace_summary, :chapter_mission)["statement"] ==
             Map.get(state.final_turn_result.trace_summary, :chapter_mission_statement)

    assert Map.get(state.final_turn_result.trace_summary, :chapter_mission_statement) ==
             author_mission["statement"]

    assert state.stage_state.chapter_mission["must_advance"] == author_mission["must_advance"]
    assert state.stage_state.chapter_mission["must_avoid"] == author_mission["must_avoid"]

    # 规划 1 + writer 1 + evaluator 1 = 3：没有写前推理调用。
    assert state.run.consumed_budget.provider_calls == 3
  end

  test "continuation decision injects prior prose into writer and marks pending artifact for append adoption" do
    parent = self()
    prior_prose = "他在第一夜数清了灵气账单上的每一笔亏空。"
    chapter_ref = "chapter:77777777-7777-4777-8777-777777777777"

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt,
               target_chapter_ref: chapter_ref,
               target_word_count: 900
             ),
             "pc-agent-prose-cont-planner"
           )}

        true ->
          send(parent, {:writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-prose-cont-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       item_id: "agent-prose-cont-item",
                       title: "第01章：开端",
                       body: "他把亏空的名字一笔一笔誊到旧账页背面。",
                       rationale: "续写候选。"
                     }
                   ],
                   self_report: %{
                     assumptions: [],
                     intended_reader_effect: "压迫感",
                     used_context_refs: [],
                     risk_flags: []
                   }
                 }
               )
           }}
      end
    end

    evaluator = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-agent-prose-cont-eval",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls(
             "report_quality_findings",
             %{"findings" => []}
           )
       }}
    end

    input = %{
      text: "接着第01章：开端往下写约900字正文，自然衔接前文。",
      workspace_id: @work,
      work_id: @work,
      session_id: "session-agent-prose-cont",
      turn_id: "turn-agent-prose-cont",
      quality_provider_execution: %Execution{result_fn: evaluator},
      # B25 CP2b：有 ref 时前文按 ref 精确读（生产读端口同语义：ref 优先、title 兼容）。
      chapter_prose_reader:
        NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _work_id, chapter ->
          if chapter == chapter_ref, do: prior_prose, else: ""
        end),
      chapter_summary_reader: %{},
      character_reader: fn _work_id -> [] end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        input,
        context(),
        %Execution{result_fn: writer}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:writer_prompt, writer_prompt}, 2_000
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~ prior_prose

    assert_receive {:agent_event, :artifact_created, artifact_event}, 2_000
    task = TestProviderPrompt.scope_content(writer_prompt)["authoring_task"]
    assert task["kind"] == "continuation"
    assert task["scope"]["target_chapter_ref"] == chapter_ref
    assert task["output_contract"]["target_word_count"] == 900
    assert_receive {:agent_event, :run_completed, _}, 2_000

    turn_result = artifact_event.payload.turn_result
    assert turn_result.agent_run.run_id == run_id

    assert [pending] = turn_result.adoption_state.pending
    assert pending.artifact_type == :prose_fragment
    assert pending.authoring_intent == :continuation
    assert pending.target_chapter == "第01章：开端"

    # B25 CP2b：计划 step 的 chapter_ref 经 decision→MicroPlan action→provenance 进入 pending artifact。
    assert pending.target_chapter_ref == chapter_ref
  end

  # Q1a（2026-08-30，D7 连带修正）：喂前文判别改产品事实——目标章已有已采纳正文就喂，
  # 不看模型报的 authoring_intent。M9/M10c 实锤：qwen 族常省略该字段，原判别下续写
  # 盲写（前文不进上下文，时间线倒流、动作重复）。本例=模型省略 intent 但章有正文，
  # 前文必须仍进 writer prompt；采纳侧安全默认 append（D7）由 pending 断言覆盖。
  test "missing authoring_intent still injects prior prose when target chapter has accepted text" do
    parent = self()
    prior_prose = "他在第一夜数清了灵气账单上的每一笔亏空。"

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-noint-mission")}

        plan_draft_prompt?(prompt) ->
          # authoring_intent: nil = 显式 null（写新章合法态，D7 键存在性校验放行）；
          # 本例验证前文注入不看该字段，只看目标章是否已有正文。
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt, authoring_intent: nil),
             "pc-agent-prose-noint-planner"
           )}

        true ->
          send(parent, {:writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-prose-noint-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       item_id: "agent-prose-noint-item",
                       title: "第01章：开端",
                       body: "他把亏空的名字一笔一笔誊到旧账页背面。",
                       rationale: "续写候选。"
                     }
                   ],
                   self_report: %{
                     assumptions: [],
                     intended_reader_effect: "压迫感",
                     used_context_refs: [],
                     risk_flags: []
                   }
                 }
               )
           }}
      end
    end

    evaluator = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-agent-prose-noint-eval",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls(
             "report_quality_findings",
             %{"findings" => []}
           )
       }}
    end

    input = %{
      text: "接着第01章：开端往下写一段正文。",
      workspace_id: @work,
      work_id: @work,
      session_id: "session-agent-prose-noint",
      turn_id: "turn-agent-prose-noint",
      quality_provider_execution: %Execution{result_fn: evaluator},
      chapter_prose_reader:
        NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _work_id, chapter ->
          if chapter == "chapter:77777777-7777-4777-8777-777777777777", do: prior_prose, else: ""
        end),
      chapter_summary_reader: %{},
      character_reader: fn _work_id -> [] end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        input,
        context(),
        %Execution{result_fn: writer}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:writer_prompt, writer_prompt}, 2_000

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(writer_prompt) =~ prior_prose,
           "intent 缺失但章有正文时前文必须进 writer prompt"

    assert_receive {:agent_event, :artifact_created, artifact_event}, 2_000
    assert [pending] = artifact_event.payload.turn_result.adoption_state.pending
    assert pending.authoring_intent == nil
  end

  test "planner native tool-call retry is charged to AgentRun provider budget" do
    parent = self()
    {:ok, planner_counter} = Agent.start_link(fn -> 0 end)

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

        plan_draft_prompt?(prompt) ->
          attempt = Agent.get_and_update(planner_counter, fn count -> {count + 1, count + 1} end)
          send(parent, {:planner_prompt, attempt, prompt})

          # 单调用 auto：attempt 1 只回 content、缺 plan tool call → 触发一次纠错重试；
          # attempt 2 纠错后返回合法 tool call。
          if attempt == 1 do
            {:ok, %{content: "先读取正文写作上下文。", tool_calls: []}}
          else
            {:ok,
             Map.put(
               TestAgenticLoopFixtures.prose_plan_draft(prompt),
               :provider_call_id,
               "pc-agent-prose-retry-planner"
             )}
          end

        true ->
          send(parent, {:writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-prose-retry-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       item_id: "agent-prose-retry-item",
                       title: "第01章：开端",
                       body: TestAgenticLoopFixtures.prose_drafting_body(),
                       rationale: "首稿候选。"
                     }
                   ],
                   self_report: %{
                     assumptions: [],
                     intended_reader_effect: "压迫感",
                     used_context_refs: [],
                     risk_flags: []
                   }
                 }
               )
           }}
      end
    end

    evaluator = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-agent-prose-retry-eval",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls(
             "report_quality_findings",
             %{"findings" => []}
           )
       }}
    end

    input = %{
      text: "先写第01章正文草稿，再做质量复核。",
      workspace_id: @work,
      work_id: @work,
      session_id: "session-agent-prose-retry",
      turn_id: "turn-agent-prose-retry",
      quality_provider_execution: %Execution{result_fn: evaluator},
      chapter_prose_reader:
        NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _work_id, _chapter -> "" end),
      chapter_summary_reader: %{},
      character_reader: fn _work_id -> [] end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        input,
        context(),
        %Execution{result_fn: writer}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:planner_prompt, 1, initial_prompt}, 500
    assert RequestIR.Tools.tool_choice(initial_prompt) == "auto"
    assert_receive {:planner_prompt, 2, retry_prompt}, 500

    assert Enum.any?(retry_prompt.messages, fn
             %{
               role: "application_notice",
               blocks: [%{type: "validation_result", status: "failed", detail: detail}]
             } ->
               detail["message"] =~ "上一次的 AgentRun 计划 tool call 无法被系统解析"

             _ ->
               false
           end)

    assert RequestIR.Tools.tool_choice(retry_prompt) == "auto"
    refute_receive {:planner_prompt, 3, _}
    assert_receive {:writer_prompt, _writer_prompt}, 1_000
    assert_receive {:agent_event, :run_completed, _}, 2_000

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    # WR01：context + chapter_mission + prose_writing 三步。
    assert state.run.consumed_budget.steps == 3
    assert state.run.consumed_budget.tool_calls == 1
    # 规划 2（首调缺 tool call + 纠错）+ 写前推理 1 + writer 1 + evaluator 1 = 5
    assert state.run.consumed_budget.provider_calls == 5
    assert Agent.get(planner_counter, & &1) == 2
  end

  test "D1 tool failure revises plan before waiting for author" do
    parent = self()

    writer = fn prompt ->
      send(parent, :d1_provider_called)

      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt),
             "pc-agent-prose-d1-plan"
           )}

        revision_prompt?(prompt) ->
          revision_question()

        true ->
          send(parent, {:writer_prompt, prompt})
          {:error, %{type: :provider_error, message: "fixture writer failure"}}
      end
    end

    evaluator = fn _prompt -> flunk("D1 writer failure must not call quality evaluator") end

    run_id =
      start_prose_run!(
        %{
          text: "写下一章正文草稿，但 writer provider 故障。",
          session_id: "session-agent-prose-d1",
          turn_id: "turn-agent-prose-d1",
          quality_provider_execution: %Execution{result_fn: evaluator}
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 2_000)

    assert_receive {:writer_prompt, _prompt}, 500

    # CP3a：偏离信号走判断②（观察 + 续行），不再产 plan_revised 伪修订。
    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "plan_revision_await_author" in awaiting.reason_codes
    assert "agentic_deviation:D1" in awaiting.reason_codes
    assert awaiting.summary =~ "停下来"

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    # 判断② await 不消耗 replan（无模型计划修订）。
    assert state.run.consumed_budget.replans == 0
    assert state.run.consumed_budget.tool_calls == 1

    # 四次替身调用中，失败 writer 只返回错误，未提供实际 dispatch 证据。
    for _ <- 1..4, do: assert_receive(:d1_provider_called)
    refute_receive :d1_provider_called
    refute_receive {:writer_prompt, _prompt}
    assert state.run.consumed_budget.provider_calls == 3
    assert NovelPersistence.ProviderRunLog.budget_usage(run_id) == %{consumed: 3, reserved: 1}
  end

  test "writer timeout exhaustion surfaces a scoped retry reason" do
    parent = self()

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-timeout-mission")}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt),
             "pc-agent-prose-timeout-plan"
           )}

        revision_prompt?(prompt) ->
          revision_retry(prompt, "先拆场景，逐段写，缩小单次输出。")

        true ->
          send(parent, {:writer_prompt, prompt})
          {:error, %{type: :timeout, message: "fixture writer timeout"}}
      end
    end

    evaluator = fn _prompt -> flunk("writer timeout must not call quality evaluator") end

    run_id =
      start_prose_run!(
        %{
          text: "写第01章正文草稿，但 writer provider 连续超时。",
          session_id: "session-agent-prose-timeout",
          turn_id: "turn-agent-prose-timeout",
          quality_provider_execution: %Execution{result_fn: evaluator}
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 2_000)

    assert_receive {:writer_prompt, _prompt}, 500
    assert_receive {:writer_prompt, _prompt}, 500

    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert awaiting.summary =~ "正文写作调用超时（2 次）"
    assert awaiting.summary =~ "未生成草稿"
    assert "writer_timeout" in awaiting.reason_codes
    assert "writer_timeout_retry_recommended" in awaiting.reason_codes
    assert "plan_exhausted_without_completion" in awaiting.reason_codes

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    # 判断② continue 消耗一次 replan；第二次 writer 失败后进入机械停等。
    assert state.run.consumed_budget.replans == 1
    assert state.run.consumed_budget.tool_calls == 2
  end

  # B23 CP3：非 writer_timeout 的计划耗尽也必须给结构理由（步数/已核对/缺口/下一步），
  # 不只剩机械句；writer_timeout 分支的可诊断文案由上一个 case 钉住不回归。
  test "plan exhaustion without writer timeout surfaces structural author reasons (B23 CP3)" do
    parent = self()
    raw_sentinel = "RAW-PROSE-CP3-#{System.unique_integer([:positive])}"

    writer = fn prompt ->
      if plan_draft_prompt?(prompt) do
        {:ok,
         with_provider_call(
           TestAgenticLoopFixtures.plan_tool_call_result(
             "先读取正文写作上下文（#{raw_sentinel}-draft）。",
             [
               TestAgenticLoopFixtures.plan_step(
                 "read_prose_context",
                 "context_assemble",
                 "读取正文写作上下文"
               )
             ]
           ),
           "pc-b23-prose-plan"
         )}
      else
        flunk("unexpected provider call in prose CP3 fixture: #{prompt_text(prompt)}")
      end
    end

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        %{
          text: "先只读取正文写作上下文，这次先不写正文。",
          workspace_id: @work,
          work_id: @work,
          session_id: "session-b23-prose-cp3",
          turn_id: "turn-b23-prose-cp3",
          chapter_prose_reader:
            NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _work_id, _chapter -> "" end),
          chapter_summary_reader: %{},
          character_reader: fn _work_id -> [] end
        },
        context(),
        %Execution{result_fn: writer}
      )

    # replan 预算已耗尽 → 直接命中非 writer_timeout 的机械停等分支。
    run_attrs = Map.update!(planned.run_attrs, :budget, &Map.put(&1, :max_replans, 0))

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :plan_drafted, _}, 500
    assert_receive {:agent_event, :awaiting_author, awaiting}, 2_000

    assert "plan_exhausted_without_completion" in awaiting.reason_codes
    refute "writer_timeout" in awaiting.reason_codes

    summary = awaiting.summary
    assert summary =~ "计划共 1 步，已完成 1 步"
    assert summary =~ "目标产出尚未完成"
    assert summary =~ "已核对："
    assert summary =~ "下一步："
    assert summary =~ "读取正文写作上下文"
    assert summary =~ "计划中没有正文写作产出步"
    refute summary =~ raw_sentinel
    refute summary =~ "assistant_message"
    refute summary =~ "raw_prompt"

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
  end

  test "scoped writer-timeout steer grants one bounded retry and recovers the same run" do
    parent = self()
    {:ok, work} = NovelPersistence.WorkRepo.create(%{title: "原文范围重试"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.create(%{work_id: work.id})

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          call_ref =
            if prompt_contains?(prompt, "先只写当前章的第一个场景"),
              do: "pc-agent-b17-mission-v2",
              else: "pc-agent-b17-mission"

          {:ok, with_provider_call(mission_result(), call_ref)}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt),
             "pc-agent-b17-plan"
           )}

        revision_prompt?(prompt) and prompt_contains?(prompt, "先只写当前章的第一个场景") ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.plan_tool_call_result(
               "重新核定当前目标的使命，再写第一场。",
               [
                 TestAgenticLoopFixtures.plan_step(
                   "scoped_current_goal_mission",
                   "chapter_mission",
                   "核定当前目标使命。",
                   success_criteria: ["chapter_mission_derived"]
                 ),
                 TestAgenticLoopFixtures.plan_step(
                   "scoped_current_goal_prose",
                   "prose_writing",
                   "生成第01章第一场正文。",
                   kind: "act",
                   write_intent: "tentative",
                   authoring_intent: "none",
                   target_chapter: "第01章：开端",
                   requested_chapter_raw: "第01章",
                   target_word_count: 500,
                   success_criteria: ["prose_fragment_created"]
                 )
               ],
               tool_name: "agent_plan_revision",
               reason_codes: ["agent_plan_revised"]
             ),
             "pc-agent-b17-current-goal-plan"
           )}

        revision_prompt?(prompt) ->
          revision_retry(prompt, "先拆成场景，缩小单次范围后再生成。")

        prompt_contains?(prompt, "先只写当前章的第一个场景") ->
          send(parent, {:scoped_writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-b17-scoped-writer",
             content: "",
             tool_calls: [
               %{
                 id: "writer-scoped-call",
                 name: "submit_tentative_artifact",
                 arguments: %{
                   items: [
                     %{
                       item_id: "b17-scoped-prose",
                       title: "第01章：底层灵气账单（第一场）",
                       body: "陆沉舟把账单摊在桌面上，蓝灰的余额在灯下一点点暗下去。",
                       rationale: "按作者缩小范围后的第一场生成。"
                     }
                   ],
                   companion_artifacts: [],
                   self_report: %{
                     assumptions: [],
                     intended_reader_effect: "压迫感",
                     used_context_refs: [],
                     risk_flags: []
                   }
                 }
               }
             ]
           }}

        true ->
          send(parent, {:writer_prompt, prompt})
          {:error, %{type: :timeout, message: "fixture writer timeout"}}
      end
    end

    evaluator = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-agent-b17-evaluator",
         content: "",
         tool_calls: [
           %{
             id: "quality-scoped-call",
             name: "report_quality_findings",
             arguments: %{findings: []}
           }
         ]
       }}
    end

    run_id =
      start_prose_run!(
        %{
          text: "写第01章正文草稿，但 writer provider 连续超时。",
          workspace_id: work.id,
          work_id: work.id,
          session_id: session.id,
          turn_id: "turn-agent-b17-scoped-retry",
          context_override: %{context() | work_id: work.id},
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
          quality_provider_execution: %Execution{result_fn: evaluator}
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 3_000)

    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "writer_timeout" in awaiting.reason_codes
    assert "writer_timeout_retry_recommended" in awaiting.reason_codes

    raw_steer =
      "  缩小范围重试：先只写当前章的第一个场景，500 字以内；写完就停，等我确认后再继续下一个场景。Ω\n  "

    assert {:ok, _receipt} = AgentRunService.steer(run_id, raw_steer)

    recovery_events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert NovelApplication.TestAssertions.find_event!(recovery_events, :run_completed)
    assert_receive {:scoped_writer_prompt, scoped_prompt}, 1_000
    assert TestProviderPrompt.author_text(scoped_prompt) == raw_steer

    assert %{
             source_refs: [%{ref: "turn-agent-b17-scoped-retry:steer:2"}],
             blocks: [%{type: "text", text: ^raw_steer}]
           } =
             scoped_prompt.messages
             |> Enum.filter(&(&1.role == "user" and &1.provenance == "author"))
             |> List.last()

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert state.run.run_id == run_id
    assert length(state.run.pending_artifact_refs) == 1
    assert state.run.goal.version == 2
    assert state.run.plan.goal_version == 2

    transcript = state.stage_state.judgment_transcript

    tool_names =
      for message <- transcript.messages,
          block <- message.blocks,
          block.type == "tool_call",
          do: block.name

    assert tool_names == [
             "agent_plan_draft",
             "chapter_mission",
             "agent_plan_revision",
             "agent_plan_revision",
             "chapter_mission",
             "submit_tentative_artifact",
             "report_quality_findings"
           ]

    validation_results =
      for message <- transcript.messages,
          block <- message.blocks,
          block.type == "validation_result",
          do: {block.call_id, block.status, block.reason_code}

    refute Enum.any?(validation_results, &(elem(&1, 2) == "judgment_validated"))

    preparation_results = ["agent_plan_validated", "chapter_mission_validated"]
    assert Enum.count(validation_results, &(elem(&1, 2) in preparation_results)) == 5

    assert Enum.reject(
             validation_results,
             &(elem(&1, 2) in ["judgment_validated" | preparation_results])
           ) == [
             {"writer-scoped-call", "passed", "tentative_artifact_validated"},
             {"quality-scoped-call", "passed", "quality_findings_validated"}
           ]

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    assert Enum.any?(transcript.messages, fn message ->
             message.role == "scope_update" and
               Enum.any?(message.blocks, fn
                 %{type: "scope", content: content} ->
                   (get_in(content, ["operation", "revision_reason"]) || "") =~ "D1 偏离信号"

                 _ ->
                   false
               end)
           end)

    assert {:ok, restored} =
             transcript
             |> AuthoringCheckpoint.checkpoint()
             |> Jason.encode!()
             |> Jason.decode!()
             |> AuthoringTranscript.restore()

    assert length(restored.messages) == length(transcript.messages)

    assert Enum.zip(restored.messages, transcript.messages)
           |> Enum.reject(fn {restored_message, original_message} ->
             restored_message == original_message
           end) == []

    author_result =
      NovelApplication.TestAssertions.find_event!(recovery_events, :artifact_created).payload.turn_result

    refute Map.has_key?(author_result, :request_ir)
    refute Map.has_key?(author_result, :provider_session)
    assert author_result.assistant_message.text =~ "正文草稿"
    refute author_result.assistant_message.text =~ "writer-scoped-call"
    refute author_result.assistant_message.text =~ "continuation_decision"
    refute author_result.assistant_message.text =~ "prose_writing"

    assert [entry] =
             NovelPersistence.MemoryLog.transcript(session.id)
             |> Enum.filter(&(&1.role == "assistant" and &1.turn_id == author_result.turn_id))

    assert [trace] =
             NovelPersistence.TraceRepository.list_by_scope(
               work.id,
               session.id,
               author_result.turn_id
             )

    assert trace.trace_id == author_result.trace_summary.trace_ref
    assert trace.trace_id == get_in(entry.content, ["turn_result", "trace_summary", "trace_ref"])
    assert trace.turn_result_ref == author_result.turn_id

    assert {:ok, report} =
             NovelApplication.TraceReplayService.fetch_turn_report(
               work.id,
               session.id,
               author_result.turn_id
             )

    refute "turn_result_ref" in report.replay_report.missing_trace_refs
    refute report.replay_report.provider_called
  end

  for review_action <- ~w(confirm block) do
    test "D2 #{review_action} retains the delivered candidate without automatic replacement" do
      review_action = unquote(review_action)
      parent = self()
      rewrite_ref = "chapter:88888888-8888-4888-8888-888888888888"

      writer = fn prompt ->
        cond do
          mission_prompt?(prompt) ->
            {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

          plan_draft_prompt?(prompt) ->
            # 计划步带显式重写坐标：判断②续行的合成重试步必须继承坐标而非蒸发
            # （p1-chapter-overwrite-confirm 实锤：坐标丢失 → 采纳 append 绕过覆盖确认）。
            {:ok,
             with_provider_call(
               TestAgenticLoopFixtures.prose_plan_draft(
                 prompt,
                 authoring_intent: "rewrite",
                 target_chapter_ref: rewrite_ref
               ),
               "pc-agent-prose-d2-plan"
             )}

          revision_prompt?(prompt) ->
            revision_retry(prompt, "去掉无代价复活，补上规则代价。",
              append: true,
              target_chapter_ref: rewrite_ref,
              authoring_intent: "rewrite"
            )

          true ->
            send(parent, :writer_called)

            {:ok,
             %{
               provider_call_id:
                 TestAgenticLoopFixtures.unique_provider_call_id("pc-agent-prose-d2-writer"),
               content: "",
               tool_calls:
                 TestAgenticLoopFixtures.native_tool_calls(
                   "submit_tentative_artifact",
                   %{
                     items: [
                       %{
                         item_id: "agent-prose-d2-item",
                         title: "第01章：开端",
                         body: "主角无需代价就复活并推翻既有规则。",
                         rationale: "质量确认演练。"
                       }
                     ],
                     self_report: %{
                       assumptions: [],
                       intended_reader_effect: "规则冲突",
                       used_context_refs: [],
                       risk_flags: ["rule_conflict"]
                     }
                   }
                 )
             }}
        end
      end

      {:ok, eval_counter} = Agent.start_link(fn -> 0 end)

      evaluator = fn _prompt ->
        # 反例替身允许后续调用成功，确保旧机制不能靠模型拒绝掩盖重复执行。
        count = Agent.get_and_update(eval_counter, fn n -> {n, n + 1} end)

        findings =
          if count == 0 do
            [
              %{
                "quality_finding_id" => "qf_agent_rule_conflict",
                "quality_gate_ref" => "quality_gate.rule_consistency",
                "validator_ref" => "validator.rule_conflict",
                "severity" => "high",
                "action" => review_action,
                "summary" => "违反既有规则，需要处理",
                "reasoning" => "正文明确写成无需代价复活，与既有规则要求的代价冲突。",
                "evidence_spans" => [
                  %{
                    "text" => "主角无需代价就复活并推翻既有规则。"
                  }
                ],
                "impact_scope" => "paragraph",
                "revision_scope" => "paragraph",
                "confidence" => 0.94
              }
            ]
          else
            []
          end

        {:ok,
         %{
           provider_call_ref: "pc-agent-prose-d2-eval-#{count}",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls(
               "report_quality_findings",
               %{"findings" => findings}
             )
         }}
      end

      run_id =
        start_prose_run!(
          %{
            text: "写第01章正文草稿，刻意制造一个需要确认的规则冲突。",
            session_id: "session-agent-prose-d2",
            turn_id: "turn-agent-prose-d2",
            context_override:
              TestAgenticLoopFixtures.prose_drafting_context(
                @work,
                "88888888-8888-4888-8888-888888888888"
              ),
            quality_provider_execution: %Execution{result_fn: evaluator}
          },
          writer,
          parent
        )

      # confirm 不需要新写作；block 保留阻断与候选额度，不先删旧候选来准入。
      terminal = if review_action == "confirm", do: :run_completed, else: :awaiting_author
      events = NovelApplication.TestAgentEventRelay.collect_agent_events_until(terminal, 3_000)

      assert [{:artifact_created, created}] =
               Enum.filter(events, fn {type, _event} -> type == :artifact_created end)

      refute Enum.any?(events, fn {type, _} -> type == :artifact_superseded end)

      if review_action == "confirm" do
        refute Enum.any?(events, fn {_type, event} ->
                 "judgment_continue" in event.reason_codes
               end)
      else
        assert Enum.any?(events, fn {_type, event} ->
                 "candidate_budget_exhausted" in event.reason_codes
               end)
      end

      assert [pending] = created.payload.turn_result.adoption_state.pending
      assert pending.authoring_intent == :rewrite
      assert pending.target_chapter == "第01章：开端"
      assert pending.target_chapter_ref == rewrite_ref
      assert created.payload.turn_result.quality_review.policy_action == review_action

      assert {:ok, state} = AgentRunService.state(run_id)

      assert state.run.status ==
               if(review_action == "confirm", do: :completed, else: :awaiting_author)

      assert state.run.pending_artifact_refs == [pending.artifact_id]
      assert state.run.consumed_budget.tool_calls == 1
      assert Agent.get(eval_counter, & &1) == 1

      if review_action == "confirm" do
        assert state.run.consumed_budget.replans == 0
        assert state.run.consumed_budget.provider_calls == 4
        assert state.final_turn_result == created.payload.turn_result
        assert get_in(state.final_turn_result, [:agent_run, :status]) == :running
      else
        assert state.run.consumed_budget.replans == 1
      end

      assert TestProviderFactFixtures.assert_provider_fact_pairs(run_id) != []
    end
  end

  test "require_confirmation gate emits confirmation awaiting without dispatch or continuation" do
    parent = self()

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt, risk_hint: "high"),
             "pc-agent-prose-d4-plan"
           )}

        true ->
          send(parent, {:unexpected_writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-prose-d4-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{items: []}
               )
           }}
      end
    end

    evaluator = fn _prompt -> flunk("D4 gate deny must not call quality evaluator") end

    run_id =
      start_prose_run!(
        %{
          text: "写下一章正文草稿，高风险，需要确认后再执行。",
          session_id: "session-agent-prose-d4",
          turn_id: "turn-agent-prose-d4",
          quality_provider_execution: %Execution{result_fn: evaluator}
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 2_000)

    refute_receive {:unexpected_writer_prompt, _prompt}, 200

    gate = NovelApplication.TestAssertions.find_event!(events, :gate_decided)
    assert gate.payload.decision_type == :require_confirmation
    assert gate.payload.first_blocking_gate == "authority"

    # AU-04 回归修复：require_confirmation 必须直接以 confirmation TurnResult 停等，
    # 不再把 gate block 交给判断②续行（否则确认卡被 generic author_question 覆盖）。
    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "author_confirmation_required" in awaiting.reason_codes
    refute "judgment_continuation" in awaiting.reason_codes
    refute "agentic_deviation:D4" in awaiting.reason_codes

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    assert state.run.consumed_budget.replans == 0
    assert state.run.consumed_budget.tool_calls == 0

    # runtime 直连：起草 1 + 写前推理 1 = 2（确认门不再调用判断② continuation）。
    assert state.run.consumed_budget.provider_calls == 2
  end

  test "D7 deterministic missing chapter gap revises plan without calling writer provider" do
    parent = self()

    writer = fn prompt ->
      cond do
        mission_prompt?(prompt) ->
          {:ok, with_provider_call(mission_result(), "pc-agent-prose-mission")}

        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt,
               authoring_intent: "continuation",
               requested_chapter_raw: "第99章",
               target_chapter: nil
             ),
             "pc-agent-prose-d7-plan"
           )}

        revision_prompt?(prompt) ->
          revision_question()

        true ->
          send(parent, {:unexpected_writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-prose-d7-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{items: []}
               )
           }}
      end
    end

    evaluator = fn _prompt -> flunk("D7 missing policy must not call quality evaluator") end

    run_id =
      start_prose_run!(
        %{
          text: "续写第99章正文。",
          session_id: "session-agent-prose-d7",
          turn_id: "turn-agent-prose-d7",
          quality_provider_execution: %Execution{result_fn: evaluator}
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 2_000)

    refute_receive {:unexpected_writer_prompt, _prompt}, 200

    # CP3a：缺章 gap → 判断②观察（目标章裁决权在作者）→ 停等，不再产伪修订。
    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "plan_revision_await_author" in awaiting.reason_codes
    assert "agentic_deviation:D7" in awaiting.reason_codes

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    assert state.run.consumed_budget.replans == 0

    # runtime 直连：起草 1 + 写前推理 1 + 判断② 1 = 3（writer provider 未调用）。
    assert state.run.consumed_budget.provider_calls == 3
  end

  # WR01：写前推理步的确定性结果——一条依据在材料内（context() 的第 01 章计划字段）、
  # 一条越界依据（必须被 ChapterMission.bind 机械丢弃，不进 writer prompt）。
  defp mission_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "chapter_mission")
      )

  defp mission_result do
    TestAgenticLoopFixtures.mission_tool_call_result(
      "我核对了第01章计划与作品脉络：本章先让主角找到压力来源，不提前揭示旧公司实验。",
      "本章必须让主角从被动观察转向主动寻找出口。",
      must_advance: [
        %{"text" => "让主角进入异常房间并找到压力来源", "basis_ref" => "plan:1:plot_progress"},
        %{"text" => "回收一条不存在的伏笔", "basis_ref" => "ledger:information:foreshadow_unlisted"}
      ],
      must_avoid: [%{"text" => "不直接点破旧公司实验", "basis_ref" => "plan:1:information_release"}]
    )
  end

  defp plan_draft_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "agent_plan_draft")
      )

  defp revision_prompt?(prompt),
    do: Enum.any?(RequestIR.Tools.tool_specs(prompt), &(&1.name == "agent_plan_revision"))

  defp revision_question do
    revision_response(%{
      content: "",
      tool_calls: [
        %{
          "name" => "ask_author",
          "arguments" => %{"question" => "我先停下来，需要作者确认后继续。", "options" => []}
        }
      ]
    })
  end

  defp revision_retry(prompt, guidance, opts \\ []) do
    proposed =
      TestAgenticLoopFixtures.prose_plan_draft(
        prompt,
        Keyword.merge([tool_name: "agent_plan_revision"], opts)
      )

    [call] = proposed.tool_calls
    args = call["arguments"]
    steps = args["plan"]["steps"]
    prose = List.last(steps)
    revised = Map.put(prose, "description", guidance)

    revised_steps =
      if opts[:append],
        do: steps ++ [Map.put(revised, "step_id", "further-prose")],
        else: List.replace_at(steps, -1, revised)

    revision_response(%{
      proposed
      | tool_calls: [put_in(call, ["arguments", "plan", "steps"], revised_steps)]
    })
  end

  defp revision_response(result) do
    {:ok,
     Map.put(result, :provider_output, %NovelCommon.Contracts.ProviderOutput{
       provider_run_ref: TestAgenticLoopFixtures.unique_provider_call_id("prun-revision"),
       provider_call_ref: TestAgenticLoopFixtures.unique_provider_call_id("pcall-revision"),
       status: :ok,
       content: %{text: result.content, tool_calls: result.tool_calls}
     })}
  end

  defp prompt_contains?(prompt, pattern), do: prompt_text(prompt) =~ pattern

  defp prompt_text(prompt), do: TestAgenticLoopFixtures.prompt_text(prompt)

  test "B39 CP1：正文 run 开放只读探索步，观察进后续 writer prompt 且 读取计工具而不计 Provider" do
    parent = self()
    read_ref = "archive:stats"
    read_text = "已采纳正文总字数 0；卷数 0；章节数 0；已采纳角色 0；确认记忆 0。"
    {:ok, work} = NovelApplication.WorkService.create(%{title: "R05 专业计划读取"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    work_id = work.id
    {:ok, writer_counter} = Agent.start_link(fn -> 0 end)

    evaluator = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-b39-cp1-evaluator",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls(
             "report_quality_findings",
             %{"findings" => []}
           )
       }}
    end

    writer = fn prompt ->
      cond do
        plan_draft_prompt?(prompt) ->
          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.prose_plan_draft(prompt,
               exploration: {"archive_read", "stats"}
             ),
             "pc-b39-cp1-plan"
           )}

        mission_prompt?(prompt) ->
          send(parent, {:mission_prompt, prompt})

          {:ok,
           with_provider_call(
             TestAgenticLoopFixtures.mission_tool_call_result(
               "我已核对作品统计，当前还没有已采纳正文；本章先完成首稿候选。",
               "本章先完成首稿候选，交由作者审阅。",
               must_advance: [
                 %{"text" => "生成本章首稿候选，等待作者采纳", "basis_ref" => read_ref}
               ],
               must_avoid: [
                 %{"text" => "不宣称已有已采纳正文", "basis_ref" => read_ref}
               ]
             ),
             "pc-b39-cp1-mission"
           )}

        true ->
          attempt = Agent.get_and_update(writer_counter, &{&1 + 1, &1 + 1})
          provider_call_id = TestAgenticLoopFixtures.unique_provider_call_id("pc-b39-cp1-writer")
          send(parent, {:writer_attempt, attempt, provider_call_id})
          send(parent, {:writer_prompt, prompt})

          {:ok,
           with_provider_call(
             %{
               content: "",
               tool_calls:
                 TestAgenticLoopFixtures.native_tool_calls(
                   "submit_tentative_artifact",
                   %{
                     items: [
                       %{
                         item_id: "b39-cp1-prose",
                         title: "第01章：开端",
                         body: "岑雾在灯楼里核对旧账，确认前文承诺的时间没有断。",
                         rationale: "基于检索观察生成的首稿候选。"
                       }
                     ],
                     self_report: %{
                       assumptions: [],
                       intended_reader_effect: "克制",
                       used_context_refs:
                         if(attempt == 1,
                           do: [read_ref, "chapter:b39-invented"],
                           else: [read_ref]
                         ),
                       risk_flags: []
                     }
                   }
                 )
             },
             provider_call_id
           )}
      end
    end

    run_id =
      start_prose_run!(
        %{
          text: "按前文约定补写第01章正文草稿，再复核。",
          work_id: work_id,
          workspace_id: work_id,
          context_override: TestAgenticLoopFixtures.prose_drafting_context(work_id),
          session_id: session.id,
          turn_id: "turn-b39-cp1",
          trigger: %{kind: "user_message"},
          draft_chapter_ref: "chapter:77777777-7777-4777-8777-777777777777",
          quality_provider_execution: %Execution{result_fn: evaluator},
          chapter_mission_writer: fn work_id, chapter_id, mission_map ->
            send(parent, {:mission_persisted, work_id, chapter_id, mission_map})
            {:ok, :stored, mission_map}
          end
        },
        writer,
        parent
      )

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 8_000)

    plan_event = NovelApplication.TestAssertions.find_event!(events, :plan_drafted)
    target_refs = Enum.map(plan_event.payload.plan_steps, & &1.target_tool_ref)
    assert "archive_read" in target_refs

    exploration_events =
      for {:exploration_observed, event} <- events, do: event

    explore_event =
      Enum.find(exploration_events, fn event ->
        event.payload[:tool] == "archive_read" and event.payload[:query] == "stats"
      end)

    assert explore_event

    preparation_events = for {:preparation_decided, event} <- events, do: event

    assert Enum.any?(preparation_events, fn event ->
             event.payload.status == :continue_exploration and
               event.payload.tool == "archive_read"
           end)

    ready_event =
      Enum.find(preparation_events, fn event -> event.payload.status == :ready_to_write end)

    assert ready_event
    assert ready_event.payload.reason == :observations_available
    assert ready_event.payload.observation_count >= 1

    assert_receive {:writer_prompt, writer_prompt}, 1_000
    assert_receive {:writer_prompt, corrected_prompt}, 1_000
    assert_receive {:writer_attempt, 1, rejected_call_ref}
    assert_receive {:writer_attempt, 2, accepted_call_ref}
    refute rejected_call_ref == accepted_call_ref
    refute_receive {:writer_attempt, 3, _}, 20

    assert [_failure] =
             for(
               %{role: "tool", blocks: blocks} <- corrected_prompt.messages,
               %{
                 type: "validation_result",
                 status: "failed",
                 reason_code: "used_context_refs_invalid"
               } = failure <- blocks,
               do: failure
             )

    assert_receive {:mission_prompt, mission_prompt}, 1_000
    assert explore_event.payload.summary == read_text

    for prompt <- [mission_prompt, writer_prompt] do
      leaves =
        for %{role: "scope_update", blocks: [%{type: "scope", content: content}]} <-
              prompt.messages,
            get_in(content, ["operation", "role"]) == "planned_exploration",
            do: content["facts"]["exploration_result"]

      assert [
               %{
                 "source_refs" => [^read_ref],
                 "status" => "ok",
                 "content" => %{"summary" => ^read_text}
               }
             ] = leaves

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = RequestIR.Projection.project(prompt, wire)
        assert length(String.split(Jason.encode!(body), read_text)) == 2
      end
    end

    # 实际读取留在 canonical Scope，使命与 writer 只绑定它的真实来源。
    mission_items =
      TestProviderPrompt.scope_content(mission_prompt)["operation"]["mission_inputs"]["items"]

    assert Enum.filter(mission_items, &(&1["group"] == "observation")) == []
    writer_scope = TestProviderPrompt.scope_content(writer_prompt)
    refute writer_scope["operation"]["creative_brief"] =~ read_text
    writer_task = writer_scope["authoring_task"]

    assert [%{"ref" => ^read_ref, "complete?" => false}] =
             Enum.filter(writer_task["materials"], &(&1["kind"] == "observation"))

    refute read_ref in writer_task["source_refs"]

    assert_receive {:mission_persisted, ^work_id, "77777777-7777-4777-8777-777777777777",
                    persisted_mission},
                   1_000

    persisted_advance = persisted_mission["must_advance"] || persisted_mission[:must_advance]
    assert [%{"basis_ref" => ^read_ref}] = persisted_advance

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    # context + 只读探索 + chapter_mission + prose_writing = 4 步；
    # 探索步 0 provider / 1 tool，与 prose_writing 分别准入。
    assert length(state.run.completed_step_refs) == 4
    assert state.run.consumed_budget.steps == 4
    assert state.run.consumed_budget.tool_calls == 2

    # 起草1 + 使命1 + Writer2（非法引用纠错）+ 质量复核1，读取本身仍为0调用。
    assert state.run.consumed_budget.provider_calls == 5

    assert Enum.any?(
             state.observations,
             &(&1.structured_payload[:stage] == :exploration_observed and
                 &1.source_ref == "explore:archive_read:2")
           )

    # CP1c / R05：越界引用先被拒绝并留真实回执；纠正响应只绑定本次供应的材料。
    # 失败调用不能授予证据信用，最终候选保留纠正调用的字节与来源。
    artifact_event = NovelApplication.TestAssertions.find_event!(events, :artifact_created)
    turn_result = artifact_event.payload.turn_result
    summary = turn_result.trace_summary

    assert summary.used_context_refs_validation == "ok"
    assert summary.used_context_refs == [read_ref]
    assert summary.unbound_context_refs == []
    refute read_ref in summary.request_observation_refs
    assert read_ref in summary.request_base_refs
    assert summary.used_context_refs_provider_call_ref == accepted_call_ref
    assert summary.execution_counts.provider_calls == 3
    assert summary.provider_call_budget.writer == 2
    TestProviderFactFixtures.assert_provider_fact_pairs(run_id)
    assert Enum.any?(turn_result.adoption_state.pending, &(&1.artifact_type == :prose_fragment))
  end

  defp with_provider_call(result, provider_call_id),
    do: Map.put(result, :provider_call_id, provider_call_id)

  defp start_prose_run!(input_overrides, writer, parent) do
    input = TestAgenticLoopFixtures.prose_drafting_input(@work, input_overrides)

    {context_override, input} = Map.pop(input, :context_override)

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        input,
        context_override || context(),
        %Execution{result_fn: writer}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               interaction_store: planned.interaction_store,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    run_id
  end

  defp context, do: TestAgenticLoopFixtures.prose_drafting_context(@work)
end

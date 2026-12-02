defmodule NovelApplication.AgentRunPlotOutlineFlowTest do
  use NovelPersistence.DataCase, async: false
  alias NovelCommon.RequestIR

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.PlotOutlineWithContext
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.DialogueContext

  @work "work-agent-outline-flow"

  for outcome <- [:model, :author, :stale_skeleton, :stale_author] do
    test "普通作者大纲原生规划使命与候选交付边界 (#{outcome})" do
      assert_native_outline_boundary!(unquote(outcome))
    end
  end

  defp assert_native_outline_boundary!(outcome) do
    alias NovelPersistence.PlanningMissionRepo
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Volume, Work}

    parent = self()

    work =
      Repo.insert!(%Work{
        title: "主 Agent 大纲",
        target_length: 60_000,
        planned_volumes: 2,
        serial_form: "SERIALIZED"
      })

    volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "第一卷"})

    chapter =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: volume.id,
        seq: 1,
        title: "潮声",
        summary: "东门会合"
      })

    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    text = "保持已有第一章，请规划后续第二至第四章，仅三章，先给待采纳大纲。"

    items =
      for seq <- 2..4,
          do: %{
            item_id: "outline-#{seq}",
            title: "第0#{seq}章：潮声之后#{seq}",
            body: "承接东门会合，推进事件#{seq}。"
          }

    author_version? = outcome in [:author, :stale_author]

    if author_version? do
      assert {:ok, _} =
               PlanningMissionRepo.rewrite(work.id, %{
                 statement: "按作者定版承接潮声。",
                 must_advance: [%{text: "延续潮声"}]
               })
    end

    initial_mission = PlanningMissionRepo.get_mission(work.id)

    {:ok, calls} = Agent.start_link(fn -> 0 end)

    execution = %Execution{
      result_fn: fn request ->
        send(parent, {:native_outline_request, request})
        index = Agent.get_and_update(calls, &{&1, &1 + 1})
        {tool, args} = native_outline_reply(index, author_version?, outcome, work, items)

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           "",
           TestAgenticLoopFixtures.native_tool_calls(tool, args),
           TestAgenticLoopFixtures.unique_provider_call_id("pc-main-outline")
         )}
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-main-outline",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
      character_reader: &NovelPersistence.WorkArchiveRepo.characters/1,
      ledger_reader: &NovelPersistence.LedgerRepository.list_all/1,
      written_progress_reader: &NovelPersistence.LedgerRepository.written_progress/1,
      planning_mission_reader: &PlanningMissionRepo.get_mission/1,
      planning_mission_writer: &PlanningMissionRepo.put_tentative/2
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
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store,
               next_step_planner: spec.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    calls_expected = if author_version?, do: 2, else: 3

    requests =
      for _ <- 1..calls_expected do
        assert_receive {:native_outline_request, request}, 5_000
        request
      end

    expected_statement = if author_version?, do: "按作者定版承接潮声。", else: "承接东门会合。"

    assert_native_outline_requests!(requests, run_id, text, author_version?, expected_statement)
    assert_native_outline_delivery!(run_id, outcome, calls_expected, items)

    stored = PlanningMissionRepo.get_mission(work.id)

    case outcome do
      :author -> assert stored == initial_mission
      :stale_author -> assert stored["statement"] == "作者调整后的最新使命。"
      _ -> assert stored["statement"] == expected_statement
    end

    assert Repo.get!(Chapter, chapter.id) == chapter
    refute_receive {:native_outline_request, _}, 20
  end

  defp native_outline_reply(0, _author_version?, _outcome, _work, _items) do
    {"judgment_decision",
     %{action: "execute", capability: "plot_outline", dialogue_goal: "规划后续三个章节"}}
  end

  defp native_outline_reply(1, false, _outcome, _work, _items) do
    {"planning_mission",
     %{
       author_reasoning: "我先核对已有章。",
       statement: "承接东门会合。",
       must_advance: [%{text: "延续东门会合", basis_ref: "plan:1:summary"}],
       must_avoid: [],
       confidence: 0.9
     }}
  end

  defp native_outline_reply(n, author_version?, outcome, work, items)
       when n == 2 or (n == 1 and author_version?) do
    case outcome do
      :stale_skeleton ->
        alias NovelPersistence.Repo
        alias NovelPersistence.Schemas.Work

        Repo.get!(Work, work.id)
        |> Ecto.Changeset.change(planned_volumes: 3)
        |> Repo.update!()

      :stale_author ->
        {:ok, _} =
          NovelPersistence.PlanningMissionRepo.rewrite(work.id, %{statement: "作者调整后的最新使命。"})

      _ ->
        :ok
    end

    {"plot_outline", %{items: items}}
  end

  defp native_outline_reply(_, _, _, _, _), do: flunk("unexpected extra provider request")

  defp assert_native_outline_requests!(
         requests,
         run_id,
         text,
         author_version?,
         expected_statement
       ) do
    first = hd(requests)
    outline = List.last(requests)

    for request <- requests do
      assert request.system == first.system
      assert request.run.run_id == run_id
      assert request.run.profile_ref == "judgment_loop_v1"
      assert NovelTest.TestProviderPrompt.author_text(request) == text
    end

    refute "planning_mission" in Enum.map(first.tools, & &1.name)
    refute "plot_outline" in Enum.map(first.tools, & &1.name)

    unless author_version? do
      mission = Enum.at(requests, 1)
      assert "planning_mission" in Enum.map(mission.tools, & &1.name)
      refute "plot_outline" in Enum.map(mission.tools, & &1.name)

      assert get_in(NovelTest.TestProviderPrompt.scope_content(mission), [
               "operation",
               "mission_inputs",
               "mode"
             ]) == "planning"
    end

    assert get_in(NovelTest.TestProviderPrompt.scope_content(first), [
             "operation",
             "work_skeleton"
           ]) == nil

    for request <- tl(requests) do
      skeleton =
        get_in(NovelTest.TestProviderPrompt.scope_content(request), ["operation", "work_skeleton"])

      assert is_binary(skeleton)
      assert skeleton =~ "分卷规划要求：全书分 2 卷"
      assert skeleton =~ "卷蓝图要求"
    end

    assert "plot_outline" in Enum.map(outline.tools, & &1.name)
    refute "planning_mission" in Enum.map(outline.tools, & &1.name)

    assert get_in(NovelTest.TestProviderPrompt.scope_content(outline), [
             "operation",
             "planning_mission",
             "statement"
           ]) == expected_statement
  end

  defp assert_native_outline_delivery!(run_id, outcome, calls_expected, items) do
    receive do
      {:agent_event, terminal, event}
      when terminal in [:run_completed, :run_failed, :awaiting_author, :run_cancelled] ->
        if outcome in [:stale_skeleton, :stale_author] do
          assert terminal == :awaiting_author, inspect(event.reason_codes)
          assert "mission_basis_stale" in event.reason_codes
        else
          assert terminal == :run_completed, inspect(event.reason_codes)
        end
    after
      5_000 -> flunk("outline did not reach terminal state")
    end

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.provider_calls == calls_expected

    if outcome in [:stale_skeleton, :stale_author] do
      assert state.run.pending_artifact_refs == []
      assert state.run.consumed_budget.tool_calls == 0
    else
      assert state.run.consumed_budget.tool_calls == 1

      assert [%{artifact_type: :outline_draft, adoption_status: "TENTATIVE"} = candidate] =
               state.final_turn_result.adoption_state.pending

      assert Enum.map(candidate.payload.items, &Map.take(&1, [:item_id, :title, :body])) == items
      refute state.final_turn_result.truthfulness.production_write_performed
      refute state.final_turn_result.truthfulness.artifact_adopted
    end

    assert {:ok, ir} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               state.stage_state.judgment_transcript
             )

    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  for in_flight <- [:mission, :outline] do
    test "明确下一卷目标换代不交付迟到旧结果 (#{in_flight})" do
      assert_native_volume_steer!(unquote(in_flight))
    end
  end

  defp assert_native_volume_steer!(in_flight) do
    alias NovelPersistence.PlanningMissionRepo
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Volume, Work}

    work = Repo.insert!(%Work{title: "下一卷目标换代", target_length: 60_000, planned_volumes: 2})
    volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "第一卷"})

    chapter =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: volume.id,
        seq: 1,
        title: "第01章：潮声",
        summary: "东门会合"
      })

    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    toc = NovelApplication.ReadingProjectionService.toc(work.id)
    assert {:ok, scope} = NovelDomain.VolumeScope.from_toc(toc)
    assert scope.next_seq == 2
    assert scope.next_chapter_seq == 2

    items = [
      %{item_id: "steer-blueprint", title: "卷蓝图", body: "新卷｜序号：2｜目标冲突：追踪"},
      %{item_id: "steer-chapter", title: "第02章：启程", body: "所属卷：新卷\n情节推进：启程"}
    ]

    assert :ok = NovelApplication.PlotOutlineChapterRef.validate_next_volume(items, {scope, toc})

    parent = self()

    execution = %Execution{
      result_fn: fn request ->
        next_volume_steer_reply(parent, request, in_flight, items)
      end
    }

    input = %{
      text: "规划下一卷，只规划新卷与新章。",
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-volume-steer",
      volume_scope: scope,
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
      character_reader: &NovelPersistence.WorkArchiveRepo.characters/1,
      ledger_reader: &NovelPersistence.LedgerRepository.list_all/1,
      written_progress_reader: &NovelPersistence.LedgerRepository.written_progress/1,
      planning_mission_reader: &PlanningMissionRepo.get_mission/1,
      planning_mission_writer: &PlanningMissionRepo.put_tentative/2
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
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store,
               next_step_planner: spec.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:volume_in_flight, worker, previous}, 5_000
    assert previous.run.run_id == run_id

    assert get_in(NovelTest.TestProviderPrompt.scope_content(previous), [
             "operation",
             "volume_scope",
             "next_seq"
           ]) == 2

    assert get_in(NovelTest.TestProviderPrompt.scope_content(previous), [
             "operation",
             "volume_scope",
             "next_chapter_seq"
           ]) == 2

    before = PlanningMissionRepo.get_mission(work.id)
    before_steer = NovelApplication.ReadingProjectionService.toc(work.id)
    assert before_steer.volumes == toc.volumes
    assert before_steer.audit == toc.audit
    assert is_nil(before) == (in_flight == :mission)
    new_goal = "改变方向：暂停规划下一卷，只讨论为什么要保持第一卷，不要生成候选。"
    assert {:ok, %{goal_version: 2}} = AgentRunService.steer(run_id, new_goal, 1)
    send(worker, :release_volume_result)

    assert_receive {:agent_event, :evaluation_made, %{reason_codes: ["goal_version_superseded"]}},
                   5_000

    assert_receive {:steered_volume_request, current}, 5_000
    assert current.system == previous.system
    assert current.run.run_id == run_id
    assert current.run.goal["version"] == 2
    assert current.run.goal["source_ref"] == "turn-volume-steer:steer:2"
    assert NovelTest.TestProviderPrompt.author_text(current) == new_goal
    operation = NovelTest.TestProviderPrompt.scope_content(current)["operation"]
    assert is_nil(operation["volume_scope"])
    assert is_nil(operation["planning_mission"])
    assert is_nil(operation["mission_inputs"])
    assert is_nil(operation["work_skeleton"])
    refute "plot_outline" in Enum.map(current.tools, & &1.name)
    refute "planning_mission" in Enum.map(current.tools, & &1.name)

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)
    assert {:ok, finished} = AgentRunService.state(run_id)
    assert finished.run.status == :completed
    assert finished.run.goal.version == 2
    assert finished.run.profile_ref == "judgment_loop_v1"
    assert finished.run.pending_artifact_refs == []
    assert finished.final_turn_result.assistant_message.text == "保留第一卷，先讨论方向。"
    refute finished.final_turn_result.truthfulness.production_write_performed
    assert PlanningMissionRepo.get_mission(work.id) == before
    assert Repo.get!(Chapter, chapter.id) == chapter
    assert NovelApplication.ReadingProjectionService.toc(work.id) == before_steer

    assert {:ok, ir} =
             NovelApplication.AuthoringTranscript.to_request_ir(
               finished.stage_state.judgment_transcript
             )

    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    refute_received {:steered_volume_request, _}
  end

  defp next_volume_steer_reply(parent, request, in_flight, items) do
    names = Enum.map(request.tools, & &1.name)

    if request.run.goal["version"] == 2 do
      send(parent, {:steered_volume_request, request})
      {:ok, TestAgenticLoopFixtures.judgment_response("保留第一卷，先讨论方向。", [], "pc-volume-new-goal")}
    else
      {index, phase} =
        cond do
          "plot_outline" in names -> {2, :outline}
          "planning_mission" in names -> {1, :mission}
          true -> {0, :prepare}
        end

      if phase == in_flight do
        send(parent, {:volume_in_flight, self(), request})

        receive do
          :release_volume_result -> :ok
        after
          5_000 -> flunk("test did not release old volume result")
        end
      end

      {tool, args} = native_outline_reply(index, false, :model, nil, items)

      {:ok,
       TestAgenticLoopFixtures.judgment_response(
         "",
         TestAgenticLoopFixtures.native_tool_calls(tool, args),
         TestAgenticLoopFixtures.unique_provider_call_id("pc-volume-old-goal")
       )}
    end
  end

  for outcome <- [:cancelled, :commit_failed] do
    test "planning mission delivery is atomic with the run (#{outcome})" do
      assert_planning_mission_transaction!(unquote(outcome))
    end
  end

  defp assert_planning_mission_transaction!(outcome) do
    alias NovelPersistence.PlanningMissionRepo
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Volume, Work}

    parent = self()
    work = Repo.insert!(%Work{title: "规划使命事务边界"})
    volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "第一卷"})

    Repo.insert!(%Chapter{
      work_id: work.id,
      volume_id: volume.id,
      seq: 1,
      title: "海港",
      summary: "东门会合"
    })

    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    provider = %Execution{
      result_fn: fn request ->
        if planning_mission_prompt?(request) do
          send(parent, {:planning_mission_in_flight, self()})

          if outcome == :cancelled do
            receive do
              :release_planning_mission -> :ok
            after
              5_000 -> flunk("test did not release planning mission")
            end
          end

          {:ok,
           TestAgenticLoopFixtures.judgment_response(
             "",
             TestAgenticLoopFixtures.native_tool_calls("planning_mission", %{
               author_reasoning: "我先核对待写章节。",
               statement: "安排东门会合。",
               must_advance: [%{text: "承接东门会合", basis_ref: "plan:1:summary"}],
               must_avoid: [],
               confidence: 0.9
             }),
             TestAgenticLoopFixtures.unique_provider_call_id("pc-planning-transaction")
           )}
        else
          send(parent, :unexpected_outline_writer)
          {:error, %{type: :provider_error, message: "must not generate outline"}}
        end
      end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :plot_outline_with_context,
        %{
          text: "继续规划后续章节。",
          work_id: work.id,
          workspace_id: work.id,
          session_id: session.id,
          turn_id: "turn-planning-transaction",
          context_fetcher: NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
          ledger_reader: fn _ -> [] end,
          character_reader: fn _ -> [] end,
          written_progress_reader: fn _ -> nil end,
          planning_mission_writer: fn work_id, mission ->
            result = PlanningMissionRepo.put_tentative(work_id, mission)
            send(parent, {:planning_write_attempt, result})
            if outcome == :commit_failed, do: {:error, :injected_commit_failure}, else: result
          end
        },
        nil,
        provider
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

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:planning_mission_in_flight, worker}, 5_000

    if outcome == :cancelled do
      assert :ok = AgentRunService.cancel(run_id)
      send(worker, :release_planning_mission)
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_cancelled, 5_000)
      refute_received {:planning_write_attempt, _}
    else
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
      assert_received {:planning_write_attempt, {:ok, :stored, _}}
    end

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == if(outcome == :cancelled, do: :cancelled, else: :failed)
    assert PlanningMissionRepo.get_mission(work.id) == nil
    refute_received :unexpected_outline_writer
    assert state.run.pending_artifact_refs == []
  end

  test "规划使命生成后真实待写章材料变化，大纲同样在实际 Writer 前等待作者" do
    alias NovelPersistence.Repo
    alias NovelPersistence.Schemas.{Chapter, Volume, Work}
    parent = self()
    work = Repo.insert!(%Work{title: "规划使命当前资格"})
    volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "第一卷"})

    chapter =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: volume.id,
        seq: 1,
        title: "海港",
        summary: "东门会合"
      })

    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    provider = %Execution{
      result_fn: fn prompt ->
        cond do
          plan_draft_prompt?(prompt) ->
            {:ok, Map.put(plot_outline_plan_draft(), :provider_call_id, "pc-stale-outline-plan")}

          planning_mission_prompt?(prompt) ->
            send(parent, {:old_planning_mission, prompt})

            Repo.get!(Chapter, chapter.id)
            |> Ecto.Changeset.change(summary: "西门会合")
            |> Repo.update!()

            {:ok,
             %{
               content: "",
               provider_call_id:
                 TestAgenticLoopFixtures.unique_provider_call_id("pc-stale-outline-mission"),
               tool_calls:
                 TestAgenticLoopFixtures.native_tool_calls("planning_mission", %{
                   author_reasoning: "我已核对当前待写章节。",
                   statement: "下一批保留东门会合的铺垫。",
                   must_advance: [%{"text" => "承接东门会合", "basis_ref" => "plan:1:summary"}],
                   must_avoid: [],
                   confidence: 0.9
                 })
             }}

          true ->
            send(parent, {:unexpected_outline_writer, prompt})
            {:error, %{type: :provider_error, message: "must not dispatch outline"}}
        end
      end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :plot_outline_with_context,
        %{
          text: "继续规划后续章节大纲。",
          work_id: work.id,
          workspace_id: work.id,
          session_id: session.id,
          turn_id: "turn-outline-mission-stale",
          context_fetcher: NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
          ledger_reader: fn _ -> [] end,
          written_progress_reader: fn _ -> nil end,
          character_reader: fn _ -> [] end,
          planning_mission_reader: fn _ -> nil end,
          planning_mission_writer: fn _, mission -> {:ok, :stored, mission} end
        },
        nil,
        provider
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 3_000)

    assert_receive {:old_planning_mission, request}
    assert prompt_text(request) =~ "东门会合"
    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "mission_basis_stale" in awaiting.reason_codes
    refute Enum.any?(events, fn {type, _event} -> type == :artifact_created end)
    refute_received {:unexpected_outline_writer, _}
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.tool_calls == 0
    assert state.stage_state.agent_plan_cursor == 2
    assert Repo.get!(Chapter, chapter.id).summary == "西门会合"
  end

  test "R05: 卷级目标经使命与writer保持，卷蓝图沿既有采纳链落卷且零章" do
    parent = self()
    goal = "  只规划第一卷的目标冲突与人物弧光，不创建任何章节。R05VOLUMEGOAL91\r\n\n"
    blueprint_body = "第一卷｜序号：1｜目标冲突：旧债与新秩序冲突｜弧光阶段：从逃避责任到主动担当"
    {:ok, work} = NovelApplication.WorkService.create(%{title: "R05 卷级规划"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    provider = %Execution{
      result_fn: fn prompt ->
        if planning_mission_prompt?(prompt) do
          send(parent, {:r05_volume_mission, prompt})

          {:ok,
           %{
             provider_call_id: "pc-r05-volume-mission",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls("planning_mission", %{
                 author_reasoning: "本轮只规划卷级冲突与弧光。",
                 statement: "第一卷建立旧债与责任的主要冲突。",
                 must_advance: [],
                 must_avoid: [],
                 confidence: 0.9
               })
           }}
        else
          send(parent, {:r05_volume_writer, prompt})

          {:ok,
           TestAgenticLoopFixtures.native_artifact_result(
             [%{item_id: "r05-volume", title: "卷蓝图", body: blueprint_body, rationale: nil}],
             provider_call_id: "pc-r05-volume-writer"
           )}
        end
      end
    }

    input = %{
      text: goal,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-r05-volume",
      ledger_reader: fn _ -> [] end,
      written_progress_reader: fn _ -> %{chapter_seq: 0, volume_seq: 0} end,
      character_reader: fn _ -> [] end,
      planning_mission_reader: fn _ -> nil end,
      planning_mission_writer: fn _, mission -> {:ok, :stored, mission} end
    }

    context = %DialogueContext{
      work_id: work.id,
      current_chapters: [],
      structured_chapters: [],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :plot_outline_with_context,
        input,
        context,
        provider
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:r05_volume_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:r05_volume_mission, mission_prompt}, 2_000
    assert NovelTest.TestProviderPrompt.author_text(mission_prompt) == goal

    assert NovelTest.TestProviderPrompt.scope_content(mission_prompt)["goal"] == %{
             "source_input_ref" => "turn-r05-volume",
             "version" => 1
           }

    refute prompt_text(mission_prompt) =~ "下一批章节大纲尚未起草"

    assert_receive {:r05_volume_writer, writer_prompt}, 2_000
    task = NovelTest.TestProviderPrompt.scope_content(writer_prompt)["authoring_task"]
    assert NovelTest.TestProviderPrompt.author_text(writer_prompt) == goal
    assert task["author_goal"] == %{"source_input_ref" => "turn-r05-volume"}
    assert task["kind"] == "outline"
    assert task["scope"]["object_kind"] == "outline"
    refute prompt_text(writer_prompt) =~ "生成章节大纲草稿"

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = RequestIR.Projection.project(writer_prompt, wire)
      assert Jason.encode!(body) =~ "卷蓝图条目：title 必须为“卷蓝图”"
      assert length(String.split(Jason.encode!(body), "R05VOLUMEGOAL91")) == 2
      assert {:ok, mission_body} = RequestIR.Projection.project(mission_prompt, wire)
      assert length(String.split(Jason.encode!(mission_body), "R05VOLUMEGOAL91")) == 2
    end

    assert_receive {:r05_volume_event, :artifact_created, artifact_event}, 2_000
    assert_receive {:r05_volume_event, :run_completed, _}, 2_000
    turn_result = artifact_event.payload.turn_result
    assert [candidate] = turn_result.adoption_state.pending
    assert [%{title: "卷蓝图", body: ^blueprint_body}] = candidate.payload.items
    refute turn_result.truthfulness.production_write_performed

    assert {:ok, _action, adopted} =
             NovelApplication.AdoptionWorkflow.handle_adopt(
               turn_result,
               %{"artifact_id" => candidate.artifact_id, "work_id" => work.id},
               &NovelPersistence.AdoptionRepository.persist/1
             )

    assert adopted.truthfulness.production_write_performed

    assert [] =
             NovelPersistence.Repo.all(
               from(chapter in NovelPersistence.Schemas.Chapter,
                 where: chapter.work_id == ^work.id
               )
             )

    assert [%{title: "第一卷", seq: 1, blueprint: blueprint}] =
             NovelPersistence.Repo.all(
               from(volume in NovelPersistence.Schemas.Volume,
                 where: volume.work_id == ^work.id
               )
             )

    assert blueprint["goal_conflict"] == "旧债与新秩序冲突"
    assert blueprint["arc_stage"] == "从逃避责任到主动担当"
  end

  test "bounded plot outline run uses a model-drafted plan before context and outline execution" do
    parent = self()
    read_counts = :atomics.new(2, [])

    result_fn = fn prompt ->
      cond do
        # WR02：规划前推理步（一条依据在材料内、一条越界必须被丢弃）。
        planning_mission_prompt?(prompt) ->
          send(parent, {:planning_mission_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-agent-outline-mission",
             content: "",
             tool_calls: [
               %{
                 "name" => "planning_mission",
                 "arguments" => %{
                   "author_reasoning" => "我核对了账面与进度：先给超期伏笔安排回收。",
                   "statement" => "接下来的章节必须给超期伏笔安排回收。",
                   "must_advance" => [
                     %{"text" => "给旧账伏笔安排回收章", "basis_ref" => "ledger:information:foreshadow_a"},
                     %{"text" => "越界依据", "basis_ref" => "ledger:information:foreshadow_unlisted"}
                   ],
                   "must_avoid" => [
                     %{"text" => "先别动第00章既定开局", "basis_ref" => "plan:0:summary"}
                   ],
                   "confidence" => 0.9
                 }
               }
             ]
           }}

        plan_draft_prompt?(prompt) ->
          {:ok, Map.put(plot_outline_plan_draft(), :provider_call_id, "pc-agent-outline-planner")}

        true ->
          send(parent, {:provider_prompt, prompt})

          {:ok,
           TestAgenticLoopFixtures.native_artifact_result(
             [
               %{
                 "item_id" => "outline-chapter-01",
                 "title" => "第01章：债务入场",
                 "body" => "林烬在矿区债务纠纷中第一次看见旧秩序的裂缝。",
                 "rationale" => "建立主角压力与世界矛盾。"
               }
             ],
             provider_call_id: "pc-agent-outline-writer"
           )}
      end
    end

    input = %{
      text: "请基于当前作品规划十二章章节大纲。",
      workspace_id: @work,
      work_id: @work,
      session_id: "11111111-1111-4111-8111-111111111115",
      turn_id: "turn-agent-outline-flow",
      ledger_reader: fn _work_id ->
        :atomics.add_get(read_counts, 1, 1)

        [
          %{
            id: "le_a",
            ledger: "information",
            subject_ref: "foreshadow_a",
            subject_label: "伏笔：旧账",
            status: "HIDDEN",
            payload: %{"planned_reveal" => %{"kind" => "chapter", "seq" => 1}}
          }
        ]
      end,
      written_progress_reader: fn _work_id -> %{chapter_seq: 2, volume_seq: 1} end,
      character_reader: fn _work_id ->
        :atomics.add_get(read_counts, 2, 1)
        []
      end,
      # WR01c：暂定落库写端口（捕获替身，作者版读端口缺席 → 走模型推导）。
      planning_mission_reader: fn _work_id -> nil end,
      planning_mission_writer: fn work_id, mission_map ->
        send(parent, {:planning_mission_persisted, work_id, mission_map})
        {:ok, :stored, mission_map}
      end,
      # RP10: observe trace in the same result registration, not an early write.
      interaction_store: TestAgenticLoopFixtures.observe_result_trace(parent)
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :plot_outline_with_context,
        input,
        TestAgenticLoopFixtures.plot_outline_context(@work),
        %Execution{result_fn: result_fn}
      )

    assert planned.run_attrs.profile_ref == PlotOutlineWithContext.profile_ref()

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

    assert_receive {:agent_event, :run_started, _}
    # CP2b：机械步序不发 plan_drafted（付费伪计划已消灭），
    # 无计划 run 的轨道 = judgment 事件链。

    assert_receive {:agent_event, :goal_understood, context_event}, 500
    assert context_event.summary =~ "大纲规划上下文"
    assert_receive {:agent_event, :exploration_observed, context_observation}, 500
    assert context_observation.summary =~ "已组装大纲规划上下文"
    assert_receive {:agent_event, :evaluation_made, context_decision}, 500
    assert "agent_step_evaluated" in context_decision.reason_codes

    # WR02：规划前推理步——模型原话进作者可见事件，依据越界条目被机械丢弃。
    assert_receive {:planning_mission_prompt, mission_prompt}, 1_000

    mission_inputs =
      NovelTest.TestProviderPrompt.scope_content(mission_prompt)["operation"]["mission_inputs"]

    assert mission_inputs["mode"] == "planning"
    mission_refs = Enum.map(mission_inputs["items"], & &1["ref"])
    assert "ledger:information:foreshadow_a" in mission_refs
    assert "plan:0:summary" in mission_refs
    assert_receive {:agent_event, :mission_derived, mission_event}, 1_000
    assert mission_event.payload.author_narrative =~ "先给超期伏笔安排回收"
    assert mission_event.payload.dropped_unbound_count == 1

    assert mission_event.payload.basis_refs == [
             "ledger:information:foreshadow_a",
             "plan:0:summary"
           ]

    assert_receive {:agent_event, :exploration_observed, mission_observation}, 500
    assert mission_observation.summary =~ "已完成规划前推理"
    assert_receive {:agent_event, :evaluation_made, mission_decision}, 500
    assert "agent_step_evaluated" in mission_decision.reason_codes

    assert_receive {:agent_event, :evaluation_made, plan_event}, 500
    assert "agent_step_evaluated" in plan_event.reason_codes
    assert plan_event.payload.target_tool_ref == "plot_outline"
    assert_receive {:agent_event, :gate_decided, gate_event}, 500
    assert gate_event.summary =~ "系统已完成下一步执行裁决"
    assert_receive {:agent_event, :tool_started, tool_started}, 500
    assert tool_started.summary =~ "大纲规划能力"
    assert_receive {:provider_prompt, provider_prompt}, 500
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "当前 AgentStep"
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "章节大纲"
    # WR02：使命结论进规划 prompt（紧跟账面摘要段），越界条目不得出现。
    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~
             "## 本轮规划使命（写前推理，按账面与进度）"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~
             "本轮规划使命：接下来的章节必须给超期伏笔安排回收。"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~
             "· 必须推进：给旧账伏笔安排回收章"

    refute NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~ "越界依据"
    assert_receive {:agent_event, :tool_completed, tool_completed}, 500
    assert tool_completed.summary =~ "大纲草稿已生成"
    assert_receive {:agent_event, :exploration_observed, tool_observation}, 500
    assert tool_observation.summary =~ "待采纳大纲草稿"

    assert_receive {:agent_event, :exploration_observed, artifact_observation}, 500
    assert artifact_observation.summary =~ "大纲草稿"
    assert_receive {:agent_event, :artifact_created, artifact_event}, 500
    assert_receive {:agent_event, :evaluation_made, outline_decision}, 500
    assert outline_decision.payload.loop_decision_type == :goal_satisfied
    assert_receive {:agent_event, :run_completed, _}, 500

    # B59 CP1：plot_outline 工具步 trace 落库（step turn_id + tool_trace_refs）。
    assert_receive {:step_trace, @work, trace_attrs}, 500
    assert trace_attrs.turn_id =~ ":agent:"
    assert trace_attrs.session_id == "11111111-1111-4111-8111-111111111115"
    assert is_list(trace_attrs.tool_trace_refs) and trace_attrs.tool_trace_refs != []

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    TestAgenticLoopFixtures.assert_authoring_transcript(state, run_id)

    # WR02：context + planning_mission + plot_outline 三步；推理 1 调用 + writer 1 调用。
    assert length(state.run.completed_step_refs) == 3
    assert state.run.consumed_budget.steps == 3
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.provider_calls == 2
    assert :atomics.get(read_counts, 1) == 2
    assert :atomics.get(read_counts, 2) == 2
    assert Enum.any?(state.observations, &(&1.observation_type == :artifact_created))

    turn_result = artifact_event.payload.turn_result
    assert turn_result.agent_run.run_id == run_id
    assert turn_result.agent_run.profile_ref == "plot_outline_with_context_v1"
    assert turn_result.tool_result.tool_name == "plot_outline"
    assert turn_result.tool_result.output.artifact_type == :outline_draft
    assert turn_result.truthfulness.artifact_adopted == false
    assert turn_result.truthfulness.production_write_performed == false
    refute Map.has_key?(turn_result, :quality_review)

    assert [%{adoption_status: "TENTATIVE", artifact_type: :outline_draft}] =
             turn_result.adoption_state.pending

    assert turn_result.trace_summary.writer_provider_call_ref == "pc-agent-outline-writer"
    assert turn_result.trace_summary.planning_mission_ref =~ "mission:cm_"
    assert turn_result.trace_summary.planning_mission_statement == "接下来的章节必须给超期伏笔安排回收。"

    # WR01c：why 面板结构化 payload（statement+逐条+依据标签，越界条目不出现）。
    payload = turn_result.trace_summary.planning_mission
    assert payload["statement"] == "接下来的章节必须给超期伏笔安排回收。"
    assert [%{"text" => "给旧账伏笔安排回收章"} = advance] = payload["must_advance"]
    assert is_binary(advance["basis_label"])
    refute inspect(payload) =~ "越界依据"

    # WR01c：推理成功即落暂定（写端口收到 persisted_map）。
    assert_receive {:planning_mission_persisted, @work, persisted_map}, 500
    assert persisted_map["statement"] == "接下来的章节必须给超期伏笔安排回收。"
    assert turn_result.trace_summary.provider_call_budget.writer == 2
    assert turn_result.trace_summary.provider_call_budget.evaluator == 0
  end

  test "author-edited planning mission is used directly with zero mission provider calls (WR01c)" do
    parent = self()
    author_statement = " \t先收束当前支线；chapter:22660419 是作者保留的技术备注。\r\n"
    author_advance = [%{"text" => " \n收束当前支线。\t"}]
    author_avoid = [%{"text" => "\t不开新卷。\n"}]

    result_fn = fn prompt ->
      cond do
        planning_mission_prompt?(prompt) ->
          send(parent, {:planning_mission_prompt, prompt})
          {:error, :must_not_call_mission_model}

        plan_draft_prompt?(prompt) ->
          {:ok,
           Map.put(plot_outline_plan_draft(), :provider_call_id, "pc-author-outline-planner")}

        true ->
          send(parent, {:provider_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-author-outline-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       "item_id" => "outline-author-01",
                       "title" => "第01章：收束支线",
                       "body" => "按作者要求收束当前支线。",
                       "rationale" => nil
                     }
                   ]
                 }
               )
           }}
      end
    end

    input = %{
      text: "请继续规划后续章节。",
      workspace_id: @work,
      work_id: @work,
      session_id: "11111111-1111-4111-8111-111111111116",
      turn_id: "turn-agent-outline-author",
      ledger_reader: fn _work_id -> [] end,
      written_progress_reader: fn _work_id -> %{chapter_seq: 2, volume_seq: 1} end,
      character_reader: fn _work_id -> [] end,
      # WR01c：作者已定版在场 → 直接用，不再调模型（0 调用）。
      planning_mission_reader: fn _work_id ->
        %{
          "mission_id" => "cm_author_p1",
          "statement" => author_statement,
          "status" => "AUTHOR_EDITED",
          "source" => "author",
          "must_advance" => author_advance,
          "must_avoid" => author_avoid
        }
      end,
      planning_mission_writer: fn _work_id, mission_map ->
        send(parent, {:planning_mission_persisted, mission_map})
        {:ok, :stored, mission_map}
      end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :plot_outline_with_context,
        input,
        TestAgenticLoopFixtures.plot_outline_context(@work),
        %Execution{result_fn: result_fn}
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

    assert_receive {:agent_event, :run_completed, _}, 2_000
    refute_received {:planning_mission_prompt, _}
    refute_received {:planning_mission_persisted, _}

    assert_received {:provider_prompt, provider_prompt}

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~
             "本轮规划使命（作者已定）"

    assert NovelApplication.TestAgenticLoopFixtures.prompt_text(provider_prompt) =~
             "chapter:22660419"

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    # 作者版 0 调用：三步不变，provider 调用只剩 writer 1 次。
    assert state.run.consumed_budget.steps == 3
    assert state.run.consumed_budget.provider_calls == 1

    assert state.final_turn_result.trace_summary.planning_mission_statement == author_statement
    assert state.stage_state.planning_mission["must_advance"] == author_advance
    assert state.stage_state.planning_mission["must_avoid"] == author_avoid

    assert state.final_turn_result.trace_summary.planning_mission["status"] == "AUTHOR_EDITED"
  end

  defp planning_mission_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "planning_mission")
      )

  defp plan_draft_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "agent_plan_draft")
      )

  defp plot_outline_plan_draft do
    TestAgenticLoopFixtures.plan_tool_call_result(
      "先读取章节大纲规划上下文，再生成章节大纲草稿。",
      [
        TestAgenticLoopFixtures.plan_step(
          "context_assemble",
          "context_assemble",
          "先读取章节大纲规划上下文。",
          success_criteria: ["outline_context_observation_created"]
        ),
        TestAgenticLoopFixtures.plan_step(
          "plot_outline",
          "plot_outline",
          "基于已读取的章节上下文生成章节大纲草稿。",
          kind: "act",
          write_intent: "tentative",
          success_criteria: ["tentative_outline_draft_created"]
        )
      ],
      reason_codes: ["agent_plan_drafted", "plot_outline_plan_drafted"]
    )
  end

  defp prompt_text(prompt), do: TestAgenticLoopFixtures.prompt_text(prompt)

  # B11A CP3（VS-00J §3.2 形态 A）：run 级 volume_scope 经 DialoguePlanningService →
  # plot_outline flow → TurnExecutionService 进入规划 prompt；scope 版分卷指令替换全书卷数指令。
  test "开新卷动作：volume_scope 经 flow 进入 plot_outline prompt（scope 段 + scope 分卷指令）" do
    parent = self()

    result_fn = fn prompt ->
      cond do
        planning_mission_prompt?(prompt) ->
          {:ok,
           %{
             provider_call_id: "pc-scope-mission",
             content: "",
             tool_calls: [
               %{
                 "name" => "planning_mission",
                 "arguments" => %{
                   "author_reasoning" => "本轮只规划下一卷的开篇章节。",
                   "statement" => "本轮只规划下一卷的开篇章节。",
                   "must_advance" => [],
                   "must_avoid" => [],
                   "confidence" => 0.9
                 }
               }
             ]
           }}

        plan_draft_prompt?(prompt) ->
          {:ok, Map.put(plot_outline_plan_draft(), :provider_call_id, "pc-scope-planner")}

        true ->
          send(parent, {:scope_writer_prompt, prompt})

          {:ok,
           %{
             provider_call_id: "pc-scope-writer",
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{
                   items: [
                     %{
                       "item_id" => "outline-chapter-08",
                       "title" => "第08章：归墟",
                       "body" => "下一卷开篇：旧秩序裂开第一道口子。",
                       "rationale" => "开启下一卷。"
                     }
                   ]
                 }
               )
           }}
      end
    end

    scope = %{
      next_seq: 3,
      current_volume_seq: 2,
      current_volume_title: "第二卷·裂变",
      next_chapter_seq: 8,
      existing_volume_count: 2,
      existing_chapter_count: 7
    }

    input = %{
      text: "请规划下一卷（第3卷）的卷蓝图与该卷开篇章节大纲。",
      workspace_id: @work,
      work_id: @work,
      session_id: "11111111-1111-4111-8111-111111111117",
      turn_id: "turn-scope-flow",
      volume_scope: scope,
      ledger_reader: fn _work_id -> [] end,
      written_progress_reader: fn _work_id -> %{chapter_seq: 7, volume_seq: 2} end,
      character_reader: fn _work_id -> [] end,
      planning_mission_reader: fn _work_id -> nil end,
      planning_mission_writer: fn _work_id, mission_map -> {:ok, :stored, mission_map} end
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :plot_outline_with_context,
        input,
        scope_context(),
        %Execution{result_fn: result_fn}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn _event ->
                 :ok
               end),
               interaction_input: planned.interaction_input,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:scope_writer_prompt, writer_prompt}, 2_000
    text = prompt_text(writer_prompt)

    assert text =~ "## 本轮规划范围（机械给定，不得改）"
    assert text =~ "本轮只规划下一卷：第 3 卷"
    assert text =~ "当前已有 2 卷"
    assert text =~ "当前卷《第二卷·裂变》"
    assert text =~ "下一章号从 8 开始"
    assert text =~ "不要重规划已有卷/已有章"
    # 分卷指令也换成 scope 版，旧「全书分 3 卷」不得再出现。
    assert text =~ "本轮只规划第 3 卷"
    refute text =~ "全书分 3 卷"

    # 顺序：全书规划段在前、本轮规划范围段紧随其后。
    assert :binary.match(text, "## 全书规划（连载参照）") != :nomatch
    assert :binary.match(text, "## 本轮规划范围") != :nomatch

    assert :binary.match(text, "## 全书规划（连载参照）") |> elem(0) <
             :binary.match(text, "## 本轮规划范围") |> elem(0)
  end

  defp scope_context do
    %DialogueContext{
      work_id: @work,
      current_work_snapshot: %{target_length: 140_000, planned_volumes: 3},
      current_chapters: ["第01章：开局设定"],
      structured_chapters: [
        %{
          title: "第01章：开局设定",
          seq: 1,
          summary: "矿区旧债与主角压力已经建立。",
          has_prose: true
        }
      ],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }
  end
end

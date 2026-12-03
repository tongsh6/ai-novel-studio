defmodule NovelApplication.AgentRunPlotOutlineFlowTest do
  use NovelPersistence.DataCase, async: false
  alias NovelCommon.RequestIR

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures

  @author_statement " \t先收束当前支线；chapter:22660419 是作者保留的技术备注。\r\n"
  @author_advance [%{"text" => " \n收束当前支线。\t"}]
  @author_avoid [%{"text" => "\t不开新卷。\n"}]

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

    prepare_outline_source!(author_version?, work.id, chapter.id)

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

    run_id = start_outline!(work.id, session.id, "turn-main-outline", text, execution)

    calls_expected = if author_version?, do: 2, else: 3

    requests =
      for _ <- 1..calls_expected do
        assert_receive {:native_outline_request, request}, 5_000
        request
      end

    expected_statement = if author_version?, do: @author_statement, else: "承接东门会合。"

    assert_native_outline_requests!(requests, run_id, text, author_version?, expected_statement)
    state = assert_native_outline_delivery!(run_id, outcome, calls_expected, items)

    stored = PlanningMissionRepo.get_mission(work.id)

    case outcome do
      :author -> assert stored == initial_mission
      :stale_author -> assert stored["statement"] == "作者调整后的最新使命。"
      _ -> assert stored["statement"] == expected_statement
    end

    if outcome in [:author, :model] do
      assert_outline_trace!(state, work.id, session.id, expected_statement)

      assert_mission_binding!(
        outcome,
        List.last(requests),
        state.final_turn_result.trace_summary.planning_mission
      )
    end

    assert Repo.get!(Chapter, chapter.id) == chapter
    refute_receive {:native_outline_request, _}, 20
  end

  defp prepare_outline_source!(true, work_id, _chapter_id) do
    assert {:ok, _} =
             NovelPersistence.PlanningMissionRepo.rewrite(work_id, %{
               statement: @author_statement,
               must_advance: @author_advance,
               must_avoid: @author_avoid
             })
  end

  defp prepare_outline_source!(false, work_id, chapter_id) do
    assert {:ok, _} =
             NovelPersistence.LedgerRepository.upsert(%{
               work_id: work_id,
               ledger: "information",
               subject_kind: "foreshadow",
               subject_ref: "foreshadow_a",
               subject_label: "伏笔：旧账",
               status: "HIDDEN",
               payload: %{"planned_reveal" => %{"kind" => "chapter", "seq" => 1}},
               source_refs: ["chapter:#{chapter_id}"]
             })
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
       must_advance: [
         %{text: "给旧账伏笔安排回收章", basis_ref: "ledger:information:foreshadow_a"},
         %{text: "越界依据", basis_ref: "ledger:information:foreshadow_unlisted"}
       ],
       must_avoid: [%{text: "不要改动东门会合", basis_ref: "plan:1:summary"}],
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

      inputs =
        get_in(NovelTest.TestProviderPrompt.scope_content(mission), [
          "operation",
          "mission_inputs"
        ])

      assert inputs["mode"] == "planning"
      refs = Enum.map(inputs["items"], & &1["ref"])
      assert "ledger:information:foreshadow_a" in refs
      assert "plan:1:summary" in refs
      refute "ledger:information:foreshadow_unlisted" in refs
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
    state
  end

  defp assert_outline_trace!(state, work_id, session_id, statement) do
    result = state.final_turn_result
    trace = NovelPersistence.TraceRepository.get_by_trace_id(result.trace_summary.trace_ref)
    assert trace.workspace_id == work_id
    assert trace.session_id == session_id
    assert trace.turn_id == result.turn_id
    assert trace.tool_trace_refs != []
    assert result.agent_run.run_id == state.run.run_id
    assert result.tool_result.tool_name == "plot_outline"
    assert result.tool_result.output.artifact_type == :outline_draft
    assert result.trace_summary.planning_mission_statement == statement
    assert result.trace_summary.planning_mission_ref =~ "mission:cm_"
    assert result.trace_summary.writer_provider_call_ref =~ "pc-main-outline"
    refute Map.has_key?(result, :quality_review)
    assert_receive {:agent_event, :gate_decided, _}
    assert_receive {:agent_event, :tool_started, _}
    assert_receive {:agent_event, :tool_completed, _}
    assert_receive {:agent_event, :artifact_created, _}
  end

  defp assert_mission_binding!(:author, request, payload) do
    supplied =
      NovelTest.TestProviderPrompt.scope_content(request)["operation"]["planning_mission"]

    for mission <- [supplied, payload] do
      assert mission["status"] == "AUTHOR_EDITED"
      assert mission["statement"] == @author_statement
      assert mission["must_advance"] == @author_advance
      assert mission["must_avoid"] == @author_avoid
    end

    refute_received {:agent_event, :mission_derived, _}
  end

  defp assert_mission_binding!(:model, request, payload) do
    assert_receive {:agent_event, :mission_derived, event}
    assert event.payload.author_narrative == "我先核对已有章。"
    assert event.payload.dropped_unbound_count == 1
    assert event.payload.basis_refs == ["ledger:information:foreshadow_a", "plan:1:summary"]

    {_receipt, original_call} = planning_mission_exchange!(request.messages, "passed")

    assert Enum.any?(
             original_call.arguments["must_advance"],
             &(&1["basis_ref"] == "ledger:information:foreshadow_unlisted" and
                 &1["text"] == "越界依据")
           )

    supplied =
      NovelTest.TestProviderPrompt.scope_content(request)["operation"]["planning_mission"]

    for mission <- [supplied, payload] do
      assert [%{"text" => "给旧账伏笔安排回收章"} = advance] = mission["must_advance"]
      assert is_binary(advance["basis_label"])
      assert [%{"text" => "不要改动东门会合"}] = mission["must_avoid"]
      refute inspect(mission) =~ "越界依据"
    end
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

    assert {:error, :planning_volume_scope_stale} =
             DialoguePlanningService.plan_agent_run(%{
               text: "规划下一卷",
               work_id: work.id,
               session_id: session.id,
               volume_scope: %{scope | next_chapter_seq: 3}
             })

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

    run_id =
      start_outline!(work.id, session.id, "turn-volume-steer", "规划下一卷，只规划新卷与新章。", execution,
        volume_scope: scope
      )

    assert_receive {:volume_in_flight, worker, previous}, 5_000
    on_exit(fn -> send(worker, :release_volume_result) end)
    assert previous.run.run_id == run_id

    assert {:ok, active} = AgentRunService.state(run_id)
    assert active.run.authority_scope[:volume_scope] == scope

    record = NovelPersistence.AgentRunLog.get_run(run_id)
    assert {:ok, restored} = NovelApplication.AgentRunPersistence.restore_run(record)

    assert NovelDomain.VolumeScope.normalize(NovelDomain.AgentRun.author_volume_scope(restored)) ==
             scope

    user = Enum.find(NovelPersistence.MemoryLog.transcript(session.id), &(&1.role == "user"))
    assert user.turn_id == "turn-volume-steer"
    assert user.content["volume_scope"] == Jason.decode!(Jason.encode!(scope))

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

    operation = NovelTest.TestProviderPrompt.scope_content(previous)["operation"]
    scope_facts = operation["volume_scope"]
    assert scope_facts["current_volume_title"] == "第一卷"
    assert scope_facts["existing_volume_count"] == 1
    assert scope_facts["existing_chapter_count"] == 1
    skeleton = operation["work_skeleton"]
    assert skeleton =~ "本轮只规划第 2 卷"
    assert skeleton =~ "当前已有 1 卷，当前卷《第一卷》"
    assert skeleton =~ "下一章号从 2 开始"
    assert skeleton =~ "不要重规划已有卷/已有章"
    refute skeleton =~ "全书分 2 卷"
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
    refute Map.has_key?(finished.run.authority_scope, :volume_scope)

    assert {:ok, restored_after} =
             run_id
             |> NovelPersistence.AgentRunLog.get_run()
             |> NovelApplication.AgentRunPersistence.restore_run()

    assert is_nil(NovelDomain.AgentRun.author_volume_scope(restored_after))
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
        cond do
          has_tool?(request, "planning_mission") ->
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

          has_tool?(request, "plot_outline") ->
            send(parent, :unexpected_outline_writer)
            {:error, %{type: :provider_error, message: "must not generate outline"}}

          true ->
            choose_outline()
        end
      end
    }

    run_id =
      start_outline!(work.id, session.id, "turn-planning-transaction", "继续规划后续章节。", provider,
        planning_mission_writer: fn work_id, mission ->
          result = PlanningMissionRepo.put_tentative(work_id, mission)
          send(parent, {:planning_write_attempt, result})
          if outcome == :commit_failed, do: {:error, :injected_commit_failure}, else: result
        end
      )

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

  test "规划使命推导在途时待写章材料已变化，在交付使命或调用大纲前停等" do
    alias NovelPersistence.PlanningMissionRepo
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
          has_tool?(prompt, "planning_mission") ->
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

          has_tool?(prompt, "plot_outline") ->
            send(parent, {:unexpected_outline_writer, prompt})
            {:error, %{type: :provider_error, message: "must not dispatch outline"}}

          true ->
            choose_outline()
        end
      end
    }

    run_id = start_outline!(work.id, session.id, "turn-stale-mission", "继续规划后续章节大纲。", provider)

    events =
      NovelApplication.TestAgentEventRelay.collect_agent_events_until(:awaiting_author, 3_000)

    assert_receive {:old_planning_mission, request}
    assert TestAgenticLoopFixtures.prompt_text(request) =~ "东门会合"
    refute_received {:old_planning_mission, _}
    assert PlanningMissionRepo.get_mission(work.id) == nil
    awaiting = NovelApplication.TestAssertions.find_event!(events, :awaiting_author)
    assert "mission_basis_stale" in awaiting.reason_codes
    refute Enum.any?(events, fn {type, _event} -> type == :artifact_created end)
    refute_received {:unexpected_outline_writer, _}
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :awaiting_author
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.tool_calls == 0
    assert state.run.consumed_budget.provider_calls == 2
    transcript = state.stage_state.judgment_transcript
    {receipt, original_call} = planning_mission_exchange!(transcript.messages, "failed")
    assert original_call.arguments["statement"] == "下一批保留东门会合的铺垫。"
    assert get_in(receipt, [:detail, "stop_reason"]) == "mission_basis_stale"
    assert {:ok, ir} = NovelApplication.AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert Repo.get!(Chapter, chapter.id).summary == "西门会合"
  end

  test "卷级作者目标经规划使命与大纲原生调用保持，采纳卷蓝图只创建卷" do
    parent = self()
    goal = "  只规划第一卷的目标冲突与人物弧光，不创建任何章节。R05VOLUMEGOAL91\r\n\n"
    blueprint_body = "第一卷｜序号：1｜目标冲突：旧债与新秩序冲突｜弧光阶段：从逃避责任到主动担当"
    {:ok, work} = NovelApplication.WorkService.create(%{title: "R05 卷级规划"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    provider = %Execution{
      result_fn: fn prompt ->
        cond do
          has_tool?(prompt, "planning_mission") ->
            send(parent, {:r05_volume_mission, prompt})

            native_response("planning_mission", %{
              author_reasoning: "本轮只规划卷级冲突与弧光。",
              statement: "第一卷建立旧债与责任的主要冲突。",
              must_advance: [],
              must_avoid: [],
              confidence: 0.9
            })

          has_tool?(prompt, "plot_outline") ->
            send(parent, {:r05_volume_writer, prompt})

            native_response("plot_outline", %{
              items: [%{item_id: "r05-volume", title: "卷蓝图", body: blueprint_body}]
            })

          true ->
            choose_outline()
        end
      end
    }

    run_id = start_outline!(work.id, session.id, "turn-r05-volume", goal, provider)
    assert_receive {:r05_volume_mission, mission_prompt}, 2_000
    assert NovelTest.TestProviderPrompt.author_text(mission_prompt) == goal

    assert %{
             "source_input_ref" => "turn-r05-volume",
             "version" => 1,
             "provenance" => "application"
           } = NovelTest.TestProviderPrompt.scope_content(mission_prompt)["goal"]

    refute TestAgenticLoopFixtures.prompt_text(mission_prompt) =~ "下一批章节大纲尚未起草"

    assert_receive {:r05_volume_writer, writer_prompt}, 2_000
    assert NovelTest.TestProviderPrompt.author_text(writer_prompt) == goal
    assert writer_prompt.run.run_id == run_id
    assert writer_prompt.system == mission_prompt.system
    assert writer_prompt.run.profile_ref == "judgment_loop_v1"

    assert get_in(
             NovelTest.TestProviderPrompt.scope_content(writer_prompt),
             ["operation", "planning_mission", "statement"]
           ) == "第一卷建立旧债与责任的主要冲突。"

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = RequestIR.Projection.project(writer_prompt, wire)
      assert Jason.encode!(body) =~ "卷蓝图条目：title 必须为“卷蓝图”"
      assert length(String.split(Jason.encode!(body), "R05VOLUMEGOAL91")) == 2
      assert {:ok, mission_body} = RequestIR.Projection.project(mission_prompt, wire)
      assert length(String.split(Jason.encode!(mission_body), "R05VOLUMEGOAL91")) == 2
    end

    assert_receive {:agent_event, :artifact_created, _}, 5_000
    assert_receive {:agent_event, :run_completed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    turn_result = state.final_turn_result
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

  defp planning_mission_exchange!(messages, expected_status) do
    blocks = Enum.flat_map(messages, & &1.blocks)

    assert [call] =
             Enum.filter(blocks, &(&1.type == "tool_call" and &1.name == "planning_mission"))

    assert [receipt] =
             Enum.filter(blocks, &(&1.type == "validation_result" and &1.call_id == call.call_id))

    assert receipt.status == expected_status
    {receipt, call}
  end

  defp has_tool?(request, name), do: Enum.any?(request.tools, &(&1.name == name))

  defp choose_outline do
    native_response("judgment_decision", %{
      action: "execute",
      capability: "plot_outline",
      dialogue_goal: "规划待采纳大纲"
    })
  end

  defp native_response(tool, args) do
    {:ok,
     TestAgenticLoopFixtures.judgment_response(
       "",
       TestAgenticLoopFixtures.native_tool_calls(tool, args),
       TestAgenticLoopFixtures.unique_provider_call_id("pc-" <> tool)
     )}
  end

  defp start_outline!(work_id, session_id, turn_id, goal, execution, overrides \\ []) do
    parent = self()

    input =
      Map.merge(
        %{
          text: goal,
          work_id: work_id,
          workspace_id: work_id,
          session_id: session_id,
          turn_id: turn_id,
          interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
          character_reader: &NovelPersistence.WorkArchiveRepo.characters/1,
          ledger_reader: &NovelPersistence.LedgerRepository.list_all/1,
          written_progress_reader: &NovelPersistence.LedgerRepository.written_progress/1,
          planning_mission_reader: &NovelPersistence.PlanningMissionRepo.get_mission/1,
          planning_mission_writer: &NovelPersistence.PlanningMissionRepo.put_tentative/2
        },
        Map.new(overrides)
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    assert spec.run_attrs.profile_ref == "judgment_loop_v1"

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
    run_id
  end
end

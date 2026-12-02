defmodule NovelApplication.AgentRunMissionFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelCommon.RequestIR
  alias NovelPersistence.Schemas.Chapter

  for {bound?, outcome} <- [
        {false, :completed},
        {true, :completed},
        {true, :cancelled},
        {true, :steered},
        {true, :commit_failed}
      ] do
    test "同名章节：模型提议、作者选章及失效结果的使命边界 (bound=#{bound?}, outcome=#{outcome})" do
      assert_mission_boundary!(unquote(bound?), unquote(outcome))
    end
  end

  defp assert_mission_boundary!(bound?, outcome) do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{title: "两个独立的同名章节"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    {:ok, _} =
      NovelPersistence.AdoptionRepository.persist(%{
        actor_ref: "author",
        work_id: work.id,
        source_turn_ref: "turn-r08-identity-seed",
        artifact_id: "as-r08-identity-seed",
        artifact_type: :outline_draft,
        base_revision: 1,
        content: "第01章：北岸: 从北岸出发。\n第02章：南岸: 从南岸出发。",
        summary: "两个独立章节"
      })

    [first, target] =
      Chapter
      |> Repo.all()
      |> Enum.filter(&(&1.work_id == work.id))
      |> Enum.sort_by(& &1.seq)

    [first, target] =
      Enum.map([{first, "北岸独有的设计材料"}, {target, "南岸独有的设计材料"}], fn {chapter, fact} ->
        chapter
        |> Chapter.changeset(%{
          title: "潮声",
          summary: fact,
          plan_direction: %{"plot_progress" => fact}
        })
        |> Repo.update!()
      end)

    target_ref = "chapter:#{target.id}"
    text = "为第02章《潮声》写首稿，只写第二章。"

    writer = mission_boundary_writer(parent, target_ref, "chapter:#{first.id}", outcome)

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-r08-target-identity",
      draft_chapter_ref: if(bound?, do: target_ref),
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
      chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
      chapter_mission_writer: fn work_id, chapter_id, mission ->
        result = NovelPersistence.ChapterMissionRepo.put_tentative(work_id, chapter_id, mission)
        send(parent, {:mission_write_attempt, result})
        if outcome == :commit_failed, do: {:error, :injected_commit_failure}, else: result
      end,
      quality_provider_execution: quality_review(parent, "pc-r08-target-review")
    }

    if bound? do
      assert {:ok, selected} =
               DialoguePlanningService.plan_agent_run(input, nil, %Execution{result_fn: writer})

      assert selected.run_attrs.profile_ref == "judgment_loop_v1"
      assert selected.run_attrs.authority_scope.draft_chapter_ref == target_ref
      assert {:ok, other} = NovelApplication.WorkService.create(%{title: "隔离作品"})

      assert {:error, :invalid_author_draft_target} =
               DialoguePlanningService.plan_agent_run(
                 %{input | work_id: other.id},
                 nil,
                 %Execution{result_fn: writer}
               )

      assert {:error, :invalid_author_draft_target} =
               DialoguePlanningService.plan_agent_run(
                 %{input | draft_chapter_ref: "chapter:missing"},
                 nil,
                 %Execution{result_fn: writer}
               )
    end

    assert {:ok, planned} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               %Execution{result_fn: writer}
             )

    assert planned.run_attrs.profile_ref == "judgment_loop_v1"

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

    assert_mission_outcome!(outcome, run_id, target_ref)

    if bound? do
      assert_receive {:identity_mission_prompt, mission_prompt}

      mission_text =
        mission_prompt
        |> NovelTest.TestProviderPrompt.scope_content()
        |> get_in(["operation", "mission_inputs"])
        |> Jason.encode!()

      assert mission_text =~ "南岸独有的设计材料"
      refute mission_text =~ "北岸独有的设计材料"
    else
      refute_received {:identity_mission_prompt, _}
      refute_received {:mission_write_attempt, _}
      assert {:ok, state} = AgentRunService.state(run_id)
      refute NovelDomain.AgentRun.author_draft_chapter_ref(state.run)
      refute state.stage_state[:chapter_mission]
    end

    assert {:ok, %{mission: nil}} = NovelPersistence.ChapterMissionRepo.get(work.id, first.id)

    if bound? and outcome == :completed do
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.stage_state.chapter_mission["statement"] == "完成南岸的行动。"

      assert {:ok, %{mission: %{"statement" => "完成南岸的行动。"}}} =
               NovelPersistence.ChapterMissionRepo.get(work.id, target.id)
    else
      assert {:ok, %{mission: nil}} =
               NovelPersistence.ChapterMissionRepo.get(work.id, target.id)
    end
  end

  defp mission_boundary_writer(parent, target_ref, first_ref, outcome) do
    fn prompt ->
      cond do
        prompt.run[:profile_ref] == "judgment_loop_v1" and prompt.run.goal["version"] == 2 ->
          steered_chapter_discussion(parent, prompt, first_ref)

        Enum.any?(RequestIR.Tools.tool_specs(prompt), &(&1.name == "chapter_mission")) ->
          send(parent, {:identity_mission_prompt, prompt})

          wait_for_mission_release(parent, outcome)

          {:ok,
           Map.put(
             TestAgenticLoopFixtures.mission_tool_call_result(
               "先推进南岸的行动。",
               "完成南岸的行动。",
               must_advance: [%{"text" => "推进南岸", "basis_ref" => "plan:2:plot_progress"}]
             ),
             :provider_call_id,
             "pc-r08-target-mission"
           )}

        true ->
          main_mission_boundary_prose(parent, prompt, target_ref, %{
            item_id: "identity-target-draft",
            title: "潮声",
            body: "她沿着南岸的石阶走下去。"
          })
      end
    end
  end

  defp main_mission_boundary_prose(parent, prompt, target_ref, item) do
    refs =
      prompt
      |> RequestIR.usable_observations()
      |> Enum.filter(
        &(&1.content["tool"] == "chapter_read" and &1.coverage["chapter_ref"] == target_ref)
      )
      |> Enum.map(& &1.content["observation_ref"])

    if refs == [] do
      call =
        TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
          action: "explore",
          explore_request: %{
            tool: "chapter_read",
            query: Jason.encode!(%{chapter_ref: target_ref, offset: 0})
          }
        })

      {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-r08-target-read")}
    else
      send(parent, {:identity_writer_prompt, prompt})

      call =
        TestAgenticLoopFixtures.judgment_call("prose_writing", %{
          authoring_intent: "none",
          target_chapter_ref: target_ref,
          items: [item],
          self_report: %{used_context_refs: refs}
        })

      {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-r08-target-writer")}
    end
  end

  defp quality_review(parent, provider_ref) do
    %Execution{
      result_fn: fn prompt ->
        send(parent, {:mission_quality_review, prompt})

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           "",
           TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{findings: []}),
           provider_ref
         )}
      end
    }
  end

  defp steered_chapter_discussion(parent, prompt, first_ref) do
    send(parent, {:steered_chapter_prompt, prompt})

    read =
      prompt
      |> RequestIR.usable_observations()
      |> Enum.find(
        &(&1.content["tool"] == "chapter_read" and &1.coverage["chapter_ref"] == first_ref)
      )

    if read do
      {:ok,
       TestAgenticLoopFixtures.judgment_response("第一章的设计材料是北岸独有的设计材料。", [], "pc-steer-reply")}
    else
      call =
        TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
          action: "explore",
          explore_request: %{
            tool: "chapter_read",
            query: Jason.encode!(%{chapter_ref: first_ref, offset: 0})
          }
        })

      {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-steer-read")}
    end
  end

  defp wait_for_mission_release(parent, outcome) when outcome in [:cancelled, :steered] do
    send(parent, {:mission_in_flight, self()})

    receive do
      :release_mission -> :ok
    after
      5_000 -> raise "test did not release mission"
    end
  end

  defp wait_for_mission_release(_parent, _outcome), do: :ok

  defp assert_mission_outcome!(:cancelled, run_id, _target_ref) do
    assert_receive {:mission_in_flight, worker}, 5_000
    assert :ok = AgentRunService.cancel(run_id)
    assert {:ok, %{run: %{status: :cancelling}}} = AgentRunService.state(run_id)
    send(worker, :release_mission)
    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_cancelled, 5_000)
    assert {:ok, %{run: %{status: :cancelled}}} = AgentRunService.state(run_id)
    refute_received {:mission_write_attempt, _}
    refute_received {:identity_writer_prompt, _}
  end

  defp assert_mission_outcome!(:steered, run_id, target_ref) do
    assert_receive {:mission_in_flight, worker}, 5_000

    new_goal = "换一个方向，先告诉我第一章的设计材料，不要写正文。"

    assert {:ok, %{goal_version: 2}} = AgentRunService.steer(run_id, new_goal, 1)

    assert {:ok, current} = AgentRunService.state(run_id)
    assert current.run.goal.version == 2
    refute Map.has_key?(current.run.authority_scope, :draft_chapter_ref)
    refute Map.has_key?(current.run.authority_scope, "draft_chapter_ref")
    send(worker, :release_mission)

    assert_receive {:agent_event, :evaluation_made, %{reason_codes: ["goal_version_superseded"]}},
                   5_000

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

    assert {:ok, finished} = AgentRunService.state(run_id)
    assert finished.run.status == :completed
    assert finished.run.goal.version == 2
    assert finished.run.profile_ref == "judgment_loop_v1"
    assert finished.run.pending_artifact_refs == []

    assert Map.get(finished.final_turn_result, :adoption_state, %{}) |> Map.get(:pending, []) ==
             []

    assert finished.final_turn_result.assistant_message.text == "第一章的设计材料是北岸独有的设计材料。"
    assert finished.final_turn_result.truthfulness.production_write_performed == false

    assert_receive {:steered_chapter_prompt, first_request}
    assert_receive {:steered_chapter_prompt, second_request}
    refute_received {:steered_chapter_prompt, _}

    expected_ref = "#{finished.run.parent_turn_ref}:steer:2"

    for request <- [first_request, second_request] do
      assert request.run.run_id == run_id
      assert request.run.goal["source_ref"] == expected_ref
      assert request.run.goal["version"] == 2
      assert request.run.goal["text"] == new_goal
      assert NovelTest.TestProviderPrompt.author_text(request, expected_ref) == new_goal
      refute Enum.any?(request.tools, &(&1.name == "chapter_mission"))
      scope = NovelTest.TestProviderPrompt.scope_content(request)
      refute get_in(scope, ["operation", "runtime", "authority_scope", "draft_chapter_ref"])
    end

    assert Enum.take(second_request.messages, length(first_request.messages)) ==
             first_request.messages

    assert Enum.any?(RequestIR.usable_observations(second_request), fn observation ->
             observation.content["tool"] == "chapter_read" and
               observation.coverage["chapter_ref"] != target_ref and
               observation.content["summary"] =~ "北岸独有的设计材料"
           end)

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(finished.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    refute_received {:mission_write_attempt, _}
    refute_received {:identity_writer_prompt, _}
  end

  defp assert_mission_outcome!(:commit_failed, run_id, _target_ref) do
    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
    assert_received {:mission_write_attempt, {:ok, :stored, _}}
    assert {:ok, %{run: %{status: :failed}}} = AgentRunService.state(run_id)
    refute_received {:identity_writer_prompt, _}
  end

  defp assert_mission_outcome!(:completed, run_id, target_ref) do
    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)
    assert_receive {:identity_writer_prompt, request}
    assert_receive {:mission_quality_review, quality}
    assert quality.system == request.system

    assert Enum.any?(RequestIR.usable_observations(request), fn observation ->
             observation.content["tool"] == "chapter_read" and
               observation.coverage["chapter_ref"] == target_ref and
               observation.content["summary"] =~ "南岸独有的设计材料"
           end)

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :completed
    assert [pending] = state.final_turn_result.adoption_state.pending
    assert pending.target_chapter_ref == target_ref
    assert state.final_turn_result.trace_summary.quality_review_status == "completed"
    assert [item] = pending.payload.items
    assert item.body == "她沿着南岸的石阶走下去。"
  end

  for {correction, response_sequence, expected_statuses, expected_missions, expected_degraded?} <-
        [
          {:accepted, [:rejected, :accepted], ["failed", "passed"], 1, false},
          {:exhausted, [:rejected, :rejected], ["failed", "failed"], 0, true}
        ] do
    test "R06 prose #{correction}: 拒收使命无坏写入或发布，两次封顶后仍可合法写作" do
      correction = unquote(correction)
      response_sequence = unquote(response_sequence)
      expected_missions = unquote(expected_missions)
      expected_degraded? = unquote(expected_degraded?)
      expected_statuses = unquote(expected_statuses)
      parent = self()
      {:ok, attempts} = Agent.start_link(fn -> 0 end)
      reasoning = " \n先让主角兑现选择，再保留房间来历的悬念。Ω\r\n"
      statement = "\t主角主动找到出口。\r\n"
      advance = "  让主角主动寻找出口。\n"
      avoid = "\n暂不解释房间来历。\t"

      {:ok, work} = NovelApplication.WorkService.create(%{title: "房间的来历"})
      {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

      volume =
        Repo.insert!(%NovelPersistence.Schemas.Volume{work_id: work.id, seq: 1, title: "第一卷"})

      chapter =
        Repo.insert!(%Chapter{
          work_id: work.id,
          volume_id: volume.id,
          seq: 1,
          title: "开端",
          plan_direction: %{
            "plot_progress" => "主角从房间寻找出口。",
            "information_release" => "门后的真相暂时保密。"
          }
        })

      target_ref = "chapter:#{chapter.id}"

      before_prose =
        NovelPersistence.AdoptionRepository.canon_snapshot(work.id, {:chapter_prose, target_ref})

      item = %{
        item_id: "r06-prose",
        title: "第01章：开端",
        body: TestAgenticLoopFixtures.prose_drafting_body()
      }

      writer = fn prompt ->
        if Enum.any?(RequestIR.Tools.tool_specs(prompt), &(&1.name == "chapter_mission")) do
          attempt = Agent.get_and_update(attempts, &{&1 + 1, &1 + 1})
          assert attempt <= 2
          response = Enum.fetch!(response_sequence, attempt - 1)

          result =
            TestAgenticLoopFixtures.mission_tool_call_result(
              reasoning,
              Map.fetch!(%{accepted: statement, rejected: "本章先读取 chapter:22660419。"}, response),
              must_advance: [%{"text" => advance, "basis_ref" => "plan:1:plot_progress"}],
              must_avoid: [%{"text" => avoid, "basis_ref" => "plan:1:information_release"}]
            )

          {:ok, Map.put(result, :provider_call_id, "pc-r06-prose-mission-#{attempt}")}
        else
          main_mission_boundary_prose(parent, prompt, target_ref, item)
        end
      end

      input = %{
        text: "先写第01章正文草稿，再做质量复核。",
        workspace_id: work.id,
        work_id: work.id,
        session_id: session.id,
        turn_id: "turn-r06-prose-#{correction}",
        draft_chapter_ref: target_ref,
        chapter_index_reader: NovelPersistence.WorkspaceContext.chapter_index_reader(),
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
        quality_provider_execution: quality_review(parent, "pc-r06-prose-quality"),
        chapter_mission_writer: fn work_id, chapter_id, mission ->
          send(parent, {:r06_mission_persisted, mission})
          NovelPersistence.ChapterMissionRepo.put_tentative(work_id, chapter_id, mission)
        end
      }

      assert {:ok, planned} =
               DialoguePlanningService.plan_agent_run(
                 input,
                 NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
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

      events =
        NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

      assert Agent.get(attempts, & &1) == 2
      assert_received {:identity_writer_prompt, draft_request}
      assert_received {:mission_quality_review, quality_request}
      assert draft_request.run.profile_ref == "judgment_loop_v1"
      assert quality_request.system == draft_request.system
      assert quality_request.run.run_id == run_id
      assert NovelApplication.TestAssertions.find_event!(events, :artifact_created)
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.status == :completed

      assert [%{adoption_status: "TENTATIVE", target_chapter_ref: ^target_ref} = candidate] =
               state.final_turn_result.adoption_state.pending

      assert [submitted] = candidate.payload.items
      assert Map.take(submitted, [:item_id, :title, :body]) == item
      assert state.run.consumed_budget.provider_calls == 5
      assert state.run.consumed_budget.tool_calls == 2
      assert state.final_turn_result.trace_summary.quality_review_status == "completed"
      assert [read] = RequestIR.Observation.current_turn_observations(draft_request)
      assert read.coverage["chapter_ref"] == target_ref

      assert [read.content["observation_ref"]] ==
               state.final_turn_result.trace_summary.used_context_refs

      assert state.final_turn_result.trace_summary.used_context_refs_provider_call_ref ==
               "pc-r08-target-writer"

      assert before_prose ==
               NovelPersistence.AdoptionRepository.canon_snapshot(
                 work.id,
                 {:chapter_prose, target_ref}
               )

      refute state.final_turn_result.truthfulness.production_write_performed
      assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)
      assert [pending] = restored.pending_adoptions
      assert pending.artifact_id == candidate.artifact_id

      mission_events = for {:mission_derived, event} <- events, do: event
      mission = state.stage_state.chapter_mission

      assert length(mission_events) == expected_missions

      for event <- mission_events do
        assert event.payload.author_narrative == reasoning
        assert event.payload.author_narrative_source.provider_call_ref == "pc-r06-prose-mission-2"

        assert event.payload.author_narrative_source.source_type ==
                 "provider_output_tool_narrative"

        assert event.payload.author_narrative_source.source_byte_range == %{
                 start: 0,
                 length: byte_size(reasoning)
               }

        assert_received {:r06_mission_persisted, persisted}
        assert persisted["statement"] == statement
        assert hd(persisted["must_advance"])["text"] == advance
        assert hd(persisted["must_avoid"])["text"] == avoid
        assert state.final_turn_result.trace_summary.chapter_mission["statement"] == statement
      end

      refute_received {:r06_mission_persisted, _}

      assert {:ok, %{mission: stored}} =
               NovelPersistence.ChapterMissionRepo.get(work.id, chapter.id)

      if expected_degraded? do
        assert is_nil(stored)
        assert mission["degraded"]
        assert is_nil(mission["statement"])
      else
        assert stored["statement"] == statement
        assert stored["provider_call_ref"] == "pc-r06-prose-mission-2"
        refute mission["degraded"]
        assert mission["statement"] == statement
      end

      assert Enum.any?(state.observations, fn observation ->
               observation.structured_payload[:stage] == :mission_degraded
             end) == expected_degraded?

      transcript = state.stage_state.judgment_transcript

      calls =
        for message <- transcript.messages,
            block <- message.blocks,
            block.type == "tool_call" and block.name == "chapter_mission",
            do: block.call_id

      assert length(calls) == 2

      statuses =
        for message <- transcript.messages,
            block <- message.blocks,
            block.type == "validation_result" and block.call_id in calls,
            do: block.status

      assert statuses == expected_statuses

      assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
      assert {:ok, []} = RequestIR.pending_call_ids(ir)
    end
  end

  for {correction, response_sequence, expected_statuses, expected_missions, expected_degraded?} <-
        [
          {:accepted, [:rejected, :accepted], ["failed", "passed"], 1, false},
          {:exhausted, [:rejected, :rejected], ["failed", "failed"], 0, true}
        ] do
    test "R06 planning #{correction}: 拒收使命无坏写入或发布，两次封顶后仍可合法规划" do
      correction = unquote(correction)
      response_sequence = unquote(response_sequence)
      expected_missions = unquote(expected_missions)
      expected_degraded? = unquote(expected_degraded?)
      expected_statuses = unquote(expected_statuses)
      parent = self()
      {:ok, attempts} = Agent.start_link(fn -> 0 end)
      reasoning = " \n先收束当前支线，再安排人物承担选择的代价。Ω\r\n"
      statement = "\t本轮先收束既有支线。\r\n"
      advance = "  延续矿区旧债的压力。\n"
      avoid = "\n暂不引入新的主导冲突。\t"

      {:ok, work} = NovelApplication.WorkService.create(%{title: "矿区旧债"})
      {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

      volume =
        Repo.insert!(%NovelPersistence.Schemas.Volume{work_id: work.id, seq: 1, title: "矿区"})

      chapter =
        Repo.insert!(%Chapter{
          work_id: work.id,
          volume_id: volume.id,
          seq: 1,
          title: "旧债",
          summary: "矿区欠款即将到期。"
        })

      item = %{item_id: "r06-outline", title: "第02章：代价", body: "主角为矿区旧债承担第一次选择的代价。"}

      mission_arguments = %{
        statement: statement,
        must_advance: [%{text: advance, basis_ref: "plan:1:summary"}],
        must_avoid: [%{text: avoid, basis_ref: "plan:1:summary"}],
        confidence: 0.9
      }

      provider = %Execution{
        result_fn: fn request ->
          tools = Enum.map(RequestIR.Tools.tool_specs(request), & &1.name)

          {tool, args, call_ref} =
            cond do
              "planning_mission" in tools ->
                attempt = Agent.get_and_update(attempts, &{&1 + 1, &1 + 1})
                response = Enum.fetch!(response_sequence, attempt - 1)
                narrative = if response == :accepted, do: reasoning, else: "先读取 chapter:22660419。"

                {"planning_mission", Map.put(mission_arguments, :author_reasoning, narrative),
                 "pc-r06-planning-mission-#{attempt}"}

              "plot_outline" in tools ->
                {"plot_outline", %{items: [item]}, "pc-r06-outline"}

              true ->
                {"judgment_decision",
                 %{action: "execute", capability: "plot_outline", dialogue_goal: "请继续规划后续章节。"},
                 "pc-r06-decision"}
            end

          send(parent, {:r06_planning_request, tool, request})

          {:ok,
           TestAgenticLoopFixtures.judgment_response(
             "",
             TestAgenticLoopFixtures.native_tool_calls(tool, args),
             call_ref
           )}
        end
      }

      input = %{
        text: "请继续规划后续章节。",
        workspace_id: work.id,
        work_id: work.id,
        session_id: session.id,
        turn_id: "turn-r06-planning-#{correction}",
        interaction_store: &NovelPersistence.InteractionLifecycle.call/2,
        ledger_reader: &NovelPersistence.LedgerRepository.list_all/1,
        written_progress_reader: &NovelPersistence.LedgerRepository.written_progress/1,
        character_reader: &NovelPersistence.WorkArchiveRepo.characters/1,
        planning_mission_reader: &NovelPersistence.PlanningMissionRepo.get_mission/1,
        planning_mission_writer: fn work_id, mission ->
          send(parent, {:r06_planning_persisted, mission})
          NovelPersistence.PlanningMissionRepo.put_tentative(work_id, mission)
        end
      }

      assert {:ok, planned} =
               DialoguePlanningService.plan_agent_run(
                 input,
                 NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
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

      events =
        NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

      for expected_tool <- [
            "judgment_decision",
            "planning_mission",
            "planning_mission",
            "plot_outline"
          ] do
        assert_received {:r06_planning_request, actual_tool, request}
        assert actual_tool == expected_tool
        assert request.run.run_id == run_id
        assert request.run.profile_ref == "judgment_loop_v1"
        assert expected_tool in Enum.map(request.tools, & &1.name)
      end

      refute_received {:r06_planning_request, _, _}
      assert Agent.get(attempts, & &1) == 2
      assert NovelApplication.TestAssertions.find_event!(events, :artifact_created)
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.status == :completed
      assert state.run.consumed_budget.provider_calls == 4
      assert state.run.consumed_budget.tool_calls == 1

      assert [%{artifact_type: :outline_draft, adoption_status: "TENTATIVE"} = candidate] =
               state.final_turn_result.adoption_state.pending

      assert [delivered] = candidate.payload.items
      assert Map.take(delivered, [:item_id, :title, :body]) == item
      refute state.final_turn_result.truthfulness.production_write_performed
      refute state.final_turn_result.truthfulness.artifact_adopted
      assert [^chapter] = Repo.all(from(c in Chapter, where: c.work_id == ^work.id))
      assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)
      assert [pending] = restored.pending_adoptions
      assert pending.artifact_id == candidate.artifact_id

      trace =
        NovelPersistence.TraceRepository.get_by_trace_id(
          state.final_turn_result.trace_summary.trace_ref
        )

      assert trace.turn_id == state.final_turn_result.turn_id
      assert trace.workspace_id == work.id
      assert trace.session_id == session.id
      assert trace.tool_trace_refs != []

      mission_events = for {:mission_derived, event} <- events, do: event
      mission = state.stage_state.planning_mission

      assert length(mission_events) == expected_missions

      for event <- mission_events do
        assert event.payload.author_narrative == reasoning

        assert event.payload.author_narrative_source.provider_call_ref ==
                 "pc-r06-planning-mission-2"

        assert event.payload.author_narrative_source.source_type ==
                 "provider_output_tool_narrative"

        assert event.payload.author_narrative_source.source_byte_range == %{
                 start: 0,
                 length: byte_size(reasoning)
               }

        assert_received {:r06_planning_persisted, persisted}
        assert persisted["statement"] == statement
        assert hd(persisted["must_advance"])["text"] == advance
        assert hd(persisted["must_avoid"])["text"] == avoid
        assert state.final_turn_result.trace_summary.planning_mission["statement"] == statement
      end

      refute_received {:r06_planning_persisted, _}

      stored = NovelPersistence.PlanningMissionRepo.get_mission(work.id)

      if expected_degraded? do
        assert is_nil(stored)
        assert mission["degraded"]
        assert is_nil(mission["statement"])
      else
        assert stored["statement"] == statement
        assert stored["provider_call_ref"] == "pc-r06-planning-mission-2"
        refute mission["degraded"]
        assert mission["statement"] == statement
      end

      assert Enum.any?(state.observations, fn observation ->
               observation.structured_payload[:stage] == :mission_degraded
             end) == expected_degraded?

      transcript = state.stage_state.judgment_transcript

      calls =
        for message <- transcript.messages,
            block <- message.blocks,
            block.type == "tool_call" and block.name == "planning_mission",
            do: block.call_id

      assert length(calls) == 2

      statuses =
        for message <- transcript.messages,
            block <- message.blocks,
            block.type == "validation_result" and block.call_id in calls,
            do: block.status

      assert statuses == expected_statuses

      assert {:ok, ir} = NovelApplication.AuthoringTranscript.to_request_ir(transcript)
      assert {:ok, []} = RequestIR.pending_call_ids(ir)
    end
  end
end

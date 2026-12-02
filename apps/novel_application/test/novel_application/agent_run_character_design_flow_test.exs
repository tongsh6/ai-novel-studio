defmodule NovelApplication.AgentRunCharacterDesignFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelCommon.RequestIR
  alias NovelTest.TestProviderPrompt

  test "新角色创作由同一主 Agent 直接交付，保留独立候选与原始字节" do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "统一角色创作"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    text = "为这部作品设计两个有不同作用的角色，只给待审候选。"

    items = [
      %{
        item_id: "direct-role-one",
        title: " 林舟 ",
        body: "  他欠下一笔旧债。\r\n",
        narrative_role: "PROTAGONIST"
      },
      %{item_id: "direct-role-two", title: "顾衡", body: "他掌管渡口。", narrative_role: "SUPPORTING"}
    ]

    call = %{id: "direct-characters", name: "character_design", arguments: %{items: items}}

    execution = %Execution{
      result_fn: fn prompt ->
        send(parent, {:main_character_request, prompt})
        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-main-characters")}
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-native-character",
      interaction_store: &NovelPersistence.InteractionLifecycle.call/2
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    attrs =
      spec.run_attrs
      |> put_in([:budget, :max_provider_calls], 1)
      |> NovelApplication.TestAgentEventRelay.observe(fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:main_character_request, request}, 2_000
    assert "character_design" in Enum.map(request.tools, & &1.name)
    assert request.run.run_id == run_id
    assert TestProviderPrompt.author_text(request) == text

    receive do
      {:agent_event, terminal, event}
      when terminal in [:run_completed, :run_failed, :run_cancelled, :awaiting_author] ->
        assert terminal == :run_completed, inspect(event.reason_codes)
    after
      5_000 -> flunk("character creation did not reach a terminal state")
    end

    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.status == :completed
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 1
    refute_receive {:main_character_request, _}, 20

    result = state.final_turn_result
    assert result.tool_result.tool_name == "character_design"
    assert result.truthfulness.production_write_performed == false
    assert result.truthfulness.artifact_adopted == false

    assert Enum.map(
             result.tool_result.output.items,
             &Map.take(&1, [:item_id, :title, :body, :narrative_role])
           ) == items

    assert length(result.adoption_state.pending) == 2

    assert Enum.all?(
             result.adoption_state.pending,
             &(&1.artifact_type == :character_seed and &1.adoption_status == "TENTATIVE")
           )

    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)
    assert length(restored.pending_adoptions) == 2

    assert {:ok, transcript} =
             AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

    assert transcript.system == request.system
    assert Enum.take(transcript.messages, length(request.messages)) == request.messages
    assert {:ok, []} = RequestIR.pending_call_ids(transcript)
  end

  test "主 Agent 按真实角色目录和详情创作，保留原话、来源和作品隔离" do
    parent = self()
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => "按需角色创作"})
    {:ok, other} = NovelApplication.WorkService.create(%{"title" => "另一作品"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    source = seed_roster_character(work.id, "林烬", "R05ROSTERFACT91", "ACCEPTED")
    seed_roster_character(work.id, "待采纳人物", "R05PENDINGFACT91", "TENTATIVE")
    seed_roster_character(other.id, "外作品人物", "R05FOREIGNFACT91", "ACCEPTED")
    before = NovelPersistence.Repo.all(NovelPersistence.Schemas.Character)
    text = "  先看看当前已有角色，再帮我设计一个与主角形成镜像冲突的主要反派。R05ROSTERAUTHOR91\r\n"
    item = Map.put(character_seed_item(), "narrative_role", "ANTAGONIST")

    execution = %Execution{
      result_fn: fn request ->
        send(parent, {:native_roster_ir, request})
        native_roster_response(RequestIR.visible_observations(request), item)
      end
    }

    input = %{
      text: text,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "turn-native-roster-character",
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
        send(parent, {:native_roster_event, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:native_roster_event, %{event_type: :run_completed}}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.provider_calls == 3
    assert state.run.consumed_budget.tool_calls == 3
    refute_received {:native_roster_event, %{event_type: :plan_drafted}}

    assert_receive {:native_roster_ir, first}
    assert_receive {:native_roster_ir, second}
    assert_receive {:native_roster_ir, third}
    refute_received {:native_roster_ir, _}

    ref = "character:#{source.id}"
    observation_ref = assert_native_roster_requests([first, second, third], text, ref, run_id)
    result = state.final_turn_result

    assert result.tool_result.tool_name == "character_design"
    assert result.tool_result.status == :succeeded
    assert result.trace_summary.used_context_refs == [observation_ref]
    assert result.trace_summary.used_context_refs_validation == "ok"
    assert result.trace_summary.used_context_refs_provider_call_ref == "pc-native-roster-design"
    assert_native_roster_trace(result, run_id, work.id, session.id, ref)
    assert result.truthfulness.artifact_adopted == false
    assert result.truthfulness.production_write_performed == false

    assert [actual] = result.tool_result.output.items

    assert Map.take(actual, [:item_id, :title, :body, :rationale, :narrative_role]) ==
             Map.new(item, fn {key, value} -> {String.to_existing_atom(key), value} end)

    assert [%{artifact_type: :character_seed, adoption_status: "TENTATIVE"}] =
             result.adoption_state.pending

    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)
    assert length(restored.pending_adoptions) == 1
    assert NovelPersistence.Repo.all(NovelPersistence.Schemas.Character) == before

    assert {:ok, final} =
             AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

    assert final.system == first.system
    assert {:ok, []} = RequestIR.pending_call_ids(final)
  end

  defp assert_native_roster_trace(result, run_id, work_id, session_id, ref) do
    assert result.agent_run.run_id == run_id

    assert trace =
             NovelPersistence.TraceRepository.get_by_trace_id(result.trace_summary.trace_ref)

    assert trace.workspace_id == work_id
    assert trace.session_id == session_id
    assert trace.turn_id == result.turn_id
    assert trace.tool_trace_refs != []

    events = NovelPersistence.AgentRunLog.list_events(run_id)

    assert [directory, detail] =
             Enum.filter(
               events,
               &(&1.event_type == "exploration_observed" and &1.visibility == "author")
             )

    assert directory.payload["tool"] == "archive_read"
    assert directory.payload["query"] == "characters"
    assert detail.payload["tool"] == "archive_read"
    assert detail.payload["refs"] == [ref]
    assert detail.payload["coverage"]["kind"] == "detail"
    assert directory.sequence < detail.sequence
  end

  defp seed_roster_character(work_id, name, summary, status) do
    NovelPersistence.Repo.insert!(%NovelPersistence.Schemas.Character{
      work_id: work_id,
      name: name,
      aliases: ["旧称"],
      role: "主角",
      narrative_role: "PROTAGONIST",
      summary: summary,
      status: status
    })
  end

  defp native_roster_response([], _item), do: native_roster_read("characters", "directory")

  defp native_roster_response([directory], _item) do
    assert directory.coverage["kind"] == "directory"
    assert [%{"ref" => ref, "name" => "林烬"}] = directory.content["facts"]["characters"]
    native_roster_read(Jason.encode!(%{facet: "characters", ref: ref, offset: 0}), "detail")
  end

  defp native_roster_response([_, detail], item) do
    assert detail.coverage["kind"] == "detail"
    assert detail.content["summary"] == "R05ROSTERFACT91"

    call = %{
      id: "native-roster-design",
      name: "character_design",
      arguments: %{
        items: [item],
        self_report: %{used_context_refs: [detail.content["observation_ref"]]}
      }
    }

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-native-roster-design")}
  end

  defp native_roster_read(query, suffix) do
    call = %{
      id: "native-roster-#{suffix}",
      name: "judgment_decision",
      arguments: %{action: "explore", explore_request: %{tool: "archive_read", query: query}}
    }

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-native-roster-#{suffix}")}
  end

  defp assert_native_roster_requests([first, second, third] = requests, text, ref, run_id) do
    assert RequestIR.visible_observations(first) == []
    assert [directory] = RequestIR.visible_observations(second)
    assert [^directory, detail] = RequestIR.visible_observations(third)
    assert detail.content["facts"]["character"]["character_ref"] == ref
    assert detail.coverage["ref"] == ref

    for {request, index} <- Enum.with_index(requests) do
      assert :ok = RequestIR.validate(request)
      assert request.run.run_id == run_id
      assert request.system == first.system
      assert TestProviderPrompt.author_text(request) == text
      refute "submit_tentative_artifact" in Enum.map(request.tools, & &1.name)

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = RequestIR.Projection.project(request, wire)
        encoded = Jason.encode!(body)
        assert length(String.split(encoded, "R05ROSTERAUTHOR91")) == 2
        assert String.contains?(encoded, "R05ROSTERFACT91") == (index == 2)
        refute encoded =~ "R05PENDINGFACT91"
        refute encoded =~ "R05FOREIGNFACT91"
      end
    end

    detail.content["observation_ref"]
  end

  test "角色读取后模型传输失败保留实际预算与历史，不虚构创作工具执行" do
    parent = self()

    execution = %Execution{
      result_fn: fn request ->
        case RequestIR.visible_observations(request) do
          [] ->
            native_roster_read("characters", "failure-directory")

          [_directory] ->
            send(parent, {:failed_character_attempt, request})
            {:error, %{type: :provider_error, message: "模型调用未完成"}}
        end
      end
    }

    {work, session, before} = seed_native_case("角色创作传输失败")
    run_id = start_native_case(work, session, "先查看当前角色，再设计反派。", execution)
    assert_receive {:agent_event, :run_failed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.provider_calls == 1
    # A retryable transport error without dispatch proof retains both reservations.
    assert_receive {:failed_character_attempt, first_attempt}
    assert_receive {:failed_character_attempt, retry_attempt}
    refute_received {:failed_character_attempt, _}
    assert first_attempt == retry_attempt
    assert NovelPersistence.ProviderRunLog.budget_usage(run_id) == %{consumed: 1, reserved: 2}
    assert_no_character_delivery(state, before)

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert [%{coverage: %{"kind" => "directory"}}] = RequestIR.visible_observations(ir)
  end

  test "原生候选校验最终失败后每个实际调用只保留一个拒绝结果" do
    execution = %Execution{
      result_fn: fn _request ->
        ref = TestAgenticLoopFixtures.unique_provider_call_id("invalid-character")

        call = %{
          id: ref <> "-tool",
          name: "character_design",
          arguments: %{"items" => []}
        }

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], ref)}
      end
    }

    {work, session, before} = seed_native_case("角色创作拒收")
    run_id = start_native_case(work, session, "设计一个反派。", execution)
    assert_receive {:agent_event, :run_failed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert_no_character_delivery(state, before)

    transcript = state.stage_state.judgment_transcript
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
    assert :ok = RequestIR.validate(ir)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    blocks = Enum.flat_map(transcript.messages, & &1.blocks)
    calls = Enum.filter(blocks, &(&1.type == "tool_call"))
    validations = Enum.filter(blocks, &(&1.type == "validation_result"))
    assert length(calls) == 2
    assert length(validations) == length(calls)
    assert Enum.all?(validations, &(&1.status == "failed"))

    assert Enum.sort(Enum.map(calls, & &1.call_id)) ==
             Enum.sort(Enum.map(validations, & &1.call_id))

    assert state.run.consumed_budget.tool_calls == 0
    assert state.run.consumed_budget.provider_calls == 2
  end

  test "角色创作在途换代保留作者新原话且不交付旧目标候选" do
    parent = self()
    {work, session, before} = seed_native_case("角色改向原文")
    text = "先看看当前已有角色，再帮我设计一个主要反派。"
    raw_steer = "  改成政治操盘者，不做武力型反派 Ω R05STEERGOAL91\n  "
    execution = %Execution{result_fn: &steered_character_response(parent, &1)}

    run_id = start_native_case(work, session, text, execution, "turn-agent-steer")

    assert_receive {:character_in_flight, worker, previous}, 5_000
    assert {:ok, %{goal_version: 2}} = AgentRunService.steer(run_id, raw_steer, 1)
    send(worker, :release_character_result)

    assert_receive {:agent_event, :evaluation_made, %{reason_codes: ["goal_version_superseded"]}},
                   5_000

    assert_receive {:steered_character_request, current}, 5_000
    assert current.system == previous.system
    assert current.run.run_id == run_id
    assert current.run.goal["version"] == 2
    assert current.run.goal["source_ref"] == "turn-agent-steer:steer:2"
    assert TestProviderPrompt.author_text(current) == raw_steer

    assert %{
             source_refs: [%{ref: "turn-agent-steer:steer:2"}],
             blocks: [%{type: "text", text: ^raw_steer}]
           } =
             current.messages
             |> Enum.filter(&(&1.role == "user" and &1.provenance == "author"))
             |> List.last()

    assert :ok = RequestIR.validate(current)

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = RequestIR.Projection.project(current, wire)
      assert length(String.split(Jason.encode!(body), "R05STEERGOAL91")) == 2
    end

    assert_receive {:agent_event, :run_completed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.goal.version == 2
    assert state.run.profile_ref == "judgment_loop_v1"
    assert [candidate] = state.final_turn_result.tool_result.output.items
    assert candidate.item_id == "mirror-antagonist"
    assert candidate.body == character_seed_item()["body"]
    assert [_] = state.run.pending_artifact_refs
    assert NovelPersistence.Repo.all(NovelPersistence.Schemas.Character) == before
    assert {:ok, restored} = NovelApplication.WorkSessionService.show(work.id, session.id)
    assert length(restored.pending_adoptions) == 1
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  defp steered_character_response(parent, request) do
    case {request.run.goal["version"], RequestIR.visible_observations(request)} do
      {1, []} ->
        native_roster_read("characters", "steer-directory")

      {1, [_directory]} ->
        send(parent, {:character_in_flight, self(), request})

        receive do
          :release_character_result -> :ok
        after
          5_000 -> flunk("steer test did not release old candidate")
        end

        character_response("old-character", %{
          "item_id" => "old-antagonist",
          "title" => "武力型反派",
          "body" => "以武力威胁主角。"
        })

      {2, _observations} ->
        send(parent, {:steered_character_request, request})
        character_response("new-character", character_seed_item())
    end
  end

  defp character_response(ref, item) do
    call = %{id: ref <> "-tool", name: "character_design", arguments: %{items: [item]}}
    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], ref)}
  end

  defp seed_native_case(title) do
    {:ok, work} = NovelApplication.WorkService.create(%{"title" => title})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    seed_roster_character(work.id, "林烬", "R05ROSTERFACT91", "ACCEPTED")
    {work, session, NovelPersistence.Repo.all(NovelPersistence.Schemas.Character)}
  end

  defp start_native_case(work, session, text, execution, turn_id \\ "turn-native-character-case") do
    parent = self()

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: text,
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: turn_id,
                 interaction_store: &NovelPersistence.InteractionLifecycle.call/2
               },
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
    run_id
  end

  defp assert_no_character_delivery(state, before) do
    assert state.run.pending_artifact_refs == []
    assert NovelPersistence.Repo.all(NovelPersistence.Schemas.Character) == before
    refute_received {:agent_event, :artifact_created, _}
  end

  defp character_seed_item do
    %{
      "item_id" => "mirror-antagonist",
      "title" => "谢无衡",
      "body" => "政治操盘者，和林烬形成镜像冲突。",
      "rationale" => "以制度手段压迫主角的反向理想。"
    }
  end
end

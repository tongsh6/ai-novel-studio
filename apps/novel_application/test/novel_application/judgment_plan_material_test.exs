defmodule NovelApplication.JudgmentPlanMaterialTest do
  use NovelPersistence.DataCase, async: false

  import NovelApplication.TestAgenticLoopFixtures,
    only: [
      scripted_judgment_execution: 1,
      drain_prompt_maps: 1,
      long_prose: 3,
      seed_chapter_with_prose: 1
    ]

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringCheckpoint
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.WorkService
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelDomain.AgentRun
  alias NovelFoundation.Enums.{MemorySourceType, MemoryStatus, MemoryType}
  alias NovelPersistence.AgentRunLog
  alias NovelPersistence.Schemas.MemoryItem
  alias NovelPersistence.WorkSessionRepo
  alias NovelTest.TestProviderPrompt

  @first_page_anchor "开篇锚点：陈九斤在这个雨夜第一次数错了灯。"
  @long_tail_anchor "长章末页独有锚点：第七枚手印在灯焰里落定。"
  test "D4-2 主 Agent 接收只读计划后自主选择读取，不把计划当执行命令" do
    {:ok, work} = WorkService.create(%{title: "只读计划不是授权"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)
    text = "先制定核对方案，然后只读当前作品档案并解释结果，不修改作品。"

    step = %{
      "step_id" => "read-profile",
      "kind" => "explore",
      "description" => "读取当前作品档案",
      "success_criteria" => ["真实档案已读"],
      "target_tool_ref" => "archive_read",
      "exploration_query" => "profile"
    }

    execution =
      scripted_judgment_execution(fn request ->
        send(parent, {:main_plan_request, request})

        case Agent.get_and_update(calls, &{&1, &1 + 1}) do
          0 ->
            {:plan,
             %{
               "plan" => %{"steps" => [step]},
               "author_reasoning" => "我先核对作品档案。",
               "reason_codes" => ["agent_plan_drafted"],
               "confidence" => 0.9
             }}

          1 ->
            {:decision,
             %{
               "action" => "explore",
               "explore_request" => %{"tool" => "archive_read", "query" => "profile"}
             }}

          2 ->
            {:narrative, "已核对作品档案，未修改作品。"}

          _ ->
            flunk("unexpected extra plan request")
        end
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: text,
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: "turn-native-read-plan",
                 interaction_store: &NovelPersistence.InteractionLifecycle.call/2
               },
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:main_plan_event, event.event_type, event})
               end),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:main_plan_request, first}, 5_000
    assert_receive {:main_plan_request, read}, 5_000
    assert RequestIR.visible_observations(read) == []
    plan = TestProviderPrompt.scope_content(read)["operation"]["current_plan"]
    assert is_map(plan)
    assert plan["plan_version"] == 1
    assert plan["goal_version"] == 1
    assert plan["steps"] |> Enum.map(& &1["step_id"]) == ["read-profile"]
    assert_receive {:main_plan_request, final}, 5_000
    assert [observation] = RequestIR.visible_observations(final)
    assert observation.content["tool"] == "archive_read"
    assert observation.content["query"] == "profile"

    for request <- [first, read, final] do
      assert request.system == first.system
      assert request.run.run_id == run_id
      assert request.run.profile_ref == "judgment_loop_v1"
      assert TestProviderPrompt.author_text(request) == text
    end

    assert_receive {:main_plan_event, :plan_drafted, event}, 5_000
    assert event.payload.author_narrative == "我先核对作品档案。"
    assert event.payload.plan_ref == plan["plan_ref"]
    assert event.payload.plan_steps |> Enum.map(& &1.status) == ["pending"]
    assert_receive {:main_plan_event, :run_completed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.plan.plan_id == plan["plan_ref"]
    assert state.run.plan.goal_version == state.run.goal.version
    assert state.run.consumed_budget.provider_calls == 3
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.pending_artifact_refs == []
    assert state.final_turn_result.assistant_message.text == "已核对作品档案，未修改作品。"

    assert {:ok, transcript} =
             AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

    assert {:ok, []} = RequestIR.pending_call_ids(transcript)
    refute_receive {:main_plan_request, _}, 20
  end

  test "reordered actual read groups after an accepted plan stop for no progress" do
    {:ok, work} = WorkService.create(%{title: "repeated read plan"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)
    parent = self()

    provider =
      scripted_judgment_execution(fn prompt ->
        prior = RequestIR.visible_observations(prompt)
        send(parent, {:batch_decision, length(prior)})
        queries = if prior == [], do: ["profile", "characters"], else: ["characters", "profile"]

        steps =
          Enum.map(Enum.with_index(queries, 1), fn {query, index} ->
            %{
              "step_id" => "read-#{length(prior)}-#{index}",
              "kind" => "explore",
              "description" => "核对档案",
              "success_criteria" => ["read"],
              "target_tool_ref" => "archive_read",
              "exploration_query" => query
            }
          end)

        if is_nil(TestProviderPrompt.scope_content(prompt)["operation"]["current_plan"]) do
          {:plan,
           %{
             "plan" => %{"steps" => steps},
             "author_reasoning" => "核对已有档案。",
             "reason_codes" => ["agent_plan_drafted"],
             "confidence" => 0.9
           }}
        else
          {:decisions,
           Enum.map(steps, &read_decision(&1["target_tool_ref"], &1["exploration_query"]))}
        end
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核对已有档案，不写入",
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: "repeat-read-plan"
               },
               nil,
               provider
             )

    attrs =
      NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
        send(parent, {:batch_event, event.event_type, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:batch_event, :awaiting_author, event}, 4_000
    assert "no_progress" in event.reason_codes
    assert {:ok, state} = AgentRunService.state(run_id)

    assert Enum.map(state.stage_state.judgment_explorations, & &1.query) == [
             "profile",
             "characters",
             "characters",
             "profile"
           ]

    assert state.run.consumed_budget.tool_calls == 4
    assert state.run.pending_artifact_refs == []
    assert_receive {:batch_decision, 0}
    assert_receive {:batch_decision, 0}
    assert_receive {:batch_decision, 2}
    refute_receive {:batch_decision, _}, 30
  end

  # M17：真实读取与续页来自主 Agent 独立调用，不能由计划自动执行。

  test "M17 只读计划后自主读取并续页，产生最终作者可见结论" do
    {work_id, chapter_ref} =
      seed_chapter_with_prose(long_prose(7000, @first_page_anchor, @long_tail_anchor))

    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work_id)
    provider = planned_reads_then_reply_execution(self(), chapter_ref)

    fetch =
      context_with_pending_candidates(work_id, [
        %{
          artifact_id: "as_m17_a",
          artifact_type: "prose_fragment",
          adoption_status: "TENTATIVE",
          source_turn_ref: "turn-prev-a",
          payload: %{items: [%{item_id: "a1", title: "候选A", body: "冷峻克制的开头。"}]}
        },
        %{
          artifact_id: "as_m17_b",
          artifact_type: "prose_fragment",
          adoption_status: "TENTATIVE",
          source_turn_ref: "turn-prev-b",
          payload: %{items: [%{item_id: "b1", title: "候选B", body: "热闹外放的开头。"}]}
        }
      ])

    {:ok, spec} =
      DialoguePlanningService.plan_agent_run(
        %{
          text: "比较一下两个候选再给我建议。",
          workspace_id: work_id,
          work_id: work_id,
          session_id: session.id,
          turn_id: "turn-m17"
        },
        fetch,
        provider
      )

    parent = self()

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:m17_event, event.event_type, event})
               end),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:m17_event, :run_completed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.final_turn_result.assistant_message.text =~ "两份候选的真实差异"
    assert state.final_turn_result.assistant_message.text =~ @long_tail_anchor

    assert Enum.map(state.run.plan.steps, &{&1.step_id, &1.status}) == [
             {"s1", :done},
             {"s2", :done}
           ]

    assert [initial_prompt, plan_prompt, continuation_prompt, final_prompt] =
             drain_prompt_maps([])

    # 首页返还后便兑现指定的页查询；后继请求仍须依真实 next_offset 取尾页。
    current_plan =
      TestProviderPrompt.scope_content(continuation_prompt)["operation"]["current_plan"]

    assert Enum.find(current_plan["steps"], &(&1["step_id"] == "s2"))["status"] == "done"

    [receipt] =
      Enum.filter(
        state.observations,
        &(get_in(&1.structured_payload, [:plan_read, :plan_step_ref]) == "s2")
      )

    payload = receipt.structured_payload

    for invalid <- [
          Map.put(payload, :outcome, "failed"),
          Map.merge(payload, %{outcome: "partial", prose_range: %{start: 1, end: 0}}),
          Map.merge(payload, %{outcome: "partial", source_refs: []}),
          Map.merge(payload, %{outcome: "partial", prose_range: nil, coverage: %{}})
        ] do
      checked =
        NovelApplication.AgentObservationAssembler.refresh_main_plan(state.run, [
          %{receipt | structured_payload: invalid}
        ])

      assert Enum.find(checked.plan.steps, &(&1.step_id == "s2")).status == :pending
    end

    assert RequestIR.visible_observations(initial_prompt) == []
    assert RequestIR.visible_observations(plan_prompt) == []

    for prompt <- [plan_prompt, continuation_prompt, final_prompt] do
      assert prompt.system == initial_prompt.system
      assert prompt.run.run_id == run_id
      assert prompt.run.profile_ref == "judgment_loop_v1"

      assert TestProviderPrompt.author_text(prompt) ==
               TestProviderPrompt.author_text(initial_prompt)
    end

    assert state.run.consumed_budget.tool_calls == 3
    assert state.run.consumed_budget.provider_calls == 4
    first_leaves = RequestIR.visible_observations(continuation_prompt)
    assert Enum.map(first_leaves, & &1.content["tool"]) == ["archive_read", "chapter_read"]
    assert Enum.all?(first_leaves, &(&1.type == "observation" and &1.status == "ok"))
    first_page = List.last(first_leaves)

    continuation_budget =
      get_in(TestProviderPrompt.scope_content(continuation_prompt), [
        "operation",
        "exploration",
        "budget"
      ])

    assert continuation_budget["remaining_tool_calls"] == 4
    assert continuation_budget["continuation_open?"] == true

    assert continuation_budget["continuation"] == %{
             "tool" => "chapter_read",
             "chapter_ref" => chapter_ref,
             "next_offset" => 6000,
             "read_end" => 6000,
             "total" => 7000
           }

    blocks = Enum.flat_map(final_prompt.messages, & &1.blocks)

    assert [plan_call, archive_call, first_read_call, next_read_call] =
             Enum.filter(blocks, &(&1.type == "tool_call"))

    assert plan_call.name == "agent_plan_draft"
    plan_call_id = plan_call.call_id

    assert [%{call_id: ^plan_call_id, status: "passed", reason_code: "agent_plan_validated"}] =
             Enum.filter(blocks, &(&1.type == "validation_result"))

    assert Enum.map([archive_call, first_read_call, next_read_call], & &1.name) ==
             List.duplicate("judgment_decision", 3)

    assert Enum.map([archive_call, first_read_call, next_read_call], & &1.arguments["action"]) ==
             List.duplicate("explore", 3)

    assert archive_call.arguments["explore_request"] == %{
             "tool" => "archive_read",
             "query" => "profile"
           }

    assert first_read_call.arguments["explore_request"]["tool"] == "chapter_read"

    assert Jason.decode!(first_read_call.arguments["explore_request"]["query"]) == %{
             "chapter_ref" => chapter_ref,
             "offset" => 0
           }

    assert next_read_call.arguments["explore_request"]["tool"] == "chapter_read"

    assert Jason.decode!(next_read_call.arguments["explore_request"]["query"]) == %{
             "chapter_ref" => first_page.coverage["chapter_ref"],
             "offset" => first_page.next_offset
           }

    leaves = RequestIR.visible_observations(final_prompt)
    assert length(leaves) == 3
    assert Enum.take(leaves, 2) == first_leaves
    assert Enum.all?(leaves, &(&1.type == "observation" and &1.status == "ok"))

    tool_observations =
      for %{role: "tool", provenance: "tool_result", blocks: tool_blocks} <- final_prompt.messages,
          %{type: "observation"} = block <- tool_blocks,
          do: block

    assert tool_observations == leaves

    assert Enum.map(leaves, & &1.call_id) ==
             Enum.map([archive_call, first_read_call, next_read_call], & &1.call_id)

    assert {:ok, []} = RequestIR.pending_call_ids(final_prompt)

    actors = Enum.filter(state.observations, &String.starts_with?(&1.source_ref, "explore:"))
    assert length(actors) == length(leaves)

    assert Enum.map(leaves, & &1.content["observation_ref"]) ==
             Enum.map(actors, &"observation:#{&1.observation_id}")

    assert Enum.map(actors, & &1.source_ref) ==
             Enum.map(leaves, &"explore:#{&1.call_id}")

    [archive_actor, first_page_actor, last_page_actor] = actors
    assert archive_actor.step_ref == first_page_actor.step_ref
    refute last_page_actor.step_ref == first_page_actor.step_ref
    leaf_refs = Enum.map(leaves, & &1.content["observation_ref"])
    assert length(Enum.uniq(leaf_refs)) == length(leaf_refs)

    # 两页的真实范围、原文与版本不能在主循环切换中丢失。
    raw_chapters =
      Enum.filter(state.stage_state.judgment_explorations, &(&1.tool == "chapter_read"))

    chapter_leaves = Enum.filter(leaves, &(&1.content["tool"] == "chapter_read"))
    assert length(chapter_leaves) == 2

    raw_ranges =
      Enum.map(raw_chapters, fn observation ->
        Map.new(observation.prose_range, fn {key, value} -> {to_string(key), value} end)
      end)

    assert Enum.map(chapter_leaves, & &1.coverage["prose_range"]) == raw_ranges
    assert Enum.map(chapter_leaves, & &1.versions) == Enum.map(raw_chapters, & &1.versions)
    assert Enum.all?(chapter_leaves, &(map_size(&1.versions) > 0))

    [page1_leaf, page2_leaf] = chapter_leaves
    assert page1_leaf.coverage["prose_range"] == %{"start" => 1, "end" => 6000}
    assert page2_leaf.coverage["prose_range"] == %{"start" => 6001, "end" => 7000}
    assert page1_leaf.next_offset == 6000
    assert page2_leaf.next_offset == nil
    assert page1_leaf.content["summary"] =~ @first_page_anchor
    assert page2_leaf.content["summary"] =~ @long_tail_anchor

    assert Enum.all?(chapter_leaves, &(chapter_ref in &1.source_refs))

    assert {:ok, transcript} =
             AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

    assert {:ok, []} = RequestIR.pending_call_ids(transcript)
  end

  defp read_decision(tool, query),
    do: %{"action" => "explore", "explore_request" => %{"tool" => tool, "query" => query}}

  # M17：先接受计划，随后模型选择两项实际读取，再根据真实下一页位置续读。
  defp planned_reads_then_reply_execution(test_pid, chapter_ref) do
    scripted_judgment_execution(fn prompt ->
      send(test_pid, {:prompt_map, prompt})

      case {RequestIR.visible_observations(prompt),
            TestProviderPrompt.scope_content(prompt)["operation"]["current_plan"]} do
        {[], nil} ->
          {:plan,
           %{
             "plan" => %{
               "steps" => [
                 %{
                   "step_id" => "s1",
                   "kind" => "explore",
                   "description" => "读取两个候选与作品档案。",
                   "success_criteria" => ["candidates_read"],
                   "target_tool_ref" => "archive_read",
                   "exploration_query" => "profile"
                 },
                 %{
                   "step_id" => "s2",
                   "kind" => "explore",
                   "description" => "读取第01章当前正文首页。",
                   "success_criteria" => ["chapter_read"],
                   "target_tool_ref" => "chapter_read",
                   "exploration_query" => Jason.encode!(%{chapter_ref: chapter_ref, offset: 0})
                 }
               ]
             },
             "author_reasoning" => "先读候选与正文首页，再核对是否需要续读。",
             "reason_codes" => ["agent_plan_drafted"],
             "confidence" => 0.9
           }}

        {[], %{"steps" => steps}} ->
          {:decisions,
           Enum.map(steps, &read_decision(&1["target_tool_ref"], &1["exploration_query"]))}

        {[
           %{content: %{"tool" => "archive_read"}},
           %{content: %{"tool" => "chapter_read"}, next_offset: offset, coverage: coverage}
         ], _}
        when is_integer(offset) and offset > 0 ->
          {:decision,
           read_decision(
             "chapter_read",
             Jason.encode!(%{chapter_ref: Map.fetch!(coverage, "chapter_ref"), offset: offset})
           )}

        {[
           %{content: %{"tool" => "archive_read"}},
           %{content: %{"tool" => "chapter_read"}},
           %{content: %{"tool" => "chapter_read"} = content, next_offset: nil}
         ], _} ->
          assert content["summary"] =~ @long_tail_anchor

          {:narrative,
           "两份候选的真实差异：A 更冷峻克制，B 更热闹外放；建议先说明取舍再修订。\n\n" <>
             @long_tail_anchor}

        observations ->
          flunk("unexpected M17 planned observations: #{inspect(observations)}")
      end
    end)
  end

  defp context_with_pending_candidates(work_id, pending) do
    fetcher = NovelPersistence.WorkspaceContext.context_fetcher_with_query()

    fn ^work_id, author_text, session_id ->
      {:ok, context} = fetcher.(work_id, author_text, session_id)

      {:ok,
       %{
         context
         | interaction_state: %{pending_adoptions: pending, resolved_adoptions: []},
           source_status: Map.put(context.source_status, :interaction, :ok)
       }}
    end
  end

  @tag :r05_mixed_plan_material
  test "同一主 Agent 的混合计划实读后生成原生世界设定，绑定计划调用与持久记录" do
    parent = self()
    {:ok, work} = WorkService.create(%{title: "混合计划材料"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)
    body = "R05MIXEDREAD73" <> String.duplicate("雨", 6_980) <> "尾页未读证据"
    assert String.length(body) == 7_000

    memory =
      %MemoryItem{}
      |> MemoryItem.changeset(%{
        id: Ecto.UUID.generate(),
        work_id: work.id,
        content: body,
        summary: "待核对的设定规则摘要",
        type: MemoryType.style_rule(),
        scope: "WORK",
        status: MemoryStatus.confirmed(),
        source_type: MemorySourceType.author_confirmed(),
        recallable: true,
        version: 7,
        tags: []
      })
      |> Repo.insert!()

    memory_ref = "memory:#{memory.id}"
    execution = mixed_plan_execution(parent, memory_ref)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "先核对指定资料，再给出一个待采纳世界设定。",
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: "mixed-plan-author",
                 chapter_prose_reader:
                   NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _, _ -> "" end),
                 chapter_summary_reader: %{},
                 character_reader: fn _ -> [] end
               },
               nil,
               execution
             )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:mixed_plan_event, event.event_type, event})
               end),
               interaction_input: spec.interaction_input,
               next_step_planner: spec.next_step_planner
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:mixed_plan_request, :writer, writer_request}, 8_000
    assert_receive {:mixed_plan_event, :run_completed, _}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.consumed_budget.provider_calls == 4
    assert state.run.consumed_budget.tool_calls == 2

    assert ["memory_recall", "world_building"] ==
             for(
               event <- AgentRunLog.list_events(run_id),
               event.event_type == "tool_admitted",
               action <- event.payload["actions"],
               do: action["tool_name"]
             )

    assert length(state.run.pending_artifact_refs) == 1
    assert :ok = RequestIR.validate(writer_request)

    # 以真实Writer收到的请求为断言边界，不手工调用材料桥或Operation.prepare。
    assert [read] = RequestIR.visible_observations(writer_request)
    assert read.call_id == "read-memory-call"
    assert read.status == "partial"
    assert read.source_refs == [memory_ref]
    assert read.versions == %{memory_ref => 7}
    assert read.next_offset == 6_000
    assert read.coverage["memory_ref"] == memory_ref
    assert read.coverage["summary"]["offset"] == 0
    assert read.coverage["summary"]["returned_graphemes"] == 6_000
    assert read.coverage["summary"]["total_graphemes"] == 7_000
    assert read.omissions != []
    assert read.content["summary"] == String.slice(body, 0, 6_000)
    refute read.content["summary"] =~ "尾页未读证据"

    operation = TestProviderPrompt.scope_content(writer_request)["operation"]["current_plan"]
    assert operation["plan_ref"] == state.run.plan_ref
    assert operation["plan_version"] == state.run.plan_version

    [executed_read] =
      Enum.filter(state.observations, fn observation ->
        observation.structured_payload[:tool] == "memory_recall"
      end)

    assert executed_read.source_ref == "explore:read-memory-call"
    assert read.content["observation_ref"] == "observation:#{executed_read.observation_id}"

    validations =
      for message <- writer_request.messages,
          %{type: "validation_result"} = block <- message.blocks,
          do: block

    assert Enum.count(validations, &(&1.call_id == "inline-plan-call")) == 1
    assert length(validations) == 1
    plan_validation = Enum.find(validations, &(&1.call_id == "inline-plan-call"))
    assert plan_validation.status == "passed"
    assert plan_validation.reason_code == "agent_plan_validated"
    assert plan_validation.detail["plan_ref"] == state.run.plan_ref
    assert plan_validation.detail["plan_version"] == state.run.plan_version

    assert RequestIR.call_ids(writer_request.messages) == ["inline-plan-call", "read-memory-call"]

    for target <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, wire} = Projection.project(writer_request, target)
      bytes = Jason.encode!(wire)
      assert length(String.split(bytes, "R05MIXEDREAD73")) == 2
      refute bytes =~ "尾页未读证据"
    end

    # 真实读取以 native result 入 canonical；恢复不能丢失 call_id 或版本。
    record = AgentRunLog.get_run(run_id)
    assert {:ok, restored, :session_segment} = AuthoringCheckpoint.restore(record, nil)
    assert {:ok, restored_request} = AuthoringTranscript.to_request_ir(restored)
    assert [restored_read] = RequestIR.visible_observations(restored_request)
    assert restored_read == read
    assert Repo.get!(MemoryItem, memory.id).version == 7

    assert_receive {:mixed_plan_request, :judgment, _}, 100
    assert_receive {:mixed_plan_request, :read, _}, 100
    assert_receive {:mixed_plan_request, :final, _}, 100
    refute_receive {:mixed_plan_request, _, _}, 100
  end

  test "计划实读后记忆更新，主 Agent 撤销旧观察资格，未重读的新字节不能进入创作请求" do
    parent = self()
    {:ok, work} = WorkService.create(%{title: "计划材料版本变更"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)

    memory =
      %MemoryItem{}
      |> MemoryItem.changeset(%{
        id: Ecto.UUID.generate(),
        work_id: work.id,
        content: "旧规则独有内容",
        summary: "规则",
        type: MemoryType.style_rule(),
        scope: "WORK",
        status: MemoryStatus.confirmed(),
        source_type: MemorySourceType.author_confirmed(),
        recallable: true,
        version: 7,
        tags: []
      })
      |> Repo.insert!()

    ref = "memory:#{memory.id}"
    execution = mixed_plan_execution(parent, ref, [])

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "先核对指定资料，再给出一个待采纳世界设定。",
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: "stale-plan-author",
                 chapter_prose_reader:
                   NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _, _ -> "" end),
                 chapter_summary_reader: %{},
                 character_reader: fn _ -> [] end
               },
               nil,
               execution
             )

    assert {:ok, run} = AgentRun.new(spec.run_attrs)

    initial = %{stage_state: %{}, observations: [], events: [], stage_sink: fn _ -> :ok end}
    # Execute the real planned steps individually so the author update is
    # deterministically between the completed read and the next writer.
    {run, snapshot, sequence} =
      Enum.reduce_while(1..6, {run, initial, 1}, fn sequence, {run, snapshot, _} ->
        assert {:execute, step, _, _} = spec.next_step_planner.(run, sequence, snapshot)
        assert {:ok, result} = step.(run, sequence, snapshot)

        snapshot = %{
          snapshot
          | stage_state: Map.merge(snapshot.stage_state, Map.get(result, :stage_state, %{})),
            observations: snapshot.observations ++ Map.get(result, :observations, [])
        }

        run = AgentRun.apply_step_patch(run, result[:run_patch])

        reads =
          Enum.filter(
            Map.get(result, :observations, []),
            &(&1.structured_payload[:tool] == "memory_recall")
          )

        if reads == [],
          do: {:cont, {run, snapshot, sequence + 1}},
          else: {:halt, {run, snapshot, sequence + 1}}
      end)

    assert {:ok, before} =
             AuthoringTranscript.to_request_ir(snapshot.stage_state.judgment_transcript)

    assert [old] = RequestIR.visible_observations(before)
    assert old.content["summary"] == "旧规则独有内容"
    assert old.versions == %{ref => 7}
    assert :ok = RequestIR.validate_used_refs(before, [old.content["observation_ref"]])

    memory |> Ecto.Changeset.change(content: "新规则独有内容", version: 8) |> Repo.update!()
    assert {:execute, step, _, _} = spec.next_step_planner.(run, sequence, snapshot)
    assert {:ok, _result} = step.(run, sequence, snapshot)
    assert_receive {:mixed_plan_request, :writer, request}, 1_000
    assert [effective] = RequestIR.visible_observations(request)
    assert effective == %{old | status: "stale"}
    refute ref in RequestIR.usable_base_refs(request)
    assert RequestIR.usable_observations(request) == []
    assert {:error, _} = RequestIR.validate_used_refs(request, [ref])
    assert {:error, _} = RequestIR.validate_used_refs(request, [old.content["observation_ref"]])
    assert Enum.any?(request.messages, &(&1 in before.messages and &1.role == "scope_update"))

    for target <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, wire} = Projection.project(request, target)
      encoded = Jason.encode!(wire)
      assert encoded =~ "stale"
      assert encoded =~ "旧规则独有内容"
      refute encoded =~ "新规则独有内容"
    end

    assert Repo.get!(MemoryItem, memory.id).version == 8
  end

  defp mixed_plan_execution(parent, memory_ref, used_refs \\ nil) do
    %Execution{
      result_fn: fn request ->
        operation = TestProviderPrompt.scope_content(request)["operation"]
        observations = RequestIR.visible_observations(request)

        cond do
          is_nil(operation["current_plan"]) ->
            send(parent, {:mixed_plan_request, :judgment, request})

            response(
              "",
              [
                %{
                  id: "inline-plan-call",
                  name: "agent_plan_draft",
                  arguments: %{
                    author_reasoning: "先核对已确认规则，创作产出保持待采纳。",
                    plan: %{
                      steps: [
                        plan_step("read", "memory_recall", "explore", "读取指定规则。")
                        |> Map.put(
                          :exploration_query,
                          Jason.encode!(%{memory_ref: memory_ref, offset: 0})
                        ),
                        plan_step("write", "world_building", "act", "生成一个世界设定候选。")
                        |> Map.put(:artifact_type, "world_setting")
                      ]
                    },
                    reason_codes: ["agent_plan_drafted"],
                    confidence: 1.0
                  }
                }
              ],
              "mixed-plan-provider"
            )

          observations == [] ->
            send(parent, {:mixed_plan_request, :read, request})

            response(
              "",
              [
                %{
                  id: "read-memory-call",
                  name: "judgment_decision",
                  arguments: %{
                    action: "explore",
                    explore_request: %{
                      tool: "memory_recall",
                      query: Jason.encode!(%{memory_ref: memory_ref, offset: 0})
                    }
                  }
                }
              ],
              "mixed-read-provider"
            )

          operation["delivered_candidates"] in [nil, []] ->
            send(parent, {:mixed_plan_request, :writer, request})

            response(
              "",
              [
                %{
                  id: "mixed-writer-call",
                  name: "world_building",
                  arguments: %{
                    artifact_type: "world_setting",
                    plan_step_ref: "write",
                    items: [
                      %{
                        item_id: "mixed-world-candidate",
                        title: "候选世界规则",
                        body: "雨季里的钟楼只在涨潮时开放，所有改变都等作者采纳。",
                        rationale: "据实际读取规则拟定，未读取部分不作推断。"
                      }
                    ],
                    self_report: %{
                      assumptions: [],
                      intended_reader_effect: "规则清晰",
                      used_context_refs:
                        used_refs || [hd(observations).content["observation_ref"]],
                      risk_flags: []
                    }
                  }
                }
              ],
              "mixed-writer-provider"
            )

          true ->
            send(parent, {:mixed_plan_request, :final, request})
            response("已交付世界设定候选，等待作者审阅。", [], "mixed-final-provider")
        end
      end
    }
  end

  defp response(text, calls, ref) do
    {:ok, output} =
      ProviderOutput.new(%{
        provider_run_ref: "run-#{ref}",
        provider_call_ref: ref,
        status: :ok,
        output_type: :text,
        content: %{text: text, tool_calls: calls},
        refs: [ref]
      })

    {:ok, %{content: text, tool_calls: calls, provider_output: output}}
  end

  defp plan_step(id, target, kind, description) do
    %{
      step_id: id,
      kind: kind,
      description: description,
      success_criteria: ["step_completed"],
      depends_on: [],
      target_tool_ref: target,
      write_intent: if(kind == "act", do: "tentative", else: "none"),
      risk_hint: "low"
    }
  end
end

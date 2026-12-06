defmodule NovelApplication.JudgmentExplorationLoopTest do
  use ExUnit.Case, async: false

  import Ecto.Query, only: [from: 2]

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunService
  alias NovelApplication.{DialoguePlanningService, WorkService}
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.RequestIR
  alias NovelDomain.AgentRun
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Chapter, Draft, Scene, Volume}
  alias NovelTest.TestProviderPrompt

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  @full_read_title "灰烬中的手印"
  @first_page_anchor "开篇锚点：灰烬里按出一枚手印"
  @last_page_anchor "末页独有锚点：井底浮现第七枚手印"

  @prose "陈九斤蹲在矿区的出气口边上，把今天的灵气账单摊开在膝盖上。宗门的抽成又涨到了七成。"

  @tag :r05_explore_contract
  test "explore 越界正文先纠错闭合原调用，内部读取后由真实 reply 收束" do
    work_id = seed_work_with_prose()
    test_pid = self()

    narrative = "  先读账单段落，再判断代价是否充分。\n"
    provider_execution = explore_then_reply_execution(test_pid, narrative)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "查一下正文里「灵气账单」是怎么写的",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-explore",
                 turn_id: "turn-explore"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn event -> send(test_pid, {:stage_event, event}) end
    empty = %{stage_state: %{}, observations: [], events: [], stage_sink: sink}

    # 机械准备
    assert {:execute, context_step, _decision, _meta} = spec.next_step_planner.(run, 1, empty)
    assert {:ok, context_result} = context_step.(run, 1, empty)

    snapshot1 = %{empty | stage_state: context_result.stage_state}

    # 判断①：作者正文字段先失败并闭合调用，裸结构纠正后读取（2 次判断；检索本身 0 调用）。
    assert {:execute, judgment_step1, _d1, _m1} = spec.next_step_planner.(run, 2, snapshot1)
    assert {:ok, explore_result} = judgment_step1.(run, 2, snapshot1)

    assert explore_result.provider_call_count == 2
    refute Map.has_key?(explore_result, :turn_result)
    assert [observation] = explore_result.stage_state.judgment_explorations
    assert observation.tool == "prose_search"
    assert observation.query == "灵气账单"
    # 真实检索命中：观察携带章出处与原文片段
    assert observation.summary =~ "第01章"
    assert observation.summary =~ "灵气账单"
    assert [ref | _] = observation.refs
    assert ref =~ "chapter:"

    # 当前 Scope 只给允许名称；固定定义只属于当前判断角色的 system。
    [first_prompt_map, corrected_prompt] = drain_prompt_maps([])
    corrected_blocks = Enum.flat_map(corrected_prompt.messages, & &1.blocks)
    assert [failed] = Enum.filter(corrected_blocks, &(&1.type == "validation_result"))
    assert failed.status == "failed"
    assert failed.reason_code == "invalid_tool_arguments"
    assert [rejected] = Enum.filter(corrected_blocks, &(&1.type == "tool_call"))
    assert failed.call_id == rejected.call_id
    refute Map.has_key?(rejected.arguments, "dialogue_goal")
    assert rejected.arguments["author_reasoning"] == narrative
    assert {:ok, []} = RequestIR.pending_call_ids(corrected_prompt)

    first_exploration =
      TestProviderPrompt.scope_content(first_prompt_map)["operation"]["exploration"]

    assert first_exploration["allowed"] == true
    assert "prose_search" in first_exploration["tools"]
    refute Map.has_key?(first_exploration, "catalog")
    base = Enum.find(first_prompt_map.messages, &(&1.role == "application_base"))
    base_text = NovelApplication.TestAgenticLoopFixtures.message_text(base)
    assert base_text == RequestIR.application_base_text()
    assert first_prompt_map.system.instructions =~ ~s("tool":"prose_search")
    assert first_prompt_map.system.instructions =~ "全文检索已采纳正文"

    # exploration_observed 阶段事件已发
    assert_received {:stage_event, %{event_type: :exploration_observed} = stage_event}
    assert stage_event.payload.tool == "prose_search"
    assert stage_event.payload.summary =~ "第01章"
    refute_received {:stage_event, %{event_type: :judgment_decided}}

    # 回环：planner 未见 settle → 再入判断步
    snapshot2 = %{
      empty
      | stage_state: Map.merge(context_result.stage_state, explore_result.stage_state)
    }

    assert {:execute, judgment_step2, _d2, _m2} = spec.next_step_planner.(run, 3, snapshot2)
    assert {:ok, reply_result} = judgment_step2.(run, 3, snapshot2)

    # 第二轮请求以原生 tool observation 回流，call_id 与首轮判断工具调用一致。
    prompt_maps = drain_prompt_maps([])

    observed_prompt =
      Enum.find(prompt_maps, fn prompt ->
        Enum.any?(prompt.messages, &(&1.role == "tool"))
      end)

    assert observed_prompt

    first_evidence = Enum.reject(first_prompt_map.messages, &(&1.role == "scope_update"))
    observed_evidence = Enum.reject(observed_prompt.messages, &(&1.role == "scope_update"))
    assert Enum.take(observed_evidence, length(first_evidence)) == first_evidence
    assert observed_prompt.system == first_prompt_map.system

    assert RequestIR.Scope.active_supply(observed_prompt).versions["scope_revision"] >
             RequestIR.Scope.active_supply(first_prompt_map).versions["scope_revision"]

    [observation_block] = observation_blocks(observed_prompt)

    accepted = observed_prompt.messages |> Enum.filter(&(&1.role == "assistant")) |> List.last()

    assert is_binary(accepted.provider_call_ref)
    assert is_binary(accepted.provider_run_ref)
    assert [accepted_call] = accepted.blocks
    assert Map.take(accepted_call.arguments, ["author_reasoning", "dialogue_goal"]) == %{}
    assert observation_block.call_id == accepted_call.call_id
    assert Jason.encode!(observation_block.content) =~ "灵气账单"

    application_base = Enum.find(observed_prompt.messages, &(&1.role == "application_base"))
    assert application_base

    refute NovelApplication.TestAgenticLoopFixtures.message_text(application_base) =~ "### 观察 "
    refute NovelApplication.TestAgenticLoopFixtures.message_text(application_base) =~ "陈九斤蹲在矿区"

    # reply 收束：回复引用检索事实
    assert reply_result.provider_call_count == 1
    turn_result = reply_result.turn_result
    assert turn_result.assistant_message.text =~ "灵气账单"
    assert reply_result.stage_state.judgment_settled == "completed"

    # 终结：下一迭代 complete
    snapshot3 = %{
      empty
      | stage_state: Map.merge(snapshot2.stage_state, reply_result.stage_state)
    }

    assert {:complete, _decision, meta} = spec.next_step_planner.(run, 4, snapshot3)
    assert meta.provider_call_count == 0
  end

  test "three distinct actual reads share the run tool grant and permit a zero-tool final reply" do
    :ok = Sandbox.mode(Repo, {:shared, self()})
    work_id = seed_work_with_prose()
    parent = self()
    queries = ["灵气账单", "宗门", "矿区"]

    execution =
      scripted_judgment_execution(fn prompt, _text ->
        observations = observation_blocks(prompt)
        exploration = TestProviderPrompt.scope_content(prompt)["operation"]["exploration"]
        send(parent, {:exploration_projection, length(observations), exploration})

        if exploration["allowed"] and length(observations) < length(queries) do
          {:decision,
           %{
             "action" => "explore",
             "explore_request" => %{
               "tool" => "prose_search",
               "query" => Enum.at(queries, length(observations))
             }
           }}
        else
          {:narrative, "本次材料核对完成，暂不修改作品。"}
        end
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核对账单、宗门和矿区三项材料，不修改作品。",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-three-reads",
                 turn_id: "turn-three-reads"
               },
               nil,
               execution
             )

    attrs = put_in(spec.run_attrs, [:budget, :max_tool_calls], 3)

    attrs =
      NovelApplication.TestAgentEventRelay.observe(attrs, fn event ->
        send(parent, {:three_reads_event, event.event_type})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:three_reads_event, :run_completed}, 4_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert Enum.map(state.stage_state.judgment_explorations, & &1.query) == queries
    assert state.run.consumed_budget.tool_calls == 3
    assert state.run.pending_artifact_refs == []

    actual = NovelPersistence.AgentRunLog.list_events(run_id)
    admissions = Enum.filter(actual, &(&1.event_type == "tool_admitted"))
    assert length(admissions) == 3

    for count <- 0..2 do
      assert_receive {:exploration_projection, ^count, %{"allowed" => true}}
    end

    assert_receive {:exploration_projection, 3, %{"allowed" => false}}
  end

  test "普通档案查询在同一主循环按需读取真实材料，不切换固定只读 profile" do
    :ok = Sandbox.mode(Repo, {:shared, self()})
    work_id = seed_work_with_prose()
    parent = self()
    facets = ["profile", "characters", "rules", "stats"]

    execution =
      scripted_judgment_execution(fn prompt, _text ->
        send(parent, {:prompt_map, prompt})
        observations = observation_blocks(prompt)

        case Enum.at(facets, length(observations)) do
          nil ->
            {:narrative, Enum.map_join(observations, "\n", & &1.content["summary"])}

          facet ->
            {:decision,
             %{
               "action" => "explore",
               "explore_request" => %{"tool" => "archive_read", "query" => facet}
             }}
        end
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核对作品简介、角色档案、规则与统计，只读，不修改作品。",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-archive-main-loop",
                 turn_id: "turn-archive-main-loop"
               },
               nil,
               execution
             )

    attrs =
      spec.run_attrs
      |> put_in([:budget, :max_tool_calls], length(facets))
      |> NovelApplication.TestAgentEventRelay.observe(fn event ->
        send(parent, {:archive_main_event, event.event_type})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:archive_main_event, :run_completed}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == spec.run_attrs.profile_ref
    assert state.run.goal.version == spec.run_attrs.goal.version
    assert state.run.authority_scope.production_write == false
    assert state.run.pending_artifact_refs == []
    assert get_in(state.final_turn_result, [:adoption_state, :pending]) in [nil, []]
    assert state.run.consumed_budget.tool_calls == 4
    assert Enum.map(state.stage_state.judgment_explorations, & &1.query) == facets

    prompts = drain_prompt_maps([])
    assert length(prompts) == 5
    assert Enum.uniq(Enum.map(prompts, & &1.system)) == [hd(prompts).system]
    assert Enum.uniq(Enum.map(prompts, & &1.run.run_id)) == [run_id]
    assert Enum.map(prompts, &length(observation_blocks(&1))) == [0, 1, 2, 3, 4]

    final = List.last(prompts)
    summaries = Enum.map(observation_blocks(final), & &1.content["summary"])
    assert hd(summaries) =~ "灵气矿工"
    assert List.last(summaries) =~ "章节数 1"
    [_profile, characters, rules, _stats] = observation_blocks(final)
    assert characters.status == "ok"
    assert characters.coverage["total_items"] == 0
    assert rules.status == "ok"
    assert rules.source_refs == []
    assert state.final_turn_result.assistant_message.text == Enum.join(summaries, "\n")
    assert TestProviderPrompt.scope_content(final)["operation"]["exploration"]["allowed"] == false

    for prompt <- prompts do
      operation = TestProviderPrompt.scope_content(prompt)["operation"]
      refute "work_archive_read" in operation["available_operations"]
    end
  end

  test "同一原生响应的独立读取组原子准入，成功与失败逐 call_id 回流同一主 Agent" do
    :ok = Sandbox.mode(Repo, {:shared, self()})
    work_id = seed_work_with_prose()
    parent = self()
    facets = ["profile", "unknown_facet", "stats"]

    calls =
      for {facet, index} <- Enum.with_index(facets, 1) do
        %{
          "id" => "native-read-#{index}",
          "name" => "judgment_decision",
          "arguments" => %{
            "action" => "explore",
            "explore_request" => %{"tool" => "archive_read", "query" => facet}
          }
        }
      end

    execution = %Execution{
      result_fn: fn prompt ->
        send(parent, {:prompt_map, prompt})

        case observation_blocks(prompt) do
          [] ->
            {:ok,
             %{
               content: "",
               tool_calls: calls,
               provider_output: provider_output("group-read", "", calls)
             }}

          observations ->
            text = Enum.map_join(observations, "\n", & &1.content["summary"])

            {:ok,
             %{
               content: text,
               tool_calls: [],
               provider_output: provider_output("group-reply", text)
             }}
        end
      end
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核对档案和统计，只读。",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-native-read-group",
                 turn_id: "turn-native-read-group"
               },
               nil,
               execution
             )

    attrs =
      spec.run_attrs
      |> put_in([:budget, :max_tool_calls], length(calls))
      |> NovelApplication.TestAgentEventRelay.observe(fn event ->
        send(parent, {:group_event, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_receive {:group_event, %{event_type: :run_completed}}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.profile_ref == spec.run_attrs.profile_ref
    assert state.run.goal.version == spec.run_attrs.goal.version
    assert state.run.consumed_budget.tool_calls == 3
    assert state.run.pending_artifact_refs == []
    assert get_in(state.final_turn_result, [:adoption_state, :pending]) in [nil, []]

    assert [first, final] = drain_prompt_maps([])
    assert first.system == final.system
    assert first.run.run_id == final.run.run_id
    assert {:ok, []} = RequestIR.pending_call_ids(final)
    observations = observation_blocks(final)
    assert Enum.map(observations, & &1.call_id) == Enum.map(calls, & &1["id"])
    assert_group_wire_ids(final, Enum.map(calls, & &1["id"]))
    assert Enum.map(observations, & &1.content["query"]) == facets
    assert Enum.map(observations, & &1.status) == ["ok", "unavailable", "ok"]
    assert Enum.at(observations, 0).content["summary"] =~ "灵气矿工"
    assert Enum.at(observations, 2).content["summary"] =~ "章节数 1"
    assert Enum.at(observations, 1).source_refs == []
    assert Enum.map(state.stage_state.judgment_explorations, & &1.query) == facets

    assert state.final_turn_result.assistant_message.text ==
             Enum.map_join(observations, "\n", & &1.content["summary"])

    assert TestProviderPrompt.scope_content(final)["operation"]["exploration"]["allowed"] == false
  end

  test "真实执行准入拒绝整个读取组后不执行任何读口并闭合全部原生调用" do
    work_id = seed_work_with_prose()
    parent = self()

    calls =
      for {id, facet} <- [{"denied-profile", "profile"}, {"denied-stats", "stats"}] do
        %{
          id: id,
          name: "judgment_decision",
          arguments: %{action: "explore", explore_request: %{tool: "archive_read", query: facet}}
        }
      end

    execution = %Execution{
      result_fn: fn _prompt ->
        {:ok,
         %{
           content: "",
           tool_calls: calls,
           provider_output: provider_output("denied-group", "", calls)
         }}
      end
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "只读核对简介和统计。",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-denied-group",
                 turn_id: "turn-denied-group"
               },
               nil,
               execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)

    empty = %{
      stage_state: %{},
      observations: [],
      events: [],
      stage_sink: fn event -> send(parent, {:denied_event, event}) end,
      tool_admission: fn actions ->
        send(parent, {:denied_admission, actions})
        {:error, {:tool_budget_exhausted, 2}}
      end
    }

    assert {:execute, context_step, _, _} = spec.next_step_planner.(run, 1, empty)
    assert {:ok, context_result} = context_step.(run, 1, empty)
    snapshot = %{empty | stage_state: context_result.stage_state}

    assert {:execute, judgment_step, _, _} = spec.next_step_planner.(run, 2, snapshot)

    assert {:error, {:tool_budget_exhausted, 2}, state} =
             judgment_step.(run, 2, snapshot)

    assert_receive {:denied_admission, actions}
    assert Enum.map(actions, & &1.ref) == ["explore:denied-profile", "explore:denied-stats"]
    refute_receive {:denied_admission, _}, 10
    refute_receive {:denied_event, %{event_type: :exploration_observed}}, 10

    assert {:ok, ir} =
             NovelApplication.AuthoringTranscript.to_request_ir(state.judgment_transcript)

    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert observation_blocks(ir) == []

    receipts =
      for message <- ir.messages,
          block <- message.blocks,
          block.type == "validation_result",
          do: block

    assert Enum.map(receipts, & &1.call_id) == ["denied-profile", "denied-stats"]

    assert Enum.all?(
             receipts,
             &(&1.status == "failed" and &1.reason_code == "exploration_not_admitted")
           )
  end

  test "档案读取失败原样进入主循环，不能作为成功材料或触发候选" do
    work_id = seed_work_with_prose()
    parent = self()

    execution =
      scripted_judgment_execution(fn prompt, _text ->
        send(parent, {:prompt_map, prompt})

        case observation_blocks(prompt) do
          [] ->
            {:decision,
             %{
               "action" => "explore",
               "explore_request" => %{"tool" => "archive_read", "query" => "unknown_facet"}
             }}

          [%{status: "unavailable"}] ->
            {:narrative, "这项档案读取未成功，暂时无法核实。"}

          _ ->
            {:narrative, "读取已完成。"}
        end
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核实档案中的信息，不改动作品。",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-archive-error",
                 turn_id: "turn-archive-error"
               },
               nil,
               execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)

    {_snapshot, result} =
      NovelApplication.TestAgenticLoopFixtures.run_until_turn_result(spec, run, 4)

    [first, second] = drain_prompt_maps([])
    assert first.system == second.system
    assert first.run.run_id == second.run.run_id
    assert [observation] = observation_blocks(second)
    assert observation.status == "unavailable"
    assert observation.source_refs == []
    assert result.turn_result.assistant_message.text == "这项档案读取未成功，暂时无法核实。"
    assert get_in(result.turn_result, [:adoption_state, :pending]) in [nil, []]
  end

  test "显式两工具 grant 实际耗尽后 Scope 关闭读取，已供应观察仍可用于收束" do
    work_id = seed_work_with_prose()
    test_pid = self()

    execution =
      scripted_judgment_execution(fn prompt, _text ->
        send(test_pid, {:prompt_map, prompt})

        if TestProviderPrompt.scope_content(prompt)["operation"]["exploration"]["allowed"] do
          {:decision,
           %{
             "action" => "explore",
             "explore_request" => %{
               "tool" => "prose_search",
               "query" => Enum.at(["灵气账单", "宗门"], length(observation_blocks(prompt)))
             }
           }}
        else
          {:narrative, "依据已读正文：\n" <> native_cited_observation(prompt)}
        end
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "核对灵气账单",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-cap",
                 turn_id: "turn-cap"
               },
               nil,
               execution
             )

    {:ok, run} = AgentRun.new(put_in(spec.run_attrs, [:budget, :max_tool_calls], 2))

    {_snapshot, result} =
      NovelApplication.TestAgenticLoopFixtures.run_until_turn_result(spec, run, 4)

    [_, _, prompt] = drain_prompt_maps([])
    exploration = TestProviderPrompt.scope_content(prompt)["operation"]["exploration"]
    assert exploration["allowed"] == false
    assert exploration["tools"] == []
    refute Map.has_key?(exploration, "catalog")
    assert exploration["budget"]["total"] == 2
    assert exploration["budget"]["remaining_tool_calls"] == 0
    assert length(observation_blocks(prompt)) == 2
    assert native_cited_observation(prompt) =~ "灵气账单"
    assert result.stage_state.judgment_settled == "completed"
  end

  test "缺失 explore_request 持续违反协议时两次调用后拒绝，不把非法工具改写为回复" do
    work_id = seed_work_with_prose()

    provider_execution =
      scripted_judgment_execution(fn _prompt, _prompt_text ->
        {:decision, %{"action" => "explore"}}
      end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "查一下正文里「灵气账单」是怎么写的",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-degrade",
                 turn_id: "turn-degrade"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end
    empty = %{stage_state: %{}, observations: [], events: [], stage_sink: sink}

    assert {:execute, context_step, _dc, _mc} = spec.next_step_planner.(run, 1, empty)
    assert {:ok, context_result} = context_step.(run, 1, empty)

    snapshot = %{empty | stage_state: context_result.stage_state}
    assert {:execute, judgment_step, _dj, _mj} = spec.next_step_planner.(run, 2, snapshot)

    # 模型没有给出合法回复；有限纠错耗尽后保留拒绝与原调用，不制造作者正文。
    assert {:error, {:judgment_protocol_violation, :invalid_tool_arguments}, state} =
             judgment_step.(run, 2, snapshot)

    assert state.provider_call_count == 2
    refute Map.has_key?(state, :turn_result)

    blocks = Enum.flat_map(state.judgment_transcript.messages, & &1.blocks)
    calls = Enum.filter(blocks, &(&1.type == "tool_call"))
    receipts = Enum.filter(blocks, &(&1.type == "validation_result"))
    assert length(calls) == 2
    assert length(receipts) == 2
    assert Enum.all?(receipts, &(&1.status == "failed"))
    assert Enum.map(receipts, & &1.call_id) == Enum.map(calls, & &1.call_id)
    refute Enum.any?(blocks, &(&1.type == "observation"))
  end

  test "探索续读全回环：作者点名 → page1 → 同源 page2（JSON offset）→ reply 引用末页独有事实" do
    {work_id, chapter_ref, versions} = seed_work_with_full_chapter()
    test_pid = self()

    provider_execution = full_read_execution(test_pid)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "「灰烬中的手印」这章我怀疑有重复，请把全章正文核对一遍。",
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: "session-full-read",
                 turn_id: "turn-full-read"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn event -> send(test_pid, {:stage_event, event}) end
    empty = %{stage_state: %{}, observations: [], events: [], stage_sink: sink}

    assert {:execute, context_step, _dc, _mc} = spec.next_step_planner.(run, 1, empty)
    assert {:ok, context_result} = context_step.(run, 1, empty)
    snapshot1 = %{empty | stage_state: context_result.stage_state}

    # 首次按作者给出的章名读取；正文页与结构续读位置同时返回。
    assert {:execute, judgment_step1, _d1, _m1} = spec.next_step_planner.(run, 2, snapshot1)
    assert {:ok, explore1} = judgment_step1.(run, 2, snapshot1)

    assert [page1] = explore1.stage_state.judgment_explorations
    assert page1.refs == [chapter_ref]
    assert page1.chapter_ref == chapter_ref
    assert page1.chapter_seq == 1
    assert page1.summary =~ "「#{@full_read_title}」（第 1 章）"
    assert page1.prose_range == %{start: 1, end: 6000}
    assert page1.next_offset == 6000
    assert page1.summary =~ "【正文】第 1–6000 字符 / 共 7000 字符"
    assert page1.summary =~ "【续读】剩余 1000 字符"
    refute page1.summary =~ "chapter_ref"
    refute page1.summary =~ ~s("offset")
    refute page1.summary =~ @last_page_anchor

    # 单次判断只构造一个既有 AgentObservation：本步返回的观察即请求观察的稳定身份。
    assert [page1_observation] = explore1.observations
    page1_observation_ref = "observation:#{page1_observation.observation_id}"

    # 作者可见活动行：人类可读，不含内部工具 id / 原始 JSON / offset 字段名（I-READ-8）
    assert_received {:stage_event, %{event_type: :exploration_observed} = event1}
    assert event1.summary =~ "已阅读章节正文「#{@full_read_title}」（第 1 章；"
    assert event1.summary =~ "第 1–6000 字符 / 共 7000 字符；有效字数"
    refute event1.summary =~ "chapter_read"
    refute event1.summary =~ "chapter_ref"
    refute event1.summary =~ "chapter:"
    refute event1.summary =~ "{"
    assert event1.payload.tool == "chapter_read"
    assert event1.payload.next_offset == 6000
    refute_received {:stage_event, %{event_type: :judgment_decided}}

    # Query provenance is an actual observation field, not a progress-signature encoding.
    assert page1.query == @full_read_title

    snapshot2 = %{empty | stage_state: Map.merge(snapshot1.stage_state, explore1.stage_state)}

    # 下一页由观察coverage中的同章ref和next_offset寻址，不解析自然摘要。
    assert {:execute, judgment_step2, _d2, _m2} = spec.next_step_planner.(run, 3, snapshot2)
    assert {:ok, explore2} = judgment_step2.(run, 3, snapshot2)

    assert [^page1, page2] = explore2.stage_state.judgment_explorations
    assert page2.chapter_ref == chapter_ref
    assert page2.chapter_seq == 1
    assert page2.prose_range == %{start: 6001, end: 7000}
    assert page2.next_offset == nil
    assert page2.summary =~ "【正文】第 6001–7000 字符 / 共 7000 字符"
    assert page2.summary =~ @last_page_anchor
    refute page2.summary =~ "【续读】"

    # 同一 actor 的 chapter ref 不变；两页是不同观察身份，下一请求按身份关联。
    assert [page2_observation] = explore2.observations
    page2_observation_ref = "observation:#{page2_observation.observation_id}"
    assert page2.refs == [chapter_ref]
    refute page1_observation_ref == page2_observation_ref

    assert Jason.decode!(page2.query) == %{"chapter_ref" => chapter_ref, "offset" => 6000}
    refute explore1.progress_signature == explore2.progress_signature

    assert_received {:stage_event, %{event_type: :exploration_observed} = event2}
    assert event2.summary =~ "第 6001–7000 字符"
    refute event2.summary =~ "chapter_read"
    refute event2.summary =~ "{"
    refute_received {:stage_event, %{event_type: :judgment_decided}}

    # 观察以 call-bound block 回流；续读输入直接来自 next_offset 与 coverage。
    prompt_maps = drain_prompt_maps([])

    second_prompt_map =
      Enum.find(prompt_maps, fn prompt ->
        Enum.any?(prompt.messages, &(&1.role == "tool"))
      end)

    assert second_prompt_map
    tool_message = Enum.find(second_prompt_map.messages, &(&1.role == "tool"))
    observation = Enum.find(tool_message.blocks, &(&1.type == "observation"))
    assert observation.next_offset == 6000
    assert observation.coverage["continuation_hint"] =~ "本页之后未供应 6001–7000 字符"
    assert observation.coverage["continuation_hint"] =~ "本页终点 6000/7000 字符"
    refute observation.coverage["continuation_hint"] =~ "已读约"
    hint = observation.coverage["continuation_hint"]
    assert hint =~ "chapter_read"
    assert hint =~ "coverage.chapter_ref"
    assert hint =~ "next_offset"
    refute hint =~ "【续读】给出的 query"
    refute hint =~ Jason.encode!(%{chapter_ref: chapter_ref, offset: 6000})
    assert chapter_ref in observation.source_refs
    assert observation.versions == versions
    assert observation.content["observation_ref"] == page1_observation_ref

    # 第 3 轮：reply 引用末页独有事实（字节透传观察），单一 turn 收束
    snapshot3 = %{empty | stage_state: Map.merge(snapshot2.stage_state, explore2.stage_state)}
    assert {:execute, judgment_step3, _d3, _m3} = spec.next_step_planner.(run, 4, snapshot3)
    assert {:ok, reply_result} = judgment_step3.(run, 4, snapshot3)

    assert reply_result.turn_result.assistant_message.text =~ @last_page_anchor
    assert reply_result.stage_state.judgment_settled == "completed"
    assert_received {:stage_event, %{event_type: :judgment_decided, payload: reply}}
    assert reply.action == "reply"
    assert reply.author_narrative == reply_result.turn_result.assistant_message.text
    assert reply.author_narrative_source.source_type == "provider_output"

    assert reply.author_narrative_source.source_byte_range == %{
             start: 0,
             length: byte_size(reply.author_narrative)
           }

    refute_received {:stage_event, %{event_type: :judgment_decided}}

    # 第三轮：历史 body 完整保留；最新 scope 关闭探索，旧目录只作证据不再生效。
    [third_prompt_map] = drain_prompt_maps([])

    assert Enum.any?(
             observation_blocks(third_prompt_map),
             &String.contains?(&1.content["summary"], @last_page_anchor)
           )

    third_observations =
      for %{role: "tool", blocks: blocks} <- third_prompt_map.messages,
          %{type: "observation"} = block <- blocks,
          do: block

    assert Enum.map(third_observations, & &1.versions) == [versions, versions]
    observation_refs = Enum.map(third_observations, & &1.content["observation_ref"])
    assert observation_refs == [page1_observation_ref, page2_observation_ref]
    assert Enum.map(third_observations, & &1.source_refs) == [[chapter_ref], [chapter_ref]]
    refs = third_prompt_map.refs.observation_refs
    assert Enum.all?([page1_observation_ref, page2_observation_ref], &(&1 in refs))

    # Actual supply can replace superseded runtime scopes; author bytes,
    # native exchanges and the stable system remain a strict prefix.
    stable = fn prompt -> Enum.reject(prompt.messages, &(&1.role == "scope_update")) end
    assert third_prompt_map.system == second_prompt_map.system

    assert Enum.take(stable.(third_prompt_map), length(stable.(second_prompt_map))) ==
             stable.(second_prompt_map)

    latest_scope = RequestIR.Scope.active_supply(third_prompt_map)
    prior_scope = RequestIR.Scope.active_supply(second_prompt_map)
    assert latest_scope.versions["scope_revision"] > prior_scope.versions["scope_revision"]

    revisions =
      for %{role: "scope_update", versions: versions} <- third_prompt_map.messages,
          do: versions["scope_revision"]

    assert revisions == Enum.sort(Enum.uniq(revisions))
    assert latest_scope.versions["scope_revision"] >= 3

    # Selection never deletes the source's previously committed scope history.
    canonical = reply_result.stage_state.judgment_transcript

    canonical_revisions =
      for %{role: "scope_update", versions: versions} <- canonical.messages,
          do: versions["scope_revision"]

    for %{role: "scope_update", versions: versions} <- second_prompt_map.messages do
      assert versions["scope_revision"] in canonical_revisions
    end

    latest_content = TestProviderPrompt.scope_content(third_prompt_map)
    exploration = latest_content["operation"]["exploration"]
    assert exploration["allowed"] == true
    assert "chapter_read" in exploration["tools"]
    refute Map.has_key?(exploration, "catalog")
    assert exploration["budget"]["total"] == 2
    assert exploration["budget"]["remaining_tool_calls"] > 0
    assert exploration["budget"]["continuation"] == nil
    assert exploration["budget"]["continuation_open?"] == false
    assert Enum.all?(third_observations, &(&1.content["tool"] == "chapter_read"))

    # I-READ-9：身份与章名来自实际读取的两页，不从未供应的 Scope 目录反推。
    refute Map.has_key?(latest_content["facts"], "chapters")
    assert latest_content["coverage"]["chapters"] == %{"status" => "not_read"}

    assert Enum.map(third_observations, & &1.content["summary"]) ==
             [page1.summary, page2.summary]

    for observed <- third_observations do
      assert observed.coverage["chapter_ref"] == chapter_ref
      assert observed.source_refs == [chapter_ref]
      assert observed.content["summary"] =~ "「#{@full_read_title}」（第 1 章）"
    end

    snapshot4 = %{empty | stage_state: Map.merge(snapshot3.stage_state, reply_result.stage_state)}
    assert {:complete, _decision, _meta} = spec.next_step_planner.(run, 5, snapshot4)
  end

  test "actual page progress ignores request identity and encoding, but distinguishes newly supplied page evidence" do
    {work_id, chapter_ref, _versions} = seed_work_with_full_chapter()
    alias NovelApplication.{ExplorationPolicy, ExplorationService}

    run = %{run_id: "progress-evidence", goal: %{version: 1}}

    assert {:ok, first} = ExplorationService.run(work_id, "chapter_read", @full_read_title)

    assert {:ok, same} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: 0})
             )

    assert {:ok, next} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: first.next_offset})
             )

    assert first.refs == same.refs
    assert first.prose_range == same.prose_range
    assert first.versions == same.versions

    assert ExplorationPolicy.progress_signature(run, Map.put(first, :observation_ref, "obs-one")) ==
             ExplorationPolicy.progress_signature(run, Map.put(same, :observation_ref, "obs-two"))

    assert next.prose_range == %{start: 6001, end: 7000}

    refute ExplorationPolicy.progress_signature(run, first) ==
             ExplorationPolicy.progress_signature(run, next)
  end

  # B28 T4 R10 全链路回归：空作品缺目标 → 判断两次重复同 query 的 chapter_read →
  # runtime no_progress 停等。作者可见活动必须如实（检索完成但目标不存在，不是
  # 「检索未完成」），终止澄清必须由最后检索事实派生（缺什么/为何不能执行/可做什么），
  # 且零写入、无候选、不路由写能力。
  test "空作品缺目标：重复 explore 在 runtime 停等，作者可见澄清由最后检索事实派生" do
    :ok = Sandbox.mode(Repo, {:shared, self()})
    {:ok, work} = WorkService.create(%{"title" => "空作品缺目标"})
    test_pid = self()
    {:ok, events} = Agent.start_link(fn -> [] end)

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "把已保存的第一章正文整理修订一下，只调整分段和排版，不要改字句。",
                 workspace_id: work.id,
                 work_id: work.id,
                 session_id: "session-missing-target",
                 turn_id: "turn-missing-target"
               },
               nil,
               repeat_explore_execution("chapter_read", "第一章")
             )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 Agent.update(events, &[event | &1])
                 send(test_pid, {:missing_target_event, event.event_type})
               end),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    on_exit(fn -> AgentRunService.cancel(run_id) end)
    assert_receive {:missing_target_event, :awaiting_author}, 4_000

    all_events = Agent.get(events, &Enum.reverse/1)
    awaiting = Enum.find(all_events, &(&1.event_type == :awaiting_author))

    # 具体澄清：缺什么 / 为何不能执行 / 可做什么；不再是泛化句
    assert awaiting.summary =~ "第一章"
    assert awaiting.summary =~ "当前还没有任何章节或正文"
    assert awaiting.summary =~ "没有可整理修订的目标"
    assert awaiting.summary =~ "重复同一次检索不会得到新事实"
    assert awaiting.summary =~ "下一步"
    refute awaiting.summary =~ "换个章名再试"
    assert "no_progress" in awaiting.reason_codes
    assert awaiting.payload.clarification_source == "last_exploration_observation"

    # 空结果观察是 informational activity，作者面不显示「检索未完成」
    exploration_events =
      Enum.filter(
        all_events,
        &(&1.event_type == :exploration_observed and &1.visibility == :author)
      )

    assert [first_exploration | _] = exploration_events
    assert first_exploration.summary == "已检索指定章节：作品当前还没有章节。"
    refute first_exploration.summary =~ "检索未完成"
    assert first_exploration.payload.outcome == "target_not_found"
    assert first_exploration.payload.facts == %{chapter_count: 0, chapters: []}

    # 零写入、无候选、不路由写能力（仍停在判断循环 profile）
    assert {:ok, %{run: run, final_turn_result: nil}} = AgentRunService.state(run_id)
    assert run.profile_ref == "judgment_loop_v1"
    assert run.status == :awaiting_author
    assert run.pending_artifact_refs == []
    refute Enum.any?(all_events, &(&1.event_type == :artifact_created))
    refute Enum.any?(all_events, &(&1.event_type == :run_completed))
    assert Repo.aggregate(from(c in Chapter, where: c.work_id == ^work.id), :count, :id) == 0
    assert Repo.aggregate(from(d in Draft, where: d.work_id == ^work.id), :count, :id) == 0
  end

  # 判断循环替身：首轮读取作者点名的章，后续只沿真实观察的 ref/next_offset 续读。
  defp full_read_execution(test_pid) do
    scripted_judgment_execution(fn prompt, _text ->
      send(test_pid, {:prompt_map, prompt})

      case observation_blocks(prompt) do
        [] ->
          explore_chapter_decision(@full_read_title)

        [page] ->
          assert is_integer(page.next_offset)

          query =
            Jason.encode!(%{
              chapter_ref: Map.fetch!(page.coverage, "chapter_ref"),
              offset: page.next_offset
            })

          explore_chapter_decision(query)

        pages ->
          assert Enum.any?(pages, &String.contains?(&1.content["summary"], @last_page_anchor))
          {:narrative, "我把全章两页都读完了，依据如下：\n\n" <> @last_page_anchor}
      end
    end)
  end

  defp explore_chapter_decision(query) do
    {:decision,
     %{
       "action" => "explore",
       "explore_request" => %{"tool" => "chapter_read", "query" => query}
     }}
  end

  defp assert_group_wire_ids(request, expected) do
    alias NovelCommon.RequestIR.Projection

    assert {:ok, chat} = Projection.project(request, "chat_completions")

    assert Enum.flat_map(chat.messages, fn message ->
             Enum.map(Map.get(message, :tool_calls, []), & &1.id)
           end) == expected

    assert for(%{role: "tool", tool_call_id: id} <- chat.messages, do: id) == expected

    assert {:ok, anthropic} = Projection.project(request, "anthropic_messages")
    blocks = Enum.flat_map(anthropic.messages, & &1.content)
    assert for(%{type: "tool_use", id: id} <- blocks, do: id) == expected
    assert for(%{type: "tool_result", tool_use_id: id} <- blocks, do: id) == expected

    assert {:ok, responses} = Projection.project(request, "responses_api")
    assert for(%{type: "function_call", call_id: id} <- responses.input, do: id) == expected

    assert for(%{type: "function_call_output", call_id: id} <- responses.input, do: id) ==
             expected
  end

  defp observation_blocks(%RequestIR{messages: messages}) do
    for %{role: "tool", blocks: blocks} <- messages,
        %{type: "observation"} = block <- blocks,
        do: block
  end

  defp repeat_explore_execution(tool, query) do
    scripted_judgment_execution(fn _prompt, _prompt_text ->
      {:decision,
       %{
         "action" => "explore",
         "explore_request" => %{"tool" => tool, "query" => query}
       }}
    end)
  end

  defp seed_work_with_full_chapter do
    base = "灰烬从指缝里漏下去，井底的风把纸灰卷成一条细线，他数着自己的呼吸等回声。"
    pad = 7000 - String.length(@first_page_anchor) - String.length(@last_page_anchor)
    middle = String.duplicate(base, div(pad, String.length(base)) + 1) |> String.slice(0, pad)
    prose = @first_page_anchor <> middle <> @last_page_anchor
    assert String.length(prose) == 7000

    {work_id, chapter_id, draft} = seed_work_with_draft("全章审核验证作品", @full_read_title, prose)
    {work_id, "chapter:#{chapter_id}", %{"draft:#{draft.id}" => draft.revision}}
  end

  # ── 脚本执行 ──

  # 单调用判断循环脚本：首轮检索，原生 tool observation 回流后用实际观察收束。
  defp explore_then_reply_execution(test_pid, narrative) do
    scripted_judgment_execution(fn prompt, _text ->
      send(test_pid, {:prompt_map, prompt})
      blocks = Enum.flat_map(prompt.messages, & &1.blocks)
      corrected? = Enum.any?(blocks, &(&1.type == "validation_result"))

      arguments = %{
        "action" => "explore",
        "explore_request" => %{"tool" => "prose_search", "query" => "灵气账单"}
      }

      case {observation_blocks(prompt), corrected?} do
        {[_ | _], _} ->
          {:narrative, "我检索了正文，依据如下：\n\n#{native_cited_observation(prompt)}"}

        {[], true} ->
          {:decision, arguments}

        {[], false} ->
          {:decision, Map.put(arguments, "author_reasoning", narrative)}
      end
    end)
  end

  defp native_cited_observation(%{messages: messages}) do
    Enum.find_value(messages, "", &native_observation_summary/1)
  end

  defp native_observation_summary(%{role: "tool", blocks: blocks}) when is_list(blocks) do
    Enum.find_value(blocks, fn
      %{type: "observation", content: %{"summary" => summary}} -> summary
      _block -> nil
    end)
  end

  defp native_observation_summary(_message), do: nil

  defp scripted_judgment_execution(script) do
    %Execution{
      result_fn: fn prompt ->
        prompt_text = prompt_to_text(prompt)

        case script.(prompt, prompt_text) do
          {:narrative, narrative} ->
            {:ok,
             %{
               content: narrative,
               tool_calls: [],
               provider_output:
                 provider_output("pcall-narr-#{System.unique_integer([:positive])}", narrative)
             }}

          {:decision, arguments} ->
            calls = [
              %{
                "name" => "judgment_decision",
                "arguments" => arguments
              }
            ]

            {:ok,
             %{
               content: "",
               tool_calls: calls,
               provider_output:
                 provider_output("pcall-dec-#{System.unique_integer([:positive])}", "", calls)
             }}
        end
      end
    }
  end

  defp prompt_to_text(%RequestIR{messages: _messages} = prompt),
    do: NovelApplication.TestAgenticLoopFixtures.prompt_text(prompt)

  defp provider_output(call_ref, content, tool_calls \\ []) do
    {:ok, output} =
      ProviderOutput.new(%{
        provider_run_ref: "prun-#{call_ref}",
        provider_call_ref: call_ref,
        status: :ok,
        output_type: :text,
        content: %{text: content, tool_calls: tool_calls},
        refs: [call_ref]
      })

    output
  end

  defp drain_prompt_maps(acc) do
    receive do
      {:prompt_map, prompt} -> drain_prompt_maps(acc ++ [prompt])
    after
      0 -> acc
    end
  end

  defp seed_work_with_prose do
    {work_id, _chapter_id, _draft} =
      seed_work_with_draft("灵气矿工", "第01章：底层灵气账单", @prose)

    work_id
  end

  defp seed_work_with_draft(work_title, chapter_title, prose) do
    {:ok, work} = WorkService.create(%{"title" => work_title})

    volume =
      %Volume{}
      |> Volume.changeset(%{work_id: work.id, title: "卷一", seq: 1})
      |> Repo.insert!()

    chapter =
      %Chapter{}
      |> Chapter.changeset(%{
        work_id: work.id,
        volume_id: volume.id,
        title: chapter_title,
        seq: 1
      })
      |> Repo.insert!()

    scene =
      %Scene{}
      |> Scene.changeset(%{work_id: work.id, chapter_id: chapter.id, title: "场1", seq: 1})
      |> Repo.insert!()

    draft =
      %Draft{}
      |> Draft.changeset(%{
        work_id: work.id,
        scene_id: scene.id,
        content: prose,
        status: AdoptionStatus.accepted(),
        revision: 1
      })
      |> Repo.insert!()

    {work.id, chapter.id, draft}
  end
end

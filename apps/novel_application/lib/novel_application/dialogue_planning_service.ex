defmodule NovelApplication.DialoguePlanningService do
  @moduledoc """
  user_message 入口的 AgentRun 启动边界。

  UA-01 收口后，作者输入不再先走同步 `DialogueGateway` 再按裁决决定是否起 run。
  本服务只负责把非空输入固化为 AgentRun 启动载体（run_attrs + runtime spec），
  后续 frame / plan / decision / tool / reply 都在 AgentRun lifecycle 内发生，并通过
  author-safe agent_event / agent_run_state 投影给 UI。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentFinalizer
  alias NovelApplication.AgentNarrativeSource
  alias NovelApplication.AgentRunBudget
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AgentRunFlows.ChapterMissionStep
  alias NovelApplication.AgentRunFlows.CharacterDesignWithContext
  alias NovelApplication.AgentRunFlows.CharacterEvolutionWithContext
  alias NovelApplication.AgentRunFlows.FactInventory
  alias NovelApplication.AgentRunFlows.JudgmentPlan
  alias NovelApplication.AgentRunFlows.LedgerReconciliation
  alias NovelApplication.AgentRunFlows.PlotOutlineWithContext
  alias NovelApplication.AgentRunFlows.ProseDraftingWithQuality
  alias NovelApplication.AgentRunFlows.ToolConfirmation
  alias NovelApplication.AgentRunFlows.ToolConfirmationRun
  alias NovelApplication.AgentRunFlows.TurnBinding
  alias NovelApplication.AgentRunFlows.WorldBuildingWithContext
  alias NovelApplication.AuthorActionAdmission
  alias NovelApplication.AuthorContentRegistration
  alias NovelApplication.AuthoringTaskPolicy
  alias NovelApplication.ContextAssembler
  alias NovelApplication.ExplorationPolicy
  alias NovelApplication.ExplorationService
  alias NovelApplication.JudgmentProtocol
  alias NovelApplication.ProseQualityDelivery
  alias NovelApplication.ProseRevisionService
  alias NovelApplication.TraceWriter
  alias NovelApplication.TurnExecutionService
  alias NovelApplication.TurnInteractionService
  alias NovelApplication.TurnResultBuilder
  alias NovelCommon.RequestIR.Projection
  alias NovelDomain.{AgentNextStepDecision, AgentObservation, AgentPlan, AgentStep}

  alias NovelDomain.{
    CandidateDirection,
    DialogueContext,
    DialogueFrame,
    OrchestratorDecision,
    ProseWordCount,
    TentativeArtifactSet
  }

  @profile_routing_allowed_tools [
    "judgment",
    "world_building",
    "character_design",
    "character_evolution",
    "plot_outline",
    "prose_writing"
  ]
  @profile_routing_profile_ref "judgment_loop_v1"
  @character_allowed_tools ["character_roster", "character_design"]
  @character_profile_ref CharacterDesignWithContext.profile_ref()
  @prose_allowed_tools ["prose_writing"]
  @prose_profile_ref ProseDraftingWithQuality.profile_ref()
  # B33 CP1：写作判断裁剪选择器（只按真实路由 profile_ref；不含隐藏意图判断）。
  @write_judgment_profiles [@prose_profile_ref]
  @plot_outline_allowed_tools ["plot_outline"]
  @judgment_plan_profile_ref JudgmentPlan.profile_ref()
  @plot_outline_profile_ref PlotOutlineWithContext.profile_ref()
  @character_evolution_allowed_tools ["character_evolution"]
  @character_evolution_profile_ref CharacterEvolutionWithContext.profile_ref()
  @world_building_allowed_tools ["world_building"]
  @world_building_profile_ref WorldBuildingWithContext.profile_ref()
  @revision_allowed_tools ["prose_writing"]
  @ledger_reconciliation_profile_ref LedgerReconciliation.profile_ref()
  @ledger_reconciliation_allowed_tools ["ledger_reconcile"]
  @fact_inventory_profile_ref FactInventory.profile_ref()
  @fact_inventory_allowed_tools ["fact_inventory"]
  @tool_confirmation_profile_ref ToolConfirmationRun.profile_ref()

  @spec agent_run_candidate?(String.t()) :: boolean()
  def agent_run_candidate?(text) when is_binary(text) do
    String.trim(text) != ""
  end

  def agent_run_candidate?(_), do: false

  @doc """
  user_message 主入口。返回：

    - `{:ok, %{decision: %{decision_type: :allow_agent_run}, run_attrs, next_step_planner, ...}}`：起 bounded run
    - `{:error, reason}`
  """
  @spec plan_agent_run(map(), function() | nil, Execution.dependency()) ::
          {:ok, map()} | {:error, term()}
  def plan_agent_run(
        input,
        context_fetcher \\ nil,
        provider_execution \\ Execution.dependency(purpose: :conversation)
      )

  def plan_agent_run(%{text: text} = input, context_fetcher, provider_execution)
      when is_binary(text) do
    if String.trim(text) == "" do
      {:error, :empty_text}
    else
      with {:ok, profile} <- submission_profile(input) do
        {:ok,
         run_spec_for_profile(
           profile,
           input
           |> Map.put(:context_fetcher, context_fetcher)
           |> Map.put_new(:trigger, %{kind: "user_message"}),
           nil,
           provider_execution
         )}
      end
    end
  end

  def plan_agent_run(_input, _context_fetcher, _provider_execution),
    do: {:error, :invalid_agent_run_input}

  # A chapter-card draft is an explicit author operation, not a classification of prose.
  defp submission_profile(input) do
    case Map.get(input, :draft_chapter_ref) do
      nil ->
        {:ok, :profile_routing}

      "chapter:" <> _ = ref ->
        with true <- is_nil(Map.get(input, :candidate_selection)),
             work_id when is_binary(work_id) <- Map.get(input, :work_id),
             {:ok, _} <-
               NovelApplication.ReadingProjectionService.chapter_design(work_id, ref) do
          {:ok, :profile_routing}
        else
          _ -> {:error, :invalid_author_draft_target}
        end

      _ ->
        {:error, :invalid_author_draft_target}
    end
  end

  @typedoc "AgentRun profile；user_message 默认进入 conversation_turn，显式 flow 测试可直建特定 profile。"
  @type profile ::
          :profile_routing
          | :character_design_with_context
          | :prose_drafting_with_quality
          | :plot_outline_with_context
          | :character_evolution_with_context
          | :world_building_with_context
          | :tool_confirmation
          | :ledger_reconciliation
          | :fact_inventory

  @doc """
  为显式 profile 构建 bounded AgentRun 启动 spec（run_attrs + next_step_planner）。

  `build_agent_run/4`（路由命中 allow_agent_run 时）与直接演练某个 flow 的 flow/runtime 测试共用，
  使测试无需经过 AI 判帧即可演练某一 profile 的运行时。
  """
  @spec run_spec_for_profile(profile(), map(), term(), Execution.dependency()) :: map()
  def run_spec_for_profile(
        profile,
        input,
        context,
        provider_execution \\ Execution.dependency(purpose: :conversation)
      ) do
    ws_id = Map.get(input, :workspace_id, "default")
    work_id = Map.get(input, :work_id)
    origin_turn_ref = map_get(input, :turn_id)
    turn_id = origin_turn_ref || allocate_turn_id()

    session_id =
      Map.get(input, :session_id) || Map.get(input, "session_id") || "session_#{turn_id}"

    text = Map.fetch!(input, :text)
    run_mode = run_mode_for_input(input)

    run_id = NovelFoundation.ID.unique("run")

    {:ok, agent_plan} =
      case {profile, map_get(input, :artifact_type)} do
        {:world_building_with_context, type} when not is_nil(type) ->
          WorldBuildingWithContext.plan_for_artifact(run_id, 1, type)

        _ ->
          agent_run_agent_plan(run_id, profile)
      end

    attrs =
      run_attrs(%{
        run_id: run_id,
        workspace_id: ws_id,
        work_id: work_id,
        session_id: session_id,
        turn_id: turn_id,
        origin_turn_ref: origin_turn_ref,
        agent_plan: agent_plan,
        text: text,
        profile: profile,
        run_mode: run_mode,
        input: input
      })

    %{
      interaction_store: Map.get(input, :interaction_store),
      interaction_input: Map.take(input, [:text, :candidate_selection, :generate_micro_plan]),
      route: :agent_run_start,
      run_id: run_id,
      run_attrs: attrs,
      provider_execution: provider_execution,
      next_step_planner:
        agent_next_step_planner(profile, text, context, nil, provider_execution, input),
      context: context,
      decision: %{decision_type: :allow_agent_run}
    }
  end

  defp allocate_turn_id, do: NovelFoundation.ID.unique("turn")

  # ── profile 选择在 AgentRun 内作为第一轮模型裁决发生；这里不再用关键词预先裁决 ──

  # 判断循环入口无预制计划轨道（ADR-0025 N-PLAN）：轨道 = judgment 事件链；
  # 机械准备（上下文组装）与判断①由 next_step_planner 按循环推进，不排 app 步骤。
  # 计划形状复用 pending_model_plan（与创作 profile"计划待模型产生"同一语义）。
  defp agent_run_agent_plan(run_id, :profile_routing),
    do: {:ok, pending_model_plan(run_id)}

  defp agent_run_agent_plan(run_id, :character_design_with_context),
    do: {:ok, pending_model_plan(run_id)}

  defp agent_run_agent_plan(run_id, :prose_drafting_with_quality),
    do: {:ok, pending_model_plan(run_id)}

  defp agent_run_agent_plan(run_id, :judgment_plan),
    do: {:ok, pending_model_plan(run_id)}

  defp agent_run_agent_plan(run_id, :plot_outline_with_context) do
    AgentPlan.new(%{
      plan_id: "ap_#{run_id}",
      run_ref: run_id,
      version: 1,
      goal_version: 1,
      steps: [
        plan_step("assemble_outline_context", :explore, "planner 可按观察读取章节大纲规划上下文", [
          "dialogue_context_attached"
        ]),
        plan_step(
          "plan_gate_and_generate_outline",
          :act,
          "planner 可选择 plot_outline，并重新经过 Orchestrator 后生成草稿",
          ["outline_micro_plan_exists", "allow_tool_decision_exists"]
        ),
        plan_step("confirm_outline_goal", :explore, "由 goal_satisfied 或 awaiting_author 裁决收束", [
          "turn_result_emitted"
        ])
      ]
    })
  end

  defp agent_run_agent_plan(run_id, :character_evolution_with_context) do
    AgentPlan.new(%{
      plan_id: "ap_#{run_id}",
      run_ref: run_id,
      version: 1,
      goal_version: 1,
      steps: [
        plan_step(
          "assemble_character_evolution_context",
          :explore,
          "planner 可按观察读取角色演化上下文",
          ["dialogue_context_attached"]
        ),
        plan_step(
          "plan_gate_and_generate_character_evolution",
          :act,
          "planner 可选择 character_evolution，并重新经过 Orchestrator 后生成草稿",
          ["character_evolution_micro_plan_exists", "allow_tool_decision_exists"]
        ),
        plan_step(
          "confirm_character_evolution_goal",
          :explore,
          "由 goal_satisfied 或 awaiting_author 裁决收束",
          ["turn_result_emitted"]
        )
      ]
    })
  end

  defp agent_run_agent_plan(run_id, :world_building_with_context),
    do: {:ok, pending_model_plan(run_id)}

  defp agent_run_agent_plan(run_id, :tool_confirmation),
    do: {:ok, ToolConfirmationRun.pending_plan(run_id)}

  defp agent_run_agent_plan(run_id, :ledger_reconciliation) do
    {:ok, pending_model_plan(run_id)}
  end

  defp agent_run_agent_plan(run_id, :fact_inventory) do
    {:ok, pending_model_plan(run_id)}
  end

  defp pending_model_plan(run_id) do
    %{
      plan_id: "ap_#{run_id}",
      run_ref: run_id,
      version: 1,
      goal_version: 1,
      steps: []
    }
  end

  defp plan_id(plan), do: Map.get(plan, :plan_id) || Map.get(plan, "plan_id")

  defp plan_version(plan), do: Map.get(plan, :version) || Map.get(plan, "version") || 1

  defp plan_step(step_id, kind, description, success_criteria) do
    %{
      step_id: step_id,
      kind: kind,
      status: :pending,
      description: description,
      success_criteria: success_criteria,
      depends_on: []
    }
  end

  defp run_attrs(%{
         run_id: run_id,
         workspace_id: ws_id,
         work_id: work_id,
         session_id: session_id,
         turn_id: turn_id,
         origin_turn_ref: origin_turn_ref,
         agent_plan: agent_plan,
         text: text,
         profile: profile,
         run_mode: run_mode,
         input: input
       }) do
    %{
      run_id: run_id,
      run_mode: run_mode,
      workspace_id: ws_id,
      work_id: work_id,
      session_id: session_id,
      parent_turn_ref: turn_id,
      origin_turn_ref: origin_turn_ref,
      origin_frame_ref: nil,
      profile_ref: profile_ref(profile),
      trigger: map_get(input, :trigger),
      plan: agent_plan,
      plan_ref: plan_id(agent_plan),
      plan_version: plan_version(agent_plan),
      goal: %{text: text, version: 1, source_ref: turn_id},
      authority_scope: authority_scope(profile, input),
      budget: AgentRunBudget.entry(profile, map_get(input, :author_limits))
    }
  end

  defp authority_scope(profile, input) do
    %{
      production_write: false,
      allowed_tools:
        if(map_get(map_get(input, :trigger) || %{}, :action_type) == "revise_from_findings",
          do: @revision_allowed_tools,
          else: allowed_tools(profile)
        ),
      profile_selection: profile_selection(profile, input)
    }
    |> maybe_put_fact(:work_revision, map_get(input, :work_revision))
    |> maybe_put_fact(:target_revision_ref, map_get(input, :target_revision_ref))
    |> maybe_put_fact(:target_revision, map_get(input, :target_revision))
    |> maybe_put_fact(
      :draft_chapter_ref,
      if(profile in [:profile_routing, :prose_drafting_with_quality],
        do: map_get(input, :draft_chapter_ref)
      )
    )
  end

  defp maybe_put_fact(scope, key, value) do
    case nonblank_value(value) do
      nil -> scope
      fact_value -> Map.put(scope, key, fact_value)
    end
  end

  defp nonblank_value(value) when is_binary(value) do
    value = String.trim(value)
    if value == "", do: nil, else: value
  end

  defp nonblank_value(nil), do: nil
  defp nonblank_value(value), do: value

  defp profile_selection(profile, input) do
    case map_get(input, :profile_selection) do
      selection when is_map(selection) ->
        selection

      _ ->
        default_profile_selection(profile)
    end
  end

  defp default_profile_selection(:profile_routing) do
    %{
      profile_ref: @profile_routing_profile_ref,
      source: "agent_run_entry",
      reason_codes: ["profile_routing_required"],
      matched_terms: []
    }
  end

  defp default_profile_selection(profile) do
    %{
      profile_ref: profile_ref(profile),
      source: "application_profile",
      reason_codes: ["explicit_application_profile"],
      matched_terms: []
    }
  end

  defp run_mode_for_input(input) do
    explicit = map_get(input, :run_mode)

    cond do
      explicit in [:durable, "durable"] ->
        :durable

      explicit in [:bounded, "bounded"] ->
        :bounded

      durable_request?(map_get(input, :text)) ->
        :durable

      true ->
        :bounded
    end
  end

  # ── 判断①循环（ADR-0025：机械准备 → 判断① → reply 终结 / 切能力 profile / 探索回环 / 停等） ──
  #
  # 路由语义并入判断①：action=execute/plan + capability 等价旧路由选 profile；
  # action=reply 回复内联终结（简单对话 2 次调用）；action=await_author 停等作者。
  # CP5a 内部翼：action=explore 按 explore_request 跑只读检索（ExplorationService，
  # 0 提供者调用），观察写进 stage_state 回环再判断；回合硬上限后判断不再开放
  # explore 选项（被迫四选一收束）。

  # 探索配额与计划内联资格由 ExplorationService 同源派生；这里只执行已验证读取。
  # 判断①能力目录（prompt 目录 + schema enum + 解析校验三处同源；dispatch 表
  # @judgment_capability_profiles 是按能力分派 profile 的超集，作者可选目录仍以本列表为准）。

  defp judgment_loop_next_step(run, sequence, snapshot, provider_execution, input) do
    state = judgment_stage_state(snapshot)

    cond do
      judgment_settled(state) == "completed" ->
        judgment_terminal(run, sequence, :complete, "本轮回应已生成。")

      judgment_settled(state) == "awaiting_author" ->
        judgment_terminal(run, sequence, :await_author, "等待作者说明后继续。")

      judgment_context(state) == nil ->
        judgment_context_next_step(run, sequence, input)

      state[:pending_artifact_request] != nil ->
        pending_artifact_next_step(run, sequence, provider_execution, input, state)

      true ->
        judgment_next_step(run, sequence, provider_execution, input, state)
    end
  end

  defp judgment_stage_state(snapshot) when is_map(snapshot),
    do: Map.get(snapshot, :stage_state) || Map.get(snapshot, "stage_state") || %{}

  defp judgment_stage_state(_snapshot), do: %{}

  defp judgment_settled(state),
    do: Map.get(state, :judgment_settled) || Map.get(state, "judgment_settled")

  defp judgment_context(state),
    do: Map.get(state, :judgment_context) || Map.get(state, "judgment_context")

  defp judgment_explorations(state) do
    case Map.get(state, :judgment_explorations) || Map.get(state, "judgment_explorations") do
      explorations when is_list(explorations) -> explorations
      _ -> []
    end
  end

  # B27 CP4 M03：给模型显式「已读覆盖/总长/下一页」事实与续读阶段约束（事实段，
  # 不冒充全文；是否继续取证仍由模型判断）。
  defp continue_hint(
         _explorations,
         %{continuation: %{tool: "session_message_read"} = continuation}
       ) do
    query =
      Jason.encode!(%{
        run_id: continuation.run_id,
        run_sequence: continuation.run_sequence,
        offset: continuation.next_offset
      })

    "\n\n（这条会话消息仍有未读原文；下一轮用 session_message_read，query=#{query}。" <>
      "offset 单位为 Unicode grapheme；保持同一 run_id/run_sequence，不要重复同一页。" <>
      "未读取的范围见 omissions，未取回全文不得声称已阅读全文。）"
  end

  defp continue_hint(
         _explorations,
         %{continuation: %{tool: "archive_read"} = continuation}
       ) do
    query =
      %{facet: continuation.facet, offset: continuation.next_offset}
      |> then(fn selector ->
        if continuation.ref, do: Map.put(selector, :ref, continuation.ref), else: selector
      end)
      |> Jason.encode!()

    "\n\n（此档案页尚有后续材料；下一轮用 archive_read，query=#{query}。" <>
      "offset 单位为 #{continuation.offset_unit}；本页终点 #{continuation.read_end}/#{continuation.total}。" <>
      "不要重复或跳过下一页；也可基于已有必要证据推进，并如实保留未读范围。）"
  end

  defp continue_hint(
         _explorations,
         %{continuation: %{tool: tool} = continuation}
       )
       when tool in ["session_adoptions", "memory_recall"] do
    query =
      continuation
      |> Map.take([:query, :artifact_ref, :memory_ref])
      |> Map.put(:offset, continuation.next_offset)
      |> Jason.encode!()

    "\n\n（此来源仍有未读页；继续读取可用 #{tool}，query=#{query}。" <>
      "本页供应范围 [#{continuation.read_start}, #{continuation.read_end}) / #{continuation.total}，" <>
      "offset 单位为 #{continuation.offset_unit}；此范围只表示本页供应，不代表此前各页已完整读取。" <>
      "按各页真实来源与版本判断覆盖，不把不同版本的页面合称同一完整材料。）"
  end

  defp continue_hint(explorations, budget) do
    observation = List.last(explorations)
    continuation = Map.get(budget, :continuation)

    if is_map(observation) and is_map(continuation) and
         is_integer(Map.get(continuation, :next_offset)) do
      "\n\n（本页之后仍有正文：#{continuation_coverage(continuation)}#{continuation_unread(continuation)}；" <>
        "如需续读，使用 chapter_read，按本页观察的 coverage.chapter_ref 与 next_offset 读取下一页；不要跳页或重复同一页。" <>
        "本页终点不代表此前页面已供应；以真实同源同版本的覆盖为准，证据充分可直接收束。）"
    else
      ""
    end
  end

  defp continuation_coverage(%{total: total, read_end: read_end})
       when is_integer(total) and is_integer(read_end),
       do: "本页终点 #{read_end}/#{total} 字符"

  defp continuation_coverage(_continuation), do: "本页范围未确认"

  defp continuation_unread(%{total: total, read_end: read_end})
       when is_integer(total) and is_integer(read_end) and read_end < total,
       do: "；本页之后未供应 #{read_end + 1}–#{total} 字符"

  defp continuation_unread(_continuation), do: ""

  # ── 计划内联执行：接受前与执行边界复用同一当前 Scope 读取资格 ──
  # M17：内联执行纯只读计划的探索步，观察写入 stage_state 后回到判断循环收束
  # （下一轮判断给最终作者可见结论/必要提问）。不切 profile、不产生 turn_result。
  defp execute_planned_explorations(judgment, steps, run, sequence, snapshot) do
    explorations = judgment_explorations(judgment_stage_state(snapshot))
    budget = ExplorationPolicy.budget(run, explorations)

    with {:ok, request} <- NovelApplication.AuthoringTranscript.to_request_ir(judgment.transcript),
         options = [
           exploration_budget: budget,
           explore: budget.open?,
           explore_tools: ExplorationPolicy.allowed_tools(budget)
         ],
         options =
           Keyword.put(
             options,
             :exploration_budget,
             ExplorationPolicy.request_budget(options, request)
           ),
         :ok <- ExplorationPolicy.validate_inline_plan(judgment.plan_result.plan, options),
         :ok <-
           NovelApplication.AgentRunBudget.admit_tools(
             snapshot,
             inline_exploration_actions(steps, sequence)
           ) do
      work_id = run.work_id
      log_judgment_decided(judgment, "judgment_plan_inline_explore", 0)

      planned =
        steps
        |> Enum.with_index(1)
        |> Enum.map(fn {step, index} ->
          tool = map_get(step, :target_tool_ref)
          query = map_get(step, :exploration_query) || ""
          observation = run_inline_exploration(work_id, run, tool, query)

          # 每次实际读只构造一个既有 AgentObservation；计划序位给同 run/step 内的
          # 确定性 ID 后缀，source_ref 沿用工具/步并区分计划序位。
          exploration_observation(
            run,
            sequence,
            snapshot,
            observation,
            "explore:#{tool}:plan:#{sequence}:#{index}",
            "judgment_plan_#{index}"
          )
        end)

      {agent_observations, observations} = Enum.unzip(planned)

      plan = judgment.plan_result.plan
      planned_run = %{run | plan_ref: plan.plan_id, plan_version: plan.version}
      step = judgment_agent_step(run, sequence, "按模型计划完成只读检索（#{length(observations)} 步）")

      transcript =
        Enum.reduce(agent_observations, judgment.transcript, fn observation, transcript ->
          result = %{
            step: step,
            observations: [observation]
          }

          {:ok, recorded} =
            AuthoringSession.record_exploration_result(
              {:ok, result},
              planned_run,
              %{stage_state: %{judgment_transcript: transcript}}
            )

          AuthoringSession.transcript(recorded)
        end)

      {:ok,
       %{
         step: step,
         observations: agent_observations,
         stage_state: %{
           judgment_explorations: explorations ++ observations,
           judgment_transcript: transcript
         },
         provider_call_count: judgment.provider_call_count,
         progress_signature:
           Enum.map(observations, &ExplorationPolicy.progress_signature(run, &1))
       }}
    else
      {:error, reason} -> {:error, reason, %{judgment_transcript: judgment.transcript}}
    end
  end

  defp inline_exploration_actions(steps, sequence) do
    steps
    |> Enum.with_index(1)
    |> Enum.map(fn {step, index} ->
      tool = map_get(step, :target_tool_ref)
      %{ref: "explore:#{tool}:plan:#{sequence}:#{index}", tool_name: tool}
    end)
  end

  defp run_inline_exploration(work_id, run, tool, query) do
    case ExplorationService.run(work_id, tool, query, run.session_id) do
      {:ok, observation} ->
        observation

      {:error, reason} ->
        # 真实工具失败：失败类文案 + :failed 分类（只有这里算「检索未完成」）。
        %{
          tool: tool,
          query: query,
          summary: "探索工具执行失败：#{inspect(reason)}",
          refs: [],
          outcome: :failed,
          facts: %{},
          activity_summary: ExplorationService.activity_failure_summary(tool)
        }
    end
  end

  defp judgment_terminal(run, sequence, kind, summary) do
    decision =
      judgment_mech_decision(run, sequence, "judgment_settle", summary, [
        "judgment_" <> Atom.to_string(kind)
      ])

    with {:ok, decision} <- decision do
      {kind, decision, %{provider_call_count: 0, suppress_plan_event: true}}
    end
  end

  # 机械准备：组装作品上下文（0 调用、确定性——永不问模型）。
  defp judgment_context_next_step(run, sequence, input) do
    with {:ok, decision} <-
           judgment_mech_decision(run, sequence, "context_assemble", "组装当前作品上下文。", [
             "judgment_mechanical_prep"
           ]) do
      {:execute, judgment_context_step(input), decision,
       %{provider_call_count: 0, suppress_plan_event: true, execution_unit?: false}}
    end
  end

  defp judgment_context_step(input) do
    fn run, sequence, snapshot ->
      text =
        if ProseRevisionService.action?(run),
          do: run.goal.text,
          else: TurnInteractionService.author_text(input, run)

      ws_id = map_get(input, :workspace_id) || run.workspace_id
      work_id = run.work_id
      turn_id = map_get(input, :turn_id) || run.parent_turn_ref

      # 业务日志 turn/session 关联（与旧 conversation context 步同款）：缺失会让
      # context.assemble.done 等 JSONL 失去 per-turn 关联，外部验收无法归组。
      NovelTelemetry.LogContext.put_turn(
        ws_id,
        work_id,
        turn_id,
        map_get(input, :session_id) || run.session_id
      )

      context =
        ContextAssembler.assemble_for_input(
          work_id,
          text,
          context_fetcher_or_default(map_get(input, :context_fetcher)),
          session_id: map_get(input, :session_id) || run.session_id,
          assembly_policy: NovelApplication.current_assembly_policy()
        )

      emit_judgment_stage(snapshot, :goal_understood, "已组装当前作品上下文。", ["context_assembled"], %{
        stage: :context_assembled,
        context_ref_count: length(context.context_refs),
        context_source_status: NovelDomain.DialogueContext.source_status_summary(context)
      })

      {:ok,
       %{
         step: judgment_agent_step(run, sequence, "组装创作上下文"),
         observations: [
           judgment_observation(run, sequence, "已组装本轮创作上下文。", "context:#{turn_id}", %{
             stage: :context_assembled,
             context_source_status: NovelDomain.DialogueContext.source_status_summary(context)
           })
         ],
         stage_state: %{judgment_context: context, judgment_input: input},
         provider_call_count: 0,
         progress_signature: "#{run.run_id}:judgment_context:#{turn_id}"
       }}
    end
  end

  # B26：单调用响应整组校验后，按明确操作派发。
  defp judgment_next_step(run, sequence, provider_execution, input, state) do
    with {:ok, decision} <-
           judgment_mech_decision(run, sequence, "judgment", "判断本轮形态。", [
             "judgment_requested"
           ]) do
      {:execute, judgment_step(provider_execution, input, state), decision,
       %{provider_call_count: 0, suppress_plan_event: true, execution_unit?: false}}
    end
  end

  defp judgment_step(provider_execution, input, state) do
    fn run, sequence, snapshot ->
      execute_judgment_step(provider_execution, input, state, run, sequence, snapshot)
    end
  end

  defp execute_judgment_step(provider_execution, input, state, run, sequence, snapshot) do
    put_judgment_log_context(input, run)

    # llm 调用日志步名（live 取证用；旧 planner 为 form_frame，判断循环为 judgment）。
    NovelTelemetry.LogContext.put_step("judgment")

    context = judgment_context(state)
    explorations = judgment_explorations(state)

    feedback = ProseQualityDelivery.feedback_context(snapshot, run)

    with {:ok, {action_ref, revision}} <- prepare_quality_action(input, run, feedback),
         {:ok, draft} <- prepare_chapter_draft(input, run, snapshot, sequence, feedback),
         {:ok, planning} <-
           prepare_planning_draft(input, run, snapshot, sequence, draft || feedback || action_ref) do
      protocol_input =
        judgment_protocol_input(
          input,
          run,
          context,
          explorations,
          native_observations_option(snapshot.stage_state)
          |> Keyword.put(:chapter_draft, draft)
          |> Keyword.put(:planning_draft, planning)
          |> Keyword.put(:quality_action_ref, action_ref)
          |> Keyword.put(:quality_revision, revision)
          |> Keyword.put(:quality_feedback, feedback)
        )

      request_judgment_result(
        provider_execution,
        snapshot,
        protocol_input,
        run,
        sequence,
        input,
        context,
        explorations
      )
    end
  end

  defp prepare_quality_action(input, run, feedback) do
    if ProseRevisionService.action?(run) do
      prepare_admitted_quality_action(input, run, feedback)
    else
      {:ok, {nil, nil}}
    end
  end

  defp prepare_admitted_quality_action(input, run, feedback) do
    action = map_get(input, :action_input)

    with {:ok, _receipt} <- AuthorActionAdmission.quality_action_receipt(run, action),
         {:ok, grant} <-
           if(feedback || run.pending_artifact_refs != [],
             do: {:ok, nil},
             else: ProseRevisionService.current_grant(run, action)
           ) do
      {:ok, {ProseRevisionService.action_ref(run), grant}}
    end
  end

  defp prepare_chapter_draft(_input, _run, _snapshot, _sequence, feedback)
       when not is_nil(feedback),
       do: {:ok, nil}

  defp prepare_chapter_draft(input, run, snapshot, sequence, nil) do
    ChapterMissionStep.prepare_draft(
      run,
      input,
      snapshot.stage_state[:chapter_mission],
      AuthoringSession.request_ir(snapshot),
      TurnBinding.turn_id(run, sequence)
    )
  end

  defp prepare_planning_draft(input, run, snapshot, sequence, nil) do
    if snapshot.stage_state[:planning_goal_version] == run.goal.version do
      ChapterMissionStep.prepare_planning(
        run,
        input,
        snapshot.stage_state[:planning_mission],
        AuthoringSession.request_ir(snapshot),
        TurnBinding.turn_id(run, sequence)
      )
    else
      {:ok, nil}
    end
  end

  defp prepare_planning_draft(_input, _run, _snapshot, _sequence, _exclusive), do: {:ok, nil}

  # LogContext 是进程本地的；判断步与 context 步在不同 step task 进程，
  # 必须各自设置 turn 关联（否则 judgment.decided.done 等业务日志失联）。
  defp put_judgment_log_context(input, run) do
    NovelTelemetry.LogContext.put_turn(
      map_get(input, :workspace_id) || run.workspace_id,
      run.work_id,
      map_get(input, :turn_id) || run.parent_turn_ref,
      map_get(input, :session_id) || run.session_id
    )
  end

  # 模型纠正与执行前检查共用业务规则；无效操作不能发布为已裁决并进入创作分支。
  # 协议一旦开始交换，失败也返回真实会话/调用数（error3）；纯前置错误保持裸 error。
  defp request_judgment_result(
         provider_execution,
         snapshot,
         protocol_input,
         run,
         sequence,
         input,
         context,
         explorations
       ) do
    case JudgmentProtocol.request_judgment(provider_execution, snapshot, protocol_input) do
      {:ok, judgment} ->
        handle_judgment(
          judgment,
          run,
          sequence,
          input,
          context,
          snapshot,
          explorations
        )

      {:error, {family, reason}, state}
      when family in [:chapter_mission_invalid, :planning_mission_invalid] ->
        degrade_mission(protocol_input, run, sequence, reason, state, family)

      {:error, reason, state} when is_map(state) ->
        {:error, reason, state}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp degrade_mission(protocol_input, run, sequence, reason, state, family) do
    key = if family == :planning_mission_invalid, do: :planning_draft, else: :chapter_draft
    draft = get_in(protocol_input, [:options, key])

    with %{mission: nil, inputs: inputs} <- draft,
         {:ok, result} <-
           ChapterMissionStep.mission_failure(
             run,
             sequence,
             TurnBinding.turn_id(run, sequence),
             inputs,
             reason,
             state
           ) do
      {:ok,
       update_in(
         result.stage_state,
         &Map.put(&1, :judgment_transcript, state.judgment_transcript)
       )}
    else
      _ -> {:error, {family, reason}, state}
    end
  end

  defp handle_judgment(judgment, run, sequence, input, context, snapshot, explorations) do
    case judgment.action do
      "explore" ->
        judgment_explore_result(judgment, run, sequence, snapshot, explorations)

      action when action in ~w(derive_chapter_mission derive_planning_mission) ->
        dispatch_with_transcript(judgment, run, sequence, input, context, snapshot)

      _ ->
        emit_judgment_decided(snapshot, judgment)
        dispatch_with_transcript(judgment, run, sequence, input, context, snapshot)
    end
  end

  defp dispatch_with_transcript(judgment, run, sequence, input, context, snapshot) do
    case dispatch_judgment(judgment, run, sequence, input, context, snapshot) do
      {:ok, result} ->
        stage_state =
          result
          |> Map.get(:stage_state, %{})
          |> Map.put_new(:judgment_transcript, judgment.transcript)
          |> Map.update!(:judgment_transcript, &JudgmentProtocol.complete_validation/1)

        {:ok, Map.put(result, :stage_state, stage_state)}

      # 业务/派发失败仍继承本次判断会话；inner 若已产生更新会话则保持 inner。
      {:error, reason, state} ->
        AuthoringSession.inherit_failure({:error, reason, state}, judgment)

      {:error, reason} ->
        AuthoringSession.inherit_failure({:error, reason}, judgment)
    end
  end

  # 供给声明只引用本次实际出现的材料；目录和正文通过现役探索按需提供。
  defp context_materials(context, scope) do
    refs = context.context_refs || []
    facts = scope.facts

    source_types =
      []
      |> then(&if(Map.has_key?(facts, :work), do: [:current_work | &1], else: &1))
      |> then(
        &if(is_binary(Map.get(scope.context, :open_behavior_summary)),
          do: [:behavior | &1],
          else: &1
        )
      )

    supplied = Enum.filter(refs, &(&1.source_type in source_types))
    supplied_ids = Enum.map(supplied, & &1.context_ref)
    fact_refs = facts |> Map.values() |> Enum.map(&Map.fetch!(&1, :ref))

    %{
      supplied_context_refs: Enum.uniq(supplied_ids ++ fact_refs),
      available_context_refs: Enum.map(refs -- supplied, & &1.context_ref),
      unavailable_sources:
        scope.coverage
        |> Enum.filter(fn {_key, item} -> item.status in ["unavailable", "not_read", "stale"] end)
        |> Enum.map(fn {key, _} -> to_string(key) end),
      rendered_context_sections:
        Enum.map(
          Map.keys(facts) ++ Map.keys(Map.drop(scope.context, [:provenance, :derived])),
          &to_string/1
        )
    }
  end

  defp judgment_protocol_input(input, run, context, explorations, opts \\ []) do
    budget = ExplorationPolicy.budget(run, explorations)
    action_ref = Keyword.get(opts, :quality_action_ref)

    author_input =
      if action_ref,
        do: %{text: nil, turn_id: action_ref},
        else: TurnInteractionService.author_input(input, run)

    author_text = author_input.text
    write_judgment? = write_judgment_profile?(run)

    scope =
      judgment_scope(context,
        write_judgment?: write_judgment?,
        source_input_ref: author_input.turn_id
      )

    materials = context_materials(context, scope)

    protocol_input = %{
      author_text: author_text,
      author_turn: Map.get(run, :author_turn),
      source_input_ref: author_input.turn_id,
      scope: scope,
      supplied_context_refs: materials.supplied_context_refs,
      available_context_refs: materials.available_context_refs,
      unavailable_sources: materials.unavailable_sources,
      rendered_context_sections: materials.rendered_context_sections,
      observations: explorations,
      scope_change_reason: scope_change_reason(budget, explorations),
      options: [
        plan_run: run,
        plan_proposal:
          if(run.profile_ref == @profile_routing_profile_ref,
            do: {@judgment_plan_profile_ref, allowed_tools(:judgment_plan)}
          ),
        capabilities: AuthoringTaskPolicy.judgment_capabilities(),
        pending_artifact_targets: NovelApplication.PendingArtifactWorkflow.targets(context),
        pending_prose_revision_targets:
          NovelApplication.PendingArtifactWorkflow.native_prose_targets(context),
        adopted_content_targets:
          NovelApplication.PendingArtifactWorkflow.accepted_targets(context),
        registered_sources: AuthorContentRegistration.registered_sources(context),
        exploration_budget: budget,
        explore: budget.open?,
        explore_tools: ExplorationPolicy.allowed_tools(budget)
      ]
    }

    protocol_input =
      case Keyword.get(opts, :transcript) do
        nil -> protocol_input
        transcript -> Map.put(protocol_input, :transcript, transcript)
      end

    protocol_input =
      protocol_input
      |> restrict_chapter_draft(Keyword.get(opts, :chapter_draft), input)
      |> supply_planning_draft(Keyword.get(opts, :planning_draft), input)
      |> restrict_quality_action(
        Keyword.get(opts, :quality_action_ref),
        Keyword.get(opts, :quality_revision),
        input
      )
      |> restrict_quality_feedback(Keyword.get(opts, :quality_feedback))

    emit_judgment_prompt_diagnostics(protocol_input, write_judgment?)
    protocol_input
  end

  defp restrict_chapter_draft(protocol_input, nil, _spec), do: protocol_input

  defp restrict_chapter_draft(protocol_input, draft, spec) do
    options =
      protocol_input.options
      |> Keyword.put(:chapter_draft, draft)
      |> Keyword.put(:chapter_draft_spec, spec)
      |> Keyword.put(:plan_proposal, nil)
      |> Keyword.put(:capabilities, ["prose_writing"])
      |> Keyword.put(:pending_artifact_targets, %{})
      |> Keyword.put(:pending_prose_revision_targets, [])
      |> Keyword.put(:adopted_content_targets, %{})
      |> Keyword.put(:registered_sources, [])

    refs = ChapterMissionStep.scope_refs(draft)

    %{
      protocol_input
      | options: options,
        supplied_context_refs: Enum.uniq(protocol_input.supplied_context_refs ++ refs)
    }
  end

  defp supply_planning_draft(protocol_input, nil, _spec), do: protocol_input

  defp supply_planning_draft(protocol_input, draft, spec) do
    options =
      protocol_input.options
      |> Keyword.put(:planning_draft, draft)
      |> Keyword.put(:planning_draft_spec, spec)

    %{
      protocol_input
      | options: options,
        supplied_context_refs:
          Enum.uniq(protocol_input.supplied_context_refs ++ ChapterMissionStep.scope_refs(draft))
    }
  end

  defp restrict_quality_action(protocol_input, nil, _grant, _input), do: protocol_input

  defp restrict_quality_action(protocol_input, action_ref, grant, input) do
    refs = if grant, do: [grant.target_artifact_ref], else: []

    options =
      protocol_input.options
      |> Keyword.put(:quality_action_ref, action_ref)
      |> Keyword.put(:quality_revision, grant)
      |> Keyword.put(:quality_action_input, map_get(input, :action_input))
      |> Keyword.put(:plan_proposal, nil)
      |> Keyword.put(:capabilities, if(grant, do: ["revise_pending_artifact"], else: []))
      |> Keyword.put(:pending_artifact_targets, Map.new(refs, &{&1, ["revise_pending_artifact"]}))
      |> Keyword.put(:pending_prose_revision_targets, refs)
      |> Keyword.put(:adopted_content_targets, %{})
      |> Keyword.put(:registered_sources, [])

    supplied = if grant, do: ProseRevisionService.scope_refs(grant), else: []

    Map.merge(protocol_input, %{
      options: options,
      scope_source_refs: [action_ref],
      supplied_context_refs: Enum.uniq(protocol_input.supplied_context_refs ++ supplied)
    })
  end

  # The fresh persisted quality/candidate facts are the same source used
  # by execution; a review is not permission to switch task or target.
  defp restrict_quality_feedback(protocol_input, nil), do: protocol_input

  defp restrict_quality_feedback(protocol_input, feedback) do
    refs = if feedback.revision_allowed, do: [feedback.source.artifact_ref], else: []
    targets = Map.new(refs, &{&1, ["revise_pending_artifact"]})

    options =
      protocol_input.options
      |> Keyword.put(:quality_feedback, feedback)
      |> Keyword.put(:plan_proposal, nil)
      |> Keyword.put(:capabilities, if(refs == [], do: [], else: ["revise_pending_artifact"]))
      |> Keyword.put(:pending_artifact_targets, targets)
      |> Keyword.put(:pending_prose_revision_targets, refs)
      |> Keyword.put(:adopted_content_targets, %{})
      |> Keyword.put(:registered_sources, [])

    %{protocol_input | options: options, scope_change_reason: "quality_feedback"}
  end

  defp scope_change_reason(%{open?: true}, _explorations), do: "run_scope_refreshed"
  defp scope_change_reason(_budget, []), do: "exploration_unavailable"
  defp scope_change_reason(_budget, _explorations), do: "exploration_budget_exhausted"

  @doc false
  # 判断 profile 裁剪选择器（确定性；只按真实路由 profile_ref，不猜作者意图）。
  @spec write_judgment_profile?(map()) :: boolean()
  def write_judgment_profile?(run) when is_map(run) do
    Map.get(run, :profile_ref) in @write_judgment_profiles
  end

  def write_judgment_profile?(_run), do: false

  @doc false
  def judgment_protocol_input_for_test(input, run, context, explorations),
    do: judgment_protocol_input(input, run, context, explorations)

  @doc false
  def judgment_prompt_diagnostics_for_test(protocol_input, write_judgment?),
    do: judgment_prompt_diagnostics(protocol_input, write_judgment?)

  defp emit_judgment_prompt_diagnostics(protocol_input, write_judgment?) do
    LogEmit.emit(
      :judgment,
      :prompt_diagnostics,
      :done,
      judgment_prompt_diagnostics(protocol_input, write_judgment?)
    )
  end

  defp judgment_prompt_diagnostics(protocol_input, write_judgment?) do
    request = JudgmentProtocol.request_for_production(protocol_input)
    content = canonical_request_text(request.messages)

    %{
      prompt_chars: String.length(content),
      prompt_tokens: div(String.length(content), 4),
      selected_sections:
        Enum.uniq(protocol_input.rendered_context_sections ++ ["operations", "contracts"]),
      cropped: write_judgment?
    }
  end

  # 诊断只量 canonical block 文本；IR 没有 wire content，不能从 messages.content 读空。
  defp canonical_request_text(messages) do
    Enum.map_join(messages, "", fn message ->
      message
      |> Map.get(:blocks, [])
      |> Projection.content_of()
    end)
  end

  # 业务日志（ADR-0018 观测族）：判断结构落地事实——frame 语义并入判断后，
  # 取代旧 planner.form_frame.done 的 JSONL 覆盖；frame_type/candidate_count 记
  # 解析与兜底之后的最终口径（外部验收据此归组）。
  defp log_judgment_decided(judgment, frame_type, candidate_count) do
    LogEmit.emit(:judgment, :decided, :done, %{
      action: judgment.action,
      capability: judgment.capability,
      frame_type: to_string(frame_type),
      candidate_count: candidate_count,
      reason_code: "judgment_" <> judgment.action
    })
  end

  defp dispatch_judgment(
         %{action: "derive_chapter_mission"} = judgment,
         run,
         sequence,
         input,
         _context,
         snapshot
       ) do
    draft = judgment.chapter_draft
    mission = judgment.mission
    meta = Map.put(judgment.mission_meta, :provider_call_count, judgment.provider_call_count)
    write = ChapterMissionStep.tentative_mission_write(input, run, draft.chapter, mission)

    ChapterMissionStep.mission_success(
      run,
      sequence,
      TurnBinding.turn_id(run, sequence),
      draft.inputs,
      mission,
      meta,
      snapshot,
      write
    )
  end

  defp dispatch_judgment(
         %{action: "derive_planning_mission"} = judgment,
         run,
         sequence,
         input,
         _context,
         snapshot
       ) do
    meta = Map.put(judgment.mission_meta, :provider_call_count, judgment.provider_call_count)
    write = ChapterMissionStep.tentative_planning_mission_write(input, run, judgment.mission)

    ChapterMissionStep.mission_success(
      run,
      sequence,
      TurnBinding.turn_id(run, sequence),
      judgment.planning_draft.inputs,
      judgment.mission,
      meta,
      snapshot,
      write
    )
  end

  defp dispatch_judgment(%{action: action} = judgment, run, sequence, input, context, _snapshot)
       when action in [
              "reply",
              "creative_directions",
              "work_profile_revision",
              "author_content_registration",
              "capability_gap"
            ],
       do: finalize_judgment_reply(judgment, run, sequence, input, context, :completed)

  defp dispatch_judgment(
         %{action: "await_author"} = judgment,
         run,
         sequence,
         input,
         context,
         _snapshot
       ),
       do: finalize_judgment_reply(judgment, run, sequence, input, context, :awaiting_author)

  # 单次模型计划已经在 JudgmentProtocol 校验并闭合，派发只消费该结果。
  # 纯只读步骤在判断循环完成真实读取后回到模型收束；创作步骤仍逐步过执行门。
  defp dispatch_judgment(%{action: "plan"} = judgment, run, sequence, input, _context, snapshot) do
    with {:ok, plan, inline_meta} <- selected_judgment_plan(run, :judgment_plan, judgment) do
      case ExplorationPolicy.inline_plan_steps(plan) do
        steps when is_list(steps) and steps != [] ->
          execute_planned_explorations(judgment, steps, run, sequence, snapshot)

        _ ->
          judgment_switch_payload(
            :judgment_plan,
            judgment,
            input,
            run,
            sequence,
            plan,
            inline_meta
          )
      end
    end
  end

  # Model-selected outline preparation stays inside the existing judgment run.
  defp dispatch_judgment(
         %{action: "execute", capability: "plot_outline"} = judgment,
         run,
         sequence,
         _input,
         _context,
         _snapshot
       ) do
    {:ok,
     %{
       step: judgment_agent_step(run, sequence, "已选择大纲规划材料准备"),
       stage_state: %{planning_goal_version: run.goal.version, planning_mission: nil},
       provider_call_count: judgment.provider_call_count,
       progress_signature: "#{run.run_id}:outline-preparation:goal_v#{run.goal.version}"
     }}
  end

  defp dispatch_judgment(
         %{action: "execute"} = judgment,
         run,
         sequence,
         _input,
         context,
         _snapshot
       ) do
    if judgment.capability in NovelApplication.PendingArtifactWorkflow.capabilities() do
      log_judgment_decided(judgment, :execution_candidate, 0)
      tool = NovelApplication.PendingArtifactWorkflow.execution_tool(judgment, context)

      {:ok,
       %{
         step: judgment_agent_step(run, sequence, "已理解候选处理要求"),
         observations: [
           judgment_observation(
             run,
             sequence,
             judgment_summary(judgment),
             "judgment:#{run.parent_turn_ref}",
             %{stage: :judgment_decided}
           )
         ],
         stage_state: %{pending_artifact_request: judgment, pending_artifact_tool: tool},
         run_patch: %{
           authority_scope:
             Map.put(run.authority_scope, :allowed_tools, Enum.uniq(["judgment", tool]))
         },
         provider_call_count: judgment.provider_call_count,
         progress_signature:
           "#{run.run_id}:pending:#{judgment.pending_artifact_ref || judgment.adopted_content_ref}"
       }}
    else
      {:error, {:unknown_judgment_capability, judgment.capability}}
    end
  end

  defp dispatch_judgment(
         %{action: "submit_candidate", capability: "revise_pending_artifact"} = judgment,
         run,
         sequence,
         input,
         context,
         snapshot
       ) do
    snapshot = AuthoringSession.snapshot(snapshot, judgment.transcript)

    native =
      Map.put(judgment.native_candidate, :provider_call_count, judgment.provider_call_count)

    bound = Map.merge(judgment, %{action: "execute", native_candidate: native})

    input =
      Map.merge(input, %{
        turn_id: TurnBinding.turn_id(run, sequence),
        quality_provider_execution:
          NovelApplication.ProseQualityService.evaluator_execution(input, snapshot)
      })

    case NovelApplication.PendingArtifactWorkflow.run(bound, input, run, context, nil, snapshot) do
      {:ok, result} ->
        {:ok,
         result
         |> Map.update!(:stage_state, fn state ->
           Map.merge(
             state,
             ProseQualityDelivery.feedback_stage(
               result.turn_result,
               native.task,
               run,
               snapshot.stage_state[:quality_feedback]
             )
           )
         end)
         |> Map.merge(%{
           step: judgment_agent_step(run, sequence, "交付正文修订候选"),
           observations:
             NovelApplication.AgentObservationAssembler.from_turn_result(result.turn_result, %{
               run_id: run.run_id,
               step_id: run.current_step_ref || "step_#{run.run_id}_#{sequence}"
             }),
           progress_signature: "#{run.run_id}:candidate:#{judgment.tool_call_id}"
         })}

      {:error, reason, state} ->
        settle_native_revision_failure(judgment, reason, state)
    end
  end

  defp dispatch_judgment(
         %{action: "submit_candidate"} = judgment,
         run,
         sequence,
         input,
         context,
         snapshot
       ) do
    frame = %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame_#{run.run_id}_#{sequence}",
      turn_id: TurnBinding.turn_id(run, sequence),
      workspace_id: run.work_id,
      primary: false,
      frame_type: :execution_candidate,
      source_refs: %{
        author_input_ref: judgment.reply_record.source_input_ref,
        dialogue_context_ref: nil
      },
      dialogue_goal: %{summary: judgment.native_candidate.task.author_goal},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: judgment.native_candidate.task.author_goal},
      evidence_summary: %{agent_run_ref: run.run_id},
      uncertainty: []
    }

    with {:ok, decision} <-
           AgentNextStepDecision.new(
             Map.merge(
               %{
                 decision_id: "and_#{run.run_id}_#{sequence}_candidate",
                 run_ref: run.run_id,
                 sequence: sequence,
                 decision_type: :execute_step,
                 summary: judgment.native_candidate.task.author_goal,
                 target_tool_ref: judgment.capability,
                 write_intent: :tentative,
                 risk_hint: :low
               },
               AgentNextStepDecision.execution_parameters(judgment)
             )
           ),
         {:ok, plan} <-
           NovelApplication.AgenticNextStepPlanner.micro_plan(run, sequence, decision, frame),
         {:ok, ir} <- NovelApplication.AuthoringTranscript.to_request_ir(judgment.transcript) do
      execute_native_candidate(
        judgment,
        run,
        sequence,
        input,
        context,
        snapshot,
        {frame, plan, ir}
      )
    else
      {:error, reason} -> candidate_failure(judgment, reason)
    end
  end

  defp dispatch_judgment(judgment, _run, _sequence, _input, _context, _snapshot),
    do: {:error, {:unknown_judgment_action, judgment.action}}

  defp execute_native_candidate(
         judgment,
         run,
         sequence,
         input,
         context,
         snapshot,
         {frame, plan, ir}
       ) do
    author = TurnInteractionService.author_input(input, run)

    execution_input = %{
      agent_run: run,
      tool_admission: Map.get(snapshot, :tool_admission),
      request_ir: ir,
      quality_provider_execution:
        NovelApplication.ProseQualityService.evaluator_execution(input, snapshot),
      context: context,
      author_input: %{
        text: author.text,
        turn_id: author.turn_id,
        author_goal_text: run.goal.text,
        author_goal_source_ref: Map.get(run.goal, :source_ref)
      },
      source_turn_ref: run.parent_turn_ref,
      chapter_mission: judgment.native_candidate[:chapter_mission],
      planning_mission: judgment.native_candidate[:planning_mission],
      volume_scope: judgment.native_candidate[:volume_scope],
      mission_input_spec: input,
      native_candidate:
        Map.put(judgment.native_candidate, :provider_call_count, judgment.provider_call_count)
    }

    case NovelApplication.TurnExecutionService.execute(
           frame,
           plan,
           fn -> execution_input end,
           gate_context: NovelApplication.ExecutionOrchestrator.gate_context_for_run(run),
           on_decision: fn decision ->
             emit_judgment_stage(
               snapshot,
               :gate_decided,
               "系统已完成候选执行裁决。",
               ["agent_step_regated"],
               %{
                 stage: :orchestrator_decided,
                 decision_ref: decision.decision_id,
                 decision_type: decision.decision_type,
                 first_blocking_gate: decision.first_blocking_gate,
                 gate_order_version: decision.gate_order_version,
                 gate_results: NovelDomain.GateResult.lineage(decision.gate_results)
               }
             )
           end,
           on_admitted: fn decision ->
             emit_judgment_stage(
               snapshot,
               :tool_started,
               "正在校验并组装待审候选。",
               ["#{judgment.capability}_started"],
               %{
                 stage: native_candidate_stage(judgment.capability, :started),
                 tool_name: judgment.capability,
                 plan_ref: plan.plan_id,
                 decision_ref: decision.decision_id
               }
             )
           end
         ) do
      {:result, _context, {turn_result, trace, transcript}} ->
        finish_native_candidate(
          judgment,
          run,
          sequence,
          input,
          snapshot,
          turn_result,
          trace,
          transcript
        )

      {:blocked, decision, _behavior} ->
        NovelApplication.BlockedDecisionTrace.record(
          frame,
          plan,
          decision,
          run,
          Map.get(input, :trace_persister)
        )

        candidate_failure(
          judgment,
          {:agent_step_blocked, judgment.capability, decision.first_blocking_gate}
        )
    end
  end

  defp finish_native_candidate(
         judgment,
         run,
         sequence,
         input,
         snapshot,
         %{tool_result: %{status: :succeeded}} = turn_result,
         trace,
         transcript
       ) do
    refs = Enum.map(turn_result.adoption_state.pending, & &1.artifact_id)

    emit_judgment_stage(
      snapshot,
      :tool_completed,
      "候选已生成，等待作者审阅。",
      ["#{judgment.capability}_completed"],
      %{
        stage: native_candidate_stage(judgment.capability, :completed),
        tool_name: judgment.capability,
        tool_result_ref: turn_result.tool_result.tool_result_id,
        artifact_refs: refs
      }
    )

    turn_result =
      turn_result
      |> scope_judgment_turn_result(input, run)
      |> AgentFinalizer.attach_run_summary(run)

    {:ok,
     %{
       step: judgment_agent_step(run, sequence, "交付待审候选"),
       observations:
         NovelApplication.AgentObservationAssembler.from_turn_result(turn_result, %{
           run_id: run.run_id,
           step_id: run.current_step_ref || "step_#{run.run_id}_#{sequence}"
         }),
       artifact_refs: refs,
       turn_result: turn_result,
       decision_trace: trace,
       stage_state:
         Map.put(
           ProseQualityDelivery.feedback_stage(
             turn_result,
             judgment.native_candidate.task,
             run,
             snapshot.stage_state[:quality_feedback]
           ),
           :judgment_transcript,
           transcript
         ),
       tool_call_count:
         get_in(turn_result, [:trace_summary, :execution_counts, :tool_calls]) || 0,
       provider_call_count:
         get_in(turn_result, [:trace_summary, :execution_counts, :provider_calls]) ||
           judgment.provider_call_count,
       progress_signature: "#{run.run_id}:candidate:#{judgment.tool_call_id}"
     }}
  end

  defp finish_native_candidate(
         judgment,
         run,
         sequence,
         input,
         _snapshot,
         turn_result,
         trace,
         transcript
       ) do
    if TurnExecutionService.material_blocked?(turn_result) do
      await_native_candidate_material(
        judgment,
        run,
        sequence,
        input,
        turn_result,
        trace,
        transcript
      )
    else
      reason =
        {:tool_failed, judgment.capability, get_in(turn_result, [:tool_result, :errors]) || []}

      if transcript do
        AuthoringSession.failure_result(reason, turn_result, transcript)
      else
        candidate_failure(judgment, reason)
      end
    end
  end

  defp await_native_candidate_material(
         judgment,
         run,
         sequence,
         input,
         turn_result,
         trace,
         transcript
       ) do
    reason = turn_result.trace_summary.no_tool_reason

    transcript =
      JudgmentProtocol.reject_candidate_admission(transcript || judgment.transcript, reason)

    turn_result =
      turn_result
      |> scope_judgment_turn_result(input, run)
      |> AgentFinalizer.attach_run_summary(run)

    {:ok, wait} =
      AgentNextStepDecision.new(%{
        decision_id: "and_#{run.run_id}_#{sequence}_material",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :await_author,
        summary: turn_result.assistant_message.text,
        reason_codes: [reason]
      })

    step = judgment_agent_step(run, sequence, "材料资格变化，候选未交付")

    {:ok,
     %{
       step: %{step | status: :skipped, failure_ref: reason},
       observations: [],
       artifact_refs: [],
       turn_result: turn_result,
       decision_trace: trace,
       tool_call_count: 0,
       provider_call_count: judgment.provider_call_count,
       loop_status: :awaiting_author,
       loop_decision: wait,
       stage_state: %{judgment_transcript: transcript},
       progress_signature: "#{run.run_id}:candidate_blocked:#{judgment.tool_call_id}"
     }}
  end

  defp native_candidate_stage("world_building", :started), do: :world_building_started
  defp native_candidate_stage("world_building", :completed), do: :world_building_completed
  defp native_candidate_stage("character_design", :started), do: :character_design_started
  defp native_candidate_stage("character_design", :completed), do: :character_design_completed
  defp native_candidate_stage("character_evolution", :started), do: :character_evolution_started

  defp native_candidate_stage("character_evolution", :completed),
    do: :character_evolution_completed

  defp native_candidate_stage("plot_outline", :started), do: :plot_outline_started
  defp native_candidate_stage("plot_outline", :completed), do: :plot_outline_completed
  defp native_candidate_stage("prose_writing", :started), do: :prose_writing_started
  defp native_candidate_stage("prose_writing", :completed), do: :prose_writing_completed

  # Preflight failures after the model has submitted still close that real call.
  defp settle_native_revision_failure(judgment, reason, state) do
    transcript = Map.get(state, :judgment_transcript, judgment.transcript)

    case NovelApplication.AuthoringTranscript.to_request_ir(transcript) do
      {:ok, ir} ->
        if match?({:ok, [_ | _]}, NovelCommon.RequestIR.pending_call_ids(ir)),
          do: candidate_failure(%{judgment | transcript: transcript}, reason),
          else: {:error, reason, state}

      _ ->
        candidate_failure(judgment, reason)
    end
  end

  defp candidate_failure(judgment, reason) do
    transcript = JudgmentProtocol.reject_candidate_admission(judgment.transcript, reason)

    {:error, reason,
     %{judgment_transcript: transcript, provider_call_count: judgment.provider_call_count}}
  end

  defp pending_artifact_next_step(run, sequence, provider, input, state) do
    with {:ok, decision} <-
           judgment_mech_decision(run, sequence, state.pending_artifact_tool, "处理已绑定的候选。", [
             "pending_artifact_operation"
           ]) do
      {:execute, pending_artifact_step(provider, input, state), decision,
       %{provider_call_count: 0, suppress_plan_event: true}}
    end
  end

  defp pending_artifact_step(provider, input, state) do
    fn run, seq, snapshot ->
      execution =
        provider
        |> Execution.with_purpose(:revision)
        |> NovelApplication.ProviderActivityProjector.with_stage_sink(snapshot)

      with {:ok, result} <-
             NovelApplication.PendingArtifactWorkflow.run(
               state.pending_artifact_request,
               Map.put(
                 input,
                 :quality_provider_execution,
                 NovelApplication.ProseQualityService.evaluator_execution(input, snapshot)
               ),
               run,
               judgment_context(state),
               execution,
               snapshot
             ) do
        stage_state =
          Map.merge(Map.get(result, :stage_state) || %{}, %{
            pending_artifact_request: nil,
            pending_artifact_tool: nil,
            judgment_settled: "completed"
          })

        {:ok,
         result
         |> Map.put(:stage_state, stage_state)
         |> Map.merge(%{
           step: judgment_agent_step(run, seq, "候选处理完成"),
           observations: [
             judgment_observation(run, seq, "候选处理结果已返回。", result.turn_result.turn_id, %{
               operation: state.pending_artifact_request.capability
             })
           ],
           progress_signature: "#{run.run_id}:pending:completed"
         })}
      end
    end
  end

  # reply / await_author 终结：判断结构机械转换 DialogueFrame（frame 语义并入判断①），
  # Trace / TurnResultBuilder 保持同源；结果与 trace 由运行时同事务提交，正文来自同一有效响应。
  defp finalize_judgment_reply(judgment, run, sequence, input, context, settle) do
    turn_id =
      cond do
        judgment.action == "await_author" ->
          NovelApplication.AuthorQuestion.turn_id(run, judgment)

        ProseRevisionService.action?(run) ->
          TurnBinding.turn_id(run, sequence)

        true ->
          TurnInteractionService.input_ref(run)
      end

    ws_id = map_get(input, :workspace_id) || run.workspace_id
    frame = judgment_frame(judgment, turn_id, ws_id, context)
    candidates = judgment_candidates(judgment, frame.frame_id)
    log_judgment_decided(judgment, frame.frame_type, length(candidates))

    reply_decision = form_r_decision(judgment, turn_id, frame.frame_id)

    {trace, trace_summary} =
      TraceWriter.record(frame, %{turn_id: turn_id}, context, decision: reply_decision)

    reply_decision =
      if reply_decision, do: Map.put(reply_decision, :decision_trace_ref, trace.trace_id)

    turn_result =
      frame
      |> TurnResultBuilder.build(trace_summary, candidates, reply_decision)
      |> scope_judgment_turn_result(input, run)
      |> AgentFinalizer.attach_run_summary(run)
      |> Map.put(
        :outcome,
        if(judgment.action == "capability_gap", do: "goal_unfulfilled", else: judgment.action)
      )
      |> maybe_attach_question(judgment, run)

    with {:ok, turn_result} <-
           maybe_attach_author_content(turn_result, judgment, input, run, context),
         {:ok, turn_result} <- maybe_attach_work_profile_revision(turn_result, judgment) do
      {:ok,
       %{
         step: judgment_agent_step(run, sequence, "判断并生成本轮回应"),
         observations: [
           judgment_observation(run, sequence, judgment.narrative, "judgment:#{turn_id}", %{
             stage: :judgment_decided,
             action: judgment.action
           })
         ],
         turn_result: turn_result,
         decision_trace: trace,
         stage_state: %{judgment_settled: settle_state(settle)},
         provider_call_count: judgment.provider_call_count,
         progress_signature: "#{run.run_id}:judgment:#{turn_id}"
       }}
    end
  end

  # B43 CP2：Form R 各出口 -> 统一裁决（按真实行为映射，不伪报 reply_only）。
  defp form_r_decision(%{action: "reply"}, turn_id, frame_ref),
    do: OrchestratorDecision.reply_only(turn_id, frame_ref)

  defp form_r_decision(%{action: "author_content_registration"}, turn_id, frame_ref),
    do:
      OrchestratorDecision.reply_only(turn_id, frame_ref, [
        "author_content_registration_pending_adoption"
      ])

  defp form_r_decision(%{action: "creative_directions"}, turn_id, frame_ref),
    do: OrchestratorDecision.exploration(turn_id, frame_ref)

  defp form_r_decision(%{action: "work_profile_revision"}, turn_id, frame_ref),
    do: OrchestratorDecision.exploration(turn_id, frame_ref)

  defp form_r_decision(%{action: "capability_gap", narrative: narrative}, turn_id, frame_ref),
    do:
      OrchestratorDecision.capability_gap(turn_id, frame_ref, [
        "capability_gap_unfulfilled",
        capability_gap_reason(narrative)
      ])

  defp form_r_decision(%{action: "await_author"}, turn_id, frame_ref),
    do:
      OrchestratorDecision.require_clarification(turn_id, frame_ref, %{
        action_type: "answer_author_question"
      })

  defp form_r_decision(_judgment, turn_id, frame_ref),
    do: OrchestratorDecision.reply_only(turn_id, frame_ref, ["unclassified_form_r"])

  defp capability_gap_reason(narrative) when is_binary(narrative),
    do: String.slice(narrative, 0, 120)

  defp capability_gap_reason(_), do: "capability_gap"

  defp maybe_attach_question(result, %{action: "await_author"} = judgment, run),
    do: NovelApplication.AuthorQuestion.attach(result, judgment, run)

  defp maybe_attach_question(result, _, _), do: result

  defp settle_state(:completed), do: "completed"
  defp settle_state(:awaiting_author), do: "awaiting_author"

  # 接收时绑定的真实来源，在物化前与当前输入或同作品/会话的持久作者原字节对账。
  # 本步只生成待采纳候选；原文登记不会直接写入作品档案。
  defp maybe_attach_author_content(turn_result, judgment, input, run, context) do
    if judgment.action == "author_content_registration" do
      binding = judgment[:author_content_source]
      author_input = TurnInteractionService.author_input(input, run)
      {actual_ref, actual_text} = author_source_bytes(binding, author_input, run)

      with {:ok, source_ref, text} <-
             AuthorContentRegistration.source_text(binding, actual_ref, actual_text) do
        attach_author_source(turn_result, context, source_ref, text)
      end
    else
      {:ok, turn_result}
    end
  end

  defp author_source_bytes(%{ref: ref}, %{turn_id: ref, text: text}, _run), do: {ref, text}

  defp author_source_bytes(%{ref: ref}, _author_input, run) do
    case NovelPersistence.WorkSessionRepo.user_entry(run.work_id, run.session_id, ref) do
      %{turn_id: ^ref, role: "user", content: content} -> {ref, content["text"]}
      _ -> {nil, nil}
    end
  end

  defp author_source_bytes(_binding, _author_input, _run), do: {nil, nil}

  defp attach_author_source(turn_result, context, source_ref, text) do
    turn_result =
      Map.update!(
        turn_result,
        :trace_summary,
        &Map.put(&1, :registration_source_ref, "author_input:#{source_ref}")
      )

    if AuthorContentRegistration.materialized_source?(context, source_ref) do
      {:ok, turn_result}
    else
      with {:ok, artifact_set} <-
             NovelApplication.ArtifactAssembler.assemble_author_content(
               turn_result.turn_id,
               text,
               source_ref
             ) do
        LogEmit.emit(:judgment, :author_content_materialized, :done, %{
          artifact_set_id: artifact_set.artifact_set_id,
          artifact_type: to_string(artifact_set.artifact_type)
        })

        {:ok, TurnResultBuilder.attach_author_artifact(turn_result, artifact_set)}
      end
    end
  end

  defp maybe_attach_work_profile_revision(
         turn_result,
         %{action: "work_profile_revision"} = judgment
       ) do
    revision = judgment.profile_revision || %{}

    with %{} = revision <- revision,
         {:ok, artifact_set} <- work_profile_revision_artifact(turn_result, judgment, revision) do
      LogEmit.emit(:judgment, :work_profile_revision_proposed, :done, %{
        field: revision.field,
        value: revision.value
      })

      {:ok, TurnResultBuilder.attach_author_artifact(turn_result, artifact_set)}
    else
      {:error, _reason} = error -> error
      _ -> {:error, :invalid_work_profile_revision}
    end
  end

  defp maybe_attach_work_profile_revision(turn_result, _judgment), do: {:ok, turn_result}

  defp work_profile_revision_artifact(turn_result, judgment, revision) do
    field = to_string(revision.field)
    value = revision.value
    title = to_string(revision.title)
    body = to_string(revision.body)

    if title == "" or body == "" do
      {:error, :invalid_work_profile_revision}
    else
      item_id = "ai_#{turn_result.turn_id}_#{field}"

      provider_call_ref =
        get_in(judgment, [:reply_record, :provider_call_ref]) ||
          "judgment_tool:#{judgment.tool_call_id}"

      {:ok,
       %TentativeArtifactSet{
         artifact_set_id:
           "as_wpr_" <>
             (:crypto.hash(
                :sha256,
                :erlang.term_to_binary({turn_result.turn_id, field, value, title, body})
              )
              |> Base.encode16(case: :lower)),
         artifact_type: :work_skeleton_suggestion,
         items: [
           %{
             item_id: item_id,
             title: title,
             body: body,
             rationale: judgment.narrative,
             skeleton_field: field,
             skeleton_value: value,
             provider_call_ref: provider_call_ref
           }
         ],
         source_turn_ref: turn_result.turn_id,
         source_tool_result_ref:
           "judgment_tool:#{judgment.tool_call_id || "work_profile_revision"}"
       }}
    end
  end

  # 一次模型响应的独立读取组共用真实原子预算准入，逐项按原 call_id 返回观察。
  # 一项读取亦走此路径；读失败保留失败观察，不把其它实际读取抹掉。
  defp judgment_explore_result(judgment, run, sequence, snapshot, explorations) do
    actions =
      Enum.map(judgment.explore_requests, fn request ->
        %{ref: "explore:#{request.tool_call_id}", tool_name: request.tool}
      end)

    case NovelApplication.AgentRunBudget.admit_tools(snapshot, actions) do
      :ok ->
        execute_judgment_explorations(judgment, run, sequence, snapshot, explorations)

      {:error, reason} ->
        transcript = JudgmentProtocol.reject_exploration_admission(judgment.transcript, reason)
        {:error, reason, %{judgment_transcript: transcript}}
    end
  end

  defp execute_judgment_explorations(judgment, run, sequence, snapshot, explorations) do
    log_judgment_decided(judgment, "judgment_explore", 0)

    reads =
      judgment.explore_requests
      |> Enum.with_index(1)
      |> Enum.map(fn {request, index} ->
        observation = run_inline_exploration(run.work_id, run, request.tool, request.query)

        exploration_observation(
          run,
          sequence,
          snapshot,
          observation,
          "explore:#{request.tool_call_id}",
          "judgment_#{index}"
        )
      end)

    {agent_observations, observations} = Enum.unzip(reads)
    explorations = explorations ++ observations
    budget_after = ExplorationPolicy.budget(run, explorations, length(observations))

    transcript =
      judgment.explore_requests
      |> Enum.zip(observations)
      |> Enum.with_index(1)
      |> Enum.reduce(judgment.transcript, fn {{request, observation}, index}, transcript ->
        hint =
          if index == length(observations),
            do: continue_hint(explorations, budget_after),
            else: ""

        observation =
          observation
          |> Map.put(:continue_hint, hint)
          |> Map.put(:retryable, false)
          |> Map.put(:budget_after, %{exploration: budget_after})

        JudgmentProtocol.observation_transcript(transcript, request, observation)
      end)

    activity = Enum.map_join(observations, "；", &ExplorationService.activity_summary/1)

    {:ok,
     %{
       step: judgment_agent_step(run, sequence, activity),
       observations: agent_observations,
       stage_state: %{
         judgment_explorations: explorations,
         judgment_transcript: transcript
       },
       provider_call_count: judgment.provider_call_count,
       progress_signature: Enum.map(observations, &ExplorationPolicy.progress_signature(run, &1))
     }}
  end

  defp native_observations_option(state) do
    case map_get(state, :judgment_transcript) do
      nil -> []
      transcript -> [native_observations: true, transcript: transcript]
    end
  end

  # B24 §1.1(c)：observation 元数据进 developer payload（chapter_ref 供验收独立核对
  # ref 寻址；作者可见文本只用 activity_summary）。nil 值不写入——wire 的
  # author-safe payload 会把 atom（含 nil）字符串化，保留 null 会被误读。
  # B28 T4 R10：outcome/facts 结构化分类随观察进 payload，供 no_progress 终止
  # 澄清机械派生（作者面不渲染本段）。
  defp exploration_event_payload(tool, query, observation) do
    metadata = ExplorationService.observation_metadata(observation)

    base =
      %{
        stage: :exploration_observed,
        tool: tool,
        query: query,
        refs: observation.refs,
        summary: observation.summary
      }
      |> Map.merge(metadata)

    [:chapter_ref, :chapter_seq, :next_offset, :prose_total_chars, :prose_range]
    |> Enum.reduce(base, fn key, acc ->
      case Map.get(observation, key) do
        nil -> acc
        value -> Map.put(acc, key, value)
      end
    end)
  end

  defp judgment_switch_payload(profile, judgment, input, run, sequence, target_plan, inline_meta) do
    selection = judgment_selection(judgment, profile)

    {:ok,
     %{
       step: judgment_agent_step(run, sequence, "判断进入#{selection.profile_ref}"),
       observations: [
         judgment_observation(
           run,
           sequence,
           judgment_summary(judgment),
           "profile:#{selection.profile_ref}",
           %{
             stage: :judgment_decided,
             action: judgment.action,
             profile_ref: selection.profile_ref
           }
         )
       ],
       stage_state: %{
         routed_profile: Atom.to_string(profile),
         inline_plan_meta: inline_meta,
         routed_profile_ref: selection.profile_ref,
         profile_selection: selection
       },
       run_patch: %{
         profile_ref: selection.profile_ref,
         authority_scope: authority_scope(profile, Map.put(input, :profile_selection, selection)),
         plan: target_plan,
         plan_ref: plan_id(target_plan),
         plan_version: plan_version(target_plan),
         budget_profile: profile
       },
       provider_call_count: judgment.provider_call_count,
       progress_signature: "#{run.run_id}:judgment_switch:#{selection.profile_ref}"
     }}
  end

  defp selected_judgment_plan(_run, :judgment_plan, %{plan_result: %{plan: plan, meta: meta}}),
    do: {:ok, plan, meta}

  defp selected_judgment_plan(_run, :judgment_plan, _judgment),
    do: {:error, :validated_plan_required}

  defp judgment_selection(judgment, profile) do
    %{
      profile_ref: profile_ref(profile),
      source: "judgment_loop",
      reason_codes: ["model_profile_selected", "judgment_" <> judgment.action],
      matched_terms: [],
      summary: judgment_summary(judgment),
      confidence: 1.0
    }
  end

  # 判断结构 → DialogueFrame 机械转换（非预制创作决策：全部字段来自模型判断输出）。
  defp judgment_frame(judgment, turn_id, ws_id, %DialogueContext{} = context) do
    frame_type = reply_frame_type(judgment.frame_type)

    context_ref = "context:#{context.work_id}"

    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id:
        "frame_" <>
          NovelApplication.AuthorQuestion.hash(
            {turn_id, judgment.narrative_source.provider_call_ref}
          ),
      turn_id: turn_id,
      workspace_id: ws_id,
      primary: true,
      frame_type: frame_type,
      source_refs: %{
        author_input_ref: "author_input:#{judgment.reply_record.source_input_ref || turn_id}",
        dialogue_context_ref: context_ref
      },
      dialogue_goal: %{summary: judgment.dialogue_goal || judgment.author_input},
      tool_need: %{
        needs_tool: false,
        reason_code:
          if(judgment.action == "reply",
            do: :no_tool_requested,
            else: reply_reason_code(frame_type)
          )
      },
      execution_readiness: :not_applicable,
      author_visible_draft: %{message: judgment.narrative},
      evidence_summary: %{
        action: judgment.action,
        frame_origin:
          if(judgment.action == "reply", do: "application_display_default", else: "model_tool"),
        goal_origin: if(judgment.dialogue_goal, do: "model_tool", else: "author_input"),
        model_interpretation_status: judgment.model_interpretation_status,
        model_interpretation:
          if(judgment.action == "reply", do: nil, else: %{goal: judgment.dialogue_goal}),
        reply_record: judgment.reply_record
      },
      uncertainty: []
    }
  end

  defp reply_frame_type("execution_candidate"), do: :execution_candidate
  defp reply_frame_type("creative_exploration"), do: :creative_exploration
  defp reply_frame_type("question_answer"), do: :question_answer
  defp reply_frame_type("meta_discussion"), do: :meta_discussion
  defp reply_frame_type("capability_gap"), do: :capability_gap
  defp reply_frame_type(_), do: :casual_reply

  defp reply_reason_code(:creative_exploration), do: :exploratory_only
  defp reply_reason_code(:meta_discussion), do: :user_requested_discussion

  # Q3b：缺口轮目标明确、只是无能力承接——不属「目标不明」，语义精确单列。
  defp reply_reason_code(:capability_gap), do: :capability_gap
  defp reply_reason_code(_), do: :no_tool_needed

  # 候选随判断结构携带（S2 保全）：字节绑定 provider tool arguments（I1/I3 语义不变）。
  # 判定探索但有效候选为空（坏结构/空标题）→ 应用兜底候选（与 frame 路径同一份，
  # Planner.fallback_candidates——S2 韧性语义平移）。
  defp judgment_candidates(%{candidate_directions: directions}, frame_id) do
    candidates =
      directions
      |> Enum.with_index()
      |> Enum.map(fn {c, index} ->
        %CandidateDirection{
          direction_id: "dir_" <> NovelApplication.AuthorQuestion.hash({frame_id, index}),
          title: map_get(c, :title),
          pitch: map_get(c, :pitch),
          tone_tags: map_get(c, :tone_tags) || [],
          source_frame_ref: frame_id,
          risk_hint: :low,
          adoption_status: :not_adopted
        }
      end)
      |> Enum.filter(&(&1.title != "" and &1.pitch != ""))

    candidates
  end

  defp scope_judgment_turn_result(turn_result, input, run) do
    turn_result
    |> Map.put_new(:workspace_id, map_get(input, :workspace_id) || run.workspace_id)
    |> Map.put_new(:work_id, run.work_id)
    |> Map.put_new(:session_id, map_get(input, :session_id) || run.session_id)
  end

  @doc "判断阶段必要的身份、状态与可操作坐标；作品正文与目录由实际探索提供。"
  def judgment_scope(%DialogueContext{} = context, opts \\ []) do
    write? = Keyword.get(opts, :write_judgment?, false)
    facts = put_scope_fact(%{}, :work, supplied_work(context))

    coverage = %{
      work: %{status: scope_source_status(context, :work)},
      chapter_statistics: %{status: chapter_statistics_status(context, facts)},
      chapters: %{status: "not_read"},
      characters: %{status: "not_read"},
      chapter_prose: %{status: "not_read"},
      behavior: %{
        status: if(write?, do: "not_read", else: scope_source_status(context, :behavior))
      },
      interaction: %{
        status: if(write?, do: "not_read", else: scope_source_status(context, :interaction))
      }
    }

    derived =
      if write? do
        %{}
      else
        %{provenance: "application", derived: true}
        |> put_scope_fact(
          :open_behavior_summary,
          if(source_read?(context, :behavior), do: context.open_behavior_summary)
        )
        |> put_scope_fact(
          :interaction_state,
          if(source_read?(context, :interaction),
            do:
              TurnInteractionService.context_payload(
                context.interaction_state,
                Keyword.get(opts, :source_input_ref)
              )
          )
        )
      end

    %{
      work_id: context.work_id,
      facts: facts,
      context: derived,
      coverage: coverage,
      omissions: scope_omissions(context, write?)
    }
  end

  defp supplied_work(context) do
    if source_read?(context, :work) and is_map(context.current_work_snapshot) do
      snapshot = context.current_work_snapshot

      %{ref: "work:#{context.work_id}", work_id: context.work_id}
      |> put_scope_fact(:title, map_get(snapshot, :title))
      |> put_scope_fact(:version, map_get(snapshot, :revision))
      |> put_scope_fact(:chapter_statistics, supplied_chapter_statistics(context))
    end
  end

  defp supplied_chapter_statistics(
         %DialogueContext{
           work_id: work_id,
           reading_audit: %{work_id: audit_work_id, audit: audit}
         } = context
       )
       when work_id == audit_work_id do
    if scope_source_status(context, :work) == "complete" and
         scope_source_status(context, :chapters) == "complete" do
      %{
        structure_chapter_count: audit.chapter_count,
        written_chapter_count: audit.chapter_count - audit.empty_chapter_count,
        empty_chapter_count: audit.empty_chapter_count,
        total_effective_word_count: audit.total_word_count,
        word_count_basis: ProseWordCount.counting_basis()
      }
    end
  end

  defp supplied_chapter_statistics(_context), do: nil

  defp chapter_statistics_status(context, facts) do
    case {get_in(facts, [:work, :chapter_statistics]), scope_source_status(context, :chapters)} do
      {%{}, _status} -> "complete"
      {nil, "complete"} -> "not_read"
      {nil, status} -> status
    end
  end

  defp put_scope_fact(map, _key, nil), do: map
  defp put_scope_fact(map, key, value), do: Map.put(map, key, value)

  defp source_read?(context, key),
    do: scope_source_status(context, key) in ["complete", "partial"]

  defp scope_source_status(context, key) do
    value = Map.get(context.source_status, key) || Map.get(context.source_status, to_string(key))

    case value do
      value when value in [:ok, :empty, "ok", "empty"] -> "complete"
      value when value in [:partial, "partial"] -> "partial"
      value when value in [:unavailable, "unavailable"] -> "unavailable"
      value when value in [:stale, "stale"] -> "stale"
      _ -> "not_read"
    end
  end

  defp scope_omissions(context, write?) do
    supplied_sources = if write?, do: ["work"], else: ["work", "behavior", "interaction"]

    notes =
      context.omission_notes
      |> Enum.filter(&(&1.source in supplied_sources))
      |> Enum.map(&Map.from_struct/1)

    profile = if write?, do: [%{source: "interaction", reason: "profile_not_supplied"}], else: []
    notes ++ profile
  end

  defp emit_judgment_decided(snapshot, judgment) do
    emit_judgment_stage(
      snapshot,
      :judgment_decided,
      judgment_summary(judgment),
      ["judgment_decided", "judgment_" <> judgment.action],
      %{
        stage: :judgment_decided,
        action: judgment.action,
        capability: judgment.capability,
        candidate_count: length(judgment.candidate_directions),
        model_interpretation_status: judgment.model_interpretation_status,
        author_narrative: judgment.narrative,
        author_narrative_source: judgment.narrative_source
      },
      judgment_event_visibility(judgment)
    )
  end

  # 机械摘要只记录真实判定事件，不替模型补写作者说明或伪造来源。
  defp judgment_summary(%{action: "submit_candidate"}), do: "已提出候选，等待系统校验。"
  defp judgment_summary(%{action: "execute", narrative: nil}), do: "已形成执行判断。"
  defp judgment_summary(%{narrative: narrative}), do: narrative

  defp judgment_event_visibility(%{narrative_source: source}) do
    if AgentNarrativeSource.provider_output_source?(source), do: :author, else: :developer
  end

  defp emit_judgment_stage(snapshot, type, summary, reason_codes, payload, visibility \\ :author) do
    case Map.get(snapshot, :stage_sink) do
      sink when is_function(sink, 1) ->
        sink.(%{
          event_type: type,
          visibility: visibility,
          summary: summary,
          reason_codes: reason_codes,
          refs: [],
          payload: payload
        })

        :ok

      _ ->
        :ok
    end
  end

  defp judgment_mech_decision(run, sequence, target, summary, reason_codes) do
    AgentNextStepDecision.new(%{
      decision_id: "and_#{run.run_id}_#{sequence}",
      run_ref: run.run_id,
      sequence: sequence,
      decision_type: :execute_step,
      summary: summary,
      target_tool_ref: target,
      write_intent: :none,
      risk_hint: :low,
      reason_codes: reason_codes,
      observation_refs: [],
      confidence: 1.0
    })
  end

  defp judgment_agent_step(run, sequence, goal) do
    slug =
      goal
      |> String.downcase()
      |> String.replace(~r/[^a-z0-9一-龥]+/u, "_")
      |> String.trim("_")

    {:ok, step} =
      AgentStep.new(%{
        step_id: run.current_step_ref || "step_#{run.run_id}_#{sequence}",
        run_ref: run.run_id,
        sequence: sequence,
        goal: goal,
        status: :completed,
        observation_refs: [],
        state_snapshot_ref:
          Enum.join(
            ["agent_snapshot", run.work_id, run.session_id, run.run_id, "step", sequence],
            ":"
          ),
        idempotency_key:
          "#{run.run_id}:#{sequence}:judgment_loop:#{slug}:goal_v#{run.goal.version}"
      })

    step
  end

  # 直接探索与计划内联共用：一次真实读取只产生一个既有 AgentObservation，
  # 请求身份由同一观察 ID 派生（不从展示文案推断）；查询属性取自 observation。
  defp exploration_observation(
         run,
         sequence,
         snapshot,
         observation,
         source_ref,
         suffix
       ) do
    agent_observation =
      judgment_observation(
        run,
        sequence,
        observation.summary,
        source_ref,
        Map.merge(
          %{stage: :exploration_observed},
          ExplorationService.observation_metadata(observation)
        ),
        suffix
      )

    observation =
      Map.put(observation, :observation_ref, "observation:#{agent_observation.observation_id}")

    emit_judgment_stage(
      snapshot,
      :exploration_observed,
      ExplorationService.activity_summary(observation),
      ["exploration_observed", observation.tool],
      exploration_event_payload(observation.tool, observation.query, observation)
    )

    {agent_observation, observation}
  end

  defp judgment_observation(run, sequence, summary, source_ref, payload, suffix \\ "judgment") do
    observation_id = "obs_#{run.run_id}_#{sequence}_#{suffix}"

    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: observation_id,
        run_ref: run.run_id,
        step_ref: run.current_step_ref || "step_#{run.run_id}_#{sequence}",
        observation_type: :custom,
        source_ref: source_ref,
        summary: summary,
        structured_payload: payload,
        evidence_refs: [source_ref],
        confidence: 1.0
      })

    observation
  end

  defp routed_profile(snapshot) when is_map(snapshot) do
    snapshot
    |> Map.get(:stage_state, %{})
    |> case do
      stage_state when is_map(stage_state) ->
        Map.get(stage_state, :routed_profile) || Map.get(stage_state, "routed_profile")

      _ ->
        nil
    end
    |> profile_atom()
  end

  defp routed_profile(_snapshot), do: nil

  defp profile_for_ref(@character_profile_ref), do: {:ok, :character_design_with_context}
  defp profile_for_ref(@prose_profile_ref), do: {:ok, :prose_drafting_with_quality}
  defp profile_for_ref(@judgment_plan_profile_ref), do: {:ok, :judgment_plan}
  defp profile_for_ref(@plot_outline_profile_ref), do: {:ok, :plot_outline_with_context}

  defp profile_for_ref(@character_evolution_profile_ref),
    do: {:ok, :character_evolution_with_context}

  defp profile_for_ref(@world_building_profile_ref), do: {:ok, :world_building_with_context}
  defp profile_for_ref(value), do: {:error, {:unknown_profile_ref, value}}

  defp profile_atom(value) when is_atom(value) do
    if value in routable_profiles(), do: value, else: nil
  end

  defp profile_atom(value) when is_binary(value) do
    value
    |> String.trim()
    |> profile_atom_from_string()
  end

  defp profile_atom(_value), do: nil

  defp profile_atom_from_string(value) do
    Map.get(profile_atom_lookup(), value) || profile_atom_from_ref(value)
  end

  defp profile_atom_from_ref(value) do
    case profile_for_ref(value) do
      {:ok, profile} -> profile
      _ -> nil
    end
  end

  defp profile_atom_lookup do
    %{
      "judgment_plan" => :judgment_plan,
      "character_design_with_context" => :character_design_with_context,
      "prose_drafting_with_quality" => :prose_drafting_with_quality,
      "plot_outline_with_context" => :plot_outline_with_context,
      "character_evolution_with_context" => :character_evolution_with_context,
      "world_building_with_context" => :world_building_with_context
    }
  end

  defp routable_profiles do
    [
      :judgment_plan,
      :character_design_with_context,
      :prose_drafting_with_quality,
      :plot_outline_with_context,
      :character_evolution_with_context,
      :world_building_with_context
    ]
  end

  defp prose_drafting_next_step_planner(context, context_fetcher, provider_execution, input) do
    ProseDraftingWithQuality.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      context: context,
      context_fetcher:
        context_fetcher_or_default(map_get(input, :context_fetcher) || context_fetcher),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution),
      quality_provider_execution: map_get(input, :quality_provider_execution),
      trace_persister: map_get(input, :trace_persister),
      memory_recorder: map_get(input, :memory_recorder),
      chapter_prose_reader: map_get(input, :chapter_prose_reader),
      chapter_index_reader: map_get(input, :chapter_index_reader),
      chapter_summary_reader: map_get(input, :chapter_summary_reader),
      character_reader: map_get(input, :character_reader),
      assumption_reader: map_get(input, :assumption_reader),
      # WR01/WR01b：写前推理的账面/进度读端口与暂定使命写端口（测试可注入，生产走 persistence）。
      ledger_reader: map_get(input, :ledger_reader),
      written_progress_reader: map_get(input, :written_progress_reader),
      chapter_mission_writer: map_get(input, :chapter_mission_writer)
    })
  end

  defp agent_next_step_planner(
         :profile_routing,
         text,
         context,
         context_fetcher,
         provider_execution,
         input
       ) do
    fn run, sequence, snapshot ->
      case routed_profile(snapshot) do
        nil ->
          judgment_loop_next_step(run, sequence, snapshot, provider_execution, input)

        routed_profile ->
          run_selected_profile_planner(
            routed_profile,
            run,
            sequence,
            snapshot,
            {text, context, context_fetcher, provider_execution, input}
          )
      end
    end
  end

  defp agent_next_step_planner(
         :character_design_with_context,
         _text,
         context,
         _context_fetcher,
         provider_execution,
         input
       ) do
    CharacterDesignWithContext.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      trace_persister: map_get(input, :trace_persister),
      context: context,
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution),
      character_reader: map_get(input, :character_reader),
      assumption_reader: map_get(input, :assumption_reader)
    })
  end

  defp agent_next_step_planner(
         :prose_drafting_with_quality,
         _text,
         context,
         context_fetcher,
         provider_execution,
         input
       ) do
    prose_drafting_next_step_planner(context, context_fetcher, provider_execution, input)
  end

  defp agent_next_step_planner(
         :judgment_plan,
         _text,
         context,
         context_fetcher,
         provider_execution,
         input
       ) do
    JudgmentPlan.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      trace_persister: map_get(input, :trace_persister),
      context: context,
      context_fetcher:
        context_fetcher_or_default(map_get(input, :context_fetcher) || context_fetcher),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution),
      quality_provider_execution: map_get(input, :quality_provider_execution),
      chapter_prose_reader: map_get(input, :chapter_prose_reader),
      chapter_index_reader: map_get(input, :chapter_index_reader),
      chapter_summary_reader: map_get(input, :chapter_summary_reader),
      character_reader: map_get(input, :character_reader),
      assumption_reader: map_get(input, :assumption_reader),
      # B11A CP3：开新卷动作的机械规划范围（judgment 阶段透传，plot_outline 步消费）。
      volume_scope: map_get(input, :volume_scope)
    })
  end

  defp agent_next_step_planner(
         :plot_outline_with_context,
         _text,
         context,
         context_fetcher,
         provider_execution,
         input
       ) do
    PlotOutlineWithContext.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      trace_persister: map_get(input, :trace_persister),
      context: context,
      context_fetcher:
        context_fetcher_or_default(map_get(input, :context_fetcher) || context_fetcher),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution),
      chapter_prose_reader: map_get(input, :chapter_prose_reader),
      chapter_summary_reader: map_get(input, :chapter_summary_reader),
      character_reader: map_get(input, :character_reader),
      assumption_reader: map_get(input, :assumption_reader),
      # B11A CP3：开新卷动作的机械规划范围（scope-aware prompt/分卷指令）。
      volume_scope: map_get(input, :volume_scope),
      # WR02：规划前推理的账面/进度读端口（测试可注入）。
      ledger_reader: map_get(input, :ledger_reader),
      written_progress_reader: map_get(input, :written_progress_reader),
      # CA04 G2：规划带作品事实/风格。
      memory_reader: map_get(input, :memory_reader),
      # WR01c：规划使命的作者版读端口与暂定写端口（测试可注入）。
      planning_mission_reader: map_get(input, :planning_mission_reader),
      planning_mission_writer: map_get(input, :planning_mission_writer)
    })
  end

  defp agent_next_step_planner(
         :character_evolution_with_context,
         _text,
         context,
         context_fetcher,
         provider_execution,
         input
       ) do
    CharacterEvolutionWithContext.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      trace_persister: map_get(input, :trace_persister),
      context: context,
      context_fetcher:
        context_fetcher_or_default(map_get(input, :context_fetcher) || context_fetcher),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution),
      chapter_prose_reader: map_get(input, :chapter_prose_reader),
      chapter_summary_reader: map_get(input, :chapter_summary_reader),
      character_reader: map_get(input, :character_reader),
      assumption_reader: map_get(input, :assumption_reader)
    })
  end

  defp agent_next_step_planner(
         :world_building_with_context,
         _text,
         context,
         context_fetcher,
         provider_execution,
         input
       ) do
    WorldBuildingWithContext.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      trace_persister: map_get(input, :trace_persister),
      context: context,
      context_fetcher:
        context_fetcher_or_default(map_get(input, :context_fetcher) || context_fetcher),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution),
      chapter_prose_reader: map_get(input, :chapter_prose_reader),
      chapter_summary_reader: map_get(input, :chapter_summary_reader),
      character_reader: map_get(input, :character_reader),
      assumption_reader: map_get(input, :assumption_reader)
    })
  end

  defp agent_next_step_planner(
         :tool_confirmation,
         _text,
         _context,
         _context_fetcher,
         provider_execution,
         input
       ) do
    ToolConfirmation.next_step_planner(%{
      source_turn_result: map_get(input, :source_turn_result),
      action_input: map_get(input, :action_input),
      author_message: map_get(input, :author_message),
      behavior_ref: map_get(input, :behavior_ref),
      receipt_id: map_get(input, :receipt_id),
      context_fetcher: map_get(input, :context_fetcher),
      provider_execution: provider_execution
    })
  end

  defp agent_next_step_planner(
         :ledger_reconciliation,
         _text,
         _context,
         _context_fetcher,
         provider_execution,
         input
       ) do
    LedgerReconciliation.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      reconcile_fn: map_get(input, :reconcile_fn),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution)
    })
  end

  defp agent_next_step_planner(
         :fact_inventory,
         _text,
         _context,
         _context_fetcher,
         provider_execution,
         input
       ) do
    FactInventory.next_step_planner(%{
      author_input: Map.take(input, [:text, :interaction_store]),
      material_reader: map_get(input, :material_reader),
      skeleton_reader: map_get(input, :skeleton_reader),
      assumption_writer: map_get(input, :assumption_writer),
      provider_execution: provider_execution,
      planner_provider_execution: map_get(input, :planner_provider_execution)
    })
  end

  defp agent_next_step_planner(
         _profile,
         _text,
         _context,
         _context_fetcher,
         _provider_execution,
         _input
       ),
       do: nil

  defp run_selected_profile_planner(
         routed_profile,
         run,
         sequence,
         snapshot,
         {text, context, context_fetcher, provider_execution, input}
       ) do
    planner =
      agent_next_step_planner(
        routed_profile,
        text,
        context,
        context_fetcher,
        provider_execution,
        input
      )

    if is_function(planner, 3) do
      planner.(run, sequence, snapshot)
    else
      {:error, {:selected_profile_planner_missing, routed_profile}}
    end
  end

  defp profile_ref(:profile_routing), do: @profile_routing_profile_ref
  defp profile_ref(:character_design_with_context), do: @character_profile_ref
  defp profile_ref(:prose_drafting_with_quality), do: @prose_profile_ref
  defp profile_ref(:judgment_plan), do: @judgment_plan_profile_ref
  defp profile_ref(:plot_outline_with_context), do: @plot_outline_profile_ref
  defp profile_ref(:character_evolution_with_context), do: @character_evolution_profile_ref
  defp profile_ref(:world_building_with_context), do: @world_building_profile_ref
  defp profile_ref(:tool_confirmation), do: @tool_confirmation_profile_ref
  defp profile_ref(:ledger_reconciliation), do: @ledger_reconciliation_profile_ref
  defp profile_ref(:fact_inventory), do: @fact_inventory_profile_ref

  defp allowed_tools(:profile_routing), do: @profile_routing_allowed_tools
  defp allowed_tools(:character_design_with_context), do: @character_allowed_tools
  defp allowed_tools(:prose_drafting_with_quality), do: @prose_allowed_tools

  defp allowed_tools(:judgment_plan),
    do:
      ~w(character_roster character_design character_evolution plot_outline world_building prose_writing)

  defp allowed_tools(:plot_outline_with_context), do: @plot_outline_allowed_tools
  defp allowed_tools(:character_evolution_with_context), do: @character_evolution_allowed_tools
  defp allowed_tools(:world_building_with_context), do: @world_building_allowed_tools
  defp allowed_tools(:tool_confirmation), do: ToolConfirmationRun.allowed_tools()
  defp allowed_tools(:ledger_reconciliation), do: @ledger_reconciliation_allowed_tools
  defp allowed_tools(:fact_inventory), do: @fact_inventory_allowed_tools

  defp durable_request?(text) do
    text
    |> normalize_text()
    |> contains_any?([
      "长任务",
      "可恢复",
      "断点续跑",
      "断点恢复",
      "重启后恢复",
      "后台执行",
      "持久运行",
      "durable",
      "resume after reconnect"
    ])
  end

  defp context_fetcher_or_default(nil), do: nil
  defp context_fetcher_or_default(fetcher) when is_function(fetcher), do: fetcher

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil

  defp contains_any?(text, needles), do: Enum.any?(needles, &String.contains?(text, &1))

  defp normalize_text(text) when is_binary(text), do: String.downcase(text)
  defp normalize_text(_), do: ""
end

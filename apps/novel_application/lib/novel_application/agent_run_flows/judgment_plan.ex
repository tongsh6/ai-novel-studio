defmodule NovelApplication.AgentRunFlows.JudgmentPlan do
  @moduledoc """
  CP4（ADR-0025 决策 2 计划按需）：判断①判"复杂"时的跨能力真计划执行 flow。

  计划由模型基于能力目录制定（AgenticPlanDraftPlanner，plan_drafted 照发——真计划
  值得展示）；app 只做机械 cursor 推进与每步 Orchestrator 门禁。步 target 为能力
  目录成员（context_assemble / character_roster / character_design /
  character_evolution / plot_outline / world_building / prose_writing），多产物
  逐个进待采纳区停 S1/S2。计划耗尽而目标未达先停等作者（真计划修订是 CP4b）。
  """

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentFinalizer
  alias NovelApplication.AgenticNextStepPlanner
  alias NovelApplication.AgenticPlanDraftPlanner
  alias NovelApplication.AgentObservationAssembler

  alias NovelApplication.AgentRunBudget
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AgentRunFlows.ExplorationStep
  alias NovelApplication.AgentRunFlows.TurnBinding
  alias NovelApplication.AuthorVisible.Presenter
  alias NovelApplication.ContextAssembler
  alias NovelApplication.ExecutionOrchestrator
  alias NovelApplication.ProseQualityService
  alias NovelApplication.ProviderActivityProjector
  alias NovelApplication.TurnExecutionService
  alias NovelApplication.TurnInteractionService
  alias NovelDomain.AgentNextStepDecision
  alias NovelDomain.AgentObservation
  alias NovelDomain.AgentStep
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame

  @profile_ref "judgment_plan_v1"
  @context_step_target "context_assemble"

  # CP5b：计划内检索步（ADR-0025 §5a）——目录与 ExplorationService 探索目录同源
  # （SSOT 由测试钉住），执行走判断步同款内联只读检索（0 提供者调用，不经 Toolbox）。
  @exploration_step_targets ~w(prose_search chapter_read archive_read memory_recall)
  @capability_step_targets ~w(character_roster character_design character_evolution plot_outline world_building prose_writing)

  # B23 CP3：计划耗尽停等的作者可见 summary 只由结构骨架词 + 模型计划里的
  # step description 组成（限量），不引入 provider raw prompt / assistant payload。
  @capability_output_labels %{
    "character_roster" => "角色阵容",
    "character_design" => "角色设计",
    "character_evolution" => "角色演化",
    "plot_outline" => "章节大纲",
    "world_building" => "世界设定",
    "prose_writing" => "正文草稿"
  }
  @checked_step_targets [@context_step_target | @exploration_step_targets]
  @checked_description_limit 3
  @checked_description_max_chars 60

  @spec profile_ref() :: String.t()
  def profile_ref, do: @profile_ref

  @spec steps(map()) :: no_return()
  def steps(_spec) do
    raise ArgumentError, "judgment_plan_v1 requires next_step_planner/1"
  end

  @spec next_step_planner(map()) :: NovelApplication.AgentRunServer.next_step_planner()
  def next_step_planner(spec) when is_map(spec) do
    fn run, sequence, snapshot ->
      with {:ok, plan, plan_meta} <- plan_for_run(run, snapshot, spec),
           {:ok, decision, result_meta} <-
             mechanical_decision(%{run | plan: plan}, sequence, snapshot, plan_meta, spec) do
        decision
        |> next_step_from_decision(spec)
        |> with_plan_cursor(Map.get(result_meta, :agent_plan_cursor, 0), result_meta)
        |> AgenticNextStepPlanner.with_plan_meta(result_meta)
      end
    end
  end

  # CP2b（ADR-0025 判断纪元）：单候选 flow 的步序恒定（读上下文 → 产出候选），符合
  # 机械准备判据——对相同输入恒定、不含创作判断。原"模型起草计划"每次花 2 次调用
  # 产出同一结构，是 N-PLAN 要消灭的付费伪计划；改为机械构造（0 调用），且不发
  # plan_drafted（机械序列不是模型计划；无计划 run 的作者可见轨道 = judgment 事件链）。
  # CP4：计划由模型基于能力目录制定（真计划，plan_drafted 照发）；app 不预制轨道。
  defp plan_for_run(run, snapshot, spec) do
    if model_plan_ready?(run.plan) do
      inline = get_in(snapshot, [:stage_state, :inline_plan_meta])

      meta =
        if is_map(inline) and plan_cursor(snapshot) == 0,
          do:
            Map.merge(inline, %{
              agent_plan: run.plan,
              provider_call_count: 0,
              suppress_plan_event: false
            }),
          else: %{provider_call_count: 0, suppress_plan_event: true}

      {:ok, run.plan, meta}
    else
      author_input = TurnInteractionService.author_input(Map.get(spec, :author_input), run)

      with {:ok, plan, meta} <-
             AgenticPlanDraftPlanner.draft_plan_with_meta(
               run,
               planner_provider_execution(spec),
               snapshot,
               author_text: author_input && author_input.text,
               source_input_ref: author_input && author_input.turn_id
             ) do
        {:ok, plan, Map.put(meta, :agent_plan, plan)}
      end
    end
  end

  defp planner_provider_execution(spec) do
    Map.get(spec, :planner_provider_execution) ||
      Map.get(spec, :provider_execution) ||
      Execution.dependency(purpose: :planner)
  end

  defp model_plan_ready?(plan) when is_map(plan) do
    case Map.get(plan, :steps) || Map.get(plan, "steps") do
      [_ | _] = steps ->
        Enum.all?(steps, &(not blank?(map_get(&1, :target_tool_ref))))

      _ ->
        false
    end
  end

  defp model_plan_ready?(_plan), do: false

  defp mechanical_decision(run, sequence, snapshot, meta, spec) do
    steps = plan_steps(run.plan)
    index = plan_cursor(snapshot)
    meta = Map.put(meta, :agent_plan_cursor, index)

    if index < length(steps) do
      steps
      |> Enum.at(index)
      |> mechanical_execute_decision(run, sequence, snapshot, meta)
    else
      case completion_evidence(run, snapshot) do
        [] -> maybe_replan_exhausted_plan(run, sequence, snapshot, spec)
        refs -> mechanical_complete_decision(run, sequence, refs)
      end
    end
  end

  # CP4b（ADR-0025 决策 2）：真计划是活文档——计划走完而目标未达时由模型修订
  # 自己的计划（D 系机制以真计划形态复活，plan_revised 照发、replans 计数）；
  # 修订预算耗尽则停等作者。
  defp maybe_replan_exhausted_plan(run, sequence, snapshot, spec) do
    if AgentRunBudget.replan_available?(run) do
      author_input = TurnInteractionService.author_input(Map.get(spec, :author_input), run)

      with {:ok, revised_plan, revision_meta} <-
             AgenticPlanDraftPlanner.revise_plan_with_meta(
               run,
               planner_provider_execution(spec),
               snapshot,
               author_text: author_input && author_input.text,
               source_input_ref: author_input && author_input.turn_id,
               revision_reason: "计划步骤已走完，但作者请求的目标产出尚未完成。"
             ) do
        execute_from_revised_plan(run, sequence, snapshot, revised_plan, revision_meta)
      end
    else
      mechanical_await_author_decision(run, sequence, snapshot)
    end
  end

  defp execute_from_revised_plan(run, sequence, snapshot, revised_plan, revision_meta) do
    revised_run = %{
      run
      | plan: revised_plan,
        plan_ref: revised_plan.plan_id,
        plan_version: revised_plan.version
    }

    steps = plan_steps(revised_plan)
    index = plan_cursor(snapshot)

    meta =
      revision_meta
      |> Map.put(:agent_plan, revised_plan)
      |> Map.put(:agent_plan_cursor, index)

    if index < length(steps) do
      steps
      |> Enum.at(index)
      |> mechanical_execute_decision(revised_run, sequence, snapshot, meta)
    else
      mechanical_await_author_decision(run, sequence, snapshot, meta)
    end
  end

  defp plan_cursor(snapshot) when is_map(snapshot) do
    snapshot
    |> Map.get(:stage_state, %{})
    |> map_get(:agent_plan_cursor)
    |> case do
      value when is_integer(value) and value >= 0 -> value
      _ -> 0
    end
  end

  defp plan_cursor(_snapshot), do: 0

  defp plan_steps(plan) when is_map(plan) do
    case Map.get(plan, :steps) || Map.get(plan, "steps") do
      steps when is_list(steps) -> steps
      _ -> []
    end
  end

  defp plan_steps(_plan), do: []

  defp mechanical_execute_decision(step, run, sequence, snapshot, meta) do
    target = map_get(step, :target_tool_ref)

    with true <-
           target == @context_step_target or target in @capability_step_targets or
             target in @exploration_step_targets,
         {:ok, decision} <-
           AgentNextStepDecision.from_plan_step(step, %{
             decision_id:
               "and_#{run.run_id}_#{sequence}_plan_#{map_get(step, :step_id) || sequence}",
             run_ref: run.run_id,
             sequence: sequence,
             decision_type: :execute_step,
             summary: map_get(step, :description) || "执行计划步骤。",
             target_tool_ref: target,
             write_intent: write_intent_for(step, target),
             reason_codes: plan_step_reason_codes(step, target, meta),
             observation_refs: observation_refs(Map.get(snapshot, :observations, [])),
             evaluation_of_last: meta_evaluation(meta, sequence),
             plan_revision: map_get(meta, :plan_revision),
             confidence: meta_confidence(meta)
           }) do
      {:ok, decision, meta}
    else
      _ -> {:error, {:invalid_plan_step_target, target}}
    end
  end

  defp mechanical_complete_decision(run, sequence, refs) do
    AgentNextStepDecision.new(%{
      decision_id: "and_#{run.run_id}_#{sequence}_plan_goal_satisfied",
      run_ref: run.run_id,
      sequence: sequence,
      decision_type: :goal_satisfied,
      summary: "计划步骤已全部完成，产出已进入待采纳区。",
      target_tool_ref: nil,
      write_intent: :none,
      risk_hint: :low,
      reason_codes: ["goal_satisfied", "agent_plan_mechanical_completion"],
      observation_refs: refs,
      evaluation_of_last: %{advanced: true, plan_holds: true, new_constraint: nil},
      confidence: 1.0
    })
    |> case do
      {:ok, decision} -> {:ok, decision, %{provider_call_count: 0}}
      error -> error
    end
  end

  # B23 CP3（S7 不退化）：计划耗尽停等不能只留一句机械句。作者可见 summary 必须
  # 带结构事实——计划步数、已完成步数、已核对步骤（模型 plan description 原文，
  # 限量）、缺口（目标产出未完成）与建议下一步骨架词。只读 run.plan / snapshot
  # 状态，零 provider raw prompt / assistant_message 载荷（N-NARR）。
  # 停等说明来自已执行轨迹；已发生的修订事实仍随 meta 进入运行版本、预算和恢复记录。
  defp mechanical_await_author_decision(
         run,
         sequence,
         snapshot,
         meta \\ %{provider_call_count: 0}
       ) do
    AgentNextStepDecision.new(%{
      decision_id: "and_#{run.run_id}_#{sequence}_plan_exhausted",
      run_ref: run.run_id,
      sequence: sequence,
      decision_type: :await_author,
      summary: plan_exhausted_summary(run, snapshot),
      target_tool_ref: nil,
      write_intent: :none,
      risk_hint: :medium,
      reason_codes: ["plan_exhausted_without_completion"],
      plan_revision: map_get(meta, :plan_revision),
      observation_refs: [],
      evaluation_of_last: %{
        advanced: false,
        plan_holds: false,
        new_constraint: "completion_condition_missing"
      },
      confidence: 1.0
    })
    |> case do
      {:ok, decision} -> {:ok, decision, meta}
      error -> error
    end
  end

  defp plan_exhausted_summary(run, snapshot) do
    steps = plan_steps(run.plan)
    total = length(steps)
    completed = min(plan_cursor(snapshot), total)
    checked_steps = steps |> Enum.take(completed) |> Enum.filter(&checked_step?/1)

    [
      "计划共 #{total} 步，已完成 #{completed} 步",
      "目标产出尚未完成（#{completion_gap(run, snapshot, completed)}）",
      checked_steps_section(checked_steps),
      "下一步：#{next_step_suggestion(steps, completed)}"
    ]
    |> Enum.join("；")
    |> Kernel.<>("。")
  end

  defp checked_step?(step), do: map_get(step, :target_tool_ref) in @checked_step_targets

  defp checked_steps_section(steps) do
    count = length(steps)
    descriptions = steps |> Enum.map(&step_description/1) |> Enum.reject(&is_nil/1)
    shown = Enum.take(descriptions, @checked_description_limit)

    case shown do
      [] ->
        "已核对 #{count} 步"

      shown ->
        suffix = if length(descriptions) > length(shown), do: " 等 #{count} 步", else: ""
        "已核对：#{Enum.join(shown, "；")}#{suffix}"
    end
  end

  defp step_description(step) do
    case map_get(step, :description) do
      description when is_binary(description) ->
        description
        |> String.replace(~r/\s+/u, " ")
        |> String.trim()
        |> String.trim_trailing("。")
        |> limit_description()

      _ ->
        nil
    end
  end

  defp limit_description(""), do: nil

  defp limit_description(description) do
    if String.length(description) > @checked_description_max_chars do
      String.slice(description, 0, @checked_description_max_chars) <> "…"
    else
      description
    end
  end

  defp completion_gap(run, snapshot, completed) do
    steps = plan_steps(run.plan)
    planned_outputs = capability_outputs(required_delivery_steps(steps))

    unexecuted_outputs =
      steps |> Enum.drop(completed) |> required_delivery_steps() |> capability_outputs()

    missing_outputs =
      run
      |> delivery_matches(snapshot)
      |> Enum.filter(fn {_, observation} -> is_nil(observation) end)
      |> Enum.map(&elem(&1, 0))
      |> capability_outputs()

    cond do
      planned_outputs == [] ->
        "计划中没有产出步——缺角色设定/章节大纲/正文草稿等目标产出"

      unexecuted_outputs != [] ->
        "计划中的#{Enum.join(unexecuted_outputs, "、")}步骤尚未执行"

      missing_outputs != [] ->
        "缺少#{Enum.join(missing_outputs, "、")}对应当前目标的实际交付证据"

      true ->
        "仍需核定当前目标的完成资格"
    end
  end

  defp next_step_suggestion(steps, completed) do
    planned_outputs = capability_outputs(steps)

    unexecuted_outputs =
      steps |> Enum.with_index() |> Enum.drop(completed) |> capability_outputs()

    cond do
      planned_outputs == [] ->
        "先给出要产出的目标与范围（目标章节、角色/大纲/正文），再继续"

      unexecuted_outputs != [] ->
        "确认是否继续执行#{Enum.join(unexecuted_outputs, "、")}步骤，或调整计划后重试"

      true ->
        "说明希望如何调整产出（范围/写法）后重试，或检查写作模型"
    end
  end

  defp capability_outputs(step_entries) when is_list(step_entries) do
    step_entries
    |> Enum.map(fn
      {step, _index} -> step
      step -> step
    end)
    |> Enum.flat_map(&capability_output/1)
    |> Enum.uniq()
  end

  defp capability_output(step) do
    target = map_get(step, :target_tool_ref)

    if target in @capability_step_targets,
      do: [Map.get(@capability_output_labels, target)],
      else: []
  end

  defp write_intent_for(_step, target)
       when target in ~w(character_design character_evolution plot_outline world_building prose_writing),
       do: :tentative

  defp write_intent_for(step, _target), do: map_get(step, :write_intent) || :none

  # Cursor is navigation only. A current goal needs a delivered primary result for
  # every creative step; a revised plan can retain a matching completed prefix.
  defp completion_evidence(run, snapshot) do
    observations = run |> delivery_matches(snapshot) |> Enum.map(&elem(&1, 1))

    if Enum.all?(observations, &match?(%AgentObservation{}, &1)),
      do: Enum.map(observations, & &1.observation_id),
      else: []
  end

  defp delivery_matches(run, snapshot) do
    observations =
      if map_get(run.plan, :goal_version) == run.goal.version and
           map_get(run.plan, :run_ref) == run.run_id,
         do: Map.get(snapshot, :observations, []),
         else: []

    run.plan
    |> plan_steps()
    |> required_delivery_steps()
    |> Enum.map(fn step ->
      {step, Enum.find(observations, &delivered_step?(&1, run, step))}
    end)
  end

  defp required_delivery_steps(steps) do
    Enum.filter(steps, &(write_intent_for(&1, map_get(&1, :target_tool_ref)) == :tentative))
  end

  defp delivered_step?(
         %AgentObservation{observation_type: :artifact_created} = observation,
         run,
         step
       ) do
    delivery = map_get(observation.structured_payload, :plan_delivery)

    observation.run_ref == run.run_id and
      observation.step_ref in run.completed_step_refs and
      delivery_matches_step?(delivery, observation, run, step)
  end

  defp delivered_step?(_, _, _), do: false

  defp delivery_matches_step?(delivery, observation, run, step) when is_map(delivery) do
    target = map_get(step, :target_tool_ref)

    expected_type =
      NovelApplication.AuthoringTaskBuilder.plan_output_artifact_type(
        target,
        map_get(step, :artifact_type)
      )

    delivery.plan_ref == map_get(run.plan, :plan_id) and
      delivery.plan_step_ref == map_get(step, :step_id) and
      delivery.goal_version == run.goal.version and
      delivery.tool_name == target and
      not is_nil(expected_type) and delivery.artifact_type == expected_type and
      delivery.tool_result_ref == observation.source_ref and
      delivery.artifacts != [] and
      Enum.all?(delivery.artifacts, &matches_target?(&1, step))
  end

  defp delivery_matches_step?(_, _, _, _), do: false

  defp matches_target?(artifact, step) do
    chapter_ref = map_get(step, :target_chapter_ref)
    chapter = map_get(step, :target_chapter)
    intent = map_get(step, :authoring_intent)

    chapter_matches =
      cond do
        not blank?(chapter_ref) -> artifact.target_chapter_ref == chapter_ref
        not blank?(chapter) -> artifact.target_chapter == chapter
        true -> true
      end

    chapter_matches and
      (is_nil(intent) or normalize_intent(intent) == normalize_intent(artifact.authoring_intent))
  end

  defp normalize_intent(intent) when intent in [nil, :none, "none"], do: nil
  defp normalize_intent(intent), do: to_string(intent)

  defp observation_refs(observations) when is_list(observations),
    do: Enum.map(observations, & &1.observation_id)

  defp observation_refs(_observations), do: []

  defp meta_reason_codes(meta), do: meta |> map_get(:reason_codes) |> string_list()

  defp plan_step_reason_codes(step, target, meta) do
    (meta_reason_codes(meta) ++
       [
         "agent_plan_mechanical_step",
         "plan_step:#{map_get(step, :step_id) || target}"
       ])
    |> Enum.uniq()
  end

  defp meta_evaluation(meta, sequence) do
    case map_get(meta, :evaluation_of_last) do
      evaluation when is_map(evaluation) ->
        evaluation

      _ ->
        %{advanced: sequence > 1, plan_holds: true, new_constraint: nil}
    end
  end

  defp meta_confidence(meta) do
    case map_get(meta, :confidence) do
      value when is_float(value) -> value
      value when is_integer(value) -> value / 1
      _ -> 1.0
    end
  end

  defp string_list(values) when is_list(values),
    do: values |> Enum.map(&to_string/1) |> Enum.reject(&blank?/1)

  defp string_list(_values), do: []

  # CP5b/B39 CP1：计划内检索步由共享 ExplorationStep 执行（观察进流 +
  # author-visible exploration_observed；工具失败记 :failed 观察，不硬失败 run）。
  defp execute_exploration_decision_step(run, sequence, decision, snapshot) do
    ExplorationStep.execute(
      run,
      sequence,
      decision,
      snapshot,
      target_set: @exploration_step_targets,
      namespace: "plan_explore",
      observation_suffix: "jp_tool"
    )
    |> AuthoringSession.record_exploration_result(run, snapshot)
  end

  defp execute_context_decision_step(run, sequence, spec, snapshot) do
    turn_id = "#{run.parent_turn_ref}:agent:#{sequence}"
    context = context_for_run(spec, run, turn_id)

    emit_stage(
      snapshot,
      :goal_understood,
      "已组装当前作品上下文。",
      ["judgment_plan_context_assembled"],
      ["context:#{turn_id}"],
      %{
        stage: :judgment_plan_context_assembled,
        context_ref_count: context_ref_count(context)
      }
    )

    {:ok,
     %{
       step: context_step(run, sequence),
       observations: [context_observation(run, sequence, context, turn_id)],
       stage_state: %{context: context},
       progress_signature: "#{run.run_id}:judgment_plan_context:#{turn_id}"
     }}
  end

  defp execute_tool_decision_step(run, sequence, spec, decision, snapshot) do
    frame = frame(run, sequence, decision.summary)

    with {:ok, plan} <- AgenticNextStepPlanner.micro_plan(run, sequence, decision, frame) do
      dispatch_planned_tool_step(run, sequence, spec, frame, plan, snapshot)
    end
  end

  defp dispatch_planned_tool_step(run, sequence, spec, frame, plan, snapshot) do
    case TurnExecutionService.execute(
           frame,
           plan,
           fn -> execution_input(run, spec, frame, plan, snapshot) end,
           gate_context: ExecutionOrchestrator.gate_context_for_run(run),
           on_decision: &emit_gate_decision(snapshot, &1),
           on_admitted: fn decision ->
             emit_stage(
               snapshot,
               :tool_started,
               Presenter.plan_step_summary(tool_name(plan)),
               ["judgment_plan_step_started"],
               [plan.plan_id, Map.get(decision, :decision_id)],
               %{
                 stage: :judgment_plan_step_started,
                 tool_name: tool_name(plan),
                 plan_ref: plan.plan_id,
                 decision_ref: Map.get(decision, :decision_id)
               }
             )
           end
         ) do
      {:result, execution_context, result} ->
        finish_tool_step(run, sequence, spec, frame, plan, snapshot, execution_context, result)

      {:blocked, decision_result, _behavior} ->
        # GATE-ORDER-CLOSURE：阻断决策同样必须写 DecisionTrace（ADR-0005 逐门可解释），
        # 再保持既有 agent_step_blocked 失败语义不变。
        NovelApplication.BlockedDecisionTrace.record(
          frame,
          plan,
          decision_result,
          run,
          Map.get(spec, :trace_persister)
        )

        {:error, {:agent_step_blocked, tool_name(plan), decision_result.first_blocking_gate}}
    end
  end

  defp execution_input(run, spec, frame, plan, snapshot) do
    execution_context =
      ContextAssembler.current_for_execution(spec, run, frame.turn_id, tool_name(plan))

    author_input = TurnInteractionService.author_input(Map.get(spec, :author_input), run)

    %{
      frame: frame,
      agent_run: run,
      tool_admission: Map.get(snapshot, :tool_admission),
      request_ir: AuthoringSession.request_ir(snapshot),
      plan: plan,
      candidates: [],
      context: execution_context,
      author_input: execution_author_input(author_input, run.goal),
      creative_brief: creative_brief_text(plan),
      source_turn_ref: run.parent_turn_ref,
      provider_execution: provider_execution(spec, snapshot),
      quality_provider_execution: ProseQualityService.evaluator_execution(spec, snapshot),
      chapter_prose_reader:
        Map.get(spec, :chapter_prose_reader) ||
          NovelApplication.persistence_chapter_prose_reader(),
      chapter_index_reader:
        Map.get(spec, :chapter_index_reader) ||
          NovelApplication.persistence_chapter_index_reader(),
      chapter_summary_reader:
        Map.get(spec, :chapter_summary_reader) ||
          NovelApplication.persistence_chapter_summary_reader(),
      character_reader:
        Map.get(spec, :character_reader) || NovelApplication.persistence_character_reader(),
      ledger_reader:
        Map.get(spec, :ledger_reader) || NovelApplication.persistence_ledger_reader(),
      memory_reader:
        Map.get(spec, :memory_reader) || NovelApplication.persistence_memory_reader(),
      # B11A CP3：开新卷动作的机械规划范围（无 scope 时 nil，prompt 逐字节不变）。
      volume_scope: Map.get(spec, :volume_scope)
    }
  end

  defp finish_tool_step(
         run,
         sequence,
         _spec,
         frame,
         plan,
         snapshot,
         _execution_context,
         {turn_result, trace, transcript}
       ) do
    tool_result = Map.get(turn_result, :tool_result) || %{}

    cond do
      TurnExecutionService.missing_blocked?(turn_result) ->
        {:ok, wait, meta} = mechanical_await_author_decision(run, sequence, snapshot)

        wait = %{
          wait
          | summary: turn_result.assistant_message.text,
            reason_codes: [turn_result.trace_summary.no_tool_reason]
        }

        step = %{
          execution_step(run, sequence, plan, turn_result)
          | status: :skipped,
            failure_ref: turn_result.trace_summary.no_tool_reason,
            observation_refs: []
        }

        {:ok,
         Map.merge(meta, %{
           step: step,
           observations: [],
           turn_result: turn_result,
           decision_trace: trace,
           tool_call_count: 0,
           provider_call_count: 0,
           loop_status: :awaiting_author,
           loop_decision: wait
         })}
        |> AuthoringSession.put_transcript(transcript)

      Map.get(tool_result, :status) == :failed ->
        AuthoringSession.failure_result(
          {:tool_failed, tool_name(plan), Map.get(tool_result, :errors, [])},
          turn_result,
          transcript
        )

      true ->
        emit_stage(
          snapshot,
          :tool_completed,
          "计划步骤产出已生成。",
          ["judgment_plan_step_completed"],
          tool_refs(turn_result),
          %{
            stage: :judgment_plan_step_completed,
            tool_name: Map.get(tool_result, :tool_name),
            tool_result_ref: Map.get(tool_result, :tool_result_id),
            artifact_refs: artifact_refs(turn_result)
          }
        )

        turn_result = finalize(turn_result, run)
        step_id = current_step_ref(run, sequence)
        refs = artifact_refs(turn_result)

        {:ok,
         %{
           step: execution_step(run, sequence, plan, turn_result),
           observations:
             [tool_observation(run, sequence, frame, turn_result)] ++
               AgentObservationAssembler.from_turn_result(turn_result, %{
                 run_id: run.run_id,
                 step_id: step_id,
                 goal_version: run.goal.version,
                 plan_ref: map_get(run.plan, :plan_id),
                 plan_step_ref:
                   map_get(Enum.at(plan_steps(run.plan), plan_cursor(snapshot)), :step_id)
               }),
           artifact_refs: refs,
           turn_result: turn_result,
           decision_trace: trace,
           tool_call_count: 1,
           provider_call_count: AuthoringSession.provider_call_count(turn_result),
           progress_signature: progress_signature(turn_result)
         }}
        |> AuthoringSession.put_transcript(transcript)
    end
  end

  defp provider_execution(spec, snapshot) do
    (Map.get(spec, :provider_execution) ||
       Execution.dependency(purpose: :tool))
    |> ProviderActivityProjector.with_stage_sink(snapshot, purpose: :writer)
  end

  defp context_for_run(spec, run, turn_id),
    do: ContextAssembler.current_for_run(spec, run, turn_id)

  defp execution_author_input(nil, goal),
    do: %{
      text: nil,
      turn_id: nil,
      author_goal_text: goal.text,
      author_goal_source_ref: Map.get(goal, :source_ref)
    }

  defp execution_author_input(%{text: text, turn_id: turn_id}, goal),
    do: %{
      text: text,
      turn_id: turn_id,
      author_goal_text: goal.text,
      author_goal_source_ref: Map.get(goal, :source_ref)
    }

  defp creative_brief_text(plan), do: "当前 AgentStep：#{plan.plan_goal.summary}"

  defp frame(run, sequence, summary) do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame_#{run.run_id}_#{sequence}",
      turn_id: TurnBinding.bind(run, sequence),
      workspace_id: run.work_id,
      primary: false,
      frame_type: :execution_candidate,
      source_refs: %{
        author_input_ref: run.parent_turn_ref,
        dialogue_context_ref: nil
      },
      dialogue_goal: %{summary: summary},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: summary},
      evidence_summary: %{agent_run_ref: run.run_id},
      uncertainty: []
    }
  end

  defp context_step(run, sequence) do
    {:ok, step} =
      AgentStep.new(%{
        step_id: current_step_ref(run, sequence),
        run_ref: run.run_id,
        sequence: sequence,
        status: :completed,
        goal: "组装当前作品上下文",
        observation_refs: [context_observation_id(run, sequence)],
        state_snapshot_ref: state_snapshot_ref(run, sequence, "judgment_plan_context"),
        idempotency_key:
          "#{run.run_id}:#{sequence}:judgment_plan_context:goal_v#{run.goal.version}"
      })

    step
  end

  defp execution_step(run, sequence, plan, turn_result) do
    action = hd(plan.proposed_actions)
    step_tool_name = action[:target_ref]
    trace_summary = Map.get(turn_result, :trace_summary) || %{}
    tool_result = Map.get(turn_result, :tool_result) || %{}

    {:ok, step} =
      AgentStep.new(%{
        step_id: current_step_ref(run, sequence),
        run_ref: run.run_id,
        sequence: sequence,
        status: :completed,
        goal: action[:summary],
        micro_plan_ref: Map.get(trace_summary, :plan_ref) || plan.plan_id,
        decision_ref: Map.get(trace_summary, :decision_ref),
        tool_request_ref: Map.get(trace_summary, :tool_request_id),
        tool_result_ref:
          Map.get(trace_summary, :tool_result_id) || Map.get(tool_result, :tool_result_id),
        observation_refs: [tool_observation_id(run, sequence)],
        state_snapshot_ref: state_snapshot_ref(run, sequence, step_tool_name),
        idempotency_key: "#{run.run_id}:#{sequence}:#{step_tool_name}:goal_v#{run.goal.version}"
      })

    step
  end

  defp context_observation(run, sequence, %DialogueContext{} = context, turn_id) do
    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: context_observation_id(run, sequence),
        run_ref: run.run_id,
        step_ref: current_step_ref(run, sequence),
        observation_type: :custom,
        source_ref: "context:#{turn_id}",
        summary: "已组装当前作品上下文，可用于后续计划步骤。",
        structured_payload: %{
          current_chapter_count: length(context.current_chapters || []),
          structured_chapter_count: length(context.structured_chapters || []),
          context_ref_count: length(context.context_refs || []),
          context_source_status: NovelDomain.DialogueContext.source_status_summary(context)
        },
        evidence_refs: ["context:#{turn_id}"]
      })

    observation
  end

  defp tool_observation(run, sequence, frame, turn_result) do
    refs = artifact_refs(turn_result)

    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: tool_observation_id(run, sequence),
        run_ref: run.run_id,
        step_ref: current_step_ref(run, sequence),
        observation_type: :custom,
        source_ref: "turn_result:#{frame.turn_id}",
        summary: "已生成 #{length(refs)} 个待采纳候选。",
        structured_payload: %{artifact_refs: refs},
        evidence_refs: ["turn:#{frame.turn_id}" | tool_refs(turn_result)]
      })

    observation
  end

  defp state_snapshot_ref(run, sequence, tool_name) do
    [
      "agent_snapshot",
      run.work_id,
      run.session_id,
      run.run_id,
      "step",
      sequence,
      tool_name,
      "goal_v#{run.goal.version}"
    ]
    |> Enum.map_join(":", &to_string/1)
  end

  defp finalize(turn_result, run) do
    AgentFinalizer.attach_run_summary(turn_result, run)
  end

  defp artifact_refs(turn_result) do
    turn_result
    |> Map.get(:adoption_state, %{})
    |> Map.get(:pending, [])
    |> Enum.map(&(Map.get(&1, :artifact_id) || Map.get(&1, "artifact_id")))
    |> Enum.reject(&blank?/1)
  end

  defp current_step_ref(run, sequence),
    do: run.current_step_ref || "step_#{run.run_id}_#{sequence}"

  defp context_observation_id(run, sequence), do: "obs_#{run.run_id}_#{sequence}_jp_context"

  defp tool_observation_id(run, sequence), do: "obs_#{run.run_id}_#{sequence}_jp_tool"

  defp tool_name(plan), do: plan.proposed_actions |> hd() |> Map.fetch!(:target_ref)

  defp next_step_from_decision(
         %AgentNextStepDecision{
           decision_type: :execute_step,
           target_tool_ref: @context_step_target
         } =
           decision,
         spec
       ) do
    {:execute,
     fn run, sequence, snapshot ->
       execute_context_decision_step(run, sequence, spec, snapshot)
     end, decision}
  end

  defp next_step_from_decision(
         %AgentNextStepDecision{decision_type: :execute_step, target_tool_ref: target} = decision,
         _spec
       )
       when target in @exploration_step_targets do
    {:execute,
     fn run, sequence, snapshot ->
       execute_exploration_decision_step(run, sequence, decision, snapshot)
     end, decision}
  end

  defp next_step_from_decision(
         %AgentNextStepDecision{decision_type: :execute_step} = decision,
         spec
       ) do
    {:execute,
     fn run, sequence, snapshot ->
       execute_tool_decision_step(
         run,
         sequence,
         spec,
         decision,
         snapshot
       )
     end, decision}
  end

  defp next_step_from_decision(
         %AgentNextStepDecision{decision_type: :goal_satisfied} = decision,
         _spec
       ),
       do: {:complete, decision}

  defp next_step_from_decision(
         %AgentNextStepDecision{decision_type: :await_author} = decision,
         _spec
       ),
       do: {:await_author, decision}

  defp next_step_from_decision(
         %AgentNextStepDecision{decision_type: :no_progress} = decision,
         _spec
       ),
       do: {:await_author, decision}

  defp with_plan_cursor({:execute, step_fun, decision}, cursor, meta)
       when is_function(step_fun) do
    {:execute, wrap_plan_step(step_fun, cursor, meta), decision}
  end

  defp with_plan_cursor(other, _cursor, _meta), do: other

  defp wrap_plan_step(step_fun, cursor, meta) do
    fn run, sequence, snapshot ->
      run
      |> maybe_put_agent_plan(meta)
      |> then(&step_fun.(&1, sequence, snapshot))
      |> advance_plan_cursor(cursor, meta)
    end
  end

  defp maybe_put_agent_plan(run, %{agent_plan: plan}) when is_map(plan) do
    %{run | plan: plan, plan_ref: plan.plan_id, plan_version: plan.version}
  end

  defp maybe_put_agent_plan(run, _meta), do: run

  defp advance_plan_cursor({:ok, result}, cursor, meta) when is_map(result) do
    next_cursor =
      if TurnExecutionService.missing_blocked?(Map.get(result, :turn_result, %{})),
        do: cursor,
        else: cursor + 1

    {:ok,
     result
     |> Map.update(:stage_state, %{agent_plan_cursor: next_cursor}, fn stage_state ->
       Map.merge(stage_state || %{}, %{agent_plan_cursor: next_cursor})
     end)
     |> maybe_put_plan_run_patch(meta)}
  end

  defp advance_plan_cursor(result, _cursor, _meta), do: result

  defp maybe_put_plan_run_patch(result, %{agent_plan: plan}) when is_map(plan) do
    patch = %{plan: plan, plan_ref: plan.plan_id, plan_version: plan.version}

    Map.update(result, :run_patch, patch, fn existing ->
      Map.merge(existing || %{}, patch)
    end)
  end

  defp maybe_put_plan_run_patch(result, _meta), do: result

  defp emit_gate_decision(snapshot, decision) do
    emit_stage(
      snapshot,
      :gate_decided,
      "系统已完成下一步执行裁决。",
      ["agent_step_regated"],
      [decision.decision_id],
      %{
        stage: :orchestrator_decided,
        decision_ref: decision.decision_id,
        decision_type: decision.decision_type,
        first_blocking_gate: decision.first_blocking_gate,
        # GATE-ORDER-CLOSURE（ADR-0005）：逐门 lineage 进 agent event，供真实页面验收
        # 断言 gate 序列/version；app JSONL `orchestrator.decide.done` 同源记录。
        gate_order_version: decision.gate_order_version,
        gate_results: NovelDomain.GateResult.lineage(decision.gate_results)
      }
    )
  end

  defp context_ref_count(%DialogueContext{} = context) do
    length(context.current_chapters || []) +
      length(context.structured_chapters || []) +
      length(context.context_refs || [])
  end

  defp progress_signature(turn_result) do
    tool_result = Map.get(turn_result, :tool_result) || %{}
    output = Map.get(tool_result, :output) || Map.get(tool_result, "output") || %{}

    [
      Map.get(tool_result, :tool_name),
      stable_signature(output),
      artifact_refs(turn_result) |> Enum.join(",")
    ]
    |> Enum.reject(&blank?/1)
    |> Enum.join(":")
  end

  defp tool_refs(turn_result) do
    tool_result = Map.get(turn_result, :tool_result) || %{}
    trace_summary = Map.get(turn_result, :trace_summary) || %{}

    [
      ref("tool_result", Map.get(tool_result, :tool_result_id)),
      ref("writer_provider_call", Map.get(trace_summary, :writer_provider_call_ref))
    ]
    |> Enum.reject(&blank?/1)
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil

  defp emit_stage(%{stage_sink: stage_sink}, event_type, summary, reason_codes, refs, payload)
       when is_function(stage_sink, 1) do
    stage_sink.(%{
      event_type: event_type,
      summary: summary,
      reason_codes: reason_codes,
      refs: refs,
      payload: payload
    })

    :ok
  end

  defp emit_stage(_snapshot, _event_type, _summary, _reason_codes, _refs, _payload), do: :ok

  defp ref(_prefix, nil), do: nil
  defp ref(_prefix, ""), do: nil
  defp ref(prefix, value), do: "#{prefix}:#{value}"

  defp stable_signature(value) do
    :crypto.hash(:sha256, :erlang.term_to_binary(value))
    |> Base.encode16(case: :lower)
  end

  defp blank?(value), do: not is_binary(value) or String.trim(value) == ""
end

defmodule NovelApplication.AgenticPlanDraftPlanner do
  require NovelTelemetry.LogEmit

  @moduledoc """
  Provider-backed AgentPlan drafter for ADR-0023 plan-driven AgentRun loops.

  The drafter produces an author-visible AgentPlan track. It does not approve
  execution; runtime still turns each plan step into an AgentStep/MicroPlan path.

  B91：同一操作通过真实校验回执与准入预算完成反馈纠错。
  """

  alias NovelAgent.Provider.{Execution, NativeToolExchange}

  alias NovelApplication.{
    AgentNarrativeSource,
    AgentPlanSourceBinding,
    AgentPlanToolContract,
    AuthoringOperation
  }

  alias NovelApplication.ProviderActivityProjector
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.AuthorVisible.Text
  alias NovelCommon.Contracts.{ToolArgumentSchema, ToolOutputContract}
  alias NovelCommon.RequestIR
  alias NovelDomain.{AgentNextStepDecision, AgentPlan, AgentRun}

  @draft_tool_name "agent_plan_draft"
  @revision_tool_name "agent_plan_revision"

  @type provider_execution :: Execution.dependency()

  @spec draft_plan_with_meta(AgentRun.t(), provider_execution(), map(), keyword()) ::
          {:ok, AgentPlan.t(), map()} | {:error, term(), map()}
  def draft_plan_with_meta(%AgentRun{} = run, provider_execution, snapshot \\ %{}, opts \\ []) do
    chapter_titles = chapter_index_payload(run, opts)

    request_plan_with_meta(
      run,
      provider_execution,
      snapshot,
      operation_spec(run, snapshot, chapter_titles, :draft, nil, opts),
      @draft_tool_name,
      &draft_meta/2
    )
  end

  @spec revise_plan_with_meta(AgentRun.t(), provider_execution(), map(), keyword()) ::
          {:ok, AgentPlan.t(), map()} | {:halt, map(), map()} | {:error, term(), map()}
  def revise_plan_with_meta(%AgentRun{} = run, provider_execution, snapshot \\ %{}, opts \\ []) do
    revision_reason =
      opts
      |> Keyword.get(:revision_reason, Keyword.get(opts, :reason))
      |> nonblank()
      |> Kernel.||("计划步骤已走完，但完成条件尚未成立。")

    revision_run = %{run | plan_version: next_plan_version(run)}
    chapter_titles = chapter_index_payload(run, opts)

    request_plan_with_meta(
      revision_run,
      provider_execution,
      snapshot,
      operation_spec(run, snapshot, chapter_titles, :revision, revision_reason, opts),
      @revision_tool_name,
      &revision_meta(&1, &2, revision_reason, revision_cursor(run, snapshot))
    )
  end

  # 章节索引来自应用实际读取。读取失败不可冒充“作品没有章节”，
  # 标题不是可寻址身份；不从标题合成 chapter_ref 或已写状态。
  defp chapter_index_payload(%AgentRun{} = run, opts) do
    reader =
      Keyword.get(opts, :chapter_index_reader) ||
        NovelApplication.persistence_chapter_index_reader()

    reader
    |> read_chapter_entries(run.work_id)
    |> normalize_chapter_entries()
  end

  defp read_chapter_entries(reader, work_id) when is_function(reader, 1) and is_binary(work_id) do
    reader.(work_id)
  rescue
    _error -> :unavailable
  end

  defp read_chapter_entries(_reader, _work_id), do: :unavailable

  defp normalize_chapter_entries(entries) when is_list(entries) do
    normalized = Enum.map(entries, &normalize_chapter_entry/1)

    if Enum.any?(normalized, &is_nil/1),
      do: %{status: :unavailable},
      else: %{status: :complete, entries: normalized}
  end

  defp normalize_chapter_entries(_entries), do: %{status: :unavailable}

  defp normalize_chapter_entry(%{id: id, title: title} = entry)
       when is_binary(id) and is_binary(title) do
    if String.trim(id) != "" and String.trim(title) != "",
      do: Map.take(entry, [:id, :title, :seq, :has_prose]),
      else: nil
  end

  defp normalize_chapter_entry(_entry), do: nil

  defp request_plan_with_meta(run, provider_execution, snapshot, spec, tool_name, meta_fun) do
    binding = get_in(spec, [:scope, :operation, :direct_prose_binding])

    case prepare_bound_plan(run, snapshot, spec, binding) do
      {:ok, ir} ->
        input =
          spec
          |> Map.take([:author_text, :source_input_ref])
          |> Map.put(:revision_cursor, get_in(spec, [:scope, :operation, :resume_index]))

        execute_plan(ir, run, provider_execution, snapshot, tool_name, meta_fun, {binding, input})

      {:error, reason} ->
        {:error, reason,
         %{
           provider_call_count: 0,
           judgment_transcript: get_in(snapshot, [:stage_state, :judgment_transcript])
         }}
    end
  end

  defp prepare_bound_plan(run, snapshot, spec, binding) do
    # 已由判断进入专业正文 profile 的初始目标必须有同源通过回执；不能在恢复失败后重新猜意图。
    required? =
      run.profile_ref == "prose_drafting_with_quality_v1" and run.goal.version == 1 and
        map_get(map_get(run.authority_scope, :profile_selection), :source) == "judgment_loop"

    if required? and is_nil(binding),
      do: {:error, :direct_prose_binding_required},
      else: AuthoringOperation.prepare(run, snapshot, spec)
  end

  defp execute_plan(ir, run, provider_execution, snapshot, tool_name, meta_fun, {binding, input}) do
    {ir, expected_tools} = revision_tools(ir, tool_name)
    input = Map.put(input, :options, capabilities: allowed_targets(run))

    case plan_execution(provider_execution, snapshot, :planner) do
      {:ok, execution} ->
        {parsed, session} =
          NativeToolExchange.run(
            ir,
            execution,
            expected_tools,
            fn result, _attempt, request ->
              run
              |> parse_plan_response(tool_name, result, request, binding, input)
              |> validate_revision_prefix(run, input.revision_cursor)
            end,
            &exchange_error/2,
            tool_choice: "auto",
            retry_transport: true,
            feedback: &plan_feedback(&1, run, tool_name),
            on_retry: &on_plan_retry/3
          )

        finish_plan(parsed, session, meta_fun)

      {:error, reason} ->
        {:error, reason, AuthoringOperation.metadata(%{request_ir: ir, provider_call_count: 0})}
    end
  end

  defp revision_tools(ir, @revision_tool_name) do
    tools = NovelApplication.JudgmentToolContract.tools(:plan_revision)
    {RequestIR.add_tools(ir, tools), Enum.map(tools, & &1.name)}
  end

  defp revision_tools(ir, tool_name), do: {ir, tool_name}

  defp parse_plan_response(run, tool_name, result, request, binding, input) do
    case {tool_name, map_get(result, :tool_calls)} do
      {@revision_tool_name, [call]} ->
        if map_get(call, :name) in ["ask_author", "report_capability_gap"] do
          parse_revision_stop(result, request, input)
        else
          parse_plan_result(run, tool_name, result, request, binding)
        end

      _ ->
        parse_plan_result(run, tool_name, result, request, binding)
    end
  end

  defp parse_revision_stop(result, request, input) do
    case NovelApplication.JudgmentProtocol.decode_revision_stop(result, request, input) do
      {:ok, judgment} -> %{status: :ok, judgment: judgment}
      {:error, reason} -> rejected_plan(reason)
    end
  end

  @doc "消费单一模型计划调用；初始路由提议可校验目标 profile，绝不替换当前 run 授权。"
  def plan_from_result(run, result, opts \\ []) do
    {profile_ref, tools} =
      Keyword.get(opts, :proposal) || {run.profile_ref, AgentRun.allowed_tools(run)}

    targets = allowed_targets(profile_ref, tools)

    with {:ok, parsed} <- parse_tool_call_result(result, @draft_tool_name),
         {:ok, intent_default} <- validate_writing_intents(parsed, "safe_append_inline"),
         {:ok, plan} <- build_plan(run, parsed),
         :ok <-
           validate_plan_targets(run, plan, targets ++ inline_prepared_targets(plan, profile_ref)),
         {:ok, text} <- resolve_narrative(result, parsed),
         {:ok, binding} <- narrative_source(result, text, @draft_tool_name) do
      {:ok, plan,
       %{
         provider_call_count: 0,
         summary: text,
         author_narrative_source: binding,
         reason_codes: reason_codes(parsed),
         confidence: confidence(parsed),
         authoring_intent_default: intent_default
       }}
    end
  end

  defp plan_execution(provider_execution, snapshot, purpose) do
    execution =
      provider_execution
      |> Execution.with_purpose(purpose)
      |> Execution.with_content_visibility(:developer)
      |> ProviderActivityProjector.with_stage_sink(snapshot,
        purpose: :planner,
        content_visibility: :developer
      )

    case Execution.result_fn(execution) do
      result_fn when is_function(result_fn, 1) -> {:ok, execution}
      nil -> {:error, :provider_execution_required}
      other -> {:error, {:invalid_plan_draft_provider, other}}
    end
  end

  defp parse_plan_result(run, tool_name, result, request, binding) do
    with {:ok, parsed} <- parse_tool_call_result_detailed(result, tool_name),
         {:ok, reasoning} <- resolve_narrative(result, parsed),
         {:ok, intent_default} <-
           validate_writing_intents(parsed, prior_intent_rejection(parsed, tool_name, request)),
         {:ok, plan} <- build_plan(run, parsed),
         :ok <- validate_plan_targets(run, plan),
         :ok <- AgentPlanSourceBinding.validate_direct_prose_plan(plan, binding),
         {:ok, binding} <- narrative_source(result, reasoning, tool_name) do
      %{
        status: :ok,
        plan: plan,
        meta: %{
          summary: reasoning,
          author_narrative_source: binding,
          reason_codes: reason_codes(parsed),
          confidence: confidence(parsed),
          authoring_intent_default: intent_default
        }
      }
    else
      {:error, reason} -> rejected_plan(reason)
    end
  end

  defp rejected_plan(reason) do
    %{
      status: :error,
      reason: reason,
      error: %{code: "agent_plan_protocol_violation", reason: reason}
    }
  end

  defp exchange_error("provider_error", reason),
    do: %{status: :error, reason: reason, error: %{code: "provider_error"}}

  defp exchange_error("provider_response_unexpected", result),
    do: exchange_error("provider_error", {:invalid_plan_draft_result, result})

  defp exchange_error("unexpected_tool_calls", %{received_count: 1}),
    do: rejected_plan(:invalid_plan_tool_arguments)

  defp exchange_error("unexpected_tool_calls", %{received_count: count}),
    do: rejected_plan({:native_tool_call_count_invalid, count})

  defp exchange_error("native_tool_call_required", _detail),
    do: rejected_plan(:native_tool_call_required)

  defp exchange_error("invalid_request_ir", reason),
    do: exchange_error("provider_error", {:invalid_request_ir, reason})

  defp exchange_error(_code, reason), do: rejected_plan(reason)

  defp finish_plan(%{status: :ok, judgment: judgment}, session, _meta_fun) do
    meta = AuthoringOperation.complete(session, "judgment_validated", %{action: judgment.action})
    {:halt, judgment, meta}
  end

  defp finish_plan(%{status: :ok, plan: plan, meta: meta}, session, meta_fun) do
    operation =
      AuthoringOperation.complete(session, "agent_plan_validated", %{
        plan_ref: plan.plan_id,
        plan_version: plan.version,
        authoring_intent_default: meta.authoring_intent_default
      })

    {:ok, plan, meta_fun.(plan, Map.merge(meta, operation))}
  end

  defp finish_plan(
         %{status: :error, error: %{code: "provider_error"}, reason: reason},
         session,
         _meta_fun
       ),
       do: {:error, reason, AuthoringOperation.metadata(session)}

  defp finish_plan(%{status: :error, reason: reason}, session, _meta_fun) do
    NovelTelemetry.LogEmit.emit(:plan_draft, :output_validation, :done, %{
      outcome: "rejected",
      reason: inspect(reason)
    })

    {:error, {:agent_plan_protocol_violation, public_reason(reason)},
     AuthoringOperation.metadata(session)}
  end

  defp public_reason({:invalid_plan_tool_arguments, _errors}), do: :invalid_plan_tool_arguments
  defp public_reason(reason), do: reason

  defp on_plan_retry(kind, reason, _attempt) do
    NovelTelemetry.LogEmit.emit(:plan_draft, :retry, :start, %{
      stage: :structure,
      family: if(kind == :provider, do: :provider_error, else: :correction),
      reason: inspect(reason) |> String.slice(0, 200)
    })
  end

  # 作者说明只来自本次计划工具；第二份正文必须纠错，不能按优先级吞掉。
  defp resolve_narrative(provider_result, parsed) do
    content = map_get(provider_result, :content)
    text = map_get(parsed, :author_reasoning)

    cond do
      content not in [nil, ""] ->
        {:error, :author_narrative_content_conflict}

      not is_binary(text) or String.trim(text) == "" ->
        {:error, :reasoning_text_required}

      true ->
        with :ok <- Text.validate_narrative(text),
             do: {:ok, text}
    end
  end

  defp draft_meta(_plan, meta), do: meta

  defp revision_meta(plan, meta, revision_reason, cursor) do
    plan_version = plan.version || 1

    meta
    |> Map.put(:agent_plan_cursor, cursor)
    |> Map.put(:evaluation_of_last, %{
      advanced: false,
      plan_holds: false,
      new_constraint: revision_reason
    })
    |> Map.put(:plan_revision, %{
      plan_version: plan_version,
      revision_reason: revision_reason
    })
    |> Map.update(:reason_codes, ["agent_plan_revised"], fn codes ->
      ["agent_plan_revised" | string_list(codes)]
      |> Enum.uniq()
    end)
  end

  defp build_plan(%AgentRun{} = run, parsed) when is_map(parsed) do
    raw_steps = plan_steps(parsed)

    with :ok <- validate_plan_fields(raw_steps) do
      steps =
        raw_steps
        |> Enum.with_index(1)
        |> Enum.map(fn {step, index} -> normalize_plan_step(step, index) end)
        |> Enum.map(&bind_author_draft_target(run, &1))

      AgentPlan.new(%{
        plan_id: run.plan_ref || "ap_#{run.run_id}",
        run_ref: run.run_id,
        version: run.plan_version,
        goal_version: run.goal.version,
        steps: steps
      })
    end
  end

  defp validate_plan_fields(steps) do
    Enum.reduce_while(steps, :ok, fn step, :ok ->
      target = map_get(step, :target_tool_ref)

      result =
        with :ok <- ToolOutputContract.validate_world_artifact_field(target, step),
             do:
               AgentPlanToolContract.validate_prose_parameters(target, step,
                 allow_missing_intent: true
               )

      case result do
        :ok -> {:cont, :ok}
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  # T3（UA01）T3′：修订计划的已完成前缀确定性校验（不合并、不恢复 revised_tail）。
  #
  # 现行 prompt 契约要求模型给出「完整修订计划，保留已完成前缀」；此前缀只由
  # prompt 与 cursor 约束。这里补确定性校验：已完成步骤（run.completed_step_refs
  # 对应当前 plan 前缀）的身份字段必须逐项保留，否则返回结构错误走既有纠错重试。
  # 校验不改变计划结构，因此不影响 runtime cursor/耗尽判定。
  @doc false
  @spec validate_completed_prefix(AgentRun.t(), AgentPlan.t()) :: :ok | {:error, term()}
  def validate_completed_prefix(
        %AgentRun{plan: %AgentPlan{steps: current_steps}} = run,
        %AgentPlan{} = revised
      ) do
    completed_count = min(length(run.completed_step_refs || []), length(current_steps))
    completed = Enum.take(current_steps, completed_count)
    revised_steps = List.wrap(revised.steps)

    cond do
      completed == [] ->
        :ok

      length(revised_steps) <= completed_count ->
        {:error, :completed_prefix_changed}

      same_prefix?(completed, revised_steps, completed_count) ->
        :ok

      true ->
        {:error, :completed_prefix_changed}
    end
  end

  def validate_completed_prefix(_run, %AgentPlan{}), do: :ok

  defp same_prefix?(_completed, _revised_steps, 0), do: true

  defp same_prefix?(completed, revised_steps, count) do
    revised_steps
    |> Enum.take(count)
    |> Enum.zip(completed)
    |> Enum.all?(fn {revised_step, completed_step} ->
      prefix_identity(revised_step) == prefix_identity(completed_step)
    end)
  end

  defp prefix_identity(step) when is_map(step) do
    {
      Map.get(step, :step_id),
      Map.get(step, :kind),
      Map.get(step, :target_tool_ref),
      AgentNextStepDecision.execution_parameters(step),
      Map.get(step, :write_intent),
      Map.get(step, :risk_hint),
      Map.get(step, :exploration_query)
    }
  end

  defp prefix_identity(step), do: step

  defp plan_steps(parsed) do
    cond do
      is_list(map_get(parsed, :steps)) ->
        map_get(parsed, :steps)

      is_map(map_get(parsed, :plan)) and is_list(map_get(map_get(parsed, :plan), :steps)) ->
        map_get(map_get(parsed, :plan), :steps)

      true ->
        []
    end
  end

  defp normalize_plan_step(step, index) when is_map(step) do
    target = map_get(step, :target_tool_ref)

    %{
      step_id: nonblank(map_get(step, :step_id)) || "plan_step_#{index}",
      kind: map_get(step, :kind) || kind_for_target(target),
      status: :pending,
      description: nonblank(map_get(step, :description)) || "执行计划步骤 #{index}",
      success_criteria: string_list(map_get(step, :success_criteria)),
      depends_on: string_list(map_get(step, :depends_on)),
      target_tool_ref: nonblank(target),
      artifact_type: map_get(step, :artifact_type),
      write_intent: write_intent(step, target),
      risk_hint: risk_hint(step),
      exploration_query: nonblank(map_get(step, :exploration_query))
    }
    |> Map.merge(AgentPlanToolContract.prose_parameters(step))
  end

  defp normalize_plan_step(_step, index) do
    %{
      step_id: "plan_step_#{index}",
      kind: :explore,
      status: :pending,
      description: "执行计划步骤 #{index}",
      success_criteria: [],
      depends_on: [],
      target_tool_ref: nil,
      artifact_type: nil,
      write_intent: :none,
      risk_hint: :low,
      authoring_intent: nil,
      target_chapter: nil,
      target_chapter_ref: nil,
      requested_chapter_raw: nil,
      target_word_count: nil,
      exploration_query: nil
    }
  end

  defp kind_for_target("prose_writing"), do: :act
  defp kind_for_target(_target), do: :explore

  defp write_intent(_step, "prose_writing"), do: :tentative

  defp write_intent(step, _target),
    do: if(map_get(step, :write_intent) == "tentative", do: :tentative, else: :none)

  defp risk_hint(step) do
    case map_get(step, :risk_hint) do
      value when value in [:low, :medium, :high] -> value
      "medium" -> :medium
      "high" -> :high
      _ -> :low
    end
  end

  # M0 狗粮缺陷修复（2026-07-19）：live 模型把 authoring_intent 当自由文本填中文
  # 短语（"自然衔接前文，推进本章情节"），域层归一化静默吞成 nil → 续写请求被坐标
  # 成 first_draft → 覆盖已采纳正文（748→432 字数倒退实锤）。在归一化吞掉之前按
  # 原始值校验：prose_writing 步的 authoring_intent 非枚举即结构不合法（携带原因
  # 重试一次，仍坏诚实失败）——不猜测语义映射。
  @writing_intent_values [nil, "", "none", "continuation", "rewrite"]

  # D7/M10: explicit invalid intent always fails; omission is optional metadata
  # with a safe append default. For a standalone plan exchange, first give the
  # model feedback; only a matching prior rejected plan in this operation permits
  # the fallback. Inline judgment has no independent plan exchange.
  defp validate_writing_intents(parsed, intent_default) do
    steps = get_in(RequestIR.json_value(parsed), ["plan", "steps"]) || []
    prose_steps = Enum.filter(steps, &(map_get(&1, :target_tool_ref) == "prose_writing"))
    missing = Enum.reject(prose_steps, &authoring_intent_key?/1)

    invalid =
      prose_steps
      |> Enum.filter(&(map_get(&1, :authoring_intent) not in @writing_intent_values))
      |> Enum.map(&map_get(&1, :authoring_intent))

    cond do
      invalid != [] ->
        {:error,
         {:invalid_authoring_intent,
          "authoring_intent 只能取 continuation / rewrite / null（枚举，非描述文字），收到：#{inspect(Enum.uniq(invalid))}"}}

      missing != [] and is_nil(intent_default) ->
        {:error,
         {:missing_authoring_intent,
          "prose_writing 步必须显式携带 authoring_intent 键（continuation / rewrite / null），本次有 #{length(missing)} 步缺该键"}}

      missing != [] ->
        NovelTelemetry.LogEmit.emit(:plan_draft, :authoring_intent_degrade, :done, %{
          missing_steps: length(missing),
          reason: intent_default
        })

        {:ok, intent_default}

      true ->
        {:ok, nil}
    end
  end

  defp prior_intent_rejection(parsed, tool_name, request) do
    arguments = RequestIR.json_value(parsed)

    blocks =
      request.messages
      |> Enum.reverse()
      |> Enum.take_while(&(&1.role != "scope_update"))
      |> Enum.flat_map(& &1.blocks)

    rejected_ids =
      for %{
            type: "validation_result",
            status: "failed",
            call_id: id,
            detail: %{"kind" => "missing_authoring_intent"}
          } <- blocks,
          into: MapSet.new(),
          do: id

    if Enum.any?(blocks, fn
         %{type: "tool_call", name: ^tool_name, arguments: ^arguments, call_id: id} ->
           MapSet.member?(rejected_ids, id)

         _ ->
           false
       end),
       do: "safe_append_after_rejection"
  end

  defp authoring_intent_key?(step) when is_map(step),
    do: Map.has_key?(step, :authoring_intent) or Map.has_key?(step, "authoring_intent")

  defp authoring_intent_key?(_step), do: false

  defp bind_author_draft_target(
         run,
         %{target_tool_ref: "prose_writing", target_chapter_ref: nil} = step
       ) do
    case AgentRun.author_draft_chapter_ref(run) do
      nil -> step
      ref -> %{step | target_chapter_ref: ref}
    end
  end

  defp bind_author_draft_target(_run, step), do: step

  # Only the existing inline-read branch can omit already prepared steps.
  # A mixed plan, or a plan without any actual reads, executes via the profile.
  defp inline_prepared_targets(plan, profile_ref) do
    case NovelApplication.ExplorationPolicy.inline_plan_steps(plan) do
      [_ | _] = reads ->
        (plan.steps -- reads)
        |> Enum.map(& &1.target_tool_ref)
        |> Enum.filter(&(&1 in (plan_step_targets(profile_ref) || [])))

      _ ->
        []
    end
  end

  defp validate_plan_targets(%AgentRun{} = run, %AgentPlan{steps: steps}, targets \\ nil) do
    allowed = MapSet.new(targets || allowed_targets(run))

    invalid =
      steps
      |> Enum.map(& &1.target_tool_ref)
      |> Enum.filter(&(is_nil(&1) or not MapSet.member?(allowed, &1)))

    bound = AgentRun.author_draft_chapter_ref(run)

    cond do
      invalid != [] ->
        {:error, {:plan_step_target_not_allowed, Enum.uniq(invalid)}}

      bound &&
          Enum.any?(
            steps,
            &(&1.target_tool_ref == "prose_writing" and &1.target_chapter_ref != bound)
          ) ->
        {:error, :author_draft_target_mismatch}

      true ->
        :ok
    end
  end

  # Profile 的机械执行目标与当前 run 的业务权限相互独立。
  # 内部准备及只读探索由各自边界授权，不因此获得业务工具的执行资格。
  defp allowed_targets(%AgentRun{} = run),
    do: allowed_targets(run.profile_ref, AgentRun.allowed_tools(run))

  defp allowed_targets(profile_ref, tools) do
    internal = internal_observation_steps(profile_ref)

    case plan_step_targets(profile_ref) do
      targets when is_list(targets) ->
        exploration = NovelApplication.ExplorationService.tool_names()
        Enum.filter(targets, &(&1 in tools or &1 in internal or &1 in exploration))

      nil ->
        Enum.uniq(tools ++ internal)
    end
  end

  # B39 CP1：检索步（共享 ExplorationStep，0 provider 调用）；不得为单一要素加专用分支。
  defp plan_step_targets("prose_drafting_with_quality_v1"),
    do: [
      "context_assemble",
      "chapter_mission",
      "prose_search",
      "chapter_read",
      "archive_read",
      "memory_recall",
      "prose_writing"
    ]

  defp plan_step_targets("character_design_with_context_v1"),
    do: ["character_roster", "character_design"]

  defp plan_step_targets("plot_outline_with_context_v1"),
    do: ["context_assemble", "plot_outline"]

  defp plan_step_targets("character_evolution_with_context_v1"),
    do: ["context_assemble", "character_evolution"]

  defp plan_step_targets("world_building_with_context_v1"),
    do: ["context_assemble", "world_building"]

  # CP4（ADR-0025 决策 2 计划按需）：判断①判"复杂"时的跨能力真计划——
  # 能力目录为可选目标集，步序由模型按作者请求的实际阶段制定。
  # CP5b：计划内检索步（探索目录同源；执行为内联只读 0 调用）。
  defp plan_step_targets("judgment_plan_v1"),
    do: [
      "context_assemble",
      "character_roster",
      "prose_search",
      "chapter_read",
      "archive_read",
      "memory_recall",
      "character_design",
      "character_evolution",
      "plot_outline",
      "world_building",
      "prose_writing"
    ]

  defp plan_step_targets("readonly_batch_context_v1"), do: ["readonly_batch"]
  defp plan_step_targets("ledger_reconciliation_v1"), do: ["ledger_reconcile"]

  defp plan_step_targets("prose_revision_from_findings_v1"),
    do: ["revision_prepare", "revision_plan", "prose_writing", "revision_finalize"]

  defp plan_step_targets(_profile_ref), do: nil

  defp planner_scope(run, snapshot, chapters) do
    {facts, coverage, omissions} = chapter_scope(chapters, run)
    binding = AgentPlanSourceBinding.direct_prose_binding(run, snapshot)

    %{
      goal: run.goal,
      facts: facts,
      operation:
        %{
          profile_ref: run.profile_ref,
          plan_step_targets: allowed_targets(run),
          draft_chapter_ref: AgentRun.author_draft_chapter_ref(run),
          internal_observation_steps: internal_observation_steps(run.profile_ref),
          current_plan_version: run.plan_version,
          next_plan_version: next_plan_version(run),
          stage_state_keys: stage_state_keys(snapshot)
        }
        |> then(fn operation ->
          if binding, do: Map.put(operation, :direct_prose_binding, binding), else: operation
        end),
      coverage: coverage,
      omissions: omissions
    }
  end

  defp chapter_scope(%{status: :complete, entries: entries}, run) do
    {listed, omitted} = NovelApplication.ChapterListBudget.project_entries(entries, run.goal.text)

    chapters =
      Enum.map(listed, fn entry ->
        Map.merge(entry, %{ref: "chapter:" <> entry.id, work_id: run.work_id})
      end)

    coverage = %{
      chapters: %{
        status: if(omitted == 0, do: "complete", else: "partial"),
        returned: length(listed),
        total: length(entries)
      }
    }

    omissions =
      if omitted == 0,
        do: [],
        else: [%{source: "chapters", reason: "budget_limited", count: omitted}]

    {%{chapters: chapters}, coverage, omissions}
  end

  defp chapter_scope(%{status: :unavailable}, _run),
    do: {%{}, %{chapters: %{status: "unavailable"}}, []}

  # Cursor describes navigation, not proof of a completed creative obligation.
  defp revision_cursor(run, snapshot) do
    if map_get(run.plan, :goal_version) == run.goal.version do
      cursor =
        NovelApplication.AgenticNextStepPlanner.plan_cursor(Map.get(snapshot, :stage_state))

      missing =
        for {step, nil} <-
              NovelApplication.AgentObservationAssembler.delivery_matches(run, snapshot),
            do: map_get(step, :step_id)

      run.plan
      |> map_get(:steps)
      |> List.wrap()
      |> Enum.find_index(&(map_get(&1, :step_id) in missing))
      |> case do
        nil -> cursor
        index -> min(cursor, index)
      end
    else
      0
    end
  end

  defp validate_revision_prefix(%{status: :ok, plan: plan} = result, run, cursor)
       when is_integer(cursor) do
    current = List.wrap(map_get(run.plan, :steps))

    if length(plan.steps) >= cursor and
         same_prefix?(Enum.take(current, cursor), plan.steps, cursor),
       do: result,
       else: rejected_plan(:completed_prefix_changed)
  end

  defp validate_revision_prefix(result, _run, _cursor), do: result

  defp revision_scope(scope, run, snapshot, reason) do
    {context, coverage, omissions} = observation_context(snapshot)

    scope
    |> Map.put(:context, context)
    |> Map.update!(
      :operation,
      &Map.merge(&1, %{
        revision_reason: reason,
        current_plan: current_plan(run),
        resume_index: revision_cursor(run, snapshot)
      })
    )
    |> Map.update!(:coverage, &Map.merge(&1, coverage))
    |> Map.update!(:omissions, &(&1 ++ omissions))
  end

  defp operation_spec(run, snapshot, chapters, kind, revision_reason, opts) do
    tool_name = if kind == :draft, do: @draft_tool_name, else: @revision_tool_name
    scope = planner_scope(run, snapshot, chapters)

    scope =
      if kind == :revision, do: revision_scope(scope, run, snapshot, revision_reason), else: scope

    base_refs =
      Enum.map(Map.get(scope.facts, :chapters, []), &Map.take(&1, [:ref, :version]))

    %{
      role: tool_name,
      instructions: planner_instructions(kind, tool_name, run),
      scope: scope,
      tool: plan_tool(tool_name),
      source_refs: planner_source_refs(scope, base_refs),
      base_refs: base_refs,
      versions: %{"goal_version" => run.goal.version, "plan_version" => run.plan_version},
      # VS-00L §3.2（裁决 A）：版本引用进入 canonical system 前缀。
      system_versions: %{
        constitution_version: NovelApplication.AuthoringTaskPolicy.version(),
        output_protocol_version: NovelApplication.JudgmentToolContract.version()
      },
      author_text: Keyword.get(opts, :author_text),
      source_input_ref: Keyword.get(opts, :source_input_ref)
    }
  end

  defp planner_source_refs(scope, base_refs) do
    observation_refs =
      for observation <- get_in(scope, [:context, :observations]) || [],
          ref <- [observation.observation_id | observation.evidence_refs],
          do: %{ref: ref}

    plan_refs =
      case get_in(scope, [:operation, :current_plan, :plan_ref]) do
        ref when is_binary(ref) -> [%{ref: ref}]
        _ -> []
      end

    Enum.uniq(base_refs ++ plan_refs ++ observation_refs)
  end

  defp planner_instructions(kind, tool_name, run) do
    role = if kind == :draft, do: "AgentRun 计划起草器", else: "AgentRun 计划修订器"
    heading = if kind == :draft, do: "计划要求", else: "修订要求"

    """
    本次你承担 #{role}的角色，只提出计划，不批准执行。
    #{AuthoringSemantics.shared_rules()}
    #{AuthoringSemantics.author_narrative_rules()}

    ## 可用能力说明
    #{step_catalog(run.profile_ref)}

    ## #{heading}
    #{plan_requirements(kind)}
    - 每个 PlanStep 必须有 target_tool_ref，且只能来自本轮 plan_step_targets；不在该列表中的能力不能作为独立步骤。
    - 能力目录中的「依赖」声明是硬约束：依赖步骤必须在使用它的步骤之前，不可省略。
    - prose_writing 步必须携带 authoring_intent / target_chapter / requested_chapter_raw / target_chapter_ref；作者点名章按 facts.chapters 精确复制 title，并逐字复制该条索引里的 ref。无法确定时填 null。
    - operation.draft_chapter_ref 非空时，该章由作者选定，prose_writing 不得改选；target_chapter_ref 可留空由应用绑定或复制同一 ref。
    - authoring_intent 只能取 continuation / rewrite / null（枚举，非描述文字）；作者要求接着写、继续写、往下写时必须填 continuation。
    - 作者明确篇幅诉求时 prose_writing 步携带 target_word_count 整数估计；没有诉求填 null。
    - operation.direct_prose_binding 存在时，其 intent、字数及已确定的目标参数来自当前真实判断；计划仅安排必要探索、使命及执行步骤，不能改选这些参数。非 prose_writing 步不提供正文参数字段（包括 null）。
    - 不执行步骤，不声称产物已经生成或采纳，不输出工具结果。

    ## 输出契约
    #{plan_output_instructions(kind, tool_name)}
    #{plan_argument_rules()}
    #{plan_arguments_contract(allowed_targets(run))}
    """
    |> String.trim()
  end

  defp plan_output_instructions(:draft, name),
    do: "仅调用 #{name} 给出完整计划，content 必须为 null 或空字符串。author_reasoning 是唯一作者可见说明，说明事实、安排及影响范围。"

  defp plan_output_instructions(:revision, name),
    do:
      "本次只选择一个工具：有可执行的修订计划时调用 #{name}，content 为空，author_reasoning 是唯一作者说明；需要作者裁决时调用 ask_author，仅 question 承载正文；能力缺口时调用 report_capability_gap，content 说明缺失效果。没有真实可推进步骤时不得捏造执行。不得把应用故障或预算停止伪造成作者问题。\n" <>
        NovelApplication.AuthoringTaskPolicy.capability_gap_guidance() <>
        "\n" <>
        NovelApplication.JudgmentToolContract.question_response_guidance()

  defp plan_requirements(:draft),
    do: "- 计划必须是当前作者目标的动态计划，不要复述固定模板。\n- 普通路径应覆盖完成目标所需最少步骤；不要添加纯收束模型调用。"

  defp plan_requirements(:revision),
    do:
      "- 当前目标版本与已有计划目标版本相同：输出完整修订计划，保留 operation.resume_index（从0开始）之前的已结算前缀步骤；从该位置修订当前仍未完成的实际义务。\n- 如果计划已走完但完成条件未满足，必须补足能够让运行继续取得真实进展的最少步骤。\n- 当前目标版本与已有计划目标版本不同：输出新目标的完整实际计划，从自身第一步开始；旧计划和旧产出仅作历史参考，不把旧结算步骤当作新目标已完成义务。\n- 仅复用仍具资格的现有材料和准备成果；不具资格的依赖必须重新列入计划，不能绕过实际执行门。"

  defp step_catalog("judgment_plan_v1") do
    """
    - context_assemble | explore | 读取当前作品上下文；建议作为首步
    - character_roster | explore | 读取当前已确认角色阵容（只读查询）
    - prose_search | explore | 全文检索已采纳正文（exploration_query 填检索词）
    - chapter_read | explore | 读取某一章的设计计划、章摘要与已采纳正文（exploration_query 填作品目录里的真实章标题、原样复制；长章分页时按观察里的【续读】提示用 JSON {"chapter":"<章标题>","offset":<下页起点>} 续读）
    - archive_read | explore | 读取作品档案面（exploration_query 填 profile｜characters｜foreshadowing｜rules｜stats｜current_state｜relationships｜preferences 之一）
    - memory_recall | explore | 检索治理记忆（exploration_query 填检索词）
    - character_design | act | 设计新角色（产出待采纳候选）
    - character_evolution | act | 推进已有角色的演化记忆（产出待采纳草稿）
    - plot_outline | act | 规划章节大纲（产出待采纳草稿）
    - world_building | act | 设计世界观设定、伏笔或规则（产出待采纳候选）
    - prose_writing | act | 写或续写章节正文（产出待采纳草稿）

    按作者请求的实际阶段排步：只排完成这条请求所需的能力步，先读后写，
    前后依赖用 depends_on 表达；不要为单一产物的请求排多余步骤。
    检索步（prose_search/chapter_read/archive_read/memory_recall）必须携带
    exploration_query；非检索步该字段填 null。
    """
  end

  defp step_catalog("prose_drafting_with_quality_v1") do
    """
    - context_assemble | explore | 读取正文写作上下文
    - prose_search | explore | 检索已采纳正文；必须携带 exploration_query
    - chapter_read | explore | 读取指定章节正文/摘要；必须携带 exploration_query
    - archive_read | explore | 读取作品档案/统计；必须携带 exploration_query
    - memory_recall | explore | 检索已确认记忆；必须携带 exploration_query
    - chapter_mission | explore | 写前推理：按本章计划与作品脉络/进度推导本章使命（必排在 prose_writing 之前，prose_writing 依赖它）
    - prose_writing | act | 生成正文草稿并触发质量复核
    """
  end

  defp step_catalog("character_design_with_context_v1") do
    """
    - character_roster | explore | 读取当前角色阵容
    - character_design | act | 基于角色阵容生成待采纳角色候选
    """
  end

  defp step_catalog("plot_outline_with_context_v1") do
    """
    - context_assemble | explore | 读取章节大纲规划上下文
    - plot_outline | act | 生成章节大纲草稿
    """
  end

  defp step_catalog("character_evolution_with_context_v1") do
    """
    - context_assemble | explore | 读取角色演化上下文
    - character_evolution | act | 生成角色演化记忆草稿
    """
  end

  defp step_catalog("world_building_with_context_v1") do
    """
    - context_assemble | explore | 读取世界设定上下文
    - world_building | act | 生成世界设定、伏笔或规则草稿
    """
  end

  defp step_catalog("readonly_batch_context_v1") do
    """
    - readonly_batch | explore | 并行读取并汇总只读上下文；不得写入作品或生成候选
    """
  end

  defp step_catalog("ledger_reconciliation_v1") do
    """
    - ledger_reconcile | act | 机械执行全书审读并物化审读报告（对照设计与五条脉络；规则判定由系统机械完成，不得改写设定或正文）
    """
  end

  defp step_catalog("prose_revision_from_findings_v1") do
    """
    - revision_prepare | explore | 读取待修订草稿和质量发现
    - revision_plan | explore | 构造修订 MicroPlan 并重新经过 Orchestrator gate
    - prose_writing | act | 基于修订计划生成 sibling tentative 修订草稿
    - revision_finalize | explore | 汇总修订候选给作者；不得自动采纳或写入作品事实
    """
  end

  defp step_catalog(_profile_ref), do: "- allowed_tool | act | 执行一个允许能力"

  defp internal_observation_steps("prose_drafting_with_quality_v1"),
    do: ["context_assemble", "chapter_mission"]

  defp internal_observation_steps("judgment_plan_v1"),
    do: ["context_assemble"]

  defp internal_observation_steps("prose_revision_from_findings_v1"),
    do: ["revision_prepare", "revision_plan", "revision_finalize"]

  defp internal_observation_steps("plot_outline_with_context_v1"), do: ["context_assemble"]
  defp internal_observation_steps("character_evolution_with_context_v1"), do: ["context_assemble"]
  defp internal_observation_steps("world_building_with_context_v1"), do: ["context_assemble"]
  defp internal_observation_steps(_profile_ref), do: []

  # P1 可达性：真实模型常把 arguments 只写成 {"plan":{...}}，漏掉另三个顶层必填字段。
  # 契约本身不改（schema 仍 required + additionalProperties=false）；prompt 给显式骨架，
  # 说明 plan 只是顶层字段之一，避免“只包 plan”的可达性缺口。
  defp plan_arguments_contract(targets) do
    """
    ### arguments JSON 骨架（顶层四字段缺一不可，plan 不是唯一包裹）
    本轮合法字段与能力目标的最小示例（按当前任务填写，不照抄占位）：
    #{plan_arguments_skeleton(targets)}
    """
    |> String.trim()
  end

  defp plan_argument_rules do
    """
    必须返回一个 JSON object，顶层同时包含 plan / author_reasoning / reason_codes / confidence：
    - plan 必须是 arguments 的一个顶层字段；只返回 {"plan":{...}} 会因缺少 author_reasoning / reason_codes / confidence 被校验拒绝。
    - plan.steps 每步必须含 step_id / kind / description / success_criteria / target_tool_ref；kind 只能是 explore 或 act。
    - artifact_type：#{ToolOutputContract.world_artifact_field_schema().description}
    - prose_writing 步必须在 step 对象里显式写 "authoring_intent" 键：continuation / rewrite / null（写新章也要有该键，不能省略）；同时带 target_chapter / requested_chapter_raw / target_chapter_ref，无值填 null。
    - author_reasoning 是作者可见计划说明原文；reason_codes 是字符串数组；confidence 是 0..1 数字。
    - 不要加额外顶层字段，不要服务端补字段（系统不会替你补）。
    """
    |> String.trim()
  end

  defp plan_feedback(%{reason: reason}, run, tool_name) do
    targets = allowed_targets(run)

    narrative_requirement =
      case reason do
        :author_visible_narrative_invalid ->
          "作者说明含内部协议字段或内部身份。请在 author_reasoning 使用作者可读的角色名和章名重新说明，保持 content 为空。"

        :author_narrative_content_conflict ->
          "本次计划有两份作者正文。content 必须为 null 或空字符串，只在 author_reasoning 给出唯一完整说明；保留原任务、目标、来源与范围。"

        _ ->
          ""
      end

    message =
      """
      你上一次的 AgentRun 计划 tool call 无法被系统解析（#{inspect(reason)}）。请严格重新输出同一任务：
      #{narrative_requirement}
      - #{plan_feedback_choice(tool_name)} 如果选择计划工具，则按以下计划参数契约纠正：
      - arguments 是 JSON object，顶层只能是四个字段：plan / author_reasoning / reason_codes / confidence。
      - plan 只是其中一个顶层字段，不能只返回 {"plan":{...}}；四个顶层字段缺一不可，不要添加 status、title、body 等额外字段。
      - plan 只能是 {"steps": [PlanStep, ...]}；plan.steps 每步必须有 step_id / kind / description / success_criteria / target_tool_ref；kind 只能取 "explore" 或 "act"。
      - artifact_type：#{ToolOutputContract.world_artifact_field_schema().description}
      - prose_writing 步必须显式携带 authoring_intent（continuation / rewrite / null）；target_chapter / requested_chapter_raw / target_chapter_ref 无值填 null。
      - 检索步（prose_search/chapter_read/archive_read/memory_recall）可带 exploration_query 字符串；非检索步填 null 或省略。
      - 合法最小骨架（按当前任务填写，不照抄占位）：
        #{plan_arguments_skeleton(targets)}
      #{targets_guidance(targets)}#{shape_guidance(reason, tool_name)}#{field_guidance(reason)}
      """
      |> String.trim()

    %{
      reason_code: "agent_plan_protocol_violation",
      detail: %{
        correction: message,
        reason: inspect(reason),
        kind: if(match?({:missing_authoring_intent, _}, reason), do: "missing_authoring_intent")
      },
      message: message
    }
  end

  defp plan_feedback_choice(@revision_tool_name),
    do:
      "只选择 agent_plan_revision、ask_author、report_capability_gap 之一，按所选工具的声明给出参数；不得附加第二个工具或第二份正文。"

  defp plan_feedback_choice(name),
    do: "必须调用 #{name} 一次（function name 必须是 #{name}，不能把 auto 当 function name）。"

  # 纠错骨架必须包含 prose_writing 步的 authoring_intent（写新章也必须显式 null），
  # 否则模型照抄骨架仍会 missing_authoring_intent。
  defp plan_arguments_skeleton(targets) do
    skeleton_target = List.first(targets) || "context_assemble"

    steps =
      [plan_step_skeleton("s1", "explore", skeleton_target, [])] ++
        if "prose_writing" in List.wrap(targets) do
          [
            plan_step_skeleton("s2", "act", "prose_writing", [
              {"write_intent", "tentative"},
              {"authoring_intent", "continuation"},
              {"target_chapter", "..."},
              {"requested_chapter_raw", nil},
              {"target_chapter_ref", nil}
            ])
          ]
        else
          []
        end

    Jason.encode!(%{
      "plan" => %{"steps" => steps},
      "author_reasoning" => "...",
      "reason_codes" => ["agent_plan_drafted"],
      "confidence" => 0.9
    })
  end

  defp plan_step_skeleton(step_id, kind, target, extra_fields) do
    Map.merge(
      %{
        "step_id" => step_id,
        "kind" => kind,
        "description" => "...",
        "success_criteria" => ["..."],
        "target_tool_ref" => target
      },
      Map.new(extra_fields)
    )
  end

  defp targets_guidance([]), do: ""

  defp targets_guidance(targets) do
    "\n- 本任务可用 plan_step_targets（target_tool_ref 只能取这些）：#{Enum.join(targets, "、")}"
  end

  defp field_guidance({:invalid_plan_tool_arguments, errors})
       when is_list(errors) and errors != [] do
    "\n- 上次被拒的具体字段问题（逐项修正）：\n" <>
      Enum.map_join(Enum.take(errors, 12), "\n", &"  - #{&1}")
  end

  defp field_guidance({:invalid_plan_tool_arguments, []}) do
    "\n- 上次 arguments 未返回具体字段差异；请按上面的顶层四字段与 plan.steps 必填字段重新逐项自检。"
  end

  defp field_guidance(_reason), do: ""

  defp shape_guidance(:native_tool_call_required, tool_choice) do
    "\n- 上次没有返回 native tool call：必须通过 tool_calls 返回 #{tool_choice}，arguments 是 JSON object（不要只输出 content/文本/XML）"
  end

  defp shape_guidance({:native_tool_call_count_invalid, 0}, tool_choice) do
    "\n- 上次没有返回 native tool call（tool_calls 为空）：必须通过 tool_calls 返回 #{tool_choice}，arguments 是 JSON object（不要只输出 content/文本）"
  end

  defp shape_guidance({:native_tool_call_count_invalid, count}, tool_choice) do
    "\n- 上次返回 #{count} 个 tool call；本次只返回 1 个 #{tool_choice}，不要附加其他工具"
  end

  defp shape_guidance(:json_object_required, _tool_choice) do
    "\n- arguments 必须是 JSON object（不是 JSON 字符串、不能套信封）"
  end

  defp shape_guidance(_reason, _tool_choice), do: ""

  defp parse_tool_call_result(provider_result, tool_name) do
    case parse_tool_call_result_detailed(provider_result, tool_name) do
      {:error, {:invalid_plan_tool_arguments, _errors}} -> {:error, :invalid_plan_tool_arguments}
      other -> other
    end
  end

  # task-30：结构纠正回执要携带具体字段指引，先拿到字段级错误再进入重试/终局。
  defp parse_tool_call_result_detailed(provider_result, tool_name) do
    with {:ok, parsed} <- tool_call_arguments(provider_result, tool_name) do
      require_json_object(parsed)
    end
  end

  defp tool_call_arguments(provider_result, tool_name) do
    provider_result
    |> map_get(:tool_calls)
    |> case do
      calls when is_list(calls) ->
        with {:ok, args} <- matching_tool_arguments(calls, tool_name),
             :ok <- AgentNarrativeSource.verify_tool_call(provider_result, hd(calls)),
             do: {:ok, args}

      _ ->
        {:error, :native_tool_call_required}
    end
  end

  defp matching_tool_arguments([call], tool_name) do
    args = map_get(call, :arguments)

    if map_get(call, :name) == tool_name and
         ToolArgumentSchema.valid?(args, NovelApplication.AgentPlanToolContract.schema()) do
      {:ok, args}
    else
      {:error,
       {:invalid_plan_tool_arguments,
        NovelApplication.AgentPlanToolContract.validation_errors(args)}}
    end
  end

  defp matching_tool_arguments(calls, _tool_name),
    do: {:error, {:native_tool_call_count_invalid, length(calls)}}

  defp require_json_object(parsed) when is_map(parsed), do: {:ok, parsed}
  defp require_json_object(_parsed), do: {:error, :json_object_required}

  defdelegate plan_tool(name \\ @draft_tool_name),
    to: NovelApplication.AgentPlanToolContract,
    as: :tool

  defp narrative_source(provider_result, summary, tool_name) do
    case AgentNarrativeSource.from_tool_call_narrative(provider_result, tool_name, summary) do
      {:ok, source} -> {:ok, source}
      {:error, reason} -> {:error, {:invalid_author_narrative_source, reason}}
    end
  end

  defp reason_codes(parsed), do: parsed |> map_get(:reason_codes) |> string_list()

  defp confidence(parsed) do
    case map_get(parsed, :confidence) do
      value when is_float(value) and value >= 0.0 and value <= 1.0 -> value
      value when is_integer(value) and value >= 0 and value <= 1 -> value * 1.0
      _ -> 1.0
    end
  end

  defp stage_state_keys(snapshot) do
    case map_get(snapshot, :stage_state) do
      stage_state when is_map(stage_state) ->
        stage_state |> Map.keys() |> Enum.map(&to_string/1) |> Enum.sort()

      _ ->
        nil
    end
  end

  defp current_plan(%AgentRun{plan: nil}), do: nil

  defp current_plan(%AgentRun{} = run) do
    %{
      plan_ref: run.plan_ref || map_get(run.plan, :plan_id),
      plan_version: run.plan_version || map_get(run.plan, :version),
      goal_version: map_get(run.plan, :goal_version),
      steps: Enum.map(plan_steps(run.plan), &plan_step_summary/1)
    }
  end

  defp plan_step_summary(step) when is_map(step) do
    %{
      step_id: map_get(step, :step_id),
      kind: step |> map_get(:kind) |> atom_string(),
      status: step |> map_get(:status) |> atom_string(),
      description: map_get(step, :description),
      success_criteria: string_list(map_get(step, :success_criteria)),
      depends_on: string_list(map_get(step, :depends_on)),
      target_tool_ref: map_get(step, :target_tool_ref),
      write_intent: step |> map_get(:write_intent) |> atom_string(),
      risk_hint: step |> map_get(:risk_hint) |> atom_string(),
      exploration_query: map_get(step, :exploration_query)
    }
    |> Map.merge(AgentNextStepDecision.execution_parameters(step))
    |> Map.update(:authoring_intent, nil, &atom_string/1)
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end

  # This context is bounded execution feedback, not the read-material source.
  # ExplorationStep / Judgment record their actual reads in AuthoringSession;
  # resurrecting their raw summaries here would bypass current qualification.
  # Keep other runtime observations (quality findings, tool outcomes, etc.).
  defp observation_context(%{observations: observations}) when is_list(observations) do
    observations =
      Enum.reject(observations, fn observation ->
        observation
        |> map_get(:structured_payload)
        |> map_get(:stage)
        |> atom_string() == "exploration_observed"
      end)

    listed = Enum.take(observations, -8)
    {projected, finding_omissions} = Enum.map_reduce(listed, [], &observation_scope/2)
    omitted = length(observations) - length(listed)

    coverage = %{
      observations: %{
        status: if(omitted == 0, do: "complete", else: "partial"),
        returned: length(listed),
        total: length(observations)
      }
    }

    omissions =
      if omitted == 0,
        do: finding_omissions,
        else: [
          %{source: "observations", reason: "budget_limited", count: omitted} | finding_omissions
        ]

    {%{observations: projected}, coverage, omissions}
  end

  defp observation_context(_snapshot),
    do: {%{}, %{observations: %{status: "not_read"}}, []}

  defp observation_scope(observation, omissions) do
    observation_id = map_get(observation, :observation_id)
    findings = observation |> map_get(:structured_payload) |> map_get(:findings) |> List.wrap()
    shown = Enum.take(findings, 5)
    {projected, truncated} = shown |> Enum.with_index(1) |> Enum.map_reduce([], &finding_scope/2)
    omitted = length(findings) - length(shown)

    detail = %{
      observation_id: observation_id,
      observation_type: observation |> map_get(:observation_type) |> atom_string(),
      summary: map_get(observation, :summary),
      evidence_refs: observation |> map_get(:evidence_refs) |> string_list(),
      findings: projected
    }

    finding_omissions =
      if omitted == 0,
        do: truncated,
        else: [%{source: "findings", reason: "budget_limited", count: omitted} | truncated]

    finding_omissions =
      Enum.map(finding_omissions, fn omission ->
        Map.update!(omission, :source, &"observation:#{observation_id}:#{&1}")
      end)

    {detail, omissions ++ finding_omissions}
  end

  defp finding_scope({finding, index}, omissions) do
    summary = map_get(finding, :summary)
    truncated? = is_binary(summary) and String.length(summary) > 240

    fields = %{
      quality_gate_ref: map_get(finding, :quality_gate_ref),
      gate: map_get(finding, :gate),
      severity: finding |> map_get(:severity) |> atom_string(),
      summary: if(truncated?, do: String.slice(summary, 0, 240), else: summary)
    }

    omissions =
      if truncated?,
        do: [
          %{
            source: "finding:#{index}:summary",
            reason: "budget_limited",
            returned: 240,
            total: String.length(summary)
          }
          | omissions
        ],
        else: omissions

    {Map.reject(fields, fn {_key, value} -> is_nil(value) end), omissions}
  end

  defp next_plan_version(%AgentRun{} = run) do
    case run.plan_version || map_get(run.plan, :version) do
      value when is_integer(value) and value > 0 -> value + 1
      _ -> 2
    end
  end

  defp atom_string(nil), do: nil
  defp atom_string(value) when is_atom(value), do: Atom.to_string(value)
  defp atom_string(value) when is_binary(value), do: value
  defp atom_string(_value), do: nil

  defp string_list(values) when is_list(values) do
    values
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp string_list(_values), do: []

  # B25 CP2b：只接受 `chapter:<uuid>`；模型复制错/留空 → nil（回退 title 唯一语义）。
  defp nonblank(nil), do: nil

  defp nonblank(value) do
    value
    |> to_string()
    |> String.trim()
    |> case do
      "" -> nil
      text -> text
    end
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil
end

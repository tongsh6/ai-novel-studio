defmodule NovelApplication.AgenticPlanDraftPlanner do
  @moduledoc """
  接收主 Agent 已实际返回的计划工具调用；绑定目标、版本、可用能力与作者可见说明。
  实际读取和创作仍须由当前运行单独准入。
  """
  require NovelTelemetry.LogEmit
  alias NovelApplication.{AgentNarrativeSource, AgentPlanToolContract, ExplorationService}
  alias NovelCommon.AuthorVisible.Text
  alias NovelCommon.Contracts.{ToolArgumentSchema, ToolOutputContract}
  alias NovelCommon.RequestIR
  alias NovelDomain.{AgentNextStepDecision, AgentPlan, AgentRun}

  @draft_tool_name "agent_plan_draft"
  @revision_tool_name "agent_plan_revision"

  @doc "消费单一模型计划调用；初始路由提议可校验目标 profile，绝不替换当前 run 授权。"
  def plan_from_result(run, result, opts \\ []) do
    {_profile, tools} =
      Keyword.get(opts, :proposal) || {run.profile_ref, AgentRun.allowed_tools(run)}

    targets = allowed_targets(run, tools)
    tool_name = Keyword.get(opts, :tool_name, @draft_tool_name)

    replaces_old_goal? =
      plan_steps(run.plan || %{}) != [] and
        map_get(run.plan, :goal_version) != run.goal.version

    plan_run =
      if tool_name == @revision_tool_name or replaces_old_goal?,
        do: %{run | plan_version: next_plan_version(run)},
        else: run

    with {:ok, parsed} <- parse_tool_call_result(result, tool_name),
         {:ok, intent_default} <- validate_writing_intents(parsed),
         {:ok, plan} <- build_plan(plan_run, parsed),
         :ok <-
           validate_plan_targets(run, plan, targets),
         {:ok, text} <- resolve_narrative(result, parsed),
         {:ok, binding} <- narrative_source(result, text, tool_name) do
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

  defp validate_writing_intents(parsed) do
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

      missing != [] ->
        NovelTelemetry.LogEmit.emit(:plan_draft, :authoring_intent_degrade, :done, %{
          missing_steps: length(missing),
          reason: "safe_append_inline"
        })

        {:ok, "safe_append_inline"}

      true ->
        {:ok, nil}
    end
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

  defp validate_plan_targets(%AgentRun{} = run, %AgentPlan{steps: steps}, targets) do
    allowed = MapSet.new(targets)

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

  defp allowed_targets(run, tools) do
    read_tools = ExplorationService.tool_names()
    creative = ~w(character_design character_evolution plot_outline world_building prose_writing)

    ["context_assemble" | read_tools] ++
      Enum.filter(creative, &(&1 in tools and &1 in AgentRun.allowed_tools(run)))
  end

  defp parse_tool_call_result(provider_result, tool_name) do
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
      {:error, :invalid_plan_tool_arguments}
    end
  end

  defp matching_tool_arguments(calls, _tool_name),
    do: {:error, {:native_tool_call_count_invalid, length(calls)}}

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

  @doc "Project the existing persisted plan without granting any step execution."
  def current_plan(%AgentRun{plan: nil}), do: nil

  def current_plan(%AgentRun{} = run) do
    %{
      plan_ref: run.plan_ref || map_get(run.plan, :plan_id),
      plan_version: run.plan_version || map_get(run.plan, :version),
      goal_version: map_get(run.plan, :goal_version),
      steps: Enum.map(plan_steps(run.plan), &plan_step_summary/1)
    }
  end

  @doc "Only a nonempty plan belonging to the current goal is active."
  def current_goal_plan(%AgentRun{} = run) do
    case current_plan(run) do
      %{goal_version: version, steps: [_ | _]} = plan
      when version == run.goal.version ->
        if map_get(run.plan, :run_ref) == run.run_id and
             map_get(run.plan, :version) == run.plan_version,
           do: plan

      _ ->
        nil
    end
  end

  def current_goal_plan(_run), do: nil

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

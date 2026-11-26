defmodule NovelApplication.ProseRevisionService do
  @moduledoc """
  VS-00E CP3：按质量发现重写（`revise_from_findings`）。

  作者在某个待采纳正文草稿的质量复核里选择按范围修订后，本服务：

  1. 从 source TurnResult 取出被修订的原草稿（标题 + 正文）与其归章 provenance；
  2. 取出作者所选的质量发现（缺省取全部可见发现）；
  3. 构造一次**独立的 prose_writing 调用**：原正文作为上下文、所选发现作为修订要求，
     要求模型仅针对这些问题改写、保留情节与作品事实；
  4. 把结果组装成一个**新的 tentative 修订草稿**，记录 `revision_base` / `revision_reason`
     / `quality_finding_refs` provenance。

  不变量（ADR-0020）：
  - 原草稿保留，修订草稿是另一个 tentative artifact，二者并存供作者对比；
  - 修订草稿**不自动采纳**，仍走既有 accept/discard/edit 采纳链；
  - 每次动作只产出**一个**修订候选；
  - 修订路径**不再自动触发质量评估**（不自我递归），避免 evaluator 无限重写。

  本服务只做编排：修订动作先构造 revision MicroPlan 并重新经过 ExecutionOrchestrator，
  再把带真实 decision_ref 的 ToolRequest 交给 agent 侧执行边界；组装走
  `ArtifactAssembler`，不直接写作品事实、不调用 Repo。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.AuthorizedToolExecutor
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.ArtifactAssembler
  alias NovelApplication.AuthoringOperation
  alias NovelApplication.AuthoringTaskBuilder
  alias NovelApplication.CapabilityRegistry
  alias NovelApplication.ExecutionOrchestrator
  alias NovelApplication.TraceWriter
  alias NovelApplication.TurnResultBuilder
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.Contracts.ToolResult
  alias NovelDomain.AuthorActionInput
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelDomain.OrchestratorDecision

  @prose_tool "prose_writing"

  @spec revise(map(), AuthorActionInput.t(), Execution.dependency()) ::
          {:ok, map(), map()} | {:error, String.t()}
  def revise(source_turn_result, %AuthorActionInput{} = action_input, provider_execution) do
    with {:ok, provider_execution} <- require_provider_execution(provider_execution),
         {:ok, prepared} <- prepare_revision(source_turn_result, action_input),
         {:ok, execution} <- plan_revision(source_turn_result, action_input),
         {:ok, result} <-
           execute_revision(
             source_turn_result,
             action_input,
             prepared,
             execution,
             provider_execution
           ) do
      {:ok, result.action_result, result.turn_result}
    end
  end

  @doc """
  Extracts the original prose draft and selected visible quality findings.
  """
  @spec prepare_revision(map(), AuthorActionInput.t()) :: {:ok, map()} | {:error, String.t()}
  def prepare_revision(source_turn_result, %AuthorActionInput{} = action_input) do
    with {:ok, original} <- original_prose(source_turn_result, action_input.target_ref) do
      findings = selected_findings(source_turn_result, action_input)

      {:ok,
       %{
         original: original,
         findings: findings
       }}
    end
  end

  @doc """
  Builds the revision frame/plan and re-enters ExecutionOrchestrator.
  """
  @spec plan_revision(map(), AuthorActionInput.t()) :: {:ok, map()} | {:error, String.t()}
  def plan_revision(source_turn_result, %AuthorActionInput{} = action_input) do
    turn_id = NovelFoundation.ID.unique("turn_rev")
    frame = revision_frame(source_turn_result, action_input, turn_id)
    plan = revision_plan(frame, action_input)
    {decision, behavior} = ExecutionOrchestrator.decide(frame, plan)

    if OrchestratorDecision.blocks_execution?(decision) do
      {:error, "revision generation blocked by orchestrator: #{blocked_reason(decision)}"}
    else
      {:ok,
       %{
         turn_id: turn_id,
         frame: frame,
         plan: plan,
         decision: decision,
         behavior: behavior
       }}
    end
  end

  @doc """
  Executes the authorized revision tool call.

  成功结果包含 `action_result`、`turn_result`、同一次 `TraceWriter` 产出的真实
  `decision_trace`、执行计数与 `stage_state`。这是既有的显式有限外观：没有真实
  run/snapshot，Provider 自声明 standalone，不伪造 run/work 身份；执行、组装、trace
  与结果闭合仍和新入口共用同一条管线，但 standalone 不把该 trace 提交到 DB。
  """
  @spec execute_revision(
          map(),
          AuthorActionInput.t(),
          map(),
          map(),
          Execution.dependency()
        ) ::
          {:ok, map()} | {:error, String.t()}
  def execute_revision(
        source_turn_result,
        %AuthorActionInput{} = action_input,
        prepared,
        planned,
        provider_execution
      ) do
    context = %{mode: :standalone, run: nil, snapshot: nil, opts: []}

    case run_revision_pipeline(
           source_turn_result,
           action_input,
           prepared,
           planned,
           provider_execution,
           context
         ) do
      {:ok, result} -> {:ok, result}
      {:error, reason, _session, _snapshot} -> {:error, reason}
    end
  end

  @doc """
  B71 CP4b：把修订 writer 绑定到真实 AgentRun 的 canonical 会话。

  成功结果附带 `stage_state.judgment_transcript` 与真实 provider/tool 计数；失败返回
  `{:error, reason, step_state}`，保留已发生的会话和历史，供 runtime 合并预算。
  """
  @spec execute_revision(
          map(),
          AuthorActionInput.t(),
          map(),
          map(),
          Execution.dependency(),
          %{required(:run) => map(), required(:snapshot) => map()}
        ) ::
          {:ok, map()} | {:error, String.t(), map()}
  def execute_revision(
        source_turn_result,
        %AuthorActionInput{} = action_input,
        prepared,
        planned,
        provider_execution,
        %{run: run, snapshot: snapshot}
      )
      when is_map(run) and is_map(snapshot) do
    context = %{
      mode: :bound,
      run: run,
      snapshot: snapshot,
      opts:
        NovelApplication.AgentRunBudget.tool_execution_options(
          snapshot,
          AuthoringOperation.tool_execution_options(run, snapshot)
        )
    }

    case run_revision_pipeline(
           source_turn_result,
           action_input,
           prepared,
           planned,
           provider_execution,
           context
         ) do
      {:ok, result} ->
        {:ok, result}

      {:error, reason, session, failed_snapshot} ->
        {:error, reason, failure_step_state(session, failed_snapshot)}
    end
  end

  # 唯一执行→组装→trace→结果管线。standalone 与 bound 只在这里决定请求绑定、
  # 交换上限和外部失败形状；成功/失败都闭合真实原生调用，并从同一 session 取实际计数。
  defp run_revision_pipeline(
         source_turn_result,
         %AuthorActionInput{} = action_input,
         %{original: original, findings: findings},
         %{frame: frame, plan: plan, decision: decision} = planned,
         provider_execution,
         context
       ) do
    with {:ok, provider_execution} <- require_provider_execution(provider_execution),
         {:ok, budget} <- exchange_budget(provider_execution, context.opts),
         :ok <- ensure_provider_budget(budget),
         {:ok, req} <- build_request(frame, plan, decision, original, findings) do
      request = bind_request(req, context)

      execution = %{
        frame: frame,
        plan: plan,
        decision: decision,
        behavior: Map.get(planned, :behavior),
        req: request,
        result: nil
      }

      {result, session} =
        AuthorizedToolExecutor.execute_with_session(request, provider_execution, context.opts)

      pipeline = %{
        source: source_turn_result,
        action: action_input,
        original: original,
        findings: findings,
        execution: %{execution | result: result},
        budget: budget,
        context: context
      }

      complete_revision(result, session, pipeline)
    else
      {:error, reason} -> {:error, reason, nil, context.snapshot}
    end
  end

  # Report the same effective exchange policy used by the actual executor.
  # A nil local limit means the bound Gateway owner is the only grant authority.
  defp exchange_budget(provider_execution, opts) do
    case NativeToolExchange.effective_limit(provider_execution, opts) do
      {:ok, budget} -> {:ok, budget}
      {:error, code, message} -> {:error, "#{code}: #{message}"}
    end
  end

  defp bind_request(request, %{mode: :bound, run: run, snapshot: snapshot}),
    do: AuthoringSession.bind_tool_request(request, run, snapshot)

  defp bind_request(request, %{mode: :standalone}), do: request

  defp ensure_provider_budget(nil), do: :ok
  defp ensure_provider_budget(budget) when is_integer(budget) and budget > 0, do: :ok

  defp ensure_provider_budget(_budget),
    do: {:error, "revision provider call budget exhausted"}

  defp complete_revision(result, session, pipeline) do
    case result do
      %ToolResult{status: :succeeded} ->
        assemble_completed_revision(result, session, pipeline)

      %ToolResult{} = failed ->
        fail_revision(
          session,
          failure_code(failed),
          revision_failure_reason(failed),
          pipeline
        )
    end
  end

  defp assemble_completed_revision(result, session, pipeline) do
    case ArtifactAssembler.assemble(
           result,
           pipeline.execution.frame.turn_id,
           provenance(pipeline.source, pipeline.original, pipeline.findings)
         ) do
      {:ok, artifact_set} ->
        session =
          close_session(session, "passed", "tentative_artifact_assembled", %{
            adoption_required: true,
            canon_written: false,
            execution_authorized: false
          })

        execution = Map.put(pipeline.execution, :artifact_set, artifact_set)
        emit_revised(pipeline.source, pipeline.action, artifact_set, pipeline.findings)
        metadata = AuthoringSession.provider_metadata(session)

        {decision_trace, trace_summary} =
          revision_trace_summary(
            pipeline.source,
            pipeline.action,
            execution,
            pipeline.budget,
            metadata
          )

        turn_result =
          TurnResultBuilder.revision_turn_result(
            field(pipeline.source, :turn_id) || pipeline.action.source_turn_ref,
            artifact_set,
            trace_summary: trace_summary,
            orchestrator_decision:
              revision_orchestrator_decision(execution.decision, trace_summary)
          )

        {:ok,
         %{
           artifact_set: artifact_set,
           action_result: revise_action_result(pipeline.action, artifact_set),
           turn_result: turn_result,
           decision_trace: decision_trace,
           execution: execution,
           findings: pipeline.findings,
           provider_call_count: metadata.provider_call_count,
           tool_call_count: metadata.tool_call_count,
           stage_state: metadata
         }}

      {:error, _reason} ->
        fail_revision(
          session,
          "revision_artifact_assembly_failed",
          revision_error_message(result),
          pipeline
        )
    end
  end

  defp fail_revision(session, reason_code, reason, pipeline) do
    session = close_session(session, "failed", reason_code, %{message: reason})
    {:error, reason, session, pipeline.context.snapshot}
  end

  defp close_session(session, status, reason_code, detail) do
    AuthoringSession.validate_provider_result(session, status, reason_code, detail)
  end

  defp revision_failure_reason(%ToolResult{status: :failed, errors: errors}) do
    case List.first(List.wrap(errors)) do
      %{code: code, message: message} when is_binary(message) -> "#{code}: #{message}"
      %{code: code} -> to_text(code)
      _ -> "revision generation failed: provider did not return a usable draft"
    end
  end

  defp revision_failure_reason(_result),
    do: "revision generation failed: provider did not return a usable draft"

  defp failure_code(%ToolResult{errors: errors}) do
    case List.first(List.wrap(errors)) do
      %{code: code} -> to_text(code)
      _ -> "revision_generation_failed"
    end
  end

  # 真实 Provider 计数取交换 session；0 调用时沿用已有 snapshot 历史，不伪造模型响应。
  defp failure_step_state(nil, snapshot) do
    snapshot_step_state(snapshot, 0, 0)
  end

  defp failure_step_state(session, snapshot) do
    metadata = AuthoringSession.provider_metadata(session)

    if Map.has_key?(metadata, :judgment_transcript) do
      metadata
    else
      snapshot_step_state(
        snapshot,
        metadata.provider_call_count,
        metadata.tool_call_count
      )
    end
  end

  defp snapshot_step_state(snapshot, provider_calls, tool_calls) do
    AuthoringSession.transcript_state(AuthoringSession.transcript(snapshot))
    |> Map.merge(%{provider_call_count: provider_calls, tool_call_count: tool_calls})
  end

  defp require_provider_execution(provider_execution) do
    case Execution.result_fn(provider_execution) do
      result_fn when is_function(result_fn, 1) ->
        {:ok, provider_execution}

      _ ->
        {:error, "revise_from_findings requires provider execution"}
    end
  end

  # ── 原草稿抽取 ──────────────────────────────────────────────

  # 修订对象 = 作者动作的 target_ref（指向待采纳正文草稿的 artifact_id）。从 source
  # TurnResult 的 adoption_state.pending 取该草稿的正文 item 与归章 provenance。
  defp original_prose(source_turn_result, target_ref)
       when is_binary(target_ref) and target_ref != "" do
    pending =
      source_turn_result
      |> field(:adoption_state)
      |> field(:pending)
      |> List.wrap()

    entry = Enum.find(pending, fn p -> field(p, :artifact_id) == target_ref end)

    cond do
      is_nil(entry) ->
        {:error, "revise target #{target_ref} not found in source turn pending drafts"}

      not prose_entry?(entry) ->
        {:error, "revise target #{target_ref} is not a prose draft"}

      true ->
        items = entry |> field(:payload) |> field(:items) |> List.wrap()
        first_item = List.first(items)

        # B11D：多 item 正文不得静默丢弃其余场——修订 prompt 携带全部场正文。
        bodies =
          items
          |> Enum.map(fn item -> item |> field(:body) |> to_text() end)
          |> Enum.reject(&(&1 == ""))

        body = Enum.join(bodies, "\n\n")

        if body == "" do
          {:error, "revise target #{target_ref} has no prose body to revise"}
        else
          {:ok,
           %{
             title: first_item |> field(:title) |> to_text(),
             body: body,
             revision_base: target_ref,
             target_chapter: field(entry, :target_chapter),
             target_chapter_ref: field(entry, :target_chapter_ref),
             authoring_intent: field(entry, :authoring_intent)
           }}
        end
    end
  end

  defp original_prose(_source_turn_result, _target_ref),
    do: {:error, "revise_from_findings missing target_ref"}

  defp prose_entry?(entry) do
    case field(entry, :artifact_type) do
      :prose_fragment -> true
      "prose_fragment" -> true
      _ -> false
    end
  end

  # ── 所选发现 ───────────────────────────────────────────────

  # 作者可在 payload.quality_finding_refs 指定要处理的发现（优先用 quality_finding_id）；
  # 缺省时处理本次质量复核里全部可见发现。findings 来自 source TurnResult 的
  # quality_review（作者可见摘要，非作品事实）。
  defp selected_findings(source_turn_result, %AuthorActionInput{} = action_input) do
    all =
      source_turn_result
      |> field(:quality_review)
      |> field(:findings)
      |> List.wrap()

    refs = requested_refs(action_input)

    case refs do
      [] ->
        all

      _ ->
        Enum.filter(all, fn finding ->
          finding_ref(finding) in refs or field(finding, :validator) in refs
        end)
    end
  end

  defp requested_refs(%AuthorActionInput{payload: payload}) when is_map(payload) do
    payload
    |> field(:quality_finding_refs)
    |> List.wrap()
    |> Enum.map(&to_text/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp requested_refs(_action_input), do: []

  # ── 修订生成 ───────────────────────────────────────────────

  defp revision_frame(source_turn_result, %AuthorActionInput{} = action_input, turn_id) do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame_#{turn_id}",
      turn_id: turn_id,
      workspace_id: workspace_ref(source_turn_result),
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{
        author_input_ref: action_input.input_id,
        dialogue_context_ref: nil
      },
      dialogue_goal: %{summary: "按质量发现重写正文草稿"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "按质量复核结果生成一个修订草稿。"},
      evidence_summary: %{revision_action: "revise_from_findings"},
      uncertainty: []
    }
  end

  defp revision_plan(%DialogueFrame{} = frame, %AuthorActionInput{} = action_input) do
    %MicroPlan{
      plan_id: "plan_#{frame.turn_id}",
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      primary: false,
      plan_goal: %{summary: "生成一个 tentative 修订草稿"},
      risk_hint: :low,
      proposed_actions: [
        %{
          action_id: "act_revision_#{frame.turn_id}",
          action_type: :capability_invocation,
          summary: "基于质量发现重写正文草稿",
          target_ref: @prose_tool,
          write_intent: :tentative,
          risk_hint: :low,
          authoring_intent: :rewrite,
          target_chapter: action_input.target_ref
        }
      ],
      stop_after_next_action: true
    }
  end

  defp build_request(
         %DialogueFrame{} = frame,
         %MicroPlan{} = plan,
         %OrchestratorDecision{} = decision,
         original,
         findings
       ) do
    entry = CapabilityRegistry.get(@prose_tool)

    with {:ok, task} <- revision_authoring_task(frame, original, findings) do
      input =
        %{
          "creative_brief" => revision_brief(findings),
          "context_text" => original_context(original),
          "revision" => revision_section(findings, revision_scope(findings))
        }
        |> Map.merge(AuthoringTaskBuilder.to_input(task))

      {:ok,
       %ToolRequest{
         tool_request_id: NovelFoundation.ID.unique("tq_rev"),
         turn_id: frame.turn_id,
         frame_ref: frame.frame_id,
         plan_ref: plan.plan_id,
         decision_ref: decision.decision_id,
         tool_name: @prose_tool,
         tool_version: (entry && entry.tool_version) || "unknown",
         input: input,
         read_scope_grants: (entry && entry.read_scopes) || [],
         write_scope_grants: [],
         idempotency_key: "idem_#{frame.turn_id}_revise",
         trace_policy: %{level: "standard"},
         created_at: DateTime.utc_now()
       }}
    end
  end

  # B27 CP3b：修订任务语义由真实业务事实组装（来源=质量发现；基线=被修订候选 ref；
  # 范围按 findings 的最大 revision_scope 降级为 single/chapter，不冒充整章）。
  defp revision_authoring_task(frame, original, findings) do
    scope = revision_scope(findings)
    coverage = if scope == :chapter, do: :chapter, else: :single
    base_ref = Map.get(original, :revision_base) || "turn:" <> frame.turn_id
    finding_refs = finding_refs(findings)

    AuthoringTaskBuilder.for_revision(%{
      source: %{kind: :quality_finding, ref: List.first(finding_refs) || "turn:" <> frame.turn_id},
      artifact_ref: base_ref,
      base_body: Map.get(original, :body),
      coverage: coverage,
      target_chapter_ref: Map.get(original, :target_chapter_ref),
      author_goal: revision_reason(findings),
      findings_ref: "quality_findings:" <> (List.first(finding_refs) || frame.turn_id),
      source_refs: Enum.uniq(["turn:" <> frame.turn_id | finding_refs])
    })
  end

  defp revision_brief(findings) do
    scope = revision_scope(findings)

    "请基于下文给出的原正文进行#{revision_scope_label(scope)}：保留原有情节走向、人物状态与作品设定，" <>
      revision_scope_constraint(scope) <>
      "不要新增情节、不要改变作品事实，输出一段完整连贯的正文候选。"
  end

  defp original_context(%{title: title, body: body}) do
    header = if title == "", do: "原正文：", else: "原正文（#{title}）："
    "#{header}\n#{body}"
  end

  defp revision_section(findings, scope) do
    items =
      findings
      |> Enum.map(&finding_instruction/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.with_index(1)
      |> Enum.map_join("\n", fn {text, i} -> "#{i}. #{text}" end)

    body = if items == "", do: "请整体提升正文质量。", else: items

    scene_scope = revision_scene_scope_section(findings)

    """
    [质量修订要求]
    本次修订范围：#{revision_scope_label(scope)}。
    #{revision_scope_constraint(scope)}
    #{scene_scope}请仅针对以下质量问题修改上文「原正文」，逐项回应，不得改变情节走向或新增作品事实：
    #{body}
    修订后保持与原正文相同的情节与人物状态，只解决上述问题；仍返回完整正文供作者对比。
    """
  end

  # ── provenance / 结果 ──────────────────────────────────────

  defp provenance(_source_turn_result, original, findings) do
    %{
      authoring_intent: original.authoring_intent,
      target_chapter: original.target_chapter,
      # B25 补漏：修订候选沿用原草稿的章节身份 ref（无 ref 才回退 title）。
      target_chapter_ref: Map.get(original, :target_chapter_ref),
      revision_base: original_revision_base(original),
      revision_reason: revision_reason(findings),
      quality_finding_refs: finding_refs(findings)
    }
  end

  # 原草稿 artifact_id 来自被修订对象（target_ref），由调用方在 original 中携带不便，
  # 故这里用 reason 之外的独立字段由 revise/3 注入；保留接口对称，默认空。
  defp original_revision_base(%{revision_base: base}) when is_binary(base), do: base
  defp original_revision_base(_original), do: nil

  defp revision_reason(findings) do
    summary =
      findings
      |> Enum.map(&finding_summary/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.take(3)
      |> Enum.join("；")

    if summary == "", do: "按质量复核结果重写", else: "针对：#{summary}"
  end

  defp finding_refs(findings) do
    findings
    |> Enum.map(&finding_ref/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp finding_summary(finding), do: finding |> field(:summary) |> to_text()

  defp finding_ref(finding) do
    finding
    |> field(:quality_finding_id)
    |> to_text()
    |> case do
      "" -> finding |> field(:validator) |> to_text()
      ref -> ref
    end
  end

  defp finding_instruction(finding) do
    summary = finding_summary(finding)
    reasoning = finding |> field(:reasoning) |> to_text()
    position = finding |> field(:evidence_spans) |> List.wrap() |> evidence_position()
    evidence = finding |> field(:evidence_spans) |> List.wrap() |> evidence_text()
    suggestion = finding |> field(:suggested_revision) |> field(:instruction) |> to_text()
    scene = finding |> finding_scene_label()

    [
      summary,
      if(scene == "", do: nil, else: "场：#{scene}"),
      if(position == "", do: nil, else: "位置：#{position}"),
      if(evidence == "", do: nil, else: "原句：#{evidence}"),
      if(reasoning == "", do: nil, else: "判断理由：#{reasoning}"),
      if(suggestion == "", do: nil, else: "修订策略：#{suggestion}")
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n   ")
  end

  defp finding_scene_label(finding) do
    index = finding |> field(:scene_index)
    title = finding |> field(:scene_title) |> to_text()

    cond do
      is_integer(index) and index > 0 and title != "" -> "第 #{index} 场（#{title}）"
      is_integer(index) and index > 0 -> "第 #{index} 场"
      true -> ""
    end
  end

  defp evidence_position([]), do: ""

  defp evidence_position([span | _]) do
    start_index = field(span, :sentence_start)
    end_index = field(span, :sentence_end)
    location = field(span, :location) |> to_text()

    cond do
      is_integer(start_index) and is_integer(end_index) and start_index == end_index ->
        "第 #{start_index} 句"

      is_integer(start_index) and is_integer(end_index) ->
        "第 #{start_index}–#{end_index} 句"

      location != "" ->
        location

      true ->
        ""
    end
  end

  defp evidence_text(spans) do
    spans
    |> Enum.map(fn span -> span |> field(:text) |> to_text() end)
    |> Enum.reject(&(&1 == ""))
    |> Enum.take(3)
    |> Enum.join(" / ")
  end

  # B11D（质量场粒度）：所选 finding 的场归属进入修订 prompt；候选仍是整章草稿，
  # 场级信息只作改写范围约束（不谎称只替换单场——那属章修订能力）。
  defp revision_scene_scope_section(findings) do
    case finding_scene_labels(findings) do
      [] ->
        ""

      labels ->
        "场级作用域：#{Enum.join(labels, "、")}。只改写这些场对应的句段；其他场的正文必须逐字节保留，不得顺带重写。\n"
    end
  end

  defp finding_scene_labels(findings) do
    findings
    |> Enum.map(&scene_label_for_finding/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  defp scene_label_for_finding(finding) do
    index = finding |> field(:scene_index)
    title = finding |> field(:scene_title) |> to_text()

    cond do
      not is_integer(index) or index <= 0 -> nil
      title == "" -> "第 #{index} 场"
      true -> "第 #{index} 场（#{title}）"
    end
  end

  defp revision_scope(findings) do
    findings
    |> Enum.map(fn finding -> finding |> field(:revision_scope) |> normalize_scope() end)
    |> Enum.max_by(&scope_rank/1, fn -> :local end)
  end

  defp normalize_scope(value) when value in [:chapter, "chapter"], do: :chapter
  defp normalize_scope(value) when value in [:paragraph, "paragraph"], do: :paragraph
  defp normalize_scope(_value), do: :local

  defp scope_rank(:local), do: 1
  defp scope_rank(:paragraph), do: 2
  defp scope_rank(:chapter), do: 3

  defp revision_scope_label(:local), do: "局部修订"
  defp revision_scope_label(:paragraph), do: "相关段落修订"
  defp revision_scope_label(:chapter), do: "整章修订"

  defp revision_scope_constraint(:local),
    do: "只修改证据位置命中的句段，命中范围外的文字应尽量逐字保持不变。"

  defp revision_scope_constraint(:paragraph),
    do: "只修改证据所在段落，其他段落应尽量逐字保持不变。"

  defp revision_scope_constraint(:chapter),
    do: "问题覆盖整章，可以调整章内结构，但不得改变已确认作品事实。"

  defp revise_action_result(%AuthorActionInput{} = action_input, artifact_set) do
    %{
      action_id: action_input.action_id,
      action_type: action_input.action_type,
      status: "accepted",
      idempotency_key: action_input.idempotency_key,
      target_ref: action_input.target_ref,
      revision_artifact_ref: artifact_set.artifact_set_id
    }
  end

  defp revision_orchestrator_decision(%OrchestratorDecision{} = decision, trace_summary) do
    %{
      decision_id: decision.decision_id,
      decision_type: decision.decision_type,
      decision_status: decision.decision_status,
      first_blocking_gate: decision.first_blocking_gate,
      required_author_action: decision.required_author_action,
      decision_trace_ref: Map.get(trace_summary, :trace_ref)
    }
  end

  defp revision_trace_summary(
         source_turn_result,
         %AuthorActionInput{} = action_input,
         execution,
         provider_call_budget,
         metadata
       ) do
    artifact_set = execution.artifact_set

    {trace, tool_trace_summary} =
      TraceWriter.record_with_tool(
        execution.frame,
        execution.plan,
        execution.decision,
        execution.req,
        execution.result,
        %{
          turn_id: execution.frame.turn_id,
          execution_counts: %{
            provider_calls: metadata.provider_call_count,
            tool_calls: metadata.tool_call_count
          }
        },
        nil
      )

    summary =
      tool_trace_summary
      |> Map.merge(%{
        decision_type: "revise_from_findings",
        orchestrator_decision: execution.decision.decision_type,
        source_turn_ref: field(source_turn_result, :turn_id) || action_input.source_turn_ref,
        revision_base: artifact_set.revision_base,
        revision_artifact_ref: artifact_set.artifact_set_id,
        quality_finding_refs: artifact_set.quality_finding_refs,
        revision_provider_call_ref: provider_call_ref(artifact_set),
        no_write_reason: "revision draft is tentative and not auto-adopted",
        replay_policy: %{use_recorded_frame: true, recall_provider: false},
        provider_call_budget: %{revision_writer: provider_call_budget}
      })

    # trace 与 author-safe summary 来自同一次 TraceWriter 调用：summary.trace_ref
    # 指向真实可提交的 DecisionTrace，而不是只存在于内存的引用。
    {trace, summary}
  end

  defp workspace_ref(source_turn_result) do
    field(source_turn_result, :workspace_id) ||
      field(source_turn_result, :work_id) ||
      "workspace_revision_unknown"
  end

  defp blocked_reason(%OrchestratorDecision{} = decision) do
    [
      decision.first_blocking_gate,
      List.first(decision.reason_codes)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(":")
  end

  defp provider_call_ref(artifact_set) do
    artifact_set.items
    |> List.wrap()
    |> Enum.find_value(fn item -> field(item, :provider_call_ref) end)
  end

  defp emit_revised(
         source_turn_result,
         %AuthorActionInput{} = action_input,
         artifact_set,
         findings
       ) do
    LogEmit.emit(:prose_revision, :generated, :done, %{
      source_turn_ref: field(source_turn_result, :turn_id) || action_input.source_turn_ref,
      revision_base: artifact_set.revision_base,
      revision_artifact_ref: artifact_set.artifact_set_id,
      finding_count: length(findings)
    })
  end

  defp revision_error_message(%ToolResult{status: :failed}),
    do: "revision generation failed: provider did not return a usable draft"

  defp revision_error_message(_result),
    do: "revision generation failed: no draft produced"

  # ── 读取辅助（string / atom 键皆可，source TurnResult 可能来自持久化恢复） ──

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, to_string(key))

  defp field(_map, _key), do: nil

  defp to_text(value) when is_binary(value), do: value
  defp to_text(nil), do: ""
  defp to_text(value), do: to_string(value)
end

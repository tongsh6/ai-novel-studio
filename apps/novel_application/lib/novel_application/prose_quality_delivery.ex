defmodule NovelApplication.ProseQualityDelivery do
  @moduledoc """
  Common application delivery of an already validated prose candidate.
  Writer completion, independent review and its actual evidence use one
  canonical session. No review writes canon or authorizes another revision.
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.ProseQualityEvaluator
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AuthoringTaskBuilder
  alias NovelApplication.ExecutionOrchestrator
  alias NovelApplication.ProseQualityService
  alias NovelCommon.Contracts.QualityEvaluationRequest
  alias NovelCommon.Contracts.QualityEvaluationResult
  alias NovelDomain.QualityFinding

  @quality_status_labels %{
    proceed: "passed",
    proceed_with_warning: "warnings",
    adoption_review: "adoption_review",
    confirm: "adoption_review",
    block: "blocked",
    quality_review_unavailable: "unavailable"
  }

  @doc "Evaluate only a real prose artifact, after the writer's result has been closed."
  def review(artifact, writer_session, evaluator_execution, material) do
    if ProseQualityService.semantic_review_required?(artifact) do
      review_prose(artifact, writer_session, evaluator_execution, material)
    else
      {nil, writer_session}
    end
  end

  @doc "Use the actual authorized revision request; do not invent a chapter plan or canon facts."
  def review_revision(artifact, session, evaluator, request, run, coverage \\ :single) do
    input = request.input

    brief =
      ["creative_brief", "revision", "context_text"]
      |> Enum.map(&Map.get(input, &1))
      |> Enum.filter(&(is_binary(&1) and &1 != ""))
      |> Enum.join("\n\n")

    review(artifact, session, evaluator, %{
      execution_brief: brief,
      author_goal: "复核本次正文修订候选是否满足实际修订要求及授权范围",
      coverage: coverage,
      run: run
    })
  end

  defp review_prose(artifact, writer_session, evaluator, material) do
    {text, scenes} = ProseQualityService.prose_input(artifact)
    scene_units = Map.get(material, :scene_units, [])

    ctx = %{
      source_ref: artifact.artifact_set_id,
      source_turn_ref: artifact.source_turn_ref,
      source_type: artifact.artifact_type,
      writer_provider_call_ref: Enum.find_value(artifact.items, &Map.get(&1, :provider_call_ref)),
      scene_units: scene_units,
      scenes: scenes
    }

    task =
      case AuthoringTaskBuilder.for_quality_evaluation(%{
             source_ref: artifact.artifact_set_id,
             turn_id: artifact.source_turn_ref,
             coverage: Map.get(material, :coverage, :single),
             target_chapter_ref: artifact.target_chapter_ref,
             execution_brief: Map.get(material, :execution_brief),
             facts_context: Map.get(material, :facts_context),
             author_goal: Map.get(material, :author_goal, "评审本轮生成的正文候选是否实现执行简述目标"),
             source_refs: [artifact.source_turn_ref]
           }) do
        {:ok, task} -> task
        {:error, _} -> nil
      end

    exchange_opts = evaluator_options(evaluator, Map.get(material, :run), writer_session)
    opts = semantic_opts(evaluator, task, material, writer_session[:request_ir], exchange_opts)

    quality =
      ProseQualityService.evaluate(text, ctx, Keyword.put(opts, :semantic_required, true))
      |> Map.put(:source, ProseQualityService.review_source(artifact, text))
      |> Map.put(:writer_provider_call_ref, ctx.writer_provider_call_ref)
      |> Map.put(:provider_call_budget, effective_budget(evaluator, exchange_opts))
      |> close_review()

    emit_quality(artifact.source_turn_ref, quality)
    {quality, merge_session(writer_session, quality.provider_session)}
  end

  # Bound Gateway calls consume their real owner grant. Finite callers with a
  # run use remaining budget minus the writer calls that just actually occurred.
  defp evaluator_options(evaluator, run, session) when is_map(run) do
    if Execution.admission_bound?(evaluator) do
      []
    else
      remaining =
        get_in(ExecutionOrchestrator.gate_context_for_run(run), [
          :budget,
          :remaining,
          :provider_calls
        ])

      [max_provider_calls: max((remaining || 0) - provider_calls(session), 0)]
    end
  end

  defp evaluator_options(_evaluator, _run, _session), do: []

  defp effective_budget(evaluator, opts) do
    if is_function(Execution.result_fn(evaluator), 1) do
      {:ok, limit} = NativeToolExchange.effective_limit(evaluator, opts)
      limit
    else
      0
    end
  end

  defp semantic_opts(evaluator, task, material, ir, opts) do
    if is_function(Execution.result_fn(evaluator), 1) do
      [semantic_fn: fn text, ctx -> evaluate(evaluator, task, material, ir, opts, text, ctx) end]
    else
      []
    end
  end

  defp evaluate(evaluator, task, material, ir, opts, text, ctx) do
    request = %QualityEvaluationRequest{
      request_id: "qer_#{ctx.source_turn_ref}",
      source_turn_ref: ctx.source_turn_ref,
      source_ref: ctx.source_ref,
      source_type: ctx.source_type,
      prose_text: text,
      execution_brief: Map.get(material, :execution_brief),
      facts_context: Map.get(material, :facts_context),
      form_candidates: Map.get(ctx, :form_candidates, []),
      pacing_context: Map.get(material, :pacing_context),
      scene_units: ctx.scene_units,
      task: task,
      request_ir: ir
    }

    case ProseQualityEvaluator.evaluate_with_session(request, evaluator, opts) do
      {%QualityEvaluationResult{status: :ok, findings: findings, provider_call_ref: ref}, session} ->
        {:ok, findings, ref, session}

      {%QualityEvaluationResult{status: :error, error: error}, session} ->
        {:error, error, session}
    end
  end

  defp close_review(%{provider_session: session} = quality) when is_map(session) do
    completed? = quality.review_status == :completed

    session =
      AuthoringSession.validate_provider_result(
        session,
        if(completed?, do: "passed", else: "failed"),
        if(completed?, do: "quality_findings_validated", else: "quality_review_unavailable"),
        %{
          finding_count: length(quality.findings),
          review_status: Atom.to_string(quality.review_status),
          policy_action: Atom.to_string(quality.policy.action)
        }
      )

    %{quality | provider_session: session}
  end

  defp close_review(quality), do: quality

  defp merge_session(writer, evaluator) when is_map(evaluator) do
    writer
    |> Map.put(:provider_call_count, provider_calls(writer) + provider_calls(evaluator))
    |> Map.put(:request_ir, evaluator[:request_ir] || writer[:request_ir])
  end

  defp merge_session(writer, _evaluator), do: writer

  def provider_calls(session) when is_map(session),
    do: Map.get(session, :provider_call_count, 0) || 0

  def provider_calls(_), do: 0

  @doc "Only the real completed review has an evaluator ref; both success and degradation retain source."
  def trace_meta(nil), do: %{}

  def trace_meta(quality) do
    %{
      writer_provider_call_ref: quality.writer_provider_call_ref,
      evaluator_provider_call_ref: quality.evaluator_provider_call_ref,
      quality_policy_action: Atom.to_string(quality.policy.action),
      quality_review_status: Atom.to_string(quality.review_status),
      quality_review_failure_reason: quality.review_failure_reason,
      quality_review_source: quality.source
    }
  end

  def evaluator_budget(nil), do: 0
  def evaluator_budget(quality), do: quality.provider_call_budget

  @doc "Continue the existing main loop only when the actual review leaves a decision to make."
  def feedback_stage(turn_result, native, run, previous) do
    case turn_result[:quality_review] do
      %{policy_action: "proceed", review_status: "completed", findings: []} ->
        %{judgment_settled: "completed", quality_feedback: nil}

      %{review_status: _} ->
        scope = feedback_revision_scope(native.task, run, previous)

        %{
          judgment_settled: "quality_feedback",
          quality_feedback: %{
            goal_version: run.goal.version,
            revision_scope: scope,
            continue_after_delivery: native[:continue_after_delivery] == true
          }
        }

      _ ->
        %{judgment_settled: "completed", quality_feedback: nil}
    end
  end

  defp feedback_revision_scope(
         _task,
         %{goal: %{version: 1}, trigger: %{action_type: "revise_from_findings"}},
         _previous
       ),
       do: :read_only

  defp feedback_revision_scope(task, run, previous) do
    case previous do
      %{goal_version: version, revision_scope: scope} when version == run.goal.version ->
        scope

      _ ->
        if task.kind in [:first_draft, :continuation] or
             task.scope[:modification_scope] == :whole_candidate,
           do: :whole_candidate,
           else: :read_only
    end
  end

  @doc "The continuation grant is bound to the current author goal, not to an old review."
  def feedback_active?(%{stage_state: %{quality_feedback: %{goal_version: version}}}, run),
    do: version == run.goal.version

  def feedback_active?(_snapshot, _run), do: false

  @doc "当前质量候选已正式采纳时，按该目标仍有的义务决定是否收束。"
  def adopted_feedback_outcome(
        %{
          stage_state: %{
            quality_feedback: %{goal_version: version, continue_after_delivery: more?},
            author_adopted_refs: [_ | _] = notified
          },
          final_turn_result: %{
            trace_summary: %{
              quality_review_source: %{artifact_ref: ref, source_tool_result_ref: tool}
            },
            turn_id: turn
          },
          observations: observations
        },
        %{goal: %{version: version}} = run
      )
      when is_binary(ref) and is_binary(tool) and is_binary(turn) do
    deliveries = NovelApplication.AgentObservationAssembler.current_deliveries(run, observations)

    with true <- ref in notified,
         %{} = source <- Enum.find(deliveries, &review_delivery?(&1, turn, tool, ref)),
         confirmed = accepted_refs(run, source),
         true <- ref in confirmed do
      plan =
        run
        |> NovelApplication.AgentObservationAssembler.refresh_main_plan(observations)
        |> NovelApplication.AgenticPlanDraftPlanner.current_goal_plan()

      cond do
        more? or outstanding_steps?(plan) -> :continue
        is_nil(plan) and Enum.flat_map(deliveries, & &1["artifact_refs"]) != [ref] -> :review
        all_accepted?(run, deliveries, notified, source, confirmed) -> :complete
        true -> :review
      end
    else
      _ -> :review
    end
  end

  def adopted_feedback_outcome(_snapshot, _run), do: :review

  defp outstanding_steps?(nil), do: false
  defp outstanding_steps?(plan), do: Enum.any?(plan.steps, &(Map.get(&1, :status) != "done"))

  defp review_delivery?(delivery, turn, tool, ref) do
    delivery["turn_ref"] == turn and delivery["tool_result_ref"] == tool and
      ref in delivery["artifact_refs"]
  end

  defp all_accepted?(run, deliveries, notified, source, confirmed) do
    Enum.all?(deliveries, fn delivery ->
      refs = delivery["artifact_refs"]

      accepted = if delivery == source, do: confirmed, else: accepted_refs(run, delivery)
      Enum.all?(refs, &(&1 in notified and &1 in accepted))
    end)
  end

  defp accepted_refs(run, %{"turn_ref" => turn}) when is_binary(turn) do
    receipts =
      NovelPersistence.AuthorActionReceiptRepo.list_by_source_turn(
        run.work_id,
        run.session_id,
        turn
      )

    for %{action_type: type, result: %{"status" => "accepted", "target_artifact_ref" => ref}} <-
          receipts,
        type in ["accept", "edit_then_accept"],
        do: ref
  end

  defp accepted_refs(_run, _delivery), do: []

  @doc """
  Project only the actually delivered review and current candidate. Read the
  session again: the model must not revise a disappeared, adopted or stale
  candidate, or any other candidate merely listed in the conversation.
  """
  def feedback_context(snapshot, run) do
    if feedback_active?(snapshot, run) and adopted_feedback_outcome(snapshot, run) != :continue,
      do: current_feedback_context(snapshot, run)
  end

  defp current_feedback_context(snapshot, run) do
    result = snapshot.final_turn_result || %{}
    source = get_in(result, [:trace_summary, :quality_review_source])
    ref = source && source[:artifact_ref]
    entry = current_reviewed_candidate(run, ref, result)

    allowed? =
      snapshot.stage_state.quality_feedback.revision_scope == :whole_candidate and
        not is_nil(entry) and
        not NovelDomain.AgentRun.pending_artifact_budget_reached?(run) and
        (NovelApplication.AgentRunBudget.remaining_tool_calls(run) || 0) > 0

    %{
      source: source,
      review: result[:quality_review],
      evaluator_provider_call_ref: get_in(result, [:trace_summary, :evaluator_provider_call_ref]),
      candidate_available: not is_nil(entry),
      revision_allowed: allowed?,
      revision_scope: if(allowed?, do: "whole_candidate", else: "read_only"),
      guidance:
        "这是真实已交付的本轮候选及质量结果，不是新作者授权。根据发现和原目标决定：可审阅时直接回复，缺材料按需读取，仅在 revision_allowed 且当前目标允许时修订该候选；需要扩大范围或确认新事实时询问作者。不得修改其他候选或正式作品；预算不足或复核失败如实说明，不虚报已解决。"
    }
  end

  defp current_reviewed_candidate(run, ref, result) when is_binary(ref) do
    with true <- ref in run.pending_artifact_refs,
         {:ok, %{read_only: false, pending_adoptions: pending}} <-
           NovelApplication.WorkSessionService.show(run.work_id, run.session_id),
         [entry] <- Enum.filter(pending, &(&1.artifact_id == ref)),
         true <- ProseQualityService.revisable_review_target?(entry),
         true <- ProseQualityService.reviewed_source_matches?(result, entry) do
      entry
    else
      _ -> nil
    end
  end

  defp current_reviewed_candidate(_run, _ref, _result), do: nil

  @doc "Project the same review, not an independent UI decision. Scoped or other special-effect revisions remain read-only review."
  def attach(turn_result, nil), do: turn_result

  def attach(turn_result, quality) do
    turn_result
    |> Map.put(:quality_review, %{
      status: Map.get(@quality_status_labels, quality.policy.action, "unavailable"),
      policy_action: Atom.to_string(quality.policy.action),
      review_status: Atom.to_string(quality.review_status),
      findings: Enum.map(quality.findings, &QualityFinding.author_safe_summary/1)
    })
    |> maybe_add_revise_action(quality.source, quality.findings)
  end

  defp maybe_add_revise_action(turn_result, _source, []), do: turn_result

  defp maybe_add_revise_action(turn_result, source, findings) do
    pending = get_in(turn_result, [:adoption_state, :pending]) || []

    case Enum.filter(pending, &ordinary_review_target?(&1, source.artifact_ref)) do
      [entry] ->
        artifact_id = entry.artifact_id

        action = %{
          action_id: "revise_from_findings:#{artifact_id}",
          action_type: "revise_from_findings",
          label_key: "quality.revise_from_findings",
          source_turn_ref: turn_result.turn_id,
          target_ref: artifact_id,
          enabled: true,
          idempotency_key: "idem:#{turn_result.turn_id}:revise_from_findings:#{artifact_id}",
          quality_finding_refs: Enum.map(findings, & &1.quality_finding_id)
        }

        Map.update(turn_result, :available_actions, [action], &(&1 ++ [action]))

      _ ->
        turn_result
    end
  end

  defp ordinary_review_target?(entry, ref),
    do: entry.artifact_id == ref and ProseQualityService.revisable_review_target?(entry)

  defp emit_quality(turn_ref, quality) do
    LogEmit.emit(:prose_quality, :evaluated, :done, %{
      turn_id: turn_ref,
      finding_count: length(quality.findings),
      form_candidate_count: length(quality.form_candidates),
      review_status: quality.review_status
    })

    LogEmit.emit(:quality_policy, :decided, :done, %{
      turn_id: turn_ref,
      policy_action: quality.policy.action,
      review_status: quality.review_status
    })
  end
end

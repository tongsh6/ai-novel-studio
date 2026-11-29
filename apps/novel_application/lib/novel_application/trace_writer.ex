defmodule NovelApplication.TraceWriter do
  @moduledoc """
  v3 trace 写入。覆盖 reply_only、decision、tool、recovery 全部 trace 类型。
  """

  alias NovelAgent.AgentTaskProfileRegistry
  alias NovelApplication.CapabilityRegistry
  alias NovelApplication.TraceRedactor
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.Contracts.ToolResult
  alias NovelDomain.BehaviorState
  alias NovelDomain.ContextSourceRef
  alias NovelDomain.DecisionTrace
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelDomain.OrchestratorDecision

  @doc "Record reply-only/exploration trace."
  @spec record(DialogueFrame.t(), map(), DialogueContext.t() | nil) :: {DecisionTrace.t(), map()}
  def record(%DialogueFrame{} = frame, turn_result, context \\ nil, opts \\ []) do
    trace_id = allocate_trace_id()
    decision = Keyword.get(opts, :decision)

    trace = %DecisionTrace{
      trace_id: trace_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      decision_type: reply_trace_decision_type(frame, decision),
      no_tool_reason: reply_trace_no_tool_reason(frame, decision),
      no_behavior_reason: no_behavior_reason(frame.frame_type),
      no_write_reason: "this turn does not perform production write",
      turn_result_ref: turn_result[:turn_id] || frame.turn_id,
      replay_policy: %{use_recorded_frame: true, recall_provider: false},
      redaction_level: :author_safe,
      event_order: build_reply_event_order(context, decision)
    }

    summary =
      %{
        trace_ref: trace_id,
        decision_type: trace.decision_type,
        frame_type: frame.frame_type,
        dialogue_goal: frame.dialogue_goal.summary,
        no_tool_reason: trace.no_tool_reason,
        context_refs: format_context_refs(context),
        has_context: context != nil and DialogueContext.has_context?(context)
      }
      |> maybe_put_reply_decision(decision)
      |> maybe_put_reply_record(frame)

    {trace, TraceRedactor.author_safe(summary)}
  end

  defp reply_trace_decision_type(_frame, %OrchestratorDecision{decision_type: type}),
    do: decision_type_for(type)

  defp reply_trace_decision_type(frame, _decision), do: decision_type(frame.frame_type)

  defp reply_trace_no_tool_reason(_frame, %OrchestratorDecision{reason_codes: codes})
       when is_list(codes) and codes != [],
       do: Enum.join(codes, ",")

  defp reply_trace_no_tool_reason(frame, _decision), do: to_string(frame.tool_need.reason_code)

  defp build_reply_event_order(context, %OrchestratorDecision{}) do
    base = build_event_order(context)
    List.insert_at(base, -2, :orchestrator_decision_recorded)
  end

  defp build_reply_event_order(context, _decision), do: build_event_order(context)

  defp maybe_put_reply_decision(summary, %OrchestratorDecision{} = decision) do
    Map.merge(summary, %{
      orchestrator_decision: decision.decision_type,
      decision_id: decision.decision_id,
      reason_codes: decision.reason_codes
    })
  end

  defp maybe_put_reply_decision(summary, _decision), do: summary

  @doc "Record trace with OrchestratorDecision and gate results."
  @spec record_with_decision(
          DialogueFrame.t(),
          MicroPlan.t(),
          OrchestratorDecision.t(),
          map(),
          DialogueContext.t() | nil
        ) :: {DecisionTrace.t(), map()}
  def record_with_decision(
        %DialogueFrame{} = frame,
        %MicroPlan{} = plan,
        %OrchestratorDecision{} = decision,
        turn_result,
        context
      ) do
    trace_id = allocate_trace_id()

    trace = %DecisionTrace{
      trace_id: trace_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_type: decision_type_for(decision.decision_type),
      no_tool_reason: blocked_reason(decision),
      no_behavior_reason: no_behavior_reason(frame.frame_type),
      no_write_reason: "orchestrator blocked execution: #{decision.first_blocking_gate}",
      turn_result_ref: turn_result[:turn_id] || frame.turn_id,
      replay_policy: %{use_recorded_frame: true, recall_provider: false},
      redaction_level: :author_safe,
      gate_order_version: decision.gate_order_version,
      gate_result_refs: gate_result_refs(decision),
      event_order: [
        :author_input_received,
        :dialogue_context_attached,
        :dialogue_frame_validated,
        :micro_plan_generated,
        :planner_boundary_validated,
        :gate_evaluation_started,
        :orchestrator_decision_recorded,
        :turn_result_emitted
      ]
    }

    summary =
      %{
        trace_ref: trace_id,
        plan_ref: plan.plan_id,
        decision_type: trace.decision_type,
        frame_type: frame.frame_type,
        dialogue_goal: frame.dialogue_goal.summary,
        plan_goal: plan.plan_goal.summary,
        plan_actions: length(plan.proposed_actions),
        orchestrator_decision: decision.decision_type,
        first_blocking_gate: decision.first_blocking_gate,
        decision_ref: decision.decision_id,
        no_tool_reason: trace.no_tool_reason,
        reason_codes: decision.reason_codes,
        gate_order_version: decision.gate_order_version,
        gate_results: NovelDomain.GateResult.lineage(decision.gate_results),
        context_refs: format_context_refs(context)
      }
      |> maybe_put_reply_record(frame)

    {trace, TraceRedactor.author_safe(summary)}
  end

  defp blocked_reason(%OrchestratorDecision{
         first_blocking_gate: "missing_policy",
         gate_results: results
       }) do
    List.last(results).reason_code
  end

  defp blocked_reason(_decision), do: "micro_plan_evaluated_by_orchestrator"

  @doc "Record a tool request/result with the executor's actual dispatch counts (VS-02 / R07)."
  @spec record_with_tool(
          DialogueFrame.t(),
          MicroPlan.t(),
          OrchestratorDecision.t(),
          ToolRequest.t(),
          ToolResult.t(),
          map(),
          DialogueContext.t() | nil
        ) :: {DecisionTrace.t(), map()}
  def record_with_tool(
        %DialogueFrame{} = frame,
        %MicroPlan{} = plan,
        %OrchestratorDecision{} = decision,
        %ToolRequest{} = req,
        %ToolResult{} = result,
        %{execution_counts: %{tool_calls: tool_calls} = counts} = turn_result,
        context
      )
      when is_integer(tool_calls) and tool_calls >= 0 do
    trace_id = allocate_trace_id()
    dispatched? = tool_calls > 0

    decision_type =
      if dispatched?, do: :tool_dispatched, else: decision_type_for(decision.decision_type)

    # 失败 ToolResult 也可能由派发前校验生成；请求/失败证据本身不证明工具已经运行。
    no_tool_reason =
      if dispatched? do
        "tool_was_dispatched"
      else
        Enum.find_value(result.errors, "micro_plan_evaluated_by_orchestrator", fn error ->
          Map.get(error, :code) || Map.get(error, "code")
        end)
      end

    event_order =
      [
        :author_input_received,
        :dialogue_frame_validated,
        :micro_plan_generated,
        :orchestrator_decision_allow_tool,
        :tool_request_constructed
      ] ++
        if(dispatched?, do: [:tool_dispatched, :tool_result_received], else: []) ++
        [:tool_trace_recorded, :turn_result_emitted]

    trace = %DecisionTrace{
      trace_id: trace_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_type: decision_type,
      no_tool_reason: no_tool_reason,
      no_behavior_reason:
        if(dispatched?, do: "tool_execution_completed", else: "tool execution did not start"),
      no_write_reason:
        if(dispatched?,
          do: "tool_result_not_adoption_awaiting_adoption_boundary",
          else: "tool execution did not start; no production write"
        ),
      turn_result_ref: turn_result[:turn_id] || frame.turn_id,
      replay_policy: %{use_recorded_frame: true, recall_provider: false},
      redaction_level: :author_safe,
      gate_order_version: decision.gate_order_version,
      gate_result_refs: gate_result_refs(decision),
      tool_trace_refs: [tool_trace_ref(req, result, decision)],
      # WR01c：使命结构化 payload 保留为设计/材料事实，不能当成采纳证据。
      state_trace_refs: mission_state_refs(turn_result) ++ memory_window_state_refs(turn_result),
      event_order: event_order
    }

    summary =
      %{
        trace_ref: trace_id,
        plan_ref: plan.plan_id,
        decision_type: decision_type,
        no_tool_reason: no_tool_reason,
        tool_name: req.tool_name,
        tool_version: req.tool_version,
        tool_status: result.status,
        tool_request_id: req.tool_request_id,
        tool_result_id: result.tool_result_id,
        decision_ref: decision.decision_id,
        execution_counts: counts,
        adoption_status: "not_adopted",
        gate_order_version: decision.gate_order_version,
        gate_results: NovelDomain.GateResult.lineage(decision.gate_results),
        context_refs: format_context_refs(context)
      }
      |> maybe_put_omissions(turn_result)
      |> maybe_put_brief_ref(turn_result)
      |> maybe_put_mission_ref(turn_result)
      |> maybe_put_mission_statement(turn_result)
      |> maybe_put_planning_mission(turn_result)
      |> maybe_put_mission_payloads(turn_result)
      |> maybe_put_decision_packet_ref(turn_result)
      |> maybe_put_provider_refs(turn_result)
      |> maybe_put_quality(turn_result)
      |> maybe_put_evidence_usage(turn_result)
      |> maybe_put_memory_window(turn_result)
      |> maybe_put_reply_record(frame)

    {trace, TraceRedactor.author_safe(summary)}
  end

  @doc "Capture an executed profile step from its actual decision, admitted action and observation."
  def profile_execution_ref(run, step, observation, tool_name, tool_status, result_summary) do
    profile = AgentTaskProfileRegistry.get(run.profile_ref)

    %{
      trace_status: :profile_execution,
      profile_snapshot: Map.take(profile, [:profile_id, :allowed_tools, :run_policy_ref]),
      run_ref: run.run_id,
      step_ref: step.step_id,
      decision_ref: step.decision_ref,
      observation_ref: observation.observation_id,
      tool_request_ref: step.tool_request_ref,
      tool_result_ref: step.tool_result_ref,
      tool_name: tool_name,
      tool_status: tool_status,
      result_summary: result_summary
    }
    |> TraceRedactor.author_safe()
  end

  @doc "Bind the executed profile step to its formal result; caller commits both with the run."
  def record_profile_result(run, result, execution) do
    result = application_frame(result, "agent_profile_result")

    trace = %DecisionTrace{
      trace_id: allocate_trace_id(),
      turn_id: result.turn_id,
      frame_ref: result.frame_ref,
      plan_ref: run.plan_ref,
      decision_type: :tool_dispatched,
      no_tool_reason: "profile_tool_admitted_and_executed",
      no_behavior_reason: "profile result did not open a durable behavior",
      no_write_reason: "profile result requires separate adoption of production facts",
      turn_result_ref: result.turn_id,
      replay_policy: %{use_recorded_frame: true, recall_provider: false},
      redaction_level: :author_safe,
      tool_trace_refs: [execution],
      event_order: [
        :profile_step_executed,
        :tool_dispatched,
        :tool_result_received,
        :turn_result_emitted
      ]
    }

    summary = %{
      tool_name: execution.tool_name,
      tool_status: execution.tool_status,
      tool_trace_refs: trace.tool_trace_refs
    }

    attach_result_trace(result, trace, summary)
  end

  @doc "Record a real run failure notification, not a fictional failed ToolResult or gate decision."
  def record_run_failure(_run, %{trace_summary: %{trace_ref: ref}} = result)
      when is_binary(ref) and ref != "",
      do: {result, nil}

  def record_run_failure(run, result) do
    result = application_frame(result, "agent_run_failure")

    trace = %DecisionTrace{
      trace_id: allocate_trace_id(),
      turn_id: result.turn_id,
      frame_ref: result.frame_ref,
      plan_ref: run.plan_ref,
      decision_type: :fail_with_recovery,
      no_tool_reason:
        "no formal tool result delivered; actual execution facts retained separately",
      no_behavior_reason: "failure notification did not open a durable behavior",
      no_write_reason: "failure notification does not itself adopt production facts",
      turn_result_ref: result.turn_id,
      replay_policy: %{use_recorded_frame: true, recall_provider: false},
      redaction_level: :author_safe,
      event_order: [:run_failed, :turn_result_emitted]
    }

    attach_result_trace(result, trace, %{})
  end

  defp application_frame(%{frame_ref: ref} = result, _type) when is_binary(ref), do: result

  defp application_frame(result, type) do
    result
    |> Map.put(:frame_ref, "frame_#{result.turn_id}")
    |> Map.put(:frame_summary, %{
      frame_type: type,
      frame_origin: "application_display_default",
      model_interpretation_status: "not_provided"
    })
  end

  defp attach_result_trace(result, trace, extra) do
    summary =
      Map.merge(extra, %{
        trace_ref: trace.trace_id,
        plan_ref: trace.plan_ref,
        decision_type: trace.decision_type,
        no_tool_reason: trace.no_tool_reason,
        no_behavior_reason: trace.no_behavior_reason,
        no_write_reason: trace.no_write_reason
      })
      |> TraceRedactor.author_safe()

    {Map.update(result, :trace_summary, summary, &Map.merge(&1 || %{}, summary)), trace}
  end

  @doc "Attach a behavior lifecycle ref to an already allocated DecisionTrace."
  @spec attach_behavior(DecisionTrace.t(), BehaviorState.t(), atom()) :: DecisionTrace.t()
  def attach_behavior(%DecisionTrace{} = trace, %BehaviorState{} = behavior, event_type \\ :open) do
    ref = behavior_trace_ref(behavior, event_type)

    %{
      trace
      | behavior_trace_refs: trace.behavior_trace_refs ++ [ref],
        event_order: append_once(trace.event_order, :behavior_trace_recorded)
    }
  end

  # B64：记忆有效窗按目标章的适用性留痕（Why 面板据此说明事实段是否按目标章过滤）。
  defp maybe_put_memory_window(summary, %{memory_window: %{} = memory_window})
       when map_size(memory_window) > 0 do
    Map.put(summary, :memory_window, memory_window)
  end

  defp maybe_put_memory_window(summary, _turn_result), do: summary

  # CP1：本轮组装/执行期被省略的材料进入作者可见 trace（`06` §5.3 omission_notes / §7）。
  defp maybe_put_omissions(summary, %{omission_notes: [_ | _] = notes}) do
    Map.put(
      summary,
      :omission_notes,
      Enum.map(notes, &NovelDomain.OmissionNote.author_safe_summary/1)
    )
  end

  defp maybe_put_omissions(summary, _turn_result), do: summary

  # VS-00E CP1：场级执行简述引用进作者可见 trace summary（来源留痕，非作品事实）。
  defp maybe_put_brief_ref(summary, %{brief_ref: ref}) when is_binary(ref) and ref != "" do
    Map.put(summary, :prose_execution_brief_ref, ref)
  end

  defp maybe_put_brief_ref(summary, _turn_result), do: summary

  # WR01（VS-00E §16）：写前推理的本章使命引用进作者可见 trace summary（设计态留痕）。
  defp maybe_put_mission_ref(summary, %{chapter_mission_ref: ref})
       when is_binary(ref) and ref != "" do
    Map.put(summary, :chapter_mission_ref, ref)
  end

  defp maybe_put_mission_ref(summary, _turn_result), do: summary

  defp maybe_put_mission_statement(summary, %{chapter_mission_statement: statement})
       when is_binary(statement) and statement != "" do
    Map.put(summary, :chapter_mission_statement, statement)
  end

  defp maybe_put_mission_statement(summary, _turn_result), do: summary

  # WR02：规划前推理结论进作者可见 trace（规划轮）。
  defp maybe_put_planning_mission(summary, %{
         planning_mission_ref: ref,
         planning_mission_statement: statement
       })
       when is_binary(ref) and ref != "" do
    summary
    |> Map.put(:planning_mission_ref, ref)
    |> maybe_put(:planning_mission_statement, statement)
  end

  defp maybe_put_planning_mission(summary, _turn_result), do: summary

  # WR01c：why 面板的结构化使命区块（statement + 逐条 + 依据标签）。
  defp maybe_put_mission_payloads(summary, turn_result) do
    summary
    |> maybe_put(:chapter_mission, mission_payload_value(turn_result[:chapter_mission_payload]))
    |> maybe_put(:planning_mission, mission_payload_value(turn_result[:planning_mission_payload]))
  end

  defp mission_payload_value(%{} = payload) when map_size(payload) > 0, do: payload
  defp mission_payload_value(_), do: nil

  defp mission_state_refs(turn_result) when is_map(turn_result) do
    [
      mission_state_ref(
        "chapter_mission",
        turn_result[:chapter_mission_ref],
        turn_result[:chapter_mission_payload]
      ),
      mission_state_ref(
        "planning_mission",
        turn_result[:planning_mission_ref],
        turn_result[:planning_mission_payload]
      )
    ]
    |> Enum.reject(&is_nil/1)
  end

  defp mission_state_refs(_turn_result), do: []

  # B64：记忆适用性随 trace 持久化，供 replay/Why 面板重建；不存事实正文，只存目标章/位置/applied。
  defp memory_window_state_refs(%{memory_window: %{} = window}) when map_size(window) > 0 do
    ref = "memory_window:" <> (window[:target_chapter_ref] || "unknown")
    [Map.merge(%{"kind" => "memory_window", "ref" => ref}, window)]
  end

  defp memory_window_state_refs(_turn_result), do: []

  defp mission_state_ref(kind, ref, %{} = payload)
       when is_binary(ref) and ref != "" and map_size(payload) > 0 do
    Map.merge(%{"kind" => kind, "ref" => ref}, payload)
  end

  defp mission_state_ref(_kind, _ref, _payload), do: nil

  # VS-00E CP0/CP1：CreativeDecisionPacket 是一次 turn 的决策载体，不是作品事实；
  # trace 只暴露 author-safe ref，完整 packet 留在 ToolRequest/CreativeRequest 边界。
  defp maybe_put_decision_packet_ref(summary, %{decision_packet_ref: ref})
       when is_binary(ref) and ref != "" do
    Map.put(summary, :creative_decision_packet_ref, ref)
  end

  defp maybe_put_decision_packet_ref(summary, _turn_result), do: summary

  defp maybe_put_provider_refs(summary, meta) when is_map(meta) do
    summary
    |> maybe_put(:writer_provider_call_ref, Map.get(meta, :writer_provider_call_ref))
    |> maybe_put(:evaluator_provider_call_ref, Map.get(meta, :evaluator_provider_call_ref))
    |> maybe_put(:provider_call_budget, Map.get(meta, :provider_call_budget))
  end

  defp maybe_put_provider_refs(summary, _meta), do: summary

  # VS-00E CP2：质量策略与复核状态进作者可见 trace summary（finding 非作品事实，仅留痕）。
  defp maybe_put_quality(summary, %{quality_policy_action: action} = meta)
       when is_binary(action) and action != "" do
    summary
    |> Map.put(:quality_policy_action, action)
    |> Map.put(:quality_review_status, Map.get(meta, :quality_review_status))
    |> maybe_put(:quality_review_failure_reason, Map.get(meta, :quality_review_failure_reason))
    |> maybe_put(:quality_review_source, Map.get(meta, :quality_review_source))
  end

  defp maybe_put_quality(summary, _turn_result), do: summary

  # B39 CP1c/D1：逐调用 Base/observation 可见集合与 used refs 校验结果进 trace summary
  # （author-safe ref 文本；不写原始 prompt，不修改 artifact 字节）。
  defp maybe_put_evidence_usage(summary, %{evidence_usage: %{} = usage}) do
    summary
    |> maybe_put(:request_base_refs, Map.get(usage, :base_refs))
    |> maybe_put(:request_observation_refs, Map.get(usage, :observation_refs))
    |> maybe_put(:used_context_refs, Map.get(usage, :used_context_refs))
    |> maybe_put(:unbound_context_refs, Map.get(usage, :unbound_context_refs))
    |> maybe_put(:used_context_refs_validation, validation_text(Map.get(usage, :status)))
    |> maybe_put(:used_context_refs_provider_call_ref, Map.get(usage, :provider_call_ref))
  end

  defp maybe_put_evidence_usage(summary, _turn_result), do: summary

  defp validation_text(nil), do: nil
  defp validation_text(status) when is_atom(status), do: Atom.to_string(status)
  defp validation_text(status), do: status

  defp maybe_put(summary, _key, nil), do: summary
  defp maybe_put(summary, _key, ""), do: summary
  defp maybe_put(summary, key, value), do: Map.put(summary, key, value)

  # GATE-ORDER-CLOSURE：DecisionTrace 的逐门 lineage（JSON-safe，author-safe 投影）。
  # 只记录 gate identity/order/outcome/reason_code/input_refs；不记录 raw reasoning。
  defp gate_result_refs(%OrchestratorDecision{} = decision) do
    Enum.map(decision.gate_results, &NovelDomain.GateResult.to_map/1)
  end

  defp maybe_put_reply_record(summary, %{evidence_summary: %{reply_record: record}}) do
    Map.put(summary, :reply_record, record)
  end

  defp maybe_put_reply_record(summary, _), do: summary

  @doc "Record recovery trace when plan generation fails."
  @spec record_recovery(DialogueFrame.t(), map(), DialogueContext.t() | nil) ::
          {DecisionTrace.t(), map()}
  def record_recovery(%DialogueFrame{} = frame, turn_result, _context) do
    trace_id = allocate_trace_id()

    trace = %DecisionTrace{
      trace_id: trace_id,
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      decision_type: :fail_with_recovery,
      no_tool_reason: "micro_plan_generation_failed",
      no_behavior_reason: "recovery mode: reverted to reply-only",
      no_write_reason: "plan generation failed, no execution attempted",
      turn_result_ref: turn_result[:turn_id] || frame.turn_id,
      replay_policy: %{use_recorded_frame: true, recall_provider: false},
      redaction_level: :author_safe,
      event_order: [
        :author_input_received,
        :dialogue_frame_validated,
        :micro_plan_generation_failed,
        :recovery_fallback,
        :turn_result_emitted
      ]
    }

    summary = %{
      trace_ref: trace_id,
      decision_type: :fail_with_recovery,
      frame_type: frame.frame_type,
      dialogue_goal: frame.dialogue_goal.summary,
      recovery: "plan generation failed, reverted to reply_only"
    }

    {trace, TraceRedactor.author_safe(summary)}
  end

  # ── helpers ───────────────────────────────────

  defp decision_type(:creative_exploration), do: :exploration
  defp decision_type(:execution_candidate), do: :tool_allowed
  defp decision_type(_), do: :reply_only

  defp decision_type_for(:downgrade_to_dialogue), do: :downgrade
  defp decision_type_for(:require_confirmation), do: :confirmation_required
  defp decision_type_for(:reject), do: :rejected
  defp decision_type_for(:fail_with_recovery), do: :recovery
  defp decision_type_for(:allow_tool), do: :tool_allowed
  defp decision_type_for(:allow_agent_run), do: :agent_run_allowed
  defp decision_type_for(:require_clarification), do: :clarification_required
  defp decision_type_for(:reply_only), do: :reply_only
  defp decision_type_for(:exploration), do: :exploration
  defp decision_type_for(:capability_gap), do: :capability_gap
  defp decision_type_for(:replay_existing), do: :replay_existing

  defp no_behavior_reason(:creative_exploration), do: "exploration stays conversational"

  defp no_behavior_reason(:execution_candidate),
    do: "execution candidate evaluated by orchestrator"

  defp no_behavior_reason(_), do: "reply-only turn does not open durable behavior"

  defp build_event_order(context) do
    base = [
      :author_input_received,
      :dialogue_context_attached,
      :dialogue_frame_validated,
      :reply_only_decision_recorded,
      :turn_result_emitted
    ]

    if context && DialogueContext.has_context?(context) do
      base
    else
      List.delete(base, :dialogue_context_attached) |> List.insert_at(1, :dialogue_context_empty)
    end
  end

  defp format_context_refs(%DialogueContext{context_refs: refs}) when is_list(refs) do
    Enum.map(refs, fn %ContextSourceRef{} = ref ->
      %{
        context_ref: ref.context_ref,
        source_type: ref.source_type,
        summary: author_safe_summary(ref)
      }
    end)
  end

  defp format_context_refs(_), do: []

  defp author_safe_summary(%ContextSourceRef{redaction_level: :author_safe, summary: summary})
       when is_binary(summary) do
    summary
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
    |> String.slice(0, 180)
    |> TraceRedactor.author_safe()
  end

  defp author_safe_summary(_ref), do: nil

  defp allocate_trace_id, do: NovelFoundation.ID.unique("trace")

  defp tool_trace_ref(%ToolRequest{} = req, %ToolResult{} = result, %OrchestratorDecision{} = d) do
    registry_snapshot = tool_registry_snapshot(req.tool_name)

    %{
      trace_status: :registry_snapshot,
      tool_request_ref: req.tool_request_id,
      tool_result_ref: result.tool_result_id,
      tool_name: req.tool_name,
      tool_version: req.tool_version,
      tool_status: result.status,
      decision_ref: d.decision_id,
      registry_snapshot: registry_snapshot,
      contract_refs: %{
        input_contract_ref: registry_snapshot.input_contract_ref,
        output_contract_ref: registry_snapshot.output_contract_ref
      },
      grant_summary: %{
        requested_read_scopes: req.read_scope_grants,
        requested_write_scopes: req.write_scope_grants,
        registry_read_scopes: registry_snapshot.read_scopes,
        registry_write_scopes: registry_snapshot.write_scopes,
        grants_within_registry:
          CapabilityRegistry.grants_valid?(
            req.tool_name,
            req.read_scope_grants,
            req.write_scope_grants
          )
      },
      request_summary: redacted_payload_summary(req.input),
      result_summary: tool_result_summary(result),
      io_redaction: %{
        profile: :author_safe,
        input_payload_stored: false,
        output_payload_stored: false
      }
    }
  end

  defp tool_registry_snapshot(tool_name) do
    case CapabilityRegistry.get(tool_name) do
      nil ->
        %{
          tool_name: tool_name,
          tool_version: "unknown",
          tool_layer: :unknown,
          input_contract_ref: "unknown",
          output_contract_ref: "unknown",
          read_scopes: [],
          write_scopes: [],
          risk_class: :unknown,
          status: :unknown,
          trace_level: :minimal,
          provider_dependency: :unknown,
          supports_retry: false,
          supports_cancellation: false,
          budget_profile_ref: nil
        }

      entry ->
        %{
          tool_name: entry.tool_name,
          tool_version: entry.tool_version,
          tool_layer: entry.tool_layer,
          input_contract_ref: entry.input_contract_ref,
          output_contract_ref: entry.output_contract_ref,
          read_scopes: entry.read_scopes,
          write_scopes: entry.write_scopes,
          risk_class: entry.risk_class,
          status: entry.status,
          trace_level: entry.trace_level,
          provider_dependency: entry.provider_dependency,
          supports_retry: entry.supports_retry,
          supports_cancellation: entry.supports_cancellation,
          budget_profile_ref: entry.budget_profile_ref
        }
    end
  end

  defp tool_result_summary(%ToolResult{} = result) do
    result.output
    |> redacted_payload_summary()
    |> Map.merge(%{
      status: result.status,
      state_delta_count: length(result.state_delta),
      artifact_ref_count: length(result.artifact_refs),
      error_count: length(result.errors),
      warning_count: length(result.warnings),
      usage_summary: redacted_usage_summary(result.usage)
    })
  end

  defp redacted_payload_summary(payload) when is_map(payload) do
    keys = payload |> Map.keys() |> Enum.map(&to_string/1) |> Enum.sort()
    visible_keys = Enum.reject(keys, &sensitive_payload_key?/1)

    %{
      payload_type: :map,
      key_count: length(keys),
      keys: visible_keys,
      redacted_key_count: length(keys) - length(visible_keys),
      payload_stored: false
    }
  end

  defp redacted_payload_summary(nil) do
    %{
      payload_type: :none,
      key_count: 0,
      keys: [],
      redacted_key_count: 0,
      payload_stored: false
    }
  end

  defp redacted_payload_summary(payload) do
    %{
      payload_type: payload |> type_name(),
      key_count: 0,
      keys: [],
      redacted_key_count: 0,
      payload_stored: false
    }
  end

  defp redacted_usage_summary(usage) when is_map(usage) do
    usage
    |> Map.take([:duration_ms, :tool, :version, "duration_ms", "tool", "version"])
    |> TraceRedactor.author_safe()
  end

  defp redacted_usage_summary(_usage), do: %{}

  defp sensitive_payload_key?(key) do
    key
    |> String.downcase()
    |> then(
      &(&1 in [
          "api_key",
          "authorization",
          "credential",
          "hidden_policy",
          "password",
          "provider_raw_log",
          "provider_raw_response",
          "raw_prompt",
          "raw_provider_log",
          "raw_provider_response",
          "secret",
          "sensitive_memory",
          "system_prompt",
          "tool_input",
          "tool_output",
          "unredacted_memory"
        ])
    )
  end

  defp type_name(value) when is_list(value), do: :list
  defp type_name(value) when is_binary(value), do: :string
  defp type_name(value) when is_number(value), do: :number
  defp type_name(value) when is_boolean(value), do: :boolean
  defp type_name(_value), do: :term

  defp behavior_trace_ref(%BehaviorState{} = behavior, event_type) do
    %{
      trace_status: :summary_level,
      behavior_ref: behavior.behavior_id,
      behavior_type: behavior.behavior_type,
      event_type: event_type,
      event_turn_ref: behavior.closed_at_turn_ref || behavior.opened_at_turn_ref,
      decision_ref: behavior.opened_by_decision_ref,
      target_ref: behavior.target_ref,
      next_status: behavior.lifecycle_status,
      required_next_action: behavior.required_next_action
    }
  end

  defp append_once(values, value) do
    if value in values, do: values, else: values ++ [value]
  end
end

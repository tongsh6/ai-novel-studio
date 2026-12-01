defmodule NovelApplication.TraceReplayService do
  @moduledoc """
  Work/session scoped replay query for persisted turn traces.

  The service is the application boundary consumed by web/API callers: it checks
  work and session ownership before building an author-safe ReplayReport.
  """

  alias NovelApplication.{AgentRunHistory, AuthoringReplay, ReplayService, WorkService}
  alias NovelDomain.DecisionTrace
  alias NovelPersistence.{AgentRunLog, AuthorActionReceiptRepo, TraceRepository}
  alias NovelPersistence.InteractionLifecycle
  alias NovelPersistence.WorkSessionRepo

  @decision_types ~w(
    reply_only exploration capability_gap downgrade confirmation_required clarification_required rejected
    recovery fail_with_recovery tool_allowed tool_dispatched adopt_tentative cancel_waiting
    author_action replay_existing agent_run_allowed
  )a

  @event_atoms ~w(
    author_input_received frame_formed micro_plan_recorded orchestrator_decision_recorded
    reply_only_decision_recorded turn_result_emitted tool_dispatched tool_result_received
    behavior_trace_recorded behavior_resolution_recorded state_trace_recorded
    projection_hint_emitted author_action_received profile_step_executed run_failed
  )a

  @blocking_gates ~w(action_scope planner_boundary authority_budget confirmation_required)

  @doc """
  Return the latest persisted author-safe replay report for one work/session turn.
  """
  @spec fetch_turn_report(String.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, :work_not_found | :session_not_found | :trace_not_found}
  def fetch_turn_report(work_id, session_id, turn_id)
      when is_binary(work_id) and is_binary(session_id) and is_binary(turn_id) do
    with work when not is_nil(work) <- WorkService.get(work_id),
         session when not is_nil(session) <- WorkSessionRepo.get_by_work(work_id, session_id),
         [record | _] <- trace_for_turn(work_id, session_id, turn_id) do
      trace = trace_from_record(record)
      history = AuthoringReplay.fetch(work_id, session_id, turn_id)
      session_history = AuthoringReplay.fetch_session(work_id, session.id)

      metadata =
        InteractionLifecycle.trace_metadata(work_id, session_id, turn_id, record.trace_id)

      verified_trace =
        if is_map(metadata) and record.turn_result_ref == turn_id,
          do: trace,
          else: %{trace | turn_result_ref: nil}

      verified_trace = verify_profile_execution(verified_trace, work_id, session_id)
      record = %{record | tool_trace_refs: verified_trace.tool_trace_refs}

      report = verified_trace |> ReplayService.build_report() |> apply_history_integrity(history)

      {:ok,
       %{
         work_id: work.id,
         session_id: session.id,
         turn_id: turn_id,
         trace_summary:
           Map.merge(
             trace_summary(record, report),
             metadata || %{}
           )
           |> Map.put(
             :approvals,
             work_id
             |> AuthorActionReceiptRepo.list_by_source_turn(session.id, turn_id)
             |> Enum.map(&NovelApplication.ApprovalAudit.project_receipt/1)
             |> Enum.reject(&is_nil/1)
           )
           |> put_authoring_history(history)
           |> put_run_execution_counts(work_id, session_id, verified_trace.turn_result_ref)
           |> put_session_authoring_history(session_history),
         replay_report: replay_report_map(report)
       }}
    else
      nil ->
        if WorkService.get(work_id) == nil do
          {:error, :work_not_found}
        else
          {:error, :session_not_found}
        end

      [] ->
        {:error, :trace_not_found}
    end
  end

  # Profile evidence is not an ordinary ToolRequest. Resolve the actual run
  # through its delivered turn, then verify its persisted step and admission.
  defp verify_profile_execution(trace, work_id, session_id) do
    if :profile_step_executed in trace.event_order do
      refs =
        with turn_id when is_binary(turn_id) <- trace.turn_result_ref,
             {:ok, run, _source} <- AgentRunHistory.resolve(work_id, session_id, turn_id),
             true <- run.plan_ref == trace.plan_ref do
          steps = AgentRunLog.list_steps(run.id)
          events = AgentRunLog.list_events(run.id)
          Enum.filter(trace.tool_trace_refs, &valid_profile_ref?(&1, run, steps, events))
        else
          _ -> []
        end

      %{trace | tool_trace_refs: refs}
    else
      trace
    end
  end

  defp valid_profile_ref?(
         %{
           "trace_status" => "profile_execution",
           "run_ref" => run_id,
           "profile_snapshot" => %{"profile_id" => profile, "allowed_tools" => allowed},
           "tool_name" => tool,
           "tool_request_ref" => request
         } = ref,
         run,
         steps,
         events
       )
       when is_list(allowed) and is_binary(request) and is_binary(tool) do
    run.id == run_id and run.profile_ref == profile and tool in allowed and
      Enum.any?(steps, &matches_profile_step?(&1, ref)) and
      Enum.any?(events, &matches_profile_admission?(&1, request, tool))
  end

  defp valid_profile_ref?(_, _, _, _), do: false

  defp matches_profile_step?(step, ref) do
    step.id == ref["step_ref"] and step.decision_ref == ref["decision_ref"] and
      step.tool_request_ref == ref["tool_request_ref"] and
      step.tool_result_ref == ref["tool_result_ref"] and
      ref["observation_ref"] in (step.observation_refs || [])
  end

  defp matches_profile_admission?(event, request, tool) do
    event.event_type == "tool_admitted" and
      Enum.any?(event.payload["actions"] || [], fn action ->
        action["ref"] == request and action["tool_name"] == tool
      end)
  end

  # The delivered step is a different accounting scope from the run's committed
  # cumulative consumption. Resolve only the verified delivery's owning run.
  defp put_run_execution_counts(summary, work_id, session_id, turn_id)
       when is_binary(turn_id) do
    case AgentRunHistory.resolve(work_id, session_id, turn_id) do
      {:ok, run, _source} ->
        counts =
          for key <- ~w(provider_calls tool_calls),
              count = Map.get(run.consumed_budget || %{}, key),
              is_integer(count) and count >= 0,
              into: %{},
              do: {key, count}

        if map_size(counts) > 0,
          do: Map.put(summary, :run_execution_counts, counts),
          else: summary

      _ ->
        summary
    end
  end

  defp put_run_execution_counts(summary, _work_id, _session_id, _turn_id), do: summary

  defp put_authoring_history(summary, {:ok, history}),
    do: Map.put(summary, :authoring_history, history)

  defp put_authoring_history(summary, _history), do: summary

  # 会话级回查是可选的补充证据：失败时给出作者安全的状态标记，不把 turn 级
  # 回放降级、不泄漏内部原因（B81 CP4）。
  defp put_session_authoring_history(summary, {:ok, session_history}),
    do: Map.put(summary, :session_authoring_history, session_history)

  defp put_session_authoring_history(summary, {:error, _reason}),
    do: Map.put(summary, :session_authoring_history, %{status: :unavailable})

  # `"authoring_transcript"` 是 TraceReport 对外错误面的既有契约字样（语义=会话
  # canonical 创作历史缺失）；不随存储作用域迁移改名，由 AuthoringReplay 保持。
  defp apply_history_integrity(report, {:error, :authoring_transcript}) do
    %{
      report
      | result_status: :partial,
        missing_trace_refs: Enum.uniq(report.missing_trace_refs ++ ["authoring_transcript"])
    }
  end

  defp apply_history_integrity(report, _history), do: report

  # B58 CP3：AgentRun 内部步的决策 trace 由 step persister 落库时可能没有 session_id
  # （历史/后台步），但 turn_id 在同一 workspace 内仍唯一。先按 work+session+turn 精确
  # 查询；无结果时回退 work+turn，并仍校验 workspace，避免跨作品回放。route 已先验证
  # work/session 存在，本回退不扩大授权范围。
  defp trace_for_turn(work_id, session_id, turn_id) do
    case TraceRepository.list_by_scope(work_id, session_id, turn_id) do
      [] ->
        TraceRepository.list_by_turn(turn_id)
        |> Enum.filter(&(&1.workspace_id == work_id and is_nil(&1.session_id)))

      records ->
        records
    end
  end

  defp trace_from_record(record) do
    %DecisionTrace{
      trace_id: record.trace_id,
      turn_id: record.turn_id,
      frame_ref: record.frame_ref,
      plan_ref: blank_to_nil(record.plan_ref),
      decision_type: atom_from_string(record.decision_type, @decision_types, :unknown),
      no_tool_reason: record.no_tool_reason || "",
      no_behavior_reason: record.no_behavior_reason || "",
      no_write_reason: record.no_write_reason || "",
      turn_result_ref: record.turn_result_ref,
      replay_policy: record.replay_policy || %{use_recorded_frame: true, recall_provider: false},
      redaction_level:
        atom_from_string(record.redaction_level, [:author_safe, :developer], :author_safe),
      tool_trace_refs: record.tool_trace_refs || [],
      behavior_trace_refs: record.behavior_trace_refs || [],
      state_trace_refs: record.state_trace_refs || [],
      event_order:
        Enum.map(record.event_order || [], &atom_from_string(&1, @event_atoms, :unknown))
    }
    |> put_gate_lineage(record)
  end

  defp put_gate_lineage(%DecisionTrace{} = trace, record) do
    %{
      trace
      | gate_order_version: Map.get(record, :gate_order_version),
        gate_result_refs: Map.get(record, :gate_result_refs) || []
    }
  end

  defp trace_summary(record, report) do
    %{
      trace_ref: record.trace_id,
      decision_type: record.decision_type,
      no_tool_reason: record.no_tool_reason,
      no_behavior_reason: record.no_behavior_reason,
      no_write_reason: record.no_write_reason,
      first_blocking_gate: first_blocking_gate(record),
      gate_order_version: Map.get(record, :gate_order_version),
      gate_results: Map.get(record, :gate_result_refs) || [],
      plan_ref: record.plan_ref,
      frame_ref: record.frame_ref,
      context_refs: record.context_refs || [],
      tool_trace_refs: record.tool_trace_refs || [],
      behavior_trace_refs: record.behavior_trace_refs || [],
      state_trace_refs: record.state_trace_refs || [],
      replay_provider_called: report.provider_called,
      replay_result_status: Atom.to_string(report.result_status),
      replay_missing_trace_refs_count: length(report.missing_trace_refs)
    }
    |> put_tool_summary(record.tool_trace_refs || [])
    |> put_mission_summary(record.state_trace_refs || [])
  end

  # WR01c：从持久 state_trace_refs 重建使命字段——replay 成功加载后 why 面板
  # 不再丢「本章使命/本轮规划使命」（与广播 summary 同源）。
  defp put_mission_summary(summary, state_refs) when is_list(state_refs) do
    Enum.reduce(state_refs, summary, fn ref, acc ->
      case map_value(ref, :kind) do
        "chapter_mission" ->
          put_mission_fields(acc, ref, :chapter_mission)

        "planning_mission" ->
          put_mission_fields(acc, ref, :planning_mission)

        "memory_window" ->
          Map.put(acc, :memory_window, Map.drop(ref, ["kind", "ref", :kind, :ref]))

        _other ->
          acc
      end
    end)
  end

  defp put_mission_summary(summary, _state_refs), do: summary

  defp put_mission_fields(summary, ref_map, key) do
    payload = Map.drop(ref_map, ["kind", "ref", :kind, :ref])

    summary
    |> Map.put(:"#{key}_ref", map_value(ref_map, :ref))
    |> Map.put(:"#{key}_statement", map_value(ref_map, :statement))
    |> Map.put(key, payload)
  end

  defp put_tool_summary(summary, [tool_ref | _]) when is_map(tool_ref) do
    summary
    |> Map.put(:tool_name, map_value(tool_ref, :tool_name))
    |> Map.put(:tool_status, map_value(tool_ref, :tool_status))
  end

  defp put_tool_summary(summary, _), do: summary

  defp replay_report_map(report) do
    %{
      replay_report_id: report.replay_report_id,
      replay_case_ref: report.replay_case_ref,
      trace_ref: report.trace_ref,
      replay_level: Atom.to_string(report.replay_level),
      chain_summary: report.chain_summary,
      required_questions: report.required_questions,
      decision_explanations: report.decision_explanations,
      state_explanations: report.state_explanations,
      missing_trace_refs: report.missing_trace_refs,
      redaction_profile: Atom.to_string(report.redaction_profile),
      provider_called: report.provider_called,
      result_status: Atom.to_string(report.result_status),
      generated_at: report.generated_at
    }
  end

  defp atom_from_string(value, allowed, fallback) when is_atom(value) do
    if value in allowed, do: value, else: fallback
  end

  defp atom_from_string(value, allowed, fallback) when is_binary(value) do
    allowed
    |> Enum.find(&(Atom.to_string(&1) == value))
    |> Kernel.||(fallback)
  end

  defp atom_from_string(_value, _allowed, fallback), do: fallback

  defp blank_to_nil(value) when value in ["", nil], do: nil
  defp blank_to_nil(value), do: value

  # GATE-ORDER-CLOSURE：结构化 gate lineage 优先（GateResult outcome 为阻断态的第一门）；
  # 历史 trace 无 gate_result_refs 时回退 no_write_reason 文本（旧数据兼容，不伪造）。
  defp first_blocking_gate(record) when is_map(record) do
    gate_results = Map.get(record, :gate_result_refs) || []

    structured =
      Enum.find(gate_results, fn result ->
        map_value(result, :outcome) in ["soft_block", "hard_block", "recoverable_failure"]
      end)

    case structured do
      %{} = result -> map_value(result, :gate)
      nil -> first_blocking_gate_from_reason(Map.get(record, :no_write_reason))
    end
  end

  defp first_blocking_gate_from_reason(no_write_reason) when is_binary(no_write_reason) do
    Enum.find(@blocking_gates, fn gate ->
      String.contains?(no_write_reason, "blocked execution: #{gate}")
    end)
  end

  defp first_blocking_gate_from_reason(_no_write_reason), do: nil

  defp map_value(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, Atom.to_string(key))
  end
end

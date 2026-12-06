defmodule NovelApplication.TraceReplayService do
  @moduledoc """
  Unified work/session scoped replay query and author-safe checkpoint summary projection.
  Never calls a provider.
  """

  import NovelDomain.DecisionTrace, only: [ref_value: 2]

  alias NovelApplication.{
    AgentRunHistory,
    ApprovalAudit,
    AuthoringCheckpoint,
    AuthoringTranscript,
    TraceRedactor,
    WorkService
  }

  alias NovelApplication.AuthoringTranscript.Codec
  alias NovelDomain.DecisionTrace

  alias NovelPersistence.{
    AgentRunLog,
    AuthorActionReceiptRepo,
    AuthoringSessionLog,
    InteractionLifecycle,
    LongRunTaskLog,
    ProviderRunLog,
    TraceRepository,
    WorkSessionRepo
  }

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
  @internal_marker ~r/\b(?:RequestIR|request_ir|provider_session|reasoning_content|call_id|tool_call)\b|\b(?:call_|run_|turn_|ctx_|trace_|pc_)[a-z0-9_-]+|\b(?:chapter|work|character):[a-z0-9_-]+/i
  @hidden_detail "运行内部信息已隐藏。"

  @spec fetch_turn_report(String.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, :work_not_found | :session_not_found | :trace_not_found}
  def fetch_turn_report(work_id, session_id, turn_id)
      when is_binary(work_id) and is_binary(session_id) and is_binary(turn_id) do
    with work when not is_nil(work) <- WorkService.get(work_id),
         session when not is_nil(session) <- WorkSessionRepo.get_by_work(work_id, session_id),
         [record | _] <- trace_for_turn(work_id, session_id, turn_id) do
      trace = trace_from_record(record)
      history = fetch_authoring_history(work_id, session_id, turn_id)
      session_history = fetch_session_history(session.id)

      metadata =
        InteractionLifecycle.trace_metadata(work_id, session_id, turn_id, record.trace_id)

      verified_trace =
        if is_map(metadata) and record.turn_result_ref == turn_id,
          do: trace,
          else: %{trace | turn_result_ref: nil}

      verified_trace = verify_profile_execution(verified_trace, work_id, session_id)
      record = %{record | tool_trace_refs: verified_trace.tool_trace_refs}

      report = build_replay_report(verified_trace, history)

      {:ok,
       %{
         work_id: work.id,
         session_id: session.id,
         turn_id: turn_id,
         trace_summary:
           Map.merge(trace_summary(record, report), metadata || %{})
           |> Map.put(
             :approvals,
             work_id
             |> AuthorActionReceiptRepo.list_by_source_turn(session.id, turn_id)
             |> Enum.map(&ApprovalAudit.project_receipt/1)
             |> Enum.reject(&is_nil/1)
           )
           |> put_authoring_history(history)
           |> put_run_execution_counts(work_id, session_id, verified_trace.turn_result_ref)
           |> put_session_authoring_history(session_history),
         replay_report: report
       }}
    else
      nil ->
        if WorkService.get(work_id) == nil,
          do: {:error, :work_not_found},
          else: {:error, :session_not_found}

      [] ->
        {:error, :trace_not_found}
    end
  end

  @spec checkpoint_summaries(AuthoringTranscript.t() | map()) :: [map()]
  def checkpoint_summaries(%{messages: messages}) when is_list(messages) do
    for %{role: "checkpoint", blocks: blocks} <- messages,
        %{type: "checkpoint"} = block <- blocks do
      %{
        summary: safe_text(block.summary),
        omissions: Enum.map(block.omissions, &safe_text/1),
        source_names: source_names(Map.get(block, :source_refs, []))
      }
    end
  end

  def checkpoint_summaries(_transcript), do: []

  # ── Replay completeness report (consumed by frontend traceMaterialView) ──

  defp build_replay_report(%DecisionTrace{} = trace, history) do
    missing = find_missing_refs(trace)

    missing =
      if history == {:error, :authoring_transcript},
        do: Enum.uniq(missing ++ ["authoring_transcript"]),
        else: missing

    status =
      if missing == [] and trace.event_order != [] and not is_nil(trace.turn_result_ref),
        do: "complete",
        else: "partial"

    %{
      replay_report_id: NovelFoundation.ID.unique("replay"),
      trace_ref: trace.trace_id,
      missing_trace_refs: missing,
      provider_called: false,
      result_status: status,
      generated_at: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end

  defp find_missing_refs(trace) do
    missing = if is_nil(trace.turn_result_ref), do: ["turn_result_ref"], else: []
    missing = missing_if(missing, plan_chain_required?(trace), trace.plan_ref, "plan_ref")

    missing =
      missing_if(missing, tool_chain_required?(trace), trace.tool_trace_refs, "tool_trace_refs")

    missing =
      missing_if(
        missing,
        behavior_chain_required?(trace),
        trace.behavior_trace_refs,
        "behavior_trace_refs"
      )

    missing =
      missing_if(
        missing,
        state_chain_required?(trace),
        adoption_state_refs(trace),
        "state_trace_refs"
      )

    Enum.reverse(missing)
  end

  defp plan_chain_required?(trace) do
    trace.decision_type in [
      :tool_dispatched,
      :tool_allowed,
      :confirmation_required,
      :clarification_required,
      :downgrade
    ] or :micro_plan_generated in trace.event_order
  end

  defp tool_chain_required?(trace),
    do: trace.decision_type == :tool_dispatched or :tool_trace_recorded in trace.event_order

  defp behavior_chain_required?(trace) do
    trace.decision_type in [:confirmation_required, :clarification_required] or
      :behavior_trace_recorded in trace.event_order
  end

  defp state_chain_required?(trace) do
    trace.decision_type == :adopt_tentative or
      Enum.any?(
        [
          :state_trace_recorded,
          :production_state_written,
          :candidate_adopted,
          :adoption_state_changed,
          :projection_hint_emitted
        ],
        &(&1 in trace.event_order)
      )
  end

  defp adoption_state_refs(trace) do
    Enum.filter(trace.state_trace_refs, fn ref ->
      is_nil(ref_value(ref, :kind)) and
        ref_value(ref, :production_write_performed) == true and
        ref_value(ref, :event_type) in [
          :candidate_adopted,
          "candidate_adopted",
          :artifact_edited_accepted,
          "artifact_edited_accepted"
        ] and
        Enum.all?([:state_trace_ref, :adopted_state_ref], fn key ->
          val = ref_value(ref, key)
          is_binary(val) and String.trim(val) != ""
        end)
    end)
  end

  defp missing_if(missing, true, val, ref) when val in [[], nil, ""], do: [ref | missing]
  defp missing_if(missing, _required, _val, _ref), do: missing

  # ── Canonical authoring history projection ──

  defp fetch_authoring_history(work_id, session_id, turn_id) do
    case AgentRunHistory.resolve(work_id, session_id, turn_id) do
      {:ok, run, _source} -> fetch_run_checkpoint(run)
      :not_applicable -> :not_applicable
      {:error, _reason} -> {:error, :authoring_transcript}
    end
  end

  defp fetch_run_checkpoint(run) do
    with {:ok, checkpoint_data} <- task_checkpoint(run),
         {:ok, transcript, _source} <- AuthoringCheckpoint.restore(run, checkpoint_data) do
      case transcript do
        nil -> absent_history(run)
        transcript -> {:ok, checkpoint_summaries(transcript)}
      end
    else
      _ -> {:error, :authoring_transcript}
    end
  end

  defp task_checkpoint(%{long_run_task_ref: nil, run_mode: "durable"}),
    do: {:error, :checkpoint_task_missing}

  defp task_checkpoint(%{long_run_task_ref: nil}), do: {:ok, nil}

  defp task_checkpoint(%{long_run_task_ref: task_ref} = run) do
    case LongRunTaskLog.get(task_ref) do
      nil -> {:error, :checkpoint_task_missing}
      task -> validate_task_checkpoint(task, run)
    end
  end

  defp validate_task_checkpoint(task, run) do
    agent_run = map_value(task.checkpoint_data, :agent_run)
    header_run_id = map_value(agent_run, :run_id)
    version = map_value(agent_run, :checkpoint_version)

    if task.workspace_id == run.work_id and
         is_binary(task.parent_turn_ref) and task.parent_turn_ref == run.parent_turn_ref and
         version == 3 and
         is_binary(header_run_id) and header_run_id == run.id do
      {:ok, task.checkpoint_data}
    else
      {:error, :checkpoint_identity_mismatch}
    end
  end

  defp absent_history(run) do
    consumed_zero? = map_value(run.consumed_budget, :provider_calls) in [0, "0"]

    if run.run_mode == "bounded" and consumed_zero? and ProviderRunLog.list_runs(run.id) == [],
      do: :not_applicable,
      else: {:error, :authoring_transcript}
  end

  defp fetch_session_history(session_id) do
    case AuthoringSessionLog.fetch_session(session_id) do
      {:ok, %{rows: messages}} ->
        transcript = %{
          messages: messages |> Enum.map(&Map.get(&1, :message)) |> Codec.normalize_messages()
        }

        {:ok,
         %{
           status: :ok,
           turn_count: Enum.count(messages, &(Map.get(&1, :role) == "user")),
           run_count:
             messages
             |> Enum.map(&Map.get(&1, :run_id))
             |> Enum.reject(&is_nil/1)
             |> Enum.uniq()
             |> length(),
           checkpoints: checkpoint_summaries(transcript)
         }}

      {:error, _reason} ->
        {:error, :authoring_transcript}
    end
  rescue
    _error -> {:error, :authoring_transcript}
  end

  defp source_names(refs) do
    refs
    |> Enum.flat_map(fn
      ref when is_map(ref) ->
        case map_value(ref, :display_name) || map_value(ref, :title) || map_value(ref, :name) do
          name when is_binary(name) and name != "" -> [safe_text(name)]
          _ -> []
        end

      _ ->
        []
    end)
    |> Enum.uniq()
  end

  defp safe_text(text) do
    if Regex.match?(@internal_marker, text),
      do: @hidden_detail,
      else: TraceRedactor.author_safe(text)
  end

  # ── Profile verification & trace summary projection ──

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
      Enum.any?(steps, fn step ->
        step.id == ref["step_ref"] and step.decision_ref == ref["decision_ref"] and
          step.tool_request_ref == ref["tool_request_ref"] and
          step.tool_result_ref == ref["tool_result_ref"] and
          ref["observation_ref"] in (step.observation_refs || [])
      end) and
      Enum.any?(events, fn event ->
        event.event_type == "tool_admitted" and
          Enum.any?(event.payload["actions"] || [], fn action ->
            action["ref"] == request and action["tool_name"] == tool
          end)
      end)
  end

  defp valid_profile_ref?(_, _, _, _), do: false

  defp put_run_execution_counts(summary, work_id, session_id, turn_id) when is_binary(turn_id) do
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

  defp put_session_authoring_history(summary, {:ok, session_history}),
    do: Map.put(summary, :session_authoring_history, session_history)

  defp put_session_authoring_history(summary, {:error, _reason}),
    do: Map.put(summary, :session_authoring_history, %{status: :unavailable})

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
        Enum.map(record.event_order || [], &atom_from_string(&1, @event_atoms, :unknown)),
      gate_order_version: Map.get(record, :gate_order_version),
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
      replay_result_status: report.result_status,
      replay_missing_trace_refs_count: length(report.missing_trace_refs)
    }
    |> put_tool_summary(record.tool_trace_refs || [])
    |> put_mission_summary(record.state_trace_refs || [])
  end

  defp put_mission_summary(summary, state_refs) when is_list(state_refs) do
    Enum.reduce(state_refs, summary, fn ref, acc ->
      case map_value(ref, :kind) do
        "chapter_mission" ->
          put_mission_fields(acc, ref, :chapter_mission)

        "planning_mission" ->
          put_mission_fields(acc, ref, :planning_mission)

        "memory_window" ->
          Map.put(acc, :memory_window, Map.drop(ref, ["kind", "ref", :kind, :ref]))

        _ ->
          acc
      end
    end)
  end

  defp put_mission_summary(summary, _), do: summary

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

  defp atom_from_string(value, allowed, fallback) when is_atom(value),
    do: if(value in allowed, do: value, else: fallback)

  defp atom_from_string(value, allowed, fallback) when is_binary(value),
    do: Enum.find(allowed, &(Atom.to_string(&1) == value)) || fallback

  defp atom_from_string(_value, _allowed, fallback), do: fallback

  defp blank_to_nil(value) when value in ["", nil], do: nil
  defp blank_to_nil(value), do: value

  defp first_blocking_gate(record) when is_map(record) do
    structured =
      (Map.get(record, :gate_result_refs) || [])
      |> Enum.find(
        &(map_value(&1, :outcome) in ["soft_block", "hard_block", "recoverable_failure"])
      )

    case structured do
      %{} = result -> map_value(result, :gate)
      nil -> first_blocking_gate_from_reason(Map.get(record, :no_write_reason))
    end
  end

  defp first_blocking_gate_from_reason(reason) when is_binary(reason),
    do: Enum.find(@blocking_gates, &String.contains?(reason, "blocked execution: #{&1}"))

  defp first_blocking_gate_from_reason(_), do: nil

  defp map_value(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_value(_, _), do: nil
end

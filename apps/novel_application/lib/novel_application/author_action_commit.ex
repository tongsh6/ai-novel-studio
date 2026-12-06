defmodule NovelApplication.AuthorActionCommit do
  @moduledoc """
  Short, deterministic author actions commit their actual effect, formal result,
  DecisionTrace and strict receipt together. No model or derived maintenance is
  dispatched in this transaction. The Channel only publishes the committed facts.
  """

  alias NovelApplication.{
    ActionIdempotencyLedger,
    ActionIdempotencyService,
    AdoptionConfirmation,
    AdoptionWorkflow,
    AuthorActionAdmission,
    FactInventoryProposal,
    ShortAuthorActionReceipt,
    WorkDirectionAdoption
  }

  alias NovelDomain.BehaviorState
  alias NovelPersistence.{AgentRunLog, InteractionLifecycle, WorkSessionRepo}

  @doc "Distinguish adoption confirmation from a tool/AgentRun confirmation by persisted source."
  def adoption_confirmation?(input, scope) do
    case AuthorActionAdmission.source_turn_result(
           scope.work_id,
           scope.session_id,
           input.source_turn_ref
         ) do
      {:ok, source} -> AdoptionConfirmation.source?(source, input)
      _ -> false
    end
  end

  @doc "Commit a currently offered deterministic author action, or replay its original receipt."
  def execute(input, scope) do
    outcome = AgentRunLog.transaction(fn -> admit(input, scope) end)
    finish(outcome, input, scope)
  end

  defp admit(input, scope) do
    with :ok <- active_session(scope),
         {:ok, _key} <- required_key(input, scope) do
      case ActionIdempotencyService.lookup(input, scope) do
        {:duplicate, entry} -> {:ok, {:duplicate, entry}}
        {:conflict, _} -> {:error, :idempotency_payload_conflict}
        {:error, _} = error -> error
        :miss -> commit(input, scope)
      end
    end
  end

  defp active_session(%{work_id: work, session_id: session})
       when is_binary(work) and is_binary(session) do
    case WorkSessionRepo.get_by_work(work, session) do
      %{status: "ACTIVE"} -> :ok
      _ -> {:error, :author_action_scope_unavailable}
    end
  end

  defp active_session(_), do: {:error, :author_action_scope_unavailable}

  defp required_key(input, scope) do
    case ActionIdempotencyLedger.key_attrs(input, scope) do
      {:ok, _} = key -> key
      :skip -> {:error, :idempotency_key_required}
    end
  end

  defp commit(input, scope) do
    with {:ok, source} <- current_source(input, scope),
         {:ok, action_result, turn_result} <- apply_action(input, source, scope),
         turn_result = scope_result(turn_result, scope),
         {:ok, trace} <- author_action_trace_attrs(scope, turn_result),
         {:ok, :recorded} <- persist_result(scope, turn_result, trace),
         {:ok, result} <-
           ShortAuthorActionReceipt.record(input, scope, action_result, turn_result) do
      {:ok, {:committed, source, result, turn_result}}
    else
      :skip -> {:error, :author_action_trace_missing}
      {:error, _} = error -> error
    end
  end

  defp apply_action(%{action_type: "choose_candidate"} = input, source, scope) do
    source =
      source
      |> Map.put_new("work_id", scope.work_id)
      |> Map.put(:current_work_id, scope.work_id)

    case WorkDirectionAdoption.apply(input, source) do
      {:ok, %{status: "accepted", persistence: nil}, _turn} ->
        {:error, :direction_effect_missing}

      outcome ->
        outcome
    end
  end

  defp apply_action(%{action_type: type} = input, source, scope)
       when type in ["confirm_before_execute", "reject_or_cancel_confirmation"] do
    AdoptionConfirmation.execute(input, source, scope)
  end

  defp apply_action(input, source, scope) do
    if AdoptionConfirmation.pending_action_allowed?(scope) do
      AdoptionWorkflow.author_action(input, source, scope, previous_behavior(scope), nil)
    else
      {:error, :adoption_confirmation_requires_decision}
    end
  end

  # Direction choices are session-bound, not work-wide pending artifacts.
  defp current_source(%{action_type: "choose_candidate"} = input, scope) do
    AuthorActionAdmission.source_turn_result(
      scope.work_id,
      scope.session_id,
      input.source_turn_ref
    )
  end

  # B46: an active session may resolve a work-wide pending object. Its action
  # authorization still comes from the actual persisted source session/turn,
  # not the caller's cached result or a guessed work-only turn.
  defp current_source(input, scope) do
    pending = WorkSessionRepo.adoption_inbox(scope.work_id).pending_adoptions

    case Enum.filter(pending, &(&1["artifact_id"] == input.target_ref)) do
      [%{"source_turn_ref" => ref, "source_session_id" => session}]
      when ref == input.source_turn_ref ->
        AuthorActionAdmission.source_turn_result(scope.work_id, session, ref)

      _ ->
        {:error, "pending artifact is no longer available"}
    end
  end

  defp previous_behavior(scope) do
    case WorkSessionRepo.latest_behavior_snapshot(scope.work_id, scope.session_id) do
      {:ok, %BehaviorState{} = behavior} -> BehaviorState.summary(behavior)
      _ -> nil
    end
  end

  defp scope_result(turn_result, scope) do
    turn_result
    |> Map.merge(%{
      workspace_id: scope.work_id,
      work_id: scope.work_id,
      session_id: scope.session_id
    })
    |> Map.update!(:trace_summary, &Map.put_new(&1, :trace_ref, "trace:#{turn_result.turn_id}"))
    |> FactInventoryProposal.revalidate(scope.work_id)
    |> FactInventoryProposal.attach_if_adopted(scope.work_id)
    |> InteractionLifecycle.bind_result_identity(%{
      workspace_id: scope.work_id,
      session_id: scope.session_id
    })
  end

  defp persist_result(scope, turn_result, trace) do
    InteractionLifecycle.call(:result, %{
      workspace_id: scope.work_id,
      session_id: scope.session_id,
      run_id: nil,
      turn_result: turn_result,
      decision_trace: trace,
      status: "completed"
    })
  end

  defp finish({:ok, {:committed, source, result, turn}}, input, scope) do
    AdoptionWorkflow.maintain_committed_accept(source, input, scope, result)
    {:ok, result, turn}
  end

  defp finish({:ok, {:duplicate, entry}}, _input, _scope), do: {:duplicate, entry}

  defp finish({:error, reason}, _input, _scope) when is_binary(reason) or is_atom(reason),
    do: {:error, reason}

  defp finish({:error, _reason}, _input, _scope), do: {:error, :author_action_commit_failed}

  # Project existing author-action TurnResult evidence into its formal DecisionTrace.
  defp author_action_trace_attrs(scope, turn_result) do
    trace_summary = trace_map_field(turn_result, :trace_summary)
    trace_ref = trace_map_field(trace_summary, :trace_ref)

    if is_binary(trace_ref) and trace_ref != "" do
      turn_id = trace_map_field(turn_result, :turn_id)

      {:ok,
       %{
         workspace_id: scope.work_id,
         session_id: scope.session_id,
         trace_id: trace_ref,
         turn_id: turn_id,
         frame_ref:
           trace_map_field(turn_result, :frame_ref) ||
             trace_map_field(trace_summary, :frame_ref) ||
             "author_action:#{turn_id}",
         plan_ref:
           trace_map_field(turn_result, :plan_ref) ||
             trace_map_field(trace_summary, :plan_ref),
         decision_type: trace_string_field(trace_summary, :decision_type, "author_action"),
         no_tool_reason:
           trace_string_field(
             trace_summary,
             :no_tool_reason,
             "author_action_does_not_call_tool"
           ),
         no_behavior_reason:
           trace_string_field(trace_summary, :no_behavior_reason, "author_action_resolved"),
         no_write_reason:
           trace_string_field(trace_summary, :no_write_reason, "no production write"),
         turn_result_ref: turn_id,
         replay_policy:
           trace_map_field(trace_summary, :replay_policy) ||
             %{use_recorded_frame: true, recall_provider: false},
         redaction_level: "author_safe",
         tool_trace_refs: trace_ref_list(trace_summary, :tool_trace_refs),
         behavior_trace_refs: trace_ref_list(trace_summary, :behavior_trace_refs),
         state_trace_refs: trace_ref_list(trace_summary, :state_trace_refs),
         event_order: trace_event_order(trace_summary)
       }}
    else
      :skip
    end
  end

  defp trace_ref_list(trace_summary, key) do
    trace_summary |> trace_map_field(key) |> List.wrap() |> Enum.filter(&is_map/1)
  end

  defp trace_event_order(trace_summary) do
    case trace_map_field(trace_summary, :event_order) do
      [_ | _] = events -> Enum.map(events, &to_string/1)
      _ -> ["author_action_received", "turn_result_emitted"]
    end
  end

  defp trace_string_field(map, key, default) do
    case trace_map_field(map, key) do
      value when is_binary(value) and value != "" -> value
      value when is_atom(value) -> Atom.to_string(value)
      value when not is_nil(value) -> to_string(value)
      _ -> default
    end
  end

  defp trace_map_field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp trace_map_field(_, _), do: nil
end

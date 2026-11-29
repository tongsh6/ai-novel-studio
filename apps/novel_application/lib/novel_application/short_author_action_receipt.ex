defmodule NovelApplication.ShortAuthorActionReceipt do
  @moduledoc "Record and qualify the formal receipt of a committed deterministic author action. Reuses the existing semantic key and receipt repository."

  alias NovelApplication.ActionIdempotencyLedger
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.AuthorActionReceiptRepo

  @doc "Deterministic artifact actions use the same strict semantic receipt without inventing a run."
  def supported?(type),
    do: type in ["accept", "discard", "edit_then_accept", "choose_candidate"]

  def supported_receipt?(receipt, input) do
    supported?(input.action_type) or
      (NovelApplication.AdoptionConfirmation.action_type?(input.action_type) and
         is_binary(receipt.behavior_ref) and is_nil(receipt.result["run_id"]) and
         is_binary(receipt.result["target_artifact_ref"]))
  end

  def record(input, scope, result, turn) do
    case ActionIdempotencyLedger.key_attrs(input, scope) do
      {:ok, attrs} ->
        result =
          result
          |> then(&NovelApplication.ApprovalAudit.enrich(input, &1))
          |> Map.merge(%{
            turn_id: turn.turn_id,
            trace_ref: turn.trace_summary.trace_ref,
            source_turn_ref: input.source_turn_ref
          })
          |> put_committed_target(input)

        stored =
          Map.merge(result, %{
            admission_version: ActionIdempotencyLedger.action_semantic_version(),
            semantic_digest: ActionIdempotencyLedger.action_semantic_digest(input)
          })

        attrs =
          if NovelApplication.AdoptionConfirmation.action_type?(input.action_type),
            do: Map.put(attrs, :behavior_ref, input.behavior_ref),
            else: attrs

        case AuthorActionReceiptRepo.insert_strict(attrs, stored) do
          {:ok, receipt} ->
            {:ok, Map.put(result, :receipt_id, receipt.id)}

          error ->
            error
        end

      :skip ->
        {:error, :idempotency_key_required}
    end
  end

  defp put_committed_target(result, %{action_type: "choose_candidate"}), do: result

  defp put_committed_target(result, input),
    do: Map.put(result, :target_artifact_ref, input.target_ref)

  defp committed_target_matches?(stored, %{action_type: "choose_candidate"} = input),
    do:
      stored["candidate_ref"] == input.candidate_ref and input.target_ref == input.candidate_ref and
        stored["candidate_set_ref"] == input.candidate_set_ref

  defp committed_target_matches?(stored, input),
    do: stored["target_artifact_ref"] == input.target_ref

  def project(receipt, input, scope) do
    stored = receipt.result
    turn_id = stored["turn_id"]

    with true <- stored["source_turn_ref"] == input.source_turn_ref,
         true <- committed_target_matches?(stored, input),
         {:ok, turn} <-
           NovelApplication.AuthorActionAdmission.source_turn_result(
             scope.work_id,
             scope.session_id,
             turn_id
           ),
         true <- turn["parent_turn_id"] == input.source_turn_ref,
         trace_ref when is_binary(trace_ref) <- get_in(turn, ["trace_summary", "trace_ref"]),
         true <- trace_ref == stored["trace_ref"],
         true <- committed_effect_matches?(stored, turn, input, scope),
         %{workspace_id: work, session_id: session, turn_id: ^turn_id, turn_result_ref: ^turn_id} <-
           NovelPersistence.TraceRepository.get_by_trace_id(trace_ref),
         true <- work == scope.work_id and session == scope.session_id do
      entry = receipt |> AuthorActionReceiptRepo.entry_from_record()
      result = entry.result |> Map.put(:receipt_id, receipt.id)

      {:duplicate,
       Map.merge(entry, %{result: result, turn_results: replayable_turns(turn, scope)})}
    else
      _ -> {:error, :committed_action_result_missing_or_misbound}
    end
  end

  # An old needs_confirmation receipt remains historical but cannot reopen a
  # closed behavior in the workbench by delivering its former active snapshot.
  defp replayable_turns(
         %{
           "status" => "needs_confirmation",
           "behavior_state" => %{"active" => %{"behavior_id" => id}}
         } = turn,
         scope
       ) do
    case NovelPersistence.WorkSessionRepo.latest_behavior_snapshot(
           scope.work_id,
           scope.session_id
         ) do
      {:ok, %{behavior_id: ^id}} -> [turn]
      _ -> []
    end
  end

  defp replayable_turns(%{"adoption_state" => %{"pending" => [_ | _] = pending}} = turn, scope) do
    current = NovelPersistence.WorkSessionRepo.adoption_inbox(scope.work_id).pending_adoptions

    if Enum.all?(pending, fn item ->
         Enum.any?(
           current,
           &(&1["artifact_id"] == item["artifact_id"] and &1["source_turn_ref"] == turn["turn_id"])
         )
       end), do: [turn], else: []
  end

  defp replayable_turns(turn, _scope), do: [turn]

  defp committed_effect_matches?(stored, turn, %{action_type: type} = input, _scope)
       when type in ["confirm_before_execute", "reject_or_cancel_confirmation"] do
    closed =
      Enum.any?(get_in(turn, ["behavior_state", "history"]) || [], fn behavior ->
        behavior["behavior_id"] == input.behavior_ref and
          get_in(behavior, ["resolution", "action_id"]) == input.action_id and
          get_in(behavior, ["resolution", "idempotency_key"]) == input.idempotency_key and
          behavior["closed_at_turn_ref"] == turn["turn_id"]
      end)

    closed and
      if stored["status"] == "cancelled" do
        get_in(turn, ["truthfulness", "production_write_performed"]) == false and
          Enum.any?(
            get_in(turn, ["adoption_state", "pending"]) || [],
            &(&1["artifact_id"] == input.target_ref)
          )
      else
        committed_effect_matches?(stored, turn, input.target_ref)
      end
  end

  defp committed_effect_matches?(stored, turn, %{action_type: "choose_candidate"} = input, scope) do
    decision = turn["adoption_decision"]

    is_map(decision) and decision == stored["adoption_decision"] and
      decision["candidate_ref"] == input.candidate_ref and
      direction_effect_matches?(stored, turn, input, scope, decision)
  end

  defp committed_effect_matches?(stored, turn, input, _scope),
    do: committed_effect_matches?(stored, turn, input.target_ref)

  defp direction_effect_matches?(%{"status" => "accepted"} = stored, turn, input, scope, decision) do
    persisted = stored["persistence"]
    mutation_id = get_in(persisted || %{}, ["mutation_id"])
    memory_id = get_in(persisted || %{}, ["memory_item_id"])
    decision_ref = decision["adoption_decision_id"]

    is_binary(mutation_id) and is_binary(memory_id) and is_binary(decision_ref) and
      decision["adopted_state_ref"] == memory_id and
      get_in(turn, ["truthfulness", "mutation_ref"]) == mutation_id and
      get_in(turn, ["truthfulness", "state_persisted"]) == true and
      NovelPersistence.AdoptionRepository.direction_effect_matches?(
        scope.work_id,
        input.source_turn_ref,
        input.candidate_ref,
        decision_ref,
        persisted
      )
  end

  defp direction_effect_matches?(stored, turn, _input, _scope, _decision) do
    stored["status"] in ["needs_confirmation", "rejected", "failed"] and
      is_nil(stored["persistence"]) and get_in(turn, ["truthfulness", "state_persisted"]) == false
  end

  defp committed_effect_matches?(%{"status" => "accepted"} = stored, turn, ref) do
    mutation = get_in(stored, ["persistence", "mutation_id"])

    Enum.any?(get_in(turn, ["adoption_state", "resolved"]) || [], fn item ->
      item["artifact_id"] == ref and
        item["adoption_status"] in [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()] and
        item["mutation_ref"] == mutation and is_binary(mutation)
    end)
  end

  defp committed_effect_matches?(%{"status" => "discarded"}, turn, ref) do
    Enum.any?(
      get_in(turn, ["adoption_state", "resolved"]) || [],
      &(&1["artifact_id"] == ref and &1["adoption_status"] == AdoptionStatus.discarded())
    )
  end

  defp committed_effect_matches?(stored, turn, ref) do
    stored["status"] in ["needs_confirmation", "rejected", "failed"] and
      stored["artifact_id"] == ref and turn["adoption_decision"] == stored["decision"] and
      get_in(turn, ["truthfulness", "production_write_performed"]) == false
  end
end

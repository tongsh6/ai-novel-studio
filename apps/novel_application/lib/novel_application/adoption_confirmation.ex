defmodule NovelApplication.AdoptionConfirmation do
  @moduledoc """
  Necessary adoption confirmation consumes the actual current pending material and
  the one open behavior in the existing short author-action transaction.
  """

  alias NovelApplication.{ActionValidator, AdoptionWorkflow, AvailableActionBuilder}
  alias NovelDomain.BehaviorState
  alias NovelPersistence.{AuthorActionReceiptRepo, WorkSessionRepo}

  @types ~w(confirm_before_execute reject_or_cancel_confirmation)

  def action_type?(type), do: type in @types

  def source?(source, input) do
    with true <- action_type?(input.action_type),
         %BehaviorState{} = behavior <- source_behavior(source),
         true <- behavior.target_ref == input.target_ref,
         %{"adoption_action_type" => type, "confirmation_risks" => risks} <-
           NovelCommon.RequestIR.json_value(behavior.constraints),
         true <- type in ["accept", "edit_then_accept"] and is_map(risks),
         {:ok, _artifact} <- pending(source, input.target_ref) do
      true
    else
      _ -> false
    end
  end

  def pending_action_allowed?(scope) do
    case WorkSessionRepo.latest_behavior_snapshot(scope.work_id, scope.session_id) do
      {:ok, %BehaviorState{} = behavior} ->
        not (BehaviorState.open?(behavior) and
               is_binary(field(behavior.constraints, :adoption_action_type)))

      _ ->
        true
    end
  end

  @doc "The author-edited material is kept in the current pending snapshot, not written to canon."
  def attach_pending(turn, artifact) do
    entry =
      artifact
      |> NovelCommon.RequestIR.json_value()
      |> Map.put("source_turn_ref", turn.turn_id)
      |> Map.drop(["source_session_id"])

    turn
    |> Map.put(:adoption_state, %{pending: [entry], resolved: []})
    |> Map.put(:ui_cards, [pending_card(entry)])
    |> opening_offers(artifact)
  end

  # The same pending draft remains actionable from the work-wide inbox when a
  # new session replaces this one. While this confirmation is active, ordinary
  # actions are unavailable; the runtime checks current authority.
  defp opening_offers(%{status: "needs_confirmation"} = turn, artifact) do
    trace_ref = "trace:#{turn.turn_id}"
    behavior_id = turn.behavior_state.active.behavior_id

    turn
    |> Map.update!(
      :available_actions,
      &(&1 ++ AvailableActionBuilder.reoffer_artifact_actions(artifact, turn.turn_id))
    )
    |> put_in([:behavior_state, :active, :trace_ref], trace_ref)
    |> Map.update!(:trace_summary, fn summary ->
      open = %{
        behavior_ref: behavior_id,
        event_type: :open,
        next_status: :awaiting_author,
        event_turn_ref: turn.turn_id,
        target_ref: field(artifact, :artifact_id),
        trace_ref: trace_ref
      }

      summary
      |> Map.put(:trace_ref, trace_ref)
      |> Map.update(:behavior_trace_refs, [open], &(&1 ++ [open]))
    end)
  end

  defp opening_offers(turn, _artifact), do: turn

  def execute(input, source, scope) do
    with true <- source?(source, input),
         :ok <- ActionValidator.validate(input, source),
         %BehaviorState{} = behavior <- source_behavior(source),
         :ok <- current_behavior(behavior, input, scope),
         {:ok, artifact} <- pending(source, input.target_ref),
         {:ok, result, turn} <- apply_decision(input, source, scope, behavior) do
      finish(input, behavior, artifact, result, turn)
    else
      false -> {:error, :adoption_confirmation_source_missing}
      {:error, _} = error -> error
      _ -> {:error, :adoption_confirmation_unavailable}
    end
  end

  defp current_behavior(behavior, input, scope) do
    with true <- BehaviorState.open?(behavior),
         true <- behavior.behavior_id == input.behavior_ref,
         true <- behavior.opened_at_turn_ref == input.source_turn_ref,
         {:ok, %BehaviorState{} = actual} <-
           WorkSessionRepo.latest_behavior_snapshot(scope.work_id, scope.session_id),
         true <- actual == behavior,
         nil <-
           AuthorActionReceiptRepo.get_by_behavior(
             scope.work_id,
             scope.session_id,
             behavior.behavior_id
           ) do
      :ok
    else
      _ -> {:error, :adoption_confirmation_not_current}
    end
  end

  defp apply_decision(input, source, scope, behavior) do
    params = %{
      "artifact_id" => input.target_ref,
      "work_id" => scope.work_id,
      "session_id" => scope.session_id,
      "source_turn_ref" => input.source_turn_ref,
      "action_id" => input.action_id,
      "action_type" => input.action_type,
      "behavior_ref" => input.behavior_ref,
      "idempotency_key" => input.idempotency_key
    }

    case input.action_type do
      "confirm_before_execute" ->
        constraints = NovelCommon.RequestIR.json_value(behavior.constraints)

        params =
          Map.merge(params, %{
            "confirmed_risks" => constraints["confirmation_risks"],
            "adoption_action_type" => constraints["adoption_action_type"],
            "confirmation_satisfied" => true
          })

        AdoptionWorkflow.handle_adopt(
          source,
          params,
          NovelApplication.persistence_adoption_writer(),
          NovelApplication.persistence_overwrite_reader(),
          nil
        )

      "reject_or_cancel_confirmation" ->
        AdoptionWorkflow.handle_confirmation_reject(source, params)
    end
  end

  # A changed risk is not authorized by the previous confirmation. No partial
  # result is committed; the author can cancel and request a fresh decision.
  defp finish(_input, _behavior, _artifact, %{status: "needs_confirmation"}, _turn),
    do: {:error, :adoption_confirmation_risks_changed}

  defp finish(input, behavior, artifact, result, turn) do
    lifecycle =
      case result.status do
        "accepted" -> :resolved
        "cancelled" -> :cancelled
        _ -> :failed
      end

    closed = %{
      behavior
      | lifecycle_status: lifecycle,
        closed_at_turn_ref: turn.turn_id,
        available_actions: [],
        resolution: %{
          ref: "behavior_resolution:#{turn.turn_id}",
          status: Atom.to_string(lifecycle),
          action_id: input.action_id,
          action_type: input.action_type,
          source_turn_ref: input.source_turn_ref,
          idempotency_key: input.idempotency_key,
          artifact_id: input.target_ref
        }
    }

    turn =
      turn
      |> Map.put(:parent_turn_id, input.source_turn_ref)
      |> Map.put(:behavior_state, BehaviorState.snapshot(closed))
      |> Map.update!(:trace_summary, fn summary ->
        Map.put(summary, :behavior_trace_refs, [
          %{
            behavior_ref: behavior.behavior_id,
            event_type: lifecycle,
            event_turn_ref: turn.turn_id,
            target_ref: input.target_ref,
            next_status: lifecycle,
            resolution_ref: closed.resolution.ref
          }
        ])
      end)
      |> maybe_reoffer(artifact, lifecycle)

    {:ok, Map.merge(result, %{action_id: input.action_id, action_type: input.action_type}), turn}
  end

  defp maybe_reoffer(turn, _artifact, :resolved), do: turn

  defp maybe_reoffer(turn, artifact, lifecycle) do
    turn =
      turn
      |> attach_pending(artifact)
      |> Map.put(
        :available_actions,
        AvailableActionBuilder.reoffer_artifact_actions(artifact, turn.turn_id)
      )

    if lifecycle == :cancelled do
      Map.put(turn, :assistant_message, %{text: "已取消采纳；当前草稿仍保留为待采纳，作品事实未改变。"})
    else
      turn
    end
  end

  defp pending(source, target) do
    case Enum.filter(
           field(field(source, :adoption_state), :pending) || [],
           &(field(&1, :artifact_id) == target)
         ) do
      [artifact] -> {:ok, artifact}
      _ -> {:error, :adoption_confirmation_material_missing}
    end
  end

  defp source_behavior(source) do
    source |> field(:behavior_state) |> field(:active) |> BehaviorState.from_map()
  end

  # Re-present only actual existing candidate material. Flat author edits take
  # precedence over the historical model item bodies; structured edits retain items.
  defp pending_card(entry) do
    payload = field(entry, :payload) || %{}
    content = field(payload, :content)
    id = field(entry, :artifact_id)

    %{
      card_type: "candidate_set",
      priority: "high",
      visibility: "always",
      tentative: true,
      title:
        field(List.first(field(payload, :items) || []), :title) || field(payload, :title) ||
          "待采纳内容",
      body: content,
      items: if(is_binary(content), do: [], else: field(payload, :items) || []),
      artifact_refs: [id],
      candidate_set_ref: id,
      artifact_type: field(entry, :artifact_type)
    }
    |> Map.reject(fn {_key, value} -> is_nil(value) end)
  end

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
  defp field(_, _), do: nil
end

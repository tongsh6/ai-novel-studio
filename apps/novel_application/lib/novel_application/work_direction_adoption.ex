defmodule NovelApplication.WorkDirectionAdoption do
  @moduledoc "Evaluate a real direction choice and project its governed-memory effect. Production writes belong to AuthorActionCommit's short transaction."

  alias NovelApplication.{ActionValidator, AdoptionBoundary}
  alias NovelDomain.{AdoptionDecision, AuthorActionInput, CandidateSet}
  alias NovelPersistence.AdoptionRepository

  def apply(
        %AuthorActionInput{action_type: "choose_candidate"} = action_input,
        source_turn_result
      ) do
    with :ok <- ActionValidator.validate(action_input, source_turn_result),
         {:ok, candidate_set} <- candidate_set_from_turn_result(source_turn_result, action_input),
         {:ok, chosen_candidate} <- chosen_candidate(candidate_set, action_input.candidate_ref) do
      decision =
        AdoptionBoundary.evaluate(
          candidate_set,
          chosen_candidate,
          nil,
          candidate_adoption_scope(source_turn_result)
        )

      with {:ok, persisted} <-
             persist_direction_adoption(
               decision,
               candidate_set,
               chosen_candidate,
               source_turn_result
             ) do
        turn_id = NovelFoundation.ID.unique("turn")
        decision = bind_direction_decision(decision, action_input, turn_id, persisted)

        result =
          candidate_action_result(action_input, decision) |> Map.put(:persistence, persisted)

        {:ok, result,
         candidate_turn_result(source_turn_result, chosen_candidate, decision, turn_id, persisted)}
      end
    end
  end

  # AU09 T2/A（2026-10-31）：方向采纳 adopt_tentative 时写 governed memory（WORK_DIRECTION）。
  # 未采纳/需确认/拒绝/幂等重复均不写；写入失败让动作失败，不静默 accepted。
  defp persist_direction_adoption(
         %AdoptionDecision{decision_type: :adopt_tentative, adoption_decision_id: decision_id},
         %CandidateSet{candidate_type: :direction} = candidate_set,
         candidate,
         source_turn_result
       ) do
    work_id = candidate.work_id || map_field(source_turn_result, :work_id)
    candidate_ref = candidate.candidate_id

    cond do
      # Non-persistent facade has no actual direction-memory effect.
      not match?({:ok, _}, Ecto.UUID.cast(work_id)) ->
        {:ok, nil}

      blank?(candidate_ref) ->
        {:error, "direction adoption missing candidate identity"}

      not AdoptionRepository.in_transaction?() ->
        {:error, :direction_requires_author_action_commit}

      AdoptionRepository.direction_mutation_exists?(work_id, candidate_ref) ->
        {:error, :direction_effect_without_matching_receipt}

      true ->
        persist_new_direction(work_id, candidate_set, candidate, decision_id)
    end
  end

  defp persist_direction_adoption(_decision, _candidate_set, _candidate, _source_turn_result),
    do: {:ok, nil}

  defp persist_new_direction(work_id, candidate_set, candidate, decision_id) do
    attrs = %{
      actor_ref: "author",
      work_id: work_id,
      source_turn_ref: candidate_set.turn_id,
      source_task_ref: "decision:#{decision_id}",
      artifact_id: candidate.candidate_id,
      artifact_type: :work_direction,
      base_revision: 1,
      content: candidate.content_ref || candidate.summary,
      summary: candidate.summary,
      direction_scope: "WORK",
      extra_tags: direction_tags(candidate, candidate_set, decision_id)
    }

    case AdoptionRepository.persist(attrs) do
      {:ok, persisted} -> {:ok, Map.put(persisted, :persisted, true)}
      {:error, reason} -> {:error, reason}
    end
  end

  defp bind_direction_decision(decision, input, turn_id, persisted) do
    %{
      decision
      | source_action_ref: input.action_id,
        decision_trace_ref: "trace:#{turn_id}",
        adopted_state_ref: persisted && persisted.memory_item_id,
        state_trace_ref: persisted && decision.state_trace_ref,
        projection_hints: []
    }
  end

  defp direction_tags(candidate, candidate_set, decision_id) do
    [
      "candidate:#{candidate.candidate_id}",
      "candidate_set:#{candidate_set.candidate_set_id}",
      "decision:#{decision_id}",
      "risk:#{candidate.risk_hint || :low}"
    ]
  end

  defp candidate_set_from_turn_result(source_turn_result, action_input) do
    candidates =
      source_turn_result
      |> map_field(:candidate_directions)
      |> List.wrap()
      |> Enum.map(&candidate_direction_to_boundary_candidate/1)
      |> Enum.reject(&is_nil/1)

    cond do
      candidates == [] ->
        {:error, "candidate set has no candidates"}

      blank?(action_input.candidate_set_ref) ->
        {:error, "choose_candidate missing candidate_set_ref"}

      blank?(action_input.candidate_ref) ->
        {:error, "choose_candidate missing candidate_ref"}

      true ->
        {:ok,
         %CandidateSet{
           candidate_set_id: action_input.candidate_set_ref,
           turn_id: map_field(source_turn_result, :turn_id),
           source_refs: [map_field(source_turn_result, :frame_ref)] |> Enum.reject(&blank?/1),
           candidate_type: :direction,
           candidates: candidates,
           stability: candidate_set_stability(source_turn_result),
           trace_ref: trace_ref(source_turn_result)
         }}
    end
  end

  defp candidate_adoption_scope(source_turn_result) do
    [
      work_id:
        map_field(source_turn_result, :current_work_id) ||
          map_field(source_turn_result, :work_id),
      source_work_id: map_field(source_turn_result, :work_id)
    ]
  end

  defp candidate_set_stability(source_turn_result) do
    source_turn_result
    |> map_field(:candidate_set_stability)
    |> normalize_candidate_set_stability()
  end

  defp normalize_candidate_set_stability(:stale), do: :stale
  defp normalize_candidate_set_stability(:adopted), do: :adopted
  defp normalize_candidate_set_stability(:conflicted), do: :conflicted
  defp normalize_candidate_set_stability("stale"), do: :stale
  defp normalize_candidate_set_stability("expired"), do: :stale
  defp normalize_candidate_set_stability("adopted"), do: :adopted
  defp normalize_candidate_set_stability("conflicted"), do: :conflicted
  defp normalize_candidate_set_stability(_), do: :tentative

  defp chosen_candidate(%CandidateSet{} = candidate_set, candidate_ref) do
    case Enum.find(candidate_set.candidates, &(&1.candidate_id == candidate_ref)) do
      nil -> {:error, "candidate not found in source turn"}
      candidate -> {:ok, candidate}
    end
  end

  defp candidate_action_result(action_input, %AdoptionDecision{} = decision) do
    %{
      action_id: action_input.action_id,
      action_type: action_input.action_type,
      status: candidate_action_status(decision),
      idempotency_key: action_input.idempotency_key,
      candidate_set_ref: action_input.candidate_set_ref,
      candidate_ref: action_input.candidate_ref,
      adoption_decision: adoption_decision_view(decision)
    }
  end

  defp candidate_action_status(%AdoptionDecision{decision_type: :adopt_tentative}), do: "accepted"

  defp candidate_action_status(%AdoptionDecision{decision_type: :require_confirmation}),
    do: "needs_confirmation"

  defp candidate_action_status(%AdoptionDecision{decision_type: :reject}), do: "rejected"

  defp candidate_action_status(%AdoptionDecision{decision_type: :fail_with_recovery}),
    do: "failed"

  defp candidate_action_status(_decision), do: "accepted"

  defp candidate_turn_result(
         source_turn_result,
         chosen_candidate,
         %AdoptionDecision{} = decision,
         turn_id,
         persisted
       ) do
    adopted? = AdoptionDecision.adopted?(decision)
    title = chosen_candidate_title(source_turn_result, chosen_candidate.candidate_id)

    %{
      schema_version: "3.0-draft",
      turn_id: turn_id,
      parent_turn_id: map_field(source_turn_result, :turn_id),
      frame_ref: "frame_#{turn_id}",
      assistant_message: %{text: candidate_decision_message(decision, title)},
      ui_cards: [candidate_decision_card(decision)],
      frame_summary: %{frame_type: :confirmation_answer},
      trace_summary: candidate_trace_summary(decision, turn_id, persisted),
      phase: candidate_phase(decision),
      status: candidate_status(decision),
      available_actions: [],
      truthfulness: %{
        tool_called: false,
        candidate_selected: true,
        candidate_adopted: adopted?,
        artifact_adopted: adopted?,
        production_write_performed: false,
        state_persisted: is_map(persisted),
        mutation_ref: persisted && persisted.mutation_id,
        adopted_state_ref: decision.adopted_state_ref,
        durable_behavior_opened: false,
        reason_codes: decision.reason_codes
      },
      adoption_decision: adoption_decision_view(decision),
      projection_hints: decision.projection_hints
    }
  end

  defp candidate_phase(%AdoptionDecision{decision_type: :require_confirmation}),
    do: "awaiting_author"

  defp candidate_phase(%AdoptionDecision{decision_type: :fail_with_recovery}), do: "failed"
  defp candidate_phase(_decision), do: "completed"

  defp candidate_status(%AdoptionDecision{decision_type: :require_confirmation}),
    do: "needs_confirmation"

  defp candidate_status(%AdoptionDecision{decision_type: :reject}), do: "cancelled"

  # B13b BB-4（2026-10-23 作者拍板方案 A）：fail_with_recovery 决策 = 失败但可恢复
  # （phase 仍 failed，action_result.status 仍 failed）。
  defp candidate_status(%AdoptionDecision{decision_type: :fail_with_recovery}),
    do: "failed_recoverable"

  defp candidate_status(_decision), do: "conversational"

  defp candidate_decision_message(%AdoptionDecision{decision_type: :adopt_tentative}, title) do
    "已将「#{title}」写入创作方向记忆，后续创作可召回；不会写入章节正文。"
  end

  defp candidate_decision_message(%AdoptionDecision{decision_type: :require_confirmation}, title) do
    "「#{title}」需要进一步确认后才能设为后续创作方向。"
  end

  defp candidate_decision_message(%AdoptionDecision{decision_type: :reject}, title) do
    "「#{title}」当前不能设为后续创作方向，候选来源或状态已不满足条件。"
  end

  defp candidate_decision_message(%AdoptionDecision{decision_type: :fail_with_recovery}, title) do
    "未能将「#{title}」设为后续创作方向，请重新选择当前轮次中的候选。"
  end

  defp candidate_decision_message(_decision, title), do: "已处理「#{title}」的后续方向请求。"

  # N-SURF（ADR-0024 决策 2）：卡片是信息通告，结构上不携带动作字段；
  # 可提交动作唯一来源是 available_actions。
  # The assistant message owns the full decision narrative. The card only
  # identifies its outcome; repeating that narrative would display it twice.
  defp candidate_decision_card(%AdoptionDecision{} = decision) do
    %{
      card_type: "result_card",
      priority: "normal",
      visibility: "always",
      title: candidate_decision_title(decision)
    }
  end

  defp candidate_decision_title(%AdoptionDecision{decision_type: :adopt_tentative}),
    do: "已设为后续方向"

  defp candidate_decision_title(%AdoptionDecision{decision_type: :require_confirmation}),
    do: "后续方向待确认"

  defp candidate_decision_title(%AdoptionDecision{decision_type: :reject}), do: "后续方向未设置"

  defp candidate_decision_title(%AdoptionDecision{decision_type: :fail_with_recovery}),
    do: "后续方向设置失败"

  defp candidate_decision_title(_decision), do: "后续方向已处理"

  defp candidate_trace_summary(%AdoptionDecision{} = decision, turn_id, persisted) do
    %{
      trace_ref: decision.decision_trace_ref,
      decision_trace_ref: decision.decision_trace_ref,
      decision_type: decision.decision_type,
      no_tool_reason: "author_action_does_not_call_tool",
      no_behavior_reason: "direction choice evaluated through adoption boundary",
      no_write_reason:
        if(persisted,
          do: "governed direction memory recorded; no chapter canon changed",
          else: "no direction memory written"
        ),
      dialogue_goal: "设置后续创作方向",
      reason_codes: decision.reason_codes,
      source_turn_ref: decision.turn_id,
      turn_result_ref: turn_id,
      candidate_ref: decision.candidate_ref,
      state_trace_ref: decision.state_trace_ref,
      state_trace_refs: direction_state_trace(decision, turn_id, persisted)
    }
  end

  defp direction_state_trace(_decision, _turn_id, nil), do: []

  defp direction_state_trace(decision, turn_id, persisted) do
    [
      %{
        trace_status: :summary_level,
        state_trace_ref: decision.state_trace_ref,
        event_type: :candidate_adopted,
        action_turn_ref: turn_id,
        source_turn_ref: decision.turn_id,
        adoption_decision_ref: decision.adoption_decision_id,
        decision_trace_ref: decision.decision_trace_ref,
        candidate_ref: decision.candidate_ref,
        target_ref: decision.target_ref,
        artifact_type: :work_direction,
        adopted_state_ref: persisted.memory_item_id,
        mutation_ref: persisted.mutation_id,
        source_revision_ref: persisted.source_revision_ref,
        production_write_performed: false
      }
    ]
  end

  defp adoption_decision_view(%AdoptionDecision{} = decision) do
    %{
      adoption_decision_id: decision.adoption_decision_id,
      turn_id: decision.turn_id,
      source_action_ref: decision.source_action_ref,
      candidate_ref: decision.candidate_ref,
      target_ref: decision.target_ref,
      decision_type: decision.decision_type,
      adopted_state_ref: decision.adopted_state_ref,
      state_trace_ref: decision.state_trace_ref,
      reason_codes: decision.reason_codes,
      projection_hints: decision.projection_hints,
      decision_trace_ref: decision.decision_trace_ref
    }
  end

  defp chosen_candidate_title(source_turn_result, candidate_ref) do
    source_turn_result
    |> map_field(:candidate_directions)
    |> List.wrap()
    |> Enum.find(&(map_field(&1, :direction_id) == candidate_ref))
    |> case do
      nil -> candidate_ref
      candidate -> map_field(candidate, :title) || candidate_ref
    end
  end

  defp trace_ref(source_turn_result) do
    trace_summary = map_field(source_turn_result, :trace_summary) || %{}

    map_field(trace_summary, :trace_ref) ||
      map_field(trace_summary, :trace_id) ||
      "decision_trace:#{map_field(source_turn_result, :turn_id)}"
  end

  defp map_field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_field(_map, _key), do: nil

  defp blank?(value), do: is_nil(value) or value == ""

  defp candidate_direction_to_boundary_candidate(candidate) do
    candidate_id = map_field(candidate, :direction_id)

    if blank?(candidate_id) do
      nil
    else
      %{
        candidate_id: candidate_id,
        summary: map_field(candidate, :title) || candidate_id,
        content_ref: map_field(candidate, :pitch) || candidate_id,
        origin_ref: map_field(candidate, :source_frame_ref) || candidate_id,
        risk_hint: candidate_risk_hint(map_field(candidate, :risk_hint)),
        work_id: map_field(candidate, :work_id),
        adoption_target_ref: map_field(candidate, :adoption_target_ref) || "work_direction",
        canon_conflicts: map_field(candidate, :canon_conflicts) || []
      }
    end
  end

  defp candidate_risk_hint(:high), do: :high
  defp candidate_risk_hint(:medium), do: :medium
  defp candidate_risk_hint(:low), do: :low
  defp candidate_risk_hint("high"), do: :high
  defp candidate_risk_hint("medium"), do: :medium
  defp candidate_risk_hint("low"), do: :low
  defp candidate_risk_hint(_), do: :low
end

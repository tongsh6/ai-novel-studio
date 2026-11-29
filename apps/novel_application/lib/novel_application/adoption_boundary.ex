defmodule NovelApplication.AdoptionBoundary do
  @moduledoc """
  采纳边界——决定 candidate/ToolResult/tentative artifact 能否成为 adopted state。

  VS-04 不写 production state，但证明选择→评估→采纳决策的完整链路。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelCommon.Contracts.ToolResult
  alias NovelDomain.AdoptionDecision
  alias NovelDomain.CandidateSet

  @doc """
  评估一个 candidate 是否可被采纳。返回 AdoptionDecision。
  """
  @spec evaluate(CandidateSet.t(), map(), ToolResult.t() | nil) :: AdoptionDecision.t()
  def evaluate(%CandidateSet{} = candidate_set, chosen_candidate, tool_result \\ nil) do
    evaluate(candidate_set, chosen_candidate, tool_result, [])
  end

  @spec evaluate(CandidateSet.t(), map(), ToolResult.t() | nil, keyword() | map()) ::
          AdoptionDecision.t()
  def evaluate(%CandidateSet{} = candidate_set, chosen_candidate, _tool_result, opts) do
    decision_id = NovelFoundation.ID.unique("ad")
    candidate_id = chosen_candidate[:candidate_id] || chosen_candidate["candidate_id"]
    candidate = find_candidate(candidate_set, candidate_id)
    decision_trace_ref = candidate_set.trace_ref || "decision_trace:#{decision_id}"

    t0 = System.monotonic_time(:millisecond)

    LogEmit.emit(:adoption, :evaluate, :start, %{candidate_set_id: candidate_set.candidate_set_id})

    decision =
      %{
        candidate_set: candidate_set,
        chosen_candidate: chosen_candidate,
        candidate: candidate,
        candidate_id: candidate_id,
        decision_id: decision_id,
        decision_trace_ref: decision_trace_ref,
        opts: opts
      }
      |> evaluate_candidate_decision()

    duration = System.monotonic_time(:millisecond) - t0

    LogEmit.emit(:adoption, :evaluate, :done, %{
      decision_type: decision.decision_type,
      reason_codes: decision.reason_codes,
      duration_ms: duration,
      outcome: outcome_for_decision(decision.decision_type)
    })

    decision
  end

  defp outcome_for_decision(:adopt_tentative), do: "ok"
  defp outcome_for_decision(:require_confirmation), do: "skipped"
  defp outcome_for_decision(:reject), do: "skipped"
  defp outcome_for_decision(:fail_with_recovery), do: "error"
  defp outcome_for_decision(_), do: "ok"

  defp non_tentative_reason_codes(:stale), do: ["source_turn_stale", "stale_candidate_set"]
  defp non_tentative_reason_codes(_), do: ["candidate_not_tentative", "stale_candidate_set"]

  defp evaluate_candidate_decision(context) do
    [
      &missing_candidate_decision/1,
      &work_boundary_decision/1,
      &stability_decision/1,
      # B47：系统计算的契约/freshness 先于 legacy 候选自报与高风险确认；
      # 依据来自持久 canon 版本（application 注入），不是候选或模型文案。
      &adoption_contract_decision/1,
      &canon_freshness_decision/1,
      &canon_conflict_decision/1
    ]
    |> Enum.find_value(fn decision_fn -> decision_fn.(context) end)
    |> case do
      nil -> confirmation_decision(context) || adopt_tentative_decision(context)
      decision -> decision
    end
  end

  # All current author-decision reasons must be disclosed, not just the first.
  defp confirmation_decision(context) do
    decisions =
      [
        &overwrite_decision/1,
        &high_risk_decision/1,
        &meta_leak_decision/1,
        &duplicate_character_decision/1
      ]
      |> Enum.map(& &1.(context))
      |> Enum.reject(&is_nil/1)

    case decisions do
      [] ->
        nil

      [first | _] ->
        %{first | reason_codes: decisions |> Enum.flat_map(& &1.reason_codes) |> Enum.uniq()}
    end
  end

  defp missing_candidate_decision(%{
         candidate: nil,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref
       }) do
    %AdoptionDecision{
      adoption_decision_id: decision_id,
      turn_id: candidate_set.turn_id,
      source_action_ref: "choose_candidate",
      candidate_ref: candidate_id || "unknown",
      decision_type: :fail_with_recovery,
      reason_codes: ["candidate_not_found", "stale_or_invented_selection"],
      decision_trace_ref: decision_trace_ref
    }
  end

  defp missing_candidate_decision(_context), do: nil

  defp work_boundary_decision(%{
         candidate: candidate,
         chosen_candidate: chosen_candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    if work_boundary_mismatch?(candidate, chosen_candidate, opts) do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        target_ref: candidate.adoption_target_ref,
        decision_type: :fail_with_recovery,
        reason_codes: ["work_id_mismatch", "cross_work_adoption_rejected"],
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  defp stability_decision(%{
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref
       }) do
    if candidate_set.stability != :tentative do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        decision_type: :reject,
        reason_codes: non_tentative_reason_codes(candidate_set.stability),
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  # B47 CP1：候选契约（B28/B29/B30/B36/ADR-0029 白名单与目标/范围）在决策前校验一次，
  # 拒绝原因用既有稳定错误码进入 decision；持久化事务内会再校验一次（re-gate）。
  defp adoption_contract_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    case option_field(opts, :adoption_contract) do
      {:error, reason} ->
        %AdoptionDecision{
          adoption_decision_id: decision_id,
          turn_id: candidate_set.turn_id,
          source_action_ref: "choose_candidate",
          candidate_ref: candidate_id,
          target_ref: candidate && candidate.adoption_target_ref,
          decision_type: :fail_with_recovery,
          reason_codes: [contract_reason_code(reason)],
          decision_trace_ref: decision_trace_ref
        }

      _ok_or_absent ->
        nil
    end
  end

  # B47 CP1：对象级 canon freshness 判定（application 读取持久 canon → domain 纯函数）。
  # stale/conflict/missing/unavailable 一律 fail_with_recovery 零写入；fresh 才继续既有
  # overwrite/high-risk/meta 等 gate。
  defp canon_freshness_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    case option_field(opts, :canon_freshness) do
      %{status: status} = verdict when status in [:stale, :conflict, :missing, :unavailable] ->
        %AdoptionDecision{
          adoption_decision_id: decision_id,
          turn_id: candidate_set.turn_id,
          source_action_ref: "choose_candidate",
          candidate_ref: candidate_id,
          target_ref: freshness_target_ref(verdict, candidate),
          decision_type: :fail_with_recovery,
          reason_codes: freshness_reason_codes(verdict),
          decision_trace_ref: decision_trace_ref
        }

      _fresh_or_absent ->
        nil
    end
  end

  defp freshness_reason_codes(%{status: status, reason_codes: codes})
       when status in [:stale, :conflict] do
    Enum.uniq(List.wrap(codes) ++ ["conflict_recovery_required"])
  end

  defp freshness_reason_codes(%{reason_codes: codes}), do: Enum.uniq(List.wrap(codes))

  defp freshness_target_ref(%{expected: %{ref: ref}}, _candidate)
       when is_binary(ref) and ref != "",
       do: ref

  defp freshness_target_ref(_verdict, candidate), do: candidate && candidate.adoption_target_ref

  defp contract_reason_code({:format_only_violation, _detail}), do: "format_only_violation"
  defp contract_reason_code(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp contract_reason_code(_reason), do: "adoption_contract_violation"

  defp canon_conflict_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref
       }) do
    if canon_conflict?(candidate) do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        target_ref: candidate.adoption_target_ref,
        decision_type: :fail_with_recovery,
        reason_codes: ["canon_conflict_detected", "conflict_recovery_required"],
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  # 覆盖已有 canon（已采纳正文/设定）是 production write，必须先确认（VS-04 §4）。
  # 作者确认后（confirmation_satisfied）重新 gate 时放行。
  defp overwrite_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    if option_field(opts, :overwrite) == true and not confirmation_satisfied?(opts) do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        decision_type: :require_confirmation,
        target_ref: candidate && candidate.adoption_target_ref,
        reason_codes: ["overwrite_existing_canon", "confirmation_required"],
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  defp overwrite_decision(_context), do: nil

  defp high_risk_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    if candidate.risk_hint == :high and not confirmation_satisfied?(opts) do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        decision_type: :require_confirmation,
        target_ref: candidate.adoption_target_ref,
        reason_codes: ["high_risk_candidate", "confirmation_required"],
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  defp confirmation_satisfied?(opts), do: option_field(opts, :confirmation_satisfied) == true

  # B9 元泄漏升采纳级：调用方对正文类候选预扫元泄漏（opts.meta_leak_hits），命中
  # 即需显式确认——advisory warn 拦不住自动采纳（M3 审计 25 处泄漏存活），采纳级
  # 确认是最后一道门；作者确认后仍可采纳（主权保留）。
  # 同名角色（M4 实锤）：档案已有同名已确认角色时不静默写入——同名可能是重复
  # 采纳、同一人的补充、别名，也可能真是两个同名角色，这是创作判断不是数据判断。
  # 升 require_confirmation 交作者裁决；作者确认后按新建放行（合并/别名归并随
  # 档案侧角色合并能力另做，见 slice 登记）。
  defp duplicate_character_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    duplicate_name = option_field(opts, :duplicate_character_name)

    if is_binary(duplicate_name) and duplicate_name != "" and not confirmation_satisfied?(opts) do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        decision_type: :require_confirmation,
        target_ref: candidate.adoption_target_ref,
        reason_codes: ["duplicate_character_name", "confirmation_required"],
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  defp meta_leak_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref,
         opts: opts
       }) do
    hits = option_field(opts, :meta_leak_hits) || []

    if hits != [] and not confirmation_satisfied?(opts) do
      %AdoptionDecision{
        adoption_decision_id: decision_id,
        turn_id: candidate_set.turn_id,
        source_action_ref: "choose_candidate",
        candidate_ref: candidate_id,
        decision_type: :require_confirmation,
        target_ref: candidate.adoption_target_ref,
        reason_codes: ["meta_leak_detected", "confirmation_required"],
        decision_trace_ref: decision_trace_ref
      }
    end
  end

  defp adopt_tentative_decision(%{
         candidate: candidate,
         candidate_id: candidate_id,
         candidate_set: candidate_set,
         decision_id: decision_id,
         decision_trace_ref: decision_trace_ref
       }) do
    %AdoptionDecision{
      adoption_decision_id: decision_id,
      turn_id: candidate_set.turn_id,
      source_action_ref: "choose_candidate",
      candidate_ref: candidate_id,
      decision_type: :adopt_tentative,
      target_ref: candidate.adoption_target_ref,
      adopted_state_ref: "adopted:#{candidate_id}",
      state_trace_ref: "state_trace:#{decision_id}",
      reason_codes: ["candidate_adopted_as_tentative", "provenance_verified"],
      projection_hints: [build_projection_hint(candidate_set.turn_id, decision_id)],
      decision_trace_ref: decision_trace_ref
    }
  end

  defp canon_conflict?(candidate) do
    candidate
    |> map_field(:canon_conflicts)
    |> List.wrap()
    |> Enum.any?(&map_size_positive?/1)
  end

  defp map_size_positive?(value) when is_map(value), do: map_size(value) > 0
  defp map_size_positive?(_value), do: false

  defp find_candidate(_set, nil), do: nil

  defp find_candidate(set, candidate_id) do
    Enum.find(set.candidates, &(&1.candidate_id == candidate_id))
  end

  defp work_boundary_mismatch?(candidate, chosen_candidate, opts) do
    requested_work_id =
      option_field(opts, :work_id) ||
        option_field(opts, :expected_work_id) ||
        map_field(chosen_candidate, :work_id)

    referenced_work_ids =
      [
        option_field(opts, :source_work_id),
        option_field(opts, :artifact_work_id),
        map_field(candidate, :work_id)
      ]
      |> Enum.reject(&blank?/1)
      |> Enum.uniq()

    if blank?(requested_work_id) do
      length(referenced_work_ids) > 1
    else
      Enum.any?(referenced_work_ids, &(&1 != requested_work_id))
    end
  end

  defp option_field(opts, key) when is_list(opts), do: Keyword.get(opts, key)

  defp option_field(opts, key) when is_map(opts) do
    Map.get(opts, key) || Map.get(opts, Atom.to_string(key))
  end

  defp option_field(_opts, _key), do: nil

  defp map_field(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, Atom.to_string(key))
  end

  defp map_field(_map, _key), do: nil

  defp blank?(value), do: is_nil(value) or value == ""

  defp build_projection_hint(turn_id, _decision_id) do
    %{
      projection_hint_id: NovelFoundation.ID.unique("ph"),
      turn_id: turn_id,
      projection_ref: "character_list",
      reason: :adopted_state_changed,
      priority: :normal,
      stale_strategy: :refresh
    }
  end
end

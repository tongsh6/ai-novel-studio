defmodule NovelApplication.TraceSummaryProjection do
  @moduledoc """
  Project optional author-facing detail from actual TurnResult facts.
  Does not allocate trace IDs, write state refs, or infer execution/adoption;
  TraceWriter applies the existing author-safe redactor to the completed summary.
  """

  alias NovelCommon.Contracts.{AuthoringTask, ToolResult}
  alias NovelCommon.RequestIR
  alias NovelDomain.EvidenceUsage

  @doc """
  Audit the exact candidate call. The original model declaration, supplied
  refs and application-qualified source pages are separate facts.
  Source pages are attached only to a successful native candidate delivery.
  """
  def evidence_usage(
        %AuthoringTask{},
        %ToolResult{status: status, output: output},
        request,
        source_refs
      ) do
    {base, observations} = supplied_refs(request)
    claim = get_in(output || %{}, [:self_report, :used_context_refs])

    provider_ref =
      Enum.find_value(Map.get(output || %{}, :items, []), &Map.get(&1, :provider_call_ref))

    EvidenceUsage.validate(claim, base, observations)
    |> Map.put(:provider_call_ref, provider_ref)
    |> Map.put(:execution_source_observation_refs, if(status == :succeeded, do: source_refs))
  end

  def evidence_usage(_task, _result, _request, _source_refs), do: nil

  defp supplied_refs(%RequestIR{} = request) do
    {Enum.map(RequestIR.usable_base_refs(request), &ref_value/1),
     Enum.map(RequestIR.usable_observation_refs(request), &ref_value/1)}
  end

  defp supplied_refs(_request), do: {[], []}
  defp ref_value(%{ref: ref}), do: ref
  defp ref_value(%{"ref" => ref}), do: ref
  defp ref_value(ref), do: ref

  @doc "Enrich a recorded tool summary with its actual supplied result detail."
  def with_tool_details(summary, turn_result) do
    summary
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
  end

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
    |> maybe_put(
      :execution_source_observation_refs,
      Map.get(usage, :execution_source_observation_refs)
    )
  end

  defp maybe_put_evidence_usage(summary, _turn_result), do: summary

  defp validation_text(nil), do: nil
  defp validation_text(status) when is_atom(status), do: Atom.to_string(status)
  defp validation_text(status), do: status

  defp maybe_put(summary, _key, nil), do: summary
  defp maybe_put(summary, _key, ""), do: summary
  defp maybe_put(summary, key, value), do: Map.put(summary, key, value)
end

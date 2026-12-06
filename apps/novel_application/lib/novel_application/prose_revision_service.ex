defmodule NovelApplication.ProseRevisionService do
  @moduledoc """
  主 Agent 质量修订的实时授权与范围绑定。真实作者动作、当前候选和选中的发现
  共同确定授权；不另起模型执行链，不生成作者消息，不执行或采纳候选。
  """

  alias NovelApplication.{
    AuthorActionAdmission,
    AuthoringTaskBuilder,
    AuthoringTranscript,
    ChapterRevisionScope,
    ProseQualityService
  }

  alias NovelCommon.RequestIR
  alias NovelDomain.ProseFormatting
  alias NovelPersistence.LocalizedRevision

  @doc "An explicit quality action is a structured source, not a new author message."
  def action?(%{goal: %{version: 1}, trigger: trigger}) when is_map(trigger),
    do:
      field(trigger, :kind) == "author_action" and
        field(trigger, :action_type) == "revise_from_findings"

  def action?(_run), do: false

  def action_ref(run) do
    case field(run.trigger, :receipt_id) do
      id when is_binary(id) and id != "" -> "author_action:" <> id
      _ -> nil
    end
  end

  @doc "Derive the live grant from the already committed action; no independent permission state."
  def current_grant(run, input) do
    with {:ok, %{entry: entry, body: body, findings: findings, receipt: receipt}} <-
           AuthorActionAdmission.current_quality_selection(run, input),
         {:ok, scope, binding} <- authorized_scope(entry, body, findings) do
      ref = field(entry, :artifact_id)
      refs = finding_refs(findings)

      {:ok,
       %{
         source: %{kind: :author_action, ref: "author_action:" <> receipt.id},
         target_artifact_ref: ref,
         target_chapter_ref: field(entry, :target_chapter_ref),
         source_turn_ref: input.source_turn_ref,
         quality_finding_refs: refs,
         findings: findings,
         base_body: body,
         base_hash: ProseFormatting.source_hash(body),
         modification_scope: scope,
         binding: binding,
         revision_reason: revision_reason(findings)
       }}
    end
  end

  def scope_fields(nil), do: %{}

  def scope_fields(grant) do
    target_segments =
      if grant.binding do
        Enum.filter(grant.binding.segments, &(&1.segment_id in grant.binding.target_segment_ids))
      else
        []
      end

    grant
    |> Map.drop([:binding])
    |> Map.put(:target_segments, target_segments)
    |> NovelApplication.AgentRunPersistence.json_safe()
  end

  def scope_refs(grant), do: [grant.target_artifact_ref | grant.quality_finding_refs]

  @doc "Bind a native patch to exactly the scope supplied in the actual model request."
  def bind_native_grant(run, action, supplied, judgment, args, request) do
    with {:ok, ^supplied} <- current_grant(run, action),
         %{content: content} <- AuthoringTranscript.current_scope(request),
         true <-
           get_in(content, ["operation_materials", "quality_revision"]) ==
             scope_fields(supplied),
         :ok <- RequestIR.validate_used_refs(request, scope_refs(supplied)),
         true <-
           Enum.all?(
             scope_refs(supplied),
             &(&1 in List.wrap(field(field(args, :self_report), :used_context_refs)))
           ),
         {:ok, scope} <- ChapterRevisionScope.validate_judgment_scope(judgment),
         true <-
           scope == supplied.modification_scope and
             judgment.pending_artifact_ref == supplied.target_artifact_ref,
         true <- exact_segment_grant?(judgment, supplied),
         {:ok, task} <- native_revision_task(supplied) do
      {:ok, {Map.put(judgment, :modification_scope, scope), task, supplied.binding, nil}}
    else
      _ -> {:error, :quality_revision_scope_conflict}
    end
  end

  defp exact_segment_grant?(judgment, %{binding: nil}),
    do: is_nil(judgment[:target_segment_ids])

  defp exact_segment_grant?(judgment, %{binding: binding}) do
    ids = List.wrap(judgment[:target_segment_ids])

    length(ids) == length(binding.target_segment_ids) and
      MapSet.new(ids) == MapSet.new(binding.target_segment_ids)
  end

  defp native_revision_task(grant) do
    AuthoringTaskBuilder.for_revision(%{
      source: grant.source,
      artifact_ref: grant.target_artifact_ref,
      base_body: grant.base_body,
      target_chapter_ref: grant.target_chapter_ref,
      coverage: :single,
      modification_scope: grant.modification_scope,
      author_goal: grant.revision_reason,
      findings_ref: List.first(grant.quality_finding_refs),
      source_refs: [grant.source.ref | scope_refs(grant)],
      output_contract: AuthoringTaskBuilder.output_contract(:json, artifact_type: :prose_fragment)
    })
  end

  @doc "Re-read the same grant immediately before execution; no stale caller snapshot is authority."
  def current_binding(run, action, grant, judgment, entry) do
    with {:ok, ^grant} <- current_grant(run, action),
         true <- field(entry, :artifact_id) == grant.target_artifact_ref,
         true <- exact_segment_grant?(judgment, grant),
         {:ok, scope} <- ChapterRevisionScope.validate_judgment_scope(judgment),
         true <- scope == grant.modification_scope do
      {:ok, grant.binding}
    else
      _ -> {:error, {:pending_artifact_invalid, :quality_revision_scope_conflict}}
    end
  end

  @doc "Recheck the reviewed source in the transaction that records the new candidate."
  def revalidate_delivery(_run, nil), do: :ok

  def revalidate_delivery(run, %{action: action, grant: grant}) do
    case current_grant(run, action) do
      {:ok, ^grant} -> :ok
      _ -> {:error, :quality_revision_scope_conflict}
    end
  end

  defp authorized_scope(entry, body, findings) do
    {_body, scenes} = ProseQualityService.prose_input(field(entry, :payload))

    with {:ok, ranges} <- finding_ranges(findings, scenes, body) do
      bind_scope(entry, body, findings, ranges)
    end
  end

  defp bind_scope(entry, body, findings, ranges) do
    if whole_candidate_authorized?(body, findings, ranges) do
      {:ok, :whole_candidate, nil}
    else
      with {:ok, binding} <- LocalizedRevision.authorized_segments(body, ranges) do
        title = entry |> field(:payload) |> field(:items) |> List.first() |> field(:title)
        {:ok, :target_segments, Map.put(binding, :title, title)}
      end
    end
  end

  defp whole_candidate_authorized?(body, findings, ranges) do
    Enum.member?(ranges, {0, byte_size(body)}) and
      Enum.any?(findings, fn finding ->
        normalize_scope(field(finding, :revision_scope)) == :chapter and
          is_nil(field(finding, :scene_index))
      end)
  end

  defp finding_ranges(findings, scenes, body) do
    Enum.reduce_while(findings, {:ok, []}, fn finding, {:ok, acc} ->
      case finding_range(finding, scenes, body) do
        {:ok, ranges} -> {:cont, {:ok, acc ++ ranges}}
        error -> {:halt, error}
      end
    end)
  end

  defp finding_range(finding, scenes, body) do
    ranges =
      Enum.map(
        field(finding, :evidence_spans) || [],
        &{field(&1, :start_offset), field(&1, :end_offset)}
      )

    with {:ok, limits} <- scene_grant(field(finding, :scene_index), scenes, body),
         true <- ranges_within_limits?(ranges, limits) do
      scope_ranges(normalize_scope(field(finding, :revision_scope)), ranges, limits, body)
    else
      _ -> {:error, :invalid_revision_scope}
    end
  end

  defp ranges_within_limits?(ranges, limits) do
    ranges != [] and Enum.all?(ranges, &range_within_limits?(&1, limits))
  end

  defp range_within_limits?({from, to}, limits) do
    is_integer(from) and is_integer(to) and from < to and
      Enum.any?(limits, fn {a, b} -> a <= from and to <= b end)
  end

  defp scope_ranges(:chapter, _ranges, limits, _body), do: {:ok, limits}

  defp scope_ranges(:paragraph, ranges, limits, body) do
    selected =
      body
      |> LocalizedRevision.paragraph_ranges()
      |> Enum.filter(fn {from, to} ->
        Enum.any?(ranges, fn {a, b} -> a < to and b > from end)
      end)

    {:ok, intersect_ranges(selected, limits)}
  end

  defp scope_ranges(:local, ranges, _limits, _body), do: {:ok, ranges}
  defp scene_grant(nil, _scenes, body), do: {:ok, [{0, byte_size(body)}]}

  defp scene_grant(index, scenes, _body) do
    case Enum.filter(scenes, &(&1.index == index)) do
      [scene] -> {:ok, [{scene.start_offset, scene.end_offset}]}
      _ -> {:error, :invalid_revision_scope}
    end
  end

  defp intersect_ranges(ranges, limits) do
    for {from, to} <- ranges,
        {a, b} <- limits,
        max(from, a) < min(to, b),
        do: {max(from, a), min(to, b)}
  end

  defp revision_reason(findings) do
    summary =
      findings
      |> Enum.map(&finding_summary/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.take(3)
      |> Enum.join("；")

    if summary == "", do: "按质量复核结果重写", else: "针对：#{summary}"
  end

  defp finding_refs(findings) do
    findings
    |> Enum.map(&finding_ref/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp finding_summary(finding), do: finding |> field(:summary) |> to_text()

  defp finding_ref(finding), do: finding |> field(:quality_finding_id) |> to_text()

  defp normalize_scope(value) when value in [:chapter, "chapter"], do: :chapter
  defp normalize_scope(value) when value in [:paragraph, "paragraph"], do: :paragraph
  defp normalize_scope(_value), do: :local

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, to_string(key))

  defp field(_map, _key), do: nil

  defp to_text(value) when is_binary(value), do: value
  defp to_text(nil), do: ""
  defp to_text(value), do: to_string(value)
end

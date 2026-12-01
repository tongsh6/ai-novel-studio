defmodule NovelApplication.ProseQualityService do
  @moduledoc """
  正文生成后的独立质量评估服务（VS-00E CP2）。

  与正文 writer **逻辑分离**：writer 写正文，本服务只读地评估正文是否实现目标，产出
  `QualityFinding` 并汇总 `ProseQualityPolicy`。不修改 artifact / 作品事实（ADR-0020 I2）。

  两类 validator：
  - 确定性（非 LLM）：`ProseQualityValidators`，总是运行。
  - 语义（独立 evaluator，LLM）：通过可注入 `semantic_fn` 解耦——
    `semantic_fn.(prose_text, ctx) :: {:ok, [finding_map]} | {:error, reason}`。
    失败时 `review_status: :unavailable`，**绝不伪造通过**（I3）；确定性发现仍保留。
  纯确定性检查可以独立调用；正文交付要求真实语义评审，缺证不视为 completed。
  """

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AuthorContentRegistration
  alias NovelApplication.ChapterRevisionScope
  alias NovelApplication.ProseFormCandidateAnalyzer
  alias NovelApplication.ProseQualityPolicy
  alias NovelApplication.ProseQualityValidators
  alias NovelApplication.ProviderActivityProjector
  alias NovelCommon.ProseEvidence
  alias NovelCommon.RequestIR
  alias NovelDomain.QualityFinding
  alias NovelFoundation.Enums.AdoptionStatus

  @doc "Resolve the existing independent evaluator dependency and bind it to the actual runtime step."
  def evaluator_execution(spec, snapshot) do
    (Map.get(spec, :quality_provider_execution) || Execution.dependency(purpose: :evaluator))
    |> Execution.with_purpose(:evaluator)
    |> ProviderActivityProjector.with_stage_sink(snapshot, purpose: :evaluator)
  end

  @doc "The delivered artifact, not the caller's optional dependency, determines the review obligation."
  def semantic_review_required?(%{artifact_type: type}),
    do: type in [:prose_fragment, "prose_fragment", :scene_draft, "scene_draft"]

  def semantic_review_required?(_artifact), do: false

  @doc "The same exact ordered candidate bodies used for evaluation and later source eligibility."
  def prose_input(artifact) when is_map(artifact) do
    items = field(artifact, :items)

    if is_list(items) and items != [] and Enum.all?(items, &valid_prose_item?/1) do
      bodies = Enum.map(items, &field(&1, :body))
      {Enum.join(bodies, "\n\n"), scene_ranges(items)}
    else
      {"", []}
    end
  end

  def prose_input(_artifact), do: {"", []}

  defp valid_prose_item?(item) do
    body = field(item, :body)
    is_binary(body) and String.trim(body) != ""
  end

  defp scene_ranges([_]), do: []

  defp scene_ranges(items) do
    {scenes, _offset} =
      items
      |> Enum.with_index(1)
      |> Enum.map_reduce(0, fn {item, index}, offset ->
        finish = offset + byte_size(field(item, :body))

        {%{
           index: index,
           title: field(item, :title) || "场景 #{index}",
           start_offset: offset,
           end_offset: finish
         }, finish + 2}
      end)

    scenes
  end

  @doc "Bind review evidence to the immutable candidate identity and actual original prose bytes."
  def review_source(artifact, prose_text) when is_map(artifact) and is_binary(prose_text) do
    %{
      artifact_ref: field(artifact, :artifact_set_id) || field(artifact, :artifact_id),
      source_tool_result_ref: field(artifact, :source_tool_result_ref),
      target_chapter_ref: field(artifact, :target_chapter_ref),
      prose_sha256: :crypto.hash(:sha256, prose_text) |> Base.encode16(case: :lower)
    }
  end

  @doc "Only the ordinary tentative prose revision contract can consume findings."
  def revisable_review_target?(entry) do
    payload = field(entry, :payload)

    field(entry, :artifact_type) in [:prose_fragment, "prose_fragment"] and
      field(entry, :adoption_status) == AdoptionStatus.tentative() and is_map(payload) and
      not ChapterRevisionScope.declares_revision_scope?(payload) and
      is_nil(field(payload, :revision_target_status)) and
      is_nil(field(payload, :supersedes_ref)) and
      not match?("author_input:" <> _, AuthorContentRegistration.author_source_ref(entry))
  end

  @doc "Historical reviews without this evidence remain readable but cannot authorize a new revision."
  def reviewed_source_matches?(source, entry) do
    {text, _scenes} = prose_input(field(entry, :payload))
    actual = review_source(entry, text)
    recorded = source |> field(:trace_summary) |> field(:quality_review_source)

    text != "" and is_binary(actual.artifact_ref) and actual.artifact_ref != "" and
      is_binary(actual.source_tool_result_ref) and actual.source_tool_result_ref != "" and
      RequestIR.json_value(actual) == RequestIR.json_value(recorded)
  end

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
  defp field(_map, _key), do: nil

  @type result :: %{
          findings: [QualityFinding.t()],
          form_candidates: [map()],
          review_status: :completed | :unavailable,
          evaluator_provider_call_ref: String.t() | nil,
          review_failure_reason: String.t() | nil,
          provider_session: map() | nil,
          policy: ProseQualityPolicy.t()
        }

  @doc """
  评估正文文本。`ctx`：`%{source_ref, source_turn_ref, source_type}`，多场正文时
  额外带 `scenes: [%{index, title, start_offset, end_offset}]`（B11D：一件 artifact
  多条 items 的场边界），findings 按证据偏移归因到具体场。
  `opts[:semantic_fn]`：语义 evaluator；`semantic_required: true` 要求实际独立调用证据。
  """
  @spec evaluate(String.t() | nil, map(), keyword()) :: result()
  def evaluate(prose_text, ctx \\ %{}, opts \\ []) do
    deterministic = ProseQualityValidators.evaluate(prose_text, ctx)
    form_candidates = ProseFormCandidateAnalyzer.detect(prose_text)
    semantic_ctx = Map.put(ctx, :form_candidates, form_candidates)

    semantic_fn = Keyword.get(opts, :semantic_fn)
    semantic_result = run_semantic(semantic_fn, prose_text, semantic_ctx)

    {semantic, review_status, evaluator_provider_call_ref, provider_session, failure_reason} =
      require_semantic_evidence(
        semantic_result,
        Keyword.get(opts, :semantic_required, false),
        semantic_fn,
        ctx
      )

    scenes = normalize_scenes(Map.get(ctx, :scenes))
    scene_units = normalize_scene_units(Map.get(ctx, :scene_units))

    findings =
      deterministic
      |> Kernel.++(semantic)
      # 场归属只由服务端按真实 brief/场边界推导；evaluator 自报的场字段一律不采信。
      |> strip_scene_fields()
      |> attach_scene_attribution(prose_text, scenes)
      |> attach_brief_scene_refs(scene_units)

    policy = ProseQualityPolicy.decide(findings, review_status: review_status)

    %{
      findings: findings,
      form_candidates: form_candidates,
      review_status: review_status,
      evaluator_provider_call_ref: evaluator_provider_call_ref,
      review_failure_reason: failure_reason,
      provider_session: provider_session,
      policy: policy
    }
  end

  # B11D：多场正文（items > 1）时把 finding 归因到证据所在场；单 item 保持旧章级
  # 行为（scene_index/scene_title 均为 nil，wire 语义逐字节不变）。
  defp normalize_scenes(scenes) when is_list(scenes), do: Enum.filter(scenes, &valid_scene?/1)
  defp normalize_scenes(_scenes), do: []

  defp valid_scene?(scene) when is_map(scene) do
    is_integer(Map.get(scene, :start_offset)) and is_integer(Map.get(scene, :end_offset)) and
      is_integer(Map.get(scene, :index))
  end

  defp valid_scene?(_scene), do: false

  # B11D（质量场粒度）：复用 VS-00E 已冻结的 brief_field_refs 作为场级引用来源——
  # evaluator 指向具体场时写 `scene_2.emotion_transition`；服务端只按真实 brief 场次
  # 白名单归因（自造场 id 不采信，保持 scene_index/title 为 nil），不扩 scope 枚举。
  defp normalize_scene_units(units) when is_list(units) do
    units
    |> Enum.map(&normalize_scene_unit/1)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_scene_units(_units), do: []

  defp normalize_scene_unit(unit) when is_map(unit) do
    unit_id = clean_string(Map.get(unit, "unit_id") || Map.get(unit, :unit_id))
    title = clean_string(Map.get(unit, "scene_title") || Map.get(unit, :scene_title))

    if unit_id do
      %{unit_id: unit_id, scene_title: title, scene_number: scene_number(unit_id)}
    else
      nil
    end
  end

  defp normalize_scene_unit(_unit), do: nil

  defp scene_number(unit_id) do
    case Regex.run(~r/^scene_(\d+)/, unit_id) do
      [_, number] -> String.to_integer(number)
      _ -> nil
    end
  end

  defp attach_brief_scene_refs(findings, []), do: findings

  defp attach_brief_scene_refs(findings, scene_units) do
    Enum.map(findings, fn finding ->
      case brief_scene_unit(finding, scene_units) do
        nil -> finding
        unit -> %{finding | scene_index: unit.scene_number, scene_title: unit.scene_title}
      end
    end)
  end

  defp brief_scene_unit(%QualityFinding{brief_field_refs: refs}, scene_units) do
    Enum.find_value(refs, fn ref -> scene_unit_for_ref(ref, scene_units) end)
  end

  defp scene_unit_for_ref(ref, scene_units) do
    case Regex.run(~r/^scene_(\d+)(?:\.|$)/, to_string(ref)) do
      [_, number] -> find_scene_unit(scene_units, number)
      _ -> nil
    end
  end

  defp find_scene_unit(scene_units, number) do
    Enum.find(scene_units, fn unit ->
      unit.scene_number == String.to_integer(number) or unit.unit_id == "scene_#{number}"
    end)
  end

  defp clean_string(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp clean_string(_value), do: nil

  defp strip_scene_fields(findings) do
    Enum.map(findings, fn finding -> %{finding | scene_index: nil, scene_title: nil} end)
  end

  defp attach_scene_attribution(findings, _text, scenes) when length(scenes) < 2, do: findings

  defp attach_scene_attribution(findings, _text, scenes) do
    Enum.map(findings, fn finding ->
      case scene_for_finding(finding, scenes) do
        nil -> finding
        scene -> %{finding | scene_index: scene.index, scene_title: scene.title}
      end
    end)
  end

  defp scene_for_finding(%QualityFinding{evidence_spans: spans}, scenes) do
    Enum.find_value(spans, fn span ->
      offset = Map.get(span, "start_offset")

      if is_integer(offset),
        do: Enum.find(scenes, &(offset >= &1.start_offset && offset < &1.end_offset))
    end)
  end

  defp run_semantic(nil, _text, _ctx), do: {[], :completed, nil, nil, nil}

  defp run_semantic(fun, text, ctx) when is_function(fun, 2) do
    case safe_call(fun, text, ctx) do
      {:ok, finding_maps, provider_call_ref, provider_session} when is_list(finding_maps) ->
        completed_semantic(finding_maps, text, ctx, provider_call_ref, provider_session)

      {:ok, finding_maps, provider_call_ref} when is_list(finding_maps) ->
        completed_semantic(finding_maps, text, ctx, provider_call_ref, nil)

      {:ok, %{findings: finding_maps, provider_call_ref: provider_call_ref}}
      when is_list(finding_maps) ->
        completed_semantic(finding_maps, text, ctx, provider_call_ref, nil)

      {:ok, finding_maps} when is_list(finding_maps) ->
        completed_semantic(finding_maps, text, ctx, nil, nil)

      {:error, %{code: code}, provider_session} when is_binary(code) ->
        {[], :unavailable, nil, provider_session, code}

      {:error, _reason, provider_session} ->
        {[], :unavailable, nil, provider_session, "evaluator_failed"}

      _ ->
        {[], :unavailable, nil, nil, "evaluator_failed"}
    end
  end

  defp run_semantic(_fun, _text, _ctx), do: {[], :completed, nil, nil, nil}

  # Required delivery review must have its own actual physical call evidence.
  defp require_semantic_evidence(
         {_, :completed, ref, %{provider_call_count: count, provider_result: result} = session, _} =
           review,
         true,
         _fun,
         ctx
       )
       when is_binary(ref) and ref != "" and is_integer(count) and count > 0 and is_map(result) do
    if Map.get(result, :provider_call_ref) == ref and
         ref != Map.get(ctx, :writer_provider_call_ref),
       do: review,
       else: {[], :unavailable, nil, session, "evaluator_evidence_mismatch"}
  end

  defp require_semantic_evidence({_, :completed, _, session, _}, true, fun, _ctx) do
    reason =
      if is_function(fun, 2),
        do: "evaluator_evidence_missing",
        else: "evaluator_dependency_missing"

    {[], :unavailable, nil, session, reason}
  end

  defp require_semantic_evidence(review, _required, _fun, _ctx), do: review

  defp completed_semantic(maps, text, ctx, ref, session) do
    index = ProseEvidence.index(text)
    candidates = Map.get(ctx, :form_candidates, [])

    result =
      Enum.reduce_while(maps, {:ok, []}, fn map, {:ok, acc} ->
        with true <- is_map(map),
             decorated <- decorate(RequestIR.json_value(map), ctx),
             {:ok, bound} <- ProseEvidence.bind_finding(decorated, text, index, candidates),
             %QualityFinding{} = finding <- QualityFinding.new(bound),
             false <- Enum.any?(acc, &(&1.quality_finding_id == finding.quality_finding_id)) do
          {:cont, {:ok, [finding | acc]}}
        else
          _ -> {:halt, :error}
        end
      end)

    case result do
      {:ok, reversed} -> {Enum.reverse(reversed), :completed, ref, session, nil}
      :error -> {[], :unavailable, nil, session, "invalid_quality_evidence"}
    end
  end

  defp safe_call(fun, text, ctx) do
    fun.(text, ctx)
  rescue
    _ -> {:error, :evaluator_raised}
  catch
    _, _ -> {:error, :evaluator_threw}
  end

  # 语义 evaluator 只给质量判断，溯源字段由服务用 ctx 补齐。
  defp decorate(map, ctx) when is_map(map) do
    map
    |> attach_candidate_evidence(Map.get(ctx, :form_candidates, []))
    |> Map.put("source_ref", Map.get(ctx, :source_ref))
    |> Map.put("source_turn_ref", Map.get(ctx, :source_turn_ref))
    |> Map.put("source_type", Map.get(ctx, :source_type, :prose_fragment))
  end

  defp decorate(map, _ctx), do: map

  defp attach_candidate_evidence(map, candidates) do
    candidate_id = Map.get(map, "candidate_id") || Map.get(map, :candidate_id)

    case Enum.find(candidates, &(&1["candidate_id"] == candidate_id)) do
      nil ->
        map

      candidate ->
        map
        |> Map.put_new("quality_finding_id", "qf_#{candidate_id}")
        |> Map.put_new("evidence_spans", candidate["evidence_spans"])
        |> Map.put_new("impact_scope", "local")
        |> Map.put_new("revision_scope", "local")
    end
  end
end

defmodule NovelApplication.CandidateAdoptionEffect do
  @moduledoc """
  B70 / AC01：作者可见候选采纳效果及真实设定替代的来源资格。

  单一职责：把创建 `TentativeArtifactSet` 时已确定的应用侧语义（artifact_type +
  authoring_intent + 目标章 ref）翻译成作者可见 pending payload 的 `adoption_effect`，
  供行为判据读取真实采纳效果；与 `AdoptionWorkflow.b28_effect_attrs/1` 同契约
  （`payload.adoption_effect.mode`）。AC01 另外核对 Q1c 已采纳来源与持久记忆，只有真实且当前有效的替代才具备一次保存资格；实际写入仍由采纳工作流与仓储事务负责。

  档位 A 只 echo 可证明且不改变既有采纳行为的 `append`：
  - 记忆/档案类候选（world_setting / character_seed / ...）：采纳=向作品档案追加事实；
  - 章节正文（prose_fragment / scene_draft）仅在非 rewrite 且目标章 ref 已解析时 append。

  普通待采纳正文修订可沿真实原候选继承经核实的 append 效果，不改正式正文。
  rewrite / 其他修订 / 排版 / 大纲等场景由各自 B28/B36 流程或后续 Phase 2 负责；
  这里缺失即 unknown，不猜、不伪造。
  """

  alias NovelDomain.TentativeArtifactSet
  alias NovelFoundation.Enums.{AdoptionStatus, MemoryStatus}

  @append_memory_types ~w(character_seed character_evolution_seed plot_direction
                          world_setting foreshadowing_seed world_rule_seed
                          style_rule_seed constraint_seed)a

  @memory_revision_types ~w(world_setting world_rule_seed style_rule_seed constraint_seed)a
  @prose_types ~w(prose_fragment scene_draft)a

  # guard 内不能调用枚举函数，编译期展开为字面量后仍由 lint 守护来源。
  @resolved_adoption_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

  @doc """
  把本候选的 adoption_effect 合并进 pending payload；无可证明 effect 时原样返回。
  """
  @spec merge_payload(map(), TentativeArtifactSet.t()) :: map()
  def merge_payload(payload, %TentativeArtifactSet{} = artifact_set) do
    case adoption_effect(artifact_set) do
      nil -> payload
      effect -> Map.put(payload, :adoption_effect, effect)
    end
  end

  @doc """
  Revising an already qualified ordinary pending prose candidate preserves its
  proved append effect, not a replacement of canon. The actual source and the
  newly assembled candidate must agree. Missing or conflicting effect stays unknown.
  """
  def pending_prose_revision_payload(source, %TentativeArtifactSet{} = revision) do
    with true <- append_revision_source?(source),
         true <- same_prose_revision?(source, revision),
         %{mode: "append"} = effect <- prose_effect(revision) do
      %{adoption_effect: effect}
    else
      _ -> %{}
    end
  end

  defp append_revision_source?(source) do
    source_ref = field(source, :artifact_id)
    source_effect = field(field(source, :payload), :adoption_effect)

    is_binary(source_ref) and source_ref != "" and
      field(source, :adoption_status) == AdoptionStatus.tentative() and
      to_string(field(source, :artifact_type)) == "prose_fragment" and
      field(source_effect, :mode) == "append"
  end

  defp same_prose_revision?(source, revision) do
    revision.revision_base == field(source, :artifact_id) and
      to_string(revision.artifact_type) == "prose_fragment" and
      field(source, :target_chapter_ref) == revision.target_chapter_ref and
      to_string(field(source, :authoring_intent)) == to_string(revision.authoring_intent)
  end

  @doc "Q1c's existing memory-backed revision types."
  def memory_revision_type?(type), do: type_in?(type, @memory_revision_types)

  @doc "Qualify the actual disclosed Q1c replacement against the current durable source and memory."
  def qualify_memory_replacement(work_id, artifact) do
    payload = field(artifact, :payload) || %{}
    type = field(artifact, :artifact_type)
    revision = field(payload, :revision_of)
    target = field(payload, :supersedes_ref)
    status = field(payload, :revision_target_status)

    if memory_revision_type?(type) and (status == AdoptionStatus.accepted() or not is_nil(target)) do
      with true <- status == AdoptionStatus.accepted(),
           true <- is_binary(revision) and is_binary(target),
           true <- field(artifact, :revision_of) in [nil, revision],
           true <- field(artifact, :supersedes_ref) in [nil, target],
           {:ok, source} <- resolved_revision_source(work_id, revision, target, type),
           :ok <- current_revision_memory(work_id, target, source) do
        :qualified
      else
        {:error, _} = error -> error
        _ -> {:error, :invalid_adoption_effect}
      end
    else
      :not_replacement
    end
  end

  defp resolved_revision_source(work_id, revision, target, type) do
    source =
      NovelPersistence.WorkSessionRepo.adoption_inbox(work_id).resolved_adoptions
      |> Enum.find(&(&1["artifact_id"] == revision))

    case source do
      %{
        "adopted_state_ref" => ^target,
        "adoption_status" => status,
        "artifact_type" => source_type
      }
      when status in @resolved_adoption_statuses ->
        if source_type == to_string(type),
          do: {:ok, source},
          else: {:error, :invalid_adoption_effect}

      _ ->
        {:error, :target_missing}
    end
  end

  defp current_revision_memory(work_id, target, source) do
    mutation_ref = source["mutation_ref"]

    case NovelPersistence.MemoryManagementRepo.get(work_id, target) do
      %{source_id: ^mutation_ref, status: status} when is_binary(mutation_ref) ->
        if status in [MemoryStatus.confirmed(), MemoryStatus.stabilized()],
          do: :ok,
          else: {:error, :stale_base_version}

      _ ->
        {:error, :target_missing}
    end
  end

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
  defp field(_, _), do: nil

  defp adoption_effect(%TentativeArtifactSet{} = artifact_set) do
    cond do
      TentativeArtifactSet.revision?(artifact_set) -> nil
      type_in?(artifact_set.artifact_type, @append_memory_types) -> %{mode: "append"}
      type_in?(artifact_set.artifact_type, @prose_types) -> prose_effect(artifact_set)
      true -> nil
    end
  end

  defp prose_effect(%TentativeArtifactSet{} = artifact_set) do
    if artifact_set.authoring_intent in [nil, :continuation, "continuation"] and
         chapter_ref?(artifact_set.target_chapter_ref) do
      %{mode: "append"}
    end
  end

  # 与 AdoptionWorkflow.adoption_chapter_ref/1 同口径：合法章节 ref 才 echo，
  # 否则采纳校验不会要求 target 的假设不成立，不能标 append（保持 unknown）。
  defp chapter_ref?("chapter:" <> uuid) do
    match?({:ok, _}, Ecto.UUID.cast(uuid))
  end

  defp chapter_ref?(_ref), do: false

  defp type_in?(type, types) when is_atom(type), do: type in types

  defp type_in?(type, types) when is_binary(type),
    do: Enum.any?(types, &(Atom.to_string(&1) == type))

  defp type_in?(_type, _types), do: false
end

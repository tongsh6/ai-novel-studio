defmodule NovelApplication.ArtifactAssembler do
  @moduledoc """
  Converts successful creative ToolResult facts into TentativeArtifactSet.

  The assembler is the only boundary that creates tentative creative artifacts
  from tool output. Unknown artifact types and failed/empty outputs are
  validation failures, never fallbacks.
  """

  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelCommon.Contracts.ToolResult
  alias NovelDomain.TentativeArtifactSet
  alias NovelPersistence.LocalizedRevision

  # provenance（可选）：调用方（知道本轮 MicroPlan 意图）传入 :authoring_intent + :target_chapter，
  # 作为 artifact 生成来源记录，顺现有 artifact -> pending -> 采纳 流转到采纳层。默认空（非续写/重写）。
  @spec assemble(ToolResult.t(), String.t(), map()) ::
          {:ok, TentativeArtifactSet.t()} | {:error, map()}
  def assemble(tool_result, turn_ref, provenance \\ %{})

  def assemble(
        %ToolResult{status: :succeeded, output: output} = tool_result,
        turn_ref,
        provenance
      )
      when is_map(output) do
    with {:ok, artifact_type} <-
           ToolOutputContract.normalize_artifact_type(output[:artifact_type]),
         :ok <-
           ToolOutputContract.validate_evolution_shape(
             artifact_type,
             output[:items],
             Map.get(output, :companion_artifacts, [])
           ),
         {:ok, items} <- ToolOutputContract.validate_creative_items(output[:items]),
         :ok <- ToolOutputContract.validate_unique_item_ids(items, []),
         {:ok, items} <- localized_items(items, output, Map.get(provenance, :localized_revision)) do
      {:ok,
       %TentativeArtifactSet{
         artifact_set_id: NovelFoundation.ID.unique("as"),
         artifact_type: artifact_type,
         items: items,
         source_turn_ref: turn_ref,
         source_tool_result_ref: tool_result.tool_result_id,
         authoring_intent: normalize_authoring_intent(Map.get(provenance, :authoring_intent)),
         target_chapter: normalize_target_chapter(Map.get(provenance, :target_chapter)),
         # B25：章节身份以 ref 为准（title 只展示/旧兼容）；无 ref 时采纳层按 title 唯一命中。
         target_chapter_ref: normalize_chapter_ref(Map.get(provenance, :target_chapter_ref)),
         revision_base: normalize_target_chapter(Map.get(provenance, :revision_base)),
         revision_reason: normalize_target_chapter(Map.get(provenance, :revision_reason)),
         quality_finding_refs: normalize_refs(Map.get(provenance, :quality_finding_refs))
       }}
    end
  end

  def assemble(%ToolResult{status: status}, _turn_ref, _provenance) when status != :succeeded do
    {:error,
     %{code: "tool_result_not_succeeded", message: "failed tool result cannot create artifact"}}
  end

  def assemble(%ToolResult{}, _turn_ref, _provenance) do
    {:error, %{code: "invalid_tool_output", message: "creative tool output is missing"}}
  end

  @doc "共同接收边界：只允许已授权源段映射，原始 ToolResult 仍保留真实模型 patch。"
  def validate_localized_revision(%ToolResult{status: :succeeded, output: output}, binding) do
    validate_localized_output(output, binding)
  end

  def validate_localized_revision(_result, _binding),
    do: {:error, %{reason_code: "invalid_localized_revision", detail: %{}, message: "修订结果不可用"}}

  @doc "已解析原生提交的纯范围验证，实际物化与旧接收口共用。"
  def validate_localized_output(output, binding) do
    case localized_items(output[:items], output, binding) do
      {:ok, _items} ->
        :ok

      {:error, reason} ->
        {:error, %{reason_code: reason.code, detail: %{}, message: reason.message}}
    end
  end

  defp localized_items(items, _output, nil), do: {:ok, items}

  defp localized_items(items, output, binding) do
    with true <- output[:artifact_type] in [:prose_fragment, "prose_fragment"],
         true <- Map.get(output, :companion_artifacts, []) == [],
         {:ok, content, _diff} <-
           LocalizedRevision.replace_segments(binding.segments, binding.target_segment_ids, items),
         [first | _] <- items do
      # 机械合成完整新候选。映射仅存在于原始 patch，不冒充章级替换候选。
      item = first |> Map.delete(:target_segment_ids) |> Map.put(:body, content)
      item = if is_binary(binding.title), do: Map.put(item, :title, binding.title), else: item
      {:ok, [item]}
    else
      _ ->
        {:error,
         %{code: "invalid_localized_revision", message: "仅可返回完整覆盖授权段且不包含越界段的映射替换，不得追加其他候选。"}}
    end
  end

  @doc """
  Materialize the existing adoption-unit identities once from the candidate set.
  The grouping contract comes from ToolOutputContract; the original set remains
  the presentation container, and every unit carries its exact original items.
  """
  @spec adoptable_units(TentativeArtifactSet.t()) :: [TentativeArtifactSet.adoptable_unit()]
  def adoptable_units(%TentativeArtifactSet{} = set) do
    if ToolOutputContract.independent_items?(set.artifact_type) and length(set.items) > 1 do
      Enum.map(set.items, fn item ->
        item_id = Map.get(item, :item_id, Map.get(item, "item_id"))
        %{artifact_id: "#{set.artifact_set_id}::#{item_id}", item_id: item_id, items: [item]}
      end)
    else
      [%{artifact_id: set.artifact_set_id, item_id: nil, items: set.items}]
    end
  end

  @doc """
  Q3c 作者内容物化：候选的第二合法来源——以作者消息字节为源机械构造待采纳候选。

  字节纯度（I1 第二合法绑定，docs/engineering/scenario-invariants.md §I1 修订）：
  body 精确等于作者消息全文字节（不经模型重写、不切分、不清洗——指令前缀等杂质
  由作者用既有 edit-then-accept 链自行修剪）；title 为 body 的字符前缀（≤24 字，
  机械派生）；rationale 为 nil；provider_call_ref/source_tool_result_ref 均为
  `author_input:<author_source_ref>` 结构化来源 ref（缺省为当前 turn）；候选的
  source_turn_ref 指当前生成 turn，不能与历史原文来源混用。artifact_type 固定 world_setting
  （既有采纳/记忆链，au09-adopt-setting-recall 已验收）。
  """
  @spec assemble_author_content(String.t(), String.t(), String.t() | nil) ::
          {:ok, TentativeArtifactSet.t()} | {:error, map()}
  def assemble_author_content(turn_ref, author_text, author_source_ref \\ nil)
      when is_binary(turn_ref) and is_binary(author_text) do
    author_source_ref = author_source_ref || turn_ref
    body = author_text

    if String.trim(body) == "" do
      {:error, %{code: "empty_author_content", message: "author content is empty"}}
    else
      {:ok,
       %TentativeArtifactSet{
         artifact_set_id:
           "as_author_" <>
             (:crypto.hash(:sha256, :erlang.term_to_binary({turn_ref, author_source_ref, body}))
              |> Base.encode16(case: :lower)),
         artifact_type: :world_setting,
         items: [
           %{
             item_id: "ai_#{turn_ref}",
             title: String.slice(body, 0, 24),
             body: body,
             rationale: nil,
             provider_call_ref: "author_input:#{author_source_ref}"
           }
         ],
         source_turn_ref: turn_ref,
         source_tool_result_ref: "author_input:#{author_source_ref}"
       }}
    end
  end

  @doc """
  Assemble a creative ToolResult that may contain one primary artifact group
  plus prose companion groups. The primary group keeps chapter/revision
  provenance; companion seeds keep only the shared turn/tool source.
  """
  @spec assemble_all(ToolResult.t(), String.t(), map()) ::
          {:ok, [TentativeArtifactSet.t()]} | {:error, map()}
  def assemble_all(tool_result, turn_ref, provenance \\ %{})

  def assemble_all(
        %ToolResult{status: :succeeded, output: output} = tool_result,
        turn_ref,
        provenance
      )
      when is_map(output) do
    with {:ok, primary} <- assemble(tool_result, turn_ref, provenance),
         {:ok, companions} <- assemble_companions(tool_result, turn_ref, output) do
      {:ok, [primary | companions]}
    end
  end

  def assemble_all(%ToolResult{} = tool_result, turn_ref, provenance),
    do: assemble(tool_result, turn_ref, provenance) |> wrap_primary()

  defp assemble_companions(tool_result, turn_ref, output) do
    case Map.get(output, :companion_artifacts, []) do
      groups when is_list(groups) ->
        groups
        |> Enum.reduce_while([], &assemble_companion(&1, &2, tool_result, turn_ref))
        |> finalize_companions()

      _other ->
        {:error,
         %{
           code: "invalid_companion_artifacts",
           message: "creative tool companion_artifacts must be a list"
         }}
    end
  end

  defp assemble_companion(group, acc, tool_result, turn_ref) do
    companion_result = %{tool_result | output: group}

    case assemble(companion_result, turn_ref, %{}) do
      {:ok, artifact_set} -> {:cont, [artifact_set | acc]}
      {:error, reason} -> {:halt, {:error, reason}}
    end
  end

  defp finalize_companions({:error, _reason} = error), do: error
  defp finalize_companions(artifact_sets), do: {:ok, Enum.reverse(artifact_sets)}

  defp wrap_primary({:ok, primary}), do: {:ok, [primary]}
  defp wrap_primary({:error, _reason} = error), do: error

  defp normalize_authoring_intent(:continuation), do: :continuation
  defp normalize_authoring_intent(:rewrite), do: :rewrite
  defp normalize_authoring_intent("continuation"), do: :continuation
  defp normalize_authoring_intent("rewrite"), do: :rewrite
  defp normalize_authoring_intent(_), do: nil

  defp normalize_target_chapter(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_target_chapter(_), do: nil

  # B25：只接受 `chapter:<uuid>` 形态；非法/空 → nil（旧调用方继续按 title 唯一命中）。
  defp normalize_chapter_ref(value) when is_binary(value) do
    case String.trim(value) do
      "chapter:" <> uuid = ref ->
        case Ecto.UUID.cast(uuid) do
          {:ok, _} -> ref
          :error -> nil
        end

      _ ->
        nil
    end
  end

  defp normalize_chapter_ref(_), do: nil

  defp normalize_refs(list) when is_list(list) do
    list
    |> Enum.map(&normalize_target_chapter/1)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_refs(_), do: []
end

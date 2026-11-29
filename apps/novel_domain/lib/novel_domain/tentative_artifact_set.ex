defmodule NovelDomain.TentativeArtifactSet do
  @moduledoc """
  AI 生成的待采纳创作材料集合。默认 tentative，不自动成为作品事实。

  规格见 docs/design/contracts/VS-02A-tentative-creative-artifact-contract-pack.md §2。
  """

  @initial_adoption_status NovelDomain.AdoptionStatus.initial()

  @type artifact_type ::
          :character_seed
          | :character_evolution_seed
          | :plot_direction
          | :outline_draft
          | :scene_draft
          | :prose_fragment
          | :prose_formatting_plan
          | :world_setting
          | :foreshadowing_seed
          | :world_rule_seed
          | :style_rule_seed
          | :constraint_seed
          | :work_skeleton_suggestion
          # B30/B29 待采纳维护候选：由 application 的 pending artifact workflow 构造，
          # 同样走 TentativeArtifactSet → TurnResult 候选卡，不是 creative tool 产物。
          | :chapter_structure_change_plan
          | :character_profile_revision

  @type artifact_item :: %{
          required(:item_id) => String.t(),
          required(:title) => String.t(),
          required(:body) => String.t(),
          required(:rationale) => String.t() | nil,
          optional(:provider_call_ref) => String.t() | nil,
          optional(:line_break_changes) => [map()],
          optional(:target_segment_ids) => [String.t()]
        }

  # 生成意图 provenance（不是采纳决策）：这批草稿是作为续写还是重写某章生成的，
  # 以及归属哪一章。采纳层据此映射 append/overwrite + 归章；nil 表示非章节续写/重写。
  @type authoring_intent :: :continuation | :rewrite | nil

  # VS-00E CP3：修订候选 provenance（不是采纳决策）。当这批草稿是“针对质量发现重写某个
  # tentative 草稿”而生成时记录：被修订的原草稿、修订原因、所针对的质量发现引用。原草稿保留、
  # 修订草稿同样是 tentative、不自动采纳（ADR-0020）。非修订路径全部为 nil/[]。
  @type t :: %__MODULE__{
          artifact_set_id: String.t(),
          artifact_type: artifact_type(),
          items: [artifact_item()],
          source_turn_ref: String.t(),
          source_tool_result_ref: String.t(),
          context_refs: [String.t()],
          authoring_intent: authoring_intent(),
          target_chapter: String.t() | nil,
          target_chapter_ref: String.t() | nil,
          revision_base: String.t() | nil,
          revision_reason: String.t() | nil,
          quality_finding_refs: [String.t()],
          adoption_status: NovelFoundation.Enums.AdoptionStatus.t()
        }

  @enforce_keys [:artifact_set_id, :artifact_type, :source_turn_ref, :source_tool_result_ref]
  defstruct [
    :artifact_set_id,
    :artifact_type,
    :source_turn_ref,
    :source_tool_result_ref,
    items: [],
    context_refs: [],
    authoring_intent: nil,
    target_chapter: nil,
    # B25：章节身份优先用 ref（= "chapter:<chapters.id>"）；title 只作展示/旧兼容。
    target_chapter_ref: nil,
    revision_base: nil,
    revision_reason: nil,
    quality_finding_refs: [],
    adoption_status: @initial_adoption_status
  ]

  @doc "Whether this artifact set is still tentative (not adopted)."
  @spec tentative?(t()) :: boolean()
  def tentative?(%__MODULE__{adoption_status: @initial_adoption_status}), do: true
  def tentative?(_), do: false

  @doc "Whether this artifact set was generated as a quality-finding revision of an earlier draft."
  @spec revision?(t()) :: boolean()
  def revision?(%__MODULE__{revision_base: base}) when is_binary(base) and base != "", do: true
  def revision?(_), do: false

  @typedoc """
  可独立采纳的单元：把候选集分解成作者能逐项授权的最小采纳目标。
  `artifact_id` 是该单元在 pending / available_action / 采纳中的稳定标识。
  """
  @type adoptable_unit :: %{
          artifact_id: String.t(),
          item_id: String.t() | nil,
          items: [artifact_item()]
        }
end

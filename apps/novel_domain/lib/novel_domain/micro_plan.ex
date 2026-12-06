defmodule NovelDomain.MicroPlan do
  @moduledoc """
  Planner 到 Execution Orchestrator 的行动建议 envelope。
  MicroPlan 只是建议，不包含执行批准语义。

  规格见 docs/design/contracts/VS-01-execution-authority-contract-pack.md §2。
  """

  @type action_type ::
          :candidate_generation
          | :tentative_artifact
          | :state_change_request
          | :clarification_request
          | :confirmation_request
          | :capability_invocation
          | :agent_run_start
  @type write_intent :: :none | :tentative
  @type risk_hint :: :low | :medium | :high
  # 生成意图 provenance（续写/重写 + 目标章），由 Planner 识别填充，经 ArtifactAssembler
  # 流到 artifact provenance → 采纳分流。VS-01 §2 之上的可选扩展，默认不填（非续写/重写）。
  @type authoring_intent :: :continuation | :rewrite | nil

  @type proposed_action :: %{
          required(:action_id) => String.t(),
          required(:action_type) => action_type(),
          required(:summary) => String.t(),
          required(:target_ref) => String.t() | nil,
          required(:write_intent) => write_intent(),
          required(:risk_hint) => risk_hint(),
          optional(:artifact_type) => String.t() | nil,
          optional(:authoring_intent) => authoring_intent(),
          optional(:target_chapter) => String.t() | nil,
          optional(:target_chapter_ref) => String.t() | nil,
          optional(:requested_chapter_raw) => String.t() | nil,
          optional(:target_word_count) => pos_integer() | nil
        }

  @type t :: %__MODULE__{
          schema_version: String.t(),
          plan_id: String.t(),
          turn_id: String.t(),
          frame_ref: String.t(),
          primary: boolean(),
          plan_goal: %{summary: String.t()},
          proposed_actions: [proposed_action()],
          required_capabilities: [String.t()],
          risk_hint: risk_hint(),
          requires_confirmation_hint: boolean(),
          fallback_strategy: %{downgrade_message: String.t()}
        }

  @default_fallback %{downgrade_message: "这个请求范围比较大，我们先聚焦一个方向。"}

  @enforce_keys [:plan_id, :turn_id, :frame_ref, :plan_goal, :risk_hint]
  defstruct [
    :plan_id,
    :turn_id,
    :frame_ref,
    :plan_goal,
    :risk_hint,
    schema_version: "3.0-draft",
    primary: true,
    proposed_actions: [],
    required_capabilities: [],
    requires_confirmation_hint: false,
    fallback_strategy: @default_fallback
  ]
end

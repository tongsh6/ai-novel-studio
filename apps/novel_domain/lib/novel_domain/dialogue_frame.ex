defmodule NovelDomain.DialogueFrame do
  @moduledoc """
  v3 每 turn 必有的认知帧。覆盖 reply-only、exploration、tool_dispatch 全场景。

  字段规格见 docs/design/contracts/VS-00-reply-only-contract-pack.md §2。
  """

  @type frame_type ::
          :casual_reply
          | :creative_exploration
          | :execution_candidate
          | :confirmation_answer
          | :question_answer
          | :meta_discussion
          | :capability_gap
  @type reason_code ::
          :no_tool_needed
          | :no_tool_requested
          | :tool_needed
          | :exploratory_only
          | :insufficient_execution_target
          | :user_requested_discussion
          | :capability_gap
  @type execution_readiness :: :not_applicable | :not_ready | :ready

  @type t :: %__MODULE__{
          schema_version: String.t(),
          frame_id: String.t(),
          turn_id: String.t(),
          workspace_id: String.t(),
          primary: boolean(),
          frame_type: frame_type(),
          source_refs: %{author_input_ref: String.t(), dialogue_context_ref: String.t() | nil},
          dialogue_goal: %{summary: String.t()},
          tool_need: %{needs_tool: boolean(), reason_code: reason_code()},
          execution_readiness: execution_readiness(),
          author_visible_draft: %{message: String.t() | nil},
          evidence_summary: map(),
          uncertainty: [map()]
        }

  defstruct [
    :schema_version,
    :frame_id,
    :turn_id,
    :workspace_id,
    :primary,
    :frame_type,
    :source_refs,
    :dialogue_goal,
    :tool_need,
    :execution_readiness,
    :author_visible_draft,
    evidence_summary: %{},
    uncertainty: []
  ]
end

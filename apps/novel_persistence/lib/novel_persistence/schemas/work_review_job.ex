defmodule NovelPersistence.Schemas.WorkReviewJob do
  @moduledoc "指向真实提交的核对任务。未领取时记录下次可尝试时间，领取期间记录本次有效期。"
  use Ecto.Schema

  schema "work_review_jobs" do
    field(:work_id, :binary_id)
    field(:source_id, :binary_id)

    field(:kind, Ecto.Enum,
      values: [:proposal, :profile, :decision, :unread_chapter, :chapter, :character]
    )

    field(:target, :string)
    field(:claim, :string)
    field(:available_at, :integer, default: 0)
    field(:attempts, :integer, default: 0)
  end
end

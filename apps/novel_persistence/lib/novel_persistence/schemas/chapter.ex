defmodule NovelPersistence.Schemas.Chapter do
  @moduledoc """
  Ecto schema for `chapters` table — 小说的章结构单元。

  ## ADR refs
  - 21-novel-object-model.md §5.3 — Chapter 对象定义
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias NovelFoundation.Enums.StructureStatus

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "chapters" do
    field(:work_id, :binary_id)
    field(:title, :string)
    field(:status, :string, default: StructureStatus.planned())

    # 章纲属于实际内容对象，与当前位置独立。
    field(:summary, :string)
    # VS-00C CP4：E18-E22 写前方向结构，保持与自由文本 summary 分离。
    field(:plan_direction, :map)

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(chapter, attrs) do
    chapter
    |> cast(attrs, [:work_id, :title, :status, :summary, :plan_direction])
    |> validate_required([:work_id, :title, :status])
    |> validate_inclusion(:status, StructureStatus.values())
  end
end

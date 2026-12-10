defmodule NovelPersistence.Schemas.ChapterSlot do
  @moduledoc """
  chapter 层级的真实结构位置。父级与挂接对象采用强类型关系；
  业务不变量及写入由 WorkStructure / WorkStructureRepo 统一承担。
  """

  use Ecto.Schema

  @primary_key {:id, :binary_id, autogenerate: false}
  @foreign_key_type :binary_id

  schema "chapter_slots" do
    field(:work_id, :binary_id)
    field(:volume_id, :binary_id)
    field(:seq, :integer)
    field(:chapter_id, :binary_id)
    field(:binding_revision, :integer, default: 1)

    timestamps(type: :utc_datetime_usec)
  end
end

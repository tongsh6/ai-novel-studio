defmodule NovelPersistence.Schemas.MemoryItem do
  @moduledoc "Ecto schema for `memory_items` table（作品设定、伏笔、风格与约束条目）。"

  use Ecto.Schema
  import Ecto.Changeset

  alias NovelFoundation.Enums.{MemoryScope, MemorySourceType, MemoryStatus, MemoryType}

  @primary_key {:id, Ecto.UUID, autogenerate: false}
  @foreign_key_type Ecto.UUID

  @required_fields [:id, :work_id, :content, :type, :scope, :source_type]

  schema "memory_items" do
    field(:work_id, Ecto.UUID)
    field(:content, :string)
    field(:summary, :string)
    field(:type, :string)
    field(:scope, :string, default: MemoryScope.work())
    field(:status, :string, default: MemoryStatus.confirmed())
    field(:source_type, :string)
    field(:version, :integer, default: 1)
    field(:tags, {:array, :string})
    field(:supersedes_ref, Ecto.UUID)
    field(:superseded_by_ref, Ecto.UUID)

    timestamps(type: :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :id,
      :work_id,
      :content,
      :summary,
      :type,
      :scope,
      :status,
      :source_type,
      :version,
      :tags,
      :supersedes_ref,
      :superseded_by_ref
    ])
    |> validate_required(@required_fields)
    |> validate_inclusion(:type, MemoryType.values())
    |> validate_inclusion(:scope, MemoryScope.values())
    |> validate_inclusion(:status, MemoryStatus.values())
    |> validate_inclusion(:source_type, MemorySourceType.values())
  end
end

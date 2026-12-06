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
    field(:volume_id, Ecto.UUID)
    field(:arc_id, Ecto.UUID)
    field(:chapter_id, Ecto.UUID)
    field(:content, :string)
    field(:summary, :string)
    field(:type, :string, default: MemoryType.world_rule())
    field(:scope, :string, default: MemoryScope.work())
    field(:status, :string, default: MemoryStatus.confirmed())
    field(:source_type, :string)
    field(:reference_count, :integer, default: 0)
    field(:weight, :decimal, default: Decimal.new("0.5000"))
    field(:confidence, :decimal, default: Decimal.new("0.5000"))
    field(:source_confidence, :decimal, default: Decimal.new("0.5000"))
    field(:locked, :boolean, default: false)
    field(:recallable, :boolean, default: true)
    field(:common_sense, :boolean, default: false)
    field(:valid_from, :map)
    field(:valid_until, :map)
    field(:expire_condition, :string)
    field(:version, :integer, default: 1)
    field(:tags, {:array, :string})
    field(:source_id, Ecto.UUID)
    field(:supersedes_ref, Ecto.UUID)
    field(:superseded_by_ref, Ecto.UUID)
    field(:last_referenced_at, :utc_datetime_usec)

    timestamps(type: :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :id,
      :work_id,
      :volume_id,
      :arc_id,
      :chapter_id,
      :content,
      :summary,
      :type,
      :scope,
      :status,
      :source_type,
      :reference_count,
      :weight,
      :confidence,
      :source_confidence,
      :locked,
      :recallable,
      :common_sense,
      :valid_from,
      :valid_until,
      :expire_condition,
      :version,
      :tags,
      :source_id,
      :supersedes_ref,
      :superseded_by_ref,
      :last_referenced_at
    ])
    |> validate_required(@required_fields)
    |> validate_inclusion(:type, MemoryType.values())
    |> validate_inclusion(:scope, MemoryScope.values())
    |> validate_inclusion(:status, MemoryStatus.values())
    |> validate_inclusion(:source_type, MemorySourceType.values())
  end
end

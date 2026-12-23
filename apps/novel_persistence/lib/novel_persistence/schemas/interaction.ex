defmodule NovelPersistence.Schemas.Interaction do
  @moduledoc "持久的作者可见交互和已提交裁决；真实会话执行记录由 AuthoringSessionLog 承载。"

  use Ecto.Schema

  import Ecto.Changeset

  alias NovelFoundation.Enums.SourceType

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @valid_roles ~w(user assistant system)

  schema "interactions" do
    field(:workspace_id, :string)
    field(:session_id, :binary_id)
    field(:turn_id, :string)
    field(:role, :string)
    field(:content, :map)
    field(:source_type, :string, default: SourceType.turn())
    field(:source_ref, :string)
    field(:scope_ref, :string)

    timestamps(type: :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  @doc false
  def changeset(interaction, attrs) do
    interaction
    |> cast(attrs, [
      :workspace_id,
      :session_id,
      :turn_id,
      :role,
      :content,
      :source_type,
      :source_ref,
      :scope_ref
    ])
    |> validate_required([:workspace_id, :turn_id, :role, :content])
    |> validate_inclusion(:role, @valid_roles)
    |> validate_inclusion(:source_type, SourceType.values())
  end
end

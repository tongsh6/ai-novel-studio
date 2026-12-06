defmodule NovelPersistence.Schemas.ChapterSummary do
  @moduledoc "Ecto schema for `chapter_summaries` table."

  use Ecto.Schema
  import Ecto.Changeset

  alias NovelFoundation.Enums.AdoptionStatus

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "chapter_summaries" do
    field(:work_id, :string)
    field(:chapter_id, :string)
    field(:status, :string, default: AdoptionStatus.tentative())
    field(:summary_text, :string)
    field(:source_ref, :string)
    field(:revision_base, :string)
    field(:material_scope, :string)

    timestamps(type: :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  @required_fields [:work_id, :chapter_id, :status, :summary_text]
  @optional_fields [:source_ref, :revision_base, :material_scope]

  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(summary, attrs) do
    summary
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:status, AdoptionStatus.values())
    |> validate_inclusion(:material_scope, NovelDomain.ChapterSummary.material_scopes())
    |> validate_status_transition(attrs)
  end

  defp validate_status_transition(cs, attrs) do
    from = cs.data.status
    to = Map.get(attrs, :status) || Map.get(attrs, "status")

    cond do
      is_nil(to) or is_nil(from) ->
        cs

      to_string(from) == to_string(to) ->
        cs

      NovelDomain.AdoptionStatus.transition_allowed?(to_string(from), to_string(to)) ->
        cs

      true ->
        add_error(cs, :status, "illegal adoption transition #{from} -> #{to}")
    end
  end
end

defmodule NovelPersistence.Schemas.AuthoringRunSegment do
  @moduledoc """
  run 执行段头（ADR-0035 / B81 CP1）。

  AgentRun 是会话 canonical 历史中的一个执行段。段头保存执行状态、真实等待、
  恢复及压缩计量事实；last_sequence 用于定位最新执行段。真实消息与顺序
  由 `authoring_session_messages` 持有，数量和首序号不重复持久化。

  段头随执行推进可更新，消息只追加；format_version 唯一标识段头格式。
  """

  use Ecto.Schema

  import Ecto.Changeset

  @primary_key {:run_id, :string, autogenerate: false}
  @foreign_key_type :binary_id

  schema "authoring_run_segments" do
    field(:work_id, :string)
    field(:session_id, :string)
    field(:parent_turn_ref, :string)
    field(:header, :map)
    field(:last_sequence, :integer)
    field(:format_version, :string)

    timestamps(type: :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  @required_fields [
    :run_id,
    :work_id,
    :session_id,
    :header,
    :format_version
  ]

  @doc false
  def changeset(row, attrs) do
    row
    |> cast(attrs, @required_fields ++ [:parent_turn_ref, :last_sequence])
    |> validate_required(@required_fields)
    |> validate_length(:run_id, min: 1)
    |> validate_length(:work_id, min: 1)
    |> validate_length(:session_id, min: 1)
    |> validate_header_map()
  end

  defp validate_header_map(changeset) do
    case get_field(changeset, :header) do
      %{"operation_kind" => "compaction"} ->
        changeset

      header when is_map(header) ->
        validate_required(changeset, [:parent_turn_ref])

      _ ->
        add_error(changeset, :header, "must be a map")
    end
  end
end

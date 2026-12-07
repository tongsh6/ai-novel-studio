defmodule NovelPersistence.Repo.Migrations.AllowSessionCompactionSegment do
  use Ecto.Migration

  # A session compaction is an actual operation, not a synthetic author turn.
  # SQLite adapter cannot modify nullability. Preserve all existing rows/IDs.
  @columns ~w(run_id workspace_id work_id session_id parent_turn_ref header
              message_count first_sequence last_sequence format_version inserted_at updated_at)

  def up do
    create table(:authoring_run_segments_compaction_migration, primary_key: false) do
      add(:run_id, :string, primary_key: true)
      add(:workspace_id, :string, null: false)
      add(:work_id, :string, null: false)
      add(:session_id, :string, null: false)
      add(:parent_turn_ref, :string)
      add(:header, :map, null: false)
      add(:message_count, :integer, null: false, default: 0)
      add(:first_sequence, :integer)
      add(:last_sequence, :integer)
      add(:format_version, :string, null: false)
      timestamps(type: :utc_datetime_usec)
    end

    columns = Enum.join(@columns, ", ")

    execute(
      "INSERT INTO authoring_run_segments_compaction_migration (#{columns}) SELECT #{columns} FROM authoring_run_segments"
    )

    drop(table(:authoring_run_segments))

    rename(table(:authoring_run_segments_compaction_migration),
      to: table(:authoring_run_segments)
    )

    create(index(:authoring_run_segments, [:session_id]))
    create(index(:authoring_run_segments, [:workspace_id, :work_id]))
  end

  def down do
    raise Ecto.MigrationError,
          "Session compaction has no author turn; restore a pre-migration backup"
  end
end

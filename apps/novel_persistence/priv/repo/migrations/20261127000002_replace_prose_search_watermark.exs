defmodule NovelPersistence.Repo.Migrations.ReplaceProseSearchWatermark do
  use Ecto.Migration

  @moduledoc """
  Replace the lossy maximum timestamp with a fingerprint of actual indexed sources.
  Only the rebuildable index metadata is reset; author data and existing FTS rows
  are untouched. Without matching metadata the next explicit search rebuilds them.
  """

  def up do
    drop(table(:prose_search_watermarks))

    create table(:prose_search_watermarks, primary_key: false) do
      add(:work_id, :binary_id, primary_key: true)
      add(:indexed_at, :utc_datetime_usec, null: false)
      add(:source_fingerprint, :string, null: false)
    end
  end

  def down do
    drop(table(:prose_search_watermarks))

    create table(:prose_search_watermarks, primary_key: false) do
      add(:work_id, :binary_id, primary_key: true)
      add(:indexed_at, :utc_datetime_usec, null: false)
      add(:draft_watermark, :utc_datetime_usec)
    end
  end
end

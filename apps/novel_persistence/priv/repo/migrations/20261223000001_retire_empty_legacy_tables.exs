defmodule NovelPersistence.Repo.Migrations.RetireEmptyLegacyTables do
  @moduledoc "Physically retire five obsolete, empty stores without deleting author history."
  use Ecto.Migration

  @tables ~w(workspaces versions long_run_tasks mutations author_action_receipts)

  def up do
    db = repo()

    unless db.in_transaction?(),
      do: raise("Legacy table retirement requires the migration transaction")

    # Check every table before any DDL. A nonempty table requires a separate
    # data decision; do not silently discard its contents.
    Enum.each(@tables, fn table ->
      unless db.query!("SELECT EXISTS(SELECT 1 FROM " <> table <> ")", []).rows == [[0]],
        do: raise("Legacy table retirement blocked: " <> table <> " contains records")
    end)

    Enum.each(@tables, fn table ->
      db.query!("DROP TABLE " <> table, [])
    end)
  end

  def down do
    raise "Legacy table retirement is a one-way cutover; failed migrations roll back in the original transaction"
  end
end

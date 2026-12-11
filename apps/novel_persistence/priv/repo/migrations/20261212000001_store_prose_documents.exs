defmodule NovelPersistence.Repo.Migrations.StoreProseDocuments do
  @moduledoc "One-way, byte-preserving conversion of all existing Draft versions."
  use Ecto.Migration

  alias NovelDomain.ProseDocument

  def up do
    db = repo()

    unless db.in_transaction?(),
      do: raise("Prose document cutover requires the migration transaction")

    before_count = db.query!("SELECT count(*) FROM drafts", []).rows
    db.query!("ALTER TABLE drafts RENAME COLUMN content TO document", [])
    convert_batch(db, nil)

    unless db.query!("SELECT count(*) FROM drafts", []).rows == before_count,
      do: raise("Prose document cutover changed draft count")
  end

  def down do
    raise "Prose document storage is a one-way cutover; failed migrations roll back in the original transaction"
  end

  defp convert_batch(db, cursor) do
    {where, params} = if cursor, do: {" WHERE id > ?", [cursor]}, else: {"", []}

    rows =
      db.query!("SELECT id, document FROM drafts" <> where <> " ORDER BY id LIMIT 128", params).rows

    Enum.each(rows, fn [id, original] ->
      document = ProseDocument.from_text(original)
      encoded = document |> ProseDocument.to_data() |> Jason.encode!()
      db.query!("UPDATE drafts SET document = ? WHERE id = ?", [encoded, id])

      [[stored]] = db.query!("SELECT document FROM drafts WHERE id = ?", [id]).rows
      {:ok, restored} = stored |> Jason.decode!() |> ProseDocument.from_data()

      unless ProseDocument.to_text(restored) == original,
        do: raise("Prose document conversion lost original bytes for draft #{id}")
    end)

    case List.last(rows) do
      nil -> :ok
      [last_id, _] -> convert_batch(db, last_id)
    end
  end
end

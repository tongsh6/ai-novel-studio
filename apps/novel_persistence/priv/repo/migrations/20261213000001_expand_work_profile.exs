defmodule NovelPersistence.Repo.Migrations.ExpandWorkProfile do
  use Ecto.Migration

  def change do
    alter table(:works) do
      add(:pen_name, :string)
      add(:tags, :string)
      add(:style_summary, :text)
      add(:synopsis, :text)
      add(:writing_status, :string)
      add(:cover, :binary)
    end
  end
end

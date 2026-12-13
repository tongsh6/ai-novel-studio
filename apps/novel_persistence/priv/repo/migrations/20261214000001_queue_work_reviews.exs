defmodule NovelPersistence.Repo.Migrations.QueueWorkReviews do
  use Ecto.Migration

  def change do
    create table(:work_review_jobs) do
      add(:work_id, references(:works, type: :binary_id, on_delete: :delete_all), null: false)

      add(:source_id, references(:interactions, type: :binary_id, on_delete: :delete_all),
        null: false
      )

      add(:kind, :string, null: false)
      add(:target, :string, null: false)
      add(:claim, :string)
      add(:available_at, :bigint, default: 0)
      add(:attempts, :integer, null: false, default: 0)
    end

    create(unique_index(:work_review_jobs, [:source_id, :kind, :target]))
    create(index(:work_review_jobs, [:work_id, :available_at]))

    create table(:work_review_findings, primary_key: false) do
      add(:work_id, references(:works, type: :binary_id, on_delete: :delete_all), null: false)
      add(:target, :string, null: false)
      add(:basis, :map, null: false)
      add(:result, :map, null: false)
    end

    create(unique_index(:work_review_findings, [:work_id, :target]))
  end
end

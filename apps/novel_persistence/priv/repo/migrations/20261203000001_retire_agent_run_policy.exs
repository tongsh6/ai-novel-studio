defmodule NovelPersistence.Repo.Migrations.RetireAgentRunPolicy do
  use Ecto.Migration

  # The old policy was a duplicate projection, not a source of admitted resources.
  def up do
    alter table(:agent_runs) do
      remove(:run_policy)
    end
  end

  def down do
    raise Ecto.MigrationError,
          "Retired policy has no valid reconstruction; restore a pre-migration backup"
  end
end

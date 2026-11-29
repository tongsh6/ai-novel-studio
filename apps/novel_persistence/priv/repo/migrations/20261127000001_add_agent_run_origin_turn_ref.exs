defmodule NovelPersistence.Repo.Migrations.AddAgentRunOriginTurnRef do
  use Ecto.Migration

  # B01: SQLite does not support changing a column's nullability in place.
  # Copy every pre-existing column as-is; an old frame string does not prove a turn.
  @old_columns ~w(id workspace_id work_id session_id parent_turn_ref origin_frame_ref
                  run_mode profile_ref status phase goal goal_version plan plan_ref plan_version
                  run_policy authority_scope budget consumed_budget current_step_ref
                  completed_step_refs pending_artifact_refs active_behavior_ref interrupt_state
                  long_run_task_ref failure_ref completed_at inserted_at updated_at trigger)

  def up do
    create table(:agent_runs_origin_migration, primary_key: false) do
      add(:id, :string, primary_key: true)
      add(:workspace_id, :string, null: false)
      add(:work_id, :string, null: false)
      add(:session_id, :string, null: false)
      add(:parent_turn_ref, :string, null: false)
      add(:origin_turn_ref, :string)
      add(:origin_frame_ref, :string)
      add(:run_mode, :string, null: false)
      add(:profile_ref, :string, null: false)
      add(:status, :string, null: false)
      add(:phase, :string, null: false)
      add(:goal, :map)
      add(:goal_version, :integer, null: false, default: 1)
      add(:plan, :map)
      add(:plan_ref, :string)
      add(:plan_version, :integer, null: false, default: 1)
      add(:run_policy, :map)
      add(:authority_scope, :map)
      add(:budget, :map)
      add(:consumed_budget, :map)
      add(:current_step_ref, :string)
      add(:completed_step_refs, {:array, :string}, default: [])
      add(:pending_artifact_refs, {:array, :string}, default: [])
      add(:active_behavior_ref, :string)
      add(:interrupt_state, :map)
      add(:long_run_task_ref, :string)
      add(:failure_ref, :string)
      add(:completed_at, :utc_datetime_usec)
      timestamps(type: :utc_datetime_usec)
      add(:trigger, :map)
    end

    columns = Enum.join(@old_columns, ", ")

    execute(
      "INSERT INTO agent_runs_origin_migration (#{columns}) SELECT #{columns} FROM agent_runs"
    )

    drop(table(:agent_runs))
    rename(table(:agent_runs_origin_migration), to: table(:agent_runs))

    create(index(:agent_runs, [:work_id, :status]))
    create(index(:agent_runs, [:session_id]))
    create(index(:agent_runs, [:parent_turn_ref]))
  end

  def down do
    # Returning to NOT NULL would require fabricating frame references or losing
    # newly recorded origin information. Restore a pre-migration backup instead.
    raise Ecto.MigrationError,
          "B01 origin migration is forward-only; restore a pre-migration backup"
  end
end

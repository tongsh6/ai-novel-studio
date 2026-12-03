defmodule NovelPersistence.RetireAgentRunPolicyMigrationTest do
  use ExUnit.Case, async: false

  alias NovelPersistence.Repo

  @version 20_261_203_000_001
  @time "2026-12-03 10:00:00.000000"
  @related_tables ~w(interactions long_run_tasks agent_run_steps agent_events)

  @tag :tmp_dir
  test "前向迁移只删除重复策略列，保留现役授权预算与作者、执行记录", %{tmp_dir: dir} do
    database = Path.join(dir, "policy-retirement.db")

    repo =
      start_supervised!(
        {Repo, name: nil, database: database, pool: DBConnection.ConnectionPool, pool_size: 2}
      )

    previous = Repo.put_dynamic_repo(repo)

    try do
      assert Repo.get_dynamic_repo() == repo
      assert [[0, "main", actual_database] | _] = query!("PRAGMA database_list").rows
      assert Path.expand(actual_database) == Path.expand(database)

      migrations = Application.app_dir(:novel_persistence, "priv/repo/migrations")
      applied = Ecto.Migrator.run(Repo, migrations, :up, to_exclusive: @version, log: false)
      assert applied != []
      assert "run_policy" in columns("agent_runs")
      seed_history()

      # Compare all remaining columns and the associated records, not just row counts.
      retained_columns = Enum.reject(columns("agent_runs"), &(&1 == "run_policy"))
      original = rows("agent_runs", retained_columns)
      related = Map.new(@related_tables, &{&1, rows(&1, columns(&1))})
      indexes = index_definitions()
      assert length(original) == 1
      assert Enum.all?(related, fn {_table, records} -> length(records) == 1 end)

      assert [@version] = Ecto.Migrator.run(Repo, migrations, :up, all: true, log: false)
      assert columns("agent_runs") == retained_columns
      assert rows("agent_runs", retained_columns) == original
      assert Map.new(@related_tables, &{&1, rows(&1, columns(&1))}) == related
      assert index_definitions() == indexes
      assert query!("PRAGMA integrity_check").rows == [["ok"]]

      record = Repo.get!(NovelPersistence.Schemas.AgentRunRecord, "run-policy-migration")

      assert record.authority_scope == %{
               "production_write" => false,
               "allowed_tools" => ["judgment"],
               "work_revision" => 8
             }

      assert record.budget["max_steps"] == 4
      assert record.budget["author_max_steps"] == 4
      assert record.consumed_budget["execution_steps"] == 2

      assert record.goal == %{
               "text" => "作者原话：继续当前章。",
               "version" => 2,
               "source_ref" => "turn-steer-2"
             }

      assert record.origin_turn_ref == "turn-original"
      assert record.long_run_task_ref == "task-policy-migration"
      assert record.pending_artifact_refs == ["candidate-1"]
      assert [] == Ecto.Migrator.run(Repo, migrations, :up, all: true, log: false)
    after
      Repo.put_dynamic_repo(previous)
    end
  end

  defp seed_history do
    insert("agent_runs", %{
      "id" => "run-policy-migration",
      "workspace_id" => "work-policy",
      "work_id" => "work-policy",
      "session_id" => "session-policy",
      "parent_turn_ref" => "turn-original",
      "origin_turn_ref" => "turn-original",
      "origin_frame_ref" => "frame-original",
      "run_mode" => "durable",
      "profile_ref" => "judgment_loop_v1",
      "status" => "paused",
      "phase" => "stopped",
      "goal_version" => 2,
      "goal" => Jason.encode!(%{text: "作者原话：继续当前章。", version: 2, source_ref: "turn-steer-2"}),
      "trigger" => Jason.encode!(%{kind: "user_message"}),
      "plan" =>
        Jason.encode!(%{plan_id: "plan-2", steps: [%{step_id: "step-1", status: "completed"}]}),
      "plan_ref" => "plan-2",
      "plan_version" => 2,
      # Deliberately contradictory historical projection; it must never grant anything.
      "run_policy" =>
        Jason.encode!(%{allowed_tool_refs: ["world_building"], max_steps: 999, max_elapsed_ms: 0}),
      "authority_scope" =>
        Jason.encode!(%{production_write: false, allowed_tools: ["judgment"], work_revision: 8}),
      "budget" =>
        Jason.encode!(%{
          max_steps: 4,
          author_max_steps: 4,
          max_tool_calls: 2,
          max_provider_calls: 7,
          max_replans: 1,
          max_pending_artifacts: 1
        }),
      "consumed_budget" =>
        Jason.encode!(%{
          steps: 3,
          execution_steps: 2,
          tool_calls: 1,
          provider_calls: 5,
          replans: 1
        }),
      "current_step_ref" => "step-1",
      "completed_step_refs" => Jason.encode!(["step-1"]),
      "pending_artifact_refs" => Jason.encode!(["candidate-1"]),
      "interrupt_state" => Jason.encode!(%{status: "none"}),
      "long_run_task_ref" => "task-policy-migration"
    })

    insert("interactions", %{
      "id" => "11111111-1111-4111-8111-111111111111",
      "workspace_id" => "work-policy",
      "turn_id" => "turn-original",
      "role" => "user",
      "content" =>
        Jason.encode!(%{
          text: "  原始作者文字\r\n保留  ",
          agent_run_id: "run-policy-migration",
          run_mode: "durable",
          author_limits: %{max_steps: 4}
        })
    })

    insert("long_run_tasks", %{
      "id" => "task-policy-migration",
      "workspace_id" => "work-policy",
      "task_type" => "agent_run",
      "status" => "paused",
      "phase" => "checkpoint",
      "goal" => "作者原话：继续当前章。",
      "checkpoint_data" =>
        Jason.encode!(%{
          agent_run: %{run_id: "run-policy-migration", checkpoint_version: 2},
          pending_artifact_refs: ["candidate-1"]
        })
    })

    insert("agent_run_steps", %{
      "id" => "step-1",
      "run_id" => "run-policy-migration",
      "sequence" => 1,
      "status" => "completed",
      "goal" => "阅读事实",
      "idempotency_key" => "idempotent-step-1",
      "tool_result_ref" => "observation-1",
      "observation" => Jason.encode!(%{text: "观察原文"})
    })

    insert("agent_events", %{
      "id" => "event-1",
      "run_id" => "run-policy-migration",
      "step_id" => "step-1",
      "sequence" => 1,
      "event_type" => "awaiting_author",
      "summary" => "等待作者确认",
      "payload" => Jason.encode!(%{goal_version: 2, pending: ["candidate-1"]})
    })
  end

  defp insert(table, attrs) do
    attrs = Map.merge(attrs, %{"inserted_at" => @time, "updated_at" => @time})
    columns = Enum.sort(Map.keys(attrs))
    placeholders = Enum.map_join(columns, ", ", fn _ -> "?" end)

    query!(
      "INSERT INTO #{table} (#{Enum.join(columns, ", ")}) VALUES (#{placeholders})",
      Enum.map(columns, &Map.fetch!(attrs, &1))
    )
  end

  defp columns(table), do: Enum.map(query!("PRAGMA table_info(#{table})").rows, &Enum.at(&1, 1))

  defp rows(table, columns),
    do: query!("SELECT #{Enum.join(columns, ", ")} FROM #{table} ORDER BY id").rows

  defp index_definitions do
    query!(
      "SELECT name, sql FROM sqlite_master WHERE type = 'index' AND tbl_name = 'agent_runs' ORDER BY name"
    ).rows
  end

  defp query!(sql, params \\ []), do: Repo.query!(sql, params)
end

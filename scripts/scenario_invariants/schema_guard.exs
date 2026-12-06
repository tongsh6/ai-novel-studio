# 场景不变量共享的现役 schema 前置核查。
# 正常研发入口或已批准的 test_env 负责迁移；driver 只读确认，不拥有数据库生命周期。
defmodule ScenarioInvariants.SchemaGuard do
  @moduledoc false

  @migrations_path Path.expand("../../apps/novel_persistence/priv/repo/migrations", __DIR__)

  def ensure_schema! do
    expected =
      @migrations_path
      |> Path.join("*.exs")
      |> Path.wildcard()
      |> Enum.map(fn path ->
        path |> Path.basename() |> String.split("_", parts: 2) |> hd() |> String.to_integer()
      end)
      |> Enum.sort()

    %{rows: rows} =
      Ecto.Adapters.SQL.query!(NovelPersistence.Repo, "SELECT version FROM schema_migrations")

    applied = Enum.map(rows, &hd/1) |> Enum.sort()

    unless applied == expected do
      raise "场景不变量要求当前已迁移数据库；请从正常研发或已批准的资源入口完成迁移"
    end

    :ok
  end
end

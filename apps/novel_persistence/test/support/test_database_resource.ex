defmodule NovelPersistence.TestDatabaseResource do
  @moduledoc false

  alias NovelPersistence.{DatabaseResource, Repo}
  alias Exqlite.Sqlite3

  @project_root Path.expand("../../../..", __DIR__)
  @protected_dir Path.join(@project_root, "priv")
  @protected_names MapSet.new([
                     "mozhou_dev.db",
                     "mozhou_stage.db",
                     "ai_novel_studio_dev.db",
                     "ai_novel_studio_stage.db"
                   ])

  # Never prepare a missing schema or permit automatic checkout before test_helper.
  def borrow_development! do
    config = Application.fetch_env!(:novel_persistence, Repo)
    Ecto.Adapters.SQL.Sandbox = Keyword.fetch!(config, :pool)

    path =
      DatabaseResource.existing_path!(Application.fetch_env!(:novel_persistence, :database_path))

    versions =
      Application.app_dir(:novel_persistence, "priv/repo/migrations/*.exs")
      |> Path.wildcard()
      |> Enum.map(fn file ->
        {version, _} = Integer.parse(Path.basename(file))
        version
      end)
      |> Enum.sort()

    unless versions != [] and installed_versions(path) == versions do
      raise ArgumentError,
            "development migrations do not match the checkout; no migration was run"
    end

    Application.put_env(:novel_persistence, Repo, Keyword.put(config, :ownership_mode, :manual))
    Application.put_env(:novel_persistence, :database_role, :development)

    IO.puts(
      "Development SQLite · Sandbox rollback · independent commits require an approved temporary database"
    )
  end

  defp installed_versions(path) do
    {:ok, db} = Sqlite3.open(path, mode: :readonly)

    try do
      {:ok, stmt} = Sqlite3.prepare(db, "SELECT version FROM schema_migrations ORDER BY version")

      try do
        {:ok, rows} = Sqlite3.fetch_all(db, stmt)
        Enum.map(rows, fn [version] -> version end)
      after
        Sqlite3.release(db, stmt)
      end
    after
      Sqlite3.close(db)
    end
  end

  def independent_transactions? do
    Application.fetch_env!(:novel_persistence, :database_role) == :temporary
  end

  def selected_path do
    case System.get_env("NOVEL_DB_PATH") do
      path when is_binary(path) and byte_size(path) > 0 ->
        DatabaseResource.absolute_path!(path)

      _ ->
        raise ArgumentError,
              "NOVEL_DB_PATH must be explicitly set to an approved temporary SQLite file"
    end
  end

  def assert_existing!(path) when is_binary(path) do
    expanded = Path.expand(path)
    basename = Path.basename(expanded)

    cond do
      expanded != selected_path() ->
        raise ArgumentError, "test database path cannot override the selected resource"

      MapSet.member?(@protected_names, basename) or
          String.starts_with?(expanded, @protected_dir <> "/") ->
        raise ArgumentError, "refusing to open protected persistent database in test: #{expanded}"

      not File.regular?(expanded) ->
        raise ArgumentError,
              "unapproved test database resource (missing regular file): #{expanded}"

      Enum.any?(@protected_names, &same_file?(expanded, Path.join(@protected_dir, &1))) ->
        raise ArgumentError, "temporary database aliases a persistent database"

      true ->
        :ok
    end
  end

  defp same_file?(path, protected) do
    with {:ok, %{major_device: device, inode: inode}} when inode != 0 <- File.stat(protected) do
      match?({:ok, %{major_device: ^device, inode: ^inode}}, File.stat(path))
    else
      _ -> false
    end
  end
end

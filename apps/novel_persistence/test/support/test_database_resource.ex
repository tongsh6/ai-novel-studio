defmodule NovelPersistence.TestDatabaseResource do
  @moduledoc false

  # Fail-closed test database admission in pure Elixir: tests only open an
  # explicitly provided existing temporary file and never touch priv/ dev/stage DBs.
  @project_root Path.expand("../../../..", __DIR__)
  @protected_dir Path.join(@project_root, "priv")
  @protected_names MapSet.new(["ai_novel_studio_dev.db", "ai_novel_studio_stage.db"])

  def selected_path do
    case System.get_env("NOVEL_DB_PATH") do
      path when is_binary(path) and byte_size(path) > 0 ->
        Path.expand(path)

      _ ->
        raise ArgumentError,
              "NOVEL_DB_PATH must be explicitly set to an approved temporary SQLite file"
    end
  end

  def assert_existing!(path) when is_binary(path) do
    expanded = Path.expand(path)
    basename = Path.basename(expanded)

    cond do
      MapSet.member?(@protected_names, basename) or
          String.starts_with?(expanded, @protected_dir <> "/") ->
        raise ArgumentError, "refusing to open protected persistent database in test: #{expanded}"

      not File.regular?(expanded) ->
        raise ArgumentError,
              "unapproved test database resource (missing regular file): #{expanded}"

      true ->
        :ok
    end
  end
end

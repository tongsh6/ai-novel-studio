# Standalone test: no Mix application startup, no SQLite connection.
Code.require_file("../apps/novel_persistence/lib/novel_persistence/database_resource.ex", __DIR__)
Code.require_file("../apps/novel_persistence/test/support/test_database_resource.ex", __DIR__)

ExUnit.start()

defmodule DatabaseResourceNoDBTest do
  use ExUnit.Case, async: false
  alias NovelPersistence.DatabaseResource

  # Use ordinary existing source files. No real DB or author data is needed.
  @dev Path.expand("database_resource_no_db_test.exs", __DIR__)
  @stage Path.expand("../mix.exs", __DIR__)

  setup do
    Application.put_env(:novel_persistence, :database_role, :development)
    Application.put_env(:novel_persistence, :database_path, @dev)
    Application.delete_env(:novel_persistence, :database_admission)

    :ok
  end

  test "canonical development path and no-create URI remain bound" do
    cfg = DatabaseResource.bind!([])
    assert cfg[:database_path] == @dev
    assert cfg[:database] == DatabaseResource.connection_uri!(@dev)
    assert DatabaseResource.bind!(cfg) == cfg
  end

  test "development cannot select another persistent database or override via URL" do
    assert_raise ArgumentError, ~r/persistent database path cannot be overridden/, fn ->
      DatabaseResource.bind!(database: @stage)
    end

    assert_raise ArgumentError, ~r/URL cannot override/, fn ->
      DatabaseResource.bind!(url: "sqlite:///tmp/x")
    end
  end

  test "missing resources and caller supplied URI options are rejected" do
    missing =
      Path.join(
        System.tmp_dir!(),
        "novel-absent-" <> Integer.to_string(System.unique_integer([:positive])) <> ".sqlite3"
      )

    refute File.exists?(missing)

    assert_raise ArgumentError, ~r/already exist/, fn ->
      DatabaseResource.existing_path!(missing)
    end

    refute File.exists?(missing)

    for invalid <- [
          nil,
          "",
          ":memory:",
          "relative.db",
          "file:/tmp/x?mode=rwc",
          "/tmp/x?mode=rwc",
          "/tmp/x%3f"
        ] do
      assert_raise ArgumentError, fn -> DatabaseResource.absolute_path!(invalid) end
    end
  end

  test "unconfigured role has no implicit stage fallback" do
    Application.put_env(:novel_persistence, :database_role, :unconfigured)
    assert_raise ArgumentError, ~r/unconfigured/, fn -> DatabaseResource.bind!([]) end
  end

  test "Unix and Windows Unicode/space paths retain physical identity" do
    for {family, input, physical} <- [
          {:unix, "/home/小说 Studio/novel.db", "/home/小说 Studio/novel.db"},
          {:unix, "/Users/作者/Library/Application Support/novel.db",
           "/Users/作者/Library/Application Support/novel.db"},
          {:win32, ~S(C:\Users\作者\AppData\Roaming\Novel Studio\novel.db),
           "C:/Users/作者/AppData/Roaming/Novel Studio/novel.db"},
          {:win32, "D:/Novel Studio/novel.db", "D:/Novel Studio/novel.db"}
        ] do
      uri = DatabaseResource.connection_uri_for_platform!(input, family)
      assert uri == "file:" <> physical <> "?mode=rw"
      assert URI.parse(uri).path == physical
    end
  end

  test "unsupported path forms fail explicitly rather than selecting another DB" do
    for {family, input} <- [
          {:win32, "C:relative.db"},
          {:win32, ~S(\\server\share\novel.db)},
          {:win32, ~S(\\?\C:\novel.db)},
          {:win32, "/home/novel.db"},
          {:win32, "C:/Users/A%20B/novel.db"},
          {:unix, "C:/novel.db"},
          {:unix, "//server/share/novel.db"},
          {:unix, "/home/A#B/novel.db"},
          {:unix, "/home/A?mode=rwc"}
        ] do
      assert_raise ArgumentError, fn ->
        DatabaseResource.connection_uri_for_platform!(input, family)
      end
    end
  end

  test "temporary role without an admission adapter cannot bind a path" do
    Application.put_env(:novel_persistence, :database_role, :temporary)

    assert_raise ArgumentError, ~r/temporary database admission is unconfigured/, fn ->
      DatabaseResource.bind!(database: @dev)
    end
  end

  test "test role cannot open author database by setting NOVEL_DB_PATH" do
    Application.put_env(:novel_persistence, :database_role, :temporary)

    Application.put_env(
      :novel_persistence,
      :database_admission,
      NovelPersistence.TestDatabaseResource
    )

    old_scope = System.get_env("NOVEL_TEST_RUN_DIR")
    old_path = System.get_env("NOVEL_DB_PATH")
    System.delete_env("NOVEL_TEST_RUN_DIR")
    System.put_env("NOVEL_DB_PATH", @dev)

    try do
      assert_raise ArgumentError, ~r/unapproved test database resource/, fn ->
        DatabaseResource.bind!([])
      end
    after
      if old_scope,
        do: System.put_env("NOVEL_TEST_RUN_DIR", old_scope),
        else: System.delete_env("NOVEL_TEST_RUN_DIR")

      if old_path,
        do: System.put_env("NOVEL_DB_PATH", old_path),
        else: System.delete_env("NOVEL_DB_PATH")
    end
  end
end

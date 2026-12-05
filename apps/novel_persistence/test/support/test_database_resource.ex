defmodule NovelPersistence.TestDatabaseResource do
  @moduledoc false

  # Only test configuration selects this adapter. The product release neither
  # compiles it nor depends on a Node executable or an engineering script.
  @resource_script Path.expand("../../../../scripts/lib/database_resource.mjs", __DIR__)

  def selected_path, do: System.get_env("NOVEL_DB_PATH")

  def assert_existing!(path) do
    case System.cmd("node", [@resource_script, "assert-existing", path], stderr_to_stdout: true) do
      {_, 0} ->
        :ok

      {message, _} ->
        raise ArgumentError, "unapproved test database resource: #{String.trim(message)}"
    end
  end
end

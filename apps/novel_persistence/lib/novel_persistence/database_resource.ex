defmodule NovelPersistence.DatabaseResource do
  @moduledoc """
  Bind the existing physical database selected before Repo startup.

  Persistent resources have a fixed configured path. Temporary resources
  require the configured resource admission adapter. Connection policy
  belongs here; engineering allocation and ownership do not.
  """

  @doc "Bind both the physical filesystem path and the no-create SQLite URI."
  def bind!(config) do
    role = Application.get_env(:novel_persistence, :database_role)
    primary = primary_path!(role)
    reject_url!(config)
    path = existing_path!(requested_path(config, primary))
    assert_selection!(role, path, primary)

    config
    |> Keyword.put(:database_path, path)
    |> Keyword.put(:database, connection_uri!(path))
  end

  defp primary_path!(:temporary), do: admission_adapter!().selected_path()

  defp primary_path!(role) when role in [:development, :user],
    do: Application.get_env(:novel_persistence, :database_path)

  defp primary_path!(_),
    do: raise(ArgumentError, "database resource is unconfigured; use dev or the desktop release")

  defp reject_url!(config) do
    if Keyword.get(config, :url) do
      raise ArgumentError, "database URL cannot override the selected SQLite resource"
    end
  end

  # Repo.config() may be passed back into start_link. An already bound URI
  # must agree with its physical path; arbitrary URI options are not accepted.
  defp requested_path(config, primary) do
    candidate = Keyword.get(config, :database)
    bound = Keyword.get(config, :database_path)

    cond do
      is_nil(candidate) -> primary
      is_binary(bound) and candidate == connection_uri!(bound) -> bound
      true -> candidate
    end
  end

  defp assert_selection!(:temporary, path, _primary),
    do: admission_adapter!().assert_existing!(path)

  defp assert_selection!(_role, path, primary) do
    if path != absolute_path!(primary) do
      raise ArgumentError, "persistent database path cannot be overridden"
    end
  end

  defp admission_adapter! do
    case Application.get_env(:novel_persistence, :database_admission) do
      module when is_atom(module) and not is_nil(module) -> module
      _ -> raise ArgumentError, "temporary database admission is unconfigured"
    end
  end

  @doc "Validate a physical absolute path; never interpret caller-supplied SQLite URI options."
  def absolute_path!(path) when is_binary(path) do
    if path == "" or Path.type(path) != :absolute or
         String.contains?(path, ["?", "#", "%", <<0>>]) do
      raise ArgumentError, "database path must be an absolute physical path without URI options"
    end

    # Reject ambiguous physical forms before Path.expand can normalize them
    # into a different resource identity (e.g. a UNC-like double slash).
    {family, _} = :os.type()
    connection_uri_for_platform!(path, family)
    Path.expand(path)
  end

  def absolute_path!(_), do: raise(ArgumentError, "database resource path is required")

  @doc "Reject absent files and symbolic-link database files without touching the filesystem."
  def existing_path!(path) do
    path = absolute_path!(path)

    case File.lstat(path) do
      {:ok, %File.Stat{type: :regular}} -> path
      _ -> raise ArgumentError, "database resource must already exist as a regular file: #{path}"
    end
  end

  @doc "SQLite URI mode=rw opens an existing file only, even after a connection restart."
  def connection_uri!(path) do
    path = absolute_path!(path)
    {family, _} = :os.type()
    connection_uri_for_platform!(path, family)
  end

  @doc """
  Bind a normalized local filesystem path to SQLite without changing its identity.
  Accept Windows drive paths as file:C:/... (not file:///C:/...): Exqlite's
  directory resolver consumes URI.parse(uri).path before opening SQLite.
  Network shares and URI delimiters fail closed because WAL and the current
  Exqlite directory resolver cannot safely treat them as ordinary local paths.
  """
  def connection_uri_for_platform!(path, family) when is_binary(path) do
    physical = local_path!(path, family)

    if String.contains?(physical, ["?", "#", "%", <<0>>]) do
      raise ArgumentError, "database path must be a supported absolute local filesystem path"
    end

    uri = "file:" <> physical <> "?mode=rw"
    assert_uri_identity!(uri, physical)
    uri
  end

  defp local_path!(path, :win32) do
    physical = String.replace(path, "\\", "/")

    if Regex.match?(~r/^[A-Za-z]:\//, physical), do: physical, else: unsupported_path!()
  end

  defp local_path!(path, :unix) do
    if String.starts_with?(path, "/") and not String.starts_with?(path, "//"),
      do: path,
      else: unsupported_path!()
  end

  defp local_path!(_path, _family), do: raise(ArgumentError, "unsupported database platform")

  defp unsupported_path!,
    do: raise(ArgumentError, "database path must be a supported absolute local filesystem path")

  defp assert_uri_identity!(uri, physical) do
    case URI.parse(uri) do
      %URI{path: ^physical, host: nil, query: "mode=rw", fragment: nil} ->
        :ok

      _ ->
        raise ArgumentError, "database path cannot be represented without changing its identity"
    end
  end
end

defmodule NovelWeb.MemoriesController do
  @moduledoc """
  HTTP entry for governed memory inspection and lifecycle actions in the workbench archive panel.

  Memory creation and confirmation go exclusively through the governed adoption workflow;
  this controller exposes read-only inspection (`index`, `show`, `references`) and
  lifecycle governance (`lock`, `unlock`, `deprecate`, `archive`) via `NovelApplication.MemoryManagementService`.
  """

  use Phoenix.Controller, formats: [:json]

  alias NovelApplication.MemoryManagementService

  def index(conn, %{"work_id" => work_id} = params) do
    case MemoryManagementService.list(work_id, Map.delete(params, "work_id")) do
      {:ok, %{items: items, count: count}} ->
        json(conn, %{ok: true, data: items, count: count})

      {:error, reason} ->
        error(conn, reason)
    end
  end

  def show(conn, %{"work_id" => work_id, "id" => id}) do
    case MemoryManagementService.get(work_id, id) do
      {:ok, item} -> json(conn, %{ok: true, data: item})
      {:error, reason} -> error(conn, reason)
    end
  end

  def lock(conn, %{"work_id" => work_id, "id" => id}) do
    action_result(conn, MemoryManagementService.lock(work_id, id))
  end

  def unlock(conn, %{"work_id" => work_id, "id" => id}) do
    action_result(conn, MemoryManagementService.unlock(work_id, id))
  end

  def deprecate(conn, %{"work_id" => work_id, "id" => id}) do
    action_result(conn, MemoryManagementService.deprecate(work_id, id))
  end

  def archive(conn, %{"work_id" => work_id, "id" => id}) do
    action_result(conn, MemoryManagementService.archive(work_id, id))
  end

  def references(conn, %{"work_id" => work_id, "id" => id}) do
    case MemoryManagementService.references(work_id, id) do
      {:ok, records} -> json(conn, %{ok: true, data: records, count: length(records)})
      {:error, reason} -> error(conn, reason)
    end
  end

  defp action_result(conn, {:ok, item}), do: json(conn, %{ok: true, data: item})
  defp action_result(conn, {:error, reason}), do: error(conn, reason)

  defp error(conn, :work_not_found) do
    conn
    |> put_status(:not_found)
    |> json(%{ok: false, error: "work_not_found"})
  end

  defp error(conn, :not_found) do
    conn
    |> put_status(:not_found)
    |> json(%{ok: false, error: "memory_not_found"})
  end

  defp error(conn, %Ecto.Changeset{} = changeset) do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{ok: false, error: "validation_failed", errors: changeset_errors(changeset)})
  end

  defp changeset_errors(%Ecto.Changeset{} = changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
      Enum.reduce(opts, msg, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
  end
end

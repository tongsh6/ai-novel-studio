defmodule NovelPersistence.WorkSessionRepo do
  @moduledoc "作品内会话与展示消息流查询边界。"

  import Ecto.Query

  alias NovelFoundation.Enums.StructureStatus
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Interaction, WorkSession}

  @default_page_limit 30
  @archived_status StructureStatus.archived()

  @spec create(map()) :: {:ok, WorkSession.t()} | {:error, Ecto.Changeset.t()}
  def create(attrs) when is_map(attrs) do
    %WorkSession{} |> WorkSession.changeset(attrs) |> Repo.insert()
  end

  @spec create_active(map()) :: {:ok, WorkSession.t()} | {:error, term()}
  def create_active(attrs) when is_map(attrs) do
    work_id = attrs[:work_id] || attrs["work_id"]
    now = DateTime.utc_now()

    Repo.transaction(fn ->
      from(s in WorkSession, where: s.work_id == ^work_id and s.status == "ACTIVE")
      |> Repo.update_all(set: [status: "EXITED", updated_at: now])

      merged =
        attrs
        |> Map.put(:status, "ACTIVE")
        |> Map.put(:last_opened_at, now)

      case create(merged) do
        {:ok, session} -> session
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  @spec ensure_active_for_work(String.t()) :: {:ok, WorkSession.t()} | {:error, term()}
  def ensure_active_for_work(work_id) when is_binary(work_id) do
    case WorkSession
         |> where([s], s.work_id == ^work_id and s.status == "ACTIVE")
         |> order_by([s], desc: s.last_opened_at, desc: s.updated_at, desc: s.inserted_at)
         |> limit(1)
         |> Repo.one() do
      %WorkSession{} = session -> {:ok, session}
      nil -> create_active(%{work_id: work_id, title: "默认会话"})
    end
  end

  @spec activate(String.t(), String.t()) ::
          {:ok, WorkSession.t()}
          | {:error, :session_not_found | :cannot_activate_archived_session | term()}
  def activate(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    case get_by_work(work_id, session_id) do
      nil ->
        {:error, :session_not_found}

      %WorkSession{status: @archived_status} ->
        {:error, :cannot_activate_archived_session}

      %WorkSession{} = session ->
        now = DateTime.utc_now()

        Repo.transaction(fn ->
          from(s in WorkSession, where: s.work_id == ^work_id and s.status == "ACTIVE")
          |> Repo.update_all(set: [status: "EXITED", updated_at: now])

          {:ok, updated} =
            session
            |> Ecto.Changeset.change(status: "ACTIVE", last_opened_at: now, updated_at: now)
            |> Repo.update()

          updated
        end)
    end
  end

  @spec list_by_work(String.t(), keyword()) :: [WorkSession.t()]
  def list_by_work(work_id, opts \\ []) when is_binary(work_id) do
    include_archived? = Keyword.get(opts, :include_archived, false)

    query =
      WorkSession
      |> where([s], s.work_id == ^work_id)
      |> order_by([s], desc: s.last_opened_at, desc: s.updated_at, desc: s.inserted_at)

    query =
      if include_archived?, do: query, else: where(query, [s], s.status != ^@archived_status)

    Repo.all(query)
  end

  @spec get_by_work(String.t(), String.t()) :: WorkSession.t() | nil
  def get_by_work(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    with {:ok, w_uuid} <- Ecto.UUID.cast(work_id),
         {:ok, s_uuid} <- Ecto.UUID.cast(session_id) do
      Repo.one(from(s in WorkSession, where: s.work_id == ^w_uuid and s.id == ^s_uuid))
    else
      _ -> nil
    end
  end

  @spec search(String.t(), String.t()) :: [WorkSession.t()]
  def search(work_id, query) when is_binary(work_id) and is_binary(query) do
    needle = query |> String.trim() |> String.downcase()

    if needle == "" do
      list_by_work(work_id)
    else
      work_id
      |> list_by_work(include_archived: true)
      |> Enum.filter(fn session ->
        contains_text?(session.title, needle) or
          contains_text?(session.summary, needle) or
          session.id |> transcript() |> Enum.any?(&contains_text?(interaction_text(&1), needle))
      end)
    end
  end

  @spec search_hits(String.t(), String.t(), keyword()) :: [map()]
  def search_hits(work_id, query, opts \\ []) when is_binary(work_id) and is_binary(query) do
    needle = query |> String.trim() |> String.downcase()
    limit = opts |> Keyword.get(:limit, 50) |> min(50) |> max(1)

    if needle == "" do
      []
    else
      sessions = work_id |> list_by_work(include_archived: true) |> Map.new(&{&1.id, &1.title})

      Interaction
      |> where([i], i.workspace_id == ^work_id and i.role in ["user", "assistant"])
      |> order_by([i], desc: i.updated_at, desc: i.inserted_at, desc: i.id)
      |> Repo.all()
      |> Enum.flat_map(fn row ->
        text = interaction_text(row)

        case :binary.match(String.downcase(text), needle) do
          {offset, _len} ->
            start = max(offset - 40, 0)

            [
              %{
                session_id: row.session_id,
                session_title: Map.get(sessions, row.session_id, ""),
                turn_id: row.turn_id,
                role: row.role,
                snippet: text |> String.slice(start, 120) |> String.trim(),
                inserted_at: row.inserted_at
              }
            ]

          :nomatch ->
            []
        end
      end)
      |> Enum.take(limit)
    end
  end

  @spec transcript(String.t()) :: [Interaction.t()]
  def transcript(session_id) when is_binary(session_id) do
    Interaction
    |> where([i], i.session_id == ^session_id)
    |> order_by([i], asc: i.inserted_at, asc: i.id)
    |> Repo.all()
  end

  @spec transcript_page(String.t(), keyword()) ::
          {:ok, map()} | {:error, :cursor_not_found | :turn_not_found}
  def transcript_page(session_id, opts \\ []) when is_binary(session_id) do
    limit = parse_limit(Keyword.get(opts, :limit, @default_page_limit))
    before_id = Keyword.get(opts, :before_id)
    around_turn_id = Keyword.get(opts, :around_turn_id)
    all = transcript(session_id)

    cond do
      is_binary(around_turn_id) and around_turn_id != "" ->
        case Enum.find_index(all, &(&1.turn_id == around_turn_id)) do
          nil ->
            {:error, :turn_not_found}

          idx ->
            start_idx = max(idx - div(limit, 2), 0)
            slice = Enum.slice(all, start_idx, limit)
            {:ok, page_meta(slice, start_idx > 0, start_idx + length(slice) < length(all))}
        end

      is_binary(before_id) and before_id != "" ->
        case Enum.find_index(all, &(&1.id == before_id)) do
          nil ->
            {:error, :cursor_not_found}

          idx ->
            start_idx = max(idx - limit, 0)
            slice = Enum.slice(all, start_idx, idx - start_idx)
            {:ok, page_meta(slice, start_idx > 0, idx < length(all))}
        end

      true ->
        total = length(all)
        start_idx = max(total - limit, 0)
        slice = Enum.slice(all, start_idx, limit)
        {:ok, page_meta(slice, start_idx > 0, false)}
    end
  end

  @spec adoption_state(String.t(), String.t()) :: map()
  def adoption_state(work_id, session_id) do
    Interaction
    |> where(
      [i],
      i.workspace_id == ^work_id and i.session_id == ^session_id and i.role == "assistant"
    )
    |> order_by([i], desc: i.updated_at, desc: i.inserted_at, desc: i.id)
    |> Repo.all()
    |> build_adoption_projection()
  end

  @spec adoption_inbox(String.t()) :: map()
  def adoption_inbox(work_id) do
    Interaction
    |> where([i], i.workspace_id == ^work_id and i.role == "assistant")
    |> order_by([i], desc: i.updated_at, desc: i.inserted_at, desc: i.id)
    |> Repo.all()
    |> build_adoption_projection()
  end

  @spec turn_result(String.t(), String.t()) :: map() | nil
  def turn_result(work_id, turn_id) when is_binary(work_id) and is_binary(turn_id) do
    Interaction
    |> where([i], i.workspace_id == ^work_id and i.turn_id == ^turn_id and i.role == "assistant")
    |> order_by([i], desc: i.inserted_at, desc: i.id)
    |> limit(1)
    |> Repo.one()
    |> case do
      %Interaction{content: %{"turn_result" => %{} = tr}} -> tr
      _ -> nil
    end
  end

  @spec touch(WorkSession.t()) :: {:ok, WorkSession.t()} | {:error, Ecto.Changeset.t()}
  def touch(%WorkSession{} = session) do
    now = DateTime.utc_now()
    session |> Ecto.Changeset.change(last_opened_at: now, updated_at: now) |> Repo.update()
  end

  @spec archive(WorkSession.t()) :: {:ok, WorkSession.t()} | {:error, Ecto.Changeset.t()}
  def archive(%WorkSession{} = session) do
    session |> Ecto.Changeset.change(status: @archived_status) |> Repo.update()
  end

  defp build_adoption_projection(rows) do
    resolved = adoption_entries(rows, "resolved")
    resolved_ids = MapSet.new(resolved, & &1["artifact_id"])

    pending =
      rows
      |> adoption_entries("pending")
      |> Enum.reject(&MapSet.member?(resolved_ids, &1["artifact_id"]))

    source_turns = MapSet.new(pending, & &1["source_turn_ref"])

    %{
      pending_adoptions: pending,
      resolved_adoptions: resolved,
      pending_adoption_turn_results:
        rows
        |> Enum.map(&get_in(&1.content || %{}, ["turn_result"]))
        |> Enum.filter(&(is_map(&1) and MapSet.member?(source_turns, &1["turn_id"])))
        |> Enum.uniq_by(& &1["turn_id"])
    }
  end

  defp adoption_entries(rows, key) do
    rows
    |> Enum.flat_map(fn row ->
      case get_in(row.content || %{}, ["turn_result"]) do
        %{} = result ->
          result
          |> get_in(["adoption_state", key])
          |> List.wrap()
          |> Enum.map(fn entry ->
            entry
            |> Map.put(
              "source_turn_ref",
              entry["source_turn_ref"] || result["turn_id"] || row.turn_id
            )
            |> Map.put("source_session_id", row.session_id)
          end)

        _ ->
          []
      end
    end)
    |> Enum.uniq_by(& &1["artifact_id"])
  end

  defp interaction_text(%Interaction{content: %{"text" => text}}) when is_binary(text), do: text
  defp interaction_text(_), do: ""

  defp contains_text?(nil, _needle), do: false

  defp contains_text?(text, needle) when is_binary(text),
    do: String.contains?(String.downcase(text), needle)

  defp page_meta(entries, has_more_before?, has_more_after?) do
    first_id =
      case entries do
        [first | _] -> first.id
        [] -> nil
      end

    %{
      entries: entries,
      has_more_before: has_more_before?,
      has_more_after: has_more_after?,
      before_id: first_id
    }
  end

  defp parse_limit(v) when is_integer(v) and v > 0, do: min(v, 200)

  defp parse_limit(v) when is_binary(v) do
    case Integer.parse(v) do
      {n, ""} when n > 0 -> min(n, 200)
      _ -> @default_page_limit
    end
  end

  defp parse_limit(_), do: @default_page_limit
end

defmodule NovelPersistence.WorkSessionRepo do
  @moduledoc "作品内会话与展示消息流查询边界。"

  import Ecto.Query

  alias NovelFoundation.Enums.StructureStatus

  alias NovelPersistence.{
    AdoptionRepository,
    AuthoringSessionLog,
    Repo,
    WorkArchiveRepo,
    WorkDecisionTranscript
  }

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
    Repo.one(WorkSession.scoped(work_id, session_id))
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

      rows =
        Interaction
        |> where([i], i.workspace_id == ^work_id and i.role in ["user", "assistant"])
        |> order_by([i], desc: i.updated_at, desc: i.inserted_at, desc: i.id)
        |> Repo.all()

      if Keyword.get(opts, :kind) == :delivery do
        rows
        |> Stream.flat_map(&delivery_hits(&1, sessions, needle))
        |> Stream.uniq_by(& &1.artifact_ref)
        |> Stream.drop(max(0, Keyword.get(opts, :offset, 0)))
        |> Enum.take(limit)
      else
        rows
        |> Stream.flat_map(fn row ->
          if snippet = matching_snippet(interaction_text(row), needle) do
            [Map.put(hit_source(row, sessions), :snippet, snippet)]
          else
            []
          end
        end)
        |> Enum.take(limit)
      end
    end
  end

  # 检索只定位历史原件，不公开整份库存、当前执行资格或完整原文。
  defp delivery_hits(%Interaction{role: "assistant"} = row, sessions, needle) do
    state = get_in(row.content, ["turn_result", "adoption_state"]) || %{}

    for entry <- (state["resolved"] || []) ++ (state["pending"] || []),
        id when is_binary(id) <- [entry["artifact_id"]],
        snippet <- [delivery_snippet(entry, needle)],
        is_binary(snippet) do
      Map.merge(hit_source(row, sessions), %{
        artifact_ref: "artifact:" <> id,
        artifact_type: entry["artifact_type"],
        title: entry["title"],
        snippet: snippet
      })
    end
  end

  defp delivery_hits(_, _, _), do: []

  defp delivery_snippet(entry, needle) do
    [entry["title"] | searchable_strings(entry["payload"])]
    |> Enum.find_value(&matching_snippet(&1, needle))
  end

  defp searchable_strings(value) when is_binary(value), do: [value]

  defp searchable_strings(value) when is_list(value),
    do: Enum.flat_map(value, &searchable_strings/1)

  defp searchable_strings(value) when is_map(value),
    do: value |> Map.values() |> Enum.flat_map(&searchable_strings/1)

  defp searchable_strings(_), do: []

  defp matching_snippet(text, needle) when is_binary(text) do
    case :binary.match(String.downcase(text), needle) do
      {offset, _len} ->
        start = max(String.length(binary_part(String.downcase(text), 0, offset)) - 40, 0)
        text |> String.slice(start, 120) |> String.trim()

      :nomatch ->
        nil
    end
  end

  defp matching_snippet(_, _), do: nil

  defp hit_source(row, sessions) do
    %{
      session_id: row.session_id,
      session_title: Map.get(sessions, row.session_id, ""),
      turn_id: row.turn_id,
      role: row.role,
      inserted_at: row.inserted_at
    }
  end

  @spec transcript(String.t()) :: [Interaction.t()]
  def transcript(session_id) when is_binary(session_id) do
    Interaction
    |> where([i], i.session_id == ^session_id and i.role in ["user", "assistant"])
    |> order_by([i], asc: i.inserted_at, asc: i.id)
    |> Repo.all()
    |> WorkDecisionTranscript.visible()
  end

  @spec transcript_page(String.t(), keyword()) ::
          {:ok, map()} | {:error, :cursor_not_found | :turn_not_found}
  def transcript_page(session_id, opts \\ []) when is_binary(session_id),
    do: paginate_transcript(transcript(session_id), opts)

  defp paginate_transcript(all, opts) do
    limit = parse_limit(Keyword.get(opts, :limit, @default_page_limit))
    before_id = Keyword.get(opts, :before_id)
    around_turn_id = Keyword.get(opts, :around_turn_id)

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

  @doc "中断后只接最后一段的实际原话和未答项。原始来源与当前资格按同一快照核定。"
  def question_wait(work, session, run_id) do
    Repo.transaction(fn ->
      with %WorkSession{status: "ACTIVE"} <- get_by_work(work, session),
           %{run_id: ^run_id} = segment <-
             AuthoringSessionLog.last_creative_segment(work, session),
           %{} = wait <- waiting(work, segment, transcript(session), nil) do
        wait
      else
        _ -> Repo.rollback(:question_changed)
      end
    end)
  end

  defp waiting(work, segment, rows, inbox) do
    with %{
           header: %{
             "question_wait" => %{"goal_source_ref" => "author_input:" <> goal_id} = checkpoint
           }
         } <- segment,
         %{content: %{"text" => text} = goal} <-
           Enum.find(rows, &(&1.role == "user" and &1.turn_id == goal_id)) do
      ids = checkpoint["open_refs"]

      offered =
        for row <- rows,
            %{"author_question" => question} <- [row.content["turn_result"]],
            question["run_id"] == segment.run_id,
            question["question_ref"] in ids,
            into: %{},
            do: {question["question_ref"], question}

      if map_size(offered) == length(ids) do
        questions = Enum.map(ids, &Map.fetch!(offered, &1))

        changed =
          Enum.any?(
            questions,
            &(!AdoptionRepository.current_question?(work, &1, inbox))
          )

        %{
          segment: segment,
          goal_text: text,
          submission: goal["submission"],
          questions: questions,
          changed: changed,
          checkpoint: checkpoint
        }
      end
    else
      _ -> nil
    end
  end

  @doc "Read the visible discussion page and its adoption facts in one SQLite read transaction."
  def session_view(work_id, session_id, opts) do
    Repo.transaction(fn ->
      with %WorkSession{} = session <-
             get_by_work(work_id, session_id) || {:error, :session_not_found},
           all = transcript(session.id),
           {:ok, page} <- paginate_transcript(all, opts),
           {:ok, overview} <- WorkArchiveRepo.creation_overview(work_id) do
        segment =
          if session.status == "ACTIVE",
            do: AuthoringSessionLog.last_creative_segment(work_id, session.id)

        # 中断后另开目标时，旧问题仍留在原文里，不能重新进入当前题单。
        questions =
          for %{run_id: run} <- [segment],
              row <- all,
              %{"author_question" => %{"status" => "open", "run_id" => ^run}} = result <-
                [row.content["turn_result"]],
              do: result

        inbox = AdoptionRepository.inbox(work_id)
        wait = waiting(work_id, segment, all, inbox)

        %{
          session: session,
          page: page,
          question_wait: wait,
          open_question_results: questions,
          work_overview: overview,
          inbox: %{deliveries: session_deliveries(inbox.deliveries, session.id, all)}
        }
      else
        {:error, reason} -> Repo.rollback(reason)
      end
    end)
  end

  # 只供应本会话的真实交付及实际引用的原件，不返回全书未处置稿件库存。
  defp session_deliveries(entries, session_id, rows) do
    refs =
      rows
      |> Enum.flat_map(fn row ->
        content = row.content
        question = get_in(content, ["turn_result", "author_question"]) || %{}
        submission = content["submission"] || %{}
        decisions = content["committed_candidate_effects"] || %{}

        (question["material_refs"] || []) ++
          [
            get_in(submission, ["material", "candidate_ref"]),
            get_in(submission, ["source", "candidate_ref"])
          ] ++ Enum.map(Map.keys(decisions), &("artifact:" <> &1))
      end)
      |> Enum.filter(&is_binary/1)
      |> MapSet.new()

    selected =
      Enum.reduce(entries, refs, fn entry, acc ->
        if entry["source_session_id"] == session_id,
          do: MapSet.put(acc, "artifact:" <> entry["artifact_id"]),
          else: acc
      end)

    # 阅读原件的实际版本来路也要可读；只沿已记录的来源关系扩展。
    selected = delivery_sources(entries, selected)
    Enum.filter(entries, &MapSet.member?(selected, "artifact:" <> &1["artifact_id"]))
  end

  defp delivery_sources(entries, refs) do
    expanded =
      Enum.reduce(entries, refs, fn entry, acc ->
        if MapSet.member?(refs, "artifact:" <> entry["artifact_id"]) do
          links =
            [entry["draft_origin"]] ++
              Enum.map(~w(revision_source discussion_source comparison_source), fn kind ->
                get_in(entry, [kind, "artifact_ref"])
              end)

          Enum.reduce(Enum.filter(links, &is_binary/1), acc, &MapSet.put(&2, &1))
        else
          acc
        end
      end)

    if MapSet.equal?(refs, expanded), do: refs, else: delivery_sources(entries, expanded)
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

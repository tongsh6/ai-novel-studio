defmodule NovelApplication.WorkSessionService do
  @moduledoc """
  作品内会话管理与展示消息流恢复用例层。
  """

  alias NovelApplication.WorkService
  alias NovelPersistence.WorkSessionRepo

  @default_limit 30

  @spec ensure_active(String.t()) :: {:ok, map()} | {:error, term()}
  def ensure_active(work_id) when is_binary(work_id) do
    case WorkService.get(work_id) do
      nil -> {:error, :work_not_found}
      _work -> WorkSessionRepo.ensure_active_for_work(work_id)
    end
  end

  @spec resume(String.t()) :: {:ok, map()} | {:error, term()}
  def resume(work_id) when is_binary(work_id) do
    with %{} = work <- WorkService.get(work_id) || {:error, :work_not_found},
         {:ok, active} <- WorkSessionRepo.ensure_active_for_work(work_id),
         {:ok, page} <- WorkSessionRepo.transcript_page(active.id, limit: @default_limit) do
      sessions = WorkSessionRepo.list_by_work(work_id)
      session_adoptions = WorkSessionRepo.adoption_state(work_id, active.id)
      inbox = WorkSessionRepo.adoption_inbox(work_id)
      entries = Enum.map(page.entries, &serialize_entry/1)

      {:ok,
       %{
         work: work,
         active_session: active,
         sessions: sessions,
         transcript: entries,
         transcript_page: page_dto(page, @default_limit, nil),
         pending_adoptions: session_adoptions.pending_adoptions,
         pending_adoption_turn_results: session_adoptions.pending_adoption_turn_results,
         open_author_question_turn_results: open_author_questions(entries),
         resolved_adoptions: session_adoptions.resolved_adoptions,
         inbox_pending_adoptions: inbox.pending_adoptions,
         inbox_pending_adoption_turn_results: inbox.pending_adoption_turn_results,
         inbox_resolved_adoptions: inbox.resolved_adoptions,
         resume_trace_refs: []
       }}
    end
  end

  @spec show(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def show(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    with %{} = work <- WorkService.get(work_id) || {:error, :work_not_found},
         %{} = session <-
           WorkSessionRepo.get_by_work(work_id, session_id) || {:error, :session_not_found},
         {:ok, page} <- WorkSessionRepo.transcript_page(session.id, limit: @default_limit) do
      session_adoptions = WorkSessionRepo.adoption_state(work_id, session.id)
      inbox = WorkSessionRepo.adoption_inbox(work_id)
      entries = Enum.map(page.entries, &serialize_entry/1)

      {:ok,
       %{
         work: work,
         session: session,
         read_only: session.status != "ACTIVE",
         transcript: entries,
         transcript_page: page_dto(page, @default_limit, nil),
         pending_adoptions: session_adoptions.pending_adoptions,
         pending_adoption_turn_results: session_adoptions.pending_adoption_turn_results,
         open_author_question_turn_results: open_author_questions(entries),
         resolved_adoptions: session_adoptions.resolved_adoptions,
         inbox_pending_adoptions: inbox.pending_adoptions,
         inbox_pending_adoption_turn_results: inbox.pending_adoption_turn_results,
         inbox_resolved_adoptions: inbox.resolved_adoptions,
         resume_trace_refs: []
       }}
    end
  end

  @spec transcript_page(String.t(), String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def transcript_page(work_id, session_id, opts \\ [])
      when is_binary(work_id) and is_binary(session_id) do
    with %{} = work <- WorkService.get(work_id) || {:error, :work_not_found},
         %{} = session <-
           WorkSessionRepo.get_by_work(work_id, session_id) || {:error, :session_not_found},
         {:ok, page} <- WorkSessionRepo.transcript_page(session.id, opts) do
      entries = Enum.map(page.entries, &serialize_entry/1)
      limit = parse_limit(Keyword.get(opts, :limit, @default_limit))

      {:ok,
       %{
         work: work,
         session: session,
         read_only: session.status != "ACTIVE",
         transcript: entries,
         transcript_page: page_dto(page, limit, Keyword.get(opts, :around_turn_id))
       }}
    end
  end

  @spec create(String.t(), map()) :: {:ok, map()} | {:error, term()}
  def create(work_id, attrs \\ %{}) when is_binary(work_id) and is_map(attrs) do
    case WorkService.get(work_id) do
      nil ->
        {:error, :work_not_found}

      _work ->
        title =
          case Map.get(attrs, "title") || Map.get(attrs, :title) do
            t when is_binary(t) and t != "" -> String.trim(t)
            _ -> "新会话"
          end

        WorkSessionRepo.create_active(%{
          work_id: work_id,
          title: title,
          summary: Map.get(attrs, "summary") || Map.get(attrs, :summary),
          source_session_ref:
            Map.get(attrs, "source_session_ref") || Map.get(attrs, :source_session_ref),
          source_turn_ref: Map.get(attrs, "source_turn_ref") || Map.get(attrs, :source_turn_ref)
        })
    end
  end

  @spec archive(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def archive(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    with %{} <- WorkService.get(work_id) || {:error, :work_not_found},
         %{} = session <-
           WorkSessionRepo.get_by_work(work_id, session_id) || {:error, :session_not_found} do
      if session.status == "ACTIVE" do
        {:error, :cannot_archive_active_session}
      else
        WorkSessionRepo.archive(session)
      end
    end
  end

  @spec search(String.t(), String.t()) :: [map()]
  def search(work_id, query \\ "") when is_binary(work_id),
    do: WorkSessionRepo.search(work_id, query || "")

  @spec search_hits(String.t(), String.t(), keyword()) :: [map()]
  def search_hits(work_id, query, opts \\ []) when is_binary(work_id),
    do: WorkSessionRepo.search_hits(work_id, query || "", opts)

  @spec restore_channel_turn_results(String.t(), String.t()) :: [map()]
  def restore_channel_turn_results(work_id, session_id)
      when is_binary(work_id) and is_binary(session_id) do
    session_id
    |> WorkSessionRepo.transcript()
    |> Enum.flat_map(fn row ->
      case get_in(row.content || %{}, ["turn_result"]) do
        %{} = tr -> [tr]
        _ -> []
      end
    end)
  end

  defp serialize_entry(row) do
    content = row.content || %{}
    tr = Map.get(content, "turn_result")

    %{
      id: row.id,
      session_id: row.session_id,
      turn_id: row.turn_id,
      role: row.role,
      text: Map.get(content, "text") || get_in(tr || %{}, ["assistant_message", "text"]) || "",
      candidate_selection: Map.get(content, "candidate_selection"),
      agent_run_id: Map.get(content, "agent_run_id"),
      submission_id: Map.get(content, "submission_id"),
      turn_result: tr,
      inserted_at: row.inserted_at
    }
  end

  defp open_author_questions(entries) do
    entries
    |> Enum.flat_map(fn entry ->
      case entry.turn_result do
        %{"author_question" => %{"status" => "open"}} = tr -> [tr]
        _ -> []
      end
    end)
  end

  defp page_dto(page, limit, around_turn_id) do
    after_id =
      case List.last(page.entries) do
        nil -> nil
        last -> last.id
      end

    %{
      limit: limit,
      returned_count: length(page.entries),
      has_more_before: page.has_more_before,
      has_more_after: Map.get(page, :has_more_after, false),
      around_turn_id: around_turn_id,
      before_id: page.before_id,
      after_id: after_id
    }
  end

  defp parse_limit(v) when is_integer(v) and v > 0, do: min(v, 200)

  defp parse_limit(v) when is_binary(v) do
    case Integer.parse(v) do
      {n, ""} when n > 0 -> min(n, 200)
      _ -> @default_limit
    end
  end

  defp parse_limit(_), do: @default_limit
end

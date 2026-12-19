defmodule NovelApplication.WorkSessionService do
  @moduledoc """
  作品内会话管理与展示消息流恢复用例层。
  """

  alias NovelApplication.WorkService
  alias NovelDomain.AuthorActionInput
  alias NovelPersistence.WorkSessionRepo

  @default_limit 30

  @spec ensure_active(String.t()) :: {:ok, map()} | {:error, term()}
  def ensure_active(work_id) when is_binary(work_id) do
    case WorkService.get(work_id) do
      nil -> {:error, :work_not_found}
      _work -> WorkSessionRepo.ensure_active_for_work(work_id)
    end
  end

  @doc "Read a session identity within its work, without loading discussion history."
  def get(work_id, session_id), do: WorkSessionRepo.get_by_work(work_id, session_id)

  @spec show(String.t(), String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def show(work_id, session_id, opts \\ []) when is_binary(work_id) and is_binary(session_id) do
    with %{} <- WorkService.get(work_id) || {:error, :work_not_found},
         {:ok,
          %{
            session: session,
            page: page,
            inbox: inbox,
            work_overview: overview,
            question_wait: wait,
            open_question_results: questions
          }} <-
           WorkSessionRepo.session_view(work_id, session_id, opts) do
      entries = Enum.map(page.entries, &serialize_entry/1)

      {:ok,
       %{
         work_id: work_id,
         session: session,
         read_only: session.status != "ACTIVE",
         transcript: entries,
         transcript_page:
           page_dto(
             page,
             parse_limit(Keyword.get(opts, :limit)),
             Keyword.get(opts, :around_turn_id)
           ),
         work_overview: overview,
         question_wait: NovelApplication.QuestionWait.offer(wait),
         open_author_question_turn_results: questions,
         deliveries: present_deliveries(inbox)
       }}
    end
  end

  # 在实际交付的卷稿上对照上一版（含已提交手改）和最初交付。只给界面变化处，不改原件。
  defp present_deliveries(inbox) do
    prior =
      inbox.deliveries
      |> Enum.reject(&AuthorActionInput.pending_delivery?/1)
      |> Map.new(&{"artifact:" <> &1["artifact_id"], &1})

    Enum.map(inbox.deliveries, fn entry ->
      presented =
        if AuthorActionInput.pending_delivery?(entry) do
          present_pending_entry(entry, prior)
        else
          entry
        end

      presented
      |> Map.put("pending", AuthorActionInput.pending_delivery?(presented))
      |> Map.put("outcome", delivery_outcome(presented["delivery_status"]))
      |> Map.delete("delivery_status")
      |> Map.put("available_actions", [])
      |> Map.delete("eligible_effects")
    end)
  end

  defp delivery_outcome("ACCEPTED"), do: "accepted"
  defp delivery_outcome("EDITED_ACCEPTED"), do: "edited_accepted"
  defp delivery_outcome("DISCARDED"), do: "discarded"
  defp delivery_outcome("SUPERSEDED"), do: "superseded"
  defp delivery_outcome("INVALIDATED"), do: "invalidated"
  defp delivery_outcome("ARCHIVED"), do: "archived"
  defp delivery_outcome(_), do: nil

  defp present_pending_entry(entry, prior) do
    with %{
           "artifact_type" => "outline",
           "draft_origin" => root,
           "revision_source" => %{"artifact_ref" => ref}
         } <- entry,
         %{"chapters" => first} <-
           NovelDomain.OutlineProposal.volume_plan(get_in(prior, [root, "payload"])),
         %{"chapters" => previous} <-
           get_in(prior, [ref, "edited_volume_plan"]) ||
             NovelDomain.OutlineProposal.volume_plan(get_in(prior, [ref, "payload"])),
         %{"chapters" => current} <- NovelDomain.OutlineProposal.volume_plan(entry["payload"]) do
      changes =
        for {{a, b, c}, i} <- Enum.with_index(Enum.zip([first, previous, current])),
            a != c or b != c,
            into: %{},
            do: {Integer.to_string(i), marked_text(a, b, c)}

      Map.put(entry, "volume_changes", changes)
    else
      _ -> entry
    end
  end

  defp marked_text(first, previous, current) do
    Enum.zip(insertions(first, current), insertions(previous, current))
    |> Enum.map(fn
      {_, {:ins, c}} -> {"current", c}
      {{:ins, c}, _} -> {"prior", c}
      {_, {_, c}} -> {"same", c}
    end)
    |> Enum.chunk_by(&elem(&1, 0))
    |> Enum.map(fn [{kind, _} | _] = group -> [kind, Enum.map_join(group, &elem(&1, 1))] end)
  end

  defp insertions(source, current) do
    for {kind, text} <- String.myers_difference(source, current),
        kind != :del,
        grapheme <- String.graphemes(text),
        do: {kind, grapheme}
  end

  @spec transcript_page(String.t(), String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def transcript_page(work_id, session_id, opts \\ [])
      when is_binary(work_id) and is_binary(session_id) do
    with %{} <- WorkService.get(work_id) || {:error, :work_not_found},
         %{} = session <-
           WorkSessionRepo.get_by_work(work_id, session_id) || {:error, :session_not_found},
         {:ok, page} <- WorkSessionRepo.transcript_page(session.id, opts) do
      entries = Enum.map(page.entries, &serialize_entry/1)
      limit = parse_limit(Keyword.get(opts, :limit, @default_limit))

      {:ok,
       %{
         work_id: work_id,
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
      author_adoption_intent: adoption_intent(content),
      candidate_selection: Map.get(content, "candidate_selection"),
      agent_run_id: Map.get(content, "agent_run_id"),
      submission_id: Map.get(content, "submission_id"),
      turn_result: tr,
      inserted_at: row.inserted_at
    }
  end

  # Project the same committed source used by the author-submission gate.
  # It is neither a fresh author instruction nor a new candidate.
  defp adoption_intent(%{
         "submission" => %{"kind" => "adoption_reconsideration", "source" => source}
       })
       when is_map(source),
       do: Map.take(source, ~w(candidate_ref source_turn_ref action_id action_type author_edit))

  defp adoption_intent(_), do: nil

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

defmodule NovelApplication.WorkSessionService do
  @moduledoc """
  作品内会话管理与展示消息流恢复用例层。
  """

  alias NovelApplication.WorkService
  alias NovelDomain.AuthorActionInput
  alias NovelPersistence.WorkSessionRepo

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
            deliveries: deliveries,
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
         transcript_page: page_dto(page, Keyword.get(opts, :around_turn_id)),
         work_overview: overview,
         question_wait: NovelApplication.QuestionWait.offer(wait),
         open_author_question_turn_results: Enum.map(questions, &present_turn_result/1),
         deliveries: present_deliveries(work_id, deliveries)
       }}
    end
  end

  # 在实际交付的卷稿上对照上一版（含已提交手改）和最初交付。只给界面变化处，不改原件。
  defp present_deliveries(work, deliveries) do
    prior =
      deliveries
      |> Map.new(&{"artifact:" <> &1["artifact_id"], &1})

    Enum.map(deliveries, fn entry ->
      presented =
        if AuthorActionInput.pending_delivery?(entry) do
          present_pending_entry(work, entry, prior)
        else
          entry
        end

      presented
      |> Map.delete("eligible_effects")
    end)
  end

  defp present_pending_entry(work, entry, prior) do
    with %{
           "artifact_type" => "outline",
           "draft_origin" => root,
           "revision_source" => %{"artifact_ref" => ref}
         } <- entry,
         %{"chapters" => first} <-
           NovelDomain.OutlineProposal.volume_plan(get_in(prior, [root, "payload"])),
         %{"chapters" => previous} <-
           volume_parent(work, prior[ref], entry["payload"]["revision_of"]),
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

  # 对照修订时实际选中的底稿。编辑器后来保存的另一版不能改变历史差异。
  defp volume_parent(work, %{} = parent, %{
         "base_hash" => key,
         "edit_source" => %{"session_id" => session}
       }) do
    case NovelPersistence.AdoptionRepository.structured_version_choices(work, [session], parent)[
           key
         ] do
      %{edit: %{"volume_plan" => plan}} -> plan
      _ -> nil
    end
  end

  defp volume_parent(_, %{"payload" => payload}, %{"edit_source" => %{"kind" => "original"}}),
    do: NovelDomain.OutlineProposal.volume_plan(payload)

  defp volume_parent(_, _, _), do: nil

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

      {:ok,
       %{
         work_id: work_id,
         session: session,
         read_only: session.status != "ACTIVE",
         transcript: entries,
         transcript_page: page_dto(page, Keyword.get(opts, :around_turn_id))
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
          title: title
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

  defp serialize_entry(%{content: %{"text" => text} = content} = row) do
    %{
      id: row.id,
      session_id: row.session_id,
      turn_id: row.turn_id,
      role: row.role,
      text: text,
      agent_run_id: Map.get(content, "agent_run_id"),
      submission_id: Map.get(content, "submission_id"),
      turn_result: present_turn_result(content["turn_result"]),
      inserted_at: row.inserted_at
    }
  end

  # 创作交付原件有唯一 session deliveries 出口。会话文字与问答只投影自己的状态，
  # 不重复携带内部持久化的交付事务数据；后端仍以真实回执为权威。
  defp present_turn_result(nil), do: nil
  defp present_turn_result(result), do: Map.delete(result, "deliveries")

  defp page_dto(page, around_turn_id) do
    after_id =
      case List.last(page.entries) do
        nil -> nil
        last -> last.id
      end

    %{
      limit: page.limit,
      returned_count: length(page.entries),
      has_more_before: page.has_more_before,
      has_more_after: Map.get(page, :has_more_after, false),
      around_turn_id: around_turn_id,
      before_id: page.before_id,
      after_id: after_id
    }
  end
end

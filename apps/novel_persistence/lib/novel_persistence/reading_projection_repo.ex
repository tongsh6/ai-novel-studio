defmodule NovelPersistence.ReadingProjectionRepo do
  @moduledoc """
  阅读模式与章节正文只读查询边界（仅暴露已采纳正文与作品目录）。
  正文选取语义与 `ProseSearchRepo` 一致：每 scene 取最高 revision 的已采纳 draft，按 scene 序拼接。
  """

  import Ecto.Query

  alias NovelDomain.ProseWordCount
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Chapter, ChapterSummary, Draft, Scene, Volume, Work}

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

  @spec toc(String.t()) :: map()
  def toc(work_id) when is_binary(work_id) do
    case Ecto.UUID.cast(work_id) do
      {:ok, uuid} ->
        work = Repo.get(Work, uuid)

        volumes =
          Volume |> where([v], v.work_id == ^uuid) |> order_by([v], asc: v.seq) |> Repo.all()

        chapters =
          Chapter |> where([c], c.work_id == ^uuid) |> order_by([c], asc: c.seq) |> Repo.all()

        prose_by_chapter = accepted_prose_by_chapter(uuid)

        volume_dtos =
          Enum.map(volumes, fn vol ->
            vol_chapters =
              chapters
              |> Enum.filter(&(&1.volume_id == vol.id))
              |> Enum.map(&chapter_toc_dto(&1, Map.get(prose_by_chapter, &1.id, "")))

            %{
              id: vol.id,
              title: vol.title,
              seq: vol.seq,
              status: vol.status,
              chapters: vol_chapters
            }
          end)

        unassigned =
          chapters
          |> Enum.filter(&is_nil(&1.volume_id))
          |> Enum.map(&chapter_toc_dto(&1, Map.get(prose_by_chapter, &1.id, "")))

        all_volumes =
          if unassigned != [] do
            volume_dtos ++
              [%{id: "unassigned", title: "未分卷", seq: 0, status: "PLANNED", chapters: unassigned}]
          else
            volume_dtos
          end

        total_words =
          all_volumes
          |> Enum.flat_map(& &1.chapters)
          |> Enum.map(& &1.word_count)
          |> Enum.sum()

        %{
          work_id: uuid,
          work_title: (work && work.title) || "",
          total_word_count: total_words,
          audit: nil,
          volumes: all_volumes
        }

      :error ->
        %{work_id: work_id, work_title: "", total_word_count: 0, audit: nil, volumes: []}
    end
  end

  @spec chapter_content(String.t(), String.t()) :: {:ok, map()} | {:error, :not_found}
  def chapter_content(chapter_id, work_id) when is_binary(chapter_id) and is_binary(work_id) do
    with {:ok, work_uuid} <- Ecto.UUID.cast(work_id),
         {:ok, chapter_uuid} <- Ecto.UUID.cast(chapter_id),
         %Chapter{} = chapter <-
           Repo.one(from(c in Chapter, where: c.id == ^chapter_uuid and c.work_id == ^work_uuid)) do
      scenes =
        Scene
        |> where([s], s.work_id == ^work_uuid and s.chapter_id == ^chapter.id)
        |> order_by([s], asc: s.seq, asc: s.inserted_at)
        |> Repo.all()

      scene_ids = Enum.map(scenes, & &1.id)

      latest_by_scene =
        if scene_ids == [] do
          %{}
        else
          Draft
          |> where(
            [d],
            d.work_id == ^work_uuid and d.scene_id in ^scene_ids and
              d.status in ^@accepted_statuses
          )
          |> order_by([d], desc: d.revision, desc: d.updated_at, desc: d.id)
          |> Repo.all()
          |> Enum.uniq_by(& &1.scene_id)
          |> Map.new(&{&1.scene_id, &1})
        end

      scene_dtos =
        Enum.map(scenes, fn scene ->
          draft = Map.get(latest_by_scene, scene.id)

          %{
            id: scene.id,
            title: scene.title,
            seq: scene.seq,
            draft_id: draft && draft.id,
            revision: draft && draft.revision,
            content: if(draft, do: draft.content, else: "")
          }
        end)

      full_content = chapter_prose_text(scene_dtos)
      source_hash = :crypto.hash(:sha256, full_content) |> Base.encode16(case: :lower)
      summary = current_summary_text(work_uuid, chapter.id, source_hash)

      {:ok,
       %{
         id: chapter.id,
         work_id: work_uuid,
         title: chapter.title,
         seq: chapter.seq,
         status: chapter.status,
         summary: chapter.summary,
         chapter_summary: summary,
         content: full_content,
         word_count: ProseWordCount.count(full_content),
         scenes: scene_dtos,
         source_hash: source_hash,
         base_hash:
           :crypto.hash(
             :sha256,
             :erlang.term_to_binary(
               {chapter.id, Enum.map(scene_dtos, &{&1.id, &1.draft_id, &1.revision, &1.content})}
             )
           )
           |> Base.encode16(case: :lower)
       }}
    else
      _ -> {:error, :not_found}
    end
  end

  @spec accepted_chapter_prose(String.t(), String.t() | pos_integer()) :: String.t()
  def accepted_chapter_prose(work_id, chapter_id)
      when is_binary(work_id) and is_binary(chapter_id) do
    case chapter_content(chapter_id, work_id) do
      {:ok, %{content: content}} -> content
      _ -> ""
    end
  end

  def accepted_chapter_prose(work_id, seq) when is_binary(work_id) and is_integer(seq) do
    with {:ok, uuid} <- Ecto.UUID.cast(work_id),
         %Chapter{id: chapter_id} <-
           Repo.one(from(c in Chapter, where: c.work_id == ^uuid and c.seq == ^seq, limit: 1)) do
      accepted_chapter_prose(uuid, chapter_id)
    else
      _ -> ""
    end
  end

  def accepted_chapter_prose(_, _), do: ""

  @spec chapter_directory(String.t()) :: [map()]
  def chapter_directory(work_id) when is_binary(work_id) do
    case Ecto.UUID.cast(work_id) do
      {:ok, uuid} ->
        prose_by_chapter = accepted_prose_by_chapter(uuid)

        Chapter
        |> where([c], c.work_id == ^uuid)
        |> order_by([c], asc: c.seq)
        |> Repo.all()
        |> Enum.map(fn c ->
          text = Map.get(prose_by_chapter, c.id, "")

          %{
            id: c.id,
            ref: "chapter:#{c.id}",
            seq: c.seq,
            title: c.title,
            status: c.status,
            summary: c.summary,
            word_count: ProseWordCount.count(text),
            has_prose: text != ""
          }
        end)

      :error ->
        []
    end
  end

  @doc "将同章按场序排列的 scene 列表或文本列表拼合为章节正文。"
  @spec chapter_prose_text([map() | String.t() | nil]) :: String.t()
  def chapter_prose_text(rows) when is_list(rows) do
    rows
    |> Enum.map(fn
      %{content: content} -> content
      %{"content" => content} -> content
      text when is_binary(text) -> text
      _ -> nil
    end)
    |> Enum.filter(&(is_binary(&1) and String.trim(&1) != ""))
    |> Enum.join("\n\n")
  end

  defp accepted_prose_by_chapter(work_uuid) do
    Draft
    |> join(:inner, [d], s in Scene, on: s.id == d.scene_id and s.work_id == d.work_id)
    |> where([d], d.work_id == ^work_uuid and d.status in ^@accepted_statuses)
    |> order_by([d, s], asc: s.seq, desc: d.revision, desc: d.updated_at, desc: d.id)
    |> select([d, s], %{chapter_id: s.chapter_id, scene_id: s.id, content: d.content})
    |> Repo.all()
    |> Enum.uniq_by(& &1.scene_id)
    |> Enum.group_by(& &1.chapter_id)
    |> Map.new(fn {chapter_id, rows} -> {chapter_id, chapter_prose_text(rows)} end)
  end

  defp chapter_toc_dto(chapter, text) do
    %{
      id: chapter.id,
      title: chapter.title,
      seq: chapter.seq,
      status: chapter.status,
      summary: chapter.summary,
      word_count: ProseWordCount.count(text),
      audit_status: if(text == "", do: "empty", else: "ok")
    }
  end

  defp current_summary_text(work_uuid, chapter_id, source_hash) do
    ChapterSummary
    |> where(
      [s],
      s.work_id == ^work_uuid and s.chapter_id == ^chapter_id and
        s.status in ^@accepted_statuses and s.revision_base == ^source_hash
    )
    |> order_by([s], desc: s.inserted_at)
    |> limit(1)
    |> select([s], s.summary_text)
    |> Repo.one()
  end
end

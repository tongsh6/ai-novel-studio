defmodule NovelPersistence.WorkArchiveRepo do
  @moduledoc """
  作品档案只读查询边界（档案面板与只读工具共用，强制 work_id 隔离）。
  """

  import Ecto.Query

  alias NovelDomain.{Outline, ProseWordCount, WorkProfile, WorldSetting}
  alias NovelFoundation.Enums.{AdoptionStatus, MemoryScope, MemoryStatus, MemoryType}
  alias NovelPersistence.{ReadingProjectionRepo, Repo}
  alias NovelPersistence.Schemas.{Character, Draft, MemoryItem, Work}

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]
  @profile_columns [:id, :planning_direction, :status, :revision, :updated_at] ++
                     WorkProfile.fields()

  @spec profile(String.t()) :: map()
  def profile(work_id), do: profile(work_id, :full)

  @doc "封面只在作者查看时读取，不随目录或创作请求附带。"
  def cover(work_id) do
    from(w in Work, where: w.id == ^work_id, select: w.cover)
    |> Repo.one()
    |> NovelDomain.WorkCover.encode()
  end

  def profile(work_id, view) when is_binary(work_id) do
    with_uuid(work_id, %{}, fn uuid ->
      Work
      |> where([w], w.id == ^uuid)
      |> select([w], map(w, ^@profile_columns))
      |> include_author_fields(view)
      |> Repo.one()
      |> case do
        nil ->
          %{}

        row ->
          {direction, profile} = Map.pop(row, :planning_direction)
          design = get_in(direction || %{}, ["main_outline"]) || %{}

          content = Outline.design_content(design, :main)

          case view do
            :overview -> Map.put(profile, :has_main_outline, map_size(content) > 0)
            :full -> Map.put(profile, :main_outline_text, Outline.render_design(content))
          end
      end
    end)
  end

  defp include_author_fields(query, :full), do: query

  defp include_author_fields(query, :overview) do
    query
    |> select_merge([w], map(w, ^WorkProfile.author_fields()))
    |> select_merge([w], %{has_cover: not is_nil(w.cover)})
  end

  @doc "同一真实作品的设计与目录快照；不读取正文、不写入数据。"
  def outline_snapshot(work_id) do
    read = fn ->
      with {:ok, state} <- NovelPersistence.WorkStructureRepo.slot_snapshot(work_id),
           %Work{} = work <- Repo.get(Work, state.work_id) do
        {:ok,
         Map.put(
           state,
           :main_outline,
           get_in(work.planning_direction || %{}, ["main_outline"]) || %{}
         )}
      else
        nil -> {:error, :work_not_found}
        {:error, _} = error -> error
      end
    end

    if Repo.in_transaction?(),
      do: read.(),
      else:
        Repo.transaction(fn ->
          case read.() do
            {:ok, state} -> state
            {:error, reason} -> Repo.rollback(reason)
          end
        end)
  end

  @spec characters(String.t(), String.t() | [String.t()] | nil) :: [map()]
  def characters(work_id, id \\ nil), do: character_rows(work_id, id, :profile)

  defp character_rows(work_id, id, view) do
    fields = [:id, :name, :role, :narrative_role, :aliases, :status, :updated_at]
    fields = if view == :profile, do: fields ++ [:summary], else: fields

    with_uuid(work_id, [], fn uuid ->
      Character
      |> where([c], c.work_id == ^uuid and c.status in ^@accepted_statuses)
      |> filter_id(id)
      |> order_by([c], asc: c.name, asc: c.inserted_at, asc: c.id)
      |> select([c], map(c, ^fields))
      |> Repo.all()
      |> Enum.map(fn c -> %{c | aliases: c.aliases || []} end)
    end)
  end

  @doc "人物目录和指定人物原件共用身份来源，目录不读取小传正文；按查询词仅核已有称呼线索。"
  def character_read_snapshot(work, id, query) do
    read = fn ->
      view = if is_binary(id), do: :profile, else: :directory

      with {:ok, clues} <- ReadingProjectionRepo.character_name_clues(work, query) do
        {:ok,
         %{
           profiles: character_rows(work, id, view),
           settings: NovelPersistence.WorkDecisionRepo.person_settings(work, id, view),
           clues: clues
         }}
      end
    end

    if Repo.in_transaction?(),
      do: read.(),
      else:
        Repo.transaction(fn ->
          case read.() do
            {:ok, snapshot} -> snapshot
            {:error, reason} -> Repo.rollback(reason)
          end
        end)
  end

  @spec foreshadowing(String.t(), String.t() | nil) :: [map()]
  def foreshadowing(work_id, id \\ nil) when is_binary(work_id),
    do: memory_items(work_id, WorldSetting.foreshadowing_types(), id)

  @spec rules(String.t(), String.t() | nil) :: [map()]
  def rules(work_id, id \\ nil) when is_binary(work_id),
    do: memory_items(work_id, WorldSetting.rule_types(), id)

  @spec world_rules(String.t(), String.t() | nil) :: [map()]
  def world_rules(work_id, id \\ nil) when is_binary(work_id),
    do: memory_items(work_id, [MemoryType.world_rule()], id)

  @spec writing_rules(String.t(), String.t() | nil) :: [map()]
  def writing_rules(work_id, id \\ nil) when is_binary(work_id),
    do: memory_items(work_id, [MemoryType.style_rule(), MemoryType.constraint()], id)

  @doc "Current navigation facts without loading prose bodies or treating a written chapter as complete."
  def creation_overview(work_id) do
    read = fn ->
      with {:ok, uuid} <- Ecto.UUID.cast(work_id),
           %{id: ^uuid} = profile <- profile(uuid, :overview),
           {:ok, positions} <- ReadingProjectionRepo.position_snapshot(uuid) do
        {:ok,
         positions
         |> creation_progress()
         |> Map.merge(asset_counts(uuid))
         |> Map.merge(%{
           title: profile.title,
           genre: profile.genre,
           has_main_outline: profile.has_main_outline,
           profile_configured: WorkProfile.configured?(profile)
         })}
      else
        {:error, _} = error -> error
        _ -> {:error, :work_not_found}
      end
    end

    if Repo.in_transaction?(),
      do: read.(),
      else:
        Repo.transaction(fn ->
          case read.() do
            {:ok, facts} -> facts
            {:error, reason} -> Repo.rollback(reason)
          end
        end)
  end

  @doc "Summarize the existing authoritative position projection; no content or writing target."
  def creation_progress(%{
        volumes: volumes,
        known_chapter_positions: known,
        unknown_volume_positions: unknown
      }) do
    chapters = Enum.flat_map(volumes, & &1.chapters)

    %{
      volumes: Enum.count(volumes, &is_binary(&1.id)),
      volume_positions: length(volumes),
      chapters: Enum.count(chapters, &is_binary(&1.id)),
      chapter_positions: known,
      unknown_volume_positions: unknown,
      chapters_with_prose: Enum.count(chapters, & &1.has_prose)
    }
  end

  defp character_count(work) do
    ids =
      from(c in Character,
        where: c.work_id == ^work and c.status in ^@accepted_statuses,
        select: c.id
      )
      |> Repo.all()

    MapSet.size(MapSet.new(ids ++ NovelPersistence.WorkDecisionRepo.person_ids(work)))
  end

  defp asset_counts(uuid) do
    %{
      characters: character_count(uuid),
      memory_items: current_memory_query(uuid) |> Repo.aggregate(:count)
    }
  end

  # 页签只计两栏真正能看见的对象，独立于可召回记忆总量。
  defp setting_count(work) do
    types = WorldSetting.rule_types() ++ WorldSetting.foreshadowing_types()
    current_memory_query(work) |> where([m], m.type in ^types) |> Repo.aggregate(:count)
  end

  @spec stats(String.t()) :: map()
  def stats(work_id) when is_binary(work_id) do
    read = fn ->
      with {:ok, uuid} <- Ecto.UUID.cast(work_id),
           {:ok, projection} <- ReadingProjectionRepo.snapshot(uuid) do
        reading = reading_stats(projection, Date.utc_today())

        {:ok,
         reading
         |> Map.merge(asset_counts(uuid))
         |> Map.put(:settings, setting_count(uuid))
         |> Map.put(:drafts_total, count_for(Draft, uuid))}
      else
        :error -> {:error, :work_not_found}
        {:error, _} = error -> error
      end
    end

    result =
      if Repo.in_transaction?() do
        read.()
      else
        Repo.transaction(fn ->
          case read.() do
            {:ok, facts} -> facts
            {:error, reason} -> Repo.rollback(reason)
          end
        end)
      end

    case result do
      {:ok, facts} -> facts
      {:error, reason} -> raise "cannot read authoritative work statistics: #{inspect(reason)}"
    end
  end

  @doc "Current reading-tree statistics; historical/detached assets do not inflate current prose."
  def reading_stats(%{toc: toc, chapters: chapters}, today) do
    drafts = chapters |> Enum.flat_map(& &1.scenes) |> Enum.filter(&is_binary(&1.draft_id))

    %{
      words_total: toc.total_word_count,
      words_today:
        drafts
        |> Enum.filter(fn d ->
          match?(%DateTime{}, d.inserted_at) and DateTime.to_date(d.inserted_at) == today
        end)
        |> Enum.map(& &1.content)
        |> ProseWordCount.sum(),
      volumes: Enum.count(toc.volumes, &is_binary(&1.id)),
      chapters: length(chapters),
      volume_positions: length(toc.volumes),
      chapter_positions: toc.known_chapter_positions,
      empty_chapter_positions: toc.known_chapter_positions - length(chapters),
      unknown_volume_positions: toc.unknown_volume_positions,
      chapters_with_prose: Enum.count(chapters, & &1.has_prose),
      drafts_accepted: length(drafts)
    }
  end

  @doc "Current unbounded whole-work rules eligible for a content replacement."
  def current_world_rules(_work_id, []), do: []

  def current_world_rules(work_id, ids) do
    ids = for id <- ids, {:ok, uuid} <- [Ecto.UUID.cast(id)], do: uuid

    with_uuid(work_id, [], fn uuid ->
      current_memory_query(uuid)
      |> where([m], m.type == ^MemoryType.world_rule())
      |> where([m], m.id in ^ids)
      |> Repo.all()
    end)
  end

  defp current_memory_query(work_id) do
    from(m in MemoryItem,
      where:
        m.work_id == ^work_id and m.status == ^MemoryStatus.confirmed() and
          m.scope == ^MemoryScope.work()
    )
  end

  defp memory_items(work_id, types, id) do
    with_uuid(work_id, [], fn uuid ->
      current_memory_query(uuid)
      |> where([m], m.type in ^types)
      |> filter_id(id)
      |> order_by([m], desc: m.updated_at, desc: m.inserted_at)
      |> select([m], %{
        id: m.id,
        type: m.type,
        scope: m.scope,
        status: m.status,
        content: m.content,
        summary: m.summary,
        tags: m.tags,
        version: m.version,
        updated_at: m.updated_at
      })
      |> Repo.all()
      |> Enum.map(fn m -> %{m | tags: m.tags || []} end)
    end)
  end

  defp filter_id(query, nil), do: query

  defp filter_id(query, ids) when is_list(ids) do
    uuids = for id <- ids, {:ok, uuid} <- [Ecto.UUID.cast(id)], do: uuid
    where(query, [row], row.id in ^uuids)
  end

  defp filter_id(query, id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> where(query, [row], row.id == ^uuid)
      :error -> where(query, [row], false)
    end
  end

  defp count_for(schema, work_id),
    do: schema |> where([row], row.work_id == ^work_id) |> Repo.aggregate(:count)

  defp with_uuid(work_id, default, fun) do
    case Ecto.UUID.cast(work_id) do
      {:ok, uuid} -> fun.(uuid)
      :error -> default
    end
  end
end

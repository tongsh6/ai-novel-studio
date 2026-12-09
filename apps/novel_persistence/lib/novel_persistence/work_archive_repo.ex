defmodule NovelPersistence.WorkArchiveRepo do
  @moduledoc """
  作品档案只读查询边界（档案面板与只读工具共用，强制 work_id 隔离）。
  """

  import Ecto.Query

  alias NovelDomain.ProseWordCount
  alias NovelFoundation.Enums.{AdoptionStatus, MemoryStatus, MemoryType}
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Chapter, Character, Draft, MemoryItem, Volume, Work}

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]
  @confirmed_memory_statuses [MemoryStatus.confirmed(), MemoryStatus.stabilized()]
  @foreshadowing_types [MemoryType.foreshadowing(), MemoryType.plot_fact()]
  @rule_types [MemoryType.world_rule(), MemoryType.constraint(), MemoryType.style_rule()]

  @spec profile(String.t()) :: map()
  def profile(work_id) when is_binary(work_id) do
    with_uuid(work_id, %{}, fn uuid ->
      Work
      |> where([w], w.id == ^uuid)
      |> select([w], %{
        id: w.id,
        title: w.title,
        genre: w.genre,
        core_selling_point: w.core_selling_point,
        premise: w.premise,
        theme: w.theme,
        main_goal: w.main_goal,
        target_reader: w.target_reader,
        tone_preference: w.tone_preference,
        status: w.status,
        revision: w.revision,
        updated_at: w.updated_at
      })
      |> Repo.one()
      |> case do
        nil -> %{}
        row -> row
      end
    end)
  end

  @doc "同一真实作品的设计与目录快照；不读取正文、不写入数据。"
  def outline_snapshot(work_id) do
    with {:ok, uuid} <- Ecto.UUID.cast(work_id) do
      Repo.transaction(fn ->
        case Repo.get(Work, uuid) do
          nil ->
            Repo.rollback(:work_not_found)

          work ->
            volumes =
              from(v in Volume, where: v.work_id == ^uuid, order_by: [asc: v.seq, asc: v.id],
                select: %{id: v.id, seq: v.seq, title: v.title, status: v.status, blueprint: v.blueprint})
              |> Repo.all()
              |> Enum.map(&Map.update!(&1, :blueprint, fn value -> value || %{} end))

            chapters =
              from(c in Chapter, where: c.work_id == ^uuid, order_by: [asc: c.seq, asc: c.id],
                select: %{id: c.id, volume_id: c.volume_id, seq: c.seq, title: c.title,
                  status: c.status, summary: c.summary, plan_direction: c.plan_direction})
              |> Repo.all()
              |> Enum.map(&Map.update!(&1, :plan_direction, fn value -> value || %{} end))

            %{work_id: uuid, main_outline: get_in(work.planning_direction || %{}, ["main_outline"]) || %{},
              volumes: volumes, chapters: chapters}
        end
      end)
    else
      _ -> {:error, :work_not_found}
    end
  end

  @spec characters(String.t()) :: [map()]
  def characters(work_id) when is_binary(work_id) do
    with_uuid(work_id, [], fn uuid ->
      Character
      |> where([c], c.work_id == ^uuid and c.status in ^@accepted_statuses)
      |> order_by([c], asc: c.name, asc: c.inserted_at)
      |> select([c], %{
        id: c.id,
        name: c.name,
        role: c.role,
        narrative_role: c.narrative_role,
        summary: c.summary,
        aliases: c.aliases,
        status: c.status,
        updated_at: c.updated_at
      })
      |> Repo.all()
      |> Enum.map(fn c -> %{c | aliases: c.aliases || []} end)
    end)
  end

  @spec foreshadowing(String.t()) :: [map()]
  def foreshadowing(work_id) when is_binary(work_id),
    do: memory_items(work_id, @foreshadowing_types)

  @spec rules(String.t()) :: [map()]
  def rules(work_id) when is_binary(work_id),
    do: memory_items(work_id, @rule_types)

  @spec stats(String.t()) :: map()
  def stats(work_id) when is_binary(work_id) do
    with_uuid(work_id, empty_stats(), fn uuid ->
      accepted_drafts =
        Draft
        |> where([d], d.work_id == ^uuid and d.status in ^@accepted_statuses)
        |> select([d], %{content: d.content, inserted_at: d.inserted_at})
        |> Repo.all()

      today = Date.utc_today()

      %{
        words_total:
          accepted_drafts |> Enum.map(&ProseWordCount.count(&1.content || "")) |> Enum.sum(),
        words_today:
          accepted_drafts
          |> Enum.filter(fn d -> d.inserted_at && DateTime.to_date(d.inserted_at) == today end)
          |> Enum.map(&ProseWordCount.count(&1.content || ""))
          |> Enum.sum(),
        volumes: count_for(Volume, uuid),
        chapters: count_for(Chapter, uuid),
        characters:
          Character
          |> where([c], c.work_id == ^uuid and c.status in ^@accepted_statuses)
          |> Repo.aggregate(:count),
        memory_items:
          MemoryItem
          |> where(
            [m],
            m.work_id == ^uuid and m.status in ^@confirmed_memory_statuses and
              m.recallable == true
          )
          |> Repo.aggregate(:count),
        drafts_total: count_for(Draft, uuid),
        drafts_accepted: length(accepted_drafts)
      }
    end)
  end

  defp memory_items(work_id, types) do
    with_uuid(work_id, [], fn uuid ->
      MemoryItem
      |> where(
        [m],
        m.work_id == ^uuid and m.status in ^@confirmed_memory_statuses and m.recallable == true and
          m.type in ^types
      )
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

  defp count_for(schema, work_id),
    do: schema |> where([row], row.work_id == ^work_id) |> Repo.aggregate(:count)

  defp empty_stats do
    %{
      words_total: 0,
      words_today: 0,
      volumes: 0,
      chapters: 0,
      characters: 0,
      memory_items: 0,
      drafts_total: 0,
      drafts_accepted: 0
    }
  end

  defp with_uuid(work_id, default, fun) do
    case Ecto.UUID.cast(work_id) do
      {:ok, uuid} -> fun.(uuid)
      :error -> default
    end
  end
end

defmodule NovelPersistence.MemoryRecallRepo do
  @moduledoc """
  Read-side recall query for governed memory.

  This module only returns memory that is safe for ordinary dialogue context:
  current work, confirmed/stabilized status, and explicitly recallable.
  """

  import Ecto.Query

  alias NovelDomain.AdoptionStatus
  alias NovelDomain.MemoryValidity
  alias NovelFoundation.Enums.MemoryStatus
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.Chapter
  alias NovelPersistence.Schemas.Draft
  alias NovelPersistence.Schemas.MemoryItem
  alias NovelPersistence.Schemas.Scene

  @confirmed_statuses [MemoryStatus.confirmed(), MemoryStatus.stabilized()]
  @default_limit 5

  @type recalled_memory :: %{
          id: String.t(),
          work_id: String.t(),
          version: pos_integer(),
          source_type: String.t(),
          source_id: String.t() | nil,
          content: String.t(),
          summary: String.t() | nil,
          type: String.t(),
          scope: String.t(),
          status: String.t(),
          weight: float(),
          confidence: float(),
          score: float()
        }

  @spec recall(String.t(), String.t() | nil, keyword()) :: [recalled_memory()]
  def recall(work_id, query, opts \\ []) when is_binary(work_id) do
    limit = Keyword.get(opts, :limit, @default_limit)

    case Ecto.UUID.cast(work_id) do
      {:ok, uuid} ->
        # 当前叙事位置 = 作品已采纳正文的最大章节序号（作者写到哪了）。
        # 有效期窗口外的设定不进入普通召回（AU09-I6）。valid_from/until.chapter_id 是
        # 章节 UUID（NarrativePosition，05-memory-retention §8.2），经 chapter_seq_map
        # 解析到同一 seq 排序空间后与 current_position 比较。
        chapter_seq_map = chapter_seq_map(uuid)
        current_position = call_position(uuid, opts, chapter_seq_map)

        uuid
        |> base_query()
        |> select_memory(Keyword.get(opts, :memory_id))
        |> Repo.all()
        |> Enum.filter(&within_validity_window?(&1, current_position, chapter_seq_map))
        |> Enum.map(&score_memory(&1, query))
        |> Enum.filter(&recall_match?/1)
        |> Enum.sort_by(&{-&1.score, -&1.weight, -&1.confidence, &1.summary || &1.content})
        |> Enum.take(limit)
        |> Enum.map(&Map.drop(&1, [:overlap, :valid_from, :valid_until]))

      :error ->
        []
    end
  end

  @doc "当前叙事位置：作品已采纳正文的最大章节序号；无已采纳章节时返回 nil。"
  @spec current_chapter_position(Ecto.UUID.t()) :: integer() | nil
  def current_chapter_position(work_id) do
    canon_statuses = AdoptionStatus.canon_statuses()

    Chapter
    |> join(:inner, [c], s in Scene, on: s.chapter_id == c.id and s.work_id == ^work_id)
    |> join(:inner, [_c, s], d in Draft,
      on: d.scene_id == s.id and d.work_id == ^work_id and d.status in ^canon_statuses
    )
    |> where([c], c.work_id == ^work_id)
    |> select([c], max(c.seq))
    |> Repo.one()
  end

  # 作品所有章节的 id → seq 映射，用于把窗口边界的 chapter_id（UUID）解析到 seq 排序空间。
  defp chapter_seq_map(work_id) do
    Chapter
    |> where([c], c.work_id == ^work_id)
    |> select([c], {c.id, c.seq})
    |> Repo.all()
    |> Map.new()
  end

  # B64：显式目标章优先于“最大已采纳章节”；目标章 UUID 无法解析 → position=nil，
  # 由纯规则按“未知不约束”处理（保留 AU09 的诚实未知语义，不 fail-hard）。
  defp call_position(uuid, opts, chapter_seq_map) do
    case Keyword.get(opts, :at_chapter_id) do
      id when is_binary(id) -> Map.get(chapter_seq_map, id)
      _ -> current_chapter_position(uuid)
    end
  end

  defp within_validity_window?(memory, current_position, chapter_seq_map) do
    MemoryValidity.within_window?(
      Map.get(memory, :valid_from),
      Map.get(memory, :valid_until),
      current_position,
      chapter_seq_map
    )
  end

  @spec summary([recalled_memory()]) :: String.t() | nil
  def summary([]), do: nil

  def summary(memories) when is_list(memories) do
    memories
    |> Enum.map_join("\n", fn memory ->
      text = memory.summary || memory.content
      "- [#{memory.type}/#{memory.scope}] #{text}"
    end)
  end

  defp base_query(work_id) do
    from(m in MemoryItem,
      where:
        m.work_id == ^work_id and m.status in ^@confirmed_statuses and
          m.recallable == true,
      select: %{
        id: m.id,
        work_id: m.work_id,
        version: m.version,
        source_type: m.source_type,
        source_id: m.source_id,
        content: m.content,
        summary: m.summary,
        type: m.type,
        scope: m.scope,
        status: m.status,
        weight: m.weight,
        confidence: m.confidence,
        valid_from: m.valid_from,
        valid_until: m.valid_until
      }
    )
  end

  defp select_memory(query, nil), do: query

  defp select_memory(query, memory_id) do
    case Ecto.UUID.cast(memory_id) do
      {:ok, id} -> where(query, [memory], memory.id == ^id)
      :error -> where(query, [memory], false)
    end
  end

  defp score_memory(memory, query) do
    weight = decimal_to_float(memory.weight)
    confidence = decimal_to_float(memory.confidence)
    overlap = lexical_overlap(query, [memory.summary, memory.content])
    score = Float.round(weight * 0.45 + confidence * 0.35 + min(overlap, 1.0) * 0.2, 4)

    memory
    |> Map.put(:weight, weight)
    |> Map.put(:confidence, confidence)
    |> Map.put(:overlap, overlap)
    |> Map.put(:score, score)
  end

  defp recall_match?(%{overlap: overlap}), do: overlap > 0.0

  defp lexical_overlap(nil, _texts), do: 1.0
  defp lexical_overlap("", _texts), do: 1.0

  defp lexical_overlap(query, texts) do
    query_terms = terms(query)

    memory_terms =
      texts
      |> Enum.reject(&is_nil/1)
      |> Enum.flat_map(&terms/1)
      |> MapSet.new()

    if MapSet.size(query_terms) == 0 or MapSet.size(memory_terms) == 0 do
      0.0
    else
      query_terms
      |> MapSet.intersection(memory_terms)
      |> MapSet.size()
      |> Kernel./(MapSet.size(query_terms))
    end
  end

  defp terms(text) when is_binary(text) do
    normalized =
      text
      |> String.downcase()
      |> String.replace(~r/[[:punct:]\s，。？！、；：“”‘’（）《》【】]/u, "")

    graphemes = String.graphemes(normalized)

    # 只在单一构造点建 MapSet：多个分支各自返回 MapSet 时，空集的具体内部表示
    # 会与 `:sets.set()` 不透明类型取并集，触发 dialyzer call_without_opaque 误报。
    entries =
      cond do
        length(graphemes) >= 2 ->
          graphemes
          |> Enum.chunk_every(2, 1, :discard)
          |> Enum.map(&Enum.join/1)

        normalized == "" ->
          []

        true ->
          [normalized]
      end

    MapSet.new(entries)
  end

  defp decimal_to_float(%Decimal{} = decimal), do: Decimal.to_float(decimal)
  defp decimal_to_float(value) when is_float(value), do: value
  defp decimal_to_float(value) when is_integer(value), do: value / 1
  defp decimal_to_float(_), do: 0.0
end

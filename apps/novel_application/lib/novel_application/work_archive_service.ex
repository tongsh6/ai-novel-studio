defmodule NovelApplication.WorkArchiveService do
  @moduledoc """
  作品档案只读边界：供档案面板与主 Agent 的 `read_archive` 工具共用，严格按 `work_id` 隔离。
  """

  alias NovelApplication.ReadingProjectionService
  alias NovelPersistence.WorkArchiveRepo

  @facets ~w(profile chapters characters foreshadowing rules stats)
  @page_chars 6_000

  @spec facets() :: [String.t()]
  def facets, do: @facets

  @spec profile(String.t()) :: map()
  def profile(work_id) when is_binary(work_id), do: WorkArchiveRepo.profile(work_id)

  @spec characters(String.t()) :: [map()]
  def characters(work_id) when is_binary(work_id), do: WorkArchiveRepo.characters(work_id)

  @spec foreshadowing(String.t()) :: [map()]
  def foreshadowing(work_id) when is_binary(work_id), do: WorkArchiveRepo.foreshadowing(work_id)

  @spec rules(String.t()) :: [map()]
  def rules(work_id) when is_binary(work_id), do: WorkArchiveRepo.rules(work_id)

  @spec stats(String.t()) :: map()
  def stats(work_id) when is_binary(work_id), do: WorkArchiveRepo.stats(work_id)

  @doc "分页读取同一档案快照；仅完整覆盖的条目授予对应引用。"
  @spec read(String.t(), String.t(), non_neg_integer()) :: {:ok, map()} | {:error, term()}
  def read(work_id, facet, offset \\ 0)
      when is_binary(work_id) and is_binary(facet) and is_integer(offset) and offset >= 0 do
    with {:ok, entries} <- snapshot(work_id, facet),
         {:ok, page} <- page(entries, offset) do
      {:ok, Map.merge(page, %{facet: String.trim(facet), work_id: work_id})}
    end
  end

  @doc "只读当前档案快照的确定性版本，与实际读取使用同一来源。"
  def source_version(work_id, facet) do
    with {:ok, entries} <- snapshot(work_id, facet), do: {:ok, version(entries)}
  end

  defp snapshot(work_id, facet) do
    case String.trim(facet) do
      f when f in @facets -> {:ok, render_facet(work_id, f)}
      other -> {:error, {:unknown_facet, other, @facets}}
    end
  end

  @doc "同一快照的实际字符页与完整条目引用，不将未供应的条目授予模型。"
  def page(entries, offset) when is_integer(offset) and offset >= 0 do
    text = Enum.map_join(entries, "\n", & &1.text)
    total = String.length(text)

    if offset > 0 and offset >= total do
      {:error, :offset_out_of_range}
    else
      slice = String.slice(text, offset, @page_chars)
      returned = String.length(slice)
      stop = offset + returned
      left_byte = byte_size(String.slice(text, 0, offset))
      right_byte = left_byte + byte_size(slice)

      {refs, _position} =
        Enum.reduce(entries, {[], 0}, fn entry, {refs, start} ->
          finish = start + byte_size(entry.text)
          covered = start >= left_byte and finish <= right_byte

          refs =
            if covered do
              source =
                entry
                |> Map.delete(:text)
                |> Map.put(:byte_range, %{start: start - left_byte, end: finish - left_byte})

              [source | refs]
            else
              refs
            end

          {refs, finish + 1}
        end)

      {:ok,
       %{
         text: slice,
         refs: Enum.reverse(refs),
         source_version: version(entries),
         offset: offset,
         returned_chars: returned,
         total_chars: total,
         next_offset: if(stop < total, do: stop),
         status: if(offset == 0 and stop == total, do: "ok", else: "partial")
       }}
    end
  end

  defp version(entries),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(entries, [:deterministic]))
      |> Base.encode16(case: :lower)

  defp entry(ref, label, text, metadata \\ %{}),
    do: Map.merge(metadata, %{ref: ref, label: label, text: text})

  defp render_facet(work_id, "profile") do
    p = profile(work_id)

    text =
      [
        {"书名", p[:title]},
        {"类型", p[:genre]},
        {"核心卖点", p[:core_selling_point]},
        {"前提", p[:premise]},
        {"主题", p[:theme]},
        {"主线目标", p[:main_goal]},
        {"目标读者", p[:target_reader]},
        {"基调", p[:tone_preference]}
      ]
      |> Enum.reject(fn {_, v} -> is_nil(v) or v == "" end)
      |> Enum.map_join("\n", fn {k, v} -> "#{k}：#{v}" end)

    [entry("archive:profile", "作品概况", if(text == "", do: "作品概况尚未填写。", else: text))]
  end

  defp render_facet(work_id, "chapters") do
    case ReadingProjectionService.chapter_directory(work_id) do
      [] ->
        [entry("archive:chapters", "章节目录", "当前尚无章节目录。")]

      chapters ->
        Enum.map(chapters, fn c ->
          summary = if is_binary(c.summary) and c.summary != "", do: " — #{c.summary}", else: ""
          prose = if c.has_prose, do: "（已采纳正文 #{c.word_count} 字）", else: "（暂无正文）"
          entry(c.ref, c.title, "第#{c.seq}章 #{c.title} #{prose}#{summary}", %{chapter_seq: c.seq})
        end)
    end
  end

  defp render_facet(work_id, "characters") do
    case characters(work_id) do
      [] ->
        [entry("archive:characters", "人物档案", "当前尚无已采纳人物档案。")]

      chars ->
        Enum.map(chars, fn c ->
          aliases = if c.aliases != [], do: "（别名：#{Enum.join(c.aliases, "、")}）", else: ""
          role = if c.role && c.role != "", do: " · #{c.role}", else: ""
          summary = if c.summary && c.summary != "", do: "：#{c.summary}", else: ""
          entry("character:#{c.id}", c.name, "- #{c.name}#{aliases}#{role}#{summary}")
        end)
    end
  end

  defp render_facet(work_id, "foreshadowing"),
    do:
      render_memories(
        foreshadowing(work_id),
        "archive:foreshadowing",
        "伏笔与剧情事实",
        "当前尚无伏笔或关键剧情事实记录。"
      )

  defp render_facet(work_id, "rules"),
    do: render_memories(rules(work_id), "archive:rules", "规则与创作约束", "当前尚无世界规则或风格约束记录。")

  defp render_facet(work_id, "stats") do
    s = stats(work_id)

    text =
      "已采纳正文总字数：#{s.words_total}；今日新增：#{s.words_today}；卷数：#{s.volumes}；章节数：#{s.chapters}；" <>
        "已采纳人物：#{s.characters}；已确认设定条目：#{s.memory_items}。"

    [entry("archive:stats", "作品统计", text)]
  end

  defp render_memories([], ref, label, empty_text), do: [entry(ref, label, empty_text)]

  defp render_memories(items, _ref, label, _empty_text) do
    Enum.map(items, fn item ->
      named? = is_binary(item.summary) and item.summary != ""
      prefix = if named?, do: "#{item.summary}：", else: ""

      entry(
        "memory:#{item.id}",
        if(named?, do: item.summary, else: label),
        "- #{prefix}#{item.content}",
        %{type: item.type}
      )
    end)
  end
end

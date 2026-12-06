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

  @doc "分页读取作品档案的单个 facet，返回有界正文与真实引用。"
  @spec read(String.t(), String.t(), non_neg_integer()) :: {:ok, map()} | {:error, term()}
  def read(work_id, facet, offset \\ 0)
      when is_binary(work_id) and is_binary(facet) and is_integer(offset) and offset >= 0 do
    case String.trim(facet) do
      f when f in @facets ->
        {text, refs} = render_facet(work_id, f)
        total = String.length(text)

        if offset > 0 and offset >= total do
          {:error, :offset_out_of_range}
        else
          slice = String.slice(text, offset, @page_chars)
          returned = String.length(slice)
          next_offset = if offset + returned < total, do: offset + returned, else: nil

          {:ok,
           %{
             facet: f,
             work_id: work_id,
             text: slice,
             refs: refs,
             offset: offset,
             returned_chars: returned,
             total_chars: total,
             next_offset: next_offset,
             status: if(next_offset, do: "partial", else: "ok")
           }}
        end

      other ->
        {:error, {:unknown_facet, other, @facets}}
    end
  end

  defp render_facet(work_id, "profile") do
    p = profile(work_id)

    lines =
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

    {if(lines == "", do: "作品概况尚未填写。", else: lines), ["archive:profile"]}
  end

  defp render_facet(work_id, "chapters") do
    chapters = ReadingProjectionService.chapter_directory(work_id)

    if chapters == [] do
      {"当前尚无章节目录。", ["archive:chapters"]}
    else
      lines =
        Enum.map_join(chapters, "\n", fn c ->
          summary = if is_binary(c.summary) and c.summary != "", do: " — #{c.summary}", else: ""
          prose = if c.has_prose, do: "（已采纳正文 #{c.word_count} 字）", else: "（暂无正文）"
          "第#{c.seq}章 #{c.title} [id=#{c.id}] #{prose}#{summary}"
        end)

      {lines, Enum.map(chapters, & &1.ref)}
    end
  end

  defp render_facet(work_id, "characters") do
    chars = characters(work_id)

    if chars == [] do
      {"当前尚无已采纳人物档案。", ["archive:characters"]}
    else
      lines =
        Enum.map_join(chars, "\n", fn c ->
          aliases = if c.aliases != [], do: "（别名：#{Enum.join(c.aliases, "、")}）", else: ""
          role = if c.role && c.role != "", do: " · #{c.role}", else: ""
          summary = if c.summary && c.summary != "", do: "：#{c.summary}", else: ""
          "- #{c.name}#{aliases}#{role}#{summary}"
        end)

      {lines, Enum.map(chars, &"character:#{&1.id}")}
    end
  end

  defp render_facet(work_id, "foreshadowing"),
    do: render_memories(foreshadowing(work_id), "当前尚无伏笔或关键剧情事实记录。")

  defp render_facet(work_id, "rules"), do: render_memories(rules(work_id), "当前尚无世界规则或风格约束记录。")

  defp render_facet(work_id, "stats") do
    s = stats(work_id)

    text =
      "已采纳正文总字数：#{s.words_total}；今日新增：#{s.words_today}；卷数：#{s.volumes}；章节数：#{s.chapters}；" <>
        "已采纳人物：#{s.characters}；已确认设定条目：#{s.memory_items}。"

    {text, ["archive:stats"]}
  end

  defp render_memories([], empty_text), do: {empty_text, []}

  defp render_memories(items, _empty_text) do
    lines =
      Enum.map_join(items, "\n", fn item ->
        prefix = if item.summary && item.summary != "", do: "#{item.summary}：", else: ""
        "- [#{item.type}] #{prefix}#{item.content}"
      end)

    {lines, Enum.map(items, &"memory:#{&1.id}")}
  end
end

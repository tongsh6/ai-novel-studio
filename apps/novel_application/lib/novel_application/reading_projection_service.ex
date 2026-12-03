defmodule NovelApplication.ReadingProjectionService do
  @moduledoc """
  Application boundary for AU-08 Reading Mode projections.

  Web callers consume DTOs from this module instead of reading persistence
  schemas directly.
  """

  alias NovelApplication.ChapterDisplay
  alias NovelDomain.ChapterPlanDirection
  alias NovelDomain.VolumeBlueprint
  alias NovelFoundation.Enums.ChapterMissionStatus
  alias NovelPersistence.ChapterSummaryRepo
  alias NovelPersistence.ReadingProjectionRepo

  @chapter_mission_confirmed ChapterMissionStatus.confirmed()
  @chapter_mission_author_edited ChapterMissionStatus.author_edited()

  @type toc :: %{
          work_id: String.t(),
          total_word_count: non_neg_integer(),
          audit: map(),
          volumes: [map()],
          # 阅读投影实际附带卷方向线索（repo 返回；web 直接透传消费）。
          planning_direction: map() | nil
        }
  @type chapter_content :: %{
          id: String.t(),
          title: String.t(),
          word_count: non_neg_integer(),
          scenes: [map()]
        }

  @spec toc(String.t()) :: toc()
  def toc(work_id) when is_binary(work_id) do
    ReadingProjectionRepo.toc(work_id)
  end

  @doc "Qualify the author's bound next-volume range against the current work directory."
  def qualify_next_volume_scope(_work_id, nil), do: {:ok, nil}

  def qualify_next_volume_scope(work_id, requested) when is_binary(work_id) do
    with %{} = normalized <- NovelDomain.VolumeScope.normalize(requested),
         {:ok, ^normalized} <- work_id |> toc() |> NovelDomain.VolumeScope.from_toc() do
      {:ok, normalized}
    else
      _ -> {:error, :planning_volume_scope_stale}
    end
  end

  def qualify_next_volume_scope(_work_id, _requested), do: {:error, :planning_volume_scope_stale}

  @doc "按本作品目录中的真实章节 ref 读取设计态及当前已采纳章摘要。"
  @spec chapter_design(String.t(), String.t()) :: {:ok, map()} | {:error, :chapter_not_found}
  def chapter_design(work_id, chapter_ref) do
    target =
      work_id
      |> toc()
      |> Map.fetch!(:volumes)
      |> Enum.find_value(fn volume ->
        case Enum.find(volume.chapters, &("chapter:#{&1.id}" == chapter_ref)) do
          nil -> nil
          chapter -> {volume, chapter}
        end
      end)

    case target do
      nil ->
        {:error, :chapter_not_found}

      {volume, chapter} ->
        summary = ChapterSummaryRepo.current_material(work_id, chapter.id)
        {:ok, %{chapter: chapter, volume: volume, accepted_summary: summary}}
    end
  end

  @doc "章摘要来源元数据，供预览及实际可见摘要页共同消费。"
  def chapter_summary_source(summary), do: Map.delete(summary, :summary_text)

  @doc "章设计材料的真实性质；使命单独存在不等于已有结构化章细纲。"
  def chapter_design_materials(chapter) do
    direction = ChapterPlanDirection.from_storage(Map.get(chapter, :plan_direction))

    plan =
      if ChapterPlanDirection.design_empty?(direction),
        do: nil,
        else: ChapterPlanDirection.to_storage(%{direction | chapter_mission: nil})

    outline = Map.get(chapter, :summary)

    %{
      chapter_plan: plan,
      chapter_outline_direction:
        if(is_binary(outline) and String.trim(outline) != "", do: outline),
      chapter_mission: direction && direction.chapter_mission
    }
  end

  @section_ellipsis "…（略）"

  @doc "章正文首页附带的设计材料预览；共用原设计预算，分别标明真实来源。"
  def chapter_material_preview(work_id, chapter, volume, chapter_ref) do
    read_query = Jason.encode!(%{facet: "chapters", ref: chapter_ref, offset: 0})
    design = design_preview(chapter, volume, chapter_ref, read_query)
    accepted = ChapterSummaryRepo.current_material(work_id, chapter.id)
    source = if accepted, do: chapter_summary_source(accepted)
    summary = if accepted, do: accepted.summary_text, else: ""

    summary_section =
      if accepted,
        do: "【摘要】#{clip_section(summary, 400)}",
        else: "【摘要】（尚无章摘要）"

    summary_coverage =
      if source,
        do: Map.merge(source, preview_coverage(summary, 400, source.ref, read_query)),
        else: %{status: "unavailable", read_query: read_query}

    %{
      sections: design.sections ++ [summary_section],
      refs: design.refs ++ if(source, do: [source.ref], else: []),
      coverage: Map.put(design.coverage, :chapter_summary, summary_coverage),
      omissions: ["本页设计材料与摘要仅为预览；完整材料需另行查阅，预览不证明全文已读。"]
    }
  end

  defp design_preview(chapter, volume, ref, query) do
    material = chapter_design_materials(chapter)
    plan = chapter_plan_text(material.chapter_plan)
    volume_ref = if volume, do: "volume:#{volume.id}"

    entries = [
      {:chapter_plan, "【计划】", ref, plan, true},
      {:chapter_outline_direction, "【章设计方向】", ref, material.chapter_outline_direction,
       is_nil(plan)},
      {:chapter_mission, "【本章使命】", ref, chapter_mission_text(material.chapter_mission), true},
      {:volume_blueprint, "【卷蓝图】", volume_ref, volume_blueprint_text(volume), true}
    ]

    sections = if is_nil(plan), do: ["【计划】（本章尚无结构化章细纲）"], else: []
    initial = %{sections: sections, refs: [], coverage: %{}}

    {preview, _remaining} =
      Enum.reduce(entries, {initial, 500}, &append_design_preview(&1, &2, query))

    %{preview | refs: Enum.uniq(preview.refs) -- [ref]}
  end

  defp append_design_preview({key, label, ref, text, include?}, {preview, remaining}, query) do
    cond do
      text in [nil, ""] ->
        {put_preview_status(preview, key, "unavailable", query), remaining}

      not include? or
          (String.length(text) > remaining and remaining <= String.length(@section_ellipsis)) ->
        {put_preview_status(preview, key, "not_read", query), remaining}

      true ->
        rendered = clip_section(text, remaining)

        next = %{
          preview
          | sections: preview.sections ++ [label <> rendered],
            refs: preview.refs ++ [ref],
            coverage:
              Map.put(preview.coverage, key, preview_coverage(text, remaining, ref, query))
        }

        {next, remaining - String.length(rendered)}
    end
  end

  defp put_preview_status(preview, key, status, query) do
    %{preview | coverage: Map.put(preview.coverage, key, %{status: status, read_query: query})}
  end

  defp preview_coverage(text, limit, ref, query) do
    total = String.length(text)
    returned = if total > limit, do: limit - String.length(@section_ellipsis), else: total

    %{
      status: "partial",
      representation: "preview",
      source_ref: ref,
      offset: 0,
      returned_graphemes: returned,
      total_graphemes: total,
      offset_unit: "unicode_grapheme",
      read_query: query
    }
  end

  # B24 分段预算的段内截断：截断后总长不超过 max（含「…（略）」标记）。
  defp clip_section(text, max) do
    if String.length(text) > max do
      String.slice(text, 0, max - String.length(@section_ellipsis)) <> @section_ellipsis
    else
      text
    end
  end

  # 只渲染真实 E18–E22 及场次；单行方向、使命和卷蓝图各有独立来源范围。
  defp chapter_plan_text(nil), do: nil

  defp chapter_plan_text(plan) do
    direction = ChapterPlanDirection.from_storage(plan)

    [
      {"功能定位", direction.chapter_role},
      {"情节推进", direction.plot_progress},
      {"人物变化", direction.character_change},
      {"信息释放", direction.information_release},
      {"伏笔动作", direction.foreshadowing_action},
      {"情绪定位", direction.emotion},
      {"章首拉力", direction.opening_hook},
      {"章尾断章", direction.ending_hook},
      {"篇幅与场次", direction.word_count_and_scenes},
      {"场次计划", scene_plans_text(direction.scene_plans)}
    ]
    |> Enum.reject(fn {_label, value} -> value in [nil, ""] end)
    |> Enum.map_join("；", fn {label, value} -> "#{label}：#{value}" end)
  end

  defp volume_blueprint_text(nil), do: ""

  defp volume_blueprint_text(volume) do
    blueprint = volume |> Map.get(:blueprint) |> VolumeBlueprint.to_storage()

    if VolumeBlueprint.empty?(blueprint) do
      ""
    else
      summary = blueprint |> VolumeBlueprint.summary_lines() |> Enum.join("；")

      [
        volume_title_text(Map.get(volume, :title)),
        if(summary == "", do: nil, else: "当前卷蓝图：#{summary}")
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.join("；")
    end
  end

  defp volume_title_text(title) when is_binary(title) do
    case String.trim(title) do
      "" -> nil
      trimmed -> "所属卷：#{trimmed}"
    end
  end

  defp volume_title_text(_title), do: nil

  # 场次计划（NEM04 刀③，探索面同步律）：规划落库的逐场三槽在判断循环内可读。
  # B11C CP1：VS-00E §1 场级结构子槽（因果/信息差/对白/感官）同批可读；缺子槽不渲染。
  defp scene_plans_text([]), do: nil

  defp scene_plans_text(plans) when is_list(plans) do
    Enum.map_join(plans, " / ", fn plan ->
      slots = plan |> ChapterPlanDirection.scene_slot_lines() |> Enum.join("；")

      if slots == "", do: plan["title"], else: "#{plan["title"]}（#{slots}）"
    end)
  end

  # 本章使命（WR01b，探索面同步律）：落章计划的使命与裁决状态在判断循环内可读。
  defp chapter_mission_text(nil), do: nil

  defp chapter_mission_text(mission) do
    case NovelDomain.ChapterMission.from_map(mission) do
      %NovelDomain.ChapterMission{statement: statement} = m when is_binary(statement) ->
        items =
          Enum.map(m.must_advance, &"必须推进：#{&1["text"]}") ++
            Enum.map(m.must_avoid, &"不得：#{&1["text"]}")

        status = mission_status_label(m.status)
        Enum.join(["#{statement}（#{status}）" | items], "；")

      _ ->
        nil
    end
  end

  defp mission_status_label(@chapter_mission_confirmed), do: "作者已确认"
  defp mission_status_label(@chapter_mission_author_edited), do: "作者改写"
  defp mission_status_label(_), do: "暂定"

  @doc """
  AU08 工作台/阅读页可见 TOC：只把各章 `title` 投影为当前章序可读标题。

  复用 ChapterDisplay 的当前 seq 与历史前缀规则，区分同名章、更正陈旧旧章号；
  不改写 `toc/1` 的原始 title（内部读取/导出仍用原文）。`as_N` 占位标题
  （trim、大小写不敏感）按无业务标题处理，由 ChapterDisplay 生成「第N章」，
  避免直接渲染 `get_toc` 的面板继续暴露占位标识。
  """
  @spec toc_for_display(String.t()) :: toc()
  def toc_for_display(work_id) when is_binary(work_id) do
    data = toc(work_id)

    scope =
      case NovelDomain.VolumeScope.from_toc(data) do
        {:ok, range} -> range
        {:error, :no_volume_to_extend} -> nil
      end

    data
    |> Map.put(:volumes, Enum.map(data.volumes, &display_volume/1))
    |> Map.put(:next_volume_scope, scope)
  end

  defp display_volume(volume) do
    %{volume | chapters: Enum.map(volume.chapters, &display_chapter/1)}
  end

  defp display_chapter(chapter) do
    display_source =
      if as_placeholder_title?(Map.get(chapter, :title)) do
        Map.put(chapter, :title, "")
      else
        chapter
      end

    Map.put(display_source, :title, ChapterDisplay.display_title(display_source))
  end

  # 与前端 readingProjection 既有占位守卫同口径并先 trim；只识别 as_N，
  # 其余标题不受影响，由 ChapterDisplay 按当前 seq 生成可见章号。
  defp as_placeholder_title?(title) when is_binary(title),
    do: Regex.match?(~r/^as_\d+$/i, String.trim(title))

  defp as_placeholder_title?(_title), do: false

  @doc """
  工作台头部当前写作坐标（B13b §4.1 #11 / VS-00J §4 消费面 / ADR-0028 UI 影响）。

  优先级（作者裁决 Q11-A）：
  1. 最近的 TurnResult 写作坐标 `writing_coordinate.volume_ref`（与 app JSONL
     `turn_execution.writing_coordinate.done` 同源），按 `produced_at` 取最新非空；
     再用 get_toc 卷节点解析该卷标题。
  2. 无坐标（如规划态）→ 回退 TOC：最后一个有章的卷（事实写作位置）；全部空卷时取最后一卷。
  3. 无卷 → nil（工作台显示「全书」，不出现假「未定卷」）。

   返回 author-safe 结构：卷 id/标题/命中章标题/来源；不泄漏内部 trace。
  """
  @spec current_writing_coordinate(String.t(), [map()]) :: map() | nil
  def current_writing_coordinate(work_id, turn_results)
      when is_binary(work_id) and is_list(turn_results) do
    volumes = work_id |> toc() |> Map.get(:volumes, [])

    case latest_writing_coordinate(turn_results) do
      %{volume_ref: volume_ref, matched_chapter: matched_chapter} when is_binary(volume_ref) ->
        case Enum.find(volumes, &(map_field(&1, :id) == volume_ref)) do
          nil ->
            toc_fallback_coordinate(volumes)

          volume ->
            %{
              volume_ref: volume_ref,
              volume_title: map_field(volume, :title),
              chapter_title: matched_chapter,
              source: "writing_coordinate"
            }
        end

      _ ->
        toc_fallback_coordinate(volumes)
    end
  end

  def current_writing_coordinate(_work_id, _turn_results), do: nil

  defp latest_writing_coordinate(turn_results) do
    turn_results
    |> Enum.map(&{coordinate_of(&1), produced_at_of(&1)})
    |> Enum.filter(fn {coordinate, _produced_at} ->
      is_map(coordinate) and is_binary(map_field(coordinate, :volume_ref))
    end)
    |> Enum.max_by(fn {_coordinate, produced_at} -> produced_at || "" end, fn -> nil end)
    |> case do
      nil -> nil
      {coordinate, _produced_at} -> normalize_coordinate(coordinate)
    end
  end

  defp coordinate_of(turn_result) when is_map(turn_result) do
    map_field(turn_result, :writing_coordinate)
  end

  defp coordinate_of(_turn_result), do: nil

  defp normalize_coordinate(coordinate) do
    %{
      volume_ref: map_field(coordinate, :volume_ref),
      matched_chapter: map_field(coordinate, :matched_chapter)
    }
  end

  defp produced_at_of(turn_result) when is_map(turn_result),
    do: map_field(turn_result, :produced_at)

  defp produced_at_of(_turn_result), do: nil

  # TOC 卷节点按 seq 排序；回退取「最后一个有章的卷」= 事实写作位置；全空卷取最后一卷。
  defp toc_fallback_coordinate([]), do: nil

  defp toc_fallback_coordinate(volumes) do
    fallback =
      volumes
      |> Enum.reverse()
      |> Enum.find(&(List.wrap(map_field(&1, :chapters)) != [])) ||
        List.last(volumes)

    %{
      volume_ref: map_field(fallback, :id),
      volume_title: map_field(fallback, :title),
      chapter_title: nil,
      source: "toc_fallback"
    }
  end

  defp map_field(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, Atom.to_string(key))
  end

  defp map_field(_value, _key), do: nil

  @spec chapter_content(String.t(), String.t()) :: {:ok, chapter_content()} | {:error, :not_found}
  def chapter_content(chapter_id, work_id)
      when is_binary(chapter_id) and is_binary(work_id) do
    ReadingProjectionRepo.chapter_content(chapter_id, work_id)
  end
end

defmodule NovelApplication.WorkArchiveService do
  @moduledoc """
  作品档案只读边界：供档案面板与主 Agent 的 `read_archive` 工具共用，严格按 `work_id` 隔离。
  """

  alias NovelApplication.{ReadingProjectionService, StructureMaterial}
  alias NovelDomain.Outline
  alias NovelPersistence.Schemas.Character

  alias NovelPersistence.{
    AdoptionRepository,
    CreativeMaterialRepo,
    WorkArchiveRepo,
    WorkStructureRepo
  }

  @facets ~w(profile structure chapters characters foreshadowing rules stats outline pending)
  @page_chars 6_000
  @asset_facets ~w(characters rules foreshadowing)
  @asset_page_bytes 18_000
  @asset_value_bytes 12_000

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

  @doc "Current work navigation facts, not a literary source or a writing target."
  def creation_overview(work_id) do
    with {:ok, overview} <- WorkArchiveRepo.creation_overview(work_id) do
      inbox = AdoptionRepository.inbox(work_id)

      {:ok,
       Map.merge(overview, %{
         pending_candidates: inbox.current_decision_count,
         reference_candidates: inbox.reference_candidate_count,
         deferred_candidates: inbox.deferred_candidate_count
       })}
    end
  end

  defp pending_candidates(work_id), do: AdoptionRepository.inbox(work_id).pending_adoptions

  @doc "分页读取同一档案快照；仅完整覆盖的条目授予对应引用。"
  @spec read(String.t(), String.t(), non_neg_integer()) :: {:ok, map()} | {:error, term()}
  def read(work_id, facet, offset \\ 0)
  def read(work_id, "outline", offset), do: read(work_id, "outline", offset, nil)
  def read(work_id, "structure", offset), do: read(work_id, "structure", offset, nil)
  def read(work_id, "chapters", offset), do: read(work_id, "chapters", offset, nil)

  def read(work_id, facet, offset)
      when is_binary(work_id) and is_binary(facet) and is_integer(offset) and offset >= 0 do
    facet = String.trim(facet)

    with {:ok, entries} <- snapshot(work_id, facet),
         {:ok, page} <- facet_page(facet, entries, offset) do
      {:ok, Map.merge(page, %{facet: facet, work_id: work_id})}
    end
  end

  defp facet_page(facet, entries, offset) when facet in @asset_facets,
    do: asset_page(entries, offset)

  defp facet_page(_, entries, offset), do: page(entries, offset)

  @doc "定点设计读取与普通档案共用真实分页和版本机制。"
  def read(work_id, "outline", offset, target_ref) do
    with {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(work_id),
         {:ok, page} <- outline_page(snapshot, target_ref, offset) do
      {:ok, Map.merge(page, %{facet: "outline", work_id: work_id, target_ref: target_ref})}
    end
  end

  # Structure qualification and progress qualification are separate views
  # of the same authoritative positions, not independent directories.
  def read(work_id, "structure", offset, target_ref) do
    with {:ok, snapshot} <- WorkStructureRepo.slot_snapshot(work_id),
         {:ok, page} <- structure_page(snapshot, target_ref, offset) do
      {:ok, Map.merge(page, %{facet: "structure", work_id: work_id, target_ref: target_ref})}
    end
  end

  def read(work_id, "chapters", offset, target_ref) do
    with {:ok, snapshot} <- ReadingProjectionService.position_snapshot(work_id),
         {:ok, page} <- position_page(snapshot, target_ref, offset) do
      {:ok, Map.merge(page, %{facet: "chapters", work_id: work_id, target_ref: target_ref})}
    end
  end

  def read(work_id, "pending", offset, "artifact:" <> id = target_ref) when id != "" do
    with {:ok, candidate} <- AdoptionRepository.pending_creative_candidate(work_id, id),
         {:ok, page} <- pending_detail_page(candidate, offset) do
      {:ok, Map.merge(page, %{facet: "pending", work_id: work_id, target_ref: target_ref})}
    end
  end

  def read(work_id, facet, offset, nil), do: read(work_id, facet, offset)
  def read(_, _, _, _), do: {:error, :outline_target_unavailable}

  def position_page(snapshot, nil, offset), do: page(chapter_entries(snapshot), offset)

  def position_page(snapshot, target, offset) do
    with {:ok, facts} <- ReadingProjectionService.relative_position(snapshot, target) do
      c = facts.target

      context =
        [
          {"前方已知空章位置", facts.prior_empty},
          {"前方已挂接但无正文的章", facts.prior_unwritten},
          {"前方有正文的章", facts.prior_with_prose},
          {"后方已有正文的章", facts.following_with_prose},
          {"前方章数未知的空卷位置", facts.unknown_volumes_before},
          {"后方章数未知的空卷位置", facts.unknown_volumes_after}
        ]
        |> Enum.map_join("；", fn {label, count} -> "#{label}：#{count}" end)

      describe = fn
        nil -> "无已知位置"
        row -> "#{row.position_label} #{row.title} (#{row.ref})"
      end

      text =
        "目标位置：#{c.position_label} #{c.title} (#{c.ref})；#{prose_state(c)}。\n" <>
          "已知章位置总数：#{facts.known_chapter_positions}；#{context}。\n" <>
          "前一已知章位置：#{describe.(facts.previous)}；后一已知章位置：#{describe.(facts.next)}。\n" <>
          "最近已有正文前文：#{describe.(facts.nearest_prior_prose)}；最近已有正文后文：#{describe.(facts.nearest_following_prose)}。\n" <>
          "这些是当前结构及正文存在事实，不表示正文已读或已确认写作目标。"

      refs =
        Map.take(facts, [
          :known_chapter_positions,
          :prior_empty,
          :prior_unwritten,
          :prior_with_prose,
          :following_with_prose,
          :unknown_volumes_before,
          :unknown_volumes_after
        ])

      refs =
        Enum.reduce(
          [:previous, :next, :nearest_prior_prose, :nearest_following_prose],
          refs,
          fn key, acc ->
            Map.put(
              acc,
              key,
              if(facts[key],
                do: Map.take(facts[key], [:ref, :slot_ref, :position_label, :title, :has_prose])
              )
            )
          end
        )

      {:ok, basis} = ReadingProjectionService.position_basis(facts)

      metadata =
        Map.merge(chapter_metadata(c), %{
          relative_position: refs,
          position_basis: basis,
          position_label: c.position_label
        })

      page([entry(c.ref, c.title, text, metadata)], offset)
    end
  end

  def structure_page(snapshot, target_ref, offset) do
    with {:ok, entries} <- StructureMaterial.entries(snapshot, target_ref),
         do: page(entries, offset)
  end

  def outline_page(snapshot, nil, offset) do
    page(Outline.directory(snapshot), offset)
  end

  def outline_page(snapshot, target_ref, offset) do
    with {:ok, material} <- Outline.material(snapshot, target_ref),
         {:ok, page} <- page([Map.drop(material, [:version])], offset) do
      {:ok,
       Map.merge(page, %{
         source_version: material.version,
         design_state: material.design_state,
         owner_ref: material.owner_ref
       })}
    end
  end

  def source_version(work_id, "outline", target_ref) do
    with {:ok, page} <- read(work_id, "outline", 0, target_ref), do: {:ok, page.source_version}
  end

  def source_version(work_id, "structure", target_ref) do
    with {:ok, page} <- read(work_id, "structure", 0, target_ref), do: {:ok, page.source_version}
  end

  def source_version(work_id, "chapters", target_ref) do
    with {:ok, page} <- read(work_id, "chapters", 0, target_ref), do: {:ok, page.source_version}
  end

  def source_version(work_id, "pending", "artifact:" <> _ = target_ref) do
    with {:ok, page} <- read(work_id, "pending", 0, target_ref), do: {:ok, page.source_version}
  end

  def source_version(work_id, facet, nil), do: source_version(work_id, facet)

  @doc "只读当前档案快照的确定性版本，与实际读取使用同一来源。"
  def source_version(work_id, "outline"), do: source_version(work_id, "outline", nil)
  def source_version(work_id, "structure"), do: source_version(work_id, "structure", nil)
  def source_version(work_id, "chapters"), do: source_version(work_id, "chapters", nil)

  def source_version(work_id, facet) do
    with {:ok, entries} <- snapshot(work_id, facet), do: {:ok, version(entries)}
  end

  defp snapshot(work_id, facet) do
    case String.trim(facet) do
      f when f in @asset_facets ->
        rows =
          case f do
            "characters" -> characters(work_id)
            "rules" -> rules(work_id)
            "foreshadowing" -> foreshadowing(work_id)
          end

        if rows == [] and not match?(%{id: ^work_id}, profile(work_id)),
          do: {:error, :work_not_found},
          else: {:ok, asset_entries(f, rows)}

      f when f in @facets ->
        {:ok, render_facet(work_id, f)}

      other ->
        {:error, {:unknown_facet, other, @facets}}
    end
  end

  @doc "Project the actual approved asset fields and their existing literary versions."
  def asset_entries("characters", rows) do
    Enum.map(rows, fn row ->
      %{
        "ref" => "character:" <> row.id,
        "material_version" => CreativeMaterialRepo.version("character", row),
        "data" => Character.profile_values(row)
      }
    end)
  end

  def asset_entries(facet, rows) when facet in ["rules", "foreshadowing"] do
    Enum.map(rows, fn row ->
      %{
        "ref" => "memory:" <> row.id,
        "material_version" => CreativeMaterialRepo.version("memory", row),
        "data" =>
          row
          |> Map.take([:type, :scope, :summary, :content, :tags])
          |> Map.new(fn {k, v} -> {Atom.to_string(k), v} end)
      }
    end)
  end

  @doc "Supply whole independent asset facts; only large objects use local field fragments."
  def asset_page(entries, offset) when is_integer(offset) and offset >= 0 do
    units = Enum.flat_map(entries, &asset_units/1)
    total = length(units)

    if offset > 0 and offset >= total do
      {:error, :offset_out_of_range}
    else
      {facts, _bytes} =
        units
        |> Enum.drop(offset)
        |> Enum.reduce_while({[], 2}, fn fact, {acc, bytes} ->
          cost = byte_size(Jason.encode!(fact)) + if(acc == [], do: 0, else: 1)

          if bytes + cost <= @asset_page_bytes,
            do: {:cont, {[fact | acc], bytes + cost}},
            else: {:halt, {acc, bytes}}
        end)

      facts = Enum.reverse(facts)
      stop = offset + length(facts)

      if facts == [] and stop < total do
        {:error, :archive_fact_too_large}
      else
        refs =
          for %{"data" => _} = fact <- facts,
              do: Map.take(fact, ["ref", "material_version"])

        {:ok,
         %{
           facts: facts,
           refs: refs,
           source_version: version(entries),
           offset: offset,
           returned: length(facts),
           total: total,
           next_offset: if(stop < total, do: stop),
           status: if(offset == 0 and stop == total, do: "ok", else: "partial")
         }}
      end
    end
  end

  defp asset_units(fact) do
    if byte_size(Jason.encode!([fact])) <= @asset_page_bytes do
      [fact]
    else
      fields =
        fact["data"]
        |> Enum.sort()
        |> Enum.flat_map(fn {key, value} -> field_parts([key], value) end)

      identity = Map.take(fact, ["ref", "material_version"])
      count = length(fields)

      fields
      |> Enum.with_index()
      |> Enum.map(fn {part, index} ->
        identity |> Map.merge(part) |> Map.merge(%{"part_index" => index, "part_count" => count})
      end)
    end
  end

  defp field_parts(path, values) when is_list(values) and values != [] do
    values
    |> Enum.with_index()
    |> Enum.flat_map(fn {value, index} -> field_parts(path ++ [index], value) end)
  end

  defp field_parts(path, value) when is_binary(value) do
    if byte_size(Jason.encode!(value)) <= @asset_value_bytes do
      [%{"path" => path, "value" => value}]
    else
      # 1000 Unicode code points fit even when every point is JSON-escaped.
      # Slice the actual field, never a serialized JSON object or a joined directory.
      {parts, _} =
        value
        |> String.codepoints()
        |> Enum.chunk_every(1000)
        |> Enum.map_reduce(0, fn points, offset ->
          text = IO.iodata_to_binary(points)

          {%{
             "path" => path,
             "value" => text,
             "text_offset" => offset,
             "text_total" => byte_size(value)
           }, offset + byte_size(text)}
        end)

      parts
    end
  end

  defp field_parts(path, value), do: [%{"path" => path, "value" => value}]

  @doc "同一快照的实际字符页与完整条目引用，不将未供应的条目授予模型。"
  def page(entries, offset) when is_integer(offset) and offset >= 0 do
    text = Enum.map_join(entries, "\n", & &1.text)
    total = String.length(text)

    if offset > 0 and offset >= total do
      {:error, :offset_out_of_range}
    else
      stop = page_stop(entries, offset, min(total, offset + @page_chars))
      slice = String.slice(text, offset, stop - offset)
      returned = String.length(slice)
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

  # Keep short archive entries intact when paging from a previous page's next
  # offset. A long individual entry still uses the existing character paging.
  defp page_stop(entries, offset, limit) do
    Enum.reduce_while(entries, 0, fn entry, start ->
      finish = start + String.length(entry.text)

      cond do
        start >= limit -> {:halt, limit}
        start > offset and finish > limit -> {:halt, start}
        finish >= limit -> {:halt, limit}
        true -> {:cont, finish + 1}
      end
    end)
    |> min(limit)
  end

  defp version(entries),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(entries, [:deterministic]))
      |> Base.encode16(case: :lower)

  defp entry(ref, label, text, metadata \\ %{}),
    do: Map.merge(metadata, %{ref: ref, label: label, text: text})

  @doc "Ordered chapter progress material, using actual current draft metadata, not design or prose text."
  def chapter_entries(%{volumes: volumes}) do
    entries =
      Enum.flat_map(volumes, fn volume ->
        volume_ref = if volume.id, do: "volume:#{volume.id}"
        ref = volume_ref || volume.slot_ref
        availability = if volume.children_known, do: "", else: "（尚未挂接卷对象，章位置数未知）"

        [
          entry(ref, volume.title, "#{volume.position_label} #{volume.title}#{availability}", %{
            volume_seq: volume.seq,
            slot_ref: volume.slot_ref,
            object_ref: volume_ref,
            occupancy: volume.occupancy
          })
          | Enum.map(volume.chapters, fn chapter ->
              entry(
                chapter.ref,
                chapter.title,
                "#{chapter.position_label} #{chapter.title}（所属卷：#{volume.title}） #{prose_state(chapter)}",
                chapter_metadata(chapter)
              )
            end)
        ]
      end)

    if entries == [], do: [entry("archive:chapters", "章节目录", "当前尚无章节目录。")], else: entries
  end

  defp chapter_metadata(c) do
    %{
      chapter_seq: c.seq,
      chapter_seq_complete: c.chapter_seq_complete,
      volume_ref: c.volume_ref,
      slot_ref: c.slot_ref,
      object_ref: if(c.id, do: c.ref),
      occupancy: c.occupancy,
      has_prose: c.has_prose,
      scene_coverage: c.scene_coverage
    }
  end

  defp prose_state(%{id: nil}), do: "尚未挂接章节对象"

  defp prose_state(%{has_prose: present, scene_coverage: coverage}) do
    if(present, do: "有已采纳正文", else: "暂无正文") <>
      "；已知场位置 #{coverage.known}，已挂接 #{coverage.attached}，有正文 #{coverage.with_prose}；不表示整章完成"
  end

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

    [
      entry("archive:profile", "作品概况", if(text == "", do: "作品概况尚未填写。", else: text), %{
        material_version: CreativeMaterialRepo.version("profile", p)
      })
    ]
  end

  defp render_facet(work_id, "stats") do
    s = stats(work_id)

    text =
      "当前正文总字数：#{s.words_total}；当前正文中今日建立的稿件字数：#{s.words_today}；" <>
        "已挂接卷 #{s.volumes}/卷位置 #{s.volume_positions}；已挂接章 #{s.chapters}/已知章位置 #{s.chapter_positions}；" <>
        "有正文章 #{s.chapters_with_prose}；空章位置 #{s.empty_chapter_positions}；章数未知的空卷位置 #{s.unknown_volume_positions}；" <>
        "已采纳人物：#{s.characters}；已确认设定条目：#{s.memory_items}。"

    [entry("archive:stats", "作品统计", text)]
  end

  defp render_facet(work_id, "pending"), do: pending_entries(pending_candidates(work_id))

  @doc "Page the original pending structured idea, explicitly not a canon material."
  def pending_detail_page(candidate, offset) do
    ref = "artifact:" <> candidate["artifact_id"]
    title = candidate["title"] || "未命名候选"
    text = "原始暂定候选（不是正式作品事实）：\n" <> Jason.encode!(candidate, pretty: true)

    page(
      [
        entry(ref, title, text, %{
          artifact_type: candidate["artifact_type"],
          adoption_status: "TENTATIVE",
          source_turn_ref: candidate["source_turn_ref"]
        })
      ],
      offset
    )
  end

  @doc "The work-wide pending directory in inbox delivery order; preserve actual candidate identity, not full payload."
  def pending_entries(entries) do
    if entries == [] do
      [entry("archive:pending", "待采纳目录", "当前作品没有待采纳候选。")]
    else
      entries
      |> Enum.sort_by(&if(is_binary(&1["attention_reason"]), do: 1, else: 0))
      |> Enum.map(fn candidate ->
        payload = candidate["payload"] || %{}
        ref = "artifact:" <> candidate["artifact_id"]
        title = candidate["title"] || "未命名候选"
        type = candidate["artifact_type"]

        position =
          if is_integer(payload["chapter_seq"]) and payload["chapter_seq_complete"] == true,
            do: "；提案时全书第#{payload["chapter_seq"]}章（不是当前正式章号）",
            else: ""

        revision =
          case candidate["revision_source"] do
            %{"artifact_ref" => original, "source_delivered_at" => delivered_at} ->
              "；修订自 #{original}（来源稿交付时间 #{delivered_at}）"

            %{"artifact_ref" => original} ->
              "；修订自 #{original}"

            _ ->
              ""
          end

        attention =
          case candidate["attention_reason"] do
            "prose_creation_target_occupied" -> "历史参考（仍未采纳，原创建目标已有正式正文，可重新讨论）"
            "author_deferred" -> "作者暂缓（仍未采纳，不是舍弃，恢复关注不等于采纳）"
            "author_resolved_by_successor" -> "作者已选择实际已采纳方案结束原事项（原稿尚未采纳，可重新讨论）"
            _ -> "待采纳"
          end

        group = candidate["decision_group_ref"] || ref

        text =
          "#{title}；#{type}；#{attention}#{position}；决策组 #{group}；交付时间 #{candidate["source_delivered_at"]}#{revision}；来源会话 #{candidate["source_session_id"]}；来源回合 #{candidate["source_turn_ref"]}；候选 #{ref}"

        entry(ref, title, text, %{
          artifact_type: type,
          adoption_status: "TENTATIVE",
          source_session_id: candidate["source_session_id"],
          decision_group_ref: group,
          attention_reason: candidate["attention_reason"],
          adopted_solution: get_in(candidate, ["author_attention", "solution"]),
          source_turn_ref: candidate["source_turn_ref"],
          source_delivered_at: candidate["source_delivered_at"],
          chapter_seq_at_proposal:
            if(payload["chapter_seq_complete"] == true, do: payload["chapter_seq"]),
          chapter_title: payload["chapter_title"],
          scene_title: payload["scene_title"],
          mode: payload["mode"],
          revision_of: get_in(candidate, ["revision_source", "artifact_ref"])
        })
      end)
    end
  end
end

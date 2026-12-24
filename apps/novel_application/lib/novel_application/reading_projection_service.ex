defmodule NovelApplication.ReadingProjectionService do
  @moduledoc """
  阅读模式与目录投影用例层（只暴露已采纳作品结构与正文）。
  """

  alias NovelCommon.RequestIR
  alias NovelDomain.ProseRevision
  alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo, ReadingProjectionRepo}

  @spec toc(String.t()) :: map()
  def toc(work_id) when is_binary(work_id), do: ReadingProjectionRepo.toc(work_id)

  @doc "正式目录与正文同一次读取，供整书导出等消费者复用。"
  def snapshot(work_id), do: ReadingProjectionRepo.snapshot(work_id)

  # Position labels are derived separately from the author's title.
  @spec toc_for_display(String.t()) :: map()
  def toc_for_display(work_id) when is_binary(work_id), do: toc(work_id)

  @spec chapter_content(String.t(), String.t()) :: {:ok, map()} | {:error, :not_found}
  def chapter_content(chapter_id, work_id) when is_binary(chapter_id) and is_binary(work_id) do
    ReadingProjectionRepo.chapter_content(chapter_id, work_id)
  end

  @doc "主会话与后台核对共用正文观察。另返回同一快照的设计可用范围，由调用方提供可执行入口。"
  def chapter_observation(work_id, args, call_id) do
    chapter_id = resolve_chapter_id(work_id, args)

    with {:ok, chapter} <-
           (chapter_id && chapter_content(chapter_id, work_id)) || {:error, :not_found},
         do: build_chapter_observation(chapter, args, call_id)
  end

  defp build_chapter_observation(ch, args, call_id) do
    offset = Map.get(args, "offset", 0)

    with :ok <- validate_read_chapter_selector(ch, args),
         {:ok, page} <- ProseRevision.page(ch, offset) do
      header =
        "《#{ch.position_label} #{ch.title}》" <>
          if(ch.summary, do: "\n【大纲】#{ch.summary}", else: "")

      summary =
        cond do
          Map.has_key?(ch, :owner_path) ->
            header <>
              "\n本章尚未建立正文场景。首场用 propose_prose 的 mode=create，target.kind=empty_chapter，target.chapter_ref=chapter:#{ch.id}，携带 target.base_hash。整章写作无需指定存储场名称。保留原章，不追加或替换。"

          page.segments == [] ->
            header <> "\n（本章暂无正式正文）"

          true ->
            header
        end

      {:ok,
       %{
         call_id: call_id,
         status: if(page.offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
         source_refs: [
           %{
             ref: "chapter:#{ch.id}",
             label: ch.title,
             chapter_seq: ch.seq,
             chapter_seq_complete: ch.chapter_seq_complete,
             slot_ref: ch.slot_ref,
             reachable: ch.reachable,
             material_version: CreativeMaterialRepo.version("chapter", ch)
           }
         ],
         versions:
           NovelCommon.RequestIR.Observation.version_binding(
             call_id,
             material_version(ch)
           ),
         coverage:
           page_coverage(
             page.offset,
             (page.next_offset || page.total_chars) - page.offset,
             page.total_chars
           ),
         next_offset: page.next_offset,
         content:
           %{
             "tool" => "read_chapter",
             "chapter_id" => ch.id,
             "chapter_seq" => ch.seq,
             "chapter_seq_complete" => ch.chapter_seq_complete,
             "slot_ref" => ch.slot_ref,
             "reachable" => ch.reachable,
             "scene_positions" => RequestIR.json_value(ch.scene_positions),
             "empty_scene_refs" => for(%{id: id, draft_id: nil} <- ch.scenes, do: "scene:" <> id),
             "prose_sections" =>
               for(
                 %{id: id, seq: seq, has_prose: true} <- ch.scenes,
                 do: %{"scene_ref" => "scene:" <> id, "scene_seq" => seq}
               ),
             "source_hash" => ch.source_hash,
             "base_hash" => ch.base_hash,
             "segments" =>
               Enum.map(page.segments, &Map.new(&1, fn {k, v} -> {Atom.to_string(k), v} end)),
             "summary" => summary,
             "offset" => page.offset,
             "total_chars" => page.total_chars,
             "next_offset" => page.next_offset
           }
           |> Map.merge(RequestIR.json_value(Map.take(ch, [:owner_path])))
           |> then(fn content ->
             if args["formatting"] == true,
               do:
                 Map.put(
                   content,
                   "formatting_boundaries",
                   RequestIR.json_value(ProseRevision.formatting_page(ch, page))
                 ),
               else: content
           end)
       }, ch.design_presence}
    end
  end

  @doc "主创读章同时提供该页作者明确的归属纠正，原文和背景只读整理契约保持独立。"
  def authoring_chapter_observation(work, args, call_id) do
    chapter_id = resolve_chapter_id(work, args)

    with {:ok, {chapter, records}} <-
           (chapter_id && ReadingProjectionRepo.chapter_with_passages(chapter_id, work)) ||
             {:error, :not_found},
         {:ok, observation, presence} <- build_chapter_observation(chapter, args, call_id) do
      corrections = chapter_attributions(records)
      prose_version = material_version(chapter)
      supplied = MapSet.new(observation.content["segments"], & &1["ref"])
      current = Enum.filter(corrections, &MapSet.member?(supplied, &1["segment_ref"]))

      content =
        observation.content
        |> Map.put("prose_version", prose_version)
        |> Map.put("author_attributions", current)

      version = NovelApplication.MaterialPage.version({prose_version, corrections})

      {:ok,
       %{
         observation
         | content: content,
           versions: RequestIR.Observation.version_binding(call_id, version)
       }, presence}
    end
  end

  @doc "真实正文版本；主创组合读口和后台原文读口均使用相同正文依据。"
  def prose_version(%{content: %{"tool" => "read_chapter", "prose_version" => version}}),
    do: version

  def prose_version(observation), do: RequestIR.Observation.source_version(observation)

  def authoring_material_version(work, chapter_id) do
    with {:ok, {chapter, records}} <-
           ReadingProjectionRepo.chapter_with_passages(chapter_id, work) do
      {:ok,
       NovelApplication.MaterialPage.version(
         {material_version(chapter), chapter_attributions(records)}
       )}
    end
  end

  defp chapter_attributions(records) do
    rows =
      for %{basis: %{"author_source" => _}, state: state, passage: passage, location: location} =
            record <- records do
        passage
        |> Map.take(~w(ref name quote quote_ordinal anchor_quote source_name))
        |> Map.merge(%{
          "state" => Atom.to_string(state),
          "segment_ref" => location.segment_ref,
          "author_statement" => record.basis["correction"]
        })
      end

    # 只提供实际作者纠正，不把自动整理的普通经历全部塞进正文。
    Enum.sort_by(rows, &{&1["ref"], &1["state"]})
  end

  @doc "Read the past working design linked to an adopted manuscript, never as current outline or prose basis."
  def working_design_observation(work, args, call_id) do
    chapter_id = resolve_chapter_id(work, args)

    with {:ok, chapter} <-
           (chapter_id && chapter_content(chapter_id, work)) || {:error, :not_found},
         :ok <- validate_read_chapter_selector(chapter, args) do
      historical = AdoptionRepository.chapter_working_design(work, chapter.id)

      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         source_refs: [],
         content: %{
           "material_kind" => "historical_working_design",
           "chapter_ref" => "chapter:" <> chapter.id,
           "working_design" => historical,
           "summary" =>
             if(historical,
               do: "这是与该章一份已入书稿件关联的历史工作设计，并非当前正式大纲或实际正文事实。",
               else: "该章已入书稿件没有可回查的工作设计关联；不可推断当时没有在推理中规划。"
             )
         }
       }}
    end
  end

  defp page_coverage(offset, returned, total),
    do: %{
      "kind" => "character_range",
      "offset" => offset,
      "returned" => returned,
      "total" => total
    }

  @doc "An explicit identity and explicit ordinal must describe the same actual read target."
  def validate_read_chapter_selector(chapter, %{"chapter_seq" => seq})
      when is_integer(seq) and seq > 0 do
    if chapter.chapter_seq_complete and seq == chapter.seq,
      do: :ok,
      else: {:error, {:chapter_selector_conflict, "#{chapter.position_label} #{chapter.title}"}}
  end

  def validate_read_chapter_selector(_chapter, %{"chapter_seq" => _}),
    do: {:error, :invalid_chapter_seq}

  def validate_read_chapter_selector(_chapter, _args), do: :ok

  defp resolve_chapter_id(work_id, args) do
    cond do
      is_binary(args["chapter_id"]) and args["chapter_id"] != "" ->
        args["chapter_id"]

      is_integer(args["chapter_seq"]) and args["chapter_seq"] > 0 ->
        seq = args["chapter_seq"]

        work_id
        |> chapter_directory()
        |> Enum.find(&(&1.seq == seq and &1.chapter_seq_complete and is_binary(&1.id)))
        |> case do
          %{id: id} -> id
          _ -> nil
        end

      true ->
        nil
    end
  end

  @doc "Current supplied chapter material version, shared by reads and creation qualification."
  def material_version(chapter) do
    material =
      {chapter.base_hash, chapter.seq, Map.get(chapter, :chapter_seq_complete),
       Map.get(chapter, :slot_ref), Map.get(chapter, :volume_ref),
       Map.get(chapter, :scene_positions), chapter.title, chapter.summary,
       Map.get(chapter, :design_presence), Enum.map(chapter.scenes, &{&1.id, &1.seq})}

    :crypto.hash(:sha256, :erlang.term_to_binary(material, [:deterministic]))
    |> Base.encode16(case: :lower)
  end

  @spec accepted_chapter_prose(String.t(), String.t() | pos_integer()) :: String.t()
  def accepted_chapter_prose(work_id, ref),
    do: ReadingProjectionRepo.accepted_chapter_prose(work_id, ref)

  @spec chapter_directory(String.t()) :: [map()]
  def chapter_directory(work_id) when is_binary(work_id),
    do: ReadingProjectionRepo.chapter_directory(work_id)

  @doc "Position metadata is not prose and does not infer a current writing target."
  def position_snapshot(work_id), do: ReadingProjectionRepo.position_snapshot(work_id)

  defdelegate relative_position(snapshot, target_ref), to: ReadingProjectionRepo
  defdelegate position_basis(facts, expected_seq \\ nil), to: ReadingProjectionRepo
  defdelegate verify_position_basis(snapshot, basis), to: ReadingProjectionRepo
  defdelegate verify_prose_position(work_id, basis), to: ReadingProjectionRepo
end

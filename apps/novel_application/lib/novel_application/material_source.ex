defmodule NovelApplication.MaterialSource do
  @moduledoc "一项真实材料的身份、当前版本和重新读取的路径。只有应用做过的只读查询可以生成导航。"
  alias NovelApplication.{
    WorkArchiveService,
    MaterialPage,
    StoryTimeTool,
    ReadingProjectionService
  }

  alias NovelPersistence.{AdoptionRepository, ProseSearchRepo, WorkDecisionRepo}
  alias NovelDomain.{CharacterPassage, ProseCandidate, WorkDecision}
  alias NovelCommon.RequestIR.Observation
  @profile_edit NovelDomain.WorkProfileEdit.type()
  @decision_tools WorkDecision.tools()
  @passage_tool NovelDomain.CharacterPassage.tool()
  @decision_facet WorkDecision.facet()
  @passage_facet CharacterPassage.facet()
  @kind WorkDecision.kind()
  @adjust WorkDecision.adjust_operation()

  @doc "可变观察的实际来源键；历史会话原文及候选回执不属于当前作品事实。"
  def key(%{content: %{"tool" => tool, "selector" => selector}})
      when tool in ["find_characters", "read_character_profile", "read_character_experiences"],
      do: {:character_read, tool, selector}

  def key(%{content: %{"tool" => "read_world_rules", "selector" => selector}}),
    do: {:world_rule, selector}

  def key(%{content: %{"tool" => "read_writing_rules", "selector" => selector}}),
    do: {:writing_rule, selector}

  def key(%{content: %{"tool" => "read_author_decisions", "selector" => selector}}),
    do: {:author_decisions, selector}

  def key(%{content: %{"tool" => tool}, source_refs: [_ | _] = refs})
      when tool in @decision_tools,
      do: {:work_decisions, Enum.map(refs, & &1["ref"])}

  # 历史已持久化的旧观察只提供新入口的重读定位，不再执行旧 read_archive facet。
  def key(%{content: %{"tool" => "read_archive", "facet" => @passage_facet} = content}) do
    selector = if content["target_ref"], do: %{"chapter_ref" => content["target_ref"]}, else: %{}
    {:character_read, "read_character_experiences", selector}
  end

  def key(%{content: %{"tool" => "read_archive", "facet" => facet} = content})
      when facet in ["outline", "structure", "chapters"],
      do: {:archive, facet, content["target_ref"]}

  def key(%{content: %{"tool" => "read_archive", "facet" => facet}})
      when facet not in ~w(decisions later characters),
      do: {:archive, facet}

  def key(%{content: %{"tool" => @passage_tool, "operation" => _}}), do: nil

  def key(%{content: %{"tool" => @passage_tool, "chapter_id" => id} = note}),
    do:
      {:character_passage, id,
       Map.take(note, ~w(name event quote chapter_id source_hash segment_ref context_basis))}

  def key(%{content: %{"tool" => "read_chapter", "chapter_id" => id, "prose_version" => _}}),
    do: {:chapter_context, id}

  def key(%{content: %{"tool" => "read_chapter", "chapter_id" => id}}), do: {:chapter, id}

  def key(%{content: %{"tool" => "read_delivery", "view" => view}})
      when view in ~w(selection sources result), do: nil

  def key(%{content: %{"tool" => "read_delivery", "decision_state" => state}})
      when state != "pending",
      do: nil

  def key(%{
        content: %{
          "tool" => "read_delivery",
          "material_kind" => "delivery_original",
          "artifact_ref" => ref,
          "source_session_id" => origin_session,
          "version_ref" => version,
          "edit_source" => source
        }
      }),
      do: {:structured_delivery, ref, source["session_id"] || origin_session, version}

  def key(%{
        content: %{
          "tool" => "read_delivery",
          "material_kind" => "delivery_original",
          "artifact_ref" => ref
        }
      }),
      do: {:delivery, ref}

  def key(%{
        content: %{
          "tool" => "read_delivery",
          "artifact_ref" => ref,
          "edit_source" => %{"session_id" => session},
          "base_hash" => hash
        }
      }),
      do: {:prose_edit, ref, session, hash}

  def key(%{content: %{"tool" => "read_delivery", "artifact_ref" => ref}}),
    do: {:prose_candidate, ref}

  def key(%{
        content: %{"tool" => "analyze_story_time", "source_dependencies" => dependencies}
      }),
      do: {:story_time, dependencies}

  def key(%{content: %{"tool" => "search_prose"} = content}),
    do:
      {:prose_search,
       Map.take(
         content["selector"] || content,
         ~w(query limit volume_ref from_chapter_seq to_chapter_seq)
       )}

  def key(_), do: nil

  @doc "按实际读口核定当前来源版本；搜索资格核定不触发派生索引写入。"
  def version(work_id, {:character_read, tool, selector}),
    do: NovelApplication.CharacterRead.version(work_id, tool, selector)

  def version(work_id, {:world_rule, selector}),
    do: NovelApplication.WorldRuleRead.version(work_id, selector)

  def version(work_id, {:writing_rule, selector}),
    do: NovelApplication.WritingRuleRead.version(work_id, selector)

  def version(work_id, {:author_decisions, selector}),
    do: NovelApplication.AuthorDecisionRead.version(work_id, selector)

  def version(work_id, {:work_decisions, ids}) do
    refs =
      for id <- ids,
          item = WorkDecisionRepo.find(work_id, id),
          do: %{"ref" => id, "material_version" => item.version}

    {:ok, MaterialPage.version(refs)}
  end

  # Background review still reads the internal archive snapshot by exact person reference.
  def version(work_id, {:archive, facet, target_ref})
      when facet in ["outline", "structure", "chapters", @decision_facet],
      do: WorkArchiveService.source_version(work_id, facet, target_ref)

  def version(work_id, {:archive, facet}),
    do: WorkArchiveService.source_version(work_id, facet)

  def version(work_id, {:chapter_context, id}),
    do: ReadingProjectionService.authoring_material_version(work_id, id)

  def version(work_id, {:chapter, id}) do
    with {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work_id),
         do: {:ok, ReadingProjectionService.material_version(chapter)}
  end

  def version(work_id, {:character_passage, id, note}) do
    with {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work_id),
         [passage] <- CharacterPassage.project(chapter, [note]),
         {:ok, records} <-
           NovelPersistence.ReadingProjectionRepo.character_passage_records(work_id, id) do
      version = ReadingProjectionService.material_version(chapter)

      case Enum.find(records, &(&1.passage["ref"] == passage["ref"])) do
        %{state: :rejected} ->
          {:ok, "rejected:" <> version}

        %{state: :active, passage: current} ->
          if current["event"] == passage["event"],
            do: {:ok, version},
            else: {:ok, "summary_changed:" <> version}

        nil ->
          {:ok, version}
      end
    else
      _ -> {:error, :passage_unavailable}
    end
  end

  def version(work_id, {:structured_delivery, ref, session, short}) do
    with {:ok, _, _, selected} <-
           NovelApplication.DeliveryRead.pending_structured_version(work_id, ref, session, short),
         {:ok, page} <- WorkArchiveService.delivery_detail_page(selected, 0) do
      {:ok, page.source_version}
    else
      _ -> {:error, :candidate_detail_unavailable}
    end
  end

  def version(work_id, {:delivery, "artifact:" <> id}) do
    with {:ok, %{"pending" => true} = entry} <- AdoptionRepository.delivery_original(work_id, id),
         {:ok, page} <- WorkArchiveService.delivery_detail_page(entry, 0) do
      {:ok, page.source_version}
    else
      _ -> {:error, :candidate_detail_unavailable}
    end
  end

  def version(work_id, {:prose_edit, ref, session, hash}) do
    with {:ok, entry} <- candidate_source(work_id, ref),
         {:ok, _} <- AdoptionRepository.prose_version(work_id, session, entry, hash),
         do: {:ok, hash}
  end

  def version(work_id, {:prose_candidate, ref}) do
    with {:ok, entry} <- candidate_source(work_id, ref),
         {:ok, _, version} <- candidate_material(entry),
         do: {:ok, version}
  end

  def version(work_id, {:story_time, dependencies}),
    do: StoryTimeTool.source_version(work_id, dependencies, &version/2)

  def version(work_id, {:prose_search, selector}),
    do:
      ProseSearchRepo.source_version(
        work_id,
        Map.take(selector, ~w(volume_ref from_chapter_seq to_chapter_seq))
      )

  @doc "版本变化提示来自实际观察。已有同源新版时，不再引导重复查询。"
  def changes(messages, work, resolve) do
    messages
    |> Enum.group_by(&key/1)
    |> Map.delete(nil)
    |> Enum.reduce({%{}, []}, fn {source, readings}, {coverage, routes} ->
      current =
        if Enum.any?(readings, &is_binary(Observation.source_version(&1))),
          do: resolve.(work, source),
          else: :unverified

      revoked =
        for read <- readings,
            status = status(read, current),
            ref = Observation.identity(read),
            into: %{},
            do: {ref, %{"status" => status}}

      paths =
        if map_size(revoked) == length(readings) and match?({:ok, _}, current),
          do: Enum.flat_map(readings, &reread(source, &1.content)),
          else: []

      {Map.merge(coverage, revoked), Enum.uniq(paths ++ routes)}
    end)
  end

  defp status(read, {:ok, current}) when is_binary(current) do
    case Observation.source_version(read) do
      ^current -> nil
      prior when is_binary(prior) -> "stale"
      _ -> "unavailable"
    end
  end

  defp status(_, _), do: "unavailable"

  @doc "Resolve identity and pending status. Each operation checks its own material requirements."
  def candidate_source(work_id, "artifact:" <> id) when id != "",
    do: AdoptionRepository.pending_prose_candidate(work_id, id)

  def candidate_source(_, _), do: {:error, :candidate_revision_unavailable}

  @doc "原稿读取与历史复核共用同一材料和版本，不按正式正文变化重算底稿。"
  def candidate_material(%{"payload" => %{"mode" => "replace_segments"} = payload} = entry) do
    if ProseCandidate.qualified?(payload) do
      changes = %{
        "chapter_id" => payload["chapter_id"],
        "chapter_base_hash" => payload["base_hash"],
        "items" =>
          Enum.map(
            payload["items"],
            &Map.take(&1, ~w(item_id scene_seq operation target_segment_refs before body))
          )
      }

      facts = [%{"ref" => "artifact:" <> entry["artifact_id"], "data" => changes}]
      {:ok, {:changes, facts}, MaterialPage.version(facts)}
    else
      {:error, :invalid_prose_candidate}
    end
  end

  def candidate_material(%{"payload" => %{"mode" => "format_only"} = payload}) do
    if ProseCandidate.qualified?(payload) do
      {:ok, {:preview, payload["formatting_preview"]}, payload["preview_hash"]}
    else
      {:error, :invalid_prose_candidate}
    end
  end

  def candidate_material(entry) do
    with {:ok, body} <- ProseCandidate.revision_body(entry["payload"]),
         do: {:ok, {:body, body}, NovelDomain.CandidateVersion.prose_hash(entry)}
  end

  @doc "已提交的作者动作只说明变化；当前内容由普通档案读取提供。"
  def guide(%{"material_kind" => @kind, "target_ref" => ref, "operation" => @adjust} = fact),
    do:
      Map.put(
        fact,
        "reread",
        WorkArchiveService.archive_path(@decision_facet, ref)
      )

  def guide(%{"material_kind" => @kind} = fact),
    do: Map.put(fact, "reread", archive(WorkDecision.facet()))

  def guide(%{"material_kind" => "recorded_resolution"} = fact) do
    case NovelDomain.AuthorActionInput.delivery_state(fact) do
      "fulfilled_elsewhere" ->
        summary =
          case get_in(fact, ["fulfillment_source", "material_kind"]) do
            @profile_edit -> "作者直接保存的作品资料已兑现整份旧稿。没有采用这份稿。"
            "committed_action" -> "另一次正式稿件操作兑现了整份旧稿。没有采用这份稿。"
            _ -> "另有真实提交兑现了整份旧稿，不代表作者采用此稿。"
          end

        fact
        |> Map.delete("outcome")
        |> Map.put("decision_state", "fulfilled_elsewhere")
        |> Map.put("summary", summary)

      _ ->
        fact
    end
  end

  def guide(fact), do: fact

  def chapter_path(id), do: path("read_chapter", %{"chapter_id" => id})

  defp reread({:character_read, tool, selector}, _), do: [path(tool, selector)]

  defp reread({:world_rule, selector}, _), do: [path("read_world_rules", selector)]

  defp reread({:writing_rule, selector}, _), do: [path("read_writing_rules", selector)]

  defp reread({:author_decisions, selector}, _),
    do: [NovelApplication.AuthorDecisionRead.path(selector)]

  defp reread({:archive, facet}, _), do: [archive(facet)]
  defp reread({:archive, facet, nil}, _), do: [archive(facet)]

  defp reread({:archive, facet, target}, _),
    do: [WorkArchiveService.archive_path(facet, target)]

  defp reread({:work_decisions, _}, _), do: [archive(WorkDecision.facet())]
  defp reread({:chapter, id}, _), do: [chapter_path(id)]
  defp reread({:chapter_context, id}, _), do: [chapter_path(id)]

  defp reread({:character_passage, id, _}, _),
    do: [
      path("read_character_experiences", %{"chapter_ref" => "chapter:" <> id}),
      chapter_path(id)
    ]

  defp reread({:structured_delivery, ref, _, version}, _),
    do: [path("read_delivery", %{"artifact_ref" => ref, "version_ref" => version})]

  defp reread({:delivery, ref}, _),
    do: [path("read_delivery", %{"artifact_ref" => ref})]

  defp reread({:prose_edit, ref, _, hash}, _),
    do: [
      path("read_delivery", %{
        "artifact_ref" => ref,
        "version_ref" => NovelApplication.DeliveryRead.version_ref(ref, hash)
      })
    ]

  defp reread({:prose_candidate, ref}, _),
    do: [path("read_delivery", %{"artifact_ref" => ref})]

  defp reread({:prose_search, selector}, _), do: [path("search_prose", selector)]
  defp reread({:story_time, deps}, _), do: Enum.flat_map(deps, &dependency/1)
  defp reread(_, _), do: []
  defp dependency("chapter:" <> id), do: reread({:chapter, id}, %{})
  defp dependency("artifact:" <> _ = ref), do: reread({:prose_candidate, ref}, %{})
  defp dependency(_), do: []
  defp archive(facet), do: WorkArchiveService.archive_path(facet)
  defp path(tool, args), do: %{"tool" => tool, "arguments" => args}
end

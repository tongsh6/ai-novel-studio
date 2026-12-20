defmodule NovelApplication.WorkArchiveService do
  @moduledoc """
  作品档案只读边界：供档案面板与主 Agent 的 `read_archive` 工具共用，严格按 `work_id` 隔离。
  """

  alias NovelApplication.{MaterialPage, ReadingProjectionService, StructureMaterial}
  alias NovelDomain.Outline
  alias NovelCommon.RequestIR
  alias NovelPersistence.Schemas.Character

  alias NovelPersistence.{
    AdoptionRepository,
    CreativeMaterialRepo,
    WorkArchiveRepo,
    WorkStructureRepo
  }

  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo
  @decisions WorkDecision.facet()
  @later WorkDecision.later_facet()
  @passages NovelDomain.CharacterPassage.facet()
  @facets [
    @later,
    @passages,
    @decisions
    | ~w(profile structure chapters characters foreshadowing rules stats outline pending)
  ]
  @asset_facets ~w(characters rules foreshadowing)

  @spec facets() :: [String.t()]
  def facets, do: @facets

  @doc "当前有效的作者决定，历史会话只能查看。"
  def decisions(work_id, session_id, selection) do
    writable =
      match?(
        %{status: "ACTIVE"},
        NovelPersistence.WorkSessionRepo.get_by_work(work_id, session_id)
      )

    WorkDecisionRepo.read(work_id, selection, writable)
  end

  def decision_source(work_id, revision), do: WorkDecisionRepo.source(work_id, revision)

  def overview(work_id, session_id) do
    profile = WorkArchiveRepo.profile(work_id, :overview)

    actions =
      case NovelPersistence.WorkSessionRepo.get_by_work(work_id, session_id) do
        %{status: "ACTIVE"} -> [NovelDomain.WorkProfileEdit.offer(profile)]
        _ -> []
      end

    profile
    |> Map.put(:available_actions, actions)
    |> Map.put(:last_created_at, NovelPersistence.InteractionRepo.last_creation(work_id))
  end

  def cover(work_id), do: WorkArchiveRepo.cover(work_id)

  @spec profile(String.t()) :: map()
  def profile(work_id) when is_binary(work_id), do: WorkArchiveRepo.profile(work_id)

  @doc "按书稿顺序定位名字。与当前人物和作者取舍独立，不从字面推断身份。"
  def mentions(work_id, query, cursor) do
    NovelPersistence.ProseSearchRepo.mentions(work_id, query, cursor)
  end

  defdelegate character_passages(work_id), to: NovelPersistence.ReadingProjectionRepo

  @doc "作者和模型共用已确认的人物编号。正式小传独立读取。"
  def character_directory(work_id) do
    %{
      work_id: work_id,
      profiles: characters(work_id),
      settings: WorkDecisionRepo.person_settings(work_id)
    }
  end

  @spec characters(String.t()) :: [map()]
  def characters(work_id) when is_binary(work_id), do: WorkArchiveRepo.characters(work_id)

  @spec foreshadowing(String.t()) :: [map()]
  def foreshadowing(work_id) when is_binary(work_id), do: WorkArchiveRepo.foreshadowing(work_id)

  @spec rules(String.t()) :: [map()]
  def rules(work_id) when is_binary(work_id), do: WorkArchiveRepo.rules(work_id)

  @spec stats(String.t()) :: map()
  def stats(work_id) when is_binary(work_id), do: WorkArchiveRepo.stats(work_id)

  @doc "档案导航入口，读取新材料与提示重新核对共用。"
  def archive_path(facet), do: %{"tool" => "read_archive", "arguments" => %{"facet" => facet}}

  def archive_path(facet, ref), do: put_in(archive_path(facet), ["arguments", "target_ref"], ref)

  defp decision_sources(settled, later) do
    for {facet, count, meaning} <- [
          {@decisions, settled, "本书已有作者决定，可能尚未写入正文。核对作者已定的安排时请查这里。"},
          {@later, later, "作者明确推迟的选择。查证当前目标是否必须先解决其中一项。"}
        ],
        count > 0 do
      Map.merge(archive_path(facet), %{"count" => count, "meaning" => meaning})
    end
  end

  @doc "Current work navigation facts, not a literary source or a writing target."
  def creation_overview(work_id) do
    with {:ok, overview} <- WorkArchiveRepo.creation_overview(work_id) do
      sources =
        decision_sources(
          WorkDecisionRepo.count(work_id),
          WorkDecisionRepo.later_count(work_id)
        )

      {:ok, overview |> Map.put(:decision_sources, sources) |> outline_navigation(work_id)}
    end
  end

  defp outline_navigation(overview, work_id) do
    case Map.pop!(overview, :has_main_outline) do
      {false, rest} ->
        rest

      {true, rest} ->
        source =
          archive_path("outline", Outline.main_ref(%{work_id: work_id}))
          |> Map.put("meaning", "已有正式全书大纲。起稿或续写时查阅主线和揭示顺序，区分计划与正文已经发生的事。")

        Map.put(rest, :outline_source, source)
    end
  end

  defp pending_candidates(work_id) do
    AdoptionRepository.inbox(work_id).deliveries
    |> Enum.filter(& &1["pending"])
  end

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
         {:ok, page} <- fact_page(entries, offset) do
      {:ok, Map.merge(page, %{facet: facet, work_id: work_id})}
    end
  end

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

  def read(work_id, @decisions, offset, target) when is_binary(target) do
    with {:ok, items} <- WorkDecisionRepo.selected(work_id, target),
         {:ok, page} <- fact_page(Enum.map(items, &WorkDecision.material/1), offset) do
      {:ok, Map.merge(page, %{facet: @decisions, work_id: work_id, target_ref: target})}
    end
  end

  def read(work_id, "pending", offset, "artifact:" <> id = target_ref) when id != "" do
    with {:ok, candidate} <- AdoptionRepository.pending_creative_candidate(work_id, id),
         {:ok, page} <- pending_detail_page(candidate, offset) do
      {:ok, Map.merge(page, %{facet: "pending", work_id: work_id, target_ref: target_ref})}
    end
  end

  def read(work_id, facet, offset, nil), do: read(work_id, facet, offset)
  def read(_, facet, _, _) when facet in @facets, do: {:error, :invalid_archive_target}
  def read(_, facet, _, _), do: {:error, {:unknown_facet, facet, @facets}}

  def position_page(snapshot, nil, offset), do: fact_page(chapter_entries(snapshot), offset)

  def position_page(snapshot, target, offset) do
    with {:ok, facts} <- ReadingProjectionService.relative_position(snapshot, target) do
      c = facts.target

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

      fact_page([fact(c.ref, metadata)], offset)
    end
  end

  def structure_page(snapshot, target_ref, offset) do
    with {:ok, entries} <- StructureMaterial.entries(snapshot, target_ref),
         do: fact_page(Enum.map(entries, &fact(&1.ref, Map.delete(&1, :ref))), offset)
  end

  def outline_page(snapshot, nil, offset) do
    fact_page(Enum.map(Outline.directory(snapshot), &fact(&1.ref, Map.delete(&1, :ref))), offset)
  end

  def outline_page(snapshot, target_ref, offset) do
    with {:ok, material} <- Outline.material(snapshot, target_ref),
         object =
           fact(material.ref, Map.drop(material, [:ref, :version]))
           |> Map.put("material_version", material.version),
         {:ok, page} <- fact_page([object], offset) do
      {:ok, %{page | source_version: material.version}}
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

  def source_version(work_id, @decisions, target) when is_binary(target) do
    with {:ok, page} <- read(work_id, @decisions, 0, target), do: {:ok, page.source_version}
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

  def later_entries(work_id) do
    Enum.map(WorkDecisionRepo.deferred(work_id), &WorkDecision.later_entry/1)
  end

  defp snapshot(work_id, facet) do
    case String.trim(facet) do
      @passages ->
        with {:ok, notes} <- character_passages(work_id) do
          {:ok, notes |> Enum.chunk_by(& &1["chapter_id"]) |> Enum.map(&passage_source/1)}
        end

      @later ->
        {:ok, later_entries(work_id)}

      @decisions ->
        {:ok, Enum.map(WorkDecisionRepo.all(work_id), &WorkDecision.material/1)}

      f when f in @asset_facets ->
        entries =
          case f do
            "characters" -> character_entries(character_directory(work_id))
            "rules" -> asset_entries(f, rules(work_id))
            "foreshadowing" -> asset_entries(f, foreshadowing(work_id))
          end

        if entries == [] and not match?(%{id: ^work_id}, profile(work_id)),
          do: {:error, :work_not_found},
          else: {:ok, entries}

      "profile" ->
        case profile(work_id) do
          %{id: ^work_id} = p -> {:ok, [profile_fact(p)]}
          _ -> {:error, :work_not_found}
        end

      "stats" ->
        if match?(%{id: ^work_id}, profile(work_id)) do
          data =
            Map.take(
              stats(work_id),
              ~w(words_total words_today volumes volume_positions chapters chapter_positions chapters_with_prose empty_chapter_positions unknown_volume_positions characters memory_items)a
            )

          {:ok, [fact("archive:stats", data)]}
        else
          {:error, :work_not_found}
        end

      "pending" ->
        if match?(%{id: ^work_id}, profile(work_id)),
          do: {:ok, pending_entries(pending_candidates(work_id))},
          else: {:error, :work_not_found}

      other ->
        {:error, {:unknown_facet, other, @facets}}
    end
  end

  # 模型需要从章节回查原文。屏幕定位和片段去重用的内部标识不参与这次交付。
  defp passage_source([first | _] = notes) do
    data =
      first
      |> Map.take(~w(title position_label))
      |> Map.put("passages", Enum.map(notes, &Map.take(&1, ~w(name event quote))))

    fact("chapter:" <> first["chapter_id"], data)
  end

  @doc "The existing profile's versioned literary values, without rendered labels."
  def profile_fact(profile) do
    fact("archive:profile", CreativeMaterialRepo.profile_values(profile))
    |> Map.put("material_version", CreativeMaterialRepo.version("profile", profile))
  end

  defp fact(ref, data), do: %{"ref" => ref, "data" => RequestIR.json_value(data)}

  defp character_entries(%{profiles: profiles, settings: settings}) do
    profiled = MapSet.new(profiles, & &1.id)

    identities =
      for row <- settings, not MapSet.member?(profiled, row.id) do
        data = %{
          "name" => row.name,
          "profile_state" => "unwritten",
          "decision_count" => row.count
        }

        data = if row.sketch, do: Map.put(data, "derived_summary", row.sketch), else: data
        fact(NovelDomain.WorkDecisionSubject.character_ref(row.id), data)
      end

    asset_entries("characters", profiles) ++ identities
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

  @doc "Supply whole independent facts; only large objects use local field fragments."
  def fact_page(entries, offset) when is_integer(offset) and offset >= 0 do
    case MaterialPage.page(entries, offset) do
      {:ok, page} ->
        facts = page.entries
        refs = for %{"data" => _} = fact <- facts, do: Map.take(fact, ["ref", "material_version"])

        {:ok,
         page
         |> Map.delete(:entries)
         |> Map.merge(%{
           facts: facts,
           refs: refs,
           source_version: version(entries)
         })}

      {:error, :material_entry_too_large} ->
        {:error, :archive_fact_too_large}

      error ->
        error
    end
  end

  defp version(entries), do: MaterialPage.version(entries)

  @doc "Ordered chapter progress material, using actual current draft metadata, not design or prose text."
  def chapter_entries(%{volumes: volumes}) do
    Enum.flat_map(volumes, fn volume ->
      volume_ref = if volume.id, do: "volume:#{volume.id}"

      [
        fact(volume_ref || volume.slot_ref, %{
          title: volume.title,
          position_label: volume.position_label,
          volume_seq: volume.seq,
          slot_ref: volume.slot_ref,
          object_ref: volume_ref,
          occupancy: to_string(volume.occupancy),
          children_known: volume.children_known
        })
        | Enum.map(volume.chapters, &fact(&1.ref, chapter_metadata(&1)))
      ]
    end)
  end

  defp chapter_metadata(c) do
    %{
      title: c.title,
      position_label: c.position_label,
      chapter_seq: c.seq,
      chapter_seq_complete: c.chapter_seq_complete,
      volume_ref: c.volume_ref,
      slot_ref: c.slot_ref,
      object_ref: if(c.id, do: c.ref),
      occupancy: to_string(c.occupancy),
      has_prose: c.has_prose,
      scene_coverage: c.scene_coverage
    }
  end

  @doc "Page the original pending structured idea, explicitly not a canon material."
  def pending_detail_page(candidate, offset) do
    fact_page([fact("artifact:" <> candidate["artifact_id"], pending_data(candidate))], offset)
  end

  # 与采纳事务共用收件箱核定的重议事实，动作及操作身份留在服务端。
  defp pending_data(candidate) do
    {effects, data} = Map.pop(candidate, "eligible_effects", [])

    case Enum.find(effects, fn effect ->
           effect["action_type"] in ["accept", "edit_then_accept"] and
             is_binary(effect["discussion_reason"])
         end) do
      nil -> data
      review -> Map.merge(data, Map.take(review, ~w(discussion_reason changed_scopes)))
    end
  end

  @doc "The work-wide pending directory in inbox delivery order; preserve actual candidate identity, not full payload."
  def pending_entries(entries) do
    entries
    |> Enum.sort_by(&if(is_binary(&1["discussion_only_reason"]), do: 1, else: 0))
    |> Enum.map(fn candidate ->
      payload = candidate["payload"] || %{}
      ref = "artifact:" <> candidate["artifact_id"]

      data =
        candidate
        |> pending_data()
        |> Map.take(
          ~w(artifact_type pending outcome title draft_number source_session_id source_turn_ref source_delivered_at discussion_reason changed_scopes discussion_only_reason revision_source discussion_source comparison_source)
        )
        |> Map.merge(%{
          "decision_group_ref" => candidate["decision_group_ref"] || ref,
          "chapter_seq_at_proposal" =>
            if(payload["chapter_seq_complete"] == true, do: payload["chapter_seq"]),
          "chapter_title" => payload["chapter_title"],
          "scene_title" => payload["scene_title"],
          "mode" => payload["mode"]
        })

      data =
        case candidate["character_confirmation"] do
          nil ->
            data

          progress ->
            Map.put(
              data,
              "character_confirmation",
              Map.take(progress, ~w(confirmation_ref status author_input_ref))
            )
        end

      fact(ref, data)
    end)
  end
end

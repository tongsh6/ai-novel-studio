defmodule NovelPersistence.ReadingProjectionRepo do
  @moduledoc """
  同一正式阅读事实源：由实际卷章场位置决定归属、可达性和顺序，
  由实际 scene_id 的最高已采纳 draft 决定正文。目录、阅读、检索、
  导出消费同一投影。空位置没有内容对象。
  """

  import Ecto.Query

  alias NovelDomain.{
    AuthorActionInput,
    Outline,
    ProseDocument,
    ProseText,
    ProseWordCount,
    StructureProposal,
    WorkStructure
  }

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.{Repo, WorkStructureRepo}
  alias NovelPersistence.Schemas.{Draft, Work}

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

  @doc "从同一数据库读取事务取得实际目录和可达章节正文。"
  def snapshot(work_id) do
    read_transaction(fn ->
      with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
           {:ok, directory} <- WorkStructure.slot_directory(state) do
        drafts = latest_drafts(state.work_id, reachable_scene_ids(directory))
        work = Repo.get!(Work, state.work_id)
        project(state, drafts, work.title)
      end
    end)
  end

  @spec toc(String.t()) :: map()
  def toc(work_id) do
    case snapshot(work_id) do
      {:ok, %{toc: toc}} -> toc
      {:error, reason} -> raise "cannot read authoritative structure: #{inspect(reason)}"
    end
  end

  @doc "定点对象读取；脱挂章仍可按真实对象身份读，不冒充当前章号。"
  def chapter_content(chapter_id, work_id) when is_binary(chapter_id) and is_binary(work_id) do
    with {:ok, id} <- Ecto.UUID.cast(chapter_id),
         {:ok, chapters} <- selected_chapters(work_id, [id], &with_scene_owner/2),
         {:ok, chapter} <- Map.fetch(chapters, id) do
      {:ok, chapter}
    else
      :error -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  # 仅定点读取无场景的挂接章需要证明首场位置，与章内容共用一次结构快照。
  defp with_scene_owner(%{reachable: true, scene_positions: []} = chapter, state),
    do: Map.put(chapter, :owner_path, StructureProposal.owner_path(state, {:chapter, chapter.id}))

  defp with_scene_owner(chapter, _), do: chapter

  @doc "一次读取待裁决稿涉及的章，同章各稿共用与实际写入一致的正文版本。"
  def chapter_base_hashes(_work_id, []), do: %{}

  def chapter_base_hashes(work_id, ids) do
    case selected_chapters(work_id, ids, fn chapter, _ -> chapter.base_hash end) do
      {:ok, versions} -> versions
      {:error, _} -> %{}
    end
  end

  defp selected_chapters(work_id, ids, select_value) do
    read_transaction(fn ->
      with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
           {:ok, directory} <- WorkStructure.slot_directory(state) do
        {:ok, chapter_subset(state, directory, ids, &select_value.(&1, state))}
      end
    end)
  end

  @doc "同一快照内先确定全部可读章位和稿件版本，正文只装入本页。"
  def prose_window(work_id, offset, size) do
    read_transaction(fn ->
      with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
           {:ok, directory} <- WorkStructure.slot_directory(state) do
        metadata = latest_draft_metadata(state.work_id, reachable_scene_ids(directory))
        positions = project_positions(directory, metadata)
        chapters = for v <- positions.volumes, ch <- v.chapters, ch.has_prose, do: ch
        ids = chapters |> Enum.slice(offset, size) |> Enum.map(& &1.id)
        bodies = chapter_subset(state, directory, ids, & &1)
        {:ok, %{positions: chapters, chapters: Enum.map(ids, &Map.fetch!(bodies, &1))}}
      end
    end)
  end

  @doc "按当前书稿倒序重核选段。查过名字不算整理过，未挂接章节不进入书中经历。"
  def character_passages(work_id) do
    with {:ok, records} <- character_passage_records(work_id) do
      {:ok, for(%{state: :active, passage: passage} <- records, do: passage)}
    end
  end

  def character_passage_records(work_id) do
    read_transaction(fn ->
      notes =
        recorded_passages(work_id, nil) ++
          background_passages(work_id, nil)

      current_passages(work_id, Enum.group_by(notes, & &1["chapter_id"]))
    end)
  end

  @doc "只重核命中现有选段称呼的章；原文称呼并非人物身份，不把纠正后的归属当成原字。"
  def character_name_clues(_, nil), do: {:ok, []}

  def character_name_clues(work, query) when is_binary(query) do
    read_transaction(fn ->
      notes = recorded_passages(work, nil) ++ background_passages(work, nil)

      by_chapter =
        notes
        |> Enum.group_by(& &1["chapter_id"])
        |> Map.filter(fn {_chapter, items} ->
          Enum.any?(items, fn note ->
            is_binary(note["name"]) and String.contains?(note["name"], query)
          end)
        end)

      with {:ok, records} <- current_passages(work, by_chapter) do
        clues =
          for %{passage: passage} <- records,
              name = passage["source_name"] || passage["name"],
              is_binary(name) and String.contains?(name, query) do
            %{
              "ref" => passage["ref"],
              "data" => %{
                "name" => name,
                "chapter_ref" => "chapter:" <> passage["chapter_id"],
                "title" => passage["title"],
                "position_label" => passage["position_label"],
                "source_hash" => passage["source_hash"]
              }
            }
          end

        {:ok, Enum.uniq_by(clues, & &1["ref"])}
      end
    end)
  end

  @doc "指定正式章的当前经历，不扫描其他章的归属。"
  def character_passage_records(work_id, chapter_id) do
    with {:ok, {%{reachable: true}, records}} <- chapter_with_passages(chapter_id, work_id) do
      {:ok, records}
    else
      {:ok, _} -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  @doc "同一只读快照读取一章正文及该章人物归属；供主创作材料使用。"
  def chapter_with_passages(chapter_id, work_id) do
    read_transaction(fn ->
      with {:ok, chapter} <- chapter_content(chapter_id, work_id) do
        notes = recorded_passages(work_id, chapter_id) ++ background_passages(work_id, chapter_id)
        {:ok, {chapter, NovelDomain.CharacterPassage.adjudicate(chapter, notes)}}
      end
    end)
  end

  # 仅投影已提交的选段工具结果，候选与讨论不作为整理记录。
  defp background_passages(work_id, nil), do: NovelPersistence.ReviewFindings.passages(work_id)

  defp background_passages(work_id, chapter_id) do
    case NovelPersistence.ReviewFindings.for_target(work_id, "chapter:" <> chapter_id) do
      %{result: %{"passages" => passages}} -> passages
      _ -> []
    end
  end

  defp recorded_passages(work_id, chapter_id) do
    rows =
      Repo.query!(
        """
        SELECT json_extract(b.value,'$.content')
        FROM authoring_session_messages AS m, json_each(m.message,'$.blocks') AS b
        WHERE m.work_id = ? AND m.role = 'tool'
          AND json_extract(m.message,'$.provenance') = 'tool_result'
          AND json_extract(b.value,'$.type') = 'observation'
          AND json_extract(b.value,'$.status') = 'ok'
          AND json_extract(b.value,'$.content.tool') = ?
          AND (? IS NULL OR json_extract(b.value,'$.content.chapter_id') = ?)
        ORDER BY m.inserted_at DESC, m.sequence DESC, b.key DESC
        """,
        [work_id, NovelDomain.CharacterPassage.tool(), chapter_id, chapter_id]
      ).rows

    Enum.map(rows, fn [data] -> Jason.decode!(data) end)
  end

  defp current_passages(_, by_chapter) when map_size(by_chapter) == 0, do: {:ok, []}

  defp current_passages(work_id, by_chapter) do
    with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
         {:ok, directory} <- WorkStructure.slot_directory(state) do
      ordered =
        for volume <- directory.volumes,
            ch <- volume.children || [],
            {:chapter, id} <- [ch.object_ref],
            Map.has_key?(by_chapter, id),
            do: id

      visible =
        ordered
        |> Enum.reverse()
        |> Enum.chunk_every(20)
        |> Enum.flat_map(fn ids ->
          grouped =
            chapter_subset(state, directory, ids, fn chapter ->
              NovelDomain.CharacterPassage.adjudicate(chapter, by_chapter[chapter.id])
            end)

          Enum.flat_map(ids, &Map.fetch!(grouped, &1))
        end)

      {:ok, Enum.uniq_by(visible, & &1.passage["ref"])}
    end
  end

  defp chapter_subset(state, directory, ids, select_value) do
    selected = MapSet.new(ids)

    positions =
      for v <- directory.volumes, c <- v.children || [], into: %{}, do: {c.object_ref, c}

    slots = Enum.filter(state.slots, &(&1.kind == :scene and &1.owner_id in selected))
    scene_ids = slots |> Enum.map(& &1.object_id) |> Enum.reject(&is_nil/1)
    sources = chapter_sources(state, slots, latest_drafts(state.work_id, scene_ids))

    for %{id: id} = chapter <- state.chapters, id in selected, into: %{} do
      body = chapter_projection(sources, chapter, positions[{:chapter, id}])
      {id, select_value.(body)}
    end
  end

  defp read_transaction(fun) do
    if Repo.in_transaction?() do
      fun.()
    else
      Repo.transaction(fn ->
        case fun.() do
          {:ok, value} -> value
          {:error, reason} -> Repo.rollback(reason)
        end
      end)
    end
  end

  # Select exactly the same current accepted draft for both full reading and
  # bounded position metadata. No historical draft body is supplied to Elixir.
  defp current_drafts_query(work, ids) do
    ranked =
      from(d in Draft,
        where: d.work_id == ^work and d.scene_id in ^ids and d.status in ^@accepted_statuses,
        windows: [
          scene_order: [
            partition_by: d.scene_id,
            order_by: [desc: d.revision, desc: d.updated_at, desc: d.id]
          ]
        ],
        select: %{
          id: d.id,
          rank: over(row_number(), :scene_order)
        }
      )

    # Rank identities, then load the actual schema fields. A map subquery
    # erases the custom document type when the adapter loads its result.
    from(d in Draft, join: r in subquery(ranked), on: r.id == d.id and r.rank == 1)
  end

  defp latest_drafts(_work, []), do: %{}

  defp latest_drafts(work, ids) do
    from(d in current_drafts_query(work, ids),
      select: map(d, [:id, :scene_id, :revision, :document, :inserted_at])
    )
    |> Repo.all()
    |> Map.new(&{&1.scene_id, &1})
  end

  # Unicode White_Space, matching String.trim/1 (verified on the installed
  # Elixir runtime). Presence is not a word count or a completion judgment.

  defp latest_draft_metadata(_work, []), do: %{}

  defp latest_draft_metadata(work, ids) do
    from(d in current_drafts_query(work, ids),
      select: %{
        id: d.id,
        scene_id: d.scene_id,
        revision: d.revision,
        present:
          type(
            fragment(
              "EXISTS (SELECT 1 FROM json_each(?, '$.blocks') AS block WHERE json_extract(block.value, '$.kind') = 'text' AND trim(json_extract(block.value, '$.text'), ?) <> '')",
              d.document,
              ^ProseText.whitespace_chars()
            ),
            :boolean
          )
      }
    )
    |> Repo.all()
    |> Map.new(&{&1.scene_id, &1})
  end

  defp reachable_scene_ids(directory) do
    for v <- directory.volumes,
        c <- v.children || [],
        s <- c.children || [],
        s.object_ref != nil,
        do: elem(s.object_ref, 1)
  end

  @doc "Read the actual ordered structure and current scene metadata in one snapshot, without returning prose bodies."
  def position_snapshot(work_id) do
    read_transaction(fn ->
      with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
           {:ok, directory} <- WorkStructure.slot_directory(state) do
        metadata = latest_draft_metadata(state.work_id, reachable_scene_ids(directory))
        {:ok, project_positions(directory, metadata)}
      end
    end)
  end

  @doc "Actual position and known scene coverage, independent of literary completion."
  def project_positions(directory, metadata) do
    volumes =
      Enum.map(directory.volumes, fn v ->
        chapters =
          Enum.map(v.children || [], fn c ->
            scenes =
              Enum.map(c.children || [], fn s ->
                id = if s.object_ref, do: elem(s.object_ref, 1)
                draft = metadata[id]

                %{
                  slot_ref: StructureProposal.wire(s.slot_ref),
                  id: id,
                  seq: s.seq,
                  draft_id: if(draft, do: draft.id),
                  revision: if(draft, do: draft.revision),
                  has_prose: draft != nil and draft.present == true
                }
              end)

            %{
              id: if(c.object_ref, do: elem(c.object_ref, 1)),
              ref:
                if(c.object_ref,
                  do: StructureProposal.wire(c.object_ref),
                  else: StructureProposal.wire(c.slot_ref)
                ),
              slot_ref: StructureProposal.wire(c.slot_ref),
              volume_ref: StructureProposal.wire(c.owner_ref),
              seq: c.chapter_seq,
              local_seq: c.seq,
              chapter_seq_complete: c.chapter_seq_complete,
              position_label: position_label(c),
              title: c.title || "空章位置",
              occupancy: c.occupancy,
              status: c.status,
              has_prose: Enum.any?(scenes, & &1.has_prose),
              scene_positions: scenes,
              scene_coverage:
                if(c.object_ref,
                  do: %{
                    known: length(scenes),
                    attached: Enum.count(scenes, &is_binary(&1.id)),
                    with_prose: Enum.count(scenes, & &1.has_prose)
                  }
                )
            }
          end)

        %{
          id: if(v.object_ref, do: elem(v.object_ref, 1)),
          slot_ref: StructureProposal.wire(v.slot_ref),
          seq: v.seq,
          position_label: "第#{v.seq}卷",
          title: v.title || "空卷位置",
          occupancy: v.occupancy,
          children_known: v.object_ref != nil,
          chapters: chapters
        }
      end)

    %{
      volumes: volumes,
      known_chapter_positions: directory.known_chapter_positions,
      unknown_volume_positions: directory.unknown_volume_positions
    }
  end

  @doc "Compute relative facts against the complete actual position snapshot, never by title or ordinal."
  def relative_position(%{volumes: volumes} = snapshot, target_ref) when is_binary(target_ref) do
    ordered = Enum.flat_map(volumes, & &1.chapters)
    index = Enum.find_index(ordered, &(&1.ref == target_ref or &1.slot_ref == target_ref))

    if is_nil(index) do
      {:error, :structure_target_unavailable}
    else
      target = Enum.at(ordered, index)
      {before, [_ | following]} = Enum.split(ordered, index)

      {prior_volumes, [_ | later_volumes]} =
        Enum.split_while(volumes, fn v ->
          not Enum.any?(v.chapters, &(&1.slot_ref == target.slot_ref))
        end)

      {:ok,
       %{
         target: target,
         known_chapter_positions: snapshot.known_chapter_positions,
         prior_empty: Enum.count(before, &is_nil(&1.id)),
         prior_unwritten: Enum.count(before, &(is_binary(&1.id) and not &1.has_prose)),
         prior_with_prose: Enum.count(before, & &1.has_prose),
         following_with_prose: Enum.count(following, & &1.has_prose),
         unknown_volumes_before: Enum.count(prior_volumes, &(!&1.children_known)),
         unknown_volumes_after: Enum.count(later_volumes, &(!&1.children_known)),
         previous: List.last(before),
         next: List.first(following),
         nearest_prior_prose: before |> Enum.reverse() |> Enum.find(& &1.has_prose),
         nearest_following_prose: Enum.find(following, & &1.has_prose)
       }}
    end
  end

  @doc "Stable local writing context. Derived ordinals are display facts unless explicitly selected."
  def position_basis(facts, expected_seq \\ nil) do
    target = facts.target

    if is_nil(expected_seq) or
         (target.chapter_seq_complete and target.seq == expected_seq) do
      anchor = fn
        nil ->
          nil

        row ->
          {row.slot_ref, row.ref, row.volume_ref, row.title, row.occupancy, row.has_prose,
           Map.get(row, :scene_coverage)}
      end

      # Bind the actual relevant neighborhood, not the entire list or its
      # display ordinals. Known coverage and nearest actual prose are distinct.
      material =
        {anchor.(target), anchor.(facts.previous), anchor.(facts.next),
         anchor.(facts.nearest_prior_prose), anchor.(facts.nearest_following_prose),
         facts.unknown_volumes_before > 0, facts.unknown_volumes_after > 0}

      signature =
        :crypto.hash(:sha256, :erlang.term_to_binary(material, [:deterministic]))
        |> Base.encode16(case: :lower)

      {:ok,
       %{
         "slot_ref" => target.slot_ref,
         "object_ref" => if(target.id, do: target.ref),
         "signature" => signature,
         "expected_chapter_seq" => expected_seq
       }}
    else
      {:error, :prose_position_stale}
    end
  end

  @doc "Requalify a supplied local position basis without loading prose or comparing the whole work version."
  def verify_position_basis(
        snapshot,
        %{"slot_ref" => ref, "expected_chapter_seq" => seq} = expected
      ) do
    with {:ok, facts} <- relative_position(snapshot, ref),
         {:ok, current} <- position_basis(facts, seq),
         true <-
           current == Map.take(expected, ~w(slot_ref object_ref signature expected_chapter_seq)) do
      :ok
    else
      _ -> {:error, :prose_position_stale}
    end
  end

  def verify_prose_position(_work_id, nil), do: :ok

  def verify_prose_position(work_id, basis) do
    with {:ok, snapshot} <- position_snapshot(work_id),
         do: verify_position_basis(snapshot, basis)
  end

  @doc "按实际目录、场次与已采纳稿件组装阅读投影。"
  def project(state, drafts, work_title) do
    with {:ok, directory} <- WorkStructure.slot_directory(state) do
      volume_by_id = Map.new(state.volumes, &{&1.id, &1})
      chapter_by_id = Map.new(state.chapters, &{&1.id, &1})

      sources = chapter_sources(state, Enum.filter(state.slots, &(&1.kind == :scene)), drafts)

      {volumes, materials} =
        Enum.map_reduce(directory.volumes, [], fn v, all ->
          {chapters, contents} =
            Enum.map_reduce(v.children || [], [], fn c, acc ->
              if c.object_ref do
                id = elem(c.object_ref, 1)
                object = Map.fetch!(chapter_by_id, id)
                body = chapter_projection(sources, object, c)
                {chapter_toc(c, object, body), [body | acc]}
              else
                {chapter_toc(c, nil, nil), acc}
              end
            end)

          object = if v.object_ref, do: Map.fetch!(volume_by_id, elem(v.object_ref, 1))

          dto = %{
            id: if(object, do: object.id),
            slot_ref: StructureProposal.wire(v.slot_ref),
            title: if(object, do: object.title, else: "空卷位置"),
            seq: v.seq,
            position_label: "第#{v.seq}卷",
            occupancy: v.occupancy,
            children_known: object != nil,
            status: v.status,
            chapters: chapters,
            blueprint_text:
              if(object,
                do:
                  Outline.render_design(
                    Outline.design_content(Map.get(object, :blueprint) || %{}, :volume)
                  ),
                else: ""
              )
          }

          {dto, Enum.reverse(contents) ++ all}
        end)

      # Accumulate one volume at a time, then flatten in authoritative reading order.
      material_by_id = Map.new(materials, &{&1.id, &1})

      ordered =
        for v <- volumes, c <- v.chapters, c.id != nil, do: Map.fetch!(material_by_id, c.id)

      {:ok,
       %{
         toc: %{
           work_id: state.work_id,
           work_title: work_title,
           total_word_count: Enum.sum(Enum.map(ordered, & &1.word_count)),
           known_chapter_positions: directory.known_chapter_positions,
           unknown_volume_positions: directory.unknown_volume_positions,
           volumes: volumes
         },
         chapters: ordered
       }}
    end
  end

  defp chapter_sources(state, slots, drafts) do
    %{
      work_id: state.work_id,
      slots: Enum.group_by(slots, & &1.owner_id),
      scenes: Map.new(state.scenes, &{&1.id, &1}),
      drafts: drafts
    }
  end

  defp chapter_projection(sources, chapter, position) do
    scene_positions =
      sources.slots
      |> Map.get(chapter.id, [])
      |> Enum.sort_by(& &1.seq)
      |> Enum.map(fn s ->
        %{
          slot_ref: StructureProposal.wire({:slot, :scene, s.id}),
          object_id: s.object_id,
          seq: s.seq,
          occupancy: if(s.object_id, do: :occupied, else: :empty)
        }
      end)

    # Empty positions have no scene object or draft. The source body only
    # consists of the actual mounted scene objects in their current order.
    scenes =
      for p <- scene_positions, p.object_id != nil do
        scene = Map.fetch!(sources.scenes, p.object_id)
        draft = sources.drafts[scene.id]
        document = if(draft, do: draft.document, else: ProseDocument.from_text(""))
        content = ProseDocument.to_text(document)

        %{
          id: scene.id,
          slot_ref: p.slot_ref,
          title: scene.title,
          seq: p.seq,
          draft_id: draft && draft.id,
          revision: draft && draft.revision,
          inserted_at: draft && Map.get(draft, :inserted_at),
          document: document,
          content: content,
          has_prose: ProseText.present?(document)
        }
      end

    content = ProseText.join(scenes)
    source_hash = :crypto.hash(:sha256, content) |> Base.encode16(case: :lower)

    base_hash =
      :crypto.hash(
        :sha256,
        :erlang.term_to_binary(
          {chapter.id, Enum.map(scenes, &{&1.id, &1.draft_id, &1.revision, &1.content})}
        )
      )
      |> Base.encode16(case: :lower)

    %{
      id: chapter.id,
      work_id: sources.work_id,
      title: chapter.title,
      seq: if(position, do: position.chapter_seq),
      local_seq: if(position, do: position.seq),
      chapter_seq_complete: position != nil and position.chapter_seq_complete,
      position_label: position_label(position),
      slot_ref: if(position, do: StructureProposal.wire(position.slot_ref)),
      volume_ref: if(position, do: StructureProposal.wire(position.owner_ref)),
      reachable: position != nil,
      binding_revision: if(position, do: position.binding_revision),
      has_prose: content != "",
      status: chapter.status,
      summary: Map.get(chapter, :summary),
      design_presence: Outline.chapter_plan_presence(chapter),
      content: content,
      word_count: ProseWordCount.count(content),
      scenes: scenes,
      scene_positions: scene_positions,
      source_hash: source_hash,
      base_hash: base_hash
    }
  end

  defp position_label(nil), do: "未处于当前阅读树"
  defp position_label(%{chapter_seq_complete: true, chapter_seq: seq}), do: "第#{seq}章"
  defp position_label(%{seq: seq}), do: "卷内第#{seq}章（全书章号未确定）"

  defp chapter_toc(position, object, body) do
    %{
      id: if(object, do: object.id),
      slot_ref: StructureProposal.wire(position.slot_ref),
      volume_ref: StructureProposal.wire(position.owner_ref),
      occupancy: position.occupancy,
      title: if(object, do: object.title, else: "空章位置"),
      seq: position.chapter_seq,
      local_seq: position.seq,
      chapter_seq_complete: position.chapter_seq_complete,
      position_label: position_label(position),
      status: position.status,
      summary: if(object, do: Map.get(object, :summary)),
      plan_text:
        if(object,
          do:
            Outline.render_design(
              Outline.design_content(Map.get(object, :plan_direction) || %{}, :chapter)
            ),
          else: ""
        ),
      word_count: if(body, do: body.word_count, else: 0),
      has_prose: if(body, do: body.has_prose),
      available_actions: List.wrap(AuthorActionInput.empty_chapter_action(body)),
      scene_positions: if(body, do: body.scene_positions)
    }
  end

  def accepted_chapter_prose(work_id, chapter_id)
      when is_binary(work_id) and is_binary(chapter_id) do
    case chapter_content(chapter_id, work_id) do
      {:ok, %{content: content}} -> content
      _ -> ""
    end
  end

  def accepted_chapter_prose(work_id, seq) when is_binary(work_id) and is_integer(seq) do
    # Ordinals can only be resolved from the actual current, qualified directory.
    case Enum.find(chapter_directory(work_id), &(&1.seq == seq and &1.chapter_seq_complete)) do
      %{id: id} when is_binary(id) -> accepted_chapter_prose(work_id, id)
      _ -> ""
    end
  end

  def accepted_chapter_prose(_, _), do: ""

  def chapter_directory(work_id) do
    case position_snapshot(work_id) do
      {:ok, %{volumes: volumes}} -> Enum.flat_map(volumes, & &1.chapters)
      {:error, reason} -> raise "cannot read authoritative positions: #{inspect(reason)}"
    end
  end
end

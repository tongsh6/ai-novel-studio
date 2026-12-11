defmodule NovelPersistence.ReadingProjectionRepo do
  @moduledoc """
  同一正式阅读事实源：由实际卷章场位置决定归属、可达性和顺序，
  由实际 scene_id 的最高已采纳 draft 决定正文。目录、阅读、检索、
  摘要及导出消费同一投影；空位置不是内容对象。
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
  alias NovelPersistence.Schemas.{ChapterSummary, Draft, Work}

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

  @doc "从同一数据库读取事务取得实际目录和可达章节正文。"
  def snapshot(work_id) do
    read_transaction(fn ->
      with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
           {:ok, directory} <- WorkStructure.slot_directory(state) do
        chapters = reachable_chapter_ids(directory)
        drafts = latest_drafts(state.work_id, reachable_scene_ids(directory))
        summaries = accepted_summaries(state.work_id, chapters)
        work = Repo.get!(Work, state.work_id)
        project(state, drafts, summaries, work.title)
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
    read_transaction(fn ->
      with {:ok, id} <- Ecto.UUID.cast(chapter_id),
           {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
           {:ok, directory} <- WorkStructure.slot_directory(state),
           %{} = chapter <- Enum.find(state.chapters, &(&1.id == id)) do
        position =
          Enum.find(
            Enum.flat_map(directory.volumes, &(&1.children || [])),
            &(&1.object_ref == {:chapter, id})
          )

        slots = scene_slots(state, id)
        scene_ids = slots |> Enum.map(& &1.object_id) |> Enum.reject(&is_nil/1)
        drafts = latest_drafts(state.work_id, scene_ids)
        summaries = accepted_summaries(state.work_id, [id])
        {:ok, chapter_projection(state, chapter, position, slots, drafts, summaries)}
      else
        :error -> {:error, :not_found}
        nil -> {:error, :not_found}
        {:error, _} = error -> error
      end
    end)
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

  defp reachable_chapter_ids(directory) do
    for v <- directory.volumes,
        c <- v.children || [],
        c.object_ref != nil,
        do: elem(c.object_ref, 1)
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

  @doc "Actual structure commit effect with only changed, nonempty chapter-body versions to maintain."
  def structure_effect(%{before: before, next: after_state, slot_changes: changes} = committed) do
    ids = affected_chapter_ids(changes)

    scene_ids =
      for state <- [before, after_state],
          id <- ids,
          slot <- scene_slots(state, id),
          slot.object_id != nil,
          uniq: true,
          do: slot.object_id

    drafts = latest_drafts(before.work_id, scene_ids)
    summaries = accepted_summaries(before.work_id, ids)

    StructureProposal.effect(before, committed)
    |> Map.put(:summary_targets, structure_summary_targets(committed, drafts, summaries))
  end

  @doc "Changed scene-slot owners only; compare actual canonical body hashes, not slot or chapter ordinals."
  def structure_summary_targets(
        %{before: before, next: after_state, slot_changes: changes},
        drafts,
        summaries
      ) do
    for id <- affected_chapter_ids(changes),
        %{} = chapter <- [Enum.find(after_state.chapters, &(&1.id == id))],
        old <- [Enum.find(before.chapters, &(&1.id == id))],
        current <- [
          chapter_projection(
            after_state,
            chapter,
            nil,
            scene_slots(after_state, id),
            drafts,
            summaries
          )
        ],
        prior <- [
          if(old, do: chapter_projection(before, old, nil, scene_slots(before, id), drafts, %{}))
        ],
        target <- summary_targets(prior, current),
        do: target
  end

  defp affected_chapter_ids(changes) do
    for change <- changes,
        row <- [change.before, change.after],
        is_map(row),
        row.kind == :scene,
        uniq: true,
        do: row.owner_id
  end

  @doc "The same body-version comparison drives every adoption that can change prose."
  def summary_targets(before, after_chapter) do
    if (is_nil(before) or before.source_hash != after_chapter.source_hash) and
         after_chapter.has_prose and is_nil(after_chapter.chapter_summary) do
      [%{chapter_id: after_chapter.id, source_hash: after_chapter.source_hash}]
    else
      []
    end
  end

  defp accepted_summaries(_work, []), do: %{}

  defp accepted_summaries(work, ids) do
    from(s in ChapterSummary,
      where: s.work_id == ^work and s.chapter_id in ^ids and s.status in ^@accepted_statuses,
      order_by: [desc: s.inserted_at, desc: s.id],
      select: %{
        chapter_id: s.chapter_id,
        revision_base: s.revision_base,
        summary_text: s.summary_text
      }
    )
    |> Repo.all()
    |> Enum.group_by(& &1.chapter_id)
  end

  @doc "同一实际目录投影；输入为真实结构及已按现采纳规则选出的 draft/摘要。"
  def project(state, drafts, summaries, work_title) do
    with {:ok, directory} <- WorkStructure.slot_directory(state) do
      volume_by_id = Map.new(state.volumes, &{&1.id, &1})
      chapter_by_id = Map.new(state.chapters, &{&1.id, &1})

      groups =
        state.slots
        |> Enum.filter(&(&1.kind == :scene))
        |> Enum.group_by(& &1.owner_id)

      {volumes, materials} =
        Enum.map_reduce(directory.volumes, [], fn v, all ->
          {chapters, contents} =
            Enum.map_reduce(v.children || [], [], fn c, acc ->
              if c.object_ref do
                id = elem(c.object_ref, 1)
                object = Map.fetch!(chapter_by_id, id)
                slots = Map.get(groups, id, []) |> Enum.sort_by(& &1.seq)
                body = chapter_projection(state, object, c, slots, drafts, summaries)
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

  defp scene_slots(state, chapter_id) do
    state.slots
    |> Enum.filter(&(&1.kind == :scene and &1.owner_id == chapter_id))
    |> Enum.sort_by(& &1.seq)
  end

  defp chapter_projection(state, chapter, position, slots, drafts, summaries) do
    scene_by_id = Map.new(state.scenes, &{&1.id, &1})

    scene_positions =
      Enum.map(slots, fn s ->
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
        scene = Map.fetch!(scene_by_id, p.object_id)
        draft = drafts[scene.id]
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

    summary =
      summaries |> Map.get(chapter.id, []) |> Enum.find(&(&1.revision_base == source_hash))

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
      work_id: state.work_id,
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
      chapter_summary: if(summary, do: summary.summary_text),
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

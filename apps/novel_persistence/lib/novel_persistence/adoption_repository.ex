defmodule NovelPersistence.AdoptionRepository do
  @moduledoc """
  作者采纳边界的唯一持久化事务层。
  只有作者明确采纳（ACCEPTED / EDITED_ACCEPTED）的候选才由此进入作品权威表。
  """

  import Ecto.Query

  alias NovelFoundation.Enums.{
    AdoptionStatus,
    MemoryScope,
    MemorySourceType,
    MemoryStatus,
    MemoryType,
    NarrativeRole,
    StructureStatus
  }

  alias NovelDomain.ProseRevision
  alias NovelPersistence.{InteractionRepo, ReadingProjectionRepo, Repo}

  alias NovelPersistence.Schemas.{
    Chapter,
    Character,
    Draft,
    Interaction,
    MemoryItem,
    Scene,
    Volume,
    Work
  }

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

  @decision_actions ["accept", "edit_then_accept", "discard"]

  @doc "The actual text field consumed by the adopter, if the candidate supports text editing."
  def editable_field("prose_fragment"), do: "body"
  def editable_field("world_setting"), do: "content"
  def editable_field("character_seed"), do: "summary"
  def editable_field(_), do: nil

  @doc "The work-wide current candidate decisions; history is not a second decision authority."
  def inbox(work_id) do
    {pending, resolved} =
      work_id
      |> adoption_records()
      |> Enum.map(fn {_row, entry} -> entry end)
      |> Enum.split_with(&(&1["adoption_status"] == "TENTATIVE"))

    %{pending_adoptions: pending, resolved_adoptions: resolved}
  end

  @doc "Supply actual committed actions and known resolutions for visible, exactly bound proposals."
  def decision_materials(work_id, session_id, proposals, delivered_refs) do
    # One read snapshot: do not read a resolution after a newly committed
    # action was missed by the first query.
    Repo.transaction(fn ->
      proposals = Enum.reject(proposals, &(&1.artifact_ref in delivered_refs))
      refs = Enum.map(proposals, & &1.artifact_ref)
      bindings = MapSet.new(proposals, &proposal_binding/1)

      actions =
        work_id
        |> InteractionRepo.committed_adoption_decisions(session_id, refs, delivered_refs)
        |> Enum.filter(fn fact ->
          fact["session_id"] == session_id or
            MapSet.member?(bindings, fact_binding(fact))
        end)

      supplied = MapSet.new(actions, & &1["artifact_ref"])

      remaining = Enum.reject(proposals, &MapSet.member?(supplied, &1.artifact_ref))

      actions ++ recorded_resolutions(work_id, remaining)
    end)
  end

  defp recorded_resolutions(_work_id, []), do: []

  defp recorded_resolutions(work_id, proposals) do
    turn_refs = Enum.map(proposals, & &1.source_turn_ref) |> Enum.uniq()
    bindings = MapSet.new(proposals, &proposal_binding/1)

    for {row, entry} <- adoption_records(work_id, turn_refs),
        entry["adoption_status"] in [
          AdoptionStatus.accepted(),
          AdoptionStatus.edited_accepted(),
          AdoptionStatus.discarded()
        ],
        fact =
          InteractionRepo.adoption_resolution_fact(row, entry, entry["adoption_status"], entry),
        MapSet.member?(bindings, fact_binding(fact)),
        do: fact
  end

  defp proposal_binding(proposal),
    do:
      {proposal.artifact_ref, proposal.source_session_id, proposal.source_turn_ref,
       proposal.source_tool_result_ref}

  defp fact_binding(fact),
    do:
      {fact["artifact_ref"], fact["source_session_id"], fact["source_turn_ref"],
       fact["source_tool_result_ref"]}

  @doc "Commit the actual available author decision and its work effect together."
  def decide(work_id, session_id, action)
      when is_binary(work_id) and is_binary(session_id) and is_map(action) do
    Repo.transaction(
      fn ->
        case decide_current(work_id, session_id, action) do
          {:ok, receipt} -> receipt
          {:error, reason} -> Repo.rollback(reason)
        end
      end,
      mode: :immediate
    )
  end

  defp decide_current(work_id, session_id, action) do
    artifact_id = field(action, :target_ref)
    source_turn_ref = field(action, :source_turn_ref)
    action_id = field(action, :action_id)
    action_type = field(action, :action_type)

    with {:ok, work_uuid} <- cast_uuid(work_id),
         {:ok, session_uuid} <- cast_uuid(session_id),
         %NovelPersistence.Schemas.WorkSession{work_id: ^work_uuid} <-
           Repo.get(NovelPersistence.Schemas.WorkSession, session_uuid) ||
             {:error, :session_not_found},
         true <- action_type in @decision_actions || {:error, :unsupported_action_type},
         true <-
           (is_binary(artifact_id) and is_binary(source_turn_ref) and is_binary(action_id)) ||
             {:error, :adoption_source_required},
         {%Interaction{} = row, %{} = entry} <-
           Enum.find(adoption_records(work_id), fn {_row, entry} ->
             entry["artifact_id"] == artifact_id
           end) || {:error, :artifact_not_found},
         true <- row.turn_id == source_turn_ref || {:error, :adoption_source_changed} do
      receipt = %{source_turn_ref: row.turn_id, target_artifact_ref: artifact_id}

      cond do
        entry["adoption_status"] != "TENTATIVE" ->
          {:ok, Map.merge(receipt, %{action_status: "already_resolved", duplicate: true})}

        not Enum.any?(entry["available_actions"], fn available ->
          available["action_id"] == action_id and available["action_type"] == action_type
        end) ->
          {:error, :adoption_action_unavailable}

        action_type == "discard" ->
          commit_decision(
            work_id,
            session_id,
            row,
            entry,
            action_id,
            action_type,
            AdoptionStatus.discarded(),
            %{},
            Map.merge(receipt, %{action_status: "discarded", duplicate: false})
          )

        true ->
          with {:ok, effective, status, extra} <- adoption_input(entry, action),
               {:ok, effect} <- adopt_effect(work_id, effective, status) do
            commit_decision(
              work_id,
              session_id,
              row,
              entry,
              action_id,
              action_type,
              status,
              Map.put(extra, "adopted_effect", effect),
              Map.merge(receipt, %{action_status: "adopted", duplicate: false, effect: effect})
            )
          end
      end
    else
      %NovelPersistence.Schemas.WorkSession{} -> {:error, :session_scope_mismatch}
      {:error, reason} -> {:error, reason}
    end
  end

  # Both writes belong to the caller's same immediate transaction. A failed
  # receipt insert rolls back the candidate resolution and the canon effect.
  defp commit_decision(
         work_id,
         session_id,
         row,
         entry,
         action_id,
         action_type,
         status,
         extra,
         receipt
       ) do
    with {:ok, _, _} <-
           InteractionRepo.update_artifact_status(row, entry["artifact_id"], status, extra),
         {:ok, decision} <-
           InteractionRepo.record_adoption_decision(
             work_id,
             session_id,
             row,
             entry,
             action_id,
             action_type,
             status,
             extra
           ) do
      {:ok, Map.put(receipt, :decision_ref, "interaction:#{decision.id}")}
    end
  end

  defp adoption_input(
         %{
           "artifact_type" => "prose_fragment",
           "payload" => %{"mode" => "replace_segments", "items" => items} = payload
         } = entry,
         action
       ) do
    if field(action, :action_type) == "edit_then_accept" do
      edited = field(field(action, :payload), :edited_items)

      with true <- is_nil(field(field(action, :payload), :edited_content)),
           true <- is_list(edited) and length(edited) == length(items),
           true <-
             Enum.all?(edited, fn item ->
               is_map(item) and
                 Enum.sort(Enum.map(Map.keys(item), &to_string/1)) == ["body", "item_id"] and
                 is_binary(field(item, :item_id)) and is_binary(field(item, :body)) and
                 String.trim(field(item, :body)) != ""
             end),
           ids = Enum.map(edited, &field(&1, :item_id)),
           true <- Enum.sort(ids) == Enum.sort(Enum.map(items, & &1["item_id"])),
           bodies = Map.new(edited, &{field(&1, :item_id), field(&1, :body)}),
           true <- map_size(bodies) == length(items) do
        replacements = Enum.map(items, &Map.put(&1, "body", Map.fetch!(bodies, &1["item_id"])))
        revised = Map.put(entry, "payload", Map.put(payload, "items", replacements))
        edits = Enum.map(replacements, &Map.take(&1, ["item_id", "body"]))
        {:ok, revised, AdoptionStatus.edited_accepted(), %{"edited_items" => edits}}
      else
        _ -> {:error, :adoption_edit_unavailable}
      end
    else
      {:ok, entry, AdoptionStatus.accepted(), %{}}
    end
  end

  defp adoption_input(entry, action) do
    if field(action, :action_type) == "edit_then_accept" do
      text = field(field(action, :payload), :edited_content)

      with key when is_binary(key) <- editable_field(entry["artifact_type"]),
           true <- is_binary(text) and String.trim(text) != "" do
        payload = Map.put(entry["payload"] || %{}, key, text)

        {:ok, Map.put(entry, "payload", payload), AdoptionStatus.edited_accepted(),
         %{"edited_content" => text}}
      else
        _ -> {:error, :adoption_edit_unavailable}
      end
    else
      {:ok, entry, AdoptionStatus.accepted(), %{}}
    end
  end

  # New exchanges deliver each candidate once. Existing author history may
  # contain repeated deliveries; keep its recorded resolution authoritative.
  # Both the inbox and the transaction use this single projection.
  defp adoption_records(work_id, turn_refs \\ nil) do
    query = from(i in Interaction, where: i.workspace_id == ^work_id and i.role == "assistant")
    query = if is_nil(turn_refs), do: query, else: where(query, [i], i.turn_id in ^turn_refs)

    rows =
      query
      |> order_by([i], desc: i.inserted_at, desc: i.id)
      |> Repo.all()

    ["resolved", "pending"]
    |> Enum.flat_map(fn kind ->
      Enum.flat_map(rows, fn row ->
        result = get_in(row.content || %{}, ["turn_result"]) || %{}

        result
        |> get_in(["adoption_state", kind])
        |> List.wrap()
        |> Enum.map(fn entry ->
          projected =
            entry
            |> Map.put("source_interaction_id", row.id)
            |> Map.put("source_session_id", row.session_id)
            |> Map.put("source_turn_ref", row.turn_id)
            |> Map.put("available_actions", available_actions(result, entry, row.turn_id))

          {row, projected}
        end)
      end)
    end)
    |> Enum.uniq_by(fn {_row, entry} -> entry["artifact_id"] end)
  end

  defp available_actions(
         result,
         %{"adoption_status" => "TENTATIVE", "requires_adoption" => true} = entry,
         turn_id
       ) do
    Enum.filter(result["available_actions"] || [], fn action ->
      action["enabled"] == true and
        action["source_turn_ref"] == turn_id and
        action["target_ref"] == entry["artifact_id"] and
        action["action_type"] in @decision_actions and
        (action["action_type"] == "discard" or entry["artifact_type"] != "prose_fragment" or
           get_in(entry, ["payload", "mode"]) in [
             "create",
             "append",
             "replace_scope",
             "replace_segments"
           ]) and
        (action["action_type"] != "edit_then_accept" or
           editable_field(entry["artifact_type"]) != nil)
    end)
  end

  defp available_actions(_, _, _), do: []

  defp adopt_effect(work_id, artifact, status) do
    with {:ok, work_uuid} <- cast_uuid(work_id),
         %Work{} = work <- Repo.get(Work, work_uuid) do
      payload = field(artifact, :payload) || %{}

      case field(artifact, :artifact_type) do
        "prose_fragment" -> adopt_prose(work, payload, status)
        "outline" -> adopt_outline(work, payload)
        "chapter_plan" -> adopt_outline(work, payload)
        "character_seed" -> adopt_character(work, payload, status)
        "world_setting" -> adopt_world_setting(work, payload)
        "work_profile" -> adopt_work_profile(work, payload)
        other -> {:error, {:unsupported_artifact_type, other}}
      end
    else
      nil -> {:error, :work_not_found}
      error -> error
    end
  end

  defp adopt_prose(%Work{} = work, payload, status) do
    mode = field(payload, :mode)

    with true <-
           mode in ["create", "append", "replace_scope", "replace_segments"] ||
             {:error, :invalid_prose_mode},
         {:ok, chapter} <- resolve_prose_chapter(work.id, payload, mode),
         {:ok, before} <- ReadingProjectionRepo.chapter_content(chapter.id, work.id),
         :ok <- validate_prose_base(payload, before, mode),
         {:ok, drafts} <- commit_prose(work.id, chapter, before, payload, status, mode),
         {:ok, _} <-
           chapter |> Ecto.Changeset.change(status: StructureStatus.drafting()) |> Repo.update(),
         {:ok, after_commit} <- ReadingProjectionRepo.chapter_content(chapter.id, work.id) do
      {:ok,
       %{
         kind: :prose,
         mode: mode,
         chapter_id: chapter.id,
         chapter_title: chapter.title,
         draft_ids: Enum.map(drafts, & &1.id),
         prose_text: after_commit.content,
         source_hash: after_commit.source_hash
       }}
    end
  end

  defp validate_prose_base(payload, before, "create") do
    cond do
      Enum.any?(before.scenes, & &1.draft_id) -> {:error, :stale_prose_base}
      is_nil(field(payload, :chapter_id)) -> :ok
      field(payload, :base_hash) == before.base_hash -> :ok
      true -> {:error, :stale_prose_base}
    end
  end

  defp validate_prose_base(payload, before, _mode) do
    if field(payload, :base_hash) == before.base_hash and before.content != "",
      do: :ok,
      else: {:error, :stale_prose_base}
  end

  defp commit_prose(work_id, _chapter, before, payload, status, "replace_segments") do
    with {:ok, changes} <- ProseRevision.apply(before, field(payload, :items)) do
      before.scenes
      |> Enum.filter(&Map.has_key?(changes, &1.draft_id))
      |> Enum.reduce_while({:ok, []}, fn scene, {:ok, drafts} ->
        revised = Map.fetch!(changes, scene.draft_id)

        if revised == scene.content do
          {:cont, {:ok, drafts}}
        else
          case replace_current_draft(work_id, scene, revised, status) do
            {:ok, draft} -> {:cont, {:ok, drafts ++ [draft]}}
            error -> {:halt, error}
          end
        end
      end)
    end
  end

  defp commit_prose(work_id, chapter, before, payload, status, mode) do
    body = field(payload, :body)

    if is_binary(body) and String.trim(body) != "" and is_nil(field(payload, :items)) do
      case mode do
        "create" ->
          scene = ensure_default_scene(work_id, chapter)

          with {:ok, draft} <- insert_prose(work_id, scene.id, body, status, 1),
               do: {:ok, [draft]}

        "append" ->
          scene = before.scenes |> Enum.filter(&(String.trim(&1.content) != "")) |> List.last()

          with {:ok, draft} <-
                 replace_current_draft(work_id, scene, scene.content <> "\n\n" <> body, status),
               do: {:ok, [draft]}

        "replace_scope" ->
          scene = ensure_default_scene(work_id, chapter)
          scene_ids = Enum.map(before.scenes, & &1.id)

          current =
            Draft
            |> where(
              [d],
              d.work_id == ^work_id and d.scene_id in ^scene_ids and
                d.status in ^@accepted_statuses
            )
            |> Repo.all()

          with :ok <- supersede_drafts(current),
               {:ok, draft} <- insert_prose(work_id, scene.id, body, status, 1),
               do: {:ok, [draft]}
      end
    else
      {:error, :empty_prose}
    end
  end

  defp replace_current_draft(work_id, scene, body, status) do
    draft = Repo.get!(Draft, scene.draft_id)

    with :ok <- supersede_drafts([draft]),
         {:ok, replacement} <-
           insert_prose(work_id, scene.id, body, status, scene.revision + 1) do
      {:ok, replacement}
    end
  end

  defp supersede_drafts(drafts) do
    Enum.reduce_while(drafts, :ok, fn draft, :ok ->
      case draft |> Draft.supersede_changeset() |> Repo.update() do
        {:ok, _} -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
  end

  defp insert_prose(work_id, scene_id, body, status, revision) do
    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene_id,
      content: body,
      status: status,
      revision: revision
    })
    |> Repo.insert()
  end

  defp adopt_outline(%Work{} = work, payload) do
    chapters =
      case field(payload, :chapters) do
        list when is_list(list) and list != [] -> list
        _ -> [payload]
      end

    volume = ensure_default_volume(work.id, field(payload, :volume_title))

    results =
      Enum.reduce_while(chapters, {:ok, []}, fn entry, {:ok, acc} ->
        seq = parse_pos_int(field(entry, :seq)) || next_chapter_seq(work.id)
        title = to_string(field(entry, :title) || "第#{seq}章") |> String.trim()
        summary = field(entry, :summary) || field(entry, :body) || field(entry, :plan)

        case upsert_chapter(work.id, volume.id, seq, title, summary) do
          {:ok, ch} -> {:cont, {:ok, acc ++ [ch.id]}}
          {:error, reason} -> {:halt, {:error, reason}}
        end
      end)

    case results do
      {:ok, chapter_ids} ->
        {:ok, %{kind: :outline, chapter_ids: chapter_ids, volume_id: volume.id}}

      error ->
        error
    end
  end

  defp adopt_character(%Work{} = work, payload, status) do
    name = to_string(field(payload, :name) || field(payload, :title) || "") |> String.trim()

    if name == "" do
      {:error, :character_name_required}
    else
      role = field(payload, :role)
      summary = field(payload, :summary) || field(payload, :body)
      aliases = normalize_string_list(field(payload, :aliases))
      narrative_role = normalize_narrative_role(field(payload, :narrative_role))

      existing =
        case field(payload, :character_id) do
          id when is_binary(id) ->
            case Ecto.UUID.cast(id) do
              {:ok, uuid} ->
                Repo.one(from(c in Character, where: c.work_id == ^work.id and c.id == ^uuid))

              :error ->
                nil
            end

          _ ->
            Repo.one(
              from(c in Character,
                where:
                  c.work_id == ^work.id and c.name == ^name and c.status in ^@accepted_statuses,
                limit: 1
              )
            )
        end

      attrs = %{
        work_id: work.id,
        name: name,
        role: role,
        summary: summary,
        aliases: aliases,
        narrative_role: narrative_role,
        status: status
      }

      op =
        case existing do
          nil -> %Character{} |> Character.changeset(attrs) |> Repo.insert()
          %Character{} = char -> char |> Character.changeset(attrs) |> Repo.update()
        end

      case op do
        {:ok, char} -> {:ok, %{kind: :character, character_id: char.id, name: char.name}}
        {:error, cs} -> {:error, cs}
      end
    end
  end

  defp adopt_world_setting(%Work{} = work, payload) do
    content = to_string(field(payload, :content) || field(payload, :body) || "") |> String.trim()

    if content == "" do
      {:error, :empty_setting_content}
    else
      type = normalize_memory_type(field(payload, :category) || field(payload, :type))
      summary = field(payload, :title) || field(payload, :summary)
      tags = normalize_string_list(field(payload, :tags))

      case %MemoryItem{}
           |> MemoryItem.changeset(%{
             id: Ecto.UUID.generate(),
             work_id: work.id,
             content: content,
             summary: summary,
             type: type,
             scope: MemoryScope.work(),
             status: MemoryStatus.confirmed(),
             source_type: MemorySourceType.author_confirmed(),
             recallable: true,
             tags: tags
           })
           |> Repo.insert() do
        {:ok, item} -> {:ok, %{kind: :world_setting, memory_id: item.id, type: item.type}}
        {:error, cs} -> {:error, cs}
      end
    end
  end

  defp adopt_work_profile(%Work{} = work, payload) do
    attrs =
      %{
        title: field(payload, :title),
        genre: field(payload, :genre),
        premise: field(payload, :premise),
        theme: field(payload, :theme),
        main_goal: field(payload, :main_goal),
        core_selling_point: field(payload, :core_selling_point),
        target_reader: field(payload, :target_reader),
        tone_preference: field(payload, :tone_preference),
        status: AdoptionStatus.accepted(),
        adopted_at: work.adopted_at || DateTime.utc_now()
      }
      |> Enum.reject(fn {_k, v} -> is_nil(v) or (is_binary(v) and String.trim(v) == "") end)
      |> Map.new()

    if map_size(attrs) <= 2 do
      {:error, :empty_profile_update}
    else
      case work |> Work.changeset(attrs) |> Repo.update() do
        {:ok, updated} -> {:ok, %{kind: :work_profile, work_id: updated.id, title: updated.title}}
        {:error, cs} -> {:error, cs}
      end
    end
  end

  defp resolve_prose_chapter(work_id, payload, mode) do
    chapter_id = field(payload, :chapter_id)
    seq = parse_pos_int(field(payload, :chapter_seq))
    title = field(payload, :chapter_title)

    cond do
      is_binary(chapter_id) ->
        with {:ok, uuid} <- cast_uuid(chapter_id),
             %Chapter{} = chapter <-
               Repo.one(from(c in Chapter, where: c.work_id == ^work_id and c.id == ^uuid)) do
          {:ok, chapter}
        else
          _ -> {:error, :chapter_not_found}
        end

      mode == "create" and is_nil(chapter_id) and is_integer(seq) and
          is_nil(field(payload, :base_hash)) ->
        case Repo.one(
               from(c in Chapter, where: c.work_id == ^work_id and c.seq == ^seq, limit: 1)
             ) do
          nil ->
            volume = ensure_default_volume(work_id, nil)
            upsert_chapter(work_id, volume.id, seq, title || "第#{seq}章", nil)

          _ ->
            {:error, :stale_prose_base}
        end

      true ->
        {:error, :chapter_not_found}
    end
  end

  defp upsert_chapter(work_id, volume_id, seq, title, summary) do
    case Repo.one(from(c in Chapter, where: c.work_id == ^work_id and c.seq == ^seq, limit: 1)) do
      nil ->
        %Chapter{}
        |> Chapter.changeset(%{
          work_id: work_id,
          volume_id: volume_id,
          seq: seq,
          title: title,
          summary: summary,
          status: StructureStatus.planned()
        })
        |> Repo.insert()

      %Chapter{} = existing ->
        attrs =
          %{title: title, summary: summary}
          |> Enum.reject(fn {_k, v} -> is_nil(v) or v == "" end)
          |> Map.new()

        existing |> Chapter.changeset(attrs) |> Repo.update()
    end
  end

  defp ensure_default_volume(work_id, preferred_title) do
    case Volume
         |> where([v], v.work_id == ^work_id)
         |> order_by([v], asc: v.seq)
         |> limit(1)
         |> Repo.one() do
      %Volume{} = vol ->
        vol

      nil ->
        {:ok, vol} =
          %Volume{}
          |> Volume.changeset(%{
            work_id: work_id,
            title: preferred_title || "第一卷",
            seq: 1,
            status: StructureStatus.planned()
          })
          |> Repo.insert()

        vol
    end
  end

  defp ensure_default_scene(work_id, %Chapter{} = chapter) do
    case Scene
         |> where([s], s.work_id == ^work_id and s.chapter_id == ^chapter.id)
         |> order_by([s], asc: s.seq)
         |> limit(1)
         |> Repo.one() do
      %Scene{} = scene ->
        scene

      nil ->
        {:ok, scene} =
          %Scene{}
          |> Scene.changeset(%{
            work_id: work_id,
            chapter_id: chapter.id,
            title: chapter.title,
            seq: 1,
            status: StructureStatus.drafting()
          })
          |> Repo.insert()

        scene
    end
  end

  defp next_chapter_seq(work_id) do
    (Chapter |> where([c], c.work_id == ^work_id) |> select([c], max(c.seq)) |> Repo.one() || 0) +
      1
  end

  defp normalize_narrative_role(val) when is_binary(val) do
    up = String.upcase(String.trim(val))
    if NarrativeRole.valid?(up), do: up, else: nil
  end

  defp normalize_narrative_role(_), do: nil

  defp normalize_memory_type(val) when is_binary(val) do
    case String.downcase(String.trim(val)) do
      "foreshadowing" ->
        MemoryType.foreshadowing()

      "plot_fact" ->
        MemoryType.plot_fact()

      "style_rule" ->
        MemoryType.style_rule()

      "constraint" ->
        MemoryType.constraint()

      other ->
        up = String.upcase(other)
        if MemoryType.valid?(up), do: up, else: MemoryType.world_rule()
    end
  end

  defp normalize_memory_type(_), do: MemoryType.world_rule()

  defp normalize_string_list(list) when is_list(list) do
    list
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp normalize_string_list(_), do: []

  defp parse_pos_int(v) when is_integer(v) and v > 0, do: v

  defp parse_pos_int(v) when is_binary(v) do
    case Integer.parse(String.trim(v)) do
      {n, ""} when n > 0 -> n
      _ -> nil
    end
  end

  defp parse_pos_int(_), do: nil

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp field(_, _), do: nil

  defp cast_uuid(id) when is_binary(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> {:ok, uuid}
      :error -> {:error, :invalid_id}
    end
  end
end

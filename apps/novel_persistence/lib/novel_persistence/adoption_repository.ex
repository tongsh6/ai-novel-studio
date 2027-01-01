defmodule NovelPersistence.AdoptionRepository do
  @moduledoc """
  作者采纳边界的唯一持久化事务层。
  只有作者明确采纳的候选才由此写入作品权威表。已有成果与提案完全一致时，只记录实际依据。
  """

  import Ecto.Query

  alias NovelFoundation.Enums.{
    AdoptionStatus,
    MemoryScope,
    MemorySourceType,
    MemoryStatus,
    MemoryType
  }

  alias NovelDomain.{
    AuthorActionInput,
    AuthorLiteral,
    CandidateLineage,
    CandidateVersion,
    FulfilledProposal,
    OutlineProposal,
    ProseCandidate,
    StructureProposal,
    WorkProfile,
    WorldSetting
  }

  alias NovelPersistence.{
    CreativeMaterialRepo,
    InteractionRepo,
    OutlineRepository,
    ProseRepository,
    ReadingProjectionRepo,
    Repo,
    WorkArchiveRepo,
    WorkDecisionRepo,
    WorkStructureRepo
  }

  alias NovelPersistence.Schemas.{
    Character,
    Interaction,
    MemoryItem,
    Work
  }

  @decision_actions AuthorActionInput.decision_types()
  @occupied_reason "prose_creation_target_occupied"
  @structured_creative_types ["character_seed", "world_setting"]
  @pending_archive_types ["outline", "work_profile" | @structured_creative_types]

  @doc "读取实际交付历史。会话只核其所需原件；版本编号仍以全书真实来路为准。"
  def delivery_history(work_id, selector \\ :all) do
    read = fn ->
      records = delivery_records(work_id)
      entries = Enum.map(records, &elem(&1, 1))
      lineage = lineage_projection(entries)
      selected = select_deliveries(lineage, selector)
      refs = MapSet.new(selected, & &1["artifact_id"])
      sources = Map.new(selected, &{&1["artifact_id"], &1})

      projected =
        records
        |> Enum.filter(fn {_, entry} -> MapSet.member?(refs, entry["artifact_id"]) end)
        |> Enum.map(fn {row, entry} -> {row, Map.fetch!(sources, entry["artifact_id"])} end)
        |> project_revision_targets(work_id)
        |> Enum.map(&elem(&1, 1))
        |> project_creative_reviews(work_id)
        |> with_structured_edits(work_id)

      occupied = occupied_targets(projected, work_id)
      %{deliveries: Enum.map(projected, &project_reference(&1, occupied))}
    end

    if Repo.in_transaction?() do
      read.()
    else
      {:ok, history} = Repo.transaction(read)
      history
    end
  end

  @doc "Original delivered entries and verified lineage for explicit manuscript lookup, without write eligibility projections."
  def delivery_search_entries(work_id) do
    work_id
    |> delivery_records()
    |> Enum.map(&elem(&1, 1))
    |> lineage_projection()
  end

  defp select_deliveries(entries, :all), do: entries

  defp select_deliveries(entries, {:refs, refs}) do
    ids = MapSet.new(refs)
    Enum.filter(entries, &MapSet.member?(ids, "artifact:" <> &1["artifact_id"]))
  end

  # 会话实际拥有或引用的原件，外加真实版本来路。这里不作写入资格计算。
  defp select_deliveries(entries, {:session, session, refs}) do
    selected =
      Enum.reduce(entries, MapSet.new(refs), fn entry, acc ->
        if entry["source_session_id"] == session,
          do: MapSet.put(acc, "artifact:" <> entry["artifact_id"]),
          else: acc
      end)

    select_deliveries(entries, {:refs, delivery_sources(entries, selected)})
  end

  defp delivery_sources(entries, refs) do
    expanded =
      Enum.reduce(entries, refs, fn entry, acc ->
        if MapSet.member?(refs, "artifact:" <> entry["artifact_id"]) do
          links =
            [entry["draft_origin"], get_in(entry, ["revision_source", "artifact_ref"])]

          Enum.reduce(Enum.filter(links, &is_binary/1), acc, &MapSet.put(&2, &1))
        else
          acc
        end
      end)

    if MapSet.equal?(refs, expanded), do: refs, else: delivery_sources(entries, expanded)
  end

  defp occupied_targets(entries, work_id) do
    if Enum.any?(entries, fn entry ->
         AuthorActionInput.pending_delivery?(entry) and
           entry["artifact_type"] == "prose_fragment" and
           get_in(entry, ["payload", "mode"]) == "create"
       end) do
      case ReadingProjectionRepo.position_snapshot(work_id) do
        {:ok, positions} -> ProseRepository.occupied_creation_targets(positions)
        _ -> MapSet.new()
      end
    else
      MapSet.new()
    end
  end

  defp with_structured_edits(entries, work) do
    refs =
      for entry <- entries,
          AuthorActionInput.editable_field(entry) == "volume_plan" or
            AuthorActionInput.design_fields(entry) != [] or
            AuthorActionInput.profile_editable?(entry),
          do: "artifact:" <> entry["artifact_id"]

    edits = InteractionRepo.structured_edits(work, refs)

    Enum.map(entries, fn entry ->
      key =
        {entry["source_session_id"], entry["source_turn_ref"],
         "artifact:" <> entry["artifact_id"]}

      if edit = edits[key] do
        Map.merge(entry, edit, fn
          "edited_profile_fields", historical, current -> Map.merge(historical, current)
          "edit_author_input_refs", historical, current -> Enum.uniq(historical ++ current)
          _, actual, _ -> actual
        end)
      else
        entry
      end
    end)
  end

  @doc "在真实交付历史上投影来源及稿号，不依赖独立候选归组。"
  def lineage_projection(entries) do
    {versions, lineage} = delivery_lineage(entries)

    Enum.zip_with(versions, entries, &CandidateLineage.describe(lineage, &1, &2))
    |> CandidateLineage.number_drafts(lineage)
  end

  defp delivery_lineage(entries) do
    versions = Enum.map(entries, &CandidateVersion.from_entry/1)
    {versions, CandidateLineage.build(versions)}
  end

  defp project_reference(entry, occupied) do
    if occupied_reference?(entry, occupied), do: reference_projection(entry), else: entry
  end

  defp occupied_reference?(entry, targets_or_work) do
    AuthorActionInput.pending_delivery?(entry) and entry["artifact_type"] == "prose_fragment" and
      match?({:ok, _}, ProseCandidate.revision_body(entry["payload"])) and
      ProseRepository.creation_target_occupied?(targets_or_work, entry["payload"])
  end

  # 原件可读，只有真实效果保留资格；不存在独立讨论动作。
  defp reference_projection(entry, reason \\ @occupied_reason) do
    entry
    |> Map.put("discussion_only_reason", reason)
    |> keep_discard()
  end

  defp keep_discard(entry) do
    Map.update(
      entry,
      "eligible_effects",
      [],
      &Enum.filter(&1, fn action -> action["action_type"] == "discard" end)
    )
  end

  @doc "Reuse an actual current literal registration for the same source selection and target."
  def author_registration(work_id, key) do
    adoption_records(work_id)
    |> Enum.find_value(fn {_row, entry} ->
      if (AuthorActionInput.pending_delivery?(entry) or
            entry["outcome"] in ["accepted", "edited_accepted"]) and
           get_in(entry, ["payload", "author_source", "registration_key"]) == key,
         do: entry
    end)
  end

  @doc "Read-only qualification for one actual delivery at the decision point. Never refresh its evidence."
  def confirmation_entry(work, entry) do
    entry =
      Map.put_new_lazy(entry, "eligible_effects", fn ->
        AuthorActionInput.content_actions(entry)
      end)

    if Enum.any?(
         entry["eligible_effects"],
         &(&1["action_type"] == "accept" and &1["enabled"] == true and
             is_nil(&1["discussion_reason"]))
       ) do
      case qualification(work, entry) do
        :ok -> entry
        {:error, reason} -> require_review(entry, qualification_reason(reason))
      end
    else
      entry
    end
  end

  defp qualification(work, %{"artifact_type" => "prose_fragment", "payload" => payload}) do
    with :ok <- require_reservation(work, payload["reservation_ref"]),
         do: ProseRepository.confirmation_qualification(work, payload)
  end

  defp qualification(work, %{"artifact_type" => "outline", "payload" => payload}) do
    with {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(work),
         {:ok, _} <- OutlineProposal.replay(snapshot, payload),
         do: :ok
  end

  defp qualification(work, %{"artifact_type" => "structure", "payload" => payload}) do
    with {:ok, snapshot} <- WorkStructureRepo.slot_snapshot(work),
         {:ok, _} <- StructureProposal.replay(snapshot, payload),
         do: :ok
  end

  defp qualification(work, %{"artifact_type" => type, "payload" => payload} = entry)
       when type in ["character_seed", "world_setting"] do
    with :ok <- creation_target_available(work, entry),
         do: CreativeMaterialRepo.verify(work, payload["material_basis"])
  end

  defp qualification(work, %{"artifact_type" => "work_profile"} = entry) do
    expected = get_in(entry, ["formal_context_basis", "versions", "profile"])

    if is_binary(expected) and
         CreativeMaterialRepo.version("profile", WorkArchiveRepo.profile(work)) == expected,
       do: :ok,
       else: {:error, :work_profile_review_required}
  end

  defp qualification(_, _), do: {:error, :adoption_action_unavailable}

  defp qualification_reason(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp qualification_reason({reason, _}) when is_atom(reason), do: Atom.to_string(reason)
  defp qualification_reason(_), do: "candidate_execution_unqualified"

  @doc "Read the actual delivered original, regardless of its later disposition. This is not a write grant."
  def delivery_original(work_id, artifact_id) do
    case delivery_history(work_id, {:refs, ["artifact:" <> artifact_id]}).deliveries do
      [%{"payload" => payload} = entry] when is_map(payload) ->
        {:ok, Map.put(entry, "work_id", work_id)}

      _ ->
        {:error, :candidate_detail_unavailable}
    end
  end

  @doc "Resolve only the bound delivery and its known direct parent for per-request context. Do not load or number the full delivery history."
  def delivery_context(work, id) do
    read = fn ->
      case exact_delivery(work, id) do
        %{"payload" => payload} = entry when is_map(payload) ->
          # The exact original is enough to describe actual state. A direct
          # parent needs its own real record and domain lineage check.
          parent =
            case get_in(payload, ["revision_of", "artifact_ref"]) do
              "artifact:" <> parent_id -> exact_delivery(work, parent_id)
              _ -> nil
            end

          {versions, lineage} = delivery_lineage(Enum.reject([entry, parent], &is_nil/1))
          selected = CandidateLineage.describe(lineage, hd(versions), entry)
          {:ok, Map.put(selected, "work_id", work)}

        _ ->
          {:error, :candidate_detail_unavailable}
      end
    end

    if Repo.in_transaction?() do
      read.()
    else
      {:ok, result} = Repo.transaction(read)
      result
    end
  end

  defp exact_delivery(work, id) do
    Enum.find_value(delivery_records(work, {:artifact, id}), fn {_, entry} ->
      if entry["artifact_id"] == id, do: entry
    end)
  end

  @doc "Read the real pending structured idea, without granting it canon or execution qualification."
  def pending_creative_candidate(work_id, artifact_id) do
    case delivery_original(work_id, artifact_id) do
      {:ok, %{"artifact_type" => type, "payload" => payload, "pending" => true} = entry}
      when type in @pending_archive_types and is_map(payload) ->
        {:ok,
         Map.take(
           entry,
           ~w(artifact_id artifact_type title pending outcome payload proposal_note edited_volume_plan editable_design_fields edited_design_fields formal_context_basis changed_scopes source_interaction_id source_session_id source_turn_ref source_tool_result_ref source_delivered_at eligible_effects discussion_reason discussion_only_reason revision_source edited_profile_fields edit_author_input_refs)
         )}

      _ ->
        {:error, :candidate_detail_unavailable}
    end
  end

  @doc "Read only still-pending creative proposals bound to the actual supplied delivery receipts."
  def pending_creative_proposals(_work_id, []), do: []

  def pending_creative_proposals(work_id, proposals) do
    turns = Enum.map(proposals, & &1.source_turn_ref) |> Enum.uniq()
    bindings = MapSet.new(proposals, &proposal_binding/1)

    for {_row, entry} <- adoption_records(work_id, turns),
        AuthorActionInput.pending_delivery?(entry),
        Enum.any?(entry["eligible_effects"], &(&1["action_type"] == "accept")),
        binding = Map.put(entry, "artifact_ref", "artifact:" <> entry["artifact_id"]),
        MapSet.member?(bindings, fact_binding(binding)),
        do: entry
  end

  @doc "Read the authoritative current structure proposal record."
  def structure_candidate(work_id, artifact_id) do
    case candidate_record(work_id, artifact_id) do
      {_, %{"artifact_type" => "structure", "payload" => payload} = entry} ->
        if StructureProposal.qualified_candidate?(payload),
          do: {:ok, entry},
          else: {:error, :invalid_structure_candidate}

      _ ->
        {:error, :structure_reservation_unavailable}
    end
  end

  def pending_volume_plan(work, id) do
    with {:ok, %{"artifact_type" => "outline"} = entry} <- pending_creative_candidate(work, id),
         "volume_plan" <- AuthorActionInput.editable_field(entry),
         true <- Enum.any?(entry["eligible_effects"], &(&1["action_type"] == "edit_then_accept")) do
      {:ok, entry}
    else
      _ -> {:error, :candidate_revision_unavailable}
    end
  end

  @doc "Find a prior accepted delivery's working design by its actual chapter identity; it is historical, not canon."
  def chapter_working_design(work_id, chapter_id) do
    Enum.find_value(delivery_records(work_id), fn
      {_,
       %{
         "artifact_type" => "prose_fragment",
         "outcome" => outcome,
         "payload" => %{"chapter_id" => ^chapter_id, "working_design" => %{} = design}
       } = entry}
      when outcome in ["accepted", "edited_accepted"] ->
        %{
          "artifact_ref" => "artifact:" <> entry["artifact_id"],
          "source_session_id" => entry["source_session_id"],
          "source_turn_ref" => entry["source_turn_ref"],
          "design" => design,
          "outcome" => outcome
        }

      _ ->
        nil
    end)
  end

  @doc "Resolve pending identity in the work. Reading changes and revising a body have different requirements."
  def pending_prose_candidate(work_id, artifact_id) do
    case candidate_record(work_id, artifact_id) do
      {_, %{"artifact_type" => "prose_fragment", "payload" => payload} = entry}
      when is_map(payload) ->
        if AuthorActionInput.pending_delivery?(entry),
          do: {:ok, Map.put(entry, "work_id", work_id)},
          else: {:error, :candidate_revision_unavailable}

      _ ->
        {:error, :candidate_revision_unavailable}
    end
  end

  @doc "Read the current qualified text field for a question-bound author edit."
  def pending_text_candidate(work, id) do
    with {_, %{} = entry} <- candidate_record(work, id),
         field when field in ["body", "content", "summary"] <-
           AuthorActionInput.editable_field(entry),
         true <- is_binary(entry["payload"][field]),
         true <-
           Enum.any?(
             entry["eligible_effects"],
             &(&1["action_type"] == "edit_then_accept" and &1["enabled"] == true and
                 is_nil(&1["discussion_reason"]))
           ) do
      {:ok, entry}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  @doc "Validate only the typed profile changes of the actual offered original."
  def pending_profile_edit(work, id, source, fields) do
    with {_, %{"source_turn_ref" => ^source} = entry} <- candidate_record(work, id),
         true <- AuthorActionInput.profile_editable?(entry),
         true <-
           Enum.any?(
             entry["eligible_effects"],
             &(&1["action_type"] == "edit_then_accept" and &1["enabled"] and
                 is_nil(&1["discussion_reason"]))
           ),
         {:ok, _, _} <- edited_input(entry, %{"profile_edit" => fields}) do
      {:ok, entry}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  @doc "Validate the offered design values against the original and its current actual basis."
  def pending_design_edit(work, id, source, fields) do
    with {_, %{"source_turn_ref" => ^source} = entry} <- candidate_record(work, id),
         [_ | _] <- AuthorActionInput.design_fields(entry),
         true <-
           Enum.any?(
             entry["eligible_effects"],
             &(&1["action_type"] == "edit_then_accept" and &1["enabled"] and
                 is_nil(&1["discussion_reason"]))
           ),
         {:ok, revised, _} <- edited_design_input(work, entry, fields) do
      {:ok, entry, revised}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  @doc "原件与每次已提交手改分别查阅。不能从相同的正文或章名推断提交来源。"
  def prose_version(work, session, %{"payload" => %{"body" => body}} = entry, version)
      when is_binary(body) do
    choices = prose_version_choices(work, [session], entry)

    cond do
      is_nil(version) and map_size(choices) == 1 ->
        {:ok, entry}

      is_nil(version) ->
        labels = Enum.map(choices, fn {key, choice} -> choice.label <> " " <> key end)
        {:error, {:candidate_version_required, labels}}

      choice = choices[version] ->
        {:ok, prose_read_version(entry, choice)}

      true ->
        {:error, :stale_candidate_base}
    end
  end

  def prose_version(_, _, entry, nil), do: {:ok, entry}
  def prose_version(_, _, _, _), do: {:error, :stale_candidate_base}

  def prose_read_version(entry, %{edit: nil}), do: entry

  def prose_read_version(entry, choice) do
    source =
      choice.source
      |> Map.put("original_hash", ProseCandidate.body_hash(entry["payload"]["body"]))
      |> Map.merge(Map.take(choice.edit, ["edited_chapter_title"]))

    Map.merge(entry, %{
      "payload" => choice.payload,
      "edit_source" => source,
      "title" => choice.edit["edited_chapter_title"] || entry["title"]
    })
  end

  def prose_version_choices(
        work,
        sessions,
        %{
          "artifact_id" => id,
          "source_turn_ref" => turn,
          "payload" => %{"body" => original} = payload
        } = entry
      )
      when is_binary(original) do
    ref = "artifact:" <> id
    original_hash = ProseCandidate.body_hash(original)

    edits =
      for {session, input, submitted} <-
            submitted_edits(work, sessions, ref, turn, entry["adopted_edit_source"]),
          %{"edited_content" => body} when is_binary(body) <- [submitted],
          edit = Map.take(submitted, ~w(edited_content edited_chapter_title)),
          {:ok, revised} <- [ProseCandidate.edit(payload, edit)],
          into: %{} do
        key = CandidateVersion.submitted_key(id, session, input)

        {key,
         %{
           hash: key,
           session: session,
           edit: edit,
           payload: revised,
           source: CandidateVersion.submitted_source(session, input),
           label:
             "已提交手改 " <>
               (edit["edited_chapter_title"] || entry["title"] || "") <>
               "（author_input:" <> input <> "）"
         }}
      end

    Map.put(edits, original_hash, %{
      hash: original_hash,
      session: entry["source_session_id"],
      edit: nil,
      source: %{"kind" => "original"},
      label: "交付原文"
    })
  end

  def prose_version_choices(_, _, _), do: %{}

  defp submitted_edits(work, sessions, ref, source_turn, adopted) do
    for {session, turn, %{"submission" => submitted}} <-
          InteractionRepo.edit_submissions(work, [ref]),
        session in sessions or CandidateVersion.submitted_source(session, turn) == adopted,
        input =
          submitted["profile_edit"] || submitted["outline_edit"] ||
            submitted["content_edit"] || submitted["material"],
        is_map(input),
        (input["artifact_ref"] || input["candidate_ref"]) == ref,
        input["source_turn_ref"] == source_turn,
        do: {session, turn, input}
  end

  @structured_types ~w(outline structure character_seed work_profile world_setting)
  @historical_edits ~w(edited_volume_plan edited_design_fields edited_profile_fields edit_author_input_refs edited_content editable_design_fields profile_edit)

  @doc "真实结构稿原件、逐次发送的手改以及实际处置记录能还原的内容；不回放当前作品。"
  def structured_version_choices(work, sessions, %{"artifact_type" => type} = entry)
      when type in @structured_types do
    ref = "artifact:" <> entry["artifact_id"]
    original = structured_original(entry)
    original_source = %{"kind" => "original"}
    original_choice = structured_choice(original, original_source, "交付原文", nil)

    submissions =
      for {session, turn, input} <-
            submitted_edits(
              work,
              sessions,
              ref,
              entry["source_turn_ref"],
              entry["adopted_edit_source"]
            ),
          edit = structured_edit_input(input),
          {:ok, revised} <- [restore_structured(original, edit)] do
        source = CandidateVersion.submitted_source(session, turn)
        structured_choice(revised, source, "已提交手改（author_input:" <> turn <> "）", edit)
      end

    adopted =
      if entry["outcome"] == "edited_accepted" and is_nil(entry["adopted_edit_source"]) do
        case restore_structured(original, structured_resolution_edit(entry)) do
          {:ok, revised} ->
            source =
              %{
                "kind" => "adopted_edit",
                "source_interaction_id" => entry["source_interaction_id"]
              }
              |> Map.merge(Map.take(entry, ~w(author_input_ref confirmation_ref)))

            [structured_choice(revised, source, "实际采用的手改", structured_resolution_edit(entry))]

          _ ->
            []
        end
      else
        []
      end

    Map.new([original_choice | submissions ++ adopted], &{&1.hash, &1})
  end

  def structured_version_choices(_, _, _), do: %{}

  defp structured_original(entry), do: Map.drop(entry, @historical_edits)

  defp structured_choice(entry, source, label, edit) do
    hash = CandidateVersion.structured_hash(entry["artifact_id"], entry["payload"], source, edit)

    %{
      hash: hash,
      session: source["session_id"] || entry["source_session_id"],
      label: label,
      structured: true,
      edit: edit,
      payload: entry["payload"],
      source: source
    }
  end

  defp structured_edit_input(%{"fields" => fields}), do: %{"profile_edit" => fields}
  defp structured_edit_input(%{"volume_plan" => plan}), do: %{"volume_plan" => plan}
  defp structured_edit_input(%{"design_fields" => fields}), do: %{"design_fields" => fields}
  defp structured_edit_input(%{"edited_content" => text}), do: %{"edited_content" => text}
  defp structured_edit_input(_), do: nil

  defp structured_resolution_edit(entry) do
    cond do
      is_map(entry["profile_edit"]) -> %{"profile_edit" => entry["profile_edit"]}
      is_map(entry["edited_volume_plan"]) -> %{"volume_plan" => entry["edited_volume_plan"]}
      is_map(entry["edited_design_fields"]) -> %{"design_fields" => entry["edited_design_fields"]}
      is_binary(entry["edited_content"]) -> %{"edited_content" => entry["edited_content"]}
      true -> nil
    end
  end

  # Only restore submitted values at the original field paths. A historical design
  # preview/effect derived from a prior formal snapshot cannot be recreated from today's work.
  defp restore_structured(entry, %{"design_fields" => fields}) do
    with {:ok, payload} <-
           NovelDomain.DeliveredFieldEdit.apply(
             entry["payload"],
             AuthorActionInput.design_fields(entry),
             fields
           ) do
      {:ok, %{entry | "payload" => without_historical_projection(payload)}}
    end
  end

  defp restore_structured(entry, %{"volume_plan" => plan} = input) when is_map(plan) do
    with {:ok, revised, _} <- edited_input(entry, input),
         do: {:ok, Map.update!(revised, "payload", &without_historical_projection/1)}
  end

  defp restore_structured(entry, input) when is_map(input) do
    with {:ok, revised, _} <- edited_input(entry, input), do: {:ok, revised}
  end

  defp restore_structured(_, _), do: {:error, :adoption_edit_unavailable}

  defp without_historical_projection(payload) do
    fields = ~w(preview structure_changes created_objects updated_objects)
    payload = Map.drop(payload, fields)

    if is_map(payload["structure"]),
      do: Map.update!(payload, "structure", &Map.drop(&1, fields)),
      else: payload
  end

  @doc "Selected read projection; the existing merged editing view and author decisions are unchanged."
  def structured_read_version(entry, %{structured: true} = choice) do
    entry
    |> structured_original()
    |> Map.put("payload", choice.payload)
    |> Map.put("edit_source", choice.source)
    |> put_structured_edit_scope(choice.edit)
    |> Map.put("title", get_in(choice.edit || %{}, ["volume_plan", "title"]) || entry["title"])
    |> expose_design_fields()
  end

  defp put_structured_edit_scope(entry, edit) when is_map(edit) do
    [{kind, value}] = Map.to_list(edit)
    fields = if is_map(value), do: Map.keys(value) |> Enum.sort(), else: [kind]
    entry |> Map.put("edit_kind", kind) |> Map.put("edited_fields", fields)
  end

  defp put_structured_edit_scope(entry, _), do: entry

  @doc "Read the stored basis of a real work-scoped candidate, not user-provided observation IDs."
  def candidate_materials(work_id, artifact_id) do
    case candidate_record(work_id, artifact_id) do
      {_, %{"payload" => %{"material_basis" => bases}, "source_session_id" => session}}
      when is_list(bases) and is_binary(session) ->
        {:ok, session, bases}

      _ ->
        {:error, :candidate_materials_unavailable}
    end
  end

  defp candidate_record(work_id, artifact_id) do
    delivery_records(work_id, {:artifact, artifact_id})
    |> Enum.filter(fn {_row, entry} -> entry["artifact_id"] == artifact_id end)
    |> project_revision_targets(work_id)
    |> List.first()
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

      direct =
        InteractionRepo.committed_structure_corrections(work_id, session_id, delivered_refs)

      changes = WorkDecisionRepo.changes(work_id, session_id, delivered_refs)

      Enum.sort_by(actions ++ direct ++ changes, &{&1["occurred_at"], &1["decision_id"]}) ++
        recorded_resolutions(work_id, remaining)
    end)
  end

  defp recorded_resolutions(_work_id, []), do: []

  defp recorded_resolutions(work_id, proposals) do
    refs = Enum.map(proposals, & &1.artifact_ref) |> Enum.uniq()
    bindings = MapSet.new(proposals, &proposal_binding/1)

    facts =
      for {_, fact} <- InteractionRepo.delivery_resolutions(work_id, refs),
          fact["material_kind"] == "recorded_resolution",
          MapSet.member?(bindings, fact_binding(fact)),
          do: fact

    source_ids =
      for fact <- facts,
          source = get_in(fact, ["adopted_effect", "fulfilled_by"]),
          is_binary(source),
          do: source

    sources = InteractionRepo.fulfillment_sources(work_id, source_ids)

    facts
    |> Enum.sort_by(& &1["artifact_ref"])
    |> Enum.map(fn fact ->
      case sources[get_in(fact, ["adopted_effect", "fulfilled_by"])] do
        nil -> fact
        source -> Map.put(fact, "fulfillment_source", source)
      end
    end)
  end

  defp proposal_binding(proposal),
    do:
      {proposal.artifact_ref, proposal.source_session_id, proposal.source_turn_ref,
       proposal.source_tool_result_ref}

  defp fact_binding(fact),
    do:
      {fact["artifact_ref"], fact["source_session_id"], fact["source_turn_ref"],
       fact["source_tool_result_ref"]}

  @doc "正式资产的作者直接操作；稿件取舍或讨论只通过主对话及统一问答。"
  def decide(work_id, session_id, action, hooks \\ %{})
      when is_binary(work_id) and is_binary(session_id) and is_map(action) do
    if field(action, :action_type) in (@decision_actions ++
                                         ["discuss_candidate", "close_candidate"]) do
      {:error, :adoption_action_unavailable}
    else
      Repo.transaction(
        fn ->
          case decide_current(work_id, session_id, action, :standalone, hooks) do
            {:ok, receipt} -> receipt
            {:error, reason} -> Repo.rollback(reason)
          end
        end,
        mode: :immediate
      )
    end
  end

  def commit_question_effect!(work_id, session_id, question, resolution, hooks) do
    choice = resolution["candidate_ref"]

    effect =
      if resolution["response_kind"] == "choice" and resolution["status"] == "answered" do
        Enum.find_value(question["options"] || [], fn option ->
          if option["value"] == choice, do: option["candidate_effect"]
        end)
      end

    if effect do
      ref = question["question_ref"]
      action_id = resolution["action_id"]

      with true <- is_nil(question["answer_scope"]) and is_nil(resolution["answer_scope"]),
           %Interaction{
             content: %{
               "author_question_ref" => ^ref,
               "action_id" => ^action_id,
               "candidate_ref" => ^choice,
               "submission" => submitted
             }
           } <-
             InteractionRepo.author_submission({work_id, session_id}, resolution["submission_id"]),
           true <- current_question?(work_id, question) do
        edit = submitted["content_edit"] || submitted["outline_edit"] || submitted["profile_edit"]

        source =
          if versioned_edit?(edit),
            do: CandidateVersion.submitted_source(session_id, resolution["submission_id"])

        action = question_action!(work_id, effect, edit)

        commit_bound_answer!(
          work_id,
          session_id,
          action,
          resolution["submission_id"],
          hooks,
          source
        )
      else
        _ -> Repo.rollback(:question_changed)
      end
    else
      nil
    end
  end

  defp question_action!(
         work,
         %{"action_type" => "accept", "target_ref" => id, "source_turn_ref" => source} = effect,
         %{"artifact_ref" => "artifact:" <> id, "source_turn_ref" => source, "fields" => fields} =
           submitted
       )
       when map_size(submitted) == 3 do
    with {:ok, entry} <- pending_profile_edit(work, id, source, fields),
         {:ok, revised, _} <- edited_input(entry, %{"profile_edit" => fields}),
         %{} = edit <-
           Enum.find(
             entry["eligible_effects"],
             &(&1["action_type"] == "edit_then_accept" and &1["enabled"] and
                 is_nil(&1["discussion_reason"]))
           ) do
      if revised["payload"] == entry["payload"],
        do: effect,
        else: Map.put(edit, "payload", %{"profile_edit" => fields})
    else
      _ -> Repo.rollback(:question_changed)
    end
  end

  defp question_action!(
         work,
         %{"action_type" => "accept", "target_ref" => id, "source_turn_ref" => source} = effect,
         %{
           "artifact_ref" => "artifact:" <> id,
           "source_turn_ref" => source,
           "design_fields" => fields
         } = submitted
       )
       when map_size(submitted) == 3 do
    with {:ok, entry, revised} <- pending_design_edit(work, id, source, fields),
         %{} = edit <-
           Enum.find(
             entry["eligible_effects"],
             &(&1["action_type"] == "edit_then_accept" and &1["enabled"] and
                 is_nil(&1["discussion_reason"]))
           ) do
      if revised["payload"] == entry["payload"],
        do: effect,
        else: Map.put(edit, "payload", %{"design_fields" => fields})
    else
      _ -> Repo.rollback(:question_changed)
    end
  end

  defp question_action!(_, effect, nil), do: effect

  defp question_action!(
         work,
         %{"action_type" => "accept", "target_ref" => id, "source_turn_ref" => turn},
         %{"artifact_ref" => "artifact:" <> id, "source_turn_ref" => turn} = submitted
       ) do
    candidate =
      if Map.has_key?(submitted, "volume_plan"),
        do: pending_volume_plan(work, id),
        else: pending_text_candidate(work, id)

    with {:ok, entry} <- candidate,
         %{} = edit <-
           Enum.find(
             entry["eligible_effects"],
             &(&1["action_type"] == "edit_then_accept" and &1["source_turn_ref"] == turn and
                 &1["enabled"] == true and is_nil(&1["discussion_reason"]))
           ) do
      input = Map.drop(submitted, ~w(artifact_ref source_turn_ref))
      field = AuthorActionInput.editable_field(entry)

      # Opening an editor is not itself a change to the material.
      if map_size(input) == 1 and is_binary(input["edited_content"]) and
           input["edited_content"] == entry["payload"][field] do
        accept =
          Enum.find(
            entry["eligible_effects"],
            &(&1["action_type"] == "accept" and &1["enabled"] == true and
                is_nil(&1["discussion_reason"]))
          )

        accept || Repo.rollback(:question_changed)
      else
        Map.put(edit, "payload", input)
      end
    else
      _ -> Repo.rollback(:question_changed)
    end
  end

  defp question_action!(_, _, _), do: Repo.rollback(:question_changed)

  defp versioned_edit?(%{"edited_content" => _}), do: true
  defp versioned_edit?(%{"volume_plan" => _}), do: true
  defp versioned_edit?(_), do: false

  defp commit_bound_answer!(
         work_id,
         session_id,
         effect,
         submission,
         hooks,
         selected_source
       ) do
    expected =
      if effect["action_type"] in ["accept", "edit_then_accept"], do: "adopted", else: "discarded"

    # 作出决定的发言和实际采用的手改分别留存。同文也不改变原提交的归属。
    action = Map.put(effect, "author_input_ref", "author_input:" <> submission)

    action =
      if selected_source,
        do: Map.put(action, "adopted_edit_source", selected_source),
        else: action

    case decide_current(work_id, session_id, action, :answer, hooks) do
      {:ok, %{action_status: ^expected} = receipt} ->
        Map.merge(effect, %{
          "receipt" => InteractionRepo.stringify_keys(receipt),
          "author_input_ref" => "author_input:" <> submission
        })

      # 资格核准之后仍可能因实际文稿或取材变化回滚，保留写入端的业务原因。
      {:error, reason} when is_atom(reason) ->
        Repo.rollback(reason)

      _ ->
        Repo.rollback(:question_changed)
    end
  end

  @doc "Only versions of this exact delivery existing when this author submission was made."
  def decision_version_options(work, session, entry, %Interaction{} = author) do
    sessions = Enum.uniq([session, entry["source_session_id"]])
    versions = prose_version_choices(work, sessions, entry)

    versions =
      if versions == %{}, do: structured_version_choices(work, sessions, entry), else: versions

    versions =
      if versions == %{},
        do: %{nil => %{hash: nil, label: "交付原件", source: %{"kind" => "original"}}},
        else: versions

    rows =
      versions
      |> Map.values()
      |> Enum.flat_map(fn choice ->
        case choice.source do
          %{"session_id" => s, "author_input_ref" => "author_input:" <> ref} -> [{s, ref}]
          _ -> []
        end
      end)
      |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
      |> Map.new(fn {s, refs} -> {s, InteractionRepo.author_submissions({work, s}, refs)} end)

    prior = Map.filter(versions, fn {_, choice} -> version_available?(choice, rows, author) end)

    available =
      Map.filter(prior, fn {_, choice} ->
        choice.source["kind"] == "original" or choice.session == session
      end)

    material = author.content["submission"]["material"]
    bound = bound_decision_version(material, entry, author)

    options =
      case bound do
        :unbound -> available
        {:bound, hash} -> Map.take(available, [hash])
        :invalid -> %{}
      end

    %{
      versions: options,
      required: bound == :unbound and map_size(prior) > 1,
      unavailable_versions: map_size(prior) > map_size(available),
      later_versions: map_size(prior) < map_size(versions)
    }
  end

  defp version_available?(%{source: %{"kind" => "original"}}, _, _), do: true

  defp version_available?(
         %{source: %{"session_id" => s, "author_input_ref" => "author_input:" <> ref}},
         rows,
         author
       ) do
    case get_in(rows, [s, ref]) do
      %Interaction{} = source ->
        (source.session_id == author.session_id and source.turn_id == author.turn_id) or
          DateTime.compare(source.inserted_at, author.inserted_at) == :lt

      _ ->
        false
    end
  end

  defp version_available?(_, _, _), do: false

  defp bound_decision_version(
         %{"candidate_ref" => "artifact:" <> id} = material,
         %{"artifact_id" => id, "artifact_type" => type} = entry,
         author
       ) do
    cond do
      material["read_only"] == true or is_map(material["selection"]) or
          not is_nil(material["byte_range"]) ->
        :invalid

      is_binary(material["edited_content"]) or is_map(material["volume_plan"]) ->
        {:bound, CandidateVersion.submitted_key(id, author.session_id, author.turn_id)}

      type == "prose_fragment" and is_binary(entry["payload"]["body"]) ->
        {:bound, ProseCandidate.body_hash(entry["payload"]["body"])}

      true ->
        :unbound
    end
  end

  defp bound_decision_version(_, _, _), do: :unbound

  defp resolve_decision_version!(work, session, entry, author, hash) do
    %{versions: choices, required: required} =
      decision_version_options(work, session, entry, author)

    cond do
      is_binary(hash) and Map.has_key?(choices, hash) ->
        Map.fetch!(choices, hash)

      is_nil(hash) and not required and map_size(choices) == 1 ->
        choices |> Map.values() |> hd()

      is_nil(hash) and required ->
        Repo.rollback(
          {:candidate_version_required, Enum.map(choices, fn {_, choice} -> choice.label end)}
        )

      true ->
        Repo.rollback(:stale_candidate_base)
    end
  end

  # 自然语言决定只引用已收到的版本。工具不能提交替换内容，手改仍走题内修改后确认的动作。

  defp commit_dialogue!(work, session, action, row, hash, entry, hooks) do
    choice =
      case action["action_type"] do
        "discard" ->
          if hash != nil or decision_version_options(work, session, entry, row).later_versions,
            do: Repo.rollback(:stale_candidate_base)

          nil

        "accept" ->
          resolve_decision_version!(work, session, entry, row, hash)
      end

    edit =
      if choice && choice[:edit] do
        fields =
          case choice.edit do
            %{"profile_edit" => values} -> %{"fields" => values}
            other -> other
          end

        Map.merge(fields, %{
          "artifact_ref" => "artifact:" <> entry["artifact_id"],
          "source_turn_ref" => entry["source_turn_ref"]
        })
      end

    effect = question_action!(work, action, edit)

    source = if versioned_edit?(edit), do: choice.source
    committed = commit_bound_answer!(work, session, effect, row.turn_id, hooks, source)

    Map.put(committed, "candidate_base_hash", hash)
  end

  defp replay_decision!(committed, type, hash) do
    expected =
      if committed["action_type"] == "edit_then_accept",
        do: "accept",
        else: committed["action_type"]

    if type == expected and hash == committed["candidate_base_hash"],
      do: Map.put(committed["receipt"], "duplicate", true),
      else: Repo.rollback(:submission_conflict)
  end

  # 同一句原话可处理多份交付，每份交付独立重放。
  defp dialogue_committed_effects(content),
    do: Map.get(content, "committed_candidate_effects", %{})

  @doc "读取指定作者输入已办理的交付回执，不从模型自述或候选状态推断。"
  def dialogue_receipts(work, session, submission) do
    case InteractionRepo.author_submission({work, session}, submission) do
      %Interaction{content: content} ->
        content |> dialogue_committed_effects() |> Map.values() |> Enum.map(& &1["receipt"])

      _ ->
        []
    end
  end

  @doc "核实当前作者输入是否已经实际采纳指定交付，不从候选状态或旧会话推断。"
  def dialogue_adopted?(work, session, submission, id, source_turn) do
    with %Interaction{content: content} <-
           InteractionRepo.author_submission({work, session}, submission),
         %{
           "receipt" => %{
             "action_status" => "adopted",
             "source_turn_ref" => ^source_turn,
             "target_artifact_ref" => ^id
           }
         } <- Map.get(dialogue_committed_effects(content), id) do
      true
    else
      _ -> false
    end
  end

  defp matches_source?({turn, call}, entry, _) do
    entry["source_turn_ref"] == turn and (is_nil(call) or entry["source_tool_result_ref"] == call)
  end

  @doc "只读取指定真实交付的当前资格，不构造整个作品的稿件库存。"
  def delivery_for_decision(work, id) do
    case candidate_record(work, id) do
      {_, entry} ->
        [qualified] =
          [entry]
          |> project_creative_reviews(work)
          |> with_structured_edits(work)

        {:ok, project_reference(qualified, work)}

      _ ->
        {:error, :candidate_detail_unavailable}
    end
  end

  defp pending_delivery(work, id) do
    case delivery_for_decision(work, id) do
      {:ok, %{"pending" => true} = entry} -> entry
      _ -> nil
    end
  end

  defp dialogue_material_allows?(submission, id) do
    ref = "artifact:" <> id

    case submission["material"] do
      nil ->
        submission["visible_material_ref"] != ref

      %{"candidate_ref" => ^ref} = material ->
        material["read_only"] != true and is_nil(material["byte_range"]) and
          not is_map(material["selection"]) and submission["visible_material_ref"] != ref

      _ ->
        false
    end
  end

  @doc "普通对话按作者输入与交付身份核对回执。首次办理时复核交付时间和当前资格。"
  def apply_dialogue_decision(
        work,
        session,
        %Interaction{id: input_id, turn_id: submission},
        id,
        origin,
        type,
        hash,
        hooks \\ %{}
      )
      when type in ["accept", "discard"] do
    Repo.transaction(
      fn ->
        with {:ok, %{status: "ACTIVE"}} <- author_session(work, session),
             %Interaction{id: ^input_id, content: %{"submission" => %{"kind" => kind}} = content} =
               row <-
               InteractionRepo.author_submission({work, session}, submission),
             true <- kind in ["start", "steer"],
             true <- dialogue_material_allows?(content["submission"], id) do
          committed_effects = dialogue_committed_effects(content)

          case Map.get(committed_effects, id) do
            %{"target_ref" => ^id} = committed ->
              replay_decision!(committed, type, hash)

            nil ->
              with %{
                     "eligible_effects" => actions
                   } = offered <-
                     pending_delivery(work, id),
                   true <- matches_source?(origin, offered, committed_effects),
                   true <- delivery_precedes?(offered, row, type) do
                effect =
                  Enum.find(actions, &(&1["action_type"] == type and &1["enabled"] == true))

                reason = offered["discussion_only_reason"] || offered["discussion_reason"]

                if type == "accept" and is_binary(reason),
                  do:
                    Repo.rollback(
                      {:adoption_action_unavailable, %{"discussion_reason" => reason}}
                    )

                if is_nil(effect), do: Repo.rollback(:adoption_action_unavailable)
                committed = commit_dialogue!(work, session, effect, row, hash, offered, hooks)
                {ready, committed} = pop_in(committed, ["receipt", "review_ready"])

                updated =
                  Map.put(
                    row.content,
                    "committed_candidate_effects",
                    Map.put(committed_effects, id, committed)
                  )

                row |> Ecto.Changeset.change(content: updated) |> Repo.update!()

                if ready == true,
                  do: Map.put(committed["receipt"], "review_ready", true),
                  else: committed["receipt"]
              else
                _ -> Repo.rollback(:adoption_action_unavailable)
              end

            _ ->
              Repo.rollback(:submission_conflict)
          end
        else
          _ -> Repo.rollback(:author_source_required)
        end
      end,
      mode: :immediate
    )
  end

  @doc "同句原文例外必须是这次实际登记委托本身；origin 标志不授予写权。"
  def delivery_precedes?(entry, %Interaction{} = author, type) do
    case DateTime.from_iso8601(entry["source_delivered_at"] || "") do
      {:ok, delivered, _} ->
        DateTime.compare(delivered, author.inserted_at) == :lt or
          same_verbatim_request?(entry, author, type)

      _ ->
        false
    end
  end

  defp same_verbatim_request?(
         %{"payload" => %{"origin" => "author_verbatim", "author_source" => proof}} = entry,
         author,
         "accept"
       ) do
    request = proof["request"]
    text = author.content["text"]

    is_binary(text) and proof["work_id"] == author.work_id and
      proof["session_id"] == author.session_id and
      entry["source_session_id"] == author.session_id and
      request == %{
        "ref" => "author_input:" <> author.turn_id,
        "start_byte" => 0,
        "end_byte" => byte_size(text),
        "message_hash" => AuthorLiteral.hash(text)
      } and
      verify_author_source(author.work_id, entry) == :ok
  end

  defp same_verbatim_request?(_, _, _), do: false

  @doc "Apply only an effect bound to an actually answered question, preserving its author source."
  def apply_question_answer(
        work_id,
        session_id,
        submission,
        artifact_id,
        type,
        visible_ref,
        hash,
        hooks \\ %{}
      )
      when type in ["accept", "discard"] do
    Repo.transaction(
      fn ->
        with %Interaction{content: input} = author <-
               InteractionRepo.author_submission({work_id, session_id}, submission),
             true <- is_nil(input["answer_scope"]) and is_nil(input["candidate_ref"]),
             ref when is_binary(ref) <- visible_ref || input["author_question_ref"],
             [row] <-
               from(i in Interaction,
                 where:
                   i.work_id == ^work_id and i.session_id == ^session_id and
                     i.role == "assistant",
                 where:
                   fragment(
                     "json_extract(?, '$.turn_result.author_question.question_ref')",
                     i.content
                   ) == ^ref,
                 limit: 2
               )
               |> Repo.all(),
             %{} = question <- get_in(row.content, ["turn_result", "author_question"]),
             true <- submitted_for_question?(visible_ref, ref, submission, author, row, question),
             true <- is_nil(question["answer_scope"]) do
          effect =
            Enum.find_value(question["options"], fn option ->
              case option["candidate_effect"] do
                %{"target_ref" => ^artifact_id, "action_type" => ^type} = effect -> effect
                _ -> nil
              end
            end) || Repo.rollback(:question_effect_not_offered)

          case question["committed_candidate_effect"] do
            %{"target_ref" => ^artifact_id} = committed ->
              replay_decision!(committed, type, hash)

            nil ->
              unless current_question?(work_id, question),
                do: Repo.rollback(:question_changed)

              entry = pending_delivery(work_id, artifact_id)

              if is_nil(entry) or not delivery_precedes?(entry, author, type),
                do: Repo.rollback(:adoption_action_unavailable)

              committed =
                commit_dialogue!(work_id, session_id, effect, author, hash, entry, hooks)

              {ready, committed} = pop_in(committed, ["receipt", "review_ready"])

              result =
                Map.merge(question, %{
                  "committed_candidate_effect" => committed,
                  "status" => "answered",
                  "close_reason" => "answered",
                  "submission_id" => submission
                })

              content = put_in(row.content, ["turn_result", "author_question"], result)

              content =
                update_in(content, ["turn_result", "available_actions"], fn actions ->
                  Enum.reject(actions || [], &(&1["question_ref"] == ref))
                end)

              case row |> Ecto.Changeset.change(content: content) |> Repo.update() do
                {:ok, _} ->
                  if ready == true,
                    do: Map.put(committed["receipt"], "review_ready", true),
                    else: committed["receipt"]

                {:error, reason} ->
                  Repo.rollback(reason)
              end

            _ ->
              Repo.rollback(:question_changed)
          end
        else
          _ -> Repo.rollback(:question_changed)
        end
      end,
      mode: :immediate
    )
  end

  defp submitted_for_question?(nil, ref, submission, author, _, question) do
    author.content["action_id"] == "reply:" <> ref and question["status"] == "answered" and
      question["submission_id"] == submission
  end

  defp submitted_for_question?(ref, ref, _, author, row, question) do
    input = author.content

    input["submission"]["kind"] == "steer" and
      question["question_ref"] == ref and
      (question["material_refs"] == [input["submission"]["visible_material_ref"]] or
         continues_confirmation?(question, author)) and
      input["agent_run_id"] == question["run_id"] and
      input["submission"]["expected_goal_version"] == question["goal_version"] and
      question["status"] == "open" and is_nil(question["later_ref"]) and
      DateTime.compare(row.inserted_at, author.inserted_at) == :lt
  end

  # 另一题不能单凭本次输入可见的原稿取得权限。核对同一原话对同组首个可见项的真实办理记录。
  defp continues_confirmation?(%{"confirmation_ref" => group}, author) when is_binary(group) do
    visible = author.content["submission"]["visible_material_ref"]

    is_binary(visible) and is_nil(author.content["submission"]["material"]) and
      Repo.exists?(
        from(i in Interaction,
          where:
            i.work_id == ^author.work_id and i.session_id == ^author.session_id and
              i.role == "assistant" and i.turn_id != ^author.turn_id,
          where:
            fragment(
              "json_extract(?, '$.turn_result.author_question.confirmation_ref')",
              i.content
            ) == ^group,
          where:
            fragment("json_extract(?, '$.turn_result.author_question.submission_id')", i.content) ==
              ^author.turn_id,
          where:
            fragment(
              "json_extract(?, '$.turn_result.author_question.material_refs[0]')",
              i.content
            ) == ^visible,
          where:
            not is_nil(
              fragment(
                "json_extract(?, '$.turn_result.author_question.committed_candidate_effect.receipt.decision_ref')",
                i.content
              )
            )
        )
      )
  end

  defp continues_confirmation?(_, _), do: false

  @doc "恢复和提交按同一份待决版本和实际可用动作核验。"
  def current_question?(work_id, question) do
    WorkDecisionRepo.current_version?(work_id, question)
  end

  defp decide_current(work_id, session_id, action, origin, hooks) do
    with {:ok, session} <- author_session(work_id, session_id) do
      type = field(action, :action_type)

      cond do
        type == NovelDomain.WorkProfileEdit.type() ->
          NovelPersistence.WorkRepo.edit_profile(
            session,
            InteractionRepo.stringify_keys(action),
            hooks
          )

        NovelDomain.WorkDecisionAction.supports?(type) ->
          WorkDecisionRepo.act(session, InteractionRepo.stringify_keys(action), hooks[:person])

        type == AuthorActionInput.remove_empty_chapter_type() ->
          correct_empty_chapter(session, InteractionRepo.stringify_keys(action))

        origin == :answer ->
          decide_artifact(work_id, session_id, action, hooks)

        true ->
          {:error, :unsupported_action_type}
      end
    end
  end

  defp author_session(work_id, session_id) do
    with {:ok, work_uuid} <- cast_uuid(work_id),
         {:ok, session_uuid} <- cast_uuid(session_id),
         %NovelPersistence.Schemas.WorkSession{work_id: ^work_uuid} = session <-
           Repo.get(NovelPersistence.Schemas.WorkSession, session_uuid) ||
             {:error, :session_not_found} do
      {:ok, session}
    else
      %NovelPersistence.Schemas.WorkSession{} -> {:error, :session_scope_mismatch}
      {:error, reason} -> {:error, reason}
    end
  end

  # Deterministic author commands enter the same immediate transaction as
  # candidate decisions, without fabricating an assistant candidate.
  defp correct_empty_chapter(session, %{"action_id" => id, "target_ref" => target} = action)
       when is_binary(id) and is_binary(target) do
    case InteractionRepo.structure_correction(session.work_id, session.id, id) do
      nil ->
        with true <- session.status == "ACTIVE" || {:error, :session_read_only},
             {:ok, {:chapter, chapter_id}} <- StructureProposal.parse_ref(target),
             {:ok, chapter} <- ReadingProjectionRepo.chapter_content(chapter_id, session.work_id),
             {:ok, plan} <- AuthorActionInput.empty_chapter_plan(chapter, action),
             {:ok, effect} <-
               WorkStructureRepo.apply_slots(
                 session.work_id,
                 plan.operations,
                 plan.expected_bindings
               ),
             {:ok, decision} <-
               InteractionRepo.record_structure_correction(
                 session.work_id,
                 session.id,
                 action,
                 effect
               ) do
          {:ok, correction_receipt(decision, false)}
        else
          {:ok, _} -> {:error, :invalid_structure_ref}
          {:error, _} = error -> error
        end

      %{content: %{"author_decision" => %{"action" => ^action}}} = decision ->
        {:ok, correction_receipt(decision, true)}

      _ ->
        {:error, :submission_conflict}
    end
  end

  defp correct_empty_chapter(_, _), do: {:error, :adoption_source_required}

  defp correction_receipt(decision, duplicate) do
    fact = decision.content["author_decision"]

    %{
      action_status: "corrected",
      duplicate: duplicate,
      decision_ref: "interaction:#{decision.id}",
      receipt_id: "interaction:#{decision.id}",
      effect: fact["adopted_effect"]
    }
  end

  defp decide_artifact(work_id, session_id, action, hooks) do
    artifact_id = field(action, :target_ref)
    source_turn_ref = field(action, :source_turn_ref)
    action_id = field(action, :action_id)
    action_type = field(action, :action_type)

    with true <-
           action_type in @decision_actions ||
             {:error, :unsupported_action_type},
         true <-
           (is_binary(artifact_id) and is_binary(source_turn_ref) and is_binary(action_id)) ||
             {:error, :adoption_source_required},
         {%Interaction{} = row, %{} = entry} <-
           candidate_record(work_id, artifact_id) || {:error, :artifact_not_found},
         true <- row.turn_id == source_turn_ref || {:error, :adoption_source_changed} do
      receipt = %{source_turn_ref: row.turn_id, target_artifact_ref: artifact_id}

      pending = AuthorActionInput.pending_delivery?(entry)

      offered =
        Enum.find(entry["eligible_effects"], fn available ->
          available["action_id"] == action_id and available["action_type"] == action_type and
            available["source_turn_ref"] == source_turn_ref and available["enabled"] == true
        end)

      cond do
        not pending ->
          {:ok, Map.merge(receipt, %{action_status: "already_resolved", duplicate: true})}

        is_nil(offered) ->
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
            Map.merge(receipt, %{action_status: "discarded", duplicate: false}),
            hooks
          )

        true ->
          with :ok <- verify_author_source(work_id, entry),
               {:ok, effective, status, extra} <- adoption_input(work_id, entry, action),
               :ok <- creation_target_available(work_id, effective),
               true <-
                 (is_nil(field(action, :discussion_reason)) and
                    is_nil(offered["discussion_reason"])) ||
                   {:error, :adoption_action_unavailable},
               {:ok, effect} <- adopt_effect(work_id, effective, status) do
            commit_decision(
              work_id,
              session_id,
              row,
              entry,
              action_id,
              action_type,
              status,
              extra
              |> Map.merge(Map.take(action, ["author_input_ref", "adopted_edit_source"]))
              |> Map.put("adopted_effect", effect),
              Map.merge(receipt, %{action_status: "adopted", duplicate: false, effect: effect}),
              hooks
            )
          end
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end

  defp project_creative_reviews(entries, work_id) do
    {projected, _} =
      Enum.map_reduce(entries, nil, fn entry, current ->
        if needs_context_check?(entry) do
          snapshot = current || CreativeMaterialRepo.formal_context_basis(work_id)
          {annotate_context(entry, snapshot), snapshot}
        else
          {entry, current}
        end
      end)

    projected
  end

  # 全书资料变化供 Agent 按需核对，写入只验证当前目标与实际依赖。
  defp annotate_context(entry, current) do
    case CreativeMaterialRepo.formal_context_changes(entry["formal_context_basis"], current) do
      {:changed, scopes} -> Map.put(entry, "changed_scopes", scopes)
      :unknown -> Map.put(entry, "changed_scopes", [])
      :unchanged -> entry
    end
  end

  defp needs_context_check?(entry) do
    entry["artifact_type"] in @structured_creative_types and
      get_in(entry, ["payload", "origin"]) != "author_verbatim" and
      Enum.any?(
        entry["eligible_effects"],
        &(&1["action_type"] in ["accept", "edit_then_accept"])
      )
  end

  defp creation_target_available(work, %{
         "artifact_type" => "prose_fragment",
         "payload" => payload
       }) do
    if ProseRepository.creation_target_occupied?(work, payload),
      do: {:error, {:adoption_action_unavailable, %{"discussion_reason" => @occupied_reason}}},
      else: :ok
  end

  defp creation_target_available(
         work,
         %{"artifact_type" => "character_seed", "payload" => %{"mode" => "create"}} = entry
       ) do
    case CandidateVersion.character_target_id(work, entry) do
      nil ->
        {:error, :character_identity_required}

      id ->
        if WorkArchiveRepo.characters(work, id) == [],
          do: :ok,
          else:
            {:error,
             {:adoption_action_unavailable,
              %{"discussion_reason" => "character_creation_target_occupied"}}}
    end
  end

  defp creation_target_available(
         work,
         %{"artifact_type" => "world_setting", "payload" => %{"category" => "world_rule"}} = entry
       ) do
    case CandidateVersion.world_rule_creation_target(work, entry) do
      nil ->
        :ok

      id ->
        if WorkArchiveRepo.current_world_rules(work, [id]) == [],
          do: :ok,
          else:
            {:error,
             {:adoption_action_unavailable,
              %{"discussion_reason" => "world_rule_creation_target_occupied"}}}
    end
  end

  defp creation_target_available(_, _), do: :ok

  # Both writes belong to the caller's same immediate transaction. A failed
  # receipt insert rolls back the canon effect; the original delivery is immutable.
  defp commit_decision(
         work_id,
         session_id,
         row,
         entry,
         action_id,
         action_type,
         status,
         extra,
         receipt,
         hooks
       ) do
    with {:ok, decision, ready} <-
           InteractionRepo.record_adoption_decision(
             work_id,
             session_id,
             row,
             entry,
             action_id,
             action_type,
             status,
             extra,
             hooks
           ) do
      saved = Map.put(receipt, :decision_ref, "interaction:#{decision.id}")
      WorkDecisionRepo.settle_candidate!(work_id, session_id, action_id, saved)
      {:ok, if(ready, do: Map.put(saved, :review_ready, true), else: saved)}
    end
  end

  @doc "在队列的完成事务内复核作者已做的改动。只记录已实现的效果，不再执行候选写入。"
  def reconcile_fulfilled(work, sources) do
    relevant =
      for row <- sources,
          {object, fields} <- [
            FulfilledProposal.change(row.content["author_decision"])
          ],
          do: {object, fields, row}

    relevant
    |> Enum.group_by(&elem(&1, 0))
    |> Enum.flat_map(fn {_object, changes} -> match_changes(work, changes) end)
  end

  defp match_changes(work, relevant) do
    current =
      Map.new(Enum.uniq(Enum.map(relevant, &elem(&1, 0))), fn
        :profile ->
          {:profile,
           WorkArchiveRepo.profile(work)
           |> Map.take(WorkProfile.fields())
           |> InteractionRepo.stringify_keys()}

        {:character, id} = key ->
          [character] = WorkArchiveRepo.characters(work, id)
          {key, Character.profile_values(character)}
      end)

    {object, _, _} = hd(relevant)
    cutoff = relevant |> Enum.map(fn {_, _, row} -> row.inserted_at end) |> Enum.max(DateTime)

    for {row, entry} <- delivery_records(work, {:fulfillment, object, cutoff}),
        AuthorActionInput.pending_delivery?(entry),
        Enum.any?(entry["eligible_effects"], &(&1["action_type"] == "accept")),
        effect = matched_effect(row, entry, relevant, current),
        :ok == verify_author_source(work, entry),
        :ok ==
          CreativeMaterialRepo.verify(work, get_in(entry, ["payload", "material_basis"]) || []) do
      {:ok, _} = InteractionRepo.record_fulfilled_delivery(row, entry, effect)

      entry["artifact_id"]
    end
  end

  defp matched_effect(row, proposal, changes, current) do
    Enum.find_value(changes, fn {key, fields, source} ->
      if DateTime.compare(row.inserted_at, source.inserted_at) == :lt do
        case FulfilledProposal.match(proposal, key, fields, current[key]) do
          nil -> nil
          effect -> Map.put(effect, "fulfilled_by", source.id)
        end
      end
    end)
  end

  defp verify_author_source(
         work_id,
         %{"payload" => %{"origin" => "author_verbatim"} = payload} = entry
       ) do
    with %{"ref" => "author_input:" <> turn, "work_id" => ^work_id, "session_id" => session} =
           proof <- payload["author_source"],
         true <- session == entry["source_session_id"],
         %{content: %{"text" => text}} <-
           InteractionRepo.author_submission({work_id, session}, turn) do
      AuthorLiteral.verify(payload, text, proof)
    else
      _ -> {:error, :author_source_required}
    end
  end

  defp verify_author_source(_, _), do: :ok

  defp adoption_input(work, entry, action) do
    if field(action, :action_type) == "edit_then_accept" do
      result =
        case field(action, :payload) do
          %{"design_fields" => fields} = input when map_size(input) == 1 ->
            edited_design_input(work, entry, fields)

          input ->
            edited_input(entry, input)
        end

      with {:ok, revised, edit} <- result do
        {:ok, revised, AdoptionStatus.edited_accepted(), edit}
      end
    else
      {:ok, entry, AdoptionStatus.accepted(), %{}}
    end
  end

  defp edited_design_input(
         work,
         %{"artifact_type" => "outline", "payload" => payload} = entry,
         fields
       ) do
    with {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(work),
         {:ok, revised} <- OutlineProposal.edit_fields(snapshot, payload, fields) do
      {:ok, %{entry | "payload" => revised}, %{"edited_design_fields" => fields}}
    end
  end

  defp edited_design_input(
         work,
         %{"artifact_type" => "structure", "payload" => payload} = entry,
         fields
       ) do
    with {:ok, snapshot} <- WorkStructureRepo.slot_snapshot(work),
         {:ok, revised} <- StructureProposal.edit_fields(snapshot, payload, fields) do
      {:ok, %{entry | "payload" => revised}, %{"edited_design_fields" => fields}}
    end
  end

  defp edited_design_input(_, _, _), do: {:error, :adoption_edit_unavailable}

  defp edited_input(
         %{"artifact_type" => "character_seed", "payload" => %{"mode" => mode} = payload} = entry,
         %{"profile_edit" => edit} = input
       )
       when map_size(input) == 1 do
    with true <- AuthorActionInput.profile_editable?(entry),
         {:ok, profile} <- Character.profile_patch(edit),
         true <- map_size(profile) > 0,
         true <- mode == "create" or Map.keys(profile) -- Map.keys(payload) == [],
         merged <- Map.merge(payload, profile),
         true <- mode != "create" or is_binary(merged["name"]) do
      {:ok, %{entry | "payload" => merged}, input}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  defp edited_input(
         %{"artifact_type" => "work_profile", "payload" => payload} = entry,
         %{"profile_edit" => edit} = input
       )
       when map_size(input) == 1 and is_map(edit) do
    with true <- AuthorActionInput.profile_editable?(entry),
         true <- Map.keys(edit) -- Map.keys(payload) == [],
         {:ok, _} <- WorkProfile.changes(edit, :model),
         merged <- Map.merge(payload, edit),
         {:ok, _} <- WorkProfile.changes(merged, :model) do
      {:ok, %{entry | "payload" => merged}, input}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  defp edited_input(
         %{
           "artifact_type" => "prose_fragment",
           "payload" => %{"mode" => "replace_segments", "items" => items} = payload
         } = entry,
         input
       )
       when is_map(input) do
    edited = field(input, :edited_items)

    with true <- map_size(input) == 1,
         true <- is_list(edited) and length(edited) == length(items),
         true <-
           Enum.all?(edited, fn item ->
             is_map(item) and
               Enum.sort(Enum.map(Map.keys(item), &to_string/1)) == ["body", "item_id"] and
               is_binary(field(item, :item_id)) and is_binary(field(item, :body))
           end),
         ids = Enum.map(edited, &field(&1, :item_id)),
         true <- Enum.sort(ids) == Enum.sort(Enum.map(items, & &1["item_id"])),
         bodies = Map.new(edited, &{field(&1, :item_id), field(&1, :body)}),
         true <- map_size(bodies) == length(items),
         replacements = Enum.map(items, &Map.put(&1, "body", Map.fetch!(bodies, &1["item_id"]))),
         true <-
           Enum.all?(replacements, fn item ->
             NovelDomain.ProseDocument.replacement_allowed?(
               item["operation"],
               item["before"],
               item["body"]
             )
           end) do
      revised = Map.put(entry, "payload", Map.put(payload, "items", replacements))
      edits = Enum.map(replacements, &Map.take(&1, ["item_id", "body"]))
      {:ok, revised, %{"edited_items" => edits}}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  defp edited_input(
         %{"artifact_type" => "prose_fragment", "payload" => %{"body" => _} = payload} = entry,
         %{"edited_content" => _} = input
       ) do
    with [] <- Map.keys(input) -- ~w(edited_content edited_chapter_title),
         {:ok, revised} <- ProseCandidate.edit(payload, input) do
      {:ok, Map.put(entry, "payload", revised), input}
    else
      {:error, _} = error -> error
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  defp edited_input(
         %{"artifact_type" => "outline", "payload" => payload} = entry,
         %{"volume_plan" => plan} = input
       )
       when map_size(input) == 1 do
    with {:ok, revised} <- OutlineProposal.edit_volume(payload, plan) do
      {:ok, %{entry | "payload" => revised}, %{"edited_volume_plan" => plan}}
    end
  end

  defp edited_input(entry, input) when is_map(input) and map_size(input) == 1 do
    text = field(input, :edited_content)

    with key when is_binary(key) <- AuthorActionInput.editable_field(entry),
         true <- is_binary(text) and String.trim(text) != "" do
      payload = Map.put(entry["payload"] || %{}, key, text)
      {:ok, Map.put(entry, "payload", payload), %{"edited_content" => text}}
    else
      _ -> {:error, :adoption_edit_unavailable}
    end
  end

  defp edited_input(_, _), do: {:error, :adoption_edit_unavailable}

  defp adoption_records(work_id, turn_refs \\ nil) do
    work_id |> delivery_records(turn_refs) |> project_revision_targets(work_id)
  end

  # 先按实际交付去重，已裁决记录优先。定点读取只核所选原稿的当前目标。
  defp delivery_records(work_id, turn_refs \\ nil) do
    query = from(i in Interaction, where: i.work_id == ^work_id and i.role == "assistant")

    query =
      case turn_refs do
        nil ->
          query

        {:fulfillment, :profile, cutoff} ->
          where(
            query,
            [i],
            i.inserted_at < ^cutoff and
              fragment(
                "EXISTS (SELECT 1 FROM json_each(?, '$.turn_result.deliveries') WHERE json_extract(value, '$.artifact_type') = 'work_profile')",
                i.content
              )
          )

        {:fulfillment, {:character, id}, cutoff} ->
          ref = "character:" <> id

          where(
            query,
            [i],
            i.inserted_at < ^cutoff and
              fragment(
                "EXISTS (SELECT 1 FROM json_each(?, '$.turn_result.deliveries') WHERE json_extract(value, '$.artifact_type') = 'character_seed' AND json_extract(value, '$.payload.mode') = 'revise' AND json_extract(value, '$.payload.revision.basis.ref') = ?)",
                i.content,
                ^ref
              )
          )

        {:artifact, id} ->
          where(
            query,
            [i],
            fragment(
              "EXISTS (SELECT 1 FROM json_each(?, '$.turn_result.deliveries') WHERE json_extract(value, '$.artifact_id') = ?)",
              i.content,
              ^id
            )
          )

        turns ->
          where(query, [i], i.turn_id in ^turns)
      end

    rows =
      query
      |> order_by([i], desc: i.inserted_at, desc: i.id)
      |> Repo.all()

    originals =
      for row <- rows,
          entry <- get_in(row.content, ["turn_result", "deliveries"]) || [],
          delivery_in_scope?(entry, turn_refs),
          do: {row, entry}

    refs = Enum.map(originals, fn {_, entry} -> "artifact:#{entry["artifact_id"]}" end)
    effects = InteractionRepo.delivery_resolutions(work_id, Enum.uniq(refs))

    originals
    |> Enum.map(fn {row, entry} ->
      binding =
        {row.id, "artifact:#{entry["artifact_id"]}", row.session_id, row.turn_id,
         entry["source_tool_result_ref"]}

      fact = effects[binding]
      effect = if fact, do: InteractionRepo.delivery_effect(fact), else: %{}

      projected =
        entry
        |> Map.merge(effect)
        |> Map.put("source_interaction_id", row.id)
        |> Map.put("source_session_id", row.session_id)
        |> Map.put("source_turn_ref", row.turn_id)
        |> Map.put("source_delivered_at", DateTime.to_iso8601(row.inserted_at))
        |> Map.put(
          "eligible_effects",
          if(fact, do: [], else: AuthorActionInput.content_actions(entry))
        )
        |> Map.put("pending", is_nil(fact))
        |> Map.put_new("outcome", nil)
        |> unqualified_setting()
        |> expose_chapter_title()
        |> expose_design_fields()

      profile = projected["profile_edit"]

      {row,
       if(is_map(profile) and map_size(profile) > 0,
         do: Map.put(projected, "edited_profile_fields", profile),
         else: projected
       )}
    end)
    |> Enum.sort_by(fn {_, entry} -> entry["pending"] end)
    |> Enum.uniq_by(fn {_row, entry} -> entry["artifact_id"] end)
  end

  defp delivery_in_scope?(entry, {:fulfillment, :profile, _}),
    do: entry["artifact_type"] == "work_profile"

  defp delivery_in_scope?(entry, {:fulfillment, {:character, id}, _}) do
    entry["artifact_type"] == "character_seed" and get_in(entry, ["payload", "mode"]) == "revise" and
      get_in(entry, ["payload", "revision", "basis", "ref"]) == "character:" <> id
  end

  defp delivery_in_scope?(_, _), do: true

  # Resolve the exact target of an offered write once per archive, including
  # competing drafts from different sessions. A change elsewhere is not proof.
  defp project_revision_targets(records, work_id) do
    offered =
      for {_, entry} <- records,
          Enum.any?(
            entry["eligible_effects"],
            &(&1["action_type"] in ["accept", "edit_then_accept"])
          ),
          do: entry

    affected = WorkDecisionRepo.affected_proposals(work_id, offered)

    targets =
      for entry <- offered,
          target = revision_target(entry, work_id),
          into: %{},
          do: {entry["artifact_id"], target}

    records
    |> Enum.map(fn {row, entry} ->
      if MapSet.member?(affected, entry["artifact_id"]) do
        {row, require_review(entry, NovelDomain.WorkDecision.review_reason())}
      else
        {row, entry}
      end
    end)
    |> compare_targets(work_id, targets)
  end

  defp compare_targets(records, work_id, targets) do
    chapter_ids = for {_, {"prose", id, _}} <- targets, do: id
    chapters = ReadingProjectionRepo.chapter_base_hashes(work_id, chapter_ids)
    rule_ids = for {_, {"memory", id, _}} <- targets, do: id
    rules = Map.new(WorkArchiveRepo.current_world_rules(work_id, rule_ids), &{&1.id, &1})

    profile_version =
      if Enum.any?(targets, fn {_, {kind, _, _}} -> kind == "profile" end) do
        CreativeMaterialRepo.version("profile", WorkArchiveRepo.profile(work_id))
      end

    characters =
      if Enum.any?(targets, fn {_, {kind, _, _}} -> kind == "character" end) do
        ids = for {_, {"character", id, _}} <- targets, do: id
        Map.new(WorkArchiveRepo.characters(work_id, Enum.uniq(ids)), &{&1.id, &1})
      end

    Enum.map(records, fn {row, entry} = record ->
      case targets[entry["artifact_id"]] do
        {"prose", id, version} ->
          {row, compare_revision(entry, chapters[id], version, "prose_base_changed")}

        {"profile", _, version} ->
          {row, compare_revision(entry, profile_version, version, "work_profile_review_required")}

        {"memory", id, :new_rule} ->
          current = rules[id] && CreativeMaterialRepo.version("memory", rules[id])

          {row,
           compare_revision(entry, current, :new_rule, "world_rule_creation_target_occupied")}

        {"memory", id, version} ->
          current = CreativeMaterialRepo.version("memory", rules[id])
          {row, compare_revision(entry, current, version, "setting_revision_target_changed")}

        {"character", id, :new_person} ->
          current = CreativeMaterialRepo.version("character", characters[id])

          {row,
           compare_revision(entry, current, :first_profile, "character_creation_target_occupied")}

        {"character", id, version} ->
          current = CreativeMaterialRepo.version("character", characters[id])
          {row, compare_revision(entry, current, version, "character_revision_target_changed")}

        nil ->
          record
      end
    end)
  end

  # 创建稿的空场资格由原占用规则处理。其余正文操作依赖原章版本。
  defp revision_target(
         %{
           "artifact_type" => "prose_fragment",
           "payload" => %{"mode" => mode, "chapter_id" => id, "base_hash" => version}
         },
         _work
       )
       when mode != "create", do: {"prose", id, version}

  defp revision_target(
         %{
           "artifact_type" => "world_setting",
           "payload" => %{
             "replacement" => %{
               "basis" => %{
                 "kind" => "rules",
                 "ref" => "memory:" <> id,
                 "version" => version
               }
             }
           }
         },
         _work
       )
       when is_binary(version), do: {"memory", id, version}

  defp revision_target(
         %{"artifact_type" => "world_setting", "payload" => %{"category" => "world_rule"}} = entry,
         work
       ) do
    case CandidateVersion.world_rule_creation_target(work, entry) do
      nil -> nil
      id -> {"memory", id, :new_rule}
    end
  end

  defp revision_target(
         %{"artifact_type" => "character_seed", "payload" => %{"mode" => "create"}} = entry,
         work
       ),
       do:
         {"character", CandidateVersion.character_target_id(work, entry),
          if(match?({:new, _}, CandidateVersion.character_intent(entry)),
            do: :new_person,
            else: :first_profile
          )}

  defp revision_target(
         %{
           "artifact_type" => "character_seed",
           "payload" => %{
             "mode" => "revise",
             "revision" => %{
               "basis" => %{
                 "kind" => "character",
                 "ref" => "character:" <> id,
                 "version" => version
               }
             }
           }
         },
         _work
       )
       when is_binary(version), do: {"character", id, version}

  defp revision_target(%{"artifact_type" => "work_profile"} = entry, _work) do
    {"profile", "archive:profile", get_in(entry, ["formal_context_basis", "versions", "profile"])}
  end

  defp revision_target(_, _), do: nil

  defp compare_revision(entry, nil, :first_profile, _), do: entry
  defp compare_revision(entry, nil, :new_rule, _), do: entry
  defp compare_revision(entry, version, version, _reason) when is_binary(version), do: entry

  defp compare_revision(entry, _, _, reason), do: require_review(entry, reason)

  defp require_review(entry, reason) do
    entry |> Map.put("discussion_reason", reason) |> keep_discard()
  end

  defp expose_chapter_title(%{"artifact_type" => "prose_fragment", "payload" => payload} = entry) do
    case NovelDomain.ProseCreation.new_chapter_title(payload) do
      nil -> entry
      title -> Map.put(entry, "editable_chapter_title", title)
    end
  end

  defp expose_chapter_title(entry), do: entry

  defp expose_design_fields(entry) do
    case AuthorActionInput.design_fields(entry) do
      [] -> entry
      fields -> Map.put(entry, "editable_design_fields", fields)
    end
  end

  defp unqualified_setting(entry) do
    if entry["pending"] and entry["artifact_type"] == "world_setting" and
         is_nil(WorldSetting.memory_type(entry["payload"])),
       do: Map.put(entry, "discussion_reason", "setting_category_required"),
       else: entry
  end

  defp adopt_effect(work_id, artifact, status) do
    with {:ok, work_uuid} <- cast_uuid(work_id),
         %Work{} = work <- Repo.get(Work, work_uuid) do
      payload = field(artifact, :payload) || %{}

      case field(artifact, :artifact_type) do
        "prose_fragment" ->
          with :ok <- require_reservation(work.id, payload["reservation_ref"]) do
            ProseRepository.adopt(work.id, payload, status)
          end

        "outline" ->
          OutlineRepository.adopt(work, payload, field(artifact, :artifact_id))

        "structure" ->
          WorkStructureRepo.adopt_structure(work.id, payload)

        "character_seed" ->
          with :ok <- CreativeMaterialRepo.verify(work.id, payload["material_basis"]) do
            adopt_character(work, payload, status, field(artifact, :artifact_id))
          end

        "world_setting" ->
          with :ok <- CreativeMaterialRepo.verify(work.id, payload["material_basis"]) do
            adopt_world_setting(work, payload, field(artifact, :artifact_id))
          end

        "work_profile" ->
          adopt_work_profile(work, payload)

        other ->
          {:error, {:unsupported_artifact_type, other}}
      end
    else
      nil -> {:error, :work_not_found}
      error -> error
    end
  end

  defp adopt_character(%Work{} = work, %{"mode" => "create"} = payload, status, artifact_id) do
    id =
      CandidateVersion.character_target_id(work.id, %{
        "artifact_id" => artifact_id,
        "payload" => payload
      })

    with {:ok, %{"name" => _} = attrs} <-
           Character.profile_patch(Map.take(payload, Character.profile_keys())),
         {:ok, char} <-
           %Character{id: id}
           |> Character.changeset(
             attrs
             |> Map.put_new("aliases", [])
             |> Map.merge(%{"work_id" => work.id, "status" => status})
           )
           |> Repo.insert() do
      {:ok,
       %{
         kind: :character,
         character_id: char.id,
         name: char.name,
         profile: Character.profile_values(char)
       }}
    else
      {:error, _} = error -> error
      _ -> {:error, :character_name_required}
    end
  end

  defp adopt_character(
         %Work{} = work,
         %{"mode" => "revise", "revision" => %{"basis" => basis, "before" => before}} = payload,
         status,
         _artifact_id
       ) do
    with {:ok, old} <- CreativeMaterialRepo.character_target(work.id, basis),
         {:ok, patch} <- Character.profile_patch(Map.take(payload, Character.profile_keys())),
         true <-
           Map.take(Character.profile_values(old), Map.keys(patch)) == before ||
             {:error, :creative_material_stale},
         true <- before != patch || {:error, :character_revision_unchanged},
         {:ok, char} <-
           Repo.get!(Character, old.id)
           |> Character.changeset(Map.put(patch, "status", status))
           |> Repo.update() do
      {:ok,
       %{
         kind: :character,
         character_id: char.id,
         name: char.name,
         changes: %{
           before: before,
           after: Map.take(Character.profile_values(char), Map.keys(patch))
         },
         material_version: CreativeMaterialRepo.version("character", char)
       }}
    end
  end

  defp adopt_character(_, _, _, _), do: {:error, :character_revision_source_required}

  defp adopt_world_setting(
         %Work{} = work,
         %{
           "replacement" => %{"basis" => basis, "before" => before, "version" => version},
           "content" => content
         },
         _artifact_id
       ) do
    with {:ok, old} <- CreativeMaterialRepo.world_rule_target(work.id, basis),
         true <-
           (old.content == before and old.version == version) ||
             {:error, :creative_material_stale},
         true <-
           (is_binary(content) and String.trim(content) != "") || {:error, :empty_setting_content},
         true <- content != old.content || {:error, :setting_revision_unchanged},
         attrs =
           old
           |> Map.take(~w(work_id summary type scope tags)a)
           |> Map.merge(%{
             id: Ecto.UUID.generate(),
             content: content,
             status: MemoryStatus.confirmed(),
             source_type: MemorySourceType.author_confirmed(),
             version: old.version + 1,
             supersedes_ref: old.id
           }),
         {:ok, item} <- %MemoryItem{} |> MemoryItem.changeset(attrs) |> Repo.insert(),
         {:ok, _} <-
           old
           |> MemoryItem.changeset(%{
             status: MemoryStatus.superseded()
           })
           |> Repo.update() do
      {:ok,
       %{
         kind: :world_setting,
         memory_id: item.id,
         type: item.type,
         supersedes_ref: old.id,
         version: item.version
       }}
    end
  end

  defp adopt_world_setting(_, %{"replacement" => _}, _artifact_id),
    do: {:error, :setting_revision_source_required}

  defp adopt_world_setting(%Work{} = work, payload, artifact_id) do
    content = to_string(field(payload, :content) || field(payload, :body) || "")

    if String.trim(content) == "" do
      {:error, :empty_setting_content}
    else
      type = WorldSetting.memory_type(payload)
      summary = field(payload, :title) || field(payload, :summary)
      tags = normalize_string_list(field(payload, :tags))

      id =
        if is_binary(artifact_id) and type == MemoryType.world_rule() do
          CandidateVersion.world_rule_creation_target(work.id, %{
            "artifact_id" => artifact_id,
            "payload" => payload
          }) || Ecto.UUID.generate()
        else
          Ecto.UUID.generate()
        end

      case %MemoryItem{}
           |> MemoryItem.changeset(%{
             id: id,
             work_id: work.id,
             content: content,
             summary: summary,
             type: type,
             scope: MemoryScope.work(),
             status: MemoryStatus.confirmed(),
             source_type: MemorySourceType.author_confirmed(),
             tags: tags
           })
           |> Repo.insert() do
        {:ok, item} -> {:ok, %{kind: :world_setting, memory_id: item.id, type: item.type}}
        {:error, cs} -> {:error, cs}
      end
    end
  end

  defp adopt_work_profile(%Work{} = work, payload) do
    source = if payload["origin"] == "author_verbatim", do: :author, else: :model
    fields = Map.drop(payload, ["origin", "author_source"])

    with {:ok, changes} <- WorkProfile.changes(fields, source),
         attrs =
           Map.merge(changes, %{
             status: AdoptionStatus.accepted()
           }),
         {:ok, updated} <- work |> Work.changeset(attrs) |> Repo.update() do
      {:ok,
       %{
         kind: :work_profile,
         work_id: updated.id,
         title: updated.title,
         profile: Map.take(updated, Map.keys(changes)),
         changes: %{
           before: Map.take(work, Map.keys(changes)),
           after: Map.take(updated, Map.keys(changes))
         }
       }}
    end
  end

  defp require_reservation(_, nil), do: :ok

  defp require_reservation(work_id, "artifact:" <> id) do
    with {:ok, entry} <- structure_candidate(work_id, id),
         true <-
           entry["outcome"] == "accepted" || {:error, :structure_reservation_not_accepted} do
      :ok
    end
  end

  defp require_reservation(_, _), do: {:error, :structure_reservation_unavailable}

  defp normalize_string_list(list) when is_list(list) do
    list
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp normalize_string_list(_), do: []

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

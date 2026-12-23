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
    MemoryStatus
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
  @discussion_actions ["discuss_candidate"]
  @occupied_reason "prose_creation_target_occupied"
  @structured_creative_types ["character_seed", "world_setting"]
  @pending_archive_types ["outline", "work_profile" | @structured_creative_types]

  @doc "Work-wide decisions and current attention, in one authoritative read snapshot."
  def inbox(work_id) do
    read = fn ->
      entries =
        work_id
        |> adoption_records()
        |> Enum.map(fn {_row, entry} -> entry end)
        |> project_creative_reviews(work_id)
        |> with_structured_edits(work_id)

      occupied =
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

      inbox_projection(
        entries,
        occupied,
        InteractionRepo.reconsideration_submissions(work_id)
      )
    end

    if Repo.in_transaction?() do
      read.()
    else
      {:ok, inbox} = Repo.transaction(read)
      inbox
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

  @doc "共享实际来源和裁决，版本归组不改变原件或采纳状态。"
  def inbox_projection(entries, occupied \\ MapSet.new(), submissions \\ %{}) do
    versions = Enum.map(entries, &CandidateVersion.from_entry/1)

    focus =
      Map.new(versions, fn version ->
        {CandidateVersion.ref(version), %{comparison: nil}}
      end)

    lineage = CandidateLineage.build(versions, submissions, focus)

    {pending, resolved} =
      Enum.zip_with(versions, entries, fn version, entry ->
        entry = CandidateLineage.describe(lineage, version, entry)

        if CandidateVersion.pending?(version) do
          if occupied_reference?(entry, occupied), do: reference_projection(entry), else: entry
        else
          entry
        end
      end)
      |> CandidateLineage.number_drafts(lineage)
      |> Enum.split_with(&AuthorActionInput.pending_delivery?/1)

    %{deliveries: pending ++ resolved}
  end

  defp occupied_reference?(entry, targets_or_work) do
    AuthorActionInput.pending_delivery?(entry) and entry["artifact_type"] == "prose_fragment" and
      match?({:ok, _}, ProseCandidate.revision_body(entry["payload"])) and
      ProseRepository.creation_target_occupied?(targets_or_work, entry["payload"])
  end

  defp discussion_action(entry, turn_id) do
    %{
      "action_id" => "discuss_candidate:" <> entry["artifact_id"],
      "action_type" => "discuss_candidate",
      "source_turn_ref" => turn_id,
      "target_ref" => entry["artifact_id"],
      "enabled" => true
    }
  end

  # The historical card must offer a discussion action, not a renamed write
  # command. If the target changes before the click, it must never write canon.
  defp reference_projection(entry, reason \\ @occupied_reason) do
    entry
    |> Map.put("discussion_only_reason", reason)
    |> offer_discussion(discussion_action(entry, entry["source_turn_ref"]))
  end

  defp offer_discussion(entry, action) do
    actions = Enum.filter(entry["eligible_effects"] || [], &(&1["action_type"] == "discard"))
    Map.put(entry, "eligible_effects", [action | actions])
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

  defp qualification(work, %{"artifact_type" => type, "payload" => payload})
       when type in ["character_seed", "world_setting"] do
    CreativeMaterialRepo.verify(work, payload["material_basis"])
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
    case candidate_record(work_id, artifact_id) do
      {_, %{"payload" => payload} = entry} when is_map(payload) ->
        [entry] =
          [entry]
          |> project_creative_reviews(work_id)
          |> with_structured_edits(work_id)

        entry =
          if occupied_reference?(entry, work_id), do: reference_projection(entry), else: entry

        {:ok, Map.put(entry, "work_id", work_id)}

      _ ->
        {:error, :candidate_detail_unavailable}
    end
  end

  @doc "Read the real pending structured idea, without granting it canon or execution qualification."
  def pending_creative_candidate(work_id, artifact_id) do
    # 详情与目录同读当前收件箱，保留原件和作者后来作出的暂缓、结束等决定。
    case Enum.find(
           inbox(work_id).deliveries,
           &(&1["artifact_id"] == artifact_id and AuthorActionInput.pending_delivery?(&1))
         ) do
      %{"artifact_type" => type, "payload" => payload} = entry
      when type in @pending_archive_types and is_map(payload) ->
        {:ok,
         Map.take(
           entry,
           ~w(artifact_id artifact_type title pending outcome payload edited_volume_plan editable_design_fields edited_design_fields formal_context_basis changed_scopes source_interaction_id source_session_id source_turn_ref source_tool_result_ref source_delivered_at eligible_effects discussion_only_reason revision_source discussion_source comparison_source decision_group_ref edited_profile_fields edit_author_input_refs)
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
        entry["artifact_type"] in ["outline" | @structured_creative_types],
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

  # 只撤下同一规划上版的写入动作。原文、手改及来路保留在原对话。
  def replace_volume_plan!(work, session, %{
        "artifact_type" => "outline",
        "payload" => %{
          "revision_of" => %{
            "artifact_ref" => "artifact:" <> id,
            "source_turn_ref" => turn,
            "source_tool_result_ref" => call
          }
        }
      }) do
    with {row,
          %{
            "source_session_id" => ^session,
            "source_turn_ref" => ^turn,
            "source_tool_result_ref" => ^call
          } = entry} <- candidate_record(work, id),
         true <- AuthorActionInput.pending_delivery?(entry),
         "volume_plan" <- AuthorActionInput.editable_field(entry),
         {:ok, _, _} <-
           InteractionRepo.update_artifact_status(row, id, AdoptionStatus.invalidated()) do
      :ok
    else
      _ -> Repo.rollback(:question_changed)
    end
  end

  def replace_volume_plan!(_, _, _), do: :ok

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

  @doc "沿真实提交核版本。已有手改时，裸稿号不能再唯一标识正文。"
  def prose_version(
        work,
        session,
        %{"artifact_id" => id, "source_turn_ref" => turn, "payload" => %{"body" => original}} =
          entry,
        hash
      )
      when is_binary(original) do
    ref = "artifact:" <> id
    original_hash = ProseCandidate.body_hash(original)

    edits =
      InteractionRepo.content_edits(work, session, ref, turn)
      |> Map.new(fn {input, edit} -> {ProseCandidate.edit_hash(edit), {input, edit}} end)
      |> Map.delete(original_hash)

    cond do
      hash == original_hash or (is_nil(hash) and edits == %{}) ->
        {:ok, entry}

      Map.has_key?(edits, hash) ->
        {input, edit} = Map.fetch!(edits, hash)

        with {:ok, payload} <- ProseCandidate.edit(entry["payload"], edit) do
          source =
            Map.merge(Map.take(edit, ["edited_chapter_title"]), %{
              "session_id" => session,
              "original_hash" => original_hash,
              "author_input_ref" => "author_input:" <> input
            })

          {:ok,
           Map.merge(entry, %{
             "payload" => payload,
             "edit_source" => source,
             "title" => edit["edited_chapter_title"] || entry["title"]
           })}
        end

      is_nil(hash) ->
        choices =
          Enum.map(edits, fn {version, {input, edit}} ->
            title = if name = edit["edited_chapter_title"], do: "《#{name}》", else: ""
            "author_input:#{input} 手改#{title} #{version}"
          end)

        {:error, {:candidate_version_required, ["交付原文 " <> original_hash | choices]}}

      true ->
        {:error, :stale_candidate_base}
    end
  end

  def prose_version(_, _, entry, nil), do: {:ok, entry}
  def prose_version(_, _, _, _), do: {:error, :stale_candidate_base}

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
    work_id
    |> delivery_records()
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
    turn_refs = Enum.map(proposals, & &1.source_turn_ref) |> Enum.uniq()
    bindings = MapSet.new(proposals, &proposal_binding/1)

    for {row, entry} <- delivery_records(work_id, turn_refs),
        entry["outcome"] in ["accepted", "edited_accepted", "discarded"],
        fact = InteractionRepo.adoption_resolution_fact(row, entry, entry["outcome"], entry),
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

  @doc "正式资产的作者直接操作或稿件讨论；稿件裁决只由已绑定的作者答复提交。"
  def decide(work_id, session_id, action)
      when is_binary(work_id) and is_binary(session_id) and is_map(action) do
    if field(action, :action_type) in @decision_actions do
      {:error, :adoption_action_unavailable}
    else
      Repo.transaction(
        fn ->
          case decide_current(work_id, session_id, action, :standalone) do
            {:ok, receipt} -> receipt
            {:error, reason} -> Repo.rollback(reason)
          end
        end,
        mode: :immediate
      )
    end
  end

  def commit_question_effect!(work_id, session_id, question, resolution) do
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
           true <- current_question?(work_id, question, nil) do
        action =
          question_action!(
            work_id,
            effect,
            submitted["content_edit"] || submitted["outline_edit"] || submitted["profile_edit"]
          )

        commit_bound_answer!(work_id, session_id, action, resolution["submission_id"])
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

  defp commit_bound_answer!(work_id, session_id, effect, submission) do
    expected =
      if effect["action_type"] in ["accept", "edit_then_accept"], do: "adopted", else: "discarded"

    case decide_current(work_id, session_id, effect, :answer) do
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

  # 自然语言决定只引用已收到的版本。工具不能提交替换内容，手改仍走题内修改后确认的动作。

  defp commit_dialogue!(work, session, action, row, hash, entry) do
    id = action["target_ref"]
    type = action["action_type"]
    material = row.content["submission"]["material"]

    edit =
      cond do
        type == "accept" and AuthorActionInput.editable_field(entry) == "volume_plan" ->
          if session != entry["source_session_id"],
            do: Repo.rollback(:adoption_action_unavailable)

          if plan = (material && material["volume_plan"]) || entry["edited_volume_plan"] do
            %{
              "artifact_ref" => "artifact:" <> id,
              "source_turn_ref" => entry["source_turn_ref"],
              "volume_plan" => plan
            }
          end

        type == "accept" and AuthorActionInput.profile_editable?(entry) ->
          if fields = entry["edited_profile_fields"] do
            if session != entry["source_session_id"],
              do: Repo.rollback(:adoption_action_unavailable)

            %{
              "artifact_ref" => "artifact:" <> id,
              "source_turn_ref" => entry["source_turn_ref"],
              "fields" => fields
            }
          end

        type == "accept" and AuthorActionInput.design_fields(entry) != [] ->
          if fields = entry["edited_design_fields"] do
            if session != entry["source_session_id"],
              do: Repo.rollback(:adoption_action_unavailable)

            %{
              "artifact_ref" => "artifact:" <> id,
              "source_turn_ref" => entry["source_turn_ref"],
              "design_fields" => fields
            }
          end

        type == "accept" and entry["artifact_type"] == "prose_fragment" ->
          version =
            case prose_version(work, session, entry, hash) do
              {:ok, value} -> value
              {:error, reason} -> Repo.rollback(reason)
            end

          body = version["payload"]["body"]

          if material && is_binary(body) &&
               ProseCandidate.edit_hash(
                 Map.put_new(material, "edited_content", entry["payload"]["body"])
               ) != ProseCandidate.version_hash(version),
             do: Repo.rollback(:stale_candidate_base)

          if material && not is_binary(body) && Map.has_key?(material, "edited_content"),
            do: Repo.rollback(:adoption_edit_unavailable)

          if source = version["edit_source"] do
            Map.merge(Map.take(source, ["edited_chapter_title"]), %{
              "artifact_ref" => "artifact:" <> id,
              "source_turn_ref" => entry["source_turn_ref"],
              "edited_content" => body
            })
          end

        true ->
          nil
      end

    effect = question_action!(work, action, edit)
    committed = commit_bound_answer!(work, session, effect, row.turn_id)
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

  @doc "普通对话按作者输入与交付身份核对回执。首次办理时复核交付时间和当前资格。"
  def apply_dialogue_decision(
        work,
        session,
        submission,
        id,
        origin,
        type,
        quote,
        hash
      )
      when type in ["accept", "discard"] do
    Repo.transaction(
      fn ->
        with {:ok, %{status: "ACTIVE"}} <- author_session(work, session),
             %Interaction{content: %{"submission" => %{"kind" => kind}} = content} = row <-
               InteractionRepo.author_submission({work, session}, submission),
             true <-
               kind in ["start", "steer"] and is_binary(quote) and
                 String.trim(quote) != "" and String.trim(content["text"]) == String.trim(quote) do
          committed_effects = dialogue_committed_effects(content)

          case Map.get(committed_effects, id) do
            %{"target_ref" => ^id} = committed ->
              replay_decision!(committed, type, hash)

            nil ->
              with %{
                     "source_delivered_at" => time,
                     "eligible_effects" => actions
                   } = offered <-
                     Enum.find(
                       inbox(work).deliveries,
                       &(&1["artifact_id"] == id and AuthorActionInput.pending_delivery?(&1))
                     ),
                   true <- matches_source?(origin, offered, committed_effects),
                   {:ok, delivered, _} <- DateTime.from_iso8601(time),
                   true <-
                     DateTime.compare(delivered, row.inserted_at) == :lt or
                       author_verbatim_accept?(offered, type) do
                effect =
                  Enum.find(actions, &(&1["action_type"] == type and &1["enabled"] == true))

                reason =
                  offered["discussion_only_reason"] ||
                    Enum.find_value(actions, fn action ->
                      if action["action_type"] == "discuss_candidate",
                        do: action["discussion_reason"]
                    end)

                if type == "accept" and is_binary(reason),
                  do:
                    Repo.rollback(
                      {:adoption_action_unavailable, %{"discussion_reason" => reason}}
                    )

                if is_nil(effect), do: Repo.rollback(:adoption_action_unavailable)
                committed = commit_dialogue!(work, session, effect, row, hash, offered)

                updated =
                  Map.put(
                    row.content,
                    "committed_candidate_effects",
                    Map.put(committed_effects, id, Map.put(committed, "decision_quote", quote))
                  )

                row |> Ecto.Changeset.change(content: updated) |> Repo.update!()
                committed["receipt"]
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

  # 作者明确要求原样登记的作品原话由应用从作者输入复制（origin=author_verbatim）。
  # 所指内容就是作者原话，原话里的写入授权可直接采用，不受候选须先于输入交付的限制。
  # 其余候选仍须先交付、后决定。
  defp author_verbatim_accept?(
         %{"payload" => %{"origin" => "author_verbatim"}},
         "accept"
       ),
       do: true

  defp author_verbatim_accept?(_, _), do: false

  @doc "Apply only an effect bound to an actually answered question, preserving its author source."
  def apply_question_answer(
        work_id,
        session_id,
        submission,
        artifact_id,
        type,
        visible_ref,
        hash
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
                   i.workspace_id == ^work_id and i.session_id == ^session_id and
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
              current = inbox(work_id)

              unless current_question?(work_id, question, current),
                do: Repo.rollback(:question_changed)

              entry =
                Enum.find(
                  current.deliveries,
                  &(&1["artifact_id"] == artifact_id and AuthorActionInput.pending_delivery?(&1))
                )

              if is_nil(entry), do: Repo.rollback(:adoption_action_unavailable)
              committed = commit_dialogue!(work_id, session_id, effect, author, hash, entry)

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
                {:ok, _} -> committed["receipt"]
                {:error, reason} -> Repo.rollback(reason)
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
            i.workspace_id == ^author.workspace_id and i.session_id == ^author.session_id and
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
  def current_question?(work_id, question, _inbox) do
    WorkDecisionRepo.current_version?(work_id, question)
  end

  defp decide_current(work_id, session_id, action, origin) do
    with {:ok, session} <- author_session(work_id, session_id) do
      case replay_discussion(work_id, session_id, action) do
        :new ->
          type = field(action, :action_type)

          cond do
            type == NovelDomain.WorkProfileEdit.type() ->
              NovelPersistence.WorkRepo.edit_profile(
                session,
                InteractionRepo.stringify_keys(action)
              )

            NovelDomain.WorkDecisionAction.supports?(type) ->
              WorkDecisionRepo.act(
                session,
                InteractionRepo.stringify_keys(action)
              )

            type == AuthorActionInput.remove_empty_chapter_type() ->
              correct_empty_chapter(session, InteractionRepo.stringify_keys(action))

            true ->
              decide_artifact(work_id, session_id, action, origin)
          end

        receipt ->
          receipt
      end
    end
  end

  # The existing committed author input owns a transferred submission.
  # Replaying it must never become a new canon mutation, even after resolution.
  defp replay_discussion(work_id, session_id, action) do
    case field(action, :discussion_submission_id) do
      nil ->
        :new

      id when is_binary(id) ->
        if Regex.match?(~r/^[A-Za-z0-9_-]{1,128}$/, id) and
             field(action, :action_type) in @discussion_actions do
          case InteractionRepo.author_submission({work_id, session_id}, id) do
            nil ->
              :new

            %Interaction{
              content: %{
                "submission" => %{"kind" => "adoption_reconsideration", "source" => source},
                "agent_run_id" => run_id
              }
            }
            when is_binary(run_id) ->
              if same_discussion_action?(source, action) do
                {:ok,
                 %{
                   action_status: "discussion_started",
                   duplicate: true,
                   receipt_id: id,
                   turn_id: id,
                   run_id: run_id,
                   source_turn_ref: source["source_turn_ref"],
                   target_artifact_ref: field(action, :target_ref)
                 }}
              else
                {:error, :submission_conflict}
              end

            _ ->
              {:error, :submission_conflict}
          end
        else
          {:error, :invalid_submission_id}
        end

      _ ->
        {:error, :invalid_submission_id}
    end
  end

  defp same_discussion_action?(source, action) do
    target = field(action, :target_ref)

    is_binary(target) and source["candidate_ref"] == "artifact:" <> target and
      source["source_turn_ref"] == field(action, :source_turn_ref) and
      source["action_id"] == field(action, :action_id) and
      source["action_type"] == field(action, :action_type) and
      (source["author_edit"] || %{}) ==
        InteractionRepo.stringify_keys(field(action, :payload) || %{})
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
             {:ok, committed} <-
               WorkStructureRepo.apply_slots(
                 session.work_id,
                 plan.operations,
                 plan.expected_bindings
               ),
             effect = ReadingProjectionRepo.structure_effect(committed),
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

  defp decide_artifact(work_id, session_id, action, origin) do
    artifact_id = field(action, :target_ref)
    source_turn_ref = field(action, :source_turn_ref)
    action_id = field(action, :action_id)
    action_type = field(action, :action_type)

    with true <-
           action_type in (@decision_actions ++ @discussion_actions) ||
             {:error, :unsupported_action_type},
         true <-
           (is_binary(artifact_id) and is_binary(source_turn_ref) and is_binary(action_id)) ||
             {:error, :adoption_source_required},
         {%Interaction{} = row, %{} = entry} <-
           candidate_record(work_id, artifact_id) || {:error, :artifact_not_found},
         true <- row.turn_id == source_turn_ref || {:error, :adoption_source_changed} do
      receipt = %{source_turn_ref: row.turn_id, target_artifact_ref: artifact_id}

      entry = current_candidate(work_id, entry, action_type)
      pending = AuthorActionInput.pending_delivery?(entry)

      offered =
        Enum.find(entry["eligible_effects"], fn available ->
          available["action_id"] == action_id and available["action_type"] == action_type and
            available["source_turn_ref"] == source_turn_ref and available["enabled"] == true
        end)

      cond do
        not pending ->
          {:ok, Map.merge(receipt, %{action_status: "already_resolved", duplicate: true})}

        origin == :standalone and entry["question_bound"] == true ->
          {:error, :adoption_action_unavailable}

        is_nil(offered) ->
          {:error, :adoption_action_unavailable}

        action_type == "discuss_candidate" ->
          reason =
            offered["discussion_reason"] || entry["discussion_only_reason"] ||
              "candidate_execution_unqualified"

          with {:ok, details} <- discussion_details(reason, row, entry, field(action, :payload)) do
            discussion_required(work_id, row, entry, action_id, action_type, reason, details)
          end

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
          with :ok <- verify_author_source(work_id, entry),
               {:ok, effective, status, extra} <- adoption_input(work_id, entry, action),
               :ok <- reconsideration_gate(work_id, row, effective, action_id, action_type, extra),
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
              Map.put(extra, "adopted_effect", effect),
              Map.merge(receipt, %{action_status: "adopted", duplicate: false, effect: effect})
            )
          end
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end

  defp current_candidate(work_id, entry, action_type) do
    if action_type == "discuss_candidate" and occupied_reference?(entry, work_id) do
      reference_projection(entry)
    else
      entry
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

  defp reconsideration_gate(
         work_id,
         row,
         %{"artifact_type" => "prose_fragment", "payload" => payload} = entry,
         action_id,
         action_type,
         author_edit
       )
       when action_type in ["accept", "edit_then_accept"] do
    if ProseRepository.creation_target_occupied?(work_id, payload) do
      details = %{
        "chapter_ref" => "chapter:" <> payload["chapter_id"],
        "scene_ref" => "scene:" <> payload["scene_id"]
      }

      details =
        if author_edit == %{}, do: details, else: Map.put(details, "author_edit", author_edit)

      discussion_required(
        work_id,
        row,
        entry,
        action_id,
        action_type,
        @occupied_reason,
        details
      )
    else
      :ok
    end
  end

  defp reconsideration_gate(_, _, _, _, _, _), do: :ok

  # 写入资格已失效，仍按原交付的编辑范围核对作者手改。只传递实际输入。
  defp discussion_details("prose_base_changed", row, entry, input) do
    details = %{"chapter_ref" => "chapter:" <> entry["payload"]["chapter_id"]}

    if is_nil(input) do
      {:ok, details}
    else
      original = base_eligible_effects(entry, row.turn_id)

      with true <-
             Enum.any?(original, &(&1["action_type"] == "edit_then_accept")) ||
               {:error, :adoption_action_unavailable},
           {:ok, _, edit} <- edited_input(entry, input) do
        {:ok, Map.put(details, "author_edit", edit)}
      end
    end
  end

  defp discussion_details(_, _, _, input) when not is_nil(input),
    do: {:error, :adoption_action_unavailable}

  defp discussion_details(@occupied_reason, _, entry, nil) do
    {:ok,
     %{
       "chapter_ref" => "chapter:" <> entry["payload"]["chapter_id"],
       "scene_ref" => "scene:" <> entry["payload"]["scene_id"]
     }}
  end

  defp discussion_details(_, _, _, nil), do: {:ok, %{}}

  defp discussion_required(work_id, row, entry, action_id, action_type, reason, details) do
    source = %{
      "work_id" => work_id,
      "candidate_ref" => "artifact:" <> entry["artifact_id"],
      "artifact_type" => entry["artifact_type"],
      "source_interaction_ref" => "interaction:" <> row.id,
      "source_session_id" => row.session_id,
      "source_turn_ref" => row.turn_id,
      "action_id" => action_id,
      "action_type" => action_type,
      "title" => entry["title"] || "创作候选",
      "pending" => true,
      "reason" => reason
    }

    {:error, {:adoption_discussion_required, Map.merge(source, details)}}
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
      saved = Map.put(receipt, :decision_ref, "interaction:#{decision.id}")
      WorkDecisionRepo.settle_candidate!(work_id, session_id, action_id, saved)
      {:ok, saved}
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

    if relevant == [], do: [], else: match_changes(work, relevant)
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

    for {row, entry} <- delivery_records(work),
        AuthorActionInput.pending_delivery?(entry),
        Enum.any?(entry["eligible_effects"], &(&1["action_type"] == "accept")),
        effect = matched_effect(row, entry, relevant, current),
        :ok == verify_author_source(work, entry),
        :ok ==
          CreativeMaterialRepo.verify(work, get_in(entry, ["payload", "material_basis"]) || []) do
      # 同一轮可能交付多稿，逐笔读取已去掉上一份的最新原件。
      source = Repo.get!(Interaction, row.id)

      {:ok, _, _} =
        InteractionRepo.update_artifact_status(
          source,
          entry["artifact_id"],
          AdoptionStatus.accepted(),
          %{"adopted_effect" => effect}
        )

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
    query = from(i in Interaction, where: i.workspace_id == ^work_id and i.role == "assistant")
    query = if is_nil(turn_refs), do: query, else: where(query, [i], i.turn_id in ^turn_refs)

    rows =
      query
      |> order_by([i], desc: i.inserted_at, desc: i.id)
      |> Repo.all()

    bound =
      for row <- rows,
          option <-
            get_in(row.content || %{}, ["turn_result", "author_question", "options"]) || [],
          %{"target_ref" => id, "source_turn_ref" => source} <- [option["candidate_effect"]],
          into: MapSet.new(),
          do: {source, id}

    historical_edits = InteractionRepo.legacy_profile_edits(work_id, rows)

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
            |> Map.put("source_delivered_at", DateTime.to_iso8601(row.inserted_at))
            |> Map.put(
              "eligible_effects",
              if(kind == "pending", do: base_eligible_effects(entry, row.turn_id), else: [])
            )
            |> Map.put("pending", kind == "pending")
            |> Map.put_new("outcome", nil)
            |> expose_chapter_title()
            |> expose_design_fields()

          projected =
            Map.put(
              projected,
              "question_bound",
              MapSet.member?(bound, {row.turn_id, entry["artifact_id"]})
            )

          legacy =
            historical_edits[{row.session_id, row.turn_id, "artifact:" <> entry["artifact_id"]}] ||
              %{}

          projected = Map.merge(legacy, projected)
          profile = projected["profile_edit"]

          {row,
           if(is_map(profile) and map_size(profile) > 0,
             do: Map.put(projected, "edited_profile_fields", profile),
             else: projected
           )}
        end)
      end)
    end)
    |> Enum.uniq_by(fn {_row, entry} -> entry["artifact_id"] end)
  end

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
          target = revision_target(entry),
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
        Map.new(WorkArchiveRepo.characters(work_id), &{&1.id, &1})
      end

    Enum.map(records, fn {row, entry} = record ->
      case targets[entry["artifact_id"]] do
        {"prose", id, version} ->
          {row, compare_revision(entry, chapters[id], version, "prose_base_changed")}

        {"profile", _, version} ->
          {row, compare_revision(entry, profile_version, version, "work_profile_review_required")}

        {"memory", id, version} ->
          current = CreativeMaterialRepo.version("memory", rules[id])
          {row, compare_revision(entry, current, version, "setting_revision_target_changed")}

        {"character", id, version} ->
          current = CreativeMaterialRepo.version("character", characters[id])
          {row, compare_revision(entry, current, version, "character_revision_target_changed")}

        nil ->
          record
      end
    end)
  end

  # 创建稿的空场资格由原占用规则处理。其余正文操作依赖原章版本。
  defp revision_target(%{
         "artifact_type" => "prose_fragment",
         "payload" => %{"mode" => mode, "chapter_id" => id, "base_hash" => version}
       })
       when mode != "create", do: {"prose", id, version}

  defp revision_target(%{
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
       })
       when is_binary(version), do: {"memory", id, version}

  defp revision_target(%{
         "artifact_type" => "character_seed",
         "payload" => %{"mode" => "create", "profile_for" => %{"ref" => "character:" <> id}}
       }),
       do: {"character", id, :first_profile}

  defp revision_target(%{
         "artifact_type" => "character_seed",
         "payload" => %{
           "origin" => "author_verbatim",
           "mode" => "revise",
           "revision" => %{
             "basis" => %{
               "kind" => "character",
               "ref" => "character:" <> id,
               "version" => version
             }
           }
         }
       })
       when is_binary(version), do: {"character", id, version}

  defp revision_target(%{"artifact_type" => "work_profile"} = entry) do
    {"profile", "archive:profile", get_in(entry, ["formal_context_basis", "versions", "profile"])}
  end

  defp revision_target(_), do: nil

  defp compare_revision(entry, nil, :first_profile, _), do: entry
  defp compare_revision(entry, version, version, _reason) when is_binary(version), do: entry

  defp compare_revision(entry, _, _, reason), do: require_review(entry, reason)

  defp require_review(entry, reason) do
    action = discussion_action(entry, entry["source_turn_ref"])
    offer_discussion(entry, Map.put(action, "discussion_reason", reason))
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

  defp base_eligible_effects(entry, turn_id) do
    actions = AuthorActionInput.content_actions(entry)

    if entry["artifact_type"] in @structured_creative_types and is_map(entry["payload"]) and
         is_binary(entry["artifact_id"]) and
         not Enum.any?(actions, &(&1["action_type"] in ["accept", "edit_then_accept"])) do
      discuss = discussion_action(entry, turn_id)

      if entry["artifact_type"] == "world_setting" and
           is_nil(WorldSetting.memory_type(entry["payload"])) do
        [Map.put(discuss, "discussion_reason", "setting_category_required") | actions]
      else
        [discuss | actions]
      end
    else
      actions
    end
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
          apply_structure(work.id, payload)

        "character_seed" ->
          with :ok <- CreativeMaterialRepo.verify(work.id, payload["material_basis"]) do
            adopt_character(work, payload, status)
          end

        "world_setting" ->
          with :ok <- CreativeMaterialRepo.verify(work.id, payload["material_basis"]) do
            adopt_world_setting(work, payload)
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

  defp new_profile(%{"profile_for" => %{"ref" => "character:" <> id}}), do: %Character{id: id}
  defp new_profile(_), do: %Character{}

  defp adopt_character(%Work{} = work, %{"mode" => "create"} = payload, status) do
    with {:ok, %{"name" => _} = attrs} <-
           Character.profile_patch(Map.take(payload, Character.profile_keys())),
         {:ok, char} <-
           new_profile(payload)
           |> Character.changeset(
             attrs
             |> CandidateVersion.new_character_fields()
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
         status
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

  defp adopt_character(_, _, _), do: {:error, :character_revision_source_required}

  defp adopt_world_setting(
         %Work{} = work,
         %{
           "replacement" => %{"basis" => basis, "before" => before, "version" => version},
           "content" => content
         }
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
           |> Map.take(
             ~w(work_id volume_id arc_id chapter_id summary type scope weight confidence source_confidence locked recallable common_sense valid_from valid_until expire_condition tags)a
           )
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
             status: MemoryStatus.superseded(),
             superseded_by_ref: item.id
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

  defp adopt_world_setting(_, %{"replacement" => _}),
    do: {:error, :setting_revision_source_required}

  defp adopt_world_setting(%Work{} = work, payload) do
    content = to_string(field(payload, :content) || field(payload, :body) || "")

    if String.trim(content) == "" do
      {:error, :empty_setting_content}
    else
      type = WorldSetting.memory_type(payload)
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
    source = if payload["origin"] == "author_verbatim", do: :author, else: :model
    fields = Map.drop(payload, ["origin", "author_source"])

    with {:ok, changes} <- WorkProfile.changes(fields, source),
         attrs =
           Map.merge(changes, %{
             status: AdoptionStatus.accepted(),
             adopted_at: work.adopted_at || DateTime.utc_now()
           }),
         {:ok, updated} <- work |> Work.changeset(attrs) |> Repo.update() do
      {:ok,
       %{
         kind: :work_profile,
         work_id: updated.id,
         title: updated.title,
         profile: Map.take(updated, Map.keys(changes))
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

  defp apply_structure(work_id, payload) do
    with {:ok, committed} <- WorkStructureRepo.adopt_structure(work_id, payload),
         do: {:ok, ReadingProjectionRepo.structure_effect(committed)}
  end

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

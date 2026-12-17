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
    CandidateAttention,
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
    CharacterConfirmation,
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

  @tentative AdoptionStatus.tentative()
  @decision_actions AuthorActionInput.decision_types()
  @discussion_actions ["accept", "edit_then_accept", "discuss_candidate"]
  @attention_actions CandidateAttention.actions()
  @close_action CandidateAttention.closing_action()
  @closed_reason CandidateAttention.closed_reason()
  @occupied_reason CandidateAttention.occupied_reason()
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
        |> with_volume_edits(work_id)

      occupied =
        if Enum.any?(entries, fn entry ->
             entry["adoption_status"] == "TENTATIVE" and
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

      attentions = InteractionRepo.candidate_attentions(work_id)

      accepted =
        for entry <- entries,
            entry["adoption_status"] in ["ACCEPTED", "EDITED_ACCEPTED"],
            is_map(entry["reconsideration_context"]) or
              is_map(get_in(attentions, ["artifact:" <> entry["artifact_id"], "comparison"])) or
              is_map(get_in(entry, ["payload", "revision_of"])),
            do: "artifact:" <> entry["artifact_id"]

      inbox_projection(
        entries,
        occupied,
        attentions,
        InteractionRepo.reconsideration_submissions(work_id),
        InteractionRepo.adopted_solutions(work_id, accepted)
      )
    end

    if Repo.in_transaction?() do
      read.()
    else
      {:ok, inbox} = Repo.transaction(read)
      inbox
    end
  end

  defp with_volume_edits(entries, work) do
    refs =
      for entry <- entries,
          AuthorActionInput.editable_field(entry) == "volume_plan",
          do: "artifact:" <> entry["artifact_id"]

    edits = InteractionRepo.volume_edits(work, refs)

    Enum.map(entries, fn entry ->
      key =
        {entry["source_session_id"], entry["source_turn_ref"],
         "artifact:" <> entry["artifact_id"]}

      if edit = edits[key], do: Map.put_new(entry, "edited_volume_plan", edit), else: entry
    end)
  end

  @doc "共享实际来源和裁决，版本归组不改变原件或采纳状态。"
  def inbox_projection(
        entries,
        occupied \\ MapSet.new(),
        attentions \\ %{},
        submissions \\ %{},
        decisions \\ %{}
      ) do
    versions = Enum.map(entries, &CandidateVersion.from_entry/1)

    focus =
      Map.new(versions, fn version ->
        ref = CandidateVersion.ref(version)
        {ref, CandidateAttention.load(version.source, attentions[ref])}
      end)

    lineage = CandidateLineage.build(versions, submissions, focus)
    solutions = CandidateLineage.solutions(lineage, decisions)

    {pending, resolved} =
      Enum.zip_with(versions, entries, fn version, entry ->
        ref = CandidateVersion.ref(version)

        entry =
          CandidateLineage.describe(lineage, version, entry)

        if CandidateVersion.pending?(version) do
          choice = Map.fetch!(focus, ref)

          entry =
            cond do
              CandidateAttention.closed?(choice) -> reference_projection(entry, @closed_reason)
              occupied_reference?(entry, occupied) -> reference_projection(entry)
              true -> entry
            end

          CandidateAttention.present(choice, entry, Map.get(solutions, ref, []))
        else
          entry
        end
      end)
      |> CandidateLineage.number_drafts(lineage)
      |> Enum.split_with(&(&1["adoption_status"] == AdoptionStatus.tentative()))

    {inactive, current} = Enum.split_with(pending, &is_binary(&1["attention_reason"]))

    active =
      for entry <- current,
          CandidateAttention.actionable?(entry),
          do: CandidateVersion.reference(entry["artifact_id"])

    comparisons = CandidateLineage.comparison_links(lineage, active)

    pending =
      Enum.map(pending, fn entry ->
        ref = CandidateVersion.reference(entry["artifact_id"])

        case comparisons[ref] do
          nil -> entry
          link -> CandidateAttention.offer_comparison(entry, focus[ref], link)
        end
      end)

    %{
      pending_adoptions: pending,
      resolved_adoptions: resolved,
      current_decision_count: current |> Enum.uniq_by(& &1["decision_group_ref"]) |> length(),
      reference_candidate_count:
        Enum.count(
          inactive,
          &(&1["attention_reason"] in [
              @occupied_reason,
              @closed_reason
            ])
        )
    }
  end

  defp occupied_reference?(entry, targets_or_work) do
    entry["adoption_status"] == "TENTATIVE" and entry["artifact_type"] == "prose_fragment" and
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
    |> Map.put("attention_reason", reason)
    |> offer_discussion(discussion_action(entry, entry["source_turn_ref"]))
  end

  defp offer_discussion(entry, action) do
    actions = Enum.filter(entry["available_actions"] || [], &(&1["action_type"] == "discard"))
    Map.put(entry, "available_actions", [action | actions])
  end

  @doc "Reuse an actual current literal registration for the same source selection and target."
  def author_registration(work_id, key) do
    adoption_records(work_id)
    |> Enum.find_value(fn {_row, entry} ->
      if entry["adoption_status"] in ["TENTATIVE", "ACCEPTED", "EDITED_ACCEPTED"] and
           get_in(entry, ["payload", "author_source", "registration_key"]) == key,
         do: entry
    end)
  end

  @doc "Read the real pending structured idea, without granting it canon or execution qualification."
  def pending_creative_candidate(work_id, artifact_id) do
    # 详情与目录同读当前收件箱，保留原件和作者后来作出的暂缓、结束等决定。
    case Enum.find(inbox(work_id).pending_adoptions, &(&1["artifact_id"] == artifact_id)) do
      %{"artifact_type" => type, "payload" => payload} = entry
      when type in @pending_archive_types and is_map(payload) ->
        {:ok,
         Map.take(
           entry,
           ~w(artifact_id artifact_type title adoption_status payload edited_volume_plan formal_context_basis source_interaction_id source_session_id source_turn_ref source_tool_result_ref source_delivered_at available_actions attention_reason revision_source discussion_source comparison_source decision_group_ref character_confirmation)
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
        entry["artifact_type"] in @structured_creative_types,
        entry["adoption_status"] == "TENTATIVE",
        Enum.any?(entry["available_actions"], &(&1["action_type"] == "accept")),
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
         true <- Enum.any?(entry["available_actions"], &(&1["action_type"] == "edit_then_accept")) do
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
            "source_tool_result_ref" => ^call,
            "adoption_status" => @tentative
          } = entry} <- candidate_record(work, id),
         "volume_plan" <- AuthorActionInput.editable_field(entry),
         {:ok, _, _} <-
           InteractionRepo.update_artifact_status(row, id, AdoptionStatus.invalidated()) do
      :ok
    else
      _ -> Repo.rollback(:question_changed)
    end
  end

  def replace_volume_plan!(_, _, _), do: :ok

  @doc "Resolve pending identity in the work. Reading changes and revising a body have different requirements."
  def pending_prose_candidate(work_id, artifact_id) do
    case candidate_record(work_id, artifact_id) do
      {_,
       %{
         "artifact_type" => "prose_fragment",
         "adoption_status" => "TENTATIVE",
         "payload" => payload
       } = entry}
      when is_map(payload) ->
        {:ok, Map.put(entry, "work_id", work_id)}

      _ ->
        {:error, :candidate_revision_unavailable}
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
      InteractionRepo.prose_edits(work, session, ref, turn)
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
        case decide_current(work_id, session_id, action, :standalone) do
          {:ok, receipt} -> receipt
          {:error, reason} -> Repo.rollback(reason)
        end
      end,
      mode: :immediate
    )
  end

  @doc "仅以同次请求真实交付的独立人物成组，核对原件及原有授权动作。"
  def character_group(work, session, turn, refs) do
    records = adoption_records(work, [turn])
    index = Map.new(records, fn {_, entry} -> {"artifact:" <> entry["artifact_id"], entry} end)
    entries = Enum.map(refs, &index[&1])

    if Enum.all?(
         entries,
         &(CharacterConfirmation.eligible?(&1) and &1["source_session_id"] == session and
             is_nil(&1["character_confirmation"]))
       ), do: {:ok, entries}, else: {:error, :question_changed}
  end

  def commit_question_effect!(
        work,
        session,
        %{"confirmation_ref" => group} = question,
        %{"status" => "answered", "candidate_ref" => choice, "submission_id" => turn} = resolution
      ) do
    with nil <- question["answer_scope"],
         nil <- resolution["answer_scope"],
         %Interaction{content: content} <-
           InteractionRepo.author_submission({work, session}, turn),
         true <-
           content["author_question_ref"] == question["question_ref"] and
             content["candidate_ref"] == choice and
             content["action_id"] == resolution["action_id"],
         %{} = option <- Enum.find(question["options"], &(&1["value"] == choice)),
         ["artifact:" <> id] <- question["material_refs"],
         {_, %{"character_confirmation" => %{"confirmation_ref" => ^group}} = entry} <-
           candidate_record(work, id) do
      kind =
        case option["candidate_effect"] do
          %{"target_ref" => ^id, "action_type" => "accept"} -> "confirmed"
          %{"target_ref" => ^id, "action_type" => "discard"} -> "discarded"
          nil -> "discussing"
        end

      commit_member!(work, session, turn, entry, kind, nil)
      nil
    else
      _ -> Repo.rollback(:question_changed)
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
          question_action!(work_id, effect, submitted["prose_edit"] || submitted["outline_edit"])

        commit_bound_answer!(work_id, session_id, action, resolution["submission_id"])
      else
        _ -> Repo.rollback(:question_changed)
      end
    else
      nil
    end
  end

  @doc "同一条原话指向本组多个人物，整句核对后只执行一次。"
  def apply_group_answers(work, session, turn, targets, quote) do
    requested = Map.new(targets, fn {id, _, _, type} -> {id, type} end)

    Repo.transaction(
      fn ->
        with {:ok, %{status: "ACTIVE"}} <- author_session(work, session),
             %Interaction{content: %{"submission" => %{"kind" => kind}, "text" => text} = content} =
               row <-
               InteractionRepo.author_submission({work, session}, turn),
             true <- kind in ["start", "steer"] and String.trim(text) == String.trim(quote),
             nil <- content["committed_candidate_effect"] do
          case content["confirmation_receipt"] do
            %{"requested" => ^requested} = receipt ->
              Map.put(receipt, "duplicate", true)

            nil ->
              records = adoption_records(work, Enum.uniq(Enum.map(targets, &elem(&1, 1))))
              choices = CharacterConfirmation.shared!(targets, records, row)
              commit_members!(work, session, turn, choices, %{"requested" => requested})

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

  defp commit_member!(work, session, turn, entry, kind, change),
    do: commit_members!(work, session, turn, [{entry, kind, change}], %{})

  defp commit_members!(work, session, turn, [{entry, _, _} | _] = choices, details) do
    group = entry["character_confirmation"]
    row = CharacterConfirmation.record!(work, session, turn, group["confirmation_ref"], choices)
    records = adoption_records(work, [entry["source_turn_ref"]])

    receipt =
      case CharacterConfirmation.plan!(work, session, group, records) do
        :pending ->
          %{"action_status" => "recorded_in_group", "written" => false}

        plan ->
          book = Repo.get!(Work, work)
          results = Enum.map(plan, &commit_profile!(book, session, &1))
          written = Enum.any?(results, &(&1.action_status == "adopted"))

          %{
            "action_status" => if(written, do: "adopted", else: "discarded"),
            "written" => written,
            "results" => InteractionRepo.stringify_keys(results)
          }
      end
      |> Map.merge(details)
      |> Map.put("confirmation_ref", group["confirmation_ref"])
      |> Map.put("duplicate", false)

    row
    |> Ecto.Changeset.change(content: Map.put(row.content, "confirmation_receipt", receipt))
    |> Repo.update!()

    receipt
  end

  defp commit_profile!(work, session, {entry, action, fact, payload}) do
    # 同批多份原件可属于同一条交付。写下一项前读取已更新的行，避免覆盖上一项的回执。
    row = Repo.get!(Interaction, entry["source_interaction_id"])
    type = action["action_type"]
    extra = Map.take(fact, ~w(confirmation_ref author_input_ref))

    receipt = %{
      source_turn_ref: row.turn_id,
      target_artifact_ref: entry["artifact_id"],
      duplicate: false,
      author_input_ref: fact["author_input_ref"]
    }

    {status, extra, receipt} =
      if payload do
        status =
          if type == "accept",
            do: AdoptionStatus.accepted(),
            else: AdoptionStatus.edited_accepted()

        case adopt_character(work, payload, status) do
          {:ok, effect} ->
            {status, Map.put(extra, "adopted_effect", effect),
             Map.merge(receipt, %{effect: effect, action_status: "adopted"})}

          {:error, reason} ->
            Repo.rollback(reason)
        end
      else
        {AdoptionStatus.discarded(), extra, Map.put(receipt, :action_status, "discarded")}
      end

    case commit_decision(
           work.id,
           session,
           row,
           entry,
           action["action_id"],
           type,
           status,
           extra,
           receipt
         ) do
      {:ok, saved} -> saved
      _ -> Repo.rollback(:question_changed)
    end
  end

  defp question_action!(_, effect, nil), do: effect

  defp question_action!(
         work,
         %{"action_type" => "accept", "target_ref" => id, "source_turn_ref" => turn},
         %{"artifact_ref" => "artifact:" <> id, "source_turn_ref" => turn} = submitted
       ) do
    {candidate, field} =
      if Map.has_key?(submitted, "volume_plan"),
        do: {pending_volume_plan(work, id), "volume_plan"},
        else: {pending_prose_candidate(work, id), "body"}

    with {:ok, entry} <- candidate,
         ^field <- AuthorActionInput.editable_field(entry),
         %{} = edit <-
           Enum.find(
             entry["available_actions"],
             &(&1["action_type"] == "edit_then_accept" and &1["source_turn_ref"] == turn and
                 &1["enabled"] == true and is_nil(&1["discussion_reason"]))
           ) do
      Map.put(edit, "payload", Map.drop(submitted, ~w(artifact_ref source_turn_ref)))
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
  defp commit_dialogue!(work, session, action, row, hash, entry, change \\ nil)

  defp commit_dialogue!(
         work,
         session,
         action,
         row,
         nil,
         %{"character_confirmation" => _} = entry,
         change
       ) do
    kind = if action["action_type"] == "discard", do: "discarded", else: "confirmed"
    receipt = commit_member!(work, session, row.turn_id, entry, kind, change)

    Map.merge(action, %{
      "receipt" => receipt,
      "author_input_ref" => "author_input:" <> row.turn_id,
      "amendment" => change
    })
  end

  defp commit_dialogue!(_, _, _, _, _, %{"character_confirmation" => _}, _),
    do: Repo.rollback(:adoption_action_unavailable)

  defp commit_dialogue!(_, _, _, _, _, _, change) when not is_nil(change),
    do: Repo.rollback(:adoption_action_unavailable)

  defp commit_dialogue!(work, session, action, row, hash, entry, nil) do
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

        type == "accept" and entry["artifact_type"] == "prose_fragment" ->
          version =
            case prose_version(work, session, entry, hash) do
              {:ok, value} -> value
              {:error, reason} -> Repo.rollback(reason)
            end

          body = version["payload"]["body"]

          if material &&
               ProseCandidate.edit_hash(
                 Map.put_new(material, "edited_content", entry["payload"]["body"])
               ) != ProseCandidate.version_hash(version),
             do: Repo.rollback(:stale_candidate_base)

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

  @doc "普通对话的原输入只执行一次。先核对作者提交之前就存在的交付及此刻仍开放的实际动作。"
  def apply_dialogue_decision(
        work,
        session,
        submission,
        id,
        {turn, call},
        type,
        quote,
        hash,
        change \\ nil
      )
      when (type in ["accept", "discard"] and is_nil(change)) or
             (type == "amend_confirmation" and is_map(change)) do
    offered_type = if change, do: "edit_then_accept", else: type

    Repo.transaction(
      fn ->
        with {:ok, %{status: "ACTIVE"}} <- author_session(work, session),
             %Interaction{content: %{"submission" => %{"kind" => kind}} = content} = row <-
               InteractionRepo.author_submission({work, session}, submission),
             true <- kind in ["start", "steer"],
             nil <- get_in(content, ["confirmation_receipt", "requested"]) do
          case content["committed_candidate_effect"] do
            %{"target_ref" => ^id} = committed ->
              if committed["amendment"] != change, do: Repo.rollback(:submission_conflict)
              replay_decision!(committed, if(change, do: "accept", else: type), hash)

            nil ->
              with %{
                     "source_turn_ref" => ^turn,
                     "source_delivered_at" => time,
                     "available_actions" => actions
                   } = offered <-
                     Enum.find(inbox(work).pending_adoptions, &(&1["artifact_id"] == id)),
                   true <- is_nil(call) or offered["source_tool_result_ref"] == call,
                   {:ok, delivered, _} <- DateTime.from_iso8601(time),
                   true <-
                     DateTime.compare(delivered, row.inserted_at) == :lt or
                       author_verbatim_accept?(offered, type),
                   %{} = effect <-
                     Enum.find(
                       actions,
                       &(&1["action_type"] == offered_type and is_nil(&1["discussion_reason"]) and
                           &1["enabled"] == true)
                     ) do
                committed = commit_dialogue!(work, session, effect, row, hash, offered, change)

                row =
                  if offered["character_confirmation"],
                    do: Repo.get!(Interaction, row.id),
                    else: row

                updated =
                  Map.put(
                    row.content,
                    "committed_candidate_effect",
                    Map.put(committed, "decision_quote", quote)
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
             true <- is_nil(question["answer_scope"]),
             %{} = effect <-
               Enum.find_value(question["options"], fn option ->
                 case option["candidate_effect"] do
                   %{"target_ref" => ^artifact_id, "action_type" => ^type} = effect -> effect
                   _ -> nil
                 end
               end) do
          case question["committed_candidate_effect"] do
            %{"target_ref" => ^artifact_id} = committed ->
              replay_decision!(committed, type, hash)

            nil ->
              current = inbox(work_id)

              unless current_question?(work_id, question, current),
                do: Repo.rollback(:question_changed)

              entry = Enum.find(current.pending_adoptions, &(&1["artifact_id"] == artifact_id))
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
      question["material_refs"] == [input["submission"]["visible_material_ref"]] and
      input["agent_run_id"] == question["run_id"] and
      input["submission"]["expected_goal_version"] == question["goal_version"] and
      question["status"] == "open" and is_nil(question["later_ref"]) and
      DateTime.compare(row.inserted_at, author.inserted_at) == :lt
  end

  @doc "恢复和提交按同一份待决版本和实际可用动作核验。"
  def current_question?(work_id, question, inbox) do
    WorkDecisionRepo.current_version?(work_id, question) and
      question_effects_current?(work_id, question, inbox)
  end

  defp question_effects_current?(work_id, question, inbox) do
    effects = Enum.flat_map(question["options"] || [], &List.wrap(&1["candidate_effect"]))

    if effects == [] do
      true
    else
      entries = (inbox || inbox(work_id)).pending_adoptions

      Enum.all?(effects, fn effect ->
        Enum.any?(entries, fn entry ->
          entry["artifact_id"] == effect["target_ref"] and
            effect in entry["available_actions"]
        end)
      end)
    end
  end

  defp decide_current(work_id, session_id, action, origin) do
    with {:ok, session} <- author_session(work_id, session_id),
         true <-
           (field(action, :action_type) not in @attention_actions or session.status == "ACTIVE") ||
             {:error, :session_read_only} do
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

            type == @close_action ->
              close_selected(work_id, session_id, InteractionRepo.stringify_keys(action))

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
           action_type in (@decision_actions ++ @discussion_actions ++ @attention_actions) ||
             {:error, :unsupported_action_type},
         true <-
           (is_binary(artifact_id) and is_binary(source_turn_ref) and is_binary(action_id)) ||
             {:error, :adoption_source_required},
         {%Interaction{} = row, %{} = entry} <-
           candidate_record(work_id, artifact_id) || {:error, :artifact_not_found},
         true <- row.turn_id == source_turn_ref || {:error, :adoption_source_changed} do
      receipt = %{source_turn_ref: row.turn_id, target_artifact_ref: artifact_id}

      entry =
        if action_type in @attention_actions do
          Enum.find(inbox(work_id).pending_adoptions, &(&1["artifact_id"] == artifact_id)) ||
            entry
        else
          current_candidate(work_id, entry, action_type)
        end

      entry = if origin == :standalone, do: AuthorActionInput.standalone(entry), else: entry

      offered =
        Enum.find(entry["available_actions"], fn available ->
          available["action_id"] == action_id and available["action_type"] == action_type
        end)

      cond do
        entry["adoption_status"] != "TENTATIVE" ->
          {:ok, Map.merge(receipt, %{action_status: "already_resolved", duplicate: true})}

        is_map(entry["character_confirmation"]) ->
          {:error, :adoption_action_unavailable}

        action_type in @attention_actions ->
          decide_attention(work_id, session_id, entry, action, receipt)

        is_nil(offered) ->
          {:error, :adoption_action_unavailable}

        action_type == "discuss_candidate" ->
          reason =
            offered["discussion_reason"] || entry["attention_reason"] ||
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
               {:ok, effective, status, extra} <- adoption_input(entry, action),
               :ok <- reconsideration_gate(work_id, row, effective, action_id, action_type, extra),
               true <-
                 is_nil(field(action, :discussion_reason)) ||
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

  # 每份旧稿都须有指向同一方案的真实动作。一次读快照、一次事务，
  # 任何一份已变化，外层决定事务回滚本次选择，不影响采纳本身。
  defp close_selected(work_id, session_id, action) do
    extra = Map.get(action, "also_close", [])

    if is_list(extra) and is_map(action["solution"]) do
      originals = Map.new(inbox(work_id).pending_adoptions, &{&1["artifact_id"], &1})
      selected = [action | extra]
      targets = MapSet.new(selected, &field(&1, :target_ref))

      if MapSet.size(targets) == length(selected) do
        Enum.reduce_while(selected, {:ok, nil}, fn choice, {:ok, first} ->
          id = field(choice, :target_ref)
          turn = field(choice, :source_turn_ref)

          with %{"source_turn_ref" => ^turn} = entry <- originals[id],
               close = Map.merge(choice, Map.take(action, ["action_type", "solution"])),
               receipt = %{source_turn_ref: turn, target_artifact_ref: id},
               {:ok, result} <-
                 decide_attention(
                   work_id,
                   session_id,
                   entry,
                   close,
                   receipt
                 ) do
            combined =
              if first,
                do: %{first | duplicate: first.duplicate and result.duplicate},
                else: result

            {:cont, {:ok, combined}}
          else
            {:error, _} = error -> {:halt, error}
            _ -> {:halt, {:error, :adoption_action_unavailable}}
          end
        end)
      else
        {:error, :adoption_action_unavailable}
      end
    else
      {:error, :adoption_action_unavailable}
    end
  end

  defp current_candidate(work_id, entry, action_type) do
    source = CandidateVersion.source(entry)
    previous = InteractionRepo.candidate_attentions(work_id, source.ref)[source.ref]
    choice = CandidateAttention.load(source, previous)

    cond do
      CandidateAttention.closed?(choice) ->
        CandidateAttention.present(choice, reference_projection(entry, @closed_reason), [])

      action_type == "discuss_candidate" and occupied_reference?(entry, work_id) ->
        reference_projection(entry)

      true ->
        entry
    end
  end

  defp decide_attention(work_id, session_id, entry, action, receipt) do
    case CandidateAttention.decide(entry, InteractionRepo.stringify_keys(action)) do
      {:replayed, prior} ->
        {:ok, Map.merge(receipt, CandidateAttention.receipt(prior, prior.decision_ref, true))}

      {:ok, choice} ->
        with {:ok, decision} <-
               InteractionRepo.record_candidate_attention(work_id, session_id, choice) do
          {:ok,
           Map.merge(
             receipt,
             CandidateAttention.receipt(choice, "interaction:" <> decision.id, false)
           )}
        end

      {:error, _} = error ->
        error
    end
  end

  # 一次读取当前正式作品，预告每份模型人物和设定的采纳意图如何处理。
  # 只读投影不授予写入资格，点击时仍由裁决事务复核。
  defp project_creative_reviews(entries, work_id) do
    {projected, _} =
      Enum.map_reduce(entries, nil, fn entry, current ->
        if needs_context_check?(entry) do
          snapshot = current || CreativeMaterialRepo.formal_context_basis(work_id)
          {review_actions(entry, context_review(entry, snapshot)), snapshot}
        else
          {entry, current}
        end
      end)

    projected
  end

  defp review_actions(entry, nil), do: entry

  defp review_actions(entry, review) do
    actions =
      Enum.map(entry["available_actions"], fn
        %{"action_type" => kind} = action when kind in ["accept", "edit_then_accept"] ->
          Map.merge(action, review)

        action ->
          action
      end)

    Map.put(entry, "available_actions", actions)
  end

  defp needs_context_check?(entry) do
    not Map.has_key?(entry, "character_confirmation") and
      entry["artifact_type"] in @structured_creative_types and
      get_in(entry, ["payload", "origin"]) != "author_verbatim" and
      Enum.any?(
        entry["available_actions"],
        &(&1["action_type"] in ["accept", "edit_then_accept"])
      )
  end

  defp context_review(entry, current) do
    case CreativeMaterialRepo.formal_context_changes(entry["formal_context_basis"], current) do
      :unchanged ->
        nil

      {:changed, scopes} ->
        %{"discussion_reason" => "formal_context_basis_changed", "changed_scopes" => scopes}

      :unknown ->
        %{"discussion_reason" => "formal_context_basis_unknown", "changed_scopes" => []}
    end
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

  defp reconsideration_gate(
         work_id,
         row,
         %{"artifact_type" => type, "payload" => payload} = entry,
         action_id,
         action_type,
         author_edit
       )
       when type in @structured_creative_types do
    # The original verified literal registration is an explicit author operation,
    # not a model's judgment of the work. Its existing write gates still apply.
    if payload["origin"] == "author_verbatim" do
      :ok
    else
      current = CreativeMaterialRepo.formal_context_basis(work_id)
      recorded = entry["formal_context_basis"]

      case context_review(entry, current) do
        nil ->
          :ok

        %{"discussion_reason" => reason, "changed_scopes" => scopes} ->
          details = %{
            "previous_formal_context_basis" => recorded,
            "current_formal_context_basis" =>
              case current do
                {:ok, value} -> value
                _ -> nil
              end,
            "changed_scopes" => scopes
          }

          details =
            if author_edit == %{}, do: details, else: Map.put(details, "author_edit", author_edit)

          discussion_required(work_id, row, entry, action_id, action_type, reason, details)
      end
    end
  end

  defp reconsideration_gate(_, _, _, _, _, _), do: :ok

  # 写入资格已失效，仍按原交付的编辑范围核对作者手改。只传递实际输入。
  defp discussion_details("prose_base_changed", row, entry, input) do
    details = %{"chapter_ref" => "chapter:" <> entry["payload"]["chapter_id"]}

    if is_nil(input) do
      {:ok, details}
    else
      original = available_actions(row.content["turn_result"], entry, row.turn_id)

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

  defp discussion_details(@closed_reason, _, entry, nil),
    do: {:ok, %{"previous_closure" => entry["author_attention"]}}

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
      "adoption_status" => "TENTATIVE",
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

    choices = InteractionRepo.candidate_attentions(work)

    for {row, %{"adoption_status" => @tentative} = entry} <- delivery_records(work),
        Enum.any?(entry["available_actions"], &(&1["action_type"] == "accept")),
        not Map.has_key?(choices, CandidateVersion.reference(entry["artifact_id"])),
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

  defp adoption_input(entry, action) do
    if field(action, :action_type) == "edit_then_accept" do
      with {:ok, revised, edit} <- edited_input(entry, field(action, :payload)) do
        {:ok, revised, AdoptionStatus.edited_accepted(), edit}
      end
    else
      {:ok, entry, AdoptionStatus.accepted(), %{}}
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

    groups = CharacterConfirmation.members(rows)

    decisions =
      CharacterConfirmation.decisions(work_id, Enum.uniq(for {_, g} <- groups, do: g.ref))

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
            |> Map.put("available_actions", available_actions(result, entry, row.turn_id))
            |> expose_chapter_title()

          case groups[{row.session_id, row.turn_id, entry["artifact_id"]}] do
            nil -> {row, projected}
            group -> {row, CharacterConfirmation.project(group, projected, decisions)}
          end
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
            entry["available_actions"],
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

  defp available_actions(
         result,
         %{"adoption_status" => "TENTATIVE", "requires_adoption" => true} = entry,
         turn_id
       ) do
    actions =
      AuthorActionInput.recorded_actions(entry, turn_id, result["available_actions"] || [])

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

  defp available_actions(_, _, _), do: []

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
           entry["adoption_status"] == "ACCEPTED" || {:error, :structure_reservation_not_accepted} do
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

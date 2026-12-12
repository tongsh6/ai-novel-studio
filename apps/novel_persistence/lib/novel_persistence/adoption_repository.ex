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
    MemoryStatus
  }

  alias NovelDomain.{
    AuthorActionInput,
    AuthorLiteral,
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
    WorkStructureRepo
  }

  alias NovelPersistence.Schemas.{
    Character,
    Interaction,
    MemoryItem,
    Work
  }

  @decision_actions ["accept", "edit_then_accept", "discard"]
  @discussion_actions ["accept", "edit_then_accept", "discuss_candidate"]
  @attention_actions ["defer_candidate", "resume_candidate", "close_candidate"]
  @structured_creative_types ["character_seed", "world_setting"]
  @pending_archive_types ["work_profile" | @structured_creative_types]

  @doc "The actual text field consumed by the adopter, if the candidate supports text editing."
  def editable_field(%{
        "artifact_type" => "prose_fragment",
        "payload" => %{"mode" => "format_only"}
      }),
      do: nil

  def editable_field(%{"artifact_type" => "prose_fragment"}), do: "body"
  def editable_field(%{"artifact_type" => "world_setting"}), do: "content"

  def editable_field(%{"artifact_type" => "character_seed", "payload" => %{"mode" => "create"}}),
    do: "summary"

  def editable_field(%{
        "artifact_type" => "character_seed",
        "payload" => %{"mode" => "revise", "summary" => _}
      }),
      do: "summary"

  def editable_field(_), do: nil

  @doc "Work-wide decisions and current attention, in one authoritative read snapshot."
  def inbox(work_id) do
    read = fn ->
      entries =
        work_id
        |> adoption_records()
        |> Enum.map(fn {_row, entry} -> entry end)
        |> project_creative_reviews(work_id)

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

      inbox_projection(
        entries,
        occupied,
        InteractionRepo.candidate_attentions(work_id),
        accepted_reconsiderations(work_id, entries)
      )
    end

    if Repo.in_transaction?() do
      read.()
    else
      {:ok, inbox} = Repo.transaction(read)
      inbox
    end
  end

  @doc "Project actual revision families and proven occupied creation targets, without rewriting decisions."
  def inbox_projection(entries, occupied \\ MapSet.new(), attentions \\ %{}, solutions \\ %{}) do
    sources = Map.new(entries, &{"artifact:" <> &1["artifact_id"], &1})

    {pending, resolved} =
      entries
      |> Enum.map(fn entry ->
        ref = "artifact:" <> entry["artifact_id"]

        entry =
          case get_in(entry, ["payload", "revision_of", "artifact_ref"]) do
            "artifact:" <> id = parent when id != "" ->
              source =
                sources
                |> Map.get(parent, %{})
                |> Map.take(["title", "source_delivered_at"])
                |> Map.put("artifact_ref", parent)

              Map.put(entry, "revision_source", source)

            _ ->
              entry
          end

        group = revision_root(ref, sources, MapSet.new())
        entry = Map.put(entry, "decision_group_ref", group)

        entry
        |> project_attention(occupied, attentions[ref])
        |> offer_closure(solutions[ref] || [])
      end)
      |> Enum.split_with(&(&1["adoption_status"] == "TENTATIVE"))

    {inactive, current} = Enum.split_with(pending, &is_binary(&1["attention_reason"]))

    %{
      pending_adoptions: pending,
      resolved_adoptions: resolved,
      current_decision_count: current |> Enum.uniq_by(& &1["decision_group_ref"]) |> length(),
      reference_candidate_count:
        Enum.count(
          inactive,
          &(&1["attention_reason"] in [
              "prose_creation_target_occupied",
              "author_resolved_by_successor"
            ])
        ),
      deferred_candidate_count:
        Enum.count(inactive, &(&1["attention_reason"] == "author_deferred"))
    }
  end

  # Only a real adopted proposal, real origin submission and actual committed
  # decision can offer the author a possible closure. This is not semantic equivalence.
  defp accepted_reconsiderations(work_id, entries) do
    sources = Map.new(entries, &{"artifact:" <> &1["artifact_id"], &1})

    accepted =
      Enum.filter(entries, fn entry ->
        entry["adoption_status"] in ["ACCEPTED", "EDITED_ACCEPTED"] and
          is_map(entry["reconsideration_context"])
      end)

    decisions =
      case accepted do
        [] ->
          []

        [first | _] ->
          refs = Enum.map(accepted, &("artifact:" <> &1["artifact_id"]))

          InteractionRepo.committed_adoption_decisions(
            work_id,
            first["source_session_id"],
            refs,
            []
          )
      end

    Enum.reduce(accepted, %{}, fn successor, acc ->
      with %{
             "work_id" => ^work_id,
             "session_id" => session,
             "run_id" => run,
             "turn_ref" => turn,
             "source" => %{"candidate_ref" => original_ref} = source
           } <-
             successor["reconsideration_context"],
           true <-
             successor["source_session_id"] == session and successor["source_turn_ref"] == turn,
           %{"adoption_status" => "TENTATIVE"} = original <- sources[original_ref],
           true <-
             original["artifact_id"] != successor["artifact_id"] and
               original["artifact_type"] == successor["artifact_type"] and
               readable_reference?(original),
           true <-
             original["source_session_id"] == source["source_session_id"] and
               original["source_turn_ref"] == source["source_turn_ref"] and
               "interaction:" <> original["source_interaction_id"] ==
                 source["source_interaction_ref"],
           %Interaction{
             content: %{
               "agent_run_id" => ^run,
               "submission" => %{"kind" => "adoption_reconsideration", "source" => intent}
             }
           } <-
             InteractionRepo.author_submission({work_id, session}, turn),
           true <-
             intent["work_id"] == work_id and
               Map.take(
                 intent,
                 ~w(candidate_ref source_interaction_ref source_session_id source_turn_ref action_id action_type)
               ) == source,
           %{} = decision <-
             Enum.find(decisions, fn fact ->
               fact["artifact_ref"] == "artifact:" <> successor["artifact_id"] and
                 fact["source_interaction_id"] == successor["source_interaction_id"] and
                 fact["source_session_id"] == session and fact["source_turn_ref"] == turn and
                 fact["source_tool_result_ref"] == successor["source_tool_result_ref"] and
                 fact["adoption_status"] == successor["adoption_status"] and
                 fact["action_type"] in ["accept", "edit_then_accept"] and
                 is_map(fact["adopted_effect"])
             end) do
        solution = %{
          "artifact_ref" => "artifact:" <> successor["artifact_id"],
          "title" => successor["title"] || "已采纳方案",
          "source_delivered_at" => successor["source_delivered_at"],
          "decision_ref" => "interaction:" <> decision["decision_id"]
        }

        Map.update(acc, original_ref, [solution], &(&1 ++ [solution]))
      else
        _ -> acc
      end
    end)
  end

  defp readable_reference?(%{"artifact_type" => "prose_fragment", "payload" => payload}),
    do: ProseCandidate.qualified?(payload)

  defp readable_reference?(%{"artifact_type" => type, "payload" => payload}),
    do: type in @pending_archive_types and is_map(payload)

  defp readable_reference?(_), do: false

  defp offer_closure(%{"adoption_status" => "TENTATIVE"} = entry, solutions) do
    if closed_attention?(entry["author_attention"]) do
      entry
    else
      previous = get_in(entry, ["author_attention", "decision_ref"]) || "initial"

      actions =
        Enum.map(solutions, fn solution ->
          %{
            "action_id" =>
              "close_candidate:" <>
                entry["artifact_id"] <>
                ":" <>
                solution["artifact_ref"] <> ":" <> solution["decision_ref"] <> ":" <> previous,
            "action_type" => "close_candidate",
            "target_ref" => entry["artifact_id"],
            "source_turn_ref" => entry["source_turn_ref"],
            "enabled" => true,
            "solution" => solution
          }
        end)

      Map.update(entry, "available_actions", actions, &(&1 ++ actions))
    end
  end

  defp offer_closure(entry, _), do: entry

  defp closed_attention?(choice),
    do:
      is_map(choice) and choice["action_type"] == "close_candidate" and is_map(choice["solution"])

  defp project_attention(entry, targets_or_work, recorded) do
    choice = bound_attention(entry, recorded)

    cond do
      entry["adoption_status"] != "TENTATIVE" ->
        entry

      closed_attention?(choice) ->
        entry |> put_attention(choice) |> reference_projection("author_resolved_by_successor")

      occupied_reference?(entry, targets_or_work) ->
        entry |> put_attention(choice) |> reference_projection()

      entry["requires_adoption"] == true and (entry["available_actions"] || []) != [] ->
        type = if choice && choice["deferred"], do: "resume_candidate", else: "defer_candidate"
        previous = if choice, do: choice["decision_ref"], else: "initial"

        action = %{
          "action_id" => type <> ":" <> entry["artifact_id"] <> ":" <> previous,
          "action_type" => type,
          "source_turn_ref" => entry["source_turn_ref"],
          "target_ref" => entry["artifact_id"],
          "enabled" => true
        }

        entry =
          entry |> put_attention(choice) |> Map.update!("available_actions", &(&1 ++ [action]))

        if type == "resume_candidate",
          do: Map.put(entry, "attention_reason", "author_deferred"),
          else: entry

      true ->
        entry
    end
  end

  defp bound_attention(entry, %{} = choice) do
    if choice["artifact_ref"] == "artifact:" <> entry["artifact_id"] and
         choice["source_interaction_id"] == entry["source_interaction_id"] and
         choice["source_session_id"] == entry["source_session_id"] and
         choice["source_turn_ref"] == entry["source_turn_ref"],
       do: choice
  end

  defp bound_attention(_, _), do: nil

  defp put_attention(entry, nil), do: entry

  defp put_attention(entry, choice),
    do:
      Map.put(
        entry,
        "author_attention",
        Map.take(
          choice,
          ~w(action_id action_type deferred revision decision_ref session_id solution)
        )
      )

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
  defp reference_projection(entry, reason \\ "prose_creation_target_occupied") do
    entry
    |> Map.put("attention_reason", reason)
    |> offer_discussion(discussion_action(entry, entry["source_turn_ref"]))
  end

  defp offer_discussion(entry, action) do
    actions = Enum.filter(entry["available_actions"] || [], &(&1["action_type"] == "discard"))
    Map.put(entry, "available_actions", [action | actions])
  end

  defp revision_root(ref, sources, seen) do
    if MapSet.member?(seen, ref) do
      ref
    else
      case verified_revision_parent(sources[ref], sources) do
        nil -> ref
        parent -> revision_root(parent, sources, MapSet.put(seen, ref))
      end
    end
  end

  defp verified_revision_parent(
         %{"artifact_type" => "prose_fragment", "payload" => payload},
         sources
       ) do
    with %{
           "artifact_ref" => parent,
           "base_hash" => hash,
           "source_session_id" => session,
           "source_turn_ref" => turn,
           "source_tool_result_ref" => call
         } <- payload["revision_of"],
         true <- Enum.all?([session, turn, call], &(is_binary(&1) and &1 != "")),
         %{
           "artifact_type" => "prose_fragment",
           "source_session_id" => ^session,
           "source_turn_ref" => ^turn,
           "source_tool_result_ref" => ^call,
           "payload" => prior
         } <- sources[parent],
         {:ok, body} <- ProseCandidate.revision_body(prior),
         ^hash <- ProseCandidate.body_hash(body),
         {:ok, _} <- ProseCandidate.revision_body(payload),
         true <- revision_plan(prior) == revision_plan(payload) do
      parent
    else
      _ -> nil
    end
  end

  defp verified_revision_parent(_, _), do: nil

  defp revision_plan(payload),
    do: Map.drop(payload, ~w(body revision_of origin author_source material_basis))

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
           ~w(artifact_id artifact_type title adoption_status payload formal_context_basis source_interaction_id source_session_id source_turn_ref source_tool_result_ref source_delivered_at available_actions attention_reason)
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

      Enum.sort_by(actions ++ direct, &{&1["occurred_at"], &1["decision_id"]}) ++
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
        case decide_current(work_id, session_id, action) do
          {:ok, receipt} -> receipt
          {:error, reason} -> Repo.rollback(reason)
        end
      end,
      mode: :immediate
    )
  end

  defp decide_current(work_id, session_id, action) do
    with {:ok, session} <- author_session(work_id, session_id),
         true <-
           (field(action, :action_type) not in @attention_actions or session.status == "ACTIVE") ||
             {:error, :session_read_only} do
      case replay_discussion(work_id, session_id, action) do
        :new ->
          if field(action, :action_type) == AuthorActionInput.remove_empty_chapter_type() do
            correct_empty_chapter(session, InteractionRepo.stringify_keys(action))
          else
            decide_artifact(work_id, session_id, action)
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

  defp decide_artifact(work_id, session_id, action) do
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

      attention =
        InteractionRepo.candidate_attentions(work_id, "artifact:" <> artifact_id)[
          "artifact:" <> artifact_id
        ]
        |> then(&bound_attention(entry, &1))

      entry =
        cond do
          action_type == "close_candidate" ->
            Enum.find(inbox(work_id).pending_adoptions, &(&1["artifact_id"] == artifact_id)) ||
              entry

          closed_attention?(attention) ->
            project_attention(entry, work_id, attention)

          action_type in @attention_actions ->
            project_attention(entry, work_id, attention)

          action_type == "discuss_candidate" and occupied_reference?(entry, work_id) ->
            reference_projection(entry)

          true ->
            entry
        end

      offered =
        Enum.find(entry["available_actions"], fn available ->
          available["action_id"] == action_id and available["action_type"] == action_type
        end)

      cond do
        entry["adoption_status"] != "TENTATIVE" ->
          {:ok, Map.merge(receipt, %{action_status: "already_resolved", duplicate: true})}

        action_type in @attention_actions ->
          decide_attention(work_id, session_id, row, entry, action, attention, receipt)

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

  defp decide_attention(work_id, session_id, row, entry, action, prior, receipt) do
    type = field(action, :action_type)
    id = field(action, :action_id)

    status =
      case type do
        "defer_candidate" -> "deferred"
        "resume_candidate" -> "resumed"
        "close_candidate" -> "closed"
      end

    supplied_solution = InteractionRepo.stringify_keys(field(action, :solution))

    offered =
      Enum.find(
        entry["available_actions"] || [],
        &(&1["action_id"] == id and &1["action_type"] == type and
            &1["solution"] == supplied_solution)
      )

    cond do
      not is_nil(field(action, :payload)) or not is_nil(field(action, :discussion_submission_id)) ->
        {:error, :adoption_action_unavailable}

      is_map(prior) and prior["action_id"] == id and prior["action_type"] == type and
          prior["solution"] == supplied_solution ->
        {:ok,
         Map.merge(receipt, %{
           action_status: status,
           duplicate: true,
           decision_ref: prior["decision_ref"]
         })}

      is_map(offered) ->
        revision = if prior, do: prior["revision"] + 1, else: 1

        with {:ok, decision} <-
               InteractionRepo.record_candidate_attention(
                 work_id,
                 session_id,
                 row,
                 entry,
                 offered,
                 revision
               ) do
          {:ok,
           Map.merge(receipt, %{
             action_status: status,
             duplicate: false,
             decision_ref: "interaction:" <> decision.id
           })}
        end

      true ->
        {:error, :adoption_action_unavailable}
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
        "prose_creation_target_occupied",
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

  defp discussion_details("prose_creation_target_occupied", _, entry, nil) do
    {:ok,
     %{
       "chapter_ref" => "chapter:" <> entry["payload"]["chapter_id"],
       "scene_ref" => "scene:" <> entry["payload"]["scene_id"]
     }}
  end

  defp discussion_details("author_resolved_by_successor", _, entry, nil),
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
      {:ok, Map.put(receipt, :decision_ref, "interaction:#{decision.id}")}
    end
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

  defp edited_input(entry, input) when is_map(input) and map_size(input) == 1 do
    text = field(input, :edited_content)

    with key when is_binary(key) <- editable_field(entry),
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

          {row, projected}
        end)
      end)
    end)
    |> Enum.uniq_by(fn {_row, entry} -> entry["artifact_id"] end)
  end

  # Resolve the exact target of an offered write once per archive, including
  # competing drafts from different sessions. A change elsewhere is not proof.
  defp project_revision_targets(records, work_id) do
    targets =
      for {_, entry} <- records,
          Enum.any?(
            entry["available_actions"],
            &(&1["action_type"] in ["accept", "edit_then_accept"])
          ),
          target = revision_target(entry),
          into: %{},
          do: {entry["artifact_id"], target}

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

  defp compare_revision(entry, version, version, _reason) when is_binary(version), do: entry

  defp compare_revision(entry, _, _, reason) do
    action = discussion_action(entry, entry["source_turn_ref"])
    offer_discussion(entry, Map.put(action, "discussion_reason", reason))
  end

  defp available_actions(
         result,
         %{"adoption_status" => "TENTATIVE", "requires_adoption" => true} = entry,
         turn_id
       ) do
    missing_category =
      entry["artifact_type"] == "world_setting" and
        is_nil(WorldSetting.memory_type(entry["payload"]))

    actions =
      Enum.filter(result["available_actions"] || [], fn action ->
        action["enabled"] == true and
          action["source_turn_ref"] == turn_id and
          action["target_ref"] == entry["artifact_id"] and
          action["action_type"] in @decision_actions and
          (action["action_type"] == "discard" or entry["artifact_type"] != "prose_fragment" or
             ProseCandidate.qualified?(entry["payload"])) and
          (action["action_type"] == "discard" or
             (entry["artifact_type"] != "chapter_plan" and
                (entry["artifact_type"] != "outline" or
                   OutlineProposal.qualified_candidate?(entry["payload"])))) and
          (action["action_type"] == "discard" or entry["artifact_type"] != "structure" or
             StructureProposal.qualified_candidate?(entry["payload"])) and
          (action["action_type"] == "discard" or
             get_in(entry, ["payload", "origin"]) != "author_verbatim" or
             get_in(entry, ["payload", "author_source", "version"]) == 1) and
          (action["action_type"] == "discard" or entry["artifact_type"] != "character_seed" or
             get_in(entry, ["payload", "mode"]) in ["create", "revise"]) and
          (action["action_type"] == "discard" or
             entry["artifact_type"] not in @structured_creative_types or
             (not missing_category and is_list(get_in(entry, ["payload", "material_basis"])))) and
          (action["action_type"] != "edit_then_accept" or editable_field(entry) != nil)
      end)

    if entry["artifact_type"] in @structured_creative_types and is_map(entry["payload"]) and
         is_binary(entry["artifact_id"]) and
         not Enum.any?(actions, &(&1["action_type"] in ["accept", "edit_then_accept"])) do
      discuss = discussion_action(entry, turn_id)

      if missing_category do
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

  defp adopt_character(%Work{} = work, %{"mode" => "create"} = payload, status) do
    with {:ok, %{"name" => _} = attrs} <-
           Character.profile_patch(Map.take(payload, Character.profile_keys())),
         {:ok, char} <-
           %Character{}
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

defmodule NovelPersistence.InteractionRepo do
  @moduledoc """
  工作台会话消息（`interactions` 表）的唯一读写边界。
  保持与既有 SQLite `interactions.content`（JSON map）格式完全兼容。
  """

  import Ecto.Query

  alias NovelFoundation.ID
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.Interaction

  @doc "只取本作品实际重议提交，保留作者手改的来源与发生时点。"
  def reconsideration_submissions(work_id) do
    from(i in Interaction,
      where: i.workspace_id == ^work_id and i.role == "user",
      where:
        fragment("json_extract(?, '$.submission.kind')", i.content) == "adoption_reconsideration",
      select: {i.session_id, i.turn_id, i.content, i.inserted_at}
    )
    |> Repo.all()
    |> Enum.reduce(%{}, fn {session, turn, data, at}, acc ->
      content = Map.put(data, "submitted_at", DateTime.to_iso8601(at))
      Map.update(acc, {work_id, session, turn}, content, fn _ -> :ambiguous end)
    end)
  end

  @doc "Look up the committed author input at its actual session-scoped identity."
  def author_submission({work_id, session_id}, turn_id) do
    rows =
      Interaction
      |> where(
        [i],
        i.workspace_id == ^work_id and i.session_id == ^session_id and
          i.turn_id == ^turn_id and i.role == "user"
      )
      |> limit(2)
      |> Repo.all()

    case rows do
      [] -> nil
      [row] -> row
      _ -> :ambiguous
    end
  end

  @spec record_user_message(map()) :: {:ok, Interaction.t()} | {:error, term()}
  def record_user_message(attrs) when is_map(attrs) do
    if is_nil(author_submission({attrs.work_id, attrs.session_id}, attrs.turn_id)) do
      content =
        attrs
        |> Map.get(:metadata, %{})
        |> stringify_keys()
        |> Map.put("text", attrs.text)

      %Interaction{}
      |> Interaction.changeset(%{
        workspace_id: attrs.work_id,
        session_id: attrs.session_id,
        turn_id: attrs.turn_id,
        role: "user",
        content: content
      })
      |> Repo.insert()
    else
      {:error, :submission_conflict}
    end
  end

  @spec record_turn_result(map()) :: {:ok, Interaction.t()} | {:error, Ecto.Changeset.t()}
  def record_turn_result(attrs) when is_map(attrs) do
    turn_result = stringify_keys(attrs.turn_result)
    text = get_in(turn_result, ["assistant_message", "text"]) || ""

    %Interaction{}
    |> Interaction.changeset(%{
      workspace_id: attrs.work_id,
      session_id: attrs.session_id,
      turn_id: attrs.turn_id || Map.get(turn_result, "turn_id") || ID.unique("turn"),
      role: "assistant",
      content: %{
        "text" => text,
        "turn_result" => turn_result
      }
    })
    |> Repo.insert()
  end

  @doc "Resolve the exact delivered question records inside the owner's existing commit transaction."
  def resolve_author_questions(%{
        work_id: work_id,
        session_id: session_id,
        run_id: run_id,
        parent_turn_ref: turn_id,
        resolutions: resolutions
      }) do
    by_ref = Map.new(resolutions, &{&1["question_ref"], &1})

    rows =
      Interaction
      |> where(
        [i],
        i.workspace_id == ^work_id and i.session_id == ^session_id and
          i.turn_id == ^turn_id and i.role == "assistant"
      )
      |> Repo.all()

    matched =
      for row <- rows,
          %{
            "author_question" =>
              %{"run_id" => ^run_id, "status" => "open", "question_ref" => ref} = question
          } = result <-
            [get_in(row.content, ["turn_result"])],
          resolution = by_ref[ref],
          not is_nil(resolution),
          do: {row, result, question, resolution}

    if MapSet.new(matched, fn {_, _, q, _} -> q["question_ref"] end) !=
         MapSet.new(Map.keys(by_ref)) do
      {:error, :question_changed}
    else
      Enum.reduce_while(matched, {:ok, []}, fn {row, result, question, resolution},
                                               {:ok, saved} ->
        committed_effect =
          NovelPersistence.AdoptionRepository.commit_question_effect!(
            work_id,
            session_id,
            question,
            resolution
          )

        question =
          if committed_effect,
            do: Map.put(question, "committed_candidate_effect", committed_effect),
            else: question

        NovelPersistence.WorkDecisionRepo.commit_reply!(work_id, session_id, resolution, question)

        updated =
          result
          |> Map.put(
            "author_question",
            Map.merge(question, Map.take(resolution, ["status", "close_reason", "submission_id"]))
          )
          |> Map.update("available_actions", [], fn actions ->
            Enum.reject(actions, &(&1["question_ref"] == question["question_ref"]))
          end)

        case row
             |> Ecto.Changeset.change(content: Map.put(row.content, "turn_result", updated))
             |> Repo.update() do
          {:ok, record} -> {:cont, {:ok, [record | saved]}}
          {:error, reason} -> {:halt, {:error, reason}}
        end
      end)
    end
  end

  @doc "Record a real committed author decision in the action's session, not a fictional dialogue turn."
  def record_adoption_decision(
        work_id,
        session_id,
        source,
        entry,
        action_id,
        action_type,
        status,
        extra
      ) do
    fact =
      adoption_resolution_fact(source, entry, status, extra)
      |> Map.merge(%{
        "material_kind" => "committed_action",
        "action_id" => action_id,
        "action_type" => action_type
      })

    record_author_decision(work_id, session_id, action_id, "artifact", fact["artifact_ref"], fact)
  end

  @doc "仅在裁决事务中落下作者本次关注选择，原稿和作品内容不变。"
  def record_candidate_attention(work_id, session_id, %NovelDomain.CandidateAttention{} = choice) do
    record_author_decision(
      work_id,
      session_id,
      choice.action_id,
      "audit_event",
      choice.source.ref,
      NovelDomain.CandidateAttention.record(choice)
    )
  end

  @doc "Latest actual work-wide attention choice; never a candidate resolution."
  def candidate_attentions(work_id, artifact_ref \\ nil) do
    query =
      from(i in Interaction,
        where:
          i.workspace_id == ^work_id and i.role == "system" and i.source_type == "audit_event",
        where:
          fragment("json_extract(?, '$.author_decision.material_kind')", i.content) ==
            "committed_candidate_attention"
      )

    query =
      if is_binary(artifact_ref),
        do: where(query, [i], i.source_ref == ^artifact_ref),
        else: query

    query
    |> order_by([i], asc: i.inserted_at, asc: i.id)
    |> Repo.all()
    |> Enum.reduce(%{}, fn row, latest ->
      fact = row.content["author_decision"]
      ref = fact["artifact_ref"]

      value =
        Map.merge(fact, %{
          "decision_ref" => "interaction:" <> row.id,
          "session_id" => row.session_id
        })

      if fact["revision"] > Map.get(latest[ref] || %{}, "revision", 0) do
        Map.put(latest, ref, value)
      else
        latest
      end
    end)
  end

  @doc "The exact committed deterministic action, for idempotent resubmission."
  def structure_correction(work_id, session_id, action_id) do
    from(i in structure_corrections(work_id, session_id), where: i.turn_id == ^action_id)
    |> Repo.one()
  end

  @doc "Commit a direct author action without inventing an artifact or source turn."
  def record_structure_correction(work_id, session_id, action, effect) do
    fact = %{
      "material_kind" => "committed_structure_correction",
      "action_id" => action["action_id"],
      "action_type" => action["action_type"],
      "target_ref" => action["target_ref"],
      "action" => action,
      "adopted_effect" => stringify_keys(effect)
    }

    record_author_decision(
      work_id,
      session_id,
      action["action_id"],
      "audit_event",
      action["payload"]["slot_ref"],
      fact
    )
  end

  defp structure_corrections(work_id, session_id) do
    from(i in Interaction,
      where:
        i.workspace_id == ^work_id and i.session_id == ^session_id and
          i.role == "system" and i.source_type == "audit_event",
      where:
        fragment("json_extract(?, '$.author_decision.material_kind')", i.content) ==
          "committed_structure_correction"
    )
  end

  def committed_structure_corrections(work_id, session_id, delivered_refs) do
    structure_corrections(work_id, session_id)
    |> order_by([i], asc: i.inserted_at, asc: i.id)
    |> Repo.all()
    |> Enum.flat_map(fn row ->
      ref = "interaction:#{row.id}"

      if ref in delivered_refs do
        []
      else
        fact = row.content["author_decision"] |> Map.delete("action")

        [
          Map.merge(fact, %{
            "decision_ref" => ref,
            "decision_id" => row.id,
            "work_id" => row.workspace_id,
            "session_id" => row.session_id,
            "occurred_at" => DateTime.to_iso8601(row.inserted_at)
          })
        ]
      end
    end)
  end

  @doc "最近一次实际作者输入或作品操作。只打开书或回看对话不产生创作记录。"
  def last_creation(work) do
    from(i in Interaction,
      where: i.workspace_id == ^work,
      where:
        i.role == "user" or
          (i.role == "system" and i.source_type in ["audit_event", "artifact"] and
             not is_nil(fragment("json_extract(?, '$.author_decision')", i.content))),
      select: max(i.inserted_at)
    )
    |> Repo.one()
  end

  def profile_submission(work, session, key) do
    Repo.get_by(Interaction,
      workspace_id: work,
      session_id: session,
      role: "system",
      source_type: "audit_event",
      turn_id: key
    )
  end

  def record_profile_edit(session, edit, before, updated) do
    fact = NovelDomain.WorkProfileEdit.record(edit, before, updated)

    record_author_decision(
      session.work_id,
      session.id,
      edit.key,
      "audit_event",
      "work:" <> session.work_id,
      fact
    )
  end

  defp record_author_decision(work_id, session_id, action_id, source_type, source_ref, fact) do
    %Interaction{}
    |> Interaction.changeset(%{
      workspace_id: work_id,
      session_id: session_id,
      turn_id: action_id,
      role: "system",
      source_type: source_type,
      source_ref: source_ref,
      content: %{"author_decision" => fact}
    })
    |> Repo.insert()
    |> NovelPersistence.WorkReviewQueue.record()
  end

  @doc "The actual stored resolution; absent action metadata must remain unknown."
  def adoption_resolution_fact(source, entry, status, extra) do
    %{
      "material_kind" => "recorded_resolution",
      "work_id" => source.workspace_id,
      "artifact_ref" => "artifact:#{entry["artifact_id"]}",
      "artifact_type" => entry["artifact_type"],
      "title" => entry["title"],
      "source_interaction_id" => source.id,
      "source_session_id" => source.session_id,
      "source_turn_ref" => source.turn_id,
      "source_tool_result_ref" => entry["source_tool_result_ref"],
      "adoption_status" => status
    }
    |> Map.merge(
      Map.take(stringify_keys(extra), ["edited_content", "edited_items", "adopted_effect"])
    )
    |> Map.update("adopted_effect", nil, &Map.drop(&1, ["prose_text"]))
  end

  @doc "Committed actions in this session, plus actions affecting actually supplied proposals."
  def committed_adoption_decisions(work_id, session_id, artifact_refs, delivered_refs) do
    adoption_decisions(work_id)
    |> where([i], i.session_id == ^session_id or i.source_ref in ^artifact_refs)
    |> where([i], i.source_ref not in ^delivered_refs)
    |> decision_facts()
  end

  def adopted_solutions(_, []), do: %{}

  def adopted_solutions(work_id, refs) do
    adoption_decisions(work_id)
    |> where([i], i.source_ref in ^refs)
    |> decision_facts()
    |> Map.new(&{&1["artifact_ref"], &1})
  end

  defp adoption_decisions(work_id) do
    from(i in Interaction,
      where: i.workspace_id == ^work_id and i.role == "system" and i.source_type == "artifact"
    )
  end

  defp decision_facts(query) do
    query
    |> order_by([i], asc: i.inserted_at, asc: i.id)
    |> Repo.all()
    |> Enum.flat_map(fn row ->
      case row.content do
        %{"author_decision" => fact} ->
          [
            Map.merge(fact, %{
              "decision_id" => row.id,
              "material_kind" => "committed_action",
              "work_id" => row.workspace_id,
              "session_id" => row.session_id,
              "occurred_at" => DateTime.to_iso8601(row.inserted_at)
            })
          ]

        _ ->
          []
      end
    end)
  end

  @spec update_artifact_status(Interaction.t(), String.t(), String.t(), map()) ::
          {:ok, Interaction.t(), map()}
          | {:already_resolved, Interaction.t(), map()}
          | {:error, term()}
  def update_artifact_status(%Interaction{} = interaction, artifact_id, new_status, extra \\ %{}) do
    content = interaction.content || %{}
    tr = Map.get(content, "turn_result") || %{}
    adoption = Map.get(tr, "adoption_state") || %{"pending" => [], "resolved" => []}
    pending = Map.get(adoption, "pending", [])
    resolved = Map.get(adoption, "resolved", [])

    case Enum.split_with(pending, &(Map.get(&1, "artifact_id") == artifact_id)) do
      {[entry | _], rest_pending} ->
        updated_entry =
          entry
          |> Map.put("adoption_status", new_status)
          |> Map.merge(stringify_keys(extra))

        updated_actions =
          tr
          |> Map.get("available_actions", [])
          |> Enum.reject(&(Map.get(&1, "target_ref") == artifact_id))

        updated_tr =
          tr
          |> Map.put("adoption_state", %{
            "pending" => rest_pending,
            "resolved" => resolved ++ [updated_entry]
          })
          |> Map.put("available_actions", updated_actions)

        updated_content = Map.put(content, "turn_result", updated_tr)

        case interaction |> Ecto.Changeset.change(content: updated_content) |> Repo.update() do
          {:ok, saved} -> {:ok, saved, updated_tr}
          error -> error
        end

      {[], _} ->
        case Enum.find(resolved, &(Map.get(&1, "artifact_id") == artifact_id)) do
          %{} -> {:already_resolved, interaction, tr}
          nil -> {:error, :artifact_not_found}
        end
    end
  end

  @spec stringify_keys(term()) :: term()
  def stringify_keys(%DateTime{} = dt), do: DateTime.to_iso8601(dt)
  def stringify_keys(%NaiveDateTime{} = dt), do: NaiveDateTime.to_iso8601(dt)
  def stringify_keys(%Decimal{} = d), do: Decimal.to_string(d)

  def stringify_keys(%{__struct__: _} = struct),
    do: struct |> Map.from_struct() |> stringify_keys()

  def stringify_keys(map) when is_map(map) do
    Map.new(map, fn {k, v} -> {to_string(k), stringify_keys(v)} end)
  end

  def stringify_keys(list) when is_list(list), do: Enum.map(list, &stringify_keys/1)

  def stringify_keys(atom) when is_atom(atom) and not is_boolean(atom) and not is_nil(atom),
    do: Atom.to_string(atom)

  def stringify_keys(other), do: other
end

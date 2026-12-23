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

  @doc "本会话曾向这份交付提交的手改。未发送的编辑和其它稿件不在查询范围内。"
  def content_edits(work, session, ref, source) do
    from(i in Interaction,
      where: i.workspace_id == ^work and i.session_id == ^session and i.role == "user",
      where:
        fragment("json_extract(?, '$.submission.content_edit.artifact_ref')", i.content) == ^ref or
          fragment("json_extract(?, '$.submission.prose_edit.artifact_ref')", i.content) == ^ref or
          fragment("json_extract(?, '$.submission.material.candidate_ref')", i.content) == ^ref,
      order_by: [asc: i.inserted_at],
      select: {i.turn_id, i.content}
    )
    |> Repo.all()
    |> Enum.flat_map(fn {turn, %{"submission" => submitted}} ->
      case submitted["content_edit"] || submitted["prose_edit"] || submitted["material"] do
        %{"source_turn_ref" => ^source, "edited_content" => body} = edit when is_binary(body) ->
          [{turn, Map.take(edit, ~w(edited_content edited_chapter_title))}]

        _ ->
          []
      end
    end)
  end

  @doc "按原稿和实际投递查已发送的结构化手改，未发送的编辑只留在本机。"
  def structured_edits(_work, []), do: %{}

  def structured_edits(work, refs) do
    from(i in Interaction,
      where: i.workspace_id == ^work and i.role == "user",
      where:
        fragment("json_extract(?, '$.submission.outline_edit.artifact_ref')", i.content) in ^refs or
          fragment("json_extract(?, '$.submission.profile_edit.artifact_ref')", i.content) in ^refs or
          fragment("json_extract(?, '$.submission.material.candidate_ref')", i.content) in ^refs,
      order_by: [asc: i.inserted_at],
      select: {i.session_id, i.turn_id, i.content}
    )
    |> Repo.all()
    |> Enum.reduce(%{}, fn {session, input_turn, %{"submission" => submitted}}, acc ->
      case submitted["profile_edit"] || submitted["outline_edit"] || submitted["material"] do
        %{"source_turn_ref" => turn, "artifact_ref" => ref, "fields" => fields}
        when is_map(fields) and map_size(fields) > 0 ->
          key = {session, turn, ref}

          source_ref = "author_input:" <> input_turn

          Map.update(
            acc,
            key,
            %{"edited_profile_fields" => fields, "edit_author_input_refs" => [source_ref]},
            fn prior ->
              prior
              |> Map.update("edited_profile_fields", fields, &Map.merge(&1, fields))
              |> Map.update(
                "edit_author_input_refs",
                [source_ref],
                &Enum.uniq(&1 ++ [source_ref])
              )
            end
          )

        %{"source_turn_ref" => turn, "volume_plan" => plan} = input ->
          Map.put(acc, {session, turn, input["artifact_ref"] || input["candidate_ref"]}, %{
            "edited_volume_plan" => plan
          })

        %{"source_turn_ref" => turn, "design_fields" => fields} = input when is_map(fields) ->
          Map.put(acc, {session, turn, input["artifact_ref"] || input["candidate_ref"]}, %{
            "edited_design_fields" => fields
          })

        _ ->
          acc
      end
    end)
  end

  @doc "历史旧人物手改只从实际原题和原话读回；裸属性不是新的写入授权。"
  def legacy_profile_edits(work, rows) do
    bindings =
      for row <- rows,
          %{
            "confirmation_ref" => group,
            "status" => "answered",
            "submission_id" => turn,
            "question_ref" => question,
            "material_refs" => ["artifact:" <> id]
          } = q <-
            [get_in(row.content, ["turn_result", "author_question"])],
          is_binary(group) and is_binary(turn) and is_nil(q["committed_candidate_effect"]),
          %{"target_ref" => ^id, "source_turn_ref" => source, "action_type" => "accept"} <-
            Enum.map(q["options"] || [], & &1["candidate_effect"]),
          into: %{},
          do: {{row.session_id, turn}, {question, source, id}}

    if map_size(bindings) == 0 do
      %{}
    else
      turns = Enum.map(Map.keys(bindings), &elem(&1, 1))

      from(i in Interaction,
        where: i.workspace_id == ^work and i.role == "user" and i.turn_id in ^turns,
        select: {i.session_id, i.turn_id, i.content}
      )
      |> Repo.all()
      |> Enum.reduce(%{}, fn
        {session, turn,
         %{
           "candidate_ref" => "discuss:" <> _,
           "author_question_ref" => question,
           "submission" => %{"profile_edit" => fields}
         }},
        acc
        when is_map(fields) and not is_map_key(fields, "fields") ->
          with {^question, source, id} <- bindings[{session, turn}],
               {:ok, _} <- NovelPersistence.Schemas.Character.profile_patch(fields) do
            Map.put(acc, {session, source, "artifact:" <> id}, %{
              "edited_profile_fields" => fields,
              "edit_author_input_refs" => ["author_input:" <> turn]
            })
          else
            _ -> acc
          end

        _, acc ->
          acc
      end)
    end
  end

  @doc "按已提交的答复回查同书同会话的原题。一条消息答了多题时，不能替其中某句猜题。"
  def answered_topics(_work, []), do: %{}

  def answered_topics(work, inputs) do
    from(a in Interaction,
      join: q in Interaction,
      on:
        q.workspace_id == a.workspace_id and q.session_id == a.session_id and
          fragment("json_extract(?, '$.turn_result.author_question.submission_id')", q.content) ==
            a.turn_id,
      where: a.workspace_id == ^work and a.role == "user" and a.id in ^inputs,
      where: fragment("json_extract(?, '$.submission.kind')", a.content) in ["answer", "steer"],
      where:
        q.role == "assistant" and
          fragment("json_extract(?, '$.turn_result.author_question.status')", q.content) ==
            "answered",
      group_by: a.id,
      select:
        {a.id, count(q.id),
         min(fragment("json_extract(?, '$.turn_result.author_question.question')", q.content))}
    )
    |> Repo.all()
    # 答了多题也保留该输入的占位，不能回退到更早的题面。
    |> Map.new(fn {id, count, topic} -> {id, if(count == 1, do: topic)} end)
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
      adoption_resolution_fact(
        source,
        entry,
        NovelDomain.AuthorActionInput.outcome_for(status),
        extra
      )
      |> Map.merge(%{
        "material_kind" => "committed_action",
        "action_id" => action_id,
        "action_type" => action_type
      })

    record_author_decision(work_id, session_id, action_id, "artifact", fact["artifact_ref"], fact)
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
  def adoption_resolution_fact(source, entry, outcome, extra) do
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
      "outcome" => outcome
    }
    |> Map.merge(
      Map.take(stringify_keys(extra), [
        "edited_content",
        "edited_chapter_title",
        "edited_design_fields",
        "edited_volume_plan",
        "edited_items",
        "adopted_effect",
        "confirmation_ref",
        "author_input_ref"
      ])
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
          |> Map.put("outcome", NovelDomain.AuthorActionInput.outcome_for(new_status))
          |> Map.merge(stringify_keys(extra))

        updated_tr =
          Map.put(tr, "adoption_state", %{
            "pending" => rest_pending,
            "resolved" => resolved ++ [updated_entry]
          })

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

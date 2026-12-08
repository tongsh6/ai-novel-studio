defmodule NovelPersistence.InteractionRepo do
  @moduledoc """
  工作台会话消息（`interactions` 表）的唯一读写边界。
  保持与既有 SQLite `interactions.content`（JSON map）格式完全兼容。
  """

  import Ecto.Query

  alias NovelFoundation.ID
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.Interaction

  @spec record_user_message(map()) :: {:ok, Interaction.t()} | {:error, Ecto.Changeset.t()}
  def record_user_message(attrs) when is_map(attrs) do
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
      adoption_resolution_fact(source, entry, status, extra)
      |> Map.merge(%{
        "material_kind" => "committed_action",
        "action_id" => action_id,
        "action_type" => action_type
      })

    %Interaction{}
    |> Interaction.changeset(%{
      workspace_id: work_id,
      session_id: session_id,
      turn_id: action_id,
      role: "system",
      source_type: "artifact",
      source_ref: fact["artifact_ref"],
      content: %{"author_decision" => fact}
    })
    |> Repo.insert()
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
    Interaction
    |> where(
      [i],
      i.workspace_id == ^work_id and i.role == "system" and i.source_type == "artifact"
    )
    |> where([i], i.session_id == ^session_id or i.source_ref in ^artifact_refs)
    |> where([i], i.source_ref not in ^delivered_refs)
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

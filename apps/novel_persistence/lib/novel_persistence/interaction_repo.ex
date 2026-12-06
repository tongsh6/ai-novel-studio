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

  @spec find_turn_interaction(String.t(), String.t()) :: Interaction.t() | nil
  def find_turn_interaction(work_id, turn_id) when is_binary(work_id) and is_binary(turn_id) do
    Interaction
    |> where([i], i.workspace_id == ^work_id and i.turn_id == ^turn_id and i.role == "assistant")
    |> order_by([i], desc: i.inserted_at, desc: i.id)
    |> limit(1)
    |> Repo.one()
  end

  @spec find_interaction_for_artifact(String.t(), String.t()) :: Interaction.t() | nil
  def find_interaction_for_artifact(work_id, artifact_id)
      when is_binary(work_id) and is_binary(artifact_id) do
    Interaction
    |> where([i], i.workspace_id == ^work_id and i.role == "assistant")
    |> order_by([i], desc: i.inserted_at, desc: i.id)
    |> Repo.all()
    |> Enum.find(fn row ->
      tr = get_in(row.content || %{}, ["turn_result"]) || %{}
      adoption = Map.get(tr, "adoption_state") || %{}
      all_entries = Map.get(adoption, "pending", []) ++ Map.get(adoption, "resolved", [])
      Enum.any?(all_entries, &(Map.get(&1, "artifact_id") == artifact_id))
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

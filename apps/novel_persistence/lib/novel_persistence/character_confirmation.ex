defmodule NovelPersistence.CharacterConfirmation do
  @moduledoc """
  从原题和实际提交还原人物顺序及仍在讨论的手改。已办项以正式裁决为准。
  """
  import Ecto.Query
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Character, Interaction}

  # 首题的顺序是完整范围。等待、停止和重开只改变题目，不改变本次交付。
  def members(rows) do
    for row <- rows,
        %{"confirmation_order" => order, "confirmation_ref" => ref, "question_ref" => ref} <-
          [get_in(row.content, ["turn_result", "author_question"])],
        "artifact:" <> id <- order,
        into: %{},
        do: {{row.session_id, row.turn_id, id}, %{ref: ref, order: order}}
  end

  def project(%{ref: ref, order: order}, entry, discussions) do
    item = "artifact:" <> entry["artifact_id"]
    base = %{"confirmation_ref" => ref, "order" => order, "status" => "undecided"}

    progress =
      case discussions[{ref, item}] do
        nil ->
          base

        {turn, patch} ->
          profile = entry["payload"] |> Map.take(Character.profile_keys()) |> Map.merge(patch)

          Map.merge(base, %{
            "status" => "discussing",
            "author_input_ref" => "author_input:" <> turn,
            "profile" => profile
          })
      end

    Map.put(entry, "character_confirmation", progress)
  end

  # 只从已办结的原题追到讨论输入。关闭、停止和单独提交的其他话语都不能授权写入。
  def discussions(work, rows) do
    questions =
      for row <- rows,
          %{
            "confirmation_ref" => ref,
            "status" => "answered",
            "submission_id" => turn,
            "question_ref" => question,
            "material_refs" => [item]
          } = q <-
            [get_in(row.content, ["turn_result", "author_question"])],
          is_binary(turn) and is_nil(q["committed_candidate_effect"]),
          into: %{},
          do: {{row.session_id, turn}, {ref, item, question}}

    turns = Enum.map(Map.keys(questions), &elem(&1, 1))

    if turns == [] do
      %{}
    else
      inputs =
        from(i in Interaction,
          where: i.workspace_id == ^work and i.role == "user" and i.turn_id in ^turns,
          select: {i.session_id, i.turn_id, i.content}
        )
        |> Repo.all()

      for {session, turn,
           %{"candidate_ref" => "discuss:" <> _, "author_question_ref" => q} = input} <- inputs,
          {ref, item, ^q} <- [questions[{session, turn}]],
          into: %{},
          do: {{ref, item}, {turn, profile_fields(input["submission"]["profile_edit"])}}
    end
  end

  defp profile_fields(%{"fields" => fields}) when is_map(fields), do: fields
  defp profile_fields(fields) when is_map(fields), do: fields
  defp profile_fields(_), do: %{}

  def valid_edit?(patch) when is_map(patch) and map_size(patch) > 0,
    do: match?({:ok, _}, Character.profile_patch(patch))

  def valid_edit?(_), do: false

  def eligible?(%{
        "artifact_type" => "character_seed",
        "payload" => %{"mode" => "create"} = payload,
        "eligible_effects" => choices
      }) do
    is_nil(payload["origin"]) and
      Enum.all?(~w(accept edit_then_accept discard), fn type ->
        Enum.any?(
          choices,
          &(&1["action_type"] == type and &1["enabled"] == true and
              is_nil(&1["discussion_reason"]))
        )
      end)
  end

  def eligible?(_), do: false

  def action!(entry, "discard", nil), do: action!(entry, "discard")

  def action!(entry, "accept", edit) do
    unless eligible?(entry), do: Repo.rollback(:adoption_action_unavailable)

    original = Map.take(entry["payload"], Character.profile_keys())
    profile = Map.merge(entry["character_confirmation"]["profile"] || original, edit || %{})

    if profile == original do
      action!(entry, "accept")
    else
      Map.put(action!(entry, "edit_then_accept"), "payload", %{"profile_edit" => profile})
    end
  end

  def action!(_, _, _), do: Repo.rollback(:question_changed)

  defp action!(entry, kind) do
    Enum.find(entry["eligible_effects"], &(&1["action_type"] == kind and &1["enabled"] == true)) ||
      Repo.rollback(:adoption_action_unavailable)
  end
end

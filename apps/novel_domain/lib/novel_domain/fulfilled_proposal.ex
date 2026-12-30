defmodule NovelDomain.FulfilledProposal do
  @moduledoc "以作者实际完成的效果核对整份提案。只认同一对象的明确值，不推断文字或人物等价。"
  alias NovelDomain.{WorkProfile, WorkProfileEdit}

  @edit WorkProfileEdit.type()
  @ignored ~w(origin author_source)
  @character_fields ~w(role narrative_role name aliases)

  def change(%{"material_kind" => @edit, "after" => fields, "before" => before}) do
    changed(:profile, Map.take(fields, WorkProfile.keys()), before)
  end

  def change(%{
        "adopted_effect" => %{
          "kind" => "work_profile",
          "changes" => %{"before" => before, "after" => after_values}
        }
      }),
      do: changed(:profile, after_values, before)

  def change(%{
        "adopted_effect" => %{
          "kind" => "character",
          "character_id" => id,
          "changes" => %{"before" => before, "after" => values}
        }
      }),
      do: changed({:character, id}, Map.take(values, @character_fields), before)

  def change(_), do: nil

  defp changed(object, fields, before) do
    values = Map.reject(fields, fn {key, value} -> before[key] == value end)
    if map_size(values) > 0, do: {object, values}
  end

  def match(
        %{
          "artifact_type" => "work_profile",
          "payload" => payload,
          "formal_context_basis" => %{"versions" => %{"profile" => version}}
        },
        :profile,
        saved,
        current
      )
      when is_binary(version) do
    source = if payload["origin"] == "author_verbatim", do: :author, else: :model

    with {:ok, fields} <- WorkProfile.changes(Map.drop(payload, @ignored), source),
         proposed = Map.new(fields, fn {k, v} -> {Atom.to_string(k), v} end),
         true <- fulfilled?(proposed, saved, current) do
      %{"kind" => "work_profile", "profile" => proposed}
    else
      _ -> nil
    end
  end

  # 小传含作者可编辑的文字，不能随其他字段一并自动写入。
  def match(
        %{
          "artifact_type" => "character_seed",
          "payload" =>
            %{
              "mode" => "revise",
              "revision" => %{"basis" => %{"ref" => "character:" <> id}},
              "material_basis" => _
            } = payload
        },
        {:character, id},
        saved,
        current
      ) do
    proposed = Map.drop(payload, @ignored ++ ~w(mode revision revision_of material_basis))

    if Map.keys(proposed) -- @character_fields == [] and fulfilled?(proposed, saved, current) do
      %{"kind" => "character", "character_id" => id, "profile" => proposed}
    end
  end

  def match(_, _, _, _), do: nil

  defp fulfilled?(fields, saved, current) do
    Enum.any?(fields, fn {k, v} -> Map.fetch(saved, k) == {:ok, v} end) and
      Enum.all?(fields, fn {k, v} -> Map.fetch(current, k) == {:ok, v} end)
  end
end

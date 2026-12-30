defmodule NovelDomain.CandidateLineage do
  @moduledoc """
  每份交付只关联已核实的真实直接上一稿；不凭同名、文字相同或时间推断关系。
  """
  alias NovelDomain.CandidateVersion, as: Version

  @enforce_keys [:versions, :links]
  defstruct @enforce_keys

  def build(versions) do
    by_ref = Map.new(versions, &{Version.ref(&1), &1})

    links =
      Map.new(versions, fn version ->
        {Version.ref(version), Version.revision_parent(version, by_ref)}
      end)

    %__MODULE__{versions: by_ref, links: links}
  end

  @doc "真实改稿链不会随作者选择单独考虑而变化。"
  def draft_origin(%__MODULE__{} = family, ref) do
    case family.links[ref] do
      nil -> ref
      parent -> draft_origin(family, parent)
    end
  end

  def describe(%__MODULE__{} = family, version, entry) do
    case family.links[Version.ref(version)] do
      nil ->
        entry

      parent ->
        source = Version.description(family.versions[parent])

        source =
          case version do
            %{kind: :character_profile, revision: %{"edit_source" => %{"kind" => kind}}}
            when kind in ["original", "submitted_edit"] ->
              Map.put(source, "version_kind", kind)

            _ ->
              source
          end

        Map.put(entry, "revision_source", source)
    end
  end

  @doc "先按真实来路分组，组内按交付次序编号。对话、档案和模型均用此号，操作只按原件定位。"
  def number_drafts(entries, %{versions: versions} = lineage) do
    numbers =
      entries
      |> Enum.filter(fn entry ->
        ref = Version.reference(entry["artifact_id"])

        match?(%Version{kind: :prose, text: text} when is_binary(text), versions[ref]) or
          match?(
            %Version{kind: kind} when kind in [:volume_plan, :character_profile],
            versions[ref]
          )
      end)
      |> Enum.group_by(
        &draft_origin(
          lineage,
          Version.reference(&1["artifact_id"])
        )
      )
      |> Enum.flat_map(fn {origin, group} ->
        group
        |> Enum.sort_by(&{&1["source_delivered_at"], &1["artifact_id"]})
        |> Enum.with_index(1)
        |> Enum.map(fn {entry, index} ->
          {entry["artifact_id"], %{"draft_origin" => origin, "draft_number" => index}}
        end)
      end)
      |> Map.new()

    Enum.map(entries, fn entry ->
      case numbers[entry["artifact_id"]] do
        nil -> entry
        identity -> Map.merge(entry, identity)
      end
    end)
  end
end

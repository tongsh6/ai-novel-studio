defmodule NovelDomain.CandidateLineage do
  @moduledoc """
  每份交付只跟随已核实或作者明确选择的上一稿。讨论起点、可比较原稿
  不自动归组；沿采纳稿回查时只向前走，不访问旁支。
  """
  alias NovelDomain.CandidateVersion, as: Version
  alias NovelDomain.CandidateVersion.Edit

  @enforce_keys [:versions, :links]
  defstruct @enforce_keys

  def build(versions, submissions) do
    by_ref = Map.new(versions, &{Version.ref(&1), &1})

    edits =
      for {key, record} <- submissions,
          %Edit{} = edit <- [Version.submission(key, record)],
          %Version{source: source} <- [by_ref[edit.source.ref]],
          source == edit.source,
          do: edit

    requests = Map.new(edits, &{&1.request, &1})
    by_text = edits |> Enum.reject(&is_nil(&1.text)) |> Enum.group_by(&edit_key/1)

    links =
      Map.new(versions, fn version ->
        ref = Version.ref(version)
        link = relation(version, by_ref, requests, by_text)
        {ref, link}
      end)

    %__MODULE__{versions: by_ref, links: links}
  end

  defp edit_key(%Edit{request: {{_, session, _}, _, _}, text: text}), do: {session, text}

  defp relation(version, versions, requests, by_text) do
    cond do
      parent = Version.revision_parent(version, versions) ->
        {:revision_source, parent}

      edit = requests[version.request] ->
        parent = edit.source.ref

        kind =
          if Version.carries?(version, versions[parent], edit),
            do: :revision_source,
            else: :discussion_source

        {kind, parent}

      is_binary(version.text) ->
        comparison(
          version,
          versions,
          Map.get(by_text, {version.source.session, version.text}, [])
        )

      true ->
        nil
    end
  end

  # 追问后的新回合没有原重议授权，只能提示作者比较唯一吻合的手改。
  defp comparison(version, versions, edits) do
    matches =
      for edit <- edits,
          edit.at < version.delivered,
          parent = edit.source.ref,
          Version.carries?(version, versions[parent], edit),
          uniq: true,
          do: parent

    case matches do
      [parent] -> {:comparison_source, parent}
      _ -> nil
    end
  end

  @doc "真实改稿链不会随作者选择单独考虑而变化。"
  def draft_origin(%__MODULE__{} = family, ref) do
    case family.links[ref] do
      {:revision_source, parent} -> draft_origin(family, parent)
      _ -> ref
    end
  end

  def describe(%__MODULE__{} = family, version, entry) do
    case family.links[Version.ref(version)] do
      nil ->
        entry

      {kind, parent} ->
        Map.put(entry, Atom.to_string(kind), Version.description(family.versions[parent]))
    end
  end

  @doc "先按真实来路分组，组内按交付次序编号。对话、档案和模型均用此号，操作只按原件定位。"
  def number_drafts(entries, %{versions: versions} = lineage) do
    numbers =
      entries
      |> Enum.filter(fn entry ->
        ref = Version.reference(entry["artifact_id"])

        match?(%Version{kind: :prose, text: text} when is_binary(text), versions[ref]) or
          match?(%Version{kind: :volume_plan}, versions[ref])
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

defmodule NovelDomain.CandidateLineage do
  @moduledoc """
  每份交付只跟随已核实或作者明确选择的上一稿。讨论起点、可比较原稿
  不自动归组；沿采纳稿回查时只向前走，不访问旁支。
  """
  alias NovelDomain.CandidateVersion, as: Version
  alias NovelDomain.CandidateVersion.Edit

  defmodule Link do
    @moduledoc "来历是交付事实。是否放在一起比较由作者决定，不能改变来历。"
    @enforce_keys [:kind, :parent, :together]
    defstruct @enforce_keys
  end

  @enforce_keys [:versions, :links]
  defstruct @enforce_keys

  def build(versions, submissions, focus) do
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
        {ref, apply_choice(link, Map.fetch!(focus, ref).comparison)}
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

  defp apply_choice(nil, _), do: nil

  defp apply_choice({kind, parent}, choice) do
    together =
      case choice do
        {^parent, selected} when kind != :discussion_source -> selected
        _ -> kind == :revision_source
      end

    %Link{kind: kind, parent: parent, together: together}
  end

  @doc "拆开或合看只在另有当前稿可比较时有意义。跟随这条写法的后续稿一起移动。"
  def comparison_links(family, active) do
    counts = Enum.reduce(active, %{}, &count_branch(family, &1, &2))

    for ref <- active,
        %Link{kind: kind, parent: parent, together: together} = link <- [family.links[ref]],
        kind != :discussion_source,
        group_size = Map.get(counts, group(family, parent), 0),
        branch_size = if(together, do: counts[ref], else: 0),
        group_size > branch_size,
        into: %{},
        do: {ref, link}
  end

  defp count_branch(family, ref, counts) do
    counts = Map.update(counts, ref, 1, &(&1 + 1))

    case family.links[ref] do
      %Link{together: true, parent: parent} -> count_branch(family, parent, counts)
      _ -> counts
    end
  end

  @doc "真实改稿链不会随作者选择单独考虑而变化。"
  def draft_origin(%__MODULE__{} = family, ref) do
    case family.links[ref] do
      %Link{kind: :revision_source, parent: parent} -> draft_origin(family, parent)
      _ -> ref
    end
  end

  defp group(%__MODULE__{} = family, ref) do
    case family.links[ref] do
      %Link{together: true, parent: parent} -> group(family, parent)
      _ -> ref
    end
  end

  defp ancestors(%__MODULE__{} = family, ref) do
    case family.links[ref] do
      %Link{kind: :revision_source, together: true, parent: parent} ->
        [parent | ancestors(family, parent)]

      _ ->
        []
    end
  end

  def describe(%__MODULE__{} = family, version, entry) do
    ref = Version.ref(version)
    projected = Map.put(entry, "decision_group_ref", group(family, ref))

    case family.links[ref] do
      nil ->
        projected

      %Link{kind: kind, parent: parent} ->
        Map.put(projected, Atom.to_string(kind), Version.description(family.versions[parent]))
    end
  end

  def solutions(%__MODULE__{} = family, decisions) do
    for {id, receipt} <- decisions,
        version = family.versions[id],
        solution = Version.solution(version, receipt),
        parent <- possible_originals(family, id),
        Version.can_close?(version, family.versions[parent]),
        reduce: %{} do
      result -> Map.update(result, parent, [solution], &[solution | &1])
    end
  end

  defp possible_originals(family, id) do
    case family.links[id] do
      %Link{kind: :revision_source} -> ancestors(family, id)
      %Link{kind: :discussion_source, parent: parent} -> [parent]
      _ -> []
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

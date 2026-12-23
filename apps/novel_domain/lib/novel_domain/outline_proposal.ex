defmodule NovelDomain.OutlineProposal do
  @moduledoc """
  组合创作设计和明确结构提案。设计只修改实际内容对象；
  所有位置、创建、挂接和改名都由同一 StructureProposal 承担。
  """
  alias NovelDomain.{DeliveredFieldEdit, Outline, StructureProposal, WorkStructure}
  alias NovelFoundation.ID
  import NovelDomain.OutlineInput

  @version "outline-candidate/v4"
  def candidate_version, do: @version

  def candidate?(%{"schema_version" => @version, "basis" => basis} = payload)
      when is_list(basis) do
    Enum.all?(basis, &is_map/1) and
      (is_nil(payload["structure"]) or StructureProposal.candidate?(payload["structure"]))
  end

  def candidate?(_), do: false

  def qualified_candidate?(payload) do
    candidate?(payload) and
      Enum.all?(payload["basis"], fn
        %{"observation_refs" => refs} when is_list(refs) ->
          Enum.all?(refs, &(is_binary(&1) and String.starts_with?(&1, "observation:")))

        _ ->
          false
      end) and
      (is_nil(payload["structure"]) or
         StructureProposal.qualified_candidate?(payload["structure"]))
  end

  @doc "只比较已核实的纯章设计。保留目标、版本、顺序和全部改动，原稿的取证引用和拟建身份不变。"
  def chapter_design_identity(
        %{"designs" => [_ | _] = edits, "basis" => [_ | _] = basis} = payload
      )
      when not is_map_key(payload, "structure") and not is_map_key(payload, "main_outline") do
    if qualified_candidate?(payload) and
         Enum.all?(edits, &match?(%{"target_ref" => "chapter:" <> _}, &1)) and
         Enum.all?(
           basis,
           &match?(%{"source_version" => v, "observation_refs" => [_ | _]} when is_binary(v), &1)
         ) do
      versions = Enum.map(basis, &Map.delete(&1, "observation_refs"))
      %{payload | "basis" => versions, "designs" => Enum.map(edits, &chapter_edit/1)}
    end
  end

  def chapter_design_identity(_), do: nil

  # Only freshly allocated scene IDs vary on retry. Updates, deletes and anchors keep their refs.
  defp chapter_edit(%{"plan_direction" => %{"scene_plans" => scenes}} = edit) do
    put_in(
      edit,
      ["plan_direction", "scene_plans"],
      Enum.map(scenes, fn
        %{"mode" => "create"} = scene -> Map.delete(scene, "target_ref")
        scene -> scene
      end)
    )
  end

  defp chapter_edit(edit), do: edit

  def prepare(state, args, allocate \\ &ID.uuid/0) do
    with :ok <- WorkStructure.validate(state),
         {:ok, structure} <- prepare_structure(state, args, allocate) do
      plan(state, args, structure, {:new, allocate})
    end
  end

  def replay(state, payload) do
    with true <- candidate?(payload) || {:error, :invalid_outline_candidate},
         :ok <- WorkStructure.validate(state),
         true <-
           Enum.all?(payload["basis"], fn item ->
             Outline.owner_version(state, item["target_ref"]) == {:ok, item["source_version"]}
           end) || {:error, :outline_basis_stale},
         {:ok, structure} <- replay_structure(state, payload["structure"]),
         args <- Map.take(payload, ~w(title main_outline designs)),
         {:ok, %{payload: normalized} = result} <- plan(state, args, structure, :stored),
         true <-
           normalized["basis"] == Enum.map(payload["basis"], &Map.drop(&1, ["observation_refs"])) ||
             {:error, :outline_basis_stale},
         true <-
           Map.take(normalized, ~w(title main_outline designs)) ==
             Map.take(payload, ~w(title main_outline designs)) ||
             {:error, :invalid_outline_candidate} do
      {:ok, result}
    else
      {:ok, :no_change} -> {:error, :outline_basis_stale}
      {:error, _} = error -> error
      _ -> {:error, :invalid_outline_candidate}
    end
  end

  @doc "Actual delivered design values, using the existing outline field vocabulary."
  def editable_fields(payload) do
    if qualified_candidate?(payload) do
      main = design_fields(payload, ["main_outline"], :main, "全书大纲")

      designs =
        payload
        |> Map.get("designs", [])
        |> Enum.with_index()
        |> Enum.flat_map(fn {design, index} ->
          path = ["designs", index]
          label = "设计 #{index + 1}"

          cond do
            Map.has_key?(design, "blueprint") ->
              design_fields(payload, path ++ ["blueprint"], :volume, label <> " · 卷")

            true ->
              scalar_fields(payload, path, ["summary"], label, []) ++
                design_fields(payload, path ++ ["plan_direction"], :chapter, label <> " · 章")
          end
        end)

      structure =
        if is_map(payload["structure"]),
          do:
            Enum.map(
              StructureProposal.editable_fields(payload["structure"]),
              &Map.update!(&1, "id", fn id -> "structure/" <> id end)
            ),
          else: []

      main ++ designs ++ structure
    else
      []
    end
  end

  def edit_fields(state, payload, edits) do
    with true <- qualified_candidate?(payload) || {:error, :invalid_outline_candidate},
         {:ok, _} <- replay(state, payload),
         {:ok, edited} <- DeliveredFieldEdit.apply(payload, editable_fields(payload), edits),
         {:ok, edited} <- refresh_structure(state, edited),
         {:ok, %{payload: normalized}} <- replay(state, edited) do
      {:ok, Map.merge(edited, Map.take(normalized, ~w(preview structure_changes)))}
    end
  end

  defp refresh_structure(state, %{"structure" => structure} = payload) do
    with {:ok, refreshed} <- StructureProposal.refresh_edited(state, structure) do
      {:ok, %{payload | "structure" => refreshed}}
    end
  end

  defp refresh_structure(_, payload), do: {:ok, payload}

  defp design_fields(payload, path, type, label) do
    case value_at(payload, path) do
      design when is_map(design) ->
        scalar_fields(payload, path, Outline.fields(type), label, []) ++
          Enum.flat_map(Outline.node_specs(type), fn {key, {prefix, fields}} ->
            node_path = path ++ [key]

            design
            |> Map.get(key, [])
            |> Enum.with_index()
            |> Enum.flat_map(fn {node, index} ->
              if node["mode"] == "delete" do
                []
              else
                path = node_path ++ [index]
                label = label <> " · " <> Outline.label(key) <> " #{index + 1}"

                scalar_fields(
                  payload,
                  path,
                  List.delete(fields, "chapters"),
                  label,
                  [Outline.required_node_field(prefix)]
                ) ++
                  chapter_fields(payload, path, node, label)
              end
            end)
          end)

      _ ->
        []
    end
  end

  defp scalar_fields(payload, path, keys, label, required) do
    parent = value_at(payload, path) || %{}

    for key <- keys, Map.has_key?(parent, key) do
      DeliveredFieldEdit.field(payload, path ++ [key], label <> " · " <> Outline.label(key),
        nullable: key not in required
      )
    end
  end

  defp chapter_fields(payload, path, node, label) do
    for {_, index} <- Enum.with_index(Map.get(node, "chapters", [])) do
      DeliveredFieldEdit.field(
        payload,
        path ++ ["chapters", index],
        label <> " · 第 #{index + 1} 章"
      )
    end
  end

  defp value_at(payload, path) do
    Enum.reduce(path, payload, fn
      index, list when is_list(list) and is_integer(index) -> Enum.at(list, index)
      key, map when is_map(map) -> Map.get(map, key)
      _, _ -> nil
    end)
  end

  @doc "一卷分章规划在整书设计内占一个节点。每一章是该版的有序文字，不是正式章或位置。"
  def volume_plan(%{"main_outline" => %{"volume_plans" => [plan]} = main} = payload)
      when map_size(main) == 2 and not is_map_key(payload, "structure") and
             not is_map_key(payload, "designs"),
      do: Map.take(plan, ~w(title chapters))

  def volume_plan(_), do: nil

  def edit_volume(payload, %{"title" => title, "chapters" => chapters} = edit)
      when map_size(edit) == 2 and is_list(chapters) do
    with %{"chapters" => original} <- volume_plan(payload),
         true <-
           length(chapters) == length(original) and
             Enum.all?([title | chapters], &(is_binary(&1) and String.trim(&1) != "")) do
      updated =
        update_in(payload, ["main_outline", "volume_plans"], fn [plan] ->
          [Map.merge(plan, edit)]
        end)

      {:ok, Map.put(updated, "title", title)}
    else
      _ -> {:error, :invalid_volume_plan}
    end
  end

  def edit_volume(_, _), do: {:error, :invalid_volume_plan}

  defp prepare_structure(state, args, allocate) when is_map(args) do
    case Map.fetch(args, "structure") do
      :error ->
        {:ok, nil}

      {:ok, input} ->
        case StructureProposal.prepare(state, input, allocate) do
          {:ok, :no_change} -> {:ok, nil}
          {:ok, plan} -> {:ok, plan}
          error -> error
        end
    end
  end

  defp prepare_structure(_, _, _), do: {:error, :invalid_outline_candidate}

  defp replay_structure(_state, nil), do: {:ok, nil}

  defp replay_structure(state, payload) do
    with {:ok, plan} <- StructureProposal.replay(state, payload),
         do: {:ok, Map.put(plan, :payload, payload)}
  end

  defp plan(before, args, structure, allocator) do
    try do
      keys!(args, ~w(title main_outline designs structure), "outline")

      ensure!(
        structure != nil or Map.has_key?(args, "structure") or Map.has_key?(args, "main_outline") or
          Map.has_key?(args, "designs"),
        :invalid_outline_structure,
        "outline"
      )

      if Map.has_key?(args, "title"), do: text!(args["title"], "outline.title")

      staged = if structure, do: structure.next, else: before
      staged = normalize_design_fields(staged)
      {next, root, main_changes} = main_plan(staged, args, allocator)
      {next, root, design_changes} = designs_plan(next, root, args, structure, allocator)
      changes = main_changes ++ design_changes

      if changes == [] and is_nil(structure) do
        {:ok, :no_change}
      else
        basis =
          for change <- changes,
              {:ok, version} <- [Outline.owner_version(before, change.ref)],
              do: %{"target_ref" => change.ref, "source_version" => version}

        structural = if structure, do: StructureProposal.effect(before, structure)

        preview =
          Enum.reject(
            [if(structural, do: structural.preview), preview(root, changes)],
            &(&1 in [nil, ""])
          )
          |> Enum.join("\n\n")

        payload =
          root
          |> Map.put("schema_version", @version)
          |> Map.put("basis", basis)
          |> Map.put("preview", preview)
          |> Map.put(
            "structure_changes",
            if(structural, do: structural.structure_changes, else: [])
          )

        payload =
          if structure, do: Map.put(payload, "structure", structure.payload), else: payload

        {:ok, %{payload: payload, next: next, changes: changes}}
      end
    catch
      {:outline_error, code, path} -> {:error, {code, path}}
    end
  end

  # Structure creates only identity/name; nullable design values retain the
  # same meaning for newly created and existing objects.
  defp normalize_design_fields(s) do
    s
    |> Map.update!(:volumes, &Enum.map(&1, fn v -> Map.put_new(v, :blueprint, nil) end))
    |> Map.update!(
      :chapters,
      &Enum.map(&1, fn c -> Map.merge(%{summary: nil, plan_direction: nil}, c) end)
    )
  end

  defp main_plan(s, args, a) do
    root = Map.take(args, ["title"])

    case Map.fetch(args, "main_outline") do
      :error ->
        {s, root, []}

      {:ok, raw} ->
        keys!(raw, ["target_ref" | Outline.patch_fields(:main)], "main_outline")
        ref = Outline.main_ref(s)
        ensure!(raw["target_ref"] == ref, :outline_target_unavailable, "main_outline.target_ref")
        old = s.main_outline || %{}

        {data, patch} =
          Outline.patch(:main, old, Map.delete(raw, "target_ref"), a, "main_outline")

        changes =
          if old == data,
            do: [],
            else: [
              %{kind: :main, ref: ref, mode: :update, before: old, after: data, label: "全书大纲"}
            ]

        {%{s | main_outline: data},
         Map.put(root, "main_outline", Map.put(patch, "target_ref", ref)), changes}
    end
  end

  defp designs_plan(s, root, args, structure, a) do
    case Map.fetch(args, "designs") do
      :error ->
        {s, root, []}

      {:ok, items} ->
        array!(items, "designs")
        locals = if structure, do: Map.get(structure, :local_refs, %{}), else: %{}

        {next, normalized, changes, _} =
          Enum.reduce(Enum.with_index(items), {s, [], [], MapSet.new()}, fn {item, i},
                                                                            {acc, norm, changes,
                                                                             seen} ->
            path = "designs[#{i}]"
            ensure!(is_map(item), :invalid_outline_structure, path)
            ref = design_ref!(item["target_ref"], locals, path)
            ensure!(!MapSet.member?(seen, ref), :duplicate_outline_target, path)
            {next, normalized, change} = patch_object(acc, item, ref, a, path)

            {next, [normalized | norm], if(change, do: [change | changes], else: changes),
             MapSet.put(seen, ref)}
          end)

        {next, Map.put(root, "designs", Enum.reverse(normalized)), Enum.reverse(changes)}
    end
  end

  defp design_ref!("local:" <> key, locals, path) do
    case locals[key] do
      {:volume, id} -> "volume_blueprint:" <> id
      {:chapter, id} -> "chapter:" <> id
      _ -> fail!(:outline_target_unavailable, path)
    end
  end

  defp design_ref!(ref, _, path) do
    ensure!(is_binary(ref), :outline_target_unavailable, path)
    ref
  end

  defp patch_object(s, raw, ref, a, path) do
    case Outline.owner(s, ref) do
      {:ok, %{type: :volume}} ->
        keys!(raw, ~w(target_ref blueprint), path)
        ensure!(Map.has_key?(raw, "blueprint"), :invalid_outline_structure, path)
        id = ref_id!(ref, "volume_blueprint", path)
        old = active!(s.volumes, id, path)

        {data, patch} =
          Outline.patch(:volume, old.blueprint || %{}, raw["blueprint"], a, path <> ".blueprint")

        updated = %{old | blueprint: data}
        change = change(:volume, ref, old, updated)

        {%{s | volumes: replace(s.volumes, updated)},
         %{"target_ref" => ref, "blueprint" => patch}, change}

      {:ok, %{type: :chapter}} ->
        keys!(raw, ~w(target_ref summary plan_direction), path)

        ensure!(
          Map.has_key?(raw, "summary") or Map.has_key?(raw, "plan_direction"),
          :invalid_outline_structure,
          path
        )

        id = ref_id!(ref, "chapter", path)
        old = active!(s.chapters, id, path)

        {updated, normalized} =
          if Map.has_key?(raw, "summary") do
            value = scalar!(raw["summary"], path <> ".summary")
            {%{old | summary: value}, %{"target_ref" => ref, "summary" => value}}
          else
            {old, %{"target_ref" => ref}}
          end

        {updated, normalized} =
          if Map.has_key?(raw, "plan_direction") do
            {data, patch} =
              Outline.patch(
                :chapter,
                old.plan_direction || %{},
                raw["plan_direction"],
                a,
                path <> ".plan_direction"
              )

            {%{updated | plan_direction: data}, Map.put(normalized, "plan_direction", patch)}
          else
            {updated, normalized}
          end

        change = change(:chapter, ref, old, updated)
        {%{s | chapters: replace(s.chapters, updated)}, normalized, change}

      _ ->
        fail!(:outline_target_unavailable, path)
    end
  end

  defp active!(rows, id, path) do
    case Enum.find(rows, &(&1.id == id and &1.status != "ARCHIVED")) do
      nil -> fail!(:outline_target_unavailable, path)
      row -> row
    end
  end

  defp change(kind, ref, old, updated) do
    change = %{
      kind: kind,
      ref: ref,
      mode: :update,
      before: old,
      after: updated,
      label: updated.title
    }

    if Outline.design_changed?(change), do: change
  end

  def effects(changes) do
    Enum.flat_map(changes, fn c ->
      [%{target_ref: c.ref, mode: c.mode} | Outline.node_effects(c)]
    end)
  end

  defp preview(root, changes) do
    case volume_plan(root) do
      nil -> preview_changes(changes)
      plan -> Outline.render_design(%{"volume_plans" => [plan]})
    end
  end

  defp preview_changes(changes) do
    Enum.map_join(changes, "\n\n", fn c ->
      {before, after_data} =
        case c.kind do
          :main -> {c.before, c.after}
          :volume -> {c.before.blueprint || %{}, c.after.blueprint || %{}}
          :chapter -> {Outline.chapter_design(c.before), Outline.chapter_design(c.after)}
        end

      before = Outline.design_content(before, c.kind)
      after_data = Outline.design_content(after_data, c.kind)
      keys = (Map.keys(before) ++ Map.keys(after_data)) |> Enum.uniq() |> Enum.sort()

      detail =
        Enum.map_join(Enum.filter(keys, &(before[&1] != after_data[&1])), "\n", fn key ->
          old =
            if Map.has_key?(before, key),
              do: Outline.render_design(Map.take(before, [key])),
              else: "尚未规划"

          new =
            if Map.has_key?(after_data, key),
              do: Outline.render_design(Map.take(after_data, [key])),
              else: "撤销该项设计"

          "#{Outline.label(key)}：\n原：#{old}\n拟：#{new}"
        end)

      "拟修改设计：#{c.label}\n#{detail}"
    end)
  end

  defp replace(rows, row), do: Enum.map(rows, &if(&1.id == row.id, do: row, else: &1))
end

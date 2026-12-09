defmodule NovelDomain.Outline do
  @moduledoc """
  B93 design/structure proposal semantics. Pure planning against the actual work
  snapshot; no IO, no author decision and no identity guessed from position.
  """
  alias NovelFoundation.ID

  @main ~w(synopsis core_conflict ending)
  @volume ~w(goal_conflict arc_stage map_boundary subplots_start subplots_advance subplots_close climaxes payoff_density buffers new_characters new_settings new_maps)
  @chapter ~w(chapter_role plot_progress character_change information_release foreshadowing_action emotion opening_hook ending_hook word_count_and_scenes)
  @scene ~w(title goal agendas emotion opposition turn consequence reader_learns protagonist_learns remains_hidden surface_topic hidden_conflict sensory)
  @version "outline-candidate/v2"
  @labels %{
    "synopsis" => "主线走向",
    "core_conflict" => "核心冲突",
    "ending" => "结局意向",
    "plot_points" => "剧情节点",
    "revelation_order" => "信息揭示",
    "scene_plans" => "场景规划",
    "summary" => "章纲",
    "goal_conflict" => "本卷目标冲突",
    "arc_stage" => "人物弧光",
    "map_boundary" => "舞台边界",
    "subplots_start" => "启动支线",
    "subplots_advance" => "推进支线",
    "subplots_close" => "收束支线",
    "climaxes" => "高潮",
    "payoff_density" => "节奏",
    "buffers" => "缓冲",
    "new_characters" => "新人物",
    "new_settings" => "新设定",
    "new_maps" => "新地图",
    "chapter_role" => "章节功能",
    "plot_progress" => "情节推进",
    "character_change" => "人物变化",
    "information_release" => "信息释放",
    "foreshadowing_action" => "伏笔",
    "emotion" => "情绪",
    "opening_hook" => "开篇钩子",
    "ending_hook" => "结尾钩子",
    "word_count_and_scenes" => "篇幅与场次意向",
    "title" => "标题",
    "goal" => "目标",
    "agendas" => "人物目的",
    "opposition" => "阻力",
    "turn" => "转折",
    "consequence" => "后果",
    "reader_learns" => "读者获知",
    "protagonist_learns" => "主角获知",
    "remains_hidden" => "仍隐瞒",
    "surface_topic" => "表面话题",
    "hidden_conflict" => "隐性冲突",
    "sensory" => "感官"
  }

  def candidate_version, do: @version
  def candidate?(%{"schema_version" => @version, "basis" => basis}) when is_list(basis), do: true
  def candidate?(_), do: false

  def main_ref(snapshot), do: "main_outline:" <> snapshot.work_id
  def structure_ref, do: "archive:structure"

  def schema do
    nodes = fn fields ->
      array(
        object(
          Map.merge(text_fields(fields), %{
            "mode" => enum(~w(create update delete)),
            "target_ref" => string(),
            "after_ref" => nullable(string())
          }),
          ["mode"]
        )
      )
    end

    main =
      Map.merge(text_fields(@main), %{
        "target_ref" => string(),
        "plot_points" => nodes.(["content"]),
        "revelation_order" => nodes.(["content"])
      })

    chapter =
      object(
        %{
          "mode" => enum(~w(create update)),
          "target_ref" => string(),
          "title" => string(),
          "position" => object(%{"kind" => enum(["last"])}, ["kind"]),
          "summary" => nullable(string()),
          "plan_direction" =>
            object(Map.put(text_fields(@chapter), "scene_plans", nodes.(@scene)))
        },
        ["mode"]
      )

    volume =
      object(
        %{
          "mode" => enum(~w(bind create)),
          "target_ref" => string(),
          "title" => string(),
          "seq" => %{"type" => "integer", "minimum" => 1},
          "blueprint" => object(text_fields(@volume)),
          "chapters" => array(chapter)
        },
        ["mode"]
      )

    object(%{
      "title" => string(),
      "main_outline" => object(main, ["target_ref"]),
      "volumes" => array(volume)
    })
  end

  defp object(properties, required \\ []),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  defp string, do: %{"type" => "string", "minLength" => 1}
  defp nullable(s), do: %{"anyOf" => [s, %{"type" => "null"}]}
  defp enum(values), do: %{"type" => "string", "enum" => values}
  defp array(items), do: %{"type" => "array", "items" => items, "minItems" => 1}
  defp text_fields(keys), do: Map.new(keys, &{&1, nullable(string())})

  # This is the exact structure basis, independent of unrelated prose or design.
  def structure_version(s) do
    hash(
      {s.work_id, Enum.map(s.volumes, &Map.take(&1, [:id, :seq, :title, :status])),
       Enum.map(s.chapters, &Map.take(&1, [:id, :volume_id, :seq, :title, :status]))}
    )
  end

  def owner(s, ref) do
    cond do
      ref == main_ref(s) ->
        {:ok,
         %{
           ref: ref,
           label: "全书大纲",
           data: s.main_outline || %{},
           identity: {s.work_id, :main_outline},
           type: :main
         }}

      is_binary(ref) and String.starts_with?(ref, "volume_blueprint:") ->
        case Enum.find(s.volumes, &("volume_blueprint:" <> &1.id == ref)) do
          nil ->
            {:error, :outline_target_unavailable}

          v ->
            {:ok,
             %{
               ref: ref,
               label: v.title,
               data: v.blueprint || %{},
               identity: {s.work_id, v.id, v.seq, v.title, v.status},
               type: :volume
             }}
        end

      is_binary(ref) and String.starts_with?(ref, "chapter:") ->
        case Enum.find(s.chapters, &("chapter:" <> &1.id == ref)) do
          nil ->
            {:error, :outline_target_unavailable}

          c ->
            {:ok,
             %{
               ref: ref,
               label: c.title,
               data: Map.put(c.plan_direction || %{}, "summary", c.summary),
               identity: {s.work_id, c.id, c.volume_id, c.seq, c.title},
               type: :chapter,
               parent_ref: "volume:" <> c.volume_id
             }}
        end

      true ->
        {:error, :outline_target_unavailable}
    end
  end

  def owner_version(s, ref) do
    with {:ok, o} <- owner(s, ref), do: {:ok, hash({o.identity, o.data})}
  end

  def material(s, ref) do
    case owner(s, ref) do
      {:ok, o} ->
        {:ok, version} = owner_version(s, ref)
        data = design_content(o.data, o.type)
        text = render_design(data, true)
        parent = if o[:parent_ref], do: "所属卷：#{o.parent_ref}\n", else: ""

        {:ok,
         %{
           ref: ref,
           owner_ref: ref,
           label: o.label,
           version: version,
           design_state: if(map_size(data) == 0, do: "absent", else: "present"),
           text: parent <> if(text == "", do: "尚未规划。", else: text)
         }}

      _ ->
        node_material(s, ref)
    end
  end

  def directory(s) do
    main = %{ref: main_ref(s), label: "全书大纲", text: "全书大纲 · " <> state(s.main_outline, :main)}

    volumes =
      Enum.map(s.volumes, fn v ->
        %{
          ref: "volume:" <> v.id,
          label: v.title,
          text: "第#{v.seq}卷 #{v.title} · " <> state(v.blueprint, :volume),
          volume_seq: v.seq,
          design_ref: "volume_blueprint:" <> v.id
        }
      end)

    chapters =
      Enum.map(s.chapters, fn c ->
        %{
          ref: "chapter:" <> c.id,
          label: c.title,
          text:
            "第#{c.seq}章 #{c.title} · " <>
              state(Map.put(c.plan_direction || %{}, "summary", c.summary), :chapter),
          chapter_seq: c.seq,
          volume_ref: "volume:" <> c.volume_id
        }
      end)

    [main | volumes ++ chapters]
  end

  defp state(data, type),
    do: if(map_size(design_content(data || %{}, type)) == 0, do: "尚未规划", else: "已有规划")

  defp node_material(s, ref) when is_binary(ref) do
    owners = [main_ref(s) | Enum.map(s.chapters, &("chapter:" <> &1.id))]

    found =
      Enum.find_value(owners, fn owner_ref ->
        {:ok, o} = owner(s, owner_ref)

        matches =
          for {key, prefix} <- [
                {"plot_points", "plot_point"},
                {"revelation_order", "revelation"},
                {"scene_plans", "scene_plan"}
              ],
              is_list(o.data[key]),
              {item, index} <- Enum.with_index(o.data[key]),
              is_map(item),
              is_binary(item["id"]),
              prefix <> ":" <> item["id"] == ref,
              do: {o, item, index, key}

        List.first(matches)
      end)

    case found do
      {o, item, index, key} ->
        {:ok, ov} = owner_version(s, o.ref)

        {:ok,
         %{
           ref: ref,
           owner_ref: o.ref,
           label: Map.get(@labels, key, key),
           version: hash({ov, ref, index}),
           design_state: "present",
           text: "所属规划：#{o.ref}\n位置：#{index + 1}\n" <> render_item(item, false)
         }}

      nil ->
        {:error, :outline_target_unavailable}
    end
  end

  defp node_material(_, _), do: {:error, :outline_target_unavailable}

  def design_content(data, type) do
    keys =
      case type do
        :main -> @main ++ ~w(plot_points revelation_order)
        :volume -> @volume
        :chapter -> @chapter ++ ~w(summary scene_plans)
      end

    data |> Map.take(keys) |> Map.reject(fn {_k, v} -> v in [nil, "", []] end)
  end

  def render_design(data, refs? \\ false) do
    data
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.map_join("\n", fn {k, v} ->
      label = Map.get(@labels, k, k)

      if is_list(v) do
        prefix =
          case k do
            "plot_points" -> "plot_point"
            "revelation_order" -> "revelation"
            "scene_plans" -> "scene_plan"
            _ -> nil
          end

        items =
          Enum.map_join(Enum.with_index(v, 1), "\n", fn {item, i} ->
            ref =
              if (refs? and prefix) && is_map(item) && is_binary(item["id"]),
                do: " [" <> prefix <> ":" <> item["id"] <> "]",
                else: ""

            "#{i}.#{ref} #{render_item(item, false)}"
          end)

        label <> "：\n" <> items
      else
        label <> "：" <> to_string(v)
      end
    end)
  end

  defp render_item(item, _) when is_map(item) do
    if Map.has_key?(item, "content"),
      do: item["content"],
      else:
        item
        |> Map.drop(["id"])
        |> Enum.sort()
        |> Enum.map_join("；", fn {k, v} -> "#{Map.get(@labels, k, k)}：#{v}" end)
  end

  defp render_item(item, _), do: to_string(item)

  def prepare(s, args, allocate \\ &ID.uuid/0), do: plan(s, args, {:new, allocate})

  def replay(s, %{"schema_version" => @version, "basis" => basis} = payload)
      when is_list(basis) do
    with true <- Enum.all?(basis, &current_basis?(s, &1)) || {:error, :outline_basis_stale},
         {:ok, %{payload: _} = result} <-
           plan(s, Map.drop(payload, ["schema_version", "basis", "preview"]), :stored),
         true <-
           result.payload["basis"] == Enum.map(basis, &Map.drop(&1, ["observation_refs"])) ||
             {:error, :outline_basis_stale},
         true <-
           Map.drop(result.payload, ["basis"]) == Map.drop(payload, ["basis"]) ||
             {:error, :invalid_outline_candidate} do
      {:ok, result}
    else
      {:ok, :no_change} -> {:error, :outline_basis_stale}
      {:error, _} = e -> e
      _ -> {:error, :invalid_outline_candidate}
    end
  end

  def replay(_, _), do: {:error, :invalid_outline_candidate}

  defp current_basis?(s, %{"target_ref" => "archive:structure", "source_version" => v}),
    do: structure_version(s) == v

  defp current_basis?(s, %{"target_ref" => ref, "source_version" => v}),
    do: owner_version(s, ref) == {:ok, v}

  defp current_basis?(_, _), do: false

  defp plan(s, args, allocator) do
    try do
      keys!(args, ~w(title main_outline volumes), "outline")
      ensure!(Map.has_key?(args, "main_outline") or Map.has_key?(args, "volumes"), :invalid_outline_structure, "outline")
      optional_text!(args, "title", "outline")
      {next, normalized} = main_plan(s, args, allocator)
      {next, normalized} = volumes_plan(next, normalized, args, allocator)
      changes = changes(s, next)

      if changes == [] do
        {:ok, :no_change}
      else
        basis = basis(s, next, changes)

        payload =
          normalized
          |> Map.put("schema_version", @version)
          |> Map.put("basis", basis)
          |> Map.put("preview", preview(changes))

        {:ok, %{payload: payload, changes: changes, next: next}}
      end
    catch
      {:outline_error, code, path} -> {:error, {code, path}}
    end
  end

  defp main_plan(s, args, a) do
    root = Map.take(args, ["title"])

    case Map.fetch(args, "main_outline") do
      :error ->
        {s, root}

      {:ok, raw} ->
        keys!(raw, ["target_ref" | @main ++ ~w(plot_points revelation_order)], "main_outline")

        ensure!(
          raw["target_ref"] == main_ref(s),
          :outline_target_unavailable,
          "main_outline.target_ref"
        )

        {data, patch} =
          patch(
            s.main_outline || %{},
            Map.delete(raw, "target_ref"),
            @main,
            %{
              "plot_points" => {"plot_point", ["content"]},
              "revelation_order" => {"revelation", ["content"]}
            },
            a,
            "main_outline"
          )

        {%{s | main_outline: data},
         Map.put(root, "main_outline", Map.put(patch, "target_ref", main_ref(s)))}
    end
  end

  defp volumes_plan(s, root, args, a) do
    case Map.fetch(args, "volumes") do
      :error ->
        {s, root}

      {:ok, list} ->
        array!(list, "volumes")

        {next, norm, _} =
          Enum.reduce(Enum.with_index(list), {s, [], MapSet.new()}, fn {raw, i},
                                                                       {acc, out, seen} ->
            path = "volumes[#{i}]"
            {acc, vol, n} = volume_plan(acc, raw, a, path)
            ensure!(!MapSet.member?(seen, vol.id), :duplicate_outline_target, path)
            {acc, chapters} = chapters_plan(acc, vol, raw, a, path)
            n = if Map.has_key?(raw, "chapters"), do: Map.put(n, "chapters", chapters), else: n
            {acc, [n | out], MapSet.put(seen, vol.id)}
          end)

        {next, Map.put(root, "volumes", Enum.reverse(norm))}
    end
  end

  defp volume_plan(s, raw, a, path) do
    ensure!(is_map(raw), :invalid_outline_structure, path)
    mode = raw["mode"]

    {vol, n, create?} =
      case mode do
        "bind" ->
          keys!(raw, ~w(mode target_ref blueprint chapters), path)
          vol = Enum.find(s.volumes, &("volume:" <> &1.id == raw["target_ref"]))
          ensure!(vol && vol.status != "ARCHIVED", :outline_target_unavailable, path)

          ensure!(
            Map.has_key?(raw, "blueprint") or Map.has_key?(raw, "chapters"),
            :invalid_outline_structure,
            path
          )

          {vol, Map.take(raw, ~w(mode target_ref)), false}

        "create" ->
          keys!(raw, ~w(mode seq title blueprint chapters) ++ stored_keys(a), path)
          structural!(s, path)
          seq = length(s.volumes) + 1
          ensure!(raw["seq"] == seq, :invalid_outline_position, path <> ".seq")
          title = text!(raw["title"], path <> ".title")
          id = new_id!(raw, "volume", a, path)
          ensure!(!Enum.any?(s.volumes, &(&1.id == id)), :duplicate_outline_target, path)

          {%{id: id, seq: seq, title: title, status: "PLANNED", blueprint: nil},
           %{"mode" => mode, "seq" => seq, "title" => title, "target_ref" => "volume:" <> id},
           true}

        _ ->
          fail!(:invalid_outline_structure, path <> ".mode")
      end

    {vol, n} =
      if Map.has_key?(raw, "blueprint") do
        {blueprint, p} =
          patch(vol.blueprint || %{}, raw["blueprint"], @volume, %{}, a, path <> ".blueprint")

        {%{vol | blueprint: blueprint}, Map.put(n, "blueprint", p)}
      else
        {vol, n}
      end

    next =
      if create?,
        do: %{s | volumes: s.volumes ++ [vol]},
        else: %{s | volumes: replace(s.volumes, vol)}

    {next, vol, n}
  end

  defp chapters_plan(s, vol, raw, a, path) do
    case Map.fetch(raw, "chapters") do
      :error ->
        {s, []}

      {:ok, items} ->
        array!(items, path <> ".chapters")

        {next, ns, _} =
          Enum.reduce(Enum.with_index(items), {s, [], MapSet.new()}, fn {item, i},
                                                                        {acc, out, seen} ->
            p = "#{path}.chapters[#{i}]"
            {acc, chapter, n} = chapter_plan(acc, vol, item, a, p)
            ensure!(!MapSet.member?(seen, chapter.id), :duplicate_outline_target, p)
            {acc, [n | out], MapSet.put(seen, chapter.id)}
          end)

        {next, Enum.reverse(ns)}
    end
  end

  defp chapter_plan(s, vol, raw, a, path) do
    ensure!(is_map(raw), :invalid_outline_structure, path)

    {c, n, create?} =
      case raw["mode"] do
        "update" ->
          keys!(raw, ~w(mode target_ref summary plan_direction), path)

          c =
            Enum.find(
              s.chapters,
              &("chapter:" <> &1.id == raw["target_ref"] and &1.volume_id == vol.id)
            )

          ensure!(c && c.status != "ARCHIVED", :outline_target_unavailable, path)

          ensure!(
            Map.has_key?(raw, "summary") or Map.has_key?(raw, "plan_direction"),
            :invalid_outline_structure,
            path
          )

          {c, Map.take(raw, ~w(mode target_ref)), false}

        "create" ->
          keys!(raw, ~w(mode title position summary plan_direction) ++ stored_keys(a), path)
          structural!(s, path)

          ensure!(
            raw["position"] == %{"kind" => "last"} and List.last(s.volumes).id == vol.id,
            :invalid_outline_position,
            path <> ".position"
          )

          id = new_id!(raw, "chapter", a, path)
          ensure!(!Enum.any?(s.chapters, &(&1.id == id)), :duplicate_outline_target, path)
          title = text!(raw["title"], path <> ".title")

          {%{
             id: id,
             volume_id: vol.id,
             seq: length(s.chapters) + 1,
             title: title,
             status: "PLANNED",
             summary: nil,
             plan_direction: nil
           },
           %{
             "mode" => "create",
             "target_ref" => "chapter:" <> id,
             "title" => title,
             "position" => %{"kind" => "last"}
           }, true}

        _ ->
          fail!(:invalid_outline_structure, path <> ".mode")
      end

    {c, n} =
      if Map.has_key?(raw, "summary") do
        summary = scalar!(raw["summary"], path <> ".summary")
        {%{c | summary: summary}, Map.put(n, "summary", summary)}
      else
        {c, n}
      end

    {c, n} =
      if Map.has_key?(raw, "plan_direction") do
        {direction, p} =
          patch(
            c.plan_direction || %{},
            raw["plan_direction"],
            @chapter,
            %{"scene_plans" => {"scene_plan", @scene}},
            a,
            path <> ".plan_direction"
          )

        {%{c | plan_direction: direction}, Map.put(n, "plan_direction", p)}
      else
        {c, n}
      end

    next =
      if create?,
        do: %{s | chapters: s.chapters ++ [c]},
        else: %{s | chapters: replace(s.chapters, c)}

    {next, c, n}
  end

  defp patch(old, raw, scalars, lists, a, path) do
    keys!(raw, scalars ++ Map.keys(lists), path)
    ensure!(map_size(raw) > 0, :invalid_outline_structure, path)

    Enum.reduce(Enum.sort(raw), {old, %{}}, fn {k, v}, {data, norm} ->
      p = path <> "." <> k

      case lists[k] do
        nil ->
          value = scalar!(v, p)
          {put_or_clear(data, k, value), Map.put(norm, k, value)}

        {prefix, fields} ->
          {items, n} = list_ops(Map.get(data, k, []), v, prefix, fields, a, p)
          {put_or_clear(data, k, if(items == [], do: nil, else: items)), Map.put(norm, k, n)}
      end
    end)
  end

  defp list_ops(old, list, prefix, fields, a, path) do
    array!(list, path)

    ensure!(
      is_list(old) and Enum.all?(old, &(is_map(&1) and is_binary(&1["id"]))),
      :outline_legacy_identity,
      path
    )

    original = MapSet.new(Enum.map(old, & &1["id"]))

    {items, norm, _} =
      Enum.reduce(Enum.with_index(list), {old, [], MapSet.new()}, fn {raw, i},
                                                                     {items, out, seen} ->
        p = "#{path}[#{i}]"
        ensure!(is_map(raw), :invalid_outline_structure, p)
        mode = raw["mode"]

        allowed =
          case mode do
            "create" -> ~w(mode after_ref) ++ fields ++ stored_keys(a)
            "update" -> ~w(mode target_ref after_ref) ++ fields
            "delete" -> ~w(mode target_ref)
            _ -> fail!(:invalid_outline_structure, p <> ".mode")
          end

        keys!(raw, allowed, p)

        id =
          if mode == "create",
            do: new_id!(raw, prefix, a, p),
            else: ref_id!(raw["target_ref"], prefix, p)

        ensure!(!MapSet.member?(seen, id), :duplicate_outline_target, p)
        existing = Enum.find(items, &(&1["id"] == id))

        ensure!(
          if(mode == "create",
            do: is_nil(existing) and not MapSet.member?(original, id),
            else: existing && MapSet.member?(original, id)
          ),
          :outline_target_unavailable,
          p
        )

        ref = prefix <> ":" <> id
        n = Map.put(raw, "target_ref", ref)

        next =
          if mode == "delete" do
            Enum.reject(items, &(&1["id"] == id))
          else
            ensure!(
              mode == "create" or Map.has_key?(raw, "after_ref") or
                Enum.any?(fields, &Map.has_key?(raw, &1)),
              :invalid_outline_structure,
              p
            )

            item =
              Enum.reduce(fields, existing || %{"id" => id}, fn k, item ->
                if Map.has_key?(raw, k),
                  do: put_or_clear(item, k, scalar!(raw[k], p <> "." <> k)),
                  else: item
              end)

            required = if prefix == "scene_plan", do: "title", else: "content"
            text!(item[required], p <> "." <> required)

            if Map.has_key?(raw, "after_ref") do
              rest = Enum.reject(items, &(&1["id"] == id))

              case raw["after_ref"] do
                nil ->
                  [item | rest]

                anchor ->
                  anchor_id = ref_id!(anchor, prefix, p <> ".after_ref")
                  index = Enum.find_index(rest, &(&1["id"] == anchor_id))

                  ensure!(
                    MapSet.member?(original, anchor_id) and is_integer(index),
                    :invalid_outline_position,
                    p <> ".after_ref"
                  )

                  List.insert_at(rest, index + 1, item)
              end
            else
              if mode == "create",
                do: items ++ [item],
                else: Enum.map(items, &if(&1["id"] == id, do: item, else: &1))
            end
          end

        {next, [n | out], MapSet.put(seen, id)}
      end)

    {items, Enum.reverse(norm)}
  end

  defp structural!(s, path) do
    ensure!(
      Enum.map(s.volumes, & &1.seq) == sequence(length(s.volumes)) and
        Enum.map(s.chapters, & &1.seq) == sequence(length(s.chapters)),
      :invalid_outline_position,
      path
    )

    order = Map.new(s.volumes, &{&1.id, &1.seq})
    ranks = Enum.map(s.chapters, &Map.get(order, &1.volume_id))

    ensure!(
      Enum.all?(ranks, &is_integer/1) and ranks == Enum.sort(ranks),
      :invalid_outline_position,
      path
    )
  end

  defp sequence(0), do: []
  defp sequence(n), do: Enum.to_list(1..n)

  defp changes(before, after_s) do
    main =
      if (before.main_outline || %{}) == (after_s.main_outline || %{}),
        do: [],
        else: [
          %{
            kind: :main,
            ref: main_ref(before),
            mode: :update,
            before: before.main_outline || %{},
            after: after_s.main_outline,
            label: "全书大纲"
          }
        ]

    main ++
      row_changes(before.volumes, after_s.volumes, :volume) ++
      row_changes(before.chapters, after_s.chapters, :chapter)
  end

  defp row_changes(old, new, kind) do
    Enum.flat_map(new, fn item ->
      previous = Enum.find(old, &(&1.id == item.id))

      if previous == item,
        do: [],
        else: [
          %{
            kind: kind,
            ref: "#{kind}:#{item.id}",
            mode: if(previous, do: :update, else: :create),
            before: previous,
            after: item,
            label: item.title
          }
        ]
    end)
  end

  defp basis(s, next, changes) do
    structure =
      if structure_version(s) != structure_version(next),
        do: [%{"target_ref" => structure_ref(), "source_version" => structure_version(s)}],
        else: []

    structure ++
      Enum.flat_map(changes, fn c ->
        if c.mode == :create do
          []
        else
          ref = if c.kind == :volume, do: "volume_blueprint:" <> c.after.id, else: c.ref
          {:ok, version} = owner_version(s, ref)
          [%{"target_ref" => ref, "source_version" => version}]
        end
      end)
  end

  defp preview(changes) do
    Enum.map_join(changes, "\n\n", fn c ->
      {before, after_data, name, type} =
        case c.kind do
          :main ->
            {c.before, c.after, c.label, :main}

          :volume ->
            {(c.before && c.before.blueprint) || %{}, c.after.blueprint || %{},
             "第#{c.after.seq}卷 #{c.label}", :volume}

          :chapter ->
            {chapter_design(c.before), chapter_design(c.after), "第#{c.after.seq}章 #{c.label}",
             :chapter}
        end

      before = design_content(before, type)
      after_data = design_content(after_data, type)
      keys = (Map.keys(before) ++ Map.keys(after_data)) |> Enum.uniq() |> Enum.sort()

      detail =
        Enum.map_join(Enum.filter(keys, &(before[&1] != after_data[&1])), "\n", fn key ->
          old =
            if Map.has_key?(before, key), do: render_design(Map.take(before, [key])), else: "尚未规划"

          new =
            if Map.has_key?(after_data, key),
              do: render_design(Map.take(after_data, [key])),
              else: "撤销该项设计"

          "#{Map.get(@labels, key, key)}：\n原：#{old}\n拟：#{new}"
        end)

      effect = if c.mode == :create, do: "拟创建", else: "拟修改设计"
      "#{effect}：#{name}" <> if(detail == "", do: "", else: "\n" <> detail)
    end) <> if(Enum.any?(changes, &(&1.mode == :create)), do: "", else: "\n\n仅修改规划，不创建章节或改写正文。")
  end

  defp chapter_design(nil), do: %{}
  defp chapter_design(c), do: Map.put(c.plan_direction || %{}, "summary", c.summary)
  defp replace(list, row), do: Enum.map(list, &if(&1.id == row.id, do: row, else: &1))

  defp hash(v),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(v, [:deterministic]))
      |> Base.encode16(case: :lower)

  defp stored_keys(:stored), do: ["target_ref"]
  defp stored_keys(_), do: []
  defp new_id!(raw, prefix, :stored, path), do: ref_id!(raw["target_ref"], prefix, path)
  defp new_id!(_raw, _prefix, {:new, allocate}, path), do: uuid!(allocate.(), path)

  defp ref_id!(ref, prefix, path) do
    prefix = prefix <> ":"

    ensure!(
      is_binary(ref) and String.starts_with?(ref, prefix),
      :outline_target_unavailable,
      path
    )

    uuid!(String.replace_prefix(ref, prefix, ""), path)
  end

  defp uuid!(id, path) do
    ensure!(
      is_binary(id) and
        Regex.match?(~r/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/, id),
      :invalid_outline_identity,
      path
    )

    id
  end

  defp put_or_clear(map, key, nil), do: Map.delete(map, key)
  defp put_or_clear(map, key, value), do: Map.put(map, key, value)

  defp optional_text!(map, key, path),
    do: if(Map.has_key?(map, key), do: text!(map[key], path <> "." <> key))

  defp scalar!(nil, _), do: nil
  defp scalar!(value, path), do: text!(value, path)

  defp text!(value, path) do
    ensure!(is_binary(value) and String.trim(value) != "", :invalid_outline_structure, path)
    value
  end

  defp array!(list, path),
    do: ensure!(is_list(list) and list != [], :invalid_outline_structure, path)

  defp keys!(map, allowed, path) do
    ensure!(is_map(map), :invalid_outline_structure, path)

    case Map.keys(map) -- allowed do
      [] -> :ok
      [k | _] -> fail!(:invalid_outline_structure, path <> "." <> to_string(k))
    end
  end

  defp ensure!(value, code, path), do: if(value, do: :ok, else: fail!(code, path))
  defp fail!(code, path), do: throw({:outline_error, code, path})
end

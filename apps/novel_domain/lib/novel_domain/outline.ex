defmodule NovelDomain.Outline do
  @moduledoc """
  创作设计的领域能力：整书大纲、卷蓝图、章场规划及其稳定节点。
  拥有设计字段、设计变更、版本和可读材料；不负责正式目录、候选裁决或 Provider schema。
  """
  import NovelDomain.OutlineInput

  @main ~w(synopsis core_conflict ending)
  @volume ~w(goal_conflict arc_stage map_boundary subplots_start subplots_advance subplots_close climaxes payoff_density buffers new_characters new_settings new_maps)
  @chapter ~w(chapter_role plot_progress character_change information_release foreshadowing_action emotion opening_hook ending_hook word_count_and_scenes)
  @scene ~w(title goal agendas emotion opposition turn consequence reader_learns protagonist_learns remains_hidden surface_topic hidden_conflict sensory)
  @labels %{
    "synopsis" => "主线走向",
    "core_conflict" => "核心冲突",
    "ending" => "结局意向",
    "volume_plans" => "分卷规划",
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
    "content" => "内容",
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

  def fields(:main), do: @main
  def fields(:volume), do: @volume
  def fields(:chapter), do: @chapter
  def fields(:scene), do: @scene

  def node_specs(:main),
    do: %{
      "volume_plans" => {"volume_plan", ~w(title chapters)},
      "plot_points" => {"plot_point", ["content"]},
      "revelation_order" => {"revelation", ["content"]}
    }

  def node_specs(:chapter), do: %{"scene_plans" => {"scene_plan", @scene}}
  def node_specs(:volume), do: %{}

  def required_node_field(prefix) when prefix in ~w(scene_plan volume_plan), do: "title"
  def required_node_field(prefix) when prefix in ~w(plot_point revelation), do: "content"

  def patch_fields(type), do: fields(type) ++ Map.keys(node_specs(type))
  def label(key), do: Map.get(@labels, key, key)

  def main_ref(snapshot), do: "main_outline:" <> snapshot.work_id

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
               identity: {s.work_id, v.id, v.title, v.status == "ARCHIVED"},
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
               identity: {s.work_id, c.id, c.title, c.status == "ARCHIVED"},
               type: :chapter
             }}
        end

      true ->
        {:error, :outline_target_unavailable}
    end
  end

  def owner_version(s, ref) do
    with {:ok, o} <- owner(s, ref),
         do: {:ok, hash({o.identity, design_content(o.data, o.type), o.data["source_ref"]})}
  end

  def material(s, ref) do
    case owner(s, ref) do
      {:ok, o} ->
        {:ok, version} = owner_version(s, ref)
        data = design_content(o.data, o.type)

        {:ok,
         %{
           ref: ref,
           owner_ref: ref,
           label: o.label,
           version: version,
           design_state: if(map_size(data) == 0, do: "absent", else: "present"),
           design: material_design(data, o.type)
         }}

      _ ->
        node_material(s, ref)
    end
  end

  @doc "设计目录按实际对象身份发现材料；当前位置及空槽另由结构档案提供。"
  def directory(s) do
    main = %{ref: main_ref(s), label: "全书大纲", design_state: state(s.main_outline, :main)}

    volumes =
      Enum.map(s.volumes, fn v ->
        %{
          ref: "volume_blueprint:" <> v.id,
          object_ref: "volume:" <> v.id,
          label: v.title,
          design_state: state(v.blueprint, :volume)
        }
      end)

    chapters =
      Enum.map(s.chapters, fn c ->
        %{
          ref: "chapter:" <> c.id,
          label: c.title,
          design_state: state(chapter_design(c), :chapter)
        }
        |> Map.merge(chapter_plan_presence(c))
      end)

    [main | volumes ++ chapters]
  end

  @doc "单行章纲之外的正式规划。只投影可查阅范围，不携带规划内容或来源资格。"
  def chapter_plan_presence(chapter) do
    plan = design_content(Map.get(chapter, :plan_direction) || %{}, :chapter)

    %{
      has_chapter_plan: Enum.any?(@chapter, &Map.has_key?(plan, &1)),
      has_scene_plans: match?([_ | _], plan["scene_plans"])
    }
  end

  defp state(data, type),
    do: if(map_size(design_content(data || %{}, type)) == 0, do: "absent", else: "present")

  defp material_design(data, type) do
    Enum.reduce(node_specs(type), data, fn {key, {prefix, _}}, acc ->
      case acc[key] do
        items when is_list(items) ->
          Map.put(
            acc,
            key,
            Enum.map(items, fn %{"id" => id} = item ->
              item |> Map.delete("id") |> Map.put("ref", prefix <> ":" <> id)
            end)
          )

        _ ->
          acc
      end
    end)
  end

  defp node_material(s, ref) when is_binary(ref) do
    owners = [main_ref(s) | Enum.map(s.chapters, &("chapter:" <> &1.id))]

    found =
      Enum.find_value(owners, fn owner_ref ->
        {:ok, o} = owner(s, owner_ref)

        matches =
          for {key, {prefix, _}} <- node_specs(o.type),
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
           field: key,
           position: index + 1,
           node: Map.delete(item, "id")
         }}

      nil ->
        {:error, :outline_target_unavailable}
    end
  end

  defp node_material(_, _), do: {:error, :outline_target_unavailable}

  def design_content(data, type) do
    keys = patch_fields(type) ++ if(type == :chapter, do: ["summary"], else: [])

    data |> Map.take(keys) |> Map.reject(fn {_k, v} -> v in [nil, "", []] end)
  end

  @doc "A working chapter direction is a pure design value, never a formal scene identity."
  def working_chapter_design(raw) do
    keys!(raw, patch_fields(:chapter) ++ ["summary"], "chapter_work.design")
    ensure!(map_size(raw) > 0, :invalid_outline_structure, "chapter_work.design")

    design =
      Enum.into(raw, %{}, fn
        {"scene_plans", scenes} ->
          array!(scenes, "chapter_work.design.scene_plans")

          values =
            Enum.map(scenes, fn scene ->
              keys!(scene, fields(:scene), "chapter_work.scene")
              text!(scene["title"], "chapter_work.scene.title")

              Map.new(scene, fn {key, value} ->
                {key, scalar!(value, "chapter_work.scene." <> key)}
              end)
            end)

          {"scene_plans", values}

        {key, value} ->
          {key, scalar!(value, "chapter_work.design." <> key)}
      end)

    design = design_content(design, :chapter)
    ensure!(map_size(design) > 0, :invalid_outline_structure, "chapter_work.design")
    {:ok, design}
  catch
    {:outline_error, _code, _path} -> {:error, :invalid_outline_structure}
  end

  def render_design(data) do
    data
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.map_join("\n", fn {k, v} ->
      label = Map.get(@labels, k, k)

      if is_list(v) do
        items =
          Enum.map_join(Enum.with_index(v, 1), "\n", fn {item, i} ->
            "#{i}. #{render_item(item)}"
          end)

        label <> "：\n" <> items
      else
        label <> "：" <> to_string(v)
      end
    end)
  end

  defp render_item(%{"title" => title, "chapters" => chapters}) do
    title <>
      "\n" <>
      Enum.map_join(Enum.with_index(chapters, 1), "\n", fn {text, i} -> "第#{i}章　#{text}" end)
  end

  defp render_item(item) when is_map(item) do
    if Map.has_key?(item, "content"),
      do: item["content"],
      else:
        item
        |> Map.drop(["id"])
        |> Enum.sort()
        |> Enum.map_join("；", fn {k, v} -> "#{Map.get(@labels, k, k)}：#{v}" end)
  end

  defp render_item(item), do: to_string(item)

  @doc "按领域字段定义执行明确的规划属性及节点变更，不改变实际作品结构。"
  def patch(type, old, raw, a, path) do
    lists = node_specs(type)
    keys!(raw, patch_fields(type), path)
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
                case Map.fetch(raw, k) do
                  :error ->
                    item

                  {:ok, values} when k == "chapters" ->
                    array!(values, p <> ".chapters")
                    Map.put(item, k, Enum.map(values, &text!(&1, p <> ".chapters")))

                  {:ok, value} ->
                    put_or_clear(item, k, scalar!(value, p <> "." <> k))
                end
              end)

            required = required_node_field(prefix)
            text!(item[required], p <> "." <> required)
            if prefix == "volume_plan", do: array!(item["chapters"], p <> ".chapters")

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

  @doc "设计内容变更与纯结构变更分责；被动换号不刷新规划来源。"
  def design_changed?(%{kind: :main}), do: true

  def design_changed?(%{kind: :volume, before: before, after: after_row}),
    do: ((before && before.blueprint) || %{}) != (after_row.blueprint || %{})

  def design_changed?(%{kind: :chapter, before: before, after: after_row}),
    do: normalized_design(chapter_design(before)) != normalized_design(chapter_design(after_row))

  defp normalized_design(data), do: Map.reject(data, fn {_k, v} -> is_nil(v) end)

  @doc "规划节点的真实身份和位置变化，不含正式卷章结构操作。"
  def node_effects(c) do
    {old, new} =
      case c.kind do
        :main -> {c.before, c.after}
        :chapter -> {(c.before && c.before.plan_direction) || %{}, c.after.plan_direction || %{}}
        :volume -> {%{}, %{}}
      end

    Enum.flat_map(node_specs(c.kind), fn {key, {prefix, _}} ->
      before = old[key] || []
      after_items = new[key] || []
      previous = node_index(before)
      current = node_index(after_items)
      ids = Enum.uniq(Map.keys(previous) ++ Map.keys(current)) |> Enum.sort()

      Enum.flat_map(ids, fn id ->
        case {previous[id], current[id]} do
          {same, same} ->
            []

          {nil, {_, position}} ->
            [
              %{
                target_ref: prefix <> ":" <> id,
                owner_ref: c.ref,
                mode: :create,
                position: position
              }
            ]

          {{_, position}, nil} ->
            [
              %{
                target_ref: prefix <> ":" <> id,
                owner_ref: c.ref,
                mode: :delete,
                before_position: position
              }
            ]

          {{_, before_position}, {_, position}} ->
            [
              %{
                target_ref: prefix <> ":" <> id,
                owner_ref: c.ref,
                mode: :update,
                before_position: before_position,
                position: position
              }
            ]
        end
      end)
    end)
  end

  defp node_index(items) when is_list(items) do
    items
    |> Enum.with_index(1)
    |> Enum.reduce(%{}, fn
      {%{"id" => id} = item, position}, acc -> Map.put(acc, id, {item, position})
      _, acc -> acc
    end)
  end

  defp node_index(_), do: %{}

  def chapter_design(nil), do: %{}
  def chapter_design(c), do: Map.put(c.plan_direction || %{}, "summary", c.summary)

  defp hash(v),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(v, [:deterministic]))
      |> Base.encode16(case: :lower)

  defp put_or_clear(map, key, nil), do: Map.delete(map, key)
  defp put_or_clear(map, key, value), do: Map.put(map, key, value)
end

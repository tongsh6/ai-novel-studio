defmodule NovelApplication.WorkDirectionContext do
  @moduledoc """
  当前作品与创作方向的应用供给。从同一正式快照选取真实材料，
  按本次实际可见范围呈现；不授予操作授权、不改变拟写位置。
  """

  alias NovelApplication.{MaterialPage, MaterialSource, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelDomain.{Outline, WorkDecision}
  alias NovelPersistence.{CreativeMaterialRepo, WorkArchiveRepo}

  @doc "Current direction and formal version evidence selected together from one actual snapshot."
  def authoring_context(work_id, target_ref) when is_binary(work_id) do
    with {:ok, snapshot} <-
           CreativeMaterialRepo.formal_context_snapshot(work_id, {:direction, target_ref}),
         do: {:ok, authoring_context(snapshot)}
  end

  def authoring_context(
        %{profile: profile, positions: positions, rules: rules, outline: outline} = snapshot
      ) do
    basis = CreativeMaterialRepo.formal_context_basis(snapshot)
    {:ok, main_outline} = Outline.material(outline, Outline.main_ref(outline))

    direction_fields =
      ~w(title genre premise main_goal core_selling_point theme target_reader tone_preference style_summary)a

    %{"decisions" => decisions, "later" => later} = select_decisions(snapshot)

    direction = %{
      "profile" => %{
        "ref" => "archive:profile",
        "material_version" => basis["versions"]["profile"],
        "data" => profile |> Map.take(direction_fields) |> RequestIR.json_value()
      },
      "progress" => direction_progress(positions),
      "rules" =>
        WorkArchiveService.asset_entries("rules", rules)
        |> Enum.sort_by(&{&1["data"]["type"], &1["ref"]}),
      "decisions" => decisions,
      "later" => later,
      "decision_origins" => decision_origins(snapshot, decisions ++ later),
      "decision_coverage" => %{
        "decisions" => %{
          "supplied" => length(decisions),
          "total" => snapshot.work_decisions_total
        },
        "later" => %{"supplied" => length(later), "total" => snapshot.work_later_total}
      },
      "outline" => %{
        "ref" => main_outline.ref,
        "material_version" => main_outline.version,
        "data" => main_outline.design
      }
    }

    Map.put(
      basis,
      "current_work_direction",
      Map.put(direction, "text", render_direction(direction))
    )
  end

  # Preserve entire originals, prioritizing the exact qualified chapter before broad discovery.
  defp select_decisions(snapshot) do
    {local_decisions, broad_decisions} =
      snapshot.work_decisions
      |> Enum.map(&WorkDecision.material/1)
      |> Enum.split_with(&chapter_scoped?/1)

    {local_later, broad_later} =
      snapshot.work_later
      |> Enum.map(&WorkDecision.later_entry/1)
      |> Enum.split_with(&chapter_scoped?/1)

    [
      {"decisions", local_decisions},
      {"later", local_later},
      {"decisions", broad_decisions},
      {"later", broad_later}
    ]
    |> Enum.flat_map(fn {facet, items} -> Enum.map(items, &{facet, &1}) end)
    |> Enum.reduce(%{"decisions" => [], "later" => []}, fn {facet, item}, acc ->
      if MaterialPage.fits?([item | acc["decisions"] ++ acc["later"]]),
        do: Map.update!(acc, facet, &[item | &1]),
        else: acc
    end)
    |> Map.new(fn {facet, items} -> {facet, Enum.reverse(items)} end)
  end

  # 原话选段已在提交时定位，这里只保留同一发言的出处和显示范围。
  defp decision_origins(snapshot, supplied) do
    refs = MapSet.new(supplied, & &1["ref"])

    for item <- snapshot.work_decisions ++ snapshot.work_later,
        MapSet.member?(refs, item.ref),
        is_binary(item.source["input_ref"]),
        into: %{},
        do:
          {item.ref, Map.take(item.source, ~w(work_id session_id input_ref start_byte end_byte))}
  end

  # 只有原发言在本次窗口中才用发言序号指引。换会话或原件已退出时直接提供有效取舍。
  defp origin_labels(direction, request) do
    labels = RequestIR.Content.author_source_labels(request)

    sources =
      request
      |> RequestIR.MessageCoverage.author_sources()
      |> Enum.group_by(& &1.ref, & &1.text)

    for %{"ref" => ref} <- direction["decisions"] ++ direction["later"],
        %{
          "work_id" => work,
          "session_id" => session,
          "input_ref" => input_ref,
          "start_byte" => first,
          "end_byte" => last
        } <- [direction["decision_origins"][ref]],
        work == request.run.work_id and session == request.run.session_id,
        [text] <- [Map.get(sources, input_ref)],
        ordinal when is_integer(ordinal) <- [labels[input_ref]],
        is_integer(first) and is_integer(last) and first >= 0 and last > first and
          last <= byte_size(text),
        label when is_binary(label) <- [source_span(text, ordinal, first, last)],
        into: %{},
        do: {ref, label}
  end

  defp source_span(text, ordinal, 0, last) when last == byte_size(text), do: "见发言#{ordinal}（完整原文）"

  defp source_span(text, ordinal, first, last) do
    prefix = binary_part(text, 0, first)
    selected = binary_part(text, first, last - first)
    suffix = binary_part(text, last, byte_size(text) - last)

    if Enum.all?([prefix, selected, suffix], &String.valid?/1) and
         String.length(prefix) + String.length(selected) + String.length(suffix) ==
           String.length(text) do
      start = String.length(prefix) + 1
      "见发言#{ordinal}（第#{start}至#{start + String.length(selected) - 1}个字符）"
    end
  end

  defp chapter_scoped?(%{"data" => %{"scope" => %{"kind" => "chapter"}}}), do: true
  defp chapter_scoped?(_), do: false

  # A reduced window (e.g. compaction) cannot turn a historical selected chapter
  # into the current target. Drop its offered facts as well as their rendered text.
  defp restrict_target(direction, target_ref) do
    Enum.reduce(["decisions", "later"], direction, fn facet, acc ->
      items =
        Enum.filter(acc[facet], fn
          %{"data" => %{"scope" => %{"kind" => "chapter", "ref" => ref}}} -> ref == target_ref
          _ -> true
        end)

      acc
      |> Map.put(facet, items)
      |> put_in(["decision_coverage", facet, "supplied"], length(items))
    end)
  end

  @doc "Render the current snapshot once in the actual supplied window; complete same-version reads already contain their original."
  def supply_direction(%RequestIR{supply: %{}} = request, target_ref) do
    observations = RequestIR.Observation.usable_observations(request)

    messages =
      Enum.map(request.messages, fn
        %{
          role: "scope_update",
          provenance: "application",
          blocks: [
            %{
              type: "scope",
              content: %{"current_work_direction" => %{"profile" => _} = direction} = content
            } = block
          ]
        } = message ->
          direction = restrict_target(direction, target_ref)

          sources =
            [direction["profile"], direction["outline"]] ++
              direction["rules"] ++ direction["decisions"]

          covered =
            for obs <- observations,
                obs.content["tool"] in [
                  "read_archive",
                  "read_author_decisions",
                  "read_world_rules",
                  "read_writing_rules"
                ],
                fact <- sources,
                {:ok, version, reads} <- [
                  NovelApplication.ArchiveReadBasis.asset_refs(request, obs, fact["ref"])
                ],
                version == fact["material_version"],
                do: %{ref: fact["ref"], material_version: version, observations: reads}

          covered = Enum.uniq_by(covered, & &1.ref)
          refs = MapSet.new(covered, & &1.ref)

          view =
            direction
            |> Map.update!(
              "rules",
              &Enum.reject(&1, fn fact -> MapSet.member?(refs, fact["ref"]) end)
            )
            |> Map.update!(
              "decisions",
              &Enum.reject(&1, fn fact -> MapSet.member?(refs, fact["ref"]) end)
            )

          view =
            if MapSet.member?(refs, direction["profile"]["ref"]),
              do:
                put_in(
                  view,
                  ["profile", "data"],
                  Map.take(direction["profile"]["data"], ~w(title genre))
                ),
              else: view

          view =
            if MapSet.member?(refs, direction["outline"]["ref"]),
              do: Map.put(view, "outline_read", true),
              else: view

          # A deferred item has a revision, not a creative material version or read authority.
          view =
            Map.update!(view, "later", fn items ->
              Enum.reject(items, fn item ->
                Enum.any?(
                  observations,
                  &NovelApplication.AuthorDecisionRead.supplies_later?(&1, item)
                )
              end)
            end)

          duplicate? = covered != [] or view["later"] != direction["later"]

          view = Map.put(view, "decision_source_labels", origin_labels(view, request))
          text = render_direction(view)

          text =
            if duplicate?,
              do: text <> "\n\n同版原文已由本次有效查阅提供，不再重复正文。",
              else: text

          text =
            if decision_gap?(view) and
                 Enum.any?(request.tools, &(&1.name == "read_author_decisions")),
               do: text <> "\n按需使用 read_author_decisions 查阅其他原项及续页。",
               else: text

          actual_direction = Map.put(direction, "text", text)

          actual_direction =
            if covered != [],
              do: Map.put(actual_direction, "already_supplied", RequestIR.json_value(covered)),
              else: actual_direction

          %{
            message
            | blocks: [
                %{block | content: Map.put(content, "current_work_direction", actual_direction)}
              ]
          }

        message ->
          message
      end)

    %{request | messages: messages}
  end

  defp render_direction(
         %{
           "profile" => profile,
           "progress" => progress,
           "rules" => rules,
           "outline" => outline
         } = direction
       ) do
    data = profile["data"]

    identity = [
      "【应用数据 · 当前作品与创作方向】",
      direction_line("作品", data["title"]),
      direction_line("类型", data["genre"]),
      progress_line(progress)
    ]

    profile_fields = [
      {"故事前提", "premise"},
      {"全书目标", "main_goal"},
      {"作品特色", "core_selling_point"},
      {"主题", "theme"},
      {"目标读者", "target_reader"},
      {"整体基调", "tone_preference"},
      {"文风", "style_summary"}
    ]

    direction_lines =
      Enum.map(profile_fields, fn {label, field} -> direction_line(label, data[field]) end)

    rule_lines =
      Enum.map(rules, fn %{"data" => rule} ->
        category =
          %{"WORLD_RULE" => "世界规则", "STYLE_RULE" => "写作风格", "CONSTRAINT" => "创作约束"}[rule["type"]]

        [category, rule["summary"], rule["content"]]
        |> Enum.reject(&(&1 in [nil, ""]))
        |> Enum.join("　")
      end)

    outline_fields = [
      {"全书走向", "synopsis"},
      {"核心冲突", "core_conflict"},
      {"关键转折", "plot_points"},
      {"揭示安排", "revelation_order"},
      {"结局意向", "ending"},
      {"分卷规划", "volume_plans"}
    ]

    plan_lines =
      Enum.map(outline_fields, fn {label, field} ->
        direction_line(label, outline["data"][field])
      end)

    [
      direction_section(nil, identity),
      direction_section("【作品方向 · 现行概况】", direction_lines),
      direction_section("【全书规则 · 正式条文】", rule_lines),
      direction_section(
        "【叙事规划 · 已确认的安排】",
        cond do
          direction["outline_read"] -> ["全书大纲　同版原文已查回。"]
          outline["data"] == %{} -> ["全书大纲　尚未建立。"]
          true -> plan_lines
        end
      ),
      render_decisions(direction)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n\n")
  end

  defp render_decisions(direction) do
    decisions =
      for %{"ref" => ref, "data" => decision} <- direction["decisions"] do
        [
          direction_line(
            if(chapter_scoped?(%{"data" => decision}), do: "当前拟写章 · 现行记录", else: "本书 · 现行记录"),
            get_in(direction, ["decision_source_labels", ref]) || decision["statement"]
          ),
          direction_line("原题", decision["question"])
        ]
        |> Enum.reject(&is_nil/1)
        |> Enum.join("\n")
      end

    later =
      for %{"ref" => ref, "data" => item} <- direction["later"] do
        direction_line(
          if(chapter_scoped?(%{"data" => item}), do: "当前拟写章 · 未定事项", else: "本书 · 未定事项"),
          get_in(direction, ["decision_source_labels", ref]) || item["statement"]
        )
      end

    gaps =
      for {facet, label} <- [{"decisions", "已定取舍"}, {"later", "明确暂缓"}],
          %{"supplied" => supplied, "total" => total} = direction["decision_coverage"][facet],
          supplied < total do
        "#{label}：主动选择 #{supplied}/#{total} 项，还有其他范围未主动提供；不能据此认为没有其他约定。"
      end

    direction_section("【应用数据 · 当前有效取舍】", [
      direction_section("【已定取舍】", decisions),
      direction_section("【明确暂缓 · 答案未定】", later),
      direction_section("【范围与缺口】", gaps)
    ])
  end

  defp decision_gap?(direction) do
    Enum.any?(direction["decision_coverage"], fn {_, %{"supplied" => supplied, "total" => total}} ->
      supplied < total
    end)
  end

  defp progress_line(%{"chapters_with_prose" => 0}), do: "正式进展　尚无正式正文。"

  defp progress_line(%{"chapters_with_prose" => count, "last_written_position" => last}) do
    position =
      [last["volume_position"], last["volume"], last["chapter_position"], last["chapter"]]
      |> Enum.reject(&(&1 in [nil, ""]))
      |> Enum.join(" ")

    readback =
      case last["chapter_source"] do
        %{"tool" => tool, "arguments" => arguments} ->
          "核对该章原文可调用 #{tool}，参数为 #{Jason.encode!(arguments)}。"

        nil ->
          ""
      end

    "正式进展　已有正文 #{count} 章；目录中最后有正文的位置：#{position}。不代表前面的章均已写完。" <>
      readback
  end

  defp direction_section(header, lines) do
    lines = Enum.reject(lines, &(&1 in [nil, ""]))
    if lines != [], do: Enum.join(Enum.reject([header | lines], &is_nil/1), "\n")
  end

  defp direction_line(_label, value) when value in [nil, "", []], do: nil

  defp direction_line(label, values) when is_list(values) do
    text = Enum.map_join(values, "\n", &direction_value/1)
    label <> "　" <> text
  end

  defp direction_line(label, value), do: label <> "　" <> direction_value(value)

  defp direction_value(%{"content" => content}), do: content

  defp direction_value(%{"title" => title, "chapters" => chapters}),
    do: title <> "\n" <> Enum.join(chapters, "\n")

  defp direction_value(value) when is_map(value), do: Jason.encode!(value)
  defp direction_value(value), do: to_string(value)

  # Summarize actual positions, not a guessed next chapter or an unapproved plan.
  defp direction_progress(positions) do
    progress = WorkArchiveRepo.creation_progress(positions)

    written =
      positions.volumes
      |> Enum.flat_map(fn volume ->
        for chapter <- volume.chapters,
            chapter.has_prose,
            do: %{
              volume: volume.title,
              volume_position: volume.position_label,
              chapter: chapter.title,
              chapter_position: chapter.position_label,
              chapter_source: MaterialSource.chapter_path(chapter.id)
            }
      end)

    progress
    |> Map.put(:last_written_position, List.last(written))
    |> RequestIR.json_value()
  end
end

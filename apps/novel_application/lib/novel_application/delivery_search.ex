defmodule NovelApplication.DeliverySearch do
  @moduledoc """
  Locate actual delivered originals by the author's visible wording or a proven
  business position. Search results are navigation, never read or write grants.
  """
  alias NovelApplication.MaterialPage
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.{ProseCreation, WorkProfile}
  alias NovelPersistence.WorkSessionRepo

  @tool "search_deliveries"
  @version @tool <> "/v1"
  @page_size 20
  @first_fields ~w(query chapter_seq target_ref source_ref)

  def spec(request \\ nil) do
    properties = %{
      "query" => %{
        "type" => "string",
        "minLength" => 1,
        "maxLength" => 160,
        "description" => "输入一段连续的题名或稿件原词。空格按原文查，不表示多个条件。"
      },
      "chapter_seq" => %{
        "type" => "integer",
        "minimum" => 1,
        "description" => "交付时有证据的全书章号（从1起），不按当前目录或题名猜章号。"
      }
    }

    properties =
      properties
      |> option("target_ref", targets(request), "只查直接写给这个对象或位置的稿；文中提到它不算。")
      |> option("source_ref", sources(request), "仅查所选对话的原始交付，不切换会话。")
      |> option("cursor", cursors(request), "只传上页标记；换条件重新查。可续查及原条件（数据）")

    # Mutually exclusive shapes refer to the shared property declarations;
    # never repeat a large enum/description for every allowed combination.
    first = [
      %{"required" => ["chapter_seq"], "not" => excludes(~w(target_ref cursor))},
      %{
        "anyOf" =>
          Enum.map(
            Enum.filter(~w(query source_ref), &Map.has_key?(properties, &1)),
            &%{"required" => [&1]}
          ),
        "not" => excludes(~w(chapter_seq target_ref cursor))
      }
    ]

    first =
      if Map.has_key?(properties, "target_ref"),
        do: [%{"required" => ["target_ref"], "not" => excludes(~w(chapter_seq cursor))} | first],
        else: first

    choices =
      first ++
        if(Map.has_key?(properties, "cursor"),
          do: [%{"required" => ["cursor"], "not" => excludes(@first_fields)}],
          else: []
        )

    conditions =
      Enum.filter(
        [
          if(Map.has_key?(properties, "target_ref"), do: "按当时章号和按目标身份二选一。"),
          if(Map.has_key?(properties, "source_ref"), do: "省略来源就查本书允许查的交付。"),
          if(Map.has_key?(properties, "cursor"), do: "续查只传 cursor，原样用上页 next_cursor。")
        ],
        &is_binary/1
      )

    %{
      name: @tool,
      schema_version: @version,
      description:
        Enum.join(
          [
            "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。",
            "不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。",
            "先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。按交付时章号可只填 chapter_seq。给出的条件须同时满足。" <>
              Enum.join(conditions, ""),
            "按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，把实际 artifact_ref 原值填入 read_delivery 的 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。"
          ],
          "\n\n"
        ),
      input_schema: %{
        "type" => "object",
        "properties" => properties,
        "additionalProperties" => false,
        "oneOf" => choices
      }
    }
  end

  defp option(properties, _, values, _) when map_size(values) == 0, do: properties

  defp option(properties, key, values, description) do
    Map.put(properties, key, %{
      "type" => "string",
      "enum" => Map.keys(values) |> Enum.sort(),
      "description" => description <> " 可选数据：" <> Jason.encode!(values)
    })
  end

  defp excludes(fields), do: %{"anyOf" => Enum.map(fields, &%{"required" => [&1]})}
  # Only references already supplied by the application can be selected as a
  # range. Search results may return additional genuine locators for later calls.
  defp targets(%RequestIR{supply: %{}, run: %{work_id: work}} = request) do
    seen =
      for obs <- Observation.usable_observations(request),
          raw <-
            [obs.content] ++
              List.wrap(obs.content["facts"]) ++
              List.wrap(obs.content["matches"]) ++ List.wrap(obs.source_refs),
          data = RequestIR.json_value(raw),
          ref <- target_choices(data, work),
          valid_target?(ref),
          into: %{},
          do: {ref, target_label(data, ref)}

    Map.put(seen, "work:" <> work, "本书作品概况")
  end

  defp targets(_), do: %{}

  defp target_label(data, ref) when is_map(data), do: data["title"] || data["label"] || ref
  defp target_label(_, ref), do: ref

  defp target_choices(data, work) when is_map(data) do
    [data["ref"], data["target_ref"]] ++
      List.wrap(data["target_refs"]) ++
      if(is_binary(data["chapter_id"]), do: ["chapter:" <> data["chapter_id"]], else: []) ++
      delivery_targets(work, data["data"] || %{})
  end

  defp target_choices(ref, _) when is_binary(ref), do: [ref]
  defp target_choices(_, _), do: []

  defp valid_target?(ref) when is_binary(ref),
    do:
      Enum.any?(
        ~w(chapter: scene: volume: character: memory: work: main_outline: slot:),
        &String.starts_with?(ref, &1)
      )

  defp valid_target?(_), do: false

  defp sources(%RequestIR{supply: %{}, run: %{work_id: work, session_id: session}} = request) do
    observations = Observation.usable_observations(request)

    originals =
      for obs <- observations,
          obs.content["tool"] == "read_delivery",
          id = obs.content["source_session_id"],
          is_binary(id),
          into: %{},
          do: {source_ref(work, id), "已查原稿的交付来源：" <> (obs.content["title"] || "交付稿")}

    matches =
      for obs <- observations,
          obs.content["tool"] == @tool,
          %{"source_ref" => ref, "source_label" => label} <- List.wrap(obs.content["matches"]),
          is_binary(ref),
          into: %{},
          do: {ref, label}

    Map.merge(originals, matches) |> Map.put(source_ref(work, session), "当前对话")
  end

  defp sources(_), do: %{}

  defp source_ref(work, session),
    do: "delivery-source:" <> String.slice(MaterialPage.version({work, session}), 0, 20)

  defp cursor_ref(request, selector, version, offset) do
    "delivery-page:" <>
      String.slice(
        MaterialPage.version(
          {request.run.work_id, request.run.session_id,
           Map.take(request.run.goal, ~w(source_ref version)), selector, version, offset}
        ),
        0,
        24
      )
  end

  defp cursor_pages(%RequestIR{supply: %{}} = request) do
    for obs <- Observation.usable_observations(request),
        %{"tool" => @tool, "selector" => selector, "next_cursor" => cursor} <- [obs.content],
        is_integer(obs.next_offset),
        version = Observation.source_version(obs),
        cursor == cursor_ref(request, selector, version, obs.next_offset),
        do: {cursor, selector, obs.next_offset, version}
  end

  defp cursor_pages(_), do: []

  defp cursors(request),
    do: Map.new(cursor_pages(request), fn {ref, selector, _, _} -> {ref, selector} end)

  def read(work, args, %RequestIR{supply: %{}, run: %{work_id: work}} = request, call_id) do
    with true <- RequestIR.Tools.schema_version(request, @tool) == @version,
         {:ok, selector, offset, prior} <- select(args, request),
         {:ok, scope} <- WorkSessionRepo.delivery_search_scope(work),
         {:ok, matches, omissions} <- locate(work, scope, selector),
         version = MaterialPage.version({matches, omissions}),
         true <- (is_nil(prior) or prior == version) || {:error, :delivery_search_changed} do
      {:ok,
       observation(
         matches,
         omissions,
         selector,
         offset,
         version,
         request,
         call_id,
         scope.entries == []
       )}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_delivery_search}
    end
  end

  def read(_, _, _, _), do: {:error, :invalid_delivery_search}

  defp select(%{"cursor" => cursor} = args, request) when map_size(args) == 1 do
    case Enum.find(cursor_pages(request), fn {ref, _, _, _} -> ref == cursor end) do
      {_, selector, offset, version} -> {:ok, selector, offset, version}
      nil -> {:error, :invalid_delivery_cursor}
    end
  end

  defp select(args, request) do
    cond do
      map_size(args) == 0 or Map.keys(args) -- @first_fields != [] ->
        {:error, :invalid_delivery_search}

      Map.has_key?(args, "query") and not valid_query?(args["query"]) ->
        {:error, :invalid_delivery_search}

      Map.has_key?(args, "chapter_seq") and
          not (is_integer(args["chapter_seq"]) and args["chapter_seq"] > 0) ->
        {:error, :invalid_delivery_search}

      Map.has_key?(args, "chapter_seq") and Map.has_key?(args, "target_ref") ->
        {:error, :invalid_delivery_search}

      Map.has_key?(args, "target_ref") and not Map.has_key?(targets(request), args["target_ref"]) ->
        {:error, :delivery_search_range_unavailable}

      Map.has_key?(args, "source_ref") and not Map.has_key?(sources(request), args["source_ref"]) ->
        {:error, :delivery_search_range_unavailable}

      true ->
        {:ok,
         if(Map.has_key?(args, "query"),
           do: Map.update!(args, "query", &String.trim/1),
           else: args
         ), 0, nil}
    end
  end

  defp valid_query?(q), do: is_binary(q) and String.trim(q) != "" and String.length(q) <= 160

  defp locate(work, scope, selector) do
    selected_source = selector["source_ref"]

    session_ids =
      if selected_source,
        do: for({id, _} <- scope.sessions, source_ref(work, id) == selected_source, do: id),
        else: []

    if selected_source && length(session_ids) != 1 do
      {:error, :delivery_search_range_unavailable}
    else
      pattern = if selector["query"], do: Regex.compile!(Regex.escape(selector["query"]), "iu")

      entries =
        if selected_source,
          do: Enum.filter(scope.entries, &(&1["source_session_id"] in session_ids)),
          else: scope.entries

      {hits, missing} =
        Enum.reduce(entries, {[], 0}, fn entry, {hits, missing} ->
          p = entry["payload"] || %{}
          target_refs = delivery_targets(work, entry)
          fields = visible_fields(entry)
          snippet = match_fields(fields, pattern)

          cond do
            pattern && is_nil(snippet) ->
              {hits, missing}

            selector["chapter_seq"] && entry["artifact_type"] != "prose_fragment" ->
              {hits, missing}

            selector["chapter_seq"] && is_nil(chapter_seq(entry)) ->
              {hits, missing + 1}

            selector["chapter_seq"] && chapter_seq(entry) != selector["chapter_seq"] ->
              {hits, missing}

            selector["target_ref"] && selector["target_ref"] not in target_refs ->
              {hits, missing}

            true ->
              base = %{
                "artifact_ref" => "artifact:" <> entry["artifact_id"],
                "artifact_type" => entry["artifact_type"],
                "title" => entry["title"],
                "delivered_at" => entry["source_delivered_at"],
                "target_refs" => target_refs,
                "chapter_seq" => chapter_seq(entry),
                "current_chapter_seq" => scope.positions[p["chapter_id"]],
                "prospective_chapter" => not is_nil(ProseCreation.new_chapter_title(p)),
                "draft_number" => entry["draft_number"],
                "draft_origin" => entry["draft_origin"],
                "previous_ref" => get_in(entry, ["revision_source", "artifact_ref"]),
                "readable" => readable?(entry)
              }

              base =
                case Map.fetch(scope.sessions, entry["source_session_id"]) do
                  {:ok, label} ->
                    Map.merge(base, %{
                      "source_ref" => source_ref(work, entry["source_session_id"]),
                      "source_label" => label
                    })

                  :error ->
                    Map.put(base, "source_label", "原对话称呼未核实")
                end

              {[
                 Map.merge(base, snippet || %{}) |> Map.reject(fn {_, value} -> is_nil(value) end)
                 | hits
               ], missing}
          end
        end)

      sorted = Enum.sort_by(hits, &{&1["delivered_at"], &1["artifact_ref"]}, :desc)

      omissions =
        for {reason, count} <- [
              {"historical_chapter_position_unknown", missing},
              {"original_unreadable", Enum.count(sorted, &(not &1["readable"]))}
            ],
            count > 0,
            do: %{"reason" => reason, "count" => count}

      {:ok, sorted, omissions}
    end
  end

  defp readable?(%{"artifact_type" => "prose_fragment"} = entry),
    do: match?({:ok, _, _}, NovelApplication.MaterialSource.candidate_material(entry))

  defp readable?(entry), do: is_map(entry["payload"])

  defp chapter_seq(%{
         "artifact_type" => "prose_fragment",
         "payload" => %{"chapter_seq_complete" => true, "chapter_seq" => seq}
       })
       when is_integer(seq) and seq > 0, do: seq

  defp chapter_seq(_), do: nil

  defp delivery_targets(work, %{"artifact_type" => type, "payload" => p}) when is_map(p) do
    refs =
      case type do
        "prose_fragment" ->
          direct = [
            if(is_binary(p["chapter_id"]), do: "chapter:" <> p["chapter_id"]),
            if(is_binary(p["scene_id"]), do: "scene:" <> p["scene_id"])
          ]

          slots =
            for %{"object_ref" => ref, "binding" => %{"slot_ref" => slot}} <-
                  List.wrap(p["target_path"]),
                ref in direct,
                do: slot

          direct ++ slots

        "character_seed" ->
          [get_in(p, ["profile_for", "ref"]), get_in(p, ["revision", "basis", "ref"])]

        "world_setting" ->
          [get_in(p, ["replacement", "basis", "ref"])]

        "work_profile" ->
          ["work:" <> work]

        "outline" ->
          main = p["main_outline"] || %{}
          plans = List.wrap(main["volume_plans"]) ++ List.wrap(p["designs"])
          [main["target_ref"] | Enum.map(plans, & &1["target_ref"])]

        "structure" ->
          Enum.flat_map(List.wrap(p["operations"]), fn operation ->
            Enum.map(
              ~w(object_ref slot_ref source_slot_ref target_slot_ref first_slot_ref second_slot_ref),
              &operation[&1]
            )
          end)

        _ ->
          []
      end

    Enum.filter(refs, &valid_target?/1) |> Enum.uniq()
  end

  defp delivery_targets(_, _), do: []

  # These are the delivered author's title and literary fields, not arbitrary
  # nested payload values. Structured previews are generated by the actual
  # domain proposal for the author's display, not by inspecting identifiers.
  defp visible_fields(entry) do
    p = entry["payload"] || %{}

    extra =
      case entry["artifact_type"] do
        "prose_fragment" ->
          values(p, ~w(chapter_title body formatting_preview)) ++
            Enum.flat_map(List.wrap(p["items"]), fn item ->
              values(item, ~w(body before)) |> Enum.map(fn {k, v} -> {"item." <> k, v} end)
            end)

        "character_seed" ->
          values(p, ~w(name role summary aliases)) ++
            Enum.map(
              values(get_in(p, ["revision", "before"]) || %{}, ~w(name role summary aliases)),
              fn {field, value} -> {"before." <> field, value} end
            )

        "world_setting" ->
          values(p, ~w(title content tags)) ++ values(p["replacement"] || %{}, ["before"])

        "work_profile" ->
          values(p, WorkProfile.keys())

        type when type in ["outline", "structure"] ->
          values(p, ~w(title preview))

        _ ->
          []
      end

    [{"title", entry["title"]} | extra]
    |> Enum.filter(fn {_, text} -> is_binary(text) and text != "" end)
  end

  defp values(map, keys) when is_map(map) do
    Enum.flat_map(keys, fn field ->
      case map[field] do
        s when is_binary(s) -> [{field, s}]
        n when is_integer(n) -> [{field, Integer.to_string(n)}]
        list when is_list(list) -> for s <- list, is_binary(s), do: {field, s}
        _ -> []
      end
    end)
  end

  defp values(_, _), do: []

  defp match_fields(fields, nil) do
    case Enum.find(fields, fn {key, _} -> key != "title" end) || List.first(fields) do
      {field, text} ->
        %{
          "preview_in" => field,
          "snippet" =>
            String.slice(text, 0, 120) <> if(String.length(text) > 120, do: "…", else: "")
        }

      nil ->
        %{}
    end
  end

  defp match_fields(fields, pattern) do
    Enum.find_value(fields, fn {field, text} ->
      case Regex.run(pattern, text, return: :index) do
        [{start, len}] ->
          before = String.length(binary_part(text, 0, start))
          found = String.length(binary_part(text, start, len))
          offset = max(before - 40, 0)
          count = max(found + 80, 120)

          snippet =
            if(offset > 0, do: "…", else: "") <>
              String.slice(text, offset, count) <>
              if(offset + count < String.length(text), do: "…", else: "")

          %{"match_in" => field, "snippet" => snippet}

        _ ->
          nil
      end
    end)
  end

  defp observation(matches, omissions, selector, offset, version, request, call_id, empty_book) do
    page = Enum.slice(matches, offset, @page_size)
    total = length(matches)
    next_offset = if offset + length(page) < total, do: offset + length(page)
    cursor = if next_offset, do: cursor_ref(request, selector, version, next_offset)

    summary =
      cond do
        empty_book -> "本书当前还没有可查的实际交付。"
        page != [] -> "本页找到#{length(page)}份交付稿。按交付时间、目标和修订来路辨认；不要默认选最新。"
        selector["query"] -> "在本次可核范围内没找到这段连续文字。可换较短原词，不能据此断言没有这份稿。"
        true -> "在本次可核范围内未找到对应交付。请核对交付时的位置或来源。"
      end

    summary =
      summary <>
        Enum.map_join(omissions, "", fn
          %{"reason" => "historical_chapter_position_unknown"} -> "部分交付的历史章号未知，不能将结果视为完整。"
          %{"reason" => "original_unreadable"} -> "部分命中目前只能定位，尚不能读回原件，不要据此改稿。"
        end) <>
        if(cursor, do: " 还有命中，续查只传 cursor=#{cursor}。", else: " 本次可核实的命中已返回完。") <>
        if(Enum.any?(page, & &1["readable"]),
          do: " 要核内容，用可读原件引用 read_delivery；定位不授权修改。",
          else: ""
        )

    content = %{
      "tool" => @tool,
      "material_kind" => "delivery_search",
      "selector" => selector,
      "matches" => page,
      "omissions" => omissions,
      "summary" => summary
    }

    content = if cursor, do: Map.put(content, "next_cursor", cursor), else: content

    %{
      call_id: call_id,
      status: if(next_offset || omissions != [], do: "partial", else: "ok"),
      source_refs: [],
      next_offset: next_offset,
      versions: Observation.version_binding(call_id, version),
      coverage: %{
        "kind" => "delivery_search",
        "offset" => offset,
        "returned" => length(page),
        "total" => total,
        "has_more" => not is_nil(next_offset),
        "complete" => is_nil(next_offset) and omissions == []
      },
      content: content
    }
  end

  def error_message(:delivery_search_changed), do: "上次结果已变化。请按原条件重新查，不要拼接两次结果。"
  def error_message(:invalid_delivery_cursor), do: "续查只传原工具实际返回的当前续查标记；请按原条件重新查。"
  def error_message(:delivery_search_range_unavailable), do: "本次无法核实指定目标或来源，未扩大查询范围。"
  def error_message(_), do: "请提供一条本次可用的查稿线索（非空原词、正整数历史章号、实际目标或来源）；无效条件未查询。"
end

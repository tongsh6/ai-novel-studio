defmodule NovelApplication.WritingRuleRead do
  @moduledoc "现役全书写作要求查阅：只从本书已确认的风格规则与创作约束分页供给，按类别、按词、组合、定点或续读返回。"
  alias NovelApplication.{MaterialPage, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{Observation, Scope}
  alias NovelPersistence.WorkArchiveRepo

  @tool "read_writing_rules"
  @version "read_writing_rules/v1"
  @types ~w(STYLE_RULE CONSTRAINT)

  @description [
    "查本书当前已确认的风格规则和创作约束，弄清全书怎样写、哪些情节手段受到限制。",
    "作者要核对正式要求，或写作、改稿、审读、拟定新要求时依据不足，就用本工具。已有完整有效的依据可直接用。整体文风查作品概况，局部要求看当前委托、所指原稿和作者取舍，世界规律另查。",
    "传 {} 合查两类，不确定类别时先合查。按当前提供的条件缩小范围，同名先核条文和出处。先看这条要求是否适用于眼前的人物、场景和稿件。相容要求一起遵守。对同一问题，依次参考有效反馈、局部委托、上层委托、长期偏好和样本。局部例外只限指定范围，不能用含糊反馈推翻明确限制。确有冲突，查证后仍影响本次写法且需要作者决定时，只问这一处。",
    "facts 逐条列出结果，ref 用于定位。data.type 中 STYLE_RULE 管表达，CONSTRAINT 管内容取舍。读 data.content 核原意，data.summary 和 data.tags 只帮助查找。按版本和覆盖范围使用。局部没找到不能推断全书没有，档案为空也要遵守适用的作者要求。续读只传 cursor，值取上页的 next_cursor。查阅不授权改写或采用。"
  ]

  @rule_type %{
    "type" => "string",
    "enum" => @types,
    "description" => "只看一种时选对应类别。省略就合查两类。"
  }

  @query %{
    "type" => "string",
    "minLength" => 1,
    "description" => "填标题、条文或标签中可能出现的一个词句。可同时限定类别。没命中可换词或浏览。"
  }

  def tool, do: @tool

  def spec(request \\ nil) do
    {targets, cursors} = if request, do: {targets(request), cursors(request)}, else: {%{}, %{}}

    properties =
      %{"rule_type" => @rule_type, "query" => @query}
      |> put_targets(targets)
      |> put_cursors(cursors)

    shapes =
      [
        shape(%{}, []),
        shape(%{"rule_type" => @rule_type}, ["rule_type"]),
        shape(%{"query" => @query}, ["query"]),
        shape(%{"rule_type" => @rule_type, "query" => @query}, ["rule_type", "query"])
      ] ++
        if(Map.has_key?(properties, "target_ref"),
          do: [shape(%{"target_ref" => properties["target_ref"]}, ["target_ref"])],
          else: []
        ) ++
        if(Map.has_key?(properties, "cursor"),
          do: [shape(%{"cursor" => properties["cursor"]}, ["cursor"])],
          else: []
        )

    %{
      name: @tool,
      schema_version: @version,
      description: Enum.join(@description, "\n\n"),
      input_schema: %{
        "type" => "object",
        "properties" => properties,
        "additionalProperties" => false,
        "oneOf" => shapes
      }
    }
  end

  defp put_targets(properties, targets) when map_size(targets) == 0, do: properties

  defp put_targets(properties, targets) do
    Map.put(properties, "target_ref", %{
      "type" => "string",
      "enum" => Map.keys(targets),
      "description" =>
        "选本工具提供的 ref，不要用标题、稿件或取材引用代替。本次可读条目（数据）" <>
          Jason.encode!(targets)
    })
  end

  defp put_cursors(properties, cursors) when map_size(cursors) == 0, do: properties

  defp put_cursors(properties, cursors) do
    Map.put(properties, "cursor", %{
      "type" => "string",
      "enum" => Map.keys(cursors),
      "description" =>
        "只传本工具上页返回的 next_cursor。换类别、换词、换目标或版本变化时重新查。可续读（数据）" <>
          Jason.encode!(cursors)
    })
  end

  defp shape(properties, required) do
    %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }
  end

  defp targets(%RequestIR{supply: %{}, run: %{work_id: _}} = request) do
    direction = Scope.current_work_direction(RequestIR.supplied_messages(request)) || %{}

    facts =
      Enum.flat_map(Observation.usable_observations(request), fn obs ->
        List.wrap(obs.content["facts"])
      end) ++ List.wrap(direction["rules"])

    stale =
      for obs <- Observation.visible_observations(request),
          obs.status == "stale",
          ref <- obs.source_refs,
          is_binary(ref) and String.starts_with?(ref, "memory:"),
          into: %{},
          do: {ref, ref}

    Enum.reduce(facts, stale, fn
      %{"ref" => "memory:" <> _ = ref, "data" => %{"type" => type} = data}, acc
      when type in @types ->
        Map.put(acc, ref, data["summary"] || ref)

      _, acc ->
        acc
    end)
  end

  defp targets(_), do: %{}

  defp cursors(%RequestIR{supply: %{}} = request) do
    for obs <- MaterialPage.cursor_observations(request, @tool),
        %{"next_cursor" => cursor, "selector" => selector} <- [obs.content],
        into: %{},
        do: {cursor, selector}
  end

  defp cursors(_), do: %{}

  def read(work, args, %RequestIR{supply: %{}, run: %{work_id: work}} = request, call_id) do
    with true <- RequestIR.Tools.schema_version(request, @tool) == @version,
         {:ok, selector, offset, prior} <- selection(args, request),
         {:ok, entries} <- entries(work, selector),
         version = MaterialPage.version(entries),
         true <- (is_nil(prior) or prior == version) || {:error, :writing_rule_read_changed},
         {:ok, page} <- MaterialPage.page(entries, offset) do
      {:ok, observation(page, selector, version, request, call_id)}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_writing_rule_read}
    end
  end

  def read(_, _, _, _), do: {:error, :invalid_writing_rule_read}

  def version(work, selector) do
    with {:ok, entries} <- entries(work, selector),
         do: {:ok, MaterialPage.version(entries)}
  end

  defp selection(%{"cursor" => cursor} = args, request)
       when map_size(args) == 1 and is_binary(cursor) do
    case Enum.find(
           MaterialPage.cursor_observations(request, @tool),
           &(&1.content["next_cursor"] == cursor)
         ) do
      %{content: %{"selector" => selector}, next_offset: offset} = obs when is_integer(offset) ->
        {:ok, selector, offset, Observation.source_version(obs)}

      _ ->
        {:error, :invalid_writing_rule_cursor}
    end
  end

  defp selection(%{"target_ref" => ref} = args, request)
       when map_size(args) == 1 and is_binary(ref) do
    if Map.has_key?(targets(request), ref),
      do: {:ok, %{"target_ref" => ref}, 0, nil},
      else: {:error, :invalid_writing_rule_target}
  end

  defp selection(args, _request) when is_map(args) do
    allowed = ~w(rule_type query)

    if Map.keys(args) -- allowed == [] and
         (not Map.has_key?(args, "rule_type") or args["rule_type"] in @types) and
         (not Map.has_key?(args, "query") or
            (is_binary(args["query"]) and String.trim(args["query"]) != "")) do
      selector =
        %{}
        |> put_if("rule_type", args["rule_type"])
        |> put_if("query", if(is_binary(args["query"]), do: String.trim(args["query"])))

      {:ok, selector, 0, nil}
    else
      {:error, :invalid_writing_rule_read}
    end
  end

  defp selection(_, _), do: {:error, :invalid_writing_rule_read}

  defp put_if(map, _key, nil), do: map
  defp put_if(map, key, value), do: Map.put(map, key, value)

  defp entries(work, %{} = selector) do
    cond do
      Map.has_key?(selector, "target_ref") ->
        case selector["target_ref"] do
          "memory:" <> id when id != "" ->
            case WorkArchiveService.asset_entries(
                   "rules",
                   WorkArchiveRepo.writing_rules(work, id)
                 ) do
              [fact] -> {:ok, [fact]}
              _ -> {:error, :writing_rule_target_unavailable}
            end

          _ ->
            {:error, :invalid_writing_rule_target}
        end

      Map.keys(selector) -- ~w(rule_type query) == [] ->
        entries =
          work
          |> WorkArchiveRepo.writing_rules()
          |> then(&WorkArchiveService.asset_entries("rules", &1))
          |> Enum.filter(&rule_match?(&1, selector))

        {:ok, entries}

      true ->
        {:error, :invalid_writing_rule_read}
    end
  end

  defp entries(_, _), do: {:error, :invalid_writing_rule_read}

  defp rule_match?(%{"data" => data}, selector) do
    type_ok? = is_nil(selector["rule_type"]) or data["type"] == selector["rule_type"]
    query_ok? = is_nil(selector["query"]) or query_match?(data, selector["query"])
    type_ok? and query_ok?
  end

  defp query_match?(data, query) do
    fields = [data["summary"], data["content"] | List.wrap(data["tags"])]
    Enum.any?(fields, &(is_binary(&1) and String.contains?(&1, query)))
  end

  defp observation(page, selector, version, request, call_id) do
    facts = page.entries
    cursor = next_cursor(page, selector, version, request)

    content =
      %{
        "tool" => @tool,
        "selector" => selector,
        "facts" => facts,
        "summary" => summary(selector, facts, page)
      }
      |> then(fn content ->
        if cursor, do: Map.put(content, "next_cursor", cursor), else: content
      end)

    refs =
      for %{"ref" => ref, "material_version" => v} <- facts,
          do: %{"ref" => ref, "material_version" => v}

    %{
      call_id: call_id,
      status: page.status,
      source_refs: refs,
      next_offset: page.next_offset,
      versions: Observation.version_binding(call_id, version),
      coverage: %{
        "kind" => "writing_rule_range",
        "offset" => page.offset,
        "returned" => page.returned,
        "total" => page.total
      },
      content: content
    }
  end

  defp next_cursor(%{next_offset: nil}, _selector, _version, _request), do: nil

  defp next_cursor(page, selector, version, request) do
    "writing-rule-page:" <>
      MaterialPage.version(
        {@tool, request.run.work_id, request.run.session_id, selector, version, page.next_offset}
      )
  end

  defp summary(selector, [], %{offset: 0, total: 0}) do
    cond do
      is_binary(selector["query"]) ->
        "本次范围内没有相同字样。可换词或取消筛选，不能据此断定没有相关要求。"

      is_binary(selector["rule_type"]) ->
        "本次所查类别没有已确认条目。不能由此判断另一类。"

      true ->
        "本书当前没有已确认的全书风格规则和创作约束。仍须核对适用的作者要求，无需先建规则才能写。"
    end
    |> append("局部没找到不能推断全书没有，档案为空也要遵守适用的作者要求。")
  end

  defp summary(selector, facts, page) do
    base =
      cond do
        is_binary(selector["query"]) and length(facts) > 1 ->
          "有多个可能对象，先按条文、适用范围和出处辨认，不默认选第一条。"

        is_binary(selector["target_ref"]) ->
          "已按引用读到所指定的写作要求，完整条文见 data.content。"

        true ->
          "按版本和覆盖范围使用已查到条文；STYLE_RULE 管表达，CONSTRAINT 管内容取舍。局部没找到不能推断全书没有。"
      end

    base <> continuation_hint(page)
  end

  defp continuation_hint(page) do
    if page.next_offset,
      do: " 还有材料未读；只传 next_cursor 沿同版继续。条目跨页时按 part_index 和 part_count 核齐再引用整条要求。",
      else: ""
  end

  defp append(summary, hint), do: summary <> " " <> hint
end

defmodule NovelApplication.WorldRuleRead do
  @moduledoc "现役世界规则查阅：只从本书已确认世界规则分页供给，按浏览、按词、定点或续读返回。"
  alias NovelApplication.{MaterialPage, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{Observation, Scope}
  alias NovelPersistence.WorkArchiveRepo

  @tool "read_world_rules"
  @version "read_world_rules/v1"

  @description [
    "查本书当前已确认的世界规则，核对完整条文、适用条件、限制、例外和后果。",
    "作者要核对正式条文，或写作、回改、审读、拟规则稿时依据不足，就用本工具。已有完整有效的依据可直接用。核实实际事件、人物所知、作者取舍、写法要求或未采用稿，查相应原件。",
    "浏览传 {}。按本次可用的条件查找，同名先核原文和出处。分清做不到、不准做、通常不做和人物以为做不到。回写旧事另核当时施行的规定。有人违令不证明规则失效。",
    "facts 列出查到的条目，ref 用于定位，完整条文看 data.content。data.summary 和 data.tags 只帮助查找。按版本和覆盖范围使用，局部未命中不能推断全书没有。续读只传上页 next_cursor 作为 cursor。辅助分项只用同版已核实的部分。分项缺失、待核或与条文冲突时，以正式条文为准。原文足够就继续写，不等整理，不用失效值计算。查阅不改变作品或授予替换权。"
  ]

  @query %{
    "type" => "string",
    "minLength" => 1,
    "description" => "填规则标题、条文或标签中可能出现的一个词句。没命中可换词或浏览。"
  }

  def tool, do: @tool

  def spec(request \\ nil) do
    {targets, cursors} = if request, do: {targets(request), cursors(request)}, else: {%{}, %{}}

    properties =
      %{"query" => @query}
      |> put_targets(targets)
      |> put_cursors(cursors)

    shapes =
      [shape(%{}, [])] ++
        if(Map.has_key?(properties, "query"),
          do: [shape(%{"query" => @query}, ["query"])],
          else: []
        ) ++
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
        "从本次提供的规则 ref 中选一条。不要填标题、章号、取材引用或稿件引用。本次可读规则（数据）" <>
          Jason.encode!(targets)
    })
  end

  defp put_cursors(properties, cursors) when map_size(cursors) == 0, do: properties

  defp put_cursors(properties, cursors) do
    Map.put(properties, "cursor", %{
      "type" => "string",
      "enum" => Map.keys(cursors),
      "description" =>
        "只传本工具上页的 next_cursor。换目标、换条件或来源变更时重新查。可续读（数据）" <>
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
      %{"ref" => "memory:" <> _ = ref, "data" => %{"type" => "WORLD_RULE"} = data}, acc ->
        Map.put(acc, ref, data["summary"] || ref)

      _, acc ->
        acc
    end)
  end

  defp targets(_), do: %{}

  defp cursors(%RequestIR{supply: %{}} = request) do
    for obs <- Observation.usable_observations(request),
        %{"tool" => @tool, "next_cursor" => cursor, "selector" => selector} <- [obs.content],
        is_binary(cursor),
        into: %{},
        do: {cursor, selector}
  end

  defp cursors(_), do: %{}

  def read(work, args, %RequestIR{supply: %{}, run: %{work_id: work}} = request, call_id) do
    with true <- RequestIR.Tools.schema_version(request, @tool) == @version,
         {:ok, selector, offset, prior} <- selection(args, request),
         {:ok, entries} <- entries(work, selector),
         version = MaterialPage.version(entries),
         true <- (is_nil(prior) or prior == version) || {:error, :world_rule_read_changed},
         {:ok, page} <- MaterialPage.page(entries, offset) do
      {:ok, observation(page, selector, version, request, call_id)}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_world_rule_read}
    end
  end

  def read(_, _, _, _), do: {:error, :invalid_world_rule_read}

  def version(work, selector) do
    with {:ok, entries} <- entries(work, selector),
         do: {:ok, MaterialPage.version(entries)}
  end

  defp selection(%{"cursor" => cursor} = args, request)
       when map_size(args) == 1 and is_binary(cursor) do
    case Enum.find(Observation.usable_observations(request), fn obs ->
           obs.content["tool"] == @tool and obs.content["next_cursor"] == cursor
         end) do
      %{content: %{"selector" => selector}, next_offset: offset} = obs when is_integer(offset) ->
        {:ok, selector, offset, Observation.source_version(obs)}

      _ ->
        {:error, :invalid_world_rule_cursor}
    end
  end

  defp selection(args, request) when is_map(args) do
    case args do
      %{} when map_size(args) == 0 ->
        {:ok, %{}, 0, nil}

      %{"query" => query} when map_size(args) == 1 and is_binary(query) ->
        if String.trim(query) != "",
          do: {:ok, %{"query" => String.trim(query)}, 0, nil},
          else: {:error, :invalid_world_rule_read}

      %{"target_ref" => ref} when map_size(args) == 1 and is_binary(ref) ->
        if Map.has_key?(targets(request), ref),
          do: {:ok, %{"target_ref" => ref}, 0, nil},
          else: {:error, :invalid_world_rule_target}

      _ ->
        {:error, :invalid_world_rule_read}
    end
  end

  defp selection(_, _), do: {:error, :invalid_world_rule_read}

  defp entries(work, %{} = selector) do
    case selector do
      %{} when map_size(selector) == 0 ->
        {:ok, world_rule_entries(work)}

      %{"query" => query} ->
        {:ok, Enum.filter(world_rule_entries(work), &query_match?(&1, query))}

      %{"target_ref" => "memory:" <> id} ->
        case WorkArchiveService.asset_entries("rules", WorkArchiveRepo.world_rules(work, id)) do
          [fact] -> {:ok, [fact]}
          _ -> {:error, :world_rule_target_unavailable}
        end

      _ ->
        {:error, :invalid_world_rule_read}
    end
  end

  defp entries(_, _), do: {:error, :invalid_world_rule_read}

  defp world_rule_entries(work) do
    WorkArchiveService.asset_entries("rules", WorkArchiveRepo.world_rules(work))
  end

  defp query_match?(%{"data" => data}, query) do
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
        "kind" => "world_rule_range",
        "offset" => page.offset,
        "returned" => page.returned,
        "total" => page.total
      },
      content: content
    }
  end

  defp next_cursor(%{next_offset: nil}, _selector, _version, _request), do: nil

  defp next_cursor(page, selector, version, request) do
    "world-rule-page:" <>
      MaterialPage.version(
        {@tool, request.run.work_id, request.run.session_id, selector, version, page.next_offset}
      )
  end

  defp summary(selector, [], %{offset: 0, total: 0}) do
    if is_binary(selector["query"]) do
      "本次范围内没找到相同字样。可换词或浏览。核对故事实际发生过什么，请读正式原章。"
    else
      "本书当前没有已确认的世界规则条目。作者取舍和正文仍可能有依据，不必先建规则。"
    end
  end

  defp summary(selector, facts, page) do
    base =
      cond do
        is_binary(selector["query"]) and length(facts) > 1 ->
          "有多条可能符合。先核完整原文与出处，不能默认选第一条。"

        is_binary(selector["target_ref"]) ->
          "已按引用读到所指定的规则，完整条文见 data.content。"

        true ->
          "按版本和覆盖范围使用已查到条文；局部未命中不能推断全书没有。回写旧事另核当时施行的规定，分项缺失或与条文冲突时以正式条文为准。"
      end

    base <> continuation_hint(page)
  end

  defp continuation_hint(page) do
    if page.next_offset,
      do: " 本次只读到部分结果；只传 next_cursor 沿同版继续，收齐前不能当作完整规则。",
      else: ""
  end
end

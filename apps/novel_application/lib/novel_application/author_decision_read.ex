defmodule NovelApplication.AuthorDecisionRead do
  @moduledoc "The work-scoped author-decision read. The model can only continue a real qualified result."
  alias NovelApplication.MaterialPage
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelPersistence.WorkDecisionRepo

  @tool "read_author_decisions"
  @views ~w(decisions later history)

  def tool, do: @tool
  def path(args \\ %{}), do: %{"tool" => @tool, "arguments" => args}

  def spec(request \\ nil) do
    targets = targets(request)
    cursors = cursors(request)

    properties = %{
      "view" => %{
        "type" => "string",
        "enum" => @views,
        "description" => "decisions 只看已定取舍。later 只看暂缓事项。history 查变更、撤回和暂缓事项的去向。"
      },
      "query" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "填一个可能出现的称呼或词句，按字面找。命中只帮助定位，不能凭同名认人。target_ref 和 query 只选一个。"
      }
    }

    properties =
      if targets == %{},
        do: properties,
        else:
          Map.put(properties, "target_ref", %{
            "type" => "string",
            "enum" => Map.keys(targets),
            "description" =>
              "从本次选项中选一项。选事项查原意和出处，选对象或范围只查明确关联的记录。具体事项单独查，回看变更才加 view=history。可选目标（数据）" <>
                Jason.encode!(targets)
          })

    properties =
      if cursors == %{},
        do: properties,
        else:
          Map.put(properties, "cursor", %{
            "type" => "string",
            "enum" => Map.keys(cursors),
            "description" => "只传本次要续读的 next_cursor。换条件重新查。可续读（数据）" <> Jason.encode!(cursors)
          })

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description:
        Enum.join(
          [
            "查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。",
            "作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。",
            "传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。",
            "先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。",
            "history 只解释来历。撤回不恢复旧版，也不代表作者选了相反的写法。"
          ],
          "\n\n"
        ),
      input_schema: %{
        "type" => "object",
        "properties" => properties,
        "additionalProperties" => false,
        "oneOf" =>
          first_schemas(properties) ++
            if(Map.has_key?(properties, "cursor"),
              do: [shape(properties, ["cursor"], ["cursor"])],
              else: []
            )
      }
    }
  end

  defp first_schemas(properties) do
    targets = get_in(properties, ["target_ref", "enum"]) || []
    {decisions, objects} = Enum.split_with(targets, &NovelDomain.WorkDecision.reference?/1)

    object_schema =
      if objects == [],
        do: [],
        else: [
          shape(put_in(properties["target_ref"]["enum"], objects), ~w(view target_ref), [
            "target_ref"
          ])
        ]

    decision_schema =
      if decisions == [],
        do: [],
        else: [
          properties
          |> put_in(["target_ref", "enum"], decisions)
          |> put_in(["view", "enum"], ["history"])
          |> shape(~w(view target_ref), ["target_ref"])
        ]

    [shape(properties, ~w(view), []), shape(properties, ~w(view query), ["query"])] ++
      object_schema ++ decision_schema
  end

  defp shape(properties, keys, required),
    do: %{
      "type" => "object",
      "properties" => Map.take(properties, keys),
      "required" => required,
      "additionalProperties" => false
    }

  defp targets(%RequestIR{supply: %{}, run: %{work_id: work}} = request) do
    direction = RequestIR.Scope.current_work_direction(request.messages) || %{}
    observations = Observation.usable_observations(request)

    observations_facts =
      Enum.flat_map(observations, fn obs ->
        content = obs.content
        List.wrap(content["facts"]) ++ Enum.map(obs.source_refs, &RequestIR.json_value/1)
      end)

    # A stale read's visible locator can request a new read, never serve as material.
    old_locators =
      for obs <- Observation.visible_observations(request),
          obs.status == "stale",
          ref <- obs.source_refs,
          is_binary(ref),
          do: ref

    facts =
      List.wrap(direction["decisions"]) ++
        List.wrap(direction["later"]) ++ observations_facts ++ old_locators

    entries =
      Enum.flat_map(facts, fn
        %{"ref" => ref} = fact ->
          [{ref, fact_label(fact)}] ++ subject_target(fact) ++ scope_target(fact)

        ref when is_binary(ref) ->
          [{ref, ref}]

        _ ->
          []
      end)
      |> Enum.filter(fn {ref, _} -> allowed_ref?(ref) end)

    Map.new([{"work:" <> work, "本书 · 全书范围"} | entries])
  end

  defp targets(_), do: %{}

  defp subject_target(%{"data" => %{"subject" => %{"ref" => ref, "name" => name}}})
       when is_binary(ref),
       do: [{ref, name || ref}]

  defp subject_target(_), do: []

  defp scope_target(%{"data" => %{"scope" => %{"ref" => ref}}}) when is_binary(ref),
    do: [{ref, ref}]

  defp scope_target(_), do: []

  defp fact_label(fact) do
    data = fact["data"] || %{}
    raw = data["statement"] || data["title"] || data["name"] || fact["ref"]
    if is_binary(raw), do: String.slice(raw, 0, 60), else: fact["ref"]
  end

  defp allowed_ref?(ref) when is_binary(ref),
    do:
      NovelDomain.WorkDecision.reference?(ref) or
        String.starts_with?(ref, ~w(chapter: character: memory:))

  defp allowed_ref?(_), do: false

  defp cursors(%RequestIR{supply: %{}} = request) do
    for obs <- Observation.usable_observations(request),
        %{"tool" => @tool, "next_cursor" => cursor, "selector" => selector} <- [obs.content],
        is_binary(cursor),
        into: %{},
        do: {cursor, selector}
  end

  defp cursors(_), do: %{}

  def read(work, args, %RequestIR{supply: %{}, run: %{work_id: work}} = request, call_id) do
    with true <- RequestIR.Tools.schema_version(request, @tool) == @tool <> "/v1",
         {:ok, selector, offset, prior} <- selection(work, args, request),
         {:ok, entries} <- WorkDecisionRepo.authoring_entries(work, selector),
         version = MaterialPage.version(entries),
         true <- (is_nil(prior) or prior == version) || {:error, :decision_read_changed},
         {:ok, page} <- MaterialPage.page(entries, offset) do
      {:ok, observation(page, entries, selector, version, request, call_id)}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_decision_read}
    end
  end

  def read(_, _, _, _), do: {:error, :invalid_decision_read}

  def version(work, selector) do
    with {:ok, entries} <- WorkDecisionRepo.authoring_entries(work, selector),
         do: {:ok, MaterialPage.version(entries)}
  end

  defp selection(_work, %{"cursor" => cursor} = args, request)
       when map_size(args) == 1 and is_binary(cursor) do
    case Enum.find(Observation.usable_observations(request), fn obs ->
           obs.content["tool"] == @tool and obs.content["next_cursor"] == cursor
         end) do
      %{content: %{"selector" => selector}, next_offset: offset} = obs when is_integer(offset) ->
        {:ok, selector, offset, Observation.source_version(obs)}

      _ ->
        {:error, :invalid_decision_cursor}
    end
  end

  defp selection(_work, args, request) do
    target = args["target_ref"]
    query = args["query"]
    view = args["view"]

    cond do
      Map.keys(args) -- ~w(view target_ref query) != [] ->
        {:error, :invalid_decision_read}

      Map.has_key?(args, "view") and view not in @views ->
        {:error, :invalid_decision_read}

      Map.has_key?(args, "target_ref") and Map.has_key?(args, "query") ->
        {:error, :invalid_decision_read}

      Map.has_key?(args, "target_ref") and not Map.has_key?(targets(request), target) ->
        {:error, :invalid_decision_target}

      is_binary(target) and NovelDomain.WorkDecision.reference?(target) and
          view not in [nil, "history"] ->
        {:error, :invalid_decision_read}

      Map.has_key?(args, "query") and (not is_binary(query) or String.trim(query) == "") ->
        {:error, :invalid_decision_read}

      true ->
        {:ok, args, 0, nil}
    end
  end

  defp observation(page, entries, selector, version, request, call_id) do
    views = if is_binary(selector["view"]), do: [selector["view"]], else: ["decisions", "later"]

    coverage =
      Enum.reduce(@views, {%{}, 0}, fn view, {acc, start} ->
        group = Enum.filter(entries, &(&1["view"] == view))
        total = MaterialPage.unit_count(group)
        seen = Enum.count(page.entries, &(&1["view"] == view))

        status =
          cond do
            view not in views -> "not_queried"
            total == 0 -> "empty"
            seen == total -> "complete"
            seen == 0 -> "not_reached"
            true -> "partial"
          end

        {Map.put(acc, view, %{
           "status" => status,
           "total_units" => total,
           "returned_units" => seen,
           "start" => start,
           "source_version" => if(view in views, do: MaterialPage.version(group))
         }), start + total}
      end)
      |> elem(0)

    counts =
      for view <- views,
          into: %{},
          do: {view, Enum.count(page.entries, &(&1["view"] == view and Map.has_key?(&1, "data")))}

    summary =
      case views do
        ["decisions", "later"] -> "本页读到已定#{counts["decisions"]}项，暂缓#{counts["later"]}项。"
        ["decisions"] -> "本页读到已定取舍#{counts["decisions"]}项。未查暂缓事项。"
        ["later"] -> "本页读到暂缓事项#{counts["later"]}项。未查已定取舍。"
        ["history"] -> "以下是所查范围的变更记录，仅供回查。要按现行取舍创作，请查当前有效项。"
      end

    summary =
      cond do
        is_binary(selector["query"]) ->
          summary <> " 只查了“#{selector["query"]}”的字面命中。命中题面不等于作者选定了这种写法。"

        is_binary(selector["target_ref"]) ->
          summary <> " 这里只列与目标明确关联的记录；未绑定的称呼、其他范围的约定可能仍有关。"

        entries == [] and views == ["decisions", "later"] ->
          "本书当前没有已登记的有效取舍和明确暂缓事项。仍须遵守本次委托和已有作品依据。"

        true ->
          summary
      end

    cursor =
      if page.next_offset,
        do:
          "decision-page:" <>
            MaterialPage.version(
              {request.run.work_id, request.run.session_id, selector, version, page.next_offset}
            )

    content = %{
      "tool" => @tool,
      "selector" => selector,
      "facts" => page.entries,
      "summary" => summary
    }

    content =
      if cursor,
        do:
          Map.merge(content, %{
            "next_cursor" => cursor,
            "summary" =>
              summary <> " 本次只读到部分结果。要继续，向本工具只传 " <> Jason.encode!(%{"cursor" => cursor}) <> "。"
          }),
        else: content

    refs =
      for %{"view" => "decisions", "data" => _, "ref" => ref, "material_version" => v} <-
            page.entries,
          do: %{"ref" => ref, "material_version" => v}

    %{
      call_id: call_id,
      status: page.status,
      source_refs: refs,
      next_offset: page.next_offset,
      versions: Observation.version_binding(call_id, version),
      coverage: %{
        "kind" => "author_decision_range",
        "offset" => page.offset,
        "returned" => page.returned,
        "total" => page.total,
        "views" => coverage
      },
      content: content
    }
  end

  def facts(%{content: %{"tool" => @tool, "facts" => facts}}, view),
    do: Enum.filter(facts, &(&1["view"] == view)) |> Enum.map(&Map.delete(&1, "view"))

  def facts(_, _), do: []

  @doc "A whole current deferred entry was actually supplied, not merely a reference or a fragment."
  def supplies_later?(obs, entry) do
    Enum.any?(facts(obs, "later"), fn
      %{"data" => data} = fact ->
        put_in(fact["data"], Map.delete(data, "source")) == entry

      _ ->
        false
    end)
  end

  @doc "A current unfiltered later category was read to completion, possibly across the combined pages."
  def complete_later?(work, request) do
    Observation.usable_observations(request)
    |> Enum.filter(fn
      %{content: %{"tool" => @tool, "selector" => selector}} ->
        selector["view"] in [nil, "later"] and not Map.has_key?(selector, "target_ref") and
          not Map.has_key?(selector, "query")

      _ ->
        false
    end)
    |> Enum.group_by(&{&1.content["selector"], Observation.source_version(&1)})
    |> Enum.any?(fn {{selector, v}, observations} ->
      case version(work, selector) do
        {:ok, ^v} ->
          %{"start" => start, "total_units" => total} =
            hd(observations).coverage["views"]["later"]

          ranges =
            for obs <- observations,
                do: {obs.coverage["offset"], obs.coverage["offset"] + obs.coverage["returned"]}

          covered =
            ranges
            |> Enum.sort()
            |> Enum.reduce(start, fn {first, last}, stop ->
              if first <= stop and last > stop, do: last, else: stop
            end)

          total == 0 or covered >= start + total

        _ ->
          false
      end
    end)
  end
end

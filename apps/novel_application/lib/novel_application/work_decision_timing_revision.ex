defmodule NovelApplication.WorkDecisionTimingRevision do
  @moduledoc "调整再谈时机：按作者本次明确的新约定，更新已有暂缓事项何时再谈，原问题与原件关系保留。"
  alias NovelApplication.{AuthorInput, WorkDecisionTargets}
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo

  @tool WorkDecision.revise_deferred_timing_tool()

  def tool, do: @tool
  def spec, do: timing_spec([])

  def supply(_spec, %RequestIR{run: %{goal: %{}}} = request, answers) do
    sources = WorkDecisionTargets.sources(request, answers)
    targets = WorkDecisionTargets.deferred(request)
    refs = Enum.sort(Map.keys(sources))

    if refs == [] or targets == [] do
      []
    else
      offered = timing_spec(targets)
      labels = RequestIR.Content.author_source_labels(request)

      case refs do
        [ref] ->
          note =
            "本次已绑定一条作者发言#{if labels[ref], do: "（发言#{labels[ref]}）", else: ""}。引文只从该发言选择。"

          [%{offered | description: offered.description <> note}]

        _ ->
          schema =
            offered.input_schema
            |> put_in(["properties", "author_content_source_ref"], %{
              "type" => "string",
              "enum" => refs,
              "description" =>
                "选作者这次明确改变再谈时机的发言。本次可选发言（数据）" <>
                  Jason.encode!(Enum.map(refs, &%{"value" => &1, "label" => labels[&1] || &1}))
            })
            |> Map.put("required", ["author_content_source_ref", "items"])

          [
            %{
              offered
              | description: offered.description <> "多条发言分别提交，选择这次改变时机的那一条。",
                input_schema: schema
            }
          ]
      end
    end
  end

  def supply(_, _, _), do: []

  def select(%{"items" => [_ | _] = items} = args, context) when map_size(args) in [1, 2] do
    allowed =
      WorkDecisionTargets.sources(context.actual_request, Map.get(context, :answer_refs, []))

    selected =
      case args do
        %{"author_content_source_ref" => ref} when map_size(allowed) > 1 -> allowed[ref]
        %{} when map_size(args) == 1 and map_size(allowed) == 1 -> allowed |> Map.values() |> hd()
        _ -> nil
      end

    case selected do
      {input, row} ->
        targets =
          Map.new(WorkDecisionTargets.deferred(context.actual_request), &{&1["value"], &1})

        select_items(items, input, row, context, targets)

      nil ->
        [{nil, {:error, :author_source_required}}]
    end
  end

  def select(_, _), do: [{nil, {:error, :invalid_decision_call}}]

  defp select_items(items, input, row, context, targets) do
    {results, _seen} =
      Enum.reduce(items, {[], MapSet.new()}, fn item, {acc, seen} ->
        {pairs, used} = select_group(item, input, row, context, targets, seen)
        {acc ++ pairs, MapSet.union(seen, MapSet.new(used))}
      end)

    results
  end

  defp select_group(
         %{"timing" => selector, "later_refs" => [_ | _] = refs} = item,
         input,
         row,
         context,
         targets,
         seen
       ) do
    cond do
      Map.keys(item) -- ~w(timing later_refs) != [] ->
        invalid()

      Enum.uniq(refs) != refs or Enum.any?(refs, &MapSet.member?(seen, &1)) ->
        invalid()

      Enum.any?(refs, &(not is_binary(&1) or not Map.has_key?(targets, &1))) ->
        {[{nil, {:error, :invalid_decision_target}}], []}

      true ->
        retime(refs, selector, input, row, context, targets)
    end
  end

  defp select_group(_, _, _, _, _, _), do: invalid()

  defp invalid, do: {[{nil, {:error, :invalid_decision_input}}], []}

  defp retime(refs, selector, input, row, context, targets) do
    case AuthorInput.excerpt_reference(input, row, selector) do
      {:ok, timing, source} ->
        source = Map.put(source, "question_ref", row.content["author_question_ref"])

        pairs =
          Enum.map(refs, fn ref ->
            with %{"version" => version} <- targets[ref],
                 %WorkDecision{operation: "defer", version: ^version} = current <-
                   WorkDecisionRepo.deferred(context.work_id, ref),
                 {:ok, item} <-
                   WorkDecision.retime(current, timing, Map.put(source, "target_ref", ref)) do
              {WorkDecision.receipt_source(source, %{"source_ref" => ref}), {:ok, item}}
            else
              _ -> {nil, {:error, :work_decision_changed}}
            end
          end)

        {pairs, refs}

      {:error, {:ambiguous_author_selection, _}} ->
        {[{nil, {:error, :ambiguous_author_selection}}], []}

      _ ->
        invalid()
    end
  end

  defp timing_spec(targets) do
    quoted = Enum.map(targets, &Map.take(&1, ["value", "label"]))

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description: """
      按作者明确的新约定，更新已有暂缓事项下次何时再谈。保留同一问题、原有范围和原件，答案仍未定。
      只在作者改变了以后再谈的约定时使用。只说今天先不谈就沿本次委托处理。放弃原问题、作出决定、改变问题内容或选稿范围时不用本工具。
      选准原事项和这次的新约定。照录必要原话，保留条件和例外，不推算日期、章号或剧情结果。
      核对回执中的原问题、当前时机和是否仍未定。成功后按新约定接续，不再按旧时机催问。提前遇到必须选择的分歧，先核实依据，不能擅自选边。未核实更新时不要声称已经改好。
      """,
      input_schema: timing_schema(quoted)
    }
  end

  defp timing_schema(targets) do
    quote = AuthorInput.quote_schema()

    later_refs = %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "description" =>
        "只选要修改再谈时机的原事项，一件也用数组。本次可选事项（数据）" <>
          Jason.encode!(targets),
      "items" => %{"type" => "string"}
    }

    later_refs =
      if targets == [],
        do: later_refs,
        else: put_in(later_refs, ["items", "enum"], Enum.map(targets, & &1["value"]))

    item =
      object(
        %{
          "timing" =>
            Map.put(
              quote,
              "description",
              "选改变再谈时机的连续原话。取消原时机但仍要保留问题时，带上保留的意思。"
            ),
          "later_refs" => later_refs
        },
        ~w(timing later_refs)
      )

    object(
      %{
        "items" => %{
          "type" => "array",
          "minItems" => 1,
          "description" => "同一发言里按新的再谈约定分组，一组也用数组。",
          "items" => item
        }
      },
      ~w(items)
    )
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }
end

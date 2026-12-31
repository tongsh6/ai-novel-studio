defmodule NovelApplication.WorkDecisionDeferredWithdrawal do
  @moduledoc "撤下暂缓事项：按作者本次明确要求的原话，把指定的未决选择退出稍后决定，保留问题来历与原件。"
  alias NovelApplication.{AuthorInput, WorkDecisionTargets}
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo

  @tool WorkDecision.withdraw_deferred_tool()
  @withdraw WorkDecision.withdraw_operation()

  def tool, do: @tool
  def spec, do: withdrawal_spec([])

  def supply(_spec, %RequestIR{run: %{goal: %{}}} = request, answers) do
    sources = WorkDecisionTargets.sources(request, answers)
    targets = WorkDecisionTargets.deferred(request)
    refs = Enum.sort(Map.keys(sources))

    if refs == [] or targets == [] do
      []
    else
      offered = withdrawal_spec(targets)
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
                "选作者明确要求撤下的本次发言。本次可选发言（数据）" <>
                  Jason.encode!(Enum.map(refs, &%{"value" => &1, "label" => labels[&1] || &1}))
            })
            |> Map.put("required", ["author_content_source_ref", "items"])

          [
            %{
              offered
              | description: offered.description <> "不同发言分开提交，不能把先前的暂缓原话当成本次撤下要求。",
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
         %{"statement" => selector, "later_refs" => [_ | _] = refs} = item,
         input,
         row,
         context,
         targets,
         seen
       ) do
    cond do
      Map.keys(item) -- ~w(statement later_refs) != [] ->
        invalid()

      Enum.uniq(refs) != refs or Enum.any?(refs, &MapSet.member?(seen, &1)) ->
        invalid()

      Enum.any?(refs, &(not is_binary(&1) or not Map.has_key?(targets, &1))) ->
        {[{nil, {:error, :invalid_decision_target}}], []}

      true ->
        withdraw(refs, selector, input, row, context, targets)
    end
  end

  defp select_group(_, _, _, _, _, _), do: invalid()

  defp invalid, do: {[{nil, {:error, :invalid_decision_input}}], []}

  defp withdraw(refs, selector, input, row, context, targets) do
    case AuthorInput.excerpt_reference(input, row, selector) do
      {:ok, statement, source} ->
        source = Map.put(source, "question_ref", row.content["author_question_ref"])

        pairs =
          Enum.map(refs, fn ref ->
            with %{"version" => version} <- targets[ref],
                 %WorkDecision{version: ^version} = current <-
                   WorkDecisionRepo.deferred(context.work_id, ref) do
              source = Map.put(source, "target_ref", ref)
              outcome = WorkDecision.change(current, @withdraw, statement, source)

              {WorkDecision.receipt_source(source, %{"source_ref" => ref}), outcome}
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

  defp withdrawal_spec(targets) do
    quoted = Enum.map(targets, &Map.take(&1, ["value", "label"]))

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description: """
      按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。
      只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。
      一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。
      先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。
      """,
      input_schema: withdrawal_schema(quoted)
    }
  end

  defp withdrawal_schema(targets) do
    quote = AuthorInput.quote_schema()

    later_refs = %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "description" =>
        "只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）" <>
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
          "statement" =>
            Map.put(
              quote,
              "description",
              "只选作者这次明确表示不再需要决定的连续原话。原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。"
            ),
          "later_refs" => later_refs
        },
        ~w(statement later_refs)
      )

    object(
      %{
        "items" => %{
          "type" => "array",
          "minItems" => 1,
          "description" => "按同一条发言里的撤下要求分组，一组也用数组。",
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

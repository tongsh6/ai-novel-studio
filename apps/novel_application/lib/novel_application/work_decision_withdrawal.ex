defmodule NovelApplication.WorkDecisionWithdrawal do
  @moduledoc "撤回作者取舍：按作者本次实际发言整项或局部撤回已读的当前取舍，保留仍独立成立的原话与历史。"
  alias NovelApplication.{AuthorInput, WorkDecisionTargets}
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo

  @tool WorkDecision.withdraw_tool()
  @withdraw WorkDecision.withdraw_operation()

  def tool, do: @tool
  def spec, do: withdrawal_spec([])

  def supply(_spec, %RequestIR{run: %{goal: %{}}} = request, answers) do
    sources = WorkDecisionTargets.sources(request, answers)
    targets = WorkDecisionTargets.list(request)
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
                "选作者这次明确要求撤下的发言。本次可选发言（数据）" <>
                  Jason.encode!(Enum.map(refs, &%{"value" => &1, "label" => labels[&1] || &1}))
            })
            |> Map.put("required", ["author_content_source_ref", "items"])

          [
            %{
              offered
              | description: offered.description <> "多条发言分开提交，选实际提出撤回的那一条。",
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
        targets = Map.new(WorkDecisionTargets.list(context.actual_request), &{&1["value"], &1})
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
         %{"statement" => selector, "target_refs" => [_ | _] = refs, "withdraw" => withdraw} =
           item,
         input,
         row,
         context,
         targets,
         seen
       ) do
    cond do
      Map.keys(item) -- ~w(statement target_refs withdraw keep) != [] ->
        invalid()

      Enum.uniq(refs) != refs or Enum.any?(refs, &MapSet.member?(seen, &1)) ->
        invalid()

      Enum.any?(refs, &(not is_binary(&1) or not Map.has_key?(targets, &1))) ->
        {[{nil, {:error, :invalid_decision_target}}], []}

      true ->
        case withdraw_shape(withdraw, item, refs) do
          :whole ->
            withdraw_whole(refs, selector, input, row, context, targets)

          {:local, removes, keeps} ->
            withdraw_local(hd(refs), removes, keeps, selector, input, row, context, targets)

          :invalid ->
            invalid()
        end
    end
  end

  defp select_group(_, _, _, _, _, _), do: invalid()

  defp invalid, do: {[{nil, {:error, :invalid_decision_input}}], []}

  defp withdraw_shape("whole", item, _refs) do
    if Map.has_key?(item, "keep"), do: :invalid, else: :whole
  end

  defp withdraw_shape(removes, %{"keep" => [_ | _] = keeps}, [_ref])
       when is_list(removes) and removes != [] do
    {:local, removes, keeps}
  end

  defp withdraw_shape(_, _, _), do: :invalid

  defp withdraw_whole(refs, selector, input, row, context, targets) do
    case AuthorInput.excerpt_reference(input, row, selector) do
      {:ok, statement, source} ->
        source = Map.put(source, "question_ref", row.content["author_question_ref"])

        pairs =
          Enum.map(refs, fn ref ->
            with %{"version" => version} <- targets[ref],
                 %WorkDecision{version: ^version} = current <-
                   WorkDecisionRepo.find(context.work_id, ref) do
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

  defp withdraw_local(ref, removes, keeps, selector, input, row, context, targets) do
    %{"version" => version} = targets[ref]

    case WorkDecisionRepo.find(context.work_id, ref) do
      %WorkDecision{version: ^version} = current ->
        case AuthorInput.excerpt_reference(input, row, selector) do
          {:ok, statement, source} ->
            source =
              source
              |> Map.put("question_ref", row.content["author_question_ref"])
              |> Map.put("target_ref", ref)

            outcome = WorkDecision.withdraw(current, statement, source, removes, keeps)

            {[{WorkDecision.receipt_source(source, %{"source_ref" => ref}), outcome}], [ref]}

          {:error, {:ambiguous_author_selection, _}} ->
            {[{nil, {:error, :ambiguous_author_selection}}], []}

          _ ->
            invalid()
        end

      _ ->
        {[{nil, {:error, :work_decision_changed}}], []}
    end
  end

  defp withdrawal_spec(targets) do
    quoted = Enum.map(targets, &Map.take(&1, ["value", "label"]))

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description: """
      按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。
      作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。
      一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。
      先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。
      """,
      input_schema: withdrawal_schema(quoted)
    }
  end

  defp withdrawal_schema(targets) do
    quote = AuthorInput.quote_schema()

    target_refs = %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "description" =>
        "只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）" <>
          Jason.encode!(targets),
      "items" => %{"type" => "string"}
    }

    target_refs =
      if targets == [],
        do: target_refs,
        else: put_in(target_refs, ["items", "enum"], Enum.map(targets, & &1["value"]))

    withdraw = %{
      "anyOf" => [
        %{"type" => "string", "enum" => ["whole"], "description" => "whole 只撤回列出的整项。"},
        %{
          "type" => "array",
          "minItems" => 1,
          "items" => Map.put(quote, "description", "只从所选目标当前的 statement 中原样选取。"),
          "description" => "只撤部分时，用数组选出同一原项内要撤的旧原话。"
        }
      ],
      "description" => "whole 只撤回列出的整项。只撤部分时，用数组选出同一原项内要撤的旧原话。"
    }

    keep = %{
      "type" => "array",
      "minItems" => 1,
      "description" => "局部必填非空数组，整项禁止：逐项选出同一原项里仍独立有效的旧原话，连同必要的条件和例外保留。",
      "items" => Map.put(quote, "description", "只从所选目标当前的 statement 中原样选取。")
    }

    object(
      %{
        "items" => %{
          "type" => "array",
          "minItems" => 1,
          "description" => "按本次发言中的撤回要求分组，只有一组也放进数组。",
          "items" =>
            object(
              %{
                "statement" =>
                  Map.put(
                    quote,
                    "description",
                    "从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。"
                  ),
                "target_refs" => target_refs,
                "withdraw" => withdraw,
                "keep" => keep
              },
              ~w(statement target_refs withdraw)
            )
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

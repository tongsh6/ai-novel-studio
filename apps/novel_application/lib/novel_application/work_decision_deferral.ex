defmodule NovelApplication.WorkDecisionDeferral do
  @moduledoc "记录暂缓事项：把作者明确留到以后再决定的选择，连同原话、范围与再谈时机保留为未决事项。"
  alias NovelApplication.{AuthorInput, CreativeMaterialBasis, WorkDecisionTargets}
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.CreativeMaterialRepo

  @tool WorkDecision.defer_tool()

  def tool, do: @tool
  def spec, do: deferral_spec()

  def supply(_spec, %RequestIR{run: %{goal: %{}}} = request, answers) do
    refs = request |> WorkDecisionTargets.sources(answers) |> Map.keys() |> Enum.sort()

    case refs do
      [] ->
        []

      [ref] ->
        labels = RequestIR.Content.author_source_labels(request)

        note =
          "本次已绑定一条作者发言#{if labels[ref], do: "（发言#{labels[ref]}）", else: ""}。引文只从该发言选择。"

        [%{deferral_spec() | description: deferral_spec().description <> note}]

      _ ->
        labels = RequestIR.Content.author_source_labels(request)
        offered = deferral_spec()

        schema =
          offered.input_schema
          |> put_in(["properties", "author_content_source_ref"], %{
            "type" => "string",
            "enum" => refs,
            "description" =>
              "选实际表达暂缓的发言。本次可选发言（数据）" <>
                Jason.encode!(Enum.map(refs, &%{"value" => &1, "label" => labels[&1] || &1}))
          })
          |> Map.put("required", ["author_content_source_ref", "items"])

        [
          %{
            offered
            | description: offered.description <> "多条发言分开提交，选作者明确要求稍后再定的那一条。",
              input_schema: schema
          }
        ]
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
      {input, row} -> Enum.map(items, &select_item(&1, input, row, context))
      nil -> [{nil, {:error, :author_source_required}}]
    end
  end

  def select(_, _), do: [{nil, {:error, :invalid_decision_call}}]

  defp select_item(%{"statement" => selector, "scope" => scope} = item, input, row, context)
       when map_size(item) == 2 do
    with %{"quote" => _} <- selector,
         {:ok, statement, source} <- AuthorInput.excerpt_reference(input, row, selector),
         {:ok, area} <- resolve_scope(scope, context) do
      source = Map.put(source, "question_ref", row.content["author_question_ref"])

      {WorkDecision.receipt_source(source, nil),
       {:ok, WorkDecision.defer(statement, area, source)}}
    else
      {:error, {:ambiguous_author_selection, _}} -> {nil, {:error, :ambiguous_author_selection}}
      _ -> {nil, {:error, :invalid_decision_input}}
    end
  end

  defp select_item(_, _, _, _), do: {nil, {:error, :invalid_decision_input}}

  defp resolve_scope(%{"kind" => "work"} = area, _) when map_size(area) == 1, do: {:ok, area}

  defp resolve_scope(%{"kind" => "chapter", "chapter" => choice} = area, context)
       when map_size(area) == 2 do
    with {:ok, chapter} <- resolve(choice, ["chapter"], context) do
      {:ok, %{"kind" => "chapter", "ref" => chapter["ref"]}}
    end
  end

  defp resolve_scope(_, _), do: :invalid

  defp resolve(choice, kinds, %{work_id: work, actual_request: request}) do
    with {:ok, [basis]} <- CreativeMaterialBasis.bind(work, request, [choice]),
         true <- basis["kind"] in kinds,
         :ok <- CreativeMaterialRepo.verify(work, [basis]) do
      {:ok, basis}
    else
      _ -> {:error, :invalid_decision_basis}
    end
  end

  defp deferral_spec do
    selector = AuthorInput.quote_schema()

    scope =
      object(
        %{
          "kind" => %{
            "enum" => ["chapter", "work"],
            "description" => "独立问题用 work 表示本书层面的选择。只涉及某一章时选该章。"
          },
          "chapter" =>
            CreativeMaterialBasis.target_schema(
              "从同一读取的 source_refs 选实际已读章节。无法确认该章就不选章节，也不要扩大为全书。"
            )
        },
        ["kind"]
      )

    item =
      object(
        %{
          "statement" =>
            Map.put(
              selector,
              "description",
              "选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。"
            ),
          "scope" => scope
        },
        ~w(statement scope)
      )

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description: """
      记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。
      作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。
      一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。
      先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。
      """,
      input_schema:
        object(
          %{
            "items" => %{
              "type" => "array",
              "minItems" => 1,
              "description" => "同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。",
              "items" => item
            }
          },
          ~w(items)
        )
    }
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }
end

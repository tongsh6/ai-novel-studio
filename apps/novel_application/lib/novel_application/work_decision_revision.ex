defmodule NovelApplication.WorkDecisionRevision do
  @moduledoc "修订作者取舍：按作者本次实际发言修订已读的当前取舍，沿用原对象和范围，保留旧项仍有效的部分。"
  alias NovelApplication.AuthorInput
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo

  @tool WorkDecision.revise_tool()
  @adjust WorkDecision.adjust_operation()

  def tool, do: @tool

  def spec, do: revise_spec([])

  def supply(_spec, %RequestIR{run: %{goal: %{}}} = request, answers) do
    sources = sources(request, answers)
    targets = revision_targets(request)
    refs = Enum.sort(Map.keys(sources))

    if refs == [] or targets == [] do
      []
    else
      offered = revise_spec(targets)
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
                "选作者这次确实改口的发言。本次可选发言（数据）" <>
                  Jason.encode!(Enum.map(refs, &%{"value" => &1, "label" => labels[&1] || &1}))
            })
            |> Map.put("required", ["author_content_source_ref", "items"])

          [
            %{
              offered
              | description: offered.description <> "多条发言分别提交，选择真正作出这次改口的发言。",
                input_schema: schema
            }
          ]
      end
    end
  end

  def supply(_, _, _), do: []

  def select(%{"items" => [_ | _] = items} = args, context) when map_size(args) in [1, 2] do
    allowed = sources(context.actual_request, Map.get(context, :answer_refs, []))

    selected =
      case args do
        %{"author_content_source_ref" => ref} when map_size(allowed) > 1 -> allowed[ref]
        %{} when map_size(args) == 1 and map_size(allowed) == 1 -> allowed |> Map.values() |> hd()
        _ -> nil
      end

    case selected do
      {input, row} ->
        targets = Map.new(revision_targets(context.actual_request), &{&1["value"], &1})
        Enum.map(items, &select_revision(&1, input, row, context, targets))

      nil ->
        [{nil, {:error, :author_source_required}}]
    end
  end

  def select(_, _), do: [{nil, {:error, :invalid_decision_call}}]

  defp revise_spec(targets) do
    quoted = Enum.map(targets, &Map.take(&1, ["value", "label"]))

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description: """
      按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。
      已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。
      一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。
      先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。
      """,
      input_schema: revise_schema(quoted)
    }
  end

  defp revise_schema(targets) do
    quote = AuthorInput.quote_schema()

    target_ref =
      %{
        "type" => "string",
        "description" => "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）" <> Jason.encode!(targets)
      }
      |> then(fn schema ->
        if targets == [],
          do: schema,
          else: Map.put(schema, "enum", Enum.map(targets, & &1["value"]))
      end)

    object(
      %{
        "items" => %{
          "type" => "array",
          "minItems" => 1,
          "description" => "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
          "items" =>
            object(
              %{
                "target_ref" => target_ref,
                "statement" => Map.put(quote, "description", "选本次作者发言中能说明新决定的连续原话。"),
                "replace" => %{
                  "description" => "whole 表示这条原决定整体被替代。局部修订时选原项中被替代的连续原话。",
                  "anyOf" => [
                    %{
                      "type" => "string",
                      "enum" => ["whole"],
                      "description" => "whole 表示这条原决定整体被替代。"
                    },
                    Map.put(quote, "description", "只从目标当前的 statement 里原样选取被替代的连续原话。")
                  ]
                },
                "keep" => %{
                  "type" => "array",
                  "minItems" => 1,
                  "description" => "局部修订必填：逐项选原项中仍有效的部分，保留必要语境。与被替代部分不能重叠，不能整条照留。整项替换不传。",
                  "items" => Map.put(quote, "description", "只从目标当前的 statement 里原样选取。")
                }
              },
              ~w(target_ref statement replace)
            )
        }
      },
      ~w(items)
    )
  end

  # 同书经 read_author_decisions 或当前有效方向实际完整提供、版本仍有效的已定取舍。
  defp revision_targets(%RequestIR{run: %{work_id: work}} = request) do
    facts =
      for obs <- RequestIR.Observation.usable_observations(request),
          obs.content["tool"] == "read_author_decisions",
          fact <- NovelApplication.AuthorDecisionRead.facts(obs, "decisions"),
          do: fact

    direction =
      case RequestIR.Scope.current_work_direction(request.messages) do
        %{"decisions" => items} when is_list(items) -> items
        _ -> []
      end

    (facts ++ direction)
    |> Enum.flat_map(fn
      %{"ref" => ref, "material_version" => version, "data" => %{"statement" => statement} = data}
      when is_binary(ref) and is_binary(version) and is_binary(statement) ->
        case WorkDecisionRepo.find(work, ref) do
          %WorkDecision{version: ^version} ->
            [%{"value" => ref, "label" => decision_label(data), "version" => version}]

          _ ->
            []
        end

      _ ->
        []
    end)
    |> Enum.uniq_by(& &1["value"])
  end

  defp decision_label(%{"scope" => %{"kind" => "chapter"}, "statement" => statement}),
    do: "章内 · " <> String.slice(statement, 0, 60)

  defp decision_label(%{"statement" => statement}), do: "全书 · " <> String.slice(statement, 0, 60)
  defp decision_label(_), do: "全书 · 取舍"

  defp sources(request, answers) do
    request
    |> AuthorInput.committed_sources()
    |> Map.filter(fn {_, {_, row}} ->
      AuthorInput.for_goal?(row.content, request.run, answers, :decision)
    end)
  end

  defp select_revision(
         %{"statement" => selector, "target_ref" => ref, "replace" => replace} = item,
         input,
         row,
         context,
         targets
       )
       when map_size(item) in [3, 4] do
    with true <- Map.keys(item) -- ~w(statement target_ref replace keep) == [] do
      case {targets[ref], WorkDecisionRepo.find(context.work_id, ref)} do
        {%{"version" => version}, %WorkDecision{version: current_version} = current}
        when current_version == version ->
          revised(current, item, selector, replace, input, row, ref)

        {nil, _} ->
          {nil, {:error, :invalid_decision_target}}

        _ ->
          {nil, {:error, :work_decision_changed}}
      end
    else
      _ -> {nil, {:error, :invalid_decision_input}}
    end
  end

  defp select_revision(_, _, _, _, _), do: {nil, {:error, :invalid_decision_input}}

  defp revised(current, item, selector, replace, input, row, ref) do
    case AuthorInput.excerpt_reference(input, row, selector) do
      {:ok, statement, source} ->
        source = Map.put(source, "question_ref", row.content["author_question_ref"])

        outcome =
          case {replace, item} do
            {"whole", %{"keep" => _}} ->
              {:error, :invalid_decision_input}

            {"whole", _} ->
              WorkDecision.change(current, @adjust, statement, source)

            {%{}, %{"keep" => [_ | _] = keeps}} when map_size(item) == 4 ->
              WorkDecision.revise(current, statement, source, replace, keeps)

            _ ->
              {:error, :invalid_decision_input}
          end

        {WorkDecision.receipt_source(source, %{"source_ref" => ref}), outcome}

      {:error, {:ambiguous_author_selection, _}} ->
        {nil, {:error, :ambiguous_author_selection}}

      _ ->
        {nil, {:error, :invalid_decision_input}}
    end
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }
end

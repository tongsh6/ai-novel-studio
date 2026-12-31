defmodule NovelApplication.WorkDecisionTool do
  @moduledoc "只接受模型从当前实际作者输入中选择的取舍，不接受代写决定或自行指定版本。"
  alias NovelApplication.{AuthorInput, CreativeMaterialBasis}
  alias NovelCommon.RequestIR
  alias NovelDomain.{WorkDecision, WorkDecisionSubject}
  alias NovelPersistence.{WorkDecisionRepo, CreativeMaterialRepo}

  @tool WorkDecision.tool()
  @record_tool WorkDecision.record_tool()
  @revise_tool WorkDecision.revise_tool()
  @facet WorkDecision.facet()
  @record WorkDecision.record_operation()
  @adjust WorkDecision.adjust_operation()
  @defer WorkDecision.defer_operation()
  @operations WorkDecision.operations()
  @edits [WorkDecision.withdraw_operation()]

  def subject_help do
    "new_person 只能用本条作者原话中新引入的称呼，不能从题面补入。已有角色用 find_characters、read_character_profile 或 read_author_decisions 中已读的人物引用。只确认创作方向、未建立人物身份时，保留答复原句，原题由应用关联。人物所指不清先核对，不能擅自扩大范围。"
  end

  def specs do
    selector = AuthorInput.quote_schema()

    selection =
      CreativeMaterialBasis.target_schema(
        "从同一读取的 source_refs 选实际对象 ref。人物目录仅用于身份定位；文学档案须已读完整或收齐同版片段。作者取舍先通过 read_author_decisions 核实，操作回执不授权使用。"
      )

    person =
      object(
        %{
          "new_person" => %{
            "type" => "string",
            "minLength" => 1,
            "description" =>
              "仅首次引入新人物时选择原文中的姓名或称呼原字，身份说明留在 statement。同一人多项选择同一处有辨识度的称呼，代词沿用所指人物，不能用代词新建人。"
          },
          "occurrence" => %{
            "type" => "integer",
            "minimum" => 1,
            "description" => "原句不能唯一定位称呼，或同一人的多项设定要共用某一次称呼时，选本条发言中第几处该称呼，从 1 开始。"
          }
        },
        ["new_person"]
      )

    common = %{
      "statement" =>
        Map.put(selector, "description", "取可独立改口的一项原话。不同人物分项，保留区分人物的上下文、否定与适用条件，排除讨论和操作要求。"),
      "scope" =>
        object(
          %{
            "kind" => %{
              "enum" => ["chapter", "work"],
              "description" => "按作者本意确定范围。仅限本章的取舍选 chapter 并引用已读章节。适用于全书才选 work。只改眼前一版的写法无需登记。"
            },
            "chapter" => selection
          },
          ["kind"]
        )
    }

    new =
      Map.merge(common, %{
        "subject" => %{
          "anyOf" => [person, selection],
          "description" => subject_help()
        }
      })

    edit =
      Map.merge(common, %{
        "operation" => %{"enum" => @edits},
        "target" =>
          Map.put(selection, "description", "从 read_author_decisions 选择目前已定的那项决定，沿用其原对象和范围。"),
        "keep" => %{
          "type" => "array",
          "items" => selector,
          "description" => "逐项选出旧项中继续有效的独立原话，位置相对目标的 statement，保留条件和否定。整项替换或整项撤销才填空数组。"
        }
      })

    reply =
      %{
        "statement" => common["statement"],
        "later_ref" => %{
          "type" => "string",
          "description" => "只选本次已经说定的暂缓原项，沿用其范围。"
        }
      }

    item = %{
      "anyOf" => [
        object(
          Map.put(common, "operation", %{"enum" => [@defer]}),
          ~w(operation statement scope)
        ),
        object(edit, ~w(operation statement scope target keep))
      ]
    }

    [
      %{
        name: @tool,
        schema_version: @tool <> "/v7",
        description:
          "只处理作者本次明确撤回或暂缓。撤回先查当前取舍，使用 withdraw，沿用原对象和范围。keep 选出旧项仍成立的连续原话，整项撤销填空数组。defer 只记真正留到以后定的事项，不当作已经说定。只有实际回执能说明哪些已生效。新增取舍和首次确定原暂缓事项用 record_author_decisions；改口修订用 revise_author_decisions。",
        input_schema: input_schema(item)
      },
      %{
        name: @record_tool,
        schema_version: @record_tool <> "/v1",
        description: """
        记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。
        作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。
        一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。
        先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。
        """,
        input_schema:
          input_schema(%{
            "anyOf" => [object(new, ~w(statement scope)), object(reply, ~w(statement later_ref))]
          })
      },
      NovelApplication.WorkDecisionRevision.spec()
    ]
  end

  defp input_schema(item) do
    object(
      %{
        "author_content_source_ref" => %{"type" => "string", "description" => "选本次说定取舍的作者发言。"},
        "items" => %{"type" => "array", "items" => item, "minItems" => 1}
      },
      ~w(author_content_source_ref items)
    )
  end

  def supply(spec, %RequestIR{run: %{goal: %{}}} = request, answers) do
    sources = sources(request, answers)
    refs = Enum.sort(Map.keys(sources))

    later =
      Enum.flat_map(sources, fn {_, {_, row}} -> Map.keys(row.content["later_targets"] || %{}) end)

    [ordinary, deferred] = spec.input_schema["properties"]["items"]["items"]["anyOf"]

    items =
      if later == [] do
        [ordinary]
      else
        [ordinary, put_in(deferred["properties"]["later_ref"]["enum"], Enum.uniq(later))]
      end

    spec = put_in(spec.input_schema["properties"]["items"]["items"]["anyOf"], items)

    case refs do
      [] ->
        []

      [ref] ->
        schema =
          update_in(spec.input_schema["properties"], &Map.delete(&1, "author_content_source_ref"))

        labels = RequestIR.Content.author_source_labels(request)
        note = "本次已绑定一条作者发言#{if labels[ref], do: "（发言#{labels[ref]}）", else: ""}。引文只从该发言选择。"

        [
          %{
            schema
            | input_schema: Map.put(schema.input_schema, "required", ["items"]),
              description: spec.description <> note
          }
        ]

      _ ->
        [put_in(spec.input_schema["properties"]["author_content_source_ref"]["enum"], refs)]
    end
  end

  def supply(_, _, _), do: []

  defp sources(request, answers) do
    request
    |> AuthorInput.committed_sources()
    |> Map.filter(fn {_, {_, row}} ->
      AuthorInput.for_goal?(row.content, request.run, answers, :decision)
    end)
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  def select(@record_tool, %{"items" => [_ | _] = items} = args, context)
      when map_size(args) in [1, 2] do
    allowed = sources(context.actual_request, Map.get(context, :answer_refs, []))

    selected =
      case args do
        %{"author_content_source_ref" => ref} when map_size(allowed) > 1 -> allowed[ref]
        %{} when map_size(args) == 1 and map_size(allowed) == 1 -> allowed |> Map.values() |> hd()
        _ -> nil
      end

    case selected do
      {input, row} ->
        Enum.map(items, fn
          %{"statement" => _, "later_ref" => _} = item when map_size(item) == 2 ->
            select_item(
              Map.merge(item, %{"operation" => @adjust, "scope" => nil}),
              input,
              row,
              context
            )

          %{"scope" => %{}, "statement" => _} = item ->
            if Map.keys(item) -- ~w(statement scope subject) == [],
              do: select_item(Map.put(item, "operation", @record), input, row, context),
              else: {nil, {:error, :invalid_decision_input}}

          _ ->
            {nil, {:error, :invalid_decision_input}}
        end)

      nil ->
        [{nil, {:error, :author_source_required}}]
    end
  end

  def select(
        @tool,
        %{"author_content_source_ref" => ref, "items" => [_ | _] = items} = args,
        context
      )
      when map_size(args) == 2 do
    with {:ok, input, row} <- AuthorInput.committed_decision(context, ref) do
      Enum.map(items, fn
        %{"operation" => op} = item
        when op in [@defer | @edits] and not is_map_key(item, "later_ref") ->
          select_item(item, input, row, context)

        _ ->
          {nil, {:error, :invalid_decision_input}}
      end)
    else
      {:error, :current_goal_only} -> [{nil, {:error, :current_goal_only}}]
      _ -> [{nil, {:error, :author_source_required}}]
    end
  end

  def select(@revise_tool, args, context),
    do: NovelApplication.WorkDecisionRevision.select(args, context)

  def select(_, _, _), do: [{nil, {:error, :invalid_decision_call}}]

  defp select_item(
         %{"statement" => selector, "operation" => op, "scope" => scope} = item,
         input,
         row,
         context
       )
       when op in @operations do
    with true <-
           Map.keys(item) -- ~w(statement operation subject scope target later_ref keep) == [],
         true <-
           not Map.has_key?(item, "keep") or
             (op in @edits and is_map_key(item, "target")),
         %{"quote" => _} <- selector,
         {:ok, statement, source} <- AuthorInput.excerpt_reference(input, row, selector) do
      source = Map.put(source, "question_ref", row.content["author_question_ref"])

      outcome =
        with {:ok, area} <- resolve_scope(scope, context) do
          change(
            op,
            item,
            statement,
            area,
            source,
            input.text,
            Map.put(context, :later_targets, row.content["later_targets"])
          )
        else
          _ -> {:error, :invalid_decision_input}
        end

      target =
        if item["later_ref"], do: %{"source_ref" => item["later_ref"]}, else: item["target"]

      {WorkDecision.receipt_source(source, target), outcome}
    else
      {:error, {:ambiguous_author_selection, _}} -> {nil, {:error, :ambiguous_author_selection}}
      _ -> {nil, {:error, :invalid_decision_input}}
    end
  end

  defp select_item(_, _, _, _), do: {nil, {:error, :invalid_decision_input}}

  defp resolve_scope(nil, _), do: {:ok, nil}
  defp resolve_scope(%{"kind" => "work"} = area, _) when map_size(area) == 1, do: {:ok, area}

  defp resolve_scope(%{"kind" => "chapter", "chapter" => choice} = area, context)
       when map_size(area) == 2 do
    with {:ok, chapter} <- resolve(choice, ["chapter"], context) do
      {:ok, %{"kind" => "chapter", "ref" => chapter["ref"]}}
    end
  end

  defp resolve_scope(_, _), do: :invalid

  defp subject(nil, _, _), do: {:ok, nil}

  defp subject(%{"source_ref" => _} = choice, _, %{work_id: work} = context) do
    case NovelApplication.ArchiveReadBasis.person(context.actual_request, work, choice) do
      nil -> material_subject(work, choice, context)
      person -> {:ok, person}
    end
  end

  defp subject(choice, {text, source}, _),
    do: WorkDecisionSubject.from_input(text, source, choice)

  defp material_subject(work, choice, context) do
    with {:ok, target} <- resolve(choice, [@facet | ~w(character rules foreshadowing)], context) do
      case target do
        %{"kind" => @facet, "ref" => ref, "version" => version} ->
          with %WorkDecision{version: ^version} = decision <- WorkDecisionRepo.find(work, ref),
               do: WorkDecisionSubject.inherit(decision.subject)

        %{"ref" => ref} ->
          {:ok, WorkDecisionSubject.linked(ref)}
      end
    end
  end

  defp resolve(choice, kinds, %{work_id: work, actual_request: request}) do
    with {:ok, [basis]} <- CreativeMaterialBasis.bind(work, request, [choice]),
         true <- basis["kind"] in kinds,
         :ok <- CreativeMaterialRepo.verify(work, [basis]) do
      {:ok, basis}
    else
      _ -> {:error, :invalid_decision_basis}
    end
  end

  # 只能沿实际收到的同组自由答复更新原事项。版本来自答题绑定，模型不得指定版本。
  defp change(@adjust, %{"later_ref" => ref} = item, text, nil, source, _, %{
         work_id: work,
         later_targets: targets
       })
       when map_size(item) == 4 and is_binary(ref) and is_map_key(targets, ref) do
    version = targets[ref]

    case WorkDecisionRepo.deferred(work, ref) do
      %WorkDecision{version: ^version} = current ->
        WorkDecision.change(current, @adjust, text, source)

      _ ->
        {:error, :work_decision_changed}
    end
  end

  defp change(_, %{"later_ref" => _}, _, _, _, _, _), do: {:error, :invalid_decision_basis}

  defp change(@defer, item, text, area, source, _, _)
       when not is_map_key(item, "target") and not is_map_key(item, "subject"),
       do: {:ok, WorkDecision.defer(text, area, source)}

  defp change(@record, item, text, area, source, input, context) do
    with false <- Map.has_key?(item, "target"),
         {:ok, subject} <- subject(item["subject"], {input, source}, context) do
      {:ok, WorkDecision.record(text, subject, area, source)}
    else
      {:error, reason} = error when reason in [:ambiguous_person_name, :missing_person_name] ->
        error

      _ ->
        {:error, :invalid_decision_input}
    end
  end

  # 改口只有一个目标。以已读决定的编号和版本定位，所指由原决定继承。
  defp change(
         op,
         %{"target" => target} = item,
         text,
         area,
         source,
         _input,
         %{work_id: work} = context
       )
       when op != @defer and not is_map_key(item, "subject") do
    with {:ok, basis} <- resolve(target, [@facet], context),
         %WorkDecision{scope: ^area} = current <- WorkDecisionRepo.find(work, basis["ref"]),
         true <- current.version == basis["version"] do
      WorkDecision.change(current, op, text, source, item["keep"])
    else
      _ -> {:error, :work_decision_changed}
    end
  end

  defp change(_, _, _, _, _, _, _), do: {:error, :decision_target_only}
end

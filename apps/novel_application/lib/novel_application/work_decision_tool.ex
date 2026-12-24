defmodule NovelApplication.WorkDecisionTool do
  @moduledoc "只接受模型从当前实际作者输入中选择的取舍，不接受代写决定或自行指定版本。"
  alias NovelApplication.{AuthorInput, CreativeMaterialBasis}
  alias NovelDomain.{AuthorSelection, WorkDecision, AuthorLiteral, WorkDecisionSubject}
  alias NovelPersistence.{WorkDecisionRepo, CreativeMaterialRepo}

  @tool WorkDecision.tool()
  @facet WorkDecision.facet()
  @record WorkDecision.record_operation()
  @adjust WorkDecision.adjust_operation()
  @defer WorkDecision.defer_operation()
  @operations WorkDecision.operations()
  @edits [@adjust, WorkDecision.withdraw_operation()]

  def subject_help do
    "new_person 只能用本条作者原话中新引入的称呼，不能从题面补入。已有角色用 characters 或 decisions 中已读的人物引用。只确认创作方向、未建立人物身份时，保留答复原句，原题由应用关联。人物所指不清先核对，不能擅自扩大范围。"
  end

  def spec do
    selector = AuthorInput.excerpt_schema()

    selection =
      CreativeMaterialBasis.target_schema(
        "从同一读取的 source_refs 选实际对象 ref。档案须已读完整或收齐同版片段。作者取舍先通过 read_archive 的 decisions 核实，操作回执不授权使用。"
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
        "operation" => %{"enum" => [@record]},
        "subject" => %{
          "anyOf" => [person, selection],
          "description" => subject_help()
        }
      })

    edit =
      Map.merge(common, %{
        "operation" => %{"enum" => @edits},
        "target" =>
          Map.put(selection, "description", "从 read_archive 的 decisions 选择要改的那项决定，沿用其原对象和范围。"),
        "keep" => %{
          "type" => "array",
          "items" => selector,
          "description" => "逐项选出旧项中继续有效的独立原话，位置相对目标的 statement，保留条件和否定。整项替换或整项撤销才填空数组。"
        }
      })

    reply =
      Map.merge(common, %{
        "operation" => %{"enum" => [@adjust]},
        "later_ref" => %{
          "type" => "string",
          "description" => "原问题已重提且作者在本组明确答复时使用，填该问题的 later_ref。不填 target。"
        }
      })

    item = %{
      "anyOf" => [
        object(reply, ~w(operation statement scope later_ref)),
        object(new, ~w(operation statement scope)),
        object(
          Map.put(common, "operation", %{"enum" => [@defer]}),
          ~w(operation statement scope)
        ),
        object(edit, ~w(operation statement scope target keep))
      ]
    }

    %{
      name: @tool,
      schema_version: @tool <> "/v6",
      description:
        "保存作者明确说定、纠正、否定或留白且仍需指导后续创作的独立作品取舍。选取原话，保留语境。已经按原话正式采用或舍弃某稿的选择由稿件事务及历史原件记录，不再用本工具登记为长期取舍；同一发言另有独立创作约束时，只选那部分原话。纠正已经整理的单处人物经历归属由 correct_character_passage 回执和现行档案记录，不在此重复登记为设定或创建人物身份；另有作者明确的独立人物设定才登记。解决重提的稍后事项，用本组作者自由答复的来源、adjust 和对应 later_ref，沿用原范围。同一答复可以分别解决多项，完整保留否定和条件。每项新的人物设定都要带 subject，无需另拟小传。record 记已定取舍（含有意留白）。作者明确把一个具体选择留给日后决定时用 defer，选含完整未决问题和暂缓意愿的原话，不填 subject 或 target，不能把未决项当作事实。改口或撤销先用 read_archive 查 decisions，分别用 adjust 或 withdraw 并带 target，沿用原所指与范围。只改一部分时，旧项中仍成立的独立原话放入 keep 逐项保留，statement 只选本次作者原话。旧话、台词、猜测、请教、试写及本次改稿要求不能登记。不会修改正式稿、人物或候选。等实际回执再说明结果。",
      input_schema:
        object(
          %{
            "author_content_source_ref" => %{
              "type" => "string",
              "description" => "本轮真实 author_input: 消息引用"
            },
            "items" => %{"type" => "array", "items" => item, "minItems" => 1}
          },
          ~w(author_content_source_ref items)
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

  def select(%{"author_content_source_ref" => ref, "items" => [_ | _] = items} = args, context)
      when map_size(args) == 2 do
    with {:ok, input, row} <- AuthorInput.committed(context, ref),
         true <-
           AuthorInput.for_goal?(
             row.content,
             context.actual_request.run,
             Map.get(context, :answer_refs, []),
             :decision
           ) do
      Enum.map(items, &select_item(&1, input, row, context))
    else
      {:error, :current_goal_only} -> [{nil, {:error, :current_goal_only}}]
      _ -> [{nil, {:error, :author_source_required}}]
    end
  end

  def select(_, _), do: [{nil, {:error, :invalid_decision_call}}]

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
         {:ok, statement, span} <- AuthorSelection.excerpt(input.text, selector) do
      source =
        Map.merge(Map.take(span, ~w(start_byte end_byte)), %{
          "work_id" => context.work_id,
          "input_id" => row.id,
          "input_ref" => input.ref,
          "session_id" => row.session_id,
          "message_hash" => AuthorLiteral.hash(input.text),
          "question_ref" => row.content["author_question_ref"]
        })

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
  defp change(@adjust, %{"later_ref" => ref} = item, text, area, source, _, %{
         work_id: work,
         later_targets: targets
       })
       when map_size(item) == 4 and is_binary(ref) and is_map_key(targets, ref) do
    version = targets[ref]

    case WorkDecisionRepo.deferred(work, ref) do
      %WorkDecision{version: ^version, scope: ^area} = current ->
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

defmodule NovelApplication.WorkDecisionTool do
  @moduledoc "只接受模型从当前实际作者输入中选择的取舍，不接受代写决定或自行指定版本。"
  alias NovelApplication.{AuthorInput, CreativeMaterialBasis}
  alias NovelDomain.{AuthorSelection, WorkDecision, AuthorLiteral, WorkDecisionSubject}
  alias NovelPersistence.{WorkDecisionRepo, CreativeMaterialRepo}

  @tool WorkDecision.tool()
  @facet WorkDecision.facet()
  @record WorkDecision.record_operation()
  @operations WorkDecision.operations()

  def spec do
    selector = AuthorInput.selector_schema()
    selection = CreativeMaterialBasis.selection_schema()["items"]

    person =
      object(
        %{
          "person_name" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "本次作者发言实际出现的人物姓名或称呼原字。即使决定中写的是他或她，也选同一次发言里的姓名，不填代词。"
          }
        },
        ["person_name"]
      )

    common = %{
      "statement" => Map.put(selector, "description", "当前作者原话中的一项完整取舍，保留主语、否定和适用条件。优先用唯一 quote。"),
      "scope" =>
        object(%{"kind" => %{"enum" => ["work", "chapter"]}, "chapter" => selection}, ["kind"])
    }

    new =
      Map.merge(common, %{
        "operation" => %{"enum" => [@record]},
        "subject" => %{
          "anyOf" => [person, selection],
          "description" => "新增人物设定优先选已读人物编号或已读决定沿用的所指。尚未建小传且首次出现时选原话中的 person_name。规则、伏笔用已读档案引用。"
        }
      })

    edit =
      Map.merge(common, %{
        "operation" => %{"enum" => @operations -- [@record]},
        "target" =>
          Map.put(selection, "description", "从 read_archive 的 decisions 选择要改的那项决定，沿用其原对象和范围。")
      })

    item = %{
      "anyOf" => [
        object(new, ~w(operation statement scope)),
        object(edit, ~w(operation statement scope target))
      ]
    }

    %{
      name: @tool,
      schema_version: @tool <> "/v2",
      description:
        "作者明确说定、纠正、否定或留白时，逐项选择真实原话。每项新的人物设定都要带 subject，无需另拟小传。record 新增，改口或撤销先用 read_archive 查 decisions，分别用 adjust 或 withdraw 并带 target，沿用原所指与范围。只在本书生效，限章时 scope.chapter 选已读章节。旧话、台词、猜测、请教、试写及本次操作要求不能登记。不会修改正式稿、人物或候选。等实际回执再说明结果。",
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
         :ok <- current_author(row, context.actual_request.run) do
      Enum.map(items, &select_item(&1, input, row, context))
    else
      _ -> [{[], {:error, :author_source_required}}]
    end
  end

  def select(_, _), do: [{[], {:error, :invalid_decision_input}}]

  defp current_author(
         %{content: %{"agent_run_id" => id, "submission" => %{"kind" => kind} = sub} = data},
         %{run_id: id} = run
       ) do
    case kind do
      "start" ->
        require_goal_source(run, data)

      "steer" ->
        require_goal_source(run, data)

      "answer" ->
        if sub["expected_goal_version"] == run.goal["version"] and is_binary(sub["question_ref"]),
          do: :ok

      _ ->
        :invalid
    end
  end

  defp current_author(_, _), do: :invalid

  defp require_goal_source(run, data),
    do: if(run.goal["source_ref"] == "author_input:" <> data["submission_id"], do: :ok)

  defp select_item(
         %{"statement" => selector, "operation" => op, "scope" => scope} = item,
         input,
         row,
         context
       )
       when op in @operations do
    with true <- Map.keys(item) -- ~w(statement operation subject scope target) == [],
         {:ok, statement, span} <- AuthorSelection.select(input.text, selector, []) do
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
          change(op, item, statement, area, source, input.text, context)
        else
          _ -> {:error, :invalid_decision_input}
        end

      {WorkDecision.receipt_refs(source, item["target"]), outcome}
    else
      _ -> {[], {:error, :invalid_decision_input}}
    end
  end

  defp select_item(_, _, _, _), do: {[], {:error, :invalid_decision_input}}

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

  defp subject(choice, text, _), do: WorkDecisionSubject.from_input(text, choice)

  defp resolve(choice, kinds, %{work_id: work, actual_request: request}) do
    with {:ok, [basis]} <- CreativeMaterialBasis.bind(work, request, [choice]),
         true <- basis["kind"] in kinds,
         :ok <- CreativeMaterialRepo.verify(work, [basis]) do
      {:ok, basis}
    else
      _ -> {:error, :invalid_decision_basis}
    end
  end

  defp change(@record, item, text, area, source, input, context) do
    with false <- Map.has_key?(item, "target"),
         {:ok, subject} <- subject(item["subject"], input, context) do
      {:ok, WorkDecision.record(text, subject, area, source)}
    else
      _ -> {:error, :invalid_decision_input}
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
       when not is_map_key(item, "subject") do
    with {:ok, basis} <- resolve(target, [@facet], context),
         %WorkDecision{scope: ^area} = current <- WorkDecisionRepo.find(work, basis["ref"]),
         true <- current.version == basis["version"] do
      WorkDecision.change(current, op, text, source)
    else
      _ -> {:error, :work_decision_changed}
    end
  end

  defp change(_, _, _, _, _, _, _), do: {:error, :decision_target_only}
end

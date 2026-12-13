defmodule NovelApplication.WorkDecisionTool do
  @moduledoc "只接受模型从当前实际作者输入中选择的取舍，不接受代写决定或自行指定版本。"
  alias NovelApplication.{AuthorInput, CreativeMaterialBasis}
  alias NovelDomain.{AuthorSelection, WorkDecision, AuthorLiteral}
  alias NovelPersistence.{WorkDecisionRepo, CreativeMaterialRepo}

  @tool WorkDecision.tool()
  @facet WorkDecision.facet()
  @record WorkDecision.record_operation()
  @operations WorkDecision.operations()

  def spec do
    selector = AuthorInput.selector_schema()
    selection = CreativeMaterialBasis.selection_schema()["items"]

    item =
      object(
        %{
          "operation" => %{"type" => "string", "enum" => @operations},
          "statement" =>
            Map.put(selector, "description", "当前作者原话中的一项完整取舍，保留主语、否定和适用条件。优先用唯一 quote。"),
          "subject" => %{
            "anyOf" => [selector, selection],
            "description" => "原句中的称呼，或已读取的人物、规则、伏笔引用。没有确切所指则省略。"
          },
          "scope" =>
            object(%{"kind" => %{"enum" => ["work", "chapter"]}, "chapter" => selection}, ["kind"]),
          "target" => Map.put(selection, "description", "改口或撤销须选择 read_archive 的 decisions 已读决定。")
        },
        ~w(operation statement scope)
      )

    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description:
        "记录本次作者已明确说定、否定、放弃或明确留白的取舍。逐项选择真实原话，不填写改写后的句子。record 新增、adjust 改口、withdraw 撤销。只在本书生效，限章时 scope.chapter 选已读章节。旧话、台词、猜测、请教、试写及本次操作要求不能登记。不会修改正式稿、人物或候选。等实际回执再说明结果。",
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
      _ -> [{:error, :author_source_required}]
    end
  end

  def select(_, _), do: [{:error, :invalid_decision_input}]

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
         {:ok, statement, span} <- AuthorSelection.select(input.text, selector, []),
         {:ok, area} <- resolve_scope(scope, context),
         {:ok, subject} <- subject(item["subject"], statement, context) do
      source =
        Map.merge(Map.take(span, ~w(start_byte end_byte)), %{
          "work_id" => context.work_id,
          "input_id" => row.id,
          "input_ref" => input.ref,
          "session_id" => row.session_id,
          "message_hash" => AuthorLiteral.hash(input.text),
          "question_ref" => row.content["author_question_ref"]
        })

      change(op, statement, subject, area, source, item["target"], context)
    else
      _ -> {:error, :invalid_decision_input}
    end
  end

  defp select_item(_, _, _, _), do: {:error, :invalid_decision_input}

  defp resolve_scope(%{"kind" => "work"} = area, _) when map_size(area) == 1, do: {:ok, area}

  defp resolve_scope(%{"kind" => "chapter", "chapter" => choice} = area, context)
       when map_size(area) == 2 do
    with {:ok, chapter} <- resolve(choice, ["chapter"], context) do
      {:ok, %{"kind" => "chapter", "ref" => chapter["ref"]}}
    end
  end

  defp resolve_scope(_, _), do: :invalid

  defp subject(nil, _, _), do: {:ok, nil}

  defp subject(%{"source_ref" => _} = choice, _, context) do
    with {:ok, target} <- resolve(choice, ~w(character rules foreshadowing), context),
         do: {:ok, %{"ref" => target["ref"]}}
  end

  defp subject(selector, text, _) do
    with {:ok, name, _} <- AuthorSelection.select(text, selector, []),
         do: {:ok, %{"name" => name}}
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

  defp change(@record, text, subject, area, source, nil, _),
    do: {:ok, WorkDecision.record(text, subject, area, source)}

  defp change(op, text, _, area, source, choice, %{work_id: work} = context) when op != @record do
    with {:ok, basis} <- resolve(choice, [@facet], context),
         %WorkDecision{scope: ^area} = current <- WorkDecisionRepo.find(work, basis["ref"]),
         true <- current.version == basis["version"] do
      WorkDecision.change(current, op, text, source)
    else
      _ -> {:error, :work_decision_changed}
    end
  end

  defp change(_, _, _, _, _, _, _), do: {:error, :invalid_decision_input}
end

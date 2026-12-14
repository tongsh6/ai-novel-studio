defmodule NovelApplication.QuestionReview do
  @moduledoc """
  主模型在多题开始时排出能独立回答的题。收到自由回答或前提改变时，
  核实哪些题仍需要问。判断只影响本轮问答，不代作者作出作品取舍。
  """
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorSelection
  @tool "review_questions"

  def plan(questions, %{"question_refs" => [_, _ | _]} = wait) do
    group = waiting(questions, wait)
    if Enum.all?(group, &ordinary?/1), do: prepare(group, nil)
  end

  def plan(_, _), do: nil

  def start(%{status: "awaiting_author", waiting: wait, open_questions: questions}, action, turn) do
    if action["response_kind"] == "free_text" or match?([_ | _], wait["blocked"]) do
      source =
        if action["response_kind"] != NovelDomain.WorkDecision.defer_operation(),
          do: "author_input:" <> turn

      questions |> waiting(wait) |> Enum.filter(&ordinary?/1) |> prepare(source)
    end
  end

  def start(_, _, _), do: nil

  defp ordinary?(q), do: not Map.has_key?(q, "later_ref")

  defp waiting(questions, wait),
    do: Enum.filter(questions, &(&1["question_ref"] in wait["question_refs"]))

  defp prepare([], _), do: nil

  defp prepare(group, source),
    do: %{source: source, remaining: Enum.map(group, &Map.take(&1, ~w(question_ref question)))}

  def scope(work, review) do
    RequestIR.message(:scope_update, :application, [
      RequestIR.scope_block(%{
        "work_id" => work,
        "context" => %{
          "answer_source" => review.source,
          "remaining_questions" => review.remaining,
          "effect" => "按问题之间的依赖核对提问顺序，不沿用出题时的编号。只把当前不依赖别题答案的题放入 ready，先问会影响后续的前提。依赖这些前提的问题暂不展示。"
        }
      })
    ])
  end

  def tools(review) do
    ref = %{"type" => "string", "enum" => Enum.map(review.remaining, & &1["question_ref"])}

    ready = %{
      "type" => "array",
      "items" => ref,
      "description" => "按先后列出现在可以独立回答的全部题号。若一题的某个答案会让另一题不再成立，先列前者，后者等答复再判断。"
    }

    props =
      if review.source,
        do: %{"ready" => ready, "covered" => covered_schema(ref)},
        else: %{"ready" => ready}

    spec = %{
      name: @tool,
      schema_version: "review_questions/v1",
      description: "先核对每个问题成立的前提。ready 第一项就是作者接下来看到的题，后面的题即使跳过第一题也能独立回答。未列的仍然保留，不替作者决定。",
      input_schema: %{
        "type" => "object",
        "required" => Map.keys(props),
        "properties" => props,
        "additionalProperties" => false
      }
    }

    {[spec], "required"}
  end

  defp covered_schema(ref) do
    %{
      "type" => "array",
      "description" => "只列出这次答复已回答或使前提消失的题，逐项摘录这次答复原话并说明理由。没有就填空数组。跳过不算回答。",
      "items" => %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ~w(question_ref author_quote reason),
        "properties" => %{
          "question_ref" => ref,
          "author_quote" => %{"type" => "string"},
          "reason" => %{"type" => "string"}
        }
      }
    }
  end

  def assess(review, request, calls) do
    text = answer_text(request, review.source)
    refs = Enum.map(review.remaining, & &1["question_ref"])
    results = Enum.map(calls, &check(&1, text, refs))
    covered = collect(results, "covered")
    ready = collect(results, "ready") -- covered
    {covered, ready, RequestIR.message(:tool, :tool_result, results)}
  end

  defp collect(results, field),
    do: results |> Enum.flat_map(&(&1.content[field] || [])) |> Enum.uniq()

  defp answer_text(_, nil), do: nil

  defp answer_text(request, source) do
    Enum.find_value(RequestIR.supplied_messages(request), fn message ->
      case RequestIR.MessageCoverage.author_source(message, request.run) do
        %{ref: ^source, text: text} -> text
        _ -> nil
      end
    end)
  end

  defp check(%{name: @tool, arguments: %{"ready" => ready} = args} = call, text, refs)
       when is_list(ready) do
    covered =
      for %{"question_ref" => ref, "author_quote" => quote, "reason" => reason} <-
            List.wrap(args["covered"]),
          ref in refs,
          is_binary(text),
          is_binary(reason),
          String.trim(reason) != "",
          {:ok, _, _} <- [AuthorSelection.excerpt(text, %{"quote" => quote})],
          do: ref

    RequestIR.observation_block(call.call_id, %{
      content: %{
        "tool" => @tool,
        "covered" => covered,
        "ready" => Enum.filter(ready, &(&1 in refs)) -- covered,
        "summary" => "已核对问题顺序，不构成作者答复或作品取舍。"
      }
    })
  end

  defp check(call, _, _),
    do:
      RequestIR.observation_block(call.call_id, %{
        status: "unavailable",
        content: %{"summary" => "本次只能核实已答内容，原问题保留。"}
      })
end

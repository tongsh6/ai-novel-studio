defmodule NovelApplication.QuestionReview do
  @moduledoc """
  主模型在多题开始时排出能独立回答的题。作者实际点选或手写答复后，
  核实哪些题仍需要问。判断只影响本轮问答，不代作者作出作品取舍。
  """
  alias NovelApplication.AuthorQuestionTool
  alias NovelFoundation.ID
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorSelection
  @tool "review_questions"
  @grounding "question_review_grounding"

  def plan(questions, %{"question_refs" => [_, _ | _]} = wait) do
    group = waiting(questions, wait)
    if Enum.all?(group, &ordinary?/1), do: prepare(group, nil)
  end

  def plan(_, _), do: nil

  def start(%{status: "awaiting_author", waiting: wait, open_questions: questions}, action, turn) do
    source =
      if action["response_kind"] != NovelDomain.WorkDecision.defer_operation(),
        do: "author_input:" <> turn

    # 能先答只决定顺序。实际答案仍可能解开另一题，或让原选项不再成立。
    if source || match?([_ | _], wait["blocked"]) do
      questions |> waiting(wait) |> Enum.filter(&ordinary?/1) |> prepare(source)
    end
  end

  def start(_, _, _), do: nil

  defp ordinary?(q), do: not Map.has_key?(q, "later_ref")

  defp waiting(questions, wait),
    do: Enum.filter(questions, &(&1["question_ref"] in wait["question_refs"]))

  defp prepare([], _), do: nil

  defp prepare(group, source),
    do: %{
      source: source,
      remaining:
        Enum.map(group, fn q ->
          Map.take(q, ~w(question_ref goal_quote question))
          |> Map.put("replies", AuthorQuestionTool.replies(q))
        end)
    }

  def scope(work, review) do
    RequestIR.question_progress(work, %{
      "answer_source" => review.source,
      "remaining_questions" => review.remaining,
      "effect" =>
        "只核对 remaining_questions 列出的题，已答的那一题不用再报。先检查作者的实际答复是否让前提消失，不臆造另一种情境来延续原题。其余能独立回答的题再按顺序列入 ready。"
    })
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
      schema_version: "review_questions/v2",
      description: "先核对每个问题成立的前提。ready 第一项就是作者接下来看到的题，后面的题即使跳过第一题也能独立回答。未列的仍然保留，不替作者决定。",
      input_schema: %{
        "type" => "object",
        "required" => Map.keys(props),
        "properties" =>
          Map.put(props, "updated_replies", %{
            "type" => "array",
            "description" =>
              "逐一核对 ready 中的题。若只看 answer 无法直接回答题干或 goal_quote，或者选项和说明与新答复冲突，请给出该题完整的新选项。题干不变，不增加问题。无须更新就省略。",
            "items" => %{
              "type" => "object",
              "additionalProperties" => false,
              "required" => ~w(question_ref replies),
              "properties" => %{
                "question_ref" => ref,
                "replies" => AuthorQuestionTool.replies_schema()
              }
            }
          }),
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
        "required" => ~w(question_ref answer_quote reason),
        "properties" => %{
          "question_ref" => ref,
          "answer_quote" => %{
            "type" => "string",
            "description" => "只从 answer_source 指向的这一次作者答复中逐字摘录，不复述题干或 goal_quote。"
          },
          "reason" => %{"type" => "string"}
        }
      }
    }
  end

  def assess(review, request, calls) do
    text = answer_text(request, review.source)
    refs = Enum.map(review.remaining, & &1["question_ref"])
    results = Enum.map(calls, &check(&1, text, refs, review.remaining))
    message = RequestIR.message(:tool, :tool_result, results)

    checked = accepted(results)
    remaining = Enum.reject(review.remaining, &(&1["question_ref"] in checked.covered))

    # 某一项错引不能撤销同一答复中已核实的其他项。只把未定项交还主模型一次。
    if review.source && remaining != [] && not Map.has_key?(review, :verified) &&
         Enum.any?(results, &(&1.content["error_code"] == @grounding)) do
      next = Map.merge(review, %{remaining: remaining, verified: checked.covered})
      {:correct, next, message}
    else
      covered = Map.get(review, :verified, []) ++ checked.covered
      {:ok, %{checked | covered: covered}, message}
    end
  end

  defp accepted(results) do
    covered = collect(results, "covered")
    ready = collect(results, "ready") -- covered

    updates =
      for result <- results,
          {ref, replies} <- result.content["updated_replies"] || %{},
          into: %{},
          do: {ref, {result.call_id, replies}}

    %{covered: covered, ready: ready, updates: updates}
  end

  defp changed_replies(args, group, ready) do
    for %{"question_ref" => ref, "replies" => replies} <- List.wrap(args["updated_replies"]),
        ref in ready,
        AuthorQuestionTool.valid_replies?(replies),
        Enum.any?(group, &(&1["question_ref"] == ref and &1["replies"] != replies)),
        into: %{},
        do: {ref, replies}
  end

  # 只重新交付已核定的同一道题。新按钮、新工具出处，原始草稿仍归原题。
  def renew(state, updates, ready, provider_ref) do
    replacements =
      for q <- state.open_questions,
          old = q["question_ref"],
          {call_id, replies} <- List.wrap(updates[old]),
          old in ready,
          ref = ID.unique("q"),
          into: %{} do
        next =
          q
          |> Map.put_new("origin_ref", old)
          |> Map.merge(%{
            "question_ref" => ref,
            "options" => AuthorQuestionTool.options(replies, ref),
            "source_tool_result_ref" => call_id,
            "provider_call_ref" => provider_ref
          })

        {old, next}
      end

    remap = fn ref -> get_in(replacements, [ref, "question_ref"]) || ref end
    retired = Enum.filter(state.open_questions, &Map.has_key?(replacements, &1["question_ref"]))
    questions = Enum.map(state.open_questions, &Map.get(replacements, &1["question_ref"], &1))
    wait = Map.update!(state.waiting, "question_refs", &Enum.map(&1, remap))

    {%{state | waiting: wait, open_questions: questions}, Enum.map(ready, remap), retired,
     Enum.map(retired, &replacements[&1["question_ref"]])}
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

  defp check(%{name: @tool, arguments: %{"ready" => ready} = args} = call, text, refs, group)
       when is_list(ready) do
    covered =
      for %{"question_ref" => ref, "answer_quote" => quote, "reason" => reason} <-
            List.wrap(args["covered"]),
          ref in refs,
          is_binary(text),
          is_binary(reason),
          String.trim(reason) != "",
          {:ok, _, _} <- [AuthorSelection.excerpt(text, %{"quote" => quote})],
          do: ref

    ready = Enum.filter(ready, &(&1 in refs)) -- covered

    fact = %{
      "tool" => @tool,
      "covered" => covered,
      "ready" => ready,
      "updated_replies" => changed_replies(args, group, ready)
    }

    if length(covered) == length(List.wrap(args["covered"])) do
      RequestIR.observation_block(call.call_id, %{
        content: Map.put(fact, "summary", "已核对问题顺序，不构成作者答复或作品取舍。")
      })
    else
      RequestIR.observation_block(call.call_id, %{
        status: "partial",
        content:
          Map.merge(fact, %{
            "error_code" => @grounding,
            "remaining_refs" => refs -- covered,
            "remaining_questions" =>
              for(
                q <- group,
                q["question_ref"] not in covered,
                do: Map.take(q, ~w(question_ref question))
              ),
            "summary" =>
              "已核实的 covered 保留。只核对 remaining_questions 的题号和本次作者答复，原话能解决的列入 covered，仍需问的再列 ready。"
          })
      })
    end
  end

  defp check(call, _, _, _),
    do:
      RequestIR.observation_block(call.call_id, %{
        status: "unavailable",
        content: %{"summary" => "本次只能核实已答内容，原问题保留。"}
      })
end

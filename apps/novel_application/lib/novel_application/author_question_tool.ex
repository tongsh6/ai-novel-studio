defmodule NovelApplication.AuthorQuestionTool do
  @moduledoc """
  模型提出一个创作问题和作者可以直接说出的答复。选项身份由应用分配，
  原稿选择来自绑定的真实版本，模型不提供按钮权限或机器代号。
  """
  alias NovelApplication.{AuthorInput, LaterQuestion}
  alias NovelDomain.AuthorSelection
  alias NovelFoundation.ID

  @name "ask_author"

  def spec do
    %{
      name: @name,
      schema_version: "ask_author/v3",
      description:
        "只问为完成作者原要求尚缺的一个创作选择。先定题干，再写每个回答。多题先提会改变后题的前提。将这次需要的题按顺序提出，备齐后用 wait_for_author 一起等待。每次展示一题，答齐后整组提交。重提原事项带已读 later_ref，多项可同组，选稿由应用提供真实稿号。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "delivery" => LaterQuestion.delivery_schema(),
          "goal_quote" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "从本次最初的作者要求逐字摘出本题要解决的那一小句。只问这一步需要的选择，不把它改成另一个问题。"
          },
          "independent" => %{
            "type" => "boolean",
            "description" => "本组前面的题暂时跳过时，这题仍可独立回答就填 true。依赖前题答案填 false。"
          },
          "later_ref" => %{
            "type" => "string",
            "description" => "有稍后决定时，先读 read_archive 的 later。重提原问题填其 ref，独立新问题填 new。"
          },
          "question" => %{
            "type" => "string",
            "description" => "用一句直接的问句问清 goal_quote 所指的具体选择。题干只提问，分析放在各项 effect。重提时交代为什么现在需要选。"
          },
          "replies" => replies_schema()
        },
        "required" => ~w(delivery goal_quote question),
        "additionalProperties" => false
      }
    }
  end

  # 模型决定题意。原请求片段只证明来源，不授权交稿或登记。
  def from_goal?(request, quote) do
    ref = get_in(request.run, [:goal, "source_ref"])

    with {:ok, source} <- AuthorInput.supplied_source(request, ref),
         {:ok, _, _} <- AuthorSelection.excerpt(source.text, %{"quote" => quote}) do
      true
    else
      _ -> false
    end
  end

  # 只有等候前明确留下的原请求片段能继续引出普通追问。真正的旧分歧另有同书引用与版本核对。
  defp in_scope?(%{"later_ref" => _}, _, _), do: true
  defp in_scope?(_, nil, _), do: true
  defp in_scope?(_, :complete, _), do: false

  defp in_scope?(_, scope, quote),
    do: match?({:ok, _, _}, AuthorSelection.excerpt(scope, %{"quote" => quote}))

  def prepare(args, call_id, link, context) do
    question = args["question"]
    replies = Map.get(args, "replies", [])

    cond do
      not LaterQuestion.available?(link, Map.get(context, :open_questions, [])) ->
        {:error, :question_already_open, "这一项已在本组，保留原题。可继续准备其他问题或一起等待。"}

      not is_binary(question) or String.trim(question) == "" ->
        {:error, :empty_question, "请先说明当前要决定的一件事。"}

      not LaterQuestion.valid_delivery?(args["delivery"]) ->
        {:error, :question_delivery_required,
         "请按作者原要求声明 delivery。只在对话讨论、试读或比较用 preview，其他用途用 unchanged。"}

      not in_scope?(link, context[:discussion_scope], args["goal_quote"]) or
          not from_goal?(context.actual_request, args["goal_quote"]) ->
        {:error, :question_goal_required, "请从当前原始创作要求摘录本题依据 goal_quote。只处理该要求尚需作者选择的部分，已经完成就收束。"}

      not valid_replies?(replies) ->
        {:error, :invalid_question_replies, "replies 每项用 answer 提供一个能直接回答题干的选项。写法的影响另填 effect。"}

      true ->
        ref = ID.unique("q")

        options = Map.get_lazy(link, "options", fn -> options(replies, ref) end)

        %{
          observation: %{
            call_id: call_id,
            status: "ok",
            source_refs: [%{ref: "question:#{ref}"}],
            content: %{
              "tool" => @name,
              "question_ref" => ref,
              "status" => "open",
              "summary" => "本题已收。请继续提交同组的其他问题，备齐后用 wait_for_author 一次等待，作者逐题回答。"
            }
          },
          artifact: nil,
          preview_only: LaterQuestion.preview?(args),
          question:
            Map.merge(link, %{
              "question_ref" => ref,
              "source_tool_result_ref" => call_id,
              "independent" => args["independent"] == true,
              "goal_quote" => args["goal_quote"],
              "question" => String.trim(question),
              "options" => options
            })
        }
    end
  end

  def replies_schema do
    %{
      "type" => "array",
      "description" => "每个 answer 单独拿出来都要直接回答题干和 goal_quote。遵守作者要求的选项数，没有合适选项或重提选稿时省略。",
      "items" => %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["answer"],
        "properties" => %{
          "answer" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "作者点选后实际提交的回答。只写题目所问的内容，不用写法的意义或后续动作代替。"
          },
          "effect" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "可选。用一句话解释这种写法的影响，不当作作者答复。"
          }
        }
      }
    }
  end

  defp valid_replies?(items), do: is_list(items) and Enum.all?(items, &valid_reply?/1)

  defp valid_reply?(%{"answer" => text} = item) do
    present?(text) and (not Map.has_key?(item, "effect") or present?(item["effect"]))
  end

  defp valid_reply?(_), do: false
  defp present?(text), do: is_binary(text) and String.trim(text) != ""

  defp options(replies, ref) do
    Enum.with_index(replies, 1)
    |> Enum.map(fn {item, index} ->
      Map.merge(Map.take(item, ["effect"]), %{
        "label" => String.trim(item["answer"]),
        "value" => "choice:#{ref}:#{index}",
        "kind" => "choice"
      })
    end)
  end
end

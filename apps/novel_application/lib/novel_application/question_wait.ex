defmodule NovelApplication.QuestionWait do
  @moduledoc "用真实未答问题控制等待、逐题推进与恢复。还有下一题时记录原要求中的对应片段。"
  alias NovelCommon.RequestIR
  alias NovelFoundation.ID
  alias NovelApplication.{AuthorQuestionTool, LaterQuestion}
  @timeout "awaiting_author_timeout"

  @tool "wait_for_author"
  @next "ask_next"
  @modes [@next, "resume", "finish"]

  def spec do
    %{
      name: @tool,
      schema_version: "wait_for_author/v3",
      description:
        "本组问题（含重提）备齐后调用一次。界面按顺序逐题展示，答齐后整组提交。原任务尚有内容要交付时用 resume，follow_up_quote 逐字复制一段连续原话，不能用省略号拼接。仅在选择本身就是最终结果时用 finish。须根据回答才能拟出的下一题用 ask_next，同样要引用依据。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "question_refs" => %{
            "type" => "array",
            "description" => "省略时等待当前所有未答题，包含同组先提交的题。",
            "items" => %{"type" => "string"},
            "minItems" => 1
          },
          "after_answer" => %{
            "type" => "string",
            "enum" => @modes,
            "description" => "本组答完后需要执行的工作。"
          },
          "follow_up_quote" => %{
            "type" => "string",
            "description" =>
              "逐字引用作者要求在回答之后再做的事。resume 引用要交付的内容，ask_next 引用下一项问题。没有剩余委托就选 finish，省略此字段。"
          }
        },
        "required" => ["after_answer"],
        "additionalProperties" => false
      }
    }
  end

  def request(args, call_id, context) do
    open_refs = Map.get(context, :open_question_refs, [])
    refs = Map.get(args, "question_refs", open_refs)
    mode = args["after_answer"]

    cond do
      context[:wait_requested] ->
        {:error, nil, "本组已有等待请求，请使用一个明确的等待条件。"}

      mode not in @modes ->
        {:error, :invalid_wait_mode, "请说明答完后还有下一题（ask_next）、继续交付（resume）或结束（finish）。"}

      mode != "finish" and
          not AuthorQuestionTool.from_goal?(context.actual_request, args["follow_up_quote"]) ->
        {:error, :question_goal_required,
         "请重试。follow_up_quote 必须是本次原话中一段连续的委托，保留标点，不得拼接或概括。引用失败不代表任务已完成。"}

      mode == "finish" and Map.has_key?(args, "follow_up_quote") ->
        {:error, :invalid_wait_mode, "finish 表示收齐即结束，不填写 follow_up_quote。"}

      not is_list(refs) or refs == [] or Enum.uniq(refs) != refs or
          not Enum.all?(refs, &(&1 in open_refs)) ->
        {:error, nil, "等待必须绑定当前真实未回答的问题，请核对 question_ref。"}

      true ->
        wait =
          Map.take(args, ["after_answer", "follow_up_quote"]) |> Map.put("question_refs", refs)

        receipt(call_id, refs, wait)
    end
  end

  defp receipt(call_id, refs, wait) do
    %{
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: Enum.map(refs, &%{ref: "question:#{&1}"}),
        content:
          Map.merge(wait, %{
            "tool" => @tool,
            "status" => "wait_requested",
            "summary" => "已请求在本组工具交换提交后等待指定问题的答复。"
          })
      },
      artifact: nil,
      question: nil,
      wait: wait
    }
  end

  def next_scope(%{"after_answer" => @next, "follow_up_quote" => quote}, _), do: quote
  def next_scope(_, true), do: :complete
  def next_scope(_, _), do: nil

  @skip "skip_question"
  def skip_command, do: @skip

  # 模型指定等待范围和次序。已重提的真实前提不能因漏填题号而从本组消失。
  def group(questions, wait) do
    linked = for %{"later_ref" => _, "question_ref" => ref} <- questions, do: ref
    Map.update!(wait, "question_refs", &Enum.uniq(&1 ++ linked))
  end

  def ordered(questions, %{"question_refs" => refs}) do
    index = Map.new(questions, &{&1["question_ref"], &1})

    Enum.map(refs, &Map.fetch!(index, &1)) ++
      Enum.reject(questions, &(&1["question_ref"] in refs))
  end

  def current(%{collecting_questions: true}), do: nil
  def current(%{open_questions: questions}), do: List.first(questions)

  def collecting?(%{open_questions: [_, _ | _]}, _), do: true

  def collecting?(state, new_questions),
    do: new_questions != [] or LaterQuestion.waiting_for_choice?(state)

  def origin(q), do: q["origin_ref"] || q["question_ref"]

  def actions(state) do
    case skip_plan(state) do
      {action, _} -> [action]
      nil -> []
    end
  end

  # 跳过只改变本组顺序。只有模型标明可独立回答且尚未跳过的题能提前。
  defp skip_plan(
         %{
           status: "awaiting_author",
           open_questions: [current | rest],
           waiting: %{"question_refs" => [ref | refs]},
           skipped_questions: passed
         } = state
       ) do
    unless Map.has_key?(passed, origin(current)) do
      {ahead, behind} =
        rest
        |> Enum.take(length(refs))
        |> Enum.split_with(fn q ->
          q["independent"] == true and not Map.has_key?(passed, origin(q))
        end)

      if ahead != [] do
        action = %{
          "action_type" => @skip,
          "question_ref" => ref,
          "expected_goal_version" => state.goal_version
        }

        order = Enum.map(ahead ++ [current | behind], & &1["question_ref"])
        {action, order}
      end
    end
  end

  defp skip_plan(_), do: nil

  def skip(state, action) do
    case skip_plan(state) do
      {^action, order} ->
        waiting = Map.put(state.waiting, "question_refs", order)

        {:ok,
         %{
           state
           | waiting: waiting,
             open_questions: ordered(state.open_questions, waiting),
             skipped_questions: Map.put(state.skipped_questions, origin(current(state)), true)
         }}

      _ ->
        {:error, :question_changed}
    end
  end

  def checkpoint(state, reason) do
    if state.status == "awaiting_author" or
         (state.status == "running" and not is_nil(state.inquiry || Map.get(state, :supplement))) or
         match?(%{"code" => @timeout}, reason) do
      ids = Enum.map(state.open_questions, & &1["question_ref"])

      waiting =
        Map.update!(state.waiting, "question_refs", &Enum.filter(&1, fn ref -> ref in ids end))

      if waiting["question_refs"] != [] do
        %{
          "goal_source_ref" => state.goal_source_ref,
          "goal_version" => state.goal_version,
          "waiting" => waiting,
          "open_refs" => ids,
          "skipped" => Map.get(state, :skipped_questions, %{}),
          "preview_only" => state.preview_only == true,
          "answer_refs" => state.answer_refs,
          "saved_answers" => state.saved_answers
        }
      end
    end
  end

  def reissue(saved, questions, run) do
    identities = Map.new(questions, &{&1["question_ref"], ID.unique("q")})

    waiting =
      for {field, refs} <- saved["waiting"], into: %{} do
        if field == "question_refs" do
          {field, Enum.map(refs, &Map.fetch!(identities, &1))}
        else
          {field, refs}
        end
      end

    renewed =
      Enum.map(questions, fn q ->
        q
        |> Map.drop(~w(submission_id close_reason))
        |> Map.put_new("origin_ref", q["question_ref"])
        |> Map.merge(%{
          "question_ref" => identities[q["question_ref"]],
          "status" => "open",
          "run_id" => run
        })
      end)

    {waiting, renewed}
  end

  def offer(nil), do: nil

  def offer(%{segment: segment, questions: questions, checkpoint: saved, changed: changed}) do
    first = Enum.find(questions, &(&1["question_ref"] in saved["waiting"]["question_refs"]))

    %{
      run_id: segment.run_id,
      question: first["question"],
      origin_ref: first["origin_ref"] || first["question_ref"],
      changed: changed,
      remaining: length(saved["waiting"]["question_refs"])
    }
  end

  def transfer_message(state, prior, questions) do
    context = %{
      "continue_author_request" => state.goal_source_ref,
      "prior_run" => prior,
      "questions" =>
        Enum.map(
          questions,
          &Map.take(&1, ~w(question_ref origin_ref question later_ref later_version))
        ),
      "effect" =>
        if(questions == [],
          do: "等待期间相关事项已改变。先查当前原文、稍后决定和生效的取舍，再判断哪些前提仍未解决。保留已提交的答复，不能将旧问题当作新答复。",
          else: "作者接回先前的讨论。原目标仍适用，未答问题沿新引用继续，暂存答案尚未提交。"
        )
    }

    RequestIR.Scope.question_progress(state.work_id, context)
  end
end

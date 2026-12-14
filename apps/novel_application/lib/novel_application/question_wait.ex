defmodule NovelApplication.QuestionWait do
  @moduledoc "用真实未答问题控制等待、逐题推进与恢复。还有下一题时记录原要求中的对应片段。"
  alias NovelCommon.RequestIR
  alias NovelFoundation.ID
  alias NovelApplication.{AuthorQuestionTool, DecisionDependencies}
  @timeout "awaiting_author_timeout"

  @tool "wait_for_author"
  @next "ask_next"
  @modes [@next, "resume", "finish"]

  def spec do
    %{
      name: @tool,
      schema_version: "wait_for_author/v2",
      description:
        "先向应用提交原要求里能确定的问题，再一起等待，作者每次只看一题。默认 finish，选择本身就是作者要的结果，收齐即结束。只有作者要求答后另交内容时选 resume，必须填写 follow_up_quote。须根据回答才能拟出的下一题用 ask_next，同样要引用依据。",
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
        {:error, :question_goal_required, "请用 follow_up_quote 摘录作者要求答后再做的事。若只需收集答案，请选 finish。"}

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

  # 已交付的问题身份不随排列改变。等待顺序由模型提交，其他题保留交付次序。
  def ordered(questions, %{"question_refs" => refs}) do
    index = Map.new(questions, &{&1["question_ref"], &1})

    Enum.map(refs, &Map.fetch!(index, &1)) ++
      Enum.reject(questions, &(&1["question_ref"] in refs))
  end

  # ready 由模型判读。没有列入的题仍保留，只有真实答复才能解除其依赖。
  def schedule(state, refs, ready) do
    ready = Enum.filter(ready, &(&1 in refs))
    ready = if ready == [], do: Enum.take(refs, 1), else: ready

    {passed, now} =
      Enum.split_with(ready, fn ref ->
        q = Enum.find(state.open_questions, &(&1["question_ref"] == ref))
        skipped?(q, state.skipped_questions)
      end)

    blocked = refs -- ready
    Map.merge(state.waiting, %{"question_refs" => now ++ passed ++ blocked, "blocked" => blocked})
  end

  def current(%{open_questions: questions}), do: List.first(questions)

  defp origin(q), do: q["origin_ref"] || q["question_ref"]
  defp key(q), do: q["later_ref"] || origin(q)

  def restore_origin(q, skipped) do
    version = q["later_version"]

    case Map.get(skipped, key(q)) do
      %{"version" => ^version, "origin" => ref} ->
        Map.put(q, "origin_ref", ref)

      _ ->
        q
    end
  end

  def actions(%{status: "awaiting_author", open_questions: [q | rest]} = state) do
    if not skipped?(q, state.skipped_questions) and can_advance?(q, rest, state) do
      [
        %{
          "action_type" => @skip,
          "question_ref" => q["question_ref"],
          "expected_goal_version" => state.goal_version
        }
      ]
    else
      []
    end
  end

  def actions(_), do: []

  defp skipped?(q, skipped) do
    case Map.get(skipped, key(q)) do
      %{"version" => version} -> version == q["later_version"]
      _ -> false
    end
  end

  defp ready_refs(wait), do: wait["question_refs"] -- Map.get(wait, "blocked", [])

  defp can_advance?(%{"later_ref" => _} = q, _, state) do
    next = q["next_if_skipped"]

    is_binary(next) and state.decision_checks[next] == {q["next_version"], :pending} and
      not Map.has_key?(state.skipped_questions, next)
  end

  defp can_advance?(_, rest, state) do
    Enum.any?(
      rest,
      &(&1["question_ref"] in ready_refs(state.waiting) and
          not skipped?(&1, state.skipped_questions))
    )
  end

  @doc "跳过只改变当前目标的问题顺序。没有作者消息、答复或新取舍。"
  def skip(state, action) do
    if action in actions(state) do
      [q | rest] = state.open_questions

      skipped =
        Map.put(state.skipped_questions, key(q), %{
          "origin" => origin(q),
          "version" => q["later_version"],
          "next" => q["next_if_skipped"],
          "next_version" => q["next_version"]
        })

      move(%{state | skipped_questions: skipped}, q, rest)
    else
      {:error, :question_changed}
    end
  end

  defp move(state, %{"later_ref" => ref, "later_version" => version} = q, rest) do
    with {:ok, %{changed: false}} <-
           NovelPersistence.WorkSessionRepo.question_wait(
             state.work_id,
             state.session_id,
             state.run_id
           ),
         true <-
           NovelPersistence.WorkDecisionRepo.current_question?(
             state.work_id,
             %{"later_ref" => q["next_if_skipped"], "later_version" => q["next_version"]},
             nil
           ) do
      checks = Map.put(state.decision_checks, ref, {version, :pending})

      next = %{
        state
        | open_questions: rest,
          decision_checks: checks,
          status: "running",
          phase: "thinking",
          waiting: nil
      }

      {:ok, next, [q], skipped_message(state, q)}
    else
      _ -> {:error, :question_changed}
    end
  end

  defp move(state, q, _) do
    refs =
      Enum.map(state.open_questions, & &1["question_ref"])
      |> Enum.filter(&(&1 in state.waiting["question_refs"]))

    waiting = schedule(state, refs, ready_refs(state.waiting))
    next = %{state | open_questions: ordered(state.open_questions, waiting), waiting: waiting}
    {:ok, next, [], skipped_message(state, q)}
  end

  defp skipped_message(state, q) do
    RequestIR.question_progress(state.work_id, %{
      "continue_author_request" => state.goal_source_ref,
      "skipped_question" => q["question_ref"],
      "skipped_later_ref" => q["later_ref"],
      "next_if_skipped" => q["next_if_skipped"],
      "effect" => "作者跳过本题，未给答案。先处理下一件独立的问题，依赖原答案的问题也先放下。其余问题处理后，若仍绕不开原题，再说明原因并重提。"
    })
  end

  def checkpoint(state, reason) do
    if state.status == "awaiting_author" or
         (state.status == "running" and not is_nil(state.inquiry)) or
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
          "checks" => DecisionDependencies.save(state.decision_checks)
        }
      end
    end
  end

  def reissue(saved, questions, run) do
    identities = Map.new(questions, &{&1["question_ref"], ID.unique("q")})

    waiting =
      for {field, refs} <- saved["waiting"], into: %{} do
        if field in ["question_refs", "blocked"] do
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
          else: "作者接回先前的讨论。原请求和已提交的答复仍适用，未答问题沿新引用继续。"
        )
    }

    RequestIR.question_progress(state.work_id, context)
  end
end

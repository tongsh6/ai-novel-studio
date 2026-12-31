defmodule NovelApplication.QuestionWait do
  @moduledoc "按实际登记回执和当前未答状态限定等待、逐题推进与恢复。"
  alias NovelCommon.RequestIR
  alias NovelFoundation.ID
  @timeout "awaiting_author_timeout"
  @tool "wait_for_author"
  @modes ~w(continue finish)

  def new_ref, do: "question:" <> ID.unique("q")

  def after_answer_schema do
    %{
      "type" => "string",
      "enum" => @modes,
      "description" =>
        "continue 让你收到作者决定和执行结果，再处理原委托中的剩余事项，包括核对正式稿、回答、追问或继续创作。finish 会在收齐点选后直接结束运行，你将无法再读取或回复，只在原委托到此全部完成时选择。自由答复仍交回你理解。"
    }
  end

  def valid_mode?(mode), do: mode in @modes

  def eligible_refs(%{waiting: nil} = state, questions) do
    for %{"question_ref" => ref, "status" => "open", "run_id" => run, "goal_version" => version} <-
          questions,
        run == state.run_id and version == state.goal_version,
        do: ref
  end

  def eligible_refs(_, _), do: []

  def specs([]), do: []

  def specs(refs) do
    [
      %{
        name: @tool,
        schema_version: "wait_for_author/v4",
        description: "已经收到本组各题的登记回执后，再一次请求等待。不能和新提问同批。普通题可一起发送。带正式稿件取舍的题逐个确认、逐个生效。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "question_refs" => %{
              "type" => "array",
              "minItems" => 1,
              "uniqueItems" => true,
              "description" => "按顺序原样复制各题的 question_ref。省略即等待全部未答题，重提的同组前提始终保留。",
              "items" => %{"type" => "string", "enum" => refs}
            },
            "after_answer" => after_answer_schema()
          },
          "required" => ["after_answer"],
          "additionalProperties" => false
        }
      }
    ]
  end

  # 省略范围必须仍表示全部未答题。收窄窗口后缺少任一登记结果就不能替模型补选。
  def supply(spec, request) do
    refs = declared(spec)
    if refs != [] and refs -- registered_refs(request) == [], do: [spec], else: []
  end

  def registered_refs(request) do
    registered =
      for %{status: "ok", content: %{"question_ref" => ref} = content} <-
            RequestIR.Observation.visible_observations(request),
          registered?(content),
          do: ref

    committed =
      for %{role: "scope_update", provenance: "application", blocks: blocks} <-
            RequestIR.supplied_messages(request),
          %{type: "scope", content: content} <- blocks,
          ref <- scoped_questions(content),
          do: ref

    registered ++ committed
  end

  defp scoped_questions(%{"context" => %{"prior_run" => _, "questions" => questions}})
       when is_list(questions),
       do: for(%{"question_ref" => ref} <- questions, do: ref)

  defp scoped_questions(%{
         "reviewed_delivery" => %{
           "receipt" => %{"confirmation" => "registered", "question_ref" => ref}
         }
       }),
       do: [ref]

  defp scoped_questions(_), do: []

  defp registered?(%{"tool" => "ask_author", "status" => "open"}), do: true

  defp registered?(%{"material_kind" => "proposal_receipt", "confirmation" => "registered"}),
    do: true

  defp registered?(_), do: false

  defp declared(spec) do
    get_in(RequestIR.Tools.input_schema(spec), ["properties", "question_refs", "items", "enum"]) ||
      []
  end

  defp supplied(%RequestIR{supply: %{}} = request) do
    case Enum.find(request.tools, &(RequestIR.Tools.name(&1) == @tool)) do
      nil -> []
      spec -> if supply(spec, request) == [], do: [], else: declared(spec)
    end
  end

  defp supplied(_), do: []

  def request(args, call_id, context) do
    open = Map.get(context, :open_question_refs, [])
    refs = Map.get(args, "question_refs", open)
    mode = args["after_answer"]

    cond do
      context[:wait_requested] ->
        {:error, :question_wait_unavailable, "已请求等待，请勿重复。"}

      Map.get(context, :new_question_count, 0) > 0 ->
        {:error, :question_receipt_required, "本批不另行等待。先核对各题实际登记回执，尚未等待时再按未答题引用请求。"}

      open == [] or supplied(context[:actual_request]) != open ->
        {:error, :question_wait_unavailable, "本次没有可等待的未答登记回执。已答题不再等待。"}

      mode not in @modes or Map.keys(args) -- ~w(question_refs after_answer) != [] ->
        {:error, :invalid_wait_mode, "仅填写 after_answer（continue 或 finish）和可选的 question_refs。"}

      not is_list(refs) or refs == [] or Enum.uniq(refs) != refs or refs -- open != [] ->
        {:error, :invalid_question_refs, "请原样复制未答题的 question_ref，并按需要的顺序提交。"}

      true ->
        wait = group(context.open_questions, %{"after_answer" => mode, "question_refs" => refs})
        receipt(call_id, wait)
    end
  end

  defp receipt(call_id, wait) do
    %{
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: Enum.map(wait["question_refs"], &%{ref: &1}),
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

  def attach(result, nil, _), do: result

  def attach(%{question: questions} = result, mode, prior) when mode in @modes do
    refs = Enum.map(List.wrap(questions), & &1["question_ref"])
    wait = group(prior, %{"question_refs" => refs, "after_answer" => mode})

    result
    |> Map.put(:wait, wait)
    |> update_in(
      [:observation, :content],
      &Map.merge(&1, Map.put(wait, "wait", "awaiting_author"))
    )
  end

  @skip "skip_question"
  def skip_command, do: @skip

  # 模型指定等待范围和次序。已重提的真实前提不能因漏填题号而从本组消失。
  defp group(questions, wait) do
    linked = for %{"later_ref" => _, "question_ref" => ref} <- questions, do: ref
    Map.update!(wait, "question_refs", &Enum.uniq(&1 ++ linked))
  end

  def ordered(questions, %{"question_refs" => refs}) do
    index = Map.new(questions, &{&1["question_ref"], &1})

    Enum.map(refs, &Map.fetch!(index, &1)) ++
      Enum.reject(questions, &(&1["question_ref"] in refs))
  end

  # 等待范围保留全部未决题，只有连续的普通问答可以共用一次提交。
  def submission_refs(%{waiting: nil}), do: []

  def submission_refs(%{waiting: %{"question_refs" => refs}, open_questions: questions}) do
    decisions =
      for q <- questions,
          Enum.any?(q["options"] || [], & &1["candidate_effect"]),
          into: MapSet.new(),
          do: q["question_ref"]

    case Enum.take_while(refs, &(not MapSet.member?(decisions, &1))) do
      [] -> Enum.take(refs, 1)
      ordinary -> ordinary
    end
  end

  def current(%{collecting_questions: true}), do: nil
  def current(%{open_questions: questions}), do: List.first(questions)

  def collecting?(%{open_questions: [_, _ | _]}, _), do: true

  def collecting?(state, new_questions),
    do: new_questions != [] or Enum.any?(state.open_questions, &Map.has_key?(&1, "later_ref"))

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
    available = submission_refs(state)

    unless Map.has_key?(passed, origin(current)) do
      {ahead, behind} =
        rest
        |> Enum.take(length(refs))
        |> Enum.split_with(fn q ->
          q["question_ref"] in available and q["independent"] == true and
            not Map.has_key?(passed, origin(q))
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

  def checkpoint(%{waiting: nil}, _reason), do: nil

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
    identities = Map.new(questions, &{&1["question_ref"], new_ref()})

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

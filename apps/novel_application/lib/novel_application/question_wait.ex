defmodule NovelApplication.QuestionWait do
  @moduledoc "让本次创作在真实未答问题处停下。只保存来源和控制信息，不复制题目或作者原文。"
  alias NovelCommon.RequestIR
  alias NovelFoundation.ID
  alias NovelApplication.DecisionDependencies
  @timeout "awaiting_author_timeout"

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
      Map.update!(saved["waiting"], "question_refs", fn refs ->
        Enum.map(refs, &Map.fetch!(identities, &1))
      end)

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

    RequestIR.message(:scope_update, :application, [
      RequestIR.scope_block(%{"work_id" => state.work_id, "context" => context})
    ])
  end
end

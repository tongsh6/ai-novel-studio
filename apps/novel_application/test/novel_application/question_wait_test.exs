defmodule NovelApplication.QuestionWaitTest do
  use ExUnit.Case, async: true
  alias NovelApplication.{QuestionWait, LaterQuestion}

  test "只试读的目的继续适用于后续选稿，不再提供越过这个范围的交稿按钮" do
    q = LaterQuestion.scope_answer(%{"later_ref" => "work_decision:second"}, true)

    reply = %{
      "question_ref" => "q",
      "action_id" => "reply:q",
      "idempotency_key" => "reply:q",
      "label_key" => "reply",
      "response_kind" => "free_text"
    }

    actions = LaterQuestion.actions(q, [], reply)
    assert q["answer_scope"] == "current_goal"
    assert Enum.map(actions, & &1["response_kind"]) == ["free_text", "inquire"]
    refute "propose_prose" in LaterQuestion.allowed(%{preview_only: true})
  end

  test "重开只接未答问题，稿号选择和未发答复沿用原出处，旧动作没有发送权" do
    question = fn ref ->
      %{
        "question_ref" => ref,
        "source_turn_ref" => "turn",
        "run_id" => "old",
        "question" => ref,
        "status" => "open",
        "goal_version" => 2
      }
    end

    state = %{
      goal_source_ref: "author_input:refined",
      goal_version: 2,
      open_questions: [question.("cloth")],
      preview_only: true,
      saved_answers: [],
      answer_refs: ["first_answer"],
      status: "awaiting_author",
      inquiry: nil,
      waiting: %{"question_refs" => ["boat", "cloth"], "after_answer" => "continue"}
    }

    saved = NovelApplication.QuestionWait.checkpoint(state, nil)
    assert saved["waiting"]["question_refs"] == ["cloth"]
    assert saved["goal_source_ref"] == "author_input:refined"
    assert saved["preview_only"]
    assert saved["answer_refs"] == ["first_answer"]

    {new_wait, [replacement], presented} =
      NovelApplication.QuestionWait.reissue(saved, [question.("cloth")], "new")

    assert presented == []
    refute replacement["question_ref"] == "cloth"
    assert replacement["origin_ref"] == "cloth"
    assert replacement["run_id"] == "new"
    assert new_wait["question_refs"] == [replacement["question_ref"]]
    assert new_wait["after_answer"] == "continue"

    {_, [again], _} =
      NovelApplication.QuestionWait.reissue(
        %{saved | "waiting" => new_wait},
        [replacement],
        "third"
      )

    assert again["origin_ref"] == "cloth"
    refute NovelApplication.QuestionWait.checkpoint(%{state | status: "completed"}, nil)
  end

  test "接回同一目标可核实重启前提交的回答，不把同会话其他目标或查证输入当作授权" do
    alias NovelApplication.AuthorInput
    run = %{run_id: "new", goal: %{"version" => 2, "source_ref" => "author_input:start"}}

    answer = %{
      "agent_run_id" => "prior",
      "submission_id" => "answer",
      "submission" => %{
        "kind" => "answer",
        "question_ref" => "boat",
        "expected_goal_version" => 2
      }
    }

    assert AuthorInput.for_goal?(answer, run, ["answer"])
    refute AuthorInput.for_goal?(answer, run, [])
    refute AuthorInput.for_goal?(answer, %{run | goal: %{"version" => 3}}, ["answer"])

    refute AuthorInput.for_goal?(Map.put(answer, "answer_scope", AuthorInput.goal_only()), run, [
             "answer"
           ])
  end

  test "跳过重提的第一题只在已备好的组内换序，不能把依赖它的题当作下一题" do
    q = fn id, independent ->
      %{
        "question_ref" => id,
        "later_ref" => "ref:" <> id,
        "later_version" => "v:" <> id,
        "independent" => independent
      }
    end

    questions = [q.("trip", true), q.("seen", false), q.("ticket", true)]

    state = %{
      status: "awaiting_author",
      work_id: "same",
      goal_version: 1,
      open_questions: questions,
      skipped_questions: %{},
      saved_answers: [],
      waiting: %{"question_refs" => ~w(trip seen ticket)}
    }

    [skip] = QuestionWait.actions(state)
    assert {:ok, next} = QuestionWait.skip(state, skip)
    assert next.status == "awaiting_author"
    assert next.waiting["question_refs"] == ~w(ticket trip seen)
    assert {:error, :question_changed} = QuestionWait.skip(next, skip)
    assert QuestionWait.actions(next) == []
  end

  test "只能在组内找到其他独立题时跳过，题意不由应用判断" do
    current = %{"question_ref" => "a"}
    dependent = %{"question_ref" => "b", "independent" => false}

    state = %{
      status: "awaiting_author",
      goal_version: 2,
      open_questions: [current, dependent],
      saved_answers: [],
      skipped_questions: %{},
      waiting: %{"question_refs" => ~w(a b)}
    }

    assert QuestionWait.actions(state) == []
  end
end

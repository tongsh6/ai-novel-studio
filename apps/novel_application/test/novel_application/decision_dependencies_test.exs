defmodule NovelApplication.DecisionDependenciesTest do
  use ExUnit.Case, async: true
  alias NovelApplication.{DecisionDependencies, LaterQuestion}

  test "只试读的目的继续适用于后续选稿，不再提供越过这个范围的交稿按钮" do
    q = LaterQuestion.scope_answer(%{"later_ref" => "review:second"}, true)

    reply = %{
      "question_ref" => "q",
      "action_id" => "reply:q",
      "idempotency_key" => "reply:q",
      "label_key" => "reply",
      "response_kind" => "free_text"
    }

    actions = LaterQuestion.actions(q, [], reply)
    assert Enum.any?(actions, &(&1["delivery"] == "preview"))
    refute Enum.any?(actions, &(&1["delivery"] == "draft"))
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
      decision_checks: %{},
      answer_refs: ["first_answer"],
      status: "awaiting_author",
      inquiry: nil,
      waiting: %{"question_refs" => ["boat", "cloth"], "after_answer" => "resume"}
    }

    saved = NovelApplication.QuestionWait.checkpoint(state, nil)
    assert saved["waiting"]["question_refs"] == ["cloth"]
    assert saved["goal_source_ref"] == "author_input:refined"
    assert saved["preview_only"]
    assert saved["answer_refs"] == ["first_answer"]

    {new_wait, [replacement]} =
      NovelApplication.QuestionWait.reissue(saved, [question.("cloth")], "new")

    refute replacement["question_ref"] == "cloth"
    assert replacement["origin_ref"] == "cloth"
    assert replacement["run_id"] == "new"
    assert new_wait["question_refs"] == [replacement["question_ref"]]

    {_, [again]} =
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

  test "收到一个答复后重新核其余判断，已在别处解决的依赖不能再卡住作者" do
    facts = for ref <- ~w(a b c d), do: %{"ref" => ref, "revision_ref" => ref}
    read = %{content: %{"tool" => "read_archive", "facet" => "later", "facts" => facts}}

    skip = %{
      content: %{"tool" => "continue_without_choice", "later_ref" => "b", "revision_ref" => "b"}
    }

    first = %{"later_ref" => "a", "later_version" => "a"}
    checks = DecisionDependencies.advance(%{}, [read, skip], [first])
    revised = DecisionDependencies.answered(checks, first, Enum.take(facts, 3))
    assert Enum.sort(DecisionDependencies.pending(revised)) == ["b", "c"]
    assert DecisionDependencies.restore(DecisionDependencies.save(revised)) == revised
    refute DecisionDependencies.can_ask?(revised, first)
    assert DecisionDependencies.can_ask?(revised, %{"later_ref" => "b", "later_version" => "b"})
  end

  test "同一场景中选稿与船期各有身份，选了试读仍须解决未回答的船期" do
    review = %{"ref" => "review:chapter", "revision_ref" => "r", "data" => %{}}
    ship = %{"ref" => "work_decision:boat", "revision_ref" => "b", "data" => %{}}
    read = %{content: %{"tool" => "read_archive", "facet" => "later", "facts" => [review, ship]}}

    checks =
      DecisionDependencies.advance(%{}, [read], [
        %{"later_ref" => "review:chapter", "later_version" => "r"}
      ])

    assert DecisionDependencies.pending(checks) == ["work_decision:boat"]
    state = %{decision_checks: checks, draft_review: nil, inquiry: nil, preview_only: true}

    assert {tools, "required"} =
             DecisionDependencies.tools(
               state,
               [%{name: "ask_author"}, %{name: "propose_prose"}],
               true
             )

    assert Enum.map(tools, & &1.name) == ["continue_without_choice", "ask_author"]

    assert {[], "auto"} =
             DecisionDependencies.tools(
               %{state | inquiry: "question"},
               [%{name: "ask_author"}],
               true
             )

    assert LaterQuestion.wait(
             [%{"later_ref" => "review:chapter", "question_ref" => "first"}],
             nil
           )["question_refs"] == ["first"]
  end
end

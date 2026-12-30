defmodule NovelApplication.QuestionAnswers do
  @moduledoc """
  普通多题暂存至作者主动发送。稿件确认只提交当前项，立即办理。
  """
  alias NovelApplication.{AuthorInput, QuestionWait}
  alias NovelDomain.WorkDecision

  @defer WorkDecision.defer_operation()

  def capture(question, action, turn, text, submitted, submission) do
    text =
      case {submission["profile_edit"] || submission["content_edit"] || submission["outline_edit"],
            action["candidate_ref"]} do
        {%{"volume_plan" => %{"title" => title}}, "discuss:" <> _} ->
          "带着修改继续讨论「#{title}」整卷大纲"

        {%{"volume_plan" => %{"title" => title}}, _} ->
          "按修改确认「#{title}」整卷大纲"

        {%{"design_fields" => _}, "discuss:" <> _} ->
          "带着设计修改继续讨论"

        {%{"design_fields" => _}, _} ->
          "按修改确认设计"

        {%{"edited_chapter_title" => title}, "discuss:" <> _} ->
          "带着《#{title}》的修改继续讨论"

        {%{"edited_chapter_title" => title}, _} ->
          "按修改确认《#{title}》和正文"

        {%{} = edit, "discuss:" <> _} ->
          if(map_size(edit) > 0, do: "带着修改继续讨论", else: text)

        {%{"fields" => fields}, _} when is_map(fields) ->
          target =
            if name = fields["name"],
              do: "「#{String.trim(name)}」",
              else: "这份资料"

          "按修改确认并入档" <> target

        _ ->
          text
      end

    %{
      "origin" => QuestionWait.origin(question),
      "run_id" => question["run_id"],
      "turn" => turn,
      "text" => text,
      "submission" => submission,
      "action" => Map.take(action, ~w(action_id response_kind candidate_ref))
    }
    |> then(fn item ->
      if submitted == text, do: item, else: Map.put(item, "submitted_text", submitted)
    end)
  end

  def replay(saved, run, turn, text, submission) do
    case Enum.find(saved, &(&1["turn"] == turn)) do
      nil ->
        :new

      %{"run_id" => ^run, "submission" => ^submission} = item ->
        if Map.get(item, "submitted_text", item["text"]) == text, do: :saved, else: :conflict

      _ ->
        :conflict
    end
  end

  # 同组暂存后，补充已经进了会话，答复尚未提交。只记录次序和实际来源，不判断有无改口。
  def note_input([], _turn), do: []

  def note_input(saved, turn) do
    List.update_at(
      saved,
      -1,
      &Map.update(&1, "following_inputs", [turn], fn refs -> refs ++ [turn] end)
    )
  end

  def interleaved?(replies) do
    Enum.any?(replies, &(&1.following_inputs != [])) and
      Enum.all?(
        replies,
        &(is_nil(&1.question["later_ref"]) and is_nil(&1.question["material_refs"]))
      )
  end

  def sequence(state, replies) do
    if interleaved?(replies) do
      order =
        Enum.flat_map(replies, fn reply ->
          [
            %{
              "reply_to" => reply.question["question_ref"],
              "answer_source" => "author_input:" <> reply.turn
            }
            | Enum.map(reply.following_inputs, &%{"main_input" => "author_input:" <> &1})
          ]
        end)

      [
        NovelCommon.RequestIR.Scope.question_progress(state.work_id, %{
          "continue_author_request" => state.goal_source_ref,
          "answer_order" => order,
          "effect" => "按实际先后核对暂存答复和其间主输入。结合原委托处理，不按整组提交的时间推断作者最后的意思。"
        })
      ]
    else
      []
    end
  end

  def visible(%{open_questions: [%{"confirmation_ref" => _} = current | _]}), do: [current]
  def visible(%{saved_answers: [], open_questions: questions}), do: questions

  def visible(state) do
    saved = MapSet.new(state.saved_answers, & &1["origin"])
    Enum.reject(state.open_questions, &MapSet.member?(saved, QuestionWait.origin(&1)))
  end

  @doc "只给本次主消息提供发送之前就登记的普通题。卡片暂存、稍后决定和正式效果各守原入口。"
  def ordinary_refs(state) do
    for q <- visible(state),
        q["status"] == "open" and q["goal_version"] == state.goal_version and
          q["run_id"] == state.run_id and is_nil(q["later_ref"]) and
          is_nil(q["material_refs"]) and not Enum.any?(q["options"], & &1["candidate_effect"]),
        do: q["question_ref"]
  end

  def supplement_scope(
        %{
          supplement: %{visible: visible, material: nil},
          open_questions: [%{"confirmation_ref" => group, "material_refs" => [visible]} | _]
        } = state
      )
      when is_binary(visible) do
    refs =
      for %{"confirmation_ref" => ^group, "material_refs" => [ref]} <- state.open_questions,
          do: ref

    [
      NovelCommon.RequestIR.Scope.question_progress(state.work_id, %{
        "confirmation_ref" => group,
        "material_refs" => refs,
        "artifact_ref" => visible,
        "effect" =>
          "当前显示第一份，其他原件已交付、未决定。作者只确认眼前一份时仅办理这一份。明确授权多份时按原顺序对各原件分别调用 accept_delivery 或 discard_delivery，核对本次完整原话，每次核对实际回执。没有明确授权的保持待定。"
      })
    ]
  end

  def supplement_scope(state) do
    case NovelApplication.AuthorQuestionTool.visible_confirmation(state) do
      {q, ref} ->
        [question] = state.open_questions

        [
          NovelCommon.RequestIR.Scope.question_progress(state.work_id, %{
            "question_ref" => q,
            "question" => question["question"],
            "artifact_ref" => ref,
            "effect" =>
              "此确认已显示，应用默认保留，无需再问。下一条是作者的独立补充。先分清它与本稿的关系：仅涉及别的事项时直接回应，不处置本题；只追问或讨论本稿时用 resolve_author_question 的 discuss，只讨论原稿。作者明确撤销本次确认要求并给出替代委托时用 obsolete 关闭此题、保留原稿，再按这次原话继续。改稿或明确取舍各走对应操作。"
          })
        ]

      nil ->
        []
    end
  end

  def resolution_specs(%{supplement: %{turn_id: turn}}, {question, ref}) do
    description =
      "处理主输入与眼前稿件 #{ref} 的关系。只追问或讨论本稿（包括手改）用 discuss，结束这一题并只读讨论，不写入。作者明确不再需要当前确认、另有替代委托时用 obsolete 并说明 reason，结束原题、保留原稿，下一次按补充原话继续工作。两者都不是采用或舍弃原稿，不得用于无关补充、保留确认或明确要求直接采用/舍弃时；要求修订当前确认稿则按修订契约操作。"

    resolution_spec(turn, description, %{
      "type" => "object",
      "additionalProperties" => false,
      "required" => ["question_ref", "outcome"],
      "properties" => %{
        "question_ref" => %{"type" => "string", "enum" => [question]},
        "outcome" => %{"type" => "string", "enum" => ~w(discuss obsolete)},
        "reason" => %{"type" => "string", "minLength" => 1}
      },
      "oneOf" => [
        %{
          "properties" => %{"outcome" => %{"enum" => ["discuss"]}},
          "not" => %{"required" => ["reason"]}
        },
        %{"properties" => %{"outcome" => %{"enum" => ["obsolete"]}}, "required" => ["reason"]}
      ]
    })
  end

  # 最后一题不能连带提交或清空尚在卡片中暂存的答复。
  def resolution_specs(%{saved_answers: [_ | _], waiting: %{"question_refs" => [_]}}, _), do: []

  def resolution_specs(%{supplement: %{turn_id: turn, ordinary: before}} = state, nil) do
    refs = Enum.filter(ordinary_refs(state), &(&1 in before))

    if refs == [] do
      []
    else
      description =
        "关闭已经解决的普通待答题。作者明确回答用 answered。前提消失用 obsolete 并填 reason。原委托允许你自行决定且已选定写法时用 agent_decided 并填 arrangement。追问、无关补充或仍需亲选时不调用。不会代点或写入作品。"

      resolution_spec(turn, description, %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["question_ref", "outcome"],
        "properties" => %{
          "question_ref" => %{"type" => "string", "enum" => refs},
          "outcome" => %{
            "type" => "string",
            "enum" => ~w(answered obsolete agent_decided)
          },
          "reason" => %{"type" => "string", "minLength" => 1},
          "arrangement" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "你已决定采用的具体创作安排。"
          }
        },
        "oneOf" => [
          %{"properties" => %{"outcome" => %{"enum" => ["answered"]}}},
          %{
            "properties" => %{"outcome" => %{"enum" => ["obsolete"]}},
            "required" => ["reason"]
          },
          %{
            "properties" => %{"outcome" => %{"enum" => ["agent_decided"]}},
            "required" => ["arrangement"]
          }
        ]
      })
    end
  end

  def resolution_specs(_, _), do: []

  defp resolution_spec(turn, description, item) do
    [
      %{
        name: "resolve_author_question",
        schema_version: "resolve_author_question/v2",
        description: description,
        input_schema: %{
          "type" => "object",
          "additionalProperties" => false,
          "required" => ["author_input_ref", "resolutions"],
          "properties" => %{
            "author_input_ref" => %{"type" => "string", "enum" => ["author_input:" <> turn]},
            "resolutions" => %{"type" => "array", "minItems" => 1, "items" => item}
          }
        }
      }
    ]
  end

  def resolve(%{"author_input_ref" => input, "resolutions" => items}, call_id, context) do
    refs = Enum.map(items, & &1["question_ref"])
    run = context.actual_request.run

    with turn when is_binary(turn) <- context[:supplement],
         true <- input == "author_input:" <> turn,
         {:ok, _, row} <- AuthorInput.committed(context, input),
         true <-
           row.content["agent_run_id"] == run.run_id and
             row.content["submission"]["kind"] == "steer" and
             row.content["submission"]["expected_goal_version"] == run.goal["version"],
         true <- eligible?(items, refs, row.content["submission"], context) do
      resolved =
        Enum.map(items, fn item ->
          if item["outcome"] == "answered",
            do:
              Map.merge(item, %{
                "status" => "answered",
                "close_reason" => "answered",
                "submission_id" => turn
              }),
            else:
              Map.merge(item, %{
                "status" => "closed",
                "close_reason" => "covered",
                "author_input_ref" => input
              })
        end)

      %{
        resolutions: resolved,
        observation: %{
          call_id: call_id,
          status: "ok",
          source_refs: Enum.map(refs, &%{ref: &1}),
          content: %{
            "tool" => "resolve_author_question",
            "resolved" => refs,
            "remaining" => context.waiting_refs -- refs,
            "production_write_performed" => false
          }
        },
        artifact: nil,
        question: nil
      }
    else
      _ -> {:error, :question_changed, "保留原题。只处理本次主消息对应且仍待答的问题。讨论当前稿只能结束其确认，不能替作者取舍。"}
    end
  end

  defp eligible?(
         [%{"outcome" => outcome, "question_ref" => q} = item],
         [q],
         %{"visible_material_ref" => ref} = submission,
         %{replacement: {q, ref}, waiting_refs: [q]}
       )
       when outcome in ~w(discuss obsolete) do
    selected = is_nil(submission["material"]) or submission["material"]["candidate_ref"] == ref
    valid_outcome = outcome == "discuss" or String.trim(item["reason"] || "") != ""
    selected and valid_outcome
  end

  defp eligible?(items, refs, _, context) do
    refs != [] and Enum.uniq(refs) == refs and refs -- context.ordinary_refs == [] and
      refs -- context.sent_refs == [] and
      (context.saved_answers == [] or context.waiting_refs -- refs != []) and
      Enum.all?(items, fn item ->
        case item["outcome"] do
          "answered" -> true
          "obsolete" -> String.trim(item["reason"] || "") != ""
          "agent_decided" -> String.trim(item["arrangement"] || "") != ""
          _ -> false
        end
      end)
  end

  def advance(state, answer) do
    if state.status == "awaiting_author" and length(QuestionWait.submission_refs(state)) > 1 do
      waiting = Map.update!(state.waiting, "question_refs", &tl/1)

      {:saved,
       %{
         state
         | waiting: waiting,
           open_questions: QuestionWait.ordered(state.open_questions, waiting),
           saved_answers: state.saved_answers ++ [answer]
       }}
    else
      submit(state, answer)
    end
  end

  defp submit(state, answer) do
    questions = Map.new(state.open_questions, &{QuestionWait.origin(&1), &1})

    entries =
      for entry <- state.saved_answers ++ [answer] do
        {Map.fetch!(questions, entry["origin"]), entry}
      end

    preview =
      state.preview_only

    targets = if preview, do: %{}, else: editable_targets(entries)
    replies = Enum.map(entries, fn {q, e} -> bind(q, e, targets, preview) end)
    closed = MapSet.new(replies, & &1.question["question_ref"])
    remaining = Enum.reject(state.open_questions, &MapSet.member?(closed, &1["question_ref"]))

    refs =
      for r <- replies,
          not r.deferred,
          is_nil(r.effect_option),
          is_nil(r.metadata["answer_scope"]),
          do: r.turn

    next = %{
      state
      | saved_answers: [],
        open_questions: remaining,
        preview_only: preview,
        collecting_questions: false,
        answer_refs: refs ++ state.answer_refs
    }

    {:submit, next, replies}
  end

  # 模型只能从这组允许登记的自由答复中选取原话。选项、试读和选稿不授予跨题修改权。
  defp editable_targets(entries) do
    for {%{"later_statement" => _, "later_ref" => ref, "later_version" => version} = q,
         %{"action" => %{"response_kind" => "free_text"}}} <- entries,
        is_nil(q["answer_scope"]),
        into: %{},
        do: {ref, version}
  end

  defp bind(q, item, targets, preview) do
    action = item["action"]

    meta =
      Map.merge(Map.take(item, ~w(submission submitted_text)), %{
        "submission_id" => item["turn"],
        "submitted_run_id" => item["run_id"],
        "author_question_ref" => q["question_ref"],
        "action_id" => action["action_id"],
        "candidate_ref" => action["candidate_ref"]
      })

    meta =
      cond do
        preview || q["answer_scope"] -> Map.put(meta, "answer_scope", AuthorInput.goal_only())
        Map.has_key?(targets, q["later_ref"]) -> Map.put(meta, "later_targets", targets)
        true -> meta
      end

    effect_option =
      if action["response_kind"] == "choice" do
        Enum.find(q["options"], fn option ->
          option["value"] == action["candidate_ref"] and is_map(option["candidate_effect"])
        end)
      end

    %{
      question: q,
      action: action,
      effect_option: effect_option,
      turn: item["turn"],
      following_inputs: Map.get(item, "following_inputs", []),
      text: item["text"],
      metadata: meta,
      deferred: action["response_kind"] == @defer
    }
  end
end

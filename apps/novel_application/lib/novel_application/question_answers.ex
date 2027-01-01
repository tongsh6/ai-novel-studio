defmodule NovelApplication.QuestionAnswers do
  @moduledoc """
  普通多题暂存至作者主动发送。稿件确认只提交当前项，立即办理。
  """
  alias NovelApplication.{AuthorInput, LaterQuestion, QuestionWait}
  alias NovelDomain.WorkDecision
  alias NovelPersistence.AdoptionRepository

  @defer WorkDecision.defer_operation()

  def capture(question, action, %AuthorInput{submission: submission} = input) do
    # 按钮表达的是已绑定的动作，显示文字来自当时的问题。手写答复沿用作者提交。
    text = if action["response_kind"] in ["choice", @defer], do: action["label"], else: input.text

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
      "turn" => input.turn_id,
      "created_at" => input.created_at,
      "text" => text,
      "submission" => submission,
      "action" => Map.take(action, ~w(action_id response_kind candidate_ref))
    }
  end

  def saved?(answers, turn), do: Enum.any?(answers, &(&1["turn"] == turn))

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
              "answer_source" => "author_input:" <> reply.input.turn_id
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
          not confirmation_question?(q),
        do: q["question_ref"]
  end

  defp confirmation_question?(q),
    do: Enum.any?(q["options"] || [], &is_map(&1["candidate_effect"]))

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
              "此确认已显示，应用默认保留，无需再问。下一条是作者的独立补充。先分清它与本稿的关系：仅涉及别的事项时直接回应，不处置本题；只追问或讨论本稿时用 resolve_author_question 的 discuss_only，只讨论原稿。作者明确撤销本次确认要求并给出替代委托时用 withdraw_confirmation 关闭此题、保留原稿，再按这次原话继续。改稿或明确取舍各走对应操作。"
          })
        ]

      nil ->
        []
    end
  end

  @purpose "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。"
  @condition "先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。"
  @method "一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。"
  @result "先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。"
  @ordinary_help "作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。"
  @agent_decided_help "作者允许你决定，而且你已经选定具体写法时，用 agent_decided 写明安排。作者还要亲选时不能代定。"
  @multi_help "逐题看影响。同一句话可以解决几道题，也可以让另一些题失去前提。没有变化的题不要列。"
  @option_changes_help "作者仍要亲选，题目也仍成立时，只用 option_changes 改有问题的选项。可以和其他题的变化一起提交，这道题继续等答。"
  @effect_fix_help "答案仍可选，只是影响说错了，就只改 effect。未发生的情节写成可能性。"
  @replace_option_help "答案已不成立才用 replace_with 给出新答案和必要的影响。保留其余选项，不另加一道题。"
  @displayed_help "作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。"
  @material_help "所附稿件只供讨论。作者选哪稿继续打磨，只回答这次创作问题，不表示正式采用。"
  @saved_help "未发送的内容由作者保留。不要推测、代发或改写，不能用本次处理清空整组等待。"
  @saved_capacity "为保留尚未提交的答复，本次最多处理一道题。不要代发或清空其他题。"
  @single_array_help "只处理本次消息改变的这道题。没有变化就不调用。"
  @multi_array_help "同一条消息影响的题放在一起，每题一次。其余题省略。"
  @confirmation_help "作者要你改这份稿，就沿所指版本修订，不先关题。作者已明确采用或舍弃时按实际授权办理，不用本工具。只想先查证、要保留确认或另谈无关事情时，保留原题。"
  @discuss_only_help "只有作者要结束这道确认、只讨论这份稿时才用 discuss_only。接下来只能查阅和回应，不能交修订稿。"
  @withdraw_help "作者明确撤销这次确认并给出替代委托时，用 withdraw_confirmation 说明原因。原稿保留，等下一次实际提供的能力再办新委托。"
  @hand_edit_help "沿作者发送时所指的手改版处理。后来的编辑和别的稿件不在这次范围内。"

  @confirmation_outcomes ~w(discuss_only withdraw_confirmation)

  def resolution_specs(state, confirmation)

  def resolution_specs(%{supplement: %{input: %{turn_id: _}}} = state, {question_ref, _ref}) do
    case Enum.find(state.open_questions, &(&1["question_ref"] == question_ref)) do
      nil -> []
      question -> confirmation_spec(question, state)
    end
  end

  # 最后一题不能连带提交或清空尚在卡片中暂存的答复。
  def resolution_specs(%{saved_answers: [_ | _], waiting: %{"question_refs" => [_]}}, _), do: []

  def resolution_specs(%{supplement: %{input: %{turn_id: _}, ordinary: before}} = state, nil) do
    questions = ordinary_candidates(state, before)

    if questions == [], do: [], else: ordinary_resolution_spec(questions, state)
  end

  def resolution_specs(_, _), do: []

  defp ordinary_candidates(state, before) do
    for q <- visible(state),
        q["question_ref"] in before,
        q["status"] == "open",
        q["goal_version"] == state.goal_version,
        q["run_id"] == state.run_id,
        is_nil(q["later_ref"]),
        not confirmation_question?(q),
        do: q
  end

  defp ordinary_resolution_spec(questions, state) do
    plain = Enum.filter(questions, &(&1["material_refs"] in [nil, []]))
    attached = Enum.reject(questions, &(&1["material_refs"] in [nil, []]))
    saved? = state.saved_answers != []
    single_saved = saved? and length(questions) >= 2
    presented = Map.get(state, :presented_questions, MapSet.new())

    changeable =
      Enum.filter(questions, fn q ->
        q["options"] not in [nil, []] and not MapSet.member?(presented, q["question_ref"])
      end)

    variants =
      List.flatten([
        if(plain != [],
          do: [ordinary_item(plain, ~w(answered obsolete agent_decided), state)],
          else: []
        ),
        if(attached != [], do: [ordinary_item(attached, ~w(answered obsolete), state)], else: []),
        Enum.map(changeable, &option_changes_item(&1, state))
      ])

    items_schema =
      case variants do
        [single] -> single
        many -> %{"oneOf" => many}
      end

    array_help =
      cond do
        single_saved -> @saved_capacity
        length(questions) == 1 -> @single_array_help
        true -> @multi_array_help
      end

    description =
      [
        @purpose,
        @condition,
        @method,
        @ordinary_help,
        if(plain != [], do: @agent_decided_help),
        if(length(questions) > 1, do: @multi_help),
        if(changeable != [], do: @option_changes_help),
        if(changeable != [], do: @effect_fix_help),
        if(changeable != [], do: @replace_option_help),
        @displayed_help,
        if(attached != [], do: @material_help),
        if(saved?, do: @saved_help),
        @result
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.join("\n")

    resolution_spec(
      description,
      items_schema,
      if(single_saved, do: 1, else: length(questions)),
      array_help
    )
  end

  defp ordinary_item(questions, outcomes, state) do
    refs = Enum.map(questions, & &1["question_ref"])

    data =
      Enum.map(questions, &%{"value" => &1["question_ref"], "label" => question_label(&1, state)})

    properties =
      %{
        "question_ref" => %{
          "type" => "string",
          "enum" => refs,
          "description" => "按题意选择本次要处理的原题。本次可选问题（数据）" <> Jason.encode!(data)
        },
        "outcome" => %{
          "type" => "string",
          "enum" => outcomes,
          "description" =>
            if("agent_decided" in outcomes,
              do:
                "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。agent_decided 表示你已受托选定写法，填写 arrangement。",
              else: "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。"
            )
        },
        "reason" => %{
          "type" => "string",
          "minLength" => 1,
          "description" => "说明这道题的哪个前提已经改变。不要代拟答案。"
        }
      }

    properties =
      if "agent_decided" in outcomes do
        Map.put(properties, "arrangement", %{
          "type" => "string",
          "minLength" => 1,
          "description" => "写你在委托内已选定的具体安排，不要说成作者原话。"
        })
      else
        properties
      end

    %{
      "type" => "object",
      "properties" => properties,
      "required" => ["question_ref", "outcome"],
      "additionalProperties" => false,
      "oneOf" => Enum.map(outcomes, &ordinary_branch(&1, outcomes))
    }
  end

  defp ordinary_branch("answered", outcomes) do
    forbid = [%{"required" => ["reason"]}]

    forbid =
      if "agent_decided" in outcomes,
        do: forbid ++ [%{"required" => ["arrangement"]}],
        else: forbid

    %{
      "properties" => %{"outcome" => %{"enum" => ["answered"]}},
      "not" => %{"anyOf" => forbid}
    }
  end

  defp ordinary_branch("obsolete", outcomes) do
    branch = %{
      "properties" => %{"outcome" => %{"enum" => ["obsolete"]}},
      "required" => ["reason"]
    }

    if "agent_decided" in outcomes do
      Map.put(branch, "not", %{"anyOf" => [%{"required" => ["arrangement"]}]})
    else
      branch
    end
  end

  defp ordinary_branch("agent_decided", _outcomes) do
    %{
      "properties" => %{"outcome" => %{"enum" => ["agent_decided"]}},
      "required" => ["arrangement"],
      "not" => %{"anyOf" => [%{"required" => ["reason"]}]}
    }
  end

  defp confirmation_spec(question, state) do
    ref = question["question_ref"]
    hand_edited = state.supplement[:material] != nil

    label =
      base_text(question) <>
        "（当前单稿" <> if(hand_edited, do: "，含作者已提交的手改", else: "") <> "）"

    data = [%{"value" => ref, "label" => label}]

    item = %{
      "type" => "object",
      "properties" => %{
        "question_ref" => %{
          "type" => "string",
          "enum" => [ref],
          "description" => "按题意选择本次要处理的原题。本次可选问题（数据）" <> Jason.encode!(data)
        },
        "outcome" => %{
          "type" => "string",
          "enum" => @confirmation_outcomes,
          "description" =>
            "discuss_only 结束本次确认，只读讨论原稿。withdraw_confirmation 撤去已被新委托明确取代的确认，填写 reason。"
        },
        "reason" => %{
          "type" => "string",
          "minLength" => 1,
          "description" => "说明作者撤去了哪次确认、改要你做什么。不要代拟答案。"
        }
      },
      "required" => ["question_ref", "outcome"],
      "additionalProperties" => false,
      "oneOf" => [
        %{
          "properties" => %{"outcome" => %{"enum" => ["discuss_only"]}},
          "not" => %{"anyOf" => [%{"required" => ["reason"]}]}
        },
        %{
          "properties" => %{"outcome" => %{"enum" => ["withdraw_confirmation"]}},
          "required" => ["reason"]
        }
      ]
    }

    description =
      [
        @purpose,
        @condition,
        @method,
        @confirmation_help,
        @discuss_only_help,
        @withdraw_help,
        if(hand_edited, do: @hand_edit_help),
        @result
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.join("\n")

    resolution_spec(description, item, 1, @single_array_help)
  end

  defp resolution_spec(description, item, max_items, array_help) do
    [
      %{
        name: "resolve_author_question",
        schema_version: "resolve_author_question/v3",
        description: description,
        input_schema: %{
          "type" => "object",
          "additionalProperties" => false,
          "required" => ["resolutions"],
          "properties" => %{
            "resolutions" => %{
              "type" => "array",
              "minItems" => 1,
              "maxItems" => max_items,
              "uniqueItems" => true,
              "items" => item,
              "description" => array_help
            }
          }
        }
      }
    ]
  end

  defp base_text(question), do: String.trim(question["question"] || "")

  defp option_changes_item(question, state) do
    ref = question["question_ref"]
    options = question["options"]
    option_data = Enum.map(options, &%{"value" => &1["value"], "label" => option_label(&1)})

    item = %{
      "type" => "object",
      "properties" => %{
        "option_ref" => %{
          "type" => "string",
          "enum" => Enum.map(options, & &1["value"]),
          "description" => "选择这道题里的原选项。本题可改选项（数据）" <> Jason.encode!(option_data)
        },
        "effect" => %{
          "type" => "string",
          "minLength" => 1,
          "description" => "只改这项写法的影响，选项答案保持不变。"
        },
        "replace_with" => %{
          "type" => "object",
          "properties" => %{
            "answer" => %{
              "type" => "string",
              "minLength" => 1,
              "description" => "写一个作者可以直接选择、能回答原题的新答案。"
            },
            "effect" => %{
              "type" => "string",
              "minLength" => 1,
              "description" => "需要时说明这一新写法对人物、情节或读者体验的影响。"
            }
          },
          "required" => ["answer"],
          "additionalProperties" => false,
          "description" => "提供替代原失效选项的新选项。不沿用原选项的影响说明。"
        }
      },
      "required" => ["option_ref"],
      "additionalProperties" => false,
      "oneOf" => [%{"required" => ["effect"]}, %{"required" => ["replace_with"]}]
    }

    %{
      "type" => "object",
      "properties" => %{
        "question_ref" => %{
          "type" => "string",
          "enum" => [ref],
          "description" =>
            "按题意选择本次要处理的原题。本次可选问题（数据）" <>
              Jason.encode!([%{"value" => ref, "label" => question_label(question, state)}])
        },
        "option_changes" => %{
          "type" => "array",
          "minItems" => 1,
          "maxItems" => length(options),
          "uniqueItems" => true,
          "items" => item,
          "description" => "仅列仍待作者选择、从未展示的这道题里须修正的选项。每项一次，不填 outcome。"
        }
      },
      "required" => ["question_ref", "option_changes"],
      "additionalProperties" => false
    }
  end

  defp option_label(option) do
    answer = String.trim(option["label"] || "")

    case option["effect"] do
      effect when is_binary(effect) and effect != "" -> answer <> "。原说明为" <> effect
      _ -> answer
    end
  end

  @doc "题目选项对应的作者选择动作。选项变更后按同一规则重建。"
  def question_actions(question) do
    q_ref = question["question_ref"]

    option_actions =
      question["options"]
      |> Enum.with_index(1)
      |> Enum.map(fn {opt, idx} ->
        %{
          "action_id" => "choice:#{q_ref}:#{idx}",
          "action_type" => "author_choice",
          "label_key" => "author_question.option",
          "source_turn_ref" => question["source_turn_ref"],
          "target_ref" => q_ref,
          "enabled" => is_nil(opt["candidate_effect"]) or is_nil(question["answer_scope"]),
          "idempotency_key" => "choice:#{q_ref}:#{idx}",
          "question_ref" => q_ref,
          "expected_goal_version" => question["goal_version"],
          "response_kind" => "choice",
          "label" => opt["label"],
          "candidate_ref" => opt["value"]
        }
      end)

    reply_action = %{
      "action_id" => "reply:#{q_ref}",
      "action_type" => "author_choice",
      "label_key" => "author_question.reply",
      "source_turn_ref" => question["source_turn_ref"],
      "target_ref" => q_ref,
      "enabled" => true,
      "idempotency_key" => "reply:#{q_ref}",
      "question_ref" => q_ref,
      "expected_goal_version" => question["goal_version"],
      "response_kind" => "free_text"
    }

    if question["confirmation_ref"],
      do: option_actions,
      else: LaterQuestion.actions(question, option_actions, reply_action)
  end

  defp question_label(question, state) do
    notes =
      [
        display_state(question, state),
        if(question["material_refs"] not in [nil, []], do: "附稿仅讨论")
      ]
      |> Enum.reject(&is_nil/1)

    if notes == [],
      do: base_text(question),
      else: base_text(question) <> "（" <> Enum.join(notes, "，") <> "）"
  end

  # 按实际展示给作者的状态标注题目：当前展示、曾展示、已展示后跳过或从未展示。
  defp display_state(question, state) do
    ref = question["question_ref"]
    skipped = Map.get(state, :skipped_questions, %{})
    presented = Map.get(state, :presented_questions, MapSet.new())
    current? = match?([%{"question_ref" => ^ref} | _], visible(state))

    cond do
      current? -> "当前展示"
      Map.has_key?(skipped, QuestionWait.origin(question)) -> "已展示后跳过"
      MapSet.member?(presented, ref) -> "已展示"
      true -> "未展示"
    end
  end

  def resolve(%{"resolutions" => [_ | _] = items} = args, call_id, context)
      when map_size(args) == 1 do
    turn = context[:supplement]
    run = context.actual_request.run

    with turn when is_binary(turn) <- turn,
         input = "author_input:" <> turn,
         {:ok, _, row} <- AuthorInput.committed(context, input),
         true <-
           row.content["agent_run_id"] == run.run_id and
             row.content["submission"]["kind"] == "steer" and
             row.content["submission"]["expected_goal_version"] == run.goal["version"],
         {:ok, plans} <- plan(items, row.content["submission"], context) do
      finish(plans, turn, input, call_id, context)
    else
      {:error, reason, message} -> {:error, reason, message}
      _ -> {:error, :question_changed, "本次补充与原题的关系已无法核实。未处理，请查当前委托及原题。"}
    end
  end

  def resolve(_args, _call_id, _context) do
    {:error, :invalid_tool_arguments, "本次调用未执行。请按这道题本次提供的选项修正。"}
  end

  defp plan(items, submission, context) do
    result =
      Enum.reduce_while(items, {:ok, [], MapSet.new()}, fn item, {:ok, plans, seen} ->
        ref = if is_map(item), do: item["question_ref"]

        cond do
          not is_map(item) or not is_binary(ref) ->
            {:halt,
             {:error, :invalid_tool_arguments, "本次调用未执行。每题须提供 question_ref。请按这道题本次提供的选项修正。"}}

          MapSet.member?(seen, ref) ->
            {:halt,
             {:error, :invalid_question_resolution,
              "#{title_for(ref, context)}重复或处理方式冲突。本次未执行，同一题只列一次，修正选项放在该题内。"}}

          true ->
            case plan_item(item, context, submission) do
              {:ok, plan} -> {:cont, {:ok, plans ++ [plan], MapSet.put(seen, ref)}}
              error -> {:halt, error}
            end
        end
      end)

    with {:ok, plans, _seen} <- result do
      closed = for plan <- plans, Map.get(plan, :outcome) != nil, do: plan.ref
      saved = Map.get(context, :saved_answers, [])
      waiting = Map.get(context, :waiting_refs, [])

      cond do
        saved != [] and length(plans) > 1 ->
          {:error, :invalid_question_resolution, @saved_capacity}

        saved != [] and waiting -- closed == [] ->
          {:error, :question_changed, "本次处理会影响尚未提交的答复。已保留原题和进度，不要代发。"}

        true ->
          {:ok, plans}
      end
    end
  end

  defp plan_item(item, context, submission) do
    ref = item["question_ref"]
    confirmation = context[:replacement]

    cond do
      is_map(item) and Map.has_key?(item, "option_changes") ->
        option_change_plan(item, ref, context)

      is_tuple(confirmation) and elem(confirmation, 0) == ref ->
        confirmation_plan(item, confirmation, submission, context)

      ref in eligible_ordinary_refs(context) ->
        ordinary_plan(item, ref, context)

      true ->
        {:error, :question_changed, "#{title_for(ref, context)}不在当前可处理范围。请核对实际题目和进度，没有改动其他题目。"}
    end
  end

  defp eligible_ordinary_refs(context) do
    sent = Map.get(context, :sent_refs, [])
    Enum.filter(Map.get(context, :ordinary_refs, []), &(&1 in sent))
  end

  defp confirmation_plan(item, {ref, material_ref}, submission, context) do
    selected =
      is_nil(submission["material"]) or submission["material"]["candidate_ref"] == material_ref

    waiting_ok = Map.get(context, :waiting_refs, []) == [ref]

    with true <- (selected and waiting_ok) || :mismatch,
         :ok <- allowed_keys(item, ~w(question_ref outcome reason), ref, context) do
      case item["outcome"] do
        "discuss_only" ->
          if Map.has_key?(item, "reason") do
            {:error, :invalid_tool_arguments, "本次调用未执行。discuss_only 不填 reason。请按这道题本次提供的选项修正。"}
          else
            {:ok,
             %{
               kind: :confirmation,
               ref: ref,
               outcome: "discuss_only",
               item: item,
               question: question_for(ref, context)
             }}
          end

        "withdraw_confirmation" ->
          if present?(item["reason"]) do
            {:ok,
             %{
               kind: :confirmation,
               ref: ref,
               outcome: "withdraw_confirmation",
               item: item,
               question: question_for(ref, context)
             }}
          else
            missing(context, ref, "理由")
          end

        other ->
          {:error, :invalid_tool_arguments, "本次调用未执行。正式确认不能填 #{other}。请按这道题本次提供的选项修正。"}
      end
    else
      :mismatch ->
        {:error, :question_changed, "当前确认与作者发送时所指稿件或手改不符。请先核实原件，未结束确认。"}

      error ->
        error
    end
  end

  defp ordinary_plan(item, ref, context) do
    question = question_for(ref, context)
    attached = question["material_refs"] not in [nil, []]
    outcomes = if attached, do: ~w(answered obsolete), else: ~w(answered obsolete agent_decided)

    with true <- item["outcome"] in outcomes || :outcome,
         allowed <- outcome_keys(item["outcome"]),
         :ok <- allowed_keys(item, allowed, ref, context) do
      case item["outcome"] do
        "answered" ->
          {:ok, %{kind: :ordinary, ref: ref, outcome: "answered", item: item, question: question}}

        "obsolete" ->
          if present?(item["reason"]),
            do:
              {:ok,
               %{kind: :ordinary, ref: ref, outcome: "obsolete", item: item, question: question}},
            else: missing(context, ref, "理由")

        "agent_decided" ->
          if present?(item["arrangement"]),
            do:
              {:ok,
               %{
                 kind: :ordinary,
                 ref: ref,
                 outcome: "agent_decided",
                 item: item,
                 question: question
               }},
            else: missing(context, ref, "安排")
      end
    else
      :outcome ->
        {:error, :invalid_tool_arguments,
         "本次调用未执行。#{title_for(ref, context)}未提供 #{item["outcome"]}。请按这道题本次提供的选项修正。"}

      error ->
        error
    end
  end

  defp option_change_plan(item, ref, context) do
    question = question_for(ref, context)
    presented = Map.get(context, :presented_questions, MapSet.new())

    cond do
      Map.has_key?(item, "outcome") ->
        {:error, :invalid_tool_arguments,
         "本次调用未执行。每题选 outcome 或 option_changes 之一。请按这道题本次提供的选项修正。"}

      ref not in eligible_ordinary_refs(context) ->
        {:error, :question_changed, "#{title_for(ref, context)}不在当前可处理范围。请核对实际题目和进度，没有改动其他题目。"}

      MapSet.member?(presented, ref) ->
        {:error, :question_changed,
         "#{title_for(ref, context)}已展示，选项未改变。若仍须作者重选，请沿原题完整换题。本次所列变化均未生效。原选项已展示。请重新核对仍需处理的题。"}

      Map.keys(item) -- ~w(question_ref option_changes) != [] ->
        {:error, :invalid_tool_arguments,
         "本次调用未执行。option_changes 不填 outcome 或其他字段。请按这道题本次提供的选项修正。"}

      question["options"] in [nil, []] ->
        {:error, :invalid_tool_arguments,
         "本次调用未执行。#{title_for(ref, context)}没有可修改的选项。请按这道题本次提供的选项修正。"}

      true ->
        with :ok <- valid_option_changes(item["option_changes"], question, ref, context),
             {:ok, new_options, receipts} <-
               apply_option_changes(item["option_changes"], question, ref) do
          {:ok,
           %{
             kind: :option_change,
             outcome: nil,
             ref: ref,
             original: question,
             question: Map.put(question, "options", new_options),
             option_changes: receipts
           }}
        end
    end
  end

  defp valid_option_changes(changes, question, ref, context)
       when is_list(changes) and changes != [] do
    values = Enum.map(question["options"], & &1["value"])

    if Enum.all?(changes, &is_map/1) do
      case Enum.reduce_while(changes, MapSet.new(), fn change, seen ->
             option_ref = change["option_ref"]

             cond do
               Map.keys(change) -- ~w(option_ref effect replace_with) != [] or
                   not is_binary(option_ref) ->
                 {:halt,
                  {:error, :invalid_tool_arguments,
                   "本次调用未执行。每项只填 option_ref 和 effect 或 replace_with 之一。请按这道题本次提供的选项修正。"}}

               option_ref not in values ->
                 {:halt,
                  {:error, :invalid_question_resolution,
                   "「#{option_ref}」不属于这道题的当前可改选项。请核对原题，未替换或修改说明。"}}

               MapSet.member?(seen, option_ref) ->
                 {:halt,
                  {:error, :invalid_question_resolution,
                   "#{title_for(ref, context)}的选项「#{option_ref}」重复或处理方式冲突。本次未执行，同一题只列一次，修正选项放在该题内。"}}

               not exactly_one?(
                 Map.has_key?(change, "effect"),
                 Map.has_key?(change, "replace_with")
               ) ->
                 {:halt,
                  {:error, :invalid_tool_arguments,
                   "本次调用未执行。每项只改 effect 或 replace_with 之一。请按这道题本次提供的选项修正。"}}

               Map.has_key?(change, "effect") and not present?(change["effect"]) ->
                 {:halt,
                  {:error, :invalid_question_resolution,
                   "#{title_for(ref, context)}缺少影响说明。本次未处理，请保留本次所列的有效内容，补齐后再提交。"}}

               Map.has_key?(change, "replace_with") and
                   not valid_replace_with?(change["replace_with"]) ->
                 {:halt,
                  {:error, :invalid_question_resolution,
                   "#{title_for(ref, context)}缺少新答案。本次未处理，请保留本次所列的有效内容，补齐后再提交。"}}

               true ->
                 {:cont, MapSet.put(seen, option_ref)}
             end
           end) do
        %MapSet{} -> :ok
        error -> error
      end
    else
      {:error, :invalid_tool_arguments,
       "本次调用未执行。option_changes 每项须为对象并填写 option_ref。请按这道题本次提供的选项修正。"}
    end
  end

  defp valid_option_changes(_changes, _question, _ref, _context) do
    {:error, :invalid_tool_arguments, "本次调用未执行。option_changes 须为非空数组。请按这道题本次提供的选项修正。"}
  end

  defp exactly_one?(true, false), do: true
  defp exactly_one?(false, true), do: true
  defp exactly_one?(_, _), do: false

  defp valid_replace_with?(%{"answer" => answer} = replacement) when is_map(replacement) do
    present?(answer) and Map.keys(replacement) -- ~w(answer effect) == [] and
      (not Map.has_key?(replacement, "effect") or present?(replacement["effect"]))
  end

  defp valid_replace_with?(_), do: false

  defp apply_option_changes(changes, question, ref) do
    by_value = Map.new(changes, &{&1["option_ref"], &1})

    {new_options, receipts, _next} =
      Enum.reduce(question["options"], {[], [], next_option_number(question["options"])}, fn
        option, {options, receipts, next} ->
          case by_value[option["value"]] do
            nil ->
              {options ++ [option], receipts, next}

            %{"effect" => effect} ->
              text = String.trim(effect)

              receipt = %{
                "question_ref" => ref,
                "option_ref" => option["value"],
                "effect" => text
              }

              {options ++ [Map.put(option, "effect", text)], receipts ++ [receipt], next}

            %{"replace_with" => replacement} ->
              new_ref = "choice:#{ref}:#{next}"
              answer = String.trim(replacement["answer"])

              new_option =
                %{"label" => answer, "value" => new_ref, "kind" => "choice"}
                |> then(fn option ->
                  if present?(replacement["effect"]),
                    do: Map.put(option, "effect", String.trim(replacement["effect"])),
                    else: option
                end)

              replaced =
                %{"answer" => answer}
                |> then(fn map ->
                  if present?(replacement["effect"]),
                    do: Map.put(map, "effect", String.trim(replacement["effect"])),
                    else: map
                end)

              receipt = %{
                "question_ref" => ref,
                "option_ref" => option["value"],
                "replace_with" => replaced,
                "new_option_ref" => new_ref
              }

              {options ++ [new_option], receipts ++ [receipt], next + 1}
          end
      end)

    {:ok, new_options, receipts}
  end

  defp next_option_number(options) do
    numbers =
      for option <- options,
          "choice:" <> rest <- [option["value"]],
          {number, ""} <- [Integer.parse(rest |> String.split(":") |> List.last() || "")],
          do: number

    Enum.max([0 | numbers]) + 1
  end

  defp outcome_keys("answered"), do: ~w(question_ref outcome)
  defp outcome_keys("obsolete"), do: ~w(question_ref outcome reason)
  defp outcome_keys("agent_decided"), do: ~w(question_ref outcome arrangement)
  defp outcome_keys(_), do: ~w(question_ref outcome)

  defp allowed_keys(item, allowed, ref, context) do
    extra = Map.keys(item) -- allowed

    if extra == [] do
      :ok
    else
      {:error, :invalid_tool_arguments,
       "本次调用未执行。#{title_for(ref, context)}不接受 #{Enum.join(Enum.sort(extra), "、")}。请按这道题本次提供的选项修正。"}
    end
  end

  defp missing(context, ref, what) do
    {:error, :invalid_question_resolution,
     "#{title_for(ref, context)}缺少#{what}。本次未处理，请保留本次所列的有效内容，补齐后再提交。"}
  end

  defp present?(text), do: is_binary(text) and String.trim(text) != ""

  defp question_for(ref, context) do
    Enum.find(Map.get(context, :open_questions, []), &(&1["question_ref"] == ref)) ||
      %{"question_ref" => ref, "question" => ref}
  end

  defp title_for(ref, context), do: title(question_for(ref, context), context)

  defp title(question, context) do
    if confirmation_question?(question) and
         match?(["artifact:" <> _], question["material_refs"] || []) do
      "artifact:" <> id = hd(question["material_refs"])

      case AdoptionRepository.delivery_for_decision(Map.get(context, :work_id), id) do
        {:ok, entry} -> "《" <> (entry["title"] || "原稿") <> "》" <> draft_number(entry)
        _ -> base_text(question)
      end
    else
      base_text(question)
    end
  end

  defp draft_number(%{"draft_number" => number}) when is_integer(number) and number > 1,
    do: "第#{number}稿"

  defp draft_number(_), do: ""

  defp finish(plans, turn, input, call_id, context) do
    closures = Enum.filter(plans, &Map.get(&1, :outcome))
    changes = Enum.filter(plans, &(&1.kind == :option_change))

    resolved =
      Enum.map(closures, fn plan ->
        base = Map.take(plan.item, ~w(question_ref outcome reason arrangement))

        case plan.outcome do
          "answered" ->
            Map.merge(base, %{
              "status" => "answered",
              "close_reason" => "answered",
              "submission_id" => turn
            })

          _ ->
            Map.merge(base, %{
              "status" => "closed",
              "close_reason" => "covered",
              "author_input_ref" => input
            })
        end
      end)

    resolved_refs = Enum.map(closures, & &1.ref)
    source_refs = plans |> Enum.map(& &1.ref) |> Enum.uniq()
    remaining = Enum.reject(Map.get(context, :waiting_refs, []), &(&1 in resolved_refs))
    option_receipts = Enum.flat_map(changes, & &1.option_changes)

    summary =
      Enum.join(
        Enum.map(plans, &plan_summary(&1, context)) ++ [remaining_summary(remaining, context)],
        ""
      )

    content =
      %{
        "tool" => "resolve_author_question",
        "summary" => summary,
        "resolved" => resolved_refs,
        "remaining" => remaining,
        "production_write_performed" => false
      }
      |> then(fn content ->
        if option_receipts == [],
          do: content,
          else: Map.put(content, "option_changes", option_receipts)
      end)

    question_updates =
      Enum.map(changes, fn plan ->
        %{
          "question_ref" => plan.ref,
          "question" => plan.question,
          "options" => plan.question["options"],
          "actions" => question_actions(plan.question)
        }
      end)

    %{
      resolutions: resolved,
      question_updates: question_updates,
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: Enum.map(source_refs, &%{ref: &1}),
        content: content
      },
      artifact: nil,
      question: nil
    }
  end

  defp plan_summary(%{kind: :option_change} = plan, context) do
    title = title(plan.original, context)
    by_value = Map.new(plan.original["options"], &{&1["value"], &1})

    Enum.map_join(plan.option_changes, fn
      %{"effect" => _} = receipt ->
        old = by_value[receipt["option_ref"]]
        "已修正#{title}中#{option_short(old)}的影响说明。原答案保留，仍等作者选择。"

      %{"replace_with" => replacement} = receipt ->
        old = by_value[receipt["option_ref"]]

        "已替换#{title}中失效的#{option_short(old)}。新选项为#{trim_sentence(replacement["answer"])}，仍等作者选择。"
    end)
  end

  defp plan_summary(plan, context), do: change_summary(plan, context)

  defp option_short(option), do: trim_sentence(option["label"] || "")

  defp trim_sentence(text), do: String.trim_trailing(String.trim(text), "。")

  defp change_summary(%{outcome: outcome, item: item, question: question}, context) do
    title = title(question, context)

    case outcome do
      "answered" ->
        title <> "已关联本次作者原话，不再等答。"

      "obsolete" ->
        title <> "因" <> String.trim(item["reason"]) <> "已结束。没有生成作者答案。"

      "agent_decided" ->
        title <> "已由你按委托安排为“" <> String.trim(item["arrangement"]) <> "”。没有记作作者回答。"

      "discuss_only" ->
        "已结束" <> title <> "的本次确认。原稿和手改保留，未采用或舍弃。接下来只能查阅和回应。"

      "withdraw_confirmation" ->
        "已撤去" <> title <> "的本次确认。原稿保留，未采用或舍弃。新委托尚未办理，请按本次原话和下一次提供的能力继续。"
    end
  end

  defp remaining_summary([], _context), do: "本组已无待答题。请核对原委托还有哪些工作。"

  defp remaining_summary(refs, context) do
    "仍待回答" <>
      Enum.map_join(refs, "、", &bare_title(&1, context)) <>
      "。其余进度保留，无需重新发题或等答。"
  end

  defp bare_title(ref, context) do
    ref
    |> title_for(context)
    |> String.trim_trailing("？")
    |> String.trim_trailing("。")
    |> String.trim_trailing("?")
    |> String.trim_trailing(".")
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
    replies = Enum.map(entries, fn {q, e} -> bind(q, e, targets, state) end)
    closed = MapSet.new(replies, & &1.question["question_ref"])
    remaining = Enum.reject(state.open_questions, &MapSet.member?(closed, &1["question_ref"]))

    refs =
      for r <- replies,
          not r.deferred,
          is_nil(r.effect_option),
          is_nil(r.metadata["answer_scope"]),
          do: r.input.turn_id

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

  defp bind(q, item, targets, state) do
    action = item["action"]

    meta = %{
      "submitted_run_id" => item["run_id"],
      "author_question_ref" => q["question_ref"],
      "action_id" => action["action_id"],
      "candidate_ref" => action["candidate_ref"]
    }

    meta =
      cond do
        state.preview_only || q["answer_scope"] ->
          Map.put(meta, "answer_scope", AuthorInput.goal_only())

        Map.has_key?(targets, q["later_ref"]) ->
          Map.put(meta, "later_targets", targets)

        true ->
          meta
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
      input: AuthorInput.from_reply(state, item),
      following_inputs: Map.get(item, "following_inputs", []),
      metadata: meta,
      deferred: action["response_kind"] == @defer
    }
  end
end

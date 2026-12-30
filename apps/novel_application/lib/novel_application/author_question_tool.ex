defmodule NovelApplication.AuthorQuestionTool do
  @moduledoc """
  模型提出一个创作问题和作者可以直接说出的答复。选项身份由应用分配，
  原稿选择来自绑定的真实版本，模型不提供按钮权限或机器代号。
  """
  alias NovelApplication.{AuthorInput, LaterQuestion, QuestionInput, QuestionWait, SessionHistory}
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorActionInput
  alias NovelPersistence.AdoptionRepository
  @name "ask_author"

  # 原始委托由当前请求绑定。普通提问无需模型复制作者原话，也不授予写入权限。
  defp current_goal?(%RequestIR{run: run} = request) do
    ref = get_in(run, [:goal, "source_ref"])

    Enum.any?(request.tools, &(RequestIR.Tools.name(&1) == @name)) and
      match?({:ok, _}, AuthorInput.supplied_author_source(request, ref))
  end

  defp current_goal?(_), do: false

  def prepare(args, call_id, link, context) do
    question = args["question"]
    replies = Map.get(args, "replies", [])

    cond do
      not LaterQuestion.available?(link, Map.get(context, :open_questions, [])) ->
        {:error, :question_already_open, "这一项已在本组，保留原题。可继续准备其他问题或一起等待。"}

      not is_binary(question) or String.trim(question) == "" ->
        {:error, :empty_question, "请先说明当前要决定的一件事。"}

      not current_goal?(context[:actual_request]) ->
        {:error, :question_goal_required, "本次未提供可提问的作者委托。"}

      not QuestionInput.allowed?(args, context.actual_request) ->
        {:error, :invalid_question_input, "请核对本次提问参数。普通讨论可附实际已交付原件；正式确认只传本次提供的原稿引用，不能用章节引用。"}

      not QuestionInput.valid_wait?(args) ->
        {:error, :invalid_wait_mode,
         "用 register 只登记并省略 after_answer，或用 ask_and_wait 立即等待并填 after_answer 为 continue 或 finish。"}

      args["after_answer"] != nil and
          (context[:wait_requested] || Map.get(context, :new_question_count, 1) != 1) ->
        {:error, :question_group_required,
         "多道普通讨论题逐条用 register 登记，省略 after_answer；正式确认原稿用单次 ask_and_wait 与 confirmation_mode。"}

      not valid_replies?(replies) ->
        {:error, :invalid_question_replies, "replies 每项用 answer 提供一个能直接回答题干的选项。写法的影响另填 effect。"}

      Map.has_key?(args, "confirmation_mode") and
          args["confirmation_mode"] not in ["each", "choose_one"] ->
        {:error, :invalid_question_input, "确认方式是 each 或 choose_one；普通讨论不填。"}

      args["confirmation_mode"] in ["each", "choose_one"] ->
        delivery_questions(args, call_id, link, context)

      true ->
        ref = QuestionWait.new_ref()

        with {:ok, options, materials} <- bind_options(args, replies, link, context, ref) do
          question =
            Map.merge(link, %{
              "question_ref" => ref,
              "source_tool_result_ref" => call_id,
              "independent" => args["independent"] == true,
              "question" => question_text(options, question),
              "options" => options
            })

          question =
            if materials == [], do: question, else: Map.put(question, "material_refs", materials)

          %{
            observation: %{
              call_id: call_id,
              status: "ok",
              source_refs: [%{ref: ref}],
              content: %{
                "tool" => @name,
                "question_ref" => ref,
                "status" => "open",
                "summary" =>
                  if(args["after_answer"],
                    do: "本题已登记并请求等待。",
                    else: "本题已登记。核对本组回执后用 wait_for_author 等待。"
                  )
              }
            },
            artifact: nil,
            question: question
          }
          |> QuestionWait.attach(args["after_answer"], Map.get(context, :open_questions, []))
        end
    end
  end

  # 正式确认只能由真实原件、实际供给和当前可以执行的效果生成。
  # 每个独立问题沿用既有 QuestionWait 的逐项提交机制。
  defp delivery_questions(args, call_id, link, context) do
    refs = args["material_refs"]
    mode = args["confirmation_mode"]

    with [_ | _] <- refs,
         true <-
           Enum.uniq(refs) == refs and Map.get(context, :open_questions, []) == [] and
             context[:preview_only] != true and args["mode"] == "ask_and_wait" and
             args["after_answer"] in ["continue", "finish"] and args["replies"] in [nil, []],
         true <- mode == "each" or length(refs) >= 2,
         true <-
           is_nil(link["later_ref"]) or
             (link["material_refs"] == refs and (mode == "choose_one" or length(refs) == 1)),
         entries <- delivery_entries(context, refs),
         true <-
           Enum.all?(refs, fn ref ->
             case entries[ref] do
               %{} = entry ->
                 link["material_refs"] == refs or
                   supplied_candidate?(context.actual_request, ref, entry)

               _ ->
                 false
             end
           end) do
      selected =
        Enum.map(refs, &AdoptionRepository.confirmation_entry(context.work_id, entries[&1]))

      {eligible, blocked} = Enum.split_with(selected, &confirmable?/1)
      unavailable = Enum.map(blocked, &unavailable_delivery/1)
      eligible_refs = Enum.map(eligible, &("artifact:" <> &1["artifact_id"]))

      case if(eligible != [] and (mode == "each" or blocked == []),
             do: formal_questions(mode, eligible, args["question"], call_id),
             else: :error
           ) do
        {:ok, questions} ->
          questions =
            questions
            |> Enum.map(&Map.merge(link, &1))
            |> ordered_confirmation(mode, eligible_refs)

          first = hd(questions)["question_ref"]

          %{
            question: if(mode == "choose_one", do: hd(questions), else: questions),
            artifact: nil,
            observation: %{
              call_id: call_id,
              status: "ok",
              source_refs: Enum.map(questions, &%{ref: &1["question_ref"]}),
              content: %{
                "tool" => @name,
                "question_ref" => first,
                "material_refs" => eligible_refs,
                "unavailable_deliveries" => unavailable,
                "status" => "open",
                "summary" =>
                  if(mode == "each",
                    do: "可执行原件逐项确认，每项独立生效。不可执行原件保留，可继续讨论；不要自动换绑或舍弃。",
                    else: "原件可比较，选择的原件才执行；其余不自动舍弃。"
                  )
              }
            }
          }
          |> QuestionWait.attach(args["after_answer"], [])

        _ ->
          if unavailable == [],
            do: material_error(),
            else:
              {:error, :question_material_unavailable,
               "原件当前不能按原依据正式写入；保留原件，先核实具体失效范围：" <> Jason.encode!(unavailable)}
      end
    else
      _ -> material_error()
    end
  end

  defp confirmable?(entry),
    do:
      Enum.any?(
        entry["eligible_effects"] || [],
        &(&1["action_type"] == "accept" and &1["enabled"] == true and
            is_nil(&1["discussion_reason"]))
      )

  defp unavailable_delivery(entry) do
    %{
      "artifact_ref" => "artifact:" <> entry["artifact_id"],
      "reason" =>
        entry["discussion_reason"] || entry["discussion_only_reason"] ||
          "candidate_execution_unqualified"
    }
  end

  defp formal_questions("each", entries, _question, call_id) do
    questions =
      Enum.map(entries, fn entry ->
        ref = QuestionWait.new_ref()
        material = "artifact:" <> entry["artifact_id"]

        case effect_option(entry, "accept", %{"kind" => "choice", "value" => "choice:#{ref}:1"}) do
          %{} = accept ->
            options = single_choices(accept, entry, ref)

            %{
              "question_ref" => ref,
              "source_tool_result_ref" => call_id,
              "independent" => true,
              "material_refs" => [material],
              "question" => question_text(options, accept["label"]),
              "options" => options
            }

          _ ->
            nil
        end
      end)

    if Enum.any?(questions, &is_nil/1), do: :error, else: {:ok, questions}
  end

  defp formal_questions("choose_one", entries, question, call_id) do
    ref = QuestionWait.new_ref()

    choices =
      entries
      |> Enum.with_index(1)
      |> Enum.map(fn {entry, index} ->
        case effect_option(entry, "accept", %{
               "kind" => "choice",
               "value" => "choice:#{ref}:#{index}"
             }) do
          %{} = option -> Map.update!(option, "label", &("原稿 #{index} · " <> &1))
          nil -> nil
        end
      end)

    if Enum.any?(choices, &is_nil/1) do
      :error
    else
      {:ok,
       [
         %{
           "question_ref" => ref,
           "source_tool_result_ref" => call_id,
           "independent" => true,
           "material_refs" => Enum.map(entries, &("artifact:" <> &1["artifact_id"])),
           "question" => String.trim(question),
           "options" =>
             choices ++ [%{"kind" => "choice", "value" => "discuss:" <> ref, "label" => "继续讨论"}]
         }
       ]}
    end
  end

  defp delivery_entries(context, refs) do
    for "artifact:" <> id = ref <- refs,
        {:ok, entry} <- [AdoptionRepository.delivery_for_decision(context.work_id, id)],
        into: %{},
        do: {ref, entry}
  end

  # 顺序是本次每项独立决定的完整实际范围，不依赖稿件种类或数量猜测。
  defp ordered_confirmation([first, _ | _] = questions, "each", refs) do
    group = first["question_ref"]

    questions
    |> Enum.with_index(1)
    |> Enum.map(fn {question, index} ->
      question
      |> Map.delete("independent")
      |> Map.put("confirmation_ref", group)
      |> Map.update!("question", &("#{index}/#{length(refs)} · " <> &1))
    end)
  end

  defp ordered_confirmation(questions, _, _), do: questions

  # 只能以作者发送主消息时可见的同一稿件为起点换题或转入讨论。
  def visible_confirmation(%{
        supplement: %{visible: ref, material: material},
        saved_answers: [],
        open_questions: [%{"material_refs" => [ref], "question_ref" => q} = question]
      })
      when is_binary(ref) do
    if (is_nil(material) or material["candidate_ref"] == ref) and is_nil(question["later_ref"]) and
         Enum.any?(question["options"], &(&1["value"] == "discuss:" <> q)),
       do: {q, ref}
  end

  def visible_confirmation(_), do: nil

  # 一次交稿只有一个真实工具回执。登记、等待和交付由同一会话事务提交。
  def confirm_delivery(%{artifact: art} = result, work, mode, {question, ref}) do
    with true <- get_in(art, ["payload", "revision_of", "artifact_ref"]) == ref,
         %{question: %{}} = delivery <- confirm_delivery(result, work, mode, nil) do
      delivery
      |> Map.put(:resolutions, [
        %{"question_ref" => question, "status" => "closed", "close_reason" => "superseded"}
      ])
      |> put_in([:observation, :content, "superseded_question_ref"], question)
    else
      %{observation: _} = withheld -> withheld
      _ -> {:error, :confirmation_unavailable}
    end
  end

  def confirm_delivery(%{artifact: art} = result, work, mode, nil) do
    qualified = AdoptionRepository.confirmation_entry(work, art)

    with {:ok, [%{"question_ref" => ref} = question]} <-
           formal_questions("each", [qualified], nil, art["source_tool_result_ref"]) do
      result
      |> Map.put(:question, question)
      |> QuestionWait.attach(mode, [])
      |> update_in([:observation, :source_refs], &(&1 ++ [%{ref: ref}]))
      |> update_in(
        [:observation, :content],
        &Map.merge(&1, %{
          "question_ref" => ref,
          "confirmation" => "registered",
          "production_write_performed" => false,
          "summary" => "「#{art["title"]}」已交付。确认题已登记，提交后只等本题。尚未写入作品。"
        })
      )
    else
      _ ->
        update_in(
          result,
          [:observation, :content],
          &Map.merge(&1, %{
            "confirmation" => "unavailable",
            "unavailable_deliveries" => [unavailable_delivery(qualified)],
            "production_write_performed" => false,
            "summary" => "原件已交付，但实际依据或目标不再适用。保留原件，未登记正式写入确认题。"
          })
        )
    end
  end

  defp valid_replies?(items), do: is_list(items) and Enum.all?(items, &valid_reply?/1)

  defp valid_reply?(%{"answer" => text} = item) do
    present?(text) and Map.keys(item) -- ~w(answer effect) == [] and
      (not Map.has_key?(item, "effect") or present?(item["effect"]))
  end

  defp valid_reply?(_), do: false
  defp present?(text), do: is_binary(text) and String.trim(text) != ""

  # Ordinary questions may attach actual material for reference only.
  defp bind_options(args, replies, link, context, ref) do
    materials = Map.get(args, "material_refs", link["material_refs"] || [])

    cond do
      not is_list(materials) or not Enum.all?(materials, &present?/1) or
          Enum.uniq(materials) != materials ->
        material_error()

      link["material_refs"] && materials != link["material_refs"] ->
        material_error()

      materials == [] ->
        {:ok, options(replies, ref), []}

      true ->
        entries = delivery_entries(context, materials)

        if Enum.all?(materials, fn material ->
             case entries[material] do
               %{} = entry ->
                 link["material_refs"] == materials or
                   supplied_candidate?(context.actual_request, material, entry)

               _ ->
                 false
             end
           end), do: {:ok, options(replies, ref), materials}, else: material_error()
    end
  end

  # 单稿题的题干与动作取同一份已核定效果，避免问到实际没有的选项。
  defp question_text([%{"label" => label}, %{"value" => "discuss:" <> _} | _], _),
    do: label <> "？"

  defp question_text(_, question), do: String.trim(question)

  defp single_choices(accept, entry, ref) do
    discuss = %{"kind" => "choice", "value" => "discuss:" <> ref, "label" => "继续讨论"}
    discard = effect_option(entry, "discard", %{"kind" => "choice", "value" => "choice:#{ref}:3"})
    [accept, discuss] ++ List.wrap(discard)
  end

  defp material_error,
    do:
      {:error, :question_material_unavailable,
       "请引用实际交付或读过的本书候选及当前可用效果。先按真实原件身份用 read_delivery 查阅，试读和重提不授予新的正式写入权。"}

  def supplied_candidate?(request, ref, entry) do
    session = entry["source_session_id"]
    turn = entry["source_turn_ref"]
    call = entry["source_tool_result_ref"]

    Enum.any?(SessionHistory.proposal_receipts(request), fn receipt ->
      receipt.artifact_ref == ref and receipt.source_session_id == session and
        receipt.source_turn_ref == turn and receipt.source_tool_result_ref == call
    end) or
      Enum.any?(RequestIR.Observation.usable_observations(request), fn
        %{
          content: %{
            "tool" => "read_delivery",
            "artifact_ref" => ^ref,
            "decision_state" => "pending",
            "source_session_id" => ^session,
            "source_turn_ref" => ^turn,
            "source_tool_result_ref" => ^call
          }
        } ->
          true

        _ ->
          false
      end)
  end

  defp effect_option(entry, type, option) do
    with %{} = action <-
           Enum.find(
             entry["eligible_effects"] || AuthorActionInput.content_actions(entry),
             &(&1["action_type"] == type and is_nil(&1["discussion_reason"]) and
                 &1["enabled"] != false)
           ) do
      name = entry["title"] || get_in(entry, ["payload", "chapter_title"]) || "原稿"
      version = if entry["draft_number"], do: " · 第#{entry["draft_number"]}稿", else: ""

      label =
        case {type, entry["artifact_type"], entry["payload"]} do
          {"accept", "prose_fragment", %{"mode" => "replace_scope", "chapter_title" => title}} ->
            "替换《#{title}》的整章正文"

          {"accept", "prose_fragment", %{"mode" => "append", "chapter_title" => title}} ->
            "追加到《#{title}》末尾"

          {"accept", _, _} ->
            "确认写入「#{name}」"

          _ ->
            "舍弃「#{name}」"
        end

      option
      |> Map.put("label", label <> version)
      |> Map.put("candidate_effect", action)
    else
      _ -> nil
    end
  end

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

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
      match?({:ok, _}, SessionHistory.supplied_author_source(request, ref))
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

      not QuestionInput.valid_delivery?(args["delivery"]) ->
        {:error, :question_delivery_required, QuestionInput.delivery_help()}

      not current_goal?(context[:actual_request]) ->
        {:error, :question_goal_required, "本次未提供可提问的作者委托。"}

      not QuestionInput.allowed?(args, context.actual_request) ->
        {:error, :invalid_question_input, "请核对本次提问参数。普通讨论省略 material_refs，选稿只传列出的待定稿件，不能用章节引用。"}

      not QuestionInput.valid_wait?(args) ->
        {:error, :invalid_wait_mode,
         "用 register 只登记并省略 after_answer，或用 ask_and_wait 立即等待并填 after_answer 为 continue 或 finish。"}

      args["after_answer"] != nil and
          (context[:wait_requested] || Map.get(context, :new_question_count, 1) != 1) ->
        {:error, :question_group_required, "多题请逐条用 register 登记，省略 after_answer。收到各题回执后再指定等待范围。"}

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
            preview_only: QuestionInput.preview?(args),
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
             not QuestionInput.preview?(args) and
             context[:preview_only] != true and args["mode"] == "ask_and_wait" and
             args["after_answer"] in ["continue", "finish"] and args["replies"] in [nil, []],
         true <- mode == "each" or length(refs) >= 2,
         true <-
           is_nil(link["later_ref"]) or
             (link["material_refs"] == refs and (mode == "choose_one" or length(refs) == 1)),
         entries <- delivery_entries(context),
         true <-
           Enum.all?(refs, fn ref ->
             case entries[ref] do
               %{"character_confirmation" => _} ->
                 false

               %{} = entry ->
                 link["material_refs"] == refs or
                   supplied_candidate?(context.actual_request, ref, entry)

               _ ->
                 false
             end
           end) do
      selected = Enum.map(refs, &entries[&1])
      current = SessionHistory.current_goal_proposals(context.actual_request)

      typed_group? =
        mode == "each" and is_nil(link["later_ref"]) and
          Enum.all?(selected, fn entry ->
            entry["artifact_type"] == "character_seed" and entry["payload"]["mode"] == "create"
          end) and Enum.all?(refs, fn ref -> Enum.any?(current, &(&1.artifact_ref == ref)) end)

      if typed_group? do
        character_questions(args, call_id, link, context)
      else
        case formal_questions(mode, selected, args["question"], call_id) do
          {:ok, questions} ->
            questions = Enum.map(questions, &Map.merge(link, &1))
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
                  "material_refs" => refs,
                  "status" => "open",
                  "summary" =>
                    if(mode == "each",
                      do: "原件已备齐，逐项确认，每项独立生效。",
                      else: "原件可比较，选择的原件才执行；其余不自动舍弃。"
                    )
                }
              }
            }
            |> QuestionWait.attach(args["after_answer"], [])

          _ ->
            material_error()
        end
      end
    else
      _ -> material_error()
    end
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

  defp delivery_entries(context) do
    context.work_id
    |> AdoptionRepository.inbox()
    |> Map.fetch!(:deliveries)
    |> Map.new(&{"artifact:" <> &1["artifact_id"], &1})
  end

  # 完整范围由 Agent 明确指定，不能由等待题数、同名或同回合猜测。
  defp character_questions(args, call_id, link, context) do
    refs = args["material_refs"]
    delivered = SessionHistory.current_goal_proposals(context.actual_request)

    with [_ | _] <- refs,
         true <-
           Enum.uniq(refs) == refs and context.open_questions == [] and
             is_nil(link["later_ref"]) and not QuestionInput.preview?(args) and
             context[:preview_only] != true and args["after_answer"] in ["continue", "finish"] and
             args["replies"] in [nil, []],
         true <- Enum.all?(refs, fn ref -> Enum.any?(delivered, &(&1.artifact_ref == ref)) end),
         {:ok, entries} <-
           AdoptionRepository.character_group(
             context.work_id,
             context.session_id,
             context.turn_id,
             refs
           ) do
      first = QuestionWait.new_ref()

      questions =
        for {entry, index} <- Enum.with_index(entries, 1) do
          ref = if index == 1, do: first, else: QuestionWait.new_ref()

          accept =
            effect_option(entry, "accept", %{"kind" => "choice", "value" => "choice:#{ref}:1"})
            |> Map.put("label", "确认并入档「#{entry["payload"]["name"]}」")

          question = %{
            "question_ref" => ref,
            "source_tool_result_ref" => call_id,
            "confirmation_ref" => first,
            "material_refs" => ["artifact:" <> entry["artifact_id"]],
            "question" => "人物 #{index}/#{length(refs)} · #{entry["payload"]["name"]}（确认即入档）",
            "options" => single_choices(accept, entry, ref)
          }

          if index == 1, do: Map.put(question, "confirmation_order", refs), else: question
        end

      %{
        question: questions,
        artifact: nil,
        observation: %{
          call_id: call_id,
          status: "ok",
          source_refs: Enum.map(questions, &%{ref: &1["question_ref"]}),
          content: %{
            "tool" => @name,
            "question_ref" => first,
            "material_refs" => refs,
            "status" => "open",
            "summary" => "本组人物已备齐，逐人确认，每次确认立即入档。"
          }
        }
      }
      |> QuestionWait.attach(args["after_answer"], [])
    else
      _ ->
        {:error, :question_material_unavailable,
         "未登记确认题，已交付原件不受影响。请引用本次一份或多份实际新人物资料，用 ask_and_wait、confirmation_mode=each，省略 replies。试读用普通问答，互斥选稿用 choose_one，不要重交或要求作者点击原稿采纳。"}
    end
  end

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
  def confirm_delivery(%{artifact: art} = result, mode, {question, ref}) do
    with true <- get_in(art, ["payload", "revision_of", "artifact_ref"]) == ref,
         %{question: %{}} = delivery <- confirm_delivery(result, mode, nil) do
      delivery
      |> Map.put(:resolutions, [
        %{"question_ref" => question, "status" => "closed", "close_reason" => "superseded"}
      ])
      |> put_in([:observation, :content, "superseded_question_ref"], question)
    else
      _ -> {:error, :confirmation_unavailable}
    end
  end

  def confirm_delivery(%{artifact: art} = result, mode, nil) do
    ref = QuestionWait.new_ref()
    material = "artifact:" <> art["artifact_id"]
    entry = art

    with %{} = accept <-
           effect_option(entry, "accept", %{"kind" => "choice", "value" => "choice:#{ref}:1"}) do
      options = single_choices(accept, entry, ref)

      question = %{
        "question_ref" => ref,
        "source_tool_result_ref" => art["source_tool_result_ref"],
        "independent" => true,
        "material_refs" => [material],
        "question" => question_text(options, accept["label"]),
        "options" => options
      }

      # 新人物现有类型化手改和逐项事务同样覆盖一份资料；模型不需要指定分组。
      question =
        if art["artifact_type"] == "character_seed" and art["payload"]["mode"] == "create" do
          Map.merge(question, %{
            "confirmation_ref" => ref,
            "confirmation_order" => [material]
          })
        else
          question
        end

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
      _ -> {:error, :confirmation_unavailable}
    end
  end

  @doc "核定原题答复或当前对话中针对既有稿件的明确决定。"
  def answer_effect_spec do
    %{
      name: "apply_author_answer",
      schema_version: "apply_author_answer/v5",
      description:
        "按本次明确授权采用或舍弃一份已交付原稿，每项即时生效。作者明确要求多份时对每份原件分别调用，逐项核对真实回执，不重做已办项。涉及时序依赖需按顺序办理。已入档人物回改先读 characters 查当前版本，按人物修订处理。作者明确要求把原话登记成作品内容时，register_author_content 生成、内容逐字取自作者输入的 author_verbatim 候选可凭这次明确授权的完整原话直接采用。自由答复只可对应原题已展示的效果。讨论当前稿不属于取舍，按 resolve_author_question 的适用范围处理。无关补充保留原题。普通对话须用 decision_quote 逐字引用本次明确决定，所指须有作者附带的原稿引用、本次实际可见的同会话交付回执，或先读 read_archive 的 pending 核对。不要用最新稿猜指代。作者对原稿的授权不能沿用到后来重交或改写的稿件。带 discussion_reason 的稿件须先讨论，不能直接采用。核对原话全文、对象、版本、效果；有条件、否定、改稿、仅评价或含糊时不要调用。不得再要求点一次确认，不得把模型意见当作者授权。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "author_input_ref" => %{
            "type" => "string",
            "description" => "照抄本次作者原文来源，保留完整的 author_input: 前缀。不得改成消息号或会话日志引用。"
          },
          "decision_quote" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "普通对话必填。逐字保留这次作者输入全文，不能截断条件、否定和所指。"
          },
          "artifact_ref" => %{"type" => "string", "description" => "实际目标稿件的 artifact:ref"},
          "candidate_base_hash" => %{
            "type" => "string",
            "description" =>
              "同稿有手改时，采用必须逐字复制作者所指版本的 candidate_base_hash 或查稿返回的 base_hash。只认可明确决定。"
          },
          "action_type" => %{"enum" => ["accept", "discard"]}
        },
        "required" => ~w(author_input_ref artifact_ref action_type),
        "additionalProperties" => false
      }
    }
  end

  def apply_answer(
        %{"author_input_ref" => ref, "artifact_ref" => "artifact:" <> id, "action_type" => type} =
          args,
        context
      )
      when type in ["accept", "discard"] do
    answers = context[:answer_refs] || []

    with false <- context[:preview_only] == true,
         {:ok, source, row} <- AuthorInput.committed(context, ref),
         run = context.actual_request.run,
         true <-
           AuthorInput.for_goal?(row.content, run, answers, :decision) or
             (row.turn_id == context[:supplement] and row.content["agent_run_id"] == run.run_id) do
      case row.content["submission"] do
        %{
          "kind" => "steer",
          "visible_material_ref" => material,
          "expected_goal_version" => version
        } = submission
        when is_binary(material) ->
          with true <- row.turn_id == context[:supplement] and version == run.goal["version"],
               [%{"question_ref" => q, "material_refs" => [target]} = current | _] <-
                 context.open_questions,
               true <- target == "artifact:" <> id and context.saved_answers == [],
               true <-
                 material == target or
                   (is_binary(current["confirmation_ref"]) and is_nil(submission["material"]) and
                      match?({:ok, _}, supplied_target(nil, args, context.actual_request))),
               true <-
                 is_nil(submission["material"]) or
                   match?(
                     {:ok, _},
                     supplied_target(submission["material"], args, context.actual_request)
                   ),
               true <- source.text == args["decision_quote"] do
            AdoptionRepository.apply_question_answer(
              context.work_id,
              context.session_id,
              row.turn_id,
              id,
              type,
              q,
              args["candidate_base_hash"]
            )
          else
            _ -> {:error, :author_source_required}
          end

        %{"kind" => "answer"} ->
          # 题内自由答复只认原题已展示的效果，逐次核对原题绑定和实际回执。
          if is_nil(context[:supplement]) and row.turn_id in answers do
            AdoptionRepository.apply_question_answer(
              context.work_id,
              context.session_id,
              row.turn_id,
              id,
              type,
              nil,
              args["candidate_base_hash"]
            )
          else
            {:error, :author_source_required}
          end

        %{"kind" => kind} = submission when kind in ["start", "steer"] ->
          with true <-
                 is_nil(context[:supplement]) and answers == [] and
                   Map.get(context, :open_questions, []) == [],
               quote when is_binary(quote) <- args["decision_quote"],
               true <- String.trim(quote) != "" and String.trim(quote) == String.trim(source.text),
               {:ok, origin} <-
                 supplied_target(submission["material"], args, context.actual_request) do
            AdoptionRepository.apply_dialogue_decision(
              context.work_id,
              context.session_id,
              row.turn_id,
              id,
              origin,
              type,
              quote,
              args["candidate_base_hash"]
            )
          else
            _ -> {:error, :author_source_required}
          end
      end
    else
      _ -> {:error, :author_source_required}
    end
  end

  def apply_answer(_, _), do: {:error, :invalid_question_effect}

  # 显式引用限定原件，局部选段和只读查证不授权整稿写入。没有引用时只认同会话实际供给的交付回执或本次查到的目录。

  defp supplied_target(
         %{"candidate_ref" => ref, "source_turn_ref" => turn} = material,
         %{"artifact_ref" => ref},
         _
       ) do
    if is_nil(material["byte_range"]) and material["read_only"] != true, do: {:ok, {turn, nil}}
  end

  defp supplied_target(
         nil,
         %{"artifact_ref" => ref, "author_input_ref" => source},
         request
       ) do
    # 同一会话中已经供给的交付含真实回合和调用身份，不要求作者为重新定位再作一次决定。
    receipt =
      Enum.find(SessionHistory.proposal_receipts(request), fn item ->
        item.artifact_ref == ref and item.source_session_id == request.run.session_id
      end)

    if receipt do
      {:ok, {receipt.source_turn_ref, receipt.source_tool_result_ref}}
    else
      from_pending(request, source, ref)
    end
  end

  defp supplied_target(_, _, _), do: nil

  defp from_pending(request, source, ref) do
    messages =
      RequestIR.supplied_messages(request)
      |> Enum.drop_while(fn message ->
        not match?(%{ref: ^source}, RequestIR.MessageCoverage.author_source(message, request.run))
      end)

    scoped = %{request | messages: messages}

    current =
      Enum.find_value(RequestIR.Observation.usable_observations(scoped), fn
        %{content: %{"tool" => "read_archive", "facet" => "pending", "facts" => facts}} ->
          Enum.find_value(facts, fn
            %{"ref" => ^ref, "data" => %{"source_turn_ref" => turn}} -> {:ok, {turn, nil}}
            _ -> nil
          end)

        _ ->
          nil
      end)

    current || previously_listed(scoped, ref)
  end

  # 首项入档会使整页目录过期。只沿本次输入后实际读过的原件编号定位，
  # 不恢复旧页内容、材料资格或写入权限。
  defp previously_listed(request, ref) do
    reads =
      for %{role: "assistant", provenance: "model", blocks: blocks} <- request.messages,
          %{
            type: "tool_call",
            name: "read_archive",
            arguments: %{"facet" => "pending"},
            call_id: id
          } <- blocks,
          do: id

    if Enum.any?(RequestIR.Observation.visible_observations(request), fn
         %{status: "stale", call_id: id, source_refs: refs} -> id in reads and ref in refs
         _ -> false
       end),
       do: {:ok, :previously_listed}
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
        entries = delivery_entries(context)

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
       "请引用实际交付或读过的本书候选及当前可用效果。先查 pending，试读和重提不授予新的正式写入权。"}

  def supplied_candidate?(request, ref, entry) do
    session = entry["source_session_id"]
    turn = entry["source_turn_ref"]
    call = entry["source_tool_result_ref"]

    Enum.any?(SessionHistory.proposal_receipts(request), fn receipt ->
      receipt.artifact_ref == ref and receipt.source_session_id == session and
        receipt.source_turn_ref == turn and receipt.source_tool_result_ref == call
    end) or
      Enum.any?(RequestIR.Observation.usable_observations(request), fn
        %{content: %{"tool" => "read_archive", "facet" => "pending", "facts" => facts}} ->
          Enum.any?(facts, fn
            %{
              "ref" => ^ref,
              "data" => %{"source_session_id" => ^session, "source_turn_ref" => ^turn}
            } ->
              true

            _ ->
              false
          end)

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
            "正式采用「#{name}」"

          _ ->
            "不采用「#{name}」"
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

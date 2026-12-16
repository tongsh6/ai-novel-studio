defmodule NovelApplication.AuthorQuestionTool do
  @moduledoc """
  模型提出一个创作问题和作者可以直接说出的答复。选项身份由应用分配，
  原稿选择来自绑定的真实版本，模型不提供按钮权限或机器代号。
  """
  alias NovelApplication.{AuthorInput, LaterQuestion, QuestionWait, SessionHistory}
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorActionInput
  alias NovelPersistence.AdoptionRepository
  @name "ask_author"

  def spec do
    %{
      name: @name,
      schema_version: "ask_author/v6",
      description:
        "只问为完成原要求不可缺且作者没有决定或授权代拟的一件事。不要追问已委托的细节、内部交付方式、临时卷名或已经明确的采纳。单题现在就等作者回复时填 after_answer。多题先分别登记，省略 after_answer，收到各题回执后再用 wait_for_author 指定顺序。每次展示一题，答齐后整组提交。写入确认用 material_refs 引用实际读过或交付的原件，选项用 candidate_effect 指明对象和效果。交稿时请确认直接用 propose_prose。补问单份可编辑正文给出 accept 即可，应用提供确认、修改后确认、舍弃和继续讨论；普通创作选择只填回答。重提原事项带已读 later_ref。",
      input_schema: %{
        "type" => "object",
        "properties" => %{
          "delivery" => LaterQuestion.delivery_schema(),
          "after_answer" =>
            Map.update!(
              QuestionWait.after_answer_schema(),
              "description",
              &("仅单题立即等待才填。多题先备齐时每题都省略本字段，收到登记回执后再统一等待。" <> &1)
            ),
          "independent" => %{
            "type" => "boolean",
            "description" => "本组前面的题暂时跳过时，这题仍可独立回答就填 true。依赖前题答案填 false。"
          },
          "later_ref" => %{
            "type" => "string",
            "description" => "有稍后决定时，先读 read_archive 的 later。重提原问题填其 ref，独立新问题填 new。"
          },
          "question" => %{
            "type" => "string",
            "description" => "用一句直接的问句问清 当前委托涉及的具体选择。题干只提问，分析放在各项 effect。重提时交代为什么现在需要选。"
          },
          "material_refs" => %{
            "type" => "array",
            "items" => %{"type" => "string"},
            "uniqueItems" => true,
            "description" => "供作者阅读和决定的实际候选 artifact:ref，须来自本次真实供应的交付回执或 pending 档案观察。引用本身不授权写入。"
          },
          "replies" => replies_schema()
        },
        "required" => ~w(delivery question),
        "additionalProperties" => false
      }
    }
  end

  # 原始委托由当前请求绑定。普通提问无需模型复制作者原话，也不授予写入权限。
  defp current_goal?(%RequestIR{run: run} = request) do
    ref = get_in(run, [:goal, "source_ref"])

    Enum.any?(request.tools, &(RequestIR.Tools.name(&1) == @name)) and
      match?({:ok, _}, AuthorInput.supplied_source(request, ref))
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

      not LaterQuestion.valid_delivery?(args["delivery"]) ->
        {:error, :question_delivery_required,
         "请按作者原要求声明 delivery。只在对话讨论、试读或比较用 preview，其他用途用 unchanged。"}

      not current_goal?(context[:actual_request]) ->
        {:error, :question_goal_required, "本次未提供可提问的作者委托。"}

      Map.keys(args) -- Map.keys(spec().input_schema["properties"]) != [] ->
        {:error, :invalid_question_input, "仅填写当前提问工具列出的参数。无需摘录原始委托。"}

      Map.has_key?(args, "after_answer") and not QuestionWait.valid_mode?(args["after_answer"]) ->
        {:error, :invalid_wait_mode, "单题立即等待填 continue 或 finish。只登记时省略 after_answer。"}

      args["after_answer"] != nil and
          (context[:wait_requested] || Map.get(context, :new_question_count, 1) != 1) ->
        {:error, :question_group_required, "多题请分别登记，省略 after_answer。收到各题回执后再指定等待范围。"}

      not valid_replies?(replies) ->
        {:error, :invalid_question_replies, "replies 每项用 answer 提供一个能直接回答题干的选项。写法的影响另填 effect。"}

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
            preview_only: LaterQuestion.preview?(args),
            question: question
          }
          |> QuestionWait.attach(args["after_answer"], Map.get(context, :open_questions, []))
        end
    end
  end

  # 一次交稿只有一个真实工具回执。登记、等待和交付由同一会话事务提交。
  def confirm_delivery(%{artifact: art} = result, mode) do
    ref = QuestionWait.new_ref()
    material = "artifact:" <> art["artifact_id"]
    entry = Map.put(art, "available_actions", AuthorActionInput.delivery_actions(art))

    accept = effect_option(entry, "accept", %{"kind" => "choice", "value" => "choice:#{ref}:1"})
    options = single_choices(accept, entry, ref)

    question = %{
      "question_ref" => ref,
      "source_tool_result_ref" => art["source_tool_result_ref"],
      "independent" => true,
      "material_refs" => [material],
      "question" => question_text(options, accept["label"]),
      "options" => options
    }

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
        "summary" => "正文「#{art["title"]}」已交付。确认题已登记，提交后只等本题。尚未写入作品。"
      })
    )
  end

  @doc "核定原题答复或当前对话中针对既有稿件的明确决定。"
  def answer_effect_spec do
    %{
      name: "apply_author_answer",
      schema_version: "apply_author_answer/v2",
      description:
        "仅按作者本次明确要求正式采用或舍弃一份已经交付的候选。自由答复只可对应原题已展示的效果。等答中的主输入是原目标的补充，未明确决定时回应后保留原题。普通对话须用 decision_quote 逐字引用本次明确决定，所指须有作者附带的原稿引用、本次实际可见的同会话交付回执，或先读 read_archive 的 pending 核对。不要用最新稿猜指代。核对原话全文、对象、版本、效果；有条件、否定、改稿、仅评价或含糊时不要调用。不得再要求点一次确认，不得把模型意见当作者授权。",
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
          "action_type" => %{"enum" => ["accept", "discard"]}
        },
        "required" => ~w(author_input_ref artifact_ref action_type),
        "additionalProperties" => false
      }
    }
  end

  # 同一轮中，同一条普通原话不能同时授权不同稿件或相反效果。先整批检查，避免按工具顺序抢先写入。
  def conflicting_inputs(calls) do
    calls
    |> Enum.filter(&(&1.name == "apply_author_answer" and is_map(&1.arguments)))
    |> Enum.group_by(
      & &1.arguments["author_input_ref"],
      &Map.take(&1.arguments, ~w(artifact_ref action_type))
    )
    |> Enum.flat_map(fn {source, effects} ->
      if length(Enum.uniq(effects)) > 1, do: [source], else: []
    end)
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
               [%{"question_ref" => q, "material_refs" => [^material]}] <- context.open_questions,
               true <- material == "artifact:" <> id and context.saved_answers == [],
               true <-
                 is_nil(submission["material"]) or
                   match?(
                     {:ok, _},
                     supplied_target(submission["material"], args, context.actual_request)
                   ),
               false <- ref in context.conflicting_inputs,
               true <- source.text == args["decision_quote"] do
            AdoptionRepository.apply_question_answer(
              context.work_id,
              context.session_id,
              row.turn_id,
              id,
              type,
              q
            )
          else
            _ -> {:error, :author_source_required}
          end

        %{"kind" => "answer"} ->
          if is_nil(context[:supplement]) and row.turn_id in answers do
            AdoptionRepository.apply_question_answer(
              context.work_id,
              context.session_id,
              row.turn_id,
              id,
              type
            )
          else
            {:error, :author_source_required}
          end

        %{"kind" => kind} = submission when kind in ["start", "steer"] ->
          with true <-
                 is_nil(context[:supplement]) and answers == [] and
                   Map.get(context, :open_questions, []) == [],
               false <- ref in Map.get(context, :conflicting_inputs, []),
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
              quote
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
         %{"artifact_ref" => ref, "action_type" => type, "author_input_ref" => source},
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
      from_pending(request, source, ref, type)
    end
  end

  defp supplied_target(_, _, _), do: nil

  defp from_pending(request, source, ref, type) do
    messages =
      RequestIR.supplied_messages(request)
      |> Enum.drop_while(fn message ->
        not match?(%{ref: ^source}, RequestIR.MessageCoverage.author_source(message, request.run))
      end)

    Enum.find_value(RequestIR.Observation.usable_observations(%{request | messages: messages}), fn
      %{content: %{"tool" => "read_archive", "facet" => "pending", "facts" => facts}} ->
        Enum.find_value(facts, fn
          %{"ref" => ^ref, "data" => %{"source_turn_ref" => turn, "available_actions" => actions}} ->
            if %{"action_type" => type} in actions, do: {:ok, {turn, nil}}

          _ ->
            nil
        end)

      _ ->
        nil
    end)
  end

  def replies_schema do
    %{
      "type" => "array",
      "description" => "每个 answer 单独拿出来都要直接回答题干。遵守作者要求的选项数，没有合适选项或重提选稿时省略。",
      "items" => %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["answer"],
        "properties" => %{
          "answer" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "作者点选后实际提交的回答。只写题目所问的内容，不用写法的意义或后续动作代替。"
          },
          "effect" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "可选。用一句话解释这种写法的影响，不当作作者答复。"
          },
          "candidate_effect" => %{
            "type" => "object",
            "additionalProperties" => false,
            "required" => ["artifact_ref", "action_type"],
            "properties" => %{
              "artifact_ref" => %{"type" => "string"},
              "action_type" => %{"enum" => ["accept", "discard"]}
            },
            "description" => "可选。仅在作者点选时明确正式采用或舍弃已展示的同一真实候选。不能用于试读、评价或继续改稿；应用核可用动作并生成实际标签。"
          }
        }
      }
    }
  end

  defp valid_replies?(items), do: is_list(items) and Enum.all?(items, &valid_reply?/1)

  defp valid_reply?(%{"answer" => text} = item) do
    present?(text) and (not Map.has_key?(item, "effect") or present?(item["effect"])) and
      (not Map.has_key?(item, "candidate_effect") or valid_effect?(item["candidate_effect"]))
  end

  defp valid_reply?(_), do: false
  defp present?(text), do: is_binary(text) and String.trim(text) != ""

  defp valid_effect?(%{"artifact_ref" => "artifact:" <> id, "action_type" => type} = effect),
    do: id != "" and type in ["accept", "discard"] and map_size(effect) == 2

  defp valid_effect?(_), do: false

  defp bind_options(args, replies, link, context, ref) do
    materials = Map.get(args, "material_refs", link["material_refs"] || [])
    effects = Enum.any?(replies, &Map.has_key?(&1, "candidate_effect"))

    cond do
      not is_list(materials) or not Enum.all?(materials, &present?/1) or
          Enum.uniq(materials) != materials ->
        material_error()

      effects and
          (materials == [] or LaterQuestion.preview?(args) or context[:preview_only] == true or
             (Map.has_key?(link, "later_ref") and not Map.has_key?(link, "material_refs"))) ->
        material_error()

      link["material_refs"] && materials != link["material_refs"] ->
        material_error()

      materials == [] ->
        {:ok, Map.get_lazy(link, "options", fn -> options(replies, ref) end), []}

      true ->
        entries =
          context.work_id
          |> AdoptionRepository.inbox()
          |> Map.fetch!(:pending_adoptions)
          |> Map.new(&{"artifact:" <> &1["artifact_id"], &1})

        if Enum.all?(materials, fn material ->
             case entries[material] do
               nil ->
                 false

               entry ->
                 link["material_refs"] == materials or
                   supplied_candidate?(context.actual_request, material, entry)
             end
           end) do
          if effects do
            bound =
              Enum.zip(replies, options(replies, ref))
              |> Enum.map(fn {reply, option} ->
                bind_effect(reply, option, materials, entries)
              end)

            if Enum.any?(bound, &is_nil/1),
              do: material_error(),
              else: {:ok, writing_choices(bound, materials, entries, link, ref), materials}
          else
            {:ok, Map.get_lazy(link, "options", fn -> options(replies, ref) end), materials}
          end
        else
          material_error()
        end
    end
  end

  # 单稿题的题干与动作取同一份已核定效果，避免问到实际没有的选项。
  defp question_text([%{"label" => label}, %{"value" => "discuss:" <> _} | _], _),
    do: label <> "？"

  defp question_text(_, question), do: String.trim(question)

  # 单份可编辑正文由应用提供固定的交互，执行权限仍来自真实交付。
  defp writing_choices(bound, [key], entries, link, ref) when not is_map_key(link, "later_ref") do
    with %{"artifact_type" => "prose_fragment", "payload" => %{"body" => body}} = entry
         when is_binary(body) <- entries[key],
         "body" <- AuthorActionInput.editable_field(entry),
         %{} = accept <-
           Enum.find(bound, &(get_in(&1, ["candidate_effect", "action_type"]) == "accept")),
         true <-
           Enum.any?(
             entry["available_actions"],
             &(&1["action_type"] == "edit_then_accept" and &1["enabled"] == true and
                 is_nil(&1["discussion_reason"]))
           ) do
      single_choices(accept, entry, ref)
    else
      _ -> bound
    end
  end

  defp writing_choices(bound, _, _, _, _), do: bound

  defp single_choices(accept, entry, ref) do
    discuss = %{"kind" => "choice", "value" => "discuss:" <> ref, "label" => "继续讨论"}
    discard = effect_option(entry, "discard", %{"kind" => "choice", "value" => "choice:#{ref}:3"})
    [accept, discuss] ++ List.wrap(discard)
  end

  defp material_error,
    do:
      {:error, :question_material_unavailable,
       "请引用实际交付或读过的本书候选及当前可用效果。先查 pending，试读和重提不授予新的正式写入权。"}

  defp supplied_candidate?(request, ref, entry) do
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

  defp bind_effect(
         %{"candidate_effect" => %{"artifact_ref" => ref, "action_type" => type}},
         option,
         materials,
         entries
       ) do
    if ref in materials and is_map(entries[ref]), do: effect_option(entries[ref], type, option)
  end

  defp bind_effect(_, option, _, _), do: option

  defp effect_option(entry, type, option) do
    with %{} = action <-
           Enum.find(
             entry["available_actions"],
             &(&1["action_type"] == type and is_nil(&1["discussion_reason"]) and
                 &1["enabled"] != false)
           ) do
      name = entry["title"] || get_in(entry, ["payload", "chapter_title"]) || "原稿"
      version = if entry["draft_number"], do: " · 第#{entry["draft_number"]}稿", else: ""
      label = if type == "accept", do: "正式采用", else: "不采用"

      option
      |> Map.put("label", label <> "「" <> name <> "」" <> version)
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

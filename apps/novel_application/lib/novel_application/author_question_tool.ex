defmodule NovelApplication.AuthorQuestionTool do
  @moduledoc """
  模型提出一个创作问题和作者可以直接说出的答复。选项身份由应用分配，
  原稿选择来自绑定的真实版本，模型不提供按钮权限或机器代号。
  """
  alias NovelApplication.{
    AuthorInput,
    DeliveryConfirmationTool,
    LaterQuestion,
    QuestionInput,
    QuestionWait
  }

  alias NovelCommon.RequestIR
  alias NovelPersistence.AdoptionRepository
  @name "ask_author"

  # 原始委托由当前请求绑定。普通提问无需模型复制作者原话，也不授予写入权限。
  defp current_goal?(%RequestIR{run: run} = request) do
    ref = get_in(run, [:goal, "source_ref"])

    Enum.any?(request.tools, &(RequestIR.Tools.name(&1) == @name)) and
      match?({:ok, _}, AuthorInput.supplied_author_source(request, ref))
  end

  defp current_goal?(_), do: false

  def prepare(%{"mode" => "wait"} = args, call_id, _link, context) do
    if Map.keys(args) -- ~w(mode after_answer question_refs) != [] do
      {:error, :invalid_wait_mode, "等待已备题只填 mode=wait、after_answer 和需要的 question_refs，不重发题干。"}
    else
      QuestionWait.request(Map.delete(args, "mode"), call_id, context)
    end
  end

  def prepare(%{"replace_question_ref" => ref} = args, call_id, _link, context)
      when is_binary(ref) do
    replace_question(args, call_id, context)
  end

  def prepare(args, call_id, link, context) do
    question = args["question"]
    replies = Map.get(args, "replies", [])
    immediate = Map.get(args, "mode") == nil and Map.has_key?(args, "after_answer")

    cond do
      not LaterQuestion.available?(link, Map.get(context, :open_questions, [])) ->
        {:error, :question_already_open, "原问题已经登记，请沿原题接续，不重复发题。"}

      not is_binary(question) or String.trim(question) == "" ->
        {:error, :empty_question, "请先说明当前要决定的一件事。"}

      not current_goal?(context[:actual_request]) ->
        {:error, :question_goal_required, "本次未提供可提问的作者委托。"}

      not QuestionInput.allowed?(args, context.actual_request) ->
        {:error, :invalid_question_input, "请核对本次提问参数。普通讨论可附实际已交付原件；正式确认只传本次提供的原稿引用，不能用章节引用。"}

      not QuestionInput.valid_wait?(args) ->
        {:error, :invalid_wait_mode,
         "单题等答填 question 和 after_answer，不填 mode；只备题填 mode=register 和 question，不填 after_answer。"}

      immediate and Map.get(context, :open_question_refs, []) != [] ->
        {:error, :question_group_required, "本组已有登记待答的题，用 mode=wait 等已备好的题；暂不能另发单题等答。"}

      immediate and (context[:wait_requested] || Map.get(context, :new_question_count, 1) != 1) ->
        {:error, :question_group_required,
         "同批只一题立即等答时填 question 和 after_answer；多道普通讨论题逐条用 register 登记，省略 after_answer。"}

      Map.get(context, :wait_requested, false) and args["mode"] == "register" and
          args["independent"] != true ->
        {:error, :invalid_question_input,
         "正在等作者回答。只可用 mode=register 另备不依赖当前答案的新题，填 independent=true，不抢占原题。"}

      not valid_replies?(replies) ->
        {:error, :invalid_question_replies, "replies 每项用 answer 提供一个能直接回答题干的选项。写法的影响另填 effect。"}

      Map.has_key?(args, "confirmation_mode") ->
        {:error, :invalid_question_input,
         "普通创作题不办理正式确认。需要作者确认已交付原稿时用 request_delivery_confirmation。"}

      true ->
        ordinary_question(args, question, replies, call_id, link, context)
    end
  end

  defp ordinary_question(args, question, replies, call_id, link, context) do
    ref = QuestionWait.new_ref()

    with {:ok, options, materials} <- bind_options(args, replies, link, context, ref) do
      question =
        Map.merge(link, %{
          "question_ref" => ref,
          "source_tool_result_ref" => call_id,
          "independent" => args["independent"] == true,
          "question" => String.trim(question),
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
            "summary" => ordinary_summary(args["after_answer"], link, materials, context)
          }
        },
        artifact: nil,
        question: question
      }
      |> QuestionWait.attach(args["after_answer"], Map.get(context, :open_questions, []))
    end
  end

  defp ordinary_summary(after_answer, link, materials, context) do
    base =
      if after_answer,
        do: "本题已登记，已请求等待作者答复。请勿重复提问。",
        else: "本题已登记，尚未请求等待。请核对本组回执。"

    linked =
      case link["later_ref"] do
        ref when is_binary(ref) ->
          "已关联“#{link["later_statement"] || ref}”。本次提问尚未解决该事项。"

        _ ->
          ""
      end

    attached =
      if materials == [],
        do: "",
        else: "已附#{material_names(materials, context)}供讨论，未采用或舍弃任何一稿。"

    preview =
      if link["preview_only"] == true or context[:preview_only] == true,
        do: "本题只用于当前讨论或试读，不改变原取舍。",
        else: ""

    base <> linked <> attached <> preview
  end

  defp material_names(materials, context) do
    entries = DeliveryConfirmationTool.delivery_entries(context.work_id, materials)

    Enum.map_join(materials, "、", fn ref ->
      case entries[ref] do
        %{"title" => title} when is_binary(title) -> "「#{title}」"
        _ -> ref
      end
    end)
  end

  # 已展示的普通题原位换题：新题沿原顺位、来源、合法附件、答后安排与等待，旧题退出等待。
  defp replace_question(args, call_id, context) do
    old_ref = args["replace_question_ref"]
    question = args["question"]
    replies = Map.get(args, "replies", [])

    cond do
      Map.keys(args) -- ~w(replace_question_ref question replies) != [] ->
        {:error, :invalid_question_input,
         "换题只传 replace_question_ref、完整 question 和需要的完整 replies。普通创作题不能提交正式操作。"}

      not is_binary(question) or String.trim(question) == "" ->
        {:error, :empty_question, "请一次提交完整新题。题干不能为空。"}

      not current_goal?(context[:actual_request]) ->
        {:error, :question_goal_required, "本次未提供可提问的作者委托。"}

      not valid_replies?(replies) ->
        {:error, :invalid_question_replies, "replies 每项用 answer 提供一个能直接回答题干的选项。写法的影响另填 effect。"}

      true ->
        old =
          context
          |> Map.get(:replaceable, [])
          |> Enum.find(&(&1["question_ref"] == old_ref))

        still_open? =
          Enum.any?(Map.get(context, :open_questions, []), &(&1["question_ref"] == old_ref))

        if old == nil or not still_open? do
          {:error, :replacement_failed, "原题当前不可替换。请核实展示、答复和最新补充，不另发重复题。"}
        else
          build_replacement(old, question, replies, call_id, context)
        end
    end
  end

  defp build_replacement(old, text, replies, call_id, context) do
    ref = QuestionWait.new_ref()
    options = options(replies, ref)
    materials = old["material_refs"] || []
    after_answer = old_after_answer(old["question_ref"], context)

    inherited =
      Map.take(
        old,
        ~w(later_ref later_version later_statement later_timing answer_scope preview_only independent)
      )

    question =
      Map.merge(inherited, %{
        "question_ref" => ref,
        "source_tool_result_ref" => call_id,
        "question" => String.trim(text),
        "options" => options
      })

    question =
      if materials == [], do: question, else: Map.put(question, "material_refs", materials)

    result = %{
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: [%{ref: ref}],
        content:
          %{
            "tool" => @name,
            "question_ref" => ref,
            "replaced_question_ref" => old["question_ref"],
            "status" => "open",
            "summary" => "已用#{ref}接替#{old["question_ref"]}的原顺位。其他题及未发内容保留，无需再次请求等待。"
          }
          |> put_optional("after_answer", after_answer)
          |> put_optional("later_ref", old["later_ref"])
          |> put_optional("material_refs", if(materials != [], do: materials))
      },
      artifact: nil,
      question: question,
      resolutions: [
        %{
          "question_ref" => old["question_ref"],
          "status" => "closed",
          "close_reason" => "superseded"
        }
      ],
      replace: %{"replaced_question_ref" => old["question_ref"], "question_ref" => ref}
    }

    prior =
      (Map.get(context, :open_questions, [])
       |> Enum.reject(&(&1["question_ref"] == old["question_ref"]))) ++
        [question]

    QuestionWait.attach(result, after_answer, prior)
  end

  defp old_after_answer(ref, context) do
    case Map.get(context, :waiting) do
      %{"question_refs" => refs, "after_answer" => mode} ->
        if ref in refs and QuestionWait.valid_mode?(mode), do: mode

      _ ->
        nil
    end
  end

  defp put_optional(map, _key, nil), do: map
  defp put_optional(map, key, value), do: Map.put(map, key, value)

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
           DeliveryConfirmationTool.formal_questions(
             "each",
             [qualified],
             art["source_tool_result_ref"]
           ) do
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
            "unavailable_deliveries" => [DeliveryConfirmationTool.unavailable_delivery(qualified)],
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

  defp material_error,
    do:
      {:error, :question_material_unavailable,
       "请引用实际交付或读过的本书候选及当前可用效果。先按真实原件身份用 read_delivery 查阅，试读和重提不授予新的正式写入权。"}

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
        entries = DeliveryConfirmationTool.delivery_entries(context.work_id, materials)

        if Enum.all?(materials, fn material ->
             case entries[material] do
               %{} = entry ->
                 link["material_refs"] == materials or
                   DeliveryConfirmationTool.supplied_candidate?(
                     context.actual_request,
                     material,
                     entry
                   )

               _ ->
                 false
             end
           end), do: {:ok, options(replies, ref), materials}, else: material_error()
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

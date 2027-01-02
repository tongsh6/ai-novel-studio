defmodule NovelApplication.LaterQuestion do
  @moduledoc "把模型判定为本次创作前提的选择绑定到真实读过的未决项。应用不判读剧情。"
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelApplication.WorkArchiveService
  @defer WorkDecision.defer_operation()

  @inquire "inquire"
  def scope_answer(link, true),
    do:
      Map.merge(link, %{
        "answer_scope" => NovelApplication.AuthorInput.goal_only(),
        "preview_only" => true
      })

  def scope_answer(link, _), do: link

  @new "new"
  @read_tools ~w(read_archive read_world_rules read_writing_rules find_characters read_character_profile read_author_decisions read_chapter search_prose session_message_read read_delivery search_deliveries analyze_story_time)
  def inquiry, do: @inquire

  @dialogue_tools ["ask_author", "resolve_author_question" | @read_tools]
  # 等答时的查证只读。讨论中仍可把同一目标内的其他问题逐一问完。
  def allowed(%{inquiry: ref}) when not is_nil(ref), do: @read_tools

  def allowed(%{preview_only: true}), do: @dialogue_tools

  def allowed(state) do
    if waiting_for_choice?(state), do: @dialogue_tools, else: :all
  end

  def waiting_for_choice?(%{open_questions: questions}),
    do: Enum.any?(questions, &Map.has_key?(&1, "later_ref"))

  def waiting_for_choice?(_), do: false

  def tools(state, specs) do
    case allowed(state) do
      :all -> specs
      names -> Enum.filter(specs, &(&1.name in names))
    end
  end

  def permitted_calls(state, calls, confirmation) do
    case allowed(state) do
      @read_tools ->
        @read_tools

      names ->
        cond do
          Enum.any?(calls, &formal_close?(&1, confirmation)) ->
            if Enum.all?(calls, &(&1.name in @read_tools or formal_close?(&1, confirmation))),
              do: ["resolve_author_question" | @read_tools],
              else: @read_tools

          Enum.any?(calls, &discussion_call?/1) ->
            @dialogue_tools

          true ->
            names
        end
    end
  end

  defp discussion_call?(%{name: "ask_author", arguments: args}) when is_map(args),
    do: is_binary(args["later_ref"]) and args["later_ref"] != @new

  defp discussion_call?(_), do: false

  # 结束正式确认与下一委托的真实供给分开：不能借同一请求扩大写入权限。
  defp formal_close?(
         %{name: "resolve_author_question", arguments: %{"resolutions" => items}},
         confirmation
       )
       when is_list(items) do
    Enum.any?(items, fn item ->
      ref = item["question_ref"]

      item["outcome"] == "discuss_only" or
        (item["outcome"] == "withdraw_confirmation" and match?({^ref, _}, confirmation))
    end)
  end

  defp formal_close?(_, _), do: false

  def scope(work, question) do
    RequestIR.Scope.question_progress(work, %{
      "inquiry_about" => question["question"],
      "effect" => "作者在回答前要求先查证，尚未作决定。请只回应这次查证，不续写、不登记，答复后应用会继续等待原问题。"
    })
  end

  # 回答后的当前目标来自作者最初的请求，不能把中间的只读查证误作新的写作目标。
  def continuation(%{"later_ref" => ref} = question, action, state) do
    effect =
      cond do
        state.preview_only || question["answer_scope"] ->
          "本题仅用于本次试读，不改变原取舍。"

        action["response_kind"] == "choice" ->
          "这项明确选择已生效，按原要求继续。"

        true ->
          "本题收到自由答复。明确说定的部分用 record_author_decisions 和对应 later_ref 登记。保留条件和否定。只试写或只改这一稿时继续原委托。"
      end

    progress = %{
      "continue_author_request" => state.goal_source_ref,
      "reply_to" => question["question_ref"],
      "later_ref" => ref,
      "later_statement" => question["later_statement"],
      "answer_source" => "author_input:" <> action["submission_id"],
      "effect" => effect
    }

    progress =
      case question["later_timing"] do
        timing when is_binary(timing) -> Map.put(progress, "later_timing", timing)
        _ -> progress
      end

    [RequestIR.Scope.question_progress(state.work_id, progress)]
  end

  def continuation(
        %{"question_ref" => ref, "question" => question},
        %{"response_kind" => kind, "submission_id" => turn},
        %{waiting: %{"after_answer" => mode}} = state
      )
      when kind != @defer and (mode == "continue" or kind == "free_text") do
    [
      RequestIR.Scope.question_progress(state.work_id, %{
        "continue_author_request" => state.goal_source_ref,
        "reply_to" => ref,
        "question" => question,
        "answer_source" => "author_input:" <> turn,
        "effect" =>
          if(state.preview_only,
            do: "本题只用于本次讨论或试读，不能交稿或登记。若作者要求记下，说明答复只在当前会话中，未写入作品取舍。",
            else:
              "结合原题和实际答复处理原委托。已明确的新取舍按当前权限用 record_author_decisions 选择答复原话，保留否定和条件。按实际回执说明哪些已生效。"
          )
      })
    ]
  end

  def continuation(_, _, _), do: []

  # 提问时原问题和新问题由模型辨认。应用只验证目录是否真的可用，不能按字样推断同一件事。
  def link(%{"later_ref" => @new}, %{work_id: work} = context) do
    if WorkArchiveService.later_entries(work) == [] or
         read_current?(work, context[:actual_request]),
       do: {:ok, %{}},
       else: :unavailable
  end

  def link(%{"later_ref" => ref}, %{
        work_id: work,
        actual_request: %RequestIR{run: %{work_id: work}} = request
      })
      when is_binary(ref) do
    with %{"revision_ref" => version} = item <-
           Enum.find(WorkArchiveService.later_entries(work), &(&1["ref"] == ref)),
         true <- supplied?(request, item) do
      binding = %{"later_ref" => ref, "later_version" => version}

      timing =
        case item["data"]["timing"] do
          text when is_binary(text) -> %{"later_timing" => text}
          _ -> %{}
        end

      {:ok,
       binding
       |> Map.put("later_statement", item["data"]["statement"])
       |> Map.merge(timing)
       |> Map.merge(Map.take(item["data"], ["material_refs"]))}
    else
      _ -> :unavailable
    end
  end

  def link(%{"later_ref" => _}, _), do: :unavailable

  def link(_, %{work_id: work}) do
    if WorkArchiveService.later_entries(work) != [], do: :missing_origin, else: {:ok, %{}}
  end

  defp read_current?(work, %RequestIR{run: %{work_id: work}} = request),
    do: NovelApplication.AuthorDecisionRead.complete_later?(work, request)

  defp read_current?(_, _), do: false

  defp supplied?(request, entry),
    do:
      Enum.any?(
        RequestIR.Observation.usable_observations(request),
        &NovelApplication.AuthorDecisionRead.supplies_later?(&1, entry)
      )

  # 已经提交到本组的同一原项不能重复出现。
  def available?(%{"later_ref" => ref}, questions),
    do: not Enum.any?(questions, &(&1["later_ref"] == ref))

  def available?(_, _), do: true

  def actions(%{"later_ref" => _}, options, reply), do: options ++ [reply, extra(reply, @inquire)]

  def actions(_, options, reply),
    do: options ++ [reply, Map.put(extra(reply, @defer), "label", "稍后决定")]

  defp extra(reply, kind) do
    key = kind <> ":" <> reply["question_ref"]

    %{
      reply
      | "action_id" => key,
        "idempotency_key" => key,
        "label_key" => "author_question." <> kind,
        "response_kind" => kind
    }
  end
end

defmodule NovelApplication.LaterQuestion do
  @moduledoc "把模型判定为本次创作前提的选择绑定到真实读过的未决项。应用不判读剧情。"
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelApplication.WorkArchiveService
  @facet WorkDecision.later_facet()
  @defer WorkDecision.defer_operation()
  @preview "preview"
  @limits [@preview, "unchanged"]
  @inquire "inquire"
  def scope_answer(link, true),
    do:
      Map.merge(link, %{
        "answer_scope" => NovelApplication.AuthorInput.goal_only(),
        "preview_only" => true
      })

  def scope_answer(link, _), do: link

  @doc "模型可把当前目标收窄到试读，不能替作者开启新的写入权限。"
  def delivery_schema do
    %{
      "type" => "string",
      "enum" => @limits,
      "description" =>
        "按作者原目标选择。只有纯讨论、当场试读或比较用 preview，后续只查阅和问答。交付未定稿给作者阅读仍用 unchanged。作者还要求形成候选或登记取舍才用 unchanged，维持原权限。"
    }
  end

  def valid_delivery?(delivery), do: delivery in @limits

  def preview?(%{"delivery" => @preview}), do: true
  def preview?(_), do: false

  @new "new"
  @read_tools ~w(read_archive read_chapter search_prose session_message_read read_prose_candidate analyze_story_time)
  def inquiry, do: @inquire

  @dialogue_tools ["ask_author", "wait_for_author" | @read_tools]
  # 等答时的查证只读。讨论中仍可把同一目标内的其他问题逐一问完。
  def allowed(%{inquiry: ref}) when not is_nil(ref), do: @read_tools
  def allowed(%{discussion_scope: :complete}), do: @read_tools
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

  def permitted_calls(state, calls) do
    case allowed(state) do
      :all -> if Enum.any?(calls, &discussion_call?/1), do: @dialogue_tools, else: :all
      names -> names
    end
  end

  defp discussion_call?(%{name: "ask_author", arguments: args}) when is_map(args),
    do: (is_binary(args["later_ref"]) and args["later_ref"] != @new) or preview?(args)

  defp discussion_call?(_), do: false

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
          "本题收到自由答复。结合整组原话理解，明确说定的部分可用 identify_author_decisions 的 adjust 和对应 later_ref 登记。保留条件和否定，试写或写法要求不登记。"
      end

    [
      RequestIR.Scope.question_progress(state.work_id, %{
        "continue_author_request" => state.goal_source_ref,
        "reply_to" => question["question_ref"],
        "later_ref" => ref,
        "later_statement" => question["later_statement"],
        "answer_source" => "author_input:" <> action["submission_id"],
        "effect" => effect
      })
    ]
  end

  def continuation(
        %{"question_ref" => ref},
        %{"response_kind" => kind},
        %{waiting: %{"after_answer" => mode}} = state
      )
      when kind != @defer and mode != "finish" do
    [
      RequestIR.Scope.question_progress(state.work_id, %{
        "continue_author_request" => state.goal_source_ref,
        "reply_to" => ref,
        "follow_up_quote" => state.waiting["follow_up_quote"],
        "effect" =>
          cond do
            mode == "ask_next" -> "核对刚才的答复后，只问 follow_up_quote 里仍需选择的内容，已回答或不成立的略过。"
            not state.preview_only -> "只继续作者原先要求的工作。回答说明这道题的选择，不能由此推出新增任务。"
            true -> "本组回答只供本次讨论。仅交付 follow_up_quote 中作者要求的回应，不再新增问题。"
          end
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

      {:ok,
       Map.merge(binding, %{"later_statement" => item["data"]["statement"]})
       |> Map.merge(Map.take(item["data"], ["material_refs"]))}
    else
      _ -> :unavailable
    end
  end

  def link(%{"later_ref" => _}, _), do: :unavailable

  def link(_, %{work_id: work}) do
    if WorkArchiveService.later_entries(work) != [], do: :missing_origin, else: {:ok, %{}}
  end

  defp read_current?(work, %RequestIR{run: %{work_id: work}} = request) do
    {:ok, version} = NovelApplication.WorkArchiveService.source_version(work, @facet)

    Enum.any?(RequestIR.Observation.usable_observations(request), fn
      %{content: %{"tool" => "read_archive", "facet" => @facet}} = obs ->
        RequestIR.Observation.source_version(obs) == version

      _ ->
        false
    end)
  end

  defp read_current?(_, _), do: false

  defp supplied?(request, entry) do
    Enum.any?(RequestIR.Observation.usable_observations(request), fn
      %{content: %{"tool" => "read_archive", "facet" => @facet, "facts" => facts}} ->
        entry in facts

      _ ->
        false
    end)
  end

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

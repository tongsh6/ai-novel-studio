defmodule NovelApplication.LaterQuestion do
  @moduledoc "把模型判定为本次创作前提的选择绑定到真实读过的未决项。应用不判读剧情。"
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelApplication.WorkArchiveService
  @review_prefix NovelDomain.DraftReview.prefix()
  @facet WorkDecision.later_facet()
  @defer WorkDecision.defer_operation()
  @preview "preview"
  @draft "draft"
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
        "按作者原目标选择。只讨论、试读或比较用 preview，后续只查阅和问答，不交稿或登记。作者还要求形成候选或登记取舍才用 unchanged，维持原权限。"
    }
  end

  def valid_delivery?(delivery), do: delivery in @limits

  def preview?(%{"delivery" => @preview}), do: true
  def preview?(_), do: false

  @new "new"
  @read_tools ~w(read_archive read_chapter search_prose session_message_read read_prose_candidate analyze_story_time)
  def inquiry, do: @inquire

  def read_tools, do: @read_tools

  def contextualize(result, questions) do
    case Enum.find(questions, &(&1["later_ref"] && &1["answer_scope"])) do
      nil -> result
      question -> put_in(result, ["assistant_message", "review_ref"], question["later_ref"])
    end
  end

  @dialogue_tools ["ask_author", "wait_for_author" | @read_tools]
  # 等答时的查证只读。讨论中仍可把同一目标内的其他问题逐一问完。
  def allowed(%{inquiry: ref}) when not is_nil(ref), do: @read_tools
  def allowed(%{discussion_scope: :complete}), do: @read_tools
  def allowed(%{preview_only: true}), do: @dialogue_tools
  def allowed(_), do: :all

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
    do: Map.has_key?(args, "later_ref") or preview?(args)

  defp discussion_call?(_), do: false

  def scope(work, question) do
    RequestIR.question_progress(work, %{
      "inquiry_about" => question["question"],
      "effect" => "作者在回答前要求先查证，尚未作决定。请只回应这次查证，不续写、不登记，答复后应用会继续等待原问题。"
    })
  end

  # 回答后的当前目标来自作者最初的请求，不能把中间的只读查证误作新的写作目标。
  def continuation(%{"later_ref" => @review_prefix <> _ = ref}, action, %{
        work_id: work,
        goal_source_ref: source_ref
      }) do
    [
      RequestIR.question_progress(work, %{
        "continue_author_request" => source_ref,
        "draft_review" => ref,
        "selected_draft" => action["candidate_ref"],
        "delivery" => action["delivery"],
        "effect" =>
          if(preview?(action),
            do: "按这次答复继续原请求，只在对话试读或讨论。未授权定稿或登记长期取舍。",
            else: "按这次答复继续原请求，交稿仍需作者审阅。原稿保留，未授权定稿或登记长期取舍。"
          )
      })
    ]
  end

  def continuation(%{"later_ref" => _} = question, _action, %{
        work_id: work,
        goal_source_ref: source_ref
      }) do
    [
      RequestIR.question_progress(work, %{
        "continue_author_request" => source_ref,
        "effect" =>
          if(question["answer_scope"],
            do: "这次答复只指导当前试读，不登记为本书取舍。先核其余前提，再继续原请求。",
            else: "这项答复已生效，临时查证已结束。结合答复重新核对其余前提，再按原作者要求继续。"
          )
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
      RequestIR.question_progress(state.work_id, %{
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

  # 给作者显示的稿号与回传的真实引用同源。模型可解释不同写法，不决定有哪些稿件可选。
  defp options(drafts) do
    Enum.map(drafts, fn draft ->
      number = draft["draft_number"]
      label = "第#{number}稿"
      %{"value" => draft["ref"], "label" => label, "kind" => "choice"}
    end)
  end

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

      case ref do
        @review_prefix <> _ ->
          {:ok,
           Map.merge(binding, %{
             "answer_scope" => NovelApplication.AuthorInput.goal_only(),
             "options" => options(item["data"]["drafts"])
           })}

        _ ->
          {:ok, Map.put(binding, "later_statement", item["data"]["statement"])}
      end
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

    Enum.any?(RequestIR.usable_observations(request), fn
      %{content: %{"tool" => "read_archive", "facet" => @facet}} = obs ->
        RequestIR.Observation.source_version(obs) == version

      _ ->
        false
    end)
  end

  defp read_current?(_, _), do: false

  defp supplied?(request, entry) do
    Enum.any?(RequestIR.usable_observations(request), fn
      %{content: %{"tool" => "read_archive", "facet" => @facet, "facts" => facts}} ->
        entry in facts

      %{content: %{"tool" => "read_archive", "facet" => "pending", "facts" => facts}} ->
        Enum.any?(facts, &(get_in(&1, ["data", "review"]) == entry))

      _ ->
        false
    end)
  end

  @none "none"
  @doc "只有多个可处理的未决项同时存在时，才要求模型判断本题能否先跳过。"
  def order_spec(%{name: "ask_author", input_schema: schema} = spec, [_, _ | _] = refs) do
    field = %{
      "type" => "string",
      "enum" => [@none | refs],
      "description" => "若作者跳过本题，还有哪一件不依赖本题答案、当前就需要决定的事？填另一项的 later_ref。其余都依赖本题或无关时才填 none。"
    }

    schema =
      schema
      |> put_in(["properties", "next_if_skipped"], field)
      |> Map.update!("required", &["next_if_skipped" | &1])

    %{spec | input_schema: schema}
  end

  def order_spec(spec, _), do: spec

  def with_next(%{"later_ref" => ref} = link, args, context, [_, _ | _] = refs) do
    next = args["next_if_skipped"]

    cond do
      next == @none ->
        {:ok, link}

      next != ref and next in refs ->
        {version, :pending} = context.decision_checks[next]

        case link(%{"later_ref" => next}, context) do
          {:ok, %{"later_version" => ^version}} ->
            {:ok, Map.merge(link, %{"next_if_skipped" => next, "next_version" => version})}

          _ ->
            :unavailable
        end

      true ->
        :order_required
    end
  end

  def with_next(link, _, _, _), do: {:ok, link}

  def wait(questions, requested) do
    case for(%{"later_ref" => _, "question_ref" => ref} <- questions, do: ref) do
      [] ->
        requested

      required ->
        %{
          "question_refs" =>
            Enum.uniq(required ++ List.wrap(requested && requested["question_refs"])),
          "after_answer" => "resume"
        }
    end
  end

  # 用途是作者可见、确切提交的动作。只试读时不把生成权限交给模型。
  def actions(%{"later_ref" => @review_prefix <> _} = question, options, reply) do
    purposes = if question["preview_only"], do: [@preview], else: [@preview, @draft]

    choices =
      for purpose <- purposes, action <- options ++ [reply] do
        id =
          if purpose == @draft,
            do: @draft <> ":" <> action["action_id"],
            else: action["action_id"]

        action =
          Map.merge(action, %{"delivery" => purpose, "action_id" => id, "idempotency_key" => id})

        case action["label"] do
          nil ->
            action

          version ->
            Map.put(
              action,
              "label",
              "按" <> version <> if(purpose == @preview, do: "试读", else: "继续写")
            )
        end
      end

    choices ++ [extra(reply, @inquire)]
  end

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

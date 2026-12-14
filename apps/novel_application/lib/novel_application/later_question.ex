defmodule NovelApplication.LaterQuestion do
  @moduledoc "把模型判定为本次创作前提的选择绑定到真实读过的未决项。应用不判读剧情。"
  alias NovelCommon.RequestIR
  alias NovelDomain.WorkDecision
  alias NovelPersistence.WorkDecisionRepo
  @facet WorkDecision.later_facet()
  @defer WorkDecision.defer_operation()
  @inquire "inquire"
  @new "new"
  @read_tools ~w(read_archive read_chapter search_prose session_message_read read_prose_candidate analyze_story_time)
  def inquiry, do: @inquire

  def tools(specs, nil), do: specs
  def tools(specs, _ref), do: Enum.filter(specs, &(&1.name in @read_tools))

  def permitted_calls(calls, inquiry) do
    cond do
      inquiry ->
        @read_tools

      Enum.any?(calls, &match?(%{name: "ask_author", arguments: %{"later_ref" => _}}, &1)) ->
        ["ask_author", "wait_for_author" | @read_tools]

      true ->
        :all
    end
  end

  def scope(work, question) do
    RequestIR.message(:scope_update, :application, [
      RequestIR.scope_block(%{
        "work_id" => work,
        "context" => %{
          "inquiry_about" => question["question"],
          "effect" => "作者在回答前要求先查证，尚未作决定。请只回应这次查证，不续写、不登记，答复后应用会继续等待原问题。"
        }
      })
    ])
  end

  # 回答后的当前目标来自作者最初的请求，不能把中间的只读查证误作新的写作目标。
  def continuation(%{"later_ref" => _}, %{work_id: work, goal_source_ref: source_ref}) do
    [
      RequestIR.message(:scope_update, :application, [
        RequestIR.scope_block(%{
          "work_id" => work,
          "context" => %{
            "continue_author_request" => source_ref,
            "effect" => "刚才的答复已解决这项前提，临时查证已结束。按这次答复继续原作者请求，保持作者指定的交付方式和范围。只有确实无法继续的新分歧才需再问。"
          }
        })
      ])
    ]
  end

  def continuation(_, _), do: []

  # 提问时原问题和新问题由模型辨认。应用只验证目录是否真的可用，不能按字样推断同一件事。
  def link(%{"later_ref" => @new}, %{work_id: work} = context) do
    if WorkDecisionRepo.later_count(work) == 0 or read_current?(work, context[:actual_request]),
      do: {:ok, %{}},
      else: :unavailable
  end

  def link(%{"later_ref" => ref}, %{
        work_id: work,
        actual_request: %RequestIR{run: %{work_id: work}} = request
      })
      when is_binary(ref) do
    with %WorkDecision{version: version} = item <- WorkDecisionRepo.deferred(work, ref),
         true <- supplied?(request, WorkDecision.later_entry(item)) do
      {:ok, %{"later_ref" => ref, "later_version" => version}}
    else
      _ -> :unavailable
    end
  end

  def link(%{"later_ref" => _}, _), do: :unavailable

  def link(_, %{work_id: work}) do
    if WorkDecisionRepo.later_count(work) > 0, do: :missing_origin, else: {:ok, %{}}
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

      _ ->
        false
    end)
  end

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

  def actions(%{"later_ref" => _}, reply), do: [extra(reply, @inquire)]
  def actions(_, reply), do: [Map.put(extra(reply, @defer), "label", "稍后决定")]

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

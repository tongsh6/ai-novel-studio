defmodule NovelApplication.DraftDiscussion do
  @moduledoc "将作者本次审稿的底稿和选区绑定到真实交付。原文由模型按需读取，未发手改不进入请求。"
  alias NovelPersistence.AdoptionRepository
  alias NovelCommon.RequestIR
  alias NovelDomain.{AuthorSelection, ProseCandidate}
  @kind "draft_review"
  @consult "consult"
  @revise "revise"
  @unavailable {:error, :candidate_revision_unavailable}

  def submission(nil), do: %{"kind" => "start"}
  def submission(value), do: %{"kind" => @kind, "review" => value}

  def revision_submission?(%{"kind" => @kind, "review" => %{"purpose" => @revise}}), do: true
  def revision_submission?(_), do: false

  def bind(_, %{"kind" => kind}) when kind in ["start", "steer"], do: {:ok, nil}
  def bind(_, %{"kind" => "adoption_reconsideration"}), do: {:ok, nil}

  def bind(work, %{
        "review" =>
          %{
            "candidate_ref" => "artifact:" <> id = ref,
            "purpose" => purpose,
            "source_turn_ref" => turn
          } = request
      })
      when purpose in [@consult, @revise] do
    with {:ok, %{"source_turn_ref" => ^turn, "payload" => payload}} <-
           AdoptionRepository.pending_prose_candidate(work, id),
         {:ok, body} <- ProseCandidate.revision_body(payload),
         {:ok, selection} <- selection(body, request["byte_range"]) do
      {:ok,
       %{
         "candidate_ref" => ref,
         "purpose" => purpose,
         "source_turn_ref" => turn,
         "selection" => selection,
         "version" => ProseCandidate.body_hash(body)
       }}
    else
      _ -> @unavailable
    end
  end

  def bind(_, _), do: @unavailable

  defp selection(_, nil), do: {:ok, nil}

  defp selection(body, range) do
    with {:ok, _, span} <- AuthorSelection.excerpt(body, %{"byte_range" => range}),
         do: {:ok, Map.drop(span, ["path"])}
  end

  def scope(_, nil), do: []

  def scope(work, review) do
    [
      RequestIR.message(:scope_update, :application, [
        RequestIR.scope_block(%{
          "work_id" => work,
          "context" => %{"draft_review" => review, "effect" => effect(review)}
        })
      ])
    ]
  end

  defp effect(%{"purpose" => @consult}),
    do: "只查证、讨论或按要求在对话中试读。按 candidate_ref 用 read_prose_candidate 查这份未定稿，不交付新稿。"

  defp effect(review) do
    "按 candidate_ref 用 read_prose_candidate 读取作者选定的底稿。选这份稿不表示恢复当时的取舍。结合当前有效取舍和本次要求修订，保留其他版本。" <>
      revision_scope(review["selection"])
  end

  defp revision_scope(nil),
    do:
      "用 propose_prose 修订这份候选，局部用 revise_candidate_segments。交付不自动启动审稿流程；确需作者裁决才能推进时用统一问答展示实际材料，不重复确认。"

  defp revision_scope(_selection),
    do:
      "selected_text 标出选中的原字。只用 replace_selection 提交选段新文字。能完成选段就先改，若发现选段外有牵连，在回复里指出原句，不为扩大范围暂停改稿。"

  def consulting?(%{"purpose" => @consult}), do: true
  def consulting?(_), do: false

  def check_base(nil, _), do: :ok

  def check_base(%{"purpose" => @revise, "candidate_ref" => ref}, %{
        "candidate_ref" => ref,
        "mode" => mode
      })
      when mode in ["revise_candidate_segments", "replace_candidate"], do: :ok

  def check_base(_, _), do: {:error, :wrong_review_base}

  def annotate(observation, %{"selection" => range, "candidate_ref" => ref}, %{
        "artifact_id" => id,
        "payload" => payload
      })
      when is_map(range) and ref == "artifact:" <> id do
    %{marked: marked} = NovelDomain.ProseRevision.selection(payload["body"], range)

    update_in(observation, [:content, "segments"], fn parts ->
      Enum.map(parts, fn part ->
        case marked[part["ref"]] do
          nil -> part
          text -> Map.put(part, "selected_text", text)
        end
      end)
    end)
  end

  def annotate(observation, _, _), do: observation
end

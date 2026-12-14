defmodule NovelApplication.DraftDiscussion do
  @moduledoc "将作者本次审稿的底稿和选区绑定到真实交付。原文由模型按需读取，未发手改不进入请求。"
  alias NovelPersistence.AdoptionRepository
  alias NovelCommon.RequestIR
  alias NovelDomain.{AuthorSelection, ProseCandidate}
  @consult "consult"
  @revise "revise"
  @unavailable {:error, :candidate_revision_unavailable}

  def submission(nil), do: %{"kind" => "start"}
  def submission(value), do: %{"kind" => "draft_review", "review" => value}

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

  defp effect(%{"selection" => selection}) when is_map(selection),
    do:
      "作者已划定改写范围。用 read_prose_candidate 读取底稿，selected_text 标出选区在各段的原字。按要求修改时只用 replace_selection 交付选段的新文字，其他内容由应用原样保留。"

  defp effect(_),
    do:
      "这是作者选定的未定稿底稿。按 candidate_ref 用 read_prose_candidate 查原稿。若要求修改，用 propose_prose 修订这份候选，局部用 revise_candidate_segments。保留其他版本，作者在问答区直接审阅，无须另问是否采纳。"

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

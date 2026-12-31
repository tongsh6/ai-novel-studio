defmodule NovelApplication.DraftDiscussion do
  @moduledoc "将会话输入附带的正文、选段和整卷规划手改与真实交付绑定。阅读位置和未发送内容留在桌面端。"
  alias NovelPersistence.AdoptionRepository
  alias NovelCommon.RequestIR
  alias NovelDomain.{AuthorSelection, CandidateVersion, ProseCandidate}
  @unavailable {:error, :candidate_revision_unavailable}

  def submission(material, kind \\ "start")
  def submission(nil, kind), do: %{"kind" => kind}
  def submission(value, kind), do: %{"kind" => kind, "material" => value}

  def bind(%{work_id: work, session_id: session, turn_id: turn, submission: submission}),
    do: bind(work, session, turn, submission)

  defp bind(work, session, input, %{
         "kind" => kind,
         "material" =>
           %{
             "candidate_ref" => "artifact:" <> id,
             "source_turn_ref" => turn,
             "volume_plan" => edit
           } = request
       })
       when kind in ["start", "steer"] and map_size(request) == 3 do
    with {:ok, %{"source_turn_ref" => ^turn, "payload" => payload}} <-
           AdoptionRepository.pending_volume_plan(work, id),
         {:ok, _} <- NovelDomain.OutlineProposal.edit_volume(payload, edit) do
      {:ok, Map.put(request, "version", CandidateVersion.submitted_key(id, session, input))}
    else
      _ -> @unavailable
    end
  end

  defp bind(work, session, input, %{
         "kind" => kind,
         "material" =>
           %{"candidate_ref" => "artifact:" <> id = ref, "source_turn_ref" => turn} = request
       })
       when kind in ["start", "steer"] and is_binary(turn) do
    read_only = Map.get(request, "read_only", false)

    with true <- is_boolean(read_only),
         {:ok, %{"source_turn_ref" => ^turn, "payload" => payload}} <-
           AdoptionRepository.pending_prose_candidate(work, id),
         {:ok, original} <- ProseCandidate.revision_body(payload),
         body = Map.get(request, "edited_content", original),
         :ok <- validate_edit(payload, request),
         {:ok, selection} <- selection(body, request["byte_range"]) do
      {:ok,
       %{
         "candidate_ref" => ref,
         "read_only" => read_only,
         "source_turn_ref" => turn,
         "selection" => selection,
         "version" =>
           if(Map.has_key?(request, "edited_content"),
             do: CandidateVersion.submitted_key(id, session, input),
             else: ProseCandidate.body_hash(original)
           )
       }
       |> Map.merge(Map.take(request, ~w(edited_content edited_chapter_title)))}
    else
      _ -> @unavailable
    end
  end

  defp bind(_, _, _, %{"material" => _}), do: @unavailable

  defp bind(_, _, _, %{"kind" => kind}) when kind in ["start", "steer"],
    do: {:ok, nil}

  defp bind(_, _, _, _), do: @unavailable

  defp validate_edit(payload, %{"edited_content" => _} = edit) do
    with {:ok, _} <- ProseCandidate.edit(payload, edit), do: :ok
  end

  defp validate_edit(_, %{"edited_chapter_title" => _}), do: @unavailable
  defp validate_edit(_, _), do: :ok

  defp selection(_, nil), do: {:ok, nil}

  defp selection(body, range) do
    with {:ok, text, span} <- AuthorSelection.excerpt(body, %{"byte_range" => range}) do
      {:ok, span |> Map.delete("path") |> Map.put("selected_text", text)}
    end
  end

  @doc "从已经选定的底稿版本按作者原范围取字。"
  def selected_text(body, %{"start_byte" => first, "end_byte" => last}),
    do: AuthorSelection.excerpt(body, %{"byte_range" => [first, last]})

  def scope(_, nil), do: []

  def scope(work, review) do
    # 选段随消息给出原字。整份手改保留在作者提交里，按同一版本查阅和修订。
    material = if review["selection"], do: Map.delete(review, "edited_content"), else: review

    [
      RequestIR.message(:scope_update, :application, [
        RequestIR.Scope.block(%{
          "work_id" => work,
          "context" => %{"material" => material, "effect" => effect(review)}
        })
      ])
    ]
  end

  defp effect(%{"volume_plan" => _}),
    do: "作者附上这份整卷大纲的手改。引用本身不授权写入。修订时沿这版的引用用 propose_outline 的 volume_plan，仅提交要改的章。"

  defp effect(%{"edited_content" => _} = review) do
    scope = if review["selection"], do: "本次引用手改版的选段。", else: "本次附手改全文。"
    scope <> "version 是这份手改的 candidate_base_hash。" <> effect(Map.delete(review, "edited_content"))
  end

  defp effect(%{"read_only" => true}),
    do: "只查证、讨论或按要求在对话中试读。用 read_delivery 的 artifact_ref 查这份未定稿，不交付新稿。"

  defp effect(review) do
    "作者引用了这份底稿，引用本身不授权采用或修订。按原话判断是在讨论、查证、改稿还是明确要求定稿。需要原文时用 read_delivery。改稿遵循当前有效取舍，保留其他版本。" <>
      revision_scope(review["selection"])
  end

  defp revision_scope(nil),
    do:
      "仅在作者要求修改时用 propose_prose 修订这份原稿，局部用 revise_candidate_segments；只改本稿拟建章名用 retitle_candidate。局改交付前沿真实合并稿复核。确需作者裁决才能推进时用统一问答展示实际材料，不重复确认。"

  defp revision_scope(_selection),
    do:
      "selected_text 标出选中的原字。若要求修改，只用 replace_selection 提交选段新文字；选段不授予整稿采用权。能完成选段就先改，若发现选段外有牵连，在回复里指出原句，不为扩大范围暂停改稿。"

  def consulting?(%{"read_only" => true}), do: true
  def consulting?(_), do: false

  @doc "The bound-version context only; the native read tool separately permits explicit comparison."
  def context_original(
        %{
          material_reference: %{
            "volume_plan" => _,
            "candidate_ref" => "artifact:" <> id = ref,
            "version" => key
          }
        } = context,
        ref,
        key
      ) do
    with {:ok, entry} <- AdoptionRepository.delivery_context(context.work_id, id),
         %{source: %{"kind" => "submitted_edit"}} = choice <-
           AdoptionRepository.structured_version_choices(
             context.work_id,
             [context.session_id],
             entry
           )[key] do
      {:ok, AdoptionRepository.structured_read_version(entry, choice)}
    else
      _ -> @unavailable
    end
  end

  def context_original(context, "artifact:" <> id = ref, hash) when id != "" do
    review = context[:material_reference]
    bound = if review && review["candidate_ref"] == ref, do: review["version"]

    with true <- (is_nil(bound) or is_nil(hash) or hash == bound) || {:error, :wrong_review_base},
         {:ok, entry} <- AdoptionRepository.delivery_context(context.work_id, id) do
      # 回查原会话的实际版本；只在有明确哈希时优先核对当前会话手改。
      version = bound || hash
      source_session = entry["source_session_id"]
      session = if is_nil(version), do: source_session, else: context.session_id

      case AdoptionRepository.prose_version(context.work_id, session, entry, version) do
        {:error, :stale_candidate_base} when session != source_session ->
          AdoptionRepository.prose_version(context.work_id, source_session, entry, version)

        result ->
          result
      end
    end
  end

  def context_original(_, _, _), do: @unavailable

  def candidate(context, ref, hash) do
    review = context[:material_reference]
    bound = if review && review["candidate_ref"] == ref, do: review["version"]

    with true <- (is_nil(bound) or is_nil(hash) or hash == bound) || {:error, :wrong_review_base},
         {:ok, entry} <- NovelApplication.MaterialSource.candidate_source(context.work_id, ref) do
      AdoptionRepository.prose_version(context.work_id, context.session_id, entry, bound || hash)
    end
  end

  def check_base(context, args), do: check_base(context[:material_reference], args, context)

  defp check_base(nil, _, _), do: :ok

  defp check_base(
         %{"read_only" => false, "candidate_ref" => ref},
         %{"candidate_ref" => ref, "mode" => mode},
         _
       )
       when mode in ["revise_candidate_segments", "replace_candidate", "retitle_candidate"],
       do: :ok

  # 同一作者输入已经正式采纳引用原件后，另建正文不再是原稿修订。
  # 仍由正文工具核对新位置及材料资格，引用不授予新增稿的采纳权。
  defp check_base(
         %{
           "read_only" => false,
           "selection" => nil,
           "candidate_ref" => "artifact:" <> id,
           "source_turn_ref" => origin
         },
         %{"mode" => "create"},
         %{
           work_id: work,
           session_id: session,
           actual_request: %RequestIR{
             run: %{goal: %{"source_ref" => "author_input:" <> submission}}
           }
         }
       ) do
    if AdoptionRepository.dialogue_adopted?(work, session, submission, id, origin),
      do: :ok,
      else: {:error, :wrong_review_base}
  end

  defp check_base(_, _, _), do: {:error, :wrong_review_base}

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

defmodule NovelApplication.ManuscriptContext do
  @moduledoc """
  Present the active manuscript relationship in the actual selected request.
  Observations and submitted attachments remain their own evidence, not new write authority.
  """
  alias NovelApplication.{DraftDiscussion, ProseInput}
  alias NovelCommon.RequestIR
  alias NovelDomain.ProseCandidate
  alias NovelCommon.RequestIR.MessageCoverage

  def supply(%RequestIR{supply: %{}} = request, target, binding) do
    # Recompute from the selected request, including after context maintenance.
    # The canonical formal snapshot stays unchanged.
    {attachment_lines, selection} = attachment(request, binding[:material], binding[:source_ref])
    lines = attachment_lines ++ position(target) ++ question_materials(binding[:questions] || [])

    messages =
      Enum.map(request.messages, fn
        %{
          role: "scope_update",
          provenance: "application",
          blocks: [
            %{type: "scope", content: %{"current_work_direction" => _} = content} = block
          ]
        } = message ->
          content = Map.drop(content, ~w(current_manuscript_text current_manuscript_selection))

          content =
            if lines == [] do
              content
            else
              text = Enum.join(["【应用数据 · 当前稿件及版本】" | lines], "\n")
              content = Map.put(content, "current_manuscript_text", text)

              if selection,
                do: Map.put(content, "current_manuscript_selection", selection),
                else: content
            end

          %{message | blocks: [%{block | content: content}]}

        message ->
          message
      end)

    %{request | messages: messages}
  end

  # Metadata for the exact selection already rendered in this request. It is
  # not an observation page and cannot grant ordinary whole-segment editing.
  def selection_source(
        %RequestIR{supply: %{}} = request,
        %{"read_only" => false, "selection" => range} = material
      )
      when is_map(range) do
    expected = selection_identity(material)

    Enum.find_value(request.messages, fn
      %{
        role: "scope_update",
        provenance: "application",
        blocks: [
          %{
            type: "scope",
            content: %{"current_work_direction" => _, "current_manuscript_selection" => selection}
          }
        ]
      } ->
        if is_map(selection) and Map.drop(selection, ["author_source_ref"]) == expected,
          do: selection

      _ ->
        nil
    end)
  end

  def selection_source(_, _), do: nil

  defp selection_identity(material) do
    Map.take(material, ~w(candidate_ref version source_turn_ref))
    |> Map.merge(Map.take(material["selection"] || %{}, ~w(start_byte end_byte)))
  end

  defp selected_source(
         %{"read_only" => false, "selection" => range} = material,
         "author_input:" <> _ = source,
         %{"pending" => true} = entry
       )
       when is_map(range) do
    with {:ok, body} <- ProseCandidate.revision_body(entry["payload"]),
         true <- ProseCandidate.version_hash(entry) == material["version"],
         :ok <- DraftDiscussion.validate_selection(body, range) do
      Map.put(selection_identity(material), "author_source_ref", source)
    else
      _ -> nil
    end
  end

  defp selected_source(_, _, _), do: nil

  defp attachment(_request, nil, _source), do: {[], nil}

  defp attachment(
         request,
         %{"candidate_ref" => ref, "source_turn_ref" => turn} = material,
         source
       ) do
    context = %{
      work_id: request.run.work_id,
      session_id: request.run.session_id,
      material_reference: material
    }

    case DraftDiscussion.context_original(context, ref, material["version"]) do
      {:ok, %{"source_turn_ref" => ^turn} = entry} ->
        {describes_attachment(request, material, source, entry),
         selected_source(material, source, entry)}

      _ ->
        {[
           "【本次所指】　作者明确引用 " <> ref <> "。",
           "【变化与缺口】　所提交版本尚无法核实；不改投其他稿，不将失效选区套到新版本。" <>
             read_path(request, material)
         ], nil}
    end
  end

  defp describes_attachment(request, material, source, entry) do
    ref = material["candidate_ref"]
    version = material["version"]
    title = entry["title"] || entry["payload"]["chapter_title"] || "未命名交付"
    submitted = attachment_supplied?(request, material, source)
    submitted_edit = submitted and is_binary(material["edited_content"])
    labels = RequestIR.Content.author_source_labels(request)
    origin = if ordinal = labels[source], do: "（发言#{ordinal}随附）", else: "（已实际提交）"

    purpose =
      cond do
        material["read_only"] == true -> "引用稿 · 仅查证、讨论或试读"
        is_map(material["selection"]) -> "选区所在稿 · 只限本次严格选段"
        true -> "明确引用稿 · 引用本身不授权修订或采用"
      end

    state =
      if entry["pending"] == true,
        do: "待决定的实际交付，不能据此认定正式正文",
        else: "历史交付（处置状态：#{entry["outcome"] || "未知"}），不等于现行正式正文"

    version_label =
      cond do
        is_map(material["volume_plan"]) -> "作者提交的结构化大纲手改"
        is_map(entry["edit_source"]) -> "作者已提交的手改版"
        is_binary(material["edited_content"]) -> "作者提交过编辑内容，版本与交付原稿一致"
        true -> "交付原稿"
      end

    cursor = if is_binary(version), do: "，版本 " <> version, else: ""

    lines = [
      "【本次所指】　#{purpose}：《#{title}》#{origin}，#{ref}#{cursor}。",
      "【版本来路】　#{version_label}；#{state}。"
    ]

    lines =
      case entry["revision_source"] do
        %{"artifact_ref" => parent} when is_binary(parent) ->
          lines ++ ["直接底稿　#{parent}；其他同源稿的改动不自动继承。"]

        _ ->
          lines
      end

    lines =
      case material["selection"] do
        %{"selected_text" => text} ->
          boundary =
            if submitted,
              do: "选段原字已随本次附稿提供；",
              else: "选段原字（来自实际提交版本）\n" <> text <> "\n"

          lines ++
            [
              "【原文与范围】　" <>
                boundary <>
                if(material["read_only"] or entry["pending"] != true,
                  do: "选区仅供查证，不授权修改。",
                  else: "只替换该连续选区，保留所有选区外文字。"
                )
            ]

        _ when submitted_edit ->
          lines ++ ["【原文与范围】　手改正文已随本次附稿提供，不重复抄写。"]

        _ ->
          lines
      end

    # Existing exact same-version observation pages are not duplicated; older
    # pages may remain visible but are not new revision eligibility.
    lines =
      case ProseInput.manuscript_read_coverage(request, ref, version) do
        nil ->
          if is_map(material["selection"]) or
               (submitted and is_binary(material["edited_content"])),
             do: lines,
             else: lines ++ ["【变化与缺口】　尚未供给所指稿的完整原件；需要原文时" <> read_path(request, material)]

        %{complete: complete, current: current} ->
          scope = if complete, do: "同版原文已实际读全", else: "同版已有实际读页，尚未覆盖全文"

          timing =
            case current do
              :complete -> "；最新作者发言后已读全同版原文。"
              :partial -> "；最新作者发言后只读了同版部分原文，普通修订按实际范围核查。"
              :none -> "；最新作者发言后尚无同版读页，普通修订按原操作补读。"
            end

          lines ++ ["【原文与范围】　" <> scope <> timing]
      end

    lines
  end

  # The attachment must be in the actual window AND belong to the exact
  # author submission, not merely equal text from a previous turn.
  defp attachment_supplied?(request, material, source) do
    Enum.any?(Enum.chunk_every(request.messages, 2, 1, :discard), fn
      [
        %{role: "scope_update", blocks: [%{content: %{"context" => %{"material" => supplied}}}]},
        author
      ] ->
        match?(%{ref: ^source}, MessageCoverage.author_source(author, request.run)) and
          supplied["candidate_ref"] == material["candidate_ref"] and
          supplied["version"] == material["version"] and
          supplied["selection"] == material["selection"]

      _ ->
        false
    end)
  end

  defp read_path(request, material) do
    if Enum.any?(request.tools, &(&1.name == "read_delivery")) do
      args = %{"candidate_ref" => material["candidate_ref"]}

      args =
        if is_binary(material["version"]),
          do: Map.put(args, "candidate_base_hash", material["version"]),
          else: args

      "按 read_delivery " <> Jason.encode!(args) <> " 查回实际原件。"
    else
      "本次没有交付原件查阅能力。"
    end
  end

  defp position(nil), do: []

  defp position(%{"stale" => true}),
    do: ["【变化与缺口】　原拟写位置资格已失效，需要重新核位；不得改投参考章。"]

  defp position(%{"position_label" => label}) when is_binary(label),
    do: ["【本次所指】　已核拟写位置：#{label}。查参考章不改变这个位置。"]

  defp position(_), do: []

  defp question_materials(questions) do
    for %{"question_ref" => question, "material_refs" => refs} <- questions,
        refs = Enum.filter(refs || [], &is_binary/1),
        refs != [],
        do: "【本次所指】　当前问题 #{question} 关联实际原件 #{Enum.join(refs, "、")}；问题关联不等于作者已选择其为底稿。"
  end
end

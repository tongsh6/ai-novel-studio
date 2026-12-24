defmodule NovelApplication.CharacterPassageCorrection do
  @moduledoc "主创作工具的局部归属纠正；核对真实档案目标和原话，不参与后台整理。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.{AuthorLiteral, AuthorSelection, CharacterPassage}
  alias NovelApplication.{AuthorInput, CharacterPassageTool, WorkArchiveService}
  alias NovelPersistence.ReadingProjectionRepo
  @tool CharacterPassage.tool()

  def spec do
    %{
      name: @tool,
      schema_version: @tool <> "/v2",
      description:
        CharacterPassageTool.spec().description <>
          "发现局部归属错误，先读 character_passages 档案定位具体 ref，再用 retract 撤下这一处（不是改正文、合并人物或推断替代人物）。作者明确否定时必须引用其本轮原话；不得用 AI 自己的判断覆盖作者已确认或否定的归属。作者明确撤回原纠正时用 restore，引用实际原话。仅从 AI 自己的明确证据纠错时不填作者来源。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["observation_ref"],
        "anyOf" => [
          %{"required" => ~w(name event segment_ref)},
          %{"required" => ~w(operation target_ref author_content_source_ref statement)},
          %{"required" => ~w(operation target_ref chapter_observation_ref correction)}
        ],
        "properties" =>
          Map.merge(CharacterPassageTool.spec().input_schema["properties"], %{
            "observation_ref" =>
              field("新增时为 read_chapter，纠正时为 read_archive(character_passages) 的当前观察引用"),
            "operation" => %{
              "enum" => ["retract", "restore"],
              "description" => "仅纠正已读档案中的一处归属；restore 只在作者明确撤回纠正时使用"
            },
            "chapter_observation_ref" =>
              field("AI 自己纠错时必填，同一章当前 read_chapter 的实际观察引用。作者原话纠正不需要额外读取正文。"),
            "target_ref" =>
              field("从已读 character_passages 的 passages 或 rejected_attributions 选择具体 ref"),
            "correction" => field("AI 自己纠错时陈述实际上下文证据；作者纠正时用 statement 选择作者原话"),
            "author_content_source_ref" => field("作者明确纠正或恢复时引用当前实际作者输入"),
            "statement" => AuthorInput.excerpt_schema()
          })
      }
    }
  end

  defp field(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  def correct(
        %{
          "operation" => operation,
          "target_ref" => target,
          "observation_ref" => origin
        } = args,
        %{work_id: work, actual_request: %RequestIR{run: %{work_id: work}} = request} = context,
        call_id
      )
      when operation in ["retract", "restore"] and is_binary(target) do
    with true <-
           Map.keys(args) --
             ~w(operation target_ref observation_ref correction author_content_source_ref statement chapter_observation_ref) ==
             [],
         %{
           content: %{"tool" => "read_archive", "facet" => "character_passages", "facts" => facts}
         } = reading <-
           Enum.find(
             Observation.usable_observations(request),
             &(Observation.identity(&1) == origin)
           ),
         true <-
           Enum.any?(facts, fn fact ->
             data = fact["data"] || %{}

             Enum.any?(
               (data["passages"] || []) ++ (data["rejected_attributions"] || []),
               &(&1["ref"] == target)
             )
           end),
         {:ok, version} <- WorkArchiveService.source_version(work, CharacterPassage.facet()),
         true <- Observation.source_version(reading) == version,
         {:ok, records} <- ReadingProjectionRepo.character_passage_records(work),
         %{state: state, basis: basis} = record <-
           Enum.find(records, &(&1.passage["ref"] == target)),
         {:ok, source, explanation} <- correction_source(args, context, args["correction"]),
         true <- allowed_change?(operation, state, basis, source),
         true <-
           source != nil or
             read_current_chapter?(request, work, record, args["chapter_observation_ref"]) do
      receipt =
        basis
        |> Map.take(
          ~w(tool name event quote chapter_id source_hash segment_ref source_observation context_basis)
        )
        |> Map.merge(%{"operation" => operation, "correction" => explanation})
        |> then(fn note -> if source, do: Map.put(note, "author_source", source), else: note end)
        |> Map.put(
          "summary",
          if(operation == "retract", do: "已撤下这一处归属，未改正文或确认其他人物。", else: "已按作者原话恢复这一处归属，未改正文。")
        )

      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         source_refs: [],
         versions: Observation.version_binding(call_id, version),
         content: receipt
       }}
    else
      _ -> :invalid
    end
  end

  def correct(_, _, _), do: :invalid

  defp correction_source(
         %{"author_content_source_ref" => ref, "statement" => selector},
         context,
         _
       ) do
    with {:ok, input, row} <- AuthorInput.committed(context, ref),
         true <-
           AuthorInput.for_goal?(
             row.content,
             context.actual_request.run,
             Map.get(context, :answer_refs, []),
             :decision
           ),
         {:ok, statement, span} <- AuthorSelection.excerpt(input.text, selector) do
      {:ok,
       Map.merge(Map.take(span, ~w(start_byte end_byte)), %{
         "work_id" => context.work_id,
         "input_id" => row.id,
         "input_ref" => input.ref,
         "session_id" => row.session_id,
         "message_hash" => AuthorLiteral.hash(input.text)
       }), statement}
    else
      _ -> :invalid
    end
  end

  defp correction_source(args, _, correction)
       when not is_map_key(args, "author_content_source_ref") and
              not is_map_key(args, "statement") and is_binary(correction),
       do: if(String.trim(correction) != "", do: {:ok, nil, correction}, else: :invalid)

  defp correction_source(_, _, _), do: :invalid

  defp read_current_chapter?(request, work, %{basis: basis, location: location}, ref) do
    with %{content: %{"tool" => "read_chapter", "chapter_id" => id, "segments" => segments}} =
           reading <-
           Enum.find(Observation.usable_observations(request), &(Observation.identity(&1) == ref)),
         true <- id == basis["chapter_id"],
         {:ok, chapter} <- NovelApplication.ReadingProjectionService.chapter_content(id, work),
         true <-
           Observation.source_version(reading) ==
             NovelApplication.ReadingProjectionService.material_version(chapter) do
      # The actual action and its name anchor both have to be present in the supplied page.
      Enum.any?(segments, &(&1["ref"] == location.segment_ref)) and
        Enum.any?(segments, &(&1["ref"] == location.name_ref))
    else
      _ -> false
    end
  end

  defp allowed_change?("retract", :active, basis, source),
    do: not is_nil(source) or is_nil(basis["author_source"])

  defp allowed_change?("retract", :rejected, basis, source),
    do: is_nil(basis["author_source"]) and not is_nil(source)

  defp allowed_change?("restore", :rejected, _, source), do: not is_nil(source)
  defp allowed_change?(_, _, _, _), do: false
end

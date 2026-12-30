defmodule NovelApplication.CharacterPassageTool do
  @moduledoc "只从本次已供给的有效正文选择人物片段。提交沿主 Agent 原生工具交换。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.CharacterPassage
  alias NovelApplication.ReadingProjectionService
  alias NovelPersistence.ReadingProjectionRepo
  @tool CharacterPassage.tool()

  def spec do
    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description:
        "按需整理已写正文里的人物经历。选 read_chapter 的真实言行段；若人物以代词或承接对白出现，可再选同一观察中已有姓名或称呼的依据段。由你结合中间语境判断实际所指；不能仅凭同名、邻近或猜测。语境不足不提交确定归属。应用保存真实原段和版本，不新建小传、不认定身份或别名、不能猜动机。已有同一处无需重复。AI 误归用 retract_ai_attribution，作者纠正用 apply_author_attribution；人物和出处正确但独立 AI 概括失真时用 correct_character_passage_summary，不重复选段。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ~w(name event observation_ref segment_ref),
        "properties" => %{
          "name" => field("实际名称依据段中出现的人物姓名或称呼，逐字照录；不是正式身份编号"),
          "event" => field("用一句话说清此人在这一处经历了什么，区分谁说、谁听、谁做和实际完成到哪一步，保留否定、条件和视角，不补动机"),
          "observation_ref" => field("当前已供应的 read_chapter 观察引用"),
          "segment_ref" => field("实际言行所在的完整 text 段 ref，如 t3"),
          "name_ref" => field("若言行段未出现姓名或称呼，在同一观察内选择支持所指的完整名称依据段 ref；段内有名称时可省略")
        }
      }
    }
  end

  defp field(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  def select(
        %{"name" => _, "event" => _, "observation_ref" => origin, "segment_ref" => _} =
          args,
        %{
          work_id: work,
          actual_request: %RequestIR{supply: %{}, run: %{work_id: work}} = request
        } = context,
        call_id
      )
      when map_size(args) in [4, 5] do
    with %{
           content: %{
             "tool" => "read_chapter",
             "chapter_id" => chapter_id,
             "segments" => segments,
             "reachable" => true
           }
         } = reading <-
           Enum.find(
             RequestIR.Observation.usable_observations(request),
             &(Observation.identity(&1) == origin)
           ),
         {:ok, note, chapter, version} <-
           select_page(
             work,
             chapter_id,
             segments,
             ReadingProjectionService.prose_version(reading),
             Map.delete(args, "observation_ref"),
             origin
           ),
         :ok <- check_rejected(context, work, chapter, note) do
      receipt =
        Map.put(note, "summary", "已整理这一处原文及名称依据，可在人物页查回实际言行段。没有写入小传或确认身份。用于创作取材时仍须核对当前原文。")

      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         source_refs: [],
         versions: Observation.version_binding(call_id, version),
         content: receipt
       }}
    else
      :rejected -> :rejected
      _ -> :invalid
    end
  end

  def select(_, _, _), do: :invalid

  @doc "校验已经由调用方确认实际供给的单页段落，复用正文版本和原文定位规则。"
  def select_page(
        work,
        chapter_id,
        segments,
        version,
        %{"name" => name, "event" => event, "segment_ref" => ref} = args,
        origin
      )
      when map_size(args) in [3, 4] and is_binary(ref) and is_binary(name) and is_binary(event) do
    with %{"kind" => "text"} = segment <- Enum.find(segments, &(&1["ref"] == ref)),
         true <- map_size(args) == 3 or is_binary(args["name_ref"]),
         %{"kind" => "text"} = anchor <-
           Enum.find(segments, &(&1["ref"] == Map.get(args, "name_ref", ref))),
         {:ok, chapter} <- ReadingProjectionService.chapter_content(chapter_id, work),
         true <- ReadingProjectionService.material_version(chapter) == version,
         {:ok, note} <- CharacterPassage.select(chapter, segment, anchor, name, event, origin) do
      {:ok, note, chapter, version}
    else
      _ -> :invalid
    end
  end

  def select_page(_, _, _, _, _, _), do: :invalid

  @doc "当前真实读章页已完整提供目标言行及必要称呼依据。"
  def current_source?(
        %RequestIR{supply: %{}, run: %{work_id: work}} = request,
        work,
        %{passage: passage, basis: basis, location: location},
        ref
      ) do
    with %{
           content: %{
             "tool" => "read_chapter",
             "chapter_id" => id,
             "segments" => segments,
             "reachable" => true
           }
         } = reading <-
           Enum.find(Observation.usable_observations(request), &(Observation.identity(&1) == ref)),
         true <- id == basis["chapter_id"],
         {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work),
         true <-
           ReadingProjectionService.prose_version(reading) ==
             ReadingProjectionService.material_version(chapter) do
      present = fn segment_ref, text ->
        Enum.any?(
          segments,
          &(&1["kind"] == "text" and &1["ref"] == segment_ref and &1["text"] == text)
        )
      end

      present.(location.segment_ref, passage["quote"]) and
        present.(location.name_ref, passage["anchor_quote"] || passage["quote"])
    else
      _ -> false
    end
  end

  def current_source?(_, _, _, _), do: false

  defp check_rejected(%{session_id: _}, work, chapter, note) do
    with [passage] <- CharacterPassage.project(chapter, [note]),
         {:ok, records} <- ReadingProjectionRepo.character_passage_records(work, chapter.id) do
      if Enum.any?(records, &(&1.state == :rejected and &1.passage["ref"] == passage["ref"])),
        do: :rejected,
        else: :ok
    else
      _ -> :invalid
    end
  end

  defp check_rejected(_, _, _, _), do: :ok
end

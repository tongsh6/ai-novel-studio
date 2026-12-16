defmodule NovelApplication.CharacterPassageTool do
  @moduledoc "只从本次已供给的有效正文选择人物片段。提交沿主 Agent 原生工具交换。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.CharacterPassage
  alias NovelApplication.ReadingProjectionService
  @tool CharacterPassage.tool()

  def spec do
    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description:
        "按需整理已写正文里的人物经历。每次选 read_chapter 的一个完整原段。由应用保存原句和所在章节，按原文字样查阅。不新建小传、不认定别名、不生成候选，不能猜动机。已有同一处无需重复。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ~w(name event observation_ref segment_ref),
        "properties" => %{
          "name" => field("所选原段中确实出现的人物姓名或称呼，逐字照录"),
          "event" => field("只用一句话概括此人这一段明写的动作或原话，保留叙述视角，不拿台词当作已证明的事实"),
          "observation_ref" => field("当前已供应的 read_chapter 观察引用"),
          "segment_ref" => field("同一观察中包含上述姓名的完整 text 段 ref，如 t3")
        }
      }
    }
  end

  defp field(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  def select(
        %{"name" => name, "event" => event, "observation_ref" => origin, "segment_ref" => ref} =
          args,
        %{
          work_id: work,
          actual_request: %RequestIR{supply: %{}, run: %{work_id: work}} = request
        },
        call_id
      )
      when map_size(args) == 4 and is_binary(ref) and is_binary(name) and is_binary(event) do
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
         %{"kind" => "text"} = segment <- Enum.find(segments, &(&1["ref"] == ref)),
         {:ok, chapter} <- ReadingProjectionService.chapter_content(chapter_id, work),
         version = ReadingProjectionService.material_version(chapter),
         true <- Observation.source_version(reading) == version,
         {:ok, note} <- CharacterPassage.select(chapter, segment, name, event, origin) do
      receipt = Map.put(note, "summary", "已整理这一处原文，可在人物页按字样查阅。没有写入小传或确认身份。用于创作取材时仍须核对当前原文。")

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

  def select(_, _, _), do: :invalid
end

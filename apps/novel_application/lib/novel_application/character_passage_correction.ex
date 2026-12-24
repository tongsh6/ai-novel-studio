defmodule NovelApplication.CharacterPassageCorrection do
  @moduledoc "主创作工具的局部归属纠正；核对真实档案目标和原话，不参与后台整理。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.{AuthorLiteral, AuthorSelection, CharacterPassage}
  alias NovelApplication.{ArchiveReadBasis, AuthorInput, MaterialPage, WorkArchiveService}
  @tool "correct_character_passage"
  def tool, do: @tool

  def spec do
    %{
      name: @tool,
      schema_version: @tool <> "/v1",
      description:
        "纠正已经整理的人物经历，而不是新增选段或登记独立设定。先 read_archive(character_passages)，已知章节时按章定点读全相关材料，选择具体归属 target_ref。作者明确说这是另一个人物时，直接 replace：原话 statement 与新人物称呼 replacement_name 分别提供；原文没有新名字也允许，正文不改。只否定时 retract，不推断新人物；明确撤回原否定时 restore。若已有替代人物，改口需 replace 当前有效归属。不创建正式人物、长期别名或独立创作取舍。AI 只能基于已读原文撤下自己的错误整理，不能覆盖作者决定。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ~w(operation target_ref observation_ref),
        "anyOf" => [
          %{
            "required" => ~w(author_content_source_ref statement),
            "properties" => %{"operation" => %{"enum" => ["retract", "restore"]}}
          },
          %{
            "required" => ~w(author_content_source_ref statement replacement_name),
            "properties" => %{"operation" => %{"const" => "replace"}}
          },
          %{
            "required" => ~w(chapter_observation_ref correction),
            "properties" => %{"operation" => %{"const" => "retract"}}
          }
        ],
        "properties" => %{
          "observation_ref" => field("当前实际 read_archive(character_passages) 观察引用"),
          "operation" => %{
            "enum" => ["retract", "restore", "replace"],
            "description" => "replace=指明另一人；retract=只否定；restore=明确撤回否定"
          },
          "target_ref" => field("该处原有归属的具体 ref，不是章节或人物身份编号"),
          "author_content_source_ref" => field("作者本轮纠正原话引用"),
          "statement" =>
            Map.put(AuthorInput.excerpt_schema(), "description", "完整的局部纠正原话，保留否定与适用范围"),
          "replacement_name" => field("仅 replace：从 statement 中逐字填新人物姓名或称呼本身，不填整句、动作或说明，不创建人物身份"),
          "replacement_occurrence" => %{
            "type" => "integer",
            "minimum" => 1,
            "description" => "新称呼在 statement 重复时，选择第几次出现"
          },
          "chapter_observation_ref" => field("仅 AI 自纠：当前 read_chapter 对应实际观察引用"),
          "correction" => field("仅 AI 自纠：陈述实际上下文证据")
        }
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
      when operation in ["retract", "restore", "replace"] and is_binary(target) do
    with true <-
           Map.keys(args) --
             ~w(operation target_ref observation_ref correction author_content_source_ref statement chapter_observation_ref replacement_name replacement_occurrence) ==
             [],
         %{
           content: %{"tool" => "read_archive", "facet" => "character_passages", "facts" => facts}
         } = reading <-
           Enum.find(
             Observation.usable_observations(request),
             &(Observation.identity(&1) == origin)
           ),
         true <- Enum.any?(facts, &passage_supplied?(&1, target, request, reading, work)),
         {:ok, {records, entries}} <-
           WorkArchiveService.passage_snapshot(work, reading.content["target_ref"]),
         version = MaterialPage.version(entries),
         true <- Observation.source_version(reading) == version,
         %{state: state, basis: basis} = record <-
           Enum.find(records, &(&1.passage["ref"] == target)),
         {:ok, source, explanation} <- correction_source(args, context, args["correction"]),
         true <- allowed_change?(operation, state, basis, source),
         {:ok, replacement} <- replacement(args, record, explanation, source, records),
         true <-
           source != nil or
             read_current_chapter?(request, work, record, args["chapter_observation_ref"]) do
      receipt =
        basis
        |> Map.take(
          ~w(tool name event quote chapter_id source_hash segment_ref source_observation context_basis attributed_name)
        )
        |> Map.merge(%{"operation" => operation, "correction" => explanation})
        |> then(fn note -> if source, do: Map.put(note, "author_source", source), else: note end)
        |> then(fn note ->
          if replacement, do: Map.put(note, "replacement_name", replacement), else: note
        end)
        |> Map.put("summary", summary(operation, record.passage["name"], replacement))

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

  defp passage_supplied?(%{"data" => data}, target, _, _, _) do
    Enum.any?(
      (data["passages"] || []) ++ (data["rejected_attributions"] || []),
      &(&1["ref"] == target)
    )
  end

  # 长章在事实分页中拆成字段：只有选中的原始引用确实已供给，
  # 且同章、同版全部分页已读全时才授权局部纠正。
  defp passage_supplied?(
         %{"path" => [kind, index, "ref"], "value" => target},
         target,
         request,
         %{content: %{"target_ref" => "chapter:" <> _ = selector}, coverage: %{"total" => total}} =
           reading,
         work
       )
       when kind in ["passages", "rejected_attributions"] and is_integer(index) do
    is_list(
      ArchiveReadBasis.refs(request, work, CharacterPassage.facet(), selector, %{
        total: total,
        source_version: Observation.source_version(reading)
      })
    )
  end

  defp passage_supplied?(_, _, _, _, _), do: false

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

  defp replacement(
         %{"operation" => "replace", "replacement_name" => name} = args,
         record,
         statement,
         source,
         records
       )
       when is_map(source) and is_binary(name) do
    selector = %{"quote" => name}

    selector =
      if args["replacement_occurrence"],
        do: Map.put(selector, "occurrence", args["replacement_occurrence"]),
        else: selector

    with {:ok, ^name, _} <- AuthorSelection.excerpt(statement, selector),
         true <- name != statement and name != record.passage["name"],
         true <- record.state == :active or not related_active?(record, records) do
      {:ok, name}
    else
      _ -> :invalid
    end
  end

  defp replacement(%{"operation" => "restore"} = args, record, _, _, records)
       when not is_map_key(args, "replacement_name") and
              not is_map_key(args, "replacement_occurrence") do
    if related_active?(record, records), do: :invalid, else: {:ok, nil}
  end

  defp replacement(%{"operation" => "retract"} = args, _, _, _, _)
       when not is_map_key(args, "replacement_name") and
              not is_map_key(args, "replacement_occurrence"),
       do: {:ok, nil}

  defp replacement(_, _, _, _, _), do: :invalid

  # 不能从已否定的一端另起替换而使同一条纠正链出现两份现行归属。
  # 只比较共享原始言行与名称依据的记录；同一段独立人物不受影响。
  defp related_active?(record, records) do
    Enum.any?(records, fn other ->
      other.state == :active and other.location == record.location and
        other.passage["chapter_id"] == record.passage["chapter_id"] and
        other.basis["name"] == record.basis["name"] and
        other.passage["ref"] != record.passage["ref"]
    end)
  end

  defp summary("retract", _, _), do: "已撤下这一处归属，未改正文或确认其他人物。"
  defp summary("restore", name, _), do: "已按作者原话恢复这一处归属为#{name}，未改正文。"
  defp summary("replace", old, new), do: "已按作者原话将此处归属从#{old}替换为#{new}，旧归属撤下，没有改正文、正式人物或其他原段。"

  defp read_current_chapter?(request, work, %{basis: basis, location: location}, ref) do
    with %{content: %{"tool" => "read_chapter", "chapter_id" => id, "segments" => segments}} =
           reading <-
           Enum.find(Observation.usable_observations(request), &(Observation.identity(&1) == ref)),
         true <- id == basis["chapter_id"],
         {:ok, chapter} <- NovelApplication.ReadingProjectionService.chapter_content(id, work),
         true <-
           NovelApplication.ReadingProjectionService.prose_version(reading) ==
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
  defp allowed_change?("replace", _, _, source), do: not is_nil(source)
  defp allowed_change?(_, _, _, _), do: false
end

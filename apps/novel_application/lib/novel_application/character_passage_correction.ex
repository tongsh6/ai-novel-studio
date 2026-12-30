defmodule NovelApplication.CharacterPassageCorrection do
  @moduledoc "主创作工具的局部归属纠正；核对真实档案目标和原话，不参与后台整理。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.{AuthorSelection, CharacterPassage}
  alias NovelApplication.{AuthorInput, CharacterPassageTool, CharacterRead}
  @retract_tool "retract_ai_attribution"
  @author_tool "apply_author_attribution"
  @summary_tool "correct_character_passage_summary"

  def retract_tool, do: @retract_tool
  def author_tool, do: @author_tool

  def retract_spec do
    %{
      name: @retract_tool,
      schema_version: @retract_tool <> "/v1",
      description:
        "依据同版实际正文撤下 AI 认错人的一处有效归属。先 read_character_experiences 选具体有效记录，再 read_chapter 回读原言行与称呼依据；只有原文明确推翻这次归属才撤下。同名、怀疑或证据不足不够。作者明确裁定的归属不能自行推翻；本次作者纠正用 apply_author_attribution。只排除这次误认，不指定另一人、不改正文。",
      input_schema:
        object(
          %{
            "target_ref" => field("read_character_experiences 中仍有效且归属 authority=agent 的具体 ref。"),
            "chapter_observation_ref" => field("当前同章 read_chapter 观察，完整含原言行和称呼依据。"),
            "correction" => field("简要说明原文何处推翻原归属；不要将解释当成作者原话。")
          },
          ~w(target_ref chapter_observation_ref correction)
        )
    }
  end

  def author_spec do
    %{
      name: @author_tool,
      schema_version: @author_tool <> "/v1",
      description:
        "按本次作者明确纠正撤下、改指或恢复一处已整理归属。先 read_character_experiences 核对具体原段和现行归属；只否定只撤下，明确另一人一次改指，仍有有效替代时改口选当前有效归属。仅在明确撤回原否定且无有效替代时恢复。原文未出现新称呼也允许，保留作者原话与书中原称。讨论可能性、试写、人物台词或自己的判断不能当成作者纠正。不改正文、不扩展别名、不创建正式人物。",
      input_schema: %{"type" => "object", "additionalProperties" => false}
    }
  end

  @doc "实际委托只有唯一合格作者来源时直接绑定；多条才让模型选择。"
  def supply_author(spec, request, answers) do
    sources = decision_sources(request, answers)
    refs = Enum.sort(Map.keys(sources))

    if refs == [] do
      []
    else
      fields = %{
        "target_ref" => field("read_character_experiences 的具体归属 ref；有效替代存在时从当前有效项改指。"),
        "operation" => %{
          "enum" => ~w(retract replace restore),
          "description" => "只撤下、明确改指或撤回否定。只选该记录 author_operations 中的可用动作，且符合作者原意。"
        },
        "statement" =>
          Map.put(
            AuthorInput.quote_schema(),
            "description",
            "连续作者纠正原话，保留否定、条件、地点和范围。quote 必填，重复才选 occurrence。"
          ),
        "replacement_name" => field("仅 replace：从 statement.quote 取新称呼本身。"),
        "replacement_occurrence" => %{
          "type" => "integer",
          "minimum" => 1,
          "description" => "新称呼在所选引文内重复时选择第几次出现。"
        }
      }

      {fields, required, binding} =
        case refs do
          [ref] ->
            {fields, ~w(target_ref operation statement), "本次作者来源已唯一绑定：" <> ref}

          _ ->
            {Map.put(fields, "author_content_source_ref", %{"enum" => refs}),
             ~w(target_ref operation statement author_content_source_ref), "从本次合格作者发言中选择来源。"}
        end

      schema =
        object(fields, required)
        |> Map.put("oneOf", [
          object(
            Map.take(fields, required) |> Map.put("operation", %{"enum" => ~w(retract restore)}),
            required
          ),
          object(
            Map.put(fields, "operation", %{"const" => "replace"}),
            required ++ ["replacement_name"]
          )
        ])

      [%{spec | input_schema: schema, description: spec.description <> "\n" <> binding}]
    end
  end

  defp decision_sources(%RequestIR{run: %{goal: goal}} = request, answers) when is_map(goal) do
    for {ref, {input, row}} <- AuthorInput.committed_sources(request),
        AuthorInput.for_goal?(row.content, request.run, answers, :decision),
        into: %{},
        do: {ref, {input, row}}
  end

  defp decision_sources(_, _), do: %{}

  defp object(fields, required),
    do: %{
      "type" => "object",
      "properties" => fields,
      "required" => required,
      "additionalProperties" => false
    }

  def summary_tool, do: @summary_tool

  def summary_spec do
    %{
      name: @summary_tool,
      schema_version: @summary_tool <> "/v1",
      description:
        "人物归属和出处均正确、只有独立 AI 言行概括失真时更正一句话。先 read_character_experiences，核对有效记录明确 summary_editable=true 并读当前同一章原段及称呼依据。event_source=author 或撤下的归属不可修改。保留听闻、亲历、否定、条件及实际进展，不润色、不补故事、不改作者原话、不换人，不重选段。成功只更正该处概括。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ~w(target_ref chapter_observation_ref event),
        "properties" => %{
          "target_ref" => field("本次 read_character_experiences 明确可改的一处记录 ref，不是人物或章号。"),
          "chapter_observation_ref" => field("已读的同章当前正式正文页，完整包含原言行和称呼依据。"),
          "event" => field("完整的一句修正概括，保留人物视角和事实进度，不把取钱写成已交钱。")
        }
      }
    }
  end

  def correct_summary(
        %{"target_ref" => target, "chapter_observation_ref" => origin, "event" => event} = args,
        %{
          work_id: work,
          actual_request: %RequestIR{supply: %{}, run: %{work_id: work}} = request
        },
        call_id
      )
      when map_size(args) == 3 and is_binary(target) and is_binary(origin) and is_binary(event) do
    with true <- RequestIR.Tools.schema_version(request, @summary_tool) == @summary_tool <> "/v1",
         {:ok, record, _, version} <- CharacterRead.supplied_experience(request, work, target),
         true <- CharacterPassageTool.current_source?(request, work, record, origin),
         {:ok, receipt} <- CharacterPassage.correct_summary(record, event, origin) do
      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         source_refs: [],
         versions: Observation.version_binding(call_id, version),
         content: Map.put(receipt, "summary", "已更正这一处独立 AI 概括，原文、现行归属、作者纠正和另一出处均未改变。")
       }}
    else
      _ -> :invalid
    end
  end

  def correct_summary(_, _, _), do: :invalid

  defp field(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  def retract_ai(
        %{"target_ref" => target, "chapter_observation_ref" => origin, "correction" => correction} =
          args,
        %{work_id: work, actual_request: %RequestIR{run: %{work_id: work}} = request},
        call_id
      )
      when map_size(args) == 3 and is_binary(target) and is_binary(origin) and
             is_binary(correction) do
    with true <- RequestIR.Tools.schema_version(request, @retract_tool) == @retract_tool <> "/v1",
         true <- String.trim(correction) != "",
         {:ok, %{state: :active, basis: basis} = record, _, version} <-
           CharacterRead.supplied_experience(request, work, target),
         true <- is_nil(basis["author_source"]),
         true <- CharacterPassageTool.current_source?(request, work, record, origin) do
      receipt(record, version, "retract", correction, nil, nil, call_id)
    else
      _ -> :invalid
    end
  end

  def retract_ai(_, _, _), do: :invalid

  def apply_author(
        %{"operation" => operation, "target_ref" => target, "statement" => selector} = args,
        %{work_id: work, actual_request: %RequestIR{run: %{work_id: work}} = request} = context,
        call_id
      )
      when operation in ["retract", "restore", "replace"] and is_binary(target) do
    with true <- RequestIR.Tools.schema_version(request, @author_tool) == @author_tool <> "/v1",
         true <-
           Map.keys(args) --
             ~w(operation target_ref author_content_source_ref statement replacement_name replacement_occurrence) ==
             [],
         {:ok, record, _, version} <-
           CharacterRead.supplied_experience(request, work, target),
         {:ok, source, explanation} <- correction_source(args, selector, context),
         {:ok, records} <-
           NovelPersistence.ReadingProjectionRepo.character_passage_records(
             work,
             record.passage["chapter_id"]
           ),
         true <- operation in CharacterPassage.author_operations(record, records),
         {:ok, replacement} <- replacement(args, record, explanation) do
      receipt(record, version, operation, explanation, source, replacement, call_id)
    else
      _ -> :invalid
    end
  end

  def apply_author(_, _, _), do: :invalid

  defp receipt(record, version, operation, explanation, source, replacement, call_id) do
    content =
      record.basis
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
       content: content
     }}
  end

  defp correction_source(args, selector, context) do
    sources = decision_sources(context.actual_request, Map.get(context, :answer_refs, []))

    ref =
      case Map.keys(sources) do
        [only] -> if not Map.has_key?(args, "author_content_source_ref"), do: only
        _ -> args["author_content_source_ref"]
      end

    with {input, row} <- Map.get(sources, ref),
         {:ok, statement, source} <- AuthorInput.excerpt_reference(input, row, selector) do
      {:ok, source, statement}
    else
      _ -> :invalid
    end
  end

  defp replacement(
         %{"operation" => "replace", "replacement_name" => name} = args,
         record,
         statement
       )
       when is_binary(name) do
    selector = %{"quote" => name}

    selector =
      if args["replacement_occurrence"],
        do: Map.put(selector, "occurrence", args["replacement_occurrence"]),
        else: selector

    with {:ok, ^name, _} <- AuthorSelection.excerpt(statement, selector),
         true <- name != statement and name != record.passage["name"] do
      {:ok, name}
    else
      _ -> :invalid
    end
  end

  defp replacement(%{"operation" => operation} = args, _, _)
       when operation in ["restore", "retract"] and not is_map_key(args, "replacement_name") and
              not is_map_key(args, "replacement_occurrence"),
       do: {:ok, nil}

  defp replacement(_, _, _), do: :invalid

  defp summary("retract", _, _), do: "已撤下这一处归属，未改正文或确认其他人物。"
  defp summary("restore", name, _), do: "已按作者原话恢复这一处归属为#{name}，未改正文。"
  defp summary("replace", old, new), do: "已按作者原话将此处归属从#{old}替换为#{new}，旧归属撤下，没有改正文、正式人物或其他原段。"
end

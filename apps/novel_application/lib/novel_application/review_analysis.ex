defmodule NovelApplication.ReviewAnalysis do
  @moduledoc "应用确定单个对象及当页材料；模型只完成语义整理，不带聊天、不开放写入工具。"
  alias NovelApplication.{CharacterPassageTool, MaterialSource, ReadingProjectionService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{Observation, ToolCalls}
  alias NovelFoundation.ID

  @submit "submit_review"
  @decisions NovelDomain.WorkDecision.facet()
  @instructions """
  你负责把本次提供的作品材料整理成作者可以直接查阅的档案。只处理指定对象和当前这一页，其他页由应用另行处理。

  只保留当页材料能支持的内容，保留原有的条件、否定和不确定性。区分人物的说法、猜测、计划和实际发生的事。整理人物经历时，核对具体言行及其所指，保留原文出处。归属不清就不作确定归属。

  不补写动机、关系或谜底，不续写故事，不替作者作决定或修改作品。按本次指定的提交方式交付当页结果，不向作者发送对话答复。档案文字中不夹带内部编号、工具名称或核对过程。
  """
  defp output(:person),
    do: %{
      "summary" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "仅写一段简洁、连贯的第三人称小传，从人物姓名写起。保留原意、否定和限定，不写说明或核对过程。"
      }
    }

  defp output(:chapter) do
    properties =
      CharacterPassageTool.spec().input_schema["properties"]
      |> Map.take(~w(name event segment_ref name_ref))

    %{
      "passages" => %{
        "type" => "array",
        "description" =>
          "从本次提供的正文页挑选有助于以后创作的人物言行。按上下文辨明所指，名称不在言行段时给同页实际名称依据段。不能凭同名或邻近推断，缺乏依据不提交确定归属。无可整理内容返回空数组。",
        "items" => %{
          "type" => "object",
          "properties" => properties,
          "required" => ~w(name event segment_ref),
          "additionalProperties" => false
        }
      }
    }
  end

  defp submit(kind) do
    fields = output(kind)

    %{
      name: @submit,
      description: "提交本次核对的结果，不修改作品。",
      input_schema: %{
        "type" => "object",
        "properties" => fields,
        "required" => Map.keys(fields),
        "additionalProperties" => false
      }
    }
  end

  defp request(work, id, kind, material) do
    scope =
      RequestIR.Scope.block(%{
        work_id: work,
        operation_materials: %{review: material}
      })

    RequestIR.new(%{
      run: %{run_id: id, work_id: work, operation_kind: "review"},
      context_scope: :operation,
      system: RequestIR.system_envelope(@instructions),
      messages: [RequestIR.message(:scope_update, :application, [scope])],
      tools: [submit(kind)],
      projection: %{tool_choice: "auto"}
    })
  end

  @doc false
  def supplied_material(%RequestIR{supply: %{}} = request) do
    case RequestIR.supplied_messages(request) do
      [
        %{
          role: "scope_update",
          provenance: "application",
          blocks: [%{type: "scope", content: %{"operation_materials" => %{"review" => material}}}]
        }
      ] ->
        material

      _ ->
        nil
    end
  end

  def analyze(work, {kind, ref, offset}, execute, guard) do
    id = ID.unique("review")

    with {:ok, material, source, version, refs, coverage, next_offset} <-
           read_source(work, kind, ref, offset, id),
         ir = request(work, id, kind, material),
         {:ok, %{name: @submit, arguments: result}, supplied} <-
           step(ir, execute, fn _ -> guard.(source, version) end),
         ^material <- supplied_material(supplied),
         {:ok, content} <- interpret(kind, result, material, supplied) do
      {:ok,
       %{
         source: source,
         version: version,
         evidence: %{
           "run_id" => id,
           "material_ref" => id,
           "coverage" => coverage,
           "source_refs" => RequestIR.json_value(refs),
           "next_offset" => next_offset
         },
         content: content
       }}
    else
      {:error, :yield} ->
        {:error, :yield}

      {:error, %{error: %{type: :local_provider_required}}} ->
        {:error, :offline}

      {:error, %{error: %{type: :provider_execution_not_admitted, reason: reason}}}
      when reason in [:lease_lost, :review_source_changed] ->
        {:error, reason}

      :skip ->
        {:error, :review_source_changed}

      _ ->
        {:error, :retry}
    end
  end

  def settings(work, ref) do
    with {:ok, %{facts: [_, _ | _] = facts, next_offset: nil} = page} <-
           NovelApplication.WorkArchiveService.read(work, @decisions, 0, ref),
         true <- Enum.all?(facts, &(get_in(&1, ["data", "scope", "kind"]) == "work")) do
      {:ok, page}
    else
      _ -> :skip
    end
  end

  # 人物已由任务唯一指定。版本和真实引用跟随核对结果保留，不把档案编号混入小传材料。
  defp read_source(work, :person, ref, _, id) do
    with {:ok, %{facts: facts} = page} <- settings(work, ref) do
      material = %{
        "ref" => id,
        "version" => page.source_version,
        "name" => get_in(hd(facts), ["data", "subject", "name"]),
        "facts" => Enum.map(facts, & &1["data"]["statement"])
      }

      {:ok, material, {:archive, @decisions, ref}, page.source_version, page.refs,
       %{"returned" => page.returned, "total" => page.total}, nil}
    end
  end

  defp read_source(work, :chapter, "chapter:" <> chapter_id, offset, id) do
    with {:ok, obs, _design_presence} <-
           ReadingProjectionService.chapter_observation(
             work,
             %{"chapter_id" => chapter_id, "offset" => offset},
             id
           ) do
      version = Observation.source_version(Observation.block(id, obs))

      material = %{
        "ref" => id,
        "version" => version,
        "chapter_id" => chapter_id,
        "segments" => RequestIR.json_value(obs.content["segments"])
      }

      {:ok, material, MaterialSource.key(obs), version, obs.source_refs, obs.coverage,
       obs.next_offset}
    end
  end

  defp step(ir, execute, admission) do
    with {:ok, selected} <- RequestIR.Transcript.select_supply(ir),
         {:ok, %{result: result, actual_request: actual}} <- execute.(selected, admission),
         [call] <- ToolCalls.blocks(actual, RequestIR.call_ids(ir.messages), result.tool_calls),
         :ok <-
           NovelCommon.Contracts.ToolArgumentSchema.validate(
             call,
             RequestIR.Tools.tool_specs(actual)
           ) do
      {:ok, call, actual}
    else
      {:error, _} = error -> error
      _ -> :invalid
    end
  end

  defp interpret(:person, %{"summary" => summary} = result, _, _)
       when is_binary(summary) and map_size(result) == 1 do
    if String.trim(summary) != "", do: {:ok, %{"summary" => String.trim(summary)}}, else: :invalid
  end

  defp interpret(:chapter, %{"passages" => notes} = result, material, actual)
       when is_list(notes) and map_size(result) == 1 do
    verified =
      for note <- notes,
          {:ok, selected, _, _} <- [
            CharacterPassageTool.select_page(
              actual.run.work_id,
              material["chapter_id"],
              material["segments"],
              material["version"],
              note,
              material["ref"]
            )
          ],
          do: selected

    # A chapter scan supplies independent excerpts, not one atomic literary conclusion.
    # Preserve only individually verified evidence. A nonempty batch with no
    # admissible excerpt is still a failed attempt, not a verified empty result.
    if notes == [] or verified != [], do: {:ok, %{"passages" => verified}}, else: :invalid
  end

  defp interpret(_, _, _, _), do: :invalid
end

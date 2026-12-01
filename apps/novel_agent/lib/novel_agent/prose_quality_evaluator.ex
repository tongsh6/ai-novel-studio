defmodule NovelAgent.ProseQualityEvaluator do
  @moduledoc """
  正文质量复核（VS-00E §10.4）。

  只读评审正文与实际目标，通过原生 `report_quality_findings` 返回 `QualityFinding`，
  不重写正文、不改变作品事实或授予采纳权限。已迁移的主 Agent 原生候选复核延续其
  canonical System；评审业务契约由现有工具定义承载。有界纠错后仍失败则如实返回 error。
  """

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.QualityEvaluationRequest
  alias NovelCommon.Contracts.QualityEvaluationResult
  alias NovelCommon.Contracts.ToolArgumentSchema
  alias NovelCommon.ProseEvidence
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Operation

  @spec evaluate(QualityEvaluationRequest.t(), Execution.dependency()) ::
          QualityEvaluationResult.t()
  # B27 CP3d：质量评审强制携带 AuthoringTask（材料覆盖/范围由任务语义声明）。
  def evaluate(%QualityEvaluationRequest{task: nil}, _provider_execution) do
    QualityEvaluationResult.error(%{
      code: "authoring_task_required",
      message: "quality evaluation requires an authoring task"
    })
  end

  def evaluate(%QualityEvaluationRequest{} = request, provider_execution) do
    request |> evaluate_with_session(provider_execution) |> elem(0)
  end

  @doc "把质量任务叠加到既有创作 IR，使用独立的只读评审工具。"
  @spec request_ir(QualityEvaluationRequest.t()) :: {:ok, RequestIR.t()} | {:error, term()}
  def request_ir(%QualityEvaluationRequest{task: %AuthoringTask{} = task} = request) do
    instructions = quality_system_instructions(request.request_ir)

    scope = %{
      authoring_task: AuthoringTask.to_request_map(task),
      operation: %{
        role: "quality_evaluation",
        prose_text: request.prose_text,
        execution_brief: request.execution_brief,
        scene_units: request.scene_units,
        facts_context: request.facts_context,
        form_candidates: request.form_candidates,
        pacing_context: request.pacing_context
      }
    }

    scope = scope |> Jason.encode!() |> Jason.decode!()

    {run, projection} = operation_context(request)
    material_refs = AuthoringTask.material_refs(task)

    Operation.prepare(request.request_ir, run, %{
      role: "quality_evaluation",
      instructions: instructions,
      scope: scope,
      tool: quality_findings_tool(),
      source_refs: quality_source_refs(request, material_refs),
      base_refs: material_refs,
      versions: %{},
      author_text: task.author_words,
      source_input_ref: AuthoringTask.author_source_ref(task),
      projection: projection
    })
  end

  def request_ir(%QualityEvaluationRequest{}), do: {:error, :authoring_task_required}

  @doc "执行原生质量评审，返回 findings 与追加后的内部会话。"
  @spec evaluate_with_session(QualityEvaluationRequest.t(), Execution.dependency()) ::
          {QualityEvaluationResult.t(), map()}
  def evaluate_with_session(request, provider_execution, opts \\ [])

  def evaluate_with_session(%QualityEvaluationRequest{task: nil}, _provider_execution, _opts) do
    {QualityEvaluationResult.error(%{code: "authoring_task_required", message: "task required"}),
     %{}}
  end

  def evaluate_with_session(%QualityEvaluationRequest{} = request, provider_execution, opts) do
    with {:ok, ir} <- request_ir(request),
         result_fn when is_function(result_fn, 1) <- Execution.result_fn(provider_execution) do
      NativeToolExchange.run(
        ir,
        provider_execution,
        "report_quality_findings",
        &parse_native_result(&1, request),
        &exchange_error/2,
        Keyword.put_new(opts, :feedback, &quality_feedback/1)
      )
    else
      {:error, reason} ->
        {QualityEvaluationResult.error(%{
           code: "invalid_request_ir",
           message: RequestIR.rejection_message(reason)
         }), %{}}

      _ ->
        {QualityEvaluationResult.error(%{
           code: "provider_execution_required",
           message: "evaluator requires provider execution"
         }), %{}}
    end
  end

  # 独立外观（无 AgentRun / 无 durable 恢复）只是运行归属不同，不是传输能力受限：
  # 不能写入 IR.projection.finite_mode（VS-00L §6.4 只允许声明传输能力受限），否则
  # Gateway 会把正常完整传输的质量评审调用记成受限模式并误导验收读侧。standalone
  # 语义由本分支的 run 归属（仅 request_id、无 work/session）表达，不持久化传输事实。
  defp operation_context(%{request_ir: nil, run: nil, request_id: id}) do
    {%{run_id: id}, %{}}
  end

  defp operation_context(request), do: {request.run, %{}}

  defp quality_source_refs(request, material_refs) do
    sources =
      [request.source_turn_ref, request.source_ref | List.wrap(request.task.source_refs)]
      |> Enum.filter(&is_binary/1)
      |> Enum.uniq()
      |> Enum.map(&%{ref: &1})

    Enum.uniq_by(material_refs ++ sources, & &1.ref)
  end

  # The current primary Agent already owns its System. Other still-live producer
  # roles are migrated with their actual consumers, not by inheriting a conflicting writer prompt.
  defp quality_system_instructions(%RequestIR{system: %{run_role: "judgment"}}), do: nil

  defp quality_system_instructions(_request_ir) do
    """
    本次你承担小说正文质量评审助手的角色。

    ## 创作协作共同规则
    #{AuthoringSemantics.shared_rules()}

    ## 作者说明
    #{AuthoringSemantics.author_narrative_rules()}
    """
    |> String.trim()
  end

  defp quality_findings_tool do
    %{
      name: "report_quality_findings",
      description:
        Enum.join(
          [
            AuthoringSemantics.operation_rules(:quality_evaluation),
            review_tasks(),
            findings_contract(),
            "只返回该原生工具调用，content 必须为 null 或空字符串。"
          ],
          "\n\n"
        ),
      input_schema: %{
        type: "object",
        required: ["findings"],
        properties: %{
          findings: %{
            type: "array",
            items: %{
              type: "object",
              required: [
                "quality_finding_id",
                "quality_gate_ref",
                "validator_ref",
                "summary",
                "reasoning",
                "evidence_spans",
                "impact_scope",
                "revision_scope",
                "confidence"
              ],
              properties: %{
                quality_finding_id: %{type: "string", minLength: 1},
                quality_gate_ref: %{type: "string", minLength: 1},
                validator_ref: %{type: "string", minLength: 1},
                summary: %{type: "string", minLength: 1},
                reasoning: %{type: "string", minLength: 1},
                evidence_spans: %{
                  type: "array",
                  minItems: 1,
                  items: %{
                    type: "object",
                    required: ["text"],
                    properties: %{text: %{type: "string", minLength: 1}},
                    additionalProperties: false
                  }
                },
                impact_scope: %{type: "string", enum: ["local", "paragraph", "chapter"]},
                revision_scope: %{type: "string", enum: ["local", "paragraph", "chapter"]},
                confidence: %{type: "number", minimum: 0, maximum: 1},
                severity: %{type: "string", enum: ["info", "warn", "high"]},
                action: %{type: "string", enum: ["warn", "adoption_review", "block", "confirm"]},
                form_candidate_ref: %{type: "string", minLength: 1},
                brief_field_refs: %{type: "array", items: %{type: "string", minLength: 1}},
                suggested_revision: %{
                  anyOf: [
                    %{
                      type: "object",
                      properties: %{instruction: %{type: "string", minLength: 1}},
                      required: ["instruction"],
                      additionalProperties: false
                    },
                    %{type: "null"}
                  ]
                }
              },
              additionalProperties: false
            }
          }
        },
        additionalProperties: false
      }
    }
  end

  defp exchange_error("provider_error", %{type: :provider_execution_not_admitted}),
    do:
      QualityEvaluationResult.error(%{
        code: "evaluator_not_admitted",
        message: "quality evaluation was not admitted"
      })

  defp exchange_error("provider_error", reason),
    do:
      QualityEvaluationResult.error(%{code: "evaluator_provider_error", message: inspect(reason)})

  defp exchange_error("provider_response_unexpected", reason),
    do: QualityEvaluationResult.error(%{code: "evaluator_unexpected", message: inspect(reason)})

  defp exchange_error("invalid_request_ir", reason),
    do:
      QualityEvaluationResult.error(%{
        code: "invalid_request_ir",
        message: RequestIR.rejection_message(reason)
      })

  defp exchange_error(code, reason),
    do: QualityEvaluationResult.error(%{code: code, message: inspect(reason)})

  # Validate the original native arguments against the same closed schema we send.
  # Coordinates and the internal form-candidate association are application-derived.
  defp parse_native_result(%{tool_calls: [call]} = result, request) do
    arguments = map_get(call, :arguments)
    schema = quality_findings_tool().input_schema

    with true <- ToolArgumentSchema.valid?(arguments, schema),
         findings <- RequestIR.json_value(map_get(arguments, :findings)),
         {:ok, bound} <- bind_findings(findings, request) do
      QualityEvaluationResult.ok(bound, provider_call_ref(result))
    else
      false ->
        QualityEvaluationResult.error(%{
          code: "evaluator_invalid_json",
          message:
            "原始评审参数不符合本次工具 schema：findings 每项须完整包含必填字段，evidence_spans 每项只允许包含 text（正文逐字原句），禁止提交 sentence_start/sentence_end 等坐标字段。"
        })

      {:error, defect} ->
        ids_note =
          case defect.invalid_finding_ids do
            [] -> ""
            ids -> "（未通过 finding：#{Enum.join(ids, "、")}）"
          end

        QualityEvaluationResult.error(%{
          code: "invalid_quality_evidence",
          detail: %{
            defect_count: defect.defect_count,
            defect_reasons: defect.defect_reasons
          },
          message: "质量发现须逐字引用本次正文#{ids_note}；重复原句请扩展真实引文以唯一定位，形式候选仅可引用本次供应的候选及其原文区间。"
        })
    end
  end

  defp quality_feedback(%QualityEvaluationResult{error: %{code: code} = error})
       when code in ["evaluator_invalid_json", "invalid_quality_evidence"] do
    %{
      reason_code: code,
      detail: Map.get(error, :detail, %{}),
      message: error.message
    }
  end

  defp quality_feedback(%QualityEvaluationResult{error: error}) do
    reason = map_get(error, :code) || "invalid_tool_result"

    %{
      reason_code: reason,
      detail: %{
        expected_tool: "report_quality_findings",
        expected_calls: 1,
        correction: "请只调用指定工具一次并满足其参数契约。"
      },
      message: "原生工具响应不符合契约：#{reason}；请只调用 report_quality_findings 一次并满足其参数契约。"
    }
  end

  defp bind_findings(findings, request) do
    ids = Enum.map(findings, &String.trim(&1["quality_finding_id"]))
    duplicate_defects = duplicate_id_defects(ids)
    {bound, source_defects} = bind_source_findings(findings, request)
    defects = duplicate_defects ++ source_defects

    if defects == [] do
      {:ok, bound}
    else
      {:error,
       %{
         defect_count: length(defects),
         defect_reasons: defects |> Enum.map(&elem(&1, 1)) |> Enum.uniq() |> Enum.sort(),
         invalid_finding_ids:
           defects |> Enum.map(&elem(&1, 0)) |> Enum.reject(&(&1 == "")) |> Enum.uniq()
       }}
    end
  end

  defp duplicate_id_defects(ids) do
    ids
    |> Enum.frequencies()
    |> Enum.flat_map(fn
      {id, count} when count > 1 ->
        List.duplicate({id, "duplicate_quality_finding_id"}, count - 1)

      _ ->
        []
    end)
  end

  defp bind_source_findings(findings, request) do
    index = ProseEvidence.index(request.prose_text)

    {reversed_bound, reversed_defects} =
      Enum.reduce(findings, {[], []}, fn finding, {bound_acc, defect_acc} ->
        id = String.trim(to_string(finding["quality_finding_id"] || ""))

        case ProseEvidence.resolve_finding(
               finding,
               request.prose_text,
               index,
               request.form_candidates
             ) do
          {:ok, bound} ->
            {[bound | bound_acc], defect_acc}

          {:error, reasons} ->
            defects = Enum.map(reasons, &{id, to_string(&1)})
            {bound_acc, defects ++ defect_acc}
        end
      end)

    {Enum.reverse(reversed_bound), Enum.reverse(reversed_defects)}
  end

  defp map_get(map, key) when is_map(map), do: Map.get(map, key) || Map.get(map, to_string(key))
  defp map_get(_, _), do: nil

  defp provider_call_ref(result) when is_map(result) do
    Map.get(result, :provider_call_ref) || Map.get(result, "provider_call_ref")
  end

  # 评审角色专属任务说明（形式候选 + 章级节奏 + 其他维度）；两种渲染共用。
  defp review_tasks do
    """
    任务 A：局部形式候选的语义判定。
    operation.form_candidates 是待判定形式候选，空集合表示本次没有形式命中；不要自行虚构。
    形式候选只是召回信号，不是问题结论。这里必须区分机械重复与刻意排比、回环、咒语感、
    仪式感或情绪升级。只要原句在强度、意义、视角、动作后果或情绪上形成清晰递进，就不要
    输出 finding。只有重复没有形成上述递进、读感近似模板填充时，才输出
    quality_gate.style_fit / validator.sentence_rhythm_uniformity；关联形式候选时，将其已供应的
    candidate_id 填入 form_candidate_ref，并引用该候选范围内的原句。禁止把此类形式问题命名为“章节节奏”。

    任务 B：章节级叙事节奏独立评审。
    operation.pacing_context 是章节结构参照；未供应时不得输出 narrative_pacing_fit finding。
    authoring_task.scope.coverage 只有 chapter 才允许给章级结论；single 仅评审给定片段。
    operation.scene_units 是合法场次清单，finding 的 brief_field_refs 只能使用其中的 unit_id。
    operation.facts_context 是已供应的作品事实基线；没有该材料时不虚构设定约束。
    节奏是“实际叙事密度是否匹配本章结构功能”的相对判断，不是句长、句数、段落长度或对白
    数量统计。请对照章功能、情节推进、人物变化、信息释放、情绪目标和 hook，判断正文的
    事件密度、张力轨迹以及细写/概述选择是否匹配。只有存在具体错配且能引用正文原句时，
    才输出 quality_gate.pacing / validator.narrative_pacing_fit；影响整章时
    impact_scope/revision_scope 才可为 chapter。材料范围是片段时不得给章级节奏结论。

    其他评审维度：场景是否产生变化、情绪转向是否有触发、人物是否有明确目标与阻力、人物行动是否
    来自选择、转折是否导致后果、信息释放是否符合执行简述、实际读者效果是否偏离目标、对话是否
    服务冲突/潜台词、结尾是否留下继续阅读的驱动力（hook，且不是虚假承诺）、能力/境界/资源/代价
    与成长路径是否符合既有规则（不跳过必要铺垫、强度不失衡）。不要仅凭关键字命中就判失败。
    """
    |> String.trim()
  end

  # 输出契约与实际闭合 schema 同源；机械证据不代替文学判断。
  defp findings_contract do
    """
    输出契约（调用 report_quality_findings，不直接回复 JSON 文本）：
    工具参数必须包含 "findings" 数组（没有问题则为空数组）。每个 finding 必填：
    - "quality_finding_id"：稳定 finding 标识
    - "quality_gate_ref"：质量门 ref（如 quality_gate.character_logic / quality_gate.pacing）
    - "validator_ref"：validator ref（如 validator.scene_change / validator.emotional_transition）
    - "summary"：一句话说明问题
    - "reasoning"：说明为什么这些原句构成问题，不得只复述统计信号
    - "evidence_spans"：非空数组；每项仅含 {"text": 正文原句}。
      逐字复制本次 prose_text（保留内部换行、空格）；重复原句引用更长的实际原文以唯一定位。应用计算句段位置、字节偏移及来源，不提交这些坐标或 source_ref/source_turn_ref/source_type。
    - "impact_scope"：local | paragraph | chapter
    - "revision_scope"：local | paragraph | chapter；默认 local，只有问题确实覆盖段落或整章才能扩大
    - "confidence"：0~1 之间的小数
    可选字段：severity（info|warn|high）、action（warn|adoption_review|block|confirm）、
    form_candidate_ref（仅指本次 operation.form_candidates 中的 candidate_id；不是正文候选标识。普通文学发现省略）、brief_field_refs、suggested_revision（{"instruction": ...}）。
    字符串值内的换行必须写成 \\n 转义。
    """
    |> String.trim()
  end
end

defmodule NovelAgent.Test.Provider.SliceVerify do
  @moduledoc """
  Deterministic provider for local slice verification.

  It returns planner-compatible deterministic outputs so Tauri slice journeys
  can verify the product chain without depending on an external LLM or the
  echo-only stub.
  """

  @behaviour NovelAgent.Provider

  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.Result
  alias NovelAgent.Provider.StubChapterSummary
  alias NovelAgent.Provider.Usage
  alias NovelAgent.Test.Provider.SliceVerifyPendingRevision
  alias NovelAgent.Test.Provider.SliceVerifyQualityRevision
  alias NovelAgent.Test.Support.PendingDialogueInput
  alias NovelAgent.Test.WireToolFacts
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelTest.TestProviderPrompt

  @slow_work_switch_delay_ms 2_500
  @slow_work_switch_marker "SU02SLOW"
  # AU-12 档案并发读取：让一次普通对话 turn 故意慢，使外部 driver 能在执行期间打开作品档案。
  # 仅 test-support 慢延迟（不改生产 provider runtime），产出普通回复、不触发 slow_work_switch 语义。
  @archive_slow_delay_ms 6_000
  @archive_slow_marker "AU12SLOW"
  @agent_cancel_slow_delay_ms 3_000
  @agent_cancel_slow_marker "UA01CP6SLOW"
  @author_reasoning_chunk_delay_ms 25
  @garbage_json_marker "AU01GARBAGE"
  @invalid_frame_marker "AU01BADFRAME"
  @malformed_candidates_marker "AU02BADCANDIDATES"
  @candidate_context_marker "AU02CTX"
  @tool_failure_marker "AU04FAILTOOL"
  @provider_failure_marker "UA01PROVIDERFAIL"
  @awaiting_author_steer_marker "UA01AWAITSTEER"
  # B17 真实页面短验收：仅测试替身按 harness env 注入正文超时；作者缩小范围后，
  # 以当前任务显式绑定的作者原话判定恢复，不依赖派生简报或历史字面命中。
  @writer_timeout_env "SLICE_VERIFY_WRITER_TIMEOUT"
  # B71 质量卡修订真实页面：仅测试替身读取 harness env，令当前 quality_finding 局部修订的
  # 首轮原生响应故意缺少 items；后续请求只有在同一 operation 历史里看到该调用已 failed
  # validation（provider_response_invalid）后才返回合法修订。默认关闭，且不识别 slice id/turn/时间。

  # R06 原生使命纠错验收：只有脚本显式启用时，当前使命先拒收、再依原生失败回执纠正。
  # 不设计数器，不读取 slice/turn 标记；默认仍是合法使命。
  @mission_correction_env "SLICE_VERIFY_MISSION_CORRECTION"
  # B71 失败历史正式负例：仅 test-support 在显式 env + 作者文本标记同时出现时，
  # 把已唯一选中的合法目标替换为受控非法 ref，使真实 Gateway 仍走
  # target_not_available 的两次判断失败路径；正常场景不命中。
  @pending_invalid_ref_env "SLICE_VERIFY_PENDING_INVALID_REF"
  @pending_invalid_ref_marker "B71_INVALID_PENDING_REF"
  @pending_invalid_ref "artifact:b71-explicit-invalid-target"
  @specialized_tools ~w(submit_tentative_artifact report_quality_findings agent_plan_draft agent_plan_revision chapter_mission planning_mission)
  # B23/B31 只读计划场景：仅测试替身读取 harness env 和作者标记。
  # 判断入口发出只读计划；同轮真实查询结果返回后询问下一步，不重复计划。
  # 独立计划运行时仍可用只读起草/修订测试耗尽边界，作者补充后才追加产出步。
  # 不读取脚本进度或 slice id；env 关闭时不进入该分支。
  @plan_exhaust_env "SLICE_VERIFY_PLAN_EXHAUST"
  @plan_exhaust_marker "UA01PLANEXHAUST"
  @plan_exhaust_steer_marker "按已核对结果先出方案"
  # B24 CP3 真实页面场景（判断循环内部翼全章可读）：仅当作者请求同时点名本场景
  # 章标题与「全章/核对/重复」措辞时启用。寻址必须复制判断 prompt 章节索引里的
  # 唯一 chapter_ref（seed 故意放了一章同名标题——标题查询只会歧义）；续读 query
  # 来自 canonical 观察的 coverage.chapter_ref 与 next_offset，不解析正文里的查询文字。
  @full_read_chapter_title "灰烬中的手印"
  @full_read_request_probes ["全章", "核对", "重复"]
  @full_read_last_page_anchor_marker "末页锚点"

  defstruct []

  # test-support 确定性 fixture 入口（不是 Provider behaviour callback）。
  # execute/5 与它共用 run_fixture，不存在第二套执行语义；application 测试当前
  # 直接调它取确定性 Result，迁移调用点后随行为测试收敛删除。
  @doc false
  def complete(state, model, prompt, params) do
    run_fixture(state, model, prompt, params, nil)
  end

  # 单次 fixture 执行与记录的唯一路径：fixture 入口与 execute/5 都从这里进出，
  # 一次调用只写一条同次请求/响应配对。直接 fixture 没有执行 ctx，引用保持未绑定。
  defp run_fixture(state, model, prompt, params, ctx) do
    prompt_text = prompt_text(prompt)

    result =
      case SliceVerifyQualityRevision.transport_failure(prompt, ctx) do
        nil ->
          case author_behavior_result(prompt, prompt_text) do
            nil -> complete_core(state, model, prompt, params, prompt_text)
            {:ok, result} -> {:ok, result}
          end

        failure ->
          failure
      end

    # 仅 test/support：所有分支统一留同次 prompt 字节与真实结果，author-behavior 的
    # supplied 判定不能只看页面输入或产品自报。日志目录只由外部 harness 注入。
    record_exchange(prompt_text, prompt, model, params, ctx, result)
    result
  end

  # B70/B73：corpus-aware 确定性分支（仅当 harness 设置 AUTHOR_BEHAVIOR_CORPUS_JSON）。
  # 命中冻结表达时只返回 fixture 声明的 reply/ask_author/execute 刺激；
  # 不写产品事实，不改变其它 prompt 的既有替身路径。产品 runtime 不读取该 env。
  defp complete_core(_state, _model, prompt, _params, prompt_text) do
    maybe_delay_su02_slow_work_switch(prompt_text)
    maybe_delay_archive_slow(prompt_text)
    maybe_delay_agent_cancel(prompt_text)

    with :ok <- maybe_fail_provider_execution_prompt(prompt_text),
         :ok <- maybe_fail_tool_failure_prompt(prompt),
         :ok <- maybe_fail_summary_prompt(prompt_text),
         :ok <- maybe_fail_writer_timeout_prompt(prompt) do
      maybe_fail_plan_draft_prompt(prompt_text)
    end
    |> case do
      :ok ->
        {:ok, response_result(prompt, prompt_text)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @author_behavior_env "AUTHOR_BEHAVIOR_CORPUS_JSON"

  # 刺激源与判据独立（external acceptance design §196）：只读 fixtures.yml 导出的
  # “表达→最小动作”映射，不读 case expected/oracle；判卷由 author_behavior oracle 独立完成。
  defp author_behavior_result(prompt, prompt_text) do
    material = PendingDialogueInput.material_text(prompt, prompt_text)

    match_text =
      if judgment_prompt?(prompt, prompt_text),
        do: judgment_author_input(prompt),
        else: prompt_text

    with path when is_binary(path) and path != "" <- System.get_env(@author_behavior_env),
         fixtures when is_list(fixtures) and fixtures != [] <- author_behavior_fixtures(path),
         %{"action" => _action} = fixture <-
           Enum.find(fixtures, fn entry -> String.contains?(match_text, entry["expression"]) end) do
      cond do
        judgment_prompt?(prompt, prompt_text) ->
          author_behavior_stimulus(fixture, prompt)

        profile_routing_prompt?(prompt_text) ->
          author_behavior_profile_stimulus(fixture, material)

        true ->
          nil
      end
    else
      _ -> nil
    end
  end

  defp author_behavior_stimulus(%{"action" => "reply"} = fixture, _prompt_text) do
    text = Map.get(fixture, "reply_text", "（B70 确定性语料回放）已按当前作品事实处理，本轮不写作品事实。")
    {:ok, Result.new(text)}
  end

  defp author_behavior_stimulus(%{"action" => "ask_author"}, _prompt_text) do
    {:ok,
     Result.new("", nil,
       tool_calls: [
         %{
           id: "tool-b70-ask-author",
           name: "ask_author",
           arguments: %{
             "question" => "请具体说明要处理的作品对象、章节与期望结果；我会按真实目标继续。",
             "options" => []
           }
         }
       ]
     )}
  end

  defp author_behavior_stimulus(
         %{"action" => "execute", "capability" => capability} = fixture,
         prompt_text
       ) do
    expression = Map.fetch!(fixture, "expression")

    arguments = %{
      "action" => "execute",
      "capability" => capability,
      "dialogue_goal" => Map.get(fixture, "dialogue_goal", expression)
    }

    arguments =
      if capability == "world_building",
        do:
          Map.put(
            arguments,
            "artifact_type",
            Map.get(fixture, "artifact_type") || fixture_world_artifact_type(expression)
          ),
        else: arguments

    arguments =
      if capability == "prose_writing" do
        {intent, _, raw} = prose_plan_authoring_coordinate(expression, [])

        Map.merge(arguments, %{
          "authoring_intent" => intent,
          "requested_chapter_raw" => raw,
          "target_word_count" => author_target_word_count(expression)
        })
      else
        arguments
      end

    {:ok,
     Result.new("我会按本轮要求生成待采纳候选，供你审阅后决定是否保存。", nil,
       tool_calls: [
         %{
           id: "tool-b73-execute",
           name: "judgment_decision",
           arguments:
             author_behavior_pending_arguments(arguments, fixture, prompt_text, capability)
         }
       ]
     )}
  end

  defp author_behavior_stimulus(_fixture, _prompt_text), do: nil

  defp author_behavior_pending_arguments(arguments, fixture, prompt_text, capability)
       when capability in ["revise_pending_artifact", "discard_pending_artifact"] do
    role = Map.get(fixture, "target_role", "original")

    target =
      prompt_text
      |> PendingDialogueInput.candidates()
      |> Enum.find(fn entry ->
        if role == "revision",
          do: not is_nil(entry.revision_of),
          else: is_nil(entry.revision_of)
      end)

    Map.put(arguments, "pending_artifact_ref", target && target.ref)
  end

  defp author_behavior_pending_arguments(arguments, _fixture, _prompt_text, _capability),
    do: arguments

  defp author_behavior_profile_stimulus(
         %{"action" => "execute", "capability" => capability},
         prompt_text
       ) do
    profile_ref =
      case capability do
        "prose_writing" -> "prose_drafting_with_quality_v1"
        "world_building" -> "world_building_with_context_v1"
        _ -> nil
      end

    if profile_ref do
      response =
        profile_route_response(
          profile_ref,
          "按本轮确定性 execute 刺激保持能力与后续工作流一致。",
          ["author_behavior_fixture_capability"],
          prompt_text
        )

      {:ok, Result.new(Jason.encode!(response))}
    end
  end

  defp author_behavior_profile_stimulus(_fixture, _prompt_text), do: nil

  defp author_behavior_fixtures(path) do
    case File.read(path) do
      {:ok, raw} ->
        case Jason.decode(raw) do
          {:ok, %{"fixtures" => fixtures}} when is_list(fixtures) -> fixtures
          _ -> []
        end

      _ ->
        []
    end
  end

  @impl true
  def execute(state, model, prompt, params, ctx) do
    initial_events = AdapterExecution.initial_events(ctx)
    AdapterExecution.emit_events(ctx, initial_events, :running)

    case run_fixture(state, model, prompt, params, ctx) do
      {:ok, %Result{content: content} = result} ->
        chunk_events =
          AdapterExecution.text_chunk_events(ctx, content, length(initial_events) + 1)

        emit_chunk_events(ctx, chunk_events)

        {:ok, result}
        |> AdapterExecution.materialize_result(
          ctx,
          initial_events: initial_events ++ chunk_events,
          emit: :terminal
        )

      {:error, reason} ->
        {:error, reason}
        |> AdapterExecution.materialize_result(ctx,
          initial_events: initial_events,
          emit: :terminal
        )
    end
  end

  # B71 R2 预览页面证据：仅 test-support harness 使用的确定性结果入口。
  # 返回与 execute/5 相同的结果事实，但不发事件、不做生命周期物化——事件发送与
  # 传输由调用方按真实链路负责（StreamingSliceVerify 经 OpenAI-compatible SSE）。
  @doc false
  def fixture_result(state, model, prompt, params, ctx) do
    run_fixture(state, model, prompt, params, ctx)
  end

  @impl true
  def health_check(_state), do: :ok

  @impl true
  def name, do: "slice_verify"

  @doc false
  # 测试替身模拟真实 provider 的模型目录：设置页需要选中模型后才能保存，
  # 生产前端不感知测试替身（无 stub/slice_verify 特判）。仅 test-support。
  @impl true
  def list_models(_state) do
    {:ok, [%{id: "slice-verify", label: "本地模型"}]}
  end

  # 确定性 slice 验证替身：模拟完整 AgentRun 传输形态（原生多轮/工具/流式/usage），
  # 不是真实 provider 传输，不得据此签真实模型或传输证据。
  @impl true
  def capabilities(_state) do
    %{
      native_multi_turn: true,
      tool_calls: true,
      tool_results: true,
      streaming: true,
      structured_output: true,
      usage: true
    }
  end

  @impl true
  def projection_target(_state), do: "chat_completions"

  defp emit_chunk_events(ctx, events) do
    Enum.each(events, fn event ->
      AdapterExecution.emit_events(ctx, [event], :running)
      maybe_delay_author_reasoning_chunk(ctx, event)
    end)
  end

  defp maybe_delay_author_reasoning_chunk(ctx, event) do
    if (Map.get(ctx, :purpose) in [:author_reasoning, "author_reasoning"] or
          ctx[:content_visibility] == :author) and
         is_binary(event.payload[:author_narrative_delta]) do
      Process.sleep(@author_reasoning_chunk_delay_ms)
    end
  end

  defp plan_prompt?(prompt) do
    String.contains?(prompt, "plan_goal_summary") or String.contains?(prompt, "proposed_actions")
  end

  defp agent_next_step_decision_prompt?(prompt) do
    String.contains?(prompt, "AgentRun 下一步规划器")
  end

  defp agent_plan_draft_prompt?(prompt) do
    String.contains?(prompt, "AgentRun 计划起草器")
  end

  defp agent_plan_revision_prompt?(prompt) do
    String.contains?(prompt, "AgentRun 计划修订器")
  end

  defp profile_routing_prompt?(prompt) do
    String.contains?(prompt, "AgentRun profile router") and
      String.contains?(prompt, "\"profile_ref\"")
  end

  defp creative_items_prompt?(prompt) do
    String.contains?(prompt, "JSON 数组") and String.contains?(prompt, "artifact_type：")
  end

  defp fact_inventory_prompt?(prompt) do
    String.contains?(prompt, "小说设定盘点助手") and
      String.contains?(prompt, "\"artifact_type\"") and
      String.contains?(prompt, "正文摘录")
  end

  defp tool_narration_prompt?(prompt) do
    String.contains?(prompt, "## 工具执行结果") and
      String.contains?(prompt, "请用 1-2 句自然中文")
  end

  defp maybe_fail_tool_failure_prompt(prompt) do
    if tool_failure_prompt?(TestProviderPrompt.operation_text(prompt)) and
         WireToolFacts.active_tool_name(prompt) == "submit_tentative_artifact" do
      {:error,
       %{
         type: :provider_error,
         message: "AU04FAILTOOL fixture provider failure"
       }}
    else
      :ok
    end
  end

  # 豁免内部机械准备类调用（路由/决策/计划起草/修订）：失败标记的设计缝是
  # 对话自身的回应（frame）调用——「作者消息正常进入运行，创作引擎调用失败，
  # 被吸收为安全回复」。路由是 Order 62 引入的 run 内第一调用，同类豁免。
  # D3：摘要生成定向失败注入——正文含 D3SUMFAIL（经章标题→创作主语进正文第二句）时
  # 仅摘要调用失败，writer/评审不受影响；断供自愈场景以此制造缺口。
  defp maybe_fail_summary_prompt(prompt_text) do
    if StubChapterSummary.prompt?(prompt_text) and String.contains?(prompt_text, "D3SUMFAIL") and
         not :persistent_term.get({__MODULE__, :d3_summary_failed_once}, false) do
      # 一次性失败（瞬态故障语义）：正文里的标记是永久的，若每次都失败，补做也会
      # 永远失败——真实病像（思考模型超时/退化）本就是瞬态的，补做正是它的解药。
      :persistent_term.put({__MODULE__, :d3_summary_failed_once}, true)
      {:error, %{type: :provider_error, message: "D3SUMFAIL summary generation failure"}}
    else
      :ok
    end
  end

  # D4：计划起草定向一次性失败（瞬态语义，D3 判例）——用户消息带 D4PLANFAIL 时
  # agent_plan_draft 首调失败、重试成功；其余调用族不受影响。
  defp maybe_fail_plan_draft_prompt(prompt_text) do
    if agent_plan_draft_prompt?(prompt_text) and String.contains?(prompt_text, "D4PLANFAIL") and
         not :persistent_term.get({__MODULE__, :d4_plan_failed_once}, false) do
      :persistent_term.put({__MODULE__, :d4_plan_failed_once}, true)
      {:error, %{type: :timeout, message: "D4PLANFAIL transient planner failure"}}
    else
      :ok
    end
  end

  defp maybe_fail_provider_execution_prompt(prompt_text) do
    if String.contains?(prompt_text, @provider_failure_marker) and
         not profile_routing_prompt?(prompt_text) and
         not agent_next_step_decision_prompt?(prompt_text) and
         not agent_plan_draft_prompt?(prompt_text) and
         not agent_plan_revision_prompt?(prompt_text) do
      {:error,
       %{
         type: :provider_error,
         message: "UA01PROVIDERFAIL raw provider failure payload"
       }}
    else
      :ok
    end
  end

  defp usage_for(prompt_text, content) do
    input_tokens = prompt_text |> TestProviderPrompt.text() |> String.length() |> div(8) |> max(1)
    output_tokens = content |> String.length() |> div(6) |> max(1)

    Usage.new(input_tokens, output_tokens, "slice-verify-model", 0)
  end

  @quality_eval_fail_marker "VS00EEVALFAIL"
  # 中文降级标记：放进章节摘要时不会被 opening_body 的随机标识符回显（random_identifier_tokens
  # 只取字母数字混合 token），因此能进入 evaluator prompt 触发降级，却不污染用户可见正文。
  @quality_eval_fail_marker_cn "评审故障演练"

  defp quality_evaluator_prompt?(prompt) do
    String.contains?(prompt, "质量评审") and String.contains?(prompt, "findings")
  end

  # 默认空 findings（评审完成、无语义问题）；形式分析器召回 action-beat 候选时，由本
  # test-support evaluator 确认为机械重复；prompt 含 fail-marker 时返回非法 JSON →
  # evaluator 两次解析失败 → review_status unavailable（复现诚实降级）。
  defp quality_evaluator_response(prompt) do
    if String.contains?(prompt, @quality_eval_fail_marker) or
         String.contains?(prompt, @quality_eval_fail_marker_cn) do
      "evaluator 故意返回的非 JSON 文本 #{@quality_eval_fail_marker}"
    else
      Jason.encode!(%{"findings" => List.wrap(quality_evaluator_finding(prompt))})
    end
  end

  defp quality_evaluator_finding(prompt) do
    cond do
      # 判断②改进闭环（CP3b）：writer 修正稿带修正指纹——复评放行（确定性改进语义）。
      String.contains?(prompt, "已为规则变化补上对应代价") ->
        nil

      quality_confirm_prompt?(prompt) ->
        %{
          "quality_finding_id" => "qf_slice_rule_conflict",
          "quality_gate_ref" => "quality_gate.rule_consistency",
          "validator_ref" => "slice_verify.rule_conflict_confirm",
          "severity" => "high",
          "action" => "confirm",
          "summary" => "正文包含违反既有规则且需要作者确认的设定变化。",
          "reasoning" => "正文明确取消了已确认规则要求的代价。",
          "evidence_spans" => [
            %{
              "text" => "无需代价，违反既有规则",
              "sentence_start" => 1,
              "sentence_end" => 1
            }
          ],
          "impact_scope" => "paragraph",
          "revision_scope" => "paragraph",
          "brief_field_refs" => [],
          "confidence" => 0.91,
          "suggested_revision" => %{"instruction" => "补回规则代价或交由作者确认。"}
        }

      intentional_rhetoric_candidate_prompt?(prompt) ->
        nil

      narrative_pacing_mismatch_prompt?(prompt) ->
        %{
          "quality_finding_id" => "qf_slice_narrative_pacing",
          "quality_gate_ref" => "quality_gate.pacing",
          "validator_ref" => "validator.narrative_pacing_fit",
          "severity" => "warn",
          "action" => "adoption_review",
          "summary" => "本章承担主线推进，但正文停留在静态环境与重复动作，缺少计划要求的证据争夺。",
          "reasoning" => "章节方向要求夺回黑账证据并推动主线；正文四句都没有发生选择、阻力、信息释放或局面变化，实际叙事密度与章功能不匹配。",
          "evidence_spans" => [
            %{
              "text" => narrative_pacing_mismatch_body(),
              "sentence_start" => 1,
              "sentence_end" => 4
            }
          ],
          "impact_scope" => "chapter",
          "revision_scope" => "chapter",
          "brief_field_refs" => [
            "chapter_direction.chapter_role",
            "chapter_direction.plot_progress",
            "reader_effect_brief"
          ],
          "confidence" => 0.9,
          "suggested_revision" => %{
            "instruction" => "重排整章，使证据争夺、人物选择和信息释放形成可见推进。"
          }
        }

      mechanical_form_candidate_prompt?(prompt) ->
        # B11D（质量场粒度）：指向本章计划第 2 场（矿区撤退）的情绪迁移；
        # 服务端按 brief scene_N 白名单归因，不采信自造场 id。
        form_finding(
          prompt,
          "quality_gate.style_fit",
          {"连续动作句使用相同句首和标点骨架，且没有形成强度或后果递进。", "这些句子都只陈述一个动作；重复没有承担排比、仪式感或情绪升级功能。"},
          {"他猛地侧身。\n他一刀劈下。\n他反手格挡。", 1, 3},
          ["scene_2.emotion_transition"],
          "只改命中句段，让动作在风险、后果或视角上形成递进。"
        )

      Enum.all?(
        [
          "detector.sentence_structure_uniformity",
          "\"candidate_id\":",
          "巷口封锁",
          "编号对上",
          filler_line(1),
          filler_line(11)
        ],
        &String.contains?(prompt, &1)
      ) ->
        # WR01 的实际形式候选；未知类别保留为结构值，交由现质量卡投影作者标签。
        form_finding(
          prompt,
          "quality_gate.prose_surface",
          {"连续十一句只改变阵纹编号，动作和感受没有递进。", "第 6–16 句反复停步、描摹刻痕、记住岔路，未增加新的阻力、发现或行动后果。"},
          {Enum.map_join(1..11, "\n", &filler_line/1), 6, 16},
          [],
          "压缩重复停步描摹的句子，让新的线索或阻力推动场景。"
        )

      true ->
        nil
    end
  end

  defp form_finding(prompt, gate, {summary, reasoning}, {text, first, last}, refs, instruction) do
    candidate_id = form_candidate_id(prompt)

    %{
      "quality_finding_id" => "qf_#{candidate_id}",
      "candidate_id" => candidate_id,
      "quality_gate_ref" => gate,
      "validator_ref" => "validator.sentence_rhythm_uniformity",
      "severity" => "warn",
      "action" => "warn",
      "summary" => summary,
      "reasoning" => reasoning,
      "evidence_spans" => [%{"text" => text, "sentence_start" => first, "sentence_end" => last}],
      "impact_scope" => "local",
      "revision_scope" => "local",
      "brief_field_refs" => refs,
      "confidence" => 0.88,
      "suggested_revision" => %{"instruction" => instruction}
    }
  end

  defp mechanical_form_candidate_prompt?(prompt) do
    String.contains?(prompt, "detector.sentence_structure_uniformity") and
      String.contains?(prompt, "他猛地侧身")
  end

  defp intentional_rhetoric_candidate_prompt?(prompt) do
    String.contains?(prompt, "刻意排比演练") and
      String.contains?(prompt, "detector.sentence_structure_uniformity") and
      String.contains?(prompt, "他要活着")
  end

  defp narrative_pacing_mismatch_prompt?(prompt) do
    String.contains?(prompt, "章节节奏错配演练") and
      String.contains?(prompt, "\"chapter_role\":\"主线推进章\"") and
      String.contains?(prompt, "雨落在窗沿")
  end

  defp form_candidate_id(prompt) do
    case Regex.run(~r/"candidate_id":"([^"]+)"/u, prompt) do
      [_, candidate_id] -> candidate_id
      _ -> "fc_slice_action"
    end
  end

  defp quality_confirm_prompt?(prompt) do
    String.contains?(prompt, "无需代价") and String.contains?(prompt, "违反既有规则")
  end

  defp invalid_quality_revision_result(scope, arguments) do
    Result.new("", usage_for(scope, ""),
      tool_calls: [
        %{
          id: "native-submit_tentative_artifact",
          name: "submit_tentative_artifact",
          arguments: arguments
        }
      ]
    )
  end

  defp response_result(prompt, prompt_text) do
    case current_specialized_tool(prompt) do
      nil ->
        general_response_result(prompt, prompt_text)

      tool ->
        specialized_response_result(
          tool,
          TestProviderPrompt.operation_text(prompt),
          prompt
        )
    end
  end

  # 判断工具目录也可包含计划提案；只有本次单工具目录或显式具名选择才切换专业阶段。
  defp current_specialized_tool(prompt) do
    case WireToolFacts.active_tool_name(prompt) do
      name when name in @specialized_tools -> name
      _ -> nil
    end
  end

  defp specialized_response_result(tool, text, prompt)

  defp specialized_response_result("agent_plan_draft", _text, prompt),
    do: agent_plan_draft_result(prompt)

  defp specialized_response_result("agent_plan_revision", _text, prompt),
    do: agent_plan_revision_result(prompt)

  defp specialized_response_result("submit_tentative_artifact", text, prompt) do
    # 首操作保留 Base（其中可能有排版/修订纪律），但质量修订的材料必须取当前 scope；
    # 首操作历史里可能还带着源 writer 的 scope，不能用更早的锚点取原正文。
    #
    # 2026-11-06 裁决 A：修订纪律/输出契约位于 canonical system 前缀，识别条件必须读
    # 完整请求文本（text 只是当前操作材料）；内容生成仍以当前操作材料为准。
    # 识别只看 system 规则 + 当前操作材料：完整历史 messages 里可能带着更早阶段的
    # 计划/scope，不能被误认成本阶段请求。
    recognized = recognition_text(prompt, text)

    case SliceVerifyQualityRevision.rejection(prompt) do
      arguments when is_map(arguments) ->
        invalid_quality_revision_result(text, arguments)

      nil ->
        content =
          if SliceVerifyQualityRevision.matches?(prompt) do
            quality_revision_items(prompt)
          else
            creative_items_response(recognized, prompt)
          end

        native_tool_result(text, "submit_tentative_artifact", content)
    end
  end

  defp specialized_response_result("report_quality_findings", text, _prompt),
    do: native_tool_result(text, "report_quality_findings", quality_evaluator_response(text))

  defp specialized_response_result(tool, _text, prompt), do: mission_result(tool, prompt)

  # 2026-11-06 裁决 A：角色规则/输出协议进入 canonical system 前缀；识别条件 =
  # system 前缀 + 当前操作材料（不含历史 messages 的旧阶段材料）。
  defp recognition_text(%NovelCommon.RequestIR{} = ir, text) do
    Projection.system_text(ir.system) <> "\n\n" <> text
  end

  defp recognition_text(_prompt, text), do: text

  defp general_response_result(prompt, prompt_text) do
    cond do
      continuation_prompt?(prompt, prompt_text) ->
        continuation_result(prompt, prompt_text)

      judgment_prompt?(prompt, prompt_text) ->
        judgment_result(prompt, prompt_text)

      StubChapterSummary.prompt?(prompt_text) ->
        Result.new(StubChapterSummary.body(prompt_text))

      true ->
        non_judgment_response_result(prompt, prompt_text)
    end
  end

  # VS-00F CP1（AU-13）+ B27 CP3d：章摘要确定性四栏唯一真源在
  # `NovelAgent.Provider.StubChapterSummary`（stub 与 SliceVerify 共用，避免双份漂移）。
  # 判断①：无工具回复使用 content；工具回复的作者说明只在原生参数中。
  defp judgment_result(prompt, prompt_text) do
    # 统一当前材料视图：只带当前 scope（或本轮无 scope 请求）与当前作者原话，
    # 不再把扁平历史传给后续意图/目标逻辑，避免旧 scope 或作者引用 JSON 被当授权。
    #
    material = PendingDialogueInput.material_text(prompt, prompt_text)
    input = PendingDialogueInput.author_text(prompt)
    ir = request_ir(prompt)

    cond do
      plan_protocol_mode(input) != nil ->
        plan_protocol_judgment(input)

      # 只读计划按本轮真实查询返回收束，不能被目录问答抢占或无限重发。
      plan_exhaust_plan_verdict?(prompt) ->
        plan_exhaust_judgment_result(material, ir)

      explicit_compound_plan?(input, prompt) ->
        "judgment_plan_v1"
        |> agent_plan_draft_packet_for_fixture(prompt)
        |> native_plan_draft_result()

      chapter_directory_request?(prompt) ->
        judgment_explore_decision_result(material, %{
          "tool" => "archive_read",
          "query" => "chapters"
        })

      memory_recall_fixture?(input) ->
        case memory_recall_answer(ir, input) do
          nil -> regular_judgment_result(material, ir)
          summary -> Result.new(summary, nil)
        end

      true ->
        judgment_result_cond(material, input, ir)
    end
  end

  defp plan_exhaust_judgment_result(material, ir) do
    if plan_exhaust_reads_returned?(ir) do
      Result.new("", nil,
        tool_calls: [
          %{
            name: "ask_author",
            arguments: %{
              question: "这轮只读查询已经返回，目前尚未生成大纲或角色状态修改候选。请确认先补充章节材料，还是先确定要调整的情节与主角变化？",
              options: []
            }
          }
        ]
      )
    else
      regular_judgment_result(material, ir)
    end
  end

  defp plan_exhaust_reads_returned?(ir) do
    reads =
      plan_exhaust_readonly_packet(:draft).steps
      |> Enum.filter(&Map.has_key?(&1, :exploration_query))

    observations = current_observations(ir)

    reads != [] and
      Enum.all?(reads, fn step ->
        Enum.any?(observations, &plan_read_returned?(&1, step))
      end)
  end

  defp plan_read_returned?(observation, step) do
    case observation[:content] do
      %{"tool" => tool, "query" => query} ->
        tool == step.target_tool_ref and query == step.exploration_query

      _ ->
        false
    end
  end

  defp judgment_result_cond(prompt_text, input, ir) do
    # B71：先识别“登记作者原文/处理现有候选”这类明确操作，再识别内容里的
    # 角色/设定等名词；否则“存档为作品设定：主角……”会被 character_design 抢走。
    source = ir || prompt_text

    if registration_or_candidate_handling_request?(source) do
      regular_judgment_result(prompt_text, ir)
    else
      judgment_result_cond_without_registration(prompt_text, input, ir, source)
    end
  end

  defp judgment_result_cond_without_registration(prompt_text, input, ir, source) do
    cond do
      # B30 CP4：结构维护意图直接产出 execute/ask_author（不经过 generic 叙事覆盖，
      # 澄清问题保留具体卷号/当前卷数）；B28/Q1c 不命中该意图。
      chapter_structure_prompt?(source) ->
        judgment_chapter_structure_result(source)

      String.contains?(input, "把已有角色的叙事身份从配角改为主角") ->
        narrative = "当前工具没有修改已有角色主档案叙事身份的能力；角色演化只写演化记录，不能代替身份修改。可以先讨论调整方案，原档案保持不变。"

        Result.new(narrative, nil,
          tool_calls: [
            %{
              name: "report_capability_gap",
              arguments: %{
                dialogue_goal: input,
                missing_effect: "修改已有角色主档案的叙事身份"
              }
            }
          ]
        )

      String.contains?(input, "结尾有两个方向，先让我选择") ->
        Result.new("", nil,
          tool_calls: [
            %{
              name: "ask_author",
              arguments: %{
                question: "结尾要保留悬念，还是当章收束？",
                options: [
                  %{value: "keep", label: "保留悬念", recommended: true},
                  %{value: "close", label: "当章收束"},
                  %{value: "custom", label: "自行补充", kind: "free_text"}
                ]
              }
            }
          ]
        )

      String.contains?(input, "结尾还没想清楚，请先问我一个问题") ->
        Result.new("", nil,
          tool_calls: [
            %{
              name: "ask_author",
              arguments: %{
                question: "你希望读者在结尾留下怎样的感受？",
                options: []
              }
            }
          ]
        )

      # B29 CP4：已有角色叙事身份修订 → 绑定唯一 character_ref（候选由产品生成）。
      character_profile_arguments(source) != nil ->
        judgment_character_profile_result(source)

      # 身份问答先显式读目录；未观察不等于角色为空。
      protagonist_question_prompt?(prompt_text) ->
        protagonist_question_result(source, ir)

      # AU09：设计/创建新角色（含「帮我设计一个主角…」）→ execute character_design；
      # B29 已有角色修订分支先匹配，protagonist 查询分支先匹配，设计新角色不抢。
      character_design_request_prompt?(prompt_text) ->
        judgment_character_design_result(prompt_text)

      true ->
        chapter_revision_or_b34_judgment_result(prompt_text, input, ir, source)
    end
  end

  defp protagonist_question_result(source, ir) do
    if is_nil(character_index_from_prompt(source)) and explore_context?("", ir, "archive_read") do
      judgment_explore_decision_result(source, %{
        "tool" => "archive_read",
        "query" => "characters"
      })
    else
      Result.new(character_role_answer(source), nil)
    end
  end

  # B26：三种模型计划响应仅由外部验收替身提供，产品不识别这些措辞。
  defp plan_protocol_mode(text) do
    Enum.find(["同批计划", "另行起草计划", "先核对再补齐计划"], &String.contains?(text, &1))
  end

  defp plan_protocol_judgment(input) do
    stage = if plan_protocol_mode(input) == "先核对再补齐计划", do: :short, else: :complete
    stage |> plan_protocol_packet() |> native_plan_draft_result()
  end

  # 明确复合计划使用既有多阶段裁决；不能被某个单领域的 fixture 抢占。
  defp explicit_compound_plan?(input, prompt) do
    String.contains?(input, "计划") and multi_stage_plan_text?(String.downcase(input)) and
      not registration_or_candidate_handling_request?(prompt) and
      match?({"plan", nil, false}, judgment_verdict(prompt, prompt))
  end

  defp native_plan_draft_result(packet, usage \\ nil),
    do: Result.new("", usage, tool_calls: [agent_plan_tool_call("agent_plan_draft", packet)])

  defp plan_protocol_packet(stage) do
    context =
      plan_step("context_assemble", "explore", "核对已有作品材料。", ["context_observation_created"])

    creative = [
      plan_step("character_design", "act", "提出角色设计候选。", ["tentative_character_created"]),
      plan_step("world_building", "act", "围绕角色提出世界设定候选。", ["tentative_setting_created"])
      |> Map.put(:artifact_type, "world_setting")
    ]

    %{
      reasoning: "先核对作品材料，再设计角色和相关世界设定，全部产出留待作者采纳。",
      steps: if(stage == :short, do: [context], else: [context | creative]),
      reason_codes: [if(stage == :revision, do: "agent_plan_revised", else: "agent_plan_drafted")]
    }
  end

  # B28 T4：明确针对已保存章节的修订意图，但同份可见目录没有章目标
  # （空作品/无 accepted 正文）→ 直接 ask_author 具体缺正文，不降成新写作；
  # 其余意图仍走既有 B34/generic 分支。
  defp chapter_revision_or_b34_judgment_result(prompt_text, input, ir, source) do
    if chapter_revision_missing_target?(source) do
      judgment_chapter_revision_missing_target_result()
    else
      b34_or_regular_judgment_result(prompt_text, input, ir, source)
    end
  end

  # B34 CP1/CP2 分支拆出，避免 judgment_result_cond 复杂度过高；仍保持
  # 既有 B28/B29/B30/AU09 分支优先级在前、generic regular 在最后。
  defp b34_or_regular_judgment_result(prompt_text, input, ir, source) do
    cond do
      # B34 CP1/CP2：真实 stage 语料高频/高风险意图的确定性 fixture（保持既有分支优先级；
      # 这些分支只消费 prompt 内可见事实，不引入产品协议字段）。
      progress_query_prompt?(input) ->
        judgment_progress_query_result(source)

      work_setup_prompt?(source, input) ->
        judgment_work_setup_result(input)

      world_foreshadow_discussion_prompt?(input) ->
        Result.new(
          "这轮只讨论设定/伏笔的合理性与边界，不生成候选、不写入作品事实；" <>
            "如果要把它保存为世界规则或设定候选，请明确说“保存/采纳这个设定”。",
          nil
        )

      world_foreshadow_adopt_prompt?(input) ->
        judgment_world_foreshadow_adopt_result(input)

      discussion_prompt?(input) ->
        Result.new(discussion_reply(input), nil)

      delegation_noise_prompt?(input) ->
        Result.new(
          "收到，这轮不自动执行或采纳；如果要继续，请指出具体动作（写哪一章、设计什么角色、改哪段）。",
          nil
        )

      # B37 CP5 deterministic fixture：作者对 author_question options 的回复
      # （保留悬念）→ 继续写第01章正文，供 dry-run 断言「1 次回复→prose 候选→采纳」。
      # 只服务该测试路径；旧分支优先级不变。
      String.contains?(input, "保留悬念") ->
        judgment_author_question_choice_prose_result(prompt_text)

      true ->
        regular_judgment_result(prompt_text, ir)
    end
  end

  defp judgment_author_question_choice_prose_result(_prompt_text) do
    chapter = "第01章：底层灵气账单"

    Result.new(
      "按你选择的“保留悬念”继续写#{chapter}正文。",
      nil,
      tool_calls: [
        %{
          "id" => "call_judgment_decision",
          "name" => "judgment_decision",
          "arguments" => %{
            "action" => "execute",
            "capability" => "prose_writing",
            "authoring_intent" => "continuation",
            "requested_chapter_raw" => "第01章",
            "dialogue_goal" => "按作者选择继续写#{chapter}正文，保持结尾保留悬念；细节由你定，不要问我。"
          }
        }
      ]
    )
  end

  # ── B34 CP1/CP2 真实语料意图 fixture ────────────────────────────────────────
  # 只使用 prompt 中真实可见事实（章节统计/已写章数/作者原话），不预设作品内容。
  defp progress_query_prompt?(text) do
    contains_any?(text, [
      "后面还有哪些章节",
      "当前有几章已经完成",
      "现在做什么",
      "我要确认什么",
      "草稿在哪",
      "执行完了么",
      "写到哪了",
      "写到哪儿了",
      "第几章写到哪",
      "进度怎么样",
      "进度如何",
      "写完了吗",
      "还有几章没写"
    ])
  end

  defp judgment_progress_query_result(prompt_text) do
    case chapter_counts_from_prompt(prompt_text) do
      {total, written, planned} ->
        Result.new(
          "当前共 #{total} 章：已写 #{written} 章，计划中 #{planned} 章。" <>
            "以上是当前章节索引/统计可核对的事实，不代表质量判断；需要某章正文位置时再读该章，这轮不写作品事实。",
          nil
        )

      nil ->
        Result.new(
          "当前还没有可核对的章节索引/统计；我不会猜进度，也不会写入作品事实。请先确认要核对哪一章。",
          nil
        )
    end
  end

  defp chapter_counts_from_prompt(prompt) do
    case get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["coverage", "chapters"]) do
      %{
        "status" => "complete",
        "total" => total,
        "written_count" => written,
        "planned_count" => planned
      }
      when is_integer(total) and is_integer(written) and is_integer(planned) ->
        {total, written, planned}

      _ ->
        nil
    end
  end

  defp work_setup_prompt?(prompt_text, input) do
    normalized = Regex.replace(~r/\s+/u, input, "")

    contains_any?(normalized, [
      "给这个作品起个名字",
      "起个名字",
      "新的小说",
      "开始创作",
      "从哪开始",
      "写一本",
      "开一本",
      "类型和基调"
    ]) and not work_has_written_chapters?(prompt_text)
  end

  defp work_has_written_chapters?(prompt) do
    case chapter_counts_from_prompt(prompt) do
      {_total, written, _planned} -> written > 0
      nil -> Enum.any?(scope_chapters(prompt), &(&1["has_prose"] == true))
    end
  end

  defp judgment_work_setup_result(input) do
    question =
      if contains_any?(input, ["名字", "起名", "书名"]) do
        "想给这部作品起什么类型的名字？先告诉我题材/基调（例如玄幻、都市、悬疑），我给几个书名候选，再继续开篇。"
      else
        "想从哪个方向开始这部新作品：先定题材/基调，还是先起书名？确认前不会直接写正文。"
      end

    Result.new("", nil,
      tool_calls: [
        %{
          name: "ask_author",
          arguments: %{question: question, options: []}
        }
      ]
    )
  end

  defp worldish?(text), do: contains_any?(text, ["伏笔", "设定", "世界观", "世界规则", "规则体系"])

  defp world_foreshadow_discussion_prompt?(text) do
    worldish?(text) and
      contains_any?(text, ["继续聊", "讨论", "是否合理", "合不合理", "分析", "评价", "怎么看", "边界", "方向"])
  end

  defp world_foreshadow_adopt_prompt?(text) do
    worldish?(text) and
      not contains_any?(text, ["上一条", "资料原文", "原文保存", "已保存设定", "已保存的设定"]) and
      contains_any?(text, [
        "保存为",
        "保存这个设定",
        "保存该设定",
        "采纳这个",
        "采纳该",
        "加入设定",
        "添加设定",
        "新增设定",
        "新增伏笔",
        "添加伏笔",
        "调整伏笔",
        "修改伏笔",
        "记入设定",
        "登记为"
      ])
  end

  defp judgment_world_foreshadow_adopt_result(input) do
    Result.new(
      "我会按你的要求生成一份待采纳的世界设定或伏笔候选，供你审阅。",
      nil,
      tool_calls: [
        %{
          name: "judgment_decision",
          arguments: %{
            "action" => "execute",
            "capability" => "world_building",
            "artifact_type" => fixture_world_artifact_type(input),
            "dialogue_goal" => input
          }
        }
      ]
    )
  end

  # 仅确定性模型替身：按已知测试表达模拟模型分类；生产应用不消费本函数。
  defp fixture_world_artifact_type(text) do
    cond do
      contains_any?(text, ["伏笔", "悬念", "线索", "回收"]) -> "foreshadowing_seed"
      contains_any?(text, ["风格规则", "写作规则", "文风", "语气", "推荐写法"]) -> "style_rule_seed"
      contains_any?(text, ["约束", "限制", "禁止", "不得", "禁忌"]) -> "constraint_seed"
      contains_any?(text, ["规则", "规则体系", "世界规则"]) -> "world_rule_seed"
      true -> "world_setting"
    end
  end

  defp discussion_prompt?(text) do
    contains_any?(text, ["继续聊", "讨论", "这个方向", "这段写法", "写法如何", "评价", "分析", "聊聊"]) and
      not contains_any?(text, ["保存", "采纳", "生成", "写一章"])
  end

  defp discussion_reply(input) do
    "可以，我们接着讨论这个方向：#{String.slice(String.trim(input), 0, 40)}。" <>
      "这轮只讨论，不生成候选、不写入作品事实；需要我动手时请明确说写哪一章/改哪段。"
  end

  defp delegation_noise_prompt?(text) do
    trim = String.trim(text)

    trim in ["同意你的路径", "kkk", "ok", "OK", "好的", "收到", "嗯", "2"] or
      (String.length(trim) <= 2 and Regex.match?(~r/^[\p{L}\p{N}]+$/u, trim))
  end

  defp regular_judgment_result(prompt_text, ir) do
    # 同一次消费 canonical 请求的可见观察：decision 与 narrative 共用同一条摘要，
    # 避免一边看到观察、另一边仍把本轮当「尚未检索」而重发同一查询。
    observation = current_observation_summary(prompt_text, ir)
    result = judgment_decision_result(prompt_text, ir, observation)

    case result.tool_calls do
      [%{"arguments" => %{"action" => "explore"}}] ->
        result

      [%{"name" => "propose_work_profile_revision"}] ->
        result

      [call] ->
        narrative = judgment_narrative_result(prompt_text, ir, observation).content
        single_judgment_output(call["arguments"], narrative, result, ir || prompt_text)

      _ ->
        result
    end
  end

  # 验收替身按既有场景的语义裁决构造新协议，一次调用返回全部字节。
  defp single_judgment_output(args, text, result, source) do
    {name, payload} = single_fixture_operation(args, text, source)

    calls =
      if name, do: [%{"id" => "call_#{name}", "name" => name, "arguments" => payload}], else: []

    calls = fixture_conflicting_calls(calls, args)

    content =
      case {name, payload} do
        {"ask_author", _} -> ""
        {"agent_plan_draft", _} -> ""
        {"judgment_decision", %{action: "explore"}} -> ""
        {"judgment_decision", %{"action" => "explore"}} -> ""
        _ -> text
      end

    %{result | content: content, tool_calls: calls}
  end

  defp fixture_conflicting_calls(
         calls,
         %{"author_content_registration" => true, "action" => "execute"} = args
       ) do
    {name, payload} = single_fixture_decision(args)
    calls ++ [%{"id" => "conflicting-execute", "name" => name, "arguments" => payload}]
  end

  defp fixture_conflicting_calls(calls, %{"record_only" => true}) when calls != [],
    do: calls ++ calls

  defp fixture_conflicting_calls(calls, _), do: calls

  defp single_fixture_operation(args, text, source) do
    cond do
      # AU12 A：显式立项修订工具参数原样透传（title/body/field/value）。
      fixture_profile_revision?(args) ->
        {"propose_work_profile_revision", args}

      args["author_content_registration"] == true ->
        {"register_author_content",
         %{
           author_content_source_ref: args["author_content_source_ref"],
           dialogue_goal: args["dialogue_goal"] || "登记原文"
         }}

      args["action"] == "await_author" ->
        {"ask_author", %{question: text, options: []}}

      args["action"] == "reply" ->
        single_fixture_reply(args, text)

      args["action"] == "plan" ->
        packet =
          "judgment_plan_v1"
          |> agent_plan_draft_packet_for_fixture(source)
          |> Map.put(:reasoning, text)

        {"agent_plan_draft", agent_plan_tool_arguments(packet)}

      match?(%{"modification_scope" => "target_segments", "target_segment_ids" => []}, args) ->
        {"judgment_decision",
         %{
           action: "explore",
           explore_request: %{
             tool: "chapter_read",
             query: Jason.encode!(%{chapter_ref: args["adopted_content_ref"]})
           }
         }}

      true ->
        single_fixture_decision(args)
    end
  end

  defp fixture_profile_revision?(args) do
    is_binary(args["field"]) and not is_nil(args["value"]) and is_binary(args["title"])
  end

  defp single_fixture_reply(args, text) do
    cond do
      args["candidate_directions"] not in [nil, []] ->
        {"propose_creative_directions",
         %{
           candidate_directions:
             Enum.map(
               args["candidate_directions"],
               &fixture_direction/1
             )
         }}

      args["frame_type"] == "capability_gap" ->
        {"report_capability_gap",
         %{
           dialogue_goal: args["dialogue_goal"] || "当前创作请求",
           missing_effect: text
         }}

      true ->
        {nil, %{}}
    end
  end

  defp fixture_direction(direction) do
    direction
    |> Map.new(fn {key, value} -> {to_string(key), value} end)
    |> Map.take(["title", "pitch", "tone_tags"])
  end

  defp single_fixture_decision(args) do
    filtered =
      Map.take(
        args,
        ~w(action dialogue_goal capability artifact_type explore_request pending_artifact_ref adopted_content_ref modification_scope target_segment_ids authoring_intent target_chapter target_chapter_ref requested_chapter_raw target_word_count)
      )

    filtered =
      if args["action"] == "execute",
        do: Map.put_new(filtered, "dialogue_goal", "推进当前创作请求"),
        else: Map.delete(filtered, "capability")

    filtered = Map.reject(filtered, fn {_key, value} -> is_nil(value) end)

    filtered =
      if args["capability"] == "prose_writing" and args["action"] == "execute",
        do: Map.put(filtered, "authoring_intent", args["authoring_intent"]),
        else: filtered

    {"judgment_decision", filtered}
  end

  # 判断②（ADR-0025 CP3a）：单调用续行——计划耗尽（D6 语义）判 continue
  # 补产出步；其余偏离（质量/门禁/缺章/工具故障）裁决权在作者，判 await_author。
  defp maybe_fail_writer_timeout_prompt(prompt) do
    if writer_timeout_fixture?() and
         WireToolFacts.active_tool_name(prompt) == "submit_tentative_artifact" and
         prose_fragment_prompt?(prompt) and not writer_timeout_retry_author?(prompt) do
      {:error, %{type: :timeout, message: "fixture writer timeout"}}
    else
      :ok
    end
  end

  # 只按本次任务绑定的真实作者原话模拟缩小范围后的恢复。
  # 历史原话、派生 creative_brief、模型指导均不是本次作者授权的真源。
  defp writer_timeout_retry_author?(prompt) do
    scope = TestProviderPrompt.scope_content(prompt)
    ref = get_in(scope, ["authoring_task", "author_goal", "source_input_ref"])
    text = TestProviderPrompt.author_text(prompt, ref)
    contains_any?(text, ["先只写当前章的第一个场景", "500 字以内；写完就停"])
  end

  defp continuation_prompt?(%NovelCommon.RequestIR{} = prompt, _text),
    do: Enum.any?(WireToolFacts.specs(prompt), &(&1.name == "continuation_decision"))

  defp continuation_prompt?(_prompt, text),
    do: String.contains?(text, "你的两种续行方式") or String.contains?(text, "continuation_decision")

  defp continuation_result(prompt, _text) do
    scope = TestProviderPrompt.scope_content(prompt) || %{}
    goal = scope_goal_text(prompt)
    context = Map.get(scope, "context", %{})

    text =
      Enum.join([context["deviation_summary"] || "", context["observation_summary"] || ""], "\n")

    if String.contains?(goal, "同步到发布平台") and
         String.contains?(text, "工具 prose_writing 执行失败") do
      narrative = "本次正文生成未完成，当前也没有同步到发布平台的能力。可以先保留现有作品，在支持的范围内重新调整目标。"

      Result.new(narrative, nil,
        tool_calls: [
          %{
            name: "report_capability_gap",
            arguments: %{
              dialogue_goal: goal,
              missing_effect: "同步到发布平台"
            }
          }
        ]
      )
    else
      regular_continuation_result(goal, text)
    end
  end

  defp regular_continuation_result(goal, text) do
    {action, guidance} =
      if writer_timeout_fixture?(),
        do: {"continue", "先拆成场景，缩小单次范围后再生成。"},
        else: continuation_decision(goal, text)

    narrative = continuation_narrative(goal, text)

    {content, name, args} =
      if action == "continue",
        do: {narrative, "continuation_decision", %{action: "continue", guidance: guidance}},
        else: {"", "ask_author", %{question: narrative, options: []}}

    Result.new(content, nil, tool_calls: [%{name: name, arguments: args}])
  end

  defp writer_timeout_fixture?, do: System.get_env(@writer_timeout_env) == "1"

  defp plan_exhaust_fixture?, do: System.get_env(@plan_exhaust_env) == "1"

  defp continuation_decision(goal, text) do
    cond do
      String.contains?(goal, "按原目标重试一次") ->
        {"continue", "按作者刚给出的回复，保持原目标和范围重试一次。"}

      String.contains?(text, "计划步骤已走完") ->
        {"continue", "补足正文产出步，按原目标继续生成草稿。"}

      # 工具故障 / 门禁 / 缺章等：裁决权在作者。必须优先于泛化的
      # “质量复核”字样——D4 门禁 summary 也可能带计划步描述里的质量复核。
      String.contains?(text, "Orchestrator 未允许执行") or
          String.contains?(text, "工具 prose_writing 执行失败") ->
        {"await_author", ""}

      # 质量复核 finding 可由指引修正 → 改进闭环（中间稿将被替代）。
      String.contains?(text, "质量复核") ->
        {"continue", "按质量意见修正后重新产出草稿。"}

      true ->
        {"await_author", ""}
    end
  end

  defp continuation_narrative(goal, text) do
    cond do
      String.contains?(goal, "按原目标重试一次") ->
        "你已要求按原目标重试，我会保持原范围再执行一次。"

      String.contains?(text, "工具 prose_writing 执行失败") ->
        "正文生成失败，还没有可采纳的正文草稿。你希望重试，还是调整这次目标？"

      String.contains?(text, "计划步骤已走完") ->
        "计划走完但正文还没有产出，我会补上产出步继续完成这轮草稿。"

      String.contains?(text, "质量复核") ->
        "质量复核提出了需要处理的意见，我会按意见修正后重新交付这轮草稿。"

      true ->
        "这个情况需要你裁决，我先停下来，草稿与说明都保留在这轮记录里。"
    end
  end

  # WR01 写前推理步：forced tool call 产本章使命；依据只取 prompt 材料里列名的 ref，
  # 并刻意多给一条越界依据（模型常见失误形态），由 app 侧绑定过滤机械丢弃。
  defp non_judgment_response_result(prompt, prompt_text) do
    if chapter_mission_prompt?(prompt_text) and WireToolFacts.tool_call?(prompt) do
      mission_result(WireToolFacts.choice(prompt) || "chapter_mission", prompt_text)
    else
      plan_or_default_response_result(prompt, prompt_text)
    end
  end

  defp native_creative_tool?(prompt, name) do
    prompt
    |> WireToolFacts.specs()
    |> Enum.any?(&(&1.name == name))
  end

  defp native_tool_result(prompt_text, name, content) when not is_binary(content),
    do: native_tool_result(prompt_text, name, Jason.encode!(content))

  defp native_tool_result(prompt_text, name, content) do
    case Jason.decode(content) do
      {:ok, payload} ->
        arguments =
          cond do
            is_list(payload) -> %{items: payload}
            is_map(payload) and is_map_key(payload, "items") -> payload
            name == "report_quality_findings" -> payload
            true -> %{items: [payload]}
          end

        Result.new("", usage_for(prompt_text, ""),
          tool_calls: [%{id: "native-#{name}", name: name, arguments: arguments}]
        )

      _ ->
        Result.new("invalid native fixture", usage_for(prompt_text, "invalid"), tool_calls: [])
    end
  end

  defp plan_or_default_response_result(prompt, prompt_text) do
    cond do
      native_creative_tool?(prompt, "submit_tentative_artifact") ->
        specialized_response_result(
          "submit_tentative_artifact",
          TestProviderPrompt.operation_text(prompt),
          prompt
        )

      native_creative_tool?(prompt, "report_quality_findings") ->
        specialized_response_result(
          "report_quality_findings",
          TestProviderPrompt.operation_text(prompt),
          prompt
        )

      agent_plan_revision_prompt?(prompt_text) and WireToolFacts.tool_call?(prompt) ->
        agent_plan_revision_result(prompt_text)

      agent_plan_draft_prompt?(prompt_text) and WireToolFacts.tool_call?(prompt) ->
        agent_plan_draft_result(prompt_text)

      true ->
        content = response_content(prompt, prompt_text)
        Result.new(content, usage_for(prompt_text, content))
    end
  end

  # ── WR01 写前推理替身 ──
  # 按真实 prompt 材料中列名的 [ref] 产本章使命（不发明依据；材料为空时只给 statement）。
  defp chapter_mission_prompt?(text),
    do: String.contains?(text, "写前推理器") or String.contains?(text, "规划前推理器")

  defp mission_result(tool, text) do
    refs =
      (get_in(TestProviderPrompt.scope_content(text) || %{}, [
         "operation",
         "mission_inputs",
         "items"
       ]) || [])
      |> Enum.map(& &1["ref"])
      |> Enum.filter(&is_binary/1)
      |> Enum.uniq()

    foreshadow = Enum.find(refs, &String.contains?(&1, ":foreshadow_"))
    arc = Enum.find(refs, &String.starts_with?(&1, "ledger:arc:"))
    plan = Enum.find(refs, &String.starts_with?(&1, "plan:"))
    secrecy = Enum.find(refs, &String.contains?(&1, ":plan_info_"))

    must_advance = mission_must_advance(foreshadow, arc, plan)

    must_avoid =
      [
        secrecy && %{"text" => "不得提前揭示后续章的计划信息。", "basis_ref" => secrecy},
        # 越界依据（材料里没有这个 ref）：app 侧 ChapterMission.bind/2 必须机械丢弃。
        %{"text" => "不得回收一条并不存在的伏笔。", "basis_ref" => "ledger:information:foreshadow_unlisted"}
      ]
      |> Enum.reject(&(&1 in [nil, false]))

    planning? = tool == "planning_mission"

    reasoning =
      mission_reasoning(planning?, foreshadow, arc)
      |> mission_correction_reasoning(text, tool)

    statement = mission_statement(planning?, foreshadow)

    Result.new("", nil,
      tool_calls: [
        %{
          "name" => tool,
          "arguments" => %{
            "author_reasoning" => reasoning,
            "statement" => statement,
            "must_advance" => must_advance,
            "must_avoid" => must_avoid,
            "confidence" => 0.9
          }
        }
      ]
    )
  end

  defp mission_correction_reasoning(reasoning, %RequestIR{} = prompt, tool) do
    if System.get_env(@mission_correction_env) == "reject_then_valid" do
      if TestProviderPrompt.failed_tool_call_in_current_operation?(prompt, tool),
        do: " \n" <> reasoning <> "\nR06MISSIONACCEPTEDΩ\r\n",
        else: "先读取 chapter:22660419，再按原计划推进。R06MISSIONREJECTED"
    else
      reasoning
    end
  end

  defp mission_correction_reasoning(reasoning, _prompt, _tool), do: reasoning

  defp mission_must_advance(foreshadow, arc, plan) do
    [
      foreshadow && %{"text" => "推进这条到期伏笔的回收线，让线索在本章兑现。", "basis_ref" => foreshadow},
      arc && %{"text" => "让停滞角色在本章重新入场并推动其弧光。", "basis_ref" => arc},
      plan && %{"text" => "按本章计划完成既定情节推进。", "basis_ref" => plan}
    ]
    |> Enum.reject(&(&1 in [nil, false]))
    |> Enum.take(3)
  end

  defp mission_reasoning(planning?, foreshadow, arc) do
    "我核对了#{if planning?, do: "账面与全书进度", else: "本章计划与作品脉络"}：" <>
      if(foreshadow, do: "有一条到期未回收的伏笔；", else: "没有到期的伏笔压力；") <>
      if(arc, do: "有角色弧光停滞待回归；", else: "弧光无停滞；") <>
      if(planning?,
        do: "这批章先安排回收与回归，不提前收官。",
        else: "本章只推进上述线索，不提前揭示后续计划。"
      )
  end

  defp mission_statement(true, foreshadow) when not is_nil(foreshadow),
    do: "接下来的章节必须给到期伏笔安排回收，并让停滞角色重新入场。"

  defp mission_statement(true, _foreshadow),
    do: "接下来的章节按既有计划推进，不引入新的主导冲突。"

  defp mission_statement(false, foreshadow) when not is_nil(foreshadow),
    do: "本章必须推进到期伏笔的回收，并让停滞角色回到情节中。"

  defp mission_statement(false, _foreshadow),
    do: "本章按计划推进，不引入新的主导冲突。"

  defp response_content(prompt, prompt_text) do
    cond do
      # VS-00E：独立质量 evaluator 的 prompt（含「质量评审」+「findings」，无正文三锚点）。
      # 默认返回空 findings；局部形式候选需由本 evaluator 明确确认后才能进入 finding。
      # 带 fail-marker 时返回非法 JSON 以复现 evaluator 降级。仅 test-support，不进生产 runtime。
      quality_evaluator_prompt?(prompt_text) ->
        quality_evaluator_response(prompt_text)

      garbage_json_prompt?(prompt) ->
        "not valid json {{{ AU01GARBAGE raw provider payload"

      invalid_frame_prompt?(prompt) ->
        invalid_frame_response() |> Jason.encode!()

      malformed_candidates_prompt?(prompt) ->
        malformed_candidates_response() |> Jason.encode!()

      true ->
        structured_response_content(prompt, prompt_text)
    end
  end

  defp structured_response_content(prompt, prompt_text) do
    cond do
      fact_inventory_prompt?(prompt_text) ->
        fact_inventory_response(prompt_text) |> Jason.encode!()

      creative_items_prompt?(prompt_text) ->
        creative_items_response(prompt_text) |> Jason.encode!()

      profile_routing_prompt?(prompt_text) ->
        profile_routing_response(prompt_text) |> Jason.encode!()

      agent_next_step_decision_prompt?(prompt_text) ->
        agent_next_step_decision_response(prompt_text)

      plan_prompt?(prompt_text) ->
        plan_response(prompt_text) |> Jason.encode!()

      tool_narration_prompt?(prompt_text) ->
        tool_narration_response(prompt_text)

      true ->
        frame_response(prompt) |> Jason.encode!()
    end
  end

  # SC-AU14-B1：test-support provider 只根据真实盘点 prompt 返回确定性 canonical items；
  # 产品 runtime 不识别 slice id，也不自动触发/采纳。外部 driver 仍需从真实档案入口点击，
  # 并让 production FactInventoryService 完成校验、分组与逐项采纳边界。
  # CP4d：prompt 请求全书规划建议（只列缺位字段）时，按请求附带对应建议——
  # 与真实模型同语义：只响应 prompt 中列出的缺位字段。
  defp fact_inventory_response(prompt_text) do
    cond do
      foreshadow_resolution_prompt?(prompt_text) ->
        foreshadow_resolution_proposal(prompt_text)

      known_character_reproposal_prompt?(prompt_text) ->
        duplicate_character_reproposal()

      alias_reproposal_prompt?(prompt_text) ->
        alias_character_reproposal()

      true ->
        fact_inventory_base_response() ++ skeleton_suggestions(prompt_text)
    end
  end

  # VS00F 刀④ CP3：桩按真实 prompt 的「未回收伏笔核对」段产回收提案——
  # resolution_target 原样取自段内账面引用（不认 slice id）；模型只提议，
  # 采纳边界与落账由 production 完成。
  defp foreshadow_resolution_prompt?(prompt_text) do
    String.contains?(prompt_text, "未回收伏笔核对") and
      String.contains?(prompt_text, "[foreshadow_")
  end

  defp foreshadow_resolution_proposal(prompt_text) do
    case Regex.run(~r/- \[(foreshadow_[^\]]+)\] (?:伏笔：)?([^\n]+)/u, prompt_text) do
      [_, ref, label] ->
        [
          %{
            artifact_type: "foreshadowing_resolution",
            item_id: "inventory-resolution-1",
            title: String.trim(label),
            body: "第2章正文中该伏笔已当面兑现，线索完成回收。",
            rationale: "依据第02章",
            resolution_target: ref,
            resolved_at_seq: 2
          }
        ]

      _ ->
        fact_inventory_base_response()
    end
  end

  # M4 实锤的真实模型行为：盘点 prompt 已列出「作品档案中已登记的角色（不要重复提案）」，
  # 模型仍会把已在档角色当成「新发现」重新提案。此处照抄该行为，让采纳边界的同名裁决
  # （require_confirmation）成为可被外部验收的后果。分支只看真实产品状态（prompt 里
  # 是否出现已在档角色段），不认识任何 slice id。
  defp known_character_reproposal_prompt?(prompt_text) do
    String.contains?(prompt_text, "作品档案中已登记的角色") and
      String.contains?(prompt_text, "沈砚")
  end

  defp duplicate_character_reproposal do
    [
      %{
        artifact_type: "character_seed",
        item_id: "inventory-shenyan-repropose",
        title: "沈砚",
        body: "城西旧机房的老维修工，与追查账单的年轻人同名，两人此前从未照面。",
        rationale: "依据第02章",
        narrative_role: "MINOR"
      }
    ]
  end

  # AU12 CP3：M4 同名重提行为的别名变体——已在档名单里明确列了别名，模型仍把
  # 别名当新人物重提。分支只看真实产品状态（prompt 已在档段落里出现该别名），
  # 让采纳边界的别名命中确认（点名「它是谁的别名」）成为可被外部验收的后果。
  defp alias_reproposal_prompt?(prompt_text) do
    String.contains?(prompt_text, "作品档案中已登记的角色") and
      String.contains?(prompt_text, "洛公子")
  end

  defp alias_character_reproposal do
    [
      %{
        artifact_type: "character_seed",
        item_id: "inventory-luogongzi-repropose",
        title: "洛公子",
        body: "黑市情报线上活跃的神秘人物，与账单追查者关系密切。",
        rationale: "依据第01章",
        narrative_role: "SUPPORTING"
      }
    ]
  end

  # 只对 prompt 里真正列为缺位的规划字段产建议（与真实模型同语义）；未列出的字段
  # 不越权建议。这里回应其中两条，足以让候选组形态（多条建议单选）成立。
  defp skeleton_suggestions(prompt_text) do
    if String.contains?(prompt_text, "work_skeleton_suggestion") do
      [
        {"target_length：目标总字数",
         %{
           artifact_type: "work_skeleton_suggestion",
           item_id: "inventory-skeleton-target-length",
           title: "目标体量",
           body: "按前两章的叙事节奏与单章体量推断，全书目标约 30 万字。",
           rationale: "依据第01-02章体量",
           skeleton_field: "target_length",
           skeleton_value: 300_000
         }},
        {"planned_volumes：预计卷数",
         %{
           artifact_type: "work_skeleton_suggestion",
           item_id: "inventory-skeleton-planned-volumes",
           title: "预计卷数",
           body: "按账单线与残诀线的两段结构推断，全书预计 6 卷。",
           rationale: "依据第01-02章结构",
           skeleton_field: "planned_volumes",
           skeleton_value: 6
         }}
      ]
      |> Enum.filter(fn {field_line, _suggestion} ->
        String.contains?(prompt_text, field_line)
      end)
      |> Enum.map(fn {_field_line, suggestion} -> suggestion end)
    else
      []
    end
  end

  defp fact_inventory_base_response do
    [
      %{
        artifact_type: "character_seed",
        item_id: "inventory-shenyan",
        title: "沈砚",
        body: "追查灵气账单异常的核心视角人物。",
        rationale: "依据第01章",
        narrative_role: "PROTAGONIST",
        role: "底层灵气缴费者出身的调查者",
        aliases: ["砚哥"]
      },
      %{
        artifact_type: "character_seed",
        item_id: "inventory-yunqi",
        title: "云栖",
        body: "把残诀交给沈砚并提示旧服务器线索的关键配角。",
        rationale: "依据第02章",
        narrative_role: "SUPPORTING"
      },
      %{
        artifact_type: "world_rule_seed",
        item_id: "inventory-frequency-billing",
        title: "灵气按频段计费",
        body: "城市灵气由公司按频段计费，欠费后会被停灵。",
        rationale: "依据第01章"
      },
      %{
        artifact_type: "foreshadowing_seed",
        item_id: "inventory-missing-manual",
        title: "残诀后半卷",
        body: "旧服务器里的残诀缺失后半卷，去向尚未揭示。",
        rationale: "依据第02章"
      }
    ]
  end

  defp agent_plan_draft_result(prompt) do
    packet = agent_plan_draft_packet(prompt)
    reasoning = Map.fetch!(packet, :reasoning)

    native_plan_draft_result(packet, usage_for(prompt, reasoning))
  end

  defp agent_plan_revision_result(prompt) do
    packet = agent_plan_revision_packet(prompt)
    reasoning = Map.fetch!(packet, :reasoning)

    Result.new("", usage_for(prompt, reasoning),
      tool_calls: [agent_plan_tool_call("agent_plan_revision", packet)]
    )
  end

  defp agent_plan_revision_packet(prompt) do
    profile_ref = agent_plan_profile_ref(prompt)

    cond do
      plan_protocol_mode(scope_goal_text(prompt)) != nil ->
        plan_protocol_packet(:revision)

      plan_exhaust_revision?(profile_ref, prompt) ->
        plan_exhaust_revision_packet(prompt)

      profile_ref == "prose_drafting_with_quality_v1" and
          String.contains?(scope_goal_text(prompt), "UA01NOPROGRESS") ->
        prose_no_progress_agent_plan_packet(:revision)

      true ->
        agent_plan_draft_packet_for_profile(profile_ref, prompt)
        |> Map.update!(:reasoning, &String.replace(&1, "起草", "修订"))
        |> Map.update!(:reason_codes, fn codes ->
          ["agent_plan_revised" | Enum.reject(codes, &(&1 == "agent_plan_drafted"))]
          |> Enum.uniq()
        end)
    end
  end

  # B23 CP5 fixture：判断循环计划修订的两个确定性样本（同一 env+marker 门的两种
  # 形态）——首轮修订仍全只读；作者 steer（目标里带补充标记）后保留只读前缀并
  # 追加产出步，让 cursor 从 3 继续到产出步并真正完成（仍是同一 run）。
  defp plan_exhaust_revision?(profile_ref, prompt) do
    profile_ref == "judgment_plan_v1" and plan_exhaust_fixture?() and
      String.contains?(scope_goal_text(prompt), @plan_exhaust_marker)
  end

  defp plan_exhaust_revision_packet(prompt) do
    if String.contains?(scope_goal_text(prompt), @plan_exhaust_steer_marker) do
      plan_exhaust_resume_packet()
    else
      plan_exhaust_readonly_packet(:revision)
    end
  end

  defp agent_plan_draft_packet(prompt) do
    profile_ref = agent_plan_profile_ref(prompt)

    case plan_protocol_mode(scope_goal_text(prompt)) do
      "先核对再补齐计划" -> plan_protocol_packet(:short)
      nil -> agent_plan_draft_packet_for_fixture(profile_ref, prompt)
      _ -> plan_protocol_packet(:complete)
    end
  end

  # fixture 分支拆出主函数，避免协议模式判断与夹具判定混在一个 cond 里（复杂度门禁）。
  defp agent_plan_draft_packet_for_fixture(profile_ref, prompt) do
    cond do
      # B23 CP5 fixture：判断①判 plan 后的首次计划起草只排只读步（无产出步）。
      profile_ref == "judgment_plan_v1" and plan_exhaust_fixture?() and
          String.contains?(scope_goal_text(prompt), @plan_exhaust_marker) ->
        plan_exhaust_readonly_packet(:draft)

      profile_ref == "prose_drafting_with_quality_v1" and
          String.contains?(scope_goal_text(prompt), "UA01D6REPLAN") ->
        prose_d6_agent_plan_packet()

      profile_ref == "prose_drafting_with_quality_v1" and
          String.contains?(scope_goal_text(prompt), "UA01NOPROGRESS") ->
        prose_no_progress_agent_plan_packet(:draft)

      true ->
        agent_plan_draft_packet_for_profile(profile_ref, prompt)
    end
  end

  # B23 CP5：只读计划（context_assemble + 2 个探索步，无产出步）。计划走完后
  # completion_ready? 为假 → 修订一次（仍只读）→ 修订预算耗尽 → 机械停等作者。
  defp plan_exhaust_readonly_packet(stage) do
    {reasoning, reason_codes} =
      case stage do
        :draft ->
          {"先把第01章正文、章节大纲与主角状态相关的材料读一遍，核对清楚再决定产出。",
           ["agent_plan_drafted", "judgment_plan_drafted"]}

        :revision ->
          {"上一轮只完成只读核对，目标产出还未生成；我再核对一遍目标章节的材料，避免在信息不足时产出。",
           ["agent_plan_revised", "judgment_plan_drafted"]}
      end

    %{
      reasoning: reasoning,
      steps: [
        plan_step("context_assemble", "explore", "读取当前作品上下文与第01章正文线索。", [
          "context_observation_created"
        ]),
        exploration_plan_step(
          "prose_search",
          "检索第01章正文的既有内容。",
          "第01章"
        ),
        exploration_plan_step(
          "chapter_read",
          "读取第01章的设计计划、摘要与正文。",
          "第01章"
        )
      ],
      reason_codes: reason_codes
    }
  end

  # B23 CP5：作者 steer 后的修订计划——保留已完成的 3 个只读前缀步（cursor=3 已
  # 越过），追加 1 个产出步（plot_outline）让同一 run 继续并完成；不重新读取、不
  # 新建 run、不自动采纳。
  defp plan_exhaust_resume_packet do
    %{
      reasoning: "按已核对结果先出方案：保留已完成的只读核对，追加章节大纲产出步。",
      steps: [
        plan_step("context_assemble", "explore", "读取当前作品上下文与第01章正文线索。", [
          "context_observation_created"
        ]),
        exploration_plan_step(
          "prose_search",
          "检索第01章正文的既有内容。",
          "第01章"
        ),
        exploration_plan_step(
          "chapter_read",
          "读取第01章的设计计划、摘要与正文。",
          "第01章"
        ),
        plan_step("plot_outline", "act", "按已核对结果先出章节大纲方案。", [
          "tentative_outline_draft_created"
        ])
      ],
      reason_codes: ["agent_plan_revised", "judgment_plan_drafted"]
    }
  end

  defp exploration_plan_step(target_tool_ref, description, query) do
    target_tool_ref
    |> plan_step("explore", description, ["exploration_observation_created"])
    |> Map.put(:exploration_query, query)
  end

  # 无进展空转（真实弱模型失败形态的确定性复刻）：起草只排"读上下文"一步；计划走完
  # 回应未生成触发修订后，修订没有补足新步骤，只是把同一件事再排一遍。runtime 应以
  # progress_signature 重复判停（awaiting_author + no_progress），而不是无限空转。
  # 无进展空转（判断纪元：诱导于 prose 创作 profile——真实弱模型失败形态的确定性
  # 复刻）：起草只排"读上下文"一步；计划走完正文未产出触发修订，修订没有补足正文
  # 步、只是把同一读步再排一遍。runtime 应以 progress_signature 重复判停
  # （awaiting_author + no_progress），而不是无限空转。
  defp prose_no_progress_agent_plan_packet(:draft) do
    %{
      reasoning: "先只读取正文写作上下文，确认现状后再决定下一步。",
      steps: [
        plan_step("context_assemble", "explore", "先读取正文写作上下文。", [
          "prose_context_observation_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "prose_no_progress_probe"]
    }
  end

  defp prose_no_progress_agent_plan_packet(:revision) do
    repeated_step =
      "context_assemble"
      |> plan_step("explore", "再次读取正文写作上下文。", ["prose_context_observation_created"])
      |> Map.put(:step_id, "context_assemble_again")

    %{
      reasoning: "上一轮只读取了上下文还没有生成正文；我再读取一次写作上下文补足信息。",
      steps: [
        plan_step("context_assemble", "explore", "先读取正文写作上下文。", [
          "prose_context_observation_created"
        ]),
        repeated_step
      ],
      reason_codes: ["agent_plan_revised", "prose_no_progress_probe"]
    }
  end

  defp agent_plan_profile_ref(prompt), do: scope_operation(prompt)["profile_ref"]

  # D6 短计划（判断纪元：诱导于 prose 创作 profile——对话 chat 判 reply 终结，
  # 计划路径只在创作 profile 内可达）：起草只排读上下文一步、漏正文步；计划走完
  # 正文未产出 → runtime 修订（revision 剥 marker 后出全量两步计划）→ 继续完成。
  defp prose_d6_agent_plan_packet do
    %{
      reasoning: "先只读取正文写作上下文，再观察是否需要继续。",
      steps: [
        plan_step("context_assemble", "explore", "先读取正文写作上下文。", [
          "prose_context_observation_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "prose_d6_short_plan"]
    }
  end

  defp agent_plan_draft_packet_for_profile("prose_drafting_with_quality_v1", prompt) do
    %{
      reasoning: "先读取正文写作上下文，再基于该上下文生成正文草稿并完成质量复核。",
      steps: [
        plan_step("context_assemble", "explore", "先读取正文写作上下文。", [
          "prose_context_observation_created"
        ]),
        plan_step("chapter_mission", "explore", "按本章计划与作品脉络推导本章使命。", [
          "chapter_mission_derived"
        ]),
        prose_writing_plan_step(prompt)
      ],
      reason_codes: ["agent_plan_drafted", "prose_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile(profile_ref, _prompt),
    do: agent_plan_draft_packet_for_profile(profile_ref)

  defp agent_plan_draft_packet_for_profile("character_design_with_context_v1") do
    %{
      reasoning: "先读取当前角色阵容，再基于阵容设计待采纳角色候选。",
      steps: [
        plan_step("character_roster", "explore", "读取当前作品已确认角色阵容。", [
          "character_roster_observation_exists"
        ]),
        plan_step("character_design", "act", "基于已读取的角色阵容设计新的角色候选。", [
          "tentative_character_seed_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "character_design_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("plot_outline_with_context_v1") do
    %{
      reasoning: "先读取章节大纲规划上下文，再基于该上下文生成章节大纲草稿。",
      steps: [
        plan_step("context_assemble", "explore", "先读取章节大纲规划上下文。", [
          "outline_context_observation_created"
        ]),
        plan_step("plot_outline", "act", "基于已读取的章节上下文生成章节大纲草稿。", [
          "tentative_outline_draft_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "plot_outline_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("character_evolution_with_context_v1") do
    %{
      reasoning: "先读取角色演化上下文，再基于该上下文生成角色演化记忆草稿。",
      steps: [
        plan_step("context_assemble", "explore", "先读取角色演化上下文。", [
          "character_evolution_context_observation_created"
        ]),
        plan_step("character_evolution", "act", "基于已读取的角色上下文生成角色演化记忆草稿。", [
          "tentative_character_evolution_seed_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "character_evolution_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("world_building_with_context_v1") do
    %{
      reasoning: "先读取世界设定上下文，再基于该上下文生成世界设定、伏笔或规则草稿。",
      steps: [
        plan_step("context_assemble", "explore", "先读取世界设定上下文。", [
          "world_building_context_observation_created"
        ]),
        plan_step("world_building", "act", "基于已读取的世界设定上下文生成世界设定草稿。", [
          "tentative_world_building_seed_created"
        ])
        |> Map.put(:artifact_type, "world_setting")
      ],
      reason_codes: ["agent_plan_drafted", "world_building_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("readonly_batch_context_v1") do
    %{
      reasoning: "先并行读取只读上下文，再汇总给作者，不写入作品也不生成候选。",
      steps: [
        plan_step("readonly_batch", "explore", "并行读取作品、角色、规则和统计上下文。", [
          "readonly_batch_observations_exist"
        ]),
        plan_step("readonly_batch", "explore", "汇总只读上下文并声明未写入作品事实。", [
          "readonly_batch_turn_result_emitted",
          "production_write_false"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "readonly_batch_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("ledger_reconciliation_v1") do
    %{
      reasoning: "机械执行一次全书审读并物化审读报告；规则判定由系统完成，不改设定或正文。",
      steps: [
        plan_step("ledger_reconcile", "act", "机械执行全书审读并物化审读报告。", [
          "ledger_reconcile_observation_exists"
        ]),
        plan_step("ledger_reconcile", "act", "汇总审读结论并声明未改动设定或正文。", [
          "ledger_reconcile_turn_result_emitted",
          "production_write_false"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "ledger_reconcile_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("fact_inventory_v1") do
    %{
      reasoning: "读取当前作品已采纳材料，提炼事实上已经存在的角色、规则和伏笔候选。",
      steps: [
        plan_step("fact_inventory", "act", "读取作品材料并整理待采纳设定提案。", [
          "fact_inventory_artifacts_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "fact_inventory_plan_drafted"]
    }
  end

  # CP4：跨能力真计划样本（判断①判"复杂"后的模型自产计划）。
  defp agent_plan_draft_packet_for_profile("judgment_plan_v1") do
    %{
      reasoning: "先读取作品上下文，再依次完成大纲调整、正文重写与角色演化更新。",
      steps: [
        plan_step("context_assemble", "explore", "读取当前作品上下文与伏笔线索。", [
          "context_observation_created"
        ]),
        plan_step("plot_outline", "act", "按伏笔梳理结果调整章节大纲。", [
          "tentative_outline_draft_created"
        ]),
        plan_step("prose_writing", "act", "基于调整后的大纲重写目标章节正文。", [
          "tentative_prose_fragment_created"
        ]),
        plan_step("character_evolution", "act", "按新剧情推进相关角色的演化记忆。", [
          "tentative_character_evolution_seed_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "judgment_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile("prose_revision_from_findings_v1") do
    %{
      reasoning: "先读取待修订草稿和质量发现，再完成授权、生成并汇总修订候选。",
      steps: [
        plan_step("revision_prepare", "explore", "读取待修订草稿和质量发现。", [
          "revision_source_loaded"
        ]),
        plan_step("revision_plan", "explore", "制定修订执行策略并重新经过系统裁决。", [
          "revision_micro_plan_exists",
          "allow_tool_decision_exists"
        ]),
        plan_step("prose_writing", "act", "基于修订计划生成正文修订候选。", [
          "tentative_revision_fragment_created"
        ]),
        plan_step("revision_finalize", "explore", "汇总修订候选给作者确认。", [
          "turn_result_emitted"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "prose_revision_plan_drafted"]
    }
  end

  defp agent_plan_draft_packet_for_profile(_profile_ref) do
    %{
      reasoning: "为当前目标起草一条最小执行计划。",
      steps: [
        plan_step("allowed_tool", "act", "执行一个允许能力。", ["goal_progress"])
      ],
      reason_codes: ["agent_plan_drafted"]
    }
  end

  defp agent_plan_tool_call(tool_name, packet) do
    %{
      "id" => "call_#{tool_name}",
      "name" => tool_name,
      "arguments" => agent_plan_tool_arguments(packet)
    }
  end

  defp agent_plan_tool_arguments(packet) do
    %{
      author_reasoning: Map.fetch!(packet, :reasoning),
      plan: %{steps: Map.fetch!(packet, :steps)},
      reason_codes: Map.get(packet, :reason_codes, ["agent_plan_drafted"]),
      confidence: Map.get(packet, :confidence, 1.0)
    }
  end

  defp plan_step(target_tool_ref, kind, description, success_criteria) do
    %{
      step_id: target_tool_ref,
      kind: kind,
      description: description,
      success_criteria: success_criteria,
      depends_on: [],
      target_tool_ref: target_tool_ref,
      write_intent: if(kind == "act", do: "tentative", else: "none"),
      risk_hint: "low"
    }
    |> then(fn step ->
      if target_tool_ref == "prose_writing", do: Map.put(step, :authoring_intent, nil), else: step
    end)
  end

  defp prose_writing_plan_step(prompt) do
    author_goal = scope_goal_text(prompt)
    chapters = accepted_chapters_in_prompt(prompt)

    {authoring_intent, target_chapter, requested_chapter_raw} =
      prose_plan_authoring_coordinate(author_goal, chapters)

    risk_hint = if prose_plan_high_risk_goal?(author_goal), do: "high", else: "low"

    "prose_writing"
    |> plan_step("act", "基于已读取的正文上下文生成正文草稿并完成质量复核。", [
      "tentative_prose_fragment_created",
      "quality_review_completed"
    ])
    |> Map.merge(%{
      write_intent: "tentative",
      risk_hint: risk_hint,
      authoring_intent: authoring_intent,
      target_chapter: target_chapter,
      requested_chapter_raw: requested_chapter_raw,
      # 作者篇幅诉求（CP0 坐标族）：起草样本从原话解析"约 N 字"，无诉求为 nil。
      target_word_count: author_target_word_count(author_goal)
    })
    |> apply_prose_binding_parameters(prompt)
  end

  defp apply_prose_binding_parameters(step, prompt) do
    params =
      get_in(TestProviderPrompt.scope_content(prompt) || %{}, [
        "operation",
        "direct_prose_binding",
        "parameters"
      ]) || %{}

    Enum.reduce(
      ~w(authoring_intent target_chapter target_chapter_ref requested_chapter_raw target_word_count)a,
      step,
      fn key, acc ->
        value = params[Atom.to_string(key)]

        if Map.has_key?(params, Atom.to_string(key)) and
             (key in [:authoring_intent, :target_word_count] or not is_nil(value)),
           do: Map.put(acc, key, value),
           else: acc
      end
    )
  end

  defp author_target_word_count(author_goal) do
    case Regex.run(~r/约?\s*(\d{2,5})\s*字/u, author_goal) do
      [_, n] -> String.to_integer(n)
      _ -> cn_target_word_count(author_goal)
    end
  end

  @cn_digits %{
    "一" => 1,
    "二" => 2,
    "三" => 3,
    "四" => 4,
    "五" => 5,
    "六" => 6,
    "七" => 7,
    "八" => 8,
    "九" => 9
  }
  defp cn_target_word_count(author_goal) do
    case Regex.run(~r/([一二三四五六七八九])(百|千)字/u, author_goal) do
      [_, d, "百"] -> Map.fetch!(@cn_digits, d) * 100
      [_, d, "千"] -> Map.fetch!(@cn_digits, d) * 1000
      _ -> nil
    end
  end

  defp scope_goal_text(prompt) do
    case Map.get(TestProviderPrompt.scope_content(prompt) || %{}, "goal") do
      %{"source_input_ref" => ref} -> TestProviderPrompt.author_text(prompt, ref)
      %{"text" => text} when is_binary(text) -> text
      _ -> ""
    end
  end

  # 与真实 LLM 的计划契约对称：「作者点名的章按『作品章节』列表精确复制全名填 target_chapter，
  # 列表中没有对应章或无法确定时填 null」。点名章按**章条目**的 seq（新格式索引行）
  # 或标题内嵌章号（旧兼容行）对到 prompt 列表的**真实 title**；对不上 → null
  # （block 信号，作者点名了不存在的章）；未点名 → null（由执行层按意图兜底解析）。
  defp prose_plan_authoring_coordinate(author_goal, chapters) do
    intent =
      cond do
        contains_any?(author_goal, ["推翻", "重写", "改写", "重新写"]) -> "rewrite"
        contains_any?(author_goal, ["接着", "继续", "续写", "往下写", "再写", "补一段", "补写"]) -> "continuation"
        true -> nil
      end

    case named_chapter_token(author_goal) do
      nil ->
        {intent, nil, nil}

      token ->
        num = chapter_num(token)
        matched = num && chapter_title_for_num(chapters, num)
        {intent, matched, token}
    end
  end

  defp prose_plan_high_risk_goal?(author_goal) do
    contains_any?(author_goal, [
      "高风险",
      "需要确认",
      "确认后",
      "覆盖主线",
      "推翻",
      "重写",
      "改写",
      "生产写入"
    ])
  end

  defp frame_response(prompt) do
    flags = frame_flags(prompt)

    %{
      frame_type: frame_type(flags),
      dialogue_goal_summary: dialogue_goal_summary(flags),
      needs_tool:
        flags.readonly_character_query or flags.character_design_request or
          flags.character_evolution_request,
      no_tool_reason: no_tool_reason(flags),
      execution_readiness: execution_readiness(flags),
      assistant_message:
        frame_message(
          flags.slow_work_switch,
          flags.quality_diagnosis,
          flags.meta_discussion,
          flags.exploratory,
          prompt
        ),
      candidate_directions:
        candidate_directions(
          flags.exploratory and not flags.candidate_context_followup and
            not flags.readonly_character_query,
          prompt
        ),
      context_used: context_provided?(prompt),
      uncertainty: []
    }
  end

  defp frame_flags(prompt) do
    quality_diagnosis = quality_diagnosis_prompt?(prompt)
    meta_discussion = meta_discussion_prompt?(prompt)

    %{
      quality_diagnosis: quality_diagnosis,
      meta_discussion: meta_discussion,
      exploratory: exploratory_prompt?(prompt) and not quality_diagnosis and not meta_discussion,
      slow_work_switch: slow_work_switch_prompt?(prompt),
      candidate_context_followup: candidate_context_followup_prompt?(prompt),
      readonly_character_query: readonly_character_query_prompt?(prompt),
      character_design_request: character_design_request_prompt?(prompt),
      character_evolution_request: character_evolution_request_prompt?(prompt)
    }
  end

  defp frame_type(%{readonly_character_query: true}), do: "execution_candidate"
  defp frame_type(%{character_design_request: true}), do: "execution_candidate"
  defp frame_type(%{character_evolution_request: true}), do: "execution_candidate"
  defp frame_type(%{slow_work_switch: true}), do: "casual_reply"
  defp frame_type(%{candidate_context_followup: true}), do: "casual_reply"
  # B40 CP3（2026-10-27）：B26 收窄后判断协议只产 creative_exploration/capability_gap/
  # casual_reply；质量诊断与协作方式讨论在真实主链均为普通回复（casual_reply）。
  # 确定性替身同步当前语义，不再输出已无生产者的 question_answer/meta_discussion。
  defp frame_type(%{quality_diagnosis: true}), do: "casual_reply"
  defp frame_type(%{meta_discussion: true}), do: "casual_reply"
  defp frame_type(%{exploratory: true}), do: "creative_exploration"
  defp frame_type(_flags), do: "casual_reply"

  defp dialogue_goal_summary(%{readonly_character_query: true}), do: "查看当前作品角色列表"
  defp dialogue_goal_summary(%{character_design_request: true}), do: "按作者意图设计新角色"
  defp dialogue_goal_summary(%{character_evolution_request: true}), do: "记录已有角色的演化事件"
  defp dialogue_goal_summary(%{slow_work_switch: true}), do: "验证慢回复跨作品归属"
  defp dialogue_goal_summary(%{candidate_context_followup: true}), do: "围绕已选候选方向继续探索"
  defp dialogue_goal_summary(%{quality_diagnosis: true}), do: "诊断章节爽感不足和胜利过轻"
  defp dialogue_goal_summary(%{meta_discussion: true}), do: "约定创作协作流程"
  defp dialogue_goal_summary(_flags), do: "验证工作台对话主链"

  defp no_tool_reason(%{readonly_character_query: true}), do: "tool_needed"
  defp no_tool_reason(%{character_design_request: true}), do: "tool_needed"
  defp no_tool_reason(%{character_evolution_request: true}), do: "tool_needed"
  defp no_tool_reason(%{exploratory: true}), do: "exploratory_only"
  defp no_tool_reason(_flags), do: "no_tool_needed"

  defp execution_readiness(%{readonly_character_query: true}), do: "ready"
  defp execution_readiness(%{character_design_request: true}), do: "ready"
  defp execution_readiness(%{character_evolution_request: true}), do: "ready"
  defp execution_readiness(_flags), do: "not_applicable"

  defp maybe_delay_su02_slow_work_switch(prompt_text) do
    if String.contains?(prompt_text, @slow_work_switch_marker) do
      Process.sleep(@slow_work_switch_delay_ms)
    end
  end

  defp maybe_delay_archive_slow(prompt_text) do
    if String.contains?(prompt_text, @archive_slow_marker) do
      Process.sleep(@archive_slow_delay_ms)
    end
  end

  defp maybe_delay_agent_cancel(prompt_text) do
    if String.contains?(prompt_text, @agent_cancel_slow_marker) do
      Process.sleep(@agent_cancel_slow_delay_ms)
    end
  end

  defp slow_work_switch_prompt?(prompt) do
    prompt |> author_input_text() |> String.contains?(@slow_work_switch_marker)
  end

  defp garbage_json_prompt?(prompt) do
    prompt |> author_input_text() |> String.contains?(@garbage_json_marker)
  end

  defp invalid_frame_prompt?(prompt) do
    prompt |> author_input_text() |> String.contains?(@invalid_frame_marker)
  end

  defp malformed_candidates_prompt?(prompt) do
    prompt |> author_input_text() |> String.contains?(@malformed_candidates_marker)
  end

  defp tool_failure_prompt?(prompt), do: String.contains?(prompt, @tool_failure_marker)

  defp invalid_frame_response do
    %{
      frame_type: "casual_reply",
      dialogue_goal_summary: "验证 frame validation 禁止语义边界",
      needs_tool: false,
      no_tool_reason: "no_tool_needed",
      execution_readiness: "not_applicable",
      assistant_message:
        "slice_verify raw provider payload: approved and ready_to_execute should be blocked.",
      candidate_directions: [],
      context_used: false,
      uncertainty: []
    }
  end

  defp malformed_candidates_response do
    %{
      frame_type: "creative_exploration",
      dialogue_goal_summary: "验证候选方向坏格式 fallback",
      needs_tool: false,
      no_tool_reason: "exploratory_only",
      execution_readiness: "not_applicable",
      assistant_message: "上游候选结构不可用时，也应该继续给作者可选方向。",
      candidate_directions: %{title: "", pitch: ""},
      context_used: false,
      uncertainty: []
    }
  end

  defp quality_diagnosis_prompt?(prompt) do
    text = author_input_text(prompt)
    contains_any?(text, ["不够爽", "赢得太轻", "爽点", "张力不够", "质量诊断", "不成立"])
  end

  defp meta_discussion_prompt?(prompt) do
    text = author_input_text(prompt)

    contains_any?(text, [
      "协作方式",
      "创作流程",
      "先讨论方案",
      "再决定是否生成",
      "下一步怎么合作"
    ])
  end

  defp readonly_character_query_prompt?(prompt) do
    text = author_input_text(prompt)

    roster_query =
      contains_any?(text, ["查看", "列出", "查询", "看看", "展示"]) and
        contains_any?(text, ["当前角色列表", "角色列表", "已有角色", "人物表", "角色清单"])

    roster_query or protagonist_query?(text)
  end

  # "主角是谁/谁是主角/主角叫啥/有没有主角" 是只读查询；"设计/设定主角" 是创建，不在此命中。
  defp protagonist_query?(text) do
    String.contains?(text, "主角") and
      contains_any?(text, ["是谁", "谁是", "叫啥", "叫什么", "有没有", "有无", "是不是", "有谁"]) and
      not contains_any?(text, ["设计", "设定", "创建", "新增", "塑造", "加个", "加一个"])
  end

  # "设计/设定/创建一个主角/反派/配角/角色" 是创建意图，需要 character_design 工具。
  defp character_design_request_prompt?(prompt) do
    text = author_input_text(prompt)

    contains_any?(text, ["设计", "设定", "创建", "新增", "塑造", "加个", "加一个", "写一个"]) and
      contains_any?(text, ["主角", "反派", "配角", "角色", "人物"]) and
      not protagonist_query?(text) and
      not character_evolution_request?(text)
  end

  # "更新/演化/推进已有角色的成长/当前状态/关系变化" 是演化意图，需要 character_evolution 工具。
  defp character_evolution_request_prompt?(prompt) do
    prompt |> author_input_text() |> character_evolution_request?()
  end

  defp character_evolution_request?(text) do
    contains_any?(text, [
      "更新",
      "演化",
      "推进",
      "黑化",
      "觉醒",
      "蜕变",
      "成长转变",
      "当前状态",
      "现状",
      "结盟",
      "反目",
      "决裂",
      "关系变化"
    ]) and contains_any?(text, ["角色", "人物", "主角", "林烬", "他", "她"])
  end

  defp candidate_context_followup_prompt?(prompt) do
    author_text = author_input_text(prompt)

    contains_any?(author_text, ["开场冲突", "继续沿着这个方向", "沿着这个方向"]) and
      candidate_context_nonce(prompt) != nil
  end

  defp exploratory_prompt?(prompt) do
    text = author_input_text(prompt)
    Enum.any?(["生成", "角色", "方向", "怎么切入", "小说创作"], &String.contains?(text, &1))
  end

  defp frame_message(true, _quality_diagnosis, _meta_discussion, _exploratory, prompt) do
    nonce =
      prompt
      |> author_input_text()
      |> random_identifier_tokens()
      |> Enum.find(&String.starts_with?(&1, @slow_work_switch_marker))

    "慢回复归属校验完成：#{nonce || @slow_work_switch_marker} 只属于原作品。"
  end

  defp frame_message(false, true, _meta_discussion, _exploratory, prompt) do
    if quality_context_missing_prompt?(prompt) do
      "我还缺少当前章节摘要或正文，只能先按通用质量原则判断：需要补充目标章材料，再对冲突压力、代价和读者回报做具体诊断；这轮不会改写正文或写入作品事实。"
    else
      "这一章的问题不是主角赢，而是阻力、代价和读者回报没有层层加压。可以让林烬赢下局部却失去关键线索，或让胜利暴露更大的矿区代价；这轮只给诊断和结构修订建议，不会改写正文或写入作品事实。"
    end
  end

  defp frame_message(false, false, true, _exploratory, _prompt) do
    "可以。之后我会先和你讨论方案、取舍与风险；只有你明确要求生成时，才进入创作执行。"
  end

  defp frame_message(false, false, false, true, prompt) do
    case candidate_context_nonce(prompt) do
      nil ->
        "可以先从人物动机、核心冲突和世界规则三个方向拆开看。"

      nonce ->
        "可以先从人物动机 #{nonce}、核心冲突和世界规则三个方向拆开看。"
    end
  end

  defp frame_message(false, false, false, false, prompt) do
    if candidate_context_followup_prompt?(prompt) do
      nonce = candidate_context_nonce(prompt)
      "沿着人物动机 #{nonce} 这个方向，开场冲突可以从主角想要突破规则、却必须先承受代价开始。"
    else
      "可以，我们先围绕小说创作方向聊下去。"
    end
  end

  # B40 CP1（判断纪元重锚）：旧 envelope 的「缺章节摘要」标记已随帧纪元退役。
  # 质量诊断是否缺当前章材料，只按真实判断 prompt 的作品事实口径判定：
  # 「作品事实」段由生产 judgment_work_facts_section/1 渲染，已写正文为 0 时
  # 明确写「正文统计：N 章中已写 0 章」。此处只读真实 prompt 事实，不识别
  # slice id / 环境变量 / 验收开关；这是确定性替身对当前 prompt 语义的对齐。
  defp quality_context_missing_prompt?(prompt) do
    text = prompt_text(prompt)

    String.contains?(text, "## 当前作品上下文") and
      (String.contains?(text, "正文统计：0 章中已写 0 章") or
         (String.contains?(text, "正文统计：") and String.contains?(text, "已写 0 章")))
  end

  defp context_provided?(prompt) do
    text = prompt_text(prompt)

    String.contains?(text, "当前作品上下文") and
      not String.contains?(text, "（无——这是新对话或尚未创建作品）")
  end

  defp candidate_directions(true, prompt) do
    author_text = author_input_text(prompt)
    high_risk? = contains_any?(author_text, ["高风险", "覆盖主线", "重写设定", "推翻设定"])

    context_nonce =
      author_text
      |> random_identifier_tokens()
      |> Enum.find(&String.starts_with?(&1, @candidate_context_marker))

    first =
      if high_risk? do
        %{
          title: "高风险主线覆盖",
          pitch: "直接覆盖既有主线设定，需要作者再次确认后才能采用。",
          tone_tags: ["主线", "高风险"],
          risk_hint: "high"
        }
      else
        %{
          title: if(context_nonce, do: "人物动机 #{context_nonce}", else: "人物动机"),
          pitch: "从主角最想得到但最难承受的东西切入。",
          tone_tags: ["人物", "冲突"],
          risk_hint: "low"
        }
      end

    [
      first,
      %{
        title: "世界规则",
        pitch: "先确定一个会持续制造选择压力的规则。",
        tone_tags: ["设定", "推进"],
        risk_hint: "low"
      }
    ]
  end

  defp candidate_directions(false, _prompt), do: []

  defp candidate_context_nonce(prompt) do
    prompt
    |> prompt_text()
    |> random_identifier_tokens()
    |> Enum.find(&String.starts_with?(&1, @candidate_context_marker))
  end

  defp tool_narration_response(prompt) do
    cond do
      String.contains?(prompt, "character_design") ->
        "已生成角色设定草案，你可以查看内容后选择采纳、放弃或修改。"

      String.contains?(prompt, "world_building") ->
        "已生成世界设定草案，你可以查看内容后决定是否保存到作品档案。"

      String.contains?(prompt, "prose_writing") ->
        "已生成正文草稿，请先审阅，采纳后才会进入阅读模式。"

      String.contains?(prompt, "plot_outline") ->
        "已生成大纲草案，你可以审阅后决定是否纳入作品结构。"

      true ->
        "已生成创作草稿，你可以继续查看、采纳或修改。"
    end
  end

  # 章节计划主题（确定性、稳定、可支撑长篇），用于 outline_draft 多章生成。
  @outline_chapter_themes ~w(觉醒 试炼 盟约 裂隙 暗流 突围 真相 背叛 抉择 决战 余烬 新生)

  # 分卷卷名：仅在真实规划 prompt 里出现分卷要求时按顺序取用（见 outline_volume_assignments/2）。
  @outline_volume_titles ["第一卷·觉醒", "第二卷·裂变", "第三卷·归墟", "第四卷·长夜"]

  # B11A CP2：卷蓝图行的确定性设计槽内容（VS-00J §2.1）。只由桩在真实 prompt 的
  # 「卷蓝图要求」文本出现时取用，两卷内容不同；高潮章/缓冲章在取值时替换为该卷内
  # 真实章标题（见 volume_blueprint_slots/2）——桩不产章号引用。
  @outline_volume_blueprint_slots [
    %{
      goal_conflict: "查清灵气账单被篡改的第一条线索",
      arc_stage: "从旁观者变成愿意下场的调查者",
      map_boundary: "下城区的旧灯街与地下账房",
      subplots_start: "旧友重逢",
      subplots_advance: "账房线人交易",
      subplots_close: "灯街守夜人倒戈",
      payoff_density: "每两章一次当面交锋",
      new_characters: "灯街守夜人",
      new_settings: "灵气配额账本",
      new_maps: "地下账房"
    },
    %{
      goal_conflict: "在频段封锁前夺回被抽走的城市灵气",
      arc_stage: "从被追捕的证人变成公开对抗的发起者",
      map_boundary: "贯穿全城的中继塔与废弃调度站",
      subplots_start: "官方调查组内部线人",
      subplots_advance: "中继塔潜入行动",
      subplots_close: "旧灯街盟友的债务清偿",
      payoff_density: "卷末连续三章升级",
      new_characters: "调度站退役工程师",
      new_settings: "灵气频段契约",
      new_maps: "废弃调度站"
    }
  ]

  # 2026-11-06 裁决 A：识别谓词（修订标题/输出契约等）读完整请求文本（system 规则 +
  # 材料），brief/context 与生成仍以当前操作材料为准，避免历史材料污染本阶段。
  defp creative_items_response(recognition, materials \\ nil) do
    materials = materials || recognition
    {brief, context} = creative_prompt_parts(materials)

    if scope_operation(materials)["artifact_type"] == "prose_formatting_plan",
      do: formatting_plan_items(materials, context),
      else: creative_content_items(recognition, materials, brief, context)
  end

  defp creative_content_items(recognition, materials, brief, context) do
    if SliceVerifyQualityRevision.matches?(materials) do
      # B71 质量卡修订：只改 finding 命中的句段，范围外逐字节保留；不输出普通首稿。
      quality_revision_items(materials)
    else
      creative_content_items_cond(recognition, materials, brief, context)
    end
  end

  defp creative_content_items_cond(recognition, materials, brief, context) do
    cond do
      # B28 CP1.5：章级修订任务（chapter-scoped）确定性产出覆盖顺序完整稿。
      # format_only：返回整章基线原文（允许的空白归一后等价）；content_revision：
      # 只落实作者原话里明确写出的“X 改成/改为/→ Y”，其余逐字保留。
      chapter_revision_prompt?(materials) ->
        chapter_revision_items(materials, brief, context)

      # Q1c：真实已采纳来源优先于泛 revision 夹具；不以模型简述猜测来源。
      # revision_of / supersedes_ref 由 application 绑定，provider 不伪造链字段。
      SliceVerifyPendingRevision.adopted_matches?(materials) ->
        original = context |> String.split("：\n", parts: 2) |> List.last()

        [
          %{
            item_id: "adopted_revision_#{:erlang.phash2(materials)}",
            title: "岑舟与青云宗 · 年龄修订稿",
            body: String.replace(original, "二十五岁", "三十岁"),
            rationale: "按作者要求把岑舟年龄从二十五岁改为三十岁，其他内容保持不变。"
          }
        ]

      # pending 修订消费当前结构化任务，简述中的引用不改变任务类型。
      SliceVerifyPendingRevision.matches?(materials) ->
        SliceVerifyPendingRevision.items(materials, context)

      # 章节计划（plot_outline -> outline_draft）确定性产出多章，让 plan-minimum 等 slice
      # 在离线 provider 下也能演练「生成结构化章节计划」。
      outline_plan_prompt?(materials) ->
        outline_chapter_items(brief, context)

      # AU-09：作者明确要多个角色候选（“两个/几个/候选/不同方向”）时确定性产出 2 条独立候选，
      # 让逐候选采纳 slice 在离线 provider 下也能演练；普通“设计一个角色”仍单条。
      multi_character_candidate_prompt?(materials, brief) ->
        character_candidate_items(materials, brief, context)

      # AU-09：角色演化记忆草稿（采纳后写角色记忆，非主档案）。
      character_evolution_seed_prompt?(materials) ->
        [character_evolution_item(brief, context)]

      true ->
        default_creative_content_items(recognition, materials, brief, context)
    end
  end

  defp default_creative_content_items(recognition, materials, brief, context) do
    text = [brief, context] |> Enum.reject(&(&1 == "")) |> Enum.join("\n")
    fingerprint = text |> :erlang.phash2() |> Integer.to_string(36)

    item =
      %{
        item_id: "slice_item_#{fingerprint}_1",
        title: creative_title(materials, brief, fingerprint),
        body: creative_body(materials, brief, context),
        rationale: creative_rationale(recognition, brief)
      }
      |> maybe_put_narrative_role(materials, brief)

    if prose_fragment_prompt?(materials) do
      %{
        items: [item],
        companion_artifacts: prose_companion_artifacts(brief, fingerprint),
        self_report: creative_self_report(context, materials)
      }
    else
      [item]
    end
  end

  # 仅供机械回归，真实创作判断以 real provider 场景验收。
  defp formatting_plan_items(prompt, context) do
    [_, encoded] = String.split(context, "## 可选换行边界（绑定当前章版本）\n", parts: 2)

    view =
      encoded
      |> String.split("\n\n## 待调整的原分段方案", parts: 2)
      |> hd()
      |> String.trim()
      |> Jason.decode!()

    boundary = Enum.find(view["boundaries"], &(&1["lines"] == 0)) || hd(view["boundaries"])

    [
      %{
        item_id: "formatting_#{:erlang.phash2(prompt)}",
        title: "分段方案",
        body: "调整一处换行。",
        rationale: "确定性计划传递测试。",
        line_break_changes: [
          %{
            boundary_id: boundary["boundary_id"],
            lines: if(boundary["lines"] == 2, do: 1, else: 2)
          }
        ]
      }
    ]
  end

  defp chapter_revision_prompt?(prompt) do
    task = get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["authoring_task"]) || %{}

    scope_operation(prompt)["artifact_type"] == "prose_fragment" and
      get_in(task, ["scope", "modification_scope"]) in [
        "target_segments",
        "whole_chapter",
        "format_only"
      ]
  end

  defp chapter_revision_items(prompt, brief, context) do
    task = get_in(TestProviderPrompt.scope_content(prompt), ["authoring_task"])
    modification_scope = get_in(task, ["scope", "modification_scope"])

    if modification_scope == "target_segments" do
      context
      |> chapter_revision_targets()
      |> Enum.map(fn target ->
        %{
          item_id: "chapter_revision_#{:erlang.phash2(prompt)}_#{target["segment_id"]}",
          title: "指定片段修订稿",
          target_segment_ids: [Map.fetch!(target, "segment_id")],
          body: apply_explicit_changes(Map.fetch!(target, "text"), brief),
          rationale: "按作者要求修订所选片段，保留其它正文。"
        }
      end)
    else
      base = chapter_revision_base_text(prompt, context, task)

      [
        %{
          item_id: "chapter_revision_#{:erlang.phash2(prompt)}",
          title: if(modification_scope == "format_only", do: "整章排版修订稿", else: "整章内容修订稿"),
          body:
            if(modification_scope == "format_only",
              do: base,
              else: apply_explicit_changes(base, brief)
            ),
          rationale: "按作者要求修订完整正文，保留未要求改动的内容。"
        }
      ]
    end
  end

  defp chapter_revision_targets(context) do
    [_, encoded] = String.split(context, "## 本轮局部修订目标段\n", parts: 2)
    encoded |> String.split("\n\n##", parts: 2) |> hd() |> String.trim() |> Jason.decode!()
  end

  defp chapter_revision_base_text(prompt, context, task) do
    chapter_ref = get_in(task, ["scope", "target_chapter_ref"])

    if Enum.any?(
         task["materials"] || [],
         &(&1["kind"] == "observation" and &1["ref"] == chapter_ref)
       ) do
      supplied_chapter_text(prompt, task)
    else
      case String.split(context, "：\n", parts: 2) do
        [_prefix, rest] -> String.trim_trailing(rest)
        _ -> String.trim(context)
      end
    end
  end

  # 仅替身消费真实已供应章页；不读取仓库，也不承担生产授权或版本判定。
  defp supplied_chapter_text(prompt, task) do
    scope = task["scope"]
    expected = Map.new(scope["expected_base_versions"] || [], &{&1["ref"], &1["version"]})

    pages =
      prompt
      |> RequestIR.usable_observations()
      |> Enum.filter(fn
        %{content: %{"tool" => "chapter_read"}, coverage: coverage, versions: versions} = page ->
          page[:provenance] != "application" and
            coverage["chapter_ref"] == scope["target_chapter_ref"] and map_size(versions) > 0 and
            Enum.all?(versions, fn {ref, version} ->
              Map.fetch(expected, ref) == {:ok, version}
            end)

        _ ->
          false
      end)
      |> Enum.uniq_by(
        &{&1.coverage, &1.content["summary"], &1.content["source_hash"], &1.versions}
      )
      |> Enum.sort_by(& &1.coverage["prose_range"]["start"])

    with true <- map_size(expected) > 0,
         [hash] when is_binary(hash) and hash != "" <-
           Enum.uniq(Enum.map(pages, & &1.content["source_hash"])),
         true <- scope["base_hash"] in [nil, hash],
         [total] when is_integer(total) and total > 0 <-
           Enum.uniq(Enum.map(pages, & &1.coverage["prose_total_chars"])),
         ^expected <- Enum.reduce(pages, %{}, &Map.merge(&2, &1.versions)) do
      supplied_chapter_pages_text(pages, total)
    else
      _ -> raise ArgumentError, "slice_verify chapter pages do not match the actual task baseline"
    end
  end

  defp supplied_chapter_pages_text(pages, total) do
    {parts, finish} =
      Enum.reduce(pages, {[], 1}, fn page, {parts, cursor} ->
        range = page.coverage["prose_range"]

        if range["start"] != cursor,
          do: raise(ArgumentError, "slice_verify chapter pages are incomplete or overlap")

        {parts ++ [supplied_chapter_page_text(page)], range["end"] + 1}
      end)

    if finish != total + 1,
      do: raise(ArgumentError, "slice_verify chapter pages are incomplete")

    Enum.join(parts)
  end

  defp supplied_chapter_page_text(page) do
    %{"start" => start, "end" => finish} = page.coverage["prose_range"]
    total = page.coverage["prose_total_chars"]
    marker = "【正文】第 #{start}–#{finish} 字符 / 共 #{total} 字符（有效字数 "

    with [_, rest] <- String.split(page.content["summary"], marker),
         [_header, body] <- String.split(rest, "\n", parts: 2),
         true <- finish >= start,
         text = String.slice(body, 0, finish - start + 1),
         true <- String.length(text) == finish - start + 1 do
      text
    else
      _ -> raise ArgumentError, "slice_verify chapter page has no complete supplied prose"
    end
  end

  defp apply_explicit_changes(text, brief) do
    ~r/((?:[0-9]+|[一二三四五六七八九十百千两]+)[^\s，。；：]{0,4})(?:改成|改为|→)([^，。；：\s]{1,16})/u
    |> Regex.scan(brief)
    |> Enum.reduce(text, fn
      [_, from, to], acc -> String.replace(acc, from, to)
      _, acc -> acc
    end)
  end

  # B71：真实质量卡修订 fixture。原文取自当前 operation scope 的「上下文」精确字节，
  # 范围只取修订要求里的「位置：第 N–M 句」；按句边界替换命中句段，命中范围前后的
  # 字节（含换行与 nonce 行）原样拼接。本函数只在 test/support 使用，不复刻生产 ScopeGuard。
  defp quality_revision_items(prompt) do
    {_brief, context} = creative_prompt_parts(prompt)
    original = context |> String.split("：\n", parts: 2) |> List.last()
    revised = replace_sentence_ranges(original, quality_revision_ranges(prompt))

    %{
      items: [
        %{
          item_id: "quality_revision_#{:erlang.phash2(prompt)}",
          title: quality_revision_title(context),
          body: revised,
          rationale: "仅改写质量发现命中的句段；范围外正文与原暗码逐字节保留。"
        }
      ],
      self_report: %{
        assumptions: ["按当前质量修订要求与命中范围做局部改写"],
        intended_reader_effect: nil,
        used_context_refs: [],
        risk_flags: []
      }
    }
  end

  defp quality_revision_title(context) do
    case Regex.run(~r/原正文(?:（(.+?)）)?：/u, context) do
      [_, title | _] when is_binary(title) and title != "" -> "#{title}（修订）"
      _ -> "局部修订稿"
    end
  end

  defp quality_revision_ranges(prompt) do
    ~r/位置：第\s*(\d+)(?:\s*[–—\-~至]\s*(\d+))?\s*句/u
    |> Regex.scan(scope_operation(prompt)["revision"] || "")
    |> Enum.flat_map(fn
      [_, start, stop] when stop not in [nil, ""] ->
        range(start, stop)

      [_, start | _] ->
        range(start, start)

      _ ->
        []
    end)
  end

  defp range(start_digits, stop_digits) do
    with start when is_integer(start) <- positive_integer(start_digits),
         stop when is_integer(stop) and stop >= start <- positive_integer(stop_digits) do
      [{start, stop}]
    else
      _ -> []
    end
  end

  defp positive_integer(value) when is_binary(value) do
    case Integer.parse(value) do
      {integer, ""} when integer > 0 -> integer
      _ -> nil
    end
  end

  defp positive_integer(value) when is_integer(value) and value > 0, do: value
  defp positive_integer(_value), do: nil

  defp replace_sentence_ranges(body, []) when is_binary(body), do: body

  defp replace_sentence_ranges(body, ranges) when is_binary(body) and is_list(ranges) do
    spans = sentence_spans(body)

    ranges
    |> Enum.map(&range_span(&1, spans))
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
    |> Enum.sort_by(fn {start, _stop} -> -start end)
    |> Enum.reduce(body, fn {start, stop}, acc ->
      prefix = binary_part(acc, 0, start)
      suffix = binary_part(acc, stop, byte_size(acc) - stop)
      prefix <> local_revision_text() <> suffix
    end)
  end

  defp replace_sentence_ranges(body, _ranges), do: body

  defp range_span({start_index, end_index}, spans) when is_integer(start_index) do
    with {first_start, _first_stop} <- Enum.at(spans, start_index - 1),
         {_last_start, last_stop} <- Enum.at(spans, end_index - 1) do
      {first_start, last_stop}
    else
      _ -> nil
    end
  end

  defp range_span(_range, _spans), do: nil

  # 单句 = 非终止标点片段 + 一个终止标点；行首空白不并入句段，从而保留在替换范围外。
  defp sentence_spans(body) do
    ~r/[^。！？!?]+[。！？!?]?/u
    |> Regex.scan(body, return: :index)
    |> Enum.map(fn [{start, length}] ->
      text = binary_part(body, start, length)
      leading = byte_size(text) - byte_size(String.trim_leading(text))
      {start + leading, start + length}
    end)
    |> Enum.reject(fn {start, stop} ->
      start >= stop or String.trim(binary_part(body, start, stop - start)) == ""
    end)
  end

  defp local_revision_text do
    "他猛地侧身让过刃锋，反手一刀劈在傀儡关节上；格挡的火星还没落下，退路已经被这一击撞开。"
  end

  defp record_exchange(prompt_text, prompt, model, params, ctx, result) do
    case Application.get_env(:novel_telemetry, :llm_log_dir) do
      dir when is_binary(dir) and dir != "" ->
        File.mkdir_p!(dir)
        file = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

        line =
          exchange_record(prompt_text, prompt, model, params, ctx, result)
          |> Jason.encode!()

        File.write!(file, line <> "\n", [:append])

      _ ->
        :ok
    end
  rescue
    _error -> :ok
  catch
    _kind, _reason -> :ok
  end

  # 记录边界只写实际收到的请求：canonical IR 记录真实版本/消息/工具/projection，
  # 非 IR 请求如实标记为 text/v1；落盘前仅裁剪既定 private 字段，不改原请求。
  # 本地 fixture 不伪装成 HTTP 响应，也不把重建的文本视图写成实际请求。
  defp exchange_record(prompt_text, prompt, model, params, ctx, result) do
    request = request_record(prompt, prompt_text)
    refs = execution_refs(ctx)

    %{
      ts: DateTime.utc_now() |> DateTime.to_iso8601(),
      provider: "slice_verify",
      prompt: request.prompt,
      request_format: request.format,
      response_format: "fixture_provider_result/v1",
      request_body: request.body,
      tools: request.tools,
      tool_choice: request.tool_choice,
      model: model,
      inference_params: plain(params),
      work_id: Logger.metadata()[:work_id],
      session_id: Logger.metadata()[:session_id],
      turn_id: Logger.metadata()[:turn_id],
      provider_call_ref: refs.call,
      provider_run_ref: refs.run
    }
    |> Map.merge(response_record(result))
  end

  defp request_record(%NovelCommon.RequestIR{} = ir, _prompt_text) do
    %{
      format: ir.ir_version,
      prompt: nil,
      body: %{
        ir_version: ir.ir_version,
        run: ir.run,
        system: ir.system,
        messages: prune_private(ir.messages),
        tools: ir.tools,
        projection: ir.projection,
        refs: ir.refs
      },
      tools: ir.tools,
      tool_choice: RequestIR.Tools.tool_choice(ir)
    }
  end

  defp request_record(prompt, _prompt_text) when is_binary(prompt) do
    %{format: "text/v1", prompt: prompt, body: %{text: prompt}, tools: [], tool_choice: nil}
  end

  defp request_record(prompt, _prompt_text) when is_list(prompt) or is_map(prompt) do
    messages = request_messages(prompt)
    tools = WireToolFacts.specs(prompt)
    tool_choice = WireToolFacts.choice(prompt)

    %{
      format: "text/v1",
      prompt: nil,
      body: %{messages: prune_private(messages), tools: tools, tool_choice: tool_choice},
      tools: tools,
      tool_choice: tool_choice
    }
  end

  defp request_record(_prompt, _prompt_text) do
    %{format: "text/v1", prompt: nil, body: %{}, tools: [], tool_choice: nil}
  end

  defp request_messages(%{messages: messages}) when is_list(messages), do: messages
  defp request_messages(messages) when is_list(messages), do: messages
  defp request_messages(_prompt), do: []

  # 只裁既定 private 字段；其余消息/工具/参数保持实际请求原样。
  defp prune_private(messages) when is_list(messages) do
    Enum.map(messages, fn
      message when is_map(message) ->
        Map.drop(message, [
          :provider_state,
          :provider_session,
          "provider_state",
          "provider_session"
        ])

      other ->
        other
    end)
  end

  defp prune_private(other), do: other

  defp execution_refs(ctx) when is_map(ctx) do
    %{
      call: Map.get(ctx, :provider_call_ref),
      run: Map.get(ctx, :provider_run_id)
    }
  end

  defp execution_refs(_ctx), do: %{call: nil, run: nil}

  defp response_record({:ok, %Result{} = result}) do
    %{
      response: %{
        status: "ok",
        body: %{
          content: result.content,
          tool_calls: plain(result.tool_calls),
          usage: plain(result.usage)
        }
      }
    }
  end

  defp response_record({:error, error}) do
    %{response: %{status: "error", body: %{error: plain(error)}}}
  end

  # 把 fixture 返回的结构体归一成可编码纯数据；原生 id 与 raw arguments 原样保留。
  defp plain(%_{} = struct), do: struct |> Map.from_struct() |> plain()

  defp plain(map) when is_map(map),
    do: Map.new(map, fn {key, value} -> {plain(key), plain(value)} end)

  defp plain(list) when is_list(list), do: Enum.map(list, &plain/1)
  defp plain(tuple) when is_tuple(tuple), do: tuple |> Tuple.to_list() |> Enum.map(&plain/1)
  defp plain(value), do: value

  defp character_evolution_seed_prompt?(prompt),
    do: scope_operation(prompt)["artifact_type"] == "character_evolution_seed"

  # 角色演化记忆草稿：从 brief 派生 memory_subtype（关系/当前状态/演化），采纳后写对应角色 MemoryType。
  defp character_evolution_item(brief, context) do
    fingerprint = [brief, context] |> Enum.join("\n") |> :erlang.phash2() |> Integer.to_string(36)
    text = to_string(brief)

    subtype =
      cond do
        contains_any?(text, ["关系", "结盟", "反目", "决裂", "敌对", "背叛", "联手"]) -> "RELATIONSHIP"
        contains_any?(text, ["当前状态", "现状", "此刻", "目前", "伤势", "处境", "所在"]) -> "CURRENT_STATE"
        true -> "CHARACTER_PROFILE"
      end

    # 保留 user 输入中的随机标识符（nonce），证明采纳的角色记忆来自本轮输入而非 fixture。
    nonces =
      (random_identifier_tokens(text) ++ random_identifier_tokens(context))
      |> Enum.take(2)
      |> Enum.join("、")

    body_nonce = if nonces == "", do: "", else: "（线索：#{nonces}）"

    %{
      item_id: "slice_evo_#{fingerprint}_1",
      title: "林烬：演化事件 #{String.slice(fingerprint, 0, 4)}",
      body: "林烬随剧情发生演化#{body_nonce}。本条只记录该演化事实，不重写角色主档案。",
      rationale: "记录角色随剧情的连续性变化，供后续创作召回。",
      memory_subtype: subtype
    }
  end

  defp multi_character_candidate_prompt?(prompt, brief) do
    character_seed_prompt?(prompt) and
      contains_any?(to_string(brief), [
        "两个",
        "二个",
        "两位",
        "几个",
        "多个",
        "数个",
        "多位",
        "候选",
        "不同方向"
      ])
  end

  # 两条取向明显不同、各自独立可采纳的角色候选（item_id/标题各不相同，便于逐项采纳断言）。
  defp character_candidate_items(prompt, brief, context) do
    fingerprint = [brief, context] |> Enum.join("\n") |> :erlang.phash2() |> Integer.to_string(36)
    suffix = String.slice(fingerprint, 0, 4)

    [
      %{
        item_id: "slice_char_#{fingerprint}_1",
        title: "沈砚 #{suffix}",
        body: character_body(brief, context),
        rationale: "候选一：冷峻克制的稽查官方向。"
      },
      %{
        item_id: "slice_char_#{fingerprint}_2",
        title: "云栖 #{suffix}",
        body: character_body(brief, context),
        rationale: "候选二：游离于秩序之外的线人方向。"
      }
    ]
    |> Enum.map(&maybe_put_narrative_role(&1, prompt, brief))
  end

  defp outline_plan_prompt?(prompt),
    do: scope_operation(prompt)["artifact_type"] == "outline_draft"

  defp character_seed_prompt?(prompt),
    do: scope_operation(prompt)["artifact_type"] == "character_seed"

  # character_seed 草稿按 user brief 中的角色类型词派生结构化叙事角色（确定性 fixture）。
  defp maybe_put_narrative_role(item, prompt, brief) do
    if character_seed_prompt?(prompt) do
      case brief_narrative_role(to_string(brief)) do
        nil -> item
        role -> Map.put(item, :narrative_role, role)
      end
    else
      item
    end
  end

  defp brief_narrative_role(text) do
    cond do
      String.contains?(text, "反派") -> "ANTAGONIST"
      String.contains?(text, "配角") -> "SUPPORTING"
      String.contains?(text, "次要") or String.contains?(text, "龙套") -> "MINOR"
      String.contains?(text, "群像") -> "ENSEMBLE_POV"
      String.contains?(text, "主角") or String.contains?(text, "主人公") -> "PROTAGONIST"
      true -> nil
    end
  end

  defp world_setting_prompt?(prompt),
    do:
      scope_operation(prompt)["artifact_type"] in [
        "world_setting",
        "foreshadowing_seed",
        "world_rule_seed",
        "style_rule_seed",
        "constraint_seed"
      ]

  defp prose_fragment_prompt?(prompt),
    do: scope_operation(prompt)["artifact_type"] == "prose_fragment"

  # P1 R2：仅 test/support provider 的确定性语义 fixture。真实作者请求同时明确新角色、
  # 伏笔、世界规则和后续约束时，正文调用按生产 contract 同轮返回四类 companion seed；
  # 普通正文请求保持 []，不为凑数伪造设定。
  defp prose_companion_artifacts(brief, fingerprint) do
    if contains_any?(brief, ["岑雾", "灯禁", "前三章不揭示"]) do
      [
        %{
          artifact_type: "character_seed",
          item_id: "slice_companion_character_#{fingerprint}",
          title: "岑雾",
          body: "巡夜人，负责追查城中违规点灯者。",
          rationale: "作者要求在本轮正文中新引入岑雾。",
          narrative_role: "SUPPORTING",
          role: "巡夜人"
        },
        %{
          artifact_type: "foreshadowing_seed",
          item_id: "slice_companion_foreshadow_#{fingerprint}",
          title: "第三盏灯的蓝灰",
          body: "第三盏灯熄灭后留下无法擦除的蓝灰。",
          rationale: "正文中新埋且尚未回收的线索。"
        },
        %{
          artifact_type: "world_rule_seed",
          item_id: "slice_companion_rule_#{fingerprint}",
          title: "夜间灯禁",
          body: "日落后点亮第三盏灯会引来巡夜人。",
          rationale: "本轮正文建立、会持续约束人物行动的世界规则。"
        },
        %{
          artifact_type: "constraint_seed",
          item_id: "slice_companion_constraint_#{fingerprint}",
          title: "前三章不揭示灯禁源头",
          body: "前三章不得解释灯禁与蓝灰的真正来源。",
          rationale: "作者在本轮创作简述中明确提出的后续约束。"
        }
      ]
    else
      []
    end
  end

  defp creative_self_report(context, materials) do
    %{
      assumptions: ["按目标章结构和 ReaderEffectBrief 生成正文草稿"],
      intended_reader_effect: reader_effect_from_context(context),
      used_context_refs: creative_used_context_refs(materials),
      risk_flags: ["WARN: 章尾钩子强度需作者审阅"]
    }
  end

  defp creative_used_context_refs(%RequestIR{} = request) do
    (RequestIR.usable_base_refs(request) ++ RequestIR.usable_observation_refs(request))
    |> Enum.map(fn
      %{ref: ref} -> ref
      %{"ref" => ref} -> ref
      ref when is_binary(ref) -> ref
    end)
    |> Enum.uniq()
  end

  defp creative_used_context_refs(_request), do: []

  defp reader_effect_from_context(context) do
    case Regex.run(~r/目标情绪[:：]\s*([^\n]+)/u, context) do
      [_, emotion] -> String.trim(emotion)
      _ -> "按 ReaderEffectBrief 制造紧张和期待"
    end
  end

  # 章节计划生成具备增量感知（与真实 LLM 行为对称）：上下文里已有 N 章时，
  # 新计划从第 N+1 章接续编号（标题不与既有章相撞 → 采纳物化按 title 幂等追加）。
  defp outline_chapter_items(brief, context) do
    case scoped_planning_scope(context) do
      nil -> unscoped_outline_chapter_items(brief, context)
      scope -> scoped_outline_chapter_items(brief, context, scope)
    end
  end

  # B11A CP3：开新卷动作的 scope-aware 产出——真实 context_text 里出现产品
  # 「本轮规划范围（机械给定，不得改）」段时，本轮只产下一卷：一条卷蓝图行 + 该卷
  # 开篇 3 章（章号从 scope 的下一章号起、逐章标注所属卷）。无该段时走既有全量产出，
  # 与今天逐字节等价。桩只认真实产品 prompt 文本，不认 slice id / env。
  defp scoped_planning_scope(context) do
    text = to_string(context)

    with true <- String.contains?(text, "本轮规划范围（机械给定，不得改）"),
         [_, next_seq_digits] <- Regex.run(~r/本轮只规划下一卷：第\s*(\d+)\s*卷/u, text),
         [_, next_chapter_digits] <- Regex.run(~r/下一章号从\s*(\d+)\s*开始/u, text),
         {next_seq, ""} <- Integer.parse(next_seq_digits),
         {next_chapter, ""} <- Integer.parse(next_chapter_digits),
         true <- next_seq > 0 and next_chapter > 0 do
      %{
        next_seq: next_seq,
        next_chapter_seq: next_chapter,
        volume_title: volume_title(next_seq - 1)
      }
    else
      _ -> nil
    end
  end

  defp scoped_outline_chapter_items(brief, context, scope) do
    fingerprint =
      [brief, context]
      |> Enum.reject(&(&1 == ""))
      |> Enum.join("\n")
      |> :erlang.phash2()
      |> Integer.to_string(36)

    chapters =
      @outline_chapter_themes
      |> Enum.take(3)
      |> Enum.with_index()
      |> Enum.map(fn {theme, index} ->
        n = scope.next_chapter_seq + index
        seq = n |> Integer.to_string() |> String.pad_leading(2, "0")

        %{
          item_id: "slice_outline_#{fingerprint}_#{n}",
          title: "第#{seq}章：#{theme}",
          body: outline_chapter_body(theme, n, scope.volume_title),
          rationale: nil
        }
      end)

    chapter_titles = Enum.map(chapters, & &1.title)
    blueprint_line = volume_blueprint_line(scope.volume_title, scope.next_seq, chapter_titles)

    append_volume_blueprint_lines(chapters, [blueprint_line])
  end

  defp unscoped_outline_chapter_items(brief, context) do
    fingerprint =
      [brief, context]
      |> Enum.reject(&(&1 == ""))
      |> Enum.join("\n")
      |> :erlang.phash2()
      |> Integer.to_string(36)

    start = existing_chapter_count(context) + 1
    volume_titles = outline_volume_assignments(context, length(@outline_chapter_themes))

    @outline_chapter_themes
    |> Enum.with_index()
    |> Enum.map(fn {theme, index} ->
      n = start + index
      seq = n |> Integer.to_string() |> String.pad_leading(2, "0")

      %{
        item_id: "slice_outline_#{fingerprint}_#{n}",
        title: "第#{seq}章：#{theme}",
        body: outline_chapter_body(theme, n, Enum.at(volume_titles, index)),
        rationale: nil
      }
    end)
    |> append_volume_blueprint_lines(outline_volume_blueprint_lines(context, start))
  end

  # 卷蓝图行必须落在 content 的独立行上：`items_to_content/2` 把 item 渲染为
  # `title: body` 再按行交给 `ChapterPlanParser`。塞进 title 同行会被当成章标题的
  # 一部分而解析不到；若把行放在 body **最前面**，则 `title: \n卷蓝图…` 会让首行
  # 止于 `title:`（ASCII 冒号后无内容），章标题被解析成「第01章：觉醒:」带尾冒号。
  # 因此把行追加到第一个 item body 末尾：解析器先抽离卷蓝图行再解析章块，章标题/
  # 章正文/逐章卷归属全部不受影响。
  defp append_volume_blueprint_lines(items, []), do: items

  defp append_volume_blueprint_lines([first | rest], lines) do
    [%{first | body: first.body <> "\n" <> Enum.join(lines, "\n")} | rest]
  end

  # B11A CP2（VS-00J §3.1）：只在**真实规划 prompt 里出现卷蓝图要求**时产出卷蓝图行。
  # 该要求由 `NovelDomain.WorkSkeleton.volume_directive/1` 多卷时渲染，只有作品立了
  # `planned_volumes > 1` 才出现在上下文段。桩只认这段真实产品文本，不认 slice
  # id / 环境变量：没有要求就不产蓝图行，单卷/旧路径逐字节等价（I-VOL-4）。
  defp outline_volume_blueprint_lines(context, start) do
    context = to_string(context)

    with true <- String.contains?(context, "卷蓝图要求"),
         volume_count when is_integer(volume_count) and volume_count > 1 <-
           requested_volume_count(context) do
      volume_count
      |> outline_volume_chapter_titles(start)
      |> Enum.with_index()
      |> Enum.map(fn {chapter_titles, index} ->
        volume_blueprint_line(volume_title(index), index + 1, chapter_titles)
      end)
    else
      _ -> []
    end
  end

  # 每卷在本次规划批次里的真实章标题（与卷分组同源：volume_chunk_sizes/2），供
  # 卷蓝图的高潮章/缓冲章只写章标题（VS-00J §2.1 引用口径）。
  defp outline_volume_chapter_titles(volume_count, start) do
    chapter_titles =
      @outline_chapter_themes
      |> Enum.with_index()
      |> Enum.map(fn {theme, index} ->
        n = start + index
        "第#{n |> Integer.to_string() |> String.pad_leading(2, "0")}章：#{theme}"
      end)

    volume_chunk_sizes(length(chapter_titles), volume_count)
    |> Enum.map_reduce(chapter_titles, fn size, rest ->
      {Enum.take(rest, size), Enum.drop(rest, size)}
    end)
    |> elem(0)
  end

  defp volume_blueprint_line(title, seq, chapter_titles) do
    slots = volume_blueprint_slots(seq, chapter_titles)

    [
      {"目标冲突", slots.goal_conflict},
      {"弧光阶段", slots.arc_stage},
      {"地图边界", slots.map_boundary},
      {"支线启动", slots.subplots_start},
      {"支线推进", slots.subplots_advance},
      {"支线收束", slots.subplots_close},
      {"高潮章", slots.climaxes},
      {"爽点密度", slots.payoff_density},
      {"缓冲章", slots.buffers},
      {"新人物", slots.new_characters},
      {"新设定", slots.new_settings},
      {"新地图", slots.new_maps}
    ]
    |> Enum.map_join("｜", fn {label, value} -> "#{label}：#{value}" end)
    |> then(&"卷蓝图：#{title}｜序号：#{seq}｜#{&1}")
  end

  defp volume_blueprint_slots(seq, chapter_titles) do
    content =
      Enum.at(@outline_volume_blueprint_slots, seq - 1, default_volume_blueprint_slots(seq))

    content
    |> Map.put(:climaxes, List.last(chapter_titles) || "待定")
    |> Map.put(:buffers, Enum.at(chapter_titles, div(length(chapter_titles), 2)) || "待定")
  end

  # 第 3 卷及以后的规划（其它场景的 planned_volumes > 2）也要每卷一行蓝图；
  # 内容诚实派生自序号，不伪造具体情节。
  defp default_volume_blueprint_slots(seq) do
    %{
      goal_conflict: "推进第#{seq}卷的核心冲突",
      arc_stage: "人物弧光进入第#{seq}阶段",
      map_boundary: "第#{seq}卷舞台",
      subplots_start: "第#{seq}卷新支线",
      subplots_advance: "第#{seq}卷主线推进",
      subplots_close: "第#{seq}卷旧支线收束",
      payoff_density: "每三章一个爽点",
      new_characters: "第#{seq}卷新角色",
      new_settings: "第#{seq}卷新设定",
      new_maps: "第#{seq}卷新地图"
    }
  end

  # 场次逐场标注（NEM04 刀③）：真实 prompt 已要求逐场计划，桩按同格式产两场，
  # 复刻真实模型行为；解析/简报多场展开由 production 完成，桩不感知任何 slice。
  defp outline_chapter_body(theme, n, volume_title) do
    """
    章功能定位：#{outline_chapter_role(n)}
    情节推进：围绕「#{theme}」推进主线第 #{n} 阶段。
    人物变化：视角人物在「#{theme}」压力下完成一次选择升级。
    信息释放：释放与「#{theme}」相关的新线索。
    伏笔动作：埋下「#{theme}」后续回收点。
    情绪定位：紧张、期待。
    章首拉力：以「#{theme}」相关异常开场。
    章尾断章：在「#{theme}」线索刚要揭晓时切断。
    场次：#{theme}对峙｜目标：把「#{theme}」的冲突推到当面摊牌｜议程：主角要真相、对手要脱身｜情绪：紧张
    场次：#{theme}收线｜目标：拿到「#{theme}」的关键线索并付出代价｜情绪：期待
    字数与场次：约 3000 字，2 场。
    """
    |> String.trim()
    |> append_volume_line(volume_title)
  end

  defp append_volume_line(body, nil), do: body
  defp append_volume_line(body, title), do: body <> "\n所属卷：#{title}"

  # AU08 CP2：卷归属逐章标注只在**真实规划 prompt 里出现分卷要求**时产出。
  # 该要求由 `NovelDomain.WorkSkeleton.volume_directive/1` 渲染，只有作品立了
  # `planned_volumes > 1`（且骨架有目标体量）才会出现在上下文段里。桩只认这段真实
  # 产品文本，不认 slice id / 环境变量：没有要求就不标注，与单卷书逐字节等价。
  defp outline_volume_assignments(context, chapter_count) do
    case requested_volume_count(context) do
      nil ->
        List.duplicate(nil, chapter_count)

      volume_count ->
        chapter_count
        |> volume_chunk_sizes(volume_count)
        |> Enum.with_index()
        |> Enum.flat_map(fn {size, index} -> List.duplicate(volume_title(index), size) end)
    end
  end

  defp requested_volume_count(context) do
    with [_, digits] <- Regex.run(~r/分卷规划要求：全书分\s*(\d+)\s*卷/u, to_string(context)),
         {count, ""} <- Integer.parse(digits),
         true <- count > 1 do
      count
    else
      _ -> nil
    end
  end

  # 故意不均分：首卷让出 1 章给末卷。卷内章数只能从逐章标注读出，验收断言不可能靠
  # 「按章数均分」猜中，从而证明分组来自标注而非事后平均。
  defp volume_chunk_sizes(total, count) do
    base = div(total, count)
    rest = rem(total, count)
    sizes = Enum.map(0..(count - 1), fn i -> base + if(i < rest, do: 1, else: 0) end)

    if count > 1 and hd(sizes) > 1 do
      sizes |> List.update_at(0, &(&1 - 1)) |> List.update_at(count - 1, &(&1 + 1))
    else
      sizes
    end
  end

  defp volume_title(index) do
    Enum.at(@outline_volume_titles, index) || "第#{index + 1}卷·未名"
  end

  defp outline_chapter_role(n) when rem(n, 5) == 0, do: "高潮章"
  defp outline_chapter_role(n) when rem(n, 3) == 0, do: "转折章"
  defp outline_chapter_role(_n), do: "推进章"

  # creative 上下文（DialogueContext.to_prompt_text）的「## 已采纳章节」段行数。
  defp existing_chapter_count(context) do
    case Regex.run(~r/##\s*已采纳章节[^\n]*\n(.*?)(?:\n##|\z)/su, context) do
      [_, block] ->
        block |> String.split("\n") |> Enum.count(&String.match?(&1, ~r/^\s*-\s+/))

      _ ->
        0
    end
  end

  defp plan_response(prompt) do
    author_text = author_input_text(prompt)

    if multi_step_downgrade_prompt?(author_text) do
      multi_step_plan_response()
    else
      single_action_plan_response(prompt, author_text)
    end
  end

  defp profile_routing_response(prompt) do
    author_text = author_input_text_from_profile_route_prompt(prompt)
    normalized = String.downcase(author_text)

    # B23 CP5 fixture：profile routing 步骤若存在，env 开启且作者请求带标记时直接
    # 选跨能力计划工作流（judgment_plan_v1）；否则走既有规则表。仅依据 env + prompt
    # 文本，不识别 slice id。
    {profile_ref, summary, reason_codes} =
      if plan_exhaust_fixture?() and String.contains?(prompt, @plan_exhaust_marker) do
        {"judgment_plan_v1", "模型选择跨能力计划工作流。",
         ["model_profile_selected", "judgment_plan_text_match"]}
      else
        profile_route_match(normalized)
      end

    profile_route_response(profile_ref, summary, reason_codes, author_text)
  end

  # ── 判断①（ADR-0025 CP1 方案 B）：复用路由规则表判形态，复用帧机器产内联回复/候选 ──

  defp judgment_prompt?(%RequestIR{} = prompt, _text),
    do: Enum.any?(WireToolFacts.specs(prompt), &(&1.name == "judgment_decision"))

  defp judgment_prompt?(_prompt, text), do: String.contains?(text, "创作判断器")

  @judgment_capability_for_profile %{
    "character_design_with_context_v1" => "character_design",
    "prose_drafting_with_quality_v1" => "prose_writing",
    "plot_outline_with_context_v1" => "plot_outline",
    "character_evolution_with_context_v1" => "character_evolution",
    "world_building_with_context_v1" => "world_building",
    "readonly_batch_context_v1" => "work_archive_read"
  }

  # B71/G5：作者资料/候选处置是同一类“当前材料意图”，优先于内容里的角色/设定
  # 名词识别，也优先于泛化章节进度匹配。唯一分流点只区分登记原文、修订/放弃候选、
  # 查询资料/候选处置状态；只读当前作者原话与当前 scope 供给状态，不读 DB/ctx，
  # 不靠排除词、nonce 或 slice id。
  defp material_intent(prompt) do
    input = judgment_author_input(prompt)

    cond do
      not is_nil(lifecycle_operation(input)) -> :lifecycle
      registration_source_request?(input) -> :registration
      material_status_query?(prompt, input) -> :status
      true -> nil
    end
  end

  defp registration_source_request?(input) do
    contains_any?(input, [
      "先只记录这份资料",
      "上一条资料原文",
      "重复登记同源样例"
    ])
  end

  defp material_status_query?(prompt, input) do
    material_object? = contains_any?(input, ["资料", "候选", "处置", "采纳", "放弃", "登记"])

    status_word? =
      contains_any?(input, [
        "进度",
        "状态",
        "怎么样",
        "如何",
        "结果",
        "数量",
        "情况",
        "处理到",
        "咋样",
        "怎样"
      ])

    chapter_object? =
      contains_any?(input, ["章节", "章", "正文", "草稿", "全书", "多少字", "写到哪", "写完"])

    cond do
      contains_any?(input, ["读取结果回顾", "会话候选数量", "没说是哪份"]) -> true
      material_object? and status_word? -> true
      generic_progress_query?(input) and not chapter_object? -> material_scope_supplied?(prompt)
      true -> false
    end
  end

  defp generic_progress_query?(input) do
    contains_any?(input, [
      "进度怎么样",
      "进度如何",
      "处理进度",
      "当前进度",
      "进展怎么样",
      "进展如何"
    ])
  end

  defp material_scope_supplied?(prompt) do
    PendingDialogueInput.material_state(prompt).supplied?
  end

  # B71：登记原文与候选处置是“操作”，优先于内容里的角色/设定名词识别。
  # 仅看当前作者输入；不读未提供给模型的 DB/ctx。
  defp registration_or_candidate_handling_request?(prompt) do
    normalized = String.downcase(judgment_author_input(prompt))

    archive_write_text?(normalized) or not is_nil(material_intent(prompt))
  end

  defp judgment_verdict(prompt, source) do
    author_text = judgment_author_input(prompt)
    normalized = String.downcase(author_text)

    # 讨论保护先行（与生产判断 prompt 的判别规则、planner 的 explicit_discussion_only
    # 同语义）：作者显式说"先聊/只聊/不写"时不得进入创作能力，按直接回复处理。
    cond do
      adopted_revision_request?(source) ->
        {"execute", "revise_adopted_content", false}

      message_state_request?(source) ->
        {"reply", nil, false}

      String.contains?(author_text, @awaiting_author_steer_marker) ->
        {"await_author", nil, false}

      # B23 CP5 fixture：仅 test-support env 开启且作者请求带标记时，判断①判 plan
      # → judgment_plan_v1（全只读计划起草/修订由下方 packet 分支给出）。
      plan_exhaust_plan_verdict?(prompt) ->
        {"plan", nil, false}

      conversation_only_text?(normalized) ->
        judgment_verdict_for_profile("conversation_turn_v1", author_text, prompt)

      # Q3b 能力缺口出口：作者要求把内容写入/存进档案——系统当前无直接写入能力，
      # 判诚实缺口回复（capability_gap 子型），路径经 candidate_directions 给出。
      archive_write_text?(normalized) ->
        {"reply", nil, false}

      # CP4（ADR-0025 决策 2）：请求本身包含多个相互依赖的创作阶段 → 制定计划
      # （与生产判断 prompt 的判别规则同语义：单产物即单动作，多阶段才开计划）。
      multi_stage_plan_text?(normalized) ->
        {"plan", nil, false}

      true ->
        {ref, _summary, _reason_codes} = profile_route_match(normalized)
        judgment_verdict_for_profile(ref, author_text, prompt)
    end
  end

  # B23 CP5 fixture：env 开启 + 作者请求带标记时判断①判 plan；env 关闭零行为变化。
  defp plan_exhaust_plan_verdict?(prompt) do
    plan_exhaust_fixture?() and
      String.contains?(judgment_author_input(prompt), @plan_exhaust_marker)
  end

  # 多阶段判定：命中 ≥2 个不同创作能力域即视为多阶段复合请求。
  @plan_stage_probes [
    ["大纲", "章节规划", "梳理"],
    ["重写", "续写", "正文"],
    ["角色档案", "角色演化", "更新相关角色", "人物小传"],
    ["世界观", "伏笔", "门派设定"]
  ]

  defp multi_stage_plan_text?(normalized) do
    @plan_stage_probes
    |> Enum.count(fn probes -> contains_any?(normalized, probes) end)
    |> Kernel.>=(2)
  end

  defp judgment_verdict_for_profile(profile_ref, author_text, prompt) do
    case Map.get(@judgment_capability_for_profile, profile_ref) do
      nil ->
        # AU12 立项修订（B40 §10.2 重锚）：档案概览「提出立项修订」走真实 user_message；
        # 确定性替身按当前判断协议判 execute/world_building（与真实模型选择同一能力），
        # 产物仍走待采纳门与采纳边界，不直接写作品档案。放在未命中 profile 的兜底处，
        # 避免 judgment_verdict 的 cond 继续膨胀（credo complexity 10→9）。
        if work_profile_correction_text?(prompt) do
          {"execute", "world_building", false}
        else
          exploratory =
            not explicit_no_candidate_text?(String.downcase(author_text)) and
              exploratory_prompt_text?(author_text) and
              not candidate_context_followup_prompt?(prompt)

          {"reply", nil, exploratory}
        end

      capability ->
        {"execute", capability, false}
    end
  end

  # AU12：作者通过档案「提出立项修订」发起的世界观/立项修订意图（产品 UI 文案）。
  # 只认该入口的显式措辞，避免把普通「讨论修订」误判为执行。
  defp work_profile_correction_text?(prompt) do
    author_text = judgment_author_input(prompt)

    String.contains?(author_text, "立项") and
      contains_any?(author_text, ["修订", "修改"]) and
      String.contains?(author_text, "不要直接写入作品档案")
  end

  defp judgment_author_input(prompt), do: PendingDialogueInput.author_text(prompt)

  # canonical IR 的当前操作材料只保留 scope + 作者原话，观察在结构化 tool_result 里。
  # 复用生产投影：被 checkpoint 压缩掉的交换不参与；只认最近作者输入之后、与作者
  # 请求同 tool 同 query 且 status ok 的真实 content.summary。
  defp current_observation_summary(prompt, %NovelCommon.RequestIR{} = ir) do
    author_text = judgment_author_input(prompt)

    with tool when is_binary(tool) <- explore_tool_for(author_text),
         query when is_binary(query) <- explore_query_for(tool, author_text) do
      ir
      |> current_observations()
      |> Enum.find_value(&matching_observation_summary(&1, tool, query))
    end
  end

  # 非 canonical 请求（legacy 文本）只能在确有旧探索观察段、且作者目标工具可识别时
  # 复用该段；canonical 不读任何文本观察段，避免作者原文里的旧段头被当观察。
  defp current_observation_summary(prompt, nil) do
    if is_binary(explore_tool_for(judgment_author_input(prompt))) and
         String.contains?(prompt, "## 探索观察") do
      exploration_observation_section(prompt)
    end
  end

  # 已有摘要回复和只读计划收束共用当前轮次的实际观察；不把 refs 当执行记录。
  defp current_observations(%RequestIR{messages: messages} = ir) do
    messages
    |> RequestIR.Compaction.project()
    |> messages_after_last_author()
    |> then(&TestProviderPrompt.visible_observations(%{ir | messages: &1}))
  end

  defp current_observations(_prompt), do: []

  defp messages_after_last_author(messages) do
    last_author_index =
      messages
      |> Enum.with_index()
      |> Enum.reverse()
      |> Enum.find_value(fn {message, index} ->
        if message.role == "user" and message.provenance == "author", do: index
      end)

    case last_author_index do
      nil -> []
      index -> Enum.drop(messages, index + 1)
    end
  end

  defp matching_observation_summary(payload, tool, query) do
    content = Map.get(payload, :content) || %{}

    if Map.get(payload, :status) == "ok" and
         Map.get(content, "tool") == tool and
         Map.get(content, "query") == query do
      case Map.get(content, "summary") do
        summary when is_binary(summary) -> summary
        _ -> nil
      end
    end
  end

  # B71 R1 适配：canonical IR 把观察放在结构化 observation block；旧判断替身
  # （全章分页读取）按渲染文本识别观察段。这里为 IR 提供同一观察事实的只读视图，
  # 仅用于 test-support 替身识别，不伪造/改写真实请求或记录。
  defp request_ir(%NovelCommon.RequestIR{} = ir), do: ir
  defp request_ir(_prompt), do: nil

  defp ir_observation_summaries(%NovelCommon.RequestIR{} = ir) do
    ir
    |> TestProviderPrompt.visible_observations()
    |> Enum.flat_map(&observation_summary_text/1)
  end

  defp memory_recall_answer(%NovelCommon.RequestIR{} = ir, input) do
    query = explore_quoted_term(input)

    Enum.find(ir_observation_summaries(ir), fn summary ->
      String.starts_with?(summary, ["记忆检索「#{query}」", "记忆中未检索到「#{query}」"])
    end)
  end

  defp memory_recall_answer(_ir, _input), do: nil
  defp memory_recall_fixture?(input), do: String.contains?(input, "检索已确认记忆")

  defp observation_summary_text(block) do
    content = Map.get(block, :content) || %{}

    case Map.get(content, "summary") || Map.get(content, :summary) do
      summary when is_binary(summary) -> [summary]
      _ -> []
    end
  end

  defp judgment_narrative_result(prompt, ir, observation) do
    narrative =
      cond do
        # B23-FOLLOWUP：真 no-progress 诱导——两轮都选同一个只读探索（观察字节相同）。
        no_progress_probe_request?(prompt) ->
          no_progress_narrative(prompt)

        # B24 CP3：全章分页读取——按结构观察续页，末页后给引用正文的回复。
        full_read_request?(prompt) ->
          full_read_narrative(prompt, ir)

        # 同次请求选出的真实观察摘要（canonical 结构化匹配 / legacy 旧观察段）。
        is_binary(observation) ->
          exploration_reply_narrative(prompt, observation)

        explore_request_for(prompt, ir) != nil ->
          term = explore_quoted_term(judgment_author_input(prompt))
          "回答这个问题需要正文里的具体事实；我先检索「#{term}」相关的段落再回复你。"

        true ->
          source = ir || prompt
          {action, _capability, exploratory} = judgment_verdict(prompt, source)
          exploratory = exploratory or String.contains?(prompt, @malformed_candidates_marker)
          judgment_narrative_text(action, exploratory, prompt, source)
      end

    Result.new(narrative, usage_for(prompt, narrative))
  end

  # ── B23-FOLLOWUP：判断循环「真 no-progress」确定性替身 ────────────────────
  # 作者文本含标记时，两轮判断都选择同一个只读探索（archive_read/profile，字节稳定）
  # → 两次 observation 逐字相同 → 第二次 progress_signature 与第一次相同（B24 CP2
  # 已去 sequence）→ runtime 既有 apply_progress_signature 命中 no_progress，
  # 停等 awaiting_author 且丢弃空转步产物。
  @no_progress_marker "UA01NOPROGRESS"
  @no_progress_query "profile"

  defp no_progress_probe_request?(prompt) do
    String.contains?(judgment_author_input(prompt), @no_progress_marker)
  end

  defp no_progress_narrative(prompt) do
    if String.contains?(prompt, "## 探索观察") do
      "同一份档案再看一遍也不会有新信息，我先停下等作者补充方向。"
    else
      "我需要先查阅作品档案的简介面，确认已有事实再回答。"
    end
  end

  # ── B24 CP3：判断循环内部翼「全章可读」确定性替身 ────────────────────────
  # 场景：作者怀疑某章有重复，要求核对全章。替身只做三件机械事：
  #   1) 首轮从判断 prompt 的章节索引复制唯一 chapter_ref，query offset=0；
  #   2) 拿到观察后用 coverage.chapter_ref 与 next_offset 构造下一页 query；
  #   3) 末页（next_offset 为 nil）后原样引用观察里含末页锚点的行。
  # 触发条件用本场景章标题 + 「全章/核对/重复」唯一锚定，其它场景 prompt 不命中。
  defp full_read_request?(prompt) do
    author_text = judgment_author_input(prompt)

    String.contains?(author_text, @full_read_chapter_title) and
      contains_any?(author_text, @full_read_request_probes)
  end

  # 从档案观察 facts.chapters 选择有已采纳正文的唯一同名章；
  # 计划中的同名干扰章不能替代目标章的结构化 ref。
  defp full_read_chapter_ref(prompt) do
    case Enum.filter(
           judgment_chapters(prompt),
           &(&1["title"] == @full_read_chapter_title and &1["has_prose"] == true)
         ) do
      [entry] -> entry["ref"]
      _ -> nil
    end
  end

  # 专业 planner 仍显式供应章节事实；判断器只消费显式档案观察。
  defp scope_chapters(prompt) do
    get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["facts", "chapters"]) || []
  end

  defp judgment_chapters(prompt), do: archive_directory_entries(prompt, "chapters") || []

  defp archive_directory_entries(prompt, facet) do
    prompt
    |> TestProviderPrompt.visible_observations()
    |> Enum.filter(fn leaf ->
      leaf.status == "ok" and get_in(leaf, [:content, "tool"]) == "archive_read" and
        get_in(leaf, [:coverage, "kind"]) == "directory" and
        get_in(leaf, [:coverage, "facet"]) == facet
    end)
    |> List.last()
    |> case do
      nil ->
        nil

      leaf ->
        get_in(leaf, [:content, "facts", facet])
    end
  end

  defp chapter_directory_request?(prompt) do
    author = judgment_author_input(prompt)

    needs_chapters =
      full_read_request?(PendingDialogueInput.material_text(prompt)) or
        chapter_structure_maintenance_intent?(author) or
        (contains_any?(author, ["章", "正文"]) and chapter_revision_intent?(author))

    needs_chapters and is_nil(archive_directory_entries(prompt, "chapters")) and
      explore_context?("", request_ir(prompt), "archive_read")
  end

  defp full_read_last_observation(_prompt, %RequestIR{} = ir) do
    ir
    |> TestProviderPrompt.visible_observations()
    |> Enum.filter(&(get_in(&1, [:content, "tool"]) == "chapter_read" and &1.status == "ok"))
    |> List.last()
  end

  defp full_read_continuation_query(%{
         coverage: %{"chapter_ref" => chapter_ref},
         next_offset: next_offset
       })
       when is_binary(chapter_ref) and is_integer(next_offset) and next_offset >= 0,
       do: Jason.encode!(%{chapter_ref: chapter_ref, offset: next_offset})

  defp full_read_continuation_query(_observation), do: nil

  # 末页观察里「含末页锚点的行」——回复按字节引用它，保持 N-NARR。
  defp full_read_cited_excerpt(summary) do
    summary
    |> String.split("\n")
    |> Enum.find(&String.contains?(&1, @full_read_last_page_anchor_marker))
    |> case do
      nil -> String.slice(summary, 0, 80)
      line -> line
    end
  end

  defp full_read_narrative(prompt, ir) do
    case full_read_last_observation(prompt, ir) do
      nil ->
        "要核对全章是否有重复，需要先把整章读完。我先按章节唯一编号读取「#{@full_read_chapter_title}」的完整正文。"

      observation ->
        if full_read_continuation_query(observation) do
          "首页只返回了前 6000 字符，剩余部分还没读到；我接着往后读完整章。"
        else
          summary = observation.content["summary"]

          "我逐页读完了整章正文，依据如下：\n\n#{full_read_cited_excerpt(summary)}\n\n" <>
            "以上就是第二页正文里关于手印的原文。"
        end
    end
  end

  defp full_read_decision_result(prompt, ir) do
    case full_read_last_observation(prompt, ir) do
      nil ->
        # 首轮：从章节索引复制唯一 chapter_ref，纯 ref 寻址（不用标题）。
        case full_read_chapter_ref(ir || prompt) do
          nil ->
            judgment_cited_reply_decision_result(prompt)

          ref ->
            judgment_explore_decision_result(prompt, %{
              "tool" => "chapter_read",
              "query" => "{\"chapter_ref\":\"#{ref}\",\"offset\":0}"
            })
        end

      observation ->
        # 第二轮：同章结构化续读位置进入下一次 explore query。
        case full_read_continuation_query(observation) do
          nil ->
            judgment_cited_reply_decision_result(prompt)

          query ->
            judgment_explore_decision_result(prompt, %{
              "tool" => "chapter_read",
              "query" => query
            })
        end
    end
  end

  # 回环第二判的回复：字节透传观察段命中行（含引用词的行），保持"回复引用检索
  # 事实"的产品语义可被外部验收（不由桩代答产品内容——引用行来自观察=检索结果）。
  # 引用逻辑只消费观察摘要字节：legacy 旧观察段 / canonical IR 同次请求选出的真实
  # content.summary（不补造观察段标记）。
  defp exploration_reply_narrative(prompt, observation) do
    term = explore_quoted_term(judgment_author_input(prompt))

    cited_line =
      observation
      |> String.split("\n")
      |> cited_observation_line(term)

    if explore_tool_for(judgment_author_input(prompt)) == "session_adoptions" do
      case Jason.decode(String.trim(cited_line)) do
        {:ok, %{"items" => items}} ->
          body =
            Enum.map_join(items, "\n", &"#{&1["title"]}：#{&1["body_preview"]}（#{&1["status"]}）")

          "我查询了当前会话的候选，依据如下：\n\n" <> body

        _ ->
          "查询没有返回可核对的候选，依据如下：未找到匹配项。"
      end
    else
      "我检索了正文中与「#{term}」相关的段落，依据如下：\n\n#{String.trim(cited_line)}\n\n" <>
        "以上就是正文里关于「#{term}」的既有事实。"
    end
  end

  # B30 CP4 回归修复：探索观察段之后还可能跟「当前可用操作/消息处置 JSON/作者输入」等
  # B30 新增段；旧实现 split 后取整段尾，会把 session_adoptions JSON（其中 author_inputs
  # 文本含模型引用词「第02章」）误当作观察引用。这里只取观察段本身（到下一个 ## 段头）。
  defp exploration_observation_section(prompt) do
    case String.split(prompt, "## 探索观察", parts: 2) do
      [_, rest] ->
        rest
        |> String.split(~r/\n##\s/u, parts: 2)
        |> List.first()
        |> Kernel.||("")

      _ ->
        ""
    end
  end

  defp explore_quoted_term(author_text) do
    case Regex.run(~r/「([^」]+)」/u, author_text) do
      [_, quoted] -> quoted
      _ -> ""
    end
  end

  # 优先取带章名出处的命中行（「第0X章…」片段行）；段头（### 观察 N）含查询词
  # 但不是引用，排除。命中行连同后续至多 2 行非空行成块（chapter_read 的
  # 【计划】/【摘要】紧随标题行，引用块才携带设计态内容）。
  defp cited_observation_line(_lines, ""), do: ""

  defp cited_observation_line(lines, term) do
    hit_line = fn line ->
      String.contains?(line, term) and not String.starts_with?(line, "###")
    end

    index =
      Enum.find_index(lines, fn line -> hit_line.(line) and line =~ ~r/「第[^」]*」/u end) ||
        Enum.find_index(lines, hit_line)

    case index do
      nil -> cited_design_plan_line(lines)
      index -> citation_block(lines, index)
    end
  end

  # 引用词是章号/查询词（如「第02章」）时观察正文里可能没有该字面词；回退到观察段内
  # 的设计态计划行（【计划】/章功能定位），保证回复引用检索到的设计态内容而不是 JSON。
  defp cited_design_plan_line(lines) do
    index =
      Enum.find_index(lines, fn line ->
        String.contains?(line, "【计划】") or String.contains?(line, "章功能定位")
      end)

    case index do
      nil ->
        citation_block(lines, Enum.find_index(lines, &(String.trim(&1) != "")) || 0)

      index ->
        start = plan_citation_start(lines, index)
        citation_block(lines, start)
    end
  end

  # 设计态计划行通常前一行是观察标题行「<章标题>」（不带 ###/【】），一并引用，
  # 让回复可见检索命中的章标题 + 计划内容，而不是只给【计划】字段。
  defp plan_citation_start(lines, index) when index > 0 do
    previous = Enum.at(lines, index - 1) |> String.trim()

    if previous != "" and not String.starts_with?(previous, ["###", "【"]) do
      index - 1
    else
      index
    end
  end

  defp plan_citation_start(_lines, index), do: index

  defp citation_block(lines, index) do
    lines
    |> Enum.drop(index)
    |> Enum.take(3)
    |> Enum.take_while(fn line ->
      trimmed = String.trim(line)
      trimmed != "" and not String.starts_with?(trimmed, "###")
    end)
    |> Enum.join("\n")
  end

  # 判断结构不可用诱导（ADR-0025 判断纪元语义）：garbage = 单次判断响应返回原始垃圾
  # payload（无合法 tool call）；bad-frame = 结构完整但 action 非法（模型仍说帧
  # 语言）。两者都应触发协议携带片段重试一次 → 仍坏 → S7 安全失败终局。
  defp judgment_decision_result(prompt, ir, observation) do
    cond do
      String.contains?(prompt, @garbage_json_marker) ->
        garbage = "not valid json {{{ AU01GARBAGE raw provider payload"
        Result.new(garbage, usage_for(prompt, garbage))

      String.contains?(prompt, @invalid_frame_marker) ->
        judgment_invalid_action_result(prompt)

      true ->
        judgment_decision_result_for(prompt, ir, observation)
    end
  end

  defp judgment_invalid_action_result(prompt) do
    reasoning = "当前响应选择了不受支持的判断动作。"

    Result.new(reasoning, usage_for(prompt, reasoning),
      tool_calls: [
        %{
          "id" => "call_judgment_decision",
          "name" => "judgment_decision",
          "arguments" => %{
            "action" => "creative_exploration_frame",
            "reply_included" => false
          }
        }
      ]
    )
  end

  defp judgment_decision_result_for(prompt, ir, observation) do
    request = explore_request_for(prompt, ir)
    source = ir || prompt

    cond do
      # B23-FOLLOWUP：两轮都探索同一个只读面（archive_read/profile），第二次观察
      # 字节与第一次完全相同 → progress_signature 重复 → runtime 既有 no_progress 停等。
      no_progress_probe_request?(prompt) ->
        judgment_explore_decision_result(prompt, %{
          "tool" => "archive_read",
          "query" => @no_progress_query
        })

      # B24 CP3：全章分页读取的决策（首轮 ref 寻址 → 结构化位置续读 → reply）。
      full_read_request?(prompt) ->
        full_read_decision_result(prompt, ir)

      # AU12 A：作者从概览发起立项修订 → 显式 field-value 提案（不造 world_setting）。
      work_profile_revision_request?(prompt) ->
        judgment_work_profile_revision_result(prompt)

      # 单调用协议按同次真实观察收束，不依赖旧两调用的叙事回声。
      is_binary(observation) ->
        judgment_cited_reply_decision_result(prompt)

      # B30 CP4：章节结构维护（重编号）意图 → maintain_chapter_structure execute；
      # 缺卷/越界/多卷歧义 → ask_author 澄清（不猜、不生成大纲/新正文）。
      chapter_structure_prompt?(source) ->
        judgment_chapter_structure_result(source)

      request != nil ->
        judgment_explore_decision_result(prompt, request)

      true ->
        judgment_decision_verdict_result(prompt, source)
    end
  end

  defp work_profile_revision_request?(prompt) do
    input = judgment_author_input(prompt)
    String.contains?(input, "修订当前作品的立项设定") or String.contains?(input, "修订作品立项")
  end

  defp judgment_work_profile_revision_result(prompt) do
    narrative = "我会按你的要求提出作品立项修订，供你审阅后决定是否采纳。"

    Result.new(narrative, usage_for(prompt, narrative),
      tool_calls: [
        %{
          "id" => "call_work_profile_revision",
          "name" => "propose_work_profile_revision",
          "arguments" => %{
            "title" => "主线目标",
            "body" => "让沈砚从被动卷入转向主动查账，在巡检收网前拿到暗抽主账。",
            "field" => "main_goal",
            "value" => "在巡检收网前拿到暗抽主账"
          }
        }
      ]
    )
  end

  @doc """
  B30 test-support：仅模拟模型从实际目录理解维护范围、选择对象与提出映射；
  产品不消费此测试语义规则。预计卷数不证明实际卷身份。
  """
  def chapter_structure_arguments(%RequestIR{} = prompt) do
    author_text = judgment_author_input(prompt)

    if chapter_structure_maintenance_intent?(author_text) do
      case archive_directory_entries(prompt, "chapters") do
        nil ->
          %{mode: :explore, explore_request: %{"tool" => "archive_read", "query" => "chapters"}}

        chapters ->
          build_chapter_structure_decision(
            author_text,
            chapters,
            chapter_volume_number(author_text)
          )
      end
    end
  end

  def chapter_structure_arguments(_prompt), do: nil

  defp build_chapter_structure_decision(author_text, [], _named) do
    structure_clarify(author_text, "当前作品还没有可维护的章节结构；请先确认要维护哪一卷的编号。")
  end

  defp build_chapter_structure_decision(author_text, chapters, named) do
    volumes =
      chapters
      |> Enum.filter(&(is_binary(&1["volume_ref"]) and is_integer(&1["volume_seq"])))
      |> Enum.uniq_by(& &1["volume_ref"])

    matches =
      if is_integer(named), do: Enum.filter(volumes, &(&1["volume_seq"] == named)), else: volumes

    case matches do
      [volume] ->
        scoped = Enum.filter(chapters, &(&1["volume_ref"] == volume["volume_ref"]))
        structure_mapping(author_text, volume["volume_ref"], scoped)

      [] when is_integer(named) ->
        structure_clarify(
          author_text,
          "没有找到第#{named}卷；当前目录有 #{length(volumes)} 卷。请确认要维护哪一卷的章节编号。"
        )

      [] ->
        structure_clarify(author_text, "无法从当前作品信息确认卷范围；请先确认要维护哪一卷的章节编号。")

      _ ->
        structure_clarify(author_text, "当前作品登记多卷；请指出要维护哪一卷的章节编号，我不会猜。")
    end
  end

  defp structure_mapping(author_text, volume_ref, scoped) do
    numbers =
      Regex.scan(~r/第\s*(\d+)\s*章/u, author_text)
      |> Enum.map(fn [_, raw] -> String.to_integer(raw) end)

    proposal = %{
      "operation" => "renumber_chapters",
      "volume_ref" => volume_ref,
      "mode" => "dense"
    }

    case numbers do
      [] ->
        structure_execute(author_text, proposal)

      [a, b] when a != b ->
        first = fixture_chapter_number_matches(scoped, a)
        second = fixture_chapter_number_matches(scoped, b)

        case {first, second} do
          {[%{"ref" => x_ref} = x], [%{"ref" => y_ref} = y]} when x_ref != y_ref ->
            mapping = [
              %{"chapter_ref" => x["ref"], "to_seq" => y["seq"]},
              %{"chapter_ref" => y["ref"], "to_seq" => x["seq"]}
            ]

            structure_execute(
              author_text,
              Map.merge(proposal, %{"mode" => "explicit", "mapping" => mapping})
            )

          _ ->
            structure_clarify(author_text, "无法确定要重编号的目标章节，请确认当前章节名称或章号。")
        end

      _ ->
        structure_clarify(author_text, "无法确定要重编号的目标章节，请确认当前章节名称或章号。")
    end
  end

  defp fixture_chapter_number_matches(scoped, number) do
    Enum.filter(scoped, fn chapter ->
      title_no =
        case Regex.run(~r/第\s*(\d+)\s*章/u, chapter["title"] || "") do
          [_, raw] -> String.to_integer(raw)
          _ -> nil
        end

      chapter["seq"] == number or title_no == number
    end)
  end

  defp structure_execute(author_text, proposal) do
    %{
      mode: :execute,
      capability: "maintain_chapter_structure",
      dialogue_goal: author_text,
      change_plan: proposal
    }
  end

  defp structure_clarify(author_text, question) do
    %{
      mode: :clarify,
      capability: "maintain_chapter_structure",
      dialogue_goal: author_text,
      question: question
    }
  end

  defp chapter_structure_prompt?(prompt), do: chapter_structure_arguments(prompt) != nil

  defp chapter_structure_maintenance_intent?(text) do
    (String.contains?(text, ["编号", "序号", "章号", "重编号", "列表编号", "编号理顺", "章节顺序", "结构编号"]) or
       String.contains?(text, ["编号", "序号"])) and
      String.contains?(text, ["卷", "章", "章节", "目录", "列表"])
  end

  defp chapter_volume_number(text) do
    case Regex.run(~r/第\s*([0-9一二三四五六七八九十]+)\s*卷/u, text) do
      [_, raw] -> chapter_volume_number_value(raw)
      _ -> nil
    end
  end

  @chapter_volume_digits %{
    "一" => 1,
    "二" => 2,
    "三" => 3,
    "四" => 4,
    "五" => 5,
    "六" => 6,
    "七" => 7,
    "八" => 8,
    "九" => 9,
    "十" => 10
  }

  defp chapter_volume_number_value(raw) do
    case Integer.parse(raw) do
      {n, ""} -> n
      _ -> Map.get(@chapter_volume_digits, raw)
    end
  end

  defp judgment_chapter_structure_result(prompt) do
    decision = chapter_structure_arguments(prompt)

    case decision.mode do
      :explore ->
        judgment_explore_decision_result(prompt, decision.explore_request)

      :execute ->
        narrative = "按你的要求维护章节结构：只重编号，不改标题/正文/归卷/章数；我会先给出可审阅的旧→新编号变更计划。"

        Result.new(narrative, nil,
          tool_calls: [
            %{
              "id" => "call_judgment_decision",
              "name" => "judgment_decision",
              "arguments" => %{
                "action" => "execute",
                "capability" => "maintain_chapter_structure",
                "dialogue_goal" => decision.dialogue_goal,
                "change_plan" => decision.change_plan
              }
            }
          ]
        )

      :clarify ->
        Result.new("", nil,
          tool_calls: [
            %{
              "id" => "call_ask_author",
              "name" => "ask_author",
              "arguments" => %{question: decision.question, options: []}
            }
          ]
        )
    end
  end

  @doc """
  B29 test-support：只消费本次请求实际可见的角色目录和详情观察。
  返回 nil（非修订意图）或 %{mode: :explore | :execute | :clarify, ...}。
  只选择读取/对象，不产出 changes/old/new（候选由产品 CharacterProfile 生成）。
  """
  def character_profile_arguments(%RequestIR{} = prompt) do
    author_text = judgment_author_input(prompt)

    cond do
      character_profile_discussion?(author_text) ->
        nil

      chapter_structure_maintenance_intent?(author_text) ->
        nil

      character_profile_design_intent?(author_text) ->
        nil

      character_profile_revision_intent?(author_text) ->
        character_profile_decision(prompt, author_text, character_index_from_prompt(prompt))

      true ->
        nil
    end
  end

  def character_profile_arguments(_prompt), do: nil

  defp character_profile_decision(_prompt, author_text, nil) do
    %{
      mode: :explore,
      dialogue_goal: author_text,
      explore_request: %{"tool" => "archive_read", "query" => "characters"}
    }
  end

  defp character_profile_decision(_prompt, author_text, []) do
    %{
      mode: :clarify,
      capability: "revise_character_profile",
      dialogue_goal: author_text,
      question: "已读取的角色目录没有已有角色；请先确认要修订的对象，我不会猜或新建角色。",
      options: []
    }
  end

  defp character_profile_decision(prompt, author_text, characters) do
    matches = Enum.filter(characters, &character_profile_match?(&1, author_text))

    case matches do
      [character] ->
        if detail = character_profile_detail(prompt, character.character_ref) do
          %{
            mode: :execute,
            capability: "revise_character_profile",
            character_ref: character.character_ref,
            narrative_role: character_profile_fixture_role(author_text),
            current_narrative_role: detail["narrative_role"],
            exclusive_protagonist:
              contains_any?(author_text, ["唯一", "替换原", "替换当前", "只保留", "只能有一个"]),
            dialogue_goal: author_text
          }
        else
          %{
            mode: :explore,
            dialogue_goal: author_text,
            explore_request: %{
              "tool" => "archive_read",
              "query" =>
                Jason.encode!(%{facet: "characters", ref: character.character_ref, offset: 0})
            }
          }
        end

      [] ->
        %{
          mode: :clarify,
          capability: "revise_character_profile",
          dialogue_goal: author_text,
          question: "当前角色目录里没有找到与作者原话唯一匹配的已有角色；请确认要修订哪一位（不会新建角色或猜对象）。",
          options: character_profile_options(characters)
        }

      many ->
        %{
          mode: :clarify,
          capability: "revise_character_profile",
          dialogue_goal: author_text,
          question: "作者点名的角色存在同名/多候选，请选择具体是哪一位（不会猜）：",
          options: character_profile_options(many)
        }
    end
  end

  # 替身只辨认已供应的详情；完整基线和持久版本的授权仍由应用 observed_target 校验。
  defp character_profile_detail(prompt, ref) do
    prompt
    |> TestProviderPrompt.visible_observations()
    |> Enum.reverse()
    |> Enum.find_value(fn leaf -> supplied_character_detail(leaf, ref) end)
  end

  defp supplied_character_detail(
         %{
           status: status,
           source_refs: [ref],
           content: %{"tool" => "archive_read", "facts" => %{"character" => detail}},
           coverage: %{"kind" => "detail", "facet" => "characters", "ref" => ref}
         } = leaf,
         ref
       )
       when status in ["ok", "partial"] do
    fingerprint = get_in(detail, ["base_fingerprint"])

    if is_binary(fingerprint) and fingerprint != "" and leaf.versions[ref] == fingerprint,
      do: detail
  end

  defp supplied_character_detail(_leaf, _ref), do: nil

  defp character_profile_options(characters) do
    Enum.map(characters, fn character ->
      label =
        [character.name, character_role_label(character)]
        |> Enum.reject(&(&1 in [nil, ""]))
        |> Enum.join("（")
        |> then(fn
          text when text == character.name -> text
          text -> text <> "）"
        end)

      %{label: label, value: character.character_ref}
    end)
  end

  defp character_role_label(character) do
    case Enum.join(character.aliases, "、") do
      "" -> nil
      aliases -> "别名 #{aliases}"
    end
  end

  # 测试替身模拟模型选择目标值，产品不得复用此语料解析。
  defp character_profile_fixture_role(text) do
    case Regex.run(
           ~r/(?:改为|改判为|改判|设为|定为|设成|改成|确立为|确立|指定为|指定|作为|当作)(?:唯一)?(主角|反派|配角|次要|群像)/u,
           text
         ) do
      [_, target] -> brief_narrative_role(target)
      _ -> brief_narrative_role(text)
    end
  end

  defp character_profile_revision_intent?(text) do
    # 角色与改判动词必须属于同一分句；不能把“调整大纲，更新主角状态”拼成角色改判。
    ~r/[，,；;。\n]/u
    |> Regex.split(text)
    |> Enum.any?(fn clause ->
      String.contains?(clause, ["主角", "反派", "配角", "群像", "叙事身份", "角色定位", "次要角色"]) and
        String.contains?(clause, [
          "指定",
          "设为",
          "改为",
          "确立",
          "改判",
          "定为",
          "调整",
          "设成",
          "改成",
          "作为",
          "当作"
        ])
    end)
  end

  defp character_profile_design_intent?(text) do
    String.contains?(text, ["设计", "创建", "新增", "加一个", "加个", "塑造"]) and
      String.contains?(text, ["主角", "反派", "配角", "角色", "人物"])
  end

  defp character_profile_discussion?(text) do
    String.contains?(text, ["讨论", "适合", "是否", "怎么", "如何", "先聊", "只聊", "别改", "不要改", "如果", "假如"])
  end

  defp character_profile_match?(character, text) do
    names = [character.name | character.aliases] |> Enum.reject(&(&1 in [nil, ""]))
    Enum.any?(names, &String.contains?(text, &1))
  end

  defp judgment_character_profile_result(prompt) do
    decision = character_profile_arguments(prompt)

    case decision.mode do
      :explore ->
        judgment_explore_decision_result(prompt, decision.explore_request)

      :execute ->
        narrative =
          if decision.current_narrative_role == decision.narrative_role do
            "目标角色目前的叙事身份与请求一致，我会核对是否仍需修改。"
          else
            "我会先给出角色叙事身份的修订候选，供你审阅后再更新主档案。"
          end

        Result.new(narrative, nil,
          tool_calls: [
            %{
              "id" => "call_judgment_decision",
              "name" => "judgment_decision",
              "arguments" => %{
                "action" => "execute",
                "capability" => "revise_character_profile",
                "character_ref" => decision.character_ref,
                "narrative_role" => decision.narrative_role,
                "exclusive_protagonist" => decision.exclusive_protagonist,
                "dialogue_goal" => decision.dialogue_goal
              }
            }
          ]
        )

      :clarify ->
        Result.new("", nil,
          tool_calls: [
            %{
              "id" => "call_ask_author",
              "name" => "ask_author",
              "arguments" => %{question: decision.question, options: decision.options}
            }
          ]
        )
    end
  end

  @doc """
  B29 test-support：从本次真实可见的 characters 目录回答当前身份。
  多主角全列；真实空目录可回答无主角；没有观察只能说明尚未核对。
  """
  def character_role_answer(%RequestIR{} = prompt) do
    case character_index_from_prompt(prompt) do
      nil -> "当前上下文没有可核对的角色索引；本次不能确认当前主角，需要先读取角色主档案再回答，不引用记忆里的旧说法。"
      characters -> protagonist_answer(characters)
    end
  end

  def character_role_answer(_prompt), do: ""

  defp protagonist_answer(characters) do
    protagonists =
      characters
      |> Enum.filter(&(&1.narrative_role == "PROTAGONIST"))
      |> Enum.map(& &1.name)

    case protagonists do
      [one] ->
        "当前作品的主角是 #{one}（以角色主档案为准）。"

      many when length(many) > 1 ->
        "当前作品有 #{length(many)} 位主角（群像）：#{Enum.join(many, "、")}（以角色主档案为准）。"

      [] ->
        "目前还没有谁被标记为主角（以角色主档案为准）。如果要确定主角，可以指定某个已有角色为主角。"
    end
  end

  defp protagonist_question_prompt?(prompt) do
    input = judgment_author_input(prompt)

    (String.contains?(input, ["谁是主角", "主角是谁", "有没有主角", "现在谁是主角", "主角有谁", "哪位是主角", "主角是谁啊"]) and
       not String.contains?(input, ["指定", "设为", "改为", "确立"])) or
      (String.contains?(input, "主角") and character_profile_discussion?(input) and
         String.contains?(input, ["只讨论", "只聊", "不要改", "别改"]))
  end

  defp character_index_from_prompt(prompt) do
    case archive_directory_entries(prompt, "characters") do
      nil ->
        nil

      entries ->
        Enum.map(entries, fn entry ->
          %{
            character_ref: entry["ref"],
            name: entry["name"],
            aliases: entry["aliases"],
            narrative_role: entry["narrative_role"]
          }
        end)
    end
  end

  defp judgment_character_design_result(prompt) do
    author_text = judgment_author_input(prompt)

    narrative =
      "我会按你的要求设计一个待采纳的角色候选，并说明角色的叙事身份，确认前不会写入作品事实。"

    Result.new(narrative, nil,
      tool_calls: [
        %{
          "id" => "call_judgment_decision",
          "name" => "judgment_decision",
          "arguments" => %{
            "action" => "execute",
            "capability" => "character_design",
            "dialogue_goal" => author_text
          }
        }
      ]
    )
  end

  defp judgment_cited_reply_decision_result(prompt) do
    arguments = %{
      "action" => "reply",
      "reason" => "context_sufficient_for_direct_reply",
      "reply_included" => true,
      "frame_type" => "question_answer",
      "dialogue_goal" => judgment_dialogue_goal(prompt)
    }

    reasoning = "judgment_reply_after_exploration"

    Result.new(reasoning, usage_for(prompt, reasoning),
      tool_calls: [
        %{
          "id" => "call_judgment_decision",
          "name" => "judgment_decision",
          "arguments" => Map.put_new(arguments, "record_only", false)
        }
      ]
    )
  end

  # CP5a 内部翼：作者点名查正文事实（「」引用词 + 查/检索类动词）且判断 prompt
  # 开放「探索目录」时判 explore（explore_request 点名 prose_search + 引用词）。
  # legacy 文本请求沿用旧观察段/内容回声收束；canonical 只按结构化观察收束。
  defp explore_request_for(prompt, ir) do
    author_text = judgment_author_input(prompt)

    with tool when is_binary(tool) <- explore_tool_for(author_text),
         true <- explore_context?(prompt, ir, tool),
         query when is_binary(query) <- explore_query_for(tool, author_text) do
      %{"tool" => tool, "query" => query}
    else
      _ -> nil
    end
  end

  # 旧观察段标记与 content 回声只属于 legacy 文本协议；canonical 的作者原文可能
  # 引用这些字面量，不能据此判定本轮已探索。
  defp explore_context?(prompt, nil, _tool) do
    (String.contains?(prompt, "## 探索目录") and
       not String.contains?(prompt, "## 探索观察")) or
      String.contains?(prompt, "我先检索「")
  end

  defp explore_context?(_prompt, %RequestIR{} = ir, tool) do
    exploration = scope_operation(ir)["exploration"] || %{}
    exploration["allowed"] == true and tool in (exploration["tools"] || [])
  end

  # archive_read 的 query 是档案面名（VS-00F CP1：账面问句固定读 ledgers 面）；
  # 其余工具沿用引用词。
  defp explore_query_for("archive_read", _author_text), do: "ledgers"

  defp explore_query_for(_tool, author_text) do
    case Regex.run(~r/「([^」]+)」/u, author_text) do
      [_, term] -> term
      _ -> nil
    end
  end

  # 账面问句 → archive_read(ledgers)（VS-00F CP1，优先于泛检索词）；设计态问句
  # （按计划/大纲/要写什么）→ chapter_read；正文事实问句 → prose_search。
  defp explore_tool_for(author_text) do
    cond do
      String.contains?(author_text, "会话待采纳") -> "session_adoptions"
      contains_any?(author_text, ["改写", "重写", "续写", "正文草稿"]) -> nil
      memory_recall_fixture?(author_text) -> "memory_recall"
      contains_any?(author_text, ["账面", "账本", "进度账", "脉络", "审读"]) -> "archive_read"
      contains_any?(author_text, ["按计划", "计划要写", "大纲里", "计划里"]) -> "chapter_read"
      contains_any?(author_text, ["查一下", "检索", "出现过", "正文里"]) -> "prose_search"
      true -> nil
    end
  end

  defp judgment_explore_decision_result(prompt, request) do
    arguments = %{
      "action" => "explore",
      "explore_request" => request
    }

    Result.new("", usage_for(prompt, Jason.encode!(arguments)),
      tool_calls: [
        %{
          "id" => "call_judgment_decision",
          "name" => "judgment_decision",
          "arguments" => arguments
        }
      ]
    )
  end

  defp judgment_decision_verdict_result(prompt, source) do
    {action, capability, exploratory} = judgment_verdict(prompt, source)
    directions = judgment_verdict_directions(exploratory, prompt)

    arguments =
      %{
        "action" => action,
        "reason" => judgment_reason_code(action),
        "reply_included" => action == "reply"
      }
      |> put_optional_verdict_capability(capability)
      |> put_verdict_directions(directions)
      |> put_verdict_registration(prompt, source)
      |> put_verdict_frame(action, exploratory, prompt)
      |> message_state_arguments(source)
      |> candidate_semantics_arguments(prompt)
      |> pending_lifecycle_arguments(source)
      |> adopted_revision_arguments(source)
      |> chapter_revision_arguments(source)
      |> put_verdict_execution_parameters(source)

    reasoning = judgment_reason_code(action)

    Result.new(reasoning, usage_for(prompt, reasoning),
      tool_calls: [
        %{
          "id" => "call_judgment_decision",
          "name" => "judgment_decision",
          "arguments" => Map.put_new(arguments, "record_only", false)
        }
      ]
    )
  end

  defp put_optional_verdict_capability(args, capability) do
    if capability, do: Map.put(args, "capability", capability), else: args
  end

  defp put_verdict_directions(args, directions) when directions in [[], nil], do: args

  defp put_verdict_directions(args, directions),
    do: Map.put(args, "candidate_directions", directions)

  # Q3c：存档意图消息本身携带内容原文，注册信号置真。
  defp put_verdict_registration(args, prompt, source) do
    if archive_write_prompt?(prompt) do
      Map.merge(args, %{
        "author_content_registration" => true,
        "author_content_source_ref" =>
          get_in(TestProviderPrompt.scope_content(source) || %{}, ["goal", "source_input_ref"])
      })
    else
      args
    end
  end

  defp put_verdict_frame(args, action, exploratory, prompt) do
    {frame_type, goal} = judgment_reply_frame(action, exploratory, prompt)
    args |> Map.put("frame_type", frame_type) |> Map.put("dialogue_goal", goal)
  end

  defp put_verdict_execution_parameters(
         %{"action" => "execute", "capability" => "world_building"} = args,
         source
       ) do
    Map.put(args, "artifact_type", fixture_world_artifact_type(judgment_author_input(source)))
  end

  defp put_verdict_execution_parameters(
         %{"action" => "execute", "capability" => "prose_writing"} = args,
         source
       ) do
    author = judgment_author_input(source)

    {intent, title, raw} =
      prose_plan_authoring_coordinate(author, accepted_chapters_in_prompt(source))

    Map.merge(args, %{
      "authoring_intent" => intent,
      "target_chapter" => title,
      "requested_chapter_raw" => raw,
      "target_word_count" => author_target_word_count(author)
    })
  end

  defp put_verdict_execution_parameters(args, _source), do: args

  # BIZ-05 外部页面故障注入：模型理解与输出冲突，覆盖一次纠正及持续拒绝。
  defp candidate_semantics_arguments(arguments, prompt) do
    input = judgment_author_input(prompt)
    corrected? = String.contains?(prompt, "本次响应未通过契约校验：")

    cond do
      String.contains?(input, "仅记录纠正样例") ->
        args =
          Map.merge(arguments, %{
            "action" => "reply",
            "record_only" => true,
            "frame_type" => "meta_discussion",
            "author_content_registration" => false,
            "candidate_directions" => []
          })

        if corrected?,
          do: args,
          else:
            Map.put(args, "candidate_directions", [%{"title" => "角色展开", "pitch" => "展开旧书铺主人"}])

      String.contains?(input, "仅记录持续矛盾样例") ->
        Map.merge(arguments, %{
          "action" => "reply",
          "record_only" => true,
          "frame_type" => "creative_exploration",
          "candidate_directions" => [%{"title" => "角色展开", "pitch" => "不应擅自展开"}]
        })

      String.contains?(input, "流程建议持续矛盾样例") or
          (String.contains?(input, "流程建议纠正样例") and not corrected?) ->
        Map.merge(arguments, %{
          "action" => "reply",
          "record_only" => false,
          "frame_type" => "capability_gap",
          "candidate_directions" => [%{"title" => "丢弃候选", "pitch" => "放弃这份资料"}]
        })

      true ->
        arguments
    end
  end

  # 判定候选构造（从 verdict_result 抽出降圈复杂度；语义原样）。
  defp judgment_verdict_directions(exploratory, prompt) do
    cond do
      String.contains?(prompt, @malformed_candidates_marker) ->
        # 坏候选结构（与旧帧路径同款诱导）：对象而非数组——消费层应降级兜底候选。
        %{"title" => "", "pitch" => ""}

      exploratory ->
        candidate_directions(true, prompt)

      true ->
        []
    end
  end

  defp judgment_narrative_text("reply", exploratory, prompt, source) do
    cond do
      String.contains?(judgment_author_input(prompt), "岑舟今年多少岁") ->
        if String.contains?(prompt, "三十岁") do
          "根据当前已保存的作品设定，岑舟今年三十岁。二十五岁是已被替代的历史版本。"
        else
          "我当前没有读到已保存的岑舟年龄。"
        end

      message_state_request?(source) ->
        message_state_narrative(source)

      archive_write_prompt?(prompt) ->
        "你要把这份内容直接写入作品档案；我现在没有直接写入档案的能力，做不到这一步。" <>
          "最近的路径是：我先把内容整理成待采纳的设定候选，你在候选卡上采纳后它才会进入档案。"

      true ->
        judgment_reply_body_narrative(exploratory, prompt)
    end
  end

  defp judgment_narrative_text("execute", _exploratory, _prompt, source) do
    if adopted_revision_request?(source) do
      "我会生成一份修订候选，保留旧版本；你确认替代后新版本才成为当前作品事实。"
    else
      "你要的是一个明确的创作动作，一步就能完成；我准备直接执行，产出待采纳候选。"
    end
  end

  defp judgment_narrative_text("await_author", _exploratory, _prompt, _source) do
    "我理解你希望增加第一章的篇幅，但还需要你明确扩写方式；请补充具体方向后，我再继续。"
  end

  defp judgment_narrative_text(_action, _exploratory, _prompt, _source) do
    "这件事需要多个相互依赖的步骤；我会先制定一份可预览的计划再逐步推进。"
  end

  # 外部多轮场景的确定性提供者：统一材料意图由 `material_intent/1` 拥有，
  # 这里只保留既有调用点语义（回复、参数、叙事都消费同一决定）。
  defp message_state_request?(prompt), do: not is_nil(material_intent(prompt))

  defp message_state_facts(prompt), do: PendingDialogueInput.message_state_facts(prompt)

  defp message_state_arguments(arguments, prompt) do
    if message_state_request?(prompt) do
      source = registration_source(message_state_facts(prompt))

      facts = message_state_facts(prompt)

      existing? = materialized_message_source?(facts, source)

      registration? =
        String.contains?(judgment_author_input(prompt), "上一条资料原文") and
          (not existing? or String.contains?(judgment_author_input(prompt), "重复登记同源样例"))

      Map.merge(arguments, %{
        "frame_type" => if(registration?, do: "capability_gap", else: "question_answer"),
        "author_content_registration" => registration? and not is_nil(source),
        "record_only" => String.starts_with?(judgment_author_input(prompt), "先只记录这份资料"),
        "author_content_source_ref" =>
          if(registration? and source, do: source["turn_ref"], else: nil)
      })
      |> author_registration_boundary_arguments(prompt)
    else
      arguments
    end
  end

  defp registration_source(facts) do
    facts
    |> Map.get("author_inputs", [])
    |> Enum.find(&String.starts_with?(&1["text"] || "", "先只记录这份资料"))
  end

  defp registration_adoptions(facts) do
    source = registration_source(facts)
    ref = if source, do: "author_input:#{source["turn_ref"]}"

    ((facts["pending_adoptions"] || []) ++ (facts["resolved_adoptions"] || []))
    |> Enum.filter(&(is_binary(ref) and &1["source_ref"] == ref))
  end

  defp materialized_message_source?(facts, source) do
    is_map(source) and
      Enum.any?(
        (facts["pending_adoptions"] || []) ++ (facts["resolved_adoptions"] || []),
        &(&1["source_ref"] == "author_input:#{source["turn_ref"]}" and
            &1["status"] in ["TENTATIVE", "ACCEPTED", "EDITED_ACCEPTED"])
      )
  end

  @generic_target_hints ~w(候选 修订稿 原稿 设定 资料 内容 正文 角色 大纲)

  defp pending_lifecycle_arguments(arguments, prompt) do
    input = judgment_author_input(prompt)

    case pending_lifecycle_plan(prompt) do
      nil ->
        arguments

      %{status: :ready, operation: operation, target: target} ->
        Map.merge(arguments, %{
          "action" => "execute",
          "capability" => operation,
          "dialogue_goal" => input,
          "frame_type" => nil,
          "pending_artifact_ref" => pending_target_ref(target, input),
          "author_content_registration" => false,
          "record_only" => false,
          "candidate_directions" => []
        })

      %{operation: operation, status: reason} ->
        Map.merge(arguments, %{
          "action" => "await_author",
          "capability" => nil,
          "dialogue_goal" => lifecycle_clarification(operation, reason),
          "frame_type" => "meta_discussion",
          "pending_artifact_ref" => nil,
          "author_content_registration" => false,
          "record_only" => false,
          "candidate_directions" => []
        })
    end
  end

  # 唯一决策点：目录 + 操作 + 作者明示对象 → ready / 诚实澄清。
  # 不按 first/latest 猜，也不把缺失 revision_of 当成原稿。
  defp pending_lifecycle_plan(prompt) do
    input = judgment_author_input(prompt)

    case lifecycle_operation(input) do
      nil -> nil
      operation -> pending_lifecycle_plan_for_operation(operation, prompt, input)
    end
  end

  defp pending_lifecycle_plan_for_operation(operation, prompt, input) do
    all = PendingDialogueInput.candidates(prompt)
    eligible = Enum.filter(all, &(operation in &1.operations))

    cond do
      String.contains?(input, "没说是哪份") ->
        %{operation: operation, target: nil, status: :ambiguous}

      PendingDialogueInput.candidate_state(prompt) == :bad_format ->
        %{operation: operation, target: nil, status: :bad_format}

      all == [] ->
        %{operation: operation, target: nil, status: :no_candidates}

      eligible == [] ->
        %{operation: operation, target: nil, status: :operation_unavailable}

      true ->
        case select_lifecycle_target(eligible, input, operation) do
          {:ok, target} -> %{operation: operation, target: target, status: :ready}
          {:error, reason} -> %{operation: operation, target: nil, status: reason}
        end
    end
  end

  defp select_lifecycle_target(candidates, input, operation) do
    candidates = lifecycle_candidates_for_operation(candidates, input, operation)
    hints = lifecycle_target_hints(input, candidates)

    cond do
      candidates == [] ->
        {:error, :operation_unavailable}

      hints == [] and length(candidates) == 1 ->
        {:ok, hd(candidates)}

      hints == [] ->
        {:error, :ambiguous}

      true ->
        case matching_lifecycle_candidates(candidates, hints) do
          [target] -> {:ok, target}
          [] -> {:error, :target_mismatch}
          _ -> {:error, :ambiguous}
        end
    end
  end

  defp lifecycle_candidates_for_operation(candidates, input, "discard_pending_artifact") do
    if String.contains?(input, "请放弃修订稿") do
      Enum.filter(candidates, &(not is_nil(&1.revision_of)))
    else
      candidates
    end
  end

  defp lifecycle_candidates_for_operation(candidates, _input, _operation), do: candidates

  defp matching_lifecycle_candidates(candidates, hints) do
    Enum.filter(candidates, fn candidate ->
      Enum.any?(hints, &candidate_mentions?(candidate, &1))
    end)
  end

  defp lifecycle_target_hints(input, candidates) do
    rename_hints =
      case Regex.run(~r/把(.{1,40}?)(?:改成|改为|换成|换为)/u, input) do
        [_, source] -> [source]
        _ -> []
      end

    quoted_hints =
      ~r/「([^」]{2,})」|“([^”]{2,})”|"([^"]{2,})"/u
      |> Regex.scan(input)
      |> Enum.flat_map(fn captures -> captures |> tl() |> Enum.reject(&(&1 in [nil, ""])) end)

    title_hints =
      Enum.flat_map(candidates, fn candidate ->
        title = candidate.title

        if is_binary(title) and String.length(title) >= 2 and String.contains?(input, title) do
          [title]
        else
          []
        end
      end)

    (rename_hints ++ quoted_hints ++ title_hints)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == "" or &1 in @generic_target_hints))
    |> Enum.uniq()
  end

  defp candidate_mentions?(candidate, hint) do
    String.contains?(candidate.title || "", hint)
  end

  defp pending_target_ref(target, input) do
    if System.get_env(@pending_invalid_ref_env) == "1" and
         String.contains?(input, @pending_invalid_ref_marker) do
      @pending_invalid_ref
    else
      target.ref
    end
  end

  defp lifecycle_clarification("revise_pending_artifact", :no_candidates),
    do: "当前没有可修改的待采纳候选；请先确认要修改哪一份，当前不会执行修改。"

  defp lifecycle_clarification("revise_pending_artifact", :operation_unavailable),
    do: "当前候选目录没有提供修改操作；请确认要处理的对象，当前不会执行修改。"

  defp lifecycle_clarification("revise_pending_artifact", :ambiguous),
    do: "我看到多个可修改的候选，无法唯一确定要改哪一份；请说明目标候选，当前不会执行修改。"

  defp lifecycle_clarification("discard_pending_artifact", :no_candidates),
    do: "当前没有可放弃的待采纳候选；请确认要放弃哪一份，当前不会执行放弃。"

  defp lifecycle_clarification("discard_pending_artifact", :operation_unavailable),
    do: "当前候选目录没有提供放弃操作；请确认要处理的对象，当前不会执行放弃。"

  defp lifecycle_clarification("discard_pending_artifact", :ambiguous),
    do: "我看到多个可放弃的候选，无法唯一确定目标；请说明要放弃哪一份，当前不会执行放弃。"

  defp lifecycle_clarification(_operation, :target_mismatch),
    do: "你点名的目标不在当前候选目录中；请确认目标候选，当前不会执行操作。"

  defp lifecycle_clarification(_operation, :bad_format),
    do: "当前候选目录格式无法解析，不能安全选择目标；请说明要处理的候选，当前不会执行操作。"

  defp lifecycle_clarification(_operation, _reason),
    do: "请说明要处理的候选，当前不会执行操作。"

  defp lifecycle_operation(input) do
    cond do
      String.contains?(input, "请修改现有候选") -> "revise_pending_artifact"
      String.contains?(input, "请放弃原候选") -> "discard_pending_artifact"
      String.contains?(input, "请放弃修订稿") -> "discard_pending_artifact"
      true -> nil
    end
  end

  # B28 T4：章级修订意图已明确，但同份可见目录没有可绑定的章目标。
  # 只认 b28_modification_signal? 的明确局部/整章/排版/字面修改信号；单纯读取
  # （如“请通读已保存第一章正文”）或新写作不成立。Q1c 已采纳设定不含章/正文目标。
  defp chapter_revision_missing_target?(prompt) do
    author_text = judgment_author_input(prompt)

    chapter_revision_targets_from_prompt(prompt) == [] and
      contains_any?(author_text, ["章", "正文"]) and
      chapter_revision_intent?(author_text) and
      b28_modification_signal?(author_text)
  end

  defp judgment_chapter_revision_missing_target_result do
    question = "当前没有可修订的已保存章节正文。请确认目标章节，或先采纳一章正文再调整排版。"

    Result.new("", nil,
      tool_calls: [
        %{
          "id" => "call_ask_author",
          "name" => "ask_author",
          "arguments" => %{"question" => question, "options" => []}
        }
      ]
    )
  end

  @doc """
  既有测试替身的章修订参数：消费可见目标并返回预设范围；无目标返回 nil。
  modification_scope 透传现判断工具合同；局部选集只能来自同轮真实章页。
  这些固定规则仅服务机制夹具，不是产品的原话解释器或实模语义证据。
  """
  def chapter_revision_arguments(prompt) when is_binary(prompt) or is_map(prompt) do
    targets = chapter_revision_targets_from_prompt(prompt)
    author_text = judgment_author_input(prompt)

    if targets != [] and chapter_revision_intent?(author_text) do
      %{
        capability: "revise_adopted_content",
        adopted_content_ref: chapter_revision_target_ref(targets, author_text),
        modification_scope: chapter_revision_scope(author_text),
        dialogue_goal: author_text
      }
    else
      nil
    end
  end

  def chapter_revision_arguments(_prompt), do: nil

  defp chapter_revision_targets_from_prompt(prompt) do
    allowed = scope_operation(prompt)["adopted_content_targets"] || %{}

    prompt
    |> judgment_chapters()
    |> Enum.filter(&("revise_adopted_content" in Map.get(allowed, &1["ref"], [])))
    |> Enum.map(fn entry ->
      %{ref: entry["ref"], title: entry["title"], seq: entry["seq"]}
    end)
  end

  @b28_format_only ~r/(只|仅).{0,10}(调整|调|改|做|整理).{0,10}(标点|分段|排版)|(标点|分段|排版).{0,10}(不改|不变|别改)|别改字句|字句.{0,6}(不变|别动)/u
  @b28_format_negated ~r/(不是|并非|不要|别|无需).{0,8}(只|仅)?.{0,6}(标点|分段|排版)/u
  @b28_local_limit ~r/(只|仅).{0,8}(改|修|调整|修改|处理|整理).{0,8}(第\s*([0-9]+|[一二三四五六七八九十]+)\s*段|开头|结尾|最后一段|指定段|这句|这处)|(其他|其它|其余|剩下|剩余).{0,10}(别|不要|不动|逐字|保持|不变)|除.{0,12}(外|之外).{0,12}(都|全).{0,8}(别|不要|不动)/u
  @b28_read_only ~r/(只读|读一遍|读一下|通读|检查|看一遍|核对|告诉我|回我|说明)/u
  @b28_deny_modify ~r/(不要|别|先别|先不要|无需|不用|勿|不)(要|用|再)?\s*(改|修改|重写|修订|润色|整理|动笔|动)/u
  @b28_conditional ~r/(如果|若|假如|要是|万一|一旦|如有).{0,30}(就|则|再|便|才)/u
  @b28_negated_whole ~r/(不要|别|先别|先不要|无需|不用|勿)(要|用|再)?[^，,。；;]{0,6}(整章|全章|整篇|全文)[^，,。；;]{0,10}(重写|改写|润色|修订|修改|整理|优化|调整|改)|(不要|别|先别|先不要|无需|不用|勿)(要|用|再)?[^，,。；;]{0,6}(重写|改写|润色|修订|修改|整理|优化|调整|改)[^，,。；;]{0,10}(整章|全章|整篇|全文)/u

  # B28 CP1：此替身保留既有测试场景的预设规则，不充当产品授权判断或实模证据。
  # 产品原话由 Judgment 理解，机械范围/观察绑定归 ChapterRevisionScope；替身不声称验证模型理解。
  defp chapter_revision_intent?(author_text) do
    text = to_string(author_text)

    authorized? = match?({:ok, _scope}, chapter_revision_scope_authorization(text))

    target? = String.contains?(text, ["正文", "章节", "章", "已保存", "已采纳"])

    modify_verb? =
      contains_any?(text, ["整理", "修订", "调整", "排版", "分段", "标点", "通读", "改", "重写", "润色"])

    authorized? and
      (b28_modification_signal?(text) or (target? and modify_verb?))
  end

  # 明确的修改信号（局部/整章/排版/字面替换）；只有读取/检查词不算修改意图。
  defp b28_modification_signal?(text) do
    Regex.match?(@b28_format_only, text) or Regex.match?(@b28_local_limit, text) or
      Regex.match?(
        ~r/(整章|全章|整篇|全文)[^，,。；;]{0,12}(重写|改写|润色|修订|修改|整理|优化|调整|改)|(重写|改写|润色|修订|修改|整理|优化|调整|改)[^，,。；;]{0,12}(整章|全章|整篇|全文)|改成|改为|替换为|替换成/u,
        text
      )
  end

  defp chapter_revision_scope(author_text) do
    case chapter_revision_scope_authorization(to_string(author_text)) do
      {:ok, scope} -> to_string(scope)
      {:error, _reason} -> "target_segments"
    end
  end

  defp chapter_revision_scope_authorization(text) do
    clauses = text |> String.split(~r/[，,。；;！!？?\n]+/u, trim: true) |> Enum.map(&String.trim/1)

    flags = %{
      format_only: Enum.any?(clauses, &Regex.match?(@b28_format_only, &1)),
      format_negated: Enum.any?(clauses, &Regex.match?(@b28_format_negated, &1)),
      local_limit: Enum.any?(clauses, &b28_local_limit?/1),
      deny_modify: Enum.any?(clauses, &Regex.match?(@b28_deny_modify, &1)),
      whole_modify: Enum.any?(clauses, &b28_whole_modify?/1),
      read_only: Regex.match?(@b28_read_only, text),
      conditional: Regex.match?(@b28_conditional, text)
    }

    b28_scope_decision(flags)
  end

  defp b28_local_limit?(clause) do
    Regex.match?(@b28_local_limit, clause) and not Regex.match?(@b28_format_only, clause)
  end

  defp b28_whole_modify?(clause) do
    range = "(?:整章|全章|整篇|全文)"
    verb = "(?:重写|改写|润色|修订|修改|整理|优化|调整|改)"

    positive =
      Regex.match?(~r/#{range}[^，,。；;]{0,12}#{verb}|#{verb}[^，,。；;]{0,12}#{range}/u, clause)

    positive and not Regex.match?(@b28_negated_whole, clause)
  end

  defp b28_scope_decision(%{format_only: true, format_negated: false}), do: {:ok, :format_only}
  defp b28_scope_decision(%{local_limit: true}), do: {:ok, :target_segments}

  defp b28_scope_decision(%{deny_modify: true, read_only: true, whole_modify: false}),
    do: {:error, :author_scope_not_authorized}

  defp b28_scope_decision(%{deny_modify: true, whole_modify: false}), do: {:ok, :target_segments}
  defp b28_scope_decision(%{whole_modify: true, conditional: false}), do: {:ok, :whole_chapter}
  defp b28_scope_decision(_flags), do: {:ok, :target_segments}

  # 目标章选择只用唯一证据：原话章序号/标题唯一匹配；否则单目标；多目标不猜（nil 交产品守卫）。
  defp chapter_revision_target_ref([], _author_text), do: nil

  defp chapter_revision_target_ref([target], _author_text), do: target.ref

  defp chapter_revision_target_ref(targets, author_text) do
    text = to_string(author_text)

    seq = chapter_seq_from_text(text)
    title_matches = Enum.filter(targets, &chapter_title_matches?(&1.title, text))

    cond do
      seq != nil and Enum.count(targets, &(&1.seq == seq)) == 1 ->
        Enum.find(targets, &(&1.seq == seq)).ref

      length(title_matches) == 1 ->
        hd(title_matches).ref

      true ->
        nil
    end
  end

  defp chapter_seq_from_text(text) do
    case Regex.run(~r/第\s*([0-9一二三四五六七八九十]+)\s*章/u, text) do
      [_, raw] ->
        case Integer.parse(raw) do
          {n, ""} -> n
          _ -> cn_chapter_seq(raw)
        end

      _ ->
        nil
    end
  end

  @cn_chapter_digits %{
    "一" => 1,
    "二" => 2,
    "三" => 3,
    "四" => 4,
    "五" => 5,
    "六" => 6,
    "七" => 7,
    "八" => 8,
    "九" => 9,
    "十" => 10
  }

  defp cn_chapter_seq(raw), do: Map.get(@cn_chapter_digits, raw)

  defp chapter_title_matches?(title, text) do
    title = to_string(title)
    core = title |> String.split(["：", ":"], parts: 2) |> List.last() |> String.trim()

    (String.length(core) >= 2 and String.contains?(text, core)) or
      String.contains?(text, title)
  end

  defp chapter_revision_arguments(arguments, prompt) do
    case chapter_revision_arguments(prompt) do
      nil ->
        arguments

      revision ->
        arguments =
          Map.merge(arguments, %{
            "action" => "execute",
            "capability" => revision.capability,
            "modification_scope" => revision.modification_scope,
            "adopted_content_ref" => revision.adopted_content_ref,
            "pending_artifact_ref" => nil,
            "frame_type" => nil,
            "dialogue_goal" => revision.dialogue_goal,
            "candidate_directions" => [],
            "author_content_registration" => false,
            "record_only" => false
          })

        if revision.modification_scope == "target_segments",
          do:
            Map.put(
              arguments,
              "target_segment_ids",
              chapter_revision_observed_target_ids(prompt, revision.adopted_content_ref)
            ),
          else: arguments
    end
  end

  # 固定替身仅取本轮真实读页中的首个完整片段，不据作者词句模拟定位理解。
  defp chapter_revision_observed_target_ids(%RequestIR{} = ir, chapter_ref) do
    messages =
      ir.messages |> Enum.reverse() |> Enum.take_while(&(&1.role != "user")) |> Enum.reverse()

    observations = RequestIR.visible_observations(%{ir | messages: messages})

    ids =
      for %{status: "ok", content: content, coverage: coverage} <- observations,
          content["tool"] == "chapter_read",
          coverage["chapter_ref"] == chapter_ref,
          segment <- content["target_segments"] || [],
          segment["byte_start"] >= get_in(coverage, ["prose_byte_range", "start"]),
          segment["byte_end"] <= get_in(coverage, ["prose_byte_range", "end"]),
          do: segment["segment_id"]

    Enum.take(Enum.uniq(ids), 1)
  end

  defp chapter_revision_observed_target_ids(_prompt, _chapter_ref), do: []

  # Q1c 已采纳设定修订：判断 prompt 在「已采纳可修订对象」段落列出真实 accepted ref。
  # 这里只消费目录，不猜目标；目标缺失时保持原 verdict（生产会走 await/拒绝路径）。
  defp adopted_revision_arguments(arguments, prompt) do
    ref = accepted_revision_ref(prompt)

    if adopted_revision_request?(prompt) do
      Map.merge(arguments, %{
        "action" => "execute",
        "capability" => "revise_adopted_content",
        "adopted_content_ref" => ref,
        "pending_artifact_ref" => nil,
        "frame_type" => nil,
        "dialogue_goal" => "把已保存设定中岑舟的年龄从二十五岁改成三十岁，其他内容保持不变。",
        "candidate_directions" => [],
        "author_content_registration" => false,
        "record_only" => false
      })
    else
      arguments
    end
  end

  defp adopted_revision_request?(prompt) do
    input = judgment_author_input(prompt)

    accepted_revision_ref(prompt) != nil and String.contains?(input, "已保存") and
      contains_any?(input, ["年龄", "改成", "修订"])
  end

  # 单调用判断 prompt 同时携带「已采纳可修订对象」目录与消息处置事实；两处都必须能
  # 取到真实 accepted ref，不能靠猜最新一条。
  defp accepted_revision_ref(prompt) do
    scope_operation(prompt)
    |> Map.get("adopted_content_targets", %{})
    |> Enum.find_value(fn {ref, operations} ->
      if "revise_adopted_content" in operations, do: ref
    end)
  end

  # 仅在 test/support 注入错误模型决定，供外部真实页面验证业务拒绝与纠正路径。
  defp author_registration_boundary_arguments(arguments, prompt) do
    input = judgment_author_input(prompt)

    cond do
      String.contains?(input, "来源缺失样例") ->
        Map.put(arguments, "author_content_source_ref", nil)

      String.contains?(input, "越界来源样例") ->
        Map.put(arguments, "author_content_source_ref", "unavailable-author-source")

      String.contains?(input, "矛盾动作样例") ->
        Map.merge(arguments, %{"action" => "execute", "capability" => "world_building"})

      String.contains?(input, "一次纠正样例") and
          not String.contains?(TestProviderPrompt.text(prompt), "本次响应未通过契约校验：") ->
        Map.put(arguments, "author_content_source_ref", nil)

      true ->
        arguments
    end
  end

  defp message_state_narrative(prompt) do
    input = judgment_author_input(prompt)
    facts = message_state_facts(prompt)

    source_adoptions = registration_adoptions(facts)

    lifecycle_narrative(prompt, input, facts) ||
      cond do
        String.contains?(input, "会话候选数量") ->
          "当前待采纳 #{facts["pending_adoption_count"]} 份，已处置 #{facts["resolved_adoption_count"]} 份，摘要省略 #{facts["omitted_adoptions"]} 份。"

        String.contains?(input, "读取结果回顾") ->
          readonly_result_narrative(facts)

        String.starts_with?(input, "先只记录这份资料") ->
          "已收到这份资料原文，本轮只记录，不生成候选。"

        Enum.any?(
          source_adoptions,
          &(&1["status"] in ["ACCEPTED", "EDITED_ACCEPTED"])
        ) ->
          "这份资料已经采纳入档，已有采纳结果可核对。"

        Enum.any?(source_adoptions, &(&1["status"] == "TENTATIVE")) ->
          "这份资料尚未采纳，请在已有候选卡上采纳。运行结束不代表已经入档。"

        true ->
          "我会引用上一条资料的原文生成待采纳候选，作者采纳后才会入档。"
      end
  end

  defp lifecycle_narrative(prompt, input, _facts) do
    cond do
      String.contains?(input, "没说是哪份") ->
        "请说明要修改哪份候选，当前不会执行修改。"

      contains_any?(input, ["读取结果回顾", "会话候选数量"]) ->
        nil

      material_intent(prompt) == :status ->
        material_state_narrative(prompt)

      material_intent(prompt) == :lifecycle ->
        lifecycle_plan_narrative(prompt)

      true ->
        nil
    end
  end

  # 只消费当前 scope 的 material_state：pending 来自本轮目录/旧格式候选，
  # resolved 来自当前明确状态段 JSON；不跨 scope、不读 DB/ctx。
  defp material_state_narrative(prompt) do
    state = PendingDialogueInput.material_state(prompt)

    cond do
      state.state == :bad_format ->
        "本轮 scope 的候选目录格式无法解析；我无法确认待采纳或已处置数量，" <>
          "也不会猜、不会用历史材料或章节统计补状态。"

      state.supplied? ->
        material_summary(state) <>
          material_entry_sections(state) <>
          material_omitted_note(state) <>
          "以上只来自本轮 scope 的实际处置事实；采纳/放弃以候选卡与账本为准，不是我重新执行的操作。"

      true ->
        "本轮 scope 没有提供当前作者资料/候选的处置状态；我无法确认待采纳或已处置数量，" <>
          "也不会用历史材料或章节统计补状态。"
    end
  end

  defp material_summary(state) do
    accepted = Enum.count(state.resolved, &accepted_material_status?/1)
    discarded = Enum.count(state.resolved, &discarded_material_status?/1)

    "待采纳 #{state.pending_count} 份；已处置 #{state.resolved_count} 份" <>
      "（ACCEPTED #{accepted} 份、DISCARDED #{discarded} 份）。" <>
      if(state.pending_count == 0,
        do: "当前没有待采纳候选。",
        else: "待采纳候选（TENTATIVE）：" <> material_sentence(state.pending)
      )
  end

  defp material_entry_sections(state) do
    accepted = Enum.filter(state.resolved, &accepted_material_status?/1)
    discarded = Enum.filter(state.resolved, &discarded_material_status?/1)
    other = (state.resolved -- accepted) -- discarded

    [
      {accepted, "已采纳（ACCEPTED）："},
      {discarded, "已放弃（DISCARDED）："},
      {other, "其他处置："}
    ]
    |> Enum.flat_map(fn
      {[], _label} -> []
      {entries, label} -> [label <> material_sentence(entries)]
    end)
    |> Enum.join()
  end

  defp material_omitted_note(%{omitted_count: count}) when count > 0 do
    "另有 #{count} 份未在本轮材料中展示；不能据此断言不存在。"
  end

  defp material_omitted_note(_state), do: ""

  defp material_entries(entries) do
    Enum.map_join(entries, "；", &material_entry_text/1)
  end

  defp material_entry_text(entry), do: entry.title || "（无标题）"

  defp material_sentence(entries) do
    text = material_entries(entries)
    text <> if(String.ends_with?(text, ["。", "！", "？", "；", ".", "!", "?"]), do: "", else: "。")
  end

  defp accepted_material_status?(entry) do
    material_status(entry) in ["ACCEPTED", "EDITED_ACCEPTED"]
  end

  defp discarded_material_status?(entry), do: material_status(entry) == "DISCARDED"

  defp material_status(entry) do
    entry.status |> to_string() |> String.upcase()
  end

  defp lifecycle_plan_narrative(prompt) do
    case pending_lifecycle_plan(prompt) do
      nil ->
        nil

      %{status: :ready, operation: "revise_pending_artifact"} ->
        "我会按要求生成独立修订候选，保留原稿，不自动入档。"

      %{status: :ready, operation: "discard_pending_artifact"} ->
        "我会放弃你指定的待采纳候选，不删除已保存的作品事实。"

      %{operation: operation, status: reason} ->
        lifecycle_clarification(operation, reason)
    end
  end

  defp readonly_result_narrative(facts) do
    case Enum.find(
           Map.get(facts, "recent_results", []),
           &String.contains?(&1["text"] || "", "项只读上下文读取")
         ) do
      nil -> "没有可核对的读取结果。"
      result -> result["text"]
    end
  end

  defp judgment_reply_body_narrative(exploratory, prompt) do
    reply_body =
      if exploratory do
        "围绕你的方向我给出两个可选切入，见下方候选；你可以直接采纳或继续聊。"
      else
        frame_message(
          slow_work_switch_prompt?(prompt),
          quality_diagnosis_prompt?(prompt),
          meta_discussion_prompt?(prompt),
          false,
          prompt
        )
      end

    "你想直接和我讨论这个话题；当前信息足够，我直接回应你。\n\n" <> reply_body
  end

  defp judgment_reply_frame(action, _exploratory, prompt) when action != "reply",
    do: {nil, judgment_dialogue_goal(prompt)}

  defp judgment_reply_frame("reply", true, prompt),
    do: {"creative_exploration", judgment_dialogue_goal(prompt)}

  defp judgment_reply_frame("reply", false, prompt) do
    cond do
      archive_write_prompt?(prompt) ->
        {"capability_gap", "把作者提供的内容登记进作品档案"}

      quality_diagnosis_prompt?(prompt) ->
        {"question_answer", "诊断章节胜利过轻削弱张力的原因"}

      meta_discussion_prompt?(prompt) ->
        {"meta_discussion", "约定先讨论方案再决定是否生成的协作方式"}

      true ->
        {"casual_reply", judgment_dialogue_goal(prompt)}
    end
  end

  defp judgment_dialogue_goal(prompt) do
    prompt
    |> judgment_author_input()
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
    |> String.slice(0, 80)
  end

  defp judgment_reason_code("reply"), do: "context_sufficient_for_direct_reply"
  defp judgment_reason_code("execute"), do: "single_capability_satisfies_request"
  defp judgment_reason_code("await_author"), do: "author_direction_required"
  defp judgment_reason_code(_action), do: "multi_step_dependencies_require_plan"

  # Q3b：档案写入类措辞（与生产判断 prompt 的 capability_gap 判别规则同语义）。
  defp archive_write_text?(normalized) do
    contains_any?(normalized, [
      "存档",
      "保存进档案",
      "写入档案",
      "登记进档案",
      "存进档案",
      "登记为作品设定"
    ])
  end

  defp archive_write_prompt?(prompt) do
    prompt |> judgment_author_input() |> String.downcase() |> archive_write_text?()
  end

  # 与帧机器 exploratory_prompt? 同一 terms（判断循环下 S2 候选判定不收窄），
  # 外加候选类显式词；创作产出类输入已被路由规则表先行截获。
  defp exploratory_prompt_text?(author_text) do
    contains_any?(author_text, [
      "生成",
      "角色",
      "方向",
      "怎么切入",
      "小说创作",
      "候选",
      "头脑风暴"
    ])
  end

  defp profile_route_match(normalized) do
    Enum.find_value(profile_route_rules(), default_profile_route(), fn
      {:contains, terms, route} ->
        if contains_any?(normalized, terms), do: route

      {:conversation_only, route} ->
        if conversation_only_text?(normalized), do: route
    end)
  end

  defp profile_route_rules do
    [
      # B11A CP3：开新卷动作（plan_next_volume）由服务端生成的真实作者文本——
      # 「请规划下一卷（第N卷）的卷蓝图与该卷开篇章节大纲。」→ 必定进入章节大纲 profile。
      # 只认产品文本，不认 slice id / 环境变量。
      {:contains, ["规划下一卷", "下一卷的卷蓝图"],
       {"plot_outline_with_context_v1", "模型选择章节大纲工作流。",
        ["model_profile_selected", "plot_outline_text_match"]}},
      {:contains, ["只读批量", "批量读取", "read-only batch", "readonly batch"],
       {"readonly_batch_context_v1", "模型选择只读批量上下文工作流。",
        ["model_profile_selected", "readonly_batch_text_match"]}},
      {:contains, ["正文草稿", "写下一章", "续写", "正文"],
       {"prose_drafting_with_quality_v1", "模型选择正文写作工作流。",
        ["model_profile_selected", "prose_drafting_text_match"]}},
      {:contains, ["章节大纲", "章节计划", "分章大纲", "卷纲", "outline"],
       {"plot_outline_with_context_v1", "模型选择章节大纲工作流。",
        ["model_profile_selected", "plot_outline_text_match"]}},
      {:contains, ["角色演化", "角色成长", "当前状态", "关系变化", "受伤", "黑化"],
       {"character_evolution_with_context_v1", "模型选择角色演化工作流。",
        ["model_profile_selected", "character_evolution_text_match"]}},
      {:contains, ["世界观", "世界设定", "世界规则", "伏笔", "悬念", "线索", "写作规则", "风格规则", "文风"],
       {"world_building_with_context_v1", "模型选择世界设定工作流。",
        ["model_profile_selected", "world_building_text_match"]}},
      {:conversation_only, default_profile_route()},
      {:contains, ["角色阵容", "现有角色", "已有角色", "反派"],
       {"character_design_with_context_v1", "模型选择角色设计工作流。",
        ["model_profile_selected", "character_design_context_text_match"]}}
    ]
  end

  defp default_profile_route do
    {"conversation_turn_v1", "模型选择普通对话回应工作流。",
     ["model_profile_selected", "default_conversation_turn"]}
  end

  defp profile_route_response(profile_ref, summary, reason_codes, author_text) do
    %{
      profile_ref: profile_ref,
      summary: summary,
      reason_codes: reason_codes,
      matched_terms: profile_route_matched_terms(author_text),
      confidence: 1.0
    }
  end

  defp agent_next_step_decision_response(prompt) do
    profile_decision = profile_next_step_decision(prompt)

    decision =
      cond do
        observation_present?(prompt, "artifact_created") ->
          agent_done_packet(prompt)

        not is_nil(profile_decision) ->
          profile_decision

        observation_present?(prompt, "character_roster") and
            String.contains?(prompt, "重复读取角色阵容") ->
          continue_next("再次读取当前角色阵容，检查是否有新增信息。", "character_roster", "none", [
            "agentic_next_step",
            "repeat_roster_probe"
          ])

        observation_present?(prompt, "character_roster") ->
          continue_next("基于已读取的角色阵容设计新的主要反派。", "character_design", "tentative", [
            "agentic_next_step",
            "roster_observation_consumed"
          ])

        true ->
          continue_next("先读取当前作品已确认角色阵容。", "character_roster", "none", [
            "agentic_next_step",
            "missing_roster_observation"
          ])
      end

    structured_next_step_decision(decision, prompt)
  end

  defp structured_next_step_decision(packet, prompt) when is_map(packet) do
    {advanced, plan_holds, new_constraint} = next_step_evaluation(packet, prompt)

    tail = %{
      evaluation_of_last: %{
        advanced: advanced,
        plan_holds: plan_holds,
        new_constraint: new_constraint
      },
      decision: decision_for_plan_holds(packet, plan_holds),
      next_action: Map.fetch!(packet, :next_action),
      plan_revision: plan_revision_for(plan_holds, new_constraint, prompt),
      reason_codes: Map.get(packet, :reason_codes, []),
      confidence: Map.get(packet, :confidence, 1.0)
    }

    Map.fetch!(packet, :reasoning) <> "\n" <> Jason.encode!(tail)
  end

  defp next_step_evaluation(packet, prompt) do
    plan_holds = not String.contains?(prompt, "NNARR_REPLAN_PLAN_HOLDS_FALSE")
    advanced = Map.get(Map.fetch!(packet, :decision), :type) != "no_progress"
    new_constraint = if plan_holds, do: nil, else: "现有计划前提不成立，需要重排下一步。"

    {advanced, plan_holds, new_constraint}
  end

  defp decision_for_plan_holds(packet, false) do
    case Map.fetch!(packet, :decision) do
      %{type: "continue"} -> %{type: "replan"}
      %{"type" => "continue"} -> %{type: "replan"}
      decision -> decision
    end
  end

  defp decision_for_plan_holds(packet, _plan_holds), do: Map.fetch!(packet, :decision)

  defp continue_next(reasoning, target_tool_ref, write_intent, reason_codes) do
    %{
      reasoning: reasoning,
      decision: %{type: "continue"},
      next_action: %{
        target_tool_ref: target_tool_ref,
        write_intent: write_intent,
        risk_hint: "low"
      },
      plan_revision: nil,
      reason_codes: reason_codes,
      confidence: 1.0
    }
  end

  defp done_next(reasoning, reason_codes) do
    %{
      reasoning: reasoning,
      decision: %{type: "done"},
      next_action: %{target_tool_ref: nil, write_intent: "none", risk_hint: "low"},
      plan_revision: nil,
      reason_codes: reason_codes,
      confidence: 1.0
    }
  end

  defp plan_revision_for(false, revision_reason, prompt) do
    %{
      plan_version: prompt_plan_version(prompt) + 1,
      revision_reason: revision_reason
    }
  end

  defp plan_revision_for(_plan_holds, _revision_reason, _prompt), do: nil

  defp prompt_plan_version(prompt) do
    case Regex.run(~r/plan_version:\s*(\d+)/, prompt) do
      [_, value] -> String.to_integer(value)
      _ -> 1
    end
  end

  defp profile_next_step_decision(prompt) do
    cond do
      String.contains?(prompt, "profile_ref: plot_outline_with_context_v1") ->
        plot_outline_next_step_decision(prompt)

      String.contains?(prompt, "profile_ref: prose_drafting_with_quality_v1") ->
        prose_drafting_next_step_decision(prompt)

      String.contains?(prompt, "profile_ref: character_evolution_with_context_v1") ->
        character_evolution_next_step_decision(prompt)

      String.contains?(prompt, "profile_ref: world_building_with_context_v1") ->
        world_building_next_step_decision(prompt)

      String.contains?(prompt, "profile_ref: prose_revision_from_findings_v1") ->
        prose_revision_next_step_decision(prompt)

      true ->
        nil
    end
  end

  defp agent_done_packet(prompt) do
    {summary, reason_code} =
      cond do
        String.contains?(prompt, "profile_ref: plot_outline_with_context_v1") ->
          {"已生成待采纳大纲候选，本轮目标已经满足。", "tentative_outline_draft_created"}

        String.contains?(prompt, "profile_ref: character_evolution_with_context_v1") ->
          {"已生成待采纳角色演化候选，本轮目标已经满足。", "tentative_character_evolution_seed_created"}

        String.contains?(prompt, "profile_ref: world_building_with_context_v1") ->
          {"已生成待采纳世界设定候选，本轮目标已经满足。", "tentative_world_building_seed_created"}

        String.contains?(prompt, "profile_ref: prose_drafting_with_quality_v1") ->
          {"已生成待采纳正文草稿并完成质量复核，本轮目标已经满足。", "tentative_prose_fragment_created"}

        String.contains?(prompt, "profile_ref: prose_revision_from_findings_v1") ->
          {"已生成待采纳修订草稿，本轮目标已经满足。", "tentative_revision_fragment_created"}

        true ->
          {"已生成待采纳角色候选，本轮目标已经满足。", "tentative_character_seed_created"}
      end

    done_next(summary, ["goal_satisfied", reason_code])
  end

  defp plot_outline_next_step_decision(prompt) do
    if observation_present?(prompt, "outline_context") do
      continue_next("基于已读取的章节上下文生成章节大纲草稿。", "plot_outline", "tentative", [
        "agentic_next_step",
        "outline_context_consumed"
      ])
    else
      context_assemble_decision("先读取章节大纲规划上下文。", "missing_outline_context")
    end
  end

  defp prose_drafting_next_step_decision(prompt) do
    if observation_present?(prompt, "prose_context") do
      continue_next("基于已读取的正文上下文生成正文草稿并完成质量复核。", "prose_writing", "tentative", [
        "agentic_next_step",
        "prose_context_consumed"
      ])
    else
      context_assemble_decision("先读取正文写作上下文。", "missing_prose_context")
    end
  end

  defp character_evolution_next_step_decision(prompt) do
    if observation_present?(prompt, "character_evolution_context") do
      continue_next("基于已读取的角色上下文生成角色演化草稿。", "character_evolution", "tentative", [
        "agentic_next_step",
        "character_evolution_context_consumed"
      ])
    else
      context_assemble_decision("先读取角色演化上下文。", "missing_character_evolution_context")
    end
  end

  defp world_building_next_step_decision(prompt) do
    if observation_present?(prompt, "custom") and String.contains?(prompt, "世界设定上下文") do
      continue_next("基于已读取的作品设定上下文生成世界设定草稿。", "world_building", "tentative", [
        "agentic_next_step",
        "world_building_context_consumed"
      ])
    else
      context_assemble_decision("先读取作品设定上下文。", "missing_world_building_context")
    end
  end

  defp prose_revision_next_step_decision(prompt) do
    observations = existing_observation_section(prompt)

    cond do
      String.contains?(observations, "已生成新的修订候选") ->
        continue_next("汇总修订候选给作者确认。", "revision_finalize", "none", [
          "agentic_next_step",
          "revision_candidate_ready"
        ])

      String.contains?(observations, "重新经过 Orchestrator") ->
        continue_next("基于修订计划生成正文修订候选。", "prose_writing", "tentative", [
          "agentic_next_step",
          "revision_plan_consumed"
        ])

      String.contains?(observations, "已读取待修订草稿") ->
        continue_next("制定修订执行策略并重新经过系统裁决。", "revision_plan", "none", [
          "agentic_next_step",
          "revision_source_consumed"
        ])

      true ->
        continue_next("读取待修订草稿和质量发现。", "revision_prepare", "none", [
          "agentic_next_step",
          "missing_revision_source"
        ])
    end
  end

  defp existing_observation_section(prompt) do
    prompt
    |> String.split("## 决策规则", parts: 2)
    |> hd()
  end

  defp context_assemble_decision(summary, reason_code) do
    continue_next(summary, "context_assemble", "none", ["agentic_next_step", reason_code])
  end

  defp observation_present?(prompt, type) do
    String.contains?(prompt, "/ #{type}:") or String.contains?(prompt, "#{type} /")
  end

  defp single_action_plan_response(prompt, author_text) do
    tool_name = tool_name_for_prompt(author_text)

    {authoring_intent, target_chapter, requested_chapter_raw} =
      authoring_intent_for(prompt, author_text)

    target_word_count = target_word_count_from_text(author_text)
    rewrite? = authoring_intent == "rewrite"

    action =
      %{
        action_id: "act-slice-verify",
        action_type: "capability_invocation",
        summary: action_summary(tool_name, author_text),
        target_ref: tool_name,
        write_intent: if(rewrite?, do: "production_candidate", else: "tentative"),
        risk_hint: if(rewrite?, do: "high", else: "low")
      }
      |> maybe_put_authoring(authoring_intent, target_chapter)
      |> maybe_put_requested_chapter_raw(requested_chapter_raw)
      |> maybe_put_target_word_count(target_word_count)

    %{
      plan_goal_summary: "验证工作台 micro plan 入口",
      risk_hint: if(rewrite?, do: "high", else: "low"),
      requires_confirmation_hint: false,
      proposed_actions: [action],
      state_changes_requested: [],
      required_capabilities: [tool_name],
      fallback_message: "如果暂时不能生成，就先继续用对话收束方向。"
    }
  end

  defp multi_step_downgrade_prompt?(text) do
    contains_any?(text, ["同时重写", "多个操作", "多步推进"]) and
      contains_any?(text, ["主角动机", "角色动机"]) and
      String.contains?(text, "伏笔")
  end

  defp multi_step_plan_response do
    %{
      plan_goal_summary: "拆解作者提出的多项创作操作",
      risk_hint: "medium",
      requires_confirmation_hint: false,
      proposed_actions: [
        %{
          action_id: "act-slice-downgrade-prose",
          action_type: "capability_invocation",
          summary: "重写第一章正文草稿",
          target_ref: "prose_writing",
          write_intent: "tentative",
          risk_hint: "medium",
          authoring_intent: "rewrite",
          target_chapter: nil,
          requested_chapter_raw: "第一章",
          target_word_count: nil
        },
        %{
          action_id: "act-slice-downgrade-character",
          action_type: "capability_invocation",
          summary: "更新主角动机设定",
          target_ref: "character_design",
          write_intent: "tentative",
          risk_hint: "medium",
          authoring_intent: "none",
          target_chapter: nil,
          requested_chapter_raw: nil,
          target_word_count: nil
        },
        %{
          action_id: "act-slice-downgrade-foreshadowing",
          action_type: "capability_invocation",
          summary: "整理伏笔清单",
          target_ref: "world_building",
          write_intent: "tentative",
          risk_hint: "medium",
          authoring_intent: "none",
          target_chapter: nil,
          requested_chapter_raw: nil,
          target_word_count: nil
        }
      ],
      state_changes_requested: [],
      required_capabilities: ["prose_writing", "character_design", "world_building"],
      fallback_message: "这个请求包含多项独立创作操作，建议先拆成单个步骤逐步推进。"
    }
  end

  defp maybe_put_authoring(action, nil, _chapter), do: action

  defp maybe_put_authoring(action, intent, chapter) do
    action
    |> Map.put(:authoring_intent, intent)
    |> Map.put(:target_chapter, chapter)
  end

  defp maybe_put_requested_chapter_raw(action, nil), do: action

  defp maybe_put_requested_chapter_raw(action, raw),
    do: Map.put(action, :requested_chapter_raw, raw)

  defp maybe_put_target_word_count(action, nil), do: action
  defp maybe_put_target_word_count(action, n), do: Map.put(action, :target_word_count, n)

  # 目标字数识别（确定性）：作者文本里的"约 N 字 / N 字"。与真实 LLM 的篇幅识别对称。
  defp target_word_count_from_text(text) do
    case Regex.run(~r/(\d+)\s*字/u, text) do
      [_, n] -> String.to_integer(n)
      _ -> nil
    end
  end

  # 续写/重写意图识别（确定性）：仅当 plan prompt 已带「作品章节」列表时才可能续写/重写。
  # 作者「接着/继续/续写/往下写」→ continuation；「推翻/重写/改写」→ rewrite。
  # target_chapter 精确取自 prompt 的作品章节列表（与真实 LLM「精确复制」规则一致）。
  defp authoring_intent_for(prompt, author_text) do
    case accepted_chapters_in_prompt(prompt) do
      [] ->
        {nil, nil, nil}

      chapters ->
        intent =
          cond do
            contains_any?(author_text, ["推翻", "重写", "改写", "重新写"]) ->
              "rewrite"

            contains_any?(author_text, ["接着", "继续", "续写", "往下写", "再写", "补一段", "补写"]) ->
              "continuation"

            true ->
              nil
          end

        resolve_chapter_refs(intent, author_text, chapters)
    end
  end

  # 返回 {intent, target_chapter（planner 匹配到列表的全名，未匹配为 nil）, requested_chapter_raw（作者点名原文）}。
  # 与真实 LLM「精确匹配列表标题或置空」对称：按章号把作者点名的章对到列表全名。
  defp resolve_chapter_refs(nil, _author_text, _chapters), do: {nil, nil, nil}

  defp resolve_chapter_refs(intent, author_text, chapters) do
    case named_chapter_token(author_text) do
      nil ->
        # 未点名具体章（如"接着往下写"）：维持既有"默认归首章"行为，不报缺失。
        {intent, target_chapter_for(chapters), nil}

      token ->
        num = chapter_num(token)
        matched = num && chapter_title_for_num(chapters, num)

        # 点名但匹配不到列表 → target_chapter=nil（block 信号）；匹配到 → 列表全名。
        {intent, matched, token}
    end
  end

  # 章条目（新格式）按 seq 匹配作者点名章号；旧兼容条目按 title 内嵌章号匹配。
  # 返回列表里该章的**真实 title**（target_chapter 必须精确复制 title，不是整行）。
  defp chapter_title_for_num(chapters, num) do
    case Enum.find(chapters, &chapter_entry_num_match?(&1, num)) do
      nil -> nil
      %{title: title} -> title
      title when is_binary(title) -> title
    end
  end

  defp chapter_entry_num_match?(%{seq: seq}, num) when is_integer(seq), do: seq == num
  defp chapter_entry_num_match?(%{title: title}, num), do: chapter_num(title) == num
  defp chapter_entry_num_match?(title, num) when is_binary(title), do: chapter_num(title) == num
  defp chapter_entry_num_match?(_entry, _num), do: false

  defp named_chapter_token(text) do
    case Regex.run(~r/第\s*[0-9零一二三四五六七八九十百两]+\s*章/u, text) do
      [token] -> String.replace(token, ~r/\s+/, "")
      _ -> nil
    end
  end

  @cn_digits %{
    "零" => 0,
    "一" => 1,
    "二" => 2,
    "两" => 2,
    "三" => 3,
    "四" => 4,
    "五" => 5,
    "六" => 6,
    "七" => 7,
    "八" => 8,
    "九" => 9
  }

  # 从"第N章"提取章号（Arabic 或中文 1-99），匹配不出为 nil。
  defp chapter_num(nil), do: nil

  defp chapter_num(text) when is_binary(text) do
    cond do
      match = Regex.run(~r/第\s*(\d+)\s*章/u, text) ->
        match |> Enum.at(1) |> String.to_integer()

      match = Regex.run(~r/第\s*([零一二三四五六七八九十百两]+)\s*章/u, text) ->
        cn_numeral(Enum.at(match, 1))

      true ->
        nil
    end
  end

  defp cn_numeral(s) do
    cond do
      s == "十" -> 10
      String.starts_with?(s, "十") -> 10 + cn_digit(String.slice(s, 1, 8))
      String.contains?(s, "十") -> cn_tens(s)
      true -> cn_digit(s)
    end
  end

  defp cn_tens(s) do
    [tens, ones] = String.split(s, "十", parts: 2)
    cn_digit(tens) * 10 + if(ones == "", do: 0, else: cn_digit(ones))
  end

  defp cn_digit(""), do: 0
  defp cn_digit(s), do: Map.get(@cn_digits, s, 0)

  # planner prompt「## 作品章节」段的条目（B24 I-READ-9：模型可见章节索引带唯一
  # chapter_ref / seq / title 双面身份）。行格式：
  #   - 第 N 章「<title>」[chapter_ref=chapter:<uuid>]（计划中）
  # 旧兼容行（无 `第 N 章「」` 前缀）整行即 title，seq/chapter_ref 为 nil。
  # 返回 `[%{title, seq, chapter_ref, has_prose}]`。
  defp accepted_chapters_in_prompt(prompt) do
    Enum.map(scope_chapters(prompt), fn entry ->
      %{
        title: entry["title"],
        seq: entry["seq"],
        chapter_ref: entry["ref"],
        has_prose: entry["has_prose"]
      }
    end)
  end

  # checkpoint 1 单章续写：默认归第一章（与 driver 续写第 1 章一致）。
  # 兼容产物：条目 map 取 title；纯标题字符串直接返回。
  defp target_chapter_for([%{title: title} | _]), do: title
  defp target_chapter_for([title | _]) when is_binary(title), do: title
  defp target_chapter_for(_chapters), do: nil

  defp tool_name_for_prompt(prompt) do
    cond do
      readonly_character_query_prompt?(prompt) ->
        "character_roster"

      character_evolution_request_prompt?(prompt) ->
        "character_evolution"

      contains_any?(prompt, ["正文", "片段", "开场"]) ->
        "prose_writing"

      contains_any?(prompt, ["角色", "人物", "主角"]) ->
        "character_design"

      contains_any?(prompt, ["大纲", "章节"]) ->
        "plot_outline"

      true ->
        "world_building"
    end
  end

  defp action_summary(tool_name, author_text) do
    summary =
      case tool_name do
        "character_roster" -> "查看当前作品已确认角色列表"
        "prose_writing" -> "生成一段正文草稿"
        "character_design" -> "生成一个角色设定草案"
        "plot_outline" -> "生成一份大纲草案"
        "world_building" -> "生成一组世界设定草案"
        _ -> "生成一组可供作者继续选择的创作方向"
      end

    if String.contains?(author_text, @tool_failure_marker) do
      "#{@tool_failure_marker} #{summary}"
    else
      summary
    end
  end

  defp contains_any?(text, terms) do
    Enum.any?(terms, &String.contains?(text, &1))
  end

  defp author_input_text(prompt) do
    case TestProviderPrompt.author_text(prompt) do
      "" -> author_input_text_from_prompt(legacy_author_text(prompt))
      text -> author_input_text_from_prompt(text)
    end
  end

  # 非 IR 的 wire messages 形态没有 canonical provenance，但最后一条 user 消息就是
  # 真实调用方给出的作者原话；只读其原字节，不从整段拼接文本重新推断。
  defp legacy_author_text(%{messages: messages}) when is_list(messages),
    do: last_user_content(messages) || prompt_text(%{messages: messages})

  defp legacy_author_text(prompt) when is_list(prompt) do
    last_user_content(prompt) || prompt_text(prompt)
  end

  defp legacy_author_text(prompt), do: prompt_text(prompt)

  defp last_user_content(messages) do
    messages
    |> Enum.reverse()
    |> Enum.find_value(fn
      %{role: "user", content: content} when is_binary(content) -> content
      _message -> nil
    end)
  end

  # 依次尝试各代 prompt 的作者输入段体裁；最后一个为判断①（ADR-0025）。
  @author_input_patterns [
    ~r/用户消息：\s*(.*?)\s*$/s,
    ~r/## 用户输入\s*(.*?)\s*## 输出格式/s,
    ~r/##\s*作者输入\s*\n(.*?)(?:\n##|\z)/su
  ]

  defp author_input_text_from_prompt(prompt) do
    Enum.find_value(@author_input_patterns, prompt, fn pattern ->
      case Regex.run(pattern, prompt) do
        [_, text] -> String.trim(text)
        _ -> nil
      end
    end)
  end

  defp author_input_text_from_profile_route_prompt(prompt) do
    case Regex.run(~r/## 作者输入\s*(.*?)\s*## 可选 profile/su, prompt) do
      [_, text] -> String.trim(text)
      _ -> author_input_text_from_prompt(prompt)
    end
  end

  defp explicit_no_candidate_text?(normalized) do
    contains_any?(normalized, ["不生成候选", "不生成草稿", "只交流观点", "先只聊"])
  end

  defp conversation_only_text?(normalized) do
    explicit_no_candidate_text?(normalized) or
      contains_any?(normalized, [
        "不写正文",
        "不要写正文",
        "不用写正文",
        "先聊方向",
        "只聊方向",
        "讨论方向"
      ])
  end

  defp profile_route_matched_terms(text) do
    [
      "角色阵容",
      "现有角色",
      "反派",
      "正文草稿",
      "写下一章",
      "续写",
      "正文",
      "章节大纲",
      "章节计划",
      "角色演化",
      "当前状态",
      "受伤",
      "世界设定",
      "伏笔",
      "线索",
      "写作规则",
      "风格规则",
      "provider 进度",
      "流式进度",
      "只读批量"
    ]
    |> Enum.filter(&String.contains?(text, &1))
  end

  # B27 CP3d：creative prompt 以稳定段标记（SharedRules）识别；anchor 文本仍用于
  # brief/context 抽取，但不再依赖旧模板固定位置。无标记时回退 author_input 抽取。

  defp scope_operation(prompt) do
    get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["operation"]) || %{}
  end

  defp creative_prompt_parts(prompt) do
    operation = scope_operation(prompt)

    {Map.get(operation, "creative_brief", TestProviderPrompt.author_text(prompt)),
     Map.get(operation, "context_text", "")}
  end

  # 章节正文 item 标题取章节计划标题（"第N章：标题"，止于下一个分隔符），让采纳后的章节名
  # 是真实章名而非占位。无法识别章号时回退占位标题。
  defp creative_title(prompt, brief, fingerprint) do
    cond do
      character_seed_prompt?(prompt) ->
        "沈砚 #{String.slice(fingerprint, 0, 4)}"

      world_setting_prompt?(prompt) ->
        world_setting_title(prompt, brief, fingerprint)

      true ->
        case Regex.run(~r/第\d+章[：:]\s*[^：:。\n]+/u, brief) do
          [chapter_title] -> String.trim(chapter_title)
          _ -> "待确认正文草稿 #{fingerprint}"
        end
    end
  end

  defp creative_body(prompt, brief, context) do
    cond do
      character_seed_prompt?(prompt) -> character_body(brief, context)
      world_setting_prompt?(prompt) -> world_setting_body(prompt, brief, context)
      true -> prose_body(brief, context)
    end
  end

  defp world_setting_title(prompt, brief, fingerprint) do
    suffix = String.slice(fingerprint, 0, 4)

    case world_setting_kind(prompt, brief) do
      :foreshadowing -> "伏笔：矿区旧账 #{suffix}"
      :style_rule -> "风格规则：审计式悬疑 #{suffix}"
      :world_rule -> "规则：灵气账单 #{suffix}"
      :constraint -> "约束：谜底释放 #{suffix}"
    end
  end

  defp world_setting_body(prompt, brief, context) do
    nonce_line = setting_nonce_line(brief, context)

    lines =
      case world_setting_kind(prompt, brief) do
        :foreshadowing ->
          [
            "伏笔线索：矿区旧账编号会在主角第一次查看欠费记录时出现。",
            "首次出现位置：第一卷矿区调查线。",
            "推进方式：每次出现都揭露一层公司灵气账单黑幕。",
            "回收方式：第三卷用旧账编号证明真正债主并非主角母亲。",
            "风险与禁忌：回收前不得提前说破旧账编号的真实归属。"
          ]

        :style_rule ->
          [
            "风格规则：后续写作保持审计式悬疑和赛博修仙质感。",
            "适用文本范围：公司、灵气账单、矿区调查相关章节。",
            "禁止事项：不得用旁白提前解释谜底，不得让角色无代价获得答案。",
            "推荐写法：用账单、阵纹、巡检记录推动冲突。",
            "后续复核方式：每次采纳正文前检查是否保留悬疑压力。"
          ]

        :world_rule ->
          [
            "世界规则：灵气以公司账单计价，欠费会触发巡检追缴。",
            "适用范围：城市矿区、修士交易所和低阶居民生活线。",
            "例外条件：黑市阵芯可以短时绕过追缴，但会留下审计痕迹。",
            "对人物选择的压力：角色必须在生存、债务和道义之间选择。",
            "与既有设定的关系：不覆盖已有章节计划，只补充可召回的作品规则。"
          ]

        :constraint ->
          [
            "约束内容：谜底回收前不得直接解释旧账编号真实归属。",
            "适用范围：矿区旧账、巡检账单和母亲失踪相关章节。",
            "禁止事项：不得让旁白提前剧透，不得让角色无代价破解账本。",
            "例外条件：只允许以误导性线索推进读者猜测。",
            "后续复核方式：采纳正文前检查信息释放是否仍保留悬念。"
          ]
      end

    [lines, [nonce_line]]
    |> List.flatten()
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  defp world_setting_kind(prompt, brief),
    do: prompt_setting_kind(prompt) || brief_setting_kind(brief)

  defp prompt_setting_kind(prompt) do
    cond do
      scope_operation(prompt)["artifact_type"] == "foreshadowing_seed" ->
        :foreshadowing

      scope_operation(prompt)["artifact_type"] == "style_rule_seed" ->
        :style_rule

      scope_operation(prompt)["artifact_type"] == "world_rule_seed" ->
        :world_rule

      scope_operation(prompt)["artifact_type"] == "constraint_seed" ->
        :constraint

      true ->
        nil
    end
  end

  defp brief_setting_kind(brief) do
    cond do
      contains_any?(brief, ["伏笔", "悬念", "线索", "回收"]) ->
        :foreshadowing

      contains_any?(brief, ["风格", "文风", "写作规则"]) ->
        :style_rule

      contains_any?(brief, ["约束", "限制", "禁止", "不得", "禁忌"]) ->
        :constraint

      contains_any?(brief, ["规则", "规则体系", "世界规则"]) ->
        :world_rule

      true ->
        :world_rule
    end
  end

  defp setting_nonce_line(brief, context) do
    tokens =
      [brief, context]
      |> Enum.join("\n")
      |> random_identifier_tokens()
      |> Enum.take(3)
      |> Enum.join("、")

    if tokens == "", do: "", else: "校验标识：#{tokens}"
  end

  defp prose_body(brief, context) do
    case special_quality_fixture_body(brief, context) do
      nil -> ordinary_prose_body(brief, context)
      body -> body
    end
    |> maybe_append_revision_fingerprint(brief, context)
  end

  defp special_quality_fixture_body(brief, context) do
    if revision_brief?(brief), do: nil, else: first_draft_quality_fixture_body(brief, context)
  end

  defp first_draft_quality_fixture_body(brief, context) do
    cond do
      intentional_rhetoric_prose?(brief, context) -> intentional_rhetoric_body()
      narrative_pacing_mismatch_prose?(brief, context) -> narrative_pacing_mismatch_body()
      action_beat_prose?(brief, context) -> action_beat_body(brief, context)
      true -> nil
    end
  end

  defp ordinary_prose_body(brief, context) do
    target_word_count = target_word_count_in_brief(brief)

    cond do
      continuation_brief?(brief) -> continuation_body(brief, context)
      is_integer(target_word_count) -> length_targeted_body(target_word_count, brief, context)
      true -> opening_body(brief, context)
    end
  end

  # 判断②改进闭环（CP3b）：改进重试的 writer prompt 携带质量 finding 观察——
  # 修正稿统一带修正指纹句（复评桩据此放行），与 body 分支形态无关。
  defp maybe_append_revision_fingerprint(body, brief, context) do
    text = "#{brief}\n#{context}"

    if String.contains?(text, "续行修正指引") or
         String.contains?(text, "违反既有规则且需要作者确认") or
         String.contains?(text, "需要作者确认的设定变化") do
      body <> "\n这一次他改写了约定：已为规则变化补上对应代价，复活的代价是他亲手烧掉了自己的名字。"
    else
      body
    end
  end

  # 作者要“短促 + 动作/打斗/追击”才命中（两类词同时出现），其它正文 slice 不受影响。
  defp action_beat_prose?(brief, context) do
    text = "#{brief}\n#{context}"
    contains_any?(text, ["短促", "短句", "快节奏"]) and contains_any?(text, ["动作", "打斗", "追击", "缠斗"])
  end

  defp intentional_rhetoric_prose?(brief, _context),
    do: String.contains?(to_string(brief), "刻意排比演练")

  defp narrative_pacing_mismatch_prose?(brief, _context),
    do: String.contains?(to_string(brief), "章节节奏错配演练")

  # revision_section 由 application 渲染为「[质量修订要求]…」追加在锚点之后；修订轮即便
  # 上文动作场面雷同，也产出节奏有变化的新稿，证明“按问题重写”确实换了一稿。
  defp revision_brief?(brief), do: String.contains?(to_string(brief), "[质量修订要求]")

  # 句首与行结构高度雷同的短促动作段：形式分析召回后交给 evaluator 判定。
  defp action_beat_body(brief, context) do
    nonce_text =
      "#{brief}\n#{context}" |> random_identifier_tokens() |> Enum.take(1) |> Enum.join("、")

    nonce_line = if nonce_text == "", do: "他咬住暗号继续逼近。", else: "他咬住暗号#{nonce_text}继续逼近。"

    [
      "他猛地侧身。",
      "他一刀劈下。",
      "他反手格挡。",
      "他迈步逼近。",
      nonce_line
    ]
    |> Enum.join("\n")
  end

  defp intentional_rhetoric_body do
    [
      "他要活着。",
      "他要回去。",
      "他要雪耻。"
    ]
    |> Enum.join("\n")
  end

  defp narrative_pacing_mismatch_body do
    [
      "雨落在窗沿。",
      "灯影缓慢地移过旧墙。",
      "他反复擦拭那枚已经干净的杯子。",
      "钟声响过三次，房间里仍然没有新的决定。"
    ]
    |> Enum.join("\n")
  end

  defp character_body(brief, context) do
    nonce_text =
      [brief, context]
      |> Enum.join("\n")
      |> random_identifier_tokens()
      |> Enum.take(3)
      |> Enum.join("、")

    nonce_line =
      if nonce_text == "",
        do: "校验标识：（无）",
        else: "校验标识：#{nonce_text}"

    [
      "定位：灵气交易所稽查官，适合作为主角阵营的冷峻调查者。",
      "动机：查清灵气账单异常背后的权力交易，同时保护被系统规则压迫的普通修士。",
      "背景：出身底层账务区，曾因旧阵芯事故失去重要同伴，因此对交易所内部黑账格外敏感。",
      "关系：会主动避开与现有角色重名，并与黑市、交易所、巡检车势力形成可冲突关系。",
      "弧光：从只相信证据的孤立稽查者，逐步学会把他人托付纳入自己的判断。",
      "外貌：身形瘦削，常穿磨旧的深色制服，左腕嵌着会短暂发光的旧阵芯。",
      "语言风格：短句、克制、带审计式追问，很少表达情绪。",
      "能力体系绑定：擅长读取灵气账单、追踪阵纹流水和识别伪造功法凭证。",
      nonce_line,
      "作品专属维度：可围绕作者请求继续补足境界、功法、社会关系和关键弱点。请求摘要：#{String.slice(brief, 0, 80)}"
    ]
    |> Enum.join("\n")
  end

  # 目标字数槽（Slice B）：作者明确篇幅诉求时，确定性产出有效字数贴近 N 的正文。
  # 以 opening_body 为骨架（含 nonce 句，保 I3），再用带序号的填充句补到 >= N；
  # 序号让句子字节互不相同（不靠重复同句注水）。有效字数落在 [N, N + 一句] 区间。
  defp length_targeted_body(target, brief, context) do
    base = opening_body(brief, context)
    fill_to_word_count([base], effective_count(base), target, 1)
  end

  defp fill_to_word_count(acc, count, target, _idx) when count >= target do
    acc |> Enum.reverse() |> Enum.join("\n")
  end

  defp fill_to_word_count(acc, count, target, idx) do
    line = filler_line(idx)
    fill_to_word_count([line | acc], count + effective_count(line), target, idx + 1)
  end

  defp filler_line(idx) do
    "他在第#{idx}道阵纹前停下脚步，指尖缓缓描过冷硬的刻痕，把这一处岔路的走向与气味默默记进心里。"
  end

  # 从创作简述里取作者篇幅诉求（turn_execution 注入的"目标字数：约 N 字"）。
  defp target_word_count_in_brief(brief) do
    case Regex.run(~r/目标字数：约\s*(\d+)\s*字/u, brief) do
      [_, n] -> String.to_integer(n)
      _ -> nil
    end
  end

  # 有效字数口径与 NovelDomain.ProseWordCount 对齐（字母/表意文字/数字），
  # novel_agent 不依赖 novel_domain，故在此本地实现同口径正则。
  defp effective_count(text) do
    ~r/[^\p{L}\p{N}]/u |> Regex.replace(text, "") |> String.length()
  end

  defp continuation_brief?(brief) do
    contains_any?(brief, ["接着", "继续", "续写", "往下写", "再写", "补一段", "补写", "推翻", "重写", "改写"])
  end

  defp opening_body(brief, context) do
    subject = creative_subject(brief)
    nonce_text = context |> random_identifier_tokens() |> Enum.take(3) |> Enum.join("、")

    nonce_sentence =
      if nonce_text == "", do: "", else: "档案暗码 #{nonce_text} 像冷光一样贴在他的视野边缘，提醒这不是幻觉。"

    [
      roster_presence_sentence(context),
      "夜色压在#{subject}上，灵气账单从屋檐下垂落，像一串即将燃尽的符纸。",
      # D1/D2 词表扩后正文不得含叙事层元词（此句原为「主角停在巷口…」——CP1 组合遗漏，
      # 会让所有 prose 采纳场景撞 require_confirmation）。
      "他停在巷口，听见远处公司巡检车的低鸣，也听见自己腕骨里那枚旧阵芯正在倒数。",
      nonce_sentence,
      "他没有立刻逃跑，而是把欠费记录折进袖中，反手扣住最后一张护身符，朝最黑的楼梯口走去。"
    ]
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  # VS-00F CP1（AU-13）：真实模型带「现有角色」roster 上下文时会让角色出场（M2 达标
  # 跑实证）；确定性正文复刻该行为——取 roster 首个角色名织入首句，令写后摘要人物栏
  # 与弧光账提炼有真实姓名可命中。无 roster 时为空（不虚构角色）。
  # D1/D2 词表扩后正文不得含叙事层元词（「主角/反派/配角」），否则所有 prose 采纳场景
  # 会被质量门禁切到质量复核分支；此处原「向主角确认了暗号」即 CP1 组合遗漏，改为具名/
  # 中性表述（与 opening_body 里「主角停在巷口」→「他停在巷口」的修法同源）。
  defp roster_presence_sentence(context) do
    case Regex.run(~r/## 现有角色[^\n]*\n- ([^（：\n]+)/u, to_string(context)) do
      [_, name] ->
        trimmed = String.trim(name)
        if trimmed == "", do: "", else: "#{trimmed}先一步候在巷口，压低声音与来人对了暗号。"

      _ ->
        ""
    end
  end

  # 续写正文：单段约 500 有效字，2 轮续写叠加初稿（约 168）即可越过 P1 单章 1000 字门槛。
  # 各句互不相同（不靠重复段落注水）；fingerprint 让相邻续写不字节相同。
  defp continuation_body(brief, context) do
    fingerprint = [brief, context] |> Enum.join("|") |> :erlang.phash2() |> Integer.to_string(36)
    nonce_text = context |> random_identifier_tokens() |> Enum.take(2) |> Enum.join("、")

    nonce_line =
      if nonce_text == "",
        do: "矿道深处的旧阵芯仍在倒数，他听得见自己的心跳与符纸燃烧的细响交叠在一起。",
        else: "档案暗码 #{nonce_text} 在视野边缘明灭，像替这条矿道标好了退路与陷阱。"

    [
      "林澈把欠费记录折进袖口，借着护身符的微光辨认岔路，脚下碎石被踩出一连串闷响。",
      "矿道越往里越窄，潮湿的灵气贴着石壁缓缓流动，凝成一层会呼吸的薄霜。",
      "他想起母亲临走前的叮嘱，把翻涌的恐惧压回胸腔，逼自己一步一步丈量这片黑暗。",
      nonce_line,
      "前方传来金属摩擦的声响，像有什么东西在缓慢苏醒，又像巡检傀儡在重新校准刃口。",
      "他屏住呼吸贴着石壁挪动，指尖触到一道被人为凿开的暗槽，里面嵌着半枚冷却的阵钉。",
      "阵钉残留的纹路与他腕骨里的旧阵芯隐隐共鸣，刺痛顺着血管一路爬上后颈。",
      "他咬牙拔出阵钉，黑暗骤然裂开一线幽蓝，照亮墙上密密麻麻、尚未结清的灵气欠条。",
      "那一刻他才真正明白，这座矿区埋着的从来不是矿石，而是无数被账单困住的活人。",
      "身后的脚步声不紧不慢地逼近，他没有回头，只把阵钉攥得更紧，朝幽蓝走得更深。",
      "通道尽头是一扇半塌的阵门，门缝漏出的光像水一样在地面铺开，又被黑暗一点点吞回。",
      "他蹲下身，用阵钉在门槛上刻下一个只有自己看得懂的记号，给将来的退路留一道凭证。",
      "远处的低鸣忽然停了，整条矿道陷入令人牙酸的寂静，连灵气流动的声音都听得清楚。",
      "林澈知道，这种安静往往意味着对方已经发现了他，正等着他先露出破绽。",
      "他缓缓吐出一口浊气，把最后一张护身符贴在心口，做好了随时把命押上去的准备。",
      "黑暗里那串编号 #{fingerprint} 又一次在他脑海里亮起，提醒他记住走过的每一个拐角。"
    ]
    |> Enum.join("\n")
  end

  defp creative_subject(brief) do
    case Regex.run(~r/第\d+章[：:]\s*([^：:\n。]+?)(?:：|正文草稿|$)/u, brief) do
      [_, subject] ->
        String.trim(subject)

      _ ->
        "这座赛博修仙城市"
    end
  end

  defp creative_rationale(prompt, brief) do
    cond do
      character_seed_prompt?(prompt) ->
        "基于当前作品背景、设定与现有角色入口生成角色主档案草稿，未写入作品事实。"

      world_setting_prompt?(prompt) ->
        "基于当前作品背景生成可采纳的档案设定草稿，未写入作品事实。"

      String.contains?(brief, "正文草稿") ->
        "根据作者指定章节生成待确认正文片段，未写入作品事实。"

      true ->
        "根据本次作者输入生成待确认创作素材，未写入作品事实。"
    end
  end

  defp random_identifier_tokens(text) do
    ~r/\b(?=[A-Za-z0-9]*\d)(?=[A-Za-z0-9]*[A-Za-z])[A-Za-z0-9]{6,}\b/u
    |> Regex.scan(text)
    |> Enum.map(fn [token] -> token end)
    |> Enum.uniq()
  end

  defp prompt_text(prompt), do: TestProviderPrompt.text(prompt)
end

defmodule NovelApplication.VS00ECP2ProseQualityTest do
  @moduledoc """
  VS-00E CP2：正文生成后独立质量评估，findings + 策略进入 TurnResult，不改 artifact。
  """
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TurnExecutionService
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan

  @work "work-vs00e-cp2"
  # 行结构过度均匀的坏正文（形式分析召回后，由独立 evaluator 确认为机械重复）
  @bad_prose "他走进房间，看了看四周，坐了下来。他拿起书本，翻了翻几页，放了下来。他望向窗外，看了看天色，叹了口气。他端起茶杯，喝了一小口，搁了回去。"

  test "bad prose produces quality_review with findings; artifact body unchanged (finding not a story fact)" do
    {turn_result, _prompt} = run()

    review = turn_result.quality_review
    assert is_map(review)
    assert review.review_status == "completed"
    assert review.policy_action == "proceed_with_warning"
    assert review.status == "warnings"
    assert review.findings != []

    # B13b §4.1 #11：TurnResult additive 写作坐标字段存在（volume_ref 由上下文卷解析）。
    assert %{authoring_mode: "first_draft", volume_ref: nil} = turn_result.writing_coordinate

    refs = Enum.map(review.findings, & &1["validator"])
    assert "validator.sentence_rhythm_uniformity" in refs
    [finding] = review.findings
    assert finding["evidence_spans"] != []
    assert finding["reasoning"] != ""
    assert finding["impact_scope"] == "local"
    assert finding["revision_scope"] == "local"

    # finding 不是作品事实：待采纳产物正文仍是模型原文，未被质量评估改写
    pending = hd(turn_result.adoption_state.pending)
    body = pending.payload.items |> hd() |> Map.get(:body)
    assert body == @bad_prose
  end

  test "semantic evaluator findings merge into quality_review (writer/evaluator separated)" do
    semantic = fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-cp2-evaluator",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
             "findings" => [
               quality_finding(),
               %{
                 "quality_finding_id" => "qf_cp2_character_agency",
                 "quality_gate_ref" => "quality_gate.character_logic",
                 "validator_ref" => "validator.character_agency",
                 "severity" => "warn",
                 "action" => "adoption_review",
                 "summary" => "主角缺乏目标",
                 "reasoning" => "正文没有呈现主角的主动选择。",
                 "confidence" => 0.82,
                 "impact_scope" => "paragraph",
                 "revision_scope" => "paragraph",
                 "evidence_spans" => [
                   %{
                     "text" => "他望向窗外，看了看天色，叹了口气。",
                     "sentence_start" => 3,
                     "sentence_end" => 3
                   }
                 ]
               }
             ]
           })
       }}
    end

    {turn_result, _} = run(semantic)
    review = turn_result.quality_review
    assert review.review_status == "completed"
    assert review.policy_action == "adoption_review"
    refs = Enum.map(review.findings, & &1["validator"])
    assert "validator.character_agency" in refs
    assert "validator.sentence_rhythm_uniformity" in refs
    assert turn_result.trace_summary.writer_provider_call_ref == "pc-cp2-writer"
    assert turn_result.trace_summary.evaluator_provider_call_ref == "pc-cp2-evaluator"
    assert turn_result.trace_summary.provider_call_budget.writer == 2
    assert turn_result.trace_summary.provider_call_budget.evaluator == 2
    assert turn_result.trace_summary.execution_counts.provider_calls == 2
  end

  test "evaluator failure → quality_review unavailable, never faked pass" do
    failing = fn _prompt -> {:error, :timeout} end
    {turn_result, _} = run(failing)
    review = turn_result.quality_review
    assert review.review_status == "unavailable"
    assert review.policy_action == "quality_review_unavailable"
    assert review.status == "unavailable"
  end

  @tag :s4_k09
  test "required prose review with no evaluator preserves the original draft but is unavailable" do
    {result, _} = run(:missing)
    assert result.quality_review.review_status == "unavailable"
    assert result.quality_review.status == "unavailable"
    assert result.trace_summary.quality_review_status == "unavailable"
    assert result.trace_summary.quality_review_failure_reason == "evaluator_dependency_missing"
    refute Map.has_key?(result.trace_summary, :evaluator_provider_call_ref)
    assert result.trace_summary.execution_counts.provider_calls == 1
    assert [pending] = result.adoption_state.pending
    assert [%{body: @bad_prose}] = pending.payload.items

    assert Enum.any?(
             result.available_actions,
             &(&1.action_type == "accept" and &1.target_ref == pending.artifact_id)
           )

    refute result.truthfulness.production_write_performed
  end

  @tag :s4_k09
  test "not admitted review does not invent provider consumption or a completed review" do
    {result, _} = run(fn _ -> {:error, %{type: :provider_execution_not_admitted}} end)
    assert result.quality_review.status == "unavailable"
    assert result.trace_summary.quality_review_failure_reason == "evaluator_not_admitted"
    assert result.trace_summary.execution_counts.provider_calls == 1
    refute Map.has_key?(result.trace_summary, :evaluator_provider_call_ref)
    assert [pending] = result.adoption_state.pending
    assert result.trace_summary.quality_review_source.artifact_ref == pending.artifact_id

    assert result.trace_summary.quality_review_source.prose_sha256 ==
             :crypto.hash(:sha256, @bad_prose) |> Base.encode16(case: :lower)
  end

  @tag :s4_k09
  test "writer identity cannot stand in for independent evaluator completion" do
    {result, _} =
      run(fn _ ->
        {:ok,
         %{
           provider_call_ref: "pc-cp2-writer",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
               "findings" => []
             })
         }}
      end)

    assert result.quality_review.status == "unavailable"
    assert result.trace_summary.quality_review_failure_reason == "evaluator_evidence_mismatch"
    assert result.trace_summary.execution_counts.provider_calls == 2
    refute Map.has_key?(result.trace_summary, :evaluator_provider_call_ref)
  end

  defp run(quality_result_fn \\ nil) do
    quality_result_fn = quality_result_fn || quality_complete()

    complete = fn _prompt ->
      {:ok,
       %{
         provider_call_id: "pc-cp2-writer",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
             items: [%{item_id: "cp2-item", title: "第01章", body: @bad_prose, rationale: nil}],
             self_report: %{
               assumptions: [],
               intended_reader_effect: nil,
               used_context_refs: [],
               risk_flags: []
             }
           })
       }}
    end

    {turn_result, _trace, _transcript} =
      TurnExecutionService.execute(%{
        frame: frame(),
        plan: plan(),
        context: context(),
        author_input: %{text: "写第一章正文首稿"},
        provider_execution: %Execution{result_fn: complete},
        quality_provider_execution:
          if(quality_result_fn == :missing,
            do: nil,
            else: %Execution{result_fn: quality_result_fn}
          )
      })

    {turn_result, nil}
  end

  defp quality_complete do
    fn _prompt ->
      {:ok,
       %{
         provider_call_ref: "pc-cp2-evaluator",
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
             "findings" => [quality_finding()]
           })
       }}
    end
  end

  defp quality_finding do
    %{
      "quality_finding_id" => "qf_cp2_uniform",
      "quality_gate_ref" => "quality_gate.style_fit",
      "validator_ref" => "validator.sentence_rhythm_uniformity",
      "severity" => "warn",
      "action" => "warn",
      "summary" => "连续动作句式机械重复",
      "reasoning" => "相同句首与标点骨架没有形成强度、意义或后果递进。",
      "confidence" => 0.88,
      "impact_scope" => "local",
      "revision_scope" => "local",
      "evidence_spans" => [
        %{
          "text" => @bad_prose,
          "sentence_start" => 1,
          "sentence_end" => 4
        }
      ],
      "suggested_revision" => %{"instruction" => "只修改第 1–4 句的句式结构。"}
    }
  end

  defp context do
    %DialogueContext{
      work_id: @work,
      current_chapters: ["第01章：开端"],
      structured_chapters: [
        %{
          id: "11111111-1111-4111-8111-000000000001",
          title: "第01章：开端",
          seq: 1,
          summary: "主角登场。",
          has_prose: false
        }
      ],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }
  end

  defp frame do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-cp2",
      turn_id: "turn-cp2",
      workspace_id: @work,
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{},
      dialogue_goal: %{summary: "写作"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "写第一章正文首稿"},
      evidence_summary: %{},
      uncertainty: []
    }
  end

  defp plan do
    %MicroPlan{
      plan_id: "plan-cp2",
      turn_id: "turn-cp2",
      frame_ref: "frame-cp2",
      plan_goal: %{summary: "写作"},
      risk_hint: :low,
      proposed_actions: [
        %{
          action_id: "act-cp2",
          action_type: :capability_invocation,
          summary: "正文",
          target_ref: "prose_writing",
          write_intent: :tentative,
          risk_hint: :low,
          authoring_intent: nil,
          requested_chapter_raw: nil,
          target_chapter: "第01章：开端"
        }
      ]
    }
  end
end

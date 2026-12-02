defmodule NovelApplication.VS00ECP3ProseRevisionTest do
  @moduledoc """
  VS-00E CP3：按质量发现重写（revise_from_findings）。

  覆盖：本轮有发现 + 待采纳正文 → 暴露 revise_from_findings 动作；动作经 DialogueGateway
  产出一个新的 tentative 修订草稿（原草稿保留、不自动采纳、不自我递归评估）；修订请求保留
  原生 Scope 材料与角色规则；反“凭空发明动作”。
  """
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelApplication.DialogueGateway
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TurnExecutionService
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.AuthorActionInput
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan

  @work "work-vs00e-cp3"
  @bad_prose "他走进房间，看了看四周，坐了下来。他拿起书本，翻了翻几页，放了下来。他望向窗外，看了看天色，叹了口气。他端起茶杯，喝了一小口，搁了回去。"

  @tag :s4_k09_selection
  test "quality action accepts only exact offered finding IDs with a real reviewed target" do
    source = run_prose_turn()
    [finding] = source.quality_review.findings
    a = finding["quality_finding_id"]
    b = "qf_other_same_validator"
    second = Map.merge(finding, %{"quality_finding_id" => b, "revision_scope" => "chapter"})
    source = put_in(source.quality_review.findings, [finding, second])
    action = revise_action(source)

    input = %AuthorActionInput{
      input_id: "k09-selection",
      source_turn_ref: source.turn_id,
      action_id: action.action_id,
      action_type: action.action_type,
      target_ref: action.target_ref,
      idempotency_key: action.idempotency_key
    }

    select = fn refs -> %{input | payload: %{"quality_finding_refs" => refs}} end
    alias NovelApplication.ActionValidator
    assert :ok = ActionValidator.validate(select.([a]), source)

    assert {:ok, %{findings: [^finding]}} =
             ActionValidator.select_quality_findings(select.([a]), source)

    assert {:ok, %{findings: [^finding]}} = ActionValidator.select_quality_findings(input, source)

    for refs <- [[], [b], ["missing"], [a, "missing"], [a, a], [finding["validator"]], [nil], a] do
      assert {:error, _} = ActionValidator.validate(select.(refs), source)
      assert {:error, _} = ActionValidator.select_quality_findings(select.(refs), source)
    end

    duplicate = put_in(source.quality_review.findings, [finding, finding])
    assert {:error, _} = ActionValidator.validate(select.([a]), duplicate)
  end

  @tag :s4_k09_selection
  test "a finding cannot authorize revision of changed bytes, another source or a resolved target" do
    source = run_prose_turn()
    action = revise_action(source)
    [pending] = source.adoption_state.pending

    input = %AuthorActionInput{
      input_id: "k09-source",
      source_turn_ref: source.turn_id,
      action_id: action.action_id,
      action_type: action.action_type,
      target_ref: action.target_ref,
      idempotency_key: action.idempotency_key,
      payload: %{"quality_finding_refs" => action.quality_finding_refs}
    }

    alias NovelApplication.ActionValidator
    assert :ok = ActionValidator.validate(input, source)
    assert {:ok, _} = ActionValidator.select_quality_findings(input, source)

    variants = [
      put_in(source.adoption_state.pending, [
        put_in(pending.payload.items, [%{hd(pending.payload.items) | body: @bad_prose <> "。"}])
      ]),
      put_in(source.adoption_state.pending, [%{pending | source_tool_result_ref: "tr-different"}]),
      put_in(source.adoption_state.pending, [%{pending | target_chapter_ref: "chapter:different"}]),
      put_in(source.adoption_state.pending, [%{pending | adoption_status: "ACCEPTED"}]),
      put_in(source.adoption_state.pending, [pending, pending]),
      update_in(source.trace_summary, &Map.delete(&1, :quality_review_source)),
      put_in(source.trace_summary.quality_review_source.artifact_ref, "as-different"),
      update_in(source.quality_review.findings, fn [finding] ->
        [
          Map.put(finding, "evidence_spans", [
            %{"text" => "虚构证据", "sentence_start" => 1, "sentence_end" => 1}
          ])
        ]
      end)
    ]

    for invalid <- variants do
      assert {:error, _} = ActionValidator.validate(input, invalid)
      assert {:error, _} = ActionValidator.select_quality_findings(input, invalid)
    end
  end

  test "quality revision binds selected evidence to the current candidate, not just its historical card" do
    source = run_prose_turn()
    action = revise_action(source)
    [historical] = source.adoption_state.pending
    [finding] = source.quality_review.findings

    input = %AuthorActionInput{
      input_id: "current-quality-source",
      source_turn_ref: source.turn_id,
      action_id: action.action_id,
      action_type: action.action_type,
      target_ref: action.target_ref,
      idempotency_key: action.idempotency_key,
      payload: %{"quality_finding_refs" => [finding["quality_finding_id"]]}
    }

    current =
      Map.merge(historical, %{
        source_session_id: "session-current",
        source_turn_ref: source.turn_id
      })

    alias NovelApplication.ActionValidator

    assert {:ok, selection} =
             ActionValidator.select_current_quality_findings(
               input,
               source,
               [current],
               "session-current"
             )

    assert selection.entry == current
    assert selection.body == @bad_prose
    assert selection.findings == [finding]

    for invalid <- [
          [],
          [current, current],
          [Map.put(current, :source_session_id, "other-session")],
          [Map.put(current, :source_turn_ref, "other-turn")],
          [Map.put(current, :adoption_status, "DISCARDED")],
          [Map.put(current, :source_tool_result_ref, "tr-other")],
          [Map.put(current, :target_chapter_ref, "chapter:other")],
          [
            update_in(current.payload.items, fn [item] ->
              [Map.put(item, :body, @bad_prose <> "。")]
            end)
          ],
          [put_in(current.payload[:revision_target_status], "stale")],
          [put_in(current.payload[:supersedes_ref], "as-other")],
          [Map.put(current, :artifact_type, "world_rule")]
        ] do
      assert {:error, :quality_revision_target_not_current} =
               ActionValidator.select_current_quality_findings(
                 input,
                 source,
                 invalid,
                 "session-current"
               )
    end

    assert {:error, _} =
             ActionValidator.select_current_quality_findings(
               %{input | payload: %{"quality_finding_refs" => ["not-offered"]}},
               source,
               [current],
               "session-current"
             )
  end

  test "finding-bearing prose turn exposes a revise_from_findings action targeting the prose draft" do
    turn_result = run_prose_turn()

    assert turn_result.quality_review.findings != []
    [pending] = turn_result.adoption_state.pending

    revise = revise_action(turn_result)
    assert revise.action_type == "revise_from_findings"
    assert revise.target_ref == pending.artifact_id
    assert revise.action_id == "revise_from_findings:#{pending.artifact_id}"
    assert revise.enabled == true
    # 携带本轮发现引用，供前端/服务知道要处理哪些问题
    assert "qf_cp3_uniform" in revise.quality_finding_refs
  end

  test "quality revision has no synchronous model execution bypass" do
    source = run_prose_turn()
    action = revise_action(source)

    input = %AuthorActionInput{
      input_id: "retired-sync",
      source_turn_ref: source.turn_id,
      action_id: action.action_id,
      action_type: action.action_type,
      target_ref: action.target_ref,
      idempotency_key: action.idempotency_key,
      payload: %{"quality_finding_refs" => action.quality_finding_refs}
    }

    assert {:error, :retired_synchronous_revision} =
             DialogueGateway.handle_action(input, source, %Execution{
               result_fn: fn _ -> flunk("must use committed author action") end
             })
  end

  defp revise_action(turn_result) do
    Enum.find(turn_result.available_actions, &(&1.action_type == "revise_from_findings"))
  end

  defp run_prose_turn do
    complete = fn _prompt ->
      {:ok,
       %{
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
             items: [%{item_id: "cp3-item", title: "第01章", body: @bad_prose, rationale: nil}],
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
        quality_provider_execution: quality_complete()
      })

    turn_result
  end

  defp quality_complete do
    %Execution{
      result_fn: fn _prompt ->
        {:ok,
         %{
           provider_call_ref: "pc-cp3-source-evaluator",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
               "findings" => [
                 %{
                   "quality_finding_id" => "qf_cp3_uniform",
                   "quality_gate_ref" => "quality_gate.style_fit",
                   "validator_ref" => "validator.sentence_rhythm_uniformity",
                   "severity" => "warn",
                   "action" => "warn",
                   "summary" => "连续动作句式机械重复",
                   "reasoning" => "相同骨架没有形成强度或后果递进。",
                   "confidence" => 0.88,
                   "impact_scope" => "local",
                   "revision_scope" => "local",
                   "evidence_spans" => [
                     %{
                       "text" => @bad_prose
                     }
                   ],
                   "suggested_revision" => %{"instruction" => "只改第 1–4 句。"}
                 }
               ]
             })
         }}
      end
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
      frame_id: "frame-cp3",
      turn_id: "turn-cp3",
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
      plan_id: "plan-cp3",
      turn_id: "turn-cp3",
      frame_ref: "frame-cp3",
      plan_goal: %{summary: "写作"},
      risk_hint: :low,
      proposed_actions: [
        %{
          action_id: "act-cp3",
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

defmodule NovelApplication.GateOrderClosureTest do
  @moduledoc """
  Execution Gate Order（5 道真实运行门禁）与 Orchestrator/DecisionTrace 集成测试：
  覆盖行为兼容、运行工具授权与高风险确认、预算余量、能力可用性、延迟材料准备与确认 re-gate。
  """

  use ExUnit.Case, async: true

  alias NovelApplication.ExecutionOrchestrator
  alias NovelApplication.GateOrder
  alias NovelApplication.TraceWriter
  alias NovelDomain.ConfirmationBinding
  alias NovelDomain.DialogueFrame
  alias NovelDomain.GateResult
  alias NovelDomain.MicroPlan

  defp build_frame(attrs \\ []) do
    struct!(
      DialogueFrame,
      Keyword.merge(
        [
          schema_version: "3.0-draft",
          frame_id: "f-gate",
          turn_id: "t-gate",
          workspace_id: "ws-gate",
          primary: true,
          frame_type: :execution_candidate,
          source_refs: %{author_input_ref: "a-gate", dialogue_context_ref: nil},
          dialogue_goal: %{summary: "测试门禁"},
          tool_need: %{needs_tool: true, reason_code: :tool_needed},
          execution_readiness: :ready,
          author_visible_draft: %{message: "执行下一步"},
          uncertainty: []
        ],
        attrs
      )
    )
  end

  defp build_action(attrs \\ []) do
    Map.merge(
      %{
        action_id: "act-1",
        action_type: :capability_invocation,
        summary: "执行一步",
        target_ref: "prose_writing",
        write_intent: :tentative,
        risk_hint: :low
      },
      Map.new(attrs)
    )
  end

  defp build_plan(attrs \\ []) do
    defaults = [
      plan_id: "p-gate",
      turn_id: "t-gate",
      frame_ref: "f-gate",
      plan_goal: %{summary: "测试计划"},
      risk_hint: :low,
      proposed_actions: [build_action()],
      required_capabilities: ["prose_writing"],
      fallback_strategy: %{downgrade_message: "先聊聊方向"}
    ]

    struct!(MicroPlan, Keyword.merge(defaults, attrs))
  end

  defp open_behavior do
    %NovelDomain.BehaviorState{
      behavior_id: "bh-1",
      behavior_type: :confirmation,
      lifecycle_status: :awaiting_author,
      opened_at_turn_ref: "t-old",
      opened_by_decision_ref: "d-old",
      frame_ref: "f-old",
      required_next_action: "confirm_before_execute",
      target_ref: "prose_writing"
    }
  end

  describe "gate order contract" do
    test "exposes 5 runtime gates in order" do
      assert GateOrder.gate_order_version() == "runtime-5-gates"

      assert GateOrder.gate_names() == [
               :behavior_compatibility,
               :authority,
               :budget,
               :toolbox_availability,
               :missing_policy
             ]

      assert Enum.map(GateOrder.gate_specs(), & &1.order) == [1, 2, 3, 4, 5]
    end

    test "passing plan produces one ordered GateResult per gate and JSON-safe lineage" do
      assert {:pass, results} = GateOrder.evaluate(build_plan())
      assert Enum.map(results, & &1.gate) == GateOrder.gate_names()
      assert Enum.map(results, & &1.order) == [1, 2, 3, 4, 5]
      assert Enum.all?(results, &(&1.outcome in [:pass, :pass_with_note]))

      lineage = GateResult.lineage(results)
      assert {:ok, json} = Jason.encode(lineage)
      assert json =~ "behavior_compatibility"
      assert json =~ "missing_policy"
    end
  end

  describe "gate 1 behavior compatibility" do
    test "blocks a new action scope while an author-blocking behavior is open" do
      context = %{behavior_snapshot: {:ok, open_behavior()}}

      assert {:block, :behavior_compatibility, reason, _} =
               GateOrder.evaluate(build_plan(), nil, context)

      assert reason =~ "open author-blocking behavior"
    end

    test "uses the explicitly closed snapshot instead of an older confirmation" do
      context = %{behavior_snapshot: {:ok, nil}}
      assert {:pass, results} = GateOrder.evaluate(build_plan(), nil, context)
      behavior = Enum.find(results, &(&1.gate == :behavior_compatibility))
      assert behavior.outcome == :pass
    end

    test "only a confirmation bound to the active behavior satisfies the behavior gate" do
      context = %{behavior_snapshot: {:ok, open_behavior()}}

      {:ok, binding} =
        ConfirmationBinding.build(%{
          behavior_ref: "bh-1",
          target_ref: "prose_writing",
          author_input_ref: "in-1",
          answer_type: :confirm,
          idempotency_key: "ik-bh-1",
          rebased_state_snapshot_ref: "state_snapshot:bh-1",
          gate_result_refs: ["gate_result:bh-1"],
          trace_ref: "decision_trace:bh-1"
        })

      assert {:pass, results} = GateOrder.evaluate(build_plan(), binding, context)
      behavior = Enum.find(results, &(&1.gate == :behavior_compatibility))
      assert behavior.notes == ["behavior_resolved_by_confirmation_binding"]

      assert {:block, :behavior_compatibility, _, _} =
               GateOrder.evaluate(build_plan(), %{binding | behavior_ref: "other"}, context)
    end
  end

  describe "gate 3 budget" do
    test "provider exhaustion is not authority to block a tool-only action" do
      plan =
        build_plan(
          proposed_actions: [build_action(target_ref: "character_roster", write_intent: :none)],
          required_capabilities: ["character_roster"]
        )

      context = %{budget: %{remaining: %{steps: 1, tool_calls: 1, provider_calls: 0}}}

      assert {:pass, results} = GateOrder.evaluate(plan, nil, context)
      assert Enum.find(results, &(&1.gate == :budget)).outcome == :pass_with_note
    end

    test "tool exhaustion does not block a non-tool action" do
      context = %{budget: %{remaining: %{tool_calls: 0, provider_calls: 0}}}

      assert {:pass, results} =
               GateOrder.evaluate(
                 build_plan(
                   proposed_actions: [
                     build_action(
                       action_type: :clarification_request,
                       target_ref: nil,
                       write_intent: :none
                     )
                   ],
                   required_capabilities: []
                 ),
                 nil,
                 context
               )

      assert Enum.find(results, &(&1.gate == :budget)).outcome == :pass_with_note
    end

    test "blocks when tool call budget is exhausted for a tool action" do
      context = %{budget: %{remaining: %{tool_calls: 0, provider_calls: 3}}}

      assert {:block, :budget, reason, _} = GateOrder.evaluate(build_plan(), nil, context)
      assert reason =~ "tool budget is exhausted"
    end

    test "passes with real remaining run budget" do
      context = %{budget: %{remaining: %{tool_calls: 2, provider_calls: 3}}}

      assert {:pass, results} = GateOrder.evaluate(build_plan(), nil, context)
      budget = Enum.find(results, &(&1.gate == :budget))
      assert budget.outcome == :pass_with_note
      assert budget.notes == ["run_budget_remaining"]
    end
  end

  describe "gate 4 toolbox availability" do
    test "blocks unknown or non-dispatchable capability" do
      plan = build_plan(proposed_actions: [build_action(target_ref: "not_a_registered_tool")])
      assert {:block, :toolbox_availability, reason, _} = GateOrder.evaluate(plan)
      assert reason =~ "not registered"

      context = %{capability_resolver: fn name -> name == "always_available" end}
      disabled = build_plan(proposed_actions: [build_action(target_ref: "disabled_tool")])
      assert {:block, :toolbox_availability, _, _} = GateOrder.evaluate(disabled, nil, context)
    end

    test "passes registered dispatchable capabilities and non-tool actions" do
      assert {:pass, results} = GateOrder.evaluate(build_plan())
      assert Enum.find(results, &(&1.gate == :toolbox_availability)).outcome == :pass

      non_tool =
        build_plan(
          proposed_actions: [build_action(action_type: :clarification_request, target_ref: nil)]
        )

      assert {:pass, non_tool_results} = GateOrder.evaluate(non_tool)
      assert Enum.find(non_tool_results, &(&1.gate == :toolbox_availability)).outcome == :pass
    end
  end

  describe "gate 5 missing material preparation" do
    test "a denied action never prepares materials" do
      context = %{
        run_allowed_tools: [],
        prepare_execution: fn -> flunk("denied action must not prepare execution") end
      }

      assert {{:block, :authority, _, _}, facts} =
               GateOrder.evaluate_with_context(build_plan(), nil, context)

      refute Map.has_key?(facts, :prepared_execution)
    end

    test "a blocking material result cannot pass merely because its reason list is empty" do
      missing = %NovelDomain.MissingPolicyResult{severity: :block, missing: []}

      assert {:block, :missing_policy, _, results} =
               GateOrder.evaluate(build_plan(), nil, %{missing_policy: missing})

      assert %GateResult{gate: :missing_policy, outcome: :soft_block} = List.last(results)
    end

    test "actual material gap blocks at gate 5 and retains the single prepared value" do
      missing = NovelDomain.MissingPolicyResult.prior_prose_missing(:unavailable, "chapter:c")
      prepared = %{missing: missing, input: %{marker: make_ref()}}

      context = %{
        run_allowed_tools: ["prose_writing"],
        prepare_execution: fn ->
          send(self(), :material_prepared)
          prepared
        end
      }

      assert {{:block, :missing_policy, _, results}, facts} =
               GateOrder.evaluate_with_context(build_plan(), nil, context)

      assert facts.prepared_execution == prepared

      assert %GateResult{
               gate: :missing_policy,
               order: 5,
               outcome: :soft_block,
               reason_code: "prior_prose_unavailable"
             } = List.last(results)

      assert length(results) == 5
      assert_received :material_prepared
      refute_received :material_prepared
    end

    test "material success proceeds with the same prepared value" do
      prepared = %{missing: NovelDomain.MissingPolicyResult.ok(), input: %{marker: make_ref()}}
      context = %{prepare_execution: fn -> prepared end}

      assert {{:pass, results}, facts} =
               GateOrder.evaluate_with_context(build_plan(), nil, context)

      assert facts.prepared_execution == prepared
      assert %GateResult{gate: :missing_policy, outcome: :pass} = List.last(results)
      assert length(results) == 5
    end
  end

  describe "orchestrator gate lineage and authority" do
    test "allow_tool decision carries gate version and ordered gate results" do
      {decision, _behavior} = ExecutionOrchestrator.decide(build_frame(), build_plan())

      assert decision.decision_type == :allow_tool
      assert decision.gate_order_version == GateOrder.gate_order_version()
      assert Enum.map(decision.gate_results, & &1.gate) == GateOrder.gate_names()
    end

    test "high-risk plan blocks at authority and opens confirmation behavior" do
      plan = build_plan(risk_hint: :high, proposed_actions: [build_action(risk_hint: :high)])
      {decision, behavior} = ExecutionOrchestrator.decide(build_frame(), plan)

      assert decision.decision_type == :require_confirmation
      assert decision.first_blocking_gate == "authority"
      assert behavior.behavior_id
      authority = Enum.find(decision.gate_results, &(&1.gate == :authority))
      assert authority.outcome == :soft_block
      assert authority.reason_code == "high_risk_requires_author_confirmation"
    end

    test "confirmation re-gate resolves risk but cannot bypass run tool authority" do
      frame = build_frame()
      plan = build_plan(risk_hint: :high, proposed_actions: [build_action(risk_hint: :high)])

      {:ok, binding} =
        ConfirmationBinding.build(%{
          behavior_ref: "bh-1",
          target_ref: "prose_writing",
          author_input_ref: "in-1",
          answer_type: :confirm,
          idempotency_key: "ik-gate",
          rebased_state_snapshot_ref: "state_snapshot:work-1:turn-1:plan-1",
          gate_result_refs: ["gate_result:turn-1:plan-1:confirm"],
          trace_ref: "decision_trace:turn-1"
        })

      {decision, _behavior} =
        ExecutionOrchestrator.decide(frame, plan, confirmation_binding: binding)

      assert decision.decision_type == :allow_tool
      authority = Enum.find(decision.gate_results, &(&1.gate == :authority))
      assert authority.outcome == :pass_with_note

      restricted = %NovelDomain.AgentRun{authority_scope: %{allowed_tools: ["world_building"]}}

      {denied, nil} =
        ExecutionOrchestrator.decide(frame, plan,
          confirmation_binding: binding,
          gate_context: ExecutionOrchestrator.gate_context_for_run(restricted)
        )

      assert denied.decision_type == :reject
      assert denied.first_blocking_gate == "authority"
      assert denied.approved_actions == []
    end

    test "registered business tool outside current run is rejected before budget and toolbox" do
      run = %NovelDomain.AgentRun{
        run_id: "run-gate",
        authority_scope: %{production_write: false, allowed_tools: ["prose_writing"]},
        profile_ref: "judgment_loop_v1",
        budget: %{max_tool_calls: 0}
      }

      plan =
        build_plan(
          proposed_actions: [build_action(target_ref: "world_building")],
          required_capabilities: ["world_building"]
        )

      {decision, behavior} =
        ExecutionOrchestrator.decide(build_frame(), plan,
          gate_context: ExecutionOrchestrator.gate_context_for_run(run)
        )

      assert decision.decision_type == :reject
      assert behavior == nil
      assert decision.first_blocking_gate == "authority"
      assert decision.approved_actions == []

      assert %GateResult{
               gate: :authority,
               outcome: :hard_block,
               reason_code: "run_tool_not_allowed"
             } = List.last(decision.gate_results)
    end

    test "absent or empty run grants deny; non-tool actions downgrade with nil first_blocking_gate" do
      plan = build_plan()

      for scope <- [%{}, %{allowed_tools: []}, %{"allowed_tools" => []}] do
        run = %NovelDomain.AgentRun{authority_scope: scope}

        {decision, nil} =
          ExecutionOrchestrator.decide(build_frame(), plan,
            gate_context: ExecutionOrchestrator.gate_context_for_run(run)
          )

        assert decision.decision_type == :reject
        assert decision.first_blocking_gate == "authority"
      end

      non_tool =
        build_plan(
          proposed_actions: [
            build_action(action_id: "a1", action_type: :clarification_request, target_ref: nil)
          ]
        )

      {downgraded, nil} = ExecutionOrchestrator.decide(build_frame(), non_tool)
      assert downgraded.decision_type == :downgrade_to_dialogue
      assert downgraded.first_blocking_gate == nil
      assert "no_dispatchable_action" in downgraded.reason_codes
      assert length(downgraded.gate_results) == 5
    end
  end

  describe "DecisionTrace records gate lineage" do
    test "trace with tool and blocked decision both carry gate version and lineage" do
      frame = build_frame()
      plan = build_plan()
      {decision, _} = ExecutionOrchestrator.decide(frame, plan)

      req = %NovelCommon.Contracts.ToolRequest{
        tool_request_id: "req-gate",
        turn_id: frame.turn_id,
        frame_ref: frame.frame_id,
        decision_ref: decision.decision_id,
        tool_name: "prose_writing",
        tool_version: "1.0.0"
      }

      result = %NovelCommon.Contracts.ToolResult{
        tool_result_id: "res-gate",
        tool_request_ref: "req-gate",
        tool_name: "prose_writing",
        status: :succeeded,
        output: %{},
        errors: []
      }

      {trace, summary} =
        TraceWriter.record_with_tool(
          frame,
          plan,
          decision,
          req,
          result,
          %{turn_id: frame.turn_id, execution_counts: %{tool_calls: 1, provider_calls: 1}},
          nil
        )

      assert trace.gate_order_version == GateOrder.gate_order_version()
      assert length(trace.gate_result_refs) == 5
      assert summary.gate_order_version == GateOrder.gate_order_version()
      assert length(summary.gate_results) == 5

      high_plan = build_plan(risk_hint: :high, proposed_actions: [build_action(risk_hint: :high)])
      {blocked, _} = ExecutionOrchestrator.decide(frame, high_plan)

      {blocked_trace, blocked_summary} =
        TraceWriter.record_with_decision(
          frame,
          high_plan,
          blocked,
          %{turn_id: frame.turn_id},
          nil
        )

      # 阻断发生在第 2 门 authority：lineage 只记录前 2 门，不伪造后续门。
      assert length(blocked_trace.gate_result_refs) == 2

      assert Enum.map(blocked_trace.gate_result_refs, & &1[:gate]) == [
               "behavior_compatibility",
               "authority"
             ]

      assert blocked_summary.first_blocking_gate == "authority"
    end
  end

  describe "GateResult" do
    test "blocking? and to_map keep audit facts and drop nil fields" do
      result =
        GateResult.block(:authority, 2, :soft_block, "high_risk", "需确认", author_visible: true)

      assert GateResult.blocking?(result)
      refute GateResult.blocking?(GateResult.pass(:authority, 2))
      refute GateResult.blocking?(GateResult.pass_with_note(:budget, 3, "note"))

      map = GateResult.to_map(result)
      assert map.gate == "authority"
      assert map.outcome == "soft_block"
      assert map.reason_code == "high_risk"
      assert map.author_visible == true
      refute Map.has_key?(map, :__struct__)
    end
  end
end

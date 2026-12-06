defmodule NovelWeb.WorkspaceChannelConfirmationAcceptanceTest do
  @moduledoc """
  持久化 open behavior 在 GateOrder 行为门阻断新动作边界的集成验证。
  """

  use NovelPersistence.DataCase, async: false

  alias NovelApplication.{WorkService, WorkSessionService}
  alias NovelPersistence.{InteractionLifecycle, WorkSessionRepo}

  setup do
    {:ok, work} =
      WorkService.create(%{
        "title" => "Open behavior gate check",
        "genre" => "赛博修仙",
        "core_selling_point" => "持久化 open behavior 在材料准备前阻断新执行"
      })

    {:ok, %{active_session: %{id: session_id}}} = WorkSessionService.resume(work.id)

    %{work: work, session_id: session_id}
  end

  test "a persisted open behavior blocks a new execution before material preparation", ctx do
    behavior_id = "bh-open-gate-check"
    turn_id = "turn-open-gate-check"

    {:ok, _} =
      InteractionLifecycle.call(:result, %{
        workspace_id: ctx.work.id,
        session_id: ctx.session_id,
        run_id: nil,
        turn_result: %{
          turn_id: turn_id,
          status: "needs_confirmation",
          assistant_message: %{text: "需要确认后再写入"},
          behavior_state: %{
            active: %{
              behavior_id: behavior_id,
              behavior_type: "confirmation",
              lifecycle_status: "awaiting_author",
              opened_at_turn_ref: turn_id,
              opened_by_decision_ref: "decision-open",
              frame_ref: "frame-open",
              target_ref: "as-1",
              required_next_action: "confirm_before_execute"
            },
            history: []
          }
        }
      })

    assert {:ok, current} = WorkSessionRepo.latest_behavior_snapshot(ctx.work.id, ctx.session_id)
    assert current.behavior_id == behavior_id

    run = %{
      work_id: ctx.work.id,
      session_id: ctx.session_id,
      authority_scope: %{allowed_tools: ["character_design"]},
      budget: %{max_steps: 1, max_tool_calls: 1, max_provider_calls: 1},
      consumed_budget: %{execution_steps: 0, tool_calls: 0, provider_calls: 0}
    }

    plan = %NovelDomain.MicroPlan{
      plan_id: "mp-open-check",
      turn_id: turn_id,
      frame_ref: "frame-open",
      plan_goal: %{summary: "设计角色"},
      risk_hint: :low,
      proposed_actions: [
        %{
          action_id: "act-1",
          action_type: :capability_invocation,
          summary: "设计角色",
          target_ref: "character_design",
          write_intent: :tentative,
          risk_hint: :low
        }
      ],
      required_capabilities: ["character_design"]
    }

    context =
      run
      |> NovelApplication.ExecutionOrchestrator.gate_context_for_run()
      |> Map.put(:prepare_execution, fn ->
        flunk("open behavior must stop before preparation")
      end)

    assert {:block, :behavior_compatibility, _, results} =
             NovelApplication.GateOrder.evaluate(plan, nil, context)

    assert %NovelDomain.GateResult{
             gate: :behavior_compatibility,
             input_refs: %{behavior_ref: ^behavior_id}
           } = List.last(results)

    # An ordinary later reply must not erase the explicit open snapshot.
    {:ok, _} =
      InteractionLifecycle.call(:result, %{
        workspace_id: ctx.work.id,
        session_id: ctx.session_id,
        run_id: nil,
        turn_result: %{turn_id: turn_id <> ":reply", assistant_message: %{text: "普通回复"}}
      })

    assert {:block, :behavior_compatibility, _, _} =
             NovelApplication.GateOrder.evaluate(plan, nil, context)

    # A new session in the same work cannot inherit the old session's behavior.
    {:ok, other} = WorkSessionService.create(ctx.work.id, %{title: "另一会话"})

    other_context =
      NovelApplication.ExecutionOrchestrator.gate_context_for_run(%{run | session_id: other.id})

    assert {:pass, other_results} = NovelApplication.GateOrder.evaluate(plan, nil, other_context)

    assert %NovelDomain.GateResult{notes: ["no_explicit_behavior_snapshot"]} =
             Enum.find(other_results, &(&1.gate == :behavior_compatibility))
  end
end

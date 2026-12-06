defmodule NovelApplication.ActionRoundtripTest do
  use ExUnit.Case, async: true

  alias NovelApplication.ActionValidator
  alias NovelDomain.AuthorActionInput

  @valid_source %{
    turn_id: "turn-1",
    available_actions: [
      %{
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        # 生产 turn_result 的确认 action 始终带 behavior_ref/target_ref（指向 open
        # confirmation，VS-03 §5），fixture 与之对齐。
        behavior_ref: "bh-1",
        target_ref: "text_analysis",
        enabled: true,
        idempotency_key: "ik1"
      },
      %{
        action_id: "act-disabled",
        action_type: "cancel_pending_behavior",
        enabled: false,
        disabled_reason: "stale"
      },
      %{
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        candidate_set_ref: "candidate_set:turn-1",
        candidate_ref: "dir-1",
        target_ref: "dir-1",
        enabled: true
      }
    ]
  }

  describe "action validation" do
    test "valid action passes" do
      # 前端提交确认时回传 available_action 的 target_ref/behavior_ref
      # （workbenchActions.toAuthorActionPayload），input 与之对齐。
      input = %AuthorActionInput{
        input_id: "in-1",
        source_turn_ref: "turn-1",
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        target_ref: "text_analysis",
        behavior_ref: "bh-1",
        idempotency_key: "ik1"
      }

      assert :ok = ActionValidator.validate(input, @valid_source)
    end

    test "future expires_at action passes validation" do
      input = %AuthorActionInput{
        input_id: "in-future-expiry",
        source_turn_ref: "turn-1",
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        target_ref: "text_analysis",
        behavior_ref: "bh-1",
        idempotency_key: "ik1"
      }

      now = ~U[2026-06-20 12:00:00Z]

      source =
        put_in(
          @valid_source,
          [:available_actions, Access.at(0), :expires_at],
          "2026-06-20T12:15:00Z"
        )

      assert :ok = ActionValidator.validate(input, source, now: now)
    end

    test "expired available action is rejected" do
      input = %AuthorActionInput{
        input_id: "in-expired",
        source_turn_ref: "turn-1",
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        target_ref: "text_analysis",
        behavior_ref: "bh-1",
        idempotency_key: "ik1"
      }

      now = ~U[2026-06-20 12:00:00Z]

      source =
        put_in(
          @valid_source,
          [:available_actions, Access.at(0), :expires_at],
          "2026-06-20T11:59:59Z"
        )

      assert {:error, reason} = ActionValidator.validate(input, source, now: now)
      assert String.contains?(reason, "expired action")
    end

    test "stale source_turn_ref rejected" do
      input = %AuthorActionInput{
        input_id: "in-stale",
        source_turn_ref: "turn-old",
        action_id: "act-confirm",
        action_type: "confirm_before_execute"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "stale")
    end

    test "invented action rejected" do
      input = %AuthorActionInput{
        input_id: "in-invented",
        source_turn_ref: "turn-1",
        action_id: "act-fake",
        action_type: "nonexistent_action"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "invented")
    end

    test "disabled action rejected" do
      input = %AuthorActionInput{
        input_id: "in-disabled",
        source_turn_ref: "turn-1",
        action_id: "act-disabled",
        action_type: "cancel_pending_behavior"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "disabled")
    end

    test "candidate action scope mismatch rejected" do
      input = %AuthorActionInput{
        input_id: "in-candidate-mismatch",
        source_turn_ref: "turn-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-1",
        candidate_ref: "dir-2"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "candidate_ref")
    end

    test "target_ref mismatch rejected" do
      input = %AuthorActionInput{
        input_id: "in-target-mismatch",
        source_turn_ref: "turn-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-other",
        candidate_set_ref: "candidate_set:turn-1",
        candidate_ref: "dir-1"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "target_ref")
    end

    test "missing behavior_ref is rejected when available action carries one" do
      input = %AuthorActionInput{
        input_id: "in-behavior-missing",
        source_turn_ref: "turn-1",
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        target_ref: "text_analysis",
        idempotency_key: "ik1"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "behavior_ref")
    end

    test "idempotency_key mismatch rejected" do
      input = %AuthorActionInput{
        input_id: "in-idempotency-mismatch",
        source_turn_ref: "turn-1",
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        target_ref: "text_analysis",
        behavior_ref: "bh-1",
        idempotency_key: "other-key"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "idempotency_key")
    end

    test "missing target_ref is rejected when available action carries one" do
      input = %AuthorActionInput{
        input_id: "in-target-missing",
        source_turn_ref: "turn-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        candidate_set_ref: "candidate_set:turn-1",
        candidate_ref: "dir-1"
      }

      assert {:error, reason} = ActionValidator.validate(input, @valid_source)
      assert String.contains?(reason, "target_ref")
    end

    test "restored string-key source action passes validation" do
      input = %AuthorActionInput{
        input_id: "in-candidate-restored",
        source_turn_ref: "turn-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-1",
        candidate_ref: "dir-1"
      }

      source = %{
        "turn_id" => "turn-1",
        "frame_summary" => %{"frame_type" => "creative_exploration"},
        "candidate_directions" => [%{"direction_id" => "dir-1", "kind" => "creative_direction"}],
        "available_actions" => [
          %{
            "action_id" => "choose_candidate:dir-1",
            "action_type" => "choose_candidate",
            "target_ref" => "dir-1",
            "candidate_set_ref" => "candidate_set:turn-1",
            "candidate_ref" => "dir-1",
            "enabled" => true
          }
        ]
      }

      assert :ok = ActionValidator.validate(input, source)
    end

    test "missing source_turn_result rejected" do
      input = %AuthorActionInput{
        input_id: "in-1",
        source_turn_ref: "turn-1",
        action_id: "act-1",
        action_type: "test"
      }

      assert {:error, _} = ActionValidator.validate(input, nil)
    end
  end

  describe "actual author decision and direction boundary" do
    alias NovelApplication.WorkDirectionAdoption

    @candidate_source %{
      turn_id: "turn-candidates-1",
      frame_ref: "frame-candidates-1",
      frame_summary: %{frame_type: :creative_exploration},
      work_id: "work-1",
      available_actions: [
        %{
          action_id: "choose_candidate:dir-1",
          action_type: "choose_candidate",
          target_ref: "dir-1",
          candidate_set_ref: "candidate_set:turn-candidates-1",
          candidate_ref: "dir-1",
          enabled: true
        }
      ],
      candidate_directions: [
        %{
          direction_id: "dir-1",
          kind: "creative_direction",
          title: "高风险主线覆盖",
          pitch: "直接覆盖既有主线设定",
          tone_tags: ["主线"],
          risk_hint: :high,
          adoption_status: :not_adopted
        }
      ]
    }

    test "reject_or_cancel_confirmation closes waiting behavior without tool or write" do
      source =
        Map.put(@valid_source, :available_actions, [
          %{
            action_id: "act-reject",
            action_type: "reject_or_cancel_confirmation",
            target_ref: "text_analysis",
            behavior_ref: "bh-1",
            enabled: true,
            idempotency_key: "ik-reject"
          }
        ])

      input = %AuthorActionInput{
        input_id: "in-gw-reject",
        source_turn_ref: "turn-1",
        action_id: "act-reject",
        action_type: "reject_or_cancel_confirmation",
        target_ref: "text_analysis",
        behavior_ref: "bh-1",
        idempotency_key: "ik-reject"
      }

      behavior =
        NovelDomain.BehaviorState.from_map(%{
          "behavior_id" => "bh-1",
          "behavior_type" => "confirmation",
          "lifecycle_status" => "awaiting_author",
          "opened_at_turn_ref" => "turn-1",
          "opened_by_decision_ref" => "decision-1",
          "frame_ref" => "frame-1",
          "target_ref" => "text_analysis",
          "required_next_action" => "confirm_before_execute"
        })

      decision =
        NovelApplication.AuthorActionDecision.build(:reject, %{
          receipt_id: "receipt-reject",
          action_input: input,
          source_turn_result: source,
          behavior: behavior,
          author_turn_ref: "author-turn-1",
          author_text: "取消"
        })

      turn_result = decision.turn_result
      assert turn_result.status == "cancelled"
      assert turn_result.phase == "cancelled"
      assert turn_result.behavior_state.active == nil

      assert [
               %{
                 behavior_id: "bh-1",
                 behavior_type: "confirmation",
                 status: "CANCELLED",
                 target_ref: "text_analysis",
                 closed_at_turn_ref: closed_turn_ref,
                 resolution_ref: resolution_ref
               }
             ] = turn_result.behavior_state.history

      assert closed_turn_ref == turn_result.turn_id
      assert resolution_ref == "behavior_resolution:#{turn_result.turn_id}"
      assert turn_result.truthfulness.tool_called == false
      assert turn_result.truthfulness.artifact_adopted == false
      assert turn_result.truthfulness.production_write_performed == false
      assert turn_result.trace_summary.trace_ref == "trace:#{turn_result.turn_id}"

      assert [
               %{
                 behavior_ref: "bh-1",
                 event_type: :close,
                 event_turn_ref: ^closed_turn_ref,
                 next_status: "CANCELLED",
                 resolution_ref: ^resolution_ref
               }
             ] =
               turn_result.trace_summary.behavior_trace_refs

      assert :behavior_trace_recorded in turn_result.trace_summary.event_order
      assert :behavior_resolution_recorded in turn_result.trace_summary.event_order
    end

    test "result registration preserves domain plan and JSON-native scalars" do
      # 回归：require_confirmation 的 turn_result 内嵌 MicroPlan 等无 Encoder 的 struct，
      # 持久化（Ecto :map）/广播（Jason）若不规范化会崩。jsonable 只展开无 Encoder 的
      # struct；DateTime/Date 等 Jason 原生可编码的标量 struct 必须原样保留（展开会把
      # ISO8601 编码丢成 raw map）。
      plan = %NovelDomain.MicroPlan{
        plan_id: "p",
        turn_id: "t",
        frame_ref: "f",
        plan_goal: %{summary: "重写第一章"},
        risk_hint: :high,
        proposed_actions: [%{action_id: "a", target_chapter: "第01章"}]
      }

      input = %{
        text: "记住这轮",
        turn_result: %{
          status: "needs_confirmation",
          plan: plan,
          created_at: ~U[2024-01-01 00:00:00Z],
          actions: [%{at: ~D[2024-01-02], note: "x"}]
        }
      }

      run = %{
        work_id: "work-1",
        session_id: "session-1",
        run_id: "run-1",
        status: :awaiting_author,
        goal: %{version: 1}
      }

      out = NovelApplication.TurnInteractionService.result_attrs(run, input.turn_result)

      assert out.workspace_id == run.work_id
      assert out.run_id == run.run_id
      # 整体可被 Jason 编码（broadcast/persist 都安全）。
      assert {:ok, _json} = Jason.encode(out)
      # 无 Encoder 的 MicroPlan 被深度展开为纯 map，内容保留。
      refute is_struct(out.turn_result.plan)
      assert out.turn_result.plan.risk_hint == :high
      assert hd(out.turn_result.plan.proposed_actions).target_chapter == "第01章"
      # Jason 原生可编码的标量 struct 原样保留（不丢 ISO8601 编码）。
      assert out.turn_result.created_at == ~U[2024-01-01 00:00:00Z]
      assert hd(out.turn_result.actions).at == ~D[2024-01-02]
      assert out.turn_result.status == "needs_confirmation"
    end

    test "high risk candidate adoption requires confirmation and does not write production state" do
      input = %AuthorActionInput{
        input_id: "in-gw-candidate-high-risk",
        source_turn_ref: "turn-candidates-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-candidates-1",
        candidate_ref: "dir-1"
      }

      assert {:ok, ack, turn_result} =
               WorkDirectionAdoption.apply(
                 input,
                 Map.put(@candidate_source, :current_work_id, "work-1")
               )

      assert ack.status == "needs_confirmation"
      assert ack.adoption_decision.decision_type == :require_confirmation
      assert "high_risk_candidate" in ack.adoption_decision.reason_codes
      assert turn_result.status == "needs_confirmation"
      assert turn_result.truthfulness.candidate_selected == true
      assert turn_result.truthfulness.candidate_adopted == false
      assert turn_result.truthfulness.production_write_performed == false
    end

    test "cross work candidate adoption fails with recovery" do
      input = %AuthorActionInput{
        input_id: "in-gw-candidate-cross-work",
        source_turn_ref: "turn-candidates-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-candidates-1",
        candidate_ref: "dir-1"
      }

      source =
        @candidate_source
        |> Map.put(:current_work_id, "work-2")
        |> put_in([:candidate_directions, Access.at(0), :risk_hint], :low)

      assert {:ok, ack, turn_result} = WorkDirectionAdoption.apply(input, source)
      assert ack.status == "failed"
      assert ack.adoption_decision.decision_type == :fail_with_recovery
      assert "work_id_mismatch" in ack.adoption_decision.reason_codes
      assert turn_result.truthfulness.candidate_adopted == false
      assert turn_result.truthfulness.production_write_performed == false
    end

    test "旧流程建议和非创作帧即使带已存动作也不能被采用为创作方向" do
      input = %AuthorActionInput{
        input_id: "legacy-operation",
        source_turn_ref: "turn-candidates-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-candidates-1",
        candidate_ref: "dir-1"
      }

      legacy =
        update_in(
          @candidate_source,
          [:candidate_directions, Access.at(0)],
          &Map.delete(&1, :kind)
        )

      workflow = put_in(@candidate_source, [:frame_summary, :frame_type], :capability_gap)

      for source <- [legacy, workflow, Jason.decode!(Jason.encode!(legacy))] do
        assert {:error, "candidate purpose is not a verified creative direction"} =
                 WorkDirectionAdoption.apply(input, source)
      end
    end

    test "canon conflict candidate adoption fails with recovery" do
      input = %AuthorActionInput{
        input_id: "in-gw-candidate-canon-conflict",
        source_turn_ref: "turn-candidates-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-candidates-1",
        candidate_ref: "dir-1"
      }

      source =
        @candidate_source
        |> Map.put(:current_work_id, "work-1")
        |> put_in([:candidate_directions, Access.at(0), :risk_hint], :low)
        |> put_in(
          [:candidate_directions, Access.at(0), :adoption_target_ref],
          "canon:role:lin-jin:age"
        )
        |> put_in([:candidate_directions, Access.at(0), :canon_conflicts], [
          %{
            target_ref: "canon:role:lin-jin:age",
            current_value: "林烬十七岁",
            proposed_value: "林烬三十二岁",
            canon_revision: 7
          }
        ])

      assert {:ok, ack, turn_result} = WorkDirectionAdoption.apply(input, source)
      assert ack.status == "failed"
      assert ack.adoption_decision.decision_type == :fail_with_recovery
      assert "canon_conflict_detected" in ack.adoption_decision.reason_codes
      assert "conflict_recovery_required" in ack.adoption_decision.reason_codes
      # B13b BB-4（ADR-0006 #2）：fail_with_recovery = 失败但可恢复；phase 仍 failed。
      assert turn_result.status == "failed_recoverable"
      assert turn_result.phase == "failed"
      assert turn_result.truthfulness.candidate_selected == true
      assert turn_result.truthfulness.candidate_adopted == false
      assert turn_result.truthfulness.production_write_performed == false
    end

    test "stale source candidate adoption is rejected with visible turn_result" do
      input = %AuthorActionInput{
        input_id: "in-gw-candidate-stale",
        source_turn_ref: "turn-candidates-1",
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-candidates-1",
        candidate_ref: "dir-1"
      }

      source =
        @candidate_source
        |> Map.put(:current_work_id, "work-1")
        |> Map.put(:candidate_set_stability, "stale")
        |> put_in([:candidate_directions, Access.at(0), :risk_hint], :low)

      assert {:ok, ack, turn_result} = WorkDirectionAdoption.apply(input, source)
      assert ack.status == "rejected"
      assert ack.adoption_decision.decision_type == :reject
      assert "source_turn_stale" in ack.adoption_decision.reason_codes
      assert turn_result.status == "cancelled"
      assert turn_result.truthfulness.candidate_adopted == false
      assert turn_result.truthfulness.production_write_performed == false
    end
  end
end

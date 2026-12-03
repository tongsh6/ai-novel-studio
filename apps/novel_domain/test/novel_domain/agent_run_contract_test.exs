defmodule NovelDomain.AgentRunContractTest do
  use ExUnit.Case, async: true

  alias NovelDomain.AgentNextStepDecision
  alias NovelDomain.AgentObservation
  alias NovelDomain.AgentPlan
  alias NovelDomain.AgentRun
  alias NovelDomain.AgentStep
  alias NovelDomain.MicroPlan
  alias NovelDomain.OrchestratorDecision

  test "AgentRun 保留作者输入来源标记（回答 vs 普通请求）" do
    {:ok, run} =
      AgentRun.new(%{
        run_id: "run_author_turn",
        workspace_id: "ws_1",
        work_id: "work_1",
        session_id: "sess_1",
        parent_turn_ref: "turn_1",
        origin_frame_ref: "frame_1",
        profile_ref: "judgment_loop_v1",
        goal: %{text: "先看角色阵容，再设计反派", version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["judgment"]},
        author_turn: %{origin: "author_choice", question_ref: "question:run_1:q1"}
      })

    assert run.author_turn == %{origin: "author_choice", question_ref: "question:run_1:q1"}

    # 普通 run 默认 nil（元数据不参与授权判定）。
    {:ok, plain} =
      AgentRun.new(%{
        run_id: "run_plain",
        workspace_id: "ws_1",
        work_id: "work_1",
        session_id: "sess_1",
        parent_turn_ref: "turn_1",
        origin_frame_ref: "frame_1",
        profile_ref: "judgment_loop_v1",
        goal: %{text: "先看角色阵容，再设计反派", version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["judgment"]}
      })

    assert plain.author_turn == nil
  end

  test "B01 父执行段与入口引用分别保留，空值不是伪造 frame" do
    attrs = %{
      run_id: "run-origin",
      workspace_id: "ws",
      work_id: "work",
      session_id: "session",
      parent_turn_ref: "execution-parent",
      origin_turn_ref: "author-origin",
      profile_ref: "judgment_loop_v1",
      authority_scope: %{production_write: false, allowed_tools: ["judgment"]},
      goal: %{text: "真实来源", version: 1}
    }

    assert {:ok, run} = AgentRun.new(attrs)
    assert run.parent_turn_ref == "execution-parent"
    assert run.origin_turn_ref == "author-origin"
    assert run.origin_frame_ref == nil
    assert {:ok, restored} = AgentRun.new(Jason.decode!(Jason.encode!(attrs)))
    assert restored.origin_turn_ref == "author-origin"
    assert restored.origin_frame_ref == nil
    assert {:error, errors} = AgentRun.new(Map.put(attrs, :origin_turn_ref, ""))
    assert "origin_turn_ref is invalid" in errors
    assert {:error, errors} = AgentRun.new(Map.put(attrs, :origin_frame_ref, 42))
    assert "origin_frame_ref is invalid" in errors
  end

  test "目标规范化和恢复保留真实作者输入来源，内部目标文本不冒充原文字节" do
    attrs = %{
      run_id: "run_goal_source",
      workspace_id: "ws_1",
      work_id: "work_1",
      session_id: "sess_1",
      parent_turn_ref: "turn_original",
      origin_frame_ref: "frame_1",
      profile_ref: "judgment_loop_v1",
      authority_scope: %{production_write: false, allowed_tools: ["judgment"]},
      goal: %{
        "text" => "  保留当前目标边界  ",
        "version" => 2,
        "source_ref" => "turn_original:steer:2"
      }
    }

    assert {:ok, run} = AgentRun.new(attrs)

    assert run.goal == %{
             text: "保留当前目标边界",
             version: 2,
             source_ref: "turn_original:steer:2"
           }

    assert {:ok, restored} = AgentRun.new(Map.from_struct(run))
    assert restored.goal.source_ref == "turn_original:steer:2"
  end

  test "AgentRun keeps bounded run separate from LongRunTask and tracks budget" do
    {:ok, run} =
      AgentRun.new(%{
        run_id: "run_1",
        workspace_id: "ws_1",
        work_id: "work_1",
        session_id: "sess_1",
        parent_turn_ref: "turn_1",
        origin_frame_ref: "frame_1",
        profile_ref: "judgment_loop_v1",
        goal: %{text: "先看角色阵容，再设计反派", version: 1},
        status: :running,
        phase: :executing,
        authority_scope: %{
          production_write: false,
          allowed_tools: ["judgment", "character_design"],
          profile_selection: %{
            profile_ref: "judgment_loop_v1",
            source: "agent_run_entry",
            reason_codes: ["profile_routing_required"],
            matched_terms: []
          }
        },
        budget: %{
          max_steps: 5,
          max_tool_calls: 4,
          max_provider_calls: 3,
          max_replans: 1,
          max_pending_artifacts: 1
        },
        pending_artifact_refs: ["as_character_1"],
        consumed_budget: %{
          steps: 5,
          execution_steps: 5,
          tool_calls: 1,
          provider_calls: 1,
          replans: 0
        }
      })

    assert run.run_mode == :bounded
    assert AgentRun.execution_scope_exhausted?(run)
    refute AgentRun.interrupt_requested?(run)
    assert "character_design" in AgentRun.allowed_tools(run)
    assert run.budget.max_pending_artifacts == 1
    refute Map.has_key?(run, :policy)
    assert AgentRun.pending_artifact_budget_reached?(run)

    assert run.authority_scope.profile_selection == %{
             profile_ref: "judgment_loop_v1",
             source: "agent_run_entry",
             reason_codes: ["profile_routing_required"]
           }
  end

  test "actual authority and budget are the only execution grant; no duplicate policy" do
    attrs = %{
      run_id: "run-authority-only",
      workspace_id: "work-1",
      work_id: "work-1",
      session_id: "session-1",
      parent_turn_ref: "turn-1",
      profile_ref: "judgment_loop_v1",
      goal: %{text: "核对角色", version: 1},
      authority_scope: %{production_write: false, allowed_tools: ["judgment", "character_design"]},
      budget: %{
        max_steps: 1,
        max_tool_calls: 1,
        max_provider_calls: 2,
        max_replans: 0,
        max_pending_artifacts: 1
      }
    }

    assert {:ok, run} = AgentRun.new(attrs)

    assert {:error, ["authority_scope.allowed_tools must not be empty"]} =
             AgentRun.new(Map.delete(attrs, :authority_scope))

    assert {:error, ["authority_scope.allowed_tools must not be empty"]} =
             AgentRun.new(put_in(attrs, [:authority_scope, :allowed_tools], []))

    narrowed =
      AgentRun.apply_step_patch(run, %{
        allowed_tools: ["judgment"],
        plan_version: 2,
        budget: %{max_steps: 999},
        authority_scope: %{production_write: true, allowed_tools: ["world_building"]}
      })

    assert AgentRun.allowed_tools(narrowed) == ["judgment"]
    assert narrowed.authority_scope.production_write == false
    assert narrowed.budget == attrs.budget
    assert narrowed.consumed_budget == run.consumed_budget
    assert narrowed.plan_version == 2
    refute Map.has_key?(narrowed, :policy)
  end

  test "runtime steps do not imply admitted execution units" do
    base = %{
      run_id: "run_execution_steps",
      workspace_id: "ws_1",
      work_id: "work_1",
      session_id: "sess_1",
      parent_turn_ref: "turn_1",
      origin_frame_ref: "frame_1",
      profile_ref: "judgment_loop_v1",
      goal: %{text: "分账测试", version: 1},
      authority_scope: %{
        production_write: false,
        allowed_tools: ["judgment", "character_design"]
      },
      budget: %{
        max_steps: 2,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1,
        max_pending_artifacts: 1
      }
    }

    assert {:ok, run} =
             AgentRun.new(
               Map.put(base, :consumed_budget, %{
                 steps: 5,
                 execution_steps: 1,
                 tool_calls: 0,
                 provider_calls: 0,
                 replans: 0
               })
             )

    assert AgentRun.execution_steps(run) == 1
    assert AgentRun.remaining_steps(run) == 1
    refute AgentRun.execution_scope_exhausted?(run)

    assert {:ok, planning_run} =
             AgentRun.new(
               Map.put(base, :consumed_budget, %{
                 steps: 5,
                 tool_calls: 0,
                 provider_calls: 0,
                 replans: 0
               })
             )

    assert AgentRun.execution_steps(planning_run) == 0
    assert AgentRun.remaining_steps(planning_run) == 2
    refute AgentRun.execution_scope_exhausted?(planning_run)
  end

  test "AgentRun normalizes a persisted author-action trigger without inventing fields" do
    assert {:ok, run} =
             AgentRun.new(%{
               "run_id" => "run_revision",
               "workspace_id" => "ws_1",
               "work_id" => "work_1",
               "session_id" => "sess_1",
               "parent_turn_ref" => "turn_quality",
               "origin_frame_ref" => "frame_revision",
               "profile_ref" => "prose_revision_from_findings_v1",
               "goal" => "按质量发现重写正文草稿",
               "authority_scope" => %{
                 "allowed_tools" => ["prose_revision_from_findings"]
               },
               "trigger" => %{
                 "kind" => "author_action",
                 "receipt_id" => "in_revision",
                 "action_type" => "revise_from_findings",
                 "source_turn_ref" => "turn_quality",
                 "source_surface_ref" => "quality_review:turn_quality",
                 "target_artifact_ref" => "artifact_original",
                 "quality_finding_refs" => ["validator.style", "", "validator.style"]
               }
             })

    assert run.trigger == %{
             kind: "author_action",
             receipt_id: "in_revision",
             action_type: "revise_from_findings",
             source_turn_ref: "turn_quality",
             source_surface_ref: "quality_review:turn_quality",
             target_artifact_ref: "artifact_original",
             quality_finding_refs: ["validator.style"]
           }
  end

  test "bounded run rejects LongRunTask ownership" do
    assert {:error, errors} =
             AgentRun.new(%{
               run_id: "run_2",
               workspace_id: "ws_1",
               work_id: "work_1",
               session_id: "sess_1",
               parent_turn_ref: "turn_1",
               origin_frame_ref: "frame_1",
               profile_ref: "judgment_loop_v1",
               goal: "设计角色",
               authority_scope: %{allowed_tools: ["character_design"]},
               long_run_task_ref: "task_1"
             })

    assert "bounded run must not require LongRunTask" in errors
  end

  test "durable run requires LongRunTask ownership" do
    attrs = %{
      run_id: "run_durable",
      run_mode: :durable,
      workspace_id: "ws_1",
      work_id: "work_1",
      session_id: "sess_1",
      parent_turn_ref: "turn_1",
      origin_frame_ref: "frame_1",
      profile_ref: "durable_agent_v1",
      goal: "恢复长任务",
      authority_scope: %{allowed_tools: ["character_roster"]}
    }

    assert {:error, errors} = AgentRun.new(attrs)
    assert "durable run must link LongRunTask" in errors

    assert {:ok, run} = AgentRun.new(Map.put(attrs, :long_run_task_ref, "task_1"))
    assert run.run_mode == :durable
    assert run.long_run_task_ref == "task_1"
  end

  test "AgentPlan is an ordered PlanStep list, not batch ToolRequest list" do
    {:ok, plan} =
      AgentPlan.new(%{
        plan_id: "ap_1",
        run_ref: "run_1",
        steps: [
          %{
            step_id: "inspect_roster",
            kind: :explore,
            status: :pending,
            description: "读取角色阵容",
            success_criteria: ["observation"]
          },
          %{
            step_id: "design_character",
            kind: :act,
            status: :pending,
            description: "设计反派",
            success_criteria: ["tentative_character_seed"]
          }
        ]
      })

    assert AgentPlan.step_ids(plan) == ["inspect_roster", "design_character"]
    assert Enum.map(plan.steps, & &1.kind) == [:explore, :act]
    refute Map.has_key?(plan, :tool_requests)
  end

  test "agent_run_start and allow_agent_run are first-class execution contracts" do
    plan =
      MicroPlan.from_map(%{
        "plan_id" => "mp_agent",
        "turn_id" => "turn_1",
        "frame_ref" => "frame_1",
        "plan_goal" => %{"summary" => "启动 AgentRun"},
        "risk_hint" => "low",
        "proposed_actions" => [
          %{
            "action_id" => "act_agent",
            "action_type" => "agent_run_start",
            "summary" => "启动角色设计 AgentRun",
            "target_ref" => "judgment_loop_v1",
            "write_intent" => "tentative",
            "risk_hint" => "low"
          }
        ]
      })

    assert hd(plan.proposed_actions).action_type == :agent_run_start

    decision = %OrchestratorDecision{
      decision_id: "decision_agent",
      turn_id: "turn_1",
      frame_ref: "frame_1",
      decision_type: :allow_agent_run,
      decision_status: :decided,
      reason_codes: ["agent_run_allowed"]
    }

    refute OrchestratorDecision.blocks_execution?(decision)

    assert "internal_steps_require_regate" in OrchestratorDecision.truthfulness_constraints(
             decision
           )
  end

  test "AgentStep stores single-step proof refs" do
    {:ok, step} =
      AgentStep.new(%{
        step_id: "step_1",
        run_ref: "run_1",
        sequence: 1,
        goal: "读取角色阵容",
        micro_plan_ref: "mp_1",
        decision_ref: "decision_1",
        tool_request_ref: "tq_1",
        tool_result_ref: "tr_1",
        observation_refs: ["obs_1"],
        idempotency_key: "run_1:1:character_roster"
      })

    assert step.sequence == 1
    assert step.decision_ref == "decision_1"
    assert step.observation_refs == ["obs_1"]
  end

  test "AgentObservation requires source and evidence" do
    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: "obs_1",
        run_ref: "run_1",
        step_ref: "step_1",
        observation_type: :character_roster,
        source_ref: "tr_1",
        summary: "当前已有 3 个角色。",
        structured_payload: %{character_count: 3},
        evidence_refs: ["tool_result:tr_1"],
        confidence: 1.0
      })

    assert AgentObservation.author_safe_summary(observation).summary == "当前已有 3 个角色。"

    assert {:error, errors} =
             AgentObservation.new(%{
               observation_id: "obs_2",
               run_ref: "run_1",
               step_ref: "step_1",
               observation_type: :character_roster,
               source_ref: "tr_1",
               summary: "缺证据"
             })

    assert "evidence_refs must not be empty" in errors
  end

  test "AgentNextStepDecision proposes loop continuation without approving execution" do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "and_1",
        run_ref: "run_1",
        sequence: 2,
        decision_type: :execute_step,
        summary: "基于角色阵容设计新角色",
        target_tool_ref: "character_design",
        write_intent: :tentative,
        risk_hint: :low,
        reason_codes: ["roster_observation_consumed"],
        observation_refs: ["obs_1"]
      })

    assert decision.decision_type == :execute_step
    assert decision.target_tool_ref == "character_design"
    refute Map.has_key?(decision, :approved)

    assert {:error, errors} =
             AgentNextStepDecision.new(%{
               decision_id: "and_bad",
               run_ref: "run_1",
               sequence: 3,
               decision_type: :execute_step,
               summary: "缺少工具"
             })

    assert "target_tool_ref is required for execute_step" in errors
  end

  test "AgentNextStepDecision carries optional writing coordinate fields for prose steps" do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "and_prose_1",
        run_ref: "run_1",
        sequence: 2,
        decision_type: :execute_step,
        summary: "接着第01章继续写",
        target_tool_ref: "prose_writing",
        write_intent: "tentative",
        authoring_intent: "continuation",
        target_chapter: "第01章：开端",
        target_chapter_ref: "chapter:11111111-1111-4111-8111-111111111111",
        requested_chapter_raw: "第01章"
      })

    assert decision.authoring_intent == :continuation
    assert decision.target_chapter == "第01章：开端"

    assert decision.target_chapter_ref ==
             "chapter:11111111-1111-4111-8111-111111111111"

    assert decision.requested_chapter_raw == "第01章"

    summary = AgentNextStepDecision.author_safe_summary(decision)
    assert summary.authoring_intent == :continuation
    assert summary.target_chapter == "第01章：开端"
    assert summary.target_chapter_ref == decision.target_chapter_ref

    # 缺省与非法值都归 nil：非 prose 步与旧 stub 输出保持现状行为（overwrite 语义不被误触发）。
    {:ok, plain} =
      AgentNextStepDecision.new(%{
        decision_id: "and_plain",
        run_ref: "run_1",
        sequence: 3,
        decision_type: :execute_step,
        summary: "读取上下文",
        target_tool_ref: "context_assemble",
        authoring_intent: "invented_intent",
        target_chapter: "   ",
        target_chapter_ref: "chapter:not-a-uuid"
      })

    assert plain.authoring_intent == nil
    assert plain.target_chapter == nil
    assert plain.target_chapter_ref == nil
    assert plain.requested_chapter_raw == nil
  end

  test "AgentPlan normalizes optional target_chapter_ref on prose plan steps" do
    valid_ref = "chapter:22222222-2222-4222-8222-222222222222"

    {:ok, plan} =
      AgentPlan.new(%{
        plan_id: "ap_ref",
        run_ref: "run_ref",
        steps: [
          %{
            step_id: "prose_step",
            kind: :act,
            description: "续写第 2 章",
            success_criteria: ["tentative_prose"],
            target_tool_ref: "prose_writing",
            authoring_intent: "continuation",
            target_chapter: "灰烬中的手印",
            target_chapter_ref: valid_ref
          },
          %{
            step_id: "bad_ref_step",
            kind: :act,
            description: "坏 ref 不应污染计划",
            success_criteria: ["observation"],
            target_tool_ref: "prose_writing",
            target_chapter_ref: "灰烬中的手印"
          }
        ]
      })

    assert Enum.at(plan.steps, 0).target_chapter_ref == valid_ref
    assert Enum.at(plan.steps, 1).target_chapter_ref == nil
  end
end

defmodule NovelApplication.DialogueRunSpecTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.ToolConfirmationRun

  alias NovelApplication.{
    AgentRunPersistence,
    AgentRunState,
    DialoguePlanningService,
    TurnInteractionService
  }

  alias NovelDomain.AgentRun
  alias NovelPersistence.{AgentRunLog, InteractionLifecycle, Repo, WorkRepo, WorkSessionRepo}

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  @tag :r05_goal_source
  test "初始判断run目标绑定同次真实作者turn而非只保存重复文本" do
    input = %{
      text: "先核对真实资料，再拟定世界设定。",
      workspace_id: "goal-source-workspace",
      work_id: "goal-source-work",
      session_id: "goal-source-session",
      turn_id: "goal-source-author-turn"
    }

    execution = %Execution{result_fn: fn _ -> flunk("构造spec不得调用模型") end}

    assert {:ok, spec} = DialoguePlanningService.plan_agent_run(input, nil, execution)
    assert spec.run_attrs.goal.text == input.text
    assert spec.run_attrs.goal.version == 1
    assert Map.get(spec.run_attrs.goal, :source_ref) == "goal-source-author-turn"
    assert spec.run_attrs.origin_turn_ref == input.turn_id
    assert spec.run_attrs.origin_frame_ref == nil
  end

  test "运行恢复方式只由明确选择决定，不由作者原话预分类" do
    execution = %Execution{result_fn: fn _ -> flunk("构造spec不得调用模型") end}
    input = %{work_id: "mode-work", session_id: "mode-session", turn_id: "mode-turn"}

    for text <- [
          "不要后台执行，也不是可恢复的长任务。",
          "角色说：\"重启后恢复，断点续跑\"。",
          "Discuss the word durable; do not resume after reconnect.",
          "只回复一句话。"
        ] do
      authored = Map.put(input, :text, text)
      assert {:ok, ordinary} = DialoguePlanningService.plan_agent_run(authored, nil, execution)

      assert {:ok, durable} =
               DialoguePlanningService.plan_agent_run(
                 Map.put(authored, :run_mode, "durable"),
                 nil,
                 execution
               )

      assert ordinary.run_attrs.run_mode == :bounded
      assert durable.run_attrs.run_mode == :durable
      assert ordinary.run_attrs.goal.text == text
      assert durable.run_attrs.goal.text == text
      assert ordinary.run_attrs.profile_ref == durable.run_attrs.profile_ref
      assert ordinary.run_attrs.budget == durable.run_attrs.budget
      assert ordinary.run_attrs.authority_scope == durable.run_attrs.authority_scope
      assert ordinary.run_attrs.plan.steps == []
      assert durable.run_attrs.plan.steps == []
    end

    for invalid <- [false, 1, "background", %{}] do
      assert {:error, :invalid_run_mode} =
               DialoguePlanningService.plan_agent_run(
                 Map.merge(input, %{text: "讨论", run_mode: invalid}),
                 nil,
                 execution
               )
    end
  end

  @tag :r05_goal_source
  test "tool_confirmation profile的目标绑定显式作者turn" do
    spec =
      DialoguePlanningService.run_spec_for_profile(
        :tool_confirmation,
        %{
          text: "执行本次已经确认的动作。",
          workspace_id: "goal-confirm-workspace",
          work_id: "goal-confirm-work",
          session_id: "goal-confirm-session",
          turn_id: "goal-confirm-profile-turn"
        },
        nil,
        %Execution{result_fn: fn _ -> flunk("构造spec不得调用模型") end}
      )

    assert Map.get(spec.run_attrs.goal, :source_ref) == "goal-confirm-profile-turn"
    assert spec.run_attrs.origin_turn_ref == "goal-confirm-profile-turn"
    assert spec.run_attrs.origin_frame_ref == nil
  end

  @tag :r05_goal_source
  test "确认子run生产创建口保留待核验turn，不接受未证frame" do
    attrs =
      ToolConfirmationRun.run_attrs(%{
        text: "作者确认执行本次动作。",
        workspace_id: "goal-child-workspace",
        work_id: "goal-child-work",
        session_id: "goal-child-session",
        turn_id: "goal-confirm-child-turn",
        origin_frame_ref: "goal-confirm-origin"
      })

    assert Map.get(attrs.goal, :source_ref) == "goal-confirm-child-turn"
    assert attrs.origin_turn_ref == "goal-confirm-child-turn"
    assert attrs.origin_frame_ref == nil
    assert attrs.budget.max_provider_calls == 14
  end

  test "B01 只分配父执行段不伪造真实入口来源" do
    input = %{
      text: "内部独立任务",
      workspace_id: "origin-work",
      work_id: "origin-work",
      session_id: "origin-session"
    }

    execution = %Execution{result_fn: fn _ -> flunk("构造spec不得调用模型") end}

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        input,
        nil,
        execution
      )

    assert is_binary(spec.run_attrs.parent_turn_ref)
    assert spec.run_attrs.origin_turn_ref == nil
    assert spec.run_attrs.origin_frame_ref == nil
    assert {:ok, _run} = AgentRun.new(spec.run_attrs)

    attrs = ToolConfirmationRun.run_attrs(input)
    assert is_binary(attrs.parent_turn_ref)
    assert attrs.origin_turn_ref == nil
    assert attrs.origin_frame_ref == nil
  end

  test "B01 真实入口来源贯穿持久化及恢复，旧来源不回填" do
    {:ok, work} = WorkRepo.create(%{title: "真实入口"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})

    input = %{
      text: "核对真实角色档案",
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      turn_id: "author-source-turn",
      trigger: %{kind: "user_message"}
    }

    execution = %Execution{result_fn: fn _ -> flunk("构造spec不得调用模型") end}

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        input,
        nil,
        execution
      )

    {:ok, proposed} = AgentRun.new(spec.run_attrs)
    proposed = %{proposed | origin_frame_ref: "unproved-frame"}
    store = &InteractionLifecycle.call/2

    assert {:ok, receipt} =
             TurnInteractionService.receive_input(proposed, store, spec.interaction_input)

    assert receipt.source_turn_ref == input.turn_id
    assert receipt.duplicate? == false
    assert {:ok, run} = TurnInteractionService.bind_received_origin(proposed, receipt)
    assert run.origin_frame_ref == nil

    assert {:ok, %{duplicate?: true, run_id: original_run}} =
             TurnInteractionService.receive_input(
               %{proposed | run_id: "retransmit-run"},
               store,
               spec.interaction_input
             )

    assert original_run == run.run_id

    assert {:error, :origin_turn_mismatch} =
             TurnInteractionService.receive_input(
               %{proposed | origin_turn_ref: "another-turn"},
               store,
               spec.interaction_input
             )

    assert {:error, :origin_receipt_mismatch} =
             TurnInteractionService.bind_received_origin(proposed, %{
               receipt
               | source_turn_ref: "another-turn"
             })

    assert {:error, :origin_receipt_mismatch} =
             TurnInteractionService.bind_received_origin(proposed, %{
               receipt
               | run_id: "another-run"
             })

    assert {:ok, %{origin_turn_ref: nil, origin_frame_ref: nil}} =
             TurnInteractionService.bind_received_origin(
               proposed,
               Map.delete(receipt, :source_turn_ref)
             )

    assert {:ok, %{origin_turn_ref: nil, origin_frame_ref: nil}} =
             TurnInteractionService.bind_received_origin(%{proposed | trigger: nil}, receipt)

    state = %{events: [], event_sequence: 0, stage_state: %{}}
    {:ok, snapshot} = AgentRunPersistence.snapshot(run, state, :status_snapshot)
    assert {:ok, _} = AgentRunPersistence.commit(snapshot)

    record = AgentRunLog.get_run(run.run_id)
    assert record.origin_turn_ref == input.turn_id
    assert record.origin_frame_ref == nil
    assert {:ok, restored} = AgentRunPersistence.restore_run(record)
    assert restored.origin_turn_ref == input.turn_id
    assert restored.origin_frame_ref == nil

    usage = %{consumed: 0, reserved: 0, available: 3}

    for source <- [run, record, restored] do
      assert %{
               parent_turn_ref: "author-source-turn",
               origin_turn_ref: "author-source-turn",
               origin_frame_ref: nil
             } =
               AgentRunState.project(source, usage)
    end

    legacy = %{
      run
      | run_id: "old-origin-row",
        origin_turn_ref: nil,
        origin_frame_ref: "frame_legacy"
    }

    {:ok, snapshot} = AgentRunPersistence.snapshot(legacy, state, :status_snapshot)
    assert {:ok, _} = AgentRunPersistence.commit(snapshot)
    old = AgentRunLog.get_run(legacy.run_id)
    assert {:ok, restored_old} = AgentRunPersistence.restore_run(old)
    assert restored_old.origin_frame_ref == "frame_legacy"
    assert restored_old.origin_turn_ref == nil
  end

  test "legacy 最多一步 text no longer caps budget without structured author_limits" do
    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "先看看现有角色阵容，然后设计一个反派，最多一步",
          workspace_id: "ws-budget",
          work_id: "work-budget",
          session_id: "session-budget",
          turn_id: "turn-budget-legacy-text"
        },
        nil,
        fn _ -> {:ok, %{content: "[]"}} end
      )

    assert spec.run_attrs.budget.max_steps > 1
    refute Map.has_key?(spec.run_attrs.budget, :author_max_steps)
  end

  test "one-step budget 收窄主 Agent 的 bounded run budget" do
    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "先看看现有角色阵容，然后设计一个反派",
          author_limits: %{max_steps: 1},
          workspace_id: "ws-budget",
          work_id: "work-budget",
          session_id: "session-budget",
          turn_id: "turn-budget"
        },
        nil,
        fn _ -> {:ok, %{content: "[]"}} end
      )

    assert spec.run_attrs.budget.max_steps == 1
    assert spec.run_attrs.budget.author_max_steps == 1
  end

  test "明确执行单位限制非法时拒绝，不静默恢复到默认额度" do
    input = %{text: "核对作品", work_id: "work-budget", session_id: "session-budget"}
    execution = %Execution{result_fn: fn _ -> flunk("构造 spec 不得调用模型") end}

    for limits <- [
          %{},
          %{"max_steps" => 0},
          %{max_steps: -1},
          %{max_steps: "1"},
          %{max_steps: 1, max_tool_calls: 999},
          false
        ] do
      assert {:error, :invalid_author_limits} =
               DialoguePlanningService.plan_agent_run(
                 Map.put(input, :author_limits, limits),
                 nil,
                 execution
               )
    end

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               Map.put(input, :author_limits, %{"max_steps" => 1}),
               nil,
               execution
             )

    assert spec.run_attrs.budget.max_steps == 1
    assert spec.run_attrs.budget.author_max_steps == 1
  end

  test "run_spec_for_profile 直接为显式 profile 构建 spec（不经判帧）" do
    spec =
      DialoguePlanningService.run_spec_for_profile(
        :ledger_reconciliation,
        %{
          text: "请审读全书",
          workspace_id: "ws-direct",
          work_id: "work-direct",
          session_id: "session-direct",
          turn_id: "turn-direct"
        },
        nil,
        fn _ -> {:ok, %{content: "[]"}} end
      )

    assert spec.run_attrs.profile_ref == "ledger_reconciliation_v1"
    assert spec.run_attrs.workspace_id == "ws-direct"
    assert spec.run_attrs.work_id == "work-direct"
    assert is_function(spec.next_step_planner, 3)
    refute Map.has_key?(spec, :steps)
  end

  test "run_spec_for_profile leaves missing work_id for the Domain to reject" do
    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "设计一个反派",
          workspace_id: "workspace-without-work",
          session_id: "session-without-work",
          turn_id: "turn-without-work"
        },
        nil,
        %Execution{result_fn: fn _ -> flunk("invalid run must not call provider") end}
      )

    assert spec.run_attrs.workspace_id == "workspace-without-work"
    assert is_nil(spec.run_attrs.work_id)
    assert {:error, errors} = AgentRun.new(spec.run_attrs)
    assert "work_id is required" in errors
  end

  test "质量修订动作使用主 Agent 并保持真实作者权限" do
    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "按质量发现重写正文草稿",
          workspace_id: "ws-revision",
          work_id: "work-revision",
          session_id: "session-revision",
          turn_id: "turn-source",
          source_turn_result: %{},
          action_input: nil,
          trigger: %{
            kind: "author_action",
            receipt_id: "receipt-revision",
            action_type: "revise_from_findings",
            source_turn_ref: "turn-source"
          }
        },
        nil,
        fn _ -> {:ok, %{content: "{}"}} end
      )

    assert spec.run_attrs.profile_ref == "judgment_loop_v1"
    assert spec.run_attrs.parent_turn_ref == "turn-source"
    assert spec.run_attrs.trigger.receipt_id == "receipt-revision"
    assert spec.run_attrs.trigger.action_type == "revise_from_findings"
    assert spec.run_attrs.budget.max_steps == 28
    assert spec.run_attrs.budget.max_provider_calls == 33
    assert spec.run_attrs.authority_scope.allowed_tools == ["prose_writing"]
    assert is_function(spec.next_step_planner, 3)
    refute Map.has_key?(spec, :steps)
  end
end

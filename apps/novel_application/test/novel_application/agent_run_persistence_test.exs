defmodule NovelApplication.AgentRunPersistenceTest do
  @moduledoc """
  AgentRun snapshot 四种请求语义的行为钉住：同一 builder 投影 run/step/event/
  private checkpoint/durable task，不复制 codec，也不改变各路径的事件策略。
  """

  use ExUnit.Case, async: true

  alias NovelApplication.AgentRunPersistence
  alias NovelCommon.Contracts.AgentEvent
  alias NovelDomain.AgentRun

  test "question_answer 投影保留作者回合来源标记（canonical transcript 可区分回答）" do
    run = %{run() | author_turn: %{origin: "author_choice", question_ref: "question:q1"}}

    {:ok, snapshot} =
      AgentRunPersistence.snapshot(
        run,
        %{events: [], event_sequence: 1, stage_state: %{}},
        :question_answer,
        before: %{events: [], event_sequence: 0, stage_state: %{}}
      )

    assert snapshot.run_record.author_turn == %{
             "origin" => "author_choice",
             "question_ref" => "question:q1"
           }
  end

  test "delivery 保存全部非 stream 事件，并剥离 turn_result payload" do
    run = run()

    events = [
      event(:turn_result_ready, 1),
      event(:provider_progress, 2),
      event(:run_completed, 3)
    ]

    assert {:ok, snapshot} = snapshot(run, events, :delivery)

    assert Enum.map(snapshot.events, & &1.event_type) == ["turn_result_ready", "run_completed"]
    refute Map.has_key?(hd(snapshot.events).payload, "turn_result")
    assert hd(snapshot.events).payload["visible"] == "ok"
  end

  test "未标记轮边界时普通状态快照只在可持久终态保存事件" do
    events = [event(:run_started, 1), event(:provider_progress, 2)]

    assert {:ok, %{events: []}} = snapshot(%{run() | status: :running}, events, :status_snapshot)

    assert {:ok, %{events: [event]}} =
             snapshot(%{run() | status: :completed}, events, :status_snapshot)

    assert event.event_type == "run_started"
  end

  test "普通状态快照保存截至最近轮边界的非 stream 事件前缀" do
    events = [
      %{event(:run_started, 1) | payload: %{round_boundary: "started", round_start_sequence: 1}},
      event(:provider_progress, 2),
      %{
        event(:awaiting_author, 3)
        | payload: %{round_boundary: "stopped", round_start_sequence: 1}
      },
      event(:plan_adjusted, 4),
      %{event(:run_resumed, 5) | payload: %{round_boundary: "started", round_start_sequence: 5}},
      event(:goal_understood, 6)
    ]

    assert {:ok, snapshot} = snapshot(run(), events, :status_snapshot)
    assert Enum.map(snapshot.events, & &1.sequence) == [1, 3, 4, 5]
  end

  test "显式压缩默认不写事件，本次新增作者安全事件随 checkpoint 一起提交" do
    assert {:ok, %{events: []}} =
             snapshot(run(), [event(:run_started, 1)], :compaction)

    record = event(:checkpoint_created, 5)

    assert {:ok, %{events: [compacted_event]}} =
             AgentRunPersistence.snapshot(
               run(),
               %{events: [], event_sequence: 4, stage_state: %{}},
               :compaction,
               events: [record]
             )

    assert compacted_event.id == record.event_id
    assert compacted_event.event_type == "checkpoint_created"
    assert compacted_event.visibility == "author"
    assert compacted_event.sequence == 5
    refute Map.has_key?(compacted_event.payload, "turn_result")
  end

  test "问题答复只提交本次新增事件" do
    first = event(:run_started, 1)
    second = event(:plan_adjusted, 2)
    before = %{events: [first]}
    state = %{events: [first, second]}

    assert {:ok, snapshot} =
             AgentRunPersistence.snapshot(run(), state, :question_answer, before: before)

    assert Enum.map(snapshot.events, & &1.id) == [second.event_id]
  end

  test "问题答复的新增 delta 不落 provider_progress" do
    first = event(:run_started, 1)
    progress = event(:provider_progress, 2)
    answer = event(:question_answered, 3)
    before = %{events: [first]}
    state = %{events: [first, progress, answer]}

    assert {:ok, snapshot} =
             AgentRunPersistence.snapshot(run(), state, :question_answer, before: before)

    assert Enum.map(snapshot.events, & &1.event_type) == ["question_answered"]
  end

  test "durable task 投影带同一 checkpoint 版本、进度与步骤标签" do
    run = %{run() | run_mode: :durable, long_run_task_ref: "task_ref", status: :running}
    state = %{events: [], event_sequence: 4, stage_state: %{}}

    assert {:ok, snapshot} = AgentRunPersistence.snapshot(run, state, :delivery)

    assert %{task_ref: "task_ref", attrs: attrs} = snapshot.checkpoint
    header = attrs.checkpoint_data["agent_run"]
    assert header["checkpoint_version"] == AgentRunPersistence.checkpoint_version()
    assert header["run_id"] == run.run_id
    assert attrs.checkpoint_data["progress"] == 0
    assert attrs.checkpoint_data["step"] == "AgentRun 检查点"
  end

  test "恢复读取实际运行授权和累计预算，不需要第二份策略" do
    budget = %{
      max_steps: 4,
      author_max_steps: 4,
      max_tool_calls: 2,
      max_provider_calls: 7,
      max_replans: 1,
      max_pending_artifacts: 1
    }

    consumed = %{steps: 3, execution_steps: 2, tool_calls: 1, provider_calls: 5, replans: 1}
    scope = %{production_write: false, allowed_tools: ["judgment"], work_revision: 8}

    attrs =
      run()
      |> Map.from_struct()
      |> Map.merge(%{
        run_mode: :durable,
        long_run_task_ref: "task-restore",
        origin_turn_ref: "original-author-turn",
        goal: %{text: "按作者修改后的目标继续", version: 2, source_ref: "turn-steer-2"},
        status: :awaiting_author,
        phase: :stopped,
        authority_scope: scope,
        budget: budget,
        consumed_budget: consumed,
        plan_ref: "plan-2",
        plan_version: 2,
        plan: %{"plan_id" => "plan-2", "steps" => []},
        completed_step_refs: ["step-1"],
        pending_artifact_refs: ["candidate-1"]
      })

    assert {:ok, original} = AgentRun.new(attrs)
    assert {:ok, snapshot} = snapshot(original, [], :delivery)
    refute Map.has_key?(snapshot.run_record, :run_policy)

    record =
      struct!(
        NovelPersistence.Schemas.AgentRunRecord,
        Map.drop(snapshot.run_record, [:author_turn])
      )

    assert {:ok, restored} = AgentRunPersistence.restore_run(record)
    assert restored.run_id == original.run_id
    assert restored.run_mode == :durable
    assert restored.long_run_task_ref == "task-restore"
    assert restored.origin_turn_ref == "original-author-turn"
    assert restored.goal == original.goal
    assert restored.authority_scope == scope
    assert restored.budget == budget
    assert restored.consumed_budget == consumed
    assert restored.plan == original.plan
    assert restored.plan_version == 2
    assert restored.completed_step_refs == ["step-1"]
    assert restored.pending_artifact_refs == ["candidate-1"]
    assert restored.status == :awaiting_author
    refute Map.has_key?(restored, :policy)

    assert {:error, ["authority_scope.allowed_tools must not be empty"]} =
             AgentRunPersistence.restore_run(%{record | authority_scope: %{}})
  end

  test "durable checkpoint 版本唯一真源在持久层契约（写入侧与恢复校验侧同源）" do
    # AuthoringCheckpoint 的恢复校验与 AgentRunPersistence 的写入都读
    # AuthoringSessionLog.task_checkpoint_version/0；任一侧独立升版会让所有恢复
    # 静默失败（checkpoint_version_mismatch），因此这里锁定唯一来源。
    assert AgentRunPersistence.checkpoint_version() ==
             NovelPersistence.AuthoringSessionLog.task_checkpoint_version()
  end

  defp snapshot(run, events, mode, opts \\ []) do
    AgentRunPersistence.snapshot(
      run,
      %{events: events, event_sequence: length(events), stage_state: %{}},
      mode,
      opts
    )
  end

  defp run do
    %AgentRun{
      run_id: "run_projection",
      workspace_id: "work_projection",
      work_id: "work_projection",
      session_id: "session_projection",
      parent_turn_ref: "turn_projection",
      origin_frame_ref: "frame_projection",
      profile_ref: "conversation_turn_v1",
      goal: %{text: "投影", version: 1},
      status: :running,
      phase: :executing,
      authority_scope: %{production_write: false, allowed_tools: []}
    }
  end

  defp event(type, sequence) do
    %AgentEvent{
      event_id: "evt_#{sequence}",
      run_ref: "run_projection",
      sequence: sequence,
      event_type: type,
      visibility: :author,
      summary: "摘要",
      reason_codes: [],
      refs: [],
      payload: %{"visible" => "ok", turn_result: %{secret: true}},
      emitted_at: nil
    }
  end
end

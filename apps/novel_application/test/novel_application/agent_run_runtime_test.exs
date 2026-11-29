defmodule NovelApplication.AgentRunRuntimeTest do
  use ExUnit.Case, async: false
  alias NovelCommon.RequestIR.Projection

  alias Ecto.Adapters.SQL
  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.ReadonlyBatchContext
  alias NovelApplication.AgentRunService
  alias NovelApplication.AuthoringCheckpoint
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TestAuthoringSessionFixtures
  alias NovelCommon.Contracts.ProviderEvent
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.Contracts.ProviderRun
  alias NovelCommon.RequestIR
  alias NovelDomain.AgentNextStepDecision
  alias NovelDomain.AgentObservation
  alias NovelDomain.AgentStep
  alias NovelPersistence.AgentRunLog
  alias NovelPersistence.LongRunTaskLog
  alias NovelPersistence.Repo

  @author_text "先看角色阵容，再设计反派"

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    :ok
  end

  test "同一用户输入并发重传只启动一个运行，完成后回执不重新执行" do
    enable_delivery_persistence()
    attrs = delivery_run_attrs()
    parent = self()

    step = fn run, sequence ->
      send(parent, {:delivery_step, run.run_id, self()})

      receive do
        :continue -> :ok
      end

      {:ok,
       %{
         step: step_struct(run.run_id, sequence, "delivery-step"),
         turn_result: %{
           turn_id: run.parent_turn_ref,
           assistant_message: %{text: "已处理原文"},
           status: "completed",
           adoption_state: %{pending: [], resolved: []}
         }
       }}
    end

    opts = [
      next_step_planner: sequential_steps([step]),
      interaction_input: %{text: @author_text}
    ]

    NovelApplication.TestAgentEventRelay.subscribe(
      attrs.work_id,
      attrs.session_id,
      nil,
      event_forward(parent)
    )

    tasks =
      for _ <- 1..4,
          do:
            Task.async(fn ->
              AgentRunService.start_bounded(Map.put(attrs, :run_id, unique_run_id()), opts)
            end)

    ids =
      Enum.map(tasks, fn task ->
        {:ok, id} = Task.await(task)
        id
      end)

    assert [id] = Enum.uniq(ids)
    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(id)
    assert_receive {:delivery_step, ^id, pid}
    refute_receive {:delivery_step, _, _}

    assert {:ok, %{state: %{runtime_live?: true, run: %{status: :running}}}} =
             AgentRunService.message_receipt(id, attrs.work_id, attrs.session_id)

    send(pid, :continue)
    assert_receive {:agent_event, :run_completed, _}, 2000

    assert {:ok, ^id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 Map.put(attrs, :run_id, unique_run_id()),
                 event_forward(parent)
               ),
               opts
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(id)

    assert {:ok, receipt} = AgentRunService.message_receipt(id, attrs.work_id, attrs.session_id)
    assert receipt.state.run.status == :completed
    assert [%{"assistant_message" => %{"text" => "已处理原文"}}] = receipt.turn_results
    refute_receive {:delivery_step, _, _}

    assert {:error, :input_identity_conflict} =
             AgentRunService.start_bounded(
               attrs,
               Keyword.put(opts, :interaction_input, %{text: "覆盖原文"})
             )

    assert {:error, :input_identity_conflict} =
             AgentRunService.start_bounded(
               attrs,
               Keyword.put(opts, :interaction_input, %{
                 text: @author_text,
                 generate_micro_plan: true
               })
             )

    assert {:error, :received_input_not_found} =
             AgentRunService.message_receipt(id, "other-work", attrs.session_id)
  end

  test "失败 step 保留 canonical transcript 与真实 provider 计数" do
    run_id = unique_run_id()

    transcript =
      AuthoringTranscript.new(
        transcript_identity(run_id),
        base_text: "仅生成待作者审阅的候选",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "先看角色阵容，再设计反派"
      )

    planner = fn run, _sequence, _snapshot ->
      for _ <- 1..2, do: NovelApplication.TestProviderFactFixtures.record_dispatched_fixture!(run)
      {:error, :writer_failed, %{judgment_transcript: transcript}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(self())
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _}, 2000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.consumed_budget.provider_calls == 2
    assert state.stage_state.judgment_transcript == transcript

    task = LongRunTaskLog.get(state.run.long_run_task_ref)

    assert TestAuthoringSessionFixtures.persisted_transcript(run_id).messages ==
             transcript.messages

    assert task.checkpoint_data["agent_run"]["checkpoint_version"] == 3
    assert task.checkpoint_data["agent_run"]["authoring_segment_ref"]["run_id"] == run_id
    refute Map.has_key?(task.checkpoint_data, "authoring_transcript")
  end

  test "执行失败仍合并前序规划与工具的独立调用预算" do
    run_id = unique_run_id()

    step = fn run, _sequence, snapshot ->
      assert :ok =
               snapshot.tool_admission.([
                 %{ref: "fixture:#{run.current_step_ref}", tool_name: "fixture_action"}
               ])

      NovelApplication.TestProviderFactFixtures.record_dispatched_fixture!(run, :other)
      {:error, :writer_failed}
    end

    planner = fn run, sequence, _snapshot ->
      for _ <- 1..2, do: NovelApplication.TestProviderFactFixtures.record_dispatched_fixture!(run)
      {:execute, step, test_execute_decision(run, sequence), %{}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(self())
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _}, 2000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.consumed_budget.provider_calls == 3
    assert state.run.consumed_budget.tool_calls == 1
  end

  @tag :authoring_meta
  test "规划后的会话先交给执行步骤，并保留步骤产生的更新历史" do
    parent = self()
    run_id = unique_run_id()

    planned =
      AuthoringTranscript.new(transcript_identity(run_id),
        base_text: "计划只作建议",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "  作者原话\n"
      )

    latest =
      AuthoringTranscript.append_scope_update(
        planned,
        %{work_id: planned.run.work_id, context: %{progress: "实际步骤已完成。"}},
        %{"scope_revision" => 1, "change_reason" => "step_completed"},
        [],
        []
      )

    step = fn run, sequence, snapshot ->
      send(parent, {:execution_transcript, snapshot.stage_state[:judgment_transcript]})

      {:ok,
       %{
         step: step_struct(run.run_id, sequence, "canonical-step"),
         stage_state: %{judgment_transcript: latest},
         loop_status: :completed
       }}
    end

    planner = fn run, sequence, _snapshot ->
      for _ <- 1..2, do: NovelApplication.TestProviderFactFixtures.record_dispatched_fixture!(run)
      {:execute, step, test_execute_decision(run, sequence), %{judgment_transcript: planned}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:execution_transcript, ^planned}, 2000
    assert_receive {:agent_event, :run_completed, _}, 2000
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.stage_state.judgment_transcript == latest
    assert state.run.consumed_budget.provider_calls == 2

    restored = TestAuthoringSessionFixtures.persisted_transcript(run_id)
    assert restored.messages == latest.messages
  end

  @tag :authoring_meta
  test "规划后的失败或直接终局也持久保存已发生的会话" do
    for mode <- [:step_failure, :complete] do
      run_id = unique_run_id()

      transcript =
        AuthoringTranscript.new(transcript_identity(run_id),
          base_text: "计划只作建议",
          author_turn_ref: "input:runtime:#{run_id}",
          author_text: "作者目标"
        )

      meta = %{judgment_transcript: transcript}

      planner = fn run, sequence, _snapshot ->
        for _ <- 1..2,
            do: NovelApplication.TestProviderFactFixtures.record_dispatched_fixture!(run)

        case mode do
          :step_failure ->
            {:execute, fn _, _, _ -> {:error, :step_rejected} end,
             test_execute_decision(run, sequence), meta}

          :complete ->
            {:complete, test_complete_decision(run, sequence), meta}
        end
      end

      assert {:ok, ^run_id} =
               AgentRunService.start_durable(
                 NovelApplication.TestAgentEventRelay.observe(
                   base_run(run_id),
                   event_forward(self())
                 ),
                 next_step_planner: planner
               )

      _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

      terminal = if mode == :complete, do: :run_completed, else: :run_failed
      assert_receive {:agent_event, ^terminal, _}, 2000
      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.stage_state[:judgment_transcript] == transcript
      assert state.run.consumed_budget.provider_calls == 2

      assert TestAuthoringSessionFixtures.persisted_transcript(run_id).messages != []

      task = LongRunTaskLog.get(state.run.long_run_task_ref)
      assert task.checkpoint_data["agent_run"]["checkpoint_version"] == 3
      refute Map.has_key?(task.checkpoint_data, "authoring_transcript")
    end
  end

  test "显式压缩写入 durable checkpoint 并保持恢复请求语义" do
    run_id = unique_run_id()

    transcript =
      AuthoringTranscript.new(
        transcript_identity(run_id),
        base_text: "仅生成待作者审阅的候选",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "先看角色阵容，再设计反派"
      )
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block("read_character", %{}, "compact-call")
      ])
      |> AuthoringTranscript.append_observation("compact-call", %{
        status: "ok",
        source_refs: [%{ref: "work:work_1", version: 1}],
        versions: %{"work:work_1" => 1},
        content: %{role: "主角"}
      })
      |> with_recent_compaction_turn(run_id)

    planner = fn _run, _sequence, _snapshot ->
      {:error, :paused_for_compaction, %{judgment_transcript: transcript}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(self())
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _}, 2000

    # 作者显式压缩：只表达整理意图，范围/证据/摘要由 canonical 事实派生。
    assert {:ok, receipt} = AgentRunService.compact_transcript(run_id)

    assert %{
             compacted: true,
             covered_counts: %{tool_exchanges: 1, scope_updates: 0, discussion_messages: 0}
           } = receipt

    assert receipt.summary =~ "1 项已完成操作"
    assert [_ | _] = receipt.omissions

    # 同一作者动作再次触发是幂等回执，不重复追加 checkpoint、不报错。
    assert {:ok, %{compacted: false, reason: :nothing_to_compact}} =
             AgentRunService.compact_transcript(run_id)

    assert {:ok, state} = AgentRunService.state(run_id)
    task = LongRunTaskLog.get(state.run.long_run_task_ref)
    restored = TestAuthoringSessionFixtures.persisted_transcript(run_id)
    assert task.checkpoint_data["agent_run"]["authoring_segment_ref"]["run_id"] == run_id
    refute Map.has_key?(task.checkpoint_data, "authoring_transcript")

    assert Enum.reject(restored.messages, &(&1.role == "checkpoint")) == transcript.messages
    assert List.last(restored.messages).role == "checkpoint"

    in_memory = state.stage_state[:judgment_transcript]
    assert {:ok, before_ir} = AuthoringTranscript.to_request_ir(in_memory)
    assert {:ok, after_ir} = AuthoringTranscript.to_request_ir(restored)

    assert Projection.project(before_ir, "chat_completions") ==
             Projection.project(after_ir, "chat_completions")

    assert inspect(restored.messages) =~ "compact-call"
    assert {:ok, body} = Projection.project(after_ir, "chat_completions")
    refute Enum.any?(body.messages, &(&1.role == "tool" and &1.tool_call_id == "compact-call"))
    assert Enum.count(body.messages, &(&1.role == "tool")) == 4
  end

  test "durable 压缩持久失败不确认成功，也不推进内存历史" do
    for failure <- [:missing_task, :rejected_checkpoint] do
      run_id = unique_run_id()

      # 会话级 call_id 唯一（CP3）：同一测试内多轮 run 复用固定 call_id 会让会话视图
      # 出现重复交换，压缩/投影判定不再成立。
      failure_call_id = "compact-failure-call-" <> run_id

      transcript =
        AuthoringTranscript.new(transcript_identity(run_id),
          base_text: "作者保留最终裁决",
          author_turn_ref: "input:runtime:#{run_id}",
          author_text: "核对角色"
        )
        |> AuthoringTranscript.append_assistant("", [
          RequestIR.tool_call_block("read_character", %{}, failure_call_id)
        ])
        |> AuthoringTranscript.append_observation(failure_call_id, %{
          status: "ok",
          source_refs: [],
          content: %{summary: "已读取角色"}
        })
        |> with_recent_compaction_turn(run_id)

      planner = fn _run, _sequence, _snapshot ->
        {:error, :paused_for_compaction, %{judgment_transcript: transcript}}
      end

      assert {:ok, ^run_id} =
               AgentRunService.start_durable(
                 NovelApplication.TestAgentEventRelay.observe(
                   base_run(run_id),
                   event_forward(self())
                 ),
                 next_step_planner: planner
               )

      _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

      assert_receive {:agent_event, :run_failed, _}, 2000
      assert {:ok, before_state} = AgentRunService.state(run_id)
      task = LongRunTaskLog.get(before_state.run.long_run_task_ref)

      case failure do
        :missing_task ->
          Repo.delete!(task)

        :rejected_checkpoint ->
          SQL.query!(Repo, """
          CREATE TEMP TRIGGER reject_b71_checkpoint BEFORE INSERT ON authoring_session_messages
          WHEN NEW.role = 'checkpoint'
          BEGIN SELECT RAISE(ABORT, 'private history unavailable'); END
          """)
      end

      before_segment = TestAuthoringSessionFixtures.persisted_segment(run_id)

      try do
        assert {:error, :checkpoint_persistence_failed} =
                 AgentRunService.compact_transcript(run_id)

        assert {:ok, after_state} = AgentRunService.state(run_id)
        assert after_state.stage_state == before_state.stage_state

        assert TestAuthoringSessionFixtures.persisted_segment(run_id) == before_segment

        if failure == :rejected_checkpoint do
          assert LongRunTaskLog.get(task.id).checkpoint_data == task.checkpoint_data
        end
      after
        if failure == :rejected_checkpoint do
          SQL.query!(Repo, "DROP TRIGGER reject_b71_checkpoint")
        end
      end
    end
  end

  test "失败或进程失活后的重传只返回旧事实，不重建 bounded run" do
    enable_delivery_persistence()

    for outcome <- [:failed, :dead] do
      attrs = delivery_run_attrs()
      parent = self()

      step = fn _run, _sequence ->
        send(parent, {:delivery_started, self()})

        if outcome == :dead do
          receive do
            :never -> :ok
          end
        end

        {:error, :delivery_test_failure}
      end

      opts = [
        next_step_planner: sequential_steps([step]),
        interaction_input: %{text: @author_text}
      ]

      assert {:ok, id} =
               AgentRunService.start_bounded(
                 NovelApplication.TestAgentEventRelay.observe(attrs, event_forward(parent)),
                 opts
               )

      _run_pid = NovelApplication.TestAgentRunCleanup.register_run(id)

      assert_receive {:delivery_started, _}

      if outcome == :failed do
        assert_receive {:agent_event, :run_failed, _}, 2000
      else
        assert {:ok, %{run: %{status: :running}}} = AgentRunService.state(id)
        [{pid, _}] = Registry.lookup(NovelApplication.AgentRunRegistry, id)
        DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, pid)
      end

      assert {:ok, ^id} =
               AgentRunService.start_bounded(
                 NovelApplication.TestAgentEventRelay.observe(
                   Map.put(attrs, :run_id, unique_run_id()),
                   event_forward(parent)
                 ),
                 opts
               )

      # 重传只返回旧事实，不重建 run；这里没有新 run 可登记（:dead 场景旧 pid 已终止）。
      assert {:ok, receipt} = AgentRunService.message_receipt(id, attrs.work_id, attrs.session_id)

      if outcome == :failed,
        do: assert(receipt.state.run.status == :failed),
        else: assert(receipt.state.runtime_live? == false)

      refute_receive {:delivery_started, _}
    end
  end

  test "引导输入的并发重传只推进一次目标版本，失活后仍返回原引导回执" do
    enable_delivery_persistence()
    attrs = delivery_run_attrs()
    parent = self()

    step = fn _run, _sequence ->
      send(parent, {:steer_delivery_waiting, self()})

      receive do
        :never -> :ok
      end
    end

    {:ok, id} =
      AgentRunService.start_bounded(attrs,
        next_step_planner: sequential_steps([step]),
        interaction_input: %{text: @author_text}
      )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(id)
    assert_receive {:steer_delivery_waiting, _}

    submission = %{
      work_id: attrs.work_id,
      session_id: attrs.session_id,
      run_id: id,
      turn_id: "steer-submission-1",
      text: "保留原结构，增加心理描写",
      expected_goal_version: 1
    }

    assert {:ok, before} = AgentRunService.state(id)
    persisted = AgentRunLog.get_run(id)
    events = AgentRunLog.list_events(id)

    Repo.query!("""
    CREATE TRIGGER reject_steer_commit BEFORE UPDATE ON agent_runs
    WHEN NEW.goal_version = 2
    BEGIN SELECT RAISE(ABORT, 'steer event unavailable'); END
    """)

    try do
      assert {:error, :checkpoint_persistence_failed} =
               AgentRunService.steer_submission(submission)

      assert {:ok, ^before} = AgentRunService.state(id)
      assert AgentRunLog.get_run(id) == persisted
      assert AgentRunLog.list_events(id) == events

      assert is_nil(
               NovelPersistence.InteractionLifecycle.submission_input(
                 attrs.work_id,
                 attrs.session_id,
                 submission.turn_id
               )
             )
    after
      Repo.query!("DROP TRIGGER reject_steer_commit")
    end

    tasks = for _ <- 1..3, do: Task.async(fn -> AgentRunService.steer_submission(submission) end)

    for task <- tasks do
      assert {:ok, receipt} = Task.await(task)
      assert receipt.input.content["goal_version"] == 2
      assert receipt.input.content["submission_id"] == submission.turn_id
      assert receipt.input.turn_id == "#{attrs.parent_turn_ref}:steer:2"
    end

    assert {:ok, %{run: %{goal: %{version: 2}}}} = AgentRunService.state(id)

    assert {:error, :input_identity_conflict} =
             AgentRunService.steer_submission(%{submission | text: "另一要求"})

    assert {:error, :input_identity_conflict} =
             AgentRunService.steer_submission(%{submission | expected_goal_version: 2})

    [{pid, _}] = Registry.lookup(NovelApplication.AgentRunRegistry, id)
    DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, pid)
    assert {:ok, receipt} = AgentRunService.steer_submission(submission)
    assert receipt.state.runtime_live? == false
    assert receipt.input.content["goal_version"] == 2
  end

  # B31 CP1 Q03：expected_goal_version 冲突 → 可解释错误，不推进 goal、不写 steer。
  test "steer 必须绑定目标版本，版本冲突不推进，合法重传只读原回执" do
    enable_delivery_persistence()
    attrs = delivery_run_attrs()
    parent = self()

    step = fn _run, _sequence ->
      send(parent, :steer_version_waiting)

      receive do
        :never -> :ok
      end
    end

    {:ok, id} =
      AgentRunService.start_bounded(attrs,
        next_step_planner: sequential_steps([step]),
        interaction_input: %{text: @author_text}
      )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(id)
    assert_receive :steer_version_waiting

    base = %{
      work_id: attrs.work_id,
      session_id: attrs.session_id,
      run_id: id,
      text: "保留结构，补充心理描写"
    }

    assert {:error, {:goal_version_conflict, 1, 99}} =
             AgentRunService.steer_submission(
               Map.merge(base, %{turn_id: "steer-conflict-1", expected_goal_version: 99})
             )

    # 冲突不推进、不改文本；同 turn_id 仍可后续正常使用
    assert {:ok, %{run: run}} = AgentRunService.state(id)
    assert run.goal.version == 1
    assert run.goal.text == attrs.goal.text

    assert {:ok, receipt} =
             AgentRunService.steer_submission(
               Map.merge(base, %{turn_id: "steer-conflict-1", expected_goal_version: 1})
             )

    assert receipt.input.content["goal_version"] == 2

    # 已推进后再用旧版本 → 冲突且不再推进
    assert {:error, {:goal_version_conflict, 2, 1}} =
             AgentRunService.steer_submission(
               Map.merge(base, %{turn_id: "steer-conflict-2", expected_goal_version: 1})
             )

    assert {:ok, %{run: %{goal: %{version: 2}}}} = AgentRunService.state(id)

    assert {:error, :invalid_expected_goal_version} =
             AgentRunService.steer_submission(
               Map.merge(base, %{turn_id: "steer-missing-version"})
             )

    assert {:ok, repeated} =
             AgentRunService.steer_submission(
               Map.merge(base, %{turn_id: "steer-conflict-1", expected_goal_version: 1})
             )

    assert repeated.input.content["goal_version"] == 2

    assert {:error, :input_identity_conflict} =
             AgentRunService.steer_submission(
               Map.merge(base, %{turn_id: "steer-conflict-1", expected_goal_version: 2})
             )

    assert {:ok, %{run: %{goal: %{version: 2}}}} = AgentRunService.state(id)
    [{pid, _}] = Registry.lookup(NovelApplication.AgentRunRegistry, id)
    DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, pid)
  end

  defp enable_delivery_persistence do
    prior = Application.get_env(:novel_web, :persistence, [])

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(prior, :inject_real_persistence, true)
    )

    on_exit(fn -> Application.put_env(:novel_web, :persistence, prior) end)
  end

  defp delivery_run_attrs do
    {:ok, work} = NovelPersistence.WorkRepo.create(%{title: "消息投递"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.create(%{work_id: work.id})

    base_run(unique_run_id())
    |> Map.merge(%{
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      parent_turn_ref: "message-#{unique_run_id()}",
      trigger: %{kind: "user_message"}
    })
  end

  test "bounded runtime executes supervised step and emits author-safe events" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [observation(run_id, sequence)],
         artifact_refs: ["as_#{sequence}"]
       }}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event, :run_started, "AgentRun 已启动。"}
    assert_receive {:agent_event, :plan_drafted, "执行测试步骤 1。"}
    assert_receive {:agent_event, :exploration_observed, "第 1 步观察。"}
    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :completed
    assert run.phase == :stopped
    assert run.completed_step_refs == ["step_1"]
    assert run.pending_artifact_refs == ["as_1"]
  end

  test "bounded reconnect rebinds the same live run without replaying its planner" do
    parent = self()
    run_id = unique_run_id()
    work_id = "work_reconnect_#{run_id}"
    session_id = "session_reconnect_#{run_id}"

    blocking_step = fn _run, sequence ->
      send(parent, {:bounded_reconnect_step_started, sequence, self()})

      receive do
        :release_reconnected_step -> :ok
      after
        2_000 -> :ok
      end

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [observation(run_id, sequence)]
       }}
    end

    run_attrs =
      base_run(run_id)
      |> Map.put(:work_id, work_id)
      |> Map.put(:workspace_id, work_id)
      |> Map.put(:session_id, session_id)

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(run_attrs,
               next_step_planner: sequential_steps([blocking_step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:bounded_reconnect_step_started, 1, step_pid}, 1_000
    on_exit(fn -> send(step_pid, :release_reconnected_step) end)

    NovelApplication.TestAgentEventRelay.subscribe(
      work_id,
      session_id,
      nil,
      event_forward(parent)
    )

    assert {:ok, [reconnected]} =
             AgentRunService.reconnect_bounded(work_id, session_id)

    assert reconnected.run.run_id == run_id
    assert reconnected.run.status == :running
    assert reconnected.recovered?
    assert reconnected.runtime_live?
    refute_receive {:bounded_reconnect_step_started, 1, _other_pid}, 20

    send(step_pid, :release_reconnected_step)
    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}, 1_000
  end

  test "author adoption notification removes pending ref, flags stage_state, and emits artifact_resolved (M0)" do
    parent = self()
    run_id = unique_run_id()

    artifact_step = fn _run, sequence ->
      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [observation(run_id, sequence)],
         artifact_refs: ["as_author_settle"]
       }}
    end

    blocking_step = fn _run, sequence ->
      send(parent, {:blocking_step_started, sequence, self()})

      receive do
        :release_step -> :ok
      after
        2_000 -> :ok
      end

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [observation(run_id, sequence)]
       }}
    end

    planner = fn run, sequence, snapshot ->
      case sequence do
        1 ->
          {:execute, fn r, s, _snap -> artifact_step.(r, s) end,
           test_execute_decision(run, sequence), %{provider_call_count: 0}}

        2 ->
          {:execute, fn r, s, _snap -> blocking_step.(r, s) end,
           test_execute_decision(run, sequence), %{provider_call_count: 0}}

        _ ->
          send(parent, {:final_snapshot, snapshot})
          {:complete, test_complete_decision(run, sequence), %{provider_call_count: 0}}
      end
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    # 步 2 阻塞窗口内作者采纳候选（真实竞态形态：run 仍在执行中）。
    assert_receive {:blocking_step_started, 2, step_pid}, 1_000
    assert :ok = AgentRunService.notify_artifact_resolved(run_id, "as_author_settle")
    assert_receive {:agent_event, :artifact_resolved, "作者已采纳本轮候选。"}, 1_000
    send(step_pid, :release_step)

    assert_receive {:agent_event, :run_completed, _}, 2_000
    assert_receive {:final_snapshot, snapshot}, 500

    # 旗标进 stage_state（单候选 flow 据此在迭代边界收束）
    assert snapshot.stage_state.author_adopted_refs == ["as_author_settle"]

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    # 作者已采纳的候选不再是 run 的 pending
    assert run.pending_artifact_refs == []
  end

  test "plan_revised is emitted only from a failed plan_holds evaluation and consumes replan budget" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_replanned"),
         observations: [],
         loop_status: :completed
       }}
    end

    planner = fn run, sequence, _snapshot ->
      {:execute, step, replan_decision(run, sequence), %{provider_call_count: 0}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward_full(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event_full, :plan_revised, event}, 500
    assert "agent_plan_revised" in event.reason_codes
    assert event.payload.evaluation_of_last.plan_holds == false
    assert event.payload.evaluation_of_last.new_constraint == "测试前提不成立。"
    assert event.payload.revision_reason == "测试前提不成立。"
    assert event.payload.plan_revision.plan_version == 2

    assert_receive {:agent_event_full, :run_completed, _event}, 500

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.plan_version == 2
    assert run.consumed_budget.replans == 1
  end

  test "bounded runtime persists run, step and author-safe event records" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence, snapshot ->
      assert :ok =
               snapshot.tool_admission.([%{ref: "tq_#{sequence}", tool_name: "character_roster"}])

      send(parent, {:step_started, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{run_id}_#{sequence}"),
         observations: [observation(run_id, sequence)],
         artifact_refs: ["as_#{sequence}"],
         turn_result: %{turn_id: "turn-agent-#{sequence}"},
         provider_call_count: 0
       }}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}, 500

    persisted_run =
      wait_for(fn ->
        case AgentRunLog.get_run(run_id) do
          %{status: "completed", phase: "stopped"} = run -> run
          _other -> nil
        end
      end)

    assert persisted_run.consumed_budget["steps"] == 1
    assert persisted_run.consumed_budget["tool_calls"] == 1
    assert persisted_run.completed_step_refs == ["step_#{run_id}_1"]
    assert persisted_run.pending_artifact_refs == ["as_1"]

    assert [%{decision_ref: "decision_1", tool_result_ref: "tr_1"}] =
             AgentRunLog.list_steps(run_id)

    event_types = AgentRunLog.list_events(run_id) |> Enum.map(& &1.event_type)
    assert "run_started" in event_types
    assert "plan_drafted" in event_types
    assert "exploration_observed" in event_types
    assert "artifact_created" in event_types
    assert "run_completed" in event_types

    artifact_event =
      AgentRunLog.list_events(run_id) |> Enum.find(&(&1.event_type == "artifact_created"))

    refute Map.has_key?(artifact_event.payload || %{}, "turn_result")
  end

  test "profile routing provider failure settles author-safe: sanitized run_failed + safe fallback TurnResult (ADR-0024 S7)" do
    parent = self()

    execution = %Execution{
      purpose: :conversation,
      execute_fn: fn _prompt -> provider_activity_error_result() end
    }

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "路由期 provider 失败也必须作者安全",
          workspace_id: "ws-route-error",
          work_id: "work-route-error",
          session_id: "session-route-error",
          turn_id: "turn-route-error"
        },
        nil,
        execution
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward_full(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    events = collect_full_events_until(:run_failed, 1_000)
    failed = List.last(events)

    # ① 失败调用的 provider 事实仍进入 developer 投影（provider_started / provider_error）
    assert Enum.any?(
             events,
             &(&1.event_type == :provider_progress and "provider_started" in &1.reason_codes)
           )

    assert Enum.any?(
             events,
             &(&1.event_type == :provider_progress and "provider_error" in &1.reason_codes)
           )

    # ② 作者可见摘要只用系统结构词，原始 provider 载荷不进任何事件（N-NARR/47 红线）
    assert failed.summary == "模型调用失败，本轮运行已安全停止。"
    assert "provider_error" in failed.reason_codes
    refute inspect(events) =~ "raw provider failure payload"
    refute inspect(events) =~ "raw_prompt"

    # ③ S7（ADR-0024 #121）：失败终局携带安全兜底 TurnResult——run 停了必须有下文
    turn_result = failed.payload.turn_result
    assert turn_result.assistant_message.text =~ "无法连接到创作引擎"
    assert turn_result.assistant_message.text =~ "没有创建待采纳内容"
    assert turn_result.phase == "failed"

    # B13b BB-4（ADR-0006 #2）：run 失败兜底 = failed_recoverable；run 级 status 仍 :failed。
    assert turn_result.status == "failed_recoverable"

    assert turn_result.truthfulness == %{
             tool_called: false,
             artifact_adopted: false,
             production_write_performed: false
           }

    assert turn_result.agent_run.status == :failed
    assert turn_result.agent_run.profile_ref == "judgment_loop_v1"
  end

  test "run_failed and provider error JSONL share source turn correlation" do
    parent = self()
    old_enabled = Application.get_env(:novel_telemetry, :log_jsonl_enabled)
    old_dir = Application.get_env(:novel_telemetry, :log_jsonl_dir)

    dir =
      Path.join(System.tmp_dir!(), "agent-run-failed-log-#{System.unique_integer([:positive])}")

    Application.put_env(:novel_telemetry, :log_jsonl_enabled, true)
    Application.put_env(:novel_telemetry, :log_jsonl_dir, dir)

    on_exit(fn ->
      if is_nil(old_enabled),
        do: Application.delete_env(:novel_telemetry, :log_jsonl_enabled),
        else: Application.put_env(:novel_telemetry, :log_jsonl_enabled, old_enabled)

      if is_nil(old_dir),
        do: Application.delete_env(:novel_telemetry, :log_jsonl_dir),
        else: Application.put_env(:novel_telemetry, :log_jsonl_dir, old_dir)

      File.rm_rf!(dir)
    end)

    execution = %Execution{
      purpose: :conversation,
      execute_fn: fn _prompt -> provider_activity_error_result() end
    }

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "失败日志必须关联源输入",
          workspace_id: "ws-run-failed-join",
          work_id: "work-run-failed-join",
          session_id: "session-run-failed-join",
          turn_id: "turn-run-failed-join"
        },
        nil,
        execution
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward_full(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    events = collect_full_events_until(:run_failed, 1_000)
    failed = List.last(events)
    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

    records =
      wait_for(fn ->
        case File.read(path) do
          {:ok, content} ->
            decoded = content |> String.split("\n", trim: true) |> Enum.map(&Jason.decode!/1)

            if Enum.any?(decoded, &(&1["event"] == "agent_run.run_failed.error")),
              do: decoded,
              else: nil

          _ ->
            nil
        end
      end)

    failed_log = Enum.find(records, &(&1["event"] == "agent_run.run_failed.error"))
    assert failed_log["workspace_id"] == "ws-run-failed-join"
    assert failed_log["work_id"] == "work-run-failed-join"
    assert failed_log["session_id"] == "session-run-failed-join"
    assert failed_log["turn_id"] == "turn-run-failed-join"
    assert failed_log["run_id"] == failed.payload.turn_result.agent_run.run_id
  end

  test "provider generation timeout settles with structural reason code and author-safe fallback" do
    parent = self()

    execution = %Execution{
      purpose: :conversation,
      execute_fn: fn _prompt -> provider_activity_timeout_result(:stream_interrupted) end
    }

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        %{
          text: "长调用输出中断也必须作者安全",
          workspace_id: "ws-timeout-error",
          work_id: "work-timeout-error",
          session_id: "session-timeout-error",
          turn_id: "turn-timeout-error"
        },
        nil,
        execution
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward_full(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    events = collect_full_events_until(:run_failed, 1_000)
    failed = List.last(events)

    # B22：超时按"哪一层没有进展"给出可检索 reason code；摘要用结构事实。
    assert failed.summary =~ "中途中断"
    assert "provider_error" in failed.reason_codes
    assert "provider_timeout_stream_interrupted" in failed.reason_codes
    refute inspect(events) =~ "raw provider timeout payload"

    turn_result = failed.payload.turn_result
    assert turn_result.assistant_message.text =~ "中途中断"
    assert turn_result.assistant_message.text =~ "没有创建待采纳内容"
    refute turn_result.assistant_message.text =~ "raw provider timeout payload"
    assert turn_result.phase == "failed"
  end

  test "修订工具失败保留实际调用事实和可查 trace，不伪装成未调用" do
    parent = self()
    attrs = delivery_run_attrs()

    step = fn _run, _sequence ->
      {:error, {:pending_artifact_execution_failed, "world_building", "trace-revision-failed"}}
    end

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 attrs,
                 event_forward_with_payload(parent)
               ),
               next_step_planner: sequential_steps([step]),
               interaction_input: %{text: @author_text}
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _, %{turn_result: result}}, 2000
    assert result.truthfulness.tool_called
    assert result.truthfulness.tool_name == "world_building"
    refute result.truthfulness.production_write_performed
    assert result.trace_summary.trace_ref == "trace-revision-failed"
    assert result.assistant_message.text =~ "本次没有改变原稿"
    assert {:ok, %{run: %{status: :failed}}} = AgentRunService.state(run_id)
  end

  test "pause is cooperative and stops before next step" do
    parent = self()
    run_id = unique_run_id()

    slow_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      Process.sleep(80)

      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    fast_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([slow_step, fast_step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert :ok = AgentRunService.pause(run_id)

    assert_receive {:agent_event, :interrupt_requested, "正在请求暂停。"}
    assert_receive {:agent_event, :run_paused, "AgentRun 已暂停。"}, 500
    refute_receive {:step_started, 2}, 120

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :paused
    assert run.phase == :stopped
    assert run.completed_step_refs == ["step_1"]
  end

  test "resume from paused continues the same run in place" do
    parent = self()
    run_id = unique_run_id()

    slow_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      Process.sleep(80)
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    fast_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([slow_step, fast_step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert :ok = AgentRunService.pause(run_id)
    assert_receive {:agent_event, :run_paused, "AgentRun 已暂停。"}, 500
    assert {:ok, before} = AgentRunService.state(run_id)
    events = AgentRunLog.list_events(run_id)

    Repo.query!("""
    CREATE TRIGGER reject_resume_commit BEFORE INSERT ON agent_events
    WHEN NEW.event_type = 'run_resumed'
    BEGIN SELECT RAISE(ABORT, 'resume unavailable'); END
    """)

    try do
      assert {:error, :checkpoint_persistence_failed} = AgentRunService.resume(run_id)
      assert {:ok, ^before} = AgentRunService.state(run_id)
      assert AgentRunLog.get_run(run_id).status == "paused"
      assert AgentRunLog.list_events(run_id) == events
      refute_receive {:step_started, 2}, 30
      refute_receive {:agent_event, :run_resumed, _}, 30
    after
      Repo.query!("DROP TRIGGER reject_resume_commit")
    end

    assert :ok = AgentRunService.resume(run_id)

    assert_receive {:agent_event, :run_resumed, "AgentRun 已恢复。"}, 500
    assert_receive {:step_started, 2}, 500
    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}, 500

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :completed
    assert run.completed_step_refs == ["step_1", "step_2"]
  end

  # DS03：awaiting_author 是缺作者输入的决策点。裸 resume 必须被结构化拒绝且
  # 不重放旧 settled 判断；空白 steer 同样不得进入判断循环。
  test "awaiting-author run refuses bare resume and blank steer with structured reasons" do
    parent = self()
    run_id = unique_run_id()

    planner = fn run, sequence, _snapshot ->
      if run.goal.version == 1 do
        {:ok, decision} =
          AgentNextStepDecision.new(%{
            decision_id: "and_#{run.run_id}_#{sequence}_await_author",
            run_ref: run.run_id,
            sequence: sequence,
            decision_type: :await_author,
            summary: "请补充具体扩写方向。",
            reason_codes: ["test_await_author"]
          })

        {:await_author, decision, %{provider_call_count: 0}}
      else
        {:complete, test_complete_decision(run, sequence), %{provider_call_count: 0}}
      end
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :awaiting_author, "请补充具体扩写方向。"}, 500

    assert {:error, :awaiting_author_requires_input} = AgentRunService.resume(run_id)
    assert {:error, :steer_requires_text} = AgentRunService.steer(run_id, "   ")

    refute_receive {:agent_event, :run_resumed, _}, 120
    refute_receive {:agent_event, :plan_adjusted, _}, 10

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
    assert run.goal.version == 1
  end

  test "cancel during an active step requests provider execution cancellation" do
    parent = self()
    run_id = unique_run_id()

    slow_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      Process.sleep(120)
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward_full(parent)
               ),
               next_step_planner: sequential_steps([slow_step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert :ok = AgentRunService.cancel(run_id)

    assert_receive {:agent_event_full, :interrupt_requested, interrupt_event}, 500
    assert "provider_execution_cancel_requested" in interrupt_event.reason_codes
    assert interrupt_event.payload.cancel_strategy == :provider_execution_cancel
    assert interrupt_event.payload.supports_cancellation == true
    assert interrupt_event.payload.current_task_active == true

    assert {:ok, %{run: cancelling_run, current_task?: true}} = AgentRunService.state(run_id)
    assert cancelling_run.status == :cancelling
    assert cancelling_run.interrupt_state.status == :cancel_requested

    assert_receive {:agent_event_full, :run_cancelled, cancelled_event}, 500
    assert "provider_execution_cancelled" in cancelled_event.reason_codes

    assert {:ok, %{run: cancelled_run, current_task?: false}} = AgentRunService.state(run_id)
    assert cancelled_run.status == :cancelled
    assert cancelled_run.phase == :stopped
  end

  test "budget stops the run before starting another step" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    attrs =
      Map.put(base_run(run_id), :budget, %{
        max_steps: 1,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1
      })

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward(parent)),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event, :awaiting_author, "AgentRun 已达到预算上限。"}, 500
    refute_receive {:step_started, 2}, 80

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
    assert run.completed_step_refs == ["step_1"]
  end

  test "B91 a drafted plan cannot grant additional execution resources" do
    parent = self()
    run_id = unique_run_id()

    grant = %{
      max_steps: 1,
      max_tool_calls: 4,
      max_provider_calls: 3,
      max_replans: 1,
      max_pending_artifacts: 3
    }

    plan = %{
      plan_id: "ap_#{run_id}",
      run_ref: run_id,
      version: 2,
      goal_version: 1,
      steps:
        for(
          n <- 1..7,
          do: %{
            step_id: "planned_#{n}",
            kind: :act,
            status: :pending,
            description: "计划步骤 #{n}",
            target_tool_ref: "character_design"
          }
        )
    }

    first = fn _run, sequence ->
      send(parent, {:b91_plan_step, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [],
         run_patch: %{plan: plan, plan_ref: plan.plan_id, plan_version: 2}
       }}
    end

    second = fn _run, sequence ->
      send(parent, {:b91_plan_step, sequence})
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    attrs = Map.put(base_run(run_id), :budget, grant)

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward_full(parent)),
               next_step_planner: sequential_steps([first, second])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:b91_plan_step, 1}, 500
    assert_receive {:agent_event_full, :awaiting_author, event}, 1000
    assert "budget_exhausted" in event.reason_codes
    refute_receive {:b91_plan_step, 2}, 80
    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.budget == grant
    assert run.plan_version == 2
    assert length(run.plan.steps) == 7
    assert run.status == :awaiting_author
  end

  test "pending artifact budget waits for author before executing an extra candidate step" do
    parent = self()
    run_id = unique_run_id()

    first_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [],
         artifact_refs: ["as_first_candidate"]
       }}
    end

    second_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    planner = fn run, sequence, _snapshot ->
      step_fun = if sequence == 1, do: first_step, else: second_step

      decision = %{
        test_execute_decision(run, sequence)
        | target_tool_ref: "character_design",
          write_intent: :tentative
      }

      {:execute, step_fun, decision, %{provider_call_count: 0}}
    end

    attrs =
      Map.put(base_run(run_id), :budget, %{
        max_steps: 5,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1,
        max_pending_artifacts: 1
      })

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward_full(parent)),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event_full, :plan_drafted, first_plan}, 500
    assert first_plan.summary == "执行测试步骤 1。"

    assert_receive {:agent_event_full, :evaluation_made, first_evaluation}, 500
    assert "test_sequential_step" in first_evaluation.reason_codes

    assert_receive {:agent_event_full, :plan_drafted, second_plan}, 500
    assert second_plan.summary == "执行测试步骤 2。"

    assert_receive {:agent_event_full, :evaluation_made, backstop_event}, 500
    assert "candidate_budget_exhausted" in backstop_event.reason_codes
    assert "model_requested_extra_candidate" in backstop_event.reason_codes
    assert backstop_event.payload.loop_decision_type == :await_author

    assert_receive {:agent_event_full, :awaiting_author, waiting_event}, 500
    assert "candidate_budget_exhausted" in waiting_event.reason_codes
    refute_receive {:agent_event_full, :run_completed, _}, 30
    refute_receive {:step_started, 2}, 80

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
    assert run.phase == :stopped
    assert run.completed_step_refs == ["step_1"]
    assert run.pending_artifact_refs == ["as_first_candidate"]
    assert run.consumed_budget.steps == 1
  end

  test "durable runtime links LongRunTask and checkpoints active state" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{step: step_struct(run_id, sequence, "step_#{run_id}_#{sequence}"), observations: []}}
    end

    attrs =
      base_run(run_id)
      |> Map.put(:work_revision, 7)
      |> Map.put(:target_revision_ref, "draft:target:1")
      |> Map.put(:target_revision, 3)
      |> Map.put(:budget, %{
        max_steps: 1,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1
      })

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward(parent)),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event, :awaiting_author, "AgentRun 已达到预算上限。"}, 500

    persisted_run =
      wait_for(fn ->
        case AgentRunLog.get_run(run_id) do
          %{status: "awaiting_author", run_mode: "durable"} = run -> run
          _other -> nil
        end
      end)

    assert is_binary(persisted_run.long_run_task_ref)

    task = LongRunTaskLog.get(persisted_run.long_run_task_ref)
    assert task.status == "PAUSED"
    assert task.phase == "CHECKPOINT"
    assert task.completed_unit_refs == ["step_#{run_id}_1"]
    assert task.checkpoint_data["agent_run"]["run_id"] == run_id
    assert task.checkpoint_data["agent_run"]["status"] == "awaiting_author"
    assert task.checkpoint_data["agent_run"]["work_revision"] == 7
    assert task.checkpoint_data["agent_run"]["target_revision_ref"] == "draft:target:1"
    assert task.checkpoint_data["agent_run"]["target_revision"] == 3

    assert {:ok, [recovered]} = AgentRunService.recover_durable("work_1", "sess_1")
    assert recovered.runtime_live? == true
    assert recovered.run.long_run_task_ref == task.id
    assert "runtime_live" in recovered.recovery_event.reason_codes
  end

  test "G8 durable checkpoint restores canonical transcript without provider replay" do
    parent = self()
    run_id = unique_run_id()

    transcript =
      AuthoringTranscript.new(
        transcript_identity(run_id),
        base_text: "稳定创作协议",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "读取事实后停止探索",
        tools: []
      )
      |> AuthoringTranscript.append_scope_update(
        %{
          work_id: transcript_identity(run_id).work_id,
          operation: %{exploration: %{allowed: true}}
        },
        %{
          "scope_revision" => 1
        },
        [],
        []
      )
      |> AuthoringTranscript.append_provider_result(%{
        content: "先读取。",
        tool_calls: [%{id: "call-1", name: "chapter_read", arguments: %{"offset" => 0}}]
      })
      |> AuthoringTranscript.append_observation("call-1", %{
        status: "ok",
        source_refs: [%{ref: "chapter:1", version: 2}],
        content: %{summary: "第一页"}
      })
      |> AuthoringTranscript.append_scope_update(
        %{
          work_id: transcript_identity(run_id).work_id,
          operation: %{exploration: %{allowed: false}}
        },
        %{
          "scope_revision" => 2
        },
        [],
        []
      )

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, original_body} = Projection.project(ir, "chat_completions")

    step = fn _run, sequence ->
      send(parent, {:g8_step, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{run_id}_#{sequence}"),
         observations: [],
         stage_state: %{judgment_transcript: transcript}
       }}
    end

    attrs =
      base_run(run_id)
      |> Map.put(:budget, %{
        max_steps: 1,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1
      })

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward(parent)),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:g8_step, 1}
    assert_receive {:agent_event, :awaiting_author, "AgentRun 已达到预算上限。"}, 500
    assert %{long_run_task_ref: task_ref} = AgentRunLog.get_run(run_id)
    assert is_binary(task_ref)

    persisted_task =
      wait_for(fn ->
        with %{status: "PAUSED"} = task <- LongRunTaskLog.get(task_ref),
             {:ok, %{messages: [_ | _]}} <-
               NovelPersistence.AuthoringSessionLog.fetch_run_segment(run_id) do
          task
        else
          _ -> nil
        end
      end)

    assert persisted_task.checkpoint_data["agent_run"]["authoring_segment_ref"]["run_id"] ==
             run_id

    refute Map.has_key?(persisted_task.checkpoint_data, "authoring_transcript")

    [{pid, _}] = Registry.lookup(NovelApplication.AgentRunRegistry, run_id)

    # 持久 checkpoint 可见不代表 Server 后续命令已退出；先同步到真正安全点。
    assert %{current_task?: false, run: %{status: :awaiting_author}} =
             NovelApplication.AgentRunServer.state(pid)

    assert :ok = DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, pid)

    assert {:ok, [recovered]} = AgentRunService.recover_durable("work_1", "sess_1")
    assert recovered.runtime_live? == false
    assert recovered.authoring_transcript

    assert {:ok, restored_ir} =
             AuthoringTranscript.to_request_ir(recovered.authoring_transcript)

    assert Projection.project(restored_ir, "chat_completions") ==
             {:ok, original_body}

    assert %{
             content: %{
               "work_id" => "work_1",
               "operation" => %{"exploration" => %{"allowed" => false}}
             },
             versions: %{"scope_revision" => 2},
             source_refs: []
           } = AuthoringTranscript.current_scope(recovered.authoring_transcript)

    checkpoint = LongRunTaskLog.get(task_ref).checkpoint_data
    refute inspect(checkpoint) =~ "prompt_override"
    refute_received :provider_called
  end

  test "durable recovery keeps private checkpoint internal while recovery event exposes public facts only" do
    run_id = unique_run_id()
    marker = "B71_PRIVATE_CHECKPOINT_#{System.unique_integer([:positive, :monotonic])}"
    work_id = "work_private_checkpoint_#{run_id}"
    session_id = "session_private_checkpoint_#{run_id}"

    transcript =
      AuthoringTranscript.new(
        %{
          run_id: run_id,
          workspace_id: work_id,
          work_id: work_id,
          session_id: session_id,
          parent_turn_ref: "turn_private_checkpoint_#{run_id}"
        },
        base_text: "稳定创作协议",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "读取事实后继续",
        tools: []
      )
      |> AuthoringTranscript.append_provider_result(%{
        content: "作者可见正文",
        provider_state: %{"reasoning_content" => marker}
      })

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: work_id,
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "隐私边界恢复任务",
        scope_ref: work_id,
        created_by: "agent_run",
        parent_turn_ref: "turn_private_checkpoint_#{run_id}",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        completed_unit_refs: ["step_private_checkpoint_1"],
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "checkpoint_version" => 3,
            "authoring_segment_ref" => %{
              "run_id" => run_id,
              "version" => NovelApplication.AuthoringCheckpoint.format_version()
            },
            "completed_step_refs" => ["step_private_checkpoint_1"]
          },
          "progress" => 50,
          "step" => "私有检查点",
          "private_prompt" => "PROMPT_#{marker}",
          "private_reasoning" => marker
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      work_id: work_id,
      session_id: session_id,
      parent_turn_ref: "turn_private_checkpoint_#{run_id}",
      completed_step_refs: ["step_private_checkpoint_1"],
      canonical_transcript: transcript
    })

    assert {:ok, [recovered]} = AgentRunService.recover_durable(work_id, session_id)
    assert recovered.runtime_live? == false
    assert recovered.authoring_transcript
    assert recovered.long_run_task.checkpoint_data["private_reasoning"] == marker

    assert recovered.long_run_task.checkpoint_data["agent_run"]["authoring_segment_ref"][
             "run_id"
           ] ==
             run_id

    persisted = LongRunTaskLog.get(task.id)
    assert persisted.checkpoint_data["private_reasoning"] == marker
    refute Map.has_key?(persisted.checkpoint_data, "authoring_transcript")
    assert inspect(TestAuthoringSessionFixtures.persisted_transcript(run_id)) =~ marker

    event = recovered.recovery_event
    assert event.event_type == :run_resumed
    assert event.payload.long_run_task_ref == task.id
    assert event.payload.runtime_live == false
    refute Map.has_key?(event.payload, :checkpoint_data)
    refute Map.has_key?(event.payload, "checkpoint_data")
    refute inspect(event.payload) =~ marker

    [persisted_event] = AgentRunLog.list_events(run_id)
    assert persisted_event.payload["long_run_task_ref"] == task.id
    assert persisted_event.payload["runtime_live"] == false
    refute Map.has_key?(persisted_event.payload, "checkpoint_data")
    refute inspect(persisted_event.payload) =~ marker
  end

  test "durable live recovery marks stale when requested goal version changed" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{step: step_struct(run_id, sequence, "step_#{run_id}_#{sequence}"), observations: []}}
    end

    attrs =
      base_run(run_id)
      |> Map.put(:work_id, "work_goal_version_stale")
      |> Map.put(:session_id, "session_goal_version_stale")
      |> Map.put(:parent_turn_ref, "turn_goal_version_stale")
      |> Map.put(:origin_frame_ref, "frame_goal_version_stale")
      |> Map.put(:budget, %{
        max_steps: 1,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1
      })

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward(parent)),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event, :awaiting_author, "AgentRun 已达到预算上限。"}, 500

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_goal_version_stale",
               "session_goal_version_stale",
               goal_version: 2
             )

    assert recovered.runtime_live? == true
    assert recovered.run.status == :awaiting_author
    assert recovered.long_run_task.checkpoint_data["stale_resume"] == true
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "goal_version_mismatch"
    assert recovered.long_run_task.checkpoint_data["step"] == "恢复目标版本已变化，等待作者确认"
    assert "runtime_live" in recovered.recovery_event.reason_codes
    assert "stale_resume" in recovered.recovery_event.reason_codes
    assert "goal_version_mismatch" in recovered.recovery_event.reason_codes

    assert AgentRunLog.get_run(run_id).failure_ref == "goal_version_mismatch"
  end

  test "durable live recovery marks stale when joined session changed" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{step: step_struct(run_id, sequence, "step_#{run_id}_#{sequence}"), observations: []}}
    end

    attrs =
      base_run(run_id)
      |> Map.put(:work_id, "work_live_session_stale")
      |> Map.put(:session_id, "session_live_original")
      |> Map.put(:parent_turn_ref, "turn_live_session_stale")
      |> Map.put(:origin_frame_ref, "frame_live_session_stale")
      |> Map.put(:budget, %{
        max_steps: 1,
        max_tool_calls: 4,
        max_provider_calls: 3,
        max_replans: 1
      })

    assert {:ok, ^run_id} =
             AgentRunService.start_durable(
               NovelApplication.TestAgentEventRelay.observe(attrs, event_forward(parent)),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:agent_event, :awaiting_author, "AgentRun 已达到预算上限。"}, 500

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_live_session_stale",
               "session_live_after_reload"
             )

    assert recovered.runtime_live? == true
    assert recovered.run.status == :awaiting_author
    assert recovered.run.session_id == "session_live_original"
    assert recovered.long_run_task.checkpoint_data["stale_resume"] == true
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "session_ref_mismatch"
    assert recovered.long_run_task.checkpoint_data["step"] == "恢复目标会话与运行记录不一致，等待作者确认"
    assert "runtime_live" in recovered.recovery_event.reason_codes
    assert "stale_resume" in recovered.recovery_event.reason_codes
    assert "session_ref_mismatch" in recovered.recovery_event.reason_codes

    assert AgentRunLog.get_run(run_id).failure_ref == "session_ref_mismatch"
  end

  test "durable checkpoint recovery waits for author when runtime is not live" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_stale",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复长任务",
        scope_ref: "work_stale",
        created_by: "agent_run",
        parent_turn_ref: "turn_stale",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "completed_step_refs" => ["step_stale_1"],
            "checkpoint_version" => 3
          },
          "progress" => 50,
          "step" => "AgentRun 检查点"
        }
      })

    assert {:ok, _record} =
             AgentRunLog.upsert_run(%{
               id: run_id,
               workspace_id: "ws_stale",
               work_id: "work_stale",
               session_id: "session_stale",
               parent_turn_ref: "turn_stale",
               origin_frame_ref: "frame_stale",
               run_mode: "durable",
               profile_ref: "character_design_with_context_v1",
               status: "running",
               phase: "executing",
               goal: %{"text" => "恢复长任务", "version" => 1},
               goal_version: 1,
               plan: %{},
               run_policy: %{"allowed_tool_refs" => ["character_roster"]},
               authority_scope: %{
                 "production_write" => false,
                 "allowed_tools" => ["character_roster"]
               },
               budget: %{
                 "max_steps" => 2,
                 "max_tool_calls" => 2,
                 "max_provider_calls" => 1,
                 "max_replans" => 1
               },
               consumed_budget: %{
                 "steps" => 1,
                 "tool_calls" => 1,
                 "provider_calls" => 0,
                 "replans" => 0
               },
               completed_step_refs: ["step_stale_1"],
               interrupt_state: %{"status" => "none"},
               long_run_task_ref: task.id
             })

    assert {:ok, [recovered]} = AgentRunService.recover_durable("work_stale", "session_stale")
    assert recovered.runtime_live? == false
    assert recovered.run.status == :awaiting_author
    assert recovered.long_run_task.checkpoint_data["stale_resume"] == true
    assert "stale_resume" in recovered.recovery_event.reason_codes
    assert "runtime_not_live" in recovered.recovery_event.reason_codes

    assert AgentRunLog.get_run(run_id).failure_ref == "durable_runtime_not_live"
  end

  test "durable checkpoint recovery marks stale when checkpoint version is missing" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_checkpoint_version_missing",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复旧格式长任务",
        scope_ref: "work_checkpoint_version_missing",
        created_by: "agent_run",
        parent_turn_ref: "turn_checkpoint_version_missing",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "completed_step_refs" => ["step_checkpoint_version_missing_1"]
          },
          "progress" => 50,
          "step" => "旧格式 AgentRun 检查点"
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      work_id: "work_checkpoint_version_missing",
      session_id: "session_checkpoint_version_missing",
      parent_turn_ref: "turn_checkpoint_version_missing",
      completed_step_refs: ["step_checkpoint_version_missing_1"]
    })

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_checkpoint_version_missing",
               "session_checkpoint_version_missing"
             )

    assert recovered.run.status == :awaiting_author
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "checkpoint_version_missing"
    assert recovered.long_run_task.checkpoint_data["step"] == "恢复检查点缺少版本信息，等待作者确认"
    assert "checkpoint_version_missing" in recovered.recovery_event.reason_codes
    assert AgentRunLog.get_run(run_id).failure_ref == "checkpoint_version_missing"
  end

  test "durable checkpoint recovery marks stale when checkpoint version mismatches runtime contract" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_checkpoint_version_mismatch",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复未来格式长任务",
        scope_ref: "work_checkpoint_version_mismatch",
        created_by: "agent_run",
        parent_turn_ref: "turn_checkpoint_version_mismatch",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "completed_step_refs" => ["step_checkpoint_version_mismatch_1"],
            "checkpoint_version" => 999
          },
          "progress" => 50,
          "step" => "未来格式 AgentRun 检查点"
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      work_id: "work_checkpoint_version_mismatch",
      session_id: "session_checkpoint_version_mismatch",
      parent_turn_ref: "turn_checkpoint_version_mismatch",
      completed_step_refs: ["step_checkpoint_version_mismatch_1"]
    })

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_checkpoint_version_mismatch",
               "session_checkpoint_version_mismatch"
             )

    assert recovered.run.status == :awaiting_author

    assert recovered.long_run_task.checkpoint_data["stale_reason"] ==
             "checkpoint_version_mismatch"

    assert recovered.long_run_task.checkpoint_data["step"] == "恢复检查点版本与当前运行语义不一致，等待作者确认"
    assert "checkpoint_version_mismatch" in recovered.recovery_event.reason_codes
    assert AgentRunLog.get_run(run_id).failure_ref == "checkpoint_version_mismatch"
  end

  test "durable checkpoint recovery marks stale when work revision changed" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_revision_changed",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复作品版本已变化的长任务",
        scope_ref: "work_revision_changed",
        created_by: "agent_run",
        parent_turn_ref: "turn_work_revision_changed",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "work_revision" => 1,
            "completed_step_refs" => ["step_work_revision_changed_1"],
            "checkpoint_version" => 3
          },
          "progress" => 50,
          "step" => "AgentRun 检查点"
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      work_id: "work_revision_changed",
      session_id: "session_work_revision_changed",
      parent_turn_ref: "turn_work_revision_changed",
      completed_step_refs: ["step_work_revision_changed_1"]
    })

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_revision_changed",
               "session_work_revision_changed",
               work_revision: 2
             )

    assert recovered.run.status == :awaiting_author
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "work_revision_mismatch"
    assert recovered.long_run_task.checkpoint_data["step"] == "恢复时作品事实版本已变化，等待作者确认"
    assert "work_revision_mismatch" in recovered.recovery_event.reason_codes
    assert AgentRunLog.get_run(run_id).failure_ref == "work_revision_mismatch"
  end

  test "durable checkpoint recovery marks stale when target revision changed" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_target_revision_changed",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复目标版本已变化的长任务",
        scope_ref: "work_target_revision_changed",
        created_by: "agent_run",
        parent_turn_ref: "turn_target_revision_changed",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "target_revision_ref" => "draft:target:revision",
            "target_revision" => 4,
            "completed_step_refs" => ["step_target_revision_changed_1"],
            "checkpoint_version" => 3
          },
          "progress" => 50,
          "step" => "AgentRun 检查点"
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      work_id: "work_target_revision_changed",
      session_id: "session_target_revision_changed",
      parent_turn_ref: "turn_target_revision_changed",
      completed_step_refs: ["step_target_revision_changed_1"]
    })

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_target_revision_changed",
               "session_target_revision_changed",
               target_revision: 5
             )

    assert recovered.run.status == :awaiting_author
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "target_revision_mismatch"
    assert recovered.long_run_task.checkpoint_data["step"] == "恢复目标版本已变化，等待作者确认"
    assert "target_revision_mismatch" in recovered.recovery_event.reason_codes
    assert AgentRunLog.get_run(run_id).failure_ref == "target_revision_mismatch"
  end

  test "durable checkpoint recovery marks stale when target ref is missing" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_target_missing",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复目标已不存在的长任务",
        scope_ref: "work_target_missing",
        created_by: "agent_run",
        parent_turn_ref: "turn_target_missing",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "target_revision_ref" => "draft:target:missing",
            "target_revision" => 1,
            "completed_step_refs" => ["step_target_missing_1"],
            "checkpoint_version" => 3
          },
          "progress" => 50,
          "step" => "AgentRun 检查点"
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      work_id: "work_target_missing",
      session_id: "session_target_missing",
      parent_turn_ref: "turn_target_missing",
      completed_step_refs: ["step_target_missing_1"]
    })

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable(
               "work_target_missing",
               "session_target_missing",
               target_ref_exists?: false
             )

    assert recovered.run.status == :awaiting_author
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "target_ref_missing"
    assert recovered.long_run_task.checkpoint_data["step"] == "恢复目标已不存在，等待作者确认"
    assert "target_ref_missing" in recovered.recovery_event.reason_codes
    assert AgentRunLog.get_run(run_id).failure_ref == "target_ref_missing"
  end

  test "durable recovery falls back to active work run when joined session changed" do
    run_id = unique_run_id()

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: "work_session_changed",
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "恢复长任务",
        scope_ref: "work_session_changed",
        created_by: "agent_run",
        parent_turn_ref: "turn_session_changed",
        checkpoint_policy_ref: "agent_run_step_checkpoint_v1",
        completed_unit_refs: ["step_session_changed_1"],
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "completed_step_refs" => ["step_session_changed_1"],
            "checkpoint_version" => 3
          },
          "progress" => 50,
          "step" => "AgentRun 检查点"
        }
      })

    assert {:ok, _record} =
             AgentRunLog.upsert_run(%{
               id: run_id,
               workspace_id: "work_session_changed",
               work_id: "work_session_changed",
               session_id: "session_original",
               parent_turn_ref: "turn_session_changed",
               origin_frame_ref: "frame_session_changed",
               run_mode: "durable",
               profile_ref: "character_design_with_context_v1",
               status: "awaiting_author",
               phase: "stopped",
               goal: %{"text" => "恢复长任务", "version" => 1},
               goal_version: 1,
               plan: %{},
               run_policy: %{"allowed_tool_refs" => ["character_roster"]},
               authority_scope: %{
                 "production_write" => false,
                 "allowed_tools" => ["character_roster"]
               },
               budget: %{
                 "max_steps" => 2,
                 "max_tool_calls" => 2,
                 "max_provider_calls" => 1,
                 "max_replans" => 1
               },
               consumed_budget: %{
                 "steps" => 1,
                 "tool_calls" => 1,
                 "provider_calls" => 0,
                 "replans" => 0
               },
               completed_step_refs: ["step_session_changed_1"],
               interrupt_state: %{"status" => "none"},
               long_run_task_ref: task.id
             })

    assert {:ok, [recovered]} =
             AgentRunService.recover_durable("work_session_changed", "session_after_reload")

    assert recovered.runtime_live? == false
    assert recovered.run.session_id == "session_original"
    assert recovered.run.long_run_task_ref == task.id
    assert recovered.long_run_task.checkpoint_data["stale_resume"] == true
    assert recovered.long_run_task.checkpoint_data["stale_reason"] == "session_ref_mismatch"
    assert "durable_recovered" in recovered.recovery_event.reason_codes
    assert "runtime_not_live" in recovered.recovery_event.reason_codes
    assert "session_ref_mismatch" in recovered.recovery_event.reason_codes
  end

  test "no-progress policy stops repeated step signatures" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [],
         progress_signature: "same-tool:same-input"
       }}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert_receive {:step_started, 2}
    assert_receive {:agent_event, :awaiting_author, "AgentRun 未取得新进展，已停止等待作者回复。"}, 500
    refute_receive {:agent_event, :run_completed, _}, 80

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
    assert run.completed_step_refs == ["step_1", "step_2"]
  end

  # B28 T4 R10：no_progress 停等不能只留泛化句——必须由最后可用观察派生出
  # 「缺什么 / 为何不能执行 / 可做什么」的作者可见具体澄清；零候选、零写入不变。
  test "no-progress stop derives specific author clarification from the last exploration" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [
           exploration_observation(run_id, "第一章", "target_not_found", %{chapter_count: 0})
         ],
         progress_signature: "same-exploration:chapter_read:第一章"
       }}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward_full(parent)
               ),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event_full, :awaiting_author, event}, 800

    refute event.summary == "AgentRun 未取得新进展，已停止等待作者回复。"
    assert event.summary =~ "第一章"
    assert event.summary =~ "当前还没有任何章节或正文"
    assert event.summary =~ "下一步"
    assert "no_progress" in event.reason_codes
    assert "no_progress_repeated_exploration" in event.reason_codes
    assert event.payload.clarification_source == "last_exploration_observation"
    assert event.payload.observation_tool == "chapter_read"
    assert event.payload.observation_outcome == "target_not_found"

    assert {:ok, %{run: run, final_turn_result: nil}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
    assert run.pending_artifact_refs == []
    refute_receive {:agent_event, :artifact_created, _}, 80
  end

  test "no-progress stop with a non-exploration observation keeps the honest generic summary" do
    parent = self()
    run_id = unique_run_id()

    step = fn _run, sequence ->
      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [observation(run_id, sequence)],
         progress_signature: "same-tool:same-input"
       }}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([step, step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :awaiting_author, "AgentRun 未取得新进展，已停止等待作者回复。"}, 800
    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
  end

  test "steer resumes an awaiting-author run without creating a second run" do
    parent = self()
    run_id = unique_run_id()

    planner = fn run, sequence, _snapshot ->
      if run.goal.version == 1 do
        {:ok, decision} =
          AgentNextStepDecision.new(%{
            decision_id: "and_#{run.run_id}_#{sequence}_await_author",
            run_ref: run.run_id,
            sequence: sequence,
            decision_type: :await_author,
            summary: "请补充具体扩写方向。",
            reason_codes: ["test_await_author"]
          })

        {:await_author, decision, %{provider_call_count: 0}}
      else
        send(parent, {:resumed_goal, run.run_id, run.goal})
        {:complete, test_complete_decision(run, sequence), %{provider_call_count: 0}}
      end
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :awaiting_author, "请补充具体扩写方向。"}, 500
    assert {:ok, %{run: awaiting_run}} = AgentRunService.state(run_id)
    assert awaiting_run.status == :awaiting_author

    assert {:ok, _} = AgentRunService.steer(run_id, "直接在现有正文基础上扩写，保持情节不变")

    assert_receive {:agent_event, :plan_adjusted, "已收到新的创作方向。"}, 500
    assert_receive {:agent_event, :run_resumed, "已收到调整，正在按新方向继续。"}, 500
    assert_receive {:resumed_goal, ^run_id, resumed_goal}, 500
    assert resumed_goal.text == "直接在现有正文基础上扩写，保持情节不变"
    assert resumed_goal.version == 2
    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}, 500

    assert {:ok, %{run: completed_run}} = AgentRunService.state(run_id)
    assert completed_run.run_id == run_id
    assert completed_run.status == :completed
  end

  # B23 CP5：plan_exhausted_without_completion 停等后，作者显式 steer 必须在同一
  # run 内追加一次有界 replan/provider/tool 预算（同 writer_timeout 做法），
  # 让作者给出方向后能真正重试一次；不新建 run、不自动重试。
  test "author steer after plan-exhausted awaiting grants one bounded retry budget (B23 CP5)" do
    parent = self()
    run_id = unique_run_id()

    planner = fn run, sequence, _snapshot ->
      if run.goal.version == 1 do
        {:ok, decision} =
          AgentNextStepDecision.new(%{
            decision_id: "and_#{run.run_id}_#{sequence}_plan_exhausted",
            run_ref: run.run_id,
            sequence: sequence,
            decision_type: :await_author,
            summary: "计划步骤已走完，但目标产出尚未完成。",
            reason_codes: ["plan_exhausted_without_completion"]
          })

        {:await_author, decision, %{provider_call_count: 0}}
      else
        send(parent, {:retry_observed, run.run_id, run.budget})
        {:complete, test_complete_decision(run, sequence), %{provider_call_count: 0}}
      end
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward_full(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event_full, :awaiting_author, awaiting_event}, 500
    assert "plan_exhausted_without_completion" in awaiting_event.reason_codes

    assert {:ok, %{run: awaiting_run}} =
             wait_for(fn ->
               case AgentRunService.state(run_id) do
                 {:ok, %{run: %{status: :awaiting_author}}} = state -> state
                 _other -> nil
               end
             end)

    assert {:ok, _receipt} =
             AgentRunService.steer(run_id, "按已核对结果先出方案：直接产出角色设计候选。")

    # grant 留痕：LogEmit app JSONL + developer AgentEvent（budget_expanded）。
    assert_receive {:agent_event_full, :budget_expanded, grant_event}, 500
    assert "steer_budget_granted" in grant_event.reason_codes
    assert grant_event.visibility == :developer

    assert_receive {:retry_observed, ^run_id, retry_budget}, 500

    assert retry_budget.max_replans == awaiting_run.budget.max_replans + 1
    assert retry_budget.max_provider_calls == awaiting_run.budget.max_provider_calls + 3
    assert retry_budget.max_tool_calls == awaiting_run.budget.max_tool_calls + 1

    assert_receive {:agent_event_full, :run_completed, _event}, 500

    assert {:ok, %{run: completed_run}} = AgentRunService.state(run_id)
    assert completed_run.run_id == run_id
    assert completed_run.status == :completed
  end

  # B23 CP5 边界：只有最近一次 awaiting 理由含 plan_exhausted_without_completion 才
  # 追加重试预算；其它停等理由（如通用 await_author）的作者 steer 不改变预算。
  test "author steer without plan-exhausted reason does not grant retry budget (B23 CP5)" do
    parent = self()
    run_id = unique_run_id()

    planner = fn run, sequence, _snapshot ->
      if run.goal.version == 1 do
        {:ok, decision} =
          AgentNextStepDecision.new(%{
            decision_id: "and_#{run.run_id}_#{sequence}_await_author",
            run_ref: run.run_id,
            sequence: sequence,
            decision_type: :await_author,
            summary: "请补充具体方向。",
            reason_codes: ["test_await_author"]
          })

        {:await_author, decision, %{provider_call_count: 0}}
      else
        send(parent, {:budget_after_plain_steer, run.budget})
        {:complete, test_complete_decision(run, sequence), %{provider_call_count: 0}}
      end
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward_full(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event_full, :awaiting_author, _}, 500

    assert {:ok, %{run: awaiting_run}} =
             wait_for(fn ->
               case AgentRunService.state(run_id) do
                 {:ok, %{run: %{status: :awaiting_author}}} = state -> state
                 _other -> nil
               end
             end)

    assert {:ok, _receipt} = AgentRunService.steer(run_id, "补充方向：先梳理线索。")

    assert_receive {:budget_after_plain_steer, budget}, 500
    assert budget.max_replans == awaiting_run.budget.max_replans
    assert budget.max_provider_calls == awaiting_run.budget.max_provider_calls
    assert budget.max_tool_calls == awaiting_run.budget.max_tool_calls

    assert_receive {:agent_event_full, :run_completed, _}, 500
  end

  test "steer updates run goal without pretending to complete the active step" do
    parent = self()
    run_id = unique_run_id()

    slow_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      Process.sleep(80)
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(parent)
               ),
               next_step_planner: sequential_steps([slow_step])
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert {:ok, _} = AgentRunService.steer(run_id, "改成更冷静的反派")

    assert_receive {:agent_event, :plan_adjusted, "已收到新的创作方向。"}
    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.goal.text == "改成更冷静的反派"
    assert run.goal.version == 2
    assert Map.get(run.goal, :source_ref) == "#{base_run(run_id).parent_turn_ref}:steer:2"
    assert run.interrupt_state.status == :steer_requested

    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}, 500
    assert {:ok, %{run: completed_run}} = AgentRunService.state(run_id)
    assert completed_run.status == :completed
  end

  test "steer promotes the next plan event into a single plan_revised event" do
    parent = self()
    run_id = unique_run_id()

    slow_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})
      Process.sleep(40)
      {:ok, %{step: step_struct(run_id, sequence, "step_#{sequence}"), observations: []}}
    end

    final_step = fn _run, sequence ->
      send(parent, {:step_started, sequence})

      {:ok,
       %{
         step: step_struct(run_id, sequence, "step_#{sequence}"),
         observations: [],
         loop_status: :completed
       }}
    end

    planner = fn run, sequence, _snapshot ->
      step_fun = if sequence == 1, do: slow_step, else: final_step
      opts = if sequence == 2, do: [narrative_source: true], else: []

      {:execute, wrap_test_step(step_fun, 2), test_execute_decision(run, sequence, opts),
       %{provider_call_count: 0}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward_full(parent)
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:step_started, 1}
    assert {:ok, _} = AgentRunService.steer(run_id, "改成更冷静的反派")

    assert_receive {:agent_event_full, :plan_adjusted, _event}, 500
    assert_receive {:agent_event_full, :plan_revised, event}, 500

    assert "agent_plan_revised" in event.reason_codes
    assert "steer_replan" in event.reason_codes
    refute "agent_plan_drafted" in event.reason_codes
    assert event.payload.evaluation_of_last.plan_holds == false
    assert event.payload.evaluation_of_last.new_constraint == "改成更冷静的反派"
    assert event.payload.plan_revision.plan_version == 2
    assert event.payload.plan_revision.revision_reason == event.summary

    assert_receive {:step_started, 2}
    assert_receive {:agent_event_full, :run_completed, _event}, 500

    assert {:ok, %{run: completed_run}} = AgentRunService.state(run_id)
    assert completed_run.status == :completed
    assert completed_run.goal.version == 2
    assert completed_run.plan_version == 2
    assert completed_run.consumed_budget.replans == 1
    assert completed_run.interrupt_state.status == :none
  end

  test "character design flow reads roster then emits tentative artifact event" do
    parent = self()

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        %{
          text: "先看看现有角色阵容，然后设计一个反派",
          workspace_id: "ws-flow",
          work_id: "work-flow",
          session_id: "session-flow",
          turn_id: "turn-flow",
          character_reader: fn "work-flow" -> [] end
        },
        nil,
        native_artifact_provider([single_item("agent-antagonist")])
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward_with_payload(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :exploration_observed, "当前作品暂未读取到已确认角色。", _payload},
                   500

    assert_receive {:agent_event, :artifact_created, "已生成待采纳候选。", payload}, 500

    turn_result = payload.turn_result
    assert %{pending: [%{artifact_id: artifact_id}]} = turn_result.adoption_state
    assert is_binary(artifact_id)

    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。", %{}}, 500

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :completed
    assert run.pending_artifact_refs == [artifact_id]
    # CP2b：机械计划 0 调用，仅 design writer 1 调用。
    assert run.consumed_budget.provider_calls == 1
  end

  test "readonly batch profile reads multiple sources without provider calls or artifacts" do
    parent = self()

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :readonly_batch_context,
        %{
          text: "请只读批量读取作品上下文、角色档案和规则档案，不要写入作品。",
          workspace_id: "ws-readonly-batch",
          work_id: "work-readonly-batch",
          session_id: "session-readonly-batch",
          turn_id: "turn-readonly-batch",
          readonly_readers: %{
            work_profile: fn -> %{title: "只读作品", status: "DRAFT"} end,
            characters: fn -> [%{name: "林澈"}] end,
            rules: fn -> [%{title: "不能写入"}] end,
            stats: fn -> %{characters: 1, rules: 1} end
          }
        },
        nil,
        readonly_batch_provider()
      )

    assert spec.run_attrs.profile_ref == "readonly_batch_context_v1"
    assert spec.run_attrs.authority_scope.production_write == false
    assert spec.run_attrs.budget.max_provider_calls == 7
    assert is_function(spec.next_step_planner, 3)

    assert_raise ArgumentError, "readonly_batch_context_v1 requires next_step_planner/1", fn ->
      ReadonlyBatchContext.steps(%{})
    end

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward_full(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event_full, :run_started, _}, 500

    plan_event =
      :plan_drafted
      |> collect_full_events_until(500)
      |> List.last()

    assert [
             %{target_tool_ref: "readonly_batch"},
             %{target_tool_ref: "readonly_batch"}
           ] = plan_event.payload.plan_steps

    batch_item_events =
      for _ <- 1..4 do
        assert_receive {:agent_event_full, :tool_completed, event}, 500
        event
      end

    assert Enum.all?(batch_item_events, &("readonly_batch_item_read" in &1.reason_codes))
    assert Enum.all?(batch_item_events, &(get_in(&1.payload, [:production_write]) == false))

    assert_receive {:agent_event_full, :turn_result_ready, turn_event}, 500
    assert get_in(turn_event.payload.turn_result, [:trace_summary, :readonly_batch]) == true
    assert get_in(turn_event.payload.turn_result, [:trace_summary, :production_write]) == false

    assert get_in(turn_event.payload.turn_result, [
             :trace_summary,
             :replay_policy,
             :recall_provider
           ]) ==
             false

    assert_receive {:agent_event_full, :run_completed, _}, 500

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :completed
    assert run.consumed_budget.provider_calls == 1
    assert run.consumed_budget.tool_calls == 4
    assert run.pending_artifact_refs == []
  end

  test "one-step budget in author request stops after roster observation" do
    parent = self()

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        %{
          text: "先看看现有角色阵容，然后设计一个反派",
          author_limits: %{max_steps: 1},
          workspace_id: "ws-budget",
          work_id: "work-budget",
          session_id: "session-budget",
          turn_id: "turn-budget",
          character_reader: fn "work-budget" -> [] end
        },
        nil,
        native_artifact_provider([single_item("budget-antagonist")])
      )

    assert spec.run_attrs.budget.max_steps == 1

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :awaiting_author, summary}, 500
    assert summary =~ "预算不足"
    assert summary =~ "计划 2 步"

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :awaiting_author
    assert run.completed_step_refs == ["step_#{run_id}_1"]
    refute_receive {:agent_event, :artifact_created, _}, 80
  end

  test "budget shortfall exposes author recovery actions and next-step authorization resumes one step" do
    parent = self()

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        %{
          text: "先看看现有角色阵容，然后设计一个反派",
          author_limits: %{max_steps: 1},
          workspace_id: "ws-budget",
          work_id: "work-budget",
          session_id: "session-budget",
          turn_id: "turn-budget-recovery",
          character_reader: fn "work-budget" -> [] end
        },
        nil,
        native_artifact_provider([single_item("budget-recovery-antagonist")])
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward_full(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event_full, :awaiting_author, awaiting}, 1_000
    turn_result = awaiting.payload.turn_result

    assert to_string(turn_result.status) == "awaiting_author"

    action_types =
      Enum.map(turn_result.available_actions, fn action ->
        Map.get(action, :action_type) || Map.get(action, "action_type")
      end)

    assert "agent_run_budget_next_step" in action_types

    assert {:ok, %{run: budget_run}} = AgentRunService.state(run_id)
    assert budget_run.consumed_budget.execution_steps == 1
    assert budget_run.consumed_budget.steps >= budget_run.consumed_budget.execution_steps

    assert {:ok, %{run_id: ^run_id, status: "running"}} =
             TestAgenticLoopFixtures.continue_budget(budget_run, :next_step)

    assert_receive {:agent_event_full, :budget_expanded, expanded}, 1_000
    assert to_string(expanded.payload.mode) == "next_step"

    assert_receive {:agent_event_full, :run_completed, _}, 5_000

    assert {:ok, %{run: completed_run}} = AgentRunService.state(run_id)
    assert completed_run.status == :completed
    assert completed_run.budget.author_budget_override == true
    assert completed_run.budget.max_steps >= 2
  end

  test "character design runs mechanical plan without draft calls or plan events" do
    parent = self()

    # CP2b（ADR-0025）：单候选 flow 步序机械恒定——起草/旧 next-step 调用都不该发生。
    result_fn = fn prompt ->
      cond do
        agent_plan_draft_prompt?(prompt) ->
          send(parent, :plan_draft_called)
          {:ok, character_design_plan_draft()}

        agent_next_step_prompt?(prompt) ->
          send(parent, :old_next_step_planner_called)
          {:ok, %{content: next_step_decision(prompt)}}

        true ->
          send(parent, :provider_called)

          {:ok,
           %{
             content: "",
             tool_calls:
               TestAgenticLoopFixtures.native_tool_calls(
                 "submit_tentative_artifact",
                 %{items: [single_item("repeat-antagonist")]}
               )
           }}
      end
    end

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :character_design_with_context,
        %{
          text: "先重复读取角色阵容，直到没有新信息，然后再设计一个反派",
          workspace_id: "ws-progress",
          work_id: "work-progress",
          session_id: "session-progress",
          turn_id: "turn-progress",
          character_reader: fn "work-progress" -> [] end
        },
        nil,
        %Execution{result_fn: result_fn}
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 spec.run_attrs,
                 event_forward(parent)
               ),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive :provider_called, 500
    assert_receive {:agent_event, :run_completed, "AgentRun 已完成。"}, 500

    refute_receive :plan_draft_called, 80
    refute_receive :old_next_step_planner_called, 10
    refute_receive {:agent_event, :plan_drafted, _}, 10

    assert {:ok, %{run: run}} = AgentRunService.state(run_id)
    assert run.status == :completed
    assert run.completed_step_refs == ["step_#{run_id}_1", "step_#{run_id}_2"]
    # CP2b：机械计划 0 调用，仅 design writer 1 调用。
    assert run.consumed_budget.provider_calls == 1
  end

  test "bounded terminal run keeps real canonical history in the session store only" do
    run_id = unique_run_id()

    transcript =
      AuthoringTranscript.new(transcript_identity(run_id),
        base_text: "bounded 仅生成待审阅候选",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "保留这段真实历史"
      )
      |> AuthoringTranscript.append_provider_result(%{
        content: "真实模型响应",
        provider_state: %{"reasoning_content" => "private-bounded-marker"}
      })

    planner = fn run, sequence, _snapshot ->
      {:complete, test_complete_decision(run, sequence), %{judgment_transcript: transcript}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(self())
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_completed, _}, 2000

    {record, segment} =
      wait_for(fn ->
        run = AgentRunLog.get_run(run_id)

        case NovelPersistence.AuthoringSessionLog.fetch_run_segment(run_id) do
          {:ok, %{messages: [_ | _]} = segment} -> {run, segment}
          _other -> nil
        end
      end)

    assert record.run_mode == "bounded"
    assert record.long_run_task_ref == nil
    assert inspect(segment) =~ "private-bounded-marker"

    [{pid, _}] = Registry.lookup(NovelApplication.AgentRunRegistry, run_id)
    DynamicSupervisor.terminate_child(NovelApplication.AgentRunSupervisor, pid)

    # bounded 失活后不重建运行，但已提交的会话 canonical 历史仍可回查。
    assert {:ok, ^segment} = NovelPersistence.AuthoringSessionLog.fetch_run_segment(run_id)
  end

  test "bounded explicit compaction commits private history before confirming and rolls back on SQL reject" do
    run_id = unique_run_id()

    transcript =
      AuthoringTranscript.new(transcript_identity(run_id),
        base_text: "bounded 压缩边界",
        author_turn_ref: "input:runtime:#{run_id}",
        author_text: "核对角色"
      )
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block("read_character", %{}, "bounded-compact-call")
      ])
      |> AuthoringTranscript.append_observation("bounded-compact-call", %{
        status: "ok",
        source_refs: [],
        content: %{summary: "已读取角色"}
      })
      |> with_recent_compaction_turn(run_id)

    planner = fn _run, _sequence, _snapshot ->
      {:error, :paused_for_compaction, %{judgment_transcript: transcript}}
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(
                 base_run(run_id),
                 event_forward(self())
               ),
               next_step_planner: planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:agent_event, :run_failed, _}, 2000
    assert {:ok, before_state} = AgentRunService.state(run_id)

    before_segment =
      wait_for(fn ->
        case NovelPersistence.AuthoringSessionLog.fetch_run_segment(run_id) do
          {:ok, %{messages: [_ | _]} = segment} -> segment
          _other -> nil
        end
      end)

    SQL.query!(Repo, """
    CREATE TEMP TRIGGER reject_bounded_private_history BEFORE INSERT ON authoring_session_messages
    WHEN NEW.role = 'checkpoint'
    BEGIN SELECT RAISE(ABORT, 'bounded private history unavailable'); END
    """)

    try do
      assert {:error, :checkpoint_persistence_failed} =
               AgentRunService.compact_transcript(run_id)

      assert {:ok, after_failure_state} = AgentRunService.state(run_id)
      assert after_failure_state.stage_state == before_state.stage_state

      assert TestAuthoringSessionFixtures.persisted_segment(run_id) == before_segment
    after
      SQL.query!(Repo, "DROP TRIGGER reject_bounded_private_history")
    end

    assert {:ok, receipt} = AgentRunService.compact_transcript(run_id)

    assert %{
             compacted: true,
             covered_counts: %{tool_exchanges: 1, scope_updates: 0, discussion_messages: 0}
           } = receipt

    assert receipt.summary =~ "1 项已完成操作"

    after_segment = TestAuthoringSessionFixtures.persisted_segment(run_id)
    assert length(after_segment.messages) > length(before_segment.messages)

    restored = TestAuthoringSessionFixtures.persisted_transcript(run_id)
    assert Enum.any?(restored.messages, &(&1.role == "checkpoint"))
    assert AgentRunLog.get_run(run_id).long_run_task_ref == nil
  end

  test "durable segment ref run_id mismatch never falls back to a legacy embedded copy" do
    run_id = unique_run_id()

    assert_segment_ref_rejected!(
      run_id,
      "work_ref_run_mismatch_#{run_id}",
      "session_ref_run_mismatch_#{run_id}",
      "turn_ref_run_mismatch_#{run_id}",
      %{
        "run_id" => "other-run",
        "version" => NovelApplication.AuthoringCheckpoint.format_version()
      }
    )
  end

  test "durable legacy ref version is rejected without falling back to embedded copy" do
    run_id = unique_run_id()

    # 版本分支独立取证：即使 run_id 指向本 run，旧格式版本号也必须 fail-closed。
    assert_segment_ref_rejected!(
      run_id,
      "work_ref_version_#{run_id}",
      "session_ref_version_#{run_id}",
      "turn_ref_version_#{run_id}",
      %{"run_id" => run_id, "version" => "authoring-transcript/v1"}
    )
  end

  # 两条段引用负例共用的持久状态：真实 run 行 + 旧内嵌副本诱饵，段引用由调用方注入。
  defp assert_segment_ref_rejected!(run_id, work_id, session_id, parent_turn_ref, segment_ref) do
    decoy =
      AuthoringCheckpoint.checkpoint(
        AuthoringTranscript.new(
          %{
            run_id: run_id,
            workspace_id: work_id,
            work_id: work_id,
            session_id: session_id,
            parent_turn_ref: parent_turn_ref
          },
          base_text: "旧副本诱饵",
          author_turn_ref: "input:runtime:#{run_id}",
          author_text: "不应回退"
        )
      )

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: work_id,
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "v3 错引用",
        scope_ref: work_id,
        created_by: "agent_run",
        parent_turn_ref: parent_turn_ref,
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "checkpoint_version" => 3,
            "authoring_segment_ref" => segment_ref
          },
          "authoring_transcript" => decoy
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      workspace_id: work_id,
      work_id: work_id,
      session_id: session_id,
      parent_turn_ref: parent_turn_ref
    })

    assert {:ok, [recovered]} = AgentRunService.recover_durable(work_id, session_id)
    refute recovered.authoring_transcript
    assert recovered.authoring_history.status == :invalid
    assert recovered.authoring_transcript_error == :authoring_segment_ref_mismatch
    refute inspect(recovered) =~ "旧副本诱饵"
  end

  test "durable legacy v2 checkpoint is rejected as unknown format, not backfilled" do
    run_id = unique_run_id()
    work_id = "work_v2_partial_#{run_id}"
    session_id = "session_v2_partial_#{run_id}"
    parent_turn_ref = "turn_v2_partial_#{run_id}"

    legacy =
      AuthoringCheckpoint.checkpoint(
        AuthoringTranscript.new(%{run_id: run_id, work_id: work_id},
          base_text: "旧格式只有部分身份",
          author_turn_ref: "input:runtime:#{run_id}",
          author_text: "不应补造来源"
        )
      )

    {:ok, task} =
      LongRunTaskLog.create(%{
        workspace_id: work_id,
        task_type: "agent_run",
        status: "PAUSED",
        phase: "CHECKPOINT",
        goal: "v2 缺身份",
        scope_ref: work_id,
        created_by: "agent_run",
        parent_turn_ref: parent_turn_ref,
        checkpoint_data: %{
          "agent_run" => %{
            "run_id" => run_id,
            "goal_version" => 1,
            "checkpoint_version" => 2
          },
          "authoring_transcript" => legacy
        }
      })

    insert_durable_run_record(run_id, task.id, %{
      workspace_id: work_id,
      work_id: work_id,
      session_id: session_id,
      parent_turn_ref: parent_turn_ref
    })

    assert {:ok, [recovered]} = AgentRunService.recover_durable(work_id, session_id)
    refute recovered.authoring_transcript
    assert recovered.authoring_history.status == :invalid
    assert recovered.authoring_transcript_error == :checkpoint_version_mismatch
  end

  defp with_recent_compaction_turn(transcript, run_id) do
    transcript =
      AuthoringTranscript.append_author_turn(
        transcript,
        "继续核对其他资料。",
        "author_turn:recent:" <> run_id
      )

    Enum.reduce(1..4, transcript, fn index, acc ->
      call_id = "recent-#{run_id}-#{index}"

      acc
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block("read_character", %{}, call_id)
      ])
      |> AuthoringTranscript.append_observation(call_id, %{
        status: "ok",
        source_refs: [],
        content: %{summary: "已读取其他角色"}
      })
    end)
  end

  defp transcript_identity(run_id) do
    %{
      run_id: run_id,
      workspace_id: "ws_1",
      work_id: "work_1",
      session_id: "sess_1",
      parent_turn_ref: "turn_1"
    }
  end

  defp base_run(run_id) do
    %{
      run_id: run_id,
      workspace_id: "ws_1",
      work_id: "work_1",
      session_id: "sess_1",
      parent_turn_ref: "turn_1",
      origin_frame_ref: "frame_1",
      profile_ref: "character_design_with_context_v1",
      goal: %{text: @author_text, version: 1},
      authority_scope: %{
        production_write: false,
        allowed_tools: ["character_roster", "character_design"]
      }
    }
  end

  defp step_struct(run_id, sequence, step_id) do
    {:ok, step} =
      AgentStep.new(%{
        step_id: step_id,
        run_ref: run_id,
        sequence: sequence,
        status: :completed,
        goal: "执行第 #{sequence} 步",
        micro_plan_ref: "mp_#{sequence}",
        decision_ref: "decision_#{sequence}",
        tool_request_ref: "tq_#{sequence}",
        tool_result_ref: "tr_#{sequence}",
        idempotency_key: "#{run_id}:#{sequence}"
      })

    step
  end

  defp observation(run_id, sequence) do
    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: "obs_#{sequence}",
        run_ref: run_id,
        step_ref: "step_#{sequence}",
        observation_type: :character_roster,
        source_ref: "tr_#{sequence}",
        summary: "第 #{sequence} 步观察。",
        evidence_refs: ["tool_result:tr_#{sequence}"]
      })

    observation
  end

  # 探索观察的 production 形状（DialoguePlanningService.judgment_explore_result /
  # JudgmentPlan.execute_exploration_decision_step 同源结构化载荷）。
  defp exploration_observation(run_id, query, outcome, facts) do
    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: "obs_explore_#{System.unique_integer([:positive])}",
        run_ref: run_id,
        step_ref: "step_explore",
        observation_type: :custom,
        source_ref: "explore:chapter_read:2",
        summary: "没有找到「#{query}」。现有章索引：（当前作品还没有章节）",
        structured_payload: %{
          stage: :exploration_observed,
          tool: "chapter_read",
          query: query,
          outcome: outcome,
          facts: facts
        },
        evidence_refs: ["explore:chapter_read:2"]
      })

    observation
  end

  defp event_forward(parent) do
    fn event -> send(parent, {:agent_event, event.event_type, event.summary}) end
  end

  defp event_forward_with_payload(parent) do
    fn event -> send(parent, {:agent_event, event.event_type, event.summary, event.payload}) end
  end

  defp event_forward_full(parent) do
    fn event -> send(parent, {:agent_event_full, event.event_type, event}) end
  end

  defp collect_full_events_until(target_type, timeout_ms, acc \\ []) do
    receive do
      {:agent_event_full, ^target_type, event} ->
        Enum.reverse([event | acc])

      {:agent_event_full, _event_type, event} ->
        collect_full_events_until(target_type, timeout_ms, [event | acc])
    after
      timeout_ms ->
        flunk("expected agent_event_full #{target_type} before timeout")
    end
  end

  defp provider_activity_error_result do
    raw_failure = "raw provider failure payload must not be projected"

    {:ok, provider_run} =
      ProviderRun.new(%{
        provider_run_id: "prun-conversation-error",
        provider_call_ref: "pcall-conversation-error",
        purpose: :conversation,
        execution_mode: :event_stream,
        status: :failed,
        provider_id: "stub",
        model: "stub-model"
      })

    {:ok, started_event} =
      ProviderEvent.new(%{
        event_id: "pevt-conversation-error-started",
        provider_run_ref: "prun-conversation-error",
        sequence: 1,
        event_type: :started,
        summary: "provider started",
        refs: ["pcall-conversation-error"],
        payload: %{provider: "stub"}
      })

    {:ok, error_event} =
      ProviderEvent.new(%{
        event_id: "pevt-conversation-error",
        provider_run_ref: "prun-conversation-error",
        sequence: 2,
        event_type: :error,
        visibility: :developer,
        summary: "provider failed",
        refs: ["pcall-conversation-error"],
        payload: %{message: raw_failure, raw_prompt: "must not be projected"}
      })

    {:ok, output} =
      ProviderOutput.new(%{
        provider_run_ref: "prun-conversation-error",
        provider_call_ref: "pcall-conversation-error",
        status: :error,
        output_type: :empty,
        error: %{type: :provider_error, message: raw_failure},
        refs: ["pcall-conversation-error"]
      })

    {:error,
     %{
       provider_run: provider_run,
       events: [started_event, error_event],
       output: output,
       error: %{type: :provider_error, message: raw_failure}
     }}
  end

  defp provider_activity_timeout_result(kind) do
    raw_failure = "raw provider timeout payload must not be projected"

    details = %{
      timeout_kind: kind,
      response_timeout_ms: 600_000,
      deadline_ms: nil,
      duration_ms: 600_000,
      ttft_ms: if(kind == :connection_stall, do: nil, else: 2_000),
      output_chars: if(kind == :connection_stall, do: 0, else: 1_200),
      output_chunks: 3,
      wire_chunks: 9
    }

    {:ok, provider_run} =
      ProviderRun.new(%{
        provider_run_id: "prun-conversation-timeout",
        provider_call_ref: "pcall-conversation-timeout",
        purpose: :conversation,
        execution_mode: :event_stream,
        status: :failed,
        provider_id: "stub",
        model: "stub-model"
      })

    {:ok, started_event} =
      ProviderEvent.new(%{
        event_id: "pevt-conversation-timeout-started",
        provider_run_ref: "prun-conversation-timeout",
        sequence: 1,
        event_type: :started,
        summary: "provider started",
        refs: ["pcall-conversation-timeout"],
        payload: %{provider: "stub"}
      })

    {:ok, error_event} =
      ProviderEvent.new(%{
        event_id: "pevt-conversation-timeout",
        provider_run_ref: "prun-conversation-timeout",
        sequence: 2,
        event_type: :error,
        visibility: :developer,
        summary: "provider timed out",
        refs: ["pcall-conversation-timeout"],
        payload: %{message: raw_failure, timeout_kind: kind}
      })

    {:ok, output} =
      ProviderOutput.new(%{
        provider_run_ref: "prun-conversation-timeout",
        provider_call_ref: "pcall-conversation-timeout",
        status: :error,
        output_type: :empty,
        error: %{type: :timeout, message: raw_failure, details: details},
        refs: ["pcall-conversation-timeout"]
      })

    {:error,
     %{
       provider_run: provider_run,
       events: [started_event, error_event],
       output: output,
       error: %{type: :timeout, message: raw_failure, retryable: true, details: details}
     }}
  end

  defp native_artifact_provider(items) do
    %Execution{
      result_fn: fn prompt ->
        result =
          cond do
            agent_plan_draft_prompt?(prompt) -> character_design_plan_draft()
            agent_next_step_prompt?(prompt) -> next_step_decision(prompt)
            true -> TestAgenticLoopFixtures.native_artifact_result(items)
          end

        provider_result(result)
      end
    }
  end

  defp agent_next_step_prompt?(prompt),
    do: prompt_contains?(prompt, "AgentRun 下一步规划器")

  defp agent_plan_draft_prompt?(prompt),
    do:
      Enum.any?(
        RequestIR.Tools.tool_specs(prompt),
        &(&1.name == "agent_plan_draft")
      )

  defp prompt_contains?(prompt, pattern), do: prompt_text(prompt) =~ pattern

  defp next_step_decision(prompt) do
    prompt = prompt_text(prompt)

    decision =
      cond do
        String.contains?(prompt, "/ artifact_created:") ->
          done_next("已生成待采纳角色候选，本轮目标已经满足。", ["goal_satisfied"])

        String.contains?(prompt, "/ character_roster:") and
            String.contains?(prompt, "重复读取角色阵容") ->
          continue_next("再次读取当前角色阵容，检查是否有新增信息。", "character_roster", "none", [
            "repeat_roster_probe"
          ])

        String.contains?(prompt, "/ character_roster:") ->
          continue_next("基于已读取的角色阵容设计新的主要反派。", "character_design", "tentative", [
            "roster_observation_consumed"
          ])

        true ->
          continue_next("先读取当前作品已确认角色阵容。", "character_roster", "none", [
            "missing_roster_observation"
          ])
      end

    structured_next_step_decision(decision, prompt)
  end

  defp structured_next_step_decision(packet, prompt) do
    prompt = prompt_text(prompt)
    plan_holds = not String.contains?(prompt, "NNARR_REPLAN_PLAN_HOLDS_FALSE")
    new_constraint = if plan_holds, do: nil, else: "测试前提不成立。"

    tail = %{
      "evaluation_of_last" => %{
        "advanced" => Map.get(Map.fetch!(packet, :decision), "type") != "no_progress",
        "plan_holds" => plan_holds,
        "new_constraint" => new_constraint
      },
      "decision" => decision_for_plan_holds(packet, plan_holds),
      "next_action" => Map.fetch!(packet, :next_action),
      "plan_revision" => plan_revision_for(plan_holds, new_constraint),
      "reason_codes" => Map.get(packet, :reason_codes, []),
      "confidence" => Map.get(packet, :confidence, 1.0)
    }

    Map.fetch!(packet, :reasoning) <> "\n" <> Jason.encode!(tail)
  end

  defp decision_for_plan_holds(packet, false) do
    case Map.fetch!(packet, :decision) do
      %{"type" => "continue"} -> %{"type" => "replan"}
      decision -> decision
    end
  end

  defp decision_for_plan_holds(packet, _plan_holds), do: Map.fetch!(packet, :decision)

  defp continue_next(reasoning, target_tool_ref, write_intent, reason_codes) do
    %{
      reasoning: reasoning,
      decision: %{"type" => "continue"},
      next_action: %{
        "target_tool_ref" => target_tool_ref,
        "write_intent" => write_intent,
        "risk_hint" => "low"
      },
      plan_revision: nil,
      reason_codes: reason_codes,
      confidence: 1.0
    }
  end

  defp done_next(reasoning, reason_codes) do
    %{
      reasoning: reasoning,
      decision: %{"type" => "done"},
      next_action: %{"target_tool_ref" => nil, "write_intent" => "none", "risk_hint" => "low"},
      plan_revision: nil,
      reason_codes: reason_codes,
      confidence: 1.0
    }
  end

  defp plan_revision_for(false, revision_reason),
    do: %{"plan_version" => 2, "revision_reason" => revision_reason}

  defp plan_revision_for(_plan_holds, _revision_reason), do: nil

  defp single_item(id) do
    %{
      "item_id" => id,
      "title" => "title-#{id}",
      "body" => "body-#{id}",
      "rationale" => nil
    }
  end

  defp readonly_batch_provider do
    %Execution{
      result_fn: fn prompt ->
        result =
          cond do
            agent_plan_draft_prompt?(prompt) -> readonly_batch_plan_draft()
            agent_next_step_prompt?(prompt) -> next_step_decision(prompt)
            true -> reply_only_frame_json()
          end

        provider_result(result)
      end
    }
  end

  defp reply_only_frame_json do
    Jason.encode!(%{
      frame_type: "casual_reply",
      dialogue_goal_summary: "回应作者测试输入",
      needs_tool: false,
      no_tool_reason: "no_tool_needed",
      execution_readiness: "not_applicable",
      assistant_message: "收到你的测试消息。",
      candidate_directions: [],
      context_used: true,
      uncertainty: []
    })
  end

  defp character_design_plan_draft do
    TestAgenticLoopFixtures.plan_tool_call_result(
      "先读取角色阵容，再基于阵容设计新的角色候选。",
      [
        TestAgenticLoopFixtures.plan_step(
          "character_roster",
          "character_roster",
          "读取当前作品已确认角色阵容。",
          success_criteria: ["character_roster_observation_exists"]
        ),
        TestAgenticLoopFixtures.plan_step(
          "character_design",
          "character_design",
          "基于已读取的角色阵容设计新的角色候选。",
          kind: "act",
          write_intent: "tentative",
          success_criteria: ["tentative_character_seed_created"]
        )
      ],
      reason_codes: ["agent_plan_drafted", "character_design_plan_drafted"]
    )
  end

  defp readonly_batch_plan_draft do
    TestAgenticLoopFixtures.plan_tool_call_result(
      "先并行读取只读上下文，再汇总给作者，不写入作品也不生成候选。",
      [
        TestAgenticLoopFixtures.plan_step(
          "readonly_batch_read",
          "readonly_batch",
          "并行读取作品、角色、规则和统计上下文",
          success_criteria: ["readonly_batch_observations_exist"]
        ),
        TestAgenticLoopFixtures.plan_step(
          "readonly_batch_finalize",
          "readonly_batch",
          "汇总只读上下文并声明未写入作品事实",
          success_criteria: ["readonly_batch_turn_result_emitted", "production_write_false"]
        )
      ],
      reason_codes: ["agent_plan_drafted", "readonly_batch_plan_drafted"]
    )
  end

  defp provider_result(%{content: _content, tool_calls: _tool_calls} = result), do: {:ok, result}
  defp provider_result(content), do: {:ok, %{content: content}}

  defp prompt_text(prompt), do: TestAgenticLoopFixtures.prompt_text(prompt)

  defp sequential_steps(steps) when is_list(steps) do
    fn run, sequence, _snapshot ->
      case Enum.at(steps, sequence - 1) do
        nil ->
          {:complete, test_complete_decision(run, sequence), %{provider_call_count: 0}}

        step_fun when is_function(step_fun) ->
          {:execute, wrap_test_step(step_fun, length(steps)),
           test_execute_decision(run, sequence), %{provider_call_count: 0}}
      end
    end
  end

  defp wrap_test_step(step_fun, step_count) do
    fn run, sequence, snapshot ->
      step_fun
      |> execute_test_step(run, sequence, snapshot)
      |> mark_test_plan_cursor(sequence)
      |> maybe_complete_test_step(sequence, step_count)
    end
  end

  defp execute_test_step(step_fun, run, sequence, snapshot) when is_function(step_fun, 3),
    do: step_fun.(run, sequence, snapshot)

  defp execute_test_step(step_fun, run, sequence, _snapshot) when is_function(step_fun, 2),
    do: step_fun.(run, sequence)

  defp mark_test_plan_cursor({:ok, result}, sequence) when is_map(result) do
    stage_state =
      result
      |> Map.get(:stage_state, %{})
      |> Kernel.||(%{})
      |> Map.put(:agent_plan_cursor, sequence)

    {:ok, Map.put(result, :stage_state, stage_state)}
  end

  defp mark_test_plan_cursor(result, _sequence), do: result

  defp maybe_complete_test_step({:ok, result}, sequence, step_count)
       when is_map(result) and sequence >= step_count,
       do: {:ok, Map.put(result, :loop_status, :completed)}

  defp maybe_complete_test_step(result, _sequence, _step_count), do: result

  defp test_execute_decision(run, sequence, opts \\ []) do
    summary = "执行测试步骤 #{sequence}。"

    attrs = %{
      decision_id: "and_#{run.run_id}_#{sequence}_test_step",
      run_ref: run.run_id,
      sequence: sequence,
      decision_type: :execute_step,
      summary: summary,
      target_tool_ref: first_allowed_tool(run),
      write_intent: :none,
      risk_hint: :low,
      reason_codes: ["test_sequential_step"]
    }

    attrs =
      if Keyword.get(opts, :narrative_source, false) do
        Map.put(attrs, :narrative_source, provider_output_narrative_source(summary))
      else
        attrs
      end

    {:ok, decision} =
      AgentNextStepDecision.new(attrs)

    decision
  end

  defp provider_output_narrative_source(summary) do
    %{
      source_type: "provider_output",
      provider_run_ref: "pr_test",
      provider_call_ref: "pc_test",
      provider_output_ref: "po_test",
      source_hash: "source_hash",
      source_byte_range: %{start: 0, length: byte_size(summary)},
      narrative_hash: "narrative_hash"
    }
  end

  defp replan_decision(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "and_#{run.run_id}_#{sequence}_replan",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :execute_step,
        summary: "测试前提不成立，先按新约束执行下一步。",
        target_tool_ref: first_allowed_tool(run),
        write_intent: :none,
        risk_hint: :low,
        reason_codes: ["test_replan"],
        evaluation_of_last: %{
          advanced: true,
          plan_holds: false,
          new_constraint: "测试前提不成立。"
        },
        plan_revision: %{
          plan_version: 2,
          revision_reason: "测试前提不成立。"
        }
      })

    decision
  end

  defp test_complete_decision(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "and_#{run.run_id}_#{sequence}_test_complete",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :goal_satisfied,
        summary: "测试 AgentRun 已完成。",
        reason_codes: ["test_goal_satisfied"]
      })

    decision
  end

  defp first_allowed_tool(%{authority_scope: %{allowed_tools: [tool | _rest]}}), do: tool
  defp first_allowed_tool(_run), do: "test_step"

  defp insert_durable_run_record(run_id, long_run_task_ref, attrs) do
    work_id = Map.fetch!(attrs, :work_id)
    session_id = Map.fetch!(attrs, :session_id)
    parent_turn_ref = Map.fetch!(attrs, :parent_turn_ref)
    completed_step_refs = Map.get(attrs, :completed_step_refs, [])
    canonical_transcript = Map.get(attrs, :canonical_transcript)

    run_attrs =
      %{
        id: run_id,
        workspace_id: Map.get(attrs, :workspace_id, work_id),
        work_id: work_id,
        session_id: session_id,
        parent_turn_ref: parent_turn_ref,
        origin_frame_ref: Map.get(attrs, :origin_frame_ref, "frame_#{parent_turn_ref}"),
        run_mode: "durable",
        profile_ref: Map.get(attrs, :profile_ref, "character_design_with_context_v1"),
        status: Map.get(attrs, :status, "running"),
        phase: Map.get(attrs, :phase, "executing"),
        goal: %{"text" => Map.get(attrs, :goal_text, "恢复长任务"), "version" => 1},
        goal_version: 1,
        plan: %{},
        run_policy: %{"allowed_tool_refs" => ["character_roster"]},
        authority_scope: %{
          "production_write" => false,
          "allowed_tools" => ["character_roster"]
        },
        budget: %{
          "max_steps" => 2,
          "max_tool_calls" => 2,
          "max_provider_calls" => 1,
          "max_replans" => 1
        },
        consumed_budget: %{
          "steps" => length(completed_step_refs),
          "tool_calls" => length(completed_step_refs),
          "provider_calls" => 0,
          "replans" => 0
        },
        completed_step_refs: completed_step_refs,
        interrupt_state: %{"status" => "none"},
        long_run_task_ref: long_run_task_ref
      }

    assert {:ok, _record} = AgentRunLog.upsert_run(run_attrs)

    if canonical_transcript,
      do: TestAuthoringSessionFixtures.append_segment!(canonical_transcript)

    :ok
  end

  defp unique_run_id do
    "run_test_#{System.unique_integer([:positive, :monotonic])}"
  end

  defp wait_for(fun, timeout_ms \\ 500) do
    deadline = System.monotonic_time(:millisecond) + timeout_ms
    do_wait_for(fun, deadline)
  end

  defp do_wait_for(fun, deadline) do
    case fun.() do
      result when result in [nil, false] ->
        if System.monotonic_time(:millisecond) >= deadline do
          flunk("condition was not met before timeout")
        else
          Process.sleep(10)
          do_wait_for(fun, deadline)
        end

      result ->
        result
    end
  end
end

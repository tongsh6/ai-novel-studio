defmodule NovelWeb.WorkspaceChannelSteerBindingTest do
  @moduledoc "B31 CP1 Q03/Q05：steer expected_goal_version 校验与 additive ack 绑定字段。"
  use NovelPersistence.DataCase, async: false

  import Phoenix.ChannelTest

  alias NovelApplication.AgentRunService
  alias NovelDomain.AgentNextStepDecision
  alias NovelPersistence.{AgentRunLog, AuthorActionReceiptRepo, Repo, WorkRepo, WorkSessionRepo}
  alias NovelWeb.{UserSocket, WorkspaceChannel}

  @endpoint NovelWeb.Endpoint

  setup do
    previous = Application.fetch_env(:novel_web, :persistence)

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(prior_persistence(previous), :inject_real_persistence, true)
    )

    on_exit(fn -> restore_persistence(previous) end)
    :ok
  end

  test "steer expected_goal_version 冲突返回可解释错误，不推进 goal；正常 ack 携带绑定字段" do
    parent = self()
    {:ok, work} = WorkRepo.create(%{title: "steer 绑定"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})

    run_id = "run_b31_steer_#{System.unique_integer([:positive, :monotonic])}"

    attrs = %{
      run_id: run_id,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      parent_turn_ref: "turn-b31-steer",
      origin_frame_ref: "frame-b31-steer",
      profile_ref: "character_design_with_context_v1",
      goal: %{text: "先看角色阵容，再设计反派", version: 1},
      authority_scope: %{
        production_write: false,
        allowed_tools: ["character_roster", "character_design"]
      }
    }

    planner = fn run, sequence, _snapshot ->
      if run.goal.version == 1 do
        send(parent, {:b31_steer_running, self()})

        receive do
          :release -> complete_step(run, sequence)
        end
      else
        send(parent, {:b31_steer_replanned, run.goal.version})
        complete_step(run, sequence)
      end
    end

    assert {:ok, ^run_id} = AgentRunService.start_bounded(attrs, next_step_planner: planner)
    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:b31_steer_running, step_pid}, 1_000
    # 晚于 register_run 登记，因此先释放 step latch，run 再走取消/安全点。
    on_exit(fn -> send(step_pid, :release) end)

    {:ok, _reply, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

    base = %{
      "command" => "steer",
      "run_id" => run_id,
      "turn_id" => "turn-b31-steer-1",
      "text" => "保留结构，补充心理描写",
      "work_id" => work.id,
      "session_id" => session.id
    }

    # 版本冲突：可解释错误 + 不推进 goal
    ref = push(socket, "agent_command", Map.put(base, "expected_goal_version", 99))

    assert_reply(ref, :error, %{
      reason: "goal_version_conflict",
      current_goal_version: 1,
      expected_goal_version: 99
    })

    assert {:ok, %{run: %{goal: %{version: 1}}}} = AgentRunService.state(run_id)

    # 非法 expected 类型
    ref = push(socket, "agent_command", Map.put(base, "expected_goal_version", "1"))
    assert_reply(ref, :error, %{reason: "invalid_expected_goal_version"})

    # 正常 steer：goal 1→2，ack additive 绑定字段
    ref = push(socket, "agent_command", Map.put(base, "expected_goal_version", 1))

    assert_reply(ref, :ok, %{
      received: true,
      command: "steer",
      resolved_run_id: ^run_id,
      binding_source: "explicit_steer",
      goal_version: 2
    })

    assert {:ok, %{run: %{goal: %{version: 2}}}} = AgentRunService.state(run_id)

    ref = push(socket, "agent_command", Map.put(base, "turn_id", "turn-b31-steer-2"))
    assert_reply(ref, :error, %{reason: "invalid_expected_goal_version"})

    ref =
      push(
        socket,
        "agent_command",
        Map.delete(base, "turn_id") |> Map.put("expected_goal_version", 2)
      )

    assert_reply(ref, :error, %{reason: "unknown_command"})
    assert {:ok, %{run: %{goal: %{version: 2}}}} = AgentRunService.state(run_id)

    ref = push(socket, "agent_command", Map.put(base, "expected_goal_version", 1))
    assert_reply(ref, :ok, %{goal_version: 2, resolved_run_id: ^run_id})

    ref = push(socket, "agent_command", Map.put(base, "expected_goal_version", 2))
    assert_reply(ref, :error, %{reason: "input_identity_conflict"})

    ref =
      push(
        socket,
        "agent_command",
        Map.merge(base, %{"turn_id" => "turn-b31-steer-2", "expected_goal_version" => 2})
      )

    assert_reply(ref, :ok, %{goal_version: 3, resolved_run_id: ^run_id})

    # The obsolete goal must not complete the new one; the latest goal gets its own decision.
    send(step_pid, :release)
    assert_receive {:b31_steer_replanned, 3}, 1_000
    assert_push("agent_event", %{run_ref: ^run_id, event_type: "run_completed"}, 2_000)

    assert {:ok, %{run: %{status: :completed, goal: %{version: 3}}}} =
             AgentRunService.state(run_id)
  end

  test "steer work/session 域不匹配沿用既有拒绝" do
    {:ok, work} = WorkRepo.create(%{title: "域校验"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})
    {:ok, other_work} = WorkRepo.create(%{title: "另一个作品"})

    {:ok, _reply, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

    ref =
      push(socket, "agent_command", %{
        "command" => "steer",
        "run_id" => "run_missing",
        "turn_id" => "turn-b31-domain",
        "text" => "补充方向",
        "work_id" => other_work.id,
        "expected_goal_version" => 1
      })

    assert_reply(ref, :error, %{reason: "message_scope_mismatch"})
  end

  test "budget actions are distinct across zero-unit waiting rounds and old grants cannot resume a new round" do
    {:ok, work} = WorkRepo.create(%{title: "预算轮授权"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})
    run_id = "run_budget_#{System.unique_integer([:positive])}"

    {:ok, _, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

    attrs = %{
      run_id: run_id,
      workspace_id: work.id,
      work_id: work.id,
      session_id: session.id,
      parent_turn_ref: "budget-turn",
      origin_frame_ref: "budget-frame",
      profile_ref: "conversation_turn_v1",
      trigger: %{kind: "user_message"},
      goal: %{text: "先检查背景", version: 1},
      plan: %{
        plan_id: "budget-plan",
        version: 1,
        steps: [
          %{step_id: "read-a", target_tool_ref: "read_character", description: "read A"},
          %{step_id: "read-b", target_tool_ref: "read_character", description: "read B"}
        ]
      },
      plan_ref: "budget-plan",
      authority_scope: %{production_write: false, allowed_tools: ["read_character"]},
      budget: %{max_steps: 3, max_tool_calls: 1, max_provider_calls: 3, max_replans: 1}
    }

    planner = fn active, _, snapshot ->
      demand = active.budget.max_tool_calls + 1
      actions = for n <- 1..demand, do: %{ref: "read-#{n}", tool_name: "read_character"}
      snapshot.tool_admission.(actions)
    end

    assert {:ok, ^run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: planner,
               interaction_input: %{text: "先检查背景"}
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)

    initial = wait_budget_checkpoint(run_id)
    first = budget_action(initial, "agent_run_budget_next_step")
    unused = budget_action(initial, "agent_run_budget_remaining_plan")
    assert_receipt_rollback(socket, initial, first)
    first_ref = push(socket, "author_action", %{"action" => first})
    assert_reply(first_ref, :ok, %{received: true, receipt_id: receipt_id})
    second_state = wait_budget_checkpoint(run_id)
    second = budget_action(second_state, "agent_run_budget_next_step")
    [receipt] = AuthorActionReceiptRepo.list_by_source_turn(work.id, session.id, "budget-turn")
    assert receipt.id == receipt_id
    assert receipt.result["source_round_start_sequence"] == 1
    assert receipt.result["round_start_sequence"] > 1

    assert [grant] =
             Enum.filter(AgentRunLog.list_events(run_id), &(&1.event_type == "budget_expanded"))

    assert grant.refs == [receipt_id]
    assert grant.sequence == receipt.result["round_start_sequence"]
    assert first["action_id"] != second["action_id"]
    assert first["idempotency_key"] != second["idempotency_key"]

    assert {:ok, before} = AgentRunService.state(run_id)
    assert before.run.consumed_budget.execution_steps == 0

    {:ok, _, rejoined} =
      UserSocket
      |> socket("other_connection", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(rejoined.channel_pid)
    duplicate = push(rejoined, "author_action", %{"action" => first})

    assert_reply(duplicate, :ok, %{
      duplicate: true,
      action_status: "awaiting_author",
      receipt_id: ^receipt_id
    })

    conflict =
      push(rejoined, "author_action", %{"action" => Map.put(first, "payload", %{"other" => true})})

    assert_reply(conflict, :error, %{reason: "idempotency_payload_conflict"})

    stale = push(rejoined, "author_action", %{"action" => unused})
    assert_reply(stale, :error, %{reason: "stale_budget_action"})
    assert {:ok, ^before} = AgentRunService.state(run_id)

    fresh = push(socket, "author_action", %{"action" => second})
    repeated = push(rejoined, "author_action", %{"action" => second})
    assert_reply(fresh, :ok, %{received: true, receipt_id: second_receipt})
    assert_reply(repeated, :ok, %{received: true, receipt_id: ^second_receipt})
    third = wait_budget_checkpoint(run_id) |> budget_action("agent_run_budget_next_step")
    refute second["action_id"] == third["action_id"]
    assert {:ok, after_fresh} = AgentRunService.state(run_id)
    assert after_fresh.run.budget.max_tool_calls > before.run.budget.max_tool_calls
    assert after_fresh.run.consumed_budget.execution_steps == 0

    assert length(AuthorActionReceiptRepo.list_by_source_turn(work.id, session.id, "budget-turn")) ==
             2

    assert Enum.count(
             AgentRunLog.list_events(run_id),
             &(&1.payload["round_boundary"] == "started")
           ) == 3
  end

  defp assert_receipt_rollback(socket, initial, action) do
    run = initial.run
    events = AgentRunLog.list_events(run.run_id)
    persisted = AgentRunLog.get_run(run.run_id)

    Repo.query!("""
    CREATE TRIGGER reject_budget_receipt BEFORE INSERT ON author_action_receipts
    WHEN NEW.action_type LIKE 'agent_run_budget_%'
    BEGIN SELECT RAISE(ABORT, 'budget receipt unavailable'); END
    """)

    try do
      ref = push(socket, "author_action", %{"action" => action})
      assert_reply(ref, :error, _, 2_000)
      assert {:ok, ^initial} = AgentRunService.state(run.run_id)
      assert AgentRunLog.get_run(run.run_id) == persisted
      assert AgentRunLog.list_events(run.run_id) == events

      assert AuthorActionReceiptRepo.list_by_source_turn(
               run.work_id,
               run.session_id,
               run.parent_turn_ref
             ) == []

      refute_push("agent_event", %{event_type: "budget_expanded"}, 30)
    after
      Repo.query!("DROP TRIGGER reject_budget_receipt")
    end
  end

  defp wait_budget_checkpoint(run_id) do
    assert_push("agent_event", %{run_ref: ^run_id, event_type: "awaiting_author"}, 2_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    state
  end

  defp budget_action(state, type) do
    state.final_turn_result.available_actions
    |> Enum.find(&(&1.action_type == type))
    |> Map.take([:action_type, :action_id, :target_ref, :source_turn_ref, :idempotency_key])
    |> Jason.encode!()
    |> Jason.decode!()
  end

  defp complete_step(run, sequence) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "decision_#{run.run_id}_#{sequence}",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :goal_satisfied,
        summary: "latch released",
        reason_codes: ["goal_satisfied"]
      })

    {:complete, decision, %{provider_call_count: 0}}
  end

  defp prior_persistence({:ok, value}), do: value
  defp prior_persistence(:error), do: []

  defp restore_persistence({:ok, value}),
    do: Application.put_env(:novel_web, :persistence, value)

  defp restore_persistence(:error), do: Application.delete_env(:novel_web, :persistence)
end

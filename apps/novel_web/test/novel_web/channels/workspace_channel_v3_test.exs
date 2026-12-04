defmodule NovelWeb.WorkspaceChannelContractTest do
  use NovelPersistence.DataCase, async: false

  import Phoenix.ChannelTest

  alias NovelApplication.{WorkService, WorkSessionService}
  alias NovelPersistence.{InteractionLifecycle, Repo}
  alias NovelPersistence.Schemas.AuthorActionReceipt
  alias NovelWeb.UserSocket
  alias NovelWeb.WorkspaceChannel

  @endpoint NovelWeb.Endpoint
  @agent_run_timeout 45_000
  @agent_run_stopped_events ["run_completed", "awaiting_author", "run_failed", "run_cancelled"]

  @server_turn_result %{
    turn_id: "turn-action-1",
    frame_ref: "frame-chan-1",
    available_actions: [
      %{
        action_id: "act-confirm",
        action_type: "confirm_before_execute",
        # 生产 turn_result 的确认 action 始终带 behavior_ref/target_ref（VS-03 §5）。
        behavior_ref: "bh-chan-1",
        target_ref: "text_analysis",
        enabled: true,
        idempotency_key: "ik-confirm"
      },
      %{
        action_id: "act-cancel",
        action_type: "cancel_pending_behavior",
        behavior_ref: "bh-chan-1",
        target_ref: "text_analysis",
        enabled: true,
        idempotency_key: "ik-cancel"
      }
    ],
    plan: %NovelDomain.MicroPlan{
      plan_id: "plan-chan-1",
      turn_id: "turn-action-1",
      frame_ref: "frame-chan-1",
      plan_goal: %{summary: "channel test plan"},
      risk_hint: :low,
      requires_confirmation_hint: false,
      proposed_actions: [%{action_type: :capability_invocation, target_ref: "text_analysis"}],
      state_changes_requested: [],
      required_capabilities: [],
      fallback_strategy: %{downgrade_message: "fallback"}
    }
  }

  @pending_adoption_turn_result %{
    turn_id: "turn-adopt-source",
    frame_ref: "frame-adopt-source",
    available_actions: [],
    adoption_state: %{
      pending: [
        %{
          artifact_id: "as-adopt-1",
          artifact_type: :character_seed,
          adoption_status: "TENTATIVE",
          requires_adoption: true,
          source_tool_result_ref: "tr-adopt-1",
          payload: %{title: "角色设定", content: "主角更果断"}
        }
      ],
      resolved: []
    }
  }

  @quality_revision_turn_result %{
    turn_id: "turn-quality-source",
    frame_ref: "frame-quality-source",
    available_actions: [
      %{
        action_id: "revise_from_findings:as-prose-original",
        action_type: "revise_from_findings",
        target_ref: "as-prose-original",
        enabled: true,
        idempotency_key: "idem:quality-revision",
        quality_finding_refs: ["validator.prose_pattern_repetition"]
      }
    ],
    adoption_state: %{
      pending: [
        %{
          artifact_id: "as-prose-original",
          artifact_type: :prose_fragment,
          adoption_status: "TENTATIVE",
          requires_adoption: true,
          payload: %{
            items: [
              %{item_id: "scene-1", title: "废弃高架追逐", body: "他向前跑。他回头看。"}
            ]
          }
        }
      ],
      resolved: []
    },
    quality_review: %{
      status: "warnings",
      policy_action: "proceed_with_warning",
      review_status: "completed",
      findings: [
        %{
          validator: "validator.prose_pattern_repetition",
          quality_gate: "quality_gate.style_fit",
          severity: "warn",
          action: "warn",
          summary: "句式节奏单一"
        }
      ]
    }
  }

  @candidate_turn_result %{
    turn_id: "turn-candidates-1",
    frame_ref: "frame-candidates-1",
    frame_summary: %{frame_type: :creative_exploration},
    available_actions: [
      %{
        action_id: "choose_candidate:dir-1",
        action_type: "choose_candidate",
        target_ref: "dir-1",
        candidate_set_ref: "candidate_set:turn-candidates-1",
        candidate_ref: "dir-1",
        enabled: true,
        idempotency_key: "idem:turn-candidates-1:choose_candidate:dir-1"
      }
    ],
    candidate_directions: [
      %{
        direction_id: "dir-1",
        kind: "creative_direction",
        title: "赛博公司垄断流",
        pitch: "底层散修对抗大厂灵气垄断",
        tone_tags: ["反叛"],
        adoption_status: :not_adopted
      }
    ],
    truthfulness: %{
      tool_called: false,
      artifact_adopted: false,
      production_write_performed: false,
      durable_behavior_opened: false
    }
  }

  # ── VS-07 Proof: user_message → turn_result roundtrip ──

  describe "user_message roundtrip" do
    test "receives reply acknowledgement" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "user_message", %{"text" => "你好，我想聊聊创作"})

      assert_reply(
        ref,
        :ok,
        %{received: true, run_id: run_id, run_mode: "bounded", turn_id: turn_id},
        @agent_run_timeout
      )

      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert is_binary(run_id)

      assert_push(
        "turn_result",
        %{turn_id: ^turn_id, phase: "dialogue"},
        @agent_run_timeout
      )

      assert_agent_run_stopped(run_id)
    end

    test "broadcasts turn_result after user_message" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "user_message", %{"text" => "聊聊赛博朋克方向"})
      assert_reply(ref, :ok, %{run_id: run_id, turn_id: turn_id}, @agent_run_timeout)
      NovelApplication.TestAgentRunCleanup.register_run(run_id)

      assert_push(
        "agent_event",
        %{run_id: ^run_id, event_type: "run_started"},
        @agent_run_timeout
      )

      assert_push(
        "agent_run_state",
        %{run_id: ^run_id, run_mode: "bounded"},
        @agent_run_timeout
      )

      assert_push(
        "turn_result",
        %{turn_id: ^turn_id, phase: _, assistant_message: %{text: _}},
        @agent_run_timeout
      )

      assert is_binary(run_id)
      assert_agent_run_stopped(run_id)
    end

    test "rejects invalid user_message without synthetic fallback turn_result" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "user_message", %{"text" => ""})
      assert_reply(ref, :error, %{reason: "empty_text"})
      refute_push("turn_result", %{}, 50)
    end

    test "turn_result has required v3 fields" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "user_message", %{"text" => "你好"})
      assert_reply(ref, :ok, %{run_id: run_id, turn_id: turn_id}, @agent_run_timeout)
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert_push("turn_result", %{turn_id: ^turn_id} = result, @agent_run_timeout)

      assert result.schema_version == "3.0-draft"
      assert result.turn_id != nil
      assert result.frame_ref != nil
      assert result.assistant_message.text != ""
      assert result.phase in ["dialogue", "completed", "awaiting_author"]
      assert result.status in ["conversational", "needs_clarification", "needs_confirmation"]
      assert_agent_run_stopped(run_id)
    end

    test "turn_result truthfulness — no false claims" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "user_message", %{"text" => "先聊方向不写正文"})
      assert_reply(ref, :ok, %{run_id: run_id, turn_id: turn_id}, @agent_run_timeout)
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert_push("turn_result", %{turn_id: ^turn_id} = result, @agent_run_timeout)

      assert result.truthfulness.tool_called == false
      assert result.truthfulness.artifact_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert_agent_run_stopped(run_id)
    end

    test "does not contain forbidden form fields" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "user_message", %{"text" => "我想写小说但没想好"})
      assert_reply(ref, :ok, %{run_id: run_id, turn_id: turn_id}, @agent_run_timeout)
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert_push("turn_result", %{turn_id: ^turn_id} = result, @agent_run_timeout)

      refute Map.has_key?(result, :required_slots)
      refute Map.has_key?(result, :missing_slots)
      refute Map.has_key?(result, :slot_form)
      refute Map.has_key?(result, :slot_schema)
      assert_agent_run_stopped(run_id)
    end

    test "candidate continuation validates source turn and stays a normal dialogue turn" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      socket = assign_server_turn(socket, @candidate_turn_result)

      assert {:reply,
              {:ok, %{received: true, run_id: run_id, run_mode: "bounded", turn_id: turn_id}},
              socket} =
               WorkspaceChannel.handle_in(
                 "user_message",
                 %{
                   "text" => "继续聊「赛博公司垄断流」这个方向",
                   "candidate_selection" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-1"
                   }
                 },
                 socket
               )

      assert is_binary(run_id)
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert_push("turn_result", %{turn_id: ^turn_id} = result, @agent_run_timeout)
      assert result.truthfulness.artifact_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert :sys.get_state(socket.channel_pid).assigns.current_turn_id != "turn-candidates-1"
      assert_agent_run_stopped(run_id)
    end

    test "candidate continuation rejects invented candidate refs" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      socket = assign_server_turn(socket, @candidate_turn_result)

      assert {:reply, {:error, %{reason: "candidate not found in source turn"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "user_message",
                 %{
                   "text" => "继续聊一个不存在的方向",
                   "candidate_selection" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-missing"
                   }
                 },
                 socket
               )
    end
  end

  # ── VS-07 Proof: unified author submission roundtrip ──

  describe "ordinary author submission roundtrip" do
    test "responds with turn_result containing phase/status" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "user_message", %{"text" => "帮我创作角色设定"})

      assert_reply(ref, :ok, %{run_id: run_id, turn_id: turn_id}, @agent_run_timeout)
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert_push("turn_result", %{turn_id: ^turn_id} = result, @agent_run_timeout)

      assert result.turn_id != nil
      assert result.phase != nil
      assert result.status != nil
      assert_agent_run_stopped(run_id)
    end
  end

  test "恢复策略是同一作者消息的明确选择，原话不触发持久任务" do
    enable_real_persistence()
    {work, session_id, socket} = create_work_and_socket("恢复策略事实")
    text = "  不要后台执行，先聊聊可恢复的长任务。  "
    base = %{"work_id" => work.id, "session_id" => session_id, "text" => text}

    ordinary = Map.put(base, "turn_id", "ordinary-mode")
    ref = push(socket, "user_message", ordinary)

    assert_reply(
      ref,
      :ok,
      %{run_id: bounded_id, run_mode: "bounded", long_run_task_ref: nil},
      @agent_run_timeout
    )

    NovelApplication.TestAgentRunCleanup.register_run(bounded_id)
    assert_agent_run_stopped(bounded_id)
    assert [] == NovelPersistence.LongRunTaskLog.recent(work.id)

    # Reusing a bounded submission cannot upgrade its policy.
    ref = push(socket, "user_message", Map.put(ordinary, "run_mode", "durable"))
    assert_reply(ref, :error, %{reason: "input_identity_conflict"})

    durable = Map.merge(base, %{"turn_id" => "durable-mode", "run_mode" => "durable"})
    ref = push(socket, "user_message", durable)

    assert_reply(
      ref,
      :ok,
      %{run_id: durable_id, run_mode: "durable", long_run_task_ref: task_id},
      @agent_run_timeout
    )

    assert is_binary(task_id)
    NovelApplication.TestAgentRunCleanup.register_run(durable_id)
    assert_agent_run_stopped(durable_id)

    assert %{run_mode: "bounded", long_run_task_ref: nil} =
             NovelPersistence.AgentRunLog.get_run(bounded_id)

    assert %{run_mode: "durable", long_run_task_ref: ^task_id} =
             NovelPersistence.AgentRunLog.get_run(durable_id)

    assert [%{id: ^task_id}] = NovelPersistence.LongRunTaskLog.recent(work.id)
    users = Enum.filter(NovelPersistence.MemoryLog.transcript(session_id), &(&1.role == "user"))

    assert Enum.map(users, &{&1.turn_id, &1.content["text"], &1.content["run_mode"]}) ==
             [{"ordinary-mode", text, "bounded"}, {"durable-mode", text, "durable"}]

    ref = push(socket, "user_message", durable)

    assert_reply(
      ref,
      :ok,
      %{run_id: ^durable_id, run_mode: "durable", long_run_task_ref: ^task_id},
      @agent_run_timeout
    )

    for changed <- [Map.delete(durable, "run_mode"), Map.put(durable, "run_mode", "bounded")] do
      ref = push(socket, "user_message", changed)
      assert_reply(ref, :error, %{reason: "input_identity_conflict"})
    end

    assert [%{id: ^task_id}] = NovelPersistence.LongRunTaskLog.recent(work.id)
  end

  test "非法或未明确绑定真实作品会话的 durable 不启动运行" do
    enable_real_persistence()
    {work, session_id, socket} = create_work_and_socket("持久选择越界")

    base = %{
      "work_id" => work.id,
      "session_id" => session_id,
      "turn_id" => "invalid-mode",
      "text" => "讨论"
    }

    for invalid <- ["automatic", false, 1] do
      ref = push(socket, "user_message", Map.put(base, "run_mode", invalid))
      assert_reply(ref, :error, %{reason: "invalid_run_mode"})
    end

    durable = Map.put(base, "run_mode", "durable")

    for invalid <- [
          Map.delete(durable, "work_id"),
          Map.delete(durable, "session_id"),
          Map.delete(durable, "turn_id")
        ] do
      ref = push(socket, "user_message", invalid)
      assert_reply(ref, :error, %{reason: "message_scope_mismatch"})
    end

    assert [] == NovelPersistence.MemoryLog.transcript(session_id)
    assert [] == NovelPersistence.LongRunTaskLog.recent(work.id)
    refute_push("agent_run_state", _, 50)
  end

  test "作者单步限制随真实接收持久化，重传冲突或非法限制拒绝" do
    enable_real_persistence()
    {work, session_id, socket} = create_work_and_socket("执行授权")

    base = %{
      "work_id" => work.id,
      "session_id" => session_id,
      "turn_id" => "limited-entry",
      "text" => "讨论故事方向"
    }

    for invalid <- [%{}, %{"max_steps" => 0}, %{"max_steps" => 1, "max_tool_calls" => 999}] do
      ref = push(socket, "user_message", Map.put(base, "author_limits", invalid))
      assert_reply(ref, :error, %{reason: "invalid_author_limits"})
    end

    assert [] == NovelPersistence.MemoryLog.transcript(session_id)

    limited = Map.put(base, "author_limits", %{"max_steps" => 1})
    ref = push(socket, "user_message", limited)
    assert_reply(ref, :ok, %{run_id: run_id, run_mode: "bounded"}, @agent_run_timeout)
    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    assert_agent_run_stopped(run_id)

    assert %{budget: %{"max_steps" => 1, "author_max_steps" => 1}} =
             NovelPersistence.AgentRunLog.get_run(run_id)

    assert %{content: %{"author_limits" => %{"max_steps" => 1}}} =
             Enum.find(NovelPersistence.MemoryLog.transcript(session_id), &(&1.role == "user"))

    ref = push(socket, "user_message", limited)
    assert_reply(ref, :ok, %{run_id: ^run_id})

    for changed <- [base, Map.put(base, "author_limits", %{"max_steps" => 2})] do
      ref = push(socket, "user_message", changed)
      assert_reply(ref, :error, %{reason: "input_identity_conflict"})
    end
  end

  # ── VS-07 Proof: author_action roundtrip ──

  describe "author_action roundtrip" do
    test "retired waiting cancellation is not authorized by an old server-held offer" do
      enable_real_persistence()
      {work, session, socket} = create_work_and_socket("UI09 retired waiting action")
      socket = assign_server_turn(socket, @server_turn_result)
      before = WorkSessionService.show(work.id, session)
      receipts = Repo.aggregate(AuthorActionReceipt, :count)

      action = %{
        "source_turn_ref" => "turn-action-1",
        "action_id" => "act-cancel",
        "action_type" => "cancel_pending_behavior",
        "target_ref" => "text_analysis",
        "behavior_ref" => "bh-chan-1",
        "idempotency_key" => "ik-cancel"
      }

      assert {:reply, {:error, _}, _} =
               WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

      assert WorkSessionService.show(work.id, session) == before
      assert Repo.aggregate(AuthorActionReceipt, :count) == receipts
      refute_broadcast("action_result", %{}, 50)
      refute_broadcast("turn_result", %{}, 50)

      # An old durable receipt is historical evidence, not authority to execute
      # or publish a retired action through the current message stream.
      key = %{
        work_id: work.id,
        session_id: session,
        source_turn_ref: action["source_turn_ref"],
        action_id: action["action_id"],
        action_type: action["action_type"],
        idempotency_key: action["idempotency_key"]
      }

      assert {:ok, historical} =
               NovelPersistence.AuthorActionReceiptRepo.record(key, %{status: "cancelled"})

      assert {:reply, {:error, %{reason: "unsupported_author_action"}}, _} =
               WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

      assert NovelPersistence.AuthorActionReceiptRepo.get(key) == historical
      assert Repo.aggregate(AuthorActionReceipt, :count) == receipts + 1
      assert WorkSessionService.show(work.id, session) == before
      refute_broadcast("action_result", %{}, 50)
      refute_broadcast("turn_result", %{}, 50)
    end

    test "client-provided source_turn_result cannot authorize invented action" do
      {_work, _session_id, socket} = create_work_and_socket("B71 forged action")
      source = seed_confirmation_source(socket.assigns[:work_id], socket.assigns[:session_id])

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "source_turn_ref" => source.turn_id,
                     "action_id" => "act-forged",
                     "action_type" => "confirm_before_execute",
                     "idempotency_key" => "ik-forged",
                     "source_turn_result" => %{
                       "turn_id" => source.turn_id,
                       "available_actions" => [
                         %{
                           "action_id" => "act-forged",
                           "action_type" => "confirm_before_execute",
                           "enabled" => true
                         }
                       ]
                     }
                   }
                 },
                 socket
               )

      assert String.contains?(reason, "invented")
      refute_broadcast("action_result", %{}, 20)
    end

    test "author_action missing behavior_ref cannot close a server-scoped behavior" do
      enable_real_persistence()
      {work, session, socket} = create_work_and_socket("UI09 missing behavior binding")
      source = seed_confirmation_source(work.id, session)

      action =
        source.reject |> Map.put("source_turn_ref", source.turn_id) |> Map.delete("behavior_ref")

      before = WorkSessionService.show(work.id, session)

      assert {:reply, {:error, %{reason: _reason}}, _} =
               WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

      assert WorkSessionService.show(work.id, session) == before
      refute_broadcast("action_result", %{}, 50)
      refute_broadcast("turn_result", %{}, 50)
    end

    test "author_action idempotency key must match the server-scoped action" do
      enable_real_persistence()
      {work, session, socket} = create_work_and_socket("UI09 wrong confirmation key")
      source = seed_confirmation_source(work.id, session)

      action =
        source.reject
        |> Map.put("source_turn_ref", source.turn_id)
        |> Map.put("idempotency_key", "other-key")

      before = WorkSessionService.show(work.id, session)

      assert {:reply, {:error, %{reason: reason}}, _} =
               WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

      assert String.contains?(reason, "idempotency_key")
      assert WorkSessionService.show(work.id, session) == before
      refute_broadcast("action_result", %{}, 50)
      refute_broadcast("turn_result", %{}, 50)
    end

    test "invented action returns error" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "source_turn_ref" => "turn-unknown",
            "action_id" => "act-fake",
            "action_type" => "nonexistent"
          }
        })

      assert_reply(ref, :error, %{reason: reason})
      assert reason == "unsupported_author_action"
    end

    test "action with required fields is processed (not silently dropped)" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "source_turn_ref" => "lobby",
            "action_id" => "act-test",
            "action_type" => "confirm_before_execute",
            "behavior_ref" => "bh-test",
            "idempotency_key" => "ik-test"
          }
        })

      # Channel must respond — must not timeout or silently drop the message
      assert_reply(ref, _status, _payload)
    end

    test "confirmation dispatch broadcasts turn_result without synthetic task_state events" do
      enable_real_persistence()
      {_work, _session_id, socket} = create_work_and_socket("B71 channel confirmation")
      source = seed_confirmation_source(socket.assigns[:work_id], socket.assigns[:session_id])

      assert {:reply, {:ok, %{received: true}}, socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{"action" => action_params(source)},
                 socket
               )

      receipt = Repo.get_by!(AuthorActionReceipt, behavior_ref: source.behavior_id)
      NovelApplication.TestAgentRunCleanup.register_run(receipt.result["run_id"])

      payload = receive_turn_result()
      turn_id = payload[:turn_id] || payload["turn_id"]
      assert turn_id
      refute_receive %Phoenix.Socket.Broadcast{event: "task_state"}, 20
      assert socket.assigns.current_turn_id == turn_id
      assert Map.has_key?(socket.assigns.turn_results_by_id, turn_id)
    end

    test "duplicate confirmation with same idempotency key does not dispatch a second turn" do
      enable_real_persistence()
      {_work, _session_id, socket} = create_work_and_socket("B71 channel duplicate")
      source = seed_confirmation_source(socket.assigns[:work_id], socket.assigns[:session_id])
      action = action_params(source)

      assert {:reply, {:ok, %{received: true}}, socket} =
               WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

      receipt = Repo.get_by!(AuthorActionReceipt, behavior_ref: source.behavior_id)
      NovelApplication.TestAgentRunCleanup.register_run(receipt.result["run_id"])

      payload = receive_turn_result()
      first_dispatch_turn_id = payload[:turn_id] || payload["turn_id"]

      assert {:reply, {:ok, %{received: true, duplicate: true}}, socket} =
               WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

      assert_broadcast("action_result", %{duplicate: true, idempotency_key: "ik-confirm"})
      assert Repo.aggregate(AuthorActionReceipt, :count, :behavior_ref) == 1
      assert socket.assigns.current_turn_id == first_dispatch_turn_id
    end

    test "stale source_turn_ref rejected" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "source_turn_ref" => "turn-from-2-hours-ago",
            "action_id" => "act-1",
            "action_type" => "confirm_before_execute"
          }
        })

      assert_reply(ref, :error, %{reason: _reason})
      refute_broadcast("action_result", %{}, 20)
    end

    test "retained old confirmation turn is stale after current turn advances" do
      {_work, _session_id, socket} = create_work_and_socket("B71 stale behavior")
      source = seed_confirmation_source(socket.assigns[:work_id], socket.assigns[:session_id])

      {:ok, _} =
        InteractionLifecycle.call(:result, %{
          workspace_id: socket.assigns[:work_id],
          session_id: socket.assigns[:session_id],
          run_id: source.run_id,
          turn_result: %{
            "turn_id" => "turn-action-2",
            "frame_ref" => "frame-chan-2",
            "status" => "conversational",
            "phase" => "dialogue",
            "assistant_message" => %{"text" => "新的上下文已经生成"},
            "available_actions" => [],
            "behavior_state" => %{"active" => nil, "history" => []}
          }
        })

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{"action" => action_params(source)},
                 socket
               )

      assert reason in ["source_behavior_not_open", "source_behavior_changed"]
      refute_push("turn_result", %{}, 50)
    end

    test "current confirmation action is rejected after expires_at" do
      {_work, _session_id, socket} = create_work_and_socket("B71 expired confirmation")

      source =
        seed_confirmation_source(socket.assigns[:work_id], socket.assigns[:session_id],
          expires_at: "2000-01-01T00:00:00Z"
        )

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{"action" => action_params(source)},
                 socket
               )

      assert String.contains?(reason, "expired action")
      refute_broadcast("action_result", %{}, 20)
      refute_push("turn_result", %{}, 50)
    end

    test "candidate adoption action goes through adoption boundary and broadcasts decision turn_result" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      socket = assign_server_turn(socket, @candidate_turn_result)

      assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "action_id" => "choose_candidate:dir-1",
                     "action_type" => "choose_candidate",
                     "target_ref" => "dir-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-1",
                     "idempotency_key" => "idem:turn-candidates-1:choose_candidate:dir-1"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        action_type: "choose_candidate",
        candidate_ref: "dir-1",
        adoption_decision: %{decision_type: :adopt_tentative}
      })

      assert_broadcast("turn_result", result)
      assert result.parent_turn_id == "turn-candidates-1"
      assert result.truthfulness.candidate_selected == true
      assert result.truthfulness.candidate_adopted == true
      assert result.truthfulness.production_write_performed == false
      assert result.adoption_decision.decision_type == :adopt_tentative
      assert [%{card_type: "result_card", title: "已设为后续方向"}] = result.ui_cards
      assert socket.assigns.current_turn_id == result.turn_id
      assert Map.has_key?(socket.assigns.turn_results_by_id, result.turn_id)
    end

    test "high risk candidate adoption broadcasts confirmation result without production write" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      high_risk_turn_result =
        put_in(@candidate_turn_result, [:candidate_directions, Access.at(0), :risk_hint], :high)

      socket = assign_server_turn(socket, high_risk_turn_result)

      assert {:reply, {:ok, %{received: true, action_status: "needs_confirmation"}}, socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "action_id" => "choose_candidate:dir-1",
                     "action_type" => "choose_candidate",
                     "target_ref" => "dir-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-1",
                     "idempotency_key" => "idem:turn-candidates-1:choose_candidate:dir-1"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        action_type: "choose_candidate",
        candidate_ref: "dir-1",
        status: "needs_confirmation",
        adoption_decision: %{decision_type: :require_confirmation}
      })

      assert_broadcast("turn_result", result)
      assert result.parent_turn_id == "turn-candidates-1"
      assert result.status == "needs_confirmation"
      assert result.truthfulness.candidate_selected == true
      assert result.truthfulness.candidate_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert "high_risk_candidate" in result.truthfulness.reason_codes
      assert [%{card_type: "result_card", title: "后续方向待确认"}] = result.ui_cards
      assert socket.assigns.current_turn_id == result.turn_id
    end

    test "stale candidate adoption broadcasts rejection result without production write" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      stale_turn_result =
        @candidate_turn_result
        |> put_in([:candidate_directions, Access.at(0), :risk_hint], :low)
        |> Map.put(:candidate_set_stability, "stale")

      socket = assign_server_turn(socket, stale_turn_result)

      assert {:reply, {:ok, %{received: true, action_status: "rejected"}}, socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "action_id" => "choose_candidate:dir-1",
                     "action_type" => "choose_candidate",
                     "target_ref" => "dir-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-1",
                     "idempotency_key" => "idem:turn-candidates-1:choose_candidate:dir-1"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        action_type: "choose_candidate",
        candidate_ref: "dir-1",
        status: "rejected",
        adoption_decision: %{decision_type: :reject}
      })

      assert_broadcast("turn_result", result)
      assert result.parent_turn_id == "turn-candidates-1"
      assert result.status == "cancelled"
      assert result.truthfulness.candidate_selected == true
      assert result.truthfulness.candidate_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert "source_turn_stale" in result.truthfulness.reason_codes
      assert [%{card_type: "result_card", title: "后续方向未设置"}] = result.ui_cards
      assert socket.assigns.current_turn_id == result.turn_id
    end

    test "cross-work candidate adoption broadcasts recovery failure without production write" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      cross_work_turn_result =
        @candidate_turn_result
        |> put_in([:candidate_directions, Access.at(0), :risk_hint], :low)
        |> put_in([:candidate_directions, Access.at(0), :work_id], "foreign-work")
        |> Map.put(:work_id, "foreign-work")

      socket = assign_server_turn(socket, cross_work_turn_result)

      assert {:reply, {:ok, %{received: true, action_status: "failed"}}, socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "action_id" => "choose_candidate:dir-1",
                     "action_type" => "choose_candidate",
                     "target_ref" => "dir-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-1",
                     "idempotency_key" => "idem:turn-candidates-1:choose_candidate:dir-1"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        action_type: "choose_candidate",
        candidate_ref: "dir-1",
        status: "failed",
        adoption_decision: %{decision_type: :fail_with_recovery}
      })

      assert_broadcast("turn_result", result)
      assert result.parent_turn_id == "turn-candidates-1"
      # B13b BB-4（ADR-0006 #2）：fail_with_recovery = 失败但可恢复；phase 仍 failed。
      assert result.status == "failed_recoverable"
      assert result.phase == "failed"
      assert result.truthfulness.candidate_selected == true
      assert result.truthfulness.candidate_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert "work_id_mismatch" in result.truthfulness.reason_codes
      assert [%{card_type: "result_card", title: "后续方向设置失败"}] = result.ui_cards
      assert socket.assigns.current_turn_id == result.turn_id
    end

    test "canon conflict candidate adoption broadcasts recovery failure without production write" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      canon_conflict_turn_result =
        @candidate_turn_result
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

      socket = assign_server_turn(socket, canon_conflict_turn_result)

      assert {:reply, {:ok, %{received: true, action_status: "failed"}}, socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "source_turn_ref" => "turn-candidates-1",
                     "action_id" => "choose_candidate:dir-1",
                     "action_type" => "choose_candidate",
                     "target_ref" => "dir-1",
                     "candidate_set_ref" => "candidate_set:turn-candidates-1",
                     "candidate_ref" => "dir-1",
                     "idempotency_key" => "idem:turn-candidates-1:choose_candidate:dir-1"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        action_type: "choose_candidate",
        candidate_ref: "dir-1",
        status: "failed",
        adoption_decision: %{decision_type: :fail_with_recovery}
      })

      assert_broadcast("turn_result", result)
      assert result.parent_turn_id == "turn-candidates-1"
      # B13b BB-4（ADR-0006 #2）：fail_with_recovery = 失败但可恢复；phase 仍 failed。
      assert result.status == "failed_recoverable"
      assert result.phase == "failed"
      assert result.truthfulness.candidate_selected == true
      assert result.truthfulness.candidate_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert "canon_conflict_detected" in result.truthfulness.reason_codes
      assert "conflict_recovery_required" in result.truthfulness.reason_codes
      assert [%{card_type: "result_card", title: "后续方向设置失败"}] = result.ui_cards
      assert socket.assigns.current_turn_id == result.turn_id
    end
  end

  describe "quality revision author action" do
    test "in-memory lobby source is explicitly not admitted as revision authority" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      socket = assign_server_turn(socket, @quality_revision_turn_result)

      params = %{
        "action" => %{
          "action_id" => "revise_from_findings:as-prose-original",
          "action_type" => "revise_from_findings",
          "target_ref" => "as-prose-original",
          "source_turn_ref" => "turn-quality-source",
          "idempotency_key" => "idem:quality-revision",
          "payload" => %{
            "quality_finding_refs" => ["validator.prose_pattern_repetition"]
          }
        }
      }

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in("author_action", params, socket)

      assert is_binary(reason)
      refute_broadcast("action_result", _, 100)
      refute Repo.get_by(AuthorActionReceipt, idempotency_key: "idem:quality-revision")
    end
  end

  describe "artifact adoption roundtrip" do
    test "accept author_action routes through adoption boundary and broadcasts resolved turn_result" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      source_turn =
        Map.put(@pending_adoption_turn_result, :available_actions, [
          %{
            action_id: "accept:as-adopt-1",
            action_type: "accept",
            target_ref: "as-adopt-1",
            enabled: true
          }
        ])

      socket = assign_server_turn(socket, source_turn)

      assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "accept:as-adopt-1",
                     "action_type" => "accept",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        action_type: "adopt",
        status: "accepted",
        artifact_id: "as-adopt-1",
        decision: %{decision_type: :adopt_tentative}
      })

      assert_broadcast("turn_result", %{
        parent_turn_id: "turn-adopt-source",
        adoption_state: %{
          pending: [],
          resolved: [%{artifact_id: "as-adopt-1", adoption_status: "ACCEPTED"}]
        },
        truthfulness: %{artifact_adopted: true, production_write_performed: false}
      })
    end

    test "accept author_action rejects an invented action not in available actions" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      # @pending_adoption_turn_result has available_actions: [] → accept is invented here
      socket = assign_server_turn(socket, @pending_adoption_turn_result)

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "accept:as-adopt-1",
                     "action_type" => "accept",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source"
                   }
                 },
                 socket
               )

      assert String.contains?(reason, "invented action")
    end

    test "edit_then_accept author_action adopts the author-edited content" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      source_turn =
        Map.put(@pending_adoption_turn_result, :available_actions, [
          %{
            action_id: "edit:as-adopt-1",
            action_type: "edit_then_accept",
            target_ref: "as-adopt-1",
            enabled: true
          }
        ])

      socket = assign_server_turn(socket, source_turn)
      edited_body = "  作者改写后的正文。\r\n\r\n保留尾部。\t "

      assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "edit:as-adopt-1",
                     "action_type" => "edit_then_accept",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source",
                     "payload" => %{"edited_content" => edited_body}
                   }
                 },
                 socket
               )

      assert_broadcast("turn_result", %{
        parent_turn_id: "turn-adopt-source",
        adoption_state: %{
          resolved: [
            %{
              artifact_id: "as-adopt-1",
              adoption_status: "EDITED_ACCEPTED",
              payload: %{content: ^edited_body}
            }
          ]
        },
        truthfulness: %{artifact_adopted: true}
      })
    end

    test "edit_then_accept preserves structured bodies and original bindings when opening confirmation through the action payload" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)
      ids = ["seg_0_source", "seg_2_source"]

      items = [
        %{item_id: "first", title: "开篇", body: "原开篇。", target_segment_ids: [hd(ids)]},
        %{item_id: "last", title: "结尾", body: "原结尾。", target_segment_ids: [List.last(ids)]}
      ]

      payload = %{
        items: items,
        modification_scope: "target_segments",
        target_chapter_ref: "chapter:00000000-0000-0000-0000-000000000001",
        scope: %{"kind" => "target_segments", "target_segment_ids" => ids},
        adoption_effect: %{"mode" => "replace_segments", "target_segment_ids" => ids}
      }

      action = %{
        action_id: "edit:as-adopt-1",
        action_type: "edit_then_accept",
        target_ref: "as-adopt-1",
        enabled: true
      }

      source =
        @pending_adoption_turn_result
        |> Map.put(:available_actions, [action])
        |> update_in([:adoption_state, :pending], fn [entry] ->
          [
            entry
            |> Map.put(:artifact_type, :prose_fragment)
            |> Map.put(:target_chapter_ref, payload.target_chapter_ref)
            |> Map.put(:payload, payload)
          ]
        end)

      socket = assign_server_turn(socket, source)
      first = "  作者开篇。\r\n\r\n另起一段。\t "
      last = "\r\n作者结尾。🌧️ "
      edits = [%{"item_id" => "last", "body" => last}, %{"item_id" => "first", "body" => first}]

      assert {:reply, {:ok, %{action_status: "needs_confirmation"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => action.action_id,
                     "action_type" => action.action_type,
                     "target_ref" => action.target_ref,
                     "source_turn_ref" => "turn-adopt-source",
                     "payload" => %{"edited_items" => edits}
                   }
                 },
                 socket
               )

      assert_broadcast("turn_result", opened)
      refute opened.truthfulness.production_write_performed
      assert "overwrite_existing_canon" in opened.adoption_decision.reason_codes
      assert [pending] = opened.adoption_state.pending

      expected =
        Jason.decode!(
          Jason.encode!([%{hd(items) | body: first}, %{List.last(items) | body: last}])
        )

      assert pending["payload"]["items"] == expected
      assert pending["payload"]["scope"] == payload.scope
      assert pending["payload"]["adoption_effect"] == payload.adoption_effect
      refute Map.has_key?(pending["payload"], "content")

      assert Enum.any?(opened.available_actions, &(&1.action_type == "confirm_before_execute"))
    end

    test "confirm_before_execute on a pending artifact re-gates adoption and adopts" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      source_turn =
        Map.put(@pending_adoption_turn_result, :available_actions, [
          %{
            action_id: "confirm:as-adopt-1",
            action_type: "confirm_before_execute",
            target_ref: "as-adopt-1",
            behavior_ref: "bh_confirm_as-adopt-1",
            enabled: true
          }
        ])

      socket = assign_server_turn(socket, source_turn)

      assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "confirm:as-adopt-1",
                     "action_type" => "confirm_before_execute",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source",
                     "behavior_ref" => "bh_confirm_as-adopt-1"
                   }
                 },
                 socket
               )

      assert_broadcast("turn_result", %{
        adoption_state: %{resolved: [%{artifact_id: "as-adopt-1", adoption_status: "ACCEPTED"}]},
        behavior_state: %{
          active: nil,
          history: [
            %{
              behavior_id: "bh_confirm_as-adopt-1",
              status: "RESOLVED",
              closed_at_turn_ref: closed_turn_ref,
              resolution_ref: resolution_ref
            }
          ]
        },
        truthfulness: %{artifact_adopted: true}
      })

      assert closed_turn_ref != nil
      assert resolution_ref == "behavior_resolution:#{closed_turn_ref}"
    end

    test "reject_or_cancel_confirmation closes the confirmation without writing" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      source_turn =
        Map.put(@pending_adoption_turn_result, :available_actions, [
          %{
            action_id: "reject:as-adopt-1",
            action_type: "reject_or_cancel_confirmation",
            target_ref: "as-adopt-1",
            behavior_ref: "bh_confirm_as-adopt-1",
            enabled: true
          }
        ])

      socket = assign_server_turn(socket, source_turn)

      assert {:reply, {:ok, %{received: true, action_status: "cancelled"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "reject:as-adopt-1",
                     "action_type" => "reject_or_cancel_confirmation",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source",
                     "behavior_ref" => "bh_confirm_as-adopt-1"
                   }
                 },
                 socket
               )

      assert_broadcast("turn_result", %{
        phase: "cancelled",
        behavior_state: %{
          active: nil,
          history: [
            %{
              behavior_id: "bh_confirm_as-adopt-1",
              status: "CANCELLED",
              closed_at_turn_ref: closed_turn_ref,
              resolution_ref: resolution_ref
            }
          ]
        },
        truthfulness: %{artifact_adopted: false, production_write_performed: false}
      })

      assert closed_turn_ref != nil
      assert resolution_ref == "behavior_resolution:#{closed_turn_ref}"
    end

    test "accept author_action rejects a target that is not pending on server turn" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      source_turn =
        Map.put(@pending_adoption_turn_result, :available_actions, [
          %{
            action_id: "accept:invented-artifact",
            action_type: "accept",
            target_ref: "invented-artifact",
            enabled: true
          }
        ])

      socket = assign_server_turn(socket, source_turn)

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "accept:invented-artifact",
                     "action_type" => "accept",
                     "target_ref" => "invented-artifact",
                     "source_turn_ref" => "turn-adopt-source"
                   }
                 },
                 socket
               )

      assert String.contains?(reason, "pending artifact not found")
    end

    test "accept author_action rejects a pending artifact from another work" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:work-b")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      source_turn =
        @pending_adoption_turn_result
        |> Map.put(:work_id, "work-a")
        |> put_in([:adoption_state, :pending], [
          %{
            artifact_id: "as-adopt-1",
            artifact_type: :character_seed,
            adoption_status: "TENTATIVE",
            requires_adoption: true,
            source_tool_result_ref: "tr-adopt-1",
            work_id: "work-a",
            payload: %{title: "角色设定", content: "主角更果断"}
          }
        ])
        |> Map.put(:available_actions, [
          %{
            action_id: "accept:as-adopt-1",
            action_type: "accept",
            target_ref: "as-adopt-1",
            enabled: true
          }
        ])

      socket = assign_server_turn(socket, source_turn)

      assert {:reply, {:error, %{reason: reason}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "accept:as-adopt-1",
                     "action_type" => "accept",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source"
                   }
                 },
                 socket
               )

      assert String.contains?(reason, "cross-work")
    end

    test "accept author_action finds restored pending artifact when current turn is an action turn" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      socket =
        socket
        |> assign_server_turn(
          Map.put(@pending_adoption_turn_result, :available_actions, [
            %{
              action_id: "accept:as-adopt-1",
              action_type: "accept",
              target_ref: "as-adopt-1",
              enabled: true
            },
            %{
              action_id: "discard:as-adopt-1",
              action_type: "discard",
              target_ref: "as-adopt-1",
              enabled: true
            }
          ])
        )
        |> assign_server_turn(%{
          turn_id: "turn_adopt_21",
          adoption_state: %{
            pending: [],
            resolved: [
              %{
                artifact_id: "other-artifact",
                artifact_type: "character_seed",
                adoption_status: "ACCEPTED",
                requires_adoption: false
              }
            ]
          }
        })

      assert socket.assigns.current_turn_id == "turn_adopt_21"

      assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "accept:as-adopt-1",
                     "action_type" => "accept",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source"
                   }
                 },
                 socket
               )

      assert_broadcast("turn_result", %{
        parent_turn_id: "turn-adopt-source",
        adoption_state: %{
          resolved: [
            %{
              artifact_id: "as-adopt-1",
              adoption_status: "ACCEPTED"
            }
          ]
        }
      })
    end

    test "discard author_action resolves pending artifact without crashing channel" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      socket =
        assign_server_turn(
          socket,
          Map.put(@pending_adoption_turn_result, :available_actions, [
            %{
              action_id: "accept:as-adopt-1",
              action_type: "accept",
              target_ref: "as-adopt-1",
              enabled: true
            },
            %{
              action_id: "discard:as-adopt-1",
              action_type: "discard",
              target_ref: "as-adopt-1",
              enabled: true
            }
          ])
        )

      assert {:reply, {:ok, %{received: true, action_status: "discarded"}}, _socket} =
               WorkspaceChannel.handle_in(
                 "author_action",
                 %{
                   "action" => %{
                     "action_id" => "discard:as-adopt-1",
                     "action_type" => "discard",
                     "target_ref" => "as-adopt-1",
                     "source_turn_ref" => "turn-adopt-source"
                   }
                 },
                 socket
               )

      assert_broadcast("action_result", %{
        status: "discarded",
        artifact_id: "as-adopt-1"
      })

      assert_broadcast("turn_result", %{
        parent_turn_id: "turn-adopt-source",
        adoption_state: %{
          pending: [],
          resolved: [
            %{
              artifact_id: "as-adopt-1",
              adoption_status: "DISCARDED",
              requires_adoption: false
            }
          ]
        },
        projection_refs: [],
        truthfulness: %{artifact_adopted: false, production_write_performed: false}
      })
    end
  end

  describe "reading mode data handlers" do
    test "get_toc returns an empty real projection for lobby instead of mock content" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "get_toc", %{"work_id" => "lobby"})

      assert_reply(ref, :ok, %{work_id: "lobby", volumes: [], audit: audit}, @agent_run_timeout)
      assert audit.stage == :p1
      assert audit.min_chapter_words == 1_000
      assert audit.total_target == 100_000
      assert audit.chapter_count == 0
      assert audit.meets_threshold == false
    end

    test "get_writing_coordinate returns nil for an empty lobby instead of a fake volume" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "get_writing_coordinate", %{})

      assert_reply(ref, :ok, %{coordinate: nil}, @agent_run_timeout)
    end

    test "get_chapter_content rejects missing chapter instead of relying on mock content" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "get_chapter_content", %{"chapter_id" => "missing"})

      assert_reply(ref, :error, %{reason: "chapter not found"})
    end
  end

  describe "structure panel data handlers" do
    test "placeholder archive reads return empty data instead of fixed examples" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "get_characters", %{"work_id" => "lobby"})
      assert_reply(ref, :ok, [])

      ref = push(socket, "get_foreshadowing", %{"work_id" => "lobby"})
      assert_reply(ref, :ok, [])

      ref = push(socket, "get_rules", %{"work_id" => "lobby"})
      assert_reply(ref, :ok, [])

      ref = push(socket, "get_work_stats", %{"work_id" => "lobby"})
      assert_reply(ref, :ok, %{characters: 0, memory_items: 0, drafts_total: 0})
    end

    test "CP4c 脉络读投影：空账/无报告诚实为空，不伪造" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "get_ledger_threads", %{"work_id" => "lobby"})

      assert_reply(ref, :ok, %{
        "arc" => [],
        "conflict" => [],
        "promise" => [],
        "information" => [],
        "emotion_curve" => []
      })

      ref = push(socket, "get_review_report", %{"work_id" => "lobby"})
      assert_reply(ref, :ok, %{report: nil})
    end

    test "CP4c-2 显式发起全书审读：启动 ledger_reconciliation_v1 run 异步于 turn 主链" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "action_id" => "act-review-1",
            "action_type" => "start_full_review",
            "source_turn_ref" => "panel",
            "idempotency_key" => "review-1"
          }
        })

      assert_reply(ref, :ok, %{action_status: "running", run_id: run_id})
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert is_binary(run_id)

      assert {:ok, %{run: %{origin_turn_ref: nil, origin_frame_ref: nil}}} =
               NovelApplication.AgentRunService.state(run_id)
    end

    test "VS-00G CP4b-2 显式发起设定盘点：启动 fact_inventory_v1 run 异步于 turn 主链" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "action_id" => "act-inventory-1",
            "action_type" => "start_fact_inventory",
            "source_turn_ref" => "panel",
            "idempotency_key" => "inventory-1"
          }
        })

      assert_reply(ref, :ok, %{action_status: "running", run_id: run_id})
      NovelApplication.TestAgentRunCleanup.register_run(run_id)
      assert is_binary(run_id)

      assert {:ok, %{run: %{origin_turn_ref: nil, origin_frame_ref: nil}}} =
               NovelApplication.AgentRunService.state(run_id)
    end

    test "VS-00G CP4c finding 触发盘点：报告绑定不存在时拒绝启动 run" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "action_id" => "act-inventory-finding-missing",
            "action_type" => "start_fact_inventory",
            "source_turn_ref" => "panel",
            "idempotency_key" => "inventory-finding-missing",
            "payload" => %{
              "trigger_type" => "finding",
              "report_id" => "report-missing",
              "finding_index" => 0,
              "finding_rule" => "protagonist_undermaterialized"
            }
          }
        })

      assert_reply(ref, :error, %{reason: reason})
      assert reason =~ "report_not_found"
    end

    test "CP4c 裁决动作：报告不存在时诚实报错" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref =
        push(socket, "author_action", %{
          "action" => %{
            "action_id" => "act-adj-1",
            "action_type" => "adjudicate_finding",
            "source_turn_ref" => "panel",
            "idempotency_key" => "adj-1",
            "payload" => %{
              "report_id" => "report-missing",
              "finding_index" => 0,
              "disposition" => "accept_drift"
            }
          }
        })

      assert_reply(ref, :error, %{reason: reason})
      assert reason =~ "report_not_found"
    end
  end

  # ── VS-07 Proof: ping/pong ──

  describe "ping/pong" do
    test "ping returns pong" do
      {:ok, _, socket} =
        UserSocket
        |> socket("user_id", %{})
        |> subscribe_and_join(WorkspaceChannel, "workspace:lobby")

      NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

      ref = push(socket, "ping", %{"hello" => "world"})
      assert_reply(ref, :ok, %{event: "pong", echo: %{"hello" => "world"}})
    end
  end

  defp assign_server_turn(socket, %{turn_id: turn_id} = turn_result) do
    turn_results = Map.put(socket.assigns[:turn_results_by_id] || %{}, turn_id, turn_result)

    socket
    |> Phoenix.Socket.assign(:current_turn_id, turn_id)
    |> Phoenix.Socket.assign(:turn_results_by_id, turn_results)
  end

  defp assert_agent_run_stopped(run_id) do
    deadline = System.monotonic_time(:millisecond) + @agent_run_timeout
    do_assert_agent_run_stopped(run_id, deadline)
  end

  defp do_assert_agent_run_stopped(run_id, deadline) do
    remaining = max(deadline - System.monotonic_time(:millisecond), 0)

    receive do
      %Phoenix.Socket.Broadcast{
        event: "agent_event",
        payload: %{run_id: ^run_id, event_type: event_type}
      }
      when event_type in @agent_run_stopped_events ->
        :ok

      %Phoenix.Socket.Message{
        event: "agent_event",
        payload: %{run_id: ^run_id, event_type: event_type}
      }
      when event_type in @agent_run_stopped_events ->
        :ok

      %Phoenix.Socket.Broadcast{
        event: "agent_run_state",
        payload: %{run_id: ^run_id, status: status}
      } ->
        if status in ["completed", "awaiting_author", "failed", "cancelled"] do
          :ok
        else
          do_assert_agent_run_stopped(run_id, deadline)
        end

      %Phoenix.Socket.Message{
        event: "agent_run_state",
        payload: %{run_id: ^run_id, status: status}
      } ->
        if status in ["completed", "awaiting_author", "failed", "cancelled"] do
          :ok
        else
          do_assert_agent_run_stopped(run_id, deadline)
        end

      _other ->
        do_assert_agent_run_stopped(run_id, deadline)
    after
      remaining ->
        flunk("expected AgentRun #{run_id} to stop before the test exits")
    end
  end

  defp create_work_and_socket(title) do
    {:ok, work} =
      WorkService.create(%{
        "title" => title,
        "genre" => "赛博修仙",
        "core_selling_point" => "确认必须形成真实运行事实"
      })

    {:ok, %{active_session: %{id: session_id}}} = WorkSessionService.resume(work.id)

    {:ok, _, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{work.id}", %{
        "work_id" => work.id,
        "session_id" => session_id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

    {work, session_id, socket}
  end

  defp seed_confirmation_source(work_id, session_id, opts \\ []) do
    unique = System.unique_integer([:positive])
    user_turn_id = "message_v3_source_#{unique}"
    turn_id = "#{user_turn_id}:agent:1"
    behavior_id = "bh-chan-1"
    run_id = "run_v3_source_#{unique}"
    expires_at = Keyword.get(opts, :expires_at, DateTime.utc_now() |> DateTime.add(300))
    action_id = Keyword.get(opts, :action_id, "act-confirm")

    plan = %{
      "plan_id" => "plan-chan-1",
      "turn_id" => turn_id,
      "frame_ref" => "frame-chan-1",
      "plan_goal" => %{"summary" => "channel test plan"},
      "risk_hint" => "high",
      "requires_confirmation_hint" => false,
      "proposed_actions" => [
        %{
          "action_id" => "act-creative",
          "action_type" => "capability_invocation",
          "summary" => "生成角色设定",
          "target_ref" => "character_design",
          "write_intent" => "tentative",
          "risk_hint" => "low"
        }
      ],
      "state_changes_requested" => [],
      "required_capabilities" => ["character_design"],
      "fallback_strategy" => %{"downgrade_message" => "fallback"},
      "stop_after_next_action" => true,
      "primary" => true,
      "schema_version" => "3.0-draft"
    }

    confirm = %{
      "action_id" => action_id,
      "action_type" => "confirm_before_execute",
      "behavior_ref" => behavior_id,
      "target_ref" => "character_design",
      "idempotency_key" => "ik-confirm",
      "expires_at" => expires_at,
      "trace_ref" => "decision_trace:#{turn_id}"
    }

    reject = %{
      "action_id" => "act-cancel",
      "action_type" => "reject_or_cancel_confirmation",
      "behavior_ref" => behavior_id,
      "target_ref" => "character_design",
      "idempotency_key" => "ik-cancel",
      "expires_at" => expires_at,
      "trace_ref" => "decision_trace:#{turn_id}"
    }

    active = %{
      "behavior_id" => behavior_id,
      "behavior_type" => "confirmation",
      "blocking_actor" => "author",
      "opened_at_turn_ref" => turn_id,
      "opened_by_decision_ref" => "decision_v3_source_#{unique}",
      "frame_ref" => "frame-chan-1",
      "plan_ref" => plan["plan_id"],
      "target_ref" => "character_design",
      "required_next_action" => "confirm_before_execute",
      "available_actions" => [confirm, reject],
      "prompt_contract" => %{"question" => "确认生成角色设定？"},
      "constraints" => %{"risk" => "high"},
      "lifecycle_status" => "awaiting_author",
      "status" => "WAITING_USER"
    }

    turn_result = %{
      "schema_version" => "3.0-draft",
      "turn_id" => turn_id,
      "frame_ref" => "frame-chan-1",
      "status" => "needs_confirmation",
      "phase" => "awaiting_author",
      "assistant_message" => %{"text" => "需要作者确认后才能生成角色设定。"},
      "available_actions" => [confirm, reject],
      "behavior_state" => %{"active" => active, "history" => []},
      "plan" => plan,
      "ui_cards" => [],
      "trace_summary" => %{
        "trace_ref" => "trace:#{turn_id}",
        "source_turn_ref" => user_turn_id,
        "decision_type" => "confirmation_required"
      }
    }

    {:ok, _} =
      InteractionLifecycle.call(:receive, %{
        workspace_id: work_id,
        session_id: session_id,
        run_id: run_id,
        turn_id: user_turn_id,
        text: "给陆沉舟设计一个底层散修人物设定，保持为待采纳草稿。"
      })

    {:ok, _} =
      InteractionLifecycle.call(:result, %{
        workspace_id: work_id,
        session_id: session_id,
        run_id: run_id,
        turn_result: turn_result
      })

    %{
      turn_id: turn_id,
      run_id: run_id,
      confirm: confirm,
      reject: reject,
      behavior_id: behavior_id
    }
  end

  defp enable_real_persistence do
    previous = Application.fetch_env(:novel_web, :persistence)
    Application.put_env(:novel_web, :persistence, inject_real_persistence: true)

    on_exit(fn -> restore_persistence(previous) end)
  end

  defp restore_persistence({:ok, value}),
    do: Application.put_env(:novel_web, :persistence, value)

  defp restore_persistence(:error), do: Application.delete_env(:novel_web, :persistence)

  defp receive_turn_result(timeout \\ 5_000) do
    receive do
      %Phoenix.Socket.Broadcast{event: "turn_result", payload: payload} -> payload
      %Phoenix.Socket.Message{event: "turn_result", payload: payload} -> payload
      {:agent_event, _event} -> receive_turn_result(timeout)
      {:agent_run_state_snapshot, _run_ref, _result} -> receive_turn_result(timeout)
    after
      timeout -> flunk("no turn_result received")
    end
  end

  defp action_params(source) do
    source.confirm
    |> Map.put("source_turn_ref", source.turn_id)
  end
end

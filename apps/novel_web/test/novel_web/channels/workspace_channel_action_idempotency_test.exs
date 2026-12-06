defmodule NovelWeb.WorkspaceChannelActionIdempotencyTest do
  use NovelPersistence.DataCase, async: false

  import Phoenix.ChannelTest

  alias NovelApplication.{WorkService, WorkSessionService}
  alias NovelPersistence.Schemas.AuthorActionReceipt
  alias NovelPersistence.{TraceRepository, WorkSessionRepo}
  alias NovelWeb.{UserSocket, WorkspaceChannel}

  @endpoint NovelWeb.Endpoint

  test "persisted receipt suppresses duplicate dispatch without a socket-local ledger" do
    {work, session_id, socket} = create_work_and_socket("B71 idempotent duplicate")
    {source, socket} = seed_adoption_confirmation_source(work.id, session_id, socket)
    action = action_params(source, source.confirm)

    assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, socket} =
             WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

    receipt = Repo.get_by!(AuthorActionReceipt, behavior_ref: source.behavior_id)

    # B58 CP2：确认动作的 approval 投影随 receipt 持久化；真实采纳确认对应 canon 变更策略。
    assert receipt.result["approval_policy_ref"] == "approval_policy.high_risk_canon_change"
    assert receipt.result["risk_class"] == "HIGH"
    assert receipt.result["decision"] == "CONFIRMED"
    assert receipt.result["decided_by"] == "author"
    assert receipt.result["target_type"] == "prose_fragment"

    # VS-00L §16.14：首次受理必须向 topic 广播本次已提交的作者决定结果（新事实）。
    decision_turn_id = receive_broadcast("turn_result", 10_000) |> payload_turn_id()
    assert decision_turn_id == receipt.result["turn_id"]
    refute decision_turn_id == source.turn_id

    subscriptions_before = subscription_count(work.id, session_id)
    receipts_before = Repo.aggregate(AuthorActionReceipt, :count, :id)

    assert {:reply, {:ok, %{received: true, duplicate: true} = duplicate_ack}, _socket} =
             WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

    assert subscription_count(work.id, session_id) == subscriptions_before

    expected_action_id = source.confirm["action_id"]
    expected_receipt_id = receipt.id

    assert_broadcast("action_result", %{
      duplicate: true,
      action_id: ^expected_action_id,
      receipt_id: ^expected_receipt_id,
      turn_id: ^decision_turn_id
    })

    # 重传只回查同一 receipt：不新增 topic turn_result 广播，已提交结果只经
    # 回执 facts 回放（前端重连回放另有 join 路径）。
    refute_broadcast("turn_result", %{}, 50)

    assert Enum.any?(duplicate_ack.turn_results, &(payload_turn_id(&1) == decision_turn_id))
    assert Repo.aggregate(AuthorActionReceipt, :count, :behavior_ref) == 1
    assert Repo.aggregate(AuthorActionReceipt, :count, :id) == receipts_before
  end

  test "persisted same key different payload is rejected without second dispatch" do
    {work, session_id, socket} = create_work_and_socket("B71 idempotent conflict")
    {source, socket} = seed_adoption_confirmation_source(work.id, session_id, socket)

    action =
      Map.put(action_params(source, source.confirm), "payload", %{"edited_content" => "第一次提交"})

    assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, socket} =
             WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

    receipts_before = Repo.aggregate(AuthorActionReceipt, :count, :id)
    changed = Map.put(action, "payload", %{"edited_content" => "同键异内容"})

    assert {:reply, {:error, %{reason: :idempotency_payload_conflict}}, _socket} =
             WorkspaceChannel.handle_in("author_action", %{"action" => changed}, socket)

    assert Repo.aggregate(AuthorActionReceipt, :count, :behavior_ref) == 1
    assert Repo.aggregate(AuthorActionReceipt, :count, :id) == receipts_before
  end

  test "persisted adoption action records state trace refs for replay" do
    {:ok, work} =
      WorkService.create(%{
        "title" => "AU07 state trace work",
        "genre" => "悬疑",
        "core_selling_point" => "采纳状态变更必须可回放"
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

    source_turn = %{
      turn_id: "turn-au07-state-source",
      frame_ref: "frame-au07-state-source",
      work_id: work.id,
      trace_summary: %{trace_ref: "trace-au07-state-source"},
      available_actions: [
        %{
          action_id: "accept:as-au07-state-1",
          action_type: "accept",
          target_ref: "as-au07-state-1",
          idempotency_key: "idem:turn-au07-state-source:accept:as-au07-state-1",
          enabled: true
        }
      ],
      adoption_state: %{
        pending: [
          %{
            artifact_id: "as-au07-state-1",
            artifact_type: :prose_fragment,
            adoption_status: "TENTATIVE",
            requires_adoption: true,
            source_tool_result_ref: "tool-result-au07-state",
            work_id: work.id,
            payload: %{
              title: "第01章：雨夜",
              items: [
                %{
                  title: "第01章：雨夜",
                  body: "雨夜里，旧钟楼的灯忽明忽暗。"
                }
              ]
            }
          }
        ],
        resolved: []
      }
    }

    {:ok, _} =
      NovelPersistence.MemoryLog.record(%{
        workspace_id: work.id,
        session_id: session_id,
        turn_id: source_turn.turn_id,
        role: "assistant",
        content: %{text: "待采纳正文", turn_result: source_turn},
        source_ref: source_turn.turn_id,
        scope_ref: work.id
      })

    socket = assign_server_turn(socket, source_turn)

    assert {:reply, {:ok, %{received: true, action_status: "accepted"}}, _socket} =
             WorkspaceChannel.handle_in(
               "author_action",
               %{
                 "action" => %{
                   "action_id" => "accept:as-au07-state-1",
                   "action_type" => "accept",
                   "target_ref" => "as-au07-state-1",
                   "source_turn_ref" => "turn-au07-state-source",
                   "idempotency_key" => "idem:turn-au07-state-source:accept:as-au07-state-1"
                 }
               },
               socket
             )

    assert_broadcast("turn_result", %{
      turn_id: adopt_turn_id,
      trace_summary: %{
        trace_ref: trace_ref,
        state_trace_refs: [%{state_trace_ref: state_trace_ref}]
      },
      adoption_state: %{
        resolved: [%{state_trace_ref: state_trace_ref}]
      },
      projection_refs: [%{source_state_trace_ref: state_trace_ref}],
      truthfulness: %{artifact_adopted: true, production_write_performed: true}
    })

    assert trace_ref == "trace:#{adopt_turn_id}"

    assert [trace_record] = TraceRepository.list_by_turn(adopt_turn_id)
    assert trace_record.trace_id == trace_ref
    assert trace_record.decision_type == "adopt_tentative"
    assert [%{"state_trace_ref" => ^state_trace_ref}] = trace_record.state_trace_refs
    assert "state_trace_recorded" in trace_record.event_order
    assert "projection_hint_emitted" in trace_record.event_order
  end

  test "persisted cancel waiting action records terminal behavior trace refs for replay" do
    {work, session_id, socket} = create_work_and_socket("AU07 behavior trace work")
    {source, socket} = seed_adoption_confirmation_source(work.id, session_id, socket)
    reject = action_params(source, source.reject)

    assert {:reply, {:ok, %{received: true, action_status: "cancelled"}}, _socket} =
             WorkspaceChannel.handle_in("author_action", %{"action" => reject}, socket)

    receipt = Repo.get_by!(AuthorActionReceipt, behavior_ref: source.behavior_id)
    cancel_turn_id = receipt.result["turn_id"]

    turn_result = WorkSessionRepo.turn_result(work.id, cancel_turn_id)
    assert turn_result["trace_summary"]["trace_ref"] == "trace:#{cancel_turn_id}"

    assert [
             %{
               "behavior_ref" => behavior_ref,
               "event_type" => "cancelled",
               "event_turn_ref" => ^cancel_turn_id,
               "resolution_ref" => resolution_ref,
               "next_status" => "cancelled"
             }
           ] = turn_result["trace_summary"]["behavior_trace_refs"]

    assert behavior_ref == source.behavior_id
    assert resolution_ref == "behavior_resolution:#{cancel_turn_id}"

    assert [trace_record] = TraceRepository.list_by_turn(cancel_turn_id)
    assert trace_record.trace_id == "trace:#{cancel_turn_id}"
    assert trace_record.decision_type == "cancel_confirmation"
  end

  defp create_work_and_socket(title) do
    {:ok, work} =
      WorkService.create(%{
        "title" => title,
        "genre" => "赛博修仙",
        "core_selling_point" => "作者动作必须形成真实运行事实"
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

  defp seed_adoption_confirmation_source(work_id, session_id, socket) do
    unique = System.unique_integer([:positive])
    draft_turn_id = "turn_draft_idem_#{unique}"
    artifact_id = "as_confirm_idem_#{unique}"
    accept_key = "idem:#{draft_turn_id}:accept:#{artifact_id}"

    draft_turn = %{
      turn_id: draft_turn_id,
      frame_ref: "frame_draft_idem_#{unique}",
      work_id: work_id,
      trace_summary: %{trace_ref: "trace:#{draft_turn_id}"},
      available_actions: [
        %{
          action_id: "accept:#{artifact_id}",
          action_type: "accept",
          target_ref: artifact_id,
          idempotency_key: accept_key,
          enabled: true
        }
      ],
      adoption_state: %{
        pending: [
          %{
            artifact_id: artifact_id,
            artifact_type: :prose_fragment,
            adoption_status: "TENTATIVE",
            requires_adoption: true,
            risk_hint: :high,
            source_tool_result_ref: "tool_result_idem_#{unique}",
            work_id: work_id,
            payload: %{
              title: "第01章：雪夜试剑",
              items: [
                %{
                  title: "第01章：雪夜试剑",
                  body: "陆沉舟提着半截断剑站在山门雪地里。"
                }
              ]
            }
          }
        ],
        resolved: []
      }
    }

    {:ok, _} =
      NovelPersistence.MemoryLog.record(%{
        workspace_id: work_id,
        session_id: session_id,
        turn_id: draft_turn_id,
        role: "assistant",
        content: %{text: "高风险待采纳正文", turn_result: draft_turn},
        source_ref: draft_turn_id,
        scope_ref: work_id
      })

    socket = assign_server_turn(socket, draft_turn)

    assert {:reply, {:ok, %{received: true, action_status: "needs_confirmation"}}, socket} =
             WorkspaceChannel.handle_in(
               "author_action",
               %{
                 "action" => %{
                   "action_id" => "accept:#{artifact_id}",
                   "action_type" => "accept",
                   "target_ref" => artifact_id,
                   "source_turn_ref" => draft_turn_id,
                   "idempotency_key" => accept_key
                 }
               },
               socket
             )

    _ = receive_broadcast("action_result", 5_000)
    confirm_turn = receive_broadcast("turn_result", 5_000)
    confirm_turn_id = payload_turn_id(confirm_turn)
    persisted = WorkSessionRepo.turn_result(work_id, confirm_turn_id)
    behavior_id = get_in(persisted, ["behavior_state", "active", "behavior_id"])
    actions = persisted["available_actions"] || []

    confirm = Enum.find(actions, &(&1["action_type"] == "confirm_before_execute"))
    reject = Enum.find(actions, &(&1["action_type"] == "reject_or_cancel_confirmation"))
    assert is_map(confirm) and is_map(reject)

    {%{
       turn_id: confirm_turn_id,
       behavior_id: behavior_id,
       artifact_id: artifact_id,
       confirm: confirm,
       reject: reject
     }, socket}
  end

  defp action_params(source, action) do
    Map.put(action, "source_turn_ref", source.turn_id)
  end

  defp payload_turn_id(payload), do: payload[:turn_id] || payload["turn_id"]

  # 只消费 topic 广播（`%Phoenix.Socket.Broadcast{}`），与 `assert_broadcast/3`、
  # `refute_broadcast/3` 的匹配语义保持一致。
  #
  # 本测试在测试进程内直接调用 `WorkspaceChannel.handle_in/3`，而 join 起的真实
  # channel 进程同样订阅了 topic：一次 `broadcast!/3` 会以 `%Broadcast{}`（测试进程
  # 直接订阅）和 `%Message{}`（channel 进程默认 handle_out 推给 transport）两种形态
  # 同时到达。若这里连 `%Message{}` 一并消费，后续 `refute_broadcast` 会把**同一次**
  # 广播的 `%Broadcast{}` 形态误判成第二次广播。生产客户端只收到一份 Message 帧。
  defp receive_broadcast(event, timeout) do
    receive do
      %Phoenix.Socket.Broadcast{event: ^event, payload: payload} ->
        payload

      {:agent_event, _event} ->
        receive_broadcast(event, timeout)

      {:agent_run_state_snapshot, _run_ref, _result} ->
        receive_broadcast(event, timeout)
    after
      timeout -> flunk("no #{event} broadcast received")
    end
  end

  defp assign_server_turn(socket, %{turn_id: turn_id} = turn_result) do
    turn_results = Map.put(socket.assigns[:turn_results_by_id] || %{}, turn_id, turn_result)

    socket
    |> Phoenix.Socket.assign(:turn_results_by_id, turn_results)
  end

  defp subscription_count(work_id, session_id) do
    NovelApplication.AgentEventRegistry
    |> Registry.lookup({work_id, session_id})
    |> length()
  end
end

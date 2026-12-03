defmodule NovelPersistence.InteractionLifecycleTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelDomain.DialogueContext
  alias NovelPersistence.{InteractionLifecycle, MemoryLog, Repo, WorkRepo, WorkSessionRepo}

  setup do
    :ok = Sandbox.checkout(Repo)
    {:ok, work} = WorkRepo.create(%{title: "消息闭环"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})

    %{
      work: work,
      session: session,
      attrs: %{
        workspace_id: work.id,
        session_id: session.id,
        turn_id: "input-1",
        run_id: "run-1",
        text: "  作者原文\n第二行  ",
        status: :running
      }
    }
  end

  test "按 work/session/run/turn 精确读取当前 receipt，保留 Unicode 与空白", %{attrs: attrs} do
    raw = "\t 作者答复 Ω é\n第二行  "
    current = %{attrs | turn_id: "input-1:steer:2", text: raw}
    assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)
    assert {:ok, _} = InteractionLifecycle.call(:receive, current)

    assert {:ok, %{turn_id: "input-1:steer:2", text: ^raw}} =
             InteractionLifecycle.call(:input, current)

    assert {:ok, %{text: original}} = InteractionLifecycle.call(:input, attrs)
    assert original == attrs.text

    for overrides <- [
          %{workspace_id: "other-work"},
          %{session_id: "other-session"},
          %{run_id: "other-run"},
          %{turn_id: "input-missing"}
        ] do
      assert {:error, :received_input_not_found} =
               InteractionLifecycle.call(:input, Map.merge(current, overrides))
    end
  end

  test "同一条作者原话重传时必须保留实际审读裁决来源", %{attrs: attrs} do
    ref = Ecto.UUID.generate()
    from_finding = Map.put(attrs, :finding_receipt_ref, ref)
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, from_finding)
    assert {:ok, %{duplicate?: true}} = InteractionLifecycle.call(:receive, from_finding)

    for other <- [attrs, %{from_finding | finding_receipt_ref: Ecto.UUID.generate()}] do
      assert {:error, :input_identity_conflict} = InteractionLifecycle.call(:receive, other)
    end
  end

  test "当前 receipt 读取不受最近 80 条历史窗口或 600 字预览影响", %{attrs: attrs} do
    raw = "  " <> String.duplicate("原文 Ω\n", 220) <> "尾部  "
    current = %{attrs | text: raw}
    assert {:ok, _} = InteractionLifecycle.call(:receive, current)

    for n <- 1..81 do
      assert {:ok, _} =
               InteractionLifecycle.call(
                 :receive,
                 %{attrs | turn_id: "later-#{n}", run_id: "later-run-#{n}", text: "后续消息 #{n}"}
               )
    end

    context = InteractionLifecycle.context(attrs.workspace_id, attrs.session_id)
    refute Enum.any?(context.author_inputs, &(&1.turn_ref == attrs.turn_id))
    assert {:ok, %{text: ^raw}} = InteractionLifecycle.call(:input, current)
  end

  test "接收保留字节，同身份重传复用运行，不同内容拒绝", %{attrs: attrs} do
    assert {:ok, %{run_id: "run-1", duplicate?: false}} =
             InteractionLifecycle.call(:receive, attrs)

    assert {:ok, %{run_id: "run-1", duplicate?: true}} =
             InteractionLifecycle.call(:receive, %{attrs | run_id: "run-2"})

    assert {:error, :input_identity_conflict} =
             InteractionLifecycle.call(:receive, %{attrs | text: "替换原文"})

    assert [entry] = MemoryLog.transcript(attrs.session_id)
    assert entry.content["text"] == attrs.text
    refute Map.has_key?(entry.content, "generate_micro_plan")
    assert entry.content["message_handling"]["status"] == "created"
  end

  test "历史接收记录的旧规划元数据不改变作者消息身份且不改写原件", %{attrs: attrs} do
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, attrs)
    assert [entry] = MemoryLog.transcript(attrs.session_id)

    original = Map.put(entry.content, "generate_micro_plan", true)
    entry |> Ecto.Changeset.change(content: original) |> Repo.update!()

    assert {:ok, "run-1"} = InteractionLifecycle.received_user_run(attrs)
    assert {:ok, %{duplicate?: true}} = InteractionLifecycle.call(:receive, attrs)

    assert {:error, :input_identity_conflict} =
             InteractionLifecycle.call(:receive, %{attrs | text: "不同原文"})

    assert [restored] = MemoryLog.transcript(attrs.session_id)
    assert restored.content == original
  end

  test "新请求的恢复方式随原话接收，重传不能改变或隐去持久选择", %{attrs: attrs} do
    durable = Map.put(attrs, :run_mode, :durable)
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, durable)
    assert {:ok, "run-1"} = InteractionLifecycle.received_user_run(durable)

    assert {:ok, %{duplicate?: true}} =
             InteractionLifecycle.call(:receive, %{durable | run_id: "other-run"})

    for other <- [attrs, Map.put(attrs, :run_mode, "bounded")] do
      assert {:error, :input_identity_conflict} = InteractionLifecycle.received_user_run(other)
      assert {:error, :input_identity_conflict} = InteractionLifecycle.call(:receive, other)
    end

    assert [entry] = MemoryLog.transcript(attrs.session_id)
    assert entry.content["text"] == attrs.text
    assert entry.content["run_mode"] == "durable"
    assert entry.content["agent_run_id"] == attrs.run_id
  end

  test "作者执行限制与同次接收身份绑定，不能省略或替换", %{attrs: attrs} do
    restricted = Map.put(attrs, :author_limits, %{max_steps: 1})
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, restricted)
    assert {:ok, "run-1"} = InteractionLifecycle.received_user_run(restricted)

    assert {:ok, %{duplicate?: true}} =
             InteractionLifecycle.call(
               :receive,
               Map.put(restricted, :author_limits, %{"max_steps" => 1})
             )

    for changed <- [attrs, Map.put(attrs, :author_limits, %{max_steps: 2})] do
      assert {:error, :input_identity_conflict} = InteractionLifecycle.received_user_run(changed)
      assert {:error, :input_identity_conflict} = InteractionLifecycle.call(:receive, changed)
    end

    assert [entry] = MemoryLog.transcript(attrs.session_id)
    assert entry.content["author_limits"] == %{"max_steps" => 1}
    assert entry.content["text"] == attrs.text
  end

  test "同一作者提交的章节选择不可在重传时替换或省略", %{attrs: attrs} do
    ref = "chapter:#{Ecto.UUID.generate()}"
    bound = Map.put(attrs, :draft_chapter_ref, ref)
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, bound)
    assert {:ok, "run-1"} = InteractionLifecycle.received_user_run(bound)

    assert {:error, :input_identity_conflict} =
             InteractionLifecycle.received_user_run(
               Map.put(bound, :draft_chapter_ref, "chapter:#{Ecto.UUID.generate()}")
             )

    assert {:error, :input_identity_conflict} = InteractionLifecycle.received_user_run(attrs)
    assert [entry] = MemoryLog.transcript(attrs.session_id)
    assert entry.content["draft_chapter_ref"] == ref
  end

  test "同一作者提交的下一卷范围不可在重传时替换或省略", %{attrs: attrs} do
    scope = %{
      next_seq: 2,
      current_volume_seq: 1,
      current_volume_title: "第一卷",
      next_chapter_seq: 4,
      existing_volume_count: 1,
      existing_chapter_count: 3
    }

    bound = Map.put(attrs, :volume_scope, scope)
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, bound)
    assert {:ok, "run-1"} = InteractionLifecycle.received_user_run(bound)

    for other <- [attrs, Map.put(bound, :volume_scope, %{scope | next_chapter_seq: 5})] do
      assert {:error, :input_identity_conflict} = InteractionLifecycle.received_user_run(other)
      assert {:error, :input_identity_conflict} = InteractionLifecycle.call(:receive, other)
    end

    assert [entry] = MemoryLog.transcript(attrs.session_id)
    assert entry.content["volume_scope"] == Jason.decode!(Jason.encode!(scope))
  end

  test "结果去重与终态回填不覆盖作者原文", %{attrs: attrs} do
    assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)

    result = %{
      turn_id: "result-1",
      assistant_message: %{text: "读取完成，没有写入。"},
      truthfulness: %{production_write_performed: false}
    }

    result_attrs = Map.put(attrs, :turn_result, result)
    assert {:ok, :recorded} = InteractionLifecycle.call(:result, result_attrs)
    assert {:ok, :recorded} = InteractionLifecycle.call(:result, result_attrs)
    assert {:ok, :recorded} = InteractionLifecycle.call(:status, %{attrs | status: :completed})
    assert [user, assistant] = MemoryLog.transcript(attrs.session_id)
    assert user.content["text"] == attrs.text
    assert user.content["message_handling"]["result_turn_refs"] == ["result-1"]
    assert is_binary(user.content["message_handling"]["processed_at"])
    assert assistant.content["turn_result"]["truthfulness"]["production_write_performed"] == false
    assert assistant.content["turn_result"]["interaction_id"] == assistant.id

    assert InteractionLifecycle.bind_result_identity(result, result_attrs).interaction_id ==
             assistant.id

    assert [receipt] =
             InteractionLifecycle.receipt_results(
               attrs.workspace_id,
               attrs.session_id,
               attrs.run_id
             )

    assert receipt["interaction_id"] == assistant.id
    assert receipt["work_id"] == attrs.workspace_id
    assert receipt["session_id"] == attrs.session_id

    context = InteractionLifecycle.context(attrs.workspace_id, attrs.session_id)
    assert [%{text: "读取完成，没有写入。"}] = context.recent_results
  end

  test "已接收的本轮输入不在最近对话中重复注入，但来源投影始终可查", %{attrs: attrs} do
    assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)
    fetcher = NovelPersistence.WorkspaceContext.context_fetcher_with_query()

    assert {:ok, %DialogueContext{conversation_summary: nil, interaction_state: state}} =
             fetcher.(attrs.workspace_id, attrs.text, attrs.session_id)

    assert [%{text: text}] = state.author_inputs
    assert text == attrs.text
    assert {:ok, _} = InteractionLifecycle.call(:status, %{attrs | status: :completed})

    assert {:ok, %DialogueContext{conversation_summary: summary}} =
             fetcher.(attrs.workspace_id, "下一句", attrs.session_id)

    assert summary =~ attrs.text
  end

  test "失败和取消仍能恢复收到的消息", %{attrs: attrs} do
    for status <- [:failed, :cancelled] do
      attrs = %{attrs | turn_id: "input-#{status}", run_id: "run-#{status}"}
      assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)
      assert {:ok, _} = InteractionLifecycle.call(:status, %{attrs | status: status})
    end

    assert entries = MemoryLog.transcript(attrs.session_id)

    assert Enum.map(entries, & &1.content["message_handling"]["status"]) == [
             "failed",
             "cancelled"
           ]

    assert Enum.all?(entries, &(&1.content["text"] == attrs.text))
  end

  test "steer 后的新回应不会覆盖先前回应或倒置消息顺序", %{attrs: attrs} do
    assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)
    result = %{turn_id: attrs.turn_id, assistant_message: %{text: "请补充。"}}

    assert {:ok, _} =
             InteractionLifecycle.call(
               :result,
               Map.merge(attrs, %{turn_result: result, goal_version: 1})
             )

    assert {:ok, _} =
             InteractionLifecycle.call(:receive, %{
               attrs
               | turn_id: "input-1:steer:2",
                 text: "补充内容"
             })

    result = put_in(result, [:assistant_message, :text], "已回应补充内容。")
    result_attrs = Map.merge(attrs, %{turn_result: result, goal_version: 2})
    assert {:ok, _} = InteractionLifecycle.call(:result, result_attrs)
    assert {:ok, _} = InteractionLifecycle.call(:result, result_attrs)

    assert Enum.map(MemoryLog.transcript(attrs.session_id), & &1.content["text"]) ==
             [attrs.text, "请补充。", "补充内容", "已回应补充内容。"]

    [earlier, later] =
      MemoryLog.transcript(attrs.session_id) |> Enum.filter(&(&1.role == "assistant"))

    assert earlier.id != later.id

    assert [
             %{"interaction_id" => early_id, "assistant_message" => %{"text" => "请补充。"}},
             %{"interaction_id" => late_id, "assistant_message" => %{"text" => "已回应补充内容。"}}
           ] =
             InteractionLifecycle.receipt_results(
               attrs.workspace_id,
               attrs.session_id,
               attrs.run_id
             )

    assert early_id == earlier.id
    assert late_id == later.id
    assert later.content["turn_result"]["interaction_id"] == later.id

    assert InteractionLifecycle.bind_result_identity(result, result_attrs).interaction_id ==
             later.id
  end

  test "运行完成和追问不清除待采纳，作者采纳回执才改变投影", %{attrs: attrs} do
    assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)

    pending = %{
      artifact_id: "artifact-1",
      adoption_status: "tentative",
      payload: %{source_tool_result_ref: "author_input:input-1"}
    }

    result = %{
      turn_id: "result-1",
      assistant_message: %{text: "等待作者采纳。"},
      adoption_state: %{pending: [pending], resolved: []}
    }

    assert {:ok, _} = InteractionLifecycle.call(:result, Map.put(attrs, :turn_result, result))
    assert {:ok, _} = InteractionLifecycle.call(:status, %{attrs | status: :completed})

    assert [%{"adoption_status" => "TENTATIVE"}] =
             InteractionLifecycle.context(attrs.workspace_id, attrs.session_id).pending_adoptions

    resolved =
      put_in(result, [:adoption_state], %{
        pending: [],
        resolved: [%{pending | adoption_status: "accepted"}]
      })

    assert {:ok, _} =
             MemoryLog.record(%{
               workspace_id: attrs.workspace_id,
               session_id: attrs.session_id,
               turn_id: "adoption-1",
               role: "assistant",
               content: %{text: "已采纳", turn_result: resolved}
             })

    context = InteractionLifecycle.context(attrs.workspace_id, attrs.session_id)
    assert context.pending_adoptions == []

    assert [%{"artifact_id" => "artifact-1", "adoption_status" => "ACCEPTED"}] =
             context.resolved_adoptions
  end

  test "新受理输入必须属于真实作品会话，不生成跨域receipt", %{attrs: attrs} do
    {:ok, other_work} = WorkRepo.create(%{title: "另一作品"})
    {:ok, other_session} = WorkSessionRepo.create(%{work_id: other_work.id})

    for wrong <- [
          %{attrs | session_id: other_session.id},
          %{attrs | session_id: Ecto.UUID.generate()},
          %{attrs | session_id: "not-a-session"},
          %{attrs | workspace_id: other_work.id}
        ] do
      assert {:error, :author_input_scope_mismatch} = InteractionLifecycle.call(:receive, wrong)

      assert {:error, :received_input_not_found} =
               InteractionLifecycle.receipt_input(
                 wrong.workspace_id,
                 wrong.session_id,
                 wrong.run_id
               )
    end

    assert {:ok, %{source_turn_ref: ref, duplicate?: false}} =
             InteractionLifecycle.call(:receive, attrs)

    assert ref == attrs.turn_id

    assert {:ok, %{turn_id: ^ref, content: %{"text" => text}}} =
             InteractionLifecycle.receipt_input(
               attrs.workspace_id,
               attrs.session_id,
               attrs.run_id
             )

    assert text == attrs.text
  end

  test "相同 turn 编号按作品和会话隔离", %{attrs: attrs} do
    assert {:ok, _} = InteractionLifecycle.call(:receive, attrs)
    {:ok, other_work} = WorkRepo.create(%{title: "另一作品"})
    {:ok, other_session} = WorkSessionRepo.create(%{work_id: other_work.id})
    other = %{attrs | workspace_id: other_work.id, session_id: other_session.id, text: "另一原文"}
    assert {:ok, %{duplicate?: false}} = InteractionLifecycle.call(:receive, other)
    assert InteractionLifecycle.context(attrs.workspace_id, other_session.id) == %{}

    assert [%{text: "另一原文"}] =
             InteractionLifecycle.context(other_work.id, other_session.id).author_inputs

    {:ok, same_work_session} = WorkSessionRepo.create(%{work_id: attrs.workspace_id})

    assert InteractionLifecycle.context(attrs.workspace_id, same_work_session.id).author_inputs ==
             []
  end
end

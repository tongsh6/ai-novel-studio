defmodule NovelWeb.WorkspaceChannelAgentEventsTest do
  @moduledoc """
  E1（双向审核 P2）：断线重连后按 run 补拉作者可见事件序列（`agent_events_since`）。

  只读接口：归属按持久 run 记录校验（dead run 也可补拉）；只返回 author-visible 事件，
  形状与实时 `agent_event` 广播一致。
  """

  use NovelPersistence.DataCase, async: false

  import Phoenix.ChannelTest

  alias NovelCommon.Contracts.AgentEvent
  alias NovelPersistence.{AgentRunLog, WorkRepo, WorkSessionRepo}
  alias NovelWeb.{UserSocket, WorkspaceChannel}

  @endpoint NovelWeb.Endpoint

  setup do
    {:ok, work} = WorkRepo.create(%{title: "事件补拉"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})
    run_id = "run_events_#{System.unique_integer([:positive, :monotonic])}"
    ctx = %{work: work, session: session, run_id: run_id}

    {:ok, _} = upsert_run(ctx, run_id, session.id)

    for {sequence, visibility, event_type, summary} <- [
          {1, "author", "run_started", "已开始"},
          {2, "developer", "provider_progress", "开发进展"},
          {3, "author", "plan_adjusted", "已收到调整"}
        ] do
      {:ok, _} =
        AgentRunLog.insert_event(%{
          id: "evt_#{run_id}_#{sequence}",
          run_id: run_id,
          sequence: sequence,
          event_type: event_type,
          visibility: visibility,
          summary: summary
        })
    end

    {:ok, ctx}
  end

  test "returns author-visible events after since_sequence in real channel", ctx do
    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => ctx.run_id, "since_sequence" => 1})
    assert_reply(ref, :ok, %{events: events})

    assert Enum.map(events, & &1.sequence) == [3]
    assert Enum.map(events, & &1.event_type) == ["plan_adjusted"]
    assert Enum.map(events, & &1.visibility) == ["author"]
    assert Enum.map(events, & &1.summary) == ["已收到调整"]
  end

  test "defaults missing since_sequence to zero", ctx do
    socket = join_workspace(ctx)
    ref = push(socket, "agent_events_since", %{"run_id" => ctx.run_id})
    assert_reply(ref, :ok, %{events: events})

    assert Enum.map(events, & &1.sequence) == [1, 3]
  end

  test "rejects run outside the joined work/session scope", ctx do
    {:ok, other_work} = WorkRepo.create(%{title: "其它作品"})
    {:ok, other_session} = WorkSessionRepo.create(%{work_id: other_work.id})
    other_run_id = "run_events_other_#{System.unique_integer([:positive, :monotonic])}"

    {:ok, _} =
      upsert_run(ctx, other_run_id, other_session.id, %{
        workspace_id: other_work.id,
        work_id: other_work.id
      })

    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => other_run_id, "since_sequence" => 0})
    assert_reply(ref, :error, %{reason: _reason})
  end

  test "rejects a run from another session of the joined work", ctx do
    {:ok, other_session} = WorkSessionRepo.create(%{work_id: ctx.work.id})
    other_run_id = "run_events_session_#{System.unique_integer([:positive, :monotonic])}"

    {:ok, _} = upsert_run(ctx, other_run_id, other_session.id)

    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => other_run_id, "since_sequence" => 0})
    assert_reply(ref, :error, %{reason: "run_scope_mismatch"})
  end

  test "keeps a dead run readable from persisted ownership", ctx do
    {:ok, _} =
      upsert_run(ctx, ctx.run_id, ctx.session.id, %{status: "completed", phase: "stopped"})

    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => ctx.run_id, "since_sequence" => 2})
    assert_reply(ref, :ok, %{events: events})

    assert Enum.map(events, & &1.sequence) == [3]
  end

  test "matches the live agent_event wire shape", ctx do
    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => ctx.run_id, "since_sequence" => 2})
    assert_reply(ref, :ok, %{events: [historical]})

    live = %AgentEvent{
      event_id: "evt_live_#{ctx.run_id}",
      run_ref: ctx.run_id,
      step_ref: "step-live",
      sequence: 9,
      event_type: :plan_adjusted,
      visibility: :author,
      summary: "实时形状",
      reason_codes: ["live_reason"],
      refs: ["live_ref"],
      payload: %{"text" => "实时"},
      emitted_at: ~U[2026-11-04 00:00:00.000000Z]
    }

    send(socket.channel_pid, {:agent_event, live})
    assert_push("agent_event", live_payload)

    assert Enum.sort(Map.keys(historical)) == Enum.sort(Map.keys(live_payload))

    run_id = ctx.run_id
    event_id = "evt_#{run_id}_3"
    work_id = ctx.work.id
    session_id = ctx.session.id

    assert %{
             event_id: ^event_id,
             run_ref: ^run_id,
             run_id: ^run_id,
             step_ref: nil,
             sequence: 3,
             event_type: "plan_adjusted",
             visibility: "author",
             summary: "已收到调整",
             reason_codes: [],
             refs: [],
             payload: %{},
             workspace_id: ^work_id,
             work_id: ^work_id,
             session_id: ^session_id,
             emitted_at: emitted_at
           } = historical

    assert is_binary(emitted_at)
  end

  test "applies the existing author-safe payload projection", ctx do
    {:ok, _} =
      AgentRunLog.insert_event(%{
        id: "evt_#{ctx.run_id}_4",
        run_id: ctx.run_id,
        sequence: 4,
        event_type: "run_completed",
        visibility: "author",
        summary: "已完成",
        payload: %{
          "text" => "可见",
          "turn_result" => %{"secret" => true},
          "checkpoint_data" => %{"secret" => true},
          "nested" => %{"turn_result" => 1, "ok" => true}
        }
      })

    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => ctx.run_id, "since_sequence" => 3})
    assert_reply(ref, :ok, %{events: [event]})

    assert event.payload == %{"text" => "可见", "nested" => %{"turn_result" => 1, "ok" => true}}
  end

  test "missing run returns error instead of empty history", ctx do
    socket = join_workspace(ctx)

    ref = push(socket, "agent_events_since", %{"run_id" => "run_missing_events"})
    assert_reply(ref, :error, %{reason: _reason})
  end

  test "R08 P6 broadcasts redacted provider_progress active/advancing/completed without developer leaks",
       ctx do
    socket = join_workspace(ctx)

    send(
      socket.channel_pid,
      {:agent_event,
       %AgentEvent{
         event_id: "evt_prun_start",
         run_ref: ctx.run_id,
         step_ref: "step-quality",
         sequence: 10,
         event_type: :provider_progress,
         visibility: :developer,
         summary: "provider_event:started",
         reason_codes: ["provider_execution_stream", "provider_started"],
         refs: ["provider_run:prun-1", "provider_call:pcall-1"],
         payload: %{
           stage: :provider_execution_recorded,
           provider_lifecycle: "active",
           provider_event_type: :started,
           provider_run_ref: "prun-1",
           provider_call_ref: "pcall-1",
           purpose: "evaluator",
           status: "running",
           goal_version: 1
         },
         emitted_at: DateTime.utc_now()
       }}
    )

    assert_push("agent_event", started)
    assert started.event_type == "provider_progress"
    assert started.visibility == "developer"
    assert started.payload.provider_lifecycle == "active"
    assert started.payload.provider_event_type == "started"

    send(
      socket.channel_pid,
      {:agent_event,
       %AgentEvent{
         event_id: "evt_prun_chunk",
         run_ref: ctx.run_id,
         step_ref: "step-quality",
         sequence: 11,
         event_type: :provider_progress,
         visibility: :developer,
         summary: "provider_event:chunk",
         reason_codes: ["provider_execution_stream", "provider_chunk"],
         refs: ["provider_run:prun-1", "provider_call:pcall-1"],
         payload: %{
           stage: :provider_execution_recorded,
           provider_lifecycle: "advancing",
           provider_event_type: :chunk,
           provider_run_ref: "prun-1",
           provider_call_ref: "pcall-1",
           purpose: "evaluator",
           output_type: "tool_calls",
           chunk_index: 1,
           chunk_content_length: 128,
           accumulated_content_length: 128,
           author_narrative_delta: "开发者未接收文本绝不能外泄",
           author_content_delta: "开发者私有片段绝不能外泄",
           raw_prompt: "不属于公开活动字段的原文",
           system_identity_ref: %{content_hash: "developer-only-identity"},
           diagnostic: %{raw_arguments: "private-tool-argument"},
           goal_version: 1
         },
         emitted_at: DateTime.utc_now()
       }}
    )

    assert_push("agent_event", advancing)
    assert advancing.payload.provider_lifecycle == "advancing"
    assert advancing.payload.output_type == "tool_calls"
    assert advancing.payload.chunk_index == 1
    assert advancing.payload.accumulated_content_length == 128
    refute Map.has_key?(advancing.payload, :author_narrative_delta)
    refute Map.has_key?(advancing.payload, :author_content_delta)
    refute Map.has_key?(advancing.payload, :raw_prompt)
    refute Map.has_key?(advancing.payload, :system_identity_ref)
    refute Map.has_key?(advancing.payload, :diagnostic)

    send(
      socket.channel_pid,
      {:agent_event,
       %AgentEvent{
         event_id: "evt_prun_done",
         run_ref: ctx.run_id,
         step_ref: "step-quality",
         sequence: 12,
         event_type: :provider_progress,
         visibility: :developer,
         summary: "provider_event:final_output",
         reason_codes: ["provider_execution_stream", "provider_final_output"],
         refs: ["provider_run:prun-1", "provider_call:pcall-1"],
         payload: %{
           stage: :provider_execution_recorded,
           provider_lifecycle: "completed",
           provider_event_type: :final_output,
           provider_run_ref: "prun-1",
           provider_call_ref: "pcall-1",
           purpose: "evaluator",
           status: "ok",
           native_tool_call_count: 1,
           native_tool_call_names: ["report_quality_findings"],
           goal_version: 1
         },
         emitted_at: DateTime.utc_now()
       }}
    )

    assert_push("agent_event", completed)
    assert completed.payload.provider_lifecycle == "completed"
    assert completed.payload.provider_event_type == "final_output"
    refute Map.has_key?(completed.payload, :native_tool_call_names)
    refute Map.has_key?(completed.payload, :native_tool_call_count)
    refute inspect(completed) =~ "report_quality_findings"

    # Internal events never acquire author visibility through the activity path.
    send(
      socket.channel_pid,
      {:agent_event,
       %AgentEvent{
         event_id: "evt_internal_progress",
         run_ref: ctx.run_id,
         sequence: 13,
         event_type: :provider_progress,
         visibility: :internal,
         summary: "内部事件",
         payload: %{provider_event_type: :chunk, raw_prompt: "private"},
         emitted_at: DateTime.utc_now()
       }}
    )

    refute_push("agent_event", %{event_id: "evt_internal_progress"}, 100)

    # Genuine author-visible stream bytes are not affected by the developer projection.
    send(
      socket.channel_pid,
      {:agent_event,
       %AgentEvent{
         event_id: "evt_author_chunk",
         run_ref: ctx.run_id,
         sequence: 14,
         event_type: :provider_progress,
         visibility: :author,
         summary: "正文增量",
         payload: %{provider_event_type: :chunk, author_content_delta: " 原文\n"},
         emitted_at: DateTime.utc_now()
       }}
    )

    assert_push("agent_event", %{
      event_id: "evt_author_chunk",
      payload: %{author_content_delta: " 原文\n"}
    })
  end

  defp join_workspace(ctx) do
    {:ok, _, socket} =
      UserSocket
      |> socket("user_id", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:#{ctx.work.id}", %{
        "session_id" => ctx.session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)
    socket
  end

  defp upsert_run(ctx, run_id, session_id, attrs \\ %{}) do
    AgentRunLog.upsert_run(
      Map.merge(
        %{
          id: run_id,
          workspace_id: ctx.work.id,
          work_id: ctx.work.id,
          session_id: session_id,
          parent_turn_ref: "turn-#{run_id}",
          origin_frame_ref: "frame-#{run_id}",
          run_mode: "bounded",
          profile_ref: "conversation_turn_v1",
          status: "running",
          phase: "executing"
        },
        attrs
      )
    )
  end
end

defmodule NovelApplication.ProviderActivityServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.SSEStream
  alias NovelAgent.Provider.SSEStream.AnthropicDecoder
  alias NovelAgent.Provider.SSEStream.ChatDecoder
  alias NovelAgent.Provider.SSEStream.ResponsesDecoder
  alias NovelApplication.ProviderActivityProjector
  alias NovelApplication.ProviderActivityService
  alias NovelApplication.WorkService
  alias NovelCommon.Contracts.ProviderEvent
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.Contracts.ProviderRun
  alias NovelCommon.SystemIdentity
  alias NovelDomain.AgentRun
  alias NovelPersistence.AgentRunLog
  alias NovelPersistence.ProviderRunLog
  alias NovelPersistence.Repo
  alias NovelPersistence.WorkSessionRepo

  setup do
    :ok = Sandbox.checkout(Repo)
    {:ok, work} = WorkService.create(%{title: "ProviderRun 查询作品"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id, title: "当前会话"})
    %{work: work, session: session}
  end

  test "failed SSE executions persist only observed usage across all three wires", %{
    work: work,
    session: session
  } do
    for {decoder, partial, unknown} <- [
          {ChatDecoder,
           "data: {\"usage\":{\"prompt_tokens\":17,\"prompt_tokens_details\":{\"cached_tokens\":0}},\"choices\":[]}\n\ndata: [DONE]\n\n",
           "data: [DONE]\n\n"},
          {AnthropicDecoder,
           "data: {\"type\":\"message_start\",\"message\":{\"usage\":{\"input_tokens\":17,\"cache_read_input_tokens\":0}}}\n\ndata: {\"type\":\"message_stop\"}\n\n",
           "data: {\"type\":\"message_stop\"}\n\n"},
          {ResponsesDecoder,
           "data: {\"type\":\"response.completed\",\"response\":{\"usage\":{\"input_tokens\":17,\"input_tokens_details\":{\"cached_tokens\":0}},\"output\":[]}}\n\n",
           "data: {\"type\":\"response.completed\",\"response\":{\"output\":[]}}\n\n"}
        ],
        {frame, observed?} <- [{partial, true}, {unknown, false}] do
      id = Integer.to_string(System.unique_integer([:positive]))

      ctx = %{
        provider_name: :openai,
        model_name: "fixture",
        provider_call_ref: "pcall-failed-" <> id,
        provider_run_id: "prun-failed-" <> id,
        purpose: :conversation,
        owner_refs: %{}
      }

      source = fn _, _, opts, on_data ->
        opts[:on_request_attempt].()
        :cont = on_data.(frame)
        {:ok, 200, ""}
      end

      owner = self()
      log = fn _, _, _, result, _ -> send(owner, {:failed_log, result}) end

      execution =
        SSEStream.execute(
          %{
            ctx: ctx,
            state: %{model: "fixture", eventsource_fn: source, log_fn: log},
            body: %{},
            url: "http://fixture",
            request_opts: [],
            provider: "openai",
            label: "fixture",
            log_vendor: "openai"
          },
          decoder
        )

      assert {:error, facts} = execution
      assert facts.provider_run.status == :failed
      assert facts.error.type == :invalid_response
      assert facts.output.status == :error
      assert facts.output.output_type == :empty
      assert_receive {:failed_log, {:error, _, %{usage: log_usage}}}

      assert :ok =
               ProviderRunLog.record_execution(execution, %{
                 agent_run_id: "run-failed-" <> id,
                 work_id: work.id,
                 session_id: session.id,
                 parent_turn_ref: "turn-failed-" <> id
               })

      assert :ok =
               ProviderRunLog.record_execution(execution, %{
                 agent_run_id: "run-failed-" <> id,
                 work_id: work.id,
                 session_id: session.id,
                 parent_turn_ref: "turn-failed-" <> id
               })

      output = ProviderRunLog.get_output(ctx.provider_run_id)
      events = ProviderRunLog.list_events(ctx.provider_run_id)
      assert output.status == "error"
      assert List.last(events).event_type == "error"
      usages = Enum.filter(events, &(&1.event_type == "usage_recorded"))

      if observed? do
        expected = %{"input_tokens" => 17, "output_tokens" => nil, "cached_tokens" => 0}
        assert Map.take(output.usage, Map.keys(expected)) == expected
        assert [%{payload: %{"usage" => stored}}] = usages
        assert stored == output.usage
        assert log_usage == facts.output.usage
        assert log_usage.input_tokens == 17
        assert log_usage.output_tokens == nil
        assert log_usage.cached_tokens == 0
      else
        assert output.usage == %{}
        assert log_usage == %{}
        assert usages == []
      end
    end
  end

  # Independent wire cases: absent, explicit zero, partial and complete measurements.
  # The adapter is real; eventsource bytes are controlled, not a live provider response.
  for {decoder, wire} <- [
        {ChatDecoder, :chat},
        {AnthropicDecoder, :anthropic},
        {ResponsesDecoder, :responses}
      ],
      {sample, input, output} <- [
        {:absent, nil, nil},
        {:zero, 0, 0},
        {:partial, 17, nil},
        {:complete, 17, 3}
      ] do
    test "successful #{wire} #{sample} usage preserves wire facts through persisted activity", %{
      work: work,
      session: session
    } do
      decoder = unquote(decoder)
      wire = unquote(wire)
      input = unquote(input)
      output = unquote(output)

      turn_id = "turn-provider-query"
      run_id = "run-provider-query"
      seed_provider_activity!(work.id, session.id, turn_id, run_id)

      {input_key, output_key} = wire_usage_keys(wire)

      usage =
        [{input_key, input}, {output_key, output}]
        |> Enum.reject(fn {_key, value} -> is_nil(value) end)
        |> Map.new()

      frames = usage_response_frames(wire, usage)
      id = Integer.to_string(System.unique_integer([:positive]))

      ctx = %{
        provider_name: :openai,
        model_name: "fixture",
        provider_call_ref: "pcall-usage-" <> id,
        provider_run_id: "prun-usage-" <> id,
        purpose: :conversation,
        owner_refs: %{}
      }

      source = fn _, _, opts, on_data ->
        opts[:on_request_attempt].()
        Enum.each(frames, fn frame -> :cont = on_data.(frame) end)
        {:ok, 200, ""}
      end

      owner = self()
      log = fn _, _, _, result, _ -> send(owner, {:usage_log, result}) end

      execution =
        SSEStream.execute(
          %{
            ctx: ctx,
            state: %{model: "fixture", eventsource_fn: source, log_fn: log},
            body: %{},
            url: "http://fixture",
            request_opts: [],
            provider: "openai",
            label: "fixture",
            log_vendor: "openai"
          },
          decoder
        )

      assert {:ok, facts} = execution
      assert facts.result.content == "完整正文"
      assert facts.result.usage.input_tokens == input
      assert facts.result.usage.output_tokens == output
      assert facts.output.usage.input_tokens == input
      assert facts.output.usage.output_tokens == output
      assert_receive {:usage_log, {:ok, _, %{usage: log_usage}}}
      assert log_usage.input_tokens == input
      assert log_usage.output_tokens == output

      assert :ok =
               ProviderRunLog.record_execution(execution, %{
                 agent_run_id: run_id,
                 work_id: work.id,
                 session_id: session.id,
                 parent_turn_ref: turn_id
               })

      stored = ProviderRunLog.get_output(ctx.provider_run_id)
      assert Map.fetch!(stored.usage, "input_tokens") == input
      assert Map.fetch!(stored.usage, "output_tokens") == output
      events = ProviderRunLog.list_events(ctx.provider_run_id)

      assert [%{payload: %{"usage" => persisted_usage}}] =
               Enum.filter(events, &(&1.event_type == "usage_recorded"))

      assert persisted_usage == stored.usage

      assert {:ok, activity} =
               ProviderActivityService.fetch_turn_activity(work.id, session.id, turn_id)

      assert activity.totals.provider_run_count == 2

      expected_total = expected_activity_total(input, output)

      assert activity.totals.total_tokens == expected_total
    end
  end

  defp wire_usage_keys(:chat), do: {"prompt_tokens", "completion_tokens"}
  defp wire_usage_keys(_wire), do: {"input_tokens", "output_tokens"}

  defp expected_activity_total(input, output) when is_integer(input) and is_integer(output),
    do: 21 + input + output

  defp expected_activity_total(_input, _output), do: nil

  defp usage_response_frames(:chat, usage) do
    [
      usage_sse(%{"choices" => [%{"delta" => %{"content" => "完整正文"}, "finish_reason" => nil}]}),
      usage_sse(%{"choices" => [%{"delta" => %{}, "finish_reason" => "stop"}]})
    ] ++
      if(map_size(usage) > 0, do: [usage_sse(%{"choices" => [], "usage" => usage})], else: []) ++
      ["data: [DONE]\n\n"]
  end

  defp usage_response_frames(:anthropic, usage) do
    start = %{"model" => "fixture"}

    start =
      if Map.has_key?(usage, "input_tokens"),
        do: Map.put(start, "usage", Map.take(usage, ["input_tokens"])),
        else: start

    delta = %{"type" => "message_delta", "delta" => %{"stop_reason" => "end_turn"}}

    delta =
      if Map.has_key?(usage, "output_tokens"),
        do: Map.put(delta, "usage", Map.take(usage, ["output_tokens"])),
        else: delta

    Enum.map(
      [
        %{"type" => "message_start", "message" => start},
        %{
          "type" => "content_block_delta",
          "delta" => %{"type" => "text_delta", "text" => "完整正文"}
        },
        delta,
        %{"type" => "message_stop"}
      ],
      &usage_sse/1
    )
  end

  defp usage_response_frames(:responses, usage) do
    response = %{"model" => "fixture", "output" => []}
    response = if map_size(usage) > 0, do: Map.put(response, "usage", usage), else: response

    Enum.map(
      [
        %{"type" => "response.output_text.delta", "delta" => "完整正文"},
        %{"type" => "response.completed", "response" => response}
      ],
      &usage_sse/1
    )
  end

  defp usage_sse(payload), do: "data: #{Jason.encode!(payload)}\n\n"

  test "returns author-safe provider activity for one scoped turn", %{
    work: work,
    session: session
  } do
    seed_provider_activity!(work.id, session.id, "turn-provider-query", "run-provider-query")

    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(
               work.id,
               session.id,
               "turn-provider-query"
             )

    assert activity.work_id == work.id
    assert activity.session_id == session.id
    assert activity.turn_id == "turn-provider-query"
    assert activity.totals.provider_run_count == 1
    assert activity.totals.provider_call_refs == ["pcall-query"]
    assert [%{consumed_budget: budget, provider_usage: usage}] = activity.agent_runs
    assert budget["provider_calls"] == 1 or budget[:provider_calls] == 1
    assert usage == %{consumed: 1, reserved: 0, available: nil}

    assert activity.totals.total_tokens == 21
    assert activity.totals.content_length == String.length("raw model output must not leak")

    assert [
             %{
               run_id: "run-provider-query",
               events: [agent_event]
             }
           ] = activity.agent_runs

    assert agent_event.event_id == "evt-provider-query-context"
    assert agent_event.payload["provider_run_ref"] == "prun-query"
    refute Map.has_key?(agent_event.payload, "raw_prompt")
    refute Map.has_key?(agent_event.payload, "turn_result")

    assert [
             %{
               run_id: "run-provider-query",
               provider_run_ref: "prun-query",
               provider_call_ref: "pcall-query",
               purpose: "conversation",
               status: "ok",
               output_type: "text",
               usage: %{"total_tokens" => 21, "cached_tokens" => 7, "ttft_ms" => 9},
               system_identity_ref: %{
                 "version" => "sys-identity-v1",
                 "content_hash" => "hash-test"
               },
               events: [event],
               output: output
             }
           ] = activity.provider_runs

    refute inspect(activity.provider_runs) =~ String.slice(SystemIdentity.content(), 0, 24)

    assert event.event_type == "final_output"
    assert event.visibility == "author"
    assert event.payload["content_length"] == String.length("raw model output must not leak")
    refute inspect(output) =~ "raw model output must not leak"
  end

  # B23 CP1：judgment_plan / judgment_loop 把 TurnResult 持久化为子 turn
  # （`<parent>:agent:<sequence>`），而 AgentRun.parent_turn_ref 是父消息 id。
  # 回查必须命中该 run 的真实持久 step，不能只凭 parent 猜最新 run。
  test "resolves a child agent turn id to the parent message turn's run", %{
    work: work,
    session: session
  } do
    parent_turn_id = "message_parent_turn_b23"
    child_turn_id = "#{parent_turn_id}:agent:6"
    run_id = "run-parent-turn-b23"
    seed_provider_activity!(work.id, session.id, parent_turn_id, run_id)

    {:ok, _step} =
      AgentRunLog.insert_step(%{
        id: "#{run_id}:step:6",
        run_id: run_id,
        sequence: 6,
        status: "completed",
        goal: "判断计划步骤",
        idempotency_key: "#{run_id}:6"
      })

    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(work.id, session.id, child_turn_id)

    assert activity.turn_id == child_turn_id

    assert [
             %{
               run_id: "run-parent-turn-b23",
               parent_turn_ref: ^parent_turn_id,
               events: [agent_event]
             }
           ] = activity.agent_runs

    assert agent_event.summary == "模型调用已完成。"
    refute Map.has_key?(agent_event.payload, "raw_prompt")
    refute Map.has_key?(agent_event.payload, "turn_result")
    assert activity.totals.provider_run_count == 1
  end

  test "restores persisted completion and pending refs without trusting the older turn summary",
       %{
         work: work,
         session: session
       } do
    turn_id = "turn-restored-progress"
    run_id = "run-restored-progress"
    completed = Enum.map(1..5, &"step-restored-#{&1}")
    pending = ["artifact:pending-one", "artifact:pending-two"]
    seed_provider_activity!(work.id, session.id, turn_id, run_id)

    assert {:ok, _run} =
             AgentRunLog.upsert_run(%{
               id: run_id,
               workspace_id: "workspace-progress-namespace",
               plan: %{"steps" => Enum.map(1..3, &%{"step_ref" => "planned-#{&1}"})},
               completed_step_refs: completed,
               pending_artifact_refs: pending,
               trigger: %{"kind" => "author_action", "action_type" => "revise_from_findings"}
             })

    assert {:ok, _interaction} =
             NovelPersistence.MemoryLog.record(%{
               workspace_id: work.id,
               session_id: session.id,
               turn_id: turn_id,
               role: "assistant",
               content: %{
                 text: "已生成待保存草稿。",
                 agent_run_id: run_id,
                 turn_result: %{
                   turn_id: turn_id,
                   agent_run: %{
                     run_id: run_id,
                     parent_turn_ref: turn_id,
                     run_mode: "bounded",
                     status: "running",
                     phase: "executing"
                   }
                 }
               }
             })

    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(work.id, session.id, turn_id)

    assert [
             %{
               run_id: ^run_id,
               status: "completed",
               phase: "stopped",
               workspace_id: "workspace-progress-namespace",
               completed_step_refs: ^completed,
               pending_artifact_refs: ^pending
             } = restored
           ] = activity.agent_runs

    assert restored.current_activity == %{
             kind: "revision_draft_generation",
             phase: "finalizing",
             completed_steps: 5,
             total_steps: 5
           }

    refute Map.has_key?(restored, :runtime_live)
    assert activity.totals.provider_run_count == 1
    assert AgentRunLog.get_run(run_id).completed_step_refs == completed
    assert AgentRunLog.get_run(run_id).pending_artifact_refs == pending
  end

  test "a foreign-work run binding cannot hydrate state or provider activity", %{
    work: work,
    session: session
  } do
    {:ok, other_work} = WorkService.create(%{title: "另一作品的运行"})
    {:ok, other_session} = WorkSessionRepo.create(%{work_id: other_work.id, title: "另一会话"})
    turn_id = "turn-bound-to-foreign"
    run_id = "run-owned-by-other-work"
    seed_provider_activity!(other_work.id, other_session.id, turn_id, run_id)

    assert {:ok, _interaction} =
             NovelPersistence.MemoryLog.record(%{
               workspace_id: work.id,
               session_id: session.id,
               turn_id: turn_id,
               role: "assistant",
               content: %{
                 agent_run_id: run_id,
                 turn_result: %{turn_id: turn_id, agent_run: %{run_id: run_id}}
               }
             })

    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(work.id, session.id, turn_id)

    assert activity.agent_runs == []
    assert activity.provider_runs == []
    assert activity.totals.provider_run_count == 0
  end

  test "keeps an unknown plain turn id empty instead of failing", %{work: work, session: session} do
    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(work.id, session.id, "turn-without-run")

    assert activity.agent_runs == []
    assert activity.provider_runs == []
  end

  test "rejects a session from another work", %{work: work} do
    {:ok, other_work} = WorkService.create(%{title: "其他作品"})
    {:ok, other_session} = WorkSessionRepo.create(%{work_id: other_work.id, title: "其他会话"})

    assert {:error, :session_not_found} =
             ProviderActivityService.fetch_turn_activity(
               work.id,
               other_session.id,
               "turn-provider-query"
             )
  end

  test "restores running provider execution facts recorded by the activity projector", %{
    work: work,
    session: session
  } do
    turn_id = "turn-provider-projector"
    run_id = "run-provider-projector"
    step_id = "step-provider-projector"

    assert {:ok, _run_record} =
             AgentRunLog.upsert_run(%{
               id: run_id,
               workspace_id: work.id,
               work_id: work.id,
               session_id: session.id,
               parent_turn_ref: turn_id,
               origin_frame_ref: "frame-provider-projector",
               run_mode: "bounded",
               profile_ref: "conversation_turn_v1",
               status: "running",
               phase: "executing",
               plan_ref: "ap-provider-projector",
               plan_version: 1
             })

    {:ok, run} =
      AgentRun.new(%{
        run_id: run_id,
        workspace_id: work.id,
        work_id: work.id,
        session_id: session.id,
        parent_turn_ref: turn_id,
        origin_frame_ref: "frame-provider-projector",
        profile_ref: "conversation_turn_v1",
        current_step_ref: step_id,
        status: :running,
        phase: :executing,
        goal: %{text: "provider activity", version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["conversation"]}
      })

    provider_execution =
      [provider: :stub, provider_run_id: "prun-projector", provider_call_ref: "pcall-projector"]
      |> Execution.dependency()
      |> ProviderActivityProjector.with_stage_sink(
        %{run: run, stage_sink: fn _event -> :ok end},
        purpose: :conversation
      )

    complete = Execution.result_fn(provider_execution)

    # Gateway.execute/4 只接受 canonical RequestIR（生产请求已统一），测试按真实形状构造。
    prompt =
      NovelTest.TestRequestIR.ir([NovelTest.TestRequestIR.base("hello provider projector")])

    assert {:ok, result} = complete.(prompt)

    assert result.content != ""
    refute result.content =~ "[stub]"

    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(work.id, session.id, turn_id)

    provider_run =
      Enum.find(activity.provider_runs, &(&1.provider_run_ref == "prun-projector"))

    assert provider_run
    assert provider_run.step_ref == step_id
    assert provider_run.provider_call_ref == "pcall-projector"

    event_types = Enum.map(provider_run.events, & &1.event_type)
    assert "started" in event_types
    assert "progress" in event_types
    assert "chunk" in event_types
    assert "final_output" in event_types
  end

  # B71 HTTP 出口：run_resumed 历史事件里持久化了 application 私有的
  # checkpoint_data envelope。作者 payload 边界必须剥离该明确键（含历史事件），
  # 同时保留公开事实与 JSON 标量语义（false / null / 普通字符串）。
  test "keeps private run_resumed checkpoint_data out of the author activity payload", %{
    work: work,
    session: session
  } do
    turn_id = "turn-private-checkpoint-http-service"
    run_id = "run-private-checkpoint-http-service"
    event_id = "evt-private-checkpoint-http-service"
    task_ref = "task-private-checkpoint-http-service"

    marker =
      "B71_PRIVATE_CHECKPOINT_HTTP_SERVICE_#{System.unique_integer([:positive, :monotonic])}"

    note = "作者可见说明提到 checkpoint_data 字样也应原样保留"

    assert {:ok, _run} =
             AgentRunLog.upsert_run(%{
               id: run_id,
               workspace_id: work.id,
               work_id: work.id,
               session_id: session.id,
               parent_turn_ref: turn_id,
               origin_frame_ref: "frame-private-checkpoint-http-service",
               run_mode: "durable",
               profile_ref: "character_design_with_context_v1",
               status: "running",
               phase: "executing",
               long_run_task_ref: task_ref
             })

    assert {:ok, _event} =
             AgentRunLog.insert_event(%{
               id: event_id,
               run_id: run_id,
               step_id: "step-private-checkpoint-http-service-1",
               sequence: 1,
               event_type: "run_resumed",
               visibility: "author",
               summary: "从检查点恢复",
               reason_codes: ["durable_recovered"],
               refs: [task_ref],
               payload: %{
                 "long_run_task_ref" => task_ref,
                 "runtime_live" => false,
                 "recovery_gate" => nil,
                 "note" => note,
                 "checkpoint_data" => %{
                   "private_reasoning" => marker,
                   "private_prompt" => "PROMPT_#{marker}",
                   "authoring_transcript" => %{"messages" => [%{"content" => marker}]}
                 }
               }
             })

    assert {:ok, activity} =
             ProviderActivityService.fetch_turn_activity(work.id, session.id, turn_id)

    assert [%{run_id: ^run_id, events: [event]}] = activity.agent_runs

    payload = event.payload

    refute Map.has_key?(payload, "checkpoint_data")
    refute Map.has_key?(payload, :checkpoint_data)
    refute inspect(payload) =~ marker
    refute inspect(payload) =~ "PROMPT_#{marker}"

    assert event.refs == [task_ref]
    assert payload["long_run_task_ref"] == task_ref
    assert payload["runtime_live"] == false
    assert Map.has_key?(payload, "recovery_gate")
    assert payload["recovery_gate"] == nil
    assert payload["note"] == note
    assert payload["note"] =~ "checkpoint_data"

    persisted =
      AgentRunLog.list_events(run_id)
      |> Enum.find(&(&1.id == event_id))

    assert persisted.payload["checkpoint_data"]["private_reasoning"] == marker
    assert persisted.payload["checkpoint_data"]["private_prompt"] == "PROMPT_#{marker}"

    assert inspect(persisted.payload["checkpoint_data"]["authoring_transcript"]) =~ marker
    assert persisted.payload["runtime_live"] == false
    assert persisted.payload["recovery_gate"] == nil
    assert persisted.payload["note"] == note
  end

  defp seed_provider_activity!(work_id, session_id, turn_id, run_id) do
    assert {:ok, _run} =
             AgentRunLog.upsert_run(%{
               id: run_id,
               workspace_id: work_id,
               work_id: work_id,
               session_id: session_id,
               parent_turn_ref: turn_id,
               origin_frame_ref: "frame-provider-query",
               run_mode: "bounded",
               profile_ref: "conversation_turn_v1",
               status: "completed",
               phase: "stopped",
               plan_ref: "ap-provider-query",
               plan_version: 1
             })

    assert {:ok, _event} =
             AgentRunLog.insert_event(%{
               id: "evt-provider-query-context",
               run_id: run_id,
               step_id: "step-provider-query",
               sequence: 1,
               event_type: "provider_progress",
               visibility: "author",
               summary: "模型调用已完成。",
               reason_codes: ["provider_execution_stream"],
               refs: ["provider_run:prun-query", "provider_call:pcall-query"],
               payload: %{
                 "provider_run_ref" => "prun-query",
                 "provider_call_ref" => "pcall-query",
                 "raw_prompt" => "must not leak",
                 "turn_result" => %{"assistant_message" => "must not leak"}
               }
             })

    {:ok, provider_run} =
      ProviderRun.new(%{
        provider_run_id: "prun-query",
        provider_call_ref: "pcall-query",
        purpose: :conversation,
        execution_mode: :event_stream,
        status: :completed,
        provider_id: "slice_verify",
        model: "stub-model",
        metadata: %{
          "system_identity_ref" => %{
            "version" => "sys-identity-v1",
            "content_hash" => "hash-test"
          }
        }
      })

    {:ok, provider_event} =
      ProviderEvent.new(%{
        event_id: "pevt-query-final",
        provider_run_ref: "prun-query",
        sequence: 1,
        event_type: :final_output,
        visibility: :author,
        summary: "Provider final output materialized.",
        payload: %{content_length: String.length("raw model output must not leak")},
        refs: ["pcall-query"]
      })

    {:ok, provider_output} =
      ProviderOutput.new(%{
        provider_run_ref: "prun-query",
        provider_call_ref: "pcall-query",
        status: :ok,
        output_type: :text,
        content: %{text: "raw model output must not leak"},
        usage: %{total_tokens: 21, cached_tokens: 7, ttft_ms: 9},
        refs: ["pcall-query"]
      })

    assert :ok =
             ProviderRunLog.record_execution(
               {:ok,
                %{provider_run: provider_run, events: [provider_event], output: provider_output}},
               %{
                 agent_run_id: run_id,
                 workspace_id: work_id,
                 work_id: work_id,
                 session_id: session_id,
                 parent_turn_ref: turn_id,
                 step_id: "step-provider-query",
                 purpose: :conversation
               }
             )
  end
end

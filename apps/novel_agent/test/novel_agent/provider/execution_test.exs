defmodule NovelAgent.Provider.ExecutionTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.CancellationToken
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.Result
  alias NovelAgent.Provider.RuntimeConfig

  alias NovelAgent.Test.RequestIRFixture, as: TestRequestIR

  # 生产执行入口只接受 canonical IR；测试用作者原话构造最小请求。
  defp ir(text) when is_binary(text), do: TestRequestIR.ir([TestRequestIR.author(text)])

  setup do
    RuntimeConfig.reset()

    on_exit(fn ->
      RuntimeConfig.reset()
    end)
  end

  test "公开叙述保持完整，内部流不暴露正文或叙述" do
    text = "前段 {这是作者可见的文本} 后段"

    assert ^text =
             AdapterExecution.author_narrative_delta(%{content_visibility: :author}, text)

    assert nil == AdapterExecution.author_narrative_delta(%{purpose: :tool}, text)

    assert {:ok, %{events: events}} =
             Execution.execute(TestRequestIR.selected(ir("只是测试公开内容，不含私有推理")),
               provider: :stub,
               purpose: :conversation,
               content_visibility: :author
             )

    assert Enum.any?(events, &is_binary(&1.payload[:author_narrative_delta]))
  end

  test "execute exposes the unified provider execution result" do
    assert {:ok, %{provider_run: run, output: output, result: result, events: events}} =
             Execution.execute(TestRequestIR.selected(ir("hello execution stream")),
               purpose: :tool,
               provider_call_ref: "pcall_execution_stream_test"
             )

    assert run.execution_mode == :event_stream
    assert run.provider_call_ref == "pcall_execution_stream_test"
    assert output.provider_call_ref == "pcall_execution_stream_test"
    assert output.provider_run_ref == run.provider_run_id
    assert output.status == :ok
    assert %Result{} = result
    assert result.content != ""
    refute result.content =~ "[stub]"

    event_types = Enum.map(events, & &1.event_type)
    assert Enum.take(event_types, 3) == [:started, :progress, :progress]
    assert :chunk in event_types
    assert List.last(event_types) == :final_output

    assert events
           |> Enum.filter(&(&1.event_type == :progress))
           |> Enum.map(& &1.payload[:phase]) == [
             :request_prepared,
             :request_dispatched,
             :response_received
           ]

    chunk = Enum.find(events, &(&1.event_type == :chunk))
    assert chunk.payload[:chunk_index] == 1
    assert is_integer(chunk.payload[:content_length])
    refute Map.has_key?(chunk.payload, :text_delta)
  end

  test "public narrative is exact and internal content remains redacted" do
    content = "这段用 {花括号}，正文例子：雨夜里，灯楼忽明忽暗。"

    author_events =
      AdapterExecution.text_chunk_events(
        Map.put(provider_ctx(:conversation), :content_visibility, :author),
        content,
        4
      )

    author_deltas =
      author_events
      |> Enum.map(& &1.payload[:author_narrative_delta])
      |> Enum.reject(&is_nil/1)

    assert length(author_deltas) >= 2
    assert Enum.join(author_deltas) == content
    refute Enum.any?(author_events, &Map.has_key?(&1.payload, :author_content_delta))
    refute Enum.any?(author_events, &Map.has_key?(&1.payload, :text_delta))
    refute Enum.any?(author_events, &Map.has_key?(&1.payload, :content))

    internal = ~s([{"item_id":"i1","body":"内部草稿","rationale":"x"}])
    telemetry_events = AdapterExecution.text_chunk_events(provider_ctx(:tool), internal, 4)

    assert telemetry_events != []
    refute Enum.any?(telemetry_events, &Map.has_key?(&1.payload, :author_narrative_delta))
    refute Enum.any?(telemetry_events, &Map.has_key?(&1.payload, :author_content_delta))
    refute inspect(telemetry_events) =~ "内部草稿"
  end

  test "ProviderRun accepts current purposes, not retired fixed roles" do
    attrs = %{
      provider_run_id: "prun_purpose_contract",
      provider_call_ref: "pcall_purpose_contract",
      execution_mode: :event_stream
    }

    for purpose <- [:conversation, :tool] do
      assert {:ok, %{purpose: ^purpose}} =
               NovelCommon.Contracts.ProviderRun.new(Map.put(attrs, :purpose, purpose))
    end

    for purpose <- [
          :planner,
          :writer,
          :evaluator,
          :author_reasoning,
          :revision,
          :narration,
          :other
        ] do
      assert {:error, ["purpose is invalid"]} =
               NovelCommon.Contracts.ProviderRun.new(Map.put(attrs, :purpose, purpose))
    end
  end

  test "cancelled token materializes provider cancellation facts" do
    {:ok, token} = CancellationToken.start_link(%{run_id: "run_execution_cancel_test"})
    assert :ok = CancellationToken.cancel(token, :author_cancelled)

    assert {:error, %{provider_run: run, output: output, error: error, events: events}} =
             Execution.execute(TestRequestIR.selected(ir("hello cancelled execution")),
               purpose: :conversation,
               provider_call_ref: "pcall_execution_cancel_test",
               provider_run_id: "prun_execution_cancel_test",
               cancellation_token: token
             )

    assert run.status == :cancelled
    assert run.provider_call_ref == "pcall_execution_cancel_test"
    assert output.status == :cancelled
    assert output.output_type == :empty
    assert error.type == :cancelled
    assert error.reason == "author_cancelled"

    assert Enum.map(events, & &1.event_type) == [
             :started,
             :cancel_requested,
             :cancelled
           ]
  end

  test "route rejection after admission records a known local non-dispatch on the same identity" do
    parent = self()

    assert {:error, facts} =
             Execution.execute(TestRequestIR.selected(ir("route rejection")),
               provider: :missing_provider,
               purpose: :conversation,
               execution_admission: fn initialized ->
                 send(parent, {:admitted, initialized})
                 :ok
               end
             )

    assert_received {:admitted, initialized}
    assert facts.provider_run.provider_run_id == initialized.provider_run_id
    assert facts.provider_run.provider_call_ref == initialized.provider_call_ref
    assert facts.provider_run.status == :failed
    assert Enum.any?(facts.events, &(&1.payload[:phase] == :request_not_dispatched))
    refute Enum.any?(facts.events, &(&1.payload[:phase] == :request_dispatched))
  end

  test "execution admission sees the actual route and preserves the same refs after dispatch" do
    parent = self()

    assert {:ok, facts} =
             Execution.execute(TestRequestIR.selected(ir("one admitted execution")),
               provider: :stub,
               model: "admission-model",
               purpose: :tool,
               owner_refs: %{operation: "transcript_compaction", coverage_key: "coverage"},
               execution_admission: fn initialized ->
                 send(parent, {:admitted, initialized})
                 :ok
               end
             )

    assert_received {:admitted, initialized}
    assert initialized.status == :initialized
    assert initialized.provider_id == "stub"
    assert initialized.model == "admission-model"
    assert initialized.owner_refs.operation == "transcript_compaction"
    assert facts.provider_run.provider_run_id == initialized.provider_run_id
    assert facts.provider_run.provider_call_ref == initialized.provider_call_ref
    assert facts.output.provider_run_ref == initialized.provider_run_id
    assert facts.provider_run.status == :completed
  end

  test "rejected admission has no dispatched events or output and cannot synthesize a completion" do
    parent = self()

    assert {:error, %{provider_run: initialized, events: [], output: nil, error: error}} =
             Execution.execute(TestRequestIR.selected(ir("must not dispatch")),
               provider: :stub,
               purpose: :tool,
               event_sink: fn facts -> send(parent, {:unexpected_dispatch, facts}) end,
               execution_admission: fn _initialized -> {:error, :already_attempted} end
             )

    assert initialized.status == :initialized
    assert error == %{type: :provider_execution_not_admitted, reason: :already_attempted}
    refute_received {:unexpected_dispatch, _}
  end

  defp provider_ctx(purpose) do
    %{
      provider_name: :stub,
      model_name: "stub-model",
      provider_call_ref: "pcall_#{purpose}",
      provider_run_id: "prun_#{purpose}",
      purpose: purpose,
      owner_refs: %{}
    }
  end
end

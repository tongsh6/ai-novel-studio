defmodule NovelAgent.Provider.CloudRequestCapacityTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.{CancellationToken, Gateway, InferenceParams, RuntimeConfig}
  alias NovelTest.TestRequestIR

  setup do
    RuntimeConfig.reset()
    on_exit(fn -> RuntimeConfig.reset() end)
    :ok
  end

  test "OpenAI counts the actual Responses input, including tools; no invented model window" do
    configure(:openai, "fixture-gpt", :responses,
      endpoint: "https://api.openai.com/v1",
      http_fn: counter(812)
    )

    assert {:ok, facts} = execute(:openai, "fixture-gpt", 300)
    assert_received {:count, "https://api.openai.com/v1/responses/input_tokens", counted, headers}
    assert {"authorization", "Bearer fixture"} in headers
    assert_received {:admitted, _}
    assert_received {:dispatch, _, actual}
    assert counted == Map.drop(actual, [:stream, :max_output_tokens, :temperature, :top_p])
    assert [_ | _] = counted.tools
    assert Map.has_key?(counted, :instructions)
    refute Map.has_key?(counted, :messages)
    capacity = facts.provider_run.metadata.request_capacity
    assert capacity.input_tokens == 812
    assert capacity.output_reserve == 300
    assert capacity.quality == :estimate
    assert capacity.context_window == nil
    assert capacity.assessment == :unknown
  end

  test "OpenAI Chat and an unverified compatible endpoint never borrow Responses counting" do
    for {wire, endpoint} <- [
          {:chat_completions, "https://api.openai.com/v1"},
          {:responses, "https://example.invalid/v1"}
        ] do
      configure(:openai, "fixture-gpt", wire, endpoint: endpoint)

      assert {:ok, facts} = execute(:openai, "fixture-gpt", 300)
      assert facts.provider_run.metadata.request_capacity.quality == :unknown
      refute_received {:count, _, _, _}
      assert_received {:dispatch, _, _}
    end
  end

  test "Anthropic preserves independent input/output limits and an estimate cannot hard reject" do
    configure(:anthropic, "fixture-opus", :anthropic_messages,
      get_fn:
        model_get(%{"id" => "fixture-opus", "max_input_tokens" => 1000, "max_tokens" => 500}),
      http_fn: counter(1005)
    )

    assert {:ok, facts} = execute(:anthropic, "fixture-opus", 200)
    assert_received {:metadata, "https://api.anthropic.com/v1/models/fixture-opus", _}

    assert_received {:count, "https://api.anthropic.com/v1/messages/count_tokens", counted,
                     headers}

    assert {"anthropic-version", "2023-06-01"} in headers
    assert_received {:dispatch, _, actual}

    assert counted ==
             Map.drop(actual, [
               :stream,
               :max_tokens,
               :temperature,
               :top_p,
               :top_k,
               :stop_sequences
             ])

    assert [_ | _] = counted.tools
    capacity = facts.provider_run.metadata.request_capacity
    assert capacity.input_limit == 1000
    assert capacity.output_limit == 500
    assert capacity.context_window == nil
    assert capacity.input_tokens == 1005
    assert capacity.quality == :estimate
    assert capacity.assessment == :unknown
  end

  test "known output limit is enforced even when the input count is unknown" do
    configure(:deepseek, "fixture-deepseek", :chat_completions,
      endpoint: "https://api.deepseek.com",
      get_fn:
        model_get(%{
          "data" => [
            %{"id" => "fixture-deepseek", "context_window" => 2000, "max_output_tokens" => 400}
          ]
        })
    )

    assert {:error, facts} = execute(:deepseek, "fixture-deepseek", 401)
    assert facts.error.reason == :context_capacity_exceeded
    assert facts.provider_run.metadata.request_capacity.output_limit == 400
    assert facts.provider_run.metadata.request_capacity.input_tokens == nil
    assert facts.events == []
    assert facts.output == nil
    refute_received {:admitted, _}
    refute_received {:dispatch, _, _}
    refute_received {:count, _, _, _}
  end

  test "DeepSeek metadata does not imply full request count, and the model identity must match" do
    configure(:deepseek, "fixture-deepseek", :chat_completions,
      endpoint: "https://api.deepseek.com",
      get_fn:
        model_get(%{
          "data" => [
            %{"id" => "fixture-deepseek", "context_window" => 2000, "max_output_tokens" => 400}
          ]
        })
    )

    assert {:ok, first} = execute(:deepseek, "fixture-deepseek", 300)
    assert_received {:metadata, "https://api.deepseek.com/models", _}
    assert first.provider_run.metadata.request_capacity.context_window == 2000
    assert first.provider_run.metadata.request_capacity.quality == :unknown
    assert first.provider_run.metadata.request_capacity.assessment == :unknown
    assert {:ok, second} = execute(:deepseek, "other-model", 300)
    assert second.provider_run.metadata.request_capacity.context_window == nil
    assert second.provider_run.metadata.request_capacity.output_limit == nil
    refute_received {:count, _, _, _}
  end

  test "a malformed count is unknown, not zero" do
    configure(:openai, "fixture-gpt", :responses,
      endpoint: "https://api.openai.com/v1",
      http_fn: counter("bad")
    )

    assert {:ok, facts} = execute(:openai, "fixture-gpt", 300)
    assert_received {:count, _, _, _}
    assert facts.provider_run.metadata.request_capacity.quality == :unknown
    assert facts.provider_run.metadata.request_capacity.input_tokens == nil
  end

  test "cancellation kills a blocked count worker without an admission or generation" do
    {:ok, token} = CancellationToken.start_link()
    parent = self()

    configure(:openai, "fixture-gpt", :responses,
      endpoint: "https://api.openai.com/v1",
      http_fn: fn _, _, _ ->
        send(parent, {:probe_started, self()})

        receive do
          :never -> {:ok, 200, %{"input_tokens" => 1}}
        end
      end
    )

    call =
      Task.async(fn ->
        execute(:openai, "fixture-gpt", 300, cancellation_token: token, owner: parent)
      end)

    assert_receive {:probe_started, worker}, 1000
    refute worker == call.pid
    monitor = Process.monitor(worker)
    CancellationToken.cancel(token)
    assert {:error, facts} = Task.await(call, 1000)
    assert facts.error.reason == :provider_run_interrupted
    assert_receive {:DOWN, ^monitor, :process, ^worker, _}, 1000
    refute_received {:admitted, _}
    refute_received {:dispatch, _, _}
  end

  defp execute(provider, model, output, opts \\ []) do
    owner = Keyword.get(opts, :owner, self())

    ir =
      TestRequestIR.ir([TestRequestIR.author("合成验收，保留工具参数")],
        tools: [
          TestRequestIR.tool("inspect", %{type: "object", properties: %{id: %{type: "string"}}})
        ]
      )

    Gateway.execute(
      TestRequestIR.selected(ir),
      model,
      InferenceParams.new(max_tokens: output),
      [
        provider: provider,
        execution_admission: fn initialized ->
          send(owner, {:admitted, initialized})
          :ok
        end
      ] ++ Keyword.drop(opts, [:owner])
    )
  end

  defp configure(provider, model, wire, overrides) do
    parent = self()

    RuntimeConfig.put_provider_config(
      provider,
      Keyword.merge(
        [
          model: model,
          api_key: "fixture",
          wire_api: wire,
          timeout: 1000,
          log_fn: nil,
          get_fn: fn _, _ -> flunk("unexpected metadata request") end,
          http_fn: fn _, _, _ -> flunk("unexpected count or generation POST") end,
          eventsource_fn: fn url, body, _opts, on_data ->
            send(parent, {:dispatch, url, body})
            emit(wire, body.model, on_data)
            {:ok, 200, ""}
          end
        ],
        overrides
      )
    )
  end

  defp counter(input) do
    parent = self()

    fn url, body, opts ->
      send(parent, {:count, url, body, Keyword.fetch!(opts, :headers)})
      {:ok, 200, %{"input_tokens" => input}}
    end
  end

  defp model_get(metadata) do
    parent = self()

    fn url, opts ->
      send(parent, {:metadata, url, opts})
      {:ok, 200, metadata}
    end
  end

  defp emit(:responses, model, on_data) do
    on_data.(sse(%{"type" => "response.output_text.delta", "delta" => "ok"}))

    on_data.(
      sse(%{
        "type" => "response.completed",
        "response" => %{
          "model" => model,
          "usage" => %{"input_tokens" => 12, "output_tokens" => 3}
        }
      })
    )
  end

  defp emit(:anthropic_messages, model, on_data) do
    on_data.(
      sse(%{
        "type" => "message_start",
        "message" => %{"model" => model, "usage" => %{"input_tokens" => 12}}
      })
    )

    on_data.(
      sse(%{
        "type" => "content_block_delta",
        "index" => 0,
        "delta" => %{"type" => "text_delta", "text" => "ok"}
      })
    )

    on_data.(sse(%{"type" => "message_stop"}))
  end

  defp emit(:chat_completions, model, on_data) do
    on_data.(sse(%{"choices" => [%{"delta" => %{"content" => "ok"}}], "model" => model}))
    on_data.("data: [DONE]\n\n")
  end

  defp sse(payload), do: "data: #{Jason.encode!(payload)}\n\n"
end

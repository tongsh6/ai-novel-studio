defmodule NovelAgent.Provider.RequestCapacityTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.{CancellationToken, Gateway, InferenceParams, RuntimeConfig}
  alias NovelTest.TestRequestIR

  @endpoint "http://127.0.0.1:9999/v1"
  @model "fixture-a"

  setup do
    RuntimeConfig.reset()
    on_exit(fn -> RuntimeConfig.reset() end)
    :ok
  end

  test "the exact tool-bearing dispatch body is counted before the only admission" do
    configure_splash(600)

    assert {:ok, facts} = execute(@model, 200)
    assert_received {:metadata_probe, url}
    assert url == @endpoint <> "/models"
    assert_received {:count, count_url, counted}
    assert count_url == @endpoint <> "/chat/completions/count_tokens"
    assert_received {:admitted, initialized}
    assert_received {:dispatched, dispatch_url, dispatched}
    assert dispatch_url == @endpoint <> "/chat/completions"
    assert counted == dispatched
    assert dispatched.model == @model
    assert dispatched.max_tokens == 200
    assert [_ | _] = dispatched.tools
    assert dispatched.reasoning_effort == "high"

    capacity = initialized.metadata.request_capacity
    assert capacity.quality == :exact
    assert capacity.context_window == 1000
    assert capacity.input_tokens == 600
    assert capacity.output_reserve == 200
    assert capacity.assessment == :within_reported_limit
    assert capacity.model == @model
    assert capacity.wire == "chat_completions"
    assert facts.provider_run.metadata.request_capacity == capacity
    assert facts.provider_run.provider_run_id == initialized.provider_run_id
    refute_received {:admitted, _}
  end

  test "known overflow is rejected without any grant or transport attempt" do
    configure_splash(900)

    assert {:error, facts} = execute(@model, 200)
    assert facts.error.type == :provider_execution_not_admitted
    assert facts.error.reason == :context_capacity_exceeded
    assert facts.events == []
    assert facts.output == nil
    assert facts.provider_run.metadata.request_capacity.assessment == :exceeded
    assert_received {:count, _, _}
    refute_received {:admitted, _}
    refute_received {:dispatched, _, _}
  end

  test "cancellation during count-only preflight never reaches admission or generation" do
    {:ok, token} = CancellationToken.start_link()

    configure_splash(fn ->
      CancellationToken.cancel(token)
      600
    end)

    assert {:error, facts} = execute(@model, 200, cancellation_token: token)
    assert facts.error.type == :provider_execution_not_admitted
    assert facts.error.reason == :provider_run_interrupted
    refute_received {:admitted, _}
    refute_received {:dispatched, _, _}
  end

  test "implicit model selection is not replaced or guessed from the model list" do
    configure_splash(600, model: nil)

    assert {:ok, facts} = execute(nil, 200)
    capacity = facts.provider_run.metadata.request_capacity
    assert capacity.quality == :unknown
    assert capacity.input_tokens == nil
    assert capacity.model == nil
    assert capacity.assessment == :unknown
    refute_received {:metadata_probe, _}
    refute_received {:count, _, _}
    assert_received {:dispatched, _, body}
    refute Map.has_key?(body, :model)
  end

  test "a different explicit model never borrows capacity or count from another model" do
    configure_splash(600)
    assert {:ok, facts} = execute(@model, 200)
    assert facts.provider_run.metadata.request_capacity.quality == :exact
    assert_received {:count, _, _}
    assert_received {:metadata_probe, _}

    assert {:ok, second} = execute("fixture-b", 300)
    capacity = second.provider_run.metadata.request_capacity
    assert capacity.model == "fixture-b"
    assert capacity.quality == :unknown
    assert capacity.context_window == nil
    assert capacity.input_tokens == nil
    assert capacity.output_reserve == 300
    refute_received {:count, _, _}
  end

  test "count endpoint failure remains unknown instead of zero and preserves existing routing" do
    configure_splash({:error, :timeout, 0, "timeout"})

    assert {:ok, facts} = execute(@model, 200)
    capacity = facts.provider_run.metadata.request_capacity
    assert capacity.quality == :unknown
    assert capacity.context_window == 1000
    assert capacity.input_tokens == nil
    assert capacity.assessment == :unknown
    assert_received {:admitted, _}
    assert_received {:dispatched, _, _}
  end

  test "Responses uses its own wire output reservation without borrowing Splash counts" do
    parent = self()

    RuntimeConfig.put_provider_config(:openai,
      api_key: "fixture",
      endpoint: "https://example.invalid/v1",
      model: "fixture-gpt",
      wire_api: :responses,
      timeout: 100,
      log_fn: nil,
      get_fn: fn _, _ -> flunk("unverified capacity route must not probe") end,
      http_fn: fn _, _, _ -> flunk("unverified count route must not probe") end,
      eventsource_fn: fn _url, body, _opts, on_data ->
        send(parent, {:response_body, body})
        on_data.(sse(%{"type" => "response.output_text.delta", "delta" => "正常回复"}))

        on_data.(
          sse(%{
            "type" => "response.completed",
            "response" => %{
              "model" => "fixture-gpt",
              "usage" => %{"input_tokens" => 12, "output_tokens" => 3}
            }
          })
        )

        {:ok, 200, ""}
      end
    )

    assert {:ok, facts} =
             Gateway.execute(
               TestRequestIR.selected(ir()),
               "fixture-gpt",
               InferenceParams.new(max_tokens: 345),
               provider: :openai,
               execution_admission: admission(parent)
             )

    assert_received {:admitted, initialized}
    assert_received {:response_body, body}
    assert body.max_output_tokens == 345
    capacity = initialized.metadata.request_capacity
    assert capacity.wire == "responses_api"
    assert capacity.model == "fixture-gpt"
    assert capacity.quality == :unknown
    assert capacity.output_reserve == 345
    assert facts.provider_run.metadata.request_capacity == capacity
  end

  defp execute(model, output, opts \\ []) do
    Gateway.execute(
      TestRequestIR.selected(ir()),
      model,
      InferenceParams.new(max_tokens: output),
      Keyword.merge([provider: :splash, execution_admission: admission(self())], opts)
    )
  end

  defp ir do
    TestRequestIR.ir([TestRequestIR.author("测试含工具的真实请求")],
      tools: [
        TestRequestIR.tool("inspect", %{type: "object", properties: %{id: %{type: "string"}}})
      ]
    )
  end

  defp admission(parent) do
    fn initialized ->
      send(parent, {:admitted, initialized})
      :ok
    end
  end

  defp configure_splash(input, overrides \\ []) do
    parent = self()

    RuntimeConfig.put_provider_config(
      :splash,
      Keyword.merge(
        [
          endpoint: @endpoint,
          model: @model,
          timeout: 100,
          max_tokens: 800,
          thinking: "enabled",
          reasoning_effort: "high",
          log_fn: nil,
          get_fn: fn url, _opts ->
            send(parent, {:metadata_probe, url})

            {:ok, 200,
             %{"data" => [%{"id" => @model, "context_length" => 1000, "max_model_len" => 1000}]}}
          end,
          http_fn: fn url, body, _opts ->
            send(parent, {:count, url, body})
            value = if is_function(input, 0), do: input.(), else: input
            if is_integer(value), do: {:ok, 200, %{"input_tokens" => value}}, else: value
          end,
          eventsource_fn: fn url, body, _opts, on_data ->
            send(parent, {:dispatched, url, body})

            on_data.(
              sse(%{
                "choices" => [%{"delta" => %{"content" => "正常回复"}}],
                "model" => Map.get(body, :model, @model)
              })
            )

            on_data.("data: [DONE]\n\n")
            {:ok, 200, ""}
          end
        ],
        overrides
      )
    )
  end

  defp sse(payload), do: "data: #{Jason.encode!(payload)}\n\n"
end

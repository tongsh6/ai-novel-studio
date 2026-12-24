defmodule NovelAgent.Provider.OpenAICompatibleTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Test.RequestIRFixture, as: TestRequestIR

  # adapter 只接受 canonical IR；测试用作者原话构造最小请求，文字保持原字节。
  defp ir(%NovelCommon.RequestIR{} = ir), do: ir
  defp ir(text) when is_binary(text), do: TestRequestIR.ir([TestRequestIR.author(text)])

  defp ir(messages) when is_list(messages),
    do: TestRequestIR.ir(Enum.map(messages, &canonical_message/1))

  defp canonical_message(%{role: "system", content: content}), do: TestRequestIR.system(content)

  defp canonical_message(%{role: "assistant", content: content}),
    do: TestRequestIR.assistant(content)

  defp canonical_message(%{role: "user", content: content}), do: TestRequestIR.author(content)

  alias NovelAgent.Provider.CancellationToken
  alias NovelAgent.Provider.Gemini
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.Kimi
  alias NovelAgent.Provider.Minimax
  alias NovelAgent.Provider.MinimaxCN
  alias NovelAgent.Provider.OpenAI
  alias NovelAgent.Provider.OpenAISubscription
  alias NovelAgent.Provider.Zhipu

  test "model lists preserve common identity and adapter-specific displayed labels" do
    body = %{
      "data" => [
        %{"id" => "model-a", "owned_by" => "owner", "meta" => %{"label" => "Readable A"}},
        %{"id" => "model-a", "owned_by" => "duplicate"},
        %{"id" => "", "owned_by" => "invalid"},
        %{"id" => 3},
        %{"id" => "model-b", "owned_by" => ""}
      ]
    }

    get = fn url, _opts ->
      assert String.ends_with?(url, "/models")
      {:ok, 200, body}
    end

    expected = [
      %{id: "model-a", label: "model-a", owned_by: "owner"},
      %{id: "model-b", label: "model-b", owned_by: nil}
    ]

    for adapter <- [NovelAgent.Provider.DeepSeek, NovelAgent.Provider.LMStudio] do
      state =
        adapter.from_config(
          api_key: "synthetic",
          endpoint: "http://127.0.0.1:9999/v1",
          get_fn: get
        )

      assert {:ok, ^expected} = adapter.list_models(state)
    end

    state =
      NovelAgent.Provider.Strata.from_config(endpoint: "http://127.0.0.1:9999/v1", get_fn: get)

    assert {:ok, [%{id: "model-a", label: "Readable A", owned_by: "owner"}, second]} =
             NovelAgent.Provider.Strata.list_models(state)

    assert second == List.last(expected)
  end

  test "compatible model list refusals preserve the existing status classification" do
    for adapter <- [OpenAI, NovelAgent.Provider.DeepSeek],
        {status, type} <- [
          {401, :auth},
          {402, :auth},
          {422, :invalid_request},
          {429, :rate_limit},
          {503, :provider_internal}
        ] do
      get = fn _, _ -> {:error, :http_error, status, "synthetic refusal"} end

      state =
        adapter.from_config(
          api_key: "synthetic",
          endpoint: "http://127.0.0.1:9999/v1",
          get_fn: get
        )

      assert {:error, %{type: ^type}} = adapter.list_models(state)
    end
  end

  test "unconfigured adapters retain their actual vendor and regional endpoints" do
    for {adapter, endpoint} <- [
          {OpenAI, "https://api.openai.com/v1"},
          {OpenAISubscription, "https://api.openai.com/v1"},
          {Minimax, "https://api.minimax.io/v1"},
          {MinimaxCN, "https://api.minimaxi.com/v1"},
          {Zhipu, "https://open.bigmodel.cn/api/paas/v4"},
          {Kimi, "https://api.moonshot.cn/v1"},
          {Gemini, "https://generativelanguage.googleapis.com/v1beta/openai"}
        ] do
      assert adapter.from_config([]).endpoint == endpoint
    end
  end

  describe "health_check/1" do
    test "is keyed on the configured API key, never calls the model" do
      assert OpenAI.health_check(%OpenAI{api_key: "sk-test"}) == :ok
      assert {:error, %{type: :unauthorized}} = OpenAI.health_check(%OpenAI{api_key: nil})

      assert OpenAISubscription.health_check(%OpenAISubscription{api_key: "tok"}) == :ok
    end
  end

  describe "execute/5" do
    test "共享传输不向其他通道写入 Strata 工具降级状态" do
      test_pid = self()

      eventsource = fn _url, body, _opts, on_data ->
        send(test_pid, {:none_request, body})
        on_data.(sse_delta("判断", "gpt-4o-mini"))
        on_data.("data: [DONE]\n\n")
        {:ok, 200, ""}
      end

      state = %OpenAI{
        api_key: "test-key",
        endpoint: "https://api.openai.com/v1",
        model: "gpt-4o-mini",
        eventsource_fn: eventsource,
        log_fn: nil
      }

      prompt =
        TestRequestIR.ir(
          [TestRequestIR.author("判断")],
          tools: [TestRequestIR.tool("decision", %{type: "object"})],
          projection: %{tool_choice: "none"}
        )

      assert {:ok, %{provider_run: run}} =
               OpenAI.execute(
                 state,
                 nil,
                 TestRequestIR.selected(ir(prompt)),
                 %InferenceParams{},
                 provider_ctx(:openai)
               )

      refute Map.has_key?(run.metadata, :tool_constancy)
      assert_receive {:none_request, body}
      assert body.tool_choice == "none"
      assert length(body.tools) == 1
      refute Map.has_key?(body, :strata_prefix)
    end

    test "streams OpenAI-compatible SSE chunks through provider execution facts" do
      test_pid = self()

      eventsource = fn url, body, opts, on_data ->
        send(test_pid, {:stream_request, url, body, opts})

        on_data.(sse_delta("你", "gpt-4o-mini"))

        split_frame =
          sse_delta("好", "gpt-4o-mini", %{
            "prompt_tokens" => 5,
            "completion_tokens" => 2
          })

        {first_half, second_half} = String.split_at(split_frame, div(byte_size(split_frame), 2))
        on_data.(first_half)
        on_data.(second_half)

        on_data.("data: [DONE]\n\n")

        {:ok, 200, ""}
      end

      state = %OpenAI{
        api_key: "sk-secret",
        endpoint: "https://api.openai.com/v1",
        model: "gpt-4o-mini",
        eventsource_fn: eventsource,
        log_fn: nil
      }

      assert {:ok, %{events: events, result: result, output: output}} =
               OpenAI.execute(
                 state,
                 nil,
                 TestRequestIR.selected(ir("prompt")),
                 %InferenceParams{},
                 provider_ctx(:openai)
               )

      assert result.content == "你好"
      assert result.usage.input_tokens == 5
      assert result.usage.output_tokens == 2
      assert is_integer(result.usage.ttft_ms)
      assert result.usage.ttft_ms >= 0
      assert output.content.text == "你好"

      assert_receive {:stream_request, url, body, opts}
      assert url == "https://api.openai.com/v1/chat/completions"
      assert body.stream == true
      assert [%{role: "system"} | rest] = body.messages
      assert rest == [%{role: "user", content: "prompt"}]
      assert {"authorization", "Bearer sk-secret"} in Keyword.fetch!(opts, :headers)

      chunk_events = Enum.filter(events, &(&1.event_type == :chunk))
      assert length(chunk_events) == 2
      assert Enum.map(chunk_events, & &1.payload[:content_length]) == [1, 1]
      assert Enum.map(chunk_events, & &1.payload[:accumulated_content_length]) == [1, 2]
      refute Enum.any?(chunk_events, &Map.has_key?(&1.payload, :text_delta))
      refute Enum.any?(chunk_events, &Map.has_key?(&1.payload, :content))
    end

    test "returns auth error before opening an event stream when API key is missing" do
      eventsource = fn _url, _body, _opts, _on_data ->
        send(self(), :unexpected_eventsource)
        {:ok, 200, ""}
      end

      state = %OpenAI{
        api_key: nil,
        endpoint: "https://api.openai.com/v1",
        model: "gpt-4o-mini",
        eventsource_fn: eventsource,
        log_fn: nil
      }

      assert {:error, %{error: %{type: :auth}, events: events}} =
               OpenAI.execute(
                 state,
                 nil,
                 TestRequestIR.selected(ir("prompt")),
                 %InferenceParams{},
                 provider_ctx(:openai)
               )

      assert Enum.map(events, & &1.event_type) == [:started, :progress, :error]
      assert Enum.at(events, 1).payload.phase == :request_not_dispatched
      refute_received :unexpected_eventsource
    end

    test "halts stream consumption when provider execution token is cancelled" do
      test_pid = self()
      {:ok, token} = CancellationToken.start_link(%{run_id: "run_openai_cancel_test"})

      eventsource = fn _url, _body, _opts, on_data ->
        assert :cont == on_data.(sse_delta("先", "gpt-4o-mini"))
        send(test_pid, :first_chunk_consumed)
        assert :ok = CancellationToken.cancel(token, :author_cancelled)
        assert :halt == on_data.(sse_delta("后", "gpt-4o-mini"))
        {:ok, 200, ""}
      end

      state = %OpenAI{
        api_key: "sk-secret",
        endpoint: "https://api.openai.com/v1",
        model: "gpt-4o-mini",
        eventsource_fn: eventsource,
        log_fn: nil
      }

      ctx =
        :openai
        |> provider_ctx()
        |> Map.put(:cancellation_token, token)

      assert {:error, %{events: events, output: output, provider_run: run, error: error}} =
               OpenAI.execute(
                 state,
                 nil,
                 TestRequestIR.selected(ir("prompt")),
                 %InferenceParams{},
                 ctx
               )

      assert_receive :first_chunk_consumed
      assert run.status == :cancelled
      assert output.status == :cancelled
      assert output.output_type == :empty
      assert error.type == :cancelled

      event_types = Enum.map(events, & &1.event_type)

      assert event_types == [
               :started,
               :progress,
               :progress,
               :chunk,
               :cancel_requested,
               :cancelled
             ]

      refute :final_output in event_types
      assert length(Enum.filter(events, &(&1.event_type == :chunk))) == 1
    end
  end

  describe "list_models/1" do
    test "parses OpenAI-compatible /models list and requires a key" do
      get = fn url, opts ->
        send(self(), {:models_request, url, opts})
        {:ok, 200, %{"data" => [%{"id" => "gpt-4o-mini", "owned_by" => "openai"}]}}
      end

      state = %OpenAI{
        api_key: "sk-secret",
        endpoint: "https://api.openai.com/v1",
        model: "gpt-4o-mini",
        get_fn: get
      }

      assert {:ok, [%{id: "gpt-4o-mini", owned_by: "openai"}]} = OpenAI.list_models(state)
      assert_receive {:models_request, "https://api.openai.com/v1/models", opts}
      assert {"authorization", "Bearer sk-secret"} in Keyword.fetch!(opts, :headers)

      assert {:error, %{type: :unauthorized}} = OpenAI.list_models(%OpenAI{api_key: nil})
    end
  end

  defp provider_ctx(provider) do
    %{
      provider_name: provider,
      timeout_policy: NovelAgent.Provider.TimeoutPolicy.resolve(provider, [], env: %{}),
      model_name: "gpt-4o-mini",
      provider_call_ref: "pcall_openai_compatible_test",
      provider_run_id: "prun_openai_compatible_test",
      purpose: :conversation,
      owner_refs: %{}
    }
  end

  defp sse_delta(content, model, usage \\ nil) do
    payload =
      %{
        "choices" => [%{"delta" => %{"content" => content}}],
        "model" => model
      }
      |> maybe_put_usage(usage)

    "data: #{Jason.encode!(payload)}\n\n"
  end

  defp maybe_put_usage(payload, nil), do: payload
  defp maybe_put_usage(payload, usage), do: Map.put(payload, "usage", usage)
end

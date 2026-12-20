defmodule NovelAgent.Provider.ResponsesStreamTest do
  @moduledoc """
  B71 R2：Responses API SSE 流的失败/截断/取消与工具参数增量归一。

  这些用例保护「流式事实不得冒充完整响应」：失败事件、未正常终止的截断流必须
  失败；provider 显式 incomplete 保留真实内容；工具参数只从真实增量累积并在
  结束时归一到 canonical call_id/raw_arguments。
  """

  use ExUnit.Case, async: true

  alias NovelAgent.Provider.CancellationToken
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.OpenAI
  alias NovelAgent.Test.RequestIRFixture, as: TestRequestIR

  defp ir(text) when is_binary(text), do: TestRequestIR.ir([TestRequestIR.author(text)])

  defp responses_state(eventsource) do
    %OpenAI{
      api_key: "sk-test",
      endpoint: "https://api.openai.com/v1",
      model: "gpt-5-fixture",
      log_fn: nil,
      http_fn: fn
        "https://api.openai.com/v1/responses/input_tokens", _body, _opts ->
          {:error, :http_error, 404, "count unavailable in wire fixture"}

        _url, _body, _opts ->
          raise "responses execute must stream"
      end,
      eventsource_fn: eventsource
    }
    |> Map.put(:wire_api, :responses)
  end

  defp sse(payload), do: "data: #{Jason.encode!(payload)}\n\n"

  defp provider_ctx do
    %{
      provider_name: :openai,
      timeout_policy: NovelAgent.Provider.TimeoutPolicy.resolve(:openai, [], env: %{}),
      model_name: "gpt-5-fixture",
      provider_call_ref: "pcall_responses_stream_test",
      provider_run_id: "prun_responses_stream_test",
      purpose: :conversation,
      owner_refs: %{}
    }
  end

  test "response.failed 作为 provider 显式失败，不产生成功结果" do
    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"type" => "response.created", "response" => %{"model" => "gpt-5-fixture"}}))

      on_data.(
        sse(%{
          "type" => "response.failed",
          "response" => %{
            "error" => %{"code" => "rate_limit_exceeded", "message" => "上游限流"}
          }
        })
      )

      {:ok, 200, ""}
    end

    assert {:error, %{error: error}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(ir("写一句问候")),
               %InferenceParams{},
               provider_ctx()
             )

    assert error.type == :rate_limit
    assert error.message =~ "上游限流"
  end

  test "流提前结束（无 completed/incomplete）时 fail-closed，不把半截增量当完整响应" do
    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"type" => "response.created", "response" => %{"model" => "gpt-5-fixture"}}))

      on_data.(
        sse(%{
          "type" => "response.output_text.delta",
          "item_id" => "msg_1",
          "output_index" => 0,
          "delta" => "只写了一半"
        })
      )

      {:ok, 200, ""}
    end

    assert {:error, %{error: error}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(ir("写一段正文")),
               %InferenceParams{},
               provider_ctx()
             )

    assert error.type == :parse
    assert error.message =~ "未正常终止"
  end

  test "response.incomplete 是合法终止事实：保留真实内容，不误判协议失败" do
    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"type" => "response.created", "response" => %{"model" => "gpt-5-fixture"}}))

      on_data.(
        sse(%{
          "type" => "response.output_text.delta",
          "item_id" => "msg_1",
          "output_index" => 0,
          "delta" => "达到输出上限前的正文"
        })
      )

      on_data.(
        sse(%{
          "type" => "response.incomplete",
          "response" => %{
            "model" => "gpt-5-fixture",
            "usage" => %{"input_tokens" => 2, "output_tokens" => 4},
            "incomplete_details" => %{"reason" => "max_output_tokens"}
          }
        })
      )

      {:ok, 200, ""}
    end

    assert {:ok, %{result: result}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(ir("写一段正文")),
               %InferenceParams{},
               provider_ctx()
             )

    assert result.content == "达到输出上限前的正文"
    assert result.usage.output_tokens == 4
  end

  test "工具参数只从 SSE 增量累积，结束时按 call_id 归一（item id 不混用）" do
    raw = ~s({"query":"沈砚","offset":0})
    {first, second} = String.split_at(raw, 10)

    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"type" => "response.created", "response" => %{"model" => "gpt-5-fixture"}}))

      on_data.(
        sse(%{
          "type" => "response.output_item.added",
          "output_index" => 0,
          "item" => %{
            "type" => "function_call",
            "id" => "fc_private_1",
            "call_id" => "call-read-1",
            "name" => "read_character"
          }
        })
      )

      on_data.(
        sse(%{
          "type" => "response.function_call_arguments.delta",
          "item_id" => "fc_private_1",
          "output_index" => 0,
          "delta" => first
        })
      )

      on_data.(
        sse(%{
          "type" => "response.function_call_arguments.delta",
          "item_id" => "fc_private_1",
          "output_index" => 0,
          "delta" => second
        })
      )

      # done item 不带 final arguments：归一必须使用真实增量累积字节。
      on_data.(
        sse(%{
          "type" => "response.output_item.done",
          "output_index" => 0,
          "item" => %{
            "type" => "function_call",
            "id" => "fc_private_1",
            "call_id" => "call-read-1",
            "name" => "read_character"
          }
        })
      )

      on_data.(
        sse(%{
          "type" => "response.completed",
          "response" => %{
            "model" => "gpt-5-fixture",
            "usage" => %{"input_tokens" => 3, "output_tokens" => 2}
          }
        })
      )

      {:ok, 200, ""}
    end

    prompt =
      TestRequestIR.ir(
        [TestRequestIR.author("读取角色事实")],
        tools: [
          TestRequestIR.tool("read_character", %{
            type: "object",
            properties: %{query: %{type: "string"}}
          })
        ],
        projection: %{tool_choice: "read_character"}
      )

    assert {:ok, %{result: result}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(prompt),
               %InferenceParams{},
               provider_ctx()
             )

    assert [
             %{
               "id" => "call-read-1",
               "name" => "read_character",
               "arguments" => %{"query" => "沈砚", "offset" => 0},
               "raw_arguments" => ^raw
             }
           ] = result.tool_calls
  end

  test "provider execution token 取消时停止消费流并以 cancelled 终态结束" do
    {:ok, token} = CancellationToken.start_link(%{run_id: "run_responses_cancel_test"})
    test_pid = self()

    eventsource = fn _url, _body, _opts, on_data ->
      assert :cont ==
               on_data.(
                 sse(%{
                   "type" => "response.output_text.delta",
                   "item_id" => "msg_1",
                   "output_index" => 0,
                   "delta" => "先"
                 })
               )

      send(test_pid, :first_chunk_consumed)
      assert :ok = CancellationToken.cancel(token, :author_cancelled)

      assert :halt ==
               on_data.(
                 sse(%{
                   "type" => "response.output_text.delta",
                   "item_id" => "msg_1",
                   "output_index" => 0,
                   "delta" => "后"
                 })
               )

      {:ok, 200, ""}
    end

    ctx = Map.put(provider_ctx(), :cancellation_token, token)

    assert {:error, %{events: events, output: output, provider_run: run, error: error}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(ir("写一段正文")),
               %InferenceParams{},
               ctx
             )

    assert_receive :first_chunk_consumed
    assert run.status == :cancelled
    assert output.status == :cancelled
    assert error.type == :cancelled

    event_types = Enum.map(events, & &1.event_type)
    assert :chunk in event_types
    assert :cancelled in event_types
    refute :final_output in event_types
  end

  test "Responses SSE 正文增量进入 provider execution chunk 事件（作者可见前先结构化）" do
    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"type" => "response.created", "response" => %{"model" => "gpt-5-fixture"}}))

      on_data.(
        sse(%{
          "type" => "response.output_text.delta",
          "item_id" => "msg_1",
          "output_index" => 0,
          "delta" => "第一段"
        })
      )

      on_data.(
        sse(%{
          "type" => "response.output_text.delta",
          "item_id" => "msg_1",
          "output_index" => 0,
          "delta" => "第二段"
        })
      )

      on_data.(
        sse(%{
          "type" => "response.completed",
          "response" => %{
            "model" => "gpt-5-fixture",
            "usage" => %{"input_tokens" => 2, "output_tokens" => 2}
          }
        })
      )

      {:ok, 200, ""}
    end

    assert {:ok, %{result: result, events: events}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(ir("写两句")),
               %InferenceParams{},
               provider_ctx()
             )

    assert result.content == "第一段第二段"

    chunk_events = Enum.filter(events, &(&1.event_type == :chunk))
    assert Enum.map(chunk_events, & &1.payload[:content_length]) == [3, 3]
    assert result.usage.output_tokens == 2
  end

  test "done item 缺 id 时用 output_index 同源键补齐增量参数，不用 call_id 错配" do
    raw = ~s({"query":"林渡"})
    {first, second} = String.split_at(raw, 6)

    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"type" => "response.created", "response" => %{"model" => "gpt-5-fixture"}}))

      on_data.(
        sse(%{
          "type" => "response.output_item.added",
          "output_index" => 0,
          "item" => %{
            "type" => "function_call",
            "call_id" => "call-read-2",
            "name" => "read_character"
          }
        })
      )

      # 增量事件没有 item_id：累积键落在 output_index:0。
      on_data.(
        sse(%{
          "type" => "response.function_call_arguments.delta",
          "output_index" => 0,
          "delta" => first
        })
      )

      on_data.(
        sse(%{
          "type" => "response.function_call_arguments.delta",
          "output_index" => 0,
          "delta" => second
        })
      )

      on_data.(
        sse(%{
          "type" => "response.output_item.done",
          "output_index" => 0,
          "item" => %{
            "type" => "function_call",
            "call_id" => "call-read-2",
            "name" => "read_character"
          }
        })
      )

      on_data.(
        sse(%{
          "type" => "response.completed",
          "response" => %{
            "model" => "gpt-5-fixture",
            "usage" => %{"input_tokens" => 3, "output_tokens" => 2}
          }
        })
      )

      {:ok, 200, ""}
    end

    prompt =
      TestRequestIR.ir(
        [TestRequestIR.author("读取角色事实")],
        tools: [
          TestRequestIR.tool("read_character", %{
            type: "object",
            properties: %{query: %{type: "string"}}
          })
        ],
        projection: %{tool_choice: "read_character"}
      )

    assert {:ok, %{result: result}} =
             OpenAI.execute(
               responses_state(eventsource),
               nil,
               TestRequestIR.selected(prompt),
               %InferenceParams{},
               provider_ctx()
             )

    assert [
             %{
               "id" => "call-read-2",
               "name" => "read_character",
               "arguments" => %{"query" => "林渡"},
               "raw_arguments" => ^raw
             }
           ] = result.tool_calls
  end

  @tag :native_identity_contract
  test "Responses 不得以 done 或 completed 输出覆盖同一位置的原始身份" do
    item = native_function_item()

    for key <- ["id", "call_id", "name"] do
      changed = Map.put(item, key, "contradiction")

      assert_native_rejected([
        item_event("added", 0, item),
        item_event("done", 0, changed),
        completed([changed])
      ])

      assert_native_rejected([
        item_event("added", 0, item),
        item_event("done", 0, item),
        completed([changed])
      ])
    end
  end

  @tag :native_identity_contract
  test "Responses 参数分片身份或索引与已登记 item 不一致时拒绝整个组" do
    item = native_function_item()

    for {index, id} <- [{1, item["id"]}, {0, "other_item"}, {nil, item["id"]}, {-1, item["id"]}] do
      assert_native_rejected([
        item_event("added", 0, item),
        argument_event("delta", index, id, "{}"),
        item_event("done", 0, item),
        completed([item])
      ])
    end
  end

  @tag :native_identity_contract
  test "Responses 孤儿参数分片不得被另一完整输出掩盖" do
    item = native_function_item()

    assert_native_rejected([
      argument_event("delta", 0, item["id"], "{}"),
      item_event("added", 0, item),
      completed([item])
    ])
  end

  @tag :native_identity_contract
  test "Responses 增量、参数 done、item done、最终输出的参数字节必须一致" do
    item = native_function_item()
    other = Map.put(item, "arguments", "{\"other\":1}")
    start = item_event("added", 0, Map.put(item, "arguments", ""))
    delta = argument_event("delta", 0, item["id"], "{}")

    for tail <- [
          [argument_event("done", 0, item["id"], other["arguments"]), completed([item])],
          [item_event("done", 0, other), completed([other])],
          [item_event("done", 0, item), completed([other])]
        ] do
      assert_native_rejected([start, delta | tail])
    end
  end

  @tag :native_identity_contract
  test "Responses 最终输出不能静默丢失已登记的工具调用" do
    item = native_function_item()

    assert_native_rejected([
      item_event("added", 0, item),
      item_event("done", 0, item),
      completed([])
    ])
  end

  @tag :native_identity_contract
  test "Responses 合法同源终态保留 call_id 与原始参数字节" do
    item = native_function_item()

    assert {:ok, %{result: result}} =
             execute_native([
               item_event("added", 0, Map.put(item, "arguments", "")),
               argument_event("delta", 0, item["id"], "{"),
               argument_event("delta", 0, item["id"], "}"),
               argument_event("done", 0, item["id"], "{}"),
               item_event("done", 0, item),
               completed([item])
             ])

    assert [%{"id" => "call-original", "raw_arguments" => "{}"}] = result.tool_calls
  end

  defp native_function_item do
    %{
      "type" => "function_call",
      "id" => "fc-original",
      "call_id" => "call-original",
      "name" => "read_character",
      "arguments" => "{}"
    }
  end

  defp item_event(kind, index, item),
    do: %{"type" => "response.output_item.#{kind}", "output_index" => index, "item" => item}

  defp argument_event(kind, index, id, raw) do
    key = if kind == "done", do: "arguments", else: "delta"

    %{
      "type" => "response.function_call_arguments.#{kind}",
      "output_index" => index,
      "item_id" => id,
      key => raw
    }
  end

  defp completed(items), do: %{"type" => "response.completed", "response" => %{"output" => items}}

  defp execute_native(events) do
    eventsource = fn _url, _body, _opts, on_data ->
      Enum.each(events, &on_data.(sse(&1)))
      {:ok, 200, ""}
    end

    OpenAI.execute(
      responses_state(eventsource),
      nil,
      TestRequestIR.selected(ir("读取角色")),
      %InferenceParams{},
      provider_ctx()
    )
  end

  defp assert_native_rejected(events) do
    assert {:error, %{error: %{type: :invalid_response, retryable: false}, events: events}} =
             execute_native(events)

    refute Enum.any?(events, &(&1.event_type == :final_output))
  end
end

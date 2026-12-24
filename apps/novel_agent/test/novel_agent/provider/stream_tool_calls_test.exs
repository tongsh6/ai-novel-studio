defmodule NovelAgent.Provider.StreamToolCallsTest do
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Anthropic
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.OpenAI
  alias NovelCommon.RequestIR.ToolCalls
  alias NovelAgent.Test.RequestIRFixture, as: TestRequestIR

  # tools 存在但模型未被强制调用：真实 adapter 走流式路径，SSE 中仍可能返回
  # 原生 tool_calls（VS-00L §6 投影无损；I-ART-8 不得静默丢字段）。
  defp prompt_ir do
    TestRequestIR.ir(
      [TestRequestIR.author("读取角色事实")],
      tools: [
        TestRequestIR.tool("read_character", %{
          type: "object",
          properties: %{query: %{type: "string"}}
        })
      ],
      projection: %{tool_choice: "none"}
    )
  end

  defp provider_ctx(provider) do
    %{
      provider_name: provider,
      timeout_policy: NovelAgent.Provider.TimeoutPolicy.resolve(provider, [], env: %{}),
      model_name: "fixture-model",
      provider_call_ref: "pcall_stream_tool_test",
      provider_run_id: "prun_stream_tool_test",
      purpose: :conversation,
      owner_refs: %{}
    }
  end

  defp sse(payload), do: "data: #{Jason.encode!(payload)}\n\n"

  defp anthropic_sse(event, payload) do
    "event: #{event}\ndata: #{Jason.encode!(payload)}\n\n"
  end

  test "OpenAI 兼容 SSE 的 tool_call 分片无损累积到 Result.tool_calls" do
    raw_arguments = ~s({"query":"沈砚","offset":0})

    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(
        sse(%{
          "choices" => [
            %{
              "index" => 0,
              "delta" => %{
                "tool_calls" => [
                  %{
                    "index" => 0,
                    "id" => "call-read-1",
                    "type" => "function",
                    "function" => %{"name" => "read_character", "arguments" => ""}
                  }
                ]
              }
            }
          ]
        })
      )

      on_data.(
        sse(%{
          "choices" => [
            %{
              "index" => 0,
              "delta" => %{
                "tool_calls" => [
                  %{"index" => 0, "function" => %{"arguments" => ~s({"query":"沈砚",)}}
                ]
              }
            }
          ]
        })
      )

      on_data.(
        sse(%{
          "choices" => [
            %{
              "index" => 0,
              "delta" => %{
                "tool_calls" => [
                  %{"index" => 0, "function" => %{"arguments" => ~s("offset":0})}}
                ]
              }
            }
          ]
        })
      )

      on_data.(
        sse(%{
          "choices" => [%{"delta" => %{}}],
          "usage" => %{"prompt_tokens" => 9, "completion_tokens" => 4}
        })
      )

      on_data.("data: [DONE]\n\n")
      {:ok, 200, ""}
    end

    parent = self()

    state = %OpenAI{
      api_key: "sk-test",
      endpoint: "https://example.invalid/v1",
      model: "fixture-model",
      eventsource_fn: eventsource,
      log_fn: fn vendor, url, body, log_result, started ->
        send(parent, {:llm_log, vendor, url, body, log_result, started})
      end
    }

    assert {:ok, %{result: result}} =
             OpenAI.execute(
               state,
               nil,
               TestRequestIR.selected(prompt_ir()),
               %InferenceParams{},
               provider_ctx(:openai)
             )

    assert result.content == ""

    assert_received {:llm_log, "openai", "https://example.invalid/v1/chat/completions", log_body,
                     {:ok, ^result, attrs}, started}

    assert log_body.stream == true
    assert attrs.status == 200
    assert attrs.usage == result.usage
    assert is_integer(attrs.duration)
    assert is_integer(started)

    assert attrs.resp_body == %{
             source: "sse_decoder",
             tool_calls: result.tool_calls,
             termination: result.termination
           }

    assert %{wire: "chat_completions", event: "[DONE]", completion: "unknown"} =
             result.termination

    assert [
             %{
               "id" => "call-read-1",
               "name" => "read_character",
               "arguments" => %{"query" => "沈砚", "offset" => 0},
               "raw_arguments" => ^raw_arguments
             }
           ] = result.tool_calls

    assert result.usage.input_tokens == 9
    assert result.usage.output_tokens == 4

    # The actual product constructor receives the adapter result directly.
    assert [%{type: "tool_call", call_id: "call-read-1", name: "read_character"} = call] =
             ToolCalls.blocks(prompt_ir(), [], result.tool_calls)

    assert call.raw_arguments == raw_arguments
    assert call.arguments == %{"query" => "沈砚", "offset" => 0}
    assert call.schema_version == "tools/v1"
    assert :ok = ToolCalls.validate_block(call)

    # A provider may reuse an id in a later response, even when its earlier
    # exchange is no longer in the supplied window.
    assert [
             %{
               call_id: "call-read-1:2",
               provider_call_id: "call-read-1",
               raw_arguments: ^raw_arguments
             }
           ] =
             ToolCalls.blocks(prompt_ir(), ["call-read-1"], result.tool_calls)
  end

  test "Anthropic SSE 的 tool_use input_json_delta 无损累积到 Result.tool_calls" do
    raw_arguments = ~s({"query":"沈砚","offset":6000})

    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(
        anthropic_sse("message_start", %{
          "type" => "message_start",
          "message" => %{
            "model" => "claude-fixture",
            "usage" => %{"input_tokens" => 11, "output_tokens" => 0}
          }
        })
      )

      on_data.(
        anthropic_sse("content_block_start", %{
          "type" => "content_block_start",
          "index" => 0,
          "content_block" => %{
            "type" => "tool_use",
            "id" => "toolu-read-1",
            "name" => "read_character",
            "input" => %{}
          }
        })
      )

      on_data.(
        anthropic_sse("content_block_delta", %{
          "type" => "content_block_delta",
          "index" => 0,
          "delta" => %{"type" => "input_json_delta", "partial_json" => ~s({"query":"沈砚",)}
        })
      )

      on_data.(
        anthropic_sse("content_block_delta", %{
          "type" => "content_block_delta",
          "index" => 0,
          "delta" => %{"type" => "input_json_delta", "partial_json" => ~s("offset":6000})}
        })
      )

      on_data.(
        anthropic_sse("content_block_stop", %{
          "type" => "content_block_stop",
          "index" => 0
        })
      )

      on_data.(
        anthropic_sse("message_delta", %{
          "type" => "message_delta",
          "usage" => %{"output_tokens" => 6}
        })
      )

      on_data.(anthropic_sse("message_stop", %{"type" => "message_stop"}))
      {:ok, 200, ""}
    end

    parent = self()

    state = %Anthropic{
      api_key: "sk-ant-test",
      model: "claude-fixture",
      eventsource_fn: eventsource,
      log_fn: fn vendor, url, body, log_result, started ->
        send(parent, {:llm_log, vendor, url, body, log_result, started})
      end
    }

    assert {:ok, %{result: result}} =
             Anthropic.execute(
               state,
               nil,
               TestRequestIR.selected(prompt_ir()),
               %InferenceParams{},
               provider_ctx(:anthropic)
             )

    assert result.content == ""

    assert [
             %{
               "id" => "toolu-read-1",
               "name" => "read_character",
               "arguments" => %{"query" => "沈砚", "offset" => 6000},
               "raw_arguments" => ^raw_arguments
             }
           ] = result.tool_calls

    assert result.usage.input_tokens == 11
    assert result.usage.output_tokens == 6

    assert_received {:llm_log, "anthropic", "https://api.anthropic.com/v1/messages", log_body,
                     {:ok, ^result, attrs}, started}

    assert is_map(log_body)
    assert attrs.status == 200
    assert attrs.usage == result.usage
    assert is_integer(attrs.duration)
    assert is_integer(started)

    assert attrs.resp_body == %{
             source: "sse_decoder",
             tool_calls: result.tool_calls,
             termination: result.termination
           }

    assert %{wire: "anthropic_messages", event: "message_stop", completion: "unknown"} =
             result.termination

    assert [%{type: "tool_call", call_id: "toolu-read-1"} = call] =
             ToolCalls.blocks(prompt_ir(), [], result.tool_calls)

    assert call.raw_arguments == raw_arguments
  end

  # 预期来自协议终结及作者交付边界，不由 decoder 的返回值反推。
  @tag :terminal_contract
  test "Chat HTTP200 和部分正文不能替代完整终结帧" do
    text = sse(%{"choices" => [%{"delta" => %{"content" => "尚未结束的原文"}}]})

    for suffix <- [
          "",
          sse(%{"choices" => [%{"delta" => %{}, "finish_reason" => "stop"}]}),
          sse(%{"choices" => [], "usage" => %{"prompt_tokens" => 7, "completion_tokens" => 3}}),
          sse(%{"choices" => [%{"delta" => %{"content" => "[DONE]"}}]}),
          "data: [DONE]",
          "data: [DONE]\n"
        ] do
      assert {:error, %{error: %{type: :parse}, events: events}} =
               execute_terminal_stream(:openai, [text, suffix])

      assert Enum.any?(events, &(&1.event_type == :chunk))
      assert Enum.any?(events, &(&1.event_type == :error))
      refute Enum.any?(events, &(&1.event_type == :final_output))
    end
  end

  @tag :terminal_contract
  test "完整工具 JSON 在 Chat 流未终结时也不可成为成功工具结果" do
    chunk =
      sse(%{
        "choices" => [
          %{
            "index" => 0,
            "delta" => %{
              "tool_calls" => [
                %{
                  "index" => 0,
                  "id" => "call-original",
                  "function" => %{"name" => "read_character", "arguments" => "{}"}
                }
              ]
            }
          }
        ]
      })

    assert {:error, %{error: %{type: :parse}, events: events}} =
             execute_terminal_stream(:openai, [chunk])

    refute Enum.any?(events, &(&1.event_type == :final_output))
  end

  @tag :terminal_contract
  test "Chat 合法终结可跨任意分片，正文和工具字节不被终结信号修改" do
    text = "原文 **不修改**\n\n末行"
    chunk = sse(%{"choices" => [%{"delta" => %{"content" => text}}]})
    terminal = "data: [DONE]\n\n"

    for split <- 0..byte_size(terminal) do
      <<left::binary-size(split), right::binary>> = terminal
      assert {:ok, %{result: result}} = execute_terminal_stream(:openai, [chunk, left, right])
      assert result.content == text
    end
  end

  @tag :terminal_contract
  test "供应商错误或终结后的新输出不能被 DONE 洗成成功" do
    text = sse(%{"choices" => [%{"delta" => %{"content" => "已收到的预览"}}]})
    error = sse(%{"error" => %{"message" => "upstream failed"}})

    for chunks <- [[text, error, "data: [DONE]\n\n"], [text, "data: [DONE]\n\n", text]] do
      assert {:error, %{events: events}} = execute_terminal_stream(:openai, chunks)
      refute Enum.any?(events, &(&1.event_type == :final_output))
    end
  end

  @tag :terminal_contract
  test "Anthropic 只认 message_stop，不借正文、usage、stop_reason 或 Chat 标记签完成" do
    text =
      anthropic_sse("content_block_delta", %{
        "type" => "content_block_delta",
        "delta" => %{"type" => "text_delta", "text" => "原始增量"}
      })

    stop = anthropic_sse("message_stop", %{"type" => "message_stop"})

    for suffix <- [
          "",
          "data: [DONE]\n\n",
          String.trim_trailing(stop),
          anthropic_sse("message_delta", %{
            "type" => "message_delta",
            "delta" => %{"stop_reason" => "end_turn"},
            "usage" => %{"output_tokens" => 4}
          })
        ] do
      assert {:error, %{error: %{type: :parse}, events: events}} =
               execute_terminal_stream(:anthropic, [text, suffix])

      assert Enum.any?(events, &(&1.event_type == :chunk))
      refute Enum.any?(events, &(&1.event_type == :final_output))
    end

    assert {:ok, %{result: result}} = execute_terminal_stream(:anthropic, [text, stop])
    assert result.content == "原始增量"
  end

  @tag :terminal_contract
  test "SSE CRLF 跨分片不能把一行结尾误认为空行终结" do
    text = sse(%{"choices" => [%{"delta" => %{"content" => "原文"}}]})
    incomplete = "data: [DONE]\r\n"

    for split <- 0..byte_size(incomplete) do
      <<left::binary-size(split), right::binary>> = incomplete

      assert {:error, %{error: %{type: :parse}}} =
               execute_terminal_stream(:openai, [text, left, right])
    end

    for terminal <- ["data: [DONE]\r\n\r\n", "data: [DONE]\r\r"],
        split <- 0..byte_size(terminal) do
      <<left::binary-size(split), right::binary>> = terminal

      assert {:ok, %{result: %{content: "原文"}}} =
               execute_terminal_stream(:openai, [text, left, right])
    end
  end

  @tag :terminal_contract
  test "合法终结后的未封闭 SSE 尾部不补发事件，也不抹掉已确认终结" do
    text = sse(%{"choices" => [%{"delta" => %{"content" => "原文"}}]})

    for tail <- [": keepalive", "event: ping\n", "data: {\"ignored\":true}"] do
      assert {:ok, %{result: %{content: "原文"}}} =
               execute_terminal_stream(:openai, [text, "data: [DONE]\n\n", tail])

      assert {:error, %{error: %{type: :parse}}} =
               execute_terminal_stream(:openai, [text, tail])
    end
  end

  @tag :terminal_contract
  test "真实 HTTP200 EOF 仍须协议终结，不以 eventsource 替身代签传输" do
    text = sse(%{"choices" => [%{"delta" => %{"content" => "真实传输原文"}}]})

    for {suffix, expected} <- [{"", :error}, {"data: [DONE]\n\n", :ok}] do
      {:ok, listener} = :gen_tcp.listen(0, [:binary, active: false, ip: {127, 0, 0, 1}])
      {:ok, {_ip, port}} = :inet.sockname(listener)
      body = text <> suffix

      server =
        Task.async(fn ->
          {:ok, socket} = :gen_tcp.accept(listener, 2_000)

          try do
            request = read_http_request(socket, "")

            :ok =
              :gen_tcp.send(
                socket,
                "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nContent-Length: " <>
                  Integer.to_string(byte_size(body)) <> "\r\nConnection: close\r\n\r\n" <> body
              )

            request
          after
            :gen_tcp.close(socket)
          end
        end)

      try do
        state = %OpenAI{
          api_key: "fixture",
          endpoint: "http://127.0.0.1:#{port}/v1",
          model: "fixture-model",
          log_fn: nil
        }

        {outcome, execution} =
          OpenAI.execute(
            state,
            nil,
            TestRequestIR.selected(prompt_ir()),
            %InferenceParams{},
            provider_ctx(:openai)
          )

        assert outcome == expected
        assert Task.await(server, 3_000)["stream"] == true

        if expected == :error do
          assert execution.error.type == :parse
          refute Enum.any?(execution.events, &(&1.event_type == :final_output))
        else
          assert execution.result.content == "真实传输原文"
        end
      after
        Task.shutdown(server, :brutal_kill)
        :gen_tcp.close(listener)
      end
    end
  end

  # 仅服务上面的单请求 loopback 反例，不构造通用服务器或替换产品 HTTP。
  defp read_http_request(socket, buffer) do
    case String.split(buffer, "\r\n\r\n", parts: 2) do
      [headers, body] ->
        [_, length] = Regex.run(~r/content-length:\s*(\d+)/i, headers)

        if byte_size(body) >= String.to_integer(length) do
          Jason.decode!(body)
        else
          {:ok, data} = :gen_tcp.recv(socket, 0, 2_000)
          read_http_request(socket, buffer <> data)
        end

      _ ->
        {:ok, data} = :gen_tcp.recv(socket, 0, 2_000)
        read_http_request(socket, buffer <> data)
    end
  end

  @tag :native_identity_contract
  test "Chat 同一位置身份冲突不得被后续完整参数掩盖" do
    first = native_chat_call(0, "original", "read_character", "{")

    for next <- [
          native_chat_call(0, "different", "read_character", "}"),
          native_chat_call(0, "original", "different_tool", "}")
        ] do
      assert_rejected_native(:openai, [
        chat_calls([first]),
        chat_calls([next]),
        "data: [DONE]\n\n"
      ])
    end
  end

  @tag :native_identity_contract
  test "Chat 缺失或非法工具索引不得归到索引零" do
    original = native_chat_call(0, "original", "read_character", "{")

    for invalid <- [nil, -1, "0", 1.5] do
      next = %{"index" => invalid, "function" => %{"arguments" => "}"}}

      assert_rejected_native(:openai, [
        chat_calls([original]),
        chat_calls([next]),
        "data: [DONE]\n\n"
      ])
    end
  end

  @tag :native_identity_contract
  test "Chat 同一调用 ID 不能跨两个位置重复交付" do
    calls = [
      native_chat_call(0, "reused", "read_character", "{}"),
      native_chat_call(1, "reused", "read_character", "{}")
    ]

    assert_rejected_native(:openai, [chat_calls(calls), "data: [DONE]\n\n"])
  end

  @tag :native_identity_contract
  test "Chat 合法交错分片仍按真实位置无损合成" do
    first = [
      native_chat_call(0, "one", "read_character", "{"),
      native_chat_call(1, "two", "read_character", "{\"query\":")
    ]

    second = [
      %{"index" => 1, "function" => %{"arguments" => "\"原文\"}"}},
      %{"index" => 0, "function" => %{"arguments" => "}"}}
    ]

    assert {:ok, %{result: result}} =
             execute_terminal_stream(:openai, [
               chat_calls(first),
               chat_calls(second),
               "data: [DONE]\n\n"
             ])

    assert Enum.map(result.tool_calls, &{&1["id"], &1["raw_arguments"]}) ==
             [{"one", "{}"}, {"two", "{\"query\":\"原文\"}"}]
  end

  @tag :native_identity_contract
  test "Chat 缺失或非法 choice 索引不能成为合法工具位置" do
    call = native_chat_call(0, "original", "read_character", "{}")

    for choice <- [
          %{"delta" => %{"tool_calls" => [call]}},
          %{"index" => -1, "delta" => %{"tool_calls" => [call]}},
          %{"index" => "0", "delta" => %{"tool_calls" => [call]}}
        ] do
      assert_rejected_native(:openai, [sse(%{"choices" => [choice]}), "data: [DONE]\n\n"])
    end
  end

  @tag :native_identity_contract
  test "Chat 孤儿参数分片不能被后续调用身份认领" do
    orphan = %{"index" => 0, "function" => %{"arguments" => "{"}}
    later = native_chat_call(0, "later", "read_character", "}")

    assert_rejected_native(:openai, [
      chat_calls([orphan]),
      chat_calls([later]),
      "data: [DONE]\n\n"
    ])
  end

  defp native_chat_call(index, id, name, arguments) do
    %{"index" => index, "id" => id, "function" => %{"name" => name, "arguments" => arguments}}
  end

  defp chat_calls(calls),
    do: sse(%{"choices" => [%{"index" => 0, "delta" => %{"tool_calls" => calls}}]})

  defp assert_rejected_native(provider, chunks) do
    assert {:error, %{error: %{type: :invalid_response, retryable: false}, events: events}} =
             execute_terminal_stream(provider, chunks)

    refute Enum.any?(events, &(&1.event_type == :final_output))
  end

  @tag :native_identity_contract
  test "Anthropic 同一工具块不得以新 start 覆盖原始身份" do
    assert_rejected_native(:anthropic, [
      anthropic_tool_start(0, "original"),
      anthropic_tool_start(0, "different"),
      anthropic_tool_stop()
    ])
  end

  @tag :native_identity_contract
  test "Anthropic 缺失或非法块索引不得归到零" do
    for index <- [nil, -1, "0"] do
      assert_rejected_native(:anthropic, [
        anthropic_tool_start(index, "original"),
        anthropic_tool_stop()
      ])
    end
  end

  @tag :native_identity_contract
  test "Anthropic 不允许后续 start 洗掉孤儿参数分片" do
    assert_rejected_native(:anthropic, [
      anthropic_sse("content_block_delta", %{
        "type" => "content_block_delta",
        "index" => 0,
        "delta" => %{"type" => "input_json_delta", "partial_json" => "{}"}
      }),
      anthropic_tool_start(0, "later"),
      anthropic_tool_stop()
    ])
  end

  defp anthropic_tool_start(index, id) do
    anthropic_sse("content_block_start", %{
      "type" => "content_block_start",
      "index" => index,
      "content_block" => %{
        "type" => "tool_use",
        "id" => id,
        "name" => "read_character",
        "input" => %{}
      }
    })
  end

  defp anthropic_tool_stop, do: anthropic_sse("message_stop", %{"type" => "message_stop"})

  test "对话工具参数不流向作者，即使正文先到、内部用途最后到，普通叙述也照常送达" do
    first = native_chat_call(0, "trial", "propose_prose", ~s({"body":"原句先不交",))
    last = %{"index" => 0, "function" => %{"arguments" => ~s("purpose":"draft"})}}

    first_public =
      sse(%{"choices" => [%{"index" => 0, "delta" => %{"content" => "再读 {前段}"}}]})

    last_public =
      sse(%{"choices" => [%{"index" => 0, "delta" => %{"content" => "，后段。"}}]})

    assert {:ok, %{result: result, events: events}} =
             execute_terminal_stream(
               :openai,
               [
                 chat_calls([first]),
                 chat_calls([last]),
                 first_public,
                 last_public,
                 "data: [DONE]\n\n"
               ],
               %{content_visibility: :author}
             )

    assert [%{"raw_arguments" => ~s({"body":"原句先不交","purpose":"draft"})}] = result.tool_calls

    chunks =
      for %{event_type: :chunk, visibility: :author, payload: payload} <- events, do: payload

    assert Enum.map(chunks, & &1[:author_narrative_delta]) == ["再读 {前段}", "，后段。"]
    refute Enum.any?(chunks, &Map.has_key?(&1, :text_delta))
    refute Enum.any?(chunks, &Map.has_key?(&1, :content))
    refute inspect(chunks) =~ "原句先不交"
    refute Enum.any?(chunks, &Map.has_key?(&1, :author_content_delta))
    assert Enum.any?(events, &(&1.event_type == :chunk and &1.visibility == :developer))
  end

  defp execute_terminal_stream(provider, chunks, opts \\ %{}) do
    eventsource = fn _url, _body, _opts, on_data ->
      Enum.each(chunks, on_data)
      {:ok, 200, ""}
    end

    state =
      case provider do
        :openai ->
          %OpenAI{
            api_key: "fixture",
            endpoint: "https://example.invalid/v1",
            model: "fixture-model",
            log_fn: nil,
            eventsource_fn: eventsource
          }

        :anthropic ->
          %Anthropic{
            api_key: "fixture",
            model: "fixture-model",
            log_fn: nil,
            eventsource_fn: eventsource
          }
      end

    state.__struct__.execute(
      state,
      nil,
      TestRequestIR.selected(prompt_ir()),
      %InferenceParams{},
      Map.merge(provider_ctx(provider), opts)
    )
  end

  # VS-00L §6.4 usage recovery：Chat Completions 流式只有显式声明
  # stream_options.include_usage 才会在 [DONE] 前收到 usage chunk。官方 usage chunk
  # 形态是 choices: []（不携带内容），decoder 必须如实归一到 Result.usage。
  test "OpenAI 兼容 Chat 流式请求声明 stream_options.include_usage 并归一标准 usage chunk" do
    parent = self()

    eventsource = fn _url, body, _opts, on_data ->
      send(parent, {:request_body, body})

      on_data.(sse(%{"choices" => [%{"delta" => %{"content" => "正文"}}]}))

      on_data.(
        sse(%{
          "choices" => [],
          "usage" => %{"prompt_tokens" => 7, "completion_tokens" => 3}
        })
      )

      on_data.("data: [DONE]\n\n")
      {:ok, 200, ""}
    end

    state = %OpenAI{
      api_key: "sk-test",
      endpoint: "https://example.invalid/v1",
      model: "fixture-model",
      eventsource_fn: eventsource,
      log_fn: nil
    }

    assert {:ok, %{result: result}} =
             OpenAI.execute(
               state,
               nil,
               TestRequestIR.selected(prompt_ir()),
               %InferenceParams{},
               provider_ctx(:openai)
             )

    assert_received {:request_body, body}
    assert body.stream == true
    assert body.stream_options == %{include_usage: true}

    assert result.content == "正文"
    assert result.usage.input_tokens == 7
    assert result.usage.output_tokens == 3
  end

  test "缺 usage 帧时用量保持未知，不伪造实测零值" do
    eventsource = fn _url, _body, _opts, on_data ->
      on_data.(sse(%{"choices" => [%{"delta" => %{"content" => "正文"}}]}))
      on_data.("data: [DONE]\n\n")
      {:ok, 200, ""}
    end

    state = %OpenAI{
      api_key: "sk-test",
      endpoint: "https://example.invalid/v1",
      model: "fixture-model",
      eventsource_fn: eventsource,
      log_fn: nil
    }

    assert {:ok, %{result: result}} =
             OpenAI.execute(
               state,
               nil,
               TestRequestIR.selected(prompt_ir()),
               %InferenceParams{},
               provider_ctx(:openai)
             )

    assert result.content == "正文"
    assert result.usage.input_tokens == nil
    assert result.usage.output_tokens == nil
  end
end

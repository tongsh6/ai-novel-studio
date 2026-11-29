defmodule NovelApplication.ProviderTerminationFactsTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.{Execution, InferenceParams, NativeToolExchange, OpenAI, Result}
  alias NovelAgent.Provider.SSEStream
  alias NovelAgent.Provider.SSEStream.AnthropicDecoder
  alias NovelAgent.Provider.SSEStream.ChatDecoder
  alias NovelAgent.Provider.SSEStream.ResponsesDecoder
  alias NovelApplication.{AuthoringTranscript, JudgmentProtocol, WorkService}
  alias NovelCommon.RequestIR

  import NovelApplication.TestAgenticLoopFixtures, only: [judgment_input: 0]
  alias NovelPersistence.ProviderRunLog
  alias NovelPersistence.Repo
  alias NovelPersistence.WorkSessionRepo

  setup do
    :ok = Sandbox.checkout(Repo)
    {:ok, work} = WorkService.create(%{title: "原生响应终止事实"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id, title: "隔离会话"})
    %{work: work, session: session}
  end

  # 独立 oracle：原生 reason 与终止标记分别决定完成资格，HTTP 200 不是完成证明。
  # 这里通过真实 SSEStream 消费受控原生帧，不冒充新实模。
  for {wire, decoder, event, reason, completion} <- [
        {:chat, ChatDecoder, "[DONE]", "stop", "complete"},
        {:chat, ChatDecoder, "[DONE]", "length", "incomplete"},
        {:chat, ChatDecoder, "[DONE]", "content_filter", "incomplete"},
        {:chat, ChatDecoder, "[DONE]", nil, "unknown"},
        {:chat, ChatDecoder, nil, "stop", "unknown"},
        {:anthropic, AnthropicDecoder, "message_stop", "end_turn", "complete"},
        {:anthropic, AnthropicDecoder, "message_stop", "max_tokens", "incomplete"},
        {:anthropic, AnthropicDecoder, "message_stop", "pause_turn", "incomplete"},
        {:anthropic, AnthropicDecoder, "message_stop", nil, "unknown"},
        {:anthropic, AnthropicDecoder, nil, "end_turn", "unknown"},
        {:responses, ResponsesDecoder, "response.completed", nil, "complete"},
        {:responses, ResponsesDecoder, "response.incomplete", "max_output_tokens", "incomplete"},
        {:responses, ResponsesDecoder, "response.incomplete", nil, "incomplete"},
        {:responses, ResponsesDecoder, nil, nil, "unknown"}
      ] do
    test "#{wire} #{event || "missing terminal"} #{reason || "no reason"} preserves #{completion} through persistence",
         context do
      wire = unquote(wire)
      event = unquote(event)
      reason = unquote(reason)
      completion = unquote(completion)
      decoder = unquote(decoder)

      expected = %{wire: wire_name(wire), event: event, reason: reason, completion: completion}
      execution = execute(decoder, frames(wire, event, reason))
      facts = assert_execution(execution, event, expected)

      assert :ok =
               ProviderRunLog.record_execution(execution, %{
                 agent_run_id: "run-termination-fixture",
                 work_id: context.work.id,
                 session_id: context.session.id,
                 parent_turn_ref: "turn-termination-fixture"
               })

      stored = ProviderRunLog.get_output(facts.provider_run.provider_run_id)

      assert stored.content_summary["termination"] ==
               Jason.decode!(Jason.encode!(facts.output.content.termination))

      assert_receive {:termination_log, logged}
      assert log_termination(logged) == facts.output.content.termination
    end
  end

  # Actual SSE responses, not a fabricated canonical call list. A malformed member
  # invalidates the whole group; even a valid sibling must not reach a consumer.
  for {wire, decoder} <- [
        {:chat, ChatDecoder},
        {:anthropic, AnthropicDecoder},
        {:responses, ResponsesDecoder}
      ],
      scenario <- [
        :valid,
        :missing_name,
        :mixed_missing_name,
        :missing_id,
        :invalid_json,
        :length
      ] do
    test "#{wire} #{scenario} preserves complete native group and rejects unsafe dispatch",
         context do
      wire = unquote(wire)
      scenario = unquote(scenario)
      calls = native_calls(scenario)
      execution = execute(unquote(decoder), native_frames(wire, calls, scenario))

      assert_native_group_for_wire(execution, wire, scenario, calls, context)
    end
  end

  # Exercise the real adapter/projector on both requests; the remote response
  # bytes are controlled, while no business parser may consume invalid input.
  for wire <- [:chat, :responses] do
    test "#{wire} malformed arguments are corrected by the native exchange" do
      wire = unquote(wire)
      bad = hd(native_calls(:invalid_json))
      good = hd(native_calls(:valid))

      provider =
        feedback_provider(wire, [
          native_frames(wire, [bad], :valid),
          native_frames(wire, [good], :valid)
        ])

      ir =
        RequestIR.new(%{
          run: %{run_id: "native-feedback"},
          system: RequestIR.system_envelope(),
          tools: [%{name: "read_character", input_schema: %{type: "object"}}],
          messages: [RequestIR.message(:user, :author, [RequestIR.text_block("核对角色事实")])]
        })

      owner = self()

      parser = fn result ->
        send(owner, {:parsed_native, result.tool_calls})
        assert [%{"arguments" => %{"query" => "Harbor"}}] = result.tool_calls
        %{status: :ok, value: "Harbor"}
      end

      error = fn code, reason -> %{status: :error, error: %{code: code, reason: reason}} end

      assert {%{status: :ok, value: "Harbor"}, session} =
               NativeToolExchange.run(ir, provider, "read_character", parser, error)

      assert session.provider_call_count == 2
      assert_receive {:parsed_native, [%{id: "good-call"}]}
      refute_receive {:parsed_native, _}
      assert_feedback_wire(wire, bad)
      assert {:ok, ["good-call"]} = RequestIR.pending_call_ids(session.request_ir)
    end

    test "#{wire} judgment rejects malformed parameters before publishing a reply" do
      wire = unquote(wire)
      bad = %{id: "bad-judgment", name: "judgment_decision", args: ~s({"action":)}

      final = final_reply_frames(wire)

      provider = feedback_provider(wire, [native_frames(wire, [bad], :valid), final])

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 %Execution{result_fn: provider},
                 %{},
                 judgment_input()
               )

      assert judgment.provider_call_count == 2
      assert judgment.action == "reply"
      assert judgment.narrative == "原生正文"
      assert_feedback_wire(wire, bad)
      assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
      assert {:ok, []} = RequestIR.pending_call_ids(ir)
    end
  end

  test "unrepresentable native call cannot be blindly retried by independent judgment" do
    bad = %{id: nil, name: "judgment_decision", args: "{}"}

    provider =
      feedback_provider(:chat, [native_frames(:chat, [bad], :valid), final_reply_frames(:chat)])

    assert {:error, %{type: :invalid_response, retryable: false}, state} =
             JudgmentProtocol.request_judgment(
               %Execution{result_fn: provider},
               %{},
               judgment_input()
             )

    assert state.provider_call_count == 1
    assert_receive {:feedback_wire, 1, _, _}
    refute_receive {:feedback_wire, 2, _, _}
  end

  test "explicit transport retry cannot retry an unrepresentable native response" do
    bad = hd(native_calls(:missing_id))

    provider =
      feedback_provider(:responses, [
        native_frames(:responses, [bad], :valid),
        native_frames(:responses, native_calls(:valid), :valid)
      ])

    ir =
      RequestIR.new(%{
        run: %{run_id: "native-unrepresentable"},
        system: RequestIR.system_envelope(),
        tools: [%{name: "read_character", input_schema: %{type: "object"}}],
        messages: [RequestIR.message(:user, :author, [RequestIR.text_block("核对角色事实")])]
      })

    error = fn code, reason -> %{status: :error, error: %{code: code, reason: reason}} end

    assert {%{status: :error, error: %{code: "provider_error", reason: %{retryable: false}}},
            session} =
             NativeToolExchange.run(
               ir,
               provider,
               "read_character",
               fn _ -> flunk("invalid response reached parser") end,
               error,
               retry_transport: true
             )

    assert session.provider_call_count == 1
    assert session.request_ir == ir
    assert_receive {:feedback_wire, 1, _, _}
    refute_receive {:feedback_wire, 2, _, _}
  end

  defp final_reply_frames(:chat), do: frames(:chat, "[DONE]", "stop")
  defp final_reply_frames(:responses), do: frames(:responses, "response.completed", nil)

  defp assert_native_group_for_wire(execution, wire, :invalid_json, calls, _context)
       when wire in [:chat, :responses] do
    assert {:ok, facts} = execution
    assert facts.output.status == :ok

    assert [%{"id" => "bad-json", "arguments" => nil, "raw_arguments" => raw}] =
             facts.result.tool_calls

    assert raw == hd(calls).args
    assert facts.output.content.tool_calls == facts.result.tool_calls
  end

  defp assert_native_group_for_wire(execution, _wire, scenario, calls, context),
    do: assert_native_group(execution, scenario, calls, context)

  defp feedback_provider(wire, responses) do
    key = make_ref()
    Process.put(key, {responses, 0})
    owner = self()

    fn ir ->
      {[frames | rest], attempt} = Process.get(key)
      attempt = attempt + 1
      Process.put(key, {rest, attempt})
      feedback_request(wire, frames, attempt, owner, ir)
    end
  end

  defp feedback_source(frames, attempt, owner) do
    fn url, body, opts, on_data ->
      send(owner, {:feedback_wire, attempt, url, Jason.decode!(Jason.encode!(body))})
      opts[:on_request_attempt].()
      Enum.each(frames, fn frame -> :cont = on_data.(frame) end)
      {:ok, 200, ""}
    end
  end

  defp feedback_request(wire, frames, attempt, owner, ir) do
    model = "gpt-5-fixture"

    state = %OpenAI{
      api_key: "fixture",
      endpoint: "https://example.invalid/v1",
      model: model,
      timeout: 100,
      log_fn: nil,
      eventsource_fn: feedback_source(frames, attempt, owner)
    }

    state = if wire == :responses, do: Map.put(state, :wire_api, :responses), else: state

    ctx = %{
      provider_name: :openai,
      model_name: model,
      provider_call_ref: "pcall-feedback-#{attempt}",
      provider_run_id: "prun-feedback-#{attempt}",
      purpose: :conversation,
      owner_refs: %{}
    }

    case OpenAI.execute(state, nil, ir, %InferenceParams{}, ctx) do
      {:ok, %{result: result} = facts} ->
        send(owner, {:feedback_result, attempt, result})
        {:ok, Result.with_execution(result, facts)}

      {:error, facts} ->
        {:error, facts.error}
    end
  end

  defp assert_feedback_wire(wire, bad) do
    assert_receive {:feedback_result, 1, first_result}

    assert [%{"id" => id, "name" => name, "arguments" => nil, "raw_arguments" => raw}] =
             first_result.tool_calls

    assert {id, name, raw} == {bad.id, bad.name, bad.args}

    assert_receive {:feedback_wire, 1, url, first}
    assert_receive {:feedback_wire, 2, ^url, second}
    refute_receive {:feedback_wire, 3, _, _}

    {first_items, second_items, call, receipt, raw_receipt} = feedback_items(wire, first, second)
    assert Enum.take(second_items, length(first_items)) == first_items
    assert call["id"] == bad.id
    assert call["name"] == bad.name
    assert call["arguments"] == bad.args
    assert receipt == bad.id
    decoded = Jason.decode!(raw_receipt)
    assert decoded["ok"] == false
    assert decoded["error_code"] == "invalid_native_tool_arguments"
    assert decoded["retryable"] == true
    assert is_binary(decoded["message"])
    assert decoded["budget_after"]["exchange"]["provider_call_count"] == 1
  end

  defp feedback_items(:chat, first, second) do
    [assistant] = Enum.filter(second["messages"], &(&1["role"] == "assistant"))
    [call] = assistant["tool_calls"]
    [receipt] = Enum.filter(second["messages"], &(&1["role"] == "tool"))
    normalized = Map.put(call["function"], "id", call["id"])

    {first["messages"], second["messages"], normalized, receipt["tool_call_id"],
     receipt["content"]}
  end

  defp feedback_items(:responses, first, second) do
    [call] = Enum.filter(second["input"], &(&1["type"] == "function_call"))
    [receipt] = Enum.filter(second["input"], &(&1["type"] == "function_call_output"))
    normalized = Map.put(call, "id", call["call_id"])
    {first["input"], second["input"], normalized, receipt["call_id"], receipt["output"]}
  end

  defp native_calls(:missing_name), do: [%{id: "bad-call", name: nil, args: ~s({"marker":"bad"})}]
  defp native_calls(:mixed_missing_name), do: native_calls(:valid) ++ native_calls(:missing_name)
  defp native_calls(:missing_id), do: [%{id: nil, name: "read_character", args: "{}"}]

  defp native_calls(:invalid_json),
    do: [%{id: "bad-json", name: "read_character", args: ~s({"marker":)}]

  defp native_calls(_),
    do: [%{id: "good-call", name: "read_character", args: ~s({ "query": "Harbor" })}]

  defp assert_native_group({:ok, facts}, :valid, [call], _context) do
    assert [%{"id" => id, "name" => name, "raw_arguments" => raw}] = facts.result.tool_calls
    assert {id, name, raw} == {call.id, call.name, call.args}
    assert facts.result.tool_calls == facts.output.content.tool_calls
  end

  defp assert_native_group(execution, scenario, calls, context) do
    assert {:error, facts} = execution
    assert facts.provider_run.status == :failed
    assert facts.output.status == :error
    assert facts.error.type == :invalid_response
    assert facts.error.retryable == false
    refute Map.has_key?(facts, :result)
    refute Map.has_key?(facts.output.content, :tool_calls)

    expected_reason =
      if scenario == :length,
        do: "incomplete_native_tool_group",
        else: "invalid_native_tool_group"

    assert facts.error.details.failure_kind == expected_reason
    assert facts.error.details.native_tool_call_count == length(calls)
    assert_receive {:termination_log, {:error, _, %{resp_body: body}}}
    assert Enum.map(body.tool_calls, &Map.get(&1, "raw_arguments")) == Enum.map(calls, & &1.args)
    assert Enum.map(body.tool_calls, &Map.get(&1, "id")) == Enum.map(calls, & &1.id)
    assert Enum.map(body.tool_calls, &Map.get(&1, "name")) == Enum.map(calls, & &1.name)

    assert :ok =
             ProviderRunLog.record_execution(execution, %{
               agent_run_id: "run-native-group-fixture",
               work_id: context.work.id,
               session_id: context.session.id,
               parent_turn_ref: "turn-native-group-fixture"
             })

    stored = ProviderRunLog.get_output(facts.provider_run.provider_run_id)
    assert stored.error_summary["details"]["failure_kind"] == expected_reason
    assert stored.error_summary["details"]["native_tool_call_count"] == length(calls)
    refute inspect(stored.error_summary) =~ "Harbor"
    refute inspect(stored.error_summary) =~ "marker"
  end

  defp native_frames(:chat, calls, scenario) do
    deltas =
      calls
      |> Enum.with_index()
      |> Enum.map(fn {call, index} ->
        function = %{"arguments" => call.args}
        function = if call.name, do: Map.put(function, "name", call.name), else: function
        delta = %{"index" => index, "type" => "function", "function" => function}
        if call.id, do: Map.put(delta, "id", call.id), else: delta
      end)

    reason = if scenario == :length, do: "length", else: "tool_calls"

    [
      sse(%{
        "choices" => [%{"index" => 0, "delta" => %{"content" => "原生正文", "tool_calls" => deltas}}]
      }),
      sse(%{"choices" => [%{"index" => 0, "delta" => %{}, "finish_reason" => reason}]}),
      "data: [DONE]\n\n"
    ]
  end

  defp native_frames(:anthropic, calls, scenario) do
    blocks =
      calls
      |> Enum.with_index(1)
      |> Enum.flat_map(fn {call, index} ->
        block = %{"type" => "tool_use", "input" => %{}}
        block = if call.id, do: Map.put(block, "id", call.id), else: block
        block = if call.name, do: Map.put(block, "name", call.name), else: block

        [
          sse(%{"type" => "content_block_start", "index" => index, "content_block" => block}),
          sse(%{
            "type" => "content_block_delta",
            "index" => index,
            "delta" => %{"type" => "input_json_delta", "partial_json" => call.args}
          }),
          sse(%{"type" => "content_block_stop", "index" => index})
        ]
      end)

    reason = if scenario == :length, do: "max_tokens", else: "tool_use"

    [
      sse(%{"type" => "message_start", "message" => %{"model" => "fixture"}}),
      sse(%{
        "type" => "content_block_delta",
        "index" => 0,
        "delta" => %{"type" => "text_delta", "text" => "原生正文"}
      })
    ] ++
      blocks ++
      [
        sse(%{"type" => "message_delta", "delta" => %{"stop_reason" => reason}}),
        sse(%{"type" => "message_stop"})
      ]
  end

  defp native_frames(:responses, calls, scenario) do
    items =
      calls
      |> Enum.with_index()
      |> Enum.map(fn {call, index} ->
        item = %{"type" => "function_call", "id" => "fc-#{index}", "arguments" => call.args}
        item = if call.id, do: Map.put(item, "call_id", call.id), else: item
        if call.name, do: Map.put(item, "name", call.name), else: item
      end)

    response = %{"model" => "fixture", "output" => items}

    {event, response} =
      if scenario == :length,
        do:
          {"response.incomplete",
           Map.put(response, "incomplete_details", %{"reason" => "max_output_tokens"})},
        else: {"response.completed", response}

    [
      sse(%{"type" => "response.output_text.delta", "delta" => "原生正文"}),
      sse(%{"type" => event, "response" => response})
    ]
  end

  defp assert_execution({:ok, facts}, event, expected) when is_binary(event) do
    assert facts.provider_run.status == :completed
    assert facts.output.status == :ok
    assert facts.result.content == "原生正文"
    assert Map.take(Map.fetch!(facts.result, :termination), Map.keys(expected)) == expected
    assert facts.output.content.termination == facts.result.termination
    assert List.last(facts.events).payload.termination == facts.result.termination
    facts
  end

  defp assert_execution({:error, facts}, nil, expected) do
    assert facts.provider_run.status == :failed
    assert facts.output.status == :error
    assert facts.error.type == :parse

    assert Map.take(Map.fetch!(facts.output.content, :termination), Map.keys(expected)) ==
             expected

    facts
  end

  defp log_termination({:ok, _, %{resp_body: body}}), do: Map.fetch!(body, :termination)
  defp log_termination({:error, _, %{resp_body: body}}), do: Map.fetch!(body, :termination)

  defp execute(decoder, frames) do
    id = Integer.to_string(System.unique_integer([:positive]))

    ctx = %{
      provider_name: :openai,
      model_name: "fixture",
      provider_call_ref: "pcall-termination-" <> id,
      provider_run_id: "prun-termination-" <> id,
      purpose: :conversation,
      owner_refs: %{}
    }

    source = fn _, _, opts, on_data ->
      opts[:on_request_attempt].()
      Enum.each(frames, fn frame -> :cont = on_data.(frame) end)
      {:ok, 200, ""}
    end

    owner = self()
    log = fn _, _, _, result, _ -> send(owner, {:termination_log, result}) end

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
  end

  defp wire_name(:chat), do: "chat_completions"
  defp wire_name(:anthropic), do: "anthropic_messages"
  defp wire_name(:responses), do: "responses"

  defp frames(:chat, event, reason) do
    [sse(%{"choices" => [%{"index" => 0, "delta" => %{"content" => "原生正文"}}]})] ++
      if(is_binary(reason),
        do: [
          sse(%{"choices" => [%{"index" => 0, "delta" => %{}, "finish_reason" => reason}]})
        ],
        else: []
      ) ++
      if(event == "[DONE]", do: ["data: [DONE]\n\n"], else: [])
  end

  defp frames(:anthropic, event, reason) do
    [
      sse(%{"type" => "message_start", "message" => %{"model" => "fixture"}}),
      sse(%{
        "type" => "content_block_delta",
        "delta" => %{"type" => "text_delta", "text" => "原生正文"}
      }),
      sse(%{"type" => "message_delta", "delta" => %{"stop_reason" => reason}})
    ] ++ if(event == "message_stop", do: [sse(%{"type" => "message_stop"})], else: [])
  end

  defp frames(:responses, event, reason) do
    response = %{"model" => "fixture"}

    response =
      if is_binary(reason),
        do: Map.put(response, "incomplete_details", %{"reason" => reason}),
        else: response

    [sse(%{"type" => "response.output_text.delta", "delta" => "原生正文"})] ++
      if(is_binary(event), do: [sse(%{"type" => event, "response" => response})], else: [])
  end

  defp sse(payload), do: "data: #{Jason.encode!(payload)}\n\n"
end

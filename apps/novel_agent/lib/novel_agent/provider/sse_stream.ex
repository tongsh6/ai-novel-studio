defmodule NovelAgent.Provider.SSEStream do
  @moduledoc """
  Provider 无关的 SSE 流式执行骨架（B71 R2）。

  三个 wire（Chat Completions / Anthropic Messages / Responses API）共用同一套
  传输生命周期（VS-00L §6.4/§19.1）：

  - 取消：调用方取消时立即 halt，并以 `materialize_cancelled` 结束，不伪造成功；
  - 最长 wire 静默窗口：`receive_timeout` 只约束"多久没有 wire 数据"，有数据就续命；
  - 总时长兜底：只有部署侧显式配置 deadline 才启用（默认关闭，见 `TimeoutPolicy`）；
  - SSE 帧分割、data payload 提取、JSON 解码失败标记；
  - 文本增量事件（ProviderEvent chunk）与作者叙事增量；
  - 终止物化：成功 / 解析失败 / provider 显式错误 / 空内容 / 退化内容 / 超时 /
    连接错误，统一错误分类与诊断字段。

  每个 wire 只提供 `decoder` 模块：解析自己的事件帧（文本增量、工具参数增量、
  usage、provider 错误），并在 `finalize/1` 给出与该 provider 非流式响应一致的
  content/tool_calls。本模块不解释 provider 私有字段，也不把工具参数增量作为
  作者可见事件——工具参数在流结束前只作内部增量事实，结束后归一成
  canonical `Result.tool_calls`（保留 call_id 与 raw_arguments）。
  """

  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.AuthorProseStream
  alias NovelAgent.Provider.HTTP
  alias NovelAgent.Provider.RequestCapacity
  alias NovelAgent.Provider.SSEStream.Result
  alias NovelAgent.Provider.TimeoutPolicy

  @type eventsource_fn ::
          (String.t(), map(), keyword(), (binary() -> term()) -> HTTP.event_stream_result())

  @doc "decoder 初始化：只持有该 wire 的流式累积状态。"
  @callback init(state :: term()) :: term()

  @doc """
  解码一条已封闭的 SSE data 帧：JSON map，或精确 `[DONE]` 帧的 `:done` 信号。
  返回 `{decoder_state, %{text: binary, activity?: boolean}}`：
  - `text` 是本次需要进入 ProviderEvent chunk 的正文增量（可为空）；
  - `activity?` 标记本帧是真实生成活动（文本或工具参数增量），用于 TTFT 诊断；
  - 工具参数增量由 decoder 自行累积，不进入 `text`。
  """
  @callback decode(decoder_state :: term(), decoded :: map() | :done) ::
              {term(), %{text: binary(), activity?: boolean()}}

  @doc """
  归一最终结果，与非流式解析保持同一事实边界：

  - `content`：作者可见正文（来自 provider done 事实或同一文本增量）；
  - `tool_calls`：canonical 工具调用（call_id 为 canonical id，raw_arguments 保原字节）；
  - `usage` / `model`：原始 usage map 与模型名，供 `usage/3` 统一换算；
  - `termination`：实际 wire、原生终止事件、reason 与内容完成资格；未知不冒充 complete，不等同于业务成功。
  - `native_group_error`：可选的原生工具调用组身份冲突结构事实；不可交付为执行结果。
  - `error`：provider 显式错误事实（nil 表示无）；由本模块转换为统一错误。
  """
  @callback finalize(decoder_state :: term()) :: %{
              optional(:native_group_error) => map() | nil,
              content: binary(),
              tool_calls: list(),
              usage: map() | nil,
              model: binary() | nil,
              termination: map(),
              error: nil | %{type: atom(), message: binary()}
            }

  @doc false
  def mark_native_group_error(state, reason) do
    error = %{failure_kind: "invalid_native_tool_group", native_identity_violation: reason}
    Map.put(state, :native_group_error, Map.get(state, :native_group_error) || error)
  end

  @doc "把 provider usage 原始事实换算为 Usage；未观察字段为 nil，明确 0 保留。"
  @callback usage(usage :: map() | nil, model :: binary() | nil, duration_ms :: integer()) ::
              Usage.t()

  @doc false
  @spec execute(map(), module()) :: AdapterExecution.execution_result()
  def execute(%{ctx: ctx} = opts, decoder) do
    with :ok <- AdapterExecution.check_cancelled(ctx),
         ctx = RequestCapacity.attach(opts),
         :ok <- AdapterExecution.check_cancelled(ctx) do
      dispatch = fn final -> dispatch_prepared(opts, decoder, final) end

      if Map.get(ctx, :prepare_only, false),
        do: {:prepared, Map.delete(ctx, :prepare_only), dispatch},
        else: finish_preflight(AdapterExecution.preflight(ctx), dispatch)
    end
  end

  defp finish_preflight({:ok, ctx}, dispatch), do: dispatch.(ctx)

  defp finish_preflight({:reprepare, ctx, candidate, select}, dispatch),
    do: {:reprepare, ctx, candidate, select, dispatch}

  defp finish_preflight(error, _dispatch), do: error

  defp dispatch_prepared(%{state: state} = opts, decoder, ctx) do
    with :ok <- AdapterExecution.check_cancelled(ctx),
         :ok <- RequestCapacity.check(ctx),
         {:ok, ctx} <- AdapterExecution.admit(ctx),
         :ok <- AdapterExecution.check_cancelled(ctx) do
      execute_uncancelled(%{opts | ctx: ctx}, decoder, state)
    end
  end

  defp execute_uncancelled(opts, decoder, state) do
    %{ctx: ctx, body: body, url: url, request_opts: request_opts} = opts

    request_opts =
      Keyword.put(request_opts, :cancellation_token, Map.get(ctx, :cancellation_token))

    started = System.monotonic_time(:millisecond)
    initial_events = AdapterExecution.prepared_events(ctx)
    AdapterExecution.emit_events(ctx, initial_events, :running)

    deadline_ms = TimeoutPolicy.deadline_timeout(ctx)
    response_ms = TimeoutPolicy.response_timeout(ctx, Map.get(state, :timeout) || 300_000)

    {:ok, acc} =
      Agent.start_link(fn ->
        %{
          buffer: "",
          request_attempted?: false,
          events: [],
          next_sequence: length(initial_events) + 1,
          chunk_index: 0,
          wire_chunks: 0,
          accumulated_content_length: 0,
          tool_arguments_length: 0,
          emitted_tool_arguments_length: 0,
          author_narrative_open?: true,
          started: started,
          ttft_ms: nil,
          parse_error?: false,
          deadline_exceeded?: false,
          decoder: decoder,
          decoder_state: decoder.init(state),
          content_stream: AuthorProseStream.new()
        }
      end)

    on_data = &handle_wire_chunk(ctx, acc, started, deadline_ms, &1)

    request_opts =
      Keyword.put(request_opts, :on_request_attempt, fn -> record_attempt(ctx, acc) end)

    {request_result, final_acc} =
      try do
        result =
          state
          |> eventsource_fn()
          |> invoke_eventsource(url, body, request_opts, on_data)

        if continue_or_halt(ctx, acc, started, deadline_ms) == :cont do
          update_and_emit(ctx, acc, &flush_buffer(ctx, &1))
        end

        continue_or_halt(ctx, acc, started, deadline_ms)
        {result, Agent.get(acc, & &1)}
      after
        if Process.alive?(acc), do: Agent.stop(acc)
      end

    duration = System.monotonic_time(:millisecond) - started

    Result.materialize(%{
      opts: opts,
      decoder: decoder,
      initial_events: initial_events,
      acc: final_acc,
      request_result: request_result,
      started: started,
      duration: duration,
      response_ms: response_ms,
      deadline_ms: deadline_ms,
      cancelled?: AdapterExecution.cancelled?(ctx)
    })
  end

  defp eventsource_fn(state) do
    Map.get(state, :eventsource_fn) || (&HTTP.post_event_stream/4)
  end

  defp invoke_eventsource(eventsource, url, body, request_opts, on_data) do
    eventsource.(url, body, request_opts, on_data)
  rescue
    exception ->
      {:error, :provider_internal, 0, Exception.message(exception)}
  catch
    kind, reason ->
      {:error, :provider_internal, 0, "#{kind}: #{inspect(reason)}"}
  end

  defp handle_wire_chunk(ctx, acc, started, deadline_ms, chunk) do
    record_attempt(ctx, acc)

    cond do
      AdapterExecution.cancelled?(ctx) ->
        :halt

      deadline_exceeded?(started, deadline_ms) ->
        Agent.update(acc, &Map.put(&1, :deadline_exceeded?, true))
        :halt

      true ->
        update_and_emit(ctx, acc, &consume_wire_chunk(ctx, &1, chunk))
        continue_or_halt(ctx, acc, started, deadline_ms)
    end
  end

  defp record_attempt(ctx, acc) do
    update_and_emit(ctx, acc, fn current ->
      if current.request_attempted? do
        current
      else
        event = AdapterExecution.request_dispatched_event(ctx, current.next_sequence)

        %{
          current
          | request_attempted?: true,
            next_sequence: current.next_sequence + 1,
            events: [event | current.events]
        }
      end
    end)
  end

  # The accumulator owns ordered facts, not external consumer latency. HTTP keeps
  # synchronous backpressure: publish this batch before accepting another chunk.
  defp update_and_emit(ctx, acc, update) do
    events =
      Agent.get_and_update(acc, fn current ->
        next = update.(current)
        count = next.next_sequence - current.next_sequence
        {next.events |> Enum.take(count) |> Enum.reverse(), next}
      end)

    AdapterExecution.emit_events(ctx, events, :running)
  end

  defp continue_or_halt(ctx, acc, started, deadline_ms) do
    cond do
      AdapterExecution.cancelled?(ctx) ->
        :halt

      deadline_exceeded?(started, deadline_ms) ->
        Agent.update(acc, &Map.put(&1, :deadline_exceeded?, true))
        :halt

      true ->
        :cont
    end
  end

  # 总时长兜底默认关闭（nil）；只有部署侧显式配置 deadline 才杀。
  defp deadline_exceeded?(_started, nil), do: false

  defp deadline_exceeded?(started, deadline_ms)
       when is_integer(deadline_ms) and deadline_ms > 0,
       do: System.monotonic_time(:millisecond) - started > deadline_ms

  defp deadline_exceeded?(_started, _deadline_ms), do: false

  defp consume_wire_chunk(ctx, acc, chunk) when is_binary(chunk) do
    raw = acc.buffer <> chunk

    # 暂留片尾 CR，下一片才能判断它是否与 LF 构成同一个换行。
    buffer =
      if String.ends_with?(raw, "\r") do
        normalize_newlines(binary_part(raw, 0, byte_size(raw) - 1)) <> "\r"
      else
        normalize_newlines(raw)
      end

    consume_buffer(ctx, Map.update!(acc, :wire_chunks, &(&1 + 1)), buffer)
  end

  defp consume_wire_chunk(ctx, acc, chunk), do: consume_wire_chunk(ctx, acc, to_string(chunk))

  defp consume_buffer(ctx, acc, buffer) do
    {frames, rest} = split_complete_frames(buffer)

    Enum.reduce(frames, %{acc | buffer: rest}, fn frame, current ->
      consume_frame(ctx, current, frame)
    end)
  end

  # EOF 可以确认末尾 CR 的换行身份，但不能凭空补 SSE 空行。
  defp flush_buffer(ctx, acc) do
    acc = consume_buffer(ctx, acc, normalize_newlines(acc.buffer))

    # SSE 规则丢弃未封闭尾部（包括心跳注释）；各 wire 自己裁决终结是否已确认。
    %{acc | buffer: ""}
  end

  defp split_complete_frames(buffer) do
    parts = String.split(buffer, "\n\n")

    if String.ends_with?(buffer, "\n\n") do
      {Enum.reject(parts, &(&1 == "")), ""}
    else
      rest = List.last(parts) || ""

      frames =
        parts
        |> Enum.drop(-1)
        |> Enum.reject(&(&1 == ""))

      {frames, rest}
    end
  end

  defp consume_frame(ctx, acc, frame) do
    case data_payload(frame) do
      "" ->
        acc

      "[DONE]" ->
        consume_decoded(ctx, acc, :done)

      payload ->
        case Jason.decode(payload) do
          {:ok, decoded} when is_map(decoded) ->
            consume_decoded(ctx, acc, decoded)

          _other ->
            %{acc | parse_error?: true}
        end
    end
  end

  defp consume_decoded(ctx, acc, decoded) do
    {decoder_state, update} = acc.decoder.decode(acc.decoder_state, decoded)

    acc =
      acc
      |> Map.put(:decoder_state, decoder_state)
      |> mark_ttft(update)
      |> append_tool_argument_delta(ctx, Map.get(update, :tool_arguments_delta, ""))

    append_delta(acc, ctx, Map.get(update, :text, ""))
  end

  defp normalize_newlines(value) do
    value
    |> String.replace("\r\n", "\n")
    |> String.replace("\r", "\n")
  end

  defp data_payload(frame) do
    frame
    |> normalize_newlines()
    |> String.split("\n")
    |> Enum.flat_map(fn line ->
      trimmed = String.trim_leading(line)

      if String.starts_with?(trimmed, "data:") do
        [
          trimmed
          |> String.replace_prefix("data:", "")
          |> String.trim_leading()
        ]
      else
        []
      end
    end)
    |> Enum.join("\n")
    |> String.trim()
  end

  defp mark_ttft(acc, %{activity?: true}) do
    %{acc | ttft_ms: acc.ttft_ms || System.monotonic_time(:millisecond) - acc.started}
  end

  defp mark_ttft(acc, _update), do: acc

  @tool_argument_progress_stride 512

  # 主会话中参数可以是内部稿、交付稿或替换片段。用途在收齐参数前未知，
  # 这里只报长度，稿件由提交后的交付事件展示。公开叙述仍走 append_delta。
  defp append_tool_argument_delta(acc, _ctx, ""), do: acc

  defp append_tool_argument_delta(acc, %{purpose: purpose} = ctx, delta)
       when purpose in [:conversation, "conversation"] and is_binary(delta),
       do: append_redacted_tool_progress(acc, ctx, String.length(delta))

  defp append_tool_argument_delta(acc, ctx, delta) when is_binary(delta) do
    if Map.get(ctx, :content_visibility) == :author do
      {next_stream, content_delta} = AuthorProseStream.feed(acc.content_stream, delta)

      if content_delta == "" do
        %{acc | content_stream: next_stream}
      else
        content_length = String.length(content_delta)
        accumulated = acc.accumulated_content_length + content_length
        chunk_index = acc.chunk_index + 1

        event =
          AdapterExecution.chunk_event!(ctx, acc.next_sequence,
            chunk_index: chunk_index,
            content_length: content_length,
            accumulated_content_length: accumulated,
            author_content_delta: content_delta
          )

        %{
          acc
          | events: [event | acc.events],
            next_sequence: acc.next_sequence + 1,
            chunk_index: chunk_index,
            accumulated_content_length: accumulated,
            content_stream: next_stream,
            ttft_ms: acc.ttft_ms || System.monotonic_time(:millisecond) - acc.started
        }
      end
    else
      append_redacted_tool_progress(acc, ctx, String.length(delta))
    end
  end

  defp append_redacted_tool_progress(acc, _ctx, 0), do: acc

  defp append_redacted_tool_progress(acc, ctx, delta_length) do
    total = acc.tool_arguments_length + delta_length
    advanced = total - acc.emitted_tool_arguments_length

    if acc.emitted_tool_arguments_length == 0 or advanced >= @tool_argument_progress_stride do
      chunk_index = acc.chunk_index + 1

      event =
        AdapterExecution.chunk_event!(ctx, acc.next_sequence,
          output_type: :tool_calls,
          visibility: :developer,
          chunk_index: chunk_index,
          content_length: advanced,
          accumulated_content_length: total
        )

      %{
        acc
        | events: [event | acc.events],
          next_sequence: acc.next_sequence + 1,
          chunk_index: chunk_index,
          tool_arguments_length: total,
          emitted_tool_arguments_length: total,
          ttft_ms: acc.ttft_ms || System.monotonic_time(:millisecond) - acc.started
      }
    else
      %{acc | tool_arguments_length: total}
    end
  end

  defp append_delta(acc, _ctx, ""), do: acc

  defp append_delta(acc, ctx, content) when is_binary(content) do
    content_length = String.length(content)
    accumulated = acc.accumulated_content_length + content_length
    chunk_index = acc.chunk_index + 1

    {author_delta, author_open?} =
      AdapterExecution.author_reasoning_delta(ctx, content, acc.author_narrative_open?)

    {next_content_stream, content_delta} =
      maybe_author_content_delta(ctx, acc.content_stream, content)

    event =
      AdapterExecution.chunk_event!(ctx, acc.next_sequence,
        chunk_index: chunk_index,
        content_length: content_length,
        accumulated_content_length: accumulated,
        author_narrative_delta: author_delta,
        author_content_delta: content_delta
      )

    %{
      acc
      | events: [event | acc.events],
        next_sequence: acc.next_sequence + 1,
        chunk_index: chunk_index,
        accumulated_content_length: accumulated,
        author_narrative_open?: author_open?,
        content_stream: next_content_stream,
        ttft_ms: acc.ttft_ms || System.monotonic_time(:millisecond) - acc.started
    }
  end

  # 写作类 Provider 的正文在 JSON 流的 body 字段里：把 decoder 的正文增量喂给
  # AuthorProseStream，只把提取后的正文文本作为作者可见 content delta。与
  # AdapterExecution.text_chunk_events/3（final-only 路径）同一提取事实，
  # 避免流式/非流式两条预览语义分叉。非 author 用途不提取、不携带该字段。
  defp maybe_author_content_delta(%{content_visibility: :author}, content_stream, content) do
    AuthorProseStream.feed(content_stream, content)
  end

  defp maybe_author_content_delta(_ctx, content_stream, _content), do: {content_stream, ""}
end

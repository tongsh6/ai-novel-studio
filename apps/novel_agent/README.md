# NovelAgent

主创作 Agent 与后台整理通过 `Execution.execute/2` 提交已选定的 RequestIR。Gateway 合并应用和运行时配置，按实际路由调用适配器的 `execute/5`。工具定义使用 `input_schema`，协议投影负责转换字段名。

## 模型调用与配置

- [execution.ex](lib/novel_agent/provider/execution.ex) 执行已选定的请求，返回实际请求和执行记录。
- [gateway.ex](lib/novel_agent/provider/gateway.ex)：provider registry、descriptor（label/endpoint/api_key/thinking/streaming）、按实际 route 单次解析配置并派生能力事实、执行边界。
- [provider.ex](lib/novel_agent/provider.ex) 定义适配器接口。
- [openai_compatible.ex](lib/novel_agent/provider/openai_compatible.ex)：OpenAI 兼容共享基类（Chat wire 投影、tools、流式、usage、reasoning_effort/thinking 策略）。
- [anthropic.ex](lib/novel_agent/provider/anthropic.ex) / [anthropic_stream.ex](lib/novel_agent/provider/anthropic_stream.ex)：Anthropic Messages wire。
- [responses_wire.ex](lib/novel_agent/provider/responses_wire.ex) / [responses_stream.ex](lib/novel_agent/provider/responses_stream.ex)：Responses API wire。
- [lm_studio.ex](lib/novel_agent/provider/lm_studio.ex)：LM Studio 本机 provider。
- [strata.ex](lib/novel_agent/provider/strata.ex)：Strata App 统一推理后台（固定 `127.0.0.1:47831/v1`，模型由 App 管理）。
- [splash.ex](lib/novel_agent/provider/splash.ex)：Splash App / `splash serve` 本机 OpenAI 兼容服务（默认 `127.0.0.1:8000/v1`，端点可配置，模型由 Splash 管理，可选 Bearer Key）。
- [deep_seek.ex](lib/novel_agent/provider/deep_seek.ex)、[openai.ex](lib/novel_agent/provider/openai.ex)、[openai_subscription.ex](lib/novel_agent/provider/openai_subscription.ex)、[minimax.ex](lib/novel_agent/provider/minimax.ex)、[minimax_cn.ex](lib/novel_agent/provider/minimax_cn.ex)、[zhipu.ex](lib/novel_agent/provider/zhipu.ex)、[kimi.ex](lib/novel_agent/provider/kimi.ex)、[gemini.ex](lib/novel_agent/provider/gemini.ex)：云端 vendor adapter。
- [adapter_execution.ex](lib/novel_agent/provider/adapter_execution.ex) 记录 ProviderRun、ProviderEvent 和 ProviderOutput。
- [timeout_policy.ex](lib/novel_agent/provider/timeout_policy.ex) 解析连接、静默和可选总时限。配置见[模型调用时限](../../docs/design/foundation/08-provider-abstraction.md#253-配置优先级)。
- [request_capacity.ex](lib/novel_agent/provider/request_capacity.ex) 负责请求容量探测和超限拒绝。
- [sse_stream.ex](lib/novel_agent/provider/sse_stream.ex)：三 wire 共用 SSE 生命周期（见下节）。
- [author_prose_stream.ex](lib/novel_agent/provider/author_prose_stream.ex)：写作工具参数写正文增量 → 作者可见 `author_content_delta`。
- [runtime_config.ex](lib/novel_agent/provider/runtime_config.ex)：当前 provider 选择与运行时配置持有。

## B71 R2 统一流式生命周期（VS-00L §19.3，2026-11-07）

- [sse_stream.ex](lib/novel_agent/provider/sse_stream.ex)：三 wire 共用的 SSE 传输生命周期（取消/静默窗口/总时长/帧分割/文本增量事件/终止分流）。
- [sse_stream/chat_decoder.ex](lib/novel_agent/provider/sse_stream/chat_decoder.ex)：Chat Completions delta——正文、tool_calls 分片、供应商私有 reasoning 增量。
- [sse_stream/anthropic_decoder.ex](lib/novel_agent/provider/sse_stream/anthropic_decoder.ex)：Anthropic Messages——text_delta、tool_use input_json 分片、usage、provider error。
- [sse_stream/responses_decoder.ex](lib/novel_agent/provider/sse_stream/responses_decoder.ex)：Responses SSE——output_text delta、function_call_arguments delta/done、output_item、completed/incomplete/failed。
- [sse_stream/result.ex](lib/novel_agent/provider/sse_stream/result.ex)：流终止物化与错误分类/超时诊断/日志（不伪造成功）。
- [responses_wire.ex](lib/novel_agent/provider/responses_wire.ex) 解析 Responses 输出，区分 `call_id` 与输出项 ID。
- [responses_stream.ex](lib/novel_agent/provider/responses_stream.ex)：Responses SSE 入口。
- [responses_stream_test.exs](test/novel_agent/provider/responses_stream_test.exs)：B71 R2——failed/截断 fail-closed/incomplete/工具增量归一/取消/chunk 事件。
- [stream_tool_calls_test.exs](test/novel_agent/provider/stream_tool_calls_test.exs) 验证流式工具参数和调用身份。
- [http_test.exs](test/novel_agent/provider/http_test.exs) 验证本地 HTTP 流取消及原请求审计。

## 路由与执行测试

- [gateway_test.exs](test/novel_agent/provider/gateway_test.exs) 验证用途路由、实际请求体和容量判定。
- [execution_test.exs](test/novel_agent/provider/execution_test.exs) 验证执行准入、取消和事件。
- [lm_studio_test.exs](test/novel_agent/provider/lm_studio_test.exs) 验证静默窗口、总时限和分组隔离。
- [provider/README.md](test/support/provider/README.md)：test-support provider 目录索引。Stub 已由 `lib/novel_agent/provider/` 移入 `test/support/provider/stub.ex`，生产 registry 不再注册，仅测试环境经 `config/test.exs` 的 `:extra_providers` 注入。
- [test/support/README.md](test/support/README.md)：test-support 目录索引。

# Request IR 纯契约索引

本目录只承载已供应 canonical 请求的结构、校验、选择和投影，不执行 Provider 或作品读取。总入口：[NovelCommon](../../../README.md)；契约：[VS-00M](../../../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md)。

- [transcript.ex](transcript.ex) 核对完整历史，并在本轮请求发出前选定实际可见的消息和引用。请求结构本身不反向调用校验、压缩或投影。
- [content.ex](content.ex) 负责三种协议共用的消息内容、来源和整理文本。压缩和范围核查可以读取这些内容，无需选择模型供应商。
- [observation.ex](observation.ex)：原生观察块、状态与材料资格、Compaction 后实际可见材料；关联引用不生成材料。旧计划聚合协议已退役，Base 仅由当前实际主动供给取得资格。
- [scope.ex](scope.ex)：Scope 纯结构、事实来源和版本绑定，追加当前范围。
- [system_envelope.ex](system_envelope.ex)：产品身份与本次明确指令的唯一 system 信封，canonical 历史不承载 system 权限。
- [tools.ex](tools.ex)：目录和当前工具选择的唯一查询视图。
- [tool_calls.ex](tool_calls.ex)：真实 adapter 调用的一次 canonical 构造、完整源历史身份占用、实际工具版本及原始参数保真；同一块由 Application 执行并持久化。
- [compaction.ex](compaction.ex)：精确覆盖、压缩准入和消息可见视图。
- [message_coverage.ex](message_coverage.ex)：run/message 坐标、当前回合保护和来源核验。
- [projection.ex](projection.ex) 按实际目标协议分发已选请求。各协议直接读取消息内容、系统信封和工具定义。
- [projection/chat_completions.ex](projection/chat_completions.ex)：Chat Completions 请求投影。
- [projection/responses_api.ex](projection/responses_api.ex)：Responses 请求投影。
- [projection/anthropic_messages.ex](projection/anthropic_messages.ex)：Anthropic Messages 请求投影。

现役验证通过 RequestIR.Transcript.validate/select_supply 与实际三 wire 入口：`request_ir_test.exs`、`request_ir/compaction_test.exs` 和 `request_ir_projection_test.exs`（均位于 apps/novel_common/test/novel_common）。当前 canonical 只接收实际 observation、已提交作用域和其他现役消息；旧拒收回执及其写入、读取、独立校验已退役，不再维护历史兼容。投影派生的应用提示仅在本次请求工作集使用。

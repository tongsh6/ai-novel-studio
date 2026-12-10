# Request IR 纯契约索引

本目录只承载已供应 canonical 请求的结构、校验、选择和投影，不执行 Provider 或作品读取。总入口：[NovelCommon](../../../README.md)；契约：[VS-00M](../../../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md)。

- [observation.ex](observation.ex)：原生观察块、状态与材料资格、Compaction 后实际可见材料；关联引用不生成材料。旧计划聚合协议已退役，Base 仅由当前实际主动供给取得资格。
- [scope.ex](scope.ex)：Scope 纯结构、事实来源和版本绑定，追加当前范围。
- [system_envelope.ex](system_envelope.ex)：产品身份与角色规则的稳定 system 信封。
- [operation.ex](operation.ex)：计划、使命、创作、评审共用的阶段请求构造。
- [tools.ex](tools.ex)：目录和当前工具选择的唯一查询视图。
- [tool_calls.ex](tool_calls.ex)：真实 adapter 调用的一次 canonical 构造、完整源历史身份占用、实际工具版本及原始参数保真；同一块由 Application 执行并持久化。
- [compaction.ex](compaction.ex)：精确覆盖、压缩准入和消息可见视图。
- [message_coverage.ex](message_coverage.ex)：run/message 坐标、当前回合保护和来源核验。
- [discussion_summary.ex](discussion_summary.ex)：真实摘要响应格式、精确引用和义务投影。
- [projection.ex](projection.ex)：三种 Provider wire 的共同投影入口及文本语义。
- [projection/chat_completions.ex](projection/chat_completions.ex)：Chat Completions 请求投影。
- [projection/responses_api.ex](projection/responses_api.ex)：Responses 请求投影。
- [projection/anthropic_messages.ex](projection/anthropic_messages.ex)：Anthropic Messages 请求投影。

现役验证通过 RequestIR.validate/select_supply 与实际三 wire 入口：`request_ir_test.exs`、`request_ir/compaction_test.exs`、`request_ir/response_validation_test.exs` 和 `request_ir_projection_test.exs`（均位于 apps/novel_common/test/novel_common）。历史拒收数据仍可读；退役独立写入与二次请求选择接口，不再为旧入口保留专属测试。

# apps/novel_agent/test/support/provider/

仅保留默认 `:stub` 测试 Provider 及其直接依赖（`SliceVerify` 假 LLM 引擎整族已退役）：

- [stub.ex](stub.ex)：测试环境默认 `:stub` Provider。
- [pending_dialogue_input.ex](pending_dialogue_input.ex)：`Stub` 消费的输入辅助。
- [wire_tool_facts.ex](wire_tool_facts.ex)：工具 wire 事实解析辅助。

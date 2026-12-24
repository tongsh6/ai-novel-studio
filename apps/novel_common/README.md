# NovelCommon

跨 app 共享的**纯契约 / 纯规则 / 纯函数**层。定位来自 B27 CP3 冻结边界（`docs/project-ledger.md`
2026-10-24：「application 组装事实 → novel_common 纯契约/规则 → agent/application 渲染角色」）
与 [VS-00L 授权运行契约](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)
§4/§19。

## 边界

允许：

- 纯 struct、纯函数、数据边界校验、JSON 值边界；
- 契约规则文本/版本（如 `AuthoringSemantics`）、作者可见展示名与文本形状；
- provider-neutral 的 Request IR 契约族（`NovelCommon.RequestIR`，含三类 Provider
  wire 投影与传输能力事实派生）与产品身份事实（`NovelCommon.SystemIdentity`）；
- 日志/可观测性协议（`LogContext`、`LogEmit`、`LLMLog`）等无状态基础设施契约。

禁止：

- GenServer / Supervisor / Registry / 任何进程或运行时状态；
- Ecto / Repo / Phoenix / 文件或网络 I/O；
- alias 其它生产 app 的模块（`NovelAgent.*`、`NovelApplication.*`、`NovelDomain.*`、
  `NovelPersistence.*`、`NovelWeb.*`）；本 app 只依赖
  `novel_foundation` 与 Jason 等三方库。`scripts/arch_check.exs` 对此有机器门禁；
- 测试替身、执行函数、实际 provider 路由选择与传输发送（这些属于 `novel_agent` 执行边界）。

新增契约/规则前先回答：真实消费者是谁、消费哪个设计文档/契约、被哪个门禁或回归保护。
只为未来预留的抽象不进入本层（AGENTS.md YAGNI/KISS）。

## 依赖方向

```text
novel_common → novel_foundation
novel_agent / novel_application / novel_persistence / novel_web → novel_common
```

`novel_common` 不得反向依赖任何其他 umbrella app。

## lib 索引

### 契约规则

- [Request IR 子契约索引](lib/novel_common/request_ir/README.md)：结构、Scope、观察、压缩与三 wire 投影的职责和真实消费者；R05 的 Observation owner 集中可见读叶，不另建材料实体。

- [request_ir.ex](lib/novel_common/request_ir.ex) 定义请求结构、执行身份、消息构造与 JSON 值边界。
- [transcript.ex](lib/novel_common/request_ir/transcript.ex) 核对规范历史和执行引用，选出本次可见范围，发送前验证工具交换已闭合。见 VS-00L §3–§5、§19.1。
- [request_ir/tools.ex](lib/novel_common/request_ir/tools.ex)：工具目录视图与本次选择查询
  （`tool_specs/1`、`tool_choice/1`、`tool_call_prompt?/1`）。投影与
  执行边界共用同一视图。
- [projection.ex](lib/novel_common/request_ir/projection.ex) 按实际适配器的协议分发请求。[content.ex](lib/novel_common/request_ir/content.ex) 提供三种协议共用的消息、来源和整理文本。见 VS-00L §6。
- [request_ir/projection/](lib/novel_common/request_ir/projection)：三类 wire 投影
  ——`chat_completions`、`anthropic_messages`、`responses_api`（纯函数；不发起传输）。
- [capability_profile.ex](lib/novel_common/capability_profile.ex)：Provider 传输能力事实的
  唯一派生边界（adapter 可证声明 → 按实际 route 派生能力、缺失判定、finite_mode 覆盖
  校验与作者安全拒绝文案）。VS-00L §6.4/§16.15。
- [request_ir/system_envelope.ex](lib/novel_common/request_ir/system_envelope.ex)：canonical
  唯一 system 事实边界（当前产品身份 + 调用方显式任务指令；不从历史或旧角色推导指令）与稳定前缀
  `system_text/1`。VS-00L §3.2/§19.1。
- [request_ir/compaction.ex](lib/novel_common/request_ir/compaction.ex)：显式压缩视图派生
  （闭合工具组与精确消息覆盖共用唯一入口；原始消息永不删除）。VS-00L §16.2/§16.2.1。
- [request_ir/message_coverage.ex](lib/novel_common/request_ir/message_coverage.ex)：既有 run/message 坐标的纯来源核验、Scope 与作者回合保护、精确选择规则，不读库。
- [request_ir/compaction_test.exs](test/novel_common/request_ir/compaction_test.exs)：实际覆盖与来源、当前回合/外运行保护、作者和模型原文及三类 wire 投影，不用被测投影反推预期。
- [system_identity.ex](lib/novel_common/system_identity.ex)：VS-00H 系统身份消息唯一代码真源
  （文本 / `version` / `content_hash` / `identity_ref`）；文本变更必须递增 `@version`。

### 作者可见面

- [author_visible/display.ex](lib/novel_common/author_visible/display.ex)：作者可见展示名唯一
  查询入口（读者：Web/Application 的作者面投影）。
- [display_names.ex](lib/novel_common/author_visible/display_names.ex) 保存展示名，调用方通过 `Display` 查询。
- [author_visible/text.ex](lib/novel_common/author_visible/text.ex)：作者可见文本唯一数据形状
  （禁止原样返回内部 code）。

### 请求与执行契约

- [capability_profile.ex](lib/novel_common/capability_profile.ex) 从实际路由获取能力声明，核对缺失能力与允许的有限模式。
- [contracts/](lib/novel_common/contracts) 定义 Agent 事件、Provider 运行与输出、工具参数校验。

### 可观测性协议

日志/可观测性运行时（`LogContext`/`LogEmit`/`LLMLog`/`LogFileDate`）已按
[ADR-0034](../../docs/design/adr/ADR-0034-observability-runtime-app-v3.md) 迁往
`novel_telemetry`：本层不再包含日志运行时、文件 I/O 或异步写出；见
[novel_telemetry/README.md](../novel_telemetry/README.md)。
- [novel_common.ex](lib/novel_common.ex)：本 app 模块入口与定位说明。

## test 索引

- [request_ir_test.exs](test/novel_common/request_ir_test.exs)：IR v1 数据边界（消息顺序/
  provenance、call_id 绑定时序、禁止工具、实际 Base 绑定、system 身份引用）。
- [request_ir_projection_test.exs](test/novel_common/request_ir_projection_test.exs) 覆盖工具选择与三种协议的原生投影。
- [compaction_test.exs](test/novel_common/request_ir/compaction_test.exs) 覆盖历史压缩与实际可见范围。

## 相关设计/契约

- [ADR-0033](../../docs/design/adr/ADR-0033-authoring-run-transcript-request-ir-v3.md)：
  AgentRun 事实源与 Request IR 目标（wire 投影/能力事实仍归 `novel_agent` 执行边界）。
- [VS-00L](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)：
  Request IR v1 契约、投影矩阵、压缩与初始快照职责。
- [VS-00H](../../docs/design/contracts/VS-00H-system-identity-message-contract-pack.md)：系统身份
  消息契约。
- [ADR-0018](../../docs/design/adr/ADR-0018-business-log-schema-v3.md)：业务日志 schema。
- [ADR-0011](../../docs/design/adr/ADR-0011-toolbox-registry-v3.md) /
  [ADR-0012](../../docs/design/adr/ADR-0012-tool-request-result-v3.md)：能力目录与工具契约。
- [B27 专业调用语义](../../tasks/slices/B27-systematic-prompt-and-intent-integration.md)。

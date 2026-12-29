# B83：`stream_options.include_usage` vendor 接受度矩阵

- 状态：**todo（2026-11-13 作者选 A：Splash 作为本地 vendor 补测 include_usage；OpenAI/Anthropic 官方凭证仍缺，未测项登记为未验证）**
- 来源：
  - 作者 2026-11-08 同意：B71 后续候选「`stream_options.include_usage` vendor 接受度矩阵」需独立任务文档、新冻结预注册/窗口后执行（见 [B71](B71-provider-message-fidelity.md) 后续节与 [NEXT](../NEXT.md)）。
  - B71 审核轮实现：Chat 流式请求声明 `stream_options.include_usage`（OpenAI 官方语义，usage 回收）。
- 已有事实（只读保留）：
  - Strata（本地，`qwen3.8-flash-next@iq4_nl`）：接受 `stream_options.include_usage` 并返回 usage chunk、`[DONE]`（2026-11-08 探测，`q4_0` 变体曾 engine SIGSEGV 属环境问题）。
  - LM Studio：接受 `stream_options.include_usage`（已探测；见 B71 vendor 矩阵记录）。
  - Splash（本地，`local/Q4-PLE4`）：2026-11-12 冒烟接受 `stream_options.include_usage` 并返回 usage（含 `cached_tokens`）；正式矩阵证据待补。
  - OpenAI/Anthropic 官方：无凭证，未测；不得代签。
- 范围：逐 vendor 记录能力（接受/忽略/拒绝）、usage 回收形态、流式终止、错误语义；形成可复跑矩阵；与 `CapabilityProfile` 的能力事实派生边界保持一致（不为矩阵在 prompt/产品里加 vendor 专属分支）。
- 非目标：不引入 vendor 专属产品分支、不伪造凭证、不用矩阵结论修改真实能力声明（能力仍由 adapter 声明派生）。
- 验收：矩阵证据（请求/响应/usage 片段）+ 复跑说明；未测项明确登记为未验证；矩阵结论进入 00f/能力事实文档的对应缺口。
- 阻塞条件：OpenAI/Anthropic 官方凭证、其它本地 vendor 窗口；解除后按预注册执行。
- 恢复入口：本任务；证据在 `artifacts/model-contracts/`。

### 2026-11-13 作者选 A：Splash 本地 vendor 补测

- **决策**：作者选择 A——把 Splash（`local/Q4-PLE4`）作为待测本地 vendor 补 `stream_options.include_usage` 证据；OpenAI/Anthropic 官方凭证仍缺，未测项登记为未验证。
- **已有初步证据**：2026-11-12 冒烟请求 `include_usage` 返回 usage（含 `cached_tokens`），但非正式矩阵批次。
- **边界**：不引入 vendor 专属产品分支；矩阵结论不改真实能力声明；失败/未测如实登记。
- **下一步**：冻结 Splash 的 include_usage 预注册，再跑正式探测批次。

## 供应商用量的核对

**四层落实与验收**　对照真实流式响应中提供用量、缺少用量及不同终止信号的情况。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 用量记录属于应用观测，主创不估填缺失计量。 | 没有用量仍依据业务事实回答，不能从计量推出交稿或采用。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 核 Gateway 按当前供应商发送的选项，保持原生工具调用与结果配对。 | 协议选项不变成业务工具参数。仅有结束信号不代替工具回执。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 按本次提供方和实际请求绑定返回值与来源，区分缺失和真实零值。 | 不同轮次和不同协议计量各自可查，缺项保持未知。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 以实际返回确认终止与用量，记录缺证，不为补计量重做业务。 | 流中断时保留已有事实，不能重复提交或虚报成功。 |

**协议验收**　与[真实协议交换](B82-b71-golden-slice-evidence.md)对照请求、返回帧和记录。本地与官方分别举证，缺凭证的路径保持未验，不由此启动成本优化。

Gateway 按具体供应商发起真实请求，核实际发出的 stream_options、结束信号及返回 usage；缺字段保留未知。Splash 可按原条件先核，官方凭证及授权只影响对应厂商，各协议与 G3/G5 的正文/裁决证据分别归属。

## 变更记录

- 2026-11-08：立项（承接 B71 后续候选；首批 Strata/LM Studio 结论登记为既有事实）。
- 2026-11-13：作者选 A，Splash 加入待测本地 vendor；OpenAI/Anthropic 仍缺凭证。

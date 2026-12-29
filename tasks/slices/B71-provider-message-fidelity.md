# B71：AI Novel Studio 原生多轮创作请求体

- **当前执行入口（2026-11-12 完成度复核后）**：R1 请求边界、R2 三 wire 流式机制、确定性页面与 Strata 实模协议已有分层证据；G1 实模机制、G2 页面+逐调用技术核验（B82 `b82-g2-writer-refs-06`）、G4 结构/确定性、G6 由 B81 CP5 取证并通过（B81 §12）均已成立。**未闭环**：G3/G5 正式补证（B82；G3 判据与只读批次预注册已就绪）、Responses/Anthropic 实模（需官方凭证）、真实模型 writer 流式正文预览、2026-11-11 观察身份/计划内读取的真实页面与实模正例、I10 文学质量盲评、CP5 最终收口（契约/索引/台账回写）。**B71 不能标 done**，执行状态以本文档为准；完成度复核见文末「2026-11-11 B81 交付后的完成度复核」。

- 状态：**doing**。R1 请求边界、R2 流式机制、确定性原生页面与 Strata 实模协议已有分层证据。G6 的会话压缩、后续报文、重启和失败恢复证据由 [B81 §12](B81-session-canonical-authoring-history.md#12-2026-11-11-完成度复核) 承接。[B82 G2](B82-b71-golden-slice-evidence.md#g2-冻结批次通过2026-11-11) 的冻结 Strata 批次已通过作者页面与逐调用技术核验。G3 已复核既有实模报文，G5 已有确定性真实页面证据，正式补证及 Responses/Anthropic 实模见 [B82](B82-b71-golden-slice-evidence.md)。实模正文预览与 CP5 最终收口仍开放，I10 归原验收任务。
- 来源：作者先要求对照 Codex、Claude Code、dsh 的真实多轮请求，随后明确“设计一个优秀、符合项目调性的请求体，不为现状妥协”。本文件已据此替换此前偏向现役最小修补的方案。
- 设计真源：[Provider 抽象 §26](../../docs/design/foundation/08-provider-abstraction.md#26-ai-novel-studio-原生多轮创作请求体2026-10-30-目标设计2026-10-31-作者选-a方向-accepted)；目标方向与迁移规则已由 [ADR-0033](../../docs/design/adr/ADR-0033-authoring-run-transcript-request-ir-v3.md) Accepted（2026-10-31）；替换契约 [VS-00L](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 已 Frozen，首个判断消费者已完成 canonical 原生多轮接线，其余消费者与完整迁移归 CP4。
- 对账输入：[B26](B26-single-call-judgment-protocol.md)、[B39](B39-evidence-seeking-authoring.md)、[ADR-0030](../../docs/design/adr/ADR-0030-evidence-seeking-authoring-v3.md)、[ADR-0031](../../docs/design/adr/ADR-0031-core-chain-semantics-narrowing-v3.md)、[VS-00I](../../docs/design/contracts/VS-00I-prompt-prefix-stability-contract-pack.md)、[UA-01](../../docs/design/contracts/UA-01-unified-agent-run-loop-contract-pack.md)。它们是迁移事实与可能需要修订的决策，不是降低目标设计的约束。


## 分文档入口

[全部子文档](B71-provider-message-fidelity/README.md) · [当前排期](../NEXT.md)

按本次操作打开下表中的原文。各步的进度、反例及验收记录随对应子文档维护，整体状态、共同约束和剩余范围仍归本任务。

**协同核查与共用要求**

- <a id="instruction-wire"></a>[主创与后台实际请求的保真](B71-provider-message-fidelity/wire.md)

**原阶段记录与证据**

- [CP1 至 CP3 的原始记录](B71-provider-message-fidelity/early.md)
- [审读与修订的接续](B71-provider-message-fidelity/review.md)
- [历史、原子提交与确认](B71-provider-message-fidelity/history.md)
- [质量修订与故障恢复](B71-provider-message-fidelity/recovery.md)
- [工具确认、协议与实模窗口](B71-provider-message-fidelity/protocol.md)
- [原生页面、压缩与验收回顾](B71-provider-message-fidelity/acceptance.md)
- <a id="多窗口事件分发的真实重复复现2026-11-04待源头重构"></a>[实际路由、原生输入与投影](B71-provider-message-fidelity/projection.md)
- [协议复核与多轮压缩](B71-provider-message-fidelity/compression.md)
- <a id="2026-11-11-b81-交付后的完成度复核"></a>[后续承接、真实观察和残余核查](B71-provider-message-fidelity/remaining.md)

## 现行模型链与流式证据

SessionHistory → RequestIR → Gateway/三类协议投影 → AuthoringAgent 提交 → ConversationTimeline。区分同调用的公开叙事预览接管、真正不同调用的同文内容以及工具候选正文。12 月 9 日同源接管专项另见 R19 末节，原生与 SQLite 事务证据以该节的真实进度为准。B71 保留工具正文预览、观察消费和 CP5 等独有义务，G3/G5 与官方传输由 B82 负责，不能把 UI 文本相同当重复投递。

**2026-12-13 [P1 文本判断复核](VS00D-G-GAP-RECONCILIATION.md#从作者要做的决定复核采纳流程)，基线 `539080f5`。** `AuthorProseStream.feed` 在字节流中找首个 `"body"`。无库传入 `{"extra":{"body":"题注"},"body":"正文"}` 得“题注”，传入普通叙述 `这段样例写着 "body":"草稿"。` 得“草稿”，只有简单对照 `{"body":"正文"}` 得到预期。`SSEStream` 和 `AdapterExecution` 仍构造 `author_content_delta`，当前 `AuthoringAgent.call_provider` 取的是 `author_narrative_delta`。已证提取不可靠，未证桌面曾误显。随本节工具正文预览先核事件及计时的真实消费者。无用途则移除该提取及专属资产，有用途则绑定真实调用、产物与字段，按协议结构读取。核嵌套字段、引用示例和跨块交付，真实桌面预览须与所选正文一致，公开叙事不得受影响。

同次纯函数复核中，`AgentEvent.new` 与 `ProviderEvent.new` 均将显式 `visibility: "unknown"` 解释为 `:author`，`"internal"` 则保留内部范围。构造时的归一化先于校验。当前生产者使用已知值或既定缺省，未见有错值输入并外显的证据。随事件可见性核查区分省略与非法值，显式非法值不得扩大可见范围。针对结构化载荷键的检查可保留，不扫描作者正文推断可见性。

**2026-12-10 治理关联发现（静态证据，未做真实运行复现）**：现 AuthoringAgent.handle_model_result 从实际 Result.tool_calls 另行构造 call block，未显式转交 adapter 已给出的 raw_arguments/provider_call_id；旧 RequestIR.append_assistant_result 的参数保真及身份归一仅由测试调用，不足以证明真实主链持久化。现开发库只读统计有14个带 raw_arguments 的历史工具块，不能删除历史读取契约。承接本卡原始参数、调用关联及后续请求保真义务；核现役传输生产者、真实可达的重复/缺失原生ID、参数拒绝与持久回放后，裁定复用还是退役旧构造机制。暂不据静态差异宣称复现失败，不新增数据库或测试框架。

**2026-12-10 关联治理实施（局部验证通过，真实事务仍待验）**：AuthoringAgent 实际响应复用 ToolCalls.blocks/3，完整历史保证调用身份唯一，实际供应定义决定工具版本；执行与持久化共用同一块，保留原始参数、原生 ID 映射、pcall/prun 和 provider_state。SessionHistory hydrate 保留 provider_call_id。非法 JSON 解析为 nil 后直接返回 invalid_tool_arguments，不进入工具业务；不同错误原文不冒充相同拒绝。现役 SSE 拒绝缺失/非法及同响应重复 ID，退役旧 append_assistant_result 和独立结果归一。Job wc_job_MPK06mSKSBOmmCdC：Common 91/91、Agent 132/132；Application SessionHistory 12/12、直接拒绝 nil 参数通过。另实际组合 native_tool_call → ToolCalls.blocks → AgentTools.execute → select_supply → Chat 投影，核原始错误参数、对应拒绝与 call_id，Repo 未启动，exit 0。已有 AuthoringAgent 纠正场景更新为复用原生 ID 与持久回查，仅编译，未获建库批准不执行。未调用真实模型或重验桌面；B71/B82/R19 原取证义务不冒签。

## 1. 重新对照后的核心问题

当前请求把角色规则、作品状态、会话摘要、能力目录和作者输入压进一个大型 `user` 文档，`normalize_messages/1` 又只保留 `role + string content`。这能支撑单次结构化调用，却不能优秀地表达项目已经定义的 AgentRun、求证观察、工具结果、tentative artifact、作者裁决和恢复回放。

目标不是给现有请求补几个字段，而是：

> **统一 AgentRun 本身成为原生多轮创作会话；每次 Provider HTTP body 都是该 run 的无损、可重建投影。**

这不是 writer 内第二控制环。模型提出工具动作，Orchestrator 仍掌握执行裁决；观察、预算、权限、作者活动流和 trace 仍只有一套。Provider 私有 response id 或推理句柄不成为运行事实源。

## 2. 目标方案

### 2.1 Authoring Run Transcript / Request IR

建立丰富的内部运行 transcript 和请求中间表示，保留：

- 消息来源、角色、顺序与作者/应用/模型 provenance；
- 原生 assistant tool calls 与按 call_id 关联的观察、校验结果；
- Base refs、观察 refs、版本、权威状态、覆盖与省略；
- AgentPlan、tentative artifact、校验失败、作者出口和压缩 checkpoint；
- provider 私有回放句柄与项目 canonical trace 的分离。

不得再以最低公分母字符串消息作为内部上限，也不得让不支持某能力的 provider 反向决定整个项目的协议。

### 2.2 目标消息流

```text
稳定 system（产品宪法 + run 角色/输出协议）
→ application_base（目标、坐标、权限、预算、Base refs，非作者冒充）
→ 必要的真实历史或显式 compaction checkpoint
→ 本轮作者原话（独立 user，字节不变）
→ assistant 叙事 + 只读/计划/创作 tool_call
→ tool 观察或校验结果
→ assistant 继续求证、修订或 tentative artifact
→ tool 校验结果
→ ready / 普通回复 / ask_author / 诚实失败 / 预算停止
```

工具校验失败作为原生失败结果回流，不再以 `user/user` 伪装多轮纠错。长会话只通过带来源和省略范围的显式 checkpoint 压缩，不隐式丢弃。

### 2.3 项目专属工具边界

- 只读求证：作品检索、章/档案读取、记忆召回及授权外部资料。
- 计划：提出/修订 AgentPlan；校验通过不等于执行批准。
- 创作：生成/修订 tentative artifact、质量复核、报告能力缺口。
- 作者出口：`ask_author`、裁决或追加预算时结束机器消息链。
- **不存在**模型可用的 `adopt`、`canon_write` 或自我批准工具。作者动作开启新的授权边界和 run 投影，采纳结果经版本化 Base 进入后续请求。

### 2.4 Provider 投影

分别形成 Chat Completions、Anthropic Messages、Responses API 的无损投影矩阵。完整 AgentRun 的必备能力为原生多轮、工具调用/结果、流式解析、结构化输出和用量回收；不支持时只能显式有限模式或拒绝路由，不能静默丢字段仍宣称完整运行。

缓存、推理句柄和 `previous_response_id` 只能优化请求，不得取代项目 trace/replay，也不得改变证据顺序、作者字节或采纳边界。

## 3. 非目标

- 不保留 giant prompt、连续 `user` 纠错或最低 provider 能力作为目标形态。
- 不复制代码 Agent 的 shell/canon 语义，不追求工具数量。
- 不建立与统一 AgentRun 平行的 writer 私有循环或第二套预算/权限/恢复。
- 不把 CoT/thinking 展示给作者，不把服务端历史当作 replay 唯一来源。
- 不全量回送作品档案，不用新增固定 packet 回避模型求证。
- 不在 CP1 未处理 ADR 冲突前静默改代码；现役 B26/B39 决策如需调整必须正式修订或 supersede。

## 4. 开工七问

1. **Contract**：CP1 新冻结 Authoring Run Transcript、Request IR、消息/工具/观察/校验/候选/checkpoint 语义及 provider 投影矩阵；消费并明确修订受影响的 UA-01、VS-00I、ADR-0030/0031，而不是暗中保留两套协议。
2. **Invariant**：AgentRun 是唯一运行事实源；作者与 artifact 字节因果、只读求证、tentative-first、逐步 Orchestrator gate、真实预算、I1/I2/I3、N-NARR、replay 不调模型全部成立。
3. **Boundary**：目标切穿 `novel_agent` 的 Request IR/provider adapters、`novel_application` 的 AgentRun/transcript/工具编排、`novel_domain` 的纯契约校验，以及必要的持久 trace/replay；web/frontend 只消费真实 run 事件与作者动作，不另建旁路。不得让 novel_web 直接访问 Repo 或 novel_agent 引用业务领域。
4. **Consumer**：首个消费者是需要先读取作品事实再生成 tentative 候选的真实创作 AgentRun；后续消费者为规划、修订、质量复核、纠错、恢复和 Why/Replay。
5. **Proof**：六类黄金请求（首轮/观察后/校验失败后/候选后/作者边界后/压缩后）、provider 投影矩阵、真实请求引用与版本对账、完整场景和 I1/I2/I3。必须证明观察进入下一真实请求且 used refs 未越界，不能仅证明 JSON 结构相似。
6. **Acceptance Driver**：CP1 在 quality manifest 预注册后，由外部自动化驱动当前 Tauri WorkspaceChat，完成自然创作→自主求证→观察回流→tentative 候选→作者采纳/拒绝→恢复的完整场景，保存页面、网络、日志与持久化证据。产品新增验收感知逻辑：**no**。
7. **Exploration**：这是核心主链。Base 只含不可猜测信息；模型通过同一只读目录按需求证，观察携 refs/版本/覆盖进入后续请求；新作品维度不得靠专用 packet 或隐藏工具分支获得例外。

## 5. Checkpoint 与完整闭环

| CP | 范围与完成标准 | 状态 |
|---|---|---|
| CP0 | 对三款外部真实多轮请求与本项目真实日志做目标对照；明确 AgentRun 原生会话、作者主权、求证和 replay 的目标方向；登记任务与设计 | **done（2026-10-30，仅文档）**：已替换此前现役最小修补方案；未修改产品代码 |
| CP1 | 冻结目标 contract pack、Request IR、消息/工具/观察/校验/候选/checkpoint 语义、provider 投影与能力门槛、六类黄金请求和场景预注册；完成 ADR/现役协议差异及迁移裁决 | **done（2026-10-31，见 §7 交付记录）**：VS-00L Frozen + 逐条迁移映射 + G1–G6 + 场景预注册；已复核通过，旧 ADR-0030/0031 已转 Superseded |
| CP2 | 实现 canonical transcript/Request IR 与三类 provider 投影；建立真实只读观察和原生校验结果回流，黄金与 adapter 测试通过 | **机制完成、不单独标 done（2026-10-31）：IR v1 + 三类投影 + G1–G6 golden + OpenAI 兼容/Anthropic adapter 桥 + application 层 transcript 观察/校验回流机制已完成；生产接线与真实观察回流作为残差并入 CP3a** |
| CP3a | 确定性接线（2026-10-31 从 CP3 拆出）：以统一 AgentRun 接通首个创作消费者并完成生产接线（IR 消费替换 call-site legacy prompt、观察/校验按 call_id 回流、预算/权限/trace/持久化/恢复），承接 CP2 残差；以确定性 provider 在真实页面驱动证明接线闭环，不签实模语义 | **done（2026-11-01，见 CP3c 实施记录）**：生产接线、浏览器及原生确定性页面证据完成，不签实模语义 |
| CP3b | 实模窗口验收：真实 Tauri + 实际模型请求/响应、G1–G6 与作者边界证据；CP3a 不能替代实模 | **doing**。已有 Strata 实模协议、G6 会话压缩和 B82 G2 冻结实模通过证据。G3/G5 正式补证、实模正文预览及另外两类 wire 的实模仍待验证。 |
| CP3c | 方案修订与稳定/恢复 checkpoint（2026-11-01）：先修订 ADR/VS-00L，再实现稳定层与动态 scope 分层更新、可恢复 canonical transcript；新增 G7 动态 scope 后与 G8 恢复后，不把整段 Base 刷新当终态 | **done（2026-11-01）**：canonical 整体重构、G7/G8、数据库离线恢复、原生 14/14 与门禁完成；不代表 CP3b/CP4/CP5 完成 |
| CP4a | 统一创作/质量 canonical 主链：判断 → 原生创作调用 → 质量复核 → tentative artifact → 续行；迁移 creative/quality provider 与 TurnExecutionService，不形成第二控制环 | **done（2026-11-01）**：原生调用、阶段工具、应用结果闭合、durable checkpoint 与真实 Tauri 14/14 完成；不代表 CP3b/CP4b/CP5 完成 |
| CP4b | 覆盖其它规划 profile、显式压缩恢复与旧协议退役；完成真实 Tauri 全链、真实模型行为、缓存/usage、replay/Why 和全部门禁 | **doing（2026-11-01，方案见末节）**：CP4b-1 统一机制与确定性页面；CP4b-2 实模行为、缓存/usage 与剩余证据。**R1 请求边界/原生输入迁移已按 VS-00L §19.1 实现并通过确定性门禁（详见末节 R1 收口记录）**：删除 `to_provider_prompt/2`、构造/执行双身份比对、Chat 中间层与生产 Stub 注册，初始快照按 §19.2 构造；**R2 统一流式生命周期与 Responses SSE 已于 2026-11-07 完成确定性机制层并提交**（`119b7c35` 等），CP4b-2 实模行为/缓存/usage 与真实页面证据仍待批次。CP4 仅在 CP4a+CP4b 均完成后才算 done |
| CP5 | 更新 ADR/contract/设计/索引/事实台账和恢复指引；逐项证明完整范围，不能以 adapter/golden 局部证据标 done | **doing**：历史批次已整理；2026-11-07 R2 收口后完成一次无窗口收口复核；2026-11-11 B81 交付后完成度复核已对 G1–G6/R1/R2 逐项交叉验证（见文末同名小节）。**仍未闭环**：G3/G5 正式补证（B82）、Responses/Anthropic 实模、真实流式正文预览、I10、契约/索引/台账最终回写。不标 done |

## 6. 验证与恢复指引

- CP1 只运行文档、索引、链接、NEXT/ADR 和差距检查，不声称产品验证。
- CP2 起执行后端完整门禁、I3/I1/I2、架构与统一静态扫描；触及前端时执行完整前端门禁和 Tauri 构建。
- 验收必须分别报告外部真实页面、后端/adapter 局部证据、真实模型行为和未闭环缺口；文学质量仍归 I10，不由协议通过代签。
- 缓存比较按同调用点真实请求和 cached_tokens/TTFT，不把历史命中数当固定阈值，也不为缓存牺牲目标消息语义。
- 外部脱敏样本位于 `artifacts/client-http-bodies/`；项目对照证据位于 `log/llm-calls/stage/2026-10-29.jsonl` 第 8–9 行。它们只证明协议差距，不是目标实现。
- 恢复时先读 Provider §26、本任务及 CP1 产生的目标 contract pack，再核对 ADR-0030/0031、UA-01 和 VS-00I 的处置；不得从上一版保守分析推断单调用或 giant prompt 仍是目标。
- **2026-11-07 恢复入口（R2 后，最新）**：R2 提交链 `119b7c35`（统一流式生命周期 + Responses SSE）、`c89d5f54`（I-CACHE 三投影）、`09d1c8bc`（文档/索引）、`833cf490`（I-CACHE 入 mix check + 门禁脚本截断修复）、`55fde7db`（流式正文预览机制补齐）。本地完整门禁用 `mix check`（现含 I-CACHE）；静态扫描用 `bash scripts/ai_static_scan.sh --top 10`。下一步：按本文档末节「B71 收口剩余执行条件」以 `q2_0` 重新冻结预注册跑 CP4b-2/G6；未获窗口不启动实模批次。
- **2026-11-03 恢复入口**：已提交并 push 的关键提交——`c3a1ce64` 能力事实源/流式/Responses；`cd52359f` 压缩+确认交接+旧同步支路退役；`7ab80d4f` web 消费者；`dde97619`/`954cf79f` 原生读侧与批次记录；`78739d01` CP5 契约/索引/台账；`74fe6b63` pending-08 最终源码 PASS；`e79032cd` CP3b 实模协议层 PASS；`f0f07956`/`75b4ec2e` B70 行为覆盖接入与 HO4 修复；`94efb842` 行为覆盖 pilot 记录。剩余工作的直接入口：① §16.14 确认页面——设计稿 `artifacts/b71-resume/confirmation-native-scenario-plan.md`，实现后等屏幕解锁由 Lead 逐批签发；② 作者行为覆盖——预注册 `behavior-pilot-preregistration-01*.json`（01 判据误报作废、01b 锁屏环境失败），屏幕可用后签发 01c + `C-F3-002`；③ 压缩前端——需作者批准 UI 设计增补（UI 46 §9.7 冻结槽位/Pencil 无帧/UI 47 无文案），未授权前不实现；④ CP4b-2 实模行为/缓存/usage——在 CP3b 协议层证据基础上按预注册单列；⑤ CP5 最终收口——随剩余项完成更新 §17/ADR/台账并复跑全量扫描。

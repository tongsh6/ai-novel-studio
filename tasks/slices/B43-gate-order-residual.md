# B43：统一执行裁决与 Gate 残余——行为输入、幂等输入与回放

- 状态：**superseded（2026-12-09，保留动作发生前的授权约束，退役独立十三门改造）**。作者的一句讨论、允许开始创作、采纳具体文本是三种不同的授权。必须在产生相应后果之前核定目标、范围和权限，在真实提交后才能报告成功。每次只读讨论都穿过一套固定写入门序，无助于保护正文，还会阻塞原本可以进行的讨论。职责按下表归属。[愿景 §2.1–2.4](../../docs/design/00-vision-and-engineering-roadmap.md#23-产品形态判断驱动的创作伙伴2026-07-15-用户拍板收敛) · [采纳边界](../../docs/design/adr/ADR-0010-state-adoption-boundary-v3.md#最终决策) · [桌面动作契约](../../docs/design/07-workbench-ui-contract.md#26-业务事实的交付与消费2026-12-07作者同意方案-c)
- 登记日期：2026-10-27；来源：12 门与 allow 路径已验收，但 blocked 页面、open_behavior/slot 顺序和同键异 payload 仍未闭合。
- 上游：ADR-0005、[GATE-ORDER-CLOSURE](GATE-ORDER-CLOSURE-execution-gate-order-12.md)、[B40](B40-judgment-era-acceptance-reanchor.md)、[B49](B49-core-semantics-and-adr-review.md)。

## 作者主权与动作回执

| 必须保护的作者结果 | 独立责任 |
|---|---|
| 普通讨论可以继续。受影响的执行须先确定权限、目标与可用预算。需要作者回答时显示阻断原因及可行的下一步，过期答复不能启动新的创作。停止或重连后可追查实际结果。 | [B91 运行与控制](B91-agent-turn-step-execution.md#1310-前后端业务事实交付与消费收敛)。章节目标缺失或歧义由 [B93](B93-nonlinear-authoring-coordinate.md) 核目标绑定。 |
| 作者对同一候选的有效裁决只产生一次正式变更，不能把未生效的后到内容说成成功；真实裁决完成后操作等待及时结束，断线后能依据权威事实继续。2026-12-10 作者同意 B46 调整现役目标，不因已退役幂等账缺陷预设重传原回执实现。 | [B46 作者裁决生命周期](B46-persistent-adoption-inbox.md#现役范围核定2026-12-10作者同意调整目标)。目标已另被修改时由 [B47](B47-canon-freshness-and-conflict-detection.md#现行人物采纳) 核版本冲突。 |
| 作者重开后能区分已写、未写及原因。失败和回滚不能留下成功变更。查历史不重复执行。 | 操作端沿上两项验作者可见结果。对持久来源、授权和前后效果的核对见 [VS00F-TRACE](VS-00F-five-ledgers-three-state.md#维护-statetrace-后续-checkpoint)。 |

这些约束的相对顺序属于产品契约。固定十三门、每个回复一份通用裁决对象和独立回放引擎，已由统一主 Agent 的设计取代。[ADR-0037 的决策范围](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)

## 1. 真实缺口

1. `ActionIdempotencyLedger` 以 work/session/turn/action/idempotency_key 查 receipt，未比较 payload。相同 key 不同 `edited_content` 可能命中旧回执而不是拒绝或 recovery。
2. 普通 AgentRun step 的 open_behavior 未统一进入 GateOrder，MissingPolicy 又可能落在门后，导致真正 behavior/slot 阻断在 trace 中看起来像门已通过后的普通失败。
3. blocked 路径主要是单测，缺真实页面的 first_blocking_gate、DecisionTrace、Replay 与 no-tool/no-write 证据。

4. B49 R2=A 要求所有回合统一裁决，当前普通回复仍缺 OrchestratorDecision；须盘点回复/执行/作者动作/停等出口，并让 trace/TurnResult/回放的裁决信息同源。

这些不是“12 门不存在”，而是已有实现的边界没有闭环。不能用 allow 路径 12 门全绿代替。

## 2. 开工七问

1. **Contract**：ADR-0031（Accepted）、ADR-0005/0007/0027、统一 OrchestratorDecision/DecisionTrace、GateOrder、AuthorActionInput/Receipt、open behavior、TurnResult/replay；复用 AuthorQuestion 的 payload_digest 先例，不另造第二幂等系统。
2. **Invariant**：同 key 同字节最多执行一次；同 key 异 payload 必须明确拒绝且不得执行；未解决 behavior/缺章/歧义章在正确门阻断；blocked 不产生 success claim 或生产写入；trace 与真实门一致；普通回复有真实 reply_only 裁决但无虚构执行/写入，统一对象不代表整个计划一次放行。
3. **Boundary**：`novel_application` 的 GateOrder、ActionIdempotency、普通回复生产入口、六个 AgentRun flow、TurnExecutionService/TurnResult/TraceWriter、ActionValidator；persistence 仅按既有回执需要；web/frontend 只消费现有 author-safe 错误与 replay。
4. **Consumer**：Orchestrator、作者动作、Replay/why、外部验收与真实作者。
5. **Proof**：同 key 同/异 payload、open behavior、缺章/歧义章、重复执行/回滚、真实 blocked 页面与 replay；局部故障矩阵+可控真实 Tauri；覆盖 reply-only、业务执行、作者动作、等待/失败出口及同源裁决/trace/历史回放。
6. **Acceptance Driver**：候选 `agent-gate-blocked-lineage`，外部驱动真实工作台产生确定 blocked，核对 first_blocking_gate/reason、DecisionTrace、no tool/no write、Replay；复用普通对话真实入口验证新增 reply_only decision 与零业务动作/零写入、刷新回放一致。产品验收感知逻辑 **no**。
7. **Exploration**：不新增作品要素；gate/behavior/回执/失败原因沿现有 trace/replay 可查，不靠 Channel 旁路掩盖。

## 3. Checkpoint

| CP | 范围与完成标准 | 状态 |
|---|---|---|
| CP0 | 冻结所有回合出口→裁决类型/trace/返回映射及历史读取；与 B45 对齐词表；保留 payload digest、open_behavior/slot 和错误语义的完整范围 | 未开工 |
| CP1 | 幂等输入一致性：同 key 同 payload 回放，同 key 异 payload 拒绝，不误报 duplicate、不二次写入；保留原成功回执 | **done（2026-10-31，§9）**：payload digest 入内存账/持久 result；同 key 同 payload duplicate、异 payload conflict 错误、无第二回执；历史回执无 digest 按 legacy duplicate；真实 channel 测试 |
| CP2 | 统一裁决 producer 与 reply_only 路径、裁决同源 trace/结果/回放；open_behavior/slot 在六个 flow 与 TurnExecutionService 统一进门，MissingPolicy 与 GateResult 顺序一致 | **partial（2026-10-31，§10）**：Form R 出口已映射（reply_only/exploration/capability_gap/require_clarification，原文登记用 reply_only+原因），trace/结果同源；六 flow open_behavior/slot/MissingPolicy 与页面证据仍 todo |
| CP3 | 普通回复/执行/作者动作/停等与 blocked 真实页面及 replay：真实裁决、正确 first_blocking_gate/reason、无虚构工具/写入、DecisionTrace/why 可读；历史记录兼容 | 未开工 |
| CP4 | 回归 allow 路径、B40 的场景重锚及既有 adoption/action 测试；不为通过而弱化负例 | 未开工 |

## 8. CP0 盘点（2026-10-31，进行中）

### 8.1 现有裁决 producer（真实调用点）

`ExecutionOrchestrator.decide/3` 现役调用点：
- `prose_revision_service.ex:86`（无 gate_context）
- `agent_run_flows/prose_drafting_with_quality.ex:1223`
- `character_design_with_context.ex:273`
- `judgment_plan.ex:518`
- `character_evolution_with_context.ex:300`
- `plot_outline_with_context.ex:653`
- `world_building_with_context.ex:300`
- `dialogue_gateway.ex:725`（confirmation re-gate，带 binding/open_behavior/idempotency）
- `pending_artifact_workflow.ex:537/1300/1438`

### 8.2 Trace 现状

- allow_tool 路径：`TraceWriter.record_with_tool/7`（turn_execution_service、prose_revision、pending_artifact、agent_run step）。
- blocked/decision：`BlockedDecisionTrace` + `TraceWriter.record_with_decision/5`，用于阻断出口。
- `TraceWriter` 仍有 `decision_type(_) -> :reply_only` 的兜底（trace_writer.ex:415），但本轮未找到真实普通回复 producer 显式构造 `OrchestratorDecision(decision_type: :reply_only)`；`reply_only_decision_recorded` 仅存在于 trace/replay 类型枚举（trace_writer.ex:438、trace_replay_service.ex:24）。这是 B43 CP2 要补的真实缺口，不能用 trace 兜底冒充统一裁决。

### 8.3 幂等输入现状

- `ActionIdempotencyLedger` 查 receipt 键为 work/session/turn/action/idempotency_key；本轮未读到 payload digest 比较。
- `AuthorQuestion` 已有 payload_digest 先例可复用（§2 Contract）。
- 同 key 异 payload 的拒绝/恢复语义仍待 CP0 冻结。

### 8.4 Blocked 页面现状

- `BlockedDecisionTrace` 已有持久化通道（经 `DialogueGateway.persist_turn_trace/4`），但 blocked 证据主要是单测；真实页面 first_blocking_gate/reason、no-tool/no-write、Replay 未见现役外部场景（B43 原缺口 3）。

### 8.5 CP0 待冻结项

1. 普通回复 reply_only 的判决由谁生产、何时进入 `TurnResult.orchestrator_decision`、与 trace/replay 字段一致；
2. 六类出口（普通回复/执行/作者动作/等待/失败/阻断）→ decision_type/trace/返回/historical 映射；
3. 同 key 同/异 payload 的 receipt 字段与拒绝错误码；
4. blocked 场景 driver 的种子与判据（候选 `agent-gate-blocked-lineage`）。

## 9. CP1 实现记录（2026-10-31）

- `ActionIdempotencyLedger`：新增 `payload_digest/1`（对 input.payload 做确定性规范化 + SHA-256），内存 entry 存 digest；`lookup/3` 返回 `{:duplicate, entry}` / `{:conflict, entry}` / `:miss`——同 key 同 payload 才回放，异 payload 明确 conflict；历史 entry 无 digest 按 legacy duplicate（不误伤旧回执）。
- `ActionIdempotencyService`：持久回执 `result` 写入 `payload_digest`；lookup 读回执 digest 比较，异 payload 返回 conflict；record 不新增 schema/migration（digest 放既有 result map）。
- `workspace_channel`：`handle_in("author_action")` 命中 conflict 时返回 author-safe `{:error, %{reason: :idempotency_payload_conflict}}`，记 `channel.author_action.error`，不广播 turn_result、不进入 dispatch。
- 测试：纯函数同键异 payload conflict；真实 channel（注入 persistence）同键同 payload duplicate、异 payload 拒绝且 `author_action_receipts` 只有一条原回执、无第二次 turn_result。
- 边界：payload digest 不包含服务端生成的 input_id；历史回执无 digest 只能按旧 duplicate 语义，无法追溯其原始 payload（已知兼容边界）。

## 10. CP2 进展：reply_only 统一裁决（2026-10-31）

- `NovelDomain.OrchestratorDecision`：新增 `:reply_only` 类型与 truthfulness 约束 `no_action_executed/no_behavior_opened/no_write`；新增确定性工厂 `reply_only(turn_id, frame_ref, reason_codes)`（不调用模型、不产生 MicroPlan/批准动作/gate 结果）。
- `DialoguePlanningService.finalize_judgment_reply`：判断 `action == "reply"` 时构造 reply_only decision，trace 写入后挂 `decision_trace_ref=trace.trace_id`，并以 `TurnResultBuilder.build(frame, trace_summary, candidates, decision)` 投影到 TurnResult/orchestrator_decision/truthfulness。
- 测试：`dialogue_planning_service_test` 简单对话断言 `orchestrator_decision.decision_type == :reply_only`、`decision_trace_ref == trace_summary.trace_ref`、truthfulness decision_type 同源；全量 mix 1046/0、credo 0 issues。
- Trace 同源（同轮）：`TraceWriter.record/4` 接受 `decision:` opts，trace 的 decision_type/no_tool_reason/event_order 由同一 reply_only decision 派生；trace_summary 写入 `orchestrator_decision/decision_id/reason_codes`。测试断言 trace_summary 的 decision_id 与 TurnResult.orchestrator_decision 相同、decision_trace_ref=trace_ref；Replay 仍以 DecisionTrace 为读取源。
- Form R 出口映射（同轮）：`form_r_decision/3` 按真实行为构造统一裁决——reply→reply_only；creative_directions→exploration；capability_gap→capability_gap；await_author→require_clarification(required_author_action=answer_author_question)；author_content_registration→reply_only+`author_content_registration_pending_adoption`。TraceWriter 增加 exploration/capability_gap/require_clarification 映射；TraceReplayService 词表加 capability_gap；前端 copy/traceSummaryView 增加「能力缺口」标签。测试：exploration/capability_gap/await_author 断言 decision_type、trace_summary.decision_type（clarification_required）、required_author_action、author_question；全量 mix 1047/0、frontend 636/636、typecheck 通过。
- Replay 读取（同轮）：`TraceReplayService` 能读取 clarification_required/capability_gap/exploration 的 Form R trace，provider 不调用；非 reply 类型因缺 StateTrace 可诚实返回 partial（不伪报 complete），已加测试。历史无 OrchestratorDecision 的旧 trace 仍按 trace 格式读取，不伪造 decision。
- **阻塞（2026-10-31）**：MissingPolicy 当前在 `TurnExecutionService` 内、OrchestratorDecision/Gate 之后才评估（缺章时 trace 看起来 gate 已通过）；要统一门序必须先冻结四选一设计：
  - A（推荐）在 GateOrder 增加显式 `missing_policy` gate（ADR-0005 gate 集合/顺序变更），flow 把真实坐标/缺失事实注入 gate_context；收益：trace first_blocking_gate 一致；代价：改 ADR 与 12 门版本。
  - B）在 decide 前做确定性 preflight，trace 记为 pre-gate block，不新增 gate；收益：改动较小；代价：trace 与 GateResult 词表仍分叉。
  - C）保持现状，只在 trace/session 标注 pre-execution block；代价：不满足本 slice 公认账。
  - D）先只覆盖 prose_writing flow，其余五 flow 留缺口；代价：非完整 CP2。
  该选择涉及 ADR-0005 门集合与验收判据，需作者/ADR owner 裁决，不能由实现自行扩门。CP3 blocked 页面 driver 也依赖该门序结论，故 B43 转 blocked，CP3/CP4 未开工。
- 未完成（CP2 剩余）：六个 agent run flow 与 TurnExecutionService 的 open_behavior/slot/MissingPolicy 统一进门未做；真实页面 Why/Replay 证据、等待/失败出口映射未做。

### 2026-11-13 作者选 A：显式 missing_policy gate

- **决策**：作者选择 A——在 GateOrder 增加显式 `missing_policy` gate（ADR-0005 门集合/顺序变更，12 门 → 13 门），flow 把真实坐标/缺失事实注入 gate_context。
- **实施**：先更新 ADR-0005 门集合与版本；六个 agent run flow 与 TurnExecutionService 的 open_behavior/slot/MissingPolicy 统一进门；trace `first_blocking_gate` 与 GateResult 一致；CP3 页面 driver 依赖该门序。
- **边界**：不自批扩门以外的语义；B01/B45 契约按消费者协同；不把局部覆盖当完整 CP2。
- **验收**：缺章/缺失槽位/behavior 阻断在 trace 显示为对应 gate；Why/Replay 一致；真实页面证据。

### 2026-11-27 B87 R08/S3 承接实施进展（局部 WIP）

- 已实施作者选 A 的 missing_policy 部分：ADR-0005 v2 第13门（序号9，toolbox 后、write 前）；六专业 Flow 及确认 re-gate 统一通过 TES，真实材料一次准备、缺失同源阻断、零 Writer 派发；前置拒绝不读取材料。旧 reason 列表为空但 severity:block 仍阻断，不伪造缺章原因。
- 证据见 [B87 §104](B87-model-interaction-request-projection.md#104-cp3-s3-真实缺失事实进入第13道门及同源执行2026-11-27)：先红后绿两个实际缺失反例、专项266/266、后端全量4016/4016；最后空原因列表红例修正后定向63/63（最终微调4017/4017）。原生验收词表已改为13门，但未运行真实页面。
- B87 §105 已接入现有实际会话行为快照与 slot 真实工具目标；普通回复不解除开放行为、错误确认绑定不解除他行为、不同会话隔离、空目标阻断；独立两红转绿，专项59/59、全量4020/4020，I1/I2/I3 复验通过，修测试端后最终全量4021/4021；统一静态扫描17/21，未闭合工程门禁。仍须阻断页面 Why/Replay、幂等/状态和完整 CP2/CP3/CP4 验收；不把本局部实施或机械测试代签 B43 完成。后续排期按原 owner 与 B87 实际依赖推进。

## 4. 非目标

- 不重建 GateOrder、第二运行时或更换幂等体系；不让 Planner 自批权限、不为 reply_only 制造 MicroPlan 或虚假门禁通过记录。
- 不用 Channel 特判代替 flow 统一输入。
- 不用 allow 场景或修改断言掩盖 blocked。
- 不把 policy/safety 规则集无消费者扩展塞进本任务。
- 不把 D21 等旧确认场景漂移简单归因于 Gate，先核产品 confirmation 语义。

## 5. 验证与恢复

- 同 key 不同 `edited_content` 明确失败且零第二次写入；同 key 同字节保持幂等。
- open behavior、缺章、歧义章分别在预期 GateResult 阻断，writer/tool 未派发。
- 真实页面出现 blocked DecisionTrace 与 author-safe reason，replay 无 provider、无生产写入。
- 恢复时先核对 B49 的主链语义裁决与 B40 的场景处置，避免把旧 multi-step 语义重新带回。

## 6. 2026-10-30 裁决承接

范围依据 [B49 基线收口](B49-core-semantics-and-adr-review.md#716-c02-实施基线收口)；R2=A 是待新增生产链，不能以“现状不产生 decision”作为豁免。R1 保留逐步执行，R3 将决定与运行进度分工；来源身份消费原 B01 的真实引用，不在本任务另造来源体系。B45 只提供 schema/兼容/边界契约，不能代替本任务的真实 decision 生产者；本任务也不能靠只补 schema 关闭。

本次仅细化任务，不改变原幂等/behavior/blocked 的验收范围，不表示任何 CP 已实现。ADR 已正式接受；实施仍须按完整七问、主链不变量和外部真实页面验证执行。

## 7. CP0 与 schema 映射协同（2026-10-30）

作者确认将首批 schema 链路纳入队列。CP0 与 [B45 §7](B45-schema-legacy-governance.md#7-字段与消费者映射交付2026-10-30-纳入队列) 共同核对每个回合出口的真实 producer、decision 字段/状态、序列化、运行时校验、TurnResult/trace/回放消费者与历史读取；映射公共清单由 B45 维护，本任务维护业务出口与执行后果，不复制两套词表。

CP0 的交付须能指出普通 reply_only 与业务执行/等待/失败分别如何进入同源裁决；CP2/CP3 再证明生产与消费接线。B01 真实来源、同键异 payload、behavior/slot 门序、blocked 真实页面与 no-provider replay 仍属于完整范围。两任务的 CP0 可协同准备，不等待 B45 全量历史清理，也不因只补 schema 就关闭本任务。

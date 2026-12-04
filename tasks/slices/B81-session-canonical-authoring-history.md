# B81：会话级 canonical 创作历史（ADR-0035 落地）

- 状态：**done（2026-11-11 复核通过，分项状态见 §7，实模与门禁证据见 §12；2026-11-12 独立复核与文档/清理修复见 §11 末条）**。已知缺口：CP5 的 C9 作者可见面内部标识泄漏历史上由 [B86](B86-structured-model-materials-internal-ref-isolation.md) 跟踪（实现已撤回）；2026-11-13 起原缺陷**尚未解决**，由 [B87 R06](B87-model-interaction-request-projection/R06.md) 唯一承接并验收，G6 判据映射与读取规模边界见 §8.6.2/§9。
- 2026-12-05 前向裁决：当前 R19 G6 实模 FAIL 后，作者批准 [B94](B94-bounded-authoring-context.md) 承接有界上下文与旧随机串行 G6 责任迁移，契约 [VS-00L §20](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#20-有界会话工作上下文2026-12-05作者确认方案-b前向重构契约)；原 §8.6/§12 与 CP5 历史结论保留，不重开 B81 或以旧 PASS 代签新机制。
- 来源：
  - 作者 2026-11-08 批准 [ADR-0035：会话级 canonical 创作上下文](../../docs/design/adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md)（Accepted）。
  - 产品级偏差诊断：[2026-11-08-session-level-product-deviation](../../docs/design/notes/2026-11-08-session-level-product-deviation.md)（P0-1 跨轮上下文断裂、P0-2 会话级 canonical 事实源缺失、P1-1 压缩/G6 不可达）。
  - 契约落地说明：[VS-00L §16.1/§16.6/§16.12/§16.16/§17/§18.8](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)（2026-11-08 ADR-0035 批准修订，Frozen 判据不变）。
- 本文不复制验收标准到第二份文档；契约/验收细节随阶段在既有落点（`docs/design/contracts/`、`quality/`、`docs/engineering/`）登记。

## 1. 问题与判断

B71 的 G6（压缩后真实请求）长期不可取证，根因不是压缩小功能，而是**会话结构在运行时缺失**（诊断报告证据）：

- 每个 turn 是一个独立 run；`JudgmentProtocol.new_transcript/4` 从 `application_base` + 当前作者输入 + 当前 scope 重建，**不继承会话历史**；canonical transcript 持久化在 run 级私有列（`agent_runs.authoring_transcript`）；
- 同 session 多 run 的真实批次（A3，6 runs）中每个 run 的 transcript 只含本 run 的作者消息，跨轮指代没有会话事实可用；
- 压缩按"长会话/更早作者回合"设计（VS-00L 第 100/222 行），但输入是 run 级 transcript → 实际全部 0 checkpoint，G6 无对象；
- 会话历史只以旧装配链 `:session_transcript` 材料类型与 Interaction 展示流存在，B71 主链不消费。

判断：**阶段 1 的价值不是加功能，而是把 canonical 运行事实的作用域从 run 提升到 session**，为阶段 2（每轮请求由会话派生）、阶段 3（压缩作用域会话历史）提供唯一事实基础。阶段 1 不改变模型可见行为（请求仍由 run 内结构派生），因此可独立实现与验证、风险最小。

### 1.1 断链定位（2026-11-08 核查，系统设计有、实现偏差）

**早期 session 相关 schema 确实定义过，但从来不是「会话级 canonical 结构」，而是三张表各管一段：**

| 时间 | 表 | 内容 | 角色 |
|---|---|---|---|
| 2026-04-28 | `interactions` | workspace_id / session_id / turn_id / role / content / memory_class / retention_tier / source_type / source_ref / scope_ref / replayable / retrievable | 对话消息流（展示/回放/retention）；content 是 TurnResult 形状，不是 canonical Request IR |
| 2026-05-09 | `decision_traces` | turn_id / frame_ref / decision_type / turn_result_ref / context_refs / event_order 等 | turn 级决策轨迹 |
| 2026-05-15 | `work_sessions` | id / work_id / title / summary / status / source_session_ref / source_turn_ref / last_opened_at | 会话身份容器；同时给 interactions、decision_traces 加 `session_id` |

v3 早期设计（[01 §3.3](../../docs/design/01-user-llm-workbench-interaction-model.md)）的"会话结构"是**每 turn 的合同组合**，落在 interactions + decision_traces；模型上下文由"会话摘要 + 作品状态 + 角色规则 + 作者输入"压进一个大型 user 文档（ADR-0033 背景原话）。

**B71/ADR-0033 把旧协议收敛为「单一 AgentRun 是唯一运行事实源 + run 内 Authoring Run Transcript/Request IR」并退役旧大 user 文档（含会话摘要），但迁移映射缺了三项承接：**

1. **契约层漏项**：ADR-0033 §7 要求 CP1 逐项列出旧 contract 的"保留/重命名/转换/退役"；"会话历史进入模型上下文"这一项没有作为保留/转换出现——实际按退役处理且无替代。VS-00L 只定义 run 内 transcript、Base、按需求证与"长会话 checkpoint 压缩"原则（第 100/222 行），**没有定义会话级 canonical 历史的数据结构、schema 与读边界**。
2. **schema 层缺位**：`work_sessions` 只是容器元数据（无消息/上下文结构）；`interactions` 是展示/回放流（非 canonical Request IR）；`decision_traces` 是 turn 轨迹；**不存在"会话 canonical transcript"的表、列或读端口**。canonical 结构只有 run 级落点 `agent_runs.authoring_transcript`。
3. **实现层表现**：`JudgmentProtocol.new_transcript/4` 新 run 从 base + 当前输入 + 当前 scope 重建、不继承会话历史；`AgentRunHistory` 只是按 work/session/turn 解析 run 的读取边界，不喂上下文；压缩 `plan_maintenance` 作用 run transcript，才需要"更早作者回合"这种额外收紧（会话历史无对象）；VS-00L §16.1「单一 canonical 会话边界」名实不符（实现是 run 边界）。

**结论**：断链点 = **"会话级 canonical 历史"这一层在 B71 迁移时没有被创建/承接**（设计有、实现偏差）。本任务的阶段 1 补这一层，并在重构中复用既有设计资料与实现（见 §8.0）。

## 2. 范围与非目标

**阶段 1 范围（CP1，已实现）**：

1. **会话级 canonical authoring transcript 存储**：同 session 跨 turn 连续的消息序列（作者回合、assistant 工具调用、观察/校验、tentative 候选、作者裁决、checkpoint、应用通知与 scope），身份绑定 `session_id + work_id + workspace_id`；每条消息可追溯所属 run（`run_id` 引用，run 仍是执行段）。
2. **追加/合并边界**：每次 run 的成功/失败结果经 `AgentRunLog.commit_snapshot/2` 事务内追加到会话 transcript；现有完整前缀不可被改写（前缀不可变校验）；身份冲突/错绑拒绝；未知版本诚实拒绝（未发布，无 legacy 兼容分支）。
3. **恢复**：run 恢复/重启从会话 transcript 加载本 run 执行段；恢复幂等；加载失败保留旧状态、不伪造成功。
4. **旧存储迁移**：run 级私有 transcript 列随历史迁移退役（未发布原则：不迁移数据、不留加列→删列往返）；旧 `:session_transcript` 材料类型与旧装配链的退役属阶段 6，本阶段不动。
5. **测试与回归**：确定性机制测试（跨 run 追加、前缀校验、恢复幂等、身份/错绑、未知版本、空会话、并发 run 追加顺序）+ 现有全量门禁与既有确定性/页面批次回归（阶段 1 不改变行为，现有证据应保持）。

**非目标（由后续阶段承接，不在阶段 1 冒充）**：

- 每轮请求由会话历史派生（阶段 2）；
- 压缩作用域/触发改为会话历史（阶段 3）；
- 作者可见细条/回查/审计以会话为对象的投影调整（阶段 3–4）；
- 三类 Provider 投影一致性复核（阶段 4，契约族不变）；
- 旧 `:session_transcript` 材料与旧装配链退役（阶段 6）；
- 不改 provider 投影、工具目录、采纳门、作者安全边界、UI 行为。

## 3. 契约与不变量

- **Contract**：ADR-0035 决策 1/2/9；VS-00L §16.1/§16.6/§16.8/§16.12 落地说明（2026-11-08）；ADR-0033 §11 作用域落地边界（原则不变）。
- **Invariant**：
  1. canonical 消息**永久追加、不删改**；会话 transcript 的既有前缀不可变（新写入必须校验旧消息完整前缀与不可变身份）。
  2. 作者原话/artifact 字节保持（ADR-0033 既有不变量不变）。
  3. 恢复幂等：同一会话历史重复合并/恢复不产生重复消息或顺序漂移。
  4. 未知/损坏版本诚实拒绝，不猜测、不静默降级。
  5. 每条消息可追溯到真实 `run_id`；run 身份（work/session/workspace/parent turn）不可错绑。
  6. 阶段 1 不改变每轮请求投影 → 现有 I1/I2/I3/N-NARR 不变量与页面证据不得退步。
  7. 事务原子：run 状态、step、event、会话段头、消息、durable checkpoint 同生共死；广播只在提交后。

## 4. 边界

- 修改：`novel_application`（`AuthoringCheckpoint`、`AgentRunPersistence`、`AgentRunService` 恢复路径、`AuthoringReplay`、`AuthoringTranscript.checkpoint_version/0`）、`novel_persistence`（新增 `AuthoringSessionLog` + 两个 schema + 迁移；`AgentRunLog`、`AuthoringRunRecord`、`AuthorQuestionRepo`）。
- 不改：`novel_agent`（provider 投影/能力事实）、`novel_web`（Channel/TurnResult 投影）、前端、`novel_telemetry`、内存 flow 边界（`AgentRunFlows.AuthoringSession` 的 stage_state 契约与 error3 形状不变）。**`novel_common` 边界按阶段登记**：CP1 零改动；CP3/CP4 为 ADR-0035 落地修改了 `RequestIR`/`Compaction`（`473e1339` 拒绝仅含 turn_range 的 checkpoint、`a8bacecf`/`ae1c077a` 观察与压缩形状）并同步修订 VS-00L §16.2 正文，属 ADR-0035 §Contract 影响授权的「补齐覆盖 turn 范围落地」；Frozen 判据不变，变更记录见 VS-00L §16.2 与 §9。
- 迁移只按未发布原则：删除/替换旧列，不做历史兼容；只读历史证据保留在 `artifacts/`。

## 5. 消费者

- **阶段 1 真实消费者**：run 恢复/重启（`AgentRunService.recover_durable` → `AuthoringCheckpoint.restore/2`）与历史回查（`AuthoringReplay`/`TraceReplayService`）从会话存储读本 run 执行段；`AgentRunLog.commit_snapshot` 是唯一写入入口。不是"只建表/未来模块"。
- **阶段 2 第一消费者**：每轮 Provider 请求由会话 transcript 派生的判断/执行边界；
- **阶段 4 第二消费者**：审计/回查（Why/Replay）以"会话 canonical + run 引用"为对象；
- 阶段 1 自身无用户可见行为变化，消费者是内核边界而非 UI。

## 6. 证明与验收驱动

**Proof（阶段 1，CP1 已执行）**：

- 确定性机制测试：跨 run 追加顺序/前缀不可变/身份错绑拒绝/恢复幂等/未知版本拒绝/空会话/并发追加（`apps/novel_persistence/test/novel_persistence/authoring_session_log_test.exs`、`agent_run_authoring_transcript_test.exs`）；恢复/回查/隐私/压缩边界见 `authoring_checkpoint_test.exs`、`agent_run_runtime_test.exs`、`agent_run_result_commit_test.exs`、`agent_run_history_binding_test.exs`、`trace_replay_service_test.exs`、`auto_maintenance_test.exs`。
- 全量门禁：`mix compile --warnings-as-errors`（dev/test）、全量 `mix test`、`mix check`、`credo --strict`、`format`、`xref`、`arch_check`、`adr_trace`、模块规模、静态扫描（`bash scripts/ai_static_scan.sh --top 10`）。
- 不变量：I1/I2/I3、N-NARR、I-CACHE；既有确定性/真实页面批次回归（行为不变）。
- 阶段 1 **不**签署跨轮连续性/压缩/G6；真实页面多轮会话证据在阶段 2/3 后作为集成验收。

**行为不变判据（CP1）**：同一内存 transcript 经会话存储写入→恢复后，① 消息序列逐条相等（canonical key 归一化后）；② `run/system/tools/projection/base_refs/observation_refs/used_refs/call_ids` 与写入前相等；③ 三类 wire 投影（chat_completions / anthropic_messages / responses_api）JSON 逐字节相等；④ TurnResult/Interaction/事件投影不变；⑤ 全量测试与既有页面批次回归保持。DB schema 从「run 列」变为「会话两表」是唯一允许差异。

**Acceptance Driver**：阶段 1 为事实层改造，无用户可见入口变化；页面级验收由阶段 2 的真实 Tauri 多轮会话批次承担（外部自动化像用户一样多轮操作，不构造异常路径）。**产品代码不得新增验收感知逻辑**。

**Exploration**：不适用——本阶段是事实存储与恢复边界，不涉及模型作品知识获取/探索面同步；说明理由即可。

## 7. 阶段划分（ADR-0035 落地，CP1–CP6 登记）

CP 是可独立排期与验收的 checkpoint；状态统一在本任务维护（不拆独立任务文档，避免碎片与双状态源）。

| CP | 状态 | 范围/交付 | 验收 | 依赖 | 预计写域 |
|---|---|---|---|---|---|
| CP1 | done（2026-11-08 实现+测试+全量门禁；2026-11-09 真实页面证据 19/19 + 真实数据质量审计） | 会话级 canonical 历史：存储/身份/追加/前缀校验/恢复幂等/旧 run 级列退役 | 确定性机制测试 + 全量门禁 + 既有批次回归（行为不变） | ADR-0035 已批准 | `apps/novel_application`（AuthoringCheckpoint/AgentRunPersistence/AgentRunService/AuthoringReplay）、`apps/novel_persistence`（AuthoringSessionLog/schema/migration/AgentRunLog） |
| CP2 | done（判断与专业入口回归，真实多轮报文见 §12） | 每轮请求由会话派生，窗口压力时由 checkpoint 投影替代更早历史 | 跨轮作者原话、观察来源、当前 scope 及当前执行段独立写回 | CP1 | `apps/novel_application`（会话请求视图、判断及专业入口） |
| CP3 | done（确定性机制、真实 Tauri/Strata、事务回归见 §12） | 会话级压缩、自动维护安全点、作者细条与回查 | 闭合交换、精确覆盖、原序、失败静默重试及幂等 | CP2 | `apps/novel_application`（TranscriptCompaction/AgentRunServer/ContextPressure）、`novel_common`（现有 RequestIR） |
| CP4 | done（统一读快照、三类投影逐字节回归及真实回查） | 三类投影、恢复幂等、会话级审计与回查 | 段编解码、坏段拒绝、原生页面及原生报文 | CP2、CP3 | `apps/novel_application`、`apps/novel_persistence`、现有验收脚本 |
| CP5 | done（交错 C5/C6 与重启/故障恢复各有实模页面证据。历史 C9 整改由 B86 跟踪） | 真实页面多轮会话综合验收 + G6 取证 | 页面、机制、实模分别核对，批次覆盖见 §12 | CP2–CP4 | `scripts/`（验收驱动）、`artifacts/`（证据） |
| CP6 | done（旧来源、旧列及验收消费者已迁移，AU09 质量入口 6/6，整仓门禁见 §12） | 旧 `:session_transcript`、旧装配链与旧 run 级语义退役 | 删除后全量门禁、活消费者搜索、产品页请求与隔离证据 | CP5 | `apps/novel_application`、`apps/novel_persistence`、现有 AU09 验收 |

### 7.1 相关任务与承接关系（登记全）

| 任务 | 关系 | 当前状态/依赖 |
|---|---|---|
| [B71](B71-provider-message-fidelity.md) | 上游契约与历史证据；**G6 取证移交 B81 CP5**；B71 CP5 收口依赖 G 切片/实模凭证 | CP5 仍 doing |
| [B82](B82-b71-golden-slice-evidence.md) | G2/G3/G5 与 Responses/Anthropic 实模补证；与 B81 互补不重复（G6 不在 B82） | doing（G2 页面+技术核验通过；G3 判据就绪；G5 与 Responses/Anthropic 实模开放） |
| [B83](B83-vendor-stream-options-matrix.md) | `stream_options.include_usage` 矩阵；与 CP2/CP4 的 usage/能力事实相关但不阻塞 | blocked（凭证） |
| [B84](B84-web-slow-tests-and-arch-debt.md) | web 慢测试/测试债务；与 B81 并行，写域在测试前置层 | todo |
| [B78](B78-module-size-debt.md) | 大模块拆分；CP1 未改 `agent_run_server.ex`（内存流程不变），同文件冲突降低 | 待 B71 收口 |
| [B80](B80-system-capability-cleanup.md) | 能力图谱/清理（done）；B81 实现后按 00f §6 维护规则同步 | done |
| [B79](B79-work-import-and-analysis.md) | 并行独立功能；与 B81 无同文件冲突 | 待启动 |
| [bidirectional-gaps-optimization](bidirectional-gaps-optimization.md) | 双向沟通历史计划；E2 已重构 | 见原计划 |

### 7.2 排期与写域协调

- CP1 已完成；CP2 依赖 CP1；CP3/CP4 依赖 CP2；CP5/CP6 依赖前序。
- 与 B78 的同文件冲突：CP1 未改 `agent_run_server.ex`（只改持久化/恢复边界），冲突面显著小于原估；**CP2 会再次触碰该文件，需协调顺序**。
- **B78 冲突面盘点（2026-11-09 只读）**：CP2 拟定改动与 B78 拆分目标重叠文件——`agent_run_server.ex`（3499 行，B78 P1：状态机/命令处理/结果提交/恢复/预算拆分；CP2 需改会话历史加载、`maybe_auto_maintain`/压缩作用域、stage_state 语义）、`judgment_protocol.ex`（1435 行，B78 P3；CP2 需改 `new_transcript` 接受会话历史）、`dialogue_planning_service.ex`（3200 行，B78 P1；CP2 需改 `judgment_protocol_input` 传入会话历史）、`turn_execution_service.ex`（3059 行，B78 P1；CP2 恢复/请求路径可能改）。**顺序建议（待裁决）**：先 CP2 再 B78——B78 的验收前提是「行为不变 + 全量测试为基线」，而 CP2 变更行为；先拆分会让 CP2 在新结构上再改一次并增加两次回归；先 CP2 则 B78 可把 CP2 新代码按职责一次搬移。反方向若必须先 B78：至少完成 `agent_run_server.ex` 首个拆分后 CP2 才开工，且 CP2 改动落在拆分后的新模块。
- **CP2 修改预算**：`agent_run_server.ex` 受 module-size ratchet 限制（baseline max 3471 + 允许增量 174 = 3645，当前 3499，余量约 146 行）；CP2 的会话历史加载/组装应放进新 application 模块（如会话历史视图/组装器）而非继续堆入该文件，既满足 ratchet 也符合 SRP。
- 与 B84 并行无冲突（测试前置层）；与 B82/B83 无写域冲突（验收/矩阵脚本与 artifacts）。
- **2026-11-12 更新**：CP2–CP6 已全部实现（§7/§12），§7.2 的「先 CP2 再 B78」顺序裁决已随 CP2 完成而生效——B78 可在当前结构上按「一次一个文件、独立 refactor commit」排期；`agent_run_server.ex` 等文件的 ratchet 基线未被净增长（§12 门禁记录）。

### 7.3 上下游、前置与后置任务（登记全）

| 关系 | 任务/资料 | 依赖性质与当前状态 |
|---|---|---|
| **上游（依据/输入）** | ADR-0035（Accepted，2026-11-08） | 决策依据；已完成，是开工前提 |
| 上游 | 产品级偏差诊断 `docs/design/notes/2026-11-08-session-level-product-deviation.md` | 问题依据（P0-1/P0-2/P1-1）；只读输入 |
| 上游 | VS-00L §16.1/§16.6/§16.8/§16.12/§16.16/§17/§18.8、ADR-0033（§11） | 契约依据（Frozen 判据不变）；已完成 |
| 上游 | [B71](B71-provider-message-fidelity.md) | 历史证据与 Request IR 契约族；G6 已移交 B81 CP5 |
| 上游 | [B80](B80-system-capability-cleanup.md) | 能力图谱/清理（done），提供实现态现状与 00f living 文档 |
| 上游 | 旧 schema/数据（`interactions`/`decision_traces`/`work_sessions`） | 设计资料与历史语义来源（不重建第二套语义，见 §8.0/§8.1 存在性审核） |
| **前置（开工/阶段条件）** | ADR-0035 已批准；门禁基线绿（2026-11-08 实测 2387+ tests 0 failures） | 已满足 |
| 前置 | 与 [B78](B78-module-size-debt.md) 的同文件顺序协调 | CP1 未触碰该文件；CP2 前需再裁决 |
| **后置（依赖 B81 产出）** | [B71](B71-provider-message-fidelity.md) CP5 最终收口 | 强依赖：CP5 需 B81 CP5（G6 取证）+ B82 证据 |
| 后置 | [B79](B79-work-import-and-analysis.md) | 条件依赖：如导入后需要跨轮会话续写，则依赖 CP2 |
| 后置（由 CP 覆盖，不单列任务） | 跨轮义务/D8 验证、会话级审计回查、旧 UI/装配链退役、细条/回查适配 | CP2/CP4/CP6/CP3 的验收项 |
| 无依赖 | [B83](B83-vendor-stream-options-matrix.md)、[B82](B82-b71-golden-slice-evidence.md)、[B84](B84-web-slow-tests-and-arch-debt.md) | 与 B81 无写域交集 |

### 7.4 契约/ADR 实现目标 → 任务映射（登记全）

> 目的：确认 ADR-0035、VS-00L、ADR-0033 的**实现目标**没有遗漏任务承接。已实现项标注证据；待产品裁决/低优先项显式登记为"未排期/待裁决"，不冒充已完成。

#### A. ADR-0035（Accepted，2026-11-08）

| 实现目标 | 承接任务 | 状态/说明 |
|---|---|---|
| 决策 1–2：session 为上下文主体、run 为执行段 | B81 CP1（事实源）+ CP2（请求派生） | **done**（CP1/CP2；证据见 §7/§12） |
| 决策 3：每轮请求由会话派生（窗口压力 checkpoint 投影） | B81 CP2 | **done**（CP2） |
| 决策 4–5：压缩作用域会话历史 + 压缩为上下文管理机制 | B81 CP3 | **done**（CP3） |
| 决策 6：事实材料经工具按需读取（不改） | 既有工具/探索链（B71 历史实现） | 已实现，无新任务 |
| 决策 7：保留 ADR-0033 契约族 | B81 CP1–CP4 的边界约束 | **CP1 零改动**；CP3/CP4 按 ADR-0035 落地修改 `RequestIR`/`Compaction` 与 VS-00L §16.2（已登记变更记录，见 §4/§9） |
| 决策 8：审计/回查以会话为对象 | B81 CP4 | **done**（CP4） |
| 决策 9：旧语义处置（未发布不兼容） | B81 CP6（旧材料退役）；CP1 已退役 run 级私有列 | **done**（CP1/CP6） |
| 决策 10：不隐式压缩 | B81 CP3 验收约束 + VS-00L 既有契约 | 约束 |
| 迁移 6 阶段 | B81 CP1–CP6 | **done**（CP1–CP6） |
| Contract 影响：VS-00L 落地说明修订 | 2026-11-08 已补 §16.1/§16.6/§16.12/§16.16/§17/§18.8 | done（§16.6/§16.12 为本轮复核补齐） |
| Umbrella 边界影响（application/persistence 等） | B81 CP1–CP6 写域 | **done**（CP1 见 §8.1；CP3/CP4 的 `novel_common` 修改见 §4/§9） |
| UI/Trace/Replay 影响 | B81 CP3/CP4 | **done**（CP3/CP4） |
| 垂直切面证明（机制/页面/实模分层） | B81 CP5；G6 移交 CP5 | **done**（CP5；证据见 §12，已知缺口见 §9） |
| enforcement_gaps：arch_check 边界规则 | B81 CP1（基础）/CP4（细化） | 评估结论（2026-11-12 复核维持）：无需新增规则——新存储模块仅被 application 引用，现有依赖方向/编译期约束与 `@web_forbidden` 已覆盖；不引入「会话 canonical 唯一入口」正向 allowlist（YAGNI，现有测试已锁定唯一写入口） |
| 旧 `:session_transcript` 退役范围核对 | B81 CP6 | **done**（CP6；生产代码零残留，设计/验收资产残留已于 2026-11-12 修复） |

#### B. VS-00L（Frozen；ADR-0035 落地说明修订后）

| 未实现/未验目标（§17/§16.x） | 承接任务 | 状态/说明 |
|---|---|---|
| §16.6 独立计划/使命的同一会话边界（会话级落地） | B81 CP2 | 落地说明已补；实现 **done**（CP2） |
| §16.8 canonical 存储身份/前缀/事务提交（会话级落地） | B81 CP1 | **已实现**（`AuthoringSessionLog` 唯一存储边界 + `AgentRunLog.commit_snapshot` 单一事务） |
| §16.12 transcript 持久化身份/恢复（会话级落地） | B81 CP1 | **已实现**（段头+消息存储/恢复；run 级列退役） |
| 压缩自动维护 AX（§16.16，A3 未闭环） | B81 CP3（作用域/触发）+ CP5（真实多轮页面取证） | **done**（CP3/CP5；真实页面批次见 §12，C9 缺口归 B86） |
| G6 压缩后真实请求 | B81 CP5 | **done**（CP5，`b81-c7-c8-03` C1–C11）；不再构造单 run/异常路径 |
| 会话级 canonical 上下文（ADR-0035） | B81 CP1–CP6 | **done**（CP1–CP6） |
| 真实 Responses/Anthropic 实模（含相邻 role 服务端合并、cache 行为） | B82 | todo（需官方凭证） |
| R1 剩余：真实 route/原生 body 回归 | B82（真实输入补证） | 部分机制证据已在 B71 |
| I-CACHE 独立输入/多投影（真实生产输入） | B82（真实输入）+ B81 CP4（投影一致性） | 机制/CI 已有；CP4 投影一致性 **done** |
| CP5 最终收口 | B71 CP5（依赖 B81 CP5 + B82） | doing；B71 保留状态真源 |
| 显式压缩的**作者可见前端入口**（§16.17 设计缺口） | **无实现任务；待作者产品设计授权** | 显式登记为未授权/待裁决 |
| 作者可见 displayName 未闭环低优先 | 无独立任务；低优先待排期 | 显式登记 |
| DecisionTrace 有限模式事件层（暂缓） | 无独立任务；随未来事件语义任务 | 显式登记（暂缓） |
| 有限模式持久事实（2026-11-06 裁决 D） | 已实现（B71 历史） | 无新任务 |

#### C. ADR-0033（Accepted；§11 作用域落地边界）

| 实现目标/未闭环项 | 承接任务 | 状态/说明 |
|---|---|---|
| 决策 1–7 原则（唯一事实源/原生多轮/最小 Base/作者主权/投影/显式压缩/回放） | 已实现（B71 历史）；作用域按 ADR-0035 落地 | **CP1–CP6 全部落地** |
| §11 作用域落地边界 | B81 CP1–CP6 | **done**（CP1–CP6） |
| CP3b 实模协议层 | 历史 e79032cd PASS；完整 CP4b-2 实模行为/缓存/usage → B82 | 已实现（协议层）；实模行为待 B82 |
| G6 压缩后真实请求 | B81 CP5 | **done**（CP5，见 §12） |
| CP5 最终收口 | B71 CP5 | doing |
| 压缩前端设计授权（状态行未闭环项） | **无实现任务；待作者设计授权** | 与 VS-00L §16.17 同一项 |
| G7/G8（动态 scope/恢复后） | 已实现（B71 CP3c done 2026-11-01） | 无新任务 |

## 8. 阶段 1：设计与实施（CP1）

### 8.0 彻底重构 + 复用设计资料与实现（原则）

本任务按 ADR-0035 做**作用域级重构**（run → session），不是抛弃重写：能复用的设计语义与实现边界全部复用，只替换"事实源层级与存储/派生边界"。

**复用设计资料**：

- `01-user-llm-workbench-interaction-model.md` §3.3 会话结构合同组合（语义参照：每 turn 结构 = 作者意图/写作坐标/材料与省略/观察证据/权限/输出类型）；
- VS-00L §16.1/§16.2/§16.6/§16.8/§16.12/第 100/222 行（canonical 不删改、作者原话与 artifact 字节、显式 checkpoint、长会话压缩）；
- ADR-0033 Request IR 契约族与三类投影（不变）；
- 旧 `interactions`/`decision_traces` 的历史语义（跨轮原文关联、turn 决策轨迹、回放定位）作为"会话历史内容"的语义来源，不重建第二套语义；
- UI 46/47 细条/文案与作者安全要求（阶段 3 复用）。

**复用实现（不重写）**：

- `AuthoringTranscript`：消息/工具调用/观察/校验/候选/checkpoint 的结构与合并逻辑（CP1 只新增 `checkpoint_version/0` 公开结构 codec 版本）；
- `AuthoringCheckpoint`：身份/版本/可回读校验边界（CP1 改造为会话段读写边界，语义复用、实现收敛为一份）；
- `TranscriptCompaction` 的 `covers/source_refs/versions/omissions/summary` 派生与幂等（CP1 不改）；
- `AgentRunPersistence` 的 durable checkpoint 提交/恢复语义（CP1 只改 canonical 落点）；
- Request IR 三类投影与能力事实派生（不变）；
- `AgentRunHistory`/`WorkSessionRepo`/`Interactions`/`DecisionTrace` 的读取与定位边界（会话历史语义来源）；
- 既有确定性测试/验收基线（阶段 1 行为不变，全部回归复用）。

**替换/新增**：

- 新增会话级 canonical transcript 的存储、身份、追加/恢复读端口（承接旧历史语义，canonical 形态）；
- 改造 `new_transcript`/`AgentRunServer` 合并路径为"会话追加"（run 仍为执行段；CP2 才改请求派生）；
- 压缩作用域改为会话历史（阶段 3）；
- 旧 run 级私有 transcript 列在迁移后退役（不做历史兼容）。

**退役（阶段 6）**：旧 `:session_transcript` 材料类型与旧装配链（`ContextAssembler`/`DialoguePlanningService` 旧路径）、未被复用的旧摘要路径；退役前逐项核对消费者。

**旧表处置基线**：`work_sessions` 保留为会话身份容器（不新建第二套 session 语义；CP1 未改其结构）；`interactions` 保留为展示/回放；`decision_traces` 保留为 turn 轨迹/审计；新增会话 canonical 存储（两表，见 §8.1）。

### 8.1 CP1 实施设计（2026-11-08 落地，已实现）

> 本节是开工前复核（2026-11-08 两位只读审计 + Lead 架构裁决）后的落地设计；实现与本文一致，代码为最终事实源。

#### 8.1.1 红线：新建实体存在性审核（逐项）

| 拟引入 | 项目中已存在 | 结论 |
|---|---|---|
| 会话身份容器 | `work_sessions`（WorkSession schema / WorkSessionRepo / WorkSessionService）；run 的 `session_id` 即其 id | **复用**；不新建 session 身份、不改 work_sessions 结构 |
| 会话级 canonical 存储 | 无等价物。`interactions`（展示/retention，content 是 TurnResult 形状）、`decision_traces`（turn 决策轨迹）、`agent_runs.authoring_transcript`（run 级 canonical）、`long_run_tasks.checkpoint_data`（只存引用） | **新增 2 张表**（消息行 + run 段头行），挂既有 session 身份；不硬套 interactions（会造第二套语义，违 ADR-0035 §7） |
| canonical 消息结构 | `NovelCommon.RequestIR` message/block；`AuthoringTranscript` 组装器 | **复用** |
| 会话/run 读写边界 | `AuthoringCheckpoint`（原 run 私有 checkpoint 读写边界）、`AgentRunPersistence`（提交投影）、`AgentRunLog.commit_snapshot`（唯一事务边界） | **改造现有模块**，不新建第二个边界模块 |
| 身份/前缀/版本/可回读校验 | `AuthoringCheckpoint.validate_identity`（application）与 `AgentRunRecord.changeset`（persistence）曾是两套并行实现 | **收敛为唯一实现**：application `AuthoringCheckpoint` 负责语义校验，persistence `AuthoringSessionLog` 负责存储壳/身份/前缀，旧两套重复实现随列删除退场 |
| JSON 归一化 | `AgentRunPersistence.json_safe`、`AuthoringCheckpoint.json_roundtrip` | **复用**（真实落库形状 = Jason encode/decode 后） |
| 会话历史读取/定位 | `AgentRunHistory`、`WorkSessionRepo`、`WorkSessionService` | **复用**；新增 `AuthoringSessionLog.fetch_run_segment/1` 作为 run 执行段端口 |
| 迁移/schema 演进 | 39 个迁移、SQLite、未发布无兼容原则 | **复用**既有迁移风格；按未发布原则删除历史加列迁移，避免"先加后删"往返 |
| 并发/顺序控制 | 无既有乐观锁；SQLite 单写者 + busy_timeout | 新增 DB UNIQUE + `mode: :immediate` 事务串行化（不引入新锁框架） |
| 压缩/检查点 | `TranscriptCompaction`、`CompactionRecord`、`RequestIR.Compaction` | CP1 **不改压缩语义**，只改持久化落点 |
| 恢复幂等 | `AgentRunService.recover_*`、`AuthoringCheckpoint.restore` | **改造**，不新建恢复框架 |

#### 8.1.2 数据模型（新增 2 表；work_sessions 不变）

`authoring_session_messages`（会话 canonical 消息流，append-only）：

- `id` binary_id PK；`workspace_id`/`work_id`/`session_id`/`run_id` string（身份三元组 + 执行段归因）
- `sequence` 会话内全局序号（从 1）；`run_sequence` run 内序号（从 1）
- `role` 冗余列；`message` JSON（RequestIR 消息真实落库形状）；`format_version` = `authoring-session-message/v1`
- UNIQUE(`session_id`, `sequence`)、UNIQUE(`run_id`, `run_sequence`)；索引(`session_id`)、(`workspace_id`,`work_id`)

`authoring_run_segments`（run 执行段头；不存消息）：

- `run_id` string PK；`workspace_id`/`work_id`/`session_id`/`parent_turn_ref`（五元组身份列）
- `header` JSON：`version`（`authoring-run-segment/v1`）+ `run`/`system`/`tools`/`projection`/`base_refs`/`observation_refs`/`used_refs`/`call_ids`（与旧 run 级 checkpoint 的 9 键结构对齐）
- `message_count`、`first_sequence`、`last_sequence`、`format_version`

身份策略：会话身份复用 `work_sessions`，但存储层**不建 FK**——与既有 `agent_runs.session_id`（string、无 FK）保持一致，避免测试/直调路径（`session_#{turn_id}` 兜底）被强约束打断；身份完整性由 `(workspace_id, work_id, session_id)` 三元组 + 段头/消息归因校验保证。

#### 8.1.3 写入语义（唯一事务边界 `AgentRunLog.commit_snapshot/2`）

- `AgentRunPersistence.snapshot/4` 增加 `authoring_segment`：由 `AuthoringCheckpoint.encode_segment_for_write/2` 产出（JSON 真实形状 + 完整 IR 可回读 + 不可变身份校验）；transcript 为 nil 时为 nil。
- `AgentRunLog.commit_snapshot/2` 事务顺序：upsert run → `AuthoringSessionLog.append_run/2`（会话消息/段头）→ 校验 steps/events 关联 → 写 steps/events → 写 durable checkpoint（校验段引用）→ 返回；任一失败回滚全部。
- `append_run/2` 算法：读该 run 已存消息 → 校验已存是新列表前缀（更短=回退拒绝、内容不同=前缀冲突）→ 追加新消息（`run_sequence` 接续、`sequence` 取会话 max+1）→ upsert 段头（身份不可改写）。幂等：同列表重复提交不产生新行。
- 并发：`commit_snapshot` 以 `mode: :immediate` 开启 SQLite 事务（单写者串行）；DB 唯一索引保证顺序无空洞、无重复。嵌套在调用方事务内时由调用方事务模式决定。
- 作者问题交付/回答两条直接调用 `AgentRunLog.commit_snapshot` 的路径（`AuthorQuestionRepo`）已透传 `authoring_segment`，不丢会话追加。

#### 8.1.4 读取/恢复语义（`AuthoringCheckpoint` 改造）

- `restore(record, checkpoint_data)`：读本 run 段头+消息 → 组装 transcript（9 键）→ `AuthoringTranscript.restore` 结构/IR 校验 → 五元组身份校验 → `{:ok, transcript, :session_segment}`；无段 → `{:ok, nil, :none}`。
- 读取端与写入端对称校验：`AuthoringSessionLog.fetch_run_segment/1` 先校验段头 `version` 与 9 键 shape（未知版本 `:authoring_segment_version_unsupported`、损坏形状 `:authoring_segment_shape_invalid`），再校验消息数量一致；损坏段头不会静默降级成空 refs 或缺键结构（2026-11-08 二审发现并修复，负例见 `authoring_checkpoint_test.exs`）。
- durable checkpoint：`agent_run.authoring_segment_ref` = `%{"run_id", "version" => "authoring-run-segment/v1"}`；引用缺失/错绑/版本错、段存在而引用缺失 → fail-closed（不回退旧内嵌副本）；`checkpoint_version`（durable header 版本）保持 3。有会话段时 task checkpoint 缺版本不阻断（段是唯一 canonical 真源，task 只核对引用），该组合由测试锁定。
- 失败语义与旧实现一致：恢复失败只报告 `authoring_history.status`/`authoring_transcript_error`，不重建 stage_state、不伪造成功。
- 写入边界：`encode_segment_for_write/2` + `validate_segment/2` 取代旧 `encode_for_write/2` + `validate_for_write/2`；不可 JSON 表示的值返回 error 且不泄漏内容。

#### 8.1.5 迁移与退役

- 新增 `20261108000001_create_authoring_session_canonical.exs`（两表 + 索引）。
- 旧 `20261102000001_add_authoring_transcript_to_agent_runs.exs` 按未发布原则**删除**（仓库不再有"先加列再删列"的迁移往返）；`agent_runs` 从建表起就没有该列。本地 dev 库若已应用旧迁移，残留列不再被 schema 映射，无害；`mix ecto.reset` 后彻底一致。
- `AgentRunRecord` 删除 `authoring_transcript` 字段与四类旧校验（规范/身份/前缀/拒绝清空 → 语义收敛到 `AuthoringSessionLog`）。
- `AgentRunPersistence` 删除 run 私有 checkpoint 编码；`AuthoringReplay` 改为会话段回查（错误面字符串 `"authoring_transcript"` 保留，API 面不变）。

#### 8.1.6 CP1 测试与验证结果（2026-11-08）

- 新增/改造测试：`authoring_session_log_test.exs`（跨 run 顺序/并发/幂等/未知版本/空会话/前缀/身份/段一致性/事务原子）；`agent_run_authoring_transcript_test.exs`（会话级前缀、身份、事务原子、段引用 fail-closed）；`authoring_checkpoint_test.exs`（段读写/S1 三投影端到端/不可 JSON 拒绝）；`agent_run_runtime_test.exs`（恢复/压缩/隐私/失败保留/会话存储回查）；`agent_run_result_commit_test.exs`（提交原子/回滚/隐私）；`auto_maintenance_test.exs`、`agent_run_compaction_event_test.exs`、`agent_run_history_binding_test.exs`、`trace_replay_service_test.exs`、`history_read_boundary_test.exs`、两个 flow 测试、web 两个 channel 测试。
- 验证（2026-11-08 最终树）：`MIX_ENV=test mix check` EXIT=0（全量 `compile --warnings-as-errors --force`、codegen enums/author_visible、enum lint、xref 无环、全量测试 **3110 tests / 0 failures**、arch_check、adr_trace 32/32、I-CACHE）；`mix credo --strict` no issues；`mix format --check-formatted` 通过；`node scripts/check_module_size.mjs --check` 通过；`bash scripts/ai_static_scan.sh --top 10` 20 passed / 1 failed（唯一 fail 为既有 gitleaks 6 项处置，touched files 0 findings）；I1/I2/I3/N-NARR 与 I-CACHE 全 PASS（静态扫描内嵌运行）。
- 实现中由并行只读审计发现并修复的缺陷：迁移主键类型（messages.id）、段表复合主键、段行身份映射、`call_ids` 缺失导致段读写全失败、读取端段头 version/shape 未校验（写入/读取不对称）；均已回归（含读取端 fail-closed 负例 3 例）。
- 门禁脚本缺陷修复：`scripts/task_done_check.mjs` 的 UI 证据判定把测试文件（路径含 workspace/ui/copy 等关键词）误判为 UI 变更，迫使无关后端 slice 需要 Tauri 页面证据或阻塞收口——修复为「测试文件不产生 UI 证据需求」（排除 `_test.exs`、`/test/`、`.test.*`），并生成 task-done manifest 验证通过；该修复单独提交（`fix(gate)`）。
- **页面回归证据（2026-11-09 补验，CP1 收口缺口修复）**：`bash scripts/native_b71_batch.sh cp1-regression-02` **PASS 19/19**（真实 Tauri 原生窗口 + AX 外部驱动，`git_head=9242751e`；证据 `artifacts/slice-verify/b71-first-consumer-tauri-native-cp1-regression-02/summary.json`，含 `request_messages_keep_strict_prefix`、`every_observation_links_original_tool_call`、`native_call_*` 等全判据）。**首轮 native 批次 FAIL 的真实原因**：B71 证据工具链仍在读 CP1 已退役的 run 级私有列（`authoring_history: 私有 transcript 缺失`）——**CP1 删列的消费者清单遗漏了 `scripts/lib/native_ui/*` 验收证据读取器**（上轮只核对了 `apps/` 与 `docs/` 生产者/消费者）。已修复：证据读取改为会话级执行段（`authoring_run_segments` 段头 + `authoring_session_messages` 消息行 + `authoring_segment_ref`），自动维护证据与 driver 同步；脚本测试夹具全部适配并复跑绿（history 26/26、auto-maintenance 11/11、native_b71 35/35、pending 32/32）。
- **native 页面批次复跑尝试（2026-11-09，连续 3 次同因失败）**：first-consumer 重跑（cp1-regression-04/05）与第二 journey 批次（cp1-regression-03）均失败于窗口激活（`OwnershipError: activation_unconfirmed`、`could not create image from window`、`external_driver_failed`），driver 未开始业务驱动；凌晨窗口/屏幕环境不可用，非代码回归。19/19 PASS（cp1-regression-02，环境正常窗口期）仍为正式证据；**连续同因失败后停止重试**，待窗口服务恢复（例如登录会话活跃时）再补，不重跑换分。
- **第二页面批次（2026-11-09，环境失败不代签）**：`B71_SLICE=b71-authoring-transcript bash scripts/native_b71_batch.sh cp1-regression-03` 失败于 native 窗口激活（`OwnershipError: activation_unconfirmed`、`could not create image from window`、`driver_idle_timeout`）——**driver 未开始业务驱动**，属 macOS 窗口/屏幕环境限制而非产品回归；该 journey 页面证据未取得，如实登记不代签。first-consumer native 19/19 仍为 CP1 正式页面证据。
- **旧语义残留审计（2026-11-09 全仓）**：`scripts/` 生产代码与脚本测试夹具已无 `agent_runs.authoring_transcript` 读取（`authoring_run_evidence.test.mjs` 夹具同步适配后，`scripts/lib/native_ui/*.test.mjs` **31 文件 619 tests 全绿**）；`target/` 下命中为 gitignore 的构建产物旧副本，`tasks/`/`docs/` 中的旧列描述为历史记录，均非运行时代码。此审计补上 §9 登记的「全仓核对」漏项。
- **browser driver 既有漂移（与 CP1 无关，已修）**：`frontend/slice-verify/external-ui-driver.mjs` 的 `chapterFullReadAuthorFeedback` 仍按 `section[aria-label="推理"]` 读取作者可见叙事，而该 landmark 已在 46 §9.5 移除以避免读屏重复区域（`WorkspaceChat.tsx:919`）→ 页面实际渲染正确但 driver 断言失败。已改用当前 UI 契约 `[aria-label="本轮创作过程"]` + `p[data-tone="explore"]`（区域缺失时空结果让断言诚实失败，不退回 body 以免误判 developer 面）。browser 批次复验本轮受 macOS `ERR_NETWORK_IO_SUSPENDED` 环境错误影响，正式页面证据以 native PASS 为准。
- 模块规模：新增测试文件均低于 test outlier_floor（800）；`agent_run_runtime_test.exs` 因 CP1 断言迁移增长超过 ratchet 允许增量，把会话 canonical 读取/播种 helper 提取到 `test_helper.exs` 的 `TestAgenticLoopFixtures`（同时消除 5 个测试文件的重复 helper），行数回落到上限内，未做机械压缩。

**CP1 真实数据质量审计（2026-11-09，只读）**：对 native 页面批次（cp1-regression-02）DB 逐项核对——会话消息 `sequence` 连续 1..10、`run_sequence` 与之一致、段头 `message_count=10/first=1/last=10`；段头 9 键齐全且 `run` 五元组与 `agent_runs` 行一致；`base_refs` 与 application_base 消息 `source_refs` 相等、`observation_refs` 与 tool observation `source_refs` 相等、`call_ids` 与 assistant tool_call 顺序相等；作者原话逐字保留且 `provenance=author`。未发现数据一致性问题。（真实跨 run 会话数据仍待 CP2/CP5 取证——当前真实批次均为单 turn run，跨 run 追加由机制测试覆盖。）

**CP1 完成度结论（2026-11-09，可复核）**：CP1 交付 5 项全部有实现位置、测试与证据——① 会话级存储（两表 + 单一迁移）；② 唯一写入事务与并发串行化；③ application 会话段读写边界；④ 恢复/回查/durable 段引用迁移；⑤ 旧 run 私有列按未发布原则退役（全仓 grep 清零，含 scripts/ 验收工具链）。验证矩阵：全量 `mix check` **3110 tests / 0 failures**、credo/format/xref/arch/adr 32/32/module-size、I1/I2/I3/N-NARR/I-CACHE 全 PASS、静态扫描 20/1（仅既有 gitleaks 处置，touched 0）、native 真实页面批次 **19/19 PASS**、脚本证据资产 **619 tests 全绿**。**CP1 的边界**：不改变请求派生（CP2）、不改变压缩作用域（CP3）、不退役旧 `:session_transcript` 材料（CP6）；这些未实现前不代签。

### 8.2 行为不变判据（CP1 冻结）

见 §6「行为不变判据（CP1）」；判定面 = 请求 IR/三 wire 投影/TurnResult/Interaction/事件 + 全量测试；DB schema 变化为唯一允许差异。

### 8.3 软件工程原则审计（2026-11-08，SOLID / DRY / KISS / YAGNI / SoC）

> 目的：把「实现符合软件设计基本原则」作为可复核结论，而非口号。审计对象=CP1 新增/改造的
> application 与 persistence 边界；每行给出对照与验证方式。

| 原则 | CP1 对照 | 结论/证据 |
|---|---|---|
| SRP 单一职责 | `AuthoringSessionLog`=会话 canonical 存储边界（写入/读取/校验同属一个变化原因：存储契约）；`AuthoringCheckpoint`=application 读写边界（编码/恢复/段引用）；`AgentRunPersistence`=提交投影；`AgentRunLog`=唯一事务编排。职责边界与写域见 §8.1.3/§8.1.4 | 满足；模块均 <500 行（存储 440 / 边界 270） |
| OCP 开闭 | 段头 data 键契约单一来源：`AuthoringSessionLog.header_data_keys/0`；application 构造/解析段头只消费该契约，新增 data 键只改持久层契约；`AuthoringTranscript` 结构与段头契约不一致时 `:authoring_segment_key_contract_mismatch` fail-closed（不静默丢键） | 满足；键漂移有机械防护 |
| LSP 里氏替换 | `restore/2` 统一返回 `{:ok, transcript \| nil, :session_segment \| :none} \| {:partial, reason} \| {:error, reason}`，有段/无段形状一致；`append_run/2` 的 nil 与 segment 分支同语义（nil=无历史，不写行） | 满足；旧调用方（AgentRunService/AuthoringReplay）不改契约即可工作 |
| ISP 接口隔离 | 公开 API 均单一目的且各有消费者：`append_run/2`（AgentRunLog）、`fetch_run_segment/1`（AuthoringCheckpoint）、`segment_present?/1`（AgentRunLog）、`segment_format_version/0`、`header_data_keys/0`（AuthoringCheckpoint）；`AuthoringCheckpoint` 的 encode/validate/restore/ref 各有消费者。**删除无消费者 `message_format_version/0`** | 满足；无「为未来预留」的空接口 |
| DIP 依赖倒置 | 方向由 umbrella 编译期强制（application → persistence）；存储细节（Repo/Ecto/JSON 形状/事务模式）封装在 persistence，application 只消费契约函数；未引入 behaviour（项目一致风格，避免 YAGNI 反向过度抽象） | 满足；`mix compile` 与 arch_check 强制方向 |
| LoD 迪米特法则 | application 不直接触碰 Repo/schema；run 读取只经 `fetch_run_segment/1`；身份校验只比较五元组，不深入存储行内部；record 在 restore/en/validate 入口 normalize 一次后传递，避免重复递归转换 | 满足；本轮收敛了重复 normalize |
| CRP 合成复用 | 无继承；用组合：`AgentRunLog` 组合 `AuthoringSessionLog`，`AgentRunPersistence` 组合 `AuthoringCheckpoint`，`AgentRunServer` 组合内存 `AuthoringSession` | 满足 |
| DRY | 身份/前缀/版本校验语义收敛为**唯一实现**（旧 application/persistence 两套并行校验随列退役）；段头键单一来源；测试 helper 提取到 `test_helper.exs` 共享 fixtures（消除 5 文件重复）；`run_id`/`ref` 重复取值收敛 | 满足；残留重复仅为「跨层防御性校验」（application 语义 vs persistence 存储壳），属有意纵深 |
| KISS | 不引入新锁框架/FK/额外抽象层；段头只存执行段配置与 refs、不复制消息；同义分支合并；存储追加算法为 5 步顺序校验 | 满足 |
| YAGNI | 删除无消费者 API；不预建 CP2 请求派生抽象；`fetch_session_messages/1` 的消费者是 CP1 机制测试且为 CP2 声明的读端口（B81 §2 范围内），moduledoc 已注明，不是「未来模块」 | 满足（有意保留项已登记理由） |
| SoC 关注点分离 | application（编排/语义校验）/persistence（存储/事务）/web（投影）分层不变；CP1 未触碰 UI/agent 投影/作者安全面 | 满足；`novel_web` 对持久层零直接依赖（arch_check 验证） |
| 抽象与封装 | 段头 JSON 形状与错误原子文档化；application 经契约函数访问存储；错误 fail-closed 且不泄漏内容（不可 JSON 表示值不泄漏 marker） | 满足；负例覆盖 |

> 审计中确认的**既有例外**（非 CP1 引入，不扩大范围）：`ActionIdempotencyService` 对 TurnResult 私有键的防御性 drop 保留（作者安全面防御，不是历史兼容）。`TurnExecutionService.canonical_transcript/1` 的「无 IR 时回退旧 `session.authoring_transcript`」路径已按 CP2–CP6 复核结论**删除**（2026-11-12）：run 级私有列退役后生产无写入者，无 IR 的会话按「无历史」处理；IR 派生与坏 IR fail-closed 语义不变。

### 8.4 CP2 开工设计与实施记录（2026-11-09 裁决并实现）

> 状态：**设计草案，只读调研产出，未实现、未代签**。CP2 是 B81 的行为变化阶段（每轮请求由会话派生），
> 必须等 §7.1 前置裁决与开工确认；本文只把可裁决的方案与验收判据定清楚，避免实现中临时发明。
> 依据：ADR-0035 决策 3/5、VS-00L §16.1/§16.6 落地说明、§1.1 断链定位、当前代码事实（行号见下）。

#### 8.4.1 现状事实（2026-11-08 代码树）

- `JudgmentProtocol.transcript_for_production/2` → `new_transcript/4`：`input[:transcript]` 为 nil 时从
  `application_base` + 当前作者输入 + 当前 scope 重建；非 nil 时**直接复用**（随后 `refresh_transcript`
  追加 scope/tools、`append_author_turn` 幂等追加作者）。这条「既有 transcript 分支」是 CP2 的复用点。
- 生产调用链 `DialoguePlanningService.judgment_protocol_input/5` **不传 `:transcript`** → 每 run 重建、
  不继承会话历史（§1.1 断链根因）。
- CP1 已提供事实基础：`AuthoringSessionLog.fetch_session_messages/1`（跨 run 会话消息，按 sequence）、
  `fetch_run_segment/1`（本 run 段头+消息）、`AgentRunPersistence.snapshot/4` 的 `authoring_segment` 提交、
  `AuthoringCheckpoint.restore/2` 的 run 段恢复。
- 压缩/自动维护当前作用在 `stage_state.judgment_transcript`（run 内，`TranscriptCompaction.plan/plan_maintenance`）；
  触发由 `ContextPressure`（0.70/0.90）按当前 run token 估算。

#### 8.4.2 目标与非目标

- **目标**：同 session 的第 N 轮请求 = **会话 canonical 历史（跨 turn，含已完成交换）** + 当前 scope +
  当前作者输入 + 按工具目录按需取得的观察；正常完整历史进入请求，窗口压力时以显式 checkpoint 投影替代
  **更早的已完成交换**（保留最近 K 个已完成 call，按 call 计数；作者原话、当前 scope、未覆盖消息保持原序）。跨轮指代/承诺/
  observation refs 因此有会话事实可依。
- **非目标**：不改 Request IR 契约族/三类投影/能力事实；不改作者主权/采纳门/失败静默；不隐式压缩；
  不引入「每轮最小上下文」；不把展示流（interactions）当事实源。

#### 8.4.3 关键设计决策（含推荐与反例）

| # | 问题 | 推荐方案 | 反例/风险 |
|---|---|---|---|
| D1 | 请求如何由会话派生 | application 层新增「会话请求组装」步骤：`session_history = fetch_session_messages(session_id)` 消息序列 + 会话级 refs + 当前 run envelope/system/tools → 交给 `JudgmentProtocol` 的「既有 transcript 分支」追加当前 scope/作者（复用现有追加规则，不新造第二套组装器） | 反例：在 `RequestIR`/provider 层拼历史 → 破坏「IR 是唯一事实源、投影只是投影」分层 |
| D2 | run 段与会话历史的边界 | stage_state 仍只保存**本 run 执行段**（持久化按 run 归因）；请求派生前把「会话历史」合并成请求 transcript，提交时只差分本 run 新消息（CP1 append 语义不变） | 反例：把会话全量写回每 run 的 stage_state → 持久化重复、幂等与前缀校验失效 |
| D3 | 会话级 refs | `base_refs`/`observation_refs`/`used_refs` 跨 run 合并（会话级读取 + 本 run 增量）；I-ART-9 校验集合与请求同源 | 反例：只带本 run refs → 历史观察被模型引用时校验误杀；或无限膨胀不裁剪 → 需 CP3 投影 |
| D4 | 恢复语义 | 恢复 run 时加载「本 run 段」用于 stage_state，加载「会话历史」用于后续请求派生；两者同一入口（一个读端两个视图），不伪造 | 反例：恢复后只用本 run 段继续 → 恢复后的下一请求丢失跨轮历史 |
| D5 | 窗口压力/压缩触发 | `ContextPressure` 改成按**会话历史**估算（跨 run usage 累计/消息规模），越线时由 checkpoint 投影替代更早的已完成交换；保留最近 K 项与作者原话/当前 scope 原序 | 反例：继续按 run 内 transcript 估算 → 每轮历史全量进入后必然溢出窗口；或在派生阶段静默截断 → 违反「显式压缩」 |
| D6 | novel_common 边界 | **推荐不需要新增纯契约**：会话历史读取在 persistence、组装在 application、Request IR/Compaction 契约族不变；若实现中出现「会话派生规则」需要跨 app 复用，再按 ADR-0035 允许的方式新增纯契约并单独评审 | 反例：为「未来复用」提前造 `SessionContext` 纯契约 → YAGNI + 与 RequestIR 双轨 |
| D7 | 作者可见面 | 无 UI 变化：历史消息流已由 interactions/前端展示；请求内历史不进入作者可见面，不新增验收钩子 | 反例：为「让作者看到模型记得」新增 UI 状态 → 超出 CP2 范围 |
| D8 | 多 profile（judgment/continuation） | 会话历史跨 profile 共用；当前 run 的 system/tools 由当前 profile 派生并覆盖（不沿用历史 run 的 system），保持「新阶段追加该角色完整规则」 | 反例：直接复用历史 transcript 的 system → continuation 使用 judgment 的指令 |

| D9 | 读取端口规模边界 | `fetch_session_messages/1` 目前全量返回（CP1 机制测试 + CP2 端口）；CP2 请求派生需要「压缩投影后的会话历史」，不是全量原文，因此 CP2 按需增加 `after_sequence`/`limit` 读取选项或先应用 checkpoint 投影再读取；回查/回放（CP4）另用分页窗口。CP1 不加分页（YAGNI，当前无生产消费者） | 反例：在 CP1 提前为分页造接口 → 无消费者、参数语义未定；或 CP2 直接全量读取不经投影 → 长会话窗口必溢出 |

#### 8.4.4 不变量与机械判据

1. **跨轮字节**：第 N 轮请求必须包含第 N-1 轮作者原话的逐字字节（含空白/全角），且顺序为
   「稳定 base → 历史消息（原序）→ 当前 scope → 当前作者输入」。
2. **前缀缓存**：稳定内容前置 + 历史追加；I-CACHE 前缀判定不得退化（复用现有 I-CACHE 门禁）。
3. **压缩投影**：只折叠 checkpoint `covers` 声明的已完成交换；未完成/未闭合交换、作者原话、当前 scope
   保持原序；同批幂等。
4. **作者主权**：请求仍无 adopt/canon_write；tentative-first 不变。
5. **失败语义**：会话历史读取失败/损坏 → 请求构造 fail-closed（不静默退化成「本轮无历史」）；恢复失败
   保留旧状态。
6. **行为变化边界**：CP2 改变模型可见请求（这是目标），但 TurnResult/作者可见文案/采纳门不变。

#### 8.4.5 预期改动清单（写域，待开工确认）

- `novel_application`：`JudgmentProtocol`（`new_transcript` 接受会话历史/按当前 run 覆盖 envelope）、
  `DialoguePlanningService`（生产调用传入会话历史）、`AgentRunService`（run 启动/恢复时加载会话历史）、
  `AuthoringSession`（内存边界扩展：本 run 段 + 会话历史视图）、`ContextPressure`（会话级压力估算）。
- `novel_persistence`：无新表；复用 `AuthoringSessionLog` 读端口（若需批量跨 run 段头/refs 聚合，评估新增只读查询）。
- 测试：机制层（跨轮请求字节、refs、投影、恢复、失败语义）+ 既有 I1/I2/I3/N-NARR/I-CACHE 回归。
- 页面层：真实 Tauri 多轮会话（外部自动化像用户一样多轮操作；不构造异常路径）。

#### 8.4.6 裁决记录（2026-11-09 作者「按推荐」批准，CP2 开工依据）

1. **D6 novel_common 边界**：**不新增 novel_common 纯契约**；会话历史读取/组装只在 application 层（`novel_application`，经 persistence 读端口），Request IR/Compaction 契约族不变。
2. **与 B78 顺序**：**先 CP2 再 B78**。CP2 触碰的 4 个文件（agent_run_server/judgment_protocol/dialogue_planning_service/turn_execution_service）在 CP2 完成后按职责一次搬移；CP2 期间不改这些文件的拆分边界。
3. **D8 多 profile 覆盖**：**当前 run 的 system/tools 覆盖历史 run 的**（新阶段追加该角色完整规则；消息历史跨 profile 共用）。
4. **恢复历史策略**：**冻结**——恢复时 `stage_state` 只保存本 run 执行段；请求派生读「会话历史（排除本 run 已提交消息）+ 本 run stage_state 消息」合并视图，不伪造、不重复。
5. **压缩阈值**：**沿用 0.70/0.90**；CP3 再调整触发口径与作者可见细条。

> 以上结论即 CP2 实现契约；实现中不得临时改变。

> 本设计不缩小 CP2 验收范围：机制/页面/实模分层、G6 归 CP5、实模不代签的边界保持 §6 不变。

#### 8.4.7 CP2 实施记录（2026-11-09，机制层完成，页面多轮证据归 CP5）

> 依据 §8.4.6 裁决实施；未新增 `novel_common` 契约（裁决①），未触碰 B78 拆分边界（裁决②），
> 当前 run 的 system/tools 覆盖历史（裁决③），stage_state 只落本 run 段（裁决④），未改压缩阈值（裁决⑤）。

- **读端口**：`NovelPersistence.AuthoringSessionLog.fetch_session_refs/1`——按会话聚合各 run 段头 refs（base/observation/used，按段在会话中的顺序），段头未知版本/损坏 fail-closed。`fetch_session_messages/1` 沿用 CP1。
- **组装模块（新，application 层唯一）**：`NovelApplication.AuthoringSessionHistory`——`fetch/1`（排除本 run 已提交消息与历史 `application_base`，消息经 `AuthoringTranscript.normalize_messages/1` 归一化）、`compose/2`（请求派生视图：当前 base 最前 → 历史原序 → 当前段消息；refs 会话累计去重）、`strip/2`（持久化边界剥离历史前缀，恢复段视图）。无会话身份视为无历史（首轮，与 CP1 一致）；有会话但段头损坏不静默。
- **协议接入**：`JudgmentProtocol.request/4` 与 `request_for_production/1` 在构造 provider 请求前 `compose` 会话历史；返回给 flow/持久化的 transcript（含 error3 的 `judgment_transcript`）一律 `strip` 回段视图——请求派生视图不进入会话 canonical（避免历史消息被当作本 run 消息重复追加）。`AuthoringTranscript.normalize_messages/1` 复用既有 `restore` 键归一化（DRY，JSON payload 保护一致）。
- **生产注入点**：`DialoguePlanningService.execute_judgment_step/6` 在判断步读取会话历史并注入 `protocol_input[:session_history]`；读取失败 fail-closed（不静默退化成无历史请求）。`judgment_protocol_input` 仅透传，不读 DB（协议层保持纯）。continuation 等其他 profile 未合并会话历史（CP2 第一版窄化到判断入口；flow 执行链继续使用本 run transcript）。
- **门禁适配**：`MIX_ENV=test mix run` 的场景不变量 driver 使用每进程临时 SQLite（不自动迁移），CP2 起判断主链会读会话表 → 新增 `scripts/scenario_invariants/schema_guard.exs` 并在 I1/I2/I3 driver 前置 `Ecto.Migrator.run(all: true)`（幂等；失败不静默）。
- **测试**：`authoring_session_history_test.exs` 7 例（无历史/跨 run 过滤/refs 累计/compose 顺序/strip 恒等/损坏 fail-closed/无身份 nil）；`judgment_protocol_test.exs` +2 例（base 唯一最前/历史原序/refs 累计；`transcript_for_production` 段视图不含历史）；`b81_cp2_session_derivation_test.exs` 2 例机制验收（真实持久化会话 → 第二轮请求含第一轮作者原话与观察内容、历史 observation refs 进入 IR refs、无历史时与 CP1 一致）。
- **证据（2026-11-09）**：`mix check` 全量 **3123 tests / 0 failures**、credo/format/xref/arch/adr/module-size 全过；I1 `cases=4 pass=4`、I2 `pairs=3 disjoint=3 violations=0`、I3 `Layer-B 3/3 pass`；首轮页面回归 `b71-first-consumer` native **19/19 PASS**（`git_head=0279a217`，CP2 逻辑提交后；证明首轮行为不变）；静态扫描 **20 passed / 1 failed**（仅既有 gitleaks 处置，touched 0）。**页面多轮（跨 turn 上下文/指代/义务）证据归 CP5**（§8.6），CP2 不代签页面层。
- **已知边界**：历史消息前缀稳定（base 唯一最前 + 历史原序 + 尾部追加）→ I-CACHE 追加式前缀语义保持；历史中未闭合调用理论上不应存在（已完成交换），若出现由 IR 校验 fail-closed；I1/I2 driver 的临时库 schema 守卫属门禁层修复（非产品逻辑）。

### 8.5 CP3/CP4/CP6 开工设计与实施记录（CP3/CP4/CP6 已实现，证据见 §12）

> 延续 §8.4 的「先设计、后实现、不代签」节奏；本节点出各阶段现状事实（行号为当前树）、改动面、风险与验收判据，供开工时直接展开，不在实现中临时发明范围。

#### 8.5.1 CP3：压缩作用域与触发迁移到会话历史（2026-11-09 机制层已实现）

- **现状事实（实现前）**：`TranscriptCompaction.plan/1`（transcript_compaction.ex:48）与 `plan_maintenance/2`（:70）以 run 内 `stage_state.judgment_transcript` 为输入，`@default_keep_recent_items 4`（:23），并以「最后一条 user 消息」为当前回合起点；`ContextPressure`（:27-28 阈值 0.70/0.90）用当前请求 input_tokens/model_window 估算；`AgentRunServer.maybe_auto_maintain` 在安全点调用，经 `CompactionRecord` 提交。
- **实现中发现并修正的架构缺口（关键）**：CP1 的「run 执行段 transcript 必须独立构成合法 IR」与「跨 run checkpoint（covers 指向更早 run 的已完成交换）」**冲突**——实验验证：在段上追加跨段 checkpoint 被 `Compaction.validate` 拒绝（`checkpoint_unknown_call`）。真实语义：canonical 作用域是会话，checkpoint 的选择器是会话级 call_id；段 transcript 只是会话消息流的一段，不能独立承载跨段引用。因此 CP3 不是「换压缩输入」，而是把**段校验升级为会话视图校验**。
- **落地方案**：
  1. `AuthoringTranscript.restore_segment/1`：段宽松恢复（JSON 归一化 + 文本形状 + run envelope 规范化，不做完整 IR 校验）；
  2. `AuthoringTranscript.append_checkpoint/2`：按 plan 追加 checkpoint（不要求 covers 段内可见；同 checkpoint 幂等；plan 形状仍先校验）；
  3. `AuthoringCheckpoint` 的段校验/恢复改为**会话视图校验**：段 + 会话历史（排除本 run 已提交消息）compose 后做完整 `RequestIR.validate`（含 Compaction 证据/覆盖校验）；段身份/版本/形状仍 fail-closed；
  4. `AgentRunServer`：显式压缩与安全点自动维护都先在「历史 + 本 run 段」会话视图上派生计划（跨 turn 选择更早已完成交换），checkpoint 追加到本 run 段；历史读取失败 fail-closed（保留旧 state、下一安全点重试，不静默退化为 run 内压缩）；
  5. 触发阈值沿用 0.70/0.90（裁决⑤）：会话历史已进入请求，当前请求 usage 比例天然反映会话规模，未新增独立累计器（KISS/YAGNI）。
- **会话级 call_id 唯一约束（新显式约束）**：会话视图 IR 要求 call_id 唯一（Provider 投影中同一 tool_call id 只能出现一次）。真实 provider 生成 id 通常唯一；若未来遇到 provider 侧重复 id，应在 `ensure_provider_call_ids` 按会话级已用集合处理（当前未实现，登记为 §9 已知边界）。测试夹具跨 run 复用固定 call_id 的场景按新约束修正（fail-closed 是正确行为）。
- **模块规模收尾（职责拆分）**：CP3 使 `AuthoringTranscript` 达 558 行（超 module-size 登记上限 501）→ 按职责把**段编解码**（`checkpoint/1`、`restore_segment/1`、`append_checkpoint/2`）移入已存在的 application 存储边界 `AuthoringCheckpoint`，transcript 只保留组装操作（500 行）；`AuthoringSession.compact/2` 改调 `AuthoringCheckpoint.append_checkpoint/2`（依赖方向无环）。未放宽 ratchet、未删注释压行。
- **证据（2026-11-09）**：`b81_cp3_session_compaction_test.exs` 2 例（跨 run 维护计划/段追加幂等/会话视图完整校验/Provider 投影折叠被覆盖历史/原始消息保留/跨段 checkpoint 段恢复/无更早交换返回 nothing）；`auto_maintenance_test` 新增 T2b（真实安全点压缩 covers 更早 run 的交换，checkpoint 消息写入 canonical 记录）；`agent_run_runtime_test` 55/55（含 durable 压缩失败原子性）；`novel_application` + `novel_persistence` 全量 **1366 tests / 0 failures**；首轮页面回归 `b71-first-consumer` native **19/19 PASS**（工作区含 CP3 改动）；全量 `mix check` 与静态扫描见提交记录/§8.1.6 口径。
- **边界**：G6 真实多轮页面取证归 CP5（§8.6）；实模窗口/凭证归 B82；CP4 的「会话级审计回查」不受本阶段改变（checkpoint 消息已入 canonical，回查依据不变）。

#### 8.5.2 CP4：投影等价性与会话级审计/回查（2026-11-09 机制层已实现）

- **现状事实（实现前）**：三类投影（`RequestIR.Projection`）与能力事实派生不依赖存储作用域；CP1 已保证恢复幂等（段引用/前缀校验）；`AuthoringReplay.fetch/3` 按 run 身份回查当前 turn 的 canonical 段与 checkpoint 摘要；`TraceReplayService.fetch_turn_report/3` 将 run 级历史放入 `trace_summary.authoring_history`，partial/`missing_trace_refs` 语义由 `TraceReplayService` 统一。
- **落地方案**（不新增 novel_common 契约、不新增 UI）：
  1. `AuthoringReplay.fetch_session/2`：按真实 work/session 读取**会话级** canonical 历史作者安全摘要——复用既有 `checkpoint_summaries/1`、`safe_text/1`、`source_names/1`（不暴露 run/turn/call/ref 内部标识），返回 `status/turn_count/run_count/checkpoints`；会话不存在返回 `:session_not_found`；读取失败 fail-closed `:authoring_transcript`（不静默空历史）。
  2. `TraceReplayService.fetch_turn_report/3`：`trace_summary.session_authoring_history` 增加会话级证据（成功=摘要；失败=`%{status: :unavailable}` 安全标记），**turn 级** `authoring_history` 与 partial 语义不变（真实消费者=回放报告 API）。
  3. 既有 `AgentRunHistoryBindingTest` 的「错绑 run 不得冒充当前 turn 历史」断言收窄到 run 级字段（`Map.get(trace_summary, :authoring_history)`）：会话级字段本就是跨 run 证据，不得按「错绑泄漏」判定；run 级 fail-closed 强度保持。
- **投影等价验收（S1）**：新增 `b81_cp4_session_replay_test.exs`（截至 2026-11-12 共 9 例；本节记为初始 4 例，后续交错归属回归增量）——① 跨 run checkpoint 摘要与作者安全扫描；② 会话不存在/空会话 fail-closed；③ 含跨段 checkpoint 的会话视图在「段编解码往返」前后，三类 Provider 投影（chat_completions/responses_api/anthropic_messages）逐字节一致；④ 恢复段 + 会话历史重建的请求视图与写入前视图在三类投影上逐字节一致（恢复不改变投影）。
- **证据（2026-11-09）**：`novel_application` + `novel_persistence` 全量 **1370 tests / 0 failures**；credo no issues、format/module-size 通过；全量 `mix check` 与页面批次见提交记录。
- **边界**：不新增 UI 会话历史入口（属 §16.17 作者可见面设计，未授权）；不回放 Provider 请求（只读 canonical 摘要）；CP5 的多轮页面/G6 取证仍归 §8.6。

#### 8.5.3 CP6：旧 `:session_transcript` 材料与旧装配链退役（2026-11-10 已实现）

- **现状事实（实现前）**：`NovelDomain.ContextSourceRef` 类型含 `:session_transcript`；`ContextAssembler.conversation_ref_identity/1` 在 session_id 存在时产生 `{:session_transcript, "active_session_transcript"}`；`DialoguePlanningService.context_materials/4` 优先取 `by_type[:session_transcript]` 作为 conversation 供给，`judgment_context_sections/2` 渲染「## 会话摘要」段；availability/selected sections 含 conversation 项；`DisplayNamesGen` 有展示名映射（SSOT=docs/design/schemas/author_visible/display_names.json）。
- **落地实现**（ADR-0035 决策 9 授权；CP2 已让会话 canonical 历史以完整消息进入判断请求派生，旧摘要材料冗余，删除后单一来源）：
  1. `judgment_context_sections/2` 删除「## 会话摘要」段与 `judgment_conversation_section/1`；`context_materials/4` 不再供给 conversation ref（其事实仍作为 available ref 保留）；availability/selected sections 移除 conversation 项（commit `4356ec53`）；
  2. `ContextSourceRef` 删除 `:session_transcript` 类型；`ContextAssembler` 删除该来源与摘要分支（`conversation_ref_identity` 统一 `:conversation`）；展示名 SSOT 删除映射并 `mix codegen.author_visible` 重新生成；`ContextGroundingTest` 改为退役语义（commit `bc4d73ad`）。
- **行为影响**：判断材料 prompt 不再含「会话摘要」文本（会话历史改由 CP2 消息承载，请求更小且单一来源）；作者可见 `context_refs` 不再出现 `session_transcript` 来源（前端 `traceSummaryView` 的同名特判同步退役，旧数据降级为通用作者安全来源）；历史验收资产（AU09/B40 verifier）保留只读历史证据，不再作为当前产品行为断言。
- **全量门禁暴露的两个遗漏消费方（已修）**：① `scripts/scenario_invariants/run_icache_prefix.exs` 用「## 会话摘要」作连续判断请求共享前缀 boundary marker → 改「## 章节列表（共」，I-CACHE 10 行 covered/enforced 全绿；② `frontend/src/lib/__tests__/traceSummaryView.test.ts` 断言会话转录独立标签 → 按退役语义更新（`pnpm test` 53 files/484 tests 全绿）。前端 display names 生成物 `frontend/src/generated/author_visible/displayNames.ts` 需 `pnpm codegen:author-visible` 同步（否则 `mix check` 报 hash 漂移）。
- **验证（2026-11-10）**：`novel_application` 全量 **1370 tests / 0 failures**；`novel_web` 全量 **196 tests / 0 failures**（543.7s）；首轮页面回归 `b71-first-consumer` native **19/19 PASS**（工作区含 CP6 改动）。全量 `mix check` 与静态扫描结果见提交记录。
- **验证方法注意（重要，避免误判）**：`novel_web` 全量存在多处 ~45s 既有等待（全量约 9 分钟）；在长时间会话/残留进程/临时库堆积时曾出现「无输出」假挂起——应等待 `Finished`/`EXIT`，或清理进程与临时库后重试；本次在干净环境确认基线 web 196/0，再验证 CP6 版 196/0，排除环境干扰。页面批次首次出现 `OwnershipError: no_element`（窗口元素未就绪的偶发），同代码重跑 19/19 PASS。
- **边界**：`trace_summary.context_refs` 其余来源（current_work/memory/behavior/continuity…）不变；回放/Why 面板 source type 展示依赖 codegen 名表（已同步）；作者可见面安全约束由既有 TraceRedactor/回放保持。

### 8.6 CP5 验收设计：G6 分层取证（草案 + 2026-11-10 页面层尝试记录）

> 背景：G6（压缩后真实请求）已由 B71 移交 B81 CP5。B71 三次失败归因是「真实模型单轮交换不足 + 压缩作用域是 run」；ADR-0035 后 G6 的对象改为**会话历史**（跨 turn 累计已完成交换 ≥ K 即可自然触发），不再需要构造单 run 异常路径。本节冻结验收设计，不实现、不代签。

#### 8.6.1 场景（作者视角、真实页面、外部自动化）

1. 真实 Tauri 工作台打开作品与活动会话（当前真实入口，无旁路 demo）。
2. 作者**自然多轮**创作交互（每轮真实请求 → 候选/观察/判断），跨 turn 累计满足压缩触发条件（`keep_recent_items=4` 按**已完成 provider call 计数**：更早的 exchange 组整组压缩、最近 4 个 call 整组保留；会话级压力/安全点，触发口径由 CP3 冻结）。
3. 外部自动化**观察驱动**：每轮读取页面上的真实问题/选项后作答，记录 question→answer 绑定（沿用 B71 obs-01 原则，不用固定 steer 文本刷轮次）。
4. 安全点自动维护自然触发压缩（不构造异常路径、不改生产阈值凑触发）；页面出现作者可见整理细条/展开。
5. 压缩后的下一轮请求：真实 provider 请求体（确定性或实模）包含 checkpoint 折叠效果。
6. 证据：请求 body/IR 字节、页面 AX/截图、WS 帧、app-log、会话 DB（消息行 + checkpoint 消息 + covers）、provider usage。

#### 8.6.2 G6 判据（逐项可机械检查）

| # | 判据 | 证据来源 |
|---|---|---|
| G6-1 | 压缩前会话历史中 ≥K 项**已完成**交换真实存在（跨 turn 累计，非单 run 推断） | 会话消息行 + events |
| G6-2 | 压缩由产品压缩路径产生（checkpoint 消息追加到会话 canonical，`covers.call_ids` 覆盖更早已完成交换；`source_refs/versions/omissions/summary` 完整；覆盖 turn 范围） | 会话 DB + 压缩事件 |
| G6-3 | 同批幂等：重复安全点不重复追加 checkpoint；失败静默、下一安全点重试 | DB 事件计数/批次日志 |
| G6-4 | 压缩后真实请求：被覆盖交换折叠为 checkpoint 投影、保留最近 K、作者原话/当前 scope/未覆盖消息原序；`covers` 与请求投影一致 | 请求 body/IR 证据 |
| G6-5 | 作者可见面：整理细条/展开可读、无技术词、无内部 ref/推理泄漏 | 页面 AX/截图 + 作者安全扫描 |
| G6-6 | 未完成/未闭合交换不被压缩；当前 scope 与作者原话不被折叠 | 请求证据 + DB |

> **判据落点（2026-11-12 复核登记）**：G6-1..G6-6 是冻结的验收语义；实际机械判据由
> `scripts/lib/native_ui/authoring_auto_maintenance_evidence.mjs` 的 C1–C11 承担，映射为：
> G6-2→C2+C6；G6-3→C7+C8；G6-4→C5（折叠/精确覆盖/无重放）+ 独立对账日志
> `live-*-wire-canonical.log`（保留最近 K、作者原话字节与顺序，非 runner 断言）；
> G6-5→C3+C4+C9。**G6-1（跨 turn ≥K 已完成交换计数）与 G6-6 的「当前 scope/作者原话
> 不被折叠」当前没有 runner 机械断言**，由 §12 的 SQLite/wire 只读对账覆盖。接手时不得
> 把「C1–C11 全绿」直接等同于「G6-1..G6-6 全绿」；补机械判据属后续增强，不阻塞本轮收口。

#### 8.6.3 分层报告（不混报、不代签）

- **机制层**：确定性 provider + 真实页面；压缩由确定性触发条件产生。证据=请求 IR/页面/DB。（CP2 机制测试 + CP3 跨 run 压缩测试 + 真实安全点 T2b 已覆盖）
- **页面层**：真实 Tauri + 外部自动化多轮场景（§8.6.1）。证据=AX/截图/WS/DB。
- **实模层**：真实模型多轮自然触发；单独冻结预注册与批次执行，不与机制层混报；窗口不可用时按 known-gap 登记规则如实关闭（该裁决路径见 B71 CP5 承接变更，不阻塞 B71 收口的裁决由作者定）。

#### 8.6.4 防伪与反例（禁止）

- 禁止在 fixture/DB 中直接构造 checkpoint 冒充产品压缩（必须由产品压缩路径产生）。
- 禁止为触发压缩调整生产阈值、窗口或写死多轮输入文本；观察驱动必须读取真实页面问题/选项。
- 禁止用「内存 transcript 断言」替代真实请求体证据；G6 的「压缩后真实请求」必须以真实 provider 调用（确定性或实模）的 body/IR 证据为准。
- 禁止只证明「存在 checkpoint」而不证明「压缩后请求携带折叠投影且保留项正确」（G6-4 必须同时成立）。
- 禁止重跑换分：批次失败如实登记；预注册冻结场景/判据/预算/模型/seed。

#### 8.6.4b 页面层多轮尝试记录（2026-11-10，真实 strata，未闭环）

- **批次**：`B71_AUTO_MAINTENANCE=1 B71_AUTO_MAINT_MULTI_TURN=1 B71_PROVIDER=strata bash scripts/native_b71_batch.sh cp5-g6-01`（真实 strata 本地模型 + `NOVEL_CONTEXT_WINDOW_OVERRIDES=strata:4096` + 自动维护开启；正式 G6 multi-turn 场景，steer 预算默认 6）。
- **结果：FAIL（runner verify 未通过；driver 正常结束）**。driver 摘要 `requests=1 triggered=false checkpoint_events=0 failure_silent=false`；verify 失败判据 `C2_auto_maintenance_committed, C3_strip_visible, C4_expanded_factors, C6_canonical_complete, C11_multi_turn_same_run`。
- **观察到的真实事实**：第一轮真实请求后 run 进入 `awaiting_author`（真实 strata 模型对「两章同名」歧义提问：「作品里有两章标题都叫「灰烬中的手印」，我按哪一章读正文和章计划？」）；driver 的 `recover_answer_surface` 已执行，但**没有产生第二轮真实请求**（`requests=1`）→ steer 预算内未形成「更早工作回合」→ 自动维护未触发。
- **原因方向（非产品回归）**：`scripts/native_b71_auto_maintenance_drive.mjs` 的「等待即回答」面板识别/发送逻辑在当前控制坞 UI 契约（46 §9.7 底部输入区接管为 role=group aria-label「回答当前问题」）下未成功推进；该 driver 属验收资产，历史 A3 批次同样未闭环（B71 §16.16）。
- **第二次尝试（2026-11-10，cp5-g6-02，观察提取修复后）**：driver 改进 `readAnswerObservation`（AX `path` 前缀不可用时退回问题文本/非固定按钮启发式，不再依赖旧版「选项A」格式）后重跑；本轮真实 strata **首轮直接完成**（`steers=0`、`stop_reason=run_terminal`），没有 await 回合可 steer——真实模型首轮行为随机（询问作者 vs 直接完成），多轮触发不稳定。
- **第三次尝试（2026-11-10，cp5-answer-03，确定性 ANSWER_MODE）**：修复两处既有 batch 脚本 bug 后（`ffb07550`：`MEMORY_DETAIL` 在 ANSWER_MODE 检查前未定义导致 `set -u` unbound；ANSWER_MODE 分支设置 `B71_AUTO_MAINT_MULTI_TURN=1` 但 MULTI_TURN 门禁要求 AUTO_MAINTENANCE 且二者互斥），`B71_ANSWER_MODE=1` 批次已能进入真实 runner/driver；但 verify 失败于 **evidence capture 契约不匹配**：`未知 checkpoint: after-maintenance`（ANSWER_MODE 驱动产生的 a3 类 capture 不在 evidence 的 checkpoint 白名单），runner 同时报 `driver_idle_timeout`（驱动长任务无心跳）。**下一步**：对齐 ANSWER_MODE 的 capture 集合/verify journey（或在 evidence 中接受 a3 类 capture），并让长任务驱动发送心跳；随后再叠加 `NOVEL_AUTO_MAINTENANCE_ENABLED=1` + `NOVEL_CONTEXT_WINDOW_OVERRIDES=slice_verify:4096` 验证确定性多轮下的压缩触发与 G6 请求。**G6 仍不代签。**
- **第四次尝试（2026-11-10，cp5-answer-05，白名单与长请求修复后）**：两处修复（`d8139ef0`）——① ANSWER_MODE 的 capture 白名单扩展为 auto-maintenance 同源（此前 `未知 checkpoint: after-maintenance` 直接中止）；② ANSWER_MODE 的 `longRequest` 优先取确定性预注册请求（此前退回 A3 默认长请求，首轮直接完成无多回合）。修复后 driver 已能**驱动到第一轮暂停**（`a3-paused-1` 证据生成），但随后卡在 answer/心跳环节：runner `driver_idle_timeout`、driver log 为空（未写 driver-log）。**下一步**：修 `respondToRunPause` 在确定性 fixture 下的回答发送与长等待心跳（harness 等待面板时写 heartbeat），再叠加 `NOVEL_AUTO_MAINTENANCE_ENABLED=1` + `NOVEL_CONTEXT_WINDOW_OVERRIDES=slice_verify:4096` 验证确定性多轮下的压缩触发与 G6 请求。**G6 仍不代签。**
- **第五次尝试（2026-11-10，cp5-answer-07，防误触修复后）**：基于真实页面截图（`a3-paused-1`：问题「结尾要保留悬念，还是当章收束？」+ 整行选项按钮「保留悬念」「当章收束」+ 灰色「回答并继续」+ 「终止任务」按钮）确认回答面板契约；随后发现 **`after-maintenance` 截图捕获到的是前台 Harness 窗口而非应用窗口**（`could not create image from window`），说明 driver 交互时应用窗口失去前台焦点——**当前会话的前台窗口竞争**导致 driver 失焦交互（截图/点击无效、误触「终止任务」出现「终止当前创作任务？」确认弹窗）。已提交防误触修复（`3070471b`）：ANSWER_MODE 精确点「保留悬念」、弹窗守卫（只点「返回」取消，绝不点「确认终止」）、回答交互包 `runStep` 保持 typed wait ledger。**该失败属自动化环境干扰，非产品回归**；下轮在无前台竞争时重跑（或改用定向 AX/CGEvent-to-pid 驱动，不依赖前台焦点）。**G6 仍不代签。**
- **第六次尝试（2026-11-10，cp5-answer-10，判据口径适配 CP1 后）**：修复 `authoring_answer_mode_evidence.mjs` 的 `user_turns` 统计（不再读已退役的 `agent_runs.authoring_transcript`，改读 `authoring_session_messages`，`af485fb5`）后，**D1 通过**：`measured.user_turns=2`、`run_count=1`；driver 记录显示回答通过**点击真实选项「保留悬念」**成功发送（观察驱动：读到真实选项「保留悬念/当章收束」并选择），同 run 出现第二作者回合且 run 完成（`provider_calls=6`）。剩余失败判据：**D2**（`after_steer=null`——driver 未记录回答后 run 恢复证据；`llm_calls=0`——确定性 provider 批次不写 llm-calls 日志，D2 口径需改读 provider_runs/wire）、**D4**（`problem_record=null`——driver 未记录「创作问题记录」只读区域证据）、**D5**（cleanup 证据在批次失败时未生成）。**下一步**：给 driver 补 `after_steer`（回答后 run_resumed/状态变化 + provider 调用增量）与 `problem_record`（AX 读取问题记录区域、按钮数=0）证据记录；D2 的 llm_calls 口径改读真实 provider 调用；D5 在批次完成/清理路径生成证据。**G6 仍不代签。**
- **第七次尝试（2026-11-10，cp5-answer-13，证据补齐后）**：补齐 D2 证据（driver 记录 `after_steer`：回答后 run_resumed + provider 调用增量）与 D4 证据（driver 读取 AX「创作问题记录」区域，`child_button_count=0`），并修正 D2/D5 判据口径（确定性批次无 llm-calls 日志；D5 需 verify 前运行态停止证据），同时把 `answer-mode` 加入 runner verify 前置 cleanup 的 journey 列表（`tauri_slice_verify.sh`）。**结果：PASS（D1–D5 全过）**——`measured: user_turns=2, run_count=1, provider_runs=6, scan_hits=0, record_buttons=0`，verdict `mechanism=pass`（`l4b_signed=false`，实模行为未签，如实）。**结论：CP5 页面层「同 run 多作者回合 + 观察驱动回答 + 问题记录只读 + 资源清理」的确定性页面证据已成立**（cp1-4 机制层的页面层补充）。
- **页面截图核对（2026-11-10，cp5-answer-13，人工看真实截图）**：`a3-paused-1.jpg` 显示暂停时刻真实页面——问题「结尾要保留悬念，还是当章收束？」+ 两个整行选项按钮「保留悬念/当章收束」+ 「回答当前问题…」输入框（「回答并继续」灰色 disabled）+ 「终止任务」；**无弹窗**。`after-maintenance.jpg` 显示回答后页面——run 已完成（顶栏「无任务」），页面出现第01章正文候选卡片（「保存为章节正文/不保存/修改后保存正文」+「待采纳 1」），**无整理细条（G6 未触发一致）、无技术词泄漏**；印证 D1/D2（回答后同 run 继续并完成）与 D5（无残留等待态）的页面事实。
- **G6 压缩触发尝试（2026-11-10，cp5-g6-det-01/02）**：在 ANSWER_MODE 批次上叠加 `NOVEL_AUTO_MAINTENANCE_ENABLED=1` + `NOVEL_CONTEXT_WINDOW_OVERRIDES=slice_verify:4096/1024`，两批均 PASS（D 判据）但**压缩未触发**：`triggered=false`、`checkpoint_events=0`、`strip.visible=false`；driver 证据 `max_input_tokens=779`（1024 窗口的 76%）、`complete_exchanges=6`、run 完成（安全点）——压力/交换量已接近但自动维护仍未触发（可能触发条件还包含其他时机/阈值；待查 `ContextPressure`/安全点判定）。**G6 未取到证据，不代签**；下一轮需定位自动维护未触发的具体条件（或调整确定性压测构造，但不得伪造/改生产阈值）。
- **结论与下一轮方向**：① 真实 strata 多轮页面路径受模型随机性影响，不能作为唯一取证路径；② 更可控的是确定性多轮：`B71_ANSWER_MODE=1`（slice_verify + ask_author fixture，确定性询问→回答→同 run 继续）+ 自动维护（`NOVEL_CONTEXT_WINDOW_OVERRIDES=slice_verify:<小窗口>`）验证「同 run 多作者回合→压缩触发→G6 请求」；③ 真实 strata 路径保留为实模分层证据，与确定性路径分开报告。**G6 仍不代签。**

- **第八次尝试（2026-11-10，cp5-g6-det-03）：G6 压缩确定性触发成功（页面+DB+driver 三证）**。给 answer-mode 驱动补发第二轮请求（新 turn；`c3ccd4db`）后，在 `NOVEL_AUTO_MAINTENANCE_ENABLED=1` + `NOVEL_CONTEXT_WINDOW_OVERRIDES=slice_verify:1024` 下：
  - **driver**：`checkpoint_events_after_second=1`、`triggered_after_second=true`；
  - **DB**：`agent_events` 出现 `checkpoint_created` ×1；`authoring_session_messages` 出现 checkpoint 消息（sequence 27，挂在**第二个 run 段**，`covers.call_ids=["call_ask_author","call_judgment_decision"]`，`omissions` 完整）——压缩对象是更早 run 的交换，**跨段**（符合 CP3 会话级压缩）；
  - **页面截图**（`after-second-round.jpg`，人工核对）：消息流出现 **「较早的 2 项创作过程已整理」** 整理细条（作者可见、可展开），顶栏「无任务」，下一步方向卡片可见。
  - **判据冲突（待解）**：该批次 verify FAIL 于 answer-mode 的 **D1**（要求 `run_count=1` 的同 run 第二作者回合）——G6 跨 turn 场景（2 run）与 D1 判据语义冲突。**G6 需要独立验收路径**：按 §8.6.2 的 G6-1..G6-6 判据核（checkpoint covers/omissions、压缩后真实请求投影、页面细条/展开、原话保留、未完成不压缩），而不是套 answer-mode D 判据。下一步：设计/实现 G6 独立验收（可复用本次 driver 证据 + wire/DB 核查），再跑一次点击细条展开与压缩后请求证据。

- **第九次尝试（2026-11-10，cp5-g6-det-04）**：批次以小窗口和确定性 Provider 触发了两次跨 run checkpoint，取得 `after-second-round` 细条和 `after-expanded` 四要素的 AX/截图；原始 answer-mode gate 因跨 turn 场景与 D1 单 run 条件冲突而失败。旧独立探针曾报六项 PASS，2026-11-11 复核撤销该结论。第 8 条记录可在 `request_body` 看到已有 checkpoint 的 canonical IR，但该字段仍包含原交换，属于 wire 投影前的事实。旧探针查了空的 `request/prompt`，无法证明实际 wire 已折叠。见 §12。

- **实模自然压力尝试（2026-11-10，cp5-real-01..04）**：strata 真实模型 + A3 多轮驱动（`B71_AUTO_MAINTENANCE=1` + `NOVEL_CONTEXT_WINDOW_OVERRIDES=strata:4096`）：
  - `cp5-real-01`：模型首轮直接完成（无询问，steers=0），页面真实截图见候选卡片；
  - `cp5-real-02`：引导请求「请先向我提一个问题让我做选择」→ 模型**自然询问**（`status_after_send=awaiting_author`）、driver 回答发送成功（steers=1）、run 继续完成（complete_exchanges=3、max_input_tokens=22133）——**实模「询问→回答→同 run 继续」链自然成立**；但 `complete_exchanges=3`（3 个已完成 call）< `keep_recent_items=4`，安全点无可压缩的「更早工作回合」→ 压缩未触发。
  - `cp5-real-03`：等待真实模型恢复 >120s 被 supervisor 判 `driver_idle_timeout`（driver 只读 DB、无 begin/finish 命令）→ 即真实长任务下的等待账缺陷；已修（`bf62f751`：等待期间每 ~30s 发短活动记录）。
  - `cp5-real-04`（心跳修复后）：driver 正常完成（3m24s，steers=1 + `extra_round` 第二轮成功、`complete_exchanges=3`）但**压缩仍未触发**（checkpoint_events=0；首轮 3 个已完成 call < K=4，第二轮安全点无可压项）。A3 判据 C2/C3/C4/C6/C11 未过。
  - **结论**：实模自然压力路径已能走通「模型询问→作者回答→同 run 继续→第二轮新 turn」全链，但触发压缩还需更多完成交换（≥K+1）。下一步：给 A3 驱动支持多轮补发（`B71_AUTO_MAINT_EXTRA_ROUNDS=N`），或让首轮任务更重（多步骤）以积累 ≥5 完成交换；不得改生产 K/窗口配置。

- **实模自然压力触发成功（2026-11-10，cp5-real-05，真实 strata）**：给 A3 驱动实现多轮补发（`B71_AUTO_MAINT_EXTRA_ROUNDS=N`，`21563976`）后，真实 strata 批次在**第 2 轮补发期间的安全点**触发自动维护：driver `triggered=true`/`checkpoint_events=1`；DB `checkpoint_created`×1；会话 canonical 出现 checkpoint 消息（sequence 37），`covers.call_ids` 为**真实 strata 模型的 4 个 call**（跨 run 会话历史）——**B71 三次失败的「真实模型自然触发压缩」目标达成**。触发条件验证（精确链路）：窗口覆盖 `strata:4096` → 阈值 2,867 tokens，而首轮 4 次真实 provider 请求 usage 已达 9,022→22,066 tokens（**压力第一轮就远超阈值，压力不是限制因素**）；`keep_recent_items=4` 按**已完成 call 计数**——首轮 turn 只有 3 个已完成 call（<4）不能压；补发第 1 轮后累计 6 个 call >4，第 2 轮补发 turn 进入安全点（run 早期检查）时「当前 turn 之前」已有 6 个 call → 立即压缩更早的交换（covers 4 个 call），该 turn 后续 run 以 failed 终局但压缩已提交。**所以「只跑了 3 个 turn 就触发」的原因是：窗口覆盖把压力阈值压到 2,867 tokens（真实请求首轮就超线）+ 每轮 run 产生 3 个已完成 call（2 轮即超过 K=4），而不是跑了很久。** 默认 32k 窗口下阈值 22,400 tokens：首轮 22,066 已差 300 tokens 触线、第 2 轮必超，重任务同样 2–3 轮内触发；轻量对话（每轮 token 小、call 少）则需更多轮。第 2 轮补发 run 以 failed 终局（真实模型任务失败），压缩已在失败前安全点提交。A3 判据 C3（细条截图前台竞争）/C6（canonical 完整性）/C9（真实模型输出含技术词）/C11（跨 run 与同 run 判据冲突）未全过——**实模证据「触发+提交」成立，「页面细条+全判据」未闭环，不代签**。
- **待裁决（CP7 候选）：压缩触发时机是否改为会话级**。现状：压缩对象/保留范围/covers 均为会话级（`session_view` + `plan_maintenance` 的 `current_turn_start` 之前交换 + 会话连续 K 计数），但**触发时机仍在 run 安全点**（`maybe_auto_maintain`：awaiting_author / run_next_step 前），压力信号取「该 run 最近一次 provider 请求」usage。作者已指出「压缩应按照会话单位」的直觉：若改为**会话级触发**（下一次作者请求进入前检查会话历史规模），可避免「run 终态后更早交换无人整理」的空档；代价是需要会话级压力信号（现有 usage 是请求级数据，需新派生：会话消息 token 计数或最近请求 usage 估算），且改触发时机属 ADR-0035 补充决策。**方案与影响已登记，等待作者裁决；未裁决前不改触发时机。**

- **窗口策略澄清（2026-11-11，作者指出 strata 实际窗口 512k）**：产品 `ContextPressure.@default_windows` 对 strata 固定用 **32,000**（VS-00L §16.2「保守模型窗口配置，不向作者展示」——刻意不依赖 provider 窗口报告）；批次里的 `NOVEL_CONTEXT_WINDOW_OVERRIDES=strata:4096` 只是验收构造（把触发线压到 2,867 tokens），**不代表产品真实窗口，也不代表作者 512k 设置**。若按 512k 真实窗口：触发线=512k×0.70≈358k tokens，当前 3 turn 累计 46k tokens **远不会触发**——所以「3 turn 就触发」是覆盖构造下的机制验证，不是 512k 生产行为。**待裁决（作者）**：默认窗口策略——A) 保持保守 32k（早整理、上下文打折、安全）；B) 按真实 512k（`NOVEL_CONTEXT_WINDOW_OVERRIDES=strata:524288` 零代码，或改默认表，压缩几乎不触发、上下文完整）；C) 让 provider capabilities 上报 context_window（通用，但 Strata `/v1/models` 当前不返回窗口，需 adapter/服务侧支持）。决策前不改默认表。

- **实模批次判据修复与发现（2026-11-11，cp5-real-05 复评）**：
  - **C6 判据假阴性（已修）**：`authoring_auto_maintenance_evidence.mjs` 的 `checkpointCallIds` 缺少 CP3 后 canonical 结构 `{blocks:[{covers:{call_ids}}]}` 候选，导致真实批次 `covered_call_ids=0` → C6 误判。修复后复评：`covered_call_ids=4`、`missing_call_ids=[]`、C6=true（C2=true 同源）。**这是验收资产 bug，不是产品缺陷。**
  - **C9 真实泄漏（缺陷，待修）**：真实 strata 模型输出把内部引用 `chapter:<uuid>` 复述进作者可见消息（模型正文「定位到第1章（chapter:5d6d6360-…）」）与工具观察（「已检索章节「chapter:5d6d6360-…」」）；扫描 20 个 AX/text 证据命中同一 token。**这是作者可见面内部技术标识泄漏**（scenario-acceptance 红线），属产品展示/脱敏缺陷（不是判据误报）。修复方向：作者可见消息与探索观察摘要的渲染层对内部 ref 做作者可读替换/屏蔽（不能靠模型自觉）；已登记到 project-ledger 与 NEXT 候选。
  - **C11 判据语义冲突（待适配）**：C11 要求「同 run 多轮观察驱动」，而 G6 实模场景是跨 turn（多 run）触发压缩；本批 steers=1 + 跨 turn 补发 → C11 必然失败。需要在 A3 判据里区分「同 run 多轮（A3 原始）/跨 turn 多轮（G6 场景）」，或给 G6 场景单独的判据集（不得为通过而放宽不变量）。
  - **C3 页面细条**：截图前台竞争（捕获 Harness 窗口），页面证据需稳定窗口环境下重取。

- **实模批次（2026-11-11，cp5-real-06/07）**：原始 `native-b71-checks.json` 中 C1/C2/C6/C10/C11 为 true，C3/C4/C9 为 false，C5/C7/C8 为 null。C5 缺压缩后请求，C7 在多轮配置中未测，C8 无失败路径证据。
  - C11 跨 turn 适配（`424cc4cb`）：A3 原「同 run 多轮观察驱动」判据与 G6 跨 turn 场景冲突，按场景区分（跨 turn：steers 全观察驱动 + 绑定真实问题/选项 + 至少 1 个补发 turn 推进到终态；同 run 保持原判据，不放宽不变量）；观察证据口径修正为「问题文本 或 真实选项标题」（真实 strata 问题文本节点有时读不到，但选项标题可读且 answer_source=option 已记录）。
  - 页面证据采集前移（`6415098b`）：触发发生在补发 turn 的 run 执行中，`sendRequest` 阻塞到终态后 capture 时页面已进入失败/完成态、细条不再渲染——改为触发后立即 capture 细条+展开。复跑（cp5-real-07）仍缺细条：根因是**真实模型该 turn run failed 后页面进入失败态、整理细条未渲染（产品行为）**，不是 driver 时序。页面细条/展开四要素证据由确定性批次 `cp5-g6-det-04` 已取得（G6-5 pass），实模页面视觉证据按 known-gap 如实登记（不代签）。
  - C9（真实模型输出含 `chapter:<uuid>`）归 B86 机制修复（材料/返回结构化），不在 CP5 收口范围。
- **CP7 定论（2026-11-11）**：压缩对象/保留计数/covers 已是会话级（`session_view` + `plan_maintenance` 跨段）；新请求进入后首个 run 安全点即检查「会话历史中当前 turn 之前的更早交换」并压缩（cp5-real-05 实证：第 3 个 turn 的安全点压缩首轮交换）——**触发时机是安全点设计选择，不是压缩单位错误**；若作者仍要「请求前独立检查」再改（需 ADR 补充决策）。当前实现可关闭 CP7 待裁决项（除非作者另行要求）。

#### 8.6.5 依赖与顺序

CP5 依赖 CP2（请求由会话派生）+ CP3（压缩作用域/触发）+ CP4（投影等价/回查）；实模窗口与官方凭证另证（B82）；G6 在 CP5 前不得以机制层证据代签。

## 9. 剩余后果与阻塞

- G6 判据已进入现有原生 runner。页面细条、展开、同回合和跨回合分类、压缩后真实请求及重启重试证据见 §12。实模批次按各自覆盖的场景记结果。
- 历史批次复现 `chapter:<uuid>` 进入作者可见面。材料和返回的结构化整改归 [B86](B86-structured-model-materials-internal-ref-isolation.md)。作者已撤回该项实现，证据和裁决见 B86 原任务。
- 会话内原生调用号重复由 `RequestIR.normalize_provider_result/2` 在生产入口处理，判断协议和独立操作共用该规则。写锁内的过期整理计划回归与真实页面 A/B 交错证据见 §12。SQLite Sandbox 证据覆盖确定性冲突与原子回滚，真实多写者压测仍无批次证据。
- CP7 已裁定沿用 run 安全点触发。整理对象、保留计数和覆盖范围按会话计算。模型窗口设置界面由 [B85](B85-model-context-window-settings.md) 跟踪。
- G6 判据映射见 §8.6.2：C1–C11 覆盖 G6-2/3/4/5，G6-1 与 G6-6 的关键项（跨 turn ≥K 计数、当前 scope/作者原话不被折叠）由 §12 的只读对账日志覆盖，尚无 runner 机械断言。
- 读取规模边界（§8.4.3 D9 的实施选择）：`AuthoringSessionHistory.fetch/1` 全量读取会话历史，未加 `after_sequence`/limit 或投影后再读；长会话（>10 万 token 级）规模未实测，登记为已知边界，需要时按 D9 增加分页读端口（不得在调用方旁路）。

## 10. 决策与恢复指引

### 10.1 新会话开工交接（2026-11-08 立；2026-11-12 复核后更新）

- **入口顺序**：`tasks/NEXT.md` → 本文件 §7（CP 状态）→ §12（2026-11-11 完成度复核）→ §9（剩余后果与已知边界）→ ADR-0035 / VS-00L §16.x 落地说明（必要引用）→ B71 历史证据（只读）。
- **状态**：CP1–CP6 全部 done（分项与证据见 §7/§12）。已知缺口：C9 内部标识泄漏由 B86 跟踪（B86 未启动、实现已撤回）；G6-1/G6-6 无 runner 机械断言；真实多写者压测与长会话读取规模未实测；模型窗口设置 UI 归 B85。
- **继续工作前的验证**：`mix check`（含全量测试、xref、arch、ADR 追溯、I-CACHE）、`mix credo --strict`、`mix format --check-formatted`、`node scripts/check_module_size.mjs --check`、`bash scripts/ai_static_scan.sh --top 10`；场景不变量 I1/I2/I3/N-NARR/I-CACHE；原生页面批次入口见 §12 与 `scripts/native_b71_batch.sh`。
- **边界**：不改写已完成 CP 的行为语义；新增需求先判断是否属于 B81 范围或另立任务（B85/B86/B82）；下游承接关系以 §7.1/§7.3 为准。

## 11. 变更记录

- 2026-11-12：**独立完成度复核与文档/清理修复**：三份只读审计（B71 完成度、B81 完成度、clean 度/架构/文档漂移）交叉复核本任务 §12 结论；修复：§7.4 三表 todo→done、§8.3 旧回退结论（代码已删除）、§8.4/§8.5 标题、§8.5.2 例数、§10.1 交接、§4 边界（CP3/CP4 的 `novel_common` 与 VS-00L §16.2 修改登记）、§7.1/§7.2 状态；§8.6.2 补 G6 判据→C1–C11 映射；§9 补 G6-1/G6-6 无机械断言与读取规模边界。同批代码修复：删除 `TurnExecutionService` 旧 `authoring_transcript` 回退、checkpoint 版本收敛到 `AuthoringSessionLog.task_checkpoint_version/0`、`AgentObservation.artifact_created?/1` 统一 7 处 flow 谓词。索引漂移（`tasks/slices/README.md`、`apps/*/README.md`、VS-00L、08 §26）同日修复。
- 2026-11-08：立项 + 阶段 1 设计草案（作者批准 ADR-0035 后产出；未授权实现）。
- 2026-11-08：补充 §1.1 断链定位（schema 时间线 + 三项漏承接）与 §8.0 彻底重构/复用清单（作者确认：系统设计有、实现偏差；彻底重构但复用设计资料和实现）。
- 2026-11-10：**CP6 机制层实现（旧 `:session_transcript` 材料退役）**：判断材料「会话摘要」段与 conversation 供给删除（4356ec53）；domain 类型/assembler 来源/展示名 SSOT+codegen 删除（bc4d73ad）；测试按退役语义更新。验证：application 1370/0、web 196/0、首轮页面 19/19；**基线 web 与 CP6 版 web 均 196/0**，排除历史环境干扰。详见 §8.5.3。
- 2026-11-09：**CP6 实施尝试（已回滚）**：按 ADR-0035 决策 9 完成旧 `:session_transcript` 材料退役的生产+测试修改；application 全量 1370/0 通过，但 web 全量在 `WorkspaceChannelScopedEventsTest` 挂起（该测试不经判断链，疑似既有 slow/flake）；为保持门禁绿与不代签，回滚代码并登记验证注意与下轮拆分验证计划（§8.5.3）。
- 2026-11-10：**CP5 页面层多轮尝试（两次 FAIL，未闭环）**：`cp5-g6-01` 第一轮 awaiting_author 后 driver 未能产生第二轮真实请求（requests=1/triggered=false，观察提取为空）；修复观察提取（`cf1f6a0d`）后 `cp5-g6-02` 首轮直接完成（steers=0，真实模型首轮行为随机）——真实 strata 多轮路径不稳定，下一轮改用确定性 `ANSWER_MODE` 多轮 + 自动维护验证同 run 多回合→压缩触发→G6 请求。同时恢复此前被误删的 §8.6（CP5 验收设计：G6 分层取证）。证据与下一步见 §8.6.4b。**G6 不代签。**
- 2026-11-09：**CP4 机制层实现（会话级回查 + 投影等价）**：`AuthoringReplay.fetch_session/2`（会话级作者安全摘要）+ `TraceReplayService` 报告 `session_authoring_history`；新增 4 例机制测试（跨 run 摘要/作者安全/空会话/三类投影往返逐字节等价/恢复不改变投影）；run 级回查断言收窄到 `authoring_history`（会话级字段不参与错绑判定）；application+persistence 全量 1370/0。详见 §8.5.2。
- 2026-11-09：**CP3 收尾：段编解码职责拆分**：`checkpoint/1`/`restore_segment/1`/`append_checkpoint/2` 移入 `AuthoringCheckpoint`（AuthoringTranscript 558→500 行，符合 module-size ratchet；职责回到组装）；测试调用点与 alias 同步；application+persistence 全量 1366/0。
- 2026-11-09：**CP3 机制层实现（压缩作用域=会话历史）**：修正 CP1「段独立校验」与跨段 checkpoint 的架构冲突——新增段宽松恢复/checkpoint 追加，段校验升级为会话视图完整 IR 校验，压缩路径（显式+安全点）改在会话视图派生、checkpoint 追加本 run 段；新增机制测试与真实安全点跨 run 测试；application+persistence 全量 1366/0、首轮页面 19/19；§9 登记会话级 call_id 唯一约束。详见 §8.5.1。
- 2026-11-09：**CP2 机制层实现**：新增会话 refs 读端口/`AuthoringSessionHistory` 组装模块/判断请求派生接入（请求视图含历史、返回与持久化剥离段视图）；`authoring_session_history_test` 7 例、协议测试 +2、`b81_cp2_session_derivation_test` 2 例机制验收；I1/I2/I3 通过、首轮页面 19/19 PASS；页面多轮证据归 CP5。详见 §8.4.7。
- 2026-11-09：**CP2 开工裁决（作者「按推荐」）**：五项裁决冻结记录于 §8.4.6——不新增 novel_common 纯契约（application 内组装）、先 CP2 再 B78、当前 run 的 system/tools 覆盖历史、恢复语义冻结（本 run 段=stage_state，会话历史=请求派生，合并去重）、压缩阈值沿用 0.70/0.90；CP2 进入实现。
- 2026-11-09：**状态一致性修正与环境探测收口**：修正状态行/§7/§10.1 中 CP1「待门禁/提交」的过时表述为「已完成（实现/测试/门禁/页面证据/数据审计）」；环境探测第三/四次批次同因失败后登记「停止重试、待窗口恢复」，不重跑换分。
- 2026-11-09：**CP5 验收设计（G6 分层取证）**：新增 §8.6——真实多轮会话场景（观察驱动）、6 项 G6 机械判据、机制/页面/实模分层报告、5 条防伪反例（禁止 fixture 造 checkpoint/调阈值/写死输入/内存断言替代请求体/只证有 checkpoint）、依赖与顺序；只设计不实现、不代签。
- 2026-11-09：**真实数据质量审计 + B78 冲突面盘点**：对 native 批次 DB 验证会话消息/段头/refs/call_ids 一致性（无异常，见 §8.1.6）；§7.2 补 B78 拆分目标与 CP2 改动面重叠清单、顺序建议（先 CP2 再 B78）与 CP2 修改预算（新模块承载会话历史组装，避免 agent_run_server ratchet 超限）。
- 2026-11-09：**读取端口规模边界登记**：§8.4.3 新增 D9（CP2 按需增加 `after_sequence`/`limit` 或先投影再读取；CP1 不加分页，回查分页归 CP4）；§8.5.1 补长会话规模实测与压缩投影边界。
- 2026-11-09：**页面批次复跑环境失败登记**：first-consumer 复跑与第二 journey 批次同因（窗口激活 `activation_unconfirmed`/`external_driver_failed`）失败，19/19 正式证据保持自 cp1-regression-02；如实登记不重跑换分。
- 2026-11-09：**CP3/CP4/CP6 开工设计要点 + CP1 完成度结论**：新增 §8.5（压缩作用域/触发、投影等价与会话回查、旧材料退役的现状事实/改动面/风险/验收判据，只设计不实现）；§8.1.6 补 CP1 完成度结论（5 项交付的实现/测试/证据矩阵与边界声明）。
- 2026-11-09：**证据面收口与全仓残留审计**：`authoring_run_evidence.test.mjs` 夹具适配到会话级 canonical（18/18）；`scripts/lib/native_ui/*.test.mjs` 共 31 文件 619 tests 全绿；全仓 grep 确认 scripts/ 无旧列读取残留（target/ 为构建产物、tasks/docs 为历史记录）；第二 native 页面批次（b71-authoring-transcript）因窗口激活环境失败登记不代签；B81 §8.1.6/§9 更新。
- 2026-11-09：**CP1 页面回归证据补验与验收资产适配**：native 批次 19/19 PASS（真实 Tauri 页面）；修复 B71 证据工具链对旧 run 私有列的残留读取（改为会话级执行段）并适配 4 个脚本测试夹具（全绿）；修复 browser driver 与 46 §9.5 UI 契约的既有漂移（`aria-label="推理"` → 「本轮创作过程」区域）；§9 登记旧列消费者清单遗漏与全仓核对教训、页面证据收口状态。
- 2026-11-08：**CP2 开工设计草案（§8.4，未实现待裁决）**：基于 CP1 事实基础与当前代码事实定清请求派生算法（会话历史 + 当前 scope/作者输入）、run 段与会话历史边界、会话级 refs、恢复语义、窗口压力/压缩触发、novel_common 边界（推荐不新增）、多 profile 覆盖与 8 项不变量/6 项机械判据、预期写域与 5 个待裁决问题；只设计不实现、不代签。
- 2026-11-08：**SOLID/周边法则审计与改进**：新增 §8.4 原则审计表；按审计实施——段头 data 键契约单一来源（`AuthoringSessionLog.header_data_keys/0`，application 消费、漂移 fail-closed）、删除无消费者 `message_format_version/0`、`record_id`/`normalize` 收敛为入口一次、同义分支合并、`run_id` 重复取值收敛、`fetch_session_messages/1` 消费者注释。既有例外（TurnExecutionService 旧回退路径、ActionIdempotencyService 防御键）登记不扩大范围。
- 2026-11-08：**CP1 收口**：全量 `mix check` EXIT=0（3110/0）、credo/format/module-size 通过、静态扫描 20 passed/1 failed（仅既有 gitleaks 处置）、I1/I2/I3/N-NARR/I-CACHE 全 PASS；三轮独立审计（两份只读审计 + 两位 teammate 交叉复审）结论；门禁脚本 `task_done_check.mjs` 测试文件误判修复；测试 helper 去重与模块规模回落。
- 2026-11-08：**CP1 复核与实现落地**。只读审计（文档/契约一致性与代码路径盘点）登记的 P0 缺口（存储落点未裁决、逻辑模型缺 run/system/tools/refs 落点、校验重复实现、并发机制、行为不变判据）在 §8.1 全部关闭；文档修正：VS-00L 行号 99/221→100/222、ADR-0035 Proposed 残留与坏链、§16.6/§16.12 落地说明补齐、§7.4 承接补全。CP1 实现：会话级 canonical 存储（消息流 + run 段头）、单一写入事务、恢复/回查/durable 段引用迁移、run 级私有列按未发布原则退役；测试全量改造并新增机制测试。

## 12. 2026-11-11 完成度复核

| 范围 | 已成立的事实 | 仍需闭合 |
|---|---|---|
| CP1 | 会话消息由已有 `AuthoringSessionLog` 与 run 段头持久化。写锁内核对最新历史，重复覆盖的第二次提交整笔回滚。独立读取使用同一 SQLite 快照，提交内读取复用已有事务。 | 见 CP2/CP4 的共同读边界。 |
| CP2/CP3 | 步骤共用会话请求视图。规划草案和规划前使命从无当前执行段启动时均消费已落库会话历史，写回只含本段。压缩计划从闭合调用与原作者回合派生覆盖，canonical 入口拒绝仅含范围的 checkpoint。已采纳正文的版本由选中稿件与实际分页范围派生，并进入交错恢复后的 Strata 请求。 | 见 CP5 的真实页面证据与整仓验证。 |
| CP4 | `AuthoringReplay` 与请求装配共用持久层会话快照。坏段未知版本及段头行数不一致均被拒绝，正常空会话保留原义。三类投影的段往返等价已有回归。 | 暂无本轮快照与坏段边界缺口。 |
| CP5 | D1–D5 已通过。真实 Tauri/Strata 交错续行批次验证 A 待答、B 整理、A 恢复、A 完成后新一轮请求。C5/C6 通过，两个 checkpoint 均与首个后续报文绑定。另有真实重启及静默失败恢复批次通过。 | 两批分别覆盖交错续行及重启/失败恢复。历史批次复现的 C9 内部标识泄漏归 B86。 |
| CP6 | 旧列及旧材料类型已退役。AU09 现使用 canonical 双会话夹具，质量入口 6/6；从当前作者回合绑定两次实际 Provider 请求，验证历史隔离、作品背景及按需记忆观察。 | AU09 本批为外部 Chromium 产品页与确定性 Provider，未补原生 AX 或 live 模型行为。 |

**实模页面发现**。`b81-c5-c6-resume-01` 的 `a3-paused-2.jpg` 与对应 AX 树记录了同一 run 的第二次提问。消息流已经显示第二题，底部回答区仍显示第一题，选项禁用且提示「此问题暂不可回复」。原始 `native-transport.jsonl` 证实两条 `turn_result` 分别携带 `goal_version=1` 与 `goal_version=2` 的 open 问题和各自的 `author_choice`。当前问题应沿用输入路由的 run 与 goal 版本绑定。批次以 `resume_failed` 结束，实际 checkpoint 为 0，C5 缺证、C6 失败。两次 Provider 调用均已落盘 `started.emitted_at`，结束后模型槽为空。验收需从页面回答第二题，核对 ACK 与同一 run 恢复，再检查压缩后的实际请求。

**压缩后请求取证**。`b81-c5-c6-resume-02` 的 checkpoint 序号为 33 和 42，分别覆盖 3 对和 2 对原工具交换，均有 `covers.turn_range`。按同会话的 `started.emitted_at` 和精确 Provider run/call 引用配对两条首个后续原生请求，两次都显示精确覆盖集合且无已覆盖交换重放。独立核对原始 SQLite 和 wire 时，两次各保留 5 对未覆盖闭合交换且顺序一致，分别保留 4 条和 5 条原作者消息的字节及顺序，两条请求均带 scope。页面展开图在 `after-expanded.jpg`。runner 的总判据仍失败，原始结果为 C3 假阴性及 C9 实际内部词泄漏。模型槽结束时已清空。

**双题页面复验**。`b81-two-questions-01` 使用实模按正常产品入口发出两题。第二题的 `a3-paused-2.jpg` 和 AX 树显示「主角比对」「目击者确认」「旧档案互证」均可用。外部 driver 点选「旧档案互证」，两次回答各自引用版本 1、2 的问题且 ACK 为 accepted。第二次回答令同一 run 的 Provider 调用由 2 增至 3，SQLite 记录一个 completed run，`goal_version=3`。该专项没有触发压缩，C5/C6 以 `b81-c5-c6-resume-02` 取证。第二题可操作已恢复，首题的只读记录在这张截图仍显示旧的等待文案。

**判据收敛**。`after-maintenance.ax.txt` 中现行整理条是可用的 `AXButton`，accessible name 为「查看已整理的较早创作过程」。正式 verifier 识别这一现行控件后只读复评 `b81-c5-c6-resume-02`，C3 通过，C4/C5/C6 结果一致，C9 仍失败。原批次报告保持归档。独立 G6 探针的历史结论只作对账，当前判据由既有 `authoring_auto_maintenance_evidence.mjs` 持有。

**刷新与故障复验起点**。`b81-c7-c8-01` 使用现有 A3 直接续行路径，六个页面回合全部完成，实际请求峰值 80,048 tokens。各回合闭合工具交换数为 2、2、0、0、0、2。第六回合开始前只有 4 个较早交换，刚好等于保留数 K=4。第六回合新增的两个交换仍属当前回合，批次结束前没有 checkpoint，C7/C8 尚缺实际证据。原故障注入还调用了只读 `withDb`，C8 的 `errorEventCount >= 0` 无法证明失败确实发生。

**补发等待作者复现**。`b81-c7-c8-02` 从真实页面回答首题后，第一个 run 已完成。补发的 run 进入 `awaiting_author`，驱动随即等待普通输入，`input_ready` 超时。最终页面仍有待答问题，批次没有 checkpoint，重启与故障注入均未发生，应用和模型槽已清理。补发需沿用现有回答控件，按当次 ACK 绑定同一 run，确认继续或终结后再决定下一步。交错恢复专项可复用已有「开始新讨论」入口，让 A 保持待答时同会话启动 B。

**真实重启与失败重试**。`b81-c7-c8-03` 的 Tauri/Strata 批次 C1–C11 通过，共 17 次真实模型调用。前两个 checkpoint 为序号 27、45，分别覆盖 1、5 对原交换；按 Provider run/call 绑定的两条首个后续报文各保留 5 对未覆盖交换，分别保留 4、5 条原作者消息及其原序，两条均携带 scope。真实重启的 PID 从 66778 变为 93283，整理条仍可见，checkpoint 事件与消息均为 2→2。故障 run 的应用日志报 `checkpoint_persistence_failed`，作者回合完成，页面未提示本次整理失败，两类计数均维持 2。移除隔离库 trigger 后，新的作者回合完成并提交序号 62 的 checkpoint，覆盖 3 对原交换。该回合作为 C8 恢复取证，批次在它完成后收尾，未产生序号 62 之后的请求。应用、端口和 Strata 槽均已清理。原始证据在 `artifacts/slice-verify/b71-first-consumer-auto-maint-b81-c7-c8-03/`，独立报文对账在 `artifacts/b81-review/live-c7-c8-03-wire-canonical.log`。

**补发待答专项复验**。`b81-extra-question-01` 的补发 run 实际进入待答，新驱动从真实页面选择选项，`settle_author_choice_ack` 核对同一 run 的 accepted 与 `goal_version=2`，SQLite 记录该 run 为 completed。两次作者请求共 4 次真实模型调用，未触发 checkpoint，完整压缩场景的 verifier 因此报缺证。本批只取补发待答路径证据，C5–C8 以 `b81-c7-c8-03` 为准。

**交错恢复红灯**。真实 SQLite 测试先提交旧 run A 的闭合交换，再由新 run B 提交覆盖 A 调用的 checkpoint。随后恢复 A 返回 `checkpoint_unknown_call`。持久层保留了 A 交换先于 B checkpoint 的顺序，错误发生在请求视图组装。已提交部分应沿用会话序号，局部未提交消息接在其后，恢复结果仍只返回 A 执行段。未闭合工具交换能否由生产并发流程落盘仍需独立证明。

**并发提交红绿**。红灯中，B 与 C 基于同一份旧历史准备快照，两次写入均成功。C 的 checkpoint 重复覆盖 B 已覆盖的 call，使 A/B/C 恢复均失败。修复后，快照只负责 JSON 编码，现有 SQLite 写事务先取得锁，再用同一段校验核对实际提交的 run 和 canonical 段。绿灯断言 C 返回 `checkpoint_already_applied`，没有 run、段、消息或事件残留，A/B 仍可恢复，最新历史重规划得到 `nothing_to_compact`。问题发布、回答同走该事务，重复提交保持原回执短路。证据在 `artifacts/b81-review/stale-compaction-commit-red.log` 和 `artifacts/b81-review/atomic-targeted-final.log`。

**交错恢复页面红绿**。02 中 A 仍待答，B 完成后输入框进入回答语义，问题和选项却消失。问题条取列表末位，输入路由按 B31 选 A。修复后问题条、输入模式和控制坞沿用同一个 run 选择，终止确认绑定打开时的目标。「开始新讨论」只针对当前题，发出后恢复该题的正常语义。04 已捕捉到选项恢复，但共享 AX 等待器引用未定义的 `label` 仍误报缺控件，已用回归修复。05 在真实页面完成 A 四次回答、B 新讨论与 checkpoint、A 第五题回答并继续。B 的序号 27 checkpoint 覆盖 A 一个闭合交换。按原问题帧和 ACK 绑定恢复后 A 首个 Strata 请求 `prun_mwb2z31q_fo/pcall_mwb2z31q_fn`，验证精确覆盖、未重放、6 对保留交换、7 条作者原话及当前 scope 字节一致。证据在 `artifacts/b81-review/live-interleaved-resume-05-wire-canonical.log`。专项不包含重启或故障注入。A 完成时另有序号 36 的 checkpoint，结束前没有它之后的请求，因此原 A3 总检查仍未通过。

**交错专项复验与版本缺口**。07 在最终页面行为和事务实现上重复上述流程。A 第五题 ACK 为 accepted，目标版本 6，恢复请求 `prun_mwb3aeon_b6/pcall_mwb3aeon_b5` 保留 8 对交换、7 条作者原话、2 条带来源的观察和当前 scope。两条观察来自同名章歧义，版本为空。进一步追源发现 `ExplorationService.paged_chapter_observation` 输出章节引用和分页覆盖，未提供 `JudgmentProtocol.observation_payload` 可消费的 `versions`。下一步需在读取到已采纳正文的源头带出实际版本，再验证版本随观察进入后续请求。06 的 B 真实提出消歧问题，批次当时停在待答，驱动随后改为校验页面选项确属目标 run 后继续回答。专项 verifier 复用同一请求解析器，独立匹配实际 WS ACK、SQLite 事件和原生报文；错 run ACK 与缺失观察的两份反例均被拒绝。

**会话读端与正文版本补齐**。同一坏段先复现请求读端拒绝、作者回查误报成功。两条路径改为读取 `AuthoringSessionLog.fetch_session/1` 的同一事务快照并复用段头格式校验和行数对账，移除分开的生产读入口。正文页从已选定的场景采纳稿获取版本，按实际页的字节区间确定来源，阅读 Channel 仍投影原有字段。版本专项 02 在真实 Tauri 页面完成 A/B 交错。A 恢复请求 `prun_mwb40ysa_8s/pcall_mwb40ysa_8r` 的 chapter_read 观察携带实际稿件 revision 2，正文第 1–6000 字符与 SQLite 采纳稿逐字一致。B 输入明确指定章序号与分页偏移，本证据不判模型自主寻址。主 runner 因执行时同一 shell 源文件被修改而在收尾报解析错误，独立请求对账通过，记录在 `artifacts/b81-review/live-interleave-versions-02-selected-draft.log`。

**AU09 来源迁移**。现有夹具用同一组作者与助手消息建立展示 interactions 和 canonical 历史。外部页面打开历史只读会话再返回当前会话。实际调用 `pcall_mwb4h00e_7` 带当前会话作者消息与作品背景，未预装记忆正文；后续 `pcall_mwb4h04z_l` 以同一个工具调用 ID 携带已确认记忆观察。两次请求均排除历史只读会话文本。原文登记材料仍可能引用同一作者原话，verifier 必须找到独立的 prior author message，不能把登记引用当历史证据。质量入口 6/6，证据在 `artifacts/slice-verify/au09-au03-session-memory-layering-tauri/summary.json`。

**全量验证**。会话排序初版后端 3135 项通过，加入交错归属的三条回归后，`mix test --warnings-as-errors` 跑完 10 个 app，共 3138 个测试、0 失败。测试按默认配置排除 `integration` 和 `real_llm`。原生工作台首轮确定性验收 19/19，相关 Node 测试 140/140。全量与 Node 日志分别为 `artifacts/b81-review/full-mix-owner.log`、`artifacts/b81-review/node-owner-final.log`。

**校验职责**：`TranscriptCompaction` 由已闭合交换和作者消息生成覆盖事实，外部输入不提交 `turn_range`。`AuthoringCheckpoint` 先在解码边界核对 run 身份，再由 `to_request_ir/2` 校验一次会话视图，不在同一路径重验同一份 IR。证据脚本在 DB、WS 与日志的交界处按 ACK/调用身份绑定，避免用终局子回合的 turn_id 推测父回合。

实体存在性审核沿用 `work_sessions`、`AuthoringSessionLog`、`AuthoringSessionHistory`、`AgentRunFlows.AuthoringSession`、`RequestIR`、三类现有投影、`AuthoringReplay` 和正式原生验收判据。DB 消息行原有 run 归属，步骤内用它标记历史消息，避免按字节相等误删同文本的新作者回合。标记只属于临时请求视图，已有投影与持久化形状继续适用。

原则核对：SRP/SoC 由步骤入口负责生命周期、会话历史模块负责组装、持久层负责段提交，Wire 仍由 Provider 投影负责。OCP/LSP 保持三类投影使用同一 Request IR 和同一调用号语义，专业阶段不逐一追加分支。ISP/DIP/LoD 保留现有读端口与层间方向，Provider 无须读取会话表或了解执行段。CRP/DRY 通过现有步骤与历史组合复用规则。KISS/YAGNI 暂不加会话副本、版本兼容或另一个压缩触发器。

例：旧 run 已完成 `call-1` 至 `call-5`，本 run 的 checkpoint 只覆盖 `call-1`。专业阶段仍可把该会话投影给模型，旧作者原话与 `call-2` 保留，被覆盖的 `call-1` 交换只保留在 canonical。反例：Provider 在下一 run 重用一个原生调用号，判断返回与 canonical 落段必须引用同一个新号，原生号单独保留；也不能因历史作者文字与新输入完全一样而剥掉本次作者回合。

**交错续行专项预注册。** `b81-interleave-tail-01` 沿用版本专项 02 的第 1 章五题和第 2 章已采纳正文请求。使用现有真实 Tauri 工作台、`seed_judgment_explore_chapter_full_read.exs`、Strata 单槽 `iq3_s` 和既有批次窗口 `strata:4096`。A 回答四题后保留第五题，B 在同会话发起新讨论，随后返回原题恢复 A。若 A 完成并提交最后一次整理，从页面发送一条作者续问，要求按已核对的内容重述最后选择。续问只发送一次，若模型提问则沿用现有按实见选项作答和六次回答上限。沿用正式 C5/C6 判据，按同会话首个 `started` 绑定实际请求体和精确覆盖，按 SQLite 核对每个覆盖调用与结果的原序。交错专项仍独立核对 A 的问题、ACK、恢复请求和保留观察。重启与故障恢复的证据使用 `b81-c7-c8-03`，主 runner 仍报告 C1–C11 的原有结果。

**交错续行实模结果。** `b81-interleave-tail-01` 的外部 AX 驱动完成三次作者发送，共 9 次 Strata 调用。SQLite 记录 B 的 checkpoint 序号 27 和 A 的 checkpoint 序号 33。A 回答原题后，同一 run 的首个恢复请求 `pcall_mwbj11dv_75` 保留 5 对未覆盖交换、7 条原作者消息、当前 scope 和带来源版本的正文观察。A 完成后，第三次作者发送的首个请求 `pcall_mwbj18zb_a0` 与同一会话的 `started` 和新 run 精确绑定，原生报文携带 27、33 的精确覆盖，两个被覆盖交换均未重放。正式 C5/C6 和交错恢复专项均通过，Strata 槽已卸载。本批未执行重启和故障注入，主 runner 按 C7/C8 缺证退出 1，独立重启及故障证据见 `b81-c7-c8-03`。本批 C9 通过，先前复现仍由 B86 跟踪。证据在 `artifacts/slice-verify/b71-first-consumer-auto-maint-b81-interleave-tail-01/summary.json`。

同一第三轮报文按 SQLite 会话顺序独立核对，保留 4 对未覆盖交换、8 条作者消息及当前 scope，原文和观察字段与 canonical 一致。A 恢复报文中的正文观察也与 SQLite 采纳稿 revision 2 的第 1–6000 字符逐字一致。对账在 `artifacts/b81-review/live-interleave-tail-01-last-wire-canonical.log` 和 `artifacts/b81-review/live-interleave-tail-01-selected-draft.log`。真实 Tauri 规划入口的确定性批次 `b81-professional-planning-01` 通过 24 项判据，覆盖起草、重规划、同 run 两类候选与 Why 页面。

**专业入口与 canonical 收敛。** 两条回归从 SQLite 读取前一 run 的 canonical 段，经 `AuthoringSession.with_request_view/2` 调用实际规划草案和规划前使命入口。Provider 边界收到历史作者原话、原工具调用、同一调用 ID 的观察与来源引用，以及当前 base 和 scope。返回的本 run 执行段只保留本次工具及校验结果。`initial_session_history` 由步骤视图在无当前段时生成，专业操作直接消费这一契约。纯 `turn_range` 的红灯原先返回有效 IR，收紧后由现有 `Compaction.require_call_ids/1` 拒绝。三类 Provider 投影依照 canonical 的 `call_ids` 折叠，不重复校验形状。事务内的闭合、来源、版本及重复覆盖核对继续以实际提交时的会话为准。定向回归共 112 项通过，日志在 `artifacts/b81-review/checkpoint-professional-targeted-final.log`。

**收口验证。** 最终后端全量 3145 项、前端全量 491 项、原生驱动脚本全量 637 项，均为零失败。后端默认排除 `integration` 和 `real_llm`。格式、零警告编译、生成契约、依赖循环、Umbrella 边界、ADR 追溯、I1/I2/I3、N-NARR 和 I-CACHE 均通过。`bash scripts/ai_static_scan.sh --top 10` 的唯一扫描器红灯来自已处置的 6 项 gitleaks 历史发现，5 项为误报，1 项为已接受风险，阻断项为 0。最终代码的真实 Tauri 规划复验 `b81-professional-final` 通过 24 项。后端、脚本和静态扫描日志在 `artifacts/b81-review/{full-mix,node-native,static-scan}-checkpoint-professional.log`。AU09 质量入口的 6 项证据来自外部 Chromium 产品页及确定性 Provider，交错压缩和重启路径的真实 AX/Strata 证据见上文。


### G6 现役验收结构收敛（R19，2026-12-04）

上文 C11 为历史验收记录，不再作为现役 auto-maintenance 分支。现役路径为冻结 20+5 输入的交错/取消/重启恢复；C11 的 same-run/cross-turn 合成分支及专属测试退役，真实 answer-mode 独立消费者不变。保留 C1–C10、真实交错恢复、取消、后端重启与原摘要响应持久恢复判据。完整批次必须精确绑定 25 条普通发送、26 条 canonical 作者消息（含 A 回答）、25 个唯一 durable run、冻结原文字节、ACK、时序与终态；缺证不得签完整批次。独立 R01 compaction evaluator 不承担 G6 完整分母。既有 G6-1/6 记录与历史失败不改写，本轮仅补现役输入绑定并清理死分支，不代替当前源码下的真实模型/原生 G6 验收。

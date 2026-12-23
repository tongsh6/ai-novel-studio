# v3 状态与 Contract Atlas 草案

> 状态：历史设计草案（2026-05-02）；ADR-0037 已退役下述旧编排结构，历史语义与反例可供参考，不作为当前实现授权。 现役状态与契约以 [能力图谱](00f-capability-atlas.md)、[当前设计入口](README.md#当前入口) 和各最新作者裁决为准；保留本文中明确较新的业务裁决，不恢复旧状态。
>
> 角色：把 `00b` / `00d` / `02` / `03` / `04` / `05` / `06` / `07` 中出现的状态、contract、ADR 候选和垂直切面入口汇总成一张索引图。本文是 v3 从 Direction / Architecture 进入 Contract / ADR 的桥，不是最终 schema、不是 implementation plan。
>
> 相关文档：
>
> - `00-vision-and-engineering-roadmap.md` — v3 愿景、阶段门槛和工程推进方式
> - `00a-reading-map.md` — v3 阅读路径
> - `00b-end-to-end-dialogue-flow.md` — 一次 turn 的动态主链
> - `00d-runtime-architecture.md` — v3 运行时架构视图
> - `01-user-llm-workbench-interaction-model.md` — 用户、LLM、工作台交互模型
> - `02-dialogue-frame-and-micro-plan.md` — DialogueFrame / MicroPlan 协议草案
> - `03-capability-toolbox-contract.md` — Capability Toolbox 协议草案
> - `04-execution-orchestrator.md` — Execution Orchestrator 协议草案
> - `05-turn-behavior-and-state-model.md` — Turn Behavior 与状态模型草案
> - `06-memory-context-and-trace.md` — Memory、Context、Trace 与 Replay 草案
> - `07-workbench-ui-contract.md` — Workbench UI 消费契约草案
>
> 本文不做：
>
> - 不冻结最终字段名、枚举全集、JSON Schema 或数据库 schema
> - 不创建 Accepted ADR
> - 不拆 implementation plan
> - 不决定具体 umbrella app 的最终模块归属
> - 不定义 UI 视觉稿、组件结构或前端技术方案

---

## 1. 定位

`00c` 是一篇回填的总索引文档。

它写在 `07` 之后，不是因为它在体系上排在 `07` 后面，而是因为它必须等 `02-07` 形成足够材料后，才能准确索引：

```text
状态对象
→ contract 草案
→ ADR 候选
→ 第一批垂直切面入口
→ 后续证明方式
```

如果过早写 `00c`，它只能是空表或猜测。现在 `02-07` 已经分别定义了 Frame/Plan、Toolbox、Orchestrator、Behavior、Trace、UI 消费边界，`00c` 才能承担 atlas 的作用。

一句话：

```text
00c 不产生新的子系统；00c 把 v3 已经出现的关键对象纳入同一张可治理地图。
```

---

## 2. 使用规则

### 2.1 本文是索引，不是冻结

本文中的对象、字段、状态、ADR 主题和 slice 入口均处于草案层级。

不能因为某个名字出现在本文，就认为它已经可以直接进入代码实现。进入实现前至少还需要：

1. 对应 ADR 或 schema 草案明确。
2. 垂直切面文档回答 Contract / Invariant / Boundary / Consumer / Proof。
3. 代码改动范围与 umbrella 边界一致。
4. 测试与静态扫描路径明确。

### 2.2 Contract 成熟度

v3 contract 使用以下成熟度标记。

| 层级 | 名称 | 含义 | 是否允许直接实现 |
|---|---|---|---:|
| C0 | Concept | 只有概念和用途 | 否 |
| C1 | Draft Contract | 有候选字段、生命周期、不变量和消费者 | 否 |
| C2 | ADR Proposed | 已进入 ADR 草案，有替代方案和决策理由 | 否；只可作为 DAG planning input |
| C3 | ADR Accepted / Schema Draft | 决策已冻结，schema 或测试约束明确 | 可作为 implementation slice 输入 |
| C4 | Slice Proven | 已被垂直切面实现和验证 | 是 |

当前 `02-07` 大多处于 C1。`00c` 的责任是把 C1 对象整理成 C2 的入口。

### 2.3 Atlas 更新规则

新增或修改 v3 关键对象时，必须同步回答：

| 问题 | 含义 |
|---|---|
| Source | 最早在哪篇设计文档定义 |
| Owner | 哪个系统层负责生成或推进 |
| Consumer | 第一个真实消费者是谁 |
| Invariant | 它保护哪个系统不变量 |
| ADR | 是否需要冻结为 ADR |
| Slice | 第一条可证明它的垂直切面是什么 |

---

## 3. 总览图

```mermaid
flowchart TB
    AuthorInput[AuthorInput]
    Context[DialogueContext]
    Planner[Dialogue Planner]
    Frame[DialogueFrame]
    Plan[MicroPlan]
    Orchestrator[Execution Orchestrator]
    Decision[OrchestratorDecision]
    ToolReq[ToolRequest]
    ToolResult[ToolResult]
    Behavior[BehaviorState]
    TurnResult[TurnResult]
    UI[TurnResultViewModel / AvailableAction]
    Trace[DecisionTrace]
    Replay[Replay]
    ADR[ADR Backlog]
    Slice[Vertical Slice DAG]

    AuthorInput --> Context
    Context --> Planner
    Planner --> Frame
    Frame --> Plan
    Plan --> Orchestrator
    Orchestrator --> Decision
    Decision --> ToolReq
    ToolReq --> ToolResult
    ToolResult --> Orchestrator
    Decision --> Behavior
    Orchestrator --> TurnResult
    TurnResult --> UI
    Frame -. record .-> Trace
    Plan -. record .-> Trace
    Decision -. record .-> Trace
    ToolResult -. record .-> Trace
    Behavior -. record .-> Trace
    Trace --> Replay
    Frame --> ADR
    Plan --> ADR
    Decision --> ADR
    Behavior --> ADR
    UI --> ADR
    ADR --> Slice
```

这张图表达 contract 依赖，不表达最终模块调用路径。

关键读法：

1. `DialogueFrame` 是每 turn 的认知锚点。
2. `MicroPlan` 只是建议，不是执行授权。
3. `OrchestratorDecision` 是执行权、状态推进和降级的裁决记录。
4. `BehaviorState` 表示 durable 等待，不表示所有对话探索。
5. `TurnResult` 是 UI 与外部入口的 canonical 输出。
6. `DecisionTrace` 让系统能解释“为什么这样做或为什么没做”。
7. ADR 必须在垂直切面 DAG 之前完成最小冻结。

---

## 4. 主链对象索引

| 对象 | 来源文档 | 生成者 | 消费者 | 关键不变量 | ADR 候选 |
|---|---|---|---|---|---|
| `AuthorInput` | `00b`, `07` | UI / Channel / future batch entry | Dialogue Gateway / Planner | 作者输入只是输入，不直接改事实 | AuthorInput Envelope v3 |
| `DialogueContext` | `00b`, `06` | Context Assembler | Dialogue Planner / trace | 上下文必须可解释 omission | DialogueContext v3 |
| `DialogueFrame` | `02` | Dialogue Planner | MicroPlan / TurnResult / Trace | 每 turn 必有 frame | DialogueFrame v3 Schema |
| `MicroPlan` | `02` | Dialogue Planner | Execution Orchestrator | Planner 不能批准自己的 plan | MicroPlan v3 Schema |
| `CapabilityRegistryEntry` | `03` | Toolbox registry | Planner / Orchestrator / trace | disabled/deprecated 工具不能被正常引用 | Toolbox Registry v3 |
| `ToolRequest` | `03`, `04` | Execution Orchestrator | Toolbox / Trace | 工具调用必须有 provenance | ToolRequest v3 |
| `ToolResult` | `03`, `04`, `06` | Toolbox | Orchestrator / Planner / Trace | ToolResult 不直接等于生产事实 | ToolResult v3 |
| `TentativeArtifactSet` | `03`, `04`, VS-02A contract pack | Toolbox / Application | TurnResult / candidate card / Trace | AI 产物默认待采纳，不直接成为作品事实 | State Adoption Boundary v3 |
| `OrchestratorDecision` | `04` | Execution Orchestrator | Behavior / TurnResult / Trace | 执行权不属于 Planner | OrchestratorDecision v3 |
| `TurnPhase` / `TurnStatus` | `05` | Application / Orchestrator | UI / tests / replay | phase/status 必须兼容 behavior lifecycle | TurnPhase / TurnStatus v3 |
| `NextAction` | `05`, `07` | Orchestrator / TurnResult Builder | UI / ActionInput | UI 只能提交系统给出的 action | NextAction / AvailableAction v3 |
| `BehaviorState` | `05` | Orchestrator / Application | TurnResult / UI / Trace | durable behavior 必须 open / close / resolution | BehaviorState v3 |
| `DecisionTrace` | `06` | Trace Writer | replay / audit / UI summary | trace 必须能解释执行或不执行 | DecisionTrace v3 |
| `ReplayReport` | `06` | Replay service | developer / audit | 默认不重新调用 LLM | Replay v3 |
| `TurnResult` | `00b`, `04`, `05`, `06`, `07` | TurnResult Builder | UI / Channel / replay | 对外唯一稳定出口 | TurnResult Truthfulness v3 |
| `TurnResultViewModel` | `07` | API boundary / serializer | Workbench UI | UI 主渲染只消费 view model | TurnResultViewModel v3 |
| `ProjectionHint` | `07` | TurnResult Builder | UI read model refresh | refresh 不授权写入 | Projection Hint UI v3 |
| `AgentRun` | `contracts/UA-01`, ADR-0021 | Application AgentRun runtime | AgentEvent / AgentRunState / UI / Trace | AgentRun 不是作者 turn；bounded run 不强制 LongRunTask | AgentRun and Turn Boundary v3 |
| `AgentPlan` / `PlanStep` | `contracts/UA-01`, ADR-0031（承接历史 ADR-0022） | AgentRun loop / Workbench activity UI / Trace | AgentPlan 不是 MicroPlan；PlanStep 不是运行期 AgentStep | Agentic Loop Plan / Reasoning Authorship v3 |
| `AgentObservation`（求证观察） | `contracts/UA-01` §4/§4.1, `contracts/VS-00K` | AgentRun runtime / ExplorationService | 后续模型请求 / 准备判断 / writer / evaluator / replay | 观察不自动成为 Memory 或 canon；非 Base 作品知识必须有真实观察及来源/版本/覆盖（设计约束 #20） | ADR-0033（Accepted，2026-10-31；ADR-0030 已 Superseded；B71 CP2–CP4b 已实现确定性链路，2026-11-04 R1 已实现并通过确定性门禁） |
| `AgentEvent.author_narrative` | `contracts/UA-01`, ADR-0031（承接历史 ADR-0022） | Workbench activity UI / Trace / Replay | 作者可见过程叙述必须来自模型输出字节 | Agentic Loop Plan / Reasoning Authorship v3 |
| `LedgerEntry` | `contracts/VS-00F`, ADR-0026 | Ledger maintenance（采纳后 hook） | archive_read(ledgers) / progress_state_packet / 面板 / Trace | 账面=进度视图非事实本体；source_refs 非空（I-L1）；权威变更只经采纳 ∪ LOW 自动通过（I-L2） | ADR-0026（已落） |

### 4.1 Goal-centric 研究候选对象（C1 / Deferred）

以下来自 [`00e-goal-centric-runtime-architecture-review.md`](00e-goal-centric-runtime-architecture-review.md)，仅供后续愿景与元原则核对及作者研究，**暂不请求 R1–R7 裁决，不替代上表现行对象语义，不授权实现**。

| 候选对象 | 来源 | 生成 / 推进者 | 首个消费者 | 关键边界 |
|---|---|---|---|---|
| `Goal` | `00e` §5.1 | 逻辑 Goal coordinator | 持续作品目标 / WorkbenchProjection | 持久目标、成功条件、总预算与版本；Worker completed 不自动等于 Goal completed |
| `EventEnvelope` | `00e` §5.2 | Connector / 作者入口 / Durable Inbox | 规则过滤与模型分诊 | 外部负载不天然是作者命令；至少一次投递下接收与消费幂等 |
| `WorkItem` | `00e` §5.3 | Router / Execution Orchestrator | 调度器 / Worker | 调度、依赖、lease、预算分配与等待；不是 AgentPlan 复制品 |
| `AgentRun`（attempt 语义候选） | `00e` §5.4 | Worker / 统一 AgentRun runtime | AgentStep / Transcript / RunResult | WorkItem 的一次连续执行尝试；等待可挂起，恢复可新建 attempt |
| `RunResult` / `Suspension` | `00e` §5.4、§5.6 | AgentRun | Goal coordinator / WorkItem | 表达完成、挂起、失败、取消及结果 refs，不直接成为 canon |
| `WorkbenchProjection` | `00e` §5.6、§12 | Application projection builder | Workbench UI | 统一作者读模型；承接 ADR-0015 的 UI 不扩权，不让 UI 直读内部运行表 |

候选不变量 G1–G15 见 `00e` §15；作者接受后再纳入 §7 统一编号并修订 #9、AgentRun 等现行条目。当前 TurnResult、bounded / durable 和 LongRunTask 语义仍以现役 ADR / contract 为准。

---

## 5. 状态族索引

### 5.1 Turn 可见状态

| 状态族 | 来源 | 负责推进 | 消费者 | 必须冻结的问题 |
|---|---|---|---|---|
| `TurnPhase` | `05` | Application / Orchestrator | UI / tests | 阶段枚举、兼容矩阵、终态 |
| `TurnStatus` | `05` | Application / Orchestrator | UI / replay | waiting / executing / completed / failed 等语义 |
| `NextAction` | `05`, `07` | Orchestrator / TurnResult Builder | UI | action_type、target_ref、source_turn、幂等键 |
| `AvailableAction` | `07` | TurnResult Builder | UI | UI 可提交动作集合和 stale action 处理 |

核心判断：

```text
UI 可以呈现状态；
UI 不拥有状态；
UI 事件必须回到主链重新裁决。
```

### 5.2 Behavior 生命周期状态

| 状态族 | 来源 | 负责推进 | 消费者 | 必须冻结的问题 |
|---|---|---|---|---|
| `BehaviorState` | `05` | Orchestrator / Application | TurnResult / UI / trace | envelope、type、phase、status、resolution |
| `ClarificationBehavior` | `05`, `07` | Orchestrator | UI | 何时 durable、何时只自然追问 |
| `ConfirmationBehavior` | `04`, `05`, `07` | Orchestrator | UI / Tool dispatch | confirmation target、answer、重新 gate |
| `CancellationBehavior` | `05` | Orchestrator | UI / trace | cancel 对 pending action / tentative state 的影响 |
| `RecoveryBehavior` | `04`, `05`, `07` | Orchestrator | UI / replay | retry、narrow scope、terminal failure |

核心判断：

```text
不是所有不确定性都是 durable behavior。
只有阻塞下一步安全推进、需要跨 turn 等待、或会影响执行权时，才进入 BehaviorState。
```

### 5.3 执行裁决状态

| 状态族 | 来源 | 负责推进 | 消费者 | 必须冻结的问题 |
|---|---|---|---|---|
| `OrchestratorDecision` | `04` | Execution Orchestrator | TurnResult / trace | decision_type、status、reason_code |
| Gate result | `04` | Execution Orchestrator | DecisionTrace | gate 顺序、硬失败、软降级 |
| Idempotency state | `04`, `07` | Application / Orchestrator | UI / trace | 重复确认、重复 retry、并发冲突 |
| State adoption boundary | `04`, `05` | Orchestrator / domain boundary | persistence / projection | tentative 到 production 的条件 |

核心判断：

```text
MicroPlan 可以建议；
Orchestrator 才能裁决；
ToolResult 仍需 adoption / confirmation / policy 后才能成为生产事实。
```

### 5.4 Trace / Replay 状态

| 状态族 | 来源 | 负责推进 | 消费者 | 必须冻结的问题 |
|---|---|---|---|---|
| `ContextTrace` | `06` | Context Assembler / Trace Writer | replay / audit | context packet、omission reason |
| `FrameTrace` | `02`, `06` | Planner / Trace Writer | replay | frame 与 turn 的绑定 |
| `PlanTrace` | `02`, `06` | Planner / Trace Writer | replay | plan 与 decision 的绑定 |
| `ToolTrace` | `03`, `06` | Toolbox / Trace Writer | replay / audit | request/result/provenance |
| `BehaviorTrace` | `05`, `06` | Orchestrator / Trace Writer | replay | lifecycle open/close/resolution |
| `TraceSummary` | `06`, `07` | API boundary / redaction | UI | 可见性、脱敏层级、author/debug 区分 |
| `ReplayReport` | `06` | Replay service | developer / audit | 不调用 LLM的回放等级和差异报告 |

核心判断：

```text
Trace 是解释事实，不是 raw prompt dump。
UI 消费 trace summary，不直接消费内部 trace schema。
```

---

## 6. Contract Registry

### 6.1 Dialogue contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| `DialogueFrame` | `02` | TurnResult Builder / Trace Writer | 每个 turn 都能产生 frame |
| `frame_type` | `02` | Planner / tests | execution_candidate、clarification、confirmation 等语义不互相覆盖 |
| `MicroPlan` | `02` | Execution Orchestrator | plan 不包含批准权 |
| `stop_after_next_action` | `02`, `04` | Orchestrator | 默认只放行下一步 |
| `frame_trace_ref` | `02`, `06` | TurnResult / replay | TurnResult 能引用结构化认知依据 |

### 6.2 Toolbox contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| `CapabilityRegistryEntry` | `03` | Planner / Orchestrator | 工具能力可发现、可禁用、可版本化 |
| `ToolRequest` | `03`, `04` | Toolbox | 每次工具调用有 provenance 和 idempotency |
| `ToolResult` | `03` | Orchestrator / Planner | 工具结果不会绕过 TurnResult 和 trace |
| `TentativeArtifactSet` | VS-02A contract pack | TurnResult / Workbench candidate card | AI 生成内容是草稿或候选，不是正式作品事实 |
| `write_scope` | `03`, `04` | Orchestrator | 写入风险被 gate 拦截 |
| `budget_profile` | `03`, `04` | Orchestrator | 长跑或高成本动作不会悄悄执行 |

### 6.3 Execution contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| `OrchestratorDecision` | `04` | TurnResult Builder | allow/reject/downgrade/confirm 的结果可解释 |
| gate order | `04` | Orchestrator tests | 权限、预算、policy、scope 顺序稳定 |
| dispatch boundary | `04` | Toolbox | 未经批准的 ToolRequest 不会执行 |
| state adoption boundary | `04`, `05` | persistence / projection | tentative-first 不被绕过 |
| decision trace link | `04`, `06` | replay | 每个执行或拒绝都有 reason |

### 6.4 Behavior contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| `TurnPhase` | `05` | UI / replay | phase 与 status 不矛盾 |
| `TurnStatus` | `05` | UI / tests | waiting / terminal 状态闭环 |
| `NextAction` | `05`, `07` | UI | action 只能来自系统输出 |
| `BehaviorState` | `05` | TurnResult / UI | behavior 必须 durable open/close |
| `ConfirmationBinding` | `05`, `07` | Orchestrator | confirmation answer 绑定目标并重新 gate |
| `CancellationSemantics` | `05` | Orchestrator / trace | cancel 后 pending state 明确关闭 |

### 6.5 Memory / trace / replay contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| 对话中的作品决定 | [06 §4.5.5](06-memory-context-and-trace.md#455-对话中的作者决定)、[ADR-0038](adr/ADR-0038-work-author-decisions.md) | 工作台、作品档案、下一次创作请求 | 作者原句、逐项提交与当前效力可区分，同书跨会话可用，撤销后旧依据不复活 |
| `MemoryItem` | `06` | Context Assembler | memory provenance 和稳定性可追踪 |
| `DialogueContext` | `06` | Planner | context 是最小可解释包 |
| `DecisionTrace` | `06` | replay / audit | 能解释为什么执行或没有执行 |
| `TraceRedaction` | `06`, `07` | UI / audit | author/debug/replay 可见性不同 |
| `ReplayReport` | `06` | developer / audit | replay 默认不重新调用 LLM |
| 五本账与三态对账（LedgerEntry / hook.UPDATE_LEDGERS / ledger_reconciliation_v1） | `contracts/VS-00F`, `adr/ADR-0026` | prose_writing 上下文（progress_state_packet）/ 探索面 archive_read(ledgers) | I-L1 出处锚定、I-L2 采纳边界（自动通过=系统发起 TENTATIVE→ACCEPTED）、I-L3 探索可达、I-L4 规则确定性；M2 75 章书重放为 CP1 证明 |

### 6.6 UI contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| `TurnResultViewModel` | `07` | Workbench UI | UI 主渲染不读取内部对象 |
| 决策面注册表（S1-S7） | `07` §4.1, `adr/ADR-0024-decision-surface-registry-v3.md` | Workbench UI / TurnResult builder | 作者决策只经入册决策面进入主链（N-SURF）；S4/S7 现状按 B13B 校准：S4 降级为触发型（误判可复现/产品要求选项化澄清才开 DS04），S7 预算缺口路径已闭环、非预算 await 缩窄保留 |
| `ui_card` | `07` §4.2, `adr/ADR-0024-decision-surface-registry-v3.md` | Workbench UI | card 只表达系统已裁决状态；信息通告 lane，不携带可提交动作 |
| `AvailableAction` | `07` | Workbench UI | UI 不能发明 action |
| `AuthorActionInput` | `07` | Dialogue Gateway | action 回传必须重新进入主链 |
| `TraceSummaryView` | `07` | Workbench UI | trace summary 不泄露 raw prompt |
| `ProjectionHint` | `07` | frontend read model | projection refresh 不授权写入 |

### 6.7 AgentRun loop contracts

| Contract | 定义位置 | 首个消费者 | 必须证明 |
|---|---|---|---|
| `AgentPlan` / `PlanStep` | `contracts/UA-01` §2, `adr/ADR-0031-core-chain-semantics-narrowing-v3.md`（承接历史 ADR-0022） | AgentRun runtime / Workbench activity UI | `PlanStep` 只表达可见计划：有序、里程碑级（≈3–6，可跨多个运行期 AgentStep）、无 runtime 强制依赖 DAG；不是 `MicroPlan`、不是运行期 `AgentStep`、不能批量转 ToolRequest |
| 计划驱动机械推进 / 偏离信号族 D1-D7 | `adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md` | AgentRun runtime | 推进轨道＝模型起草并修订的 `AgentPlan`（N-PLAN）；无偏离信号时机械推进零 planner 调用；D1-D7 命中才做一次 evaluate+replan 合并调用；act 步单动作 MicroPlan re-gate 不变 |
| `AgentStepEvaluation` 或等价 evaluate 表达 | `adr/ADR-0022-agentic-loop-plan-reasoning-authorship-v3.md`；执行语义由 `adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md` 修订 | AgentRun loop | 结构尾巴 `evaluation_of_last {advanced, plan_holds, new_constraint}` 先于 `decision`、不批准执行不变；触发从「每步 planner 调用折带」修订为「observe 后确定性核对＋偏离信号（D1-D7）触发 evaluate+replan 合并调用」 |
| `AgentEvent.author_narrative` | `adr/ADR-0031-core-chain-semantics-narrowing-v3.md`（承接历史 ADR-0022） | Workbench activity UI | 作者可见过程叙述来自模型输出，不来自 `ProviderEvent.summary` / `AgentEvent.summary` / copy 常量 |
| `AgentEvent.author_narrative_source` | `adr/ADR-0031-core-chain-semantics-narrowing-v3.md`（承接历史 ADR-0022） | Trace / replay / N-NARR driver | `author_narrative` 字节能反查同一 run 内 ProviderOutput 的 refs、hash 与 byte range |
| `:author_reasoning` provider purpose | `adr/ADR-0031-core-chain-semantics-narrowing-v3.md`（承接历史 ADR-0022） | novel_agent provider execution / application projector | 承载作者安全叙事输出，不暴露 provider private reasoning / thinking / chain-of-thought |
| 判断驱动交互循环（判断①/② + 计划按需 + 探索两翼） | `adr/ADR-0025-judgment-driven-interactive-loop-v3.md`, `notes/2026-07-15-judgment-driven-interactive-loop.md` | AgentRun runtime / Workbench 文档流 UI | 判断分布全程、S1-S7 为一等暂停出口；是否制定计划由模型判断；探索只读低门禁且外部搜索产物必须是带来源的 tentative 设定候选；judgment 事件命名与探索 contract 由 CP1/CP5/CP6 冻结 |
| 求证式创作（Base / Requested Observation / Preparation / Evidence Usage） | `contracts/VS-00K-evidence-seeking-authoring-contract-pack.md`, `adr/ADR-0030-evidence-seeking-authoring-v3.md`（2026-10-29 Accepted，2026-10-31 由 ADR-0033/VS-00L 取代；实现：B71 CP2–CP4b 已完成确定性实现，2026-11-04 R1 已实现并通过确定性门禁） | 首个消费者为正文 writer 的后续真实 provider 请求；后续为规划/修订/evaluator/replay | 模型自主选择只读探索；观察进入后续请求；used refs 不越出 Base∪观察；缺口有界 replan/降级/问作者；两个未配置专用 packet 的要素复用同一链，实模与 stub 分证 |

---

## 7. 全局不变量总账

| # | 不变量 | 来源文档 | 首个证明方向 |
|---:|---|---|---|
| 1 | 每个 turn 必有 `DialogueFrame` | `00b`, `02` | reply-only turn contract test |
| 2 | `MicroPlan` 只是建议，不是授权 | `02`, `04` | Planner 输出不含 approved/ready_to_execute |
| 3 | Execution Orchestrator 是执行权唯一门禁 | `04` | 未经 decision 的 ToolRequest 不 dispatch |
| 4 | 默认只放行下一步安全动作 | `02`, `04`, `05` | multi-step plan 被 downgrade 或切断 |
| 5 | 工具调用必须有 `ToolRequest` / `ToolResult` / trace | `03`, `06` | tool trace completeness test |
| 6 | 写入默认 tentative，不直接 production write | `03`, `04`, `05`, VS-02A contract pack | adoption boundary test / artifact contract test |
| 7 | durable behavior 必须 open / close / resolution | `05`, `06` | behavior lifecycle trace test |
| 8 | 缺 slot 不自动等于 UI 字段表单 | `01`, `05`, `07` | clarification rendering contract test |
| 9 | `TurnResult` 是 UI 与外部入口 canonical 输出 | `00b`, `04`, `07` | UI 不读取内部 frame / trace schema |
| 10 | UI 只能提交 available actions 中的动作 | `07` | stale / invented action rejection test |
| 11 | candidate selection 不等于 adoption | `05`, `07` | selection 后不产生 production fact |
| 12 | confirmation answer 必须重新经过 gate | `04`, `05`, `07` | confirmation replay/idempotency test |
| 13 | trace summary 必须脱敏 | `06`, `07` | redaction visibility test |
| 14 | replay 默认不重新调用 LLM | `06` | replay no-provider-call test |
| 15 | projection hints 只触发刷新，不授权写入 | `07` | projection refresh no-write test |
| 16 | AgentRun 作者可见过程叙述必须有模型输出字节来源（N-NARR） | `adr/ADR-0031-core-chain-semantics-narrowing-v3.md`（承接历史 ADR-0022）, `notes/2026-07-01-agentic-loop-reasoning-stream-ui.md` | `author_narrative_source` 与 ProviderOutput 字节绑定 driver |
| 17 | （ADR-0025 改写）当存在计划时，计划必须由模型制定并维护，app 不得预制计划轨道；是否制定计划由模型判断，app 不得强制起草也不得按场景预分类；无计划循环的轨道 = judgment 事件链，同样禁止 app 预制创作决策（机械准备步除外）（N-PLAN） | `adr/ADR-0025-judgment-driven-interactive-loop-v3.md`, `adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md`, `notes/2026-07-15-judgment-driven-interactive-loop.md` | 有计划 run：plan 事件链 + native tool call 结构；无计划 run：judgment 链 + 无 app 预制轨道（driver 随 CP1 迁移） |
| 18 | 作者决策只能通过决策面注册表登记的决策面进入主链；ui_cards 不携带可提交动作（N-SURF） | `adr/ADR-0024-decision-surface-registry-v3.md`, `07` §4, `notes/2026-07-15-dialogue-flow-decision-surface-review.md` | TurnResult 产出扫描 driver（动作语义只来自 available_actions / 入册决策面）＋契约漂移注入测试（CP1） |
| 19 | 账面是进度视图非事实本体：LedgerEntry 断言必须有非空 source_refs（I-L1）；权威账面变更只经作者采纳 ∪ 系统发起的 LOW 风险 TENTATIVE→ACCEPTED（I-L2）；漂移规则确定性、模型不参与规则判定（I-L4）；账本落地与探索可达同批（I-L3） | `contracts/VS-00F` §5, `adr/ADR-0026-five-ledgers-three-state-reconciliation-v3.md` | 抽样回查 source_refs 存在性 + 对账运行前后权威层无 diff driver + archive_read(ledgers) 同批断言（VS-00F CP1） |
| 20 | （Accepted 设计；CI 待落实）观察因果：后续模型请求中的非 Base 作品知识必须能关联到本 run 的真实观察及其来源、权威性和版本/覆盖；不得有隐式侧路或把后续观察回写成首轮已知 | `contracts/VS-00K` §3–§5, `contracts/UA-01` §4.1, `06` §5.6 | Base/observation/provider 请求集合与血缘对账；只有工具日志没有后续请求消费则失败 |
| 21 | （Accepted 设计；CI 待落实）引用真实：`used_context_refs ⊆ 本次请求实际可见的 Base refs ∪ 此前实际观察 refs`；未读取 ref 不得获得证据信用，未报告记 unknown；不得修改 artifact 字节掩盖，tentative 新创作不要求旧来源 | `contracts/VS-00K` §4.3, `contracts/VS-00D` §11.4.2, `contracts/VS-00E` §16.11 | 注入未观察/跨作品/旧版本 ref，断言 unbound、处置和原始字节不变；缺自报告不得伪报空集 |
| 22 | （Accepted 设计；CI 待落实）求证有界：作品求证在统一 AgentRun 内只读执行，受权限、预算、no-progress、取消与恢复约束；act 重新过 gate，观察和推理不直接写 canon | `contracts/VS-00K` §3–§4, `contracts/UA-01` §4.1, `04` §4.1, `04a` §4.1 | 重复查询、预算耗尽、取消/恢复、production write 与 replay 测试；拒绝 Planner→Repo 旁路 |
| 23 | （Accepted 设计；CI 待落实）通用求证与诚实缺口：不得以领域专用 packet 代替通用求证；未知、冲突、过期、未读取必须显式，Base 足够不强制探索，真实模型行为与 stub 分证 | `00` §2.4, `contracts/VS-00K` §5–§7, `acceptance/author/AU-15` | 两个不同要素复用同一产品链；Base 负控制、未知/冲突、实模独立重复与保留措辞 |

这些不变量是后续 ADR 和垂直切面的主轴。任何实现计划如果不能指向其中至少一个不变量，就很可能不是承重垂直切面。

---

## 8. ADR Backlog

### 8.1 Batch A：主链与执行权

第一批 ADR 应先冻结会影响所有 slice 的主链对象。

| ADR 候选 | 状态 | 来源 | 为什么优先 | 阻塞内容 |
|---|---|---|---|---|
| DialogueFrame v3 Schema | Accepted：`adr/ADR-0001-dialogue-frame-v3.md`；VS-00 contract pack：`contracts/VS-00-reply-only-contract-pack.md` | `02` | 每 turn 必有，是 trace 和 replay 的根 | 所有 turn slice |
| MicroPlan v3 语义与最小 Contract | Accepted：`adr/ADR-0002-micro-plan-v3.md`；VS-01 contract pack：`contracts/VS-01-execution-authority-contract-pack.md` | `02`, `04` | Planner 到 Orchestrator 的协议必须稳定 | tool / behavior / confirmation slice |
| Planner Authority Boundary | Accepted：`adr/ADR-0003-planner-authority-boundary.md`；VS-01 contract pack：`contracts/VS-01-execution-authority-contract-pack.md` | `02`, `04` | 防止 Planner 批准自己的执行 | 所有执行 slice |
| OrchestratorDecision v3 | Accepted：`adr/ADR-0004-orchestrator-decision-v3.md`；VS-01 contract pack：`contracts/VS-01-execution-authority-contract-pack.md` | `04` | 执行裁决要能解释和测试 | ToolRequest / TurnResult / trace slice |
| Execution Gate Order v3 | Accepted：`adr/ADR-0005-execution-gate-order-v3.md`；VS-01 contract pack：`contracts/VS-01-execution-authority-contract-pack.md` | `04` | 权限、预算、policy 顺序必须稳定 | 高风险动作和 adoption slice |
| 主链语义收敛（逐步执行 / 统一裁决 / 输出与来源边界） | **Superseded（2026-10-31，替代者 ADR-0033；原则承接；实现迁移由 B71 承接：2026-11-04 R1 已实现并通过确定性门禁）**：`adr/ADR-0031-core-chain-semantics-narrowing-v3.md`；评审矩阵：`tasks/slices/B49-core-semantics-and-adr-review.md` | ADR-0001/0002/0003/0004/0007/0012/0013/0015/0022/0023/0025、B13b 裁决 | 普通回复与执行轮均有统一 OrchestratorDecision，trace 同源派生；保留逐步执行，治理旧动作、分层校验与真实入口来源；B71 CP2–CP4b 已实现确定性链路 | B01 Planner 语义、B43 Gate/blocked、B45 schema legacy、B12 S7；ADR-0022 状态处置 |

### 8.2 Batch B：状态、行为与写入边界

**作者人物设定（2026-12-13）**　按[对话决定与人物查阅](contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#对话定下人物设定)核对。人物编号在作者明确创造人物时产生，可先于小传存在。决定编号标明具体取舍，版本标明其当前内容，姓名只供显示和查阅。作者采纳第一份小传时沿用原人物编号。

| ADR 候选 | 状态 | 来源 | 为什么优先 | 阻塞内容 |
|---|---|---|---|---|
| 作品内的作者决定 | [ADR-0038](adr/ADR-0038-work-author-decisions.md) · Accepted | 06 §4.5.5、07 §2.5、VS-04、VS-00G | 明确取舍应跨会话生效，不能把旧聊天或模型复述当授权 | 作者来源、逐项提交、调整撤销、按需读取 |
| 作者编辑作品概览 | [ADR-0039](adr/ADR-0039-author-work-profile-editing.md) · Accepted | 07 §4.1、UI43 §4.1、VS-04、B101 | 作者直接保存不依赖模型，旧方案不得覆盖新值 | 活跃会话操作、字段来源、版本与后继取材 |
| 人物原文、经历与未定稿 | [ADR-0040](adr/ADR-0040-character-passages-and-drafts.md) · Accepted | UI43 §5.2、VS-00G | 找人不应依赖先选一份小传，原句和推断须可区分 | 目录查阅、来源核定、跨会话重读 |
| TurnPhase / TurnStatus v3 | Accepted：`adr/ADR-0006-turn-phase-status-v3.md`；VS-03 contract pack：`contracts/VS-03-behavior-lifecycle-contract-pack.md` | `05` | UI 和 replay 都要消费 | UI action / behavior slice |
| NextAction / AvailableAction v3 | Accepted：`adr/ADR-0007-next-action-available-action-v3.md`；VS-03 contract pack：`contracts/VS-03-behavior-lifecycle-contract-pack.md` | `05`, `07` | 前后端动作回传必须稳定 | UI roundtrip slice |
| BehaviorState v3 | Accepted：`adr/ADR-0008-behavior-state-v3.md`；VS-03 contract pack：`contracts/VS-03-behavior-lifecycle-contract-pack.md` | `05` | durable 等待态是跨 turn 核心 | clarification / confirmation slice |
| Confirmation Binding v3 | Accepted：`adr/ADR-0009-confirmation-binding-v3.md`；VS-03 contract pack：`contracts/VS-03-behavior-lifecycle-contract-pack.md` | `04`, `05`, `07` | confirmation 不能只是前端 modal | confirmation execution slice |
| State Adoption Boundary v3 | Accepted：`adr/ADR-0010-state-adoption-boundary-v3.md`；VS-04 contract pack：`contracts/VS-04-adoption-boundary-contract-pack.md` | `03`, `04`, `05`, `07` | ToolResult 到生产事实的门禁 | candidate adoption slice |

### 8.3 Batch C：工具、trace、UI 消费

| ADR 候选 | 状态 | 来源 | 为什么优先 | 阻塞内容 |
|---|---|---|---|---|
| Toolbox Registry v3 | Accepted：`adr/ADR-0011-toolbox-registry-v3.md`；VS-02 contract pack：`contracts/VS-02-tool-provenance-contract-pack.md` | `03` | tool 可发现、可禁用、可版本化 | capability invocation slice |
| ToolRequest / ToolResult v3 | Accepted：`adr/ADR-0012-tool-request-result-v3.md`；VS-02 contract pack：`contracts/VS-02-tool-provenance-contract-pack.md` | `03`, `04`, `06` | 工具调用必须可回放 | tool trace slice |
| DecisionTrace v3 | Accepted：`adr/ADR-0013-decision-trace-v3.md`；VS-02 contract pack：`contracts/VS-02-tool-provenance-contract-pack.md` | `06` | 所有执行和不执行都要解释 | replay / audit slice |
| Trace Redaction v3 | Accepted：`adr/ADR-0014-trace-redaction-v3.md`；VS-05 contract pack：`contracts/VS-05-ui-roundtrip-contract-pack.md` | `06`, `07` | UI 不能展示内部敏感 trace | UI trace summary slice |
| TurnResultViewModel v3 | Accepted：`adr/ADR-0015-turn-result-view-model-v3.md`；VS-05 contract pack：`contracts/VS-05-ui-roundtrip-contract-pack.md` | `07` | UI 主消费 envelope 要稳定 | Workbench UI slice |
| Projection Hint UI v3 | Accepted：`adr/ADR-0016-projection-hint-ui-v3.md`；VS-04 contract pack：`contracts/VS-04-adoption-boundary-contract-pack.md` | `07` | refresh 和 write 边界要分清 | projection refresh slice |
| ReplayReport v3 | Accepted：`adr/ADR-0017-replay-report-v3.md`；VS-06 contract pack：`contracts/VS-06-replay-surface-contract-pack.md` | `06` | replay 默认不调用 provider | replay explanation slice |
| Agentic Loop 计划可视化、评估重规划与叙事作者权 | Superseded（2026-10-30，替代者 ADR-0031）：`adr/ADR-0022-agentic-loop-plan-reasoning-authorship-v3.md`；来源：`notes/2026-07-01-agentic-loop-reasoning-stream-ui.md`、`contracts/UA-01-unified-agent-run-loop-contract-pack.md` | `UA-01`, `06`, `07`, ADR-0021/0013/0014/0015 | 历史提案保留；当前计划/叙事规则见 ADR-0031，评估与调用协议见 ADR-0023/0025 | `agentic-loop-plan-replan-reasoning` slice；AgentPlan/PlanStep、AgentEvent `author_narrative_source`、`:author_reasoning` provider purpose、N-NARR driver |
| Agentic Loop 计划驱动执行与调用经济学 | Proposed：`adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md`；来源：`notes/2026-07-04-agentic-loop-plan-driven-execution.md`、`tasks/slices/UA01-bounded-run-single-candidate-termination.md` | `UA-01`, ADR-0021/0022 | 逐步 pick-one 的调用经济学（conversation=7/prose=6 每轮）、坏 JSON 灭 run 与僵尸 run 同根；冻结计划驱动机械推进与偏离触发 replan | `agentic-loop-plan-replan-reasoning`（共享）＋「无偏离直通」scenario；AgentPlan 修订语义、AgentRunPolicy 候选预算、偏离信号族、N-PLAN driver |

### 8.4 Batch D：AI 引导式创作三层 + Message 契约

| ADR 候选 | 状态 | 来源 | 为什么优先 | 阻塞内容 |
|---|---|---|---|---|
| AI-Guided Authoring Three-Layer + Message Contract | Proposed：`contracts/VS-00D-ai-guided-authoring-contract-pack.md`；验收入口：`acceptance/author/AU-11-ai-guided-authoring.md`；slice 入口：`tasks/slices/v3/VS-00D-ai-guided-authoring-message-contract.md` | `00`, `01`, `02`, `06`, `08`, `VS-00C`, `AU-11` | 收束小说层 / 当前作品层 / 本轮引导层的分工，以及这些分层如何落到每次 AI 调用的 message envelope，防止 AI 引导能力只停留在 prompt 文案 | Planner 引导判断、AIMessageEnvelope、DialogueFrame schema 演进、DialogueContext 作品状态投影、CreativeProvider 输入契约、trace 重建 |
| 求证式创作：最小供给、Run 级探索与证据闭环 | Accepted（2026-10-29；2026-10-31 由 ADR-0033/VS-00L 取代）：`adr/ADR-0030-evidence-seeking-authoring-v3.md`、`contracts/VS-00K-evidence-seeking-authoring-contract-pack.md`；验收：`acceptance/author/AU-15-evidence-seeking-authoring.md`；执行：`tasks/slices/B39-evidence-seeking-authoring.md`（重锚 B71 CP3/CP4） | `00` §2.4, `00b/00d/06/08`, `VS-00C/00D/00E`, `UA-01`, ADR-0023/0025 | 防止 APP 以固定 packet 无限追赶模型信息需求；明确 Base/观察分账、创作 run 求证、证据引用与通用实模验收 | B39 CP0 文档对账 → CP1 正文 run 求证；设计约束 #20–#23 已接受；B71 CP2–CP4b 已实现确定性链路（2026-11-04 R1 重构中），真实模型语义与 CP5 未收口 |

### 8.5 ADR 编号与状态建议

v3 ADR 目录建议独立于 v2：

```text
docs/design/adr/
  README.md
  ADR-0001-dialogue-frame-v3.md
  ADR-0002-micro-plan-v3.md
  ADR-0003-planner-authority-boundary.md
  ADR-0004-orchestrator-decision-v3.md
  ADR-0005-execution-gate-order-v3.md
```

ADR 状态建议先使用：

| 状态 | 含义 |
|---|---|
| Proposed | 已成文，等待评审 |
| Accepted | 已冻结，后续实现必须遵守 |
| Superseded | 被新 ADR 替代 |
| Deferred | 需要实现反馈或更多探索后再决定 |

---

## 9. 垂直切面入口候选

本节不是 slice DAG，也不是 implementation plan。它只给出后续 `tasks/slices/v3/DAG.md` 可以排序的候选入口。

### 9.1 VS-00：Reply-only DialogueFrame + TurnResult + Trace

| 问题 | 回答 |
|---|---|
| Contract | `AuthorInput`、`DialogueContext`、`DialogueFrame`、`TurnResult`、`DecisionTrace` |
| Invariant | 每 turn 必有 frame；reply-only 也必须可回放 |
| Boundary | 切过 web/application/agent trace 边界；不碰 persistence production write |
| Consumer | Application test 或 Channel response |
| Proof | 输入普通创作讨论，输出 TurnResult，trace 可解释未调用工具 |

价值：这是最小主链，不引入工具和写入，适合证明 v3 不再 Router-first。

### 9.2 VS-00A：模糊创作想法的自然探索闭环

| 问题 | 回答 |
|---|---|
| Contract | `AuthorInput`、`DialogueContext`、`DialogueFrame.frame_type=exploration`、`ExplorationPolicy`、`CandidateDirectionSet`、`TurnResult`、`DecisionTrace` |
| Invariant | 每 turn 必有 frame；缺 slot 不自动等于 UI 表单；TurnResult 是 canonical 输出；reply / exploration 也必须可回放 |
| Boundary | 切过 web / application / agent planner draft / TurnResult / trace；不碰 tool dispatch、durable behavior、production write 或 adoption |
| Consumer | Application contract test 或 Channel response |
| Proof | 输入“我想写一个赛博修仙，但还没想好”，输出自然探索回应和 2-3 个候选方向；不得打开机械字段表单 |

价值：证明 v3 第一体验是 AI 陪作者展开想法，而不是工作台要求作者补字段。

### 9.3 VS-00B：带着当前小说上下文回应

| 问题 | 回答 |
|---|---|
| Contract | `DialogueContext`、`CurrentWorkSnapshot`、`MemoryContextSummary`、`ContextSourceRef`、`DialogueFrame`、`TurnResult`、`DecisionTrace.context_refs` |
| Invariant | Planner 不直接读全量数据库；上下文组装可 trace；缺上下文时不编造作品事实 |
| Boundary | 切过 application context assembly / persistence read model 或测试 stub / agent planner input / TurnResult / trace；不让 agent 直接访问 Repo；不写 production state |
| Consumer | Application context assembly test 或 planner contract test |
| Proof | 同一句“把主角动机改得更狠一点”，有当前作品上下文时引用真实设定；无上下文时诚实说明缺上下文 |

价值：证明 v3 是小说工作台，不只是可追踪聊天器。

### 9.3A VS-00D：AI 引导式创作三层 + Message Contract

| 问题 | 回答 |
|---|---|
| Contract | 小说层（通用创作判断框架）、当前作品层（DialogueContext 作品状态投影）、本轮引导层（DialogueFrame / MicroPlan 中的 AI 语义判断）、AIMessageEnvelope（三层 message 投影） |
| Invariant | AI 必须参与创作语义判断；作品状态必须有来源；AI 判断不能越过 Orchestrator 和作者采纳边界；每次创作相关 AI 调用必须能重建三层 message 来源与缺失处理 |
| Boundary | 切过 application context assembly / agent planner / domain frame validation / execution gate / trace；不新增并行 Router 或让 provider 自行读取 Repo |
| Consumer | Planner message、DialogueFrame/Trace、MicroPlan、CreativeProvider tool input、QualityDiagnosis / MemorySummary 后续调用 |
| Proof | 输入“这一章不够爽，主角赢得太轻了”，系统能指出关注冲突/代价/读者回报/主角能动性；缺当前章上下文时明确缺失；trace 能重建 NovelLayer / WorkState / TurnGuidance 三层 message；若进入重写仍需 Orchestrator 裁决 |

价值：把“AI 像创作伙伴”从体验口号落成三层 contract，明确未来实现应增强现有 Planner / DialogueFrame / DialogueContext / MicroPlan / Provider，而不是另起一套黑箱 agent。

### 9.4 VS-01：MicroPlan 被 Orchestrator 降级或要求确认

| 问题 | 回答 |
|---|---|
| Contract | `MicroPlan`、`OrchestratorDecision`、`NextAction`、`BehaviorState` |
| Invariant | Planner 不能批准执行；Orchestrator 默认只放行下一步 |
| Boundary | 切过 application/agent/toolbox decision 边界；不执行真实写入工具 |
| Consumer | Orchestrator contract test / TurnResult Builder |
| Proof | 给出多步或高风险 plan，系统产生 downgrade 或 confirmation TurnResult |

价值：这是执行权结构的第一条承重证明。

### 9.5 VS-02：ToolRequest / ToolResult / ToolTrace 闭环

| 问题 | 回答 |
|---|---|
| Contract | `CapabilityRegistryEntry`、`ToolRequest`、`ToolResult`、`ToolTrace`、`DecisionTrace` |
| Invariant | 未经 decision 的 ToolRequest 不 dispatch；每次工具调用都有 trace；ToolResult 不直接等于 production fact；replay 默认不调用 provider |
| Boundary | 切过 application approving decision / agent toolbox runtime / trace coordination；不写 domain production state；不让 web 或 frontend 直接调用 toolbox |
| Consumer | Replay / audit test |
| Proof | 一个 read-only 或 validation tool 调用能从 decision 到 request/result/trace 完整 replay |

价值：证明 toolbox 是后台能力层，不是 UI 工具按钮集合。

### 9.6 VS-02A：AI 创作草稿与待采纳产物

| 问题 | 回答 |
|---|---|
| Contract | `DialogueContext`、`MicroPlan`、`ToolRequest`、`ToolResult`、`TentativeArtifactSet`、`TurnResult`、`DecisionTrace` |
| Invariant | Orchestrator 是唯一门禁；工具调用有 trace；AI 产物默认 tentative；candidate selection 不等于 adoption；replay 默认不调用 provider |
| Boundary | 切过 application decision / agent creative tool runtime / TurnResult / trace；不写 production state；不让 ToolResult 直接变成 adopted state |
| Consumer | Application artifact contract test 或 Workbench candidate card |
| Proof | 生成角色设定或章节片段时只产生待采纳草稿；TurnResult 明确这是草案；未经过选择和 adoption 不写入权威作品事实 |

价值：证明 v3 不只是能聊天和解释，而是能真正产出小说创作材料；同时保护作者的正式作品不被 AI 自动改写。

### 9.7 VS-03：Clarification / Confirmation Behavior 生命周期

| 问题 | 回答 |
|---|---|
| Contract | `BehaviorState`、`TurnPhase`、`TurnStatus`、`AvailableAction` |
| Invariant | durable behavior 必须 open / close / resolution；缺 slot 不自动展示字段表 |
| Boundary | 切过 application state / TurnResult / UI action ingestion；不碰最终 UI 视觉 |
| Consumer | Workbench action roundtrip 或 application behavior test |
| Proof | 用户回答 clarification 或 confirmation 后，behavior 关闭并留下 trace |

价值：证明等待态不是一次性前端状态，而是可审计主链状态。

### 9.8 VS-04：Candidate selection 与 adoption 边界

| 问题 | 回答 |
|---|---|
| Contract | `CandidateSet`、`AuthorActionInput.choose_candidate`、`AvailableAction`、`AdoptionDecision`、`AdoptionBoundary`、`ProjectionHint`、`DecisionTrace`、`StateTrace` |
| Invariant | candidate selection 不等于 adoption；ToolResult 不直接等于 adopted state；projection hint 不授权写入 |
| Boundary | 切过 UI action / application adoption boundary / domain pure validation / projection read model / trace；不让 frontend 直接写 production；不让 agent ToolResult 直接变 canon |
| Consumer | Workbench candidate card / projection refresh test |
| Proof | 选择候选后只产生 adoption evaluation、confirmation 或 adopted state trace，未授权不写生产事实 |

价值：保护“LLM 创作伙伴给方向”与“系统正式采纳事实”的边界。

### 9.9 VS-05：UI AvailableAction roundtrip

| 问题 | 回答 |
|---|---|
| Contract | `TurnResultViewModel`、`AvailableAction`、`AuthorActionInput` |
| Invariant | UI 只能提交系统给出的 action；stale action 必须重新校验 |
| Boundary | 切过 web/API boundary/frontend contract；不要求最终视觉系统 |
| Consumer | Workbench UI smoke test 或 API contract test |
| Proof | invented/stale action 被拒绝，合法 action 回到主链并产生新 TurnResult |

价值：证明 UI 是 contract consumer，不是状态机发明者。

### 9.10 VS-06：Trace summary 与 replay explanation

| 问题 | 回答 |
|---|---|
| Contract | `DecisionTrace`、`TraceSummaryView`、`ReplayReport` |
| Invariant | trace summary 脱敏；replay 默认不调用 LLM |
| Boundary | 切过 trace store/replay/API redaction；不暴露 raw prompt 给作者主流程 |
| Consumer | Replay console / UI trace summary |
| Proof | 同一个 turn 可生成 author-safe summary 和 developer replay report |

价值：证明 v3 的审计不是日志堆积，而是可解释、可分层可见的系统能力。

### 9.11 UA-01A：Agentic Loop 计划、评估重规划与作者叙事来源

| 问题 | 回答 |
|---|---|
| Contract | `AgentPlan` / `PlanStep`、`AgentStepEvaluation` 或等价 evaluate 表达、`AgentEvent.author_narrative`、`AgentEvent.author_narrative_source`、ProviderOutput author-safe narrative refs |
| Invariant | AgentPlan 不是 MicroPlan；每个 act step 仍重新经过 Orchestrator；作者可见过程叙述必须有模型输出字节来源（N-NARR）；replay 默认不调用 LLM |
| Boundary | 切过 application AgentRun loop / novel_agent provider execution / common AgentEvent contract / trace-replay / frontend 工作详情；不让 frontend 拼叙事，不让 provider 遥测进入作者叙事面，不绕过 MicroPlan gate |
| Consumer | 真实工作台 AgentRun 工作详情、trace/replay driver、后续 `agentic-loop-plan-replan-reasoning` 场景 |
| Proof | 输入一个计划前提不成立的创作请求，真实页面展示 v1 计划、探索/评估、v2 重规划和完成态；所有作者可见叙述均能通过 `author_narrative_source` 反查同一 run 的 ProviderOutput 字节 |

价值：证明 AgentRun 不只是 observation-led 单步选择器，而是有可检视计划、评估、重规划和模型作者权的创作协作 loop。

---

### 9.12 B39：求证式创作——最小供给、Run 级探索与证据闭环

| 问题 | 回答 |
|---|---|
| Contract | `contracts/VS-00K-evidence-seeking-authoring-contract-pack.md`（原则）+ `adr/ADR-0033`/`contracts/VS-00L`（2026-10-31 取代 ADR-0030 的实现契约）；消费 00 §2.4、UA-01 §4.1、VS-00C §3.6、VS-00D §11.4.2、VS-00E §16.11 |
| Invariant | 已接受的设计不变量 #20–#23（运行时与 CI 待落实）：观察因果、引用真实、求证有界、通用求证与诚实缺口；I1/I2/I3、N-NARR、adoption 与 Orchestrator 门禁不变 |
| Boundary | 主要为 application AgentRun flows / 共享探索 / 准备与证据视图；domain 纯校验；agent 复用 ProviderExecution；persistence 优先复用观察与 trace；web/frontend 复用真实入口，不建第二 runtime 或旁路页面 |
| Consumer | 首个为正文 writer 的后续真实 provider 请求；作者通过 WorkspaceChat 活动、候选、Why/Replay 看到依据；后续为规划、修订、evaluator |
| Proof | 外部自动化真实 Tauri + AU-15：Base 足够负控制、人物承诺/关系细节、另一未定制要素、未知/冲突、越界 ref、预算/恢复；机制与真实模型行为分证，未注册/未运行不得标闭环 |
| Acceptance Driver | `acceptance/author/AU-15-evidence-seeking-authoring.md` 登记场景；产品验收感知逻辑 no；实际 scenario/命令由 B39 CP1+ 注册 |
| Exploration | 本 slice 主体即将既有探索提升为创作共同能力；新作品维度须同批可探索、可引用并回流，不只新增固定携带 |

价值：把“模型会自己查证”从原则变成有真实消费者、有证据因果、有通用反例的承重主链，而不是为时间线等单一领域继续补 prompt。

### 9.13 全量设计对账与后续承接（2026-10-27）

总入口：[全量设计到执行任务对账](../../tasks/2026-10-27-design-to-execution-reconciliation.md)。该文件只维护覆盖、处置与依赖，不替代各原任务的执行状态。

| 任务 | 来源与首个消费者 | 状态 / 依赖 |
|---|---|---|
| [B40](../../tasks/slices/B40-judgment-era-acceptance-reanchor.md) | quality/nightly 与当前作者 Why/Replay：判断纪元场景重锚或退役 | **done（2026-10-27，CP0–CP4）**：8 场景 browser-surface 真跑 PASS、7 退役、8 blocked；E4 去假绿并改指 agent-step-regate；新登记 B59。未闭环：native 驱动覆盖、AU-07 三场景（B59）、同族未复跑 |
| [B41](../../tasks/slices/B41-quality-evidence-foundation.md) | CI/nightly/PR：YAML、blocked、aggregate、verdict 与证据索引 | **done（2026-10-27，CP0–CP5）**：标准 YAML/单一 manifest、active-only 批次退出码、E2E blocked/freshness、verdict v2 同源、known-gap 类型词表；不含产品功能验收 |
| [B42](../../tasks/slices/B42-model-behavior-evidence-tier.md) | 实模评审与 AU-15：机制/模型行为/native/browser 分层与求证证据 | 证据基建与 CP4 执行前置以原任务为准；设计接受不代签真实运行 |
| [B43](../../tasks/slices/B43-gate-order-residual.md) | 所有回合统一裁决、逐步 Gate、幂等/behavior/blocked 与真实回放 | 范围、前置和执行状态见原任务 |
| [B44](../../tasks/slices/B44-persistence-transition-boundary.md) | 章摘要与审读报告的持久化转换边界 | todo；ADR-0019，合法 supersede 不回归 |
| [B45](../../tasks/slices/B45-schema-legacy-governance.md) | 现役/legacy schema、统一裁决 wire/词表、真实动作兼容与分层输出契约/验证 | 范围、前置和执行状态见原任务 |
| [B46](../../tasks/slices/B46-persistent-adoption-inbox.md) | 跨会话继续采纳的作者：持久 inbox 与待处理视图 | todo；统一 AU05/AU09，依赖现有 pending/receipt |
| [B47](../../tasks/slices/B47-canon-freshness-and-conflict-detection.md) | AdoptionWorkflow：持久冲突与 stale 自动发现、重新 gate | todo；复用 B28/B29/B36 版本语义 |
| [B48](../../tasks/slices/B48-character-revision-noop-and-ambiguity.md) | 角色修订候选：no-op 与同名歧义边界 | blocked，待作者选择回执与歧义策略 |
| [B49](../../tasks/slices/B49-core-semantics-and-adr-review.md) | 主链语义与 ADR-0022 承接 | R1–R7 裁决、ADR-0031 整体接受与实施承接见原任务 §7 |
| [B50](../../tasks/slices/B50-multi-agent-current-boundary.md) | Multi-Agent/24x7 与统一 AgentRun 的边界裁决 | 选择及延期实施的触发条件只读原任务 §6；历史技术映射不代表已实现 |
| [B51](../../tasks/slices/B51-tech-stack-current-rebase.md) | 技术栈、PaperTrail 与 canonical 引用当前重定 | todo；依赖 B50/B49，非倒装依赖 |
| [B52](../../tasks/slices/B52-longrun-batch-draft.md) | 作者批量初稿与逐单元恢复 | deferred，作者重新开放批量需求才启动 |
| [B53](../../tasks/slices/B53-p2-500k-milestone.md) | P2 500K 中长篇里程碑与连续性验收 | deferred，P1 B/C 与作者预算后 |
| [B54](../../tasks/slices/B54-continuity-time-and-state.md) | 故事时间/时点状态读模型：建立、映射或退役 | deferred，B39 CP4 后评估，不先建表 |
| [B55](../../tasks/slices/B55-style-objects-and-consumption.md) | 风格编辑/版本/召回真实消费者 | deferred，真实消费者触发，不堆固定 packet |
| [B56](../../tasks/slices/B56-quality-maintenance-gates.md) | 建立/规划/维护期质量门与读模型 | deferred，按阶段拆；B54 时间项依赖其后 |
| [B57](../../tasks/slices/B57-sec-injection-boundary.md) | 不可信作者输入/观察/外部资料的安全边界 | todo，先对抗补验，失败才做最小防线 |
| [B58](../../tasks/slices/B58-human-approval-policy-unification.md) | 高风险作者批准与审计：复用或最小增量 | todo，先对账 receipt/trace，不直接建 approval_record |
| [B59](../../tasks/slices/B59-agent-run-step-trace-persistence.md) | AU-07 ToolTrace/replay：AgentRun 内部步 DecisionTrace 持久化 | **done（2026-10-27，CP0–CP3）**：`StepTracePersistence` 接线 5 flow + scoped 复验三场景 PASS（browser-surface）；场景仍 blocked（仅 native driver） |

这些任务与既有 B27、VS-00F/G、AU07、AU09、UA01、CA、Q1C/DS/SU/P1 等原任务共享承接关系，完整去重、条件触发和待裁决项以总账为准。

---

### 9.14 设计反查新增承接（2026-10-30）

本轮是设计/当前代码/原任务的交叉核对，不把任务登记当成契约接受或实现完成。完整复核、既有任务补漏和准备边界见 [全量对账 §13](../../tasks/2026-10-27-design-to-execution-reconciliation.md#13-2026-10-30-从设计反查任务遗漏)。

| 设计约束与真实消费者 | 唯一执行来源 |
|---|---|
| 06/VS-00C/AU09：作者回到旧章创作时，writer/evaluator/recall 消费适用该坐标的记忆 | [B64](../../tasks/slices/B64-coordinate-aware-memory-consumption.md) |
| 阶段 1 loopback/Tauri：HTTP 与 WS 的真实来源边界，不以相似域名冒充本机 | [B65](../../tasks/slices/B65-local-http-websocket-origin-boundary.md) |
| 阶段 1 SQLite/Tauri：作者可检查并恢复的本地工作区快照 | [B66](../../tasks/slices/B66-local-workspace-backup-restore.md)，先 CP0 具体契约 |
| VS-00F/ADR-0026/生命周期：修订和旧贡献失效后脉络与审读仍依据当前有效正文 | [B67](../../tasks/slices/B67-revision-aware-ledger-maintenance.md) |
| domain/33：从真实经验来源到审阅、规则治理和后续可解释消费，先保持条件触发 | [B68](../../tasks/slices/B68-experience-rule-governance.md) |

### 9.15 VS-00G 对话决定的跨会话使用

首例取作者已明确否定某个创作方向、人物尚无小传的场景。核对同一决定从原话到作品生效、下一会话实际取材和单项撤销。沿 [ADR-0038](adr/ADR-0038-work-author-decisions.md)、[AU-09](acceptance/author/AU-09-story-memory.md#对话中的作者决定跨会话生效) 与 [VS-00G 原任务](../../tasks/slices/VS-00G-fact-inventory-run.md#对话决定的跨会话使用) 承接。

## 10. Umbrella 边界索引

本文不冻结最终模块归属，但后续 slice 必须尊重当前 umbrella 依赖方向。

| App | 可以承接的 v3 对象 | 禁止方向 |
|---|---|---|
| `novel_foundation` | Result/Error、ID、纯工具类型 | 业务概念、GenServer、Ecto、Provider |
| `novel_domain` | 纯领域 struct、领域规则、领域事件 | LLM、Repo、Phoenix、Agent runtime |
| `novel_agent` | Provider Gateway、agent runtime、tool execution runtime | 引用 `NovelDomain` / `NovelApplication` |
| `novel_application` | Dialogue orchestration、context assembly、TurnResult assembly、contract adapter | 引用 `NovelWeb` |
| `novel_persistence` | Repo、schema、migration、repository | 引用 `NovelWeb` / `NovelApplication` / `NovelAgent` |
| `novel_web` | API / Channel / serialization / UI event ingestion | 直接调用 Repo、直接写 Ecto.Query、直接调用 `novel_agent` |
| `frontend` | Workbench UI、TurnResultViewModel consumer、AuthorActionInput producer | 发明 intent、直接写 BehaviorState、直接调用 toolbox |

关键规则：

```text
如果一个 slice 说不清对象穿过哪些 app 边界，它还不是合格的垂直切面。
```

---

## 11. Truth Boundary

v3 需要区分“谁说了算”。

| 事实类型 | Source of truth | UI 能做什么 | UI 不能做什么 |
|---|---|---|---|
| 作者输入 | AuthorInput log / turn entry | 展示和提交 | 改写历史输入 |
| 系统认知 | DialogueFrame | 展示摘要或引用 | 自行重算 intent / frame |
| 执行建议 | MicroPlan | 不直接展示或只展示解释后结果 | 当成执行批准 |
| 执行裁决 | OrchestratorDecision | 展示可见结果和 reason summary | 本地覆盖裁决 |
| 等待态 | BehaviorState | 展示等待内容和 action | 本地 open/close behavior |
| 工具结果 | ToolResult | 展示摘要或候选 | 当成 production fact |
| 作品事实 | adopted state / domain event | 展示投影 | 绕过 adoption 写入 |
| 审计解释 | DecisionTrace / TraceSummary | 分层展示 | 展示 raw sensitive trace |
| 投影刷新 | ProjectionHint | 刷新 read model | 发起写入 capability |

---

## 12. 从 Atlas 到 ADR 的推进门槛

某个 contract 可以进入 ADR 草案，需要满足：

1. 至少有一个来源设计文档。
2. 至少有一个真实消费者。
3. 至少保护一个全局不变量。
4. 至少有一个反例或替代方案需要记录。
5. 字段或状态改变会影响后续实现。

某个 ADR 可以进入 Accepted，需要满足：

1. 明确冻结范围。
2. 明确非目标。
3. 明确替代方案与放弃理由。
4. 明确对 umbrella 边界的影响。
5. 明确后续 slice 如何证明。

某个 slice 可以进入 `tasks/slices/v3/DAG.md`，需要满足：

1. Contract 来自 C2 或 C3。
2. Invariant 指向本文 §7。
3. Boundary 能列出真实 app 边界。
4. Consumer 是真实入口，不是未来假设。
5. Proof 能写成测试或可运行命令。

---

## 13. 风险清单

| 风险 | 触发信号 | 处置方式 |
|---|---|---|
| 提前冻结字段名 | 在 ADR 前争论最终 enum | 保持 C1，先冻结语义和不变量 |
| UI 反向发明 contract | 前端根据缺字段打开表单或 action | 回到 `07`，要求 action 来自 TurnResult |
| Orchestrator 变成新 Router | Orchestrator 开始解释意图和创作引导 | 回到 `02/04`，Planner 认知，Orchestrator 裁决 |
| Trace 变成日志堆 | 只记录 prompt 和 provider response | 回到 `06`，记录 frame/plan/decision/tool/behavior |
| Slice 过宽 | 第一条 slice 同时改 UI、tool、DB、provider | 回到 §9，拆成可证明小闭环 |
| 跳过 ADR | 直接把 C1 草案写进代码 | 回到 §12，至少形成 Proposed ADR |
| 把 demo 当完成 | 只有 happy path，没有拒绝、降级、取消、trace | 要求 Proof 覆盖不变量 |

---

## 14. 维护规则

后续维护 `00c` 时遵循：

1. 新增 contract 时，必须补到 §4 或 §6。
2. 新增状态时，必须补到 §5。
3. 新增核心不变量时，必须补到 §7，并说明来源文档。
4. 新增 ADR 草案时，必须补到 §8 或标注已 Accepted。
5. 新增 slice 时，必须能映射到 §9 的入口或说明为什么新入口必要。
6. 如果实现反馈推翻草案，先更新来源文档，再更新本文索引。

---

## 15. 当前完成度

截至本文，v3 设计体系已经具备：

- 顶层愿景和工程路线。
- 按角色阅读地图。
- 端到端动态主链。
- 运行时架构视图。
- DialogueFrame / MicroPlan 草案。
- Capability Toolbox 草案。
- Execution Orchestrator 草案。
- Turn Behavior 与状态草案。
- Memory / Context / Trace / Replay 草案。
- Workbench UI 消费契约草案。
- 状态、contract、ADR 候选、slice 入口总索引。
- v3 ADR 编号、状态、模板和首批承重 ADR 顺序。
- `ADR-0001-dialogue-frame-v3.md` Accepted 决策。
- `ADR-0002-micro-plan-v3.md` Accepted 决策。
- `ADR-0003-planner-authority-boundary.md` Accepted 决策。
- `ADR-0004-orchestrator-decision-v3.md` Accepted 决策。
- `ADR-0005-execution-gate-order-v3.md` Accepted 决策。
- `ADR-0006-turn-phase-status-v3.md` Accepted 决策。
- `ADR-0007-next-action-available-action-v3.md` Accepted 决策。
- `ADR-0008-behavior-state-v3.md` Accepted 决策。
- `ADR-0009-confirmation-binding-v3.md` Accepted 决策。
- `ADR-0010-state-adoption-boundary-v3.md` Accepted 决策。
- `ADR-0011-toolbox-registry-v3.md` Accepted 决策。
- `ADR-0012-tool-request-result-v3.md` Accepted 决策。
- `ADR-0013-decision-trace-v3.md` Accepted 决策。
- `ADR-0014-trace-redaction-v3.md` Accepted 决策。
- `ADR-0015-turn-result-view-model-v3.md` Accepted 决策。
- `ADR-0016-projection-hint-ui-v3.md` Accepted 决策。
- `ADR-0017-replay-report-v3.md` Accepted 决策。

后续仍需补齐：

- JSON Schema 或代码级 contract。
- 垂直切面 DAG：`tasks/slices/v3/DAG.md` 已创建，并已补入 VS-00A / VS-00B 创作伙伴体验切面、VS-02A 创作草稿切面和 VS-00D AI 引导式创作 message contract 切面。
- implementation plan。

---

## 16. 下一步

本文完成后，当前阶段结论：

```text
VS-00 到 VS-06（含 VS-00A、VS-00B、VS-02A）首批文档输入已 docs-ready；VS-00D 作为后置 contract reconciliation 已 docs-ready
```

原因：

- `00c` 已经把 contract 和 ADR 候选汇总成 backlog。
- `docs/design/adr/README.md` 已经定义 v3 ADR 的编号、状态、模板和第一批 ADR 的排序规则。
- `ADR-0001` 已经先把 v3 主链的第一承重点升级为 Accepted：每个 turn 必有 `DialogueFrame`。
- `ADR-0002` 已经把第二承重点升级为 Accepted：`MicroPlan` 是 Planner 到 Execution Orchestrator 的行动建议 envelope。
- `ADR-0003` 已经把第三承重点升级为 Accepted：Planner 只有建议权，没有执行批准权。
- `ADR-0004` 已经把 OrchestratorDecision 的最小裁决表达升级为 Accepted。
- `ADR-0005` 已经把 Execution Gate Order 升级为 Accepted，承接 OrchestratorDecision 形成前的 gate 顺序。
- `ADR-0006` 至 `ADR-0009` 已经把 phase/status、AvailableAction、BehaviorState 和 confirmation binding 升级为 Accepted。
- `ADR-0010` 已经把 candidate selection 与 adoption boundary 升级为 Accepted。
- `ADR-0011` 至 `ADR-0013` 已经把 Toolbox Registry、ToolRequest / ToolResult 和 DecisionTrace 最小语义升级为 Accepted。
- `ADR-0014` 和 `ADR-0015` 已经把 TraceSummaryView redaction 与 TurnResultViewModel 升级为 Accepted。
- `ADR-0016` 已经把 ProjectionHint UI 写入边界升级为 Accepted。
- `ADR-0017` 已经把 ReplayCase / ReplayReport 与 no-provider replay 升级为 Accepted。
- `VS-00A` 已经补入“模糊创作想法先自然展开”的体验证明，避免首批实现只证明安全执行。
- `VS-00B` 已经补入“带着当前小说上下文回应”的工作台证明，避免 v3 变成泛聊系统。
- `VS-02A` 已经补入“AI 生成小说草稿但默认待采纳”的产物证明，避免 v3 只证明能聊和能调用工具，却没有证明能产出创作材料。

VS-00 到 VS-06（含 VS-00A、VS-00B、VS-02A）文档 blocker 已关闭。下一步需要用户明确批准后，才可创建 implementation plan 或进入代码实现。

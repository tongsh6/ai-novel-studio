# v3 Runtime 架构图

> 状态：历史设计草案（2026-05-02）；ADR-0037 已退役下述旧编排结构，历史语义与反例可供参考，不作为当前实现授权。 现役运行结构以 [ADR-0037](adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 与 [统一 Agent](contracts/UA-01-unified-agent-run-loop-contract-pack.md) 为准。
>
> 角色：把 v3 的运行时形态讲清楚。本文回答系统在外部边界、控制面、数据面、横切层、回放视角下分别长什么样，并把 `00b` 的动态对象落到运行时组件视图。
>
> 关联文档：
> - `00-vision-and-engineering-roadmap.md` — v3 推进阶段与实现门槛
> - `00a-reading-map.md` — v3 阅读路径
> - `00b-end-to-end-dialogue-flow.md` — v3 动态主链
> - `01-user-llm-workbench-interaction-model.md` — 用户、LLM、工作台交互模型
>
> 不负责范围：
> - 不冻结 umbrella app 归属，模块落位留给承重垂直切面规划
> - 不冻结 DialogueFrame / MicroPlan 字段，留给 `02-dialogue-frame-and-micro-plan.md`
> - 不冻结 capability registry 格式，留给 `03-capability-toolbox-contract.md`
> - 不冻结 Execution Orchestrator API，留给 `04-execution-orchestrator.md`
>
> 2026-11-01 目标架构研究：[00e-goal-centric-runtime-architecture-review.md](00e-goal-centric-runtime-architecture-review.md)提出 Goal-centric 控制面与统一 WorkItem / Run-attempt，现为 Deferred；初稿尚未全面核对项目愿景与元原则，暂停 R1–R7 裁决，不替代本文及现役 ADR。

---

## 1. 与 v2 Runtime 图的根本差异

v2 Runtime 图的核心控制面是：

```text
Workbench → Orchestrator → Router → Executor / LongRunner / Validator
```

v3 Runtime 图的核心控制面是：

```text
Workbench
→ Dialogue Gateway
→ Dialogue Planner
→ DialogueFrame
→ Execution Orchestrator
→ Toolbox / Capabilities
→ TurnResult + DecisionTrace
```

关键变化：

| 维度 | v2 | v3 |
|---|---|---|
| turn 第一认知节点 | Router | Dialogue Planner + DialogueFrame |
| Router 定位 | 顶层候选行为方向节点 | 拆成 Toolbox 内部认知工具 |
| Orchestrator 定位 | 单层调度器 | Execution Orchestrator，掌握执行权和门禁 |
| LLM 位置 | 多数在执行阶段出现 | 作者可见体验层与创作引导核心 |
| trace 粒度 | LLM call / TurnResult trace | DialogueFrame / MicroPlan / ToolRequest / DecisionTrace |
| UI 心智 | 消费 TurnResult 与 cards | 面对 LLM 创作伙伴，消费 TurnResult 与可解释 trace |

v3 不是把 `Router` 改名为 `DialoguePlanner`。v3 是把 Router-first 拓扑从目标架构中移除，把原 Router 能力拆入工具箱，并让每个 turn 先形成 DialogueFrame。

---

## 2. View 1：Context 视图（系统与外部）

```mermaid
flowchart LR
    Author([作者<br/>主要用户])
    Reader([读者<br/>可选投影消费])

    subgraph System["AI Novel Studio v3<br/>本项目边界"]
        Workbench[Workbench<br/>创作工作台]
        ReadingMode[Reading Mode<br/>阅读投影]
        ReplayConsole[Replay / Debug Console<br/>开发与审计入口]
    end

    LLM[(LLM Providers<br/>多家可切换)]
    Storage[(Persistence Backend<br/>对象 / 事件 / trace)]
    AuditSink[(Audit / Trace Sink)]
    FileSystem[(Local Files / Tauri APIs<br/>桌面能力)]

    Author -->|对话 / 操作| Workbench
    Author -->|阅读| ReadingMode
    Reader -.可选消费.-> ReadingMode
    ReplayConsole -->|读取 trace / replay| AuditSink

    System -->|LLM capability invoke| LLM
    System -->|对象 + 事件 + trace| Storage
    System -->|审计 / 回放| AuditSink
    System -->|桌面文件 / 通知 / 窗口| FileSystem

    classDef ext fill:#f5f5f5,stroke:#888,color:#333
    classDef sys fill:#e0e7ff,stroke:#4a5db0,color:#000
    class LLM,Storage,AuditSink,FileSystem ext
    class Workbench,ReadingMode,ReplayConsole sys
```

外部边界只有几类：

1. 作者和可选读者。
2. LLM provider。
3. 持久化与审计后端。
4. Tauri 桌面能力。

LLM 永远通过 Provider Gateway 或等价 provider abstraction 进入，Domain / UI 不直接碰 provider。

---

## 3. View 2：控制面（Dialogue + Execution）

```mermaid
flowchart TB
    Author([作者])

    subgraph UI["UI Layer"]
        WB[Workbench<br/>对话主入口]
        Cards[Cards / Actions<br/>候选 / 澄清 / 确认 / 采纳]
        ReadUI[Reading View]
    end

    subgraph Dialogue["Dialogue Plane"]
        Gateway[Dialogue Gateway<br/>入口标准化]
        Ctx[Dialogue Context Assembler<br/>最小上下文包]
        Planner[Dialogue Planner<br/>自然理解 + 创作引导]
        Frame[DialogueFrame<br/>每 turn 必有]
        Plan[MicroPlan / AgentPlan<br/>按需]
        Run[AgentRun<br/>模型计划/修订 + 有界求证]
    end

    subgraph Execution["Execution Plane"]
        ExecOrch[Execution Orchestrator<br/>审查 + 放行 + 状态推进]
        Decision[OrchestratorDecision]
        TurnOut[TurnResult Builder]
    end

    subgraph Toolbox["Capability Toolbox"]
        Cognitive[认知工具<br/>IntentInterpreter / SlotStateUpdater]
        Memory[记忆工具<br/>MemoryRecall / ContextReader]
        Policy[策略工具<br/>SlotValidator / AuthorityChecker / BudgetEstimator]
        Creative[创作工具<br/>CandidateDirectionGenerator / DraftGenerator]
        Artifact[产物工具<br/>ArtifactValidator / AdoptionBoundary / ProjectionRefresher]
    end

    subgraph Trace["Trace / Replay"]
        TraceWriter[DecisionTrace Writer]
        TraceStore[(Trace Store)]
        Observation[Observation<br/>真实来源/版本/覆盖 + 后续消费]
    end

    Author --> WB
    WB --> Gateway
    Cards --> Gateway
    Gateway --> Ctx
    Ctx --> Planner
    Planner --> Frame
    Frame -->|needs_tool=false| TurnOut
    Frame -->|needs_tool=true| Plan
    Plan --> Run
    Run --> ExecOrch
    ExecOrch --> Decision
    Decision -->|allow_next_action| Toolbox
    Decision -->|require_confirmation / clarification / reject / cancel| TurnOut
    Toolbox -->|ToolResult| Observation
    Observation --> Run
    Run -->|后续计划 / 准备就绪 / 最终回应| Planner
    Planner -->|author_visible_message| TurnOut
    TurnOut --> WB
    TurnOut --> Cards
    TurnOut -. projection refs .-> ReadUI

    Frame -. record .-> TraceWriter
    Plan -. record .-> TraceWriter
    Decision -. record .-> TraceWriter
    Toolbox -. ToolRequest / ToolResult .-> TraceWriter
    Observation -. source / version / 后续请求 .-> TraceWriter
    TurnOut -. summary .-> TraceWriter
    TraceWriter --> TraceStore

    classDef ui fill:#fff4d6,stroke:#c9a227
    classDef dialogue fill:#dbeafe,stroke:#2563eb
    classDef exec fill:#e0e7ff,stroke:#4a5db0
    classDef tools fill:#d6f5e0,stroke:#2e8b57
    classDef trace fill:#eeeeee,stroke:#666

    class WB,Cards,ReadUI ui
    class Gateway,Ctx,Planner,Frame,Plan dialogue
    class ExecOrch,Decision,TurnOut exec
    class Cognitive,Memory,Policy,Creative,Artifact tools
    class TraceWriter,TraceStore trace
```

控制面要点：

1. **Dialogue Gateway 是入口标准化层**，不做 intent-first 路由，不直接调用能力。
2. **Dialogue Context Assembler 提供最小可信底座**，不宣称已预选全部相关知识。
3. **Dialogue Planner 是作者可见体验层**，负责理解、引导、候选方向和作者可见回应。
4. **DialogueFrame 是每 turn 必有认知帧**，用于替代 RouterResult 的入口地位。
5. **MicroPlan 是单步行动建议**，AgentPlan 是模型可见、可修订计划；二者都不是执行授权。
6. **AgentRun 承载有界求证循环**：模型判断信息缺口并修订计划，真实 Observation 回到后续模型请求；不新建平行 runtime。
7. **Execution Orchestrator 是执行层硬边界**，负责状态、权限、预算、确认、ToolRequest 和 TurnResult；模型提出探索不等于批准执行。
8. **Toolbox 只通过 Execution Orchestrator 被调用**，工具不直接从 UI 或 Planner 获得写权限。
9. **DecisionTrace 覆盖每个关键对象与证据消费边**，用于解释和回放；只有 ToolResult、没有观察进入后续请求，不算求证闭环。

---

## 4. View 3：数据面（读写、tentative、projection）

```mermaid
flowchart LR
    subgraph DialogueData["Dialogue State"]
        FrameStore[(DialogueFrame Store)]
        PlanStore[(MicroPlan Store)]
        BehaviorStore[(Behavior Store<br/>clarification / confirmation / correction)]
        SlotDraft[(Slot Draft / Current Parameters)]
    end

    subgraph MemoryData["Memory / Context"]
        Conversation[(Conversation Memory)]
        Semantic[(Semantic Memory)]
        Registry[(Program Memory<br/>tool / intent / policy registry)]
        Meta[(User / Project Preferences)]
    end

    subgraph ArtifactData["Artifact Flow"]
        Tentative[(Tentative Artifacts)]
        Adoption[Adoption Boundary]
        Production[(Production Domain Objects)]
        Events[(Domain Events)]
    end

    subgraph ProjectionData["Read Models"]
        Projection[(Reading Projection)]
        Refresh[Projection Refresher]
    end

    subgraph TraceData["Trace"]
        DecisionTrace[(DecisionTrace)]
        ToolLogs[(ToolRequest / ToolResult Logs)]
        LLMLogs[(LLM Call Logs)]
    end

    CtxAssembler[Dialogue Context Assembler]
    ExecOrch[Execution Orchestrator]
    Toolbox[Capability Toolbox]
    UI[Workbench / Reading UI]

    CtxAssembler -. read .-> Conversation
    CtxAssembler -. read .-> Semantic
    CtxAssembler -. read .-> Registry
    CtxAssembler -. read .-> Meta
    CtxAssembler -. read .-> BehaviorStore
    CtxAssembler -. read .-> SlotDraft

    ExecOrch --> FrameStore
    ExecOrch --> PlanStore
    ExecOrch --> BehaviorStore
    ExecOrch --> SlotDraft
    ExecOrch --> DecisionTrace

    Toolbox -. read .-> MemoryData
    Toolbox -->|tentative_write| Tentative
    Tentative -->|author adopt| Adoption
    Adoption --> Production
    Adoption --> Events
    Events --> Refresh
    Refresh --> Projection

    Toolbox --> ToolLogs
    Toolbox --> LLMLogs
    UI -. consume .-> Projection
    UI -. consume .-> DecisionTrace
```

数据面要点：

1. `DialogueFrame` 和 `MicroPlan` 是可追踪运行时对象，不是 prompt 内部临时文本。
2. `SlotDraft / Current Parameters` 是工作台后台状态，不是 UI 表单真相来源。
3. 写入仍走 tentative-first，production write 必须经过 Adoption Boundary 或等价写入门禁。
4. Reading Projection 是 UI 读模型，不是能力调用入口。
5. Trace 与 LLM call logs 分层：DecisionTrace 解释系统决策，LLM logs 解释 provider 调用。
6. 读取数据面还须回到模型消费面：`Toolbox -. read .-> MemoryData` 的返回经 ToolResult / Observation 进入同一 run 的后续模型请求，并携带来源、权威性和版本/覆盖；不允许 Planner 绕过 Orchestrator 直读 Repo 充当求证。
7. 求证观察不自动写 Memory 或 canon；作品写入仍只沿 tentative → adoption 进入 Production。

---

## 5. View 4：横切层

横切层不属于某个具体工具实现，它们覆盖所有执行边界。

```mermaid
flowchart TB
    Plan[MicroPlan]
    Exec[Execution Orchestrator]
    Tool[ToolRequest / Capability Invoke]
    Result[ToolResult / TurnResult]

    subgraph Cross["Cross-cutting Guards"]
        Contract[Contract Validator]
        Authority[Authority Gate]
        Budget[Budget Meter]
        Safety[Safety / Rejection Policy]
        Trace[Trace Writer]
        Idempotency[Idempotency Guard]
    end

    Plan --> Exec
    Exec --> Tool
    Tool --> Result

    Contract -. validate .-> Plan
    Contract -. validate .-> Result
    Authority -. gate .-> Exec
    Budget -. meter .-> Exec
    Safety -. policy .-> Exec
    Trace -. record .-> Plan
    Trace -. record .-> Tool
    Trace -. record .-> Result
    Idempotency -. dedupe .-> Exec
```

横切规则：

| 横切关注 | 介入点 | 失败时行为 |
|---|---|---|
| Contract Validator | DialogueFrame / MicroPlan / ToolResult / TurnResult | 阻断或降级，写 validation |
| Authority Gate | 写入、adoption、长跑、高风险 capability 前 | 触发 confirmation 或拒绝 |
| Budget Meter | 高成本 LLM / 长跑 / 批量工具前后 | 触发 confirmation / checkpoint |
| Safety / Rejection Policy | 请求不应执行或越界时 | 返回 rejection，不调用能力 |
| Trace Writer | 每个认知、计划、裁决、工具边界 | 不应阻塞主流程，但失败必须可发现 |
| Idempotency Guard | 外部入口和可重试工具调用 | 去重或返回已知结果 |

---

## 6. View 5：Replay / Debug 视图

v3 的 replay 不是重放自然语言聊天记录，而是重放结构化决策链。

```text
AuthorInput
→ DialogueContext / 初始 Base refs
→ DialogueFrame / AgentPlan / MicroPlan
→ OrchestratorDecision
→ ToolRequest / ToolResult / Observation
→ 观察进入后续模型请求的引用、版本与覆盖
→ used_context_refs / 未解信息缺口
→ TurnResult
```

Replay Console 至少应该能回答：

| 问题 | 数据来源 |
|---|---|
| 这一轮系统如何理解作者 | DialogueFrame |
| 为什么没有执行 | OrchestratorDecision / validation |
| 为什么需要确认 | Authority / Budget / Policy trace |
| 模型请求了哪些作品证据、实际读到什么 | AgentPlan / ToolResult / Observation / LLM logs |
| 哪些观察进入了哪次后续模型请求 | Observation lineage / provider request refs |
| 输出引用了哪些已见证据、是否有越界 ref | used_context_refs / unbound refs / Base 与观察集合 |
| 哪些状态被更新 | BehaviorStore / SlotDraft / Artifact state |
| UI 为什么展示这些卡片 | TurnResult / ui_cards / behavior_state |

v3 的 replay 不要求重新调用 LLM。默认重放应优先使用已记录的 frame、plan、tool result 和 decision trace。

---

## 7. 运行时组件责任表

| 组件 | 责任 | 明确不做 |
|---|---|---|
| Workbench | 接收作者输入，展示 TurnResult、cards、trace 摘要 | 不直接调用 toolbox，不写 production |
| Dialogue Gateway | 标准化 AuthorInput，绑定 workspace / behavior refs | 不做 intent-first routing |
| Dialogue Context Assembler | 组装最小可信底座、来源、权限与省略信息 | 不暴露全量数据库，不宣称替模型穷举知识 |
| Dialogue Planner | 生成 DialogueFrame、MicroPlan、作者可见回应，判断信息缺口 | 不批准执行，不直接写状态，不伪造已见证据 |
| AgentRun | 承载模型计划/修订、只读探索、观察回流与准备判断 | 不新建作者 turn，不绕过 MicroPlan gate，不直接写 canon |
| Execution Orchestrator | 审查 MicroPlan、发 ToolRequest、推进状态、组装 TurnResult | 不替作者创作主内容，不替模型改写求证目标 |
| Capability Toolbox | 提供认知、记忆、策略、创作、产物工具 | 不绕过 Orchestrator 获得写权限 |
| Observation / Evidence View | 提供真实读取结果、来源、版本、覆盖及后续消费引用 | 不自动成为长期 Memory 或 canon，不只落日志而不回流 |
| Contract Validator | 校验 frame / plan / result 结构和兼容性 | 不创作、不修业务内容 |
| Authority / Budget | 控制高风险和高成本动作 | 不藏在具体工具内部 |
| DecisionTrace Writer | 记录认知、计划、裁决、工具结果 | 不作为 UI 主渲染来源 |
| Reading Projection | 给 Reading View 提供读模型 | 不触发写入 capability |

---

## 8. 与 umbrella app 的关系

本文不冻结模块归属，但给出初步边界约束，供后续 `04-execution-orchestrator.md` 和承重垂直切面规划使用。

| 运行时概念 | 可能归属 | 原因 |
|---|---|---|
| DialogueFrame schema / validator | `novel_foundation` 或 v3 schema 包 | 纯结构、无 I/O |
| Dialogue Planner runtime | `novel_agent` | LLM 参与、运行时能力 |
| Dialogue Context Assembler | `novel_application` 或 `novel_agent` 协作 | 需要编排 app 边界与上下文 |
| Execution Orchestrator | `novel_application` 与 `novel_agent` 边界由后续文档收束 | 同时涉及运行时和用例编排 |
| Capability Toolbox registry | `novel_agent` + registry contract | 运行时工具与 provider 相关 |
| Adoption Boundary | `novel_application` / persistence boundary | 写入门禁与生产状态 |
| DecisionTrace persistence | `novel_persistence` + runtime writer | 需要持久化与回放 |
| Workbench UI | `frontend` / `novel_web` | 消费 TurnResult，不直接写入 |

边界原则：

1. `novel_foundation` 仍只放纯结构、纯校验、枚举和无 I/O 工具。
2. `novel_domain` 仍不直接调用 LLM、Repo、Phoenix。
3. UI 仍不直接调用 persistence 或 toolbox。
4. provider 仍只通过 agent/runtime 抽象进入。
5. 最终归属必须由承重垂直切面证明，而不是在本文直接拍死。

---

## 9. v3 Runtime 反模式

1. 把 `Router` 改名后继续放在 turn 第一站。
2. UI 直接调用 `IntentInterpreter` 或 `SlotValidator`。
3. Dialogue Planner 直接调用写入工具。
4. ToolResult 直接拼成作者主消息，绕过 Planner 和 TurnResult。
5. Authority / Budget 藏进具体工具实现里。
6. DecisionTrace 只记录 LLM prompt，不记录 frame / plan / decision。
7. Reading View 触发写入或 projection refresh capability。
8. 把 `DialogueContext` 做成全量数据库 dump。
9. 把 `MicroPlan` 当成可自动全量执行的长计划。
10. 为了 demo 绕过 tentative / adoption。

---

## 10. 下一步

本文完成后，v3 已有：

- `00`：工程推进方式。
- `00a`：阅读入口。
- `00b`：动态主链。
- `00d`：运行时组件视图。
- `01`：交互模型与目标拓扑。
- `02`：DialogueFrame / MicroPlan 协议草案。
- `03`：Capability Toolbox 协议草案。
- `04`：Execution Orchestrator 协议草案。
- `05`：Turn Behavior 与状态模型草案。
- `06`：Memory、Context、Trace 与 Replay 草案。
- `07`：Workbench UI 消费契约草案。
- `00c`：状态、contract、ADR 候选和 slice 入口总索引。

当前阶段结论：

```text
VS-00 到 VS-06（含 VS-00A、VS-00B、VS-02A）首批文档输入已 docs-ready；VS-00D 作为后置 contract reconciliation 已 docs-ready
```

原因：

- `00b` 已经说明 frame / plan 在动态主链中的位置。
- `00d` 已经说明 frame / plan 在运行时视图中的位置。
- `02/03/04/05/06` 已经把 Frame/Plan、Toolbox、Orchestrator、BehaviorState、context/trace/replay 推进为 contract 草案。
- `07` 已经把运行时输出转成 UI 可消费的 TurnResult、cards、actions、trace summary 和 projection hints。
- `00c` 已经把这些运行时对象、状态字段和 ADR 候选统一索引，作为 ADR 与 slice DAG 前置材料。
- `adr/README.md` 已经建立 v3 ADR 目录与首批 ADR 顺序。
- `ADR-0001` 已经将运行时控制面里的 DialogueFrame 认知锚点升级为 Accepted 决策。
- `ADR-0003` 已经提出 Planner 与 Execution Orchestrator 之间的权限边界。
- `ADR-0004` 已经提出运行时中 OrchestratorDecision 的裁决表达。
- `ADR-0005` 已经提出运行时 gate 顺序。
- `tasks/slices/v3/DAG.md` 已经把运行时 contract 排成实现前 DAG。
- VS-00 / VS-00A / VS-00B / VS-01 / VS-02 / VS-02A / VS-03 / VS-04 / VS-05 / VS-06 的文档 blocker 已关闭；下一步需要用户明确批准后，才可创建 implementation plan 或进入代码实现。

---

## 2026-11-08 补充：可观测性运行时独立层（ADR-0034）

日志文件 I/O、异步写出、Logger metadata 关联与 LLM 调用 JSONL 不再位于 `novel_common`
纯契约层，而由独立 runtime app `novel_telemetry` 承载：`NovelTelemetry.LogEmit` /
`LLMLog` / `LogContext` / `LogFileDate`。依赖方向为 `novel_telemetry → novel_foundation`，
产品 app（agent/application/persistence/web）→ `novel_telemetry`；common 回归纯契约/纯函数。
日志路径（`log/app/<env>/YYYY-MM-DD.jsonl`、`log/llm-calls/YYYY-MM-DD.jsonl`）、行格式
（`[ts] {json}`）、脱敏规则与本地日滚动语义保持不变。详见 [ADR-0034](adr/ADR-0034-observability-runtime-app-v3.md)。

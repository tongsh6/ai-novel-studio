# 技术架构护栏

> 现役（2026-12-24）。以 [AGENTS.md](../../AGENTS.md)、[ADR-0037](../design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)、[统一 Agent 契约](../design/contracts/UA-01-unified-agent-run-loop-contract-pack.md) 及最新作者裁决为准。原 v3 多层编排护栏已退役，旧原件由 Git 保留，不作实现入口。

## 1. 目标

作者面对自然对话的长篇小说创作伙伴，不需要理解内部术语、操作顺序或安排工具。Agent 负责创作意图、文学判断、主动求证和落笔；应用暴露有业务语义的能力并执行确定性操作；正式作品写入只按明确作者授权、真实来源和当前版本事务提交。交稿可独立于定稿；不存在独立候选库存、待办采纳或另设创作审批链。

## 2. 实现依据

- 项目画像、资源与依赖红线：[AGENTS.md](../../AGENTS.md)、[project-operating-profile.yaml](project-operating-profile.yaml)。
- 产品与实际能力：[设计入口](../design/README.md)、[能力图谱](../design/00f-capability-atlas.md)、[ADR-0037](../design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)。
- [VS-00L](../design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 与 [VS-00M](../design/contracts/VS-00M-model-interaction-request-response-contract-pack.md) 的现行前向裁决：canonical 会话、实际 RequestIR、三 wire、作者材料及版本资格；历史段落不能覆盖后续裁决。
- [vertical-slice.md](vertical-slice.md)、[quality-gates.md](quality-gates.md)、[coding-standards](../coding-standards/index.md)：约束、真实消费者及证据；执行状态以 [tasks/NEXT.md](../../tasks/NEXT.md) 与任务原卡为准。

## 3. 当前主链

```text
Tauri Workbench → Web Channel / Controller
→ Application AuthoringAgent + SessionHistory
→ RequestIR（实际输入、权限、工具、材料和历史）
→ Provider Execution / Gateway → 供应商原生事件流
→ AgentTools → Application 用例 → Domain / Persistence
→ 实际工具观察 → 同一 Agent 循环
→ 真实交付 / 独立作者问答 / 最终回复
→ canonical 会话与正式作品事实 → 工作台
```

- 统一 Agent 对委托负责，允许多轮、中断、改口和主动引导。只读查证、试写、交稿、作者决定与直接正式资产维护具有独立业务语义，不恢复独立 planner / writer / evaluator，也不恢复 DialogueFrame、MicroPlan、OrchestratorDecision、Toolbox、DecisionTrace 或 ReplayReport 编排层。
- Application 负责可组合业务用例、确定性查询、分页、版本和写入资格；主创自行选择文学手法。后台固定对象整理由应用确定材料页，模型只作语义整理，不另起作者交互链。
- 会话事实来自 canonical 消息与运行段、作者原话、真实操作回执；作品事实来自当前正式资产；模型请求/响应和应用日志为诊断证据。历史材料与当前权威事实、草稿与正式版本不能混同。
- 暂时退役的 Memory 主动治理、五本账/自动对账和独立追踪等能力见 ADR-0037 及最新作者裁决。保存未来产品义务，不保留空表、旧运行链或猜测性基础设施。

## 4. Umbrella 落位规则

| App | 现役职责 | 边界 |
|---|---|---|
| novel_foundation | ID、错误、纯值与通用函数 | 不依赖其它 umbrella app，不含业务/运行状态 |
| novel_common | RequestIR、三 wire 投影、跨 app 纯契约、可观测性协议 | 仅依赖 foundation；无 I/O、进程、业务 app 或测试 helper |
| novel_telemetry | JSONL 与日志关联等可观测性副作用 | 仅依赖 foundation；无作品业务、数据库或运行编排 |
| novel_domain | 小说结构、原文、版本、作者选择等纯领域规则 | 仅依赖 foundation；无 I/O、Ecto、Agent 或 Application |
| novel_agent | 选择实际 Provider、运行配置、传输、统一执行事件流 | 不依赖 domain/application；不写作品事实、不重做 common 投影 |
| novel_persistence | 当前 schema、事务、正式作品、canonical 历史、查询与索引 | 不依赖 agent/application/web；不拥有创作编排 |
| novel_application | AuthoringAgent、材料与业务用例、问答及结果编排 | 不依赖 web；经 domain/persistence/agent 明确职责协作 |
| novel_web | Channel、Controller、公开 wire 入口 | 经 application；仅直接消费 common/domain/foundation 纯契约，不直连 Repo 或 agent 内部 |
| frontend / Tauri | 作者可见交互、真实稿件阅读、控制与合法动作、桌面资源生命周期 | 不猜写入资格、不发明 action、不实现后端业务规则 |

依赖方向以 AGENTS.md 与实际 mix 依赖、[arch_check](../../scripts/arch_check.exs) 为准；不复制另一套依赖矩阵。生产 lib 不引用测试支撑；仅 test 环境可借用现有登记 Provider Stub。没有直接生产消费者的测试工具留实际 test/support，不设独立测试 app。

## 5. 复用与收敛

新实体、组件、工具或抽象之前先核现有消费者、责任 owner、能力、版本与数据边界。已有适用实现优先复用，不为历史协议或单个模型行为保留第二条路径；确认职责冲突时直接重构，不为未来假设随意创造抽象。归档旧设计或 Git 历史不是现役执行声明。保留真实业务、不变量、作者数据与原始历史证据。

## 6. 开工与签收

每轮按愿景 → 元原则 → 设计 → 现役消费者/实现 → 原始验证证据反查；明确本轮须保留、应退役、待核定和非目标。实测从当前真实用户入口验证，不用测试数量、行数、工具调用数或模型水平代签 Clean。源码、文档、测试及现役数据必须收口一致；已退役机制不得继续通过旧提示、旧字段、旧配置、旧入口复活。治理继续至作者明确裁决结束，再回归研发主线。

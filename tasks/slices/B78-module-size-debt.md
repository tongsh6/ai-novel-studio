# B78：模块规模债务治理与存量拆分

- 状态：**deferred（2026-12-08）**。原清单的多层编排已退役，前端职责与样式由 [B96](B96-frontend-design-system-and-componentization.md) 完成其范围。现役 `AdoptionRepository` 仍由工作箱读取与采纳事务消费。若 B93/B47 等业务修改暴露多个权威写口、事务难以保持一致或其他具体职责冲突，先在该业务任务解决，只将确实独立的剩余问题排回 B78。[模块边界](../../docs/coding-standards/03-module-boundaries.md)
- 来源：作者 2026-11-03 指出「一个代码文件三千多行是不是太多了」，并要求优化编码规范；同时强调模型规模治理必须遵循「先追源头，再决定校验」原则（[04-error-handling](../coding-standards/04-error-handling.md)）。
- 规范真源：[03 — 模块边界 §3.2](../../docs/coding-standards/03-module-boundaries.md)（源头判据 + 职责审查）；不再维护专用行数治理设施。
- 本任务只承接**存量职责债务治理**。2026-11-29 作者批准规模规则纠偏：不以行数裁决架构合格；既有真实职责问题仍需治理。R08 已纳入的文件仍由 R08 处理，不转 B78。

## 1. 问题与判断

- 项目规范曾写「单模块 300 行」，但从未机器强制：实测 371 个 `apps/*/lib` 文件中，9 个 >2000 行、17 个 >1000 行、55 个 >500 行；最大 `frontend/src/components/WorkspaceChat.tsx` 5760 行。
- 近 30 天增长：`agent_run_server.ex` +1453、`WorkspaceChat.tsx` +1002、`workspace_channel.ex` +855——不是「一次写大」，而是**每个任务都往既有大文件里加**。
- 判断：本质问题是**职责边界**（模块混合 actor 状态机 / 用例编排 / 持久化 / 渲染），行数只是信号。因此规模及增长只产生审查信号；存量治理按变更频率、规模与实际职责问题证据排期。

## 2. 治理机制收敛（2026-12-06）

按研发阶段代码必要性收敛原则，退役自动规模扫描器、73 项历史比较记录及规模报告接线。最近两份历史扫描各列 59 项观察（其中 10 项涉及当时改动），其作用仅为审查提示，不能证明职责缺陷；历史数据可从 Git 和原报告查阅，不为复现历史指标保留执行工具。B78 的实际职责债务、P1/P2 逐项核实、独立验收标准和任务状态不变。

## 3. 存量债务清单（按 规模 × 90 天 churn 排序）

生产观察文件 Top 14（`score = lines × (churn + 1)`，2026-11-03 采样）：

| 优先级 | 文件 | 行数 | 90 天改动 | 拆分方向（草案） |
|---|---|---:|---:|---|
| P1 | `frontend/src/components/WorkspaceChat.tsx` | 5760 | 31 | 容器 / hooks（socket、run 投影、候选动作）/ 消息与卡片渲染子组件 |
| P1 | `apps/novel_application/lib/novel_application/dialogue_planning_service.ex` | 3195 | 43 | 判断输入组装、上下文裁剪、prompt 诊断、动作分流分模块 |
| P1 | `apps/novel_application/lib/novel_application/agent_run_server.ex` | 3471 | 32 | 状态机 / 命令处理 / 结果提交 / 恢复 / 预算分模块 |
| P1 | `apps/novel_application/lib/novel_application/turn_execution_service.ex` | 3059 | 34 | 用例编排（step 排序/预算/错误传播）与领域组装分离 |
| P1 | `apps/novel_persistence/lib/novel_persistence/adoption_repository.ex` | 2950 | 31 | 按聚合根/查询域拆；事务边界留唯一入口 |
| P2 | `apps/novel_web/lib/novel_web/channels/workspace_channel.ex` | 3469 | 23 | 按动作域拆 handler（确认/修订/采纳/预算/使命/角色合并） |
| P2 | `apps/novel_application/lib/novel_application/adoption_workflow.ex` | 2707 | 25 | 采纳裁决 / 写库 / 回执投影分模块 |
| P2 | `apps/novel_application/lib/novel_application/pending_artifact_workflow.ex` | 2277 | 27 | 候选生命周期 / 修订范围 / 结果闭合分模块 |
| P2 | `apps/novel_application/lib/novel_application/agent_run_flows/prose_drafting_with_quality.ex` | 2190 | 24 | 按阶段拆 step 模块，共享 AuthoringSession |
| P3 | `apps/novel_application/lib/novel_application/judgment_protocol.ex` | 1450 | 33 | Base/scope/工具契约/诊断分模块（注意 IR 边界） |
| P3 | `apps/novel_application/lib/novel_application/agentic_plan_draft_planner.ex` | 1304 | 22 | draft/revise/校验分模块 |
| P3 | `frontend/src/components/StructurePanel.tsx` | 2001 | 9 | 树渲染 / 操作 / 选择状态拆分 |
| P3 | `apps/novel_application/lib/novel_application/exploration_service.ex` | 1245 | 13 | 探索面 / 预算 / 观察归一拆分 |
| P4 | `frontend/src/lib/socket.ts` | 968 | 16 | 连接/重连、事件编解码、回执关联拆分 |

- `frontend/src/lib/copy.ts`（1432 行、40 次改动）与 `provider/stub.ex`（1429 行）曾作为本质聚合示例；是否保留按当前真实职责判断，不维护行数豁免。
- 以上清单为 2026-11-03 历史采样（其中后端多层编排模块已在 [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 中整体退役）。**前端存量组件职责混杂与跨文件样式寄生（`WorkspaceChat.tsx`、`StructurePanel.tsx`、`ReadingMode.tsx` 等）统一转由 [B96 · 前端设计系统、编码规范与组件化重构](B96-frontend-design-system-and-componentization.md) 承接并维护执行状态**，本任务不再重复跟踪前端组件拆分。开工其余后端存量文件时核对当前路径、实际消费者、职责与剩余问题；需要规模数据时用 `wc -l <file>`、`git log --since=90.days --format=%H -- <file>` 按需取得。

## 4. 开工七问（首批拆分前必须填写）

1. **Contract**：拆分不改变任何对外契约（HTTP/Channel/wire、Run/TurnResult、持久 schema、IR）；以现有测试作为行为冻结基线。
2. **Invariant**：真实契约与不变量不变，已核实的职责冲突、重复 owner 或依赖缺陷实际消除；新增模块有唯一职责与 `@moduledoc`，跨模块调用方向不引入新循环依赖。规模变化仅作为审查证据。
3. **Boundary**：只改目标 app 内部结构；不顺手改协议、不迁移无关逻辑、不引入新依赖。
4. **Consumer**：现有生产调用点与测试；不允许为了拆分新增旁路入口或双轨实现。
5. **Proof**：拆分前后目标 app 全量测试（须资源授权）、`mix compile --warnings-as-errors`、xref/arch、相关运行时不变量；对高 churn 文件补充「拆分后仍由同一真实入口消费」的集成证据。
6. **Acceptance Driver**：拆分属结构性重构，默认不改变用户可见行为；若涉及页面组件拆分，需用现有真实原生桌面场景证明渲染与交互不回归（不新增验收感知逻辑）。
7. **Exploration**：本任务不物化作品知识，不涉及 Base/观察供给，不新增 packet。

## 5. 拆分方法与验收标准

- 遵循 `docs/coding-standards/03-module-boundaries.md` §3.2.4 模式库；先写「职责清单」再动手（ub-mode：先 Make it Right 的结构，再搬代码）。
- 一次治理一组真实职责，串行交付；逐组验证该 app 与真实消费者，不以行数下降替代职责改善。
- 禁止：把代码搬到 `_impl.ex` 继续单文件膨胀、按行数机械切分导致逻辑碎片化、同时改行为与结构。
- 完成定义：债务清单 P1/P2 逐项职责审查并记录依据与处理结果，真实缺陷治理完成；合理聚合或内聚模块可保留，无需新增行数豁免；实际门禁通过、测试无放宽。

## 6. 排期建议

- 不与功能 slice 混做；每次选一个文件，独立 commit（`refactor:` 前缀）。
- 优先 P1 中「下一个功能任务即将再改」的文件：拆分收益是防止 B71 之后继续往同一文件加。
- 历史 B71 净增长限制已被 2026-11-29 规模治理纠偏替代；2026-12-06 进一步退役自动规模观察机制。真实职责问题按任务归属处理，不机械拆分对冲。

## 7. 明确不做

- 不对 `copy.ts`/`stub.ex` 等本质聚合模块做「为了行数」的拆分。
- 不追求覆盖率/变异分数的文件级指标。
- 不为拆分新增生产校验、开关或验收 hook。

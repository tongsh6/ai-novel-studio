# ADR-0010：State Adoption Boundary v3

- 状态：Accepted
- 日期：2026-05-07
- 来源文档：
  - `../00c-state-and-contract-atlas.md` §5, §6, §7, §8, §9, §11
  - `../03-capability-toolbox-contract.md` §5
  - `../04-execution-orchestrator.md` §10
  - `../05-turn-behavior-and-state-model.md` §8, §12
  - `../07-workbench-ui-contract.md` §8
  - `../contracts/VS-04-adoption-boundary-contract-pack.md`
- 影响范围：Execution / Artifact / Behavior / UI / Trace / Umbrella / Slice
- 相关不变量：`00c` §7 #6、#10、#11、#12、#14、#15
- 首个证明 slice：VS-04 Candidate selection 与 adoption 边界
- 取代：无
- 取代者：无

---

## 背景

候选被展示、被作者选择、被系统采纳，是三件不同的事。ToolResult 成功也不代表 production state 已写入。

如果不冻结 adoption boundary，UI 选择候选、工具返回 state_delta 或 Planner 建议都可能被误当成 project canon。

## 决策范围

本 ADR 冻结 VS-04 所需的 adoption boundary：

- CandidateSet / candidate item 是 tentative。
- AuthorActionInput `choose_candidate` 只表达 selection intent。
- AdoptionDecision 才能表达是否采纳、确认、拒绝或恢复。
- production write 必须有 StateTrace / DecisionTrace。

## 非目标

- 不冻结完整 domain event schema。
- 不定义数据库 migration。
- 不实现真实 production write。
- 不冻结所有 candidate 类型。
- 不冻结最终 UI card 视觉。

## 考虑过的方案

### 方案 A：选择即采纳

- 优点：交互短。
- 缺点：容易把灵感选择误写成 project canon，无法处理 stale action。

### 方案 B：ToolResult 成功即采纳

- 优点：工具链简单。
- 缺点：工具事实绕过作者确认、权限和 trace。

### 方案 C：显式 AdoptionBoundary

- 优点：presented / selected / adopted 分层清楚，production write 可回放。
- 缺点：需要额外 decision 和 trace。

## 最终决策

采用方案 C。VS-04 使用 `contracts/VS-04-adoption-boundary-contract-pack.md` §2-4 的 CandidateSet、AuthorActionInput subset 和 AdoptionDecision policy。

核心规则：

1. candidate selected 不等于 candidate adopted。
2. ToolResult.state_delta 不等于 adopted state。
3. production write 前必须通过 target、authority、confirmation、freshness、conflict 和 trace gates。
4. adoption failure 必须产生 TurnResult。

## 决策理由

v3 的作者体验需要保留自然候选探索，同时保护作品 canon 不被工具输出或 UI 点击污染。显式 adoption boundary 是两者之间的缓冲层。

## Contract 影响

- 新增 VS-04 最小 `CandidateSet`。
- 新增 VS-04 `AdoptionDecision` subset。
- `AuthorActionInput.choose_candidate` 被解释为 selection intent。
- `TurnResult` 必须区分 presented / selected / adopted。

## Umbrella 边界影响

- `novel_application` 负责 adoption gate、decision 和 TurnResult truthfulness。
- `novel_domain` 可承接纯 adopted state / candidate validation 规则。
- `novel_agent` 只返回 candidate / ToolResult，不写 canon。
- `novel_web` / frontend 只提交 AuthorActionInput，不执行 adoption。
- `novel_persistence` 只保存经 application / repository port 批准的事实。

## UI / Trace / Replay 影响

UI 可以展示 candidate card 和提交 choose action。Trace 必须记录 selection、gate、adoption decision 和 StateTrace。Replay 能解释为什么候选未被采纳或如何被采纳。

## 垂直切面证明

VS-04 必须证明 candidate not canon、selection not adoption、ToolResult not adoption、adopted state traced。

## 迁移与兼容

v2 中“选择卡片后立即更新状态”的路径需要迁移为 AuthorActionInput → AdoptionDecision。

## 后续工作

- VS-05 冻结 UI action roundtrip 的最终 payload。
- VS-06 冻结 adoption trace summary 和 replay explanation。

---

## enforced_by

- apps/novel_application/lib/novel_application/adoption_boundary.ex
- apps/novel_application/lib/novel_application/adoption_workflow.ex
- apps/novel_domain/lib/novel_domain/adoption_decision.ex
- apps/novel_domain/lib/novel_domain/candidate_set.ex
- apps/novel_persistence/lib/novel_persistence/adoption_repository.ex
- apps/novel_application/test/novel_application/adoption_boundary_test.exs
- apps/novel_application/test/novel_application/adoption_workflow_test.exs
- quality/acceptance/scenarios/b71-authoring-pending.yml
- quality/acceptance/scenarios/wr01-chapter-mission-before-prose.yml
- pending: 原au02-unadopted-candidate-no-reading-fact.yml（2c34c706前版保留）正文待采纳时阅读投影与作品事实均不得变化，尚需当前阅读消费者原生前后态；暂定草稿不代签阅读端。

## enforcement_gaps

（当前没有未裁决的 enforcement gap；原 gap 的裁决与后续动作见下。）

### B13b 裁决（2026-10-22）

> 依据 B13b 对账裁决（汇总见 `tasks/slices/B13B-adr-enforcement-reconciliation.md`）。本小节记录原 gap 的裁决痕迹，避免静默删除或静默降级；被 DELETE 的条目不回填历史文件内容，其原文摘要与证据保留在 B13b 汇总的逐条裁决台账中。

- 修复-本批转下批 B 轨（DELETE，本批未落地代码；Lead 裁决 Q6：不在本批实现）：原 gap「持久化 writer 返回 error 时不产 TurnResult」——修复方案已定（`adoption_workflow.ex:202-232` persist error 分支构造 failed TurnResult（`status: "failed_recoverable"`）+ failure action_result，返回 `{:ok, action_result, turn_result}`；`workspace_channel.ex:2187-2221` 现有 ok 分支即广播；配注入 writer error 单测）；转下批 B 轨候选。

### B13B-DEFERRED-CLOSURE 落地（2026-10-23，作者拍板方案 A，与 ADR-0006 BB-4 同批）

- ✅ **关闭**「持久化 writer 返回 error 时不产 TurnResult」（VS-04 规则 5 / ADR-0010 #1）：
  `AdoptionWorkflow.finalize_adoption/7` 的 persist error 分支不再返回 `{:error, reason}`，而是产出
  **失败 action_result**（`status="failed"`、`persistence.persisted=false`、
  `persistence.reason_code="adoption_persistence_failed"`）+ **`failed_recoverable` TurnResult**
  （`phase="failed"`、作者可见文案「未保存/原候选保留/作品事实未修改」），返回
  `{:ok, action_result, turn_result}` 走既有 Channel 广播；原始持久化异常只进 developer 日志。
- 边界：结构性/无效 action 仍 `{:error}`；既有 action receipt 幂等语义不变（同 key 重复点击回放失败
  action_result，不产生第二次写入尝试）。
- 证据：`adoption_workflow_test.exs` 注入 `fn _ -> {:error, :disk_full} end` 单测（断言失败回执 +
  `failed_recoverable` TurnResult + author-safe 无原始错误文本）；Channel 广播回归。
- 执行记录与门禁见 `tasks/slices/B13B-adr-enforcement-reconciliation.md` §11.4。

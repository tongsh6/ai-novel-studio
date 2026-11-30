# ADR-0007：NextAction / AvailableAction v3

- 状态：Accepted
- 日期：2026-05-07
- 来源文档：
  - `../00c-state-and-contract-atlas.md` §5, §6, §7, §8, §9
  - `../05-turn-behavior-and-state-model.md` §6, §12, §13
  - `../07-workbench-ui-contract.md` §2, §3
  - `../contracts/VS-03-behavior-lifecycle-contract-pack.md`
- 影响范围：Behavior / UI / TurnResult / Trace / Slice
- 相关不变量：`00c` §7 #7、#9、#10、#12
- 首个证明 slice：VS-03 Clarification / Confirmation Behavior 生命周期
- 取代：无
- 取代者：无

---

## 背景

作者下一步能做什么必须由 Orchestrator 裁决后进入 TurnResult，不能由 UI 根据按钮或字段自行发明。

VS-03 需要冻结 clarification / confirmation roundtrip 所需的最小 `NextAction` / `AvailableAction` contract。

## 决策范围

本 ADR 冻结 `contracts/VS-03-behavior-lifecycle-contract-pack.md` §3 的动作 subset 和 AvailableAction envelope。

## 非目标

- 不冻结最终按钮文案。
- 不冻结全部 UI action taxonomy。
- 不冻结 candidate adoption action。
- 不冻结 projection refresh action。

## 考虑过的方案

### 方案 A：UI 直接提交按钮名

- 优点：实现快。
- 缺点：按钮名会变成业务 contract，stale action 难以校验。

### 方案 B：只让作者继续自然输入

- 优点：最少结构。
- 缺点：confirmation / cancellation / retry 无法稳定绑定目标。

### 方案 C：NextAction + AvailableAction

- 优点：primary next step 和可选动作清晰，可校验 stale / invented action。
- 缺点：需要后端生成 action envelope。

## 最终决策

采用方案 C。VS-03 只冻结 continue_dialogue、answer_clarification、confirm_before_execute、reject_or_cancel_confirmation、cancel_pending_behavior、retry_action、narrow_scope、no_further_action。

## 决策理由

动作 envelope 让 UI 保持轻量：它只呈现和提交作者选择，真正的 state transition 仍由 Orchestrator 裁决。

## Contract 影响

- `TurnResult.primary_next_action` 必须来自 Orchestrator。
- author-blocking AvailableAction 必须引用 BehaviorState。
- action 必须带 idempotency key 和 trace ref。

## Umbrella 边界影响

application 生成和校验 AvailableAction；web/frontend 只提交 action input；domain 不处理 UI 事件；agent 不接收 UI action。

## UI / Trace / Replay 影响

UI 不能提交 invented action。Trace 必须记录 action 来源和处理结果。Replay 能解释 stale action 为什么被拒绝或恢复。

## 垂直切面证明

VS-03 证明 stale / duplicate confirmation 不产生新执行，cancel action 只能关闭对应 behavior。

## 迁移与兼容

历史 UI 事件需要映射为当前 ActionInput，不能直接写状态。

## 后续工作

- VS-05 冻结完整 UI roundtrip。
- VS-04 冻结 candidate selection / adoption 相关 actions。

---

## enforced_by

- apps/novel_application/lib/novel_application/available_action_builder.ex
- apps/novel_application/lib/novel_application/action_validator.ex
- apps/novel_application/lib/novel_application/action_idempotency_service.ex
- apps/novel_application/lib/novel_application/execution_orchestrator.ex
- apps/novel_domain/lib/novel_domain/behavior_state.ex
- docs/design/schemas/foundation/turn_result_v3.json
- apps/novel_application/test/novel_application/action_roundtrip_test.exs
- quality/acceptance/scenarios/au02-candidate-adoption-bridge.yml
- quality/acceptance/scenarios/q1c-adopted-content-revision.yml
- pending: 原au06-single-active-confirmation.yml（2c34c706前版保留）服务端动作授权、过期确认拒绝及最新合法动作可执行的完整顺序待现原生入口核证。

## enforcement_gaps

**2026-10-30 ADR-0031 承接说明**：[ADR-0031](ADR-0031-core-chain-semantics-narrowing-v3.md) 已由作者正式接受。按真实生产/消费链定义现役 available_actions；无现役消费者的旧动作/next-step 字段要求退出当前规范，但需逐项审计与历史读取兼容。普通回复可无业务按钮但仍有统一裁决；已有恢复/采纳能力保留，字段清理及页面回归未完成。 本文最终决策段保留为历史，以上是当前规范关系说明，不代表实现缺口关闭；执行来源见 [B49 收口](../../../tasks/slices/B49-core-semantics-and-adr-review.md#716-c02-实施基线收口)。

- B13b 裁决（2026-10-22，降级：收窄 ADR 冻结动作集）：实际生产者只有 `answer_clarification`/`confirm_before_execute`/`reject_or_cancel_confirmation`/`cancel_pending_behavior`（`execution_orchestrator.ex:203-220`）及 candidate/artifact 动作；`retry_action`/`narrow_scope` 的恢复面由 DS03 的 AgentRun 控制坞承载（2026-07-28 真实 Tauri 三场景 PASS），`continue_dialogue`/`no_further_action` 无生产者、无 UI 消费者。ADR-0007 应缩窄冻结集，或为 canonical recovery action 另开 slice。
- B13b 裁决（2026-10-22，降级：字段退役）：线格式只有 `available_actions`（`turn_result_v3.json:56`），`primary_next_action` 全仓无生产者/消费者；schema 遗留 optional `next_action`（`:35`）也无生产者。primary next step 由 `behavior_state.active.required_next_action` 表达（`execution_orchestrator.ex:189`）；ADR-0007 Contract 影响与 draft VS-05 §2 的 `primary_next_action` 必填应退役（§11.4：走新增 ADR）。

### B13b 裁决（2026-10-22）

> 依据 B13b 对账裁决（汇总见 `tasks/slices/B13B-adr-enforcement-reconciliation.md`）。本小节记录原 gap 的裁决痕迹，避免静默删除或静默降级；被 DELETE 的条目不回填历史文件内容，其原文摘要与证据保留在 B13b 汇总的逐条裁决台账中。

- 降级（收窄冻结动作集，改写见上方 gap）：`continue_dialogue`/`retry_action`/`narrow_scope`/`no_further_action` 无生产者，恢复面由 DS03 AgentRun 控制坞承载。后续动作：按 ADR README §11.4 另立新 ADR 收窄动作集（本批不新建 ADR）。
- 降级（字段退役，改写见上方 gap）：`primary_next_action` 未实装。后续动作：按 ADR README §11.4 另立新 ADR 退役该字段，并同步 draft VS-05 §2（本批不新建 ADR）。
- 修复-本批转下批 B 轨（DELETE，本批未落地代码）：原 gap「`behavior_actions/4` 生成动作不带 `trace_ref`」——修复方案已定（`execution_orchestrator.ex:203-220` 增 `turn_id` 入参并给 4 个动作加 `trace_ref: "decision_trace:#{turn_id}"`，配断言）；转下批 B 轨候选。

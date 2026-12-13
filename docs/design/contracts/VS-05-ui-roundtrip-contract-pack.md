# VS-05 UI Roundtrip Contract Pack

> 状态：draft for ADR-0014 and ADR-0015 acceptance（2026-05-07）
>
> 角色：为 `tasks/slices/v3/VS-05-ui-available-action-roundtrip.md` 关闭实现前文档 blocker。本文是 VS-05 的 contract pack，不是 implementation plan，不授权代码实现。

---

## 1. Scope

VS-05 只证明 Workbench UI roundtrip 的最小闭环：

```text
TurnResultViewModel
→ UI renders available action
→ AuthorActionInput
→ action validation
→ stale / invented action rejection
→ new TurnResultViewModel
→ redacted TraceSummaryView
```

VS-05 不实现最终前端组件，不冻结视觉系统，不执行工具，不写 production state。

---

## 2. TurnResultViewModel 最小 Schema 草案

TurnResultViewModel 是 Workbench UI 的主消费 envelope。

| Field | Type | Required | VS-05 rule |
|---|---|---:|---|
| `turn_id` | string | yes | 当前 turn |
| `schema_version` | string | yes | UI contract version |
| `assistant_message` | object | yes | 作者主消息，必须事实一致 |
| `turn_phase` | enum | yes | 来自 ADR-0006 |
| `turn_status` | enum | yes | 来自 ADR-0006 |
| `primary_next_action` | enum | yes | 来自 ADR-0007 |
| `available_actions` | array | yes | 来自 Orchestrator，不由 UI 发明 |
| `ui_cards` | array | yes | 语义卡片，不是组件名 |
| `active_behavior` | object or null | yes | author-blocking behavior 摘要 |
| `trace_summary` | object or null | yes | redacted TraceSummaryView |
| `projection_hints` | array | yes | 来自 ADR-0016，只触发刷新 |
| `disabled_reason` | string or null | yes | 当前无法行动原因 |
| `debug_refs` | array | yes | 普通作者视图不得使用为业务数据 |

规则：

1. UI 主渲染只依赖 TurnResultViewModel。
2. TurnResultViewModel 可以引用 trace / behavior / tool / projection，但不暴露 raw internal objects 作为主数据源。
3. `assistant_message` 不能宣称 trace 中未发生的动作。
4. `available_actions` 为空时，UI 只能提交自由文本或刷新。
5. 服务端必须保留或可取回当前可执行 TurnResultViewModel；AuthorActionInput 只能回传 action 引用，不能用客户端回传的完整 TurnResultViewModel 作为授权依据。

---

## 3. AvailableAction Roundtrip Subset

VS-05 复用 ADR-0007 的 action subset，并补 UI roundtrip 字段。

| Field | Required | Rule |
|---|---:|---|
| `action_id` | yes | TurnResult 内稳定 id |
| `action_type` | yes | 必须在 accepted action set 内 |
| `source_turn_ref` | yes | UI 提交时必须回传 |
| `behavior_ref` | no | author-blocking action 必须存在 |
| `target_ref` | no | confirmation / candidate / cancellation 必须存在 |
| `enabled` | yes | disabled action 不能被执行 |
| `disabled_reason` | no | disabled 时必须能解释 |
| `submission_contract` | yes | 规定 payload required fields |
| `idempotency_key` | yes | 防重复提交 |
| `trace_ref` | yes | action 来源 trace |

AuthorActionInput validation:

| Validation | Failure outcome |
|---|---|
| server-side source TurnResultViewModel exists or is rebasable | missing / stale source TurnResult |
| `source_turn_ref` still current or rebasable | stale action TurnResult |
| `action_id` exists in source TurnResult | invented action rejection |
| `action_type` matches stored action | validation failure |
| disabled action not accepted | rejected TurnResult |
| required behavior / target refs match | stale or mismatch rejection |
| idempotency key not duplicate, or duplicate returns existing result | idempotent response |

---

## 4. UI Card Type 最小集合

VS-05 只冻结 UI roundtrip 需要的 card type 集合。

| card_type | Source | Rule |
|---|---|---|
| `candidate_set` | CandidateSet | tentative unless adopted trace exists |
| `clarification_prompt` | BehaviorState clarification | requires `answer_clarification` action |
| `confirmation_request` | BehaviorState confirmation | requires target and impact summary |
| `recovery_prompt` | failed recoverable decision | requires retry / narrow / continue action |
| `trace_summary` | TraceSummaryView | must be redacted |
| `projection_notice` | ProjectionHint | refresh only, no write |
| `capability_notice` | registry / policy summary | informational |

Rules:

1. UI cannot invent `card_type`.
2. card does not imply action.
3. card facts must match TurnResult / trace.
4. creative tentative artifact display uses semantic `candidate_set`; cards do not embed business actions.
5. `available_actions` is the only source for submit-capable actions; UI must not derive adoption or candidate actions from `card_type`.

### 4.1 Creative card correction

The previous creative artifact projection that emitted adoption-style cards for newly generated tentative materials is retired for the v3 runtime. The current rule is:

```text
TentativeArtifactSet
→ candidate_set ui_card (display only)
→ separate available_actions
→ AuthorActionInput references the available action
```

`choose_candidate` means author selection intent only. It is not an adoption decision and does not imply production write.

### 4.2 2026-07-15 决策面修订指向

本节冻结时的 card type 最小集合已被 `adr/ADR-0024-decision-surface-registry-v3.md`（Proposed）修订：UI 决策契约中心改为决策面注册表（见 `07` §4.1），ui_cards 收缩为信息通告 lane，现行集合为 `candidate_set` / `confirmation_card` / `result_card`（`confirmation_request` 文档侧更名，其余原集合成员处置见 ADR-0024 决策 3）。本节 Rules 1-5 与 §4.1 的 creative card correction 全部保留并被 ADR-0024 强化。历史冻结内容不改写，仅由本小节指向当前有效契约。

### 4.3 BIZ-05 候选用途与历史恢复（2026-10-18）

`choose_candidate` 只授权 `creative_exploration` 来源帧且 `kind=creative_direction` 的
CandidateDirection。流程建议沿模型回复说明；产物的 accept/discard/edit_then_accept
仍指向真实 artifact，不创建同名 work_direction。协议层拒绝用途与回复形态的矛盾，
不通过候选非空强转探索帧；授予动作、服务端提交校验、历史恢复和前端消费同守此边界。

历史候选缺少 kind 时保留原内容供回看/讨论，但撤销旧 choose_candidate 权限；不通过
文案猜测用途，也不改写历史持久记录。作者可用自然对话重新提出方向，由当前协议产出新候选。

---

### 4.4 单项作者决定的反馈和回查（提议）

按 [ADR-0038](../adr/ADR-0038-work-author-decisions.md) 与 [07 §4.1](../07-workbench-ui-contract.md#41-决策面注册表) 交付 S10。对话中一条消息可展示多项实际结果，每项独立定位、调整和撤销。历史结果不授予当前写权限。断线后按原提交核实结果，动作版本变化时保留输入并展示当前项。候选采纳、回答问题与既有决定的变更各自核定，不从回复文案派生可用动作。

---

## 5. TraceSummaryView Redaction Policy

VS-05 only freezes author-visible redaction.

TraceSummaryView subset:

| Field | Required | Rule |
|---|---:|---|
| `trace_ref` | yes | DecisionTrace ref |
| `summary` | yes | author-safe explanation |
| `reason_codes` | yes | machine-readable, non-sensitive |
| `visible_steps` | yes | redacted step summaries |
| `redaction_level` | yes | `author_safe` for VS-05 |
| `debug_available` | yes | boolean only; no raw debug material |

Author-visible summary must not include:

- provider raw prompt
- hidden policy text
- sensitive memory content
- unredacted tool input / output
- internal scoring details
- debug-only trace refs as business data

---

## 6. Proof 草案

| Proof | Expected assertion |
|---|---|
| turn result is sole UI source | UI contract reads TurnResultViewModel, not internal trace/tool objects |
| invented action rejected | unknown action_id cannot advance state |
| stale action rejected | old source_turn_ref cannot mutate current state |
| disabled action rejected | disabled action returns explanation only |
| valid action re-enters main chain | accepted action produces a new TurnResultViewModel |
| server source of truth | forged client `source_turn_result` cannot authorize an action absent from server-held source TurnResultViewModel |
| trace summary redacted | author view excludes prompt / hidden policy / sensitive memory |
| projection hint refresh only | UI refresh action cannot write state |
| message truthfulness | assistant_message matches trace and adopted state facts |

---

## 7. ADR-0014 and ADR-0015 Acceptance Review

ADR-0014 can enter Accepted because this pack provides author-visible TraceSummaryView redaction rules.

ADR-0015 can enter Accepted because this pack provides the VS-05 TurnResultViewModel and UI action roundtrip contract.

Acceptance does not authorize code. It only means VS-05 has stable design inputs for a later implementation plan after user approval.

---

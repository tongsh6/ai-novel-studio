# VS-00F · 后续维护、真实消费与余项

[总任务](../VS-00F-five-ledgers-three-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

## 维护 StateTrace 后续 checkpoint

- 状态：**todo（维护及裁决的持久留痕）**。作者需能在重开后查到谁改了什么、基于哪版材料、改前改后结果如何。11 月 13 日作者要求最小持久记录，只有现有持久事实无法承载时才考虑新实体。随 [B67](../B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 取一个系统维护样本，随裁决取一个作者动作样本。核对成功变更、重复操作及回滚的真实后果，回看时不重发模型请求或再次写入。记录是否能解释变化由本小节验，当前事实是否正确由业务任务验。先核最少须持久保留的事实，旧五账专用表与独立回放栈继续按 ADR-0037 退役。[追溯设计 §10–11](../../../docs/design/06-memory-context-and-trace.md#10-statetrace-与-memorytrace)

以下为此前 CP 的设计、决策及盘点原始记录。
- 来源：本文件 CP1 剩余登记、[VS-00F 契约 §3.2](../../../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md#32-增量更新的自动通过首次契约化-25-93-policy)、[全量对账 B05/E10](../../2026-10-27-design-to-execution-reconciliation.md#42-契约adr-与-schema)。权威账面每次真实变更须有 StateTrace；业务日志或面板可读不能替代权威变化回放。
- 下一步：从章摘要/账面维护及作者裁决的实际入口盘点变更、事务结果、现有 StateTrace producer/存储/读取方，确定哪些已有记录、哪些只有业务日志，再冻结同源追踪与失败矩阵。该盘点不修改旧记录、不预建第二 trace 系统。
- 完整后果：覆盖系统发起与作者发起两类合法权威变更，真实前后状态、来源与作品/会话/turn 关联可追溯；失败/回滚不产生虚假权威 diff，重复请求不重复变更；既有 Replay/Why 消费保存的事实，回放无 provider 调用与生产写入。章摘要维护的同源缺口若仍存在，须明确同批修复或具体承接，不能只补一处日志便关闭维护 trace 债。
- 证明：局部转换/回滚/幂等/引用隔离测试，加外部真实工作台触发维护或裁决→持久 StateTrace→作者可见回放的场景证据；脚本直接写 trace 或只读日志不算产品闭环。实施前补齐该 checkpoint 的七问与具体 driver；产品代码不增加验收感知逻辑。
- 依赖与边界：复用已有 StateTrace、采纳矩阵与真实回放入口；B43 的统一裁决及 B45 的必要契约按消费者协同，本项不替它们产生 decision 或全量整理 schema。五账其余 schema 先核真实 wire consumer；R2/design_ref、定期 durable 对账和 dismiss/Experience Engine 仍按原条件，不因本项入队自动开启。

### CP0 盘点（2026-10-31）

| 变更来源 | 真实写入 | 现有 trace | 可回放性 | 缺口 |
|---|---|---|---|---|
| 作者采纳/覆盖/编辑（AdoptionWorkflow） | adoption writer 持久化 + TurnResult `adoption_state.resolved`/`projection_refs` | `state_trace_refs` 嵌入 TurnResult，`trace_status: :summary_level`；ref 为 `state_trace:<turn>` 合成串 | Why/Replay 读取 TurnResult 内 refs；无独立 StateTrace 行可查询 | 前后状态、mutation receipt 只有摘要；跨进程/重放只能靠 TurnResult 保存副本 |
| 系统账面维护（LedgerMaintenance） | `ledger_entries` upsert（弧光/关系/信息/承诺/情绪） | **无 StateTrace**；仅 `ledger.update.*` 业务日志（ADR-0018），失败降级为 `{:degraded, reason}` | 不能按 trace 回放前后值/来源；业务日志不能替代权威变化回放 | 需要同源 trace 或明确“维护变更不承诺逐条 trace”的边界 |
| 作者裁决（审读/consolidate） | ledger 更新 + review report | 通过 adoption/turn trace 部分关联；维护派生变更仍走 LedgerMaintenance | 部分 | 同上 |
| 章摘要维护 | draft/summary 持久化 | 摘要 revision_base/source_ref 在维护输入与账 source_ref；无 state trace | 部分 | 摘要变更本身无前后 trace |

**关键事实**
- 现有 `state_trace_refs` 是 **summary-level 嵌入引用**，不是持久 StateTrace 实体；`trace_status: :summary_level` 已在代码中显式承认。
- `LedgerMaintenance.run/2` 所有 bookkeeping 走 repo upsert，异常降级业务日志；没有 trace producer、没有 before/after、没有 trace 查询入口。
- 因此本 checkpoint 不是“补一节日志”可关闭；需要先冻结最小可持久 trace 契约（或明确 maintenance 不承诺 trace 的条件），再决定是否新增存储实体/迁移。B67 负责派生账正确性，不能代替 trace。

**CP1 待冻结（建议）**
1. 是否为 maintenance 引入**最小持久 trace**（work/chapter/turn 关联、before/after 摘要或 diff、source refs、mutation receipt、idempotency key）；优先复用现有持久形态，只有不可替代才新建实体。
2. 系统发起 vs 作者发起两类变更的来源/授权字段、失败/回滚矩阵（失败不产生虚假 diff，重复不重复变更）。
3. Replay/Why 消费：只读已保存 trace，无 provider/生产写入；缺 trace 诚实 partial，不用业务日志伪装。
4. 与 B43/B45/B67 的边界：不生成平行 decision、不整理全量 schema、不接管派生账正确性。

**未被本记录完成**：任何实现、schema、迁移、页面或 rollout；本轮仅只读盘点。需作者/ADR owner 对“新增持久 StateTrace vs 明确不承诺 maintenance 逐条 trace”做裁决后进入 CP1。

### 2026-11-13 作者选 A：最小持久 StateTrace

- **决策**：作者选择 A——为 maintenance 引入最小持久 StateTrace 实体，不采用“不承诺逐条 trace”的边界豁免，不延期。
- **最小字段（冻结前确认）**：work/chapter/turn 关联、before/after（摘要或 diff）、source refs、mutation receipt、idempotency key；优先复用现有持久形态，只有不可替代才新建实体。
- **实施前**：冻结 schema/迁移设计（与 B45 协同），补齐 CP1 七问与真实 driver；覆盖系统发起 vs 作者发起两类变更、失败/回滚矩阵（失败不产生虚假 diff、重复不重复变更）。
- **消费**：Replay/Why 只读已保存 trace，无 provider/生产写入；缺 trace 诚实 partial，不用业务日志伪装。
- **边界**：不生成平行 decision、不整理全量 schema；B67 仍负责派生账正确性。
- **下一步**：先冻结 schema/迁移设计并获作者授权，再实施；未授权前不改表。

## B06 分账契约与真实消费 checkpoint

- 状态：**done（2026-10-31 CP0–CP2 完成：三账枚举/DTO schema/safeParse/历史空账正反例 + 真实 Tauri 脉络与审读裁决回归 PASS；读取失败页面外部诱发仍为登记残差）**。
- 来源：[VS-00F §2/§7](../../../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md#L33)、[全量对账 B06](../../2026-10-27-design-to-execution-reconciliation.md#42-契约adr-与-schema) 要求分账状态与 payload 的 schema/codegen 承接；不是重新创造五账领域。
- 只读事实：`LedgerEntry` 仍在 Elixir 中分别声明 promise/conflict/emotion 状态；`ledger_entry.json` 的 status/payload 仍为宽泛 string/object。真实消费链已存在：`LedgerViewService.threads/1` → Channel `get_ledger_threads` → `socket.ts` 的手写 `LedgerThreadEntry`/类型断言 → `StructurePanel` 脉络面板。生成的 `LedgerEntrySchema` 与实际投影字段不同，不能将领域信封直接强套到 wire，也不能以存在生成物代替实际校验。
- 下一步：逐账核对现役领域值、更新/读取 producer、持久形状、面板 DTO、探索/规划消费者与历史空值；形成“字段/状态—契约真源—生成物—校验点—真实消费者”矩阵。先判定哪些约束已冻结且有消费者、哪些属于合法局部投影或尚待契约澄清，再决定最小 schema/codegen/适配范围；本次不冻结新字段、状态或阈值。
- 完整后果：沿既有五账语义补齐实际所需的分账契约、同源生成和必要运行时校验，覆盖合法值、跨账错用状态/载荷、缺失/无效数据、历史读取与空账；读取失败不得伪装成成功空账，投影不能获得领域写入权。生成类型须由真实接收/消费点使用，不能只增加 JSON 文件或让领域和 UI 各维护一份枚举。
- 证明：schema/codegen 与实际 wire 的正反例、领域/投影兼容和历史数据测试，加外部真实工作台五账查看及原审读/裁决回归，证明面板继续消费真实来源且无额外权威写入；模型侧若消费受影响字段，同批核对实际请求与观察来源，不靠专用 packet 补漏。实现前补齐七问与具体 driver，局部类型检查不代签完整消费链。
- 归属与依赖：VS-00F 负责五账对象与真实消费者范围，[B45](../B45-schema-legacy-governance.md) 协同 schema/生成/opaque/历史兼容纪律；维护 StateTrace 仍由上节负责。本项不冻结 R2/design_ref、不启动 durable/dismiss/Experience Engine，不把“契约缺口”解释成现有全部账面数据均非法。

- 2026-10-30 首批 schema 排期：按 [B45 §7](../B45-schema-legacy-governance.md#7-字段与消费者映射交付2026-10-30-纳入队列) 交付本链字段/状态的 producer、转换、真实校验、consumer 与历史兼容映射及具体修改清单；映射不是实际接线完成，不改变本 checkpoint 的完整验收范围。

### B06 CP0 盘点（2026-10-31）

| 账 | 领域状态（`LedgerEntry`） | 现役 payload 键 | producer/更新路径 | 持久/历史 | 面板 DTO 消费 |
|---|---|---|---|---|---|
| arc | ON_TRACK/STALLED/DRIFTED/RESUMED/COMPLETED/RETIRED（机械 only ON_TRACK/STALLED） | last_seen_chapter/last_seen_seq/presence_note | LedgerMaintenance 采纳后记账 + B67 recompute | ledger_entries payload map；旧记录缺 seq/chapter 按读取 | `thread_entry` Map.take → socket 手写 `LedgerThreadEntry` → StructurePanel |
| conflict | ACTIVE/DORMANT/REVIVED/ABSORBED/ABANDONED/RESOLVED（机械 ACTIVE/DORMANT） | line_kind/last_advanced_chapter/last_advanced_seq | record_main_conflict + dormancy/recompute | 同上 | 同上 |
| information | HIDDEN/PARTIALLY_REVEALED/REVEALED/LEAKED | fact/planned_reveal/planned_reveal_seq | plan info 建账 + 前指泄露 + 释放 | 同上；`ledger_information_payload.json` 生成但无真实校验 consumer | 同上 |
| promise | OPEN/PROGRESSING/FULFILLED/BROKEN/RELEASED | promise_kind/content（genre 种子） | ensure_genre_promise；裁决转移 | 同上 | 同上 |
| emotion_curve | MATCHED/DEVIATED/UNPLANNED | intended/realized/seq | record_emotion_curve 每采纳章一条 | 同上 | 按状态计数显示 |

**面板 DTO 现状**：`LedgerViewService.threads/1` 输出 `id/ledger/subject_label/subject_ref/status/payload/source_refs/last_event_chapter`；前端 `socket.ts` 手写 `LedgerThreadEntry`/`LedgerThreads`，无运行时 schema/safeParse；`payload` 为 `Record<string,unknown>`，status 为 string；与 `ledger_entry.json` 领域信封不同（不是 `entry_id/work_ref/design_ref/revision`）。

**缺口/冻结项（CP1 前置）**：
1. conflict/promise/emotion_curve 没有独立 enum JSON（仅 arc/information/ledger 有）；领域硬编码状态集，生成物缺三账状态词表。
2. 面板 DTO 无 schema/生成类型/运行时校验，跨账错用 status/payload 不会被页面校验发现。
3. `ledger_entry.status` 仍是宽泛 string，payload open；信息 payload schema 无消费者。
4. 读取失败与合法空账需区分：当前 `threads/1` DB 异常会冒出而非诚实空；Channel 未在校验失败时给出明确处置。
5. 历史空值/旧 payload 读取需测试；投影不能获得写入权（只读 Map.take）。

**CP1 最小范围（拟）**：补 conflict/promise/emotion_curve enum JSON 或明确由领域生成治理；新增面板 DTO schema（ledger enum + status string + payload open/opaque）并生成前端类型，`get_ledger_threads` 接收处 safeParse（告警容错，不静默改数据）；空账/读取失败/历史缺字段正反例；真实 Tauri 脉络面板查看与审读/裁决回归。

- 未完成：面板 DTO schema/codegen/safeParse、三账 enum 词表、真实页面回归；本记录不冻结新 payload 字段/阈值。

### B06 CP1 实施记录（2026-10-31）

- 新增 enum SSOT：`foundation/enums/conflict_ledger_status.json`（ACTIVE/DORMANT/REVIVED/ABSORBED/ABANDONED/RESOLVED）、`promise_ledger_status.json`（OPEN/PROGRESSING/FULFILLED/BROKEN/RELEASED）、`emotion_curve_status.json`（MATCHED/DEVIATED/UNPLANNED）；`mix codegen.enums` 生成 Foundation 模块，`--check` in sync。
- 新增面板 DTO schema：`foundation/ledger_thread_entry.json`（id/ledger 枚举/subject_label/status/payload/source_refs/last_event，additionalProperties=false）与 `foundation/ledger_threads.json`（五账分组，合法空账=五个空数组，additionalProperties=false），共 44 份 schema；`pnpm codegen:schemas` 生成前端类型。
- 前端：`LedgerThreadEntry/LedgerThreads` 改为 generated 类型；新增 `ledgerThreadsWire.parseLedgerThreads`，schema 校验失败 **显式抛错**（不伪装空账），合法空账/历史缺 optional 字段/合法条目通过；`get_ledger_threads` 接收处使用。
- 测试：合法空账、合法条目、历史条目缺 payload/source_refs、未知 ledger 显式失败、缺分组/非对象失败；frontend 652/652、typecheck/lint 通过；后端枚举全量 mix 1048/0。
- 未完成：CP2 真实 Tauri 工作台五账查看 + 原审读/裁决回归；读取失败在页面显式错误态的证据；模型消费未涉及。

### B06 CP2 真实页面证据（2026-10-31）

- `au12-character-identity-merge` 真实 Tauri 窗口 PASS：打开档案→脉络 tab 显示五条脉络，`arc_ledger_unified_to_single_subject`、`merge_performed_no_adoption_or_content_write` 等断言通过；证据 `artifacts/slice-verify/au12-character-identity-merge-tauri/`。该场景直接触发 `channel.get_ledger_threads.done` 与面板读取，证明 DTO schema/前端解析不阻断真实消费。
- `au13-review-adjudication-roundtrip` 真实 Tauri 窗口 PASS：五账只读面板 + 8 findings 全处置（accept_drift/dismiss/revise_design/revise_prose），审读/裁决回归通过；证据 `artifacts/slice-verify/au13-review-adjudication-roundtrip-tauri/`。
- 合法空账：审读场景覆盖空 report/五账 readonly 视图；非法 DTO/未知 ledger 由 `parseLedgerThreads` 单测显式失败，不伪装空账。
- 残差：读取失败页面显式错误态未被外部故障注入驱动（代码路径为 reject → StructurePanel archiveError，单测覆盖 schema 失败）；模型侧未消费该面板 DTO，未伪造模型证据。
- 门禁：frontend 652/652、typecheck/lint；backend mix 1048/0、enum codegen in sync；两个真实页面场景 PASS。




## 2026-10-30 章节修订派生账面的承接

旧章修订、贡献删除、乱序/过期维护导致当前派生账面不一致的范围由 [B67](../B67-revision-aware-ledger-maintenance.md) 唯一承接；本任务的维护 StateTrace 与 B06 契约继续负责各自范围。trace 可追溯、schema 可解析都不能代签派生值正确，也不以新任务取消本任务历史或条件项。

## Experience 条件余项转交（2026-10-30）

原 dismiss 日志在 Engine 出现后的经验收编转由 [B68](../B68-experience-rule-governance.md) 承接其证据/提炼/审阅/规则生命周期，本任务只负责自身审读事件真实且可追溯；当前仍不启动 Experience Engine，也不将日志留痕写成经验闭环已完成。

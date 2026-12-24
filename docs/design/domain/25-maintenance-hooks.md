# Maintenance Hooks

> 2026-12-13 · 创作决策重构请先读[作品变化任务队列](#作品变化任务队列)。本轮后台核对范围以该节为准，当前创作必须重提什么由 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#稍后决定何时必须重提) 判断，不沿用下文早期的默认逐项采纳路径。首批支持人物整理与已有成果核对，进度与验证见 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#随创作消化待采纳项)。

> 状态：v3 体系领域层 · 当前权威（领域细节）。归 v3 治理、服从 v3 原则（见 `docs/design/README.md`「整合原则：以 v3 为主体，吸取 v2」）；标题/历史中的 v2 仅为来源标记。
>
> 角色：`docs/design/domain/24-novel-intent-catalog.md` 中维护族的运行展开文档，并依赖 `docs/design/04-execution-orchestrator.md`、`docs/design/07-workbench-ui-contract.md`、`docs/design/domain/22-continuity-model.md`。
>
> v3 定位：本文的 maintenance hook 链路是 `docs/design/08-novel-element-model.md`§5「三态对账」中**实现态提炼**的机制实现——从已采纳正文提炼实现态、产 tentative、经 adoption 进权威层（对应 08 NEM-GAP-06）。
>
> 目标：定义 v2 中小说层默认 maintenance hook 链路，包括触发时机、产物类型、pending adoption 路径、validator 角色、失败与修正处理，以及它们与正文执行、长跑 checkpoint 和连续性权威层的关系。

---

## 作品变化任务队列

**2026-12-13 确定方向，2026-12-14 首次接入。** 作者确定采用任务队列处理创作过程中积累的变化。队列记录“应用还需要核对什么”，[创作决策](../contracts/VS-04-adoption-boundary-contract-pack.md#随创作吸收信息与结束待办)回答“作者还需要决定什么”。十次编辑可以合并分析一次，作者可能一件事也不用处理。排队、重试和等待模型都不增加作者待办。

队列与作品保存在同一 SQLite 库，执行时沿用现有监督树和[单主 Agent](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)。先区分本轮目标和现有实现。

### 后台只核对已有创作决策

**2026-12-14 作者确认收敛范围。** 「稍后决定」是作者明确推迟的选择，任务队列是应用尚待完成的核查，两者没有一一对应关系。前台[按目标核查依赖](../contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)不需要先产生作品写入。作者可以刚暂缓就提出一个必须解决它的新目标，后台没有任务、执行失败或还没运行都不能绕过这道判断。

| 责任 | 本阶段处理方式 |
|---|---|
| 作品提交与 Hook | 原业务对象给出实际变化。需核对的范围随原事务登记，提交后只唤醒。回滚不产生任务，不在保存时请求模型 |
| 后台业务任务 | P1 只推进已有创作决策核对。按对象、版本、原始依据和修订来历缩小范围，必要时请模型核对未绑定的关联。没有待核事项时不派空任务。普通查阅、试读、暂缓本身不新建文学维护任务 |
| 持久队列和调度 | 合并、领取、让路、重试、恢复及按实际范围确认。队列不解释文学内容，不按题材或作品类型派发任务 |
| 模型与应用 | 模型提交有依据的差异、已解决部分及尚需选择的影响。应用按原决策核版本、权限及实际效果，提交后刷新同一投影。后台不得替作者答题、静默解除必要等待、弹出无关问题或自行创建其他任务 |

日常人物资料和正文经历仍按 [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理) 随创作、审读及主动补查形成。已有小传、原文选段、来源失效和跨会话查阅须保留。迁移旧入口先接通正常创作消费者并核对结果。暂不按每次作品变化派发人物、伏笔、规划等独立巡检，也不开发动态任务注册或模型派单。

**P1 前向约束（2026-12-15 反向审查，待实施）。** 依 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-创作版本与整组事务) 保留完整效果核对、实际来源和重复工作消除。下文及旧实现的“自动采纳”在 P1 只表示既有效果有据可查。不得把后台核对写成作者点选、把原件搬入已采纳集合或借此提交同组其余项。按本次实际变化及有关对象查证，避免每次人物或概况修改后遍历全书旧稿。仅保留有实际消费者的核查；内部起草不触发人物补查，正式交付与真实写入分别按已有职责处理。回滚、重复领取、过期结果和让路保护仍适用。

### 首批支持的变化

- [WorkReviewQueue](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex) 在作品提交的同一事务中登记来源、对象和任务种类。变更的原文与前后版本仍以原始记录为准。普通对话、查询档案、署名或封面等不产生整理任务。
- 已保存的作品资料或正式人物修订，直接核对同书在先提案的全部要求。没有符合条件的提交就不自动采纳。新交付的首份小传若明确指向已有对话人物，可以补查那个人的设定。其余新稿仅沿原流程交付。
- 对话中的人物设定生效、改口或撤销时，旧归纳立即失效。符合 [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物小传随创作形成) 首批范围才重新归纳。正文提交后仅登记未读章节。前台实际读到该章时激活补查，当场已经选取原句则复用。修订再次将该章置为未读。选段只证明实际选取的范围。
- [ReviewDispatch](../../../apps/novel_application/lib/novel_application/review_dispatch.ex) 使用现有任务监督树，前台需要模型时让路。按作品领取、按对象合并，领取有效期内按原任务编号和本次领取凭证确认。单个对象无有效结果时独立退避，其他对象可以完成。重新配置本机模型可唤醒等待资源的任务，重启可接续已提交工作。
- [WorkReview](../../../apps/novel_application/lib/novel_application/work_review.ex) 先核对象和来源。[ReviewAnalysis](../../../apps/novel_application/lib/novel_application/review_analysis.ex) 由应用确定读取该人物的设定或当页正文，复用现有原文分页与版本读口，通过 Scope.operation_materials.review 供给本页实际材料；独立模型请求仅提供 submit_review，不参与读取、页码推进或合并。选段仍按实际供给页、真实原段和当前版本校验。应用复查版本，按同一事务保存结果和确认范围。结果只进入派生档案。现阶段仅使用已选的本机模型回环地址，未开放云端自动调用。
- 以上是 `240eb481` 实现基线。已有的自动人物归纳和读章后补查仍在运行。它们的职责迁回与跨稿判断见 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一创作决策交互与生命周期重构)，本次未改运行逻辑。

### 从业务提交到入队

1. 业务对象给出实际生效的变化。在保存原业务结果的同一事务里，把需要核对的变化写入本地持久化任务队列。队列只存作品、真实提交来源、变化对象、操作及范围、对应版本等定位信息。正文、候选原件与作者决定仍由原对象保存。
2. 事务成功后，应用层的 Hook 唤醒队列消费者。提交成功即可向作者返回结果。模型调用在事务外执行。事务回滚时没有任务。重放同一项提交以原提交身份及其具体效果去重，一次提交中不同对象的变化都要保留。
3. 消费者也在应用恢复、前台让出资源和任务到期时检查未完成工作。提交后即退出或漏掉唤醒，仍可从已提交的任务恢复。分析失败只影响尚未完成的整理。应用退出时停止本次执行，未完成工作留在队列中。

下表仅在有相关决定需要核对时适用。正式原文立即可查，已有过期依据随源变化失效，不依赖后台成功。

| 实际发生的变化 | 核对范围 |
|---|---|
| 作者采纳或修订正文，调整实际章场位置 | 按章节、位置和生效版本核对。新增正文即使没有已知关联，也可能改变早期设定 |
| 作者在对话中说定、改口、撤销，或亲自保存人物、规则、规划等内容 | 按人物或其他对象、决定及适用范围核对。只登记实际生效的变化，撤销时保留原对象和被撤销版本的引用 |
| 新方案首次交付 | 前台先判断是否需要交付，已有相关事项才需核对后续关系。不能用生成新稿推断已采纳、已暂缓或已解决 |
| 只读、普通聊天、未发送的手改、重传旧回执、仅改变关注方式 | 不触发文学分析。已有裁决、暂缓、保留及手改仍约束后续处理 |

打开档案只展示已有结果。主动补查可按明确范围优先处理。此前没有变化记录的旧书，在创作实际触及相关内容或作者要求补查时定向纳入，不在启动时回扫所有作品。

### 领取与让路

- **合并范围。** 按作品领取一批已提交变化，记录这批实际包含的来源和版本。同一对象连续改动可读最新有效内容，合并所有受影响范围，保留改口、撤销及原始出处。不同作品隔离，同一本书一次只运行一批后台分析。
- **保护前台。** 作者的写作请求优先。同一本地模型按“前台写作、作者主动补查、空闲自动分析”的顺序调度，后台分析串行执行。后台调用仍须符合已有模型配置、授权和预算。不能自行切换到云端。前台需要模型时暂停派发，在可取消的执行边界让路，未完成部分仍可继续。作者眼前的创作若需要同一材料，主 Agent 可直接取证，不等待后台完成，也不把过期结果当作现状。
- **只完成所领的工作。** 领取后到达的新变化继续排队。完成时只确认已核实的范围，并核对本次领取仍有效。进程中断后可重新领取，旧执行迟到的结果不能覆盖新结果。仅短暂故障做有限次退避重试，持续不可用时保留缺口，等待资源恢复或主动补查。

### 一批任务怎样被消化

1. **应用先核事实。** 按所指编号、目标版本、实际取材和稿件来历找到直接关联。能核定的已完成效果、失效依据和重复处理由应用直接处置，跳过模型步骤，仍须核验并提交结果。
2. **必要时由模型读懂变化。** 应用给出变化范围、已知关联、未核问题与可用的读取入口，不把整本书与所有待选稿塞入请求。复用主 Agent 的按需求证能力，使用独立的任务上下文，不伪造作者消息，不占用或更改前台对话。按需读当前原文、作者决定、人物和相关旧稿，寻找原先没有登记的关联。任务可以在空闲时合并处理，不为每章固定发起模型调用，不恢复[自动章摘要](../contracts/VS-00C-creative-context-assembly-contract-pack.md#cp2--自动章摘要方案退役2026-12-12)。
3. **逐项交回判断。** 对每个独立问题说明对象、依据、实际读过的范围、已成立或被纠正的内容、剩余差异及尚未核实之处。本次维护只开放只读求证与提交分析的能力，结论不能直接写正文、替作者选择或发送消息。姓名相同、提案多数、作者没有反对都不能证明同一人或同一效果。没有精确绑定的旧稿可供比较，不能倒填历史依据。
4. **应用核实并提交。** 核对当次实际供应的来源、当前版本、作者选择和允许效果。分析期间对象已变，只重核受影响部分。有效结果与本批完成范围一起提交，重试不重复写入或关闭。更新档案与待选投影后再通知界面。派生更新不重复触发同一来源的分析。整份自动采纳要求全部内容与预期效果均已成立，按原采纳边界记录一次，不重做已生效的操作。
5. **只留下真正的问题。** 按 VS-04 核定信息吸收、整份自动采纳和待办退出。明确留白可作为已理解的结果保留，无须循环重试。材料尚未读全时标明未核范围，保留续查位置。对尚需选择的差异保留依据和范围。由当前创作根据真实目标重提，不从后台发问或代办授权。

### 《雾渡》示例

作者先明确“沈砚寄过信”，随后改了《归》，又说明“父亲为什么改口先留白”。三次提交分别有据，若三次变化均待处理，后台可一次核对。旧稿中“只寄钱不寄信”失去依据，父亲未回信与父亲是否写过信仍要分清。若作者在分析途中又修订《归》，旧批次不能把新章节版本标为查过。人物档案按需整理，四份旧稿的去留按各自尚未解决的效果判断，作者无需处理三条任务或逐份清理原稿。

---

> **适用范围。** 本文第 1 至 26 节保留原维护设计及其他场景的边界。P1 的触发和调度以上节为准，采纳效果以 VS-04 为准。早期的逐章摘要、五本账、专职执行链、维护结果默认进入待采纳等约定，不作为 P1 的实现要求。

## 1. 文档定位

本文回答 8 个问题：

1. maintenance hook 为什么必须存在
2. 哪些动作会触发 maintenance hook
3. maintenance hook 会产出哪些对象
4. 这些产物先进入哪一层，何时 adoption
5. validator 在维护链路里扮演什么角色
6. maintenance 失败、漂移或冲突时怎么处理
7. long-run 与 checkpoint 如何接 maintenance
8. UI 如何稳定呈现维护结果

本文不负责：

- 具体 prompt 文案
- continuity 对象最终字段细节
- UI 布局

本文只冻结 maintenance 运行 contract。

---

## 2. 为什么 maintenance hook 必须存在

如果系统只会“写正文”，不会“维护状态”，长篇很快就会坏掉。

常见问题：

- 写完一章后没人更新当前状态
- 埋下的伏笔没有入表
- 已回收的伏笔还挂着 active
- 章节摘要缺失，后续续写只能重读正文

因此 maintenance 不是附属功能，而是正文链路的正式后处理层。

---

## 3. maintenance hook 的定义

maintenance hook 是：

**在正文或结构性创作动作完成后，系统自动触发的一组维护动作，用于把文本推进转换成连续性层、摘要层和运行层的结构化结果。**

它不是：

- 直接静默写生产状态
- 替代用户显式确认的后台黑箱

它必须遵循：

```text
trigger
  -> maintenance generation
  -> pending artifacts
  -> validation
  -> adoption / correction / discard
```

---

## 4. 设计目标

### 4.1 自动触发，但不静默定稿

maintenance 应默认自动跑，减少用户手工负担；  
但结果通常先进入 pending adoption，而不是直接成为权威层。

### 4.2 正文和连续性解耦但可追踪

正文是原始 source layer。  
maintenance 产物是从正文提炼出的结构化层。

二者必须：

- 解耦
- 可追溯
- 可修正

### 4.3 maintenance 结果必须可验证

maintenance 产物不能因为是“系统自己维护的”就免检。

它们必须经过：

- schema validation
- continuity validation
- adoption validation

### 4.4 maintenance 必须支持纠错

如果维护结果和事实不符，系统必须支持：

- correction
- supersede
- invalidate

---

## 5. hook 总览

小说层默认的维护 hook 至少包括：

1. `hook.SUMMARIZE_CHAPTER`
2. `hook.UPDATE_STATE_SNAPSHOT`
3. `hook.SCAN_NEW_FORESHADOWING`
4. `hook.SCAN_FORESHADOWING_RESOLUTION`
5. `hook.RECORD_TIMELINE_EVENT`
6. `hook.UPDATE_LEDGERS`（ADR-0026 / VS-00F 扩员：正文采纳后增量更新五本账受影响账目，输入=章摘要四栏+章计划映射）

### 5.1 说明

- `hook.SUMMARIZE_CHAPTER`
  - 生成章节摘要

- `hook.UPDATE_STATE_SNAPSHOT`
  - 更新关键状态切面

- `hook.SCAN_NEW_FORESHADOWING`
  - 发现新埋下的伏笔

- `hook.SCAN_FORESHADOWING_RESOLUTION`
  - 检测旧伏笔是否被回收

- `hook.RECORD_TIMELINE_EVENT`
  - 提炼关键事件进入时间线

---

## 6. 触发边界

maintenance 不应对所有动作都一视同仁。

### 6.1 默认触发动作

至少包括：

- `DRAFT_SCENE`
- `REVISE_SCENE`
- `DRAFT_CHAPTER`
- `REVISE_DRAFT`

### 6.2 条件触发动作

在特定 policy 下，也可包括：

- `GENERATE_CHAPTER_OUTLINE`
- `REVISE_CHAPTER_OUTLINE`

但这类通常不直接触发完整连续性维护链。

### 6.3 不应默认触发的动作

例如：

- 纯阅读
- 纯解释 / 总结当前状态
- 风格偏好修改

---

## 7. Trigger Contract

每次 maintenance hook 触发都必须有明确 trigger record。

### 7.1 trigger 最小字段

至少包括：

- `trigger_id`
- `source_intent`
- `source_turn_ref`
- `source_task_ref`（可空）
- `source_artifact_refs`
- `anchor_type`
- `anchor_ref`
- `triggered_at`

### 7.2 trigger 的作用

它至少要能回答：

- 是哪次创作动作触发了维护
- 针对哪一章 / 哪一场
- 基于哪些正文或结构源

---

## 8. maintenance artifact 类型

maintenance hook 默认产出的不是直接对象写入，而是 maintenance artifacts。

### 8.1 主要类型

至少包括：

- `chapter_summary_artifact`
- `state_snapshot_artifact`
- `foreshadowing_artifact`
- `timeline_event_artifact`
- `continuity_warning_artifact`
- `ledger_update_artifact`（ADR-0026 扩员：增量账面更新提议，LOW 风险走 §9.3 自动通过通道）
- `reconciliation_report_artifact`（ADR-0026 扩员：周期性账面 vs 设计态对账报告，永远作者裁决）

> 切分注记（ADR-0026）：`continuity_warning_artifact` = validator **逐项即时**冲突警告
> （§10/§14 语义，事件驱动）；`reconciliation_report_artifact` = **周期性批量**的账面
> vs 设计态漂移扫描（VS-00F §3）。触发与粒度不同，两名并存。

### 8.2 artifact 最小字段

至少包括：

- `artifact_id`
- `artifact_type`
- `source_trigger_ref`
- `source_artifact_refs`
- `target_object_type`
- `status`
- `content_ref`
- `revision_base`
- `requires_adoption`
- `created_at`

### 8.3 为什么先产 artifact

因为维护结果本质上仍是“提议”：

- 可能漏了
- 可能提错了
- 可能和当前权威层冲突

因此先进入 artifact 层更安全。

---

## 9. Pending Adoption Layer

maintenance 产物默认应进入 pending adoption layer。

### 9.1 默认路径

```text
source text / structure
  -> maintenance hook
  -> maintenance artifacts
  -> validation
  -> pending adoption
  -> accepted continuity objects
```

### 9.2 为什么不能默认直写

因为 maintenance 很容易出现：

- 误判伏笔
- 状态抽取过度简化
- timeline 事件粒度不对

### 9.3 哪些结果可自动通过

只有在 policy 明确允许且风险低时，少量 maintenance 结果可以自动进入权威层。

默认仍以 adoption 为主。

---

## 10. Maintenance Validator

maintenance validator 是专用校验层。

### 10.1 职责

至少负责：

- schema 合法性
- target object 合法性
- source traceability
- 基本连续性合理性
- 与当前权威层冲突检查

### 10.2 不负责的内容

不负责：

- 重新写正文
- 替作者拍板世界观方向

### 10.3 validator 的输出

至少包括：

- `is_valid`
- `warnings`
- `conflict_refs`
- `recommended_action`

### 10.4 recommended_action

至少支持：

- proceed_to_adoption
- require_review
- block_and_correct
- invalidate_artifact

---

## 11. 默认 hook 链路

### 11.1 章节正文完成后的默认链路

建议默认：

```text
DRAFT_CHAPTER / REVISE_DRAFT
  -> hook.SUMMARIZE_CHAPTER
  -> hook.UPDATE_STATE_SNAPSHOT
  -> hook.SCAN_NEW_FORESHADOWING
  -> hook.SCAN_FORESHADOWING_RESOLUTION
  -> hook.RECORD_TIMELINE_EVENT
```

### 11.2 场景正文完成后的默认链路

建议默认：

```text
DRAFT_SCENE / REVISE_SCENE
  -> provisional state snapshot updates
  -> provisional foreshadowing scan
  -> optional provisional timeline events
```

### 11.3 provisional 的意义

scene 级维护结果通常更适合作为 provisional continuity，在章级 checkpoint 或章完成时再进一步聚合。

---

## 12. 聚合与提升

maintenance 结果并不总是一步到位进入最终层级。

### 12.1 scene -> chapter 聚合

典型路径：

- scene-level provisional artifacts
- 在 chapter completion 或 checkpoint 时聚合
- 形成 chapter-level continuity artifacts

### 12.2 章级优先原则

对大多数连载创作来说，chapter 仍是默认的 continuity 结算边界。

### 12.3 允许例外

如果某些 scene 已经是强结算点，也可提前 adoption。

---

## 13. hook 与 long-run 的关系

maintenance hook 必须和 long-run 配合，而不是脱节。

### 13.1 long-run 内的 hook 触发

至少支持两类：

- per-unit hook
- checkpoint hook

### 13.2 per-unit hook

在每个 scene 或 chapter unit 完成后跑。

### 13.3 checkpoint hook

在 checkpoint 时聚合整理：

- summary
- state changes
- unresolved continuity issues

### 13.4 checkpoint 不等于 adoption

checkpoint 时可以生成更多 pending maintenance artifacts，  
但不意味着它们已经 accepted。

---

## 14. 失败与漂移处理

maintenance 结果可能失败，也可能漂移。

### 14.1 失败类型

至少包括：

- `SCHEMA_FAILURE`
- `SOURCE_MISSING`
- `CONTINUITY_CONFLICT`
- `AMBIGUOUS_EXTRACTION`

### 14.2 默认处理

- schema failure -> invalidate artifact or retry
- source missing -> fail hook
- continuity conflict -> require review / correction
- ambiguous extraction -> require review

### 14.3 漂移处理

当 maintenance 结果与已有权威层冲突时，不应静默覆盖。

默认路径：

- warning / correction
- adoption blocked
- supersede / invalidate

---

## 15. correction、supersede、invalidate

maintenance 结果天然容易需要这三条路径。

### 15.1 correction

用于：

- 系统提取方向不准
- 用户明确指出维护结果错了

### 15.2 supersede

用于：

- 新维护结果比旧结果更完整或更准确

### 15.3 invalidate

用于：

- 该 artifact 基于错误正文理解
- 相关 source 已被撤销或改写

---

## 16. adoption 规则

maintenance adoption 默认应逐项处理，而不是全自动吞掉。

### 16.1 默认可见动作

至少包括：

- accept
- edit_then_accept
- discard

### 16.2 batch adoption

可以支持 batch adoption，但前提是：

- 每项仍有独立 validator 结果
- 每项仍可追溯 source

### 16.3 高风险 adoption

以下通常应更谨慎：

- worldrule-like maintenance outputs
- 大范围 state snapshot 变化
- resolved foreshadowing 判定

---

## 17. Maintenance 结果的权威层落点

被接受的 maintenance 产物进入：

- chapter_summary
- state_snapshot
- foreshadowing
- timeline_event

### 17.1 不直接写回 source

例如：

- `chapter_summary` 不应直接变成 `chapter.summary` 唯一真相
- `snapshot` 不应直接覆盖 `character` 档案

### 17.2 结果是新增或 superseding 对象

维护结果更适合表现为：

- 新对象
- 新版本
- superseding 关系

而不是无痕覆盖旧对象。

---

## 18. 与 Memory 的关系

maintenance hook 直接喂给 Memory 的 warm tier。

### 18.1 主要 warm sources

至少包括：

- accepted chapter summaries
- accepted latest snapshots
- active foreshadowings
- accepted timeline events

### 18.2 provisional 与 memory

未被接受的 maintenance artifact 不应默认进入主 retrieval 路径，但可在 debug / review 视图中可见。

### 18.3 long-run resume

恢复时优先依赖 accepted maintenance 结果，而不是 provisional 草稿。

---

## 19. 与 UX 的关系

maintenance hook 的很多结果直接决定工作台卡片流。

### 19.1 常见卡片

至少包括：

- `adoption_card`
- `warning_card`
- `checkpoint_card`
- `result_card`

### 19.2 必须可见的内容

至少包括：

- 来源章节 / 场景
- 维护类型
- 关键提炼结果摘要
- 当前 validator 状态

### 19.3 不应只隐藏在后台

特别是：

- 新伏笔提取
- 伏笔回收判定
- 大状态变更

这些都不应完全静默。

---

## 20. 与 Intent Catalog 的关系

维护 hooks 不是替代维护族 intent。

### 20.1 hook 与 intent 的关系

- hook：自动触发
- intent：显式动作

### 20.2 维护族 intent 的意义

当用户想显式要求：

- 重新总结
- 强制刷新 state snapshot
- 手工触发伏笔扫描

仍应有对应 intent。

### 20.3 默认策略

优先自动触发；必要时可显式重跑。

---

## 21. 与对象模型的关系

maintenance 主要作用于连续性对象，而不是主结构对象本身。

### 21.1 主要产出对象

至少包括：

- chapter_summary
- state_snapshot
- foreshadowing
- timeline_event

### 21.2 间接影响

虽然 maintenance 不直接改 worldbuilding / chapter / scene 主结构，但它可能通过 correction 影响这些对象的后续使用。

---

## 22. 持久化与事件要求

至少要持久化：

- trigger records
- maintenance artifacts
- maintenance validator results
- adoption decisions
- supersede / invalidate links

### 22.1 最小事件集合

至少包括：

- maintenance_triggered
- maintenance_artifact_emitted
- maintenance_validated
- maintenance_adopted
- maintenance_discarded
- maintenance_invalidated
- maintenance_superseded

---

## 23. 契约测试要求

### 23.1 trigger tests

验证：

- draft / revise 完成后正确触发 hook
- 非创作动作默认不触发

### 23.2 artifact tests

验证：

- 每类 maintenance artifact 字段完整
- source traceability 存在

### 23.3 validator tests

验证：

- continuity conflict 能被检出
- ambiguous extraction 能进入 review 路径

### 23.4 adoption tests

验证：

- maintenance artifact 默认先进入 pending
- accepted 后进入权威 continuity 层

### 23.5 long-run integration tests

验证：

- checkpoint hook 能正确聚合
- scene provisional -> chapter-level continuity 的提升路径成立

---

## 24. 本文冻结的硬骨

本文正式冻结以下 maintenance hook 硬骨：

1. maintenance hook 是正文链路的正式后处理层
2. 默认维护 hook 至少包括：章节摘要、状态更新、伏笔扫描、伏笔回收、时间线记录
3. maintenance 结果默认先进入 artifact / pending adoption 层
4. maintenance validator 是独立校验层
5. scene 级维护结果通常先作为 provisional continuity，再在章级聚合
6. maintenance 失败、漂移和冲突必须显式处理，不能静默覆盖权威层
7. hook 不替代显式维护 intent；二者并存

---

## 25. 本文暂不冻结的内容

以下只定边界，不定最终实现：

1. ~~各 maintenance artifact 的最终 schema~~ ✅ 最小公共字段集合（`hook_name` / `revision_base` / `proposed_change` / `requires_adoption` / `adoption_status` / `risk_class` / `auto_adoption_hint`）由本文和 `../contracts/VS-04-adoption-boundary-contract-pack.md` 共同约束；UI 展示使用 `candidate_set` + `available_actions`，不恢复旧 `adoption_card` payload 作为动作来源；各 hook 私有字段仍通过 `proposed_change.payload` 扩展。
2. scene -> chapter 聚合的具体算法
3. ambiguity threshold 的默认值
4. 哪些低风险维护结果可自动 adoption 的最终策略（ADR-0007 已留 `auto_adoption_hint` 字段位置；策略由 W9 工单与 `32-human-approval-policy.md` §13.1 联合冻结）

---

## 26. 下一步

maintenance hooks 之后，最自然的是：

1. `26-context-assembly-policy.md`

因为对象、连续性、风格、intent、maintenance 都有了，下一步就该把 Router / Executor / LongRunner / Reader 各自到底取什么上下文正式定下来。

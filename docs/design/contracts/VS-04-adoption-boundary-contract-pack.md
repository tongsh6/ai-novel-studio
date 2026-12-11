# VS-04 Adoption Boundary Contract Pack

> 状态：draft for ADR-0010 and ADR-0016 acceptance（2026-05-07）
>
> 角色：为 `tasks/slices/v3/VS-04-candidate-selection-adoption-boundary.md` 关闭实现前文档 blocker。本文是 VS-04 的 contract pack，不是 implementation plan，不授权代码实现。

---

## 现行采纳、重传与替代

2026-12-09 前向设计，达成度见对应任务。主 Agent 交付带来源的暂定候选，工作台只提交该候选真实可用的动作。应用在采纳持久化边界核作品、目标、来源、动作、必要的源版本和实际编辑内容，作品变更与回执共同提交。相同动作与内容重传只产生原结果，同一动作被换成另一份内容需明确拒绝。已有正式设定被修订时，新提案应绑定旧对象及基线，作者明确确认后才按版本关系替代。旧原文可回查，阅读、档案和模型查询须消费相同的当前事实。实现时先查现有 Interaction 裁决、MemoryItem 版本字段与事务能力，再决定最小增量。[B46](../../../tasks/slices/B46-persistent-adoption-inbox.md) · [Q1C](../../../tasks/slices/Q1C-adopted-content-revision.md#替代一条正式设定)

**2026-12-09 B93 结构位置采纳补充**：真实 slot 与实际内容对象分别有稳定身份，候选中的拟建两类身份不授正式事实资格。reserve、attach/detach、move/swap、空位移除及组合设计/正文写入复用唯一现有作者裁决事务；目标位置已占用、已移除、错作品/层级、实际依赖未成立或必要基线改变均不得误写或自动重绑。只改变派生编号不等于内容改变；真实范围与当前预览仍须符合作者裁决。已正式建立的独立空位置可由各正文候选任意顺序填充，不强制先采纳其他正文；若尚有实际结构依赖则诚实反馈，不自动采纳或补造前置。保留真实候选、原作者决定及历史 before/after；脱挂不等于删除作者内容。具体结构语义只归 [VS-00J 最新位置契约](VS-00J-volume-structure-and-blueprint-contract-pack.md)，B93 核实施，不新增裁决账、平行写口或通用调度器。

**B93 前后端责任收敛补充**：正文正式持久化由 ProseRepository 在 AdoptionRepository 唯一作者裁决事务内组合实际正文计划、结构、稿件版本和派生效果，候选身份/共用结构前置/作者裁决回执仍归原裁决 owner，不另建写事务。前端 `schemas.ts` 的 AuthorDecisionCommandSchema 对真实候选动作（普通采纳/舍弃与携带作者编辑的采纳）和实际目录动作作分支类型校验，socket 统一编码和解析真实结果，业务组件不拼协议、不虚构来源字段。后端继续负责实际裁决资格与写入，前端类型校验不替代服务端验证。

**B93 正文候选统一执行契约（2026-12-09）**：create、append、replace_scope、replace_segments 是同一正文候选对象的不同合法操作，使用唯一现役 `prose-candidate/v3`。领域 ProseCandidate 组合 ProseCreation 的结构/场目标计划及修订所需正文版本与实际 read_chapter 来源；ProseTool 按既有工具契约准备候选，绑定实际所用文学材料（material_basis，可明确为空）与相关位置依据，不能把模型提交的来源或历史候选当作已供应事实。原作者裁决使用同一当前候选准入及实际持久事务；旧版本/无版本原件仍可读、可舍弃，不授 accept/edit_then_accept，不为旧候选猜造身份、补写来源或自动迁移执行。正式正文、原作者裁决和历史回执不改写。当前版本名称只表达执行契约，不改变四种产品功能；局部正文精确替换、完整覆盖与尾部追加的源区间规则继续沿原 ProseRevision，结构与文学版本分别见 [VS-00J](VS-00J-volume-structure-and-blueprint-contract-pack.md) 与 [VS-00C](VS-00C-creative-context-assembly-contract-pack.md)。完成度及真实事务/原生验收见 B93，源码门禁不代签。

**2026-12-11 VS-00G 人物/设定候选的材料依据（前向设计）**：按 [VS-00C 创作材料来源收敛](VS-00C-creative-context-assembly-contract-pack.md)，人物与设定提案复用现实际文学材料选择与版本核验，author_source 原文证据、revision/replacement 写目标基线各自保持职责。材料依据由应用产生，候选及原作者裁决记录保存真实依据、实际编辑和正式对象 effect，既有采纳事务中复核必要源版本；无旧依据的自由创作或作者主动设定仍可正常裁决，不要求正文先行。若作者编辑内容，不把原始生成依据误称为编辑后文字的逐字证明，真实作者编辑与原提案的关系保留。舍弃不写正式事实，来源失效不得静默换绑、降级为无依据提案后自动采纳。先沿现有历史记录做来源展示与回查，不新增写事务、来源实体、历史迁移或补造证据；已成立的作品事实不因其历史来源变化自动撤销。此段待实施验证，不改变历史采纳结果。

**B93 确定性作者结构纠错**：现作者动作事务同时承接已明确确认的直接结构操作。此操作不伪造 candidate、source_turn_ref 或 artifact_ref；采用真实目录动作及绑定版本，在同一裁决事务内提交结构效果和 Interaction 中直接作者裁决事实。原候选裁决与直接动作分别保留真实来源，模型请求按既有 author_decisions 供给真实会话裁决，直接动作以实际 interaction 决策 ref 去重，候选仍以原 artifact_ref 绑定。直接动作重复回执指向原记录，不额外生成采纳历史。具体空章资格与保全边界见 VS-00J，未运行数据库验证不代签。

### 作者直接管理作品资产（2026-12-11）

作者在档案核对概览、目录、人物、设定、待采纳信息时，可能有明确的直接修正（如亲自修正一句正文），也可能需要 AI 协作。2026-12-11 作者澄清 AU-12 和 B93 均正确，应结合分析，而非全面开放档案编辑或取消 correction。以下为分责原则；逐对象、操作与合法字段的详细设计和验收归 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md)，不得把候选分类示例当作已授权写口。

- **按操作而非对象分责**：查看/引用不写，派生结果、历史证据、内部身份及状态不作自由编辑。已明确目标、源版本、作者实际新值或确定性业务操作且合法效果可核定时，由应用直接执行；需要 AI 解释作者的模糊目标、生成文字、推理、协商/协调文学内容时，从档案准备原有 correction/创作意图回到对话。作者直接修改不要求系统推断他未授权的其他改动。风险与是否需模型判断是不同维度：高影响但已明确且合法的操作按实际业务要求披露影响并确认，不因规模/风险强制模型介入；效果未定义、依赖不明的操作不直接开放。不能自动把作者已给出的具体文字当 prompt 再生成。
- **正式资产与候选分责**：经业务契约核定的作者显式保存是直接作者裁决，不伪造模型候选、对话、前台创作 Provider 调用或采纳动作，保存不依赖模型理解、生成或批准；提交后已有必要派生维护不因此禁止。待采纳产物仍以真实候选身份裁决，仅当存在合法业务编辑与实际消费边界才提供编辑后采纳，变化影响真实目标、操作范围或来源资格时按该业务规则重新核定，不能任意 patch 机器身份/计划/派生值。需要模型重新构思候选时仍回对话产生独立候选，不等于编辑后采纳。模型仅能提出候选，作者直接写口不进入 Agent 工具目录。
- **共同权威边界**：优先复用 B93 已有直接作者动作、AdoptionRepository 的裁决事务及 Interaction 真实回执、各业务对象已有领域操作/Repository；候选原件、作者实际编辑、目标版本、正式变更及实际来源可追溯。作者输入字节不经模型重写。正文局部修改复用既有正文版本、区间应用与实际场归属能力；未修改部分和无关资产不变。同一业务不变量由同一权威 owner 保证，不为档案和 Agent 各写一套规则或另建编辑数据模型。
- **状态与后继消费**：明确保存前的本地输入不产生权威写入。以真实 work_id、对象身份和读取基线核定合法动作；实际已变更的目标不得被过期编辑或旧候选静默覆盖。提交后沿既有作品通知/Query、正式阅读/导出与按需模型读取消费当前事实；已有摘要及依赖材料的失效/维护按真实依赖沿原 owner 处理。继承 08 §5 的设计/实现/进度三态与 VS-00J 的结构组织边界，设计与实现可存在偏差，改某对象不自动重写其他正文/设定或捏造进度，文学对账与协调交作者裁决。不把编辑制造为新 AgentRun。查看、取消、失败不产生正式变更。
- **范围纪律**：不因作者主权而把所有字段、结构化候选或业务对象一律开放编辑。AU-12 的核对、同源、只读浏览与 correction 入口、B93 的合法结构操作和空章保全边界保留；B101 按实际消费者核准新增直接操作。非空正文撤回/清空、结构脱挂、永久删除等各自含义与保全边界仍待核定，不能推定物理删除授权。此条不恢复已退役候选修订实现，不改变已确认的事实及历史证据，不声称各对象已实现直接编辑。

### 待采纳正文的定向修订（2026-12-11）

P1 的第四、第五章真实作者反馈反复触发待采纳拟建章场被正确拒绝、随后完整 create 新备选。原 [VS-00M U2-C](VS-00M-model-interaction-request-response-contract-pack.md) 的定向修改、原稿保全及范围外字节不变义务仍有效；当前统一主 Agent/ProseCandidate(v3) 下有实际差额。真实证据、执行归属和首例见 [P1 第五章检查点](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#第五章事实核查与重复候选修订差额2026-12-11)。以下为待详细核定的前向方向，不恢复旧接口、不表示已实现。

- **业务区分**：全新备选继续合法 create；对确切待采纳正文的定向修改是从已有候选派生另一份待裁决内容，不是修改正式章，不是修改/自动采纳原候选，也不是 B101 作者亲自编辑后采纳。原候选为独立历史事实；修订后新候选保留原本合法的章场/写入效果及来源关系，目标改变另核实际新授权/结构计划。未采纳拟建身份仍不具正式对象资格。
- **来源、版本、范围**：复用 AdoptionRepository 的唯一真实 candidate_record/inbox、SessionHistory.proposal_receipts 与实际已供应内容的证据；按原 U2-C 义务取得当前同作品、同目标、当前 TENTATIVE 的候选原文及真实选段/覆盖，绑定 artifact identity 与内容 hash，不拿旧正文/摘要/同文不同对象/拟建章 ID 代替。查现役历史读口和候选详情能否真实供应该内容及操作资格，再决定最小工具输入/读形状，不把待采纳内容混入 canon read_chapter。局部只提交替换项，应用沿 ProseRevision 的真实区间/字节组合能力保存范围外字节，不伪造正式 Draft 或章节以复用算法；整份修订需明确整体授权和实际完整来源。原已使用材料及新实际依据按各自来源资格核定，不自动清除失效依赖，不将原作者 verbatim 标识误授给模型改写内容。
- **派生候选与裁决**：优先组合现 ProseCandidate 的既有正式执行计划与真实修订内容；沿同一 exec_propose/Interaction/AdoptionCards 交付独立候选及真实关联，原候选不覆盖、可分别核对/裁决，原稿舍弃不等同撤销已交付的独立修订稿。正式采纳仍由现 AdoptionRepository/ProseRepository 同一事务按实际材料、目标、位置和正式基线复核。若两份候选竞争同一实际创建/替换效果，分别采纳不得产生第二章或覆盖后来已改内容；须实际验证现结构/正文前置是否已保证这一点，不预建候选家族账、第二状态机或独立写口。原候选已采纳后新的修改应按正式正文操作语义核定，不能把原待采纳身份借作正式读写。
- **独立证明与边界**：先定当前第五章普通首稿的局部范围/不变内容/来源/合法效果，真实工具与候选原件核对。负例包括目标非当前待采纳、错作品/旧版本/未供应选段、越界重写、两份竞写正式位置、擅自采纳；全新备选仍可独立创建。其余现役正文形状保留原义务，按实际消费者核定。优先无库直测与明确授权的同一原生书稿验证，不因反复语义失误新增模型/规则补偿；不得以来源绑定证明文学判断正确。

**首个现役纵切落点（2026-12-11）**：现 `read_prose_candidate/v1` 读取同来源会话内实际普通单 body TENTATIVE 候选（create/append/replace_scope），原正文分页和 hash 由 ProseRevision/ProseCandidate 生成，作为独立 pending_prose 观察参与真实当前资格。现 `propose_prose/v6` 增加候选生成 mode `revise_candidate_segments`、`replace_candidate`；前者只允许实际供应的同源连续区间并机械保留其它字节，后者需本轮读全。二者都产出现有四种正式执行计划中原本的合法 mode，保留原目标及原材料依据，核新依据；记录实际 revision_of 及 read refs，不复用 author_verbatim 授权，保留原候选。普通局部删段允许空替换但整个稿不得空。真实采纳仍由原事务；本次直接机制及真实稿件纯验证通过，尚未完成原生事务验收。跨会话原材料证据定位、结构化 replace_segments 候选的定向修订尚待现有消费者核定；不得为此恢复旧系统或把首例限域签收为全部。状态与验收依据见 P1 原检查点。

**同作品跨会话候选协作（作者 2026-12-11 确认，P1 CP3）**：新会话真实续接已证实作品级 inbox 有两份第五章而模型无法发现；现 read_archive pending 目录承接发现。当前合法创作会话可按真实 artifact ref 读取同作品 TENTATIVE 普通单 body 候选，不要求生成来源会话等于当前会话。来源会话/回合/工具结果仍是原候选不可改写的来源，当前实际供应的候选页、正文 hash 与选段必须匹配其原绑定；旧候选的读取不授予原采用文学材料在新会话的已读资格。文学依据逐项携带真实 `source_session_id`，由应用绑定当次实际请求会话而非模型输入；已有单来源候选的真实依据归其生成会话，派生时补全此既有归属，保留已经记录的来源以支持连续多次跨会话派生。新依据仍仅从当前实际供应的正式材料产生。来源证据页按每项归属在同一作品的原会话读取对应 observation，不能以另一会话的同名回执、当前材料或当前候选会话替代。保留原依据版本与正式执行计划，提案及采纳仍走现有版本/位置/正式正文/结构事务核定；不清除失效依赖、不自动采纳、不复制旧会话。仍须真实 Tauri 自然作者路径验证候选发现、定向修改、证据查看、裁决和后继读取。结构化 replace_segments 候选的修订义务独立保留。

**候选身份辨识（P1 CP2/CP3 实证补齐）**：同名候选不得由模型根据 ID、目录位置或标题推断先后/父子关系。唯一 inbox 由实际来源交付 interaction 的 inserted_at 投影 `source_delivered_at`（UTC ISO 8601；不是模型开始生成时间，也不是采纳/更新时间）；按已存在 `revision_of.artifact_ref` 在同一作品全部 inbox 记录解析 `revision_source` 的可读名称及来源交付时间，来源不可回查时仍保留实际关系而不补造事实。独立生成的旧候选只表达独立身份与交付时间。Agent pending 目录供应真实时间及显式修订关系，不授正文/正式文学资格；作者工作台与档案共享同一投影，隐藏机器 ref。不得以最新时间自动确定作者所指对象或替代原有裁决、版本校验。

## 1. Scope

VS-04 只证明 candidate selection 到 adoption boundary 的最小闭环：

```text
ToolResult / tentative artifact
→ CandidateSet
→ TurnResult candidate card
→ AuthorActionInput choose_candidate
→ Orchestrator re-gate
→ AdoptionDecision
→ adopted state or confirmation / rejection
→ ProjectionHint
→ DecisionTrace / StateTrace
```

VS-04 不冻结完整 UI view model，不定义数据库 schema，不实现真实 production write，不定义最终 projection read model。

---

## 2. CandidateSet 最小 Schema 草案

CandidateSet 是给作者选择的候选集合。它不是 adopted state。

| Field | Type | Required | VS-04 rule |
|---|---|---:|---|
| `candidate_set_id` | string | yes | 稳定 id |
| `turn_id` | string | yes | 来源 turn |
| `source_refs` | array | yes | ToolResult / MicroPlan / tentative artifact / memory refs |
| `candidate_type` | enum | yes | `direction` / `setting` / `outline` / `draft_fragment` / `revision_option` |
| `candidates` | array | yes | 至少 1 项 |
| `stability` | enum | yes | VS-04 默认为 `tentative` |
| `selection_policy_ref` | string | yes | 选择规则或互斥关系 |
| `adoption_policy_ref` | string | yes | 是否需要 confirmation / gate |
| `trace_ref` | string | yes | DecisionTrace 或 ToolTrace 引用 |

Candidate item subset:

| Field | Required | Rule |
|---|---:|---|
| `candidate_id` | yes | set 内稳定 id |
| `summary` | yes | 作者可理解摘要 |
| `content_ref` | yes | 内容引用，不要求内嵌全文 |
| `origin_ref` | yes | 来源工具、Planner 或作者输入 |
| `risk_hint` | yes | `low` / `medium` / `high` |
| `adoption_target_ref` | no | 若可采纳，指向候选写入目标 |

规则：

1. CandidateSet 可以进入 UI card，但不代表 durable selection 一定 open。
2. Candidate item 默认是 tentative。
3. Candidate item 不能被 UI 直接写成 project canon。

---

## 3. AuthorActionInput choose_candidate Subset

VS-04 只冻结 candidate selection 所需的 AuthorActionInput subset。

| Field | Required | Rule |
|---|---:|---|
| `input_id` | yes | 稳定 id |
| `source_turn_ref` | yes | 产生 candidate action 的 TurnResult |
| `action_id` | yes | 必须来自 AvailableAction |
| `action_type` | yes | VS-04 使用 `choose_candidate` |
| `candidate_set_ref` | yes | 被选择的 CandidateSet |
| `candidate_ref` | yes | 被选择的 candidate |
| `behavior_ref` | no | 若存在 durable selection，必须引用 |
| `payload` | yes | 可包含作者备注或 adoption intent |
| `idempotency_key` | yes | 防重复选择 |

规则：

1. `choose_candidate` 表达 selection intent，不表达 adoption success。
2. stale / invented `action_id` 必须被拒绝或恢复。
3. selection 后必须回到 Orchestrator gate。

---

## 4. AdoptionBoundary 最小 Policy

AdoptionBoundary 决定 candidate / ToolResult / tentative artifact 是否能成为 adopted state。

Required gate facts:

| Fact | Rule |
|---|---|
| target clarity | 必须明确写入对象和范围 |
| source provenance | 必须能追到 candidate / ToolResult / author action |
| authority | 必须通过权限检查 |
| confirmation | 高风险、production write 或覆盖动作必须满足 confirmation policy |
| freshness | source turn / action / state snapshot 不能 stale |
| conflict check | 目标状态不能和当前 canon 冲突，除非走 revision |
| trace readiness | production write 前必须准备 StateTrace / DecisionTrace material |

AdoptionDecision subset:

| Field | Required | Rule |
|---|---:|---|
| `adoption_decision_id` | yes | 稳定 id |
| `turn_id` | yes | 当前 turn |
| `source_action_ref` | yes | AuthorActionInput 或 system action |
| `candidate_ref` | yes | 被评估 candidate |
| `target_ref` | yes | 写入目标 |
| `decision_type` | yes | `adopt_tentative` / `require_confirmation` / `reject` / `downgrade_to_dialogue` / `fail_with_recovery` |
| `adopted_state_ref` | no | 只有实际采纳后存在 |
| `state_trace_ref` | no | production write 或 adopted state 必须存在 |
| `reason_codes` | yes | machine-readable reasons |
| `projection_hints` | yes | 仅在 adopted state 后可要求刷新 |
| `decision_trace_ref` | yes | DecisionTrace 引用 |

规则：

1. `candidate_selected` 不等于 `candidate_adopted`。
2. `ToolResult.state_delta` 不等于 adopted state。
3. production write 必须有 StateTrace。
4. confirmation satisfied 后仍要重新 gate。
5. adoption failure 必须产生 TurnResult，不允许静默丢弃。

### AC01 采纳授权生命周期（2026-11-28 作者确认）

普通保存与编辑保存使用同一采纳 gate；编辑后的完整实际内容先形成候选材料再判断，不能绕过同名/别名、元泄漏、契约/基线/冲突。明确披露的实际 scope/effect 不仅因重复点击获得授权；已知必要裁决必须说明所有当前实际风险。确认打开时持久化当前候选的真实待采纳快照（含本次作者编辑的完整值）与独立 Behavior 身份，原生成记录保留；该快照不是 canon。确认只消费真实当前开放行为及其 offered action，重 gate 对同一份材料与已披露风险核对；风险或依据变化不扩大授权。取消保留该待采纳材料，由取消结果重新开放现有 accept/edit/discard 的新来源与幂等身份（同一 artifact，非新候选实体），旧卡片不再授予动作。新作者请求与旧请求重传不同。必要确认的决定、真实效果、正式结果/trace/receipt 在现 AuthorActionCommit 短事务提交，复用已有唯一 behavior 消费约束；不创建模型 run 或多窗口协调机制。已闭行为的历史回执不复活 active。确认或取消未提交时，不宣称成功；保留已核实的作者编辑内容。旧草稿的历史内容、来源与真实作者数据不得覆盖或删除。非采纳确认仍由原受理机制负责。实际产品场景验收以单窗口真实入口为准。

**AC01 / Q1c 一次充分授权**：仅对已存在的 memory-backed 修订（world_setting / world_rule_seed / style_rule_seed / constraint_seed），作者在现保存入口看到真实被替代设定、当前候选及旧版保留效果后明确保存，已完成该替代授权，无需因替代动作本身再确认。服务端从持久 resolved entry 核对 revision_of、supersedes_ref、artifact 类型和实际 memory/mutation 来源；目标须仍是同作品有效记忆（CONFIRMED/STABILIZED），过期或错绑走现失败裁决、零写入，不把二次确认当作纠错授权。现短事务中旧记忆退为 SUPERSEDED、新记忆生效，与结果/回执/trace 一起提交；保留同名、元泄漏、高风险等独立实际裁决。无真实源绑定的旧覆盖不自动降级为一次授权；不新增记忆版本机制或新动作类型。

**Q1C 现役前向实施（2026-12-10）**：首例限同作品全书无时间窗 WORLD_RULE 的完整内容替代。沿当前 `propose_world_setting` / 作者原文登记的同一目标准备和 `world_setting` 候选，显式 `replacement` 引用本次真实 `read_archive/rules` 已完整供给的 observation_ref + memory source_ref；普通新增没有该参数，目标不明不得猜造。应用从实际材料绑定取得当前材料版本、真实旧条目及原内容，不接受模型自报旧值/版本；候选展示旧内容、新内容和替代效果，沿原 accept/edit_then_accept/discard，一次明确采纳即足够。现作者 immediate 事务再次核对同作品仍有效的同一目标版本，退旧立新、双向替代及裁决 effect 原子提交，保留原条目与历史采纳事实；只改内容，原作用域、名称、标签及其它记忆策略不被替换操作隐式改变。已有材料资格检查和档案有效状态过滤继续生效，旧观察不冒充当前事实。当前仅实现已确认的全书世界规则替代，不恢复旧 `revision_option`/Behavior 确认或历史候选转换，不纳入其它对象及时间有效期管理。

**B47 现役人物修订（2026-12-10，作者确认实施）**：人物主档案稳定身份不变。`propose_character` 和 `register_author_content` 的人物入口无 revision 表示明确新建；修订必须提供 `revision` 的实际 `read_archive/characters` 完整供给 observation_ref/source_ref，复用 CreativeMaterialBasis；应用绑定真实目标和材料版本、旧字段值并形成明确 create/revise 候选，不能按名字隐式更新或在目标失效后转新建。修订仅携带作者要求的 name/role/narrative_role/summary/aliases 字段，缺省不变、明确空值才清除可空字段；真实当前值和新值完整披露，一次采纳授权。现 summary 编辑仅在修订明确包含 summary 时可用，不扩展修改范围；原文选择沿 Q3C 保真。实际人物材料含叙事角色，版本摘要覆盖五个可修改字段及身份，沿现唯一裁决事务核定基线，旧基线失败零写入，当前人物更新与实际裁决同一事务提交，不新增版本表、字段级自动 merge、全局冲突中心或旧协议兼容。不同候选仍可独立保留及舍弃；B48 的实际同名语义/无变化场景独立验收，不为猜测恢复旧机制。

### 4.1 BIZ-06 已有候选操作补充（2026-10-18）

对话中明确修改/放弃的请求按 ADR-0027 D5 绑定实际 pending_artifact_ref。
修改经既有工具生成新的 tentative，原稿保留；放弃只关闭目标候选，不写作品事实。
新稿记录 revision_of 和独立的 registration_source_ref，Provider 内容来源不变。
同来源还有待采纳或已采纳版本时不能重新登记；全部放弃后可创建新身份的候选。

`edit_then_accept` / `modify_draft` 的保存分支要求作者编辑的完整 `edited_content`；
只有修改要求而无完整正文时拒绝，不允许把修改要求附加到原文冒充修订结果。
保存、编辑、放弃在执行前读取当前持久待办；目标已处置或会话已失活时拒绝旧动作。
前端保存失败保留编辑全文与弹窗，只有真实 accepted 回执才关闭。页面验收见
`q1b-candidate-lifecycle` 和 `q1b-candidate-stale-modal`。

---

## 5. ProjectionHint 最小 Schema 草案

ProjectionHint 告诉 UI 哪些 read model 或视图应该刷新。它不是写入授权。

| Field | Type | Required | VS-04 rule |
|---|---|---:|---|
| `projection_hint_id` | string | yes | 稳定 id |
| `turn_id` | string | yes | 当前 turn |
| `projection_ref` | string | yes | 需要刷新的 projection |
| `reason` | enum | yes | `adopted_state_changed` / `candidate_superseded` / `artifact_updated` |
| `source_state_trace_ref` | string | yes | 必须指向 adopted state trace |
| `source_decision_ref` | string | yes | AdoptionDecision 或 OrchestratorDecision |
| `priority` | enum | yes | `high` / `normal` / `low` |
| `stale_strategy` | enum | yes | `refresh` / `show_stale_notice` / `retry_later` |
| `trace_ref` | string | yes | DecisionTrace 引用 |

规则：

1. ProjectionHint 只能来自 adopted / closed state fact，不能来自 candidate selection intent。
2. UI 可以刷新 projection，但不能根据 hint 写状态。
3. Projection refresh failure 不能回滚 production state。

---

## 6. TurnResult Truthfulness Rules

| Situation | TurnResult may say | TurnResult must not say |
|---|---|---|
| candidate presented | 有若干 tentative 候选 | 已写入项目 |
| candidate selected | 已收到选择，正在审查是否可采纳 | 已采纳 |
| confirmation required | 采纳前需要确认对象和影响 | 确认已满足 |
| adoption rejected | 当前不能采纳，并说明原因或替代路径 | 部分写入已完成 |
| adopted | 已采纳并可刷新相关投影 | 未经 trace 的生产事实 |
| projection hinted | 相关视图应刷新 | UI 已经完成写入 |

---

## 7. Proof 草案

| Proof | Expected assertion |
|---|---|
| candidate not canon | CandidateSet created 后 project canon 不变 |
| selection not adoption | choose_candidate 只产生 adoption evaluation |
| stale selection rejected | stale / invented action 不写 state |
| confirmation before production | 高风险或 production adoption 进入 confirmation |
| ToolResult not adoption | ToolResult.state_delta 不直接写 adopted state |
| adopted state traced | adopted state 必须有 StateTrace / DecisionTrace |
| projection hint not write | ProjectionHint 只触发刷新，不授权 UI 写入 |
| TurnResult truthfulness | 文案区分 presented / selected / adopted |

---

## 8. ADR-0010 and ADR-0016 Acceptance Review

ADR-0010 can enter Accepted because this pack provides the VS-04 adoption boundary, adoption decision and state trace requirements.

ADR-0016 can enter Accepted because this pack provides the minimal ProjectionHint schema and UI write boundary.

Acceptance does not authorize code. It only means VS-04 has stable design inputs for a later implementation plan after user approval.

---


## 章级分段计划采纳（ADR-0029）

`prose_formatting_plan` 使用 `adoption_effect.mode=format_paragraphs`，绑定 chapter_ref、完整
covered/expected_base_versions、source_hash、模型 line_break_changes 及 preview_hash。
事务重读当前 canon、核验全部覆盖版本/源hash、重新应用计划并核对预览hash，再同章替代旧稿；
任一步失败零写入。说明不进入正文/MemoryItem，旧稿保持历史，摘要从新完整章读取。
模型字段与机器预览分别保留来源；具体语义见 [ADR-0029](../adr/ADR-0029-prose-formatting-plan-v3.md)。

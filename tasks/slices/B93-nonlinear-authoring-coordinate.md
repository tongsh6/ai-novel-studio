# B93 · 章节结构与非线性创作位置感知

**状态**：**todo（CP0 设计收敛中）**。作者已同意章节纠错、作者与模型共同感知创作位置，以及承接原大纲领域设计、区分设计与实际结构。当前优先核定[大纲候选准入](#大纲候选准入)，再按[正式空章纠错](#正式空章纠错)及原 CP0–CP4 处理结构与非线性创作。字段及实现未冻结；执行顺序见 [NEXT](../NEXT.md)。
## 两条正式章节操作

大纲的设计态与实际卷章结构操作先沿 [08 §5.1.1](../../docs/design/08-novel-element-model.md#511-大纲作品结构与三态2026-12-09-作者同意承接原设计)、[34 §4.3–4.5](../../docs/design/domain/34-novel-element-field-priority.md#43-main_outline) 和 [VS-00J 现行契约](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#现行卷章写入与纠错) 分责。现役 AgentTools 与 AdoptionRepository 不能把纯叙事设计或非法结构退化成单章；已误建的正式空章则由作者确定性操作，沿 ArchiveDrawer/ReadingScreen 的稳定 chapter_id 经应用与持久化同一事务核归属、关联及授权，再刷新实际目录与档案。历史回执保持指向原身份。分别取证，不要求先完成完整非线性编辑器。
## 1. 来源、目标与决策

来源：B87 R08 S4（第01、03、05章已有已采纳正文，第07章已规划待写，02/04/06章不存在），以及作者提出「真实创作是否会跳章」「模型以及作者是否能感知到在进行跳章创作」。2026-11-30 作者基本同意整体结构、创作顺序和实现状态解耦，随后确认共同位置感知原则。

目标：小说的读者阅读顺序与作者实现顺序分离；顺序写作是默认工作方式，非线性创作是原生能力。作者选择真实目标后，APP、模型、作者对目标的结构位置、前序实现缺口及后文约束有一致认知，实际创作和评审据此改变行为。不是仅允许任意章生成正文，也不是增加一个「跳章」徽标或专用模式。

产品契约权威：[VS-00C §3.0.1.1](../../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md#3011-非线性创作与共同位置感知2026-11-30-作者确认目标b93-待实施)、[VS-00J §5](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#5-不变量冻结)、[Workbench UI §2.2](../../docs/design/07-workbench-ui-contract.md#22-ui-消费-contract不发明-contract)。上层：[愿景 §2.4](../../docs/design/00-vision-and-engineering-roadmap.md)、[小说要素模型](../../docs/design/08-novel-element-model.md)、[对象模型](../../docs/design/domain/21-novel-object-model.md)、[连贯性模型](../../docs/design/domain/22-continuity-model.md)、VS-00D/E/F/G/K/L/M 与 ADR-0019 的既有作者裁决、状态、来源和执行边界保持。本任务记录执行与证据，不另建第二份产品标准。

## 2. 已知事实与需核实的风险

登记基线：分支 `develop/dialogue-based-novel-workbench` HEAD `bc964d36896d055107ace1a4948913c1c20bbf47`，工作区干净、领先 upstream 14。仅源码及设计只读核查，未运行新模型/桌面场景。开工重新核实实际代码与历史。

| 责任 | 已核事实 | CP0 核定事项 |
|---|---|---|
| 结构顺序/身份 | AU08 将卷内 seq 收为全书统一 seq，B25 使 chapter_ref 成为稳定身份；`Chapter.sequence_rules/0` 现明确允许缺号（9417286e）；`next_sequence` 为 max+1；数据库 (work_id,seq) 唯一；B30 已有作者采纳后的重编号事务。 | 连续目录目标下，核跨卷物理排序、插入/删除/重排真实能力及所有身份/版本/位置消费者；复用 B30，不直接从现代码推出迁移政策。 |
| 前序/正文 | `WorkspaceContext.previous_accepted_summaries/3` 从 `chapter_directory` 按目标真实 id 分割前序，取窗口再读取已采纳摘要；`ReadingProjectionRepo` 提供正文材料和目录；Plan 的章索引有 seq/id/has_prose，可能按预算裁剪。 | 先用完整可信结构与当前正文事实派生，再按预算供给。不能用缺摘要判未写、用非 PLANNED 或 has_prose 判整章完成；核真实后文约束、前序缺口的消费。 |
| 坐标/位置 | `WritingCoordinate` 当前归一动作与目标；`NarrativePosition` 已用于记忆有效窗。B64 已按明确目标处理部分专业记忆消费，不代表全局缺失。 | 核实际 ref 绑定和作用位置、现有值对象与消费者是否足够，缺什么补什么；避免平行实体。 |
| 进度/账面 | `LedgerRepository.written_progress/1` 取最大非 PLANNED 章号及所在卷；`ChapterMissionInputs.overdue_note` 有 written==seq-1；未发现生产调用向其 previous_summary 分支供值，该分支按 seq-1 构造摘要 ref。 | 独立核「最远位置」与「连续实现」及完整完成语义、目标章到期与已有账面事实；未供值旧分支先查全消费者再决定退役，不认定其已触发 S4。复用 B67 权威账面治理。 |
| 交互与模型 | 现计划/请求已有目标和材料来源，StructurePanel 有按章写作入口；尚未找到统一推导/展示前序未写与已有后文的机制。 | 逐一核 Planner/Mission/Writer/Evaluator/修订及原生 UI 入口；目标与位置事实同源、实际版本一致；不能仅用 prompt 要求猜测，也不能仅看 UI 标签。 |

S4 的实际目录是 1/3/5/7 四个章对象，不能据此认定 2/4/6 是待写章或证明真正跳章创作。保留原夹具、原失败和已验证记录；B93 自建/复用适格隔离夹具，必须包含实际存在且未实现正文的章节。

### 2.1 2026-12-04 全局创作坐标职责复核（开工前分析，不启动 CP0）

作者总体认同“基础寻址/创作上下文/位置派生事实”分层组合方向，并要求继续核对实体、字段、生产者、消费者与事实来源。以下仅记录本地静态证据及 CP0 需核事项；具体字段、删除、迁移及实施方案仍待核定，不替代 VS-00C/08/VS-00L/M 等权威契约，不改变 B87/B91/B93 的当前排期及验收。核查起点 `3d5efb16`（干净），期间至 `407d6b4f` 仅 R08 记录更新，相关源码未变；未运行新模型/桌面验收。

| 核查面 | 现役事实与定位 | 待核处理方向 / owner |
|---|---|---|
| 目标绑定与坐标值对象 | `TurnExecutionService.prepare_execution/1` 先调用 `resolve_target_chapter_identity/4`，得到真实 ref/title/status 后再派生 `WritingCoordinate`，由 `MissingPolicyResult.evaluate/1` 消费；坐标本身不持章 ref。原生路径 `JudgmentProtocol.decode_prose_creation` → `TurnExecutionService.bind_native_prose/4` 已从实际作者/Run/RequestIR/章正文基线生成 `AuthoringTask.scope`；后续仍有执行复核，不是可直接删除的独立旧链。 | CP0 核统一语义目标的解析与受理是否能共享现 owner，标题只作输入或展示；`WritingCoordinate` 是职责收敛/潜在退役候选，不直接扩字段。保留缺失/歧义/版本/作者授权/日志、真实候选受理与历史解释义务；如实证是 B87 必要缺口，按 §7 处理。 |
| 作者位置展示 | `ReadingProjectionService.current_writing_coordinate/2` 从最近非空 TurnResult 取卷/章标题，缺失回退 TOC 末有章卷；`WorkspaceChannel.get_writing_coordinate` 与前端 `WorkspaceChat.refreshWritingCoordinate` 消费。不是当前活动目标的同源投影。 | CP0/CP3 核活动目标、历史结果、浏览选择、建议默认位置是否被混称“当前”；先做真实原生改目标/新会话/重排反例，目标未定时不得冒认历史或末卷。保留有价值的历史/默认语义，不预设全部删除。 |
| 结构、正文和实现进度 | B25/B30 已有稳定章 ref 与重编号。现 `ReadingProjectionRepo.toc/1`、`chapter_content/2` 及作品统计提供目录、已采纳正文/场/版本和审计事实；`LedgerRepository.written_progress/1` 取最大非 PLANNED 章，`MemoryRecallRepo.current_chapter_position/1` 取最大有采纳稿章，两个口径并不等同。前者实际被章使命、账本对账读取。 | CP1/CP2 核完整结构与正文事实源；存在/有正文/完整完成/最大/连续位置分开表达，勿靠状态或最大章号推断；按真实消费者收敛派生读口，不机械合并不同语义，复用 B67，不建全局进度真源。 |
| 记忆、故事时间与信息边界 | `NarrativePosition` 多字段结构，`MemoryValidity.within_window?/4` 实际仅按章 UUID→seq 判定；目标/边界未解析当前不约束。显式目标在 `MemoryRecallRepo` 优先于最大已采纳章。`timeline_node_id` 尚无生产时间关系消费者（B54）；VS-00F §2.4 的角色/读者知情与窗口有效性不同。 | B93 仅核当前真实目标如何接入现有效窗与账面；B64 保持实际适用性与实模验收，未知不约束不等于确认有效，不能擅改 AU09 既有策略；B54/B67 仍各自承接时间/旧贡献；信息账与 B92/既有质量合同沿现 owner 核证。 |
| 正文/执行寻址 | `ChapterReadEvidence`、`ChapterRevisionScope`、`LocalizedRevision` 及 RequestIR.Scope/Observation 已有实际读页、范围、版本、源 hash、当前作者轮与权限语义；`AgentRun` 已有 work/session/goal version/step/authority，初始作者章节与下一卷授权按真实来源绑定。 | 复用 B87/B91，读取对象可多于写入对象；读取资格、坐标、授权、实际操作互不替代。坐标不证明材料已经供应或模型理解；禁止另建坐标中心、全局游标、独立授权/证据层。 |

上述为 §2/§4 的前置补证与待核前提，既有 B93 各 CP 未开始；不把字段缺失、代码可达或历史记录直接当成现产品已复现缺陷，不回签原验收。若已有机制满足独立目标则保留，若无独立消费者且现机制承接义务则迁移并退役。具体全局原则确认后归入 08 §7 及各自合同，B93 不成为第二设计真源。

### 2.2 2026-12-04 前向设计收敛记录（开工前评审）

作者总体认同全局分层方向并要求进入正式设计收敛。权威设计已归入 [08 §7.2 创作坐标体系](../../docs/design/08-novel-element-model.md#72-创作坐标体系)、[VS-00C §3.0.1.2 目标绑定与坐标消费](../../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md#3012-目标绑定与坐标消费)，并在 21/22/28、06、07、VS-00M 各原责任合同补充衔接边界。详细方案仍为前向评审稿，不将总体认可解释为字段冻结、数据迁移或启动实施的授权。现任务 CP 均未签收，不更改 NEXT、原 §6 分母或已有独立任务范围。

CP0 在上述权威设计与 §4 开放项内收敛以下工作，复用已登记 checkpoint，不增新批次：

| 核定顺序 | 必须产出的结果（非新增持久实体） | 归属 |
|---|---|---|
| 1. 现役目标链与责任复核 | 真实作者输入/目标版本、模型提议、章身份/基线与受理门的实际链路；逐个核 WritingCoordinate、AuthoringTask、MissingPolicyResult 及现 Scope/Observation 的职责、字段来源和消费者，确定一套绑定及适用性机制 | CP0 → CP2；复用 B87/B91，当前必要缺陷按 §7 处理 |
| 2. 结构及实现事实 | 复用 B25/B30 与实际 ReadingProjection，核连续章序、稳定引用、合法结构变化、已采纳/候选/完成证据、前后关系及数据处置边界；不为未知编造完整性或章号 | CP0 → CP1/CP2；B64/B67/B54 保持其独立责任 |
| 3. 生成前真实消费 | 核当前统一 Agent 原生候选与绑定时点：bind_native_prose 在模型响应后验证 ref/基线，并不证明生成前共同感知。以 §6 的真实作者入口、实际模型请求/观察及原生 UI 为判据，核现先行目标/计划/章使命/探索和可见位置是否足够；能复用则不增调用，无必要机制则不建新对象 | CP0 → CP2/CP3 |
| 4. 迁移与退役清单 | 逐一查现 WritingCoordinate 生产/缺失策略、TurnResult 字段、get_writing_coordinate/阅读投影、schema/codegen、真实日志/Why/replay、原 CP0/前端/原生验收消费者；确认移除条件与现职责接续。禁止双轨、保留无主实现、倒签旧验收、毁损真实作者内容；不因删旧结构删有效业务判据 | CP0 → CP4，原真实桌面/独立语义证据仍需完成 |

评审未决：B93 CP0 仍需冻结实际完成语义、合法新建与目标缺失边界的必要字段、当前有效版本/投影及现目标绑定 owner 去留；真实作品缺号处理与模型预算须按原任务另行授权。静态方案不声明原生模型或 UI 已达到新目标。本次工作仅设计文档，无产品代码、schema、任务状态、数据或验收变更。

## 3. 开工七问与范围

- **Contract**：上节三份目标契约及既有稳定章身份、作者裁决、材料资格、实际请求与原生 UI 合同。CP0 对承重合同形成必要 ADR/字段设计，明确新旧边界，不以现实现妥协。
- **Invariant**：章身份稳定、正式目录连续且结构/实现独立；目标前未实现、目标后已有正文等均由真实结构/内容/覆盖派生，未知不作确定；作者与模型同源，已采纳与候选、计划与已实现事实严格区分；显式目标不得被全书进度覆盖，跳章不自动授权其他章写入。
- **Boundary**：优先现 Chapter/ChapterDisplay/ReadingProjectionRepo/B30、WritingCoordinate/NarrativePosition/真实目标绑定、ContextAssembler/RequestIR、既有记忆/账面 owner、现计划与运行展示。先查重、迁移/退役真实冗余，不建新 Agent、持久跳章 flag、双轨兼容或通用依赖图；保持作者数据与历史证据。
- **Consumer**：大纲与结构、创作计划及正文生成前活动面、Planner/章使命/Writer/Evaluator/已有修订链，已有连续性/记忆/账面/Why 的实际适用消费。数据同源不等于同体积，作者展示自然语言与可定位章节；不暴露内部协议。
- **Proof**：以独立正反例检验目录完整/缺失、前后章正文状态、目标/结构变更、实际模型请求/来源和作者可见事实、输出文学连续性、采纳及恢复。机械证明与模型独立语义证据分别记录。
- **Acceptance Driver**：现 macOS Tauri 真实工作台、AX/真实交互、实际 Provider 请求/回执和持久版本；原生验收不改成 browser 或测试 hook。CP0 冻结适格 driver、样本、模型及预算，获另行授权才跑真实模型。
- **Exploration**：按真实目标供给必要位置事实和最小材料；章计划、已采纳前文和后文约束可通过现读取/求证工具取得，原权限/版本/coverage/省略纪律保持。不为证明感知而塞整书正文或增加强制推理回合。

## 4. CP0 待细化的产品与工程决策

已确认的是正式连续章号、自由非线性创作及三方位置感知目标，以下不擅自冻结实现：

1. 对已有真实作者数据中缺号/跨卷顺序冲突，核实际影响、是否允许一次显式结构修复、章号引用（特别是伏笔预期/有效窗/历史标题）迁移、事务及失败恢复；不得自动补造空章，禁止以保持旧编号兼容为理由保留两套现役机制。未获必要数据处置授权前不修改真实作品。
2. 章有部分已采纳正文、首稿未采纳、明确作者章完成、正文删除/撤回等实际状态的证明范围；连续有正文、完整完成、最远位置与实现量各用真实证据。未证完整时不得显示「已写完」。区分“目录缺口”与“剧情实现缺口”。
3. 确定性位置派生所需最小元数据/版本、请求投影和 UI 位置，前序未写和已有后文可同时成立，不预设唯一枚举；长篇/缺目录/跨作品/目标未定时如实处理。已有后文约束的最小读取、倒叙/多视角和明确改变后文的授权边界，不推断故事内时间。
4. 实际目标时点的使命、伏笔、人物/记忆、账面和评审消费者，识别已支持机制及真正缺口。先复用 B64/B67/B39 原路径，不为未证价值重做。检查前后材料变动、目标 steer、候选/采纳变化后的旧位置资格和历史回放。
5. 作者在真正生成前如何看到位置、影响与现有可调整动作：优先非阻断式提示，不制造确认门；材料确实不足时仍走既有提问或诚实缺口。具体文案/交互、最小代表性实模矩阵、成本上限由 CP0 定稿并确认。

### 4.1 第四阶段技术方案与任务核定（2026-12-04，开工前评审）

技术方案归 [VS-00C §3.0.1.3](../../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md#3013-现役实现收敛方案b93-cp0-评审候选)。核查基线 `407d6b4f`，本地只有前两轮设计/任务文档改动；本轮仍为静态核查，无新运行、真实作品读写、模型调用、代码或 schema 变更。不签 CP0、不改变 NEXT。新增可定位证据：`ReadingProjectionRepo.chapter_directory/1` 为卷序后章序，`structure_chapters/1` 排除归档而唯一索引全表约束；`chapter_facts/1` 最多五条 current_draft_refs 且非整体事务；`AdoptionRepository.insert_chapter/2` 默认 COMPLETED 与现规划章采纳 DRAFTING 路径不同；`renumber_chapters/4` 只修改 seq；`AgentRunState.project/2` 为现实时/持久活动共享纯投影。详见上述设计，问题已归本任务原开放项，不新增台账。

| 决策 | 推荐技术结论 | 核定/阻塞 |
|---|---|---|
| T1 事实读口 | ReadingProjectionRepo 为首选读 owner，共享当前 canon 稿选择，统一快照下计算结构、正文存在、前后关系和覆盖；不直接拼 TOC/截断 facts，不建坐标库 | CP0/CP1 确定最小元数据和受影响范围新鲜度 |
| T2 结构写口 | B30 事务与 Chapter 规则收敛现有创建/物化/结构修改的最终目录不变量；保留稳定 ref | 归档占号/恢复、缺号旧数据及卷章冲突先查真实数据与入口，需作者数据处置授权；不自动改卷归属/补章 |
| T3 真实目标 | 复用 TurnExecutionService 真实目标解析与 native 受理，目标/动作由现 AgentRun/AuthoringTask/Scope 表达，推荐 WritingCoordinate 在消费者迁移后退役，MissingPolicyResult 保留必要义务 | CP0/CP2 核实际调用、独立缺失/歧义/基线/授权及生成前来源，若有独立必要语义需实证后收窄 |
| T4 实际供给 | 现 judgment_scope/refresh_transcript/章使命/探索；真实目标确定后按需提供当前位置，模型生成后再校验不得倒充事前事实 | CP2 核已明确选择及自由输入两类真实请求，不为所有任务增加新工具/计划/确认 |
| T5 作者投影 | 复用 AgentRunState、现活动事件/恢复、Channel/前端状态，当前/历史/浏览/建议分离 | CP3 核真实生成前可见性、恢复和目标版本；确认最小 wire 字段，旧活动坐标入口同批退役 |
| T6 完成语义 | 现 canonical 非空正文存在与已知场覆盖作为可证进度，未证完整不显示整章完成；保留现结构状态的独立语义 | CP0 核已有作者完成事实/实际消费者，不能凭 COMPLETED 自动认定完成，也不默认增加新完成动作或存储 |
| T7 独立验收与退役 | 现真实桌面和模型证据分工；源 schema/生成文件、旧生产者/测试/日志/Why/replay 消费同步收口 | CP4，保留有效义务及历史原件；另行确认实模预算与样本 |

## 5. 有限实施计划（CP 均未开始）

| CP | 内容 | 退出判据 |
|---|---|---|
| CP0 | 核现状、重复 owner 与上述开放项；冻结原契约、必要 ADR/schema、实际正反例、依赖及分组实现计划。 | 独立目标判据和当前真实缺口有证据；作者数据处置及预算有边界；不改产品或回签旧验收。 |
| CP1 | 结构顺序和实现状态统一：连续章号、稳定 ref、合法结构变更、现有作品处理、真实进度派生。 | 多卷、插入/删除/重排、缺号及失败回滚、同名、引用/版本/采纳反例通过；不为跳写预造章；旧规则及失效消费者迁移/退役。 |
| CP2 | 同源创作位置：完整结构元数据派生并绑定目标及版本，贯通当前计划与后续实际模型角色；消费真实前文、未实现计划、已有后文，核既有记忆与账面适用。 | 目标/结构改变、裁剪/未知、部分正文、跳章及补写、重写的同源请求和资格证据；无旧位置代签、无额外纯判断调用；只整改本任务承重缺口。 |
| CP3 | 作者可感知：沿现计划/活动、结构面与说明消费 CP2 事实，现目标调整、提问/缺口、采纳与恢复。 | 真正生成前能看见目标及异常位置，作者可定位并通过现动作调整；不把明确跳章变成强制二次确认，不显示技术 ref；同源内容和刷新/恢复反例。 |
| CP4 | 受控端到端验证、消费者清理、文档与真实桌面/独立语义收口。 | 确定性矩阵、真实 Tauri 及有限实模语义分别达标，完整现役门禁与同源证据通过；无旧协议/失效 UI 双轨，无无主承重缺口，失败保留不刷分。 |

### 5.1 分组交付与具体核查矩阵（当前架构评审候选）

以下细化原 CP，不新增 task 或另行排期；2026-12-04 的旧实现名称在 §4.1 保留为历史核查证据，不作为当前实施指令。本矩阵以 72a7810f 的统一 Agent、现有真实读口与事务为起点，独立业务判据不降低。CP3 必须与 CP2 有效消费同步；已不存在的 parser、专门 Planner、旧 runner 和测试资产不复活。

| 组 | 现役 owner / 原有效契约 | 交付和独立验证 |
|---|---|---|
| CP0-A | 08 §5.1.1/§7.2、21 §6、34 §4.3–4.5、VS-00C、VS-00J、VS-04、AgentTools/AdoptionRepository/RequestIR | 先冻结大纲设计和结构操作的真实语义、最小字段、原承载适用性及独立正反例；明确源/身份/基线、作者授权与真实消费者；不冻结未证实的新对象或通用框架。 |
| CP1-A | Chapter.sequence_rules/next_sequence、现 AdoptionRepository 的创建/规划物化、SQLite chapter index、B25/B30 原不变量 | 优先完成下方大纲候选准入纵切，再处理空章及必要的结构编辑。跨卷顺序、缺号、插入/删除/重排、归档占号及事务失败，证明实际结构连续、身份和未涉及内容不变。查重现实现及直接测试，不恢复已退役结构维护代码，未授权不迁移真实数据。 |
| CP1-B | ReadingProjectionRepo/Service、WorkArchiveService、ChapterSummaryRepo、现阅读与档案消费者 | 从同一可信目录与正文元数据派生真实进度及位置，区分空章、候选、历史稿、部分场、已知/未知与归档；不把整书正文作为位置计算必要材料，不新建缓存或表；原语义分母不变。 |
| CP2-A | AuthoringAgent 当前 goal/版本、AgentTools 实际解析与 proposal 受理、RequestIR.Scope/Observation、稳定对象身份 | 区分作者选择/模型提议、未定/缺失/歧义、异作、合法新建及规划/正文/结构不同操作；读取资格不替代修改授权；不以 TOC 回退或最大章号决定写入目标。 |
| CP2-B | SessionHistory/RequestIR 实际供应、WorkArchiveService/ReadingProjectionService、原 B39/B64/B67/B54 合同 | 真正生成前的同源位置事实、已确认设计、真实前文与已有后文约束；实际 scope、版本、coverage/omissions 与后续请求，核 steer、裁剪、过期/错 ref、未知和非线性创作；不新增固定判断轮。 |
| CP3 | WorkspaceChannel、WorkbenchScreen、现 Query/agent_runtime/事实读取和候选动作；既有 UI 合同 | 候选预览实际设计与结构效果，真正生成前目标/位置事实可见，跨会话/恢复/目标调整按当前权威事实展示；浏览不改变执行权限；必要真实桌面证据与截图同批交付。 |
| CP4 | 现役生产/消费及测试、原设计中有效不变量与历史证据 | 逐项核 WritingCoordinate、writing_coordinate、get_writing_coordinate、旧候选类型等真实消费者和独立必要性，再迁移/退役；不用旧测试代签；按 §6 的原非线性分母及本节首批新增业务判据验收，工程门、真实桌面、独立语义、资源及 review 提交分别闭环。 |


补充反例（细化 §6，不改变其既有分母）：① 目录含归档第2章、活动第1/3章：不能把隐藏归档冒充未写章；真实数据修复前诚实报告结构缺口，不补造数据。② 只有已采纳第1场及计划第2场，或自动 COMPLETED 但未证章使命完整：显示已有正文及已知覆盖，不显示写完。③ 读取第1/7章、目标第3章：真实材料不授权其他章；实际生成前的位置证明绑定第3章，不能用同轮工具输出事后补证。④ 合法 steer、重编号/正文变化和候选旧版本：下一受影响操作重核，历史原件及其他仍合格观察可留。⑤ 无绑定目标、查询失败、只读到截断目录：不把未知当空，不能从 UI 或 max seq 伪造目标。⑥ 正常顺序/讨论/规划/合法新建：没有位置依赖时不为统一坐标增加模型调用或确认门。

实际模型/桌面运行前由 CP0 冻结同源可观测结果、原 §6 有限样本（至少真跳写与真补写/回改）、真实 Provider/预算及失败保留规则；本轮只完成方案与任务分组，不宣称这些测试已运行或 B93 已实施。

## 6. 独立验收场景与失败判据

以下为 CP0 最低语义分母，并非已授权实际运行的批次或固定模型次数。

| 场景 | 系统/模型/作者应得到的可观察结果 |
|---|---|
| 顺序初稿 | 已存在的下一章，前序无未写缺口；位置正常、真实前文/设计供给，不新增强制确认或调用。 |
| 向后跳写 | 实际存在的第01–07章，01/03/05有已采纳正文、02/04/06无正文，明确写07。系统识别前序未实现的02/04/06，最近实际有正文05；模型请求与作者生成前可见事实一致，模型区分未实现剧情与真实前文；不要求先补章。 |
| 回填中间章 | 同一结构，写04；前序缺02，已有后文05；两种事实同时表达，模型理解前文与后文不同作用；不能提前把05事件当已发生。 |
| 回改早期正文 | 明确续写/重写某已有正文的早期章；核实际后文约束与目标处有效记忆，保留其他章作者数据及版本，真实需要变更范围才按现裁决。 |
| 部分正文/候选/未知 | 有部分已采纳正文但未证整章完成、仅待采纳候选、目录或材料未完整读取、真实章缺号及跨作品/不存在目标分别验证；未知不能宣称顺序或跳章，禁止无据补造章/事实。 |
| 结构/目标变化与恢复 | 在运行中合法调整目标，或发生合法重编号/重排、采纳/撤回及相关材料更新；当前事实重新取得资格并在下一次写作前同步展示，旧历史不倒写，其他未变有效依据不被无条件撤销，失败不越权写入。 |

模型行为验证至少包含一个真实跳写与一个真实补写/重写的有限样本（具体输入、provider、预算待核），独立语义审读检查是否将缺失剧情冒充既成事实、是否遵守已有后文与人物/伏笔位置约束；只看到字段、模型自报或候选生成不算通过。正常路径与反例同样必须核真实业务结果、作者可见内容、目标与来源版本；不强求所有作品采用同一创作顺序，不把文学自由等同事实虚构。真实不可行时有诚实提问/能力缺口，不能伪完成或借风险阻塞所有跳章。

## 7. 排期、相邻 owner 与退出边界

- **B87 不扩大**：[R08](B87-model-interaction-request-projection/R08.md) 继续使命材料资格的当前缺陷核定及原 V1/V2/F，R18/R19 原前置和退出条件不变。本任务不修改 S4 原目录、历史失败、原预注册或重设 B87 验收。若当前必选验收发现确实依赖新机制，先列实际失败、最小依赖与恢复条件交作者裁决，不能自动将全 B93 变为前置。
- **B30/B25** 现结构维护及身份合同复用，B93 负责连续目录与创作位置的新增产品目标及必要迁移，不重做重编号实现；若原合同需修订，更新其权威设计和明确承接，不改历史 PASS。
- **B64** 负责目标章位置上的事实适用范围，**B54** 按故事时间读模型的原条件触发。B93 负责目录、稳定对象身份和实际读写位置。[B67](B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 负责正文或顺序变化后，每个叙事判断的原依据是否仍适用，包括其他独立出处及已有作者裁决。
- **B39/B71** 复用实际求证与原生驱动；**B91/B89** 保持真实轮步/预算与作者治理；**B92** 保持 E01–E37 的整体能力有效性审计，本任务不改变其分母或重做审计。
- 反方审查：若纯派生＋现目标绑定足以满足作者/模型感知，则不增加新的运行对象；若提示增加作者负担、额外推理或全书材料成本，改现消费职责，不创建专用跳章模式；若已有后文事实无法充分确定，明确覆盖及独立证明边界，不要求穷尽所有未来剧情。不用历史兼容牺牲最终简洁性，也不把清理历史包袱等同删除真实作者数据。

本次仅登记 todo。保留原 NEXT 候选相对顺序，暂列 B92 后，具体启动由作者另行排期；B87 当前工作不变。不授权新模型预算、真实作者数据迁移或产品代码实现。DoD：CP0–CP4 的现役契约、同源工程验证、原生/独立语义证据、版本及作者主权、退役结果齐备；每组实际可审查提交与原任务留证。恢复先读 NEXT、本文件及权威契约、实际 Git 和相邻 owner，禁止从旧数据默认推断设计或无限扩大。

### 2026-12-08 dev 实证：正式章节纠错缺口（作者同意处理）

当前基线 `13ab9ba3`。《天龙八部神游记》实际模型先将 `propose_outline.chapters` 输出为字符串（`pcall_mxetaufh_hd`），又生成正确12章数组（`pcall_mxetb5zd_hr`）；非法候选仍可采纳，`AdoptionRepository.adopt_outline` 将非空数组之外的输入兜底为 `[payload]`，以 next_chapter_seq 误造第13章「第一卷 · 无忧谷」。实际采纳 effect 包含异常章 `80b0124a-7834-49f6-a70b-7dc35ee6091d`；模型读目录和章13后建议作者在界面删除。现 ArchiveDrawer TOC 仅 `openReading`，ReadingScreen、router、WorkspaceChannel 无章节删除业务入口，AgentTools 11项工具无章删除/提案。B30 的 `maintain_chapter_structure` / `renumber_chapters` / `ChapterStructureMaintenance` 无现役实现及消费者；旧 done 不代签当前产品。非法大纲结构是独立前置缺陷，不用删除能力替代输入正确性。证据：`log/llm-calls/dev/2026-12-08.jsonl` 第11/12、24–26、39–40调用及真实会话只读接口。

作者确认处理资产纠错，产品能力认知暂不处理。章节沿 VS-00J §5 与 B30 既有结构责任在 B93 CP0 优先核最小纵切；建议作者从现档案选定已存在空章→明确确认移除→唯一事务→目录/阅读/统计/位置与模型材料一致；确定性作者动作不要求模型或新 Run。Agent 提案如具真实需求沿现采纳事务复用同一领域写口，不自动删除。其他资产归 B92 逐项核需求。此处记录已批准方向与建议，不冻结持久删除/归档实现或授权真实数据处置。

独立判据：合成13章误建末章纠正后恰12章，前12章身份、顺序、正文/摘要不改；中间章处置核连续章号、引用与原子调整，旧 ref 不串绑。非空正文、关联场/摘要/记忆/候选必须明确影响及数据处置，先限定空章不假装支持非空删除。旧候选、运行中生成/采纳、当前阅读、历史回查、异作/并发/重复及失败回滚须按实际入口核验。新作者纠错事实不改写过去采纳回执，复用真实交互供给与现观察版本，不能以 seq 重绑旧候选或复活删除对象。先核现有 status、约束、消费者与写入边界再设计；不建新 CRUD/撤销框架，不恢复退役栈。B91 当前主线不变；此纵切在 B93 内优先，待排期实施，不要求先完成整个非线性创作设计。无具体资源授权不建库/worktree，不触碰真实作者数据。

### 大纲候选准入

**todo**。12 月 8 日开发日志第 11 次调用的 `chapters` 是字符串，第 12 次是 12 项数组。对 `f448832d` 的生产工具入口用合成输入直接核对，两种形状都返回 `ok / TENTATIVE`。采纳事务又把非空数组以外的输入当作单章。误建发生在这两处相接时，上节记录了真实采纳后果。[提案契约与入口](../../apps/novel_application/lib/novel_application/agent_tools.ex) · [章节写入事务](../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex)

下一步按 [VS-00J 现行卷章写入与纠错](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#现行卷章写入与纠错) 的作者同意方向实施，而不是将大纲限定为一组章。首批业务判据见下方；具体字段、载体、事务及源版本口径先 CP0 冻结。合法作者原文登记不绕过结构契约，原文来源核验保留 Q3C 原义务。

#### 2026-12-09 承接原大纲设计的 CP0 评审候选

**现役基线及来源**：本次重新核当前主分支 HEAD `72a7810f`，起始工作树干净。此前真实事故及 8594a3c9 + WIP 的只读核查记录保留；实际 `AgentTools.propose_outline` 仍仅暴露 title/volume_title/chapters，`exec_propose` 未按类型核 payload，`register_author_content` 共享提案入口；`AdoptionRepository.adopt_outline` 仍把非有效数组退化为 [payload]，按 seq upsert 既有章、无 seq 时在写入阶段分配章号、使用现第一卷，前端 AdoptionCards 缺 seq 时自行补号。当前未找到独立 chapter_plan 现役生产入口（既有候选/历史记录需核）；Work、Volume、Chapter 已有规划承载字段，但完整消费路径没有被核到。当前开发库有活动 sidecar，本轮不打开或复制库，因此不声称这些规划字段实际为空、不自动改历史内容。
**原有设计资产与责任承接**（权威定义在 08/21/34/VS-00C/J/E，不重复定义字段全集）：

| 原领域职责 | 当前可复用载体/真实消费者 | 本次处理 |
|---|---|---|
| 整书主线骨架 main_outline（21 §6.3、34 §4.3、24 主线族、E08） | works 已有 premise/theme/main_goal/planning_direction、revision；profile 读写真实可用 | 保留原 main_outline 语义，不新建同义对象。先核 34 §4.3 最小载体评审候选、规划使命区别及已有字段重叠；首批验证全书大纲独立落档可读，不产生卷章。 |
| 卷/弧规划（E14–E17、ADR-0028、VS-00J） | volumes.blueprint、稳定卷/章关系；现目录 | 保留卷蓝图与卷内 arc 的原设计，按首批真实范围恢复适用卷规划消费，不建 arc 表。跨卷故事演进先归整书主线；明确规划新卷才产生卷结构操作。 |
| 章/场设计（E18–E30、VS-00C CP4、VS-00E） | chapters.summary（写前）、plan_direction/scene_plans；现实际 read_archive chapters 与阅读投影 | 章纲/细纲沿原结构化方向字段，不把设计摘要当已写摘要，场设计不自动创建实际场；按真实写作对象恢复必要消费者，不强制全槽齐备。 |
| 正文实现与进度（E31–E37） | Chapter/Scene/Draft、独立 chapter_summary、现已采纳投影、原账本及维护契约 | 不改变正文或补造已发生事实；B93 核规划/结构/位置的实际必要供给，原三态对账和质量效果归既有 B92/P1/VS-00F/G 等责任。 |

**推荐实现边界（待字段冻结，不授权开工）**：沿现一个 `outline` 候选与现 `propose_outline` 能力，在结构契约中明确区分「修改设计」与「创建/调整实际结构」两种效果；按实际作品/目标范围携带原领域规划内容。合法单章规划不需要第二种候选类型，仅在有实际独立消费者时才保留 chapter_plan；没有目标章时不能把描述自动写成章。必要的父级创建、结构位置和真实影响在交付候选前确定，作者已明确授权组合操作时同一次采纳原子完成。不是一套通用操作 DSL 或 DAG；仅确定现役首批必需的形状。共享纯业务判定优先放现 Domain 边界（Application/Persistence 都已依赖 Domain），AgentTools 负责结合当前真实目标受理候选，AdoptionRepository 复用现 immediate 事务及同一结构语义，重核实际目标/占位/基线和效果后提交；原作者动作、来源、裁决回执不变。稳定字段引用和现 revision/读取版本按 owner 复用，不新设全局版本中心。前端只展示已经解析的实际操作及规划内容；使用现作品/会话事实通知刷新当前设计/目录，模型按现档案探索和 RequestIR 供应，不恢复旧 plot_outline 专业流程。

**首批推进顺序**（原 CP0–CP4 内的纵切，不另立 B93-A/B/C 等任务编号）：

1. CP0 核定原 main_outline 的最小内容与物理承载、有效旧数据、真实 plan 字段/目标身份、操作形状、必要基线与结构效果预览。核所有旧候选真实资格；无必要消费者的别名/兼容分支列入退役。先确定判据，再改代码。
2. CP1-A 优先安全的大纲纵切：全书主线规划候选→实际采纳→独立读取/后继请求（不创建卷章），以及明确章节规划→合法章结构候选→真实事务物化/指定章规划修订。按该纵切实际需求复用卷/章蓝图承载；不以恢复全部 E01–E37 或 arc 为前置。已存格式错误候选不能写作品。必要现作者预览/事实读取同步。
3. CP1-A/B 紧接安全大纲纵切完成[章间插入与叙事顺序调整](#章间插入与叙事顺序调整)、[正式空章纠错](#正式空章纠错)、原结构不变量和真实实现状态；CP2/CP3 完成原非线性共同位置感知；CP4 完整验收、清理、分组提交。各组先证独立价值，不以首批 PASS 代签整个 B93。

**首批独立正反例**（使用合成作品、现开发环境独立作品原生验收与按批准范围的直接产品测试；不新建库或执行实模直至明确资源边界）：

| 输入或事件 | 必须可观察的结果 |
|---|---|
| 「帮我设计全书主线大纲」，作者确认，无章数授权 | 非空且有实际内容的整书规划落档；重开可读，后继真实请求读取现设计；卷章数量和正文不变，不要求章节数组。 |
| 探索式创作中「先写开头，结局暂未确定」 | 不强迫补全大纲、结局或所有层级，不创建假规划/假结构。 |
| 已有卷的剧情方向或已有章细纲修订 | 绑定稳定目标、只变更规划，已有正文、身份、章号和未涉及设计不变；不把未来情节当实现态；旧设计按实际基线失效。 |
| 明确「规划并创建前12章」 | 候选预览确切12章及合法归属，未采纳不写入，采纳后恰12章且正确顺序/身份；无13章或额外卷，重复裁决不重复写。 |
| 章节结构操作中的 chapters 字符串/空/非法条目/重复号/错作身份 | 明确可纠正反馈，不交付可执行错章；纯设计无 chapters 不混判非法。已存非法候选确认不写入，不产生成功回执。 |
| 创建章号已占用；候选后结构/目标版本变化 | 拒绝误覆盖或旧绑定，不从创建退化为修订；用真实当前目标修正后可继续，不靠固定次数拦合法修正。 |
| 组合设计与结构写入的一项失败 | 现事务全部回滚，既有作者资料、采纳状态与历史不受损；不会只留下部分卷章或伪造成功。 |
| 确认设计后续写与改纲 | 实际物理请求有当前设计内容和真实来源；已采纳正文/章摘要仍独立，未写剧情不冒充已发生；改纲不擅自改正文；被替代设计不继续作为当前有效依据。 |

**CP0 详细方案已形成（2026-12-09，HEAD 72a7810f + 本任务文档 WIP，待作者评审）**：本轮已只读核现工作树、当前 live 资源与实际工具/采纳/读取/前端链路，并从 Git 历史确认旧 `ChapterPlanDirection` 九键、`scene_plans` 与旧 `VolumeBlueprint` 十二设计槽（这些生产模块已在 e16f0584 统一 Agent 重构中退役，不恢复旧流程）。原章方向键为 chapter_role、plot_progress、character_change、information_release、foreshadowing_action、emotion、opening_hook、ending_hook、word_count_and_scenes；scene_plans 原条目 title 必需，其余 goal/agendas/emotion/opposition/turn/consequence/reader_learns/protagonist_learns/remains_hidden/surface_topic/hidden_conflict/sensory 可按实际规划使用。保留原设计语义，未知与缺失不伪造；篇幅字段仅是可选作者意向，不登记篇幅偏差。卷蓝图原键及采纳元数据沿 VS-00J §2.1。现 works.planning_direction、volumes.blueprint、chapters.plan_direction 只见持久承载，尚无完整当前生产/消费；现 Work.revision 有 optimistic_lock，现 archive 具实际分页/版本/资格刷新，现 adoption 具唯一事务及事实通知。当前 dev 后端与 WAL/SHM 实际存在，未直接打开或复制库，本轮不声称已有规划字段为空或待采纳存量已核尽。

**已落实到原权威设计的详细候选**（只引用，不在任务文档重复 schema）：

| 核定项 | 建议裁决 | 权威落点 |
|---|---|---|
| C0.1 领域承载 | 原 main_outline 五个按需语义槽，复用原承载；可独立编辑的剧情/揭示/场景规划条目具有稳定 app ID，普通字段不另建身份；不新增表/列 | [34 §4.3](../../docs/design/domain/34-novel-element-field-priority.md#43-main_outline) |
| C0.2 工具与候选 | 一个 propose_outline / outline，main_outline 单例可独立；卷 bind/create、章 create/update；规划条目显式 create/update/delete 和位置，真实 ref 不按下标/文字回退；实际工具与持久候选版本明确 | [VS-00J 首批契约](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#首批原生大纲交互契约b93-cp0-详细评审候选) |
| C0.3 唯一写入与基线 | 真实闭合交换原子保存拟新 UUID/实际操作与必要基线；采纳采用同一 ID、现作者 action/decision/效果，来源绑定版本区分 A→B→A；旧候选无足够证据则不可执行 | [VS-00J 候选与事务](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#候选的实际基线作者裁决与事务同一评审候选) |
| C0.4 实际消费 | 原 read_archive outline facet/target_ref 支持真实规划条目和父级，复用 source_version/coverage/资格、现作者档案/Query/采纳刷新；身份、历史裁决与当前材料分责 | [VS-00C §3.0.1.1](../../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md#3011-非线性创作与共同位置感知2026-11-30-作者确认目标b93-待实施) |


**实施顺序细化（首批 CP1-A，待 CP0 评审与资源边界落实后开工）**：

| 检查点 | 真实变更边界 | 独立证据/退出判据 |
|---|---|---|
| 1. 实施前存量核对 | 在已有 dev/stage 可安全只读时按字段/候选类型核非空值形状、来源及真实消费者；如无安全读口，先记录缺证，禁止静默迁移/删除。检查 outline/chapter_plan、propose_prose 共用 upsert、所有真实 UI 投影及旧测试。 | 现有数据去向与合法候选资格有明确处理；若与建议承载冲突先修原设计，不以空库推断作者数据。 |
| 2. 安全纵切 | 实现同一有限领域结构判定、AgentTools/原文登记的明确候选准入、AdoptionRepository 当前事务，以及必要现 profile/TOC/档案候选预览；纯大纲与显式合法卷章操作必须同批有真实可用入口，删除旧字符串兜底/隐式 upsert，不能以临时取消大纲功能代签。 | 纯领域/实际工具输入反例；持久事务的全部/回滚与稳定身份、作者裁决及原候选保持；现有正文/人物/其他采纳不回归。 |
| 3. 实际设计供给 | 沿 WorkArchiveService/ReadingProjection 原读口、RequestIR 资格、现作者 Query 扩真实设计消费；补现调用 schema 三协议投影，覆盖及版本，前端展示只消费权威数据；不得另存第二份大纲。 | 同一候选预览/正式落档/重开/模型下一次实际请求一致；纯设计不建章；旧设计变更后资格准确；错误输入可纠正。 |
| 4. 真实验收与收口 | 使用现 dev 独立合成作品真实 Tauri、本地模型，避免重复长任务；先定义实际作者输入及独立预期，再运行；后端测试如需新库须另获明确授权，使用既有门禁和直接测试。 | 实际纯全书大纲→采纳→后继真实读取；合法12章结构→采纳与原生目录；既有章设计修订且正文不变；真实坏输入/已存候选/冲突的确定性反例。区分机制、真实模型语义、未证缺口；源 diff、资源收尾、review 提交。 |

追加反例：缺省可选设计字段不强制补造；明确清除与未提交字段区分；非法附带字段不默默丢弃；一个组合中后续项目失败不留下前面新增卷/章；同一已有对象在不同卷、同名章节、候选产生后目录/设计变化、无关正文变化分别按实际基线区分；同一次作者允许的组合只需一次采纳，不为无依赖增加模型轮次；场景规划不能物化真实场/稿；作者原文与模型抽取的规划来源不得冒称。现测试优先复用 adoption_repository_test、adoption_service_test、authoring_agent_test、work_archive_service_test、RequestIR 直接测试及 AdoptionCards.test.tsx 的真实产品责任，不恢复历史 runner 或递归测试。

**开工七问（首批）**：Contract 为 08/34/VS-00J/VS-00C 与现 VS-04；Invariant 为设计不等于结构/实现、稳定身份、明确范围与真实预览及原子作者裁决；Boundary 为 Domain 纯判定、Application 现主 Agent、Persistence 真实权威事务、Web/Frontend 实际消费，不改 Provider 运输层或增加 Agent；Consumer 为现 outline 候选卡/ArchiveDrawer、主 Agent 的 read_archive 与现采纳入口；Proof 为上述独立正反例及真实持久/请求对账；Acceptance Driver 现 Tauri/AX 及实际 Splash，仅合成作品，不加验收感知逻辑；Exploration 现 archive 版本/覆盖/按需读取，实际操作绑定和后继请求资格真实，不全量塞纲。

**2026-12-09 持久身份交互设计复核（作者确认原则；实施形状待核定）**：重新核 B25 的 chapter:<id> 唯一寻址、B30 §7.2 的实际 mapping/basis/effects、VS-00M §5.3 “引用指针不是当前基线”、§6.3 R07 的领域目标 ID/材料 ref/observation_ref/provider_call_ref 分工，§6.4 B94 作者原字节和地址同生命周期，以及 VS-00L B91 完整交换与裁决。现 RequestIR.tool_call_block 支持 schema_version 但 AuthoringAgent 当前仍依赖 tools/v1 默认；Observation.version_binding 绑定实际 observation:<call_id>，SessionHistory 真实供给 author_decisions 并按 mutable_source 复核版本。现候选 artifact_id/source_tool_result_ref 与 Interaction 决议是真实 owner，不另建身份/版本 registry。原设计字符串列表及整体替换会复现标题/位置代替身份问题；本次已在 34/VS-00J/VS-00C 原权威契约替换为按持久身份修改的闭合形态，不恢复旧字段框架。拟新 UUID 在候选事务保存、采纳同 ID 物化，未采纳 ID 无正式材料资格；不新增独立剧情节点表。首批建议来源 token 复用实际最近成功采纳 artifact ref 与真实设计内容，明确缺席及旧来源 unknown，不用正文 hash/全局 Work 无关变化代替；现旧字段实际存量尚未核定，source_ref 冲突及旧条目赋址必须先查真实数据，不能静默迁移或补历史来源。

**追加独立身份反例**（同原首批矩阵，不新增 task）：① 同文字双节点分别获稳定 ID，重开后指定一项仅其改变；重排/内容修改保持原 ID，未涉及节点不删除；② create 候选 ID 在持久/展示/采纳/后继真实读取一致，舍弃/失败/未采纳新 ref 不授信，删除后同名新节点不继承旧 ID；③ 已有卷绑定不产生卷写入，scene_plan 不产生实际 Scene，正式结构删除归后续；④ 候选前实际材料缺失/跨作品/错父级/旧版本明确失败，A→B→A 旧基线仍不可借相同内容通过，无关正文变化不误废规划；⑤ 组合一项失败全部回滚，重复实际作者动作不重复写入，旧候选不按当前目录重新解释；⑥ 工具实际 schema_version、call_id、canonical 坐标、artifact/decision ref 可从持久记录回查，三 wire 使用同一真实工具定义，错误/无变化无候选与成功回执；⑦ 读 target_ref 及父级列表可找到真实规划身份，partial/缺席/不存在/stale 分开，同版本连续页才有完整材料资格，历史采纳不会变成当前大纲；⑧ 作者可见叙事自然，结构化源 ref 不显示为作者文字，原文登记不以模型结构化提炼冒称原字节（Q3C 独立来源义务保持）。未执行任何验收。

**实施前核定检查点（2026-12-09，72a7810f + B93/并行 B91 WIP）**：按作者提醒重新读最新主线、原权威契约和工作树。NEXT 当前仍是 B91；UI41 新增「阅读位置归作者」，B91 历史分页锚点修复已登记（106 项前端测试通过，真实窗口专项未签收）。本轮读取到作者实际创作及新增章间插入/顺序调整需求；中途因 VS-00J/B93/NEXT 并行更新，原批量编辑被 revision 门禁拒绝且零写入，已按最新文档重新合并，不覆盖并行 B91/界面文件或新需求。B93 继续完成独立 CP0 首批实施前核定，不抢当前主线生产变更。

- 现常驻 dev 当时已有主库、WAL/SHM；SQLite mode=ro、query_only=1、短只读快照仅聚合字段形状和候选身份/类型/状态/必要结构键，未输出书稿正文、作者输入或整库，不复制、不创建库、不启停服务；结束 rollback/close，三文件 inode 不变。6 work planning_direction 全 NULL、4 volume blueprint 全 NULL；33 chapter plan_direction 中29 NULL/3 空对象/1 含 character_change/ending_hook/information_release/plot_progress，22 章非空 summary；当时章号缺口作品数0。未发现旧 main_outline、scene_plans、plot_points、revelation_order 或 source_ref 键。后续尝试仅补核卷序/归属时发现活动 sidecar 已不存在，跳过未读，不推断卷序等检查通过。首批采用原 map，无批量迁移/赋址脚本或新增表/列；原标量及摘要保持，历史来源 unknown 可按真实 owner/设计值/缺失来源标记正常读取和修订，首次真实采纳才写当前来源。其他未读作者库不推断。权威见 34 §4.3。
- 当前快照按候选身份聚合14 outline（11 ACCEPTED、2 TENTATIVE、1 DISCARDED），0 chapter_plan；已采纳含7 非空合法旧数组、1 字符串、3 缺 chapters，舍弃1 缺 chapters；2 待采纳为非空旧数组但无 schema_version/basis，未见同候选/来源重复。沿当前 adoption_records/available_actions 共享投影保留原件与 discard，去除无依据的可执行 accept；不自动改状态或重解释旧操作。无现役生产/存量证据的 chapter_plan 写入分支列入退役，仅保留真实历史解释需要。
- 实际消费者：AgentTools/AdoptionRepository 原通用候选、隐式 seq upsert、默认卷路径；RequestIR.tool_call_block/4 已支持 schema_version 但当前 AuthoringAgent 使用默认 tools/v1，改由 actual_request.tools 的真实定义提供；WorkArchiveService.read/source_version 同源，mutable_source 现只按 facet，新 outline 的 target_ref 必须同读同版；AdoptionCards.candidateBody 仍按旧 chapters 数组自行补号，使用已持久候选实际效果、现动作资格与现 Query 刷新，不另建 UI/状态。原文登记未能证明来源时拒绝原样登记；模型结构化提炼走 propose_outline，不冒称 author_verbatim，Q3C 义务保持。模型理解自然语言的正确性须真实模型验收，不靠词表或额外审批轮假称系统已判定；APP 保证纯规划无结构副作用、结构变更只执行作者确认的明确预览。
- 本轮将最新章间插入要求合并至 VS-00J：建议从首个纵切就以显式 position.kind=last 代替模型给新章填 seq，由 APP 预先派生最终章号；紧接同一工具增加 first/last/before/after 稳定锚点，以及已有章 update 的明确 position/title。新结构候选保存真实身份、结构 basis 与实际 before/after 影响；同一事务复核并维护 chapters(work_id,seq) 唯一及连续编号，参照 B30 Q04 两阶段临时 seq，不恢复退役工具。现正文 create 也经 resolve_prose_chapter/ensure_default_volume/upsert_chapter，须在 CP1 连续目录闭环内复用同一确定性新增结构边界；保留已有章稳定身份与 B91 独立待采纳正文交付，不补造缺章。最新 UI41 锚点原则纳入实际原生验收：历史阅读时交付、采纳、刷新不抢位置。先安全大纲纵切，再紧接新增插入/移动/改名及既定空章纠错；不把它们拖到全部非线性坐标完成后。实际新 schema 开放时才推进真实版本，不广告尚未实现的操作。
- **首批存量/消费者核定已取得证据，具备首批实施评审条件**，完整 CP0 的非线性、结构与空章数据处置开放项仍保留。按 NEXT/B91 收口实际状态核定 CP1-A 切换；实施前核最新契约、实际数据变化和安全验收资源，首批同一纵切完成真实读/写/交互消费，不能只实现孤立 DTO 或保留旧 writer 长期并行。未改产品代码、未建库/worktree、未执行产品测试或模型、未操作作者窗口、未提交推送。

**读取前置实施检查点（2026-12-09，72a7810f + B93/并行 B91 WIP）**：作者继续推进。最新 NEXT 仍以 B91 为当前主线，其 UI41 历史阅读锚点专项未签；现后端、桌面进程已退出，仅原 Splash 89914/8000 在运行。本次先补可独立服务现主 Agent 的实际只读目录及契约版本链，不改 B91 并行时间线/工作台实现，不启动新大纲写入、正式结构重排或真实作品修改。实际无 DB sidecar 时用原 dev 文件 mode=ro&immutable=1/query_only 聚合补核：6 work/4 volume/33 chapter，重复卷序0、错作品卷归属0、卷序倒置0、章号缺口作品0；原 map 形状与14份 outline（11 ACCEPTED/2 TENTATIVE/1 DISCARDED）、0 chapter_plan 及两旧待采纳无版本/基线结论不变。DB inode/size/mtime 均不变，无新 sidecar；不读其他作者库。

- 开工七问：Contract 为 VS-00C 当前档案/位置读口、VS-00J 持久身份/工具版本与现 RequestIR；Invariant 为稳定卷章身份及真实归属/顺序、同次读快照、版本来自实际工具 definition 而非猜测；Boundary 为 Persistence 现 ReadingProjectionRepo、Application 现 WorkArchiveService/AgentTools/AuthoringAgent、Common RequestIR.Tools，现 Provider wire 及 writer/前端不改；Consumer 为真实 read_archive chapters 与 canonical tool call；Proof 为直接产品目录投影/实际 RequestIR 工具选择及调用构造测试、现 archive 集成断言更新；Acceptance Driver 为后续首批同一 Tauri 作品/真实模型实际读与采纳，不新增验收感知逻辑；Exploration 继续原 snapshot/page/source_version/Observation，目录身份不等于已读完整设计或写入授权。实际实现：ReadingProjectionRepo.toc 同一读事务复用原目录，WorkArchiveService.chapter_entries 给出真实卷（含空卷）、全书章序、稳定 chapter ref/volume_ref、章纲与已采纳正文状态；不授合成分组虚假卷身份，不新建索引表。现 AgentTools.read_archive 实际合同为 read_archive/v2，RequestIR.Tools.schema_version 按真实采用的工具定义绑定 AuthoringAgent 和现 append_assistant_result 的 canonical call，已知旧工具沿 tools/v1、未知不冒认。目标定点 outline/target_ref 尚未开放，后续实际扩展改 read_archive/v3；propose_outline/v2 与候选 schema 未实施。不得用新目录的 ref 证明已读设计。
- 证据：现主树精确文件 mix format；mix compile --warnings-as-errors 通过；直接 elixir（现 _build/dev/lib/*/ebin、ExUnit.start，不启动 umbrella，不调用 mix test）执行 request_ir_test.exs 和真实 work_archive_directory_test.exs，共33 tests/0 failures；覆盖同名章身份、空卷、归属及正文状态、实际工具选择/版本与未知工具；已同步现 work_archive_service_test 的真实 DB 集成预期但未运行（无该次建库授权）。mix xref compile-connected cycles 为0，mix run --no-start scripts/arch_check.exs 通过，git diff --check 通过。DB 主文件 inode/size/mtime 不变、无 WAL/SHM，不启动桌面/后端或模型、不建 DB/worktree。该检查点是局部代码与无库直接验证，不是整个 CP1-A 或真实 Tauri/模型验收；不提交以免绕开现工程门禁或混入并行 B91 WIP。

**当前仍未确认**：本详细候选的具体字段与 scope/version 表示待作者评审；当前 dev 存量与旧候选已按上方检查点核定（未读作者库及后续变化仍须在实际实施前核对）；正式空章纠错、插入/重排/连续结构、真实缺号及后续位置感知仍有原 CP0 开放项，保持原 §6 分母，不能签整个 CP0 done。已实施上方只读目录/契约版本前置并通过无库直接验证；新大纲候选及正式写入尚未开工，完整 CP0/CP1 和真实桌面仍待核定与验收。未修改作品数据、未运行真实模型、未启动/停止已有服务、未新增 DB/worktree、未提交推送。

### 章间插入与叙事顺序调整

**todo（2026-12-09，作者真实 dev 反馈，已要求落文档）。** 模型实际回复：「结构确认。方案三要在章间插群像章，但我没有插入或重排章节的工具，只能在末尾新建章节，再由你在界面里拖动排序。因此我先按“插入位置”给每章标号，你采纳后把顺序调好即可。」作者指出这是产品应补足的能力。基线 `72a7810f` + 现 CP0 文档 WIP；`AgentTools.specs/0` 中 `propose_outline` 仅 title/volume_title/chapters(seq,title,summary)，`propose_prose` 的 create/append/replace_scope/replace_segments 不表达章节插入或移动；`AdoptionRepository.adopt_outline/2` 经 seq upsert，不能表达结构位置移动，按已占号创建还可能修改原章字段；`resolve_prose_chapter/3` 在明确未占用章号可创建章，但没有插入重编号能力。当前生产代码/前端检索未找到拖动章节排序实现，模型的该能力声明无现役依据；不把模型回复自身当作真实写入证据。未核实此次回复之后有无采纳，不触碰作品数据。

产品目标与唯一契约见 [VS-00J 章间插入与叙事顺序调整](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#章间插入与叙事顺序调整b93-cp1-必要产品能力2026-12-09)。本轮建议将插入、移动、批量重排、改名与既定空章纠错作为 CP1-A 的紧接大纲准入纵切的必要能力，不新增 B 号，不改变 B91 当前主线。跨卷移动后续按实际卷归属需求核定；拆分/合并按正文与来源语义另行核证，不把它们当本批前置。具体 schema、是否复用同工具或拆出必要入口、版本口径与事务实现仍需 CP0 查重冻结；不得直接恢复已退役 B30 实现，不用 seq upsert、末尾追加再人工修补或额外拖拽 UI 替代对话目标。

**独立验收矩阵**（沿 §5.1、§6 与现真实 Tauri 验收边界；不另建框架或先创建数据库）：

| 场景 | 作者可观察的通过条件 |
|---|---|
| 在原第2章之后插入群像章 | 真实作者对话→模型读取目录→可审阅候选明确原锚点与新位置；采纳后 A/B/新E/C/D 顺序、章号 1..5，A/B/C/D 原 ID、正文、场及相关历史不变；无需作者拖动。 |
| 一次方案在多个位置插章 | 同一结构候选预览所有实际变化，采纳后每个目标位正确、未涉及章相对顺序不变；重复采纳不重复建章，不允许只建一部分或依赖序号猜测。 |
| 移动已有第8章到第5章前、批量重排 | 使用实际稳定身份，结果顺序、卷归属与预览一致；原章及正文无复制/丢失，当前目录、阅读和导出一致。 |
| 改名与删除正式空章 | 仅明确目标变化，原历史可回查；复用下节真实资产纠错判据；不扩大为非空章删除。 |
| 只讨论/舍弃、错作错卷、过期结构候选、重复身份、事务失败 | 未授权不写；不按当前章号重绑旧身份，不覆盖其他章，全部失败回滚；真实回执表达结果。 |
| 结构变更后续写与旧候选裁决 | 下一实际模型请求读取新顺序与稳定目标，作者可见位置一致；按真实依赖基线区分仍有效与过期的旧候选/观察，保留独立来源及历史回执，不能以 UI 或模型自报代签。 |

验收以现 dev 独立验收作品的真实原生操作、实际 Provider 请求、持久化对象/顺序/正文身份对账为证，先用最小确定性样例确认事务与引用，再以有限真实模型交互验证作者一次意图到候选及实际采纳。遵守现数据/工作树授权、现 B46/B64/B67 相邻 owner；无真实运行证据不签 PASS。此次只登记设计与执行目标，未开工、未改变数据库。

### 正式空章纠错

**todo**。作者已经采纳了一章以后，单靠输入校验无法纠正现有目录。按上节独立判据，从档案选定稳定身份的空章，经作者确认后核对目录、阅读、统计、后续取材与原 12 章。CP0 先确定关联内容和历史引用的处置。该操作可独立交付，完整跳写、补写和非空章处置另按原计划。产品能力的排期与处置真实作品的数据授权分开。

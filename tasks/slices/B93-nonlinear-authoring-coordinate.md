# B93 · 章节结构与非线性创作位置感知

**状态**：**done（2026-12-10，核心结构及真实跳写7/补写4、实际迁移/资产保全/空章纠错已交付 afee6abb；CP3 同源位置提示、真实原生显示与清除、常规/窄窗档案、卷纲展开、长选项与短窗多问题独立滚动/底部控制保留均完成实际证据；设计规范 0d1e0f3a、协调实现 b93193b1 已提交；当前同源候选完整后端524/524、前端111/111及适用工程门禁全部通过；最后真实原生复验基线1f279c50，运行正常取消且资源全部回收。按当前B93有限场景及原验收职责结案；保留已有文学质量、调用成本、作者原名带章号的显示边界及相邻任务独立义务，不冒称整体创作质量或跨平台全面通过）**。作者已同意章节纠错、作者与模型共同感知创作位置，以及承接原大纲领域设计、区分设计与实际结构。最新事实及验收证据以下文各批次为准，历史计划和失败作为原记录保留；继承[大纲候选准入](#大纲候选准入)与[正式空章纠错](#正式空章纠错)有效义务。当前主线回归 [NEXT](../NEXT.md) 的 B91。
## 两条正式章节操作

大纲的设计态与实际卷章结构操作先沿 [08 §5.1.1](../../docs/design/08-novel-element-model.md#511-大纲作品结构与三态2026-12-09-作者同意承接原设计)、[34 §4.3–4.5](../../docs/design/domain/34-novel-element-field-priority.md#43-main_outline) 和 [VS-00J 现行契约](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#现行卷章写入与纠错) 分责。现役 AgentTools 与 AdoptionRepository 不能把纯叙事设计或非法结构退化成单章；已误建的正式空章则由作者确定性操作，沿 ArchiveDrawer/ReadingScreen 的稳定 chapter_id 经应用与持久化同一事务核归属、关联及授权，再刷新实际目录与档案。历史回执保持指向原身份。分别取证，不要求先完成完整非线性编辑器。
## 空白作品首场交付核查（2026-12-10）

**todo（P1 当前首场承重阻断；原 B93 有限已验范围保留）**。HEAD `102096ff`，当前新合成《雾渡》无正式卷、章、场；真实普通作者只说先写返乡见灵堂的开头，未指定工具、内部对象或技术语法。Run `run_mxhqc3f0_11k` 实际读取 structure/chapters 后，7次 propose_prose 均未形成候选；起先把未采纳构想 ref 当正式文学材料遭拒，后续空 used_materials，混淆结构层级和 local 对象/槽位，出现 invalid_prose_target 与 invalid_local_structure_ref。实际 `work` 下 reserve 正确产生卷槽位，而模型将其误认作章；真实候选 `art_mxhqe48c_9tp` 标题「第一章位置」实际是第1卷空位置，`art_mxhqe5tw_9uc` 和 `art_mxhqemom_e86` 自称第1章及首场，真实结构效果却是卷《归》+章《灵堂》，未建场。系统预览披露真实效果，正文资格拒绝错误身份，作者代理未采纳。具体输入、7次失败与真实原件见 [P1](VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)。

最小核查：沿现 VS-00J、StructureTool/ProseTool、WorkArchiveService、ProseCreationTool/ProseCreation 与 CreativeMaterialBasis，核当前物理请求工具 schema、空结构观察、实际返回的层级/可用身份及模型消费，区分模型语义误用、契约表达/反馈欠清、产品缺少现役可达首场路径。现 `ProseTool.spec` 已要求同候选新建章场用 local:key、已有空场用真实 scene:ref；`ProseCreation.resolve` 仅章/场对象，真实校验不是本次应删除的障碍。不预设固定章节编排、隐式结构写入或额外兼容/新实体。独立判据：普通作者在空白书上只表达写作意图即可看到符合目标的一份正文候选，实际卷章场路径正确且明确披露，正式写入仍待真实作者裁决；不须知道层级/ref，不错建卷章、不借未采纳构想冒充正式事实；允许必要自然沟通，保留现作品结构和材料权威。用原反例及可独立重现的最小正例核证后选最小责任层修复，现仅登记实证不实施或声称根因已全部定位。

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

**CP1-A 首批大纲读写纵切实施检查点（2026-12-09，当前 HEAD 47fbc490 + WIP）**：作者继续推进，按原 08/34/VS-00J/C、B93 的身份与位置契约实现。开工七问沿上方现 owner/不变量及正式桌面义务；新增纯 Domain 业务 owner Outline（现已被实际 AgentTools/WorkArchiveService/AdoptionRepository/档案投影消费）负责有限字段、稳定拟创建 UUID、明确规划 create/update/delete、尾部实际卷章创建及已有章设计修改，采纳前不写 canon；不新增表、Agent、registry、流程或第二 writer。模型不能指定新持久 ID、版本、作者裁决或 seq 写入章号。只读 WorkArchiveRepo.outline_snapshot 同一事务取得真实作品/卷/章设计，定点 owner/node read 与现分页共用实际材料版本；AgentTools.bind_outline_basis 消费实际 RequestIR 同目标同版本连续覆盖，首次真实无设计/空目录例外，无材料不可猜。实际工具 definition 已切至 read_archive/v3、propose_outline/v2、register_author_content/v2（结构提炼走 propose_outline，旧 outline/chapter_plan 原文登记明确拒绝；Q3C 独立原文职责保持）。同一现候选 payload 保存归一操作、真实 basis/observation_refs、app 分配的新身份及确定性预览；正式采纳由原 immediate 事务重放验证相同 basis/操作/预览、显式 insert/update、提交真实 source_ref 和 before/after owner/structure 版本及效果。旧 outline 无新合同不提供 accept，保留历史与 discard；chapter_plan 旧写入分支已退役。未开放章间插入/移动/改名/空章删除，现 prose create 的结构边界仍按 CP1 紧接核定，不代签连续目录全局不变量。

现 WorkArchiveRepo.profile、ReadingProjectionRepo.toc 的真实读取派生作者可见整书/卷/章设计，现 ArchiveDrawer/AdoptionCards 消费实际内容和确定性候选预览；旧候选不自行猜章号、不暴露机器基线。现作者动作、Query 与 B91 时间线保持原归属。已同步原 adoption_repository_test 的合法新结构输入及实际候选/章节身份断言，因资源红线未运行 DB 集成用例。直接纯验证以现 ExUnit/实际生产模块加载、不启动 umbrella 或创建库：OutlineTest、RequestIRTest、WorkArchiveDirectoryTest **38/38**，覆盖同文不同身份、节点局部改动/删除/移位、纯大纲零章、12章连续尾部创建、原身份保持、非法输入、A→B→A 版本冲突、无关章使命/正文状态不误废版本及实际读取材料资格（完整同版本通过，部分/旧版本/无材料拒绝）。前端 typecheck/lint/全 Vitest **14文件107/107**，新增真实候选预览及旧章号不推断反例；严格编译、格式化、xref compile-connected cycles=0、arch_check、git diff --check 通过。以上不代签真实 provider 请求、数据库写入回滚、实际 author_action、重开及原生界面验收。

并行 Git 更新期间基线从72a7810f至47fbc490，904a195e 已包含读取前置及本次期间的部分初始实现，8ce912b0 为并行 B91 阅读位置修复，47fbc490 为任务文档整理；本轮保留这些实际提交，不重置、不声称自己提交。后续 WIP 未通过完整有库与原生门禁，未另 commit/push。DB 主文件 inode/size/mtime 不变，无 WAL/SHM；未创建数据库/工作树、未启停现服务、未操作作者真实作品或运行实模。**下一步先完成该纵切实际持久事务与原生验收，核真实作者裁决/回执/后继读取，再紧接 CP1-A② 插入、移动、重排及 CP1-A③ 空章纠错和所有新增章入口的统一约束；不再重复泛化设计。**

**CP1-A 首批真实开发库集成核验（2026-12-09，HEAD 47fbc490 + WIP）**：现有 dev 起初有其他 owner 后端8407、Vite8637、活动 WAL/SHM；预检期间其资源自行退出，首次预检 exit73 零写入，重新核定空闲端口/主库后，沿项目数据库资源契约只打开原开发库（DatabaseResource role=development，实际 mode=rw，不启动 umbrella、不开默认 mix test、不新建/复制数据库）。新增直接产品测试 apps/novel_application/test/novel_application/outline_integration_test.exs，使用现 SQL Sandbox 单连接、短 busy_timeout、合成作品独立作用域及回滚；实际 AgentTools、WorkArchiveService、RequestIR、InteractionRepo、AdoptionRepository 与真实 SQLite 表。第一轮2/2，增加同基线竞争候选反例后最终3/3、0失败（seed 413942，0.1s），未替代 writer 或伪造正式作者裁决。证据分别为：① 纯整书大纲未采纳零卷章，正式采纳后节点 ref 与实际候选一致、source_ref 与原 artifact_id 绑定、前后版本同实际 owner 值、后继真实档案与 profile 读取、重复采纳不重复物化；明确12章候选后实际精确12个原拟建 ID 和连续章号，卷归属正确；现正文写入后无实际设计材料的章纲修改被拒，真实 read_archive 观察进入构造的 RequestIR 后修改成功，原章 ID/正文/hash/实际场 ID不变，scene_plan 可读且不物化场；② 旧格式候选仅 discard、accept 被真实采纳边界拒绝、零卷章；③ 两份实际候选同一已供应 owner 版本，首份采纳后另一份 outline_basis_stale、正式设计和新 source_ref 保持、旧候选仍 pending。上述为真实 DB/Sandbox 集成及确定性工具请求证据，不是实模物理请求、独立持久提交后跨重启或实际原生作者操作的证明。测试后另起只读 immutable 连接核固定合成作品标题残留数0，现 dev 无 WAL/SHM，未写其他作品正文、未创建 DB/worktree。未验证故障发生在组合写入之后的独立事务回滚；保留该真实边界及完整工程门禁。

**原生验收尝试与收尾**：共享 Splash89914/8000 的真实本机模型 local/Q5-PLE8 可读；首次以现 scripts/dev.sh 启动时 PATH 缺 cargo，脚本自行收尾；补入现 ~/.cargo/bin 后本次 job wc_job_xxfvkP0GdM8ovFeo，launcher13921/backend13932/Tauri14041，原生窗口曾出现，后在实际 AX tree 读取返回 stale_surface，重新枚举仅见其他应用窗口，本次不能获得可操作的原生目标。未通过浏览器、直接 Channel 推送或 shell UI 绕过；未建立原生验收作品、未提交实模请求或作者动作、无真实新界面截图可展示。仅核明确本次 launcher/子进程归属后 TERM13921，端口4657/5768释放、Tauri/后端退出、无 WAL/SHM、共享模型89914保留。启动时应用自然恢复既有作品读取/会话，不宣称整库文件 hash 不变；没有操作该作品的内容。**首批真实 SQLite 集成通过，原生/实模和完整提交门禁仍未闭环。** 不因窗口缺证重复已经通过的业务用例；待原生目标可用，完成同一验收作品的实际端到端，再紧接 CP1-A②/③，不回到泛化设计。当前未提交或推送。

**CP1-A 独立故障回滚与真实桌面核验（2026-12-09，47fbc490 + 当前 WIP）**：原 dev 空闲时，现 OutlineIntegrationTest 增加实际独立事务反例（不是外层 Sandbox 回滚掩盖生产事务）：以 sandbox:false 的既有 Repo 单连接及合成作品，TEMP trigger 在确认整书大纲/卷/3章已在真实事务中写入后拒绝该候选裁决更新，实际异常 b93_decision_rejected_after_combined_effect；后续独立读取确认大纲/目录恢复原值、候选 TENTATIVE、无成功裁决，移除 trigger 后同一候选正常提交。最终4/4、0失败（seed758757），清理合成测试记录、连接与 TEMP trigger，原库无 WAL/SHM，不新增数据库/工作树；原38无库、107前端证据保持，不冒称重新执行全量门禁。

本轮实际原生 Tauri 通过新建独立验收作品《B93 验收 · 雨渡账册》（work ed8058f7-5604-4105-b987-625211db4997），共享本机 Splash、现 author_action 真实界面；未操作正式作者作品内容。5个实际 completed Run、58 canonical，4份采纳、1份舍弃，无待采纳。具体：
- run_mxfrq6a4_3 / art_mxfrqfpa_f：纯全书大纲，真实 propose_outline/v2 候选/采纳；10剧情节点+5揭示节点15个ID与原拟建身份逐项一致，零卷/章/场/正文。
- run_mxfrs3vk_wt / art_mxfrsega_x5：明确第一卷及12章，真实候选未采纳零章，原生采纳后真实卷eeaff283-139a-44c8-8ff4-f77cf0a864f6及12章与候选ID逐项相同，seq1..12、归属正确，12份章纲，原全书大纲来源不变、零正文。
- run_mxfrua6c_1yt / art_mxfrukxo_2ax：真实读取指定第3章后起草并采纳正文，chapter 8c9dc9c8-bb39-42a6-86a9-84ace434c2db，draft a8c99877-0c5e-4738-93aa-593645158704，scene ce05ed79-d5b4-4365-bbfe-cd1a648c2568，正文 SHA256 27584c06a3253f14048ca6d75b0cb0c4f50b64d94847a29e7c529679e2ad059c。
- run_mxfrwo0a_2to：真实 read_chapter/read_archive/v3 章纲读取后，5次非法结构输入被拒（bind 卷携 seq/title、非法 volumes），第6次形成 art_mxfrx7bx_2w7；实际检查发现擅改要求保留的章纲 summary，作者动作舍弃。保留失败，不能作为一次语义验收通过。run_mxfrziy1_3s1 根据真实舍弃反馈重新提出，1次非法结构后生成 art_mxfrzprg_3so；原生采纳，仅 character_change/emotion 与本次 source_ref 更新。basis 绑定实际同版本章纲观察 observation:call_cf2252fc35503084a0dc37ca475d3bac_1，原章 ID/标题/摘要/章号与正文、场、稿及 SHA256 全保持，12章、整书大纲 SHA256 fdda2fdcf45b46544e1093f93896f24497e46ef572316629d5b7f1912e19e914 不变。确定性约束及纠错闭环有原生证据；首次意图保真有缺口，模式输入的多余字段反复出现，按 B92/P1 和现工具 schema 真实反馈核定，不通过放宽非法形状验收或预设固定重试次数。未完成原始物理请求逐条对账（本次 dev 日志解析未取得有效 JSON 记录）、完整跨重启回查及全量门禁，不能签整个 CP1。
- 新增实证：实际12章候选把章号嵌入 title（如「第3章 替罪」），APP 预览又派生章号；此现象在结构变更后会留下旧号，须在紧接 CP1-A② 处理标题与位置语义。作者本轮询问章节标题修改是否缺失：实际 Outline.chapter_plan update 白名单仅 summary/plan_direction，AdoptionRepository 既有章写入也仅这两项；正文的既有章路径用真实 ID 并保留标题；未找到现役独立改名能力。将既定改名与位置操作同批落实，稳定 chapter_ref，标题/位置独立，不因改名修改正文、章纲、来源历史。直接目录改名是建议的确定性作者入口（未单独冻结 UI 实现），对话改名走同一领域/写入契约和作者采纳。禁止将标题内的章号作为定位身份、自动改写旧作者标题或让重排时出现隐式改名。
- 收尾：本次 launcher job wc_job_AvQSNn2NXB80c5Nf 在600秒超时后留本次 backend20404 及 Tauri/Vite组20435（app20512/Vite20485）；真实 Run 全completed、无 active run，核 PID/组/命令与本次启动对应后只 TERM 该两组，清理本次临时 Tauri 配置，端口4657/5768释放、原 dev 无 WAL/SHM、共享 Splash89914保留。保留独立《雨渡账册》业务验收作品供下一批结构操作复用；独立故障测试合成作品残留0。未新建数据库、worktree 或提交推送。

**当前仍未确认**：本详细候选的具体字段与 scope/version 表示待作者评审；当前 dev 存量与旧候选已按上方检查点核定（未读作者库及后续变化仍须在实际实施前核对）；正式空章纠错、插入/重排/连续结构、真实缺号及后续位置感知仍有原 CP0 开放项，保持原 §6 分母，不能签整个 CP0 done。已实施上方只读目录/契约版本前置并通过无库直接验证；首批大纲读写已实际实现并通过无库直接验证及现 dev 回滚集成；首批独立故障回滚及实际原生候选/裁决已取得证据（首次章纲修订越界保留失败，纠错后实际采纳），完整 CP0/CP1、物理请求逐条对账、跨重启及全量门禁仍待核验；紧接章节改名/标题与位置语义、插入移动重排、正式空章纠错。未操作真实作者作品内容、未新增 DB/worktree、未提交推送。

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

**CP1-A② 结构操作实施检查点（2026-12-09，HEAD 47fbc490 + WIP）**：承接作者已确认的稳定身份及位置契约，实际工具升级为 propose_outline/v3、持久候选 outline-candidate/v3；read_archive/v3 原目录/owner 读口保持。现 Outline 同一纯业务 owner 支持同卷 first/last/before/after、显式 update.title/position、组合创建/移动/改名，以真实已有锚点派生最终全书 seq；已有对象不换 ID，首尾不带 anchor_ref，错卷/自锚/重复操作/模型填写 seq 等拒绝。新章和明确改名 title 按纯名称契约，当前实现拒绝带分隔符的明确「第N章」序号前缀并提供纠错反馈；不自动剥除或改写任何既有标题，也不宣称能识别所有自然语言序号装饰。目录直接改名 UI 未冻结或实现，本轮交付对话→候选→采纳。无新表、协议或 writer。候选持久 structure_changes 保存全部实际变化的 before/after（含跨卷被动换号），工具回执及真实 adopted_effect 复用同一映射；纯结构变化仅依赖实际完整目录及 structure basis，明确设计修改才依赖相应 owner 版本，不为被动换号/改名刷新原章纲及来源。实际 AdoptionRepository 在现 immediate 决议事务内将确需移位的已有章暂置于现有/最终最大号之外，再按最终顺序 insert/update，原唯一索引成立；既有行只改 seq/title 或明确授权的设计字段。现 AdoptionCards 消费 v3 实际预览，保留 v2 历史原预览；当前 dev 无待采纳 v2，旧无当前版本候选不可执行、可舍弃，不恢复平行兼容 writer。

独立证据：现 OutlineTest、RequestIRTest、WorkArchiveDirectoryTest 共41/41，含同卷插入/移动、后续卷被动编号、纯改名无需设计基线、同锚多插保持输入顺序、错卷/自锚/伪造目标/重复对象/传seq/编号标题拒绝、过期目录候选及无关设计变化不误阻纯改名。真实 dev 隔离集成 OutlineIntegrationTest 6/6、seed553604，新增正例在第一卷 A/B/C/D 和第二卷 E 上生成并真实采纳插章/移动/改名组合，最终 新名/A/B/群像/C/E、seq1..6，原五章ID/卷归属/摘要/plan_direction及其来源/状态与 C 章正文/hash/场景保持，候选映射=工具回执=正式效果，TOC 同实际顺序，重传不重复写；独立改名已写正文章节仅 title 变化。新增 sandbox:false 故障反例在实际 C、A 已落最终1/2号且 B 尚在临时号时 TEMP trigger 拒绝新章插入，真实异常 b93_reorder_rejected_after_slot_move，随后独立读取原目录/候选/决议完全恢复；移除触发器后同候选成功成为 C/A/新章/B。既有组合回滚与大纲读写回归仍通过。严格编译、格式、xref0环、arch_check、前端 typecheck/lint/14文件107/107、git diff --check通过。测试合成作品残留0，原 dev 无WAL/SHM，不新建数据库/worktree。本轮未执行新版真实 Tauri/实模、跨重启或完整 mix test；保留上轮 v2 原生证据但不代签 v3。下一步复用《B93 验收 · 雨渡账册》做真实改名、插入/移动及后继读取核验，再紧接 CP1-A③ 空章纠错和正文新章唯一结构边界，B64/B67 位置依赖仍待原责任核定。未改真实作者作品、未启动新服务、未commit/push。

**系统性设计纠偏（2026-12-09 作者确认）**：原生验证前独立核查发现现 Outline 混合设计/结构/工具 schema/候选/读取/预览多责；Chapter.sequence_rules 允许缺号且无生产消费；正文 create 仍经 ensure_default_volume/upsert_chapter 走独立结构创建，局部测试通过不证明系统整体正确。作者确认 App 内部也需模块化、组件化、组合优先。规则归 [03 模块边界](../../docs/coding-standards/03-module-boundaries.md) §3.2.6，完整业务职责归 [VS-00J 原结构契约](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#章间插入与叙事顺序调整b93-cp1-必要产品能力2026-12-09)，不新增 B 号或平行设计。冻结方向：结构、创作设计、正文、进度分别按真正独立变更职责组织，多个入口组合相同能力；保留原唯一作者裁决/持久来源/事务，撤销标题正则特例、不自动修改存量标题。

实施顺序及七问：① 复用真实对象与现唯一事务，收敛作品级结构纯操作与持久写入组件，让大纲和正文新增章入口实际共用；退役无消费的旧 Chapter 规则与独立 seq upsert。② 收敛设计字段/节点操作、组合候选、工具 schema/实际材料资格等在各 App 内的真实职责，不只移文件。③ 核新章正文候选在未采纳连续交付下的实际拟新身份与依赖（不得为了统一 writer 破坏 B91 多候选独立交付、不得按旧号误绑）；完成空章纠错和结构后继消费；④ 真实原生、位置/来源与既有门禁。Contract=08/21/34/VS-00J/C/VS-04及现 RequestIR/author_action；Invariant=所有实际卷章创建/修改同一合法目录、身份稳定、结构/设计/正文独立；Boundary=Domain 纯组件、Persistence 同一事务、Application 真实工具/用例组合，Provider/Web 不发明领域规则；Consumer=实际大纲候选、正文创建、现读取和采纳链；Proof=不同入口共用的完整目录、结构及设计原值、正反例与故障回滚；Acceptance Driver=现 Tauri/AX 与独立作品、无验收感知生产代码；Exploration=原真实档案及版本机制，按需供应实际目标材料，不为纠偏新增全局状态/Agent。保留 v2/v3 已有历史实证，不代签重构后能力；当前先做承重重构，不扩大到无关 App 全量拆分。

**组件化纠偏第一阶段实施证据（2026-12-09，HEAD 47fbc490 + 当前 WIP）**：实际新增 WorkStructure 作为作品级纯结构能力，拥有连续目录、身份/归属、名称及位置操作、真实结构差异和版本；WorkStructureRepo 为结构差异唯一现役写入组件，沿现作者决议事务处理序号唯一性，不独立提交。Outline 聚焦原设计字段/节点操作及材料读取；OutlineProposal 组合 WorkStructure 与 Outline，持久化候选及真实基线、预览；OutlineInput 只承担两者实际共用的输入规范化；Application OutlineTool 从真实领域字段派生工具 schema、核材料资格，现 AgentTools 复用统一提案回执；Persistence OutlineRepository 组合结构写入和设计写入，AdoptionRepository 仍是唯一作者裁决事务。未增加 App、Agent、表、工作流引擎或平行 writer。旧无生产消费者的 NovelDomain.Chapter 及正文独立 upsert_chapter/ensure_default_volume 已退役；撤销标题正则特例及对应限制测试，作者标题允许编号文字且实际章号/身份不变。既有 propose_outline/v3、outline-candidate/v3 的有效操作、真实身份与回执保持，历史原件不改。

实际正文新章采纳已组合 WorkStructure/WorkStructureRepo：只创建合法全书尾部新章，目标卷为末卷、空书组合创建首卷，拒绝缺号/已占位；当前旧正文候选仍以请求 seq 表达位置，拟新 ID 与默认父级尚在采纳时分配，并未完成持久身份及材料依赖的统一候选契约。此为下一步必须收敛的真实缺口，不得依旧候选号码重解释意图；同时保留 B91 连续生成多份未采纳候选的真实能力，待明确组合/独立依赖语义后验证，不用拒绝所有未来候选或强制预建章来代签。目录直接操作、空章退出与关联资产、后继位置/记忆/账本消费仍需完整收口。

验证：严格编译、定向46项无库直接测试（seed51356）、现 dev 7项真实DB集成（seed469151）通过，新增真实组合反例先经正文创建首章，后经大纲创建次卷及次章，再经正文创建第三章，连续号、真实父级和已有身份保持，非法跳号及已占号的旧候选拒绝；原设计/结构组合、真实材料资格、重排与故障回滚回归通过。xref 无环、arch_check、git diff --check 通过。已清理测试合成记录，原 dev 无 WAL/SHM；未建库/worktree、未操作正式作者内容、未启动真实模型或桌面。前端107项为上一检查点证据，未在本次重构后重跑。Outline 1175→486行、AdoptionRepository 931→738行仅定位证据，不以行数作为验收；仍有各 App 内真实职责可继续收敛，不能以拆分完成代签总体模块化。未提交推送，下一步以正文新章持久候选的统一语义为先，随后空章纠错与真实原生验收。

**正文候选持久位置合同（2026-12-09，历史评审稿，已被下方新位置模型取代）**：核 B91 原目标为一次持续生成第3–12章独立待采纳候选，正式目录和交付分账；当前 dev 实际仍有十份仅数字位置的待采纳 create（含 B91 第4–12章）与两份旧 replace 无章ID，原记录不得自动迁移或写入。前置候选缺失/舍弃不导致自动建章或按号改绑。原 VS-00J 已追加新章目标 new_chapter、应用分配拟建 ID、真实同卷左右锚点及派生预览章号、实际目录/前一候选观察来源；已有章使用稳定 ID。真实候选交付可以独立连续，正式采纳只按已成立的实际槽位及父级执行，不用全局目录版本机械废掉后续候选。实施直接组合现 WorkStructure 和 WorkStructureRepo、现作者动作/事务与真实观察材料；先确认初始开卷、已有卷新章、未物化前置、逆序及冲突、历史候选只读、已有章正文和重复采纳反例。无额外依赖图、队列状态或新表。七问沿上方已确认职责，本次 Contract=VS-00J/VS-04/B91，Invariant=拟建与正式身份一致、真实插入槽和正文写入同一事务；Consumer=现 propose_prose、register_author_content、adoption/inbox、真实候选回执。实际原生验收仍待后续，不提前声明新协议已实现。

**最新作者方向与 CP0 重新收敛（2026-12-09）**：作者明确卷/章/场第一、第二等为可挂接实际内容的有序位置，可移动并允许空位置；此方向已确认，具体物理 schema、父级选择、操作及模型参数仍为详细评审候选。权威设计已写入 [VS-00J《作品结构位置与创作资产》](../../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md)，上游 08/21/34、原 ADR-0028、VS-00C/VS-04 与 UI43 同步衔接，旧 seq 身份及必须已有章对象的连续目录解释标记被取代。选择复用真实内容对象及独立 slot_id、单一固定层级关系；复核建议保留子位置归实际父内容对象、空父位置不假造子容器，修正单张多态 structure_slots 初稿，推荐 volume_slots/chapter_slots/scene_slots 三张强类型关系及同一 WorkStructure/WorkStructureRepo。完整 schema/wire 评审候选归 VS-00J，不并行维护原 seq/parent 或第二目录，不建通用图/资产引擎。移除尚未接入的 ChapterPlacement 初稿，不保留左右章ID＋原章号相等的平行规则；间隙仍为相邻真实 slot 的操作值。当前已实现 WorkStructure 等仍是可复用责任 owner，不声明位置模型已实现。

**真实核查**：HEAD 47fbc490 + WIP，原 dev 空闲，只读 immutable 查询 7 works / 5 volumes / 45 chapters / 31 scenes / 42 drafts；14章无场、场无稿0、卷无章0，各层序号缺口0、章/场/稿父级缺失或错作0，只有章 (work_id,seq) 唯一，四内容表未声明 FK；读后主文件 inode/size/mtime 不变、无 sidecar。现结构 writer 共享卷章，但 AdoptionRepository.ensure_default_scene 仍独立写场；实际读消费者 ReadingProjectionRepo、WorkArchiveRepo、ProseSearchRepo、ChapterSummaryRepo、ReadingProjectionService/WorkArchiveService、AgentTools、现导出和作者 UI 均须按实际关系收口；旧 10 份无新章ID待采纳 create/2 份旧 replace 无章ID 为上轮证据，不自动迁移或回签。其他作者库及未知归档未核，不推断无风险。

**CP0 后续复核证据（2026-12-09，HEAD 47fbc490 + WIP）**：原 dev immutable/query_only 只读 CTE 投影，5/5卷、45/45章、31/31场归属/顺序/身份逐项一致，31/31场 canon 稿选择及45/45章正文 SHA-256 一致；81个真实占用位置，42稿保持，quick_check=ok，原文件 inode/size/mtime 不变，无 sidecar。SQLite 3.54.0；直接执行已编译 Ecto adapter SQL 生成函数，三类关系表的复合 FK、六个 UNIQUE index DDL 生成成功，无 Repo 启动/DDL 写入。验证了物理建模可表达性及现数据的只读映射，不代签迁移、FK 运行约束、空位置写入/故障回滚或真实 Tauri。复核实际消费者发现 ReadingProjectionRepo.chapter_content 以章ID→scene.chapter_id/seq 选正文，ProseSearchRepo.chapter_rows 依赖 c.seq/s.seq，ChapterSummaryRepo.chapters_missing_summary 直接 join scene.chapter_id，TOC/目录/导出及 AgentTools 也直接消费旧字段；以上均需切换到统一结构关系，章内场重排还需核正文拼接 hash/摘要资格，不能只换 UI。实际 WorkRepo.discard 为状态更新，禁止级联删除作者内容。推荐结构候选复用现 artifact_id/type、adopt_effect、作者动作和预览；用结构读取替换旧 chapters 目录、纯结构 propose_structure 与现 propose_outline/propose_prose 共享有限结构操作，不建立第二采纳系统。binding_revision 只对实际 owner/挂接变化递增，非被动编号变化。详细字段、操作、迁移和反例归 VS-00J 最新节，仍待评审、真实迁移授权与实施；本轮仅文档，未改生产代码或作者数据，未启停服务/新库/worktree/实模/commit/push。

**有限实施顺序（替代前一轮 CP1-A③ 继续 ChapterPlacement 的安排，仍为原 B93）**：
| 组 | 交付与独立退出 |
|---|---|
| CP0 | 先核定 VS-00J 新位置关系、真实父级/移动/脱挂/位置意图、具体 SQLite schema/迁移及候选 wire；审查所有实际结构/正文/摘要/搜索/导出/位置依赖消费者，列旧写口退役、独立反例和真实数据授权。 |
| CP1-A① | 复用 WorkStructure 的三层统一位置与挂接操作，完整不变量（reserve/fill/move/swap/detach/remove）及同对象 ID/子结构/数据保持的直接反例；不另建每层规则或通用引擎。 |
| CP1-A② | 在明确 schema 与资源授权下，由现 WorkStructureRepo/AdoptionRepository 一次性接通权威关系、原设计和正文场写入组合、真实候选稳定 slot/object ID、原采纳和回执；按现真实关系保留全部对象，旧 parent/seq 仅切换期间存在，实际消费迁移后退役，不留双 writer。合成多层结构、跳写/补写、错层/错作/同槽冲突、独立候选/真实前置、故障回滚及存量迁移前后 ID/正文 hash/关系对账。 |
| CP1-B | 现 TOC/档案/阅读/搜索/导出/摘要、实际模型读口统一从同一结构派生当前目录与进度；真实空位置、已挂接未写、脱挂、未采纳、未知不混淆，位置号非正文 identity。 |
| CP2–CP4 | 承接原生成前共同位置、B64/B67 资格、B91 继续执行与独立候选、原生 UI、作者明确空章纠错和原 §6 非线性矩阵、真实模型语义与全量工程门禁。已有位置允许直接跳写与任意顺序填充，不要求前一正文先采纳；真正材料/结构依赖另核。 |

开工七问承接上方已确认组件化原则；Contract=VS-00J/08/21/VS-00C/VS-04；Invariant=稳定 slot 与对象身份、同层同作品唯一挂接、实际有序位置连续、内容树随对象、无隐式结构/正文写入；Boundary=原 Domain 组件及唯一作者决议事务；Consumer=真实卷章场/正文/目录/读模型/作者操作；Proof=VS-00J 末七项反例及原 CP2–4；Acceptance Driver=原 Tauri/实际模型；Exploration=同源有界读取、已建立空位与未知分离。未授权新建数据库、worktree、真实作品迁移/删除；本轮设计核定和退役未消费草稿，不跑产品测试或实模、不启停服务、不commit/push。下一步先核具体存储/交互及迁移方案，再实施同一纵切，不回到单章问题特例。

**CP1-A① 三层结构组件实施检查点（2026-12-09，HEAD 47fbc490 + WIP）**：作者确认上轮复核并授权开始实施。现 NovelDomain.WorkStructure 保持统一结构业务入口，内部 WorkStructure.Order 是共享有序列表组件，现役对象序号路径及新槽位均实际调用其连续性/插入/重排逻辑；WorkStructure.Slots 实现新的完整三层关系值、同作同层唯一挂接、父级真实内容对象、可空位置、局部绑定版本、最终实际差异及根可达目录。内部 slot ref 为 {:slot, kind, id}，实际内容 ref 为 {kind,id}，即使字面 UUID 相同也不可互换。新快照的内容对象不再含 seq/volume_id/chapter_id，slot 为唯一结构关系；对象自身设计字段保持。apply_slots/3 原子纯计算 reserve/attach/create_attach/detach/move_slot/move_attachment/swap_attachments/remove_slot，明确组合，失败不返回中间状态；返回 next/slot_changes/created_objects，供后续同一原作者裁决事务实际消费。binding_revision 仅在最终 owner/占用变化递增，新位置初始1，顺序变化及原子批次内无最终绑定变化不虚增，独立提交的占用 ABA 拒绝旧实际绑定。空父不假造子容器，根不可达子树不计正式阅读树且保留资产；空卷之前的章序未知通过 chapter_seq_complete 表达。归档占用快照不合法（现 dev 无归档；真实迁移若发现需核处置，不自动修复）。现 slot_binding 仅核局部结构前提，材料实际供应、祖先可达性/意图、邻接及内容版本由后续用例按真实依赖组合，不能代签完整候选资格。

实际验证：新增 work_structure_test.exs 11 个直接场景（交换卷保持全部子对象、六空位乱序填充无假章、空父/编号资格、位置与挂接分别移动、跨章场移位、脱挂重挂、无关编号与 ABA、真实最终差异、非法组合原子拒绝、slot/object 同字面ID区分、非法快照）；加现 core_domain/outline/prose_revision/request_ir/work_archive_directory，最终 60 项/0失败（seed 996289），严格编译、格式、xref compile-connected 0环、arch_check、git diff --check 通过。不启动 Repo、不建数据库/worktree、不迁移，不调用模型/桌面，原 dev inode/size/mtime 不变，无WAL/SHM。此为新的纯领域逻辑及原有定向回归，不是生产 slot 读写验收，先前7项 DB/107项前端和原生证据不代签新版。**当前尚未添加自动执行的数据库 migration、三类物理关系 schema、propose_structure 工具或新版实际目录消费者**；旧生产对象seq接口只作为本次完整切换前尚在消费的现役路径，非长期兼容设计，不合并为两套writer，不用旧对象ID伪造slot。下一步 CP1-A② 统一完成强类型关系的持久化、迁移代码及实际读取/采纳入口的协同切换，验证前不执行真实作者数据库迁移；迁移接线后退役旧字段/写入和旧入口，CP1-B/CP2–4 原义务保留。未 commit/push。

**CP1-A② 持久关系与迁移实现检查点（2026-12-09，HEAD 47fbc490 + WIP）**：现 Ecto VolumeSlot/ChapterSlot/SceneSlot 三个强类型 schema，原 WorkStructureRepo 新 slot_snapshot/slot_directory/apply_slots 组合内部 SlotStore 与同一 WorkStructure 领域计划；实际查询按 work_id 取真实对象及实际 slot 行，不含旧结构字段，不用现旧seq伪造身份，统一 map 归一。新写入口要求外层事务，重读实际结构和预期绑定、计算最终差异，创建真实内容对象后写关系；删除只删槽位，排序/换挂先释放受影响的临时未占号和原占用，再写实际最终关系，临时更新不增加业务绑定版本。写入后回读核实际全体归一快照和预期一致，任一失败调用原事务回滚。旧对象写路径仍由现役大纲/正文消费者调用，本轮没有把新写口暴露为第二套已启用机制；待真实工具、采纳、阅读、档案、搜索、摘要等一起切换后删除旧写口、字段及重复消费。新内容插入明确列出已有内容表保留字段，不写旧seq/parent；未知对象字段拒绝，已存在资产不被重写。

真实一次性 Ecto migration 源暂存 apps/novel_persistence/priv/repo/b93_structure_slot_cutover.exs（不在自动执行 migrations 目录；只保留此一份源码，切换完成后移入实际迁移目录并同步测试入口）。迁移 up/0 要求实际事务及 FK on；纯 plan/2 先核旧卷/章/场真实归属、连续顺序和工作范围，现归档或非法旧关系不擅自修复；每个已有对象一对一分配 slot_id（不造空章/空场），复用实际 SlotStore 行映射。12条DDL包含三个父内容复合唯一索引、三个强类型表及六个序号/挂接唯一索引，FK RESTRICT、正数 CHECK；回填后对账真实对象及槽位，核 FK，退役四个旧排序索引和五个旧结构列，保留原设计/正文/历史字段；前后对卷章场稿全部保留列做有界键集分页摘要校验，再核实际投影及 FK，任一步异常应由实际 Ecto DDL 事务回滚。未执行 up/0，不新增数据库、临时副本或自动启动迁移；down 不将新空槽强行压回旧编号结构。SQLite adapter 声明支持 DDL 事务；真正运行时约束、DDL/数据失败回滚仍待实际验收，不能以生成SQL、编译或纯计划替代。

实际验证：新增 structure_slot_store_test.exs 五项（真实类型行映射、新对象先于挂接、换卷释放占用、跨父移动释放排序、脱挂删除只删关系、无效额外字段/无变化不写），structure_slot_cutover_test.exs 两项（直接调用待切换的迁移 plan、保持旧真实层级且不补造、非法旧关系拒绝）；加原定向回归最终 67/67，seed60976，无Repo启动。原 dev immutable/query_only 读取真实元数据输入上述生产迁移 plan（不是另写 SQL 模拟迁移）：7作品、5卷、45章、31场、81个独立占用位置，真实原对象/归属/全书顺序及45章正文 hash 一致，binding_revision 初始1、slot ID在类型域内唯一，quick_check=ok，schema_version=166、三槽位表仍不存在、无 view/trigger 依赖、旧索引核对一致、foreign_key_check原库0。原 dev inode/size/mtime 不变，无WAL/SHM/journal，无作者数据写入、模型/桌面启动或 commit/push。严格编译/格式/xref0环/arch_check/git diff --check 通过。下一步直接完成新 propose_structure/明确结构组合的 prose/outline 及现作者裁决、真实读投影的协同切换，随后移入真实迁移入口；真实数据迁移、库内物理约束及回滚须获具体授权后验收，B91 及 CP1-B/CP2–4 原义务保持，不因本检查点宣称功能已交付。

**CP1-A② 新结构消费者实施检查点（2026-12-09，HEAD 47fbc490 + WIP）**：现 StructureProposal 消费已有 WorkStructure 三层能力，归一封闭操作（reserve/attach/create_attach/detach/move_slot/move_attachment/swap_attachments/remove_slot），局部 as 引用只在同一明确候选内使用，APP 在持久化前分配 slot/object UUID，保存 structure-candidate/v1 的规范化操作、实际局部 basis、拟议 slot before/after 及新对象 ref/预览；重放不重新分配身份、不按序号绑定。填空使用真实 slot 的 owner/object/binding_revision 及实际祖先挂接关系，独立候选不依赖全书版本，前方插入导致显示号变化不单独作废；占用 ABA、父级脱挂/换挂导致真实祖先关系变化则拒绝陈旧候选；影响排序的操作核实际相关 owner 的槽位顺序，不把新顺序自动解释为原授权。预览及回执由真实计划计算，拟议身份只在 proposal_receipt 中供给，不冒充已建立正式材料。当前结构预览为实际局部位置及占用变化，全面当前阅读树和被动派生章号的作者可见投影仍随 CP1-B 切换。

Application StructureMaterial 将 WorkStructureRepo.slot_snapshot 的真实同源关系投影到原 WorkArchiveService 分页与版本机制（structure facet，完整目录或指定真实对象/槽位，区分根可达、实际空位和脱挂资产，目标不存在明确 unavailable），StructureTool 提供 propose_structure/v1 schema、实际准备与材料资格核定。ArchiveReadBasis 从旧 OutlineTool 提取同一实际已供应页覆盖逻辑并由两者消费；无实际完整结构读取、其他选择器/作品、过期版本、部分覆盖不能生成结构候选。现 AgentTools.execute 新 dispatch、真实 observation/selector/version 及 proposal receipt 已接线；为避免旧库和未完成消费者切换时误启用，现 AgentTools.specs 仍为旧目录，未发布 read_archive/v4 的 structure facet 或 propose_structure/v1，只有实际 RequestIR 已声明对应工具契约才进入新分支，非长期运行开关。register_author_content 不可绕过结构提案边界。Persistence 现 AdoptionRepository 原动作资格与 adopt_effect 分派包含 structure，WorkStructureRepo.adopt_structure 在同一已有决议事务内重读真实槽位、重放及局部基线、共用实际 SlotStore 写计划与回读核定，提交结构效果沿原 adopted_effect/Interaction，不另建采纳账。AdoptionCards/显示词典/实际 wire schema 接通 structure-candidate/v1 的应用预览及已采纳实际效果，机器身份不作为正文展示。

验证：新增 structure_tool_test.exs 六项直接用真实产品模块、真实分页和 RequestIR/Observation 构造材料（多层局部身份一次分配与重放、完整读取资格、独立空位乱序填充/无关改号与ABA/父级脱挂、真实顺序冲突、脱挂资产读取、未声明工具拒绝旧库访问），后端定向73/73（seed885189），严格编译、架构检查及 xref0环；前端首次 lint 发现 adopted_effect 未明确类型，补实际 nullable record wire schema 后 typecheck/lint/14文件108/108 通过，新增真实候选预览与已采纳实际效果消费反例。以上不是已执行真实 provider/新库写入或原生验收；原 dev 文件身份/大小/mtime不变、无WAL/SHM，未执行DDL/迁移/建DB/worktree/实模/桌面、未提交推送。当前新读/写及采纳分支已编码但未发布为现役模型目录；旧 outline/prose、读目录/正文/搜索/摘要/导出仍直接消费对象seq/parent。下一步直接切换这些实际消费者、同步更新 Schema/测试/现候选工具协议，完成单一实际权威后移入真实迁移入口并发布新工具；不留双 writer、长期兼容或伪造身份。物理约束、真实事务、完整迁移及Tauri/实模仍待验收和相应数据资源授权。

**CP1-B 核心读取消费者切换检查点（2026-12-09，HEAD 47fbc490 + WIP）**：ReadingProjectionRepo 的现役 toc/chapter_content/chapter_directory 已直接消费 WorkStructureRepo.slot_snapshot 与 WorkStructure.slot_directory，删除卷章场旧 seq/parent 的独立正文查询和 unassigned 虚构分组。统一 snapshot 在同一读取事务取得真实可达卷章场位置、真实对象及各已挂接场最新 accepted draft、摘要候选；project 为该真实生产读取的确定性投影，按实际槽位顺序拼合正文及来源 hash，定点真实章读取仅取该章实际场/稿，即使脱挂也可按真实对象 ID 读而不虚构当前章号。完整目录含真实空卷/空章位置、独立 slot_ref/可空内容 id、占用、章号资格、空卷章数未知；场位置与实际已挂接 scenes 分责；摘要只使用当前正文 source_hash 匹配的实际已采纳摘要。ProseSearchRepo 的现役来源计算和索引行已复用同一 snapshot/正文及实际位置资格，删除旧场父级/章号 join；ChapterSummaryRepo.chapters_missing_summary 复用同一当前正文/摘要事实，旧版本摘要不阻当前断供扫描。ExportService 改为一次同源快照，不再逐章分次读取或以读取失败冒充空正文；ExportDocument 按实际挂接对象导出、位置名称分离，不将空位算作内容对象。WorkArchiveService.chapters 投影真实槽位，AgentTools 读取/检索回执携实际位置资格、真实正文版本，旧数字读取只解析当前确知且已挂接的实际章，不能对未知编号或空位置编造 ID。现 ArchiveDrawer 展示空位置并禁空位正文跳转，ReadingScreen/normalizeReadingToc 只读取实际挂接对象；现 TOC wire id 可空、真实位置 label 与标题分开。

新增 reading_slot_projection_test 两项直接验证实际产品投影、检索来源、摘要扫描和导出：实际空卷/章/场、全书号未知、跨章移动场后原稿 ID 不变而两章正文/hash/摘要资格/检索源同步变化、脱挂子树不参与阅读/检索/导出；原目录测试退役虚构 unassigned 分组、改验明确空槽，导出测试数据补真实卷 ID。最终定向75/75（seed196072），严格编译、xref0环、arch_check、前端typecheck/lint/14文件108/108、git diff --check通过。上述为真实产品代码和纯投影回归，不是实际新物理数据库运行、搜索索引写入、端到端导出文件或原生验收。原 dev inode/size/mtime 未变、无WAL/SHM，不建数据库/worktree，不执行迁移或实模/桌面，未commit/push。

**当前协调切换尚未结束，不能启动本工作树应用进行正常创作**：新读取代码需要实际槽位表，原数据库仍无三表，暂存 migration 未进入自动执行路径，新工具目录也未激活。实际剩余：WorkArchiveRepo.outline_snapshot/Outline/OutlineProposal/OutlineRepository 的旧对象排序结构、propose_prose/AdoptionRepository 的正文新章/默认场独立写入及候选身份/依赖、作品统计及剩余位置/材料消费者；下一步直接替换这些真实入口并退役旧 WorkStructure/WorkStructureRepo 对象序号 API 和 Schema 字段、对照现有集成测试与历史记录资格，完成全部生产读写同一事实源后协同激活 migration/tool 目录。完整物理迁移、运行约束、真实事务回滚、实际 provider 及 Tauri 仍需明确资源授权与验收，不以本阶段纯回归代签。B91 独立连续候选及原作者阅读位置要求保持。

**CP1-A② 大纲/正文写入协调切换检查点（2026-12-09，HEAD 47fbc490 + WIP）**：OutlineProposal/OutlineTool/OutlineRepository 改为 outline-candidate/v4、propose_outline/v4，独立对象设计按稳定卷蓝图/章身份修改，纯设计不建立结构位置；需要实际结构时组合相同 StructureProposal 的 operations，候选内 local_ref 解析为已分配真实拟议 ID。大纲读取基线与结构材料基线分开核资格，重放先校验原设计版本，再按实际局部结构基线重算，采纳在同一作者裁决事务内实施结构及设计。rename_object 作为同一封闭操作中的对象属性变更，基线按原名，保持 slot 绑定与位置顺序；实际效果区别对象改名和槽位操作。WorkArchiveRepo.outline_snapshot 使用同一 slot_snapshot 与作品规划事实。ProseCreation/ProseCreationTool 改为 prose-candidate/v2、propose_prose/v2、register_author_content/v3：create 明确 chapter_ref/scene_ref，或组合 reserve/create_attach 明确拟建章/场；APP 持久候选前分配拟议 ID，回执提供拟议引用而不冒充已采纳对象。已有章核当前读取版本、实际 observation_refs、正文基线和指定场未有采纳稿，新章无旧正文基线但须有效结构候选，采纳重放同一结构操作、核真实祖先挂接、再将正文写入明确场。既有稳定身份/正文版本的修订仍按原 read/replace 语义执行；去掉数字创建、隐式默认场与旧 prose create 采纳资格，旧候选留历史可见及实际舍弃动作，不迁造新身份。候选卡将组合结构预览/实际采纳效果与可编辑正文分开，历史 v2/v3 大纲保留原预览，缺少当前契约的待采纳旧候选须重提。退役 WorkStructure 旧对象序号算法、WorkStructureRepo 旧独立 apply/persist，Volume/Chapter/Scene 生产 schema 的旧 seq/parent 字段，尚未删除物理数据库中的旧列。

本次最终无库定向77/77（seed315449）、严格编译、xref compile-connected 0环、arch_check、前端typecheck/lint/14文件109/109、git diff --check 通过。反例包含12章结构组合、纯设计不建结构、脱挂对象设计、移动及改名分别保持正确身份、独立预留章槽位的正文候选逆序重放、已占用/旧数字候选拒绝、组合预览与原作者正文分别展示。此为代码层直接验证，不是实际数据库/实模采纳证据。dev inode/size/mtime 不变且无WAL/SHM，未执行迁移、未创建数据库/worktree、未启动应用或真实模型，未commit/push。

当前尚须切换作品统计和共同创作位置等其余消费者，迁移旧契约真实集成测试夹具及原验收断言，并协调启用 structure/read_archive 新工具目录与物理 migration；现 migration 仍暂存，旧开发库无三槽位表，不得用当前工作树启动正常创作。先审查并验证物理迁移/事务回滚方案，取得具体数据迁移授权再执行；全量数据库、B91 连续多候选实际场景（含前置拟议位置依赖）、CP2–4 作者与模型共同位置及原生桌面验收仍未完成。

**CP1-B / CP2 前置：统计、相对位置与工具目录切换检查点（2026-12-09，HEAD 47fbc490 + WIP）**：ReadingProjectionRepo 共享 current_drafts_query，按实际场身份、已采纳状态及 revision/updated_at/id 排序窗口取当前稿，正文读取与位置元数据使用同一查询；position_snapshot 在同次读事务内获取实际槽位目录与当前稿 id/revision/非空标记，不为位置计算将正文全文或历史稿传入应用层。project_positions 派生已知场位置、挂接及有正文覆盖，不以有效字数或结构 status 推断章完成。WorkArchiveRepo.stats 从同一可达正文投影统计当前字数、已挂接卷章、已知位置与空位置、未知空卷、有正文章及当前稿数；drafts_total 仍指全作品稿件资产数，words_today 指 UTC 当日建立且目前处于可达正文中的稿件字数，不冒称今日净增。SessionHistory 最小底座使用实际统计，writing_coordinate 明确未绑定，不从 TOC 尾卷或历史标题猜目标。旧 WritingCoordinate（只剩旧纯测试消费者）、current_writing_coordinate/toc_fallback、get_writing_coordinate 频道及前端查询已退役，保留历史 TurnResult 的只读记录形态，不以历史代签当轮目标；工作台暂只显示实际作品范围。

read_archive/v4 的实际 AgentTools.specs 已包含 structure 和 propose_structure/v1；chapters 是同一位置事实源的正文覆盖进度投影而非结构写入依据或第二目录，outline 独立设计读取。chapters 可按真实 chapter/slot_ref 定点读取完整目录计算的前方空章/已挂接无正文、有正文前后文、最近实际前后位置和空卷未知范围；不存在/脱挂的目标不伪造可达位置。target_ref/分页/version 沿原 Observation 机制，结构材料与位置进度各自按实际读源重核。该读取不是已绑定作者目标或已读正文证明；当前尚未完成真正生成前的 Run goal/目标及 UI 同源绑定、改目标/恢复和文学材料依赖，不以本读口代签 CP2/CP3。新工具目录已在源码统一启用，应用未启动、未发实际 provider 请求，数据库迁移仍未激活。

证据：严格编译、88项无库直接测试（seed148874）、xref compile-connected 0环、arch_check、前端typecheck/lint/14文件109项、git diff --check通过。新增统计/位置元数据测试保留脱挂资产并排除其当前统计，验证已知空位置、部分场覆盖与未知卷；定点相对位置读取验证前方缺口和已有后文、错ref拒绝及版本变化。扩入实际 SessionHistoryTest，按新搜索 source_refs/位置资格更新滞后 fixture；废弃旧 Planner 坐标派生测试，未降低有效身份与版本断言。现 dev immutable/query_only 只读 SQL 的窗口选稿及 Unicode whitespace 非空判定与独立旧排序/去重结果31/31一致，quick_check=ok，三槽位表仍为0；此为 SQL 语义核验而非实际 Ecto 新表查询、FK、事务或迁移验收。未建DB/worktree、未执行DDL/迁移、未写作者数据、未启动应用/模型、未commit/push。

下一步聚焦旧DB集成夹具及断言（实际旧 outline_integration、adoption_repository/service、authoring_agent、prose_search、export、archive、workspace_channel 等仍有旧参数/对象字段，逐项核实际义务后迁移，负例不删），复核物理迁移回滚/实际启动路径及资源授权；不再增加新底层组件或用无库通过代签真实数据库。完成迁移及实际原子裁决后继续 CP2–4，包括 B91 未采纳前置拟建位置的真实依赖、多候选连续交付及作者共同目标感知。工作树未迁移前不得正常启动创作。

**迁移前 Review 复核与历史包袱处置（2026-12-09，HEAD 47fbc490 + WIP）**：作者明确“核查吧，历史包袱太重，就要丢弃”。以 AGENTS 研发阶段代码必要性收敛、project-operating-profile 的 system_refactoring/development/everReleased=false、无内部/公共 API 兼容承诺及 userData=preserve 为依据。保留已确认产品行为、真实作者数据、裁决和有效历史证据，不复活已经退出的旧 Planner/坐标/章号写入/兼容适配器，不将历史测试 PASS 当成新模型验收义务的实现方式。真实旧记录只读保留、重新提出或舍弃；当前 dev 只读候选去重计数存在 13 份无版本待采纳 create、2 份旧 replace、2 份无版本待采纳 outline，均不猜造新身份、不自动迁移为可执行候选、不擅自删除或改写。建议所有新正文模式采用同一当前版本准入而非长期维持无版本旧修订执行；历史候选的阅读和真实裁决与新版执行资格分开，通用历史内容展示优先于逐版协议还原；具体历史数据处置另获授权。

| Review | 保留的当前业务义务与收敛方向（本轮复核建议，未宣称全部实现） |
|---|---|
| REV-01 | B91 阶段2/5 的同一 Run 独立及时交付、连续至12章、不等正文采纳、不偷写 canon 是当前义务；原每章按数字创建不是。无预留时两个独立尾部 reserve 候选，第一个重放后第二个 structure_basis_stale；第二个直接引用未成立前置槽位 invalid_structure_position（实际纯函数复现）。另用实际 WorkStructure/StructureProposal 预留10个真实空章位，各自生成独立章/场组合候选，全部逆序重放成功（10/10章、10/10场，零数据库/模型）。因此不建逐章候选依赖链、通用图/调度/虚拟平行目录。推荐针对明确连续范围形成一份实际结构预留提案（已存在位置直接用），各正文候选可按已真实供应的不同拟建槽位独立交付；不要求先采纳结构才能生成，采纳正文前只核共同结构前提已成立及目标实际绑定，未成立不写。拟建引用只沿原真实候选回执/持久候选/作者裁决核资格；无额外自动预留/采纳、不得猜 ID，不复用旧数字创建。单个新章可用原明确结构+正文组合。详细机制需独立反例及实际消费者验证，不恢复旧执行协议。 |
| REV-02 | 目标位置/前后文/所用正文来源必须是真实依赖。纯反例中目标章号2→3、实际相对位置源版本改变，而 ProseCreation.current_base/verify_target 返回 ok，证明现阶段目标绑定不覆盖相关位置材料；不证明每次重排都应拒绝。保留稳定槽位身份和局部实际依赖核定，不引入全局目录版本一变即拒绝、全量历史观察依赖或通用失效引擎。由当前 Run goal 与实际供应、确有依赖的来源确定必要基线，变化影响作者明确目标或已用材料时重核；无关被动改号允许。 |
| REV-03 | 真实作者原文保护是当前义务（B91 实际种子登记），旧 AuthorContentRegistration/多阶段寻源实现不在现生产树，不复活整套历史实现。AgentTools.exec_register_author_content 无作者来源也返回 ok/author_verbatim（实际纯调用复现，旧基线也存在），目前该标签无其它生产消费者。建议当前真实 RequestIR 已供应作者消息及 InteractionRepo.author_submission 的 work/session/turn 身份复用，明确原文来源/范围并验证或直接复制原字节；无资格不声称原文，结构化提炼走正常候选。清理仅自我声明 origin 的旧路径，不凭提示词、泛化历史来源表或额外流程保证。 |
| REV-04 | 当前自动摘要维护由 AdoptionService 的 :prose 成功效果触发，真实场移动改变两章正文时只会失去旧摘要资格，不会触发新摘要维护。保留当前有价值的版本合格摘要和原有维护能力，仅依据实际提交前后受影响正文及现 source_hash 复用原维护，已无正文不冒称摘要有效；不加全书缺摘要扫描/新维护调度框架。已删除 ChapterSummaryRepo.current_accepted/current_material/list_recent_accepted/chapters_missing_summary/missing_from_projection 五个无生产调用接口及专属断言；真实 ReadingProjectionRepo 当前正文/摘要版本匹配与 replace_if_current 状态矩阵/事务保留。旧测试改用直接持久状态或当前正文投影，不留测试专用生产 getter。 |
| REV-05 | 真实共同创作目标仍为 B93 CP2/3，现 writing_coordinate=nil、Run goal 只含文本/版本，作者侧暂只显示作品范围。复用现 goal/RequestIR/活动状态及已核真实 slot/object，不复活 WritingCoordinate 或独立坐标中心、不默认增加判断轮/确认。 |
| REV-06 | 作者已采纳结果消费实际 adopted_effect；组合大纲卡仍返回生成时 preview。使用同一当前候选/已采纳效果展示合同，旧 payload 特殊解释仅在真实历史阅读需要时最小保留，不让旧候选执行，不造逐版展示框架。 |
| 补充（初始供给） | SessionHistory.minimal_base_messages 每次新 Run 调 WorkArchiveService.stats→ReadingProjectionRepo.snapshot 读取当前全书正文及摘要，只为统计。最小可信底座不应因新统一读投影演变为强制整书 IO。建议初始只供必要作品信息、真实已绑定目标/必要轻量结构统计，字数等通过实际 stats 按需读；不新建缓存表、统计引擎或全书 preload，清理旧 nil 坐标占位。 |

验证及边界：本轮五个旧摘要接口生产引用归零，原正文/场移动摘要资格测试保留直接 hash、旧摘要不得供应和当前有效摘要断言；严格编译、无库 88/88（seed781819）、xref0环、arch_check、git diff --check 通过。两个修改的旧 DB 集成测试仅加载定义、未执行；首次定义加载未引入 Provider.Stub support，产生其缺失警告，不作为集成通过证据。真实开发库只读元数据/旧候选计数，无 DDL/新建 DB/worktree/作者数据写入/桌面/模型、未 commit/push。其它 REV 仍是待实施复核建议，不代签。下一步先按当前产品效果修复 REV，逐项重建仍有效的直接集成用例（不是逐行迁移旧协议 fixture），去掉旧测试专属实现/注册，核当前目标与作者裁决、统一实际读写和最低必要供给。真实迁移仍不放行，需先通过当前门禁再取得具体授权执行真实迁移/失败回滚/原生验收。不得以清理历史为由删除真实作者作品或放弃已确认产品行为。

**Review 修复检查点（2026-12-09，HEAD 47fbc490 + WIP）**：作者确认功能是功能、实现是实现；保留连续交付、原文保全、真实裁决等产品义务，旧实现/旧协议/无效测试可彻底替换。REV-01 不建逐章候选依赖链：现 propose_prose/v2 create 可指定真实待采纳 structure 候选 reservation_ref，复用 SessionHistory.proposal_receipts 提取本次实际供应的规范来源（原裁决供给也共同消费）、AdoptionRepository.structure_candidate 及原唯一记录投影；核同作同会话、真实 source turn/tool call、原提案身份和实际供应结构差异。只对已交付预留提案作瞬时领域重放，不将其写入或供应为正式目录；正文只组合该提案中一个明确拟建空章位置及其新章/场，其他现有位置/owner 关系无授权。持久正文候选记录共同 reservation_ref 与真实 observation ref，原 WorkStructure 仍唯一结构机制。作者采纳时在同一 immediate 事务先核真实共同结构候选已 ACCEPTED，再用当前实际 slot 绑定和祖先路径、原正文基线重放；不自动采纳前置、不等待其他正文。若提案已裁决，读取实际结构后普通创建；已舍弃则重提。现候选卡及动作失败提示说明共同结构前提，不泄露机器ID。无新表、虚假正式位置或通用依赖图。

直接反例通过：从仅有一卷和两个空章位的合成结构值，生成一份预留10空位结构提案，真实产品 RequestIR 选择并供给其规范工具回执（测试输入为合成，不是实际 provider 调用），同一未变实际结构生成10份正文 payload，各章/场身份不同，未成立时重放失败，共同结构重放后十份逆序重放皆合法，原两空位仍空；缺回执、错误调用来源、舍弃、引用非本提案旧空位拒绝。此证应用准备及领域重放，不代签真实持久候选来源和作者事务、实际模型及Tauri。实际 accepted 守卫已编码，尚待迁移后DB测试。REV-06：OutlineRepository 保存当前重放计算的实际采纳 preview，现候选卡优先显示 adopted_effect.preview，而非旧拟议效果；旧记录只读仍展示原文，不新增历史执行适配。补充初始供给：SessionHistory.minimal_base_messages 删除 WorkArchiveService.stats 全书读取及无消费者 nil writing_coordinate，实际作品基本身份由 profile 提供，统计和位置材料按需读，不新增缓存/统计引擎；当前目标绑定另属 REV-05。

本轮严格编译、89项无库直接测试（seed658675）、xref0环、arch_check、前端typecheck/lint/14文件110项、git diff --check通过；原库未改、无WAL/SHM，未建数据库/worktree、未执行迁移/DDL/真实模型/桌面、未commit/push。继续 REV-02 真实位置/材料依赖与 REV-05 当前目标同源（不全书版本防御），REV-03 真实作者原文来源，REV-04 按实际受影响章节维护摘要；删除旧协议测试专属实现，重建有效业务直接集成场景。物理迁移仍不放行，不以89/110代签真实数据库采纳及B91连续创作。

**REV-02/05 目标与位置资格纵切检查点（2026-12-09，HEAD 47fbc490 + WIP）**：AuthoringAgent 现将实际作者 goal_text/version/source_ref 放入 run_scope/RequestIR，开始绑定实际作者输入，steer 替换来源与版本并清空旧拟写目标。现 read_archive/v4 chapters 的实际定点读取支持显式 for_operation=propose_prose，若明确按全书章号指定可附 expected_chapter_seq；仅当前作品完整实际位置材料且当前 goal 合法时产生 creation_target 观察，不把普通浏览、未成立拟议位置、未完整读取或作者未采纳内容当作正式目标。SessionHistory 从当前 Run/goal 的最新真实规范观察及本次实际已供应且合格观察派生拟写目标，最新目标失格时不回退较早目标；AuthoringAgent 在现 request_preparation 回调沿当前 worker owner 同步更新运行状态，工作台只在当前作品/会话且运行中、目标版本一致时显示拟写位置与名称，不展示机器ID或冒称作者确认。没有新增独立坐标对象、表、强制判断轮。

REV-02：原 ReadingProjectionService.relative_position 算法移入同一 ReadingProjectionRepo 事实 owner，定点章节位置页实际供应 position_basis（稳定目标及所属卷、实际相邻位置、最近有正文前后章、未知卷及正文覆盖），不把全书章号或全目录版本作为所有候选失效条件；明确章号约束则另核实际完整章号。AgentTools.bind_prose_position 从真实 RequestIR 中完整合格定点观察匹配候选实际 chapter/slot，显式 position_observation_ref 只能取当前 goal 的实际目标观察，应用保存局部依据及来源；候选准备时和原 AdoptionRepository immediate 事务实际写入前复用同一位置快照核定，不事后生成假材料，不重放全书正文。明确相关前后关系变化拒绝，远处插空导致被动改号而相邻与文学上下文稳定时可通过；明确 ordinal 已变化则拒绝。无实际位置观察时正常候选仍不强制新读取，拟建共同结构前置沿 REV-01；目前该机制只覆盖实际供应的定点位置材料，不代签任意已用正文/设计/人物/记忆材料的完整依赖，也不把模型未显式绑定位置当成已完成非线性目标。后续核实际材料依赖的最小闭环、同一 Run 多目标/steer/恢复及实际 provider preflight/Tauri 证据。

验证：新增直接产品测试使用实际 position_page/archive_observation/RequestIR.select_supply/SessionHistory/AgentTools 和 ReadingProjectionRepo 验证目标真实来源、普通读取无目标、错误章号/错目标拒绝、相关前后章移位失效、无关被动改号保留、明确数字约束失效、观察撤销及目标版本替换。初次回归发现重构丢失 unknown_facet 非重试资格，恢复原真实错误语义后 90/90（seed485618）、严格编译、xref0环、arch_check、前端typecheck/lint/14文件110/110、git diff --check通过。未执行真实 DB/DDL/迁移、实际 provider 或桌面；原开发库保持不变，无新数据库/worktree、未commit/push。下一步完成剩余实际材料依赖、REV-03 原文字节资格、REV-04 按实际受影响章维护，以及当前契约直接集成测试与真实迁移放行门禁。REV-02/05 尚非完整验收 PASS。

**REV-03/04 实施检查点（2026-12-09，HEAD 47fbc490 + WIP）**：遵循作者已确认的功能与实现分责，退役无实际作者来源的原文登记 v3，不恢复旧多阶段寻源/锁定流程。现 register_author_content/v4 由 AuthorContentTool 复用真实 RequestIR 实际供给、MessageCoverage.author_source 及现 InteractionRepo.author_submission，明确同作同会话 author_input:turn 来源；历史原文须由现 session_message_read 的真实完整连续原文页核得，目录命中、部分读取、助手引用/摘要不是作者来源。应用与真实已提交原消息字节对账后，AuthorLiteral 按明确 source_fields 选择原文（全文、保留原换行的行范围、唯一精确引文、明确字节区间），不自动剥离指令或识别标题，不接受 payload 直接提供正文/人物/设定等创作文本。明确多章原文可按各自范围登记，原始CRLF/空行/Unicode/首尾空白保持；人物名称及集合、书名等既有身份规范不偷偷裁剪，选择不合规范则要求正确范围。原内容与结构/分类/操作目标分别表达，正文继续走同一 create/append/replace_scope/replace_segments 提案及真实采纳；人物/设定/概况只登记实际选择字段，结构提炼走原普通提案。原文候选保存真实来源、消息hash、字段实际byte span及来源+明确目标请求的登记键，普通 propose 不得伪造该元数据。现实际候选投影与同一次闭合工具组已有候选共同复用相同登记键的 TENTATIVE/ACCEPTED/EDITED_ACCEPTED，不新建索引表或复制候选状态；已舍弃可重提。原作者裁决事务核原候选确切来源和原文字节后再接受/编辑，旧无证 origin 候选保留原件但不再按原文资格执行，只允许舍弃/重提。作者编辑内容与原候选分开保存，不把编辑后文本冒充原来源。世界设定正文采纳不再 trim 原内容。原工具的直接作者源选择是业务义务，旧全文限定及旧参数由本明确选段语义替代；不是按模型意图自动拆章，不声称所有自然语言首次理解都正确。真实历史原件、裁决仍保全。

REV-04：WorkStructureRepo.adopt_structure 返回同一裁决事务内实际已写并核对的前后结构/变化集，ReadingProjectionRepo.structure_effect/structure_summary_targets 复用正式正文投影及同一当前稿选择，从真实变动场位的前后 owner 得到受影响章，并按正文 source_hash 比较；只对正文发生变化、实际非空且没有该版本合格摘要的章产生 chapter_id/source_hash 摘要目标。改章号/移动卷章/移动空场/正文相同不调度；场跨章移动可同时影响两章，清空章不生成空摘要。原摘要作为对象资产按正文版本取资格，脱挂本身不重算。纯结构、组合大纲、普通正文都输出同一 summary_targets，AdoptionService 仅在原作者裁决真实提交成功后调用现 ChapterSummaryMaintenance；不复制 prose_text 到采纳效果，不增加全书扫描、调度器/表。现维护任务按实际受影响章和已提交 hash 定点重读当前正文，若旧版本、空正文或已有有效摘要则不消耗模型额度；生成后仍由原 replace_if_current 事务重核实际版本。摘要异步失败容忍保持原义务。本次不改原任务资源边界。

验证：新增 author_content_tool_test 4项（实际 RequestIR 原文资格、精确多章选择/字节、错误/歧义/越界/伪造来源、普通提案不能自报原文、结构化字段/局部替换、实际历史分页完整性）；ReadingSlotProjectionTest 1项（真实 WorkStructure 变化集、两章正文hash/摘要目标、已有当前摘要、移动空场/卷脱挂、清空源章）；SessionHistoryTest 1项（当前维护输入、陈旧/空白/已有效摘要不调用模型）。8项新增相关模块定向和累计96/96（seed853798）、严格编译、xref0环、arch_check、前端typecheck/lint/14文件110/110及 git diff --check 通过。尚未执行物理新表/迁移、真实原文登记和摘要采纳/调度事务、provider schema/实际模型语义及原生；源数据未改，未建DB/worktree、未commit/push。REV-03/04 代码及无库反例通过，不代签真实DB/模型验收。下一步核 REV-02 剩余实际采用文学材料依赖（避免全书版本锁或全量历史观察依赖）、REV-05 真实请求/作者目标及恢复，替换/删除旧集成测试（有效产品义务保留），迁移预检及事务/原生门禁。迁移仍不放行。

**读模型集成用例收敛检查点（2026-12-09，HEAD 47fbc490 + WIP）**：承接作者本轮六项要求：先理解现有对象概念、承接原设计、按完整职责设计解决问题而非针对报错特处、App 内继续模块化与组合、退役历史包袱、区分产品功能与实现。当前仍有价值的产品义务是同一实际结构与正文事实源下的导出、检索、位置/内容分离、来源版本资格和真实作者内容保全；不保留旧章/卷/场 seq/parent 写法作为测试夹具。已将 ExportServiceTest、ProseSearchRepoTest 的合成作品与卷章场准备切换到实际 WorkStructureRepo.apply_slots 组合，分别核导出跳过无对象位置且保留有对象未写章、真实章号与正文顺序；检索核实际改名/移动位置、新正文版本、跨作品隔离、脱挂时仍能按对象身份读取正文但不进入当前检索，重挂保持正文 hash。移除直接伪改旧章号及产品不采用的原地改稿夹具，不删除真实检索/导出能力断言、不增加生产专用测试接口或新机制。新建作品 fixture 仅在获准执行集成测试时运行。本轮独立执行既有 B93 无库定向回归96/96（seed191337），两个改写集成模块仅完成格式、源码加载、diff 检查，尚未执行数据库测试。保留其真实DB验收义务；开发库 inode/size/mtime 未变、单一原工作树、未迁移/未建库/未调用模型/未启动原生应用、未提交。仍按 B93 原迁移门禁完成剩余材料依赖、其他旧集成夹具与完整真实事务/桌面验收，不以本检查点代签。

**REV-02 文学材料依赖检查点（2026-12-09，HEAD 47fbc490 + WIP）**：承接 VS-00C §3.0.1.2 实际供应、VS-00J 局部位置及原唯一作者裁决事务，区分已读材料资格、候选采用依赖及写入目标资格。新增 Application.ProseMaterialBasis 只从本次实际已供应的 RequestIR 可用观察绑定明确的 observation_ref/source_ref；定点大纲复用 ArchiveReadBasis 完整连续页和 Outline.material 的现版本，不将目录、部分设计或历史摘要冒充已读；搜索只绑定选中的实际命中章，正文、人物、规则、伏笔及概况使用实际源条目的局部文学版本。Persistence.CreativeMaterialRepo 组合原 ReadingProjectionRepo、WorkArchiveRepo 和 Outline owner，复核所选真实材料，不另建版本表/依赖图/全书锁；人物与记忆查询复用原资格与投影并支持稳定ID定点查询。阅读材料版本不把被动章号变化当成正文变化；当前正文、设计、人物/规则等实际采用事实变化时拒绝陈旧候选，位置目标仍走原 position_basis。propose_prose/v3 要求明确 used_materials 数组（没有采用则空），应用绑定真实版本，候选持久 material_basis，准备及原 AdoptionRepository.immediate 裁决在任何正式写入前复核。原文登记从作者确切字节生成同一正文候选，显式空文学依赖；不冒充模型创作。作者失败反馈沿原工作台采纳状态提示，未自动重写、未转移候选。模型是否如实声明其语义上实际采用材料仍须真实请求/实模与人工审读验证，不把结构化声明当成模型思维证据。

验证：新增4项无库直接产品用例（选定真实搜索命中而非全部已读、无实际供给/异作/伪ref/stale 拒绝、实际长大纲连续页及目录反例、材料版本与被动章号分离、未声明不得进入存储）。首次100项回归发现原搜索夹具无实际source_hash且仍断言旧 source_refs；按真实命中补齐哈希和独立版本断言后100/100（seed605421），严格编译、xref0环、arch_check、前端typecheck/lint/14文件110/110通过。现 OutlineIntegrationTest 新增真实持久候选及采纳事务用例：未采用人物变化允许采纳，采用人物变化拒绝且原章和候选保持；只验证格式和源码加载，未执行DB。原 dev inode/size/mtime未变，未迁移/建库/建worktree/调用实模/启动Tauri，尚无当前原生界面截图和完整采纳证据。当前工作树为协调切换中的共享WIP，未commit/push。下一步核REV-05实际请求/目标恢复、旧集成用例的真实职责并完成迁移放行前Review；需具体授权后实际DB迁移、事务、B91连续交付与真实桌面验收，原任务完整义务不缩小。

**正文候选统一与应用内职责收敛检查点（2026-12-09，HEAD 47fbc490 + WIP）**：作者确认其它会话只读，继续唯一原主工作树，不把同项目观察会话作为并行写入风险。承接原迁移前 Review 中所有现役正文模式采用统一执行契约的决策。现 Domain.ProseCandidate 作为正式正文候选的统一版本 owner，create/append/replace_scope/replace_segments 均以 prose-candidate/v3、明确 material_basis、各自实际写入基线和读来源资格为准入；ProseCreation 只承担拟写场对象、结构组合及实际目标 plan，移除其独立外层候选版本；ProseRevision 保持原文精确来源、连续区间及替换规则。Application.ProseTool 接管既有 propose_prose/v3 工具 schema、create/revision 计划组合、局部位置、文学依赖及错误语义，AgentTools 只负责通用候选交付与创建拟议身份回执，不留旧实现转发/兼容链。修订计划保存实际本次供给且在当前作者回合可用、同作品/同正文 base_hash 的必要 read_chapter observation_refs；append 只需实际尾部原文，replace_scope 要完整覆盖，replace_segments 只要求实际选中区间，不全量绑定无关读取。原采纳入口消费同一现役资格，无版本或旧版本候选的 accept/edit_then_accept 不再可用，保留历史阅读与实际舍弃，不改历史记录，不自动重绑。前端只消费实际 available_actions，统一提示旧正文待采纳候选须重提或舍弃；不以版本字段自行增加按钮。真实采纳继续原单一事务、源版本、精确正文与实际目标复核；不新增表、第二写口或通用框架。最新契约见 VS-04，局部材料版本仍归 VS-00C，结构关系归 VS-00J。

验证：101/101 无库直接测试（seed513652，含全部现役修订模式、末页/完整页/局部区间资格、旧版本/缺读依据与缺 material_basis 拒绝；共享预留十份正式 v3 候选逆序组合仍通过），严格编译、xref0环、arch_check、全仓格式、git diff --check，前端 typecheck/lint/14文件110/110 通过。旧 AdoptionServiceTest 两条主 Agent 测试改为先真实读结构再明确组合创建，WorkArchiveServiceTest 读模型夹具改走同一实际结构事务与已采纳稿，AdoptionRepositoryTest/AdoptionTransactionTest 改用真实域计划、统一候选契约及现作者事务，实际 rollback 断言包括三层槽位，清理先解除强类型槽位关系再清理专属合成对象；持久边界夹具中的 observation refs 明确为模拟上游输入，不冒称真实模型读取。三个相关集成文件定义加载通过，未运行DB用例。原 dev 文件 inode/size/mtime 保持一致；未建DB/worktree、未迁移/实模/Tauri，前端仅源码与单元验证、无原生截图。当前仍是未激活迁移的协调切换，其他会话只读不是阻塞；未提交原因是仍有旧集成用例和实际迁移/事务放行义务，不能将源码门禁冒充完整可运行交付。下一步核剩余 OutlineIntegration/AuthoringAgent/WorkspaceChannel 现役义务及真实目标恢复、整体迁移前Review，获具体资源授权后进行真实DB事务、B91连续创作与Tauri验收。

**真实执行链、集成职责与迁移前核查检查点（2026-12-09，HEAD 91124466 + WIP）**：不再以其他只读会话作为提交阻塞。现 AuthoringAgentTest 的实际 provider 先读真实结构和所用人物，再按三层组合输入提出 prose-candidate/v3；局部修订采用实际正文片段 ref 与 read_chapter observation，取消/steer/独立问题反例使用本身合法但已失效的模型候选，不让旧输入不合法掩盖执行隔离缺陷。WorkspaceChannelTest 的完整创作/采纳/目录/阅读/导出流程复用实际结构读取及新候选，核拟议对象 ID 与实际采纳对象一致；新增实际活动 Run 的目标观察、socket 重连快照及 steer 清旧目标、再读新目标的同源集成场景。DataCase.initial_prose_args 集中既有首章合成输入，真实 provider 用例仍必须实际读结构；持久边界合成 fixture 明确为模拟上游资格，不冒称实模。OutlineIntegrationTest 退役旧 volumes/chapters 数字写入、对象 parent/seq 和旧 SQL 触发器，改用当前 propose_outline/v4 与 propose_prose/v3、真实选中 RequestIR 和实际分页；覆盖设计不创建虚假位置、独立晚章先采纳/空位后填、跨卷移动/改名/新章插入时既有对象及正文不改、十二章设计身份、设计版本冲突、chapter_slots 临时释放中途失败及结构和设计已写但裁决失败的实际事务回滚、原历史候选只读。独立事务合成数据清理先槽位后内容对象，未新增测试框架、生产测试入口或兼容路径。旧数字 create 仅保留明确拒绝反例；现 read_chapter 章号读取仍是合法的只读入口，不误删。

验证：严格编译、xref0环、arch_check、全仓格式、git diff --check 通过；无库回归101/101（seed464661），前端最近一次110/110且本轮未改前端。九个受影响 DB 集成测试文件仅加载定义（包括 OutlineIntegrationTest、AuthoringAgentTest、WorkspaceChannelTest），未运行其真实持久化或恢复断言。实际 dev 使用 SQLite immutable/read-only 连接 quick_check=ok，7 works/5 volumes/45 chapters/31 scenes/42 drafts，三新槽位表尚不存在，原文件 inode/size/mtime 不变；无 DDL、无建库/worktree、无实模或 Tauri 启动。工程规范的独立作者批准内容已提交 91124466；结构源码仍为协调切换未提交，不因其他只读会话而阻塞，而因物理迁移与当前事务门禁尚未执行；未 push。剩余必须核原任务正式空章纠错：现有结构提案组件可执行 detach/remove_slot，尚无 ArchiveDrawer/ReadingScreen 的确定性作者纠错入口，不以模型结构提案代签。按既有结构 owner、真实作者决定与原事务/读取投影组合完成该入口和独立反例，再核迁移放行；不把旧集成源码加载误标为真实事务 PASS。具体建库/真实作品迁移/实模资源授权仍依 AGENTS 约束。

**前端职责治理及确定性作者纠错纵切（2026-12-09，HEAD 91124466 + WIP）**：作者明确反馈前端重构硬编码污染。按 AGENTS 与 coding-standards/07 已有规则审核 B93 变更：候选卡不再按 schema_version 推断资格，只消费后端 available_actions；历史只读展示限定实际已知文案/字段，不按数组下标补造章号或展示任意 payload 机器字段。作者可见文案、错误转译归 copy.ts；移除 JSX 内联样式及已退役 writing-coordinate 查询刷新。目录/实际章场正文/概况/统计通信 DTO 与结构 occupancy 判别联合统一于 schemas.ts，socket 真实运行时校验后进入 Query，缺失事实不猜零、不为旧协议补字段；读取身份不串作品/章。阅读从同一现役目录派生实际章列表和正文查询，使用真实 scene/draft 身份与作者标题，不以旧 as_42/场景数字正则推断真实标题。后端现役 has_prose 取实际已采纳正文，区分未写章与空位置，不以字数为零当空章。确认 HEAD 旧后端与本次后端均 audit:nil、无现役 P1 短章/审计供给；退役阅读页旧 P1 分支、nil占位字段、独占样式文案和只测试历史模拟 DTO 的用例；保留真实阅读状态/字数/目录与独立审读业务义务。前端工程规范作为本 slice 真实门禁，不另建规则体系或测试的测试。

确定性空章纠错承接 VS-00J/VS-04/UI43：复用原未消费的 AuthorActionInput 作为实际直接动作契约，读取真实可达未写章交付 remove_empty_chapter，绑定真实 work/chapter/slot/owner/binding_revision；作者从档案确认移出，阅读面只读。前端不根据字数或标题授予权限，不生成 action ID 或假候选来源；确认弹窗复用现 Dialog/Button/copy，查询刷新中禁止确认，已不存在的动作需重新选择。原 author_action/AdoptionService/AdoptionRepository immediate 事务核实际同作会话与当前章/正文/挂接，组合 WorkStructureRepo.apply_slots 的 detach + remove_slot，章对象/章纲/场/稿/历史保留，后续位置由唯一领域组件派生。Interaction 沿原作者裁决写入口保存实际 direct correction，不制造 artifact/source_turn_ref，不产生新 Run；同一会话同一 action 重传返回原 decision_ref/receipt/effect，不同内容复用身份拒绝。现 SessionHistory 供给直接动作按真实 interaction ref 去重，候选仍按 artifact ref；沿既有提交通知刷新真实事实。无新表、额外事务、通用CRUD/删除引擎或前端第二目录。

验证：最新102/102无库（seed978843）含中间正式空章移除、原对象/场/其他正文 hash 保持、被写正文或陈旧绑定拒绝；前端14文件107/107，原110+数量因退役无生产消费者的旧审计/标题猜测用例合理下降，新增真实数据边界、服务端动作、缺失/异作拒绝、零字数正文不误判、同一动作实际提交用例。严格编译、xref0环、arch_check、全仓格式及 pnpm check/build 成功；生产包仍有 Vite 大 chunk/tauri core 动静态导入警告，未扩张无关打包治理。WorkspaceChannelTest 新增13章误建末章作者确定性纠错用例（前12章保持、脱挂资产/场保留、重复/改内容拒绝、无伪候选/模型调用、真实裁决供给及去重），仅定义加载未实际运行数据库断言；未以该用例代签事务或真实 Tauri 交互。真实作者数据未改，未建 DB/worktree/迁移/实模，暂存迁移仍未激活。源码切换仍处整体 review WIP，未新增 commit/push。本检查点不声称 B93 完成，下一步以完整协调切换、真实迁移及事务门禁、B91 连续语义与实际 Tauri 为准，具体资源/迁移事前授权仍不可跳过。

**前后端统一职责与迁移入口复核（2026-12-09，HEAD 91124466 + WIP）**：作者要求前后端统一处理且各守本身工程规范。按 AGENTS、01 constants/config、03 App内模块化、04 错误边界、07 frontend 核真实 producer/consumer；在 NovelPersistence 内将正文实际计划、稿件更新、结构组合、局部摘要效果由通用裁决仓储收敛到有独立真实职责的 ProseRepository，原 AdoptionRepository 唯一持有事务、候选共同前置与裁决回执。没有新 writer/事务或服务层；现 Structure/Outline/Prose 仍共用 WorkStructureRepo。新增纯领域 ProseText 是阅读/区间修订/导出已存在的正文非空与拼合业务规则的统一 owner，场间分隔符、实际非空来源（含 SQL 有界元数据）同源；阅读场与章供应真实 has_prose，搜索/统计/摘要资格消费现役章事实，前端仅按服务端事实选择阅读内容，不以 JS trim、字数或名称判定。真实 Unicode 空白与零有效字数正文的直接反例验证阅读、分页、检索源、导出、统计和前端保留源文本。原正文写入/修订的四模式、源材料、显式前置与作者裁决不改变。前端实际动作提交用现 schemas.ts 统一候选/直接结构命令的 wire 联合，socket 编码当前动作及实际作者编辑、核真实裁决回执，工作台组件只负责请求状态、可见反馈与导航，不再拼装 wire 或伪造另一类动作的身份。测试包含完整编辑内容原样提交、缺编辑不发送、直接动作无假候选来源。无新通用协议框架、历史兼容或前端事实账本。

迁移前实际只读证据：现有 SQLite adapter supports_ddl_transaction?=true、Exqlite 默认 foreign_keys:on；现 dev 旧卷章场列及对应四排序索引存在，未发现依赖被移除列的其他视图/触发器或索引，旧作品移除走状态更新；原 Ecto/Mix 启动路径 dev/test 不自动迁移，桌面 release 才按 runtime 配置 auto_migrate。DatabaseResource 继续绑定已存在路径（mode=rw，不隐式建库）。暂存迁移仍未进入自动目录，不擅自启动 Repo/应用或执行 DDL。只读 quick_check=ok、foreign_key_check 无输出、7 works/5 volumes/45 chapters/31 scenes/42 drafts，三新表仍未创建，旧库 inode/size/mtime 不变。实际迁移事务、约束、回滚、模型及真实原生仍待授权和执行，不能仅凭源码/只读 schema 代签。

验证：103/103 无库（seed411527，真实正文事实跨消费者场景新增），前端14文件108/108、pnpm check/build 成功，严格编译、xref0环、arch_check、全仓格式、git diff --check，9个受影响 DB 集成文件仅定义加载。仍有原 Vite 包体与重复动静态导入提示，不扩大无关治理。当前整套 B93 仍 WIP、未新增 commit/push。所有资源约束保持：不建 DB/worktree、不迁移或写真实作者数据、无实模或 Tauri 启动。下一步以实际迁移门禁与真实事务/产品验收为主，不再为局部实现独立造机制；实际运行授权与源码合格分别记录。

**实际迁移放行前只读预检与最小资源申请（2026-12-10，HEAD 91124466 + WIP）**：读取当前项目画像、AGENTS 资源硬约束、quality-gates §2.5、实际 Ecto/Exqlite 代码及现役迁移链。实际 dev schema_migrations 为44项，最新20261203000001；已存在正式迁移 20261208000001（会话整理 segment 的 parent_turn_ref 可空，当前库仍 NOT NULL，130条原 segments），B93 必须在它之后。安装的 Ecto Migrator 对每一条 migration 分别调用 repo.transaction，并在同一事务写 schema_migrations 版本；adapter supports_ddl_transaction?=true，Exqlite FK默认开启。不可声称两条 migration 之间整体原子；B93回滚不撤销先前已经提交的独立迁移。当前没有观测到 dev 文件打开者；不据此授权写入。

本轮实读旧库以 SQLite -readonly、mode=ro&immutable=1 完整读取结构及实际已采纳稿，调用现 B93StructureSlotCutover.plan、WorkStructure.validate、ReadingProjectionRepo.project；与独立按旧章/场父级与顺序、最新采纳稿排序及原文拼合的结果比较，7 works/5 volumes/45 chapters/31 scenes→81 slots，31份当前采纳稿，45/45章的全书序号、旧卷归属、真实场ID顺序和正文SHA-256一致。预检前后原文件SHA-256均为7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b，inode27741324/size12140544/mtime1796805593不变。只读 quick_check=ok；这是真实旧数据的域计划/阅读投影核验，不是实际DDL、Ecto事务或迁移结果。

真实迁移验证资源建议（待作者明确批准，不自行赋权）：现 TestDatabaseResource 明确拒绝 dev/stage 或 priv 内路径，根 mix aliases 拒绝创建/reset；完整数据库产品测试要求获批的临时库。现开发库含真实作者数据，不能用其演练有意失败的不可逆结构迁移，亦不能自行复制。申请**至多一份纯合成临时 SQLite 库**，准确路径 /Users/loong/workspace/novel/ai-novel-studio/tmp/b93-cutover-validation.sqlite3（已只读确认该路径及 WAL/SHM/journal 不存在）；不复制作者库，不建额外工作树。一次外层运行 owner 创建并经 NOVEL_DB_PATH 绑定该已存在物理文件，利用正式旧 migrations 到20261203000001与合成作品/卷章场/稿件/会话记录，顺序验证现会话整理迁移、B93实际 Ecto.Migrator.up（在隔离库内以正式待定版本20261210000001测试现暂存模块）。同一合成库先演练真实 DDL 中途失败（仅在合成旧schema上设置依赖待删列的索引，不加产品故障开关），核事务回滚后原表列/索引/数据/版本及新表均恢复，再清除该合成故障输入、执行实际正常迁移；核完整数据、外键、位置一致、前置版本与 B93 version 真实落账。通过后同库运行已准备的直接 DB 集成及根 mix check/完整后端门禁，不为单个用例另建库。前端仍走现 pnpm check/build；失败不得改小判据或伪造 PASS。实际测试与迁移执行进程全部退出、关闭连接后立即回收该准确路径及同源辅助文件，成功/失败/取消同样清理，保留最小日志及结果而非整库。若外层运行无法安全结束则如实阻塞并核资源，禁止自动创建第二份。

当前尚未获具体建库批准，未创建上述文件、未执行 DDL/迁移、未启动 Repo/模型/Tauri；暂存迁移未激活。真实开发库正式迁移（不复制、不改作者内容、在新库验证通过后申请具体执行范围）和实模预算及原生验收仍按原约束单独确认，不由本次合成库授权覆盖。B93 状态 doing；真实事务 gate blocked: database_resource_approval_required。当前工程代码证据103/103（最新seed477035）、前端108/108及构建通过，不重复执行无变更的快测。下一步只在批准后执行此最小资源方案，原 authoring_app 实际迁移与桌面验收不得提前宣布通过。

**首次获批实际迁移尝试及资源收口（2026-12-10）**：作者明确批准唯一临时库 tmp/b93-cutover-validation.sqlite3（纯合成，不复制真实作者数据）。一次受监督外层执行以 no-clobber 创建该库 inode=133837210，按已审批路径经 NOVEL_DB_PATH 和现 TestDatabaseResource 绑定。实际 Ecto 正常运行44条旧迁移至20261203000001（启动连接曾报一次 database is locked，但该阶段成功），以纯合成2作/2卷/3章/2场/4稿及一份会话运行记录验证20261208000001前置迁移，正式版本成功执行且原 segment 行的逻辑哈希保持、parent_turn_ref 已变为可空。随后在合成旧章表创建 b93_rollback_probe 索引，实际 Ecto.Migrator.up(20261210000001, B93StructureSlotCutover) 进入真实事务，已创建/回填三个槽位表并执行完整性检查，实际日志证明四个旧顺序索引 DROP 成功、chapters.volume_id DROP 成功，紧接 ALTER TABLE chapters DROP COLUMN seq 按独立预设的索引依赖失败（Exqlite.Error: error in index b93_rollback_probe after drop column: no such column: seq）。这是实际数据库 DDL 失败证据，不是纯模拟。

失败后的取证执行未完成：外部 sqlite3 -readonly .dump 返回 sql error: unable to open database file (14)，脚本按 set -e 退出（exit1）。因此未得到失败后逻辑快照/迁移记录/新表缺失的比对结果，**不能宣称已验证完整回滚**；正常B93迁移和完整后端测试也尚未执行。现 Ecto 源码支持逐条DDL事务与同事务版本写入，但不是实际回滚证据。取证失败根因未实测确定；WAL/recovery/连接关闭时序只是待证假设，不改产品配置或业务迁移以迎合取证脚本。下一次若获作者重新批准至多一份相同路径纯合成库，改用同一受控 Repo owner、pool_size与现配置一致（1），在外层 Ecto.Migrator.with_repo 生命周期内捕获精确预期 DDL 错误并重新读 schema/全部合成表/版本，比较独立前后逻辑签名，再移除合成索引、实际正常迁移及完整DB测试；不依赖异常VM退出后的另一个只读CLI连接，不为回滚验证增加产品钩子/新框架。实际原因若仍未知则保留为未知，不自动增加资源次数。

本次外层 EXIT 收口检查原 inode、无打开连接，删除获批主库与同源辅助文件；随后独立只读检查四个路径均不存在，原 dev SHA-256=7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b、inode/size/mtime 不变，仍只有原主工作树。此次批准的一次创建已消耗并回收，未自动创建第二份；未修改真实作者内容、未激活正式B93迁移、未 commit/push。迁移与真实事务 gate 仍 blocked，等待明确资源重新批准；当前状态保留 doing。

**回归产品目标，适度收敛迁移验证（2026-12-10）**：作者追问为什么要验证迁移，随后要求继续；按项目 development/system_refactoring、everReleased=false、无旧API兼容义务且 userData=preserve 的画像，明确迁移只是当前既有作者资产进入新结构的实现手段，不是独立产品功能或持续兼容承诺。上一轮专门制造DDL失败的投入不再继续；回滚取证失败事实和一次批准资源已回收的历史原件保留，**不改记为 PASS**。不再将证明 SQLite/Ecto 自身DDL回滚机制设为独立放行条件，不恢复已退役旧协议、双写或搭建新迁移框架。正常结构转换仍须使用现正式迁移事务、现有保全检查、准确的前置版本、确认实际作者内容/身份/顺序/已采纳稿及真实裁决历史保留；实际业务采纳/重排/纠错失败时原子性仍属于 CP1/CP4 当前产品不变量，不能因精简迁移专项删掉这些业务事务测试。

执行最短路径：使用至多一份明确批准的合成临时库（原准确路径 tmp/b93-cutover-validation.sqlite3；上一份已用完，不能自动补建）按正式 Ecto 旧迁移、前置20261208000001、正常 B93 结构切换顺序初始化；迁移连接显式遵守单连接规范。只核正常切换前后必要合成资产和实际新投影，在同一次受控 owner 内完成，随后在同一库运行现役完整后端产品测试，重点真实组合候选、独立跳章/补章、作者原文、裁决事务、13→12纠错、活动目标切换和重连；不再插入人工阻断DDL的索引、不另造测试框架/库副本。结束时及时关闭连接并回收实际合成库及辅助文件。成功后按作者具体授权执行现有开发库正常切换及保全核对，复用 dev 中明确隔离的真实桌面作品/会话，不以浏览器替代 Tauri、不把旧 B91 运行证据冒认为新结构模型验收。当前已确认原 dev 只读预检 81位置/45章原文及身份顺序一致，原文件 SHA 不变；本轮未新建库、未运行迁移、未启动应用/实模。测试资源、实际作品数据与模型预算仍分别遵循原授权边界。B93 保持 doing，真实产品集成未代签；优先完成产品，不无依据新增其他业务机制。

**正常产品集成初始化尝试及迁移/Sandbox 边界纠正（2026-12-10）**：作者第二次明确批准原 tmp/b93-cutover-validation.sqlite3 一份纯合成库，专用于正常初始化及完整业务集成，不做DDL故障实验。外层实际以 no-clobber 创建 inode=133839282，绑定 NOVEL_DB_PATH；为遵循 config/test.exs 单连接，误将 Ecto.Migrator.with_repo 的 migration pool_size 指定为1，并仍沿用 SQL Sandbox pool。实际正常初始化阶段报 DBConnection.ConnectionError，migration Task.Supervised 无法获取连接，排队5792ms；未输出旧迁移完成标记，未进入合成 fixture、正常B93切换或完整产品测试。外层退出后关闭并回收该库及辅助文件，独立复核四路径均不存在，dev SHA-256仍7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b，原主工作树唯一，未修改产品代码、作者数据或增加 commit/push。

根因依据为本地安装的 Ecto SQL 3.13.5 deps/ecto_sql/lib/ecto/migrator.ex §Execution model：迁移执行在独立 Task 内，文档明确说明迁移器至少两连接及不能在普通 Sandbox 事务内动态迁移的理由；with_repo 默认 pool_size=2，先做 schema_migrations 查询，另 Task 执行迁移事务。SQLite adapter 的 migration lock 为 no-op，但 DBConnection ownership manager :auto 会为不同调用进程保留独立 checkout（find_caller 取当前 caller），外层持有唯一连接时 Task 无可用连接。实际错误与上述机制一致；上一轮默认两连接已完成45条旧迁移并进入 B93 DDL。之前将普通业务测试的单连接规范应用于迁移 bootstrap 是本次执行方案错误，不是已证产品 B93 领域缺陷，也不将其误标为 SQLite 迁移失败。最新修正：初始化独立使用 Ecto 已有 migration owner/默认两连接，不在活动业务 Sandbox 事务中运行迁移；初始化结束关闭 migration Repo 后，完整产品 mix test 仍使用项目现有 pool_size=1 的 Sandbox。两阶段共用同一批准的物理库，不改生产/测试全局配置、不加额外 owner 框架、不做DDL故障演练。现阶段完整集成 blocked，需作者明确批准下一次资源使用；不自动建第二份，先按真实产品测试取得证据，不再反复尝试任意连接参数。

**第三次正常产品集成初始化结果（2026-12-10）**：作者第三次具体批准同一路径一份合成临时库。实际创建 inode=133840429，初始化进程内使用 Ecto 默认迁移连接数和普通 DBConnection.ConnectionPool（仅本次 BEAM 局部配置，不修改项目配置），正常完成45条既有迁移，证明前次连接占用阻塞已解除。随后执行者手写合成章节 INSERT 的8列仅7个占位符，报 Exqlite.Error: 7 values for 8 columns；未执行 B93 正常切换，未进入 mix test，未得到新业务运行证据。此为临时执行脚本错误，不是 B93 领域代码失败。外层资源已关闭和回收，独立复核主库/WAL/SHM/journal 四路径均不存在，dev SHA-256仍7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b，原工作树唯一。本次无产品代码修改、无新增commit/push。

按作者已确认的适度工程取舍，去掉此次无必要的手写合成种子和重复迁移检查；下次只在单份明确批准临时库内用现 Ecto 正常初始化至当前 schema（含暂存B93模块），关闭初始化Repo，按项目单连接Sandbox直接运行现役完整产品测试，由原 DataCase 与产品入口构造真实业务 fixture；无需再次证明45条历史迁移或人工造独立SQL种子。不降低实际作者内容保全及业务事务断言。现真实集成仍 blocked；已用完第三次资源批准，不自动创建下一份，原业务源码快测103/108的证据仍保留而非代签真实集成。

**第四次获批正常初始化与完整真实业务集成（2026-12-10，HEAD 91124466 + WIP）**：作者明确批准原路径一份临时库；按最新执行范围取消手写额外种子和独立DDL故障演练。以同一实际合成库正常执行45条现有迁移及B93 Ecto.Migrator.up，实际 schema 版本存在、空作品基线及quick_check通过；关闭初始化Repo后沿原 config/test.exs 单连接Sandbox运行根项目规定的八App完整产品测试（seed0）。日志 tmp/b93-product-integration.ywntns（只保留非数据库证据）。真实结果：foundation14/14、common100/100、telemetry38/38、agent149/149、domain25/25、persistence53/53、application102/103、web39/39，合计521项520通过、1失败（exit2）。与前几轮执行环境失败不同，本次实际进入数据库业务验证。已有真实作者裁决、结构/正文采纳、13→12纠错、目标steer及恢复、独立实际业务事务失败回滚等现役用例得到测试执行证据；单条失败用例中断之后的断言不冒签。未运行真实模型或Tauri，未对真实开发库执行迁移，也不把空合成库初始化当成真实作者数据保全实证。

唯一失败为 OutlineIntegrationTest “actual candidate, decision, persisted outline and later chapter design share identities” 首个断言要求真实空整书大纲无读取时拒绝，实际候选正确返回ok且basis为真实空设计版本/observation_refs=[]。按VS-00J「候选的实际基线、作者裁决与事务」明确原规则“首次确无整书规划可由APP核真实缺席后提出，无额外固定判断轮”，不能为迁就过时断言强迫模型多读。OutlineTool.bind_basis 已按原设计区分首次空整书大纲和已有设计；因此修正滞后用例：真实已选无读取RequestIR下生成首份候选，核真实空设计version、无假观察、不提前写入、采纳后既有整书大纲无读取修改明确拒绝且正式快照不变，保留原身份/幂等/12章/正文与章设计独立的后续断言。同步OutlineTool工具说明，避免给模型一律先读的错误指令；未放宽业务资格、未新增框架。直接无库生产函数反例验证首份允许与已有拒绝，103/103无库（seed370311）、严格编译、xref0环、arch_check、git diff --check通过，修正后的集成定义加载通过但实际DB断言尚未复跑；不得把520/521改记为521/521。前端未变更，仍沿用最近108/108、pnpm check/build证据。

本轮临时库正常收口，原批准主库及WAL/SHM/journal四路径已独立复核不存在，原dev SHA-256=7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b保持不变，仍仅原主工作树。未复制作者库、未新增commit/push。第四次创建批准已消耗；下一次若获具体授权，继续同一正常初始化+完整业务测试路径，目标是完成修正后的真实集成门禁而非重复迁移专项；现B93 doing。任务状态与NEXT保持原产品目标，不动其他独立任务资产。

**完整产品集成门禁收口，进入现有开发库及原生验收阶段（2026-12-10，HEAD 91124466 + WIP）**：作者明确批准在同一份合成临时库内贯穿修复及复跑，不因单例失败提前回收。本轮实际创建唯一 tmp/b93-cutover-validation.sqlite3，inode=133845223，复用已证正常初始化方式（独立迁移 BEAM 使用普通连接池，现 Ecto 默认迁移连接数；不改持久配置），45条既有迁移及暂存 B93 模块以 version=20261210000001 实际完成；版本落账、空作品基线、quick_check 均通过。关闭初始化连接后，在现 config/test.exs 单连接Sandbox实际运行根项目规定的八App完整产品测试（seed0，原日志 tmp/b93-product-integration.ZXEvjw）。结果 foundation14/14、common100/100、telemetry38/38、agent149/149、domain25/25、persistence53/53、application103/103、web39/39，合计521/521、0失败、exit0。此前唯一首份空大纲滞后断言的修正及后续身份/章设计/实际正文断言均在本轮真实完成；实际采纳/结构事务、独立候选、原文与材料资格、13→12作者确定性空章纠错、实际目标切换与连接恢复按现役用例通过。没有因个别用例修改产品义务，没有新造验收框架。此前独立DDL故障演练取证失败仍保留历史记录，不改记为通过；按已确认范围不再单独重复演练。

同步本轮重新执行严格编译、全仓 mix format --check-formatted、xref compile-connected cycles=0、arch_check、git diff --check，通过；前端 pnpm check（格式/typecheck/lint/Vitest 14文件108/108）及 pnpm build 实际通过。构建仍有原Vite chunk体积与Tauri core动态/静态导入提示，不扩大无关打包治理。前后端工程门禁及真实合成库业务集成已收口，不再重复未改源码的完整测试来刷分。真实模型语义和Tauri桌面仍未执行，确定性测试不代签真实创作质量。

本次正常结束关闭连接，回收批准临时库及WAL/SHM/journal，独立复核四路径均不存在；原dev SHA-256=7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b 保持不变，唯一原主工作树未变。未修改作者数据、未建worktree、未激活迁移、未新增commit/push。B100独立多模态创作设计及其索引/NEXT条目属于其它任务，保留且不混入B93提交。当前 B93 doing，代码与业务测试门禁已经通过；下一步仅待明确授权，把已验证的单份 B93 迁移源按现目录约定移至正式版本文件并同步测试入口，在现有 dev 库上按前置20261208000001→B93顺序正常执行，比较实际作者资产/设计/稿件/会话裁决及45章身份、顺序、正文hash、外键；不新建、不复制、不重置数据库，不做额外DDL故障实验。真实模型预算、测试作品/会话与实际Tauri验收沿原具体授权和业务判据完成后分组commit，不能以本轮521/108代签整个B93或覆盖B91当前任务的独立签收条件。

**真实开发库正式切换与作者资产保全（2026-12-10，HEAD 91124466 + WIP）**：作者明确批准对现有 priv/ai_novel_studio_dev.db 正常执行结构切换，不新增或复制数据库、不重置作者数据。启动前实际文件 inode27741324，SHA-256=7744ffbee31f6a8bab85aa22db582f6c6014ba07a1fd1f7c8eea29011c930e7b，未观察到打开者，无WAL/SHM/journal，quick_check=ok，44条原迁移；只允许现有正式20261208000001与B93 20261210000001两条待迁移。将已验证的唯一暂存源移入 apps/novel_persistence/priv/repo/migrations/20261210000001_b93_structure_slot_cutover.exs，同步 StructureSlotCutoverTest require_file 和迁移文件说明，不改变实际迁移业务逻辑、不留平行迁移源。路径切换时一次文档换行引起的格式语法错误已修复，正式迁移源与测试入口格式化、严格编译、直接2/2纯迁移计划用例通过（seed14834）；未以此替代此前521项全量产品门禁。

执行使用实际 dev 配置的已有物理数据库和正式 Ecto.Migrator.run，Repo 只在本次受监督执行内打开，验证数据库实际路径/角色、FK、待执行版本后依次提交两条迁移。独立保全检查：同一Repo生命周期内读取迁移前34张非内部旧业务表（排除 schema_migrations；卷章场仅排除被正式替代的5个旧结构列），按真实列及所有记录排序计算逻辑签名；执行后逐表比较，保留列和所有记录完全一致，总签名 d333b86186e19fda3a8f26075f63e8fdadad70141bdb6c15f87933329dd3b4f2 前后一致。真实数据：7 works、5 volumes、45 chapters、31 scenes、42 drafts、130 authoring_run_segments、451 interactions；34表亦包括现有作品会话、候选裁决、模型运行、人物记忆等真实记录。核旧卷/章/场顺序与父级的实际 SQL 结果等于新槽位投影，且用 ReadingProjectionRepo.snapshot 实际读取所有作品，45/45章的稳定ID、全书序号、原卷归属、真实场序及正文SHA-256与迁移前独立旧关系/已采纳稿拼合一致；不输出作者原文、不创建整库副本。5 volume_slots +45 chapter_slots +31 scene_slots=81，新版本46条，parent_turn_ref 已实际可空，quick_check及foreign_key_check通过。

实际迁移已提交至WAL，初次Repo退出时主文件尚未checkpoint；未删除辅助文件。核无其它占用后，以同一已存在开发库的正常Repo执行 PRAGMA wal_checkpoint(TRUNCATE)，真实结果[[0,0,0]]，重新独立以SQLite immutable只读主文件确认46条迁移、5/45/31槽位、7作品/42稿/130segments/451交互、quick_check=ok、foreign_key_check无输出。原文件inode27741324未变，size12845056，新物理SHA-256=69b0941900a64cb1721f9f10df0c5b27443a704724eac6876fd8827b8c1172a3；WAL/SHM/journal均不存在，未检测到本次连接残留。物理文件变化为本次已批准正式结构切换，不等于作者内容改写。没有创建新数据库/备份/工作树、未处置任何真实作品正文/候选、未启动实模或Tauri、未新增commit/push。

当前结构代码与数据库实际已协调切换，正常桌面运行不再受旧schema阻塞；下一步仅核真实产品原生验收与实际模型语义，使用原开发库的明确隔离作品/会话，按原任务具体授权及模型预算，不重复已完成全量测试、迁移或人工DDL故障实验，不把本次真实数据保全/确定性集成代签文学质量与真实桌面体验。B100独立文档及索引保持，不混入B93；B91仍有其独立任务签收条件，B93完成产品验收后分组提交。

**真实桌面只读产品验收（2026-12-10，HEAD 91124466 + WIP）**：继续原生产品验收，先核现有开发库实际已落账46条迁移，无原占用/额外工作树或临时库；共享本机 Splash 89914/8000 的 /v1/models 实际返回 local/Q5-PLE8（仅能力读取，零生成调用）。沿现 scripts/dev.sh 的正式 Tauri 路径启动（补齐现本机 cargo PATH，不修改配置或产品代码），Phoenix4657 与 Vite5768 实际就绪，原生 AI Novel Studio 1280×801 窗口出现，真实 WebView 恢复既有隔离验收作品《B93 验收 · 雨渡账册》work_id=ed8058f7-5604-4105-b987-625211db4997 / session_id=6774d137-8bc3-4c53-841c-0d11d6d8edf3。初次AX只见窗框，后真实AX树出现WebArea及实际阅读/档案控件，未走浏览器、直接Channel写入或自动化特殊入口。

实际 AX press 阅读模式，页面呈现同一作品12章、第3章有已采纳正文448有效字、其它11章明确“待补足”、全书有效字数448。点击第4章目录按钮后实际窗口截图显示第4章高亮且正文区域滚动至对应空章，读取实际标题与“本章尚无已采纳正文，待补足”，未以模型报告代证。原始真实窗口截图（本会话已展示/交付）3ef1d4ea24385d542bc2614a0c92d22de4e64e91c8859bedb884eed5fdbee95d，1280×801 JPEG；历史候选/已采纳/已舍弃状态恢复可读，非新模型证据。返回工作台打开真实档案目录，11个无已采纳正文的章各有服务端动作对应的“移出目录”按钮，第3章无此动作；点击第4章的移出按钮，出现真实“移出空章”确认框，内容明确将其移出当前目录并重排后续位置，章对象、章纲、场景、稿件及历史记录保留；按取消，未提交裁决，不冒签实际原生移出效果（此前合成库真实产品事务13→12已通过）。实际显示旧作者标题自身含位置文字与独立位置标签并列，出现“第1章 第1章”之类重复；核VS-00J名称和位置独立、允许真实标题含第N章且不清洗存量标题的原裁决，未添加标题正则/猜测/兼容处理，不更改作者数据；作为视觉呈现待结合后续真实创作样本核定，不误判结构身份或数据丢失。

模型设置真实UI显示当前本地推理服务选择 Strata、模型为空且未连接，实际仅Splash8000监听，Strata47831未监听；只查看并关闭设置，未保存/切换配置或发任何真实生成请求。下个原生实模批次建议复用同一隔离验收作品（已有12章仅第3章有正文）：经具体授权选择现Splash本地模型并测试连接，真实跳写第7章（已知第3章与前方未实现缺口），合格候选采纳后补写第4章（已有第7章后文、最近第3章前文及未实现间隔），核实际请求/位置提示、作者可见当前目标、候选及正式写入与独立文学语义，失败保留、不强制逐章补齐、不自动刷分。可在该隔离作品中确认移出未写的末章并核身份/正文保全；正式作者作品一律不操作，不另建数据库或工作树，不恢复旧兼容机制。模型/验收作品实际写入及配置调整待作者具体授权；原生确定性只读证据与实模/真实确认移出分开。

资源收尾：本次受监督启动 Job wc_job_UrVeC87YDiO7Mpa0 达到240秒工具时限（原生交互已实证，整批非成功终态），launcher退出留下本轮已核身份的 backend35902/PGID35902、Tauri/Vite35936/PGID35936进程组。按现 scripts/lib/process_tree.sh 精确核定cwd、命令、PGID及本次临时配置路径后回收两组与该临时配置；复核4657/5768释放、原dev无持有者/WAL/SHM/journal、Splash89914/8000继续监听。实际dev正常恢复会话导致物理SHA变化为 ea19570e3e966867410469c5061f9017af703482f1d6061bd8cea36e8e3bbb16，不能宣称字节未变；独立 immutable只读证实46迁移、7作/5卷槽/45章槽/31场槽/42稿/130segments/451交互、隔离作品12章，quick_check=ok/FK无输出。没有创建新DB、worktree、模型生成、确认移出、作者资产写入或commit/push。原生启动与只读导航/动作预览已取得实际证据，剩余实模、确认动作、独立语义与提交仍doing；下次启动采用足够的受监督生命周期并主动关闭，以免重复超时残留。

**获批真实跳写与实际作者纠错（2026-12-10，HEAD 91124466 + WIP）**：作者明确批准仅在既有隔离作品《B93 验收 · 雨渡账册》切换本地Splash、真实跳写7/补写4、合格采纳及确认移出一个未写末章。实际通过Tauri模型设置选择 local/Q5-PLE8、连接测试并保存；沿正式UI在 work_id=ed8058f7-5604-4105-b987-625211db4997 / session_id=6774d137-8bc3-4c53-841c-0d11d6d8edf3 发起作者消息 message_4a0053ae-6d3b-499e-a4d8-08f4f45172c7，Run run_mxgeq20d_3：「我想先写第7章《阿桂的下落》，暂时跳过其他还没写的章节。根据现有作品的设定、章纲和已写正文，写约400字的正文候选，注意情节和人物的一致性，只写第7章，不要改动其他章节，也先不要采纳。」实际 read_archive(position for propose_prose) 观察 observation:call_c2f452cb74074ae9a287a7254cbbe207_0 供给目标 chapter:55c93189-1f6f-4213-8131-a9d06782656b、稳定槽 f7ef0f2a-a9ea-4e37-8de5-d11dc383267e、前方5章无正文/1章有正文、最近前文第3章、无已写后文；随后实际读取第7章章纲和第3章正文。真实模型后继请求含位置及材料，未充分证明整个生成期间作者可见目标提示，保留该验收项。文学语义也未签收：初稿尝试从第3章离开半条街直接续接，不足以证明尊重第4–6章未实现间隔。

实际传输日志 log/llm-calls/dev/2026-12-10.jsonl 共69次Splash调用记录（首 pcall_mxgeq22c_5，末 pcall_mxgev85c_gw8；传输 turn_id 为 unknown，依据本轮独立时间窗及请求/响应/call 身份与142条canonical消息对账，不虚报传输层turn绑定）。55次 propose_prose 均未成功交付；模型反复混入 chapter_id、chapter_seq、缺 scene_ref、误用槽为场、伪造文学片段ref/误把位置观察作为文学材料。领域拒绝保持正确，但 invalid_prose_create 提示误指已有正文，其他反馈泛化；AgentTools正文错误遗漏稳定 error_code 与确定性不可原样重试标记，现有 repeat_feedback 无法据此判断同参同结果拒绝。实际作者停止为 author_cancelled，未产生正文候选或采纳，留下1份独立结构候选 art_mxgeu6z4_d7w 未采纳且保留证据；未发补写4，不能因尝试数量多而签收创作能力。

实际原生第12章移出：确认目标章 cb7db5de-4e95-49fb-8c7a-63f25c28f02e / 槽 b6281d5f-193d-471e-881f-66d3f224288b，实际作者裁决 action remove_empty_chapter:slot:chapter:b6281d5f-193d-471e-881f-66d3f224288b:1。Tauri目录确实12→11，数据库 author_decision 交互与实际效果一致、无模型调用；12个章对象、原稿/场景/卷与其余11个章槽逻辑签名完全一致（chapters=099cf513c0de80397c911d7451b76e2a129dea7fe33f9cd7647c9ce3d158a392，drafts=895ace0bb3244a807f7040471a0d13415d86e8f045b8007a41a78fa2d616e32f，remaining chapter_slots=f4151fb1cc3682c58a94ae07cf28d1d46cdd2ec5e352065f09cec6a8c56a7e1c）。非空章处置未授权、不执行。

**针对真实失败的产品契约修复**：现 ProseTool 单一 mode 字段规则用于 v4发布形状与执行前校验，create 明确 chapter_ref/scene_ref 与同候选新场结构，revision 使用 chapter_id，闭合允许字段，复用现 StructureTool 的 reserve/create_attach 定义；一次反馈缺失与多余字段，不凭位置号猜对象，不新增工具/持久化格式/旧兼容路径。ProseMaterialBasis 对实际选取的材料逐项返回不可用观察、错误来源、非文学材料、未完整大纲等原因，不放宽来源资格或编造ref。AgentTools 复用现有 error_result 的确定性 error_code/retryable:false；相同参数与确定性结果连续重复可进入原 no-progress 机制，变化参数不冒判同次拒绝，未声称解决所有交替错误。领域 ProseCreation/AuthorLiteral 去掉无效未发布的prose title（实际标题由对象确定）。新增直接真实入口反例，原有文学材料资格与原文保护断言保持。最新 seed482260 无库直接测试104/104，严格编译无警告、全仓格式、xref零环、架构检查及git diff --check通过。修复前521/521与前端108/108证据保留但不代签本次后端变化；v4真实供应商执行及完整DB集成尚未复跑。本轮69次已形成足够失败证据，主动不再追加模型刷分；下一步获批必要资源后先完成真实集成，再以单个自然作者指令限域核实候选交付及文学语义，合格采纳7后补写4，勿把 no-progress 机制当作创作成功。不另造重试次数、测试框架或迁移专项。

资源收口：Job wc_job_YdnsxlBw_wAFQsIn 主动终止（exit143，非成功执行终态），精确核身份后向本轮launcher37646发TERM，后端37656及Tauri/Vite组37689（app37756/Vite37747）退出；4657/5768释放，无dev占用或WAL/SHM/journal，原Splash89914/8000继续监听。既有dev因已授权隔离作品交互与作者裁决而变化，最新主库SHA-256=cee84f3cec990e243e233b5d14d3b7ddd0d5b0d93acbc167e9b7ea0e27dcc246；46迁移、7作品/45章对象/44章槽/42稿，quick_check=ok/FK无输出；无新增数据库/worktree，无对其他作品的主动写入，无commit/push。B93仍doing。

**v4 真实原生跳写闭环、补写缺口及定点位置资格（2026-12-10，HEAD 91124466 + WIP）**：先在唯一现有dev开启Repo query_only，只读重放原失败 create 请求：准确返回缺 scene_ref、误带 chapter_id/chapter_seq，并拒绝位置观察作为文学材料；真实读取第7章位置/结构/章纲、目标空章基线及第3章正文后，以实际候选准备入口生成合格内存候选，原dev SHA不变；这不是实模或采纳证据。复用已获批隔离作品，不建库。实际重启开发桌面发现模型设置恢复Strata，重新经真实UI选择Splash local/Q5-PLE8，连接测试通过并保存；配置跨重启问题保留，不扩大B93。新开同作品会话 06b46bf4-3e6b-457f-9d63-11c6654ad3a7，隔离失败历史而保留同作品正式资产，旧默认会话为EXITED。

真实第7章：原自然作者指令保持一致，turn message_40e27567-04f8-486c-9b1c-21067080e4f0，Run run_mxggbqgi_3。真实位置观察 observation:call_b0e3b5cc347ad59026953c0d947dd9cf_1 确认第7章、前方5章无正文/1章有正文、最近第3章、后方无正文；运行中的原生AX明确显示「拟写：第7章 第7章 阿桂的下落」，实际目标与后继请求同源。读取章纲和第3章原文，v4五次 propose_prose 中最后一次正确提供 create 场景结构、实际空章base_hash及真实文学材料，前11次物理调用内形成唯一正文候选 art_mxggcood_20l，12次创作调用正常completed（27条canonical消息）；原69次/55次全部失败历史不改记。实际先为TENTATIVE且无正式新场稿，独立审读：落实章纲，承接第3章底账与老周处境，没有把第4–6章既定计划直接冒充成已经完成的正文；新增照影姓名、告示七天、三日后解送及此前寻找等具体细节，增加未写章节的时间约束，不代表文学质量全面签收。按作者授权仅在隔离作品点击真实采纳，作者裁决 accept:art_mxggcood_20l，实际场 5be86b3e-f39a-4c9a-8fad-ae343113d5ec、稿 59847694-1e76-424f-8501-92a0a5cbf959 与原候选身份相符，正文 source_hash c1f9f71a231d256aa83b38cc957369b93c231bf83418cf3523d8e929bb0339cb，原生显示已采纳。实际目录仍11章，已有正文仅第3/7章；采纳后另有1次模型调用（不并入12次创作数）。

真实第4章：同一新会话自然发起「现在回头补写第4章《登门警告》，约400字。根据现有作品的设定、章纲和已写正文，注意情节和人物的一致性，只写第4章正文候选，不改动其他章节，也先不要采纳。」turn message_af779b7b-0aaa-4b52-ad13-92dd70399a7b，Run run_mxggekjc_2sf，5次创作调用/15条canonical消息，completed。模型初次把第9章id与字符串chapter_seq=4并给，read_chapter原按id静默返回第9章；再次读真实structure后纠正为第4章，读取实际章纲和空章基线，形成候选 art_mxggf6vq_36z，实际场拟议86f65705-9329-4211-8779-ccfb5c033708。候选 position_basis=nil，material_basis只有第4章章纲与仍可用的第3章正文；虽实际供应了第7章采纳效果/同会话历史，且助手自称衔接核对，未获得当前第7章正式正文的材料依赖、未取得第4章当前拟写位置/前后关系。不能将历史候选或采纳回执冒作实际已读后文；文学语义未签，候选保留TENTATIVE、不采纳，不重写真实前后文。真实传输日志累计87次（原69+7章12+采纳后1+4章5），不把所有日志计为创作调用；未执行追加实模刷分。

**缺口修复与真实只读复验**：按VS-00C既有承重位置义务收敛，不新增目标中心、数据库或判断轮。read_chapter 对同时提供的真实章id/整数seq核一致性及章号完整性，错误chapter_selector_conflict不返回错章材料；实际字符串seq明确invalid_chapter_seq，建议已有id只传id，不增加旧协议兼容。ProseTool在既有候选准备路径复用 position_snapshot/relative_position/SessionHistory.supplied_creation_target 与现局部依据复核；当实际目标有前序空/未写、后方有正文或未知卷位置时，须有本轮当前goal实际供给的匹配定点位置，缺失返回prose_position_required及准确目标槽位、沿现read_archive取得实际前后关系后再生成。非线性位置选择不是文学材料依赖；不强制整书或全部前后正文读取，需真实阅读/使用相关文学材料的模型义务保持，现资格只证明实际位置供给，不能代签文学使用。普通顺序创作、尚未建立实际位置的独立新章/预留、真实作者逐字登记不增加固定流程，已有位置basis仍按原局部资格核验。仅当准备前实际具备承重位置的模型候选才要求该资格；受理拒绝后的修复仍须真实模型重新生成，不能以补basis或本次只读重放替代文学验收。统一实际目标ref解析；原生确定性历史及已完成候选保留，旧第4章不重新签收。同步受影响已有集成fixture真实goal/读材料，不弱化逆序采纳与资产保护断言；修复后的完整DB套件仍未执行，不以历史521/521代签。

最新验证：seed986329 无库106/106、严格编译、全仓格式、xref零环、架构检查、diff check通过。在原dev已有连接query_only实际重放第9章id/4序号冲突（及字符串类型）、用第4章原模型提案内容与真实当前材料重构请求；缺定点位置时实际拒绝prose_position_required；实际读取第4章slot:chapter:5c309db3-5221-4641-8b27-3eb28b5432d6 定点位置、章纲/目标空章、第3章及第7章正文后，同一现役AgentTools实际生成合格内存候选，position_basis绑定第4章与当前观察，三个文学依赖均为真实版本。未采纳、未写第4章、未调用模型；原dev SHA=1c5d401406ba064f613a17f2b2d1390fcbbe0722183b3642dd3479810661d0f8 前后不变，Repo关闭且无辅助文件。修复后下一步真实模型补写第4章，验证先行定点位置、已采纳第7章相关后文真实取材与作者可见同源；合格后采纳，核其它资产，最终完整集成需按建库规则获得具体资源授权，不重复7章/迁移/已通过的纠错或新增无依据框架。

资源收口：启动Job wc_job_1jJFXHKsTmwNEwfu 在两轮completed后核launcher41986/cwd/PGID与实际子进程，主动TERM（exit143，非成功执行终态），backend41996、Tauri/Vite组42027（app42096/Vite42084）退出；4657/5768释放，无dev占用或WAL/SHM/journal，原Splash89914/8000继续监听。没有新DB/worktree，不主动写其他作者作品；本轮仅授权隔离新会话、真实第7章采纳与待定第4章。未commit/push。B93保持doing。

**修复后真实第4章补写及采纳闭环（2026-12-10，HEAD 91124466 + WIP）**：原有开发库启动前SHA=1c5d401406ba064f613a17f2b2d1390fcbbe0722183b3642dd3479810661d0f8，11章目录、正式第3/7章、前次失败第4章候选保留。再次通过真实Tauri设置选Splash local/Q5-PLE8（重启仍回到Strata，配置持久化独立问题不扩张B93），连接测试通过并保存。在同一已授权隔离作品新增会话 fed803aa-052e-495a-953b-73079d196cff，隔离旧失败候选及会话历史，正式作品资产不变；沿真实UI发送与上次完全相同的自然作者指令，不人工构造模型合法参数、不在指令中提示具体前后章或工具。turn message_c4bb0a16-6eca-473b-ab7c-b77e6b52eb36 / Run run_mxgh03ha_3。真实模型读取结构、章纲、真实第3章原文与已采纳第7章原文；定点观察 observation:call_b7da1fc03fe429a4fc384d3ff9e4f28c_0（expected_chapter_seq=4，slot:chapter:5c309db3-5221-4641-8b27-3eb28b5432d6，signature=a3ac8716a163944120131980c339a4097ab0ff75888e569ed1cac435fc973fd0）真实供给前方2章无正文/1章有正文、后方1章有正文、最近前文第3章及最近后文第7章；生成候选前原生AX显示「拟写：第4章 第4章 登门警告」。39条canonical消息，18次创作物理调用正常completed，17次工具调用（read_archive 10、read_chapter 4、propose_prose 3）；两次无效大纲选择和两次正文资格拒绝（prose_read_required、stale_prose_base）真实保留，第三次正文提案正确。实际候选 art_mxgh16lo_23u，稳定章9ea02463-bfc9-4561-81b0-347ecd9863b7、拟议场d45215da-65d3-4eaa-8290-a7a924d8a890，position_basis和material_basis实际持久化：第4章章纲 observation:call_fda29be99086ffb5fefb618b827ff44e_0，第3章 observation:call_e5bfcb14226d76aced171aa7b09eb985_0，第7章 observation:call_b3f92bb74d5e316a4411258c7e3e9f9c_0（version=4550ebc16e5340070e915de04aca13976860cd5dc68a2d6eb369f737efe7b5a4），目标空章读取 observation:call_701c77b783893ad2aa50ba215dbdb1cd_0，真实base_hash=049bbfad7c1eca8fa527a4f6a7edb5f429f810778e50a9c601505c23d9d18903。先交待采纳，未偷写正式场稿。独立审读：第3章的袖底账页作为前文事实，第4章追查货款/船行掌柜威胁落实章纲，老周被押与待发文书为第7章定罪及三日后解送留出时段，结尾计划抄副本为未写5/6章留空间；没有宣称未实现章节已完成或提前写入其正文，未见与当前3/7章实际原文直接冲突。新增永顺船行、金掌柜、沈砚母亲及八两工钱等作者未确认的文学设定，模型说明为自补细节；篇幅要求约400、模型自报480、正文937字符，实际产品有效字数762，属于真实质量偏差。选择仅按B93位置/前后文及作者裁决机制的既定验收目标在隔离作品采纳该样本，不将篇幅、文学总体质量、供应商通用表现及效率签为通过。原有失败候选不重新签收、不删除；保留后续创作质量样本。

沿真实UI确认该唯一当前会话候选，原生显示已采纳并写入作品档案。实际作者决策 accept:art_mxgh16lo_23u，新增场与拟议ID完全一致、场槽3fb5e993-8d59-4171-8c6c-9e299e5c7458、稿bd2e2cb7-df94-4b15-9a21-6c26249fb9cb，实际正文SHA-256=a998be4a911fd2edc61129b77270ff2992b2d8d20ef0b765c102b1413b10b8e0，与原候选原文字节完全一致；真实采纳效果只创建第4章场/稿，章槽11项前后哈希 f4151fb1cc3682c58a94ae07cf28d1d46cdd2ec5e352065f09cec6a8c56a7e1c 一致，卷对象/卷槽一致，原2场/2场槽/2稿的真实行签名分别 be3cb159727471bbe460b37d3d3676d4e6b1c77471537d2051a7ec428f6e1272 / da5def4f54f8dec14a7d66d2005b7ef30e754549b8588717c6ded3b1d0f62cca / 81b25fa67b7957309cb55bb69a0f758f350b4f9d4dcada5a13ebd160c68d3467 前后相同；原有其余6部作品主行签名不变，章表因目标章更新而变化，不虚报全部行不变。真实原生阅读目录仍11章，仅第3/4/7章分别448/762/498有效字，合计1708；其余8章待补足。采纳后额外1次模型调用独立于18次创作调用，物理日志总数106（原87+18+1）。不重复实模或已通过的结构纠错。B93真实核心样本位置及前后文使用、同源目标显示、候选裁决与写入及阅读消费已获证；未证明所有文学能力或无任何模型错误，最新完整DB门禁仍待执行。

资源收口：启动Job wc_job_PdILVyl7yB9HiCJ2，正常Run完成、采纳与阅读核对后精确确认本轮launcher47438及子进程47448/47483（Vite47537/app47552），主动TERM结束（Job exit143是主动停止而非验收失败）；4657/5768释放、原Splash89914/8000保留，唯一既有dev inode未另行创建、无占用及WAL/SHM/journal，临时Tauri配置已清除。独立immutable读取确认7作、45章对象、44章槽、44稿、隔离作品3/4/7章有正文、quick_check=ok/FK无输出；新主库SHA=19a5fd8303ae66edefedfba992814555b1b9a49c52e14f93863994cf33fe0d10。未创建数据库、工作树或操作其他真实作品，无commit/push。本轮只新增验收会话及经授权采纳隔离作品候选。下一步须取得明确单份合成临时库授权，正常初始化现正式46条迁移后运行完整现役八App测试及必要的同库修复复跑，关闭并回收；前序521/521不代签后续更改，最新106/106无库保留。之后按可Review粒度分组commit，排除独立B100文档变更。B93仍doing，不扩大本任务到字数控制、模型配置持久化等独立问题。

### 2026-12-10 核心闭环最终工程验证与分组提交

作者明确批准仅一份 `tmp/b93-cutover-validation.sqlite3`，用于当前全部业务集成及同批必要复跑，不重复实模、桌面已证场景和迁移专项。实际在 HEAD 91124466 + 本轮 WIP 使用现正式 Ecto 迁移目录与普通初始化连接池（进程内配置），46/46 正常初始化、空作品及 quick_check 核定成功；初始化曾出现一个连接的 SQLite database is locked 日志，但迁移实际成功，无重建、无额外库。随后关闭初始化 Repo，以原 test Sandbox 完整运行 `mix test apps/novel_agent/test apps/novel_application/test apps/novel_common/test apps/novel_domain/test apps/novel_foundation/test apps/novel_persistence/test apps/novel_telemetry/test apps/novel_web/test --seed 0 --no-color`，日志 `tmp/b93-final-integration.DEUbQY`，Job wc_job_3TE8fnmRkF4efQrd exit0；foundation14、common100、telemetry38、agent149、domain25、persistence53、application106、web39，合计524/524、0失败。未发生需修复的测试回归。临时库 inode133937841 及同源辅助文件已全部回收、独立复核不存在，常驻开发库SHA-256=19a5fd8303ae66edefedfba992814555b1b9a49c52e14f93863994cf33fe0d10 不变，唯一原工作树。未调用模型、未更改作者数据或另起工作树。

重新执行严格编译、全仓格式、xref零环、arch_check、git diff --check，以及前端 pnpm check（Prettier、typecheck、lint、Vitest 14文件108/108）和 pnpm build，均通过。仍有既有大体积 chunk 1,076.32 kB 与 Tauri core 动静态重复导入提示，保留非阻断告警。测试在提交前工作区实际执行，不伪称在 clean commit 上预先启动：本轮通过后未再修改产品源码，分组提交将实际受检源码全部纳入 `afee6abb8f2f19759c1da39745c16abef26abb65`（提交tree=29dc2a76fbb2f28b582e3d6f1e6da50dad8b8e86，实际提交后apps/frontend/docs/design无工作区差异）。设计及责任契约提交 `4da00c24`；相互依赖的后端、迁移、前端协议和现役回归测试作为同一协调切换提交 `afee6abb`（94路径），避免为拆分而留下无法运行的半切换版本。作者另准提交B100，独立仅CP0任务登记提交 `cc82383b`，不混同B93功能、不提前启动B100。原B91当前主线及其它候选的相对顺序保持。

**最终验收核对与剩余边界**：原 §6 的真实跳写与补写有限样本、独立语义审读、实际裁决、资产保全及当前完整工程门禁已取得上述真实证据；不以样本通过冒称整体文学质量，保留18次调用、762/约400有效字等问题供既有B92/P1后续真实体验核定，模型配置跨重启恢复Strata亦为已记录现象，不在本次扩大。最终代码核查发现原CP3“真正生成前能看见目标及异常位置”仍有具体缺口：WorkbenchScreen 仅将 `activeTarget.position_label + title` 交给 WorkbenchTopBar，真实第7/4章运行AX证实拟写章同步；实际位置观察中的前序未写缺口及已有后文关系没有作为当前目标的作者侧提示展示。目录可查询不等于活动目标的同源异常关系展示；不能将模型已读取这些事实直接代签作者侧完整判据。原作者标题仍保留，编号重复显示及模型公开文本中的技术ref亦不得冒称已治理。B93保持doing，已交付和已验范围不重新打开；下一最小checkpoint仅复用当前Run/goal/位置观察和作者侧投影，核作者可见的必要关系及过期/目标切换时的正确清除，避免新坐标中心、全书载入或强制确认。补足适用的真实原生证据及受影响代码门禁后再核完整DoD；不重复已经成功的实模创作、现有dev切换和空章纠错。提交只是版本化成果，不以之替代剩余验收。

### 2026-12-10 CP3 前端融入与真实原生复验

作者明确同意优先收口B93，要求展示缺口结合前端整体考虑，不生硬增加组件。基线 `363209ba`，原工作区干净。先核41布局、07运行视图职责、前端规范及现役 WorkbenchTopBar/ComposerDock/ConversationTimeline 和档案入口。采用顶栏原有短目标 + 原输入卡内仅在非线性/未知位置时出现的低强调文字提示；不增加面板、导航、确认轮、第二份位置数据、目录查询或额外持久化。现 `SessionHistory.supplied_creation_target` 从实际选中的同一 qualified observation 的 source_refs.relative_position 投影到原 Run goal.target，保留原 basis 与候选资格；前端严谨 Zod 解析并沿原实时视图同源选择，顶栏与输入区共用 currentCreationTarget，限定 work/session/goal/runtime_live，断连与历史只读不显示。普通顺序与无活动目标不增加提示；未知卷章数不冒称已知缺章，文案集中copy.ts、样式复用 tokens 与原输入卡，aria-describedby 关联文本输入。更新41工作台布局原契约，不另建 UI 设计文件。

直接后端25/25（现 WorkArchiveDirectory/SessionHistory/ProseMaterialBasis 测试，seed349759）、严格编译、格式、xref零环、arch_check、git diff --check通过；前端类型初次因 undefined 状态边界未纳入签名失败，修正并格式化后实际 pnpm check（14文件111/111）和 pnpm build 成功，既有 chunk 与 Tauri 动静态导入告警非阻断。现役 Channel 集成用例已同步加入实际位置关系同源比对，尚待真实合成库执行；前序524/524属于上一源码基线，不代签此变更后的全量。

本轮真实桌面沿 scripts/dev.sh 启动，1280×801，复用原隔离作品《B93 验收 · 雨渡账册》现会话 fed803aa-052e-495a-953b-73079d196cff；仍需在原UI选择本机Splash local/Q5-PLE8（重启回Strata现象不扩张本任务）。没有新建会话/作品/数据库，未重复正文生成。真实自然输入「我准备接下来补写第5章《烧单据》。请先核定这次拟写的实际位置和前后文关系，告诉我需要留意的地方，然后问我是否开始写，等我确认。现在不要写正文、提交候选或改动作品。」turn message_157f1749-6eae-405a-948c-93458bf738a9，Run run_mxgyok85_3，实际 observation:call_99e0ab0893620a469baf0e6cbdd4ad78_0。正式第5章目标 chapter:d0ea4558-5bc7-48ad-8755-5bb12084b216，实际供应前方2个已挂接无正文、前方2章有正文、后方1章有正文、最近前文第4章、最近后文第7章；模型随后读取第4、7章真实正文。原生AX显示「拟写：第5章 第5章 烧单据」及原输入区「前方 2 章暂无正文 · 最近前文：第4章 · 后方 1 章已有正文（最近：第7章）」；实际作者问题待答时两者与停止/补充控件共存，不新增固定面板。真实窗口截图SHA256=0d73c40080a6212ff48f36ba697c33730511556802aca26bc00481953af407c0，1280×801 JPEG，94076 bytes，已在会话交付。图中原旧标题仍自带章号且顶栏省略，保留既有标题身份及导航布局；未将该展示遗留冒称已修。真实按停止后返回全书、发送及整理上下文可用、输入区旧位置关系消失。本轮实际10次本地模型调用（read_archive4/read_chapter2/ask_author3/wait_for_author1）、28条canonical消息，author_cancelled；无propose_*或register_author_content、无候选及采纳、无新正文或结构变更。11章槽签名 f4151fb1cc3682c58a94ae07cf28d1d46cdd2ec5e352065f09cec6a8c56a7e1c 保持，正式3/4/7章原稿ID及长度545/937/645字符不变，总44稿。此为作者侧展示的实际原生正反例，不代签重复的模型文学验收；目标切换/会话隔离已由直接前端及后端测试覆盖，受影响的真实DB Channel重连/steer用例待跑。

资源收口：Job wc_job__t8AU9Z9g5JMKEfp 在作者取消及原生状态复核后，核 launcher10321、backend10331、Tauri/Vite组10363、Vite10418身份，主动TERM（exit143）；4657/5768释放，原Splash89914/8000保留，临时Tauri配置清除、dev无持有者或WAL/SHM/journal，唯一原工作树。独立immutable只读核7作/45章对象/44章槽/44稿、quick_check=ok及FK无输出。主库SHA256由19a5fd8303ae66edefedfba992814555b1b9a49c52e14f93863994cf33fe0d10变为1bfb34927af7810642944865d1c4b7d61f3629689b9a8b8002b30ee256bc720d，属本轮真实对话/运行/作者取消记录，不虚称整个库字节不变。未另建库、未操作正式作品或其他验收作品、未提交/push。当前CP3展示原生验收已取证，最后门禁为获具体授权后用唯一合成临时库初始化现46条正式迁移并复验当前后端完整业务测试，含原生运行快照/steer及目标清除集成；同一批次必要修复复跑后立即回收，按实际结果提交并核B93原DoD。上一份获批临时库已回收，不能自行重建。下一步不重复已成功的实模、原生界面、真实dev迁移或纠错。

### 2026-12-10 工作台视觉一致性及窄窗实证

作者要求审查位置、间距、对齐、尺寸、统一审美并提供真实改前/改后对比。保持既定暖纸编辑驾驶舱与现 tokens，沿现 UI 组件收敛：顶栏弹性目标区分真实位置/原作者标题；操作轨道840px与自然语言740px分别居中、候选同原消息归属及滚动锚点不变；主输入/待答/采纳卡统一12px×16px内边距、位置关系12.5px次级色、快捷键保留元信息字号；实际长选项支持换行，缩小自由答复框默认占高；档案卷纲原文默认通过原生details渐进披露、章卡正文状态及操作统一底部对齐，不改真实动作权限、不清洗作者标题。同步41/43现行布局说明，不新增业务状态、数据结构、设计系统或视觉验收专用代码。已有作者标题含章号时仍可能同时显示位置与原名，未冒称消除存量重复。

1280×801同一隔离作品及会话原生截图：默认工作台改前 workbench-before.jpg SHA256=d05d173dc7f7e54e3365cbd541420970b98053f53175ee32a39a22c1a6789279，改后 workbench-after.jpg SHA256=8deed88e8adb937af8befbdab92891dd6c8cc3910ba04ae5eb249263ddfa05fd；档案展开改前 workbench-archive-before.jpg SHA256=405d5f3b0c20c852f36ab878757c9eedb1e54eb3c64f09900f0ab0c4c9739027，改后 workbench-archive-after.jpg SHA256=bf2cca09f0b2788b511658b9de64161510aa063bc0d1e51a8d72a0a5396afcb5。均已在作者会话交付。未新增创作请求；对话滚动位置受实际布局换行影响，不虚称像素逐项等同。

窄窗沿正式Tauri CLI配置覆盖临时指定880×540，不修改常规产品配置，实际原生880×541。初次启动脚本模板语法错误未执行；修正后 Job wc_job_6DI_AE6dvB2b2Hc_ 成功启动，真实默认工作台顶栏分行、阅读/导出/模型/档案及输入可达，workbench-narrow-after.jpg SHA256=a82da706246e12a41d09692ce505c5c8899c37f5a872e8cb4d9c304bfa71262f；初版档案贴右覆盖时实际发现发送区被半遮挡，workbench-narrow-archive-after.jpg SHA256=856ed9518a3d442422ad747cfb35764bda70a5b281b65c553c471d01f3fd4877。修正现 WorkbenchScreen/ArchiveDrawer 的 CSS 及语义属性：1024px及以下主动打开档案时完整覆盖顶栏以下工作区，后台创作区保持挂载与布局但 visibility:hidden，档案内容居中阅读轨道；不增加视口状态或弹窗。900px及以下顶栏分行；短窗口输入区限高滚动，长选项换行。最新真实窄窗 Job wc_job_oJjJDDbpOD7xeVp8，展开后 AX 确认只见档案/目录/卷纲及顶栏，发送与主文本区不在可见AX树；实际截图 workbench-narrow-archive-final.jpg SHA256=d772c03ea1a5bfaedce467a70826c767eab57b459a4701b34e2c11640b5a6f64，880×541，截图已交付。点击顶栏档案关闭后，AX确认主输入/发送/阅读及档案计数恢复；未填写草稿，保留挂载和草稿的代码边界已核但不代签真实非空草稿。卷纲折叠入口实际识别并聚焦成功，AXPress不受支持、Space亦因工具能力缺失未执行，完整展开保留人工复核；未用浏览器/脚本操作系统界面替代。长选项/多问题的本次新样式未做真实活动问题截图，现有组件直接测试通过，不为此重新启动模型或制造产品验收数据。

最新 pnpm check（14文件111/111）、类型/格式/Lint、pnpm build、git diff --check 均通过；Job wc_job_UsNYhbzhNBvOavou exit0。既有构建体积及Tauri import告警非阻断。视觉调整前后没有模型生成调用，当前日志仍116条。首轮对比 Job wc_job_1kjmpJ3fML29s_lf 超时后精确回收15626/15656组及临时配置；窄窗首轮 Job wc_job_6DI_AE6dvB2b2Hc_ lost 后精确回收残余后端23061及该轮配置；最终 Job wc_job_oJjJDDbpOD7xeVp8 确认25487启动器与子组25497/25533后主动TERM、exit143且NATIVE_VISUAL_LAUNCHER_CLOSED。实际复核4657/5768释放、临时配置及WAL/SHM/journal不存在、原Splash89914保留、原工作树唯一。现dev仍7作品/45章对象/44章槽/44稿，隔离作品已采纳正文仅3/4/7，quick_check=ok/FK无输出；启动恢复记录导致物理SHA变为400f93c792b53d1730fad73b36bdccdc7f2af09a151008484d3419bc4b4db6a5，不声称全库字节不变。未创建新DB或worktree、未修改作者作品内容、未commit/push。剩余：作者审阅真实对比及上述有限视觉复核边界，CP3当前后端集成须具体单库授权，之后分组提交/结案；不重复已通过的实模、迁移、纠错和原生已证场景。

### 2026-12-10 视觉验证尾项与干净候选提交

上轮复用隔离作品及既有会话，以正常Tauri开发配置覆盖取得880×541实际窗口。卷纲原生details入口经AX聚焦后Enter真实展开，截图 workbench-narrow-blueprint-expanded.jpg（SHA256 bd2eeea970e718da9d1e182e150956bf332027d32e982bb06105a23bde599141），完整卷纲正文可见，未新增操作、修改作者资产或授予macOS本地网络权限。关闭档案复见主输入及发送。此证补齐上节工具受限的卷纲展开项。

随后针对新版长选项在同一真实Tauri窗口进行有限创作准备交互，输入要求决定第5章冲突与节奏的两个问题并等待答复、禁止写正文或改作品。Run run_mxh38dls_3，session fed803aa-052e-495a-953b-73079d196cff，Splash local/Q5-PLE8；24条canonical消息、10次实际物理调用（累计126），工具read_archive5/read_chapter2/ask_author2/wait_for_author1，无propose_*、无采纳/注册原文。实际两个待答问题 q_mxh39cu5_ln / q_mxh39gkg_m0 各4个动作（含长选项与自由答复）；原生显示长选项换行和拟写第5章的同源前后文提示。真实截图 workbench-narrow-questions-before.jpg（SHA256 2cf3fd8f89033f3ff746aa4913f85ba299cd2e42e3d4b0bb072b71295ea630f1）暴露此前短窗整坞滚动使运行控制移出视口的问题。现仅修ComposerDock flex/min-height/问题卡收缩及独立滚动职责，短窗输入最大高度按可用空间限制，优先保留主输入/运行控件；无业务语义变更。修后 Job wc_job_rsOANXoO3-keTDQW 完整pnpm check及build成功（111/111，exit0）；窗口切换至其他应用工作空间，未取得修正后的活动问答原生截图，不冒签。上轮Job wc_job_nVrcEM9UrnMLxqcw核定27932/27942/27973后TERM，exit143且NATIVE_VISUAL_LAUNCHER_CLOSED，实际4657/5768及配置/数据库连接与辅助文件回收。主库SHA256=55e11afd0d4213cb756da84d16006a8deb3b88f147a541340830ad3101159c7a，7作品/45章对象/44章槽/44稿，隔离作品正式正文仍3/4/7且原稿ID与长度保持，quick_check=ok、FK无输出；持久交互最后状态awaiting_author，因bounded owner已关闭，不声称实时问题还可答或Run已正常取消。新一轮核对实际Registry owner与WorkbenchScreen openQuestions资格，确认不能把持久历史问题伪作新活动；Mac仍处于其他应用工作空间，未再启动桌面或调用模型。

本轮核现行quality-gates §2.3.1正式实测须干净候选，补齐48设计系统与41/43现役布局契约的一致性。按Review粒度分别建立 `0d1e0f3a`（41/43/48设计规范）、`b93193b19877641b6ccc7ee3a22c4ec6cc015202`（相互依赖的CP3同源投影和前端布局，22路径），正常pre-commit staged-diff，未更改全局hooks配置，未push。前序WIP通过/真实原生截图如实保留为原时点事实；本轮候选提交不等于签收，不提前标B93 done。已取得的核心文学/位置及常规、窄窗档案、卷纲、长选项换行不重做；只剩最后多问题空间修正的真实活动态原生复验和当前候选完整后端DB集成（需另明确批准唯一 `tmp/b93-cutover-validation.sqlite3`，46条正式迁移初始化合成库，同批必要修复复跑，关闭并回收）。在实际源码候选完成后以干净HEAD执行适用检查；最后回填真实证据及任务状态。无新库/工作树，不用作者开发库执行泛化测试，不用新建测试驱动或历史问题伪造实时状态。

干净候选正式无库门禁（2026-12-10）：实际受测HEAD `a02351520f265f91929ade46001b11917a3d8ffd`，执行前后工作区干净且HEAD一致，Job `wc_job_rFNSOqyS9uDaNewO` exit0。`mix compile --warnings-as-errors`、全仓格式检查、xref零环、arch_check通过；实际 WorkArchiveDirectory/SessionHistory/ProseMaterialBasis 无库25/25（seed867355），前端 `pnpm check`（14文件111/111）及 `pnpm build` 通过，既有构建体积和Tauri动静态导入警告保留。开发库SHA256 `55e11afd0d4213cb756da84d16006a8deb3b88f147a541340830ad3101159c7a` 未变，临时测试库及开发库辅助文件均不存在，未启动模型/桌面或另建资源。当前正式无库门禁已过；仅追加此文档证据，不再重复无库验证。活动问答修正后的原生截图与明确批准的完整DB测试仍未取得，不提前签收。

### 2026-12-10 当前候选完整后端门禁

作者明确批准仅一份 `tmp/b93-cutover-validation.sqlite3`，用于当前候选全部后端集成及同批必要复跑。本次实际以干净 HEAD `8bb605205899ca2e34817c06f14a9605be142241` 执行，产品源码与已通过无库门禁的 `a0235152` 同源。验证前确认唯一工作树、常驻库存在且无持有者、目标合成库及同源辅助文件不存在；创建 inode133990089，进程内使用普通初始化连接池运行当前正式 Ecto 迁移46/46（最大版本20261210000001），核空作品及 quick_check=ok；关闭初始化 Repo 后沿原 test Sandbox 执行 `mix test apps/novel_agent/test apps/novel_application/test apps/novel_common/test apps/novel_domain/test apps/novel_foundation/test apps/novel_persistence/test apps/novel_telemetry/test apps/novel_web/test --seed 0 --no-color`。Job `wc_job_R366MT5ciz1sH-V2` exit0，原始日志 `tmp/b93-cp3-final-integration.vs2BMv`；foundation14、common100、telemetry38、agent149、domain25、persistence53、application106、web39，合计524/524、0失败。含现役 WorkspaceChannel 实际位置观察重连、steer 后目标替换及 relative_position 同源比对用例。未发生需修复复跑的回归，执行前后 HEAD 一致且工作区干净。

成功后当次回收唯一获批合成库及同源 WAL/SHM/journal，独立复核均不存在；常驻开发库无持有者和辅助文件，SHA256=55e11afd0d4213cb756da84d16006a8deb3b88f147a541340830ad3101159c7a 未变，模型调用日志仍126条，唯一原工作树。无新桌面或模型调用，不重复已证场景。前端111/111与无库25/25、严格编译/格式/xref/架构/build 沿前节当前同源候选证据保留，不重复执行。工程门禁已全部通过，但不代签最后多问题短窗修正后的真实活动态原生视觉证据；此为唯一尚待的验收点，B93保留doing，不再申请数据库或重跑已证场景。此前真实多问题 Run 已失去 bounded owner，不能把历史问题伪作活动控件；后续仅在真实可操作桌面完成该项并按实际结果结案。此处文档回填不改变受测产品源码，不推送。

### 2026-12-10 最终原生多问题短窗验收与结案

以干净HEAD `1f279c50` 启动真实Tauri（临时CLI配置覆盖880×540，实际窗口880×541，不改产品配置），产品源码与已通过完整后端524/524的 `8bb60520` 及前端111/111的 `a0235152` 一致；独立核 `git diff --exit-code 8bb60520 HEAD -- apps frontend docs/design`。此前真正的活动Run已失去bounded owner，未伪造历史为实时；同一隔离作品《B93 验收 · 雨渡账册》、同一会话 fed803aa-052e-495a-953b-73079d196cff、同一创作准备自然输入，要求针对第5章冲突及节奏提出两个长句选项问题并等待，明确不写正文、不提交候选、不改作品。仍需通过现原生设置重选Splash local/Q5-PLE8，连接通过；重启返回Strata的既有现象不算已修。真实Run run_mxh47l9o_3，18次实际模型调用（累计126→144，最后恢复现场阶段未再调用），工具session_message_read10/read_archive3/read_chapter2/ask_author2/wait_for_author1；两个待答问题 q_mxh47zoi_5o、q_mxh4835p_61，各3个长文本选项和1个自由答复动作，明确 awaiting_author。无propose_*或register_author_content，无候选或正文采纳。

真实原生截图初次采集 SHA256=4c8482a4310b173919b29bff14cb407ce0a37230b59141d4e1337d49fe7be9b7；跨工具会话恢复原现场、确认同一Run仍等待答复，未重新发请求。AX查找获得两个实际自由答复框及两个回复按钮；聚焦第二个真实回复框后AX确认 focused=true、can_input_text=true，界面自动将对应回复框滚入独立问题区视口，主输入、前方2章暂无正文/最近前文第4章/后方1章已有正文（最近第7章）、停止及补充仍可见。最终截图 workbench-narrow-second-question-after.jpg（同字节交付别名 workbench-narrow-questions-after.jpg，SHA256=717e7e5ea33e6f69d45335c84da2933b0e0d7e8b795d6ec314a07583aa85ab88，880×541，58746字节）与旧真实问题截图 workbench-narrow-questions-before.jpg（SHA256=2cf3fd8f89033f3ff746aa4913f85ba299cd2e42e3d4b0bb072b71295ea630f1）在会话交付；两次是真实独立生成的同场景样本，不是同一模型输出的像素级差分。第二问题可达及控制保留达到最后短窗判据，不要求整个长问题卡和全部选项同时塞进有限高度。点击现停止按钮成功，随后的即时AX读取因界面更新失败，但独立查持久结果已为 cancelled / author_cancelled，canonical最终42条，无重复物化；未替作者选择回答。可见目标仍可能同时表达位置及自带章号的原作者标题；本次模型公开叙事有英文句子、阅读历史的调用成本较高，保留为真实体验反馈，不代签文学质量、文案语言治理或模型效率。

资源收口：确认启动器34245、后端34259、Tauri组34290及Vite34346身份，正常停止Run后向本次启动器TERM。原job wc_job_YacqRosYFoAzpFua在跨会话恢复后曾返回unknown_job，不能由job状态推断释放；独立实际核实原owner/组无残留、4657/5768释放、临时配置 ai-novel-b93-final.XXXXXX.json.OVds4oUGqI 不存在、dev库无连接持有者及WAL/SHM/journal、测试库及辅助文件不存在，原Splash89914/8000保留，唯一原工作树。现dev 7作品/45章对象/44章槽/44稿，隔离作品11章槽签名 f4151fb1cc3682c58a94ae07cf28d1d46cdd2ec5e352065f09cec6a8c56a7e1c 不变，正式3/4/7章仍为原稿ID及长度545/937/645；quick_check=ok、FK无输出。主库SHA256=465bf297d0d167a52a9be8f8a6ba0300eecff7228c372cce473385949adc8496，实际对话/恢复/取消记录使物理库有变化，不冒称整个库哈希不变。未新建库、worktree或修改产品源码，未再执行已通过的后端/前端检查。

**结案**：当前范围的CP0–CP4 设计、稳定结构和真实位置、作者控制、正式写读及原生有限样本、工程门禁、已有退役路径、分组提交和资源回收证据齐备；此前独立语义审读和真实跳写7/补写4的限定样本成立，作者侧最后展示缺口已补齐，B93 标记done。篇幅762/约400、整体文学质量、模型调用效率、存量作者标题/显示及语言等保留前述实际边界，由已有B91/B92/P1等相邻方向按实际必要性核定，不重新扩大本卡，不代签其它任务。移除NEXT的已完成B93候选，保留原B91主线及其它候选相对顺序，仅文档收口提交，不push。

### 正式空章纠错

**实际原生空章纠错已通过**。现役源码、实际合成数据库13→12纠错集成及前端门禁、现有开发库结构切换与资产保全、真实Tauri纠错入口、保留说明、取消与非空章无动作已验证；此前获批隔离作品第12章实际确认移出后，目录12→11，原12个章对象与其它资产保留，稳定身份和实际作者裁决已核。复用实际 detach/remove_slot 与原作者裁决事务，不删除章对象/子结构/原稿/设计/历史。非空章处置另按原计划；产品功能授权与处置真实作品数据的授权分开。本检查点已通过且纳入 afee6abb，原B93剩余作者侧展示边界见上节，不重复纠错验收。

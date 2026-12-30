# NEXT

> 只维护当前选择、候选顺序与启动条件。任务状态读原任务。全量历史去向见[全任务池复核 §19](2026-10-27-design-to-execution-reconciliation.md#19-全任务池的产品必要性与架构适配)，排期与原任务衔接见[统一创作决策 §23](2026-10-27-design-to-execution-reconciliation.md#23-统一创作决策的排期衔接)。创作指令与资料模型的任务对应见[§25](2026-10-27-design-to-execution-reconciliation.md#authoring-design-delivery)。按工具查[七组逐项去向](2026-10-27-design-to-execution-reconciliation.md#seven-tool-delivery)。按完整委托查[四层协作分工](2026-10-27-design-to-execution-reconciliation.md#authoring-vertical-review)。另见[本轮设计收尾与排期依据](2026-10-27-design-to-execution-reconciliation.md#authoring-queue-order)。

## 当前任务

| 任务 | 下一步 | 状态来源 |
|---|---|---|
| [VS-00G G1 · 同书换会话，主创仍知道要往哪里写](slices/VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) | 从同书新会话“接着写”入手。让当前进度、作者方向、有效规则及已有主线进入实际请求，验主创能接住旧线、允许无纲开写，并能区分只试一稿和正式改向。联动 [AU11](slices/AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) 和 [VS-00F 正常接续](slices/VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation)。 | [G1 原任务](slices/VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) · [百章复盘](slices/VS00D-G-GAP-RECONCILIATION.md#chapter100-observation) |

**首个完整场景**　新会话续写 → 作者只改一处 → 确认指定稿 → 重开后继续。对照[改口与版本](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs)和[原件、授权与回执](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#four-layer-handoff)。先验实际成稿与下一次取用，不强制立纲、人物出场或逐章重填资料。不对百章观察稿续写第 101 章。

## 后续候选

按可以单独核对的作者结果排序。每行回到一个原任务，顺位是接手优先级，同一场景可以一起做。单步通过不关闭整个父任务。开工时直接读本行的小文档，完整范围和依赖见同组总任务。已证实的作品损害、越权或阻断当前创作的问题立即前移。普通缺陷随原入口处理，资源和实施授权不随排期改变。

**从 G1 起随每个相关步骤核对**　下列四项各有自己的后续义务，复用同一次实际操作的证据，不要求逐个结案后才推进创作。

| 同场任务 | 当前核对范围 |
|---|---|
| [B57 · 作品材料与写入权限](slices/B57-sec-injection-boundary.md) | 先核材料权限、真实写入和可达反例。受控建库须另获授权，不恢复旧验收框架。 |
| [B71 · 工具正文流与最终范围](slices/B71-provider-message-fidelity/wire.md#instruction-wire) | 核主创、后台实际请求，正文与回执配对、提交和重开。保留原协议与 R19 的独立义务。 |
| [B42 · 模型是否真的查证](slices/B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) | 区分已供给、主动查证、实际采用及成稿。保留第 31、32 章归因和其他取证。 |
| [B82 · 真实模型交换证据](slices/B82-b71-golden-slice-evidence.md#三种协议的实际验证) | 本地 G3、G5 同源核真实拒绝、纠正、作者决定和下一请求。官方凭据另列，不挡本地创作。 |

**一、从“接着写”到改准、采用和跨会话续写**

G1 用现行入口先验。下列步骤按作者操作接入，首个场景需要哪一步就同场做，不等整组工具迁完。

| 顺位 | 原任务与本步目标 | 下一步与可核对的结果 |
|---|---|---|
| 1 | [AU11-1 · 接住当前委托](slices/AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) | 同书新会话只说“接着写”。主创会沿用方向和有效要求，讨论时不交稿，后台整理只处理其材料。联验[四层分工](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#four-layer-handoff)。 |
| 2 | [B95 §6 · 中断后接着写](slices/B95-long-history-bounded-supply.md#continuity-recovery) | 先对照第 94、100 章。找回已交稿、未完事项与手改，缺哪页补哪页。未知结果不重投，不靠作者盯窗口。 |
| 3 | [AU11-3 · 认准要写的章](slices/AU11-creative-partner-conversational-voice/read-location.md#reading-tools-delivery) | 05 查目录、选位置。对照跳写、空章位和已有空章，读上章不切换写作目标。 |
| 4 | [AU11-3 · 从线索找回正式原文](slices/AU11-creative-partner-conversational-voice/read-passages.md#read-book-passages) | 06 找到十章前的情节，07 续读同版原文。跨页不漏读，摘要不给改稿资格。 |
| 5 | [AU11-3 · 找回本次对话的原话](slices/AU11-creative-partner-conversational-voice/read-session.md#read-session-source) | 08 恢复本会话中的原话和操作结果，旧指示不当新授权。不跨会话读取私有消息。 |
| 6 | [AU11 · 起稿并交出检查过的版本](slices/AU11-creative-partner-conversational-voice/first-draft.md#new-prose-instructions) | 04 和 17 核[写前位置](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prewriting-position-policy)、[题名](slices/AU11-creative-partner-conversational-voice/first-draft.md#chapter-title-review)。无纲可写，[自检](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#chapter-self-check-delivery)以实际合并稿为准，作者只收到一次。见[交付步骤](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#handoff-integration)和[创作分工](slices/AU11-creative-partner-conversational-voice/tool-boundaries.md#prose-tool-review)。 |
| 7 | [AU11 · 找回指定稿与手改版](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-read-review) | [25A](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-search-review) 找到 25B 能读的同一原件。两份同名稿不串用，[BUG-034](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#bug-034) 复验内部编号不作正文命中。 |
| 8 | [AU11 · 指哪改哪](slices/AU11-creative-partner-conversational-voice/local-revision.md#revise-prose-review) | 18B 沿[同一底稿](slices/AU11-creative-partner-conversational-voice/local-revision.md#revision-delivery)保留手改和选区外原文。对照第 44、96 章，题文同稿、两处漏改分别复核。[专项审读](slices/AU11-creative-partner-conversational-voice/story-review.md#scene-language-review)按需进行。 |
| 9 | [AU11 · 回答后接着改](slices/AU11-creative-partner-conversational-voice/creative-questions.md#ask-author-review) | 23A 只问影响创作的选择。[24](slices/AU11-creative-partner-conversational-voice/creative-questions.md#resolve-question-review) 保留未答题，作者插话不丢底稿，[BUG-037](slices/AU11-creative-partner-conversational-voice/creative-questions.md#bug-037) 超时先查回。见[协作分工](slices/AU11-creative-partner-conversational-voice/tool-boundaries.md#author-collaboration-review)。 |
| 10 | [AU11 · 把确认题交给作者](slices/AU11-creative-partner-conversational-voice/confirmation.md#delivery-confirmation-review) | 23B 区分随稿发题、已有稿补问、逐件与择一。只读不催确认，同稿换题不转移旧授权。 |
| 11 | [AU11 · 让指定稿正式生效](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review) | 27A 采用指定版本，[27B](slices/AU11-creative-partner-conversational-voice/author-decision.md#discard-delivery-review) 舍弃只动获准的稿。[BUG-036](slices/AU11-creative-partner-conversational-voice/author-decision.md#bug-036) 核处置回执能查回。重开后沿正式稿写下一场。见[原件范围](slices/AU11-creative-partner-conversational-voice/tool-boundaries.md#delivery-tool-review)。 |
| 12 | [AU11 · 作者改方向后跟得上](slices/AU11-creative-partner-conversational-voice/direction.md#decision-read-review) | 20 查当前要求，21 的[新增](slices/AU11-creative-partner-conversational-voice/direction.md#decision-record-review)、[修订](slices/AU11-creative-partner-conversational-voice/direction.md#decision-revision-review)、[撤回](slices/AU11-creative-partner-conversational-voice/direction.md#decision-withdrawal-review)按真实范围生效。拿临时试稿和正式改向做对照。 |
| 13 | [AU11 · 留待以后再决定](slices/AU11-creative-partner-conversational-voice/deferred-decisions.md#deferred-choice-review) | 22A 暂缓，[22B 撤下或 22C 改期](slices/AU11-creative-partner-conversational-voice/deferred-decisions.md#withdraw-deferred-choice-review)。只改时机不算解决，不重复追问。 |
| 14 | [AU11 · 接完一章](slices/AU11-creative-partner-conversational-voice/append.md#append-prose-review) | 18A 合并原文和续稿后审读，核两个接点，采用只追加一次。已采用的上段不再追加。 |
| 15 | [AU11 · 整体改写及交前自修](slices/AU11-creative-partner-conversational-voice/rewrite.md#rewrite-prose-review) | 18C 核多场次序与原句。[17 新稿自修](slices/AU11-creative-partner-conversational-voice/rewrite.md#new-prose-rewrite)限原授权范围，与局改共用两轮，改完仍须复核。 |

**二、让人物、事实和时间在改稿后仍然可靠**

人物按身份、经历、纠错推进。后台迁移与真实事件同行，CP1 后 CP2、CP3 可并行，两者完成再验 CP4。时间与事实可按当前稿件的实际缺口穿插。

| 顺位 | 原任务与本步目标 | 下一步与可核对的结果 |
|---|---|---|
| 16 | [G2 · 分清同名人物](slices/VS-00G-fact-inventory-run/G2.md#character-profile-scope) | 09A、09B、10A、10B 先查身份，再建人或补传。只改指定人物，试稿不入档。沿[作品资料步骤](slices/VS-00G-fact-inventory-run.md#knowledge-delivery)核后续取用；另在 G2 原任务登记[人物小传整理规范复核](slices/VS-00G-fact-inventory-run/G2.md#character-biography-quality)，先核设计与实物再定规范，不改变当前 CP1 顺序。 |
| 17 | [B105 CP1 · 人物改口后刷新](slices/B105-authoring-hooks/CP1.md#hook-character) | 随 G2 验住处改口。作者立即查到新决定，后台小传只在成功后刷新。保留[首期迁移范围](slices/B105-authoring-hooks.md#hook-start)。 |
| 18 | [G3 · 经历能找到原句](slices/VS-00G-fact-inventory-run/G3.md#experience-implementation-scope) | 09C、13、14C 区分“取钱”和“已交钱”。只更正有据的概括，作者原话及独立出处不变。 |
| 19 | [B48 · 把经历归给正确的人](slices/B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery) | 随 G2、G3 验 14A 撤误归、14B 按作者改指，保护同名者和原文，迟到重整不复活错误。 |
| 20 | [B105 CP2 · 识别已经兑现的提案](slices/B105-authoring-hooks/CP2.md#hook-fulfilled) | CP1 后核正式概况或人物改动与旧提案的实际关系。部分兑现不算全部完成，不替作者采用。 |
| 21 | [B105 CP3 · 读章后补查经历](slices/B105-authoring-hooks/CP3.md#hook-reading) | CP1 后随 G3 读章。分页整理能让路，原文或归属换版后不沿旧页写回。 |
| 22 | [B105 CP4 · 验证中断和并发](slices/B105-authoring-hooks/CP4.md#hook-recovery) | CP2、CP3 完成后核跨书隔离、同模型互斥、重开只补缺项，再退役旧分派。 |
| 23 | [B67 · 改旧章后停用失效依据](slices/B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) | 沿 G3、G4 对照改前改后，保留独立证据和未决冲突。[按需查影响](slices/B67-revision-aware-ledger-maintenance/revision.md#impact-executor-audit)，16 沿[原件追查](slices/B67-revision-aware-ledger-maintenance/trace.md#source-trace-100)，不整批重做。见[第四组](slices/AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)。 |
| 24 | [B54 · 记住重要时间关系](slices/B54-continuity-time-and-state/capture.md#time-relation-instructions) | 按[时间资料分工](slices/B54-continuity-time-and-state/timeline.md#time-material-delivery)，用原件整理一条先后、日序或时长。自然语言能说明就不强求数字。 |
| 25 | [B54 · 纠正时间仍能追溯](slices/B54-continuity-time-and-state/corrections.md#time-correction-instructions) | 按[三项纠正职责](slices/B54-continuity-time-and-state/corrections.md#time-relation-correction)验改解释、撤误连和作者改口，重开后沿新证据计算。 |
| 26 | [B54 · 接住人物当时的处境](slices/B54-continuity-time-and-state/state.md#character-state-delivery) | 09E 按[状态范围](slices/B54-continuity-time-and-state/state.md#character-state-scope)核船期、交接及受伤后的动作。条件、推测和已经发生的变化分开用。 |
| 27 | [B54 · 跨章续写时能算清过去多久](slices/B54-continuity-time-and-state/timeline.md#time-tool-migration) | 核跨会话接续、时间推算和查证路径。保留 CP1a 未通过项，替代能力验证后再退原 15 入口。 |
| 28 | [B64 · 写旧章时不提前泄密](slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery) | 09F 按[人物认知范围](slices/B64-coordinate-aware-memory-consumption.md#knowledge-scope)对照同一消息两次揭示。区分当时事实、人物所知和读者已知，保留 CP3。 |

**三、让作品资料能修订、能在后文复用**

先核原件再补缺口。G4–G6 与 B101 分别验委托主创修订和作者亲自维护。人物关系在双方身份和来源可靠后即可推进。

| 顺位 | 原任务与本步目标 | 下一步与可核对的结果 |
|---|---|---|
| 29 | [G4 · 世界规则及例外](slices/VS-00G-fact-inventory-run/G4.md#worldbuilding-delivery) | 09G、11A、11B 按[规则范围](slices/VS-00G-fact-inventory-run/G4.md#worldbuilding-scope)核查阅、建立和替换。旧版停用，背景独立查改缺口保留。[规则分项](slices/VS-00G-fact-inventory-run/G4.md#world-rule-parts-delivery)有实际维护需要才触发。 |
| 30 | [G5 · 风格与创作约束](slices/VS-00G-fact-inventory-run/G5.md#writing-rule-tool-review) | 09H、11C、11D 区分[当章意见与长期要求](slices/VS-00G-fact-inventory-run/G5.md#writing-requirements-delivery)。只采用其中一份，下一章只沿用生效内容。 |
| 31 | [G6 · 区分发生的事与说法](slices/VS-00G-fact-inventory-run/G6-facts.md#plot-fact-scope) | 按[G6 读写分工](slices/VS-00G-fact-inventory-run/G6-shared.md#plot-tool-review)走 09I、12A。人物声称还款不等于已经归还，取材和交付要能核原文。 |
| 32 | [G6 · 保住未揭晓的悬念](slices/VS-00G-fact-inventory-run/G6-suspense.md#foreshadowing-scope) | 09J、12B 分开核已埋线索、后续回应和有意不揭晓。采用事实不连带采纳伏笔解释。 |
| 33 | [B101 · 作者亲自校稿](slices/B101-author-direct-work-asset-editing/proofreading.md#author-proofreading) | 先核已有编辑能力和准确章场。作者手改后，阅读、导出和下一次取材对准正式版本，不覆盖其他场。 |
| 34 | [B101 · 作者维护正式资料](slices/B101-author-direct-work-asset-editing/maintenance.md#formal-knowledge-maintenance) | 按[修订、撤下、恢复](slices/B101-author-direct-work-asset-editing/maintenance.md#formal-maintenance-cases)核直接操作与委托拟稿，沿用[已验概览](slices/B101-author-direct-work-asset-editing.md#分区保存与重开)，目录和各类资料的其余义务保留。 |
| 35 | [G5 · 只改一条生效写作要求](slices/VS-00G-fact-inventory-run/G5-revision.md#writing-requirement-revision-delivery) | 保留原类别和其他要求，核作者手改、正式换版及后继用稿。与 B101 [直接维护对照](slices/B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison)。 |
| 36 | [G6 · 纠正一条剧情事实](slices/VS-00G-fact-inventory-run/G6-fact-revision.md#plot-fact-revision-delivery) | 核证言、真实发生与历史版本。后文沿更正继续，不删除独立依据，不擅改旧正文。 |
| 37 | [G6 · 更改伏笔的去向](slices/VS-00G-fact-inventory-run/G6-suspense-revision.md#foreshadowing-revision-delivery) | 按已生效条目改指定线索，重开后能辨认新旧安排。作者改变方向时不按旧计划催回收。 |
| 38 | [B99 · 人物关系与阵营转折](slices/B99-character-and-faction-views.md#relationship-delivery) | 依 G2、B48 及 B101 的实际身份、来源和处置，按[关系分工](slices/B99-character-and-faction-views.md#relationship-scope)核 09D、10C 三项。两侧看到同一变化，图形与势力视图仍归原范围。 |

**四、扩展修订方式和规划协作**

已有入口可直接用于前面的真实场景。这一组完成各自独立的验收，所需能力若阻断前面的场景就一起接入。

| 顺位 | 原任务与本步目标 | 下一步与可核对的结果 |
|---|---|---|
| 39 | [B90 · 只调分段](slices/B90-application-formatting-capability.md#format-tool-delivery) | 与[AU11 的 18D](slices/AU11-creative-partner-conversational-voice/formatting.md#format-prose-review)核跨页边界、原字节、审过的预览、采用和重开。保留[排版原任务](slices/B90-application-formatting-capability.md#排版的当前材料与事务)。 |
| 40 | [AU11 · 保留作者原文](slices/AU11-creative-partner-conversational-voice/verbatim.md#verbatim-review) | 26 核原样登记及[BUG-035](slices/AU11-creative-partner-conversational-voice/verbatim.md#bug-035)。混合稿用“原信照录、前后重写”对照，不能按整份照录直接入书。 |
| 41 | [AU11-2 · 读方向、改简介](slices/AU11-creative-partner-conversational-voice/profile.md#profile-only-delivery) | 01、02 只改简介，不让读者提前知道结局，原目标与作者手改不丢。保留[各层规划原范围](slices/AU11-creative-partner-conversational-voice/planning.md#planning-tools-delivery)。 |
| 42 | [AU11-2 · 定下全书主线](slices/AU11-creative-partner-conversational-voice/book-outline.md#book-plan-delivery) | 03A 保留开放结局，正式改向后主创能接住。随[规划稿确认](slices/AU11-creative-partner-conversational-voice/confirmation.md#planning-confirmation-check)核已交稿不重问、不重交。 |
| 43 | [AU11-2 · 只改卷内第三项](slices/AU11-creative-partner-conversational-voice/volume-outline.md#volume-plan-delivery) | 03B 保留其他条目与作者手改，整卷分章一起决定，不创建正式章节。 |
| 44 | [AU11-2 · 只改一场的安排](slices/AU11-creative-partner-conversational-voice/chapter-outline.md#chapter-plan-delivery) | 03C 既有章纲只改指定场景，不改上层规划、不建立正文场。 |
| 45 | [AU11 · 只改实际目录](slices/AU11-creative-partner-conversational-voice/structure.md#structure-tool-review) | 19 用《旧墙》验建空章、留位置和调序。只要目录就不交分章表。 |
| 46 | [AU11 · 位置和章纲一起定](slices/AU11-creative-partner-conversational-voice/outline-structure.md#outline-directory-handoff) | 03C 与 19 对照简单插章和跨卷试排。一份联合稿按同一决定生效，下一次起稿不重复建章。 |

**五、带走完整作品，复核跨章效果**

阅读、统计和导出可用同一份已授权书稿提前取证。以同一版正式正文核对，预览不能代签。P2 扩量仍按条件区办理。

| 顺位 | 原任务与本步目标 | 下一步与可核对的结果 |
|---|---|---|
| 47 | [AU08 · 阅读失败与恢复](slices/AU08-file-level-closure.md#阅读失败与重读) | 从真实目录读准同一书、同一章，核空态、失败、重读及重开恢复。 |
| 48 | [P1 · 成稿数量与缺章](slices/P1-word-count-audit.md#现行阅读审计) | 用同一正式版本核有效字数、位置和缺章，合法跳写不报损坏，不设单章字数门槛。 |
| 49 | [AU10 · 导出完整性与失败](slices/AU10-workbench-recovery-taskstate.md#导出完整性与失败) | 与阅读和统计对照多章文件。验证失败、取消、重试和最终文件，保留现有已验行为。 |
| 50 | [AU03 · 从只读历史另开对话](slices/AU03-branch-from-history.md#从历史来源另开) | 核作者明确从某回合另开，原会话仍只读。普通换会话接写随 G1 先验。 |
| 51 | [B66 · 工作区备份与恢复](slices/B66-local-workspace-backup-restore.md#快照的当前桌面边界) | 高风险恢复或对外使用前核完整快照、会话及恢复。Markdown 导出不代替备份，建库需另获授权。 |
| 52 | [VS-00F · 阶段审读与作者改向](slices/VS-00F-five-ledgers-three-state/growth.md#growth-review-delivery) | 围绕[人物成长与关系](slices/VS-00F-five-ledgers-three-state/growth.md#growth-implementation-scope)、[伏笔](slices/VS-00F-five-ledgers-three-state/growth.md#suspense-review)核作者选择及后文。保留人物专项，[独立审读](slices/VS-00F-five-ledgers-three-state/growth.md#whole-book-review-hook)按原条件。 |
| 53 | [VS-00F · 对照人物与读者所知](slices/VS-00F-five-ledgers-three-state/perspective.md#knowledge-review) | 沿同一阶段稿核[时间安排](slices/VS-00F-five-ledgers-three-state/perspective.md#timeline-reading-review)、知情与揭示、[节奏和语言](slices/VS-00F-five-ledgers-three-state/perspective.md#scene-language-review)。给出有出处的建议，作者可保留偏离。 |

**六、按真实需求扩展持续创作和运行能力**

本段按独立工作的优先级排。启动、窗口、端口或协议若已阻断当次使用，随受影响的任务先处理。

| 顺位 | 原任务与本步目标 | 下一步与可核对的结果 |
|---|---|---|
| 54 | [B52 · 批量初稿](slices/B52-longrun-batch-draft.md#逐章交稿与恢复) | 先验两至三章只交初稿、取消及从未完章恢复，依赖单章交付可靠。长期批次保留 P4 范围。 |
| 55 | [B89 · 作者有界委托](slices/B89-author-controlled-execution.md#作者委托的最小闭环) | 核明确范围、期限、预算和可撤销的委托。只有自动正式写入才须先具备相应授权，不能从批量起草推定。 |
| 56 | [B50 · 按需独立复核](slices/B50-multi-agent-current-boundary.md#按需的独立复核) | 沿真实审读样本对照独立视角的新增发现、误报和成本。无足够收益不推广。 |
| 57 | [B85 · 模型窗口设置](slices/B85-model-context-window-settings.md#设置值与实际运行值) | 与 SU01 共查保存设置、重开和实际窗口。不以调大窗口替代 B95。 |
| 58 | [SU04 · 现役启动失败反馈](slices/SU04-desktop-sidecar-packaging.md#现役启动失败反馈) | 本机先核启停异常和资源释放。跨平台及正式打包依原条件。 |
| 59 | [B88 · 桌面服务端口](slices/B88-configurable-sidecar-port.md#端口与打包消费者) | 有实际配置或冲突需求时核桌面端口和本机连接，固定端口验证无需等它。 |
| 60 | [B83 · 供应商用量回报](slices/B83-vendor-stream-options-matrix.md#供应商用量的核对) | 区分用量返回、缺失和终止信号。缺失保留未知，官方接入依授权。 |
| 61 | [B98 · 本书资料库](slices/B98-work-reference-library.md) | 仅 CP0 设计。先明确本书参考材料的实际用途、来源和作品事实边界。 |
| 62 | [B97 · 作者个人素材](slices/B97-author-creative-assets.md) | 仅 CP0 设计。核作者原件及跨作品授权，与本书资料库分开。 |
| 63 | [B100 · 多模态创作能力设计](slices/B100-multimodal-authoring.md) | 仅 CP0 设计。从封面场景确认实际需求，不据此启动实施。 |
| 64 | [SU03 · 助手昵称必要性复核](slices/SU03-file-level-closure.md#助手昵称的现役产品必要性) | 核作品级昵称的真实偏好与现役入口。是否恢复另按原任务裁决。 |

## 阻塞与条件项

- [B92 · 章级创作用例](slices/B92-creative-capability-effectiveness-audit/chapter-use.md#chapter-use-case-convergence)的既有验收保留，显式结构合并仍按真实需求触发。[下一章任务建议](slices/B92-creative-capability-effectiveness-audit/chapter-use.md#next-chapter-suggestion)随 AU11 核正常接续与改向。[资料与工具的必要性归因](slices/B92-creative-capability-effectiveness-audit/creative-value.md#authoring-value-cases)与[七组协作效果](slices/B92-creative-capability-effectiveness-audit/tool-evidence.md#seven-tool-comparison)随首批相关场景复核，独立调整依实际缺口与作者裁决推进。[额外查证的收益](slices/B92-creative-capability-effectiveness-audit/creative-value.md#hook-delivery)随 AU11 和 G3 对照。
- [S5《雾渡》第七章](slices/VS00D-G-GAP-RECONCILIATION.md#s5-第七章再修与取材回查)的四稿等作者选择后再处理相应写入与续章。不阻塞 G1。《天龙八部神游记》百章观察已收口，不追加第 101 章。合成书稿的统一问答、暂缓重提及沈砚旧稿核查可依原任务独立推进。其余协议实测、重开阅读和启动器停止后遗留进程问题见[原任务](slices/VS00D-G-GAP-RECONCILIATION.md#领域对象与模型请求结构保真治理2026-12-11doing)。
- [B102 通用能力消费实验](slices/B102-application-capability-consumption.md)暂停。其他领域也出现可复现的共性应用缺口时再评估。
- [B95 长历史合法退出与有界工作上下文](slices/B95-long-history-bounded-supply.md#当前阶段核查与启动条件2026-12-11)的中断恢复按上方 B95 §6 推进。其余 Token 和规模优化仍延期至持续稳定产出合格小说。已有容量、安全、整理和合法回查边界保留，不以候选排序扩大原授权。
- [B103 超长篇容量与派生数据治理](slices/B103-long-work-scale-and-storage.md)的 Clean 已结束。50/100章观察已收口，复用现书与日志的初步规模、查询和保留数据趋势见[百章复盘](slices/VS00D-G-GAP-RECONCILIATION.md#chapter100-observation)。P2 扩大前按原任务设计范围核容量专项的真实必要性与资源授权。不建库、不提前实施、不代签真实文学能力。
- [B104 主创 Agent 动态执行计划与进度反馈](slices/B104-agent-dynamic-plan-feedback.md)按复杂任务的真实进度反馈需求核设计优先级，Clean 已结束但独立设计/实施尚未启动。普通写章或 P2 无须等它，保留全书大纲的独立职责。
- [R19 公开叙事流与正式消息接管专项](slices/B87-model-interaction-request-projection/R19.md#2026-12-09-既有能力回归同源流式接管专项修复尚未闭环)已有机制修复，原生与实际事务补证需具体资源授权。与 B71/B82 共享符合范围的真实证据，不重开 B87 整批。
- [SU01 模型配置保存与恢复](slices/SU01-file-level-closure.md#剩余验收阻塞2026-12-10)的非法端点及合成 key 原生验收待空闲 Mac 与合法输入/人工辅助，不阻塞无 key 本机模型路径。B85 仅负责窗口设置独有义务。
- [B55 风格与偏好](slices/B55-style-objects-and-consumption.md)、[B56 质量提醒与七项自动化](slices/B56-quality-maintenance-gates.md#automation-delivery)按 VS-00F/B67/P1 真实场景核各自独立机制。[每章全要素自检](slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)与[独立自检结果提交](slices/B56-quality-maintenance-gates.md#review-return-choice)随 AU11 核成稿回读、逐项覆盖、同版交付、最多两轮自主修订及停改后的处置。核分段覆盖、结果复用、[工具声明、反馈](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#chapter-self-check-delivery)及交稿衔接。B56 CP3 仍待 B54 的实际时间与时点状态能力。
- [B27 模型语义](slices/B27-systematic-prompt-and-intent-integration.md#2026-12-04-r08-限域结案后的模型语义残余承接)保留 M02/M18 失败和独立复验条件。不把模型选型或理解力评估作当前专项。Q3C 已按现役原文登记范围结案。新的实际作者来源缺陷回相应 owner。[I10 文学盲评](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排)待适格样本与作者指定评审。
- [B82](slices/B82-b71-golden-slice-evidence.md) 的官方 Responses/Anthropic 实模、[B83](slices/B83-vendor-stream-options-matrix.md) 官方用量选项待对应凭证/授权。本地可执行小节已列候选。
- [B79 书稿迁入](slices/B79-work-import-and-analysis.md)待作者确认启动。[B84 平台和工程余项](slices/B84-web-slow-tests-and-arch-debt.md)依原作者恢复条件。[B65 打包版来源](slices/B65-local-http-websocket-origin-boundary.md)与 [SU04 跨平台/签名余项](slices/SU04-desktop-sidecar-packaging.md#未闭环--后续)依各自设备、证书、外部取证条件，本机可独立部分见候选。
- [B78 职责债务](slices/B78-module-size-debt.md)随具体业务冲突触发，[B72 语料](slices/B72-author-behavior-offline-corpus-expansion.md)待现役消费者，[B53 后续长篇里程碑](slices/B53-p2-500k-milestone.md)、[B68 经验规则](slices/B68-experience-rule-governance.md)、[B77 常驻目标研究](slices/B77-goal-centric-runtime-architecture.md)保留原延期条件。其中 B53 在现役 P1 完整创作闭环与容量/恢复关键风险核定后，经作者预算/排期确认进入 P2 实证。P3/P4 原规模承诺保持。
- 原队列其它未排期、已转交和条件项按[全量去向](2026-10-27-design-to-execution-reconciliation.md#没有单独文件的工作项)及[§19 逐项处置](2026-10-27-design-to-execution-reconciliation.md#19-全任务池的产品必要性与架构适配)回查，不因未进入候选而销账。任何新库、工作树、真实作者内容及外部资源仍须原具体授权。

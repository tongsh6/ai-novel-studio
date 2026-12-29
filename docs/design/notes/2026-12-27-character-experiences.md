# 人物经历定稿时的设计与实现对照

> 2026-12-27。[人物经历模型](../domain/36-character-experiences.md)已定稿，含共享事件、独立经历和全部 22 项资料。这里保留依据、任务、源码和实际请求样本。

[已有设计](#1-愿景与已有设计) · [任务](#2-已有任务与观察) · [当前实现](#3-当前实现) · [完整定稿](../domain/36-character-experiences.md#2-经历资料明细)

## 1. 愿景与已有设计

**作者需要的结果**　写一场重逢，主创能查清两人上次见面时谁曾经失约，谁亲眼看见了什么，谁只听到了别人的说法。改掉旧章的一句话后，主创能接着写，也能解释哪一条判断需要改变。按[愿景 §2.4、§2.5、§2.7](../00-vision-and-engineering-roadmap.md#L129)保留自主求证、有效场景和作者决定。安静的一次照料、一句没说出口的道歉也可能值得回查。

| 已有设计 | 已经规定的内容 | 对人物经历的意义 |
|---|---|---|
| [08 小说要素模型](../08-novel-element-model.md#L114) | 设计、实现、进度三态。E23–E29 涉及行动、目标、信息差、对白、内心戏。E31–E37 涉及连续性、伏笔、弧光、冲突、知情、情绪和承诺 | 章纲里打算让她说出秘密，与正文中她实际说出口分别核对 |
| [22 连续性 §7](../domain/22-continuity-model.md#L196)、[34 §4.12–4.13](../domain/34-novel-element-field-priority.md#412-timeline_event) | 事件考虑类型、叙述位置、故事时间、受影响对象和因果说明。状态回答某时点什么成立 | “交出钥匙”是一件事。“第八章钥匙在谁手里”还需核对有无后续转手 |
| [创作坐标](../08-novel-element-model.md#L265)、[连续性 §7.6](../domain/22-continuity-model.md#L246) | 事情发生时间、读者读到的位置、人物获知时间和作者改稿顺序分开。人物陈述和事件真相分开。允许时间模糊或未知 | 倒叙可以在第十章写出童年往事。后文可供主创查阅，不能让当时的人物提前知情 |
| [35 长期资料第 10、31–33 项](../domain/35-character-profile.md#32-来历与辨识特征) | 长期资料可概括塑造人物的过往。小传、成长和习得规划另有职责 | 过往的重要性由人物塑造解释，具体发生过什么回到对应出处 |
| [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#L27)、[ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md#L25)、[人物页](../ui/43-structure-panel.md#52-人物档案与书中经历) | 正式正文可直接使用，经历按需选段和纠正，人物可以没有小传。姓名命中、原文言行、正式身份和作者决定分开 | 查到称呼仅说明出现字样。AI 整理可查原文，不能凭同名合并人物、改小传或确认长期别名 |
| [作品变化任务队列](../domain/25-maintenance-hooks.md#作品变化任务队列)、[VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md) | 前台创作优先，后台按材料范围整理，正式写入核作者授权和真实结果 | 查看现存整理无需再请作者采纳。正文、设定与稿件各按本身的资格处理 |

## 2. 已有任务与观察

| 任务 | 已有证据和未覆盖的部分 |
|---|---|
| [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L63) | 有从书稿提取言行及换会话再读原句的记录。选段成功不能证明人物经历完整 |
| [B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L228) | 单处否定、恢复、改指另一人、后到整理不得冲掉作者纠正已有局部实窗记录。只裁定这一处 |
| [B54](../../../tasks/slices/B54-continuity-time-and-state.md#L3)、[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) | 局部时间关系有实现。跨章事件归并、指定旧章时哪些说法成立和完整状态查询仍需分别核实 |
| [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 删除第一章告知后，第二章独立告知及作者的其他决定保留，已有专项记录。未据此推定各种派生结论都会自动修订 |
| [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L68) | 已记录“将转述写成亲历”和人物知情缺少来路。说明要检查成稿如何使用材料 |
| [B99](../../../tasks/slices/B99-character-and-faction-views.md)、[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决) | 关系视图与阶段审读分别承接关系、转折和成长判断。按[当前架构裁决](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md#L138)保留产品需求，旧账本机制已退役 |

[当前排期](../../../tasks/NEXT.md#当前任务)仍为 P1 连续创作观察。上表区分原任务的历史验证与未完成范围，本次没有复跑这些验收。

## 3. 当前实现

本节按本地 `2ea50ab5` 生产代码及一组已有实际请求核对。[第三组工具审阅稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#knowledge-tool-instructions)尚未替换当前入口。

| 环节 | 能做到哪里 | 边界 |
|---|---|---|
| 前台整理 | [record_character_passage](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L10)从本次真实的 `read_chapter` 结果选择完整段落。给出原文称呼、单句概括、读章引用和言行段引用，必要时再选同一页的姓名依据段 | `event` 是这一处言行的自然语言概括。没有独立的跨章事件身份。两个依据不在同一页时，不能拼成当前工具的一条确定归属 |
| 来源及版本 | [CharacterPassage.select](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)保留 `name`、`event`、`quote`、`chapter_id`、`source_hash`、`segment_ref`、`source_observation`。跨段另留相对位置和必要上下文校验依据 | 段落和名称可以核验。名称依据来自原文称呼，不能代替人物编号或对指代、动机、真相的判断 |
| 后台整理 | [ReviewAnalysis](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L189)逐条核查本页材料，[WorkReview](../../../apps/novel_application/lib/novel_application/work_review.ex#L78)按章节版本与进度合并可用结果 | 可以一页没有选段。已经处理一页、读完整章和识别出某人全部经历是三件事 |
| 查阅 | [ReadingProjectionRepo](../../../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex#L98)汇合本书已提交的前台记录与后台整理，按现目录倒序核对。[read_archive](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L341) 的 `character_passages` 支持全书或指定章。[人物页](../../../frontend/src/components/archive/PeoplePanel.tsx#L231)可见原句、名称出处和作者纠正 | 倒序指书稿顺序。尚不能按正式人物编号保证查全跨章经历，也不能从无记录断言没发生 |
| 归属纠正 | [correct_character_passage](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L60)核对已读记录和真实来源。模型可据当前原文撤下 AI 误认。恢复、改指或覆盖作者归属需要作者依据。[读章](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L124)附该页实际作者纠正 | `retract`、`restore`、`replace` 只处理具体归属。没有独立的“人物没认错，只改概括”操作，也没有把多段变为一条正式经历的操作 |
| 改稿后的查阅 | [CharacterPassage.adjudicate](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46)核当前章、原段和必要语境。版本变化后只有仍能唯一定位的原段才沿用。原文和作者改指分别保留 | 这是原段有效性的检查。另一章改写造成的解释变化仍需阅读和判断 |
| 其他可复用资料 | [作者决定](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L105)、[剧情事实](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[局部时间分析](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L51)都可贡献依据 | 分析内的事件编号只在该次分析使用。[现行取材引用](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437)未把人物选段列为可独立声明的类别。依据正式正文写稿时应回查实际原文 |

**一组真实请求**　只读核对本机 2026-12-26 的主创调用记录，第 39 章所在运行 `run_my4j97f0_3`，第 480–483 行。一次读章后，选中 t70 的调用成功。选 t22 时该段不含所填称呼，首次也未选其他名称依据，回执为 `unavailable`。后续以 t59 作为同页称呼依据再次提交 t22，回执成功且含 `context_basis`。这些回执证明真实段落和依据可核验，不能证明模型对所有指代都判断正确。样本只说明这一次调用，未复制日志或作者正文。

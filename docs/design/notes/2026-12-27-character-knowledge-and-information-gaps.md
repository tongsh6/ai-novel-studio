# 人物认知与信息差定稿时的设计与实现对照

> 2026-12-27。[人物认知与信息差模型](../domain/39-character-knowledge-and-information-gaps.md)已按方案 C 定稿。本页保留当时的创作目标、设计、任务和生产路径核对记录。

[创作目标](#1-先看主创需要写出什么) · [已有设计与任务](#2-已有设计与任务) · [当前实现与证据](#3-当前实现与观察) · [完整定稿](../domain/39-character-knowledge-and-information-gaps.md#2-资料与创作判断)

## 1. 先看主创需要写出什么

作者说“弟弟都听说了，怎么一见面还是跟没事一样？我想让读者看得出他心疼，但别让姐姐发现”。主创首先要判断这场戏的情感效果。弟弟能知道多少，什么动作会露馅，读者能从哪里看出他的克制，下一场还有什么值得期待，都会影响落笔。

下表取自本次会话已确认的[共同身份与主创职责](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)、[四项工具设计原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)、[愿景 §2.4–2.7](../00-vision-and-engineering-roadmap.md#L129)。右列是用这些目标评价本次方案的方法。

| 已定目标 | 怎样判断本次设计有价值 |
|---|---|
| 专业小说家，写好眼前这一场 | 人物从自己的所见、误解和顾虑出发行动。信息差能让一句问话有潜台词，让一场安静的戏也值得读 |
| 全书创作统筹 | 知道哪些疑问牵动读者，何处要推进、兑现、误导或继续留白。能从后文反查早先铺垫，区分有意隐瞒和忘了交代 |
| 作者主权与创作自主性 | 尊重作者决定及改口，保留尚未选定的真相。能在委托中自主完成创意和修稿，沿用已认可的长处，不把日常写作变成资料录入或层层确认 |
| 长篇持续协作 | 同书换会话、换视角、回写旧章、改一处告知后仍能接着写。靠有效来源和有针对性的查证恢复上下文，不要求作者反复解释，不要求每轮携带全书 |
| 降低模型误用概率 | 工具按小说家的意图提供，读、整理、提议和正式改动各负其责。Application 核本书、会话、对象、版本和授权。查阅后文不把答案自动送进角色头脑 |

这项设计服务于第三组作品知识管理，也要能被第一组规划、第二组阅读、写稿、改稿和阶段审读共同使用。对照标准是成稿、后续衔接和作者少做了哪些重复纠正。

## 2. 已有设计与任务

### 2.1 现有设计已经要求什么

| 项目依据 | 已有要求 | 还需细化的地方 |
|---|---|---|
| [08 小说要素 E25、E35](../08-novel-element-model.md#L114)与[三态](../08-novel-element-model.md#L137) | 场内区分人物、读者及本场揭示。全书区分真相、各人所知和读者已知。规划、正文实现和实际进度分别对照 | 同一条消息可能只传了一部分，有人相信，有人怀疑，还有人故意说反话 |
| [08 创作坐标](../08-novel-element-model.md#L279)、[22 连续性 §7.6](../domain/22-continuity-model.md#L246) | 事件发生、人物获知、读者看到、应用编辑时间独立。人物说法、真实事件和计划须保留出处和性质 | 回写旧章、插叙、同一场对白前后和多个视角的切换 |
| [34 §4.13](../domain/34-novel-element-field-priority.md#413-state_snapshot)、[质量设计 §6.5](../quality/31-novel-quality-gates.md#65-信息越界检查) | 覆盖人物认知、公开与隐藏范围、禁提前和逐步揭示。旧质量设计关注人物据未知信息行动、读者提前获知、旁白泄露 | 需要辨别有意让读者先知道、只埋线索、人物诈问和真正违反作者要求。旧检查动作不能当作现行自动拦截 |
| [旧 VS-00F §2.4](../contracts/VS-00F-five-ledgers-three-state-contract-pack.md#L72) | 以一项事实为主体，曾设计一句事实、读者是否知道及揭示章、关键人物与获知章、计划揭示点。无可靠判定源时，旧实现明确留空知情项 | 一章前后知道的内容可能不同。“见过信封”也不能推成“知道信的内容” |
| [ADR-0037](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md#L138)、[统一主创审读路径](../contracts/VS-00F-five-ledgers-three-state-contract-pack.md#统一主-agent-下的审读路径) | 旧五本账及自动对账机制已经退役。保留对照已有规划、正文和作者选择的创作职责，优先使用真实原件和当前主创 | 不能把旧枚举、旧表或曾经完成的任务直接当作今天的能力 |

与前四个人物模型的分工和原有八项认知与揭示要求的对应关系，见[定稿第 1 节](../domain/39-character-knowledge-and-information-gaps.md#11-与其他人物模型的分工)。

### 2.2 任务承接

- [VS00F 历史信息账任务](../../../tasks/slices/VS00F-information-ledger.md)的完成只对应当时范围。当前[VS-00F 长篇审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)保留跨章知情与揭示对照，整体仍待推进。
- [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run.md)、[B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L228)承接身份、已定资料、经历和局部归属纠正。[B54](../../../tasks/slices/B54-continuity-time-and-state/basis.md#L33)、[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)、[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30)承接时点、适用范围、回改与独立出处。
- [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L68)已有将转述写成亲历、角色获知缺来路的反例。[B42](../../../tasks/slices/B42-model-behavior-evidence-tier.md)要求分查资料能否获得、是否进入实际请求和如何使用。[B56](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)保留七项后续自动能力。当前排期仍以 [NEXT](../../../tasks/NEXT.md#当前任务)为准。

## 3. 当前实现与观察

### 3.1 现有生产入口

核对本地 `27c3dde2` 的生产路径。没有找到完整的“按某条消息查各方所知”或“按某人物和时点回溯获知过程”的专门读写机制。现有材料足以支持不少按需判断。

| 入口 | 当前能够提供 | 仍需注意 |
|---|---|---|
| [当前主创指令](../../../apps/novel_application/lib/novel_application/session_history.ex#L17) | 已要求分清真相、人物当时所知、读者能察觉的事，保留矛盾和留白 | 指令存在不能证明每次成稿都做到了。[本次定稿的完整系统指令](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review)与当前实发版本分开 |
| [大纲领域字段](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8)、[章场设计](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L99) | 全书 `revelation_order`、章 `information_release`、场 `reader_learns`、`protagonist_learns`、`remains_hidden`。还可写 `agendas`、`hidden_conflict` | 能规划主角与读者的获知和保留项。其他人的情况可以写入文字，尚无按每个参与人物和实际原句核定变化的保证 |
| [作者决定](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45)、[档案分类](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L20)、[设定与剧情事实](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6) | 保存作者明确的方向、否定、条件和留白，按范围读取有效取舍、档案、伏笔、规则及大纲 | 能保存“等她亲眼看见再揭开”，还需要核查是否确有这个触发事件、谁看见、看到多少 |
| [言行选段](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L10)、[当前读章](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L124)、[后台整理](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L9) | 回查原句、说话人线索和作者局部纠正，后台区分人物说法、猜测、计划和已发生的事 | 原文存在不证明每个在场的人都听清、理解、采信。姓名命中不能直接认人 |
| [时间比较](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L51)、[材料依据](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437) | 核实可用来源和版本，比较有依据的事件先后。提案可引用正式材料 | 模型读过后文、时间计算成功、稿件引用了某章，都不能直接授予人物新知识 |

### 3.2 两个实际案例

**跨会话保留揭示条件。** [原任务记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3206)中，作者采纳原稿并要求等阿禾亲眼看见有人用那撮药再揭开用途。应用分开记录采用稿件与独立条件。同书新会话中主创查决定、读原章，回答怎样展开和什么先不揭开。该次只讨论了写法，不能据此宣称第二章已写好或应用已自动判定条件满足。

**听闻误写成亲见。** 本次只读核对 2026-12-25 本机主创记录第 773–777 行及[第 23 章原任务](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4017)。作者指出两人只听过名册，未亲自看到新墨和名字，不能凭新听到的人名直接认同。首稿分两页读完，共 6,642 字。模型沿原稿提交 8 处片段修订，修订稿中把亲眼认定收回到听说和猜测。后续实际回读了 6,746 字中的前 6,000 字。原任务还记有其他改动，不能将全部修改归为认知问题，也不能把部分回读当成全稿复核。

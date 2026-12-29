# 人物动态状态定稿时的设计与实现对照

> 2026-12-27。[人物动态状态模型](../domain/38-character-dynamic-state.md)已按方案 C 定稿。此处保留已有设计、任务、源码和第 47 章样本，与后续实施分别核对。

[已有设计](#1-愿景与已有设计) · [已有任务](#2-已有任务) · [当前实现与样本](#3-当前实现与实际样本) · [完整定稿](../domain/38-character-dynamic-state.md#2-状态资料明细)

## 1. 愿景与已有设计

**作者需要的结果。** 查到“她受过伤”之后，写这一场还要知道受伤在出门之前还是之后，伤的是哪只手，刚交给同伴的刀还能不能拔出来。回写前一章时，要能回到当时的身体、处境和所知。作者不必每次续写都重报一次人物现状。依据[愿景 §2.4、§2.5、§2.7](../00-vision-and-engineering-roadmap.md#L129)和[产出目标 §4.4、P2](../../product/novel-output-milestones.md#L102)。

| 依据 | 已有设计 | 对本次的约束 |
|---|---|---|
| [08 小说要素与创作坐标](../08-novel-element-model.md#L265) | E31 连续性、E35 信息与章场级行动、视角相关。区分设计、正文实现和进度。人物状态是位置上的派生事实 | 先定位写作目标，单独核对故事先后、叙述顺序、人物何时获知、作者何时改稿。后文可以帮助校对 |
| [21 人物对象](../domain/21-novel-object-model.md#L348)、[22 §6](../domain/22-continuity-model.md#6-state_snapshot) | 人物承载长期档案和状态查阅入口。卷、章、场可作定位依据，状态只取重要且相关的部分，范围还包括关系、物件、地点、势力与全书 | 可同时查几种对象，避免在人物资料中复制所有对象的历史 |
| [22 §7.6](../domain/22-continuity-model.md#L246)与[B54 已确认方向](../../../tasks/slices/B54-continuity-time-and-state/cp1.md#L9) | 以真实出处、事件、时间关系和目标时点进行查询。先后可证且范围充分时，较晚适用的变化可更新此前结论。交接缺失、身份不明、时间矛盾时保留条件或未知 | 已确认方向允许按需查询。持久化方式和具体状态行为还需验证。早期文档中的状态枚举和历史维护机制不作为现役实现 |
| [35 人物长期资料](../domain/35-character-profile.md#3-资料明细) | 年龄参照、长期身体特征、职业、习惯、欲望等 | 档案能说明他受过怎样的训练，现场能否施展还取决于伤势、条件和资源 |
| [36 经历第 17–22 项](../domain/36-character-experiences.md#23-有后续影响时关联的内容) | 关键变化有出处，允许多个人对同一件事有不同体验 | “她接过钥匙”属于经历。问“开门前钥匙在谁手上”需继续核对中间变化 |
| [37 关系第 23 项](../domain/37-character-relationships.md#24-共同经历与关系演变) | 关系按目标时点汇合名分、单方态度和关键经历 | 需要判断能不能向师父求助时，取用当时相关的关系。保持双方各自的理解 |

原设计 17 项与 27 项资料明细的[对应表](../domain/38-character-dynamic-state.md#13-原有-17-项如何承接)已随正文定稿。

## 2. 已有任务

| 任务 | 已经核到的范围 | 仍需区别的部分 |
|---|---|---|
| [B54 故事时间与时点状态](../../../tasks/slices/B54-continuity-time-and-state.md#L3) | 进行中。CP0 已选方案 C，CP1a 有局部时间计算、来源绑定和协议验证，真实消费仍有失败记录 | CP1b 才具体核定时点状态。未知或有争议的关系不能靠存储方式消除 |
| [B64 指定章节的事实窗口](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) | 关注回写旧章时规则与事实是否适用 | 不能从历史测试结果推定当前主创已经能按场内动作前后查状态 |
| [B67 修订后的有效依据](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 第一章旧告知删除、第二章独立告知和其他作者决定保留，已有局部实窗记录 | 跨章多种状态的全部后续影响尚未因此验证 |
| [B92 创作有效性](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L68)、[B42 求证](../../../tasks/slices/B42-model-behavior-evidence-tier.md)、[B56 质量检查](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation) | 核对材料是否真正送达、模型如何使用、是否仍有时间和知情错误 | 自动时间线和连续性审读有后续需求，本次不另加固定检查流程和写作门槛 |

排期仍见 [NEXT](../../../tasks/NEXT.md#当前任务)，当前为 P1 连续创作观察。任务记录、设计确认、代码可达和实际创作效果分别判断。

## 3. 当前实现与实际样本

### 3.1 实际能读和计算的内容

核对本地 `27c3dde2` 的生产路径。未发现可传入“本书某人物、指定故事时点、所问属性”并返回有据状态的完整查询，亦未发现通用的独立人物状态写入口。

| 现有能力 | 已经能做什么 | 限制 |
|---|---|---|
| [人物档案](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)、[作者决定](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45) | 可定位人物、读长期资料，保存和调整有范围的作者决定 | 人物表的 `status` 记录采纳情况。它不能回答这个人在书中是生是死。全书或章级的作者决定也不自动确定某个动作前后 |
| [读章与原段](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L124)、[选段与改稿核对](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46)、[档案读口](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L341) | 可读正文、查局部言行、原称和作者纠正，能在原文版本变化后复查选段 | 原段仍然成立，也可能已有后续归还、换人、离开。未查到选段不能证明没有转移 |
| [故事时间工具](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L51)、[StoryTimeline](../../../apps/novel_domain/lib/novel_domain/story_timeline.ex#L43) | `analyze_story_time` 只读比较带证据的局部事件，区分叙述、陈述、计划、假设。可得先后、时长界限、未知或约束冲突 | 事件标识只在这次分析内有效。证明 A 早于 B 不能证明物品已交接。计算结果依赖提供的解释，交付稿不能当正式正文 |
| [设定类型](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L5)、[记忆资料](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L12)、[实际规则读取](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267) | 现有世界规则、剧情事实、伏笔、文风、创作限制。作者可据此确定特定要求 | B54 和 B64 的较早记录提过旧有效期字段。现行资料结构与查询未提供通用时点状态值，不能沿用历史字段说明宣称已实现 |
| [卷章场计划](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8)、[工具目录](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L20) | 可以查角色目标、变化、场景议程、情绪、信息释放和后果等规划 | 计划写了要抵达、痊愈、揭密，仍须核对实际写到哪里。新定稿的领域模型没有自动变成工具参数 |

### 3.2 第 47 章的两个问题

只读核对 2026-12-27 本机主创调用记录第 115–123 行及[第 47 章修订与正式采纳记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4406)。没有另外运行模型或复制日志。

1. **札记去向。** 第 117 行实际请求已包含第三章 4,308 字完整读章结果，写稿也声明采用这一章。第三章 t50 是韩岳勋关于札记失踪的陈述。第 47 章该稿仍写出那半页也在匣内的说法。作者随后明确札记在遇袭前已丢，爷爷与札记下落都待查。第 120 行后稿分开两件事，第 123 行对同一稿的采纳回执为 `adopted`。仅凭有人抬走油布包裹，不能补出里面是札记或爷爷。
2. **人物位置。** 同一份已选正文只写到提议改住和“往谷西去”。[原观察](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4415)记录终答把搬去谷西说成已完成。接写时可以推进他们前往谷西，不能凭那段终答断定此前已经入住。

前一例中，材料已送达、已列为依据，仍发生误用。后一例中，交付说明越过正文。两者都不足以单独证明需要新表、更多固定提示或一套自动拦截。

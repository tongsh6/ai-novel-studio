# 人物关系定稿时的设计与实现对照

> 2026-12-27。[人物关系模型](../domain/37-character-relationships.md)已按方案 C 定稿。此处保留原有设计、任务、当时的源码及实际创作样本，便于区分方案与实现。

[已有设计](#1-愿景与已有设计) · [任务](#2-已有任务) · [实现](#3-当前实现) · [完整定稿](../domain/37-character-relationships.md#2-关系资料明细)

## 1. 愿景与已有设计

**作者希望主创做到什么。** 写师徒翻脸后的第一次重逢，主创能分清师承是否还在、两人各自以为发生了什么、当着外人怎么称呼、私下还愿不愿意替对方担责。回写决裂之前的戏，能找回当时的关系。作者改掉误会的原因，后续能保留仍然成立的共同经历。依据[创作愿景](../00-vision-and-engineering-roadmap.md#L129)和[长篇连续性标准](../../product/novel-output-milestones.md#L102)。

| 已有设计 | 已规定的职责 | 本次讨论所依据的边界 |
|---|---|---|
| [08 小说要素模型](../08-novel-element-model.md#L83) | E07 人物体系包括关系网。E19、E24、E25、E27 分别涉及人物变化、场景议程、信息差与对白。E31–E37 关注连续性、伏笔、成长、冲突、信息、情绪和承诺 | 规划希望二人决裂、实际正文一次争吵、审读判断渐行渐远，分别属于设计、正文表现和进度判断 |
| [21 §7.5](../domain/21-novel-object-model.md#L367)、[34 §4.7](../domain/34-novel-element-field-priority.md#47-relationship)及[落位矩阵](../domain/34-novel-element-field-priority.md#5-要素类别到落位矩阵) | 人物或势力之间的重要关系需要结构化管理，已有 12 类。变化用事件表达，时点状态反映变化的结果 | 已有领域位置。结构化的具体精度、呈现形式和存储方式仍有设计空间 |
| [22 连续性](../domain/22-continuity-model.md#L145)与[创作坐标](../08-novel-element-model.md#L279) | 关系有时点，故事时间、叙述位置、人物所知、作者修改顺序分别处理 | 某关系成立、被人知道、向读者揭晓可以发生在不同位置。时点结论依赖有效来源 |
| [35 长期资料](../domain/35-character-profile.md#35-行动对白与观察方式)、[36 经历第 18 项](../domain/36-character-experiences.md#L74) | 长期资料保留一个人一贯的表达与决策方式。经历记录共同事件中各自的选择和后果，分别描述双方的行动与态度 | “她少求人”归长期资料。“她把钱退回给弟弟”归经历。“她唯独不肯向弟弟开口”限定在二人之间 |
| [VS-00G 称呼](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#书中称呼与长期别名)、[ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md#L25)、[VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md) | 可按需整理有据称呼、言行，保留场合与出处。局部纠正、长期别名、正式身份、作品写入分别办理 | 一声“叔”可以证明这次称呼。是否有亲缘、是否认作长辈、是否故意套近乎还需依据 |

## 2. 已有任务

| 任务 | 目前承接的工作 |
|---|---|
| [B99 人物关系与势力态势](../../../tasks/slices/B99-character-and-faction-views.md) | 待办，处于初步设计。在同一部作品中从两个稳定人物和一处明确关系的正式原段验证。计划展示关系、来源、关键事件和作者纠正结果，按需查看势力变动。AI 提炼经过作者明确采纳或纠正才更新作品关系。保留当前关系和关键变化，无须每章复制整张图 |
| [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L18)、[B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L228) | 已有人物身份、同名区分、出处和局部归属纠正的限域证据。认对两个人与确认二人是什么关系分开验 |
| [B54](../../../tasks/slices/B54-continuity-time-and-state.md#L3)、[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)、[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 承接相对时间、回写旧章时的适用范围和来源变化。B67 对独立出处的验证限于已核场景，尚未证明所有关系变化会随改稿正确更新 |
| [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)、[B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L50) | 前者承接规划与实际发展的阶段审读，后者已记录人物身份和授艺来由的局部效果，复杂关系演进仍未证实 |

[当前排期](../../../tasks/NEXT.md#当前任务)仍为 P1 长篇创作观察。[B99](../../../tasks/NEXT.md#L44)是后续候选。本次不改排期，不据已有任务推定功能已经完成。

## 3. 当前实现

本地基线 `2ea50ab5`。按生产数据模型、应用工具、正式材料读取和人物页核对。没有找到按两个人物身份和故事时点直接维护、查询或纠正正式关系的生产入口。模型可以利用下列材料讨论关系。文档中的第三组新工具仍处于审阅中。

| 目前能做的事 | 现有依据 | 还不能由此证明的事 |
|---|---|---|
| 准确区分本书人物，读取身份和小传 | [Character](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18) 的姓名、别名、身份、叙事角色、小传。[人物目录](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L394)也能列出有身份但还没小传的人 | `role` 可写“甲的师父”，`narrative_role` 可以是“反派”。两者都不会据此绑定甲与乙，反派身份也不能推出他和每个人都是仇敌 |
| 记录或改口一项作者决定 | [WorkDecisionTool](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45)有原话、范围与单个所指人物。[按目标查询](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L322)核关联人物或范围 | 一句话可同时提到两人。能按一人的已有关联查到这句话，不保证能按另一人反向查到，更没有形成双向关系 |
| 找到一次共同行动和称呼，核读原文 | [人物选段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)、[经历档案](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L341)、[正文纠正](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L124) | 可回到行为、原话、人物所指。没有逐对查全互动的保证。更正某段动作属于谁，不会自动改变两人的关系 |
| 保留已定剧情、策划后续、分析时间 | [剧情事实](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[卷章场规划](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8)、[局部故事时间](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L51) | 计划和伏笔不证明已发生。时间工具比较事件先后，无法单独判定何时结盟或是否已经原谅 |
| 通过现有界面和工具取材 | [人物页](../../../frontend/src/components/archive/PeoplePanel.tsx#L219)、[前端人物资料](../../../frontend/src/lib/schemas.ts#L118)、[档案读取类别](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L20) | 当前有档案、取舍、原文和经历等入口。未见专用人物关系图、关系变化时间线或按双方修订关系的操作 |

**已发生的创作问题。** [B91 的关系盘点](../../../tasks/slices/B91-agent-turn-step-execution.md#L660)能说出人物和出处，也曾把未经确认的解释说成定论。[P1 第 37 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4310)记录了人物尚不能断定管事与上游那些人是一伙的。本次只读核对本机 2026-12-26 调用记录第 366–370 行，设计请求中有 8 份人物资料和 10 条作者决定，后续作者原话明确限定了人物当时的判断。“他们不能确定”既没有确认同伙关系，也没有排除它。这组证据说明需要分清人怎么想、真相如何、作者何时允许揭示。仅凭这个样本无法确定某个缺失字段造成了失误。

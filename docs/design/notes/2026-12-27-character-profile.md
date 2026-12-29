# 人物长期资料定稿时的实现对照

> 2026-12-27。以人物身份关联资料、按需形成可独立查改的自然语言分项和全部资料明细已转入[人物长期资料模型定稿](../domain/35-character-profile.md#3-资料明细)。这里保留当时的项目依据、任务与源码对照。

写到一个人面临难题时，主创需要知道他一向在意什么，为什么会这样选，又会怎样把真心话藏起来。人物资料要能帮助写出这场戏，也要让作者换一章、换一个会话或改变主意后，依然能认出同一个人。

## 1. 定稿依据

| 层次 | 依据与边界 |
|---|---|
| 愿景目标 | [愿景 §2.4、§2.7](../00-vision-and-engineering-roadmap.md#L129)要求按需求证、尊重作者决定和持续协作。[产出目标](../../product/novel-output-milestones.md#L102)要求身份、关系和重要变化有据可查，主角目标可解释。作者从一句话开始也能继续写。 |
| 已有设计 | [08 小说要素模型](../08-novel-element-model.md#L83)区分全书、卷、章、场及设计、实现、进度三态。[21 §7.2](../domain/21-novel-object-model.md#72-character)把长期档案归人物。[34 §4.6](../domain/34-novel-element-field-priority.md#46-character)列出 22 项适合结构化的长期设定，保留了具体表达与存储设计空间。 |
| 已有职责 | [VS-00G 人物小传](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物小传随创作形成)与 [ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md#L25)区分作者决定、正式小传、书中经历和解读。[VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md)约束稿件和正式写入。 |
| 关联任务 | [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L39)有跨会话读取人物决定的记录。[B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L228)有单处归属纠正的记录。[B54](../../../tasks/slices/B54-continuity-time-and-state.md)、[B99](../../../tasks/slices/B99-character-and-faction-views.md)、[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)分别承接时点、关系和审读。任务存在不能证明能力已经交付。 |
| 当前实现 | 以下为本地 `2ea50ab5` 生产源码核对。当前工作区的[第三组工具](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#knowledge-tool-instructions)仍为审阅稿。没有为此次分析运行模型或桌面验收。 |

## 2. 当前实现能做什么

1. [人物档案](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)有五个业务字段。正式姓名 `name`、长期别名列表 `aliases`、自由文本身份 `role`、可空的[叙事角色](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L9) `narrative_role` 和小传全文 `summary`。人物编号和作品归属由应用维护。
2. [作者决定](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L105)可以先于小传独立存在，支持记录、调整、撤回和暂缓。[按对象查决定](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L137)须使用真实引用。作者一条发言能留下多项可分别修改的设定。
3. [人物读取](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L394)将已有正式档案与已有身份但无小传的人分开。后者标为 `unwritten`，可能带 `derived_summary`。现行[后台整理条件](../../../apps/novel_application/lib/novel_application/work_review.ex#L68)包括尚无正式小传、无现存该项整理结果、[至少两条全书范围设定能一次读全](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L122)。一条有效决定照样可用。这个条件只用于合写一段摘要。
4. [人物选段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)与[归属纠正](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L359)保留称呼、原句和出处。可按章读经历。单靠姓名不能取得正式人物身份，也不能声称已查遍这个人。
5. [人物提案](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L9)区分另创新人、给已有身份首次补传和修订旧档。[正式写入](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1823)核实目标、依据和改动范围。未提交的字段保留，提交的别名列表整体更新。小传全文是一个字段，尚无按欲望、恐惧等分别修订的接口。

例如“怕水”若来自一条独立作者决定，今天即可仅调整这一条。若它只写在已定小传的一句话里，现有工具需要交付修改后的 `summary` 全文。若两处都有，改其中一处不会自动改另一处。资料来自哪里，直接决定了这次应当改什么。

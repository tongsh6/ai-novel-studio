# NovelDomain

纯业务领域，不依赖 Provider、Repo 或 Web。业务不变量和真实来源核验在相应职责的模块内持有。

- [CandidateLineage](lib/novel_domain/candidate_lineage.ex) / [CandidateVersion](lib/novel_domain/candidate_version.ex)：仅按实际来源核实直接上一稿、编号；不根据同名、时间或文本相同推断版本关系。
- [ProseDocument](lib/novel_domain/prose_document.ex)、[ProseCandidate](lib/novel_domain/prose_candidate.ex)、[ProseRevision](lib/novel_domain/prose_revision.ex)、[ProseCreation](lib/novel_domain/prose_creation.ex)：正文原件、位置、精确修订和结构组合的纯契约。
- [WorkStructure](lib/novel_domain/work_structure.ex) / [Outline](lib/novel_domain/outline.ex)：结构位置、规划与目录的业务不变量。
- [WorkProfile](lib/novel_domain/work_profile.ex)、[WorldSetting](lib/novel_domain/world_setting.ex)、[WorkDecision](lib/novel_domain/work_decision.ex)：作品概况、当前世界设定类型、作者取舍。
- [AuthorActionInput](lib/novel_domain/author_action_input.ex)、[AuthorSelection](lib/novel_domain/author_selection.ex)、[DeliveredFieldEdit](lib/novel_domain/delivered_field_edit.ex)：真实作者选择、问答效果和稿件编辑。
- [StoryTimeline](lib/novel_domain/story_timeline.ex)：依据原文的局部时间约束计算；不自行得出文学事实。
- [FulfilledProposal](lib/novel_domain/fulfilled_proposal.ex)：核定实际已有结果，不冒充作者曾确认原稿。

直接领域测试位于 `test/novel_domain/`。尚未启用的独立记忆治理、五本账、自动对账等保留历史设计依据，不在此维护空壳。

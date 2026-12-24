# NovelPersistence

SQLite/Ecto 持久化层。只负责真实作品事实、作者交付及会话的稳定读写，不持有独立 Agent 编排或模型执行状态机。

- [Repo](lib/novel_persistence/repo.ex) / [DatabaseResource](lib/novel_persistence/database_resource.ex)：实际数据库绑定；数据库创建、隔离及回收遵守 [AGENTS.md](../../AGENTS.md)。
- [AuthoringSessionLog](lib/novel_persistence/authoring_session_log.ex)：同一真实事务追加 canonical 会话消息、更新执行段、提交作者可见交互。
- [InteractionRepo](lib/novel_persistence/interaction_repo.ex)：实际作者提交、原稿及裁决记录；[AuthorQuestionResolution](lib/novel_persistence/author_question_resolution.ex)：按真实题目和绑定效果提交。
- [AdoptionRepository](lib/novel_persistence/adoption_repository.ex)：唯一正式写入事务及回执，按实际来源、版本和资格核准；[CreativeMaterialRepo](lib/novel_persistence/creative_material_repo.ex)：真实选材版本。
- [ProseRepository](lib/novel_persistence/prose_repository.ex)、[WorkStructureRepo](lib/novel_persistence/work_structure_repo.ex)、[OutlineRepository](lib/novel_persistence/outline_repository.ex)：正文、目录位置和设计写入；[ReadingProjectionRepo](lib/novel_persistence/reading_projection_repo.ex)：真实目录及正式正文只读投影。
- [WorkArchiveRepo](lib/novel_persistence/work_archive_repo.ex)：当前作品档案、人物、正式全书规则与伏笔；现行记忆由真实正式状态与作品作用域查询，不进行旧自动权重/时效管理。
- [ProseSearchRepo](lib/novel_persistence/prose_search_repo.ex)：正文检索及真实来源水位。
- [WorkDecisionRepo](lib/novel_persistence/work_decision_repo.ex) / [WorkDecisionTranscript](lib/novel_persistence/work_decision_transcript.ex)：真实作者取舍；[WorkReviewQueue](lib/novel_persistence/work_review_queue.ex)、[ReviewFindings](lib/novel_persistence/review_findings.ex)：实际提交变化维护。
- [WorkRepo](lib/novel_persistence/work_repo.ex) / [WorkSessionRepo](lib/novel_persistence/work_session_repo.ex)：作品、会话及历史读回。

当前物理结构与旧机制的退出以 [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 和 [任务治理记录](../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md) 为准。当前唯一建库基线 [20261223000002](priv/repo/migrations/20261223000002_initialize_current_schema.exs) 只初始化空库，含16个现役 Ecto 实体及正文 FTS/水位；作品身份统一 `work_id`。旧迁移留 Git 历史，不兼容旧物理库；非空库明确拒绝，2026-12-24 作者授权将旧 Dev/Stage 原样归档（priv/archive/20261224-pre-clean/），建立唯一现役 Dev，Stage 不重建；如需另建任何库仍需专项许可。旧决策/Provider/Agent 追踪表不再供现行执行使用。

直接集成回归：[adoption_repository_test.exs](test/novel_persistence/adoption_repository_test.exs)、[prose_search_repo_test.exs](test/novel_persistence/prose_search_repo_test.exs)、[reading_slot_projection_test.exs](test/novel_persistence/reading_slot_projection_test.exs)、[structure_slot_store_test.exs](test/novel_persistence/structure_slot_store_test.exs)、[work_repo_test.exs](test/novel_persistence/work_repo_test.exs)。

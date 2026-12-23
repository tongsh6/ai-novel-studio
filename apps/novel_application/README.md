# NovelApplication

单主 Agent 的创作应用层：编排作者自然语言输入、真实取材、模型请求、工具执行、问答和交付。作品事实写入仍须真实作者授权，模型不能直接写正式档案。

- [AuthoringAgent](lib/novel_application/authoring_agent.ex)：会话作用域内唯一活动执行 owner，控制实际运行、等待、回答、中断、停止、真实提交结果。
- [SessionHistory](lib/novel_application/session_history.ex) / [ContextPressure](lib/novel_application/context_pressure.ex)：从会话 canonical 事实派生受控模型工作窗口；按需整理不删除原文。
- [AgentTools](lib/novel_application/agent_tools.ex) / [WorkArchiveService](lib/novel_application/work_archive_service.ex) / [ReadingProjectionService](lib/novel_application/reading_projection_service.ex)：按实际读口与版本证据供应资料；检索不等于已读取原稿。
- [ChapterWork](lib/novel_application/chapter_work.ex)、[ProseInput](lib/novel_application/prose_input.ex)、[ProseTool](lib/novel_application/prose_tool.ex)、[ProseCreationTool](lib/novel_application/prose_creation_tool.ex)：章级设计随稿、交付和精确改稿。应用负责确定性结构组合，不强制文学场景与持久对象一一映射。
- [AuthorQuestionTool](lib/novel_application/author_question_tool.ex)、[QuestionWait](lib/novel_application/question_wait.ex)、[QuestionAnswers](lib/novel_application/question_answers.ex)：统一作者问答绑定所指原件、实际答复、等待及已提交效果。
- [AdoptionService](lib/novel_application/adoption_service.ex) / [CreativeMaterialBasis](lib/novel_application/creative_material_basis.ex)：正式效果由同一来源和版本资格保护，写入交由 Persistence 的真实事务。
- [WorkDecisionTool](lib/novel_application/work_decision_tool.ex)：跨会话作品取舍；[WorkReview](lib/novel_application/work_review.ex) / [ReviewAnalysis](lib/novel_application/review_analysis.ex)：当前已提交变化与人物来源核对，不等价于完整独立文学评审或长篇对账。
- [WorkSessionService](lib/novel_application/work_session_service.ex) / [WorkService](lib/novel_application/work_service.ex)：作品与会话管理、历史只读及真实回执；[ExportService](lib/novel_application/export_service.ex)：正式正文导出。

直接测试以 [authoring_agent_test.exs](test/novel_application/authoring_agent_test.exs)、[adoption_service_test.exs](test/novel_application/adoption_service_test.exs)、[session_history_test.exs](test/novel_application/session_history_test.exs)、[creative_material_basis_test.exs](test/novel_application/creative_material_basis_test.exs)、[work_decisions_test.exs](test/novel_application/work_decisions_test.exs) 等现行测试为准。数据库授权与资源生命周期遵循根 [AGENTS.md](../../AGENTS.md)。

现役产品契约：[统一创作决策问答](../../docs/design/07-workbench-ui-contract.md#统一创作决策问答)、[实现态能力图谱](../../docs/design/00f-capability-atlas.md)；旧多代理编排、独立候选库存与自动章摘要等设计沿革见 [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)，不作为现行接口。

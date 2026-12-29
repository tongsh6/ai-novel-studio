# 00f · 实现态能力图谱（System Capability Atlas）

> 状态：**living 文档**（2026-12-07 全仓多轮代码必要性收敛同步更新；63.4 万→6.0 万行全程记录与架构裁决见 [ADR-0037](adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 与 [project-ledger.md](../project-ledger.md)）
>
> 定位：本文是**实现态**能力图谱——从真实入口反查「功能域 → 后端实现 → 前端消费 → 验证证据 → 缺口」。
> 没有当前源码的真实桌面/实模证据的能力一律标 **M2（机制层）**，不以单测代签真实桌面与实模验收。

---

## 1. 真实入口总览（2026-12-06 收敛后）

> 2026-12-14 [无稿问题首批交付](../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#船期从稍后决定回到当前问答)。作者取舍和问答已可留待稍后，[底部问答](07-workbench-ui-contract.md#统一创作决策问答)与[模型求证](contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)共同支持按原问题重提。已定与稍后分列，原稿仍可查。[整份正文审阅](../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#秤的四稿审阅与独立写法)已支持同一问题连续改稿、按组暂缓、单独考虑、按需重提及本机手改重开。[多题接回](../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#多项决定与中断接回)已覆盖活动会话等待处的重启与部分答复，其他类型和生成中断仍待核。

### 1.1 前端视图（`frontend/src/App.tsx`）

| 视图 | 入口 | 说明 |
|---|---|---|
| 工作台 | `workbench/WorkbenchScreen`（workbench mode） | 唯一主工作区：`ConversationTimeline`、`ComposerDock`、`useAgentRuntime`/`useWorkspaceConnection`、真实交付原件、统一作者问答、会话管理、作品切换、模型设置、导出、`ArchiveDrawer` |
| 阅读模式 | `reading/ReadingScreen`（reading mode） | 作品阅读投影（仅已采纳目录与章节正文）与全书 Markdown 导出 |

### 1.2 WorkspaceChannel 真实消息（`apps/novel_web/lib/novel_web/channels/workspace_channel.ex`）

- **前端 → 后端**：`user_message`、`author_action`、`agent_command`（`cancel` / `steer` / `compact`；手动整理真实 Tauri 点击至实模计量/事务提交已证，终态界面及重开续行待验）、`export_work`、`get_toc`、`get_work_profile`、`get_chapter_content`、`get_characters`、`get_foreshadowing`、`get_rules`、`get_writing_coordinate`、`get_work_stats`、`ping`。
- **后端 → 前端**：`agent_runtime`（`snapshot` / `state` / `event`）、`session_facts_changed`、`agent_control_error`、`task_state`（导出）。`turn_result` 等仍可作为内部已提交结果的通知，不再作为前端历史写入协议。会话历史及采纳投影由 `sessions.ts` 的 scoped Infinite Query 消费持久事实；通知仅触发重新读取，运行活动由同 scope 唯一 owner 提供。见 [B91 §13.10](../../tasks/slices/B91-agent-turn-step-execution.md#1310-前后端业务事实交付与消费收敛)。

### 1.3 HTTP API（`apps/novel_web/lib/novel_web/router.ex`）

| 域 | 入口 |
|---|---|
| 健康 | `GET /health` |
| Provider | `GET /api/provider/health`、`/options`；`POST /models`、`/test`；`PUT /config` |
| 作品 | `GET/POST /api/works`、`POST /api/works/ensure-initial`、`PATCH /api/works/:id`、`POST /api/works/:id/discard` |
| 会话 | `GET /api/works/:work_id/sessions/resume`、`GET /api/works/:work_id/sessions`、`GET /api/works/:work_id/sessions/search_hits`、`POST /api/works/:work_id/sessions`、`POST /api/works/:work_id/sessions/:id/archive`、`GET /api/works/:work_id/sessions/:session_id/transcript`、`GET /api/works/:work_id/sessions/:id` |
| 系统 | 后端进程退出由 Tauri/开发启动器持有；无 HTTP shutdown 入口 |

---

## 2. 功能域矩阵（2026-12-06 收敛后）

| # | 功能域 | 后端核心实现 | 前端核心实现 | 当前验证状态 |
|---|---|---|---|---|
| 1 | 统一单主 Agent 原生循环 | `NovelApplication.AuthoringAgent`、`AgentTools`、`SessionHistory`、`NovelCommon.RequestIR`（含 3 wire 投影与显式压缩） | `WorkbenchScreen`、`ComposerDock`、`useAgentRuntime`、`AgentRunAnswerPrompt`、`TranscriptCompactionNotice` | M2；444/444后端、实际Tauri/Splash整理 6751→3313、唯一checkpoint、终态/再次整理no_change/合法历史原文导航/后继创作，物理生成期间重订阅同run、补充/停止及续行已证。B87应用范围限域结案；B91运行控制及独立未证义务不代签 |
| 2 | 采纳门禁（Tentative-First）及精确正文修订 | `NovelApplication.AdoptionService`、`NovelPersistence.AdoptionRepository`、`InteractionRepo`、`NovelDomain.ProseRevision`、`ReadingProjectionRepo` | `shared/AdoptionCards` 原件入口、`MaterialReader`、`AgentRunAnswerPrompt` | M2；真实SQLite单连接竞争、事务提交/回滚、原生采纳/舍弃、局部候选目标区间普通采纳与原稿保持、阅读消费已证；真实跨会话裁决、真实空人物简介作者填入后编辑采纳及舍弃/实际后继模型供给已证（444/444、4轮15请求+2轮6请求）。历史首次语义未完成及非空局部正文原生替换未观测不改签；B87应用范围限域结案 |
| 3 | 按需只读探索与正文检索 | `AgentTools`（`read_archive`/`read_chapter`/`search_prose`/`session_message_read`）、`WorkArchiveService`、`ProseSearchRepo`、`SessionHistory`、`Compaction` | `archive/ArchiveDrawer`（目录/人物/设定与伏笔/概览） | M2；方案C历史原文导航真实闭环；ref实际来源资格、分页、复用、跨作品拒收获实际SQLite/7轮Tauri/Splash证据；后继真实采纳/编辑采纳后旧观察退出工作内容且保留原件，新事实准确供给；历史表达PARTIAL保留，B87核心应用能力限域结案 |
| 4 | 作品变化后的维护 | `WorkReviewQueue` 按既有业务分支登记，`ReviewDispatch` 单批调度，`WorkReview` 串行分组核对 | 人物档案、原对话与创作决策 | [作品变化队列](domain/25-maintenance-hooks.md#作品变化任务队列)支持重开接续、前台优先与按需整理。跨稿逐项吸收待核。[多执行器注册与调度](domain/25-maintenance-hooks.md#hook-refactor)首期已定稿，迁移与验收见 [B105](../../tasks/slices/B105-authoring-hooks.md#hook-start) |
| 5 | 阅读模式与导出 | `ReadingProjectionService`、`ReadingProjectionRepo`、`ExportService`、`NovelDomain.ExportDocument` | `reading/ReadingScreen`、`ReadingCanvas`、`readingProjection.ts`、`ExportBookDialog`/`useBookExport` | M2；B91 已定向证明档案第05章阅读定位；B96 后真实采纳《寒夜渡口》进入阅读正确显示，导出全链不代签 |
| 6 | 作品与会话管理 | `WorkService`、`WorkSessionService`、`WorkRepo`、`WorkSessionRepo`、`AuthoringSessionLog` | `works.ts`、`sessions.ts`、`workbench/SessionPopover`、`useWorkspaceConnection` | M2；已有真实历史只读切换、首屏/分页请求、等待作者及物理生成期间同 run 重订阅证据；离开期间完成/完整分页顺序及连接故障仍待核 |
| 7 | 多 Provider 传输网关与日志 | `NovelAgent.Provider.Gateway`、全量 Adapter/SSE 族、`NovelTelemetry.LLMLog` / `LogEmit` | `modelProvider.ts`、`providerHealth.ts`、`settings/ModelContextWindowSettings` | M2（149 项后端 Agent 测试通过；真实 Splash 计量已补证，官方云端凭证与实模另证） |
| 8 | 桌面外壳与 Sidecar | `mix release sidecar`、`config/runtime.exs` | `frontend/src-tauri/`、`desktopSidecar.ts` | M2；R19 已有 dev 实窗正常关闭/重启、运行中关窗终态与资源释放定向证据；最新打包态及其他时序待验。外层远程 Job 超时孤儿进程单独处理 |

---

## 3. 已退役机制（2026-12-06 Wave 1–5 裁撤登记）

**2026-12-12 补充。** `a3ef06c5` 移除了 `ChapterSummaryMaintenance`、`ChapterSummaryRepo` 及采纳后的自动触发。原 M2 记录中的整章消费、源哈希与迟到摘要校验属于旧实现。当前按[实际版本和原文回查](contracts/VS-00C-creative-context-assembly-contract-pack.md#cp2--自动章摘要方案退役2026-12-12)，不以旧证据签收新队列。

按作者 2026-12-06 批准的代码必要性收敛原则，以下未证明当前产品必要性或属于历史多代叠层的机制已退役（旧迁移已由当前唯一空库基线替代，Git 保留历史；研发库可重建，不维持未发布历史协议兼容，真实作者内容独立保护）：

- 静态契约快照与双语言 codegen 管线（`docs/design/contracts/model-interaction/`、`docs/design/schemas/`、Mix/Node codegen 与 `frontend/src/generated/`）。
- Gen 1 / Gen 2 多层代理编排叠层（`DialogueFrame`/`MicroPlan`/`GateOrder`/`ExecutionOrchestrator`/`JudgmentProtocol`/`TurnExecutionService`/`DialoguePlanningService`/`AgentRunServer`/`CreativeProvider.Real`/`ProseQualityEvaluator`/`Toolbox`）。
- 未证实产品价值的独立重型子系统：五本账/三态对账（`Ledger*`/`Reconciliation*`）、设定盘点/工作假定（`FactInventory*`/`Assumption*`）、写前使命/规划使命/场级执行简述/卷蓝图视图/独立正文质量评审与排版分析、重型治理记忆管理（`MemoriesController`/`MemoryManagement*`）、独立多轨审计与 Why/Replay 回放叠层（`DecisionTrace`/`TraceReplayController`/`ProviderActivityController`/`LongRunTask`）。

## 4. 2026-12-23 现役职责与暂退能力

依据作者裁决：退役当前实现不代表永久放弃产品能力。以下为当前应用能力边界，不能把旧表、旧代码或历史 PASS 当作现行实现；后续有实证需求再从当前架构核定设计。

| 能力 | 当前 owner | 暂退与恢复条件 |
|---|---|---|
| Memory | 正式作品资料、人物、伏笔、规则、已定取舍、真实会话观察和正文按需读取/检索 | 无独立评分、冷热层级、自动遗忘、时效驱动或引用反馈循环；若长篇出现无法通过当前真实取材解决的持续记忆缺口，再评估提取、更新、失效与召回。现行正式规则由作品、类型、CONFIRMED/SUPERSEDED 和版本关系表达，不模拟尚无生产入口的时效/召回标志。 |
| 决策与来源跟踪 | canonical 交互、实际作者决定、正式提交效果、实际模型工具请求与结果，日志诊断 | 不维护旧独立 Why/Replay/DecisionTrace，不把模型内部推理当可得事实；如需更强解释，针对真实作者理解或诊断缺口补足。 |
| Agent 与 Provider 执行 | 统一主 Agent、实时活动、canonical run segment；Gateway/Adapter、LLMLog/LogEmit | 无独立 LongRunTask 或事件 SQL 流、无自动恢复退出的旧执行；按真实长任务恢复或观测需求审查，不保留空壳。 |
| 长篇剧情进展 | 当前章级工作设计、档案、真实正文、作品审阅、作者取舍 | 五本账和自动对账暂退，75章真实反例及原设计依据保留；若再次出现漂移，优先修现有证据化创作能力，再核是否需重建。 |
| 原稿、会话 | 真实交付原件、明确直接上一稿、会话历史、实际作者回复 | 旧章摘要 hash 兼容、旧重议比较、独立库存、旧会话分支元数据已退出现役实现；若未来需要历史分支/显式对照，从真实原件、作者操作和明确身份重新设计，不按名称、时间或相同文字推断。 |

数据库：当前唯一空库基线包含18张业务逻辑表（16个 Ecto 实体、正文 FTS/水位），旧16表不再创建；统一 `work_id`。新基线隔离实测、691项回归及真实桌面人物与章稿采纳、阅读通过，Dev/Stage 未迁移或重建，旧库不得隐式应用新基线。具体限域证据见[干净基线](../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#p1-clean-schema-20261223)。

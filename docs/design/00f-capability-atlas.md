# 00f · 实现态能力图谱（System Capability Atlas）

> 状态：**living 文档**（2026-12-07 全仓多轮代码必要性收敛同步更新；63.4 万→6.0 万行全程记录与架构裁决见 [ADR-0037](adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 与 [project-ledger.md](../project-ledger.md)）
>
> 定位：本文是**实现态**能力图谱——从真实入口反查「功能域 → 后端实现 → 前端消费 → 验证证据 → 缺口」。
> 没有当前源码的真实桌面/实模证据的能力一律标 **M2（机制层）**，不以单测代签真实桌面与实模验收。

---

## 1. 真实入口总览（2026-12-06 收敛后）

### 1.1 前端视图（`frontend/src/App.tsx`）

| 视图 | 入口 | 说明 |
|---|---|---|
| 工作台 | `WorkspaceChat`（workbench mode） | 唯一主工作区：对话流、实时流式状态、待采纳候选卡（采纳/修改后采纳/舍弃）、向作者提问提示条、会话管理、作品切换、模型设置与上下文窗口、导出、档案面板（`StructurePanel`） |
| 阅读模式 | `ReadingMode`（reading mode） | 作品阅读投影（仅已采纳目录与章节正文）与全书 Markdown 导出 |

### 1.2 WorkspaceChannel 真实消息（`apps/novel_web/lib/novel_web/channels/workspace_channel.ex`）

- **前端 → 后端**：`user_message`、`author_action`、`agent_command`（`cancel` / `steer` / `compact`）、`agent_events_since`、`export_work`、`get_toc`、`get_work_profile`、`get_chapter_content`、`get_characters`、`get_foreshadowing`、`get_rules`、`get_writing_coordinate`、`get_work_stats`、`ping`。
- **后端 → 前端**：`agent_event`、`agent_run_state`、`turn_result`、`action_result`、`task_state`。

### 1.3 HTTP API（`apps/novel_web/lib/novel_web/router.ex`）

| 域 | 入口 |
|---|---|
| 健康 | `GET /health` |
| Provider | `GET /api/provider/health`、`/options`；`POST /models`、`/test`；`PUT /config` |
| 作品 | `GET/POST /api/works`、`POST /api/works/ensure-initial`、`PATCH /api/works/:id`、`POST /api/works/:id/discard`、`GET /api/works/:id` |
| 会话 | `GET /api/works/:work_id/sessions/resume`、`GET /api/works/:work_id/sessions`、`GET /api/works/:work_id/sessions/search_hits`、`POST /api/works/:work_id/sessions`、`POST /api/works/:work_id/sessions/:id/archive`、`GET /api/works/:work_id/sessions/:session_id/transcript`、`GET /api/works/:work_id/sessions/:id` |
| 系统 | `POST /api/system/shutdown` |

---

## 2. 功能域矩阵（2026-12-06 收敛后）

| # | 功能域 | 后端核心实现 | 前端核心实现 | 当前验证状态 |
|---|---|---|---|---|
| 1 | 统一单主 Agent 原生循环 | `NovelApplication.AuthoringAgent`、`AgentTools`、`SessionHistory`、`NovelCommon.RequestIR`（含 3 wire 投影与显式压缩） | `WorkspaceChat`、`AgentRunAnswerPrompt`、`TranscriptCompactionNotice` | M2（后端/前端单测通过；真实 Tauri 与实模待重锚） |
| 2 | 采纳门禁（Tentative-First） | `NovelApplication.AdoptionService`、`NovelPersistence.AdoptionRepository`、`InteractionRepo` | `UICards`（`TurnAdoptionCards`）、`StructurePanel` 待采纳页签 | M2（原子落库/幂等/不写 canon 单测通过；真实桌面待重锚） |
| 3 | 按需只读探索与正文检索 | `AgentTools`（`read_archive`/`read_chapter`/`search_prose`）、`WorkArchiveService`、`ProseSearchRepo` | `StructurePanel`（目录/人物/设定与伏笔/概览） | M2（含 `work_id` 隔离测试） |
| 4 | 章摘要异步维护 | `NovelApplication.ChapterSummaryMaintenance`、`ChapterSummaryRepo` | 供主 Agent `read_chapter` 消费 | M2（采纳正文后触发，失败容忍） |
| 5 | 阅读模式与导出 | `ReadingProjectionService`、`ReadingProjectionRepo`、`ExportService`、`NovelDomain.ExportDocument` | `ReadingMode`、`readingProjection.ts`、`export.ts` | M2 |
| 6 | 作品与会话管理 | `WorkService`、`WorkSessionService`、`WorkRepo`、`WorkSessionRepo`、`AuthoringSessionLog` | `works.ts`、`sessions.ts`、`WorkspaceSessionList` | M2 |
| 7 | 多 Provider 传输网关与日志 | `NovelAgent.Provider.Gateway`、全量 Adapter/SSE 族、`NovelTelemetry.LLMLog` / `LogEmit` | `modelProvider.ts`、`providerHealth.ts`、`ModelContextWindowSettings` | M2（148 项传输单测通过；官方云端凭证与实模另证） |
| 8 | 桌面外壳与 Sidecar | `mix release sidecar`、`config/runtime.exs` | `frontend/src-tauri/`、`desktopSidecar.ts` | M2（本轮未运行 Tauri 实窗/打包验收） |

---

## 3. 已退役机制（2026-12-06 Wave 1–5 裁撤登记）

按作者 2026-12-06 批准的代码必要性收敛原则，以下未证明当前产品必要性或属于历史多代叠层的机制已退役（现有 SQLite migration 文件保留，保障作者真实作品库兼容）：

- 静态契约快照与双语言 codegen 管线（`docs/design/contracts/model-interaction/`、`docs/design/schemas/`、Mix/Node codegen 与 `frontend/src/generated/`）。
- Gen 1 / Gen 2 多层代理编排叠层（`DialogueFrame`/`MicroPlan`/`GateOrder`/`ExecutionOrchestrator`/`JudgmentProtocol`/`TurnExecutionService`/`DialoguePlanningService`/`AgentRunServer`/`CreativeProvider.Real`/`ProseQualityEvaluator`/`Toolbox`）。
- 未证实产品价值的独立重型子系统：五本账/三态对账（`Ledger*`/`Reconciliation*`）、设定盘点/工作假定（`FactInventory*`/`Assumption*`）、写前使命/规划使命/场级执行简述/卷蓝图视图/独立正文质量评审与排版分析、重型治理记忆管理（`MemoriesController`/`MemoryManagement*`）、独立多轨审计与 Why/Replay 回放叠层（`DecisionTrace`/`TraceReplayController`/`ProviderActivityController`/`LongRunTask`）。

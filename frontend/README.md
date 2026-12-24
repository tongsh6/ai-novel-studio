# AI Novel Studio Frontend

AI Novel Studio 的 Tauri 2 桌面前端（TypeScript 6 + React 19 + Vite 8 + Design Tokens / CSS Modules）。

权威文档入口：

- 技术栈与目录结构：[docs/design/tech-stack/04-frontend.md](../docs/design/tech-stack/04-frontend.md)
- 前端编码规范：[docs/coding-standards/07-frontend.md](../docs/coding-standards/07-frontend.md)
- 视觉令牌与基础原语：[docs/design/ui/48-design-system-and-tokens.md](../docs/design/ui/48-design-system-and-tokens.md)

## 运行

```bash
bash ../scripts/dev.sh
```

## 本地检查

```bash
pnpm check        # 依次执行 format:check、typecheck、lint、test
pnpm build        # tsc -b && vite build
# 正式桌面打包仅由正式版本 Tag 的 CI 执行，本地不打包。
```

分项命令：

```bash
pnpm format:check
pnpm typecheck
pnpm lint
pnpm test
```

## 核心模块导航

### 创作决策与稿件对照

- [candidateDecision.ts](src/lib/candidateDecision.ts) 与 [manuscript.ts](src/lib/manuscript.ts)：从 [schemas.ts](src/lib/schemas.ts) 校验后的类型化动作与投影计算卡片视图、版本比较与稿件引用。
- [authorDecision.ts](src/lib/authorDecision.ts)：发送真实作者决策动作并核验回执。
- [AdoptionCards.tsx](src/components/shared/AdoptionCards.tsx)、[AgentRunAnswerPrompt.tsx](src/components/workbench/AgentRunAnswerPrompt.tsx)、[CandidateMaterialDisclosure.tsx](src/components/shared/CandidateMaterialDisclosure.tsx)、[WorkDecisions.tsx](src/components/shared/WorkDecisions.tsx)：真实交付原件、统一作者问答、按需材料依据与已定取舍展示。无独立候选库存。
- [MaterialReader.tsx](src/components/workbench/MaterialReader.tsx) 与 [useComposerDrafts.ts](src/hooks/useComposerDrafts.ts) / [composerDrafts.ts](src/lib/composerDrafts.ts)：工作台原稿阅读对照、引用与本机草稿持久化。

### 作品档案与人物检索

- [ArchiveDrawer.tsx](src/components/archive/ArchiveDrawer.tsx) 及子面板 [WorkOverview.tsx](src/components/archive/WorkOverview.tsx)、[ProfileDialog.tsx](src/components/archive/ProfileDialog.tsx)、[PeoplePanel.tsx](src/components/archive/PeoplePanel.tsx)、[ProseMentions.tsx](src/components/archive/ProseMentions.tsx)、[DecisionShelf.tsx](src/components/archive/DecisionShelf.tsx)。
- 对应数据与 Hook：[workProfile.ts](src/lib/workProfile.ts)、[workCover.ts](src/lib/workCover.ts)、[people.ts](src/lib/people.ts)、[workDecisions.ts](src/lib/workDecisions.ts)、[useProfileEditor.ts](src/hooks/useProfileEditor.ts)、[usePeople.ts](src/hooks/usePeople.ts)、[useWorkDecisions.ts](src/hooks/useWorkDecisions.ts)。

### 阅读模式与全书导出

- [ReadingScreen.tsx](src/components/reading/ReadingScreen.tsx)、[ReadingTocSidebar.tsx](src/components/reading/ReadingTocSidebar.tsx)、[ReadingCanvas.tsx](src/components/reading/ReadingCanvas.tsx) 与 [ExportBookDialog.tsx](src/components/shared/ExportBookDialog.tsx)。
- 只读投影与导出：[readingProjection.ts](src/lib/readingProjection.ts)、[readingProjectionQuery.ts](src/lib/readingProjectionQuery.ts)、[export.ts](src/lib/export.ts)、[useBookExport.ts](src/hooks/useBookExport.ts)。

### 模型服务设置与只读 Markdown

- [ProviderSettingsDialog.tsx](src/components/settings/ProviderSettingsDialog.tsx) 与 [ModelContextWindowSettings.tsx](src/components/settings/ModelContextWindowSettings.tsx)，配合 [modelProvider.ts](src/lib/modelProvider.ts)、[modelProviderIdentity.ts](src/lib/modelProviderIdentity.ts)、[modelContextWindow.ts](src/lib/modelContextWindow.ts)、[providerHealth.ts](src/lib/providerHealth.ts)。
- [MarkdownText.tsx](src/components/shared/MarkdownText.tsx)：助手讨论与流式回复的只读安全渲染边界（ADR-0036）。

## 约束摘要

- 桌面优先：平台差异与 Tauri IPC 统一收口至 `frontend/src/lib/`（如 [env.ts](src/lib/env.ts)、[export.ts](src/lib/export.ts)、[composerDrafts.ts](src/lib/composerDrafts.ts)、[workCover.ts](src/lib/workCover.ts)、[modelContextWindow.ts](src/lib/modelContextWindow.ts)）。
- 场景化验收红线：不添加 `data-testid`、验收专用 DOM hook 或验收感知分支；交互以 role、label、placeholder、按钮文案和真实桌面窗口为准。
- 样式与文案：样式统一走 [tokens.css](src/styles/tokens.css) + 组件自有 CSS Modules；用户可见文案集中于 [copy.ts](src/lib/copy.ts)；生产组件顶部保留 `// Design:` 追溯注释。

正式 Tag 的 CI 专用 `src-tauri/tauri.release.conf.json` 才声明 sidecar 包资源；普通本地开发及 Cargo 测试读取基础 `tauri.conf.json`，无需构建、复制或占位 sidecar.tar.gz。

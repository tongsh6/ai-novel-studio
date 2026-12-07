# B96：前端设计系统、编码规范与组件化重构

- 状态：**done（2026-12-08；CP0–CP5 全部完成，设计系统/规范/组件分层与真实 Tauri 窗口四态实测截图及 release 构建全部通过）**
- 类型：UI Contract & Architecture Refactoring Slice
- 启动日期：2026-12-08
- 设计与规范真源：
  - [`docs/design/ui/48-design-system-and-tokens.md`](../../docs/design/ui/48-design-system-and-tokens.md)（Design Tokens 与基础原语契约）
  - [`docs/coding-standards/07-frontend.md`](../../docs/coding-standards/07-frontend.md)（五层目录、CSS Modules 隔离、状态三分、文案收口）
  - [`docs/design/tech-stack/04-frontend.md`](../../docs/design/tech-stack/04-frontend.md)（技术栈与目标目录结构）
  - [`docs/design/07-workbench-ui-contract.md`](../../docs/design/07-workbench-ui-contract.md) §2.5–§2.6（单主 Agent 交互与业务事实交付消费方案 C）

---

## 1. 背景、问题证据与目标

[`ADR-0037`](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 将后端与运行时收敛为统一单主 Agent 后，前端虽已删去退役业务分支（共 10 个组件文件、约 6,155 行 TSX + CSS），但仍遗留三类结构性债务：

1. **视觉令牌未成体系且散落硬编码**：`frontend/src/index.css` 中早期别名（`--text` / `--bg`）与语义变量并存，缺失字号阶梯、间距、暖调阴影、Z-Index 及 `warning`/`info` 状态色，导致 `ReadingMode.module.css`（`#fff8e1`）、`UICards.module.css`（`#fffdf8`、`#fafcfa`、`#f9f7f3`）等散落裸色值，且引用了未本地打包的 `Geist`/`Newsreader` 字体名；同时 `WorkspaceChat.tsx` 中 `drawerOpen` 默认为 `true`，违背 `40-ui-overview.md` §7.1「作品档案默认折叠」的设计原则。
2. **零消费依赖悬空与文案半收口**：`frontend/package.json` 安装了全项目零消费的 `tailwindcss`、`@tailwindcss/vite`、`react-hook-form`、`@hookform/resolvers`、`@radix-ui/react-tooltip`、`json-schema-to-zod`；组件内约一半可见中文走 `lib/copy.ts`，另一半直接硬编码在 TSX 中。
3. **零基础原语层 + 单文件大泥球 + 跨组件样式反向寄生**：
   - `WorkspaceChat.tsx`（1,390 行）+ `WorkspaceChat.module.css`（1,234 行）混杂了 Socket/Channel 连接恢复、作品增删改查、会话搜索弹层、模型服务配置弹窗、全书导出、全局快捷键、消息时间线与底部输入坞 8 组独立变更理由；
   - `WorkspaceSessionList.tsx`、`AgentRunAnswerPrompt.tsx`、`ModelContextWindowSettings.tsx` 三个子组件直接 `import styles from "./WorkspaceChat.module.css"`，形成跨组件样式寄生；
   - 缺少 `components/ui/` 原语层，各处重复拼装按钮样式与 Radix `Dialog.Portal`（如「全书导出」在工作台无弹窗直接调用，在 `ReadingMode.tsx` 却独立写了一套进度弹窗）。

**本任务目标**：在不改变后端协议、不新增数据库、不破坏既有业务事实消费不变量（07 §2.6）的前提下，落地统一 Design Tokens、清理冗余依赖、提取恰如其分的 `components/ui/` 无业务原语、彻底消除跨组件样式寄生与大泥球耦合，并在真实 Tauri 桌面窗口完成视觉校准与截图交付。

---

## 2. 开工七问

1. **Contract**：消费既有 Phoenix Channel（`agent_runtime`、`session_facts_changed`、作品/档案/阅读投影请求）与 REST（作品/会话/模型配置）wire 契约，边界校验统一由 `frontend/src/lib/schemas.ts`（Zod 4）承载；**零后端接口与持久 schema 变更**。视觉与组件边界固化于 [`48-design-system-and-tokens.md`](../../docs/design/ui/48-design-system-and-tokens.md) 与 [`07-frontend.md`](../../docs/coding-standards/07-frontend.md)。
2. **Invariant**：
   - 07 §2.6 业务事实单一真源不变量不变（持久事实仅归 TanStack Query、实时流仅归当前已 join `Channel`、未发草稿按 `[workId, sessionId]` 作用域隔离不串台）；
   - 采纳门禁与只读阅读边界不变（候选仅通过服务端 `available_actions` 操作，阅读与导出仅暴露已采纳正文）；
   - 单向分层不变量成立：`lib/ ← hooks/ ← components/{workbench,archive,reading,settings,shared} ← App.tsx`，且 `components/ui/` 零业务依赖、全仓零跨组件 `.module.css` 寄生导入、零组件 CSS 裸色值硬编码。
3. **Boundary**：仅修改 `frontend/`、`AGENTS.md`、`docs/design/ui/`、`docs/design/tech-stack/`、`docs/coding-standards/` 与 `tasks/`；**明确不修改 `apps/*` 任何 Elixir 后端应用与 SQLite 数据库**。
4. **Consumer**：`App.tsx` 下的真实产品三大空间（主工作台 `WorkbenchScreen`、作品档案 `ArchiveDrawer`、阅读模式 `ReadingScreen`）以及设置/导出弹窗和对应 Vitest 测试。
5. **Proof**：
   - 静态与自动化门禁：`cd frontend && pnpm check && pnpm build`（Prettier、TypeScript strict、ESLint、Vitest 全部零错误通过）；
   - 架构洁净度核查：`rg` 校验零跨组件 `WorkspaceChat.module.css` 引用、零未使用空挂依赖、组件头部设计追溯注释齐备；
   - 桌面构建与实窗证明：`pnpm tauri dev` / `pnpm tauri build` 在真实 Tauri 窗口核验关键交互状态并留存截图。
6. **Acceptance Driver**：由人工走查/外部原生桌面操作驱动真实 Tauri 窗口（覆盖：默认工作台与空态欢迎、档案抽屉展开/折叠与待采纳徽标、会话搜索切换与历史只读横幅、模型服务设置弹窗与上下文窗口高级项、阅读模式与统一全书导出弹窗）。**产品代码新增验收感知逻辑：no**。
7. **Exploration**：不适用（纯前端设计系统与组件架构重构，不涉及作品知识物化、Base 供给或模型探索工具变更）。

---

## 3. 存量文件 → 目标组件与 Hook 映射蓝图

遵循比例适度工程原则（**只提取当前确有 ≥2 处真实复用或有明确独立变更理由的模块**，不为未来假想需求造空壳组件库）：

### 3.1 全局样式与原语层（新增/收敛）

| 目标路径 | 职责与真实消费者 |
| --- | --- |
| `src/styles/tokens.css` | 完整落地 `48-design-system-and-tokens.md` §3 的色彩、字体、字号、间距、尺寸、圆角、暖阴影、Z-Index 与动效变量；移除旧 `--text`/`--bg` 散装别名 |
| `src/styles/base.css` | 全局盒模型 Reset、`:focus-visible` 琥珀焦点环、`::selection`、克制滚动条、`prefers-reduced-motion` 降级（合并替代原 `index.css` 与 1 行空壳 `App.css`） |
| `src/components/ui/Button.tsx` (+ `.module.css`) | `primary` / `accent` / `secondary` / `ghost` / `danger` × `sm` / `md` / `lg` + `loading` 态；供顶栏、输入坞、候选卡、全部弹窗与阅读模式复用 |
| `src/components/ui/IconButton.tsx` (+ `.module.css`) | 方形图标按钮，强制 `label`（映射 `aria-label` 与 `title`）；供会话新建/归档、作品重命名/移除、提示条关闭复用 |
| `src/components/ui/Dialog.tsx` (+ `.module.css`) | Radix Dialog 统一封装（Portal + 暖色 Overlay + `sm`/`md` 宽度 + 固定 `Header` / 可滚 `Body` / 固定 `Footer`）；供新建/重命名作品、移除确认、模型服务设置、全书导出 4 类弹窗共用 |
| `src/components/ui/DropdownMenu.tsx` (+ `.module.css`) | Radix DropdownMenu 统一封装；供顶栏作品切换与管理菜单消费 |
| `src/components/ui/Field.tsx` (+ `.module.css`) | `Field`（Label + Hint + Error）+ `Input` / `Textarea` / `Select` 及共享 `isImeComposing(event)` 回车守卫；供主输入坞、候选内联编辑、会话搜索、作品弹窗、模型设置共用 |
| `src/components/ui/Tabs.tsx` (+ `.module.css`) | Radix Tabs 统一底边激活线与计数插槽；供作品档案五栏切换消费 |
| `src/components/ui/Badge.tsx` (+ `.module.css`) | `Badge`（`neutral`/`tentative`/`accepted`/`warning`/`danger`）与 `StatusDot`；供候选状态、待采纳徽标、章节审计标签、连接圆点共用 |
| `src/components/ui/Banner.tsx` (+ `.module.css`) | `info` / `warning` / `danger` 页内状态横幅；收敛只读历史会话条、工作台操作通知、阅读模式 `STALE` / `REBUILDING` / `FAILED` 横幅 |
| `src/components/ui/EmptyState.tsx` (+ `.module.css`) | 图标 + 标题 + 引导说明 + 动作插槽；统一工作台新作品欢迎、作品档案空态、阅读模式无正文空态 |

### 3.2 现役业务文件解耦与迁徙表

| 现役文件（现状） | 目标落点与拆分方式 | 消除的具体缺陷 |
| --- | --- | --- |
| `WorkspaceChat.tsx` (1,390 行) + `WorkspaceChat.module.css` (1,234 行) | 拆解为：<br>1. `hooks/useWorkspaceConnection.ts`（Socket/Channel 生命周期、作品切换与初始会话恢复）<br>2. `hooks/useAgentRuntime.ts`（Channel 作用域下的 `agent_runtime` 单一实时视图）<br>3. `hooks/useWorkbenchShortcuts.ts`（桌面快捷键 `⌘,` / `⌘\` / `⌘⇧R` / `⌘N` / `⌘E`）<br>4. `components/workbench/WorkbenchScreen.tsx`（薄布局容器，`drawerOpen` 默认改为 `false`）<br>5. `components/workbench/WorkbenchTopBar.tsx`（52px 顶栏）<br>6. `components/workbench/WorkManageDialogs.tsx`（新建/重命名/移除作品弹窗）<br>7. `components/workbench/ConversationTimeline.tsx`（消息流、翻页、欢迎空态、流式工作态）<br>8. `components/workbench/ComposerDock.tsx`（底部居中操控坞与输入区）<br>9. `components/settings/ProviderSettingsDialog.tsx`（模型服务设置弹窗） | 彻底拆解 2,600+ 行超级单文件；每个子模块单一变更理由、独立自有 `.module.css` |
| `WorkspaceSessionList.tsx` (107 行，寄生 `WorkspaceChat.module.css`) | `components/workbench/SessionPopover.tsx` (+ `SessionPopover.module.css`) | 切断对 `WorkspaceChat.module.css` 的反向寄生，封装完整顶栏会话触发与搜索列表弹层 |
| `AgentRunAnswerPrompt.tsx` (124 行，寄生 `WorkspaceChat.module.css`) + `AuthorQuestionRecord.tsx` (26 行) | `components/workbench/AgentRunAnswerPrompt.tsx` (+ 自有 `.module.css`)、`AuthorQuestionRecord.tsx` | 切断跨文件样式寄生，复用 `Button` / `Badge` 原语 |
| `ModelContextWindowSettings.tsx` (214 行，双 import `WorkspaceChat.module.css`) | `components/settings/ModelContextWindowSettings.tsx` (+ 自有 `.module.css`) | 切断对工作台样式表的跨层依赖，复用 `Field` / `Button` 原语 |
| `UICards.tsx` (222 行) + `UICards.module.css` (204 行) | `components/workbench/AdoptionCards.tsx` (+ `.module.css`) | 消除 `#fffdf8`/`#fafcfa`/`#f9f7f3` 硬编码色值，标签文案收口 `lib/copy.ts`，复用 `Button` / `Badge` / `Textarea` |
| `TranscriptCompactionNotice.tsx` (91 行 + `.module.css`) | `components/workbench/TranscriptCompactionNotice.tsx` (+ `.module.css`) | 对齐 `tokens.css` 语义变量 |
| `MarkdownText.tsx` (64 行 + `.module.css`) | `components/shared/MarkdownText.tsx` (+ `.module.css`) | 上提为跨空间共享只读 Markdown 渲染器，排版对齐 `tokens.css` |
| `StructurePanel.tsx` (300 行 + `.module.css`) | `components/archive/ArchiveDrawer.tsx` (+ `.module.css`) | 复用 `Tabs` / `EmptyState` / `Badge` 原语，内联中文全部收口 `lib/copy.ts` (`ARCHIVE`) |
| `ReadingMode.tsx` (474 行 + 442 行 `.module.css`) | 拆解为：<br>1. `hooks/useBookExport.ts` + `components/shared/ExportBookDialog.tsx`（与工作台共享统一导出进度/结果弹窗）<br>2. `components/reading/ReadingScreen.tsx`（顶栏 + 投影四态 `Banner` 组装）<br>3. `components/reading/ReadingTocSidebar.tsx`（272px 目录与字数审计）<br>4. `components/reading/ReadingCanvas.tsx`（700px 正文画布与滚动章节同步） | 消除 `#fff8e1` 等裸色值；修复工作台与阅读模式「全书导出」交互不一致问题 |

---

## 4. 分批实施检查点（Checkpoints）

每一批均为可独立编译、单测全绿、可原子提交的最小实现步，不留半途破损态：

| Checkpoint | 范围与动作 | Status | 退出门禁 |
| --- | --- | --- | --- |
| **CP0** | **定设计、定规范、定组件蓝图**：新增 [`48-design-system-and-tokens.md`](../../docs/design/ui/48-design-system-and-tokens.md)，统一修订 `07-frontend.md`、`04-frontend.md`、`00-overview.md`、`docs/design/README.md`、`docs/design/ui/README.md`、`40-ui-overview.md`、`pre-implementation-checklist.md`、`AGENTS.md` 并建立本任务与 `B78`/`NEXT` 衔接 | **done (2026-12-08)** | 目录索引链可达、无冲突旧规范引用，提交作者审阅确认 |
| **CP1** | **依赖瘦身与 Design Tokens 基座**：从 `frontend/package.json` 移除零消费依赖（`tailwindcss`、`@tailwindcss/vite`、`react-hook-form`、`@hookform/resolvers`、`@radix-ui/react-tooltip`、`json-schema-to-zod`、`enhanced-resolve`、`remark-gfm`、`remark-parse`、`unified`，锁文件净减 25 包）；落地 `src/styles/tokens.css` 与 `src/styles/base.css`，清理 `App.css` 与 `index.css` | **done (2026-12-08)** | `pnpm install --offline`、`tsc`/`eslint`/`vitest`/`vite build` 全绿 |
| **CP2** | **基础 UI 原语层（`components/ui/`）与文案命名空间收口**：实现 `Button`、`IconButton`、`Dialog`、`DropdownMenu`、`Field`（+ `lib/ime.ts` 组词守卫）、`Tabs`、`Badge`、`Banner`、`EmptyState` 及 6 条交互/无障碍直接单测；扩充 `lib/copy.ts`（`COMMON`/`WORKBENCH`/`ARCHIVE`/`READING`/`SETTINGS`） | **done (2026-12-08)** | `tsc`/`eslint`/`vitest`（88/88）/`vite build` 全绿；`components/ui/` 零业务依赖 |
| **CP3** | **子组件样式去寄生 + 共享全书导出 + 设置/档案/阅读重构**：迁徙 `MarkdownText`、`AdoptionCards`、`ExportBookDialog` + `useBookExport`、`ModelContextWindowSettings`、`ProviderSettingsDialog`、`ArchiveDrawer`、`ReadingScreen`/`ReadingTocSidebar`/`ReadingCanvas` 并清理旧文件 | **done (2026-12-08)** | 0 硬编码裸色值、`tsc`/`eslint`/`vitest`（88/88）/`vite build` 全绿 |
| **CP4** | **`WorkspaceChat` 彻底解耦为 `workbench/*` + `hooks/*`**：抽离 `useWorkspaceConnection`、`useAgentRuntime`、`useWorkbenchShortcuts`，拆分 `WorkbenchScreen`（`drawerOpen` 默认 `false`）、`WorkbenchTopBar`、`SessionPopover`、`WorkManageDialogs`、`ConversationTimeline`、`AgentRunAnswerPrompt`、`TranscriptCompactionNotice`、`ComposerDock`，删除 2,624 行旧 `WorkspaceChat` 及零消费旧模块与临时变量桥接 | **done (2026-12-08)** | 0 跨组件 CSS 寄生、0 裸色值、0 内联样式；`vitest` 89/89、CSS 体积降 20% |
| **CP5** | **真实 Tauri 桌面窗口走查、视觉微调与截图交付**：启动真实桌面环境（`bash scripts/dev.sh`，直连常驻开发库 `priv/ai_novel_studio_dev.db`，未新建数据库），核验工作台默认态、档案抽屉展开态（`⌘\`）、模型服务设置弹窗（`⌘,`）与阅读模式（`⌘⇧R`），修复弹窗首焦点、`高级设置` 折叠箭头与档案字数千分位并复截 4 张真窗截图（`artifacts/b96-frontend-redesign/`），`tauri build --no-bundle` release 构建通过（9.74s） | **done (2026-12-08)** | 4 张真实 Tauri 窗口截图齐备、`prettier`/`tsc`/`eslint`/`vitest`（89/89）/`vite build`/`tauri build --no-bundle` 全绿 |

---

## 4.1 诚实验证边界

- **已验证（enforced_by）**：
  - 静态与自动化门禁：`prettier --check`（全部新改文件通过）、`tsc -b --noEmit`（0 错误）、`eslint .`（0 错误 0 警告）、`vitest run`（12 文件 **89/89 通过**）、`vite build`（成功，CSS 产物 51.5 kB → 41.5 kB，-19.5%）、`tauri build --no-bundle`（release 二进制编译通过）。
  - 架构洁净度：`components/**/*.css` 零裸色值/rgba、TSX 零内联 `style={{...}}`、`components/ui/` 零业务层导入、全仓零跨组件 `.module.css` 寄生导入、`pnpm-lock.yaml` 净减 25 包。
  - 真实 Tauri 原生桌面窗口：直连常驻开发库 `priv/ai_novel_studio_dev.db`（零新建数据库、仅主工作树），实测默认工作台（档案默认折叠 + 待采纳徽标）、作品档案展开态（`⌘\`）、模型服务设置弹窗（`⌘,`）与阅读模式（`⌘⇧R`），原件留存于 `artifacts/b96-frontend-redesign/01..04-*.png`。
- **未在本任务代签的范围**：真实 LLM 端到端写作流、全书导出系统目录选择器落盘等业务运行验收仍归属既有主线（`R19` / `B91`），不以本次前端设计系统重构代签。

---

## 5. 决策日志

- **2026-12-08（作者四项方向拍板）**：
  1. **视觉方向**：延续并精炼「暖纸编辑驾驶舱（Warm Editorial Cockpit）」基调，补齐完整 Token 体系并对齐 ADR-0037 收敛后的单主 Agent 现役界面（本期不引入双主题或推翻重来）。
  2. **设计真源与原型策略**：以 `docs/design/ui/` 文档 + `48-design-system-and-tokens.md` 为主真源，真实 Tauri 窗口渲染截图为视觉交付与验收依据；`novel-studio.pen` 仅对核心画面结构变更按需更新。
  3. **样式与原语路线**：统一采用 Design Tokens（CSS 变量）+ CSS Modules + Radix UI 无头原语封装，清理预装但零消费的 Tailwind CSS / React Hook Form 等依赖。
  4. **推进节奏**：先完成 CP0 文档体系与组件分层蓝图落地，经作者确认后再按 CP1–CP5 分批重构代码。

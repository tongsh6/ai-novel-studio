# Frontend 前端栈

> 状态：现行基线（2026-12-08 按 ADR-0037 与前端设计系统裁决确立，2026-12-19 同步现役目录与平台封装）
>
> 目的：定义 React/TypeScript 前端技术栈、分层目录、与后端契约的消费边界及依赖治理原则。具体视觉令牌与原语设计规范见 [`../ui/48-design-system-and-tokens.md`](../ui/48-design-system-and-tokens.md)，编码细则见 [`../../coding-standards/07-frontend.md`](../../coding-standards/07-frontend.md)。

---

## 1. 现役技术栈总览

```yaml
language:        TypeScript 6.x (strict)
framework:       React 19.x
build:           Vite 8.x
desktop_shell:   Tauri 2.x (@tauri-apps/api, @tauri-apps/plugin-dialog)
state_server:    TanStack Query 5.x (server persistent facts)
state_client:    Zustand 5.x (navigation & active connection ref)
schema:          Zod 4.x (frontend/src/lib/schemas.ts wire validation)
ws_client:       phoenix 1.8.x (Phoenix Channels client)
ui_primitives:   Radix UI (headless Dialog / DropdownMenu / Tabs)
styling:         Design Tokens (CSS Custom Properties) + CSS Modules
markdown:        Streamdown 2.7.1 + @streamdown/cjk 1.0.4 (ADR-0036)
icons:           Lucide React
testing:         Vitest 4.x
lint_format:     ESLint 10 + typescript-eslint + Prettier 3
package:         pnpm
```

> **2026-12-08 依赖收敛裁决**：
> 1. **样式统一为 Design Tokens（CSS 变量）+ CSS Modules**：退役早期预装但全项目零消费的 `tailwindcss` 与 `@tailwindcss/vite`，不维持双套样式体系。
> 2. **轻量受控表单 + Zod 校验**：本项目以对话主输入坞与轻量设置弹窗为主，无重型多步表格表单；退役零消费的 `react-hook-form`、`@hookform/resolvers` 及未使用的 `@radix-ui/react-tooltip`。
> 3. **退役静态 JSON Schema codegen**：按 [`ADR-0037`](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) Wave 1，已退役 `docs/design/schemas/`、`frontend/src/generated/` 及 `json-schema-to-zod` 构建管线，wire 边界统一由 `frontend/src/lib/schemas.ts`（Zod 4）承载。

---

## 2. 核心选型与职责边界

### 2.1 React 19 + TypeScript 6 + Vite 8
- Tauri 2 WebView 一等公民支持，单页桌面应用秒级启动与干净 HMR。
- TypeScript `strict` 模式配合 Zod 4 的 `z.infer`，在 Channel / REST 边界实现编译期与运行时同源类型安全。

### 2.2 Radix UI（无头可访问原语）+ Design Tokens + CSS Modules
- **Radix UI** 提供经过无障碍与焦点陷阱验证的无样式交互原语（`Dialog`、`DropdownMenu`、`Tabs`），由 `frontend/src/components/ui/` 统一封装为带项目视觉样式的基础组件，解决 `overflow: hidden` 容器内浮层裁切、键盘 Esc 关闭与 ARIA 语义一致性问题。
- **Design Tokens（`styles/tokens.css`）+ CSS Modules** 提供零运行时开销、强作用域隔离、适合「暖纸编辑驾驶舱」精细排版控制的样式体系，杜绝跨组件样式类名冲突与超长原子类噪音。

### 2.3 TanStack Query + Zustand + Channel 实时流（状态三分）
以 [`../07-workbench-ui-contract.md`](../07-workbench-ui-contract.md) §2.6（方案 C）为权威契约：
- **TanStack Query**：唯一管理服务端持久业务事实（作品列表、会话快照与历史分页、创作决策与待采纳稿件、作品档案各对象、阅读投影目录与章节正文）。Channel 推送 `session_facts_changed` 时仅触发对应 scoped Query 失效重读，请求消费 `AbortSignal`，不在本地维护第二套历史或候选可变副本。
- **Channel 绑定实时视图（`agent_runtime`）**：当前会话唯一 `AuthoringAgent` owner 的实时状态、作者安全活动摘要与流式生成片段直接归属当前已 join 的 `Channel` 实例；终态落库后由持久事实无缝接替，不跨连接残留虚假运行态。
- **Zustand（`lib/store.ts`）**：仅保留跨顶层空间（Workbench ↔ ReadingMode）的最小界面选择（`mode`、`workId`、`readingChapterId`）与活跃 `connection` 引用。

### 2.4 只读流式 Markdown 展示（ADR-0036）
依据 [`../adr/ADR-0036-streaming-markdown-presentation.md`](../adr/ADR-0036-streaming-markdown-presentation.md)，助手讨论回复与流式生成统一经 `MarkdownText` 封装 `streamdown` + `@streamdown/cjk` 渲染：仅在真实流式生成期开启未闭合语法容错，历史消息静态渲染；作者输入原话与阅读模式小说正文保持纯文本段落语义，不自动 Markdown 化；禁用内联 HTML 执行与当前 WebView 外链导航。

---

## 3. 关键架构纪律

### 3.1 UI 不发明业务语义
- 候选采纳动作（`accept` / `edit_then_accept` / `discard`）与待回答问题选项（`author_choice`）严格消费服务端交付的 `available_actions` 与契约身份（`artifact_id`、`question_ref`、`expected_goal_version`），前端不从中文文案或 `pending` 状态自行拼造可执行权限。
- 阅读模式（`ReadingMode`）与全书导出只消费已采纳权威投影（`reading_projection`），未采纳草稿（`TENTATIVE`）永不混入成品阅读面。

### 3.2 桌面优先（Desktop-First）平台抽象
前端代码在阶段 1（Tauri 2 桌面应用 + Elixir Mix Release sidecar）与未来阶段 2（Web）之间共享，所有平台相关能力必须收口于 `frontend/src/lib/`：

| 能力域 | 封装模块 | 约束 |
| --- | --- | --- |
| 环境与端点探测 | `src/lib/env.ts` | 统一通过 `isTauri` 解析 HTTP / WebSocket 基础地址，禁止在组件硬编码 `localhost` 端口 |
| 导出与系统目录选择 | `src/lib/export.ts` | Tauri 环境走 `@tauri-apps/plugin-dialog` 选择原生目录并由 sidecar 落盘 |
| 作品封面原生选择 | `src/lib/workCover.ts` | 通过 Tauri 原生选择器读取图片字节，不向服务端传递本地文件系统路径 |
| 工作台未发草稿与阅读进度 | `src/lib/composerDrafts.ts` | 封装 `read_composer_drafts` / `save_composer_drafts` 顺序落盘与 Zod 校验 |
| 模型上下文窗口与桌面偏好 | `src/lib/modelContextWindow.ts`、`src/lib/desktopSidecar.ts` | 区分桌面持久化偏好（下次启动注入 sidecar）与当前运行时生效事实 |

---

## 4. 现役目录结构（对齐组件化分层蓝图）

```text
frontend/
├── package.json
├── vite.config.ts
├── tsconfig.json
├── src-tauri/                           # Tauri 2 Rust 外壳与 sidecar 生命周期管理
└── src/
    ├── main.tsx                         # React 根挂载、样式引入与 QueryClientProvider
    ├── App.tsx                          # 顶层空间切换（Workbench / ReadingMode）
    ├── styles/
    │   ├── tokens.css                   # 全局 Design Tokens（色彩/排版/尺度/阴影/动效）
    │   └── base.css                     # 全局 Reset、焦点环、滚动条、reduced-motion
    ├── components/
    │   ├── ui/                          # 无业务语义的基础 UI 原语（各自配 .module.css）
    │   │   ├── Button.tsx
    │   │   ├── IconButton.tsx
    │   │   ├── Dialog.tsx
    │   │   ├── DropdownMenu.tsx
    │   │   ├── Field.tsx                # Field / Input / Textarea / Select + IME 守卫
    │   │   ├── Tabs.tsx
    │   │   ├── Badge.tsx                # Badge & StatusDot
    │   │   ├── Banner.tsx
    │   │   └── EmptyState.tsx
    │   ├── shared/                      # 跨空间共享业务组件
    │   │   ├── MarkdownText.tsx
    │   │   ├── ExportBookDialog.tsx     # 工作台与阅读模式共用的全书导出弹窗
    │   │   ├── AdoptionCards.tsx        # 候选卡片展示与动作渲染
    │   │   ├── AdoptionEditor.tsx       # 整段与局部手改编辑器
    │   │   ├── AdoptionDecisionInbox.tsx # 决策分组与历史参考列表
    │   │   ├── CandidateMaterialDisclosure.tsx # 提案依据材料按需展开查询
    │   │   └── WorkDecisions.tsx        # 已定取舍与稍后决定展示
    │   ├── workbench/                   # 主工作台域（../ui/41, 42, 46, 48）
    │   │   ├── WorkbenchScreen.tsx      # 工作台顶层布局组装（原 WorkspaceChat 解耦后容器）
    │   │   ├── WorkbenchTopBar.tsx      # 52px 顶栏（作品菜单、坐标、会话触发器、状态与工具组）
    │   │   ├── SessionPopover.tsx       # 会话列表、新建/归档与全文检索命中跳转
    │   │   ├── WorkManageDialogs.tsx    # 新建/重命名/确认移除作品弹窗
    │   │   ├── ConversationTimeline.tsx # 消息流、历史加载、空态欢迎、流式工作态、压缩通知
    │   │   ├── AgentRunAnswerPrompt.tsx # 底部问答区、逐题选项与原稿手改确认
    │   │   ├── MaterialReader.tsx       # 原稿阅读、版本差异对照与选段引用
    │   │   ├── TranscriptCompactionNotice.tsx
    │   │   └── ComposerDock.tsx         # 底部居中操控坞与多行输入区
    │   ├── archive/                     # 作品档案抽屉域（../ui/43, 48）
    │   │   ├── ArchiveDrawer.tsx        # 默认折叠的 368px 五栏作品档案面板
    │   │   ├── WorkOverview.tsx         # 作品概览、封面与全书大纲
    │   │   ├── ProfileDialog.tsx        # 作品资料分项编辑弹窗
    │   │   ├── PeoplePanel.tsx          # 人物档案与正文中出现的人物线索
    │   │   ├── ProseMentions.tsx        # 已采纳正文人物/称呼字面检索
    │   │   └── DecisionShelf.tsx        # 档案「创作决策」标签页承载区
    │   ├── reading/                     # 阅读模式域（../ui/44, 48）
    │   │   ├── ReadingScreen.tsx        # 阅读模式主容器与投影四态横幅
    │   │   ├── ReadingTocSidebar.tsx    # 272px 卷章目录与字数/审计摘要
    │   │   └── ReadingCanvas.tsx        # 700px 正文阅读画布
    │   └── settings/                    # 模型服务设置域（../ui/46 §9.10, 48）
    │       ├── ProviderSettingsDialog.tsx
    │       └── ModelContextWindowSettings.tsx
    ├── hooks/
    │   ├── useWorkspaceConnection.ts    # Socket/Channel 订阅切换与初始会话恢复
    │   ├── useAgentRuntime.ts           # 单一 Channel 作用域下的实时运行态投影
    │   ├── useComposerDrafts.ts         # 作品/会话隔离的未发草稿、题内回复与阅读位置状态
    │   ├── usePeople.ts                 # 人物档案目录与候选人物过滤状态
    │   ├── useProfileEditor.ts          # 作品资料与封面编辑保存流程
    │   ├── useWorkDecisions.ts          # 稍后决定与已定取舍查询及操作
    │   ├── useWorkbenchShortcuts.ts     # 桌面全局快捷键（⌘, / ⌘\ / ⌘⇧R / ⌘N / ⌘E）
    │   └── useBookExport.ts             # 全书导出目录选择与进度状态机
    └── lib/
        ├── env.ts
        ├── store.ts
        ├── schemas.ts                   # Zod 4 wire schemas & types
        ├── copy.ts                      # 中文网文界面文案唯一真源
        ├── ime.ts                       # 中文输入法组词状态守卫
        ├── displayNames.ts              # 作品/对象可见标题归一
        ├── socket.ts
        ├── sessions.ts
        ├── works.ts
        ├── turnResultWire.ts            # TurnResult 契约漂移容错校验
        ├── agentRunStateWire.ts         # 活跃 run 状态与问题题序纯投影
        ├── authorVisible.ts             # 作者可见文本与系统提示归属边界
        ├── transcriptCompactionView.ts  # 上下文整理状态视图投影
        ├── authorDecision.ts            # 作者决策发送与回执核验
        ├── candidateDecision.ts         # 候选动作与版本分组纯模型
        ├── manuscript.ts                # 稿件正文、卷纲、版本差异与引用构造
        ├── composerDrafts.ts            # 本机草稿与阅读位置的 Tauri IPC 封装
        ├── people.ts                    # 人物档案与正文命中定位纯模型
        ├── workProfile.ts               # 作品资料校验与冲突合并
        ├── workCover.ts                 # 作品封面原生文件选择封装
        ├── workDecisions.ts             # 创作决策纯投影与过滤
        ├── readingProjection.ts
        ├── readingProjectionQuery.ts
        ├── modelProvider.ts
        ├── modelProviderIdentity.ts
        ├── modelContextWindow.ts
        ├── providerHealth.ts
        ├── export.ts
        ├── assistantDisplayName.ts      # SU-03 作品级助手昵称偏好（待产品必要性复核）
        └── desktopSidecar.ts            # SU-04 桌面 sidecar 启动状态读取（待打包接线）
```

---

## 5. 与 `docs/design/ui/` 文档的映射关系

| UI 设计文档 | 前端实现落点 |
| --- | --- |
| [`40-ui-overview.md`](../ui/40-ui-overview.md) | `App.tsx`、三大空间顶层职责与默认折叠边界 |
| [`41-workbench-layout.md`](../ui/41-workbench-layout.md) | `components/workbench/`（`WorkbenchScreen`、`WorkbenchTopBar`、`ConversationTimeline`、`MaterialReader`、`ComposerDock`） |
| [`42-card-system.md`](../ui/42-card-system.md) | `components/shared/AdoptionCards.tsx`、`AdoptionEditor.tsx`、`CandidateMaterialDisclosure.tsx`、`components/workbench/MaterialReader.tsx` |
| [`43-structure-panel.md`](../ui/43-structure-panel.md) | `components/archive/*`（`ArchiveDrawer`、`WorkOverview`、`ProfileDialog`、`PeoplePanel`、`ProseMentions`、`DecisionShelf`）与 `components/shared/WorkDecisions.tsx`、`AdoptionDecisionInbox.tsx` |
| [`44-reading-mode.md`](../ui/44-reading-mode.md) | `components/reading/*` |
| [`46-state-and-feedback.md`](../ui/46-state-and-feedback.md) | `hooks/useAgentRuntime.ts`、`hooks/useComposerDrafts.ts`、`AgentRunAnswerPrompt.tsx`、`TranscriptCompactionNotice.tsx`、`settings/*` |
| [`47-ui-copy-guidelines.md`](../ui/47-ui-copy-guidelines.md) | `lib/copy.ts` |
| [`48-design-system-and-tokens.md`](../ui/48-design-system-and-tokens.md) | `styles/tokens.css`、`styles/base.css`、`components/ui/*`、`components/shared/*` |

---

## 6. 验证与门禁策略

| 层级 | 工具 / 方式 | 保护目标 |
| --- | --- | --- |
| 静态格式与规范 | Prettier + ESLint + TypeScript `tsc -b --noEmit` | 零格式漂移、零类型错误、零未使用变量与 Hook 依赖隐患 |
| 单元与组件交互 | Vitest（`lib/__tests__` + 关键交互组件测试） | wire Zod 解析、会话/阅读投影纯转换、待回答/设置/采纳交互状态因果 |
| 构建验证 | 本地 `vite build`；正式版本 Tag CI 才运行 Tauri 打包 | 静态资源打包与桌面原生外壳集成无断裂 |
| 真实桌面验收 | `bash scripts/dev.sh` 真实 Tauri 窗口走查与截图 | 真实 WebView 字体排版、原生对话框桥接、Channel 实时交互与视觉还原 |

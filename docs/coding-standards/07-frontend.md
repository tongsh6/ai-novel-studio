# 前端规范

TypeScript 6 + React 19 + Vite 8 + Tauri 2 桌面优先项目的前端编码与架构规范。视觉真源见 [`../design/ui/48-design-system-and-tokens.md`](../design/ui/48-design-system-and-tokens.md)，技术选型见 [`../design/tech-stack/04-frontend.md`](../design/tech-stack/04-frontend.md)。

---

## 7.1 目录结构与分层边界

按「全局样式令牌 → 无业务 UI 原语 → 业务域组件 → 状态/副作用 Hook → 协议与工具库」五层单向依赖组织，禁止反向引用：

```text
frontend/src/
├── styles/
│   ├── tokens.css           # 唯一 Design Tokens 真源（对齐 48-design-system-and-tokens.md）
│   └── base.css             # Reset、焦点环、滚动条、reduced-motion 全局基线
├── components/
│   ├── ui/                  # 基础 UI 原语（Button/Dialog/DropdownMenu/Input/Tabs/Badge/Banner/EmptyState）
│   ├── workbench/           # 主工作台业务组件（顶栏、会话弹层、消息时间线、底部问答、原稿阅读、操控坞、作品弹窗）
│   ├── archive/             # 右侧作品档案面板及分栏子组件（概览、目录、人物与正文检索、设定与伏笔、创作决策）
│   ├── reading/             # 阅读模式业务组件（顶栏、目录侧栏、章节阅读画布）
│   ├── settings/            # 模型服务设置弹窗与上下文窗口高级配置
│   └── shared/              # 跨空间共享业务组件（MarkdownText、ExportBookDialog、AdoptionCards/Editor/DecisionInbox、CandidateMaterialDisclosure、WorkDecisions）
├── hooks/                   # 业务连接、实时运行流、快捷键、全书导出等自定义 Hook
└── lib/                     # 纯协议与数据层（socket、schemas、queries、store、copy、env、export）
```

**单向依赖律**：
- `lib/` 不引用 `hooks/` 或 `components/`；
- `components/ui/` 只依赖 React、Radix UI、Lucide 与 `styles/tokens.css`，**严禁引用 `lib/store`、`lib/socket`、`lib/copy` 或任何小说领域类型**；
- `workbench/`、`archive/`、`reading/`、`settings/` 之间不互相深入引用内部子组件；确需跨空间复用的业务组件上提至 `components/shared/`。

---

## 7.2 样式与 Design Tokens 纪律

本项目统一采用 **Design Tokens（CSS Custom Properties）+ CSS Modules**，不使用 Tailwind 原子类，也不引入 CSS-in-JS。

1. **禁止内联样式**：禁止在 JSX 中编写 `style={{ ... }}`（极个别运行时连续几何量如动态导出进度条宽度，须通过受控 CSS 变量如 `style={{ "--progress": `${pct}%` } as CSSProperties}` 或 `<progress>` 原生元素承载，禁止内联颜色/间距/排版）。
2. **禁止硬编码视觉字面量**：组件 `.module.css` 中的颜色、背景、边框、圆角、阴影、字体栈、Z-Index 与过渡时长必须引用 `styles/tokens.css` 中的语义变量（如 `var(--surface-elevated)`、`var(--status-warn-bg)`），禁止散落 `#fff8e1`、`#fafcfa` 等裸色值。
3. **严禁跨组件 CSS Modules 寄生**：每个拥有样式的组件只能 `import styles from "./<OwnName>.module.css"` 或组合 `components/ui/` 原语；**绝对禁止跨组件直接导入其他业务组件的 `.module.css`**（如子组件导入 `WorkspaceChat.module.css`）。
4. **状态语义驱动样式**：变体或状态差异优先使用语义 `data-*` 属性选择器（如 `.card[data-tone="tentative"]`、`.dot[data-connected="true"]`）或明确的模块类名映射，保证可读且无全局类名污染。

```tsx
// BAD — 跨文件寄生父组件样式 + 硬编码内联样式
import parentStyles from "./WorkspaceChat.module.css";
<div className={parentStyles.card} style={{ backgroundColor: "#fffdf8" }}>...</div>

// GOOD — 消费自身 CSS Module + 语义状态属性（内部绑定 --accent-surface 等 Token）
import styles from "./AdoptionCard.module.css";
<div className={styles.card} data-tone="tentative">...</div>
```

---

## 7.3 基础 UI 原语与无障碍（A11y）纪律

1. **原语统一封装**：模态弹窗（`Dialog`）、下拉菜单（`DropdownMenu`）、标签页（`Tabs`）统一由 `components/ui/` 基于 Radix UI 封装（内置 Portal 逃逸、遮罩、焦点管理与三段式结构）；业务组件直接消费封装后的原语，禁止在各业务文件中重复手写 `Dialog.Portal` + `Dialog.Overlay` 样板或裸 `<div>` 假弹窗。
2. **完整交互状态**：所有可交互组件必须明确处理 `default / hover / focus-visible / active / disabled`（异步提交动作还须覆盖 `loading` 防连点态）。
3. **可访问性底线**：
   - 纯图标按钮统一使用 `IconButton` 原语，强制具备 `aria-label`；
   - 状态指示不得仅靠颜色圆点表达，须伴随可见状态文本或可访问标签；
   - 所有单行/多行文本输入框绑定 `Enter` 快捷键提交时，**必须检测中文输入法组词状态**（`!event.nativeEvent.isComposing && event.keyCode !== 229`），防止拼音选词回车误触发发送。
4. **场景化验收红线**：生产组件优先暴露标准 HTML role、`aria-*`、`<label>`、`placeholder` 与用户可见文案；**严禁添加 `data-testid`、slice 专用隐藏属性或验收感知分支**。

---

## 7.4 状态管理与职责分离

严格遵循 [`../design/07-workbench-ui-contract.md`](../design/07-workbench-ui-contract.md) §2.6（业务事实交付与消费方案 C），按数据所有权三分，禁止把同一服务端事实复制到多处 state：

| 状态类别 | 唯一承载 | 规范约束 |
| --- | --- | --- |
| **服务端持久业务事实**（作品列表、会话与消息分页、创作决策与待采纳稿件、作品档案、阅读投影） | **TanStack Query** | Query key 绑定真实业务身份（`workId`、`sessionId`、`chapterId`）；请求函数透传 `AbortSignal`；Channel `session_facts_changed` 只触发对应 scoped Query 失效重读，不手工拼接本地历史账本 |
| **单主 Agent 实时运行视图**（当前活跃 run 状态、有序活动摘要、流式生成片段） | **Channel 绑定的实时 Hook**（`useAgentRuntime`） | 严格归属当前已 join 的 `Channel` 实例；切换作品/会话或重连时随旧实例自动失效；已提交事实落库后自然接替临时流式片段 |
| **全局界面导航与本地交互草稿**（当前空间 `mode`、`workId`、`readingChapterId`、活跃 `connection`、输入框未发草稿、抽屉/弹窗开关） | **Zustand (`lib/store.ts`) / 组件局部 `useState`** | Zustand 只存跨顶层空间共享的最小导航与连接引用；未发送输入草稿按 `[workId, sessionId]` 作用域隔离保存，切换会话不串台、不丢失 |

### 组件职责边界

- **基础原语组件（`components/ui/*`）**：纯受控/无头包装展示，零业务耦合。
- **业务展示子组件**：接收明确类型化的 props 与事件回调，不直接持有 `Channel` 实例发写命令；自包含的按需只读面板（如 `CandidateMaterialDisclosure`、`WorkOverview`、`ProseMentions`、`WorkDecisions`）可直接绑定带真实业务身份的 scoped `useQuery`，但不得把服务端数据复制进本地可变 state。
- **容器组件与领域 Hook（`hooks/*`）**：收拢 Channel 订阅、Query 编排、命令发送与错误转译，单个容器文件只承担清晰的布局组装职责（遵循 [03 — 模块边界 §3.2](03-module-boundaries.md)「一个模块一个变更理由」）。

---

## 7.5 类型安全、契约校验与桌面平台边界

1. **严格类型与运行时边界校验**：
   - TypeScript `strict` 全开，**禁止 `any`**（外部未知载荷先以 `unknown` 接收）；
   - `ADR-0037` 已退役静态 JSON Schema codegen（`generated/`），前后端 wire 边界 DTO 与枚举统一收口于 `frontend/src/lib/schemas.ts`（Zod 4 schema + `z.infer` 派生类型），禁止在业务组件内手写重复的松散接口断言。
2. **Tauri 桌面优先边界**：
   - 环境端点与平台判定统一经 `frontend/src/lib/env.ts`（`isTauri`）获取，禁止硬编码端口或 URL；
   - 文件/目录选择、本地偏好读写与 sidecar 状态交互统一通过 `lib/` 下封装的 `@tauri-apps/*` 模块调用，禁止在组件中裸调浏览器 `window.location.*`、`window.prompt/confirm/alert` 或使外链直接导航当前 Tauri WebView。

---

## 7.6 文案集中管理与设计追溯

1. **文案收口 `lib/copy.ts`**：所有面向作者可见的按钮标签、占位符、空态引导、错误提示与状态徽标文本统一收口至 `frontend/src/lib/copy.ts`（按 `COMMON`、`MATERIALS`、`WORKBENCH`、`PROFILE`、`WORK_DECISIONS`、`ARCHIVE`、`PEOPLE`、`READING`、`SETTINGS` 分组），遵循 [`../design/ui/47-ui-copy-guidelines.md`](../design/ui/47-ui-copy-guidelines.md)，不向用户直接暴露内部英文枚举或 reason code，禁止在 TSX 中散落硬编码中文文案。
2. **组件头部设计追溯注释**：
   - 基础原语组件（`components/ui/*`）顶部标注：
     ```ts
     // Design: docs/design/ui/48-design-system-and-tokens.md §4
     ```
   - 业务画面组件顶部标注对应的 UI 设计章节（若有对应 Pencil 关键画板则一并标注）：
     ```ts
     // Design: docs/design/ui/41-workbench-layout.md §3, 48-design-system-and-tokens.md §5
     // Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
     ```

---

## 7.7 前端测试与提交门禁

1. **直接产品行为测试**：遵循项目最高工程约束（禁止测试的测试、禁止无现实依据的过度防御测试）。
   - 纯转换、wire 解析、状态投影与查询键逻辑在 `frontend/src/lib/__tests__/` 中用 Vitest 直接验证；
   - 具备独立交互状态判据的业务组件用 Vitest（配合 `react-dom/server` `renderToStaticMarkup`）验证真实用户可见语义与回调因果，不为纯样式类名或第三方 Radix 内部行为编写冗余快照测试。
2. **提交前必跑门禁**：
   ```bash
   cd frontend && pnpm check && pnpm build
   ```
   （其中 `pnpm check` 依次执行 `prettier --check`、`tsc -b --noEmit`、`eslint .`、`vitest run`）。
3. **真实 Tauri 窗口视觉交付**：涉及界面布局、样式、交互状态变更时，必须在真实 Tauri 桌面窗口（`pnpm tauri dev`）核验关键可见状态（含默认态、空态、交互激活态/错误态）并向作者提供真实窗口截图审阅。

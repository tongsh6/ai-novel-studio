# 48 Design System & Tokens（设计系统与视觉令牌规范）

> 状态：现行基线（2026-12-08 作者裁决确立）
>
> 角色：定义 AI Novel Studio「暖纸编辑驾驶舱（Warm Editorial Cockpit）」的完整视觉令牌（Design Tokens）、排版与空间尺度、基础 UI 原语（Primitives）交互状态契约，以及收敛后单主 Agent 界面的视觉映射规则。

---

## 1. 语义来源与边界

### 1.1 语义来源

- [`../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md`](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)：统一单主 Agent 运行边界与精简前端工作台范围。
- [`../adr/ADR-0036-streaming-markdown-presentation.md`](../adr/ADR-0036-streaming-markdown-presentation.md)：只读流式 Markdown 呈现边界。
- [`../07-workbench-ui-contract.md`](../07-workbench-ui-contract.md) §2.5–§2.6：统一主 Agent 产品交互与业务事实交付消费契约（方案 C）。
- [`40-ui-overview.md`](40-ui-overview.md)：三大核心空间（工作台、作品档案、阅读模式）与中文网文作者语境。
- [`47-ui-copy-guidelines.md`](47-ui-copy-guidelines.md)：中文网文编辑语气与文案分层规范。

### 1.2 不负责范围与不得反向驱动的边界

1. 本文只定义**视觉令牌、控件几何尺度、交互状态反馈与基础 UI 原语规范**，绝不新增业务 `card_type`、`action_type`、运行状态枚举或领域语义。
2. 基础原语组件（`frontend/src/components/ui/*`）不持有任何小说业务知识、不发请求、不读取全局业务 store。
3. **设计真源与原型关系（2026-12-08 裁决）**：`docs/design/ui/` 文档与本文 Token 规范为前端视觉与交互的**主真源**；产品界面改动的正式视觉交付以**当前源码构建的真实 Tauri 窗口截图**为准；`novel-studio.pen` 仅在核心画面发生信息架构或关键布局变更时按需同步更新，基础原语样式微调无需反向维护独立画板。

---

## 2. 视觉方向：暖纸编辑驾驶舱（Warm Editorial Cockpit）

本项目服务于需要连续数小时专注码字、推敲大纲与审读正文的中文长篇小说作者。界面横跨两种设计模态：

| 模态 | 覆盖表面 | 设计优先级 |
| --- | --- | --- |
| **Operate（操作态）** | 主工作台顶栏、对话流操控坞、候选采纳卡、作品档案抽屉、设置与作品管理弹窗 | 高可扫读性、克制低噪、标准桌面控件直觉、明确的状态可解释性；工具隐入任务，拒绝无目的装饰 |
| **Read（阅读态）** | 阅读模式（Reading Mode）、章节长正文候选预览 | 舒适行宽（每行 36–42 汉字）、宽松行高、纸面呼吸感、零干扰版面 |

### 核心美学准则

1. **微暖纸面分层，拒绝冷白 SaaS 后台感**：以暖米白（`#fcfaf7`）为主画布，暖灰米色（`#f6f2eb`）承载顶栏与侧边档案柜，纯白（`#ffffff`）仅用于浮起的输入坞、交互卡片与弹窗表面，形成自然的桌面纸张叠放层次。
2. **炭墨主操作 + 琥珀墨色焦点**：常规主提交动作（如「发送」「保存」「确认」）采用沉稳的深炭墨色（`#1c1917`）；琥珀色（`#c26d0a`）严格克制，仅用于焦点轮廓（focus ring）、待采纳候选（Tentative）提醒、活跃选中指示与关键品牌点缀，禁止大面积平铺高饱和色块。
3. **状态不只靠颜色**：所有状态（已连接/未连接、待采纳/已采纳/已舍弃、阅读投影新鲜/待刷新/失败、只读历史会话）必须同时具备语义文案或图标区分。

---

## 3. Design Tokens 完整契约（CSS Custom Properties）

所有 Token 集中定义于 `frontend/src/styles/tokens.css`（由 `frontend/src/main.tsx` 统一引入）。**全面废弃 `--text`、`--text-h`、`--bg`、`--border` 等早期散装别名**，业务 `.module.css` 严禁硬编码 hex / rgb 色值、圆角字面量或自定义阴影。

### 3.1 色彩令牌（Color Tokens）

#### 表面层级（Surface）

| Token | 色值 | 用途 |
| --- | --- | --- |
| `--surface-canvas` | `#fcfaf7` | 应用主画布背景（对话流背景、阅读正文画布） |
| `--surface-panel` | `#f6f2eb` | 次级结构层（顶部工具栏、右侧作品档案抽屉、阅读目录侧栏） |
| `--surface-elevated` | `#ffffff` | 浮起交互表面（主输入坞、默认卡片、下拉触发器、模态弹窗主体） |
| `--surface-subtle` | `#f9f6f0` | 轻度区分表面（只读/已归档卡片底、代码块背景、折叠条底色） |
| `--surface-hover` | `#efeae1` | 透明/次级控件的悬停背景 |
| `--surface-active` | `#e6dfd3` | 控件按下（active）或列表项强选中背景 |
| `--surface-inverse` | `#1c1917` | 深炭墨主按钮、高对比反转表面 |
| `--surface-inverse-hover` | `#2f2a27` | 深炭墨主按钮悬停态 |
| `--surface-overlay` | `rgba(28, 25, 23, 0.42)` | 模态框背景遮罩（暖黑半透明，不用纯黑 `#000`） |

#### 前景与文字（Foreground，均满足暖底 WCAG AA 对比度）

| Token | 色值 | 对比度（基于 canvas） | 用途 |
| --- | --- | --- | --- |
| `--fg-primary` | `#1c1917` | 16.4 : 1 | 标题、正文、主操作文字、用户输入文本 |
| `--fg-secondary` | `#57534e` | 7.3 : 1 | 次级说明、工具栏按钮默认态、档案摘要正文 |
| `--fg-muted` | `#78716c` | 4.6 : 1 | 辅助元信息、时间戳、字数后缀、键盘快捷键提示、占位符 |
| `--fg-disabled` | `#a8a29e` | — | 禁用态文字与图标（需配合 `cursor: not-allowed` 或透明降权） |
| `--fg-inverse` | `#fcfaf7` | — | 深色主按钮上的文字与图标 |
| `--fg-accent` | `#b45309` | 5.1 : 1 | 文字态琥珀强调（当前问题、高亮标签，比图形色略深以保对比度） |

#### 边框与分隔（Border）

| Token | 色值 | 用途 |
| --- | --- | --- |
| `--border-subtle` | `#e7e0d6` | 面板分割线、普通卡片外框、列表分隔线 |
| `--border-default` | `#dcd3c6` | 输入框、次级按钮、下拉触发器默认描边 |
| `--border-strong` | `#c7bba9` | 控件悬停描边、激活态工具按钮描边、工具栏竖向分割短线 |
| `--border-focus` | `#c26d0a` | `:focus-visible` 键盘焦点环与输入坞聚焦描边 |

#### 品牌强调与语义状态（Accent & Status）

| 语义域 | Token | 值 | 用途 |
| --- | --- | --- | --- |
| **Accent / Tentative** | `--accent-primary` | `#c26d0a` | 琥珀主图形色、光标色（`caret-color`）、焦点轮廓 |
| | `--accent-hover` | `#a85c07` | 琥珀按钮悬停色 |
| | `--accent-bg` | `rgba(194, 109, 10, 0.10)` | 待采纳胶囊标签底色、文本选区背景 |
| | `--accent-surface` | `#fffdf8` | 待采纳（`TENTATIVE`）候选卡整体暖底（替代硬编码 `#fffdf8`） |
| | `--accent-border` | `rgba(194, 109, 10, 0.34)` | 待采纳候选卡与待回答提示条边框 |
| **Success / Accepted** | `--status-ok-fg` | `#28613b` | 已采纳状态标签、模型已连接圆点、成功文案 |
| | `--status-ok-bg` | `#eef6f0` | 已采纳胶囊底色 |
| | `--status-ok-surface` | `#fafcfa` | 已采纳候选卡底色（替代硬编码 `#fafcfa`） |
| | `--status-ok-border` | `#c9e1cf` | 已采纳卡片与横幅边框 |
| **Warning / Stale** | `--status-warn-fg` | `#9a5b06` | 阅读投影过期（`STALE`）、只读历史提示、断连重连提示文字 |
| | `--status-warn-bg` | `#fdf6e7` | 警告/过期横幅底色（替代硬编码 `#fff8e1`） |
| | `--status-warn-border` | `#ebd09e` | 警告/过期横幅边框 |
| **Danger / Error** | `--status-danger-fg` | `#b42318` | 错误文案、停止生成、移除作品等破坏性操作 |
| | `--status-danger-hover` | `#912018` | 实心危险按钮悬停色 |
| | `--status-danger-bg` | `#fef3f2` | 失败横幅、危险次级按钮悬停底色 |
| | `--status-danger-border` | `#f5c6c2` | 错误输入框与失败横幅边框 |
| **Info / Notice** | `--status-info-fg` | `#44403c` | 中性系统提示、上下文整理提示文字 |
| | `--status-info-bg` | `#f3efe8` | 中性提示条背景 |
| | `--status-info-border` | `#ddd5c8` | 中性提示条边框 |

---

### 3.2 字体与排版令牌（Typography Tokens）

桌面应用必须**离线零外网字体请求即开即用**，不声明未打包进应用的幽灵字体名，采用针对 macOS / Windows / Linux 调优的原生中英混排字体栈，并使用**固定字号阶梯**（不使用流式 `clamp()`）：

```css
--font-sans:
  -apple-system, BlinkMacSystemFont, "PingFang SC", "Hiragino Sans GB",
  "Microsoft YaHei UI", "Segoe UI", Roboto, sans-serif;
--font-serif:
  "Songti SC", "STSong", "Noto Serif CJK SC", "SimSun", Georgia, serif;
--font-mono:
  ui-monospace, "SF Mono", SFMono-Regular, Menlo, Monaco, Consolas, monospace;
```

- **字体分工纪律**：
  - `--font-sans`：用于全部工作台 UI 控件、按钮、标签、表单、对话流与档案卡片。**严禁在按钮、徽标、表头中使用衬线字体。**
  - `--font-serif`：仅限阅读模式（Reading Mode）的书名/卷章标题及可选的沉浸正文排版、空态引导主标题使用。
  - `--font-mono`：用于字数统计、Token 窗口数值、快捷键提示，数值列统一开启 `font-variant-numeric: tabular-nums`。

#### 字号与行高阶梯

| Token | 尺寸 | 推荐行高 | 典型用途 |
| --- | --- | --- | --- |
| `--text-xs` | `11px` | `1.35` (`--leading-tight`) | 胶囊徽标、分区小标题、元信息标签、快捷键说明 |
| `--text-sm` | `12.5px` | `1.45` (`--leading-snug`) | 顶栏按钮、Tab 标签、辅助提示、次级列表元信息 |
| `--text-base` | `14px` | `1.55` (`--leading-normal`) | 应用默认字号：对话消息、输入框、卡片内容、弹窗表单 |
| `--text-md` | `15px` | `1.6` | 弹窗标题、候选卡片主标题、档案卷标题 |
| `--text-lg` | `17px` | `1.85` (`--leading-prose`) | 阅读模式小说正文（长读低疲劳尺度） |
| `--text-xl` | `20px` | `1.4` | 空态欢迎主标题、阅读模式卷标题 |
| `--text-2xl` | `24px` | `1.35` | 阅读模式章节大标题 |

#### 阅读与操作列宽令牌（Measure）

| Token | 宽度 | 依据与用途 |
| --- | --- | --- |
| `--measure-chat` | `740px` | 对话流自然语言阅读轨道（对齐 `41-workbench-layout.md` §4.2 的 `680–760px` 约束） |
| `--measure-action` | `840px` | 底部操控坞、候选对比卡片容器最大轨道（对齐 `820–880px` 操作轨道约束） |
| `--measure-prose` | `700px` | 阅读模式正文单列宽度（`17px` 字号下约 38–40 汉字/行，最佳中文长读视幅） |

---

### 3.3 间距、尺寸、圆角、阴影与动效令牌

#### 间距阶梯（4px 基准网格）

- `--space-1`: `4px` · `--space-1-5`: `6px` · `--space-2`: `8px` · `--space-2-5`: `10px`
- `--space-3`: `12px` · `--space-3-5`: `14px` · `--space-4`: `16px` · `--space-5`: `20px`
- `--space-6`: `24px` · `--space-8`: `32px` · `--space-10`: `40px`

#### 布局与控件标准尺寸（Sizing）

- 布局骨架：`--size-topbar: 52px`（工作台与阅读模式顶栏统一高度）、`--size-panel-archive: 368px`（右侧作品档案宽度）、`--size-panel-toc: 272px`（阅读模式左侧目录宽度）。
- 交互控件高度（按钮、单行输入框、下拉触发器严格共用同一高度体系，保证同行对齐）：
  - `--control-sm: 28px`（紧凑卡片内操作、小胶囊动作）
  - `--control-md: 32px`（顶栏控件、常规弹窗按钮、标准工具按钮）
  - `--control-lg: 36px`（弹窗表单输入框、主操作按钮）
- 弹窗标准宽度：`--dialog-sm: 420px`（新建/重命名/确认移除作品、导出进度）、`--dialog-md: 520px`（模型服务设置）。

#### 圆角、阴影、层级与动效

- **圆角**：`--radius-xs: 4px` · `--radius-sm: 6px`（按钮/输入框） · `--radius-md: 10px`（卡片/下拉菜单） · `--radius-lg: 14px`（主输入坞/模态弹窗） · `--radius-pill: 9999px`（徽标/状态圆点）。
- **暖调阴影**（带微弱暖棕底色，避免冷黑灰悬浮脏感）：
  - `--shadow-sm: 0 1px 2px rgba(28, 25, 23, 0.05)`
  - `--shadow-md: 0 8px 24px -4px rgba(28, 25, 23, 0.10), 0 2px 6px -1px rgba(28, 25, 23, 0.05)`（Popover / DropdownMenu）
  - `--shadow-lg: 0 20px 44px -8px rgba(28, 25, 23, 0.16), 0 4px 12px -2px rgba(28, 25, 23, 0.06)`（Modal Dialog）
- **Z-Index 唯一阶梯**：`--z-sticky: 10` · `--z-topbar: 20` · `--z-popover: 40` · `--z-overlay: 90` · `--z-dialog: 100`。
- **动效纪律**：`--duration-fast: 120ms`（按钮悬停/色彩过渡）、`--duration-normal: 180ms`（抽屉/弹层显隐）、`--ease-standard: cubic-bezier(0.2, 0, 0, 1)`。严禁无状态语义的装饰动画，全局样式表必须在 `@media (prefers-reduced-motion: reduce)` 下将过渡收敛至瞬时完成。

---

## 4. 基础 UI 原语契约（`components/ui/`）

所有通用交互控件收口至 `frontend/src/components/ui/`，每个原语独立持有 `<Name>.tsx` 与 `<Name>.module.css`，**覆盖完整交互状态（default / hover / focus-visible / active / disabled / loading / error）**：

1. **`Button` & `IconButton`**
   - 语义变体：`primary`（深炭墨底白字，全局主确认/发送）、`accent`（琥珀底白字，高权重创作采纳）、`secondary`（白底 `--border-default` 描边，次要并列动作）、`ghost`（透明底悬停暖灰，低权重取消/工具栏按钮）、`danger`（白底红框红字或实心红底，用于停止生成、确认移除）。
   - 尺寸：`sm` (`28px`)、`md` (`32px`)、`lg` (`36px`)；支持 `loading` 态（内置旋转图标并锁定重复点击）。
   - `IconButton` 强制要求传入 `label: string`（自动映射至 `aria-label` 与默认 `title`）。
2. **`Dialog`（基于 `@radix-ui/react-dialog`）**
   - 强制固定三段式结构：`DialogHeader`（标题 + 可选关闭按钮）+ `DialogBody`（超出视口时独立纵向滚动）+ `DialogFooter`（左辅助动作/状态提示 + 右取消/主确认动作组）。
   - 统一 Portal 渲染以逃逸父容器 `overflow: hidden`，内置暖色遮罩、Esc 关闭与焦点陷阱。
3. **`DropdownMenu`（基于 `@radix-ui/react-dropdown-menu`）**
   - 统一 Portal 弹出层圆角（`--radius-md`）、阴影（`--shadow-md`）、条目高度（`32px`）、选中态、分隔线及危险动作样式。
4. **`Field` / `Input` / `Textarea` / `Select`**
   - `Field` 统一承载 `<label>`、说明文字（hint）与错误提示（`role="alert"`）。
   - 单行/多行输入回车提交统一走共享的输入法组词守卫（`!event.nativeEvent.isComposing && event.keyCode !== 229`），杜绝中文拼音选词回车误触发提交。
5. **`Tabs`（基于 `@radix-ui/react-tabs`）**
   - 统一底边激活指示线、横向溢出滚动与右侧计数徽标插槽（用于作品档案五栏切换等场景）。
6. **`Badge` & `StatusDot`**
   - `Badge` 语义色调：`neutral`、`tentative`（琥珀）、`accepted`（墨绿）、`warning`、`danger`。
   - `StatusDot` 用于连接状态指示（模型已连接/未连接、WebSocket 连接中），必须与相邻可见状态文本成对出现。
7. **`Banner`**
   - 统一页内横幅（`info` / `warning` / `danger` + 可选右侧操作按钮或关闭按钮），收敛工作台历史会话只读条、底部错误通知、阅读模式 `STALE` / `REBUILDING` / `FAILED` 投影状态条。
8. **`EmptyState`**
   - 统一空态结构（克制线性图标 + 标题 + 教你下一步如何操作的引导文案 + 可选快捷动作插槽），用于新作品首屏欢迎、档案各栏空态、阅读模式无已采纳正文空态。

---

## 5. 收敛后单主 Agent 现役界面映射与默认态校准

依据 [`ADR-0037`](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)，早期 `41`–`46` 文档及部分历史原型画板中的**长跑预算进度条、连贯性风险计数徽标、可恢复运行/本次只做一步切换开关、五本账脉络与审读修订回执**已随旧子系统一并退役，不再在现役前端实现中出现。下表记录界面职责。档案入口、主对话流与底部问答按 2026-12-14 作者裁决列出目标。已接入逐题问答、中断接回、无稿问题重提及整份正文的长文审阅，其他类型仍在迁移，当前实现见[能力图谱](../00f-capability-atlas.md)。

| 表面 / 模块 | 现役权威职责与视觉约定 |
| --- | --- |
| **工作台顶栏 (`WorkbenchTopBar`)** | 常规单行高度 `52px`。左侧上下文组：作品切换管理下拉菜单、当前拟写位置及原作者标题、会话切换与全文搜索弹层；右侧动作状态组：阅读模式入口（`⌘⇧R`）、全书导出入口（`⌘E`）、竖分割线、连接中提示（仅断连时显露）、模型服务状态胶囊（`⌘,`）、作品档案开关按钮（`⌘\\`）。目标标题按可用空间分配，不固定120px截断。窄窗按 [41 §6.4](41-workbench-layout.md#64-窄屏--低宽度布局) 分行，保留操作入口。 |
| **作品档案面板 (`ArchiveDrawer`)** | **默认折叠（`drawerOpen = false`）**，对齐 `40-ui-overview.md` §7.1「默认不压迫主对话流」原则。顶栏「档案」只作入口，按 [43](43-structure-panel.md#稍后决定与已定取舍) 在「稍后决定」内轻量计数。常规展开宽 `368px`，窄窗按41 §6.4 主动打开时完整覆盖顶栏以下的工作区。承载 `概览 / 目录 / 人物 / 设定与伏笔 / 创作决策` 五个标签页；目录优先可扫读，卷纲按需展开，原文完整保留。 |
| **主对话流 (`ConversationTimeline`)** | 居中操作轨道（`--measure-action: 840px`）内，角色标签和自然语言消息独立约束为阅读轨道（`--measure-chat: 740px`），候选卡与输入区共用操作边缘。按真实提交顺序展示：历史翻页加载入口、只读历史横幅、作者消息（右对齐暖底胶囊）、创作助手消息（左对齐，流式/静态 `MarkdownText` + 简短交付记录与查看入口）、单主 Agent 实时工作态（单行旋转指示 + 最新作者安全活动摘要 + 流式正文）、会话压缩整理细条（`TranscriptCompactionNotice`）。 |
| **底部操控坞 (`ComposerDock`)** | 居中操作轨道（`--measure-action: 840px`），以留白和圆角卡片轮廓与对话流自然分层，不加通栏横线。自上而下按需组合：状态提示 `Banner`、[同一问答区](41-workbench-layout.md#底部问答中的创作决策)内固定题目及操作、可滚动材料与一个明确用途的多行主输入。沿用现有按钮、提示和控制能力。主输入、待回答与采纳卡使用 12px 垂直、16px 水平内边距。当前非线性创作位置关系采用次级信息字号，快捷键保留元信息字号。短窗布局及长选项按41 §6.4，优先保留输入和操作。 |
| **阅读模式 (`ReadingMode`)** | 独立全屏成品阅读面：顶部 `52px` 工具栏（返回工作台、书名/字数统计、全书导出）+ 投影非 `FRESH` 时的顶部状态 `Banner` + 左侧 `272px` 卷章目录导航 + 右侧 `--measure-prose: 700px` 居中阅读画布。 |
| **共享全书导出体验 (`ExportBookDialog`)** | 工作台顶栏与阅读模式顶栏的「导出」动作必须共享同一套目录选择、进度展示与结果/错误反馈弹窗，消除同一功能在两处界面体验不一致的问题。 |

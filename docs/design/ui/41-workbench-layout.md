# 41 Workbench Layout

> 状态：草案
>
> 角色：定义当前 UI 主工作台（Workbench）的整体布局与区域职责。

---

## 1. 语义来源

本文布局原则及投影对象追溯至：

- `../07-workbench-ui-contract.md`：UI 只能投影 TurnResultViewModel、`ui_cards` 和 `available_actions`。
- `../domain/28-authoring-lifecycle.md`：创作生命周期的阶段感知。
- `../adr/ADR-0015-turn-result-view-model-v3.md`：顶层数据读取路径。
- `40-ui-overview.md`：对话优先、结构兜底、长跑透明、结构面板默认隐藏。

---

## 2. 不负责范围

- 本文不定义具体组件的具体像素或栅格（由 Pencil 原型负责）。
- 不定义卡片内部结构（见 `42-card-system.md`）。
- 不新增任何 Turn/Task/Artifact 状态。

---

## 3. 全局布局架构

主工作台呈现为一个“编辑驾驶舱 (Editorial Cockpit)”，顶层分为三个主要视觉与功能区域：

```text
+-----------------------------------------------------------+
| [顶部上下文栏] Work / Volume / Chapter | Mode | Risk / Budget |
+-----------------------------------------------------------+
|                                  |                        |
| [主对话流区域]                   | [作品档案/结构面板]    |
|                                  | (默认折叠)             |
|  - Assistant Message             |                        |
|  - 卡片流 (Clarification等)      |  - Structure Panel     |
|  - AgentRun 工作态 turn          |  - Work Archive        |
|                                  |                        |
|                                  |                        |
|                                  |                        |
| [输入区]                         |                        |
| (支持自然语言、意图指令)         |                        |
+-----------------------------------------------------------+
```

---

## 4. 区域职责说明

### 4.1 顶部上下文栏 (Top Context Bar)

目标：时刻告知作者当前的创作焦点及 Agent 运行的宏观状态。
数据来源：当前活跃的 `work` / `volume` / `chapter` 对象；全局 `budget` 摘要；全局最高 `severity` 的警告数量。

必须包含：
- **当前上下文位置**：当前作品名、卷名、章节名（若未定则显式标为“未定”）。
- **当前模式**：表明处于 Workbench 创作态（与 Reading Mode 区分，可作为切至阅读态的入口）。
- **系统/长跑摘要**：全局 Budget 消耗进度缩略图、重大风险（Risk / Quality Finding）的全局计数，或当前是否处于长跑被中断（Checkpoint）的状态。

### 4.2 主对话流区域 (Main Conversation Area)

目标：作者日常交互和推进创作的主舞台。这是核心工作区，必须占据最大面积且视觉最突出。
数据来源：`TurnResult` / `ui_cards` / `task refs` / `adoption state`。

必须遵守：
- **对话流为主**：用户输入和 `assistant_message` 按照时间线从上至下排列。
- **双向文本轨道**：普通作者文本右对齐并持续保留左侧留白，普通 assistant 文本左对齐并持续保留右侧留白；两者必须通过克制的背景、轮廓和角色标签形成可辨识差异。AgentRun 内作者可见的模型叙事段沿用 assistant 阅读宽度；结构状态、`ui_cards`、候选产物和固定控制坞仍可使用主操作轨道宽度。
- **两种内容宽度**：小说正文、普通对话、模型叙事，以及由 AI 回复直接展开的探索方向/讨论建议保持约 `680–760px` 的同一阅读宽度；同一 assistant 回合内即使文本较短，正文、过程叙事和探索方向也保持相同列宽与左右边缘。质量卡、需要横向比较的候选产物、任务控制等操作型组件允许使用 `820–880px`。两者共享居中轨道，但不得把自然语言或探索性 AI 输出简单拉满到操作宽度，也不得出现向右凸出的第三种宽度。
- **候选讨论渐进收束**：候选方向首次出现时完整展开。作者点击“继续讨论”且服务端接受该 `user_message.candidate_selection` 后，来源候选组折叠成“已沿「候选标题」继续讨论”的单行摘要，并保留“展开”入口；发送失败时保持展开。会话刷新后应从 transcript 中持久化的 `candidate_selection` 恢复默认折叠态，而不是依赖仅存于当前进程的临时布尔值。折叠只收束来源候选组，不隐藏后续 AI 新生成的候选，也不把 selection 视觉误写成 adoption。
- **单一主叙事**：同一 assistant 回合内，`assistant_message.text` 与 AgentRun `author_narrative` 若出现逐字相同的完整段落，只显示一次；`assistant_message` 保留为作者主回复，AgentRun 只补充不重复的过程叙事与结构状态。不得用模糊语义匹配改写、拼接或吞掉不同来源的正文。
- **普通回复降噪**：角色标签已经表达 AI 身份时，`casual_reply` 不再额外显示“AI 回应”frame badge。普通聊天的 bounded run 若已成功完成，且没有独立过程叙事、计划、待采纳产物、正文草稿或 author_action 来源，则回复本身已经构成完成反馈，不再追加“已完成 · 创作执行”终态摘要；失败/取消、长任务、作者动作、计划和产物状态不得因此隐藏。
- **内部目标与作者说明分责**：创作类型徽标只映射当前类型/决策的产品标签与状态；不得把内部执行目标复制到悬停提示、可访问名称/描述或额外正文。作者说明由有来源的原模型叙事承担，未加载原回合的待答卡继续展示完整结构化问题与真实状态，不附加内部目标摘要。退役无独立消费者的 `frame_summary.dialogue_goal` 展示副本；执行与审计所需的 domain/trace 目标保持，不能为展示生成第二份目标或改写模型原话。
- **真实会话区域**：现主对话滚动容器以名为“会话消息”的可访问 region 表达其真实阅读边界，文案复用工作台 copy；顶栏与输入区不归入此区域。保持原滚动、布局与消息生命周期，不新增 live/log、状态或专用验收属性。长回复的首尾须能通过此区域滚动到达，窗口内存在完整 AX 文本不等于内层裁切后已经可见。
- **卡片即内容**：涉及需要确认（Confirmation）、澄清（Clarification）、采纳（Adoption）的状态，必须以卡片形式嵌入对话流中展示，而不是隐藏在纯文本或侧边栏里。
- **干扰屏蔽**：Debug trace、Provider raw output、系统低级别日志**绝对禁止**作为主消息流的内容出现。

**U3 展示与输入职责（2026-12-02）**：沿 07 §2.5，一个 run 的工作过程、按来源归属的正式交付和作者可见回复共享现有对话时间线；同一 run 可有多个 TurnResult，禁止为每个结果重复渲染整个 run。运行控制与候选裁决分责，刷新/分页/会话切换不复制过程、不重放动作。输入区应让作者知道发起新目标、调整当前目标或回答问题的区别；档案中的生成式入口按实际意图预填/明确提交，不以隐式流程标志跳过当前输入语义。保留现有阅读宽度、固定控制坞与作品档案布局；必要的实际交互形状随对应纵切核对 Pencil 原型，不先整体改版。

### 4.3 作品档案与结构面板 (Archive & Structure Panel)

目标：作为“档案柜”，按需提供作品结构、角色、设定、伏笔、规则和阅读投影等对象视图，而不压迫主创作用户体验。
数据来源：Accepted / Authoritative objects, pending artifacts, quality/approval refs。

必须遵守：
- **默认折叠/隐藏**：在普通对话和创作流中，该面板不应抢占主对话区域。仅提供轻量的入口提示（如小红点、数量 badge 提示有待采纳产物或风险）。
- **收起轨道只表达档案**：轨道入口使用档案图标、短标签“档案”和待采纳数字 badge；会话历史属于顶栏作品上下文入口，不与作品对象混排。
- **按需展开**：当作者需要查看世界观、角色设定、伏笔、规则或阅读投影时，可以展开面板。
- **渐进披露**：遵循 `43-structure-panel.md` §4 原则，展开后也不应直接铺满所有字段。
- **不承载 AgentRun 主反馈**：AgentRun 运行中状态、provider execution stream、pause / steer / cancel 和工作轨迹必须留在主对话流对应的 assistant 工作态 turn 内；右侧面板不得变成 Agent 控制台，也不得替代作品档案区域。

---

## 5. 验收标准约束

1. 必须明确主入口是对话流。
2. 结构面板不得默认压过对话。
3. AgentRun、long-run、checkpoint、budget 必须有明确且稳定的位置：当前 turn 的工作态、顶部上下文栏和对应卡片；不得默认占用作品档案面板。
4. debug / trace 绝不进入主消息。
5. 原生可见性按真实会话 region 与窗口/滚动祖先的交集判断；首尾证据须分别到达可见边界，不以顶层窗口框、AX全文或两张相同裁切截图代签。当前类型徽标独立于模型正文，外部消费者按真实结构定位，不保留退役的内部目标描述，也不得按徽标词汇全局过滤正文。

---

## 6. 原型布局要求

### 6.1 桌面默认布局

`41§3-main-workbench` screen 必须采用三段式：

```text
顶部上下文栏：work / volume / chapter / mode + budget / risk / checkpoint 摘要
主区域左侧：对话流 + 卡片流 + 输入区
右侧收纳：作品档案 / 结构入口，默认折叠，不显示 AgentRun 控制台
```

顶部上下文栏字段优先级：

1. 当前作品 / 卷 / 章。
2. 当前模式：创作态 / 阅读态入口。
3. 活跃任务状态：优先聚合真实 `AgentRun`（运行中 / 暂停中 / 已暂停 / 等待确认 / 终止中），其次才显示 long-run/checkpoint 摘要；存在活跃或暂停 run 时不得显示“无任务”，详情回到主对话 turn 与固定控制坞。
4. budget 摘要：预计 / 已消耗 / 风险阈值。
5. risk 摘要：最高 severity 与待处理数量。

### 6.2 主对话流与卡片混排

主区域按时间线展示：

```text
用户输入
assistant_message
ui_cards[]（按 TurnResult 顺序嵌入）
assistant 工作态 turn（active AgentRun，含折叠工作详情）
下一轮输入区
```

规则：

1. `assistant_message` 不得替代需要操作的 card。
2. `adoption_card`、`confirmation_card`、`checkpoint_card` 必须占据可见宽度，不藏到右侧面板。
3. 多张 card 同轮出现时，按 decision urgency 排序：checkpoint / confirmation / adoption / warning / result / progress。
4. AgentRun 内部状态绑定到同一个 assistant 工作态 turn：运行中显示短状态动词和可展开详情，完成后原地更新为最终回复或结果卡，不追加多条 assistant 消息。

### 6.3 输入区状态

输入区通过留白和输入框自身轮廓与对话流分层，不增加横贯主工作区的顶部装饰分隔线。

**U3-B2 主输入可审阅性**：新目标、当前任务调整与当前问题回答共用一个多行文本区；默认三行、自动换行，可纵向调整到有限视口高度，超出部分滚动阅读。Enter 发送（仍须现有可提交资格），Shift+Enter 换行，输入法正在组词时 Enter 不发送。三种语义使用各自明确的无障碍名称，目标绑定与原始草稿仍沿 07 §2.5。不得为快捷目标另建只读预览或专用输入控件。

| 输入区状态 | UI 行为 | 来源 |
| --- | --- | --- |
| 普通输入 | 允许自然语言输入 | 无 active blocking behavior |
| 等待补充 | 输入区提示“补充缺失信息” | `behavior_state.active.type=clarification` |
| 等待确认 | 输入区弱化，主操作在 confirmation card | `next_action=CONFIRM_BEFORE_EXECUTE` |
| AgentRun 运行中 | 输入仍可用，提示“调整当前请求”并提交 steering 到当前 `run_id` | `agent_run_state.status=running` |
| 长跑运行中 | 输入仍可用，但提示“新输入可能影响续跑” | task `RUNNING` |
| checkpoint | 输入区提示先处理 checkpoint | task `CHECKPOINT` |

### 6.4 窄屏 / 低宽度布局

当宽度不足以显示右侧收纳面板时：

1. 结构面板改为底部抽屉或全屏覆盖层。
2. 顶部上下文栏保留当前 work / chapter / risk 三项，其他进入“运行详情”。
3. 对话流仍是默认首屏，不被结构面板覆盖。

### 6.5 对应原型 screen

| Screen frame | 必须体现 |
| --- | --- |
| `41§3-main-workbench` | 桌面默认三段式布局、对话主入口、右侧收纳默认折叠 |
| `41§6-narrow-workbench` | 窄屏时结构面板转底部 / 全屏覆盖，主对话仍优先 |

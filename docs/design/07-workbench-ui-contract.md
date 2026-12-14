# Workbench UI 消费契约草案

> 状态：草案（2026-05-02）
>
> 角色：定义当前 Workbench UI 如何消费 TurnResult、BehaviorState、available actions、ui_cards、trace summary、projection hints，以及 UI 事件如何回到 AuthorInput / ActionInput。本文是 ADR 前的 UI contract 草案，不是视觉稿、组件实现或前端技术方案。
>
> 相关文档：
>
> - `00-vision-and-engineering-roadmap.md` — 当前愿景与工程推进方式
> - `00a-reading-map.md` — 当前阅读路径
> - `00b-end-to-end-dialogue-flow.md` — 一次 turn 的动态主链
> - `00c-state-and-contract-atlas.md` — 状态、contract、ADR 候选和 slice 入口索引
> - `00d-runtime-architecture.md` — 当前运行时架构视图
> - `01-user-llm-workbench-interaction-model.md` — 用户、LLM、工作台交互模型
> - `02-dialogue-frame-and-micro-plan.md` — DialogueFrame / MicroPlan 协议草案
> - `03-capability-toolbox-contract.md` — Capability Toolbox 协议草案
> - `04-execution-orchestrator.md` — Execution Orchestrator 协议草案
> - `05-turn-behavior-and-state-model.md` — Turn Behavior 与状态模型草案
> - `06-memory-context-and-trace.md` — Memory、Context、Trace 与 Replay 草案
>
> 本文不做：
>
> - 不定义最终视觉设计、布局、组件样式或交互动效
> - 不定义前端技术栈、路由、状态库或具体组件文件
> - 不定义后端 API payload 最终 schema
> - 不允许 UI 直接调用工具、Repo、Agent 或 Orchestrator 内部函数
> - 不允许 UI 反向定义 intent、slot、behavior、policy 或 trace 语义

---

## 1. 定位

Workbench UI 是当前作者前台体验层。

它的职责是：

```text
呈现 LLM 创作伙伴的回应；
呈现候选、确认、澄清、修正、恢复等可操作状态；
收集作者输入、选择、确认、取消或重试；
把这些动作作为新的 AuthorInput / ActionInput 提交；
消费 trace 摘要和 projection hints；
不直接改变系统事实。
```

Workbench UI 不是：

- intent router。
- slot form renderer。
- tool launcher。
- behavior state writer。
- trace viewer 的原始日志面板。
- production state writer。
- Orchestrator 的第二实现。

Workbench UI 是：

- TurnResult 的主消费者。
- 作者动作的收集者。
- available actions 的呈现者。
- trace summary 的解释入口。
- projection hints 的刷新消费者。

一句话：

```text
UI 只表达系统已经裁决出的下一步，不替系统裁决下一步。
```

---

## 2. 核心原则

### 2.1 作者面对 LLM 创作伙伴

当前 UI 的第一屏心智应该是：

```text
我正在和一个能理解上下文、提出候选、解释选择、守住边界的创作伙伴协作。
```

而不是：

```text
我正在填写工作台暴露出来的 slot 表格。
```

因此 UI 默认呈现自然对话、候选方向、可解释动作和轻量确认，而不是把内部 schema 直接映射成表单。

### 2.2 UI 消费 contract，不发明 contract

UI 可以根据 TurnResult 渲染：

- `assistant_message`
- `ui_cards`
- `primary_next_action`
- `available_actions`
- `active_behavior_ref`
- `behavior_summary`
- `trace_summary`
- `projection_hints`

UI 不可以自行推导：

- intent
- frame_type
- required slot
- confirmation policy
- authority / budget / policy 结论
- behavior open / close
- production write
- adopted state

**B93 非线性创作共同感知（2026-11-30 作者同意的产品目标，尚未实现）**：按 [VS-00C §3.0.1.1](contracts/VS-00C-creative-context-assembly-contract-pack.md#3011-非线性创作与共同位置感知2026-11-30-作者确认目标b93-待实施)，作者应在实际正文生成前感知当前目标及其与实际创作进度的关系。优先复用现创作计划/运行过程和结构面板；在跳写、补写、重写涉及前序未实现或已有后文时，清楚展示相关事实、影响和可查看的真实章节，不展示内部 ref、不可把候选算已写。未知/部分材料如实标明，不由 UI 对分页目录猜出是否跳章，不用模型自由文案代替权威位置事实。与模型同源且随目标/结构版本变化刷新，不要求同一 payload 或将全部材料铺在界面。仅因跳写不新增弹窗、确认动作或停等；真正需要作者裁决时复用现提问、确认、调整和取消入口。具体投影位置/字段及真实 Tauri 验收在 [B93](../../tasks/slices/B93-nonlinear-authoring-coordinate.md) CP0 核定。
**创作坐标消费补充（2026-12-04，前向设计评审）**：沿 [08 §7.2](08-novel-element-model.md#72-创作坐标体系) 与 [VS-00C §3.0.1.2](contracts/VS-00C-creative-context-assembly-contract-pack.md#3012-目标绑定与坐标消费)，区分活动目标（当前实际操作及目标版本）、作者浏览/选择位置、上次执行位置、建议下一位置。不是四个必建控件或四套持久状态：只展示实际有用且可证明的语义。作者浏览或准备输入不授予写权限，显式提交及调整沿 §2.5 的现役作者入口。活动目标未绑定时显示未定或自然讨论，不将最新 TurnResult、TOC 末卷或建议位置伪装为当前活动目标；已完成的历史结果仍可在原对话中查看。多对象求证时可标出读取对象及实际写入目标，不把阅读切换变成目标修改。位置事实应在适用的正文生成前随现计划/活动面可见，事后候选标签不代替；目标、结构、材料版本合法变化时刷新/重核，恢复区分当前与历史，不增加强制确认、隐藏验收逻辑或新页面。B93 CP0/CP3 再核当前真实入口、版本/来源及最小投影，旧展示和验收资产随纵切迁移；不预设新前端状态模型或 API。

### 2.3 UI event 不是状态变化

UI 点击、选择或输入只是作者动作。

```text
UI event
→ AuthorInput / ActionInput
→ Dialogue Planner / Execution Orchestrator
→ TurnResult
→ UI 更新
```

UI event 本身不能直接：

- 关闭 confirmation。
- 写入 project canon。
- 采纳 candidate。
- 取消 tool task。
- 重试高风险动作。
- 修改 BehaviorState。

### 2.4 TurnResult 是唯一主出口

Workbench UI 主渲染只依赖 TurnResult。

Trace、ToolResult、BehaviorState、MemoryItem 可以被 TurnResult 引用，但 UI 不直接把它们当主数据源。

---

### 2.5 统一主 Agent 产品交互（2026-12-02，作者确认 U3）

**对话中已决定的事（2026-12-13）。** 按 [06 §4.5.5](06-memory-context-and-trace.md#455-对话中的作者决定)，在原对话中轻量展示应用实际记住的取舍和适用范围。一次说定多件事，可合并展示、分别查看原话、调整或撤销。作者重开作品后也能从相关档案查看和处理。只有实际提交成功才能显示“已记住”，未成功的部分不能由助手口头承诺代替。保留未发输入，不要求作者清空待办才能继续写。

以 [愿景 §2.1–2.4](00-vision-and-engineering-roadmap.md) 和 [VS-00M §2.1](contracts/VS-00M-model-interaction-request-response-contract-pack.md) 为共同上位依据。前后端共同服务作者的创作目标；旧 UI、旧 profile、旧测试以及当前后端实现均不是新设计的约束。保留真实作者能力，而非保留历史交互形式。产品形态仍为对话创作空间、按需作品档案、独立阅读空间，不新增模式或页面体系。

| 作者可观察行为 | 唯一业务语义与现有承载 | 不得发生 |
|---|---|---|
| 提出新目标 | 自由表达或明确的意图快捷入口，经现 `user_message` 进入统一主 Agent；作者能知道这是新请求 | 预设按钮强制生成计划、选择角色、自动套用创作阶段；将应用拼接文案冒充作者手写原话 |
| 调整当前目标 | 复用 `agent_command/steer`、实际 run 与 expected_goal_version；可见目标和权限 | 误发新 run、错绑其它任务、把旧授权扩大到新目标 |
| 回答当前问题 | 复用 B26/B31 的 `AuthorActionInput(author_choice)`、真实 question_ref / goal version / target ref | 把回答当新讨论或以历史问题替代当前问题 |
| 确定性业务动作 | 采纳、放弃、确认、编辑后采纳及合法作品/会话管理使用实际动作与事务 owner；动作提交/回执与业务状态分离 | 绕过执行门、由客户端伪造可执行权、把方向选择当采纳 |
| 选择、查看或引用对象 | 复用真实作品/对象 ref、当前版本及可见输入来源。浏览、作为讨论材料、明确要求修改是不同语义 | 点击目录即写入授权；唯一或最近对象即默认目标；UI 自动拼装全量材料 |

快捷入口只表达可见意图。能确定作者明确请求且目的/范围可见的高频操作，可以直接提交；含隐式创作意图、未确认目标或可能与当前任务冲突的入口，先在现有输入区准备可审阅、可编辑的请求，明确发往新任务/当前任务或当前问题，不覆盖未发送的作者输入。无需将所有确定性动作强行改成聊天。复用已有输入路由、动作绑定、状态投影；未实现通用对象引用能力前不得发明替代 ref/拼接伪权威材料，具体必要字段需先查重、绑定实际消费者后冻结。U3-B/C 退役旧 `generate_micro_plan`：现行消息协议不提供强制规划开关，执行和规划由统一 Agent 在真实作者目标及权限内决定。原接收记录只保留历史证据，不用退役元数据判定当前消息身份；不改写历史作者原文。

**创作决策生命周期与采纳意图（2026-12-11 作者确认方向）**：遵循 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#创作决策生命周期与采纳意图分流2026-12-11-作者确认方向)。候选当前待处理投影与历史候选发现共用现工作台/档案事实，不新增页面或平行候选 store。实际点击采纳可直接提交合法明确操作，也可因需要语义判断/重新形成方案带同一真实候选及实际作者意图进入主 Agent 对话；只有真实裁决回执可显示已采纳。不得拼接假作者原话、丢失候选身份、把已有输入覆盖、隐式抢占运行或重复启动任务。按真实 revision_of 聚合版本，分支保持可选择；暂缓、待重新讨论及历史仅为待核的产品关注投影，不能冒充状态转换已实现、屏蔽真实创作权或将未采纳信息当 canon。显示原操作已无资格时提供合理后继入口而非误导性成功按钮；恢复历史创意重新核当前授权。具体字段/状态和布局以 P1 实施及 UI42 核定为准，优先复用现共享卡片、作者动作、真实回复/运行状态及档案入口。

**U3-B2 精确章目标入口**：档案的生成正文草稿操作只在当前主输入区准备可编辑目标，显示所选真实章的序号与标题；准备不提交、不启动 run、不授予写入权。作者发送时才以同一 `user_message` 原话和现有 `draft_chapter_ref` 表达这次章草稿的明确目标，不能用 `generate_micro_plan` 代替授权。非空草稿（包括已有目标绑定）不被其他快捷入口覆盖；切换作品/会话时，未发送文字与绑定共同保留在原作用域，禁止串台。解除章目标时应明确可见并保留文字，文字本身不授予共享设计态写入权。输入成功提交消费同一草稿与绑定，失败恢复不得覆盖作者后来编辑的文字。沿 VS-00E §16.8 保留当前章节校验、初始 goal 授权和后续 steer 失效、作者版使命优先以及实际结果事务；章节能力迁移不得用空掉使命义务或另建权限系统来实现统一主 Agent。

**U3-B3 审读裁决后的修订请求。** 普通「修订设定」「修订正文」先提交 `adjudicate_finding`。只有真实裁决回执可用于准备草稿。当前输入框为空时准备可编辑的新讨论，已有草稿时保留其原文、目标和输入方式。原会话可从档案的「修订回执」重新准备，即使报告已经结案。作者可以解除修订来源并保留文字。显式发送时，`user_message` 保留确认后的作者原文，`finding_receipt_ref` 记录所选裁决。服务端按当前作品和会话核实该来源，关联报告、条目和处置。模型从应用提供的目标来源了解审读背景，实际写入仍按原有执行、候选与采纳契约处理。

**U3-B4 下一卷目标。** 档案的「规划下一卷」复用当前输入区：只准备作者可编辑的新目标，并展示服务端当前目录给出的下一卷/起始章范围。作者确认发送前不启动 run，已有草稿及其绑定不能被覆盖。实际 `user_message` 连同作者原话提交 `volume_scope`，沿同一消息身份、Outbox、当前作品和会话核验、持久 AgentRun 权限事实处理；目录范围过期拒收，不静默重新授权。作者可解除卷目标并保留原文。旧独立 `plan_next_volume` 发送入口退役；采纳仍走原大纲交付链。

**U3-C 可恢复运行选择。** `bounded` / `durable` 是同一 Agent 的执行恢复策略，不是创作意图、任务分类或额外授权。普通新消息默认 bounded；当前新目标输入区可由作者显式选择或取消「可恢复运行」，与当前作品、会话和草稿绑定，发送前不启动 run，不因正文词语触发或推断选择。实际新 `user_message.run_mode` 与原话、消息身份一起进入 Outbox、接收记录及 AgentRun；durable 必须显式绑定真实作品和会话，非法值拒绝，同身份重传不能变更运行策略。调整目标、回答已有问题及确定性作者动作不重新选择运行模式。两种模式共用真实计划、权限和预算；durable 可从检查点恢复但不擅自续跑、不扩张写权限。沿 UA-01 现有 LongRunTask 恢复语义，不造第二执行链。原型沿用主输入区，Pencil `41§3-main-workbench`（ZOwOi）与 `41§6.3-next-volume-prepared`（HagPb）展示默认及明确选中态，见 UI41 §6.3/§6.5。

**U3-E 执行选择的一致接收。** 同一新目标输入区的「本次只做一步」与可恢复运行选择共同属于当前草稿，不是全局开关；仅发送消费，失败恢复保留原选择而不覆盖后续编辑，切换作品/会话不继承。解除独立修订来源不应删除执行选择。`author_limits` 仅收窄入场额度，非法值拒绝而非退回默认额度；与原话、模式和绑定随同一作者接收记录持久化，同身份重传不得替换或省略实际限制。复用 AgentRunBudget、AgentRun 的 author_max_steps 与现有 Outbox/接收机制，不新增权限来源。已有任务继续执行使用原预算授权动作。

**U3-E 前向裁决（2026-12-09，作者确认）**：以 [VS-00L §20.8.8](contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#2088-目标驱动执行真实终态与资源边界2026-12-09作者确认b91-待实施) 为准。退出普通创作固定步数、剩余步数及旧预算扩容的产品义务，不新增最大步数设置、额度审批或“继续”按钮来绕过人工上限。作者明确限定本次工作范围的语义仍有效，具体承载按现役输入/真实来源核定；历史 U3-E 的作者身份、发送/重传、作用域及真实授权不变量保持，不恢复旧 AgentRunBudget 或退役输入选择。运行控制与结果显示同源：正在执行、需要决定、实际结束、未完成/受限、失败、取消及已交付成果必须按真实事实表达；不能以模型停止或应用提示代签全部目标完成。展示具体文案/结构先复用现役工作台及已有结果合同，不新建模式或额外预算 UI。实施归 B91。

| 作者看到的事实 | 权威来源 |
|---|---|
| 当前任务目标、是否能干预、预算/终态 | AgentRunState 及真实授权、live/runtime、goal version；历史快照不授予控制权 |
| 已发生的活动、模型作者可见叙事、步骤/调用事实 | AgentEvent、实际来源和顺序；不暴露私有推理或把固定阶段数当完成进度 |
| 正式交付、候选内容、可选动作 | 每个真实 TurnResult/持久化交付、当前 adoption/available actions |
| 作品权威内容、阅读与当前待采纳事实 | 既有服务端作品数据、adoption 与阅读投影；候选不等于 canon |
| 历史及恢复 | 当前 session snapshot/transcript 和既有 run/trace 读取；不是新调用或第二套运行状态 |

一个 run 的活动在会话中有唯一展示归属，按来源和发生顺序呈现活动、每次正式交付和最终回复；多次候选不复制整段活动，不合并或吞掉不同来源正文，也不强制覆盖原候选。作者再次发言与合法继续/调整应保持真实时间线；固定控制坞仅提供当前控制，不成为第二份叙事。UI 不以出现候选、计划游标完成或质量卡出现来推断任务结束。

验收以作者真实意图、可见对象/动作范围、可观察因果链和业务效果为判据，不以旧按钮存在、内部流程标志、旧 profile/阶段经过为目标。真实桌面窗口及实际后端为正式 UI 验收。详见 [41](ui/41-workbench-layout.md)、[43](ui/43-structure-panel.md)、[45](ui/45-guided-conversation-flows.md)、[46](ui/46-state-and-feedback.md)；实施 checkpoint 与取证归 [B87/R08](../../tasks/slices/B87-model-interaction-request-projection/R08.md)。本节是作者确认的产品设计裁决，不表示相应能力已完成。

---

#### 统一创作决策问答

**2026-12-14 作者确认的目标，无稿问题与单份正文的改稿审阅已首批接入。** [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 定义何时需要作者决定。复用工作台底部问答区，一次呈现一个独立选择。问题、方向和稿件共用“这次要决定什么、看哪些材料、有哪些选择、也可自己说”的交互。保留 §4.1 各动作身份与授权。无需为已交付稿件再发一条模型提问。没有独立决定的说明、引用和历史记录不占问答位。

- **当下能做决定。** 业务结果随真实提交可用，原对话只留简短记录及原件入口。作者无需滚回旧消息或打开档案找按钮。正在审阅时，后续独立结果不抢焦点、不顶掉输入或叠出另一套按钮。当前目标下有多个独立决定时，优先呈现下一步赖以继续的那一个，其余保留来源，逐一呈现。允许查原件，不能默认推迟、默认同意或重复计数。
- **先交付，再等待。** 必须回答的问题或已交付待审的方案会暂停依赖它的推进。允许同组比较材料完成、核查及不受影响的工作。普通咨询不强迫二选一。作者已指定“先不定”，可看本次完整交付，不再强制问一次。必须重提时以[为什么现在需要决定](contracts/VS-04-adoption-boundary-contract-pack.md#稍后决定何时必须重提)为题，单独解决最小分歧，再回原目标。
- **作者可始终看清这一句发给谁。** 当前问题、原稿身份和版本、选中范围及本次用途随真实输入提交。只读对照不改底稿。“不是这版”而对象不清时先澄清。若临时有个子问题，保留主稿、阅读位置和草稿，在同一问答位回答后返回。保留明确的另开讨论与停止入口，不以页面焦点和输入框是否为空代替授权。

| 作者在当前问答中的行为 | 必须保留的业务语义 |
|---|---|
| 点击问题选项或自由回答 | 真实开放问题沿 `author_choice` 核问题、运行、目标版本和提交身份。选方向不授正式写入。只有实际需要答复的工作才等待 |
| “先查《归》里到底是什么东西烙了字” | 沿当前稿件发起只读求证，答复进原对话，保持原题。不能误作已答、另起写作目标或用 `steer` 关闭问题 |
| “基于第二稿只改看布那段” | 绑定具体第二稿、版本、选段和作者原话，核实材料后在同题交付修订。保留旧版、未发手改和独立分支。修改请求不采纳任何一稿 |
| 改口后选第一稿「以这稿继续改」 | 允许直接指定仍可修订的底稿，按[正文版本的同组操作](contracts/VS-04-adoption-boundary-contract-pack.md#正文版本的同组操作)区分续改和原样采用。采用旧稿需重议时，仍能看清改的是哪一稿并直接提交修改意见。仅切换对照不换底稿，选择底稿也不改变作品取舍 |
| “两稿先搁下”或恢复 | 对象、范围明确且允许时，由应用核定并提交关注选择，给出可回查结果。仅回复“好的”不产生状态变化。恢复须重新取实际动作 |
| “就用第四稿”或直接采用 | 对话意图先定位并展示将写入哪版、何处、影响什么。沿服务端给出的实际采纳动作确认。已明确展示效果且作者直接点选合法操作时一次完成，不再重复确认。手改须保留作者实际提交字节，已有高风险确认规则不变 |
| 继续依赖必须决定之事、换目标或停止 | 依赖未解除时不继续原分支。可追问、回答、明确改做别的事或停止。不得以用户换页、停止生成、重连或沉默冒充答案 |

**首批实际契约（`9dd31107`）。** 仍走作者问答与取舍的现有动作。普通问题可以选“稍后决定”。应用核实际问题、选项、动作和提交，再把有据的未决事项留给本书。选择普通问题中的方向并不直接采纳任何稿件。模型还可从本轮作者输入选取明确的暂缓原话。未决与已定复用同一修订链，沿 [VS-00C](contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响) 分开取材。

重提使用实际读过的 `later_ref`。重提具体取舍时，`later_statement` 展示该版本的原话。模型分别给出每题的影响和文学选项。回答的用途取自当前问答的实际授权。只读试读时点选或自由回答均只用于本次，原问题保留。明确选择依原事项和授权办理。自由答复保留原题和完整原话，答齐后由主模型结合整组理解，按需调用取舍工具。应用依据实际回执显示生效结果，不能仅凭答题位置把整段话记为当前取舍。见 [VS-00C](contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)。不能靠选项措辞改变用途或处理别的取舍。应用绑定相应版本，在原问答区聚焦一个必答问题，隐藏普通补充框，保留停止和新讨论。此时的 `author_choice` 可选真实选项、自由回答或先查证。查证只开放读取，回复后回原问题，不替换原目标。整组答齐后核旧版本、提交实际答复。题目和原事项各自保留身份。后继请求恢复原目标和原交付范围。重传沿原提交身份核对。仍按当前权限保护正式正文。目录中的“现在决定”可直接填写取舍，与恢复模型运行分开。旧稿入口仍可回查。

**正文审阅（2026-12-14）。** [同组操作](contracts/VS-04-adoption-boundary-contract-pack.md#正文版本的同组操作)沿已有 `user_message`、`author_action`、`author_choice`。上方原消息保留交付记录，底部可直接对照、查证、改写、手改、暂缓或采用。重提时先呈现模型的问题和分歧，可展开原稿。应用用同一批真实原件生成「只在对话里试读」「另交新稿」两种用途各自的动作，默认试读。以所点动作绑定稿件及用途，模型的选项文本不能改变版本按钮或开启交稿。自由回答也受所选用途约束。提问同次的解释保留可展开原文，避免将尚待选择的试想铺成交付结果。手改恢复见 [46](ui/46-state-and-feedback.md#决策的等待与恢复)。

**提问与回答的来源（2026-12-14）。** 主模型给出一个问题及其可直接使用的答复文字。应用用题号和题内位置生成普通选项身份，按钮中的回答与送回模型的作者答复同源，模型写的影响说明独立显示。更新选项时沿用真实问题来源和未发草稿，旧按钮失效。重提选稿使用真实稿件身份。普通问题若标明仅限本次讨论，沿 `answer_scope=current_goal` 表达和执行。可完成本组问答，未授权生成候选或登记。只讨论的普通题答完后，继续回应的权限不自动包含发起另一组问题。事先指出原要求里仍需后续处理的范围，才可依答复继续提问。问答结束后的原文登记要求见 [UA-01](contracts/UA-01-unified-agent-run-loop-contract-pack.md)。

**多题与接回（2026-12-14 作者确认）。** 普通问题和关联「稍后决定」的问题都允许同组多题。主模型判断数量、顺序和依赖。作者每次只看一题，答后进入下一题。应用只保存本组进度，答齐后再整组提交。中途不发答案给模型，不逐题写入取舍。只有依赖本组实际答复才能拟出的新题才留到整组提交后另问。拒绝越题、旧目标和失效操作。没有选题菜单、循环换题或固定总题数。

工作台按实时运行的 `saved_answer_count` 与 `waiting_question_refs` 显示本组进度。多题时首题提示「答齐后一起提交」，手写答复用「下一题」，最后一题提示「前面的答案已保存，回答本题将提交整组」，手写答复用「提交整组」。点选沿用同一进度和末题规则，无须再确认一次。收到 `action_status=saved` 只表示该题进度已保存。允许长期登记时提示“明确的决定可记入「已定取舍」”，实际生效看逐项回执。

「跳过本题」是当前目标内的顺序操作。沿实时运行的 `available_actions` 和 `agent_command` 核定当前题、运行和目标版本。普通问题和旧分歧均沿用本组已准备好的顺序与依赖。应用推进到下一道可独立回答的题，不向模型临时要题，不新增作者发言或稍后决定。保留原草稿，跳过不等于回答。先处理其他问题，仍影响目标的再回来，没有独立下一题时保留先查证、改做别的或停止的入口。只有明确「稍后决定」才把新问题留到后续创作。

普通补充改为显式「改做别的」，返回不清除答复，发出新要求才切换目标。「停止」与「开始新讨论」仍可用。

活跃会话快照 `question_wait` 只投影最近一轮的真实等待，包含原运行、首个未答来源、题目、待答数及依据是否变化。实时所有者仍在时按其题目、版本和动作回答。冷启动后没有所有者，显示「继续回答」。依据变动时撤下过时选项，提供「重新核对」。两者使用现有 `agent_command` 的 `resume_questions`，不代发用户消息。接回后按新问题的 `available_actions` 发答，`origin_ref` 只关联原草稿。历史会话和搜索页不能接管。恢复与提交的先后见 [46](ui/46-state-and-feedback.md#决策的等待与恢复)。

**复用边界。** §2.6 中 B91 已实现的按批及时交付、问题与等待分责、按身份恢复和真实提交回执仍有效。原卡片常驻操作、多问题并排输入和一般补充直接替代原目标，不能承担上述问答。当前运行的 `ask_author` / `wait_for_author` 只管本轮提问与等待。跨日恢复按作品事实重新核定，不能伪造活跃问题或延长模型占用。不得拼装假消息、让模型自造按钮、改用统一“同意”动作代替授权，或让前端另存裁决副本。接回只恢复现有问答的处理资格，沿 §4.1 原问题的授权。

布局见 [41](ui/41-workbench-layout.md#底部问答中的创作决策)，关注列表见 [43](ui/43-structure-panel.md#稍后决定与已定取舍)，恢复见 [46](ui/46-state-and-feedback.md#决策的等待与恢复)。

### 2.6 业务事实的交付与消费（2026-12-07，作者同意方案 C）

以 [ADR-0037](adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 收敛后的唯一主 Agent 为运行基线。会话恢复只是暴露交接空档的反例，不是新建恢复子系统的理由。现阶段为个人桌面应用、无历史产品兼容承诺；不引入全局事件总线、事件溯源、第二套执行状态、额外数据库或全量实时事件持久化。

| 事实 | 权威生产者 / 现有承载 | 前端消费职责 |
|---|---|---|
| 作品及已采纳内容、阅读、档案 | 现 WorkService / AdoptionService / Repository 与 ReadingProjectionService | 作品身份键下的 TanStack Query 服务端事实；作者采纳后按真实提交刷新相应视图 |
| [人物查阅和选段](adr/ADR-0040-character-passages-and-drafts.md) | 当前正式阅读投影、已提交且出处仍有效的整理、人物档案和原稿操作 | 按作品、字样、当前来源和真实身份分别查找。打开和查询不启动模型，准备整理保留作者输入。只在已提交后显示实际选段，未定稿不提升为正式档案 |
| 作者原话、正式讨论回复、交付候选及当前采纳裁决 | 已提交 Interaction / canonical 会话记录，WorkSessionService 当前 snapshot/transcript 与作品待采纳投影 | work_id + session_id 作用域下权威快照及分页；以真实 interaction/submission/artifact 身份读取，不从收到事件次数或文本相等推断事实 |
| [对话中生效的作者决定](06-memory-context-and-trace.md#456-作者决定怎样进入现有创作链) | 会话展示当时的原话和结果，作品提供该项当前效力。两者引用同一决定 | 原对话、相关档案共用逐项查看与操作。调整或撤销后刷新两处，重开先取当前结果。未建小传时仍能从本书档案查看。不得把作品取舍算入待采纳数，不能凭消息送达、通知或文字相同认定成功 |
| 当前目标、等待/运行/停止能力、进行中的回复 | 唯一 AuthoringAgent owner 及真实 AgentRunState/AgentEvent，run_id + owner 分配的 sequence | 当前作用域的实时投影；owner 存活及最新状态决定控制权，已提交结果替代临时生成内容；不把历史 running 当 live |
| 尚未送达的作者输入、界面选择 | 现桌面输入及 Outbox 的实际提交身份；本地草稿与导航选择 | 本地状态，不冒充已提交记录，不复制第二份服务端事实 |
| 连接、设置、抽屉及当前浏览位置 | 当前 Channel 连接及本地 UI | Zustand 或组件局部 UI 状态；连接成功不等于业务状态就绪 |

**交付边界与顺序。** 工作台按当前作品/会话选择建立对应订阅，注册消费者先于连接，成功加入后读取持久事实和实际 owner 状态；首次打开、切换、重新加入走同一入口。持久变化通知只在真实提交后有效，通知触发该事实的权威读取或失效刷新，不把事件负载追加成第二份历史/待采纳账。读期间的通知必须触发一次在该通知之后开始的有效读取；可用现 Query 取消/重新读取机制完成，不依赖时间窗口、固定 sleep 或轮询。读取失败、连接中断和当前无活跃创作是不同事实；未完成初始同步时不得将新指令错误当作另一轮创作。分页仍按真实服务端记录坐标，旧页/新页不能形成并行可变事实副本；历史搜索定位不改变当前创作所有权。

**现役交付接口（S1）**：`GET /works/:work_id/sessions/resume` 只定位 active_session，不提前供应历史；选定会话后在订阅生效的边界经 `show` 读取首屏/搜索定位及采纳事实，历史翻页按 `before_id`。同一会话页与采纳事实由现 WorkSessionRepo 的单次读事务取得。Channel `session_facts_changed` 仅通知已提交的作者输入/正式结果/采纳裁决（作品 scope 与适用 session_id）；持久事实的消费者只做 scoped Query 失效读取，退役旧 `turn_result`/`action_result` 前端独立历史写入。内部 TurnResult 与真实动作回执仍属于后端业务合同；未提交失败只以实际系统提示表达。

**实时状态（S2）。** 一个作品内会话至多有一个活跃创作所有者，复用唯一 Registry 注册键 `{work_id, session_id}`，注册值为真实 run_id；不先扫描再判断、不并行维护第二个索引或锁。正常退出释放所有权，命令以 scope + run_id 精确绑定，回答还绑定当前问题 ref、来源及目标版本；已结束或过期的问题不能隐式启动新创作。Channel 加入后的 scope 固定，不由后续消息改写。首次订阅、会话切换、重新加入采用同一条实时交付链：先注册现有作品通知，再由当前 owner 一次返回状态和有序活动（同一 mailbox 边界）。Channel 记录该 owner 的交付水位并监视其生命周期，直接接续同源状态/事件，已被快照包含的变化不再交付；只有实际 Registry owner 能接管，迟到的旧运行不能接管。owner 正常终态后可保留本次已发生的活动供作者查看，不再显示生成中的片段；异常失去 owner 不虚构完成结果或自动重派，明确说明需查看最新讨论。没有 owner 与未取得状态是不同事实。前端只消费同一 `agent_runtime` 通知链（snapshot/state/event），不再独立拉取事件或按到达时间拼凑多个状态源。正式记录仍遵循 S1 的提交后权威读取；事件不承担持久事实账。保持现有本地创作工作台技术栈，不增加通用订阅框架、数据库或持久化实时事件。
**采纳与归属（S3）。** 作品选择只保存作品身份，作品列表及名称、版本以同一现役 Query 消费；档案与阅读共享目录读取，章节正文按真实章节身份读取，其他档案事实按同一作品前缀失效。章节跳转使用作者选择的实际章身份，不复制书名或章名到导航状态。讨论卡片和作品待采纳列表以现 Interaction 中同一 artifact_id 的当前裁决及实际 available_actions 为准，历史重复交付不产生多次裁决权；服务端投影指向实际来源记录、作品内来源会话和动作，不从 pending 推导可操作权限。采纳动作须以该作品的实际候选、来源与动作身份裁决；作品收件箱允许查看其他会话的候选，不因此切换创作会话。作品内容写入与该候选裁决同一现有 SQLite 事务，先提交后通知；重复裁决读取真实已裁决结果，不再次写作品；仅可编辑真实消费的文本字段，不用 JSON 或无效文本编辑冒充结构化修改。采用现作品/候选/Interaction 和事务 owner，不增加采纳账本、独立回执表或状态中心。真实提交触发对应作品及会话 Query 失效读取，不从回执另建副本；正在读取/未知/失败与真实空态有别。旧 scope 的异步结果不得改变当前选择、操作反馈或授予写入权限。保留作者草稿与已提交历史，不重写旧记录。界面文案沿 [47 §7.10](ui/47-ui-copy-guidelines.md)，只说明实际创作事实。

**档案操作与对话分责（2026-12-11 作者澄清）**：依据 [VS-04 作者直接管理作品资产](contracts/VS-04-adoption-boundary-contract-pack.md#作者直接管理作品资产2026-12-11)，AU-12 的核对/修订意图与 B93 的确定性直接操作互补。查看与引用不写；明确目标和合法具体效果的作者操作直接裁决，需模型理解、判断或生成的操作准备现有对话意图。候选编辑后采纳沿实际可用动作；S3 现役文本字段限制不因本条直接解除，结构化候选需按具体业务编辑的必要性、效果、合法字段及当前 owner 核定后才能扩展，禁止通用 JSON 编辑。派生值/历史证据只读。沿现动作分支、交付/失效读取与 UI 原语，不把作者给出的明确修正制造为 AgentRun，也不把需模型处理的目标包装成直接保存。具体入口与字段分类归 B101 CP0，原 AU-12/B93 不变。

**作者裁决生命周期（2026-12-10，作者同意调整 B46 目标，实施前范围核定）。** 候选采纳、编辑后采纳、舍弃和现役直接空章纠错沿原真实作者裁决入口及持久事务；请求回执是传输结果的表达，不是第二业务状态源。前端局部操作等待仅绑定当前实际发起操作；当真实已提交回执或重新读取的权威事实足以证明对应裁决结束时，应结束该操作等待，旧连接无回执不得继续占用操作锁，迟到结果不能覆盖已知事实或随后操作。事实尚未确认时区分明确拒绝、送达未知、正在读取与已完成，不把单次 pending 读取或目录变化推断为请求未写入或本次请求成功。恢复可操作性以当前连接、权威事实和实际动作资格为准，不自动重派作者裁决。继续通过原 post-commit 通知、当前 scope 及 Query 读取交付，避免第二份可变事实、独立回执账、历史兼容和通用操作框架；空章纠错保留 VS-00J 的实际来源与事务语义。已裁决候选不再授予裁决权，现已有原子事务保证唯一写入；不因旧幂等设计的假设要求对候选新建重传原回执机制。具体范围、原生故障反例及实施判据归 [B46](../../tasks/slices/B46-persistent-adoption-inbox.md#现役范围核定2026-12-10作者同意调整目标)。

> 下列两项记录 B91 实际交付方式。来源、及时交付、草稿隔离、开放问题及等待资格继续有效。旧的多处并排输入、原消息常驻整卡和外层计数展示由[统一创作决策问答](#统一创作决策问答)取代，不扩展运行等待为跨日审稿。

**候选及时交付（B91 阶段2，2026-12-09）**：原生工具交换的候选及可执行动作随该批真实 Interaction 提交，提交后通过现 `session_facts_changed` 触发权威快照刷新；当前 Run 活跃不构成采纳障碍。讨论卡片与作品收件箱继续消费同一现有采纳投影及实际动作，候选仅绑定其首次提交 Interaction，终态不搬运或重复交付。无公开模型叙事的候选交付只显示实际卡片，不生成助手文案、不伪造 provider_call_ref、不显示空正文。已裁决候选留在原历史位置，以权威当前裁决更新，不因后续 Run 结果重置。现役无消费者的累计 pending_artifact_refs、重复 ui_cards 候选投影及其前端类型退役；下文旧 UI 草案的 ui_cards 必须字段及候选展示方式不再作为现统一主 Agent 交付要求，不重写已有作品历史或恢复独立卡片状态。作者裁决进入后续实际模型请求沿 VS-00L §20.8.8；需要作者回复的停等策略仍归 B91 阶段3。

**提问与等待分责（B91 阶段3，2026-12-09，实际集成基线）**：当前快照在同一权威读事务供应全会话开放问题，不依赖当前历史页；与实际 live Run 的 open_question_refs、waiting_question_refs、goal_version 交集确定可回复及阻塞状态。问题身份、选项、已答与已关闭事实分别保留。显示方式以[统一问答](#统一创作决策问答)为准。按作品/会话/问题身份保留内存草稿，答案与新目标/补充复用现提交身份、Outbox 与实际确认回执，确认后才清理相应未改变草稿；重连读取已提交事实，未确认输入不自动重派。历史/过期问题不获得执行权，不额外复活终态 Run。此条前向替代旧 §9.7“等待即回答”单问题主输入模式，具体交互按 UI46 对应前向说明；现有集成已覆盖多问题与部分回复，真实桌面已证提问/必要等待/同 Run 回复，独立多问题实模体验不由单问题场景代签。

**模型服务健康（B91 收尾，2026-12-09）**：顶栏健康状态是全局 provider 的服务端事实，沿现 `GET /api/provider/health` / TanStack Query 唯一事实缓存消费；退役启动时写入并长期滞留的局部状态。启动配置同步、设置实际保存、当前 Channel 的 runtime snapshot（含重连/离开后返回）以及真实非 live 终态 state 触发权威重新读取；活动进度、候选交付、仍 live 的等待不触发额外探测。新读取取消前一未完成读取，旧探测不得覆盖新结果。不根据普通模型执行失败或历史文案推断当前连接状态，不新增轮询/第二状态或额外模型推理；本地服务探测复用已有 GET /models。非当前 scope 的运行帧仍由现 Channel 生命周期隔离。此状态表达最近一次实际探测，并非对任意外部网络变化的持续实时监控；具体故障/恢复原生复验见 B91。

**收敛纪律。** 不恢复已退役的旧 WorkspaceRuntimeState 大聚合，不另建全量状态对象或第二份 store。现役 TanStack Query 管理各有明确身份的服务端事实，Zustand 管理选择/连接等界面状态；纯展示派生归实际消费者。每个纵切必须同时迁移真实消费者、删除被替代的路径与无消费者字段/测试/现役引用；不以历史兼容、临时双轨、保留空壳或代码行数替代正确性。执行任务与独立验收归 [B91 §13.10](../../tasks/slices/B91-agent-turn-step-execution.md#1310-前后端业务事实交付与消费收敛)；R19 引用结果，不复制执行台账。

---

## 3. UI 消费对象

### 3.1 TurnResultViewModel

UI 消费的主对象可称为 `TurnResultViewModel`。

它不是后端最终 schema，只是 UI contract 草案。

| 字段 | 必须 | 含义 |
|---|---|---|
| `turn_id` | 是 | 当前 turn |
| `assistant_message` | 是 | 作者主消息 |
| `turn_phase` | 是 | 来自 Turn Behavior |
| `turn_status` | 是 | 来自 Turn Behavior |
| `primary_next_action` | 是 | 主下一步动作 |
| `available_actions` | 是 | 可触发动作集合 |
| `ui_cards` | 是 | 可渲染卡片集合 |
| `active_behavior` | 否 | 当前 active behavior 摘要 |
| `trace_summary` | 否 | 可展示解释摘要 |
| `projection_hints` | 是 | 已采纳状态后的刷新提示 |
| `disabled_reason` | 否 | 当前无法行动的原因 |
| `safety_notice` | 否 | 可展示风险或权限提示 |
| `debug_refs` | 否 | 开发/debug 可用引用，不进入普通主界面 |

约束：

1. `assistant_message` 必须和 trace / state 事实一致。
2. `available_actions` 必须来自 Orchestrator 裁决。
3. `ui_cards` 必须来自 TurnResult，不由 UI 自行创建业务卡。
4. `projection_hints` 只能提示刷新，不能授权 UI 写入。
5. `debug_refs` 不能被普通作者视图当作业务数据。

### 3.2 ActiveBehaviorView

UI 可以展示 active behavior 摘要。

| 字段 | 含义 |
|---|---|
| `behavior_ref` | BehaviorState 引用 |
| `behavior_type` | clarification / confirmation / selection / correction / cancellation / recovery |
| `status` | awaiting_author / awaiting_tool / resolving 等 |
| `summary` | 可展示摘要 |
| `target_summary` | 行为目标摘要 |
| `primary_next_action` | 主动作 |
| `available_actions` | 可选动作 |
| `expires_hint` | 可选过期提示 |
| `trace_summary_ref` | 可解释引用 |

UI 只能展示和提交动作，不能更新 lifecycle_status。

### 3.3 TraceSummaryView

UI 展示 trace summary，而不是内部 trace。

| 字段 | 含义 |
|---|---|
| `trace_ref` | DecisionTrace 引用 |
| `summary` | 作者可读解释 |
| `reason_codes` | 可选机器可读原因 |
| `visible_steps` | 可展示步骤 |
| `redaction_level` | 脱敏级别 |
| `debug_available` | 是否有 debug 视图 |

可展示例子：

```text
需要确认，因为这会把候选方向写入项目设定。
```

不可展示例子：

```text
完整 provider prompt、隐藏 policy、敏感 memory、内部 scoring 明细。
```

---

## 4. 决策面注册表与信息卡片

> 2026-07-15 修订：本节从「card_type 集合」重写为「决策面注册表 + 信息卡片 lane」，决策与理由见 `adr/ADR-0024-decision-surface-registry-v3.md`（Proposed）。原 10 卡集合的处置定案见该 ADR 决策 3。

### 4.1 决策面注册表

作者决策时刻只能通过注册表登记的决策面进入主链。每行冻结：canonical 驱动字段、动作通道、渲染责任。

| # | 决策时刻 | canonical 驱动字段 | 动作通道（action_type） | 状态 |
|---|---|---|---|---|
| S1 | 选择候选方向 | `candidate_directions` | `choose_candidate` | 已落地 |
| S2 | 草稿采纳 | `adoption_state`（展示载体 `candidate_set` 卡） | `accept` / `discard` / `edit_then_accept` | 已落地 |
| S3 | 执行确认 | `behavior_state`（confirmation；展示载体 `confirmation_card` 卡） | `confirm_before_execute` / `reject_or_cancel_confirmation` / `cancel_pending_behavior` | 已落地 |
| S4 | 回答澄清 | `behavior_state`（clarification） | `answer_clarification` | 缺口（ADR-0024 CP2） |
| S5 | 质量发现重写 | `quality_review` | `revise_from_findings` | 已落地 |
| S6 | 运行中控制 | `agent_run_state` + AgentEvent 流 | pause / resume / cancel / steer | 已落地（ADR-0021/0022） |
| S7 | 运行恢复（awaiting_author） | TurnResult（待补） | steer / resume / cancel 语义动作 | 缺口（ADR-0024 CP3） |
| S10 | 查看、调整或撤销对话中已生效的单项决定 | `work_decisions` 交付当次结果，作品档案提供当前效力 | 经 `author_action` 提交服务端交付的 `adjust_work_decision` 或 `withdraw_work_decision` | [ADR-0038](adr/ADR-0038-work-author-decisions.md) 已确定。首次表达沿原对话，不新增采纳卡 |
| S11 | [作者编辑作品概览](adr/ADR-0039-author-work-profile-editing.md) | `get_work_profile` 按当前会话给出作品版本与操作，封面按需查 `get_work_cover` | `author_action` 提交服务端的 `edit_work_profile`、作品、会话、所见版本、提交号与字段差异 | [B101 概览](../../tasks/slices/B101-author-direct-work-asset-editing.md#24-作品概览的作者操作2026-12-13-确认方向)。明确保存直接写入，创作提议仍待采纳 |

S8、S9 的既有编号见 [ADR-0024 注册表](adr/ADR-0024-decision-surface-registry-v3.md)。S10 的实际资格由当前服务端版本交付。按 [UI43 §4.1](ui/43-structure-panel.md#41-l1-概览-overview)，过程留在原对话，作品概览不展示取舍数量或入口。按[统一问答](#统一创作决策问答)，当前问题在底部处理，档案只在「稍后决定」内按事项轻量计数。已定项单独查找，相关人物、章节和设定可就地查看。稿件使用的已绑定取舍后来发生变化时，保留旧稿和取材依据，按 `work_decision_changed` 提供重新讨论。

新增决策时刻必须先入册（新 ADR 或 ADR-0024 修订），才能出现对应字段、动作或 UI。

### 4.2 ui_cards：信息通告 lane

`ui_cards` 仅承载信息通告——系统已裁决状态的作者可读说明，不承载决策。

| card_type | 用途 | 常见来源 |
|---|---|---|
| `candidate_set` | 草稿集 / 候选材料的展示载体（S2） | tentative artifact set |
| `confirmation_card` | 确认请求的展示部分（S3），动作在 `available_actions` | confirmation behavior |
| `result_card` | 已裁决结果通告（含取消结果） | adoption decision / 系统裁决 |

原集合中 `clarification_prompt`、`recovery_prompt`、`selection_prompt`、`revision_target_prompt`、`trace_summary`、`projection_notice`、`cancellation_summary` 已废弃（由对应决策面或既有字段覆盖）；`capability_notice` Deferred。处置理由见 ADR-0024 决策 3。

约束：

1. UI 不自行发明 `card_type`；对未知类型可兜底渲染，但必须产生开发侧告警，不允许纯静默。
2. card 不等于 behavior；candidate card 可以只是创作展示，不一定是 durable selection。
3. card 不等于 action；卡片结构禁止携带可提交动作字段，action 必须来自 `available_actions`。
4. card 展示事实必须和 TurnResult / trace 一致。
5. 决策面驱动字段与卡片形状必须进入 `schemas/` codegen 源，前端禁止手写对应类型（ADR-0024 决策 5）。

---

## 5. AvailableAction 契约

`AvailableAction` 是 UI 可触发动作的 contract。

候选字段：

| 字段 | 必须 | 含义 |
|---|---|---|
| `action_id` | 是 | 动作唯一 id |
| `action_type` | 是 | confirm / cancel / choose / revise / retry / continue 等 |
| `label_key` | 是 | 文案 key，不在 contract 中硬编码最终文案 |
| `target_ref` | 否 | 目标 candidate / behavior / artifact |
| `behavior_ref` | 否 | 关联 BehaviorState |
| `requires_text_input` | 是 | 是否需要作者补充文字 |
| `requires_confirmation` | 是 | 触发该动作后是否还会进入确认，由系统裁决 |
| `enabled` | 是 | 当前是否可触发 |
| `disabled_reason` | 否 | 禁用原因 |
| `risk_hint` | 否 | 风险提示 |
| `submission_contract` | 是 | UI 提交时必须带上的字段 |

action_type 候选：

| action_type | 含义 |
|---|---|
| `continue_dialogue` | 继续自然对话 |
| `answer_clarification` | 回答澄清 |
| `confirm_before_execute` | 确认执行 |
| `cancel_behavior` | 取消等待态 |
| `choose_candidate` | 选择候选 |
| `revise_candidate` | 修改候选 |
| `identify_revision_target` | 指定修正目标 |
| `retry_action` | 重试动作 |
| `narrow_scope` | 缩小范围 |
| `open_trace_summary` | 查看解释摘要 |

约束：

1. UI 只能提交 `available_actions` 中的动作。
2. 禁用动作不能通过隐藏参数强行提交。
3. `confirm_before_execute` 必须带 behavior_ref 和 target_ref。
4. `retry_action` 必须经过 Orchestrator 重新 gate。
5. `open_trace_summary` 是读动作，不改变业务状态。

---

## 6. UI 输入回传

UI 回传给系统的输入分两类：

| 输入 | 来源 | 含义 |
|---|---|---|
| `AuthorTextInput` | 自由文本 | 作者继续自然对话 |
| `AuthorActionInput` | 点击/选择/确认/取消 | 作者对 available action 的响应 |

### 6.1 AuthorTextInput

候选字段：

| 字段 | 必须 | 含义 |
|---|---|---|
| `input_id` | 是 | 输入 id |
| `turn_parent_ref` | 否 | 来源上一轮 |
| `text` | 是 | 作者输入文本 |
| `active_behavior_ref` | 否 | 输入时 UI 看到的 active behavior |
| `client_context_ref` | 否 | UI 本地上下文引用 |
| `idempotency_key` | 是 | 防重复提交 |

### 6.2 AuthorActionInput

候选字段：

| 字段 | 必须 | 含义 |
|---|---|---|
| `input_id` | 是 | 输入 id |
| `source_turn_ref` | 是 | 产生 action 的 TurnResult |
| `action_id` | 是 | AvailableAction id |
| `action_type` | 是 | 动作类型 |
| `target_ref` | 否 | 目标对象 |
| `behavior_ref` | 否 | 关联 behavior |
| `payload` | 是 | 选择、补充文本、确认范围等 |
| `idempotency_key` | 是 | 防重复提交 |

约束：

1. UI 必须回传 `source_turn_ref`，避免把旧 action 应用到新状态。
2. UI 必须回传 `action_id`，不能只回传按钮文字。
3. UI 不提交 hidden execution flags，如 `approved=true`。
4. 系统必须重新校验 action 是否仍有效。

### 6.3 B31 运行绑定与输入路由（CP1，2026-10-25）

多 live run 时，UI 不得以 Map 插入序/广播到达序决定输入目标；使用确定性 active run 选择（B31 Q01）：

1. 唯一 open author question（`author_question.status=open` 且 goal version 与 run 匹配）所属 run；
2. 作者最近交互/focused 的 run（点击该 run 卡片/停等坞/结果、提交 steer 时记录）；
3. 唯一 steerable run；
4. 否则 null（歧义）。

主输入（`AuthorTextInput`）仅在 active run 唯一确定、且会话中不存在其他 run 的未答 open question、且无 pending answer/计划选项时，才作为 plain steer 绑定该 run；否则按新请求（`user_message` 新 run）处理，并在输入区以现有 copy/notice 机制给可见提示（不新增隐藏 hook/testid）。显式问题/选项回复仍只走 B26 `AuthorActionInput(author_choice)`（question_ref/expected_goal_version/target_ref 绑定）。多 live run 时停等坞/输入区显示“输入将发给哪个任务”，歧义时提示作者选择。

plain steer 请求携带 `expected_goal_version`；ack 返回 additive `resolved_run_id`/`binding_source`。JoinRestore/reconnect 的恢复广播稳定序仅保证刷新可复现，不参与 UI 选择（见 UA-01 §9.1）。

---

## 7. 状态渲染矩阵

| turn_status | primary_next_action | UI 主呈现 | UI 不应做 |
|---|---|---|---|
| `conversational` | `continue_dialogue` | 自然对话输入 | 强制表单 |
| `candidate_presented` | `continue_dialogue` / `choose_candidate` | 候选卡 + 继续讨论 | 默认采纳候选 |
| `needs_clarification` | `answer_clarification` | 自然问题或 clarification card | 直接写 slot production |
| `needs_confirmation` | `confirm_before_execute` | 确认卡，说明对象与影响 | 本地关闭 confirmation 并写入 |
| `needs_selection` | `choose_candidate` | 候选选择卡 | 把选择当成 adoption |
| `needs_revision_target` | `identify_revision_target` | 修正目标提示 | 猜测目标并覆盖 |
| `awaiting_tool` | `wait_for_tool` | 执行中状态，可有取消动作 | 假装已完成 |
| `failed_recoverable` | `retry_action` / `narrow_scope` | 恢复卡 | 只显示 generic failed |
| `completed` | `no_further_action` | 完成状态 + 后续引导 | 隐藏已发生写入事实 |
| `cancelled` | `continue_dialogue` | 取消摘要 | 丢失被取消对象 |

---

## 8. 候选、选择与采纳

> 2026-12-14 保留展示、选择和正式采纳分责。下列早期动作示例只说明业务区别，实际入口以[统一创作决策问答](#统一创作决策问答)、§2.6 和服务端当前可用动作为准。不能为了统一外观恢复旧通道。

当前 UI 必须清楚区分三件事：

```text
candidate presented
≠ candidate selected
≠ candidate adopted
```

| 阶段 | UI 可以展示 | UI 可以提交 | 不能宣称 |
|---|---|---|---|
| candidate presented | 候选集 | 继续讨论、选择、改写 | 已写入项目 |
| candidate selected | 选择意图 | choose_candidate action | 已采纳 |
| adoption confirmed | 确认卡 | confirm_before_execute | 执行前已完成 |
| adopted | 完成结果 | 后续继续 | 未经 trace 的状态变化 |

约束：

1. candidate card 必须标识 tentative。
2. 选择 candidate 后是否需要 confirmation 由 Orchestrator 决定。
3. “继续讨论”通过 `user_message.candidate_selection` 进入普通对话主链；服务端接受后，UI 可以把来源候选组折叠为带候选标题的可展开摘要。
4. 折叠态必须能从同一 session transcript 中持久化的 `candidate_selection.source_turn_ref` / `candidate_ref` 恢复；不得把仅存在前端内存的布尔值当作恢复事实。
5. 折叠只属于展示收束：它不得改变 candidate adoption 状态，不得隐藏后续新候选，也不得阻止作者重新展开并提交服务端授权的 `choose_candidate`。
3. adoption 后 UI 才能展示 production state 已更新。
4. projection notice 必须来自 adopted StateTrace。

---

## 9. Clarification 与表单边界

clarification 是作者可理解的问题，不是默认字段表单。

UI 可以使用：

- 自然语言问题。
- 少量候选选项。
- 对比卡。
- 简短输入框。
- 必要时的结构化字段。

UI 不应：

- 把所有 missing slot 渲染成字段表。
- 在没有 `needs_clarification` 时主动要求填字段。
- 把 optional detail 当成 blocking slot。
- 直接把输入写入 production state。

> **现行校准（B51，2026-10-31）**：`clarification_prompt` 卡片已由 ADR-0024 决策 3 废弃；当前决策面是 `candidate_set` / `confirmation_card` / `result_card` + `author_question` 语义，不再以该卡作为结构化字段前提。

结构化字段/选项仅在以下情况使用：

1. TurnResult 给出当前契约内的候选卡、确认卡或独立 `author_question`（不再有 `clarification_prompt` card）。
2. fields 来自 TurnResult，不由 UI 根据 schema 生成。
3. 字段数量少，且服务当前 blocking path。
4. 提交后仍作为 AuthorActionInput 进入 Orchestrator。

---

## 10. Confirmation 边界

confirmation UI 必须说明：

- 确认对象。
- 影响范围。
- 是否写入 production。
- 是否消耗明显预算。
- 是否可撤销或如何修正。
- 可选动作：确认、取消、修改范围。

confirmation UI 不能：

- 只显示一个泛化“确定吗”。
- 把确认按钮直接映射为 production write。
- 在没有 behavior_ref 时提交确认。
- 把旧确认 action 应用到新 turn。

提交 confirmation：

```text
AuthorActionInput {
  action_type = confirm_before_execute
  source_turn_ref = ...
  behavior_ref = open_confirmation
  target_ref = ...
}
```

系统收到后必须重新 gate。

---

## 11. Trace Summary

Trace summary 是解释入口，不是 debug console。

UI 可展示：

- 为什么需要确认。
- 为什么没有执行。
- 为什么展示候选而不是写入。
- 为什么失败但可以重试。
- 哪些内容已采纳。

UI 不展示：

- provider raw prompt。
- hidden policy 全文。
- 敏感 memory。
- 未脱敏 tool input/output。
- 内部 scoring 明细。

Trace summary 层级：

| 层级 | 面向 | 内容 |
|---|---|---|
| `inline_reason` | 普通作者 | 一句话解释 |
| `details_summary` | 作者按需展开 | 关键步骤和影响范围 |
| `developer_debug_ref` | 开发者 | 指向 debug trace，不在普通 UI 主流程 |

---

## 12. Projection Hints

Projection hints 告诉 UI 哪些读模型或视图需要刷新。

它们不是写入授权。

候选字段：

| 字段 | 含义 |
|---|---|
| `projection_ref` | 需要刷新的 projection |
| `reason` | 刷新原因 |
| `source_state_trace_ref` | 来源状态变化 |
| `priority` | high / normal / low |
| `stale_strategy` | 如果刷新失败如何展示 |

约束：

1. UI 可以按 hint 刷新阅读投影。
2. 刷新失败不能把 production state 改回旧值。
3. projection notice 必须能追到 StateTrace。
4. Reading View 不能触发写入 capability。

---

## 13. 错误与恢复

UI 对失败的呈现必须来自 TurnResult。

| 状态 | UI 呈现 | 可用动作 |
|---|---|---|
| recoverable tool timeout | 说明超时，可重试或缩小范围 | retry_action / narrow_scope |
| context incomplete | 说明需要补充或稍后重试 | answer_clarification / retry_action |
| permission rejected | 说明权限不足或替代路径 | continue_dialogue |
| trace summary unavailable | 隐藏详情，保留主状态 | continue_dialogue |
| stale action | 提示动作过期，刷新状态 | continue_dialogue |

约束：

1. UI 不把 recoverable failure 显示成 terminal failure。
2. UI 不把 terminal failure 显示成可继续执行。
3. retry 必须提交 AuthorActionInput，不直接重放 ToolRequest。
4. stale action 必须重新拉取最新 TurnResult。

---

## 14. Stream 与增量更新

当前 UI 可以支持 streaming，但 streaming 不改变 canonical contract。

| 流式内容 | 可增量展示 | 何时成为事实 |
|---|---|---|
| assistant text draft | 可以 | TurnResult emitted 后 |
| candidate draft | 可以 | candidate card emitted 后 |
| tool progress | 可以 | ToolTrace / TurnResult 引用后 |
| trace summary | 可以延迟 | redaction 完成后 |
| projection hint | 不建议提前 | StateTrace 完成后 |

约束：

1. streaming draft 必须标记为 draft。
2. UI 不在 final TurnResult 前宣称执行完成。
3. final TurnResult 可以修正 streaming draft。
4. 用户动作应基于 final available_actions，除非后续 ADR 定义 streaming actions。

---

## 15. 本地 UI 状态

UI 可以有本地状态，但必须限于展示层。

允许：

- 输入框内容。
- 展开/折叠。
- 当前选中的候选视觉态。
- loading / optimistic disabled。
- trace summary 是否展开。
- projection 刷新中提示。

其中候选组“默认是否折叠”可由持久 transcript 中的 `candidate_selection` 推导；作者在当前页面手动展开仍是纯本地展示状态。

不允许：

- 本地 BehaviorState lifecycle。
- 本地 production write state。
- 本地 authority / budget 结论。
- 本地 ToolRequest。
- 本地 confirmation resolution。

---

## 16. 与 Tauri / Web 的关系

本文不冻结实现平台。

当前项目仍是桌面优先，但 当前 UI contract 应避免绑定到具体运行环境：

- 桌面端、未来 B/S 端都消费 TurnResultViewModel。
- 文件系统、通知、窗口等平台能力由实现阶段技术栈文档和 ADR 决定。
- UI contract 不假设浏览器 API，也不定义 Tauri sidecar 行为。

实现阶段仍必须遵守项目已有前端约束和当前技术栈文档。

---

## 17. 与 umbrella 边界的关系

本文不冻结模块归属，但给出边界约束。

| 责任 | 倾向位置 | 原因 |
|---|---|---|
| TurnResultViewModel serialization | `novel_web` / API boundary | 对 UI 输出 |
| UI event ingestion | `novel_web` | 转成 AuthorInput / ActionInput |
| action validity check | `novel_application` / Orchestrator | UI 不能自行判断 |
| UI state rendering | frontend | 只消费 contract |
| trace summary redaction | application / web boundary | 输出前脱敏 |
| projection refresh | frontend read model consumer | 按 hint 刷新，不写 production |

禁止方向：

1. frontend 直接调用 `novel_agent`。
2. frontend 直接调用 Repo 或 Ecto query。
3. `novel_web` 绕过 application 生成 ToolRequest。
4. UI action 直接变成 production write。
5. trace debug endpoint 被普通作者主流程依赖。

---

## 18. 后续测试与证明方向

本文仍是设计阶段，不进入代码实现。

后续进入 slice 前，至少需要把以下 proof 写入 slice 设计：

| Proof | 证明什么 |
|---|---|
| TurnResult only render test | UI 主渲染只依赖 TurnResultViewModel |
| no UI invented action test | UI 只能提交 available_actions |
| confirmation binding UI test | 确认必须带 source_turn_ref / behavior_ref / target_ref |
| candidate no adoption UI test | 选择 candidate 不显示已采纳 |
| clarification no schema form test | 未收到 clarification card 时不渲染字段表 |
| trace summary redaction test | UI 不展示内部 raw trace |
| stale action test | 旧 action 不能被当成当前有效动作 |
| projection hint test | projection hint 只触发刷新不写状态 |
| streaming truthfulness test | streaming draft 不宣称 final execution |
| no direct tool call test | UI 不生成 ToolRequest |

---

## 19. 不变量

Workbench UI 必须保护以下不变量：

1. UI 主渲染只消费 TurnResult。
2. UI 不反向定义 intent、slot、behavior、policy。
3. UI 只能提交 AuthorTextInput 或 AuthorActionInput。
4. UI 只能提交 available_actions 中的动作。
5. confirmation action 必须绑定 source_turn、behavior 和 target。
6. candidate selection 不等于 adoption。
7. clarification 不默认渲染成字段表。
8. trace summary 必须经过 redaction。
9. projection hints 只触发刷新，不授权写入。
10. stale action 必须重新经过系统校验。
11. streaming draft 不是 final TurnResult。
12. UI 不能直接调用 toolbox、agent、repo 或 persistence。
13. UI 不能本地打开、关闭或修改 BehaviorState。
14. UI 不能宣称 trace 中未发生的执行事实。
15. UI 不把 debug trace 当普通作者主流程。

---

## 20. 反模式

当前设计禁止以下 UI 设计和实现方向：

1. 把 slot schema 直接渲染成主流程表单。
2. 根据缺字段自行打开 clarification。
3. 根据按钮点击直接写 project canon。
4. 候选卡点击后显示“已采用”，但系统还没 adoption。
5. confirmation 只是前端本地 modal。
6. retry 按钮直接重放 ToolRequest。
7. UI 自行判断权限、预算或 policy。
8. trace 面板展示 raw prompt 或敏感 memory。
9. projection refresh 触发写入 capability。
10. streaming 文案提前宣称执行完成。
11. frontend 直接依赖内部 trace schema 主渲染。
12. 为了体验顺滑隐藏 rejected / failed / cancelled 的真实状态。

---

## 21. 后续 ADR 候选

本文建议后续拆出以下 ADR：

| ADR | 冻结内容 |
|---|---|
| TurnResultViewModel | UI 主消费 envelope |
| UI Card Types | card_type 集合与字段 |
| AvailableAction | action envelope、source_turn、behavior_ref、target_ref |
| Trace Summary Visibility | trace summary 层级与 redaction |
| Candidate Selection UI | candidate / selection / adoption 分界 |
| Streaming UI Contract | draft 与 final TurnResult 分界 |
| Projection Hint UI | projection refresh 与写入边界 |

ADR 前置材料已经具备：

1. `00c-state-and-contract-atlas.md`

原因是 UI contract 已经把当前主链输出对象串到作者前台，`00c-state-and-contract-atlas.md` 已经汇总 contract、状态、ADR 与 slice 入口。

---

## 22. 下一步

本文完成后，当前设计已具备：

- `02`：DialogueFrame / MicroPlan 协议草案。
- `03`：Capability Toolbox 协议草案。
- `04`：Execution Orchestrator 执行裁决边界。
- `05`：Turn Behavior 与 phase/status/next_action 草案。
- `06`：Memory、Context、Trace 与 Replay 草案。
- `07`：Workbench UI 消费契约草案。
- `00c`：状态、contract、ADR 候选和 slice 入口总索引。

当前阶段结论：

```text
VS-00 到 VS-06（含 VS-00A、VS-00B、VS-02A）首批文档输入已 docs-ready；VS-00D 作为后置 contract reconciliation 已 docs-ready
```

原因：

- `02` 到 `07` 已经分别定义核心对象、执行边界、行为状态、trace/replay 和 UI 消费。
- `00c` 已经把这些 contract、状态对象、ADR 候选和未来 slice 入口汇总成索引图。
- `adr/README.md` 已经建立当前 ADR 编号、状态、模板和首批 ADR 顺序。
- `ADR-0001` 已经将 UI 可引用的 frame 语义来源升级为 Accepted 决策。
- `ADR-0003` 已经提出 UI action 上游 Planner 只有建议权、没有执行批准权。
- `ADR-0004` 已经提出 UI action 上游的裁决表达。
- `ADR-0005` 已经提出 UI action 暴露前的 gate 顺序。
- `tasks/slices/DAG.md` 已经安排 UI action roundtrip 在主链 proof 之后。
- VS-00 / VS-00A / VS-00B / VS-01 / VS-02 / VS-02A / VS-03 / VS-04 / VS-05 / VS-06 的文档 blocker 已关闭；下一步需要用户明确批准后，才可创建 implementation plan 或进入代码实现。

VS-00 到 VS-06（含 VS-00A、VS-00B、VS-02A）的具体 slice 文件、contract pack 和核心 ADR 已齐备；VS-00D 已补 contract pack、AU-11 验收入口和 slice 入口。下一步必须由用户明确批准后，才可创建 implementation plan 或进入代码实现。

# Workbench UI 消费契约草案

> 状态：草案（2026-05-02）
>
> **旧条目标注（2026-12-19，P1 回写）**：本文 2026-05～12-07 的草案段落多处把交付/候选动作表述为 `available_actions`（如 §3.1、§4、§5、§6.2、§8、§18–19）。自 2026-12-15 统一创作决策起，**交付级 `available_actions`、候选收件箱/待采纳库存/独立采纳操作已退役**：交付保存真实身份/版本/来源与 `pending`/`outcome`；作者写入资格来自确认题选项效果或明确原话的正式写入资格与回执。`available_actions` 仅适用于仍现役的问答/跳过、目录纠错、作品决策等行为动作。现行契约见 §2.5「统一创作决策问答」、[VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 与 [UA-01](contracts/UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)。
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

### 2.4 现行展示权威出口（2026-12-24）

会话快照中的 transcript 与 open_author_question_turn_results 投影真实对话文本、运行状态与问答资格；同一次权威查询中 deliveries 是会话拥有及引用的真实交付原件的唯一展示出口。历史翻页只返回对话页，前端以实际原件身份关联已加载快照的 deliveries。运行中活动与等待只由实际 AgentRunState/AgentEvent 供给；正式作品事实走现役阅读与档案查询。不能假定一个 TurnResult 包含全部业务事实。

内部 Interaction.turn_result.adoption_state 仍承接真实交付原件、版本、裁决与查询的持久化职责，不直接向前端重复供给正文/档案或成为第二份候选库存。公开 transcript、open_author_question_turn_results 不含该字段；无消费者且与真实业务回执可能矛盾的 truthfulness 固定写入标志已退役，状态以实际交付、作者问答、正式事务与当前作品事实为准。不得从模型回复、固定布尔值或旧历史阶段猜测成功。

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

**U3-C 可恢复运行选择（历史设计，现行输入与恢复见 §6.3）。** `bounded` / `durable` 是同一 Agent 的执行恢复策略，不是创作意图、任务分类或额外授权。普通新消息默认 bounded；当前新目标输入区可由作者显式选择或取消「可恢复运行」，与当前作品、会话和草稿绑定，发送前不启动 run，不因正文词语触发或推断选择。实际新 `user_message.run_mode` 与原话、消息身份一起进入 Outbox、接收记录及 AgentRun；durable 必须显式绑定真实作品和会话，非法值拒绝，同身份重传不能变更运行策略。调整目标、回答已有问题及确定性作者动作不重新选择运行模式。两种模式共用真实计划、权限和预算；durable 可从检查点恢复但不擅自续跑、不扩张写权限。沿 UA-01 现有 LongRunTask 恢复语义，不造第二执行链。原型沿用主输入区，Pencil `41§3-main-workbench`（ZOwOi）与 `41§6.3-next-volume-prepared`（HagPb）展示默认及明确选中态，见 UI41 §6.3/§6.5。

**U3-E 执行选择的一致接收（历史设计）。** 同一新目标输入区的「本次只做一步」与可恢复运行选择共同属于当前草稿，不是全局开关；仅发送消费，失败恢复保留原选择而不覆盖后续编辑，切换作品/会话不继承。解除独立修订来源不应删除执行选择。`author_limits` 仅收窄入场额度，非法值拒绝而非退回默认额度；与原话、模式和绑定随同一作者接收记录持久化，同身份重传不得替换或省略实际限制。复用 AgentRunBudget、AgentRun 的 author_max_steps 与现有 Outbox/接收机制，不新增权限来源。已有任务继续执行使用原预算授权动作。

**U3-E 前向裁决（2026-12-09，作者确认）**：以 [VS-00L §20.8.8](contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#2088-目标驱动执行真实终态与资源边界2026-12-09作者确认b91-待实施) 为准。退出普通创作固定步数、剩余步数及旧预算扩容的产品义务，不新增最大步数设置、额度审批或“继续”按钮来绕过人工上限。作者明确限定本次工作范围的语义仍有效，具体承载按现役输入/真实来源核定；历史 U3-E 的作者身份、发送/重传、作用域及真实授权不变量保持，不恢复旧 AgentRunBudget 或退役输入选择。运行控制与结果显示同源：正在执行、需要决定、实际结束、未完成/受限、失败、取消及已交付成果必须按真实事实表达；不能以模型停止或应用提示代签全部目标完成。展示具体文案/结构先复用现役工作台及已有结果合同，不新建模式或额外预算 UI。实施归 B91。

| 作者看到的事实 | 权威来源 |
|---|---|
| 当前任务目标、是否能干预、预算/终态 | AgentRunState 及真实授权、live/runtime、goal version；历史快照不授予控制权 |
| 已发生的活动、模型作者可见叙事、步骤/调用事实 | AgentEvent、实际来源和顺序；不暴露私有推理或把固定阶段数当完成进度 |
| 真实稿件与当前可答问题 | 会话快照 deliveries；当前问答的真实 options/effects 独立供给，不复制原稿 |
| 作品权威内容、阅读 | 现役服务端正式资产、阅读投影与作者取舍；交稿不等于正式事实 |
| 历史及恢复 | 当前 session snapshot/transcript 和既有 run/trace 读取；不是新调用或第二套运行状态 |

一个 run 的活动在会话中有唯一展示归属，按来源和发生顺序呈现活动、每次正式交付和最终回复；多次候选不复制整段活动，不合并或吞掉不同来源正文，也不强制覆盖原候选。作者再次发言与合法继续/调整应保持真实时间线；固定控制坞仅提供当前控制，不成为第二份叙事。UI 不以出现候选、计划游标完成或质量卡出现来推断任务结束。

验收以作者真实意图、可见对象/动作范围、可观察因果链和业务效果为判据，不以旧按钮存在、内部流程标志、旧 profile/阶段经过为目标。真实桌面窗口及实际后端为正式 UI 验收。详见 [41](ui/41-workbench-layout.md)、[43](ui/43-structure-panel.md)、[45](ui/45-guided-conversation-flows.md)、[46](ui/46-state-and-feedback.md)；实施 checkpoint 与取证归 [B87/R08](../../tasks/slices/B87-model-interaction-request-projection/R08.md)。本节是作者确认的产品设计裁决，不表示相应能力已完成。

---

#### 统一创作决策问答

**2026-12-23 统一交付/问答定稿，优先于旧候选卡条款。** 不存在独立候选卡，即使只是只读也不保留相应库存交互。作者看到的是原对话正常交付内容（短内容自然呈现，长稿按需共享阅读/引用/比较）、实际需要回答的统一问题、合法正式作品及真实回执。阅览不会生成问题、关注事项或写入权。确认、修改后确认、舍弃、继续讨论只在确切当前写入确认问题中；自然对话明确授权无需另点。档案的创作决策只承接现有明确稍后决定及已定取舍，不混入未采用稿件，不按稿件数量催办；历史原件沿原对话及真实出处回查。移除 `AdoptionDecisionInbox` 的独立库存、人物未定稿列表跳转和 `AdoptionCards` 中仅服务旧卡的实现；复用对话交付记录及共享读稿、版本比较、实际材料证据、手改/引用等仍有消费者的职责（按职责拆分，不以改名保留原双路）。保留合法直接维护正式档案、目录纠错、当前问答及其冷启动回执。旧 wire 候选直接动作、界面入口、状态文案和专属测试随现役边界同步清退，不留“兼容”的可执行路径。

**2026-12-15 作者确认的前向产品契约。** 本节取代 12-14 将候选交付自动转为底部专属稿件审阅的设计。业务边界见 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)，运行及答复效果见 [UA-01](contracts/UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)。已验的旧界面和历史验收保留在 P1，不作为新界面的通过依据。

- **唯一问答。** Agent 主动发起的交互只有统一作者问答，不再有第二套采纳/审稿/确认容器及专属流程。按真实问题而非稿件聚焦，一次呈现一件事。生成、交付、浏览或回看旧稿不自动占据输入区。档案不再展示候选收件箱、待采纳库存数或独立采纳操作。保留历史原件、版本对照、出处及明确暂缓事项的接续。作者自己发起的档案与作品管理仍使用原有直接操作。
- **创作产物写入确认（2026-12-15 作者确认，待实现）。** 所有需要作者确认写入作品的产物共用一套问答，单项和多项均按顺序纵向提供四种操作：**确认**、**修改后确认**、**舍弃**、**继续讨论**。舍弃只需点击一次，无须输入理由或二次确认。单项舍弃后结束本题，回到主对话。历史内容可回看，不留待办。展示内容随产物类型变化，作者可直接修改本次写入的可编辑内容。继续讨论结束本题，回到同一主对话，保留手改内容。作者可在主输入框追问或请 Agent 续改，无须复制内容。不给出“继续写下一章”等下一步任务选项。普通讨论和创作方向选择仍按实际问题呈现。
- **按独立创作决定逐项呈现（2026-12-20 作者确认）。** 同组内容全部生成后才呈现第一道确认题，每次只展示当前项。比如“新增第三章并写入正文”在同一道题中展示新增位置、标题与完整正文，共用一组操作，不另问是否建立空章。每题沿用上述四种操作，仅针对当前项，不提供整批确认。本项提交即据实反馈并刷新档案，再呈现下一项。舍弃不写入作品，继续讨论保留当前手改。中途停止或单项失败，前面已办项保持生效。主对话明确授权多项时逐项报告真实结果。
- **整卷大纲（2026-12-15 作者确认）。** 在对话中按章顺序完整展示整卷大纲，整卷共用一道确认题。作者可就地修改任意章纲后一次确认，也可回到主对话只讨论其中一章。各章不重复显示操作，不要求逐章点击。每次交付修订稿都在新题中完整呈现当前整卷大纲，并在原文位置标出改动。即使只改一章，作者也能直接连读前后各章，无需另行展开全文。
- **多轮改动标识（2026-12-15 作者确认）。** 最新稿中相对上一版新增或修改的文字重点标出；本轮未动、仍与本次整卷初稿不同的文字弱化标出；其余正常显示。同一章内可同时呈现两类变化，同一处只显示本轮或此前的一种标识，本轮优先。本轮恢复初稿的文字只标本轮变化，下一轮未再修改即恢复正常。删除的文字从最新稿中自然消失，不显示删除线或占位标记，原文可在对话历史中回看。不增加操作按钮。
- **主对话回改（2026-12-20 作者确认）。** 作者处理大弟子时要求修改刚入档的掌门年龄，按当前人物档案修订，保留大弟子手改和余项进度。
- **文学提示（2026-12-15 作者确认，待实现）。** 单项和整组均可在主对话中简短提示有依据的疑点，标明出处及不确定性。作者可直接继续创作。提示不占用问答区，不要求答复，不生成待办，不影响写入结果的展示。
- **结构化内容原位编辑（2026-12-15 作者确认，待实现）。** 选择“修改后确认”时，在问题原有的阅读位置直接修改对应内容，保留原有排版、层级和上下文，不切换到独立表单。本次创作交付的所有业务内容均可修改。例如新建人物时，可在姓名、别名、身份、叙事角色、简介的原位置直接修改对应值。作者完成编辑并确认后才写入。原位编辑沿用上述四种操作，不另外增加一套操作区。
- **正文作为问题（2026-12-15 作者确认，待实现）。** 需要确认写入时，正文全文在对话中直接可读、可手改。长文与题目共享同一份内容，主输入框上方保留轻量作答区，不重复展示全文。Agent 改稿后以新问题呈现完整新稿。讨论后已明确授权时直接展示实际写入结果。历史正文可回看，无须重开原题。详见 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)。
- **问答卡片与主输入框并存（2026-12-15 作者确认）。** 当前问题以轻量卡片出现在主输入框上方。卡片内提供纵向选项和针对本题的自由回复框。主输入框始终保留，提问和等待答复期间仍可继续编辑并发送消息。两处未发文字各自保留，提问出现不打断正在进行的输入。卡片只服务当前问题，不另开一条对话。
- **答题期间的边界（2026-12-15 作者确认）。** 创作产物写入确认题按上面的四种操作处理，不叠加通用题目的其他选项。选项始终按顺序从上到下单列显示，不因窗口变宽、说明变短或附有稿件而改成横排。其他必答问题中可选择、自由回答、追问、提出修改或明确停止。去掉问答区及中断接回区的换目标、新讨论和返回问题等切换操作。现有同组独立题的跳过及确有资格的暂缓仍按各自效果处理。正常会话导航不代表关闭、回答或暂缓原题。
- **普通多题的编辑和发送（2026-12-16 作者确认，待实现）。** 同组普通创作问题一次展示一题，作者可前后翻看，按任意顺序选择、手写和改答。每题保留自己的草稿。最后一题选完或所有题都填完后，仍可返回修改。只有作者主动点「发送」才提交这组卡片答复。普通单题保留点选即提交。主输入框独立发送，稿件确认与正式写入沿用原授权规则。
- **普通多题只答一部分（2026-12-16 作者确认，待实现）。** 作者答了其中一题或几题就可以点「发送」，无须逐题点「跳过」。翻页时保留草稿，发送时区分实际答复与未答题。未答不代表选了默认项、委托代选或要求「稍后决定」。本规则不改变选稿和正式写入所需的授权。
- **普通创作提问的展示（2026-12-16 作者确认）。** 剧情、人物、文风讨论及意图澄清，按主 Agent 提供的原文展示题干、选项与各自的影响说明，保留对应关系与自由回复。排版不得改写、概括或替换模型的措辞。尚未展示的普通问题如受主输入答复影响且仍需作者决定，首次展示时使用主 Agent 针对相应选项修正后的影响说明。原说明仍成立时沿用。对此类尚未展示的题，若选项本身失效，首次展示时使用主 Agent 提供且通过校验的新选项及其说明，保留题干和其他有效选项。已展示过的题即使跳过后再次出现也不据此改写。作者要求亲自选择且原选项已无法满足要求时，换题成功后，新题沿用旧题在当前等待顺序中的位置。作者已跳过旧题并在回答另一题时，保持当前题、输入内容和焦点，轮到新题时再展示。旧题保留原貌，未发草稿仍归旧题。失败时页面保持原有问答状态。正式写入确认仍按真实稿件、版本及可执行操作展示。
- **问题与材料分责。** 问答表达需要作者决定什么、可选答复及必要后果。短问题轻量展示；有长文时共享工作台的可展开阅读区域，底部仍为通用问答。可完整阅读、滚动、切换必要版本、查实际差异与出处。阅读焦点与选项/底稿绑定不是同一事实。不新开页面、对话栏或稿件管理台。历史稿从原对话交付或真实出处可回查，不恢复独立卡片或原操作。
- **作者决定的两种表达。** 快捷选择和自然语言回答同等有效。作者在当前问题或普通对话中已经明确授权“就用第三稿”，且真实对象、版本、写入效果可确定时，不再追加采用按钮或二次确认；“第三稿不错，结尾再改改”不能采用。应用消费已核实的决定和实际回执，不能靠按钮标签、关键词、模型解释或前端状态推断授权。
- **一次真实提交。** 继续创作、正式写入、记录取舍、舍弃及暂缓是业务效果，不是平行交互类型。结构化选项绑定服务端真实可用效果，自由答复保留作者完整原话，由主 Agent 在现权限和问题范围内理解。仅试读不得登记或写入。业务失败不冒充完成，回执未知不自动重发，未发编辑不被新结果覆盖。已有明确决定无需再次提问；不以全局统一“同意”动作替代具体授权。
- **重开讨论中的会话（2026-12-15 作者确认，待实现）。** 原题已结束且无其他等待题时，正常展示会话历史和主输入框，不自动弹回旧题、不增加恢复按钮或提醒。作者可直接输入“继续”、具体修改要求或其他创作请求。
- **当前、稍后与已定。** 明确暂缓才形成稍后事项；跳过、收起、断连、关窗、停止都不替作者作决定。现有多题等待、独立问题跳过、整组提交、合法接回的有效语义保留。依赖未决事项时主动重提实际分歧，不靠作者翻稿件列表；已被真实决定或事实解决时结束同一事项。

| 当前作者行为 | 预期业务效果 |
|---|---|
| 点击普通选项 / 自由回答创作方向 | 收到同一真实问题下的答复；按允许范围继续，方向选择不当然授写入 |
| “先查《归》里到底是什么东西烙了字” | 原对话交付查证，保留未决问题、所读版本及未发文字 |
| “基于第二稿只改看布那段” | 绑定实际稿件、版本、范围和作者原话；交付新稿，不采用旧稿、不重复创建同一待决事项 |
| “就用第四稿” | 若真实对象、明确采用意图和当前资格成立，直接提交正式效果；与点选效果一致；否则核对缺失前提 |
| “两稿先搁下” | 只记录所指的一项未决选择，不产生每稿关注记录 |
| 停止 / 恢复 | 主动停止结束本轮，不代答或新增稍后事项。中断后仅接回当前有效等待，按当前版本重核 |

**多题与接回。** 主 Agent 确定本组范围和初始顺序。普通多题按上文的编辑和发送规则接回，暂存过的有效题仍可回看和改答。题目、原事项、作者输入和正式效果各有真实来源。沿现有 `question_wait` / `resume_questions` 与 `origin_ref` 恢复合法等待和草稿，旧问题动作不复活。明确结构化选择可在既有业务事务执行；自由答复如仍需模型解释，不得单凭已收文字关闭其未完成的业务义务。技术字段与事务细节待 P1 定稿，不能从此推断已有实现。

**布局和消费者。** [41](ui/41-workbench-layout.md#底部问答中的创作决策)、[42](ui/42-card-system.md#统一问答中的稿件)、[43](ui/43-structure-panel.md#稍后决定与已定取舍)、[46](ui/46-state-and-feedback.md#决策的等待与恢复) 共用此裁决。保持原档案、阅读模式及合法直接作者维护；候选只提供内容及来源，统一问答是唯一当前作者决定入口。正文已移除独立审稿面板、队列和逐稿暂缓。阅读、对照及引用由会话共享，未发文字与阅读位置由桌面按作品及会话保存。历史真实作者资料和未提交文字不能随代码删除。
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

#### P1 桌面输入与回执契约

2026-12-15 技术设计建议，基线 `09ab8add`，待定稿与原生验证。遵循[统一创作决策问答](#统一创作决策问答)、[运行与答复](contracts/UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)和[逐项事务](contracts/VS-04-adoption-boundary-contract-pack.md#p1-创作版本与整组事务)。以下限定 P1 主线，覆盖旧 §6.3 有未答题即另起请求的路由及 S1 的候选库存消费。保留一个会话、一个运行所有者和现有 Channel。字段按现有语义说明，新增载荷形状尚未冻结。

**一、输入按作者实际操作绑定。** 提交瞬间固定作品、会话、一次提交身份、来源、原话和确实附带的版本。主输入、题内回复、材料编辑各有独立草稿。主输入节点常驻，题目加载、接回提示和后台刷新不卸载输入框，不抢焦点、选区或中文输入法组合。提交只作用于发起控件，Enter 遵循其焦点和组合状态；保留一个停止入口。普通题可自由答，写入题只显示纵向四项，直接编辑在内容原位，讨论回主对话。

| 作者操作 | 复用入口 | 接收和效果 |
|---|---|---|
| 主输入，无活跃创作 | `user_message` | 按当前作品和可写会话接收。若投递期间出现活跃创作，按同一输入身份由会话所有者接续，不能创建第二个并行 Run |
| 主输入，已有活跃创作 | `agent_command/steer` | 与普通消息共用主输入处理语义，附发送时的 run、目标版本及实际材料。新题到达不改变输入来源，不自动绑定题号、关闭题目、重置取舍或替换目标。作者明确回答本组已登记且仍待答的普通创作问题时，主 Agent 可调用 `resolve_author_question` 将这条消息关联到一题或多题（2026-12-16 已接入，补充时保留原题仍有反例）。应用核验成功后保留一条原消息，已回答的题退出等待。主 Agent 明确判断前提消失且应用核验通过的普通问题也退出等待，不显示为作者已答，不替作者点选。主 Agent 据补充可直接推进的普通创作题，经核验后退出等待。尚未展示的题不再展示，已展示的题收起并保留未发草稿，均不显示为作者点选。当前题退出等待后，按原顺序展示下一道待答题。作者在主对话中修改已暂存的普通题答复时，保留原答和当前作答进度，改口原话留在主对话，整组提交后再处理。无关补充保留原题 |
| 点击选项、题内自由答复与整组发送 | `author_action/author_choice` | 普通多题翻页和编辑只保存进度。允许部分作答后发送，组内未答题不产生作者动作。具体载荷待定。保留 `submission_id = turn_id`、来源回合、run、题号、目标版本、真实可用动作及被选选项。服务端核对一致性，不用选项文案、位置或最新题推断。过期动作不挪到新题执行 |
| 修改后确认 | 同一 `author_choice` | 绑定实际底稿与本次编辑内容。进入编辑不发送，提交时一次办理，不再经档案补发采纳。确认原稿与确认编辑稿须能明确区分 |
| 继续讨论 | 同一 `author_choice` | 关闭本题并保留所指手改版，回到主输入，保留已有草稿。无附加文字时不替作者编造一条提问；后续真实发言再交主 Agent 处理。普通查证保留原题的语义独立 |
| 停止、接回 | 原 `cancel`、`resume_questions` | 停止不作答。只接回确有凭据的有效等待，旧题号不复用。已关闭的问题不因重开或查询而重发 |

**单份正文的主输入与确认卡（2026-12-17）。** 编辑当前稿时，主输入显示“随这条消息发送当前手改”，默认选中。取消勾选时不随这次补充发送手改，也不隐式改指原稿。显式引用优先，按引用时的版本和选段发送。主输入的未发文字和题内草稿各自保留。点击“继续讨论”结束原题。当前直接从主输入追问仍保留原题，针对稿件的追问自动结束原题尚未验收。修订同一份待确认稿并请作者裁决时，以完整修订稿换题，原题只供回看。单份连续正文交付后，作者可直接查看、引用和讨论。主对话明确所指、版本和正式写入要求后可直接采用，无需先有确认题。随稿发题或事后补问时，确认动作仍绑定原稿和来源回合。档案保留原稿、依据、对照和重议，不能单独采用、修改后采用或舍弃。仅引用材料讨论不授予写入权。

主输入的两种传输形式只投递一次。服务端按原作用域核重后，在当前会话所有者处确定执行顺序。仅运行状态变化时保留原输入；若旧 Run 已结束，通过原会话自然接续，不把旧授权、动作或材料自动移到其他目标。若确实发生目标分歧，保留原话和来源，只澄清当前动作必需的歧义。只读、切换作品、明确停止和连接未知不当作普通等待。运行中可携带真实底稿和选段，不能只因 runLive 丢弃材料或静默退化成无引用的文字。

**二、按提交时的版本发送。** `UserMessageSubmissionSchema`、Tauri outbox、Channel 与 application 使用同一份提交内容。普通消息和补充共用材料结构。题内动作仅携带该题涉及的编辑。复用原交付身份、来源、范围、只读限制及业务版本，增补所编辑底稿版本与实际提交内容。正文按原范围传文本或片段，结构化对象按稳定条目和字段传修改，不上传整本本机草稿。作者只打开历史稿不改变讨论目标。重发校验覆盖编辑内容与范围，包括同一按钮、同一底稿下的两份不同修改。传输层保留字段，应用核实版本与权限，前端不得提供最终业务效果。

**端到端字段对应（建议）。** 保留既有名称，以下规定含义与校验位置。中文字段说明不代表新增同义 ID。

| 信息 | 传输与消费 |
|---|---|
| 原始投递 | 本机保存 work_id、session_id、turn_id。主输入由顶层 turn_id 传入，题内动作由 payload.submission_id 传入，均绑定 Channel 当前作品和会话。action_id 标识可用操作，不能充当本次提交 ID |
| 原问题与题内动作 | source_turn_ref、target_ref、payload.question_ref、payload.run_id、expected_goal_version 和 action_id 对应同一有效动作。恢复沿 origin_ref 找本地答复，执行使用本次题号。candidate_ref 在旧答题协议中可指选项，不能当作稿件引用。把按钮 label 仅作显示，不把它伪装成作者自由授权 |
| 交付与手改 | 材料沿真实 artifact 引用、来源回合、底稿版本与可选 byte_range 定位；只读范围不扩大。正文复用 edited_content 或按 item_id 关联的 edited_items，结构化内容按其实际可编辑字段绑定。修改后的内容与所指版本必须一起进入本机投递、Channel 解码、答复捕获、重放比较和持久化 |
| 退役范围 | 写入题不走档案的独立 accept、edit、discard 请求。移除收件箱及其计数消费前，先迁移按引用回读、版本对照、手改、重放与正式回执。保留直接管理档案、定位材料和明确暂缓的合法动作，不整删 author_action |

**三、读取与刷新。**

| 事实入口 | 工作台职责 |
|---|---|
| `agent_runtime` 的 snapshot、state、event | 依当前会话、真实 run 与各自序号消费运行状态和临时进度。旧连接和迟到帧不得覆盖当前所有者。流片段不授予稿件身份或写入资格 |
| 当前会话 show 与历史分页 | 同一读取边界提供本页已提交交互、开放问题、实际等待及题目引用所需的版本材料，完整长文可按引用回读，不依赖原稿恰好在当前页。分页只补历史。材料和操作分开，退役 `inbox_pending_adoptions`、`inbox_resolved_adoptions` 与库存计数的 UI 依赖，保留历史原件及正式结果 |
| `session_facts_changed` | 提交后通知刷新，沿用现 Query 的取消、失效和回读；不靠推送拼历史。确认效力按各项实际回执刷新受影响的目录、阅读、档案和已定取舍，主对话和点选都在每次提交后刷新。通用已收通知不得冒充正式变更 |
| Tauri composer 与 outbox | 本机保留未发文字、回复、编辑及待核投递。题内草稿按原题来源接续，编辑按会话和底稿版本隔离。已发送内容独立于发送后继续修改的编辑副本 |

沿用 `open_author_question_turn_results` 与运行中的 `open_question_refs`、目标版本、真实动作求交，服务端提供有效范围和初始顺序，普通多题允许作者在本组内切换当前题。等待引用表达依赖，不能从是否正在推理反推能否作答。当前题资料未齐时只等待该题资料，不显示下一题替位。后台请求中不以全局 `isFetching` 将已就绪的普通输入变成无声空操作。首次连接和切换仍要确定作用域。普通问题进度沿既有规则，创作组按真实取舍呈现，不能用关闭题数或候选数推断。

**四、回执与失联。** 发送时把作品、会话、投递号、客户端提交时间、作者发言与这次所指的对象放进同一条消息。主对话、运行中的补充、题内答复共用这个入口。补充和答复带所属运行及目标版本，答复还带原问题、动作及本次手改。按钮按服务端当前问题和有效选项办理，显示文字取该选项。自由回复和追问保留作者实际输入。提交顺序依服务端记录。匹配的 `received + turn_id` 仅证明接收，`action_status` 区分暂存与已答，创作和正式写入以各自的业务回执为准。

**投递与编辑（2026-12-31 作者确认）。** 桌面先保存原件，主输入及同会话各题的草稿分别记下本次投递号。改字、换引用、切换是否随附手改或编辑所指稿件会解除相应关联。即使改回同一段文字，之后发送仍是新发言。切换阅读位置不改变投递。改选另一项是新操作。即时和迟到回执只结清仍绑定这次投递的内容，保留后续编辑、无关回复和阅读位置。切换会话后仍只结清原会话。拒绝回执只标记原件，不替换内容。

**查回执与重试。** 查原投递只带作品、会话、投递号。已使用的编号不能作为新消息写入。重连等草稿和当前会话就绪后按身份核对未结投递，不限当前历史页，不自动重发。作者再次提交仍关联原投递的草稿时先查回执。已收或已暂存只核销。无法确定、超时或冲突时保留原件，提示作者查看讨论。只有明确未收到且目标仍适用，才从桌面重发原投递。原运行消失不能证明收发结果。消息身份和编辑状态都不靠比对正文或摘要值推断。旧版未送达与新版已生效的提示区分仍由原问题跟进。

**直接调整取舍。** 在对话回执或档案里调整、撤销一项取舍，沿当时所见的条目和修订版本办理。重试先按作品、会话和此次提交号查原结果，已办同时给出现在的效力。明确未收才沿原操作重送，结果仍不明时保留草稿。重新编辑或取消后重新起草使用另一提交号，改回同文也一样。当前编辑与尝试保存在本次打开的工作台，不把该入口等同主对话桌面投递箱。

#### 服务健康与状态归属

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

> **2026-12-19 对账：** 本节是 2026-12-15 统一创作决策之前的旧候选动作契约，保留作历史参考；当前服务端实际允许的动作/选项效果与统一问答边界见 §2.5 的 [统一创作决策问答](#统一创作决策问答) 和 [VS-04 对账边界](contracts/VS-04-adoption-boundary-contract-pack.md#p1-设计对账边界2026-12-19作者逐项确认方向)。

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

**2026-12-20 更新。** 每个作品会话只由当前执行进程接收运行指令。主输入在确认有实时创作运行时发送 `steer`，携带 `run_id` 和 `expected_goal_version`。确认空闲后，新目标走 `user_message`。明确答题走 `author_choice`，绑定题目、来源、目标与版本。桌面发件箱中普通新消息的 `bounded` 标记不授予恢复能力。

会话快照保留历史原文。活跃会话的题单和接回入口只取最近一段创作记录，手动压缩不替换该记录。显示可答问题还需实时运行的题目顺序、身份与目标版本一致。中断后另开目标时，旧问题只供回看。

通道回执用 `run_id` 标识运行，事件用 `run_ref`。实时状态以 §2.6 的订阅为准。历史消息和跨轮重取的回执均不能提供当前操作资格，详见 UA-01 §9.1。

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

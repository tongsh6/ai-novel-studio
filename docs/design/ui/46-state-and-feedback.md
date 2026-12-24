# 46 State and Feedback

> 状态：现役反馈原则与历史 UI 设计合订（2026-12-24 复核）。
> 现役运行协议以 [ADR-0037](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)、[07 工作台 UI 契约](../07-workbench-ui-contract.md) 与 [VS-00L](../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 中的最新作者裁决为准。本文保留历史交互取舍，绝不据历史字段重建已退役流程。
> 现役状态源为同一 Channel 内按 owner/序号投影的 Agent runtime state/event/snapshot；交付、作者问题和正式作品分别来自实际交互及持久化事实。旧独立候选卡、库存、TurnResultViewModel/Projection Hint、Planner/MicroPlan/AgentPlan 及多阶段判断循环的协议已退役。保留透明进展、真实来源、可中断和主动/被动多轮交互等产品目标，而非其旧载体。
>
> 角色：定义工作台和长跑任务的各级反馈状态来源及表现要求。

---

## 1. 语义来源

现役以文首定稿为准；以下为早期设计来源（历史引用，不是运行契约清单）：

- `../05-turn-behavior-and-state-model.md`：核心交互轮次、等待作者状态与恢复路径。
- `../07-workbench-ui-contract.md`：TurnResultViewModel、`ui_cards`、`available_actions`、projection hints。
- `../contracts/VS-03-behavior-lifecycle-contract-pack.md`：clarification / confirmation / recovery lifecycle。
- `../contracts/VS-05-ui-roundtrip-contract-pack.md`：当前 UI card type 与 action roundtrip 边界。
- `../contracts/UA-01-unified-agent-run-loop-contract-pack.md`：AgentRun、AgentEvent、agent_run_state 与 provider execution stream 的作者可见边界。
- `../quality/31-novel-quality-gates.md`：质量检查状态投影。
- `../quality/32-human-approval-policy.md`：审批与人工确认策略。

---

## 2. 不负责范围

- 不自造新的运行状态（如自定义一个不在状态机内的 `semi-paused`）。
- 绝不使用仅靠颜色表达状态的 UI 设计（必须有清晰文字标签或图标）。

---

## 3. 基础交互状态

这些属于即时反馈，对应 Turn State Machine。

- **Loading / Thinking**：等待系统处理。展示明确的 Agent 正在思考的提示。
- **Streaming**：结果逐步返回中。文本应当打字机式平滑输出。
- **AgentRun Activity**：AgentRun 内部 step、observation、provider execution event 的作者安全工作轨迹。它是运行轨迹，不是聊天消息。
- **Waiting User (Clarification/Confirmation required)**：交互挂起，等待用户决策。对话流应当停留在对应的 Card 处，并可能在界面底部输入区给予强提示。

### 3.1 AgentRun 与模型执行流反馈

当作者 turn 进入 AgentRun 后，UI 必须把运行反馈放回同一个对话 turn，而不是另开任务面板。目标体验对齐 Codex Desktop 的对话流：简短状态、可展开 details、作者可随时补充方向，最终结果原地落回同一条 assistant 回复。

1. 作者消息之后立即出现一条 assistant 工作态 turn，先用一句短状态说明正在做什么，例如“正在读取角色档案”“正在生成正文草稿”“正在复核质量”。该工作态必须锚定触发它的作者 turn；即使上一轮 final `TurnResult` 或运行事件迟到，也不得漂移到后续作者消息下方。只有对应 AgentRun 的已提交真实终态才能收起工作态；业务 `TurnResult` 已交付但同 run 仍在维护时，继续展示真实非终态并保留已授权的终止控制。结果内的运行摘要必须来自该交付事务的实际 run，不能从“回应已生成”预测 completed；缺少真实 status 或 phase 时只展示业务内容，不补造运行状态；后续真实终态不得被迟到的 running 摘要重开，下一条普通作者输入不得被已结束的旧 run 误判为 steering。
2. AgentRun 内部 step、observation、provider execution event 只进入该 turn 的可展开 details；不得追加为多条 assistant message。
3. Provider execution stream 在 details 中表现为“模型执行流”：开始、正在接收片段、用量待汇总、完成或失败。展开后可以显示用途、模型事件、运行编号、调用编号、状态、输出类型、结果长度和用量计数等作者安全细节，帮助作者理解执行前因后果；不得显示 provider 原文、raw prompt 或私有 payload。
4. 工作态 turn 可以在 details 前显示一行轻量执行摘要，把已发生的 author-safe event 按真实出现顺序归纳为本轮路径，并汇总模型调用次数、结果长度和用量计数。路径不是固定模板：普通对话可呈现“读取上下文 → 调用模型 → 模型判断 → 系统裁决 → 完成回应”；角色设计可呈现“读取上下文 → 执行创作能力 → 调用写作模型 → 生成待采纳候选 → 完成回应”；章节大纲可呈现“读取上下文 → 调用步骤规划模型 → 制定计划 → 系统裁决 → 规划章节大纲 → 调用写作模型 → 生成大纲候选 → 完成回应”；角色演化可呈现“读取上下文 → 调用步骤规划模型 → 制定计划 → 系统裁决 → 更新角色演化记忆 → 调用写作模型 → 生成角色演化候选 → 完成回应”；正文质量 profile 可呈现“读取上下文 → 制定计划 → 系统裁决 → 执行创作能力 → 调用写作模型 → 调用复核模型 → 质量复核 → 生成待采纳候选 → 完成回应”。该摘要只消费已广播/已恢复的 author-safe events，不重新查询 provider，也不替代完整 timeline。这里的“系统裁决”对应 Orchestrator / gate，不表示模型批准自己的执行；只有真实出现 `provider_progress` 时才显示模型调用节点。
5. 右侧作品档案 / 结构面板不承载 AgentRun activity，不变成 Agent 控制台，也不被运行轨迹挤占。
6. active run 期间，主输入框保持可用，但语义切换为“调整当前请求 / 追加要求”，提交后绑定当前 `run_id` 发送 `agent_command steer`，协议层不得创建第二个 `user_message` / 作者 turn / 新 run；UI 层必须把这条作者补充作为本地作者消息显示在主对话流里，并在其后继续显示同一 active run 的结构工作态。
7. `pause` / `cancel` / `steer` 控件只提交后端授权的 `agent_command`，前端不得自行修改 run 状态。
8. 最终正文、修订稿或候选产物仍通过完成态 `TurnResult` / tentative artifact 出口出现，并原地替换或收束同一个 assistant 工作态 turn；中间 provider chunk 不得直接采纳或覆盖产物。
9. 可见事件只显示作者安全摘要、阶段、进度、预算或风险；不得显示 raw prompt、chain-of-thought、API key、provider 私有 payload 或完整 ToolRequest。

#### 3.1.1 Assistant 工作态 turn

工作态 turn 是 AgentRun 在聊天流中的唯一主呈现。它由三层组成：

| 层级 | 默认可见 | 内容 | 禁止 |
| --- | --- | --- | --- |
| Status line | yes | 一个短动词状态 + 当前目标，例如“正在整理章节上下文” | 不显示内部 module / function / provider prompt |
| Activity details | collapsed | 本轮路径摘要、step 摘要、observation 摘要、provider execution progress、计划/裁决编号、provider run/call refs、预算/用量摘要 | 不显示 chain-of-thought、raw prompt、完整 ToolRequest 或 provider 原文 |
| Result slot | yes when ready | 最终 assistant text、ui_cards、tentative artifact 摘要 | 不让中间 chunk 静默覆盖原稿或修订稿 |

状态推进示例：

```text
作者：帮我重写第三章这一段，让节奏更紧。

assistant 工作态 turn：
  正在读取第三章上下文...
  [展开工作详情]

状态更新：
  正在生成修订草稿...
  已收到模型片段 4 / 用量待汇总

作者在输入框追加：
  保留原来的冷峻语气，别太热血。

同一 turn 更新：
  已收到调整，正在按新方向继续...

最终：
  我给你保留了冷峻语气，并把追击段压短成更密的动作节奏。
  [修订草稿 tentative card]
```

这条链路的关键不是把每个 step 显示出来，而是让作者持续知道“当前请求还活着、正在做什么、可以怎样介入”。

---

## 4. 长跑与产物状态 (Task & Artifact States)

长跑任务和生成产物的状态对应 Task/Artifact State Machine 和 Adoption State。

- **Candidate Presented (候选待选择)**：候选方向或暂态产物生成完毕，使用 `candidate_set` 展示；是否产生采纳由后端 adoption boundary 裁决。
- **Checkpoint (中断点)**：任务执行中遇到阈值限制（预算用尽、关键决策点、严重质量警告等）自动暂停。
  - **UI 必须**：在主区域和上下文栏显著提示。
  - 必须提供清晰的 **Checkpoint 原因**（如：预算超支 / 遇到逻辑冲突）。
  - 必须列出正在 pending 的 artifacts。
  - 必须提供清晰的恢复（Resume）、取消（Cancel）或调整（Branch）动作。
- **Failed / Retry (失败/重试)**：
  - 必须区分失败的性质：是需要作者补充信息的 `ask user`？是需要微调指示的 `correction`？是直接废弃的 `discard`？还是系统级的允许原样 `retry`？
- **Resumed / Completed (已恢复/已完成)**：正常结束。

---

## 5. 风险与警告反馈

系统主动暴露的问题，不可忽视。

- **Budget Warning (预算预警)**：当达到 budget guard 阈值时，触发 `confirmation_request`、`recovery_prompt` 或顶部提示，明确指出剩余可用 budget 份额。
- **Quality Warning (质量预警)**：当触发 Quality Finding 时：
  - 若为致命级：直接进入 Checkpoint 或失败。
  - 若为普通警告：以 `recovery_prompt`、`trace_summary` 或 `confirmation_request` 列出影响范围（例如“第二卷的时间线可能与第三章矛盾”），并提供可选的修正操作入口。

---

## 6. 验收标准约束

1. 本文列出的每个状态都已说明来源于哪个底层的 Contract 字段。
2. 约束视觉表现：不能仅靠颜色区分状态（如红绿灯），必须附带文案。
3. 长跑任务的卡片必须显式包含：进度、预算、当前风险及 Checkpoint 原因。
4. 失败状态的处理必须给作者提供明确的下一步分类（重试/修正/废弃/求助）。
5. 候选“修改后保存”未完成时保留当前弹窗与作者输入；局部与整章正文候选保留每项正文及其原 item 身份，不退化为拼接全文。弹窗提示保存未完成或尚未确认，不以缺少回执断言作品一定未写入；不得自动关闭、自动重发，或把旧对象替换为另一候选重试。另一视图已放弃/采纳目标时，旧操作仍由持久状态复核拒绝。

### 6.1 编辑 Dialog 的目标与输入生命周期

`42` §4.4 的局部与整章正文编辑沿用 Workbench 当前 `editDialog` 与作者动作交付边界。提交、失败和全部输入归同一 Dialog 状态，不保留独立提交布尔值，也不引入第二套产物状态或编辑会话身份。

| 时点 | 当前 Dialog 的行为 | 必须保留的边界 |
| --- | --- | --- |
| 打开 | 从当前可操作候选及其真实 available action 初始化一次；局部与整章正文均按原 item 身份保存各自 body | 不能按标题、列表下标或其他候选补齐缺失绑定；材料/绑定不完整时不降级成平串编辑 |
| 编辑或背景刷新 | 只更新当前项的正文；无关消息、候选刷新或活动事件不覆盖已输入内容 | 原始目标、其余 item 的正文与绑定不变；不在刷新时自动改绑到新版本 |
| 提交 | 捕获当前不可变编辑快照，一次提交整份候选；所有输入和提交按钮进入同一提交状态 | 不逐 item 发多个采纳请求；同一次点击只发一个既有 author_action |
| 提交中 | 禁止取消、Escape、遮罩关闭和从另一入口重开/切换编辑目标；传输 settled 不能提前解锁 | 复用受控 Dialog 的关闭回调与可取消 dismiss 事件；等待实际交付结果，不另设逐项 loading 或后台自动保存 |
| 有效交付 | 仅同一编辑快照消费已通过现有回执边界的实际 accepted（含同义回放），或已持久化完整编辑内容并获得真实 receipt/turn 的 needs_confirmation，才收起 Dialog 转入对应采纳结果或必要确认 | needs_confirmation 不是已保存；确认取消后保留该实际待采纳内容并以新服务端动作来源重开，历史卡/回执不得恢复已结束授权；业务 failed/rejected 不是有效保存交付 |
| 失败或结果未确认 | 保留同一目标的全部正文值，解除该次提交状态，显示可访问提示；由作者核对后决定下一步 | 不自动重发、不恢复旧正文、不移除某个失败 item，也不把提交改成其他目标 |
| 取消后重开 | 非提交中明确取消可关闭并丢弃本次未提交的本地输入；再次打开从当前同目标候选事实重新初始化 | 不假装已保存，不把上次取消的内容带给另一候选；本轮不新增持久草稿缓存 |
| 作品、会话或连接切换 | 沿现有 work/session/connection scope 重置或隔离编辑；异步历史读取实际提交 visible session/turn 时，同时清除旧 Dialog；旧提交继续由既有动作交付 owner 收口 | 迟到成功、失败、duplicate、settled 或失效 scope 的 null 结果都不能触碰新视图的 Dialog 和输入；不能在旧结果回调中猜测新 scope |

同一作品与会话中也必须核对提交时的完整编辑快照，不能只比较 `turn_id`：一轮可有两个不同待采纳候选，作者也可能再次打开同一目标。旧结果不得关闭、清空或给后来打开的 Dialog 标记失败。如果提交前为清除错误而创建新对象，应把实际放入状态的同一对象作为本次提交快照，并以该对象引用检查结果归属；不能继续比较更新前的旧对象。该约束只表达本次提交快照，不新增编辑 session、版本号或持久 ID；跨作品/会话/连接的异步所有权仍只由现 `submitAndDeliverAuthorAction` 负责。

单元验证必须区分真实组件行为与夹具注入：hook 槽位只是既有测试输入方式，不能因某个索引固定就认定身份、取消或重开行为正确。重开、失败保留、提交中拒绝关闭与迟到结果应触发实际产品回调并观察实际状态/提交值；仅静态渲染输入框不构成交互验收。

---

## 7. 状态来源矩阵

> **历史矩阵（协议已退役）**：其中 TurnResultViewModel、candidate_set、独立确认/采纳和旧 action 字段不再作为 UI 接入依据。现役运行与问答直接参见 07 §2.5–2.6、统一交付契约及下方 U3 的单一来源原则；author_question 问答不等于独立候选卡。后端实际有效的问答动作与运行控制不因旧同名概念而删除。

| UI 状态 | canonical 来源字段 | 允许 action | 禁止误用 |
| --- | --- | --- | --- |
| Loading / Thinking | turn phase / status in TurnResultViewModel | none | 不得伪造 running task |
| Streaming | streaming event + current turn ref | none / `cancel_behavior`（若 available action 明确提供） | 不得把 partial text 当 accepted artifact |
| AgentRun Activity | `agent_event` + `agent_run_state` + provider execution event refs | `agent_command` 中后端授权的 pause / cancel / steer | 不得当作 TurnResult；不得放到右侧作品档案面板；不得把内部 step 追加成 assistant message；不得暴露 raw prompt / chain-of-thought |
| Waiting User - Clarification | active behavior clarification + `primary_next_action=answer_clarification` | `answer_clarification`, `revise_candidate`, `cancel_behavior` | 不得绕过 required slot 执行；也不得把 clarification 简化为必填表单 |
| Waiting User - Confirmation | active behavior confirmation + `primary_next_action=confirm_before_execute` | `confirm_before_execute`, `cancel_behavior` | 不得用 adoption 文案表达方向确认 |
| Candidate Presented | `candidate_set` card + candidate available actions | `choose_candidate`, `revise_candidate`, `continue_dialogue` | 不得显示为 authoritative；不得把选择当作采纳 |
| Checkpoint / Recovery | task state / `recovery_prompt` card | `retry_action`, `narrow_scope`, `continue_dialogue`, `cancel_behavior` | 不得在纯 running 中直接分叉 |
| Failed / Retry | turn/task status error 或 projection status failed | `retry_action`, `narrow_scope`, `continue_dialogue` | 不得静默回退成 completed |
| Resumed | task resumes into running through new TurnResultViewModel | none | 不得当作新 task |
| Completed | completed TurnResultViewModel | `open_trace_summary`（若 available action 明确提供） | 不得继续显示 blocking action |
| Budget Warning | budget guard decision / policy summary | `confirm_before_execute`, `cancel_behavior`, `narrow_scope`（按 available action） | 不得只用颜色警示 |
| Quality Warning | `quality_finding.severity` + policy decision | `revise_candidate`, `retry_action`, `narrow_scope`, `confirm_before_execute`（按 available action） | 不得把 `quality_finding.action` 当 `primary_next_action` |
| Projection Stale | `reading_projection_root.status=STALE` | 触发 `intent.REFRESH_READING_PROJECTION` 的入口 | 不得让 UI 自己比较字段猜 stale |

所有状态都必须有中文文案解释，不能只依赖颜色、图标或英文枚举。

Clarification 等待态还必须解释“为什么需要这一步”，并在作者可能不知道答案时提供候选方向或编辑建议。例如：立项、新卷、新章规划不应只提示“请填写核心目标”，而应说明系统可基于上下文先给几种推进方向供作者选择。

**U3 统一来源裁决（2026-12-02）**：运行状态以实际 AgentRunState 为准；过程以同 run AgentEvent 及来源为准；正式交付以每个 TurnResult 和持久化结果为准；作品内容和可执行采纳以当前权威投影及有效动作事实为准。只在作者可以采取实际行动或理解进展时显示结构状态，旧阶段/profile 标签不作为产品流程。无明确计划时显示实际完成活动而不是估算百分比；显式计划显示实际版本/进度，不将计划进度等同目标达成。恢复不重新调用模型，不复制已交付内容或授予历史命令权。

## 8. 对应原型 screen

2026-12-19 核心空间骨架收敛后，早期多子系统阶段的局部状态画板（`46§6-checkpoint-feedback`、`46§7-inline-interaction-states`、`46§9-agentic-loop-reasoning-flow`、`46§9.7-agent-run-control-dock`、`46§9.8-quality-revision-*`、`46§9.9-transcript-compaction-*`、`B85A1–A3`）已退出 `novel-studio.pen`；底部统一创作决策问答与常驻主输入坞的核心空间骨架见 `novel-studio.pen → 41§3-workbench-default (WBd01)`，各局部控件、横幅、行内整理细条与设置弹窗状态直接以本文与 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) 为真源，并由真实 Tauri 窗口截图交付审查。

---

## 9. Agentic Loop 推理流（46§9）

> 历史证据边界（2026-12-24）：ADR-0022/0023/0025 曾 Accepted，但已由 ADR-0037 取代。§9.1–9.6 中的 AgentPlan、plan_drafted/plan_revised、计划游标推进、强制规划叙事和旧正文独立流事件属于旧架构，不是当前实现或验收要求。2026-12-24 核对 apps 与 frontend/src 无上述计划类型/事件生产消费；现役可见进展由真实运行状态及事件提供。保留「不虚构模型思想、无计划不估算进度、可响应作者补充」等原则；未来可见动态计划需在当前统一 Agent 架构下独立审查，尚未授权新实现。§9.7–9.10 的具体交互按最新作者裁决及现役契约核对，不能被旧协议覆盖。

### 9.1 根原则

`46§9-agentic-loop-reasoning-flow` 的根原则是：**UI 只渲染模型原话 + 极薄结构骨架，叙事措辞一律不由 app 写。**

| 内容 | 来源 | UI 责任 |
| --- | --- | --- |
| 状态行 | app enum / run status / phase | 只显示状态 chip、阶段和短结构状态；不得承载模型长叙事 |
| 计划 step 描述 | AgentPlan / PlanStep 中的模型输出描述 | 展示文本；只追加 chip、版本号、状态 |
| 探索发现、评估结论、重规划原因、完成回顾 | 运行中来自 `purpose=author_reasoning` 的 `author_narrative_delta`；完成后来自 `AgentEvent.payload.author_narrative`，且必须绑定 provider output 字节 | 在推理流区域逐条展示，不改写、不补齐；最终 source-bound 事件到达后用结构化事件替换临时流 |
| 授权、工具执行、产物、最终结果 | `gate_decided` / `tool_started` / `tool_completed` / `artifact_created` / `turn_result_ready` / `run_completed` 等结构事件与 final `TurnResult.truthfulness` | 只更新阶段、状态、计数、边界说明和折叠详情；不得伪造模型叙事，也不得要求每个结构步骤都有旧 `exploration_observed` / `evaluation_made` 作者事件 |
| 标签、chip、版本、进度、按钮、折叠入口 | app copy / event_type / status enum | 只表达结构，不写“模型发现/模型认为”的叙述句 |
| 普通 provider run/call ref、chunk、token、phase | provider telemetry | 仅折叠在开发者详情，不进入作者主叙事；**两类例外**：① `author_reasoning` 的作者可见 planning prose delta；② **写作类 Provider 的正文 body 流式增量**（`author_content_delta`，后端 `AuthorProseStream` 从 JSON 流提取 body 文本、`ProviderActivityProjector` 投影）。正文流只在「正文生成中」区域展示正文文本并标注未保存，不展示 JSON 键名/item 元数据/tool arguments；legacy JSON tail 与 native tool-call arguments 仍不得作为作者叙事 |
| 系统维护记录（如较早创作过程已整理） | app 事件事实（author-safe，§9.9） | 只显示整理项数、范围说明与回查入口；不得写成模型叙事，不得出现技术用量（token/百分比/窗口）或内部标识 |

判定标准：任何一句读起来像在描述模型正在想什么、发现了什么、为什么改计划、为什么完成的中文，必须来自 `author_narrative_delta` 或 `author_narrative`，并通过 N-NARR source binding / streamed-prefix 校验。`AgentEvent.summary`、`ProviderEvent.summary`、前端 copy 常量、legacy JSON tail 和未绑定来源的 native tool-call arguments 都不能作为作者叙述来源。原生工具参数中的 `author_narrative` / `author_reasoning` 只有与实际 `ProviderOutput` 原字段逐字绑定并通过 hash / 字节范围校验后，才能以 `provider_output_tool_narrative` 作为叙事来源；不得把本地拼装参数当成模型输出。

ADR-0023 CP2 的 D1-D7 偏离信号不新增专用 UI 语义：UI 继续消费同一 `plan_revised` 事件、`plan_version`、`reason_codes=agentic_deviation:*`、`evaluation_of_last` 和结构事件。D2 质量行动场景可在同一工作态中出现 pending candidate，但 AgentRun 状态必须仍显示等待作者；D4 gate deny/require_confirmation 只显示授权等待/受阻结构事实，不暗示 writer 已执行；D7 确定性缺口可短暂显示工具进度骨架，但没有 `tool_completed`、artifact 或写入事实时不得显示执行完成或候选产出。上述断言由外部 Tauri verifier 从真实页面和事件日志观察，不要求生产 UI 暴露验收专用 hook。

发送后、模型叙事首个 delta 到达前，UI 必须立即显示同一 assistant turn 的结构性工作态骨架（例如状态 chip 与「正在启动」状态行）。这类即时反馈只能表达“请求已进入工作态/准备中/进行中”等枚举状态，不能补写模型发现或推理内容。

如果一个 active AgentRun 已锚在更早的 assistant turn，而作者又在主输入区补充方向，最新作者输入必须先作为本地作者消息留在 transcript 中；其后仍必须显示当前 run 的结构工作态，作为“系统正在处理这次请求”的位置锚点；即使 run 随后进入 completed / failed / cancelled 终态，该位置锚点也必须保留到下一条作者输入或等价的最终回复接管位置。这可以重复结构骨架，但不能重复或伪造模型叙事。该本地作者消息不等价于第二个后端 `user_message` / turn / run，外部验收必须同时证明页面有本地锚点且网络层没有第二个 `user_message`。

这里的“逐字流式”不是完成后一次性渲染卡片：`purpose=author_reasoning` 的 provider chunk 到达时，`author_narrative_delta` 必须沿同一 `agent_event.provider_progress` 实时进入 46§9 推理区；推理区必须消费未压缩的完整 delta 流并持续累积文本，不能先经过“只保留最新 provider chunk”的详情列表压缩。外部验收至少观察到多个 delta frame 推动同一 reasoning 文本增长。最终 source-bound `author_narrative` 只能替换临时流，不能作为首个作者可见过程叙事。

### 9.2 层级结构

> 修订（2026-07-05，用户拍板，见 `tasks/slices/UA01-agentic-loop-streaming-reasoning-card-simplification.md`）：
> 卡片按「页面元素简化、交互不简化」收敛为**三层**——状态行、计划 checklist、流式推理区。
> 原四层中的独立终态区并入状态行状态 chip；7 节点阶段带、三处 hint 说明文案、
> 步骤 kind/status 双文字标签（保留状态符号）、以及「工作详情」折叠区（模型执行流 /
> 模型调用明细 / 事件序列 / 输出摘要 / 回放边界）整体移除；provider 执行取证走
> trace/replay 与持久化 ProviderRun 事实，不再占据对话卡片。计划 `plan_version`
> pill 仅在 version ≥ 2（发生修订）时显示。

同一 assistant 工作态 turn 内展示三层：

1. 状态行：只展示同一 run 的结构状态、状态 chip（含终态）和短枚举文案；不得重复推理区里的 `author_narrative_delta` / `author_narrative`。
2. 计划：显示 `plan_steps`（状态符号 + 模型 step 描述）；发生修订时显示 `plan_version` pill。
3. 推理：运行中先聚合 `author_reasoning` delta 为一条持续增长的模型原文；最终按事件顺序展示 `plan_drafted / plan_revised / exploration_observed / evaluation_made / mission_derived`（写前推理「本章使命」，WR01 / VS-00E §16）等带 source-bound `author_narrative` 的事件，并去重同一 provider run 的临时 delta；`gate_decided` / `tool_started` / `tool_completed` / `artifact_created` / final `turn_result` 等只作为结构事实更新计划状态与状态行。同一段叙事不得再出现在状态行。

最终正文、候选、修订稿仍走既有 `TurnResult` / tentative artifact 出口。

「为什么」弹窗（WR01c）：`trace_summary.chapter_mission` / `planning_mission` 结构化 payload
渲染为独立使命区块（标签+状态+一句使命+必须推进/不得逐条+依据标签）；缺 payload 的旧 trace
回退一句话 statement。replay 加载成功后区块与广播同源（state_trace_refs 持久，不丢行）。

### 9.3 禁止

- 禁止用 `ProviderActivityProjector`、前端 copy 或 `AgentObservation.summary` 拼作者可见过程叙事。
- 禁止把普通 provider telemetry、raw prompt、provider 私有 reasoning / thinking、完整 ToolRequest 或 native tool-call arguments 放入作者主视图；`author_reasoning` 只能透出作者可见 planning prose（2026-10-23 B26 后判断/计划为单调用 auto：content 段可流式透出，native tool arguments 不进作者主视图）。
- 禁止把 legacy 结构 JSON tail 或 native tool-call arguments 里的字段当作作者叙述渲染；这些结构只能驱动 chip、状态、版本、下一步 action 或 developer-only count/name telemetry。
- 禁止为了验收给生产 UI 增加专用 hook；场景验证必须从真实页面与真实事件投影观察。

### 9.4 叙事体裁对齐：Codex 式工作流呈现（2026-07-15 用户拍板）

> 修订注记：用户以 Codex Desktop 工作流截图为参照拍板对齐方向——AI 响应以
> 「意图开场段 → 折叠活动行 → 阶段结论段 → 轻量进度 → 产物卡」的文档流呈现，
> 文案按写作场景重写。本节不推翻 §9.1 根原则与 §9.2 三层收敛：叙事措辞仍归模型
> （体裁靠提示词引导），新增的活动行与进度行是纯结构件（app copy），归 app。

#### 9.4.1 五要素映射

| Codex 要素 | 写作场景等价物 | 数据来源 | 措辞归属 |
|---|---|---|---|
| 意图开场段（目标+顺序+边界承诺，一段连贯第一人称） | 「先看看你现在的角色阵容，再围绕镜像冲突设计反派；生成的候选只作为草稿等你确认，不会直接写进作品档案。」 | 判断/计划单调用 auto 的 content 流式 delta（已落地；结构走同名 native tool arguments，不进作者主视图） | **模型**（提示词体裁约束） |
| 折叠活动行（「运行了多个命令」「正在编辑文件」） | 「查阅作品档案 · 角色 3 · 设定 2」「正在起草角色候选…」「检索前文 · 第 12-14 章」 | `gate_decided` / `tool_started` / `tool_completed` / `artifact_created` 结构事件 + refs 计数 | **app copy**（中性结构动词模板，禁止"模型发现/认为"句式） |
| 阶段结论段（「范围已核清：只改 X…不新增 Y…」） | 「阵容已核清：确认角色 2 名，无既定反派；候选将围绕稽查线设计，本轮只产出待采纳草稿，不触碰已确认设定。」 | `exploration_observed` / `evaluation_made` 的 `author_narrative`（source-bound） | **模型**（提示词体裁：核清了什么/判断是什么/只动哪里） |
| 轻量进度行（「第 1/6 步 · 2 个文件已更 +25-13」） | 「第 2/4 步 · 已交付 1 份草稿 · 约 1,200 字」 | plan cursor / `pending_artifact_refs` / artifact 字数统计 | **app copy** |
| 产物摘要（文件 diff 列表） | 候选卡 / 采纳卡（已有；2026-07-15 已改逐候选内嵌按钮 + 网格铺开） | `TurnResult.ui_cards` / `adoption_state` | 既有契约 |

#### 9.4.2 布局演进（相对 §9.2 三层）

三层语义不变，呈现体裁调整：

1. 状态行：保留（chip + 短枚举），并入进度行（步数 · 已交付稿件 · 字数）。
2. 计划 checklist：保留。
3. 推理区：从「标签 + 短句列表」改为**文档流段落体**——意图开场段与阶段结论段
   按到达顺序成段渲染（模型原文，不改写）；结构事件不再逐条显示，聚合为段落间的
   折叠活动行（同类连续事件合并计数，点击展开仅显示结构事实：动作 + 对象 ref + 计数，
   无叙事）。

#### 9.4.3 提示词体裁约束（实施时进 prompt 资产，非 UI 责任）

- 计划起草（单调用 auto）的 content 开场须包含：本轮目标复述、动作顺序、边界承诺
  （不写入/待确认语义）；计划结构走同名 native tool arguments，不重复作为叙事。
- `exploration_observed` / `evaluation_made` 叙事须为成段结论：已核清事实 + 判断 +
  影响范围（内联关键对象名），不再是单短句。
- 体裁约束只影响措辞组织方式；N-NARR 字节绑定、单调用 auto 协议与 native tool calling 均不变
  （2026-10-23 B26 已移除两段式调用对）。

#### 9.4.4 活动行 copy 草案（实施时进 copy.ts）

> 收紧（2026-07-15 用户确认「文案几乎全部归 AI」后）：活动行只承担**进行中指示**
> （spinner 的文字形态）；动作**完成后的描述让位给模型的阶段结论段**，系统模板
> 不复述已完成动作，只保留计数/单位等骨架词。

| 结构事件 | 文案模板 | 时机边界 |
|---|---|---|
| tool_started（context/roster/readonly 类） | 「正在查阅{对象}…」 | 仅进行中显示；tool_completed 后该行收起，动作结果由模型结论段叙述 |
| tool_started（creative 类） | 「正在起草…」 | 同上；产物事实由候选卡 + 进度行计数表达 |
| artifact_created | 已交付才记录稿件数，计数不作待办提醒 | 纯计数 |
| gate_decided（allow_tool） | 无文案（结构静默） | — |
| gate_decided（require_confirmation） | 状态枚举「等待你的确认」（S3 决策面接管） | 状态词，非叙述 |

#### 9.4.5 红线

- 活动行与进度行是结构件：不得出现任何"模型发现/模型认为/模型打算"句式（§9.1 判定标准不放宽）。
- 意图段/结论段若模型未产出（空叙事），UI 显示结构骨架即可，不得由 copy 补写。
- 本节实施须切独立 slice（提示词资产 + AgentRunDialogueFlow 布局 + copy），
  验收沿用 46§9 场景族并按新体裁校准断言；不新增第二套叙事来源或旁路事件。

### 9.5 文档流化：移除常驻计划面板与卡片容器（2026-07-15 用户拍板）

> 修订注记：用户对照 Codex Desktop 参照后拍板——普通对话的计划 checklist 四行
> 恒定（对话 profile 可用步骤只有四个内部管线阶段且依赖链硬约束，模型起草必然
> 全选），描述的是系统内部管线而非创作动作，并与意图开场段的自然语言重复；
> 运行组的卡片容器感与 Codex 文档流差异大。本节修订 §9.2 层级结构。

1. **计划 checklist 不再常驻显示**。计划的顺序与意图由模型意图开场段（§9.4）
   作为唯一作者可见表达；计划修订由 `plan_revised` 的模型结论段叙事表达。
   `plan_drafted` / `plan_revised` 事件、AgentPlan 契约、trace/replay 均不变——
   移除的只是 UI 常驻面板，不是计划语义。
2. **运行组卡片容器视觉移除**（轨道线/面板边界）。AI 的一次回应就是一段文档流：
   模型叙事段落 → 进行中活动行 → 模型结论段 → 回复正文/产物卡，全部内联于同一
   assistant 消息。
   **同源交付接管（2026-11-17 修订，ADR-0036）**：最终回复交付后，以既有 run 与
   Provider 调用绑定接管同源流式预览；不等整个 run 结束，不用文字比较猜来源。
   不同调用的相同文字、独立过程及取消后未交付的内容仍保留。旧完整段落文本去重退役。
   助手讨论和独立过程叙事用同一只读 Markdown 渲染，标题/强调/列表/引用/表格/代码块
   呈现为结构；保留原始源文，作者输入与小说正文不自动套用。流式空白必须原样传递，
   不完整语法补全仅作用于临时显示。安全/依赖与验收见 [ADR-0036](../adr/ADR-0036-streaming-markdown-presentation.md)。
3. **保留的结构物（极简）**：状态词（进行中/已完成/等待你确认）、轻量进度
   （第 n/m 步 · 已交付 k 份草稿 · 约 x 字）、进行中活动行（§9.4.4 收紧版）、
   暂停/继续/取消控制。均为骨架词，不叙述。
4. **执行中标识必须全程连续**（2026-07-15 用户补充）：run 非终态期间作者必须
   随时可辨"仍在执行"。实现为事实驱动的双层：①非终态常驻脉冲点（状态词行）；
   ②活动行覆盖两类窗口——工具执行窗口（tool_started→tool_completed，
   「正在起草…/正在查阅…」）与 AI 接口调用窗口（provider_started→同 call_ref
   终态，「正在推理…」，含计划结构化/回应生成/模型 thinking 期）。禁止无事实
   依据的静态"思考中"假占位。
   R08 P6（2026-11-30）：外层正文工具执行期间，已收到同次评价器 Provider 的开始/真实增量、且尚无对应终态时，现活动行优先显示「正在复核质量…」；同次 Provider 完结后恢复外层活动或无活动，不代表质量评审已经通过。断线后如果只收到真实增量，可据其身份恢复活动；仅持久业务状态而无活动事实时不猜测阶段。暂停、等待作者、run 终态始终优先；不新增面板或持久事件台账。
4. **验收口径迁移**：`section[aria-label="计划"]` 结构断言废弃；计划事实断言
   迁至事件流（`plan_drafted` 帧 + plan_steps payload）；恢复场景（reload）断言
   迁为"模型叙事段落从持久化事件重建可见"。

### 9.6 判断循环下的呈现（指向 ADR-0025）

判断驱动交互循环（ADR-0025，2026-07-15 Accepted）下本节语义不变，两点明确：
判断①/②的模型叙事即 §9.4/§9.5 的段落体（意图开场段/阶段结论段体裁沿用）；
**真计划恢复步骤/进度显示**——当模型判断需要并制定了计划（plan_drafted 携带
模型起草结构）时，步骤 checklist 与「第 n/m 步」恢复；无计划循环只有叙事段落 +
活动行 + 状态词。探索动作显示活动行「正在查阅…/正在搜索资料…」。

#### 9.7.3 回答提示条信息架构与视觉层级（2026-11-10 作者反馈修订）

> 这段记录保留当时的取舍。现行问答的布局与操作以[决策的等待与恢复](#决策的等待与恢复)为准。

作者在真实等待回答页反馈「UI/UX 好丑」，诊断结论：**不是配色问题，是信息架构与视觉层级问题**。本节冻结回答区的信息架构与视觉规范（实现可分批落地，契约先行）：

1. **单一事实呈现（去重）**：
   - 问题全文只在消息流「创作问题记录」只读卡展示一次（保留「为什么」入口）；
   - 回答操作区（控制坞内）只显示**一行问题摘要**（超过 48 字截断），不重复全文；
   - 「等待中」状态只在一处：控制坞显示等待状态与时长；消息流卡片不得再写「等待你的回答」；顶部全局提示（「1 个任务等待回复」）作为全局状态保留，不得在面板内重复。
2. **按钮三级语义**：
   - 主操作（选择选项 / 自定义回答）为紧凑横向 pill（可换行），一屏只允许一个视觉强调色焦点；
   - 次操作（开始新讨论）为低权重文本链接；
   - 危险操作（放弃此问题 / 终止任务）**不得与主操作并排常驻**：收进「更多」次级入口或走二次确认，红色只在确认动作中出现。
3. **色彩收敛**：等待回答区只保留一个强调色（橙）；浅色底、危险红、强调橙不得同时出现在同一视觉块。
4. **文案规范**（详见 47 §3.4）：状态一句话说清「现在是什么 / 我能做什么」；禁止机器状态词（如「第 N/N 步」）与同一事实的多处重复；异常态（不可回复）必须给明确原因 + 主动作（重新发起/放弃）。
5. **验收**：外部驱动契约不变（回答面板 `role=group aria-label="回答当前问题"`、选项按钮标题为选项文字、问题文本可读）；用 answer-mode 真实页面批次 + 截图人工核对；驱动不得依赖已删除的重复文案。

实现分批：v1（2026-11-10 已提交）完成「摘要一行 / 紧凑 pill / 短文案」；剩余 IA 重排（消息流去重、危险操作收纳、色彩收敛）按本节逐批落地。

> 回答提示条视觉修订（2026-11-10，作者反馈「等待回答态丑」）：等待即回答（§9.7）的回答提示条做**信息去重与层级收敛**——问题全文只在消息流问题卡展示，提示条仅承担操作及必要的短定位标签，不再用问题原文截断作为标签，短问题也不得全文复述；问题全文的唯一展示责任见 §9.7「提问正文唯一所有者」（2026-11-18 修订替代旧 48 字截断规则）；结构化选项从两条全宽灰按钮改为可换行的紧凑次级按钮；长提示文案短化（「也可以直接在下方输入回复。」「输入会作为新讨论。」「当前任务在等待你的回答。」）；异常态（不可回复）保留明确原因 +「重新发起此问题」主操作。单一回答入口与 composer 语义不变，外部驱动契约（回答面板 group/选项按钮标题）不变。

### 9.7 一体化运行工作区（2026-07-24 用户拍板）

active AgentRun 的暂停、继续、终止和自然语言调整入口不得跟随流式文本宽度或消息高度
移动。控制面采用**对话内状态记录 + 固定的一体化任务工作区**：

1. 对话内的 assistant 工作态展示模型叙事和当前语义活动，但不再承载可操作按钮。
   active run 的状态、结构进度统一由固定控制坞显示，避免两处逐字重复
   “状态 · 任务 · 第 n/m 步”；终态结构结果才随对话保留为历史记录。
2. active run 期间，状态、控制和“调整当前任务”输入合并为一张固定工作卡。它位于
   `chatArea` 滚动容器之外，因此流式文字增长、换行和作者滚动历史都不得改变控制位置。
3. 对话消息、固定工作卡和普通输入区共用同一条 `880px` 最大内容轨道；宽屏居中，窄屏
   使用 `16–32px` 自适应页边距，不允许控制面重新铺满整个左侧工作区。
4. 工作卡状态行消费既有 `agent_run_state`、AgentPlan cursor 和 pending artifact refs，显示
   当前状态与轻量进度；展开后只显示 author-safe 运行摘要，不新增 provider console 或
   raw trace。
5. 状态行右侧保留两个稳定槽位（2026-07-28 DS03 修订：`awaiting_author` 撤出裸「继续」）：
   - 主操作槽位在 `running` 显示「暂停」，在 `paused` 显示「继续」，
     `pausing / cancelling` 显示不可重复触发的处理中状态；暂停和继续不得同时出现。
   - `awaiting_author` 是系统缺作者输入的决策点，不显示「继续」；主操作槽位改为
     补充引导文案，唯一恢复路径是输入非空补充后「发送调整」（服务端拒绝裸 resume）。
   - 危险操作显示「终止任务」，与主操作拉开层级；点击后必须说明影响并二次确认。
6. 工作卡输入行必须持续显示“调整当前任务”语义，提交按钮使用「发送调整」。
   空输入时发送按钮必须明确禁用并降为中性灰；暂停且空输入时「继续」是唯一黑色主操作。
   输入补充要求后，「发送调整」升为黑色主操作，「继续」退为描边操作；运行中的暂停和
   终止始终保持次级/危险层级，避免双主操作竞争。`running` 与 `awaiting_author` 的输入
   占位语分开：前者为“输入调整方向，引导当前任务…”，后者为“输入具体补充后发送，
   任务将按新方向继续…”，不得暗示可以“直接继续”。
7. `paused` 状态必须停止 spinner、呼吸点等运行中动效，语义活动改成
   “已暂停，继续后从当前步骤恢复”；顶栏同步显示“1 个任务已暂停”，不得同时出现
   “无任务”或“正在生成”。`completed / cancelled / failed` 终态同样不得残留
   “正在生成/正在执行”等活动行。
8. 「终止任务」仍提交 canonical `agent_command cancel`，只改作者界面语义，不新增状态和
   command。说明文案必须明确：尚未完成的生成停止；已写入作品的内容不删除；待处理候选
   不自动采纳。
9. run 进入 `completed / cancelled / failed` 后任务工作卡立即收起，并恢复普通对话输入；
   对话内终态记录保留。窄宽度下状态、控制和输入允许分行，但操作顺序与语义不变。
   其中普通聊天的 bounded run 若成功完成且没有独立模型过程叙事、计划、待采纳产物、
   正文草稿或 `author_action` 来源，完整 assistant 回复已经是充分终态反馈，可省略
   “已完成 · 创作执行”结构摘要；失败/取消、durable run、作者动作、计划和产物终态
   仍必须保留。

底部操控坞骨架见 `novel-studio.pen → 41§3-workbench-default (WBd01)`（早期 `dxUhh` 独立控制坞帧已退役）。真实验收沿用
`agent-interrupt-safe-point`、`agent-cancel-target-binding` 与
`agent-provider-cancel-honest-boundary`：从固定控制坞操作真实页面，继续证明 command
绑定当前 `run_id`，暂停不请求 ProviderExecution cancel，终止仍走单一取消路径。产品代码
不得增加验收专用 DOM hook。

#### 9.7.1 运行时有效性与恢复面（2026-07-28 DS03 冻结）

历史 `TurnResult.agent_run` 只是可读快照，不授予实时命令权限；控制坞的命令权限
唯一真源是服务端 `agent_run_state` 帧的 `runtime_live` 字段。状态矩阵：

| 状态 | 作者语义 | 主操作 |
|---|---|---|
| `paused` + runtime live | 作者主动暂停，可原地恢复 | 「继续」 |
| `awaiting_author` + runtime live | 缺少作者决策/补充 | 非空输入后「发送调整」；无裸「继续」 |
| bounded runtime dead | 历史任务已失效 | 「重新发起任务」（预填原目标，走新 `user_message`，不向旧 run 发 `agent_command`） |
| durable checkpoint（runtime dead） | 有持久检查点 | 显示“已从检查点恢复，实时控制不可用”；不复用 bounded resume 假象 |
| liveness 未确认（仅历史快照） | 状态确认中 | 全部命令按钮禁用，显示“正在确认任务状态…” |

**R08 2026-11-29 纵向收敛（作者确认）**：主输入、停等坞及问题答复共用现运行资格，实时调整/回答须已确认 live 且有确切正整数目标版本，问题须属于当前版本并保持原问题身份；未知/历史不获得实时权限。普通新讨论仍可显式发起，不把作者待输入内容自动发给未知任务。界面显示的输入模式即实际提交路由（显式结构面板新请求除外）；提交/重传使用同一绑定，缺版本不回填当前值，不保留无提交身份的旧 steer 按钮/路径。控制坞继续使用已存在的暂停/继续/终止/恢复语义，不新增平行状态模型。

命令失败（`not_found` / `awaiting_author_requires_input` / `steer_requires_text` /
`run_scope_mismatch` / `timeout` …）在控制坞内显示**单一**内联 system status（按
run/command/reason 去重，成功后清除），不得追加为 assistant 气泡；`not_found` 同时把
该 run 本地降为 dead。command pending 期间所有提交按钮禁用（防连击）。dead run 不再
计入顶栏“进行中任务”聚合，主输入框恢复普通消息语义。

#### 决策的等待与恢复

**2026-12-23 定稿。** 按 [统一交付和问答](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)，反馈只反映实际交付、实际开放问答、作者决定与正式效果的各自事实，不再有独立候选库存、稿件待采纳催办或卡片动作状态。交稿完成不等于正式写入；确认题失败不冒称在等待；业务拒绝/回执未知保留原件、手改及实际投递，从现对话合法接续，不重发或制造旧采纳入口。冷启动核对同一真实投递与持久效果，已成功写入不重复执行。

**2026-12-15 作者确认的前向目标。** 统一问答只有一个当前决定入口，真实问题、稿件、目标、作者答复及业务结果分别有来源。沿 [07](../07-workbench-ui-contract.md#统一创作决策问答)；旧的逐稿审阅位置与关注生命周期不再承担当前决定。以下语义不要求另建运行状态机。

| 发生什么 | 应用反馈及恢复 |
|---|---|
| 问题正在等待回答 | 问答卡片在主输入框上方，选项自上而下单列。卡片有独立回复框，主输入仍可编辑、发送。提交一处不代发或清空另一处草稿。答复、查证和修改保留本题上下文。停止只结束本轮。问题与中断接回位置均不提供切换任务或新讨论 |
| 选稿期间在主输入框补充其他创作要求 | [当前 Agent 即时处理](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)。仍有效的选稿卡片可继续作答，卡片内未发送的文字保留。作者不必先答题或重发补充 |
| 作者明确暂缓 | 按真实回执保留一项尚待选择的问题；收起、查看、切换版本、未发输入不产生暂缓 |
| 已经明确答复 | 只说明真实已收到/已生效的结果。合法正式采用不再追加确认；收到文本但尚未执行的效果不能显示为已写入 |
| 当前创作依赖暂缓的分歧 | 在统一问答中重提实际影响与必要选择；无关的稍后事项不重复提醒 |
| 运行终止、断连、关窗、跨会话 | 沿现有真实等待/恢复能力与确切来源接回；保留未发文字，当前版本重核。旧问题仅作来源，停止/超时不能冒充回答或暂缓 |
| 作品、稿件或依据已变 / 回执未知 | 先读实际结果，已完成只展示结果；旧资格撤下并说明具体变化，不代发、不自动重复写入；明确的作者决定仍按当前合法范围处理 |

旧审稿手记与恢复流程应在公共输入/材料职责中收敛。未提交手改、实际选段、阅读锚点与作者原话须保全；不把本机阅读位置当成服务端决定，不为无实际消费者的恢复字段保留第二套状态。下方 12-14 的旧实现说明只作查重与迁移输入。
收起、展开和临时查阅保持阅读锚点。输入和手改只在作者明确放弃或已有相应提交凭据时清除，旧回执不得清除后写内容。**正文审阅已接入的恢复范围（2026-12-14）。** 桌面按配置与作品隔离保存本机审稿手记。按会话记上次查看稿、修改底稿及未审位置，按稿保存未发送意见、编辑值、阅读位置及选段。经 Tauri 命令原子替换文件，与投递箱分开，重开不自动发送。真实原件和动作仍由会话查询提供。保存失败明确提示，读取失败不覆盖原文件。已提交编辑只在匹配回执且当前编辑值仍一致时消费。其他普通输入和候选类型的重开保护仍待核。

**P1 的发送与刷新（2026-12-15 设计建议）。** 按 [桌面输入与回执契约](../07-workbench-ui-contract.md#p1-桌面输入与回执契约) 区分主输入、普通题答复及写入题四项操作。题卡加载期间主输入保持挂载，已发送手改与之后的编辑分离。已收、已记录本组取舍、正式入档各自展示真实结果。重连先核本机未结投递，不能因没有在当前页看到回执就重发。下方暂存答复隔离适用于普通题，已确认创作项的讨论接续见 [VS-00C](../contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)。

**问答的中断点（2026-12-14）。** 本机手记按作品、会话和原问题隔离未发草稿。按[整组提交](../07-workbench-ui-contract.md#统一创作决策问答)，答过但尚未整组提交的内容由服务端保存在等待进度中。接回时保留进度并按原题恢复本机草稿。普通多题即使全部填完，只要尚未发送，仍可翻回各道有效题修改。跳过、临时查证和重开不会代发整组答案或登记取舍。若保存后还没收到回执就关窗，重传同一操作只补回保存结果。原事项在别处发生变化时，旧操作不能再跳过、保存或提交，需重新核对。

当前运行仍在，重连使用当前快照。等待或临时查证期间运行中断时，按原目标、题目、剩余等待和试读边界接回。超时释放执行资源，主动停止不冒充回答。作者主动接回后，应用在同一事务关闭旧操作并交付新题号，沿原来源恢复进度和草稿。不重复调用模型或代替作者表态。依据已变时显示旧题、未发意见和「重新核对」，主模型查现行材料后再继续。该机制不恢复正在生成的半段文字。

**题目结束后的本机草稿（2026-12-16）。** 在原问题下展开「本机回答草稿」，可回看和选取题内文字。原选项和影响说明只供对照。接回沿用原题来源，另问新题时保留原来的草稿，不自动带到新题、主输入或模型请求。已结束的问题没有可提交动作。「本机回答草稿」只说明本机有文字，实际答复以提交回执为准。

#### 明确模型问题的回复入口（B26 起，2026-11-04 修订：主输入区接管）

UA-01 §2.2.2 A 产生的 `author_question` 按源问题/run/版本绑定，回复仍消费原 run 的 steer 机制（`author_choice` → `AuthorQuestionService.reply` → `steer_submission`），空白回复必须禁用发送（发送文案“回答并继续”），推荐项不自动发送。

**B91 阶段3现行实现（2026-12-09，实际集成通过、单问题原生链路通过）**：以下 11 月单问题“等待即回答”保留为历史设计，不再作为现役要求。提问与等待分责，实际活跃 Run 可同时交付多个独立问题；只将真实 wait_for_author 所需问题标为需要决定，其余可稍后回答。每题选项与回复框绑定确切问题/版本/动作身份，独立草稿按作品/会话/问题保存，主输入始终承担当前 Run 的整体补充（或无活跃 Run 时新消息），不猜最后一个问题；明确停止及显式新讨论仍可用。多个问题或原题不在当前页时操作区显示必要题目定位；单个可见原题仅短定位，原问题记录不重复写入。已回答/关闭状态来自权威 Interaction，当前可操作资格来自同一 live owner；历史只读、过期拒绝、不自动重派未确认输入。详见 07 §2.6 与 VS-00L §20.8.8。

**等待即回答（2026-11-04 作者拍板，替代旧「未绑定主输入开始新讨论」）**：当存在针对当前 run 的未答 `author_question` 时，**底部主输入区接管为回答模式**：

- 主输入区仅展示当前问题的必要短定位标签与结构化选项，不重复问题全文；作者可点选，也可在输入框自由文本回答。全文归消息流唯一问题记录；
- 输入框发送 = 回答当前问题（`author_choice`，同 run 继续），placeholder 与发送文案明确为回答语义（“回答当前问题…”“回答并继续”）；
- 消息流中的原问题卡片保留为**只读记录**（问题文本 + 已答/已结束状态），不再重复提供第二套回答操作；
- **开始新讨论是显式动作**：主输入区提供明确的“开始新讨论”入口，点击后恢复普通输入语义（新 `user_message` 新 run）；未点击时输入不会被解释为新讨论，也不自动截给列表中最后一个 run；
- 历史问题只读、已回答动作关闭；预算、writer timeout 等非模型问题的控制坞继续遵循下述既有矩阵，不与模型问题混成第二套问题协议。

该设计对齐业界共识（Claude Code `AskUserQuestion` 的“暂停执行 + 单一回答入口”、MCP elicitation 的“明确谁在问/可拒绝”、AG-UI interrupt-resume 的“回答后继续原任务”）：等待用户输入时必须只有一处回答入口，且回答默认延续原任务。

“原等待说明不重复”按唯一持久 `question_ref` 与已答状态验证；审计工作过程可展示原有模型叙事，不把可回看日志误当新问题，也不能用日志文字存在代替真实可答动作。

**提问正文唯一所有者（2026-11-18，B87 真实页面纠偏，实施待验）**：一个成功 `author_question` 在消息流只有一份完整问题正文。消息正文必须按已验证的语义类型互斥选择：结构化问题由现役 `AuthorQuestionRecord` 负责全文 Markdown 与作答状态，普通 assistant 文本由既有普通正文渲染负责；不能先显示通用 `text/assistant_message` 再追加同源问题全文。选择依据是问题身份/类型，不是两段字符串是否相等，不新增文本去重缓存、第二种消息或问题表。

当前成功提问的通用文本与结构化问题是同一来源的投影，不是两次交付；保留 canonical、原始 ProviderOutput、审计事件与历史 interaction，不以删原文消除展示重复。实时、流式收束、重连与只读历史共同遵守该正文责任；已答、取消/关闭仍保留原问题一次，只按真实状态关闭操作。被拒绝的 `ask_author` 不是成功问题；不同 `question_ref` 即使字面相同也分别保留。Why 继续回查真实来源，操作区仍按原 run/版本提供唯一选项/自由回答入口。

底部短定位标签只帮助作者确认回复对象，不能冒充第二个问题全文或新权威；默认可用「回答当前问题」等功能标签，不根据原文长度决定是否重复全文。结构化选项的原标签属于操作语义，仍准确显示，不为计数去重而删改。此约束统一 11 月 10 日视觉修订与 47 §3.4.1，不扩大任务权限。

**R08 UI09（作者确认 2026-11-29）**：消息流正式记录以持久 Interaction.id 及真实 session/work 归属为身份；实时交付/回执与历史 DTO 投影相同持久身份，turn_id/run_id 仅用于业务追溯、动作来源与运行锚定（一个 turn 可能具有不同目标版本的正式结果）。同一持久身份更新同一个消息对象，不同身份即使正文相同也分别显示。作者待提交/已提交未确认消息以现 submission_id 与持久作者记录衔接；本地通知不是正式 Interaction，不得伪造持久身份。恢复和分页不得按文字猜配或吞并，真实历史保持只读。

**方向采纳结果的正文责任**：确定性方向选择的完整结果说明由 `assistant_message` 负责，`result_card` 只表达结果状态标题，不由 producer 再复制同一全文。保留正式结果、采纳决定及 Why 引用；不以文字相等作为全局消息或卡片去重判据，其他承载独立系统事实的结果卡仍照常展示。

独立反例先行：普通文本与长/短/Markdown 问题的完整组合渲染；同源重连/重复事件；不同身份相同文本；已答/取消/只读历史；流式切到成功问题时预览退场；被拒调用不成问题卡；Why 来源与选项/free-text 仍准确绑定。外部页面应复现并消除 `c8-native-16/interleaved-a-waiting.jpg` 的两份全文，不能只用孤立组件存在性测试代签。

#### 9.7.2 Writer timeout 恢复出口（2026-10-21 DS03 post-closure）

当 `awaiting_author` 的真实原因是正文写作调用超时（事件 reason code
`writer_timeout`）时，控制坞按以下约定显示。在 R08 的主 Agent 中，只有本次请求实际开放
`prose_writing`，且中断的响应已返回该工具的唯一名称和调用身份时，才能归因为正文写作。
这次调用的传输失败、实际占用和未交付状态均保留。模型还能选择读取、提问或回复，
只有工具目录或普通连接超时的运行沿通用失败路径处理。

1. assistant 工作回合的活动行必须显示最近一次 `awaiting_author` 事件的 author-safe
   summary（例如“正文写作调用超时（2 次），未生成草稿……”），不得用通用
   “任务正在等待你的确认”覆盖真实失败类别。
2. 控制坞在原有补充引导之外，提供一个明确的缩小范围动作「先写第一场（500 字）」。
   该动作仍提交非空 steer（“先只写当前章第一个场景，500 字以内，写完停下”），
   不新增裸 resume/continue 命令，也不绕过 `awaiting_author` 的输入必填门禁。
3. 该动作只在 runtime live 时可用；dead / unknown 仍按 §9.7.1 状态矩阵处理。
4. 该动作不改变 AgentRun 主架构，也不自动重试 writer；它只是把作者从“不知道该输入
   什么”推进到一个有界、可编辑的下一步。

### 9.8 作者动作触发的单一工作回合（2026-07-24 用户拍板）

质量卡等决策面发起 `author_action` 后，不得同时出现“卡片内无限 loading”“游离的泛化
AI 状态块”“固定控制坞”三套并行反馈。动作、运行和结果按一条可恢复的来源链呈现：

1. **决策面只负责决定**。质量卡展示 findings 选择与“生成修订稿”动作；服务端确认启动
   后折叠为“质量复核：n 项建议 · 修订任务已提交”的可展开摘要，不继续用大面积警告卡或
   spinner 冒充整段运行进度。
2. **动作必须有回执**。`action_result` 返回稳定 `receipt_id`、`run_id`、
   `source_turn_ref`、`source_surface_ref` 与 trigger；对话显示
   “你选择了：按 n 项质量问题生成修订稿”，并明确来源质量卡与目标原稿。它是
   `author_action` 回执，不得伪装成第二条 `user_message`。回执与对应 assistant 工作回合
   必须组成同一来源链，不能被大段垂直留白切散。
3. **一个 run 只有一个 assistant 工作回合**。同一回合原地消费模型叙事、
   `current_activity`、轻量进度与终态 TurnResult；不得再追加一个仅含
   “创作执行 / 当前创作请求进行中”的泛化状态块。活动行只显示一次当前活动。
4. **固定坞只控制同一 run**。控制坞消费与 assistant 工作回合相同的 `run_id`，
   只承担状态、结构进度、暂停/继续/终止与 steering；不得复制模型叙事或活动文案。
5. **来源绑定必须可恢复**。AgentRun 持久 `trigger.kind=author_action` 及动作/来源/
   目标/finding refs；页面刷新后通过活跃 run 状态恢复回执与工作回合锚点，不创建
   第二个作者 turn，也不重新调用 provider。
6. **候选独立且动作有主次**。原稿与修订稿各自显示同构候选操作组：保存为主操作，
   编辑后保存为次操作，放弃为低层级危险操作并二次确认。两者都是独立 tentative
   artifact，生成修订稿不锁定、不覆盖、不自动采纳原稿；若作者先后保存两个版本，
   沿用既有 revision conflict/确认边界。本条独立原稿语义仅适用于原稿仍待处理的候选链；已保存章节或已采纳产物的修订按 `42` §4.4 的真实来源投影普通正文动作，不能沿用“原稿仍待处理”的标签或说明。
7. **失败诚实收束**。run 启动失败不得留下幽灵回执或永久 loading；运行失败时回执保留，
   同一 assistant 工作回合显示失败与恢复建议，控制坞收起。
8. **质量发现必须可核对**。展开态 finding 不能只给抽象结论；必须同时显示原句、句段位置、
   判断理由、影响范围和置信度。形式统计只是候选来源，UI 只展示经过语义确认后的 finding，
   不展示“同句首/同标点”即等于文学问题的机械结论。
9. **修订动作按范围命名**。所选 finding 全为 `local` 时主动作写“局部修订所选问题”；
   最高范围为 `paragraph` 时写“修订相关段落”；存在 `chapter` 时写“按所选问题修订整章”。
   运行中与暂停态的模型叙事必须说明实际范围，不能继续使用泛化的“整篇重写”文案。

运行态公开契约最小形状：

```text
trigger = {
  kind, receipt_id, action_id, action_type,
  source_turn_ref, source_surface_ref,
  target_artifact_ref, quality_finding_refs
}

current_activity = {
  kind, phase, completed_steps, total_steps
}
```

B87 R08：同一主 Agent 可在本轮质量发现后自主续行，已交付的每个版本均是独立待采纳候选；
运行状态以实际 run/当前活动为准，候选卡出现不代表运行完成。原质量卡仍只在其真实 target_ref
及 source_turn_ref 与当前待采纳事实一致且服务端动作开放时提供作者修订操作；已采纳、放弃或
失配的历史质量卡只保留发现，不提供执行按钮。自主修订不产生作者点击回执，不得伪装为另一个
作者请求；作者明确发起修订仍沿既有动作回执和运行交接链。现质量卡和候选布局不增加新的状态面板。

历史四个 `46§9.8-quality-revision-*` Pencil frame 已于 2026-12-19 核心骨架收敛时退役。场景验收必须从真实质量卡
点击开始，证明仅产生一次 `author_action`、零第二条 `user_message`，回执/run/source
绑定一致，刷新后仍恢复到同一 assistant 工作回合，终态后原稿与修订稿可分别决策。

**U3 多次交付的工作回合（2026-12-02）**：将本节“一个 run 一个工作回合”推广到普通作者请求及所有合法作者动作，而不限于质量修订。该 run 的模型叙事和活动只消费一次，按真实时序在正式交付之间展示；每次正式候选有独立身份、来源、内容和当前有效动作。后续质量复核、修订、回复、作者 steer 与恢复不覆盖已正式交付的版本，不为每个 TurnResult 重放完整活动。候选、版本、质量证据与运行终态分别投影；自主修订不产生作者动作回执。对照场景：一个 run 先交付 A、评估、交付 B、最终回复，刷新前后 A/B 可分别阅读和裁决、活动与回复不重复；取消、失败、预算不足和多 run 间无串台，旧授权/旧卡动作不可执行。按现有事件/结果/回执来源绑定，禁止仅按文本相等或时间猜测丢弃独立内容；不增加并行状态面板。

U3-C1 实现判据：复用 UA-01 事件事务提供的 `payload.interaction_id` 及已有持久消息身份，将同一 run 的按序事件划分到对应正式交付及未交付尾段。已交付的活动片段只讲其来源叙事，不重复显示当前 spinner、流式预览、耗时或终态；尾段跟在最后一个正式交付/真实作者调整锚点之后，状态只消费实际 run。分页缺席的交付不将其活动挪给别的候选；无精确边界的历史片段仅按原事实保留一次，不猜测对应关系。正文预览必须按实际生成调用/交付身份去重，旧候选不能吞掉后续新调用的增量。复用当前 DM8gx/ZOwOi 工作流与控制坞，逐纵切补真实桌面视觉证据。

### 9.9 长任务上下文整理记录（2026-11-03 方案 A；2026-11-15 B87 R03 审核修订）

> 状态：作者已拍板方案 A（无感自动整理 + 行内可展开细条）。局部草稿帧已于 2026-12-19 核心骨架收敛时归并至 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) 与真实桌面窗口验证。
> B87 R03 依据长会话作者目标修订计数与原文导航：服务端成功提交的整理事实必须可见，
> 范围或讨论覆盖不能因工具交换为零而消失。底层契约见 VS-00L §16.2/§16.4。

长会话会积累已完成的工具操作、旧工作范围记录和较早的讨论回复。系统在安全点把合法的
较早来源整理为**显式压缩记录**：后续模型请求使用派生摘要，原始消息不被删除或改写，
作者原文、当前工作范围与未完成交互继续保留；作者可见消息流不发生删改。

本节只描述作者可见面；显式压缩的契约、范围与证据边界见 VS-00L §16.2/§16.4。

1. **零操作**：作者不需要点击、设置或理解任何技术概念。主界面不出现整理按钮、百分比、
   进度条或上下文健康度提示；不提供整理开关（运行策略由系统负责）。
2. **可见形态**：整理完成后，当前 assistant 工作回合内出现一行克制的细条：
   「较早的 N 项创作过程已整理」，右侧展开指示。细条属于产生它的工作回合，不迁移到
   后续消息，也不进入固定控制坞。
3. **展开**：点开细条显示内联面板：已完成操作、工作范围记录、讨论回复的真实覆盖数量
   （零项类别省略）、整理原因说明、「原始记录仍然保留，不会被删除或改写」、来源显示名。
   「查看完整记录」按已覆盖来源的真实会话/回合定位既有 Interaction 历史，复用搜索命中的
   around-turn 分页与高亮路径；不能只打开 Why 摘要，也不建立第二份 Transcript 或记录面板。
   路由身份只参与导航，不渲染为文字。面板内联展开，不使用浮层遮挡输入区。
   **历史定位的提交边界（2026-11-18）**：原文页及高亮目标提交到真实 DOM 后，才由现有历史视图执行定位；不能在 HTTP 回调中预估下一帧就一定存在目标。只读历史不参与流式钉底，新到运行事件不得将作者从目标原文拉回底部；作者后续手动滚动不因无关事件反复定位。沿既有会话/回合与高亮状态消费，不新增定位重试器、平行历史或验收属性。
4. **合并与幂等**：同一工作回合内多次整理合并为一条细条，各来源类别分别累加，细条为
   三类别总数。仅范围或仅讨论的整理同样显示；刷新/重连从同一持久事件重建，按事件身份
   去重，不重复、不闪烁、不出现「整理中」占位。仅消费新版结构化覆盖计数，不猜测旧字段。
   **2026-11-17 状态归属裁决**：WebSocket、断线补拉和 HTTP activity 的事件统一进入现有运行事件视图；
   不存入可被业务结果重放整体替换的 TurnResult，不再为 standalone 另存一份事件。加载标记只表示查询状态，
   不能成为事件事实。已完成回应的旧 ACK、刷新快照或同回合再次渲染均不能擦除已提交整理记录；
   当前运行状态由运行状态视图合并，业务交付时的 running 快照不能倒退已确认终态。没有新增可见形态、原型或产品开关。
5. **失败静默**：整理失败不打断创作、不显示错误、不改变消息流。事件构造与持久提交属于
   同一成功边界；任一失败不得单独生效 checkpoint 或广播成功。未知模型调用结果不由 UI
   重发；具体维护准入与失败恢复遵循底层契约。作者可见面只在成功后出现细条。
6. **作者安全**：细条与面板不得出现 `上下文`、`压缩`、`token`、`窗口`、`checkpoint`、
   `canonical`、`ref`、`run`、`compact` 或百分比数字；不承诺「已保存/已采纳/已生效」
   （整理不改变作品事实与授权）。
7. **作用域**：整理可覆盖同一会话中合法的较早来源，细条仍归属实际提交整理的工作回合。
   跨回合原文仍由既有 Interaction 历史呈现；整理摘要不替代原文，也不取得当前授权。
8. **与既有状态的关系**：整理不是新的 run 状态，不进入 §7 状态来源矩阵；不改变
   §9.7 控制坞的两稳定槽位；不与 §6 长跑 Checkpoint 卡片混用。
9. **验收**：外部自动化从真实 Tauri 页面驱动，不增加验收专用 DOM hook/data 属性。
   至少覆盖：超过安全线后细条自动出现（作者无点击）；展开/收起；原文保留文案；
   仅范围/仅讨论且无工具交换时仍显示真实分类计数；「查看完整记录」能分页定位较早原文；
   多次整理合并；刷新/重连后恢复且不重复；窄屏布局；下一真实请求已精简（外部请求体证据）
   而 canonical 原消息仍完整（DB 证据）；失败时页面无打扰。
10. **原型与视觉真源**：主对话流空间位置对应 `novel-studio.pen → 41§3-workbench-default (WBd01)`；行内收起/展开细条样式直接遵循 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md)（早期 `fjkkm` / `AYpEe` / `DM8gx` 局部草稿帧已退役），以真实 Tauri 窗口渲染为准。

### 9.10 模型上下文窗口设置（B85）

高级配置复用既有模型设置弹窗，不增加主工作台压力提示或整理开关。§9.9 的零操作要求继续适用于创作及自动整理，不禁止用户主动进入模型配置。设置内区分当前运行服务实际采用的窗口/来源与同 profile 已保存覆盖；保守默认不称为模型最大能力。窗口事实来源及保存责任见 desktop §6.1。

模型供应商弹窗的编辑状态归一次实际打开的生命周期：关闭即释放未保存草稿、密钥及模型列表，下次打开重新读取真实供应商配置；切换供应商不得沿用上一供应商未保存密钥。加载失败或未取得真实当前选项前不允许试连、取模型列表、保存或编辑窗口覆盖；进行供应商请求期间保持该编辑上下文，不关闭后再让旧请求关闭新弹窗。沿既有 Dialog/Field/Button 等组件，不新建状态库或修改视觉布局。

保存只表示偏好落盘，不表示当前运行服务已更新；release 内嵌 sidecar 明确下次应用启动生效，不自动中断创作；debug 外接 backend 则说明仅保存供桌面 sidecar 下次启动，当前服务不会随此更新。清除覆盖也遵循同一边界，运行事实读取失败显示不可读取，不补假默认。保存未确认时保留编辑内容，并重新读取已保存事实，不自动重发保存；重读失败显示未知，不以旧值断言未写入。取消编辑不写入。浏览器无桌面存储能力时不提供假保存。只有重新读取新服务的真实事实才能更新当前值，不能靠重启按钮或页面刷新清除差异。

视觉契约遵循 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) §4 `Dialog` / `Field` / `Button` 规范（早期独立 `B85A1`–`B85A3` 局部弹窗帧已随核心骨架收敛退役），复用既有模型设置弹窗的字段、主题与页脚。上下文窗口区域以间距和顶部分隔线独立呈现，保存窗口与保存/切换供应商是两个动作；错误及未确认反馈使用错误样式，文案为“保存未确认，编辑内容已保留”，不得宣称原值未变。完整供应商配置继续遵循弹窗滚动与高度约束，字段和页脚均须可达。独立反例与真实桌面/profile/重启验收见 B85，以真实桌面窗口与 release 验收为准。

**本地模型单一服务商入口（2026-12-08，作者反馈）**：模型服务设置的服务商下拉把本机推理后端（Splash、LM Studio、Strata 等）合并为唯一「本地模型」入口，不得并列多个同名「本地模型」；选中「本地模型」后由「本地推理服务」二级字段选择具体后端，并以真实服务名展示。二级切换只更新当前编辑草稿（端点、模型、API Key、模型列表随该后端重置），保存前不改变当前运行服务；跨本机与云端服务商切换遵循同一草稿边界。新增本机后端只扩展本机服务集合，不新增同名服务商条目。

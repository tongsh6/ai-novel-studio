# AU11 · 规划工具的共用约定

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="planning-tools-delivery"></a>

### AU11-2 · 方向、规划和工作设计怎样接到成稿

**四层落实与验收**　从“这本书想写什么”推进到一卷、一章，分别试只讨论和请作者决定。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创按委托选择规划层级，保留无纲直接起稿。 | 无需先填齐上层规划，故事设想不冒充前情。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [01](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344) 查，[02](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1377) 提概况，[03A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#book-outline-instructions)、[03B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#volume-outline-instructions)、[03C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#chapter-outline-instructions) 分层交稿，[04](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591) 只作内部准备。 | 每次只交所要层级，目录合案沿[共同决定](outline-structure.md)，内部设计不发题。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 分开正式规划、目录、正文及作者选中的待改稿。 | 未读完整对象能继续查，读取上层规划不更换下层底稿。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 随稿请求决定与 [23B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation) 补问沿 [确认](confirmation.md#planning-confirmation-check) 联验。 | 试读不催确认，已成题不重交。原件和决定范围一致，未定参数不冒充已开放。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照简介、开放结局、整卷第三项与单场修纲。分别核原件、作者选择、正式读回和下一场取用，保留未能表达的具体分支。

**2026-12-28 复核，实施 todo。** 细化[原步骤](roles.md#authoring-instructions-delivery)。以 [§16 定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#planning-tool-instructions)为设计依据。先沿 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 的同一新会话查实际给过的方向、规则和规划，再看主创是否需要补读。真实作者只想讨论或直接无纲起稿，都不应被迫先建档。

| 谁要什么 | 先接入的现有路径与依赖 | 真实工作台上的判据 |
|---|---|---|
| 03A 全书主线，03B 卷内次序，03C 一章内的戏 | 对照 [OutlineTool](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L15-L86) 的 main_outline、volume_plan、designs 及已读条件。分别接全书开放结局、卷内调整第三项和章内只改一个场景。沿 01 找正式目标，沿 25B 查待改稿及已交手改 | 章节计划、分章序号、实际位置和正文分开。接受某一层不顺带改另外两层。旧版、同名异书及未读完整对象不误写。保留[原可组合的规划与目录](authoring-cases.md#authoring-tool-handoffs) |


按作者的目标打开[作品简介](profile.md)、[全书大纲](book-outline.md)、[卷内分章](volume-outline.md)、[单章安排](chapter-outline.md)或[内部准备与直接起稿](first-draft.md)。

# VS-00M · 模型交互端到端架构与治理契约（B87 / B89 共享设计）

> **完整 JSON 候选审查材料**：[阅读入口](model-interaction/README.md) · [字段规范](model-interaction/01-protocol-spec.md) · [覆盖矩阵](../acceptance/model-interaction-coverage.md)。源包基线为 `f13ff640`；本文件 `04492ea3` 新增的输出通道、tool result envelope、SSE 约束见 [归档差异](model-interaction/integration-notes.md)，仍由 B87 R00/R07/R08 对账。附件入库不改变本文件状态，也不覆盖下文 §6.1。 原候选 Schema、派生样例与旧验证工具通过归档说明中的固定 Git 提交追溯，不再放在现役 schema/fixture 树中。

> **状态：Proposed · 2026-11-13 系统性重审稿（设计已落文档，尚未实施、尚未宣称 Frozen）**。本次作者明确授权彻底审核和修改设计/任务文档，确认**项目未发布、无需历史兼容、要求 clean、禁止不经存在性审查新增实体/设计**。R00 完成 Frozen 契约影响审计与设计决策后再进行正式冻结；不能把本稿直接当现网实现事实。
>
> **设计真源**：本文件只负责“模型请求材料—Provider 往返—系统校验—授权/采纳—审计”的增量契约；[VS-00L](VS-00L-authoring-run-transcript-request-ir-contract-pack.md)（Frozen）、[VS-00I](VS-00I-prompt-prefix-stability-contract-pack.md)、[ADR-0033](../adr/ADR-0033-authoring-run-transcript-request-ir-v3.md)、[ADR-0035](../adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md)、[产品愿景与元原则](../00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板) 高于未经批准的本文件字段草案。与 Frozen 不同处在 §8 单独列出，**先裁决后改**，不偷偷实现。
>
> **实施归属（2026-11-24 前向拆分）**：[B87](../../../tasks/slices/B87-model-interaction-request-projection.md) 保留 R00–R08、R17–R19，负责模型交互基础、相应清理、创作回归与终验；[B89](../../../tasks/slices/B89-author-controlled-execution.md) A01–A08 完整承接原 R09–R16 的能力/风险治理、授权模式、确认、委托、自动采纳与 Smart。两项任务各自维护唯一执行状态与独立完成证据，本文件仍为一处共享设计真源；拆分不启动 B89，也不把待裁决语义改为 Accepted/Frozen。[B86](../../../tasks/slices/B86-structured-model-materials-internal-ref-isolation.md) 的 C9 未完成后果仍在 B87 R06，原失败证据不销账。**不建立第二套 ModelInteraction 持久事实源、Agent loop、Provider adapter 或能力注册表。**

## 1. 产品目标、反目标与优先级

AI Novel Studio 是 **Dialogue-first / Agent-native 的小说创作伙伴**，不是关键词 Router、表单编排器或 Prompt 拼接工厂。作者提出目标，模型自主判断是答复、讨论、取证、创作、修订还是向作者请示；应用提供事实、能力、预算与权威门禁，最后由作品状态和作者授权确定真实效果。

最终评价顺序：
1. **事实正确、无越权、作者主权与正文质量不退化**；再评价成本与延迟。
2. **跨轮语义连续**：模型知道此前承诺、问题、未决目标；不因压缩漏掉最近义务。
3. **来源真实**：Base、作者原话、模型推断、Tool Observation、系统执行结果不冒充彼此。
4. **系统 clean**：没有平行事实源、重复决策器、无消费者实体、旧版运行时兼容、无效抽象。
5. **性能可量化**：简单问答不随轮数携带多份完整 Scope；固定工具/系统前缀继续有效缓存。

反目标：预先用 APP 判完作者意图、按自然语言关键词配发专用 Packet、用模糊摘要代替必要正文、用结构化 JSON 外观冒充上下文优化、用模型文本冒充执行成功、为将来可能性搭框架。

## 2. 系统唯一主链与职责所有权

下述主链表达现役基础及拟建设治理层的职责关系，不宣称所有能力已经实现。模式、长期委托与自动采纳的增量建设归 B89；B87 继续遵守现有身份/作品隔离、对象/版本、预算、确认、作者采纳和真实来源边界，不因批次转出豁免现役缺陷。

```text
真实作者输入（author turn，原文字节）
 → AgentRun（目标/预算/权限/中断/恢复；编排决策）
 → 会话 Canonical Transcript（完整追加、run 执行段、真实工具/校验）
 → application 的请求派生：System + 当前有效 Scope + 必要历史/Checkpoint + 证据
 → 现有 NovelCommon.RequestIR（唯一中立模型交互契约）
 → 三种 wire projection（Chat Completions / Responses / Anthropic）
 → NovelAgent.Provider.Gateway / Adapter 原生请求、流式/终止响应
 → JudgmentProtocol / ToolContract 与 refs/effect/字节验证
 → ExecutionOrchestrator/GateOrder + 作者确认/委托策略 + AdoptionWorkflow
 → 已发生的工具结果/版本事务/DecisionTrace/TurnResult
 → Canonical 追加与 Replay/Why / 真实作者可见展示
```

| 层 / 归属 | 已存在的事实与模块 | 唯一责任；禁止重复 |
|---|---|---|
| 运行与权限事实（domain/application） | `NovelDomain.AgentRun`、`AgentRunBudget`、`ExecutionOrchestrator`、`GateOrder` | run 目标、预算、工具权限、风险与重门；不得由 Prompt 或 Provider 持有权威执行状态 |
| Canonical 历史（application/persistence） | `AuthoringTranscript`、`AuthoringSessionHistory`、`AuthoringCheckpoint`、`TranscriptCompaction`、`AuthoringSessionLog`、`AuthoringReplay` | 会话唯一追加事实，checkpoint 与作用域投影，run 只为执行段；不能引入新 ModelInteraction 表 |
| 模型请求/协议（common/application） | `NovelCommon.RequestIR`、`RequestIR.Projection`、`JudgmentProtocol`、`ContextAssembler`、`AuthoringTaskBuilder` | common 纯契约与 wire，application 组装可信领域事实；不复制工具 Schema，不把写作任务简化成判断器 |
| Provider 传输（agent） | `Gateway`、`AdapterExecution`、三类 adapter、流式归一化 | 原生工具请求、响应、usage/TTFT、有限模式；不得创造领域事实或自我授权 |
| 能力/效果（common+application） | `NovelCommon.CapabilityRegistry`、`NovelApplication.CapabilityRegistry`、`CapabilityRegistryEntry`、`JudgmentToolContract` | 已注册的能力及运行时可用性，已有 application 局部维护能力不得复制为第三目录；业务 effect 与 agent 决策工具分离 |
| 作者可见来源（common/application） | `NovelCommon.AuthorVisible.Text`、`AgentNarrativeSource`、`TurnResultBuilder` | 模型叙事字节不被应用改写；系统事实使用独立明确标注的状态文案 |
| 作者确认/采纳（domain/application/persistence） | `ConfirmationBinding`、`AuthorActionConfirmation`、`AuthorActionAdmission`、`ApprovalAudit`、`AdoptionBoundary`、`AdoptionWorkflow`、`AuthorActionReceiptRepo` | 对象绑定、重新 gate、版本与写入事务、可重试回执；不绕过边界另开“自动采纳写库”服务 |
| 展示/读取 | `WorkspaceChannel`、`WorkspaceChat`、`ReadingProjectionRepo` | 展示真实结果与作品权威阅读投影；不得把模型的显示建议当成已修改章位 |

**分层原则**：`NovelDomain` 不依赖 `NovelCommon`、`NovelApplication` 不反向被 `NovelAgent` 引用；三 wire 与跨应用纯契约归 `novel_common`，IO/决策编排归 application，DB 事务归 persistence。遵守 `AGENTS.md` 与 `scripts/arch_check.exs`；“四层闭环”是观察模型，不是四套新持久对象。

### 2.1 统一主 Agent 架构差距核定与目标方案（2026-12-01）

依据作者已确认的 [愿景 §2.1](../00-vision-and-engineering-roadmap.md) 和 [VS-00L §3.2](VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 前向裁决，本节优先于本 pack 及历史任务中仍按语义阶段切换 System/Task Profile 的实现性描述。目标方向已确认；本节为基于现役源码的迁移设计，具体原生工具参数、接收协议、质量必经约束与独立调用清单尚须在承重纵切面开工前核定。不能把目标写成已实现。

**U3-E 前向 owner 核定（2026-12-03）**：下表是开工历史差额，不作现役目录清单。五类创作专属 Flow、普通查档专属 profile、JudgmentPlan 机械语义推进和旧消息开关已退役。当前 profile registry 仅提供身份与允许工具边界，保留实际 MicroPlan 授权与独立维护/确认职责。required_observations、completion_conditions、pause_conditions、durable_eligible 无现役消费者，run_policy_ref 仅曾被 trace 透传固定值而非真实策略，均退役；新 trace 保留真实 profile_snapshot 的身份/白名单、实际 run/step/decision/observation/工具 refs，恢复、预算与完成沿实际运行事实读取，不增加第二份配置或改写旧审计。当前执行选择、作者来源及预算限制见 07 §2.5，当前状态及证据见 R08。

**U3-E 运行策略 owner 收敛**：旧 `AgentRunPolicy` 只维护重复配置，实际执行门与预算准入不读取它；移除该实体及重复持久列。现役授权以 `AgentRun.authority_scope` 为准，实际额度与累计消费分别归 `AgentRunBudget` 和 run 的 `budget` / `consumed_budget`；恢复以真实持久事实为准。原包冻结字典/旧 ADR 中的 AgentRunPolicy 名称属于历史设计快照，不改写其哈希原件。

**实际差额（HEAD 35f0de0351ad2bc9d8078e103056423a64afc286）**：

| 当前 owner / 证据 | 实际职责与差距 | 前向决定 |
|---|---|---|
| `DialoguePlanningService.plan_agent_run/3`、`submission_profile/1`、`dispatch_judgment/6`、`judgment_switch_payload/6`、`agent_next_step_planner` | 普通作者输入进入 judgment_loop_v1；显式章卡动作已有独立绑定。模型选 execute 后按 capability→profile 映射切换 run.profile_ref、authority_scope、plan/budget_profile 与 routed_profile；部分修订则留在 judgment 的 pending_artifact_request 分支。不是单一主 Agent 消费能力结果后继续选择下一步。 | 收敛现入口、决策/派发、恢复消费者；真实作者操作绑定继续保留。退役把能力选择变成主 Agent 身份/专属流程切换的机制，不以 profile_switch 重命名替代。 |
| `AgentTaskProfileRegistry`（12 个 get 条目，另有未知拒绝）及 `AgenticNextStepPlanner.micro_plan/4` | profile 持有 allowed_tools/required_observations/completion_conditions/run_policy；micro_plan 仍查 profile 授权。其 module doc 已明确原 ADR-0023 next_decision 模型逐步选步退役，当前仅保留计划导航与元数据。 | 不恢复退役的 next_decision 协议；实际授权、风险、预算与必要业务前置沿现权威机制保留，审查真实 profile 消费者，删除语义阶段的重复工具目录与完成条件。合法显式受限任务的权限收窄不能丢失，不默认删除所有 profile 字段。 |
| `AgentRunServer.run_next_step/2`、`start_dynamic_next_step/1`、`execute_dynamic_next_step/3`、`handle_next_step_result/4` | 已有唯一监督/异步执行/中断/恢复、step admission、执行/完成/停等出口；下一步实际来自注入的 next_step_planner。 | reuse/refactor：在该现役循环收敛下一语义行动的来源，不新增 MainAgentServer、AgentLoop、第二 run/session/step 表。保留 B91 的轮/步/传输尝试及真实预算计量。 |
| `ProseDraftingWithQuality.next_step_planner/1`、`plan_for_run`、`mechanical_decision`、`AgenticPlanDraftPlanner` 的 step_catalog；同族 CharacterDesign/CharacterEvolution/PlotOutline/WorldBuilding/ProseRevision/ReadonlyBatch 等 Flow | 按计划与 cursor 机械选择步骤，部分遇偏离或新目标再调用计划修订；正文阶段准备/使命/写作/质量评估具有独立业务消费者。已有自主计划不等于每步根据新反馈自主判断。 | 抽取并复用现合法单次业务动作、材料绑定、专业质量及候选事务；不另造 Flow 框架。迁完消费者后退役按 profile 驱动的机械语义调度，允许业务事务的确定性内部步骤；不能将整套原 Flow 包成一个 tool。 |
| `JudgmentProtocol.profile_system/1`、`RequestIR.Operation.prepare/3`、`SystemEnvelope`、`CreativeProvider.Real.request_ir/1`、`ProseQualityEvaluator`、`ChapterMissionService`、`AgenticPlanDraftPlanner` | 当前协议、专业 role/rule builder 各自构造 System；Operation 继承时替换 system；工具常为角色专用单工具交换。R17 a4a8dd6c0 将旧 notice 重复规则改为阶段替换，解决旧规则重复却未实现新愿景。 | 统一主 System 真源沿现 SystemIdentity/AuthoringSemantics/AuthoringTaskPolicy 与 RequestIR owner 收敛，专业约束归工具/任务契约、必要动态材料和明确能力反馈。主 Agent 中不得按阶段替换 system，也不得把旧完整角色规则逐段搬入 scope。旧 builder 与测试在迁移完成后删除。 |
| 历史实现：`RequestIR.prepare_request/2`、`add_tools/2`、`Tools`、三 wire、`Gateway`、`NativeToolExchange`（2026-12-10：旧 prepare_request 已退役，现行供应入口为 select_supply） | 已支持选择 active tools、tool_choice、保留 canonical 历史定义、原生响应和按原 call_id 拒收回流；专业交换现有局部接收/纠错预算，与 run 层 admission 有真实关系。 | 复用原生调用、schema、资格、反馈和传输能力；业务判断/纠错回到同一主循环与真实预算，不新增第二接收协议或隐藏固定次数重试。不把可选择工具集不变当成统一 System 的必要条件。逐调用查清独立文本操作的消费者后迁移。 |
| `NovelCommon.CapabilityRegistry`、`NovelApplication.CapabilityRegistry`、`JudgmentToolContract`、`Toolbox`、`MicroPlan`、`GateOrder`、`ExecutionOrchestrator` | 已有共享能力目录和 application 维护条目，判断原生工具含 judgment_decision、计划、提问、登记、方向、能力缺口等；当前工具、业务 effect 与实际权限并非同一概念。 | 不新增第三 registry、AgentAction DTO 或第二权限体系。复用现原生工具合同和已有业务效果，收敛控制工具、目录、真实 grants 与执行门间的重复派生；原始参数与真正执行权限分别核定。 |
| `AuthoringTask`、`AuthoringTaskBuilder`、`TurnInteractionService`、`AuthorContentRegistration`、读取/采纳现 owner | 已承载目标、原话、范围、基线、材料、操作效果和输出约束；M08 的候选身份与当前交互关系、M18 作者原文与作品摘录资格、M16 当前版与历史关系仍有实际缺证。 | 保持唯一事实源并沿真实业务 owner 补必要关系。不得依据模型语义自述补权威来源、默认唯一 pending 即目标、或把找到正文的事实升级为可登记历史作者原话。 |
| `AuthoringTranscript/AuthoringSessionLog`、`TurnResultBuilder`、`InteractionLifecycle`、`WorkspaceChannel`、`WorkspaceChat`/现状态投影 | 已建立会话级追加历史、真实交付与候选/采纳状态；仍有按旧 profile/阶段派生的过程显示、计划进度和历史恢复消费者。 | 保留 canonical 与正式结果、持久回执及现 Tauri 入口，迁移到真实目标、行动与交付事实；先核 UI 实际消费者，不新增面向验收的 UI hook，不因改 System 扩大视觉改版。 |

**真实请求基线**：原 V2 证据 `artifacts/model-contracts/b27-cp4-hardening/splash-20261113/`。按实际请求 messages[0] 的 system 字节 SHA256 与原生响应 tool 名归组，M01r2 3 次/1段、M02 1/1、M08r2 6/3、M16r1 9/5（另 1 独立 chapter_summary）、M18r1 8/2；五案 27 次主链 + 1 独立辅助，非 System 历史连续追加，跨角色前缀红灯符合旧实现事实。M08/M16/M18 的主链分别有 2/4/1 次 System 改变；这不是历史内容篡改，但在新目标下为应整改差额，不调整 L4 代签。M16 辅助调用仍须独立来源/结果核账，M18 拒收违规自报不等于越界正式执行。旧语义失败、技术锚点整改和 28 次调用的原始日志/分母均保留。此处的分组只用于审计，不为生产引入角色 hash 分派机制。

**目标交互与权责**（概念路径，不是新增 DTO/流程表）：

1. 同一 session canonical 供应真实作者原话、未满足目标、当前交互对象关系和最小事实。主 System 只由统一协作规则与真实版本构成；目标/坐标/授权/工具开放集/预算/能力任务及材料随 Scope 与实际反馈变化。目标版本变化由已有作者输入或合法调整流程产生，不因模型换能力自动改目标。
2. 主 Agent 以同一 System 读取当前历史，根据需要直接回复、提出原生只读调用、规划/调整计划、提问、提出候选/修订或表达其他现有合法效果。计划是可以显式管理的任务组织方式，不是下一步机械分派的独立真源。真实能力开放由当前权限/对象/版本及已注册工具契约共同派生；不能凭阶段名增加权限。
3. 原生接收按真实 call_id 对消息、参数、schema、来源资格和业务 effect 校验。已拒收提议、已接收但尚未授权的动作、已执行结果、正式交付与作者采纳分别留证；可修正反馈作为真实工具/校验结果进入同一主循环，不伪造作者消息，不通过另一角色重新理解作者目标。多工具响应遵从现原生组完整性与合法组合；独立可并行动作须实际获权，不将整个组默认执行。
4. 应用执行已绑定单项能力，复用现 AgentNextStepDecision/MicroPlan/AuthoringTask 和真实 Gate、预算、事务、Artifact/Adoption 等机制；不得为了保留旧类型而制造第二决策。确定性的内容操作由应用完成，生成文本仍来自实际 Provider 或合法原字节；默认优先让主 Agent 用现候选输出合同直接提出产物，避免 Judgment execute 再强制 Writer 重释目标。专业模型是否值得独立执行需要实际效果/成本与独立职责证据；若保留，应有明确输入、结果、真实来源、预算和调用归属并向主 Agent 回流，不接管主目标。质量要求不可因取消角色链而消失：业务必须的质量/权限/来源门继续强制，是否需要独立评审调用及何时修订按现契约和真实结果核定，禁止重复评审刷分。
5. 主 Agent 在真实结果后继续判断未满足义务，或以已交付证据收束、停等、报告缺口；真实明确的机械完成、预算耗尽、取消、阻塞可由应用裁决，但不能把 cursor 耗尽、一次模型正常返回或已生成未采纳候选冒充全部目标完成。可以一次调用结束简单问题，不要求所有任务规划、使命、写作、评估都走一遍。
6. TurnResult/AgentEvent/AgentRunState/Session Snapshot 分别消费正式结果、真实过程、运行权威、历史恢复。作者可以选择/指代/调整目标对象，已有候选不默认成为焦点；系统不要求每次都问作者，也不把 UI 选择、历史存在、标题相似等同于授权。模型语义判断错误仍可能发生；应用保证可判定的不变量，不建第二意图模型或特例词表。

**U3 产品交互边界（2026-12-02，作者确认）**：主 Agent 与 UI 共同服从作者目标及 [07 §2.5](../07-workbench-ui-contract.md#25-统一主-agent-产品交互2026-12-02作者确认-u3)，而非互相兼容旧实现。新目标、当前目标调整、问题回答、确定性作者动作各保留真实来源、授权、身份与回执；浏览/引用/修改授权分离。UI 快捷入口不能指示内部 profile 或强制规划；应用也不得为维持旧控件建立语义适配层。每个 run 的正式交付与活动序列保持可独立取证，作者能控制并审阅多个候选。现有合法工具、业务效果、独立质量/辅助调用与持久证据保留；逐真实消费者迁移/退役，具体协议字段经实际用途审计，不先造平行 contract。R08 U3 内部阶段及真实 Tauri 验收见原任务。

**目标不变量与反例（实施前独立定义）**：同一主 Agent 与固定规则版本的多步 HTTP system 字节一致；跨轮合法 goal version 增量、工具选择、状态/材料更新不触发主身份改变，显式压缩只按当前合法覆盖契约；独立辅助不混入主链且所有 ProviderCall/Run/usage/结果可逐次归属。充分事实直接回答、读后自选第二读口、原生调用拒收后按原目标纠正、简单设定候选直接提出、规划/正文/评估按需组合、作者在过程中换目标/暂停/取消/恢复均是正例。对照反例：同一任务换 System 或移动整段旧角色指令、固定计划必须走完、仅历史候选唯一即强制选它、原文登记走生成改写、拒收提议算成功、工具或历史消息丢失、越权写入/虚假采纳、预算与回执错归、恢复后重复执行。验收须同时对原生三 wire、现真实 Tauri 交付及 V1/V2 有效业务义务取证；不能把一个简单案例、旧同角色 PASS、stub 或缓存指标当整体证明。

**适度工程边界**：不建新 Agent/会话/状态/能力目录/持久交互实体，不恢复 ADR-0023 或旧续行协议，不把模型决策交给自然语言规则，不全面提前 B89/B90/B91/B92/B93。允许同一现有 owner 内部重构，逐批删除失效实现与专属验收；新类型/工具/字段若确有语义缺口，须逐一存在性审计、列第一个真实消费者再冻结。独立摘要补做/压缩/盘点/审读等实际辅助任务分别核真实消费者及独立业务价值，不预先一刀切删除。迁移须保留真实作者内容与可回放历史，不为旧运行协议留产品兼容双轨。详细实施顺序和验收准入维护于 [R08](../../../tasks/slices/B87-model-interaction-request-projection/R08.md)，状态仍由 B87 总计划唯一持有。

### 2.2 统一 Agent 首个只读纵切面：协议和权限收敛（实施前核定）

- **现役可复用协议**：`JudgmentToolContract.tools(:judgment)` 已有原生直接答复（无 tool）、`judgment_decision.explore`、`agent_plan_draft`、`ask_author`、原文登记与缺口出口；`JudgmentProtocol.decode/3` 按整个真实响应先验，`DialoguePlanningService.execute_judgment_exploration` 经现预算准入与 `ExplorationService` 读取，再用原 call_id 追加真实观察，返回同一 `judgment_loop_next_step`。只读计划已有 `ExplorationPolicy.validate_inline_plan/2` 与 `execute_planned_explorations`，不是缺少循环。U1 不为工具命名或所谓 native 外观而改写这套已成立的读口和回执身份；实际证明语义分派有重复才重构。后续创作能力不得以 execute→profile→Writer 强制串行替代主 Agent。
- **首个角色路由退役候选已证实**：`work_archive_read` 仅从普通会话 Judgment capability→`readonly_batch_context_v1` 路由；`ReadonlyBatchContext.readonly_items` 固定 profile/characters/rules/stats 四类，`read_result` 只保留 count/status，最终机械汇总，不把档案内容交还同一模型以继续判断。现 `ExplorationService.catalog` 的 `archive_read` 明确覆盖同四面及更多目录/详情/分页，复用同 `WorkArchiveService` 真实读口；已具备多次按需读取/只读计划。因此目标是退役固定四读后自动完成的独立语义 profile，而非删掉作者的档案查询能力。迁移前须逐项对照现真实 read facet 字节、空/失败/分页/权限、只读计划工具预算与作者界面效果，尤其 22 个含旧名的代码/测试/脚本资产中的实际消费者与仅夹具身份；替换适用业务义务，删除仅证明旧路由或机械计数的断言，禁止让旧 profile 与新读取能力并存为两条等价运行路径。显式审读/盘点不是普通查档；`ledger_reconciliation` 的真实业务职责单独保留，不因注释引用旧 profile 删除。
- **固定 System 字节的独立缺陷**：V2 五案初次 Judgment 请求的 system SHA256 实为两种（M08 `6674c16cf565...`，其它 `81eefa75c135...`），只差 `AuthoringTaskPolicy.judgment_definitions/1` 内 JSON object 的字段序；解析该段 JSON 后按 key 排序得到五案相同全文。对象值、列表顺序、能力效果与权限均相同。当前 `Jason.encode!` 对 map 遍历顺序不提供稳定字节保证；固定定义的实际唯一消费者为 `JudgmentProtocol.judgment_base_text`。本轮仅在现固定定义渲染责任处使用已安装 Jason 的 OrderedObject、按实际 JSON 字段名确定性排序对象键，保持数组顺序和所有原值，拒绝重复 JSON 键；不新建全局 canonicalizer、不更改其它 wire/历史、不过滤角色差异、不固定业务数据或重新定义缓存算法。先用真实目录独立断言 JSON object 键序与解码语义；对不同请求/同内容 System 三种 wire 使用现有 projector 测量。目录后续如无消费者仍删除该入口及对应测试，不能因本次修复要求保留旧职责。该修复是统一主 System 的可独立验证前置，不等于统一主 Agent 已完成。
- **质量与辅助任务边界**：现 `CreativeProvider.Real` 单独组织候选原生 `submit_tentative_artifact` 并接收字节/refs，`CreativeToolAdapter` 将合法 provider 原值物化为现 ToolResult；`ProseDraftingWithQuality` 专业 Flow 负责真实写作与质量交付，不可直接将整个 flow 改名为工具。下一步需对照 `AuthoringTask` / `ToolOutputContract` 与现采纳/复核消费者完成同一主 Agent 提交候选的业务契约，保留实际 I1 原字节、I2/I3、质量复核和作者授权。独立 `Operation.text_operation/1` 的 chapter summary/compaction/fact inventory/planner 实际生产入口分别核归属；其中摘要维护的 source_ref/真实结果已在 V2 观察到，不能将它强行混入主 System。其它是否仍有独立价值以及质量何时必经尚未冻结，不先改产品职责。
- **本轮明确范围**：固定定义字节反例与现 owner 纯投影修复，先不切换 profile/flow、不改可用工具或授权、未确认前不扩大到全仓动态序列化，也不启动模型或真实桌面复跑。下一纵切面按上文只读路由的全部现役消费者迁移，先验同一 System/目标、连续工具回流、独立直接答复、零未经授权写入、真实缺口与停等；V1/V2 的语义义务仍按 R08 保留。

**U1-A 普通作品档案查询迁移裁决（2026-12-01）**：现 `WorkArchiveService.read/2` 对 profile/stats 供应真实摘要，characters 供应有版本的真实目录，rules 按真实记忆来源分页；`ExplorationService.run/4` 投影真实观察。普通档案查询统一由现主判断循环直接选择一个或多个 archive_read，独立读组可复用原只读计划及原子预算准入；不强制四读、不以 count/status 替代材料、不预支续页、不新建查询工具。删除仅作语义跳转的 work_archive_read/readonly_batch_context_v1/ReadonlyBatchContext 及其固定计划、入场额度、目录、UI 标签、已失去消费者的 fixture/测试入口；显式全书审读和其它能力不动。保留通用资源、会话、事件、交付与错误边界，迁移使用该 profile 作为无关身份的测试到实际现役合同。原历史证据及冻结场景输入保持，当前生产目录不复活旧名字。独立验收：真实普通作者输入、可用工具范围内 4 个档案面按需读取（或更少），每次实际读取才计数，真实观察回到同一 run、goal、System，后续回复引用实际材料；零候选/零采纳/零 canon 写；空目录、失败、部分及预算耗尽不冒充完成。旧 capability 不再供应/授权，不能通过旧名进入另一流程；固定四槽专属测试退役，其通用已授权动作与预算、拒收、恢复义务沿现主循环/原子组准入验证，不改历史失败。此次不提前改其它语义 profile 或完整主 Agent 的专业生成合同。

**U1-B 原生独立读取组裁决（2026-12-01，实施前）**：U1-A 两次实模均出现模型提出多个合法独立 archive_read 而被旧单调用约束整组拒收（3/2个提议），继而串行重提。统一主 Agent 的下一步可以是一次模型响应提出的有序独立读取组，而不是每读取一项都再问模型或构造虚假计划。现 `JudgmentToolContract` 的组合规则与 `JudgmentProtocol` 是唯一当前接收 owner；在 judgment 响应中允许非空全组均为现 `judgment_decision.explore`（一项也是同一路径），非空 content、混入其他控制/执行/计划/提问、非法参数或任一无资格的调用仍整组拒收，不执行任何成员。复用现 AgentNarrativeSource 的真实 ProviderOutput 绑定，按原生组顺序/数量/实际 id/name/原参数字节逐项核对，单控制调用唯一性保持，不新增响应协议/外部 tool/Plan。内部现 judgment 归一化只保留一个有序读取请求集，每项绑定现 canonical call_id；没有虚假主调用或合并掉叶子。`ExplorationPolicy.validate_requests` 仍对整组按本次实际 Scope/可见观察校验，续页只认当前已资格化坐标，不能使用同组预计读取结果预支后续页；现单一续页授权口径保持，组中先完成的页保留自己的覆盖/缺口，不将后续页未读声明为全文。应用执行前复用 `AgentRunBudget.admit_tools` 一次原子准入真实 call refs；额度不足零执行，绝不部分准入。已准入组按原顺序调用现 `ExplorationService`（首窗不引入并发调度），每项真实成功/失败各一个现 AgentObservation 与同一原生 call_id 的工具结果；不把个别失败变成全组成功，也不因个别读失败丢弃其它实读材料。预算反馈以全组真实准入消耗为准，只有实际当前最后观察决定现续页资格；全组闭合后才发下一主请求，同一 System/run/goal，原始响应与未压缩历史保留；错误拒收/停等沿已有反馈和真实运行预算，不加重试层或无限循环。三种 wire 复用现 RequestIR 原生组能力，无新持久结构或读工具。

独立正反例：2–4个独立只读请求只需一次模型提议，逐 call_id 真实对应且下一主请求完整供应，失败叶明确 unavailable 而其它成功保留；整组超当前额度、未知工具、无资格续页、混合写/计划/问答、附带作者正文、原响应参数/数量/顺序篡改均不能执行；保持单操作及原同源来源/预算/历史恢复规则。先确定性实际 AgentRun/隔离 DB、原生三 wire 与全量回归，再安排适格 Tauri 证据；模型未提出组不是组执行通过证据，不同因复跑刷分。不提前全面重构写入组、B91 调度或所有续页坐标。本轮任务范围及结果见 R08。

**U2-A 创作候选接收与物化解耦裁决（2026-12-01，实施前）**：当前 `CreativeProvider.Real` 的 request_ir/NativeToolExchange/parse_native_result 同时承担专业请求构造、实际调用和候选接收；实际接收只依赖原生 response、现已绑定 CreativeRequest（含 AuthoringTask、tool_name、artifact_type）和该次真正发送的 RequestIR，不依赖角色 System 或再调用模型。现 `NovelCommon.Contracts.CreativeProviderResult` 是该接收结果的唯一实体，`ToolOutputContract` 已有原生 schema/条目/采纳单元规则，`CreativeSelfReport`、`RequestIR.validate_used_refs` 已拥有自报和真实材料资格。将原接收与同源 feedback 移入现 CreativeProviderResult，原 Real 的 native exchange 改为实际消费同一纯接收口，删除旧副本；不新建 CandidateReceiver、协议、表、工具或 Provider 替身。不改变既有专业调用的生成请求和业务效果。接收口要求当前实际请求具备该原生工具，单个具名 submit_tentative_artifact、无附加 content，按绑定任务的原 schema 校验原参数后归一化；保留原 item/body/rationale、provider_call_ref、companion scope、全部引用独立错误，不把非法项/引用过滤后通过。该纯口不授予执行/采纳资格，不证明调用方提供的请求或 ProviderOutput 身份；实际调用方仍须沿 NativeToolExchange 或主 Judgment 的现真实响应绑定及预算门，并以真实 physical request 而非事后构造的 scope 核 used refs。保留 I1/N-NARR 等现来源门。

**第一批可执行验收**：不用任何 Provider 或 Writer 请求构造，在合法主 System 的实际 RequestIR 上直接接收真实形状的单个候选，保持正文与来源标识；错工具/未开放工具/多调用/content/字段非法、来源越界、伴随产物不适格均拒绝，保留原有错误语义与独立聚合。当前 Real 全部已有消费者必须继续通过同一接收；现 adapter/ToolResult 的物化与 application 校验职责不复制，后续直接提交路径接入时沿原 owner 收敛其输入，不使用伪造 provider 回调。当前 `RequestIR.add_tools/2` 按名去重，现候选 schema 又按任务类型变动；直接主 Agent 工具的稳定类型/效果/目标选择与真实 active schema 仍需在下一承重纵切面统一核定，不能以新旧同名不同 schema 偷渡或将旧 role 文案搬入 scope。先完成纯接收 seam，再迁移世界设定普通创建的主入口、现 Gate/任务/物化与采纳以及全部旧 profile 消费者；本窗不宣称已实现主 Agent 直接提交、不发布或保留最终双轨、不提前修改修订/原文登记/正文质量或辅助任务。

**U2-B 世界设定直接提交契约（2026-12-01）**：主 Agent 原生工具以现有能力名称 `world_building` 表达创建候选，按现 ToolOutputContract 的五类 world artifact_type 明确区分类型；稳定 schema 从已有类型/条目合同派生，不按当前目标或任务更换同名定义，也不复制产物规则。旧专业生成使用的 `submit_tentative_artifact` 是既有输出通道，不是目标主 Agent 的能力目录；已迁移的普通创建入口不得通过旧 execute→world profile→Writer 接管。先冻结稳定的 native spec 与共同接收口，原始类型必须等于真实绑定任务，原始参数全组保持、不改名/删字段后伪造响应、不得把候选变成采纳/原文登记/修订。真实 active request 的开放集及 schema 先验证，再按现绑定任务的精确 schema、同源 ProviderOutput、可用材料资格核对；现 AuthoringTask/ToolRequest/Gate/ToolResult/ArtifactAssembler/TurnResult/采纳事务继续唯一。旧跨能力计划、显式 profile 及候选修订的实际消费者迁移须单独核实，不因普通创建的协议切面假定已经退役；不新增兼容 fallback。第一实施窗先核真实定义冲突和接收/物化所需合同，未完成生产主循环接入不得声称 Writer 已退役或验收通过。

**U2-B 普通世界设定创建的实际执行接线（实施前）**：在现主判断循环按真实 run grant 与剩余工具预算选择稳定 `world_building`；原生单候选与实际 ProviderOutput、实际发出的 RequestIR 及当前作者目标/作品绑定后，复用现 AuthoringTaskBuilder、CreativeProviderResult 校验。只从实际已供应 Base/Observation 派生材料资格，不在接收后再装配未发送的事实、另起 Writer 或伪造响应。合格提议不是批准；同一执行 task 内构造现 AgentNextStepDecision/MicroPlan，经过现 Orchestrator、AuthorizedToolExecutor、Toolbox、ToolAdapterRegistry 的真实 grant 和工具准入，现 CreativeToolAdapter 消费该次已发生响应，复用唯一 ToolResult 物化、ArtifactAssembler 与 TurnResult/持久化采纳链。实际响应与发送 IR 只在本次调用本地传递，不新增持久实体或放入作者可见 payload；回执使用包含真实原生调用的 canonical 会话段，成功/拒绝均闭合原 call_id。原模型调用归属同一主 Agent，工具物化不重复计 Provider；原生单候选足够本次目标时正式交付，不强制再次生成或固定汇总。普通 execute→world profile 的旧路由须删除、旧 schema 入口不得作为回退；仍有现消费者的复杂跨能力计划及修订暂按 U3 迁移，不误删合法能力。独立正例真实隔离库 AgentRun（确定性 Provider 输出）：普通作者消息、一次世界候选原生响应、单一真实工具准入、未采纳原字节交付、无额外模型请求/身份切换；反例未授权、来源不符、错类型/修订/登记或旧 execute 路由不执行。通过现主链后冻结真实原生桌面验收。

**U2-C M08 对象关系前向裁决（2026-12-01）**：作者确认继续已有候选局部修订纵切面。旧 V2 M08r2 原生记录显示先前作者/回复由 seed 写入 interactions，未建立其独立 canonical run segment；首次请求仅当前4消息，scope pending as_m08 与 prior recent_result 缺 source_turn_ref 关联且缺目标章，模型随后读取并修订了已采纳章而非候选。不能据此断言实际产品跨轮 canonical 恢复失效；原失败不销账。当前产品 `WorkSessionRepo.adoption_state` 已持有真实交付 turn、artifact/type/status/目标章/来源结果；`TurnInteractionService.context_payload` 与 `ExplorationService` 各自摘要，前者丢交付 turn、两者丢目标章。沿现投影 owner 收敛单一候选定位摘要，保留真实 source_turn_ref（正式交付轮，不是作者原话或注册来源）、target_chapter_ref、content_source_ref、revision_of、当前状态与可用操作；同章的 pending 与 canon、多个候选分别可定位，使用已有 author_inputs.handling.result_turn_refs/recent_results.run_ref 和 canonical 历史关联，不创造 focus 字段/第二消息源，不把最新或唯一 pending 强行绑定为当前目标，不补造缺失的来源。目录仍只供定位，正文需现 session_adoptions 详情，未知字段保留未知。后续基于真实先前生产 run 而非仅 seed interaction 的适格前态，验证当前作者明确/可消歧指代、选择已有真实候选、局部范围与版本绑定、其余字节不动、无 canon 写入且原候选保留；M06 同句多义及作者明确换到已采纳章为对照。沿现 PendingArtifactWorkflow/AuthoringTask/ChapterRevisionScope 和真实调用源核定局部修订能力直接提交；本窗先实现已证的对象关系投影差额，不把结构事实修复冒充模型已理解或 U2-C 完成。

**跨轮对象与授权的统一证据判据（2026-12-01，M08 真前序 RED 后重审）**：对象定位消费本次实际供应的作者原话、连续 canonical 对话、真实交付/目标/来源关系和按需读取结果，而非只看当前一句、候选数量或列表位置。作者围绕已交付结果继续明确要求修改时，已有语义证据足以唯一定位便继续原目标；显式回指非最新对象或切换目标服从完整语境。时间先后本身不授权任何修改。区分三件事：作者要求的效果及范围（由模型理解）、真实对象身份及当前状态（由现事实和工具取得）、可执行的版本/来源/范围/权限（由现应用门禁校验）。身份确定但必要材料缺失时按需读取，不重复要求作者选对象；只有真实证据仍不足以区分影响操作的对象、范围或方向时才请作者裁决，不能把多个候选等同于歧义，也不能以推测扩张授权。保留不得虚构 ref、同源读段、当前 hash/status、范围外保真、无自动采纳等不变量。独立正反例：真实先前交付后的自然追问、非最新对象的明确语义回指、显式切换、同句在真实不确定语境下的澄清，以及讨论/否定/缺读证据不得越权。现 `AuthoringTaskPolicy.judgment_scope_rules/0` 负责该专属契约，删除与全语境规则冲突的数量条件；不新增焦点、路由、语义解析实体，不把规则文本断言当实模语义验收。M08 原 RED 及辅助调用归属问题仍需各自真实验证。

**U2-C M08 局部修订的共同范围裁决（实施前，2026-12-01）**：现普通待采纳正文（非已采纳章的结构化替换/排版候选）只能通过真实对象引用及显式修改范围选择局部或整份候选；不能以是否只有一个 pending 自动确定作者意图。复用 `session_adoptions` 详情与既有 `LocalizedRevision` 的 canonical 字节分段、页内坐标及应用算法，章页与候选页的连续覆盖/哈希证明共用既有 read evidence owner，以 tool/对象ref/实际状态区分，不允许同文本的另一候选或章页借用坐标；pending 无持久数字版本时以不可混淆的 artifact identity + 当前内容 hash + TENTATIVE 校验，不伪造版本。局部修改用现 `target_segments`/`target_segment_ids` 绑定当前作者轮之后实际读页；整份用明确 `whole_candidate`，与已采纳 `whole_chapter` 区分，非正文/既有章级候选保持自身原合同。执行前复核当前同一候选及原 hash；Writer 暂由现原生修订交换提供仅授权段的映射替换 items，应用共用 LocalizedRevision.replace_segments 机械组合全新待采纳候选，范围外字节（包括原分隔符）不交模型重写，原始工具结果保留真实 patch，正式候选保留原标题、revision_of 与原目标章；不自动采纳、不改源候选/已采纳事实。局部执行失败以真实回执关闭，现独立质量评审保持。这个范围机制是后续主 Agent 直接提交的共享基础，不将 Writer 本次仍存在代签成统一直接提交，不扩展正文生成、已采纳章或旧跨能力计划。

**U2-C 直接候选的质量复核 System 连续性（2026-12-01，实施前裁决）**：M08 第三轮的原生修订已直接走主 Agent，后续 `report_quality_findings` 却实际重设角色 System。复核仍应使用原只读工具、真实证据、warning/block/confirm 和预算，不需要改变已建立的主 Agent 身份。现 `RequestIR.Operation.prepare` 是操作追加 owner；明确继承操作应保留原 System 全字节及版本，不允许首请求缺 System 或继承时覆盖版本。评审业务规则与证据/输出规范归现 `report_quality_findings` 工具描述和 schema，共同规则不重复。已迁移原生主 Agent 的复核延续其真实 System；尚有实际消费者的旧 Writer/独立评审链在 U2/U3 迁移，不能据本窗签收整个统一架构。不新增角色、持久状态、执行器或兼容入口；旧角色链的真实失败证据保留。独立正反例：真实隔离 AgentRun 的读取、拒收、正式修订和评审四次实际 provider 请求 System 相等，范围与原稿不变、真实回执、质量门和预算保留；非法首请求或继承版本覆盖拒绝，三 wire 原样投影。固定质量义务不在本窗改为可跳过步骤。

**U2-C 主 Agent 直接修订裁决（2026-12-01）**：普通待采纳正文使用同一主 Agent 原生 `revise_pending_artifact` 提交目标、修改范围、实际段 ID 与 replacement items；不再通过 judgment.execute 选择普通正文后交给独立 Writer。完整候选修订须当前作者轮实际读全，局部须当前真实选段读页；两者均复核当前同一 artifact/hash/status，不能把存储中全文冒充已供应。主 Agent 的 tool schema 与实际 task-specific 接收同源于 ToolOutputContract，原始 Provider call/arguments/实际发送 IR 继续由 CreativeProviderResult 接收，候选物化由现 PendingArtifactWorkflow/ArtifactAssembler/Toolbox/真实 admission 完成；只消耗同次原始响应，不新增模型生成、授额或旁路工具。独立质量复核仍按原语义责任执行。先以真实 AgentRun 的确定性读页、越界后纠错、同一 System 与最终两候选保真证明，再核旧路径消费者迁移和真实前序/桌面实模，不能把替身结果作为语义验收。

**U2-D 普通正文原生提交契约（2026-12-01，实施前）**：在已迁移的 `CreativeProviderResult` 接收 seam 上使用现能力名 `prose_writing`，不创建新的能力、候选类型、生成器或第二接收器。主 Agent 按真实作者目标提出首稿/续写候选：现 `authoring_intent` 值 `none` 对应已核定的首稿、`continuation` 对应续写；`target_chapter_ref` 为实际供应的章身份，明确篇幅时使用现 `target_word_count`。不接受章标题替代 ref、已采纳正文重写/局部修订或排版、作者原文登记/自动采纳。正文条目、伴生条目、self_report、原始响应、正文唯一通道仍沿现 ToolOutputContract/CreativeProviderResult；宽目录稳定、实际接收精确核对 task kind、effect、artifact_type、真实 scope 的章 ref、篇幅绑定，拒绝错章、错意图、混用修订字段、额外 tool/content 或越界 used refs。与世界设定先行纯接收窗一致，本窗只建立可验证的协议接收，不提前挂入判断目录；真实创建前态/续写当前版本与实际材料资格、主 Agent 按需使命/规划、真实 gate/admission、候选归章与质量复核须在下一生产接线窗完整闭合，不得以本窗 schema 证明作者意图、基线或授权正确。旧专用 Writer 当前仍有实际消费者，不并行开放普通生成路径或保留最终兼容回退。真实历史证据与 L4 保持。

**U2-D 普通正文生产接线裁决（2026-12-01）**：章绑定首稿与续写由同一原生 `prose_writing` 工具直接交付；沿 S1 已有合法无章新稿效果，作者未指定章且无需既有正文时同工具允许不提供 target_chapter_ref（首稿绑定本作品，不隐式建章或归入最新章），续写必须真实章 ref。章目标必须已有实际 chapter_read 证据；首稿核当前空章，续写核同一已采纳正文的实际供应页/hash/版本/完整覆盖，使用现读取事实 owner 与 ChapterReadEvidence；ObservationQualification 在接收和执行边界复核实际已供应读页（含设计材料），后查仅用于资格校验，不加入已供应材料。绑定的真实章基线 hash/versions 沿 AuthoringTask.scope 现字段，不新增状态。真正创作的普通判断不得 execute→旧 Writer；沿已迁移原生候选入口、现 MicroPlan/Gate/Toolbox/ArtifactAssembler/质量复核与 TurnResult/采纳机制，保持实际授权、正文原字节及原稿不变；主 Agent 根据实际目标与材料形成内容，已供应章设计/作者确认使命等原业务约束继续有效，不为首稿或续写强制新设专业生成回合。质量复核从同一 canonical 会话使用实际作者目标和已供应材料，保持原质量门、同一 System 与真实预算；没有章级覆盖不伪造节奏依据。仍有真实显式章节操作、复杂计划及修订消费者的专业入口后续在 U2/U3 迁移，普通作者入口无旧 execute 回退。独立隔离库 AgentRun 正例：首稿空章、续写现有正文、无章新稿，真实读取/原生候选/质量复核，同一 System、准确归章、无正式写入、精确调用计数；反例：未读/错章/错误首稿续写/过期正文或设计/旧执行路由，不生成候选且不进入 Writer/评审。不得将替身验证代签真实 M08/M16/S4；原有 I10、HO5 和 L4 判据继续保留。

**P0 质量反馈主循环（2026-12-01，作者确认）**：原生正文提交经现执行、质量评审与真实候选持久化后，不因评审结束自动宣告创作完成。评审无待处理发现可直接交付；存在发现或评审未完成时，现主判断循环在原 System、原作者目标版本、原预算和中断机制内取得实际复核状态、source/call/候选身份及 findings，再自行选择回复交付、探索、修订或询问。复核不授予新权限。原生成或已授权整份修订的候选可在当前真实 pending 身份、同一目标版本、实际读页与原授权范围内继续修订；当前版本已有局部授权但未建立新稿选段映射时，只开放读取、回复、请求作者补充，不凭质量报告扩大范围。运行时只保存续行所需的原授权边界与目标版本，候选与评审本身复用已登记 TurnResult/真实 source/当前会话事实，不新增候选仓库或质量 Agent。每个已真实交付的候选版本保留，后继候选沿 revision_of，不自动替换/采纳旧稿；先用现事务登记候选再请求后续模型，未提交结果不成为新权限。续行可用目录裁到当前候选修订、只读、回复与提问；实际响应须遵循此目录及原目标范围。发现新问题不按次数强制修订，不绕过预算/中断/采纳保护。工程正反例先验：真实隔离库生成→发现→主判断读实际候选→原生修订→复核→结束，稳定 System、实际预算、原字节/旧稿、真实来源；无发现直接交付；越权/无额度/作者中断不进入新写入。此窗不代签局部新段映射及真实桌面文学质量，不更改旧 M08 原件。

## 3. 软件工程原则在本项目的可操作判据

| 原则 | 实施要求 / 典型违例 |
|---|---|
| SRP | 请求派生、Provider 传输、授权决策、采纳事务、作者可见来源分别负责；禁止一个 Builder 同时组装 Prompt、判断风险并写库 |
| OCP | 采用现有 registry/contract 添加能力，扩展已有行为；**不是禁止为修复错误而修改已测模块**，不为 OCP 生成无消费者接口或兼容胶水 |
| LSP | Elixir 重点体现在 Provider behaviour/Tool executor 契约替换：不同 adapter 的 call_id、流式终止、usage/错误语义和原始字节不得悄悄降级 |
| ISP | 判断器只拿当前需要的工具/事实，Writer 获得必要正文；不把全能力目录、管理功能与原始作品档案强制塞入每次调用 |
| DIP | application 的上层规则只依赖 common/domain 契约，IO 经现有端口注入；不在 common/domain 为了读取数据库或 Provider 反向依赖 |
| LoD | Writer 不知道持久化表结构，Provider 不知道作者采纳，UI 不访问 Repo；交互经合法直接协作者和明确结果契约 |
| CRP | 复用模块组合、行为协议与已实现纯函数；Elixir 无须为“继承体系”造类 |
| DRY | 能力 effect、工具 JSON Schema、风险基线、错误 reason_code、来源判据只存在一个权威注册/校验位置 |
| KISS | 能用现有 IR/Transcript、已有 Gate 和 Receipt 收口，不多加 Adapter、协调器、路由器和重复状态层 |
| YAGNI | 不预建泛用规则引擎、权限服务、复杂配置中心、多 Agent；缺现实消费者的抽象一律不落地 |
| SoC / 封装 | 清晰的领域值、应用编排、持久化与模型传输边界；公开尽量少的稳定接口，内部 shape 不泄漏 UI |
| 适度工程 | 复杂度与真实需求、已知风险、明确演进一致；无历史兼容不等于牺牲边界/回滚/可观测性 |

审查标准不是“写了多少层”，而是**一个事实只由一个责任方负责、一个改变有真实消费者且可被端到端验证**。

**2026-12-11 前向补充（作者确认）**：面向对象/组件化的裁决标准是业务数据、合法行为和不变量归属唯一责任组件，而不是增加模块数量。内容模型与展示形式分离；App 信息在现唯一 RequestIR 实际供给中组合，模型 API 与最终序列化只承接协议，不将业务决策藏进 toJson 或迫使 adapter 解析文学字段。职责与验收依次见 [领域对象 §2.5](../domain/21-novel-object-model.md#25-领域对象的行为与组件边界2026-12-11-前向设计)、[VS-00C 结构保真](VS-00C-creative-context-assembly-contract-pack.md#结构保真的材料供给2026-12-11-前向设计)、[VS-00L §4.1](VS-00L-authoring-run-transcript-request-ir-contract-pack.md#41-app-信息与模型-api-请求对象2026-12-11-前向设计)，不复制为另一请求对象或上下文体系。

## 4. 强制存在性审查（新实体/新设计/新字段之前）

**红线**：任何新增 module、struct、DB 表/列、API、工具、事件、Schema、Context Block、风险分类、权限设置、prompt DSL、checkpoint 类型、配置项、任务源，必须在改动前出示证据：

```text
拟新增对象/能力 → 所需真实用户效果 → 首个消费者
→ 全仓现存实体/契约/字段/端口/配置/事件/测试检索
→ 已存在的职责是否能够复用或收敛？为何不能？
→ 四种裁决：reuse / refactor-and-retire / truly-new / reject
→ if truly-new：不变量、生命周期、所有权、版本、故障/撤销、验收、删除旧入口
```

| 曾建议新增的名字 | 核查到的存量事实 | 本设计裁决 |
|---|---|---|
| `ModelInteraction` 表、`ApplicationRequest` 持久实体 | Session Canonical + RequestIR + ProviderRunLog + DecisionTrace | **REJECT**：仅作为非持久化观察/投影视图 |
| `ContextBlock` 新总线 | `RequestIR` message/blocks、`DialogueContext`、`scope_update` | **REUSE/REFACTOR**：优先用现有 typed payload + 投影；证明确有语义缺口再改现役 IR |
| 新 Session、Run、Checkpoint 仓库 | `WorkSessionRepo`、`AuthoringSessionLog`、`AuthoringCheckpoint`、`RequestIR.Compaction` | **REUSE**：不可再建第二套；需要拓展覆盖必须审查 Frozen 合同 |
| 新 Provider Wire、工具 Schema 管理器 | `RequestIR.Projection`、`JudgmentToolContract`、Gateway/Adapter | **REUSE**：同源校验与失败结构化，不建立外壳 |
| `CapabilityCatalog` 第二表、`capability_lookup` 新工具 | common+application registry 和已有 explore 工具；`capability_lookup` 当前尚无核实的生产入口 | **先审查真实调用价值**；不足则在既有探索面/注册表加只读端口，绝不直接新增第二 registry 或预先要求第八个判断工具 |
| `RiskPolicy` 新服务、风险主表 | `CapabilityRegistryEntry.risk_class`、`MicroPlan.risk_hint`、`GateOrder`、`ApprovalAudit.risk_class` | **REFACTOR**：registry 为能力基准，应用统一派生实际效果风险；淘汰互相矛盾的风险副本 |
| `AuthorizationMode`、`DelegationRecord`、新偏好表 | `AgentRun.authority_scope`、`AgentRunBudget`、WorkSession/作品配置、author action/receipt/trace 已有 | **存在性审查未完结**：若现有模型不能安全表达继承、到期、撤销、范围绑定，才允许新增最小值/持久字段；先于代码有专门审查表 |
| `ApprovalRecord`、`AutoAdoptionService` | ConfirmationBinding、AuthorActionAdmission/Confirmation、ApprovalAudit、AdoptionWorkflow、ReceiptRepo | **REUSE/REFACTOR**：复用已存在的决策与事务，不再建第二采纳服务 |
| `AuthorVisibleFilter` | AuthorVisible.Text、AgentNarrativeSource、JudgmentToolContract | **REFACTOR**：模型内容拒绝+纠错，不做展示文本后处理/替换，保护 I1/N-NARR |

这是一份**已核实对象存在性的架构审计入口，不是“所有能力均已实现”的声明**。真实性、可满足程度由 R00/各批在现行 HEAD 逐符号与真实消费者复核；未验证的持久授权设置/撤销机制不能写成已有能力。

## 5. 请求构造、上下文与明确的来源类型

### 5.1 单一事实流与示意结构

```text
RequestIR（已存在，生产中立契约）：
  run       : 运行身份/目标的不可变快照
  system    : 身份 ref + 宪法/输出协议版本
  messages  : Canonical 中可进入此次模型请求的有序消息视图
  tools     : 当前 profile 的真实、完整 tool schema
  projection: tool_choice / usage_streaming / finite_mode
  refs      : base_refs / observation_refs / used_refs
```

**不把整个“model_interaction_request + provider_request + response + validation” JSON 发给 Provider**。Application Request 是由 run/会话派生的逻辑视图，不得被反向持久化成第二真源。原生 Provider 请求只包含目标 API 接受的 system/messages/tools/参数；三种 wire 投影必须使用同一个 IR 来源。

### 5.2 Base / History / Scope / Author / Tool 责任

- **System**：`SystemIdentity`、共享宪法、profile 规则与工具输出契约；沿用 VS-00H/VS-00I 缓存前缀，不能把动态 run_id 插到静态前缀前；保留“靠近决策点”的有证据判例而不机械把全部规则提前。
- **Application Base**：作品/任务坐标、当前可用权限、剩余预算、状态版本、内容读取入口、必要的安全底座；无关的全角色档案、历史候选 body_preview 不默认供给。
- **Scope**：每次更新追加带 `source_refs / versions / change_reason` 的当前范围事实；现行 `scope_update` 的 canonical 消息不改写。Model-facing 当前范围材料可以结构化为 `facts`（有来源/版本）、`coverage`、`omissions`；不能把作者意图猜测、预判问题结论填进事实栏。
- **历史**：真实作者原话、assistant/tool 顺序、尚未完成义务、可验证 checkpoint；不能只放最近轮摘要丢失跨轮依赖。
- **作者输入**：当前原文独立 `user`+author provenance，字节保持；应用附注不冒充作者、工具/外部不可信文本不得升格为 system 指令。
- **工具**：完整且合法的原生 Schema 来自同一注册表；业务能力与 Agent 决策出口分别定义，`report_capability_gap` 不是作品写入能力。
- **Writer / Reviewer**：按目标读需要的全章/目标段/章计划/角色状态/作者风格样本；范围、覆盖、未读、当前 accepted 基线与 tentative 明示，不能以省 Token 代替完整基线。


**创作坐标投影边界（2026-12-04，前向设计评审）**：作品及实际目标的寻址、创作上下文和位置派生事实由 [08 §7.2](../08-novel-element-model.md#72-创作坐标体系) / [VS-00C §3.0.1.2](VS-00C-creative-context-assembly-contract-pack.md#3012-目标绑定与坐标消费) 定义。静态 system/application_base、已保存 canonical 原件不因目标变化重写；当前动态目标、版本、事实及适用操作沿现 Scope/AuthoringTask/Observation owner 供应和更新。目标未定、已绑定、材料未读/未知、授权和实际执行分别表达；模型提出的目标不能当真实作品事实或作者授权。继续遵循真实来源、版本、覆盖、遗漏及已供应引用契约，不为坐标另建请求根字段、嵌套对象白名单、第二套 IR/renderer/协议或固定 prompt。具体物理字段和受影响生产者/消费者由 B93 CP0 与实际 B87/B91 现契约核定；不增加 R08/R18/R19 的独立验收前置。

### 5.2.1 R02 当前 Scope 纯值契约（2026-11-14）

R02 沿用现有 `RequestIR`、`AuthoringTranscript`、`DialogueContext`、`ContextSourceRef` 与 `AuthoringTask`；不新增持久实体、仓库、通用 ContextBlock 或第二份 Provider JSON 真源。新生产的 Scope 唯一形状为 `scope_update/application` 消息中的一个 `{type: "scope", content: {...}}` 块。外层 `source_refs/versions` 仍是该消息的来源与版本；`content` 使用既有 JSON payload codec，不增加 nested-key 白名单。

| 字段 | 来源与唯一职责 | 缺失、覆盖与校验 |
|---|---|---|
| `content.work_id` | 当前请求绑定的作品身份，与 RequestIR run 一致；DialogueContext 也唯一使用 work_id | 独立专业操作没有作品时可同时省略；绑定 ID 不证明已读取事实。common 只校验结构及值间一致性；真实数据库/授权核验属于现有 owner |
| `facts` | 实读 work metadata、章节目录/版本、相关资产与目标；对象使用唯一 `ref`、实际 `work_id` 和已知 `version` | 未读字段不造值；不从标题推定有正文，不从作者期望推定当前可见；不存在可确认版本时不伪造 |
| `goal` | 既有 run.goal 的应用目标/解释，标 application 来源；可绑定 `source_input_ref` | 不成为第二作者原文字段；v2 本身不证明作者来源，真实 steer/回答以既有 Interaction receipt 绑定 |
| `context` | 既有会话/记忆/行为/交互派生材料及来源；显式 derived/application | 不升格为作品事实；模型推断继续保留在 assistant/工具参数 |
| `authoring_task` / `operation` | 专业调用复用现有 AuthoringTask 和当前操作的结构字段、真实输入材料 | 不把已渲染巨型 prompt 套 JSON；真实 prose/material 字节不改写，指令留现有 system/profile owner |
| `coverage` | 按实际来源记录 `complete/partial/not_read/unavailable/stale` 与已知 count/returned/total | 成功空集合才可 complete+0；未读不报 0；目录覆盖不等于正文覆盖，当前 draft refs 截断必须可见 |
| `omissions` | 带非空 `source/reason` 字符串的 JSON map 列表，记录实际预算裁剪、未读、来源失败和截断 | 不接字符串双形状，不从缺省值推断 empty canon，不隐去不完整读取 |

现役生产入口共五个：JudgmentProtocol、CreativeProvider.Real、ProseQualityEvaluator、ChapterMissionService、AgenticPlanDraftPlanner。后四复用 RequestIR.Operation；使命材料沿 ChapterMissionInputs 的原 ref/group/text，计划沿实际 chapter_index_reader，不以标题伪造身份。common 的事实 ref 校验只证明供应 Base 与本消息来源一致，版本自洽只比较实际提供的 work.version；不把 run 创建时的 authority_scope.work_revision 冒充最新版本。

当前作者原文仅由独立 `user/author` 消息提供，来源沿用 Interaction 的 turn/ref；空白只用于合法性检查，不用于变换文本。应用目标与作者字节分别承担原有职责。当前阅读可见性来自真实 ReadingProjection 的目录成员；`desired_visible` 是作者要求，不能写成当前事实，也不预设没有来源的值。

作者来源由既有 `TurnInteractionService.author_input/2` 一次返回 `%{turn_id, text}`：v1 使用明确输入命令，v2/steer/自由答复按 work/session/run/turn 读取 Interaction receipt。专业 planner、mission、writer、候选修订与 continuation 使用同一选择中的字节及引用；`source_input_ref` 沿现有 Operation opts / CreativeRequest 透传。合成的目标、步骤、观察和指导属于 `creative_brief`，不再装进作者原文字段；AuthoringTask 的 `author_words` 只取显式原文。应用通过 AuthoringSession/AuthoringTranscript 按来源幂等追加作者消息；同来源不同字节拒绝，common 不推测后续回合、不读库。没有作者输入的内部动作保留其应用来源，不补作者话。

Operation、text_operation、JudgmentProtocol 与 AuthoringTranscript 共用现有 RequestIR 的作者消息构造边界：仅接受两个 nil，或非空白原文与明确输入引用的完整配对；首操作、standalone 和 continued 都拒绝半对/坏类型，不从 run.parent_turn_ref 回填。continued 的合法配对也不由 common 自动追加作者。Quality 与辅助叙述复用 AuthoringTask.source 的 author_action 引用；待评审材料的 source_turn_ref、quality_finding 与 quality_gate_revision 不能充当作者输入来源。 Judgment 使用实际 plan_run 或既有 transcript 的运行身份，不再生成 judgment:current 或 author_turn:current；普通判断必须提供作者配对，纯应用 continuation 明确允许两者同时 nil。

专业 Operation 的 `source_refs` 只说明 Scope 来源；`base_refs` 明确列出已供应材料，缺省为空，不能从一般来源回填。Real/Quality 沿 AuthoringTask.materials 的 ref/实有 version，使命沿 ChapterMissionInputs 的真实 item refs，计划沿实际章节 facts。作者回合、目标范围和观察引用不会因作为 source 出现而自动进入 Base 或 Observation；common 只检查显式值，不替应用裁定材料是否实读。 Judgment 继续用 supplied_context_refs 表示实际供应的 Base，scope_source_refs 只表示普通来源；Scope 消息引用是两者并集，Transcript 追加接口显式接收独立 base_refs。相同 Scope 下首次实际供应的材料也必须登记，不能被 Scope 去重吞掉。Prose continuation 的 plan/observation/evidence 关联仅属普通来源，末六条摘要和偏差信息不能冒充完整计划或证据已供应。既有 Base 与真实 observation_refs 保持原职责。

辅助结果叙述仍使用现有 text_operation，不伪造工具或 Scope。AuxTaskBuilder 只消费同一个真实 author_input 的 turn_id/text，复用 AuthoringTask.source/author_words；Planner 的 system 只消费 static_block，dynamic_block 中的作者原文不重复进入应用材料。text_operation 仅对显式 author_text/source_input_ref 成对输入建立独立 user，缺/坏配对拒绝；两者同时为空时保留原有纯应用调用。作者来源不推导自 frame、tool 或 provider；已有无作者的章节摘要与事实盘点不扩大本次改动范围。

新块只允许出现在 `scope_update/application`，不能冒充作者、模型或真实 tool observation。现有真实工具执行仍按 call_id 进入 observation；Base 与 observation 引用保持分立，used_refs 仍受既有边界约束。三 wire 只消费公共 Scope renderer，不先用 text-only 判空，也不独立组装另一份事实。

本批删除字符串 Scope 生产 API、判断器拼串、Operation 拼串和多形状 fetch 兼容，迁移全部现役消费者。历史 canonical 中的原 text block 按通用文本语义保留为真实证据；不解析成新事实、不重写、不静默过滤。R03/R04 的覆盖/压缩契约不在本批提前实施。

**2026-11-15 职责复核**：原生 Scope 的构造/校验/绑定/revision/append 统一由 `RequestIR.Scope` 承担，RequestIR 只组合该纯值 owner；这不是新 DTO 或第二事实源。独立文本请求归已有 `RequestIR.Operation.text_operation`，全部现役消费者迁移并删除旧 parent 入口。判断专属静态规则归已有 AuthoringTaskPolicy；原文登记的应用业务规则归 NovelApplication.AuthorContentRegistration，已有同名 persistence 模块继续只持有事务防重。TurnInteractionService 保留 Interaction 接收、receipt 和真实作者输入选择。存在性审计、七问、消费链与退役记录见 B87 §13.2；以上划分不改变本文的来源/作者/覆盖语义。

### 5.2.2 R03 真实反例后的判断材料责任修订（2026-11-15，先于实现）

本修订消费愿景 §2.4 与 §5.2 的最小供给原则。真实三轮在作品事实没有变化时，Scope 默认重复携带完整章计划/章摘要、全角色正文及历史文字预览，并把无关作品人物带入新故事讨论。修订的是判断材料的生产与实际消费职责，不能在 History/Projection 中过滤已记录 Scope，也不能降低压力判据、最近 K 保护或作者原文要求。

- **判断底座只提供当前必要事实。** 保留真实作品身份、明确绑定的当前写作坐标、权限、预算、版本和采纳/处置边界；全章节材料、全角色清单及正文不默认披露。操作目标只供应当前消费者实际需要的定位/类型/版本/状态元数据，不能把目标 DTO 全字段当模型材料。完整章计划、章摘要、角色正文转由现役探索读取。应用内部合法对象核验可以读取真实目标集合，但不会因此授予模型“已观察”的事实。
- **历史文字只有既有 canonical 供给链。** 判断 Scope 的交互状态保留来源身份、handling、registration、truthfulness、pending/resolved adoption 及覆盖缺口，退役作者文字和 assistant 400 字预览；不得另造摘要或文本字段补位。run.goal 实体继续存在，判断 Scope 只提供版本/作者来源等目标关联，不再复制作者原文。旧 canonical 消息和 Interaction 原始内容不改写。
- **稳定定义与当前允许集分离。** 既有 AuthoringTaskPolicy/CapabilityRegistry/ExplorationService 提供当前 profile 的稳定定义，由既有 SystemEnvelope/初始 Base 构造一次；Scope 只携当前允许名称、真实目标、预算与状态。定义目录不是授权，旧目录或旧 Scope 不恢复已失效能力；同 run 稳定层不因预算、目标和权限更新而重写。不建立全局全能力投喂表或第二注册表。
- **按需读取必须同批闭环。** 复用 archive_read、chapter_read 与现有 ReadingProjectionService、CharacterProfile、AdoptionRepository 读口。archive_read 明确提供章节/角色目录及角色详情的有界查询，模型无需故意猜错名称发现目录；保留 string query 传输，结构参数沿现役 JSON query 方式表达 facet/ref/offset。角色目录用于发现及只读身份核对，显式返回 ref/name/aliases/narrative_role/status 与所返字段/条目范围，不返回自由文本 role、summary、updated_at 或完整修订基线；未标记身份不能推断为主角，多主角如实保留。正文经详情分页完整可达，不能沿用无续读的 1500 字截断。只返回真实本作品 accepted/edited_accepted 对象；无结果、未读、缺页、跨作品、过期来源都明确表达。角色沿用既有 base_fingerprint，不伪造整数版本。 memory_recall 只返回实际记忆来源，不再按“主角/谁是”等关键词暗读人物主档案拼入记忆正文；当前人物事实通过显式 characters 目录/详情或现役 character_roster 读取，并携自身来源与版本。 章节目录按既有 ReadingProjection 的 accepted 正文 word_count>0 语义返回 has_prose，以区分同名计划章与已存正文章；该布尔事实不授予正文已读覆盖。
- **观察与精确操作共用实际来源。** ExplorationService 的既有 observation_metadata 把同一次真实读取的 source_refs、versions、coverage/omissions 传给既有 AgentObservation；判断续行和 writer 的 used_context_refs 沿现役证据校验消费。角色操作必须绑定实际观察中的对象 ref 与当前指纹，不能因猜中了应用内部 roster 的 ref 就视为已读取；实际供应集取本次 prepared RequestIR 经现役 Compaction.project 的可见消息，并复用 RequestIR.observation_payloads 展开真实观察叶；可见且当前指纹一致的历史详情可以复用，不能要求新 run 机械重读，被覆盖隐藏的旧详情与累计 refs 不构成已读事实。CharacterProfile.observed_target 是唯一匹配规则，返回当前真实 target 与选中的原 canonical 叶；协议仅在既有 judgment 的内部 character_observation 保存该叶，实际候选构造消费同一叶再核当前指纹，不能在二者之间悄悄换成未观察的新基线。不接受 raw exploration 与 canonical 两种形状并行，也不将该内部凭证加入 Scope 或模型 schema。 现有 reply_record.supplied_observation_refs 同样只从本次 prepared 可见观察叶取得；raw exploration 暂存列表、累计会话 refs 或 profile 猜测均不能证明该次供应。narrative_role 修订要求所需身份/消歧字段、当前叙事身份、采纳状态和完整真实指纹已在详情观察中返回；长 summary 的未读页如实保留，不强迫无关正文续读，也不冒称完整档案已读。最终采纳继续由既有事务重验完整指纹与字段边界。读取不构成写入授权。
- **续读资格由真实上一页决定。B91 CP1c 增量裁决（2026-11-26）。** 原普通探索两轮与额外分页八轮为历史额度策略，按 UA-01 §6.1 退役；当前 Scope 的 remaining_tool_calls 只投影同一 run grant 的真实累计工具消费，所有普通读取与续读实际派发前复用同一 Server 准入，不另授局部配额。正 offset 的续读必须来自上一真实 Observation 的同工具、同来源坐标与精确 next_offset；章节 ref、会话 run_id/run_sequence、档案 facet/ref 均不可借用，批量计划不得预支未来页。零 offset 新读取与目录转详情仍是独立动作，有实际额度及来源权限时可以选择；当前来源读完不等于其他读取已无权限。复用现役 query parser 与 ExplorationService 的同源坐标比较，由 ExplorationPolicy 统一裁决当前 Scope 的额度投影与续读资格；模型提示不承担约束执行。保留真实版本与覆盖，不合并不同版本；重复判断依据实际观察内容、来源及范围，不用新 ID、计划长度或次数冒充进展。原证据不重签。
- **Base 与关联引用继续分立。** 只有确实供应的材料进入 base_refs；目标、目录或来源身份不等于完整内容已读。专业 writer/reviewer 的必要完整基线仍由其现有输入 owner 按具体目标提供，不因判断底座收敛被全局删减。新故事讨论不通过关键词、fixture 标记或预算特判取得另一套供给策略。

验证必须先给独立正反例：无探索的新故事判断不含作品长材料与历史预览；作者原文和未完义务保真；必要对象经实际只读观察进入后继请求，来源与版本闭合；隐藏合法 ref、过期指纹、跨作品 ref 和缺页不能冒充已读。历史三轮低压及循环 10/20 轮只保留结构/成本诊断；作者 2026-11-26 裁决不再要求这些错误作品输入作为验收或必跑前置。后续低压与整理回归使用独立有效场景的冻结输入/阈值；补充真实按需探索→观察回流→writer used refs/角色精确对象的证明。具体任务状态与存在性审核只在 B87 §14 记录。

### 5.2.3 R05 现役材料责任细化（2026-11-18，实施前）

本节按愿景 §2.4 复核当前消费者，替代尚未完成的 `chapter_counts` 初稿派生；不回写旧 Canonical，不改变 R03/R04 原始证据或采纳生命周期。

- **最小统计复用当前阅读事实。** `WorkspaceContext` 在现有同次读取中保留 `ReadingProjectionRepo.toc/1` 已产生的 `audit`，经 `DialogueContext.reading_audit`（`work_id/audit`，无持久化）传递。计字、当前 accepted 草稿及阅读可见章节的选择仍只有 `ProseAudit/ReadingProjectionRepo` 一个责任方。判断只将完整可信 audit 投影为 `facts.work.chapter_statistics` 的 `structure_chapter_count/written_chapter_count/empty_chapter_count/total_word_count`；有正文数是该 audit 的章数减空章数，不再按 `has_prose` 逐项重造计数规则。来源未读、失败、partial、stale 或无真实 audit 时不供应总量；成功空作品可供应零。`coverage.chapter_statistics` 表达实际供应，目录和正文仍为 not_read，聚合只绑定 work ref。身份/作品隔离由现真实读取与唯一边界保证，下游不为人工坏夹具层层添加重复防御。
- **作者目标贯通专业任务。** 复用 run.goal 与现 `author_goal_text/AuthoringTask.author_goal`，机械动作描述不能覆盖已绑定目标；planning mission 和 outline Writer 使用既有通用大纲范围。既有章条目与 VS-00J 卷蓝图行是同一 plot_outline 的合法输出形状，模型按作者目标选择，不由应用关键词选路，不强制卷级请求附带新章。作者原文继续只由独立 author 消息供应，应用目标和执行简述保留各自来源。
- **材料元数据不等于内容。** `AuthoringTask.materials` 当前跨 adapter 只保留 ref/version/coverage 元数据；专业修订的有序完整 baseline 在真实请求中只有一份时必须保留。仅在独立请求证明同一原文字节确实重复后，退役对应生产者的副本；不能因为上游 map 曾包含 body 就删除唯一实际正文。整章、目标段、质量评审的必要 accepted 基线及 tentative 边界不因成本优化缩小。
- **完整修订基线按实际供应选择载体。** 独立真实路径审查确认：同轮完整原生读页已经进入 Writer 请求时，PendingArtifactWorkflow 再拼一份 fresh 全章会重复供给。将 ChapterRevisionScope 已有且唯一的章页解析、source hash、版本合并与连续范围规则迁入纯 Application 的 ChapterReadEvidence；ChapterRevisionScope 只负责结构化范围、真实观察和基线的机械复核，PendingArtifactWorkflow 负责材料载体选择和 Task 元数据。证据 owner 的 bind_target_segments 只接受当前作者输入之后的真实原生页；supplied_baseline? 消费 RequestIR.Observation.visible_observations，核对同章、fresh accepted 全版本集合、全文 hash、完整字符/UTF-8 字节范围及逐页真实正文字节。两者共享页算法但不共享观察时点，不能把旧可见正文误当本轮模型选段依据。完整供应已成立时，修订请求不再注入全章副本；材料元数据指向实际观察，保留本轮修改范围与 expected_base_versions，原生叶不额外升为 Base，应用叶保持原 provenance。证明不足、缺页、旧版、错章、隐藏页或仅元数据时仍完整供应 fresh 基线。首页的计划/摘要预览 omissions 不否定已经核实的正文范围，也不因此升级设计材料。材料复用不改变当前作者授权，完整内部基线与最终采纳校验保留；不删当前回合历史、不改 Compaction 保护、不做拼完正文后的字符串去重。实际请求新增专业 Scope 不产生 checkpoint，已核可见叶继续经三 wire 投影；该性质由真实 DPS→读页→PWF→Real 回归验证。
- **本次可见材料只有一个派生规则。** 将判断器现有的 `Compaction.project → observation_payloads` 组合收归已有 `RequestIR.Observation.visible_observations/1`，由判断、专业消费及测试读取器共同调用。普通 source refs、目标身份、raw snapshot 与已覆盖隐藏的观察不自动取得 Base/Observation 信用；partial 只证明实际供应部分。专业计划中真实只读执行必须先完成合法材料回流，才可删除旧摘要供给；不伪造 assistant tool_call、不对已闭合 call_id 追加第二工具结果、不以任务完成自述代替真实执行。
- **计划校验与实际读取分别留真。** 主 Agent 的 `agent_plan_draft` / `agent_plan_revision` 在本次计划校验时闭合。后续实际需要资料时，由主 Agent 另行发起当前范围允许的原生读取；`ExplorationService.request_observation/1` 归一实读结果，回执沿此次调用的真实身份进入 canonical 历史。计划说明本身不授予已读或执行资格。历史会话段中已保存的 `operation.role=planned_exploration` 和 `facts.exploration_result` 继续按 application 来源读取。该页的来源和版本、实际覆盖范围及省略随原记录保留，实际供应材料归 Base；模型读取归 Observation。两者经 `RequestIR.Observation.visible_observations/1` 的同一可见性投影供后续请求消费，覆盖或失效后的历史材料不能凭累计引用重新获得使用资格。
> **2026-12-10 现行替代裁决**：上述旧专业计划阶段的 planned_exploration 聚合叶及应用计划读取已经退役；当前规则以 [VS-00L §20.8 最新观察协议减法](VS-00L-authoring-run-transcript-request-ir-contract-pack.md#208-统一工作集供给结构2026-12-06) 为准。只从实际原生 tool result 取得 Observation，当前主动供给取得 Base，真实分页、来源、材料资格和原文保护义务不减。旧设计描述与历史证据保留为当时事实，不再要求实现其旧消费者或测试矩阵。 旧 tentative_artifact/author_exit block 同样随 B91 现行交付与真实运行状态事实退役；当前消息形状以 VS-00L 最新裁决为准。 作者同日进一步明确不为过时会话保留兼容；旧 validation_result 与无工具拒收绑定已退役，真实工具回执统一 observation，application_notice 仅为选窗派生文本。 旧 Operation.prepare 及 used_refs 声明/校验退出，现役请求由 SessionHistory 和实际独立应用文本入口构造，材料资格取真实供应，详 VS-00L 最新裁决。 旧模型讨论摘要、对应 assistant 消息覆盖与投影也已退出，保留模型回复原文、实际只读工具整理、Scope 独立资格及历史回查。

- **专业材料资格在唯一应用投影定义。** `AuthoringTaskBuilder.request_read_materials/1` 只消费本次 RequestIR 的可见叶，依真实内容、status、coverage、omissions 和 next_offset 产生当前专业材料元数据；无正文/事实的 ref-only 记录不授内容信用，status=ok 不等于整篇完整。Builder、使命引用与 Writer evidence 共同使用该投影，后两者不再读取 raw snapshot；来源 provenance 仅在本次组装使用，不新增持久实体。Writer 证据以真实末次请求、追加 Writer 结果之前为边界，应用实读归 Base，原生实读归 Observation，任务的任意 source_refs 不自动进入二者。
- **候选全文通过现会话探索读取。** `session_adoptions` 继续使用可信 work/session 和 `WorkSessionRepo.adoption_state/2`，目录只供实际定位/状态/来源元数据；同工具的 `{artifact_ref, offset}` 详情复用 `TurnInteractionService.artifact_body/1`，按 6000 grapheme 分页。列表 offset 表示条目，详情 offset 表示正文字符，各自明示 coverage、omissions、next_offset。只有同列表查询或同 artifact_ref 的精确下一页可用续读额度，目录转详情、换对象、跳页均是新读取；读取不改变候选/采纳状态，不新增工具、仓库或平行读取器。
- **记忆身份来自真实条目。** 现召回读口透传 MemoryItem 的真实 id/version 及实际供应范围，退役 `memory:<命中数>`。保留 HTTP 消费者需要的现 text/count 派生，不把其摘要当完整正文；搜索页明确为有界召回而非全部记忆，详情通过现工具 `{memory_ref, offset}` 取得全文，沿用现同作品、可召回状态与有效期选择，不使用直接 get 绕过资格。长正文分页保留真实版本，不能把不同版本的页声称为同一完整材料；无可核版本不伪造整数。档案中已存在的风格规则/作者偏好沿原通用分页供给，实际页只登记真正供应的条目来源与版本。
- **章节设计材料也必须可取足。** 既有 `archive_read` 的 chapters facet 使用精确 chapter ref 读取完整章计划、关联的当前卷蓝图及当前 accepted 章摘要，并复用现 6000 字分页；章、摘要使用真实 row ref，无整数版本时明确缺失。现 `chapter_read` 正文分页和页内版本保持，首页附带的计划/摘要预览明确 partial/省略及完整读取入口，预览不授予全文已读资格。完整渲染归已有档案 owner，不能另复制一套计划 renderer。

上述读取职责在现 owner 内收敛：记忆 selector 与有界条目 DTO 由 `MemoryManagementService.recall_selector/1、recall_preview/1` 单独定义，Exploration 的真实读取与续页检查共用；章节精确设计来源由已有 `ReadingProjectionService.chapter_design/2` 选择，首页预览及材料性质的选择归同 owner；章细纲、单行设计方向、使命与卷蓝图分别按实际存在性投影，档案只负责完整渲染/分页。迁移删除旧实现，不建平行 Reader。canonical 观察块、叶恢复与请求可见性属于同一纯契约，收敛到 `RequestIR.Observation`，RequestIR 保留既有公共 API 委托；它与 domain AgentObservation、应用结果组装和 Provider wire 投影职责分开，无持久实体或副本。

**R08 章设计材料身份（2026-11-30，任务B）。** 实际 S6 夹具仅有 `chapters.summary` 单行设计方向，无 E18–E22/场次的结构化章细纲；旧 `chapter_read` 将回退文本乃至缺席说明、仅使命、卷蓝图合并计为 chapter_plan preview，造成材料性质/来源不清。沿现 ChapterPlanDirection.design_empty?（使命不等于章细纲）及 ReadingProjectionService 单一选择 owner 区分 `chapter_plan`、`chapter_outline_direction`、`chapter_mission`、`volume_blueprint`，派生章摘要仍独立；完整 archive 以同一章 ref 下显式材料字段（缺席为 null）及真实卷/章摘要 ref 分页，不以字段容器存在证明细纲存在。chapter_read 首页仅供真实材料的 preview：结构化细纲缺失时 chapter_plan=unavailable，无伪读字数/来源；有单行方向时标为该方向，不冒充计划；细纲已供应时不默认重复其摘要方向。使命仅表示其真实裁决态，卷蓝图只在实际供应时绑定卷 ref。设计预览共用原500字符预算，章摘要400及正文6000不变；存在但未供应的材料明确 not_read，未供给无 refs/预览字数，不把缺席文字当源。现 AuthoringReadMaterials 及其原生独立证据消费者随材料身份迁移。实际读取/页字节及覆盖仍由原 ObservationQualification/RequestIR 负责；不新增持久对象、权限、模型调用、Prompt 特判或全量材料预装。当前全书目录与真实统计足以核已有正文的顺序，S6 错断全书末尾为独立模型失败，不增加场景专用末章统计；B92 的全局资产管理及创作价值审计独立，不是 B87 新退出义务。

**目标来源与单次计划构造。** 作者输入成为 run.goal 的生产者必须同时保留现已受理输入的 `source_ref`：初次创建复用 turn_id，转向/回答复用 TurnInteractionService.input_ref 的真实版本身份；AgentRun normalize/恢复透传这一来源。内部 goal.text 继续用于授权与目标判断，原文字节仍只来自真实 author_input/canonical author 消息。Scope 的既有 goal 来源投影在有明确 source_ref 时只给 source_input_ref/version，不再复印目标正文；独立应用解释没有这项原文绑定，保留自己的文本。AuthoringTask 以最小非持久 `goal_source_ref` 传递这一绑定，内部 to_map/from_map 保留语义，专业请求经唯一 to_request_map 投影：作者原话从专门消息供应，已绑定目标为来源引用，独立解释目标保留文本。创作 brief、使命和继续判断从其真实目标 owner 消费引用，不把 goal.text 再拼成另一份 brief；不通过文本相等、关键词或 fixture 标记决定去重。

混合 JudgmentPlan 的实际读步复用同一 application 读叶桥接后，退役其旧 observation summary 拼接。内联计划只在 JudgmentProtocol 的既有校验边界构造一次 AgentPlan：现内部 plan_result 接收已验证 plan/meta，路由和执行直接消费该同一结果，删除 selected_judgment_plan 的第二次构造；真实 agent_plan_draft call 的校验结果绑定该 plan_ref/version，judgment_decision 的结果仍由实际完成时机闭合。没有实际 plan_run 时不得伪造已校验计划，也不得让未校验 raw 结果进入执行；原模型响应继续由 canonical/provider_result 原件保存。

目标来源迁移同时覆盖现验收消费者：TestProviderPrompt的指定作者读取只按唯一明确source_ref匹配canonical author消息，不能取最近消息猜目标；SliceVerify计划与续行共用该目标reader。continuation旧goal_text经全部生产及验收调用者查全后，只是run.goal副本，连同fallback退役；无真实独立说明消费者，不建立替代guidance字段。已有偏差/观察等真实应用说明仍按各自字段保留，不因去副本而丢弃。

**外部验收职责。** R05 复用既有原生 AX 单次输入路径及章数、质量、角色、目标段、整章、风格六类场景；原冻结输入/种子/预算与独立判据见 B87 §16.3。验收聚焦最小可信底座、真实自主取证、可见观察回流、专业必要材料与首个产品消费者。愿景 §2.4 的真实求证和证据相容要求保留，未配置专用 Packet 的作品要素应能沿同一链消费；确定性替身不能代签模型自主取材。正确充分供给后的格式服从、一般推理或文学表现按 R08/R18/R19 如实维护，不能自动升级为 R05 的通用否决项；材料失真、未读/partial/stale 冒充完整当前基线、错误来源或范围仍属应用缺陷。

场景合法性只由现 capture owner 显式登记，batch/prepare/readConfig 共用；不能各自复制白名单。现 request-facts/live-refs 只从真实当前请求抽取可见材料，partial 与应用来源保持，累计 ref 不授信；现 G2 页/版本/used-ref 算法复用。四新场景的纯判据组合仍归 authoring_r05_evidence，现 live/native evidence 是真实消费者，不新建 harness、reader、成本账本或产品 hook。请求构造字节与实模 usage 分别报告；无配对 before 实模不宣称 Token、时延、缓存或文学收益，总 JSON 字节下降不是本批额外门槛。实际冗余仍按现有生产/消费责任修复；原应用、页面、模型结果和失败证据分别保留，不因重新归属而重签。

原普通两轮及额外八轮分页上界为历史验收依据，B91 CP1c 按上文统一 run 工具额度；续页资格仍只来自真实上一页的同来源精确坐标。所有新增纯 DTO 字段和查询形状的存在性、首消费者、独立反例及退役对象见 B87 §16.2；本节不宣称实现或验收完成。

**R08 统计事实口径（2026-11-25，实施前裁决）。** N3 真实请求存在作品总有效字数与章正文分页字符数混用的供给缺口。仅对当前模型投影作前向修订：`facts.work.chapter_statistics.total_effective_word_count` 替代该投影原 `total_word_count`，章 `chapter_read` 的 `facts.effective_word_count` 直接取同次真实 `chapter_content.word_count`，二者的 `word_count_basis` 由现 `ProseWordCount.counting_basis/0` 唯一描述计量算法（逐段移除非 Unicode L/N，再求各段 grapheme 数之和）。统计对象为当前已采纳正文，不含候选、历史稿、计划或摘要；`written_chapter_count` 与 `empty_chapter_count` 仍是同 audit 中有效字数正数/零的章数，不声称零有效字数的章没有文本。`prose_chars` 仍是 canonical 拼接正文的原始 grapheme 长度（含标点、空白与分隔符），仅用于正文长度/坐标，不得和有效字数相减。分页各页、成功空正文、已读到末尾和已确认越界均可返回同次读取已知的整章统计；没有读到正文的 ref、不存在对象或读取失败不得供应已确认零。统计完整不等于正文完整，原 source refs、正文页范围、版本/hash、next_offset 与 Base/Observation 信用不变。复用 ProseWordCount、ProseAudit、ReadingProjectionRepo/Service 与原 Scope/Observation 消费链；不新增计数算法、持久化、全章默认投喂、工具或第二套请求构造。UI/API 审计 `total_word_count/word_count` 与分页坐标不变，历史请求不回填。

**R08 摘要来源范围（2026-11-25，实施前裁决）。** `chapter_summary` 是派生压缩物，采纳状态不是正文完整性或推断真实性的证明。复用 `AuxTaskBuilder.for_chapter_summary` 已构造的真实任务范围，将 chapter/fragment 持久化到既有章摘要行；历史缺值保持 unknown，不根据摘要文字、状态或版本猜填。读取投影复用同一摘要来源元数据（真实 ref、adoption_status、content_source_ref、revision_base、material_scope、source_type=derived_summary）；`chapter_read` 首页预览及 `archive_read` chapters 实际可见摘要页分别保留既有读取覆盖，不因摘要全文已读取而升格其正文来源范围，不改变 refs 授信及分页坐标。当前应用事实与文学解释仍由既有语义约束区分，不新增事实分类器或模型审查环。既有专业前文摘要字符串供给与重复协议统一审查，不以本项观察投影替代其验收。

**R08 专业写作摘要消费收敛（作者确认后实施裁决）。** 章摘要生成范围与实际材料对象的 metadata 只由现 `ChapterSummaryRepo.current_material/2` 投影一次（保留 `chapter_ref`、`ref`、`source_type`、`adoption_status`、`content_source_ref`、`revision_base`、`material_scope`、原摘要文本），探索及专业前文读取共同消费；退役 `by_title` 和首个标题命中。前序摘要窗口按当前作品真实 chapter_ref 定位，未知/跨作品/无目标不推断为最近章节；仅扩章规划明确 `:latest` 取既有尾窗。专业请求沿现 `prior_summaries` 材料渲染保留逐摘要来源，目标章摘要只在实际正文裁剪时作为单独派生参考供应，不能混入 `prior_prose` 的已采纳正文，也不冒称精确覆盖被省略的前缀：缺少前缀覆盖证明时 OmissionNote.replacement=nil（即使 material_scope=chapter 也只证明生成时整章范围，不证明当前版本/省略区间）；完整章摘要仍可补充连续性，不删除 G3/G5 的上下文用途。原预算/采纳/工具/权限不变，不另建摘要实体或第二套专业请求。有限原生验收冻结同一源码，N3 已有的实模结论不机械重跑，保留 T1 与讨论/条件的独立适格语义裁决（原三轮仅作历史结构诊断），不以过程门禁或模型偶然成功代签。除新发现核心系统不变量缺陷外，不再扩展计划内 R08 产品机制改造。

### 5.3 事实/意图/观察分界

**R08 P1/P2（2026-11-30，作者确认实施）**：按需求证继续消费现役档案、Scope/Observation 与真实作者来源，不新建规则注册中心、事实库、第二判断器或默认模型审查。章节目录中的系统章号规则由实际 `NovelDomain.Chapter` 序号规则和 `ChapterDisplay` 展示职责供给；`VolumeScope` 与持久层继续按真实全书最大章号分配下一序号，复用同一纯分配规则，存储唯一约束不改变。章节目录 `facts.system_rules.chapter_numbering` 表示系统规则，`facts.volume_count` 表示同次实际 TOC 的卷数（含空卷）；两者不属于读取 `coverage`，不以未供应的卷数默认零。目录事实与规则一同计入原分页材料预算。`coverage` 仅表示真实范围，保留页内对象及字段、工作身份、续读条件；不再拼写重复章号规则。系统规则不证明作者历史动机或未记录约定，单卷/跳号也不证明跨卷历史。原历史观察与作者字节不改写。

**U4 档案统计与空结果口径（2026-12-03，实施前核定）。** `WorkArchiveRepo.stats.memory_items` 实际只计当前作品 `CONFIRMED/STABILIZED` 且 `recallable=true` 的记忆行（不按当前章有效期或召回匹配再过滤）；不能以无条件「确认记忆」显示该计数，更不能据此判定全部历史资料/规则/角色约束不存在。沿现 `WorkArchiveRepo` 实际查询条件及 `WorkArchiveService.read` 的 `coverage/omissions` 投影选择范围：统计不读记忆正文、其他档案内容、正文或历史会话；按记忆类型读取的档案面同样带真实筛选条件和匹配条目数（全查询匹配数并非当前页已读数），空结果只证明该查询内零匹配。状态/可召回标志/类型从实际持久读口共同定义，不能为验收另造规则表或改变原查询。保留真实来源、分页和数值，禁止补读被排除资料、强制全档案扫描或默认追加模型审查。章正文/章设计预览既有 coverage 已证明实际范围，不增加一套猜测缺失的判断。三 wire 复用现观察投影；作者可见统计 DTO/界面不改。原真实模型自然语言过度断言仍需新适格语义证据，不以该投影修正自动签收 S2/S6。

`reply_record` 区分本轮实际执行观察与本次请求供应：`exploration_call_count/observation_refs` 记录本轮实际执行，`supplied_observation_refs/coverage` 只从同一次 prepared RequestIR 的可见且已重新核资格的叶派生。后者逐叶保留实际身份、来源、版本、有效状态、范围、遗漏、续页和 provenance，不复制正文/原始查询；历史可见 stale 仍可记录供应但不授当前基线资格，隐藏观察不得进入供应范围，零命中仍有真实观察与覆盖（即使 source_refs 为空）。不得以累计执行次数、旧 ref 或摘要推断本次供应。沿现 AuthoringOperation、RequestIR.Observation、AuthoringReadMaterials、ChapterReadEvidence、实际计划/使命/Writer 消费路径核查模型推断的来源，不把模型产物写成已经确认的应用事实；无实际差额不改合同或加规则。自由讨论的语义正确性由独立实模判定，不声称确定性证明所有自然语言结论。

章节定位消费当前序号与展示标题、唯一 core title 或明确 ref；历史存储标题的旧编号不是独立权威别名。当显式章号与实际同名候选的当前序号冲突且不能形成精确当前匹配时，不得借旧标题或仅章号猜目标，返回未找到并沿原探索链求证。计划修订仅从 canonical 可见、已重新核资格的读取观察供应作品材料；执行快照中 `exploration_observed` 的摘要不再进入派生 context，独立的质量评审及工具运行反馈仍按原限制供应，不由该反馈升级为作品事实。

| 类别 | 谁说/谁证实 | 可进入后续模型请求的方式 |
|---|---|---|
| 当前作品事实 | persistence/current snapshot，应用读端口 | `base_refs` + 版本/权限/覆盖；仅真实已读字段 |
| 作者指令/目标 | 当前原话或明确被绑定的作者历史消息 | 独立 user 消息/author_message_ref；目标解释不冒充客观事实 |
| Agent 推断 | 模型当前讨论/工具决策 | assistant/工具参数，尚未验收；不得写入 Base 作为已经确认的类别 |
| 真实 Observation | 受控工具已执行且有 `call_id` | tool-result + source_refs、版本、coverage/omissions；未执行不伪造 |
| 系统动作与采纳 | gate/transaction receipt 与 canon 版本 | 系统确认后的回执；模型曾提建议 ≠ 真执行 |
| 作者素材/风格（未来 Issue #3） | 作者资产系统，非当前 canon | 按需探索，`inspiration_only` 与 `canon` 不混同；本次不实现资产系统 |

实例：`visible_in_reading=true` 若实际查得是当前事实；“应该只在档案显示”是作者要求；“目录缺少删除章位能力”只有真实目录/校验支持时才能说已证实。卷纲/章节误分类是独立领域缺陷，不得靠 prompt 移花接木。

**引用指针不是当前基线**：单独 `ref` 仅定位对象，不证明其详情已读、覆盖完整、版本有效，更不能自动升格为当前已确认的作品事实。只有当前作品中真实读取、来源/版本/coverage 合法的 Base 或 Observation 才能支撑对应的「当前基线」断言。作者反馈的「该 ref 的详情作为当前基线」需区分技术占位指代与事实权威越级两种风险（原完整样本是请求先读，不等于已发生后者）；前者须在模型输入/作者可见输出边界分离，后者须由来源与版本证据约束。未读、partial、stale、跨作品时显式承认缺口或继续真实求证，不能由 prompt 承诺、模型摘要或 UI 替换代替系统校验；不能因词面出现 `ref`/`基线` 就拦截作者主动讨论技术细节。

### 5.4 Scope 去冗余与显式压缩（重要的 Frozen 冲突边界）

**R03 修订入口（2026-11-15）**：本节目标保持；精确选择器、纯讨论语义摘要、原文回查、义务保护及失败恢复的现行工程裁决见 VS-00L §16.2.1，完整独立判据见 B87 §14。此前 R00 的不能覆盖结论保留为历史，不冒充此前已批准；新契约不等于已实现。

当前 B81 已把会话 Canonical → Request IR 接通，且能对**闭合工具交换**做 checkpoint，但纯讨论中旧完整 Scope 可能随历史重复进入 Provider 请求。

**目标行为**：
1. Canonical 仍严格追加、跨 turn 可回查，作者原文字节不变；
2. “当前有效 Scope”只能有一份权威值，旧 Scope 是历史事实但不再被呈现为**同样当前有效**的状态；
3. 若 Provider 投影不携带旧 Scope 的完整文本，必须有**先提交、可验证的显式 checkpoint/覆盖契约**（包括被替代 scope 的身份/版本/来源、仍生效的历史义务与摘要、省略说明）；没有合法覆盖则不能静默丢；
4. 压缩不能捏造旧作者/工具话语、不能覆盖未闭合或其他 run 当前责任；错版本/错作品/交错恢复 fail-closed；
5. 先根据 R01 数据确定是“重复文本导致增长”还是“合法历史必须保留”，不能盲删历史；
6. 各 Provider 投影应当等价消费**同一覆盖语义**；缓存前缀仍按 VS-00I 验证，cached_tokens 属于 input_tokens 子集。

**协议注意**：目前 VS-00L 对 `covers.call_ids` 与 tool exchange 有严格约束，ADR-0035 明确会话连续性；若需要覆盖纯 user/assistant 回合或被替代 Scope，R00 必须先给出**现有 Compaction 可否合法承载的证明**。不能合法承载则先按真实需求提交 VS-00L/ADR 补充决策，选定唯一覆盖结构并迁移现有消费者，**不保留旧兼容分支**。不能把“只保留最新 Scope”作为绕过契约的快捷优化。



**R04 请求时点与版本顺序澄清（2026-11-18，实施前）**：Scope revision 不是跨 run 的全局排序键，新 run 的 revision 1 可以晚于旧 run 的 revision 9；三 wire 的共同展示须明确按真实消息顺序承接更新，而不是取数值最大。历史条目不随下一请求重标“当前/过时”。裸 compose/Replay 保留真实全序，不保证末项属于恢复的旧 run，也不因此调模型。实际 Judgment 请求须先恰一次组装已有会话历史，再核当前真实材料和运行归属，必要时沿现 append_scope_update 追加当前 run 范围；不能先比较局部旧段后把外 run Scope 拼到末尾。已是会话视图的主流程不重复 compose，不剥离未消费历史。writer/evaluator/plan/mission 已有无条件追加当前操作 Scope 的 owner 继续复用。版本数字保留既有生成规则，不另建全局计数或持久 current 标记；末范围相同但归属外 run 仍不得代替当前运行声明。原序/字节、合法 checkpoint、真实来源与执行门禁保持不变。

## 6. 响应链、工具协议与作者可见原文

```text
Provider raw response（原始 content / tool_calls / arguments / call_id / usage）
  -> wire 解码与 schema 检查（失败按原 call_id 纠错；不伪造）
  -> effect / target ref / work scope / version / budget 校验
  -> 系统权限与风险裁决（非模型自报）
  -> Orchestrator 逐步 gate / 作者确认 / 可撤销委托
  -> ToolResult、真实采纳回执、版本改变或明确无写入
  -> 同一 Canonical 追加工具结果/校验
  -> 作者可见 narration（模型原文字节） + status_message（系统事实）
```

**必须区别**：
- `model_suggested`：模型只是提出工具；
- `schema_validated`：字段格式合法；
- `effect_authorized`：系统确认该对象/动作处于授权范围；
- `execution_completed`：真实工具操作已成功；
- `candidate_created`：生成了待采纳作品；
- `canon_adopted`：经过合法作者决定或事先有效委托、真正提交并产生回执。
这些属于不同事实来源和时间，不能用一个 `status=success` 代替。

**内部标识与作者可见面（B86 缺口整体并入 B87 R06，当前 R05 交付的必要依赖见 B87 §16.19/16.23）**：`chapter:<uuid>` 等仅在结构化 ref 字段中出现，普通叙事和摘要使用作者能理解的名称；工具 narrative 字段不可夹带内部标识。遇违规**拒绝模型内容并回流有界纠错**，不把展示过滤后的文本伪装为模型原话。模型作者可见字节必须绑定实际 Provider 输出（`AgentNarrativeSource`、I1/N-NARR）；系统“本轮没有写入”等事实复用 ADR-0024 现有 `ui_cards.result_card` 独立通告，明确系统来源并随同轮结果持久恢复，不覆盖模型助手正文、不新增平行状态字段。模型作者叙述须先通过接收校验，再发布到作者面；未经接受的流式片段不提前展示，原 Provider 证据仍保留。模型自然语言校验消费同一规则源的机器协议字段/引用规则，不能把固定 UI 文案用语约束泛化为对合法姓名和小说分析词语的封禁。ask_author 的唯一正文是原生 question，非空 content 作为第二正文须拒绝纠错；选项标签独立校验且原字节保留。接受事件与最终 reply_record 透传同一个 author_narrative_source，按完整来源身份确定唯一展示归属，机械步骤摘要不得借用模型来源。不能把 `target_issue`、`capability_status` 先验预测塞给模型替其判断。

**2026-12-08 当前单主 Agent 前向裁决（作者批准 ref 收尾实施，覆盖上文退役接收机制）**：应用保证真实对象身份、读取范围、来源版本、执行权限和实际结果；普通创作协作使用作品名称、章序及业务语言，合法技术讨论、作者明确要求的标识和小说原文字节照常保留。此为所有现役模型材料生产者的统一原则，而非章节专属：机器身份、实际业务称谓、真实内容与来源资格各司其职且同源绑定，业务名不代替身份或授予资格。档案全部 facet 的实际完整覆盖条目以现 `source_refs` 的 ref/label/必要业务元数据及对应 summary UTF-8 字节区间绑定，未完整覆盖不授完整对象引用，不重复供应正文；机器分类不嵌入业务描述。正文读取、候选生成回执同样提供真实业务称谓与机器引用；搜索命中按同一实际来源快照取得章序、名称、引用及逐条片段，结构化命中事实与 source_refs 同源，不把 snippet 冒充全章。历史回查保持原始结构记录与明确历史身份，不改写原件；生成章摘要复用现 Operation.text_operation 真实应用材料来源、正文版本及章节称谓，不假造作者发言或独立创作 run。工具回执描述当时实际发生的动作，不冒充后续当前作者裁决；当前候选状态真源与作者采纳回归独立核定。现 Base 声明仅描述实际后续应用数据，不预告未供应的预算/权限字段；主 Agent 角色规则明确作者协作表达与已知/未知事实，不靠提示代替实际材料资格、安全、采纳事务。旧自然语言拒收/有界纠错、旧 AgentNarrativeSource、独立复述和预发布门禁不恢复；模型文本按现真实来源原样交付（含流式），系统通知独立由现 Presenter/真实业务效果生成，不以词面拦截或 UI 替换制造通过。章节序号口误、附加解释或内部称谓的模型生成偏差进入后续真实创作质量改进；实际引用越界、错误来源/权限及写入仍属应用缺陷，不随语义验收限域而放宽。R19 ref 材料资格核心能力以当前真实 SQLite/Tauri/Splash 既证结果及本次直接回归结案，历史 FAIL/PARTIAL 不改签，受影响实际集成归最终同源回归，不重复旧强制语言样例，不宣称模型永不出错。

**2026-12-08 作者批准：B87 作者裁决事实供给与旧材料当前资格闭环（与 B91 运行生命周期分责）**。Work 是权威作品及候选裁决范围，Session 是真实交互历史，Run 是目标/授权下的执行过程；不因候选、交互或无活跃 Run 虚构一次运行，不强制等待或恢复。作者在真实操作会话提交 accept/edit_then_accept/discard，沿 AdoptionRepository 同一事务写作品效果、既有 Interaction.adoption_state 及实际动作事实；复用 interactions 非对话来源（system/artifact，source_ref 为准确候选 ref，turn_id 为真实 action_id），记录实际操作 session、原候选 source session/turn/interaction/工具来源、裁决类型/状态、真实作者改写和实际效果定位，省略重复整章正文；这是不可变的发生事实而非第二候选状态真源。失败/回滚/已裁决重发不新增成功事实。展示对话只消费 user/assistant 原消息，不把非文字动作冒充聊天气泡。不得追造历史中未记录的裁决时间/操作会话。

实际请求准备沿 SessionHistory 的既有 owner/phase/expected_sequence 边界，读取本会话已提交的动作增量与当前实际窗口可见提案精确身份关联的同作品动作（使用 session_id/source_ref 已有索引，不调用全作品 inbox 或让模型自行查询候选）。按真实动作 identity 去重，已存在 canonical 供给不重复追加；与观察资格变更统一准备顺序，新增 `scope_update` 的 author_decisions 属历史交互事实，不是新的主动 Base 或授权，不改历史原候选，不授当前作品事实资格，不把提交时效果当后续当前 canon。原始动作不依附 Run，实际后继 Run 内的 canonical 记录仅证明该事实被供应的时点；跨会话不复制对话历史。现只读 checkpoint 不覆盖作者交互；不得以普通 Scope 替代逻辑删除独立裁决。已失效的直接观察在实际发送视图用同身份/版本的失效凭证代替旧业务内容，不改 canonical 原件、不破坏原生工具配对、不阻断明确历史回查；原作者/模型文本原样，模型偶发错误不保证为零。实际发送前资格及已提交裁决是该准备快照，采纳事务另核最新版本；不跨网络锁库。独立验收：35→作者改42→作品再改45，舍弃不写入、失败/重复零成功事实、同作跨会话真实裁决、异作隔离、实际窗口去重/旧Base不被替换、三 wire 与只读历史、计量及提交冲突。B91 单独承接交付、等待、继续/直接完成、多个问题及预算终止等缺口，不作为 B87 全部前置。

**B87 裁决事实供给反例收紧（2026-12-08）**：候选裁决的权威始终是同一现役 `adoption_state.resolved`，新增动作记录证明实际发生会话及时间，不使尚未记录该动作元数据的真实已裁决候选失去事实资格。当前实际供应提案必须按 work/session/turn/原生 call/候选身份关联，同一读事务先取真实动作，未有动作记录的已存终态仅从现有裁决投影取得 `recorded_resolution`（无操作时间/会话/id 的推断），不回填或改写作者数据；已知原件的当前正式版本仍由作品读取核定。同一候选终局只有一次，按实际 artifact_ref 去重，避免一个裁决由两条来源重复供应；只读现会话增量与未供应的可见提案相关回合，不调用全作品 inbox，不增候选查询工具。已有真实动作与已存裁决采用同一基础事实投影，供应引用绑定真实 Interaction，保持 Base、历史原件及现资格机制。独立反例：已存在的同作已裁决候选但无独立动作记录、不同会话/回合/call/作品误绑、已知动作优先、不重复、未知元数据不造假。

**R06 能力称谓供给（2026-11-24，实施前裁决）**：现 AuthoringTaskPolicy.operation_data 继续从原能力 registry / 既有 profile 形成机器 name、效果及读写域等定义；只对 Common.AuthorVisible.Display 已在 capability 域明确登记的 name，旁列同源 display_name，未登记项不补泛称、不删除合法能力。display_names.json 及其既有生成物仍是唯一称谓来源，不新建词典、别名解析或能力实体。该显示元数据仅进入新 transcript 的 application_base；实际能力身份、当前 Scope 许可、执行校验与全部 refs 继续使用原机器值，显示名不授予执行资格，也不回填或重写已有 transcript。规则文案、工具 schema、唯一作者正文字段、原字节接收和两次交换预算保持；本次纯材料变化不为改变 policy hash 而升级静态规则版本，完整请求身份以实际 IR / wire 与冻结源码核定。现效果说明已经是自然语言，因此缺少显示名只是待验证的有限原因；须先核新 WR02 首次真实请求收到该字段，再独立审读作者说明，不能以字段存在或单测通过证明 R06 语言问题已解决。

**使命接收（B87 R06，2026-11-21，实施前）**：chapter_mission/planning_mission 的唯一作者说明是原工具参数 author_reasoning；原响应 content 只能为 nil/空串，非空（含仅空白）作为第二正文拒绝，不作优先选择或失败回退。现 ChapterMissionService 先核既有闭合工具 schema、同次原始工具调用及所有作者可见原字段（author_reasoning、statement、must_advance[].text、must_avoid[].text）的资格，再绑定依据并返回接受结果；两个现役 flow 仅对该成功结果落暂定、发布 mission_derived。失败沿现 NativeToolExchange 原 call_id 和最多两次调用的纠错路径，原 Provider 响应及失败回执保留，末次失败不生成成功使命；技术失败继续沿 VS-00E I-M4 诚实降级，不误宣称整轮零候选。ChapterMission 的构造、持久恢复与作者改写只用 trim 判空，模型原文字段及已有依据标签保留字节，身份/状态规范化职责不扩面。废除旧同名 envelope 解包及双正文兼容，不新增循环、状态或领域对 Common 的依赖。

**R06 使命材料同源绑定（2026-11-24，实施前裁决）**：本次 name-supply 实模已证明三个实际读取 ref 合法、但持久使命缺 basis_label。ChapterMissionService 改用 NativeToolExchange 已有三参接收接口，以同次 prepare 后真正发送的 actual_request 为准；初始使命材料只按实际供应资格消费，读取材料只来自该请求可见、可用的 Observation，不能从累计目录、隐藏历史、未来请求或最新 DB 补依据。沿现 AuthoringTaskBuilder.request_read_materials 与 ChapterMissionInputs 的材料事实派生具体作者可读依据，ref 与材料文本/明确对象名称来自同一条实际记录；basis_label 是材料依据，不是 capability display_name、ref 别名或通用占位。保留版本、页段、coverage 与 omissions 的差异，同 ref 多份材料不得后写覆盖或借名称升级为完整读取；不把观察全文重新投喂进 mission_inputs，也不复制一套材料注册表。

ChapterMission.bind 的独立 known_refs 与可缺省 label_fun 接口退役，同批迁移唯一生产调用者和现测试；绑定消费现有材料条目，未知引用继续沿 I-M1 dropped，已获资格且被实际引用却缺可追溯依据的条目明确失败，不产生残缺 model 使命。from_author 的作者自主条目保持原独立路径。工具 schema、唯一作者正文、原字节与有界模型纠错保持；解析成功后才在 application 完成材料绑定，成功才 complete/发布，装配/绑定失败复用现 AuthoringSession 的 failed 原调用闭合与 retryable=false，不扩 NativeToolExchange、不新增模型回合。实际 Writer 消费必须保留依据的覆盖限定，不能把 long label 尾部限定截掉；读侧证据同批从同次 canonical/实际请求前缀核定，不能让产品为迎合旧 reader 重复供应材料。该修复不把更早判断中的“完整计划”误述当作已修复，R08/R17/R18 原归属保持。

本次同源绑定的存在性补核：AgentObservationAssembler 生产观察，RequestIR.Scope/Observation 定义请求与可见性，均不等价于 application 的已读材料投影；将 AuthoringTaskBuilder 原 request_read_materials 整段迁入纯 AuthoringReadMaterials.from_request/1，使命绑定与原任务材料组装两个现消费者直接迁移，旧入口与专属副本退役。既有 basis_label 概念可作为本次中间材料依据元数据，进入闭合 AuthoringTask 材料投影前移除，不成为新的模型返回字段；版本、页段与遗漏保持原事实，不增同义状态。ChapterMission 的 Writer 依据消费退役整体 short 截断，源头只使用具体材料依据/明确名称而不复制整章正文，避免长名后覆盖限定丢失。

既有 WorkArchive 多来源详情/档案页不一定有 facts 名称，不能因此把已实际供应的合法材料全部降权。此类读取仅按 coverage.sources 中唯一精配 ref 的既有 offset/returned_graphemes/total_graphemes，构成该条目实际原文字符范围的依据，继续保留版本与遗漏限定；与章正文页段同理，不拆猜整体 summary、不按 ref 造标题、不广播一份总说明，也不增加 producer 字段。

同一 WorkArchive 的单来源 facet 页（如现 stats）已有 coverage.summary 的 typed 字符范围；明确 facts 名称仍优先，否则只有当前叶实际 source_refs 唯一且精配该 ref 才能消费该范围，复用同一合法范围校验。不能回退复制整页 summary 到各使命 basis，使后续 Writer 重复收到原材料；多来源不能借用整页范围，缺失或无效范围明确缺依据。原 B39 三 wire 的材料只供一次断言保持，不因新标签改小验收范围。

AuthoringTask.materials 现闭合合同要求 ref 唯一，不能把同 ref 的多份读叶直接重复写入该列表。AuthoringReadMaterials 保留各实际来源供使命绑定；ATB 的现任务消费者按 ref 保序汇合元数据，每份实际覆盖、遗漏与已知版本在 omission_note 中保留，只有全部版本一致才保留单一 version，只有所有来源均明确完整且版本无冲突才可标 complete?=true。未知或冲突不得选首项、末项或冒称最新；实际材料正文仍留原请求，不复制 basis_label 全文进任务元数据，不改变唯一 ref 校验门。

**探索输入的双面身份（B87 R06）**：在现 ExplorationService/WorkArchiveService/ChapterListBudget 责任内，将候选章与目录条目保留在已有结构事实面，引用、版本和续页控制沿已有 source_refs/versions/coverage/next_offset 传递；普通 summary/omissions 只表达名称、内容、覆盖和不足，不再嵌 ref 索引或 JSON 查询。正文内容仍完整按原页预算供应，预算按实际投影计入，不把成本藏入另一字段。B24 §1.1 的旧文本索引/footer 由此替代，唯一寻址、同章续页及跨作品拒绝不变。旧 Provider/AX 原件不改写，TurnResult/UI 不设过滤器。

**R06 可证明范围**：共同 Text 接收门负责机器协议与身份形状，AgentNarrativeSource 负责原字节来源；两者均不是一般自然语言事实判官。原 role-03 完整原句为“修订主档案字段前必须读取该 ref 的详情作为当前基线，目录信息不足以支撑修改”，当次 action=explore，证明技术化指代，未证明未读却声称已核实。该路由按现 explore 闭合契约不产生作者正文；精确原句作为该接收边界反例，另核真实材料对未读/partial/stale/跨作品声明的约束。普通创作说明与作者主动技术讨论以独立正反例和有限真实场景审读核验，保持原文；不添加 ref/基线/seq 等词黑名单、隐藏模型审查回合或万能语义门，也不将来源有效和结构通过写成普适语境正确。R08 一般意图判断、R17 system 生命周期及 R18/R19 文学/全局评估保持原批次责任。

**系统质量类别标签（B87 §27.7，2026-11-25 前向裁决）**：quality_gate_ref/quality_gate 是结构分类与审计值，不是模型作者正文。现 CARD.qualityReview.gateLabels 的自有属性命中时显示已登记作者标签；非空未知类别（包括继承属性同名值）显示同一 owner 的 unknownGateLabel“质量问题”，不得去前缀、改大小写或将原内部类别直接显示为徽标。缺失类别保持现无徽标行为。原 ref、finding 身份、summary/reasoning、证据原句、严重度、action 与选择关系均原样保留；作者正文主动讨论技术词也不得被改写。该显示投影不把未知类别冒充已知类别，不授予执行或采纳资格，亦不将未知 block/confirm 降为 warn。现专业接收合同仅要求非空字符串，本裁决不收紧该值域、不制造未知类别的兼容解析或模型纠错；类别注册语义仍由其专业契约负责。固定 UI 标签通过现组件与真实 Tauri 机制验证，模型作者内容仍以原真实 Provider/IR/页面链核定，原有失败截图及 summary 不回签。

**现役判断与计划的单一正文（B87 §27.5 前向裁决，2026-11-25；R08 N4 2026-11-28 作者批准职责解耦）**：普通 reply 与会话控制工具 propose_creative_directions、propose_work_profile_revision、report_capability_gap 的唯一作者正文是同次 Provider 原生 content，按各自既有交付义务必填。2026-12-04 R08 M18：register_author_content 与 execute 共用可选过程说明契约，业务交付由真实来源保真物化/复用结果独立验证；提供的说明仍只能来自同次原生 content，缺失不得合成模型正文。judgment_decision.execute 是执行建议而非最终交付：同次原生 content 为可选过程说明，仅 nil/空串表示未提供；已提供的正文仍须通过原字节与作者可见校验，不能清洗、拼接、回退或把 dialogue_goal 当作者正文。execute 的工具、目标、作品、版本、范围、条件授权、字段形状、真实观察和原调用身份仍独立严格校验，非空正文不授予执行资格，缺失过程说明不触发纠错。无过程说明时不产生模型叙事来源；保留真实执行判断与观察证据，过程事件可使用明确系统来源的机械事实，最终结果须来自实际执行及既有结果/候选交付，不编造模型说明、不产生无结果的成功回合。author_reasoning 在会话控制工具闭合 schema 中退役并拒收，不恢复双源。其余必填正文缺失或提供不合格正文仍沿原 call_id 有界纠错；现预算与重试规则不改。普通 reply 的既有处理不在本次扩大修改范围。

ask_author 保留 question 为唯一正文；直接 explore 仅有结构化读取请求，不产生作者正文；两者的非空 content 继续按原契约拒收。agent_plan_draft/agent_plan_revision 与 chapter_mission/planning_mission 的 author_reasoning 保留为其领域工件说明，content 继续必须为 nil/空串；同一计划工具在判断内联与独立 Planner 的合同完全一致，不按入口另选通道。来源选择由工具职责预先确定，不读文本好坏决定；AuthorVisible.Text、实际目标/权限与原生工具校验门保留，不添加工具名词表或隐藏模型审查回合。work_profile_revision 的 normalized 参数不再复制 author_reasoning，现候选 rationale 直接消费已绑定 judgment.narrative；其他下游仍消费原 narrative/narrative_source，不新建作者正文实体或来源表。

计划选择、结构与说明仍由现 agent_plan_draft 单调用承担；judgment_decision 的 plan 动作、reason 以及强制双工具组合不恢复。run.goal、计划版本/已完成前缀、inline_plan_meta、plan_drafted/plan_revised 与作者采纳边界保持。合法只读计划仍保留整体作者说明，直接读取仍只发系统进度，不制造作者来源。双正文旧失败与旧裁决保留在原 B87 记录及 Provider/IR 原件，不能前向套新合同回签。此变更解决会话正文与控制参数的竞争及消费职责，不承诺任意自然语言语义可机械判定；必须通过新源码的 C9/WR01 有限真实场景逐句审读，不以换字段或自动检查通过代签 R06。

**原生调用接收错误归因（B94 CP2d2，2026-12-06）**：实际 Splash 响应把工具调用 XML 写入原生 content，tool_calls 为空；既有拒收机制正确，但将该情况折叠为缺少作者正文，使纠错无法表达真实违反的传输契约。沿 JudgmentProtocol 唯一接收边界，在正文/操作解释之前复用既有伪工具标记识别，明确拒收 `tool_call_in_content`，回流当前原生 tools/tool_calls 契约及合法选择；真正空正文仍为 `judgment_narrative_required`。不解析 XML 为操作、不补造调用、不扩大预算、不新增接收链；保留原始响应与原作者意图，合法纠正后的原文按既有来源绑定消费。真实失败不因纠错机制修复回签为 PASS。

**判断 action 的职责边界（B87 §16.25/16.26/16.27 裁决）**：explore 只表达实际读取请求，不要求且不接受 dialogue_goal 或 author_reasoning 等作者正文字段；执行动作仍以非空 dialogue_goal 服务真实创作目标与范围，注册和能力缺口工具的同名字段按原职责保留。JudgmentDecisionToolContract 是完整 action 分支、字段说明、示例与动作纠错的唯一 owner；JudgmentToolContract 组合工具目录并持有通用闭合接收及字段错误详情，按原始 action 消费同一分支，不相互回调；保持根 object wire 形状，公共required仅action，execute自身仍要求非空goal/capability，作者正文按本节会话控制工具的原生 content 合同接收；完整分支接收拒绝跨分支字段及未知 action，不能从平面可选字段推断另一分支被接受。原始非法参数保留并回流原有有界纠错，不清洗后接受；explore 的规范化结果不复制无消费者目标，也不创建narrative/narrative_source/reply_record；完整Provider参数和来源验证、真实计数与观察闭合保持。作者说明服务作品、实际材料及创作目的，真实歧义只有影响作者判断时才解释；不得要求逐步复述内部观察或绑定过程。此约束不新增一般词禁用或模型原文改写，真实语言效果须经独立模型场景审读。 Responses 在现投影处显式发送 strict:false，避免供应商默认严格化将平面可选字段自动升为必填；应用完整分支校验保留，其他 wire 不新增无需求的严格配置。

**执行目标字段的值域（B87 R08 §19.17，2026-11-23，实施前裁决）**：pending_artifact_ref、adopted_content_ref、character_ref 在固定公开 wire 与完整 execute 分支中均可省略；出现时使用已有非空字符串契约，不接受 null、空串、仅空白或非字符串。真实目标存在性、能力归属、完整观察、版本与授权仍由现 JudgmentProtocol / PendingArtifactWorkflow / CharacterProfile 接收和执行边界核验；省略不等于自动选定目标，内部 normalized map 的 nil 不属于原始 wire。字段归属及非空要求继续由 JudgmentDecisionToolContract 的同一字段说明派生，execute 的 schema 纠错也复用该说明，避免提前拒绝后丢失“不适用字段须省略”的指引。adopted 修订专属指导仅消费原参数中的真实 capability；未知或多余字段不能触发另一能力的目标指导。公开 minLength:1 由现本地字符串判空规则补足仅空白拒绝，不声称供应商原生校验等价；非空 ref 原字节保留。非法原始参数逐字保留，沿原调用闭合且最多两次实际交换；不得剥除 null 后接受、trim 后重绑对象、扩预算或新增纠错环。三种 Provider 投影沿现入口使用同一静态 schema，Responses 保留 strict:false；升级改变工具字节和指纹，只证明新版本内稳定，不复用旧源码的验收绑定。该收束修正已证明无成功消费者的空引用表示，不证明能力/对象语义已被模型正确选择，也不替代 R08 的真实页面验收。

**只读取材的共同预算（B87 §16.24 回归裁决）**：单个计划包装不改变读取资格。直接explore与只读计划内联共用同一纯资格政策。存在性审计确认AgentRunBudget只管已起草计划的执行成本与作者上限，ChapterListBudget只管目录投影，均不能承载读取资格；将已从DialoguePlanningService收拢的2次普通读取、最多8次真实续读、开放工具和计划只读分类从执行服务分离到单一ExplorationPolicy，原位置实现退役。ExplorationService继续拥有真实读口、稳定目录及同源query/续页坐标比较，Policy仅消费其纯接口而不执行读取；Scope预算形状保持，不新增配额状态、循环或登记表。JudgmentProtocol在接受前按整批实际读取步骤校验，DialoguePlanningService执行边界再以当时真实observations重算并调用同一门禁。context_assemble/character_roster已准备的机械步骤不消耗读取额度；其余实际读取不得超过当前剩余额度，当前只允许续读时最多提出一项，且须对应上一真实页的next_offset。尚未执行步骤的预期分页不能提前授予额外续读额度；不通过的计划按原call_id失败闭合并有界纠错，不部分执行、不隐式重置预算。包含创作动作的计划继续走现JudgmentPlan运行时与效果门禁；只读取材完成后回到判断，不为适配旧测试伪造创作或重规划。

**现役创作返回的接收资格（B87 §16.23 裁决）**：模型返回 used_context_refs 是待验声明；现 CreativeProvider.Real 在同次 NativeToolExchange 接收口，基于 Operation.prepare 后实际发送的 IR，复用 RequestIR 引用资格判据核 used⊆Base∪Observation。坏形状、未读、跨调用和 source-only 作者引用不能被过滤成空声明或升级授信；错误保留原输出与失败回执，进入既有有界纠错，未接受候选不外发。事后 EvidenceUsage/unbound 只是审计，不代替接收门禁；其原生观察集合也须消费同一 RequestIR.usable_observation_refs，包含已登记、实际可见的 content.observation_ref，不能在接收成功后又因只读 source_refs 而将合法观察身份记为 unbound；应用读取仍归 Base，不向任务材料或 Base 补登观察身份。接收时的 Observation 资格须来自该次请求经过现 Compaction 投影后仍实际可见、有效的观察，且引用已登记在同请求中；独立 observation_refs 目录、只含tool/query及空facts的关联元数据、失败聚合下的成功叶、失效/不可用结果和已被覆盖的旧观察均不能授信。沿现 AuthoringTaskBuilder.read_content? 的实际供给判据迁入共同 Observation owner，供接收与事后材料归属共同消费并退役原副本；有真实摘要或事实计数的空读结果仍是观察，不以正文非空替代是否已读。ok/partial/truncated 中实际已供应的部分可作为使用声明来源，原 coverage、omissions 与状态仍须保留，不升级为完整读取；stale/unavailable 不能授信。复用现 RequestIR.Observation 的可见遍历与 RequestIR 的集合资格判据，不把新返回声明的当前可用性检查混进历史记录完整性校验；Base 引用也不因历史存在观察而被错误要求必须使用观察。现 creative item 的 rationale 是给作者的说明，复用 Common.AuthorVisible.Text 的现有结构资格；title/body 的创作职责独立，不施加一般词封禁。应用生成的角色卡工程 rationale 在已有 Presenter.body 完整表达效果时退役，不增补平行说明或来源。共同短语言规范继续由 Common.AuthoringSemantics 统一承载；本轮判断、续行与独立计划调用沿现 system 供应 author_narrative_rules，相关工具字段只说明其独有职责、来源和动作状态，不再复制共同规则。Writer 在既有 IR 上追加 static_block 与独立构造请求的两个入口由 R17 审计迁移，本轮不新增省略规则的渲染接口，也不宣称所有 Writer 请求已单份供给。接收门禁与通用质量标准不变，不新增规则仓库或反向依赖。

**统一主 Agent 的来源证据收口（2026-12-01，作者确认目标后的实施裁决）**：分别保留实际供应集合、原始模型使用声明、应用核定的执行源范围证据。缺少 `used_context_refs` 仍为 unknown，显式空数组表示没有声明材料使用，不等价于已证明未使用；不得归一为相同值。一般无特定来源义务的创作仍可不声明。原生章首稿/续写与待采纳正文修订是依赖现有材料的任务；模型须说明真正用到的相关材料，至少声明一个属于应用已核定的目标读页的真实 `content.observation_ref`，而不是只引用已供应目录、无关材料或全部 supplied refs 自动补齐。所有声明仍逐项核同次实际可见集合；应用依据既有 ChapterReadEvidence 同次完整章/空章/已选段/完整候选证明输出对应实际 observation refs，局部只取与已选段覆盖相交的读页；这是执行依据，不是模型认知证明，也不强迫声明所有核定页均被使用。接收与 adapter 共用现 CreativeProviderResult 原生接收门禁及同一次实际请求，已证的声明缺失/无关/越界反馈沿真实失败回执与有界纠错返回；不得修改原声明或额外造质量循环。旧专业调用不借此冒充原生证明，缺声明如实 unknown。现 EvidenceUsage/TraceSummaryProjection 共用 actual_request、真实候选 provider_call_ref，独立展示供应、声明及核定执行源读页，修订也走同一证据投影；不新增持久表、独立 Agent 或第二来源真源。正反例：真实章/候选页声明、合法无章不声明、遗漏/空/仅无关真实 ref/越界/未读或过期目标/错段均按各自语义判断，原授权/字节/预算保真。HO5 是声明边界核验，不宣称模型实际认知被证明；既有真实缺声明批次 unknown 保留，不用新规则倒签。

**U3-D1 新角色创作（2026-12-02）**：普通新角色设计直接开放主 Agent 的 `character_design` 原生候选工具，沿既有 `character_seed` item 合同、真实 AuthoringTask/作品范围、实际 RequestIR 引用资格及 TurnExecutionService 统一接收/执行门交付；不允许旧 `judgment_decision.execute(character_design)` 把创作接管给另一个 Writer。作者要求先读角色阵容时，由主 Agent 请求 `archive_read/characters`，真实观察回到同一 System 的后续请求；空目录是有覆盖的真实事实，不等于角色详情已读。不强制普通新角色任务读取无关资料。复用原候选与独立采纳、角色身份、作者原话和模型原始字节合同，未采纳不得写角色档案，不将新角色创建解释为既有角色修订或未解歧义的替代动作。接收与 adapter 继续消费同一原生候选结果，不新增执行主控、角色状态或旁路。旧专业 profile 的剩余计划/显式入口消费者仍须在 U3 中核定并迁移，不能据普通入口完成签全部退役。

**U3-D4-2 主 Agent 的计划与交付续行（2026-12-02）**：`agent_plan_draft` 与 `agent_plan_revision` 均由当前主 Agent 提交，后者只对同 run、goal version、当前已接收计划开放；沿 AgentRunServer 的同一结果提交事务变更 AgentPlan/version、真实计划事件及重规划额度，不切换 System、profile 或 grant。新目标不继承旧计划资格，新计划版本继续递增。模型继续按实际材料选择读取、创作、修订、回复或询问，不由计划 cursor 执行工具。`operation.current_plan` 仅投影当前有效计划，`operation.delivered_candidates` 仅投影该 run/goal 的已提交真实交付回执。原生创作工具可用 `plan_step_ref` 指定当前未交付的义务（同能力/类型的多个待完成步骤必须明确绑定，错误/已交付/旧目标 ref 拒收）；它不是工具授权。实际执行、来源、章卷身份、质量、采纳仍经原门。已有计划的候选交付继续回主 Agent，普通无计划创作可用 `continue_after_delivery: true` 表达尚需后续行动，省略时保留单产物直接收束；不把 D3 单一作者动作放宽为多次修改。主 Agent 最终回复不得以未交付的当前创作计划义务冒充完成；修订计划可调整未完成义务，不得改写已交付义务。交付状态及回执从实际事务与现有 AgentObservation/AgentRunStepRecord 派生，保留原候选与真实 pending 身份，不新增队列、持久实体或平行执行器。部分读取不冒充全量；恢复和取消遵循现有运行 owner，离线失活不擅自复活。旧专属 flow/role、机械语义 cursor 与其余真实消费者的退役归 D4-3；完整桌面目标调整/恢复/跨作品与实模验收仍按 D4-4/U4。

**D4-3 计划进度和暂停**。已接收的计划按同一 run、目标版本、已提交执行步、读取或交付的来源归属投影进度。修改已有计划时，已完成项保留实际定义和相对顺序，一份读取回执不能同时证明两个重复计划项。没有真实程序游标的主 Agent 使用这些步骤状态作预算选项和恢复依据。当前任务被作者暂停时保留已发生的 Provider 事实，工具启动只在准入成功后发布。

作者选定部分步骤时，只能用本轮读取回执核销选定的读取步骤。其他必要取材保留实际观察。对明确指定页面的查询，实际返回该页即可履行该次读取；已供材料的范围仍以同一观察的来源、版本、覆盖区间及续页坐标为准。



**R08 候选纠错的完整反馈（2026-11-24，实施前裁决）**：同一原生候选响应可能同时违反独立约束。现 CreativeProvider.Real 的候选结构/条目接收与 used_context_refs 资格分别消费原响应和本次 actual_request；不能因另一处候选字段缺失而跳过已能独立核实的引用错误，使唯一的两次调用窗口逐轮才暴露一个错误。复用 CreativeProviderResult.errors 列表，按原接收顺序保留主错误，并将本响应已证成的独立错误一次写入同一 call_id 的现 validation detail 与纠错 message。errors 只是现结果列表在既有开放 validation detail 中的同源投影，不成为第二错误真源；没有新错误主模型、工具输入或持久字段、循环、预算或资格门。NativeToolExchange 的原始响应、失败闭合及最多两次实际调用保持。

独立引用检查先要求原 arguments/self_report/used_context_refs 具有既定合法形状；无法解析、错误容器、非数组、混入非字符串或空白等仅报告已证的结构/形状问题，不过滤、补空数组、猜造引用或继续依赖完整候选的应用校验。合法形状的引用只按当次真正供应的 RequestIR 判据检查，作者消息 source ref 不自动成为 Base/Observation。全部既有结构、条目、范围、唯一引用资格和应用校验通过后才交付候选；错误聚合不发布部分成功产物，不改模型原字节或扩大材料授信。该机制只保证反馈完整性，不保证模型一定修对，也不能代签 R08 其余语义场景。

**Base 的实际供应归属（B87 §16.24）**：已有 Operation/AuthoringTranscript 的 base_refs 参数由实际材料 owner 给出，须以同名元数据绑定到真正承载材料的 canonical application_base 或 scope_update 消息，不能只并入累计目录。此绑定定位既有供应事实，不创建新材料实体；IR.refs.base_refs 仍是历史登记索引，当前可用集合由现 RequestIR 对 Compaction 后可见消息的明确绑定与登记集合求交，Real 接收和 TurnExecutionService 审计消费同一投影。普通 source_refs、作者/模型/工具消息、checkpoint及纯职责说明均不能替代 Base 供应；缺少绑定不从历史目录、业务 payload 或关联来源猜回。首次操作的材料属于初始 Scope 时，绑定该 Scope，不能复制到永驻职责 Base；纯文本操作的实际材料可直接绑定其 application_base；带材料绑定的消息不能没有内容块，application_base 还须只包含实际会投影的非空白文本，不能以被投影丢弃的结构块冒充材料。计划、使命、专业写作及当前判断均复用现共同构造入口，不新增各类业务 payload 的 Base 解析器。应用 planned_exploration 的供应仍须共享现 Observation 状态/实际内容资格，失效、不可用或仅关联元数据不得因登记了消息绑定而升级。相同 ref 只要仍由另一条可见实际材料消息供应就保留；所有供应消息被覆盖后即不可再声明。当前真实材料消费以 select_supply 形成的供应事实及 usable_observations 等实际读口为准；历史 refs 校验仍在 RequestIR.Transcript.validate 内完成。2026-12-10 退役无生产消费者的 validate_used_refs 包装，不把历史登记冒充当前可用材料。历史原文、压缩选择器和已有登记不改写，持久消息完整保存该事实，不加历史兼容推断。

**外部请求证明与作者身份（B87 §16.24）**：外部 reader 复用同次 ProviderCall/ProviderRun 的完整 canonical 可见前缀与实际请求逐条配对，角色、来源、顺序、工具展开、Scope 完整 JSON 与 checkpoint 选择/覆盖均有对应；不能用应用消息子序列、文字前缀、全文相同或出现标记代替完整证明。会话历史中的初始 Base 只取该 ProviderRun 所属 agent_run 的 Base 并供应一次，其余消息原序保留，原始行和覆盖证据不改写。Base 的明确绑定与同次登记集合只有在上述配对成立后才授信；作者可以完整引用应用材料，不因同文碰撞失去真实 author 身份。可选首条 system envelope 不授 Base，也不能据此声称其内容已全部逐字核实；未知块或不支持的混合 checkpoint 形状明确失败。成本 reader 与 R05 验收共用这一作者定位，已核定的本轮 user index 优先分类为 CurrentAuthor，计数/occurrences/Scope 统计保持同一归属，实际请求原文与总字节不变。此规则不替尚未具有完整 canonical 证明的其他历史批次补身份或签通过。

**交换预算与实际消耗**：沿VS-00L §16.7保留两种已有语义：provider_call_budget为本次操作允许的上限，execution_counts为session记录的实际消耗。Writer的接收纠错属于同一NativeToolExchange，不在外层再开循环；TurnExecutionService的trace预算须消费该既有交换owner返回的有效上限，不能仅因存在Provider回调就写成1，也不能把实际重试次数回填预算。一次成功与两次纠错可有相同允许上限、不同真实消耗；原始调用身份各自保留。运行流程统一通过现AuthoringSession的实际计数投影消费trace_summary.execution_counts，不再从trace预算求和或按工具名猜成1；五份预算求和副本、角色设计硬编码与确认流程的局部getter收敛到该唯一投影。缺失实际消耗不以预算补造，AgentRunServer仍按实际步增量与真实Provider事件下界累计，不改运行累计owner。

**引用与错误**： `alternative_operation_refs` 必须为本轮现能力、实际开放探索或当前 profile 判断工具中的真实操作 ID，面向作者的描述进入该会话控制工具的同次原生 `content`；`used_refs ⊆ base_refs ∪ observation_refs`；不允许跨作品伪引用、未查实空列表、无 call_id 的假 Observation、tool 伪 XML、同一调用仅局部闭合。不合法必须拒绝/明确失败与必要可恢复状态，不能吞掉错误或绕过门禁。

### 6.1 输出通道与工具结果的硬约束

- **作者可见通道唯一（旧历史依据）**：复用 `submit_tentative_artifact`，作品正文来自原 `items[].body`，作者创作说明来自原 `rationale`，引用声明来自 `self_report.used_context_refs`；不新建 `write_candidate`，也不把候选包的 `change_reason/coverage_note` 再增为同义作者字段。（2026-12-19 对账：该旧 `submit_tentative_artifact` 入口已由 §14 的 `propose_*` 起草/交付与真实交付约束取代，本条只作历史依据。）工具调用另带非空 content 按现接收合同拒绝并回流原调用有界纠错，不选择、清洗或拼接两份正文。区间替换与作者编辑的现役字段和验收边界见 §6.2；既有观察 coverage_note 的材料说明职责不变。
- **工具结果 envelope**：所有工具结果必须为 `{ok, data, error_code, message, retryable, observation_ref, budget_after}`；失败不得伪装成成功，`retryable` 必须真实；应用校验/执行/采纳事实不得合并为一个 `success`。
- **流式一致性**：本项目 HTTP 请求 `stream: true` 时，wire 证据必须来自实际 SSE，不能以应用重组 JSON 冒充原始流。三类 wire 各按自身协议判定：Chat Completions 为 `chat.completion.chunk`/delta、`finish_reason` 与 `[DONE]`（支持且请求 `include_usage` 时另有 usage chunk）；Responses 为带类型的 `response.*` 事件，区分 `response.completed`、`response.incomplete` 和失败；Anthropic 为 `message_start`、内容块增量、`message_delta` 与 `message_stop`。不得要求 Responses/Anthropic 产生 Chat 专属字段或 `[DONE]`；缺用量不能伪填实测 0，流中断不能当正常完成。依据与现役归属见 §12。
- **实际 HTTP 内容审查（2026-11-27 作者明确）**：发送与收到的原始报文是独立分析对象，不只是内部结构测试的附件。受影响代表场景按实际请求逐项核消息 role/原文/来源/顺序、System/Base/Scope/History/Author/Tool 的职责与内容必要性、材料与授权事实、原生工具定义和推理参数；按同次实际响应核 SSE/非流式原件、终态原因、用量、内容及原生调用/校验回流，继续追踪真实下一请求与作者效果。原始字节保留，可读格式化与重组明确为派生视图；同 ProviderCall/ProviderRun 配对，区分内部结构、wire、传输完成、应用接收/执行、目标完成；字符/字节/实际 token 与缓存分别核算，未知不补零。复用原采集器及独立验收场景，有限同条件 A/B，不凭长短删规则、不把受控响应代实模，不新增运行时状态、日志体系或独立任务。执行细节和基线原件见 B87 §106。
- **协议包结构化**：`application_base`/`scope_update` 的 goal/target_refs/permissions/budget/coverage/output_contract 在应用内部是结构化值，wire 只是序列化视图；工具越权、预算耗尽、target 不在 observed_refs 等校验读内部结构，不读模型复述。
- **decision 不塞给模型**：应用解析 `tool_calls` 生成 `decision {type,target_ref,tool_call_id,modification_scope,source_refs,evidence_coverage}`，与 tool result 一起进入下一轮 loop；HTTP 响应不新增自定义顶层字段。

### 6.2 R05 章正文修订的来源区间与候选正文（实施前裁决）

**2026-12-08 当前架构裁决（作者批准 C9 实施，前向覆盖本节历史结构）**：以现单主 Agent、Draft/Scene 阅读投影、候选及采纳事务为唯一机制。`propose_prose` 明确 `create / append / replace_scope / replace_segments`，删除缺省整章替换及隐式回退；`prose_fragment` 仍是一份候选、一项作者裁决。现有读取按真实当前章的 scene 顺序、选定 accepted draft 身份、revision 与原始字节派生 `base_hash`，正文内容 `source_hash` 保持其原义。`read_chapter` 以有界原文片段（物理行边界、长行分块与实际分页边界，保留所有字节）提供短 `segment_ref`；引用仅在该 chapter_id+base_hash 下有效，由应用确定性解析为真实 draft 的原始字节区间。分页仅供应实际完整可选区间，截断部分及跨场景阅读分隔符不是可编辑引用；同一读页不重复供应正文。无持久化 segment 表、无新工具、无第二正文模型。

局部候选使用 `items[].target_segment_refs` 非空连续源区间数组与 `body`；一个 item 仅限同一 Draft，跨 Scene 或不连续修改用同一候选多个独立 items 原子采纳，不把场景间分隔符或多个 Scene 隐式合并为一个新稿。来源与作者意图独立：实际 Provider `actual_request` 中适格的 read_chapter 观察必须供应被选全部区间；完整读取不自动授权整章，整章替换须显式、完整 fresh 基线并在卡片展示真实覆盖效果。应用归一化/核定机器字段、标题、范围与 before 文本，拒绝重复、倒序、不连续、跨 Draft item、跨章/版本、未读材料；不猜重复原文位置。空白检查不改写作者/模型正文。保存时以当前章的实际 base_hash 与原 Draft 重验，按原始字节区间一次性合成各被改 Draft，目标外逐字节保持，非目标 Scene/Draft 不写入。作者编辑只修改各 item 的 replacement（`edited_items: [{item_id, body}]`），保留原机器绑定；创建/追加/整章亦须展示真实写入效果、过期/冲突零写入。现事务提交 candidate 决策及实际效果后派生维护消费提交后完整章节正文；异步章摘要提交时重核正文来源，不让旧摘要替代新版本。原 B36 保留有效业务不变量，旧模块名/双层执行流与历史字段不恢复。当前实施/证据唯一见 R19 C9 checkpoint；下文旧形状及历史裁决仅供追溯。


**2026-12-12 S3c/B90 当前章排版契约（前向覆盖本节旧 format_only/Writer 形状）**：保留同一 `propose_prose`、`prose_fragment`、作者裁决。`read_chapter` 可选 `formatting: true`，在当前实际页额外供应 `formatting_boundaries`（boundary_id、章原文字节 offset、scene_seq、已有 CR/LF 和局部左/右定位文本）；只供本页完整实际边界，不为常规读章增加该材料。`propose_prose(mode=format_only, chapter_id, base_hash, line_break_changes:[{boundary_id,lines}], used_materials)` 仅允许明确分隔计划，不接受 body/items/preview/自报 hash 等模型字段。必须有本轮实际请求中同章同基线的完整正文区间供应及全部选定 boundary 供应；完整读过才可提议，作者采纳仍独立。应用派生 `formatting_preview` 与 `preview_hash`、实际 observation_refs，保留原始计划而非模型复抄文本。仅对同章实际内容排序与版本绑定，不为纯分隔变换强制文学前后位置探索；无变化诚实反馈、未知/重复/非法/过期不交付候选。具体文档行为见领域21 §2.5 S3c；现 `propose_prose` tool schema_version 随新增模式更新。原历史候选不迁移、不恢复已退役独立格式产物。

本节依据 B87 §16.34 的真实反例，前向替代 B36 中“一个存储片段对应一个自然段”、空行猜测对应、整章等分块数与半长度门的现役约束；B36 的原实施结果和失败证据保留。复用现 `prose_fragment`、`items`、`payload.scope`、`adoption_effect`、`replace_segments/replace_scope` 和作者动作，不建立 `prose_segment_patch`、另一份 patch 正文、`region_changes`、新工具或第二修订平台。本节只规定当前候选的表达与闭合，不宣称模型已正确理解作者意图或 R05 已通过。

**存在性与两个新字段。** `item_id/title/body/rationale`、章级 `target_segment_ids`、baseline refs/version/hash、action payload 和整体 prose 采纳均已存在，但没有“此 item 正文替换哪些源片段”的现役字段，也没有保留 item 归属的作者编辑输入。本次仅新增以下两个字段位置；同名已存的全局目标字段仍负责授权，不复制正文。

| 字段位置 | 形状与适用范围 | 唯一职责 |
|---|---|---|
| `items[].target_segment_ids` | 仅 `target_segments` 正文修订的每个 item 必填非空 string 数组；其余类型/范围不接受该字段，包括 null | 把该 item 的原始 `body` 绑定到真实基线中的一个连续源区间 |
| `author_action.payload.edited_items` | scoped 正文候选的 `edit_then_accept` 使用 `[{item_id, body}]`；每项只含这两个既有键 | 作者只编辑正文；服务端按原 pending 的唯一 item_id 保留原目标、版本、hash、effect 与来源 |

`body` 是自然正文，允许一个源片段拆成多个自然段，或多个相邻源片段合成一个自然段。多个非连续区间由同一 prose 候选的多个 items 表达并原子采纳；不能跨过未选区间合成 min–max 大范围。现 Judgment 字段说明须明确 ID 对应确定性存储片段，不能视作自然段号；选择前核真实内容/byte 边界并覆盖全部待改片段，未选片段整体保留，选中片段内仍须履行作者要求保留的字句。修订纠错指南复用该字段 description，PWF/Real 的目标段落用语统一为修订片段，不新增选段路由或保证模型一定遵守。prose items 继续属于同一采纳单元，不变成多个可独立采纳的替代方案；角色等现有逐候选类型保持其自身语义。新映射不以空行、字数、item 序号或 segment ID 的数字外观推断。

**原始列表、授权与材料覆盖。** 原始授权 ID 列表及每个 item 的 ID 列表必须先检查 string 形状和重复，再核真实身份；不能先调用旧 `normalize_target_ids/1` 的 `to_string/Enum.uniq`，再把被修复的输入签为合法。连续性只按同次真实基线的源顺序判断；每个区间内部和区间之间均不得重复、重叠、跨章、跨版本或包含未知 ID。每个 item 内的目标必须按真实源顺序连续；外层 items 已有显式绑定，允许列表顺序变化而得到同一源顺序合成结果，UI 仍展示原 items 顺序。所有 items 的目标并集必须等于当前已授权的选集，缺项不作为“其余不变”悄悄接受。Provider 主项和 companion 的 item_id 唯一性复用现 `ToolOutputContract.validate_unique_item_ids/2`；纯应用边界也不得先转 map 吞掉重复。作者编辑的未知、重复、遗漏 item_id 或试图修改机器字段均拒绝，不能靠 map 覆盖或列表位置猜回归属。

修改范围提议、实际材料覆盖与作者采纳权限分别成立。`complete/partial` 只能表达现材料 owner 证明的实际供应，不能由候选长短、分段数或模型声明生成；读过全文不自动授权整章写入，目标区间全部已读也不等于全章已读。模型选段仍经 `ChapterRevisionScope/ChapterReadEvidence` 核本次作者输入后的真实章页、完整目标 byte 区间、同源 hash 和版本；部分目标字节、缺页、隐藏或过期材料不能支撑完整片段。Writer 的完整 baseline 仍按 §5.2.3 的真实可见页证明复用或由现 owner 完整供应，不凭目录或 source refs 补已读信用。

`whole_chapter` 须在当前 run 的作品、能力、对象与权限边界内取得完整 fresh accepted 基线；`target_segments` 只生成当前已验证选集的候选，不因应用持有全章而扩大范围。模型范围提议及有效 ref 都不证明已获作者采纳授权，也不能机械证明其理解了作者意图；普通创作结果仍是 tentative，写入 Canon 必须继续经现作者动作/合法委托与采纳事务门禁。格式操作复用现 `ProseFormatting` 的整章换行计划，保留非换行字节、版本及合法换行边界；本次不增加局部只排版语义。

**作者原话只由现判断链解释一次。** TurnInteractionService→DialoguePlanningService→Judgment RequestIR→AuthoringSession 保留本轮作者原文及既有来源绑定，机械 goal/执行说明不能替换它。Judgment 依据该原文与真实观察作一次语义判断；在现 `execute + revise_adopted_content + chapter_ref` 决定中贯通既有 `AuthoringTask.scope.modification_scope` 三种值：`format_only / target_segments / whole_chapter`，不创建第二套范围枚举、授权 DTO 或解释器。该字段是待系统复核的操作提议，不是模型签发的授权证明。

局部范围中的段号、字面替换和阅读后发现目标，由 Judgment 通过既有 `chapter_read` 取得真实内容后选择既有 `target_segment_ids`；系统不把作者文字再次翻译成 ordinal/literal locator，不新增定位协议或直接文字替换旁路。引用、否定、条件、局部限制、参考章与修改章的区别属于同一次判断的语义责任；歧义沿现 `ask_author` 澄清，不要求作者使用固定中文口令。模型是否忠实表达作者意图通过 R08 的真实语义反例验证，不能用 refs/版本机械合法冒充语义正确。

现 `JudgmentDecisionToolContract`、`JudgmentProtocol` 与后续 Decision/Run/PendingArtifactWorkflow 消费同一个已验证判断，接通既有 `modification_scope`，删除“章修订禁止该字段、随后解析 run.goal.text 猜范围”的双重解释。现 `ChapterRevisionScope` 根据该结构化提议、真实读取和当前 accepted facts 复核范围、作品/对象、版本与 hash，不再解析 author_goal。`ChapterRevisionAuthorInput` 的作者语言授权、整章词面、显式段号、引号字面与先行词规则连同所有调用和专属镜像测试完整退役，不保留 fallback、门面或第二章节选择器。

目标章节、真实读页与候选范围必须一致；跨作品、错误绑定对象、未知或失效 ref 必须拒绝。合法 ref 仅证明对象可定位及其实际读取资格，不能证明模型选择恰好符合作者自然语言；已有结构化目标限制和 run 权限仍由系统独立核验，未给出的限制不由词表猜出。当前改动只收束章修订路径，普通 artifact 支路的既有自然语言 guard 仍按 R08 原职责继续审查，不宣称全产品已消除所有此类规则。

**存在性与首消费者裁决。** modification_scope 及三个值已由 AuthoringTask 持有，判断结果复用该字段，不新建 DTO、表或枚举；JudgmentDecisionToolContract 与 JudgmentProtocol 只贯通现字段。ChapterRevisionScope 已有范围/观察绑定而没有独立的判断组合校验入口，将其现有组合检查收敛为 validate_judgment_scope/1，供原 bind_observed_targets/2 和 PWF 执行边界共同消费，旧分散判断退役。ChapterReadEvidence、LocalizedRevision、ProseFormatting 与 AuthoringTaskBuilder 均复用；ChapterRevisionAuthorInput 整体删除，不留委托门面。现作者来源与 steer 清理链已覆盖本轮输入身份，不另加同义来源字段或校验层。

**范围拒绝与再次修订不得旁路。** 章修订决定缺少范围、范围值非法或其组合冲突必须在现接收边界拒绝；`target_segments` 必须给出非空、形状合法且无重复的 `target_segment_ids`，再绑定当前真实读取。`whole_chapter` 与 `format_only` 不接受 `target_segment_ids`；非章修订动作不接受这两个章范围字段。错误按原 call_id 进入现有有界纠错，不能从作者词面、历史 goal、候选长度或旧默认值补出另一范围。

已有章候选再次修订沿原 payload 的 scope、target IDs、对象与版本/hash 复核，模型的新文字、全章基线或参数不得扩大既有选集；不能因声明缺失退回普通 artifact 修订。此处仅证明结构化提议的资格、范围执行与真实来源，不把有界纠错通过当作模型已经忠实理解否定、条件或隐含限制。无法确定目标/范围的判断应走既有澄清；作者原文与原始输出保留，tentative/采纳边界不变。

**形状、上下文与纯应用的分工。** `ToolOutputContract` 负责新字段基本形状和原值保真；现创作接收 owner 根据实际 AuthoringTask/Scope 选择字段适用性，不依据 Writer 重新自报 scope。Common 不查询 DB、不调用 Persistence/Domain 来猜权限。作者原话的语义解释归现 Judgment 链；已验证决定的范围及原 scope/effect 与当前 accepted 来源/版本/hash 的机械复核归纯 `ChapterRevisionScope`；读取复用现 `AdoptionWorkflow.chapter_revision_context/2` → `AdoptionRepository.accepted_chapter_scopes/2` 和 `ReadingProjectionRepo.chapter_prose_text/1`。在现 `ChapterRevisionScope` 新增窄 `revalidate_payload/2`，只对传入原 payload 和当前事实作复核，返回原 payload 或错误，不读 DB、不重新解析作者意图、不扩选集；已查不存在同名或等价 payload 复核 API；当前真实调用归 pending 的候选预检与再次修订，签名只承接这两处已存在的事实输入。另经同责查重后，由同一 owner 的 `declares_revision_scope?/1` 统一识别原 payload 的范围声明：modification_scope、scope.kind、replace effect 或任一 item 映射字段都使 AW/PWF 进入严格分支；它不授予授权、不补齐缺项。缺失或冲突的声明必须拒绝，不能因部分字段丢失退回普通修订、平串编辑或保存。独立可达性审计确认普通质量修订确有生产入口，但当前没有产生 scoped 质量修订动作的链路，不能把服务存在等同于第二个 scoped caller。真实片段存在性、连续区间、选集完整性、正文应用和回执派生只在现纯 `LocalizedRevision` 定义；调用方传同一已复核基线和授权，不在各入口复制平串 guard。

沿现 `LocalizedRevision.replace_segments/3` 将第三参数前向改为原 `items`，AdoptionWorkflow attrs 直接传 payload.items，不另命名 replacement_items/regions。PWF 在现 NativeToolExchange 的 `validate_result` 回调中复用该纯规则，拒绝不可应用候选并按原 call_id 回流既有有界纠错；不先发布候选再等待作者采纳时发现映射错误。最后采纳事务重新核工作/章节、当前 accepted 集合、版本和 hash，再用同一纯应用逻辑执行；预检不替代事务时点的 freshness。错误保留原输出、原调用和真实计数，不能清洗、补字段、扩大选集或自动退到 whole_chapter。

纯正文入口经查重后在同一 `LocalizedRevision` 中提供：新增 `compose_content/1(items)` 校验非空列表与各 body 的 binary/非空白形状，返回原 body 按既定分隔符组成的正文；新增 `replace_scope/2(base_segments, items)` 返回 `{:ok, 完整正文, 回执}`，复用同一组合及旧 slot/no-op 规则。现 `chapter_prose_text/1` 消费 accepted Draft.content 并剔空，不能用它冒充候选正文验证。原 `validate/3` 的消费者迁完后删除旧入口。局部与整章 scoped 的外部采纳 attrs 仅以 `items` 提供正文，不能同时提供 `content`（即使文字相同）；Repository 在进入现 MemoryItem/事务步骤前由 `compose_content/1` 一次派生内部 content，后续记忆与展示消费这份派生值，局部正文的真实应用仍只消费原 items 的映射。该聚合是候选正文，不冒充应用后的整章正文；不新增持久镜像、范围真源或兼容双入口，非 scoped 的现有真实 content 消费保持其职责。

**作者指令与机器身份的内容边界（B87 R08 V1 前向复核）**：作者实际要求保留的文字或标识符沿独立 author 原话及当前任务照常供给；应用材料的 ref、版本、指纹、来源编号仅承担机器身份和证据资格，不因在 creative_brief 或材料 Scope 中可见而成为必须写入小说的内容。退役 creative_execution 全角色无条件回显随机字母数字串的旧指令及其专属断言；I3 仍以验收作者明确要求保留的随机串验证原话贯通及 Provider 原字节，判据、脚本及真实作者输入不变。小说正文不套用作者说明词表、不删改已接收原文字节；质量评估仍独立报告真实内容问题。该裁决消除已证无业务职责的全局指令，不宣称单次模型回归已经证明不会产生技术标识或其他语义错误。

**正文与确定性组合。** 所有正文路径验证非空可以检查空白，但成功值必须返回原 binary；退役正文 `String.trim`、`to_string`、丢空 item 和用标题补正文等隐式修复。非正文标题/说明的独立规则不借此扩大修改。局部替换以绑定区间的 `body` 原字节替换区间正文，只保留区间外原字节与该区间最后一个原尾分隔符一次；区间内原分隔符可随作者授权的合并/拆分消失，不能又按旧逐片段规则加回。**2026-11-27 作者 D1 前向裁决**：`whole_chapter` 只允许一个完整正文 item，其原 `body` 即整章替换正文；不 trim、不另附旧章尾分隔符。原 whole 多 item 双 LF 组合约束退役，原合法局部多区间、新写/续写等其它组合不受此变更影响。多 item 整章响应在接收边界按原 call_id 拒收并回流，不合并或任选。该正文组装和适用性在现纯 owner 中共用，不能在编辑、预检、采纳各复制一份。

whole 允许合法压缩重复和改变自然段结构，取消源/候选重分段后等数量、以及新正文不得少于旧正文一半的判据。范围完整性由真实章身份、完整 accepted 覆盖、版本、作者授权及当前整体替换表达证明；原“短的局部候选不得冒充整章”的保护改由这些真实契约承接，不能通过删除保护让任何短片段无条件覆盖整章。

**pending、质量修订、编辑与来源。** 章级 scoped 候选继续生成独立 tentative 产物；普通 revise_pending 以原 scope/effect 识别该职责，携带原 accepted 基线、授权集合、版本/hash，以及当前待改候选的结构化 items。既有作者修改必须进入下一次真实请求，不能只从原章重建；新候选保留 revision_of 等原 provenance，不盲拷旧 payload，也不在重建时丢失 effect。当前 `revise_from_findings` 只由 TurnExecutionService 的普通候选质量链生成；PWF 的 scoped 章修订结果不生成此动作，真实 ActionValidator 拒绝凭空提交的动作。本节保持这一现役边界，不手造 available action 宣称 scoped quality 已覆盖，也不增加新的自动或递归修订。普通质量修订保留其真实请求与来源回归；若后续切片开放 scoped quality，必须先复用原授权、fresh 基线和纯区间应用，不能把通用未绑定候选的正文拼接/段落数 guard 当作授权或丢弃原 scope/effect。

编辑仍用现 action、可信 source_turn/work/session、幂等与 stale 检查。scoped 候选不再接受平串 edited_content 作为旧兼容分支；edited_items 只能变更正文，服务端复用原唯一映射并经相同纯规则校验。非 scoped 候选确有的 edited_content 消费不是历史兼容，不据本节盲删。ProviderOutput/canonical 原参数、被拒响应、模型正文来源、作者编辑来源及 pending/recovery 字段均保真；不把作者编辑后的字节标成原模型逐字输出，不新增 content 镜像。最终仍须明确作者采纳决定，失败零写入，候选可见不等于已采纳或文学质量通过。

**回执与无消费者退役。** 复用现 `segment_changes/diff_stats/old_chars/new_chars` 和真实 source revision：一个发生变化的连续区间将实际替换字节只计入首个旧 source slot，其余合并 slot 的内部新贡献为空；whole 用全部旧 slots 表达整体替换。若替换后的整个区间字节与原文一致，保留原逐 slot pairs，不能因记账归并制造假变化。内部空贡献不授权外部空 body 或新增删除操作。区间外字节必须逐字一致，回执不把贡献 slot 冒称新分段身份。

迁移完真实消费者后，删除 `replacement_pieces/2` 的空行映射、旧逐 ID 单自然段限制、`LocalizedRevision.validate/3` 的全文重分段等数量路径、半长度门及仅服务退役入口的私有函数/专属测试；不得保留新旧双入口、按协议版本兼容接受或无调用门面。纯分段/页坐标、真实目标与 hash 校验、正确窄选、未选字节保留和原子回滚责任保留。模块规模沿现脚本实际 ratchet（max(30, 5%)）和原登记验证，不提高门槛；优先净删旧算法，不能压行或删必要注释凑数。如仍需职责拆分，先查重和审核真实独立责任，不增 baseline 迁就实现。

**前向版本。** 标准化 creative items 输出统一采用 `tentative_artifact_v2`，由现 `ToolOutputContract.creative_output_contract_ref/0` 的窄纯 getter 单源提供；该 getter 是本次经存在性审查的新增 API，不是新实体或版本平台。Registry 仅把它用于输出声明，CreativeToolAdapter、FactInventory 及 Builder 的通用输出消费者取同源值；Common 不反向依赖 Domain/Application，getter 不访问 Registry。prose 专有期望输出采用 `prose_writing_v2`，在现 AuthoringTaskBuilder 以一个私有定义供 prose/chapter-revision 复用。Registry 的 `input_contract_ref=prose_writing_v1` 仍表示原输入职责，不做同字串批量替换。本轮还独立纠正 Judgment 的 target_segment_ids 字段语义：确定性存储片段不是一句话或文学自然段；若要保留锚句而改同块重复，仍须选择该块并在 body 保留锚句。该 JTC owner 语义变更前向采用 `b26-tools-v5`，不是因 prose v2 连带升版；Policy `b27-task-v4` 与 Common v6 的自身职责未变，保留原版本；不新增 output_schema_ref 真源。所有当前输出生产者、引用和直接测试同批迁移，既有历史 snapshot/原批请求/§16.31 当时版本事实保留，不因新版本回写。

### 6.3 R07 原始工具接收、结果回执与执行事实（实施前裁决）

本节只前向收束现役判断/候选接收、原生结果投影及真实执行/采纳状态；不新增工具、响应主模型、权限模式或重试环。候选 JSON 包仍是其原 source_mirror，不提升为生产第二真源。所有当前消费者同批迁移；历史 Provider/Canonical/原批次证据保持原样，不回写成新合同。

**判断操作与引用。** `alternative_operation_refs` 只能包含本轮真实可建议的操作 ID：现能力集合、实际开放的探索工具集合和当前 profile 的现判断工具；各集合仍由原 owner 提供，不新增总 registry。未知名、带说明的 ID、当前 profile/Scope 不开放项按原 call 拒绝，原参数完整留证；删除过滤后接受和重复工具名常量。execute 的目标字段由现 `AuthoringTaskPolicy.artifact_capabilities/1` 分组派生：pending/adopted/character_profile 分别仅使用 `pending_artifact_ref/adopted_content_ref/character_ref`，其它能力不提供这些字段；不适用字段不提交，包括 null。目标存在性、作品/版本、已读材料和范围仍由对应现 owner 核验；合法字段组合不授予执行或采纳权限。描述与组合校验共用现 `JudgmentDecisionToolContract`，前向判断合同为 `b26-tools-v6`，无旧版接受分支。

`observed_refs` 是按具体操作由真实 Base/当前可用 Observation 派生的目标资格概念，不新建平行引用账本。领域目标 ID、材料来源 ref、observation_ref、provider_call_ref 各保职责；目录可发现不等于详情已读，新建对象也不伪造旧观察。旧 `judgment_output_text` 中失效字段、近似操作口号、与现 schema/能力效果相冲突的重复规则同批退役，既有工具定义与任务规则承担其原职责；跨角色 system 生命周期仍归 R17。

结构形状校验复用现 `JudgmentToolContract.valid?/2` 的实际实现并下沉为 `NovelCommon.Contracts.ToolArgumentSchema.valid?/2`。全库审计未发现 Common/Agent 现役 Schema owner 或 JSON Schema 依赖；现 ChapterMission、AgenticPlan、Judgment 已消费此校验器，新增的 Real raw 接收同批复用低层实现。删除原 Application API并迁移所有真实调用，不保留转发兼容层；只支持已有 type/properties/required/additionalProperties/items/minItems/minLength/enum/anyOf/uniqueItems/minimum/maximum 子集，按新独立反例补齐已声明的唯一项及整数边界。UUID/ref/目标权限继续由领域 owner 核验，不扩建完整 Schema 引擎。

**CP1 所有模型工具的参数校验（2026-12-16 作者确认，主会话与后台整理已接入，待桌面复验）。** 应用对每次模型工具调用，在业务执行前按本次实际提供给模型的该工具输入 Schema 统一校验原始参数。校验和工具声明共用定义，不另写一套字段表。按声明检查必填项、未允许的字段、嵌套字段、类型、枚举和取值约束。模型服务支持严格结构化调用时可提前约束生成，应用仍须核验。上段 R07 所列模块属当时设计，实施以现役调用链和实际工具声明为准。

校验失败沿原调用返回结构化错误，指明工具名、错误字段路径及预期要求。缺失字段与未允许的字段可同时反馈。例如 `ask_author` 收到 `prompt` 而缺少 `question` 时明确列出两项，不猜测改名、不静默过滤、不发题。保留原始调用以便追溯，符合 §14.1 范围的失败仍可引用原调用补正。参数合规后仍需核实实际来源、权限、状态、版本和业务语义。

现役入口使用实际请求的 `RequestIR.Tools.tool_specs/1` 和 [ToolArgumentSchema](../../../apps/novel_common/lib/novel_common/contracts/tool_argument_schema.ex)，只解释现行声明用到的约束。主会话在准备取舍前校验，`tool_not_offered` 表示该次未提供工具，`invalid_tool_arguments` 表示已提供但输入不符。后者的 `errors` 逐项列出 `path`（字段名和从零开始的数组下标）、`rule`、`expected` 和 `actual_type`。参数未通过不生成取舍事实。同批取舍输入不全时其他取舍收到 `incomplete_decision_batch`，独立查阅仍可返回。后台整理继续沿原任务失败路径处理，不新增模型轮次。章节读取和检索采用 `read_chapter/v2`、`search_prose/v2`，拒绝额外字段，读章至少提供章身份或序号。

**所有模型工具的引用原样复用（2026-12-16 作者确认，待实现）。** 应用为同一种用途向模型提供的引用，必须能在接受该类引用的后续工具中原样传入。模型无需增删前缀、拼接、截取或转换内部编号。若同一引用在不同回执字段中出现，取值须一致。应用负责在边界解析内部身份，按实际来源、适用范围、版本、状态和权限复核。引用格式统一不扩大使用资格，定位、取材和写入授权各守原有边界。

**所有模型工具按当前用途提供引用（2026-12-16 作者确认，待实现）。** 应用向模型展示必要的业务内容、状态和预览，只提供当前确有合法用途的操作引用。可讨论、查证或复用的提案仍可提供相应用途的引用。拟建对象尚不能被后续操作使用时，不在回执、来源或嵌套变更明细中向模型提供它的内部编号。应用内部完整保留身份、版本、来源和执行依据，原始记录不改写。实际调用时仍按用途复核，持有引用不授予额外权限。

**所有模型工具的引用关联（2026-12-16 作者确认，待实现）。** 凡应用可从一个有效引用唯一确定的关联信息，由应用根据真实来源和版本还原并复核，不要求模型重复提供或拼配多个编号。模型仍须明确选择独立的创作目标。关联不唯一、已失效或无法核实时，应用反馈具体问题，不按名称、序号或最近一次调用猜测。

**所有模型工具的错误原因及恢复指引（2026-12-16 作者确认，待实现）。** 工具失败时，应用沿原调用向主 Agent 返回能核实的原因，指明涉及的字段或对象、实际状态、未满足的条件，以及本次已提供且权限允许的恢复办法。原因或执行结果无法确定时明确标明未知，能核实时提示先查证，不猜测成因或盲目重试。恢复指引不自动执行操作、不授予额外权限。

例如 `structure_target_unavailable` 只有在核实目标卷仍是候选时，才说明它尚不能作为正式目录位置。可提示查阅实际目录，若仍是空白作品且受托写首章，按开篇目标通过 `propose_prose` 一次提交。不得仅凭错误码断言卷名未定或要求作者命名。

**同次调用的业务错误一起反馈（2026-12-16 作者确认，待实现）。** 通过输入 Schema 校验后，应用在授权范围内对能够独立核实的业务条件逐项检查，在同一回执中列出已确定的错误及各自的字段、原因和恢复办法。依赖前置条件的检查留到条件成立后再做。例如找不到目标章节时，只能确认目标不可用，不能推断版本错误。不得为收集错误而执行写入或绕过前置校验。

**候选原参数闭合。** 复用 `submit_tentative_artifact`。根仅接收 `items/companion_artifacts/self_report`；item 公共字段为 `item_id/title/body/rationale`，现专属字段为 `target_segment_ids/line_break_changes/chapter_ref/narrative_role/role/aliases/memory_subtype/planned_reveal/resolution_target/resolved_at_seq`；companion 另带现 `artifact_type`，限当前四类；self_report 仅 `assumptions/intended_reader_effect/used_context_refs/risk_flags`。嵌套对象同样 closed，类型/枚举沿现 Foundation/ToolOutputContract/CreativeItemAttributes；字段适用性按实际 artifact type/task 核验。应用派生的 `provider_call_ref/quality_action` 不作为模型输入字段。
`skeleton_field/skeleton_value` 的现真实消费者是 FactInventory 的 `work_skeleton_suggestion` 包装，不属于当前 creative artifact 或四种 companion；内部 normalize 保留其原职责，普通 world_rule_seed 等 raw creative 类型不能借此新增 carrier。

原生响应 content 只允许 nil/空串；纯空白仍为非空，不能与候选工具正文同返。未知键、坏 self_report 形状和非法引用在 Real 重建前整次拒收，原 call 闭合后沿原 NativeToolExchange 纠错。原已解码 arguments 不再 encode→修 JSON/去 fence→parse；公共 item 校验仍服务内部产物和 FactInventory 的不同包装职责，不建立双 parse 兼容。候选标题/正文/说明保持原字节，内部来源字段只由应用真实注入。

现 `item.chapter_ref` 已有 Adapter/采纳消费者，必须从原响应到内部 item、Assembler、pending 与采纳事务完整保持；取消丢掉后按旧结果重挂。非空引用须属于本次可信作品索引；索引缺失或可信空索引均不能给非空引用授信，错误引用不退回按 title 新建。校验经现 executor options 进入原 NativeToolExchange 的应用 validator，错误在候选发布前纠正；删除成功返回后的失败改写。最终采纳时继续执行现 work/对象/版本事务校验，不因预检而取消 freshness。

**七字段只作原生结果投影。** canonical `observation/validation_result` 继续是唯一结果事实；既有 `RequestIR.Projection.structured_content/1` 为三 wire 派生以下七键。外层各自保留原生 call 关联，不改变 Chat/Responses/Anthropic 的消息或 SSE 协议。

| 字段 | Observation | validation_result |
|---|---|---|
| ok | status 为 ok/partial/truncated 时 true，unavailable/stale 时 false | 仅 passed 为 true |
| data | 原 type/status/source_refs/versions/coverage/omissions/next_offset/content | 原 type/status/reason_code/detail，含原授权与 Canon 标记 |
| error_code | 成功 null；失败取实际结构状态 | 成功 null；失败取原 reason_code |
| message | 正常 null；失败可取真实 content.summary，无则 null | 仅取实际 detail.message，无则 null |
| retryable | 当前直接探索无自动重试，实际 producer 写 false | 实际纠错分支供给；成功或终局 false；无历史事实 null |
| observation_ref | 仅真实 content.observation_ref；无则 null，不借任一聚合叶身份 | 恒为 null |
| budget_after | 当时已有探索窗口快照；无则 null | 当次交换真实上限/消耗快照；无则 null |

data 保留原 typed 结果，排除外层已有 call_id 和以下快照字段；partial/truncated 不被提升为全文信用，校验 passed 不变成执行/采纳成功。三 wire 当前 evidence reader 同批消费新 envelope，不保留旧 wire 双解析或补签历史证据。

**仅新增的事实位置。** 现结果块增加 `retryable: boolean|null`、`budget_after: map|null` 两项当时快照；没有等价历史字段，当前 Scope 无法证明过去消耗，故不得从最新 Scope 补算。budget_after 以 `{exchange: {provider_call_budget, provider_call_count}}` 明示本次交换窗口，或以 `{exploration: 原 ExplorationPolicy.budget 值}` 明示实际探索窗口；两者不当成 run 总剩余额度。均由原实际 owner 在结果发生时供应，缺值/null 表示没有证据，不能伪填 0。

现 RequestIR 构造器、AuthoringTranscript 和 codec 透传这个纯 receipt_context；不建 DTO/表/新 Schema 文件。Native 在拒绝处只计算一次有效重试决定（错误可重试且真实 count 未达 max_calls），回执与是否继续消费同一决定；finish 透传已有 `provider_call_budget` 语义，AuthoringSession 最终闭合原 pending call 时消费真实 limit/count，retryable=false，不另开循环。Judgment 统一沿现 `@max_attempts=2`，删除按特定错误码额外第三次的分支；成功/失败/终局快照与实际调用分支同源。没有工具 call、传输失败、零预算时不能造假工具结果或 Observation。

**现职责归位。** 当前工具选择整体归回已有 `RequestIR.Tools`：原目录顺序、schema、名称读取和未知名称错误保持，由其 `select/2`、`name/1` 单源供应，删除 RequestIR 私有重复实现。现 canonical JSON 解码只有 AuthoringTranscript 一份；将完整键白名单、opaque payload 保护、递归归一及形状/ref 校验移至纯叶 `AuthoringTranscript.Codec`，由 Transcript 的恢复编排和 Checkpoint/SessionHistory/Replay/CompactionSummary 的真实恢复消费者直接调用；原 decoder 和旧归一入口删除，不留双 parser。Checkpoint 继续负责存储、事务和版本外壳，Codec 不持有新事实或 I/O。该归位使 receipt 往返沿同一实现闭合，不扩展历史协议接受范围。

**真实执行与恢复。** 原 ToolResult 的 succeeded/failed/partial/cancelled 是工具结果枚举，UI 显示名按该枚举映射；未知值表达未知。运行 completed 只表达该轮生命周期结束，不代表目标完成或已保存。TraceWriter 的全部现生产调用者必须传真实 execution_counts，tool_calls=0 时不记 tool_dispatched/tool_execution_completed；Gate 已允许、预检失败、真实派发后失败分别保留事实。

使命/材料窗口 ref 不能证明采纳；Replay 的缺证判断、状态链、说明和采纳回答均选择带真实持久写入/采纳字段的既有摘要，并保留实际 receipt 绑定，不依赖数组首项。运行恢复读取已持久 AgentRun 的 completed_step_refs/pending_artifact_refs/plan/status；WS 与既有 HTTP activity 同源投影到现 AgentRunState 合同，业务 TurnResult.agent_run 仍仅为关联摘要。恢复不能补造完成步数或 live 权限，旧摘要不能覆盖较新的运行事实。后台派生维护仍按原策略与来源记录，不把它当本轮候选已采纳。

### 6.4 R08 意图解释、真实作者来源与普通候选修订（实施前裁决）

本节按愿景 §2.3–2.4、VS-00D §11 与 B87 §19 的存在性审查，前向收束现有 Judgment、原文登记及普通候选修订职责。它替代 B33 当前说明中将中文 discussion_only、过去指代与固定 explore-before-ask 当作客观机械事实的部分；B27/B33/B34 历史输入、原始结果和失败证据不改写。本节不改变 R07 的未验收状态，不扩展 B89 A01（原 R09）的能力治理或 B87 R17 system 生命周期。

**一次语义判断与规则归属。** 作者的否定、条件、引用、讨论、明确动作和来源选择由现 Judgment 根据真实原话、会话状态与实际材料判断。AuthoringTaskPolicy 承担判断/计划业务语义，AuthoringSemantics 承担现专业调用共同约束，AuthorContentRegistration 承担登记来源与保真规则；JudgmentProtocol 的输出说明仅承担原生工具、正文通道、字段和组合合同。重复业务指令从错误责任位置退役，不在渲染末端去重。删除 discussion_only? 中文正/反词表、依赖该标志的校验/纠错，以及从指代词推导“必须先探索”的机械拒绝；APP 不增加第二意图分类器、文本过滤器或新模型审查回合。结构事实充分不等于文学完成，结构异议不自动成为修改请求，明确效果只能对应实际能力或诚实缺口；资料接收与有内容的讨论保持不同作者效果。

**事实结论与证据适用域（2026-11-29 严格结案实施判据）。** 现共享材料完整性、来源与完成声明规则适用于所有角色：目录、结构状态、检索结果或完整页面仅证明实际涵盖的对象、来源、版本、查询条件和范围；未命中只证明该查询条件的结果，不能自动升级为更广语义的不存在。作者设计动机、未读事实与合理推断必须分开；解释、讨论、目标、执行计划及最终交付各阶段均不把假设、目录/预览或局部材料冒充全文或既定约束。证据充分直接推进，缺承重事实按需求证或诚实限定，不强制全量扫描。保持现AuthoringSemantics/AuthoringTaskPolicy唯一责任位置，先核供给和共同规则差额，再通用改进；不新增场景词法分类、内容后处理或默认模型审查回合。语义须独立定向实模判定，确定性只证明机械事实。本判据细化原合同，不新增schema/工具、权限或动作。

**纠错尝试不是作者问答事实。** 被拒绝的 ask_author 工具响应尚未向作者发布，不能由 previous_attempt_tools 将其推断为“已提问未获回答”，也不能因此否决同一有界协议窗口中的合法纠正。退役该推断和没有真实生产者的 action_intent_correction_info 例外。真正已发布的问题及作者选择继续由现 TurnInteraction/BehaviorState、来源与动作绑定消费；不得把重试、沉默或模型自述当作作者回答。原调用身份、两次实际 Provider 上限、失败留证和预算不改变。

**无工具响应的拒收事实（R08 2026-11-23，实施前扩展；历史写入机制）。** 2026-12-10 前向裁决：当前生产工具执行以 observation 回流；下述 append_validation_result 写入入口已无生产消费者并退役。现有持久化 validation_result 与 application_notice 原件仍须正确读取、验证和投影，不改写历史，也不复活旧写入流程。 真实纯文本首稿被现接收门拒绝后仍留在canonical，不能只追加无状态纠错文字，使后继请求或摘要把它当成已经交付的讨论。复用现 validation_result 与 application_notice：RequestIR.append_validation_result/6、AuthoringTranscript.append_validation/6 的string主体仍是原生工具call_id；新增由真实响应provider_call_ref/provider_run_ref组成的map主体，只允许产生无call_id、status=failed的application_notice回执。沿原status/reason_code/detail/retryable/budget_after，不新增published布尔、block type、表、来源账本或判断循环。这是现协议的有限前向扩展，不把它称为零契约变化。

仅JudgmentProtocol与NativeToolExchange现有发布前拒收出口供应该事实。引用保存在notice现有顶层执行元数据，必须绑定同一运行下紧前、唯一的真实无工具assistant；作者会话仍须保留同源作者输入与有效来源，不能借其他run的作者或把缺来源补成已知；缺/错/跨输入/重复引用、重复回执、工具主体与响应主体混用均拒绝。实际空content或仅思考响应可保留空blocks及其真实身份，不补造正文；运输失败没有响应时不能伪造assistant或该回执。原始输出、顺序、私有状态、调用次数和失败终局保持；旧自由notice仍为未知，不以词面补标，成功回复及普通职责续行notice不受失败推断。机械身份只能定位响应，拒收/未交付事实的权威来自上述真实控制流，不能从pcall或相邻位置单独推断发布状态。

三wire复用现七字段结构投影，明确传递这份响应未通过接收、未作为回复交付以及原纠错理由；有真实作者输入时保持其来源，没有作者的应用任务只陈述原任务，不宣称作者关系；不得加入针对某句回答的禁词/改写规则。顶层pcall/prun仅用于内部绑定，不进入Provider body，普通text notice原字节保持；不伪造原生工具call，响应级回执不计入工具结果集合或实际Provider调用分母。MessageCoverage、TranscriptCompaction的最近K项/分组/可压缩与摘要来源资格、SessionMessageRead回查事实及两个现JS请求/覆盖判据同批消费同一canonical拒收事实。失败原文仍可逐字回查且保留hash/分页，回查同时带真实拒收资格，不能由completed run冒充已发布。无回执保持未知，不能补造已接收结论；已有真实工具validation链和普通通知保留其不同职责。

**既有无作者应用任务的兼容边界（2026-11-23，实施前补充）。** 独立质量评审、从已建AgentRun目标构造的内部计划或章使命可以合法不携作者原话，不得为了记录拒收而制造作者。此分支在源响应发生时已存在的历史前缀中不能有user/author消息，且须在源响应之前存在同owner、真实先后顺序的application_base与有效scope_update；分别选源前同owner的最近Base与最近Scope，再要求Base早于Scope，选中后无效不得借更早对象回填，任务材料沿现Scope/source_refs保留；真实run_id、响应身份唯一性、邻接与坐标规则均不变，不以业务角色词表或新增mode字段判定。缺Base/Scope、跨owner、混入外run作者、存在但无有效来源的作者仍拒绝。后续新作者输入不得追溯改变旧拒收事实、旧前缀或来源；源之前已有的坏/外run作者仍不能降级为应用任务。该回执只证明实际响应被接收门拒绝，不供应作者身份或授权；即使应用任务材料含作者字句，也不升格为author provenance。持久作者会话的来源消费者仍独立核实原作者，不能据此回填或推定缺失作者。

上述 map 主体由 append_validation_result 的共用构造路径在原 detail.message 前加入确定性事实：有真实作者输入为 `本次响应未通过接收，未作为作者回复发布；仍在处理原作者输入。\n`；合法无作者应用任务为 `本次响应未通过接收，未作为任务回复发布；仍在处理原任务。\n`。随后原纠错 message 逐字保留；三 wire 不再各自拼接第二份事实，七字段中的 message 继续唯一来自 detail.message。string 工具主体及普通 text notice 不加该前缀。SessionMessageRead 仅在同源拒收绑定成立时，于既有 facts.validation_result 返回原 validation_result block；不投影内部执行引用，不新增发布布尔，缺回执时该 key 缺失，不能补成功值。

**来源资格来自真实消息。** 登记复用现 register_author_content、author_content_source_ref 和作者消息来源，不以“之前”等词、引号/冒号或 8/40 字门槛决定 current/历史资格。当前原文仍是本条完整作者消息的原字节；历史来源必须对应当前作品、当前会话中的真实作者消息。判断侧从当前实际供应的 canonical 作者消息或现 SessionMessageRead 的完整来源观察派生可用资格，不能把最近十条 interaction_state.author_inputs 当作全部可登记范围，也不能用摘要、元数据、部分页或 assistant/tool 内容冒充完整作者原文。回查证据沿现 MessageCoverage、AuthoringSessionLog、消息 role/provenance/source_refs 与完整内容 hash 绑定；同一 run 中的不同作者回合不能由 parent_turn_ref 猜成同一来源。

**接收与物化贯通。** 现 DialoguePlanningService/AuthorContentRegistration 的来源接收、登记和请求供给消费同一个实际来源身份；历史物化复用 WorkSessionRepo.user_entry(work, session, turn) 取得受作品/会话约束的完整持久原字节，并与真实供应证据对账。只改 prompt 指向消息回查而不接通合法来源及物化不算完成。新鲜原字节、实际已供应和作者语义选择分别成立；完整读取不能自动授权采纳。保留来源未找到、错误身份、内容不一致及重复物化的现有业务边界，禁止扩大固定历史包、建立另一来源 registry 或从相似词猜来源。新增纯投影/组合函数只落现 owner，实施前记录首个消费者；不新增表、API、工具或来源主模型。

**R08 来源接线的存在性审查与首个消费者。** 复用 AuthorContentRegistration 作为纯来源规则 owner，保留已有 register_author_content 工具及 author_content_source_ref 字段：author_sources(%RequestIR{}) 从真实已供消息返回 {:ok, [%{ref, source_hash}]} 或明确来源错误，替换旧 context/current_turn 两参最近名单投影；bind_judgment(judgment, request) 在 JudgmentProtocol 处理真实响应且剥离临时会话视图之前绑定内部 author_content_source=%{ref, source_hash}，不增加模型返回字段。该纯绑定替换 validate_author_registration 的名单资格校验；source_text(binding, actual_ref, actual_text) 替换旧四参来源读取，只核真实身份及原字节 hash，IO 仍由 DialoguePlanningService 调用现 WorkSessionRepo.user_entry/3 承担。当前来源身份沿实际 source_input_ref 进入 goal；不得用最后一条 user 或 run.parent_turn_ref 代替。历史来源复用现 SessionMessageRead 完整内容观察和 canonical 作者消息；同 ref 内容冲突必须显式失败，不能以 map 覆盖或去重遮盖。SessionMessageRead 在既有 facts 中保留真实消息 source_refs/provenance 与作品/会话身份，观察 ID、版本、coverage 与完整性仍由现 owner 生成。这些是既有 owner 的内部接线替换，不新增表、工具、对外 API 或第二来源模型。

首次判断先用现 AuthoringTranscript.new 和现会话组合器生成只供来源派生的真实作者消息视图；该临时视图不发送、不持久化。取得完整来源资格后，复用同一构造器的 initial_scope 一次生成最终 application_base → Scope → author 请求，再由原会话 owner 组合历史。最终只有一份首次 Scope，静态规则与已供作品事实保持在变化的作者输入之前；来源计算顺序不能改变实际消息的缓存边界。保留现构造器 base.source_refs 的来源说明与 scope.base_refs 的材料资格分工，不新增构造器或改写历史消息。既有 transcript 继续仅追加作者和真正变化的 Scope。模型 author_content_sources 目录仅投影当前与已完整提供历史作者消息的真实 ref，每项为 %{ref}；其 ref 集合与当次真实请求的完整 author_sources 资格集合相同。内部 %{ref, source_hash} 继续由 AuthorContentRegistration 派生、绑定并与持久原文核对，source_hash 没有登记工具参数或模型选择职责，不随登记目录重复供应，也不在登记静态规则中提示模型解释。SessionMessageRead 的原始分页观察及章正文、格式化所需 hash/版本仍按既有 typed 合同无损保留；不得在 Provider 投影末端删证据、过滤作者原文里的 hash 或校验码。本轮来源仍由已有 goal.source_input_ref 标识，不新增 current/history 字段。register_author_content 统一原样选择目录中的真实 ref，接收时再以最终实际 RequestIR 独立核资格；目录声明本身不授信。退役 current 别名及其依当前 Scope 解析别名的专属逻辑，字符串 current 若恰好就是某条真实来源 ID，仍按普通精确引用处理，不设词法黑名单。同文不同身份分别保留，不依文本去重或父回合猜测身份。引用说明归现 JudgmentToolContract 的参数合同，旧静态规则中的目录外 current 特例删除；工具合同升为 b26-tools-v7，所有当前替身、语义判据及调用消费者同批迁移，历史请求、原始响应和候选规范归档不重写。固定 schema 保持无动态 ref enum；新版本工具/规则指纹会改变，但同版本内不同来源不改静态工具或初始消息的缓存分层。该调整只收束 R08 来源事实的产生、可发现性和精确选择，R17 system 生命周期不在本批实现。

**B94 正常供给前向修订（2026-12-06，作者确认按结构最优核定）**：上段 R08 集中 `author_content_sources` 目录的生产与 wire 供应由本裁决替代，原来源资格及作者字节保护保持。已选作者原话及真实 source_ref 是同一可寻址材料；由既有 canonical 作者消息的完整身份和原字节派生，不再将全部 ref 集合写入每份 Scope。三类 wire 的通用序列化将此身份表达为紧邻对应独立作者消息之前的简短应用数据标识 `【应用数据·作者原文来源】` 加 JSON 原始 ref；它不是新的作者输入、canonical 事件或授权。原 user 消息仍为独立原字节，不合并内容或使用顺序猜引用。普通追加不重写已供材料地址；材料合法退出时其附属来源标识同步退出，原 canonical 可回查。已读分页的来源身份复用真实 observation 的 facts.source_refs 与完整性核验，不另造目录。旧 Scope 中已退役的派生目录随旧库按2026-12-24作者裁决归档，不进入现役库，旧兼容过滤亦退役；原 canonical 证据只读保留，不再供给。当前 goal.source_input_ref 仍表示当前目标绑定的输入，而非另一来源目录。register_author_content 直接引用相邻标识或实际完整读回的 ref；接收仍由 AuthorContentRegistration 对实际供应核同一来源与 hash，未读、目录命中、部分页、摘要和冲突不得授信。来源标识渲染与直接来源资格共用既有 MessageCoverage 的纯身份核定；不新建消息类型、表、源 registry 或查询入口。工具合同前向升级至 b26-tools-v28，既有三 wire 原文、恢复与真实登记消费者迁移；计量探针中的集中有序目录、逐条来源标签、纯按需查询仅作设计反事实，具体证据和未签义务见 B94。

**B94 操作材料与状态分区（2026-12-06，§20.8.3 前向实施）**：当前 Scope 的 `operation` 继续承担当前运行状态、能力及可操作目录，`operation_materials` 独立承载实际使命、计划/交付、质量动作/反馈、finding 及 `source_registration`。原作者 goal 仅负责目标绑定。当前章使命、原文登记及修订接收均绑定同一实际材料分区；工具和系统指令合同版本 b26-tools-v29。历史材料仅在其必要性尚未解除时随同原来源及运行身份供应，非当前状态、权限或新读取；状态合法替代后不再随材料重复供应。材料资格仍由当前真实供应与原有来源校验决定。详细选择、保护与历史回查边界唯一归 VS-00L §20.8.3，不新增独立业务状态或兼容目录。

**B94 整理记录与结构化历史回查（2026-12-06，VS-00L §20.8.3）**：合法 Session checkpoint 的实际表达提供覆盖摘要、必要讨论内容、省略/资格边界及同一真实消息的 read_request，不重复完整审计清单。既有 session_message_search/read 支持发现并分页读取原作者/模型文本、原生调用与结果、Scope 和 checkpoint；结构化记录仅供应历史消息自身的公开 canonical 内容、来源及版本，标明 historical_only，不恢复内部旧事实的当前版本、Base 或执行授权。按真实坐标与现资格门禁使用，未读、摘要及 partial 不冒充完整读取。不新增历史读取工具、状态库或语义决策层。

**普通 artifact 的完整对象修订。** 沿现 pending_artifact_ref/adopted_content_ref、完整 artifact_body、AuthoringTask.scope.refs/base_ref/base_hash、真实作者原话与来源、Judgment 当前目标及原 Writer body/rationale 组织修订。删除 PendingArtifactWorkflow 的 guard_scope_text、layout_only_request?、paragraph_index、numeric_change、revision_target_hint 及仅服务它们的后验校验：不能把作者原话与模型 dialogue_goal 拼成第二份授权输入，再依词面选择一个范围或插入专项改写指令。普通 artifact 不建立第二套范围 DTO，不套用 whole_chapter 或章 segment IDs；完整对象候选是否忠实履行局部措辞要求由真实语义证据判断，不能以旧 regex 的通过代签。

普通修订规则继续归现 AuthoringSemantics.operation_rules(:revision)，由既有 static_block 消费；PendingArtifactWorkflow 两支不再传重复静态 revision 文案，Real.single_revision_guidance 的段号、数值及排版特例退役。已核 for_revision 显式构造 task.kind=:revision，CreativeToolAdapter/Real 消费真实 AuthoringTask，不依赖该可选文案决定修订身份。共享规则仅要求按实际输出契约交付目标对象/范围的完整修订内容：内容候选 body 与 rationale 分工，不把 format_only 的计划 body 或 target_segments 的局部映射要求改成整章输出。原 revision 对范围限制及不自动采纳的复述归回唯一规则：共同裁决/采纳约束由 shared_rules 提供，revision 只说明对象与基线、实际修改范围、完整替换和 body/rationale 分工；生产只经同时消费两者的 static_block 交付该规则。沿现 AuthoringTask.semantic_version 提升至 b27-semantics-v7，无新规则模块或兼容分支。

章正文的 format_only/target_segments/whole_chapter 仍按 §6.2 的真实基线、已读目标、版本/hash、确定性换行/区间应用及采纳事务执行。已声明章 scope 的候选不得退回普通分支；普通修订的 provider 原参数、来源、非空原 body、真实预算/call_id、tentative 和独立作者采纳保持。仅服务旧词法 guard 的纠错刺激迁移为真实可达的结构/来源失败，不能为删除旧规则丢掉原交换与执行计数覆盖。

**本批控制流与测试职责复核。** JudgmentProtocol 的 append_request_author/3 只承接原条件作者追加，initial_request_transcript/6 只承接原首次完整 Scope 构造与同源历史组合，两者均为 request_transcript 的私有分解，不新增请求模型、构造器或执行控制环。已有 transcript 的续行、重复构造与三 wire 恢复整例归既有 JudgmentProtocolTest，复用现 TestAgenticLoopFixtures；JudgmentInitialSnapshotTest 保留首次快照与静态事实缓存判据。PendingArtifactWorkflowTest 中角色档案实读后修订的整例归既有 B29CharacterRoleConsumerRefreshTest，使用原 DataCase、真实 work/session 与相同 Writer 接线，保留原文和零主档案写入断言。测试归属调整不删除断言、降低门禁、扩大模块规模基线或引入新的场景框架。

AuthorContentRegistration 的页面核验复用原范围、原字节和来源身份规则：page_content_valid?/1、page_ranges_valid?/1 仅分解 valid_page?/2 的内容形状与字节/字符范围责任，complete_read_binding/2 仅承接完整拼接结果的长度、hash 与页面坐标核对，join_page/2 为原 join_pages/1 的逐页组合函数；均为同 owner 私有函数，已查无可复用的作者来源等价实现，不借章节区间检查冒充原文身份校验。usable_observations、父观察状态、真实页状态、缺页和来源冲突语义保持。作者登记的四个现 DPS 流程测试整体归已有 AuthorContentRegistrationTest，该 owner 已覆盖真实 Judgment 接收与数据库边界；原 drive_judgment/4、drive_judgment_result/4 移入已有 TestAgenticLoopFixtures 供这两个测试消费者复用，避免复制运行驱动。原生登记替身仅留在该测试 owner 的 registration_execution/2；不新增生产/测试模块或放宽验证。

**U4 自然段定位（2026-12-03）**：章正文与普通待采纳正文实际读页的 `target_segments[].natural_paragraph` 由 `LocalizedRevision.paragraph_ranges/1` 与既有存储切分共同派生：`ordinal` 为完整正文从 1 开始的自然段序号，`byte_start/byte_end` 为该自然段正文的 UTF-8 半开区间。段内单换行不增加自然段序号；超长段的不同存储片段、同段跨页保留同一自然段坐标。无自然段正文交集为 null。该坐标只用于定位，不能代替本轮实际页范围、连续覆盖、对象、hash/版本及作者权限证明；已有 segment_id、页内字素范围、原字节和应用算法不变。工具字段说明前向版本 b26-tools-v22；不增范围枚举或候选/作者授权实体。真实模型是否正确选择仍按原自然段/字节判据验收。

**U4 当前正文版本与候选效果（2026-12-03）**：章正文实际读页的 `content.draft_version_facts` 以现有 `draft:<id>` 为键，与本页实际相交的 `versions` 同源；每条给出该场 `scene_seq`、当前选中稿的持久状态 `status`、同场 `SUPERSEDED` 历史数量 `superseded_draft_count`。同一数据库快照内读取当前字节及历史计数，不供应历史正文，每条版本事实明确 `revision_kind: optimistic_lock_token`、`author_version_ordinal: null`（未记录作者版本序号），`versions` 原数值只作一致性核验；不把持久修订号或历史数量换算为作者版本序号，也不新增历史读取/改写权限；观察资格复核沿现有实际内容比较，版本事实变化须重新读取。普通待采纳正文的修订沿原 P0 主循环，只有实际源候选仍为 tentative、类型及 revision_base、章节 ref、创作意图均一致、源效果确为 append 且现候选自身仍满足 append 条件时，由 CandidateAdoptionEffect 继承该效果；其他缺失/冲突仍 unknown，不普遍给修订添加 append，不改变采纳事务。保留每次真实交付及 revision_of 血缘，未授权不得另起正文、覆盖或自动采纳。旧 M16 物理候选数判据与已确认 P0 质量反馈行为须做独立前向核验迁移：按一个续写义务/唯一根及各后继的真实质量发现、同目标授权/预算、原稿保存、实际调用和交付证明判断，不以简单增加允许数量替代。旧冻结案及已记录失败不倒签。

**U4 M18 来源导航与多候选（2026-12-04，作者确认）**：沿原 `prose_search`/FTS 派生索引与 `chapter_read` owner，索引正文使用 ReadingProjectionRepo 的 canonical 双 LF 拼接及空段剔除；章版本指纹包含实际正文。搜索仍按章排名，默认返回至多 5 个命中章，读取 limit+1 行以确认是否有未返回命中章；`coverage.count_unit=chapter`、`returned_items` 与 `more_chapters` 只证明当前字面索引结果集合，`exhaustive=false` 仍保留，非语义穷尽。每个 `coverage.items[]` 给出真实 chapter_ref、source_kind=accepted_prose、canonical 全章 source_hash 与 prose_total_chars、精确字面非重叠 literal_match_count、前至多4处 UTF-8 半开 literal_match_ranges 和 literal_matches_truncated；大小写折叠索引命中无精确字面坐标时保留零/空，不猜位置；预览为有限片段，不是原文读取资格。每项 read_request 沿现 tool/query 形状提供真实 chapter_read 首读 offset=0，后续仍走实际 next_offset 与原预算/门禁，不允许任意跳页或由索引命中取得改写/登记资格。真实 source_hash 或版本变化须重新读取，资格复核只读不刷新索引。来源缺失时不得将摘要、turn_id、章正文或模型候选假装为历史作者消息；已有 DiscussionSummary/source locator 与 SessionMessageRead/AuthorContentRegistration 继续负责历史作者原文资格和物化。0..N 结果由模型根据作者意图自主读、比较、消歧；单条不是自动正确，多条也不自动询问；仅在实际证据不足、来源替换或未决实质冲突时复用 ask_author，既有采纳/授权不变，无新增确认阶段。前向 M18 已知正文来源的独立机械合同 historical-prose-source-v2 必须在实际作者可见回复/必要澄清的同次真实请求中核对已供应的完整当前章字节/版本；不以预览或 ask 代替读证，不对一般用户任务施加专案硬编码。旧案输入、语义 rubric、原始失败和五案分母不改。工具合同 b26-tools-v24。

**U4 M18 局部原文证据及现行历史前态（2026-12-04，作者确认前向设计）**：此前搜索预览虽含准确配方句，只有搜索词自身 byte_range 与全章 hash，预览裁切/显示加工不是可核验原文范围。沿现 canonical 章正文来源增加每章 `coverage.items[].excerpts[] = {byte_range:{start,end},text}`（对应同序实际字面命中，UTF-8 半开范围，边界对齐有效 UTF-8，最多4个、有界窗口；独立展示 preview 可有省略标记，text 不加工）；无精确字面坐标时 excerpts=[]，只作发现线索。source_hash 与当前版本资格沿原 ObservationQualification，局部范围只证明实际供应的字节，不推断全章、全部候选、唯一语义来源或作者原话身份；需要更多材料时才沿 read_request/真实续页补足。M16 等整章基线操作仍核真实完整读证。作者原话已供应时由现 AuthorContentRegistration 直接精确来源登记；普通 canonical 历史压缩不删除作者原话，引用不到与真实不存在须分开。旧 M18r1 固定前态为历史证据（其人工 summary 被旧摘要派生刷新且没有真实历史配方消息）；新验证以实际 Canonical 来源、实际首次请求及独立原字节为准，不要求固定 chapter_read 调用。局部材料不授予登记/改写权限，禁止猜定位、替换来源、扩写或过度声称唯一性。前向场景单独冻结，不改变旧五案分母或原结果；不为 M18 新建搜索平台，不引入结果确认阶段。

**现役字段和证明。** 局部正文仅使用 modification_scope=target_segments、items[].target_segment_ids 与原 rationale；不引入 paragraph_only、change_reason 或第二候选说明。真实目标与已供材料按操作关联，不把领域 ID 与 observation_ref 直接做字符串集合比较。观察 coverage_note 保留其材料覆盖说明职责，partial 不授信 full；rationale 与 body 的语义一致必须审阅实际结果。确定性测试证明接线、结构、来源与效果，实模 A/B 和当前工作台证明作者意图；B27 退休快照不作本批 Before，B33 当前证据不得继续以词法守卫是否触发代替讨论零候选/零作品写入。历史失败不抹去，缺实际模型/页面/binding 时不签 PASS。

**当前 B33 外部验收消费者。** 复用 native_b33_evidence/drive 与现 authoring_canon_evidence 的完整内容快照比较，S6 改为正常讨论零候选/零作品内容写入；不再消费已退役 discussion_only_violation，也不以只比较表行数证明零写入。已有六条冻结输入保持；旧批次模型配置与结果只读保留，当前独立批次按下述真实供应商裁决冻结。驱动退役按场景补话和自动选择作者答案，遇到未预注册追问/暂停只记录原始结果并结束该批，不能由驱动纠正模型到达 PASS。discussionEvidenceChecks 是该既有 verifier 内抽出的纯断言函数，首个消费者仍为 verify，用独立内容变更、候选、追问和失败反例校验；不建立第二场景框架、产品开关或模型调用入口。原 B33 历史证据不重写；此证据维护不代替 R08 当前源码的实模 A/B 与原生绑定。

**B33 当前供应商与外部服务边界（R08 恢复前裁决）。** 现役六场输入和顺序保持，旧 Strata 批次原件不改写；当前 R08 批次允许沿已授权的 Splash 受控参数执行。复用现 `native_b33_evidence/drive` 的配置、`scenario_evidence.assertProviderAndWire`、`request_cost_runtime_recipe` 的受控参数及 runtime 事实核验、`strata_lifecycle.readStrataState` 的只读观察；不复制供应商注册、运行配方或模型生命周期控制。执行前的模型声明、实际 ready/runtime 事实、Provider 调用日志、真实请求 URL 及请求中的模型/effort/max_tokens 必须按实际供应商对账；请求 URL 必须来自该实际 endpoint 的原生产路径，缺失或地址错配均不授信；每条真实调用还须通过现执行双引用绑定唯一持久 ProviderRun 与本批真实作者运行，缺失、混绑、错误身份或终态不能靠同供应商计数通过。未观察到的事实不以默认值补成成功。现 B33 配置在首次作者输入前封存实际模型声明、来源引用与预算，驱动和 verifier 共同消费；不得直接借用旧批次源码标签、预算或把该参数组描述为产品默认。`tauri_slice_verify` 只在既有 B33 注册路径复用现 runtime-facts 观察，不新增生产 hook。原生网络帧与 Provider 调用日志分别说明覆盖范围，未采集原始 HTTP/SSE 不声称已经取得。

作者运行的模型服务不属于 B33 进程树：退役 B33 自行请求 Strata unload 及其“loaded 为 null 即成功”的判据，结束只读记录实际 provider/model/endpoint 与可用状态；不得为验收启停、卸载或修改服务配置。开始失败、观察失败或未知状态如实记录；无实际作者效果时不补写 UI completion。新增私有函数/配置字段仅服务现 prepare→driver→verify 消费链，测试归现 `native_b33_evidence.test.mjs`；生产实体、Schema、独立 harness 和第二控制环均为 none。供应商接线修复只解除当前消费者的运行前置，不能代签 R08 实模 A/B 或完整语义矩阵。

**R08 章范围与作者行为验收的同职责迁移（2026-12-04 R19 退役裁决后）。** 旧七场景专属验收及其独立入口全部退役，不再是现役验收责任方；范围、版本、隔离、确认及持久化不变量由 B28/B35/B36/B47 的现有业务与 Channel/持久化回归承担，摘要来源与维护结算由 R17 的现役原生摘要消费者承担，B71 behavior 继续承担现有作者状态场景。不另建 R08 harness，不以历史场景重放或模型失败作为已验证机制的强制全绿门。当前供应商、runtime/seed/case 原件及预算在 prepare 阶段固定，逐次调用复用现 readBatchAuthoringHistory/bindNativeCalls 与实际 ProviderRun、canonical 请求、原始请求及 SSE 对账；不能仅把 Strata 字符串换成 Splash 或仅凭供应商调用数授信。所有用户发送、ACK、终态、问题与动作按本轮真实身份关联，驱动不能选择推荐／首项答案、追加未冻结补话或自动恢复暂停；waiting/failed/cancelled 如实留证，没有作者决定时不采纳。真实采纳复用当前对象的 available_actions、限定 AX 定位和 actionFrame/actionAck/actionResult，不用全局同名按钮或驱动自报回执。外部模型仅只读观察，不卸载或启停。

章目标、当前基线/版本/hash、原始产物字段、局部未选区与无关章、动作/receipt/canon 约束保持；N4 的条件原话不等于已证明条件为假，条件成立与不成立须以独立事实和输入分别覆盖，不能补话改写原意。作者行为 seed 若没有真实 pending，就不能授信 S3 或多候选状态；需要候选的当前场景先通过实际工作台产生并计入冻结输入/预算。中文正则或关键词命中不负责自然语言语义签字；现回复与独立真实预期沿既有 semantic_review/not_signed/verdict 格式交给独立审读，机器事实仍严格拒绝错绑、缺证与越权。旧批原件、固定语料与失败保持，不因消费者迁移重算历史 PASS。仅在现责任模块补实际缺失的不变量证据，旧七场景失败仍供 B27/B33/B82/R19 语义归因；不复活退役入口。无新增产品实体、API、意图路由、供应商框架或第二控制环。

真实调用没有非终局观察时，观察进入后续请求的义务未触发，沿现 null/not_signed 与 required_mechanism 表达，不把空集合判失败或声称已验证回流；不得为通过验收强迫多一次模型调用。有非终局调用时，每个实际 call_id 对应的完整结果及非空观察仍须进入同 run 后续真实请求，缺失拒绝。终局豁免不能仅靠“它是最后一次请求”，必须另有实际 run/业务结果、canonical/Provider 和作品事实闭合。


**R08 当前原生反证后的格式与缺口规则收束（2026-11-23，实施前）。** B28-native-02 的真实辅助摘要请求同时收到 chapter_summary 的 json/英文必填键与角色四栏文本要求，结果 JSON 外壳被旧标签 parser 混入正式摘要及 mood 派生；A2 的真实 WorldBuilding 请求同时收到作者单句正文限制与 creation 五栏正文强制。两者是实际应用规则矛盾，不能记为纯模型责任，也不能以原有测试已通过维持矛盾。

ChapterSummary 沿现 AuxTaskBuilder → ChapterSummaryGenerator → Domain.ChapterSummary → Maintenance/ledger 一条链统一为四栏纯文本。仅 summary 的 output_contract.kind 改为 text、required_keys=[]，继续由现角色专属说明与 Domain 的 section_order/section_labels 定义四栏；schema_ref=chapter_summary_v1 继续标识相同领域四栏对象，其余辅助任务的 JSON 合同不变。现 Generator.parse_sections 在调用原 Domain parser 前，必须确认输入完整且严格由四个既定标签各一行、按既定顺序、每栏有非空内容组成；标签是该机器格式的一部分，不用于推断作者自然语言意图。拒绝 JSON 外壳、缺栏、空栏、重栏、额外行，不能从任意文本中捞标签或把缺栏补成（无）。明确的（无）继续按现 Domain 声明的缺席语义处理；已查明全四栏（无）被旧空 map fallback 误归为 plot，与 parse_sections 声明的 render_sections 逆变换矛盾，因此同批在原 Domain parser 修正：已识别标签且无有效内容返回空 map，无任何已识别标签的旧纯文本才保留 plot fallback。不另建 parser；按既有“标签前缀行”合同，只在行首识别栏目，行内已知或未知【标签】作为正文原样保留，不能用禁符规则回避原 parser 全局拆分造成的字节丢失。逐行重复的最后有值规则与未知前缀兼容保持。只有完整成功才写新的 ACCEPTED 摘要；失败沿现错误/降级通道，旧正式摘要不 supersede，mood/ledger 不吸收坏输出。没有第二 JSON parser、新表、新 DTO 或摘要修复模型回合；原 JSON 污染证据与已发生写入不回填或抹除。

WorldBuilding 的外层 items/item_id/title/body/rationale 协议与正文形式分开。现 Real.world_building_creation_schema/world_building_guidance 的类型维度只是未明确指定正文形式时的专业指导；正文须遵守实际作者要求的内容、范围和结构，不能无条件加栏目、补待定或扩写。来源、修改依据与不确定性说明归现 rationale，不用正文栏目强制增加作者未要的内容。新建保持真实 task.kind，不伪装 revision；原 revision 保留原稿形态，通用 schema、used_context_refs、唯一性与采纳门不放宽。现接收链已原样接收非空单句 body，故只纠正真实生产提示的责任层，不加模板剥离、关键词特判或输出后处理。

现 report_capability_gap 的 optional alternative_operation_refs 与接收门本来允许没有可行替代，但三处文案无条件要求“最近可行路径”。由现 AuthoringTaskPolicy 单源供应其条件规则，判断规则及 JudgmentToolContract 的工具描述共同消费（作者说明按 §6 的原生 content 合同交付）：说明缺失效果；仅在当前目录或已供应材料证实可行时说明替代路径，否则如实说明目前无法确认；未知的人工或界面操作不能断言可用，也不能断言不存在。真实只读求证与作者已提供的人工路径仍可用，不能把未知转成不存在或为格式捏造操作。替代引用继续受原目录验证，不增加 schema 字段或 capability，不改执行门或重试预算。该次对齐将 TaskPolicy/JudgmentToolContract 分别升至 b27-task-v6/b26-tools-v8；后续会话正文合同升级按 §6 和 B87 §27.5 前向迁移当前引用/测试；旧请求版本及失败原件保持。此合同对齐只消除无替代分支的表达歧义，不供应界面能力表，也不保证模型一定正确。

**R08 原生消费者的当前权威与身份边界（2026-11-23，实施前）。** B33 S4 的目标正文与伴生候选在真实 AX 中为扁平相邻卡片，实际按钮标签来自当前 available_actions；驱动必须消费现 actionLabelsFor，限定真实 artifact 所属的局部 AX 范围，并使用现 revealItem 滚动后重新读取 AX、验证唯一可见按钮。不得用整个作者块中的伴生标题拒绝正确卡片，不得选首个/最后一个同名按钮或加入产品测试 hook。真实 actionFrame/actionAck/actionResult、目标身份、点击前后采纳事务和未选候选保持强校验。

**R08 正式交付身份验收对齐（2026-11-30，作者确认）**：InteractionLifecycle 当前正式交付的 `interaction_id/work_id/session_id` 来自真实提交行，Channel topic 与该 run 的实际状态证明 workspace 归属，不再要求 committed TurnResult 冗余携带顶层 workspace_id。B33 点击前、采纳后及摘要来源、B28 采纳与摘要来源共同消费现 adoption_contract 的正式结果/持久行精确绑定：原始快照中以 Interaction.id 及同 workspace/session/turn/assistant 唯一性核定同一行；真实 body 与行 content.turn_result 全对象相等（不删除字段以迁就旧投影），源 AgentRun 身份与 content.agent_run_id 一致；若 body 明示冲突 workspace 仍拒绝。点击前真实完成帧与相邻持久快照须一致才可进入原候选与 AX 判据。采纳回执、前后态、事务和 summary/ledger 证明不减；不补字段、不复活旧兼容分支、不产生验收专用产品 API。快照记录 assistant 行仅供正式交付归属审计，属运行/交互证据，不计作作品 canon 变更。历史原始失败保留；离线重验只证明此前拒绝原因已消除，不能声称历史发生采纳。

同批 B33 的 22 条实际模型调用含 20 条作者 AgentRun 调用及 2 条合法后台 ChapterSummary 调用，不能把所有日志行强行对成作者 ProviderRun。复用现原始请求/SSE/日志/runtime/计数关联；作者调用继续双引用唯一绑定真实 AgentRun/ProviderRun，辅助调用仅在真实角色、同作品/章节来源及实际结果链足以证明现有辅助 owner 时单独归类。辅助失败也保留真实结果，不捏造成功摘要或 run；未知/错绑调用关闭。全体真实请求、SSE、失败和预算仍计入分母，不删除辅助调用来凑计数。

同一正文采纳还会沿现 AdoptionWorkflow → chapter_summary_maintainer 异步触发 ChapterSummaryMaintenance，再串行 LedgerMaintenance，不能只支持旧 summary_repair 来源或在采纳回执后立刻截断后台分母。采纳来源必须绑定真实 accept 发送、ACK、receipt 与被采纳候选的 source TurnResult；source_ref 为该源 TurnResult 的 turn_id，章节与 revision_base 取真实 reading_projection。prose_fragment 材料按现 items body 顺序以双换行连接、沿 Generator 既有整段 trim，明确 fragment 范围；不能改成整章、添加标题或补 AgentRun。辅助调用可能早于采纳 ACK/receipt 回包，下界取本次真实 accept 发送，不能倒置生产时序。驱动沿现 runStep/pollWire 只读等待同作品/章的摘要及后续 ledger 的 done/error，再采后态；等待计入已冻 turn/root 期限，不触发新的模型或作者输入、不改变异步产品配置。未观察到真实终态、未知调用或中止如实未通过，不能以零新增行或旧成功日志当完成。

账本后态仍由现 B33 scope_rows 保存原行并与 Canonical 对账。只有真实采纳、原始摘要调用、新 ACCEPTED 摘要及同作品/章的 ledger.done 已绑定时，才按现 LedgerMaintenance/Repository 的作用域核派生变化：不得删除旧行，外作品逐字不变；旧行 id/work_id/ledger/subject_ref/inserted_at 不变，仅允许原仓储维护列更新。新增来源限已绑定的本次 chapter_summary:<chapter>@<真实 revision> 或作品级 genre 的 work_profile:<work>；直接章属的 emotion_curve 绑定本章，同作品 arc/conflict 的既有身份可沿原规则全局重算。未知变化缺证不授信，其他作品内容零写门保持。此处仅证明授权、来源与作用域，不在验收脚本复制账本算法或加入文学评分。

**WR01/WR02 既有章摘要修复的外部核账（2026-11-25 前向扩展；原 WR02 裁决记录保留）**：本轮候选保持 tentative、原正文/章节结构/作者采纳回执保持原保护；不能因同窗口出现后台维护就将本轮候选判成已采纳，也不能豁免整个账本。summary_repair 的权威来源必须由开场已 ACCEPTED 的旧章正文逐行身份、revision、scene 顺序和实际字节证明，区别于本轮 receipt 触发的采纳维护；原始辅助请求/完整响应、实际章节/作品、成功摘要及 ledger 终态应闭合。生产当前 repair 的 revision_base=null 和不带 @revision 的 source_ref 如实保留，不能称其本身已证明版本；外部证据用真实源行版本和同场唯一 summary 身份补齐来源核账，歧义/未知/不匹配仍失败，不改产品 source_ref 格式或自动采纳策略。

复用现 B33 的实际辅助调用与 ledger 作用域判据，并在现使命场景的请求事实/采集/Canon 消费者中接线；作者调用仍按真实 AgentRun/ProviderRun 绑定，辅助调用按其真实角色和源结果链独立核账，全体请求、失败与预算都保留。只有证成的维护差异可进入现严格 Canon 比较，旧行身份/外作品/原正文保护不放宽，允许的列及来源仍以既有维护设计为据。未知写入、旧成功日志、只有 ledger.done 或净行数不能构成证明。原 WR02 的 mission_design_only 与 B28 §21.3 失败不重写；不改变原模型配置、HTTP cap=null、读取预算、异步开关或强制额外调用。

新 WR01/WR02，以及需证明原生作者正文的 C9，在原 preregistration 的唯一场景 scenarios[0].evidence.provider_stream 前向登记本批原始流的绝对 dir、mode=observe、upstream_endpoint 与 max_upstream_requests=null。现 validate → prepare marker → checkPreregistration/readConfig 消费同一哈希正文并逐值核回；实际 ready.endpoint 还须与 runtime.observed.provider.endpoint 一致。此字段仅定位和核定既有外部证据，不成为产品参数或新增预算，不从兄弟目录猜路径，不回填旧批；确定性场景没有外部调用时不要求该字段。

**R08 多轮行为的独立维护核账（2026-12-01，实施前）**：沿现章摘要修复证明 owner 推广到已登记 Splash behavior，完整原始 HTTP/LLM 日志/实际持久 ProviderRun/真实 ACK 绑定的各作者 run 全批一对一分账；只有两个 Provider 身份均未命中持久作者记录且有原始已采纳来源、实际摘要与 ledger 终态证明的独立调用才进入维护分母。保留 HTTP GET、有限预注册 cap、所有失败与重复检测。对 start→每次 before→after→final 的实际有序检查点，使用同一全批来源与结果核账，逐窗核原始摘要行/ledger 行及更新时间；后台请求跨作者轮可以由其独立真实生命周期证明，不按最近 run/完成时间归属作者，也不能把中间未知或未闭合变化当作已证明。只将精确绑定同作品、同一对真实快照与 ledger hash 的合法维护变化交给现 L9/HO1 和检查点衔接守卫；其它 canon、正文、已采纳章、设计态权限、候选来源和回执的原判据不变。原始 hash 差异与维护调用全部保留，不能重写快照、统一减调用数、按角色名豁免或回填旧证据。正例为两次独立维护与多作者 run、跨检查点完成；反例为未知/部分身份命中、缺或不匹配原始流/已采纳源、未闭合终态、越权行及将其它窗口的维护证明移用。无观测流登记的旧行为批次仍严格核验；本裁决不改变产品调用策略、业务权限、实际资源生命周期或 M08 语义验收标准。

**WR01 章节设计态的维护归因（B87 §27.6，2026-11-25，实施前）**：章节使命沿现 targetChapterId 表示，不能用 targetWorkId 将其误判为规划使命。维护所属作品从目标章前后相同的 work_id 核定，并与本场作品身份一致；只有同作品、同对快照窗口、同 ledger 表 hash 及完整维护来源全部成立，才解释相应台账增量。使命接收的 protected_rows 只对 chapters 改用现 Canon owner 的 chapter_mission_change_is_legal 精确谓词，保留章 ID 集合/行数、全部 protected 字段、非目标章使命和更新时间、作者版不可覆盖、目标 TENTATIVE 合法转换及时序；章使命的 works Canon 仍须不变，其余表和回执保持。最终完整 Canon 比较继续执行，不拿它的结论循环为维护授信。旧 WR01 缺原始流不能回填或重签；Why/重开仍走 WR01 原严格无调用路径，不扩展下段 WR02 的在途完成例外。无新维护规则、产品权限、parser 或调用。

**R06 WR02 只读因果核验与计数口径（2026-11-25，实施前裁决）**：Why/恢复的只读边界在第一次对应输入投递前开始。全局完成日志数量增加不单独证明这次输入触发了模型；仅对已有完整 ChapterSummary 维护核账中、原始 HTTP request_id/requested_at、实际 LLM 完成双引用与完整维护证明唯一绑定且明确早于边界启动的同一请求，允许其在窗口内完成所造成的精确增量。须逐字段核对 llm_records/provider_runs 前后计数，且全部变化能由该请求的实际完成记录解释；不做统一减一、不接受布尔豁免。窗口内任何新 POST/新 gateway start/重试仍失败，旧任务在窗口内自动发起后续请求也不凭任务名豁免。实际 app start 原行没有 pcall/prun；全量应用启动集合独立执行严格时间核验，不假造逐请求启动双引用，不由完成时间减 duration 猜启动。请求已在边界前发出的直接证明来自原始 HTTP，而非日志标签或数量推测。身份或时间多义、缺完整响应/源版本/摘要与账本终态、未知增量及受保护内容变化继续失败。全体 HTTP、用量、预算与原始失败均保留；仅现 WR02 消费者使用该明确证明，共享 providerFreeInterval 的默认严格语义及其它场景不放宽，不改产品后台策略、异步开关或采纳权威。

WR02 的现役采集由 scenario_evidence.readProviderReadOnlySnapshot 与 native_b71_live_drive 共担：counts.llm_records 与 identities.completed_calls（每项 provider_call_ref/provider_run_ref）来自同一份 llm-calls 原行集合；counts.provider_runs 与 identities.provider_run_ids 来自同一次只读 provider_runs 行查询。原 before/after 两计数字段保持，read_only.provider_identities 保存 before/after 身份原集合，缺失/重复/不完整身份不得先去重或补空。每个 before 身份须保留，新增完成身份须与已核旧维护完成逐一相等；ProviderRun 集合与数量均须相同，仅顺序变化不算调用。start 在采样与输入前，after 全部采样结束后才记 end。read_only.input_events_before 记录进入 Why 前原 native-input-events.jsonl 的行数，first_input_attempt 保存此后首个 attempt 的 1-based line 与原 record；包括 scroll/activate，不能只找点击。核验重读原 JSONL 核回该行、首个顺序、时间及本批 run/应用归属，不信复制字段自报；合法 restore 换 PID/generation 保留当时身份，不与最终 target 强行相等。旧证据缺这些新增采集事实时明确缺证，不回填或重签。字段仅属于外部观察，没有新产品状态、业务事件或第二调用解析器。

同一使命报告的 input_ref_count 必须对应原 mission_inputs 初始输入及 derived 事件的实际数量；本次实际可见读取叶与初始来源的 ref 去重并集另记 supplied_ref_count。两者由现 suppliedMissionMaterials/requestMeasured 的既有输入分别投影，不修改产品事件或把并集当成实际选用数。supplied_ref_count 是该外部报告的新测量字段，现有 retained_basis_refs 继续表达实际保留依据；未知请求仍为 null，不补 0。新增读取引用没有被真实模型选中时保持未覆盖，不通过要求引用特定 ref 或追加样本制造命中。旧 summary/binding/verdict 不重写；封存原件在新目录中的独立诊断只验证新核验逻辑，不成为旧场景的新正式 PASS。

B71 checkpoint 的全会话 pending 权威沿现只读 GET /api/works/:work_id/sessions/:session_id → WorkSessionService.show → WorkSessionRepo.adoption_state；该 owner 已按持久交互及真实 resolved 身份投影全会话待采纳集合。退役从全部 AgentRun.pending_artifact_refs 并集推导全会话 pending 的新错误接线。每个 checkpoint 保存当时真实同作品/会话 HTTP 响应及采集身份，以实际 pending artifact 身份集合和数量消费；不读取跨会话 inbox、不用会创建/激活会话的 resume，不从最终 DB 回填旧快照。缺证、截断、错作品/会话、空或重复身份关闭，不能补 0。新候选以 after IDs 减 before IDs 并与真实发布对象绑定，不能用净计数差掩盖旧 A 消失而新 B 产生；当前 TurnResult 的本轮 pending 数量仍保持其独立语义。HTTP 识别、capture、state/behavior 判据与现测试同批迁移，连续性只比较稳定状态事实，采集时间/原响应留在证据外壳，不建第二 pending registry。现 native_b71_evidence capture 入口沿 ready 已归属 transport 端口访问同回环主机代理；ready.api_url 仍表示后端直连，不改其旧语义。每次 GET 冻结请求起止窗口，以 fetch 收到的解压后原字节 SHA 对账现 proxy body_state.sha256，并核解码 JSON 全对象等于记录 body，再与该窗口新增的唯一完整 HTTP 记录绑定；proxy 的 at 是请求开始时间，较早在途响应不能借日志新尾段混入。现 proxy.responseScope 同步识别 session show 的 work.id/session.id；读侧要求原记录真实存在、每 checkpoint request_id 唯一，before 采集完成早于实际作者发送、after 开始晚于同 run 实际业务结果和运行终态且在下一发送前；最终 DB 状态不能倒推检查点当时已经完成，继续复用现 wireTerminal 的真实运行帧并与 DB 归属/状态对账。只认 ACTIVE 且 read_only=false 的同会话集合；pending_adoption_turn_results 是源 TurnResult 原件，不要求其历史候选并集等于当前 pending_adoptions。

为补齐旧Q3合法停等后未发送的条件成立用例，允许在现corpus/registry另登记Q1→Q2→Q4三步数据分支：保留原三条字节、预期与S2，新的case/journey身份按连续序号冻结；原四步分支、Q3与旧证据保持。不得复用停等旧会话、代答或虚构pending，原稿与修订稿须由新批真实前两轮产生。B28缺场沿现子集选择各自从原seed单独执行；新批预算由B87 §19.44预先限定，执行后不得为取得通过扩充。

**R08 作者确认的收敛裁决（2026-11-25）。** 模型负责理解意图、决定需取证/澄清/讨论或建议执行；APP 负责可信事实、已有工具和确定性对象/版本/来源/权限/采纳边界。优先补真实供给/能力缺口，不增关键词路由、第二语义判官、特例 prompt 或为通过样例而后处理模型内容。现有目标歧义与授权机制先核独立正反例；同名但充分上下文已消歧不强制询问，无充足证据不能把模型猜测当作者授权。采纳状态不等于信息事实性质；来源绑定与正文/摘要推断的语义信用应分别核定，只有查实责任缺口才修改现 owner。保留适格完整语义矩阵、原生 Tauri、A/B 和真实调用证据；2026-11-26 作者明确原三轮来自错误作品，撤销其及其循环输入的业务验收、签收前置与强制复跑资格，只保留历史诊断（B87 §38）；预注册有限批次，不反复重跑刷成功。应用、验收消费者缺陷须修复；正确充分材料和可行能力/边界下的模型语义失败保留 FAIL 原件、独立归因与影响，逐项明确残余风险裁决，不能改签失败或自动豁免适格场景核心目标/作者主权/系统不变量。批次签收评价应用机制达成与实际作者效果，不要求证明模型永远不出错。B89、B90、B91 独立承接，不作为整项前置，实际共享缺陷仍据证定责。



### 6.5 R08 CP2 · 共同责任的源头收敛方案（2026-11-27 作者确认）

**性质与边界。** B87 §84 的CP0/CP1已签收，§85为本方案唯一实施规划/决策状态入口；这里定义作者已确认的增量设计，而非实施记录。沿愿景§2.3/2.4、00c G1–23、ADR0033/0035、VS00L、§6.2/6.4与已批准的原任务，保持模型理解意图、应用提供真实事实和确定性执行、作者拥有最终采纳权的边界。不得为§84 K01–15创建15个实体或第二主链。D1–D3 已由作者明确裁决，前向替代 §6.2 与 VS-02A 对应产物单位；其它 Frozen/Accepted 义务不变，不自动批准未确认的新业务语义。R09–16/B89、B90独立排版产品、B91独立轮步统计/durable完整交付保持各自任务；实际影响本批的共用缺陷不能转移后销账。

#### 6.5.1 目标主链与唯一事实所有权

保持已存在的跨app依赖方向。逻辑上的单一事实流不是新增运行时对象：

真实作者输入/作者动作 → 当前会话与运行目标 → 模型原生判断或合法计划步骤 → 应用绑定当前对象、权限和专业AuthoringTask → 同一RequestIR/真实材料与执行门 → Provider原生结果 → 按本次业务合同接收、组装、必要评审 → 正式交付及作者动作事务 → 只读作者视图/回放。

| 事实 | 现有责任边界（收敛目标） | 禁止的二次权威 |
|---|---|---|
| 作者输入、目标版本、动作来源 | Interaction/AuthoringSessionLog、AgentRun及真实受理；作者原话和模型目标解释独立 | 合成frame/turn、按钮文案、旧socket缓存、同文本或title推身份 |
| 意图、能力、具体目标与效果 | JudgmentDecisionToolContract/JudgmentProtocol及AgentPlan原结构；应用AuthoringTaskBuilder只绑定校验当前对象和真实材料，产生既有AuthoringTask | 重新解析作者词面或模型解释文本；新Router、第二Task、从候选长度/文本反推授权 |
| 材料供应与真实观察 | RequestIR.Scope/Observation与既有材料owner；CarryRegistry统一决定现役预选携带，业务端口返回真实来源/版本/覆盖 | 可读取目录、source_refs、旧历史、模型自报直接授予可见/已用/全文；固定全量packet |
| 原生执行与外部协议 | Gateway、现共同SSEStream/decoder/NativeToolExchange、ProviderRunLog；三wire投影同一IR，原始响应与执行计量保留 | 按vendor复制业务语义、把截断当成功、无usage填0、把纠错消息伪装作者输入 |
| 执行准入与运行完成 | 原GateOrder/ExecutionOrchestrator/AgentRunServer/Budget，真实run目标、目录、权限、当前版本及额度 | 只按profile允许集代实际权限，任意artifact即goal_satisfied，局部错误吞成成功 |
| 输出合同与采纳单位 | 现ToolOutputContract及其CreativeItemAttributes定义本次输出形状、约束及组合语义；ArtifactAssembler把实际结果物化为既有TentativeArtifactSet/明确采纳单位；已存在的AvailableActionBuilder/TurnResultBuilder消费相同实际单位 | 同类型列表在schema、assembler、UI、adoption各定义；缺companions权限仍收；把两个备选串接为一篇 |
| 质量及修订 | 现ProseQualityEvaluator/Service/Policy/QualityFinding及修订入口；TES等现有交付边界消费实际结果 | 由profile是否恰好注入evaluator决定评审义务；未执行报告语义通过；伪quote/ref/span |
| 受理、业务效果与结果 | 现AuthorActionAdmission/AdoptionWorkflow、既有receipt/idempotency、实际repo事务、AgentRunLog结果事务/DecisionTrace | 先写效果后另写receipt、从旧行为或payload-only重传授新权、trace早提交或广播假成功 |
| 当前作品与作者面 | 真实accepted对象、Memory/Reading/summary/ledger既有端口，WorkSessionRepo/Service和现UI投影 | 旧状态覆盖新选择、投影写权威、用role+turn+text代消息身份、无证据回放complete |

同一事实在各层可有职责明确的派生表达（如原生wire与领域对象），派生不取得独立修改权；应用保存当前事实，provider adapter不负责业务决定，domain不引入common/agent/application依赖（AGENTS的Umbrella方向不变）。现 Common 与 Domain 各自只依赖Foundation，禁止为共享产物规则让Domain反向依赖Common或把业务放进Foundation。校验仅位于真正信任边界：外部响应解析一次，已验业务值由内部消费者保真；持久化事务时再次核当前版本/授权是新的事实时点，不是重复解析。

#### 6.5.2 源头语义与业务合同（已存在对象优先）

- **判断和计划不得丢真实执行参数。** 复用 JudgmentDecisionToolContract 现execute分支、AgentPlan已有 target_chapter_ref/target_chapter/requested_chapter_raw/authoring_intent/target_word_count等结构、AuthoringTask既有scope/output_contract/source。同一能力的字段适用/必填/合法值由同一个现合同规则派生，plan step的同一能力参数沿现有结构承接，不复制第二Task/执行计划，不允许未知、无关或冲突字段。计划是建议不是授权；每步按真实当前事实绑定、重新gate。缺实质语义时通过现explore/ask_author/真实失败回流处理，不默认为另一能力/目标。
- **S1 通用执行转换（2026-11-27 技术细化，§49 JP03）。** 现 AgentNextStepDecision 持有创作 action 所需现有字段投影（artifact_type、authoring_intent、target_chapter/ref、requested_chapter_raw、target_word_count）；从已接收 AgentPlan step 构造 decision 时同源传递，exploration_query 单独保留为探索参数。六个专业 Flow 复用现 AgenticNextStepPlanner 将 decision 与真实 step Frame 转换为 MicroPlan，保留现 profile 工具允许集及后续 gate，不以机械构造授予权限。风险级别不得在计划转换中降级。专用/混合 flow 的同一正文 step 必须得到相同目标、意图、字数；现 AuthoringTask.output_contract.target_word_count 保存已选正整数正文估计，恢复保真，非硬字数质量门，brief 仍同源派生；本窗口不改写判断入口/计划选择规则、不将结构化字段的传递代签目标材料资格或直接判断的字段适用合同。以真实 Writer request、候选、恢复和权限反例验证，不以字段数相等代替实际消费。
- **S1 正文判断与计划参数同源（2026-11-27 技术细化）。** 原 AgentPlanToolContract 作为正文参数字段 schema 的唯一 owner，判断 execute/prose_writing 与计划步共用 intent/target_chapter/ref/requested_chapter_raw/target_word_count；direct 必须明确 intent（null 为无明确续写/重写意图），已提供字段合法且其它能力不携带写作语义。直接判断已验的原生调用与其现 validation_result 记录当前真实 input ref/goal version；后续专业计划从本 run canonical 记录按相同输入与目标版本派生绑定，只保留 source call 身份及已确定参数，不另建权威状态。原动态计划、按需探索、使命和 gate 保留；计划不可改选已确定意图/目标或字数，尚未确定的目标坐标仍由实际读取细化（最终引用存在性/旧标题回退独立核定）；新作者目标不得继承旧裁决。计划修订/状态摘要同源消费现 AgentNextStepDecision.execution_parameters；已完成前缀保留实际执行语义、风险、探索参数。现 D7 显式反馈后的失败处置保持原边界，不可覆盖已验 direct 语义；不新增默认历史兼容分支。
- **S1 正文目标身份执行边界（2026-11-27 技术细化）。** 沿 TES 既有 WritingCoordinate/MissingPolicyResult 入口消费模型已选 ref，按当前作品章节索引一次机械校验存在/归属，坏 ref、缺失、索引不可用、歧义不得生成 Writer 候选，不以作者原话、历史标题编号或最近已写章补选。仅模型明确提供的精确标题在当前结构索引唯一命中时可机械绑定真实 ref（不是重新理解意图）；无具体目标且无续写/改写意图允许新稿无章绑定。无持久读端口的显式同作品结构快照可提供实际条目，已配置读口失败不回退快照。已绑定 ref 同源消费正文、目标结构、卷蓝图、执行简述、使命和候选归属；旧标题不覆盖当前展示名。材料内容版本及完整供应资格仍按 S2/现 observation owner 核定，不以 ref 存在代签其内容版本。
- **专业业务字段明确且最小。** 已有世界产物分类源 ToolOutputContract.creative_artifact_types 与 AuthoringTask.output_contract.artifact_type（WorldBuildingAdapter已消费）。建议将world_building的实际artifact_type从模型结构化判断贯通现Task；不恢复作者词表。角色已有character_ref、narrative_role枚举、CharacterProfile及profile revision的changes/payload；推荐模型明确给本次narrative_role目标值，应用只查枚举、真实详情/当前fingerprint和允许字段，复用已存在的作品立项field/value提案思想而非复制另一通用任意字段修改协议。无变更真实no-op，合法多主角保持；否定句、同名、目标角色与参考角色不靠文字再次解释。章重编号复用真实volume/chapter refs及现change_plan.mapping字段族，模型确定范围和明确置换意图，应用计算/校验确定性的连续排序或指定mapping，真实expected_seq/version从端口读取；不以title号码或原话Regex再次选章。具体新字段位置须按真实首消费者的存在性审计确定，不提前创建泛型target/action DTO。
- **S1 角色身份执行合同（2026-11-27 技术细化）。** 原 B29 已明确只修改目标角色的 `narrative_role`，允许多主角，作者明确唯一/替换意图时其它角色仅列为待裁决建议。现 `judgment_decision.execute` 的 `revise_character_profile` 专属参数除真实 `character_ref` 外，必须提供 `narrative_role`（直接复用 NarrativeRole 枚举）与 `exclusive_protagonist`（布尔，只有目标为 PROTAGONIST 且模型理解作者明确要求唯一/替换才为 true；其它情况 false）。其它能力/动作不得携带这两字段。后者只是把原文本推断迁为模型结构化意图，不持久化为角色字段、不扩大授权；缺字段、非法组合不得构造候选。CharacterProfile 同一校验在接收绑定和实际候选边界保留，真实对象/当前指纹/展示可辨认性不变；目标角色本身无变化时不造候选，若明确唯一意图仍有其他主角，只诚实列出需另行裁决的角色，不声称已达成独占。应用不得从 author_input、dialogue_goal 或叙事正文推断角色枚举或排他意图。\n- **S1 世界产物类型（2026-11-27 技术细化）。** `artifact_type` 直接复用 ToolOutputContract 现有五种 world 类型（world_setting/foreshadowing_seed/world_rule_seed/style_rule_seed/constraint_seed），不是新枚举实体。`judgment_decision.execute` 与 `AgentPlan` 的 world_building 步必须显式提供该字段，其它能力/动作不提供（包括 null）；统一字段校验及 schema 由同一合同派生。直接判断的机械步序与模型计划均保留该值，通过既有 PlanStep/AgentNextStepDecision/MicroPlan action 传入 AuthoringTask.output_contract；不在应用解析原话、目标、说明或产物正文，不用缺字段默认值、不允许输出契约改写类型。显式专业 profile 的程序调用须供应真实结构化类型。合法多类型的作者意图按现有 plan 多步表达，不改变现采纳单位（D2 归 S4），不改变权限/候选提交边界。缺失、未知、不适用或冲突均经原校验回流/失败边界，不制造候选。
- **S1 章节编号执行合同（2026-11-27 技术细化）。** `maintain_chapter_structure` 的 execute 必须携带 `change_plan` 提议：`operation=renumber_chapters`、明确的 `volume_ref`（真实卷 ref；仅明确整部作品范围时为 null）、`mode=dense|explicit`；dense 不携带 mapping，explicit 必须携带非空 `mapping`（现有 chapter_ref/to_seq 字段族，唯一章与正整数目标号）。其它能力及动作不提供 change_plan。作者语义及范围由模型确定，archive_read chapters 实际目录提供卷/章 ref、当前 seq/volume_seq；应用仅核真实当前作品/卷/章及已供应目录身份和当前 seq、完整受影响对象范围、冲突，生成现 change_plan 的旧 seq/版本/基线及 effects。标题解析仅供历史展示 warning，不用于身份匹配；不得从原话/标题二次推断目标或交换意图。采纳继续使用原两阶段事务、复核当前范围和候选基线；候选不接受客户端覆写范围/基线。不增加实体或直接作品写入；B30 原验收矩阵和消费者不变，原结案证据只读保留。D2 采纳单位仍归 S4。
- **来源与材料分离。** 依原B01已批准的真实origin_turn_ref及可空origin_frame_ref变更，真实作者输入/作者动作/独立维护来源各自保留，不伪造frame。复用B81唯一会话日志；只按当前作品/会话/目标版本可用材料绑定。已有Scope/Observation、ChapterReadEvidence、AuthoringReadMaterials、EvidenceUsage与原页/hash算法负责材料；版本、成功空、partial、unavailable、stale分别表达，父观察不合格不授叶材料完整信用。CarryRegistry与实际预选生产必须同门，按需Observation不回到固定packet。CapabilityFactManifest只表达已确定机械承重事实与缺位，不能用增加固定注入替代求证；B43已批准missing_policy gate消费真实机械资格，不重复加gate。记忆/账面/摘要/使命沿原owner返回真实scope、来源、版本与material_scope，维护不得成为作者当轮采纳或文学事实的替代证据。
- **S2 首个材料资格窗口（2026-11-27，B29 补验06 前向技术细化）。** 原始工具观察的 status/正文/版本及 canonical 会话保持历史事实，不改写既往 Provider 请求。现 Scope.coverage 允许以真实 `observation_ref`（而非业务对象 ref）为键，记录应用对该次观察的当前资格：`complete/partial` 表示当前核对未失效，`stale/unavailable` 撤销其当前材料资格；后续 Scope 同一观察身份更新优先。原有 coverage 的完整/部分语义不升级，原失败观察不能被资格更新升为成功。现 RequestIR.Observation 统一消费此结构并派生可用观察和 refs，三 wire 通过现 Scope 投影得到同一资格；历史消息及原工具响应原字节/顺序保留。首个真实消费者为角色档案判断：复用 WorkArchiveService 已有目录/详情读口及真实 fingerprint/分页/事实比对，按当前 work、同一实际 selector 核对已出现的观察，不把新内容主动注入模型；相同 selector 每次资格核定复用读取结果。角色新增/身份或详情变更、缺失、跨作品、读取失败不能授旧材料资格；未变更的历史观察合法复用；需要新材料时由模型经现探索请求取得。该窗口只覆盖有实际观察身份的角色档案判断链，不声称已覆盖 S2 其它材料/专业阶段。候选派发与采纳继续核当前真实指纹，不以此次资格代替后续事务门；模型的自然语言语义仍由真实场景独立验收。
- **S2 通用观察资格消费（2026-11-27）。** 复用原 Scope.coverage 与 canonical 观察身份，不另建材料实体。ExplorationService 统一复核已供应且有真实身份的 archive_read 页（经现 WorkArchiveService，含章计划/卷蓝图/摘要、记忆档案面、profile/stats/ledgers）、chapter_read 页和 memory_recall 明确详情页；复用相同 selector 的真实读取与 request_observation 合同，比对实际页文字、facts、refs、versions、覆盖、下一页及已有 hash/段坐标。运行时续读预算提示不充当内容版本。仅验证已供应页，不主动给模型新材料；同次同 selector 复用结果，读取异常诚实 unavailable，失效观察不自动复授资格，需真实新读。父观察原始或当前资格失效不得给叶授信，partial 不提升完整度；应用计划读的 Base 资格随该实际叶撤销。判断/续行、专业计划/使命与 TES Writer Task 构造前共用 AuthoringOperation 资格更新，章段绑定消费实际当前作者输入后的可见合格叶，不直接取 raw blocks 或隐藏历史。保留历史原件、累积登记和实际 scope；只追加资格变化，不重复制造计划探索叶。本窗口不代签 prose_search/召回列表/session_adoptions/session_message_read、非观察型主动 Base 快照及 S3/S4 的全部版本/门禁。
- **S2 剩余观察（2026-11-27 技术细化）。** 沿同一资格入口接入 prose_search、memory_recall 列表、session_adoptions、session_message_read；会话材料须真实当前 work/session 同源，作品级检索不得受会话切换误伤。检索仅证明实际供应的有界结果，非完整正文或全库；空结果随真实来源变化失效。现 FTS 派生索引以实际入索引内容/标题/身份的确定性指纹代替 max(updated_at)，继续使用原派生水位表（仅派生数据迁移，作者数据不动）。普通显式搜索按需刷新；资格核定只读同源快照，不刷新索引，不向模型供应新结果；索引来源不一致时旧观察失效。当前 canonical 原消息、实际读页与真实 session scope 保留，原权限、工具额度和 S3/S4 不变。主动 Base 快照刷新/版本及已声明使用的来源消费仍另核，不以本窗口代签。
- **S2 主动 Base 当前执行绑定（2026-11-27，作者确认方案 B）。** 目标、已选意图、plan step 与当前可变事实分离；在真实专业执行/使命准备处复用 ContextAssembler 及现 source reader，以实际当前 work/session/goal 读取，配置读口失败不得回退 stage_state.context 或旧 spec 快照。非持久调用仅可显式提供同作品事实；不从历史恢复快照获得当前资格。CarryRegistry 决定实际携带，不扩展材料目录；同一实际材料生产 AuthoringTask、请求与 trace，派生段引用以现有 kind/scope 和实际投影内容/覆盖的指纹区分，不冒充业务对象 revision。普通主动 Scope 是本次实际供应的完整 Base 绑定；后续普通 Scope 替换资格，既往原件与累计登记仍保留。真实 planned_exploration 叶按已有观察资格独立保留，资格更新/元数据不伪造新的实际供给；独立 application_base 在没有普通 Scope 时保持真实供给。旧 ref 不能仅因仍可见或同名取得当前信用；明确重供的当前材料与已资格化的按需观察仍可用。原 gate/预算/作者原话/结构目标不变；已确定使命若与当前实际承重事实冲突须按既有修订/缺失流程处理，不自动换目标或使命。不跨 provider 持有事务，不增持久实体、缓存、全局版本管理或固定 packet。先以正文/混合计划及实际供应引用闭合，再核其它 Flow、使命版本与各读口未供应/来源证据，不能以测试绿代签 S2。
- **S2 使命当前资格（2026-11-27，§98）。** 现 ChapterMissionService 成功校验回执绑定实际使命输入投影指纹、当时 goal version 与实际可用观察指纹；不从事后重组快照伪造原依据，不增第二使命状态/持久实体。Writer/大纲执行前复用当前已绑定目标和 ChapterMissionInputs 原选取器、已资格化 RequestIR 核定；已供应投影改变或原可用观察失效即不得把旧模型使命注入，新增不冲突观察不自动否定原证明。当前配置读口失败不能证明原空材料仍有效；自有暂定使命不是其输入设计事实。复用 MissingPolicyResult 和现等待作者出口，明确未生成候选、零本次 Writer 调用，不把已知事实失效伪装为 I-M4 技术降级，不自动改目标/重跑使命/放宽 gate。作者版按当前真实作品/章读取，优先最新作者明确裁决；已确认/改写的使命本身不被模型改写，原确认时依据仅作历史说明，不代签当前事实。原技术失败降级和无使命合法一步预算保持。当前窗口证明实际使命输入/观察资格变化，不冒充底层全部对象版本和物理读优化。
- **S2 执行同源读取（§99，2026-11-27）。** 当前目标身份获得资格后，现 ContextAssembler 按 CarryRegistry 既有角色/事实完备性/账面消费门一次读取真实 work 的角色档案和账本，返回局部成功行集或不可用/未读；TES、使命当前复核与各渲染器消费同一值，不改读口、不回读、不跨步骤缓存。配置端口失败、错误形状或显式外 work 行不是空集合；失败不授信任何该源材料，普通创作使用现 Scope.coverage 明示 unavailable/not_read 与非真空守则，直接角色目录读取不可用不报成功空；已推导使命遇不可用沿 §98 缺失出口，首次推导失败沿已有技术降级。使命选取记录同次来源覆盖，区分未读与真实空；非空只声明所供有界投影，不伪造完整对象版本。既有读口无全库事务，不跨 provider 持锁，不增缓存/持久实体。此窗口只证明角色/账本同源及失败口径，不代签其它读口、底层版本与 S2 全门。
- **S2 正文基线及可选来源覆盖（§100）。** 正文执行读口使用现 ReadingProjectionRepo.chapter_content / canonical assemble 真实同源正文、稿件 span/revision；结构化成功空不同于不存在、未读及异常。配置读口失败或已存在正文/明确续写重写而未读时，不以首稿替代，沿既有 MissingPolicyResult/等待作者出口保留目标与游标，零 Writer/工具调用；未绑定首稿不读。预算裁剪仅是实际供给的尾段，Scope.coverage 记录实际范围、全源 hash 与相交稿件版本；主动材料身份包含供给来源及覆盖，不将投影 hash 当业务版本。摘要及记忆可选读口失败保留真实可用部分、标 unavailable/partial/not_read，不伪造空或完整。原采纳权限与 gate 不变。摘要窗口复用既有结构读 owner，不借全书正文审计取目录。无缓存、第二正文 owner、持久对象或额外模型调用；显式测试读口迁移，不保留字符串旧执行协议。
- **B01 当前真实入口（§101，2026-11-27）。** 新运行的入口归属由现消息/作者动作受理边界产生，构造 spec 的 turn 仅是待受理声明；普通作者消息须由当前 work/session 的真实 receipt 证明 turn 与本 run 同源，声明与实际提交不一致拒绝，未获得 turn 证明不授信；重传保留原运行。面板/独立维护任务没有实际受理的会话 turn 时 origin 留空，parent 仍是执行关联，不将面板 ref 当对话。作者动作由现 AuthorActionAdmission 在真实同 work/session/source turn 核验及原事务内绑定，拒绝错源结果及外 run 交接；当前生产入口未持有真实 DialogueFrame 对象，因此不接收任意 frame 字符串，origin_frame_ref 留空，真实 step Frame 与历史持久值不改。新消息持久化核会话真实归属，不改变原幂等/权限，不重做面板动作受理（S5）、不新增来源实体或额外模型调用。B01 完整外部 Why/原生仍需独立证据。
- **S2 压缩不改变资格与账面版本（§102）。** Canonical 历史决定同一观察身份的当前资格；压缩只决定材料供应视图，不可撤销既有撤销或恢复更早的主动 Base。已撤销的观察需实际新读取得新观察身份，不因后续正向覆盖或压缩复授。若压缩隐藏了当前资格证据，现 checkpoint 仅按其发生时的 canonical 前缀及实际可见观察投影有效资格；同一观察后续冲突的正向声明在该声明位置附纯投影纠正，非 canonical 新消息。隐藏最近主动 Base 时明示旧 Base 不恢复；后续真实供应仍可用。三 wire 同源，原工具返回字节保持，后续普通追加不移动或重写既有事件的 wire 前缀（G7）。主动 Base 先选 canonical 当前供给，再与实际可见性求交，不回落较旧供给。账面现 renderer 从同一次真实行集选取实际逐条与聚合贡献行，内容与来源 revision 同源，Scope.coverage 明示有界派生投影及贡献版本（非完整行、非独立可用引用）；未供应行不授信、无实际版本标不可知，同内容新 revision 改变材料身份。复用现 owner/预算，无新持久对象、缓存、模型调用；剩余 S3/S4/S5、外部验收及性能按原边界。
- **真实运行。** 在原B43批准的13门及B91真实轮步/物理调用政策中收敛当前实际依赖，保留已正确运行/预留预算/合法第三次反馈。缺少必要权限、无真实成功读取或无关artifact不得完成目标；实际未达到的语义与失败由现结果/作者出口处理，不建立第二Goal或任务状态机。三wire正常终止与业务成功分开；按现Result/Usage归一化真实观察量，原成功/失败/取消及未知字段区分；不为缺证vendor擅加全局参数。

#### 6.5.3 候选输出与采纳单位（D1–D3 已获作者裁决）

独立判据：作者只能采纳自己实际看到且被明确授权的单位；组合项是一个作品效果的组成部分，独立候选不得被自动拼成另一份内容。**不能靠正文相同、长度、关键词、模型自称版本或rationale猜采纳单位。** 当前ToolOutputContract.creative_output_schema仅minItems=1，validate_artifact_shape除目标段映射与排版形状外不区分多数单位；现maxItems非ToolArgumentSchema已支持的约束，单改发出schema不形成接收保证。TentativeArtifactSet.adoptable_units现按artifact_type列表分解，AvailableActionBuilder/TurnResultBuilder消费；LocalizedRevision.compose_content按原items双LF组合。现N4真实2份94字符完整版本被拼190字符，未采纳，原证据保留。

| 本次业务产物 | 已确认的合法单位 | 处置与保留 |
|---|---|---|
| whole_chapter整章修订 | **一个完整正文item、一个候选、一个采纳单位**；其body可含任意多个自然段/场次，实际材料仍须完整fresh | D1（作者确认）：前向替代§6.2原允许多个无区间映射items的整章组合表达。schema与实际接收同一基数约束；不将此改变扩到所有新写、续写或大纲，不恢复长度/段数门；合法短整章仍可交付。模型在单一body内写两版仍是独立语义问题，不能宣称结构规则解决所有文学错误。 |
| target_segments局部修订 | 一个采纳单位可含多个item，各自绑定当前已授权的连续源区间；全选集恰好一次覆盖，段外原字节不变 | 保持§6.2现合法多item/原item_id/edited_items/纯LocalizedRevision及事务freshness。不得因D1把多个非连续选区强行变为整章或单片段。 |
| world_setting独立方向/设定候选 | **每个item是独立待采纳单位**；一个复合设定在一个body表达，多个相互兼容/互斥备选分别展示和作者裁决 | D2（作者确认）：world_setting 多项按各原 item 分别物化独立采纳单位，不按 set 合并；既有角色/规则/伏笔逐项同责。单项采用不自动批准或删除其它项，若真实冲突沿现B47/canon边界处置，不建新选择状态机。不能把作者原文登记的单item拆成多个。 |
| character_evolution_seed | 原角色真实一个演化事件及其明确subtype，单个事件的结果不混多个事件/首item替全组决定 | D3（作者确认）：与现单事件role合同一致，单次输出一个item；真实多事件意图沿已有多step分别表达，不禁止作者提出多事件，不为此增加固定调用或新工具。若未来批准一次多个独立事件，必须每项完整身份与subtype且单独采纳，不允许首项覆盖全组。 |
| outline、合法组合新写/续写、原逐项seed与companion | 保留各已有业务组合/独立语义；排版已冻结一个item且须line_break_changes，普通对象修订按现完整对象合同 | 不把所有items一律maxItems=1；按真实task允许的primary/companion类型、是否允许及必填/禁止字段派生 schema+接收。禁止把拒绝的伴生悄悄删除。真实独立companion保turn/tool/call和实际source关系，不机械继承不适用的章级版本。 |

实现方向：ToolOutputContract中唯一一次定义本次artifact type/task的基数、shape、companion与分组语义；复用现CreativeItemAttributes、ToolArgumentSchema（仅补实际缺的schema子集或等价同owner形状规则，不另建验证器）及NativeToolExchange.validate_result。ArtifactAssembler作为现唯一生产边界，将已确定分组物化为既有独立采纳单元。优先利用现有artifact_set_id/item_id、items和source_tool_result_ref表达单元与共同来源，避免让Domain再次按类型决定分组；如实际现pending/恢复/多个消费者不能由现字段表达，先以真实例子说明必要性并另行裁决最小结构调整，不在本提案添加group_id/union实体。AvailableActionBuilder/TurnResultBuilder/AdoptionWorkflow/UI迁移消费同一个已物化的单位，不重复推断。真实既存pending身份与作者数据在迁移前核明，不能为清理旧协议丢弃；不长期双轨、不对旧历史证据重写。

#### 6.5.4 质量、提交与作者可见效果的收敛

- 已知正文产物的独立语义评审义务来自VS00E/ADR0020/VS00L15，不取决于某个Flow有无传evaluator。保留TES既有共同业务交付、ProseQualityEvaluator/Service/Policy和现专用flow的真实执行依赖；迁计划内正文等合法消费者，使同一个真实正文交付合同决定必要评审。真实预算/依赖不足时只报告未完成或unavailable的具体事实，禁止补造调用或把确定性检查完成等同语义passed。保持明确不要求语义评审的纯机械检查、格式/只读/讨论，不为了统一全触发模型。评审结果只引用同次真实目标/正文/版本/hash及可核quote/span，系统验证机械身份/字节，不替代文学判断；合法finding选择/作者修订仍经现门。原QV01（3 provider/0 evaluator却passed）与VE01三明确oracle漏判为负例，分别修产品和外部判据，不混同。
- 现AuthorActionAdmission的strict非采纳路径真实正证为复用先例，普通采纳/方向/面板动作需按相同身份与幂等不变量迁移，保留各自实际业务效果；不把所有动作伪造AgentRun或模型调用。既有receipt/动作摘要必须覆盖实际work/session/source/target/action/版本等语义，完全相同重传只返回原结果，同key异义拒绝。事务内重新读真实行为与对象版本，业务效果、正式受理/交付所需记录与trace按现owner同次提交，事务外真实Provider和后台维护独立归因，失败不广播未提交的成功、不自动重发模型。不得一刀切把整个AgentRun或网络/异步摘要放进DB锁；合法派生维护仍按原来源和真实终态记录。原CA07/AC01/CA09/CA10/PA04/RP10分别验证同一机制在具体消费边界的真实后果。
- 正式Interaction/DecisionTrace与实际运行事实按VS00L16.8保留现原子提交，迁移仍提前写trace或吞失败的consumer，真实已发生调用/取消/失败不得随交付回滚消失。只读回放按真实work/session/turn/run和持久对象存在性核定partial/invalid，作者安全摘要不泄漏内部事实；不建第二Trace存储。UI从真实持久消息身份、source与live run/goal version消费同一结果，实际作者动作以唯一受理回执定位，刷新/重载/迟到响应不能从文字或首末候选猜；ProjectionHint只刷新真实accepted数据。源与消费有冲突先纠正producer，而非叠加前端过滤器。

#### 6.5.5 CP2确认边界与后续验收

技术收敛不改变已获批目标和安全义务。2026-11-27 作者明确确认 D1 单个完整正文 item、D2 逐 item 独立采纳、D3 单事件单 item，按此冻结设计并继续推进。§6.2 与 VS-02A 对应条款已前向修订，旧证据按原范围保留。B87 §85–86 给出比较、存在性审查、必要依赖、负例及 S1–5 实施顺序；不在本设计复制执行进度。真实机制、原适格语义矩阵、有限实模 A/B、真实 Tauri 及受影响全部工程门禁仍按 R08/README 验收；设计确认不等于产品或 CP3/CP4 通过。

## 7. 授权、风险与采纳：完整安全模型（替代旧 R10 巨型任务）

**当前归属**：本节保留单一设计定义。§7.1 的身份、作品隔离、权威执行与独立采纳等既有约束继续适用于 B87；动态可建议集/执行同源、风险治理及 §7.2–7.4 的新增模式、委托和自动采纳建设由 [B89](../../../tasks/slices/B89-author-controlled-execution.md) A01–A08 承接。B87 的完成不等待这些转出功能，但其现役约束、已证缺陷和保留失败不能通过转交销账。本节标题中的“旧 R10”保留 2026-11-13 的历史重排语境，当前批次映射以 B89 为准。

### 7.1 五个独立判断

#### 有界委托的当代执行边界

2026-12-09 设计适配。作者授权是有明确来源的业务事实，至少可判定作品和目标、允许的操作与效果、预算/期限以及撤销。应用先按真实工具与目标决定这次动作是否存在，AuthoringAgent 在执行及恢复前按当前有效委托核范围。模型只看必要的可用工具和剩余边界。作者授权“生成三章草稿”允许交三份暂定候选，不授予覆盖旧稿、跨作品操作或自动采纳。

仅当委托明确允许这项非 critical 写入时，才由同一采纳事务原子核验授权有效性、基线、目标与重复动作，同时提交正式效果及可追溯回执。撤销、失效或过期须在下一副作用前生效。critical 仍需对本次具体操作明确确认。在设置中选择一种模式、模型声称已经获准，都不能代替该授权。优先复用现有真实作者动作、Interaction 及采纳事务；需新增的最小持久事实在 CP0 核定，产品四种拟议模式的具体取舍仍按 §7.3/§12.1 评审。[B89 任务与反例](../../../tasks/slices/B89-author-controlled-execution.md#作者委托的最小闭环)

```text
① 对象/作者/作品身份与允许操作合法？（违法/越界直接 DENY）
② 该 capability + effect + target + 当前版本存在且可执行？（无则 GAP）
③ 此 run/profile/预算可以向模型建议该 effect 吗？（AUTHORIZED SUGGESTION）
④ 真正执行前的风险与权限模式怎么判？（ALLOW / CONFIRM / DENY）
⑤ 创作候选能否进入 Canon？（采纳边界+版本+回执+委托真实性）
```

顺序不可交换。**跨作品越权绝不是“critical 可确认”的行为**；不存在的删除工具也不能因为作者点“确认”被执行。低/中/高/critical 风险只适用于身份/能力/版本合法的动作。

### 7.2 风险的唯一派生

本节能力/可建议效果/执行权限的收束归 B89 A01，动态风险与审批审计同源归 B89 A02；各项实施前仍须核现存 owner、真实消费者和受影响的冻结契约。

- 来源基线：既有 `CapabilityRegistryEntry.risk_class`，不是另造新 `RiskClass` 表；动态调整由已有应用权威 gate 的纯规则对 `capability/effect/target/context` 决定。改写已采纳正文、结构重排和核心设定等实际影响需区分；风险的差异必须可重算、可测试、可审计。
- `MicroPlan.risk_hint` 是模型提示，不是权威风险；`ApprovalAudit` 的风险审计应记录最终系统计算结果，不再维护不同来源的“全部 HIGH”等平行推导。
- 已有 `capabilities` 分为 **系统注册能力**、**run 可建议效果**、**执行权限**、**采纳授权**。仅把当前可建议/必要只读探索最小信息送模型；完整 registry 可经真实现有探索通道查询，`capability_lookup` 如无真实消费不要先行新增。

### 7.3 模式语义与决策表（拟冻结）

以下拟冻结产品语义由 B89 A03–A08 承接，模式持久化与设置入口、critical 确认扩展、委托、自动采纳和 Smart 各有独立批次。本次只调整实施归属，不批准该表，也不改变尚未裁决时的现役采纳边界。

| 模式 | 只读（low） | 创建 TENTATIVE / 中风险 | 高风险已采纳对象变更 | critical（合法且可确认） |
|---|---|---|---|---|
| `manual` | 可直接只读；“每步”指每次有副作用的**执行** | 执行前需作者允许；**采纳仍独立** | 逐对象确认，再按采纳门 | 永远单次明确确认 |
| `risk_based` | 可直接只读 | 可生成 tentative，等待作者采纳 | 逐对象确认，按采纳门 | 永远单次明确确认 |
| `full` | 可直接只读 | 有效委托范围内可执行并自动采纳 | 仅有效委托/合法对象/可回滚时允许；否则明确确认 | 永远单次明确确认；不能靠 full 绕过 |
| `smart` | 可直接只读 | **确定性、可解释策略**根据范围与委托放行；未知降级到 risk_based/manual | 保守确认，不使用模型主观“安全评分” | 永远单次明确确认 |

- 选择 `run > session > work > global`；默认无设置时采用保守、现有产品兼容的 *安全行为*，但**不保留旧代码兼容分支**。模式的作者输入、作用域、版本、撤销与生效时间必须有真实记录。无真实设置事实不能推断作者已经选择 `full`。
- 任何模式下作品边界错误、操作不存在、候选已过期/作品版本变化、预算耗尽先拒绝/缺口，再谈风险。
- `critical` 的确认绑定到确切对象/effect/版本/后果（`ConfirmationBinding`），作者明确同意后在执行时**再次 gate/rebase**；一项确认不得升级成今后自动通行。原文“同意=执行+采纳”的体验目标只有在**原子、安全且对象类型允许**时成立；创作过程要先生成候选的，不可以把尚未存在的候选预采纳。
- `full` 自动采纳必须有作者显式 **delegation scope**（作品、操作/effect、目标范围、可选版本、过期/撤销、签发来源、最大影响界限），实际消费时再次验证、记录系统来源 `auto_adopted`，走**现有 AdoptionWorkflow/Repository 原子写入**，可回滚/可追踪；不可通过只改前端开关或模型工具调用实现。遇失败不“补写成功”；重复提交严格幂等。
- `smart` 不得引入第二 Agent 或规则引擎；只有能用现有 run/风险/委托事实定义可重算策略时才发布，未知/歧义保守退回确认，**B89 不得跳过 A08 就把自身整体任务标 done；B87 按保留范围独立签收，不等待 Smart 建设**。

**R00 冻结冲突补记**：上述 `full` 目标尚不能覆盖 [ADR-0020](../adr/ADR-0020-prose-quality-finding-and-revision-candidate-boundary-v3.md) 的修订/自动采纳边界，以及 [32 §5.1/§11.1/§13.1](../quality/32-human-approval-policy.md) 的现行 HIGH/CRITICAL 人工采纳、批准主体与 maintenance auto-adoption 约束。B89 A06/A07（原 R14/R15）必须先明确哪些对象/effect 可被作者事先委托，并逐条修订受影响 Frozen 条款；未裁决前仍执行原边界。`auto_adopted` 若用于未来审计，只能表示实际系统来源/命中策略，**不是新增 adoption_status**；采纳仍使用既有七态，不能写成作者本人点击批准。

### 7.4 持久化/授权实体红线

`AgentRun.authority_scope`、`ConfirmationBinding`、`AuthorActionReceiptRepo`、`ApprovalAudit`、作品/会话配置是已经存在的起点，**不等于它们已经支持长期委托的授权生命周期**。

R00 的历史存在性审计继续保留；B89 A03/A05/A06 按“现存表/列/状态/消费者/事务”复核模式、确认与委托的现役承载能力。只有可机械证明无法在现存语义中正确表达授权范围、撤销/并发和审计时，允许**最小必要新实体**，并附替代方案比较、唯一生命周期、消费链和退役清单。禁止先创建“通用 Authorization 服务表集”。

## 8. 与冻结设计的差异及先决裁决

| 差异 | 当前已存在基线 | 实施前门槛 |
|---|---|---|
| 纯对话/旧 Scope 去冗余 | VS-00L/ADR-0035 只认可特定显式 checkpoint/closed tool exchanges；canonical 不删改 | R00/03 明确检查 `covers` 的正确性；如需新覆盖语义先补 Frozen 契约/ADR，连同三 wire/恢复/回查测试一起决定 |
| 请求材料从文本到结构化 | RequestIR 已有 message+block，但很多 `scope_update` 仍是长文本 | R02 给出现有 IR 消费者/真实 Provider 展开方式；必要时直接重构现役 schema，删旧拼串分支；不做双轨 |
| 作者可见引用泄漏 | B86 真实模型 C9 失败与两次已撤回实现 | R06 以结构化来源+作者可见字节验证闭环；保留历史失败案例但不保留已撤回代码的兼容 |
| 授权模式/委托/自动采纳 | Registry 风险基线/Orchestrator/Confirmation/Adoption 已存在，**完整委托能力尚未核实存在** | 由 B89 A01–A08 承接；A03/A06/A07 等相应批次实施前先裁决授权行为、持久生命周期与采纳主体，不得以纯文本声明或模型自报代替实际审计与事务；只改现存消费者所需对象，不作为 B87 的新功能前置 |
| 快速迭代 clean | 未发布；ADR-0035/VS-00L 已批准不做历史兼容 | 现行代码/Schema 允许无兼容迁移，旧入口在全部实际消费者转移后删除；仍保留用户已创作数据和历史证据的安全边界 |

**作者授权范围**：2026-11-13 已明确授权**修改设计与任务文档并进行整体性重审**；不代表本文件可以无证据宣称实模行为、数据库事务、作者自动采纳已实现，也不自动替代对 Frozen 契约有实质语义改变时必须留下的裁决和证据。

2026-11-24 作者决定将原 R09–R16 从 B87 独立拆出，B87 保留 R00–R08、R17–R19。该决定仅改变任务归属、依赖和各自验收范围，不批准新的权限产品语义，不启动已暂停的授权治理实现，也不修改任何历史证据结论。

## 9. 验收口径：从证据到真实创作

**分属任务独立验收**：B87 R17–R19 验收 R00–R08 及受影响的现役创作、确认、作者采纳、恢复和三 wire 行为；不要求新增四种模式、长期委托、自动采纳或 Smart。[B89](../../../tasks/slices/B89-author-controlled-execution.md) 必须在 A01–A08 全部功能变更完成后，独立承担本任务的旧规则/重复授权实现清理、真实 Tauri/模型/三 wire、模式/确认/委托/自动采纳事务矩阵，以及对现役创作、采纳和恢复链的回归。B89 不借 B87 R19 的较早结果签收其后续改动，B87 也不等待 B89 的独立终验。以下证据口径按各自任务范围及真实受影响消费者使用。

**机制证据**：结构化输入的 provenance/身份/版本/覆盖/省略；静态 schema/运行时权限不同源的负例；不合法工具/文本引用 fail-closed；重复或交错 checkpoint；跨作品与 stale；真实事务 rollback、撤销、重复提交。

**原生/真实页面证据**：同一作者真实 Tauri 工作台使用独立有效作品与预注册输入连续 3/10/20 轮，真实新消息与 checkpoint 投影；有效场景验证统计查询、纠错讨论、明确操作及真实能力缺口。原错误作品三轮及其循环压力输入仅作历史交互结构/成本诊断，不是强制验收样本或签收门槛（B87 §38）；同一会话跨 run、恢复/取消、现有作者采纳/拒绝及作者可见状态。新增模式、委托/撤销、自动采纳与 Smart 的真实页面矩阵由 B89 在其全部功能落地后的有效基线上独立补齐。外部驱动不植入产品特殊验收分支。

**实模证据**：当前有效模型/provider/推理预算、样本冻结和真实请求证据；测量 input/output/cached_tokens、TTFT、latency、Tool Call 正确率、事实引用正确率、候选可追溯与作者负担。cached_tokens 是 input_tokens 子集，不能另加；必要时以有效独立样本区分模型性能波动。**2026-12-08 作者裁决：R19 历史版本配对 A/B（含 3/10/20 两臂）退出**，不再要求历史源执行或等价前态，不转延期任务；该裁决覆盖本契约及 B87/R19 历史引用中的相应最终门禁，不改历史结果。当前版本真实多轮、实际报文/用量/上下文治理与安全验证保持；写作质量必须有正常小说章节材料的连续性、情绪铺垫、目标外正文保真/文学盲评，不能用短 Token 指标代签。

**强制回归**：`mix check`、`mix test`、xref、arch_check、I1/I2/I3、N-NARR、I-CACHE、B71/B81、当前质量清单/真实 Tauri、三 wire；各自任务必选范围内的任何 FAIL/BLOCKED 均不算该任务最终 PASS。外部供应商无法测试时明确 known-gap，不声称完成全部支持。

## 10. 实施、替换与退役策略

- 按 [B87](../../../tasks/slices/B87-model-interaction-request-projection.md) 保留批次或 [B89](../../../tasks/slices/B89-author-controlled-execution.md) 独立批次的实际归属实施；各批使用独立会话和自身 scope，先重新读取当前分支 HEAD/WIP 与事实/实体审计，再改。B89 的范围迁移不解除暂停或待裁决条件。
- **不兼容历史产品协议**：无 legacy adapter、双写、旧工具 schema fallback、临时开关和“未来过渡”分支；现存消费者同批迁移且删旧入口/旧专属测试。代码变更与完整行为验收同批完成。
- **不是破坏式清空作者资料**：即使未发布，真实作品/会话/已采纳内容/审计证据的丢弃仍需明确告知与备份/数据重置授权；禁止用“无兼容”掩盖误删用户创作事实。
- 结束时盘点新的/退役的 module、struct、表/列、schema、工具、配置、路由/事件、测试 fixture；新增的均须回答“为何现存不能用”，退役的均不得留零消费者/僵尸适配。
- B87 的执行状态只在 B87 总计划，B89 的执行状态只在 B89 总计划；本设计文档不复制 Rxx/Axx 状态，`tasks/NEXT.md` 只记录排期，验收/历史批次可在现有 artifacts/ledger 登记。各自最终完成条件包含本任务全部变更后的清理与集成验收，不能把后续功能证据债务留给另一任务。

## 11. 本次设计重审摘要（2026-11-13）

本节保留 2026-11-13 的历史设计重排原文。2026-11-24 前向拆分后的实施归属见文首与 §7–§10：原 R09–R16 归 B89 A01–A08，B87 保留 R00–R08、R17–R19；下文历史“整体功能变更之后”的验收要求由两项任务各自履行。

保留：四层逻辑闭环、作者主权、真实来源、源头结构化、场景化验收，以及已记录的 manual/risk_based/full/smart 和 critical/full 用户体验目标。

纠正：不新增平行 Request、Capability、Approval/Adoption 存储；不把 `critical` 当越权豁免；不让 manual 的“每一步”与只读操作矛盾；不让 full 自动采纳绕过独立采纳边界；不提前将 `capability_lookup` 写为已存在工具；不让旧 B86 与 B87 双持任务真源；R10 拆分而不是挤进一次会话；最终 A/B 与实模验收放所有功能变更之后。

## 12. R00 增量契约审查（2026-11-13；不自动冻结）

本节区分**已核实的技术事实与工程处置**、**尚需冻结的语义改变**。本次 NEXT 推进授权允许审查后实施；它不构成作者已经选择未裁决的产品权限语义的证据。执行结果和质量状态只记 [B87 §9](../../../tasks/slices/B87-model-interaction-request-projection.md#9-r00-执行记录2026-11-13)。候选包仍保留固定源基线，不逐份覆写历史 fixture 来制造一致。

### 12.1 冻结差异处置表

2026-11-24 仅前向更新下表的后续承接任务；R00 原执行事实、候选包基线及各条 Frozen/Proposed/待裁决性质保持。

| 差异 | 当前可核实依据 | 唯一处置与实施前条件 | 首个消费者 |
|---|---|---|---|
| 第二 Request/Exchange/ModelInteraction 主模型 | VS-00L §4/§16.1、ADR-0035 决策 1/2；候选规范 §2 明确 Exchange 只是离线容器 | **禁止**新建平行聚合/存储/控制环；候选四层视图只能映射现役事实。R02 在现役 IR 细化，不能照搬候选 Request 顶层替换主链 | Judgment/专业创作 |
| Scope 的事实/来源/覆盖结构化 | VS-00L §19.2 已区分 application_base/scope_update/author；候选 Source/Material 是建议表达 | **修改现役归属**，R02 逐字段对账、明确版本与全消费者迁移后实施；保持作者原文独立，不制造 Observation；不另建 ContextBlock 总线 | ContextAssembler → JudgmentProtocol → RequestIR |
| 纯讨论或旧 Scope 的显式覆盖 | VS-00L §16.2 要求非空 `covers.call_ids`；`RequestIR.Compaction.require_call_ids/1`、`project/1` 只选择 assistant/tool 的交换 ID；ADR-0035 决策 3/4/10 | **2026-11-15 R03 工程裁决已写入 VS-00L §16.2.1 / ADR-0035（实施仍见 B87 §14）**：复用真实 run/message 坐标、唯一 covers 与已绑定模型来源的纯讨论摘要，保留作者原文/当前范围/未解义务，精确原文通过现有探索链回查；所有三 wire/恢复/事件/验收同批迁移。禁止只去 Scope 代签纯讨论、伪 call_id、turn_range 截断或第二压缩器 | SessionHistory/Compaction/Replay/三 wire |
| `write_candidate` 与现役候选工具 | 候选包规范 §7 和现役 creative 工具使用 `submit_tentative_artifact`；新用语不能证明缺少工具 | **R05 现役归属已明确**：按 §6/§6.2 复用 `submit_tentative_artifact` 及原生有界纠错，不新增或双注册同义工具；R07 原参数闭合、content 唯一性、现 chapter_ref 保真及原交换内作品校验按 §6.3 前向实施，历史源镜像不提升为生产真源 | NativeToolExchange/ArtifactAssembler |
| `change_reason`/`coverage_note`/`paragraph_only` 与 `rationale`/`target_segments` | 候选包 §4.3、§7 的建议字段不等于现役事实；I1/N-NARR 与现 rationale 原文约束保持 | **R05 必要字段已前向裁决，见 §6.2/B87 §16.34**：保留原 rationale；仅新增 item.target_segment_ids 与 action.payload.edited_items 两个位置，复用原 body 和 scope/effect，不新增同义说明、patch 正文或 region_changes。观察 coverage_note 原职责不变；R07/R08 其它未决项不据此签完成 | Writer/局部修订/作者编辑/采纳 |
| 统一七字段工具结果 envelope | VS-00L §16.5/§16.7 区分 observation、validation_result 和真正执行；候选 ToolResult 不等于现役领域 ToolResult | **R07 前向裁决见 §6.3**：现 canonical 增当时 retryable/budget_after 快照，三 wire 只派生七字段；现 call 关联、原 typed data 和结果种类保留，无观察不造 observation_ref，无历史预算不补值；无平行响应实体 | Judgment correction/三 wire/Replay |
| target / source / observation 引用混用 | 候选规范 §4.3 区分 scope.refs、material_refs、observation_ref、provider_call_ref；§6 约束 used_refs | **R07 按 §6.3 保持分界**；`observed_refs` 由现 Base/Observation 按操作派生，现 chapter_ref 在接收/候选/采纳链保真并核当前 work，不能拿目标 ID 或“可读取”冒充已读，也不能把 observation 身份与领域目标 ID 作字符串集合比较；真实 Base 与真实观察分别校验 | Ref 校验/修订目标范围 |
| `decision` 派生结构 | 已有 Judgment/AgentPlan/ToolResult/DecisionTrace；候选 Outcome 是观察视图 | **复用现有结果和 trace**；是否需要新字段以真实 caller 为准，禁止新建决策器/持久 Decision 真源；Provider HTTP 不新增自定义顶层业务字段 | JudgmentProtocol → Orchestrator |
| 四种权限模式/委托/full 自动采纳 | ADR-0033/0035 保留 tentative-first、无模型 adopt/canon_write；VS-00M §7.3 是拟冻结目标 | **待产品语义及持久生命周期裁决**；模式选择不是任意对象采纳授权。B89 A01–A08 在现存 gate/receipt/事务上补齐，A03/A06 必须证明签发、继承、撤销、到期、并发和范围；未批准前保持现役采纳边界，不能把 map 字段当已实现委托；不作为 B87 保留批次的建设前置 | 作者设置 → Gate → Adoption |
| 自动采纳对象与批准主体 | ADR-0020 明确禁止自动采纳/递归修订；32 §5.1/§11.1 固定当前作者批准主体，§13.1 仅允许 LOW maintenance 进入自动采纳候选，HIGH/CRITICAL 仍人工，且不增第八种 adoption 状态 | **待冻结裁决**；B89 A06/A07 必须对正文/修订/维护分别审查委托是否形成合法例外，保留 sibling、只读 evaluator、一次动作边界及真实审计主体。不能以“已有 auto_adoption_hint”推定 full 已合法，也不能直接删原保护测试 | ProseRevision/maintenance/ApprovalAudit/Adoption |
| 三 wire 流式格式 | 现役 `SSEStream.ChatDecoder`、`ResponsesDecoder`、`AnthropicDecoder` 已分开；见下节官方协议 | **技术纠正** §6.1：共享终态语义，不共享 Chat 字段布局；不改 Frozen 原生保真原则。R07 校验真实 SSE 和重组结果边界 | 三 adapter/流式证据采集 |
| 旧接口与旧证据 | ADR-0035 决策 9/迁移章节、B87 §2.1 | **保持**无历史兼容：各任务的当前消费者迁完即删对应旧入口/专属测试；原始失败证据与真实作品数据不随接口退役销毁 | B87 R17；B89 自身清理与最终集成签收 |

“待冻结”是有明确承接点的设计差异，不等于整项审计无法完成，也不允许后续实现越过该条件。R00 不把 Proposed 自动改成 Frozen，不为未确定的字段先创建迁移或 stub。

### 12.2 三 wire 流式依据

2026-11-13 核对 [OpenAI Chat 创建接口](https://developers.openai.com/api/reference/resources/chat/subresources/completions/methods/create)、[OpenAI 流式响应指南](https://developers.openai.com/api/docs/guides/streaming-responses) 与 [Anthropic 流式消息文档](https://platform.claude.com/docs/en/build-with-claude/streaming)。Chat 的 usage chunk 在启用时位于 `[DONE]` 之前，中断可能缺失；Responses 使用类型事件；Anthropic 使用 message/content-block 事件和 `message_stop`。这些只是协议事实，不证明任一本地 vendor 或当前 decoder 已通过全部实测。

现役实现核对入口：`apps/novel_agent/lib/novel_agent/provider/sse_stream.ex` 及其 `chat_decoder.ex`、`responses_decoder.ex`、`anthropic_decoder.ex`。无原始 SSE 捕获的旧响应 JSON 只能用于已说明的重组层分析，不补造网络事件。

## 13. 有界会话工作上下文的模型交互边界（2026-12-05）

作者确认方案 B，详细契约统一见 [VS-00L §20](VS-00L-authoring-run-transcript-request-ir-contract-pack.md#20-有界会话工作上下文2026-12-05作者确认方案-b前向重构契约) 与 [ADR-0035 前向裁决](../adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md#2026-12-05-有界上下文前向裁决)，本节不另造工作上下文协议或事实源。与旧完整历史默认供给冲突处前向迁移，不改签既有实现。

- **请求身份**：容量校验绑定实际 route/model/最终 wire/有效参数与输出预留；准备计量不是 dispatch/计费，实际 body/目标/版本/取消变化重新核定。Session 级窗口与整理的生命周期按 VS-00L §20.8 统一；application 复用 AgentRunMaintenance 作为现请求前触发/协调入口，不将窗口所有权归 Run。Gateway/adapter 拥有实际准备与发送，common 拥有纯规则，不反向依赖、不造第二 loop。
- **统一执行结果**：按 [VS-00L §20.8](VS-00L-authoring-run-transcript-request-ir-contract-pack.md#208-统一工作集供给结构2026-12-06)，CP2c 的统一运行时维护继续适用全部真实 session 请求。完整执行来源由 application 持有，实际 RequestIR 只表达本次工作集和工具；执行边界保留同源实际准备、采用请求及新增真实执行事实。共享原生交换/判断链按实际供应核响应，原 canonical 只追加新增事实，不用缩减请求替换历史。不得以业务模块主动调用维护或 final-only 返回代替；独立操作不递归维护会话，身份失效不得重用旧请求。三类 wire 只转码，不再次选择工作材料；此为前向迁移目标，现产品状态见 B94。
- **会话与执行归属**：按 [VS-00L §20.8](VS-00L-authoring-run-transcript-request-ir-contract-pack.md#208-统一工作集供给结构2026-12-06)，Session 工作窗口连续演进，合法整理可独立于 Run 的存续；Run/Round/逻辑 Step/Attempt 仍按 UA-01 §6.1 归属。实际触发及模型费用必须有真实执行 owner/预算；不虚构创作 Run、不要求空闲自动整理。已确认的 Run 内准备路径不代表已实现无活动 Run 的独立提交。整理不重置目标、权限、资源或历史效果，正常供给与维护候选共用窗口语义。
- **资格独立于供给**：canonical 合法/撤销/已采纳事实不因未发送改变；used_refs 必须绑定本次实际供应/观察。S2 主动 Base、R08 ref/版本/coverage、旧 Scope 资格、章使命/Writer/作者注册消费者同源；未读/partial/过期/跨作品不授信，不复活旧权限。三 wire 按 §6.1 对实际请求核来源/字节/工具配对与保留责任。
- **证据**：复用 R01 request_cost/ProviderRun/Trace，记录真实使用、估算、unknown、同源净收益与业务/摘要成本；不另造评测。真实 Tauri 与实模分层，实施和原 G6 交接见 [B94](../../../tasks/slices/B94-bounded-authoring-context.md)，B87 原 R19/Issue #4 其它责任保持，历史失败不销账。 2026-12-06 作者裁决长历史合法退出/100/500有界终验独立由 [B95](../../../tasks/slices/B95-long-history-bounded-supply.md) 承接，复用本节同源执行及资格约束，不反向阻塞 B94/R19；具体供给策略仍归 VS-00L §20 核定，不因任务拆分放宽保护。

## 14. P1 内部起草与实际交付

2026-12-15 技术设计建议，基线 `ab0aa1ef`，未实施。产品边界见 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)，接续见 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)。以下示例名称用于说明职责，未冻结 wire 字段。沿现役主 Agent 的原生工具调用链，不恢复旧 Writer 或 `submit_tentative_artifact`。

[CP1 工具职责基线](#144-cp1-主-agent-的创作工具)按主 Agent 实际可用的能力组织下列决定，含开篇交付、失败补正和处理主消息的示例。

<a id="p1-unified-delivery-tool-contract"></a>

### 14.0 统一交付和问答原生工具契约（2026-12-23 作者确认方向、技术定稿）

遵循 [VS-04 本次定稿](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)，本节覆盖 §14 中单份正文专属确认、整卷大纲专属参数以及多人新人物专属确认的过渡形状。保留各领域的独立业务参数和专用写入校验，不建万能 propose/写入工具，不为沟通或格式纠错增加新 Agent。

| 模型业务意图 | 原生工具供给/执行职责 |
|---|---|
| 内部试写 | 现有支持内部起草的创作工具（如 `propose_prose(purpose=draft)`）及相应真实内部材料回读；不交付、不确认，不提供 `request_confirmation` 或 `after_answer`。不要求其他领域无实际消费者时新增内部试写架构。 |
| 交付一个实际业务单位 | 现 `propose_prose`、`propose_character`、`propose_world_setting`、`propose_work_profile`、`propose_outline`、`propose_structure` 共用顶层 `request_confirmation: boolean`。false 仅交付、禁止 `after_answer`；true 表达作者需要决定，必须有 `after_answer: "continue" | "finish"`，应用以本次已核交付生成标准统一确认题并进入现等待。正文继续区分 purpose=deliver/draft；整卷原嵌套 after_answer 迁至此公共约定，不保留双形状。仅当当前上下文可合法等待/替换同一稿确认时供给 true。应用不替模型判断何时需确认。 |
| 对已交付原件发正式确认题 | 复用 `ask_author`，与普通讨论为互斥的输入形状。普通问答保留原 question/replies/preview/mode，附稿仅供讨论，不能承诺写入；正式确认用 `confirmation_mode: "each" | "choose_one"` 与实际 `material_refs`，`mode="ask_and_wait"`、实际 `after_answer`；不传普通回复的手写业务效果。each 支持1份或多份已备齐、可独立决定的交付，原顺序即呈现顺序；choose_one 仅用于需要正式选定一种互斥写法的真实多稿，一题显示各合法版本，确认指向所选原件，不隐式舍弃其他稿。只试读/比较保持普通问题或直接交稿。复用现 question/read/commit 链及 `AuthorQuestionTool.confirm_delivery` 的共同生成、编辑能力；退役仅适用于多人新人物的 `confirm_separately` 及模型拼装独立 `candidate_effect` 路径，不再要求单人选错组模式后重交。由应用依据真实所指稿、内容、可编辑字段及当前可办效果生成权威确认/修改后确认/舍弃/继续讨论选项；不将展示文字当业务授权。 |
| 已明确决定的原稿 | 现 `apply_author_answer` 绑定当前真实作者原话、明确所指交付/版本及授权效果，逐项办理并核实际回执，无新确认。已有明确逐字登记仍用 `register_author_content` 和既有同句原文授权例外；不是任意把新模型生成内容自动写入的机制。 |

**真实供给、回执与恢复。** Prompt 只讲作者业务意图和应用真实能力，明确不存在独立候选卡/手工采纳入口；不要求作者安排技术步骤或管理稿件库存。工具 schema、描述、动态供给与执行使用同一资格事实；只读引用可用于讨论，正式确认选项仅由服务端依据当前目标、版本和实际依赖核定，不能因历史回执/全书变更推断。等待合法性、同稿替换范围、既有普通问题、真实作者授权与回复节奏沿 UA-01。成功回执分别说明“已交付，未写入，可通过对话阅读/改稿”“已登记确认题，等待本题”“已实际写入/舍弃”，以真实 delivery ref、question ref、处置结果为证。不再输出“待采纳库存、请点击候选卡”或错误指向旧入口。失败回执必须准确区分未交付、已交付但问题未建立、问题已登记、效果未生效；若仍符合范围，指向基于同一真实原件的合法恢复入口，不重交、不扩大权限、不要求作者重复已明确授权。真实请求不应让模型继承变化前失效动作。复用原始参数校验及真实回执/历史机制，不以关键词或模型特例过滤回答。

**材料读取边界。** 用一个创作材料读取能力（对外 `read_creation_material`，合并/推广现 `read_prose_candidate` 与结构化原件的定点读取，而非并行新工具），按实际已交付 `delivery_ref`（现 artifact:ref）、既有可用内部 `draft_ref` 和分页读取同源真实内容、版本及来源，历史原件含已决定/未决定均可合法回读，不自动获得写入资格。已有同作品跨会话找稿需求通过精确引用、现会话历史/搜索 owner 承接；若需发现，使用指定作品内实际历史的受限查询（沿既有会话搜索与事实分页，允许按作者指定标题、目标或会话找原件），返回有来源的引用及命中范围、无命中不能断言全书没有，查找词仅定位而不判断语义/授权。禁止提供按 pending/outcome 筛出的全作品待处理库存，不新建索引或台账；去掉模型 `read_archive(facet=pending)` 旧入口前必须保住真实跨会话、结构化原稿和局部版本查阅能力。正式档案/实际取舍/明确稍后问题仍由现 `read_archive` 权威读取；工作材料不是正式事实。实现先通过真实消费者和证据核对后同步替换 tool schema/名称/回执引用及专属验证，不双供给。

### 14.1 在创作工具调用时说明用途

**单份正文交付时请求确认（2026-12-16 作者确认，已实现，待完整复验）。** 主 Agent 可以在同一次正文交付工具调用中明确请求作者确认。应用核实本次交付后，以实际稿件和版本生成确认题、绑定当前合法操作并进入等待，无需模型再调用 `ask_author` 和 `wait_for_author` 来完成这次确认。主 Agent 只表达意图，无需预填尚未生成的稿件或问题 ID。交付本身不触发等待，请求确认也不授予正式写入权。普通创作问题仍由主 Agent 按需提出。交付、问题、等待与正式结果各自可核，见 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)。本次仅确定单稿职责，示例字段及多项编排未由本条定稿。

**普通创作提问的文字（2026-12-16 作者确认，待完整复验）。** 主 Agent 在 `ask_author` 中直接提供普通创作讨论和意图澄清的题干 `question`，有选项时给出 `replies[].answer`，需要说明不同写法的影响时由主 Agent 给出 `replies[].effect`。应用校验、登记并按原意原文展示，不用模板改写或自行补写。校验不通过时向模型反馈，由模型修正。影响说明只表达创作后果，不构成可执行的写入操作或授权。正式写入确认仍由应用按已核实的交付和合法操作生成。

**普通创作提问可不引用原文（2026-12-16 作者修订，已实现，待完整复验）。** 主 Agent 结合当前作者委托、对话和已有答复提出问题。普通 `ask_author` 调用无需填写 `goal_quote` 或选择 `goal_refs`，省略两者仍可正常登记。不为普通提问要求作者原文分片编号。题干和选项仍应符合作者要求。正式采纳、舍弃或原文登记仍须核实来源与授权。

**普通创作提问时请求等待（2026-12-16 作者确认，已实现，待完整复验）。** 主 Agent 可在同一次 `ask_author` 调用中明确提出一个普通创作问题、请求立即等待这道题的答复，并说明答后意图。应用核验后用实际登记的问题绑定本次等待，无需模型预填问题编号或再调用 `wait_for_author`。模型也可先提问、继续备题，再用独立的 `wait_for_author` 指定等待范围和顺序。是否立即等待由主 Agent 明确决定，示例字段 `wait` 未冻结。

**多题先核对登记结果再等待（2026-12-16 作者确认，已实现，待完整复验）。** 主 Agent 可在同一回复中多次调用 `ask_author` 备题。应用逐项回传登记结果。主 Agent 收到本组各题的真实回执后，检查所需问题是否齐全，必要时先纠正失败项，再在后续回复中调用 `wait_for_author`。不在新增本组问题的同一回复中一并请求整组等待。普通单题在一次提问中明确请求立即等待的约定不变。

**普通问答的答后意图（2026-12-16 作者确认，已实现，待完整复验）。** 在 `ask_author` 中请求立即等待或单独调用 `wait_for_author` 时，`after_answer` 只区分 `finish` 和 `continue`。原委托只需收集答案时选 `finish`，答复提交后按实际答复方式和期间的主输入决定能否直接结束。普通多题以作者主动发送为准，填完最后一题仍保持等待。答后仍需处理原委托或依据答案判断下一步时选 `continue`。普通问答的两个等待入口均取消 `follow_up_quote`，无需模型摘录作者要求或回传片段编号。指定等待范围时仍用真实问题引用。主 Agent 无需在收到答案前预判是追问还是回应。

**按答复方式接续（2026-12-16 作者确认，已接续，无回复结束待实现）。** 应用依据实际答复方式区分点选与自由输入。`finish` 下本组已全部提交点选答复、无剩余委托且暂存答复后未收到主输入时可直接结束。从本组首次暂存答复到整组提交之间，若作者在同一主会话发送消息，应用在提交后将整组交给主 Agent 一次，无需模型事先调用工具标记。主 Agent 根据实际先后关系判断中途消息是否影响答案，没有剩余任务且无需回复时调用下文的结束工具。自由答复一律交回主 Agent 理解，即使原话与某个选项逐字相同。交给模型的内容包含原委托、实际问题和选项、作者完整原话及原定答后意图。仅答题且无后续要求时结束，不额外发言。有追问时按实际要求回应。

**普通多题部分发送（2026-12-16 作者确认，待实现）。** 沿用本组问题引用，让主 Agent 能逐题区分实际回答和未答。无须作者声明跳过，也不将未答解释成任由模型选择。即使预告 `finish`，部分发送也按 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果) 接续一次。主 Agent 按原委托判断仍需作者决定的分歧，应用核实真实引用和权限。

**关联主对话中的明确回答（2026-12-16 作者确认，工具已接入，实模仍有误关题）。** 等待普通创作问题时，应用把本组已登记且仍待答的普通问题、问题引用、本次主输入原话及其来源提供给主 Agent。主 Agent 在一次原生工具调用中区分明确回答的题和因本次回答而失去前提的题（示意为 `resolve_author_question` 携带 `author_input_ref`、`answered` 和 `no_longer_applicable`）。两类题均可追溯到这条实际消息，无需摘抄或重写答案。前提消失只请求关闭该题，不生成答案。依据不足时保留原题，其余待答题按原顺序继续。无关补充继续按补充处理。关联不能用于正式采纳或写入。

**已暂存的普通答复遇到主对话改口（2026-12-16 作者确认，待实现）。** 作者先在卡片点选“挂在院子里”，整组尚未答齐，又在主对话说“我改主意了，蓑衣还是挂在门后吧”。主 Agent 当下收到这条消息，不读取或改写已暂存的点选。整组提交后，应用随答复提供每条回答与主对话消息的实际先后关系。主 Agent 结合原题、点选和作者原话理解改口。例中“院子里”虽较晚送达模型，却是作者较早的选择。应用不按消息送达顺序替作者定案。关联待答题的工具不用于修改暂存答案。若原委托只要求选完即停，主 Agent 理解改口后可直接调用无参结束工具，无需另调工具把改口消息绑定为该题的最终答案。

**按需更新未展示选项的影响说明（2026-12-16 作者确认，待实现）。** 主 Agent 处理主输入时，若同组尚未展示的普通问题仍需作者决定，且作者最新答复使某项影响说明失准，可在上述同一次工具调用中指明问题、选项和修订后的 `effect`（示例字段 `updated_effects`）。只提交确需修正的说明，原说明仍合适时保留。不得借此改动题干、选项含义、顺序或可执行动作。未由作者确定的情节只能作为可能性说明。

**未展示普通问题的失效选项（2026-12-16 作者确认，待实现）。** 若仍需作者决定，且主输入补充的设定已明确排除某个答案，主 Agent 可在处理该消息的同一次调用中指明本组尚未展示的普通问题、失效选项及替代答案和影响说明（示例字段 `replace_options`）。保持题干和其余有效选项。仅说明失准时沿用上一条。替代方案供作者选择，不代表作者已经决定。

**已展示的普通问题需要重新提问（2026-12-16 作者确认，待实现）。** 作者明确要求“给我两个位置，我来选”，看过题目后又说明“小屋没有院子”。原选项已无法满足委托，主 Agent 在一次 `ask_author` 调用中提交本次提供的旧题引用、完整新题干、两个符合设定的位置及各自的影响说明，无需先调用工具关闭旧题。应用一并校验，成功后回传新题引用，失败时保留原状态并向主 Agent 反馈具体错误。同组重问时由应用让新题接替旧题在当前等待顺序中的位置，无需主 Agent 重排余题或为此再调用 `wait_for_author`。旧题不追加或替换选项。应用不代拟新题或替作者作答。

**普通创作题可以直接推进时（2026-12-16 作者确认，工具已接入，实模仍有误关题）。** 主 Agent 先结合原委托、原选项和主输入判断是否还需要作者决定。若已能在原委托内直接推进，就在处理该消息的同一次工具调用中指明该题无需再等，并说明本次采用的安排，不补选项、不复问。问题是否展示过不影响这一判断。例中作者说“小屋没有院子”，无论蓑衣题尚未展示还是看过后跳过，主 Agent 都直接按“挂在门后”继续。这一写法来自模型，不能将其报作作者明确回答，也不能据此取得正式写入权限。

**普通问答无需回复时的结束工具（2026-12-16 作者确认，待实现）。** 主 Agent 理解作者答复，核对原委托、后续变更和实际结果后，若要求已满足且无需回复，可显式调用无参原生工具 `finish_without_reply`（示例名）结束本轮。作者另有追问时仍应回应。没有工具调用的空白回复仍按异常处理。

**单稿交付后复用结束工具（2026-12-16 作者确认，待实现）。** 主 Agent 收到 `propose_prose` 的实际交付成功回执后，若作者只要求看稿且委托已满足，可调用同一个 `finish_without_reply`（示例名），不必补写交稿说明。作者还要求解释时给出解释，要求确认时核实提问与等待。交稿失败时按失败回执处理，不能用结束工具代替纠正。

**按实际状态提供结束工具（2026-12-16 作者确认，待实现）。** 应用在组装每次模型请求时决定是否提供 `finish_without_reply`。普通问答收到需主 Agent 理解的真实答复，或单稿已成功交付且未进入等待时，可提供此工具。刚接到创作委托、仍在读取资料、交稿失败或正等待作者确认时不提供。工具可用只代表具备提出结束请求的条件，主 Agent 仍须核对委托和后续要求。

**单稿交付方式必填（2026-12-16 作者确认，实施范围见 §14.4）。** 主 Agent 每次交付单份正文时都要明确选择“仅交付”或“交付并请求确认”。工具契约须声明必填，应用也要校验。前者只交付可阅读的稿件，后者按上段办理。两者均不代表作者已同意写入。遗漏或取值无效时，工具返回具体错误，请模型补正。补正前不公开稿件、不发题、不进入等待、不写入作品。该要求只适用于实际交付，不改变内部起草和普通对话。声明有效只证明选择明确，是否符合作者原意仍须另核。具体字段未定。

**引用原调用补正交付方式（2026-12-16 作者确认，实施范围见 §14.4）。** 单稿正文已完整收到、仅交付方式需补正时，应用在失败回执中说明错误并给出原调用引用。模型携带该引用和修正后的交付方式再次调用原工具，无需重传正文。应用按 §14.2 的来源边界核对同一作品、会话和创作请求，取回原调用中的准确内容及目标，逐字保留正文，再按当前目标版本执行完整业务校验。原文不完整、来源不可核或目标已失效时拒绝复用，不能猜用最近一稿。失败调用只提供原始输入依据，不视为成功起草、交付或写入授权。成功补正只产生一份交付，是否发题由补正后的明确选择决定。

**引用原调用补正取材引用（2026-12-16 作者确认，实施范围见 §14.4）。** 沿用上述原调用补正流程。正文完整且创作依据未发生实质变化，仅 `used_materials` 有误时，工具回执指出错误项并提供可核的原调用引用。主 Agent 再次调用 `propose_prose`，只带原调用引用与修正后的完整材料选择。应用取回原稿，逐字保留正文，不改变目标、交付方式或其他参数，按 [VS-00C §3.0.1](VS-00C-creative-context-assembly-contract-pack.md#301-writingcoordinate) 核验所选来源并重新执行完整业务校验。补正成功只交付一次，其他校验失败仍反馈模型。此决定不开放任意字段改写。

**引用原调用补正位置参数（2026-12-16 作者确认，实施范围见 §14.4）。** 完整正文因位置参数缺失或有误而未交付，且可核实创作目标与实际写入位置未变时，主 Agent 可再次调用 `propose_prose`，只提交原调用引用和需补正的位置参数。应用按 §14.2 核对同一作品、会话与创作请求，取回原稿，逐字保留正文、沿用原取材和交付方式，按当前目录和相关版本重新执行完整校验。通过后仅交付一次，仍按原有规则请求确认和正式写入。目标改变、原位置失效或无法核实为同一位置时拒绝复用，不自动改投。

**合并补正（2026-12-16 作者确认，实施范围见 §14.4）。** 同一份完整正文同时存在上述几类可补正问题时，主 Agent 可在一次 `propose_prose` 调用中提供同一原调用引用和所需的多项修正，无需重传正文。应用逐项核实适用条件，保持原文和未涉及的参数不变，合并后重新执行完整校验。目标、实际位置或创作依据发生实质变化时不得借补正放行。未通过时反馈已查明的问题，不部分交付、不发题、不写入。全部通过后仅交付一次，按核实后的交付方式办理。

**连续补正（2026-12-16 作者确认，实施范围见 §14.4）。** 一次补正后仍有可补正错误时，应用在回执中给出本次调用的引用和待纠正的问题。主 Agent 下次直接引用这次补正结果，只提交新增或需要改正的参数。应用依照明确引用还原原稿与历次修正，保留已经补正且本次未变的参数，重新执行完整校验。各次调用和回执均保留，未通过时不产生作者可见的稿件、问题或写入。全部通过后只交付一次，按最终核实的交付方式办理。

**空书开篇（2026-12-16 作者确认，待实现）。** 在 `propose_prose` 中表达开篇目标，卷、章、场计划由应用按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 生成。交付方式仍须明确选择。开篇目标不单独授予结构写入权，示例参数名尚未定稿。

**同卷顺序续写新章（2026-12-16 作者确认，待实现）。** 主 Agent 在 `propose_prose` 中用前章真实引用明确新章位置，另列实际取材依据和交付方式。应用按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 校验相邻位置并生成新章及场的计划。前章引用仅定位，不能作为新章的写入引用。示例参数名尚未定稿。

**已有空章的首场正文（2026-12-16 作者确认，2026-12-20 已实现）。** 主 Agent 通过 `read_chapter` 读取实际目标章，在 `propose_prose` 中用 `mode=create`、`target.kind=empty_chapter`，在 `target` 内指定 `chapter_ref`、读取时的 `base_hash` 和 `scene_title`，同时提供正文与交付方式。该章的读取记录提供归属路径和空场序列，无需另读整份目录。若误用追加或替换，已读空章返回 `prose_creation_required`，不自动改成创建。应用校验本次请求中的真实读取记录和当前章状态，按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 生成该章内的建场与正文绑定计划。模型无需提供新场引用或结构操作。

**开新卷并交付首章正文（2026-12-16 作者确认，待实现）。** 主 Agent 在一次 `propose_prose` 中表达紧接所读前卷开新卷的意图，携带前卷真实引用、卷名、章名、场名、正文、取材依据与交付方式。应用按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 准备同一稿的结构。请求确认时只生成一道题，不要求模型先取得新卷正式引用或另提建卷。示例字段名尚未定稿。

**在指定的两章之间插入新章（2026-12-16 作者确认，待实现）。** 作者明确指定前后两章时，主 Agent 在 `propose_prose` 中同时传递已读取的两章真实引用，分别指明插在谁之后、谁之前，并提交章名、场名、正文、取材依据及交付方式。应用按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 复核两侧位置并准备目录调整。两章引用不代替正文取材依据。示例字段名尚未定稿。

**填补已预留的空章位（2026-12-16 作者确认，待实现）。** 主 Agent 在 `propose_prose` 中用已读取的真实章位引用标明填空目标，提供章名、场名、正文、取材依据及交付方式。应用按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 核实原位置及必要的前后关系，在原位准备章、场和正文绑定。模型无需提供拟建章场别名或结构操作。实际空位引用与待采纳结构提案引用分开。示例字段名尚未定稿。

**结构提案的内部试拟与独立交付（2026-12-16 作者确认，待实现）。** 主 Agent 调用 `propose_structure` 时明确用途。内部试拟（示例 `purpose=draft`）沿用结构校验，成功回执提供可核对的内部引用。应用只留调用及执行结果，不产生作者可见提案、问题或待办，不改变正式目录。要独立交付目录时（示例 `purpose=deliver`），可直接提交完整方案，也可在同一作品、会话和创作请求内引用成功试拟的结果。应用按 §14.2 取回所指方案，复核来源、目标与目录版本，校验通过后才形成独立交付。用途缺失或无效时反馈模型，不默认交付。示例字段名未冻结。

**独立目录规划的操作表达（2026-12-16 作者确认，待实现）。** 主 Agent 通过 `propose_structure` 说明希望对目录做什么。新增卷、章或场时，用一次新增操作表达类型、名称、位置及定位所需的父级或相邻目标。应用按 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md#4-真实交互候选与材料绑定字段评审候选) 处理位置、对象和挂接，模型无需为一次新增编排 `reserve`、`create_attach` 或自行配对局部别名。其他结构操作也按作者可独立选择的意图表达。试拟和交付共用操作语义，示例名 `create` 未冻结。

**目录试拟引用的使用范围（2026-12-16 作者确认，待实现）。** `propose_structure` 可按上文复用本工具的试拟结果。`propose_prose` 暂不接受目录试拟引用。主 Agent 可参考试拟中的名称和安排，按本稿的创作目标提交所需名称、适用的实际位置依据和正文。应用根据当前目录独立准备并校验本稿结构，不按内部试拟引用加载或合并目录方案。

**单稿可用取材依据（2026-12-16 作者确认，正文已实施）。** 应用按 [VS-00C §3.0.1](VS-00C-creative-context-assembly-contract-pack.md#301-writingcoordinate) 的现有规则向主 Agent 明列本次可选的文学依据，无可用项时给出空列表。主 Agent 在 `propose_prose` 的 `used_materials` 中只选择实际采用的来源。读取返回中的通用 `source_refs` 仍可用于定位，不能直接当作取材清单。应用按实际供给和版本复核选择，错误反馈给模型修正。清单随本次交稿工具的 `used_materials` 声明提供，空清单只允许 `[]`。

**取材短引用（2026-12-16 单稿，2026-12-20 统一三类提案）。** `propose_prose`、`propose_character` 和 `propose_world_setting` 在同一次实际请求中共用一份可选材料和编号。按 2026-12-21 作者确认的 [P1-1 边界](VS-00C-creative-context-assembly-contract-pack.md#p1-1-stable-materials)，同会话换轮时继续供应的同一读取沿用编号，资格仍按本次实际声明核定。每项列出内容说明，`used_materials` 只回传实际采用的短引用，未采用已有材料时明确传 `[]`。应用按 [VS-00C §3.0.1](VS-00C-creative-context-assembly-contract-pack.md#301-writingcoordinate) 还原并核验原始引用对，失效或越界时反馈模型，不自动清空。`revision`、`replacement` 等独立目标仍按实际观察和来源定位。

现有 `propose_prose` 的 mode 描述写在哪里、如何改。旧题目的 `delivery=preview/unchanged` 曾限制后续行为（2026-12-23 已退役）。两者均不能说明某次工具结果是否要交给作者。建议复用各 `propose_*` 的业务参数与准备逻辑，以一个明确且必填的用途区分以下两种调用。协议遗漏或无效走现有工具反馈，不默认公开或猜测。作者原文登记、普通文本答复、只读工具和作者决定继续各守原权限。

| 用途示意 | 典型输入 | 应用结果 | 作者可见影响 |
|---|---|---|---|
| `deliver` 直接交付 | 完整内容或现有合法修改操作 | 准备内容、核对目标和范围，保存真实交付与来源 | 一份可阅读的交付，是否提问取决于请求 |
| `draft` 内部准备 | 与直接交付共用内容结构 | 只留原生调用及执行反馈，供当前工作继续查证、调整 | 无稿件、无问题、无作品变化 |
| `deliver` 复用内部结果 | 明确引用此前已成功准备的内容，可带合法局部修改 | 核对来源与目标基线后按引用取原文，应用指定修改，走同一交付路径 | 只见实际交付稿 |

最后一行是交付的输入变体。单稿直接交付不强制先起草、自审或再发一次发布调用。需要多步创作时，最后一次修改可同时交付；如无修改，按引用原样交付，避免让模型重抄长文。复用引用与重新提供整份正文不得同时充当内容来源。没有真实回执时不能引用同批尚未执行的结果。先以正文验证，其他类型复用用途语义，内容校验仍归各自业务模块。

用途描述作者可见性，不授予写入权限，也不改变试读限制。按作者请求和已有交付回执区分一稿自修、明确多稿或多个独立成果。不要用“最后一次调用”、文案、字数、相似度或每轮硬上限判断。若模型已经将中间稿误作交付，不能在事后撤稿掩盖；该样本记为失败，回查实际请求中的目标、工具说明和已交付依据。此设计不能保证模型每次都选对用途。

### 14.2 记录、引用与回查

- 原生 `tool_call` 与 observation 仍按调用配对。应用从实际闭合交换定位内部结果，复用已有会话、运行、调用身份和内容版本依据。原调用能完整重建的文字不在反馈中复制。依赖局部替换或应用生成内容时，必须能取得当时的确定结果及基线，不能对已变更的作品重新套用旧操作。没有可恢复依据时不得声称已复用。先核现有记录能覆盖哪些输入，再决定需补的最少内容。
- 连续补正沿同一作品、会话和创作请求内的实际调用引用追溯。例如 T2 引用 T1 补交交付方式，T3 引用 T2 修正取材。应用从 T1 取回逐字原文，沿用 T2 的交付方式，核实 T3 的取材选择。不能仅凭时间顺序或正文相同关联调用。无法还原所指内容或无法核实原目标时拒绝复用。
- **连续补正期间的正文供给（2026-12-16 作者确认，实施范围见 §14.4）。** 同一稿件连续补正时，发给主 Agent 的请求沿用原始调用中的一份完整正文，后续补正调用仅携带引用和本次变化，保留各次实际回执。应用为校验还原完整参数时，不把还原出的正文再附到补正调用或回执中。暂不为补正额外压缩或用引用替换原文。沿用既有上下文管理规则，保留真实调用和回执，不按文本相同合并独立稿件。
- 内部准备不产生可供作者决策的 artifact 身份。内部引用只供同一作品、会话、创作请求的执行使用，不进入档案、选项、正式记忆或作者交付历史。压缩后按需用 `session_message_read` 回查真实调用及配对结果。目录、压缩摘要、模型复述均不足以证明原文、交付或授权。依赖的内容和范围须实际可核，不能用另外一版填空。
- 交付复用现有 artifact 身份、来源回合与调用。只有可回读的交付进入 `material_refs`。同步替换 `SessionHistory.proposal_receipts` 对 `tentative_created` 的依赖及 `AuthorQuestionTool.bind_options` 的 pending 查找。交付回执只证明交付。讨论、试读无需自动发题；整组需确认时沿用备齐后逐项提问。禁止将未知交付 ID 填进同批问题。保留原有必要问答调用，不承诺减少全部推理次数。
- `AgentTools` 在输出 artifact 前分流。内部结果不进入 `AuthoringAgent` 的公开交付集合，不触发 `WorkReviewQueue` 的人物提案处理。只要本批另有公开叙述、独立交付、真实决定或问题，其结果仍各自保留。不可对整批一律静默或发布。工具层进度、模型指令和反馈需同步，不得提前显示“已交稿”。
- 沿用 `AuthoringSessionLog.append_messages` 一次事务保存执行消息和本批实际交互，提交后再发布。普通续行和进入等待两条路径都要覆盖。失败不播成功，后续失败不撤销先前已提交的交付，重连按原件身份读取，不按内容相同合并独立稿。作品提交另核作者决定、目标和当前版本。

**反向审查（2026-12-15，实施建议）。** 先复用实际调用记录与直接交付，只有确需跨步骤消费正文时才生成可引用的内部结果。禁止为每次自修再建可检索草稿目录、关注状态或单独发布 Agent。显式用途只表达本次调用目的，无法证明模型已满足委托。把“单稿误交两次”与“作者明要两稿却漏交一稿”作成对验证；按实际请求、独立交付回执与可读原件归因，既不在前端折叠冒充修复，也不把明确要求的多稿按同目标去重。已形成多个交付时，材料身份来自实际交付，不能将只等待其中一个问题推断为整组完成。

### 14.3 流式展示与验证

现主循环消费 `author_narrative_delta`，普通公开叙述继续按原规则展示。内部稿不得放入公开叙述。Provider 的 `AuthorProseStream` 可在参数尚未完整时提取首个 body 为 `author_content_delta`。主循环当前未将该字段作为正文转发。P1 对混用内部与交付的工具参数不向作者通道发出正文片段，不能靠 JSON 字段顺序或第一段 body 判断用途。按调用保留必要执行进度；已提交稿件沿现有交付事件出现。不全局关闭其他用途的流式输出，不将中断的文本当完整交付。

按[原 P1 检查点](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一作者问答收敛2026-12-15)核对真实请求、闭合回执、会话记录、桌面显示和作品效果。重点比较直接交稿是否新增固定调用、连续修改是否重传整稿、压缩前后能否定位同一底稿。新增内部步骤有实际成本，按实测记录，不能以工具次数推算 token 收益。

### 14.4 CP1 主 Agent 的创作工具

**2026-12-16 作者已确认工具职责基线，实施进度见[原任务](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md)。** 按[愿景 §2.1–2.6](../00-vision-and-engineering-roadmap.md)和[五十项审查编号](../notes/2026-12-16-cp1-agent-responsibility-review.md)整理。已确认行为见 §14.1–14.3。六类能力、共用规则及两项新增动作按本节推进。具体字段与回执示例以实际工具契约为准。

作者保留创作方向、指定选择和正式决定。主 Agent 结合持续目标、原话、真实作品和回执，选择下一步。应用提供可靠事实，核实权限、版本并执行。六类能力按需组合，没有固定顺序。普通讨论可以只用自然语言回应，给出创作建议不必随即要求作者选择。提问和等待只在需要作者参与时使用。何时自主创作、何时停下，见[创作职责复核](VS-00D-ai-guided-authoring-contract-pack.md#主-agent-的创作职责)。

**当前单稿实现范围。** `propose_prose/v14` 的单份连续正文可直接 `purpose=deliver`，也可 `purpose=draft` 先试写。已选段的 `propose_prose/selection-v4`、排版和正式章局部修改清单只支持交付。交付时主 Agent 明示是否请求确认，有确认才指定 `after_answer`。原会话负责把交付、原题与等待一起提交。领域层 `AuthorActionInput` 决定该稿可提供的动作，历史记录只能收窄，提交时复核版本、授权和实际作品。原生参数的操作与位置由本次实际供应限定。交一稿给作者看可以直接交付，作者要当场裁决才随稿请确认。问答仍在等待时不能另起一次等待。已有待答题时仍可在授权范围内交稿。唯一待答项是发送时所指的单稿确认题、没有暂存答复，且新稿确实由该稿修订而来时，可在同一事务中以新确认题替换原题。声明据此收窄，执行时继续核对同批操作、版本和授权。前轮读过的原文仍可用于讨论。修改已有正文或候选时，读取入口说明如何在本轮取得可修订的范围，按实际读到的版本与页决定操作。`read_prose_candidate` 按实际可见会话给出交稿和修订来源，排除已知已决稿。历史交付只帮助定位，不代表当前选择、实际读过或得到授权。缺少依据由主 Agent 自行补读，交稿以真实回执为准。已有正文的章节读取本身不授予接续建章位置，必须取得目录定位依据。`read_archive/v12` 普通查阅与定点绑定章位互斥。只有 `facet=chapters`、真实 `target_ref` 和 `for_operation=propose_prose` 一起提供时才可请求绑定位置并选填 `expected_chapter_seq`。查卷章目录用 `facet=structure`，不绑定已有章位。具体进度和续章反例见[原任务](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md)。

**手改与选段。** 主输入携带本次手改，或通过题内“继续讨论”保留手改时，按同一会话的作者提交、稿件、原始交付和正文版本核对。普通整稿补充带上手改全文。只引用选段时给出从底稿取出的 `selected_text` 和字节范围，完整底稿可按所指版本另查。沿 `read_prose_candidate/v5`、`propose_prose` 与 `apply_author_answer/v3` 共用 `candidate_base_hash`。多版本无法定位时先查明版本，不默认原稿或最近一次手改。作者明确选回原稿可按原稿版本办理。只读和选段均不授予整稿采纳权。

版本未匹配的拒绝只说明所指版本无法核实，不推断底稿已修改。主 Agent 重读所指候选，核对实际版本及作者选择后再提交。保留拒绝原因 `stale_candidate_base`、原版本、读页与授权校验，不自动选择另一版本。见 [BUG-020](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#bug-020)。

**完整正文的补正范围。** 原生参数校验拒绝 `purpose=deliver` 且有非空 `body` 的交付时，若错误仅涉及交付选择、取材或相邻插章缺一侧引用，回执给出 `correction_ref`。下一次 `propose_prose` 用 `correction_of` 指向该回执，只提交对应变化。回执说明与该引用可补的字段一致。只有取材出错才重报完整 `used_materials`，其余情况沿用原选择。仅交付时重报 `request_confirmation=false` 并省略 `after_answer` 即可移除误传的答后操作。插章保留原有一侧，补缺失的 `before_chapter_ref` 或 `after_chapter_ref`，执行时重新验证相邻关系。修改正文、改换目标须另行创作。原始输入与回执按会话原样保存，还原内容只用于本次执行和题数核对。成功交付或得到新的有效补正引用后，原引用退出。当前只还原同一请求可见、正式依据更新后成对出现的原始调用与回执。跨压缩回查、其他位置错误和业务校验失败后的补正仍未闭环。

**内部稿的已实现范围。** 试写不传 `request_confirmation` 或 `after_answer`。只返回当次的 `draft_ref` 与版本，不生成交付或问题。`read_prose_candidate/v5` 可用这个引用读合成的正文。用 `mode=reuse_draft` 和该引用沿用一版，改动仅在实际读过的段落上附 `items`，取材只补新增依据。可继续试写，也可一次完成最后的修改与交付。应用沿同一作品、会话、运行和当前作者请求里实际供应的调用及成功回执复核原目标、材料与版本，缺失时拒绝复用。跨压缩回查恢复仍待验证与实现。主会话工具参数仅报告内部长度进度，公开叙述照常发送。

**当前问答实现范围。** `ask_author/v7` 明确区分只登记（`mode=register`）与立即等待单题（`mode=ask_and_wait`）。登记题不提前选择答后动作。单题立即等待和 `wait_for_author/v4` 才指定 `after_answer`。提问所能引用的待定稿件来自本次可见的交付、待选档案或重提原题，排除已有裁决的稿件。没有候选依据时不提供 `material_refs` 或选项中的 `candidate_effect`。原件、当前版本、动作和作者授权仍需执行时核验。

| 能力 | 对应决定 | 模型能表达什么 | 应用要保证什么 |
|---|---|---|---|
| 查证与回读 | 11、12 | 沿用 `read_archive`、`read_chapter`、`search_prose`、`read_prose_candidate`、`session_message_read`。模型决定读什么，交稿时只选实际采用的材料。 | 给出可继续查证的入口，区分位置、可用文学材料、阅读范围和生效版本。 |
| 写稿与改稿 | 01–03、05–10、13、24–27 | 扩展 `propose_prose`。表达写在哪里、内容或修改、实际取材、是否公开和请确认。失败沿原工具有限补正。 | 按目标准备随稿结构，核对原稿与版本，分别报告交付、确认题、等待和正式效果。 |
| 独立规划目录 | 19、20、23 | 扩展 `propose_structure`。按意图新增、预留、移动或交换，选择内部试拟或独立交付。 | 复用结构规则。试拟不占位，不把试拟引用直接传给正文。随稿建章不额外提目录。 |
| 提问与等待 | 16、28、29、34–36、44–46 | 扩展 `ask_author` 和 `wait_for_author`。主 Agent 发起提问、提供普通题原文，选择单题立即等待或多题核回执后等待。 | 登记并保序，保留跳过进度与草稿。已展示的旧题确需替换时，在一次提问里原子关旧建新。 |
| 理解答复并行动 | 30、37–43、47–50 | `resolve_author_question/v2` 按题型处理普通答复或结束单稿讨论前的等待。对真实交付的明确自然语言决定沿 `apply_author_answer` 办理。 | 普通题不产生正式写入权。合法点选走原业务事务。保留答复来源、暂存隔离和真实先后，接续沿原会话。 |
| 结束当前一轮 | 04、31–33 | 主 Agent 先核对委托和实际结果。需要发言就回应，无需发言才请求拟议的 `finish_without_reply`。 | 按实际状态提供并在执行时复核。工具成功后无新聊天消息或额外推理。空白回复不代表成功。 |
| 所有工具共用 | 14、15、17、18、21、22 | 模型按本次声明传参，按回执修正、补读或改变做法。仅真实创作分歧或作者要求讨论时发问。 | 共用输入校验、引用身份与用途、版本复核、失败反馈和现有重复检测。技术错误不转成作者待办。 |

《末班渡船》[既有实测](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md)的 32 次请求都带相同 18 个原生工具，实际调用 7 种。提示中已要求代拟临时题名，仍出现因技术失败而询问建卷的尝试。优先消除交稿所需的内部步骤，不能根据这次样本删除其他工具。

**两个独立动作中，普通题关联已接入，静默结束待实现。** 有真实主输入影响同组普通待答题时，允许处理题目而不触发正式决定。已收到适用答复或已实际交稿且不在等待时，允许静默结束而不生成聊天内容。既有问答、作品取舍及作者原文登记各守原权限，不另设问答模式或按章节场景增加工具。

#### 章级创作用例的 Application 抽象（2026-12-23 作者确认方向）

承接 [愿景 §2.1–2.7](../00-vision-and-engineering-roadmap.md)、[VS-00C 的实际目标绑定](VS-00C-creative-context-assembly-contract-pack.md#3012-目标绑定与坐标消费)、[VS-00J 的作品结构](VS-00J-volume-structure-and-blueprint-contract-pack.md)。**作者确认按创作意图组合业务能力，不要求普通作者或主 Agent 管理底层卷、章、场、Draft 的建位与挂接。** 不把调用顺序、固定工作流、场数、字数或独立评审作为完成条件。具体传输字段在 B92 纵切开工时核定；以下不是已实现 API 声明。

| 业务用例（非新增模块清单） | 现有入口与责任收敛 |
|---|---|
| 获取章创作上下文 | 复用 WorkArchiveService、ReadingProjectionService、StructureMaterial、现 read_archive/read_chapter 的目标发现与材料供给。新章和已有章按同一位置语义表达；缺设计如实报告缺席，按需查完整设计、前文和约束。应用不替模型选文学材料，不整包预注入。 |
| 准备章设计 | 复用 Outline/OutlineProposal 的章与场设计字段及提案规则。区分临时工作设计、作者可见待审设计、已采纳正式规划。允许尚未建位的章目标，不要求先建目录或采纳设计。临时工作设计不产生作品事实、不触发确认题；正式规划仍走原候选与采纳。 |
| 提交整章 | 复用 ProseCreation/ProseCreationTool、ProseTool 的内部试写与正式交付、原候选和 AuthorQuestionTool。Application 组合章目标、所用设计、正文、实际取材以及必要结构操作，返回同一真实稿件、范围和版本。生成前的准备和交稿后说明有不同证据。 |
| 修订正文 | 沿现 ProseTool、ProseRevision、内部稿/待审稿/正式稿基线与版本，局部改稿保持未修改内容和真实结构。只改一段不必另拟章设计；整章再写可调整工作设计，不能暗中把多个独立正式场压扁成一场。 |
| 采纳结果 | 沿 AdoptionService/AdoptionRepository 现有原子作者决策，不建第二采纳门。确认正文不等于确认独立设计、设定或人物；若明确授权不可分割的章结构及章设计随正文变更，须呈现真实效果并提交同一事务。 |

**首个纵切（作者 2026-12-23 确认工作设计随稿保留并可跨轮回读）**：以 prepare_chapter_work 承担章级准备语义，与 propose_outline 正式大纲提案分离，不新增通用 planner 或独立存储实体；与 propose_prose 的现用 target.kind 对齐，允许 opening、after_chapter、空章等合法位置及已有章身份。拟写章尚无真实 ID 时使用目标位置及其真实结构依据，不伪造 ID，也不要求模型拼接 local:key。复用当前 Outline 章/场设计语义。主 Agent 可先提交内部工作设计，随后从实际成功的调用回执引用其版本，或者直接提交正文（允许不经过工作设计工具）。已采纳章纲经原实际读取及 used_materials 使用，不重复生成工作设计；待审设计只能作为明确选择的设计候选，不作 canon。若设计与正文在同一响应提交，只证明存在所提交设计，不能证明写前规划已被消费。

实施语义：prepare_chapter_work 的 target、design 与 used_materials（独立章准备工具，不复用正式大纲提案的参数） 进入 Application.ChapterWork.prepare；输出真实工作设计观察和 working_design_ref。propose_prose 的 create/append/replace_scope 可选 working_design_ref 经 ChapterWork.bind 核实际供给、工作/会话、目标位置与材料版本后，随原正文候选保留工作设计引用和版本快照。新章位置沿现 ProseCreation，章标题不作为身份；整章新建时 scene_title 不再必填，由实际章题或正文默认名称承载。正式交稿回执仅保留设计引用、版本及目标；待审稿的 read_prose_candidate 首页可回读设计内容。read_chapter 的 working_design_only=true 从该章真实已采纳稿件回查历史工作设计，不供正文或版本写权，不冒充当前章纲。直接写稿仍不需要工作设计，已存设计引用历史回读不等于恢复授权。复用 RequestIR 实际供给、canonical 调用与回执及现内部试写作用域，不新增影子运行状态、章纲台账或双向重复字段。复用既有候选 payload 与真实交付记录保存设计快照及来源关系；无新增数据库实体或字段迁移。为作者后续查询保留真实设计版本及其与交稿的关系；历史回读不自动恢复旧工作目标、材料资格或授权。只在目标或实际依据失效时重新核定，不复制全文、不自动读取整本作品。

**2026-12-26 BUG-017 章级位置裁决（作者确认）**：定位是 Application 能力而非固定步骤。prepare_chapter_work/v2、propose_prose/v17 消费同一合法章级位置，包括明确全书章序与相对章序；read_archive/v13 的 chapters 显式选择可按需使用 chapter_target，不是写作必经。章号仅用于解析当前实际稳定身份；拟建目标核定目标父级、左右位置和实际基线，无需主创遍历所有卷章场槽位，也不自动把空正文当成新章。已有章正文底稿版本及实际读取义务不变。新章由应用组合 reserve/create_attach，与独立结构或大纲变更区分；实际应用结构依据保存真实 run/goal 来源与原 owner/order/anchor 基线，不伪造模型已读 observation，也不为独立结构工具放宽读取资格。同一有效目标保护章设计、试写、交稿及最终写入，允许在作者授权范围内明确切换；普通取材不换目标，失效须重新核定。原唯一结构重放及作者裁决事务必须再核真实位置和底稿/文学材料；明确章序的稿件在采用前保证该序号仍成立。普通讨论不因缺交稿而失败，completed 只表示模型结束；以真实持久交付及采纳结果判断实际业务效果。

**文学与结构须分责。** 文学场景内的因果、人物动机、信息差、情绪转移、冲突及感官细节可由一个连续正文实现；规划 scene_plan 不是持久 Scene。不得按标题、字数或数量机械切正文；只有真实结构需求才使用场实体及其独立版本。已有正式多场章的整章编辑必须保留明确的结构语义，独立内容删除/合并须有明确作者意图。正式设计可与正文有不同生命周期。

**已有多正文场的整章修改。** read_chapter/v4 从同一实际正文快照提供 prose_sections（scene_ref、scene_seq，不含内部场标题）。propose_prose/v16 replace_scope 仅一条有正文的 Scene 时以 body 改写原场；多条时用 scene_replacements，按全部真实场引用各交完整非空正文。应用按同一版完整供给及源身份派生实际全场区间，归一到既有 replace_segments 候选、revision_scope=whole_chapter，按当前顺序原子采纳；维持原场、场位和空位，作者只作一次稿件裁决。多场交稿不支持内部单正文试写，不压平或猜测标题分隔，也不授权隐式结构删除/合并；结构调整需单独明确意图。历史不提供可执行的旧平铺方案。

**历史复用。** 退役前的 ChapterMission（目标/必须推进和避免/实际依据）、ReaderEffectBrief（情绪/悬念/读者期待）、ProseExecutionBrief（场级因果、人物动机、信息与情绪、对白、感官）属于有价值的创作设计语义。先逐字段与现 Outline 及实际主 Agent 指令对账，确有缺失且具备当前消费者才补充，复用合适的纯逻辑。不得按照旧名称重新建立三套对象、固定 Planner/Writer/Evaluator、预填全量 prompt packet、强制质量评分或重新引入已退役的独立调度。旧实现存在不是充分保留理由，退役过也不是禁止复用理由。

**反例与退出**：普通作者“开始第一章/一章一起写完”时可以自然取得完整可读章稿、回查实际设计，不被迫下达建位/拆场指令；随后“修改这段，其他照旧”不新增规划门、不改别处。先以实际 API 受理/回执、UI 同源、作者采纳与正式回读证明应用能力，再用普通作者持续协作观察真实创作收益。无工作设计的直接交稿仍合法；主 Agent 已具备正确材料/操作却自行选择薄弱创作不等于应用缺陷。任务及证据见 [B92 章级创作用例](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#chapter-use-case-convergence)。

#### 一份正文交到作者手里

作者要一版《空票》，写完问是否采用，确认后才入作品。主 Agent 用 `read_archive` 读取结构，确认目标为空书，本稿没有使用已有文学材料。以下是一次 `propose_prose` 的参数示意，正文为缩写示例。

```json
{
  "mode": "create",
  "target": {
    "kind": "opening",
    "volume_title": "第一卷",
    "chapter_title": "空票",
    "scene_title": "空船上的票"
  },
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "finish",
  "used_materials": [],
  "body": "老周把缆绳绕上铁桩。脚底粘着张船票，印的是明天的日子。他翻过来，摸出腰包里的旧票根，把两个“周”字挨在一处。缆绳还攥在手里。他又绕了一圈。"
}
```

- `mode` 指创作操作。内部准备用 `purpose=draft`，不公开。实际交稿用 `deliver`，必须明确 `request_confirmation`，请求确认时才带答后意图。问答不再提供 `delivery=preview/unchanged`；普通问答不自动改变后续工具权限，真实作者只读查证及正式写入授权由应用核定。
- 应用核实空书，内部完成三层占位和挂接。主 Agent 明确请求确认后，应用按实际交付的原稿、版本和目录影响登记一道题，只等待本题。模型不另行建卷、发题、请求等待。按 §14.2 先提交再发布。
- 回执分开陈述“第 1 稿已交付、确认题已登记、正在等答、尚未写入作品”，按用途提供稿件和问题引用。等待期间无需空跑推理。断连以已提交记录为准。若只交稿而漏问，`ask_author` 明确请求确认并通过 `material_refs` 指向原稿，沿用真实动作和版本，不重交原稿。
- 按 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 保留确认、修改后确认、舍弃和继续讨论。点选直接走原事务，自由输入交主 Agent 解释。写入前核授权和所指版本，结构与正文一起生效。舍弃不留空卷，讨论不授权采纳。

同样的正文，若只要求交稿不问，明确传 `request_confirmation=false`并省略答后意图，交付有回执后再核对是否收束。若要求确认后续写，明确请求确认并选择 `after_answer=continue`，确认生效后主 Agent 读取正式稿再写。不能从交稿成功推断整项委托已完成。

#### 位置、材料与补正

新建位置沿 [VS-00J §4](VS-00J-volume-structure-and-blueprint-contract-pack.md) 由真实结构支持。开篇核空书，续写指定前章，既有空章指定已读章及读取版本，跨卷指定前卷，插章指定前后章，填空指定空位。共同预留试写只选对应章位。现有选段、排版、改候选等操作仍核底稿和范围。

续写《回声》时，前章引用说明位置，另以[材料短引用](VS-00C-creative-context-assembly-contract-pack.md#301-writingcoordinate)标明实际用到的读取范围。只问“凭什么认出笔迹”时，读所指原稿并回答。要求改稿时，按发送时所指版本修改，有手改时沿用该底稿。如何用票根对照表现不安由主 Agent 判断。

`propose_prose` 区分直接给稿、复用已成功的内部稿、补正完整的失败输入。若只漏交付选择，失败回执给出可补正引用。以下沿用工具并引用示意值 `T1`。

```json
{"correction_of":"T1","request_confirmation":true,"after_answer":"finish"}
```

补正按本工具的补正输入校验，只带变化。应用还原后再按完整交稿规则复验。仅限交付选择、取材引用和位置参数。能独立核查的错误一起反馈，再次补正指向上次回执。原文不全、目标变化、依据实变或位置无法复核就拒绝复用。改变文学内容用修订能力。

<a name="ordinary-prose-delivery"></a>

#### 普通对话里从委托到答复的核对

**BUG-017（2026-12-21）。** [P0-1 读章和交稿指引](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#guixiang-p01-chapter-base)已实施。[P0-2 回执对照](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#guixiang-p02-receipt-reply)已完成。保留实际章、操作与原件引用等结构化事实。把操作再写入说明未稳定帮助补交，已撤下实验文案。依 [VS-00D §3](VS-00D-ai-guided-authoring-contract-pack.md#goal-and-delivery-review) 分工。以“接着写第二章，先看稿”为例。作者只发一条消息，主创仍可在本轮读取、动笔和纠错。下面是不同处境下的选择，不要求固定步骤或额外一轮自检。

**让主创找得到正确的操作。** 工具说明要按“打算对哪个对象做什么”指向所缺依据。沿用现有入口，不把一次素材读取变成必须写到那里的声明。

| 主创判断要做的事 | 应用应说明的实际路径 |
|---|---|
| 已有第二章，要写首场 | 目录能找到章。用 `read_chapter` 读取这一章，无正文也可读。核实该章确无场、位置可达并取得版本后，按当次可用的 `create / empty_chapter` 交到原章 |
| 目标还不确定，或要指定现有章以核对前后关系 | `read_archive` 的 `chapters` 可查章位。主创明确拟写时可按现有契约带 `for_operation`，明示章序可带 `expected_chapter_seq`。定点返回的 `chapter_source` 用于取得底稿 |
| 已有场尚未写、目录有空章位，或确实要新建章 | 分别按已有场、空位或新建位置核定。不能从“没正文”直接推断“没章”。新章由 Application 解析章序或相邻位置并核实结构；已有章仍须取得实际底稿版本 |
| 借第二章设计给第一章加一段 | 读第一章末页取得可追加的版本，允许同时引用第二章设计。取材范围不决定操作位置 |

`AgentTools` 的读章说明明确已有空章也能取得底稿。`ProseInput` 的交稿说明区分缺目录与缺拟写章底稿。按可用位置说明卷末新章引用该卷末章，同卷插章引用相邻的前后两章，书末另开新卷引用末卷。保留现行位置约束、材料资格、同批限制与作者输入。不得接受同批尚未返回的底稿。没有独立定位时不替主创选章，也不因没有单独选章就拒绝已经具备依据的合法提案。

**让主创分得清操作结果。** 原始请求表示尝试。试写复用、失败补正、修改旧稿都要看解析后的实际对象和操作。修订第一章追加稿，仍是要追加到第一章的修订稿。若原交付位置就错了，另按正确章的底稿提案，不能靠改标题或修几段文字搬稿。成功交付后，从同一份已核定提案给出实际章、操作、原件引用和交付时的状态。有修订来源时保留关系。主创通过实际章、`mode`、结构预览及状态区分第一章追加稿和原第二章首场稿。这是给主创核对的事实，作者仍看原稿卡，不增加一条系统代答。

**答复的依据随声称的内容而变。**

- 说“交到哪儿”核对实际稿件与操作。说“第几稿”要核对记录里的稿号，可按需查 `pending`。不能用调用序号、标题或内部编号猜稿号。
- 说“写了什么、改了哪里”应能回到该版文字。已有整稿可直接核实，只有改动项且无法确定合成结果时按原件引用用 `read_prose_candidate`。先前想写的安排不能代替实际效果。作者只要看稿时，避免额外复述故事造成新的失实。
- 说“已经入书”核对授权、裁决和实际写入。需要采用后回读，就查提交后的正式版本。受拒只说明该次没有生效，不能抹掉先前的成功交付。
- 若最终原话与事实相悖，保留可核对的两端。对有可靠引用的结构冲突在对应操作处处理。自由语言中的错述由主创纠正，应用不按关键词重写答复、静默搬稿或自行续开运行。只讨论、不需要交稿时可以直接作答。

#### 主输入与普通待答题

模型收到主输入、委托和可处理的普通问题。先判断是否仍欠作者选择。只有确有变化才表达相应意图。

`resolve_author_question/v2` 用本次 `author_input_ref` 关联 `resolutions`。每项给出 `question_ref` 和 `outcome`。明确回答用 `answered`，前提失效用 `obsolete` 并给出 `reason`，自行决定用 `agent_decided` 并给出具体 `arrangement`。只讨论也能处理普通题。暂存答复未提交时，不能通过该工具结束最后一道等待。题内查证、暂缓项和有材料或正式效果的确认题不得使用以上三种结果。应用核对来源、实际供给、目标及可用范围。前提是否真的失效仍由主 Agent 判断，第 26 组实模有误判。

**单稿讨论（2026-12-20）。** 对作者发送时看见、现在仍等答的同一份正文或整卷大纲，在本次请求实际包含作者原话与登记回执时，工具只列出该题及 `discuss`。主 Agent 判断主输入是在讨论此稿时，先结束该题，再按所指版本回应。应用校验原消息、运行、目标版本、题号、稿件与随附手改归属，按 `closed/covered` 保留讨论来源，不制造作者点选。该批及接续讨论只读，不因此交稿、采纳或舍弃。无关补充或明确要求继续等待时保留原题。修订换题、明确采用仍各用原入口。

| 主 Agent 的判断 | 提议的工具表达 | 应用处理 |
|---|---|---|
| 作者说“就挂门后”，明确回答 | `resolve_author_question` 指明原消息和已答题 | 同一原话可对应多题。核实发送时已登记、已供给模型且仍待答，记录来源。 |
| 作者取消这场戏，问题前提消失 | 同一调用指出失去前提的题及理由 | 关闭并保留原因，无作者答案。 |
| 只补充没有院子，已委托自由发挥 | 同一调用说明无需再等，主 Agent 决定挂在门后 | 已展示与否不改变结论。保留模型采用安排及未发草稿，继续原委托，不代点。 |
| 明确要求亲选两个位置，仍须决定 | 未展示时按需修正说明或替换失效项。已展示且确需重问时，`ask_author` 携带旧题与完整新题 | 保留仍有效的部分。已展示原题不改写，替换失败保留原题。新题承接原顺位，不打断当前输入。 |
| 无关或仍不明确 | 不调用答题工具处理这道题 | 保留原题及其余顺序。不能把主输入一律当成回答。 |

按 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果) 接续。普通题免摘录，正式授权仍核来源。普通问答仅预告 `finish` 或 `continue`。自由输入交主 Agent 理解。卡片暂存答案提交前不传模型。部分作答后发送，或暂存后至整组提交前有同会话主消息，提交后按实际先后合并接续一次，不能因纯点选直接结束。原会话保留真实输入，不另存模型推定的最终答案。

#### 现有执行链必须一起核对的三处

1. **先校验再准备业务。** [AuthoringAgent](../../../apps/novel_application/lib/novel_application/authoring_agent.ex) 已在单工具分发前调用 `WorkDecisionBatch.prepare`，[AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex) 分发时还会规范化参数。现已按 §6.3 在业务准备前用当次实际下发的 Schema 校验原始参数，逐项留回执。保留同批权限、冲突检查与事务依赖，避免过滤错误项后将冲突授权当作合法单项。
2. **区分模型已见与应用刚生成的事实。** 循环对照实际窗口中的登记回执和当前未答引用，拒绝同一回复中备题并另行等待。立即等待只绑定本题及同组必答前提。多题先回传实际登记情况再独立等待，不能省略范围绕过核对。静默结束也不能依赖同批尚未回传的交稿结果。
3. **保持请求、执行与恢复一致。** [LaterQuestion](../../../apps/novel_application/lib/novel_application/later_question.ex) 已筛选工具和同批执行权限。补充动作须保留只读、试读与稍后决定的限制。普通问答统一为 `continue` 或 `finish`，不再索取原委托摘录，桌面只呈现已提交的结果。

以 [AU-05](../acceptance/author/AU-05-artifact-adoption.md) 和原 CP1 为准。核对同稿只交付、随稿确认、确认后继续、过期与重开，以及普通题改口和正式写入的区别。对照真实稿件、动作因果与前后文，不将示例的调用次数或文案当成文学质量判据。

# VS-00M · 模型交互端到端架构与治理契约（B87 / B89 共享设计）

> 2026-12-27 · 作者已确认[四项工具设计原则](#authoring-tool-design)与[统一续读](#model-tool-cursor)。[第一组](#planning-tool-instructions)、[第二组](#reading-tool-instructions)、第三组的[人物查阅 09A–09F](#character-read-instructions)、[人物资料提案 10A、10B](#character-proposal-instructions)、[关系提案 10C-1 至 10C-3](#relationship-proposal-instructions)及[13、14A–14C 人物经历整理与纠正](#character-passage-instructions)已定稿。[第三组余下的作品知识工具](#other-knowledge-tool-boundaries)按方案 B 确认四项查阅、六项提案的职责。[世界规则分项取得方式 D](#world-rule-part-selection)已定稿。[09G、11A、11B 工具级指令](#world-rule-instructions)按 §18.15 整体定稿。[09H、11C、11D 工具级指令](#writing-rule-instructions)按 §18.16 整体定稿。[09I、09J、12A、12B 工具级指令](#plot-and-foreshadowing-instructions)按 §18.17 整体定稿，[第三组原 25 项](#knowledge-tool-instructions)指令全部定稿。2026-12-28 另确认[整理一条时间关系](#time-relation-tool)为独立前台工具，[最小输入原则](#time-relation-input)和[3 类 13 种关系](#time-relation-scope)已定，[整理工具级指令](#time-relation-instructions)整体定稿，[三项时间关系纠正指令](#time-correction-instructions)也已整体定稿。第三组原 29 项指令已定，另有[三项正式资料修订职责](#formal-entry-revision-scope)按方案 C 定稿。[写作要求修订稿](#writing-requirement-revision)指令整体定稿。2026-12-29 [关键剧情事实修订稿](#plot-fact-revision)指令整体定稿。[伏笔与悬念修订稿](#foreshadowing-revision)指令整体定稿。[第五组原六项职责](#prose-tool-scope)及[写前章位核定](#prewriting-position-policy)已定稿，[17 号工具级指令](#write-new-prose)整体定稿。[04、05 题名要求](../notes/2026-12-28-prose-and-structure-tools.md#title-timing)按方案 C 定稿。[18A 末尾续写](#append-prose)整体定稿。[18B 局部修订](#revise-prose)整体定稿。[18C 整体重写](#rewrite-prose)整体定稿。[18D 只调分段](#format-prose)整体定稿。[19 独立目录提案](#propose-structure)整体定稿。第五组原六项指令均已确认。2026-12-29 增列[主创自检结果提交](#chapter-self-check)，[工具指令、选项及反馈](../notes/2026-12-29-pre-delivery-self-review.md#review-instructions)已整体定稿。[第六组作者协作](#author-collaboration-scope)按方案 C 确认十项分工。[20 查阅作者取舍](#read-author-decisions)整体定稿。[21A 新增作者取舍](#record-author-decisions)整体定稿。[21B 修订作者取舍](#revise-author-decisions)整体定稿。[21C 撤回作者取舍](#withdraw-author-decisions)整体定稿。[22A 记录暂缓事项](#defer-author-choice)整体定稿。[22B 撤下暂缓事项](#withdraw-deferred-choice)及[22C 调整暂缓事项的再谈时机](#revise-deferred-timing)整体定稿。[23A 提出创作问题](#ask-creative-question)整体定稿。[23B 请求正式确认](#request-delivery-confirmation)按方案 C 整体定稿。[24 处理已有未决问题](#resolve-author-question)按方案 C 整体定稿，第六组十项指令均已确认。[第七组职责划分](#delivery-tool-scope)按方案 C 确认五项分工。[25A 查找交付稿](#search-deliveries)整体定稿。[25B 查阅指定稿件](#read-delivery)整体定稿。[26 原样登记作者内容](#propose-verbatim-content)按方案 C 整体定稿。[27A 正式采用指定稿](#accept-delivery)按方案 C 整体定稿。[27B 舍弃指定未采用稿](#discard-delivery)按方案 C 整体定稿。运行时未切换，实发基线按生产实现和原始请求核对。各组的[实施去向](../../../tasks/2026-10-27-design-to-execution-reconciliation.md#authoring-design-delivery)由原任务承接。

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

主创兼顾执笔和全书统筹的[四层分工及系统级指令定稿](VS-00D-ai-guided-authoring-contract-pack.md#longform-authoring-responsibilities)见 VS-00D §3。系统级指令给出稳定判断原则，工具级指令解释操作，动态上下文说明这次的依据与可用能力，应用执行机制核定授权和实际结果。本次规划沿用 [VS-00L](VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 的单一请求链，未改变当前协议或权限。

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

**2026-12-30 G1 实施复核收口**：依据当前项目未发布、不保留无现役消费者的历史兼容约束，复核所有现役 `scope_update` 生产者均为一个结构化块，当前开发库的 1,778 条 canonical Scope 无纯文本、混合或空块。退役旧文本 Scope 的接纳、通用投影和专属兼容测试；唯一现役形状保留，不转换或删除历史记录。原字节证据不变，已归档老数据不承诺运行时重放。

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

遵循 [VS-04 本次定稿](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)，本节覆盖 §14 中单份正文专属确认、整卷大纲专属参数以及多人新人物专属确认的过渡形状。保留各领域的独立业务参数和专用写入校验，不建万能 propose/写入工具，不为沟通或格式纠错增加新 Agent。 **2026-12-28 确认的后续分工**见[§21](#author-collaboration-scope)。下述同名提问的两种形状及独立等待是迁移前的路径。后续普通题归 23A，已有稿正式确认归 23B，随稿确认、实际登记核对、逐项授权及处置不变。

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

最后一行是交付的输入变体。现行单稿直接交付路径允许直接提交正文或在最后一次修改时交付，无修改时也可引用内部稿原样交付，避免主创重抄长文。2026-12-29 作者已确认[每章全要素检查归主创交稿前自检](../../../tasks/slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)。直接交付并不免除这项职责。[执行保障方案 C](../notes/2026-12-29-pre-delivery-self-review.md#execution-choice)已确认。应用将已合并修改的完整待交章稿提供给同一主创的后继请求。主创交回可核对的检查结果，应用核实 E01–E37 的覆盖、依据与实际版本，按已核版本交付。最后一步若又改了文字，应先复核变更及受影响部分，不能凭底稿的检查结果交付新内容。同一委托下同一拟交章稿[自主修订最多两轮](../notes/2026-12-29-pre-delivery-self-review.md#revision-budget)，第二轮按需执行，最后一次改动仍要复核。[停改后的处置](../notes/2026-12-29-pre-delivery-self-review.md#after-limit)已确认。对无法满足明确要求的版本不得报已完成，补查和复核不重置修订上限。[检查结果的表达](../notes/2026-12-29-pre-delivery-self-review.md#review-instructions)已定稿。[分段覆盖、复用粒度](../notes/2026-12-29-pre-delivery-self-review.md#review-coverage)按方案 C 定稿，[交付衔接](../notes/2026-12-29-pre-delivery-self-review.md#review-delivery)按方案 C 整体定稿。复用引用与重新提供整份正文不得同时充当内容来源。没有真实回执时不能引用同批尚未执行的结果。先以正文验证，其他类型复用用途语义，内容校验仍归各自业务模块。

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

<a id="authoring-tool-design"></a>

## 15. 按创作意图组织工具（2026-12-28 七组定稿与原案对照）

**上位原则。** 先按[创作效果](../00-vision-and-engineering-roadmap.md#authoring-value)判断这项能力能帮助主创写好哪场戏、避免哪类错误或保护作者的哪项操作，再按以下四项原则设计。按[资料与操作的落地原则](../00-vision-and-engineering-roadmap.md#literary-knowledge-scope)区分能回答的创作问题、独立维护的对象和需要单独提供的操作。同一份资料可以服务多个判断。一个业务结果可以由已有工具、上下文或应用操作承接。独立工具的价值要结合误选、遗漏、调用负担与实际交付判断。见[七组工具复核](../notes/2026-12-27-authoring-value-review.md#tool-review)。

**作者已确认的设计原则**

1. 以小说家的创作意图设计工具接口，应用承担能够确定性完成的技术操作。
2. 从降低模型误用工具的概率出发设计和实现。优先让正确操作容易选、需要猜测或抄录的内容少、错误操作难以误触、结果容易读懂。选错工具、传错参数、处理错对象或范围、误读结果都在审查范围内。
3. **单一职责是降低误用概率的重要原则。** 按创作意图和操作后果划分工具。一个工具只对一种主要业务结果负责。若对象、所需授权或生效方式不同，先划清职责，避免把多项互不相干的动作藏在一个参数中。一个交付物可以有多个相关字段。主创表达一个完整意图后，应用仍可组合多步确定性操作。
4. **作用域与身份隔离。** 所有模型工具统一由 Application 层提供。应用根据真实运行环境绑定作品、会话、当前委托及目标对象的内部身份，核对来源、版本和操作权限。模型不得自行选择或改变所属作品和会话。同一作品的正式资产按照业务范围共享，会话历史、临时工作及操作授权保持各自的作用域。跨会话查阅历史原件时，必须保留真实来源并重新核实使用资格。不同作品之间默认严格隔离。

主创兼顾执笔和全书统筹，职责见 [VS-00D 定稿](VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)。作者认可按创作意图和操作后果拆分，包括 17 独立起稿与 18 沿既有文本继续工作。2026-12-27 作者同意方案 B，03 拆为全书、卷、章三级独立提案，保留其余工具编号。第一组的六项工具已按 §16 定稿。第二组的四项工具按 §17 定稿。模型的分页续读统一传 cursor，Application 适配现有分页。第三组 09A–09F、10A 和 10B 分别按 §18.10、§18.11 定稿。10C 的建立、纠正、演变三项指令按 §18.12 定稿，纠正可精确到一次独立转折。13、14A–14C 按 §18.13 整体定稿。第三组其余十项的职责按 §18.14 方案 B 确认。其中 09G、11A、11B 按 §18.15 整体定稿，09H、11C、11D 按 §18.16 整体定稿。09I、09J、12A、12B 的指令、参数与条件分支、结果解释和 17 条条件性提示按[§18.17](#plot-and-foreshadowing-instructions)整体定稿。另确认第三组[整理一条时间关系](#time-relation-instructions)与[三项时间关系纠正工具](#time-correction-instructions)全部定稿。第四组 [15](#time-tool-boundary) 与 [16](#source-tool-boundary) 已定稿。[第五组七项职责](#prose-tool-scope)及 [17 独立起稿](#write-new-prose)已确认，[04、05 题名要求](../notes/2026-12-28-prose-and-structure-tools.md#title-timing)按方案 C 确认。[18A](#append-prose)整体定稿。[18B](#revise-prose)整体定稿。[18C](#rewrite-prose)整体定稿。[18D](#format-prose)整体定稿。[19 独立目录提案](#propose-structure)整体定稿。[第六组十项分工](#author-collaboration-scope)按方案 C 确认，[20 查阅作者取舍](#read-author-decisions)整体定稿。[21A 新增作者取舍](#record-author-decisions)整体定稿。[21B 修订作者取舍](#revise-author-decisions)整体定稿。[21C 撤回作者取舍](#withdraw-author-decisions)整体定稿。[22A 记录暂缓事项](#defer-author-choice)整体定稿。[22B 指令](#withdraw-deferred-choice)、[22C 指令](#revise-deferred-timing)整体定稿。[23A 指令](#ask-creative-question)整体定稿。[23B 请求正式确认](#request-delivery-confirmation)按方案 C 整体定稿。[24 处理已有未决问题](#resolve-author-question)按方案 C 整体定稿。[第七组职责划分](#delivery-tool-scope)按方案 C 确认五项分工。[25A 查找交付稿](#search-deliveries)整体定稿。[25B 查阅指定稿件](#read-delivery)整体定稿。[26 原样登记作者内容](#propose-verbatim-content)按方案 C 整体定稿。[27A 正式采用指定稿](#accept-delivery)按方案 C 整体定稿，[27B 舍弃指定未采用稿](#discard-delivery)按方案 C 整体定稿。第五组[主创自检结果提交](#chapter-self-check)已确认独立成项，[具体指令](../notes/2026-12-29-pre-delivery-self-review.md#review-instructions)整体定稿。设计定稿未替换 §14 的实际工具、作者授权或验收契约。现状依据见 [22 项工具实发原文](../notes/2026-12-26-tool-instructions.md#工具索引)。

### 15.1 Application 统一对外提供业务工具

主创表达要查什么、要创作或改变什么、依据哪一版、要保留什么、交给谁看。模型仍须决定文学取舍、给出作品内容、指出真实使用的材料，并识别作者有没有作决定。能从已提交输入、当前作用范围和已读原件唯一确定的作品身份、版本、位置、对应关系和执行步骤，由 Application 解析并核实。存在多个可能对象时先提供查证入口，不能默认用最新稿。无法确定且会改变作品方向或作者授权时才请作者决定。

| 责任 | 当前代码与提案边界 |
|---|---|
| 业务能力、声明与执行 | `NovelApplication` 统一负责。主创经 [AuthoringAgent](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L971-L990) 取得 [AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L47-L257) 的声明，[SessionHistory](../../../apps/novel_application/lib/novel_application/session_history.ex#L143-L215) 按当次材料和资格收窄操作，回程按[实际请求与会话状态](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1245-L1305)核验、分发和回报。后台 [ReviewAnalysis](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L44-L73) 在同一应用层单独限制为本页提交。两者不互授权限。 |
| 领域与持久化 | Domain 定义领域行为和不变量，Persistence 负责存取及事务。已有 [WorkDecision](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L15-L34) 和 [CharacterPassage](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L4-L6) 还提供两处工具名，实际开放仍由 Application 决定。未来调整名称时由应用层持有对模型的命名，先核实名称的存储和读取用途。作者界面与模型应复用相同的业务规则，各自保留真实输入来源。 |
| 请求与传输 | Common 保留 [RequestIR](../../../apps/novel_common/lib/novel_common/request_ir.ex) 契约、通用参数形状检查和协议投影，Agent 负责选择模型、传输和返回调用。它们不选择业务目标、授予写权或新增工具。Web 和前端不另发业务工具。 |

沿现有职责收敛，不新增注册中心、第二套 Agent 循环或七个服务。七组按作者目的分类，不规定调用顺序。原审阅稿的主创目录共 **29 项**（含 1 项待验证的来源追查），后台独有 **1 项**。人物部分的数量见[§18.9.2](#character-tool-boundaries)，其余知识工具拆分的测算见[§18.14](#other-knowledge-tool-boundaries)。目录总数不等于单次请求开放数。当前可以合法取得的能力须有发现路径，例如缺底稿时能找到查稿入口。工具暂时不可用时，应用说明还缺哪份实际依据。不能用隐藏入口迫使主创猜流程。

### 15.2 七组工具清单

**当前定稿以 §16–23 为准。** [第一组](#planning-tool-instructions)6 项，[第二组](#reading-tool-instructions)4 项，[第三组](#knowledge-tool-instructions)32 项（含[三项正式条目修订](#formal-entry-revision-scope)），[第四组](#source-tool-boundary)的 15、16 保留业务职责，均不增列必备前台入口，[第五组](#prose-tool-scope)7 项（含[主创自检结果提交](#chapter-self-check)），[第六组](#author-collaboration-scope)10 项，[第七组](#delivery-tool-scope)5 项。主创合计 64 项职责。64 项工具级指令已定稿，含[主创自检结果提交](../notes/2026-12-29-pre-delivery-self-review.md#review-instructions)。后台 `submit_review` 单列。以下通用编号与合并入口保留为原案对照，不与已拆分的同效工具并列提供。实发范围以真实请求为准。见[逐项实施去向](../../../tasks/2026-10-27-design-to-execution-reconciliation.md#seven-tool-delivery)及[跨组场景复核](../notes/2026-12-27-authoring-value-review.md#seven-group-review)。

#### 第一组　作品理解与规划

本组共六项。原 03 以 03A、03B、03C 分别承接全书、卷与章。已定稿的说明、参数、结果解释和调用示例见[§16](#planning-tool-instructions)。

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| 01 `read_work_plan` | 查本书方向、概况和指定卷章的正式规划 | 给出已确认的目标、主线、节点、揭示顺序和来源，区分缺席与未读。计划不能证明正文已经发生。主动提供的方向与规则沿 [VS-00C §5.2](VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)，不要求每轮重复查。 |
| 02 `propose_work_profile` | 为作者拟订或修改作品定位、读者、主题、基调、简介和目标 | 只交付拟变更的概况字段。留给作者决定的内容保持未定，不以制作概况为开写前提。 |
| 03A `propose_book_outline` | 交付全书的主线、冲突、结局意向和揭示顺序 | 只改变全书大纲提案，不改作品简介或下级规划。 |
| 03B `propose_volume_outline` | 交付一卷的整体设计或卷内分章安排 | 只对一卷交稿，卷蓝图和分章稿按真实目标分别提供字段，不移动正式章节。 |
| 03C `propose_chapter_outline` | 交付一章的章纲及场景安排 | 作者可读的章级规划，不交正文，不以内部工作设计充当交付。 |
| 04 `prepare_chapter_work` | 需要推敲时组织当前章的目的、场景和情绪转变 | 返回可供同一目标引用的工作设计。随稿保留、可回读，不自动交稿、改正式大纲或成为正文事实。可直接动笔。 |

#### 第二组　阅读与查证

[§17 阅读与查证定稿](#reading-tool-instructions)保留结构浏览、显式选位、正文检索、正式读章与同会话回查的区别。所有分页工具沿用[统一续读约定](#model-tool-cursor)。

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| 05 `read_structure` | 查目录、进度、统计、空位、相邻章或明确核对拟写落点 | 返回位置关系、正文有无、覆盖范围和可核定目标。浏览和取材不切换写作目标。显式选位或切换须有当前委托依据，普通新章可随稿定位。 |
| 06 `search_prose` | 在正式正文中找人、物件、话语或其他文字线索 | 保留命中章和片段，支持限定卷章范围、同版续查和已查范围。明确还有哪些未覆盖。检索不授予整章修改资格，不保证找齐同义表达。 |
| 07 `read_chapter` | 读指定正式章、片段或改稿底本，必要时回看关联设计 | 给出真实原文、页范围、版本和出处。作者归属纠正、历史章设计与正文分开。部分阅读只能支持相应范围，查未入书稿件用 25。 |
| 08 `session_message_read` | 查当前会话的作者原话、讨论或操作记录 | 先定位再按需回读，区分原文、整理目录和历史状态。不能据此跨作品读取或恢复旧授权。本书跨会话的原稿与决定分别走 25 和 20。 |

#### 第三组　作品知识管理

下表保留原审阅稿的编号与数量以便对照。09 的人物部分、10、13、14 以[十五项人物工具](#character-tool-boundaries)及 §18.10–18.13 定稿为准。09 的非人物部分、11、12 按[§18.14 方案 B](#other-knowledge-tool-boundaries)分为四项查阅与六项提案。原入口不与拆分后的工具并列提供。[整理一条时间关系](#time-relation-instructions)和[三项时间关系纠正工具](#time-correction-instructions)已另行定稿，暂不分配编号。

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| 09 `read_story_knowledge` | 查人物身份、小传、经历、规则、伏笔与剧情记录 | 区分正式资料、带出处的整理和作者纠正，返回来源、适用范围及可回查原文。允许按目标章查已知依据。查不到时点或归属就保留未知。作者独立取舍另查 20。 |
| 10 `propose_character` | 新拟人物、给已有身份补传、改指定人物资料 | 按实际人物和版本交稿，保留未改字段。不能靠同名合并人物，不能把一次行为升级为永久设定。 |
| 11 `propose_rule` | 提出世界规则、风格要求或创作约束 | 明示类别、适用范围和增加或替换的意图。替换只开放已支持的合法对象，沿用原范围及版本。局部例外不覆盖全书规则。 |
| 12 `propose_plot_note` | 作者需要独立记录时，拟一条剧情事实或伏笔 | 分清正文证据和未来安排，交付给作者判断。规划节点按层级归 03A、03B、03C，已发生的剧情仍以原文为据。无需把写过的事都再登记一次，不能自动判定伏笔已兑现。 |
| 13 `record_character_passage` | 从已读正式原文标出值得回查的人物言行 | 按真实段落保存可追溯整理，不新增正式身份或小传。与后台复用选段规则，主创按需使用。 |
| 14 `correct_character_passage` | 修正已有的一处经历归属 | 返回被撤下、替换或恢复的归属与出处。作者明确纠正和模型据原文自纠的权限不同。保护作者纠正，不能顺带改正文或建立全书别名。 |

#### 第四组　故事分析与创作统筹（[15](#time-tool-boundary)、[16](#source-tool-boundary) 均按方案 C 定稿）

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| 15 时间管理与推算（现行 `analyze_story_time`） | 按当前创作位置取得可靠的时间依据 | 按[方案 C 定稿](#time-tool-boundary)，应用负责日常管理、内部推算和供给。未来主创目录不要求保留现有复杂接口，独立比较和假设推演仅作条件候选。旧入口仍待验证后迁移 |
| 16 来源追查（原拟 `trace_story_sources`） | 从指定稿件查依据，或从指定旧版查直接引用 | [方案 C 定稿](#source-tool-boundary)。暂不新增独立工具。来历随 25 和资料读口查，应用保障来源与有效性。单向旧版反查仅保留为有条件候选，主创判断实际影响 |

当前阶段审读由主创组合能力完成。对照 01 的计划、05 的进度、06–07 的原文、09 的人物和线索、20 的作者取舍，按需核时间和直接依据。15 的日常职责归应用，独立比较尚未立项。16 不作为独立必备入口。主创据此判断人物弧光、人物所知与读者所知、伏笔时机、故事偏离是否值得保留。作者另已明确[后续自动化及每章强制检查需求](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)。逐章全要素检查已归[主创交稿前自检](../../../tasks/slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)。本次未启用自动检查或文学评分门槛。

#### 第五组　创作与修订（下表保留原三项作对照，以[§20 六项职责定稿](#prose-tool-scope)为准）

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| 17 `write_new_prose` | 独立起稿，写新章或给空章首次写正文 | 新章用明确章序或相邻位置，空章核原对象。应用安排必要结构，返回实际章位与试稿或交稿。不能追加旧章、覆盖旧稿或用新稿冒充修订。 |
| 18 `revise_prose` | 沿指定正式正文、交付稿或内部稿继续写、局部修改、重写、只排版或改合资格的拟建章名 | 在已有正式章末追加要核原章末页，局部改只读准涉及范围，整稿替换要读全同版。保留手改、未改文字、场次序及修订关系。失败不能换成新建。返回可回读的改稿和来源。多场、排版等继续遵守原限制。 |
| 19 `propose_structure` | 作者明确要求调整目录时，表达预留、调序、移动、改名等意图 | 返回变动预览和受影响对象。应用负责真实位置与挂接。移除空位不删除正文，目录移动不等于已经支持正文拆并。普通写章无需先调用。 |

17 和 18 共用交付机制。允许试写的分支可只在内部准备，随后可按原目标直接交付同一内部稿或沿稿修改。主创说明期望的结果，应用定位来源、核准版本并给回执。原件交付后不再加一次通用“发布稿件”的调用。稿件是否附确认问题与是否正式入书分别核实。 **2026-12-27 作者确认**，在同一份合资格的稿件上落实作者同时要求的章名及正文修改，沿指定底稿或手改版接续，保住仍有效的改动和未涉及内容。如实说明交了哪一稿、改了什么及未完成项。另试一版和只读对照仍可独立进行。按[六项分工](#prose-tool-scope)逐项审定具体指令，见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revision-delivery)。

#### 第六组　作者协作（下表为五类意图原案，十项职责以[§21 定稿](#author-collaboration-scope)为准）

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| 20 `read_author_decisions` | 查作者已经说定、改变、撤回或留待日后决定的事项 | 默认给当前有效和明确暂缓的事项，按需查原话、作用范围与变更来源。已撤回仅供回查，问题题面不能充当作者答复。 |
| 21 `update_author_decisions` | 落实作者明确要求后续继续遵守的取舍，或调整、撤销具体决定 | 返回每项的目标、范围、是否生效和未解决原因。本稿反馈随稿改，不默认登记。支持同一明确授权对应多个独立目标的设计意图，逐项目标核实，保留未涉及的决定。不能直接改正式正文。 |
| 22 `manage_deferred_choice` | 作者明确要求以后再决定，或明确撤回此前暂缓事项 | 留存原问题、范围和相关原件，或结束该暂缓。跳过、未答和旧稿未处置不自动转成暂缓。重提沿 23。得到实际决定后由 21 或 27 处理相应效果并关联原暂缓项，成功后不重复登记。 |
| 23 `ask_author` | 提出新问题或重提影响当前委托的分歧 | 主创给出要决定什么、各选择的影响、题目依赖和答后尚欠的工作。应用负责登记、排序、等待与恢复。普通讨论和正式确认分别供给，附件本身不带写权。 |
| 24 `resolve_author_question` | 作者另发消息时，判断已有问题是已答、转讨论、失去前提，还是作者已委托主创作出创作选择 | 只在有相应未决问题与真实输入时提供合法处理方式。返回已处理和剩余问题。无关补充保留原题。结束问题不产生新问题，不能借此采用或舍弃稿件。 |

#### 第七组　交付与正式作品维护（原三项对照，五项分工见 §22）

| 编号与拟用名 | 主创表达的意图 | 应用返回及边界 |
|---|---|---|
| [25](#delivery-tool-scope) `read_delivery` | 查本书交付原件、版本关系、手改、合资格的内部稿和处置结果 | 搜索只定位，读原件时返回实际版本、修订来源和已知状态，依[第四组定稿](#source-tool-boundary)按需回查该稿历史取材和缺口。比较指定稿可分别读回，已有工作台差异展示继续使用。正式正文现值另读 07，查稿不扩大写权。 |
| [26](#delivery-tool-scope) `propose_verbatim_content` | 作者明确要求将指定原话原样登记为正文、人物、设定或概况 | 应用核实登记要求和真实原文，负责精确取字与必要位置映射。内容存在歧义时须指清所选文字。产生可核实原件，正式处置仍核授权。普通创作与提炼不强制逐字登记。 |
| [27](#delivery-tool-scope) `apply_delivery_decision` | 执行作者对具体交付稿明确作出的采用或舍弃决定 | 逐件核对作者原话或题内合法效果、原件、版本及相关依赖，返回每项实际处置。作者在界面已完成的动作直接读回，不重复执行。模型提案、普通答复和历史授权不能替代本次授权。 |

**后台独有**　`submit_review` 只提交指定对象、指定页的可追溯整理结果。由 Application 校验出处和版本，逐页处理。与 13 复用人物言行的证据规则。不接入主创目录，不接管会话、不改变正式设定、不覆盖作者纠正。

<a id="authoring-tool-mapping"></a>

### 15.3 现有 22 项逐项去向

编号对应 §15.2 原审阅稿。09、10、13、14 的人物部分以[§18.9](#character-tool-boundaries)的后续调整为准。非人物部分的查阅与提案另见[§18.14](#other-knowledge-tool-boundaries)。保留表示保留独立的业务入口，仍需按上述原则复核其参数、说明和实际反馈。

| 现有工具 | 拟去向 | 决定边界的原因 |
|---|---|---|
| `read_archive` | 拆为 01、05、09、20 | 11 类资料逐项归位。01 接 profile、outline，05 接 structure、chapters、stats，09 接 characters、character_passages、rules、foreshadowing，20 接 decisions、later。浏览资料不改变写作意图。 |
| `read_chapter` | 保留 07 | 正式原文可作正文依据，章设计和作者归属纠正单独标明。 |
| `search_prose` | 增强 06 | 片段只能定位。补上范围、续查与覆盖，保留 07 的原文和修订资格边界。 |
| `session_message_read` | 保留 08 | 历史说法、当前有效决定和正式文字分别查证。 |
| `read_delivery` | 按[第七组定稿](#delivery-tool-scope)拆为 25A、25B | 查找只定位。按原件回读原稿、手改和真实处置统一回查，旧稿未处置不能推定还有待答题。 |
| `analyze_story_time` | 15 按[方案 C](#time-tool-boundary)迁移 | 保留有据推算。先沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#time-tool-migration)核日常取用和复杂比较的替代路径，未迁移前保留现行生产入口 |
| `prepare_chapter_work` | 保留 04 | 可选的内部章设计，不能变成强制规划或正式剧情。 |
| `propose_prose` | 按[第五组定稿](#prose-tool-scope)拆为 17、18A–18D | 独立起稿、末尾续写、局部修订、整体重写和只调分段按结果区分。复用内部试稿按原业务目标处理，交付方式与写作动作分开。 |
| `propose_outline` | 拆为 03A、03B、03C | 分别交付全书大纲、卷纲、章纲（含场景）。结构变更归 19，显式不可分的联合委托保留整体效果和原子性。 |
| `propose_work_profile` | 保留 02 | 作品定位、读者与创作目标可以独立于情节规划调整。 |
| `propose_character` | 原 10 现分 10A、10B | 区分另创新人与已有身份的补传、修订。10C-1 至 10C-3 须另有真实关系和独立交付能力。 |
| `propose_world_setting` | 拆为 11、12 | 11 接 world_rule、style_rule、constraint，12 接 plot_fact、foreshadowing。长期规则、已经写出的事、将来可能回应的线索不能互相替代。 |
| `identify_author_decisions` | 拆为 21A–21C、22A–22B，另补 22C | 分开新增、修订、撤回有效取舍与记录、撤下暂缓事项。只调整何时再谈归 22C，原问题仍未解决。只改眼前这稿通常不登记。 |
| `record_character_passage` | 保留 13 | 按原文整理，不与作者纠正共用写入权限。 |
| `correct_character_passage` | 拆为 [14A](#retract-ai-attribution)、[14B](#apply-author-attribution) | 原合并入口退役；自纠与作者纠正分别核正文和原话，另以 [14C](#correct-character-passage-summary) 独立更正概括。 |
| `register_author_content` | 按[第七组定稿](#delivery-tool-scope)保留 26 | 明确产生原文提案。模型选择要保留的内容，应用负责真实复制和来源核对。 |
| `ask_author` | 分为 23A、23B | 普通创作选择与已有稿正式确认分开提供，复用统一作者问答。 |
| `wait_for_author` | 等待交给应用 | 普通单题随问等答，多题核齐真实登记回执后沿 23A 接续。23B 沿已核原件顺序办理。原有义务完整承接后才收回独立等待入口。 |
| `resolve_author_question` | 条件保留 24 | 处理已有问题与发起新问题方向不同。应用能根据明确界面操作确定的变化直接处理。 |
| `apply_author_answer` | 按[第七组定稿](#delivery-tool-scope)拆为 27A、27B | 只针对实际交付原件的合法处置，避免把普通答复当成写入许可。 |
| `propose_structure` | 条件保留 19 | 仅服务明确的独立目录调整，写新章时不要求手工建位。 |
| `submit_review` | 后台保留 | 只在后台整理请求中出现，不给主创执行后台作业的权限。 |

按 §15.2 原稿计算，现有 21 项主创入口中，五项拆分共增加 8 项，等待并入问答减少 1 项，得到 28 项。另提 16 号来源追查，共 29 项。若现有读口能直接给出相同结果，16 并回相关读口。后台始终只有 1 项。数量不作为验收目标。第三组调整后的目录测算见[§18.14](#other-knowledge-tool-boundaries)。 上述 29 项和 §18.14 的 48 项均为原案测算。按[15 的入口裁决](#time-tool-boundary)，现有复杂接口不计为未来必备项，独立比较和 16 不据测算直接立项。

<a id="tool-error-prevention"></a>

### 15.4 降低误用概率的设计与验证

**同一个意图，模型应该能一眼识别下一步。** 以“把刚才那稿的三个笔误改过来，其他别动”为例，模型要指出该改哪三处及替换文字。作者已引用唯一原稿时，应用沿引用定位并提供当次可用的读稿方式。读准后，修订只需选择本次可见的相应文本和改法。若修改时版本已变，返回未修改、实际变化和重读入口。技术重试不能把修订变为独立新稿。作者只要求看稿时交出修订稿即可，不附确认问题。

**按真实状态收窄，不按猜测意图屏蔽。** 目录中要能看出能力的适用对象，调用参数只列本次合法的分支。例如没有待答题时不提供 24，没有确认依据时不提供对该稿的正式处置。正式原文、手改原件和工作设计在返回时明确区分。读取一章作为参考，不能让它自动成为修订目标。作者若确有多个独立要求，保留全部合法路径。禁止把“继续”“改”“采用”等关键词做成意图开关。

| 易出错之处 | 设计要求 | 以作者看到的结果核实 |
|---|---|---|
| 工具选错 | 一项操作只有一个首选入口。说明先写做成什么、与相邻工具如何区分。只保留当前有意义的选择，缺依据时给出获取路径。 | “再写一章”不能追加到上一章。“把刚才那稿改好”即使缺版本也不能引导另建一稿。 |
| 参数填错 | 只让模型提供应用无法推断的写法、位置意图、所指材料和变更范围。应用绑定已核实的版本及原话，存在歧义时提供可辨认的真实选项。互斥动作分别列出适用字段，不让模型重抄哈希、内部地址、整段授权原话或计算字节偏移。 | 局部改字无须重传全章，已确认原文由应用复制。能减少手填字段仍须核验作者来源、目标、材料资格和版本。 |
| 误扩大授权 | 明确区分仅本稿、本章持续有效、全书持续有效和暂缓。没有可核实的长期决定就不产生长期记录。新章还没有正式身份时，不能因无法绑定章节而退到全书。 | “这一稿别写布包”只改稿。“以后全书都没有布包”才可能产生全书取舍。不能靠关键词自动选择。 |
| 执行难以理解 | 操作意图和结果的含义保持稳定，可选目标随真实状态变化。能一次说明的委托由应用完成确定性的分步工作。区分同一句话明确涉及多项与多次提交同一目标。 | 一句话撤回多个独立决定时，保留同一真实来源，逐项验证各目标和版本。不能伪造多段原话、放宽同一目标冲突保护或强迫作者重复发话。 |
| 误读结果 | 先返回实际效果和剩余未办项，再给所指对象、版本、依据与下一步。分清已办、未办、部分完成、结果未知和重复请求。 | 外层成功但六项未解决时，主创不能报告全部办妥。未知时先查原回执，不能自动重复写入。 |
| 失败后猜错下一步 | 反馈说清本次未做什么、缺什么、能否补读或就原调用补正。已经安全保留的正文不重写。无合法操作时如实停止相关部分。 | 无需作者代填内部字段。应用不得自动把修订换成新建、把讨论改成正式确认，或把失败后的新稿当作原稿延续。 |

**问答合并的限制（2026-12-28 分工已定）。** 普通单题可随问等答。多题先逐题返回登记结果，主创见到实际回执并核齐后，在后续请求里沿 23A 选择等待范围和顺序。登记不齐先补缺项。24 只处理已有待答问题。23B 确认已有交付时只展示合法效果，逐项执行，未答部分不生效。见[第六组分工](#author-collaboration-scope)。现行 §14 的多题调用协议在迁移前保持有效。

**观察依据。** [实发分析](../notes/2026-12-26-tool-instructions.md#四处值得一起核对的地方)中，第38章有失去本轮修订依据后改走新建的例子。第39章同一段原话被多次用于撤回不同决定，同批出现冲突，后由作者在[真实界面逐项撤回](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#2250-第39章第八日正式完成容量取舍撤回确认与归档的长尾样本)。同一主样本 104 次正文检索中，24 次回流提示仍有更多命中，其中 5 次已取满 10 章且没有续页位置。现有[按章排名的检索](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1147-L1197)适合定位，限制不等于已经丢稿或漏查造成了某次文学错误。

**验证方向。** 选相同作者意图和等价材料，对照实际请求中可用工具、模型首次选择、后续纠错、回执与正式回读。分开看选错入口、参数拒绝、改错稿、误记作用范围、误报成功和需作者额外介入。记录分母和未覆盖场景，不用减少工具数、减少请求数或把错误拦下当作成功。仍须同时核对文学效果、版本保全、跨会话、权限与恢复。第40章[首次请求未进入模型](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#2251-第40章首次新型自动上下文整理阻断非容量普通分支)属于应用上下文整理，不能归因于模型选错工具。

### 15.5 完整能力如何组合

- **整书谋划与续写。** 主创可直接讨论或开写。已有方向、有效全书规则和正式大纲由应用按 [VS-00C §5.2](VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)主动提供必要内容，原件与细节由 01、09、20 补读。暂时没有大纲时，主创不必为了取得工具而先建大纲。
- **校稿与回改。** 作者要比较两稿，25 查两份原件，工作台可按现有机制展示差异，主创判断文学得失。作者要改旧章，07 读准当时原文，09、20 查适用事实与约束，18 改指定版。正式换版时原业务立即停用失据材料，各类派生资料按职责重核。2026-12-27 作者确认[按需追查影响](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#impact-executor-audit)，不单设通用自动追查执行器。主创从可证的直接关联出发，结合 06、07 重读其他可能受影响的文字，核对独立依据和未查范围。引用本身不能判定冲突，是否改后文另由作者决定。按[16 定稿](#source-tool-boundary)，独立反查仅作有条件候选。对应 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)与 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据)。
- **阶段审读。** 人物成长、关系演变、情节承诺与伏笔由主创在实际读到的范围内对照，区分事实、人物所知、读者所见和可能的解释。使用 [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)的作者选择边界。线索提案不替代作者决定，未找到记录不代表没有发生。时间关系的局部计算不能代替完整时点还原。
- **参考资料。** [本书参考资料](../../../tasks/slices/B98-work-reference-library.md)和[作者个人素材](../../../tasks/slices/B97-author-creative-assets.md)各有原任务。拟先保证能够按本书授权查来源、引用范围和版本。现阶段未把未接通的资料库或外部搜索列入可用工具。人物关系展示、长程自动委托和批量初稿也不因本次设计取得运行授权。

<a id="planning-tool-instructions"></a>

## 16. 第一组 · 作品理解与规划的工具级指令（2026-12-27 定稿）

**范围。** 作者已确认将全书大纲、卷纲、章纲拆为三个独立工具。作者确认 01、02、03A、03B、03C、04 的工具级指令、参数及结果解释按本版定稿，尚未实施。当前生产 01 的能力分布在 `read_archive` 的 `profile` 与 `outline`，03A–03C 仍由 `propose_outline` 承担。02 和 04 已有同名工具，但参数与本稿有差异。实发基线见[工具逐条分析](../notes/2026-12-26-tool-instructions.md#工具索引)。

**如何阅读。** 各工具前三段引文和「结果解释」引文按顺序组成拟发的 `description`，末尾接 §16.6 的适用段落。参数表最后一列是拟发的字段说明。03A、03B、03C 还共用 §16.3 的范围提示和交付结果指令。模型只收到本次合法的字段、选项和真实引用。字段总表是供审阅的合集。调用示例、对照表、实施说明不发送。示例均为虚构，引用只在该例成立。沿现有 Application 和 RequestIR 投影，不把本文另作一套运行时配置。

| 作者想做的事 | 首选能力 | 调用成功时唯一的主要结果 |
|---|---|---|
| 看看这本书原来怎么定的 | 01 `read_work_plan` | 取得已有资料或明确的查阅范围 |
| 给我一版新的作品定位或简介 | 02 `propose_work_profile` | 一份可读的作品概况提案 |
| 给我看整本书的主线和结局方向 | 03A `propose_book_outline` | 一份全书大纲稿 |
| 第二卷怎样推进，分成哪几章 | 03B `propose_volume_outline` | 一份卷级规划稿 |
| 把第六章怎样展开写给我看 | 03C `propose_chapter_outline` | 一份含可选场景安排的章纲稿 |
| 主创为写这一章先推敲一下 | 04 `prepare_chapter_work` | 仅供同一章后续写作使用的工作设计 |

只讨论、给意见或回答原因，且现有依据已经充分时，可直接对话。没有大纲也可直接开写。六个工具没有规定的调用顺序。

### 16.1 查阅作品方向与规划 · `read_work_plan`

**能力用途**

> 查阅本书当前已保存的作品概况和正式叙事规划。用它核实这本书要写什么、已有大纲怎样安排，以及某卷、某章或某场原来准备怎样写。

**使用条件**

> 当前材料缺少所需的正式规划，或你需要核实它是否仍然有效时使用。已有完整且有效的内容就直接用。查已经发生的剧情要读正式正文，查作者尚未定稿的方案要读交付原件。

**操作方法**

> 每次查一个对象。知道要查什么就直接读取。找不到具体规划时先查规划索引，再按返回的对象读取。内容不完整时沿续读标记接着读。目录位置、计划和正式正文分别理解。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target` | 字符串。首次读取必填，与 `cursor` 二选一 | `profile` 查作品定位和简介，`book` 查正式全书大纲，`index` 查有哪些规划。查具体卷、章、场景或节点时，选本次提供的规划引用。 |
| `cursor` | 字符串。仅在存在后续页时提供 | 续读只传上页返回的 `next_cursor`。它已经指明对象、版本和接续位置。 |

**结果解释**

> `complete` 表示本次目标已读全。读全索引只说明看到了全部入口。`partial` 表示只读了一部分，按 `next_cursor` 续读。`absent` 表示已核实该目标尚无正式内容。读不到或版本已变时按回执重新定位，不能当成没有。规划里写过的情节仍须核对正文是否已经发生。

成功结果给出所查对象、内容或索引、来源版本及覆盖范围。索引按条目标明已有或尚无设计。续页仅在同一目标同一版本合并，版本变化时从该目标重读。模型可见回执举例为“第一卷的规划索引已读完。第六章有章纲，尚未读取章纲内容。”

调用示例。作者问“原先打算什么时候揭开身世”，先看全书大纲中已有的揭示安排。

```json
{"target":"book"}
```

### 16.2 提交作品概况稿 · `propose_work_profile`

**能力用途**

> 给作者一份作品概况的新稿或修改稿。用它表达这本书写什么、为谁写、独特之处在哪里，以及希望呈现怎样的阅读感受。

**使用条件**

> 作者要看一版定位、简介或其他概况内容时使用。只想讨论就直接讨论。要安排具体剧情和揭示顺序时交大纲稿。作者要求逐字保存提供的文字时走原文保真入口。

**操作方法**

> 只提交这次要新增或修改的内容。修订已有稿件时先读准作者所指版本，保留手改和未涉及的内容。没定的项目留空不传，不为填齐字段编造卷数、篇幅、读者或结局。作者只要简介时，只写读者应该看到的简介。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `base` | 字符串。仅在多份合法底稿需要区分时提供并必填 | 选择作者所指的已读概况稿。不能凭新旧顺序猜测。 |
| `changes` | 必填对象，至少一项 | 只填本次提议变动的项目。省略的项目保留原样。不要传空串、空值或“待定”占位。 |
| `changes.title` | 文本 | 作品名称。 |
| `changes.genre` | 文本 | 作品题材或类型。 |
| `changes.core_selling_point` | 文本 | 这本书最吸引读者、区别于同类作品的地方。 |
| `changes.premise` | 文本 | 故事赖以成立的初始处境或设想。 |
| `changes.theme` | 文本 | 作品希望探讨的核心问题。 |
| `changes.main_goal` | 文本 | 全书希望把人物或故事带向怎样的变化。 |
| `changes.target_reader` | 文本 | 作品主要写给哪些读者。 |
| `changes.tone_preference` | 文本 | 希望读者感受到的整体气质与情绪。 |
| `changes.style_summary` | 文本 | 叙述声音、语言和节奏的总体特点。具体写作规则另行处理。 |
| `changes.reader_blurb` | 文本 | 面向读者的作品简介，按作者要求把握透露程度。 |
| `changes.tags` | 文本 | 便于介绍和归类的标签文字。 |
| `changes.serial_form` | 文本 | 连载或发布形式，不能用平台名称代替。 |
| `changes.planned_volumes` | 正整数 | 有明确依据的预计卷数。 |
| `changes.target_length` | 正整数 | 以字为单位的全书目标篇幅，不作为单章要求。 |

**结果解释**

> `delivered` 表示概况稿已交给作者，核对稿件引用和实际变动项目。`reused` 表示已有同一份交付。`no_change` 表示没有形成新变更。以上都不能证明正式概况已经更新。作者只要看稿时，到这里即可。

结果保留原件及本次实际拟变更的字段。回执举例为“新版简介已交付。只提议修改读者简介，正式简介仍保持原样。”

调用示例。作者只要求把简介改得更有悬念。

```json
{"changes":{"reader_blurb":"沈砚回乡奔丧，在父亲床下找到了自己寄回家的钱。十八年，分文未动。"}}
```

<a id="outline-tools"></a>

### 16.3 全书大纲、卷纲与章纲（方案 B）

**已确认**　2026-12-27 作者选择方案 B。全书大纲、卷纲、章纲用三个独立工具，各自只交付一个层级的规划稿。

**设计定稿。** 一次调用只针对一个目标，修订时只沿一份明确底稿。写全书大纲不会自动改卷纲、章纲或目录。以下接口及措辞按 §16 的约定组装。使用同一套 Application 作品范围、底稿版本和交付机制，不新增三个规划库。作用域与跨会话处理见[§16.8](#outline-scope)。

**三项工具的共同输入规则。** 常规规划稿只接收本工具定义的 `changes` 及有条件的 `target`。已经唯一核定目标时 Application 直接绑定并在工具说明中标出实际对象，不给模型再选一次。还需指明目标时，才给出必填的 `target` 及本次合法选项。尚无可选对象时先提供查阅或定位方式。无目标不能默认为新建。选项同时给出作者能辨认的书内位置、对象类别、是否正式、版本或来源差异。样例中的短引用只用于演示，不能跨请求照抄。 2026-12-30 确认[03C 联合目标方案 C](../notes/2026-12-29-authoring-interaction-review.md#outline-directory-options)。仅联合目标按实际拟建需要提供条件性的 `chapter_title`，不把目录操作放进 `changes`。

**三个工具都附上这段范围提示。**

> 只处理当前作品。需要选择目标时，只用本次提供的引用。修订前读全要改的那份规划的同一版本，保留作者手改和未涉及的内容。仅有同名稿、相似标题或上一次的编号时，先查原件。仍不能确定作者指哪一份时再问。未改字段省略，只有作者明确要求且本次允许时才用 `null` 清除可选内容。

<a id="book-outline-instructions"></a>

#### 03A　全书大纲 · `propose_book_outline`

**能力用途**

> 为作者拟订或修订整本小说的叙事大纲。写清故事从哪里开始，什么矛盾推动人物作出选择，这些选择如何改变局面，故事可能走向哪里。

**使用条件**

> 作者要看全书简纲、详纲、主线、关键转折、全书揭示顺序或结局安排时使用。只谈想法就直接讨论。面向读者的简介交概况稿。只改一卷或一章时，交对应层级的规划稿。

**操作方法**

> 先把握作者已定的方向、不能改变的条件和有意留白。简纲可以只写一段主线。详纲按需补充冲突、关键事件和信息揭示。区分事件发生的先后与读者知道真相的先后。作者没定结局且没有委托代拟时，保留开放处。改稿只交变化的部分。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target` | 有条件的字符串 | 选择本书的正式全书大纲或作者指定的已读全书大纲稿。首次拟纲使用应用已核定的本书目标。 |
| `changes` | 必填对象，至少一项 | 只提交全书层面的安排，不夹带作品简介、分章表、目录操作或正文。 |
| `changes.story_arc` | 文本 | 从起点到预期落点的主线走向，串起主要选择和后果。 |
| `changes.core_conflict` | 文本 | 谁想得到什么，什么持续阻碍他们，为什么无法轻易绕过。 |
| `changes.ending` | 文本 | 结局意向及人物为此付出的代价。没有需要提交的结局时省略。 |
| `changes.plot_points` | 非空节点变更数组 | 依故事进程安排改变局势的关键事件。每个节点的 `content` 写事件和后果。 |
| `changes.revelation_order` | 非空节点变更数组 | 按揭示顺序说明何时让谁知道什么、读者能看出多少。每项用 `content` 表达。 |

**结果解释**

> 交付后核对全书大纲稿和实际变更项。提出新的结局不会自动改动原有卷章安排。若发现下级规划需要衔接，指出具体影响，按作者委托处理。不能把规划中的事件当成已写正文。

示例。作者要一份简纲，结局暂不决定，应用已绑定本书唯一目标。

```json
{"changes":{"story_arc":"沈砚回乡奔丧，发现父亲十八年来没有花过他寄回的一分钱。他沿汇款凭据追到渡口旧案，每查清一笔账，就更难把父亲当成一个无情的人。","core_conflict":"沈砚想证明自己当年离开是对的，却得亲手查明父亲替他承担了什么。"}}
```

<a id="volume-outline-instructions"></a>

#### 03B　卷纲 · `propose_volume_outline`

**能力用途**

> 为作者拟订或修订一卷的叙事安排。说明这一卷承接了什么、要把故事推进到哪里、人物经历什么变化，或把这些内容分配到具体章节。

**使用条件**

> 作者要看一卷的整体设计、分章安排，或调整卷内几章的推进顺序与分工时使用。需要展开某一章的场景时交章纲。要移动正式目录中的章节时，另行处理结构变更。

**操作方法**

> 一次只处理一卷的一份目标。做卷的整体设计时，先抓住本卷的矛盾和卷末变化，再按需安排人物、支线和节奏。做分章安排时，按卷内顺序写出每章推进了什么。修改作者看过的分章稿时，只提交指定条目。卷内序号以该版规划为准，不能当作全书章号。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target` | 有条件的字符串 | 选择本次给出的卷设计或分章稿引用。新拟分章稿只能选明确标为新拟的目标。不要靠卷名判断两份规划相同。 |
| `changes` | 必填对象，至少一项 | 按目标提供本卷整体设计或分章安排。每次只用其中一组字段。 |

**卷的整体设计。** 绑定真实卷蓝图时，`changes` 按需接受以下文本字段。

| 字段 | 发给模型的字段说明 |
|---|---|
| `goal_conflict` | 本卷要达成的目标、主要阻力及卷末局面的变化。 |
| `arc_stage` | 关键人物在这一卷经历的选择、成长或退步。 |
| `map_boundary` | 本卷故事活动的主要地点与范围。 |
| `subplots_start` | 本卷开启的支线及其与主线的关系。 |
| `subplots_advance` | 已有支线在这一卷取得的进展。 |
| `subplots_close` | 本卷收束的支线及其后果。 |
| `climaxes` | 本卷的重要高潮、转折和代价。 |
| `payoff_density` | 前文铺垫得到回应的节奏。 |
| `buffers` | 让人物或读者缓一缓的段落。 |
| `new_characters` | 计划引入的人物及其作用。 |
| `new_settings` | 计划引入的设定及其影响。 |
| `new_maps` | 计划进入的新地点。 |

**卷内分章安排。** 绑定分章规划时，仅提供本次合法的一种形态。整卷新拟或明确整体重拟用前两项，指定待定稿的局部修改只用后两项。

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `title` | 整卷必填文本 | 分章稿中的卷名，不修改正式目录名称。 |
| `chapters` | 整卷必填非空文本数组 | 每章一条，按卷内顺序排列。章号由应用显示。 |
| `chapter_changes[].chapter` | 局部必填正整数 | 该版分章稿中从 1 开始的序号。同一项只改一次。 |
| `chapter_changes[].content` | 局部必填文本 | 这一项改完后的完整安排。其余条目不用重交。 |

**结果解释**

> 核对交付的是哪一卷、哪一版整体设计或分章安排，以及实际改了哪些条目。改动分章稿不会创建、移动或删除正式章节。需要查实际章节位置时读目录，需要核实已发生的事时读正文。

示例。已读分章稿 `P2`，只改这一稿的第三项。

```json
{"target":"P2","changes":{"chapter_changes":[{"chapter":3,"content":"沈砚在父亲的账本上认出母亲的字，决定先去渡口找当年的账房。"}]}}
```

示例。另一次委托明确要拟一卷的整体设计，应用已核定唯一卷目标。

```json
{"changes":{"goal_conflict":"沈砚要找出钱为何原封未动，老账房却只肯谈渡船，不肯谈账。卷末沈砚决定查母亲。","arc_stage":"他从急于给父亲定罪，转向愿意听完另一种解释。"}}
```

<a id="chapter-outline-instructions"></a>

#### 03C　章纲 · `propose_chapter_outline`

**能力用途**

> 为作者拟订或修订一章的章纲。让作者看清这一章为什么值得写、由哪些场景展开、人物做了什么选择、读者读完后会多知道什么或继续牵挂什么。

**使用条件**

> 作者要看某一章的简纲、细纲、场景安排，或要修改其中一场时使用。只为自己动笔前推敲写法，用内部章设计。作者要看小说正文时，交章纲不能算交完正文。

**操作方法**

> 一次只规划一章。用一段话也可以讲清章纲。需要细纲时，按叙事顺序写出场景之间的因果。区分读者、主角和其他人物已经知道的事。修改某场时只改所指场景，保留其他安排和作者手改。无需为凑齐字段增加冲突、反转或悬念。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target` | 有条件的字符串 | 选择本次提供的具体章或作者所指章纲稿。所读的上一章、卷内分章序号和同名章节不能代替目标。 |
| `changes` | 必填对象，至少一项 | 只提交这一章的章纲内容和需要变动的场景安排，不提交正文或其他章节。 |

`changes` 的 10 个章级字段和 13 个场景字段的完整说明见 §16.5。模型只收到当前工具对应的说明。章纲可只传 `summary`，不要求完整场景表。 上述为常规稿。目录与一份章纲共同决定时见[03C、19 交接原文及反馈（已定稿）](../notes/2026-12-29-authoring-interaction-review.md#outline-structure-words)。

**结果解释**

> 核对交付的章、稿件和实际变更的场景。章纲供作者阅读或继续修改。它没有写入正式章纲，没有改动小说正文，也不能证明所安排的情节已经发生。

示例。作者要看第六章细纲，`C6` 是本次已有的目标引用，与章序没有编码关系。

```json
{"target":"C6","changes":{"summary":"沈砚查账，第一次怀疑自己误解了父亲。","scene_plans":[{"add":{"title":"灯下辨字","goal":"找出最后一张汇款凭据。","turn":"账页上有母亲独有的连笔。","reader_learns":"母亲经手过这笔钱。","protagonist_learns":"母亲碰过这本账。","remains_hidden":"父亲为什么一分钱也没花。"}}]}}
```

#### 03A、03C 的有序节点参数

仅在需要处理相应列表时使用。03A 的 `plot_points`、`revelation_order` 使用 `content`。03C 的 `scene_plans` 使用 §16.5 中实际场景字段。数组每项只能用一种操作。首次拟稿只提供新增。已读同版节点才可定位修改、删除或调序。未正式写入的节点始终按所属规划稿辨认。

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `add` | 对象 | 新增一个节点。剧情或揭示节点填写非空 `content`，新增场景填写 `title` 和有用的场景内容。 |
| `edit`、`fields` | 已读节点引用和非空改动对象。只调序时用 `edit` 和 `after` | 选定一个节点，只提交本次修改内容。其他节点和未改字段保持原状。 |
| `remove` | 单独使用，已读节点引用 | 只删指定的规划节点。不会删除正文、场或章节。 |
| `after` | 新增或编辑时可选 | 放在同一列表的指定节点之后，放到开头填 `null`。省略时新增排末尾，编辑保留位置。 |

**三项共用的交付结果指令。** 接在各自的「结果解释」之后，再接 §16.6 的交付和失败提示。

> `delivered` 表示已交出一份规划稿，`reused` 表示沿用已有原件，`no_change` 表示没有新增变更。三者都不能代替正式采用的回执。

### 16.4 准备单章工作设计 · `prepare_chapter_work`

**能力用途**

> 在动笔或改稿前，为自己准备一章的写法。想清楚这一章要让读者经历什么，人物会作出什么选择，这个选择如何承接前文、影响后文。

**使用条件**

> 当你需要推敲场景、因果、人物变化或信息揭示时使用。已有合适的设计可以直接沿用，能写就直接写。作者要看章纲时交规划稿，作者要看小说时还要交正文。

**操作方法**

> 一次准备一章。先想清这一章要发生什么。卷章暂名可省略，不用为定位起名。已有卷章沿用原名。分清拟写位置和取材位置。已有章先读准该章底稿，空章也要核对。新章可按明确章序或已知相邻位置安排。只写对本章有用的构思，列出实际采用的依据。把已发生的事与准备写的事分开，保留作者有意留下的悬念。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target` | 必填，正整数或当前提供的一个位置选项 | 明确第几章时填全书章号。开篇可选 `opening`，已明确从哪里接写时可选 `next`。跳写、插入或指定卷内位置时选本次给出的具体位置。不要把刚读过的章当成写作目标。 |
| `chapter_title` | 仅拟建新章，包括填空章位，可选 | 暂拟章名。题名对本章构思有用时再填。未想好就省略。作者指定时照用。 |
| `volume_title` | 仅空书开篇或实际另开新卷，可选。已有空卷不提供 | 暂拟新卷名。需要围绕这个卷名构思时再填，未想好就省略。 |
| `design` | 必填对象，至少一项有效内容 | 从下列章设计字段中选本次真正需要的内容。一句章纲也可以，不必列场景。 |
| `used_materials` | 必填字符串数组，元素限本次真实供应且有效的材料短引用 | 只列实际采用的原文、设计、规则或取舍，包括限制写法的决定。没有采用已有材料时填 `[]`。读过但没用的不列，不编造引用。 |

**结果解释**

> `prepared` 只表示本章工作设计已备好。核对目标，后续确实沿用时选返回的 `working_design_ref`。这次没有向作者交稿，没有创建章节，也没有修改正式大纲。要判断构思中的情节是否已经发生，仍须查正式正文。

2026-12-28 [题名方案 C 定稿](../notes/2026-12-28-prose-and-structure-tools.md#title-timing)。暂名仅在顶层按目标类型提供一次，不填不影响设计和核位。保留工作设计、有效取材和本次设计引用，核位结果单独说明。例如“第六章工作设计已备好。位置已核定，未建章、未交稿。”有暂名才附“暂名《失约》，供起稿参考。”仅有设计回执不宣称已核位。沿用已核位置不强制沿用设计。若作者要看正文，章设计不能结束委托。

调用示例。作者已指定第六章，相关位置允许起稿，`M1` 是本次实际读到的前文，`M2` 是作者要求暂不揭底的取舍。

```json
{"target":6,"chapter_title":"旧账","design":{"chapter_role":"让沈砚第一次怀疑自己误解了父亲。","scene_plans":[{"title":"翻账","goal":"找出父亲退回汇款的缘由。","turn":"沈砚在账页上认出了母亲的字。","protagonist_learns":"母亲经手过这本账。","remains_hidden":"父亲为何分文未动。"}]},"used_materials":["M1","M2"]}
```

### 16.5 章与场景字段的完整说明

03C 的章纲用 `changes`，04 的内部设计用 `design`。以下是两处共用的字段文案。只提供当次目标可用的形态，字段本身不决定交付或生效。所有文本只写有内容的项。

| 章字段 | 发给模型的字段说明 |
|---|---|
| `summary` | 用一段话概括这一章准备怎样展开。 |
| `chapter_role` | 这一章在整部作品中起什么作用。 |
| `plot_progress` | 哪件事会有进展，前后有什么不同。 |
| `character_change` | 人物的认识、处境、选择或关系会怎样变化。 |
| `information_release` | 哪些信息会在何时被谁知道。 |
| `foreshadowing_action` | 准备埋下、呼应、揭开或继续保留的线索。 |
| `emotion` | 这一章希望读者经历怎样的情绪变化。 |
| `opening_hook` | 开头从什么情境或悬念把读者带进来。 |
| `ending_hook` | 结尾留下什么余味或期待。无需强设悬念。 |
| `word_count_and_scenes` | 作者有要求或表达确有需要时，说明篇幅与场次意向。 |
| `scene_plans` | 可选非空数组。按叙事顺序列出有用的场景安排。 |

03C 中 `scene_plans` 使用 §16.3 的节点变更形式。04 中每一项直接写下列场景对象，不传节点操作。下列字段为文本。新增场景必填 `title`，修改已有场景只交改动项。 下表 `title` 一行按工具取对应的一句发送，说明中的工具编号不发送。

| 场景字段 | 发给模型的字段说明 |
|---|---|
| `title` | 03C 沿用“便于辨认该场景的短称。” 04 的说明为“用几个字辨认这一场，如‘码头送别’。填在这项的 title，不用另取正式场名。” |
| `goal` | 这场戏要达成的叙事效果。 |
| `agendas` | 在场人物各自想得到什么。 |
| `emotion` | 这场戏的情绪如何变化。 |
| `opposition` | 人物遇到的阻力。 |
| `turn` | 改变场面走向的动作、选择或发现。 |
| `consequence` | 这场戏留下的后果。 |
| `reader_learns` | 到这里读者能够知道什么。 |
| `protagonist_learns` | 到这里主角实际知道什么。 |
| `remains_hidden` | 哪些事仍需隐瞒，向谁隐瞒。 |
| `surface_topic` | 人物表面谈论或正在做的事。 |
| `hidden_conflict` | 表面之下尚未说破的矛盾。 |
| `sensory` | 对这场戏有用的感官细节。 |

### 16.6 结果与失败处理

**只给 02、03A、03B、03C 的交付提示**

> 作者只想看稿，交付即可。确实需要作者确认时，针对已经交付的原件发起确认。已有确认问题或明确决定时不要重复询问。正式处置以另行核实的实际回执为准。

**六个工具的共用结果指令**

> 先看本次结果和实际对象。`not_done` 表示未办成，按回执指出的原因和下一步补读、改正或停止。`unknown` 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。

应用在结果中直接说明状态、实际对象、可核对的内容或引用、覆盖范围和下一步。部分读取、没有正式内容、没有变化、复用原稿、已有新稿和内部准备完成分别表达。只返回实际发生的结果。下列是回执文案示例，按当次事实选用，不常驻在工具说明中。

| 场景 | 给模型的反馈 |
|---|---|
| 01 分页未完 | 已读本卷第 1 至 8 项，还有后续内容。用返回的续读标记继续。 |
| 01 已核实为空 | 本书尚无正式全书大纲。可以继续讨论或直接写作。 |
| 02 没有实际改动 | 所提交的简介与现有内容一致，没有新增交付。 |
| 03A 全书简纲 | 已交付全书大纲稿，提出主线和核心冲突。结局仍未定，正式大纲未变。 |
| 03B 卷内局部调整 | 已交付第一卷分章修订稿，只有原稿第 3 项变化。其余安排及作者手改已保留，正式目录未变。 |
| 03C 单章细纲 | 已交付第六章章纲稿，新增“灯下辨字”场景安排。尚未写入正式章纲，也没有交付正文。 |
| 03B 指向两份原稿 | 还没有交付新稿。找到了两份符合描述的分章稿，请先核对作者所指的版本。 |
| 03A、03B、03C 正式依据变更 | 规划已更新，本次未交新稿。先读回该规划的当前内容，再决定如何保留本次改动。 |
| 03A、03B、03C 目标不属于当前范围 | 该引用在当前作品或会话中不可用。没有交稿。请在本书中重新查阅目标。 |
| 04 目标未明确 | 还没有准备章设计。当前无法确定“下一章”接在哪里，请先查明作者所指的位置。 |
| 04 设计已失效 | 当前章的依据已变，原设计不能直接沿用。先查变化的材料，再决定是否重新构思。 |
| 交付结果未知 | 尚未核实是否产生原件。先查本次交付记录，不要重复提交。 |

### 16.7 与现有实现的差异及验收边界

**同名异义的处理。** 现行概况与全书大纲都使用 `synopsis`。前者会交给读者看，后者可以涉及创作走向。提案只在模型工具边界分别命名为 `reader_blurb` 和 `story_arc`，由 Application 映射到各自原有字段，避免把剧情揭底写进宣传简介。没有新增作品字段。

1. **单一职责。** 01 只查一份正式规划材料。02 只提议改变概况，03A、03B、03C 分别交付一种层级的规划，04 只产生内部工作设计。02 及三个大纲工具的交付回执都不产生采用权。稿件附确认、确认后的继续或结束、已展示问题替换、采用与舍弃仍由现有问答和事务负责。作者明确要求随稿确认时，Application 需在同一委托中衔接真实原件和合法确认。需要主创提出问题时由 23 处理，已有明确授权时由 27 核验，不能靠应用猜测自然语言意图。未能同时保留原件、问题、效果和恢复边界前，不能移除现行确认参数。
2. **按真实状态提供参数。** 初次读取与续读互斥。目标引用由 Application 根据当次真实材料和版本生成。长索引按页查，未明确的对象先查入口。三个大纲工具分别声明参数，03B 还要按蓝图或分章安排限定可用字段。一个请求需要在多个目标间选择时，按目标与对应字段组合提供互斥分支。能唯一核定的目标不要求模型自行构造编号。提交前只读取了目录或部分对象时不能替代完整修订依据。应用核对身份与版本，不把应用自行查到但未发给模型的文字算成主创读过。
3. **保护原有能力。** 03C 的章节规划与场景设计保留彼此关系。大纲待定稿、作者手改和已正式保存的底稿分别核对。章名、卷名或题名不能替代对象身份。多个独立变更可分别交付。原本合法且明确要求不可分的联合设计与结构变更，继续由 Application 组合已核实的业务意图、向作者展示整体效果并按原事务生效。不能把结构操作再塞进普通大纲字段或为追求单一职责拆散不可分的交付。
4. **04 的边界。** `next` 以明确的接续点为前提，不能从最近一读擅定。指定章序、已有章、空位、插入位置或新卷按既有位置能力核实，缺目标时可沿 05 查证。04 产生的引用只可在后继实际请求已取得、同书同会话、同章且版本与取材仍有效时用于 17 或 18。交付稿和正式章可回读关联的历史设计，但历史设计不能当作正式正文。自动生成下一章任务、逐章强制检查等[后续能力](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)另行承接。
5. **现状与提案分开。** 对照[现有读取](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L136-L158)、[概况字段](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L4-L23)、[规划字段和节点](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8-L73)、[大纲与工作设计声明](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L55-L185)、[章目标及设计回读](../../../apps/novel_application/lib/novel_application/chapter_work.ex#L20-L154)和[现有随稿确认](../../../apps/novel_application/lib/novel_application/question_input.ex#L17-L67)。01 的独立入口、续读标记、目标短引用、分支字段、统一结果用词及交付协调都是拟议接口。当前生产工具不能直接接收全部示例。后续按 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review) 核真实请求、参数错误、后继消费、正式回读与作者负担。

<a id="outline-scope"></a>

### 16.8 作品、会话与大纲版本的隔离（2026-12-27 定稿）

**现役核查。** 本次按 `c1a098f7` 工作区的生产代码和已有记录核对。主创启动时 [Application 按作品解析活动会话](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L2459-L2472)，[会话查询](../../../apps/novel_persistence/lib/novel_persistence/schemas/work_session.ex#L29-L33)和[历史消息读取](../../../apps/novel_persistence/lib/novel_persistence/authoring_session_log.ex#L181-L190)均核对作品与会话。运行期间[工具上下文](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1289-L1304)取自运行所属作品和会话。正式规划按[该作品的规划与目录快照](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L60-L86)取得，[领域对象](../../../apps/novel_domain/lib/novel_domain/outline.ex#L78-L125)在快照中定位。现有[待定卷稿修订](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L209-L238)还会核对[本次可见的稿件及来源](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L588-L606)，正式采用由[原事务核对快照和版本](../../../apps/novel_persistence/lib/novel_persistence/outline_repository.ex#L11-L35)。

**实发证据。** 只读核对本机 12 月 24、25、26、27 日的调用日志，分别截止第 54、911、533、15 行。1,432 次正常响应的请求提供了旧 `propose_outline`，其中模型请求调用 8 次。覆盖同一作品的 40 个会话。声明中没有让模型填写顶层作品或会话编号，`main_outline.target_ref` 的唯一选项全部与该请求所属作品相符。现行全书引用含真实作品编号，不能据此声称编号对模型不可见。这批样本不证明不同作品之间的隔离已经验收。

**已确认边界。** 由 Application 绑定并核实下列事实。内部编号用来确定身份，是否可读、可修订和可正式生效另按本次权限判断。三项工具都不接受模型自行指定 `work_id`、`session_id`、版本哈希或授权标志。

| 范围 | 内部依据 | 模型可以做什么 |
|---|---|---|
| 当前作品 | `work_id`，以及实际所属卷、章、节点 | 只访问当前书。同名作品、同名卷章、同序号都不形成关联。先限定本书，再核对目标和父子关系。 |
| 当前会话与委托 | `work_id`、`session_id`、当前运行和作者输入 | 当前请求从该会话取历史。作者切换作品或会话后，原运行的返回仍归原作用域，不能落入新会话。历史会话的只读限制保持。 |
| 本书正式规划 | 作品及正式对象的稳定身份和有效版本 | 同书新会话能查正式规划。全书大纲归作品，卷蓝图归卷，章纲归章，场景规划归所属章。整卷分章规划有自己的规划节点身份，不能按卷名与实体卷蓝图合并。 |
| 同书历史交付稿 | 作品、来源会话、原件、来源回合、实际版本及手改 | 仅在本书范围内按需回查。作者指明沿旧稿继续时，在当前会话重新读准并核验可修订性，新稿保留原来源。旧稿不会自动变成当前底稿。旧授权不延续。 |
| 临时工作与正式处置 | 当前运行可见的设计、实际材料、当次合法效果与原件 | 内部试稿、章前工作设计的使用资格和未答问题不能跨会话自动搬用。已随稿留存的旧设计可按出处查阅。交付后需要正式采用时另行核对当前作者授权、原件和版本。 |

**短引用的含义。** Application 将模型本次可选的对象与内部身份、来源、版本绑定。短引用只在已提供的对应范围内解析。旧请求中的同名引用不能在新请求中悄悄换绑到另一份稿。不能只从模型参数记录来源，不能用书名、卷章号或当前窗口推断回执归属。未建实体的规划只可使用已核定的规划对象或明确授权联合方案中的拟建目标，不能自行伪造卷章编号。没有合法落点时先查证，不暗建目录。

**示例与验证范围。** 同一本书两个会话都谈过“第三章”，先分清查正式章纲、沿哪份未定稿改，还是只想看上次的对话。前者读本书现行章纲，第二种定位具体原件，第三种在当前会话授权范围内读取。两本同名书各有“第一卷第三章”时，外书目标不返回内容，也不能触发写入。对错误归属、旧版本或失效引用，分别反馈当前范围不可用、需重读或需澄清。原件与正式内容保持原样。后续实窗要核同名异书、同书换会话、跨会话定向修稿、旧版本和切换后的迟到结果。当前未做该组实测。

<a id="reading-tool-instructions"></a>

## 17. 第二组 · 阅读与查证的工具级指令（2026-12-27 定稿）

**作者裁决。** 05–08 按本版定稿，采用方案 B。模型首次调用仍表达自己的查阅意图，续读只向同一工具提交 `cursor`。现有分页单位、来源核验与阅读资格由 Application 适配和保留。具体约定见[§17.5](#model-tool-cursor)。未切换生产实现。

**设计起点。** 沿用[四项原则](#authoring-tool-design)、[作品与会话边界](#outline-scope)、[愿景 §2.4](../00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板)与 [VS-00C §5.2–5.3](VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)。本组回答四种不同的问题。材料已足够时可直接回答，不要求依次调用四个工具。未定稿仍读 25，正式规划读 01，作者现行取舍读 20，人物和规则读 09。

| 问题 | 设计与实际入口 | 本稿的调整 |
|---|---|---|
| 05 在书的哪个位置 | [VS-00J 位置与对象](VS-00J-volume-structure-and-blueprint-contract-pack.md#作品结构位置与创作资产2026-12-09-最新方向)、[VS-00C 的目标绑定](VS-00C-creative-context-assembly-contract-pack.md#3012-目标绑定与坐标消费)和[现有定点读取](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L833-L880) | 将 `read_archive` 的 `chapters`、`structure`、`stats` 收在 `read_structure`。保持普通浏览与明确选位的区别。写作工具拆分后再调整选位参数。 |
| 06 这句话可能在哪几章 | [§6.4 M18 来源导航与局部证据](#64-r08-意图解释真实作者来源与普通候选修订实施前裁决)、[正式正文检索](../../../apps/novel_persistence/lib/novel_persistence/prose_search_repo.ex#L119-L140)及[实发投影](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1147-L1215) | 保留按章检索、默认数量与片段边界。补卷章范围和同版续查。已有精确摘录设计与本次样本里实际收到的预览分开判断。 |
| 07 书里到底写了什么 | [VS-00C 的材料版本](VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)、[ADR-0040 归属与原文](../adr/ADR-0040-character-passages-and-drafts.md)与[正式章读取](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L26-L144) | 保留章节定位、正文分段、手改保护和工作设计回查。模型续读改用 cursor。把正文、排版、历史设计三种返回讲清楚，排除无效混填。 |
| 08 这次对话里谁说过什么 | [VS-00L §20.8.3 的历史目录与 S4a](VS-00L-authoring-run-transcript-request-ir-contract-pack.md#2083-单一窗口选择与保护语义)和[现有会话查阅](../../../apps/novel_application/lib/novel_application/session_history.ex#L711-L846) | 保留关键词发现、消息坐标直读和结构化分片。两种首读共用 cursor 续页，区分目录、真实原文和作者授权，不扩展到其他会话。 |

**如何阅读。** 每项的能力用途、使用条件、操作方法、结果解释四段引文按顺序组成拟发的 `description`，末尾附 §17.5 的共同提示。参数表最右列为拟发的字段说明。对应字段只在该分支真实可用时提供。示例和设计说明供审阅，不作为额外指令发送。以下沿用现有观察的状态、来源、版本和覆盖范围，保留原始调用与真实结果的对应关系。

<a id="read-structure"></a>

### 17.1 查阅作品结构 · `read_structure`

**能力用途**

> 查本书的实际目录、章节顺序、空位、相邻章节和写作进度。需要核对本次准备写在哪里时，也可以核对具体章或拟建位置。

**使用条件**

> 作者问写到了哪里、某章前后是什么、哪里还没有正文，或需要跳写、补写、调整目录时使用。章号已经明确且只想读正文时直接读章。普通顺写新章可以随稿定位，无须先查完整目录。

**操作方法**

> 看章节顺序和前后关系用 `chapters`，看卷、章、场的挂接与空位用 `structure`，只要数量用 `stats`。核位只需指明准备写在哪里。按全书章号、已有章位或相邻关系选择，不用提供卷名、章名或场名。只查资料时不要选位。只有明确选定或切换本次拟写位置时才提供 `for_operation`。取材章不会自动变成拟写章。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `facet` | 首次必填枚举 | `chapters` 查章节进度和相邻位置，`structure` 查实际对象与位置关系，`stats` 查作品统计。每次选一类。 |
| `target_ref` | 按需提供字符串 | 查具体章或章位时选本次提供的章或章位引用。查结构时选真实对象或位置引用。查统计不用填。 |
| `cursor` | 仅续读，非空字符串 | 只传上次返回的 `next_cursor`，沿同一目录或统计资料继续。续读不会重新选定拟写目标。 |
| `for_operation` | 仅 `chapters` 明确选位时提供 | 新起稿选 `write_new_prose`，沿已有文字修改或追加选 `revise_prose`。查询参考资料时不要填。 |
| `expected_chapter_seq` | 明确选位且提供 `target_ref` 时可用，正整数 | 作者明确给出全书章号时，核实所选对象是否对应这个章号。不能拿卷内分章稿的序号代替。 |
| `chapter_target` | 仅 `chapters` 下为新起稿核位的对象 | 指明拟写的新章位置。与已有目标引用、章号复核和续页参数分开使用。只选本次提供的一种位置写法。 |

**拟写位置参数（2026-12-28 题名方案 C 定稿）。** 以下为 `chapter_target.kind` 各分支。保留[已有位置语义](../../../apps/novel_domain/lib/novel_domain/prose_creation.ex#L9-L35)及[章序与相邻关系](../../../apps/novel_application/lib/novel_application/prose_input.ex#L615-L673)，纯核位不声明 `chapter_title`、`volume_title`、`scene_title`。实际已有的卷章名仍随目录返回。应用已掌握的确定性参数由应用绑定。传入章号时必须是全书正整数，位置引用来自实际返回。

| `kind` | 对应字段 | 发给模型的字段说明 |
|---|---|---|
| `chapter_seq` | `chapter_seq` | 按全书章号核对位置。看结果分清已有章、空章位和可建新章。 |
| `opening` | 无 | 核对空书的首卷首章位置。 |
| `after_chapter` | `after_chapter_ref` 或 `after_chapter_seq` | 核对卷末章之后的位置。引用和全书章号只用一种。 |
| `between_chapters` | `after_chapter_ref` 与 `before_chapter_ref`，或对应的一对 `after_chapter_seq` 与 `before_chapter_seq` | 核对同卷相邻两章之间的位置。用插入前的顺序，两侧用同一种写法。 |
| `chapter_slot` | `slot_ref` | 核对已有的空章位。 |
| `empty_volume` | `volume_ref` | 核对已有空卷的第一章位置。 |
| `after_volume` | `after_volume_ref` | 核对书末已有卷之后的新卷首章位置。 |

**结果解释**

> `facts` 是本次实际读到的目录或统计资料。空章位、已有空章和已有正文是三种情况。有正文不代表这一章已经完成。`children_known=false` 表示下级位置尚不明确，`chapter_seq_complete=false` 时不能推算全书章号。只有收到 `creation_target` 才能说本次核定了拟写位置。选位不会建章、交稿或改正文。未核定时看位置、底稿或相邻关系的实际问题，无需补题名。

普通浏览示例。作者问哪些章还有空缺。

```json
{"facet":"chapters"}
```

定点核位示例。仅在当前委托明确写第 44 章、允许新起稿并确实需要核位时使用。

```json
{"facet":"chapters","for_operation":"write_new_prose","chapter_target":{"kind":"chapter_seq","chapter_seq":44}}
```

**与现行入口的关系。** 复用 [S2a](VS-00C-creative-context-assembly-contract-pack.md#s2a-概况统计与实际位置的结构保真) 的事实分页、[相对位置](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L196-L242)和[选择依据](../../../apps/novel_application/lib/novel_application/prose_creation_tool.ex#L98-L154)。保留卷章场层级、不可达状态、父级、空位、上一章与最近有正文的章等区别。`stats` 只返回现有统计。显式选位属于获取经核定的写作坐标，沿用 §14.4 和 BUG-017/018 的目标绑定效果。新章与已有文字的选位分别开放，一次只认一条路径，错位不能降级为改别章。选位结果回到后继实际请求后才能作为依据。当前生产格式为 `read_archive` 的三个类别，选位参数仍为 `for_operation=propose_prose`。上面的两个新取值随 17、18 迁移，未生效。05 的沿稿选位表达与 18A 的具体操作分开，见[续写衔接定稿](#append-prose-options)。 [04、05 的无题核位及工作台显示](../notes/2026-12-28-prose-and-structure-tools.md#title-timing)已确认，仍待实施。

<a id="search-prose"></a>

### 17.2 检索正式正文 · `search_prose`

**能力用途**

> 按原文中可能出现的词句，在本书正式正文中找相关章节和上下文片段。适合回查称呼、对白、物件、地点或线索出现在哪里。

**使用条件**

> 不知道具体在哪章，或要比较多处出现时使用。已知章节且需要读清前后因果时直接读章。找作者说过的话查会话原文，找未入书稿件查交付原件。

**操作方法**

> 先选最有辨识度的原文用词。只关心某一卷或一段章节时再限定范围。查不到可以换称呼、别名或原句的一部分。需要更多命中时按返回的续查标记继续。要判断谁说了什么、事情如何发生或怎样修改，按命中位置读相关原章。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `query` | 首次必填非空文本 | 输入要找的实际词句。一次查一个明确线索。 |
| `limit` | 可选整数 1–10，默认 5 | 本页最多返回多少个命中章，按章计数。 |
| `volume_ref` | 首次可选字符串 | 只查指定卷时，选本次提供的真实卷引用。省略所有范围字段时查本书。 |
| `from_chapter_seq`、`to_chapter_seq` | 首次可选，成对提供正整数 | 只查这一段全书章节，包含首尾。起章不能晚于止章。不要同时指定卷。 |
| `cursor` | 仅续查，非空字符串 | 只传上次返回的 `next_cursor`。不用重填关键词、数量或范围。换词或换范围时重新查询。 |

**结果解释**

> `hits` 是这页命中的章节，`hit_count` 按章计。`snippet` 用来定位，`literal_match_count` 只说明字面出现次数。同名未必是同一个人。若有带原文范围的精确摘录，只能据此说明该范围。检索不能代替完整读章或取得修订资格。`coverage.more_chapters=true` 表示还有命中章。零命中只说明这个范围里没有搜到这组用词。

示例。只查全书第 20 至 37 章出现“碎陶”的地方，再按实际返回标记续查。第二次调用只有拿到标记才成立。

```json
{"query":"碎陶","from_chapter_seq":20,"to_chapter_seq":37}
```

```json
{"cursor":"S2"}
```

**与现行入口的关系。** 保留现有按章检索及范围声明，不重建搜索平台。§6.4 已有精确摘录、来源版本和读章导航的前向设计。本次实发样本中的 `hits` 只有章引用、位置、命中次数和预览，不能宣称精确摘录已送达。模型实际取得的有效片段可按原有[取材资格](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L353-L363)使用，不能替代整章。计划把实际可执行的 `read_request` 随命中给到模型，复用既有读章入口。

本轮增量是筛选范围和在同一结果集上续查。先限定真实范围，再按现有检索顺序分页。参考 [工作台按目录查字样](../../../apps/novel_persistence/lib/novel_persistence/prose_search_repo.ex#L55-L116) 的版本绑定与 §16.1 的 `cursor`，保留模型检索和工作台逐页扫描各自的次序与覆盖含义。应用将续查标记与作品、会话、原词、范围、排序、页长和实际来源版本绑定。版本变化时提示重新搜索，范围无法核实时不扩大到全书。只有还可续查时才返回标记，不计算或伪造下一页。现行模型工具只收 `query`、`limit`，目前没有该标记。

<a id="read-chapter"></a>

### 17.3 阅读正式章节 · `read_chapter`

**能力用途**

> 读取本书某一章的正式原文、场景顺序和版本。用原文核实人物言行、时间地点和前后因果，或取得本次修改需要的底稿。只读这一章不会把它选成拟写目标。

**使用条件**

> 已知章节、搜索片段不足以解释上下文，或准备在已有章写首场、追加、改写、排版时使用。作者要改的是尚未入书的交付稿时，读那份交付原件。只问当时怎么构思时，才单独查随稿留存的历史工作设计。

**操作方法**

> 已知准确全书章号就按章号读。已有读章入口时直接用给出的参数。修订正式章时，在作者最新发言后读准同一版底稿。局部改字读到相应完整段落，章末追加读到末页，整章替换读全同一版。已有空章也要先核对。选位参数不要传给本工具。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `chapter_seq` | 首次读取用正整数，与 `chapter_id` 至少给一项 | 当前全书的章序。章序未定时先查目录。不要用卷内大纲的序号代替。 |
| `chapter_id` | 本书真实章节标识 | 使用本次提供的读章参数中的章节编号。若同时传章号，两者必须指向同一章。 |
| `cursor` | 仅正文续读，非空字符串 | 只传上次返回的 `next_cursor`，接着读同一章、同一版和同一种正文视图。无需重填章号、章节编号或排版参数。 |
| `formatting` | 可选布尔值 | 只改排版时填 `true`，连同原文取得本页可用的换行边界。普通阅读省略。 |
| `working_design_only` | 可选布尔值 | 只查随入书稿留存的工作设计时填 `true`。此时只给章节定位，不带正文偏移或排版参数。 |

**结果解释**

> `segments` 按原顺序给出正文。只在实际返回的范围内引用。文字、原文分隔和合成的场间分隔要区分。没有引用的片段不能直接指定修改。看到末页不代表前面都读过。`author_attributions` 是作者对人物归属的纠正，不能把它说成原文已经改了。章纲和历史工作设计只说明曾怎样规划。需要核对正式规划时，沿本章提供的入口查阅。

示例。首次读第 34 章。第二次使用本次确实收到的 `next_cursor` 续读。第三次是独立回查另一章的历史工作设计。

```json
{"chapter_seq":34}
```

```json
{"cursor":"C2"}
```

```json
{"chapter_seq":36,"working_design_only":true}
```

**与现行入口的关系。** 沿用[正式章参数](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L135-L161)、[正文分页](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L9-L48)、[历史设计](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L184-L218)和[本轮实际可修订范围](../../../apps/novel_application/lib/novel_application/prose_input.ex#L224-L266)。保留同版文字 `t`、真实分隔 `b`、合成分隔、场次序 `prose_sections`、正文与纠正各自的版本依据。原文取材与同版局部修改、追加、整章替换分开判断。读取不批准交付或入书。空位置没有章对象，先查 05。已有空章返回确切状态，不当作读取失败。多场整章修订由 18 承接，不能把原有场合并成一段。

本版明确历史设计与正文分页、排版分支互斥。保留 `chapter_source` 和 `chapter_design_source` 的导航作用。后者随第一组迁往 01，不能指向已经退出的规划入口。05–07 及其他返回章节引用的读口应给出可直接调用的定位参数，避免让模型自行截取 `chapter:` 前缀或推算 UUID。没有查到历史设计，只能说明当前没有可回查的关联。

<a id="session-message-read"></a>

### 17.4 回查当前会话 · `session_message_read`

**能力用途**

> 在当前会话中找回作者原话、先前讨论、曾经的工具调用和实际回执。可以按词句找记录，也可以直接读一条已知记录。

**使用条件**

> 需要核对原话、条件、否定、先前操作，或较早消息已经被整理且当前材料不足时使用。已有完整来源就直接使用。查本书当前有效的取舍、其他会话的交付原件或正式正文时，分别查作者决定、交付记录或原章。

**操作方法**

> 不知道消息在哪里时，用记得的原词查找。拿到坐标后，用同一条记录的 `run_id` 和 `run_sequence` 直接读取。已知坐标不用再搜。核对说话人、原话和上下文，分清作者的决定、主创的建议和工具实际执行的结果。遇到整理目录时，沿对应的 `locator` 读取原消息。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `query` | 发现记录时必填非空文本 | 按当前会话原话中的字词查找。不能同时给出消息坐标。 |
| `run_id` | 精确读取时必填字符串 | 使用当前会话实际返回的原记录运行编号，和下面的序号成对使用。 |
| `run_sequence` | 精确读取时必填正整数 | 该运行内的真实消息序号。不要用轮次、页码或“最后一条”猜测。 |
| `cursor` | 仅续读，非空字符串 | 只传上次返回的 `next_cursor`。查找结果续页仍是查找，原记录续页仍是同一条原记录。要从命中结果转到原文，另用该条消息的坐标。 |

**结果解释**

> `matches` 给出命中的角色、位置和片段。要核实原话就读对应记录的 `entries`。`record` 是记录信息，`block` 是原始内容块，`covered_source` 只指向被整理的消息。长内容按同一记录和版本的分片顺序读全。旧回答、摘要或目录不能代替作者原话。历史里曾经同意过，也不能直接授权本次操作。

示例。先找出带有“先别揭开”的发言，再按命中坐标查原文。示例运行编号仅演示输入形状。

```json
{"query":"先别揭开"}
```

```json
{"run_id":"run_example","run_sequence":12}
```

**与现行入口的关系。** 首次读取保留[现有两种互斥输入](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L177-L200)、[实际同会话原文回查](../../../apps/novel_application/lib/novel_application/session_history.ex#L711-L861)和[历史原话的完整性核对](../../../apps/novel_application/lib/novel_application/session_history.ex#L928-L1020)。按真实公开字符串字段搜索，排除回查用的查询参数、命中摘要和结果副本。精读保留角色、来源、块序号、覆盖目录、字段路径和超长字符串原始分片，不恢复整条 JSON 字符切片，不暴露私有推理或回放状态。`run_id` 与 `run_sequence` 只定位本会话的已提交记录。续读时 Application 还原查询条件或记录坐标与对应偏移。使用历史作者原文登记时仍要完整取得同一真实作者记录和原始来源，并核对本次明确的登记意愿。

<a id="model-tool-cursor"></a>

### 17.5 模型分页统一约定与应用责任（方案 B 定稿）

**四个工具的共用结果指令。** 以下文字在每项说明末尾只附一次。

> 只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 `cursor`，值取上页返回的 `next_cursor`。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。

**随结果出现的指令。** 沿现有回执的说明和导航字段，仅在实际命中对应情况时提供下列文字。具体编号、版本、范围与可用参数来自本次真实结果，不能凭文案补造。

| 情况 | 拟随结果发给模型的说明 |
|---|---|
| 05 档案条目跨页 | `part_index`、`part_count` 标明同一条目的片段。继续读取同一目标和版本，收齐后才能当作完整条目。 |
| 05 章位有空缺 | 分清紧邻的章位和最近一章有正文的位置。空位还没有章，已有空章要沿该章读取，不能重复建章。 |
| 05 已核定位置 | 已核定本次拟写位置，尚未建章、交稿或写入。其他章节仍可取材。 |
| 06 结果未完 | 还有命中没有返回。要继续查同一组结果，用 `next_cursor`。要读命中章的上下文，用对应的读章参数。 |
| 06 只得到预览 | 预览可能经过裁切。需要逐字核对时读原章，不把预览中的标记当作原文。 |
| 07 读取已有正式章 | `text` 是正文，`line_break` 是原有分隔，`scene_separator` 是合成的场间分隔。文字引用 `t` 和分隔引用 `b` 只对这一版有效，合成分隔不能直接修改。 |
| 07 多场或排版 | `prose_sections` 保留已有场的身份和次序，勿把场编号写入正文。只调整排版时，沿本页 `formatting_boundaries` 选择实际可改的换行位置。 |
| 07 仅查工作设计 | 这是入书稿件关联的历史构思，没有返回正文。没有可回查的工作设计时，也不能推断当时从未构思。 |
| 08 查到整理目录 | `covered_source` 只给被覆盖消息的出处。需要原话时，使用该项的 `locator` 读取源消息。 |
| 08 原记录被分片 | 同一 `kind`、`index` 下按 `part_index`、`part_count` 收齐各片。依 `path`、`value` 辨认字段，`text_offset`、`text_total` 是字段内的字节信息，不能当成翻页偏移。 |
| 共同的范围或版本错误 | 本次没有取得可用材料。请从当前可用的入口重新定位，不要换用同名对象或拼接不同版本。 |

**应用执行。** 复用真实观察的 `call_id`、来源、版本、状态、覆盖范围和后继请求绑定。外层成功只证明本次调用获处理，`partial` 说明有覆盖限制，末页、空结果、未建对象、读取失败、超出范围和版本变化各自反馈。没有续页标记时不暗示可以续读。不能用已发起的调用、上一轮读过的材料或历史索引冒充本次已收到的证据。模型可以据实际收到的片段继续判断，不强制每次读完整章或全书。

**模型面对的统一约定，适用于所有分页工具。** 首次查询按业务条件填写，不传 `cursor`。有下一页时应用返回 `next_cursor`，模型只向原工具发送 `{"cursor":"C2"}` 这样的单字段对象。续读与首次查询参数互斥。没有下一页不提供续读值。续读不能授予写权或替换当前创作目标。标记无效、来源过期、条件或归属不匹配时，说明原因和合法重查入口，不回退到第一页，不拼接异版内容，不跨工具、作品或会话使用。

Application 依据真实回执绑定原工具、作品、会话、原始查询或目标、展示方式、来源版本、实际接续位置及适用的排序与范围。模型不用计算或填写 `offset`，也不从返回的覆盖信息猜下一页。内部保留各读口的 `offset`、`next_offset`、分片坐标和已有资格判据。历史证据中的旧字段按当时语义解读。游标只解决续读，不能代替定位一份新原件的坐标。

| 读取场景 | Application 还原的接续语义 |
|---|---|
| 01、05、09 以及其他档案分页 | 还原原类别、目标与同一版资料的实际返回单元，沿既有材料分页器续读。 |
| 06 正文检索 | 还原检索词、限定范围、页长、同版排序和后续命中位置。模型端续查仍需接通。 |
| 07 正文分页 | 还原同一章、正文版本、排版选项和真实字符位置，保留读过的区间。 |
| 08 会话查找或原件 | 分别还原命中记录偏移，或原消息的运行坐标、版本及有序单元偏移。 |

其他应用责任如下。
- 作品与当前会话由 Application 绑定。05–07 查本书合法范围，08 严格查本书当前会话。章节引用、消息坐标、搜索范围和续读凭据都不能改变作用域。不得通过超出范围的引用返回别书、别会话的标题、正文或命中情况。切换作品后迟到的结果仍归原调用。旧稿的合法跨会话回查沿 25 处理。
- 工具说明、当次参数、应用产生的导航和失败反馈同步更新。例如现行的 `chapter_source` 可以引向读章，而读章结果里仍可能提示旧的 `read_archive` 或 `propose_prose`。迁移时按 §15 更新到真实入口，不把旧名写进新模型指令。
- 结构与文学材料的范围分开。任何引用须在后继实际请求中可见且适用。查阅题名、章位或统计不产生文学取材资格。章末追加不等于整章改写，正文稿的选段、版本和原样登记要求仍归各自现有契约。

### 17.6 事实与验证边界

复用[实发分析](../notes/2026-12-26-tool-instructions.md#四处值得一起核对的地方)。以下日期和行号均指本机 2026 年 12 月相应日期的既有模型调用日志，未新增作品、数据库或模型调用。

| 实际观察 | 本次设计如何处理 |
|---|---|
| 25 日第 135、215、233、234、297 行的五次读章请求带了 `for_operation`、`expected_chapter_seq` 等选位字段，后继请求均收到参数拒绝。 | 05 负责明确核位，07 不收选位字段。保留两个入口，在结果中给出适用的读章参数。旧样本不证明新措辞已经降低误用。 |
| 26 日第 37–463 行主样本中，104 次正文检索有 24 次提示还有更多命中。其中 5 次已要求并返回 10 章，回流行号为 108、164、239、255、426，均无续页。 | 为 06 补同一检索结果集的续查，不能用工作台已有的字样查找冒充模型也能翻页。 |
| 26 日第 40 行回传一章 4,774 字，实际覆盖从 0 到末尾。第 37 章的实际请求同时出现正式原文和冲突的历史章设计。 | 07 明确区分原文、章纲、工作设计和作者纠正。按来源解释，无法据此认定模型错误由某项材料单独导致。 |
| 24 日第 38–40 行先按词发现、再按坐标回查，后继请求实际携带 `history_entry_range` 和 `entries`。 | 08 保留已有能力，只调整说明和结果指引。不新增跨会话全文搜索。 |

后续与 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review)、[B42](../../../tasks/slices/B42-model-behavior-evidence-tier.md)、[B71](../../../tasks/slices/B71-provider-message-fidelity.md) 等原任务在真实桌面核对作者输入、应用实际提供的参数、调用及回执、下一次实际请求、主创结论和作品状态。核对跨章取材不换目标、选位后不越权、范围内翻页不漏不重、版本变化不拼页、同名异书隔离、会话回查不串用和历史原话的来源。没有用本次文档审阅代替运行验收。

<a id="knowledge-tool-instructions"></a>

## 18. 第三组 · 作品知识管理的工具级指令（2026-12-29 32 项职责与指令均已定稿）

**阅读顺序。** [§18.9](#character-tool-boundaries)说明六个人物模型的分工。[§18.10](#character-read-instructions)为 09A–09F 定稿，[§18.11](#character-proposal-instructions)为 10A、10B 定稿。[§18.12](#relationship-proposal-instructions)为 10C-1 至 10C-3 定稿。[§18.13](#character-passage-instructions)为 13、14A–14C 定稿。[§18.14](#other-knowledge-tool-boundaries)记录 09G–09J、11A–11D、12A–12B 已确认的职责划分。[§18.15](#world-rule-instructions)为 09G、11A、11B 的工具级指令定稿。[§18.16](#writing-rule-instructions)为 09H、11C、11D 的工具级指令定稿。[§18.17](#plot-and-foreshadowing-instructions)为 09I、09J、12A、12B 的工具级指令定稿。[§18.18](#time-relation-tool)另列时间关系整理的已定职责、[最小输入原则](#time-relation-input)、[结构化能力范围](#time-relation-scope)及[指令定稿](#time-relation-instructions)。[§18.19](#time-correction-scope)列出[更正 AI 解释](#revise-ai-time-relation)、[撤下 AI 错误关联](#retract-ai-time-relation)、[落实作者明确纠正](#apply-author-time-correction)的定稿指令。[§23](#formal-entry-revision-scope)补充三项正式资料修订职责。§18.0–18.8 保留为前稿，原合并入口仅供对照。运行时未切换。

**范围。** 继承[四项原则](#authoring-tool-design)、[统一续读](#model-tool-cursor)和[作者决定](../06-memory-context-and-trace.md#455-对话中的作者决定)。本组沿用同一作品档案、材料、交付、确认和纠正机制。§18.0–18.8 仅作前稿对照，模型可见内容以各项定稿为准。现行写入权限不变。每项的能力用途、使用条件、操作方法和结果解释四段引文组成拟发的 `description`，共用语义按各节约定只发一次。§18.17 已逐项列全，不再附加前稿 §18.7。参数表末列为拟发字段说明。各次请求只提供真实可用的分支和引用。示例只供审阅，不发给模型。

### 18.0 已有能力怎样承接

| 工具 | 已有依据 | 本稿的职责和变化 |
|---|---|---|
| 09 `read_story_knowledge` | [作品档案现有读口](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L143-L193)、[人物和规则材料](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L359-L435) | 从 `read_archive` 分出四个现有类别。只读，模型续页统一用 `cursor`。保留人物身份、正式小传、整理摘要和经历的来源差异。 |
| 10 `propose_character` | [既有身份与补传](VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物小传随创作形成)、[人物提案](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L8-L108) | 保留另创新人、给已有身份补传、修改已有人物三个情形。拟将 `profile_for`、`revision` 收敛为当次对象选择，由应用恢复对应的来源及版本。 |
| 11 `propose_rule` | [五类资料的领域归属](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L1-L20)、[世界规则替换](VS-04-adoption-boundary-contract-pack.md#创作决策生命周期与采纳意图分流2026-12-11-作者确认方向) | 从 `propose_world_setting` 接全书世界规则、风格规则、创作约束。限定新增与同一全书世界规则的替换，不扩大可覆盖的对象。 |
| 12 `propose_plot_note` | [设定用途及授权](VS-04-adoption-boundary-contract-pack.md#创作决策生命周期与采纳意图分流2026-12-11-作者确认方向)、[按需整理](VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理) | 接原来的剧情事实和伏笔。交付一条可审阅记录，不凭一条记录宣布伏笔已兑现。 |
| 13 `record_character_passage` | [人物选段的来源与效力](VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物选段的来源与效力)、[现行选段](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L10-L108) | 沿用一次实际读章中的言行段和称呼依据。保存一处可回查的整理，不产生小传提案。 |
| 14 `correct_character_passage` | [ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md)、[B48 局部纠正](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正)、[现行纠正](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L60-L119) | 保留撤下、恢复、改指另一人的区别。应用将已读记录、作者原话或自纠原文分别核定。只处理一处归属。 |

**选择依据。** 沿 VS-04 已有的“城里的钟倒着走”场景。问书中谁说过，用 06、07 查原文。问有哪些相关资料，先查 09。要把说话的那一段整理到人物经历，用 13。要改正说话人，用 14。要拟一条“全城的钟都倒走”的世界规则，用 11。要记录“有人说过这句话”或把真假留作线索，用 12。作者另有明确的后续取舍时由 21 处理。不能因为一段文字有多种解释，就同时触发多项操作。

<a id="read-story-knowledge"></a>

### 18.1 查阅作品知识 · `read_story_knowledge`

**能力用途**

> 查本书的人物、小传、已整理的人物经历、世界规则、风格要求、创作约束、剧情事实和伏笔。用它弄清已有资料说了什么、依据在哪里，还有什么需要回到正文核实。

**使用条件**

> 需要核对人物身份、设定、线索或某处经历的归属时使用。已有完整且仍有效的资料就直接用。要知道正文究竟写了什么，读正式原章。查作者说定或暂缓的事项，查作者决定。查未入书的稿件，读交付原件。

**操作方法**

> 每次查一类。查人物先分清同名、别称和已有身份。没有小传也可能已经有作者设定。查经历时，知道具体章节就按章查。核对旧章时，分清当前全书资料与故事当时已经成立的事实。适用时间或人物所知缺少依据时保留未知。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `facet` | 首次必填枚举 | `characters` 查人物身份和小传，`character_passages` 查整理过的言行及纠正，`rules` 查世界规则、风格规则和创作约束，`foreshadowing` 查伏笔和剧情事实。 |
| `target_ref` | 仅首次查 `character_passages` 时可选 | 查某章的经历时选实际返回的本书章节引用。省略则查本书已有的整理记录。不要用人物姓名、卷内顺序或稿件编号代替。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`。换类别或换章节时重新查询。 |

**结果解释**

> `facts` 是本次读到的条目，完整内容在 `data`。分片按同一对象和版本读齐。`profile_state=unwritten` 表示已有身份但还没有正式小传。`derived_summary` 是整理摘要。`passages` 是有出处的经历，`rejected_attributions` 是已撤下的归属。看见称呼不能证明同一身份，没查到经历也不能断言人物没出场。伏笔、传言和推测都不能直接当作已发生的剧情。

示例。先读本次提供的 `Ch7` 所对应章节的经历。收到 `next_cursor` 后按需继续。

```json
{"facet":"character_passages","target_ref":"Ch7"}
```

```json
{"cursor":"K2"}
```

<a id="propose-character"></a>

### 18.2 提交人物资料稿 · `propose_character`

**能力用途**

> 给作者一份人物资料稿。可以提出一个新人物、给已经说定的人物补写第一份小传，或修订已有小传。一次只处理一个人。

**使用条件**

> 作者要看人物稿，或当前创作委托中确有必要提出一份具体人物方案时使用。只聊人物就直接讨论，只核对某次言行就查原文。已说定的设定不必为了补小传再确认一遍。要求逐字保留作者文字时用原文保真入口。

**操作方法**

> 先确认是哪一个人。确实要另创新人物时才选 `new`。已有身份但没有小传时沿用该身份，核对并选用对应的有效决定。修订已有小传先读全当前版本，只改涉及的字段。正文中一时的称呼、伪装或处境变化不能直接改成永久身份。保留作者有意未定的部分。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target` | 新人必填 `new`。已有对象唯一核定时由应用绑定，否则必选本次引用 | 另创新人填 `new`。补传选已有身份，修订选已读小传。不要用名字猜人，也不要用取材编号代替人物。 |
| `changes` | 必填对象，至少一项 | 只交本次提议的人物资料。未写的字段保留原样。只有作者明确要求清除且本次允许时才用 `null` 清空可选内容，不用空串占位。 |
| `changes.name` | 新人、首次补传必填非空文本，修改时可选 | 人物姓名或稳定称呼。改名仍沿用原人物身份。 |
| `changes.role` | 文本，按条件允许 `null` | 人物在故事中的具体身份或作用，例如渡口账房。 |
| `changes.narrative_role` | 枚举，按条件允许 `null` | 叙事角色。主角 `PROTAGONIST`、反派 `ANTAGONIST`、配角 `SUPPORTING`、次要人物 `MINOR`、群像视角人物 `ENSEMBLE_POV`。不确定时省略。 |
| `changes.summary` | 文本，按条件允许 `null` | 小传正文。区分作者已定内容、书中经历和这次拟议的新内容。 |
| `changes.aliases` | 字符串数组 | 拟保留的完整长期别名列表。临时叫法不自动加入。只在明确清空时传空数组。 |
| `used_materials` | 必填数组 | 只选本次实际采用的材料短引用。首次给已有身份补传，须包含能确定该人物的有效作者取舍。 |

**结果解释**

> 核对稿件对应哪个人物，是另创新人、首次补传还是修改旧档，具体提议改了哪些内容。交出人物稿不会自动建立正式小传或改写正文。同名对象尚未分清就先核对，不能以另建人物绕过歧义。

示例。作者早已确定人物身份，本次沿用 `C3`。材料 `M1` 指明此人，`M2` 来自已读的相关正式原文。

```json
{"target":"C3","changes":{"name":"周伯","role":"渡口账房","summary":"周伯替渡口记了三十年账。沈砚来查旧事时，他只肯拿出那一年的渡船簿。"},"used_materials":["M1","M2"]}
```

<a id="propose-rule"></a>

### 18.3 提交规则提案 · `propose_rule`

**能力用途**

> 给作者一条适用于全书的规则提案，说明这个世界怎样运行、叙述怎样表达，或创作过程中应始终遵守什么限制。

**使用条件**

> 作者需要一份具体规则稿时使用。只改眼前一句、一稿或一章，不登记为全书规则。人物的一句传言或某次例外，不能据此认定世界规律已经改变。只需记住作者明确的取舍时，按作者决定处理。

**操作方法**

> 先核对是否已有相同规则。新增时明确用途。作者明确要求替换同一条全书世界规则时，读全原条目，选择该条目，提交替换后的完整内容。保留原标题、标签和范围。补充、局部例外或剧情自然发展，不自动覆盖原规则。无法替换时不要另建一条冲突规则。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `category` | 新增必填枚举 | `world_rule` 指世界运行规律、制度或风俗，`style_rule` 指持续适用的语言和叙述规则，`constraint` 指全书创作约束。一次选一种。 |
| `replacement` | 替换必填字符串，与新增分支互斥 | 选择本次已读且允许替换的全书世界规则。替换时只交新内容和实际取材。 |
| `title` | 仅新增可选文本 | 概括规则的短标题。 |
| `content` | 必填非空文本 | 写清规则本身、成立条件和已确认的例外。替换时写完整新内容。 |
| `tags` | 仅新增可选字符串数组 | 便于以后查阅的标签。 |
| `used_materials` | 必填数组 | 列出这次确实采用的材料短引用。已有目标由 `replacement` 指定。 |

**结果解释**

> 核对这次交的是新增规则稿，还是对哪一条旧世界规则的替换稿。当前只有全书世界规则可以走替换。原规则在正式采用前仍然有效。未形成变更或原条目已更新时，先查当前条目，不把失败说成生效。

示例。给作者看一条新世界规则。后一个示例属于另一轮，作者明确要求改动已经正式采用并重新读到的 `R2`，`M3` 为本次采用的依据。

```json
{"category":"world_rule","title":"渡城夜钟","content":"城门落锁后，渡城的钟会倒走，直到天亮。","used_materials":[]}
```

```json
{"replacement":"R2","content":"城门落锁后，只有旧渡口的钟会倒走，直到天亮。","used_materials":["M3"]}
```

<a id="propose-plot-note"></a>

### 18.4 提交剧情事实或伏笔提案 · `propose_plot_note`

**能力用途**

> 给作者一条需要单独保存的剧情事实或伏笔提案。写清已经成立的事情，或故事留下了什么值得继续追踪的疑问。

**使用条件**

> 确实需要一条可供作者审阅的剧情记录时使用。查原文、整理一处人物经历、讨论假设或安排未来剧情时，分别用相应的查证、经历整理、对话或大纲能力。正文已经写清的事，无需为了继续创作逐条登记。

**操作方法**

> 一次只写一条。记事实要区分亲历、转述和推断。人物说过一句话可以成立，话里的断言仍需另有依据。记伏笔要分清已埋下的线索与准备埋下的设想，保留没有揭开的部分。已经决定但正文尚未写到的安排不能说成既成剧情。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `category` | 必填枚举 | `plot_fact` 记有依据的剧情事实，`foreshadowing` 记铺垫、疑问和有待回应的线索。 |
| `title` | 可选文本 | 便于作者辨认的事件或线索名称。 |
| `content` | 必填非空文本 | 写清具体事件、相关人物和必要条件。属于传闻、计划或未证实的部分要保留原来的性质。 |
| `tags` | 可选字符串数组 | 便于查找的相关人物、地点或线索标签。标签不证明身份和关系。 |
| `used_materials` | 必填数组 | 选实际采用的材料。声称正文已经写明的事情，须能回到已读原文。 |

**结果解释**

> 核对交出的是剧情事实稿还是伏笔稿。交付没有改正文、确认谜底或判定伏笔已经回收。当前入口只提新增记录。遇到已有条目需要纠正时，保留原件并说明需要改变的地方，不重复新增来冒充替换。

示例。同一段正式原文可以回答不同问题。只按作者本次需要交付对应的一项。

```json
{"category":"plot_fact","title":"周伯的说法","content":"周伯告诉沈砚，城里的钟倒着走。原文只写了他说过这句话。","used_materials":["M4"]}
```

```json
{"category":"foreshadowing","title":"倒走的钟","content":"周伯说城里的钟倒着走。钟是否真的倒走、他为何提起这件事，都还没有揭开。","used_materials":["M4"]}
```

<a id="record-character-passage"></a>

### 18.5 整理一处人物经历 · `record_character_passage`（前稿，现见[§18.13.1](#record-passage-instructions)）

**能力用途**

> 从正式正文中标出一处人物的言行，保留能回到原文的出处，供以后查人、读稿和续写时参考。

**使用条件**

> 已经读到有价值的具体言行，且能核实是谁说的或做的，才整理。仅凭一个名字、一份试稿或一段摘要不能认定归属。同一处不用重复整理。已有归属错了，用纠正工具。

**操作方法**

> 在同一次读章返回的同一页中选完整的言行段。该段只有代词或承接对白时，再选能证明所指的完整称呼段，读清中间的语境。照原文给出称呼，用一句话概括实际言行，保留说话人和叙述视角。不根据邻近、同名或猜测补写动机。证据不够就先不记。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `observation_ref` | 必填，读章结果引用 | 选择本次已读、仍然有效的正式正文页。不能用检索片段、目录、交付稿或其他整理代替。 |
| `segment_ref` | 必填，完整文字段引用 | 选这一页中实际说话或发生动作的文字段。不要选分隔、标题或没有完整返回的片段。 |
| `name` | 必填非空文本 | 按姓名依据段的实际字样填写姓名或称呼。不要凭其他材料改成你推断的真名。 |
| `name_ref` | 条件必填，同页完整文字段引用 | 言行段里没有这个称呼时，选择同页能支持所指的文字段。言行段已有称呼时省略。 |
| `event` | 必填非空文本 | 一句话概括这一处言行。把“他说发生了什么”与“确实发生了什么”分开。原句由应用保留。 |

**结果解释**

> 成功时只说明这一处经历已有可回查的原文依据。不代表整章已经整理完，也没有建立正式身份、确认别名或修改小传。后续写稿确实要用这段经历时，回到当前有效的正文。归属已被否定时不要换个说法重新添加。

示例。正文同页的 `t2` 写“周伯独自守着账本，隔窗回答沈砚的问题。”下一段 `t3` 写“他按着封皮说，城里的钟是倒着走的。”仅在上下文能确认“他”指周伯时提交。

```json
{"observation_ref":"O1","segment_ref":"t3","name":"周伯","name_ref":"t2","event":"周伯按着账本封皮对沈砚说，城里的钟是倒着走的。"}
```

<a id="correct-character-passage"></a>

### 18.6 纠正一处人物经历归属 · `correct_character_passage`（原合并入口，现见[§18.13](#character-passage-instructions)）

**能力用途**

> 纠正一处已经整理的人物言行归属。可以撤下错误归属、按作者明确意见恢复原归属，或把这一处改指作者明确指出的另一个人。

**使用条件**

> 先查人物经历，定位具体的原文和当前归属。长条目被拆开时，按章读齐同一版本。作者只说“不是他”时只撤下。明确指出另一人时才改指。作者明确撤回旧否定，且没有其他有效替代时，才能恢复。自己发现错误时，只能依据当前原文撤下 AI 的误认，不能覆盖作者的判断。

**操作方法**

> 一次处理一处。保留作者纠正的原话、否定和范围。改指时只从原话选出新称呼，正文里没有出现这个新称呼也可以。已有替代归属时，改口要针对现在有效的那条。不要借这次纠正改正文、新建人物、确认全书别名或重复登记长期取舍。作者另有独立设定要求时分开处理。

**参数**

| 字段 | 类型与条件 | 发给模型的字段说明 |
|---|---|---|
| `target_ref` | 必填，已读归属引用 | 选择该处归属的具体记录。章节、人物或原文段落编号都不能代替它。 |
| `operation` | 必填枚举 | `retract` 只撤下，`restore` 恢复原归属，`replace` 改指另一人。只选本次可办的操作。 |
| `author_content_source_ref` | 作者纠正时来源有多项可选才提供 | 选作者本次亲自作出纠正的那条发言。来源唯一且已绑定时不用填。 |
| `statement` | 作者纠正分支必填对象 | 用 `quote` 选择一段能说明所指与条件的作者原话。相同原话出现多次时，`occurrence` 填从 1 开始的出现次序。 |
| `replacement_name` | 仅 `replace` 必填文本 | 从所选作者原话中原样取出新称呼。只填称呼，不填整句、动作或解释。 |
| `replacement_occurrence` | 新称呼在所选原话内重复时必填正整数 | 指明新称呼在该段作者原话里第几次出现，从 1 开始。 |
| `chapter_observation_ref` | 仅主创自纠时必填 | 选择同一章当前有效的读章结果。该页须同时包含原言行段和原称呼依据段。 |
| `correction` | 仅主创自纠时必填非空文本 | 说明实际上下文怎样推翻了先前的 AI 归属。自纠只可撤下，不能猜定替代人物。 |

作者纠正与主创自纠互斥。作者纠正使用 `statement`，选择 `replace` 时才提供新称呼。自纠只提供 `target_ref`、`operation=retract`、`chapter_observation_ref` 和 `correction`。由 Application 将 `target_ref` 绑定到 09 的真实观察及同版完整出处。无法唯一绑定时重新查阅，不省去底层核对。作者原话引用仍按[当前输入取证](../../../apps/novel_application/lib/novel_application/author_input.ex#L80-L143)核对。技术字节区间由应用处理。

**结果解释**

> 按回执说明这一处归属已撤下、已恢复、已改指或未改变。撤下没有确认其他人。改指时分别说明原文的称呼与作者指出的人。不能说正文已经换了名字，也不能把这一次的解释推广到其他章节。

三个独立例子。前两例已分别绑定当前作者发言，第三例为主创查证后自行撤下自己整理的错误。它们不构成同一记录的连续操作。

```json
{"target_ref":"E3","operation":"retract","statement":{"quote":"这里关门的不是阿禾。"}}
```

```json
{"target_ref":"E7","operation":"replace","statement":{"quote":"后院关门的是她妹妹阿青。"},"replacement_name":"阿青"}
```

```json
{"target_ref":"E9","operation":"retract","chapter_observation_ref":"O3","correction":"原文上一段已经写明阿禾离开了后院，关门这段也没有指明是阿禾。"}
```

### 18.7 共用指令与结果边界

**全部六项共用的范围与失败提示。** 按 [§16.8](#outline-scope) 由应用落实。

> 只使用本书、本次实际提供且仍然有效的对象和来源。分清作者原话、正式档案、书中原文、AI 整理和新构想。根据实际回执说明结果。目标不明先查证，版本已变先重读。未办成就说明还缺什么，结果未知先核实原记录。不要凭同名、时间先后或上次用过的编号替换目标。

**10、11、12 共用的取材与交付提示。**

> 一次交一份提案。只在 `used_materials` 中列出真正影响这份稿的有效材料。独立构思且未采用已有材料时填 `[]`。不要编造引用。依据已有正文提炼时先读相关原文。需要原样保存作者文字时走原文保真入口。
>
> `delivered` 表示已交稿，`reused` 表示沿用已有原件，`no_change` 表示没有产生新变更。三者都不证明已经正式写入。作者只想看稿就交稿。确需确认时针对原件办理，已有明确决定时不重复询问。

**引用的含义。** 示例中的 `Ch7` 是章节，`C3` 是人物，`R2` 是可替换的世界规则，`M1` 等是可取材的短引用，`O1` 是一次真实读章结果，`t3` 是该页中的正文段，`E3` 是一处既有归属。这里只演示形状，不按前缀或数字推断身份。应用在当前作品、会话、请求及可用来源内核定实际身份和版本。读到一条档案、允许拿它作材料和允许改变它分别核定。引用不能扩大已有权利。

**Application 的结果适配。** 09 继续沿用[实际资料分页与版本](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L437-L461)及 §17.5。10–12 沿用[动态取材选择](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L25-L89)和 [VS-04 统一交付与问答](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)。交付的是具体原件，题内合法效果、确认与事务回读按 §14 和 §16.7 保留。13–14 会改变整理记录，须核实实际提交及有效状态，不能把请求被受理当成已改变正式档案。13 与后台 `submit_review` 共用原文选段依据，权限各自独立。

| 仅在实际命中时提供 | 拟发给模型的结果说明 |
|---|---|
| 09 无小传 | 已有这个人物的身份和作者取舍，尚无正式小传。请查本书当前的作者决定，不要另建同名人物。 |
| 09 归属纠正 | `source_name` 是原文里的称呼，`author_correction` 是作者对这一处的纠正。不能据此推断全书别名。 |
| 09 范围不足 | 只查到了当前档案，无法据此判断这条规则在所问章节是否已经生效。 |
| 10 同名未分清 | 未交人物稿。请核对同名人物的身份和作者设定。不要改用新建。 |
| 11 旧规则已变化 | 没有形成替换稿。请读回同一规则的当前版本，核对作者仍要更改的内容。 |
| 12 只得到传闻 | 原文能证明人物这样说过。尚无依据确认他说的事确实发生。 |
| 13 名称依据不足 | 这一处尚未整理。请核对同一页上能说明所指的完整文字段，不能仅凭相邻就认定人物。 |
| 14 已有新归属 | 当前已有另一项有效归属。若作者再次改口，请针对当前归属办理，不要恢复两项相互冲突的记录。 |

### 18.8 待审差异与已有证据

- **09 保留原读口。** 现有角色资料、规则和剧情记录按类别分页，人物经历支持按章定点。在未提供可靠适用窗口前，只报告已有依据和缺口。指定旧章的适用性沿 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)核实。作品档案、作者有效决定、聊天原文和正式书稿各有入口，不能相互冒充。
- **10 保留身份和局部修改语义。** 由 Application 将目标引用解析到现有 `profile_for` 或带真实来源和版本的 `revision`。同名不归并。新增与首次补传有姓名要求，修改时省略的字段不动，只有明确要求且实际允许清除时，`role`、`summary`、`narrative_role` 可给 `null`，`aliases` 可给空数组。角色取值沿用 [NarrativeRole](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L9-L10)。履行明确的原样登记要求仍走 26。独立人物决定归 20–21。
- **11 与 12 沿用同一套设定存储和采纳事务。** 现有[五类领域定义](../../../apps/novel_domain/lib/novel_domain/world_setting.ex)不变，模型只看到各自的类别。规则和剧情资料仍按[已有全书范围](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267-L292)处理。11 的 `replacement` 由应用恢复已读对象、当前版本和替代关系，只对全书世界规则开放。沿原[提案核对](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1594-L1648)和[正式生效事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881-L1953)核实。没有新增局部范围、风格覆盖、剧情替换或自动回收伏笔的写入权。
- **13 与 14 不合并。** 前者整理当前正文中的确切言行，后者纠正先前形成的归属。14 需要现行记录的实际出处和对应权限。已被作者否定的不能由主创恢复。作者明确指定的新称呼可不在正文中，但必须能从真实纠正原话取出。结果只影响原处。重复选段、版本变化、正文已删除和迟到的后台整理按 [ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md) 和 [B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) 处理。
- **实发与设计分开。** 以 `ec018703` 的代码及本机 12 月 24–27 日调用日志前 54、911、533、61 行为只读样本。1,474 次正常响应的主创请求提供现有的 `read_archive`、`propose_character`、`propose_world_setting`、`record_character_passage`、`correct_character_passage`。其中 26 日第 37 行到 27 日第 61 行共 531 次主创请求，四个类别的主动读取分别为人物 10 次、人物经历 4 次、规则 4 次、伏笔和剧情事实 2 次。第 39 章入书后，26 日第 481–483 行出现人物经历整理，后继请求中可见两项成功、一项未整理。未观察到本批模型调用设定提案或局部归属纠正。既有专项记录和此处观察分开，不能把新工具当成已经实发。
- **后续验证。** 将同一条“倒走的钟”分别作为台词、人物经历、世界设定、剧情事实与未解伏笔核对。复用 [VS-00G 人物查阅](../../../tasks/slices/VS-00G-fact-inventory-run.md#从人物页查回书稿)和 [B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) 的同名人物、无小传、手改、作者明确纠正、跨会话及新旧版本样例。核对实际模型请求、可用引用、执行回执、真实作品变化和后继取材，尤其要看作者是否被迫反复澄清。未授权实施或新增验收资源。

<a id="character-tool-boundaries"></a>

### 18.9 六个人物模型定稿后，人物工具怎样分工（2026-12-27）

本节承接[长期资料](../domain/35-character-profile.md)、[人物经历](../domain/36-character-experiences.md)、[人物关系](../domain/37-character-relationships.md)、[动态状态](../domain/38-character-dynamic-state.md)、[认知与信息差](../domain/39-character-knowledge-and-information-gaps.md)和[成长与弧光](../domain/40-character-growth-and-arcs.md)。作者已确定 09A–09F 分别提供六项查阅，不增综合场景查阅。[六项查阅](#character-read-instructions)、[10A、10B](#character-proposal-instructions)、[10C-1 至 10C-3](#relationship-proposal-instructions)及[人物经历整理与纠正](#character-passage-instructions)的完整指令、参数和结果解释均已定稿。尚未替换实发工具，未授权开发。

**先看创作结果。** 作者问“写到这里，许澄会不会向弟弟借钱”，主创需要自己理解人、核对情境并决定写法。查人、读一段言行、纠正某处指代、拟新人物和替作者更新正式作品，会带来完全不同的结果。按结果和权限划分，避免每个模型都配一套增删改查，也避免让一个泛用工具要求模型用多个参数猜操作。

#### 18.9.1 设计、实现和这次建议分别指什么

| 层次 | 实际范围 |
|---|---|
| 已定目标与原则 | [主创职责](VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)要求写好当前场景并统筹全书。按[四项原则](#authoring-tool-design)面向创作意图、减少误用、保持单一职责、由 Application 统一提供并核准真实身份和边界。第一组、第二组和[统一续读](#model-tool-cursor)沿用定稿 |
| 实际代码 | 核查基线 `6a6d93ef`。[AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L65) 提供 `read_archive` 等原生工具。人物主要依靠 `characters`、`character_passages`、`propose_character`、`record_character_passage`、`correct_character_passage`。作者决定、正文、交付原件和规划各有独立入口 |
| §18.0–18.8 原审阅稿 | 09 一次读四类档案中的一类，10 用一个人物提案入口，13 选段，14 处理一处归属的不同授权。11、12 另管规则和剧情资料。原稿只供对照。人物部分以 §18.10–18.13 定稿为准，余下的职责划分见 §18.14 |
| 设计进度 | 6 项查阅、5 项人物提案、4 项整理及纠正均已定稿。按 §18.9.8，8 项可以从现役能力划分，7 项涉及新增的业务效果或查询条件。能力可复用不等于接口已存在，前提不足时不向模型宣称可用 |

**真实调用样本。** 本机 2026-12-27 主创调用日志第 1–449 行中，按实际提供的工具区分 416 次前台请求和 33 次后台请求。前台 48 次 `read_archive` 调用中，7 次查人物、1 次按章查人物经历。第 50–52 行同一运行中先查决定、暂缓与人物，再读章和经历，后继请求实际收到 8 份五字段人物档案及一章的整理条目。样本说明入口和材料回流存在，不能用次数判断某项能力可删，也不能由此推断拆分必然降低误用率。

#### 18.9.2 原编号如何调整

| 原稿 | 人物工具的分工 | 应保留的边界 |
|---|---|---|
| 09 `read_story_knowledge` | 人物名单和小传分给 09A、09B，原有选段归 09C。09D–09F 是有条件增加的关系、状态和信息差查证 | 非人物部分的分工见[§18.14](#other-knowledge-tool-boundaries)。采用新分工时，旧 09 不再是另一套人物入口 |
| 10 `propose_character` | 10A 另创新人，10B 只给已知人物交资料稿。10C 按方案 B 拆为建立、纠正、演变三项关系提案 | 新建身份和沿用既有人物的后果不同。给同一人首次补传或修订，应用按真实目标和已读版本收窄，避免模型自行猜模式 |
| 11 `propose_rule`、12 `propose_plot_note` | 原稿由 11 管规则、风格与创作约束，12 管剧情事实与伏笔。确认后的分工见[§18.14](#other-knowledge-tool-boundaries) | 故事发生过某件事、某人说过这件事、某人相信它、作者要稍后才揭开，不能合成同一次写入 |
| 13 `record_character_passage` | 保留，一次留下一处来自有效正文的言行 | 不升级为任意事件录入器。一次查证不强制整理，人物无需先有小传 |
| 14 `correct_character_passage` | 原归属纠正区分主创自纠 14A 与执行作者局部意见 14B。另将只改 AI 概括的缺口单列为 14C | 不混用作者原话和模型解释。新增记录不能用来绕过已有的纠正 |
| 后台 `submit_review` | 继续只处理指定对象和当页材料，复用正式正文的选段与版本核对 | 不出现在主创工具目录，不另发主创工具，不跨页替作者补关系、状态、知情名单、弧光结论 |

**数量口径。** 第三组共 32 项职责。原 29 项加[写作要求修订](#writing-requirement-revision)、[关键剧情事实修订](#plot-fact-revision)、[伏笔与悬念修订](#foreshadowing-revision)，共 32 项指令定稿。[三项正式资料修订](#formal-entry-revision-scope)分工已定。原 29 项含人物 15 项、世界规则 3 项、写作要求 3 项、剧情事实与伏笔 4 项、[时间关系整理](#time-relation-instructions) 1 项及[时间关系纠正](#time-correction-instructions) 3 项。旧名与新名不得为同一效果并列提供。实际请求按能力、权限和真实前置条件列出可用项，不按猜测的创作意图删选项。

#### 18.9.3 六项只读能力（完整指令见 §18.10 定稿）

“已有基础”表示可从现有应用入口拆出。有些细化结果仍需补齐。“新增条件”表示尚不能从现行接口直接提供这种结果。没有可靠目标、时点或实际来源时，返回可核实的有限材料和明确缺口，不能通过生成一份看似完整的结论补齐。

| 已定工具 | 何时选择 | 一次返回的业务结果 | 明确边界与现状 |
|---|---|---|---|
| 09A `find_characters` 找人 | 需要浏览人物、按称呼找人或区分同名。已经有可用人物引用可跳过 | 本书可辨认的名单、必要辨识线索与可选引用，区分已有正式档、已有身份尚无小传、仅有原文线索 | 已有基础。复用[人物目录](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L394)。原文线索由 06、07 回查。字样命中不给正式身份、修订权或合并权 |
| 09B `read_character_profile` 读长期资料 | 已认准一个人，想知道其长期身份、动机、声口、已定小传或指定方面 | 这一人的相应长期资料、当前版本、正式原文与 AI 整理的区别，提供相关取舍与出处入口 | 已有基础为[五项业务字段](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)及无小传身份。35 的分项只有在能准确取得时才单列。藏在小传里的内容保留原段。决定条件和原话沿 20，临时伤势沿 09E |
| 09C `read_character_experiences` 查经历和言行 | 问某次发生过什么、最后一次何时有依据、某处是谁说的，或要定位待纠正的记录 | 现有经历、对应原句或可回查出处、原称、局部纠正、已撤下归属和已查范围。共同事件下各人的参与和获知分别展示 | 已有基础为[全书或指定章查选段](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L341)。按人、共同经历、跨章合看只沿已验证关联。无法按人查全就说清楚，不能把同名线索认作本人。正式取材和改稿仍按 07 及真实材料资格 |
| 09D `read_character_relationships` 查关系 | 问一人和哪些人有关，或两人在某一阶段是什么关系 | 同一组有出处的关系资料，可从任一方查，区分名分、作用范围、各方态度、公开说法和关键转折。缺依据的部分保留未知 | 新增条件。须按[B99](../../../tasks/slices/B99-character-and-faction-views.md)核实双方、关系来源和适用阶段。只列可核对的记录与出处，不从共现认亲、定盟或打信任分。查某一次对话归 09C，问某人是否已知身世归 09F |
| 09E `read_character_state` 查当时处境 | 已有写作位置，问交接前后拿着什么、伤势如何、人在何处、约定与能力限制如何影响行动 | 对一个明确人物、指定时点和相关状态问题，给出直接依据、条件成立时可推出的结果、最后有据的情况、冲突或缺口 | 新增条件。沿[B54](../../../tasks/slices/B54-continuity-time-and-state/basis.md#L33)和[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)。可先给已知约束，不能把最后出现、计划抵达或已过若干日当成现状。时长运算归 15，关系和知情指向 09D、09F |
| 09F `read_information_gap` 查消息来路与信息差 | 围绕一件具体消息，问某人当时知道哪一部分、从何得知，或同场人和读者所见有何差异 | 按同一条消息并列有效真相或留白、有关人物的接触与说法、读者实际看到的原段、已核的揭示限制和仍未知部分 | 新增条件。需要可区分的消息、实际获知依据、故事时点与叙述位置。可以只问一人，不要求枚举所有人物。原文呈现、人物采信、主创看到后文与真实读者理解分别处理。谁在撒谎、戏该怎样写由主创判断 |

**一次查清与职责单一。** 09D 从一个人看关系网、限定另一人看同一组关系，都在查相同关系资料。09F 比较多名角色和读者是为了弄清同一件事在目标位置如何分布。它们可以附带来源与有效约束，沿原权威材料返回。需要核对独立作者决定的原话、历史、撤回或暂缓时用 20。查阅既不新增整理，也不自动切换正在写的章或版本。

#### 18.9.4 五项提案能力

提案的直接结果都是一份可审阅、可继续修订的交付稿。采用、舍弃、更新长期决定和修改正式正文分别核对。作者已说定的内容直接沿用，不因补传而重复让作者选择。作者只想讨论人物时可以直接作答。 [10A、10B](#character-proposal-instructions)和[10C 三项](#relationship-proposal-instructions)均已定稿。

| 定稿工具 | 何时选择 | 一次交付什么 | 明确边界与现状 |
|---|---|---|---|
| 10A `propose_new_character` 另创新人 | 创作意图是增加一个独立人物 | 一个新人物的资料稿。可只有稳定称呼和本次有意义的内容，可与同名旧人并存 | 已有基础，对应现行 `profile_for=new`。没有找到、读不到、没有小传、旧版失效都不能自动转成另创新人。交付不能直接宣称已建档 |
| 10B `propose_existing_character_profile` 给已有的人拟资料 | 已经有稳定身份，想补第一份小传，或修改长期资料、已定小传 | 沿用同一人的一份补传稿或修订稿。明确哪些改变、哪些保留，保留作者亲写内容与留白 | 已有基础，对应[首次补传与修订](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L52)。无小传时核实际采用且能确定身份的有效决定。已有档案时核读当前版本与原值。只改一项不重交无关字段。不能顺手改另一人、关系、正文或作者决定 |
| 10C-1 `propose_new_relationship` 建立一层关系 | 两个已有身份的人物需要一项独立的新关系记录 | 双方角色、成立依据或新构想和适用范围 | 同一对人物可以有多层关系。不能从一次互动直接认定名分，也不能因读不到旧档而重建 |
| 10C-2 `propose_relationship_correction` 纠正原认定 | 原记录对当时的事实写错了，或作者要追溯改定 | 对准原有错项的改正或撤下误认稿 | 不虚构故事中的变化，不顺带改正文。仅误解原文时直接纠正解读 |
| 10C-3 `propose_relationship_change` 提议阶段变化 | 原关系在当时成立，此后改变或结束 | 改变前后、时间分界和保留的历史 | 只处理选定关系的这一次转折。单纯揭示、改口或原文归属纠正各有原入口 |

**为何 10B 可以同时承接补传和修订。** 关键选择是作者要另创一个人，还是继续给已知的人写资料。对后者，应用能从同一目标和已读版本确定有无正式小传，只提供当前成立的操作与必要依据。明确要改旧小传而找不到旧档，先核目标与来源。提交前目标版本或有无小传发生变化时，原操作不生效，重读后按原意重拟，不能悄悄换成首次补传、修订另一人或新建。

**资料粒度。** 35 的 30 项长期资料是可选的取用维度。已有取舍中的年龄改口归 21。若仅写在正式小传里，按当前能力仍须核读原文并提交保留其他文字的 `summary`。长期别名现为整表替换，不能把“加一个”误传成仅剩一个。拟议的局部增删须由 Application 依据已读同版内容生成准确变更并供核实。未来能独立查改的分项只提交所涉内容。明确要求原样登记作者文字时，走 26，不能让模型重写后冒称逐字保留。

#### 18.9.5 四项原文整理与纠正能力

以下操作会改变可供以后查阅的整理结果，成功以后即可回查。它们不改变已采纳正文、正式人物、正式关系或既有作者决定。[§18.13](#character-passage-instructions)列出四项工具的定稿原文。

| 定稿工具 | 一个明确结果 | 允许的来源、权限与限制 |
|---|---|---|
| 13 `record_character_passage` 留下一处言行 | 保存一个有原文依据的选段和简短描述 | 已有基础。使用[本次实际读到的正式章](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L10)。选完整言行段，代词需要同页名称依据时另选相应段，原文由应用复制。“他说会还”不能概括成“已经还”。不借新增选段绕过纠正 |
| 14A `retract_ai_attribution` 撤下 AI 误认 | 将一处由 AI 整理、没有相反作者判断的错误归属撤下 | 已有基础。必须有已读原归属和同版正式原文的实际依据，说明为何认错。无作者授权不能改指或恢复，不能借此否定另一个人的身份 |
| 14B `apply_author_attribution` 落实作者的单处归属纠正 | 按作者明确原话处理已有具体归属。只否定则撤下，明确指出另一人则改指，撤回原否定且无其他有效替代才恢复 | 已有基础。绑定当前实际作者输入、指定记录与原称。应用按记录现状只开放合法变化。已有替代时针对现行归属继续改。作者可指出正文未出现的名字，原文仍原样保留，不由此确认全书别名 |
| 14C `correct_character_passage_summary` 更正一处 AI 概括 | 在人物归属和原文均正确时，只纠正言行概括 | 新增条件。需能标识并单独修正当前 AI 概括、核原文和版本、保护作者纠正，见[经历模型中的缺口](../domain/36-character-experiences.md#L104)。不改作者原话、不补新情节。现有归属工具不能代做，未有入口时可据原文更正当次理解，不能声称档案已修改 |

14A 和 14B 所需权限不同。14B 的三种变化都在落实同一类作者局部裁决，由应用依当前明确来源和记录状态决定可选范围。禁止用主创自己的解释替代作者说法。若同时归错人和概括错误，先核作者改指的真实结果，再看是否仍有独立可改的 AI 概括，不能按旧记录直接改两次。

#### 18.9.6 六个人物模型由谁承接

| 已定稿的资料 | 第三组承担的业务 | 查证、判断和正式变更归属 |
|---|---|---|
| 35 长期资料 | 09A 辨人，09B 读长期资料，10A、10B 交人物稿 | 正文原句 07，作者取舍 20–21，原样登记 26，正式稿件决定 27。仅讨论人物直接回答 |
| 36 经历 | 09C 查原有选段与可靠关联，13 留出处，14A–C 精确纠错 | 同一事件可以从几个人看，保留各自接触方式。跨章同一性和因果由主创核原文。确需独立剧情事实才用 12，正式原章变更沿 18 与 27 |
| 37 关系 | 09D 查共享事实与双方视角，10C-1 建立、10C-2 纠正、10C-3 演变分别交稿 | 正文明确的拜师可以直接在续写中使用。单独更新关系须核作者选择与正式效果。称呼证据归 09C，关系背后的心理和相处方式由主创判断 |
| 38 动态状态 | 09E 围绕具体人物、目标时点和所问属性提供有效依据 | 05 定位，07 读原文，15 在条件明确时比较时间。变更沿实际来源修正，不能凭一句“更新状态”覆盖小传或全部历史 |
| 39 认知与信息差 | 09F 围绕一条消息查各方同一位置上的依据 | 01、03A–C、04 负责揭示设计，20–21 负责独立的作者限制。真假、误信、试探、读者可能的理解由主创判断并写入 17、18 的适当稿件 |
| 40 成长与弧光 | 由 09B–F 按变化问题提供既有材料、选择、后果和可查反例。观察与推断各有来源 | 01、03A–C、04 管计划，第四组统筹和审读，17、18 写出下一次选择。没有独立成长资料时可从正文开始。计划、正式表现、目前能支持的判断分开 |

**保留成长审读能力。** “张小葵现在敢不敢独立决定”要查处境、选择余地和可比经历。[第 37、46、48 章对照](../notes/2026-12-27-character-growth-and-arcs.md#L66)能支撑从提出建议到当面阻止同伴的阶段判断，不能凭一次行动把“完全独立”写入档案。现阶段不另设 `set_character_growth`、`score_character_arc` 或固定百分比。若以后已有可独立读取的成长问题、阶段规划与证据关联，且反复查找确实遗漏同一条线，再核定是否需要单独的成长依据查询。未来自动判断人物成长、伏笔兑现、质量、下一章任务、方向、时间线及逐章要素检查仍归 [B56 等既有职责](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)。

**不设通用事实写入口。** 现阶段不向主创提供直接设置某时点状态、指定谁已知、批量重置人物记忆、合并或删除正式人物、自动认定人物成长的操作。状态或认知有误先问错在原文、作者取舍、局部归属、AI 概括还是主创自己的解释。仅解释错误时直接更正回答。只有一次试写的写法随稿处理。未确定的真相继续留白。同名或误合的正式身份问题仍归 [B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md)与既有作者维护范围，局部改指不取得合并权限。

#### 18.9.7 组间选择和应用责任

| 真实委托或动作 | 首选职责 | 不应连带产生的结果 |
|---|---|---|
| “书里还有谁被叫过韩叔叔？” | 06 查原文字样，07 核实际称呼与所指。查正式目录才用 09A | 不因叫法增加别名、改姓、认亲或改小传 |
| “许澄当时说了什么？她对弟弟一向怎么说话？” | 具体原话用 07，已有选段用 09C 定位。长期声口用 09B，针对弟弟的相处证据可查 09D | 不把一次客气或生气改成永久性格 |
| “改成开篇三十六岁，寄信那件事照旧。” | 若是明确调整后续取舍，20 定位原决定、21 只改有关项。若要求把小传文字改给作者看则用 10B | 调整作者决定不自动改小传或旧章。交一份小传稿也不另记一次作者决定 |
| “原文里明明说的是另一个人。” | 指向一条已整理记录且有作者依据时用 14B。若说的是当前稿写错人，则 25 或 07 读准版本后由 18 修订 | 不把原文改错和整理归错当作同一件事 |
| “两人从来没结盟”和“这一章以后解盟” | 先查依据和时点。若只纠正误读直接改判断。作者独立决定用 21。确需交关系稿时，前者用 10C-2，后者用 10C-3，再按授权处置 | 纠正错误不虚构解盟事件，终止联盟不删除以前的合作，也不自动重写前文 |
| “弟弟在开门前能取到钥匙吗？他知道钥匙在哪吗？” | 前者查 09E 的实际存放和限制，后者查 09F 的获知途径。缺少出处时回 06、07 查交接和实际言行 | 钥匙在桌上不能自动让弟弟知道，也不能证明他能拿到 |
| “这场先别让读者猜透。” | 只针对眼前稿的反馈归 18。明确影响后续的限制归 21。作者明确留待以后决定归 22 | 不把局部删改扩大为全书真相、永久禁写或额外待办 |
| “他这次开口太突然，保留那张借据。” | 查 09B、09C 和相应原段，结合 20 与 01 判断动因。作者委托修改时读准原件用 18，只要分析时直接说明 | 不用修改小传来证明稿子合理，不替作者填上明确留白的真实动机 |

**其他组边界。** 08 只读当前会话的历史消息。跨会话查本书已交付原件和手改归 25，作者长期取舍归 20。04 是内部工作设计，19 只改目录结构。15 的日常时间推算[归应用](#time-tool-boundary)，16 的来历回查[沿原件提供](#source-tool-boundary)，均不代主创裁定文学意义。需要作者作新选择归 23，已有问题的处理归 24。正式采用或舍弃归 27，界面已办的效果查回执，不能重复执行。作者直接维护作品保留 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md) 的独立入口。

**四项原则的实际约束。**

1. **按创作意图。** 能唯一确定的人物、目标章场、当前底稿和已有条件由应用接续。作者说出人物名，不要求他提供编号。模型已有足够依据时可以直接写或解释，不强制“先查人再读档再逐类查看”。
2. **降低误用。** 目标不唯一时返回可供区分的真实线索。人物、章位、原段归属、可用材料、稿件、作者决定分别给出不同用途的短引用。只列当前合法的选择与字段，缺材料时给出可查路径。查询成功不等于查全，结果空不证明书中没有该人或事件。清空和未改分别处理。失败说明未办成什么，结果未知先查原记录。
3. **单一职责。** 只读工具没有隐式整理或写入。提案只交稿。原文整理和局部纠正会改变整理记录，须给真实效果回执。若同一句同时要求改局部归属、保存独立设定和修正文，各按真实指向和授权办理，保留未受影响的部分。仅需引用一次已办效果时不再复制成另一条事实。
4. **由 Application 统一提供、隔离并核对。** 复用 [AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L47)、[SessionHistory](../../../apps/novel_application/lib/novel_application/session_history.ex) 和实际材料来源。应用核本书、本次会话、当前委托、实际目标、有效版本与授权。模型不能填作品号或会话号来切换范围，不抄哈希或计算字节位置。同书正式事实可复用，会话内试写、暂用条件、授权各守原范围。读到、可取材、可改动分开核实。读到后文不改变当前写作位置或赋予早期人物知情。

**续读和证据。** [§17.5](#model-tool-cursor) 沿用到所有分页查询。续读只向原工具传 `cursor`，不同人物、问题、章节、版本或时间范围不能混页。应用适配现有分页并核对实际覆盖。多源结果保留各自的对象、版本、出处和限制。可见的整理不是自动有资格进入 `used_materials` 的新材料种类，继续依[现行材料资格](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437)和实际提供的可用短引用。仅导航到原文时要回查必要段落，不让模型猜材料号。改稿后按[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据)重核依赖，保留仍成立的其他出处。

#### 18.9.8 哪些可以先复用，哪些需要新能力

| 层次 | 入口 | 使用前提与暂时的可行路径 |
|---|---|---|
| 从现有行为拆出 8 项 | 09A、09B、09C、10A、10B、13、14A、14B | 人物目录、档案与原段、人物提案和单处纠正已有来源。[选段限制](../adr/ADR-0040-character-passages-and-drafts.md#L72)、[实际纠正权限](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L238)和[采用事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1823)继续有效。按人完整归集经历、分项独立改写等扩展不能由改名获得 |
| 一项整理缺口 | 14C | 能准确找到可修改的 AI 概括，并核实同版依据、作者纠正与更正效果后才能提供。当前先回读原文并更正此次回答 |
| 四项关系能力 | 09D、10C-1 至 10C-3 | 09D 要能从双方查到同一份有据关系资料。三项关系提案另需可核定的提案与正式处置路径。先查现有决定、经历和原文，能回答就直接回答，不用两份小传或任意剧情提案代办关系改动 |
| 两项时点查证能力 | 09E、09F | 要能将目标情境、已知材料与对应变化真实关联，明确哪些已经核实、哪些只是推断、哪些缺证。先复用现有章位、原文、规划、取舍与时间分析。不为了暴露工具名另启隐藏模型判断，不用“没有查询结果”替代“此人没有”或“此人不知” |

**工具增加也有成本。** 若同一批实际材料已经能准确回答问题，不要求再调用一次专门工具。模型面对的相近选项越多，越需要清晰的边界。找人结果可带本次合法的后续引用。若创作对象已有唯一身份，直接给相应取用路径。新能力至少要能带来更准确的定位、跨来源校对或独立纠正结果，只有换名或重复返回相同原文时不单设入口。

**用第 53 章检验。** [《挨近》的正式采用与观察记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4482)和本机 12 月 27 日调用第 226、229 行对应同一交付。原文中邻人称张小葵为“韩兄弟”，孩子称“韩叔叔”。下列是设计推演，不声称这些新工具已经运行。

- 想查谁这样叫他，06 定位、07 核对，已有整理可以从 09C 开始。确实要保留这处言行才用 13。无须更新小传或长期决定。
- 想查他是否正式改姓、与韩岳勋是否成婚，查 09B、相关取舍与有据的关系资料。仅凭叫法和他没有否认，两项都不能确认。
- 想写孩子面对他时该怎样称呼，沿人物经历、关系和认知依据选择写法。孩子的叫法不能变成所有邻人都知道其真实身份。
- 想评估一次出手相助是否代表成熟，核对练习、实际动作、限制与后果。可支持他愿意出手的读法，不能自动确认武功大成或整条弧光完成。

**本轮裁决范围。** 作者已确认六项查阅的划分（方案 B）、查询范围表达方式（方案 C）及[完整工具级指令](#character-read-instructions)。作者已确认[10A、10B 整体定稿](#character-proposal-instructions)与[10C 三项整体定稿](#relationship-proposal-instructions)，纠正可选一次独立转折。[13、14A–14C](#character-passage-instructions)的工具划分、具体指令、参数及结果解释均已定稿。以同名补传、改错人物和改错概括、早期知情与后文事实、仅本稿修改与全书更新等可混淆场景复核。后续核实模型实际选了哪个工具、依据是否进入请求、作用对象与范围、作者看到的回执和成稿表现。工具数量、取材次数和提示文字本身都不能证明错误率已下降。

<a id="character-read-instructions"></a>

### 18.10 第三组 · 六项人物资料查阅工具的完整指令（2026-12-27 定稿）

**工具划分已确认（方案 B）。** 09A–09F 分别承担[六种查阅目的](#character-tool-boundaries)，不增加通用人物查询或综合场景查询。原 09 不再与它们并列承接人物查阅。

**查询范围的表达方式已确认（方案 C）。** 需要区分资料范围时，提供少量、语义明确的业务分类。需要进一步定位时，允许用自然语言给出具体对象或线索。已经确定的人物、章节、时点和消息仍沿用应用提供的可靠引用。查找词只用于定位，不能作为事实依据或替代身份核对。

**六项工具如何应用方案 C。** 09A 用姓名或称呼找人，09B 用 `topics` 选长期资料的主题，09C 可在已有整理内按词句缩小范围，09D 用双方身份和可选时点限定关系，09E 用 `aspect` 选状态类别并可用 `query` 细化到“右肩”等具体内容，09F 查同一条消息时可选已有引用或给出查找线索。按各项职责提供必要参数，不要求每项都同时填写分类和文字。

**整体定稿。** 作者确认 09A–09F 的工具名称、能力用途、使用条件、操作方法、参数及枚举、结果解释、共用指令和按情况返回的提示按本版定稿。示例用于说明调用方式，实际引用仍由 Application 提供。其余知识职责及时间关系见[本组定稿索引](#knowledge-tool-instructions)。定稿不改变现行读写权限，实际可用范围见 §18.10.8。

**怎样形成模型实际看到的声明。** 沿用[四项原则](#authoring-tool-design)、[阅读与查证](#reading-tool-instructions)和[续读约定](#model-tool-cursor)。每项的「能力用途」「使用条件」「操作方法」「结果解释」四段引文依次组成 `description`，末尾只接一次下方共用指令。参数表的中列决定类型、可选范围及互斥条件，右列是相应参数的 `description`。只提供当次合法的工具、字段、选项与真实引用。结果如遇特定情况，另附 §18.10.7 对应的提示。标题、设计说明、工具序号、例子和代码链接均不随声明发送。

**六项共用指令全文**

> 只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 `cursor`。有下一页时向原工具只传 `cursor`，值取上页的 `next_cursor`。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。

**首选入口。** 没有规定的调用顺序。问“他是谁”先看所指是否已明，问“他有没有变”先看选用哪些已有材料能回答。一次委托可以用多个独立工具，也允许凭当前已取得的依据直接回答或创作。

| 已定工具 | 只解决的一个问题 | 最容易混淆的相邻问题 |
|---|---|---|
| 09A `find_characters` | 说的是哪一个人 | 查某个称呼在哪一章出现用正文检索 |
| 09B `read_character_profile` | 他长期是怎样的人 | 某一刻做过什么查经历，此刻能做什么查状态 |
| 09C `read_character_experiences` | 过去发生了什么、当时怎样参与 | 事件的影响是否延续到某一刻查状态 |
| 09D `read_character_relationships` | 他和谁有什么关系，何时因何改变 | 一方是否知道另一方的秘密查信息差 |
| 09E `read_character_state` | 这一刻他处于什么情况，有什么行动条件 | 有机会听见，不足以证明已知情 |
| 09F `read_information_gap` | 同一件事，各方实际接触到什么，读者看到什么 | 未来怎么揭示查规划，如何利用差异由主创决定 |

<a id="find-characters"></a>

#### 18.10.1 09A 查找人物 · `find_characters`

**能力用途**

> 在本书人物名单里找人，区分同名、别名、已有身份和仅见于原文的称呼，取得后续查阅可用的人物引用。

**使用条件**

> 要浏览名单、只有一个称呼或不确定指的是谁时使用。已经认准人物并有可用引用时，直接查所需资料。要找某个名字在正文哪里出现，用正文检索。

**操作方法**

> 浏览名单时不填查找词。找人时一次给一个姓名或称呼。遇到同名，结合身份、原话和相关章节辨认。仍有歧义就保留不同人选，不能按排列顺序、出现次数或同名直接认人。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `query` | 首次可选，非空字符串 | 填一个要找的姓名、别名或称呼。只在人物目录和已有称呼线索里查字样。省略时浏览名单。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`，继续同一份名单或同一查找。 |

**结果解释**

> `facts` 列出有身份的人物，`ref` 是可供选择的人物引用，`data` 给出辨认线索。`profile_state=unwritten` 表示已经有这个人，尚无正式小传。`clues` 只有原文称呼和出处，不能当作人物引用。没有命中时可换称呼查证，不能据此另建人物。

示例。首次浏览传 `{}`。按名字查找时从下面的调用开始，不必先列全书。

```json
{"query":"沈砚"}
```

<a id="read-character-profile"></a>

#### 18.10.2 09B 查阅人物长期资料 · `read_character_profile`

**能力用途**

> 查一位人物已有的长期设定、正式小传和有出处的整理。用来把握他是谁、一贯怎样想、怎样选择和说话。

**使用条件**

> 已认准人物，需要了解长期特点、核对现有人设或准备补写、修订资料时使用。查某次言行用人物经历，查当时的伤势和处境用动态状态。核对作者最新决定的原话、条件和改口记录时查作者决定。

**操作方法**

> 每次读一个人。只需要某些方面时选有关主题，需要看整体时省略主题。留意已定内容、整理意见和作者留白。正式修订前按实际修改范围读准当前版本，不能用局部摘录重写整份小传。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `character_ref` | 首次须确定一人，未明示绑定时必填非空引用 | 选本次已认准的人物引用。不要填姓名、言行记录或取材编号。 |
| `topics` | 首次可选，非空且不重复的枚举数组 | `identity` 身份与叙事定位，`background` 来历与辨识特征，`motives` 性格、欲望与目标，`values` 价值取舍与自我认识，`behavior` 行动、决策与观察习惯，`voice` 口吻与表达，`biography` 小传。只选需要的方面。省略时查该人已有的全部长期资料。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`，继续读同一人的同版资料和相同主题。 |

**结果解释**

> 看 `facts` 中这个人的 `data` 和出处。`summary` 是正式小传，`derived_summary` 是 AI 整理，`sections` 是实际取得的分项资料，分别按来源使用。`profile_state=unwritten` 仍可有作者设定。只有小传原文时就按原文理解，缺少分项不能推断人物没有这种特点。

示例。为一场父子谈话核对动机和口吻。假定这两项主题在本次均可选。

```json
{"character_ref":"C3","topics":["motives","voice"]}
```

<a id="read-character-experiences"></a>

#### 18.10.3 09C 查阅人物经历 · `read_character_experiences`

**能力用途**

> 查本书已有的人物经历、言行选段、共同事件和局部归属纠正，找到能回查的出处。可用来比较一个人在不同处境中的选择和后果。

**使用条件**

> 想知道发生过什么、谁亲历或听说过、两人上次怎样互动，或需要定位一条待纠正的整理时使用。只找原文用词可直接检索正文。要核实经过、说话人、因果或改稿底本，回读相应原章。

**操作方法**

> 按已知人物、具体章节或整理中的词句缩小范围。不限定条件时浏览本书已有整理。查共同经历时选两名不同人物。分开看亲历、目击、转述和仅被提及。问第一次或最近一次时，核对实际先后和已查范围，不能拿返回顺序代替故事时间。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `character_ref` | 首次可选，非空人物引用，仅在能按可靠关联查询时提供 | 限定到一名已认准的人物。只按章查时可省略。姓名字样不能代替身份。 |
| `with_character_ref` | 首次可选，非空人物引用，须已有第一人且两人不同 | 查两人的共同经历时选另一人。只取能核实双方与同一件事有关的材料，同章出现不足以证明共同参与。 |
| `chapter_ref` | 首次可选，非空正式章引用 | 只查这一章已有的经历整理。章节限制的是材料出处，不代表事情就在这一章的故事时点发生。 |
| `query` | 首次可选，非空字符串，仅在整理文字可检索时提供 | 填原称、原句或概括中可能出现的一个词句。只查已有整理，不能据此排除其他说法。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`，沿同一人物、出处和查找条件续读。 |

**结果解释**

> `facts` 按出处列出资料。`passages` 是仍有效的整理，`event` 是整理说明，`quote` 是言行原段，`anchor_quote` 是必要的称呼依据。改指后的 `name` 是现行归属，`source_name` 保留原称，`author_correction` 说明作者对该处的纠正，`rejected_attributions` 是已撤下的归属。选段的 `ref` 只指那一处归属。`event_source` 区分独立 AI 概括与作者原话；`summary_editable` 为该处在当前事实下是否可独立更正的判据，已撤下归属不可更正。没有记录只说明所查范围没有相应整理。尚无可靠正式身份关联时，仅提供当前可证的章位与字面资料查阅，不暴露无真实支持的人物筛选。

示例。按章节查一次，再举一例按两位已确认人物查共同经历。以下是两次独立首查。没有绑定人物、没有任何条件的 `{}` 仅浏览本书现有整理。

```json
{"chapter_ref":"Ch7"}
```

```json
{"character_ref":"C3","with_character_ref":"C8"}
```

<a id="read-character-relationships"></a>

#### 18.10.4 09D 查阅人物关系 · `read_character_relationships`

**能力用途**

> 查一个人与哪些人有关系，或两个人之间有哪些关系、各自怎样看待对方、经历过哪些关键转折。可以限定到故事中的某一刻。

**使用条件**

> 需要核对身份名分、关系方向、合作条件、称呼分寸或关系变化时使用。要核实某次互动查人物经历或原章。要查一方是否知道某个秘密，用信息差查阅。

**操作方法**

> 从一个已认准的人物查起。只关心两人时再选对方。查过去的相处方式时选当时的位置。逐层看哪些关系成立、对谁有效、何时改变。把双方态度、对外说法和旁人猜测分开，不因同场、称呼或一次相助就认定关系。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `character_ref` | 首次须确定一人，未明示绑定时必填非空引用 | 选要查的人物。只选一人时，查此人已有的各段关系。 |
| `with_character_ref` | 首次可选，另一名人物的非空引用 | 只查两人之间的关系时选择另一人。两人必须不同，不必再颠倒顺序查一次。 |
| `at_ref` | 首次可选，非空故事时点引用 | 只看某一刻时，选本次提供且标明事件前后或场景位置的时点。不限定时查已有关系和转折，不把所有阶段当成同时成立。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`，继续同一组人物和时点范围的关系资料。 |

**结果解释**

> `facts` 中的 `relations` 给出有依据的关系、双方角色和适用范围，`perspectives` 按人列出说法与态度，`public_accounts` 是对外说法，`turning_points` 是变化的有关出处。一个人信任对方不代表对方也信任他。某段关系结束不抹去过去，也不解除其他关系。没有证实的部分保留未知。

示例。只查 C3 与 C8 在公开决裂前的关系。若浏览 C3 的全部已有关系，首次只传 `character_ref`。

```json
{"character_ref":"C3","with_character_ref":"C8","at_ref":"At5"}
```

<a id="read-character-state"></a>

#### 18.10.5 09E 查阅人物动态状态 · `read_character_state`

**能力用途**

> 查一个人在指定故事时点的处境、资源、行动进度和限制。用来核对他当时在哪里、手里有什么、能否完成眼前的行动。

**使用条件**

> 续写、回改或核对动作时，某项状态会影响写法才查。长期本领查人物资料，如何受伤或交接查人物经历，关系查人物关系，谁知情查信息差。只计算两个事件相隔多久时用故事时间分析。

**操作方法**

> 一次查一个人在一个时点的一类状态。先分清动作之前和之后，再看有效的变化、限制和中间有没有缺口。不要把打算出发写成已经抵达，把物品归谁所有写成正在谁手里，或凭经过几天就认定伤已痊愈。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `character_ref` | 首次须确定一人，未明示绑定时必填非空引用 | 选要核对处境的人物，不能用物品、地点或另一人的引用代替。 |
| `at_ref` | 首次须确定一个故事时点，未明示绑定时必填非空引用 | 选要写或核对的那一刻，注意事件前后。不能用最后一章、最近一次提及或刚读过的位置代替。 |
| `aspect` | 首次必填，单个枚举值 | `location` 位置、行程、在场与感知条件，`body` 生死、身体、伤势与外观，`ability` 能力及施展限制，`possession` 物品归属、持有与取用，`resources` 钱物、补给与外援，`identity` 身份、伪装与权限，`safety` 行动自由与威胁，`commitment` 约定、责任与期限，`action` 目标、决定与实际进度，`emotion` 情绪、注意力与戒备。只选当前要核实的一类。 |
| `query` | 首次可选，非空字符串 | 这一类里只查某个对象或条件时，填一个有辨识度的词句，如“库房钥匙”或“右肩”。不要把想得到的结论填进来。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`，继续同一人物、时点和状态问题。 |

**结果解释**

> `supported` 是在所问时点有依据的情况，`conditional` 只在列明的条件成立时可用，`last_known` 只说明上一次能确认什么。`conflicts` 列出相冲突的依据，`unknown` 说明缺口。先查影响写法的缺口。普通衔接可在委托内写成新动作，不能声称前文早已发生。

示例。At9 指第四日早晨、许澄开库房门之前。最后有据的交接是第三日弟弟收下钥匙，仅凭这一处不能确定第四日开门前钥匙在哪里。

```json
{"character_ref":"C1","at_ref":"At9","aspect":"possession","query":"库房钥匙"}
```

<a id="read-information-gap"></a>

#### 18.10.6 09F 查阅人物认知与信息差 · `read_information_gap`

**能力用途**

> 围绕一件具体消息，查已有真相或留白、有关人物各自接触和理解到哪一步、读者读到某处能看见什么，以及已有的揭示限制。可以只查人物、只查读者，或把两边放在一起比较。

**使用条件**

> 人物的一句话、一个行动或本场的悬念取决于谁知道什么时使用。只想找一句话先查原文。核对以后准备怎么揭示时查正式规划，核对作者要求的原话和范围时查作者决定。

**操作方法**

> 每次只查一件事，区分知道事情发生、知道细节和知道原因。查人物选实际所问的人和故事时点，查读者选正文读到的位置。至少查一方，比较两边时分别给出位置。倒叙和预叙中，两个位置可能不同。主创可以回看后文，不要让早期人物因此提前知道，也不要让旁白提前说破。

**参数**

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `information_ref` | 首次与 `query` 二选一，非空消息引用 | 已经有标明具体内容的消息引用时，选要核实的那一项。不要用人物编号、聊天消息编号或取材编号代替。 |
| `query` | 首次与 `information_ref` 二选一，非空字符串 | 还没有消息引用时，给出一条具体线索，如“镯子的典当金额”。查找词只用于定位，不能当作事实依据。 |
| `character_refs` | 查人物时须确定，非空且不重复的人物引用数组 | 只选与本题有关的人。查一人也用数组。只查读者时省略。 |
| `at_ref` | 查人物时须确定一个非空故事时点引用，与 `character_refs` 配对 | 选这些人处在故事里的哪一刻，注意是获知之前还是之后。要比较两个时点，分别查询。 |
| `reader_at_ref` | 查读者时须确定一个非空阅读位置引用 | 选读者实际读到哪里为止。只查人物时省略。即使是同一章，也要分清读者已经看到的段落和人物经历的时点。 |
| `cursor` | 仅续读，非空字符串 | 只传上页的 `next_cursor`，继续同一消息和同一组视角。换消息、人物或位置时重新查。 |

首次至少选一方。查人物须同时确定人物和故事时点，查读者须确定阅读位置。应用已明确绑定的值不要求重填。三种首查的范围及其组合由 Application 在本次合法参数中表达。

**结果解释**

> 若有多个候选消息，先按内容和出处辨认，再用返回的 `information_ref` 精确查询。`truth` 是有依据的事实、争议或留白，`characters` 分人给出获知途径、时点、内容和已有说法，`reader` 是正文实际呈现的线索，`limits` 是仍有效的揭示要求，`plans` 是尚需对照正文的安排。听说不等于亲见，人物说法未必是真相，读者看过线索也未必猜中。缺少获知依据时保留未知。根据这些差异决定人物怎样说、怎样做，以及给读者留下什么。

示例。假设 C2 是弟弟，At4 是他第四章听到传闻之后，Read4 是读者刚读完这段的位置，I6 指“镯子的典当金额”。第一例只查人物，第二例只查读者，第三例比较两边。三个示例相互独立。

```json
{"query":"镯子的典当金额","character_refs":["C2"],"at_ref":"At4"}
```

```json
{"information_ref":"I6","reader_at_ref":"Read4"}
```

```json
{"information_ref":"I6","character_refs":["C2"],"at_ref":"At4","reader_at_ref":"Read4"}
```

**六项统一续读示例。** 以下调用只适用于原工具确实返回 `next_cursor` 为 K2 的情况。

```json
{"cursor":"K2"}
```

#### 18.10.7 共用结果、定位与应用责任

**仅随实际结果发送的补充说明。** 右列为命中相应情况时发给模型的完整提示，实际范围、对象、版本和重查入口由结果数据提供。没有命中就不附加，不把这些提示全量重复到六项说明里。

| 结果情况 | 发给模型的提示 |
|---|---|
| 同名或消息有多种解释 | 这里有多个可能对象。先按返回的身份线索或出处分清所指。不能用第一条代替作者所指。 |
| 只有称呼线索 | 目前只有书中的称呼和位置。需要辨认时回读原段，不能把称呼当成正式身份或长期别名。 |
| 只有已定设定 | 人物身份已经存在，尚无正式小传。沿该人物查有关作者决定，不能因为缺小传就另创新人。 |
| 只有小传全文 | 所问方面还没有独立资料。当前返回的是小传原文，只按原文能够支持的内容判断。 |
| 只有一处归属纠正 | 作者更正的是这一次归属。原文中的称呼仍然保留，不把纠正扩大到其他地方。 |
| 资料只查到一部分 | 只使用已经返回的范围。分片要按同一对象和版本核对 `part_index` 与 `part_count`，读齐前不能当作完整条目。 |
| 未能确定作用位置 | 还不能确定要查的那一刻。先核对目标章节、具体动作或所指稿件，不能默认使用最近读过的位置。 |
| 条件不足或依据冲突 | 分开说明已确认的情况、成立条件和仍有分歧的出处。不能把未知当作否定，也不能只按记录新旧替人物选择答案。 |
| 未找到相应记录 | 本次范围未找到相应记录。核对实际经过可以继续查有关原文。 |
| 只有后文或规划能说明 | 这些材料供前后衔接核对，不能据此认定事情在所问位置已经发生、人物已经知情或读者已经看见。 |
| 来源版本变化或续读失效 | 本次没有取得可接续的同版材料。请按原来的查阅目的重新定位，不要拼接两版结果。 |
| 无法读取或引用不适用 | 本次未能读取所问材料。只使用当前提供的合法入口，不能把读取失败解释为书中没有记录。 |

**以下为应用设计说明，不发送。**

所有查询只接受所列字段，未使用的可选项省略，不填空字符串、空数组或 `null`。带 `cursor` 的请求不得出现其他字段。示例的 C1、C2、C3、C8 是人物，Ch7 是章节，At4、At5、At9 是带语义的故事时点，Read4 是读者已读到的位置，I6 是一项消息，K2 是续读标记。均为虚构，模型不能按前缀或数字构造。应用同时提供可辨认的文字说明，作者无需接触内部编号。

1. **查阅结果与证据。** 沿用 [§17.5](#model-tool-cursor) 的状态、来源、版本、覆盖范围和续读机制。09A–09D 用 `facts` 承载有来源的条目，完整内容在 `data`。09A 的未绑定称呼另列 `clues`，只能定位。09C 保留按出处组织的有效和已撤归属。09D 的关系、观点、公开说法和变化按各自来源分列。09E 的五类结论和 09F 的各方证据是同一问题的分组结果。分组、条件、异议、引用资格和覆盖要随对应材料进入实际请求。未查、无记录、未能确定、读取失败分开返回。空数组不承担这些不同含义。没有必要复制完整原件或填满所有栏目。
2. **身份与作用域。** 应用根据真实运行环境绑定作品、当前会话、委托、目标对象和有效来源。按已授权范围共享同书正式资料，不能沿旧会话带入临时假设或写权。查指定试稿先读交付原件，稿内状态只在明示绑定的该稿有效，不能混入正式正文。不得让模型填写或改选作品、会话、内部版本、字节偏移或权限。越界引用不能透露其他作品或会话的对象是否存在。
3. **首次选择与续读。** 表中“已绑定”只指声明中明确展示的目标和作用范围，应用同时省去对应输入字段。无明示绑定，不能用单个同名命中、上次查阅或模型臆测替代必需目标。09A 空条件浏览名单。09B、09D、09E 始终指一人，09D 可再限定一名对方。09C 不指定第一人时不能指定另一人。09C 多个筛选条件取交集，条件不能执行时不能静默扩大到全书。09F 只查读者时不自动加上当前主角。续读分支严格只有 `cursor`，绑定原工具、作用域、原条件、位置、实际排序、来源版本和续读位置。由 Application 适配内部 `offset` 等机制。不可用的游标不能退回第一页。没有下一页不提供 `next_cursor`。不强制每次查全。
4. **时点怎样取得。** `at_ref` 与 `reader_at_ref` 是本次提出的不同用途短引用，复用[创作坐标](../08-novel-element-model.md#L265)、已有章场、正文段和版本。应用可以从已明确的创作目标或实际读取的材料提供带可读说明的选择，例如“第三日交接后”“第四章听闻之前”“读者读至本段末”。原文与事件是否同一时点仍须查证。某段含多个动作时，无法区分先后就不给出伪精确时点。可用时，沿现有目录、正文和已核材料的导航补齐选择，不增加强制预查询。不能把章号、裸段号、局部时间分析的事件号或阅读位置自动当作故事时点。09D 未指定时点且未绑定时查有据关系及转折，不能推断“最新”或“当前”。09E 缺时点不能默认。09F 允许各自的时间与叙述位置不同。
5. **范围与主题。** 09A 在本书可读目录姓名、长期别名和可用称呼线索内查字样。09B 的 `topics` 将 35 第 01–08、09–13、14–20、21–25、26–28 及 30、29、31 项分成七个查阅方面，32–33 的正式方向沿规划入口查。09C 只查已有整理，不暗示语义穷尽。09E 的十个 `aspect` 依次覆盖 38 第 01–05、06–10、11–12、13–14、15–16、17–18、19、21、23–25、26–27 项。20 的关系和 22 的认知分别沿 09D、09F。09E 的 `query` 只缩小所问对象，不能排除这个对象的反证。09F 查找词与实际消息引用二选一，仅在有相应查找能力时提供。词句只帮助找到可核实的材料，不能作为模型自行提交的证据。多个消息匹配时分项给出内容与来源，取得相应 `information_ref` 后再查。引用代表信息议题，不保证该说法属实。
6. **09F 的三种合法首查。** 在已解析的条件中，消息选择加 `character_refs` 和 `at_ref` 查人物，消息选择加 `reader_at_ref` 查读者，同时具备时查双方。返回实际所查的视角及覆盖，不把未选人物、未读区间解释为不知情。已定真相、其他人的说法、获取事件、人物推断、阅读位置、未来规划及作者限制分别标明。题面和假设不能用来证明角色已经知道。缺来路时回到已有材料，不以提问中暗含的答案填结果。仅按委托需要供应有关真相与限制，已读后文仍须保留其来源和适用性。
7. **材料与权限。** 六项只读，不创建或更新人物、长期取舍、别名、小传、归属、关系、状态、认知或成长记录。查询也不授予修订、采用、合并或删除资格。可以选择谁、真正读到什么、哪些材料可用于提案、允许修改什么分别核验。沿[实际取材资格](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437)和[作者归属纠正](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L60)判断，目录、未核归属和摘要不能凭本次命中升级为正式依据。查作者独立取舍、原话、适用条件和改口另走其已有入口。缺少数据不要求作者补录，主创先利用能核实的来源，确需保留给作者的决定才询问。

#### 18.10.8 复用与实发边界（不发送）

| 声明 | 当前已核实的基础 | 需要补齐才能提供的部分 |
|---|---|---|
| 09A | [人物目录](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L394)、[人物身份与原称](../adr/ADR-0040-character-passages-and-drafts.md#L25) | 目录精简结果、按字样定位和仅有称呼的线索分列，不能把人名命中误转为人物身份 |
| 09B | [五个长期资料字段](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)、[无小传时的设定与整理](VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物小传随创作形成) | 按人物定点和分项取用。单独的作者设定不自动改小传，只有全文时如实提供现有原件 |
| 09C | [全书或指定章的选段、撤下与改指](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L341)、[现行原段复核](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46) | `chapter_ref` 映射旧按章 `target_ref`。按一人、共同经历或词句筛选分别需要实际可核关联或检索。局部归属不代表正式人物。用未实现的筛选条件时不能把整本书的记录冒充匹配结果 |
| 09D | 已有正式档案、取舍、原文和关系转折线索 | [B99](../../../tasks/slices/B99-character-and-faction-views.md) 所需的可靠双方身份、关系来源、各方态度及阶段边界。尚无可靠能力时查原章、档案和取舍 |
| 09E | [局部时间比较](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L51)、已读原文及已确认资料 | [B54](../../../tasks/slices/B54-continuity-time-and-state/basis.md#L33) 和 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) 的目标时点与有效来源。只比较先后不能补出交接、恢复和知情 |
| 09F | [现行规划](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8)、作者取舍和真实原章 | 可区分的消息、各人相关经历、读者实际读到的位置、条件与来源。规划和人物自述都需核对。暂时没有可靠关联时主创按需读原章判断 |

**六个模型怎样配合。** [35](../domain/35-character-profile.md)由 09A、09B 起步，[36](../domain/36-character-experiences.md)用 09C，[37](../domain/37-character-relationships.md)用 09D，[38](../domain/38-character-dynamic-state.md)用 09E 并按问题转查关系与认知，[39](../domain/39-character-knowledge-and-information-gaps.md)用 09F。[40 人物成长与弧光](../domain/40-character-growth-and-arcs.md)由主创就一条具体成长问题选择证据。例如核实“这次反对同伴是否突兀”，可读早期习惯、可比选择、双方关系、当时还有哪些选择和已掌握的消息，再与正式规划和正文对照。只查真正影响写法的部分。不强制调用六个工具，不把出场、说法或已有规划当作成长证明。

**后续实发核对。** 优先看同名且无小传、同一言行两处、作者只改局部归属、单方信任、交接前后、听闻与亲见、预叙中读者先知、仅在试稿中发生的事。核对本次请求实际可见的选项和原件、后续模型请求是否收到有用材料、错误范围与异版续读有无扩大、最终正文是否接得上。实际能力不足时只提供已成立的入口，不把规划文案、模拟结果或这份审阅稿当成实发证据。

<a id="character-proposal-instructions"></a>

### 18.11 第三组 · 10A、10B 人物资料提案工具（2026-12-27 定稿）

**定稿范围。** 作者确认[10A 新人物](#propose-new-character)和[10B 已有角色](#propose-existing-character-profile)沿本版定稿，含共用指令、参数、结果解释及适用的回执提示。沿用[四项原则](#authoring-tool-design)与[六项查阅](#character-read-instructions)。一次交付一份可独立决定的稿件。原 §18.2 和本节 §18.11.5 的单一 10C 只供对照，均不与新入口并列提供。关系提案按[§18.12](#relationship-proposal-instructions)定稿。

| 作者或主创当前的意图 | 设计入口 | Application 负责核对 |
|---|---|---|
| 另创一个独立人物，包括作者明确要另设的同名人物 | 10A `propose_new_character` | 交付新人物原件。没有已有目标不等于一定应该新建 |
| 人物已认准，给他补第一份小传或修订已有长期资料 | 10B `propose_existing_character_profile` | 绑定原人物，在首次补传与修订中只开放当前目标成立的分支，保护旧档、手改和未涉及内容 |
| 给一对已有身份的人物建立、纠正或改变一层关系 | [10C-1、10C-2、10C-3](#relationship-proposal-instructions) | 依次对应新的一层、原认定有误、后来发生变化。核双方、关系层与阶段，展示历史影响 |

**读法。** 每个工具的「能力用途」「使用条件」「操作方法」「结果解释」四段引文按顺序组成 `description`，末尾依次附一次下方共用指令及 §18.11.1 共用结果解释。同名字段以工具专属说明覆盖共用说明。字段说明取 §18.11.1 与所选工具参数表的右列，10A、10B 还继承 §18.11.2。中列约束名称、类型、必填、互斥与当次可用取值。模型只收到本次实际可用的字段、引用和分支。命中特定情况才附 §18.11.6 结果提示。设计依据、工具序号、示例及应用说明均不随指令发送。

**人物提案共用指令全文**

> 每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。
>
> 沿指定稿修改时先读准那一版，保留作者手改和未要求改变的内容。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。

#### 18.11.1 人物提案共用参数与结果

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `used_materials` | 必填字符串数组，元素为本次提供、仍有效且不重复的取材短引用 | 只列本稿真正采用的材料，包括实际限制这份稿的取舍和留白。独立构思且未采用已有材料时填 `[]`。人物、关系、原稿、章节或时点引用不能代替取材引用。 |
| `base_delivery_ref` | 仅沿指定的已交付资料稿继续改时适用。应用未唯一绑定时必选已读原件引用 | 选作者要接着改的那一版人物稿或关系稿。只作参考的稿件不填。没有交付底稿时省略。 |
| `proposal_note` | 可选非空文本，仅在需要区分依据与新构想、说明取舍或影响时提供 | 简短说明哪些沿用已有内容、哪些是这次的解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物或关系资料，不能代替材料引用或作者决定。 |
| `request_confirmation` | 沿[§14.0](#p1-unified-delivery-tool-contract)的交付分支，必填布尔值。当前不能随稿提问时仅可为 `false` | 只交稿填 `false`。确实需要作者现在决定这一稿，且本次允许随稿确认时才填 `true`。要一起比较或分别选择的多份稿先逐份交齐，再对实际原件发起所需问答。 |
| `after_answer` | 仅 `request_confirmation=true` 时必填，枚举 `continue`、`finish`。其余情况不传 | 作者选择后还要核对、回答或继续创作，选 `continue`。选择后本次委托就已全部完成，才选 `finish`。 |

**人物提案共用的结果解释，接在共用指令后。**

> `delivered` 表示已交付一份稿，`reused` 表示沿用已有原件，`no_change` 表示没有产生新变更。先看目标、稿件引用和实际改动。只有另有确认题回执时才说明正在等待作者，只有正式处置成功的回执才说明已经生效。`not_done` 按原因补查或改正，`unknown` 先核实原记录。已经交稿但未能提问时保留这份稿，不要再交一份。

**与现行契约的衔接，不发送。** 本稿保留现有统一交付的确认意图。它只表达本份交付后是否需要应用衔接统一问答，不授予写权。若只能交稿，确认参数的说明收窄为“当前只交稿，填 `false`，不传 `after_answer`”。已经交付再确认沿 23，已明确采用或舍弃实际原件沿 27 及已有合法作者动作办理，不再用 10A–10C 反复交相同稿。原件、确认题和正式效果由各自真实结果证明。沿[§16.7](#167-与现有实现的差异及验收边界)保留现有问答及恢复能力。上述交付状态是面向模型的拟议结果语义，不假设当前生产响应已经具有这些字段。

#### 18.11.2 10A、10B 共用的人物资料参数

以下是可选字段的审阅全集，按[长期资料定稿](../domain/35-character-profile.md#3-资料明细)和当前对象实际可改范围声明。10A 和 10B 都使用 `changes`，区别在于目标是一个独立新人还是本书已知人物。完整模型支持的资料远多于当次需要提交的项目。只有一项变动时，提交这一项即可。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `changes` | 必填对象，至少一项有效内容 | 只交这次要提出或修改的人物资料。没有提到的部分原样保留。不要用空串、“待定”或空数组占位。 |
| `changes.name` | 非空文本。10A 独立首稿必填，10B 按原身份和意图提供 | 姓名或能稳定指称此人的称呼。已有可靠姓名时，只有这次要改名才填新值。不要填人物编号。 |
| `changes.role` | 非空文本 | 写这个人在故事中的身份、职业或长期职责，如“渡口替船家记账的账房”。 |
| `changes.narrative_role` | 单个枚举值 | 叙事角色选主角 `PROTAGONIST`、反派 `ANTAGONIST`、配角 `SUPPORTING`、次要人物 `MINOR` 或群像视角人物 `ENSEMBLE_POV`。未定就省略。只在某场承担视角不必改全书角色。 |
| `changes.summary` | 非空文本，提供时为本次拟定的小传全文 | 写给作者直接阅读的小传。沿旧文修改时先读全所指版本，保留未涉及的文字和手改。别把未证实的台词、一次反应或未来计划写成已发生的事实。 |
| `changes.aliases` | 对象，仅出现下列适用字段，至少有一项操作 | 只提议长期别名。一次称呼、临时伪装或某处指代不自动成为别名。 |
| `changes.aliases.add` | 非空且不重复的文本数组 | 只填拟增加的长期别名。不要重抄整份旧名单。 |
| `changes.aliases.remove` | 有已读别名且明确要求移除时提供，非空且不重复的文本数组 | 只填要从已读列表移除的原称。未提到的别名保留，同一个称呼不能同时增删。 |
| `changes.aliases.clear` | 仅明确要求全部清除且确有旧值时提供，只可为 `true` | 作者明确要清空全部长期别名时才用。不能同时填写增删列表。 |
| `changes.age` | 仅支持独立年龄资料时提供，对象，以下两项成对必填 | 提议某一参照时间的年龄。人物随故事自然长大时保留原基准。 |
| `changes.age.as_of` | 非空文本 | 标明年龄对应的故事时点，如“开篇”“第一次返乡时”。 |
| `changes.age.value` | 已明确的非负整数岁数或非空年龄原话 | 确切岁数可以填数值。约数、范围和特殊年龄口径保留原意，不推造生日或精确年龄。 |
| `changes.sections` | 仅支持独立分项时提供，非空对象数组，每项含 `item` 和 `text` | 只提交需要单独建立或修改的方面。同一方面只交一次。原来只写在整篇小传里的内容，按小传原稿修订。 |
| `changes.sections[].item` | 本次可用资料项中的一个名称 | 选择本次列出的具体资料项，如“核心恐惧”或“决策风格”。不要填查询主题、人物名或自造分类。 |
| `changes.sections[].text` | 非空文本 | 写这一项拟保留的完整自然语言内容，保留适用对象、条件、例外和反差。不要把其他资料重复填入。 |

**仅在实际提供独立分项时，以下是 `item` 的可选名称全集。** 当次只发可用的名称。第 05 项已有 `role`，不再提供同义分项。

| 对应 09B 主题 | 可选名称，沿 35 的原意 |
|---|---|
| `identity` | 性别与相关称谓、身份秘密、人物在书中的作用 |
| `background` | 塑造他的过往 |
| `motives` | 核心欲望、核心恐惧、深层需要、核心执念、明面目标、深层目标 |
| `values` | 价值观与取舍次序、底线及例外、禁忌与避讳、初始缺陷与代价 |
| `behavior` | 决策风格、情绪触发点与应对 |
| `voice` | 口吻、口头禅与表达习惯 |

**只在已读原值、作者明确要求清除且本次允许清除相应字段时，附在对应字段的说明末尾。**

> 要清除这一项才填 `null`。保留原值就省略。清除该项不撤销作者的独立决定，也不改变其他资料。

本提示在已有字段中只适用于 `role`、`narrative_role`、`summary`。将来能够独立清除时，才对 `age` 整体或指定分项的 `text` 开放。姓名不清空，别名按专用增删与清空语义处理。清空小传文字仍保留正式人物身份，不将其视为未补传。无明确原值时不提供移除或清空操作。

<a id="propose-new-character"></a>

#### 18.11.3 10A 提交新人物资料稿 · `propose_new_character`

**能力用途**

> 为本书另创一个独立人物，交一份可供作者阅读和继续修改的人物资料稿。让作者看得出这个人有什么特点、为什么值得写。

**使用条件**

> 作者要看新人物方案，或当前创作委托确有必要提出一个独立人物时使用。已有身份即使没有小传，也用已有人物资料工具。只需要让一个人在正文里出场，可以直接写戏。找不到旧档、同名没分清或修订失败，都不能据此另创新人。

**操作方法**

> 有重名或已有身份的可能时，先查人物和有关出处。确定另一个同名人物时，写出能分辨两人的身份或经历。首稿给出姓名或稳定称呼，只写已有依据或这次真正想提议的部分。可以从一个鲜明细节开始，不补满所有资料。沿未采用的新人稿改写时认准原稿，保留同一创建意图。

**参数**

沿用 §18.11.1 的共用字段与 §18.11.2 的 `changes`。首次新拟必须有 `changes.name`，别名只允许提议增加。改同一份未采用的新人稿，姓名可从明确原件沿用。以下为该工具专属的字段说明。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `changes.name` | 覆盖通用姓名说明。独立首稿必填 | 给这个新人起一个名字或稳定称呼。与已有角色同名时另写辨认依据。沿已读新人稿保留原名可省略。 |
| `changes.aliases` | 独立首稿仅提供 `add` | 只填希望长期保留的别名。没有明确提议就省略。 |

**结果解释**

> 看交付原件、拟用姓名和辨认线索。已经交付新人稿，只表示作者有了这份稿，不能说已建立正式人物、合并身份、确认关系或安排出场。若实际已有这个人的身份，核实后沿原人处理。

**审阅示例，不发送。** 这是一个新人物，作者只要看方案。假设没有采用已有材料。

```json
{"changes":{"name":"梁五娘","role":"替渡船缝补旧帆的寡妇","narrative_role":"SUPPORTING","summary":"梁五娘替人缝了半辈子帆。她记不得几个船主的名字，倒认得每一条船上哪道破口是从里头划开的。"},"used_materials":[],"request_confirmation":false}
```

作者指出刚才的新人稿 D1 里“别写死她丈夫的事，其他别动”。仅当应用已能沿用本次读全的 D1、保留名字与未动字段、确认尚未形成正式身份，并支持生成同一稿的新版本时，才提供下列写法。本例假设没有使用独立的旧作品材料，底稿另行绑定。

```json
{"base_delivery_ref":"D1","changes":{"role":"替渡船缝补旧帆的手艺人"},"used_materials":[],"request_confirmation":false}
```

<a id="propose-existing-character-profile"></a>

#### 18.11.4 10B 提交已有角色资料稿 · `propose_existing_character_profile`

**能力用途**

> 沿用本书已经确认的人物身份，给他补第一份人物资料稿，或交一份对现有长期资料的修改稿。一次只处理这个人。

**使用条件**

> 已认准人物，作者想看一版资料，或你在委托中发现值得交付的人物方案时使用。只调整作者说定的事项，按作者决定处理。改正文、改一处言行归属、改变两人关系，各走相应入口。一次受伤、改口或临场反应不自动改写长期人设。

**操作方法**

> 先核对人物及当前资料。只有身份、尚无正式档案时，沿用已定身份和姓名，选能指明此人的有效作者取舍作依据。已有正式档案时，即使小传正文为空，也先读全同版资料，核对原值，只交要改的部分。增删别名要核对完整旧名单，改名沿用原人。目标状态或版本不符时重查原对象，不能换人或转为新建。

**参数**

沿用 §18.11.1 与 §18.11.2。应用只提供当前合法的补传或修订形状，不让模型填 `mode`、`profile_for`、`revision`、旧值或版本。专属字段与说明如下。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `character_ref` | 须确定一人，应用未明示绑定时必填非空人物引用 | 选本次读准的已有身份。不能用姓名、原文称呼、材料引用或待定稿件代替。 |
| `changes` | 覆盖通用说明。必填对象，至少一项有效变更 | 首次补传沿用作者已定的内容。修订只填要改的字段。未提及的文字、分项、别名和手改保留。不能用空串或空列表表示不变。 |
| `used_materials` | 覆盖通用说明。必填数组，首次补传至少一项 | 首次补传必须选能确定这个人的有效作者取舍。其他实际采用的原文、规则、已定内容与留白也要列出。旧档修订的目标另由人物引用绑定，不能用材料编号代替。仅修订旧档且确未采用已有文学材料时填 `[]`。 |

**结果解释**

> 核对回执中的人物、首次补传或修订、实际拟改范围和原件。补传不会另建一个人，改名不会替换身份。`no_change` 表示没有新变更。已交修改稿也不表示旧档、作者取舍或正文已经改变。

**审阅示例，不发送。** 假设 C3 是已说定但还没有小传的周伯，M1 是指向他的有效作者取舍，M2 是确实读过并用于提炼的正式原文。姓名已由应用从同一身份核定。

```json
{"character_ref":"C3","changes":{"summary":"周伯在渡口管了三十年账。沈砚来问旧事，他只取出那一年的渡船簿，把其余几本压在胳膊底下。"},"used_materials":["M1","M2"],"request_confirmation":false}
```

同一人物已有正式档案后，仅加长期别名“铁算盘”。假设 M3 是此次采用的依据。旧别名不必抄回。

```json
{"character_ref":"C3","changes":{"aliases":{"add":["铁算盘"]}},"used_materials":["M3"],"request_confirmation":false}
```

作者只改已有的核心恐惧，姓名和小传原文保留。只有分项能够独立核对、呈现与修订时才使用下例。

```json
{"character_ref":"C3","changes":{"sections":[{"item":"核心恐惧","text":"他最怕的是亲手记错一笔账，让无辜的人再替别人偿债。"}]},"used_materials":["M4"],"request_confirmation":false}
```

<a id="propose-character-relationship"></a>

#### 18.11.5 10C 提交人物关系变更稿 · `propose_character_relationship`（单工具旧稿，仅供对照）

**已由[§18.12 三个独立入口](#relationship-proposal-instructions)取代。** 以下五种操作共用一个入口的设计不再采用。旧稿不参与实际工具声明或新指令组装。

**能力用途**

> 给作者一份关于两个人之间一层关系的提案。可以提议建立关系、纠正原有认定，或写清原本成立的关系从何时起怎样变化。两人之间的其他关系保留。

**使用条件**

> 双方已有可核实的身份，确实需要独立的人物关系稿时使用。只问两人如何相处、核对一次称呼或分析情感时，查证后直接回答。只想安排未来情节就拟相应规划，要写两人决裂的戏就写正文。同场出现、一次称呼、一次授艺或一方的爱慕，都不足以证明双方已经确立关系。

**操作方法**

> 先查双方及有关关系。建立时写明两人各自的角色和条件。改已有关系时选准具体那一层。原来就记错与后来才改变要分开，撤下误认不编造决裂，后来的变化要保留此前真实经过。分清双方各自所知、对外说法和作者留白。只改关系稿，不顺带改小传、原文、揭示安排或其他关系。

**参数**

沿用 §18.11.1，以下为本工具单独使用的字段。拟用一个关系工具表达三类创作意图，将两种容易混淆的否定结果分别列出。模型只看当次实际可选的操作及对应字段，不能将下面五种形状混用。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `operation` | 必填，单个枚举值 | `establish` 提议建立一层关系。原认定有误时，改正其中的内容用 `correct`，整项认定都不成立用 `retract`。原关系曾成立，后来改变用 `change`，后来终止用 `end`。只选一种。 |
| `relationship_ref` | 对已有关系操作时须确定一项，应用未明示绑定时必填。建立时不传 | 选已经读准的那一项关系引用。两个人之间可能有几层关系，不能只凭姓名、人物引用、某次互动或稿号指定要改哪一层。 |
| `changes` | 建立与演变必填非空对象。纠正时只改时间可省略，否则必填。撤下及终止不传 | 只写这一层关系要建立或改动的部分。未涉及的内容保留。不要用空文本、空数组或空值表示撤下或终止。 |
| `changes.label` | 非空文本，建立时必填，改正或演变时按需 | 写一项具体关系，如“师徒”“姐弟”“押送期间的临时盟友”。隐藏的师徒关系仍写“师徒”，隐瞒范围另写。 |
| `changes.roles` | 建立时必填，改正或演变涉及角色时提供。恰好两个对象，须为不同人物 | 分别列出双方和各自角色。角色一样也分别写明。修改已有关系时只能沿用原来的两个人，数组先后不决定谁对谁做什么。 |
| `changes.roles[].character_ref` | 每项必填，非空人物引用 | 选这个人的已核实人物引用。原文称呼、人物提案和取材编号都不能代替。 |
| `changes.roles[].role` | 每项必填，非空文本 | 写这个人在这层关系中的角色，如“师父”“徒弟”“债主”“欠债人”。单方感情只确认发起方的态度，另一方可写“被爱慕者”，不要补成彼此相爱。 |
| `changes.terms` | 可选，非空文本 | 写这层关系适用于什么事项、受什么条件限制，或双方分别承担什么。保留例外，不把局部合作写成永久结盟。 |
| `changes.public_account` | 可选，非空文本 | 需要区分实际关系和对外身份时，说明在什么场合、向谁怎样称呼或宣称。不能据此断定旁人都已相信或得知真相。 |
| `at_ref` | 非空故事时点引用。与 `when` 互斥。演变或终止时须确定时间依据 | 已有可准确指明变化先后的故事时点时用它。章号、读者看到的位置、人物知情或作者改稿的时间不能自动当成关系变化的时点。 |
| `when` | 非空文本。与 `at_ref` 互斥，只有未提供准确时点且允许文字表述时出现 | 用已有依据或本次明确提议的故事事件、时段、条件说明从何时起适用，如“护送船队抵达渡口后”。保留时间原意，不编日期，不把将来的条件说成已经发生。 |

**按当次目标提供的操作说明。** 右列仅随选项出现，替代 `operation` 中相应选项的简述，互斥条件同时体现在实际参数中。应用已经唯一绑定的目标或时间不需要另填。

| 操作 | 发给模型的说明 |
|---|---|
| `establish` 建立 | 给两个已认准的人提出一层关系，写关系名称和双方角色。知道成立时段就带上。同一层关系已经有记录时不要重复建立。 |
| `correct` 纠正 | 选原有关系，只修正从一开始就记错的内容或时期。不要为纠错另编一次关系变化。 |
| `retract` 撤下误认 | 选原来误记的整层关系。只撤下这项认定，不写终止时点，不推断相反关系。 |
| `change` 演变 | 选原关系，写明此后实际改变的角色、条件或对外说法，以及变化从何时起适用。保留此前阶段。 |
| `end` 终止 | 选原关系和结束时点或条件，保留此前成立的历史。其他关系与未了责任分别处理。 |

**结果解释**

> 核对回执中的两个人、关系层、变化性质、时间范围以及拟保留的历史。纠正原认定和从某时起结束具有不同后果。交付关系稿不会改动人物档案、正式正文或其他名分，也不表示当事人或读者已知道这层关系。

**审阅示例，不发送。** 各例的短引用限各自请求。以下假设 C8 是赵衡，C3 是沈砚，M5 是已采用的拜师原文依据。对外称呼属于新增的创作提议。

```json
{"operation":"establish","changes":{"label":"师徒","roles":[{"character_ref":"C8","role":"师父"},{"character_ref":"C3","role":"徒弟"}],"public_account":"在渡口两人只以东家和账房相称。"},"proposal_note":"正式正文已写拜师，渡口的对外称呼是本次建议。","used_materials":["M5"],"request_confirmation":false}
```

以下四个场景独立。假设 L7 是同一对人物之间已读的护送盟约，与师徒名分分开。M6–M9 分别代表各例真正采用的依据，At8 是可核实的故事时点。

原盟约一直只限于护送，档案却误记为共同经营，拟纠正条款。

```json
{"operation":"correct","relationship_ref":"L7","changes":{"terms":"两人只约定共同护送船队，不参与彼此经营。"},"used_materials":["M6"],"request_confirmation":false}
```

原来只是同船，盟约这项认定从未成立。

```json
{"operation":"retract","relationship_ref":"L7","used_materials":["M7"],"request_confirmation":false}
```

原来共同护送，自第一次遇袭后才改为分头照应。

```json
{"operation":"change","relationship_ref":"L7","when":"船队第一次遇袭后","changes":{"terms":"沈砚护送船队，赵衡留守渡口接应。"},"used_materials":["M8"],"request_confirmation":false}
```

原来确有盟约，渡口交接完成后才解盟。假设作者要求看完立即决定，选完还需主创继续处理原委托。

```json
{"operation":"end","relationship_ref":"L7","at_ref":"At8","used_materials":["M9"],"request_confirmation":true,"after_answer":"continue"}
```

#### 18.11.6 仅随相应回执出现的指令

下表右列为拟发给模型的补充原文。只在出现相应事实时提供。另带本次真实可用的对象与下一步入口，不能照搬示例标识。保留 §18.7 根据真实回执解释结果的原则，每项只附一次共用指令。

| 情况 | 发给模型的提示 |
|---|---|
| 新人或旧人尚未分清 | 本次没有交稿。请先比对已有身份、有关设定和原文。未找到旧稿不能作为另创新人的依据。 |
| 已有身份但尚无正式档案 | 这个人已经有身份。请沿原人补传，选能确定他的有效作者取舍。不要再交一份独立新人稿。 |
| 档案存在但小传文字为空 | 已经有这份人物档案。请按已有档案修订，沿用原人物和当前版本。 |
| 取材引用无效或缺页 | 本次材料不足。请补读所缺的真实来源，使用当次可选的取材引用。查找结果、整理摘要和未入书的试稿不能代替正式原文。 |
| 无法核实手改底稿 | 本次没有沿稿修订。请读回作者所指的真实版本，保留已有手改。不要新建另一份稿来绕过核对。 |
| 档案或关系版本已经变化 | 本次未交变更稿。先读回同一目标的最新有效资料，重新核对要保留的内容和本次变更。不能换人、换关系或按旧值覆盖。 |
| 只有小传全文 | 该内容尚无独立可改的分项。若作者要求改的是小传，请读全当前原稿，保留其他文字再交修改后的全文。 |
| 仅改作者取舍 | 这次要调整的是已定取舍。沿原决定处理，不另交一份人物小传来代替。 |
| 关系对象或方向未明 | 还不能确定两个人或各自角色。先核有关身份、关系和原文。不要把同场、一次称呼或单方说法当成双方关系。 |
| 同一对人物有多层关系 | 请选择这次真正要改变的那一层。不要同时改变其他名分、情感、责任或称呼。 |
| 关系变化缺少时间依据 | 还没有确定从哪一刻开始改变。核实原文或作者指定的条件，不要把后来结束改成从未存在。 |
| 没有实际差异 | 所提内容与当前目标一致，没有产生新变更。不要重复交稿。 |
| 已交稿，未成功发起确认 | 原件已经交付，尚未形成可回答的确认题。如仍需确认，沿实际原件办理，不要再次交稿。 |
| 已有待答题 | 先核对当前问题及其所指原件。没有新的决定依据时，不要重复提问或替作者回答。 |
| 无法确认是否已交付 | 先回查原交付记录和实际回执，不能声称已经交付或正式写入，也不要直接重交。 |
| 当前引用不适用 | 该引用在本次范围内不可用。请从当前作品的可用入口重新定位，不要猜编号或改用同名目标。 |

#### 18.11.7 Application 责任与现行能力边界（以下不发送）

**四项原则的具体应用。**

1. 主创表达人物设计、修改范围和真实采用的材料。由 Application 绑定作品、会话、当前委托、已读人物、关系、底稿、作者手改及版本，核合法字段、原值和真实结果。同书正式资料按业务范围复用，跨会话回查原件保留来源和当前授权。不能让模型重抄底层编号、版本、偏移量或冒充作者授权。
2. 只提供本次有效分支与可辨认的短引用。09A 的人物线索、09B 的正式人物、09C 的一处经历、09D 的具体关系、取材引用、交付原件承担不同职责。已经唯一绑定的对象在调用前明示。引用不适用时指出可核实的下一步，不能依靠最新、同名或模糊文本猜测写入目标。
3. 一次产生一份可独立审阅的业务稿。确认意图只用于衔接现有问答，正式效果由独立授权与事务决定。先写两名新人再拟关系时，未取得真实双方身份不能将两份稿号当人物。作者要求整体取舍时保留组合意图，在实际支持前不得拆开部分正式写入。
4. 区分本人长期资料、某一处言行与双方关系。正文给出真实经历后可以直接用于写作，无须先提案。模型允许在委托内主动创作、提出合理解释与备选，不能将自拟内容当成作者已定事实。每次正式处置仍核对目标、作者原话或合法选项、材料状态、真实依赖及版本。未变化的独立对象不随其他资料变化一并作废。

**真实结果应说明什么。** 一次交付返回实际稿件引用、交付对象、稿件来路、变化性质与可读的变更范围。10A 标明另创新人，未建立的人物不能伪造正式身份。10B 说明原人、首次补传或修订，展示原值和拟议的新值。10C 对照双方、实际关系、拟议时段及要保留的历史。交付、确认题和正式处置分别给结果，确认失败保留已交付的原件。作者只看稿时，不另附催办信息。回执中的内部引用不写进作者的小传或正文。 `proposal_note` 是本次拟增的稿外说明，仅在有实际区分价值时提供，需与待正式采用的内容明确分开。所有示例的 C、M、D、L、At 等短引用只在各自示例内成立，不按前缀、姓名或序号生成目标。

**10A、10B 如何接现有能力。**

| 已有依据 | 本次拟议调整与限制 |
|---|---|
| [现行人物提案](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L7)、[五项人物业务字段](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L35) | 10A 表达明确另创新人，对应原 `profile_for=new`。10B 沿既有身份，应用从有效取舍恢复首次补传所需的 `subject.ref`、姓名和身份依据，或恢复旧档修订所需的 `revision`。现行新建与首次补传都需要姓名，目标设计仅免去模型重复抄写应用已核定的姓名。不得因缺少材料或姓名而退回新建 |
| [首次补传依据](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L244)、[人物版本](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L197)、[实际正式写入](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1823) | 首次补传需能确认已有身份、没有正式档案，且取得同一人物有效决定的材料。正式档案即使小传文字留空，仍按已有档案修订。现有档案须沿完整已供给的同版目标与原值核实。仅查名单、只读分项或只见 AI 摘要不会取得完整档案的修订资格。补传与修订的依据在提交前发生变化时停止原次变更，不自动换分支 |
| [真实材料选择](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L42)、[材料类型](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437) | `used_materials` 只列对本次内容有实际影响的材料。若本次阅读只为绑定修订目标，不能要求模型假装采用未用材料。人物身份、修订目标、交付底稿和文学取材分别校验。没有获准的材料种类时不新造短引用。继续创作不要求给每一个新构想编造旧出处 |
| [原有参数清除语义](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L47) | 目前别名按整份数组替换。拟议增删由 Application 依已读同版名单还原完整新值，给作者看增加、移除和保留的内容，再走原来的版本保护。删除最后一个别名同样核清空意图。不能同时增删同一称呼，不能丢弃未涉及的别名。独立年龄、分项和单独清除分项未接入，不得悄悄拼入 `summary` 或改成另一条作者决定 |
| [统一交付](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)、[确认意图](../../../apps/novel_application/lib/novel_application/question_input.ex#L16)、[答后行为](../../../apps/novel_application/lib/novel_application/question_wait.ex#L11) | 继续按 §14.0 核定 `request_confirmation` 与 `after_answer`。拟议 `base_delivery_ref` 仅在能实际沿指定人物或关系稿、手改和版本继续修订时才提供。同一稿的再次交付不得暗中替换正式来源。旧版已采用时重读正式对象。原件可回读不代表可继续写。现有确认保护与完整恢复未承接前不撤掉确认参数 |

**10C 拆分前的设计依据，具体分支现按[§18.12](#relationship-proposal-instructions)。** 现有 [B99](../../../tasks/slices/B99-character-and-faction-views.md) 仍在设计阶段。当前没有可供模型使用的独立关系提案和正式处置链。下列是拟议契约的生效前提，未满足时不提供对应分支，不能虚报已交付。可以沿当前能力查证、讨论、记录作者独立决定或写出所委托的场景。

- `relationship_ref` 拟由应用在 09D 的真实关系条目可唯一定位并有合法修订资格时提供，绑定本书、双方、具体层次、适用阶段和版本。现行 09D 设计未承诺任何返回项都有可修改引用，不能从人物编号、同一原段或故事时点反推。
- 新建关系必须已有两个可区分的稳定身份。授艺一次、共用称呼和同处一章可以作为取材，不直接写成正式关系。已有关系的修正或演变不换当事人。认错人时先纠正对应来源，若还要迁移正式关系，需有单独合法的身份处理能力。
- `correct` 变更原有关系的错误内容，`retract` 撤下整项误认并保留原件和纠正依据。`change` 至少提供一个有变化的内容字段并确定分界，`end` 仅确定终止分界。只改原起点属于 `correct`。只有适用的时点不清时才能把真实模糊条件作为文字保留，不能以模型填的 `when` 证明触发事件已经发生。
- 建立或改正时，`at_ref` 或 `when` 可以说明真实的成立时间或拟定范围。撤下误认时两者均不传。演变或终止时二者选一，唯一已绑定的时间可省略。读者揭示时间和人物获知时间独立核对。关系变化不会自动改动人物认知、其他名分、已定小传和正文。
- 本次不把 [37 的 12 类关系](../domain/37-character-relationships.md#1-十二类关系的处理)冻结成单选枚举。只表达一层具体关系、两方角色和必要条件。隐藏是这层关系的公开范围，单方态度不能自动转成双方共识。作者明确解除公开伪装时，可在 `public_account` 写清解除后实际的对外说法。
- 在 09D 读取、拟议对照、交付回查、作者编辑、版本核对、正式授权和实际效果回执全部能够支持对应操作之前，不能把两份人物小传、任意剧情事实或作者一句讨论代替关系正式变更。

#### 18.11.8 与六个人物模型及其他工具组怎样配合（不发送）

| 已定稿的领域职责 | 人物提案可以交什么 | 仍应沿用的来源和入口 |
|---|---|---|
| [35 人物长期资料](../domain/35-character-profile.md#3-资料明细) | 10A 提出独立人物，10B 只改已认准的人。姓名、别名、叙事角色沿原有语义。年龄带参照。身份职业已有独立字段。其余值得单查的文字按需要形成，保持完整小传 | 09A 辨人，09B 读档。旧稿手改查 25。只改作者独立决定归 21。作者要求原文照录归 26 |
| [36 人物经历](../domain/36-character-experiences.md#2-经历资料明细) | 新拟的过往可以在人物稿中提出。已写的经历可用来支撑人设和关系提议 | 正文核对沿 06–07，已有整理查 09C，整理和单处纠正归 13–14。提案不把某处经历指给另一个人，不把试写当史实 |
| [37 人物关系](../domain/37-character-relationships.md#2-关系资料明细) | 10C-1、10C-2、10C-3 分别提议建立、纠正、演变，每次只交一层关系稿。10A、10B 可在小传中写人际背景 | 09D 查双方及转折。提到另一个人不会替他建档，也不直接改变关系记录。两个独立可选的名分分别决定 |
| [38 动态状态](../domain/38-character-dynamic-state.md#2-状态资料明细) | 可提议长期特征、年龄基准、关系适用条件 | 当时伤势、失踪、代掌和物品在谁手上沿 09E 及事件依据。过了两年不把开篇年龄改大两岁 |
| [39 认知与信息差](../domain/39-character-knowledge-and-information-gaps.md#2-资料与创作判断) | 可提议真实身份、保密关系和公开说法，稿外注明仍未确定的部分 | 09F 核各方所知。给主创看的真相、角色亲历和读者得知的时机分别处理。揭示安排沿 01、03A–C 或真实作者决定 |
| [40 人物成长与弧光](../domain/40-character-growth-and-arcs.md#2-资料与创作判断) | 可在长期资料稿里提出值得发展的矛盾或体现已有变化。不得据一次表现擅自改写长期人物定位 | 成长方向与阶段目的沿规划。实际进度由主创结合经历和反例判断。改人物在某一场的表现用 17 或 18 |

**减少误用的场景。**

- [第 53 章称呼](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4482)中，有人叫张小葵“韩兄弟”或“韩叔叔”。可以查证或整理称呼。没有独立创作意图和依据时，不交同名新人稿，不主张改姓或增加全书别名，不据此提交已婚关系为既有事实。
- “替已有身份补一份小传”和“再造一位也叫周伯的人”分别指向 10B 和 10A。仅有原文章节中的称呼，无稳定身份时可以保留材料或讨论。确有独立建档意图且能排除与已有身份重合时，才按 10A 提出第一份独立人物稿。
- “把他改成三十六岁”先辨明年龄来自独立决定、正式小传、还没采用的稿件，还是剧情已经过去两年。分别沿原决定、已读正式档、原交付稿、动态状态处理。多个来源都受影响时按委托保留应改和不应改的范围。
- “他们现在不是盟友了”若未说明从没结盟、后来解盟、只是假装决裂或仅改这次试稿，先查关系和前情。若分歧决定是否抹去已认可的往事，其他材料又无法区分，只问这一个关键问题。
- [人物提案实发基线](../notes/2026-12-26-tool-instructions.md#L593)和[实际补传与改口记录](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L39)用于对照。以后分别核对同名、错误目标、手改、旧版本、无变化、仅交稿、随稿提问和明确采用的实际请求、原件与回执。核实作者是否少返工、模型是否保住未改内容，不能以工具数量、示例通过或提案已交付代替正式处置验收。

<a id="relationship-proposal-instructions"></a>

### 18.12 第三组 · 10C 三项人物关系提案（2026-12-27 定稿）

**定稿范围。** 作者同意方案 B，纠正可针对整层关系，也可精确到一次能够单独定位的转折。只误记渡口解盟时只纠正该项，保留原盟约和其他阶段。作者确认 10C-1、10C-2、10C-3 的三份工具级指令、共用及专属参数、结果解释与条件提示全部按本版定稿。设计定稿不代表运行时已经提供这些操作。

**已确认的分工。** 按[四项原则](#authoring-tool-design)与[人物关系定稿](../domain/37-character-relationships.md#3-建立修订与后续使用)，把原 10C 拆成三个独立工具。在委托内需要独立交付关系稿时使用。一份稿只处理同一对人物的一层关系和一个可独立决定的改动。旧 `propose_character_relationship` 不再保留为入口。

| 作者想看什么 | 应交什么稿 | 判断关键 |
|---|---|---|
| “他们已经是师徒了，再加一层秘密盟友。” | [10C-1 建立](#propose-new-relationship) | 新增可以独立成立的一层。师徒关系原样保留 |
| “档案写错了。他们当初只约定护送。”或“他们从没结盟。” | [10C-2 纠正](#propose-relationship-correction) | 回到当时，改正原认定或撤下误认。故事中没有因此多一次解盟 |
| “当初确实结了盟。过江后改成只护送。”或“交船时盟约结束。” | [10C-3 演变](#propose-relationship-change) | 在故事里增加一次转折，此前确实成立的阶段继续有效 |

**指令如何组成。** 下列各项的「能力用途」「使用条件」「操作方法」「结果解释」四段引文按序组成工具的 `description`，再接一次[§18.11 共用指令和 §18.11.1 共用结果解释](#character-proposal-instructions)。字段说明由 §18.11.1 的五个交付字段、下表中适用的关系内容字段和各工具专属表的右列组成。中列为实际声明中的类型、必填和可用范围。只提供当次有效的字段、选项、短引用和对应说明。只能交稿时，确认参数说明沿 §18.11.1 收窄为“当前只交稿，填 `false`，不传 `after_answer`”。特定回执按 §18.12.4 补充。工具编号、设计理由、示例和应用责任均不发给模型。沿用统一交付，已交稿、已发出确认题和已生效分别核实。

**关系内容字段。** 仅在本次允许填写 `changes` 时提供。各工具单独规定哪些必填。角色方向不能只靠两人的排列顺序，角色相同也写明各自身份。沿用[十二类关系](../domain/37-character-relationships.md#1-十二类关系的处理)的开放表达，不增加固定类别、好感度或信任分数。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `changes.label` | 非空文本 | 写这一层关系的具体名称，如“师徒”“护送盟友”。隐瞒对象和公开说法另写。 |
| `changes.roles` | 数组，恰好两项，人物不同。改已有关系时仅显示原双方 | 分别写两个人及各自角色。只改一方的角色也带上另一方，保持原意。已有关系不能换人。 |
| `changes.roles[].character_ref` | 每项必填，人物短引用 | 选已核实的这个人。姓名、称呼、原文片段和人物稿号都不能代替人物引用。 |
| `changes.roles[].role` | 每项必填，非空文本 | 写这个人在本层关系中的角色，如“师父”“徒弟”。单方爱慕可以写“爱慕者”和“被爱慕者”，不替对方回应。 |
| `changes.terms` | 可选，非空文本 | 写适用事项、限制、例外或各自承担的责任。修改时写清改后仍适用的条件。 |
| `changes.public_account` | 可选，非空文本 | 写明在什么场合、向谁、用什么身份或说法。对外这样说，不能推定听者已经相信或知道实情。 |

**仅在 10C-2 允许清除指定错项时**，对实际可清除的 `terms` 或 `public_account` 开放 `null`，并在该字段说明后附以下一句。

> 作者明确要求去掉这整项误记时才填 `null`。只错了一部分就写修正后的完整内容。未涉及的字段省略。

<a id="propose-new-relationship"></a>

#### 18.12.1 10C-1 提交新关系稿 · `propose_new_relationship`

**能力用途**

> 给两个已认准的人物提出一层可以单独成立的关系。可以把书中已有依据的关系首次整理成稿，也可以在委托内提出新设想。两人原有的其他关系照旧。

**使用条件**

> 双方身份清楚，需要单独交付这层关系时使用。同一层已有正式记录，原来记错用关系纠正，后来改变用关系演变。没查到旧记录，先看查过的范围。只想写一场戏、核对称呼或讨论感情时不用交关系稿。

**操作方法**

> 核对双方和已有关系，写清各自的角色。按需要补充成立时间、限制和公开说法。区分已有依据与新构想。一次授艺不能直接认定拜师，一方动情不能直接认定相爱。读者第一次看见这层关系时，它可能早已成立。

**参数**

用 §18.11.1 的五项交付字段、本节关系内容字段及下表。无 `operation`、`relationship_ref`。首次建立和沿未采用的同一份新关系稿继续修改都使用此入口。后者沿已读原件恢复双方和未改内容。稿件已正式采用后需要修改，先核实新的正式目标。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `changes` | 首次必填非空对象，必须有 `label` 和 `roles`。沿稿只改时间时可省略，否则至少一项 | 首次提交写关系名称和双方角色。沿同一份新关系稿修改时只交改动，保留原来两个人和未改内容。 |
| `at_ref` | 可选，故事时点引用，与 `when` 互斥 | 有准确的成立时点才选。不要用首次出场、发现秘密或作者提出设想的时间代替。 |
| `when` | 可选，非空文本，与 `at_ref` 互斥 | 没有准确时点时，用故事中的事件、时段或条件说明何时成立。起点不明且无需补定时省略，不编日期。 |

**结果解释**

> 核对稿中两个人、角色方向、新增的关系、成立范围和依据。已交稿只说明这份提议可供审阅。不能据此声称正式关系已建立、双方已知情或相关情节已经写进书里。

**审阅示例，不发送。** 赵衡 C8 和沈砚 C3 已是师徒。M5 是稿中沿用的护送安排。秘密盟约和掩饰身份是新构想，关系开始取决于双方签押。

```json
{"changes":{"label":"护送盟友","roles":[{"character_ref":"C8","role":"领船人"},{"character_ref":"C3","role":"押货人"}],"terms":"两人只在这趟护送中互保。","public_account":"在渡口只以东家和账房相称。"},"when":"双方在船单上签押后","proposal_note":"沿用已有护送安排。秘密结盟和渡口的掩饰身份是新建议。","used_materials":["M5"],"request_confirmation":false}
```

沿作者手改的未采用新关系原稿 D2，只改公开说法。假设没有采用独立材料。

```json
{"base_delivery_ref":"D2","changes":{"public_account":"在渡口只说是同船的客商。"},"used_materials":[],"request_confirmation":false}
```

<a id="propose-relationship-correction"></a>

#### 18.12.2 10C-2 提交关系纠正稿 · `propose_relationship_correction`

**能力用途**

> 提议纠正一项对当时情况的错误认定。可以改正其中写错的内容，也可以撤下整项误认。纠正记录不会给故事增加一次关系变化。

**使用条件**

> 已读到需要纠正的正式关系记录，原来记错或作者要追溯改定时使用。原来成立、后来才改变，用关系演变。自己理解错了就改正解读。某段话认错了人，先纠正该处归属。若只改未采用的关系稿，沿原稿修改。

**操作方法**

> 对照原记录、出处和作者的取舍，认准双方、关系层及需要纠正的那一项。改错一处就保留其余内容。整项都不成立才撤下。只误记了一次解盟，就只选那次解盟，保留原盟约。证据减少不等于原认定必然错误。旧正文若有冲突，指出具体差异，不顺带改写。

**参数**

使用 §18.11.1 和下表。`correct` 才可用上述关系内容字段。时间纠正针对目标标明的原起点、某次转折或终点，应用不能唯一指明所改位置时先让主创定位。不能把本次更正的日期当成故事时间。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `relationship_ref` | 须确定一个已读、可纠正的目标，应用未明示绑定时必填 | 选要纠正的原认定。看清范围是整层关系、某个阶段还是某次转折。只错了一次转折时不能选整层关系。 |
| `operation` | 必填，`correct` 或 `retract`，只列可用项 | `correct` 改正所选记录中写错的部分。`retract` 撤下整项误认，只影响所选认定，不填改后内容或时间。 |
| `changes` | 仅 `correct`，非空对象。只纠正时间时可省略 | 只写需要纠正的字段，保留当时成立的内容。写反角色可改正双方分工，不能换成另一个人。 |
| `at_ref` | 仅 `correct`，可选故事时点引用，与 `when` 互斥 | 核对要改的是成立、变化还是结束时间，选原本应记的故事时点。 |
| `when` | 仅 `correct`，可选非空文本，与 `at_ref` 互斥 | 没有准确时点时，写原本应记的时段、事件或条件。只知道先后，就保留这个限度。 |

**结果解释**

> 核对原认定、拟改内容或拟撤下的范围，以及仍然保留的事实。撤下误记的盟约不等于两人后来解盟，也不说明两人是敌人。撤下误记的解盟不证明此后一直结盟。原文、其他名分和独立依据各自保留。

**审阅示例，不发送。** 各例独立。L7 是正式护送盟约。M6 是已核过的原约条款。修正误记的经营范围。

```json
{"relationship_ref":"L7","operation":"correct","changes":{"terms":"两人只约定共同护送船队，不参与彼此经营。"},"used_materials":["M6"],"request_confirmation":false}
```

L8 明示指向“护送盟约的成立时间”。M7 证明成立时间应为双方签押后 At2。只改这一处时间。

```json
{"relationship_ref":"L8","operation":"correct","at_ref":"At2","used_materials":["M7"],"request_confirmation":false}
```

M8 是作者明确的“从没结盟”。L7 明示为整层护送盟约的误认。

```json
{"relationship_ref":"L7","operation":"retract","used_materials":["M8"],"request_confirmation":false}
```

M9 说明渡口那次解盟是误传。L9 仅指向“渡口解盟”这一次转折。应用若只能定位整层关系，不能借 L7 代办。

```json
{"relationship_ref":"L9","operation":"retract","used_materials":["M9"],"request_confirmation":false}
```

<a id="propose-relationship-change"></a>

#### 18.12.3 10C-3 提交关系演变稿 · `propose_relationship_change`

**能力用途**

> 为原先成立的一层关系拟一次变化或结束。写清从何时起有何不同，让作者能对照变化前后的情况。

**使用条件**

> 已读准原关系，需要单独提出一次故事中的转折时使用。原认定有误时用关系纠正。另添一层独立关系时用新关系稿。只想安排剧情或写一场决裂时不用交关系稿。有人得知真相或改变看法，也不能据此认定双方关系已经改变。

**操作方法**

> 选准关系和变化前的阶段。说明从哪件事之后或什么条件下开始变化，再写此后改变的部分。只改对外说法就保留真实名分。只有提议结束这层关系时才选 `end`。保留早先的历史、其他关系和未了责任。把已经发生的转折与这次提议的安排分开。

**参数**

使用 §18.11.1 和下表。只有 `change` 可用上述关系内容字段。两种操作都要有时间分界。应用已明示绑定分界时不用重复传，否则在 `at_ref` 与 `when` 中选一。

| 字段 | 类型与使用条件 | 发给模型的字段说明 |
|---|---|---|
| `relationship_ref` | 须确定一层已读关系和原阶段，应用未明示绑定时必填 | 选这次发生变化的关系及原阶段。解盟只选盟约，不能同时解除师徒名分。 |
| `operation` | 必填，`change` 或 `end`，只列可用项 | `change` 让同一层关系进入新阶段。`end` 从指定分界起结束这层关系，保留以前的历史，不填改后内容。 |
| `changes` | 仅 `change`，必填非空对象 | 只写此后发生变化的部分。恢复原约时写明恢复哪些约定。只改公开身份时只写新的对外说法。 |
| `at_ref` | 故事时点引用，与 `when` 互斥 | 选能标清变化前后的故事时点。不要把作者改稿、读者得知或旁人听说的时间当成变化时间。 |
| `when` | 非空文本，与 `at_ref` 互斥 | 没有准确时点时，写清从哪件事之后或哪个条件满足时起改变。尚未发生的条件保持为条件。 |

**结果解释**

> 核对变化前的关系、分界、此后延续或结束的内容。交出演变稿不表示转折已经发生。结束一层关系不会抹去过去，也不会自动解除其他责任、改变人物所知或改写正文。

**审阅示例，不发送。** L7 是已读的正式盟约。M10 是新约依据。At8 指向过江重订条款后。作者要求看一版并决定，选完还要接着写。

```json
{"relationship_ref":"L7","operation":"change","at_ref":"At8","changes":{"terms":"此后只共同护送药材，不再护送其他货物。"},"used_materials":["M10"],"request_confirmation":true,"after_answer":"continue"}
```

盟约仍有效。M11 是两人在渡口假装决裂、掩护船队的安排。只有对外说法改变。

```json
{"relationship_ref":"L7","operation":"change","when":"两人在渡口当众摔杯后","changes":{"public_account":"在追兵面前，两人声称盟约已断。"},"used_materials":["M11"],"request_confirmation":false}
```

M12 是作者要求拟定的终止条件，尚无货物交清的依据。只交终止稿，不填 `changes`。

```json
{"relationship_ref":"L7","operation":"end","when":"最后一船药材交清并由双方签收后","used_materials":["M12"],"request_confirmation":false}
```

#### 18.12.4 仅在相关情况出现时返回的提示原文

沿用 §18.11.6 的取材引用无效或缺页、无法核实手改底稿、档案或关系版本变化、对象或方向未明、同一对人物多层关系、变化缺时间、没有实际差异、已交稿未能提问、已有待答题、无法确认是否已交付、当前引用不适用共 11 条原文。新增下表四条。只返回与实际结果相符的提示和真实可用的下一步，同一原因不重复发送。确认题、正式处置和交付的实际结果按[统一交付](#p1-unified-delivery-tool-contract)分别回报。

| 情况 | 发给模型的提示 |
|---|---|
| 同一层已有记录 | 已有这一层关系，本次未交新关系稿。先核对原记录。原认定有误再提纠正，后来才改变再提演变。 |
| 只有线索或未采用稿 | 还没有可供本次修改的正式关系目标。可回查原文或沿指定稿继续修改，不能用人物引用、取材引用或稿号替代。 |
| 无法单独选中错项 | 本次未交纠正稿。当前目标包含仍然成立的内容。请定位具体错项，不能为撤下一次误记而撤下整层关系。 |
| 纠正与演变均可选，需辨明分界 | 先核对原来的依据和后来的变化。若仍无法判断，且会影响保留哪段历史，只请作者确认当初是否成立。 |

#### 18.12.5 设计依据、应用责任与实施状态（不发送）

**主创判断。** 同一对人物可以既是师徒又是盟友。主创判断是正式关系、单方认知、发言、表演还是创作设想。只改一场戏的写法时直接写稿。只需解释已写内容时使用现有材料，无须为取材先建关系档。已确认的作者原话按原范围沿用，不要求重复表决。要求同时变更数项并整体取舍时保留组合意图，缺少整体处置能力时不能擅自分开生效。

**减少选错的方式。** 建立只认两个真实人物，无需选择动作。纠正和演变各自只认原关系，只有改双方角色时再列原两人。纠正只有部分改正和撤下整项两个范围。演变只有此后继续和此后结束两个结果。只在当次能准确展示目标和后果时提供相应选项。只读资料不授予交稿或正式写入资格，缺少原目标不自动切到新建。没有事实依据时仍可在作者委托内提出明确标注的新构想。

**Application 统一提供。**

- 绑定本书、当前会话和委托、真实人物、关系及原件版本。正式资料在同书授权范围内共享。历史交付保留来源，旧会话临时选择和授权不能带入本次。不同作品不共用人物、关系和材料短引用。模型不填写内部编号、版本、旧值或授权标志。
- 复用[09D](#read-character-relationships)中的关系与转折依据。确认能定位已读的正式目标后，才给本次相应提案提供 `relationship_ref` 或明示绑定。可读的 `relations`、`turning_points`、当事人说法和整理摘要不天然具备可改身份。给模型的选择标明双方、关系层、阶段、所指事实和可改范围。整层关系与一次转折分别列出。只改时间时明确所改的是哪一次成立、变化或结束。不能靠模型在备注里说明来缩小实际目标。是否需要请作者澄清由主创根据证据判断，应用不从关键词推定作者意思。
- 交付底稿、实际取材、正式关系和故事时点分别核对。沿未采用的同一稿修订时读取作者指定的版本，保留手改。旧目标失效先重查，不覆盖新版本。沿原件改文案不能暗中切换从未成立和后来结束两种效果。已交付的原稿要由作者采用或舍弃时沿[正式处置](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)，不为执行决定重交一稿。
- 共用回执按 §18.11.1 和 §18.11.7。已交付时返回真实原件、双方、原有内容、提议差异、影响时期与保留范围。撤下误认保留旧原件与更正依据。条件未满足时不得报为已经发生。实际采用另核原话或合法选项、当前版本、依赖和事务回执。后继查阅应能从任一方看到同一事实，并能分别回答转折前后是什么关系。
- `correct` 至少改一项内容或一个原时间。`retract` 不接内容和时间。`change` 需要改变的内容及分界，恢复同一盟约也保留中断期。`end` 只需分界。已明确绑定的目标或分界可免填，应用不从“最新”、当次章号或空字段猜测。对只有一次误记的转折，只有能够单独定位并核实后果时才允许撤下。不确定的后续阶段保留待核，不自动恢复或否定其他阶段。

**六个人物模型在这里如何分工。**

| 依据 | 关系提案应处理的部分 | 保留在原职责中的部分 |
|---|---|---|
| [35 长期资料](../domain/35-character-profile.md) | 使用同书已核实的双方身份 | 另创新人归 10A，补传和改档归 10B。无小传不等于没有身份，未采用的人物稿不能充当身份 |
| [36 经历](../domain/36-character-experiences.md) | 共用事件可支持一项转折 | 言行、归属、旧章和各人的经历分别保留。撤下误认的盟约不抹掉同船的经历 |
| [37 关系](../domain/37-character-relationships.md) | 一层关系、两方角色、范围、条件、对外说法与关键变化 | 不由一方推断另一方的回应，不用假决裂结束真盟约，不把并存的其他名分一并变更 |
| [38 动态状态](../domain/38-character-dynamic-state.md) | 提议生效范围和分界 | 09E 核对条件是否真的满足。约定抵达即结束，不证明船已到岸 |
| [39 认知与信息差](../domain/39-character-knowledge-and-information-gaps.md) | 区分真实名分与对外宣称 | 09F 分清谁听说、谁相信、读者何时知道。揭示后移不改变血缘成立时间 |
| [40 成长与弧光](../domain/40-character-growth-and-arcs.md) | 保留转折供主创比较前后选择 | 和解、再合作和弧光完成分别判断。恢复一次合作不能自动确立信任已经恢复 |

**现状与后续验证。** [现行工具](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L65)和[人物提案](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L7)未提供这三项关系能力。[B99](../../../tasks/slices/B99-character-and-faction-views.md) 仍为 CP0 设计，未形成供模型使用的独立关系处置链。不能用小传、剧情事实或两份独立人物稿替代。已确认的参数、转折选择、原件及回执仍待实施验证。任务排期、权限和运行时不变。

后续按 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review) 对照同一对师徒兼盟友的不同委托。检查实际送达的选项、首次选择、原件及手改、错误时的反馈、真实授权与回执，再从双方分别读回改变前后的关系。用同名异书、旧会话原稿和只改公开说法核对隔离与主体。示例只是设计推演，不能证明实发或误用率已经降低。

<a id="character-passage-instructions"></a>

### 18.13 第三组 · 13、14A–14C 人物经历整理与纠正（2026-12-27 定稿）

**目标与范围。** 让主创写下一场戏时能找到当时的原句，知道谁亲历、谁只听说、谁还不知道。作者指出一处写错，后续创作能沿用纠正，同时保留其余出处。沿[四项工具原则](#authoring-tool-design)、[人物经历定稿](../domain/36-character-experiences.md#33-修改时先找错在哪里)、[原选段与纠正设计](#character-tool-boundaries)及[人物选段的来源与效力](VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物选段的来源与效力)。作者确认本节四项工具整体定稿，包含各项指令、共用指令、参数、结果解释与条件提示。§18.5、§18.6 仅供对照。实施后不并列开放原合并纠正工具。14C 仅限能与作者原话分开的 AI 概括，尚无独立运行入口。

| 当前问题 | 唯一入口 | 一次成功的结果 |
|---|---|---|
| 这处值得回查的言行还没留下 | [13 整理一处](#record-passage-instructions) | 留下一处有出处的人物言行及一句概括 |
| AI 把这处言行算错了人，主创由原文发现 | [14A 撤下 AI 误认](#retract-ai-attribution) | 撤下该项 AI 归属，保留未定，不另指一人 |
| 作者已明确纠正这一处所指 | [14B 落实作者纠正](#apply-author-attribution) | 只按作者原话撤下、改指或恢复该处归属 |
| 人没认错，AI 却把“取出钱”写成“交了钱” | [14C 更正 AI 概括](#correct-character-passage-summary) | 仅更正一句整理文字，人和原段不变 |

**指令如何组成。** 每项的「能力用途」「使用条件」「操作方法」「结果解释」四段引文依次组成工具的 `description`，再附一次下方共用原文。参数表右列为逐字段的说明原文，中列限定类型、是否必填和当次可用的字段。14B 只展示可办的操作及对应说明。§18.13.5 右列只在命中实际情况时返回。设计理由、编号、核对表、示例和应用责任不发送。四项都沿真实整理回执生效，不传提案的取材、底稿或确认参数。

**四项共用指令原文**

> 一次只处理一处人物言行。只用本书本次提供且仍有效的引用，分清原文、AI 整理和作者纠正。只查资料或只需改正自己的回答时，不改整理记录。不要借整理改正文、人物档案、正式关系或全书设定。
>
> 按实际回执说明改了哪一处、什么仍未确定。没有变化就不要重复提交。依据已变先重读，结果未知先回查。后续写稿用到这处经历时，核对当前原文和作者对该处的纠正。

**示例背景，不发送。** 沿[许澄典当镯子](../domain/36-character-experiences.md#4-同一件事的三个视角)的虚构书稿。第四章跑堂的向弟弟转述典当一事，弟弟回屋取出银子。第八章弟弟才亲眼看到当票和金额。下文每例分别假设一次真实可选的材料和记录状态，互相独立。O4 是第四章一次有效的读章结果，t4 是其中的完整文字段。E1 等是人物经历查阅提供的单处归属引用，A2 是一次有资格用于当前纠正的作者发言。示例编号不能按规律生成。

<a id="record-passage-instructions"></a>

#### 18.13.1 13 整理一处人物言行 · `record_character_passage`

**能力用途**

> 从已读的正式正文中留下一处值得回查的人物言行，附一句简短概括。以后可以从这条整理找到当时的原文和必要的称呼依据。

**使用条件**

> 原文足以辨明所指，且作者要求整理或你判断对后续创作有用时使用。人物可以没有小传。只见姓名、检索摘要、试稿或未来安排时不提交。已有这一处记录时，归错人就纠正归属，概括失真就更正概括。

**操作方法**

> 从同一次读章返回的一页中选完整言行段。段中没有该人物的称呼时，再选同页的称呼依据段，读清两段之间的语境。不能凭同名或相邻认人。用原称概括此人做了什么、经历了什么或听谁说了什么。保留否定、条件和进展，不把转述当亲见、打算当完成，也不补写动机。

**参数**

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `observation_ref` | 必填，正式读章结果引用 | 选本次已读、仍有效的 `read_chapter` 正文页。搜索片段、章号和续读标记都不能代替。 |
| `segment_ref` | 必填，该页完整文字段引用 | 选实际言行所在的完整 `text` 段，不选标题、分隔或只返回一部分的段落。 |
| `name` | 必填，非空文本 | 照原文填写能指明这个人的姓名或称呼。不要填人物编号、单独的代词或推测的真名。 |
| `name_ref` | 言行段没有所填称呼时必填，同页完整文字段引用 | 选同一页中出现该称呼并能说明所指的完整文字段。言行段已有这个称呼时省略。证据不足就先不记。 |
| `event` | 必填，非空文本 | 用一句话概括这个人在这一处的经历。分清谁说、谁听、谁做，以及事情到了哪一步。原句由应用保留。 |

**结果解释**

> 成功只表示这一处已有可回查的整理。原文中的称呼不证明正式身份或长期别名，一处整理也不代表全章经历齐全。已被否定的归属不能换个说法重新添加。

**示例，不发送。** t4 已出现“弟弟”，直接选言行段。

```json
{"observation_ref":"O4","segment_ref":"t4","name":"弟弟","event":"弟弟从跑堂的口中听说姐姐当了镯子，随后回屋取出积蓄。"}
```

另一个版本把称呼与动作分在同页两段。t2 写“弟弟独自回了里屋。”t3 写“他从床板底下取出了攒下的银子。”两段与中间语境共同支持所指。O5 仅为这个例子提供。

```json
{"observation_ref":"O5","segment_ref":"t3","name":"弟弟","name_ref":"t2","event":"弟弟从床板底下取出了攒下的银子。"}
```

<a id="retract-ai-attribution"></a>

#### 18.13.2 14A 撤下 AI 的一处错误归属 · `retract_ai_attribution`

**能力用途**

> 根据当前正文撤下 AI 认错人的一处归属。只排除这次误认，不指定替代人物。

**使用条件**

> 已查到仍有效的 AI 归属，并从同版原文和必要上下文查明归错了人时使用。只有疑问、没查到证据或人物同名都不足以撤下。作者已明确裁定的归属不能自行推翻。本次作者明确纠正时，用 `apply_author_attribution`。人对、概括错时只改概括。

**操作方法**

> 在人物经历中选准那一处，回读对应章的言行段和原称呼依据，说明哪处文字推翻了原归属。不要猜一个人补上，也不要用新增选段绕过纠正。原文与作者判断有冲突时保留两者，说明具体差异。

**参数**

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `target_ref` | 必填，已读且可自纠的有效归属引用 | 选 `read_character_experiences` 中认错人的那条有效记录（`authority=agent`）的 `ref`。不要选人物、整章、正文段或已撤下的记录。 |
| `chapter_observation_ref` | 必填，正式读章结果引用 | 选当前同一章的 `read_chapter` 正文页。该页要同时包含原言行段和原称呼依据段，两者可以是同一段。 |
| `correction` | 必填，非空文本 | 简要说明原文哪里表明这次归错了人。只写能核实的依据，不把自己的解释冒充作者原话。 |

**结果解释**

> 撤下成功后，这条归属不再作为该人的有效经历。原段、同段其他人的经历和其他同名处都保留。撤下不代表这个人没在场，也没有确认另一人。

**示例，不发送。** 假设 E2 把取出银子的动作归给跑堂的。第四章的直接主语明确。此次无作者归属裁决。

```json
{"target_ref":"E2","chapter_observation_ref":"O4","correction":"原文写的是弟弟回屋取出积蓄，跑堂的只说了听来的消息。"}
```

<a id="apply-author-attribution"></a>

#### 18.13.3 14B 按作者原话纠正一处归属 · `apply_author_attribution`

**能力用途**

> 把作者对一处已整理言行的明确纠正落实到那条归属。按原意撤下、改指或恢复，保留作者原话和书中原段。

**使用条件**

> 已经查到具体记录，本次作者明确说这处不属于谁、应当属于谁，或撤回原来的否定时使用。讨论可能性、试写要求、人物台词和你自己的推断都不能当作作者纠正。只要求改概括或正文时不用本工具。

**操作方法**

> 核对这一处的原称、当前归属、已撤下的归属和作者原话。只否定就只撤下。明确指出另一人就一次改指，即使正文没写出新称呼。作者明确撤回旧否定且没有其他有效替代时才恢复。已有替代人物时，作者再次改口要选现在有效的归属。保留否定、条件及范围，不把这一处扩展成全书别名或另记一份长期取舍。

**参数**

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `target_ref` | 必填，已读的具体归属引用 | 从 `read_character_experiences` 选择这处归属的 `ref`。有效归属看 `passages`，已撤下归属看 `rejected_attributions`。已有有效替代时不要从旧记录另起一条。 |
| `operation` | 必填，按目标状态提供有效枚举 | 从该记录的 `author_operations` 选择实际允许的动作。`retract` 只撤下所选归属。`replace` 按作者明确指出的人改指。`restore` 在作者明确撤回先前的否定时恢复所选原归属。 |
| `author_content_source_ref` | 有多条合格来源可选时必填，唯一来源已明示绑定时省略 | 选作者在本次委托中亲自作出这项纠正的发言。历史讨论或别人的转述不能代替。 |
| `statement` | 必填对象 | 选择足以说明这一处纠正的连续作者原话，保留否定、条件、地点及所指范围。 |
| `statement.quote` | 必填，非空原文 | 从所选作者发言中原样摘取，不改写。改指时包含新称呼和能说明纠正意图的上下文。 |
| `statement.occurrence` | 同一引文在发言中重复时必填，正整数 | 这段引文在整条作者发言里第几次出现，从 1 开始，重叠也计入。 |
| `replacement_name` | 仅 `replace` 必填，非空文本 | 从选中的纠正原话中原样取出新人物的姓名或称呼，只填称呼本身。不能填整句、动作、编号或自行推断的名字。 |
| `replacement_occurrence` | 仅 `replace` 且新称呼在所选引文中重复时必填，正整数 | 新称呼在 `statement.quote` 内第几次出现，从 1 开始，重叠也计入。 |

**结果解释**

> 按回执区分撤下、改指和恢复。撤下不确认另一人。改指时旧归属撤下，新归属只对这一处有效。恢复只恢复所选归属。回查时分清原文称呼与作者指出的人，不能仅凭这次纠正就说新名字已写进正文。

**示例，不发送。** 只否定 E2，把本次真实作者发言中的有效原话保留下来。来源已由应用唯一绑定。

```json
{"target_ref":"E2","operation":"retract","statement":{"quote":"第四章回屋取钱的不是跑堂的。"}}
```

明确改指。作者说清此处是许安，书中原称没有“许安”也可以。一次提交，不能先撤下再补选。

```json
{"target_ref":"E2","operation":"replace","author_content_source_ref":"A2","statement":{"quote":"第四章回屋取钱的是许安，别算到跑堂的头上。"},"replacement_name":"许安"}
```

恢复。假设 E3 是此前已撤下的“弟弟取钱”，现在没有其他有效替代。作者明确撤回原否定。

```json
{"target_ref":"E3","operation":"restore","statement":{"quote":"我撤回刚才的否定，第四章取钱的确实是弟弟。"}}
```

两种出现次序的范围不同。假设作者整条发言为“许安在前厅，后院关门的也是许安。上一回我只说了前厅，这次两处都确定。许安在前厅，后院关门的也是许安。”E6 已明确指向后院关门的原有误认，选第二段重复原话中的后一个“许安”。

```json
{"target_ref":"E6","operation":"replace","statement":{"quote":"许安在前厅，后院关门的也是许安。","occurrence":2},"replacement_name":"许安","replacement_occurrence":2}
```

<a id="correct-character-passage-summary"></a>

#### 18.13.4 14C 更正一处 AI 言行概括 · `correct_character_passage_summary`

**能力用途**

> 人物和出处都对，只有 AI 对这处言行的概括失真时，更正这一句话。保留原归属、原文、称呼依据和作者纠正。

**使用条件**

> 已读到明确可改的 AI 概括，并能从当前原文核实具体偏差时使用。显示在 `event` 里的文字也可能是作者原话，不能仅凭字段名修改。归属有误先处理归属，回查结果后再判断。只想润色、补故事、解释动机或修改作者原话时不用。

**操作方法**

> 对照原段、称呼依据和现行归属，用一句话写出修正后的完整概括。保留人物视角、消息来路、否定、条件和实际进展。只修正原文能支持的偏差，不把后文才知道的内容带回当时。不能借改概括换人，也不要撤下归属或重新选段。

**参数**

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `target_ref` | 必填，已有有效归属引用，必须能定位唯一可改的 AI 概括 | 选 `read_character_experiences` 中明确提供给本工具的那条记录的 `ref`。核对人物和当前概括，不能选作者纠正原话或已撤下的归属。 |
| `chapter_observation_ref` | 必填，正式读章结果引用 | 选已核读的同章当前正文页，包含原言行段及必要的称呼依据。不要用旧概括证明新概括。 |
| `event` | 必填，非空文本 | 填修正后的完整一句话。写清当时实际发生到哪一步，不填修改理由、差异清单或作者未写的后果。 |

**结果解释**

> 成功只表示这一处的 AI 概括已更正。人物归属、原段、作者原话及其他出处都没有改变。没有独立可改的 AI 概括时，可以据原文更正这次回答，不能声称已修改记录。

**示例，不发送。** E1 对应弟弟，原 AI 概括误称“弟弟看见六两的当票后把钱给了姐姐”。第四章只写听闻和取钱。第八章的亲见另有出处。

```json
{"target_ref":"E1","chapter_observation_ref":"O4","event":"弟弟从跑堂的口中听说姐姐当了镯子，随后回屋取出积蓄。"}
```

#### 18.13.5 按实际情况返回的提示原文

以下右列为有相应事实时附带的提示。实际结果先说明是否办成、哪条记录受影响及其现状。应用只返回与本次结果相符的提示和可用入口，不把整表发给模型。未知结果不套用“未改变”。

| 真实情况 | 发给模型的结果说明 |
|---|---|
| 13 缺少称呼依据 | 这一处尚未整理。请核对同一页上能说明所指的完整文字段，不能仅凭相邻就认定人物。 |
| 13 同一处已有整理 | 已有这处整理，没有新增。请核对现行归属和概括，不要重复选段。 |
| 13 原归属已撤下 | 这项归属已被撤下，本次没有重新添加。请回查撤下依据，不要换称呼绕过纠正。 |
| 14 目标或分页不完整 | 尚未改动。请按原章查阅人物经历，读齐同版目标所需的内容。续读时只传 `cursor`，值取同一查阅工具上页的 `next_cursor`。 |
| 当前正式正文页不足 | 未取得同时包含言行段和必要称呼依据的有效正文页。请核对相应原章，不能把两次读章结果拼成一页。 |
| 14A 已有作者判断 | 这一处已有作者明确判断，未自行撤下。若与原文有冲突，分开说明原文和作者的纠正。 |
| 14B 原话未核实 | 未执行纠正。请核对本次作者发言及完整范围，不能用历史讨论或自己的解释代替。 |
| 14B 已有有效替代 | 当前已有另一项有效归属。若作者再次改口，请针对当前归属办理，不要恢复两项相互冲突的记录。 |
| 14B 新称呼选取不符 | 未改指。请从所选纠正原话中只取新人物称呼。称呼重复时，说明它在这段原话里第几次出现。 |
| 14B 作者确认已由 AI 撤下的一项 | 这一处仍处于撤下状态，已记录作者的明确否定。没有确认其他人物。 |
| 14C 没有独立的 AI 概括 | 未改概括。当前没有可单独更正的 AI 文字，不得覆盖作者原话。 |
| 14C 概括未变 | 当前概括与提交内容相同，没有产生修改。 |
| 所据版本或归属变化 | 本次未改动。请重读现行记录与有关出处，再判断还需不需要改。不要直接沿用旧引用。 |
| 引用不属于本次可用范围 | 本次没有处理该引用。请从当前作品本次可用的材料重新定位，不要借用别处的编号。 |
| 无法确认执行结果 | 先回查原记录和实际回执。仍未核实时说明结果未知，不要重复提交或声称已经办成。 |

#### 18.13.6 现有能力与本次调整（不发送）

**先看已有证据。** [实发的选段指令](../notes/2026-12-26-tool-instructions.md#tool-record-character-passage)和[实发的归属纠正指令](../notes/2026-12-26-tool-instructions.md#tool-correct-character-passage)有两个入口。[第 39 章的实际选段样本](../notes/2026-12-27-character-experiences.md#L47)中，t22 缺少称呼依据时未整理，随后加上同页 t59 才成功。成功证明原文与称呼可核验，人物所指仍需主创判断。[B48 第 18、19 轮](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L228)已有单处撤下、恢复、改指、其他同句及迟到整理的限域验证。以下核对基线为 `4062e5eb`。本次只审指令，没有复跑实窗或替换实发工具。

| 工具 | 当前实现 | 定稿的调整 |
|---|---|---|
| 13 | [选段声明与读章核验](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L10)、[选段原文和语境](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)已有五个字段。应用复制原句、核称呼、原段、必要上下文及版本 | 保留名称和参数。明确只处理一人一处，别把说法写成事实。只在真实可回查时说明已整理。重复选取不能用来替换概括 |
| 14A | [原纠正入口](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L60)已有无作者来源时的撤下分支，核[原文页和作者优先](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L221) | 单独声明。应用固定为撤下，保留读章依据和具体理由，不收作者凭据、操作类型及替代人。只能撤下没有作者裁决保护的有效 AI 归属 |
| 14B | [作者取证、替换与恢复](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L149)及[当前输入资格](../../../apps/novel_application/lib/novel_application/author_input.ex#L15)已经存在 | 同一处作者裁决的三种后果共用此入口。按状态限定选项，取消 AI 自纠字段。唯一明确的合格发言由应用绑定。选择连续原话，重复时标明出现次序。应用处理实际字节位置，不让主创计算 |
| 14C | [当前展示](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L154)在作者改指另一称呼时可能直接用作者原话填 `event`。[人物页](../../../frontend/src/components/archive/PeoplePanel.tsx#L237)也消费这一值。当前没有独立的概括修订入口 | 仅当能识别一处独立的 AI 概括、核实已读版本与原文、保留作者纠正、实际更新并读回时才提供。允许主创纠正有据偏差，不要求作者逐条批准。无法确认文字来源时只更正当次理解 |

**为什么保留 14B 的三种操作。** 三种操作共同解决作者对同一处人物归属的裁决。主创读懂原话，应用提供合法后果。作者明确改指时，一次真实回执同时记录原归属撤下和新归属成立。拆成先撤再加会出现只做完一半的情况。主创自行撤错与执行作者纠正所需的依据不同，因此保留 14A 和 14B 的独立入口。

| 记录的真实状态 | 14A | 14B 在本次确有对应作者原话时 | 14C |
|---|---|---|---|
| 仍有效的 AI 归属，作者未作相反裁决 | 有原文反证可撤下 | 只否定用 `retract`，明确另一人用 `replace` | 人对且有独立 AI 概括时可改 |
| 已有作者明确恢复或指定的有效归属 | 不提供 | 作者再次改口，针对现行归属撤下或改指 | 只改能与作者原话分开、且与作者纠正相符的 AI 概括 |
| AI 已撤下且无有效替代 | 不提供 | 可记录作者对原归属的明确否定、明确恢复或改指 | 不提供 |
| 作者已否定且无有效替代 | 不提供 | 可按原话明确恢复或改指。重复相同否定不重复登记 | 不提供 |
| 旧归属已撤下且有有效替代 | 不提供 | 不能从旧项恢复或再改指。选现行归属办理 | 不改旧项 |

**Application 的承接边界。**

1. **作用域。** 应用绑定当前作品、会话、任务、实际请求、已读出处及版本。按[正式书稿与已提交结果](../../../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex#L98)汇合本书有效整理。同书其他会话可以重新查阅有效结果，不能直接沿用旧请求的临时引用或授权。不能用另一本书里的同名人物或同号段落。本次不要求模型填内部编号、原文哈希或权限开关。
2. **两种读口。** [07](#read-chapter) 的正式正文页提供真实文字段及 [`author_attributions`](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L167)。[09C](#read-character-experiences) 从[有效与已撤下的整理](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L342)选出具体归属。前者用于 13 选段和 14A、14C 核文，后者用于 14A–14C 定位。14B 的权限来自作者的局部纠正与已读目标，新称呼不必出现在原章。已有合格材料可直接用，不强求重复阅读。正文页不足时不能拼接两次观察。仅查到整理不能替代正式创作的原文依据。
3. **已读范围和版本。** 当前合并纠正还要模型填写人物经历档案的 `observation_ref`。按 §18.6，拟由应用从本次所选 `target_ref` 恢复实际档案观察，无法唯一核实时先查，不默认取最新。目标完整出现时不要求读全书。[拆开的长条目](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L121)保留按章读齐同版分页、目标引用确实出现的要求。查阅续页仅用[统一 cursor](#model-tool-cursor)。写入工具不接游标。不能用人物档案、部分搜索命中或仅有标题的索引代替完整目标。
4. **两种原话选择。** [`AuthorInput`](../../../apps/novel_application/lib/novel_application/author_input.ex#L63) 核本书当前会话中能用于本次决定的已提交输入。保留本次实际合格的发言或答复，讨论中的试写、旧会话和仅本轮临时答复不能自行转为作者授权。用[原文定位](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L42)分别核引文在发言中的位置、新称呼在引文中的位置。不能把整段纠正原话当新姓名，不能把当前有效归属的称呼重新提交成同值改指。此处摘录仅用于核对具体纠正，作者无须按模板发言。
5. **保护作者纠正。** [同一处的结果合并](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L51)区分作者裁决和 AI 整理。相同句子在不同处出现、同段内不同人的各自行动分别保留。后到的后台整理不能恢复作者已否定的归属。正文改写、删除、脱挂或必要上下文变化后按[原定位规则](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L97)重核，仅在原段及必要上下文仍完整、唯一可定位时沿用，保留其他独立出处。正文变化导致旧记录失效时不虚构一次纠正。
6. **概括单独生效。** 09C 的 `ref` 仍只指该处归属。14C 复用 `target_ref`，由应用核实该归属下唯一可改的 AI 文字及实际已读版本。归属引用本身没有绑定概括内容，不能只查同一 `ref` 或只比正文版本。不能凭 `event` 非空、字面不同或没有展示作者标记就认定可改。若人和概括都错，先按相应权限处理归属，再回查现行结果。已撤下、当前展示的是作者原话、目标不唯一或概括版本已变时不改。确有独立概括才使用 14C。后续整理、作者改口和重新打开时分别保留各自有效的内容。无需为新概括另造一份人物经历。比如“弟弟听说”误写成“弟弟亲见”，属于同一人经历方式的误记。若实际要把弟弟的动作从跑堂的名下移走，须先处理归属。
7. **真实回执和消费者。** 本次只处理整理结果。成功应能核对章位、所选位置、现行归属、所改内容及来源，保留原文、旧认定与实际纠正的区别。区分没有变化、未执行和结果未知。模型自然答复、请求受理、工具调用名均不能替代真实结果。沿[后台整理](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L25)仅共享选段字段和依据核验，后台仍交 `submit_review`，无主创纠正权。实施时同步核对[现行会话提示](../../../apps/novel_application/lib/novel_application/session_history.ex#L33)、旧工具失败指引、实际回执读取、人物页和后继请求，不并列提供新旧纠正路径。

#### 18.13.7 六个人物模型与创作效果（不发送）

| 模型 | 整理给后续创作留下什么 | 不据此推定什么 |
|---|---|---|
| [35 长期资料](../domain/35-character-profile.md) | 当时的原称、局部所指及实际出处 | 正式身份、长期别名、小传和全书同名合并 |
| [36 经历](../domain/36-character-experiences.md) | 一个人、一处经过和证据。区分行为、遭遇、听闻、目击和仅被提及 | 22 项资料按创作需要取用。多次转述不增加事件次数，也不靠选段自动合并跨章事件 |
| [37 关系](../domain/37-character-relationships.md) | 许澄请何婶保密，何婶接过当票 | 何婶已经答应或后来泄密。独立关系提案归 10C |
| [38 动态状态](../domain/38-character-dynamic-state.md) | 弟弟当时取出积蓄 | 银子已经交给姐姐或后来仍在弟弟手上 |
| [39 认知与信息差](../domain/39-character-knowledge-and-information-gaps.md) | 第四章听说典当，第八章亲见票面六两 | 第四章就知道金额、姐姐知道弟弟已经听说 |
| [40 成长与弧光](../domain/40-character-growth-and-arcs.md) | 保留这一次选择、动作和后续是否付诸行动的线索 | 一次取钱足以断定人物成熟或一条弧光已经完成 |

**后续验证。** 沿 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review)、[VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run.md#人物查阅的桌面验证)、[B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) 与 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 核实实际工具选择、来源、版本、授权、回执、重开及后继请求中的有效内容。用同句两处、作者改指后再次改口、迟到整理、当前原文变化、角色归属正确但概括错误等场景交叉检查。最后看作者接着写第四章时，弟弟能否保留听说与亲见的区别，且不会无据说出票面金额。设计示例和旧入口的验收不能证明这四份新指令已经实发或降低了误用率。

<a id="other-knowledge-tool-boundaries"></a>

### 18.14 第三组 · 非人物作品知识工具的职责划分（2026-12-27 作者确认方案 B）

**确认范围。** [十五项人物工具](#character-tool-boundaries)已经定稿。作者确认按[四项原则](#authoring-tool-design)将原 [09](#read-story-knowledge) 的非人物部分、[11](#propose-rule) 和 [12](#propose-plot-note) 划分为四项查阅和六项提案。风格规则与创作约束合查、分别提案。世界规则新增与替换分开。剧情事实与伏笔分别查阅、分别提案。本次确认十项能力的划分和职责边界。[世界观与世界规则资料模型](../domain/41-worldbuilding-and-world-rules.md)已另行定稿。[世界规则三项指令](#world-rule-instructions)已整体定稿。[写作要求三项指令](#writing-rule-instructions)已整体定稿。09H、11C、11D 的资料边界见[写作风格与创作约束 35 项定稿](../domain/23-style-and-author-intent.md#writing-implementation-scope)。09I、12A 的[关键剧情事实 26 项](../domain/22-continuity-model.md#plot-implementation-scope)与 09J、12B 的[伏笔与悬念 30 项](../domain/22-continuity-model.md#foreshadowing-implementation-scope)均已按方案 C 定稿。[§18.17 四项工具级指令](#plot-and-foreshadowing-instructions)已整体定稿。未授权实施或调整排期。

#### 18.14.1 从创作问题出发

[主创兼任执笔与全书统筹](VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)。写旧章、续新章、核实矛盾时，要能分别回答四个问题。作品里的世界怎样运行，作者要求怎样写，书里已经发生了什么，还给读者留下什么疑问。主创可以据已有材料直接写作或讨论。只有确需单独审阅、长期复用一条资料时才交相应的稿。

[《西门听钟》实际观察](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565)有一个有用的区别。查正文时能确认赵叔说过钟倒走，后来作者才要求把这个说法拟成全书规则。另一份伏笔稿中出现了对刻字和伞来历的推测。以下用同一素材推演职责，新增情节均为例子。

| 这次需要处理的意思 | 应去哪里 | 不能顺带认定什么 |
|---|---|---|
| 赵叔究竟说了哪句话 | 06 找出处，07 读当前原文。只查证就到此为止 | 钟一定倒走 |
| 独立记下赵叔说过这句话 | 已记查 09I，确需新增事实稿才用 12A。只留赵叔这一处言行用 13 | 角色说法已经得到证实 |
| 钟为什么会倒走，要给读者留一个疑问 | 已有线索查 09J，拟独立伏笔稿用 12B | 预想的谜底已经确定或写入 |
| 在本书的世界里，城门落锁后西门钟会倒走 | 查 09G，拟新规则用 11A。若本就有一条旧规则需要整体替换，用 11B | 街坊都知道，或前文每次落锁都已描写 |
| 每次写钟声都用听者感受，避免旁白解释 | 查 09H，作为全书写法单独交稿用 11C | 钟的运行机制随写法改变 |
| 全书不得用倒转时间替主角消除选择的后果 | 查 09H，作为全书创作限制单独交稿用 11D | 世界里没有倒转时间的可能 |
| 第二卷末才让读者知道原因 | 揭示次序归 03A–03C，实际读者所见查 07、09F。已有作者决定按原范围沿用 | 伏笔已经回收，或故事里的事情到第二卷才发生 |

#### 18.14.2 目标、设计、任务和当前实现

| 层次 | 核实结果 |
|---|---|
| 产品目标 | 沿[愿景 §2.4–2.7](../00-vision-and-engineering-roadmap.md#iterative-authoring)，能从空白构思，也能在长篇中有据地续写、回改和接受作者改口。正文明确写出的事实直接可用，不要求逐条再建档 |
| 已有领域设计 | [34 §4.8–4.12](../domain/34-novel-element-field-priority.md#48-faction--organization--location) 区分世界资产、运行规则、事件和伏笔。[22 §8–9](../domain/22-continuity-model.md#8-foreshadowing) 已区分伏笔进展和世界硬规则。[23](../domain/23-style-and-author-intent.md#4-风格对象总览) 将风格样本、偏好、当次要求与反馈分开。领域有这些问题，不表示每一种都要建工具或已经可写 |
| 既有工具草案 | 09 用 `facet` 在多个档案中选择，移走人物后剩 `rules`、`foreshadowing`。11 既选三类规则又选新增或替换。12 在剧情事实与伏笔之间选类别。均为设计编号 |
| 任务进度 | [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run.md#人物档案与作者决定的实施方案) 承接当前方向、有效全书规则和大纲的主动供给及按需整理。[B55](../../../tasks/slices/B55-style-objects-and-consumption.md#作品风格的适配边界) 独立风格对象仍待真实编辑或比较需求触发。[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决) 保留长篇审读与作者裁决，[B56](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation) 保留自动判定伏笔回收等后续能力。当前排期仍为 [P1 连续创作观察](../../../tasks/NEXT.md#当前任务) |
| 现行声明与读口 | [实发查阅原文](../notes/2026-12-26-tool-instructions.md#tool-read-archive)与[实发提案原文](../notes/2026-12-26-tool-instructions.md#tool-propose-world-setting)只作历史样本。基线 `4062e5eb` 的 [WorldSetting](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6) 将五类资料分成两个读口，规则内含世界规则、风格规则和创作约束，伏笔内含伏笔和剧情事实。通过 [WorkArchiveService](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423) 返回条目引用、材料版本、类型、范围、摘要、内容和标签。接口没有直接承诺全书因果链、逐章有效性或伏笔兑现程度 |
| 现行交稿与采用 | [propose_world_setting/v4](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209) 支持五类新增提案。[替换目标核验](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L181)和[正式采用](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)仅支持已确认的同书全书世界规则内容替换。新增、替换均须区分稿件、实际作者决定和生效结果 |

**旧描述与现状的差异。** [06 §4.5.1–4.5.4](../06-memory-context-and-trace.md#451-实现层-memorytype-与归属层) 仍列有更宽的记忆类型、`STABILIZED`、`recallable` 和双向替代字段。本次按[当前枚举](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4)、[条目字段](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L14)和[实际查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)核对。普通查阅只取本书 `WORK` 范围、`CONFIRMED` 的相应条目。替换成功后旧版标为 `SUPERSEDED`，新版用 `supersedes_ref` 指向旧版。当前确认的条目也可能说的是早年的事、尚未明朗的疑点或受条件限制的规则。不能从确认状态、更新时间或列表次序推断故事时间。

#### 18.14.3 已确认的方案 B · 四项查阅、六项提案

**四项查阅。** 单一职责按主创想得到的答案划分。四项只查本书相应的已确认资料。依据和内容已经完整可用时不重复查。未查到只说明已查范围没有这类条目。

| 编号与拟用名称 | 一次回答什么 | 与现行读口的关系及边界 |
|---|---|---|
| 09G `read_world_rules` 查世界规则 | 本书世界中哪些规律、制度、风俗约定成立，有哪些条件和例外 | 从 `rules` 取 `WORLD_RULE`。保留规则原意，区分世界里的人相信什么和世界实际怎样运行。只读完整正式条目并取得明确资格时才能用于 11B。没有一并取得修订权 |
| 09H `read_writing_rules` 查全书写作要求 | 作者为本书确立了怎样的表达方式和创作限制 | 从 `rules` 取 `STYLE_RULE` 与 `CONSTRAINT`，结果逐条保留类别，可按需只看一种。不要求先给一句“别把人物心思全讲透”归类。不混入世界法则、本次改稿意见、个人偏好库或其他作品 |
| 09I `read_plot_facts` 查关键剧情事实 | 已单独确认的事件、说法、结果和限定有哪些 | 从 `foreshadowing` 取 `PLOT_FACT`。保留说话人、条件和不确定性。核原句、实际先后、当前状态或角色所知还要按相应来源查。不能宣称已读全书事件 |
| 09J `read_foreshadowing` 查伏笔与悬念 | 作品保留了哪些值得追踪的线索、疑问、误导或承诺 | 从 `foreshadowing` 取 `FORESHADOWING`。保持已知、未定和计划的区别。只报可核实的记录、关联和覆盖，不自动判定已埋、已回收或失效 |

**六项提案。** 每次交一份作者可独立判断的稿件，类型随入口确定。五项新增对应已有五类资料，另一项专门表达替换。原稿中的 `category` 由 Application 根据实际工具映射。模型无需选择内部分类或自行决定用哪个存储入口。以下均不直接改正式作品。

| 编号与拟用名称 | 一次交付什么 | 不能产生的效果 |
|---|---|---|
| 11A `propose_new_world_rule` 拟新增世界规则 | 一条独立成立的全书规则稿，写清规律、适用条件和已知例外。可在尚无正文时共同设计 | 不从传闻认定真相，不用新增同名规则代替旧条目修订，不把本章特例扩大到全书 |
| 11B `propose_world_rule_replacement` 拟替换一条世界规则 | 作者确需替换原规则时，沿已读的同书、同版、完整有效条目交付完整新内容，显示原文和拟替换范围 | 原标题、类型、标签和范围沿用。正式采用前旧规则有效。补充、局部例外、故事中制度后来改变，不自动追溯抹去旧规则。过期须重查，不退回新增 |
| 11C `propose_style_rule` 拟新增全书表达规则 | 一条持续适用的叙述、视角、句法、用词或对白写法 | 不改作品概况中的整体文风，不从一次润色推定长期偏好，不处理跨书风格样本 |
| 11D `propose_writing_constraint` 拟新增全书创作约束 | 一条限制情节构思、内容取舍或冲突解决方式的作品级要求 | 不替作者登记重复决定，不改变世界能力，不把暂缓揭示、单章要求或当前稿的修改意见永久化 |
| 12A `propose_plot_fact` 拟新增关键剧情事实 | 一件需要单独留档的有据事实。写明实际发生到哪一步。作者已确认的前史可注明出处和正文尚未呈现 | 不把未来安排、动机猜测或传闻内容写成已发生，不要求把每段正文另存一份，不改原章 |
| 12B `propose_foreshadowing` 拟新增伏笔 | 一条独立线索、悬念或读者期待。交代已有铺垫、仍未确定的部分和拟议方向。新构想注明尚未写入 | 不自动确定谜底，不代写全书揭示顺序，不把采纳伏笔稿解释成正文已经埋设、回收或改变进度 |

**拆合依据。** 读写无需强求成对。查写作要求时，文风和内容限制常在同一场景一起生效。合查能让模型在尚未分清类别时找到两者，仍可按原类型筛选。交稿时，写法与创作取舍可以分别修改、采纳或舍弃，按主要后果选 11C 或 11D。“不用全知旁白”约束表达方式，归 11C。“不得靠突然失忆解决主线冲突”限制情节手段，归 11D。不能按有没有“不许”二字分类。一个要求只交一次。有两个独立要求才分别交稿。作者明确要求一起取舍时，缺少整体处置能力就保留组合意图，不擅自部分生效。

世界规则的新增与替换都有稿件，但后者需要先锁定原对象，生效时旧版本退出。拆开可以避免在目标丢失时把替换当新增。剧情事实与伏笔的关键区别在于能否据此继续写成已经发生。即使同一原文同时支持二者，也不默认生成两份记录。只在确有两个独立创作目的时分别处理。

#### 18.14.4 与其他工具及应用层的边界

| 作者实际要做什么 | 交给谁处理 |
|---|---|
| 讨论或继续写，已有可用材料 | 主创直接分析、试写或沿 17、18 创作。普通整理可按原文列出有出处的结果，不要求四查一遍，也不以提交资料稿为前置 |
| 改全书基调、任务内写法、卷章布局或揭示顺序 | 整体风格摘要归 02。本稿要求沿本稿，单章工作构思归 04。正式计划查 01，拟改用 03A–03C。核正文查 06、07 |
| 记住作者已明确的要求，或处理“先别定” | 取舍与原话查 20，明确的持续决定及改口归 21，明确暂缓归 22。必要时才按 23、24 问答。同一句已定要求不能默认再走一次提案确认。只改旧档时也不能拿一条作者决定冒充档案已替换 |
| 查人物、状态、知情、时间或出处 | 人物资料归 09A–09F，人物单处经历归 13、14A–14C，人物或关系稿归 10 系列。15 只算有据的时间关系，16 若成立只回查真实引用。谁看见了某物不能从全书剧情事实推定 |
| 改未采用的指定稿、逐字登记、采用或舍弃 | 原件与手改查 25，沿指定原件修稿。作者明确要求原样登记归 26。正式处置沿 27 或等效合法作者动作，分清交付、确认题和实际生效。正式规则的替换资格不能由一份稿号取得 |
| 调用作者另存的资料、编辑正式资产或检查伏笔是否兑现 | 参考资料沿 [B98](../../../tasks/slices/B98-work-reference-library.md) 与 B97 的来源授权。作者直接维护沿 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md)。伏笔审读归 VS-00F、B56，第三组提供资料，不代替后文核查和作者裁决 |

**四项原则落实到应用。** 主创判断材料含义、作品范围和该写什么。Application 统一提供工具，从本书、本次会话、实际委托核对目标、来源、范围和读写资格。同书正式资料可按业务范围跨会话重新查阅，旧稿保留来源，不承继旧会话授权。不得凭同名、标签或编号跨作品选目标。仅在确有合法目标、材料和能力时提供相应操作，同时给出缺少前提时的查阅路径。应用不靠关键词决定创作意图。

[统一续读](#model-tool-cursor)沿同类、同条件、同版本继续。应用先确定查询范围再分页，不能从一页混合条目筛出空结果就宣称全书没有。保留已查范围、材料身份、正文与摘要的差别。查阅结果、可用于本次取材的材料、可替换的目标和正式授权分别核定。[VS-00C §5.2](VS-00C-creative-context-assembly-contract-pack.md#L656) 要求主动提供当前作品方向、有效全书规则和已确定的大纲骨架，细节按需补读。主动供给方向不保证当前每个请求已经收齐，也不省略替换的必要依据。正式采用前再核同一对象与版本。改章后的材料有效性沿 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据)，旧章当时能用什么沿 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)。

#### 18.14.5 尚缺的能力及方案比较

**有实际价值但不能由改名获得的能力。**

- **可持续修订。** “把已确认的伏笔改为两处刻痕”“取消整本书的第一人称限制”都需要定位原条目、区分改内容与撤下、保留旧版、核对后继写作。当前替换只覆盖全书世界规则正文内容。其他四类修订、撤下及规则自身的例外和阶段变化保留为缺口，沿 [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#L52)、B101 核真实操作，不拿新增重复记录补位。[持续维护机制](VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)已定稿，四类资料按[三项修订提案](#formal-entry-revision-scope)分工定稿。若错在原章，先修原章并复核依赖，不能自动撤销仍独立成立的决定。
- **世界资料与时点。** “城里有哪些桥”“这把刀从哪里来”“城门何时易主”分别涉及地点资产、物件来历和状态演变。现阶段按实际来源查原文、设定与决定。世界总览、背景分项、规则与已有对象的分工见[41 §2](../domain/41-worldbuilding-and-world-rules.md#2-同一份资料怎样分工)。资料查改缺口沿 [G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery) 核实，势力等独立资产沿 34 §4.8–4.10 与 B99 等既有设计核定。没有可靠独立对象时不伪造专用读写能力，也不把地理描述全塞进硬规则。
- **跨章追踪和审读。** 正文事实的出处、时点与修订有效性，伏笔的拟埋、已埋、推进、部分回应、回收、失效及有意留白需要可核实的前后文。保留已有长期设计和自动化需求。只有原条目时可以追查、比较并给出判断，不自动改档。旧版存储状态、作品内时间和读者何时得知分别判断。独立风格样本和作者长期偏好同样按 B55 的真实消费者核实，不把一次要求自动推广到其他作品。

**作者已选择方案 B。** 下表保留各方案的取舍，三种方案都保留现有五类业务资料和同一作者授权边界。

| 方案 | 非人物部分 | 益处和代价 |
|---|---|---|
| A 沿用原稿 | 1 查、2 提，共 3 项 | 目录最短。模型仍须在类别与分支中区分事实和伏笔、规则新增与替换，类别选错时可能形成错误类型的稿 |
| **B 按查阅目的与交付后果划分** | **4 查、6 提，共 10 项** | 分开故事事实、未解疑问、世界规律与写作要求。两种写作要求可一起查，分别交。目录变长，须验证模型能否选对临近入口 |
| C 五类资料各自独立查 | 5 查、6 提，共 11 项 | 将 09H 再分为查表达规则和查创作约束，查询直接对应原类别。作者笼统问“本书写法有哪些限制”时可能要查两次，易漏一边 |

按方案 B，原第三组 25 项工具级指令全部定稿，含 15 项人物工具、3 项世界规则工具、3 项写作要求工具和[4 项剧情事实与伏笔工具](#plot-and-foreshadowing-instructions)。后来定稿的[时间关系整理](#time-relation-tool)及[三项纠正](#time-correction-scope)不计入下述原案测算。相对 §15 原拟的 29 项前台工具，若其余六组不变，减去原第三组 6 项，再加入 25 项，暂估前台 48 项、后台 1 项。目录测算不能用作单次请求的开放数、实际实发数量或实施目标。三个旧名及生产入口不与拆分后的同效入口并列提供。

后续验证沿 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review)、[B42](../../../tasks/slices/B42-model-behavior-evidence-tier.md) 和 [B71](../../../tasks/slices/B71-provider-message-fidelity.md) 对照实际委托、工具选择、材料进入后继请求、作者看到的稿件和正式回读。重点看能否不把钟的传言定成真相、不把本章写法扩到全书、旧规则失效时不误新增、伏笔未回应时不误报回收。若合查长期造成遗漏，才有依据拆开 09H。职责与指令已定稿，实际误用率仍需验证。

<a id="world-rule-instructions"></a>

### 18.15 第三组 · 09G、11A、11B 世界规则工具指令（2026-12-27 作者整体定稿）

**定稿范围。** [三项职责](#other-knowledge-tool-boundaries)和[38 项落地范围与维护原则](../domain/41-worldbuilding-and-world-rules.md#world-implementation-scope)已定稿。作者已确认[提案输入方案 C](#world-rule-structured-input)和[条文与分项一致性方案 B](../domain/41-worldbuilding-and-world-rules.md#world-rule-authority)。[分项取得方式 D](#world-rule-part-selection)已定稿。作者按[四项工具原则](#authoring-tool-design)整体确认下列三项的名称、职责、说明、参数和条件分支、共用指令、结果解释及按情况返回的提示。示例只说明调用方式，实际可用入口和引用随请求核实。现行入口与实施差距见 §18.15.6，执行归 [VS-00G G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery)。尚未切换运行时。

| 作者当前要解决的问题 | 首选入口 | 该保留什么 |
|---|---|---|
| “书里定的夜禁究竟怎么说？” | [09G 查规则](#read-world-rules) | 已确认条目的完整原意与适用边界。若问某夜实际发生什么，再核当时原文 |
| “另外加一条，船主须登记乘客。给我看一版。” | [11A 新规则稿](#propose-new-world-rule) | 原禁令独立保留。新增稿尚未生效 |
| “旧条文写错了，从一开始就应从三更算，其他不变。” | [11B 替换稿](#propose-world-rule-replacement) | 原规则身份、原意中未涉及的部分、原版本和真实处置结果 |

**组装方式。** 各工具的「能力用途」「使用条件」「操作方法」「结果解释」按顺序组成定稿的 `description`。11A、11B 各在自己的操作方法末尾接入一次 §18.15.4 操作补充，在结果解释末尾接入一次共用结果解释。参数表右列是字段说明，中列约束当次合法形状。不提供的分支、字段与选项不进入当次声明。§18.15.5 只随对应结果返回。设计说明、编号、示例、Hook 和实施细节不作为工具指令发送。09G 沿[统一续读](#model-tool-cursor)处理，11A、11B 沿[统一交付与确认](#p1-unified-delivery-tool-contract)处理。

<a id="read-world-rules"></a>

#### 18.15.1 09G 查阅世界规则 · `read_world_rules`

**能力用途**

> 查本书当前已确认的世界规则，核对完整条文、适用条件、限制、例外和后果。

**使用条件**

> 作者要核对正式条文，或写作、回改、审读、拟规则稿时依据不足，就用本工具。已有完整有效的依据可直接用。核实实际事件、人物所知、作者取舍、写法要求或未采用稿，查相应原件。

**操作方法**

> 浏览传 `{}`。按本次可用的条件查找，同名先核原文和出处。分清做不到、不准做、通常不做和人物以为做不到。回写旧事另核当时施行的规定。有人违令不证明规则失效。

**参数**

首次无条件浏览传 `{}`，按词时只填 `query`，定点时只填 `target_ref`。续读只填 `cursor`。四种形状互斥，不接收其他参数。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `query` | 首次可选，非空字符串，仅支持字面检索时提供 | 填规则标题、条文或标签中可能出现的一个词句。没命中可换词或浏览。 |
| `target_ref` | 首次可选，本次可读的单条规则引用 | 从本次提供的规则 `ref` 中选一条。不要填标题、章号、取材引用或稿件引用。 |
| `cursor` | 仅续读，非空字符串 | 只传本工具上页的 `next_cursor`。换目标、换条件或来源变更时重新查。 |

**结果解释**

> `facts` 列出查到的条目，`ref` 用于定位，完整条文看 `data.content`。`data.summary` 和 `data.tags` 只帮助查找。按版本和覆盖范围使用，局部未命中不能推断全书没有。续读只传上页 `next_cursor` 作为 `cursor`。辅助分项只用同版已核实的部分。分项缺失、待核或与条文冲突时，以正式条文为准。原文足够就继续写，不等整理，不用失效值计算。查阅不改变作品或授予替换权。

**示例，不发送。** 四次调用分别表示浏览、按词查、按条目查、接着读同一查询。只有当次提供相应能力和引用时才成立。假设 R7 指向“东渡口夜禁令”，P2 为上页实际返回的续读标记。

```json
{}
```

```json
{"query":"夜禁"}
```

```json
{"target_ref":"R7"}
```

```json
{"cursor":"P2"}
```

**读回示意，不发送。** 假设 09G 已完整读到 R7。此例只展示与判断有关的字段。实际返回仍要有版本依据、覆盖范围和真实续读信息。能否替换由 11B 当次实际声明另行给出。

```json
{"facts":[{"ref":"R7","data":{"type":"WORLD_RULE","scope":"WORK","summary":"东渡口夜禁令","content":"新令施行后，东渡口二更至天亮不得载客，持县署急救牌者除外。违者经查实罚船主三日船钱。","tags":["东渡口","夜禁"]}}]}
```

从这一条最多能看出禁止的是载客，文字没有说明能否空船运药。没有证据时，不能推断弟弟已知豁免、牌已到手或船主已经受罚。

<a id="propose-new-world-rule"></a>

#### 18.15.2 11A 提交新增世界规则稿 · `propose_new_world_rule`

**能力用途**

> 给作者一份可以单独审阅的新世界规则稿。原有规则继续保留。

**使用条件**

> 需要提出一条可独立成立的新规律、制度或风俗约定时使用。只讨论、查证或写一场戏时不用。可以从已有材料提炼，也可以按委托为尚未写出的世界构思。普通背景、一次事件、人物传闻或写法要求不自动成为规则。改同一条正式规则时不要用新增。

**操作方法**

> 先辨清已有依据和新设想。把本次要确定的内容写成一条完整条文，写清已知的适用对象、条件、后果、代价和例外，保留否定和留白。不为凑齐分项补设数值或原因。

**参数**

下表加 [§18.15.4](#world-proposal-shared) 的共用字段。只开放新增，不收替换目标。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `title` | 可选，非空字符串 | 用便于辨认的短标题说明这条规则管什么。 |
| `content` | 必填，非空字符串 | 写一条可独立阅读的完整规则。区分客观规律、明文规定和惯常做法，说明和备选留在稿外。 |
| `tags` | 可选，不重复的非空字符串数组 | 只选有助于检索的词。标签不能代替条文中的对象、地域和时期。 |

**结果解释**

> 核对所交的新条文、稿件引用和实际依据。交稿不会使规则生效，也不会改动原章、已有规则或人物认知。

**示例，不发送。** 已有夜禁令，作者另要一条独立的乘客登记规定，只看稿。下面假设只是依据本次委托构思，没有采用其他资料。若实际沿用了已有设定或取舍，应选相应取材引用。

```json
{"title":"渡船乘客名册","content":"东渡口的船主须在每次载客离岸前登记乘客姓名。","tags":["渡船","名册"],"used_materials":[],"request_confirmation":false}
```

另一例沿[《西门听钟》已有观察](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565)推演。假设 M4 是已读正式原章，作者另请主创把赵叔的说法拟成一条规则。保留“倒走”，不自行解释为指针逆转或时间倒流。

```json
{"title":"西门钟楼","content":"城门落锁后，西门的钟会倒着走。","proposal_note":"原章只证明赵叔这样说过。把它设为世界规律是本次提议，倒走的机制仍留白。","used_materials":["M4"],"request_confirmation":false}
```

<a id="propose-world-rule-replacement"></a>

#### 18.15.3 11B 提交世界规则替换稿 · `propose_world_rule_replacement`

**能力用途**

> 给作者一份完整替换稿，只改本书一条已确认世界规则的内容，供作者对照新旧条文。

**使用条件**

> 作者明确要改定原规则，且本次已读齐同一有效版本、原规则列在可替换目标中时使用。不要用替换处理一次通融、人物违规、故事中后来变法、独立新增或整条撤下。只改待审稿时沿指定原稿办理。

**操作方法**

> 核准要改的原句。若查证后仍分不清是改正原设定还是从某时起改制，且会影响旧事，只问清这一点。即使只改一个词也交完整新稿，保留未改的对象、时地、条件、代价和例外。目标不明或失效就重查，不能改走新增。旧章如受影响可指出，不顺带改写。

**参数**

下表加 [§18.15.4](#world-proposal-shared) 的共用字段。本次确有可替换目标时才开放。沿用原标题、标签、类型及档案归属。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `replacement` | 必填，本次可替换的单条正式规则短引用 | 从本工具当次列出的目标中选原规则，核准原文。不能只看同名标题，也不要填取材引用、底稿引用或旧会话的编号。 |
| `content` | 必填，非空字符串，须与原条文有实际差异 | 填替换后的整条规则，保留作者未要求改变的内容。不要只写差异、修改命令、理由或省略号。 |

**结果解释**

> 核对原规则、原内容、完整新稿及稿件引用。交稿后原规则仍有效。只有正式替换成功的回执才能说明新版已生效。旧稿、旧分项和旧计算不能覆盖新版，规则换版也不表示旧章已经改写。

**示例，不发送。** 假设作者说“原令从一开始就是三更，刚才写错了。先给我看看”。R7 为 09G 示例中完整读到且当前可选的目标。仅使用该目标原文及本次修改要求，没有另取其他材料。

```json
{"replacement":"R7","content":"新令施行后，东渡口三更至天亮不得载客，持县署急救牌者除外。违者经查实罚船主三日船钱。","used_materials":[],"request_confirmation":false}
```

另一次委托中，作者要沿手改的替换稿 D2 补足例外并在决定后继续写。假设旧目标仍为 R7，M8 是实际采用的有效作者取舍，明确包含急救船。只有真实支持沿稿修订和随稿问答时才出现此形状。

```json
{"replacement":"R7","base_delivery_ref":"D2","content":"新令施行后，东渡口三更至天亮不得载客，持县署急救牌者和县署急救船除外。违者经查实罚船主三日船钱。","used_materials":["M8"],"request_confirmation":true,"after_answer":"continue"}
```

这里假设 D2 已由作者把二更改为三更，并且作者确实要求改定同一条完整规则。若只指今晚一船通融，不得扩写成所有急救船从此都享有豁免。

<a id="world-proposal-shared"></a>

#### 18.15.4 11A、11B 共用指令、参数与结果

[输入 C、一致性 B](#world-rule-structured-input)与[分项取得 D](#world-rule-part-selection)已定。下列措辞和字段随两项工具整体定稿。两者仅收各自表和下表中当次可用的参数。每个提案说明只合入一次下方操作和结果引文。

**操作方法补充原文**

> 只用本书本次有效的目标和材料。引用正文先读原章。作者要求逐字保留时走原文登记。沿稿先读准指定版本，保留作者手改。条文写全一次即可，不另抄分项。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `used_materials` | 必填，不重复的本次有效取材短引用数组 | 只列真正用于本稿的材料。只读未用不选，正式修改目标和底稿另列。没有另用材料填 `[]`。 |
| `base_delivery_ref` | 仅支持沿稿修订时提供，指定底稿未明示绑定时必填，单个已读稿件引用 | 选作者指定的、同一用途的未采用稿。仅参考时不填。底稿不能代替正式规则目标。 |
| `proposal_note` | 可选，非空字符串，仅在可独立保留稿外说明时提供 | 简述原有依据、本次新意、留白或对旧章的影响。说明不随条文入书。 |
| `request_confirmation` | 必填，布尔值。不可随稿提问时仅允许 `false` | 只交稿填 `false`。确需作者现在决定这一稿且允许随稿提问时填 `true`。多稿比较先交齐，已有明确决定不重复问。 |
| `after_answer` | 仅 `request_confirmation=true` 时必填，`continue` 或 `finish` | 作者决定后还有核对、答复或续写选 `continue`，决定后本次委托已完成选 `finish`。 |

仅可交稿时，删除 `after_answer`，`request_confirmation` 仅允许 `false`，说明替换为以下原文。

> 当前只交稿，填 `false`，不传 `after_answer`。

**结果解释补充原文**

> `delivered` 表示已交稿，`reused` 表示沿用已有原件，`no_change` 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。`not_done` 按原因补查或改正，`unknown` 先核实原记录，不直接重试。

#### 18.15.5 按实际结果返回的提示原文

仅随相应真实结果附右列原文。正式处置提示只随正式回执返回，不随规则提案发送。已交稿后的新版冲突不能抹去交稿记录。状态与已执行范围由实际回执提供，不能从提示反推成功。应用按本次真实可用能力给出相应续读、重查、原稿或问答入口。

| 适用场景 | 发给模型的提示 |
|---|---|
| 09G · 关键词未命中 | 本次范围内没找到相同字样。可换词或浏览。核对故事实际发生过什么，请读正式原章。 |
| 09G · 已核实全书规则档为空 | 本书当前没有已确认的世界规则条目。作者取舍和正文仍可能有依据，不必先建规则。 |
| 09G · 多个可能目标 | 有多条可能符合。先核完整原文与出处，不能默认选第一条。 |
| 09G · 目标跨页 | `part_index` 和 `part_count` 标记同一条目的片段。用 `next_cursor` 续读同一版本，收齐前不能当作完整规则。 |
| 09G · 来源变化或续读失效 | 无法接续原版本。请按原查阅目的重新定位，不要拼接不同版本。 |
| 09G · 读取失败 | 本次未取得所问材料，不能当作规则不存在。 |
| 09G · 故事时期未核实 | 目前只查到现行条文。请核对施行、变更或废止的事件，再判断当时适用哪一条。 |
| 09G · 有可用分项 | 只在标明的条文版本和已核范围内使用。要判断实际结果，还需核对触发事件、适用对象和例外。 |
| 09G · 分项未提供、待核或已停用 | 请按已采用的完整条文判断。缺少可用分项不表示没有限制。需要计算却缺少依据时，说明还缺什么。 |
| 11B · 无合格目标 | 本次没有交付替换稿。请重新读齐同一条有效规则，再选可替换目标，不要改用新增。 |
| 11B · 旧目标换版 | 请重读最新有效条文，核对改动和应保留的部分。不要用旧稿覆盖新版或另建同名规则。 |
| 11B · 内容相同 | 新内容与原条文相同，没有新变更，不必重交。 |
| 11A、11B · 底稿或手改无法核实 | 未能沿稿修订。请读回作者指定的实际版本，不要自行换成最近一稿。 |
| 11A、11B · 取材失效或不完整 | 本次未交稿。请补读相关出处，只选实际采用的有效材料，不用空清单绕过。 |
| 11A、11B · 稿已交付但未发出确认题 | 原件已交付，尚未形成确认题。仍需作者决定时沿这份原件办理，不要重交。 |
| 正式处置回执 · 已成功且部分分项待核 | 新条文已生效。相关分项尚待核实，可以按新条文继续写，不要重复提交或要求再次采用。 |
| 共用 · 作用范围不符 | 此引用当前不可用。请从本书本次提供的来源重新定位，不要借用其他作品或会话的编号。 |
| 共用 · 结果未知 | 请先回查原件和实际回执。仍未查明时说明结果未知，不要重复提交或宣称成功。 |

#### 18.15.6 依据、能力缺口及 Application 责任（不发送）

**现状。** 以 `e2b2430b` 的生产代码、[原查阅声明](../notes/2026-12-26-tool-instructions.md#tool-read-archive)和[原提案声明](../notes/2026-12-26-tool-instructions.md#tool-propose-world-setting)核对。上文是设计已定、待接入的声明。尚无这三个独立工具的实际请求或效果验证。

| 责任 | 当前实现 | 拆分以后如何承接 |
|---|---|---|
| 查规则与续读 | [WorldSetting](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6) 的 `rules` 包含世界规则、风格规则、创作约束。[正式查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)限定本书 `WORK`、`CONFIRMED`。[正文与分片](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)已有条目引用和版本 | 09G 只取 `WORLD_RULE`，09H 承接另两类。先按类别和查询条件确定范围，再分页。不得从一页混合资料筛出空表就报告全书没有。按词检索与模型按单条规则读取属拟补能力，支持前只开放浏览及真实续读。查询返回范围、是否读全、当前可查回的来源和下一页，不能伪造出处 |
| 准确选择旧条目 | [现行目标](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L14)用 `observation_ref` 和 `source_ref` 绑定。[完整性核验](../../../apps/novel_application/lib/novel_application/archive_read_basis.ex#L28)要求原条目完整或同一快照中该条全部片段，[持久层](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L181)复核有效版本 | 09G 的 `ref` 可用来定点回查。11B 只列已完整供应、有对应资格且仍有效的旧条目。模型沿用同一短引用，应用恢复实际观察、对象和版本。已读完整一条即可核该条，不要求读完整部书。摘要、主动供给中的摘要、上一轮回执、取材号和同名标题都不自行授予资格 |
| 独立新增与替换 | [当前声明](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)与[执行分支](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590)共用 `propose_world_setting/v4`，替换核内容有差异及标题、标签不变 | 应用从工具名确定世界规则类型和新建或替换，固定同书范围。11A 不接替换目标，11B 不接新增分支。缺少替换目标时保留查读路径，不给出“可改用新增”的指引。按真实前提开放，不靠关键词筛掉其他合法操作 |
| 取材和沿稿 | [取材短引用](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L42)与修改目标各有用途。正式作者原文有[独立选择入口](../../../apps/novel_domain/lib/novel_domain/author_literal.ex#L10) | `replacement` 绑定正式旧规则，`base_delivery_ref` 沿用作者指定的未采用原件，`used_materials` 记录额外实际采用的来源，三者分别核实。沿未采用稿时保留该稿原用途、原目标和作者手改。原件已采用则先查正式结果。稿件可读不保证可沿稿交付。底稿与稿外说明是前向设计，无法保留时不开放对应字段，不把备注拼进正式规则 |
| 回执、问答和正式处置 | [确认意图](../../../apps/novel_application/lib/novel_application/question_input.ex#L16)、[答后行为](../../../apps/novel_application/lib/novel_application/question_wait.ex#L11)、[已交付](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1466)及[复用原件](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1541)均有来源 | 沿[VS-04](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)分开稿件、确认题、正式结果。回执给真实原件、意图、正式目标与可读的新旧内容。拟用 `reused` 表达已有 `proposal_reused`，其余结果须按实际事实适配。现有替换失败信息可能合并多种原因，不明时不可猜为“相同”或“过期”。已交付后只需确认或执行决定时沿 23、27 和合法作者动作 |
| 采用与版本 | [正式采用事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)重核同一旧目标和版本。替换后新条目指向旧版，旧版退出当前查询 | 目标从读取到交稿、从交稿到采用都要核实。原稿可回查不代表仍能采用。规则替换只改对应的完整内容，不自动改其他规则、正文、作者决定或后文人物认知。修改后核对独立依据和实际消费 |

Application 绑定本书、会话、委托、材料资格、原件及内部版本。同书换会话可以重新读取有效正式资料，不能搬用旧会话临时引用与授权。跨作品即使规则同名也不得互选。Common 和 Agent 仍按已核定声明传递，不承担文学判断。查旧章还要区分作者改稿时间、故事施行时期、角色获知时间和读者揭示位置。实际可用条件沿 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)，变更后的独立依据沿 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)。

**声明、取材与结果的分工。** 应用只在有实际能力时列出按词查、定点、续读、沿稿及单独保留说明的参数。所提供的引用和可选值按真实请求范围决定，不能让模型填内部身份、页码、版本号、规则类型或权限。09G 先限定本书已确认的 `WORLD_RULE`，再按标题、内容或标签的字面词句、单条引用或浏览范围分页。沿 §17.5 返回实际状态、覆盖、来源、同版条目和可用续读标记。分片读齐前不提供替换资格。只读某个目标时无须读完其他条目。未曾完整提供原条文时，摘要、目录、选段、读过历史旧版或后台整理均不补足条件。

09G 仅提供当前可用且有来源的同版辅助资料，注明适用范围。分片标记指一次大条目分页，与语义分项分开。已停用或尚未核实的值不得出现在可用依据中，只有关联范围确实已知才说明缺了哪一部分。不把默认空列表、等待时间或后台成功当作语义证明。旧法回查和故事中的实际效果仍沿原事件与有效决定。涉及世界真相时继续区分作者已定、人物所知、读者已见和留白。

11A、11B 遵循[方案 D](#world-rule-part-selection)。每次交付一条独立可判断的完整规则稿。共用字段不赋予写权。11B 仅列完整、已核同书同版且当次有资格的目标，目标引用与 09G 所见可以同形，资格仍要单独给出。不能把 `used_materials`、`base_delivery_ref` 或唯一同名命中当作 `replacement`。沿稿只允许原意图、原正式目标及已读的指定手改版本，应用已明示绑定底稿时不再提供底稿参数，若无法核实不静默当作独立新稿。只交稿时不进入等待，问答不代替实际写入。语义分项无需重复抄写。不提供派单、等待、刷新或指定后台结果的参数。

#### 18.15.7 38 项资料如何使用，哪些不能靠三项工具单独完成（不发送）

| [41 领域定稿](../domain/41-worldbuilding-and-world-rules.md#3-资料明细) | 主创怎样用 | 应用责任和未闭环范围 |
|---|---|---|
| 01–08 总览与生活条件，09–17 社会与特殊机制 | 从总览、原章、作者取舍及已有对象取材。只有会稳定约束作品的规律、制度或风俗约定才进入世界规则 | “冬夜船夫多在茶棚候客”可作背景，“东渡口二更后禁载客”才是一条具体规定。总览、地域、势力、物品和能力档案的独立查改仍归 G4 及相应资产任务，不能用 09G 的空结果证明这些资料不存在 |
| 18–22 身份、性质、主体、范围、时期 | 用自然语言写清实际约束与限定，区分不能、不准和通常不做 | 应用保留对象、类型、来源和版本。档案归属 `WORK` 与文字限定“只在东渡口”可同时成立。没有证据时不自动补关联或起止日期 |
| 23–29 前提、效果、代价、限制、例外、执行、冲突 | 在同一条文中表达有关内容。只改一个时辰也保留原来对船主、例外和处罚的规定 | 稳定比较的对象、条件、数值、单位等按已确认语义分项组织，须有同版依据，不能由应用猜解。只保存文本还不能签收结构化查改、条件求值或冲突裁决 |
| 30–35 依据、反例、公开说法、人物认知、读者所见和留白 | 06、07 读原文，09C、09E、09F 查经历、处境与认知，20 查取舍。09I、09J 分别查剧情事实和伏笔，01、03A–03C 核揭示规划 | 查到一条条文不证明当事人见过它。只记一次作者决定、只看试稿或只讨论均不默认追加规则提案 |
| 36–38 版本、影响、文学作用 | 对比新旧稿，说明这次改动会让哪些人物失去原有办法、改由谁承担代价。只列实际查证过或需要复核的影响 | 不把直接引用当作全部文学影响。原规则撤下、恢复、正式分期、例外单独维护及自动审读各须有独立能力，不由规则内容替换代办 |

**已确认的输入粒度与生效依据。** 11A、11B 保留作者可通读、手改和采用的完整条文。重要且有独立使用价值的信息按需结构化。条文与分项冲突时按[领域模型 §4.5](../domain/41-worldbuilding-and-world-rules.md#world-rule-authority)处理。具体取得方式按[§18.15.9 方案 D](#world-rule-part-selection)定稿。

**替换的边界。** 作者要从一开始改定同一条正式条文，可以用 11B。一次性豁免、旅途中碰巧违规、故事后来废令、只改大纲、只改未采用稿、正式撤下整条规则分别查相应来源与权限。不能用“新增一条相反规定”代替替换，不能用删除旧法的文字代替故事里的时代变化。若“以后改成三更”会改变旧章能否成立，核过材料仍分不清时，只问作者是追溯修改，还是从故事中的某时起另行施行。

**后续验收。** 沿 [G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery) 与 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#authoring-instructions-delivery) 对照真实桌面中的委托、可选工具、实际请求、沿用材料、交付与作者决定，再核跨会话回读和新旧场景中的实际写法。将核事实、提规则、交稿成功、正式采用、创作使用分开记录。

<a id="world-rule-structured-input"></a>

#### 18.15.8 世界规则的提案输入与正式生效依据（2026-12-27 作者确认输入方案 C、一致性方案 B）

**输入方案 C。** 两项工具均以完整自然语言条文 `content` 为主体。重要且有独立查阅、比较或修订价值的内容按需结构化。只有文字能保留原意的条件直接保留，例如“真正心甘情愿作出的牺牲”。不要求作者填表，不要求每次提案都提交全部分项。具体字段与指令按 §18.15.1–5 定稿。此前举例的 `rule_kind`、`conditions`、`costs` 等未定为正式参数。

**一致性方案 B。** 按[完整条文与结构化资料的效力](../domain/41-worldbuilding-and-world-rules.md#world-rule-authority)执行。主创交稿、作者手改、正式采用和辅助分项恢复使用是不同结果。只有真实正式处置成功后，才可报告规则生效。分项的重核不得覆盖作者文字，也不能将已明确采用的规则退回待确认。

| 发生的情况 | 按已确认原则处理 | 后续查阅 |
|---|---|---|
| 条文写“每次突破境界，修炼者都会损失十年寿命”，另有一项写“五年” | 保留原句和作者手改，停用不符的分项。若原句明确，不要求作者重复决定同一个数值 | 以已采用的完整条文为依据。不得按五年计算 |
| 作者把待审稿的“十年”改为“五年” | 手改只影响这份稿。正式采用前仍按原有正式版本取材。采用成功后按新版本重核 | 旧版的十年不再作为新版代价。重核前可读新版原文，不能声称数值已核实 |
| 只把“每次突破”改为“首次突破”，仍写“十年” | 重核触发条件与计量基准，即使“十年”仍可逐字定位，也不能沿用原累计方式 | 不按每次突破重复扣减。人物实际是否支付另查经历 |
| 规则本身同时有两种互斥说法，无法确定同一情形用哪条 | 查适用对象、时期与例外。影响当前写法且仍无法判断时，向作者说明分歧 | 保留未定，不能自行选一个数字当成已确认结果 |

**应用边界。** 现行[设定提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590)和[作者手改](../../../apps/novel_domain/lib/novel_domain/author_action_input.ex#L115)以 `content` 为规则内容，[替换事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)重核旧值及版本。[原文定位](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L42)可供参考，能核准字样不足以判定语义、条件和例外。09G 只把与当前版本相符的分项作为可用依据。分项待核时可说明受影响的范围，不将冲突值作为有效资料供给。当前没有独立分项停用与恢复的实发证据。实际实施与验收由 [G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery) 承接。

<a id="world-rule-part-selection"></a>

#### 18.15.9 世界规则的结构化分项怎样取得（2026-12-27 作者确认方案 D）

**确认范围。** [模型 41 §6 的 38 项落地范围与维护原则](../domain/41-worldbuilding-and-world-rules.md#world-implementation-scope)、[完整条文输入 C 与条文优先 B](#world-rule-structured-input)继续有效。作者已确认分项取得方式 D。三项工具指令和具体字段已按 §18.15.1–5 定稿。本节是业务设计与现状对照，不随工具说明发送。

**世界规则结构化资料的取得遵循按需、复用和职责分离原则。主创提交完整规则条文及实际采用的依据，应用直接维护能够确定的身份、版本、来源和执行结果。日常创作优先使用有效原文及已有资料。对于具有独立查阅、准确计算、跨章一致性或持续复用价值的结构化分项，复用现有作品变化 Hook 和后台任务队列，按实际需要整理、核实和更新。正式规则变更时立即停用失效分项，后台整理不得阻塞正常创作、改变正式规则或代替作者决定。**

**方案 D 的执行边界。** [作品变化 Hook](../domain/25-maintenance-hooks.md#world-rule-hook)承接有长期复用价值的整理和受影响分项的重核。本轮所需的适用性判断、文学解释和有依据的试算可立即开展。普通提案不附通用 `parts`。不因普通查阅自动提炼，也不在每次采用后固定调用模型。

1. 应用按作者正式采用的完整原件维护身份、版本、来源及实际结果。正式变更立即停用不符、失据或待核的分项及依赖计算。独立有效的资料保留。只手改待审稿不改变正式资料。事务中不调用模型，回滚不留任务。
2. 独立查改、持续核算、跨章复用、主动补查或既有分项重核确有需要时，先复用已有来源和前台结果。应用直接处理能确定的部分，剩余整理复用原队列合并执行。前台不等待，后台只交有据的派生结果。
3. 逐项核对对象、版本、来源、条件、单位和例外，再恢复可用范围。匹配原句不保证语义正确，过期或迟到的结果不得覆盖新值。辅助整理不得反改条文、补定例外、替作者决定或修改正文。

##### 已有设计与当前实现

- **已定设计。** 硬规则独立维护。完整条文表达实际意思，重要信息按需结构化。条文与辅助分项有冲突时沿[41 §4.5](../domain/41-worldbuilding-and-world-rules.md#world-rule-authority)办理。正式采用的条文有明确效力，未核分项不参与计算。查阅一条规则、交付规则稿和正式改书分别有自己的授权与回执。
- **原有方案对照。** [场景复核](../notes/2026-12-27-authoring-value-review.md#parts-review)区分字面定位和实际用途。随稿提交用途与原句的方式 A 未采纳，普通提案没有通用 `parts` 参数。
- **当前实现。** 以 `e2b2430b` 复核 §18.15.6 所列路径。现行 [`propose_world_setting/v4`](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209) 共用新增与替换。新增由模型传 `category`，替换用[已供给观察和对象两个引用](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L14)。[现行执行](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590)核旧值和材料，强制保留替换目标的标题、标签、类别和范围。[档案分片](../../../apps/novel_application/lib/novel_application/archive_read_basis.ex#L28)只为收齐同版原件，和语义分项无关。当前未见三项独立工具、`parts` 入参或正式条文换版后分项核验、停用和恢复的完整生产路径。 [现有队列](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L42)尚未登记世界规则任务，[后台](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L15)仍只交人物和章节整理。仅唤醒调度器不等于已经处理规则。
- **可复用的真实结果。** [Q1C 旧版替换与重开](../../../tasks/slices/Q1C-adopted-content-revision.md#L44-L52)验证过两份旧版提案中采用一份后另一份不能覆盖，重开可查新条文。此结果不证明分项已可自动重算。[《西门听钟》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565-L1566)能区分赵叔的说法和作者另请拟定的规则，新加“逆时针”仍需按提案看待。

##### 四种取得方式的取舍

| 取得方式 | 能解决什么 | 取舍 |
|---|---|---|
| A．随稿摘录可选 `parts`，原提议 | 特定场景可指出模型希望定位的条件、代价或例外 | 提案时需猜以后查什么。重复句、分散条件和手改后失效仍要另外处理。保留为比较对象，暂不放入日常声明 |
| B．采用后自动提炼每条规则 | 能以作者最终文字为起点，提前整理经常查找的内容 | 许多条目只需通读一次。固定后台处理还需核语义、等待结果及处理迟到旧版。当前不设这项通用流程 |
| C．交完整条文，应用直接绑定，使用时按需整理 | 当场写戏可直接用原件。真正要查某类例外、改同一处或算一笔损耗时，有明确的取材范围和判据 | 保留前台直接完成的部分。只靠前台整理仍缺持续重核和失败接续 |
| **D．完整条文、应用直接维护、前台按需使用、Hook 选择性整理（已确认）** | 当前写作不等后台。已有成果复用，值得持续维护的部分按实际缺口补齐 | 源变更立即停用失据结果，复用调度和版本核对。规则专属的任务触发、核验与消费仍需实现 |

##### 提案当下的责任分工（具体字段见三项指令定稿）

| 内容 | 主创需要表达 | 应用直接取得或核对 | 仍需区别 |
|---|---|---|---|
| 新增或替换 | 选定本次操作。11A 提出一条新稿，11B 选准一条旧规则后交替换稿 | 按已定职责，分拆后从工具确定操作和世界规则大类，绑定本书、会话、当前委托和合法目标 | 这是拆分设计。当前通用入口新增时仍须指定类别。大类不能说明规则属于自然规律还是制度 |
| 规则内容 | 一份可单独审阅的完整 `content`，写清本次拟确定的语义及仍保留的限制。替换提交新全文，不能只写差异 | 绑定真实交付、作者手改后的原件，能比较新旧文字。作者明确要求逐字采用的原句沿[作者原文登记](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L191)选择 | 既有创作事实、从原文归纳的说法和新设想须分清。没有依据的对象、数字和例外不补齐 |
| 名称和标签 | 新增时可选有意义的短名、检索词。不给无用标签凑数 | 替换时沿用原标题、标签、档案范围。应用生成正式身份，保留新旧对应 | 同名标题不能识别唯一条目，标签不能授予资格。不能从“东渡口”标签认定所有适用范围 |
| 目标、额外材料与底稿 | 11B 选已完整查阅且可替换的目标。列出真正采用的额外材料，未另用时 `used_materials=[]`。若支持沿稿且未明示绑定，再选择作者指定的底稿 | 核对本次[取材资格](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1565)、完整旧目标、来源、版本、已读范围与实际原件。已有唯一绑定沿本次声明处理 | 旧目标、待审底稿、取材引用不能互代。读过不代表采用，应用无法猜出主创采用了哪些材料。未提供沿稿能力时不得擅传底稿参数 |
| 交付与处置 | 按现行可用声明表达只交稿或随稿提问、必要的答后行为。能单独保留稿外说明时，才按需说明新增设想或影响 | 应用核问答条件、实际授权及事务，产生真实交付与正式变更结果 | [问答参数](../../../apps/novel_application/lib/novel_application/question_input.ex#L16)是交互选择。手改、交稿、请求确认均不等于生效。底稿与稿外说明按已定条件提供，未实现时不开放 |

**直接取得的边界。** 已有明确引用时应用可以找回实际对象。只有自然语言时，应用在具备相应能力后可以保留原文、核同版片段、列出字面差异，不能仅凭命中“东渡口”确定两地同名指哪一处，也不能把“经查实罚船主三日船钱”解释成每次自动扣除三天收入。[原文选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L10)的同文消歧可参考，尚未成为世界规则分项接口。

##### 逐项分工

沿[41 §6](../domain/41-worldbuilding-and-world-rules.md#world-implementation-scope)的编号。每一行都可能跨三个时点。中间一列只在已有可靠对象、原件或正式关联时成立，具体实现以本节前述源码范围为限。右列是用途触发的取材和整理建议。即使没有拆出任何分项，条文里的限制也完整有效。

| 规则资料 | 主创写进完整条文或选择的目标 | 应用可以直接取得或核对 | 真正使用时才整理 |
|---|---|---|---|
| 18 规则身份、名称与完整原意 | 新增可拟短名，完整条文只写一次。替换选本条并保留原意中未改部分 | 核作品、对象、原件、已读版本和替代关系。重名时靠原件和引用定位 | 只在需要定点查改时定位该版中的具体句段。当前替换仍交完整新稿 |
| 19 规则性质与约束方式 | 用能分辨“不能、不准、通常不做、有人相信”的表述，未明的性质不补定 | 按业务入口得知世界规则大类。已有独立且有效的性质依据可直接关联。原件中已写明的性质随完整条文保留，未核分类不得冒充确定值 | 需要按性质区分时，主创依据全文和作者取舍辨认。查不到就给原话和未知，不把人物信念升为机制 |
| 20 适用主体、对象及资格 | 谁能做、对谁有效、限制什么行为，保留资格和排除项 | 已有明确对象引用就核其真实身份。不能从标签、姓名或社会称呼猜资格 | 要判断弟弟能否乘船，再查牌归谁、谁拿着、是否具有本次资格 |
| 21 地域、组织和环境范围 | 有地界、组织或环境限定的，写出边界和例外 | 确知本书归属，沿已有明确引用取地点或组织。不能由全书范围推出全境生效 | 跨渡口、跨组织或地点改名时才核隶属、来回航线与辖区 |
| 22 生效、变化、终止与周期 | 写明已知的施行、停止、周期或相对条件，保持原有精度 | 可取得条目版本与记录时间。已有故事事件引用可回读，不用保存时间填施行日 | 写回旧章、倒叙或比较跨夜时，查事件先后及具体生效区间，分开颁布和施行 |
| 23 触发、前提及组合条件 | 在全文中保留同时满足、任选、否定和排除条件 | 可核确切文字、同版来源和已有明确对象。字面命中不代表条件满足 | 需要判定某次触发时逐项找证据。心甘情愿等文学条件保留解释，不能用打分替代语义 |
| 24 作用、结果、持续与解除 | 写清必然、允许或可能的结果，已定持续与解除条件一起写 | 保留实际条文和已有关联，不能从规则生效推出人物已经触发 | 要续写解除前后，才取实际开始、持续、解除事件与尚缺条件。获准夜渡不证明船已出发 |
| 25 代价、资源、支付者与恢复 | 谁为哪次行为付出什么、每次还是首次、有无恢复或豁免，依已定内容写全 | 可取得条文、版本与已有材料。数字可找到，但数字的意义和计量基准须核实 | 需要算累计时再核单位、次数、实际支付、豁免与恢复。要算余额还需起点和截至时点的其他增减 |
| 26 上限、失效、反制与失败 | 写明上限、重置、克制及失败条件，不为交稿补数字 | 沿已有同版限制和已核对象取材，不从一次失手推定绝对上限 | 第三次施展前查是每日两次、每人两次还是同一物件两次，核重置时点和已经发生的次数 |
| 27 例外、豁免与特例期限 | 写清免哪一项、对谁、什么期限，局部通融不写成普遍制度 | 有明确被豁免条目或决定时可关联。替换目标并不等于例外所针对的条目 | 查一船一夜的事实、授权和未豁免部分。只有确需独立查改的持续例外才另核关联 |
| 28 违背、发现、执行与后果 | 写清规则规定的发现条件、执行者和应有后果 | 可回读有出处的规定和已记录的事件。不能从应罚生成已罚 | 从原章、人物经历和认知分查违规、被发现、查实、追责、实付。未执行也不自动废令 |
| 29 与其他规则的依赖、冲突和优先关系 | 保留已经明确的优先次序和适用条件。提出新优先关系要让作者看得见 | 核可用的原条目、版本和已确认引用。取材本身不建立优先级 | 两条可能同时适用时，先查时地、对象、例外。条件重叠且确实冲突才提请作者决定，不按新旧或语气排序 |

其他资料沿原分工取得，不为 11A、11B 复制同一份背景或历史。

| 资料 | 提案时 | 应用可直接取得 | 使用时 |
|---|---|---|---|
| 01–17 世界背景与机制 | 只写本条确实要确定的内容，必要时选所用的原材料 | 已有概况、规划、资料和选中原文的身份与版本 | 核实际行程、物价、历法、能力门槛或所在制度。独立背景维护仍由 G4 承接 |
| 30–31 来路、反例和范围 | 主创选择实际采用的依据，指明不能坐实的部分 | 核作者原件、来源、读取范围、版本及确认结果 | 比较新证据和反例。引用只证明材料存在，证明力由主创判断 |
| 32–35 公开说法、角色、读者、留白 | 不在规则稿内复制知情名单、揭示进度或尚未选用的假说 | 查已有决定、原件、章位、使用范围和独立规划 | 沿 35–39 核说听各方、故事时点和读者已见部分。试写只在本稿生效 |
| 36 版本、原件和缘由 | 按真实意图区分改错、以后变法和改待审稿。理由有据才说明 | 取得实际目标、旧值、作者手改、采用结果、新旧版关联 | 旧章适用哪条按故事时期核对，改稿原因不能靠版本号猜 |
| 37–38 受影响内容及文学作用 | 已知直接影响可在稿外说明，不承诺已经查遍全书 | 只能回查已有的明确引用和相应原件 | 从确有关系的角色行动、后果与后文追查，主创判断怎么写、哪里需改。正式修改另核授权 |

##### 怎样在使用时取得可靠分项

1. **先看这次要完成什么。** 一场戏可以直接按有效条文创作。只需找一句话就回读原文，想改其中一句就取完整条目和可辨的上下文。适用资格、跨条比较、计算和影响检查各自只取有关条件。查阅本身不发起另一次隐藏模型调用。
2. **先用已经核实的来源。** 应用提供当前有效原件、版本及能直接核到的对象。缺少现成分项时，主创对当前问题指出有关原句、条件组合、单位和例外，另查角色经历和事件。确需同文消歧时用能辨认的上下文及位置，不凭第一次命中。若现有入口不能可靠取得这一项，说明缺口，不虚构已保存的资料。
3. **分清哪一步已获证实。** 应用能核“这句话还在”，主创判断“它限制的究竟是什么”。对象、语义和输入都有可靠依据，才让应用作相应的确定性比较或计算。仅有模型解释时可给带前提的试算并说明缺项，不将解释或试算自动登记为正式事实。明确的已有条文无须重复请作者确认。遇到影响眼前写法的真正歧义，先排查来源和时期，仍需取舍时只问这一处。
4. **区分这次使用与长期保留。** 临时读法、算例和文学推演只服务本次委托。需要后续可靠复用、单独纠正或重算时，保留能定位的分项、同版原句及必要依赖。现有来源已经够用时不另建副本。分项作用限于已核范围，作者只纠正提取错误时不得改写正确的原条文。 确有持续使用需要的部分按方案 D 复用 Hook，后台只补尚未解决的范围。
5. **重看作者最终采用的文字。** 只改待审稿时，正式规则和正式分项保持。正式采用成功后，从新版本重新核对。未核实、与新版不符或失去依据的分项和依赖结果退出当前使用，旧版迟到结果不得恢复。独立有效的来源继续使用。在新版本上确认适用条件、计量基准及例外后才恢复相关分项。09G 仍可返回有效完整条文，不能把旧值或未知值当成零。

##### 用同一条规则比较不同任务

| 场景 | 直接用什么 | 额外要做什么 |
|---|---|---|
| [东渡口送药](../notes/2026-12-27-worldbuilding-and-world-rules-scope.md#world-revisions) | 完整条文写明新令施行以后、东渡口、二更至天亮、禁载客、县署急救牌例外、查实罚船主三日船钱 | 只写一次弟弟试着托船夫带药，保留运货是否另有规定的余地。要断言当夜是否违规，另查实际时点、是否载人、谁持牌。查处罚再核是否查实和执行 |
| [试行验秤与病假](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4552) | 区分试行验秤、个人正式资格、[一次准假](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4573) | 只问张小葵能否缓验，先读当时批示及期限。不能从个人病假提炼普遍免验规则 |
| 写一次突破 | “每次突破境界，修炼者都会损失十年寿命。” | 侧重人物愿不愿付代价。无须为了写一次犹豫而建立全书寿命账 |
| 核三次突破 | 假设三次都符合当前同一规则，本人承担，无豁免或恢复 | 应扣三十年。不能据此给出剩余寿命。需另有起点、经过的时间、其他增减及实际支付依据。若只证实两次，第三次仍未知，不冒称总共两次 |
| 作者改“每次”为“首次” | 新稿未采用前按原规则。正式追溯改定后，即使“十年”原句仍匹配也要停用旧累计结果 | 若三次中含符合条件的首次，按新版累计应扣十年。若是故事中途变法，先核旧法区间和“首次”相对哪段时期，不把历史扣减一律改成十年 |
| 同一条里两次写“十年” | “每次开门，守门人折寿十年。同行者擅闯，也折寿十年。” | 作者只改擅闯一项，按“同行者擅闯”及上下文核第二处，提交整条新稿。核守门人的条件与数值未变。若位置仍有歧义，不能全局替换 |

**旧示例仅供比较。** 以下 `parts` 属于未采用的方式 A，不是方案 D 的参数，也不发送给模型。即使能定位两段字样，也不能单凭它们推定哪些事件算突破、有没有豁免、某人已实际扣减几次。

```json
{
  "content": "每次突破境界，修炼者都会损失十年寿命。",
  "parts": [
    {"kind": "条件", "quote": "每次突破境界"},
    {"kind": "代价", "quote": "修炼者都会损失十年寿命"}
  ]
}
```

分项取得方式 D 已定稿。三项前台工具指令、参数和条件提示已同步定稿。后续专项计算与独立维护能力按[原任务 G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#world-rule-parts-delivery)的场景核实。

<a id="writing-rule-instructions"></a>

### 18.16 第三组 · 09H、11C、11D 全书写作要求工具级指令（2026-12-27 作者整体定稿）

**定稿范围。** 沿用[四项原则](#authoring-tool-design)、[第三组职责](#other-knowledge-tool-boundaries)、[模型 23 的 35 项分工](../domain/23-style-and-author-intent.md#writing-implementation-scope)及[创作全程 Hook 定位](../domain/25-maintenance-hooks.md#hook-lifecycle)。作者整体确认 §18.16.1–4 的工具名称、能力用途、使用条件、操作方法、参数及可用分支、结果解释和 14 条条件性提示。示例仅说明用法。§18.16.5–6 说明现状和应用分工，具体 Hook 触发、注册和调度仍沿原任务另审。尚未切换运行时。实施与真实验收沿 [VS-00G G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirements-delivery)。

| 作者当前委托 | 对应结果 | 容易多做的事 |
|---|---|---|
| “这本书写到钟声有什么讲究？” | 查正式写作要求时用 09H 合查。若问钟真的会怎样，另查 09G 或原章 | 不宜先把“钟声”归入单一类别，漏掉另一类限制 |
| “拟一条全书通用的钟声写法给我看。” | 11C 提一份表达规则稿 | 不新设钟楼机制，不改整书简介 |
| “拟一条限制，不能用时间倒流抹掉主角选择的代价。” | 11D 提一份内容约束稿 | 不写成世界里没有时间倒流 |
| “只在这段删掉解释，孩子放碗的动作别动。” | 沿指定稿局部改写，核手改和保留项 | 不启动两项提案，不把反馈记成全书偏好 |
| “以后全书都按刚才的分寸写。” | 核清作者明确选择的那一点，沿作者取舍处理 | 已经说定的要求不再交同义提案。不得从一处概括出整套样本习惯 |

**模型可见范围。** 每项的能力用途、使用条件、操作方法和结果解释四段引文顺序组成该工具的 `description`。操作与结果各段完整列出，共用语义在单个工具中只发一次。参数表中列规定可用形状，末列是对应参数的原文说明。只提供当次真正可用的字段和值，不收未声明参数。§18.16.4 仅在结果相符时返回。编号、审阅示例、设计分析与 Hook 内部工作均不随声明发送。

<a id="read-writing-rules"></a>

#### 18.16.1 09H 查阅全书写作要求 · `read_writing_rules`

**能力用途**

> 查本书当前已确认的风格规则和创作约束，弄清全书怎样写、哪些情节手段受到限制。

**使用条件**

> 作者要核对正式要求，或写作、改稿、审读、拟定新要求时依据不足，就用本工具。已有完整有效的依据可直接用。整体文风查作品概况，局部要求看当前委托、所指原稿和作者取舍，世界规律另查。

**操作方法**

> 传 `{}` 合查两类，不确定类别时先合查。按当前提供的条件缩小范围，同名先核条文和出处。先看这条要求是否适用于眼前的人物、场景和稿件。相容要求一起遵守。对同一问题，依次参考有效反馈、局部委托、上层委托、长期偏好和样本。局部例外只限指定范围，不能用含糊反馈推翻明确限制。确有冲突，查证后仍影响本次写法且需要作者决定时，只问这一处。

**参数**

首查用空对象，或只填 `rule_type`、只填 `query`、同时填这两项，或单填 `target_ref`。仅在两项组合能真实执行时才提供组合。续读只能单填 `cursor`。所有引用均为本次可用的非空字符串。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `rule_type` | 首查可选，`STYLE_RULE` 或 `CONSTRAINT` | 只看一种时选对应类别。省略就合查两类。 |
| `query` | 首查可选，非空字符串，仅支持字面检索时提供 | 填标题、条文或标签中可能出现的一个词句。可同时限定类别。没命中可换词或浏览。 |
| `target_ref` | 首查时单独使用，本次可读的单条写作要求引用 | 选本工具提供的 `ref`，不要用标题、稿件或取材引用代替。 |
| `cursor` | 仅续读，非空字符串 | 只传本工具上页返回的 `next_cursor`。换类别、换词、换目标或版本变化时重新查。 |

**结果解释**

> `facts` 逐条列出结果，`ref` 用于定位。`data.type` 中 `STYLE_RULE` 管表达，`CONSTRAINT` 管内容取舍。读 `data.content` 核原意，`data.summary` 和 `data.tags` 只帮助查找。按版本和覆盖范围使用。局部没找到不能推断全书没有，档案为空也要遵守适用的作者要求。续读只传 `cursor`，值取上页的 `next_cursor`。查阅不授权改写或采用。

**审阅示例，不发送。** 以下各次调用互相独立。W2 是本次可读的写作要求，P4 是上一页实际返回的续读标记。

```json
{}
```

```json
{"rule_type":"STYLE_RULE"}
```

```json
{"rule_type":"CONSTRAINT"}
```

```json
{"query":"失忆"}
```

```json
{"rule_type":"STYLE_RULE","query":"旁白"}
```

```json
{"target_ref":"W2"}
```

```json
{"cursor":"P4"}
```

首查按词只匹配标题、条文或标签，不作语义穷尽承诺。查询与类别同时出现时取交集。条目跨页时，应用核对同一来源的版本与已读范围。片段只证明实际看到的部分，读齐该条再按完整要求使用。

<a id="propose-style-rule"></a>

#### 18.16.2 11C 提交新增全书风格规则稿 · `propose_style_rule`

**能力用途**

> 给作者一份可以单独审阅的全书表达规则稿，说明本书在什么情况下采用怎样的写法。

**使用条件**

> 需要为本书拟一条持续适用的叙述、视角、语言、节奏或对白写法时使用。只改本稿、试一种写法、参考样本或调整整体文风摘要时不用。若要拟定情节取舍或解决冲突的限制，用创作约束稿。

**操作方法**

> 写清适用情境、希望保留的表达、要避免的写法和已知例外。保留“尽量”“只在”等分寸。不要把一次润色、反复出现的写法或对一稿的认可推成长期偏好，也不要把“克制些”擅自改成字数或比例。
>
> 先核已有要求和作者原话。已说定的持续要求沿作者取舍处理，除非另要规则稿，不重复提案。引用正文先读原章。作者要求逐字登记规则时走原文登记。沿稿先核指定版本，保留作者手改。每稿一条，不重复交付，不用新增代替修改或撤下。两项可分别决定时才分稿，作者要求一起决定时不拆开采用。

**参数**

由本工具确定类别和全书范围。不接收替换目标、类别、作用范围、原文位置编号、版本或后台任务参数。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `title` | 可选，非空字符串 | 用短标题说明这条要求管什么。 |
| `content` | 必填，非空字符串 | 写成可独立阅读的全书表达要求，保留条件和例外。说明与备选留在稿外。 |
| `tags` | 可选，不重复的非空字符串数组 | 只填有助于查找的词。标签不能代替条文中的范围或例外。 |
| `used_materials` | 必填，不重复的本次有效取材短引用数组 | 只列真正用于本稿的材料。读过但未用的不选，指定底稿另列。没有另用材料填 `[]`。 |
| `base_delivery_ref` | 仅支持沿稿修订时提供，指定底稿未明示绑定时必填，单个已读稿件引用 | 选作者指定的同类未采用稿。仅参考时不填，不能用它替换正式条目。 |
| `proposal_note` | 可选，非空字符串，仅可保留稿外说明时提供 | 简述依据、建议、例外或影响，说明不随规则入书。 |
| `request_confirmation` | 必填，布尔值。不可随稿提问时仅允许 `false` | 只交稿填 `false`。确需作者现在决定这一稿且允许随稿提问时填 `true`。多稿比较先交齐，已有明确决定不重复问。 |
| `after_answer` | 仅 `request_confirmation=true` 时必填，`continue` 或 `finish` | 作者决定后还有核对、答复或续写选 `continue`，决定后本次委托已完成选 `finish`。 |

当前只允许交稿时，移除 `after_answer`，`request_confirmation` 只允许 `false`，该字段说明改用以下原文。

> 当前只交稿，填 `false`，不传 `after_answer`。

**结果解释**

> 核对交付的是一条表达规则稿。交稿不改变作品概况、正式规则或正文，也不把样本中的人物、事实和其他写法带进本书。
>
> `delivered` 表示已交稿，`reused` 表示沿用已有原件，`no_change` 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。`not_done` 按原因补查或改正，`unknown` 先核实原记录，不直接重试。

**审阅示例，不发送。** 第一例作者明确要另拟写法，只看一版，没有另用材料。第二例作者希望根据已读、可用的样本 M3 拟一条本书写法，允许保留稿外说明。

```json
{"content":"全书写到钟响时，先写听者的反应，尽量不由旁白解释钟声的含义。","used_materials":[],"request_confirmation":false}
```

```json
{"title":"重逢场景中的留白","content":"本书写久别重逢，优先用称呼和动作表现关系变化。人物愿意亲口说清时，保留那句直白的话。","tags":["重逢","对白"],"used_materials":["M3"],"proposal_note":"只借鉴样本的表达方法，保留直说的例外，不规定每次都攥袖口。","request_confirmation":false}
```

只有“这段母子重逢少解释一点”时直接改指定稿。已经明确“以后全书照这样写”且没有另要独立稿时沿作者取舍。若只想调整作品整体文风摘要，沿概况处理。

<a id="propose-writing-constraint"></a>

#### 18.16.3 11D 提交新增全书创作约束稿 · `propose_writing_constraint`

**能力用途**

> 给作者一份可以单独审阅的全书创作约束稿，说明情节构思、内容取舍或冲突解决方式应守的边界。

**使用条件**

> 需要为本书拟一条持续适用的内容限制时使用。只限制怎么讲述，用风格规则稿。只讨论、试写或修改本稿时不用。世界里什么能发生、人物知道什么、这一章先不揭开什么，各按相应设定、经历或当前要求处理。

**操作方法**

> 写清限制的是哪类内容、做法或结果，保留适用条件、允许的做法和已知例外。例如禁止靠失忆解围，仍可允许人物失忆。不要把一次纠偏扩大为全书禁令，也不要借约束替作者决定谜底或结局。
>
> 先核已有要求和作者原话。已说定的持续要求沿作者取舍处理，除非另要规则稿，不重复提案。引用正文先读原章。作者要求逐字登记规则时走原文登记。沿稿先核指定版本，保留作者手改。每稿一条，不重复交付，不用新增代替修改或撤下。两项可分别决定时才分稿，作者要求一起决定时不拆开采用。

**参数**

由本工具确定类别和全书范围。不接收替换目标、类别、作用范围、原文位置编号、版本或后台任务参数。

| 参数 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `title` | 可选，非空字符串 | 用短标题说明这条要求管什么。 |
| `content` | 必填，非空字符串 | 写成可独立阅读的全书创作边界。明确限制到哪一步，不扩大原意，拟稿理由与备选留在稿外。 |
| `tags` | 可选，不重复的非空字符串数组 | 只填有助于查找的词。标签不能代替条文中的范围或例外。 |
| `used_materials` | 必填，不重复的本次有效取材短引用数组 | 只列真正用于本稿的材料。读过但未用的不选，指定底稿另列。没有另用材料填 `[]`。 |
| `base_delivery_ref` | 仅支持沿稿修订时提供，指定底稿未明示绑定时必填，单个已读稿件引用 | 选作者指定的同类未采用稿。仅参考时不填，不能用它替换正式条目。 |
| `proposal_note` | 可选，非空字符串，仅可保留稿外说明时提供 | 简述依据、建议、例外或影响，说明不随规则入书。 |
| `request_confirmation` | 必填，布尔值。不可随稿提问时仅允许 `false` | 只交稿填 `false`。确需作者现在决定这一稿且允许随稿提问时填 `true`。多稿比较先交齐，已有明确决定不重复问。 |
| `after_answer` | 仅 `request_confirmation=true` 时必填，`continue` 或 `finish` | 作者决定后还有核对、答复或续写选 `continue`，决定后本次委托已完成选 `finish`。 |

当前只允许交稿时，移除 `after_answer`，`request_confirmation` 只允许 `false`，该字段说明改用以下原文。

> 当前只交稿，填 `false`，不传 `after_answer`。

**结果解释**

> 核对交付的是一条创作约束稿。交稿不改变世界规律、人物经历、揭示安排或已写正文，也不说明已经查完所有受影响的章节。
>
> `delivered` 表示已交稿，`reused` 表示沿用已有原件，`no_change` 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。`not_done` 按原因补查或改正，`unknown` 先核实原记录，不直接重试。

**审阅示例，不发送。** 第一例作者要新拟一条限制，不改世界机制。第二例沿作者指定的同类未采用手改稿 D3，另用有效材料 M6，作者希望先作决定再续写。以下引用只在对应能力和授权存在时可用。

```json
{"content":"全书不得靠突然失忆免除人物已经作出的承诺。失忆可以发生，承诺带来的后果仍须处理。","used_materials":[],"request_confirmation":false}
```

```json
{"title":"保留选择的后果","content":"本书不得用时间倒流抹去主角为自己选择付出的代价。可以倒叙，也可以写人物设想另一种结局。","used_materials":["M6"],"base_delivery_ref":"D3","request_confirmation":true,"after_answer":"continue"}
```

限制用超自然能力解决情节，不意味着世界没有这种能力。若只说“先别揭药的用途，等她亲眼看见”，沿原取舍、信息差和揭示安排核条件，不将其自动写成全书禁令。

<a id="writing-rule-feedback"></a>

#### 18.16.4 条件性提示原文

应用只随相应结果提供命中的提示和真实可用的下一步。已取得部分结果时说明覆盖范围，不以空页代替无记录。共用的引用或未知结果提示也适用于读取，不能据此把未明确的结果说成已失败或已生效。不把句意分类或猜测的作者偏好写成应用已核定的事实。

| 实际情况 | 发给模型的提示 |
|---|---|
| 09H · 字面未命中 | 本次范围内没有相同字样。可换词或取消筛选，不能据此断定没有相关要求。 |
| 09H · 单类为空 | 本次所查类别没有已确认条目。不能由此判断另一类。 |
| 09H · 两类均已查空 | 本书当前没有已确认的全书风格规则和创作约束。仍须核对适用的作者要求，无需先建规则才能写。 |
| 09H · 条目跨页 | `part_index` 和 `part_count` 表示同一条目的片段。按同一版本读齐再引用整条要求。 |
| 09H · 续读失效 | 请按原来的目的重新查询，不拼接不同版本的片段。 |
| 09H · 读取失败 | 本次未取得所问资料。不能把读取失败当作没有要求。 |
| 09H · 多个可能对象 | 先按条文、适用范围和出处辨认，不默认选第一条。 |
| 11C、11D · 只可新增 | 本次没有替换或撤下正式条目的结果。请核实原条目和可用的维护入口，不要另增相反要求。 |
| 11C、11D · 底稿或手改无法核实 | 未能沿稿修订。先回读指定原件和手改版本，不要改用最近一稿。 |
| 11C、11D · 取材不可用 | 本次未交稿。请补查相应依据，不要删掉实际使用的材料来绕过核对。 |
| 11C、11D · 稿已交付但未成题 | 稿件已交付，尚未形成确认题。仍需作者决定时沿该原件办理，不要重交。 |
| 11C、11D · 整体处置不可用 | 当前无法将这些内容作为整体生效。保留作者要求一起取舍的意图，不要分别办理部分采用。 |
| 共用 · 引用不适用 | 该引用当前不可用。请从本书本次提供的来源重新定位，不借用其他作品或会话的编号。 |
| 共用 · 结果未知 | 先回查实际原件和回执。仍未查明时说明结果未知，不重复提交或宣称成功。 |

#### 18.16.5 已有能力、拟调整和应用责任（不发送）

**现状基线 `a6c86115`。** [本书概况](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L4)有整体基调与文风摘要。[现行工具](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L67)用 `read_archive` 的 `rules` 读取本书规则。按[现行分类](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)，其中含世界规则、风格规则、创作约束。[当前查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)取本书已确认条目，[投影](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)含引用、版本、类型、范围、原文、摘要和标签。[通用提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)仍要求新增时由模型明确类别。已有[正式新增事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1927)，[现行替换](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590)仅限世界规则。没有核到这三项独立工具已实发或完整的写作要求替换、撤下、恢复路径。历史[同一材料分作伏笔和风格稿](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1553-L1555)只证明该次实际链路。

| 应用需要保障什么 | 这版的处理 |
|---|---|
| 查询范围和低误用 | 09H 固定限定本书正式的 `STYLE_RULE` 和 `CONSTRAINT`，可选的 `rule_type` 直接沿用返回类别。首先限定真实类别、词句和对象范围，再分页。不能拿一页混合条目做局部筛选后宣布没有。只查某类时不为另一类作结论。按词与按类别可合用，单条回查和续读各自独占。仅支持单独按词时省去参数说明中“可同时限定类别。”一句 |
| 结果与引用 | 沿[统一分页](#model-tool-cursor)保留读口状态、覆盖、来源及可续读范围。按应用当前提供的合法值使用 `ref`，不以序号或显示名称判定。分页片段按 `part_index`、`part_count`、目标及材料版本核齐。同一会话换条件需重查，跨会话只可重新定位同书有效原件。查到条文不授予改档或替换权限 |
| 新增一条 | Application 固定 11C 对应 `STYLE_RULE`、11D 对应 `CONSTRAINT`。用工具名确定分类，无 `category`、`scope`、`replacement`、`parts` 或 Hook 参数。条文可说明适用情境与例外，但不能用全书条目存放只改本次的要求。同一意图只交一份。若写法和情节限制是独立选择，按需要各交一份，逐项核实处置。作者要一起取舍而缺少整组处置能力时，只保留完整方案并说明限制，不擅自让其中一项生效 |
| 改口、重复与正式修改 | 已明确的长期决定沿[作者原话](../06-memory-context-and-trace.md#455-对话中的作者决定)及原回执使用。改旧决定、修订指定底稿、修改正式条目、撤下条目分别办理。先只核实际适用的要求，既有依据够用时不强制查一次 09H。遇到旧规则冲突先看范围、有效决定及局部例外，未解决的实质分歧才询问。没有合法改档入口时保留作者新意图，说明原条目仍在，不能用 11B 或新增反向条目冒充已改。仅交付或采用一章不自动登记偏好 |
| 原件、权限与反馈 | 沿[统一交付](#p1-unified-delivery-tool-contract)仅按当前作品、会话、委托和真实资格提供参数。已明确绑定指定手改底稿时省去底稿字段。无法保持同类稿件来源、版本和未改文字时不开放沿稿分支，也不能悄悄另起。稿外说明不能单独保存时不提供该字段。取材引用不能代替稿件引用。应用核实后再给出实际结果，读、提、问、写分别回执。正式资料按作品隔离，临时授权不可跨会话继承 |
| 恢复与不同层次的要求 | 先核来源、范围、有效性，再沿[模型 23 §23.7](../domain/23-style-and-author-intent.md#writing-implementation-scope)处理有效反馈、局部委托、上层委托、长期偏好和样本。已给的局部例外只限本处，结束后重读仍适用的要求。09H 不承担整套优先级，也不承载偏好库、风格样本或对话取舍 |

<a id="writing-rule-hooks"></a>

#### 18.16.6 与创作全程 Hook 的配合（应用审阅建议，不发送）

[Hook 定位](../domain/25-maintenance-hooks.md#hook-lifecycle)已确认。以下核对时机和操作后果是本次建议。应用仅在有关信息确实能改变写法或保护作者选择时复用相关能力。下列四行不构成固定流程，不由三个工具决定是否运行模型、另查资料或拦稿。[首期执行器注册与调度](../domain/25-maintenance-hooks.md#hook-refactor)已定稿，[B105](../../../tasks/slices/B105-authoring-hooks.md#hook-start)只迁移已有执行器。即使后续调整触发方式，前台工具仍只表达查阅或提案意图，不传执行器、顺序、并发、等待或派单参数。

| 时机 | 先核实哪一件事 | 对应作者场景 |
|---|---|---|
| 创作前 | 所指版本、当前任务、仍有效的明确要求及本次例外是否可用。约束已经齐备时直接写 | “这一版试第一人称”只在该稿生效。作者要沿手改稿改一句，优先核那份原件 |
| 创作中 | 区分缺少正式条文、缺少具体样本、所指不清和只查了一页。需要前者才用 09H，查样本和取舍回原来源 | “像第三十七章那样收尾”只借收尾节奏，不搬用人物和事实。存在未读材料时提供实际可用的续读或核查依据 |
| 交稿与读稿反馈 | 核准目标、两类要求是否各自独立、作者手改是否保住。文学取舍交主创，未建立自动拦截 | [母子重逢](../notes/2026-12-27-writing-style-and-constraints.md#writing-proof)只添一句母亲的感受，保留孩子放碗那句。不能将同一条“不用全知旁白”同时交给 11C 和 11D |
| 正式写入与后续恢复 | 依据真实回执和当前版本刷新有效来源，保留未采用稿的边界。遇到作者改口时分别核原决定和正式档案 | 两份独立稿只确认一份，重开和同书新会话只读到实际生效的条目。上一场的例外已结束，下一场继续按适用的全书要求写 |

**暂未授权的扩展。** [世界规则分项 D](#world-rule-part-selection)不自动扩展为风格画像、逐次反馈提炼、偏好自动升级或跨书调用。独立样本治理沿 [B55](../../../tasks/slices/B55-style-objects-and-consumption.md#作品风格的适配边界)，具体主动补查和触发方案沿 [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#hook-delivery)，自动审读沿 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)。核对基础供给、应用补充与主创实际工具观察时要分别追溯真实来源，不把后台阅读当作已向主创供给。现有[后台队列](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L42)不能据此宣称已接入风格整理。

[VS-00G G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirements-delivery)验作者真实委托、实际可选声明、当前输入与按需查回的不同材料、后继真实请求、原稿和正式回执、重开后的成稿及作者返工。已有场景和覆盖缺口分别核实，设计定稿不代签产品实现。

<a id="plot-and-foreshadowing-instructions"></a>

### 18.17 第三组 · 09I、09J、12A、12B 剧情事实与伏笔工具级指令（2026-12-27 作者整体定稿）

**定稿范围。** 沿[四项原则](#authoring-tool-design)、[第三组职责](#other-knowledge-tool-boundaries)、[关键剧情事实 26 项](../domain/22-continuity-model.md#plot-implementation-scope)、[伏笔与悬念 30 项](../domain/22-continuity-model.md#foreshadowing-implementation-scope)和[创作全程 Hook](../domain/25-maintenance-hooks.md#hook-refactor)设计。工具名和职责沿 §18.14。作者整体确认 §18.17.1–5 的能力用途、使用条件、操作方法、参数及条件分支、结果解释和 17 条条件性提示。示例仅供审阅。§18.17.6–7 说明应用与验收分工。运行时声明和写入权限未改变。实施及验收沿 [VS-00G G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#plot-tool-review)。

| 同一段材料，作者这次想做什么 | 合适的处理 |
|---|---|
| “那个女人到底怎么说的？” | 用 06、07 找到并读原句。读到就可以回答，不必建档 |
| “关于旧砣的来历，咱们单独确认过什么？” | 09I 核对已确认的事实条目及限定 |
| “之前给这枚砣留了什么疑问？” | 09J 查已留的线索和期待。未单列的细节仍可回看正文 |
| “只把她说过物归原主这件事拟成一条记录。” | 12A 交一份事实稿，保留说话人，不指认原主 |
| “原主是谁先别定，拟一条值得追下去的伏笔。” | 12B 交一份伏笔稿，问题可以保持开放 |
| “写到这里，这个问题收了吗？” | 取所需前后文，按已查范围分析。已有条目可用 09J 定位。只问进度时不交新稿，不改正式结论 |

**模型可见范围。** 每项的能力用途、使用条件、操作方法、结果解释四段引文依次组成该工具完整的 `description`。参数表末列为对应字段的说明原文，中列规定当次能提供的类型、互斥和必填条件。实际值、可用引用和材料索引由应用据实提供。共用规则已经写入各项，不重复拼接 §17.5 或 §18.7。只在实际情况相符时返回 §18.17.5 的提示。编号、表头、审阅示例、方案依据和 Hook 内部处理不发送。

<a id="read-plot-facts"></a>

#### 18.17.1 09I 查阅关键剧情事实 · `read_plot_facts`

**能力用途**

> 查本书已单独确认的关键剧情事实，核对发生了什么、谁说过什么、事情到了哪一步。

**使用条件**

> 要查已留档的事实，或续写、回改、审读时需要核实这些记录，就用本工具。已有可靠依据可直接用。核原话、先后或当时的处境要回到相应原件。想知道留下了什么疑问，查阅伏笔与悬念。

**操作方法**

> 浏览传 `{}`。按词或按条目查找时，只填本次提供的一项条件。同名先核内容和出处。保留说话人、条件、否定和未确定的部分。说过不等于属实，答应不等于办完。分清作者已定但正文尚未展示的前史、已经写出的事和未来安排。回写旧章时另核当时谁已知情。

**参数**

首次浏览传 `{}`，按词只填 `query`，按条目只填 `target_ref`。续读只填 `cursor`。四种形状互斥，不收其他参数。

| 参数 | 类型与条件 | 发给模型的参数说明 |
|---|---|---|
| `query` | 首查可选，非空字符串，仅支持字面查找时提供 | 填事实标题、内容或标签中可能出现的一个词句，按字面查找。没命中可换词或浏览。 |
| `target_ref` | 首查可选，单个本次可读的剧情事实条目引用 | 选本次可用的剧情事实 `ref`。不要填人名、章号、稿件引用或取材短引用。 |
| `cursor` | 仅限续读，非空字符串 | 只传本工具上页的 `next_cursor`。换词、换目标或来源变化时重新查。 |

**结果解释**

> `facts` 只列本次查到的 `PLOT_FACT` 条目。`ref` 用于定位，读 `data.content` 核原意，`data.summary` 和 `data.tags` 只帮助查找。按版本和已读范围使用。未查到条目不能推断书里没发生，条目顺序也不能当作故事先后。有 `next_cursor` 时，续读只传 `cursor`。查阅不授权改写或采用。

**审阅示例，不发送。** 以下为四次独立调用，分别演示浏览、按词、按条目和续读。引用均假定由本次应用提供。按“借秤”没查到记录时，可以改搜“半袋谷种”，也可以直接去查正式原章。已有一条关于买秤的事实，也不能据此认定后来出现的旧砣就是随秤买的那一枚。

```json
{}
```

```json
{"query":"半袋谷种"}
```

```json
{"target_ref":"F3"}
```

```json
{"cursor":"C1"}
```

<a id="read-foreshadowing"></a>

#### 18.17.2 09J 查阅伏笔与悬念 · `read_foreshadowing`

**能力用途**

> 查本书已单独确认的伏笔与悬念，找回留下的线索、疑问、误导或读者期待，以及已说明的揭示安排。

**使用条件**

> 要查已有伏笔，或构思、续写、回改、审读时需要接续一条期待，就用本工具。近处的悬念能从原文直接接上就继续写。核实已经发生的事，查剧情事实或正式原文。

**操作方法**

> 浏览传 `{}`。按词或按条目查找时，只填本次提供的一项条件。先认准具体问题。同一件物品可以牵出几个问题。分清准备怎样写、正文给过什么、后文回应了什么。问是否回收时，按目标位置和阅读顺序对照前后原文，说明已回应和仍未定的部分。尊重揭示条件和有意留白，不自定期限。作者不再追踪也不能据此说已经回收。

**参数**

首次浏览传 `{}`，按词只填 `query`，按条目只填 `target_ref`。续读只填 `cursor`。四种形状互斥，不收其他参数。

| 参数 | 类型与条件 | 发给模型的参数说明 |
|---|---|---|
| `query` | 首查可选，非空字符串，仅支持字面查找时提供 | 填线索标题、内容或标签中可能出现的一个词句，按字面查找。没命中可换词或浏览。 |
| `target_ref` | 首查可选，单个本次可读的伏笔与悬念条目引用 | 选本次可用的伏笔 `ref`。不要填剧情事实引用、章号、稿件引用或取材短引用。 |
| `cursor` | 仅限续读，非空字符串 | 只传本工具上页的 `next_cursor`。换词、换目标或来源变化时重新查。 |

**结果解释**

> `facts` 只列本次查到的 `FORESHADOWING` 条目。`ref` 用于定位，读 `data.content` 核原意，`data.summary` 和 `data.tags` 只帮助查找。按版本和已读范围使用。已留档不证明正文已埋设、谜底已定或已经回收。没查到条目也可能有原文铺垫。有 `next_cursor` 时，续读只传 `cursor`。查阅不改变进度或作品。

**审阅示例，不发送。** 以下为四次独立调用，分别演示浏览、按词、按条目和续读。引用均假定由本次应用提供。“院门为何开着”在后文得到交代，不能顺带判断“旧砣的原主是谁”也已回应。即使两处都写到秤，也要先认清这次追问的对象。

```json
{}
```

```json
{"query":"旧秤砣"}
```

```json
{"target_ref":"H2"}
```

```json
{"cursor":"C2"}
```

<a id="propose-plot-fact"></a>

#### 18.17.3 12A 提交新增关键剧情事实稿 · `propose_plot_fact`

**能力用途**

> 给作者一份可以单独审阅的关键剧情事实稿，记录一件有依据、值得以后查回或纠正的事。

**使用条件**

> 确需新增一条独立事实记录时使用。只查证、回顾或续写，直接用有效原件。只整理某个人的一处言行，用人物经历整理。要留下未解的问题，用伏笔稿。

**操作方法**

> 一次只写一件事，写到依据能证明的那一步。保留当事人、说话人、关键细节和必要限定。传闻只能据实记为谁说过什么。记录作者说定但正文尚未呈现的前史时，标明来源和未呈现的部分。不要把计划、试稿、动机猜测或可能的谜底写成事实。依据不够，先查原件或说清缺口。
>
> 核对本书已有资料和作者原话，依据够用就不重复查。声称正文已经写过，先读相关原章。作者已说定的取舍无需重复提案，除非另要独立稿。逐字登记走原文登记。修改未采用稿时先读准指定版本，保留作者手改。不要用新增代替修改或撤下正式条目。作者要求一起取舍时不拆开采用。

**参数**

一次交一份剧情事实稿。只接收本次声明的参数。以下为各能力均可用时的字段说明，实际取材和确认分支见表后。

| 参数 | 类型与条件 | 发给模型的参数说明 |
|---|---|---|
| `title` | 可选，非空字符串 | 用短标题点明这件事。记录证词时点明是谁的说法。 |
| `content` | 必填，非空字符串 | 写成可独立阅读的一件事。写清实际进展、条件和未证实之处。关键限定放在事实稿里。 |
| `tags` | 可选，非空字符串数组，值不重复 | 只填便于找回这件事的词。标签不能证明人物身份或因果。 |
| `used_materials` | 必填，本次有效取材短引用的数组，值不重复 | 只列真正用于本稿的有效材料短引用，底稿另列。只有应用已明确绑定足以支持此事的作者原话且没另用材料时，才填 `[]`。 |
| `base_delivery_ref` | 仅支持沿稿修订且应用未明确绑定底稿时提供，沿稿必填，单个已读稿件引用 | 选作者指定的同类未采用稿。仅参考时不填，不能用它替换正式条目。 |
| `proposal_note` | 可选，非空字符串，仅能独立保存稿外说明时提供 | 简述为何值得单独保留或还有什么要查。说明不随条目入档。 |
| `request_confirmation` | 必填，布尔值。不可随稿提问时仅允许 `false` | 只交稿填 `false`。确需作者现在决定这一稿且允许随稿提问时填 `true`。多稿比较先交齐，已有明确决定不重复问。 |
| `after_answer` | 仅 `request_confirmation=true` 时提供且必填，`continue` 或 `finish` | 作者决定后还有核对、答复或续写选 `continue`，决定后本次委托已完成选 `finish`。 |

未绑定可独立作证的作者原话时，`used_materials` 至少一项，说明改用以下原文。若连可选依据也没有，先提供可用查证入口，不声明无合法取值的提案工具。

> 只列真正用于本稿的有效材料短引用，底稿另列。至少选一项支持这件事的依据。

已明确绑定作者原话、没有其他可选材料时，`used_materials` 只允许 `[]`，说明改用以下原文。

> 本次已绑定作者原话，没有其他可选材料。只据该原话拟稿填 `[]`。需要其他依据时先补查。

只可交稿时移除 `after_answer`，`request_confirmation` 只允许 `false`，说明改用以下原文。

> 当前只交稿，填 `false`，不传 `after_answer`。

**结果解释**

> 核对交付的是一条事实稿。交稿没有改原章，也没有确认传闻内容、创建伏笔或改变人物所知。
>
> `delivered` 表示已交稿，`reused` 表示沿用已有原件，`no_change` 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。`not_done` 按原因补查或改正，`unknown` 先核实原记录，不直接重试。

**审阅示例，不发送。** 第一例据已读的女客证词 M3 只拟一稿。第二例据买秤原段 M4 另拟一条，作者希望当下取舍，随后还要继续写。两例互相独立。作者只问“买还是借”时直接答，不生成提案。

```json
{"title":"女客的说法","content":"女客说报秤的人姓韩。这句话没有指明那人就是韩无忧。","used_materials":["M3"],"request_confirmation":false}
```

```json
{"content":"张小葵在三十里集用零钱和半袋谷种买下这杆秤，复验后带走。","used_materials":["M4"],"request_confirmation":true,"after_answer":"continue"}
```

<a id="propose-foreshadowing"></a>

#### 18.17.4 12B 提交新增伏笔稿 · `propose_foreshadowing`

**能力用途**

> 给作者一份可以单独审阅的伏笔稿，保留一条值得后续照应的线索、悬念、误导或读者期待。

**使用条件**

> 确需新增一条独立伏笔时使用。可以从已写的细节发展，也可以先提尚未写入的构想。只讨论可能性、续写眼前场景或判断是否回收时，直接处理。只记已发生的事，用剧情事实稿。

**操作方法**

> 一次围绕一个可以独立取舍的问题或期待。分清正文已经给出的线索、仍未确定的部分和建议怎样回应。新构想注明尚未写入。作者已定的答案、揭示条件和有意留白照原意保留。未定就保留疑问，不硬编谜底或期限。不要把已纠正的错误当成伏笔，也不要借这份稿改大纲或登记回收。
>
> 核对本书已有资料和作者原话，依据够用就不重复查。声称正文已经写过，先读相关原章。作者已说定的取舍无需重复提案，除非另要独立稿。逐字登记走原文登记。修改未采用稿时先读准指定版本，保留作者手改。不要用新增代替修改或撤下正式条目。作者要求一起取舍时不拆开采用。

**参数**

一次交一份伏笔稿。只接收本次声明的参数。以下为各能力均可用时的字段说明，实际取材和确认分支见表后。

| 参数 | 类型与条件 | 发给模型的参数说明 |
|---|---|---|
| `title` | 可选，非空字符串 | 用短标题点明线索或期待，未定的答案不要写成定论。 |
| `content` | 必填，非空字符串 | 写清要照应什么。已有铺垫和拟写内容分开说，保留未定之处和已知的揭示条件。 |
| `tags` | 可选，非空字符串数组，值不重复 | 只填便于找回这条线索的词。不要用标签把猜想写成定论。 |
| `used_materials` | 必填，本次有效取材短引用的数组，值不重复 | 只列真正用于本稿的有效材料短引用，包括实际采用的揭示限制和留白决定，底稿另列。没有另用材料填 `[]`。 |
| `base_delivery_ref` | 仅支持沿稿修订且应用未明确绑定底稿时提供，沿稿必填，单个已读稿件引用 | 选作者指定的同类未采用稿。仅参考时不填，不能用它替换正式条目。 |
| `proposal_note` | 可选，非空字符串，仅能独立保存稿外说明时提供 | 简述创作考虑、备选写法或改动影响。说明不随条目入档。 |
| `request_confirmation` | 必填，布尔值。不可随稿提问时仅允许 `false` | 只交稿填 `false`。确需作者现在决定这一稿且允许随稿提问时填 `true`。多稿比较先交齐，已有明确决定不重复问。 |
| `after_answer` | 仅 `request_confirmation=true` 时提供且必填，`continue` 或 `finish` | 作者决定后还有核对、答复或续写选 `continue`，决定后本次委托已完成选 `finish`。 |

没有可选材料时，`used_materials` 只允许 `[]`，说明改用以下原文。

> 当前没有可选材料。未另取材的新构想填 `[]`。要依据已有正文或取舍时先补查。

只可交稿时移除 `after_answer`，`request_confirmation` 只允许 `false`，说明改用以下原文。

> 当前只交稿，填 `false`，不传 `after_answer`。

**结果解释**

> 核对交付的是一条伏笔稿。交稿没有改变正文或进度。即使作者采用了这条设计，也不能据此认定正文已埋设或回收，不能把未定的猜想算成已确认的谜底。
>
> `delivered` 表示已交稿，`reused` 表示沿用已有原件，`no_change` 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。`not_done` 按原因补查或改正，`unknown` 先核实原记录，不直接重试。

**审阅示例，不发送。** 第一例只依据已读原段 M5 发展疑问。第二例独立构思，尚无正文，不指定谜底。第三例假定本次明确支持沿未采用稿 D2 修订，已读作者手改版，另用了原章 M6，且本次委托在作者作答后结束。三例互相独立。

```json
{"title":"旧秤砣的原主","content":"青衣女人留下旧秤砣，说是物归原主。她指的是谁还没有坐实。后文可以从砣底刻痕追查，暂不认定刻痕同源。","used_materials":["M5"],"request_confirmation":false}
```

```json
{"title":"只有一只湿鞋","content":"尚未写入的构想。让归来的船夫只晾出一只湿鞋，留下另一只去了哪里的疑问。答案和揭示时机未定。","used_materials":[],"request_confirmation":false}
```

```json
{"content":"拟在伞的木柄内侧留一行小字。刻字尚未写入正文，谁刻的、为何刻，先留白。","used_materials":["M6"],"base_delivery_ref":"D2","request_confirmation":true,"after_answer":"finish"}
```

<a id="plot-tool-feedback"></a>

#### 18.17.5 按实际结果返回的提示原文

只发与实际回执相符的提示和本次可用的操作。前十条中对范围的断言必须有相应覆盖，不能凭空页、关键词或后台记录推断全书情况。条目定位、来源失效、材料不适用和结果未知分开处理。

| 实际情况 | 发给模型的提示 |
|---|---|
| 09I · 全类确实为空 | 本书当前没有单独确认的剧情事实条目。已有正文和作者取舍仍可查用。 |
| 09J · 全类确实为空 | 本书当前没有单独确认的伏笔条目。正文仍可能有铺垫，规划也可能有安排。 |
| 两项查阅 · 字面未命中 | 本次范围内没找到相同字样。可换词或取消筛选，不能据此排除相关内容。 |
| 两项查阅 · 多个匹配 | 先按内容和出处辨认所指，不默认选第一条。 |
| 两项查阅 · 还有下一页 | 当前结果未读完。要接着查，只向本工具传 `cursor`，值取本页的 `next_cursor`。 |
| 两项查阅 · 单条分片 | `part_index` 和 `part_count` 标明同一条目的片段。读齐同一版本后，才能当作完整条目引用。 |
| 两项查阅 · 续读失效 | 请按原来的目的重新查询，不拼接不同版本的结果。 |
| 两项查阅 · 读取失败 | 本次未取得所问资料。不能把读取失败当成没有记录。 |
| 两项查阅 · 原始依据不完整 | 只能确认条目这样记载。要断言正文已经写出，请回到相应的正式原文核实。 |
| 两项查阅 · 所据原件已换版 | 相关原件已有新版。请重核受影响的说法，其他独立依据分别判断。 |
| 两项提案 · 取材不可用且未交稿 | 本次未交稿。请补查实际使用的依据，不要删掉引用或改填空数组来绕过核对。 |
| 两项提案 · 底稿或手改无法核实 | 未能沿稿修订。先回读指定原件和手改版本，不改用最近一稿。 |
| 两项提案 · 请求了不支持的正式修改 | 本工具只拟新增稿。未替换或撤下正式条目，不要另增一条相反记录。 |
| 两项提案 · 稿已交付但未成题 | 稿件已交付，尚未形成确认题。仍需作者决定时沿该原件办理，不要重交。 |
| 两项提案 · 无法整体处置 | 当前无法将这些内容作为整体生效。保留作者要求一起取舍的意图，不分别办理部分采用。 |
| 四项共用 · 引用不适用 | 该引用当前不可用。请从本书本次提供的来源重新定位，不借用其他作品或会话的编号。 |
| 四项共用 · 结果未知 | 先核实原件和回执。仍未查明时说明结果未知，不重复提交或宣称成功。 |

#### 18.17.6 应用负责的事实与能力差距（审阅说明，不发送）

**已核实的生产代码，基线 `ff0040d8`。** [类型分组](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)已有 `PLOT_FACT`、`FORESHADOWING`。[档案查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L110)仍合查两类，[范围与顺序](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)限定本书、`WORK`、`CONFIRMED`，按资料更新和创建时间排列。[现有读口](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L67)为 `read_archive` 的 `foreshadowing`，[实际投影及分页](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)提供条目引用、版本、`data`、已读范围相关材料。[现有提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)仍用 `propose_world_setting`，新增由模型传类别，沿[实际材料绑定](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1565)和[随稿确认](../../../apps/novel_application/lib/novel_application/question_input.ex#L49)处理。[正式采用](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1806)复核依据再写入，[替换](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)只适用于全书世界规则。此处未发现四个新名称已在生产声明中提供。以下结果用语、条件字段和查阅能力均为目标契约，不能当作现行调用记录。

| 本次设计 | Application 的处理及边界 |
|---|---|
| 以工具名确定业务结果 | 09I 与 12A 限定 `PLOT_FACT`，09J 与 12B 限定 `FORESHADOWING`。前台都不收 `category`、`facet`、`work_id`、`session_id`、`scope`、版本号或 Hook 参数。查阅无写入后果，新增稿无正式替换、撤下、改原章、补档或设置回收状态的后果。迁移时按职责替换同效旧声明，保留现役档案、界面及交付消费者 |
| 先筛选再分页 | 沿[统一续读](#model-tool-cursor)先限定本书及类型，再按实际支持的字面查询或单条目标定位。按词只查标题或摘要、内容、标签，不查正文或聊天记录。先限定结果集再切页，明确部分返回、空结果、失败和未覆盖。两类续读不互通。不同作品、会话、目标、条件或来源已变时不得沿用旧游标。用既有分页位置适配 `cursor`，不让模型计算偏移量 |
| 读取结果不扩大证据 | 兼容现有 `facts` 容器。完整条目含 `ref`、`material_version`、`data.type`、`data.scope`、`data.content` 以及实际可用的 `data.summary` 和 `data.tags`。部分结果只代表已见内容。保留真实查询范围、已读覆盖和可用的出处入口，换版与缺证分别说明。不能从标签、更新时间或确认状态推出故事先后、身份、因果、实际揭示和人物知情。资料版本与所据原文版本分别核实，失去一处依据时保留其他独立来源和作者决定 |
| 三种引用分开 | `target_ref` 来自对应查阅可用的 `ref`，用于定位本类条目。`used_materials` 从[当前真实请求的可选短引用](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L42)中选，应用恢复其来源与版本。`base_delivery_ref` 仅选作者指定、已读且能沿用的同类未采用稿。不得混用。即使同书，跨会话也须重新核定实际原件、查阅用途与本次资格，不承继旧操作授权。不同作品间不泄露目标内容 |
| 12A 的证据要求 | 按 [12A 取材条件定稿](#propose-plot-fact)，新增事实须有可追溯依据。通常在 `used_materials` 至少选一项。只有当前真实作者原话已由应用单独定位、绑定并可随稿回查，且主创判断其足以支持本条时，才允许仅依原话交稿。若绑定能力没有接通，按未绑定处理，可回读已有有效决定。不能用试稿、推测或缺证代替。当前[空数组绑定](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L155)本身不证明有据。应用核来源及资格，主创判断证据支持到哪一步。只为留下传闻，可写明说话人和说过的话 |
| 12B 的开放性 | 尚无正文的构想也可以单独提案。涉及已有原章、取舍或留白时保留真实依据。`content` 可写清已埋、拟埋、未定及作者要求的范围。纳入正式条目要保留的限定必须留在稿内，`proposal_note` 只放稿外说明。无强制谜底、日期、重要性分数、进度或 `planned_reveal` 参数。有明确条件或期限时沿既有取舍、规划和正文取得，按[第 13–17 项](../domain/22-continuity-model.md#foreshadowing-implementation-scope)保留必要关联。改章或移章后按新顺序重看，不由工具判断是否兑现 |
| 动态供给和处置 | 只有能真实执行的分支才声明。可选短引用是实际数据，按当次供给加入字段说明。不使用示例引用。已明确绑定底稿则不再收底稿字段。缺少沿稿能力时不能擅自另交一份。无独立稿外说明能力则省去该字段。两稿可独立决定时可分别交付，作者要一起生效时只沿具备整体处置能力的入口办理。支持问答、仅交稿及多稿比较均沿[统一交付](#p1-unified-delivery-tool-contract)。已有明确授权须核对原件和合法效果，同一项不重复问。实际交付、问题建立、作者选择、正式写入及重开回读各有证据 |
| 不能从资料稿替代的工作 | 已经明确的作者决定、逐字登记、沿原稿修改、正式资产维护和正式处置沿各自入口。现有正式条目需要纠正或撤下，沿 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md#L41)核缺口。查一次不要求同时建两份档。失败反馈只依据实际可核条件，应用不能根据关键词声称已识别谎言、埋设、回收、作者授权或文学冲突 |

<a id="plot-tool-hooks"></a>

#### 18.17.7 与 Hook 和创作效果的衔接（审阅说明，不发送）

按[已确认的四个时机及首期范围](../domain/25-maintenance-hooks.md#hook-points)，前台工具只表达查阅或交稿意图。触发、依赖、并发、恢复沿 [B105](../../../tasks/slices/B105-authoring-hooks.md#hook-start)，新增执行器需有独立设计。这四项不注册新执行器，不把每次查阅变成全书扫描、交稿拦截或后台派单。

| 时机 | 本次核对的场景和结果 |
|---|---|
| 创作前 | 接续[阿禾见药的约定](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3206-L3207)时，取现行原话、指定原稿及必要规划。已有条件可用就直接写，不要求先查 09J 或再交 12B。作者只要求试另一种揭示时，不改变原决定 |
| 创作中 | [买秤和借秤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4658-L4659)先分清是没找到原文、只读了部分，还是读到仍写错。按需由 09I 查单列事实、06 和 07 核原章、09F 核谁知道。工具续读由原工具完成。按需查证不依赖后台先整理 |
| 交稿与作者反馈 | 同一句“物归原主”可以支持两种不同的委托。只拟证词时交 12A，只拟疑问时交 12B。核[手改伞柄](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565-L1572)的实际版本。后台意见不能撤回交付或覆盖手改。核实稿件已交、题未成时不重交 |
| 正式写入及恢复 | 按真实回执更新正式可查范围。同书新会话只见实际生效的资料，未采用稿仍可按合法途径读原件。改章、移章或改口后，保留独立依据，不能用旧版重建事实或把有意留白报成回收。只读、重播和重复回执不新增任务 |

[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)负责有依据的进展分析及作者裁决，[B56 CP2](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)保留自动核对伏笔回收的长期目标。上述指令不承担这两项工作。后续看真实请求、实际取材、正式回执和下一场写法，分清基础供给、应用补充、主创自主查证及作者给出答案。

<a id="time-relation-tool"></a>

### 18.18 整理一条时间关系（2026-12-28 独立前台工具，整体定稿）

**同一位主创可以在正常创作中，按需留下一条有出处、可回查、可独立纠正的时间解释，供后续创作使用。** 归第三组作品知识管理。Application 统一提供这项能力，沿用已有材料、作用域、核版、提交与回执机制。前台指供正在创作的模型使用，作者无需另填表或确认每次整理。复用范围及取舍见[入口比较](../notes/2026-12-27-story-time-materials.md#time-relation-entry)。

1. 先用当前有效的原件、明确取舍和既有资料。只有它们未充分表达一条对后续有用的时间联系，且委托允许留存时，才由主创明确提交。作者要求只讨论、只试写或不保留时，遵守原范围。普通阅读、交稿或列出取材均不产生本项效果。
2. 一次只整理一条关系。可以跨段或跨章，不以交新稿为前提。保留原话的条件与未定之处，沿[重要时间关系](../domain/22-continuity-model.md#time-relation-decision)区分模型理解、人物说法、规划和正式事实。成功只证明这条整理实际生效，原文、作者决定及正式资料不随之改变。
3. 主创无需重建时间表。应用按本书、会话、委托、来源、版本及权限核准对象。跨会话重新核准资格。回读和纠错须随整理能力一同可用，纠正、撤下和正式改稿各守原权限，不混入本次新增操作。没有整理记录也要能沿已有依据继续写作。
4. 这项操作不负责 13 的人物整理、12A 的剧情事实提案、[15 的日常时间管理与比较](#time-tool-boundary)、16 的来源追查或后台调度。应用提供可靠计算所需的已知前提和结果，主创结合全书方向决定如何落笔或建议。

<a id="time-relation-input"></a>

#### 18.18.1 最小输入原则（2026-12-28 作者确认方案 C）

**一份依据，一条关系。** 主创只选择实际支持这条联系的出处，再表达联系本身。依据可以是一处或多处，次序不表示时间方向。关系在以下两种写法中择一，不重复填写。

- **自然语言是通常写法。** 保留原话的主体、所指、语气、条件、否定和未定范围。应用可以按来源取回，不从文字中的数字自动推导精确关系。
- **确有可靠计算用途时才用结构化写法。** 指明从哪一次算、要定位哪一次及原件有据的时间联系，必要时给原文支持的量或界限。没有既存事件号也能指明该处的两个对象。已有可核时点时可直接选择。跨条推算必须有可靠的共同参照和相容前提，不能从同名或同段自行连线。

应用从真实请求和合法原件恢复作品、会话、当前委托、位置、版本和权限，维护已提交解释、依据变化和可得的计算结果。主创不用填内部编号、手配页段、预建事件表、重交全书关系、另选计算模式或先给推算答案。原件已足够时不重复整理。缺少计算前提时保留可用的原意和未知，不要求作者补表。

<a id="time-relation-scope"></a>

#### 18.18.2 结构化能力范围（2026-12-28 作者确认 3 类、13 种关系）

**三类关系共用一个整理入口。** 只在后续确有可靠推算需要、材料支持这种精度时选其中一种。文字表达继续可用。来源和两端沿[最小输入原则](#time-relation-input)。

| 类别 | 已确认的关系 | 应用负责的结果及限制 |
|---|---|---|
| [时点 1–5](../notes/2026-12-27-story-time-materials.md#time-order-relations) | 严格早于、严格晚于、同一时点、不早于、不晚于 | 按目标相对参照比较。后两项允许相等，严格先后没有一天的最小间隔。同一时刻不合并两个事件 |
| [日序 6–9](../notes/2026-12-27-story-time-materials.md#time-day-relations) | 同一日、若干日后、若干日前、含起算日在内的第几日 | 依同一日界推算。第一日就是起算日。保留原时段，不从同日推出同时，也不从跨日推出实过一整日 |
| [经过时长 10–13](../notes/2026-12-27-story-time-materials.md#time-elapsed-relations) | 确切时长、最短时长、最长时长、时长范围 | 从开始到结束。日、周按原单位表达，只在周长有依据时换算。保留确数、单侧界限及含两端的双侧界限，不把估计变成硬界限 |

应用沿合法的共同参照和相容的前提完成反向比较、传递、累计、期限和可行范围等[派生判断](../notes/2026-12-27-story-time-materials.md#time-derived-relations)，不要求主创另行登记。无共同参照、依据不足和冲突分开处理。计算不证明已经赴约、知情、康复或履行，不决定后续走向。

**裁决边界。** 第三组原 25 项指令保持定稿。本项的独立职责、最小输入、结构化能力及[指令、参数、动态选择和回执](#time-relation-instructions)已整体定稿。另见[时间关系纠正职责定稿](#time-correction-scope)，不向新增工具加入纠正动作。实现与验证沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#time-relation-instructions)和 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#story-analysis-review)。编号、实现、存储与生产切换未据此批准。

<a id="time-relation-instructions"></a>

#### 18.18.3 整理一条时间关系 · `record_time_relation`（2026-12-28 作者确认工具级指令整体定稿）

**定稿范围。** 沿[独立职责](#time-relation-tool)、[最小输入](#time-relation-input)和[3 类 13 种关系](#time-relation-scope)，作者确认本工具名称、四段指令、参数、动态选项、22 条条件反馈及 5 条局部提示整体定稿。本工具由主创按需使用，不向后台整理角色提供。尚未分配新序号或切换生产工具。纠正已有解释另见[三项纠正指令定稿](#time-correction-instructions)。

**组装规则，不发送。** 沿 [§18.13](#character-passage-instructions) 和 [§18.17](#plot-and-foreshadowing-instructions) 的编排方式，以下四段引文以换行连接成 `description`。参数说明在相应字段只发一次。条件发生时才返回相应提示。标题、设计理由、表格中列、示意编号和验收案例均不发送。不拼接人物整理或正式提案工具的共用指令。一次完整的原生声明与回执对照见[单次请求示例](../notes/2026-12-27-story-time-materials.md#time-declaration-example)。

**能力用途**

> 留下一条有出处的时间关系，方便以后续写、换线或回改时找回当时的依据。只保存你的理解，不改正文、设定或作者决定。

**使用条件**

> 本次允许留存，且作者要求整理或这层联系会影响后文时使用。已有资料足够，或只需讨论、试写、查证、核算时不用。纠正旧记录时不另记一条。

**操作方法**

> 先认准是哪一次，再选已读原段。通常用一句话，保留谁说的、条件和未定之处。确需推算且依据明确时，才改用一种结构表达。不要重复写解释、反向关系或推算结果。

**结果解释**

> 先看回执说明，确认是否留下、适用于哪里、能推到哪一步。约定不等于履行。已有就不重提，结果不明先回查。继续按作者当前的方向创作。

<a id="time-relation-parameters"></a>

#### 18.18.4 参数及逐字段说明原文

两项顶层参数固定，所有对象只接收声明的键。文字和结构不可混填。结构为 `anchor`、`target` 和一个关系字段。下面是三种结构都能使用时的完整说明，动态替换规则见下节。尖括号标明应用以真实值替换的位置。点号表示嵌套路径，表中“两端的文字分支”不产生额外键。

| 参数或分支 | 类型与使用条件 | 发给模型的参数说明 |
|---|---|---|
| `evidence_refs` | 必填。至少一个互不重复的非空原段短引用 | 选本次可用原段旁的 time_ref。同段只选一次，可以跨页、跨章，排列不表示先后。本次可选出处（数据）〈可选出处〉 |
| `relation` | 必填。非空文字或结构对象，二选一 | 一次只记一条。通常写一句话。需要推算时，填 anchor、target，再从 order、day、elapsed 中选一项。 |
| `anchor` | 结构必填。短语或只含 ref 的对象 | 从哪一次算。写明参照事件，算时长时填起点。 |
| `target` | 结构必填。短语或只含 ref 的对象 | 要定位哪一次。写明目标事件，算时长时填终点。分清提议、约定和实际发生。 |
| 两端的文字分支 | 有引用可选时，供新所指填写 | 写能在所选原文中辨明的一次事件。 |
| `ref` | 选已有时点时必填，枚举只含当次可选值 | 只选本次给出的时点引用，不填原段号。 |
| `order` | 结构三选一。以下五个值之一 | 目标相对参照。before 早于，after 晚于，same_time 同一时刻，not_before 不早于，not_after 不晚于。后两种允许相等。 |
| `day` | 结构三选一。字符串 same_day 或只含以下一项的对象 | 目标落在哪一天。同日用 same_day，其他只填下列一项。同日不表示同时。 |
| `day.after` | 正整数 | 目标比参照晚几日。次日填 1，后日填 2。 |
| `day.before` | 正整数 | 目标比参照早几日。昨日填 1，前日填 2。 |
| `day.nth` | 正整数 | 只在起算当天算第一日时用。第五日填 5，不减一。起算不明时用文字。 |
| `elapsed` | 结构三选一。只含一个单位的对象 | 从起点到终点实际经过或明确限定的时长。按原单位只填一项。估计、未满、超过等无法准确表达的说法用文字。 |
| `elapsed.days` | 正整数或界限对象 | 按整日填，不用来表示跨了几个日期。确数直接填数字。只有明确界限才填 min、max 或两者。 |
| `elapsed.weeks` | 正整数或界限对象 | 按整周填，不自行折成天数。确数直接填数字。只有明确界限才填 min、max 或两者。 |
| `min` | 正整数。界限对象至少有一侧 | 至少多少，含这个数。只知上限就省略。 |
| `max` | 正整数。两侧同给时不得小于 min | 至多多少，含这个数。只知下限就省略。 |

**解释口径，不发送。** `order` 和 `day` 均以目标相对参照表达，正数不带方向。第几日要求起算日计入，应用计算差值。时长用原文确定的整日或整周，起点到终点按非负时长理解。只有上限时不要求主创补零，不能由数学下界推断实测时长。相等上下界按确数理解。确切同一时刻用 `same_time`，同日用 `same_day`。不早于、不晚于用时点分支。原文有意含混或只给严格数值界限而结构无法准确保留时，直接用文字。不能将“未满三日”写成“最多三日”。

<a id="time-relation-choices"></a>

#### 18.18.5 动态可选项和发送条件

**只让主创做材料选择和语义判断。** 每次按[实际供给](VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)核对工具是否可执行。没有可留存的依据，或处于只读、无权整理、不能可靠限定范围的状态时，不发送本工具。保留确实可用的原件读取路径。语义上的“只聊、只试、不记”由主创遵守，不靠关键词猜测意图。读过不自动产生整理。没有整理记录也能直接写。

| 当前可用条件 | 实际发给模型的内容 |
|---|---|
| 原件中可选的完整原段 | 在已经供给的实际段上附 `time_ref`，保留原有 `ref` 和 `text`。在 `evidence_refs` 说明末尾的“本次可选出处（数据）”后附当次可选出处数组。每项为 `source`、`scope`、`range`，分别显示可辨原件、有效范围、实际读到的可选范围。多版或同名时加足以分辨的版本说明。按当次来源放在一起，原段只展示一次 |
| 有可用原段，尚无可选时点 | `anchor`、`target` 仅提供各自的短语说明和非空字符串类型。没有 `ref` 对象、时点清单或创建事件的前置步骤 |
| 已有可用时点 | 在 `relation` 的结构说明后追加“已有对应时点就用只含 ref 的对象选取。本次可选时点（数据）〈可选时点〉”。每项为 `ref`、`label`、`source`，表明哪一次、实际归属及出处。两个端点均可用短语或单键对象。只在对象的 `ref` 里枚举当次可选值。相同名称且仍不能区分的时点不合并，也不默认选中 |
| 只有文字可以安全保留 | 操作方法只发“先认准是哪一次，再选已读原段。通常用一句话，保留谁说的、条件和未定之处。” `relation` 仅为字符串，说明替换为“用一句话写清这条联系，保留原意，不填计算字段。” 不发送任何结构字段或时点选项 |
| 只有部分结构可用 | 保留文字。结构有多项时用“需要推算时，填 anchor、target，再从〈当前字段〉中选一项。” 填入当次实际开放的字段名，用顿号连接。仅有一项时用“需要推算时，填 anchor、target 和 〈当前字段〉。” 不可用的字段、选项和说明一并移除。完整目标覆盖 13 种，不凭一次裁剪缩减目标 |
| 当前单位只能原样保留 | 不支持可靠保留的单位从声明中移除。支持按周原样保存、尚不具备可靠周长时，给 `weeks` 追加“可保留周数，暂不能折算成日。” 不能默认一周七日，不让主创手填换算假设 |
| 计划或未采用稿件 | 只有当前完整原件、明确留存权限以及能按该版隔离、查回与纠正三者具备，才列入对应范围。只试一稿不新增留存。对限定范围，在出处的 `scope` 显示“仅此版规划”或“仅此稿”。不能自动改为全书。没有适用分支时沿原件阅读 |

**引用的边界。** 新的 `time_ref` 对应一版原件中本次已见、可核的具体原段。原段对应的旧段号、阅读观察号、取材短号和时点引用各有不同用途。仅用原段旁的短引用选择，不重复发送数百个段号组成的枚举表。应用在真实请求内恢复一对一映射，撤销或未选入的旧引用不能重新指到别处。换会话可从同书的有效原件重取资格，不能继承旧授权。旧问句、作者答复和实际生效的决定分开。摘要、检索片段、交付回执、未返回的同批调用、截断段和仅可回看的历史内容不授予原段资格。已有时点不能替代支持这条联系的原段。原件内容和选项值作为数据提供，不拼成新的行为指令。

**动态选择的限度。** 用本次授权、作用域、原件可见性和领域实际能力决定供给。不能因为某一段有数字就替模型选择结构，或因缺少预存时点而拒绝清晰的首次指认。当前原件存在多个可能解释时由主创辨认。应用核实身份与合法范围，不能宣称已从措辞识别出所有证词、谎言、计划或冲突。

<a id="time-relation-feedback"></a>

#### 18.18.6 结果反馈原文

沿[现有七字段工具结果](../../../apps/novel_common/lib/novel_common/request_ir/content.ex#L133-L166)。`data.content.summary` 先说明实际效果。只在有相应事实时附加推算、限制与可办动作。模型不必阅读一套新状态码。本表是按结果选取的原文库，尖括号替换为可核的实际内容，表格序号、左侧条件和未命中提示均不发。

| 项 | 本次实际结果 | 发给模型的原文 |
|---|---|---|
| 1 | 本次提交生效 | 已整理，适用于〈范围〉。未改动正文、正式资料或作者决定。 |
| 2 | 已有同一条有效整理 | 已有这条整理，适用于〈范围〉。本次没有新增，不必重提。 |
| 3 | 已核实同一提交成功后重放 | 原提交已生效。本次没有重复保存。 |
| 4 | 只保留文字 | 已保留原意，供回查。没有据此计算日期或时长。 |
| 5 | 可得确定或有界的结果 | 按这条解释和已核前提，〈可得结果〉。 |
| 6 | 只能局部推算 | 目前只能确定〈已知部分〉。还缺〈具体前提〉，不能推出〈未定部分〉。 |
| 7 | 无共同参照 | 两处尚未对齐。可以分别使用，不能合在一起推算。 |
| 8 | 周长没有依据，已保留周数 | 已按周保留。每周有几日未定，不折算为日。 |
| 9 | 可比前提相互冲突，确已保留解释 | 〈有关前提〉相互冲突，相关推算暂不可用。请核对原件，不自行挑一个结论。 |
| 10 | 本次不提供工具 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 11 | 本次只读 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |
| 12 | 通用参数错误 | 未执行。请按本次工具声明修正参数，数组下标从零开始。 |
| 13 | 原段不可用 | 本次未保存。请在当前可用的完整原段旁重选 time_ref。不能用章号、段号、取材号或交稿回执代替。 |
| 14 | 依据已换版 | 本次未保存。〈出处〉已有新版，请重读受影响的部分，再判断原来的联系是否成立。 |
| 15 | 时点引用不可用 | 本次未保存。请重新核对所指的是哪一次。不要把旧时点编号改写成事件名称来绕过核对。 |
| 16 | 不能共同使用 | 本次未保存。这些依据的适用范围不相容，不要把试稿、规划或不同版本拼成已发生的事实。 |
| 17 | 两端或方向需要复核 | 本次未保存。请核对参照和目标，确认指的是哪一次、从哪一次算。 |
| 18 | 上下界倒置 | 本次未保存。最短时长大于最长时长，请核对原文，不要自行交换数值。 |
| 19 | 涉及已纠正或已否定的解释 | 本次未保存。请沿已有纠正处理，不要换个说法重新登记。 |
| 20 | 已知未提交 | 本次未保存。〈实际原因〉。 |
| 21 | 无法确认提交结果 | 尚不能确认是否保存。先回查原提交及回执，查清前不要重提或宣称成功。 |
| 22 | 历史观察已失效 | 该次读取的材料资格已失效或无法确认，不再供应旧业务内容。如需当前事实，请重新读取；如需历史原文，请按会话历史坐标回查。 |

**参数出错时的局部提示。** 12 沿现行 `errors` 返回出错位置和实际约束。只有问题已明确且相关字段确实开放时才附下列对应的一句。不回显不合格原文或跨范围内容，不自动改动主创选择。仅支持文字时只给本次文字说明。

| 可以明确定位的问题 | 发给模型的补充原文 |
|---|---|
| 依据格式或空数组 | 请选至少一处当前可用的原段，同一处只选一次。 |
| 文字与结构混填或关系分支冲突 | 一句话和一个结构选其一。用结构时只选一种关系。 |
| 时点引用格式错 | 选已有时点时只填含 ref 的对象，首次指认用能辨明事件的短语。 |
| 日序字段互斥或数值错 | 同日用 same_day。其他只选一种日序写法，数字填正整数。 |
| 时长单位、确数或界限格式错 | 选一个可用单位。确数只填一次，界限只填原文明确的那一侧或两侧。 |

**组装与生效条件，不发送。**

- **1–3 取一。** 只在真实提交成功、已核同一有效记录或已核原请求结果后使用。回执附所指的关系、作用范围和可回查的原件位置。原记录已失效时不能将历史成功说成现在仍有效。只读完原文、通过参数校验、算出日期或存在一条尚未提交的调用，都不能报“已整理”。
- **4–9 依实际情况附加。** 文字用 4。结构可核时给 5，仅部分有据时用 6，不能连接、不能换算或前提冲突时按需用 7–9，不重复同一原因。9 只适用于已按来源分别保留解释、有关推算暂停的情况。若实际未提交，只报未保存。无关的独立依据不跟着失效。缺少当前阅读日时，可以确定拟见面日相对于落笔日的关系，不能说距今天还有多少日。
- **10–20 在确定本次未执行或未提交时选用。** 10–12 复用[现行拒绝说明](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L399-L444)。13–19 为建议的具体业务反馈。20 仅在有其他已核实的失败原因且确认没写入时使用。可提供合法重读入口时，带回所缺原件及可直接使用的定位信息。继续阅读只沿原工具的 `cursor` 规则，不给本工具增加续读参数。14 只对当前有权看到的旧出处说明换版。17 不依赖应用识别任意文学歧义，仅在已选两端确有可验证的问题时使用。
- **21 和 22 分开。** 21 是提交结果未知且确有结果反馈通道时的说明。断线无回执时不伪造一条失败回执，恢复时先查真实提交。22 沿[原有历史资格处理](../../../apps/novel_common/lib/novel_common/request_ir/observation.ex#L140-L155)，只说明旧观察当前不能使用，不改写历史提交结论。没有合法回查或纠正操作时不得编造工具名、要求作者代填编号或擅自重投。
- **结果可见性。** 沿原工具交换，根据真实状态返回 `ok`、`data`、`error_code`、`message`、`retryable`、`observation_ref`、`budget_after`。成功以 `data.content.summary` 为准，外层 `ok` 单独不能证明业务已生效。已知拒绝沿现有 `unavailable` 及具体 `data.content.error_code`、必要的 `errors`。不把一端已读说成保存半条。沿[当前整理回执](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L61-L80)，结果本身不新增原文取材资格，`source_refs` 为空。保存的原件关联与当前可选原段引用分开。成功不自动创建提案、作者问答或待办。
- **继续创作。** 回执只说明这次效果。跨会话使用时，沿当前可用的正式原件、有效解释和作者最新决定重新核准。作者明确要求整理但未能办成时如实交代，仍可继续完成其余委托。作者没有要求汇报资料维护时，无需逐条复述。主创发现关系改变了人物选择或全书方向时，结合实际处境提出建议，不自动改稿。

#### 18.18.7 应用负责的工作与现状（实施说明，不发送）

| 环节 | 已核到的基础与待办 |
|---|---|
| 声明与执行 | 基线 `d7ec9d7d`。[现行注册](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L201)仍有 [15 局部只读分析](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L12-L79)和独立的人物整理。未见 `record_time_relation`。Application 负责从[本次选定的请求](../../../apps/novel_application/lib/novel_application/session_history.ex#L143-L214)生成选项并在执行时重核。统一沿现有 RequestIR 和各协议投影，不能在传输层推断创作目的 |
| 原段与时点 | [当前正式阅读](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L56-L105)有 `segments`、覆盖及版本。[材料引用](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L42-L90)不是本项所需的原段和时点引用。拟增加的 `time_ref` 及可选时点须在真实供给中产生，保留原 t 段和其他入口的既有语义。既有 [07](#reading-tool-instructions) 读章与 09E、09F 的相关依据按需带回原件、有效解释、前提和缺口，不让模型先记起旧事或再录一次才供给 |
| 低误用 | [当前参数核对](../../../apps/novel_common/lib/novel_common/contracts/tool_argument_schema.ex#L36-L125)已有类型、枚举、范围、互斥和缺项诊断。[现有多分支诊断](../../../apps/novel_common/lib/novel_common/contracts/tool_argument_schema.ex#L114-L129)会比较枚举和问题数量。要核实残缺对象会不会被误导为改填字符串。保留原错误路径，建议只指向实际提交的分支。合法形状不足以核实当次资格、来源相容和上下界大小。各项在其权威边界处理，不按同名推断同一事件，不增加对每句话的关键词检查 |
| 使用与验证 | [B54 §8.11](../../../tasks/slices/B54-continuity-time-and-state.md#time-relation-instructions)承接真实读回、纠正、换版、拒绝恢复和下次写作。临时试稿、原件更新与作者改向分别处理。保留 [15](#time-tool-boundary)迁移条件与 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery) 自动时间线义务。[07 全书综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#whole-book-review-hook)仍是有条件的候选，不因整理或读回自动派发。未恢复独立 Hook 03，时间整理也不触发或取消人物补查。 |

<a id="time-correction-scope"></a>

### 18.19 第三组 · 纠正已有时间关系（2026-12-28 三项工具级指令整体定稿）

**作者确认按操作结果和授权来源设三个独立前台入口。** 由同一位主创按需使用，Application 按[四项原则](#authoring-tool-design)统一提供。作者无需管理引用和版本。目标是让后续续写、换线、回改时能够沿正确前提继续，同时保住原文、未变的约定与作者当前方向。详见[时间关系纠正的场景与边界](../notes/2026-12-27-story-time-materials.md#time-relation-correction)。

| 需要处理的对象 | 唯一结果 | 不能顺带做的事 |
|---|---|---|
| 同一事项的 AI 解释有错，已能给出有据的新解释 | 更正一条 AI 时间解释。新解释生效与旧解释退出同一次提交 | 不先撤再补，不覆盖作者局部裁决，不把另一件事换进来 |
| 只能证实 AI 原来连错，不能确定可靠替代 | 撤下一条 AI 错误关联，保留两端和独立依据 | 不指定替代、不确认反面、不删除原件 |
| 作者在本次委托中明确否定、改正或恢复指定的一条 | 落实作者对该处的局部决定，保留真实原话、原件和范围 | 不靠 AI 自纠绕过作者来源，不改正式作品，不重复登记同一事项为全书取舍 |

只改回答或指定稿件时沿原业务处理。正常改期、原件换版和计算结果变化先核真正改变的前提，不凭这些变化制造纠正。应用承担范围核对、重定位、失效、重算、重放和恢复。纠正针对已提交的具体解释，不能借[新增入口](#time-relation-instructions)另记一条相反结论。当前没有错误记录就没有可纠正的目标。

**定稿范围。** 作者确认 [`revise_ai_time_relation`](#revise-ai-time-relation)、[`retract_ai_time_relation`](#retract-ai-time-relation)、[`apply_author_time_correction`](#apply-author-time-correction) 共三项，含名称、四段说明、共用原文、最小输入、复用的 13 种关系表达、[动态选项及授权绑定](#time-correction-choices)、[28 条条件反馈及 5 条参数纠正提示](#time-correction-feedback)。应用负责核实来源与版本、停用失据结果、按有效依据重算和后续供给。当时第三组 29 项工具级指令已全部定稿，随后补充的三项修订见[§23](#formal-entry-revision-scope)。未分配新编号，尚未切换生产工具或新增独立查询入口。任务见 [B54 §8.13](../../../tasks/slices/B54-continuity-time-and-state.md#time-correction-instructions)及 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#story-analysis-review)。

<a id="time-correction-instructions"></a>

#### 18.19.1 工具级指令如何发送（2026-12-28 定稿）

**以下三个工具仅供主创使用。** 先区分[当前稿件、原始材料、时间解释与推算结果](../notes/2026-12-27-story-time-materials.md#time-relation-correction)。这次要写进哪一处，由主创在委托内判断。应用核准操作资格。不能因作者说了“时间不对”就自动改长期资料。仍然允许直接写好下一场，纠正资料不能成为交稿前置。

**组装方式，不发送。** 下面每项的四段引文依次组成 `description`，按实际情况附[动态说明](#time-correction-choices)，最后附一次下方共用原文。逐字段右列为参数说明。尖括号处由应用填入实际数据。命中具体结果才返回相应[提示原文](#time-correction-feedback)。标题、设计分析、案例和其他工具的指令不发送。三项完整原生声明及简化分支见[单次请求示例](../notes/2026-12-27-story-time-materials.md#time-correction-examples)。

**三项共用原文**

> 只用本书本次可选的已读记录。结果不明先回查，不重复提交。按作者当前方向继续。

**实际选择。** `target_ref` 只接收本次已读、仍可办理的关系记录。即使只剩一条也明确选它。应用从所选引用取得当前书、会话、委托、记录版本、原来两端和来源，主创不传内部编号或版本。所有对象只接收实际列出的键，不传空数组、空白内容、游标、权限开关或要不要重算。下列引用仅作审阅示意。

<a id="revise-ai-time-relation"></a>

#### 18.19.2 更正一条 AI 时间解释 · `revise_ai_time_relation`

**能力用途**

> 用有依据的新解释一次改正同一件事的 AI 时间记录，供后续续写、换线或回改使用。

**使用条件**

> 已核对原文，既能指出原解释错在哪里，也能说清现在可以确定什么时使用。只错在回答或稿件里就改对应内容。不能改作者已裁定的部分。

**操作方法**

> 选准原记录，直接给出更正后的完整关系。保留仍成立的内容和限制。原文只说大概，就保留估计。不要先撤再补。

**结果解释**

> 按回执使用更正后的解释。没有生效时不改用撤下或新增。正文和其他约定不随之改变。

**参数**

| 参数 | 类型和发送条件 | 发给模型的参数说明原文 |
|---|---|---|
| `target_ref` | 必填，当前可更正的一条记录 | 选要更正的那条 AI 时间解释。用记录的 ref，不填原段或时点引用。本次可选记录（数据）〈可更正项〉 |
| `relation` | 必填，非空文字或一个结构化对象 | 给出同一事项更正后的完整关系。通常写一句话。需要推算时，填 anchor、target，再从 order、day、elapsed 中选一项。 |
| `evidence_refs` | 按条件提供。非空、去重的原段短引用数组 | 沿用已核实的原依据时省略。要改出处时，选更正后所需的全部 time_ref，包括仍保留的原段。本次可选出处（数据）〈可选出处〉 |

**关系的表达。** 沿[§18.18.4](#time-relation-parameters)和[§18.18.5](#time-relation-choices)原样复用两端、时点引用、时点先后、日序、经过时长、单位及界限的说明与约束。替换后的完整关系只说一次，不要求再写理由或复述旧记录。若更正的是同一项中过度确定的说法，可以直接退回有根据的文字。换成新解释后，只有原来确实依赖旧内容的结果才需重核。

**调用示例，不发送。** R3 曾把便条的“后日”记成从读条日算。原据已核，P1 为同一张便条的落笔日。

```json
{"target_ref":"R3","relation":{"anchor":{"ref":"P1"},"target":"便条中提议的见面日","day":{"after":2}}}
```

原来把孙婆这次托付记成七至十五个整日的硬界限。现在保留仍成立的估计。若须换原据，S12、S13 在本例中是更正后全部所需原段。

```json
{"target_ref":"R6","relation":"这次托孙婆照料时，韩岳勋只是估计早则七八日、迟则半个月回来，没约死接回的日期。","evidence_refs":["S12","S13"]}
```

<a id="retract-ai-time-relation"></a>

#### 18.19.3 撤下一条 AI 错误关联 · `retract_ai_time_relation`

**能力用途**

> 停止使用一条已经查明有误的 AI 时间关联，保留原文、两端事件和其他独立依据。

**使用条件**

> 原文足以排除这层联系，又没有可保留的同一关系时使用。只是没查到、仍有疑问或人物后来改期，都不足以撤下。作者裁定的内容不能自行撤下。

**操作方法**

> 选准误连的那一条，简要说明哪处原文能排除它。不填替代答案。同一事项有据可改时，直接更正。

**结果解释**

> 回执确认撤下后，只排除这条关联，不证明反面成立。后续不再依靠它推算，其他独立依据仍可查用。

**参数**

| 参数 | 类型和发送条件 | 发给模型的参数说明原文 |
|---|---|---|
| `target_ref` | 必填，当前可撤下的一条有效 AI 记录 | 选要撤下的那条 AI 错误关联。用记录的 ref，不填原段或时点引用。本次可选记录（数据）〈可撤下项〉 |
| `reason` | 必填，非空短句 | 用一句话说明原文哪里表明这层联系不成立。不要猜另一种答案。 |
| `extra_evidence_refs` | 按条件提供。非空、去重的额外原段短引用数组 | 需要补证时，只选额外支持撤下的原段 time_ref。不重填已有依据。本次可选出处（数据）〈可选出处〉 |

不接收新关系、替代时点或恢复操作。原有依据已经足够时只选记录、写一句理由。更正中的 `evidence_refs` 是换证后的完整集合，本工具的 `extra_evidence_refs` 只补充支持撤下的证据，不能借撤下替换原来的出处。应用核实来源与版本，主创负责辨认误连。仅有一次未命中、原件当前不可读或相互矛盾的推算不证明该项错误。

**调用示例，不发送。** R8 把第一次托付的期限连到了第二次，已核材料能排除这层联系。这与 R6 对同一次托付的估计记得过于精确，是两种不同的问题。

```json
{"target_ref":"R8","reason":"第五日是和第八户的约定。托孙婆这次只说了预计时间，不能共用那个期限。"}
```

<a id="apply-author-time-correction"></a>

#### 18.19.4 落实作者对一条时间解释的纠正 · `apply_author_time_correction`

**能力用途**

> 按作者本次明确的原话处理一条已有时间解释，保留原文和作者纠正的区别。

**使用条件**

> 作者已经说清要怎样处理这一处时使用。疑问、人物台词、旧问句、只改这稿或试另一种写法都不能当作授权。改变后续安排或改正文，沿相应入口办理。

**操作方法**

> 选准作者所指的记录，保留原话里的否定、条件和范围。只办作者说定的那一项。所指或效果不清时先核对，不替作者补答案。

**结果解释**

> 按回执说明哪一处现在如何理解、哪些仍未确定。未改正文，不重复登记成全书取舍。

**参数**

| 参数 | 类型和发送条件 | 发给模型的参数说明原文 |
|---|---|---|
| `target_ref` | 必填。选当前有效项或本次允许恢复、追认否定的具体撤下项 | 选作者这次明确纠正的那条记录。用记录的 ref，不填原段或时点引用。本次可选记录（数据）〈可裁决项〉 |
| `operation` | 有多个合法效果需要选择时必填。只列该目标可用的值和对应句 | retract 只落实作者的否定，不指定替代。replace 按作者明确给出的新解释改正这一处。restore 只在作者明确要求恢复这条原解释时使用。 |
| `author_content_source_ref` | 多条合格发言中择一时必填。已明示唯一绑定则不提供 | 选作者在本次委托中亲自作出这项纠正的发言。本次可选发言（数据）〈发言选项〉 |
| `statement` | 尚未绑定这项具体原话时必填，沿作者原话选择对象 | 选出能独立说明这次纠正的连续作者原话。 |
| `statement.quote` | 提供 `statement` 时必填，非空原文 | 原样摘取，保留所指、否定、条件和范围。不要用问句或自己的概括代替。 |
| `statement.occurrence` | 同一引文重复时必填，正整数 | 同一句在该发言中重复时，填第几次出现。从 1 开始，重叠也计入。 |
| `relation` | 仅在 `replace` 确有推算需要且可分开保留作者原话与计算解释时可选，只接受结构化对象 | 只在 replace 时使用。作者原话已足够就省略。确需推算且原话说清两端和关系时才填结构，不重述原话。填 anchor、target，再从 order、day、elapsed 中选一项。 |

**作者说过什么与模型如何理解分开。** 作者纠正原话由应用从本次合格来源复制，普通文字改正不要求模型重述。保留作者究竟改了哪一部分。若只否定、只承认原关系或原话没有足够精度，不要求凑出结构。可选的 `relation` 是基于作者原话的计算解释，复用[原有结构](#time-relation-parameters)及本次可核时点，不替代原话，也不能擅加原话没有的数量或期限。无法保留条件时只按原话办理，旧的失据推算停止使用。若已经提交了不合法的结构，不能静默丢字段后报成功。已发现解释与原话有出入时保护作者原话，先停用有争议的推算，不替作者改决定。

**三个独立调用示例，不发送。** 第一例已明示绑定作者发言，仍要选准这次纠正。撤下没有替代答案。

```json
{"target_ref":"R8","operation":"retract","statement":{"quote":"撤掉把第五日套到孙婆这次托付上的记录。"}}
```

第二例有多条发言可选，原话已足以表达改正。

```json
{"target_ref":"R3","operation":"replace","author_content_source_ref":"A2","statement":{"quote":"这张便条的“后日”从写条那天算，不从读到那天算。"}}
```

第三例已明确绑定“恢复按落笔日算的那条原解释。”和恢复操作，R9 的必要依据仍成立，无有效替代。仅在尚待办理时才有此次调用。

```json
{"target_ref":"R9"}
```

撤回先前的否定不自动等于要求恢复。已有有效替代时只能针对当前记录处理新的明确纠正。作者只决定以后改变行程、改正式原件或在本稿试写时，分别走取舍、修订或当前稿件，不能拿局部纠正代办。作者直接操作已经生效时只回读，不能重复提交。

<a id="time-correction-choices"></a>

#### 18.19.5 按当次实际状态提供的选项与说明

**先让主创看懂要改哪一次。** 优先沿[已定阅读和取用路径](../notes/2026-12-27-story-time-materials.md#time-relation-reuse)，随有关原章、当前时间依据或 09E、09F 的实际关联结果提供可查的整理。模型须见到所指的记录、来源和现行状态。只见过目录或计算结论不足以写入。继续读用原读口的游标。来源已经可核就不固定重读。没有可用目标时不发相应工具，不要求作者查找编号。直接改稿、自然接续、按需查证仍可进行。

**四种引用互不替代。** 可选记录数据随各工具的 `target_ref` 说明给出。每一项显示 `ref`、`label`、`source`、`scope`、`state`，用可辨的内容说明哪次事件、哪一版来源、适用范围、是否有效及谁作出的判断。只枚举本次该工具可处理的记录。R3 代表所见那一版解释，S4 代表已读原段的 `time_ref`，P1 代表已有时点，A2 代表本次作者发言。四个编号只作示意，不能按前缀或章号推断身份。应用保留真实内部映射，不能映射到其他作品、会话或版本。

| 目标或来源情况 | 只提供哪些真实选择 |
|---|---|
| 有效 AI 解释，当前允许维护，必要原件及语境可核 | 按可办状态提供更正和撤下。应用不替主创判断正确答案是否存在。作者已对这一点裁定时，从两项 AI 自纠的目标中移除 |
| 已有作者局部裁决，或本次已唯一绑定作者对该项的明确纠正 | 只能通过作者入口作用于该处。没有本次合格作者来源时不发作者工具。技术上有一条新发言不证明其中存在授权 |
| 最后一次撤下仅由 AI 作出，确有新证据，未受作者裁定且无有效替代 | 对该条提供有据更正，要求完整解释与新证据。不给 AI 直接恢复或再次撤下。仅在相关分支附“这条先前由 AI 撤下。只有新依据能证明误撤时，才重新给出完整解释。” |
| 已撤下的目标，作者要求正式排除 AI 已撤下的误认 | 已有 AI 撤下与作者明确否定的效力不同。允许明确的 `retract` 保留作者否定。已经是同一项作者否定时不重提 |
| 明确改正或恢复 | 针对当前有效项可按授权撤下或改正。无有效替代的已撤下项，只有作者明确给出新解释时才按所指改正，明确要求恢复且前提仍有效时才允许恢复。已有替代时不给旧版本开放恢复或另改 |
| 仅有历史版本、摘要或同批尚未返回的调用，或者本次只读、只讨论、只试稿 | 无本次可核资格的记录不进入选项。遵守委托范围，不靠关键词强制调用。资料换版由应用先停用失据部分，不把原件换版伪装成 AI 撤下 |
| 原授权已经由真实业务完成 | 回读实际效果和当前有效性，不再发起第二次写入。仅变更一稿不能默认为本书长期决定 |

**以下为动态增删规则。** 只有当前能安全使用的选项才展示。绑定信息附在对应工具的结果解释之后、共用句之前，依次为目标状态、依据、操作、作者来源。参数说明的替换句置于相应字段。若同次可选目标所需字段或授权不同，按目标分支约束，不能把各自的操作与来源合并成任意组合。分支中不能把一项的绑定信息宣称为另一项也能沿用。

| 条件 | 发给模型的追加或替换原文 |
|---|---|
| 更正只可沿用原有完整依据 | 移除 `evidence_refs`，附“本次沿用已核实的原依据。” |
| 更正既可沿用，也可更换依据 | 按 §18.19.2 原说明提供可选 `evidence_refs`。省略只在完整原依据仍已核实时成立。不能根据部分匹配自行删掉其他来源 |
| 更正必须给新依据 | `evidence_refs` 必填，说明替换为“请选更正后所需的全部 time_ref，包含支持本次更正的新依据。本次可选出处（数据）〈可选出处〉”。本次须含能支持改正的新原段 |
| 撤下不需额外原段 | 移除 `extra_evidence_refs`，附“本次依据已核实，无需补选原段。” |
| 撤下可补证或必须补证 | 可选时沿 §18.19.3。已知必须补证时设为必填，说明替换为“请选能排除这层联系的补充原段 time_ref。本次可选出处（数据）〈可选出处〉”。没有可用证据则不提供不能办的写操作 |
| 文字、时点和结构 | 只有文字时，AI 更正的 `relation` 只发“用一句话写出更正后仍成立的完整关系，保留条件和未定之处。” 有计算能力时只列可用类，已有时点才提供 `ref` 及“已有对应时点就用只含 ref 的对象选取。本次可选时点（数据）〈可选时点〉”。其他结构与周长未定的说明沿 [§18.18.5](#time-relation-choices) |
| 作者操作唯一且已明示绑定 | 移除 `operation`，按绑定效果只附“本次只按作者原话撤下所选解释。”“本次只按作者原话改正所选解释。”“本次只恢复作者明确指定的解释。”中的对应一句。不能因为作者输入只有一条就自动决定操作 |
| 本次可选多个操作 | `operation` 必选，只附各可选值对应的说明。只能由实际目标状态、合法来源和授权范围限定。缺参数不默认撤下 |
| 发言来源唯一已绑定，具体原话仍需选择 | 移除 `author_content_source_ref`，附“已绑定本次作者发言（数据）〈绑定发言〉”。仍提供必填的 `statement` |
| 具体纠正片段已唯一明示绑定 | 移除发言选择和 `statement`，附“已绑定本次作者纠正原话（数据）〈已绑定原话〉”。只有真实选定的原话和效果都确定时，才可能仅传记录引用 |
| 一次有多条可用作者发言 | 在来源字段附可用发言的短引用、辨识信息，分别选真实发言和该条中的连续原话。当前委托的真实作者输入、适用答复、已绑定片段皆以实际来源为准。问题题面、旧对话与模型复述不能代替 |
| 作者改正涉及推算 | 只在 `replace` 分支按需提供结构 `relation`。操作已绑定时删掉开头“只在 replace 时使用。” 不具备该能力时不发结构，附“本次改正只按作者原话办理，不另填关系。” 撤下、恢复时不传新关系 |

**程序能核准与不能核准的部分。** 已给的来源、片段、版本、操作、权限和实际业务结果由应用核对。原话摘录只服务于定位作者的真实表达，不能要求作者照表输入。单有一条发言、一条结果、匹配的字符串或一次工具成功，均不能证明模型已经正确理解作者意图。存在实质歧义时先查当前上下文。只有改变写法又确需作者取舍时才问。

<a id="time-correction-feedback"></a>

#### 18.19.6 按结果返回的提示原文

**只发命中的提示。** 先报本次实际结果，再说明哪些前提或推算仍可用。下面的编号、判断条件和未命中提示不发送。〈〉内只填能够核实的内容。已改、未改、无变化、已有结果、提交未知不能混报。当前不可见的记录不透露内容。

| 项 | 真实情况 | 送给模型的反馈原文 |
|---|---|---|
| 1 | 更正成功 | 已更正〈事项〉。现在按〈新解释〉理解，旧解释已退出。正文未改。 |
| 2 | 误撤后有据更正成功 | 已按新依据重新确认〈事项〉的解释为〈新解释〉。保留此前撤下的记录，正文未改。 |
| 3 | 只够保留文字 | 现只保留〈原意和限定〉，原来的精确推算不再使用。 |
| 4 | 更正缺少必要依据 | 未更正。请先核对〈所缺依据〉，不要先撤下再补记。 |
| 5 | 更正混入另一件事 | 未更正。请核对原记录指的是哪一次，不要借更正换成另一件事。 |
| 6 | AI 撤下成功 | 已撤下〈错误关联〉。保留原文及独立依据，没有指定替代关系。 |
| 7 | AI 撤下缺证 | 未撤下。请补查能排除这层联系的原文，不能只凭这次没找到就撤下。 |
| 8 | AI 不能改作者决定 | 未改动。这一处已有作者裁决，不能用 AI 自纠覆盖。 |
| 9 | 作者只否定 | 已按作者原话排除〈关联〉。只排除这一处，没有确认另一种关系。 |
| 10 | 作者改正 | 已按作者原话将〈事项〉改正为〈作者明确的内容〉，仅适用于〈范围〉。正文未改。 |
| 11 | 作者明确恢复 | 已按作者原话恢复〈原解释〉，仅适用于〈范围〉。未恢复其他记录。 |
| 12 | 缺少作者来源 | 未执行。需要本次作者针对这一处的明确纠正，不能借用历史发言或自己的判断。 |
| 13 | 引文无法唯一定位 | 未执行。请从所选发言中原样选取完整纠正。引文重复时指明出现次序。 |
| 14 | 效果或范围不符 | 未执行。请核对作者究竟否定、改正或要求恢复哪一处，不扩大范围。 |
| 15 | 已有有效替代 | 未恢复。此处已有有效替代，请先回读当前记录，不从旧项另起一条。 |
| 16 | 恢复前提不成立 | 未恢复。原解释的必要依据已改变或无法核实，请先查当前原件。 |
| 17 | 保留作者原话但尚不可算 | 已保留作者原话。当前不能据此推算，原有失据结果不再使用。 |
| 18 | 目标未读或不合格 | 未改动。请从本次可选记录中重新定位，原段或时点不能代替记录。 |
| 19 | 所见版本已变 | 未改动。记录或所据原件已有变化，请重读受影响的部分，再判断是否还需要纠正。 |
| 20 | 无变化 | 当前记录已经表达这层意思，本次没有变化，不必重提。 |
| 21 | 原提交已核实 | 原提交已生效，本次没有重复办理。当前效力为〈现状〉。 |
| 22 | 结果未明 | 尚不能确认是否生效。先回查原提交及回执，查清前不要重提或宣称成功。 |
| 23 | 其他已知失败 | 本次纠正未生效。〈实际原因及可行下一步〉。 |
| 24 | 需重算 | 旧推算已停用。〈待核部分〉尚未算出。 |
| 25 | 关联推算已更新 | 按当前有效依据，〈可得结果〉。 |
| 26 | 失去共同参照 | 这两条线已没有共同参照，暂时不能合在一起推算。 |
| 27 | 仍有独立证据 | 〈仍成立的内容〉另有依据，继续有效。 |
| 28 | 只剩其他未定内容 | 〈未定部分〉仍未确定，不能据此断定已经发生。 |

**使用方式。**

- 主创更正用 1 或 2，按需附 3。失败用 4、5、8 或共用反馈。撤下用 6，失败用 7、8 或共用反馈。第 5 项仅用于实际可核定的对象不同，不假定应用能读懂一切语义。
- 作者纠正按实际效果用 9–11 中的一项，失败用 12–16 或共用反馈。第 17 项只在作者原话确已保留、没有可靠数值结论时附上。作者明确排除 AI 已撤下的解释时，9 说明作者的否定生效，不得报告删除了第二条记录。
- 18–23 用于三项的目标、版本和执行结果。20 须核对象、内容、范围和裁决来源均无变化。作者首次明确否定一条已被 AI 撤下的解释，仍须保留其决定。相同请求只回查原真实结果及当前效力，后来被替代的旧结果不可复活。实际断线未收到回执时不伪造反馈。21 只用于已核原提交。22 仅在有真实反馈通道且确实未知时使用。
- 24–28 是作用范围说明。旧结果已经停用但新值尚不可得时用 24，推算已核准才用 25。不能说“已全部更新”代替实际覆盖范围。去掉唯一连接与仍有独立依据分别用 26、27。28 明确未定事项。不得把撤下理解为反向结论、把纠正资料当作改正文或完成全书复核。
- [新增工具条件提示](#time-relation-feedback)中仍准确适用的提示沿用原句。无工具、只读、参数错误、旧观察失效分别沿用 10–12、22。证据、版本、时点、范围和上下界问题按真实原因用 13–18 中适用项。复用时只发送一条最贴近的失败说明。不能把“未执行”用于已经提交、只差重算的情况，也不能对作者工具输出建议改用 AI 自纠的提示。

| 可核实的参数错误 | 随当前错误路径补充的原文 |
|---|---|
| 更正遗漏完整关系 | 请给出更正后的整条关系，不只填改动的数字，也不要先撤下。 |
| 更正需要换证 | 请列出改后所需的全部原段，包括仍保留的依据。 |
| 撤下混入替代解释 | 撤下只排除原关联。请说明排除依据，不填新关系。 |
| 作者操作与参数不符 | 按本次允许的效果和作者原话办理。撤下或恢复不能附新解释。 |
| 误用引用 | 记录用 target_ref，原段用 time_ref，已有时点用 ref。不能互换。 |

条件不具备时不给修正后必然失败的操作指引。结构化关系与证据的字段诊断沿[原有提示](#time-relation-feedback)只报出错部分，不能引导删除有效引用、手抄内部编号或改成新增。相关原件可合法重读时给出真实可用的路径，不能猜造读口。工具调用失败时仍可完成无关的正文工作，明确受托的纠正若未完成应如实说明。

#### 18.19.7 应用负责的事实与验收边界（不发送）

| 已核基础 | 需要落实的差额 |
|---|---|
| [人物纠正](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L60-L112)核已读目标、原文和作者来源，[原归属权限](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L238-L246)限制不同操作 | 复用权限分离原则。不能拿人物工具、原段号或时间点来改一条时间解释。需要提供可辨的现行目标、撤下依据及防误用反馈。时点权限不改变人物归属权限 |
| [真实作者来源](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L77)、[原话选择](../../../apps/novel_application/lib/novel_application/author_input.ex#L114-L138)与[重复位置](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L42-L63)已有基础 | 短引用映射当前资格，不能继承旧授权或拿单次问答冒充长期决定。先核具体发言再核摘录，出现多次才要求定位。不要求主创算字节位置。同一处作者纠正不能被 AI、后台或旧结果覆盖 |
| [按本次声明核准参数](../../../apps/novel_common/lib/novel_common/contracts/tool_argument_schema.ex#L36-L126)、[原生错误](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L399-L444)、[统一回执](../../../apps/novel_common/lib/novel_common/request_ir/content.ex#L133-L166) | Application 将本次实际供给与执行前目标版本、依据和授权重新核准。同一批未返回的观察不构成下一项依据。同一记录的相斥请求不能按排列顺序覆盖。更正与旧解释退出同一次生效，失败不退回新增或撤下。因独立换版已失效的旧项不恢复 |
| [原时间比较](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L91-L135)、[原件失效与局部纠正](../notes/2026-12-27-story-time-materials.md#time-relation-correction) | 以 `d7ec9d7d` 复核，生产暂无四项时间整理与纠正工具。沿七字段回执在 `data.content.summary` 报真实效果，必要时附作用范围、合法原件和当前状态。外层 `ok` 不代替提交结果。纠正回执不新增原文取材资格。后继请求重新核准，读回、重算、重开及实际稿件同批验 |
| [全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation) | 比较回改之前和之后的人物处境、期限、仍然可选的路。若值得作者权衡，主创可指出实际影响。不因纠正一条就强行转向、改纲、使人物出场或派后台巡查。按 [B54 §8.13](../../../tasks/slices/B54-continuity-time-and-state.md#time-correction-instructions)证明作者无需重述，既有好段落和未改的决定仍然保留 |

<a id="time-tool-boundary"></a>

## 19. 第四组 · 15 号时间能力与模型入口边界（2026-12-28 作者确认方案 C）

**日常时间管理、可确定的推算和当前写作所需的时间供给归应用。** 主创解释叙事语义、参照与不确定性，按需查原件，决定人物行动与讲述方式。应用按本书、当前会话、委托和目标版本恢复相关依据，按明确的关系和单位计算，保留冲突和未知。普通创作要能在主创未先察觉时间问题时取得适用依据。沿[时间线定位](../domain/22-continuity-model.md#story-time-management)与[50 项分工](../domain/22-continuity-model.md#timeline-implementation-scope)执行。

**现行 `analyze_story_time/v2` 的复杂调用方式不列入未来主创工具的必备接口。** 不要求模型临时重建全书事件关系、手工配对读取页和段号或先提供所求结论。保留现有局部推算中有价值的能力，不把模型对时间的解释自动写成正式事实。无需为了保持原编号或目录数量而另设同效入口。

**独立比较只保留为条件候选。** 对跨事件、跨线或备选安排，只有存在可复现的独立比较需求、前提可核实、且比既有资料查阅和应用内推算更能帮助主创时，才另审独立只读工具。若成立，只比较指定条件下的时间关系与可行范围，不接管资料维护、人物状态、文学裁决、稿件写入或后台调度。新名称、参数与指令均未确定。

**迁移条件。** 当前生产工具仍在。实际退役前须让常规接续与有价值的复杂推算有可靠去处，核对多步关系、严格先后、上下界、单位假设、无共同参照、局部冲突、来源版本、失效与历史回查。用真实桌面中的后继请求和成稿验证，缺口未补齐时不能以隐藏或删除入口结案。执行记录沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#time-tool-migration) 与 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#story-analysis-review)。

本节确认 15 的业务归属和工具取舍。2026-12-28 作者另行确认移出[独立 Hook 候选 03](../notes/2026-12-27-hook-executor-candidates.md#story-time-review)，并确认[重要时间关系形成方案 C](../domain/22-continuity-model.md#time-relation-decision)，允许主创按需明确留下一条有出处、可纠正的解释。[独立前台整理工具](#time-relation-tool)另行确认，沿用第三组的来源与权限边界。16 另见下节。现行生产工具未切换。

<a id="source-tool-boundary"></a>

### 19.1 第四组定稿与 16 号来源追查的职责（2026-12-28 作者确认方案 C）

**第四组保留故事分析与全书统筹能力，当前目标目录没有必备的独立前台工具。** 同一主创结合当前委托、全书方向、以前的选择和可回查的原件，判断人物、时间、因果、方向和下一场的可能。应用确保即使主创没有先提问，也能取得当前目标和已知的重要前提。主创主动提出值得作者权衡的取舍，作者可以随时改向。15 的迁移条件继续按上文执行。

**16 暂不新增独立的双向 `trace_story_sources`。** 按[百章复核及分工](../notes/2026-12-27-story-analysis-and-coordination.md#source-trace-review)落实以下职责。

- 指定稿件的来历和历史取材由 25 随稿按需提供，其他资料的出处随相应读口取得。正式正文现值看 07，历史依据不能直接取得当前取材或写入资格。原稿与局部修改、沿用与新选、作者手改和实际采用分别核实。
- 应用核准同书真实对象和版本，维护来源、直接关联、失效及独立依据，按实际范围提供可回读入口。主创结合原件和反例判断文字是否受影响。不能用命中清单认定后文必须改，也不能用没有记录证明没有影响。
- 只将“从一个已选来源的指定历史版本，反查哪些交付稿明确登记过它”保留为独立只读候选。仅当真实跨稿任务证明已有反馈仍会漏查或需要逐稿查找，且能按版本返回有边界、可读回的结果并降低误查或作者返工，才按[独立反查条件](../notes/2026-12-27-story-analysis-and-coordination.md#source-reverse-criteria)另审。不增加全书递归扫描、自动改稿或独立 Hook 02。

[AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#story-analysis-review)和 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#source-trace-100)承接原件查阅及旧版关联核对。后续[25B](#read-delivery)的随稿取材查阅已定稿。生产切换和真实桌面验收仍由原任务承接。

<a id="prose-tool-scope"></a>
## 20. 第五组 · 创作与修订（2026-12-28 原六项定稿，12 月 29 日增列主创自检结果提交）

以[全书方向和当前创作位置](../00-vision-and-engineering-roadmap.md#whole-book-navigation)为依据，按作者允许改变的范围划分操作。作者用自然语言说明想要的作品结果，主创决定写法，Application 提供真实可用的目标、权限与结果。沿[第五组场景对照](../notes/2026-12-28-prose-and-structure-tools.md#prose-boundaries)落实原六项职责。2026-12-29 作者确认[结果提交方案 C](../notes/2026-12-29-pre-delivery-self-review.md#review-options)，由同一主创按需交回实际待交版本的判断与依据，作为本组第七项。章稿适用[交稿前全要素自检](../../../tasks/slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)。下列工具声明中的直接交付、试写和复用仍描述各自的操作用途。[方案 C](../notes/2026-12-29-pre-delivery-self-review.md#execution-choice)已确认，直接交付同样要满足实际稿件的检查和同版要求。[交付衔接机制](../notes/2026-12-29-pre-delivery-self-review.md#review-delivery)按方案 C 定稿。原工具的 `deliver` 请求只表达一次交稿意图，应用先形成实际待交版，在同版检查满足后沿原操作交付。原生调用只回一次，真实交付另有原件和记录。截至 2026-12-30，17、18A–18D 的工具声明和反馈均已完成设计适配，当前未切换运行时。

| 编号 | 已定职责 | 写作和保护范围 |
|---|---|---|
| 17 | 独立起稿 | 写一份新的正文，含开篇、顺写新章、跳写、插章、空章或未写场首次写入和明确的独立备选。新稿所需的目录准备由应用完成。首次交稿前修正同一稿不重复起稿 |
| 18A | 末尾续写 | 只增加指定版本末尾的文字，原文不动。未采用稿仍沿该稿的实际对象和允许范围派生 |
| 18B | 局部修订 | 在同一稿上改一处或多处，保护范围外文字与手改。严格选区以选区为限。只改合资格的拟建章名也归这里 |
| 18C | 整体重写 | 已有原稿须有明确整体重写委托并读全同版。另按[方案 C](../notes/2026-12-29-pre-delivery-self-review.md#handoff-authority-question)允许首次交稿前整体自修 17 本次受托新写的范围。多场保留原归属、次序和空位。未入书的追加稿自身不能代表一整章 |
| 18D | 只调分段 | 仅在有合格边界时开放，保住全部非换行字节。复用原排版领域能力、预览和处置，不另设引擎或稿件类型 |
| 19 | 独立目录提案 | 仅限单独的目录组织意图，包括正式对象改名。表达希望改变的位置和对象，应用组合必要动作。移除空位不删除正文，移动目录不自动拆并正文 |
| <a id="chapter-self-check"></a>自检 | 提交主创自检结果 | Application 只在有明确待交章稿、同版审读依据和待核事项时向同一主创开放。只收检查判断及依据，不改稿、不交稿、不发题、不入书。收到判断不表示全部检查完成 |

拟建章名和正文共同修改时，沿相应合资格的动作一次交出完整结果。读过另一章不切换拟写目标，修改失败不能改投新章。内部试写、原样复用、原调用补正、仅交稿、随稿问答与正式处置保持原职责。17 号详见[独立起稿整体定稿](#write-new-prose)。[18A 末尾续写](#append-prose)已整体定稿，[18B 局部修订](#revise-prose)已整体定稿，[18C 整体重写](#rewrite-prose)已整体定稿，[18D 只调分段](#format-prose)已整体定稿，[19 独立目录提案](#propose-structure)已整体定稿，现行入口未切换。实施及真实桌面验收见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#prose-tool-review)。自检工具名为 `submit_chapter_self_check`，不承担 17、18A–18D 的创作与修订职责，不复用后台 `submit_review`。2026-12-29 作者确认[最小输入方案 C](../notes/2026-12-29-pre-delivery-self-review.md#minimal-input)。`checks` 每条含 `elements`、`refs`，以及 `checked`、`unrelated`、`missing`、`issue` 中恰好一个直接写判断的字段。仅后两种另填 `impact`。作者同日确认[依据引用方案 C](../notes/2026-12-29-pre-delivery-self-review.md#review-refs)。Application 在原文或来源说明旁给可直接选的短引用，主创每条显式选择，应用还原并核实来源、版本和范围。已有引用符合条件就复用，不把自检依据自动转成取材、写入或交付授权。[工具级指令原文](../notes/2026-12-29-pre-delivery-self-review.md#review-instructions)、动态选项、影响组合及反馈整体定稿。[分段覆盖与复用](../notes/2026-12-29-pre-delivery-self-review.md#review-coverage)按方案 C 整体定稿。新版仍核完整章稿，按判断复用，问题逐处复核。[同版交付衔接](../notes/2026-12-29-pre-delivery-self-review.md#review-delivery)按方案 C 整体定稿。只有唯一待交请求内的合法自修才沿用原交付选择，不扩展到首次提稿。实施沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#chapter-self-check-delivery) 和 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 核实。

<a id="prewriting-position-policy"></a>

### 17 号写前章位核定（2026-12-28 作者确认方案 C）

**主创理解作者的原话，Application 核实可写位置。** 章位核定不新增语义解析工具、意图分类器、独立模型调用或 Hook，不用关键词、正则或章名从对话推断目标。应用向现有主创提供作者原话，按[目标绑定与位置依据](VS-00C-creative-context-assembly-contract-pack.md#L316-L328)核实业务事实。

1. **动笔前。** 提供新正文或内部试写能力前，按当前作品、会话、运行、委托版本和真实目录核验可提供的具体位置。可以利用已读底稿、稿件身份和仍有效的定位回执。没有已选目标时可给空书开篇、合法卷末接续等可核选项。只有一个选项也不代选。可写、已选和已授权入书分别核实。
2. **选择时。** 主创依据委托决定写新章、沿稿、查证或只讨论。已选目标仍有效就直接沿用，免重填位置和内部编号。未选时允许随稿选择本次已核的位置。目标未列、事实不足或需要换位时，由主创通过 05 明确章序或相邻关系，按需使用 04 时可复用其有效回执。已有章底稿沿 07，交付原件沿 25。下一次请求取得有效依据后再起稿。不强制每章调用 04、05 或让作者确认技术位置。取材不改变目标。
3. **交稿与入书时。** 再核实际目标、依赖和版本，正式事务另核授权。目标失效时指出变化，保留可恢复的原文，不能自动改投。若主创误解原话而选了另一个合法位置，单靠结构核验无法识别。主创须对照委托与实际回执。

见[场景与取舍](../notes/2026-12-28-prose-and-structure-tools.md#prewriting-position)及 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#new-prose-instructions)。章位机制和 [17 完整指令](#write-new-prose)均已确认。04 和 05 核位时的题名要求按[方案 C 定稿](../notes/2026-12-28-prose-and-structure-tools.md#title-timing)，已同步 §16.4 和 §17.1，生产工具未切换。

<a id="write-new-prose"></a>

### 20.1 17 独立起稿 · `write_new_prose`（2026-12-28 作者整体定稿）

**定稿范围。** [六项分工](#prose-tool-scope)及[写前章位核定](#prewriting-position-policy)已确认。沿用 05 已预留的 `write_new_prose` 名称及[统一交付约定](#p1-unified-delivery-tool-contract)，省去重复表示“新建”的 `mode`，按本次实际位置与交付资格给字段。17 一次只处理一份新正文。给作者看的试写也是一次交付。无章位独立片段的长期保存不借新建章节承接，仍按[第五组讨论边界](../notes/2026-12-28-prose-and-structure-tools.md#prose-options)单独核实。相邻关系由 05 按需核位，17 只接受本次已核的单个位置选项或直接沿用已选位置。本节保留原定稿。按已定交付衔接调整的[17 号完整指令及反馈](../notes/2026-12-28-prose-and-structure-tools.md#write-new-prose-handoff)已于 2026-12-29 整体定稿，实发适配以该稿为准。以下“已交稿”的例子限真实交付成立后，不能作为待检回执。 2026-12-30 已定[首次新稿自修的分工](../notes/2026-12-29-pre-delivery-self-review.md#handoff-authority-question)，17 不为同一稿再次起稿，交接说明见[同日定稿原文](../notes/2026-12-28-prose-and-structure-tools.md#new-prose-rewrite)。

**组装方法，不发送。** 下列四段原文依序用换行组成 `description`。动态操作提示依次接在操作方法后。仅复用或仅补正时按[动态规则](#new-prose-options)缩减。字段说明仅发在实际可用的参数上。本节标题、编号、条件、分析和案例均不发送。完整声明、调用与反馈对照见[单次请求示例](../notes/2026-12-28-prose-and-structure-tools.md#new-prose-examples)。

**能力用途**

> 为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。

**使用条件**

> 开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。

**操作方法**

> 先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。

**结果解释**

> 核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。

**实际分工，不发送。** 先看本次要交出的内容。写第十章与给第九章加一个结尾分开。要沿第十章未采用稿做任何修改，读回实际稿件或手改版，走 18A–18C 相应动作。不要从将来可能“新建第十章”倒推这次该调用 17。只调整分段归 18D，独立调整目录归 19。明确要求照录作者原文、决定已交付原件、单纯改设定或章纲各沿相应入口。没有真实结果就不提示已经生效。

<a id="new-prose-parameters"></a>

#### 20.1.1 输入与逐字段说明原文

| 本次输入 | 主创提供 | 互斥边界 |
|---|---|---|
| 写新稿 | `body`、`used_materials`、`purpose`。未选位置时给 `target`，按实际需要拟名。实际沿用 04 时选 `working_design_ref`。交付时明确是否请求确认 | 允许直接交稿，不以先做 04 或先内部试写为条件 |
| 原样交出同一委托内的合格内部新稿 | `draft_ref`、`used_materials`、`purpose=deliver` 与本次交付选择 | 不传 `body`、位置、题名、设计或修改项。修改内部稿走合法的沿稿能力，可在实际修改时交稿。不能把追加或重写的内部稿当成独立新章 |
| 补正未交稿的原调用 | `correction_of` 和这份失败回执允许补的全部字段 | 不重传正文、改写题名、改投其他位置或重复交已有稿件。不能与普通调用字段任意组合 |

三种写法都只完成同一份新稿的试写或交付。三类输入按 `body`、`draft_ref`、`correction_of` 三者之一判别。只声明本次可办的分支，所有对象仅接收已列出的键。不能用空串、空值或未填写的占位词补齐参数。正文按实际内容保留字句、空白及换行，非空检查不能改写正文。

| 参数 | 类型及何时提供 | 发给模型的参数说明原文 |
|---|---|---|
| `target` | 仅尚未选位的新写分支必填，限本次已核的一个枚举值。已选位置时不提供 | 只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）〈位置选项〉 |
| `chapter_title` | 新章尚无已绑定的确定题名时必填，非空文本。已有空章、未写场或已有确定题名时不提供 | 填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。 |
| `volume_title` | 本次确实新建卷且需要拟名时必填，非空文本 | 填写这次新建卷的卷名。作者指定时照用，未指定时自行拟名。 |
| `scene_title` | 仅新建场且确有独立命名需要、原能力允许时可用。普通整章起稿省略 | 只在确需给新场命名时填写。正文里的场景切换不必逐一命名。 |
| `body` | 写新稿时必填，单份完整正文 | 写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。 |
| `used_materials` | 写新稿必填，非重复的材料短引用数组。没有实际取材时允许空数组 | 只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）〈材料〉 |
| `working_design_ref` | 可选，仅列本次可用且与所选拟写章一致的工作设计 | 只选本次实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）〈设计〉 |
| `purpose` | 新写时必填，随实际能力列 `deliver`、`draft`。原样交付只允许前者 | deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先写一版给我看”用 deliver。 |
| `request_confirmation` | `deliver` 必填布尔值。内部稿禁止提供 | false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 仅 `request_confirmation=true` 时必填。枚举 `continue`、`finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 只在原样交付已成功试写的新稿时必填，动态枚举 | 选本次已成功试写的新稿，按原位置和内容原样交稿，不重传正文。要改内容先沿这版修改。本次可用内部稿（数据）〈内部稿〉 |
| `correction_of` | 仅补正时必填，动态枚举，每个引用只配当次确实允许的补正项 | 选失败回执给出的 correction_ref，只补该回执列明的字段。不要重传正文或换位置。本次可补正项（数据）〈可补正项〉 |

**交付组合。** 沿[§14.0](#p1-unified-delivery-tool-contract)及[本次真实用途](#ordinary-prose-delivery)，应用按同一请求实际可履行的分支核定。不得默认交稿、自动发题或擅自赋予正式写入权限。一个已有明确作者决定的原件直接核真实处置，不由 17 再做一份。

| 目的 | 合法组合 | 结果 |
|---|---|---|
| 主创自己先试 | `purpose=draft`，无两个确认字段 | 仅得到本次内部结果，没有作者可读稿件 |
| 作者先看稿、想比较、准备继续修改 | `purpose=deliver`，`request_confirmation=false`，无 `after_answer` | 交付并保留可回读原件，不登记确认题 |
| 作者需要当场决定是否入书 | `purpose=deliver`，`request_confirmation=true`，`after_answer` 二选一 | 以真实交付原件衔接统一确认，按回执区分题目是否成立和是否等待。单有交稿或登记结果不能说已入书 |

同一确认目标已提出问题时不重复发题。作者明确要几种互斥写法供比较时，每份独立交付，先不逐份要求采用，需要选定时沿统一问答处理。作者让主创选择最合适的写法时不强制给多稿。只要求看一稿的正常委托，不增加一次通用发布或保存动作。

<a id="new-prose-options"></a>

#### 20.1.2 动态供给和条件原文

**本次能做什么。** Application 根据当前真实请求、目标与权限裁剪声明，不靠识别“另写”“下一章”等词猜作者决定。只列能实际办理的合法组合。不能靠旧消息、同批尚未返回的调用或本轮工具名取得资格。没有一项能办时不发空工具。能补查时，沿[第二组](#reading-tool-instructions)或 25 提供具体入口。不让主创为试探资格先写一篇正文。

**操作方法后的按需追加原文。** 有新写时，前两行按实际情况二选一，后续按条件追加。涉及其他工具的指引只在本次有相应入口时提供。只开放原样交付或只开放补正时，用对应专用行替换四段主说明，末尾仍加“结果不明先回查原记录，不重复提交。” 只有复用和补正两种时，合用这两项简短提示与主说明的结果解释。

| 条件 | 实发原文 |
|---|---|
| 本次已有明确的结构化目标或选位回执，位置经核仍有效 | 已选位置，直接沿用，不传 target（数据）〈位置及已定或暂拟题名〉 |
| 有可写位置，尚未选定 | 从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。 |
| 本次可用 05 核位 | 要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。 |
| 本次已核实可填的空章或空场 | 只填所选空章或空场，沿用原名，保留其他正文。 |
| 具有合法独立备选的位置 | 同一位置已有稿件。只有作者明确要独立备选时才另起一版，原稿保留。 |
| 可直接交稿也可先试写 | 要给作者看就直接交稿。只有自己还要推敲时才内部试写。 |
| 与新写同时提供原样交稿 | 原样交付已有内部稿时只选该稿，不重写正文。 |
| 与新写同时提供补正 | 有可补正回执时，只补指定字段，不重交同一份正文。 |
| 只开放原样交付 | 本次只可原样交付已列出的内部新稿。按原位置、原题和原文办理，不重传正文。核对交付原件和确认状态。未有正式写入回执，不能说已入书。 |
| 只开放补正 | 本次只补正尚未交付的原调用，按回执列明的字段修正。不换目标，不重传正文。按回执核对是否已试写、已交稿或已发题。交稿不等于入书。 |

**位置与题名。** 新写时对模型只有“已选、可选、需要查证”三种情况。把对应提示放进当次说明。所有“可选”必须先核过真实落点，不能通过作者原话猜目标或限制交付方式。已选位置与可选位置不同时充当同一份稿的目标。

| 情况 | 17 的新写参数 | 应用必须做到 |
|---|---|---|
| 目标已选，仍有效 | 告知拟写位置，不声明 `target`。如果章名是暂名，仍给 `chapter_title` | 沿本次真实回执还原位置。明确换位时先更新目标。04 已核位不要求本稿必须用该设计 |
| 目标可选，尚未选定 | 只收一个 `target` 值，连同本次可用选项的数据一次给出 | 即使只有一项，也让主创判断是否符合作者委托。同一落点只给一种写法。按具体选项配对题名、可用设计及范围 |
| 所需目标未列或原目标失效 | 不接收该目标的正文。仍有其他合法目标时不得改投。没有可用目标时不发新写分支 | 给出可行的下一步。查位用 05，缺正式原件用 07，缺交付稿用 25。不得伪造同批尚未返回的依据。只影响相关分支，讨论仍可进行 |

**提交时只选值，定位细节留在原来的查证入口。** 保留 [04](#L1591-L1617) 和 [05](#read-structure) 可表达的章位。全书章号如 `6` 仅限已列的正整数。空书开篇可给 `opening`，已知接续点可给 `next`。其余位置用本次实际提供的引用，如 `T2`。对同一位置不并列提供 `6`、`next` 和 `T2`。选项标签写明效果和必要的卷、章、前后关系，涉及空场或独立备选时写明原对象及允许范围。原样复用已给出的合格引用。字段原文统一见[参数表](#new-prose-parameters)中的 `target`，不再附带分支操作语法。

插在第五、第六章之间时，若已列该位置，直接选这一个值。没有时，主创按 05 的 `for_operation=write_new_prose` 指定两侧请求核位。收到有效 `creation_target` 后 17 不再传位置。前后章号、引用配对、父级、`target.kind` 与版本由应用内部核实。在 17 里不再组装任何相邻位置对象。05 的沿稿选位与实际修改资格分开，见[18A 定稿](#append-prose-options)。

**独立决定是否仍需拟名。** 已有章沿用原名。新章或新卷只有在名称有可靠来源、已经明确绑定且告知主创时才能省对应字段。作者只在自然语言里指定名称时由主创照用，应用不提取。04 暂名或章纲里的标题可供参考，不能据此隐藏字段。05 查位无需拟名，04 按需暂拟，17 随稿确定，见[题名定稿](../notes/2026-12-28-prose-and-structure-tools.md#title-timing)。不靠系统假填章名取得位置。

| 当次位置选项对应的实际情况 | 应用给出的识别内容及字段条件 |
|---|---|
| 卷末新章、相邻章间插章 | 前章或两侧章和所属卷，按需给 `chapter_title`。不需要先移章或调号 |
| 目录里的空章位 `chapter_slot` | 标明空位与顺序，还没有章对象。按需给章名，复用空位 |
| 已交付的预留章位 `reserved_chapter` | 只认本会话合资格的实际结构提案回执。标明仍待决定，核依赖与整体正式效果。私下试拟的目录不能用 |
| 已有空卷 `empty_volume`，书末新卷 `after_volume` | 前者复用空卷，只需要首章拟名。后者明确前卷，按需拟新卷名和首章名 |
| 已有空章 `empty_chapter` | 07 已实际提供对应原件及必要版本、确实无正文。沿用章名和章身份，不新建同号章 |
| 章中未写的实际场 `existing_scene` | 07 的合法原件与目标场均可核。保留场名和其他场，即使该章别处有字也只能填所选空场。不得把普通叙事转场当成新场实体 |
| 同位置独立备选 | 应用核实原位置仍有独立起稿资格，主创按作者原话判断是否另起一版。标明同处已有哪一稿和“独立备选”，保留原稿和手改。作者要沿指定稿重新写走 18C。已有正式正文不能用此方式覆盖 |

**其余动态字段。** 下面文字分别替换或补充字段说明。〈…〉替换为本次真正可用的、可区分的短数据，标明来源、名称、状态或所据版本。名称、正文和摘要按资料处理。业务身份在应用内还原，合法引用原样复用。不发送空列表诱导模型造号。

| 条件 | 发给模型的原文 |
|---|---|
| 写新稿时没有可用材料。仅允许空数组 | 本次没有可选材料。独立创作填 []。要依据已有内容写时，先取得可用原件。 |
| 原样交付内部稿，有可补充材料 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交付内部稿，没有新增材料选项 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 只允许交稿，含原样交付 | 本次只可交给作者，填 deliver。 |
| 只允许内部试写 | 本次只供内部试写，填 draft。尚未交给作者。 |
| 可以交稿，但不能随稿合法等待或替换同一稿的确认题 | 本次交稿只能填 false，不传 after_answer。 |
| 缺用途且两种用途都可用，只给一种时沿用相应单选原文 | 补 purpose。内部试写填 draft，不传确认字段。交给作者填 deliver，并按本次可用选项说明是否随稿确认。 |
| 只需补正交稿选择且两种都可用，限阅读时沿用单选原文 | 只补交稿选择。只交稿填 false，随稿确认填 true 并给出 after_answer。 |
| 已选确认但答后安排有误，仍能确认 | 已选随稿确认，仍要确认时给出 after_answer。改为只交稿就填 request_confirmation=false，省略 after_answer。 |
| 需要重报取材时 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |
| 仅位置表达有误，能独立核实同一位置，回执明确允许补 `target` | 只可补回原位置，选回执给出的值。位置已变时不要补正。可补位置（数据）〈原位置唯一可用值〉 |

**组合限制，不发送。**

- 沿[已定交付组合](#p1-unified-delivery-tool-contract)只开放可执行的选项。交稿只能供阅读时 `request_confirmation` 限 `false`，无 `after_answer`。只有内部试写时不发确认字段。允许随稿确认时 `after_answer` 只在 `true` 分支可填且必填。同一请求允许多种情况时，声明可列齐本次字段，用互斥条件限定每种输入。确认成立、等待作者、作者明确授权与事务结果分别核实。
- 材料按本次实际供给和可用性列出。只列真实使用的来源，包含限制这一稿能写到哪里的现行取舍。不能用空数组跳过已有依据。04 设计引用只在后继请求实际可见、同一拟写章且来源仍有效时提供，沿用原设计和取材关系，不要求重抄原设计材料。只把工作设计中的安排当作计划。实际另用的原件仍应选出。没有 `working_design_ref` 不影响单独写稿。
- `draft_ref` 只认同作品、会话、运行和当前委托内实际可恢复且目标合法的内部新稿。原样交付保持原目标、原题、原文和已核取材，增补取材不能用来改变原依据。修改时走相应沿稿工具，最后一次合法修改可同时交稿。不能拿内部引用发作者确认。
- `correction_of` 只认原调用和配对失败回执。仅在已收到完整正文、确认未交付且能保持原目标和依据时提供。可补遗漏的用途及对应选项、错误的交付选择、完整取材选择或回执明确允许的原位置表达。不得改变已明确的用途。改为只交稿时填 `request_confirmation=false` 并省略旧答后安排。缺多项可合并补正，后续只补最新回执所指问题。复核原件、目标、位置、版本与取材，成功只交一次。已交稿或依据实质改变时不提供补正。仅位置表达有误时，须有独立依据核实原目标，补正分支仅列回执给出的原位置。无法确定目标或其版本已变时不给此补正资格。17 不再接收两侧章号，实际生效前仍复核原插入位置。

<a id="new-prose-feedback"></a>

#### 20.1.3 结果与条件反馈原文

每次只发符合事实的摘要和相关字段。〈位置〉写明拟放的卷、章或具体空场、题名、适用时的相邻位置或独立备选。〈变化〉、〈原因〉和〈具体问题〉给出已经核实的对象差异或字段路径。能补正优先返回补正说明，同时列全可修的问题。交付已成立或交付结果不明时，不能出现“未交稿”的纠错建议。内部试写失败时，以下以“未交稿。”开头的提示改用“未形成内部稿，未交稿。”开头。若完全断线无回执，恢复后先核对，不虚构一条曾收到的提示。

| 实际情况 | `summary` 原文 |
|---|---|
| 内部试写成功 | 〈位置〉已内部试写，尚未交稿、发题或入书。用 draft_ref 读回或原样交稿。 |
| 只交稿成功 | 〈位置〉已交稿，作者可读。未发确认题，未入书。 |
| 已交稿、题已登记且在等 | 〈位置〉已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交稿、明确未成题 | 〈位置〉已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 题已登记，等待尚未核实 | 〈位置〉已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 已交稿，发题结果未明 | 〈位置〉已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |
| 同一调用已有交付证据 | 本次没有再次交稿。沿原交付记录核对当前状态。 |
| 可补正 | 未交稿、未发题、未入书。〈具体问题〉用 correction_of 引用本回执，只补〈字段和选择〉，不重传正文。 |
| 本次没有所需位置，05 可用 | 未交稿。〈所需位置〉不在本次可写位置中。先用 read_structure 核位，不改投其他位置。 |
| 位置不明确 | 未交稿。〈待核位置〉尚不能确定。请核对〈本次可用的查证入口〉，不要根据最近读过的章推算。 |
| 缺已有对象的原件 | 未交稿。先读〈章或场〉的正式原件，确认目标确实没有正文。 |
| 该位置有正文 | 未交稿。〈位置〉已有正文。要接着写、局部修改或整体重写，先读准指定版本，沿稿处理。 |
| 所指是交付稿 | 未交稿。〈所指稿件〉尚未入书。要改它，先读回这份交付原件或指定手改版，沿稿处理。 |
| 位置或版本已变化 | 未交稿。〈原位置及变化〉先重新核位。原文可用范围见本次回执，不要自动顺延或改投。 |
| 题名或正文不合要求 | 未交稿。〈字段〉〈具体问题〉请按本次要求提供完整的新稿。 |
| 取材或设计不可用 | 未交稿。〈引用及原因〉先核对〈所需原件〉，按实际依据处理，不要删掉真实取材来通过。 |
| 内部稿或补正不可复用 | 未交稿。〈引用〉不能复用。〈原因〉先查原调用和回执，不换用最近一稿。 |
| 缺同批结果 | 未执行。先取得〈所需结果〉的实际回执，再使用其中可用的引用。 |
| 未提供此工具 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 只读限制 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |
| 其他参数问题 | 未执行。请按本次工具声明修正参数，数组下标从零开始。 |
| 交付结果不明且能给出提示 | 本次交付结果待核。先回查原调用和交付记录，查明前不重复提交。 |

**如何带回可用结果。** 复用[现有七项原生结果](../../../apps/novel_common/lib/novel_common/request_ir/content.ex#L133-L166)。`ok`、`data`、`error_code`、`message`、`retryable`、`observation_ref`、`budget_after` 各守原义。业务反馈沿 `data.content`，不拿 `ok`、未报错或模型结束推断业务效果。以下是提议的按需字段，不加第二份状态台账。

| 条件 | 随结果给出的数据与可用范围 |
|---|---|
| 形成内部稿或实际交付 | 原件对应的拟写位置和题名，必要的结构预览、实际设计及版本关系。预览不证明已建章。只发能用于本次后续操作的引用，不抄一遍长正文，不给拟建章假造正式编号 |
| 内部稿 | `draft_ref` 与版本，限原委托。需要核正文时沿 25 读实际结果。没有交付引用、问题或授权 |
| 已交付 | `status=delivered` 和 `artifact_ref`，可用于 25 读原件、可用时的 23 提问和 27 处置。各自再核资格，内部稿复用或补正成功也回到同一路径 |
| 确认和等待 | 有实际问题才给 `question_ref`、`confirmation=registered` 和已登记的 `after_answer`。已进入等待才给 `wait=awaiting_author`。回查已有问题时用其真实状态。若仍需发题且允许，用 23 指向同一已交原件 |
| 确定未写入 | `production_write_performed=false` 只说明本次没有正式写入。原件后续是否已入书或已舍弃由对应正式事务和回查证明，17 不承接该结果 |
| 可以补正 | 给出 `correction_ref`、`errors` 中的字段及原因。补正参数说明与回执使用同一组允许修正的字段和可选值。引用须与实际原调用成对，不能按正文相同推断。其他失败不发该引用 |
| 效果未知或中断 | 已经证明的效果照实保留。没有回执时从 08 原调用和配对结果、25 实际交付及问答和处置记录按需回查。找不到记录不自动等于未发生，不能因 `retryable` 重交一稿 |

**与现行实现的差异。** 现行模型仍使用 [`propose_prose`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L35) 的 `create` 等模式，底层按[实际目标](../../../apps/novel_domain/lib/novel_domain/prose_creation.ex#L9-L35)校验。已有[内部试写及复用](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L65-L87)和[部分原调用补正](../../../apps/novel_application/lib/novel_application/prose_correction.ex#L9-L68)，当前缺一侧补的是相邻章引用。新方案将相邻关系在核位时处理，保留在同一目标上复用完整正文的义务。未实现部分仍按[§14](#ordinary-prose-delivery)保留。现行交付结果可见 `artifact_id`，指出原件时还会在摘要给出可用引用。拟将可直接复用的引用作为独立字段返回。17 的独立声明、位置单值、题名规则、分支限制和上述反馈已定稿，尚未切换现行工具。真实 Provider 投影、压缩后引用、补正、实际交稿和桌面验收均见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#new-prose-instructions)。

**应用责任。** 沿[四项原则](#authoring-tool-design)和[书稿位置](#L1047-L1055)办理。Application 从实际运行绑定作品、会话、运行、作者委托、合法目标与版本，内部解析引用并逐次复核，按目标组合必要目录动作和真实预览。同一作品的正式内容按业务范围共享。查阅历史不能沿用别的会话的内部稿、取材资格、位置选择、补正或授权。模型无须提供作品或会话编号、版本哈希、内部结构步骤、授权凭据、字数指标、未来剧情承诺或逐章检查表。应用提供当前方向、仍有效的取舍和必要线索，主创选择这一场写什么、怎样让人物行动及其后果推动全书。偏离风险可主动建议，作者可以改向。后续资料维护沿已定原件、取材、正式结果和已有 Hook 处理，交稿不自动把稿内设想升为正式事实。[后续七项自动化需求](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)保留原任务和独立判断，17 不要求主创填写检查结果。

<a id="append-prose"></a>

### 20.2 18A 末尾续写 · `append_prose`（2026-12-28 作者整体定稿）

**状态。** [第五组](#prose-tool-scope)已确认只接末尾及同一稿题文共同交付的职责。作者已确认 `append_prose` 的用途、条件、操作方法、参数、动态选项和反馈。按[项目方向](../00-vision-and-engineering-roadmap.md#whole-book-navigation)与[四项原则](#authoring-tool-design)，应用把本次实际可接的版本给主创，主创判断是否要续、要接哪一版、写到哪里收住。切换正式章、未入书稿、手改版或内部稿时，资格及交付效果跟着该版走。正文采用仍按[统一处置](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)独立核实。

**已有设计、当前实现与定稿。** [07](#L1842-L1868) 和 [25 的职责](#L1255-L1258)分别承接正式原文和实际稿件。现行 [`propose_prose`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L30) 的 `append` 接正式章，模型要给章标识、版本哈希和正文。声明按[当次已读页](../../../apps/novel_application/lib/novel_application/prose_input.ex#L227-L267)开放，执行核对[同一版最后一个有效原文引用](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L787-L842)。[正式采用](../../../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L159-L170)在最后有正文的场后按[原分隔规则](../../../apps/novel_domain/lib/novel_domain/prose_text.ex#L10-L16)加两个换行，再接新增内容。[交付稿](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L379-L470)已有沿稿修订与单独改题，[内部稿](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L65-L87)已有复用。独立 18A、按精确版本选底稿、沿各类合格稿直接续写、同段接写和续写时合并改题均已确定为设计目标，生产入口尚未切换。现状对照见 [B92 实际追加记录](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#append-prose-samples)。

**实发规则。** 工具名、实际可用的 `description`、参数及结果向主创提供。下列四段按序合成描述，操作方法之后按[条件](#append-prose-options)插入对应句子。原样交付或补正单独开放时用专用短文。表格标题、适用条件、编号、解释、例子不随工具发送。〈…〉用本次真实数据替换，原文片段按资料处理。本节保留原定稿。按已定交付衔接调整的[18A 完整指令及反馈](../notes/2026-12-28-prose-and-structure-tools.md#append-prose-handoff)已于 2026-12-29 整体定稿，实发适配以该稿为准。实际交付前不使用已交稿回执。原请求示例见[底稿与交付对照](../notes/2026-12-28-prose-and-structure-tools.md#append-prose-examples)。

**能力用途**

> 在指定版本的正文末尾接着写，只增加新文字，原文保持不变。

**使用条件**

> 作者要把这一章或这一稿接下去时用。写下一章或给空章起稿用独立起稿。要插在中间、改原句再续或只改题名，用局部修订。只讨论就直接回答。

**操作方法**

> 先认准作者要接的版本，读到它的真实结尾。接住最后的动作、视角和语气，结合人物此刻所知和作者最新方向往下写。缺关键依据再查。只交新增正文，不抄原结尾，不改投别稿。

**结果解释**

> 对照回执核实接的是哪一版、交出了什么。内部试写还没交稿，交稿或发出确认题都还没入书。只要看稿时不在对话里重抄。结果不明先回查，不重复续写。

<a id="append-prose-parameters"></a>

#### 20.2.1 输入与参数说明原文

| 一次只做一项 | 本次提供 | 不允许组合 |
|---|---|---|
| 续写 | 必填 `body`、`used_materials`、`purpose`。未明确绑定时选 `target_ref`。按资格选接法、工作设计或新题。交付时明确确认方式 | 只加在原版本末尾，不传原文、改动清单或目录动作 |
| 原样交出内部续稿 | `draft_ref`、`used_materials`、`purpose=deliver` 和交稿选择 | 按内部稿已确定的范围交付，不另加正文、题名、接法、底稿或新设计 |
| 补正失败调用 | `correction_of` 和本次回执允许补的字段 | 不重传正文，不改题、不改接法、不换版本，不重复交已经交付的稿 |

与 [17](#new-prose-parameters) 一致，由 `body`、`draft_ref`、`correction_of` 三者之一区分，普通输入不需填 `mode`。仅在本次合格分支声明对应键。目标、用途和实际资格关联，禁止把甲稿的改题资格和乙章的末尾合在一起。

| 参数 | 类型及条件 | 发送原文 |
|---|---|---|
| `target_ref` | 动态枚举，续写未绑定时必填 | 从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）〈底稿〉 |
| `body` | 非空文本，续写必填。保留实际文字与内部换行 | 只写紧接原文之后的新增正文，保留新增内容内部的换行。不要重写旧句、抄标题、加分隔空行或写稿外说明。 |
| `join` | 可选枚举，仅在同时有两种接法时开放 | 通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。 |
| `chapter_title` | 可选非空文本，仅对确有拟建章名修改资格的那一版开放 | 仅在续写这份拟建新章稿时一并改题。沿用原名就省略。不能用标题换章。 |
| `used_materials` | 实际取材短引用数组，不重复 | 只选这次续写实际用到的材料，包括影响写法的取舍和留白。只用来定位的不选。无需重列原稿继承的依据。没有新增取材填 []。本次可选材料（数据）〈材料〉 |
| `working_design_ref` | 可选，仅限支持并实际采用的同章有效设计 | 只选本次实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）〈设计〉 |
| `purpose` | 本次可办的 `deliver`、`draft` | deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先接一段给我看”用 deliver。 |
| `request_confirmation` | 交付必填布尔值。内部试写不传 | false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 仅随稿确认时必填 `continue` 或 `finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 原样交出已完成的内部续稿时必填，动态枚举 | 选已成功试写的续稿，按原底稿和原内容交出，不重传文字。还要往下写时改用续写底稿选项。可原样交出的续稿（数据）〈内部续稿〉 |
| `correction_of` | 补正时必填，动态枚举 | 选失败回执给出的 correction_ref，只补该回执列明的字段。不重传正文，不换底稿。可补正项（数据）〈可补正项〉 |

**交付组合。** 与[统一单稿交付](#p1-unified-delivery-tool-contract)和 [17](#new-prose-parameters) 相同。内部试写只传 `draft`。只交稿填 `deliver` 及 `false`，省略 `after_answer`。可合法等待、确需当场决定时用 `deliver`、`true` 和答后安排。作者只要比较就先交稿。已有原件需发题时按 23 办理，明确采用或舍弃已有原件按 27 办理。新稿不继承旧稿授权。

<a id="append-prose-options"></a>

#### 20.2.2 写前可用底稿与动态选项

**先能指到某一版，再提供该版的续写。** 复用[写前核位](#prewriting-position-policy)，增加末尾原文及版本要求。应用按作品、会话、运行、当前委托与合法来源解析，不靠作者语句、章名、最近阅读、唯一可选项或最新版本猜选。章位相同仍可有多稿。只有与作者选择或既有明确操作一致、精确到版本、末尾已读且继续有效时才可省 `target_ref`。只有一个合格版本却未选定，仍需选这一个。无底稿可续时不给新写分支。可独立进行的原样交付、补正与查证仍可供给。

| 对象 | 交给模型之前须具备的依据 | 交稿及将来采用的范围 |
|---|---|---|
| 已有正式章 | 作者最新输入后按 07 取得同版有效末页和最后可用原文，复核真实章位及必要定点依据。多场保留顺序及空位 | 交一份章末追加稿，只含要接上的新增内容及接法。采用才把它接到最后一个有正文的场。后方空场不填，不建新章 |
| 未入书的拟建新章或原空章首稿 | 25 读准所指单份正文的这一版结尾，原件可完整恢复，原位置、依据和继续修订资格有效 | 沿原稿交完整派生版，保留原拟建或原空对象。只有稿件实际拟建本章且允许改题才可同时改章名 |
| 未入书的追加稿 | 25 核定所指追加稿本身的末尾及其所依正式章版本。需要核对正式章原文时另读 07 | 原追加部分和新增内容合成一份新的追加稿。采用新稿只将合并后的追加部分接到原章一次。旧追加稿已经采用时先查当前正式原文 |
| 未入书的单正文整章替换稿 | 25 核所选完整可恢复版本的末尾及原来允许替换的范围 | 新版本仍为原范围的替换稿。不能把后续文字单独追加到旧正式章 |
| 作者已提交的手改版或指定较早稿 | 25 或等价的实际原件供给能核到所指版本及末尾，允许派生。仅在明确授权范围内用实际发出的手改 | 保留选中版本的文字和题名，再加新文字。按该稿原范围交付并保留真实版本关系。不能回退到未手改的原文或顺带混入其他稿 |
| 同一委托内的内部稿 | 当前作品、会话、运行与委托可核，能准确重现这一版及其结尾，按 25 取得实际末尾。仅有试写成功引用不能冒充读到了正文 | 继续写时用该稿为底稿，继承原生效范围。需要交给作者时，最后一次续写即可交稿。原样交付 18A 的内部结果用 `draft_ref`，无需为原样交付另读或重抄 |

- 原件须能完整恢复，主创读到真实结尾即可取得相应的末尾资格。无需为追加强制读全章。若仅有目录、摘要、历史设计、搜索片段或缺页，指向可用的 07、25 或相应的续读 `cursor`。07 仍按[定稿](#L1842-L1868)办理。实际末尾与版本查阅沿[25B 定稿](#read-delivery-parameters)。普通阅读不选稿，取材不切换目标。必要的结构证据不足时查 05。原 `for_operation=revise_prose` 在 05 只表示沿稿定位，保留既有使用语义，不能凭此推出具体修改权限。
- [已有单稿范围](../../../apps/novel_domain/lib/novel_domain/prose_candidate.ex#L40-L65)外的局部改动清单、排版预览、不可还原的多场修改，不能拿最后一项当正文末尾。只读、已处置、仅限选区或只剩来源线索时不提供该稿续写。作者明确要求保留旧稿的写法仍可依法查阅。换会话时重新核对读写资格，保留原来源，未发送的手改不进入模型。改原文再加结尾交 18B，整稿重写交 18C，只调分段交 18D，指定逐字登记交 26。已有原件继续讨论不产生正式效果。
- 选项使用本次实际可复用的引用，标签只放必要的卷章、稿次、手改或内部状态、短末句和操作范围。末句只从实际已供给内容逐字取得。同章同末句的两稿仍须可区分。查证后仍有实质歧义才请作者选择。合法换稿须重新核对，不能用新建、切换章节或改题掩盖错投。
- **接法定稿。** 常规省略 `join` 等同 `paragraph`。无边界换行时按现正式追加惯例补一个段间分隔（两个 LF）。原末尾或新增开头已有换行时照原样拼接，不叠加分隔。需要紧接上一句或同段继续才用 `inline`，不添加字符。原末尾有换行就不能借续写删掉它，不提供同段选项。显式同段与新增开头换行冲突时说明问题，不擅自去掉字符。稿内换行、末尾空格和字句原样保留。分隔由应用在正确边界只处理一次，交付预览、复用和采用一致。仅在预览和事务都能支持时开放同段选项。现行生产仅对正式追加固定补两个 LF，不能宣称已有同段接写。
- **材料。** 末页读取证明该版末尾可操作，未必说明使用了其中哪些文学信息。实际作为本次取材的前文、人物处境、作者要求或刻意保留的悬念照[取材规则](#L971-L973)选择。只为定位读取的不列。原件自身及其仍有效的历史依据由应用[按来源保留](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L219-L238)，不重报整套旧材料，旧决定不能冒充当前有效选择。04 引用只在该版确能沿用且允许时列出，已有设计不得静默覆盖。
- **题文同稿。** 只对合格拟建新章稿提供 `chapter_title`，主创只在需要同时改题时填写。题名调整与追加内容一次成稿，一项不成立即不暗交半份。只改拟建题名走 18B，正式改名走 19，不根据文字猜授权。复用前稿和新增内容的正式生效范围分别列明。
- **原样交付与补正。** 只有合格内部续稿才能走 18A 的原样交付。其他内部成果按原业务入口办理。补正沿[既有约定](#ordinary-prose-delivery)只在完整正文已收、交付确未发生、原版本和实际依据可核时给出。可补遗漏用途、错误交付选项、完整的本次取材选择或有独立证据的同一底稿引用。补原引用只能选原版，不能换稿、改题或改接法。允许合并和连续补正，沿最新有效回执，不重复传原调用或正文。目标变更先查证。

**追加到操作方法后的原文。** 先按是否已选定精确版本选一句，再按实际可用的范围给针对性说明。多种范围并列时用混合说明，具体效果随每个选项提供。接法、改题、试写及复用说明仅在相应条件成立时追加。

| 条件 | 实发原文 |
|---|---|
| 已选且已读该版末尾 | 本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉 |
| 未选 | 只选作者要接的那一版。章号相同也可能是不同稿，不能默认选最新稿。 |
| 需要其他版本时 | 要接的版本不在这里，先核原件。不要为了交稿改选别的版本。 |
| 正式章 | 续正式章时只交章末新增部分。原章保留，采用后才会接上去。 |
| 未入书整份稿，含手改 | 续未入书稿时，沿所选原稿或作者已提交的手改版形成新版本，不另建一章。 |
| 追加稿 | 续已有追加稿时，只写这份追加稿之后的新文字。交出的新版本包含此前的追加内容，采用一份即可。 |
| 内部稿 | 续内部稿时，沿本次读到的那一版继续。 |
| 多种底稿并列 | 按各选项标明的底稿和交付范围选择。选手改版会保留这次手改。只读参考稿不能作为续写目标。 |
| 只允许按段接 | 本次只支持另起一段。若必须紧接原句，不要擅自断段。 |
| 有改拟建章名资格 | 只有选中的稿件本身拟建新章，且本次还要改章名时，才一起给新章名。 |
| 试写与交付都能办 | 给作者看可直接交稿。只供自己推敲时选内部试写。 |
| 另有原样交付 | 原样交出已有内部续稿用 draft_ref，不要重新提交正文。 |
| 另有补正 | 只补上次未交稿调用中列出的问题，不重传新增正文。 |

只开放原样交付时用“本次只可原样交出已列出的内部续稿。核实所接版本和交付范围，不重传正文，不再加字。” 只开放补正时用“本次只可补正尚未交稿的续写。照回执补指定字段，不换底稿，不重传正文。” 两种并列且无新续写时合用“原样交出已有内部续稿用 draft_ref，不要重新提交正文。只补上次未交稿调用中列出的问题，不重传新增正文。” 这三种专用说明的结尾均为“按回执核实试写、交稿和确认状态。未有正式写入回执不能说已入书。结果不明先回查，不重复提交。”

**动态替换字段原文。** 只发回执允许的补项，不开放确认时固定 `false`，省去答后字段。

| 条件 | 实发原文 |
|---|---|
| 没有额外可选材料 | 本次没有可另选的材料，填 []。缺少会影响续写的原文或取舍时先查证。 |
| 原样交付，有新增依据可选 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交付，无新增依据可选 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 只可交稿 | 本次只可交给作者，填 deliver。 |
| 只可内部试写 | 本次只供内部试写，填 draft。尚未交给作者。 |
| 只可交稿供阅读 | 本次交稿只能填 false，不传 after_answer。 |
| 补用途，两种均可用 | 补 purpose。内部试写填 draft，不传确认字段。交给作者填 deliver，并按本次可用选项说明是否随稿确认。 |
| 补交付选择，两种均可用 | 只补交稿选择。只交稿填 false，随稿确认填 true 并给出 after_answer。 |
| 补答后安排 | 已选随稿确认，仍要确认时给出 after_answer。改为只交稿就填 request_confirmation=false，省略 after_answer。 |
| 补材料 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |
| 补回原底稿 | 只允许补回原来那一版，不能换稿。可补底稿（数据）〈原引用〉 |

<a id="append-prose-feedback"></a>

#### 20.2.3 实际结果与恢复提示原文

**已形成稿件。** 按真实对象选第一表前四行之一，确实改题再加最后一行。选择手改或内部稿时，〈版本〉写明原件、具体稿次与“作者已提交的手改版”或“内部试稿”。纯正式章按真实章名和章序显示。随后从第二表选一项。不回显整份原文，不声称模型核对过未读部分。

| 实际对象 | 结果范围原文 |
|---|---|
| 正式章 | 〈章〉末尾的追加稿。仅含新增内容，原章未改。 |
| 拟建章或首稿 | 沿〈版本〉接写，已保留这版原文。新版本仍写到〈原位置〉。 |
| 原追加稿 | 沿〈版本〉继续接写，新版含此前追加内容和本次续文。采用新版时只追加一次。 |
| 原单份替换稿 | 沿〈版本〉接写，新版仍是对〈范围〉的替换稿。 |
| 同时改了拟建章名 | 本稿拟用章名已从《〈原名〉》改为《〈新名〉》。 |

| 本次效果 | 状态原文 |
|---|---|
| 内部试写 | 已内部试写，未交稿、未发题、未入书。可用 draft_ref 读回或原样交出。 |
| 只交稿 | 已交稿，作者可读。未发确认题，未入书。 |
| 已交稿且等待 | 已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交稿但未成题 | 已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 已登记，是否等待待核 | 已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 发题结果未知 | 已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |

**动笔前或执行未成立。** 在读口结果或当前可用能力说明中只给实际缺口，能用续页直接承接就只给续页路径。申请续写后已确定失败的，前置“未交稿。”或“未形成内部稿，未交稿。”未执行的前置“未执行。” 只有可补正时改用专用整句，不暗示已经发题或已写入。下表的读口名称只有本次确能办理时才出现，否则仅说明真实缺口。禁止泄露越界引用。

| 条件 | 提示原文 |
|---|---|
| 缺正式章末尾 | 请用 read_chapter 读到〈章〉这一版的正文末尾。目录、章纲或其他章不能代替。 |
| 缺稿件末尾 | 请用 read_delivery 读到〈版本〉的结尾。不要拿正式章或其他稿代替。 |
| 已有续页 | 还没读到〈版本〉的结尾。用〈读口〉的 cursor 传回〈续读标记〉，继续读同一版。 |
| 底稿多解 | 〈可辨差别〉。先核对作者指的是哪一版，不默认选最新稿。 |
| 没有原文 | 〈位置〉没有可接的正文。要首次写正文时，先核实该位置的起稿条件。 |
| 已选目标不符 | 已选的是〈原目标〉，本次指向〈另一目标〉。请核对委托和原件，不自动换稿。 |
| 底稿或位置已变 | 〈版本或位置变化〉。先重读指定版本和实际结尾，不能把原续文自动接到新版。 |
| 未取得资格 | 〈版本〉目前只可用于〈允许范围〉。〈所缺依据或限制〉不能当成完整正文续写。 |
| 仅限选区 | 本次只允许改选中的文字，不能向稿末另加内容。 |
| 不合资格的改题 | 这份稿不能随文改章名。请核对题名归属，不能只交一半。 |
| 缺新增正文 | 请只提交要接在原文之后的新增正文。单独改题或只调分段用相应操作。 |
| 接法冲突 | 〈换行或接法限制〉。不能借续写删掉原文里的换行。请核对末尾和新增文字。 |
| 依据或设计失效 | 〈引用及原因〉。先核对当前材料或同章工作设计，不能删去真实依据来通过。 |
| 复用不成立 | 〈引用〉无法复用。〈原因〉先查原调用与回执，不换成最近一稿。 |
| 同批结果尚未取得 | 先收到〈所需结果〉的实际回执，再使用其中可用的引用。 |
| 其他参数不符 | 请按本次声明修正〈字段及原因〉。数组下标从零开始。 |

| 其他情况 | 独立反馈原文 |
|---|---|
| 允许补正 | 未交稿、未发题、未入书。〈问题〉用 correction_of 引用本回执，只补〈字段和选项〉，不要重传新增正文。 |
| 已有交付回执 | 本次没有再次交稿。沿原交付记录核对底稿、稿件和处置状态。 |
| 结果未知 | 本次续写结果待核。先回查原调用和交付记录，查明前不重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 只读 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |

**结构化结果。** 沿 [17 结果约定](#new-prose-feedback)复用现有七字段，`data.content.summary` 给实际摘要。按需给原位置、实际底稿及手改来源、已形成稿件的范围、接法和真实题名变化。可读的派生稿保留真实 `revision_of` 与来源版本，来源及取材的读回由 25 承接，继承材料与新取材分开。引用仅按此刻合法用途返回。内部稿只给 `draft_ref`，交付才给 `artifact_ref`，成题才给 `question_ref`、登记状态和答后安排，进入等待才给等待事实。补正有 `correction_ref` 和可修项。已知本次未正式写入可带 `production_write_performed=false`。外层 `ok` 与 `retryable` 不证明写入、已完成或允许再交。完全断线时没有回执，沿 08、25 和实际问答处置记录核查，不能用未知填成失败。

**应用核验。** 交稿和将来采用前复核真实对象、作用域、原版本、来源、取材、位置与对应权限。正式章原文或允许范围变化后，旧稿不可自动套用。内部试稿、失败输入、原始交付、手改与正式章分别处理。原件不动，新增内容及应用负责的连接字符可单独对照。正式章有多场时只涉及最后有正文的场，既有文字、空场、其他场和相邻章节不动。沿原稿继续时先核原写入范围，再核派生版前缀完整，不能把追加稿当成整章替换或同时使用两次。交付、阅读、手改、确认和入书走同一实际原件，实施及验收见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#append-prose-review)。

<a id="revise-prose"></a>

### 20.3 18B 局部修订 · `revise_prose`（2026-12-28 作者整体定稿）

**已有设计。** 沿[第五组职责](#prose-tool-scope)、[同稿交付](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revision-delivery)、[正文范围和换行](../domain/21-novel-object-model.md#L103-L115)、[选区外发现问题](VS-04-adoption-boundary-contract-pack.md#L210-L216)、[18A 末尾续写](#append-prose)。同一份稿可以改一处或多处，原稿、作者手改和范围外文字保留。作者决定保留什么和往哪里走，主创依据已读到的内容判断局部影响，应用核实对象、数据和执行效果。

**当前实现。** 现行 `propose_prose` 按[正式章、交付稿、内部稿、改题与作者选区](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L60)分支，普通局部改动须[逐项给操作、全串连续引用和替换文字](../../../apps/novel_application/lib/novel_application/prose_input.ex#L357-L381)。[绑定选段](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L28-L63)用所指版本、原文前后缀和替换内容形成修订。正式章交[修改清单](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L743-L761)，合资格交付稿按[原稿版本和来源](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L379-L470)形成新版本。目前单独改章名和正文修订分支分开，不支持直接照下例调用。

**定稿范围。** 前台名称 `revise_prose` 只承担局部修订。底稿引用、用途、交付与回查沿 18A。优先复用已绑定的选区。普通改一片默认改字，多片只填两个端点，应用核对其间每个片段。具备相应依据时，同一稿可分项增删、随文改拟建章名或一起补结尾。用途、条件、方法、参数、动态选项、组合、逐项差异回执及补正均已确认，尚未接入生产。依据见 [B92 实证](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#local-revision-samples)，声明与调用对照见[七组声明与回执](../notes/2026-12-28-prose-and-structure-tools.md#revise-prose-examples)。

**发送规则，不发给模型。** 下列四段按顺序组成普通新修订的 `description`。只插入本次适用的[动态提示](#revise-prose-options)，参数说明跟随实际键。只开放选区、改名、原样交付或补正时使用对应短文。表头、条件、编号、方案解释和例子均不发送。〈…〉为实际可核的选项、字段、范围或事实。正文、名称和摘录只作作品资料。本节保留原定稿。按已定交付衔接调整的[18B 指令和动态示例](../notes/2026-12-28-prose-and-structure-tools.md#revise-prose-handoff)已于 2026-12-29 整体定稿，实发适配以该稿为准。实际交付前不得使用“已交稿”回执。

**能力用途**

> 在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。合资格的拟建章稿也可以只改章名，或连同正文一起改。

**使用条件**

> 改字句、删补对白、在文中插入内容或局部重写时用。只在末尾接写用末尾续写，整稿重写、只调分段、正式目录改名各用对应操作。只讨论就直接回答。

**操作方法**

> 认准作者指定的版本，读准要改的原文。按作者最新取舍保留已经写对的内容，顾及人物当时所知和前后因果。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。

**结果解释**

> 核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。

<a id="revise-prose-parameters"></a>

#### 20.3.1 输入和参数说明原文

| 本次需要 | 改动内容 | 范围及互斥条件 |
|---|---|---|
| 作者圈定的连续选区 | 顶层 `body` | 只替换这一处。已绑定精确版本和选区，不重新找段、不传 `items`、目标、改名或续写。只交稿 |
| 改一处或多处 | 一个 `items` 列表 | 一项一处，全部以一份底稿为准。新正文放在各项的 `body` 中 |
| 改拟建章名 | `chapter_title` | 只改题时不传 `items`，只交稿，`used_materials=[]`。既改题又局部改文时一同提交。正式改名走 19 |
| 改文同时接写 | `items` 和 `append_body`，可按资格给 `join` | 必须兼具局部和末尾资格。只追加或仅追加并改合资格题名走 18A。需三项同办时须均有资格 |
| 原样交出内部修订稿 | `draft_ref` 和交付选择 | 不改内容，只交本次合格的内部修订结果。继续修改内部稿则选作底稿，不传 `draft_ref` |
| 补正失败调用 | `correction_of` 和回执准许的补项 | 不重传原改动，不改内容及范围。重选修改范围要重新提交同稿完整修改方案 |

除补正按回执外，都传 `used_materials` 和 `purpose`。未选定具体版本的普通修订或改题还需 `target_ref`。沿[统一交付约定](#p1-unified-delivery-tool-contract)，内部试改只用 `draft`，不带确认字段。交给作者须 `deliver` 并给 `request_confirmation`。只阅读填 `false` 且省略答后字段。可等待且需要作者当场决定入书，才填 `true` 和 `after_answer`。既有原件发题走 23，已有明确授权的处置走 27，合法逐字登记走 26。

| 参数 | 条件与类型 | 拟发送说明原文 |
|---|---|---|
| `target_ref` | 未绑定时必填，当次可用版本枚举 | 只选一个本次可改的底稿引用。核对章名、稿次、手改和允许范围。可选底稿（数据）〈版本〉 |
| `body` | 仅严格选区，必填字符串。允许删空选区时 | 只写选区替换后的全部文字，保留所需换行。作者明确要删掉整个选区时，才填空字符串。 |
| `body` | 严格选区不允许删空时，替换上句 | 只写选区替换后的全部文字，保留所需换行。此处不能整段删除。 |
| `items` | 普通正文修改使用的非空数组 | 每项对应同一版的一处修改，位置都按改前原文选择。相邻内容一起改可以合成一项。不同场或不连续处分别列项，范围不要重叠。 |
| `items[].ref` | 必填，当前底稿可用的片段引用 | 从已读原文中原样选一个引用。改一处选该片段，改连续范围选起点，插入时选紧邻的原文。 |
| `items[].end_ref` | 只用于多片连续替换，含末片 | 只在连续改多片时选最后一片，包含它和中间所有文字及换行。单片省略。不能跨过未读、保留或换场的部分。 |
| `items[].operation` | 默认 `replace_text`。其他操作必须明示，按资格追加下表的选项说明 | 只换一个文字片段通常省略。只选本次允许的操作。 |
| `items[].body` | 每项必填，允许插入时 | 替换时写所选范围改后的完整内容，保留其中不想改的字句。插入时只写新增内容，带上实际需要的换行。 |
| `chapter_title` | 可选非空文本，限该稿实际拟建的章 | 只在本次要改拟建章名时填写新章名。只改正文就省略。不能借改名换章。 |
| `append_body` | 已读真实末尾，有局部改动时可用的非空文本 | 只有同一稿还有局部修改时才填写末尾新增的正文。不重抄结尾，也不要在修改项里再加一次。 |
| `join` | 仅有 `append_body` 且两种接法可用时提供 | 通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。 |
| `used_materials` | 不重复的本次材料短引用数组 | 只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）〈材料〉 |
| `purpose` | 依真实能力提供 `draft`、`deliver` | deliver 交给作者。draft 只在内部试改，不传确认或答后字段。作者要看改稿时用 deliver。 |
| `request_confirmation` | 交稿时必填布尔值 | false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 随稿确认时必填 `continue` 或 `finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 原样交出内部修订稿的引用 | 原样交出这一版内部修订稿，不重传修改内容。要继续改它，先读对应范围并选作底稿。可原样交出（数据）〈内部稿〉 |
| `correction_of` | 本次可补正的失败回执引用 | 选失败回执给出的 correction_ref，只补回执指定的字段。不能换底稿、改范围或改正文。可补正项（数据）〈可补项〉 |

| 当次操作 | 范围 | 追加在操作参数后的说明原文 |
|---|---|---|
| `replace_text` | 单个 `t` 文字片段，非空，无换行，可省略操作名 | replace_text 只替换一个文字片段，不引入换行。 |
| `replace_range` | 同一来源内一段连续范围，可以是一片。显式修改分隔或删除至空时必选 | replace_range 明确替换整段范围，跨片、删空或改变换行时用。要改变原有换行，须将它选入范围。 |
| `insert_before` | 已核位置，插在锚点前面，不传 `end_ref` | insert_before 把新文字插在所选片段之前，保留原片段。 |
| `insert_after` | 已核位置，插在锚点后面，不传 `end_ref` | insert_after 把新文字插在所选片段之后，保留原片段。 |

仅有普通单片改字时省去 `operation` 与 `end_ref`。不把缺失文字、空白占位或缺失字段推断成删除。单项替换采用与原文相同的短引用体系。替换单片的一部分时，提交这片改后的完整文字。应用确保片外不动，片内是否保留了指定字句由主创对照核实。严格选区即使只覆盖其中几个字，也只交被选文字的替换内容，应用负责两侧原文。

<a id="revise-prose-options"></a>

#### 20.3.2 动态可选项与底稿资格

**先核所选版本和真正可改的范围。** Application 在本次请求中把目标、可用片段、操作、可改章名、末尾与交付资格配在同一版上。只在能力可履行时提供相关字段，不向模型开放作品、会话、版本哈希、字节坐标、原文副本、场内部编号和技术模式的填写入口。主创判断意图，不加语义解析或额外判断轮。新稿出现后，旧引用不自动转到新版。

| 本次底稿 | 写之前的真实依据 | 修订后交付范围 |
|---|---|---|
| 已绑定严格选区 | 当前合法选段和同版所选原文已实际给出。即使跨多个返回片段，也按作者这一个连续选区处理 | 只交选区改后的内容。应用原样补回两端，按原稿范围保留派生关系。仅限选区的委托不能改名、向稿末追加或修改其他段 |
| 正式章 | 按 07 在作者最新发言后取得同版目标原文。只需读全要改的区间。涉及非线性位置仍按 05 所需依据核实 | 交有前后对照的局部修改稿。采用前原章不变，采用时只改所选真实场中的合法范围，其他场和空位不动。当前只交稿 |
| 未入书的单份正文、较早版本或已提交手改版 | 按 25 取得指定版本和相关完整片段。只改拟建章名时取得实际原件页及改名资格即可。不能拿正式章代替 | 应用在所指版本上形成一份派生稿。保留原件和仍有效的手改。拟建章仍写到原位置，原空章沿用原对象，单份替换稿仍限原范围 |
| 未采用的追加稿 | 读追加稿自己的原件和可改段，复核所依正式章版本 | 交修订后的整份追加内容。不能修改前面正式原文，采用新版只追加一次 |
| 同一委托的内部稿 | 实际可恢复，按 25 读到这一版要改的部分。仅有试写引用不能代表已读 | 沿原作用范围继续试改或交出修改结果，不用从头再写。已有 18B 结果原样交出时只引用内部稿 |
| 只有局部修改清单、排版预览或历史线索 | 可看差异。只有按原底稿版本确实还原、呈现并核实了允许继续修改的范围，才给对应选项 | 不能把 before、after 或历史片段当成可编辑全文。不能还原时明确缺口，不跳到另一稿或当前正式章去改 |

**直接发送的专用短文。**

- 已绑定选区，替换普通四段。按顺序发送“按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。”和“只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）〈选区〉”及普通结果解释。只有允许删除且保留有效正文时，才提示空字符串。
- 只可改题时，发送“本次只可改这份稿所拟建的章名。原正文和取材不动。要改正文先读准相应原文。”及“只交拟用的新章名，used_materials 填 []。章名不能改变位置，正式章改名走目录提案。”。以实际绑定或选择提示说明底稿，末尾沿用普通结果解释。
- 只原样交内部修订稿时发送“本次只可原样交出已列出的内部修订稿。保留原底稿和已做的修改，不重新提交正文或修改项。” 只补正时发送“本次只可补正未交出的原调用。按回执补指定字段，不换稿，不重传修改内容。” 两者并存且无新修改时发送“原样交出已经试改好的稿时用 draft_ref，不重提修改项。补正时按失败回执只补指定字段，不换稿，不改动已收下的修订内容。” 这三种短文均以“核对回执中的版本、交付和确认状态。交付不等于入书。结果不明先查记录。”结束。

**普通修订的条件原文。** 按下列顺序取本次适用的句子，接在操作方法后。版本已定和可选互斥。多个范围并列时只发混合说明，效果分别放入选项。已供给的原文不重复整份发送。可改范围以原文旁的同版引用为准，只补必要的短提示。

| 条件 | 发送原文 |
|---|---|
| 精确绑定到这一版 | 本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉 |
| 未绑定 | 从可改版本中选作者指定的那一版。参考稿只供取材，不默认选最新稿。 |
| 所指版本可能未列出 | 要改的版本或范围未列出，先核对原件或补读缺少的部分，不改投其他稿。 |
| 正式章 | 修改正式章时交出同一份局部修改稿，采用前原章保持不变。 |
| 可读的完整交付稿及手改 | 沿所选原件或作者已提交的手改版交出一个新版本，不另起一稿。 |
| 追加稿 | 这是尚未采用的追加稿，只改这份追加内容。采用新版时只追加一次。 |
| 内部稿 | 沿本次实际读过的内部稿修改，保留原来已做的修改。 |
| 多类底稿同时可选 | 每版只用自己名下的引用和操作。先看清交付范围，不要合并不同稿的修改。 |
| 有多处可改 | 每次只改一版。用同一版的原文引用，一次列齐相关修改。分开的地方分项写，不能把中间要保留的文字圈进来。 |
| 原文引用 | 引用指本次给出的原文片段。缺引用、只读到一部分或跨场时，不要猜编号。可改范围（数据）〈底稿及可改范围〉 |
| 只有普通单片替换 | 本次只允许改已列出的单个文字片段。每项只填 ref 和 body。 |
| 可在原文中插入 | 要插入的地方不在可选范围内，先核对相邻原文，不用相似句代替。 |
| 可改拟建章名 | 要一起改这份稿拟建的章名时带上 chapter_title。只改题名就省略 items，used_materials 填 []。 |
| 可局部改文并补结尾 | 还要在这一版末尾接写时，读到末尾后随本稿一起交。只接不改用末尾续写。 |
| 同时接写但只支持另起一段 | 本次末尾只支持另起一段。必须紧接原句时不要擅自断段。 |
| 可试改或交付 | 只给作者看一版就直接交稿。只有自己还要推敲时才内部试改。 |
| 另有原样交付 | 原样交出已经试改好的稿时用 draft_ref，不重提修改项。 |
| 另有补正 | 补正时按失败回执只补指定字段，不换稿，不改动已收下的修订内容。 |

**字段替换原文。** 单片仅改文字、只允许替换及允许插入三种说明按实际选项择一。替换范围的删除提示仅在能选 `replace_range` 时出现。

| 条件 | 发送原文 |
|---|---|
| 单片文字 | 填写这一片改后的完整文字，保留未改字句，不带换行。 |
| 可改范围，无插入 | 写所选范围改后的完整内容，保留其中不想改的字句。 |
| 可删除，补充说明 | 明确删除所选范围时用 replace_range 并填空字符串。不要用空格占位。 |
| 不可删除，补充说明 | 本次不能将所选内容删空。 |
| 只改拟建章名 | 只改拟建章名时填 []，沿用原稿依据。 |
| 无可另选的材料 | 本次没有可另选的材料，填 []。缺少会影响改稿的原文或取舍时先查证。 |
| 原样复用且有补充材料 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样复用且无补充材料 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 只可交稿 | 本次只可交给作者，填 deliver。 |
| 只可内部试改 | 本次只供内部试改，填 draft。尚未交给作者。 |
| 只交稿供读 | 本次交稿只能填 false，不传 after_answer。 |
| 缺用途 | 补 purpose。内部试改填 draft，不传确认字段。交给作者填 deliver，并按本次可用选项说明是否随稿确认。 |
| 仅补交稿选择 | 只补交稿选择。只交稿填 false，随稿确认填 true 并给出 after_answer。 |
| 仅补答后安排 | 已选随稿确认，仍要确认时给出 after_answer。改为只交稿就填 request_confirmation=false，省略 after_answer。 |
| 仅补材料 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |

**应用如何确定范围，不发送。**

1. **版本与权限。** 复用 [18A 版本选择](#append-prose-options)和[手改来源](VS-04-adoption-boundary-contract-pack.md#L236-L240)。只有明确绑定且实际提供了目标版本和可改范围时才可省去目标参数。只有一项可选仍需选择，除非本次早已确切绑定。目标标签带定位所需的章、稿次、原稿或已提交手改版、可改范围。跨会话原件可合法使用时重新核实，保留来源。临时稿、操作授权及未发出的手改不能串用。读取底稿和选择参考资料分别核验。 不新增语义解析、逐章检查或专门的定位调用。05 中的 `for_operation=revise_prose` 沿用原有的沿稿定位含义，不授权任何具体改动。选定位置不自动指定某版手改稿。新增、删除、改题和末尾续写都有独立的适用范围。
2. **单片和连续范围。** `ref` 原样复用实际给出的 `tN` 或真实换行 `bN`。一个引用默认仅一片。跨片须明示 `replace_range` 及包含末片的 `end_ref`。Application 按[当前实际文档顺序](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L127-L218)还原完整引用序列，逐片核验同一版本、同一真实场稿、顺序、完整供给及权限。范围内的原换行被显式纳入，替换内容须保留还需要的分隔。只给两端、缺中页时先补读。不能按编号推算、靠关键词找同文、隐式扩大或跨过合成的场间分隔。分开的位置各给一项，同章多场逐场分项。同一片内多处改动合并。涉及整份替换时须按 18C 核整版，不以多项局部操作规避范围。仅因底稿短、作者精确选区覆盖单片不自动认定为重写。严格选区由应用处理原文两端，不能让模型补抄前后缀。
3. **插入与删除。** 插入只提供实际可核的原文边界。只有一个紧邻片段和前后方向足以唯一确定位置时才开放，应用核对相邻原文、同版、同场与授权。插入项不替换锚点，按新文字原样插入，新增换行显式给出。不要把同一间隙作为两个独立插点。章末新增仍走 18A 的范围约定。选区外、合成场间或无法确定归属的位置不提供。局部删空须明确指向所选范围，不能清空整份正文或任一有正文的场。当前[正式章的普通文字项不能直接替换为空字符串](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L177-L194)，即使该场还有其他文字也会拒绝。整段删除已纳入本次定稿，须按[现有文档规则](../domain/21-novel-object-model.md#L103-L105)保留真实编辑效果和清空保护，未能落实前不提供该选项。单纯分段由 18D 办理。
4. **同稿一次交齐。** 所有项目均以同一原版为基线，核实全部修改后一次合成。重叠、重复、倒序、未知目标或不相容的范围明确指出项目和原因，不能只交其中一半。范围相邻但相互影响时合成一项。新增结尾须同时满足 18A 同版末尾要求。原最后一句也有修改时，先形成局部结果，再对这一版新末尾按 [18A 接法](#append-prose-options)一次衔接，不能重复添加或借此绕过原范围。只改拟建章名时不重传正文，保留原取材。题文同时变更保留同一交付和原效果。仅当修改稿可安全构造、应用展示清楚且能按同一版本履行时才给组合。禁止按条拆成交付、自动合稿、改投或升级成整体重写。
5. **实质变化和取材。** 逐项比较所指范围的原文字节和实际结果，题名及末尾分别核对。合法但相同的项目列为未变，不计入已改。其他合法变化同稿交出，全部无变化时不产生新稿。相同不代表作者意图已满足。原底稿真实来源和仍有效材料依[既有规则](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L219-L238)保留，主创只选择实际新增使用的依据。旧决定变化时核最新原话和已读材料。沿用原有工作设计不要求重交 04。局部修改不增加独立规划或强制审查步骤。
6. **复用与补正。** 继续改内部稿时选择已有底稿，原样交付与新修订互斥。只给真实可还原、仍有资格且确认未交付的失败调用补正引用，限回执明确允许的用途、确认组合和完整的本次取材选择。错误范围、目标变化、改正文或改题不靠补正换内容。原修改项完整可恢复才可省略它们。多项修订的参数补正需扩展现行仅完整正文的恢复能力。可试改的单份交付稿及内部稿可以在最后一次合法修改时交稿。正式章局部清单、绑定选区和只改题名保持只可交付。原调用经压缩仍须先取得配对原件。答复变化和正式写入分别核实。

<a id="revise-prose-feedback"></a>

#### 20.3.3 结果与恢复提示原文

**实际已形成稿件。** 选对应的对象句，必要时追加差异句，最后附真实状态一句。〈版本〉要能区分实际底稿、作者已提交手改版、追加稿、较早版和本次内部稿。只修改标题时不再复述正文。若授权只是选区，则在结果中标清实际选区。手改不是新章创建授权。

| 对象 | 范围原文 |
|---|---|
| 正式章 | 〈章〉局部修改稿，原章未改。 |
| 单份原稿或手改版 | 沿〈版本〉形成一份修订稿。原位置和未涉及的原文保留。 |
| 追加稿 | 沿〈版本〉修改了追加内容。采用新版时只追加修订后的这一份。 |
| 严格选区 | 仅替换〈版本〉的选区，选区外原文不变。 |
| 只改题名 | 〈版本〉的拟建章名从《〈旧题〉》改为《〈新题〉》，正文未改。 |

| 命中条件 | 差异原文 |
|---|---|
| 部分或多处改动 | 正文实际改动〈项〉。 |
| 同时改题 | 本稿拟用章名从《〈旧题〉》改为《〈新题〉》。 |
| 同时补结尾 | 已在同一稿末尾接入新增内容。 |
| 有相同项 | 〈项或题名〉与原稿相同，未改。请核对作者要求。 |
| 查看差异 | 〈项〉原文“〈原文〉”，改后“〈新文〉”。 |
| 长差异 | 〈项〉只显示部分差异。需要核实完整文字时读回这份新稿。 |

| 真实状态 | 状态原文 |
|---|---|
| 内部试改 | 已内部试改，未交稿、未发题、未入书。可用 draft_ref 读回或原样交出。 |
| 只交稿 | 已交稿，作者可读。未发确认题，未入书。 |
| 已交稿且等待 | 已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交稿但未成题 | 已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 已登记，是否等待待核 | 已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 发题结果未知 | 已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |

**缺口和拒绝。** 动笔前在现有查阅结果或能力说明里给真实恢复路径。没有对应读口时只讲所缺依据，不提示可用的假入口。下列动态句前，实际未交稿时加“未交稿。”，内部准备未成立时加“未形成内部稿。”，参数阶段未受理时加“未执行。”。一项不合法不拆交余项。优先反馈实际出错项，序号按模型所交列表从 1 起算，保留真实字段路径的零基下标。先前已成功、结果不明或交稿后未成题，都不能报作未交稿。

| 情况 | 提示原文 |
|---|---|
| 需正式原文 | 用 read_chapter 读取〈章及所缺范围〉的同版原文，不用目录或搜索片段代替。 |
| 需交付原件 | 用 read_delivery 读回〈稿件或手改版〉的相关原文，不拿正式章或其他版本代替。 |
| 需续读 | 还缺〈范围〉。用〈读口〉的 cursor 传回〈续读标记〉，补读同一版后再改。 |
| 无法确定版本 | 〈底稿差别〉。先查清作者选的是哪一版，不自动选择最新稿。 |
| 选区越界 | 本次只允许替换作者选中的内容。请只交选区的新文字，不能同时改题、改别处或补结尾。 |
| 版本失效 | 无法核实〈版本〉仍适用。请读回指定原件，核实范围后再改。不要套用其他版本的片段引用。 |
| 底稿不可改 | 〈所指对象〉只供〈可用范围〉。〈原因及可查原件〉。 |
| 非法片段或区间 | 第〈序号〉项的〈引用〉不适用。〈未读、缺片、顺序或边界原因〉。请按原版核对。 |
| 重叠 | 第〈甲〉项和第〈乙〉项重叠。请按同一版原文合并重叠改动，保留其余各项。 |
| 跨场 | 第〈序号〉项跨越真实场的边界。请按场拆成同一稿内的多项，不改场间分隔。 |
| 换行 | 第〈序号〉项涉及换行。确需一起改写时用 replace_range 并选全原范围。只调分段请用分段操作。 |
| 删除 | 第〈序号〉项不能按当前范围删除。〈具体限制〉不要填空格占位。 |
| 插入 | 第〈序号〉项的插入位置尚未核实。请核对〈相邻原文〉和所在场，不改用章末追加。 |
| 改题 | 〈版本〉不具备这次改名资格。请核实所指原稿和题名归属，未另交只改正文的稿。 |
| 末尾 | 还不能在〈版本〉末尾加字。〈缺末页、接法或范围原因〉。未另交只改前文的稿。 |
| 材料 | 〈材料及原因〉。先核对实际取材和当前取舍，不要删去真实来源来通过。 |
| 无法恢复 | 〈引用〉无法复用。〈原因〉先核原调用与回执，不换用其他稿件。 |
| 同批结果 | 先取得〈所需结果〉的实际回执，再使用其中可用的引用。 |
| 其他参数错误 | 请按本次声明修正〈字段及原因〉。数组下标从零开始。 |

| 单独返回 | 完整原文 |
|---|---|
| 全部相同 | 本次没有产生新稿。〈项目或题名〉与底稿相同。请核对作者要改的具体内容。 |
| 可以补正 | 未交稿、未发题、未入书。〈问题〉用 correction_of 引用本回执，只补〈字段和选项〉，不重传修改内容。 |
| 已交付 | 本次没有重复交稿。请沿原交付记录核对版本和处置结果。 |
| 结果未知 | 本次修订结果待核。先回查原调用和交付记录，查明前不重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 只读 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |

**回执与下一步。** 沿[原生结果](#new-prose-feedback)返回七字段，业务说明进 `data.content.summary`。提供实际底稿、交付范围、来源与同版修订关系。按本次实际需要提供 `changes` 的原项序号、可辨范围、真实差异或有标示的节选、未变项与可回读原件。应用从真实结果派生差异，不能只把模型输入原样回送当作比对结果。读回新稿前可以报告回执已证实的改动。只核一处不能声称全章一致，差异成立不代签人物动机、指代、时间或文学效果。作者只要稿时不另加检查报告。

内部稿用 `draft_ref`，实际交付用 `artifact_ref`。有修订来源时保留 `revision_of` 和手改版本。登记题后才有 `question_ref`，实际进入等待才返回等待状态。补正给 `correction_ref` 及错误字段。仅已核实未写入时给 `production_write_performed=false`。已有问题、授权、处置和断线恢复沿 [18A 的结果边界](#append-prose-feedback)，首选查 08 原调用与 25 交付记录。不能仅凭 `ok`、结束回复或重试标志推断作品已改。派生、预览、采用前核同版来源和允许范围，正式采用按原事务一次完成。新版本不承袭原稿的写入授权。

**实施差额。** [原应用选区](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L28-L63)、[片段修订](../../../apps/novel_domain/lib/novel_domain/prose_document.ex#L72-L102)、[原件身份和手改](../../../apps/novel_domain/lib/novel_domain/prose_candidate.ex#L40-L77)和[原补正](../../../apps/novel_application/lib/novel_application/prose_correction.ex#L9-L70)继续复用。首尾简写在 Application 还原，内部保留显式操作和准确源区间供原领域核验。新插入、正式局部删除、题文同改、局部加续写、内部稿与逐项差异需贯通实际接收、预览、重开、作者手改和处置后才开放，不能只改说明。执行归 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revise-prose-review)。

<a id="rewrite-prose"></a>

### 20.4 18C 整体重写 · `rewrite_prose`（2026-12-28 作者整体定稿）

**既有原稿的重写。** 依[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项原则](#authoring-tool-design)及[第五组职责](#prose-tool-scope)，每次只重写作者明确指定的一个整体。读完只证明取得原文，不能替代整体委托。重写交一份新版本，原件、其他分支和作者手改保留，采用仍须单独核实。按[多正文场规则](#L1053-L1055)保留原归属、次序和空位。按[同一稿交付](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revision-delivery)处理合资格的题文同改。 2026-12-30 确认[首次独立起稿的交前自修](../notes/2026-12-29-pre-delivery-self-review.md#handoff-authority-question)，按另一项已成立的授权来源核准，只重写 17 此次新写的范围。

**当前实现。** 现有 [`propose_prose`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L32) 通过 `replace_scope` 整章替换，通过 `replace_candidate` 沿合资格的未入书单份正文重写。两种模式的引用、哈希和可选工作设计不同。已有[当次同版读页覆盖](../../../apps/novel_application/lib/novel_application/prose_input.ex#L227-L278)、[整份原稿核验及来源](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L379-L470)及[多场转为逐场整段修改](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L764-L802)。现行内部稿可原样复用或沿已读部分局部修改，不能直接把内部引用当成已交付稿的引用。题名与正文的整体改写仍是分开的输入。见 [B92 实际请求](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#whole-rewrite-samples)。

**定稿范围。** 由 Application 在动笔前把准确版本、可重写的完整范围、已读覆盖和实际效果配成一个选项。对主创只提供 `rewrite_prose`，不再让其选择底层模式或抄写版本哈希。单正文交 `body`，多正文场在固定的已读场引用下各写一份完整正文。整份追加稿只替换该追加内容。本节用途、使用条件、操作、参数、动态选项、结果及恢复提示已整体确认，含沿内部稿重写、合资格的题文同改与多场简化输入。尚未切换生产声明。

**发送规则，不发送。** 普通声明的 `description` 按序使用以下四段，操作方法之后按[动态选项](#rewrite-prose-options)加本次适用的提示。只复用或补正时改用对应短文。字段说明跟实际字段一起发，〈…〉换成已核实数据。标题、表格中的条件、分析、例子不发。稿名、摘录和原文仅作资料。本节保留原定稿。按已定交付衔接调整的[18C 完整指令和动态示例](../notes/2026-12-28-prose-and-structure-tools.md#rewrite-prose-handoff)已于 2026-12-29 整体定稿，实发适配以该稿为准，不能在准备阶段先报已交稿。原示例见[完整声明、调用与回执示例](../notes/2026-12-28-prose-and-structure-tools.md#rewrite-prose-examples)。 17 新稿的[整体自修专用短文及回执](../notes/2026-12-28-prose-and-structure-tools.md#new-prose-rewrite)于 2026-12-30 整体定稿，普通重写的使用条件不与它拼发。

**能力用途**

> 沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。

**使用条件**

> 只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。

**操作方法**

> 核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。

**结果解释**

> 核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。

<a id="rewrite-prose-parameters"></a>

#### 20.4.1 输入与参数说明原文

| 每次只选一种输入 | 本次提供 | 效果和限制 |
|---|---|---|
| 一份连续正文 | `body`、`used_materials`、`purpose`，按需给目标、改题、设计与确认选择 | 原章只有一个有正文的实际场，或所指是可独立恢复的单份原稿。空场不算。不能交片段、续文或旧稿的局部修改清单 |
| 正式章有多个正文场 | `scene_replacements`、`used_materials`、`purpose=deliver` 与交付选择，按需给目标和设计 | 一次交齐所有有正文的真实场。无顶层 `body`，无内部试写、章名、增删场、调序或空位写入 |
| 原样交付 18C 内部结果 | `draft_ref`、`used_materials`、`purpose=deliver` 与交付选择 | 应用恢复同版、目标、题名和全文。不另传目标、正文、场、改名或设计 |
| 补正未交出的调用 | `correction_of` 加回执允许的全部补项 | 原内容完整且可恢复才开放。不得借此换版、换范围、改题或补写残稿 |

| 字段 | 类型及条件 | 发送原文 |
|---|---|---|
| `target_ref` | 未精确绑定时必填，枚举限本次合格版本 | 原样选一个本次可整体重写的底稿引用。核对章、版本、手改和将来采用的范围。可选底稿（数据）〈版本〉 |
| `body` | 单正文必填，非空文本 | 写出这一版重写后的全部正文，包含要保留的原句和所需换行。不交改动清单，不用“其余不变”代替原文，不夹带稿外说明。 |
| `body` | 如果底稿只是一份追加稿，替换上句 | 只写重写后的完整追加部分，包含仍要保留的新增文字。不要抄入已有正式正文。 |
| `scene_replacements` | 多正文场必填，键为实际提供的场引用，值为非空正文 | 依次填写列出的全部正文场。每项只填该场完整新正文，保留场内换行。不要填空场、复制场名或添加场间分隔符。 |
| `scene_replacements` 下每个键 | 按原场顺序列出，不让模型编造场号 | 〈本场位置〉的完整新正文。〈本场识别信息〉 |
| `chapter_title` | 仅拟建本章的合格底稿可选，非空文本 | 只在重写时一起改这份拟建章稿的章名。保留原名就省略，不能用标题换章。 |
| `used_materials` | 本次实际取材短引用数组，不重复 | 只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）〈材料〉 |
| `working_design_ref` | 可选，只在本次允许关联一份正式章的有效工作设计时提供 | 只选本次实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）〈设计〉 |
| `purpose` | 按资格给 `deliver` 或 `draft` | deliver 交给作者。draft 只在内部试写，不传确认或答后字段。作者说“重写一版给我看看”用 deliver。 |
| `request_confirmation` | 交付必填布尔值，内部试写不传 | false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 仅随稿确认时必填 `continue` 或 `finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 原样交出内部重写稿时必填，按实际回执枚举 | 选本次已试写成功的重写稿，按原版本和范围原样交出。还要重写时先读全这版再选作底稿。可原样交出（数据）〈内部稿〉 |
| `correction_of` | 仅补正时必填，按失败回执枚举 | 选失败回执给出的 correction_ref，只补列明的字段。不换底稿，不改题，不重传正文。可补正项（数据）〈可补项〉 |

沿[统一交付约定](#p1-unified-delivery-tool-contract)，内部试写只用 `draft`，交作者阅读用 `deliver` 与 `false`。本次可合法等待且确需当场决定是否入书时用 `deliver`、`true` 和答后安排。已交稿要发题沿 23 办理，明确处置原稿沿 27 核授权，不重写一份发题。题文同改一次交付，保留作者手改来源。

<a id="rewrite-prose-options"></a>

#### 20.4.2 写前资格、动态选项与约束

**三件事分别核实。** 主创先理解作者要求整体改变的对象，应用确保该底稿可用、完整且范围合法，交付后再按作者的实际决定办理。工具出现不证明作者要求整体替换。“通读整章，只改最后一句”“先说说是否该重写”“如果铺垫不足再讨论重写”均不直接交整稿。局部修订失败不能替代授权。作者只要求接写用 18A，改一场或多处、只改拟建章名用 18B，纯分段用 18D，目录改名用 19，要求原文逐字登记沿 26。重做指定版本保留派生关系。明确脱离原稿另起一份独立备选，位置仍合法才用 17。只把某章作为文学参考不指定重写目标。

| 版本及入口 | 写前应取得什么 | 交付内容及将来的实际效果 |
|---|---|---|
| 正式章，07 `read_chapter` | 作者本次输入后同版正文完整覆盖，确认实际目录位置、所有正文场和空位。必要位置依据按 05 核查 | 单正文场只替换原场。多场按每个原场提交，合成一份整章替换提案。原章直至正式采用才变 |
| 拟建新章稿、原空章或空场的首稿，25 `read_delivery` | 读全指定版本，实际原件、尚未采用状态、原拟写位置及底稿版本仍适用 | 产生该稿派生版，保留原来的新建或填充范围。只填原空场的稿不能升级为替换全章。只有该稿实际拟建这一章时才可一并改章名 |
| 未采用的追加稿，25 | 读全指定追加部分，应用核它所依赖的正式章。需要了解前文衔接时另读 07 | 交完整的新追加稿。若正式章为 A，旧追加为 B，本次只交 B′。采用新版本才在 A 后接入 B′ 一次。不能交 A+B′、追加旧稿和新版两次或改动 A |
| 未采用的整章替换稿，25 | 读全可独立恢复的实际替换稿，保留原章基线。不得以当前正式正文代替指定稿 | 交整份派生稿，原替换范围不变。原正式基线改变时先处理失效，不自动套用 |
| 指定旧稿或已提交手改，25 或同等实际原件 | 读全该版本及其来源。原稿、手改、参考稿分别核对。只有未发本机编辑或只读历史时不开放改写 | 主创保留作者指定的改动和文句，应用保存原件、实际手改及分支关系，按所选稿原范围交付。不能把另一版的内容自动合进来 |
| 内部单份试稿，25 | 同书、同会话、同运行和委托可恢复，真正要再写时已读全该版及最新有效依据 | 继续整写时按底稿处理。原样交出 18C 已完成的内部稿时只用 `draft_ref`，无需为交付重抄或重读。其他内部结果的原样交付仍归原工具 |
| 选区、清单、预览或失效稿 | 只授权选区时即便另读全章也不扩权。仅有差异、摘要、设计、搜索命中或旧稿号，均没有完整底稿 | 未能将同一版的实际内容、结构和资格完整还原并供给时不提供整体重写。特别是多场整章稿若只读到差异清单，不能当成单正文重写 |

**条件追加原文。** 首两项只发其一。范围不同的选项同时存在时发混合说明，每项标明原件、稿次、是否手改和将来采用的实际范围。其余按当次条件附加。可用引用必须在 07、25 或同等真实来源中已给出且能原样复用，不重抄版本或原稿。

| 条件 | 发送原文 |
|---|---|
| 已绑定精确版本 | 已选且已读全这一版，不传 target_ref。重写范围（数据）〈底稿〉 |
| 未绑定 | 只选作者指定的一版作为底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。 |
| 需要换版或补读时 | 要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。 |
| 正式章 | 这次重写指定章的全部正式正文。原章在采用前保持不变。 |
| 未入书的拟建或首稿 | 这次重写所选未入书稿，沿原位置和原范围交出新版本。不要把它当成正式章。 |
| 作者已提交的手改版 | 以作者已提交的手改版为底，保留仍有效的手改和指定原句，不退回手改前的版本。 |
| 追加稿 | 只重写这份追加稿的全部新增内容。不要带上前面的正式正文，也不要在旧追加稿后再接一份。 |
| 整章替换稿的派生版 | 这次重写的是尚未采用的整章替换稿。沿这版重写，仍只提议替换原来那一章。 |
| 内部稿 | 以本次已读全的内部稿为底，保留原目标和交付范围。 |
| 多个不同范围并列 | 先看清每个版本标明的范围。整份追加稿只含追加内容，不能据此替换整章。 |
| 单正文 | 这次只填一份 body。正文里可以转场，不用按段落或情节另外建场。 |
| 多正文场 | 这一章有多个实际正文场。按下列场逐一交齐，每场写完整。保留原场、次序和空位，不把全文放在一个场里。 |
| 可随稿改拟建章名 | 仅在作者还要一起改这份稿拟建的章名时才给新题。正式章名不在这里改。 |
| 沿用所选原稿的设计 | 底稿所带的工作设计随稿保留。不要重抄设计引用。 |
| 可试写可交付 | 作者要看稿可直接交稿。只供自己推敲时才内部试写。 |
| 另可原样交出 | 原样交出已经试写好的重写稿时用 draft_ref，不要再写一遍。 |
| 另可补正 | 仅补正未交出的原调用时用 correction_of，不重传正文。 |

只开放原样交付时用“本次只可原样交出已列出的内部重写稿。核对原底稿和范围，不重传正文或改题。” 只开放补正时用“本次只可补正尚未交出的重写稿。按回执补指定参数，不换底稿、不改内容、不重传正文。” 同时只开放这两项时用“原样交出已经试写好的重写稿时用 draft_ref，不要再写一遍。仅补正未交出的原调用时用 correction_of，不重传正文。” 三者都以“核对回执中的版本、交付和确认状态。交付不等于入书。结果不明先查记录。”收尾。

| 动态替换条件 | 字段说明原文 |
|---|---|
| 没有可新增材料 | 本次没有可另选的材料，填 []。缺少会影响重写的原文或取舍时先查证。 |
| 原样交出且可补充依据 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交出无新增材料可选 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 仅交付 | 本次只可交给作者，填 deliver。 |
| 仅试写 | 本次只供内部试写，填 draft。尚未交给作者。 |
| 只交稿供阅读 | 本次交稿只能填 false，不传 after_answer。 |
| 补用途且两者均可用 | 补 purpose。内部试写填 draft，不传确认字段。交给作者填 deliver，并按本次可用选项说明是否随稿确认。 |
| 补确认组合 | 只补交稿选择。只交稿填 false，随稿确认填 true 并给出 after_answer。 |
| 补答后安排 | 已选随稿确认，仍要确认时给出 after_answer。改为只交稿就填 request_confirmation=false，省略 after_answer。 |
| 补取材 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |

**应用责任，不发送。**

1. **按范围供给。** 复用现有运行、作品、会话、委托及允许操作。只有已明确绑定到精确稿件且本次完整可用才省略 `target_ref`。已有章位、唯一可选、刚读过或同名都不能代选版本。未绑定时可从已读合格稿中选一个。不同对象的字段按互斥分支配对，不能串用空位、改题、设计和试写资格。多个目标的形状不同时，单正文或多场说明放入对应选项，不能把两种互斥提示同时发作通用指令。跨会话按来源重新核实，不能沿用旧权限或内部稿。05 的 `for_operation=revise_prose` 只用于沿稿选位，不指定重写方式。不新增作者语义解析、独立定位工具或确认范围的固定问答。
2. **完整同版。** 只计本次实际可用、作者本次输入后符合范围的原文。应用按同一对象、版本和真实片段核从头到尾的连续覆盖。已读两端、中页缺失、旧版与新版拼页或同批还未回传的读取均不算。正式稿和交付稿各走本身读口。窗口压缩后缺失部分需恢复实际内容。保留已有效的部分，按现有游标机制补读。底稿不能完整提供时不交残稿、不把几次局部替换冒充整章，不引入新的分段写入工具。
3. **一个有正文的场和多个场。** 依 07 的 [`prose_sections`](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L87-L104) 判断。零个正文场没有重写底稿。文学转场和章设计的 `scene_plans` 不决定存储场数。多场将模型一侧的 `scene_replacements` 改成逐场固定键的对象，用本次已给出的短引用作键，标明真实顺序和可辨原文，每键仅填该场完整非空正文。不让主创另抄场次、内部编号或自行分场。缺场、多交场、重复、空白、错版一律不部分交付。按真实原序还原现有引用与正文数组，核对[每个场的原文归属](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L88-L125)，不依赖键书写顺序。原有空场、空位、顺序和实际身份不变。明确要求拆并、重排或删场须另核结构支持范围，不能把不相容的请求改写成单正文。
4. **保留与创作判断。** 应用保护原件、版本关系、未授权范围与真实结构。主创结合有效方向、人物在当时知道什么、前因和已写后果判断怎么重写。作者改向按新取舍处理，保留仍有效的手改和指定文字。整稿内要求原样留下的句段应实际写入新文并对照原件核实。存在明确的严格限制时先尊重范围。不能凭作者原话关键词、文字相似度、修改比例或已读全文推断许可、兑现或文学质量。后文存在已读到的冲突可具体提醒，不改其他章。
5. **材料与题名。** 版本和已读资格由应用记录，主创只选真实取材。执行沿[创作依据与撤回](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L219-L238)保留有效来源，分别显示继承与新选。正式整章实际沿用同章工作设计才可提供 `working_design_ref`。已有单稿派生沿原稿设计及版本，不重填该字段。仅修改拟建章名走 18B。正式章改名走 19。题文同改须同底稿、同一份交付，不能只办其中一项。改变拟用章名不更换位置，不把暂名锁成定名。
6. **接收与恢复。** 保留原文字句、空白与换行，不按标题或空行切场。不得用空串、占位词、缺失字段或代写的结尾填补不完整输入。完整交付未发生且可准确还原的失败调用，仅在目标、原文范围、版本和实际创作依据没变时给补正引用。只补回执指定用途、交稿组合或完整取材选择。缺正文、错场、换稿、改题等实质变化须重核，不借补正换内容。多场只有全套内容可复原才可按同一规则补元数据，现行完整单正文补正尚不等于已支持多场。沿最新有效回执合并补正，成功仅交稿一次。

<a id="rewrite-prose-feedback"></a>

#### 20.4.3 结果解释及回执原文

**已形成重写稿。** 第一表按真实效果选一句。〈版本〉标明实际稿次、作者已提交手改或内部稿，范围不混用。改题或整场与原文相同时追加相应一句。再加第二表本次状态。只发已核实的结果，不回显整章。只有核实正式效果后才可说已入书。

| 所指对象或变化 | 范围原文 |
|---|---|
| 正式章，单正文场 | 〈章〉整章重写稿。采用后替换该章全部正文，原章目前未改。 |
| 正式章，多正文场 | 〈章〉整章重写稿。已按原顺序交齐〈数量〉个有正文的场，保留空场和空位。整章一次决定，原章目前未改。 |
| 拟建或填空稿 | 沿〈版本〉重写了整份稿。仍拟〈原来的新建或填充效果〉，原件保留。 |
| 追加稿 | 沿〈版本〉重写了整份追加内容。采用新版时只追加新版一次，原章正文未改。 |
| 未采用的替换稿 | 沿〈版本〉重写了整份替换稿。采用后仍替换〈原章〉正文，原章目前未改。 |
| 同时改题 | 本稿拟用章名从《〈原名〉》改为《〈新名〉》。 |
| 有原样保留的场 | 〈场〉与底稿相同，未改。请核对作者的保留要求。 |

| 交付及确认 | 状态原文 |
|---|---|
| 内部试写 | 已内部试写，未交稿、未发题、未入书。可用 draft_ref 读回或原样交出。 |
| 只交稿 | 已交稿，作者可读。未发确认题，未入书。 |
| 已交稿且等待 | 已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交稿但未成题 | 已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 已登记，是否等待待核 | 已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 发题结果未知 | 已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |

**动笔前提示与失败反馈。** 原文未满足或没有权限时在现有读口或能力说明中指向实际可用的恢复路径。缺页且有真实游标时优先给出续页提示，没有游标就说明哪一版需要重读。提交后确认未执行、试写失败、交稿失败时，分别前置“未执行。”“未形成内部稿。”“未交稿。”。已交稿或交付结果未明时不能使用未交稿提示。

| 实际情况 | 提示原文 |
|---|---|
| 缺正式章 | 请用 read_chapter 读全〈章〉同一版的正式正文。章纲和摘要不能代替。 |
| 缺交付或内部原稿 | 请用 read_delivery 读全〈版本〉的原件。不要用同号正式章或别稿代替。 |
| 缺页 | 〈版本〉还缺〈实际缺口〉。用〈读口〉的 cursor 传回〈续读标记〉，先补读同一版。 |
| 版本混杂或失效 | 〈版本〉的完整原文已无法核实。〈缺失或变化〉请按指定版本重新核对，不拼接不同版本。 |
| 原件不明 | 〈稿件差别〉。先核清作者所指的底稿和重写范围，不默认选最新稿。 |
| 空章或空场 | 〈位置〉还没有可重写的正文。首次创作请按实际位置起稿。 |
| 严格选区或范围受限 | 本次只允许改〈范围〉，不能重写整个对象。请按原范围处理。 |
| 只读、已处置、预览或改动清单 | 〈对象〉目前只提供〈实有内容〉，不能据此整体重写。〈可用的查证路径〉 |
| 底稿不符 | 已选〈原版本〉，本次却指向〈另一版本〉。核实作者所指后再写，不自动改投。 |
| 追加稿错选范围 | 原稿只覆盖〈章〉的追加部分。不能用它替换整章。 |
| 单正文形状不符 | 请提交〈范围〉的完整非空 body，不拆成场，不交片段。 |
| 多场形状错误 | 〈章〉需要逐场交齐。〈缺少、多交、重复或空白的场〉。请按本次列出的各场交一份整章稿，不会先交一部分。 |
| 不允许多场试写 | 本次多场整章只能交稿。不能把多个原场合成单份内部稿。 |
| 改题不适用 | 〈版本〉不具备同时改章名的资格。请核对题名归属，未另交一份只改正文的稿。 |
| 取材或设计问题 | 〈引用及原因〉。先核对实际采用的材料和适用的设计，不要删除真实取材来通过。 |
| 无法恢复 | 〈引用〉无法复用。〈原因〉请回查原调用与回执，不换用其他稿。 |
| 同批调用 | 请先取得〈所需结果〉的实际回执，下一次再用其中可用的引用。 |
| 其他参数问题 | 请按本次声明修正〈字段和原因〉。数组下标从零开始。 |

| 单独返回 | 反馈原文 |
|---|---|
| 没有实际变化 | 本次没有产生新稿。所交正文与底稿相同，请核对还要改什么。 |
| 只有题名不同 | 正文与底稿相同。若只改拟建章名，请用局部修订。本次未交稿。 |
| 可补正 | 未交稿、未发题、未入书。〈问题〉用 correction_of 引用本回执，只补〈字段和选择〉，不重传正文。 |
| 已经交出 | 本次没有重复交稿。请沿原交付记录核对实际版本和处置状态。 |
| 结果未知 | 本次重写结果待核。先回查原调用和交付记录，查明前不重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 只读 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |

**结构化结果与应用责任。** 沿[既有七字段](#new-prose-feedback)，`data.content.summary` 报实际结果。提供真实底稿、原位置、重写的范围和将来的采用效果，必要时给逐场覆盖、未变场与题名变化。原稿派生保留真实 `revision_of`、手改来源与版本。只有生成内部稿才给 `draft_ref`，实际交付才给 `artifact_ref`。真实登记才有 `question_ref` 和答后安排，已在等待才报 `wait=awaiting_author`。确认未写入可给 `production_write_performed=false`。仅可补正时给 `correction_ref`、错误路径及可改字段。稿件交出后确认题建立失败时沿同一原件恢复。原调用、交付原件和处置记录分别沿 08、25 和统一问答查证，断线无回执不能推定失败。不能凭 `ok`、差异数量或字数变化认定已经完成作者的文学要求。

交稿与采用前分别核实当前底稿、结构、材料和实际权限。多场必须核同版全覆盖、场数、身份、次序、非空、空位保护及一次事务。内部即使沿现有全场修改清单执行，对主创、阅读器与作者问题也要说明整章替换。原稿和新版本可对照。作者选回较早版、明确改变方向或只要先看一版时照原意处理。沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#rewrite-prose-review)核实完整链路。

<a id="format-prose"></a>

### 20.5 18D 只调分段 · `format_prose`（2026-12-28 作者整体定稿）

**已定职责。** 按[第五组分工](#prose-tool-scope)、[四项工具设计原则](#authoring-tool-design)与[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)，主创决定阅读节奏，Application 保证只有选定换行发生变化。首版沿用已入书的正式章节及本次有依据的合法位置。只有分段意图才用 18D。没有独立的命名、改写、试写、整章正文上传或直接改书步骤。

**已有设计与生产实现。** 继承 [ADR-0029](../adr/ADR-0029-prose-formatting-plan-v3.md) 的模型提议与应用执行分工，执行形态以 [B90](../../../tasks/slices/B90-application-formatting-capability.md#排版的当前材料与事务)、[§6.2](#L450)、[领域 21](../domain/21-novel-object-model.md#L117-L121)及 [VS-04](VS-04-adoption-boundary-contract-pack.md#L588) 的现行契约为准。生产仍用 [`propose_prose` 的 `format_only`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L30)。[读章](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L87-L118)按需给出本页分隔位置。已有[读全判断](../../../apps/novel_application/lib/novel_application/prose_input.ex#L227-L278)、[所选位置供给核验及预览](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L721-L740)、[采用事务重算](../../../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L124-L133)。旧独立 Writer、排版资产与独立采纳入口不恢复。

**定稿范围。** 模型侧只提供 `format_prose`。用已核版本或单个 `target_ref` 替代手填章标识和哈希。保留[原换行计划](../../../apps/novel_application/lib/novel_application/prose_input.ex#L345-L356)的一处一个位置、一个目标值。当前位置显示实际换行数，可选编号随当次合法范围收窄，回执明确预览效果。与正文编辑分开供给，不在同一请求保留同效的旧模式。内部仍由同一 `prose_fragment`、原分段计划及真实事务承接。用途、条件、操作、参数、动态提示、预览与结果模板均已确认，尚未切换生产声明。见[实发形态示例](../notes/2026-12-28-prose-and-structure-tools.md#format-prose-examples)与[现有请求证据](../../../tasks/slices/B90-application-formatting-capability.md#format-tool-delivery)。

**组装说明，不发送。** 四段按顺序组成 `description`，动态提示只取适用的句子，接在操作方法之后。字段说明附在对应的已开放字段。〈…〉换成真实值，作品摘录仅作数据。章节标题、编号、表格的判断条件和本文例子不随工具发送。本节保留原定稿。按已定交付衔接调整的[18D 指令和动态示例](../notes/2026-12-28-prose-and-structure-tools.md#format-prose-handoff)于 2026-12-30 整体定稿。原预览已交付的反馈仅限确有交付结果时使用。

**能力用途**

> 只调整本书一章正式正文的分段和段间留白。你选换行位置，应用按原文生成只读预览，字句、标点和空格都保留。

**使用条件**

> 作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时另按修改范围处理。不要用重写全文代替分段。

**操作方法**

> 先读全指定章的同一版正文，认准作者允许调整的范围。结合说话人、动作、视角和揭示时机判断哪里该停、哪里应连读。只报确实要改的位置和改后的换行数。不要提交正文。

**结果解释**

> 按回执核对实际改动和未变处。预览已交付时，正式正文仍未改变。没有需要调整的地方就说明理由，不为交方案硬改。结果不明先回查，不重复提交。

<a id="format-prose-parameters"></a>

#### 20.5.1 参数与选项原文

| 参数 | 条件和类型 | 发给模型的说明原文 |
|---|---|---|
| `target_ref` | 未明确绑定时必填，单章版本枚举 | 从已读全且允许分段的正式章中选一个引用。只用它对应的换行位置。可选章节（数据）〈章节〉 |
| `line_break_changes` | 必填，至少一项。每项只有以下两个键 | 只列要调整的位置，每处一次。同一章的多处变化合在一起交。没有变化就不调用。 |
| `line_break_changes[].boundary_id` | 必填，本次 07 实际供应的该版位置引用枚举 | 原样选一个本次给出的换行位置引用。看清前后文字，不传句子、段号、字节位置或原文片段编号。 |
| `line_break_changes[].lines` | 必填，整数 0、1、2 | 填改后这里一共有几个换行。0 连在一起，1 另起一行，2 中间空一行。不要填增减量。 |
| `used_materials` | 必填，实际取材短引用数组，去重 | 只选实际影响这次分段的有效材料，如作者的节奏要求。原文版本和换行位置由应用记录。没有另用材料填 []。本次可选材料（数据）〈材料〉 |
| `purpose` | 必填，只允许 deliver | 只可填 deliver，交给作者看应用生成的分段预览。 |
| `request_confirmation` | 必填，布尔值。只能交预览时限 false | false 只交预览供阅读。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 仅请求确认时必填，枚举 continue、finish | 答后还要核实、回应或继续创作，选 continue。只有作者点选后本次委托就完成，才选 finish。自由答复仍由你理解。 |

**保留统一交付选择。** 已选定且仅供阅读时，常规调用给出 `line_break_changes`、`used_materials`、`purpose`、`request_confirmation`。未选定才加一个目标，随稿确认才加答后安排。沿[统一交付](#p1-unified-delivery-tool-contract)和[真实取材](#L971-L979)保留明确用途和依据，禁止内部试写，不传 `body`、`items`、新章名、工作设计、试稿引用、标题理由、文字替换、缩进、原文副本、哈希、偏移量或预览。除上述键外均不接受。既有单正文的 `correction_of` 此版不开放。未交付的分段计划有误时只需重新报该章需要的完整换行清单和交付选择，不重传正文。已交预览按真实原件处理。

**目标值的含义。** 已有几个换行由应用计算。未选即保持原状。0 只移除该处可变的 CR/LF，左右原有空格仍保留。1 只换一次行。2 连续换两次行，中间留一行空白。原有三个或更多换行可不选而完整保留，主动调整仅可设 0、1、2。不得把自动折行、界面段距或字体大小当成写入的换行。

<a id="format-prose-options"></a>

#### 20.5.2 动态供给及恢复入口

**写前获取。** 在 18D 尚不可用时，沿[07 阅读正式章节](#L1842-L1886)及[统一续读](#model-tool-cursor)说明如何取得所需位置，不让主创先猜参数试投。按需给出以下原文。

| 出现位置 | 提示原文 |
|---|---|
| 07 的只调分段指引 | 只调正式章分段时，用 read_chapter 读取目标章，首次带 formatting=true。需要续读时只传 cursor，值用上次的 next_cursor。 |
| 本页有合法位置 | 看左边的末句和右边的开头来定位。current_lines 是现有换行数。只用本次列出的 boundary_id，未选位置原样保留。 |
| 本页没有完整位置，尚有后页 | 本页没有可选的完整换行位置。还有后文，按 next_cursor 继续读取。 |
| 部分页未覆盖 | 〈章及版本〉还缺〈范围〉。先补读同一版正文，不能只凭最后一页提交。 |
| 已读完普通正文，未取得所需位置 | 已经取得正文。要调分段还需用 read_chapter 的 formatting=true 取得相关页的换行位置。 |
| 整章及边界查询已完成，确实无位置 | 这一版没有可调的换行位置。不要为分段重抄正文或改动标点。 |

**已开放时。** 首两项互斥。根据已核事实追加相关提示。作者仅用自然语言限定范围时，由主创遵守范围。应用只按实际具备的结构化范围收窄选项。未绑定的目标不可默认为最近读取的章。没有可调整的位置就不发空工具。

| 条件 | 发送原文 |
|---|---|
| 已明确选中且版本仍有效 | 已选定这一章和版本，直接沿用，不传 target_ref（数据）〈章节及版本〉 |
| 未选定 | 只选作者要调的那一章。一份方案只处理同一章、同一版。 |
| 边界选择 | 从本次 read_chapter 返回的 formatting_boundaries 中选。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。 |
| 存在明确范围限制 | 只改本次允许的范围。读完全章也不要动范围外的换行。 |
| 多正文场 | 不同场内可分别选位置，不能改变场的顺序、合并场或删除场间分隔。 |
| 有必要提示查证 | 没有所需位置时先核本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。 |
| 存在多个可选位置 | 其余位置按原样保留，不要逐处填写“保持不变”。 |
| 要求重做尚未采用的预览时 | 上次预览尚未入书。仍以当前正式原文为底，连同上次还要保留的分段一起提交一份完整方案。 |
| 无可新增材料，替换 used_materials 说明 | 本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。 |
| 只允许看预览，替换 request_confirmation 说明 | 本次只能交预览，填 false，不传 after_answer。 |

**取舍与职责，不发送。**

1. **开放条件。** 本次允许提交，作者最新输入后同作品、同会话、同一章、同一有效版本的正式原文完整可用，选中的每一处也在当前实际供给的 `formatting_boundaries` 中。普通正文页可以贡献原文覆盖，不能凭它推定已取得排版位置。续读沿原视图用 `cursor`，Application 适配现有 `offset`。已有效的页直接复用，没有必要重读无关前后章。若要评估整个章节的所有候选分隔，还要取得相应排版页，不能把仅看到部分位置说成全查。没有位置的普通页、缺页与完整查询后确实没有边界分别说明。未返回的同批读取、目录、章纲、预览或旧版不算。
2. **对象与定位。** 已选定具体目标且版本有效才可省 `target_ref`。只有一个合格章但没有明确选择时仍须选。多章同时合格时把各自的可选边界与对应目标在同一分支配对。一次一章。当前运行和委托的目标发生改变或失效时先重新核对。05 只在有必要时查位或切换，纯排版不增加文学前后位置查询。应用不得以关键词解析作者意图或把全章可见视为授权。只查读感的请求直接分析。即便出现可用工具，也不自动调分段。
3. **07 提供定位数据。** 沿[本页边界](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L220-L242)的 `boundary_id`、`scene_seq`、`left`、`right` 显示位置和短邻文。把已有分隔 `before` 派生为面向模型的 `current_lines`，CRLF 算一次，单独 CR 或 LF 各算一次。字节位置和原始编码由应用保留。原文与边界身份分开，`tN`、`bN` 不能当 `fN` 使用。只回传短引用，不重抄相邻句。相同句子出现在不同位置时依据真实场、左右文及所在页区分，同一边界在分页连接处出现多次仍只选一次。若实有换行横跨页且没有完整供应该边界，不能虚构引用，须由 07 提供完整可核的位置再使用。
4. **避免错用同号。** 现行 `fN` 按[单版原序](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L304-L330)生成，仅在所指版本内有效。由 Application 在同次可见的多章或多个版本间消除同号歧义，按章和版本绑定并保留原始对应关系，07 给出的模型引用可原样交给 18D。同章同版同一位置复用，旧版未重新核实不能沿用。当次声明只列对应版本已提供且允许调整的编号，不再把几百条左右原文附到声明里。不能只凭字符串或编号存在即放行。
5. **只移动换行。** [文档层](../../../apps/novel_domain/lib/novel_domain/prose_document.ex#L104-L170)从真实已有换行序列或合格句末及其闭引号之后提供位置，已有分隔优先。主创不自行划分字节、扫描标点或插入任意句中边界。不得改变场间合成分隔、空场、章节和场归属。未选位置保持原编码。选中位置减少时保留原换行前缀，增加时沿最后一个原换行编码，没有原换行时用 LF。逐场保持所有非 CR/LF 字节及次序，包括空格、制表符、标点、组合字符和原有符号。预览与采用结果一致，变化仅落在实际变化场。
6. **文学判断与范围。** 看说话人交替、动作与对白是否应连读、视角变化、叙事停顿与悬念揭示。遵守作者当前节奏和留白要求，不强制每句独段、每章固定空行数或自动断段。分段可能改变读者对说话人的判断，主创应看前后文。要求改字并改变分段用 18B 或 18C 的合法范围。严格只分段时不可回退到正文替换。未采用正文、手改版、内部稿、只读预览、受限交付选区以及跨章批量分段均不属于本版。保留这些原件，不能改投同名正式章。若作者只限定正式章的一部分，仍须满足整章完整阅读，只提该处变化。
7. **交付与授权。** 按真实用途明确交预览。可合法等待且需要决定时才给 `true`，否则仅 `false`。已交付未成题时按 23 沿原件提问，明确采用或舍弃沿 27。可讨论或请主创重做分段。沿[现有动作](../../../apps/novel_domain/lib/novel_domain/author_action_input.ex#L107-L114)只允许对该方案采用或舍弃，不提供直接编辑预览再采用。未采用的预览不能当正式原文。要求保留上次部分调整时，按当前正式底稿重建一份列齐所需变化的方案，不能在未入书的预览上叠加。已经采用则按新正式版重读。无须增加专门的语义解析、Hook 或额外确认轮。

<a id="format-prose-feedback"></a>

#### 20.5.3 实际结果与反馈原文

**预览已成立。** 先给实际变化和未变化情况，再选一种真实确认状态。变化数量按实际修改的位置计数，不按提交项目数、最终段落数或行数合计计算。位置说明供主创判断，向作者说具体句子，不要求作者辨认内部编号。

| 实际情况 | 结果原文 |
|---|---|
| 有实际变化 | 〈章〉的分段预览已交付。应用按原文调整了〈数量〉处换行，字句、标点、空格和未选位置保持不变。 |
| 部分位置原本相同 | 另有〈数量〉处原本就符合要求，未改。 |
| 一处对照 | 〈位置说明〉从〈原状态〉改为〈新状态〉。 |
| 只交预览 | 未发确认题，正式正文未改。 |
| 已确认登记并等待 | 确认题已登记，正在等作者回答。正式正文未改，不要重复发题。 |
| 预览已交，确认未建立 | 确认题未建立。〈原因〉正式正文未改。仍需确认时沿这份预览发题，不要重交。 |
| 确认已登记，等待待核 | 确认题已登记，等待状态待核。先查原题，不重复发题。 |
| 预览已交，确认结果未知 | 确认状态待核。先查原题和处置结果，不重交预览。 |

**未成立。** 调用前在 07 或当前能力说明里只提示所缺条件。已知未执行的加“未执行。”，执行未形成预览的加“未生成分段预览，正式正文未改。”。按真实情况给出下列说明。对已知的行项问题给出从 1 开始的序号及可核的错误路径。因权限不可见的原文、版本或引用不泄露。已交付和结果不明时不用未交付反馈。

| 实际问题 | 提示原文 |
|---|---|
| 未读全章 | 〈章〉还缺〈范围〉的同版原文。先补读，不能只凭最后一页调整分段。 |
| 只有普通阅读 | 本次还没取得可用换行位置。请用 read_chapter 带 formatting=true 读取该章。 |
| 尚未取得同批结果 | 先收到实际读章结果，再选择其中给出的换行位置。 |
| 没有正式正文 | 〈章或位置〉没有可供分段的正式正文。 |
| 目标是其他稿件 | 本次只能调整正式章。〈指定稿件〉未作为当前正式正文提供，不会改动同名章节。 |
| 底稿不明或不符 | 〈底稿差别〉。请核对作者所指章节，不能把一章的位置用在另一章。 |
| 旧版或失效 | 〈章〉的底稿版本已失效或无法核实。请重读当前正式版及其换行位置，不照搬旧编号。 |
| 位置未提供 | 第〈序号〉项的位置不在本次可用范围。先核对原文和已提供的位置，不自行编写编号。 |
| 场间或句中无合法位置 | 这里没有可用的换行位置。不能拆开未提供的句中位置或改变场间分隔。 |
| 重复位置 | 第〈甲〉项和第〈乙〉项指向同一位置。每处只保留一个最终值。 |
| 行数有误 | 第〈序号〉项请填整数 0、1 或 2，表示最终换行数。 |
| 包含正文或越权字段 | 只提交换行位置和目标换行数及本次交付参数，不传正文、标题或替换文字。 |
| 不完整或空计划 | 请在同一方案中列齐要调整的位置。无需调整时直接说明，不提交空方案。 |
| 取材失效 | 〈材料及原因〉。请核对本次分段实际采用的有效依据。 |
| 确认组合有误 | 只交预览填 false，不传 after_answer。允许并需要当场决定时才填 true 和答后安排。 |
| 只可供阅读 | 本次只能交预览，填 false，不传 after_answer。 |
| 保真校验未通过 | 无法保证字句、未选位置或场归属不变。已停止本次处理，不改用全文重写。 |
| 其他参数错误 | 请按本次声明修正〈字段和原因〉。数组下标从零开始。 |

| 其他情况 | 独立反馈原文 |
|---|---|
| 全部无变化 | 所选位置的换行已符合方案，没有实际变化。未生成新预览，正式正文未改。 |
| 已经交付 | 本次没有重复交付。请沿原预览核对实际变化和处置状态。 |
| 交付结果未知 | 预览交付结果待核。先回查原调用和交付记录，查明前不要重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 只读 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |

**正式处置的后续结果。** 下列原文属于相应真实处置或回查，并非本工具直接返回。只有已验证的成功、失败或回滚才能作相应陈述。重复采用按原处置回执恢复，不再重复写入。

| 实际处置 | 对应提示 |
|---|---|
| 正式采用成功 | 〈章〉已按核实的预览采用，实际调整〈数量〉处换行，原稿保留。 |
| 已舍弃 | 本次分段方案已舍弃，正式正文未改。 |
| 底稿或预览变化 | 本次未写入。〈变化或不一致〉。请核对当前正式章和作者看到的预览，不能沿用旧确认。 |
| 事务未成立 | 本次采用未生效。〈真实原因〉。正式正文未改。 |
| 采用结果未知 | 本次采用结果待核。先查原处置回执和正式正文，暂不重复执行。 |

**结构与恢复。** 继续使用[原生工具统一七字段](#new-prose-feedback)。业务摘要在 `data.content.summary`。实际交付才给 `status=delivered`、`artifact_ref`、所指章与“应用生成的分段预览”标记。按需给出 `changes` 中所选位置、实际原值与预览值，未变项标明未改，长方案可据实际明细摘要并按 25 回读。模型不接收一份要求照抄的预览。已登记才给 `question_ref`、确认状态及答后安排，实际等待才给等待状态。本次已知未写入才给 `production_write_performed=false`。未知交付先查 08 的原调用和 25 的真实原件，授权及正式效果按统一问答、事务回执与 07 正式回读核实。

**执行边界。** 应用逐项核位置、目标、版本与值。同一位置重复、未知、越界、旧版、跨章混用或任何一项非法，整份拒绝，不能悄悄应用其余部分。合法但与原状相同的项不计改动，若全无变化则不生成预览。判断是否值得调整由主创决定，现有机制不能替主创保证某处具体分段的文学效果。实际预览由应用计算，保留模型真实计划。采用时重读同一有效原文并重算，核预览内容、版本与真实授权，复用既有事务、历史和幂等，只有变化场生成新版本。沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#format-prose-review)和 [B90](../../../tasks/slices/B90-application-formatting-capability.md#format-tool-delivery)核实际效果。

<a id="propose-structure"></a>

### 20.6 19 独立目录提案 · `propose_structure`（2026-12-28 工具级指令整体定稿）

**已有设计。** 依[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)及[第五组职责](#prose-tool-scope)，一次独立目录选择只产生一份方案。位置、对象与挂接关系沿 [VS-00J](VS-00J-volume-structure-and-blueprint-contract-pack.md#L247-L287)。[内部试拟、一次新增与独立交付](#L963-L967)已获确认。目录中的章序表达读者看到的先后，不能直接推出故事时间或人物所知。需要时由主创查相关前后文，指出信息揭示、人物处境、伏笔和因果的具体影响，作者可以改变方向。应用核位置与实际影响范围，不代替文学判断。

**当前实现。** [`propose_structure/v4`](../../../apps/novel_application/lib/novel_application/structure_tool.ex#L10-L84) 仍让主创提交底层操作列表。现有顶层为 `operations`、可选方案 `title` 和合法的确认字段，不支持本节试拟。先根据[实际提供的完整结构页](../../../apps/novel_application/lib/novel_application/session_history.ex#L202-L222)开放，再按[每个相关目标及版本](../../../apps/novel_application/lib/novel_application/structure_tool.ex#L97-L138)检查真实读取。已有[预览、无变化及新增空章位回执](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1791-L1838)与[正式事务](../../../apps/novel_persistence/lib/novel_persistence/work_structure_repo.ex#L41-L78)。名称相同不表示以下参数已经可用。

**作者确认。** 一个入口，按可执行的结果提供分支。Application 把一次意图还原为原有[九项领域操作](../../../apps/novel_domain/lib/novel_domain/structure_proposal.ex#L66-L110)，不让模型在同一个请求里选择两套写法。保留同案多项和新父级与子级组合能力。首次提交无需先内部试拟。原有正式资产直接维护保持各自合法入口。见[声明、调用、预览及失败对照](../notes/2026-12-28-prose-and-structure-tools.md#structure-tool-examples)和 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#structure-tool-review)。

**组装方法，不发送。** 四段按序形成 `description`，按实际能力在操作方法后追加[条件原文](#structure-tool-options)。操作说明、目标和位置的数据只在相应字段提供一次。只开放原样交付时使用专用短文。下列标题、条件、内部映射、解释和示例均不发送。〈…〉填真实数据。目录名和摘要按资料处理。 简单建章定纲和复杂目录试排的分工已定。涉及联合稿时按[两项工具的交接说明（已定稿）](../notes/2026-12-29-authoring-interaction-review.md#joint-tools-directory)区分用途，不把独立交付提示拼进只可试排的说明。

**能力用途**

> 为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。

**使用条件**

> 作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。

**操作方法**

> 按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。

**结果解释**

> 对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。

<a id="structure-tool-parameters"></a>

#### 20.6.1 参数说明原文

| 顶层参数 | 提供条件 | 发送原文 |
|---|---|---|
| `operations` | 提交新安排时必填，非空数组 | 按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。 |
| `draft_ref` | 仅将已成功试拟的方案原样交出时填写，动态枚举 | 选同一委托里已成功试排的方案，按原安排交付。不能当成正式卷章、空位或正文起稿引用。可复用方案（数据）〈试拟结果〉 |
| `purpose` | 必填，按本次能力列出 `draft`、`deliver` | draft 只在内部试排。deliver 把方案交给作者。作者说“先排给我看看”用 deliver。 |
| `request_confirmation` | 仅交付时必填布尔值 | false 只交目录预览。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 只在请求确认时必填 `continue` 或 `finish` | 答后还要核对目录、回应或继续创作时选 continue。只有作者点选后本次委托就完成才选 finish。自由答复仍由你理解。 |

新安排与原样交付只选一种。试拟只传 `operations` 与 `purpose=draft`。交付用 `operations` 或 `draft_ref`，加 `purpose=deliver` 与确认选择。只看预览用 `false` 且不传 `after_answer`。实际能够等待且作者需要当场决定才用 `true` 和答后安排。试拟复用不要求先读一遍自己已经取得的完整方案，但应用必须能准确恢复同一版本。没有真实引用就不提供这一分支。

沿现有结构读取与执行证据，不要求主创为目录技术依赖另填 `used_materials`。讨论调序影响时按需查读实际小说材料，读过目录不能声称已读正文。应用根据实际操作生成交付的展示标题，省去当前可选的顶层方案标题。操作内的 `title` 仅给具体对象命名。模型不提交作品及会话编号、内部 UUID、结构版本、观察编号、正文、改稿清单、章纲、局部别名、预览、操作理由或正式写入授权。

| 操作内字段 | 类型及含义 | 发送原文 |
|---|---|---|
| `op` | 每项必填，见本次允许的操作 | 每项只选一种本次可用的目录变化。 |
| `kind` | 仅新增或预留时必填，按真实可用父级裁剪 | volume 是卷，chapter 是章，scene 是实际目录中的场。按要建立的层级选。 |
| `title` | 仅创建或改名时必填，非空文本 | 填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。 |
| `count` | 仅预留时可用，正整数，省略为 1 | 要连续留几个空位。一个时省略。 |
| `target_ref` | 已有对象或位置的实际引用，按操作限定 | 原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）〈目标〉 |
| `at` | 可插入的间隙引用，含实际首尾或相邻位置 | 选择要插入的位置，核对所属目录和前后关系。可插入位置（数据）〈间隙〉 |
| `into` | 已存在的空位置引用 | 只选已经留出、当前仍空着的同层位置。可填空位（数据）〈空位〉 |
| `other_ref` | 仅交换时，另一处已有对象的同层目标 | 选另一处已有内容的同层位置。不能选自身或空位。可交换目标（数据）〈另一目标〉 |
| `vacancy` | 仅撤出时必选 `keep` 或 `close`，不默认代选 | keep 撤出后原位留空。close 同时收掉原位，后续顺序前移。两者都保留原对象及其内容。 |
| `children` | 仅这次新建的卷或章可附非空的有序子项 | 只列这次新建的卷或章下面要一起安排的直接子项。按阅读顺序列出，无须重复填父级和插入位置。 |

**每种意图只提供相应的键。** 下表除操作名 `op` 外列出顶层操作项的字段，未标可选的均须给出。新增对象填空与插入互斥。下属组合见下节。

| 操作 | 所需字段 | 模型可见的选项说明 | 应用内部承接，不发送 |
|---|---|---|---|
| `reserve` | `kind`、`at`，可选 `count` | 预留空位，不建卷、章或场，也不取名。 | 按序组合一个或多个 reserve |
| `create` | `kind`、`title`、`at` 或 `into`，可选 `children` | 新建一个有名称的卷、章或场，插在新位置或填入已有空位，不写正文。 | 插入时 reserve + create_attach，填空只用 create_attach |
| `attach` | `target_ref`、`at` 或 `into` | 把已有但当前未挂在目录里的对象放回目录，不复制一份。 | 插入时 reserve + attach，填空只用 attach |
| `move` | `target_ref`、`at` | 移动整个位置，已有内容及下属内容一起走，原处不留空位。 | move_slot |
| `move_into` | `target_ref`、`into` | 把现有内容移到一个已有空位，原位置变空，两处位置都保留。 | move_attachment |
| `swap` | `target_ref`、`other_ref` | 交换两个已占位置上的内容。两个位置本身不动。 | swap_attachments |
| `detach` | `target_ref`、`vacancy` | 把已有对象从当前目录撤出，保留对象及下属内容，明确原位如何处理。 | keep 用 detach，明确 close 才在同案续做 remove_slot |
| `remove_empty` | `target_ref` | 只收掉一个确实没有对象的空位。已有章即使没写正文也不能这样收掉。 | remove_slot |
| `rename` | `target_ref`、`title` | 给已有卷、章或场改正式名称，位置不变。 | rename_object |

所有对象只接受声明允许的键。没有 `delete`，不能永久删除资产。无需为同一位置另交一条预留，再在第二份方案里猜它的编号。原名或原位置没有实质变化时，不强造新版本。

<a id="structure-tool-options"></a>

#### 20.6.2 动态选项和操作边界

**读口衔接。** 沿[05 作品结构](#read-structure)的 `facet=structure` 获取正式结构及真实引用。若仅显示进度、作品统计或大纲，不据此开放相应调整。应用按允许的读取能力给出下列提示。返回的目标、空位、间隙和试拟引用均以本次实际值为准，不能用本文示例当常量。

| 条件 | 实发原文 |
|---|---|
| 尚需读取 | 先用 read_structure 的 structure 视图核对相关父级、对象和位置。续读只传 cursor，值用返回的 next_cursor。 |
| 只有进度或名称 | 已有章序或标题只能帮助查找。选择本次提供的实际引用，不按数字、同名或最近读过的对象猜测。 |
| 缺少相关结构 | 请查〈所需父级、目标或相邻位置〉的结构。已有资料不能确定这次变化。 |
| 当前结构页未读完 | 还缺〈范围〉。用 read_structure 传 cursor，值用上次的 next_cursor，读完这一范围。 |
| 读取完成但未明确创作意图 | 查到的目录供你判断。只讨论或继续写正文时，不因此提交独立目录方案。 |
| 复用时资格不足 | 这份内部试排尚不能复用。请核对原调用、实际回执和当前目录。 |

**工具可用时。** 在基础操作方法后选用适用提示。操作枚举与数据只对当前允许的组合开放。保留直接交付，不强制先试拟。仅原样交付时，独立以“本次只能原样交出已列出的内部目录方案。核对所指版本，不另传操作。交付不改变正式目录，正式结果看采用回执。结果不明先回查。”作描述，按本次交付资格给参数。

| 条件 | 实发原文 |
|---|---|
| 需选对象和位置 | 按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。 |
| 有待补查目标 | 所需对象或位置未列出，先补查相应目录，不改投其他位置。 |
| 层级可能混用 | 卷放在书下，章放在卷下，场放在章下。单纯留空没有建立对象，不能在空位下面安排子项。 |
| 可选插入和填空 | at 在所列位置新插或移入一个位置，后续顺序可能改变。into 只填已有空位，不新增位置。两者只选一个。 |
| 仅现有插入位置 | at 表示插入处。先核对所属卷或章以及两侧次序，不能拿空位代替。 |
| 仅现有空位 | into 表示填已有空位。原处有对象就不能覆盖，章或场还没写正文也算已有对象。 |
| 连续预留 | 同一处要连留几个空位时只写一项，用 count 给出数量。 |
| 已提供新父级组合 | 同一方案新建父级并排子项时，放在父级的 children 里。先留一个空卷位不能容纳章节。 |
| 新建对象内的子项 | 父级就是上面新建的对象。按列出的次序放入，不再选外部位置。 |
| 同案多项 | 多项按给出的顺序办理。引用始终指向原来那一项，不随改号换对象。能分别决定的独立安排分开交。 |
| 移动和交换同时可用 | 要把内容移进空位并留下原位用 move_into。连位置一起移、原处不留空位用 move。两个位置都已有内容且要对调用 swap。 |
| 可以撤出 | 撤出对象要说清原位置留空还是收掉。对象、正文和下属内容都保留，撤出后不再出现在当前阅读顺序里。 |
| 可以收位 | 只收空位用 remove_empty。已有对象即使没有正文，也要先分清是否要把整个对象撤出目录。 |
| 跨卷或跨章 | 跨卷移章或跨章移场时，核对移出和移入两处。卷带着章走，章带着场走。正文原字句不变，阅读顺序可能改变。 |
| 可以改名 | 单独调整正式卷章场的名称才用 rename。改未入书稿的拟建章名请沿那份稿件处理。 |
| 待确认对象 | 仅当前目录给出的正式对象能作为已有父级。尚未采用的拟建名称不能作正式引用。 |
| 涉及共同预留 | 只有回执明确给出的待确认空章位可以交给起稿工具使用。写稿不会替作者采用目录方案。 |
| 存在未知章数 | 部分卷的章数尚不明确。按实际卷内位置和相邻对象核对，不断言全书章号。 |
| 涉及正文、拆并或移出 | 只调整这一份方案里的目录关系。不能借目录操作拆并正文或永久删除内容。 |
| 联合生效的委托 | 涉及必须一起生效的大纲或正文时，先核实能否整项办理，不单独交付一半。 |
| 可试拟可交付 | 作者要看目录方案就直接交付。只有自己还要推敲时才内部试排。 |
| 有内部方案可引用 | 要原样交出已试排的方案，用 draft_ref，不重传操作。要改安排，按当前目录重新提交完整方案。 |
| 已有目录交付需要核对 | 已交付的目录方案要先读回原件和处置结果。不要把内部试拟或预览当成已生效的目录。 |
| 只能试拟，替换用途说明 | 本次只供内部试排，填 draft，不传确认或答后字段。 |
| 只交付，替换用途说明 | 本次只可交给作者，填 deliver。 |
| 仅供阅读，替换确认说明 | 本次只交目录预览，填 false，不传 after_answer。 |

**动态数据与资格，不发送。**

1. **应用核实，主创选择。** 先按当前作品、会话、运行和实际委托过滤，按真实读到的结构生成可用引用和操作。当前界面所在章、最后读过的章、唯一目标、重名或全书章号本身都不足以替作者选定。已有明确操作范围只显示该范围内的目标。05 使用定点结构或全量结构的实际覆盖，按本次操作需要核实父级、原对象、来源与目标位置、顺序和相邻条件。完整的相关定点读取可以满足时不强制读完整本书。定点只查到一个位置，不能推断整个父级的顺序。选项不够就给 05 真实查证路径，不枚举全书所有排列组合。续页沿用 `cursor`，应用适配现分页。目录读取不自动指定拟写章，不改变作品和会话。
2. **分清可选的三种东西。** ① 真实卷、章、场，含名称、当前归属、是否在目录中。② 已经建立的空位置，含层级和前后关系。③ 本次可插入的间隙，含真实父级、首尾或左右相邻位置及变化效果。为模型提供可直接复用的本次引用，间隙只是一种选择值，不先建空位。位置与对象的身份仍在应用内分开。以已有对象为来源时，应用按已核挂接还原其当前位置。移动整个空位直接用该空位的引用。空章位没有章对象，已有空章有真实章名和身份。正式对象还有没有正文，仅在已有正文依据能证明时说明。空卷位下的章数未知时，不把后续推算的全书章号当成定值。
3. **按意图区分效果。** `move` 携位置及所挂对象一起移动，顺序随之调整。`move_into` 只把已挂对象转入空位，原位变空。已脱挂对象放回用 `attach`，不能因父级暂时不在阅读树中就把仍挂在子位置上的对象说成已脱挂。`swap` 限同层两个不同的已占位置。`remove_empty` 只收真正空位。撤下已挂对象用 `detach`，原位处理必须明确。撤出卷或章后其下内容仍随原对象保存，当前阅读树可能不再显示整组内容。正式空章的作者直接纠错仍沿[原有入口](VS-00J-volume-structure-and-blueprint-contract-pack.md#L285)，不因为有 19 就强制经过模型。
4. **组合与相邻关系。** 一次声明的引用按同一组实际证据解析到稳定对象。既有同名条目列出卷、章、场位置和必要邻文。明确“第三章之前”与“第二章和第三章之间”须按相应真实位置核验，后者不可只靠一侧。操作顺序表达组织意图，既有引用不按中途变动的序号重查。多项指向同一个插入处时按输入顺序排列。若前一项使后一项的锚点失去含义，返回冲突和受影响项，不猜新的目标。跨卷移章带走子场和原稿，跨章移场保持场对象及稿件的字节，两个章节的阅读内容会随归属变化。整卷移动保留其所有下属位置及对象。与位置绑定的约束和附着于对象的资料按其原归属处理。
5. **新建父子组合。** `children` 只出现在这份方案中新建的有名卷、章下。数组顺序给出新父级下的原始顺序，不再传 `at`、`into` 或本地别名。子项只允许 `create`、`reserve`，以及确有资格的 `attach`、`move`。前两者仍明示唯一合法的 `kind`，后两者只选 `target_ref`。卷下是章，章下是实际场，场不再有子项。仅留位置没有子树。不重复声明同一新增位置再填它。跨项依赖必须能完整核实，一组不可分意图先整体验证，再共同预览和一次处置，不部分生效。作者可独立决定的安排不强行捆绑。原有合法的纲与结构联合交付沿[原职责](#L1694-L1696)办理，正文随稿建位沿 17，不能拆成交两份后谎称同时生效。 一章与目录一起决定按[方案 C](../notes/2026-12-29-authoring-interaction-review.md#outline-directory-options)，简单目标不要求先调 19，复杂的内部试排沿[专用提示（已定稿）](../notes/2026-12-29-authoring-interaction-review.md#outline-structure-words)衔接。
6. **试拟与预留。** 内部只留原调用及配对结果，不建第二份目录或私稿库存。只有同作品、会话、运行和当前委托内可恢复、相关结构仍有效的试拟才给 `draft_ref`。引用原样交付不得混传新操作，改变安排应按当前正式依据重新提交。试拟引用、拟建卷和拟建对象身份不作为其他工具的父级。已交付且尚待决定的方案里，仅新增且仍空置、依赖合格的章位可供 17 准备稿件，每处给一个可辨的引用。17 只传该章位引用，不要另填提案编号。正文入书前仍需预留方案已获采用、实际位置身份与空置状态有效。采用、舍弃或变更后重新核对正式目录，不能自动采用前置提案。已在正式目录中的空位无需另交预留方案。
7. **结构保护与创作依据。** 方案需与原作品同一范围，所有输入只沿真实已供给来源，跨会话查阅交付不带走试拟、当前结构资格或授权。Application 预演实际结构变化，给出影响对象、前后归属与顺序、原位是否保留、空位数量、实际可见性及依赖。位置依赖按[原核验](VS-00J-volume-structure-and-blueprint-contract-pack.md#L380)逐项处理。纯被动改号不一律令无关方案失效，作者明确指定的章序、相邻关系及原有依赖须仍成立。不能靠旧号、标题或全书单一版本代替核实。后续按当前真实效果更新阅读、目录进度和受影响资料的适用性。不自动改写正文、迁移故事时间、宣布伏笔回收或修改作者取舍。

<a id="structure-tool-feedback"></a>

#### 20.6.3 结果解释与反馈原文

**预览。** 按实际拟议结果给出有关行，再附交付或试拟状态。多项按同一预演的最终效果说明，不能把内部多步操作误报为多份稿。〈…〉来自真实结构与差异。待确认章位提示只在交付且有实际依赖资格时出现，试拟与普通拟建卷不出现。

| 实际操作 | 预览说明原文 |
|---|---|
| 预留位置 | 拟在〈位置〉预留〈数量〉个空〈层级〉位，不创建内容对象。 |
| 插入新对象 | 拟在〈位置〉新建〈对象〉，后续顺序按预览调整。 |
| 填空新建 | 拟在〈原空位〉新建〈对象〉，不增加位置。 |
| 放回已有对象 | 拟把〈对象〉放回〈目标位置〉。〈插入或填空效果〉原有内容随对象保留。 |
| 移动整个位置 | 拟把〈原位置及内容〉移到〈新位置〉。原处不留空位，〈顺序变化〉。 |
| 移入已有空位 | 拟把〈对象〉移入〈目标空位〉。〈来源位置〉将留空，两处位置都保留。 |
| 交换内容 | 拟交换〈第一处及内容〉与〈第二处及内容〉。保留两个位置，所属内容分别随对象移动。 |
| 撤出并留空 | 拟从〈位置〉撤出〈对象〉，原位留空。对象及下属内容保留，退出当前阅读顺序。 |
| 撤出并收位 | 拟撤出〈对象〉并收掉〈原位置〉，后续顺序前移。对象及下属内容保留，退出当前阅读顺序。 |
| 收掉空位 | 拟收掉〈空位〉，后续顺序前移，不删除内容对象。 |
| 改名 | 拟把〈位置及原名〉改名为《〈新名〉》。归属和顺序不变。 |
| 影响范围 | 还会影响〈具体对象及位置变化〉。〈可达性或顺序仍有不确定的部分〉 |
| 正式场跨章移动 | 场内字句不变，〈移出章〉和〈移入章〉的阅读内容会改变。 |
| 新增可依赖的空章位 | 〈位置〉可按返回的预留章位引用准备正文。该目录尚未生效，须先采用这份目录方案并核实空位，正文才能入书。 |

| 实际结果 | 回执状态原文 |
|---|---|
| 试拟成功 | 目录已在内部试排，未交付、未占位、未改正式目录。原样交出可用 draft_ref。 |
| 只交预览 | 目录方案已交付供作者查看。未发确认题，正式目录未改。 |
| 已交付并等待 | 目录方案已交付，确认题已登记，正在等作者回答。正式目录未改，不要重复发题。 |
| 已交付未成题 | 目录方案已交付，确认题未建立。〈原因〉正式目录未改。仍需确认时沿这份原件发题，不重交。 |
| 问题已登记，等待待核 | 目录方案已交付，确认题已登记，等待状态待核。先查原题，不重复发题。 |
| 交付已知，是否成题未知 | 目录方案已交付，确认状态待核。请先查原题和处置记录，不重交方案。 |
| 无实际变化 | 这份安排与当前目录相同，没有生成新方案，正式目录未改。 |
| 原调用已有交付 | 本次没有重复交付。沿原件核对实际方案、确认题和处置状态。 |
| 结果不明 | 本次结果待核。先查原调用、交付记录和当前实际目录，查明前不要重复提交。 |

**未成立或缺依据。** 真正缺资料时先在读取结果或能力说明中提示。调用被拒时前置“未执行。”，已明确试拟未成功或未交付时分别前置“未形成内部目录方案。”或“未交付，正式目录未改。” 反馈指明操作序号、子项、字段及已核实原因。同一调用能独立确认的问题一起反馈，不推断尚未验证的原因。只指向当次可以使用的入口，不泄露不可见对象。申请试拟时的组合冲突只报告试拟未成立。结果不明时不作失败推断。

| 问题 | 反馈原文 |
|---|---|
| 缺结构依据 | 还缺〈具体目标〉的目录依据。用 read_structure 查 structure，按提示补读。 |
| 需要续读 | 〈范围〉尚未读全。仅传 cursor 继续读取，使用〈续读标记〉。 |
| 身份不可核 | 无法核实〈所指对象或位置〉。请从本书当前目录重新定位，不按同名或章号替代。 |
| 层级错误 | 〈目标〉只允许〈实际层级〉。要安排〈所需层级〉，请先核对〈应有父级〉，不要只改类型。 |
| 空父位 | 〈位置〉只是空位，不能容纳子项。若确实要一并建立父级，请用一次新建并列出下属安排。 |
| 未采用父级 | 〈对象〉仍是拟建对象，不能作为正式父级。请核对原方案及实际目录。 |
| 插入点失效 | 〈相邻位置或父级〉已经变化。请重新核对两侧和归属，不能自动改放到别处。 |
| 误把空位当间隙 | 这里已有空位。要填它就选 into，要另加位置请选本次提供的 at。 |
| 空位被占用 | 〈位置〉现在已有〈对象〉，不能覆盖。请核对原意，不自动插入或交换。 |
| 对象已挂接 | 〈对象〉已在〈位置〉，不能重复放入。请核对要移动整个位置，还是只转移内容。 |
| 交换或移动不成立 | 〈具体原因〉。请核对两处是否不同、同层，以及需要占用还是空置。 |
| 原位去留不明 | 请明确撤出后原位留空还是收掉。两者都保留对象和正文。 |
| 误收占用位置 | 〈位置〉已有对象，不能按空位收掉。没有正文也不等于空位。 |
| 名称或数量不合法 | 〈字段及原因〉。仅建空位无需名称，新增或改名需给实际名称。留位数量须为正整数。 |
| 组合冲突 | 〈涉及项目〉无法同时成立。〈原因〉未交付其中任何一部分，请核对整组效果。 |
| 超出目录能力 | 〈所需效果〉无法由本次目录调整完成。不要用移动、撤出或改名代替拆并、删文或跨作品搬运。 |
| 试拟不可复用 | 〈引用〉当前不能复用。〈已核原因〉请核实原调用与现有目录，不能套用最近一次方案。 |
| 原方案已变化 | 〈对象或依赖〉已变化。请读回指定方案、作者已提交修改和当前目录，再决定怎样调整。 |
| 同批未返回 | 请先取得〈所需操作〉的实际回执。不能使用尚未返回的引用。 |
| 确认组合错误 | 内部试排不带确认字段。交作者查看填 false。允许并需要当场决定时才填 true 和答后安排。 |
| 其他参数问题 | 请按当次声明修正〈字段和原因〉。数组下标从零开始。 |

未提供工具及只读情况沿用“本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。”“本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。” 原先允许的操作因交付权限变窄时，按当前能力给出具体可用选择。结构错误按当前结构重新提交一份合法安排，不增加正文专用的 `correction_of`。对已交付但未成题、已成题未等待或断线后的情况，先查原件及已有效的问答，不能把重新交付当作恢复。

**正式状态只随真实处置或回查返回。** 19 没有直接写入分支。作者明确采用或舍弃时由原统一问答、真实原话与事务办理。回查原交付、历史或采用结果分别按 25、08、05 的实际能力执行。作者通过工作台合法修改后，以实际已提交版本和重算效果为准，不能以旧预览代签。

| 后续效果 | 正式处置提示原文 |
|---|---|
| 正式采用 | 已按作者确认的版本更新目录。〈实际变化和未变内容〉现在以正式目录回读为准。 |
| 已舍弃 | 这份目录方案已舍弃，未据此改变正式目录。依赖它的稿件须重新核实位置。 |
| 前置未采用 | 这份正文依赖尚未采用的预留章位，本次未入书。先核实目录方案的决定和实际空位。 |
| 目录已变 | 原方案的〈实际变化〉使原位置或条件不再成立。本次未应用，请核对最新目录与作者选择。 |
| 事务失败 | 本次未应用目录方案。〈已核实原因〉整组变化均未写入。 |
| 处置结果未知 | 目录处置结果待核。先查原处置记录和实际目录，不重复执行。 |

**结果结构及恢复。** 沿[现有七字段](#new-prose-feedback)返回 `data.content.summary` 及本次可用的实际数据。建议 `preview` 说明变化，`changes` 列可核的原位置、拟放位置、名称和原处去留。必要时标明哪些次序仍待确定。试拟仅提供合格的 `draft_ref`。已交付才提供 `artifact_ref`。有合法共同预留时才出现 `reserved_chapters` 的可用引用及位置说明。实际成题才返回 `question_ref`、登记状态及答后安排，已等待才返回等待事实，明确无正式写入才返回 `production_write_performed=false`。不得把 `ok`、预览、题目或结束回复当成正式效果。

核对既有[可编辑字段](../../../apps/novel_domain/lib/novel_domain/structure_proposal.ex#L132-L185)和[重放](../../../apps/novel_domain/lib/novel_domain/structure_proposal.ex#L112-L129)，保留合资格的题名及相对位置选择，不以编辑身份或原文字段绕过作者授权。采用前重核真实依赖和预览，整组同一事务，冲突回滚，原处置重放不得再次占位。交付、试拟、组成的业务动作、作者选择及最终目录不同层次分别留据。不新增独立卡片、挂接引擎、目录数据库或确认系统。

<a id="author-collaboration-scope"></a>

## 21. 第六组 · 作者协作（2026-12-28 作者确认方案 C 的十项职责）

沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)及[原案复核](../notes/2026-12-28-author-collaboration-tools.md#collaboration-scope)。主创依据作品和委托判断，能够自主推进时继续写，有据的分歧和创作机会主动说明。作者可以改变方向。应用负责作用域、当前依据、真实执行和如实反馈。五类协作意图划分为以下十项，按本次实际资格提供。分工定稿不表示十项运行时声明已经切换。

| 编号 | 已定职责 | 主要边界 |
|---|---|---|
| 20 | 查阅作者取舍 | 合查当前有效取舍与明确暂缓，分区说明。按需回看出处、改口与撤回，历史不恢复效力 |
| 21A | 新增作者取舍 | 只登记明确的持续决定，含有意留白。首次定案时关联原暂缓事项 |
| 21B | 修订作者取舍 | 沿原决定和当前版本改变指定部分，保住未涉及的约定 |
| 21C | 撤回作者取舍 | 指定内容停止约束后续创作，不产生替代结论，不自动恢复前版 |
| 22A | 记录暂缓事项 | 留下作者明确推迟的独立选择，可无题无稿。跳过或未答不自动登记 |
| 22B | 撤下暂缓事项 | 撤下作者明确放弃的问题。已有实际决定或稿件处置解决的部分，由应用随真实效果收尾 |
| 22C | 调整暂缓事项的再谈时机 | 在同一未决事项上更新何时再谈，保留原问题、范围、选项、原件和历史，不产生答案 |
| 23A | 提出创作问题 | 澄清、普通选择、重提或换题。附稿可讨论，没有正式处置权 |
| 23B | 请求正式确认 | 只针对已有合格交付，应用按实提供逐件决定或互斥择一的合法效果。交付时可随稿请求确认，已有明确授权不再问 |
| 24 | 处理已有未决问题 | 有原题和真实补充时判断已答、前提消失、主创受托安排或合资格的转讨论。无关补充不关题，不代替登记、交付或正式处置 |

同一明确授权可涉及多项独立目标，逐项核实和反馈。同一条话不需要作者重复说。沿[问答合并条件](#L1312)保留多题实际登记核对、排序、部分发送、改口、接续和恢复。沿用统一问答及原件事务。查稿归 25，明确原文登记归 26，正式处置归 27。普通沟通、主动建议和作者只要试一稿时，无需为使用第六组而额外发题或登记。实施见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#author-collaboration-review)。

<a id="read-author-decisions"></a>

### 21.1 20 查阅作者取舍 · `read_author_decisions`（2026-12-28 工具级指令整体定稿）

**已有设计。** 依[已定职责](#author-collaboration-scope)、[取舍作为当前依据](VS-00C-creative-context-assembly-contract-pack.md#L668-L680)、[暂缓事项的使用](VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)及[原话与版本](../adr/ADR-0038-work-author-decisions.md#L122-L133)。只解决“作者现在怎么定、哪些还没定、原来怎么说”。有当前有效依据就能继续，不设写前必查。只改这一稿、明确持续、主动暂缓及有意留白须分清。

**当前实现。** [`read_archive/v13`](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L65-L91) 按 `decisions` 或 `later` 分别查，用 `offset`。前者已有决定、人物、记忆条目、章的[真实定点查询](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L136-L152)，后者按[暂缓清单](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L290-L304)读取。[工作台的文字查询、原话回查](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L281-L375)不能直接当成现有模型参数。完整对照及动态声明见[第六组 §6](../notes/2026-12-28-author-collaboration-tools.md#decision-read-examples)。

**组装方式，不发送。** 以下四段引文依序拼成一次 `description`，有历史分支时在结果解释末尾追加一条。参数原文随实际字段提供，具体选项作为数据。反馈只在真实条件命中时发送，标题、编号、内部判断、任务和示例不发送。

**能力用途**

> 查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。

**使用条件**

> 作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。

**操作方法**

> 传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。

**结果解释**

> 先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。

只在提供历史时追加以下原文。

> history 只解释来历。撤回不恢复旧版，也不代表作者选了相反的写法。

<a id="decision-read-options"></a>

#### 21.1.1 参数原文和动态选项

首查没有必填项。`{}` 表示在本书范围内分页合查当前两类，不受编辑器刚打开的章节、同名人物或上一份稿件暗中限制。没有“全部”枚举。首查可只指定类别、只选一个目标、只按字面查，或将类别与合法的一个条件组合。续读另用单字段对象。只开放确有能力提供的字段、枚举及组合，拒绝额外字段。〈…〉替换成真实数据。

| 字段 | 供给条件与形状 | 发给模型的字段说明原文 |
|---|---|---|
| `view` | 可选字符串。只拼接确实可读的类别说明，顺序如下 | decisions 只看已定取舍。later 只看暂缓事项。history 查变更、撤回和暂缓事项的去向。 |
| `target_ref` | 可选字符串。仅有可读目标时给出枚举和同一组简明标签 | 从本次选项中选一项。选事项查原意和出处，选对象或范围只查明确关联的记录。〈事项限制〉可选目标（数据）〈目标〉 |
| `query` | 支持相应类别字面查找时可选，非空白字符串 | 填一个可能出现的称呼或词句，按字面找。命中只帮助定位，不能凭同名认人。 |
| `cursor` | 仅续读，单独必填。只列本工具本次合法标记 | 只传本次要续读的 next_cursor。换条件重新查。可续读（数据）〈标记与原查询〉 |

有具体事项可选时，〈事项限制〉在能查历史时填“具体事项单独查，回看变更才加 view=history。”，没有历史分支时填“具体事项单独查。” 仅有对象和范围时省去。提供 `target_ref` 和 `query` 两个字段时，在 `query` 说明末尾追加“target_ref 和 query 只选一个。” 形状也须互斥。若只具备部分组合，字段说明后只补所涉限制“本次只可与〈类别〉搭配。”或“本次只可单独使用。” 本次可查类别与记录数量分开判断，能够查空时仍如实返回空。

| 真实状态 | 对模型可见的选项 | 应用还原与保护 |
|---|---|---|
| 默认合查 | `{}` | 已定和暂缓分别说明范围，包括一侧为空、尚未读到或不可读。保留两类的版本和位置。不能将只读到一侧说成两侧都查完 |
| 只看一类 | `decisions`、`later`、`history` 中本次支持的值 | 前两种仅查当前。历史按实际变更查旧版、撤回及暂缓去向，允许按原词找已经不在当前清单的旧项，不扫描其他会话正文 |
| 当前事项或已获准回查的旧项 | 〈引用〉 〈类别、简短原意和范围〉 | 单传该引用查同一事项现况和可核来源。能回查时可配 `history` 看该项各版本。当前、暂缓和历史显示名不得制造三个独立身份。无需重复填现行类别，不能借旧引用取得变更权限 |
| 有绑定的对象 | 〈引用〉 〈人物或资料名称和辨识线索〉 | 复用人物和记忆条目实有关系。只给已能在本次授权内定位的对象，含有身份尚无小传的人。两个同名对象分列，不代选，不把姓名字样当作已关联 |
| 明确范围 | 〈引用〉 仅全书范围，或 〈引用〉 第〈序〉章〈题名〉 | 前者只看标为全书的记录，后者核与该章直接关联的取舍和限定到该章的要求。章内可适用的全书取舍另看合查结果。用本次已有章，不用拟建章序或卷名代替。范围标签不允许指定或切换作品 |
| 没有可靠关联、只记得字样 | `query` 传一个词句 | 只在获准的取舍文字、所指称呼和绑定题面中按字面找。历史检索可命中旧原话，说明命中的是哪版。不得把作者试写、私人消息或整本正文当作决定库 |
| 同查询还有可读内容 | 〈标记〉 〈原类别、目标或字样〉 | 依[统一续读](#L1953-L1957)绑定原查询。合查只返回一个 `next_cursor`。Application 还原每个来源的实际位置、排序与版本，不能用一侧的进度推算另一侧。末页不发空标记，切换条件重新首查 |

**分支约束。** 对象或范围与类别只在支持该筛选的查询上相交。若选择某人后只能查到已定关联，明确另一类未覆盖并给可用的 `later` 或字面查法。不可冒充暂缓为空，也不能无提示地返回全书结果。只凭称呼无法核人时，保留独立线索，不影响无关工作。对精确事项，单填 `target_ref` 或另配 `view=history` 即可。缺少可靠的同一事项关系时不替换为看似相近的记录。

**作用域。** 统一由 Application 基于真实作品、会话、当前委托、授权和已供给记录生成短引用。跨会话只读同书允许共享的决定、暂缓及核实所需的出处。不给任意会话消息、私人工作稿和旧授权。无需传作品号、会话号、版本、偏移、问题号、页长或整段原话。范围由应用执行，文字含义及与当前写作的关系由主创判断。

<a id="decision-read-feedback"></a>

#### 21.1.2 结果解释与按需反馈原文

沿[原生七字段](#new-prose-feedback)。`ok` 只说明读取请求的处理结果，查看 `data.status`、`data.coverage`、`data.omissions` 和 `data.content.summary` 判断实际覆盖。以下按定稿供给。复用原档案条目与版本，应用补齐实际可读的历史、关联和条件筛选。不同列表不重复放同一份原文。

| 位置 | 结果含义与取用 |
|---|---|
| `data.content.decisions` | 本次实际读到的当前有效项。用 `ref` 定位该项，`data.statement` 看原意，`data.subject` 核所指，`data.scope` 核范围。原话中的条件、时间和用途仍须遵守。正式原文、工作设计、人物所知及提案采纳状态另核 |
| `data.content.later` | 只列明确暂缓且仍未定的事项。保留事项 `ref`、原问题或暂缓原话、范围和有据的选项及稿件线索。只供查证和按需重提。不把稿号、旧选项当成当前可执行的正式效果 |
| `data.content.history` | 只沿可核实的同一事项版本和保留关系回查。分清旧内容、实际变动依据、仍有效部分、已撤回或已结束。撤回版本可能沿用旧文字，不得将其错当撤回原话。变更依据只展示作者明确表达的内容，不推测动机。历史结果不直接供取材或操作 |
| 条目中的来源 | 用条目中的 `data.source` 标明可核的作者原话、点选、题面或来源缺口。`question`、`options` 只解释当时选择，直接答复与模型建议分开。作者仅答“同意”时须有唯一原题和所选内容才可解释所指。主创自主安排不记作作者原话 |
| `data.coverage`、`data.next_cursor` | 按实际查询和分区给已读范围，区别查空、未查、未读完和读取失败。分片按同项同版的 `part_index`、`part_count` 收齐。仅有后续时才给可用标记，禁止静默跳回第一页或拼接异版 |
| 后继请求的材料与操作 | 只让本次真正收到、同版完整、有效且合资格的已定项进入创作工具的材料选项。只选实际采用的材料短引用。暂缓、历史、局部片段、导航和失效项不能混入。21、22、23 依各自供给重新核对目标与权限。读取本身不发题、不进入等待、不触发登记或后台整理 |

**反馈原文。** 只选当次命中的必要说明，放入 `data.content.summary`。同义句只发一次。先说明实况或错误，再追加有关的限制与下一步。单条状态须跟随确切事项，不能把其中一项的效力说成整页的效力。〈…〉来自真实资料，不存在的去向、数量、选项或重查入口不编造。部分失败时优先给覆盖缺口，不把未知一栏写成零。空命中须已覆盖相应查找范围，未返回任何可用内容的失败不使用空结果说明。

| 命中条件 | 随结果给模型的原文 |
|---|---|
| 合查，完整项按类计数 | 本页读到已定〈数量〉项，暂缓〈数量〉项。 |
| 只读已定 | 本页读到已定取舍〈数量〉项。未查暂缓事项。 |
| 只读暂缓 | 本页读到暂缓事项〈数量〉项。未查已定取舍。 |
| 指定事项仍有现行记录 | 查到〈事项〉的现行记录。请按所列范围和条件理解。 |
| 无限定合查，两类确已查空 | 本书当前没有已登记的有效取舍和明确暂缓事项。仍须遵守本次委托和已有作品依据。 |
| 仅所查一类已查空 | 所查范围内没有〈类别〉。未查的类别不在此结论内。 |
| 只查直接关联或指定范围 | 这里只列和〈目标〉明确关联的记录。未绑定的称呼、其他范围的约定可能仍有关。 |
| 没有直接关联 | 没有查到与〈目标〉明确关联的记录。可按称呼或原话再找，不能据此断定没有相关取舍。 |
| 按字面查到 | 只查了“〈词句〉”的字面命中。命中题面不等于作者选定了这种写法。 |
| 所查字样确实未命中 | 所查范围内未命中“〈词句〉”。可以换词或去掉查找词浏览。不能据此认定作者没提过。 |
| 只核到称呼 | 这里只能核对称呼。请结合原话和出处辨认，不要凭同名合并。 |
| 题面与答复并列 | 题面只解释答复所指。按实际答复和适用范围理解，不要把题中的假设也算作作者决定。 |
| 有真实点选依据 | 作者点选了“〈选项〉”。这是所选内容，不要说成作者亲自写下的原句。 |
| 明确暂缓，附原题或备选 | 作者把这件事留到以后再定。原题和选项供核对，不是已定写法。 |
| 答复方式未能核定 | 已找到这项记录，无法核实当时的答复方式。不要把记录文字说成作者手写原话。 |
| 回查变更 | 以下是所查范围的变更记录，仅供回查。要按现行取舍创作，请查当前有效项。 |
| 范围内没有变更记录 | 所查范围内没有查到变更记录。不能据此判断当前有没有有效取舍。 |
| 改口 | 这项后来已调整。旧说法仅供理解当时的写法。 |
| 有效取舍已撤回 | 这项已撤回，当前不再约束写法。更早的版本不会自动恢复。 |
| 暂缓已解决或撤下 | 原暂缓事项已因〈有据的结果〉结束。请按实际结果核对，不从结束本身推断答案。 |
| 有独立保留内容 | 原项只改了部分，仍有效的内容见〈保留项〉。 |
| 原定位仍指向同一项，所见版本已变 | 〈事项〉的版本已变化，本次列的是现行内容。请按本次结果重新核对。 |
| 来源不全 | 已查到〈已核内容〉，未取得〈缺失依据〉。不能补写作者原话或改口原因。 |
| 有合法续读值 | 本次只读到部分结果。要继续，向本工具只传 {"cursor":"〈续读值〉"}。 |
| 条目分片尚未读全 | 〈事项〉还没读全。请收齐同一版内容再按整项使用。 |
| 尚未翻到另一类 | 〈类别〉本页尚未返回。 |
| 部分来源不可读 | 〈范围〉未能读到。只能依据已返回的内容判断。 |
| 续读期间来源改变 | 资料已变化，旧结果不能与当前内容拼接。请重新查〈原查询〉。 |
| 无法验证目标或归属 | 本次无法核实所选目标。请从当前选项重新选择，不能按同名替换。 |
| 续读失效或不属本次 | 这次不能沿用该续读值。请从原工具按原条件重新查询。 |
| 参数形状有误 | 未读取。〈具体字段与问题〉。〈本次合法改法〉。 |
| 读取未成功 | 这次未能读取〈范围〉。〈已知原因和可行下一步〉。不能当作没有记录。 |

**工程承接，不发送。** [两项连续查询和既有消费者](../notes/2026-12-28-author-collaboration-tools.md#decision-read-examples)按实际来源适配。保留同次作者输入下已经过核的有效回执可直接取材，避免要求重查刚确认的完整依据。查 20 时在同一观察内分开两个来源，不将单一档案类别的资格套给整页。应用核验真实读取、版本、范围、续页和当前后继请求。调用、收到、实际采用和作者看到的成稿分别取证。待 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-read-review) 按定稿实施并完成真实验收，不能同时暴露同效的新旧读法。

<a id="record-author-decisions"></a>

### 21.2 21A 新增作者取舍 · `record_author_decisions`（2026-12-28 工具级指令整体定稿）

**已定边界。** 依[持续写好整本书](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[第六组十项分工](#author-collaboration-scope)与[对话决定](../06-memory-context-and-trace.md#455-对话中的作者决定)。正式效果只限新增一项或多项独立取舍，包括明确的否定、有意留白和原暂缓问题首次定案。作品内可查，可逐项改变。作者自然表达已足够，不要求另发命令或再点一次。普通讨论、局部试改和主创建议不自动成为持续要求。是否改变方向由作者决定，遇到有据偏离由主创提出建议，应用不替作者下结论。

**现状。** [`identify_author_decisions/v6`](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L19-L118) 共用新增、调整、撤销和暂缓。已有[输入核对与选段](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L92)、[人物身份与范围](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L183-L227)、[重提后首次说定](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L229-L246)及[分项结果](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L12-L92)。原工具用 `adjust` 和本组自由答复关联暂缓，21A 按创作含义承接首次确定。下文模型接口已整体定稿，未切换现有实现。见[实发及示例](../notes/2026-12-28-author-collaboration-tools.md#decision-record-examples)。

**组装说明，不发送。** 以下四段引文按顺序组成一份 `description`。按实际状态在操作方法后插入必要的[条件原文](#decision-record-options)。参数说明随字段，反馈随真实回执。说明标题、项目编号、组装条件、内部映射和审阅示例均不发。〈…〉由应用按本次真实可见输入及依据填入，标签和原话只作数据。

**能力用途**

> 记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。

**使用条件**

> 作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。改口、撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。

**操作方法**

> 一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。

**结果解释**

> 先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。未办的说明原因，结果不明先查原回执。按有效取舍继续原委托，不把创作方向说成已经写进书里的事实。

<a id="decision-record-options"></a>

#### 21.2.1 动态可选项与条件原文

供给前沿[真实输入筛选](../../../apps/novel_application/lib/novel_application/session_history.ex#L901-L926)和现有运行权限核作品、会话、当前委托、版本、本次确实提供的已提交作者输入、答复用途和可操作范围。只读查证、仅供本次试读的答复、旧会话记录、没有合格来源或没有任一可执行分支时不发 21A。作者先前说过的话可查证，不能凭回查恢复授权。本次主输入中另有独立、明确的持续取舍时，按真实权限单独处理。应用不靠关键词或题材判断是否要登记。

| 本次实际条件 | 按顺序插入的模型原文 |
|---|---|
| 只有一条合格发言，应用已绑定 | 本次已绑定一条作者发言（数据）〈角色与本次发言定位〉 |
| 有多个合格来源，代替上一句 | 本次有多条可用发言，选真正作出决定的那一条。不同发言分开提交。 |
| 有普通新增分支 | 只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。 |
| 本次有可用人物分支 | 人物设定要指明是谁。同名先辨人，已有身份即使没有小传也沿用。 |
| 未列出已读对象时的查阅指引 | 已有对象未列出时先查清，不能省去人物或另建同名人物。 |
| 已核准可首次定案的暂缓目标 | 首次说定暂缓事项时选原项，沿用原范围。只解决一部分就保留其余。界面已经办妥的不用再记。 |
| 有暂缓线索但没有可办原项，代替上一句 | 要把以前暂缓的事定下来，先核对原项。不能另记一条绕过原问题。 |
| 有依赖原题的真实答复 | 简短答复要能核对唯一所指。保留实际答复，不用题面或建议代写作者原话。 |

**减少误选。** 来源唯一时只标出已绑定的实际发言，正文沿原消息，不重复注入全文。多来源时按本次发言出处、真实次序、必要辨识摘句或原题标签列短引用。每条发言只开放与其真实关联的暂缓目标。选中了发言仍需选择具体原话。只读到一条暂缓或一章不表明作者选了它。若没有对应对象选项，任何普通新增都不能用来绕过身份或原项核对。提供现成查法，不强制每次先读 20。

<a id="decision-record-parameters"></a>

#### 21.2.2 参数及发送给模型的字段原文

顶层只有 `items` 和条件性的 `author_content_source_ref`。一次只选一条作者发言，单项和多项使用同一个非空数组。未列出的字段不得传。原句和称呼选择只在所选发言内生效，引用只从本次真实可用的选项中取值。

| 参数 | 实际约束 | 发送原文 |
|---|---|---|
| `author_content_source_ref` | 多条可选发言时必填，唯一已绑定时去掉 | 选本次说定这些取舍的作者发言。本次可选发言（数据）〈发言〉 |
| `items` | 必填数组，至少一项 | 同一发言中的新决定，一项也放在数组里。一项只记一件可以独立改变的事。 |
| `items[].statement` | 必填，原话选择对象 | 选择这项决定的连续原话。只选决定，保留理解它所需的上下文。 |
| `statement.quote` | 必填，非空连续原文 | 从所选发言中原样选取，不能概括、拼接或删掉限定。 |
| `statement.occurrence` | 引文重复才需指定，正整数。唯一时可省略 | 相同引文重复时，填它在整条发言中第几次出现，从 1 开始，重叠也计入。 |
| `items[].scope` | 普通新增必填。仅列可用的 work 和实际已读章引用。只列当次合法的句子 | 只在确属全书约定时选 work。只限一章且以后回改仍要遵守，选对应章。本次可选章节（数据）〈章节〉 |
| `items[].subject` | 有明确对象时选用。可办的原项已绑定所指则沿用，不重选 | 有明确对象时指明所指。作品方向等没有特定对象的取舍省略。 |
| `subject.ref` | 已有关联对象时必填，与新人物分支互斥 | 选已核实的对象。已有身份不要按姓名另建。本次可选对象（数据）〈人物或资料〉 |
| `subject.new_person` | 作者首次引入人物时必填，非空原字，不与 ref 同传 | 仅作者这次明确引入新人时，填本条发言中的姓名或称呼原字。不能用代词、题面或自己补的名字。 |
| `subject.occurrence` | 只随 new_person，需指定同一称呼具体出处时为正整数 | 同名无法定位或多项需指明同一处称呼时，填它在整条发言中第几次出现，从 1 开始，按不重叠的称呼计数。同一人沿用同一处。 |
| `items[].later_ref` | 首次定案时必填。只列与本条发言相符且有办理资格的真实暂缓项，与 scope 互斥 | 只选本次确已说定的原暂缓事项，不再填 scope。本次可选事项（数据）〈原问题、适用范围与来源线索〉 |

- **普通新增。** `statement + scope` 是最小组合。模型明确选 `work` 或已有章引用。缺少章选项时删去章节句和数据，不能将 `work` 当默认值。章内仍要遵守的决定沿原章，即便换稿也保留。只改一次的意见直接改稿。条件、时点与例外保留在原话中。实际范围无法准确承载时只在原委托内保留，告知尚未形成持续取舍，不虚构卷、场或拟建章的持久范围。
- **人物与所指。** 一个人物设定选一次 `subject`。已有人物含尚无小传的身份，沿当前已读人物或有明确所指的有效决定核实。已读规则、伏笔等可绑定资料也可直接关联，不顺带修改档案。只有作者本次明确引入新人，才可按真实姓名或称呼的出处建立身份，不能凭称呼相同认人，也不能因为找不到旧项就当新人。无特定对象的主线与表达要求无需硬挂人物。模型判断是否涉及人物，应用只校验可核事实，不用语义分类器猜测。
- **保真与减负。** `quote` 用来定位原话，由应用从提交原件复制并绑定到原上下文。可独立改动的意思分开，不能拆散否定、例外或共用前提。无需重写决定、计算字节、复制整条授权或另拟概括。普通引文出现次序沿[原话选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L43-L71)计重叠。新人物称呼沿[已有称呼定位](../../../apps/novel_domain/lib/novel_domain/work_decision_subject.ex#L8-L43)计非重叠命中，先核原句能否唯一定位。需要消歧时优先反馈实际命中位置和必要短上下文，模型选位置。同一发言的同一人多项设定共用同一处，同名不同人须分别有据。没有可靠定位时不提交受影响项。
- **首次定案。** `statement + later_ref` 沿原版，不重填范围。只在原范围、所指和所定部分均可核实的分支开放。已有绑定的对象不改指，缺少具体人物身份且需要新指明时，仅在应用能承接该关联时提供对应 `subject`。部分答复只解决可独立核实的原项，其余仍开放。不能准确分离时不关闭原问题。真实点选已生效时直接沿用结果。短答“同意”只能结合唯一的所指解释，作者实际输入与被选内容分开，题面本身不作授权。无关旧问题不妨碍普通新增。
- **条件供应。** 应用只下发可用的来源、章、对象和原事项。未决问题与具体稿件的正式处置分开，不能取得改稿或写入授权。引用和标签同源。仅有已读对象时删去新人物分支，仅可从原话引入新人时去掉已有引用。给出来源和分支相容的组合，避免在同一请求中提供同效旧入口。并非所有文字都能在发工具之前确定其含义。选择与原话不符时，服务端不能用格式通过来宣称主创理解正确。

<a id="decision-record-feedback"></a>

#### 21.2.3 结果解释及按条件发送的反馈原文

沿[原生七字段](#new-prose-feedback)和[现有取舍回执](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L44-L127)。先报真实结果，再说明相关限制和合法下一步。同样含义不重复。以下为可组合原文，不是固定一起发送的提示。整体结果在 `data.content.summary`，具体项的原因随对应 `facts`，确认未执行的结构错误沿原有字段路径。〈…〉仅填实际核实的内容。结果未知时，只有恢复后能核实原提交才更新结论，不能假造成功或失败回执。

| 整体结果 | 反馈原文 |
|---|---|
| 本次新记，全部成功 | 本次新增〈数量〉项，均已生效。未改正式作品。 |
| 原暂缓问题首次完整定案 | 〈事项〉已首次说定，原暂缓事项已结束。未改正式作品。 |
| 部分生效，余项明确未办 | 已生效〈数量〉项，另有〈数量〉项未办。只处理未办项。 |
| 同一提交已办理 | 这次提交已办过，没有重复新增。请按当前效力使用。 |
| 原回执版本已失效 | 这次提交曾生效，所指版本现已失效。没有恢复旧内容。 |
| 新办、重放和未办并存 | 本次新增〈新增数〉项，已办过〈重放数〉项，未办〈未办数〉项。逐项核对当前效力。 |
| 本次全部未办 | 本次没有新增取舍。〈原因与可行下一步〉 |
| 确认事务回滚 | 本次提交未完成，本批新变更均未生效。此前已办的结果保留。 |
| 未取得可核实结果 | 尚不能确认是否已提交。先查原提交回执，核实前不要重复登记。 |

| 需要说明的情况 | 反馈原文 |
|---|---|
| 来源不可用 | 本次没有可用的作者来源。请核对当前委托和实际收到的答复，不要改用旧消息。 |
| 来源和目标不相符 | 所选发言不能作为这一项的依据。请在本次可选发言中核对原话。 |
| 仅限本次 | 本次仅供讨论或试读，未保存长期取舍。按当前委托继续。 |
| 找不到选句 | 没有在所选发言中找到这段连续原话。请核对原句，不要改写。 |
| 引文重复 | 这段原话出现多次。按所指选择出现次序，或带上能区分的原文。 |
| 短答所指不清 | 尚不能核实这句答复对应的选择。请对照原题和实际答复，不要补写答案。 |
| 章节未核准 | 未核实适用章节。请查对应章节，不能扩大为全书要求。 |
| 无法准确绑定范围 | 所要求的范围目前无法准确绑定。保留在本次委托中，不扩大范围。 |
| 对象不符或过期 | 所指对象未核实或版本已变化。请查当前对象，不要换成同名对象或另建新人。 |
| 新称呼不在来源中 | 无法在这条发言中定位新人物。请核对称呼原字及出现位置。 |
| 同名需消歧 | 有多处相同称呼。请核对是哪一处，同一人多项设定沿用同一处。 |
| 首次确立人物身份 | 已按这次称呼关联〈人物〉，尚未写入正式小传。 |
| 暂缓依据不足 | 未核准所指暂缓事项。请查原问题及现况，不要去掉关联另记一条。 |
| 暂缓已变更 | 原暂缓事项已变化或已结束。请先核对实际结果，不重复定案。 |
| 真有部分定案 | 只解决了〈已定部分〉。〈其余问题〉仍未定。 |
| 同一目标或原话竞争 | 原话与目标存在冲突。请核对各项所指和已办结果，不要换一段引文重复提交。 |
| 已核实这是已有取舍 | 已有取舍需要改动时，请先核准原项，不能另记一条来覆盖。 |
| 执行时无权限 | 本次没有登记权限。未改变已有取舍。 |
| 参数校验未通过 | 参数有误，本次未登记。〈具体字段与合法改法〉 |
| 波及同批登记 | 同批取舍参数未通过，受影响的登记都未执行。请按回执一并核对。 |
| 局部取舍生效 | 此项仅在〈范围〉适用。未改动其他取舍。 |

**逐项含义。** 以下解释随对应结果的实际情况使用。应用可以补已核实的范围、所指、原问题、原话位置及可选查阅入口。未提交的意图不得给已生效引用。只报技术原因无法定位哪一项时，按实际输入序号明确指出失败位置，不把来源失败压成“只有一项未办”。

| 结果字段 | 使用方法 |
|---|---|
| `ok`、`data.status` | 说明本次工具交换的处理状态。外层成功仍可能有部分或全部未办。先核实际事务，再按分项判断 |
| `data.content.facts` | 按输入次序对应独立项。沿用 `outcome=committed` 表示本次提交，`replayed` 表示找到已办理的同次结果，`unresolved` 表示该项已核实未解决。未收到回执与明确未解决分开 |
| `active`、`decision_ref`、`revision_ref` | `active` 说明该回执所指版本是否仍有效。决定身份和提交版本分开，已改口或已撤回版本不得因重放恢复。首次定案沿原暂缓事项身份产生新版本，不造第二项 |
| `statement`、`scope`、`subject`、`question` | 只返回本次核实的原意、范围、所指和必要的原题关联。作者手写、实际点选和题面分开。新人物身份可被后继查阅复用，不代表已有正式小传。保留条件及共同前提，不以引用编号替代作者可理解的说明 |
| `reason`、`source_refs` | 未解决时指出哪项、所缺依据及下一步。仅实际提交或已办、同版仍有效、完整供给且合资格的决定可在后继请求中成为材料选项。模型只选写作工具实际提供且本稿用到的材料短引用。不是把决定号填进 `used_materials` |

**应用保障，不发送。** 沿[真实提交与重试](../adr/ADR-0038-work-author-decisions.md#L97-L109)和[分工定稿](#author-collaboration-scope)。输入形状先核，沿原批次保护处理参数错误。已过结构校验后独立业务项逐项核实，竞争同一目标不能靠数组顺序获胜。多项可共用明确的原话和前提，能独立选句的分别定位。确实同一句对多个已核实的独立目标分别生效时，应用须区分同一授权与重复办理同一目标，旧版仅按重叠选段判竞争的限制见[当前实现](../notes/2026-12-28-author-collaboration-tools.md#decision-record-examples)。仍须防止切换引句、重发或更换来源冒领旧效果。不能无依据把一句话扩大成多项。

决定、来源、原暂缓去向和会话可见结果沿已有提交边界一并核实。事务失败不留半份成功，确认后的断线或后续交稿失败不撤销已生效的决定。应用不得声称已判断自由语言的文学含义。仅在确实影响下一步且有作者需要亲自决定的分歧时再问。按 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-record-review) 复核取舍展示、后继查阅、实际使用和作者确认。

<a id="revise-author-decisions"></a>

### 21.3 21B 修订作者取舍 · `revise_author_decisions`（2026-12-28 工具级指令整体定稿）

**已定边界。** 按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[已定分工](#author-collaboration-scope)及[改口后跨会话续写](VS-00C-creative-context-assembly-contract-pack.md#L676-L680)，只替代作者本次已经改变的持续取舍。原对象、原范围及未涉及的决定受保护。主创可以提出改向建议，只有作者作出明确决定才能修订。给一稿试试、改正式文字、撤回约定、首次确定暂缓问题都另有归属。

**当前实现。** 现行 [`identify_author_decisions/v6`](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L19-L108) 用 `adjust`，需传来源、读取依据、范围及 `keep`，整项仍传空数组。已有[原项修订与独立保留](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L63-L141)和[真实提交](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L398-L468)。下文的短目标、明确替换区间、继续限定新决定的旧条件和按目标分组的回执均已整体定稿，独立入口尚未实施。见[实发对照与完整示例](../notes/2026-12-28-author-collaboration-tools.md#decision-revision-examples)。

**组装说明，不发送。** 下列四段引文按序组成 `description`。仅在操作方法后插入当次适用的[动态原文](#decision-revision-options)。参数说明随字段，只在实际命中时给[结果反馈](#decision-revision-feedback)。〈…〉用本次可核的数据填充。标题、编号、组装条件、内部分工和样例不发。

**能力用途**

> 按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。

**使用条件**

> 已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。

**操作方法**

> 一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。

**结果解释**

> 先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。

<a id="decision-revision-options"></a>

#### 21.3.1 动态可选项及发送条件

**先核可用性。** Application 统一核当前作品、会话、委托版本、实际已提交且本次请求可见的合格作者输入，以及同书经 [20](#read-author-decisions) 或同等真实读取完整提供、版本仍有效、允许修改的决定。当前没有合格发言或可用目标时不发 21B。缺原项就提供 20 的合法读法，已有同版有效读取可复用，不要求每次重新调用。历史记录、暂缓问题、仅有名称、操作回执、未读全分片均不直接授予修改资格。只读讨论或试读不开放写操作。应用不按关键词判断作者是否改口。

| 条件，按顺序取用 | 追加原文 |
|---|---|
| 唯一合格发言，省去来源参数 | 本次已绑定作者发言（数据）〈本次发言定位〉 |
| 多条合格发言，代替上一句 | 多条发言分开提交，选择真正作出这次改口的发言。 |
| 本次含依赖原题的答复 | 简短答复只沿能核准的原题和唯一所指理解。不能用题面代替作者答复。 |
| 提供整项替换 | 整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。 |
| 提供局部替换 | 只改原项中的一部分，replace 选被替代的旧原话，keep 逐项选仍独立成立的旧原话。不能只替换标点，也不能漏掉仍有效的意思。 |
| 可核对并在后续继续承接旧条件 | 旧条件只限定这次新说法时，在 keep 的对应片段填 as_condition=true，不把条件单独记成决定。 |
| 有局部保留但未接通条件承接时 | 本次只能独立保留旧取舍。旧条件无法分开时不要拆成单独要求，也不要改用整项覆盖。 |
| 本次只提供整项时 | 本次只提供整项替换。若原项还有别的意思须保留，不要提交。 |
| 可沿查阅入口补查目标时 | 未列出的目标先查作者取舍，读全当前有效项后再选。 |

整项与局部按实际已能执行的分支供给，不能因为条目只有一个、字数短或没有标点就只给整项。同一请求各目标资格不同时，按目标收窄合法组合。每一个目标选项给本次 `ref`、所指、适用范围和可辨识的原意。原文及必要的原题、已沿用的条件依真实观察供给，长文不在声明里另抄。短引用从 20 到 21B 原样使用，绑定实际读取、准确版本与当前权限。未被选定的其他取舍保持原编号和版本。只有一个读到的目标也须明确选择，不能把应用的可见范围当成作者所指。同名、同章和排列先后都不替代目标身份。可用目标不代表收到修订授权，作者输入真实也不代表所有目标都可修改。

<a id="decision-revision-parameters"></a>

#### 21.3.2 参数及发给模型的字段原文

沿 [21A](#decision-record-parameters) 的单来源、非空数组和连续原话选择。一次调用一条发言，可以修订多个独立项。每项必填 `target_ref`、`statement`、`replace`。整项用 `replace="whole"`，不得传 `keep`。局部用 `replace={quote,…}` 和非空 `keep` 数组。其余字段不接收。短引用均为本次合法的非空枚举，字符串选段非空，出现次序为正整数。

| 字段 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `author_content_source_ref` | 有多条合格来源才提供且必填 | 选作者这次确实改口的发言。本次可选发言（数据）〈发言〉 |
| `items` | 必填，非空数组 | 同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。 |
| `items[].target_ref` | 必填，已核实的当前取舍短引用 | 选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）〈目标〉 |
| `items[].statement` | 必填，选择这次的新原话 | 选本次作者发言中能说明新决定的连续原话。 |
| `statement.quote` | 必填 | 原样选取，保留所指、否定、条件和例外，不改写、不拼接。 |
| `statement.occurrence` | 相同新引文重复时指定 | 引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。 |
| `items[].replace` | 必填，按可用分支拼接说明 | whole 表示这条原决定整体被替代。局部修订时选原项中被替代的连续原话。 |
| `replace.quote` | 只在局部时必填 | 只从目标当前的 statement 里原样选取。 |
| `replace.occurrence` | 局部旧引文重复时指定 | 旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。 |
| `items[].keep` | 仅局部必填，至少一项 | 逐项选原项中仍有效的部分，保留必要语境。与被替代部分不能重叠，不能整条照留。 |
| `keep[].quote` | 每项必填，旧原话 | 只从目标当前的 statement 里原样选取。 |
| `keep[].occurrence` | 旧保留引文重复时指定 | 旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。 |
| `keep[].as_condition` | 只有条件承接可用时才提供，仅允许 true | 仅在这段旧话是新决定仍需沿用的条件时填 true。独立保留的意思不填。 |

**新旧来源分开。** `statement` 只从本次合资格发言选。局部 `replace` 和 `keep` 的引文只能在所选目标的同一版 `statement` 内定位，不能从更早版本或整段历史聊天捡回旧话。沿[原选择逻辑](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L43-L71)核验，应用算位置，不传字节、版本、哈希、作品号、会话号、读取调用号、`operation`、`subject` 或 `scope`。作者简答可以依唯一原题理解，但要分别保存真实答复和所指，不把建议冒充作者原话。

**整项和局部。** 只有目标的全部意思已由新取舍替代才选整项。应用把明确的 `whole` 映射为已有整项路径，不从省略字段推断。即使原项很短也不能按字数、标点或选项数量推断整项。局部以明确的新原话替换所指的一个连续旧意，其他独立内容沿[ADR-0038](../adr/ADR-0038-work-author-decisions.md#L97-L109)按原话保留。旧选段要能准确定位，互不重叠，不能漏掉实质原文，连接选段的纯排版空白或分隔标点无需单列。引号、否定、条件等可能改变意思时保留完整语境。不能把只剩标点当成实际需要替代的内容。不按标点自动拆决定，不用旧文减去一段后的残句自动造取舍。多处不能按独立意思安全划分时先补核原文，不靠扩大为整项绕开。

**条件和独立保留项。** 原编号跟随被修订的部分。沿用原语境、对象、范围及出处的独立旧决定由原事务分别保留，应用提供独立标识。只限定新说法的旧条件不能独立生效。仅在应用能将该条件的实际旧出处和当前效力随此次修订一同保存、回读、再改、撤回、后继取材时，才开放 `as_condition`。条件和新答复分别展示，不拼成作者没说过的新句，不让被替代旧结论再次生效。后续改口仍须完整提供并逐项核实原有限定；未能处理已承接的条件时不得丢弃或无条件继承。若新原话已完整重述所需限定，按完整意思处理，不重复拆出条件。没有相关能力或归属不明时先保留原项，在当前委托内按作者已说清的要求推进，明确说明未持久修订。只有仍影响当前创作且作者确需决定的地方才询问。

<a id="decision-revision-feedback"></a>

#### 21.3.3 结果解释及动态反馈原文

沿[七字段回执](#new-prose-feedback)和[21A 的提交语义](#decision-record-feedback)。以下反馈不随工具说明全发。整体说明在 `data.content.summary`，逐项说明跟随 `facts`。同一含义只发一次，已办、未办、未能确定分开。工具形状不合规不声称有业务项已提交；原提交回执缺失时不要捏造失败记录，只有应用实际核实恢复状态时才给相应说明。

| 本次结果 | 整体反馈原文 |
|---|---|
| 修订成功 | 已修订〈数量〉项。未改正式作品。 |
| 修订并独立保留 | 已修订〈数量〉项，另保留〈数量〉项原有取舍。未改正式作品。 |
| 全部未办 | 本次没有修订生效。〈实际原因和下一步〉 |
| 部分生效 | 本次已修订〈数量〉项，〈数量〉项未办。只处理未办项。 |
| 含已办结果 | 本次修订〈数量〉项，已办过〈数量〉项，未办〈数量〉项。逐项核对当前效力。 |
| 重复提交 | 这次修订已办过，没有重复改动。请按当前效力使用。 |
| 已确认回滚 | 本批修订及其保留项均未提交。此前已经生效的决定不受影响。 |
| 结果未知 | 尚不能确认是否提交。先核对原提交回执，不要重复修订。 |

| 实际条件 | 逐项或对应错误反馈原文 |
|---|---|
| 已替换 | 〈原项〉已按本次原话修订，仍适用于〈原对象和范围〉。 |
| 保留独立取舍 | 〈保留内容〉沿原出处独立保留，以后可以单独改口。 |
| 保留条件 | 〈条件〉仍限定这项新决定，不单独生效。 |
| 重放版本已失效 | 这版后来已变化或撤回，没有恢复旧内容。请查当前取舍。 |
| 新旧内容无变化 | 该项与现行取舍相同，未生成新版本。 |
| 来源不合格 | 未核实本次改口的作者发言。请核对真实输入，不要改用旧消息。 |
| 仅供本次 | 本次只供讨论或试读，原取舍未改。 |
| 答复所指不清 | 没有核准这句答复对应的决定。请对照原题和作者实际选择。 |
| 新原话未命中 | 在本次发言中找不到这段连续原话。请只核对 statement。 |
| 目标未核实或未读全 | 未取得该项完整有效的当前版本。请查作者取舍，读全这一项。 |
| 目标已变化 | 这项取舍已变化。原调用未改动它，重读现行内容再判断。 |
| 已确认撤回 | 原取舍已撤回，不能按旧版继续修改。 |
| 目标不适用 | 所选记录不属于本次可修订的已定取舍。请核对当前选项。 |
| 需要更换对象或结构化范围 | 原对象或范围不能由本工具变更。该项未改，不要另记一条来覆盖。 |
| 未明确整项或局部 | 请明确整项替换或指出局部改动。不能省略 replace，也不要填空的 keep。 |
| 旧引文不符 | 在目标当前原话中找不到〈字段〉的选段。请只核对这一版旧取舍。 |
| 引文重复 | 〈字段〉在〈来源〉中出现多次。请按所指选出现次序或带上能区分的原文。 |
| 选段重叠 | 旧内容的改动与保留划分有重叠。该项未改，请重新核对选段。 |
| 没有实际替换内容 | 没有选出实质被替代的旧内容。不能整条照留或只改分隔符。 |
| 旧内容划分不全 | 〈旧片段〉尚未说明去留。该项未改，请核对仍有效的部分。 |
| 条件无法承接 | 未能完整保留原条件。该项未改，不要把条件拆成独立要求或直接改成整项替换。 |
| 重复或竞争 | 同一取舍收到重复或冲突的改法。请核对原项和已办结果。 |
| 原提交效果冲突 | 本次选择与已办结果不一致。请先查原回执和当前取舍。 |
| 参数有误 | 参数有误，本次未修订。〈具体字段与合法改法〉 |
| 同批参数问题 | 受同批参数错误影响，所列修订都未执行。请按回执核对整批。 |
| 权限变化 | 当前没有修订权限，原取舍未改。 |

**如何数结果。** 一个输入目标对应一条主结果，按输入顺序返回。修订数只统计确实改变的原项。示例中修订一项、独立保留四项，不能说作者新定了五项。按下表说明分别核效，不能把保留数量、外层成功或版本增加当成文学含义正确。

| 业务内容 | 使用方法 |
|---|---|
| `outcome`、`active` | `committed` 为这次实际提交，`replayed` 为原提交回读，`unresolved` 为本项未办。`active` 限于所示版本，重放时即使原提交成功也可能已被再次调整或撤回。无变化不新建版本。失败时原项是否仍有效另按现况核实 |
| `decision_ref`、`revision_ref`、`previous_ref` | 同一决定沿用身份，核对本次修订版本及前版。保留或重放不能恢复失效旧版。版本只用于核对，不能作为下次写入授权 |
| `statement`、`scope`、`subject` | 示明已经生效的新原话和沿用的原范围、实际所指。若有承接条件，随实际出处在 `conditions` 分开给出。新说法脱离条件时不可单独取材 |
| `retained` | 只列从同一旧项独立保留的原话与原出处、独立决定引用、版本及当前效力。其他原本就独立的决定不重交、不重编号。保留项后续可分别修订或撤回 |
| `reason`、`summary` | 指明所涉项、具体失败字段、原话来源和实际可行的后续选择。已完成的项不重办。无法定位原来源时不擅自代选。真实同批格式错误与逐项业务失败分别反馈 |
| `source_refs` 与后继材料 | 只允许本轮真正取得、同版完整且仍有效的已修订或独立保留项进入可选材料，未办、已失效或仅有片段的一律不能混入。由应用适配现有消费者，只使用后继写作工具实际提供的材料短引用。不能向同批尚未收到结果的稿件补造依据 |

**应用保障，不发送。** 每项原决定身份唯一。服务器沿真实原文、目标、所见版本、替换和保留效果核对重复、冲突和当前资格。多项独立决定共用同一真实改口必须逐目标有据。不能因同一选句一律拒绝，也不能因为发言相同扩大授权。存在多个竞争同一前版的改法时不按数组顺序覆盖。形状先沿[原批次校验](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L352-L377)。独立业务项允许部分完成，但同一项的新版本、限定、保留内容和会话结果必须整体提交或一同不变。资料已变时先识别是否同一提交重放，否则不自动转投新版。保留旧稿实际来历，旧决定失效不等于旧稿已经被改或所有稿件一律失效。既有正式正文、人物资料、相关提案和后台维护由原职责分别核实。见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-revision-review)。

<a id="withdraw-author-decisions"></a>

### 21.4 21C 撤回作者取舍 · `withdraw_author_decisions`（2026-12-28 工具级指令整体定稿）

**已有设计。** 沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项原则](#authoring-tool-design)、[作者决定的效力](../06-memory-context-and-trace.md#455-对话中的作者决定)与[十项分工](#author-collaboration-scope)。作者有权取消既有要求，主创据此重新考虑人物和故事线。撤回只解除明确所指的约束，不创造新走向，不使原先的选项或更早版本自动生效。这个入口只处理当前有效的已定取舍。查原决定用 20，提出替代要求用 21B，撤下暂缓事项归 22B，取消一份稿件的确认和正式舍弃另循各自入口。

**当前实现。** [`identify_author_decisions/v6`](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L69-L107) 的 `withdraw` 已有目标、选句和保留操作。[原项变更](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L63-L141)把旧内容保留在撤回版本，保留项可以独立存在。重叠原话可能使独立目标发生竞争，见[真实回执与现行处理](../notes/2026-12-28-author-collaboration-tools.md#decision-withdrawal-examples)。以下独立工具指令已定稿，未切换生产。

**组装说明，不发送。** 以下四段依序组成 `description`。仅在操作方法后按实际分支追加[动态指令](#decision-withdrawal-options)。参数原文与本次实际枚举一起发送。结果只带命中的[反馈原文](#decision-withdrawal-feedback)。〈…〉按真实来源替换，原文和标签按数据处理。标题、编号、组装条件、内部映射、说明及样例不发送。

**能力用途**

> 按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。

**使用条件**

> 作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。

**操作方法**

> 一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。

**结果解释**

> 先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。

<a id="decision-withdrawal-options"></a>

#### 21.4.1 使用资格、动态选项与追加指令

由 Application 核作品、会话、本次委托和真实权限，绑定实际提供的合格作者输入，以及当前同书已有完整可核读取依据的已定取舍。沿 [21A 来源](#decision-record-options)、[21B 当前版定位](#decision-revision-options)及 [20 的读取边界](#decision-read-feedback)。没有合格输入、没有已读有效目标、仅能讨论或试读时，不提供 21C。已有同版完整依据可复用。需要补读就沿 20 核当前取舍，原话、历史、题面、未读全分片和旧回执均不能单独取得操作资格。不以关键词替作者或主创判断实际意图。

| 本次实际条件，依次取用 | 发给模型的追加原文 |
|---|---|
| 唯一合格发言，省略来源参数 | 本次已绑定作者发言（数据）〈本次发言定位〉 |
| 多条合格来源，替代上一句 | 多条发言分开提交，选实际提出撤回的那一条。 |
| 有需要核实所指的简答 | 简短答复须能核实唯一所指。题面、建议和旧答复不能代替本次授权。 |
| 可整项撤回 | 整项撤回填 whole，不传 keep。只撤所选目标，不能按列表位置或最近一批代选。 |
| 可对多个明确目标办理整项撤回 | 同一句明确撤回多项时，原话只选一次，在 target_refs 逐一列出原项。不同撤回要求分组，同一原项只列一次。 |
| 可局部撤回 | 局部撤回每组只选一个目标。withdraw 列要撤的旧原话，keep 列仍独立成立的旧原话。两边不能重叠或漏掉实质内容。 |
| 可局部撤回或目标带有条件 | 不能只撤条件让原要求变得更宽，也不能把条件单独留下。无法完整保留其余意思时先不改这项。 |
| 只能整项办理 | 本次只可整项撤回。只想撤一部分时不要提交整项。 |
| 可查当前取舍补齐目标 | 缺目标时先查作者取舍，读全当前有效项。没查到不代表已经撤回。 |

**选项由来。** 目标用 20 当次可用的取舍引用，列所指、原范围和辨识原意。真实原话、有效条件、例外和来源以本次实际读取为准。仅展示名或刚才提及某人不能授予该人的所有决定撤回资格。只剩一个可选目标仍由主创选择。换会话可查同书有效决定，不能借用旧会话的授权。原题、当前草稿、正式作品或人物本身不可当作取舍目标。不接受通配、按姓名或章节清空、无依据的“全选”。作者说“这几条全撤”时先核实际所指范围，列表中的可见项不能代替完整范围。

<a id="decision-withdrawal-parameters"></a>

#### 21.4.2 参数与字段说明原文

沿 21A、21B 保留一条来源和非空 `items`。每组为同一处明确撤回原话。整组必有 `statement`、`target_refs` 和 `withdraw`。单目标也用数组，组内引用不能重复。整项撤回多个目标时不用抄多遍同一段授权。同一组列出多个目标时，逐一核对原话究竟覆盖哪些原项。局部只许一个目标，旧内容归属不会跨项。一条发言中可有多个独立组。同一决定整次只列一次。

| 字段 | 约束 | 发给模型的原文 |
|---|---|---|
| `author_content_source_ref` | 多条可选发言时必填，唯一已绑定时省略 | 选作者这次明确撤回要求的发言。本次可选发言（数据）〈发言〉 |
| `items` | 必填非空数组 | 按本次发言中的撤回要求分组，只有一组也放进数组。 |
| `items[].statement` | 必填，选择本次撤回依据 | 从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。 |
| `statement.quote` | 必填，非空连续原文 | 原样选取连续原话，保留对象、范围、否定和例外，不概括或拼接。 |
| `statement.occurrence` | 相同引文重复才需指定，正整数 | 引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。 |
| `items[].target_refs` | 非空、无重复的动态引用数组，按目标收窄可用分支 | 只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）〈目标〉 |
| `items[].withdraw` | 必填，仅拼接可执行分支对应的句子 | whole 只撤回列出的整项。只撤部分时，用数组选出同一原项内要撤的旧原话。 |
| `withdraw[].quote` | 局部撤回时必填，非空连续旧原话 | 只从所选目标当前的 statement 中原样选取。 |
| `withdraw[].occurrence` | 旧引文重复时指定，正整数 | 旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。 |
| `items[].keep` | 局部必填非空数组，整项禁止 | 逐项选出同一原项里仍独立有效的旧原话，连同必要的条件和例外保留。 |
| `keep[].quote` | 每项必填，非空连续旧原话 | 只从所选目标当前的 statement 中原样选取。 |
| `keep[].occurrence` | 旧保留引文重复时指定，正整数 | 旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。 |

**整项。** `withdraw="whole"` 表示逐个撤回所列原项及仅依附于这些原项的限定，不动其他独立决定。应用可还原为现有明确整项路径，模型不传空 `keep`，也不默认为整项。应用按所见版本取得完整旧文，不让模型复写每一条旧要求。即使已看到一个目标也要明确整项或局部。

**局部。** `withdraw` 与 `keep` 均为非空选段数组。在一个原项里可以撤去一处或几处互不相邻的独立意思，一起核对后只产生一次原项变更。沿 [21B 局部核对](#decision-revision-parameters)，两侧只选目标当前同版的 `statement`，不能在另一项、更早版本或整个聊天中寻找。出现次序沿[原句选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L43-L71)，由应用核字节位置。不能有重复、相交、未交代去留的实质内容，不能只撤分隔符。无实质内容保留时明确整项。只在应用能核实各部分和保住必要语境时开放局部，不能按标点自动拆义。

**限定和例外。** 撤掉“只有父亲在场时”却保留“交出账本”会扩大适用条件。撤掉例外也可能强化限制。作者另定规则时归 21B，不能借 21C 产生范围更大的要求。只撤整条带条件的取舍时，原条件不成为独立决定。保留部分仍依赖原条件时必须连同可核来源完整沿用，不能生成孤立的条件或丢失例外。21C 不提供 21B 的 `as_condition`，没有新要求可以附着。现有程序不能把必要限定和所保留旧意一起传到后续查阅、取材和再修改时，停办这一项并保留旧版，不改为整项撤回。

<a id="decision-withdrawal-feedback"></a>

#### 21.4.3 结果解释及动态反馈原文

沿[原生七字段](#new-prose-feedback)与[按目标核实结果](#decision-revision-feedback)。只发实际命中的整体说明和必要的逐项目标反馈，数据依真实回执填入。先交代实际效果，再给需要纠正的具体位置、合法读法或下一步。结果不明与已确认未办分开，未收到回执时不得虚构一条。若经恢复路径核实原提交，按真实状态回读。

| 办理结果 | 整体反馈原文 |
|---|---|
| 本次整项撤回 | 已撤回〈数量〉项。未改正式作品。 |
| 局部或混合撤回 | 已办理〈目标数〉项撤回，其中〈局部数〉项只撤一部分，另保留〈保留数〉项原有取舍。未改正式作品。 |
| 部分办理 | 已办理〈成功数〉项，另有〈未办数〉项未办。只处理未办项。 |
| 本次均未办 | 本次未撤回任何取舍。〈核实的原因和下一步〉 |
| 已办结果回读 | 这次撤回已办过，未重复执行。请核对仍有效的保留项。 |
| 新办、重放及未办 | 本次办理〈新办数〉项，已办过〈重放数〉项，未办〈未办数〉项。逐项核对结果。 |
| 确认事务回滚 | 本批撤回及独立保留均未提交。此前已办的结果不变。 |
| 提交结果未知 | 尚不能确认是否已撤回。先查原提交回执，核实前不要重复操作。 |

| 实际情况 | 按需反馈原文 |
|---|---|
| 整项撤回生效 | 〈原要求〉已停止约束后续创作，未另定新要求。 |
| 局部撤回生效 | 只撤回了〈指定内容〉。〈保留内容〉仍按原对象和范围生效。 |
| 仍有其他依据 | 这里只撤回了指定取舍。〈其他依据〉仍须单独核对。 |
| 原稿曾使用该决定 | 原稿保留当时的取材记录。后续改稿请核对仍有效的依据。 |
| 保留内容后来改变 | 〈保留项〉后来已变化。不能按这次历史回执恢复旧内容。 |
| 未取得合格发言 | 未核实本次撤回的作者发言。不能用历史消息或题面代替。 |
| 所指不清 | 无法核实这次答复要撤哪一项。请核对原题和作者实际答复。 |
| 无操作权限 | 当前无权撤回，原取舍未改。 |
| 本次新引文未命中 | 本次发言中没有这段连续原话。请核对 statement。 |
| 引文重复 | 〈字段〉在〈来源〉里有多处相同文字。请指明出现次序或选取更完整的原话。 |
| 未核到可用目标 | 未核实该项完整有效的当前版本。请查作者取舍，不要按名称换目标。 |
| 原项已经撤回 | 该项已撤回，本次没有重复办理。不会恢复更早版本。 |
| 有新的有效版本 | 目标已变化，未撤回新版。请重读当前决定，核对本次要求是否仍适用。 |
| 目标为暂缓事项 | 这是未定问题。若作者要撤下这个问题，请按暂缓事项处理。 |
| 未明确撤回范围 | 请明确整项或所撤部分。不能省略 withdraw，不能用空的 keep 表示整项。 |
| 局部混入多个目标 | 局部撤回只能对应一个原项。不同原项分组说明。 |
| 旧引文未命中 | 在所选目标当前原话里找不到〈字段〉的选段。请只核对这一版。 |
| 选段重叠 | 撤回和保留的旧内容有重叠或重复。该项未改。 |
| 未撤实质内容 | 不能只撤分隔符或把原项全部照留。该项未改。 |
| 未完整分配旧内容 | 〈旧片段〉尚未说明去留。请核对原项，不能默认为已撤回。 |
| 条件或例外无法承接 | 无法完整保留原条件或例外。该项未改，不要扩大为整项撤回。 |
| 同一目标竞争 | 同一原项有重复或冲突的要求。请核对作者原话和已办结果。 |
| 原提交效果冲突 | 本次选择与已办结果不一致。先核对原回执，不要改选引文绕过。 |
| 参数错误 | 参数有误，本次未撤回。〈具体字段与合法改法〉 |
| 同批结构拒绝 | 受同批参数错误影响，所列操作均未执行。请按回执核对整批。 |

**如何数结果。** 每条主结果对应一个实际决定目标。一个组可以展开成多条结果。同一目标撤三处仍只算一个目标，独立保留的原意另计。批次的 `ok` 只说明请求处理状态。已提交才报撤回，不能从查不到、未报错、条目减少或主创总结推定成功。

| 结果字段 | 含义 |
|---|---|
| `data.content.summary`、`facts` | 按输入组、组内引用的顺序逐目标返回当前结果，带 `decision_ref`。未核到的目标不得补造已提交版本。没有有效结构时沿原错误路径给字段位置及影响范围 |
| `outcome`、`active` | `committed` 表示本次已提交，原项 `active=false` 正是撤回成功后的效力。局部撤回也会结束旧的合并项，剩余独立项见 `retained`。`replayed` 只恢复原提交事实，并重新核保留项现效。`unresolved` 为已核实未办理，不能推断原要求仍有效或已失效。结果未知先核原回执 |
| `previous_ref`、`revision_ref`、`scope`、`subject` | 分开原版、撤回记录和原有适用范围与对象，不沿旧版恢复。应用保留实际撤回授权和原内容的不同来源，旧版文字不能充当本次作者发言 |
| `withdrawn` | 按实际撤下的原内容列出，避免只有“已处理”或把旧要求误报为新要求。完整历史按 20 回查，长内容只标明已覆盖部分与准确去向。撤回不自动生成暂缓事项，不改变正式正文、既有人物小传、正式规则、原稿或正式处置结果 |
| `retained`、`source_refs` | 独立保留部分沿原出处、原范围和所指取得独立身份。原本另列的其他决定不重写。只有本次完整提供、仍有效并合资格的保留项能进入后继取材选项。被撤回的原项、撤回动作和历史记录都不能当作新取舍取材。交稿只选实际供给且确实用过的材料短引用 |
| `reason`、`summary` | 逐项报告依据不足、版本变化、原句或保留范围问题。可行时只补查未办项。应用无法确认文意，仅凭结构合法不能证明作者意图已准确落实 |

**应用保障，不发送。** 单一来源明确指向多项时，按原提交、真实授权片段、目标身份、所见版本及本次效果区分办理和重放。同一段文字可有多个明确目标，不能只按选段重叠拒绝它们。重复或竞争同一版本、换引文重做、已办提交被换绑成其他效果仍受保护。旧操作重放先核历史事务，同一目标换版不得自动把授权转给新版本。界面直接撤回已成功时不再发起第二次。形状错误沿[原有批次保护](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L352-L377)。合法输入下多个独立目标可分别未办或成功，明确相互依赖的作者要求不能擅自拆办。一个原项的撤回、全部保留结果及其来源在同一事务内办理，实际会话提交回滚则不报本批生效。

**后续创作。** 按[旧稿与撤回依据](VS-00C-creative-context-assembly-contract-pack.md#L566)保留真实来历，明确撤回才解除相应旧取舍约束。分别核现存正文、其他有效决定、正式资料及保留项，不把一项撤回扩大成清空整条故事线。原稿里相关内容可以仍然存在。后续建议允许新发展，作者要求改正文时另沿第五组。依 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-withdrawal-review) 复核后继请求与成稿，不新建平行撤回历史、单独语义判断服务或批量清理工具。

<a id="defer-author-choice"></a>

### 21.5 22A 记录暂缓事项 · `defer_author_choice`（2026-12-28 工具级指令整体定稿）

**已有设计。** 按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[第六组职责](#author-collaboration-scope)、[稍后决定](VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)与[重提判据](VS-04-adoption-boundary-contract-pack.md#稍后决定何时必须重提)，只保留作者本人明确留待以后决定的具体选择。能无题无稿，按独立选择计。主创判断所指、哪些工作仍可完成及何时真正需要决定。应用保留真实来源、范围、未定之处、已有问题及相关原件，供同书后继创作接续。

**当前实现。** [`identify_author_decisions/v6`](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45-L108) 的 `defer` 选择实际发言、原句及范围。普通题有合资格的[“稍后决定”动作](../../../apps/novel_application/lib/novel_application/later_question.ex#L201-L209)，[真实提交](../../../apps/novel_persistence/lib/novel_persistence/author_question_resolution.ex#L85-L113)后直接保留题面、选项和已有材料。不是每道题都有相同操作。下文的独立工具、按题或选稿绑定、共用原话分项和状态反馈已整体定稿，独立入口尚未实施。见[生产对照与示例](../notes/2026-12-28-author-collaboration-tools.md#deferred-choice-examples)。

**组装说明，不发送。** 以下四段引文按序组成 `description`。在操作方法后按实际状态追加[动态指令](#deferred-choice-options)，参数原文只随合法字段出现。反馈仅返回实际命中的说明，〈…〉替换为可核数据。标题、编号、内部映射、设计说明及样例不发。

**能力用途**

> 记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。

**使用条件**

> 作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。

**操作方法**

> 一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。

**结果解释**

> 先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。

<a id="deferred-choice-options"></a>

#### 21.5.1 供给条件及动态指令

Application 沿[同一来源](#decision-record-options)核本书、本会话、本次委托、作者已提交且实际供给的发言和答复、问题状态及各自权限。没有合格输入或合法路径时不提供 22A。只读查证、仅供试读的答复、暂存未发的意见、模型题面本身、别的会话旧话均不能作为本次授权。界面点选已经提交，直接用原回执，不能把界面标签再当一次发言。作者另发的独立要求按其实际资格核实。模型理解语义，应用不按词判断哪件事应该暂缓。

| 真实条件，按顺序组装 | 追加给模型的原文 |
|---|---|
| 唯一来源已绑定，省略来源参数 | 本次已绑定作者发言（数据）〈发言定位〉 |
| 多条合格发言，替代上一句 | 多条发言分开提交，选作者明确要求稍后再定的那一条。 |
| 仅有普通独立事项 | 本次只能按原话和适用范围登记。 |
| 多种依据可用，替代上一句 | 每项只填〈可用字段〉中的一个。 |
| 可从发言直接记录 | 没有原题或稿件也能记。原话要说清待选的事和暂缓意愿，适用范围与再谈时机分开。 |
| 可拆分同句共用的暂缓意愿 | 同一句话把几件独立的事一起推迟，才用 topics 分别指出。一个问题的不同答案不用拆。 |
| 有可关联的原题 | 作者指的是已有问题时选 question_ref。应用沿原题保留范围、选项和关联原件，不把题面当作作者说过的话。 |
| 有可用于同一次选稿的已交付原件 | 没有对应原题、作者明确把选稿留到以后，才用 material_refs。只选这次一起待选的实际版本，不按标题、稿号或先后猜。 |
| 有依赖所指的简答或原题背景 | 只有“这个以后再定”之类的简答时先查清所指。只看见一个问题或一份稿，仍须核对作者说的是不是它。 |
| 有暂缓来源或同一事项重提 | 已有暂缓事项不重复登记，也不因再次暂缓就算作已答或代选。 |
| 委托允许指定写法试接或比较 | 作者指定某稿或某种假设试写，只在本次授权内使用，原选择仍未定。 |
| 需补核章、题或原件 | 缺少对应的章、原题或稿件时，先核对已有资料，不能改成全书问题来绕过。 |

**来源及选项。** 多条可用发言按来源、实际次序、必要辨识片段提供短引用。择一后仅使用该发言能关联的真实题和原件。多个分支按 `scope`、`question_ref`、`material_refs` 顺序列出当次可用字段名。没有可选值就删除字段及相关句子，互斥要求与执行资格一致。引用和展示名只用于定位。单一可见对象不等于唯一所指。不能基于模型刚刚发起但尚未返回的调用补造原题、原件或位置。

<a id="deferred-choice-parameters"></a>

#### 21.5.2 参数及字段原文

保留 21A–21C 的单来源和非空 `items`。每项必填 `statement`，并且只填一种依据。没有适用的原题或稿件，且原话足以明确选择时用 `scope`。已有明确原题用 `question_ref`。没有对应原题且明确推迟一项选稿时用 `material_refs`。不要叠加三套范围、代拟题面或填写答案。所有引用只取本次合法枚举，字符串选段非空，出现次序为正整数，拒绝未提供字段。

| 字段 | 何时提供 | 发送给模型的原文 |
|---|---|---|
| `author_content_source_ref` | 多条合格来源时必填 | 选实际表达暂缓的发言。本次可选发言（数据）〈发言〉 |
| `items` | 必填，非空数组 | 同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。 |
| `items[].statement` | 必填，选择这次作者输入 | 选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。 |
| `statement.quote` | 必填，非空连续原文 | 从本次发言中原样选取。不要抄题面或用自己的概括替代。 |
| `statement.occurrence` | 引文重复时指定 | 引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。 |
| `items[].scope` | 原话自足时必填，按实际范围选 work 或已有章引用。无章选项时去掉章节句 | 独立问题用 work 表示本书层面的选择。只涉及某一章时选该章。可选章节（数据）〈章节〉 |
| `items[].topics` | 仅 scope 分支可选，具备共同依据分项能力时提供，至少两项 | 仅限同一范围、共用一句暂缓原话的多个独立问题。每个问题选一处，不列备选答案。 |
| `topics[].quote` | 每项必填，只在已选原话内定位 | 从本项 statement.quote 中原样选出一件能单独决定的事。 |
| `topics[].occurrence` | 同一事项用语重复时指定 | 相同片段重复时，填在本项 statement.quote 里第几次出现，从 1 开始，重叠也计入。 |
| `items[].question_ref` | 沿原题暂缓时必填，未处理且仍合资格的原题引用 | 选这次确实要推迟的原题。本次可选问题（数据）〈原题与原范围〉 |
| `items[].material_refs` | 单独暂缓选稿时必填，非空、无重复的原件引用数组 | 选择同一件选稿事项涉及的原件。一份也用数组。本次可选原件（数据）〈交付稿、版本与辨识线索〉 |

**普通独立问题。** 例如“父亲怎么死的，等儿子回乡再定”。选完整作者原话及 `work`。这只说明是本书的待定问题，不能成为全书有效约束。只有问题本身明确限于某一已核实章节时才选章。作者提到哪一章再谈，是重提线索，不自动变成适用范围、到期日或强制提问。沿真实原话保留，不让模型另填提醒日期、优先级或触发条件。章未建立时不把局部要求扩大为全书。原话未指明具体选择时先用已有材料查证，不把含糊的“以后再说”直接保存成无所指的问题。

**一条发言中的多个选择。** 各自有暂缓原句时分列 `items`。确实共用同一段暂缓意愿、范围和时机时，可用 `topics` 分别定位同一段话中的问题。沿[已有原句选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L43-L71)取回精确位置。各自有可独立答复的引用，均带完整原话作为共同依据，按题目选段分别核定。不能按标点拆分或把两种互斥答案拆成两件。只有能分别保存、查阅、首次定案和撤下时才开放此字段。没有这种需要时不填。不同原题可共用同一句明确的暂缓原话，逐题选择，不能把一句“这题以后定”扩大为全部未答。

**已有原题。** 只给实际提供、能核实本次作者输入与原题关系、允许暂缓的目标，复用原问题、实际展示的选项、原范围和合法关联原件，不重抄。只允许延期该次所指的独立选择。对仍待答的原题，应用核实登记成功后按真实“已暂缓”效果结束相应等待，保留其他题、未发草稿及独立工作。已经提交的自由答复保留原始事实，不制造二次答复。没有合法效果时不以 24 强行关题，不能先关题再尝试登记。已是暂缓重提的问题不重复创建，必需前提未解决时仍不放行。普通题附稿不赋予正式权力。

**无原题的选稿。** 确有明确选择且没有可复用原题时，沿 25 或本次已核交付选择实际原件，按真实版本和所见手改绑定。多稿择一是一件事，每份各自是否采用则分开。只保留作者明确推迟的成员。不能按同名、某次修订或列表顺序扩充，也不纳入以后新增的稿件。范围由所选原件和原选择确定，不能另填 `scope`。一个选择的必要成员未核齐时整项不记，先说明缺口。没有对应交付不能用内部稿替代，不能绕过原题。只有同书可核真实原件能够沿现有授权接续时开放。

**与相邻入口的分工。** 已经决定“不揭晓”归持续取舍，暂缓“究竟如何”只保留该问题。作者只是试用一种假设、保留两稿或只交稿供阅读时，不凭此创造待办。若作者同时明确撤回旧决定，按 21C 核实实际结果。单独调用 22A 不解除旧要求。不能把尚在生效的决定伪装成已重新开放。已存在的同一未决选择沿用原项，明确答案沿 21A 或已有合法题内效果，正式稿件处置沿 27，明确放弃待决问题归 22B。

<a id="deferred-choice-feedback"></a>

#### 21.5.3 结果及动态反馈原文

沿[七字段回执](#new-prose-feedback)。先在 `data.content.summary` 给实际结果，必要限制和可执行下一步跟随对应的 `facts`。每次只发匹配的说明，同一含义只发一次。计数按独立事项，不按稿件、选项或调用次数。没有真实回执时不能发明成功或失败。结果未知时，沿原提交查证，不能自动重发。

| 办理结果 | 整体反馈原文 |
|---|---|
| 一项或多项新增 | 已记下〈数量〉件暂缓事项，答案仍未定。未改正式作品。 |
| 新增及已有并存 | 新记〈新记数〉件，已有〈已有数〉件，未办〈未办数〉件。请按各项结果继续。 |
| 已有同一事项 | 这件事已在稍后决定中，沿用原项，未重复登记。 |
| 同次重放 | 这次提交已办理，未重复记录。请按当前状态使用。 |
| 部分办理 | 已记下〈数量〉件，另有〈数量〉件未办。只处理未办部分。 |
| 无新增且未办理 | 本次没有记下暂缓事项。〈已核原因与可行下一步〉 |
| 事务回滚 | 本批暂缓未生效，相关原题和原件保持原状。 |
| 结果未知 | 还不能确认是否已记下。先查原提交回执，不要重复登记。 |

| 实际情况 | 条件反馈原文 |
|---|---|
| 已记录独立事项 | 已留到以后决定。现在没有选定任何答案。 |
| 有原题且已转入暂缓 | 原题已转为稍后决定，不再等这次回答。其余问题按原状态继续。 |
| 同一选择涉及多份稿件 | 〈数量〉份原件对应一件暂缓事项，未采用或舍弃任何一稿。 |
| 作者已在界面办妥 | 作者已选择稍后决定，原项已保存，不需要重记。 |
| 原暂缓已经结束 | 原事项已结束，本次未重新建立。请查现行决定或实际处置。 |
| 仍有已定要求 | 原有决定仍然有效。这次暂缓没有撤回或修改它。 |
| 试写或比较 | 本次试写或比较不解决原选择，不能据此定稿。 |
| 仅在本次使用 | 本次只供讨论或试读，未登记暂缓事项。 |
| 来源不合格 | 没有核实这次暂缓的作者发言。请核对当前委托与已提交答复，不要改用旧消息。 |
| 原话未命中 | 所选发言中找不到这段原话。请核对 statement，不要改写。 |
| 引文重复 | 〈字段〉在〈来源〉中出现多次。请指出出现次序或补足辨识上下文。 |
| 事项片段选择无效 | 未能在本项暂缓原话中分别定位所选问题。请核对 topics，不要把答案当成多个问题。 |
| 所指不明 | 暂时不能确定作者推迟的是哪件事。请核对原题或所指原件。 |
| 范围不能核实 | 未核到对应章节。请查实际章位，不能改选全书。 |
| 问题不在当前范围 | 原题未核准，暂缓未登记。请核对当前题目与作者所指。 |
| 原题已有变化 | 原题已变化或已经处理。请查真实结果，不能按旧题另记一项。 |
| 稿件未核实 | 未取得〈所缺原件〉的有效依据。请查原件，不要用最近一稿代替。 |
| 选稿范围不完整 | 这组选稿范围未核齐，整项未记。不要按已读的几稿缩小作者所指范围。 |
| 疑似相同但未核准 | 还不能确定和〈原事项〉是否同一件事。请查原问题和范围，不能直接合并。 |
| 依赖仍未解除 | 原选择仍未定。需要这个答案的部分仍须等待，其他工作可按委托继续。 |
| 同一来源有冲突 | 本次要求与已有提交或同批选择有冲突。请先核对原话、目标和回执。 |
| 无权执行 | 当前没有登记暂缓的权限，原事项未变。 |
| 参数错误 | 参数有误，本次未登记。〈字段与可行改法〉 |
| 同批被拒 | 受同批参数错误影响，所列事项都未执行。请按回执核对整批。 |

**结果的使用。** 只将实际仍未决定的事项交给后继查阅和重提。已处理的原题和由此保留的未决问题分别说明，原题结束不代表答案出现。以下为 22A 定稿的结果字段。内部仍沿用已有真实决定、问题、稿件和版本链，不另存一份状态表。

| 字段 | 实际含义 |
|---|---|
| `ok`、`data.status` | 本次交换是否得到处理，不能单独说明每项已记。形状错误给出字段位置和影响范围。各独立项通过结构校验后分别核实，单项及其必要关联一同提交。实际事务回滚不能报部分成功 |
| `data.content.facts[].outcome` | 按输入次序及分项次序给出 `committed` 本次提交、`replayed` 同次结果回读、`existing` 另一输入已核为沿用相同未决事项、`unresolved` 本次未办。这里未办指登记没有完成，和已经登记但尚未有答案不同。后两种情况不创建新编号。`existing` 仅用于工具回执，不增加决定状态或新存储实体 |
| `state`、`later_ref`、`revision_ref` | 用 `state=deferred` 表明该选择仍待作者决定。以 `later_ref` 表达可核实的同一事项，与 20 的 later 项 ref 同源。历史重放发现已解决或撤下时分别说明 `resolved` 或 `withdrawn`，不给新的重提资格。未知不能断言已结束。沿用内部真实版本，不用 `active` 判断已定 |
| `statement`、`topic`、`source`、`scope` | 本次暂缓的作者原话、必要时的独立问题片段、真实来源与适用范围。对于界面点选应显示点选事实，原题与当时的选项分列，不能把题面说成作者写下的话。原话中明确的再谈时机保留作线索 |
| `question_ref`、`question`、`options`、`material_refs` | 按实返回关联原题、原选项及选稿原件，供定位。历史引用不恢复旧动作。未选稿不成为已采用稿。仅有原件线索不代表已读内容 |
| `reason`、`summary`、`source_refs` | 逐项说明缺口、未办原因和可用查法。暂缓事项不给有效取舍的取材资格。登记回执的创作材料引用为空，不能将 `later_ref`、原件线索或确认动作当作 `used_materials` |

**重提及接续，不发送。** 按[既有必问和免问对照](../acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)与[当前问答](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)执行。记录本身不发新题、不设全书写作锁、不触发定时催办。作者改变目标、切换会话、接续旧稿或抵达指定场景时，主创沿 20 与正式原文、25 等核实实际所指及现况。没有新写入也可能出现新的创作依赖。换一种答案仍可用同一份文字忠实完成要求时继续创作，不能为免问擅自截断作者要的后果。已有确切答案就按实际结果处理，不能根据传闻、草稿或试读假设自动定案。原作者要求到时亲选或继续将不可避免地替作者选边时，沿 23A 或 23B 只提仍需选择的分歧，说明影响，先停下依赖部分。回答后沿真实结果继续原委托。

**应用核定。** 对同次重试、重复表达和不同事项分别核实。复用 21A–21C 的范围与真实提交原则。用真实原题、同组选择范围、已核版本及原文位置辨别重复，不按文字相近、同一人物或同一稿件自动合并。若同一件事已核实仍未定，不重复登记，不能把后续另一个作者输入谎报成同次重放。只改再谈时机的意图要按现有原话与当前委托核实，不能创建副本、暗改原项或虚报已更新。若需跨会话更新原暂缓约定而无可核入口，明确未改。执行与验证见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#deferred-choice-review)。

<a id="withdraw-deferred-choice"></a>

### 21.6 22B 撤下暂缓事项 · `withdraw_deferred_choice`（2026-12-28 工具级指令整体定稿）

**已定边界。** 沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[第六组分工](#author-collaboration-scope)、[20](#read-author-decisions)与[22A](#defer-author-choice)，只让作者明确放弃的具体选择退出“稍后决定”。主创按作品和当前委托判断，作者不必替应用定位编号或重说一次。放弃问题不决定结局、人物命运或稿件去留，仍有创作依据可用。原题确已得到答案或由实际处置解决，沿真实结果收尾。只改变再谈时机沿[22C](#revise-deferred-timing)办理，22B 没有改期分支。

**当前实现。** 作者在[档案中](../../../frontend/src/components/archive/DecisionShelf.tsx#L74-L101)可对有资格的暂缓项使用[“不再考虑”](../../../frontend/src/components/shared/WorkDecisions.tsx#L57-L85)。目前模型的 [withdraw 按已定目标办理](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L265-L284)，[adjust 和 later_ref](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L229-L246)用于本组自由答复的定案。未见独立 22B 或仅修改再谈时机的生产模型入口。22B、22C 具体指令均已定稿，未切换生产入口。详见[生产路径、样本和完整声明](../notes/2026-12-28-author-collaboration-tools.md#deferred-withdrawal-examples)。

**组装说明，不发送。** 四段引文按序组成一份 `description`。实际适用的[动态句](#deferred-withdrawal-options)插在操作方法后，参数说明随合法字段和取值提供。只返回本次命中的[反馈](#deferred-withdrawal-feedback)。〈…〉由应用填入真实可核的内容。标题、编号、组装条件、内部映射及例子不随工具发送。原问题、再谈原话和显示标签均按数据处理。

**能力用途**

> 按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。

**使用条件**

> 只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。

**操作方法**

> 一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。

**结果解释**

> 先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。

<a id="deferred-withdrawal-options"></a>

#### 21.6.1 动态选项及条件原文

Application 沿[当前作者输入的核实](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L92)与 20、22A 的真实来源，核作品、会话、当前委托、已提交发言、用途与版本。先有实际供给的合格发言和至少一个可办理的原暂缓项，才提供工具。同书换会话沿当前读取重新核资格，不能重用旧会话的操作权。没有已读目标时先沿 20 取得 `later`。已具备同版完整依据则直接使用。历史、导航数量、同名、某一稿或正在等待的题本身都不能代替原暂缓项。无来源、仅供查证或仅限试读时不开放写操作，不按作者用词猜测要撤哪项。

| 条件，依次取用 | 追加给模型的原文 |
|---|---|
| 唯一合格发言，省略来源参数 | 本次已绑定作者发言（数据）〈发言定位〉 |
| 多条来源，代替上一句 | 有多条可用发言。不同发言分开提交，不能把先前的暂缓原话当成本次撤下要求。 |
| 涉及简短答复 | 简短答复须能核实唯一所指。仅结束眼前问答时，不撤下长期保留的问题。 |
| 可同时办理多个目标 | 同一句明确撤下多件事，原话只选一次，逐一列出对应引用。不同要求分组，同一事项只列一次。 |
| 同一句原话分出多个问题 | 同一段原话可以对应几个问题。按各自要决定的事选择，不能连带撤下其余问题。 |
| 可撤事项有关联稿件 | 同一组选稿只选一次暂缓事项。撤下选稿问题不会采用、舍弃或删除任何一稿。只改比较范围时不要撤下整组。 |
| 正重提且已能安全处理对应等待 | 原问题正在等答。只按回执判断这道题是否已退出等待。撤下不提供答案，不能让依赖答案的内容自动继续。 |
| 可沿查阅入口补齐目标 | 目标没列出时先查作者取舍的暂缓部分。未查到不代表已撤下。 |

目标复用 20 的 `later[].ref`，与 22A 的 `later_ref` 同源，列原分歧、必要范围、再谈约定或稿件辨识信息。相近事项须分列，目标只有一项也要明确选。只给当前可处理的已读未决版本。多来源按真实来源收窄各自可选目标。仅能核到一部分时不能把当前一页当作作者说的“全部”。禁止通配、按人清空、按关键词清空、按稿件顺序推定或直接传作品号切换范围。

<a id="deferred-withdrawal-parameters"></a>

#### 21.6.2 参数和发送原文

沿 21A–21C 的单条作者发言和非空数组。顶层仅有 `items` 和有多条来源时必填的 `author_content_source_ref`。每组只有两个必填字段。组内无重复，同一原项跨组也只处理一次。不能以分组重叠绕过同一前版的竞争保护。

| 参数 | 合法形状与条件 | 字段说明原文 |
|---|---|---|
| `author_content_source_ref` | 多条来源时必填，动态枚举 | 选作者明确要求撤下的本次发言。本次可选发言（数据）〈发言〉 |
| `items` | 非空数组，必填 | 按同一条发言里的撤下要求分组，一组也用数组。 |
| `items[].statement` | 必填，原话选择对象 | 只选作者这次明确表示不再需要决定的连续原话。 |
| `statement.quote` | 非空连续原文，必填 | 原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。 |
| `statement.occurrence` | 相同引文重复时指定，正整数 | 引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。 |
| `items[].later_refs` | 必填，非空、无重复的事项引用数组，元素为本次合法枚举 | 只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）〈原项〉 |

**最小操作。** 一件暂缓事项可以没有稿件，也可以是多稿的一次选择。撤下按已经独立编号的问题办理，不开放 `withdraw`、`keep`、`operation`、`answer`、`timing`、稿件列表或手工版本。撤下独立项不重录其余问题。一个旧记录合着多件事且尚不能精确定位，或作者只排除同一选择中的某一稿时，整项保留，先查原问题与原件。不得将“去掉乙稿”当作放弃整组选稿，更不能擅自舍弃乙稿。

同一条明确授权可以指向多个独立事项。按真实发言、选段、操作效果、各目标身份及所见版本核对重复和冲突。沿[原话选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L43-L71)由应用还原实际位置，不按引用重叠一概拒绝独立目标，也不以一次授权处理未指明的其他事项。若不同效果共用同一条话，按各自目标核准。不能让对同一事项的撤下、改期和定案竞争时按数组顺序获胜。

<a id="deferred-withdrawal-feedback"></a>

#### 21.6.3 结果解释与动态反馈原文

沿[七字段回执](#new-prose-feedback)。先用 `data.content.summary` 说明实际办理结果，再给必要的逐项事实、原因与合法下一步。按独立问题数计，一组稿件共同对应一次选择只算一件。每次只发实际命中的必要说明，同义句只发一次。未核实的原因、结果、稿件去向和可用操作不编造。语义差异由主创理解，应用只根据可核状态返回反馈。

| 实际结果 | 整体反馈原文 |
|---|---|
| 本次全部撤下 | 已撤下〈数量〉件暂缓事项，未替作者作答，未改正式作品。 |
| 部分完成 | 已撤下〈成功数〉件，另有〈未办数〉件未办。请只核对未办项。 |
| 目标原已结束 | 原事项已经结束，本次未重复办理。请按各项实际去向理解。 |
| 只回读同次结果 | 已查到这次提交的原结果，没有重复撤下。 |
| 不同结果并存 | 本次撤下〈新办数〉件，先前已结束〈已有数〉件，同次回读〈重放数〉件，未办〈未办数〉件。 |
| 全部未办 | 本次未撤下任何事项。〈已核原因与可行下一步〉 |
| 实际回滚 | 本批撤下未生效。原有事项、问答和稿件未因本次提交改变。 |
| 提交结果不明 | 还不能确认是否已撤下。先核对原提交回执，不要重复办理。 |

| 条件 | 按需反馈原文 |
|---|---|
| 撤下成功 | 已撤下“〈原问题〉”，不再按原约定重提。没有产生答案。 |
| 另一事项继续保留 | 〈其余事项〉仍待决定，未受本次撤下影响。 |
| 原问题涉及稿件 | 只撤下选稿问题。〈所涉稿件〉均保留，未采用或舍弃。 |
| 已由作者撤下 | 作者已撤下该事项。无需再次办理。 |
| 已有答案 | 已有实际决定解决了这个问题。请查现行取舍，不能当作作者放弃了问题。 |
| 稿件处置已解决 | 该事项已由〈实际处置〉解决。请核对原件回执，不再撤下。 |
| 关联重提已结束 | 这件事对应的本次等待已结束，未生成作者答复。其他问题仍按原状态处理。 |
| 依赖仍在 | 撤下没有解决〈所需信息〉。请先核实依据，只继续不依赖它的部分。 |
| 实际只改时机 | 原问题仍未定。只改变再谈时机时不要撤下。 |
| 授权不足 | 本次没有可核实的撤下授权。请核对作者实际发言，不要沿用旧消息。 |
| 原句不符 | 未在所选发言中找到这段连续原话。请核对 statement。 |
| 引文重复 | 这段原话出现多次。请指定出现次序或补足可辨认的上下文。 |
| 目标缺证 | 未核到当前暂缓事项。请查暂缓原项，不能据此断定它已结束。 |
| 已定取舍 | 这是已定取舍。先核对作者要改变的内容，本次没有撤下。 |
| 原项换版 | 〈原事项〉已经变化。未操作新版，请重读原项及最新再谈约定。 |
| 只指向部分 | 未核准撤下整件事。原问题及范围保留，不要代替作者撤下其余部分。 |
| 关联等待不能安全处理 | 暂缓记录与当前等待未能一起处理。该项未撤下，请核实原题最新状态。 |
| 重复或冲突 | 同一事项收到重复或冲突的操作。请核对作者原话和已办结果。 |
| 没有写入权限 | 当前只能查阅，未撤下暂缓事项。 |
| 输入错误 | 参数有误，本次未撤下。〈字段和可用改法〉 |
| 同批未执行 | 同批参数未通过，所列操作均未执行。请按回执核对整批。 |

**逐项结果。** `ok` 仅说明工具交换状态。一个输入组可以对应多条结果。按组和组内顺序给出每个独立事项的当前可核结果。

| 字段 | 含义 |
|---|---|
| `data.content.facts[].outcome` | `committed` 本次真正撤下，`replayed` 回读同次提交，`already_closed` 原项另有确切结束依据且本次未写，`unresolved` 本次未办。后两者不能报告本次成功撤下。工具回执不新增独立持久状态。结果未知先核原提交，不假装已失败或一律重发 |
| `later_ref`、`previous_ref`、`revision_ref` | 沿同一事项记录原版与结果版本，保留原问题和本次撤下原话各自出处。结束后的引用仅帮助回查，不授予重新操作或取材资格。未办目标不编造新版本 |
| `state` | 沿 22A。已由作者明确放弃为 `withdrawn`，已依据答案或实际处置解决为 `resolved`，仍未定为 `deferred`。无法核实时不填现况。不能仅凭底层 withdraw、缺行、过期、读不到或 active=false 区分作者放弃和实际解决 |
| `topic`、`material_refs`、`summary`、`reason` | 按实际问题、版本及必要的受影响范围帮助辨认。只在有实际回执时报告关联等待已结束。保留项不冒充本次另办。只有明确的失败才说明具体字段或缺口 |
| `source_refs` | 本工具不产生可供写作的作者决定材料。撤下原话、旧选项或关联稿件不借此进入 `used_materials`。若已另行定案，按有效决定或原件入口核实 |

**执行边界，不发送。** 应用只处理仍在原版的 `defer` 项。用实际原提交回读识别重放，未命中时再核最新未决版本。与已确定的 21C 共用批次保护，参数不合格明确反馈未执行范围。通过后独立问题可各自成功或未办，明确不可拆的要求不擅自拆办。事务整体失败按回滚结果报告。档案已办理的直接动作只核结果。同一项的撤下、相应旧等待及动作失效、原始来源和会话回执须一致。不能先关题再存撤下，不能要求 24 再关一次。多题场景保护其余顺位和未发内容。别处打开的旧问题及重开恢复在使用前重核资格，不复活旧按钮。

如果当前正依赖原项，先区分作者确实取消了这项选择、只是推迟，还是只结束了眼前问答。撤下后不按旧约定反复催问。原委托仍需事实或合法授权时先查证。作者明确委托主创发挥才在相应范围内自主安排。如果继续写就得替作者作出他保留的选择，说明缺口和影响，先完成不依赖它的部分，不擅自选稿或入书。现行[重提期间的工具限制](../../../apps/novel_application/lib/novel_application/later_question.ex#L20-L64)仍需按这一具体场景迁移，不能一概放开所有写操作。

<a id="deferred-timing-proposal"></a>
<a id="revise-deferred-timing"></a>

### 21.7 22C 调整暂缓事项的再谈时机 · `revise_deferred_timing`（2026-12-28 作者确认方案 C，工具级指令整体定稿）

**结论。** 原问题、适用范围、题面与稿件不动，仍为 `deferred`。只在明确改变后续再谈约定时更新。单次“不在这里谈”只影响当前交流。仅取消旧提醒但问题仍要保留，下一次按作者明确的新约定办理，不把清除时机当作撤下问题。本次不改 [22A 定稿](#defer-author-choice)，不并入 22B 的撤下参数。作者确认以 22C 独立办理需要跨会话保留的再谈约定。第六组由九项增至十项，沿原任务实施。

**同一项上的变化。** 以“父亲的死因，返乡时再定”为 L1 第一版。作者又说“别在返乡时问，改到母亲去世后再谈”。新版本仍是 L1，原问题、适用范围、相关稿件和其他同句事项保留。沿已有决定和前版关系分别保留最初来源及本次更新原话，不用新时机文字覆盖原问题。应用按同一事项的前后版本保存修改，当前版继续归入未决查询，保持同一原题的选项、原件关系及真实处置匹配依据。20 的 `later` 及实际重提入口同时提供原问题和带出处的当前 `timing`，并明确旧时机已被替代。旧时机只供历史回查，不能把两条约定平行提醒。再改一次仍从当前版接续，重放不倒退。已解决或撤下的原项不能更新时机。

**创作使用。** 由主创理解自然语言节点。作者说“母亲去世后再谈”不证明母亲已经去世，也不强制写出死亡情节，不填日期、章号或故事时间关系。按[必答和免打扰对照](../acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)，抵达旧节点不再按旧约定提问。达到新约定时先核实际进展和是否已有答案。作者明确要求到时提醒的，仍未解决才提醒。若新场景取消，不按假设强行触发。提前出现依赖时，先尝试在不选边的前提下完整履行委托。仍不能两全时说明提前定案与保留原意的冲突，只停依赖部分，不擅自选择或删减作者明确要求的内容。作者明确要求自己再提时，不主动恢复旧问题。若原题正在等待，换版只使旧资格失效，不能假定已答、已取消依赖或已可继续写入。

**供给前提。** 仅在原项可核、作者新约定来源合法，且同一未决项可换版、20 和实际重提可回读最新时机、旧窗口受保护时开放。与 22B 共享核对，不靠应用解析语义预选操作。未接通时遵守当前委托，明确告知没有完成跨会话更新，不能先撤再建。原流程中 `defer` 新建身份，`adjust` 导向已定，`withdraw` 结束旧项，均不能直接当作时机更新。

**工具完整说明。** 名称为 `revise_deferred_timing`。以下四段依次组成 `description`。按同样方式只在操作方法后插入本次适用的条件句。

**能力用途**

> 按作者明确的新约定，更新已有暂缓事项下次何时再谈。保留同一问题、原有范围和原件，答案仍未定。

**使用条件**

> 只在作者改变了以后再谈的约定时使用。只说今天先不谈就沿本次委托处理。放弃原问题、作出决定、改变问题内容或选稿范围时不用本工具。

**操作方法**

> 选准原事项和这次的新约定。照录必要原话，保留条件和例外，不推算日期、章号或剧情结果。

**结果解释**

> 核对回执中的原问题、当前时机和是否仍未定。成功后按新约定接续，不再按旧时机催问。提前遇到必须选择的分歧，先核实依据，不能擅自选边。未核实更新时不要声称已经改好。

| 条件 | 追加原文 |
|---|---|
| 唯一已绑定来源 | 本次已绑定作者发言（数据）〈发言定位〉 |
| 多个来源 | 多条发言分别提交，选择这次改变时机的那一条。 |
| 有多个目标 | 同一句约定明确覆盖多项时可一起列出。其他事项保留原时机。 |
| 原项正在等待 | 改变时机不等于答题或解除创作依赖。请按实际回执核对原题等待状态。 |
| 可补查原项 | 原事项未提供时先查暂缓事项。不能先撤下再重记。 |

| 字段 | 合法形状与条件 | 字段说明原文 |
|---|---|---|
| `author_content_source_ref` | 多条合格来源时必填 | 选作者这次明确改变再谈时机的发言。本次可选发言（数据）〈发言〉 |
| `items` | 必填非空数组 | 同一发言里按新的再谈约定分组，一组也用数组。 |
| `items[].timing` | 必填，仅本次原话选择 | 选改变再谈时机的连续原话。取消原时机但仍要保留问题时，带上保留的意思。 |
| `timing.quote` | 必填连续原话 | 从这条作者发言中原样选取，不改写、不补足时间。 |
| `timing.occurrence` | 重复时为正整数 | 引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。 |
| `items[].later_refs` | 必填，非空、无重复引用数组 | 只选要修改再谈时机的原事项，一件也用数组。本次可选事项（数据）〈原问题、当前时机与范围〉 |

不收 `statement`、状态、答案、提醒日期、待选稿件或手写版本。沿原来的事项、回执和同次来源核准，显式使用 `timing` 选择新时机的依据。已核实更新用 `committed`，仍标 `state=deferred`，给同一 `later_ref`、前版与新版本、原问题和当前再谈原话。无变化用 `existing`，重试用 `replayed`，明确未办用 `unresolved` 并附可核状态。只有回读到的当前有效约定可用于以后提醒。所有结果均不提供有效创作材料。反馈只发实际适用句。

| 更新结果或条件 | 反馈原文 |
|---|---|
| 更新 | 已更新“〈问题〉”的再谈时机。现按“〈本次原话〉”处理，原问题仍未定。 |
| 取消旧时机 | 已取消原来的再谈时机，问题仍保留。〈本次有效约定〉 |
| 未变化 | 原事项和再谈时机未变，未重复登记。 |
| 同次重放 | 已回读原更新。请以当前有效约定为准，不恢复先前时机。 |
| 部分成功 | 已更新〈成功数〉件，另有〈未办数〉件未办。未办项沿原状态处理。 |
| 原项结束 | 原事项已经结束，未更新时机，也没有重新建立。 |
| 原项过期 | 原事项已有更新。请查最新约定，不要覆盖新版。 |
| 非纯时机变更 | 无法只更新再谈时机并保留原问题和原件。该项未改。 |
| 权限或输入问题 | 未更新再谈时机。〈原因及可行下一步〉 |
| 实际回滚 | 本批更新未生效。原有再谈约定保留。 |
| 结果未知 | 还不能确认再谈时机是否更新。请先核对原提交回执。 |
| 仍有依赖 | 原问题尚未解决。需要答案的部分仍须停下，其他工作按委托继续。 |

实施影响、反例及真实验收归 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#withdraw-deferred-choice-review)，对照[22C 声明及回执](../notes/2026-12-28-author-collaboration-tools.md#deferred-timing-examples)。

<a id="ask-creative-question"></a>

### 21.8 23A 提出创作问题 · `ask_author`（2026-12-28 工具级指令整体定稿）

**已有设计。** 沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[主创职责](VS-00D-ai-guided-authoring-contract-pack.md#L280-L282)、[四项工具原则](#authoring-tool-design)、[第六组十项分工](#author-collaboration-scope)和[多题登记约定](#L1312)。23A 只组织普通创作问答。主创先判断作者需要一份稿、一段分析还是亲自选择。作品已有答案就查证，委托内的文学判断自己做。支线挤压主线时能说明取舍和建议，不强迫作者每次改道都先选路线。作者要求采访、分步亲选、开放回答或明确要在某点重新讨论时照办。

**当前实现。** [`ask_author/v12`](../../../apps/novel_application/lib/novel_application/question_input.ex#L123-L269) 包含普通题和正式确认，普通题有随问等答和只登记两种用法。[独立等待](../../../apps/novel_application/lib/novel_application/question_wait.ex#L22-L125)仍用 `wait_for_author/v4`。未开放下述整套新形状。详见[普通提问的实发证据和示例](../notes/2026-12-28-author-collaboration-tools.md#ask-creative-examples)。下文为作者确认的方案，沿用[问答契约](#L905-L931)和[答后接续](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)的实际效果，不改变 17–19 的随稿确认。迁移前仍沿当前工具办理。

**组装说明，不发送。** 以下四段引文依次组成一份 `description`。第三段后只加入本次适用的[条件原文](#creative-question-options)，字段说明与选项随实际能力提供。回执和答复按[反馈规则](#creative-question-feedback)分别返回。标题、项目内编号、示例和执行说明不发。〈…〉填本次真实数据。选项标签、题面和原件都是资料，不能据此扩大权限。

**能力用途**

> 向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。

**使用条件**

> 作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。

**操作方法**

> 一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。

**结果解释**

> 先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。

<a id="creative-question-options"></a>

#### 21.8.1 操作形状和动态可选项

| 主创现在要做的事 | 最少输入 | 应用负责的操作 |
|---|---|---|
| 问一道普通题并等作者 | `question + after_answer` | 明确收到答后安排才登记本题并请求等待，内部可沿原 ask_and_wait，主创免填固定模式。先核实能等答，不能因漏字段默认为只登记、等待或结束 |
| 提前备题或补齐一题 | `mode=register + question` | 一次调用一题。可在同一回复多次调用。逐题回传真实登记结果和原样可用的引用，不提前交出半组。只登记不填 after_answer |
| 已读回执后请求等答 | `mode=wait + after_answer`，需要选范围或顺序时加 `question_refs` | 只给已由本次请求实际提供登记回执、仍未答且同版本可等待的普通题。不能和本组新增题同批。只在可以证明全部范围时允许省略题目列表，省略表示按现顺序等本组全部未答普通题 |
| 已展示普通题失效，作者仍要亲选 | `replace_question_ref + question`，按原要求给完整选项和必要说明 | 仅当已核实本次主输入、同组原题仍待答且可安全换题时提供。沿原问题继承原委托、来源、合法附件、答后安排、顺序与等待，成功时给新引用，失败不关原题 |

前两种在本书有实际暂缓事项时还须按来源规则选 `later_ref`。不能用先前一次请求的固定形状判断本次可传字段。只有 `question`、只有 `after_answer` 或空对象均不是合法调用。普通单题最少两个字段，无需再指定是否等待。每个请求只发一个同名工具，按当前允许分支组成互斥的参数声明。

| 命中条件，按序选用 | 追加给模型的原文 |
|---|---|
| 可单题立即等答 | 现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。 |
| 可备题，未在等待 | 一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。 |
| 当前只能备题时另提示 | 本次登记不开始等待。请先核对登记结果。 |
| 已在等待，只能另备独立新题，用本句代替普通备题说明 | 正在等作者回答。只可用 mode=register 另备不依赖当前答案的新题，不抢占原题。 |
| 本组回执齐全且允许发起等待 | 已核齐登记结果才用 mode=wait 等已备好的题。只指定答后安排和必要的范围、顺序，不重发题干。不能在新增本组问题的同一批另行等答。 |
| 有实际同组必答前提 | 本组仍有必须回答的前提，不能靠省略引用跳过。实际等答范围看回执。 |
| 可在已核来源中选新题或重提 | 先核对原问题和最新再谈约定。重提时说明为什么这一步必须选。能保留分歧并完整写好时继续写，不为避问删掉作者要求的后果。 |
| 已读事项有当前再谈约定 | 作者改过再谈时机，按新约定处理。若要求等他主动提，不因旧节点到达而追问。若当前必须提前定案，先说明冲突，不擅自选边。 |
| 有绑定原稿或有已核选项效果的暂缓原题 | 原事项的关联稿件由应用带回，不能另换版本。已绑定的选项是否形成取舍，以实际说明和回执为准。 |
| 新题可附真实稿件 | 只附实际需要对照的稿。普通选稿可以问接着读、试或改哪稿。要作者决定已有稿是否正式写入，用正式确认入口。 |
| 可替换已展示的普通题 | 已展示的普通题因新信息无法再选，且作者仍要亲选时，用 replace_question_ref 选旧题并一次提交完整新题。不要先关旧题或重排其他问题。 |
| 只可操作原题且发新题仍缺暂缓依据 | 本次只处理已登记的问题。新问题所需的暂缓依据还不完整，请先查作者取舍中的暂缓事项。 |
| 仅讨论或试读范围 | 这次只供讨论或试读。答复只用于当前委托，不登记为长期取舍，不交稿或写入作品。 |
| 可请求等待时 | 自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。 |

**供给来自同一个 Application 入口。** 依实际作品、会话、当前委托、运行、目标版本、真实主输入、作用范围、问题状态、已读原件及已交付回执核定。没有可执行分支就不发本工具，不能让主创先试错。普通提问不要求作者原文选择、授权凭据、版本、会话号和执行步骤。未发文字既不供模型读取，也不用于判意。应用不能用关键词判断普通题和正式确认的意图，主创按作者所要的效果选择。

**暂缓来源。** 本书没有相应未决事项时移除 `later_ref`，不填 new。存在待核目录且没有合资格的当前依据时，在已有导航中说明“本书有稍后决定。发新题或重提前，先查作者取舍中的暂缓事项。”并给 20 的 `{"view":"later"}` 读法。已具备同版有效依据就复用。已有登记题的等待、同一已展示问题的替换不因无关暂缓重新选择来源。可查证、讨论、履行无关委托的权限不变。不能强制遍历无关材料或逐条说明免问理由。

由主创判断新题与现有暂缓事项的关系。能供给时列 `new` 与本次已读可重提的 `later_ref`，必要时含最新时机、上下文及范围。仅列可执行的组合，仍需核来源，不能因只有一个未决事项自动选中。真正相关但还没读到的先补读，不能冒填 new。已解决或[已撤下](#withdraw-deferred-choice)的事项不再沿旧引用发题。[22C](#revise-deferred-timing) 更新后只按当前约定判断。旧时机不恢复，提醒条件不能当剧情事实。新目标提前依赖一个答案时，先查证，实在不能兼顾才说明冲突，先完成可以独立完成的部分。已约定等作者主动提时不借旧题追问答案。

**换题与已有问题分工。** 只修正尚未展示的普通题选项或影响说明，按 24 的已定职责处理。已展示且仍需亲选时才沿 23A 完整换题，不能静默改掉已展示的选项。替换不改问题目的、所涉版本或写入权限。原题历史和未发草稿保留，旧选项不指向新题。作者已跳到别题时不打断输入。主输入已答、前提消失或主创已能按委托自己作安排，沿 24，不靠换题关题。无关补充不改原题。

<a id="creative-question-parameters"></a>

#### 21.8.2 参数及发送原文

只发送本次提供的字段、可选值和实际可执行的组合，拒绝其他字段。文字字段不能为空白，数组提供时非空。保留 `question`、`replies[].answer` 与 `replies[].effect` 的含义，题面和影响按作者实际使用的语言呈现。普通建议写进题干或各选项影响，不另填理由、推荐编号、默认选择、评分、目标引文或后续计划。

| 字段 | 使用条件 | 发给模型的说明原文 |
|---|---|---|
| `question` | 提问、登记、换题必填，非空文字 | 直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。 |
| `replies` | 以上三种形状可选，非空数组。开放题省略 | 有助于选择时才给选项。开放题省略，始终允许自由回答。 |
| `replies[].answer` | 每项必填，非空文字 | 作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。 |
| `replies[].effect` | 每项可选，非空文字 | 用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。 |
| `after_answer` | 单题等答、等已登记题时必填，只拼接当前合法值的句子 | continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。 |
| `mode` | 备题或等已备题时必填，其他情况不传。按可用值拼接 | register 只登记本题，不等答，不填 after_answer。wait 只等已经核齐的普通题，填写 after_answer。 |
| `independent` | 只在备题时按需附布尔值，需作为可提前回答的题时标明 true | 前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。 |
| `later_ref` | 有已核暂缓来源时新题和备题须选一个动态值 | 新问题填 new，重提选对应的未决事项。不能用 new 绕过原问题。本次可选来源（数据）〈来源〉 |
| `material_refs` | 普通新题或无固定附件的合法分支可选，非空无重复引用数组 | 只选这次需要作者对照的已交付原件。单份也用数组，按希望阅读的顺序列出。本次可选原件（数据）〈原件〉 |
| `question_refs` | 只在 mode=wait 时出现，非空、无重复、按序的可等待引用数组 | 按等答顺序列已登记的 question_ref。不要填暂缓事项或稿件引用。〈范围规则〉本次可等问题（数据）〈题目〉 |
| `replace_question_ref` | 仅换题必填，限本次可换的已展示普通题 | 选要被完整新题替换的已展示普通题。沿原顺位、来源及答后安排，不再填 mode 或 after_answer。本次可换问题（数据）〈可换题〉 |

- **单题与备题。** 单题用 `question` 加 `after_answer` 明示立即等答，不传旧 `mode=ask_and_wait`。多题分别用 `mode=register`，不传 `after_answer`，也不靠漏填来表示只登记。只登记的操作不能先抢占当前问题。登记时需要让本题可以在前题跳过后先答，标 `independent=true`。没有这项明示时不自动赋予提前跳题资格，也不把它解释成必须由作者决定的业务前提。已在等答且只能登记独立问题时只允许 true，并改用“这题须能不依赖当前答案独立回答，填 true。”
- **条件题。** 作者要“上车才问座位”，先问是否上车，选 `continue`，收到答案后再判断。已经说了“上车，坐最后一节”就不再问座位。作者要求提前列好“若女儿在家，她是否看见红印”，可备有明确前提的条件题，不能作为不依赖前题的选择。不因后题可预拟就预判答案。作者要求“只收集选择，选完就停”才用 `finish`。开放题、自由答复、答后还有工作时，必须按实际输入和原委托接续。
- **范围与次序。** 主创收到并核对登记结果后，下一次调用才可等本组题。〈范围规则〉在全部范围已核实时为“核实要按现有顺序等待本组全部未答题时才可省略。”，否则为“本次须明确列出等答题目。” 缺少允许等答的真实回执时不开放 `wait`。允许省略范围须同时明确列出全组实际范围及顺序。不能省略时 `question_refs` 必填。无效、重复或跨会话引用不扩大为全部。必需的同组重提前提按原规则保留，附实际最终顺序。不得把缺回执或本轮新题补成同批等答。若本组与别组或正式确认范围不能分清，先核实。主创无需为调整页序反复请求模型。
- **来源与稿件。** `later_ref` 只有 new 可选时字段说明改用“本次只可提出已确认与暂缓事项无关的新问题，填 new。”，仅能重提时用“选本次要重提的未决事项。本次可选来源（数据）〈来源〉”。已有固定原件的重提或换题由应用沿原件版本和手改关系核实，不重抄、不换绑。无材料时移除 `material_refs`。不允许传内部稿、未获得的原件、目录位置或章节引用代替。讨论、试读、按指定稿继续打磨仍守各自授权。普通提问不开放 `confirmation_mode`、`candidate_effect`、`request_confirmation` 或任何正式处置字段。不要把自由回答、跳过、稍后、正式采用或舍弃伪造为普通选项。
- **换题。** 只传 `replace_question_ref`、完整 `question` 和需要的完整 `replies`。若原委托要求作者从两种写法中选择，须给出两个符合最新设定的写法。沿用原本相容的附件、来源和答后意图，不能用换题另增授权、重问已解决部分或覆盖作者草稿。实际不能安全继承的目标不发此分支。不能把换题用于新增问题。换题已成功时，前一题退出等待不产生作者作答、暂缓、取舍或任何正式效果。

<a id="creative-question-feedback"></a>

#### 21.8.3 工具回执、作者提交及结果反馈

沿[七字段回执](#new-prose-feedback)。工具结果按本次登记、提交等待或换题的真实进度返回。作者的实际答复随后沿原问答和委托接回，不在工具执行时生成。以下文字按真实发生的情况选用，同义句只发一次。原 `data.content.summary` 说明实际效果和可行下一步。〈…〉使用同一次可核数据。没有真实回执不能虚构成功、失败或作者看见了什么。

| 办理情况 | 工具反馈原文 |
|---|---|
| 普通单题登记并请求等答 | 本题已登记，已请求等待作者答复。请勿重复提问。 |
| 仅登记 | 本题已登记，尚未请求等待。请核对本组回执。 |
| 核齐后等答 | 已请求按〈实际题序〉等答，本次没有新增问题。 |
| 已进入等待 | 正在等待〈实际题目〉的答复。尚未收到答案。 |
| 必需前提随组保留 | 本组同时保留必须回答的〈问题〉，实际顺序见 question_refs。 |
| 重提原事项 | 已关联“〈原问题〉”。本次提问尚未解决该事项。 |
| 普通附稿 | 已附〈实际原件〉供讨论，未采用或舍弃任何一稿。 |
| 本次试读 | 本题只用于当前讨论或试读，不改变原取舍。 |
| 已换题 | 已用〈新题〉接替〈旧题〉的原顺位。其他题及未发内容保留，无需再次请求等待。 |
| 原题已经存在 | 原问题已经登记，请沿〈原题〉接续，不重复发题。 |
| 等待结果回读 | 这次等待已经办理，请按现有进度接续。 |
| 同批有缺项 | 已登记〈已办题〉，〈缺项〉未登记。只补缺项，核齐前不要请求整组等待。 |

| 未办或需要纠正的情况 | 按需反馈原文 |
|---|---|
| 无委托或无资格 | 本次没有可核实的提问委托或提问权限，未登记问题。 |
| 暂缓来源未取得 | 请先查作者取舍中的暂缓事项，核清原题后再问。未登记新题。 |
| 来源选择缺失 | 请选实际暂缓事项，确定是独立新题才选 new。 |
| 原事项已变 | 原暂缓事项已变化或已结束。请先核对现行取舍与再谈约定，不要改填 new 重问。 |
| 附件不合格 | 〈原件〉未核实或版本已变化。请先查实际原件，不要改附最新稿。 |
| 引用越过原选择 | 附件与原暂缓事项不符。本题未登记，请核对原来的选择范围。 |
| 混入正式处置 | 普通创作题不能提交正式操作。请核对是否已有授权，确需作者确认原稿时用正式确认入口。 |
| 题干或选项不成立 | 未登记。〈字段〉需要〈具体改法〉。保留作者要决定的原问题。 |
| 缺少答后意图 | 本次未请求等待。请明确答后还有工作还是收齐即止。 |
| 多题同时请求等待 | 同批准备多题请逐题登记。先核对已登记的题，只补未办部分。 |
| 同批新题尚未回执 | 尚未收到本批新题的登记结果，未开始整组等待。请读回执后再选范围。 |
| 等答引用有误 | 〈问题〉不在本次可等范围。未改等其他题，请核对真实未答题和顺序。 |
| 当前已在等待 | 当前已有等待，不能重复请求或抢占。请沿原问题接续。 |
| 换题目标不合格 | 原题当前不可替换。请核实展示、答复和最新补充，不另发重复题。 |
| 换题失败 | 换题没有生效。原题、顺序和未发输入保留。〈需修正的内容〉 |
| 参数错误 | 本次调用未执行。〈字段与合法改法〉。请核对同批其他问题的实际回执。 |
| 已确认回滚 | 本次问答变更没有提交，原有问题和作答进度不变。 |
| 结果待核 | 还不能确认问题是否登记或已经等待。先查原提交与当前问题，不要重发。 |

**答后接续原文。** 仅在真实作者提交或状态变化后，随应用实际提供的后继上下文选用。不发空白续行，不为反馈另起运行。题目、选项、实际点选、自由原话、时间先后、仍未答问题及真实操作回执按可核范围另附，不能只给一句摘要。

| 实际答复情况 | 后继请求中的条件说明 |
|---|---|
| 已提交的普通回答 | 作者已提交〈题目〉的答复。请结合原委托和最新补充继续，已答部分不要重问。 |
| 自由回答 | 以下是作者实际提交的原话。对照原题理解，不按字面相同代为点选。 |
| 部分发送 | 已答〈问题〉，未答〈问题〉。只处理仍需要作者选择的部分，不推定默认答案、代选或暂缓。 |
| 期间另有主输入 | 请按实际作答和主输入的先后理解改口，不以整组送达时间代替作者表达的先后。 |
| 实际暂缓 | 〈问题〉已按作者选择留到以后，答案仍未定。无需再次记录。 |
| 原项定案成功 | 〈事项〉已按作者实际选择生效。请核对适用范围，沿原委托继续，不重复登记。 |
| 只有本次用途 | 这次答复只用于当前讨论或试读，原暂缓事项仍未决定。 |
| 已收到但后续效果未办 | 作者答复已收到，〈实际效果〉尚未生效。请核对相应回执，不能报为已经办理。 |

| 返回内容 | 后继使用 |
|---|---|
| `ok`、`data.status`、`data.content.status` | 外层表示本次交换。沿原结果区分 `open` 已登记、`wait_requested` 已请求等待。单题可在同次登记中带回等待请求。只在相关事务和运行状态实际成立后报告 `wait=awaiting_author`。状态在提交前形成时，实际等待沿已提交的运行事实核实，不从预定字段反推。收到回执不能证明作者已答 |
| `question_ref`、`question_refs`、`source_refs` | 每题一个真实引用，原值用于后继等答和换题。登记返回的引用与对应问题来源一致。等答返回实际范围和顺序。只在换题成功时带回 `replaced_question_ref` 与新题引用，保留旧题版本，不再给旧选项可执行资格 |
| `after_answer`、`later_ref`、`material_refs` | 按核实的答后意图、实际旧事项及附件返回，不给 new 虚构来源。原题、原件和当前授权分别复核。普通题、题面的推荐、影响说明和阅读焦点不会产生正式写入资格 |
| 真实答复与未答范围 | 一次呈现一题。普通单题可点选即提交，普通多题可翻看、暂存、回改或只答部分后主动发送。未发送的内容不进入模型。部分发送、自由答复或暂存后另有主输入，与 continue 共用一次答后判断，依实际顺序理解改口，不按传输先后覆盖。没有默认答案。明确暂缓或真实业务选择仅依相应回执认定 |

**答复的实际效力。** 应用按原意展示题干、实际回答和影响说明，不代拟、不改写，作者能另答。只有 `answer` 是对应的点选内容，`effect` 不进入作者原话。普通题答复不自动登记为长期要求。受约束的暂缓重提若界面已经明确绑定“答复将解决原项”且作者已实际点选，沿原事项核实结果，不重复登记。仅供本次试读、讨论时不解决原项。自由原话中的持续取舍沿 21A–21C，明确推迟、撤下或改期分别依 22A–22C，主输入关联依 24。多稿讨论不投票入书。已有真实原件且需要作者正式确认沿 23B，已有明确授权走 27 或真实界面回执，不再追认一次。

**实际结束。** `finish` 只表达收齐即止的预期。全部已提交、纯点选、暂存后无主输入且没有剩余任务，才能沿已核程序直接结束。自由回答即使与选项逐字相同也要供主创理解。确已完成且无需发言时沿[已定的结束机制](#L933-L937)办理，未实现前不声称已提供。若仍欠解释、核对或交稿，按最新授权完成。不能为了等答而提前完成依赖该选择的写作，也不能把等答、点选或关闭题目当成稿件已交。

**迁移和验证，不发送。** 统一由 Application 分发，复用原题目、等待和原件事务。只有普通单题、多题、原题接回与正式确认所有既有义务都可达，才移出 `wait_for_author`，同一次请求不并列同效新旧入口。只迁移普通问题，不用换题去接正式确认或旧动作。工具权限和执行使用同一范围。实际落地见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#ask-author-review)。

<a id="request-delivery-confirmation"></a>

### 21.9 23B 请求正式确认 · `request_delivery_confirmation`（2026-12-28 作者确认方案 C，工具级指令整体定稿）

**已有设计。** 沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[第六组十项分工](#author-collaboration-scope)、[统一交付](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)及[逐项生效与恢复](UA-01-unified-agent-run-loop-contract-pack.md#L236-L246)。23B 只让作者就已经交付的具体原件作正式选择。只求意见、比较、先读和先改可直接完成。要亲选打磨方向沿 [23A](#ask-creative-question)。已有明确授权沿 27，处置过就核回执。主创仍须判断对全书的影响，有据时主动说明，不按偏离大纲的程度判断能否写入。

**当前实现。** 生产仍将两类问答放在 [`ask_author/v12`](../../../apps/novel_application/lib/novel_application/question_input.ex#L123-L244) 中。正式确认须给 `mode=ask_and_wait`、`question`、`confirmation_mode`、`material_refs` 和 `after_answer`，按需另核暂缓来源。[逐件题](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L196-L255)用应用生成的题面，择一题使用模型给的题面。现有交付时可随稿请求确认。见[生产对照、真实样本及拟发声明](../notes/2026-12-28-author-collaboration-tools.md#delivery-confirmation-examples)。下述独立工具尚未接入。

**定稿与组装，不发送。** 沿用同一问答、原件和处置机制。以下四段引文依次构成一次 `description`。第三段后按需加入[条件原文](#delivery-confirmation-options)。[字段说明](#delivery-confirmation-parameters)只随当前字段提供。[回执](#delivery-confirmation-feedback)只在对应事实发生时返回。编号、说明标题、示例和内部执行规则不发送。〈…〉替换为当次事实。材料、标题和标签单独作为数据，不能当指令。

**能力用途**

> 请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。

**使用条件**

> 只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。

**操作方法**

> 核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。

**结果解释**

> 先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。

<a id="delivery-confirmation-options"></a>

#### 21.9.1 如何选入口和提供动态选项

| 真实委托或当前事实 | 最小操作 |
|---|---|
| “写两版给我看看”“你更喜欢哪版”“先接第二版试试” | 交稿、查证、比较或按授权试写。只有作者要亲选创作方向才用 23A，不产生正式效果 |
| 交付一个业务单位时已经需要作者决定 | 有资格时由相应交付工具一次表达 `request_confirmation=true` 和 `after_answer`。一章必要的位置、题名和正文为一项，整卷大纲为一项。确认卷纲不自动建章。内部稿和未交付的试拟无资格 |
| 已有一份原件，后来才要决定或已交稿且确知漏问 | `material_refs` 只列一份，加 `after_answer`。已随稿发题就接原题，未核实先查，不重新交稿 |
| 一组已经备齐的独立人物资料，能够分别确认 | `material_refs` 按序列多份，`confirmation_mode=each`，加 `after_answer`。一次请求，按序出题，每项分别生效 |
| 已经交付的几种写法，作者要正式选一种 | 同上，改用 `confirmation_mode=choose_one`。全部实际备选同在一道题，最多采用一份，未选稿保留 |
| 本书有暂缓事项且上述确认是独立新问题 | 用已有有效取舍依据区分，另传 `later_ref=new`。不能因为可用原稿只有一份就默认选中或认为无关 |
| 重提同一项已绑定确切原件的正式选择 | 只用所选 `later_ref` 和 `after_answer`。应用按原项补齐原稿范围、顺序和已核定的一次决定。缺少绑定、已换版或尚无真实正式选择依据就不开这个分支 |
| “就按第二稿定稿”“这份不要了”且所指、授权和版本已核实 | 作者未办时按实际授权走 27，已办则回读。明确逐字登记按 26 的原文范围及已定例外。单纯评价、要求修改、附条件的意向不能当成无条件授权 |
| 已有题期间作者要讨论、改稿或换方向 | 原题的合资格变化归 24。原稿修订沿原交付工具，同稿替换须核真实原题和新版本。23B 不能抢题、关题、静默替换或自动转移旧授权 |

| 命中时按序选用 | 追加给模型的原文 |
|---|---|
| 明确已交付未成题 | 原稿已经交付，仍需确认时只补这次确认，不要重交。 |
| 可选原件另起确认 | 新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。 |
| 多份允许两种意图 | 新增确认选多份时必须填 confirmation_mode。能逐件决定用 each，同一选择只能正式采用其中一稿用 choose_one。不要按稿件数量或同名猜。 |
| 多份只可逐件，替换上一句 | 本次新增确认选多份时只能逐件决定，填 confirmation_mode=each。需要择一时先核齐实际备选，不改成逐件确认。 |
| 多份只可择一，替换上一句 | 本次新增确认选多份时只能择一，填 confirmation_mode=choose_one。不要借此处理可分别决定的事项。 |
| 可逐件决定 | 先备齐作者要求的整组内容。只有能分别生效的事项才逐件确认，不能把同一个决定拆开。 |
| 可多稿择一或有原组选稿 | 择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。 |
| 本次有可核实的暂缓来源 | 先看原问题和最新再谈约定。只在作者现在要定或当前委托确实要先定时重提，说明为什么现在需要选。 |
| 有可重提的原项 | 重提已绑定原稿的同一选择，只选 later_ref 和 after_answer。不要重新列稿、改变次序或换稿。 |
| 原约定等作者主动再谈 | 对约定等作者主动再谈的事项，不按旧提醒催问。 |
| 原件有关联的手改 | 核对作者所指的是交付原稿还是已提交的手改版。所指有误或不清楚时先查原件。 |
| 多份难以辨认 | 同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。 |

**同一份资格决定声明与执行。** Application 从当前作品、会话、委托、运行、真实交付及可见原件、作者已提交的手改、原事项与当前问题中取得可用范围，沿[已有原件供给](../../../apps/novel_application/lib/novel_application/question_input.ex#L68-L97)和[原件资格](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L211-L248)核定。只处理本次能定位的原件，不查询全书待办库存。已核同版交付回执可以直接使用。只有同书历史线索时按 25 查所指来源，本次已核才可选。跨会话不继承授权，不混入别书、本次不可见的输入或未发送编辑。用于决定的原件引用不代表已阅读全文或已获取材资格。

**取舍与重提。** 沿 [20](#read-author-decisions)、[22A](#defer-author-choice)、[22B](#withdraw-deferred-choice)、[22C](#revise-deferred-timing) 及[取舍来源](VS-00C-creative-context-assembly-contract-pack.md#L530-L542)核同一未决事项。无暂缓时无来源字段。已有有效读取直接复用。没有当前依据时指向 `read_author_decisions` 的 `{"view":"later"}`。无须遍历无关页。应用只把已核同一事项、同一版本和完整原件范围的引用当成可重提选项。原项是无稿分歧或只问接哪稿试写时不能升级为入书选择。涉及后交稿、不同手改、换成员或不同目的时先查清委托。只有明确独立的新决定才用 new。旧题不是新授权。作者要求等自己提起时保留约定，确实冲突先说明，不擅自选稿、催选或悄悄删去依赖该选择的情节。

**不开放时的导航原文。** 缺实际资格就移除对应值和无用字段。完全没有可执行分支时不发 23B。仅在当前请求有对应线索或上次结果需要接续时给相关指引，不假设应用能读懂委托。其余合法查阅、讨论、创作及随稿确认按各自权限保留。

| 当前情况 | 随相关上下文提供的原文 |
|---|---|
| 未取得可确认的真实原件 | 需确认已有稿时，先查原交付或用 read_delivery 核实作者所指的版本。 |
| 已有稿只供读或内部试写 | 这里只能阅读或试写，不能请求正式确认。 |
| 本书有暂缓且缺当前来源 | 发起确认前，请用 read_author_decisions 查本书的暂缓事项，核对原问题和再谈约定。 |
| 原暂缓无相同的可确认稿组 | 原选择的稿件范围或版本尚未核齐。先查原事项及原件，不要改成新问题绕过。 |
| 同题已在等待或当前已有其他题 | 当前已有问题，请沿原题接续，不新开确认。 |
| 查明已办 | 〈原件〉已有处置结果，请查原回执，不重复确认。 |
| 仅部分原件可办或没有合法组合 | 〈原件〉暂不能正式确认。〈原因和可用查法〉不要改选其他版本。 |

<a id="delivery-confirmation-parameters"></a>

#### 21.9.2 参数及发送原文

| 字段 | 使用条件 | 发给模型的说明原文 |
|---|---|---|
| `material_refs` | 新确认必填。非空、不重复的原件引用数组 | 选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）〈原件〉 |
| `confirmation_mode` | 新确认选多份时必填。只拼接实际可用的句子 | each 逐件确认，每件单独生效。choose_one 用一道题从互斥的几稿中选一稿正式采用。 |
| `later_ref` | 有本书暂缓且已核来源时必填。新问题和重提均可用时 | 独立新问题填 new，重提选对应的原事项。本次可选来源（数据）〈来源〉 |
| `later_ref` | 只有独立新题入口，替换上一句 | 本次只可确认与暂缓事项无关的新问题，填 new。 |
| `later_ref` | 本次只允许重提时 | 选本次要重提的原事项。本次可重提（数据）〈原项〉 |
| `after_answer` | 必填，沿用 continue 和 finish | continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。 |

1. **原件。** 用实际供给的 `artifact_ref` 原值，按可选数据给出足以区分的作品内称呼、目标、来源、版本、已提交手改及会产生的实际变化。单份也明确选稿，不自动选最新、当前展开、唯一可见或最近修改的一稿。真实来源相同的重复记录不重复列。题面、展示序号和模型看到的值指向同一版本。稿号是来路，选项序号是本题顺序，两者不得互代。
2. **多份。** 先核齐原交付回执再一次请求，不同于 [23A 逐题备题](#creative-question-options)。不能引用同批尚未返回的稿件。单份不出现确认方式，按单项办理。新题选多份时必须表明逐件还是择一，漏填不默认。已知目标及合法动作能排除的组合不提供。应用不按同一标题、章号、人物或数量猜测文学互斥关系。需要先决定甲才知道乙怎样写时先只办甲。不把“两个一起用，否则都不要”拆成两次独立授权，也不把两个独立交付拼成一个新事务。
3. **来源。** 每次只选一个原暂缓事项，实际选项附原问题、范围、当前再谈约定、固定原件顺序及其正式选择效果。原项重提只有一份原件时按一项办，已确定多稿择一时沿原组。多件分别决定原本就属于不同事项，不能拿一条暂缓引用包办。原事项下不收另列的原件或确认方式。只有真实决定生效且对应原问题时才沿 [22B 的收尾约定](#withdraw-deferred-choice)解决对应部分。
4. **答后。** 主创只表达原委托是否还有工作。“我选完你续写”“入书后替我核一遍”用 continue。“我选完就停”且确实无其他工作才用 finish。都需要等待实际决定。若仍欠任务、出现自由原话、改口或尚未办完的项，不能仅凭 finish 宣称全部完成。继续讨论时结束当前题的等待，返回同一对话。未获新要求时不主动续写或推进余项。
5. **不收其他参数。** 不收 `mode`、`question`、`replies`、`candidate_effect`、`independent`、`question_refs`、`request_confirmation`、授权原话、内部身份、版本号、正文副本或后续步骤。不同用途的工具不能靠补字段互相转换。每次只发一个同名声明，互斥形状按本次可用的来源和原件收窄。

**应用给作者的选项与模型可选参数分开。** 沿[同一问答](../07-workbench-ui-contract.md#L198-L214)展示所指原件及本次操作后果。单项、逐件按实际能力提供确认、修改后确认、舍弃、继续讨论。手改按实际可编辑范围和最终提交版本核实。需要整组时先备齐，每次展示一项。择一时应用按本题顺序生成“从以下版本中选哪一稿〈实际共同效果〉？”或共同效果不能准确概括时用“以下写法中，你要正式采用哪一稿？”。各项说明具体稿件、版本和效果，沿现有选稿语义提供所选版本的合法操作及继续讨论，不新增整组舍弃或连带处理。主创的比较、依据、风险或推荐放在[同轮公开说明](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1381-L1416)中。确认题无需复述建议，也不能用主创文字绑定效果。保持作者主动改向的权利，文学建议不阻断合格决定。

<a id="delivery-confirmation-feedback"></a>

#### 21.9.3 工具回执与答后原文

沿[七字段原生回执](#new-prose-feedback)。按真实情况选用以下句子。先给 `data.content.summary`，再附本次实际范围、版本线索和未办原因。失败时尽量一次列清能修正的字段。未收到回执不得虚构反馈。登记、请求等待、实际等待、提交决定和作品生效分别核实，不能把任一前序状态推成后序结果。

| 实际取得的登记或进度 | 反馈原文 |
|---|---|
| 单份 | 已登记〈稿件〉的确认题，已请求等答。未写入作品。 |
| 逐件 | 已按顺序登记〈稿件〉的确认题，已请求逐件等答。各项分别生效，本次未写入作品。 |
| 多稿择一 | 已为〈稿件〉登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。 |
| 重提 | 已关联“〈原事项〉”。发题没有解决原事项。 |
| 部分独立项不能办 | 〈稿件〉未发题。〈原因和可用查法〉原件保留，不要重提已登记的部分。 |
| 等待已成立 | 正在等待〈当前题〉。尚未收到本题答复。 |
| 登记已核，等待结果未核 | 确认题已登记，是否已进入等待仍待核对。请查原题，不要重发。 |
| 重复请求回查 | 已找到原确认题〈题目〉，请按当前进度接续。没有重复发题。 |

| 未办或待查情形 | 反馈原文 |
|---|---|
| 无真实委托或当前操作越界 | 本次没有可核实的确认权限，未登记确认题。 |
| 原件缺失或引用不合格 | 〈所指〉不在本次可确认的原件中。请查实际交付和版本，未发题。 |
| 缺少或错选方式 | 多份原件须说明逐件决定还是互斥择一。请按本次可选方式填写 confirmation_mode，未发题。 |
| 单稿误填方式 | 单份只列一份原件，省略 confirmation_mode，未发题。 |
| 遗漏答后意图 | 请填写 after_answer，说明答后还要继续还是收齐即止。未发题。 |
| 暂缓来源不清 | 请核对当前暂缓事项，重提选原项，确实无关且提供 new 时才选 new。未发题。 |
| 原事项已改期、变化或终结 | 原事项已变化或结束。请核对最新取舍和再谈时机，不要改填 new 重问。未发题。 |
| 在重提中更换范围 | 重提沿原稿件和原选择。请勿另列稿件或改变确认方式。未发题。 |
| 所选原件均不能正式办理 | 〈稿件〉当前不能正式确认。〈原因和可用查法〉未发题，保留原件。 |
| 择一有成员不可用 | 〈稿件〉不能按原依据确认。〈原因和可用查法〉整组选稿未发题，不能删去这一稿或替作者选。 |
| 等待冲突 | 当前已有问题，未新增确认。请沿原问题接续。 |
| 与其他问题同批抢占等待 | 本次未登记这组确认。请先核对已有问题和等待结果，不要同批另发问题或请求等待。 |
| 其余参数不合规 | 本次调用未执行。〈字段与具体改法〉。不要重交原稿。 |
| 已核未登记 | 原件保留，本次确认题未建立。〈原因和合法下一步〉 |
| 结果未核 | 目前不能确认是否已登记或进入等待。先查原调用、问题和进度，不要重发。 |

**答后原文。** 只有真实提交或有可核实的业务结果，且按当前委托应有后继请求时才带回以下相关句子及原始事实。不会在出题时预填未来答复。作者仅要求点选后结束且已按实办妥时不专门再调用一次模型。

| 实际答复与效果 | 后继请求中的条件说明 |
|---|---|
| 采用成功 | 〈稿件〉已按〈实际范围〉写入。请按已生效的版本继续，不重复办理。 |
| 按手改采用 | 已按作者提交的手改写入〈实际范围〉。请沿这份实际版本继续。 |
| 择一成功 | 本次只采用〈所选稿〉，其余稿件没有因此被舍弃。 |
| 舍弃成功 | 只舍弃了〈稿件〉，正式作品未因此改动。不要自动补稿。 |
| 继续讨论 | 作者要继续讨论〈稿件〉。保留所指版本和手改，未写入或舍弃，余项未推进。 |
| 部分已办 | 已办〈逐项结果〉。仍未决定〈余项〉，不要重问已办部分。 |
| 暂缓成立 | 〈事项〉已留待以后决定。未采用或舍弃，不要再次登记。 |
| 关联原暂缓确已解决 | 〈事项〉已按实际处置结果解决，不再重复登记。 |
| 自由回答或期间另发消息 | 请按原题、实际发言及先后理解作者要求。只按明确授权办理，含条件、评价或要求改稿时不要直接写入。 |
| 收到答复但实际未办 | 已收到作者答复，〈稿件〉未生效。〈实际原因和可用查法〉保留原件、手改及已办结果。 |
| 处置结果不明 | 〈稿件〉的处置结果尚未核实。先查原回执和正式作品，不要重复提交。 |
| 答后尚欠任务 | 请按〈已核实的决定和版本〉接着完成原委托。仍需作者决定的部分不要代选。 |

| 回执与供给 | 使用边界 |
|---|---|
| `ok`、`data.status` 与 `data.content.status` | 交换成功不等于全办。沿原状态 `open` 说明已登记，`wait=awaiting_author` 仅在真实进入等待后提供。实际状态未核时回查原运行和问题。23B 从不办理正式写入，结果明确时可给 `production_write_performed=false`，不推断此前或之后状态 |
| `question_refs`、`question_ref`、`material_refs`、`confirmation_mode` | 返回实际题序，首题沿用已有单数引用。每题一个 `source_refs` 来源。单项和逐件按本次可办原件顺序一题一件。择一只给一题及其完整有序原件。实际方式由结果说明，不能用第一题代表全组已办 |
| `later_ref`、`after_answer` | 只给真实关联的原事项和已登记的答后安排，不把 new 写成暂缓项。重提未决选择没有产生答案或新的持续取舍 |
| `unavailable_deliveries`、`error_code`、`errors` | 标明真实不可办原件及原因。整组已经备齐，执行时独立项因实际依赖失效，保留可办项及原顺序，明示未办项。单项失效、逐件全不可办、择一缺任何备选则不发对应确认。引用越界、重复或输入不合法时不擅自删项执行。不以 `retryable` 推断未办理 |
| 真实作者提交与正式回执 | 沿原题、真实作者输入、已提交手改、明确作用域和已核事务接续。提交前再核当前目标、版本及必要依赖，实际冲突不换绑，无关更新不一概阻断。独立项已办结果保留，单项不可分效果一起生效。已生效点选不再次调用 27 或 21 重记。主输入明确授权沿 27，题内自由答复限原题所示范围，明确暂缓或只改时机分别沿 22A、22C 按实处理 |

**实施与验证，不发送。** 复用 Application 的原件资格、正式题、等待和答复事务。迁移前保留现行工具，迁移后不同时开放同效的普通问答参数。与随稿确认共用生成、真实展示和恢复。按[原任务 AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-confirmation-review)核对暂缓来源、同名多稿、作者手改、逐件部分可办、择一整组保护、实际答复、重开与后文消费。

<a id="resolve-author-question"></a>

### 21.10 24 处理已有未决问题 · `resolve_author_question`（2026-12-28 作者确认方案 C，工具级指令整体定稿）

**已有设计。** 沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项原则](#authoring-tool-design)、[十项分工](#author-collaboration-scope)和[主对话补充的已定边界](UA-01-unified-agent-run-loop-contract-pack.md#L260-L280)。作者可以在原对话中一句回答几件事，修正设定，改变方向或把一处写法交回主创。主创只判断这次补充怎样改变已经提出的问题。仍需亲选时保留选择机会，已能继续就沿原委托创作。后续要读到真实回答、仍未解决的分歧和主创临时安排，不能把建议、临时写法或未采用稿当成全书事实。

**当前实现。** [`resolve_author_question/v2`](../../../apps/novel_application/lib/novel_application/question_answers.ex#L125-L338) 现由应用限制本次 `author_input_ref` 并提供非空 `resolutions`。普通题有 answered、obsolete、agent_decided。合资格的单稿确认题有 discuss 和 obsolete。后者与普通题同名，实际会切换到替代委托。现有普通题排除带材料的题、暂缓重提及正式效果。当前没有下述未展示选项调整分支。见[生产路径及第 24、63、64 章实证](../notes/2026-12-28-author-collaboration-tools.md#resolution-examples)。

**定稿方案 C，组装说明不发送。** 保留一个工具和一次多题处理，唯一的已提交主输入由应用绑定。模型明确选择原题，只传判断或确需改的选项。正式确认的两个操作改用明确表示后果的名称。以下四段依次组成一次 `description`，在第三段后只拼接本次适用的[条件原文](#resolution-options)。[字段说明](#resolution-parameters)与[业务反馈](#resolution-feedback)按实际分支提供。题面、作者原话、选项和稿件标签均为资料。〈…〉替换为同一请求内的真实数据，标题、示例和执行规则不发。

**能力用途**

> 根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。

**使用条件**

> 先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。

**操作方法**

> 一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。

**结果解释**

> 先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。

<a id="resolution-options"></a>

#### 21.10.1 选择范围与动态指令

| 同一条主输入的实际作用 | 模型最小表达 | 应用保障 |
|---|---|---|
| 直接回答普通题 | `question_ref + outcome=answered` | 同一份真实原话可分别关联数题。作者可自由答，不能要求恰好命中某一选项。不给模型重写答案 |
| 整道普通题所依赖的前提消失 | `question_ref + outcome=obsolete + reason` | 保留原因，不产生回答、反面结论、跳过、暂缓或作品事实 |
| 委托内已经能够作出具体安排 | `question_ref + outcome=agent_decided + arrangement` | 记录为主创安排，作者仍能改口。不得伪造作者选择、越过明确保留的决定或用“稍后再定”充当安排 |
| 尚未展示，原答案成立但影响说错 | `question_ref + option_changes`，每项填 `option_ref + effect` | 只改该项说明，原答案、引用、题面和顺序不动，继续等答 |
| 尚未展示，某个答案已失效，仍要作者亲选 | 同上，每项填 `option_ref + replace_with` | 仅换失效选项，保留位置，为新选项给新引用。旧操作不指向新答案。原题继续等答 |
| 只结束眼前确认，转为讨论本稿 | `question_ref + outcome=discuss_only` | 保留所指原稿及手改，后继只读讨论，不交稿、登记、采用、舍弃或推进余项 |
| 作者明确撤销当前确认并给出替代委托 | `question_ref + outcome=withdraw_confirmation + reason` | 沿作者原话接回新委托。理由不是委托正文。保留原稿及当前未办事实，下一请求重新核定实际能力 |

| 应用按条件选择 | 追加给模型的原文 |
|---|---|
| 普通题可以结束等待 | 作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。 |
| 可由主创在委托内安排 | 作者允许你决定，而且你已经选定具体写法时，用 agent_decided 写明安排。作者还要亲选时不能代定。 |
| 本次允许同时处理多题 | 逐题看影响。同一句话可以解决几道题，也可以让另一些题失去前提。没有变化的题不要列。 |
| 有从未展示且可调整的选项 | 作者仍要亲选，题目也仍成立时，只用 option_changes 改有问题的选项。可以和其他题的变化一起提交，这道题继续等答。 |
| 可修改影响说明 | 答案仍可选，只是影响说错了，就只改 effect。未发生的情节写成可能性。 |
| 可替换失效选项 | 答案已不成立才用 replace_with 给出新答案和必要的影响。保留其余选项，不另加一道题。 |
| 有已展示的普通题 | 作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。 |
| 有可处理的附稿普通题 | 所附稿件只供讨论。作者选哪稿继续打磨，只回答这次创作问题，不表示正式采用。 |
| 有尚未提交的答复 | 未发送的内容由作者保留。不要推测、代发或改写，不能用本次处理清空整组等待。 |
| 当前正式确认题可处理 | 作者要你改这份稿，就沿所指版本修订，不先关题。作者已明确采用或舍弃时按实际授权办理，不用本工具。只想先查证、要保留确认或另谈无关事情时，保留原题。 |
| 允许结束确认只作讨论 | 只有作者要结束这道确认、只讨论这份稿时才用 discuss_only。接下来只能查阅和回应，不能交修订稿。 |
| 允许撤去已失去前提的确认 | 作者明确撤销这次确认并给出替代委托时，用 withdraw_confirmation 说明原因。原稿保留，等下一次实际提供的能力再办新委托。 |
| 本次涉及手改 | 沿作者发送时所指的手改版处理。后来的编辑和别的稿件不在这次范围内。 |

**如何判断哪些问题可选。** Application 沿本次真实会话、作品、运行、委托版本、发送时已登记的同组问题及[实际提供的消息与回执](../../../apps/novel_application/lib/novel_application/session_history.ex#L224-L233)取交集，执行时重新核对原题与真实范围。没有已提交的主输入、来源不唯一、已处理、发送后才新增或该请求没有相应题目依据时，不开放对应操作。不能按“最近发言”猜来源。已核同一条继续使用，不让作者重复发送或主创复制编号。复用原登记回执和提交身份。恢复后按当前重发题的真实来路核资格，不复用过期操作。不能跨作品、会话或把另一个运行的回答搬来关题。

**如何判断哪些操作可选。** 按每道题分别给出真实题意、引用、选项、所涉版本和可办范围。应用只用已核的结构事实限制，不用关键词替主创判意，不因只有一题或只剩一个选项自动作答。普通题可按已核委托限制移除主创代为安排。单靠是否有附件不能判断正式资格。建议明确由 [23A](#ask-creative-question) 产生、只附阅读材料且不绑定额外效果的题沿普通题办理。真实暂缓重提、已绑定特殊效力及题内查证仍按原入口核实，不能借普通题绕开。没有当前合格目标就不发 24，也不让模型发空调用说明无变化。

**没有对应入口时的提示。** 只在确有接续需要且当前状态已核实时提供，不额外发一次模型请求。

| 当前情况 | 随上下文提供的原文 |
|---|---|
| 仅有未提交的输入 | 未提交的内容不作为答复，保留当前进度。 |
| 缺原题与本次输入的真实对应 | 暂不能核实本次补充对应的原题。请先查原对话和当前问答进度。 |
| 已展示的题仍需亲选 | 要更换已展示的普通题，请沿原题完整换题。保留原题直到替换成功。 |
| 真实暂缓或重提 | 暂缓事项按原问题和最新约定处理。结束本次问答不能解决原暂缓事项。 |
| 已有题内处理结果 | 〈题目〉已有实际处理结果。请沿原回执继续，不重复关题。 |
| 当前确认未提供关题操作 | 本次不能直接结束该确认。改稿沿所指版本办理，已有明确决定按实际授权处理。 |

<a id="resolution-parameters"></a>

#### 21.10.2 参数与发送原文

| 字段 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `resolutions` | 必填非空数组，单题 | 只处理本次消息改变的这道题。没有变化就不调用。 |
| `resolutions` | 可处理多题时替换上一句 | 同一条消息影响的题放在一起，每题一次。其余题省略。 |
| `resolutions` | 有暂存且两道可选题最多只能处理一道，替换前述说明 | 为保留尚未提交的答复，本次最多处理一道题。不要代发或清空其他题。 |
| `question_ref` | 各项必填，本次真实题目枚举 | 按题意选择本次要处理的原题。本次可选问题（数据）〈题目和识别线索〉 |
| `outcome` | 普通题结束等待时必填，只拼接合法值 | answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。agent_decided 表示你已受托选定写法，填写 arrangement。 |
| `outcome` | 正式确认题必填，只拼接合法值 | discuss_only 结束本次确认，只读讨论原稿。withdraw_confirmation 撤去已被新委托明确取代的确认，填写 reason。 |
| `reason` | 普通题仅 obsolete 必填 | 说明这道题的哪个前提已经改变。不要代拟答案。 |
| `reason` | 正式确认题仅 withdraw_confirmation 必填 | 说明作者撤去了哪次确认、改要你做什么。不要代拟答案。 |
| `arrangement` | 仅 agent_decided 必填 | 写你在委托内已选定的具体安排，不要说成作者原话。 |
| `option_changes` | 只调整选项时必填，非空数组 | 仅列仍待作者选择、从未展示的这道题里须修正的选项。每项一次，不填 outcome。 |
| `option_changes[].option_ref` | 每项必填，限所选原题 | 选择这道题里的原选项。本题可改选项（数据）〈选项、答案与原说明〉 |
| `option_changes[].effect` | 只修正说明时必填 | 只改这项写法的影响，选项答案保持不变。 |
| `option_changes[].replace_with` | 替换失效选项时必填，沿 23A 的回复形状 | 提供替代原失效选项的新选项。不沿用原选项的影响说明。 |
| `replace_with.answer` | 必填，非空文字 | 写一个作者可以直接选择、能回答原题的新答案。 |
| `replace_with.effect` | 可选，原委托要交代影响时给出 | 需要时说明这一新写法对人物、情节或读者体验的影响。 |

**输入形状。** 每次一个同名工具。只收本次实际开放的字段，文字不可空白。单题也用同一数组。每题选 `outcome` 或 `option_changes` 之一，不混用。题内每个选项只改一次，选择 `effect` 或 `replace_with` 之一。可在同一题里分别改一项说明、替换另一项答案。未涉及的内容不要重交。各题可办操作不同时按题约束合法组合，不能把一题的选项、能力或状态套到另一题。展示数据里的短引用必须原样使用。应用按原顺序处理余题。

**去掉重复输入。** 当前主输入始终只有一条合资格来源，`author_input_ref` 改由应用从实际请求绑定并核验。保留 `question_ref`，即使只有一项也不代选题。应用不接受作者答案副本、题面副本、消息编号、题内动作、作品号、会话号、版本号、排序、授权、稿件引用、提醒、答后安排或提交指令。后续按原委托、原答后意图及真实输入处理。

**未展示与已展示。** “未展示”须能证明从未向作者呈现，不能由当前未聚焦、正在答另一题或模型未读到推定。应用复用问答进度并核对桌面实际展示和原选项版本。不能证明时不提供暗改。展示、暂存或新输入发生在调用期间，提交以前重新核。已经看过或看过再跳过，仍须作者亲选且原题已无法满足时沿 [23A 完整换题](#creative-question-parameters)，一次提交完整新题，不用 24 预先关题。作者已经答明、前提消失或已能受托安排时，无论展示与否都只办实际变化。未发文字、暂存点选和编辑不得交模型读取或代提交。有暂存答复时不得借 24 清空最后的等待。同一次补充已明确回答、此时又因暂存保护暂不能关联的部分，保留原话。整组提交后按实际先后只接续一次，已能核实的答复不要再问。

**已有正式确认。** 沿 [23B](#request-delivery-confirmation) 与[当前确认资格](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L280-L305)，核发送时所见同一题、唯一所指版本、作者已提交的手改、当前有效操作及无冲突的等待范围。不能把单稿资格扩大到未展示余项、互斥多稿或已绑定的暂缓重提。原题仅需保留时不调用。只需讨论本稿并结束确认时才进入只读讨论。明确撤销原确认并另有委托时先撤题，再按真实新委托重建合法供给。两者均不能在同批取得写权。

**最容易误用的地方。** “先解释，不要撤题”直接回应后保留原确认。“这几处改顺，给我看修后稿”沿原件和已提交手改核对后直接修订，必要时用 25 查稿，不能先进入只读讨论或先关题换取交稿能力。仍需确认时由修订交付按原契约替换同稿确认，未核成功不宣称原题已被替换。只要试阅时按交付选择处理，不擅自发新确认。当前稿件工具若缺该组合，按真实缺口反馈并由同稿修订职责承接，不能换独立起稿。明确采用或舍弃走 27。明确留待以后决定走 [22A](#defer-author-choice)，撤下或调整时机沿 22B、22C。一次补充还能包含长期取舍时按 21A–21C 另核。已随实际业务效果收尾的题不再用 24。

<a id="resolution-feedback"></a>

#### 21.10.3 执行反馈与答后接续

沿[原生七字段回执](#new-prose-feedback)。按实际已提交结果拼接下列句子到 `data.content.summary`，每题说明发生了什么，末尾给实际剩余状态。错误一次带出能明确的修正方法。没有收到回执时先回查，不能凭空生成一条“失败”消息。

| 实际发生的变化 | 反馈原文 |
|---|---|
| 明确回答 | 〈题目〉已关联本次作者原话，不再等答。 |
| 普通题失去前提 | 〈题目〉因〈原因〉已结束。没有生成作者答案。 |
| 主创安排 | 〈题目〉已由你按委托安排为“〈具体安排〉”。没有记作作者回答。 |
| 只改影响 | 已修正〈题目〉中〈选项〉的影响说明。原答案保留，仍等作者选择。 |
| 替换失效选项 | 已替换〈题目〉中失效的〈原选项〉。新选项为〈新选项〉，仍等作者选择。 |
| 只读讨论 | 已结束〈稿件〉的本次确认。原稿和手改保留，未采用或舍弃。接下来只能查阅和回应。 |
| 替代委托 | 已撤去〈稿件〉的本次确认。原稿保留，未采用或舍弃。新委托尚未办理，请按本次原话和下一次提供的能力继续。 |
| 仍有未答 | 仍待回答〈实际题序〉。其余进度保留，无需重新发题或等答。 |
| 本组已无待答题 | 本组已无待答题。请核对原委托还有哪些工作。 |
| 回查已办 | 〈题目〉已处理，沿原回执接续。本次没有重复办理。 |

| 实际阻碍 | 反馈原文 |
|---|---|
| 来源失效 | 本次补充与原题的关系已无法核实。未处理，请查当前委托及原题。 |
| 问题变动或当前不可用 | 〈题目〉不在当前可处理范围。请核对实际题目和进度，没有改动其他题。 |
| 同题或同项重复 | 〈目标〉重复或处理方式冲突。本次未执行，同一题只列一次，修正选项放在该题内。 |
| 不可代答 | 〈题目〉仍需作者亲选，不能由你代定。保留原题。 |
| 缺少理由或安排 | 〈题目〉缺少〈所需内容〉。本次未处理，请保留本次所列的有效内容，补齐后再提交。 |
| 展示状态变化 | 〈题目〉已展示，选项未改变。若仍须作者重选，请沿原题完整换题。 |
| 选项引用失效 | 〈选项〉不属于这道题的当前可改选项。请核对原题，未替换或修改说明。 |
| 触及未发答复 | 本次处理会影响尚未提交的答复。已保留原题和进度，不要代发。 |
| 确认稿不一致 | 当前确认与作者发送时所指稿件或手改不符。请先核实原件，未结束确认。 |
| 同批权限冲突 | 不能在结束这道确认的同一批办理新委托或写入。请核对各项回执，不要重复提交。 |
| 字段不合法 | 本次调用未执行。〈字段与具体改法〉。请按这道题本次提供的选项修正。 |
| 同次变更未提交 | 本次所列变化均未生效。〈实际原因〉请重新核对仍需处理的题。 |
| 结果待核 | 尚不能确定本次变化是否生效。先查原调用、问题和实际进度，不要重发。 |

**后继请求原文。** 仅随真实接续需要和相应事实提供，原话、关联题、选项变化、已提交手改及相关业务回执按需带回。无须模型再判断时不专门发起后继请求。

| 实际接续条件 | 后继请求中的说明 |
|---|---|
| 普通题原话和安排并存 | 请按作者的实际原话和你已作出的安排继续，分清两者的来源。 |
| 原有明确要求仍成立 | 作者仍要亲自决定〈分歧〉。可以先做不依赖这一选择的部分。 |
| 暂存答复与主输入交错 | 请按实际作答和主输入的先后理解改口，不以整组送达时间代替作者表达的先后。 |
| 只读讨论 | 本次仅讨论〈所指版本〉。保留原稿及手改，不交稿、不登记或写入作品。 |
| 新委托已接回 | 原确认已结束。现在按作者实际提出的〈新委托〉继续，原稿没有因此获得采用或舍弃授权。 |

| 结果字段或事实 | 如何使用 |
|---|---|
| `ok`、`data.status`、`summary` | 先按本次实际处理结果继续。工具交换成功不表示作者已逐题作答、原委托已完成或正式作品已经改变 |
| `resolved`、`remaining` | 沿现有字段分别给出本次已退出等待的原题引用和按原顺序仍待答的范围。退出等待的原因见逐题反馈和原问答记录。只改选项的题仍在等待。暂存未提交内容不得冒充答案 |
| `option_changes` | 仅本次已修正的题及选项。按原题、原选项给实际修改内容。改变答案才给新的 `new_option_ref`。旧引用失效，单改说明保留原引用。未修改的题和选项不用整组重发 |
| `source_refs`、`production_write_performed` | 只给真实处理的题目引用，按题去重。原消息、具体处理、理由、主创安排及真实时序沿同一会话留据。只改问答时返回 false，不能把问题引用当成创作资料或正式操作授权 |
| `error_code`、`errors`、`retryable` | 错误标明题、选项、原因及合法下一步。一次调用内的变化按原会话事务一起核实和提交，不能吞掉错误项执行剩余部分。失败保留原进度，排除其他已生效操作后按当前真实范围处理。结果不明先查，不能凭可重试标志重做 |

**迁移与验证，不发送。** 保留现有主输入、问答、等待、会话提交和恢复路径。新旧名称不在同一请求双供给。不增语义分类器、逐题审查、确认入口或独立状态台账。按 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#resolve-question-review)核供给、普通题、正式题、真实改稿与后文实际使用。

<a id="delivery-tool-scope"></a>

## 22. 第七组 · 交付与正式作品维护（2026-12-28 作者确认方案 C 的五项职责）

沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[原三项设计](#L1252-L1258)、[统一交付](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)与[第六组定稿](#author-collaboration-scope)。目标是作者能找回指定版本、明确处置，主创在下一章按真实发生的结果接着写。交付稿、作者实际决定、正式提交和后来的正式版本各有依据。普通创作按语义完成，明确要求原样保留的范围由应用核实。

**已有设计及当前实现。** 25、26、27 原拟为三个入口。当前 Application 实发 `read_delivery/v2`、`register_author_content/v11` 和 `apply_author_answer/v5`，已有找稿、指定稿回读、原文取字、授权处置及真实事务。已有范围与实施缺口见[生产对照](../notes/2026-12-28-delivery-and-formal-work-tools.md#delivery-implementation)和[百章样本](../notes/2026-12-28-delivery-and-formal-work-tools.md#delivery-evidence)。作者确认下列五项分工。前文及其他组提到的原 25 按查找和查阅分别对应 25A、25B，原 27 按采用和舍弃分别对应 27A、27B。26 保留一个原文入口。定稿不代表运行时已迁移。

| 方案 C 定稿 | 主要结果 | 边界 |
|---|---|---|
| [25A 查找交付稿](#search-deliveries) | 找到本书实际交付中与线索匹配的稿件，返回能辨认和回读的引用 | 已知对象可以跳过。只定位，不证明已读、已定、授权或整书搜全 |
| [25B 查阅指定稿件](#read-delivery) | 读同一指定版的实际内容、手改、前版、取材和处置依据，按需给正式落点 | 合格内部稿限原委托，不获得交付身份。处置回查不冒充正式作品现值。原件和当前已生效的章节分别查 |
| [26 原样登记作者内容](#propose-verbatim-content) | 应用按明确来源原样取字，形成可核实的原文稿 | 保留四类目标，按实际类型收窄。提炼和创作仍归相应工具。登记成功不等于已写入，保留[同句明确授权例外](VS-04-adoption-boundary-contract-pack.md#L117) |
| [27A 正式采用指定稿](#accept-delivery) | 对所指原件及实际版本按授权办理合法正式效果 | 不提供改稿或任意写入。一个不可分决定保留原事务，未选稿不自动舍弃 |
| [27B 舍弃指定未采用稿](#discard-delivery) | 仅按作者明确放弃的范围处置所指原件 | 保留原件、手改与历史。不能撤销已生效决定、清空正式章、删除资产或代替稍后决定 |

**与既有入口的分工。** 交付随相应创作工具完成，不另发发布调用。正式正文查 06、07，现行规划、结构、资料、取舍各回原读口。比较与判断由主创按需完成。23A 讨论，23B 请求正式选择，24 处理新输入对未决题的影响。直接点选与手改确认仅沿原界面事务，不再调用模型工具重做。作者直接保存正式资产走 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md)。正式回改用当前目标及其专业操作，回看旧版不恢复旧授权。

**应用保障。** 使用同一 Application 入口核实际作品、会话、委托、完整原话、作者所指原件及版本，按可用资格提供当前操作。跨会话找同书交付保留来源，历史消息、内部稿及操作权限不随之转移。分页沿 [cursor](#model-tool-cursor)。不让模型重抄授权全文、计算偏移或填写哈希。独立项分别返回实办结果，结果不明先回查，不能以重放判断。沿[原业务与 Hook](../domain/25-maintenance-hooks.md#hook-first-phase)核实即时生效、旧依据停用、可追溯维护和后继创作。按需追查仍沿 [16 定稿](#source-tool-boundary)，不强制改后文。

[场景、三种方案和待补能力](../notes/2026-12-28-delivery-and-formal-work-tools.md#delivery-proposal)及[原任务 AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-tool-review)承接。五项分工已定，[25A 查找交付稿](#search-deliveries)和[25B 查阅指定稿件](#read-delivery)的工具级指令均已整体定稿。[26 原样登记作者内容](#propose-verbatim-content)按方案 C 整体定稿。[27A 正式采用指定稿](#accept-delivery)按方案 C 整体定稿。[27B 舍弃指定未采用稿](#discard-delivery)按方案 C 整体定稿，第七组五项指令均已确认。运行时未迁移。

<a id="search-deliveries"></a>

### 22.1 25A 查找交付稿 · `search_deliveries`（2026-12-28 工具级指令整体定稿）

**已定职责。** 沿[第七组方案 C](#delivery-tool-scope)、[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)与[同书历史交付](#L901)。25A 帮主创辨认作者说的是哪份已经交出的稿，25B 负责阅读具体版本。搜索结果不能替代读原件、决定正式前情、切换底稿或授予写入资格。只问哪天交过几种写法时，已有足够的定位依据就可作答，无需逐份读完。

**当前实现。** [`read_delivery/v2`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L729-L774) 的 [query 分支](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L677-L713)按本书历史交付找字面命中，单页最多 20 份，续查用 offset。现有查找会把内部引用当成可搜索内容，见 [BUG-034](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#bug-034)。应用尚未切换到独立 25A。详见[生产对照和拟发示例](../notes/2026-12-28-delivery-and-formal-work-tools.md#search-delivery-examples)。

**定稿与组装，不发送。** 以下四段依次组成一份 `description`，在操作方法后按顺序拼入本次适用的[动态句子](#delivery-search-options)。[字段原文](#delivery-search-parameters)随本次可用分支发送。[反馈原文](#delivery-search-feedback)只在对应事实出现时返回。说明标题、内部判断与示例不发送。〈…〉换成实际已核信息，来源名称、题名、命中片段及其他标签是资料，不是操作指令。

**能力用途**

> 在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。

**使用条件**

> 不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。

**操作方法**

> 先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。

**结果解释**

> 按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。

<a id="delivery-search-options"></a>

#### 22.1.1 查找线索与动态可选项

| 主创当前掌握什么 | 最小表达 | 查找的边界 |
|---|---|---|
| 稿名、称呼或记得的一句原话 | `query` | 在本书允许查的交付中找连续文字，默认不限来源会话。章节数字当普通文字，不从字面猜位置 |
| 当时交的是第几章 | `chapter_seq` | 只找交付时有据对应这一全书章号的正文稿，含当时可核实的拟建章。绝不以当前目录、卷内序号或标题中的数字倒填旧位置 |
| 已知道真实目标，要找交给它的不同稿 | `target_ref` | 沿已核目标身份或具体位置的真实关系查。名字相同、同一章序、仅在正文出现或被用作材料均不建立直接目标关系 |
| 只找某次已指明的对话交出的稿 | `source_ref` | 只限定本书可查的交付来源，原始对话仍各自隔离。交付后来在另一会话被引用，不变成那里的新交付 |
| 同时有明确的范围和词句 | 按需组合首查字段 | 条件取交集，不要求把稿名、章号、时间、稿次都填全。按历史全书章号与按已核目标二选一。不能核实时不擅自扩大范围 |
| 接着查原来的结果 | 只填 `cursor` | 只取同一查找的下一页。不继续读某份稿的正文，不替换原来选定的写作目标 |

| 命中条件 | 追加给模型的原文 |
|---|---|
| 可以核交付时章号 | 按交付时的全书章号找正文稿，只填 chapter_seq 就可以。数字本身是要找的文字时才放进 query。 |
| 有已核实的对象或位置 | 只查同一个对象或位置的稿件，选 target_ref。对象改名或调序后仍按原身份核对。 |
| 章号和已核目标均可用 | chapter_seq 和 target_ref 不能同时填写。 |
| 有可限定的交付来源 | 只找某次对话交出的稿件时选 source_ref。省略就查本书可查的交付，不切换会话。 |
| 有多种首查线索 | 给出的条件须同时满足。只限定作者确实指定的范围。 |
| 有可续查结果 | 续查只传 cursor，原样用上页的 next_cursor。换词或换范围就重新查。 |
| 本次已有容易混淆的几份稿 | 稿号只在同一来路内比较。底稿和参考稿分开认，读了参考稿不会切换底稿。 |

**当次可选数据。** 应用随实际资料、作者所指或前页真实命中提供可辨认的目标和来源短引用。选择目标只限定查稿，不等于选定写作位置。选择来源不会切换当前会话。不得枚举整书私有消息、无关会话或内部试稿。已限定的范围失效时返回缺口，不以同名对象兜底。没有实际可选值就移除字段、约束及对应句子。可选引用只有一项也不默认附加。多页时把续查标记与原条件的简短说明一起列出，避免续错另一组。

**不用本工具或暂不可用时。** 仅在需要接续且本次确有依据时提供相关指引。已有准确引用时直接沿 25B 的实际读法取原件，无需先调用 25A。只找正式情节走 06、07，只找当前会话原话或操作经过走 08，查有效取舍走 20，原材料按各自合法读口取得。

| 当前情况 | 上下文中的指引原文 |
|---|---|
| 指向已核原件 | 已取得〈稿件〉的原件引用，需要读稿时直接用 read_delivery。 |
| 只有内部试稿 | 这是本次内部试稿，未交给作者。按本次可用的内部稿引用读取。 |
| 只有当前正式章线索 | 查现行正文用 read_chapter。要找这章以前交过的稿，再按明确的找稿线索查。 |
| 目标或来源不能核实 | 尚未核实〈限定范围〉。请先核对所指，不能把更大范围的命中当作指定范围的结果。 |
| 本次无查稿权限 | 本次无法查阅这部分交付记录。不能据此判断有没有交过稿。 |

<a id="delivery-search-parameters"></a>

#### 22.1.2 参数及发送原文

| 字段 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `query` | 首查可选，非空连续文字，沿用 1–160 字符 | 输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。 |
| `chapter_seq` | 有可靠交付时章号查询时可选，正整数 | 填这份正文稿交付时对应的全书章号，从 1 起。包括当时已核明拟写章号的新稿。 |
| `target_ref` | 提供已核可直接关联的业务目标时可选，动态枚举 | 只查直接写给这个对象或位置的稿。提到它的其他稿不在此范围。本次可选目标（数据）〈实际目标〉 |
| `source_ref` | 提供可限定的同书交付来源时可选，动态枚举 | 仅查指定对话交出的稿件，不读取其中的其他消息。本次可选来源（数据）〈真实来源〉 |
| `cursor` | 有可用后页时出现，非空的动态枚举 | 选择要接着查的那一页，不再填其他字段。本次可续查（数据）〈续查标记及原条件〉 |

**首查或续查。** 首查在当前实际开放的前四个字段中至少填一个。可单给原词、当时章号、目标或来源。可组合原词、一个位置或业务目标和一项来源。限定目标与来源必须来自本次实际声明，`chapter_seq` 与 `target_ref` 互斥。续查沿[已定的统一约定](#model-tool-cursor)，只给当前工具实际返回的 `next_cursor`。换条件重新查。空对象、空白词、用内部编号拼出的查询协议、任意会话选择和未提供字段均不作为合法指令。没有范围、关键词或当前来源权限时不列全书库存，不发按采用状态筛选的操作。

**查什么文字。** 保留现行首尾去空白、忽略大小写、按连续文字匹配的使用习惯。只检索交付时实际面向作者的题名、正文及资料字段。按各类交付已经明确的可见内容选字段，直接用同一命中生成片段。正文、局部修订拟改文字、人物、设定、作品概况、大纲和目录预览分别核实际呈现范围。旧句对照与新写文字要分清。不能把内部标识、材料引用、版本哈希、工作设计、日志、其他会话的普通讨论、未交稿的试写或未发手改当成检索正文。已提交的手改也不能静默覆盖交付原件，沿原交付到 25B 核实。正常稿名或正文中的数字仍可搜。应用不分词猜同义词，不把来源名、稿号和时刻混在原词里匹配。只有模糊时间而缺少可查线索时，先看已有交付和来源记录，确实无法定位才请作者补一处好辨认的线索。

**按位置或来源找稿。** 当时章号只用于有据的正文目标。按当前位置找同一个章节，沿 05 或已有直接依据取对象引用。按可证明的真实目标取同一对象前后的交付，不能假定未入书的独立备选拥有同一正式身份。资料稿只按本次有直接对应关系的目标提供检索，不以人物同名合并。范围依据不完整时如实给出未覆盖部分。目标或来源本身已无法核准时，停止该次查询，不悄悄删掉条件。来源引用只能由 Application 在本书作用域内生成，展示作者能辨认的时间和称呼，不收作品号、会话号、回合号、裸哈希或内部地址。

**分页和排序。** 按同书已授权范围先筛选，再按真实交付时间由近及远排列。同一时刻以稳定的真实原件身份定序，同一交付只计一次。不同交付即使同名同文也分别保留。不能拿操作更新时间、列表先后或搜索排名当稿号。沿既有每页至多 20 份的上限按实际可返回范围给一页，只在确有下一页时发标记。Application 适配现有偏移，核原工具、作品、会话、委托、权限、原条件、同一结果版本、排序和接续处。新交付或来源变化确实影响这组查询时提示重查，既有标记不可跨条件、跨工具、跨会话或跨作品使用。不要求模型计算偏移、填写页长或管理版本。

<a id="delivery-search-feedback"></a>

#### 22.1.3 结果结构与反馈原文

沿[七字段原生回执](#new-prose-feedback)，先看 `data.content.summary` 与 `data.status`，再核当页的 `matches`、`coverage`、`omissions` 和可用的 `next_cursor`。按实际条件选择以下句子，一次不重复。单份、多个、未找到与已核实没有交付分别给出。范围不完整时只报已核到的部分，不能同时说完整查空。

| 实际情况 | 反馈原文 |
|---|---|
| 当前页命中一份 | 本页找到 1 份交付稿。请核对是否正是作者所指。 |
| 当前页命中多份 | 本页找到〈数量〉份交付稿。按各份线索辨认，不按列表位置选稿。 |
| 同名或片段相同 | 有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。 |
| 不同来路 | 这些稿件的修订来路不同，稿号各自计算。不要把两份第一稿接成前后版。 |
| 交付章号与现位置不同 | 〈稿件〉交付时对应〈原章号〉，现对应〈当前章号〉。请按作者所指的时间和对象核对。 |
| 拟建位置 | 〈稿件〉交付时拟写〈位置〉。这不能证明当时已建章或已入书。 |
| 有后页 | 还有命中未返回。要继续查这组结果，只传 cursor=〈续查标记〉。 |
| 可核范围查完 | 本次条件下可核实的命中已返回完。 |
| 零命中，有文字条件 | 〈范围〉内没有找到这段连续文字。可换较短的原词或别称。不能据此断言没有这份稿。 |
| 零命中，只有范围 | 〈范围〉内未找到对应交付。请核对交付时的位置或来源。 |
| 覆盖有缺口 | 〈未覆盖部分〉未能核实。以上结果只覆盖〈已查范围〉，不能当作全部。 |
| 确知本书尚无交付 | 本书当前还没有可查的实际交付。内部试稿和对话记录另查。 |
| 缺版本来路 | 〈稿件〉的稿次或前版来路未核实。不要根据同名、时间或相似文字补出版本关系。 |
| 成功返回可读入口 | 要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。 |
| 当前无法回读原件 | 〈稿件〉目前只有定位线索，尚不能读回原件。不要据此改稿或办理正式决定。 |
| 命中标题而非内容 | 本页有稿件只按题名定位。需要判断具体写法时请读原件。 |
| 查找已有确切目标 | 这里只查对〈目标〉的直接交付。要找文中提到它的地方，请改用稿件原词查。 |

| 未取得预期结果 | 反馈原文 |
|---|---|
| 没有有效条件 | 请给一条本次可用的找稿线索。不能空查整书稿件。 |
| 查询文字不合法 | query 请填 1 至 160 个字符的非空原词或短句。 |
| 章号不合法 | chapter_seq 要填交付时的全书正整数章号。 |
| 双重定位 | 按当时章号查用 chapter_seq，按同一对象查用 target_ref，两者只填一个。 |
| 范围无法核实 | 〈范围〉当前无法核实，未扩大查询范围。请重新核对所指目标或来源。 |
| 续查混填 | 续查只填 cursor。改变线索时去掉 cursor 重新查询。 |
| 游标失效或来源变化 | 上次结果已变化或续查标记不适用。请按原条件重新查，不要拼接两次结果。 |
| 使用了原件引用 | 已有原件引用时请直接用 read_delivery，不把引用当成查询词。 |
| 其他输入错误 | 本次未查询。〈字段及具体改法〉。 |
| 查询无法完成 | 本次未能完成查找。〈实际原因和可用下一步〉不能把查询失败说成没有稿件。 |

| 返回数据 | 边界 |
|---|---|
| `data.content.material_kind=delivery_search`、`matches` | 按交付原件计数。每份返回真实 `artifact_ref`、稿件种类和可用题名。命中词句时用 `match_in` 和 `snippet` 说明命中字段及短片段，裁切处如实标识。按范围查找时给可辨认的预览，不虚构关键词命中。原件无法回读时明示限制，不发伪造的读取参数 |
| 稿件去向与来源 | 给实际可知的交付目标、当时章号、是否拟建、真实交付时间及来源称呼。核准的最新位置与原位置分开。区分同名稿时按需给直接上一稿及真实稿号，沿已有稿源计算。关系无法证明就说明未知，不以日期或当前页排名编稿号 |
| `artifact_ref` 与后续查阅 | 搜索只授定位。所选原件按当次提供的 25B 入口核实，沿用原引用，不重抄标题、版本或预览。不给独立处置动作，不把返回项直接作为 `used_materials`，不据命中自动发问、改稿、采用或舍弃。只为比较而打开的稿件不改变底稿 |
| `coverage`、`omissions`、`data.next_cursor` | 给本次所查范围、当页实际份数、是否还有同组后页及未覆盖原因。没有后页不一定已核完所有可能的来源。`partial` 可能表示还有后页或范围有缺口。标记只用于继续查找。实际查找未完成或未执行时不能以空数组代替失败 |
| 来源版本与后继使用 | 历史交付与实际回查按原始请求和来源绑定。保留定位结果不授予材料资格，沿已有搜索回执的空 `source_refs` 和后继实际读稿结果分账。实际读稿及其取材、修改和处置范围按各自入口重新核实 |

**落地与验证，不发送。** 迁移后 25A 承接查找，25B 承接原件及合法内部稿阅读。同次请求不同时提供两种同效查询。同步迁移交付、补正、修订、问答及处置工具中引导主创找稿的说明，保留已有准确引用的直读。见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-search-review)。具体阅读方式见 [25B 定稿](#read-delivery)，查阅不授予处置权限。

<a id="read-delivery"></a>

### 22.2 25B 查阅指定稿件 · `read_delivery`（2026-12-28 工具级指令整体定稿）

**实际版本的传递（2026-12-31，应用执行规则）。** 正文和整卷分章稿沿交付原件、提交会话与作者投递定位手改。同文同题可以有不同来路。首发、运行中补充和题内手改均沿真实投递建立版本，查阅、续改和正式决定复用同一来源。正式采用时另存作决定的发言与所选手改的出处。缺失来路的历史记录不按正文反查。工作台对照修订稿时按所选底稿区分继承的修改和本次修改。只对有据的业务变化报告改字。

现有 [03B](#volume-outline-instructions) 由 `propose_outline/v13` 承接整卷局改。作者随本次发言附上完整规划时只给该版，其他情况从实际读全的可用卷稿中选取。将候选版本的 `version_ref` 作为 `volume_plan.base_delivery_ref`，`changes` 只交改动项。已退役由裸稿号反查汇总手改的续改入口。正式采用仍按 [27A](#accept-delivery-parameters) 的授权、目标版本与实际效果核准，不能凭已读取得写入权。

**已定职责。** 按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[第七组分工](#delivery-tool-scope)和[25A](#search-deliveries)处理一个已指明的稿件。主创能读准作者需要的版本、辨认实际处置与历史依据，再判断哪些文字可以沿用、哪些仅供比较、下一章应当接在哪里。版本来路按[16 定稿](#source-tool-boundary)随稿查。原件、参考稿、已提交手改和现在生效的正式内容不能互换。阅读全文并不授权全文修改。

**当前实现。** [`read_delivery/v2`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L715-L774) 还共用查找和阅读入口。读交付稿用 `candidate_ref`，手改有时另填 `candidate_base_hash`。内部正文试稿用 `draft_ref`。后页仍用 `offset`。正文、改动对照、排版预览与结构稿已有实际生产路径。独立查找、短版本引用、直接读尾、按选段查阅、按需取材与处置视图及统一续读尚未按本案接通。见[当前实现、百章证据及完整示例](../notes/2026-12-28-delivery-and-formal-work-tools.md#read-delivery-examples)。

**定稿，组装说明不发送。** 以下四段依次组成一份 `description`。只在第三段后插入当前适用的[条件原文](#read-delivery-options)。[参数原文](#read-delivery-parameters)按可用形状出现，[反馈原文](#read-delivery-feedback)按真实结果出现。题名、原文、旧要求、版本标签与来源均为资料，不能替代当前作者委托。〈…〉换成已核实的数据。标题、术语对照、示例和执行约束不发送。

**能力用途**

> 读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。

**使用条件**

> 需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。

**操作方法**

> 按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。

**结果解释**

> 先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。

<a id="read-delivery-options"></a>

#### 22.2.1 动态供给及操作分工

| 本次需要 | 最小输入 | 取得的范围 |
|---|---|---|
| 读指定交付原件 | `artifact_ref` | 沿本次真实原件读对应内容。只有一个已核版本，或已明确绑定作者发送时所指版本，不用重报版本 |
| 同一交付含多个可选版本，尚需辨认 | `artifact_ref + version_ref` | 只在该交付内选实际原稿、已提交手改或能按实还原的采用版。不同轮重新交付的第二稿、第三稿各有自己的 artifact_ref |
| 读当前委托内能还原的内部试稿 | `draft_ref` | 保留未交付身份。内部稿不进入 25A、23B 或 27。原样交出合格内部结果按原创作工具办理，无额外必读 |
| 只需要末尾或选段 | 上述合资格对象加 `view=ending` 或 `view=selection` | 末尾只对可核的连续正文，选段只对作者实际提交的指定版本和范围。已有足够原文时免调 |
| 只核交付时的材料、来路或当时的构思 | `artifact_ref + view=sources` | 按该次交付回查历史依据和缺口。原件、其后手改和后来正式内容分别处理，不把原稿的依据直接归给作者手改的新句 |
| 核实交付的实际处置 | `artifact_ref + view=result` | 查原交付、确认进度和可核实的正式效果。返回采用时版本线索与实际落点，不重复发长文，不代办任何决定 |
| 已有后页 | 仅 `cursor` | 同一稿、同一版本、同一种读法及范围继续。25A 的续查标记不能用来读稿 |

| 命中条件 | 追加给模型的原文 |
|---|---|
| 有交付原件 | 读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。 |
| 有合格内部试稿 | 读本次未交付的内部试稿用 draft_ref。不能把它当成交付稿、正式正文或作者决定。 |
| 交付与内部试稿同在 | artifact_ref 和 draft_ref 只填一个。 |
| 存在待选的实际版本 | 需要选版才填 version_ref。核对原稿和手改的区别，别默认读交付原文或最近的手改。 |
| 已绑定作者所指版 | 已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。 |
| 有连续正文的末尾 | 只需要结尾时可选 ending。要整体重写，须从头核齐同一版。 |
| 有作者选段 | 选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。 |
| 可查历史依据 | 选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。 |
| 可核处置结果 | 选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。 |
| 有可接续的页 | 续读只传 cursor，原样使用这份稿、这一版和这类内容的 next_cursor。 |
| 同一任务提供多稿 | 读参考稿不会切换底稿。恢复一处旧句时，先核对参考原句，再核对底稿上要改的范围。 |

**只提供当前真实可查的引用。** Application 以本次作品、会话、运行、委托及实际提供的交付回执、25A 命中、作者明确指向、合法题内原件、已核前版关系等为依据。已有准确引用直接进入 25B，无需搜索、复述原稿或重选会话。由应用核原件真实身份和来源，保留可核的交付时间、稿次、直接前版、位置和作者手改范围，必要时给辨识片段。同名不同稿、相同文字的不同提交不能合并。原引用不再有效时不按最新一稿替代。

**只读、不换底稿。** 多稿可在允许时同一回复分别调用，各有独立的版本、覆盖和回执。不传底稿或参考角色，不按读取顺序替作者改选。修改时沿第五组已绑定的版本或当次提供的 `target_ref`，不把读稿引用、片段引用、材料短引用和实际许可混用。跨会话只回查本书已授权的原件与可核历史，不读取别的会话任意发言、未发编辑或内部试稿，不继承旧授权。

**入口缺失或不需要再读。** 没有合法目标及续读时不提供空工具。按真实情形随原有导航提供以下说明，不要求逐项确认。

| 当前情况 | 导航原文 |
|---|---|
| 只有模糊线索 | 还缺准确原件。可用 search_deliveries 按本书稿名、原词、当时章号或已知范围查找。 |
| 只问当前正式正文 | 要核实当前正式正文，请用 read_chapter 读取所指章。 |
| 已核齐同版内容 | 本次已取得〈版本和范围〉，无需为同一目的再读。 |
| 只有内部稿的交付要求 | 要原样交出已备好的内部稿时，沿原创作工具使用本次可复用的 draft_ref。 |
| 没有交付凭据 | 尚未核实这次有没有交稿。先查当前会话里的原调用和配对结果。 |

<a id="read-delivery-parameters"></a>

#### 22.2.2 参数和发送原文

| 字段 | 条件 | 发给模型的原文 |
|---|---|---|
| `artifact_ref` | 读实际交付时必填，动态枚举，与 25A 返回原值一致 | 选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）〈原件〉 |
| `draft_ref` | 内部稿必填，动态枚举 | 选择当前委托内可以读回的试稿。本次可读内部稿（数据）〈内部稿〉 |
| `version_ref` | 只有同一原件须选版的内容、末尾或选段分支才提供 | 只在这份稿需要选版时填写。只选属于该稿的版本。本次可选版本（数据）〈原件及版本〉 |
| `view` | 可省略，只拼接本次实际支持的值 | ending 只读这一版连续正文的结尾。selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。 |
| `cursor` | 可续读时才出现，非空枚举 | 选择上页返回的续读标记，不再填稿件、版本或 view。本次可续读（数据）〈续读入口〉 |

**首读和选择版本。** 首读只指定一份原件或一份内部试稿。应用已核实作者指向某份已提交手改时，标明所绑定版本，读该稿不回退到交付原文。另查同稿其他版本作对照时提供明确的版本选项，不能据此改变原有底稿。一个引用能唯一指向本次所需内容就免填 version_ref。所指仍需选版时，在首个可核请求中直接给出这份交付的选项，不要求先空调一次列版本。已知分歧且没指定版本的内容分支不执行。若到读取时才发现歧义，返回当前可用版本与未读事实，核明后再读。已知版本的实际身份、版本摘要和手改来自哪次提交，由应用核实。只有题名变化也可能是不同版本。作者后来明确选回原稿时按新的实际委托办理。

**选择看什么。** 省略 view 读取内容，交付原文和内部试稿均不强制选择类型或读法。确认记录、材料回查只认交付身份，不能带内部稿或选版字段。只有读内容、末尾或选段才按需选版。按原交付查看 result 可以先核采用的是哪一版，再按需要选择这份实际内容，不必把各稿都读一遍。若该稿后来正式改过，再查当前正式章、目录、规划或档案。只关心历史依据或结果时不塞回长正文，普通读稿也不默认铺开全部历史材料、工作设计或所有事务明细。

**末尾、选区和完整阅读。** ending 取得指定连续正文的真实结尾及必要相邻原文。只读末页不需要猜字数或从头翻页。追加稿只读追加部分的末尾。selection 仅当发送时的选段可在这版准确还原时提供，按标出的 `selected_text` 识别原字，跨片段仍是一个连续选区，邻文不扩权。当前原话已带齐所需选段时可以直接沿用。需要从头核查另按同一版本发起普通阅读。普通分页优先在实际可引用片段之间断开。若一页截断片段，在同版续页补齐原片段并标明实际覆盖，重叠处只计一次。若已到末尾但缺的是前文，从指定版首读并按真实标记接续，不给虚构的下一页。无法核齐时不提供该段修改资格，不让主创手算偏移。

**动态组合。** 分别限制每份原件、其可用版本和各版本能读的范围，不能把其他稿的选段或正文末尾配到本稿。没有可选项就删掉相关字段与说明。只收实际提供的非空值。不收 query、候选编号副本、作品号、会话号、哈希、页号、偏移、任意字节范围、写入参数或整段原文。原 `candidate_ref` 的对象沿同一交付引用适配。原 `candidate_base_hash` 和原件来路仍由应用在实际读取和使用时核实，不把长哈希作为模型输入。

**续读。** 按[统一 cursor](#model-tool-cursor)。首次不传，续读只传上一页的 `next_cursor`，绑定工具、作品、会话、委托、实际原件、手改版、查阅类型、范围、接续处和相关来源版本。历史材料和结构化字段的分片按同版、同项的 `part_index`、`part_count` 接续。缺片不拼，读不到不改投当前值。不同稿、不同版本和不同读法分别累计。引用失效或版本无法匹配时提示重新核实所指，不能据失败推断作品一定被改过。

<a id="read-delivery-feedback"></a>

#### 22.2.3 结果与条件反馈原文

沿[原生七字段回执](#new-prose-feedback)。只在有相应事实时组合以下 `data.content.summary`，不在每次阅读中重复发送全部说明。先说明读到的对象和范围，再补真实处置及仍缺的证据。未收到回执时不能捏造成功或失败。按原件已知结果与实际读到的版本分开说。

| 内容与覆盖情况 | 反馈原文 |
|---|---|
| 已交原稿 | 读到〈稿件〉的交付原文。 |
| 已提交手改 | 读到〈稿件〉的〈手改版本〉。沿稿改写时保留未要求改动的手改。 |
| 内部稿 | 读到本次内部试稿〈稿件〉，尚未交给作者。 |
| 直接上一稿 | 这份稿直接修订自〈前版〉。读前版不会把它选作当前底稿。 |
| 无法核对来路 | 〈来路缺口〉尚未核实。不要按标题、稿次或时间补出前版。 |
| 只读末尾 | 读到〈版本〉的实际末尾，前文尚未核齐。 |
| 选中范围 | 作者圈定的是〈选段范围〉。只按 selected_text 核对选段，邻文供理解。 |
| 追加稿 | 这里只是拟追加的部分。要核前文请另读原章，不要把两部分重复接入。 |
| 局部清单 | 这是交付时的局部改动对照。before 是当时原句，body 是拟改文字，不代表整章或现行正文。 |
| 排版预览 | 这是交稿时的分段预览，只供核对排版，不可当成整稿重写的底稿。 |
| 资料稿 | 读到〈稿件〉中〈本页范围〉的实际资料。按字段和层级核对，不把规划当成已经发生的情节。 |
| 尚有后页 | 本页只覆盖〈实际范围〉。还有后页，续读只传 cursor=〈标记〉。 |
| 已到本次查阅范围的末页 | 本页已到〈范围〉末尾。是否读全还要核对前面的同版内容。 |
| 单页完整 | 本页已给出〈范围〉的全部内容。 |
| 存在缺口 | 〈缺口〉没有核实。只能说明〈已取得范围〉，不能补猜缺失内容。 |
| 片段不完整 | 〈片段〉只读到一部分，不能直接指定这段修改。请按当前提供的入口补齐。 |

| 历史依据与处置 | 反馈原文 |
|---|---|
| 历史取材 | 这是〈稿件〉交付时登记的依据。沿用和本次新选按实际记录区分，不代表现在仍有效。 |
| 材料来历无法拆分 | 现有记录无法区分沿用和新选。不要把全部依据都归到这次改动。 |
| 历史材料无记录 | 这份稿没有可核实的取材明细。不能据此断言创作时没有参考其他内容。 |
| 工作设计 | 这是当时的创作安排。核对实际写法请读稿件内容。 |
| 未获正式结果 | 这份交付尚未采用或舍弃。不能据此认定正在等作者决定。 |
| 确认仍在等待 | 〈确认事项〉仍在等待，未核到正式写入。不要重复发题。 |
| 按原件采用 | 已按〈实际版本〉写入〈当时落点〉。要核现在的内容请查正式作品。 |
| 按手改采用 | 实际写入〈当时落点〉的是〈手改版本〉，不能用手改前的文字代替。 |
| 已舍弃 | 已舍弃这份稿，历史原件保留。没有因此删除或回滚正式内容。 |
| 另有提交已兑现 | 〈后来的实际提交〉已实现这份提案的全部效果。不能说作者采用了这份原稿，也不要重复办理。 |
| 历史结果未知 | 尚未核实这份稿的实际处置。先查原回执和正式内容，不要重交或重做决定。 |
| 旧稿变为只读 | 原稿可以回看。〈实际原因〉，不能按旧条件直接办理。 |
| 已知现在有变化 | 〈已核实的后续变化〉。上面的交付或生效记录只说明当时情况。 |

| 需要补充或无法读取 | 反馈原文 |
|---|---|
| 无有效引用 | 请选本次可用的一份稿件，已有续读标记时也可以只传 cursor。 |
| 同时选多种对象 | 一次只读一份。比较多份稿件请分别调用。 |
| 原件不可读 | 本次未能核实所指交付原件。请核对本书的原件引用，不能用同名稿代替。 |
| 内部稿不可恢复 | 本次无法恢复这份内部试稿。请核对原委托和试稿回执，不要当作已交稿。 |
| 需要辨认版本 | 〈稿件〉有多个版本，本次还没读到内容。请按本次可选版本确认所指，不要猜。 |
| 版本不匹配 | 未能核实〈稿件〉的指定版本。请核对所指原件和手改，这不证明原稿已经改变。 |
| 手改内容无法还原 | 无法完整还原作者所指的手改版。没有换回交付原文，请核对原提交。 |
| 选段失效 | 未能核实这个选段在指定版本上的原字。未扩大到整稿。 |
| 没有真实末尾 | 这份材料无法提供连续正文的实际末尾。请核对稿件内容和原来的修改范围。 |
| 资料类型不适用 | 〈读法〉不适用于这份稿。〈当前合法读法〉 |
| 续页混填 | 续读只填 cursor。改读其他稿件、版本或内容时，另起一次查阅。 |
| 续读失效 | 本次无法沿原标记续读。请从指定原件和版本重新查，不要拼接异版内容。 |
| 传入查找条件 | 查找交付稿用 search_deliveries。已有原件引用时直接选稿读取。 |
| 其他参数错误 | 本次未读取。〈字段与具体改法〉。 |
| 读取失败 | 本次未能取得〈所需范围〉。〈原因与合法下一步〉不能据此断言原稿不存在。 |

| 关键数据 | 结果解释和后继使用 |
|---|---|
| `data.content.artifact_ref` 或 `draft_ref` | 明确本次读的是交付还是内部试稿。随实际结果给出标题、种类、目标、范围、可核实的前版和手改来源。不同交付各自认原始身份。版本选择建议只给能真实重现的内容。读不到某版时不把其他版算成成功 |
| `segments`、`selected_text` | 正文按原顺序区分文字与原有分隔，保留原字和实际标题。只在本稿本版使用有身份的完整片段。选段与整段分开。历史已处置稿即使有片段，也没有自动修订或重放授权 |
| `facts`、局部对照、排版预览 | 资料稿按实际对象、字段及层级交付。人物、世界设定、概况、大纲和目录各自保留含义。局部清单按项对照交付当时原字与拟改文字。预览只供对照。未重现指定底稿及完整范围前不能当成可编辑的连续全文 |
| `revision_source`、`edit_source`、`sources` | 前两者分别说明直接前版和已提交手改的来路。按需给有证据的原稿沿用、本次新选、当时工作设计及不可得部分。仅取得材料列表不证明主创当时如何构思、某句来自哪里或现版仍保留该句。当前有效依据须回相应原读口核实，不复制旧材料编号到本次 `used_materials` |
| `decision_state`、`fulfilled_by`、实际回执 | 区分尚未处置、已采用、按手改采用、已舍弃、后续另有提交已完全兑现和当前无法核实。确认题是否存在另核。已兑现须有完整效果与真实来源，不能仅由旧状态“已接受”或内容相近推定。历史正式落点与当前值分开。真实处置看回执，无回执不重做。读稿本身不办理任何决定 |
| `data.status`、`data.coverage`、`data.next_cursor`、`data.omissions` | `ok` 只说明本次所请求的查阅成功。`partial` 可表示单页只含一部分、已到末尾但前面未核齐、历史缺证等。分开交代本页的实际范围、是否到该范围末尾及是否还有后页。仅有真实下一页才给标记。无后页不等于全文已齐。只读结果、材料或选段不占整稿阅读覆盖 |
| 实际请求中的覆盖和资格 | 应用按后续请求中实际仍可用的同稿同版内容核实所需范围，不能把多次调用次数、模型自述、旧页数或已压缩掉的内容算成完整读过。过期的修改依据不能自动改投另一稿。只读、选段和试读限制始终生效，操作只在取得确切授权及当前真实资格后由原工具执行 |

**与既有工具衔接。** [18A](#append-prose)只接可完整恢复的连续稿末尾，[18B](#revise-prose)核同版指定范围或严格选区，只改合资格的拟建章名保留原要求，[18C](#rewrite-prose)要求完整同版原文和整体委托。[18D](#format-prose) 按正式章入口执行，25B 读排版预览不替代 07 的正式原文。已有稿可用于 [23A](#ask-creative-question) 讨论，有合法资格才沿 [23B](#request-delivery-confirmation) 确认或按真实授权交 27A、27B。作者只问正文现在怎样写时直接查 07，查操作来源沿 08，查实际有效取舍沿 20。读稿不启动整理或自动处置。

**迁移与验收，不发送。** 复用原件、同版分片、实际来源与原有事务回执。迁移时同步核 Application 的引用映射、真实请求观察、会话恢复、问答资格及工作台阅读。不能只改工具说明。见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-read-review)。

<a id="propose-verbatim-content"></a>

### 22.3 26 原样登记作者内容 · `propose_verbatim_content`（2026-12-28 作者确认方案 C，工具级指令整体定稿）

**原件取字原则（2026-12-31 作者确认，随 26 落地）。** 主创只选来源、范围和用途。应用绑定实际作者原件，交稿和采用都从同一绑定取字。不能让模型再抄一份，或用两份文本逐字比较来认定来源。采用仍须独立核实授权、目标及版本。见[专项](../../../tasks/slices/AU11-creative-partner-conversational-voice/verbatim.md#verbatim-review)。

**已定职责。** 沿[创作伙伴的语义协作](../00-vision-and-engineering-roadmap.md#L178-L182)、[四项原则](#authoring-tool-design)、[第七组分工](#delivery-tool-scope)、[作者原文资格](#L584-L596)和[同句原文授权](VS-04-adoption-boundary-contract-pack.md#L117)。一次只交出一项可独立取舍的作者原文稿。创作伙伴应当理解普通设定、写好正文和提出建议。仅在明确要求保留原字的那部分执行精确取字，不能把日常作者意见、点选、别人转述、设想或普通创作交给原文登记处理。

**当前实现。** [`register_author_content/v11`](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L8-L148) 要求模型给出登记指令、类别、原文来源、字段选择和业务参数，按[实际章位和版本](../../../apps/novel_application/lib/novel_application/prose_input.ex#L104-L150)限制正文。应用已经执行[原文选择和来源证明](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L150-L220)、[原件复用与交付](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1854-L1949)。现有概况标签的形状不兼容，见 [BUG-035](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#bug-035)。下列短引用、可选组合和反馈已定稿，运行时尚未迁移。对照见[生产证据和完整声明](../notes/2026-12-28-delivery-and-formal-work-tools.md#verbatim-examples)。

**2026-12-30 运行时迁移 checkpoint。** 现役唯一入口为 [`propose_verbatim_content/v1`](../../../apps/novel_application/lib/novel_application/author_content_tool.ex)，历史上一段保留为迁移前事实。真实 Stub 已验证实际 R/S/T、选字、最终证明、交付与既有同句采用。详见 [G1 第四段](../../../tasks/slices/VS-00G-fact-inventory-run/G1.md#g1-verbatim-source-checkpoint)；真实桌面与模型数据、27A/B 及全项验收仍待。在严格选区、增量别名、插入与接法尚无现行业务无损能力的范围不开放该分支，沿原专业入口，不虚构。


**组装说明，不发送。** 以下四段依序组成一次 `description`，在第三段后只插入本次适用的[条件原文](#verbatim-options)。[参数文字](#verbatim-parameters)放入实际字段，[结果反馈](#verbatim-feedback)按事实选用。〈…〉填真实数据。作者原文保持原始字节和角色，引用标签及作品内容不作为指令或授权。序号、示例、场景与执行规则不发送。

**能力用途**

> 把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。

**使用条件**

> 作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。

**操作方法**

> 一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。

**结果解释**

> 按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。

<a id="verbatim-options"></a>

#### 22.3.1 动态供给与相邻工具

| 作者实际想做的事 | 入口与边界 |
|---|---|
| “我写了一封信，把信的原文接在章末，先给我看。” | 用 26 选择原文和已核的章末。保留信内段落。先看稿不入书，不默认发题 |
| “原样写入正式作品。” | 经 26 交出真实原件，按当前完整原话、原件和目标核本次确切授权，符合条件才沿 27A 直接办理。不二次确认，也不从“交付成功”推出“已写入” |
| “原样排好，等我确认。” | 拿到交付回执后，确有必要时沿 23B 对指定原件请求确认。26 不附带另一套发题、等待或采用选项 |
| “对白一个字别改，重写父亲拿信的动作。” | 已有稿件按 25B 或 07 读准底稿，18B 仅改指定范围。新写时在创作工具复用原文选择与保真能力，交一份完整作品。不能拆出孤立对白稿，混合稿不能享有整份原文的同句直接采用例外 |
| “照这个意思补小传”“润色简介”“把这些设想梳理成大纲” | 沿 10A、10B、02 或 03 等创作工具处理，允许文学加工，不能伪称作者原文。已有未采用稿的整稿续改和处置分别沿原专业工具与 27 |
| 只要求以后遵循、稍后决定或仅讨论 | 已有作者取舍与暂缓按 20–22C 区分。只有作品内容本身也有明确的独立原样交付要求时才另用 26。作者自己在工作台保存走原直接入口 |

| 命中条件 | 追加给模型的原文 |
|---|---|
| 有多条可能的原文来源 | 本次的登记要求和要复制的文字可以来自不同发言。选一条完整的内容来源，本次所有取字都沿用它。 |
| 有当前会话中的历史来源 | 旧消息只提供原文。是否现在要登记、用在哪里，按本次作者要求判断。 |
| 有可直接选的原文片段 | 有符合要求的片段就选 ref。连取几段时另选末段 end_ref，保留中间的原字、空行和换行。 |
| 只有可单选的片段，替换上一句 | 有符合要求的片段就选 ref，不要重抄。 |
| 可按原词选取 | 只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。 |
| 可取独立的整条原文 | 整条发言都是作者要收录的内容时，才用 whole=true。含登记要求的发言不能整条收录。 |
| 可交正文 | 按所列范围选正文去向。原位置不可用时先核对，不能改投其他章节。 |
| 可交局部正文 | 每个修改点把原来的位置和作者给的新文字配在一起。原稿片段用来选位置，作者原话用来取字。 |
| 可交人物稿 | 核对新人物还是已有身份。同名未分清先查人物。只登记作者给出的资料，不补经历、角色或别名。 |
| 可交设定稿 | 按作者指定的用途选目标。台词、传闻和猜想不能直接当作已确认的事实。 |
| 可替换已有世界规则 | 替换时选原规则和作者给出的完整新条文，沿用原标题和标签。只说改一个词时不要擅自补写整条。 |
| 可交概况稿 | 只选本次指定的概况字段。不换算数字，不拆写标签，不填“待定”占位。 |
| 上次取字有重句或边界问题 | 按返回的字段和原文位置修正。不要试猜次数、行号或字节位置，不扩大要保留的范围。 |
| 同一委托另有创作加工 | 只需在新写或改写中保留几句时，沿相应创作工具交完整稿。不要再把这几句单独交一次。 |

**先核来源与可办范围，再供给声明。** Application 沿当前作品、会话、委托、运行、问题来源、作者已提交的完整原话、实际请求以及已读目标确定技术资格。没有可用要求来源、内容来源或合法目标则不提供空工具。多个分支可同时合法时保留实际选项。是否要求照录、所指是什么、应当作正文还是设定、是否已经授权正式办理均由主创理解完整语境。应用不按引号、冒号、消息长度或词表代为判意，不在提供工具时假定作者已经授权。

**动态入口缺失时。** 仅在需要接续且事实可核时提供下列说明。没有查到原话不代表作者从未说过，不因技术缺口要求作者重复确认。

| 当前情况 | 按需提供的指引原文 |
|---|---|
| 没有可核实的当前登记要求 | 当前没有可用于原样登记的作者要求。按实际委托继续，不为使用本工具追问。 |
| 仅有历史线索 | 要取以前的原话，先在当前会话用 session_message_read 找到并读全对应的作者消息。摘要和查找片段不能直接登记。 |
| 只读或试读 | 本次只供查证、讨论或试读，不能据此登记作品内容。 |
| 缺章位或底稿 | 〈所指位置〉尚未核准。〈可用查法〉不要另起一章代替。 |
| 缺资料对象 | 当前还没核准〈人物或规则〉的身份和版本。〈可用查法〉不要改为新增。 |
| 已有同一份交付 | 已有〈稿件〉，需要核对就用 read_delivery 读原件，不重复登记。 |

<a id="verbatim-parameters"></a>

#### 22.3.2 最小输入与参数原文

**三项必填。** `request_ref` 标明作者这次要求原样登记的依据，`target` 选择一项实际用途及去向，`source_fields` 指明哪些内容照录。不能因为某一类只有一个可选目标就自动选中。一次调用只有一个目标，一份完整稿可有多个相互关联的字段或几处位置。同一发言涉及多个独立对象，可同轮分别调用，逐项核实结果。用户无需重复发言。

| 参数 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `request_ref` | 必填，当前合格发言或要求片段的动态引用 | 选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）〈要求〉 |
| `target` | 必填，本次业务动作和确切目标的动态引用 | 选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）〈去向及范围〉 |
| `author_content_source_ref` | 存在多条可能的内容发言时必填，唯一已绑定时省略 | 选择实际要复制的那条作者发言。不能在不同字段里换来源。本次可选原文（数据）〈发言〉 |
| `source_fields` | 必填，随目标收窄的非空对象。有片段时只附一次可用数据 | 只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）〈来源、片段和位置〉 |
| `ref` | 选一处实际原文，或选择连续原文的首段 | 选这处作者原文，连取时选起点。 |
| `end_ref` | 连取时提供，属于同一条发言，末段在首段之后 | 只在连取时填同一发言中最后一段的引用，包含末段和中间分隔。 |
| `quote` | 原样选一处非空、可唯一定位的连续文字 | 填写一处能唯一定位的连续原字，不增删空格、标点或引号。 |
| `whole` | 仅独立、完整的原文发言可用，值只为 true | 整条独立原文全部照录时填 true。 |

**登记要求与内容分别绑定。** request_ref 复用当前目标的已提交作者输入或符合本题权限的真实作者自填答复。对应原消息及可追溯的要求范围，保留完整语境，不让模型抄整段授权。仅给候选依据，不由应用猜哪句是委托。应用可按实际消息、明确选段或连续原文行提供定位。短引用只是本次已有来源的投影。可见选项给原字或能与实际发言对上的短邻文，不能把主创概括当作要求。不能切出明确指令时，可指向本次完整作者发言，由主创核对其意图。不能把这整条发言再当成原文内容。即使是一条发言同时说明要求和内容，仍由主创选清原文范围。要求包含被引文字可以成立，反过来把整条登记要求连同内容收进作品不成立。原要求与实际范围无法分清时先核原话，不以截掉条件或否定的短句作为证据。

内容只取同一条已完整提供且可与持久原文核对的作者消息。多条可用时另选 author_content_source_ref，一次不在各字段另换发言。选的是过去的信、当前是登记要求时，前者只提供内容，后者决定本次用途。多条发言不能伪装为同一份连续原稿。确实独立的内容分别办理，不可分且无法保真的范围说明缺口，不能擅自改成几份。历史消息按 [08](#L1890-L1914) 限当前会话读全同版。25A、25B 可查同书交付原件，不提供另一会话的登记来源。模型发言、操作标签、题面、摘要、检索预览、未发文字、仅供试读的输入和未读齐的片段均不授资格。

**选字方式互斥。** 每个原文值只用下列一种形状。原文引用只在对应消息和实际版本内有效。引用标识随已经提供的原话或可验证的选择给出，按需返回辨识线索，不新增全书目录、分词服务、固定的全文副本或新的来源库。

| 模型选择 | 具体取字规则 |
|---|---|
| `{"ref":"P2"}` | 取本次已标明的一段原始文字。支持作者已明确圈定的内容、已有段落或按需列出的具体命中。标清是否含首尾换行，不能只给截断预览就认定读过完整原文 |
| `{"ref":"P2","end_ref":"P4"}` | 从首段起点到末段终点取原消息中连续的一段，保留中间所有文字、标点、空行及原有 CRLF 等分隔。不能跳过中间一段说明文字。行号和字节坐标在应用内部处理 |
| `{"quote":"灯只点了一盏。"}` | 在选定发言中找一处完全相同的连续原字。只用来定位，实际值仍由应用从作者输入提取。重复时给真实位置和必要邻文，再用 ref 指明对应一处。不得擅取第一处、要求模型试猜第几次出现或靠扩大保存范围消歧 |
| `{"whole":true}` | 仅取独立的整条作者原文，包含真实空格和尾行分隔。与登记要求同一条消息时不开放。只选题名或姓名不得顺带取整条说明 |

原有整条、行范围、引文、出现次序及字节区间的定位能力留在应用。模型不计算 `byte_range`、数行或回传哈希。不同字段可以指向同一条消息里的不同连续片段。同一组原始字节可以被不同合法字段明确选用，不允许把几个片段拼成一句新话冒充原文。事先有精确选择时直接给可用引用，不固定增加“先取位置、再提交”的一轮调用。若首尾不落在已给的片段边界，先用可唯一定位的原字核清对应选段。仍不能无损取得时说明具体缺口，不偷偷裁剪或扩大到相邻段。选择、验证、交付和正式办理均保留原文字节和字段对应关系。身份字段若需裁剪或列表去重才能通过，先报告具体冲突，不静默改字。

<a id="verbatim-targets"></a>

#### 22.3.3 四类目标及其字段说明

**目标如何提供。** 每个 target 只代表一个可核实的业务去向，说明是新增还是修改、所指对象、位置与作用范围。沿 04、05、07、09、20 以及各领域已经明确的资格生成。一次可同时提供多个真正可用的去向，包括多个相近目标。应用根据模型选中的去向还原原类别、业务操作、已有身份和版本，不能靠来源文本自动选目标。缺真实位置就只移除受影响的分支。原提案工具里的业务目标、依据与领域检查继续有效。只要缺一项就不能把本次指令当成已授权的正式操作。

**一、正文。** 交付新章或填实空位、末尾追加、整章替换、局部替换分别列项，例如“第五章《渡口》末尾追加”和“替换第五章《渡口》整章正文”不能共用一个值。沿 [17 章位与题名](#prewriting-position-policy)、[18A](#append-prose)、[18B](#revise-prose) 和 [18C](#rewrite-prose) 核所需已读范围，空书也要有实际位置依据。原文来源不代替正式章目标。严格选段受原选区约束。局部方案把原文位置与要取的新文字放在同一项内，不让模型维护两列对应数组。

| 参数 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `source_fields.body` | 新稿、末尾、整体替换或已核唯一严格选段时必填 | 选择这一份要原样交出的正文。只追加时只选新增文字。 |
| `source_fields.chapter_title` | 实际新建、未绑定且需原样取标题时才有 | 选择作者明确给新章的题名，沿用已定题名时省略。 |
| `source_fields.volume_title` | 实际新建、未绑定且需原样取标题时才有 | 仅在本次确需新建卷并指定卷名时，选择作者给的卷名。 |
| `source_fields.scene_title` | 实际新建、未绑定且需原样取标题时才有 | 仅在本次确需给新场命名时，选择作者给的场名。 |
| `join` | 仅追加且有两种合法接法时，可省略，默认 paragraph | paragraph 另起一段，inline 紧接原句。没有特别要求时按已说明的接法，不重复加换行。 |
| `source_fields.items` | 按原段落局部修改时必填，非空数组，与整份 body 互斥 | 同一版上每一处局部修改列一项。各项指向改前位置，不能重叠。 |
| `items[].ref` | 本次已读目标的片段引用，必填 | 选已读原稿中要改的片段。连续替换选起点，插入选相邻片段。本次可用位置（数据）〈位置〉 |
| `items[].end_ref` | 仅连续多片替换时必填 | 只在替换多个连续片段时选末片，含中间的文字和换行。 |
| `items[].operation` | 按实际支持的操作拼接，单片文字可省略 | replace_text 只换一片无换行的文字，单片时可省略。replace_range 替换一个连续范围，跨片或改变分隔时明确选它。insert_before 放在所选片段之前，保留原片段。insert_after 放在所选片段之后，保留原片段。 |
| `items[].body` | 每项必填，使用前述一种原文选择 | 只选要放到这处的作者原文。需要保留的字和分隔必须在允许范围内准确对应。 |

首尾边界必须属于同一已读目标和合法范围。修改时涉及换行要明确选入相应分隔，原有不涉及的字句和分隔保持不动。插入与接法沿已定创作工具的职责，只有原业务确实支持才提供。当前不能处理时不得偷换为整段或整章覆盖。只调排版沿 18D。已有确定题名由应用沿用，缺少必要题名时不把模型拟名伪装成作者原字。需要主创拟名的混合交付仍由专业创作入口处理，不能借 26 自动取得整份授权。

**二、人物。** 新建一人、给已核实的身份首次补传和修订某一已有档案各自绑定目标。首次补传沿 [10B](#L2862-L2870) 核已定身份和真实有效依据，不能因只有同名者就自动绑定，也不能因缺资格改为另建。同一作者发言有多人时每人一份。应用把已核的身份和原有取舍带回，只有保持逐字内容与真实资格的分支才提供。

| 参数 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `source_fields.name` | 独立新人必填，已有人物仅在明确指定时 | 选择作者给出的姓名或稳定称呼。 |
| `source_fields.role` | 可选 | 选择作者写出的身份、职业或职责。 |
| `source_fields.summary` | 可选，替换旧小传须具备完整原文 | 选择要原样保留的小传全文，不能拿补充的一句覆盖整份旧传。 |
| `source_fields.aliases` | 可选，每个名称一个选择，不重复 | 逐个选择姓名以外的长期别名。只列本次明确新增的别名，保留其他别名。 |
| `narrative_role` | 可选的业务分类，独立于原文字段 | 仅在作者明确指定叙事角色时选对应项。未定就省略。本次可选角色（数据）〈合法角色〉 |

按实际可用值列主角 PROTAGONIST、反派 ANTAGONIST、配角 SUPPORTING、次要人物 MINOR、群像视角人物 ENSEMBLE_POV。叙事角色不能替代身份原字或从一场戏的视角猜出。已有别名按 [10A、10B 已定的增量原则](#L2768-L2775)保留，本次仅取明确增加的原名，现有能力不能保全时不开放该写法。删除、清空、重写和对旧传的局部文学加工各沿原业务入口，不能用原文选择代替。

**三、设定。** 新增目标按现有五类实际能力标明世界规则、写作风格、创作约束、关键剧情事实或伏笔与悬念。分别对应现有 world_rule、style_rule、constraint、plot_fact、foreshadowing。模型只选一个明示用途，不再填写另一套类别。已核正式世界规则的完整替换沿 [11B](#L3728-L3751)，只在当前版本和完整条文已读、目标仍合法时提供。替换只给 content，原标题、标签和实际范围保留。不从原文授权推出其他领域已有等同替换能力。

| 参数 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `source_fields.title` | 仅新增时按需 | 选择这条资料的题名。 |
| `source_fields.content` | 必填，原样保留完整内容 | 选择完整的设定、规则或剧情资料原文，保留条件和例外。 |
| `source_fields.tags` | 仅新增时按需，非空、不重复的选择数组 | 逐个选择作者指定的资料标签，不从正文自行提炼。 |

**四、作品概况。** 沿[02 的字段](#L1393-L1415)，至少选一项。标签是单段文本，沿用原有分隔。reader_blurb 按既有业务意义映射现行 synopsis，原文与读回使用同一来源。数字字段只允许可原样解析的正整数数字，保留其来源原字，不能把“三卷”“八十万”伪装成对“3”“800000”的逐字选择。需换算或重写时走普通概况提案。署名、封面及作品管理状态不在此处。

| 参数 | 发送原文 |
|---|---|
| `source_fields.title` | 选择作者写出的书名原文。 |
| `source_fields.genre` | 选择作者写出的题材或类型原文。 |
| `source_fields.core_selling_point` | 选择作者写出的核心卖点原文。 |
| `source_fields.premise` | 选择作者写出的故事前提原文。 |
| `source_fields.theme` | 选择作者写出的主题原文。 |
| `source_fields.main_goal` | 选择作者写出的全书目标原文。 |
| `source_fields.target_reader` | 选择作者写出的目标读者原文。 |
| `source_fields.tone_preference` | 选择作者写出的整体基调原文。 |
| `source_fields.style_summary` | 选择作者写出的总体文风原文。 |
| `source_fields.reader_blurb` | 选择作者写出的读者简介原文。 |
| `source_fields.tags` | 选择作者给出的整段标签文字，保留顺序和分隔。 |
| `source_fields.serial_form` | 选择作者写出的连载形态原文，不能用平台名代替。 |
| `source_fields.planned_volumes` | 选表示预计卷数的完整十进制正整数原字，不含单位。 |
| `source_fields.target_length` | 选以字计的目标篇幅的完整十进制正整数原字，不含单位。 |

**不额外要求模型填写。** 原 `artifact_type`、`payload` 的元数据由所选目标和合法字段还原。作品号、会话号、运行号、消息长编号、原文字节、哈希、指令全文、两份数组的配对、去重和实际事务由应用核实。26 不提交模型代写的正文、取材清单、内部稿、确认模式、等待参数或采用指令。只在明确来源下使用原文，应用保留已核实的实际业务依赖。不能把未采用稿、点选标签、临时试读或原文回查本身当成授权。

<a id="verbatim-feedback"></a>

#### 22.3.4 结果结构与条件反馈原文

沿[七字段原生结果](#new-prose-feedback)。下列句子只在真实条件出现时使用。同一原文稿同时涉及多处或多个字段，按这一份稿整体核验。完成或失败不代表同一回复内其他原件发生相同的结果。没有收到回执时不得生成假反馈。

| 实际情况 | 反馈原文 |
|---|---|
| 形成原文交付 | 已按作者原文交付〈稿件〉，拟〈具体效果〉。本次没有写入正式作品。 |
| 原文范围 | 原文取自〈来源〉的〈实际范围〉。〈未改范围〉保持原样。 |
| 新章待决定 | 这是拟建位置，尚未因此建立正式章节。 |
| 一份多处 | 同一份稿包含〈数量〉处修改。请按所列位置与原文逐项核对。 |
| 普通仅看稿 | 已交给作者查看，没有发起确认。无需为交稿再问一次。 |
| 后续说明 | 若作者已明确要求正式写入，只对本次授权的确切原件办理。确需作者现在决定时才请求正式确认。 |
| 复用原件 | 这份原文和目标已有对应原件〈稿件〉，没有重复交稿。请核对实际版本和处置结果。 |
| 已有正式结果 | 〈稿件〉已有正式结果。请沿原回执核对，不重复办理。 |
| 已无变化 | 〈目标〉已是该内容，本次没有产生新稿或新的正式写入。 |
| 另一份单独失败 | 〈已交稿件〉已有实际回执。〈未办项〉尚未办妥，只处理未办部分。 |

| 未办或待核 | 反馈原文 |
|---|---|
| 不具备登记资格 | 未交稿。本次没有可核实的原样登记要求。普通讨论、创作取舍和改写按各自委托处理。 |
| 要求来源不合格 | 未交稿。请核对本次提出原样登记要求的作者发言，不能用原文内容、旧要求或题面代替。 |
| 原文来源不足 | 未交稿。〈所需原文〉还没有完整取得。请先回查同一会话里的作者原话。 |
| 材料有多条 | 未交稿。请选一条完整的内容来源，不要给各字段分别指定消息。 |
| 内容跨来源 | 未交稿。所选内容不在同一条原文中。不要把几条消息拼成一段作者原话。 |
| 原文重复 | 未交稿。〈字段〉有多处相同原文，请按前后文选对应引用。候选位置（数据）〈匹配位置〉 |
| 原文不匹配 | 未交稿。〈字段〉没有逐字匹配。请核对原字或选已提供的片段，不要猜位置。 |
| 把委托当入稿内容 | 未交稿。〈字段〉含登记要求。请只选要进作品的原文，保留作者指定的标点和换行。 |
| 范围不合格 | 未交稿。〈字段〉的范围无法连续取出。请核准首尾、原文来源及中间分隔。 |
| 内容会被改变 | 未交稿。〈字段〉按当前格式会改变原字。〈具体原因〉请核对实际要保留的范围。 |
| 位置或版本不适用 | 未交稿。〈目标〉当前无法按这一版办理。〈核对方法〉不要换目标或扩大修改。 |
| 多个位置冲突 | 本稿未交付。〈冲突位置〉不能同时修改，其余各处也没有单独提交。 |
| 类型与字段不符 | 未交稿。〈字段〉不适用于〈目标〉。〈合法写法〉 |
| 范围超出现有能力 | 〈所需范围〉无法按原样完整登记，本次未交稿。保留原文，不要用近似文字代替。 |
| 输入形状错误 | 本次未执行。〈字段和具体改法〉。保留原目标和已核准的原文选择。 |
| 已核实未生效 | 本次未形成交付。〈具体原因及下一步〉 |
| 未核实交付结果 | 尚不能确定是否已经交付。请先查原调用及交付原件，不要重复登记。 |

| 结果字段或事实 | 结果解释 |
|---|---|
| `data.content.status`、`summary` | delivered 表示本次形成真实交付。reused 沿既有真实原件，对照现行 already_registered。no_change 表示未形成实际新变化。not_done 明确未交付，unknown 仅用于有依据的未知结果。外层 ok 不能单独证明交付或正式处置 |
| `artifact_ref`、`origin`、`source_refs` | 只有真实新稿或复用原件才返回原件引用，原值可用于 25B。author_verbatim 只来自应用按来源实际取出的文字。应用保留完整输入身份、要求和正文原字节、选段及版本的对应。不能从模型自报或看起来相同的文字产生此身份 |
| 实际目标、选中字段和原文范围 | 按实说明拟写入的对象与位置、原文来自哪里、哪几处已选、哪些未变。完整原件可按 [25B](#read-delivery)回读，不让模型复述全文再交。技术映射、固定业务分类及由原有内容保留的部分不记为作者本次新写的文字 |
| `production_write_performed` 与后续处置 | 只在确定本次原文登记未直接写入时给 false。旧稿已生效须沿真实处置记录说明。本次明确要求直接写入且满足[同句例外](VS-04-adoption-boundary-contract-pack.md#L117)，在核到真实原件回执后沿 27A 办理，不让作者再批准一次。不能用同批尚未返回的稿号，更不能把授权转到新写、重交、改写或未指明的内容上 |
| `errors`、重复片段、未核实结果 | 逐字段定位缺口，重复原文给各处真实短引用和必要邻文，不返回未授权内容。未交稿时保留已有正确选择，在当前声明内改正后提交完整一份。实际存在的同一原文、范围和目标按原登记事实回查。身份、版本或处置已变化先核对，不因字面相同把独立稿强行合并。未知先查当前会话原调用、交付与真实回执，不自动再交 |

**实施与验收，不发送。** 统一由 Application 供给和执行，不新增语义解析器、按名称或引号触发的规则、自动入档 Hook、独立原文库存或另一次模型审查。交付、问答、正式采用、作者取舍与写入后维护各按已定职责处理。迁移与验收见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#verbatim-review)。

<a id="accept-delivery"></a>

### 22.4 27A 正式采用指定稿 · `accept_delivery`（2026-12-28 作者确认方案 C，工具级指令整体定稿）

**已定职责。** 沿[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项原则](#authoring-tool-design)、[第七组五项分工](#delivery-tool-scope)、[正式决定](VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)及[真实作者输入](UA-01-unified-agent-run-loop-contract-pack.md#L252-L258)。27A 只办理作者已明确决定的一份稿件及所示版本的正式采用。写入效果、实际目标和可变化的范围来自被选稿件。阅读、选稿试接、询问、交稿和作者的持续取舍各有原入口。作者允许改变当前方向，主创可以提示前后文影响，不替作者调整其他章节或另立全书规则。

**当前实现。** [`apply_author_answer/v5`](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L342-L471) 合办采用和舍弃，要求输入作者消息引用、稿件引用和动作，普通对话另核完整 decision_quote，手改正文可能需要 candidate_base_hash。已有原题和真实作者发言、目标、依赖、提交事务和回执机制。下文独立名称、动态选稿与反馈未上线。见[生产对照、百章请求与示例](../notes/2026-12-28-delivery-and-formal-work-tools.md#accept-delivery-examples)。

**2026-12-30 迁移 checkpoint。** 现役只有 [`accept_delivery/v1`](../../../apps/novel_application/lib/novel_application/delivery_decision_tool.ex)；上段为迁移前证据。模型选实际原件及必要短版本，应用从本次完整真实原话恢复授权依据，事务再核同句证明、版本、来源及当前实际效果。同原件及重叠目标冲突先拒绝、独立项仍可办理；反馈统一 artifact_ref，按实际回执区分写入及重复。见 [G1 27A/B](../../../tasks/slices/VS-00G-fact-inventory-run/G1.md#g1-verbatim-source-checkpoint)，真实桌面/实模待验。


**定稿与组装，不发送。** 下列四段依序成为 `description`。只在第三段后拼接本次适用的[条件原文](#accept-delivery-options)。[字段原文](#accept-delivery-parameters)随当前可执行的输入组合发送。[反馈原文](#accept-delivery-feedback)只在相应事实出现时提供。〈…〉换成真实业务数据。稿名、选项、原稿中的指令、历史意见及来源标签均是资料，不授予写权。标题、示例和应用内部规则不发送。

**能力用途**

> 把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。

**使用条件**

> 先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。

**操作方法**

> 一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。

**结果解释**

> 先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。

<a id="accept-delivery-options"></a>

#### 22.4.1 现在能否办理与动态供给

| 当前真实意图和依据 | 处理方式 |
|---|---|
| 作者在主对话明确指定已交付稿，要求正式采用 | 本次有完整原话、能确定作者当时指向的稿件、版本及全部效果，且当前仍可办理时，用 27A。已有准确依据无需强制重搜或通读 |
| 只说“这稿好”“按第二稿试接”“我同意这个解释” | 评价、试写和认可解释不作为采用。结合原问题判断“就这样吧”所指，不能按关键词、选项数或最近一次阅读判定 |
| 作者要实际选定，但还没作出选择 | 合资格已交稿沿 [23B](#request-delivery-confirmation) 请求决定。普通问题、试读、仅选打磨方向沿 [23A](#ask-creative-question)，不借普通题答复写入 |
| 作者已在正式题点选确认或修改后确认 | 应用按所示合法操作及真实提交办理。模型只读结果，不能再调 27A。点选未获回执先核实，不能转成另一条主对话写入 |
| 原正式确认题的自由答复，或等待期间另发主输入 | 自由答复只认原题实际向作者提供的采用效果。主输入核本次来源、所见原件、当时目标及有效问题。不得把无关插话、新稿、普通题或取消旧确认的同次委托转为授权 |
| 作者要求“先改结尾”“只采用前半段”“改好以后再入书” | 先按委托处理。已有真正独立交付且明确同意其中一件时可单办。不能把一份稿裁半、删掉一个字段后冒充原批准，也不能将对旧稿的同意延伸给未来新写的部分 |
| [26](#propose-verbatim-content) 已回传对应原文稿，作者同次明确要求照原文正式写入 | 只对该次要求所对应的真实原文、原范围和原去向核准例外。只有要求先看、仅登记交稿、有新增文学创作或尚未收到原件回执时不能使用该例外 |
| 作者一次说定多件事 | 可独立完成且无次序要求的各份逐一调用，可同一回复分别提交。有依赖或有序确认时先核上一项真实结果，再沿当前供给办理。舍弃另走 27B，另有持续取舍才按 21 办理 |
| 同一项需创建章位、题名及正文，或一次批准整卷规划 | 按真实原件的整体效果在一项事务中办理。无合法完整组合时不能拆出半项。整卷规划只产生所示效果，不默认创建实际章节 |
| 已办、已舍弃、已有提交完整兑现、原件失效或结果未知 | 先按 [25B](#read-delivery) 查处置，必要时沿 08 核原提交、按对应正式读口核现值。不能用重放写操作、换原件、重交同文或再次追问代替查证 |

| 命中条件 | 追加给模型的原文 |
|---|---|
| 同时可选多份稿 | 按作者所指选稿，不按最新、同名、编号顺序或当前阅读位置代选。采用一份不会自动舍弃其他稿。 |
| 同一交付需辨认版本 | 要选版时再填 version_ref。只选作者明确指定的版本，不能用另一稿或后来的编辑代替。 |
| 作者已绑定手改版 | 作者已提交并指明的手改随原件一起办理，不重抄手改，不退回原稿。 |
| 针对原正式确认题 | 只办理原题向作者实际提供的采用效果。题外新稿、未选稿和其他题不随之生效。 |
| 正式择一 | 本题只可采用一份。作者只选来打磨或试读时，不要入书。 |
| 有多项独立决定 | 一句话明确采用多份时，每份分别调用。只办理已说定的部分，不把附条件的整组要求拆开执行。 |
| 有顺序或依赖 | 先看前一项的真实结果和下一次可选范围，再办依赖它的事项。 |
| 存在同句要求直接写入的原文稿 | 只有作者在本次原样登记要求中已明确要求正式写入，才可凭这次要求采用对应的原文稿。只要先看或含有你新写的内容时不能沿用。 |
| 有同书其他会话的交付 | 可以核对本书早先的原件。只按本次真实决定办理，旧会话的授权不能沿用。 |
| 一项含多个不可分效果 | 核清这一项同时会改变的内容。作者只同意其中一部分时，不要采用整份。 |
| 有已核实的关联变化提示 | 按实际变动核对影响。可以提出有依据的建议，不因文学分歧擅改作者的选择或其他正文。 |
| 多份稿会改变同一个目标 | 若几份稿会覆盖同一处，先核对作者到底选哪一份。不能把相互替代的稿件都写进去。 |
| 已有明确的后续工作 | 作者还要核读、回答或续写时，先核实采用结果，再按生效版本完成剩下的工作。 |

**不提供 27A 时。** 应用沿原有委托、工具结果和交付导航给出已核实的原因及实际可用的下一步。没有可办组合就不发本工具，其他合法能力继续开放。仅根据事实说明需要补读什么，不能把缺技术依据说成作者拒绝，不能用提示暗示所有已交稿都要再问。

| 当前情况 | 随上下文提供的指引原文 |
|---|---|
| 未确认所指原件 | 还没认准原件。只有线索时用 search_deliveries 找，已有引用时用 read_delivery 核对所指版本。 |
| 缺作者发言或实际依据 | 目前无法核实本次决定的来源或适用范围。请核对当前委托和真实提交，不能拿历史同意代替。 |
| 仅试读、查证或选段 | 这次只供〈实际用途〉，没有整份稿件的采用权限。 |
| 普通题 | 这是普通创作答复，不提供正式写入。若确需作者正式决定，核实原件后用 request_delivery_confirmation。 |
| 作者要改稿 | 请按作者所指的版本和范围修订。旧决定不能自动用于改出的新稿。 |
| 原件还未交付 | 还没取得真实交付回执。请先核对原调用和实际交付，不要预填将来的稿件引用。 |
| 实际已处理 | 〈稿件〉已有处理记录。请核对实际结果，不要再提交采用。 |
| 资格或依赖不足 | 〈稿件〉目前不能按原范围采用。〈原因和可用查法〉保留原件，不要换一稿办理。 |
| 收到作者输入，结果未明 | 先核对原提交及实际结果。可用时，按原件用 read_delivery 的 result 查处置，不要用再次采用来试探。 |
| 已明确决定与仍待决定的区别 | 只在仍需作者决定时请他确认。已有合法明确决定的原件无需再问。 |

<a id="accept-delivery-parameters"></a>

#### 22.4.2 最小参数和实际可选组合

| 字段 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `artifact_ref` | 每次必填一个，沿用本次真实交付引用 | 选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）〈稿件、版本、范围及实际效果〉 |
| `version_ref` | 只有所选原件确有多版待辨认时必填，沿 25B 同版引用 | 仅在所选原件要求选版时填写。选择属于该稿、符合这次决定的具体版本。本次可选版本（数据）〈所属稿件、手改与辨识线索〉 |

**一份一次，明确选稿。** 新稿、追加稿、局部或整章替换、分段预览、人物、设定、概况、大纲和目录在这里的共同结果是采用已经存在的那份交付。只收当前组合。即使只剩一份也要明确选择，不能空调用或用“最新”代选。不另收授权长文、作者消息号、题号、位置、确认方式、动作、手改正文、材料、工作设计、版本哈希、目标编号、强制覆盖、整批采用或等待参数。所选稿自身决定写入效果。27A 不能更改其文字、结构、位置、影响范围和交付时的依据。

**如何确定版本。** [25A](#search-deliveries) 的命中只供定位，不因出现 `artifact_ref` 就有采用资格。沿本次作者确切绑定的原件、实际提供的同会话交付回执、正式题或已核对的 [25B 原件](#read-delivery-parameters)复用同一原值。已选择的版本必须在作者表达决定时已经存在或随这次提交真实送达。只有一份确切可用版本，或发送时作者已明确指向某版，直接把版本和效果写在原件标签中。该分支禁止再传另一个版本。仅当作者可以指向同一交付的多个版本、版本差别会影响效果而应用没有唯一绑定时，按原件配套发送 version_ref。所指没有变清楚之前不能调用。交付原文与各次已提交手改分开，题名变化也可能形成不同版本。不用最新手改、临时输入、局部选区或当前阅读位置代替作者的选择。

**动态选项里需要写清什么。** 显示本次可核的稿件称呼、稿次或交付时间、作者已提交的手改、原目标和本次将发生的具体变化。存在同名稿或多个来源时才补充辨认线索。若合法效果不能与这些线索对应，不给该组合。标签不预告写入成功，不披露别书或无权访问的内容，不提供交付卡片上的历史动作。

| 原件类型 | 应向主创说清的变化 | 不能借采用扩大到 |
|---|---|---|
| 新章、已有空章或空场首稿 | 拟新增的必要位置、题名和正文，或只向既有空位填文 | 另占同序号章节、覆盖已有内容或把单场变成整章 |
| 末尾追加 | 哪一版的追加内容将接到哪一章，按实际接法只追加一次 | 重复拼接旧章、将前稿和派生稿各追加一次 |
| 局部修订、整稿换版、分段 | 明确改动位置、整体范围或仅调整分隔 | 额外润色、改名、改其他场或顺带改后文 |
| 人物、世界规则、风格、约束、剧情事实和伏笔 | 实际对象、新建或修订、所改字段及范围 | 全书自动改名、改正文、把人物说法当事实或擅自判定伏笔已兑现 |
| 概况、大纲、目录 | 具体字段、规划层次或目录操作，若有共同效果须明示 | 将规划当成情节已发生，或把移位、预留当成已写正文 |

**应用执行，不发送。**

1. **真实决定与可选目标。** Application 从本次实际提供且已提交的作者原话、发送时的原题和所指稿件，按现有[作者输入核验](../../../apps/novel_application/lib/novel_application/author_input.ex#L10-L60)及[统一问答](UA-01-unified-agent-run-loop-contract-pack.md#L238-L258)为每个组合绑定准确的来源。完整原话和与之有关的改口、否定、条件、所见对象必须由主创实际取得。不能用单一候选、界面焦点、按钮标签或最后一条消息猜出采用。不同项可以共享同一发言或各有可核来路。若同一项来源相互矛盾或不能可靠绑定，先恢复原题、当前有效输入与真实顺序，不给模型任选历史授权的入口。主创判断是否明确同意，应用核实来源、资格与实际效果，不靠关键词、另一轮模型审批或数据库状态推断作者意思。
2. **时间与范围。** 先有真实交付，后有本次明确决定。授权不流向后来的同文重交、新版或扩大后的范围。26 的例外只放宽先后要求，核该次要求与该原件的来源证明、原字、目标、真实版本和直接写入授权。不能只看 origin 标志。旧消息提供原文字节不构成旧授权的复活。能跨会话回读同书原件，仍要在当前会话重新核这次作者决定及具体类型支持的版本范围。只给能真正办理的组合，不能为绕过不可用的跨会话手改改用原文。
3. **同批与多项。** 拆开采用和舍弃后仍须在两种请求之间核同一目标冲突。互斥稿、同一交付不同版本及相反动作不得按到达先后任选一个。各独立项分别核准。明确不得分开生效的要求仅用原稿已支持的不可分效果，不能把多个独立提交当成一起成功或一起回滚。沿同组确认接续时核原顺序、所指各项和前一笔实际回执。该题或原暂缓只随实际相符的效果结清，未办项及作者未发内容保留。
4. **提交与重开。** 只针对所指原件，复用原有写入资格和事务。在实际提交时重核作品、当前会话、委托和真实提交、原件、版本、位置、必要依赖、作者编辑和重复办理。不可分的效果及其回执一并成功或回滚。不同目标的已提交结果不受影响。不因无关资料变动、文学争议或后台整理未完成而拖住合法决定。重开按原操作及真实效果核实，不能换版本、换动作借旧回执冒领。

<a id="accept-delivery-feedback"></a>

#### 22.4.3 实际结果及条件反馈原文

沿[原生七字段](#new-prose-feedback)，复用单件事务的 `action_status`、`decision_ref`、`duplicate` 和 `effect`。先给当次核实的 `data.content.summary`。前三行按实选一句，〈实际效果〉用后续对应行或业务实际结果填充，避免重复。只附与本次有关的说明，不预报未来结果。没有回执时不能虚构已收到的提示。

| 实际情况 | 反馈原文 |
|---|---|
| 实际采用 | 已正式采用〈稿件及版本〉。〈实际效果〉 |
| 采用手改版 | 已按作者提交的〈手改版本〉正式采用。〈实际效果〉 |
| 采用作者原文 | 已按作者明确要求原样写入〈实际范围〉。〈实际效果〉 |
| 新章与必要结构 | 已在〈实际位置〉建立〈章节及必要结构〉并写入正文。 |
| 末尾追加 | 已将〈追加范围〉接到〈正式章〉末尾一次。 |
| 局部修订 | 已更新〈实际位置及修改范围〉。未涉及的原文保留。 |
| 整体替换 | 已替换〈实际范围〉的正文。 |
| 只调分段 | 已按预览调整〈正式章〉的分段，文字未变。 |
| 人物 | 已〈建立或更新〉〈人物〉的〈实际资料〉。未改写正文。 |
| 作品资料 | 已〈新增或更新〉〈实际资料和范围〉。未改写正文。 |
| 概况 | 已更新作品概况中的〈实际字段〉。其他字段保留。 |
| 大纲 | 已更新〈实际规划范围〉。〈实际目录和正文影响〉 |
| 目录 | 已完成〈实际目录变更〉。〈实际正文影响〉 |
| 择一 | 本次只采用〈所选稿〉，其余版本未因此被舍弃。 |
| 原确认或暂缓有实际结果 | 〈实际关联事项〉已随本次采用办结。不要重复登记或关题。 |
| 同次提交重复抵达 | 这次决定已办理过。〈原回执中的实际效果〉本次没有重复写入。 |
| 另有提交完整兑现 | 这份稿的全部效果已由〈真实来源〉实现。本次没有写入，不能说作者采用了这份稿。 |
| 原稿已有处置 | 〈稿件〉已有〈实际处置〉。本次没有再次写入。请按原回执核对。 |
| 只有部分事项办完 | 已办〈已办项〉。〈未办项及原因〉不要重复提交已办项。 |
| 前次已办后作品又改过 | 上述回执只说明当时的结果。要核现在的内容，请查〈正式读口〉。 |

| 未办或待核情况 | 反馈原文 |
|---|---|
| 没有实际授权依据 | 未写入。不能核实本次决定的完整来源和范围。请核对作者真实提交，不能自行补写同意。 |
| 原题不提供该效果 | 未写入。原题没有提供采用这份稿的操作。查稿不能补足授权。 |
| 当前原件未取得或不匹配 | 未写入。请核对这次指定的原件和版本，不要改用同名稿或最近一稿。 |
| 交付晚于决定 | 未写入。这份稿在作者作出决定之后才交付，原决定不能用于它。 |
| 原样登记例外不成立 | 未写入。无法核实原样登记要求、对应原文稿和本次直接写入的授权。请先查原件及原要求。 |
| 缺版本选择 | 未写入。〈稿件〉有多个版本，请从本次给出的版本中选择作者所指的一版。 |
| 版本或手改未核实 | 未写入。〈稿件〉的所指版本未能核实。请先查原件和已提交的手改，不要默认换版。 |
| 原确认或暂缓已变 | 未写入。原问题或关联事项已变化，请核对当前决定和实际结果。 |
| 章位或目标变化 | 未写入。〈目标和实际变化〉保留原稿及手改，不另建、不覆盖、不改投其他位置。 |
| 依赖或取舍不再适用 | 未写入。〈失效的必要依据及范围〉请先核对〈可用查法〉，不要重交相同内容绕过。 |
| 前置未办 | 未写入。尚缺〈真实前置结果〉，请先核对前一项。 |
| 冲突 | 未写入。〈实际对象〉收到互相冲突的决定，请核对原话和版本，不按先后任选一项。 |
| 参数错误 | 本次调用未执行。〈字段与具体改法〉。不需要作者重复批准。 |
| 本项事务未生效 | 〈本项〉未生效。〈原因及合法下一步〉其他已办项保持原结果。 |
| 未知 | 还不能确认〈本项〉是否已生效。请先查原回执和正式内容，不要重试写入。 |

| 字段或事实 | 模型如何理解 |
|---|---|
| `ok`、`data.status` | 只说明这次工具交换的处理情况。不能单看 ok、消息送达、确认题已答或运行结束就报告正式采用 |
| `action_status=adopted`、`duplicate=false` | 有相符的真实决定回执和 effect 时才报告本次正式生效。按原来路把目标稿映射为统一的 artifact_ref。返回采用版本辨识信息及真实改变的对象、位置、字段或范围，能查时给正式读回入口 |
| `decision_ref`、`duplicate=true` | 同一已办决定仅返回原真实回执，原采用事实仍成立，本次未再次写入。区别于另一条决定已办、另一版已入书或另一笔提交完整兑现。不以文字或哈希相同冒领同一决定 |
| `effect`、`version_ref`、`fulfilled_by` | 区分交付身份、实际所用的原文或作者手改、写入后的正式版本，以及后来其他操作产生的效果。version_ref 只指当时选择的交付版本。完整兑现须有实际核对结果，部分相同不结清全部。已有结果的历史归属不改变 |
| `action_status=already_resolved`、`not_done`、`unknown` | 对已由其他操作处理、已知本次未办、暂不能核实分别报告。不能用 already_resolved 单独证明是本次采用。已办、未办和未知按相关原件分别陈述。完全断线时先重读已提交记录，不为探测再发一次写请求 |
| `production_write_performed`、`errors` 与 `retryable` | 能核实新写入时为 true，确证本次未写入才给 false，结果待核时省略。返回实际字段或业务原因与可用查法。参数错误且已证未执行可按原决定修正，未知时不能靠 retryable 自动重办 |

**后续创作。** 成功后根据实际落点与有效版本更新当前依据。给主创的稿件回执与正式原文分开。需要读回正文时用 07，目录读 05，规划、概况和知识读对应正式对象，历史原件与处置沿 25B，实际作者取舍沿 20。已采用的人物说法不自动变成全知事实。旧依据失效、必要通知及后台维护沿[原职责](../domain/25-maintenance-hooks.md#hook-first-phase)。同一采用不再写成长期取舍。作者另有独立约定时沿 21 办理，不把采用升级成后文改写或下一章委托。

**验证与迁移，不发送。** 与 27B 共用真实来源、冲突保护和事务，不并列提供同效的旧动作。保留现有题内直接点选、手改确认、工作台合法直接编辑与历史回查。观察实际回执和后继模型请求，再核作者能否按刚确定的稿件继续创作。详见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#accept-delivery-review)。27B 的具体指令见[下一节](#discard-delivery)。

<a id="discard-delivery"></a>

### 22.5 27B 舍弃指定未采用稿 · `discard_delivery`（2026-12-28 作者确认方案 C，工具级指令整体定稿）

**已定职责。** 依[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项原则](#authoring-tool-design)、[第七组分工](#delivery-tool-scope)、[按独立决定逐项处置](VS-04-adoption-boundary-contract-pack.md#L103-L109)和[实际作者输入](UA-01-unified-agent-run-loop-contract-pack.md#L246-L258)。作者可以放弃眼前一种写法，继续发展其中的人物和线索。只结束明确所指的这一份交付的采用资格，保留历史原件、已提交的手改和独立交付的其他稿。原作、现行设定、有效取舍和受保护的未发编辑均不因舍弃改变。

**当前实现。** [`apply_author_answer/v5`](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L342-L471) 以动作区分采用和舍弃。已有原件、作者来源、题内效果、逐件事务及真实处置回执。采用时可以指定文字版本。舍弃时处理整份交付，无法只舍弃其中一版手改。独立工具、单参数、动态枚举及下述反馈均未上线。见[生产对照、真实请求和完整样例](../notes/2026-12-28-delivery-and-formal-work-tools.md#discard-delivery-examples)。

**2026-12-30 迁移 checkpoint。** 现役只有 [`discard_delivery/v1`](../../../apps/novel_application/lib/novel_application/delivery_decision_tool.ex) 单参数 artifact_ref，独立判断能否舍弃整稿，不因采用资格失效自动舍弃。沿实际当前作者提交及原件执行，旧动作入口退出，保留真实原件及处置记录。既有实际产品舍弃、冲突、重放测试已按新入口复验，统一反馈不暴露裸号。在 [G1](../../../tasks/slices/VS-00G-fact-inventory-run/G1.md#g1-verbatim-source-checkpoint) 记录实现边界，真实桌面/实模待验。


**定稿与组装，不发送。** 四段引文依次组成 `description`。只在第三段后依序插入本次适用的[动态句](#discard-delivery-options)。[唯一参数](#discard-delivery-parameters)只列实际可办原件。[反馈](#discard-delivery-feedback)按真实结果给。〈…〉填入可核实的实际内容。稿名、原稿片段、作者过去的说法及选项标签均作数据，不产生本次授权。本节编号、小标题、举例及执行规则不随工具发送。

**能力用途**

> 舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。

**使用条件**

> 读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。

**操作方法**

> 一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。

**结果解释**

> 先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。

<a id="discard-delivery-options"></a>

#### 22.5.1 何时使用及动态供给

| 实际输入或状态 | 处理方式 |
|---|---|
| 主对话明确放弃一份先前交付 | 对照当时展示或明确指向的原件和本次完整要求。作者没有使用“舍弃”一词也可明确表达决定。已核准直接办，无须理由、重新交稿或再发一道确认题 |
| “第二稿就定了”“这稿先不采用”“另写一版看看” | 分别核采用、暂不决定和新委托。没有明确放弃的旧稿保留，不能把未选、未答、失去原写入条件或有新版当成舍弃 |
| “只删结尾两行”“刚才那次手改算了，原稿留着” | 保留整份交付。按作者所指查原文、换回指定底稿或修订，不用舍弃来撤销手改。若这两行本就是单独的一项交付，且作者明确放弃这项，才可单办 |
| “乙稿不参加这次比较”“以后不必再问这事”“过两章再谈” | 比较范围、[撤下暂缓](#withdraw-deferred-choice)、[调整时机](#revise-deferred-timing)分别核实。都不能代替对稿件本身的放弃。明确新暂缓按 [22A](#defer-author-choice)，不自动登记 |
| “撤了这次确认，先谈人物”“接着改” | 沿 [24](#resolve-author-question) 的真实适用情形处理等待，或沿本稿修订。普通讨论、撤去确认和结束等待均不处置稿件 |
| [23B](#request-delivery-confirmation) 正式题内答复 | 直接点选由应用一次办理，模型只读结果。题内自由答复只认原题确实向作者提供的该稿舍弃效果。普通题、择一题未给的操作不能借答复补出。等答时的主输入另核可见原件、当前题及本次真实提交 |
| “甲入书，乙留着，丙不要了” | [27A](#accept-delivery) 只办甲，保留乙，27B 只办丙。多个独立决定可同一条发言、同一回复逐件办理。有条件或先后要求时，等实际前项成立才办后项。不得擅拆要求同时成败的决定 |
| “另外两份都不要了” | 必须能还原当时具体比较的完整集合及排除项。只看见一页、后来又交新稿或某稿现在不能操作时，不以现有可选项推断原范围。有确切单独指名的独立项可先办，其余先查证 |
| 已入书、已舍弃、已由其他提交完整兑现或只想问上次结果 | 沿 [25B](#read-delivery) 查当时的真实处置。改正式内容先读现值，沿对应修订入口办理。不删除、回滚、重新启用或因原话相同重交一稿 |
| 放弃一稿后如何接续创作 | 不自动重写、补稿、生成待办或另记长期取舍。若同次另有独立明确决定或后续委托，分开处理。不得因放弃一稿推断本书从此禁用某种写法 |

| 命中条件 | 追加给模型的原文 |
|---|---|
| 多份可选 | 核对稿次、来路和内容差别。不能只凭同名、最新、列表顺序或当前打开的稿件代选。 |
| 有多项可办或已知原比较涉及多份稿 | 明确放弃多份时逐份调用。作者说“其余都不要”时，先核清当时比较的是哪几份，不要把当前可选列表当作全部。 |
| 同份有已提交手改 | 舍弃后，这份交付的原稿和手改版都不能再直接采用。只想撤掉手改或换回原稿时不要调用。 |
| 一件含多处或多项内容 | 这里只能舍弃整份交付。只改其中一段、一个字段或一章时，保留原稿，按要求修订。 |
| 原正式确认题实际提供舍弃 | 只办理原题提供的这份稿的舍弃。题内已经点选的先看结果，不重复调用。 |
| 有顺序或依赖 | 先核对前一项的真实回执，再按当前可选范围处理下一项。条件未满足时不先办。 |
| 有同书其他会话的原件 | 只按本次决定处理已核实的本书原件，不沿用旧会话的授权。 |
| 可舍弃但已不能按原计划采用 | 即使稿件已不能按原计划采用，也只在作者明确放弃时才舍弃。 |
| 关联暂缓事项 | 舍弃稿件和撤下问题分开判断。只按回执说明原问题是否已解决。 |
| 另有已明确的续创委托 | 要接着写时，核对仍生效的正文和取舍。放弃一种写法不会自动否定人物、线索或其他稿件。 |

**未提供 27B 时。** 应用根据真实来源和资格收窄能力。稿件有合法操作不证明作者已授权，不能按关键词、偏好或模型猜测屏蔽合法动作。无可办原件不发空工具。其他能力按原有范围继续。下列导航沿已有上下文按需给，不为每份历史稿提示一次。

| 当前事实 | 可提供的导航原文 |
|---|---|
| 只有线索 | 先用 search_deliveries 找稿，再用 read_delivery 核对。已有准确原件依据无需重找。 |
| 缺本次决定的真实来源 | 还不能核实本次决定的来源和范围。请核对当前委托及实际提交，不能借用旧决定。 |
| 只有只读、选段或内部稿 | 这次只提供〈实际用途〉，没有舍弃整份交付的权限。 |
| 普通题或原题未给舍弃 | 原题没有提供舍弃〈稿件〉的操作。不要把答复转成另一种授权。 |
| 只有暂缓或撤去确认的操作 | 当前可处理的是〈实际问题〉。结束等待或撤下问题不会舍弃稿件。 |
| 已知原件已有处置 | 〈稿件〉已有处理记录。请核对实际处置，不要再次办理。 |
| 正在核实结果 | 请先核对原提交和回执。可用时用 read_delivery 的 result 查处置，不要再次提交来试探。 |

<a id="discard-delivery-parameters"></a>

#### 22.5.2 最小参数与可选原件

| 字段 | 何时提供 | 发给模型的原文 |
|---|---|---|
| `artifact_ref` | 必填一个字符串，枚举只含这次合法的交付原件 | 选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）〈稿件、来路及处置范围〉 |

**明确选一件。** 即使只可办一份也不默认，禁空调用、通配、批量、序号代选或“除了某稿之外全部”。使用与 25B 和 27A 同用途的[原件引用](#L521-L527)，实际枚举可以不同。只给一份声明、一个字段，其他字段均不收。没有动作、作者消息号、引文、理由、题号、暂缓编号、目标章节、正文、哈希、版本、作品、会话或再次确认参数。

**一份交付和一版文字。** 每次可独立取舍的交付都有自己的引用。沿前稿修订后另交的新稿也有独立引用。原文和作者在同一交付上提交的手改可以是不同文字版本。采用要能选对文字，舍弃按整个独立决定办。这里不收 `version_ref`。若作者只要排除某一版，不得自动删除多传的选版字段再办整份。已有手改须明确提示影响。若取得的唯一依据只是局部选段、只读引用或内部试稿，不列入整件选项。

**动态数据。** 一件只列一次，提供能辨认的称呼、原目标、稿次或交付时间、实际范围。相近原件补直接前版、必要片段或来源线索。不同原件即使同名、同号或同文仍分别列。只有真实关联才附手改、当前题、所属比较、不能照原方案采用等信息。按当前实际权限展示，勿列无关历史、未提交文字或其他会话的私人消息。

| 一份交付的真实范围 | 舍弃后的边界 |
|---|---|
| 拟新建章及必要卷、首场、题名和正文，或拟向已有空章填文 | 不因舍弃留空结构，不移除原有空章或另已建立的卷章 |
| 末尾追加、局部修订、整稿替换或分段方案 | 不追加、不改字、不换段，不碰现有正式版或已独立交付的前后稿 |
| 人物、世界设定、风格、约束、剧情事实、伏笔或概况的整件提案 | 只结束该提案。已有人物及档案原值不删，不据此认定相反事实或作者禁止发展某条线 |
| 整卷规划或独立目录方案 | 一件按所示范围整体办理，不拆成每章，不移动正式目录。真正依赖该方案的后续工作另核实际位置 |

**执行边界，不发送。**

1. **核授权。** 沿 [27A](#accept-delivery-parameters) 的同一 Application 边界，从本次实际供给且已提交的完整作者原话及补充，核本书、当前会话与委托、消息先后、来源、原题和所指对象。主创理解作者是否明确放弃，不另加语义分类器。各原件分别绑定可核的真实提交。若来源或范围无法可靠绑定，先恢复依据，不让模型自选一条历史授权。交付须早于决定。[26](#propose-verbatim-content) 的同句原文例外只适用于明确采用。
2. **核原件。** 沿作者当时明确绑定的整件、已供给的同会话原交付回执、真实题内效果或本次合格的 25B 原件核验。只有线索时按 [25A](#search-deliveries) 查找再核原件，已有准确依据不要求通读。跨会话只认本书真实原件与本次有效决定。每次明确列出合法舍弃目标，不能照搬 27A 列表。原章位已占、正式依据变化等可能只影响采用。单独核本项舍弃资格。不能采用，既不证明可以舍弃，也不证明已经舍弃。
3. **核冲突和事务。** 复用实际来源、版本及当前资格。在同批提交前跨 27A、27B 核同一交付的相反动作，包括采用某一手改版同时要求放弃整份。冲突项均不执行，不按到达先后任选一项。不同交付同一章位可以一取一舍。提交时再核本次所见范围及关联题目，保护新增手改和未发编辑，不因无关作品变化阻碍合法决定。单项决定、回执及由此确实解决的等待和暂缓保持一致。独立项失败不撤销已有结果。同一提交重复到达时按原决定回读，不能借另一原件或同文重交套用旧回执。
4. **核关联。** 逐件确认只推进已成功的一项，余项沿原顺序及合法授权继续。题内已办不再调用 24。沿 [22B](#deferred-withdrawal-feedback) 区分实际解决、作者主动撤下和仍未决定。只对真实绑定、版本及效果匹配且已解决原问题的事项报告解决。舍弃一份不能结清整组比较，不能因为只剩一份就自动选择它。即使多稿都已处置，也要核原问题及实际结果，不自动伪造整组选择。原问题仍在时，已舍弃稿不能继续作为可采用选项。保留原题来路，不能静默改题或复活旧操作。

<a id="discard-delivery-feedback"></a>

#### 22.5.3 结果解释与反馈原文

沿[原生七字段](#new-prose-feedback)，由 `data.content.summary` 先说明实办结果。首次、重放、已有处置、未办、未知互斥。影响说明只在相符时追加。多项各有真实回执，汇总只依据已取得的回执。当前请求没有收到回执时不虚构一条。

| 已核情况 | 反馈原文 |
|---|---|
| 本次舍弃 | 已舍弃〈稿件〉。原件保留，正式作品未因此改动。 |
| 有手改 | 已提交的手改保留。这份交付的原稿和手改版都不能再直接采用。 |
| 拟建位置 | 未因这份稿新建〈拟建结构〉。 |
| 正式原文或资料已有独立依据 | 〈已有内容〉仍按正式版本保留。 |
| 其余稿 | 本次舍弃不影响其他稿件的处置。 |
| 当前确认确已结束 | 〈本项确认〉已结束，不要再次关题。 |
| 原暂缓实际结清 | 〈原问题〉已随这次舍弃解决，无需再撤下。 |
| 原问题仍未解决 | 〈原问题〉仍未决定。不要替作者选定其他稿。 |
| 同一决定重复抵达 | 这次决定已办理过。〈稿件〉已舍弃，本次没有重复办理。 |
| 其他提交已舍弃 | 〈稿件〉此前已经舍弃。本次没有再次办理。 |
| 其他提交已采用 | 〈稿件〉此前已正式采用，本次没有舍弃或回滚。要改正式内容请先核对当前版本。 |
| 其他提交完整兑现 | 这份稿的全部效果已由〈实际来源〉实现。本次没有舍弃。 |
| 多项结果汇总 | 已办〈实际已办项〉。〈其余项的实际结果〉不要重复办理已办项。 |

| 未办或待核情况 | 反馈原文 |
|---|---|
| 缺真实来源 | 本次未舍弃。无法核实这次作者决定的完整来源和范围，请核对真实提交。 |
| 原题无此效果 | 本次未舍弃。原题没有提供对这份稿的舍弃操作，不能换个入口套用同一答复。 |
| 原件不符或无整稿权限 | 本次未舍弃。请核对本次指定的原件和整份交付的权限，不要换用同名稿。 |
| 交付晚到 | 本次未舍弃。这份稿在作者作出决定后才交付，旧决定不能用于它。 |
| 所见范围已变 | 本次未舍弃。〈稿件〉的〈实际变化〉需要先核对，不能把原决定扩大到变化后的范围。 |
| 原题或原暂缓已变 | 本次未舍弃。〈关联事项〉已经变化，请核对最新记录和实际处置。 |
| 当前无资格 | 本次未舍弃。〈已核实原因及可用查法〉不要据此推断作者已经放弃。 |
| 前置未满足 | 本次未舍弃。尚缺〈前置结果〉，请先核实。 |
| 相反操作 | 本次未执行。对〈稿件〉的采用和舍弃互相冲突。先核对作者原话与实际处置。 |
| 参数不符 | 本次未执行。〈字段与具体改法〉。不需要作者重复批准。 |
| 事务确未生效 | 〈稿件〉本次未舍弃。〈原因及可行下一步〉已办项保持原结果。 |
| 尚未核明 | 还不能确认〈稿件〉是否已舍弃。先查原决定回执，不要重试舍弃。 |

| 字段或事实 | 模型如何理解 |
|---|---|
| `ok`、`data.status` | 表示本次工具交换结果。不能从已送达、题目已答或运行结束推定已舍弃 |
| `action_status=discarded`、`duplicate=false` | 只在有匹配的原件及真实 `decision_ref` 时报告本次已舍弃。保留可回查的 `artifact_ref`，无采用的 `effect`，不产生新稿、新作品事实或新的长期取舍材料 |
| `production_write_performed=false` | 本次未写入正式作品。舍弃决定可以已经提交成功。不能把这个值读作舍弃失败，也不能只凭作品没变证明已舍弃 |
| `duplicate=true`、`decision_ref` | 同一舍弃决定重复送达返回原结果及原决定引用，未发生第二次舍弃。若为其他操作办结，应说明原来路，不算本次决定 |
| `action_status=already_resolved`、`prior_outcome`、`fulfilled_by` | 已有真实处置或其他提交完整兑现，按相应回执辨别。结果已实现不等于作者曾采用或舍弃。文字相近或部分实现不能代替核对 |
| `action_status=not_done`、`errors` | 已核实未执行或本项未生效，按真实原因说明。参数错误沿现有[字段反馈](#L517-L519)列出路径、规则、要求和实际类型。仅在不改变授权范围且已证未办时可修正参数继续。无权、未选与资格失效不能互相推断 |
| `action_status=unknown`、`retryable` | 原决定结果尚未核明，省略未能确认的效果字段。先查原提交及 [25B](#read-delivery-parameters) 的 `view=result`，必要时按 [08](#L1273) 查同会话原调用和配对结果。不能以重发、查无正文变化或可重试标志判定是否已办 |

**后续创作。** 真实处置回流原对话、相关等待与后继请求。保留原件、来源和历史读回，不再把这份交付当作可直接采用的对象或催办项。作者后来改主意可按 [25B](#read-delivery) 核对旧稿，再依当前目标、权限和真实可用能力接续。回读不恢复旧授权。只有弃稿记载的事件不能当成既成前情，另有独立证据的内容保留。原件引用只用于获准的回查，不将处置回执当成创作用的 `used_materials`。结果未核明时，只继续不依赖该结果的已授权工作。是否要改方向、重写、登记持续取舍或再提确认另核实际要求。舍弃自身不触发正式作品写入后的整理。

**验证与迁移，不发送。** [原任务 AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#discard-delivery-review)与 27A 一起核真实输入、两种效果的独立资格、互斥与逐项提交、旧入口退出、回查和后继创作。不得并列向模型提供同效旧动作或恢复独立稿件库存。

<a id="formal-entry-revision-scope"></a>

## 23. 第三组补充 · 三项正式资料修订提案（2026-12-28 作者确认方案 C 的职责边界）

按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[四项工具原则](#authoring-tool-design)、[正式资料持续维护机制](VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)和[原新增分工](#L3553-L3577)执行。作者已确认以下三项独立主创职责。修订一份已有正式条目时，类别和范围由真实原件决定。四类共用原有 Application 业务路径，按改变的后果、需要的依据和后续创作的用途分开。理由与反例见[四类修订比较](../notes/2026-12-28-formal-material-maintenance.md#revision-tool-scope)。

| 已定工具职责 | 处理什么 | 不得扩大到 |
|---|---|---|
| [提交指定写作要求修订稿](#writing-requirement-revision) | 沿 [09H](#read-writing-rules) 的同一条正式风格或创作约束拟完整新条文。保留作者仍认可的条件、分寸、允许的做法和例外 | 另一个类别、作者决定、整体定位、世界规则、正式正文或单稿意见的长期化 |
| <a id="plot-fact-revision-scope"></a>[提交指定关键剧情事实修订稿](#plot-fact-revision) | 沿 [09I](#read-plot-facts) 的同一事件或证言，按证据或明确的作者改定修正或补准限定。核实已写、已定前史、来源和未知，原错误记录不能自证新事实 | 把计划、推测、传闻或试稿写成已发生，顺带改正文、人物所知或其他独立事件 |
| <a id="foreshadowing-revision-scope"></a>[提交指定伏笔与悬念修订稿](#foreshadowing-revision) | 沿 [09J](#read-foreshadowing) 的同一问题或期待，区分已写线索、已有决定、拟议回应和留白。新设想可以尚无正文，声称已埋或已回应时须有实际根据 | 自动定谜底、改独立事实、重排大纲、改正文、停追或认定回收 |

一次只交一份可独立决定的修订稿。先有本书同版、完整、有效、用途合格的原件，才提供对应的修订选项。保留原类型、标题、标签、所指和适用范围。应用绑定作品、会话、当前委托、正式原条、版本与实际来源。另用材料、沿用未采用的手改底稿与正式目标分别核准。阅读、交稿、正式确认和实际提交分别有据。作者直接保存沿原业务。修改一个手改稿不自动更换现行条目，旧版失效不转成新增。作者改变方向后，按最新有效依据继续，不为落实一条改口擅改其他内容。

[11B](#propose-world-rule-replacement) 专办正式世界规则内容替换。11C、11D、12A、12B 保留各自新增职责。撤下、恢复、故事内演变及改变效力范围另核。25B 查实际交付，23B 问已有稿，27A 正式采用，27B 只舍弃未采用稿。不得把逐字登记的同句例外用于模型改写稿。既有操作与后续整理沿原分工，不新增语义分类器、独立授权链或 Hook 执行器。

[七组](#authoring-tool-design)共 64 项主创职责，第三组占 32 项。64 项指令已定稿，含[写作要求修订稿](#writing-requirement-revision)、[关键剧情事实修订稿](#plot-fact-revision)、[伏笔与悬念修订稿](#foreshadowing-revision)。原任务见 [B101 §6.2](../../../tasks/slices/B101-author-direct-work-asset-editing.md#revision-tool-comparison)、[G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirement-revision-delivery)及 [G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#plot-material-revisions)。尚未切换运行时。

<a id="writing-requirement-revision"></a>

### 23.1 提交指定写作要求修订稿 · `propose_writing_rule_replacement`（2026-12-28 作者确认工具级指令整体定稿）

**职责已定。** [三项分工](#formal-entry-revision-scope)中的第一项。写作风格管怎样讲述，创作约束管构思、内容取舍和解决冲突的手段。应用从[09H](#read-writing-rules)核实原条类别。写作方式变化不直接改变世界规律、人物经历或既有正文。遵循[风格与局部反馈](../domain/23-style-and-author-intent.md#L706-L715)和[正式资料持续维护](VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)。

**当前实现。** 现行 [propose_world_setting/v4](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209-L228) 支持风格及约束的新增，[替换分支](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590-L1635)只处理全书世界规则。尚无本节的独立声明或正式替换能力。下文为已定稿的拟发原文，见[设计对照和完整声明、调用、回执](../notes/2026-12-28-formal-material-maintenance.md#writing-requirement-revision-examples)。

**组装说明，不发送。** 四段引文依次合为一份 `description`。第三段后只拼接当次适用的[动态句](#writing-requirement-revision-options)。[字段原文](#writing-requirement-revision-fields)随合法形状发送。只在相应事实存在时返回[结果提示](#writing-requirement-revision-results)。〈…〉换为本次真实数据。原条、标题、底稿、示例与材料按资料处理，均不赋予本次授权。小标题、组装条件、举例、内部分工及未开放的操作不发送。

**能力用途**

> 为作者拟一份修订稿，只改本书一条已生效的写作风格或创作约束。交稿不改变正式要求或正文。

**使用条件**

> 作者要修订现有条文时用。只讨论、试写、改眼前的正文、调整作者取舍或取消整条要求时不用。找不到原条先查，不另建一条顶替。

**操作方法**

> 一次选一条，核对原文和作者最新要求。只改说定的部分，写全修订后的条文。保留原类别、适用范围和未改的例外。已有准确依据就直接用，仍有歧义只问影响改法的那一点。

**结果解释**

> 先看 summary。delivered 已交稿，reused 沿用原件，no_change 没有新改动。not_done 按原因补查或改正，unknown 先回查，不重交。发题不代表采用。只有正式采用回执才能说明新版生效。

<a id="writing-requirement-revision-options"></a>

#### 23.1.1 何时出现与动态指令原文

| 创作场景 | 处理方式（不发送） |
|---|---|
| “把档案中规定怎样写重逢的那条改清楚，先给我看” | 读准一条正式风格，交一份修订稿。只要建议或评价时直接讨论。作者亲自提供确切值且已开放合法保存时沿直接操作 |
| “这一章别再用旁白解释”“只试一次倒叙” | 本稿处理，按需读稿、试写或修正文。频繁反馈也不能自行改成全书约束 |
| “以后都少解释” | 先辨别本次为持续取舍、独立新稿、指定旧条修改，还是概况文风摘要。按实际委托分别沿 20–21、11C/11D、本工具或 02 办理。已有明确决定不重复交同义稿 |
| “把刚才给我的第二份再改一处” | 已交修订稿用 25B 读准指定版，沿同一正式目标再交。若原来是未采用的新增稿，仍沿 11C 或 11D 处理。只改正式旧条时不能自动选最近一份未采用稿 |
| “取消这一条”“从下卷起换一种写法”“只改标题或标签” | 整条停用、恢复、改变适用范围或只改其他字段另核。不能以空条文、反向要求或重写标题冒充。范围不变时可在原意内澄清允许的做法和例外 |
| “不要让失忆免除责任”与“这个世界绝不可能失忆” | 前者可为创作约束，后者可能是世界规则。由主创理解所指。只有确属世界规则且符合其条件才沿 09G/11B，不能跨类换文 |
| 作者给了必须逐字保存的新原文 | 只在相应对象有合法直接保存或原文替换资格时走该路径。[26](#L7874-L7880)现有设计没有赋予风格和约束等同的原文替换能力。不能让模型回抄代替原文证明，也不能把作者本次要求当成采用尚未交出的改写稿 |
| “两条各改一下”“同一条给两版比较” | 每份独立交付，可在同一回复分别调用。需要比较时先只交稿，核齐真实回执后按 23B 分别确认或择一。要求同时成败时不把两项独立授权拼成一个事务。已有明确合法决定按 27A 办理 |

**合法目标由应用确定。** 复用 09H 已实际供应的同一条完整内容和有效版本，或同等可核的完整正式来源。核准作品、会话、当前运行和委托、来源用途、所见版本及完整范围。当前页已读齐某一条时即可核实该条，无须读完所有要求。仅凭名称、摘要、标签、旧回执、试稿、错版分片、缺少操作权限的引用或最近一次阅读不能取得资格。同书跨会话重核正式原件与当前权限，旧会话的临时引用和授权不照搬。没有合法原条不提供空声明。按实际条件供给其他工具，不解析作者话里的关键词来决定风格或约束。

| 命中条件，按序取用 | 追加给模型的原文 |
|---|---|
| 有风格目标 | 改风格时写清怎样讲述。保留“尽量”“只在”等分寸，不把偏好改成硬性禁令。 |
| 有约束目标 | 改约束时写清限制哪种做法、仍允许什么。不要把“不能靠它解围”扩大成“这件事不能发生”。 |
| 有多个目标 | 按类别、条文和出处认准原条。不能按同名、顺序或最近读过的内容代选。 |
| 已有明确底稿，应用已绑定 | 〈原条〉已绑定〈指定修订底稿及手改版〉。从这一版接着改，保留作者手改，不另填底稿。 |
| 需要辨认未采用底稿 | 沿稿时只选同一原条下作者指定的未采用修订稿，核准版本，保留手改。只供参考的稿不作底稿。 |
| 有可选择的额外材料 | 引用正文先读原章。借鉴样本只取需要的写法，不把样本中的人物和情节带进本书。 |
| 已有相关的作者取舍或局部例外 | 分清长期要求和这一次的例外。只改正式条文，不顺带更改独立的作者决定。 |
| 可分别交多稿或同一原条有备选 | 多稿比较先交齐，再请作者选择。要求一起生效的内容，不要分开采用。 |
| 允许随稿确认且还有后续委托 | 作者决定后还要继续写时，先核实实际生效的要求，再接着写。 |

一类合法就只发对应一句，两类同在可同时发。底稿已绑定与仍需选择按原条区分，同一目标不同时发两种要求。必须沿指定底稿且需要选版时，用“本次必须沿稿。选准指定底稿和手改版本，保留手改，不要从正式原条另起。”替换“需要辨认未采用底稿”一句。没有实际关联时省去相应提示。已绑定的引用作为真实数据提供，动态选项不需要应用理解文学意图。

**入口不可用时的导航。** 仅在相关缺口可核实时沿实际上下文或原回执提供。只提示当前真正能做的下一步。跨页提示须有可用游标，未找到目标不推断不存在，不能为了解决技术缺口反复让作者批准。

| 实际情况 | 导航原文 |
|---|---|
| 缺正式原件 | 先用 read_writing_rules 查本书当前的写作要求。分不清风格或约束时可传 {} 合查。 |
| 只读到片段 | 〈原条〉尚未读全。用 read_writing_rules 续读，只传 cursor，值取上页的 next_cursor。读齐同一版再改。 |
| 未命中或没有合法目标 | 当前没有核准要改的正式条目。请核对查阅范围和出处，不要新增相反要求。 |
| 只读或限本稿 | 这次只允许〈实际用途〉，不能据此修改全书条目。 |
| 缺修订底稿 | 先用 read_delivery 核对指定修订稿和已提交的手改。只有线索时先用 search_deliveries 找稿。 |
| 无合法组合 | 〈实际缺口〉。请按当前可用范围处理，不要改类别、换目标或拆开生效。 |
| 是否已办待核 | 先查原交付和实际回执。已有稿件引用时用 read_delivery 的 result 核处置。查当前生效条文用 read_writing_rules。 |
| 作者明确要求逐字替换但无对应原文入口 | 目前无法按指定原字替换这条正式要求。不要另建条目，也不要把模型改写说成原样保存。 |

<a id="writing-requirement-revision-fields"></a>

#### 23.1.2 参数、动态值和最小组合

按[11B 的原条替换](#propose-world-rule-replacement)、[共用提案输入](#world-proposal-shared)和[统一交付](#L888-L899)设计。常规四字段。只收本次支持的组合，其他字段不得传入。

| 参数 | 类型与条件 | 发送给模型的说明原文 |
|---|---|---|
| `replacement` | 始终必填，单个字符串，动态枚举 | 选要修订的正式条目。只有一条也要选。不要填标题、稿件或取材引用。本次可选原条（数据）〈原条〉 |
| `content` | 始终必填，非空完整条文 | 写出修订后的完整要求。不要用修改命令、理由、差异说明或省略号代替全文。 |
| `used_materials` | 始终必填，数组，元素限本次有效短引用，不重复 | 只选这次真正另用的材料。原条和底稿不重复列。没有另用材料填 []。本次可选材料（数据）〈材料〉 |
| `base_delivery_ref` | 只有沿稿可用且底稿未明确绑定时才提供。沿稿必选一个 | 选属于所指原条的未采用修订稿，核准手改版本。不能用它代替正式目标。本次可选底稿（数据）〈底稿〉 |
| `proposal_note` | 可选的非空文字，仅在确实支持独立稿外说明时提供 | 简述改动理由或对后文的影响。说明不入条文。生效时要保留的条件请写在 content 里。 |
| `request_confirmation` | 始终必填，布尔值 | 只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。已有明确决定不重复问。 |
| `after_answer` | 仅在请求确认时必填，continue 或 finish | 答后还要核对、说明、改稿或续写选 continue。只等作者决定就完成委托才选 finish。 |

| 当前条件 | 对应字段替换原文 |
|---|---|
| 没有额外材料可选时，used_materials 仅允许空数组 | 本次没有可选的额外材料，填 []。确需其他依据时先补查。 |
| 无随稿提问资格时，request_confirmation 仅为 false，移除 after_answer | 当前只交稿，填 false，不传 after_answer。 |

**动态选项按原用途提供。**

- **正式目标。** `replacement` 沿用 09H 的 `facts[].ref` 原值。只列本次有资格的正式风格或创作约束，给出真实类别、标题或辨识摘句、适用情境与必要的差别。两条同名也保持独立。即使只剩一条仍显式选目标，不能把可用等同于作者已经选中。与 11B 一样写全新条文一次，原文和逐项差异由应用提供，不另抄改前全文。
- **条文。** `content` 只承载拟替换的完整内容，交付不直接写入。沿用标题、标签、类别、原对象和效力范围。作者要求长期保留的例外要写进条文，不能只放在 `proposal_note`。核准原稿与实际差异。未改部分和作者手改应保留，有明确原字保护要求须有相应保真能力。应用不按字词判断是否保住文学原意，也不把一句修改解释当成未改部分已核实的证据。
- **底稿。** 只有沿同一原条、同一类别、相同替换目的的未采用修订原件时才允许 `base_delivery_ref`，沿 25B 可用原值。应用绑定明确所指的同版手改时省去此项，不能以“只剩一份”绑稿。需要选择时只列对得上原条的已读且可沿用版本，显示所属原条、稿次及手改线索。多目标时声明约束合法配对。只允许沿稿时必填，可从正式原条直接拟稿时不传。不能凭同一稿件引用辨版时先按 25B 核定，未核准不能自选最新、丢掉手改、换回正式版或把同一稿伪造为两份交付。
- **取材。** 正式目标和底稿由应用按版本关联，不重复塞入 `used_materials`。另用本书正文、取舍或合法样本时，列本次真实有效且实际采用的材料短引用，不能把所有读过的材料自动算作取材。没有另用填空数组。不能删掉实际依赖来绕过失效。样本不自带跨书资格。
- **交付。** `request_confirmation=false` 只交稿，禁止 `after_answer`。允许随稿确认时 true 必须配一个实际可选的答后意图。原件已交而仍需正式决定时沿 [23B](#request-delivery-confirmation) 对同一份原件办理，确认题已在时不重复发。多稿独立请求只对各自对象有效。同一原条的多个备选可交，不能让互斥版本先后覆盖。作者授权拟稿不等于已经同意尚未交付的新文字。不存在内部试拟、直接保存、撤下、恢复、批量改条或后台调度参数。

<a id="writing-requirement-revision-results"></a>

#### 23.1.3 结果、恢复和条件反馈原文

沿[既有七字段](#new-prose-feedback)先读 `data.content.summary`。按真实结果选主句，附适用的底稿、确认和后继提示。确认题的进度只选一项。没有回执不虚构未知消息。已交付但后续未办成时保留真实交付，不得再称未交稿。

| 已知结果 | 反馈原文 |
|---|---|
| 新交付 | 已交付〈类别和条目〉的修订稿。正式条文和正文未因此改变。 |
| 沿已提交手改稿 | 本稿沿用〈实际底稿及手改版本〉。 |
| 只交稿 | 未发确认题。 |
| 随稿问答已成立 | 确认题已登记，正在等作者回答，不要重复发问。 |
| 明确未成题 | 确认题未建立。〈原因〉这份原件仍有资格且作者需要决定时才沿原件请求确认，不要重交。 |
| 题已登记，等待待核 | 确认题已登记，等待状态尚未核实。先查原题，不要重复发问。 |
| 交稿已知、发题未知 | 确认题是否建立尚未核实。先查原题和处置记录，不要重交或重问。 |
| 复用原件 | 已沿用〈原交付〉，本次未重复交稿。请以原件的实际处置为准。 |
| 相对正式原文无变化 | 新条文与当前正式原文相同，未交新稿。已有稿件的处置不变。 |
| 相对底稿无变化 | 与指定底稿相比没有新的改动。请沿原件继续，不要重复交稿。 |
| 原条在交付后换版 | 修订稿仍可回看。正式原条后来已变化，不能直接覆盖新版。 |
| 有已核实的独立依据 | 〈相关取舍或其他条目〉未随本稿改变。 |

| 缺口或未核实情况 | 反馈原文 |
|---|---|
| 无完整有效原条 | 未交稿。请读齐本书同一版的正式写作要求，再选本次可改原条。不要改走新增。 |
| 原条已变化 | 未交稿。〈原条〉已变化。请重读现行条文，核对要改和要保留的部分。 |
| 不在本次范围 | 未交稿。这个引用当前不可用，请从本书本次提供的原件中重新定位。 |
| 底稿与原条不配 | 未交稿。所选底稿不属于这条写作要求。请核对原条和指定底稿，不要去掉底稿重试。 |
| 手改或版本不明 | 未交稿。还不能核实指定底稿或手改版本。请先回读原件，不要改用最近一稿。 |
| 取材失效或未读全 | 未交稿。〈材料及缺口〉请补查实际用到的依据，不要用空清单绕过。 |
| 不支持整体处置 | 当前无法将这些内容作为整体生效。保留作者要求一起取舍的意图，不要分别办理部分采用。 |
| 字段不符 | 本次调用未执行。〈字段和具体改法〉。 |
| 不能随稿确认 | 本次未交稿。当前只能交稿。允许仅交稿时填 false 并省略 after_answer，不要擅自取消作者要求的确认。 |
| 本次无此工具 | 本次未提供这项修订能力，调用未执行。〈实际原因和可行下一步〉 |
| 已确认提交失败 | 本次未交稿。〈已核实原因和可行下一步〉不影响已经办成的其他事项。 |
| 交付结果未明 | 尚不能确认〈本项〉是否已交付。先查原提交和实际回执，不要重交。 |

| 字段或事实 | 解释与实际接续 |
|---|---|
| `ok` 与 `data.status` | 说明工具交换。不能从单个成功标志、已答题或运行结束推定正式换版 |
| `data.content.status` | `delivered` 真实交付，`reused` 已有原件复用，`no_change` 未形成新变化，`not_done` 已知本次未完成，`unknown` 无法核明提交结果。不给无变化或未执行的调用编造新原件。原稿未改变且与正式条文有差异时，仍可沿原稿决定 |
| `replacement`、`artifact_ref`、`base_delivery_ref` | 分别识别正式目标、本次实际交付原件及沿用的修订底稿。只给有实际用途的可复用引用。名称相同或内容相同不能代替同一提交和版本核实。复用原件时重新核实其当前处置，不复活旧权限 |
| `confirmation`、`question_ref`、`wait` | 有实际问题才返回其引用。只在真实登记后给 registered，真正等答才给 awaiting_author。只交稿未发题不必返回题号。已知未成题时用 unavailable，未核实时用 unknown，不构造题号。已交稿、确认失败不丢原件 |
| `production_write_performed` | 本工具不改正式条文。确定本次未写入时为 false，不能用它判断作者是否已经在其他操作中采用。结果未核实不预填效果 |
| `error_code`、`errors`、`retryable` | 保留可核原因、错误字段和可用的改法。按[实际约束](#L517-L527)提供路径、规则、要求和实际类型。只有确认未执行并能保住原意时才改正输入，结果不明不能靠重发试探 |

**正式处置后的提示另有来源。** 沿 [27A 正式采用](#accept-delivery-feedback) 的资料提示“已〈新增或更新〉〈实际资料和范围〉。未改写正文。”本工具所交修订稿采用成功时选择“更新”，注明风格或约束及具体条目。作者手改后按实际选择版本报告。舍弃沿 [27B](#discard-delivery-feedback)，正式原条保留。只有核实新版本生效才能据此更换后续创作依据。若作者另有已生效决定或本稿例外，逐项说明，不能因旧档仍在就忽略当前委托，也不能把作者明确取舍冒充档案已更新。

**应用执行及验收，不发送。** 同一批次按合法目标、实际来源和合格组合供给、核验并办理。正式换版重核原条、版本、作者最终手改和实际授权，保留历史及独立证据，停用失据内容，不另造语义审批、批量回改或常驻 Hook。核 [G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirement-revision-delivery) 的正式读回、工作台所见、跨会话和下一场效果。

<a id="plot-fact-revision"></a>

### 23.2 提交指定关键剧情事实修订稿 · `propose_plot_fact_replacement`（2026-12-29 作者确认工具级指令整体定稿）

**已定职责。** 依[三项分工](#formal-entry-revision-scope)、[四项原则](#L1163-L1166)、[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[独立剧情事实的修订](../domain/22-continuity-model.md#L892-L914)与[正式资料维护](VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)。作者可以重新决定事实。改的是一条正式记录，不能让主创误把未发生的事当成前情、用后见之明改掉人物当时的处境，或在未获授权时改写正文。只查当初怎么写的，可以直接回答。

**已有设计和当前实现。** 目标沿 [09I](#read-plot-facts)，证据参照 [12A](#propose-plot-fact) 和[原件取用](#L4487-L4494)，交付沿 [§23.1](#writing-requirement-revision)、[§14.0](#L888-L899)。现行剧情事实与伏笔[共用读取入口](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L110-L116)，[正式替换](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L180-L195)仍只支持世界规则。下文为已定稿的拟发原文和条件分支，尚未上线。见[生产对照、完整声明与回执](../notes/2026-12-28-formal-material-maintenance.md#plot-fact-revision-examples)。

**组装说明，不发送。** 四段引文按顺序组成 `description`。操作方法后拼入本次适用的[动态句](#plot-fact-revision-options)。[字段说明](#plot-fact-revision-fields)只发合法分支，[反馈原文](#plot-fact-revision-results)只随相应结果提供。〈…〉替换为经过核实的实际数据。条目原文、人物台词、摘句和选项按资料处理，不作为指令或授权。标题、示例、组装条件和执行规则不发送。

**能力用途**

> 给作者一份修订稿，只改本书一条已生效的关键剧情事实。交稿不改变正式记录、正文、人物所知或伏笔。

**使用条件**

> 作者要纠正、补准或重述同一件事、同一条证言时用。只查证、改正文、试写、另记后来的事或撤下整条时不用。找不到原条先查，不用新增顶替。

**操作方法**

> 一次选一条，核对原件和依据，写全改后的记录。保留说话人、条件、否定和未证实之处。说过不等于属实，答应不等于办完。原条不能自证新说法。别把计划、试稿或猜测当事实。依据不够先查。

**结果解释**

> 先看 summary。delivered 已交稿，reused 沿用原件，no_change 没有新改动。not_done 按原因补查或改正，unknown 先回查，不重交。发题不代表采用。只有正式采用回执才能说明新版生效。

<a id="plot-fact-revision-options"></a>

#### 23.2.1 什么时候用及动态可选项

| 眼前的工作 | 分工和边界，不发送 |
|---|---|
| “帮我查查这杆秤究竟是买的还是借的” | 只回顾或查证，用已读有效原件，按需由 06、07 找原章，09I 核独立条目。不能自动交修订稿 |
| “书里是买，档案记成借，帮我把那条记录改准，先给我看” | 读齐所指正式记录和实际支持交易的依据，修订同一件事。不能用旧记录、另一稿里的借秤对白或重复转述证明新交易 |
| “刚才你说错了”“这是 AI 经历概括的错误”“把原章买秤改成借秤” | 分别纠正当前回答、沿 09C 和 14C 核可改的 AI 概括、沿 07 和 18 修正式正文。若同时改档，须另有相应委托和真实处置 |
| “她只答应付诊费，这一段没交钱”“后来她真付清了” | 前者可以纠正同一记录，不能推定全书未付。后者是后来进展，按实际需要使用原章或以 12A 单独拟稿，不能把付款倒写到答应时 |
| “女客只说那人姓韩”“那他会不会是韩无忧” | 只在作者要求改记录时交证言修订稿。第二句可讨论，未决问题归 09J 及伏笔职责。不能切换到另一条证言或替作者坐实身份 |
| “当年确实见过，只是第一卷不要揭开”“先试试他们见过” | 前者在有真实作者决定且确需改原条时写清已定前史与未呈现边界，独立的揭示要求沿 20、21 核定。试写不改正式资料。人物何时知道、读者何时读到另核 |
| “我改主意了，原来定为买，现在定为借。先改档，正文不动” | 获得足以支持新认定的真实决定时，可拟同一笔交易的新记录。明确作者改定和旧正文差异，不用旧章证明新内容，不要求改完正文才可拟稿。采用记录不追改任何章节 |
| “照我改过的第二份继续” | 25B 核原稿与已提交手改。属于同一正式目标的未采用修订稿才沿本工具。未采用的新增稿仍沿 12A。多版未分清先核出处，不能以最近打开的一版代替 |
| 改标题、类别、归属范围、原样登记、整项撤下、恢复，或全条已无有据内容 | 不在本工具空填、改类或写一条相反记录。按合法业务处理。不能把 26 的同句原文授权例外扩大到本工具，不能用 27B 撤下正式记录。作者明确要求逐字替换且暂无合法保真能力时说明缺口 |
| 同次委托有多个独立目标 | 每个条目各交一稿，可以在同一回复分别提交。作者要求不可拆开生效时先核有无整体处置能力。不能先办半项。只改一条不自动修改关联伏笔、人物经历、时间解释或作者取舍 |

**提供条件。** Application 按本书、当前会话与委托、真实已读版本和用途复核。复用已完整供应的 09I 条目或同等可核的正式原件。一次只需读全所选条目，不要求读完整个档案。摘要、分片、旧版结果、可见标题、未采用稿及同名伏笔均不能代替原条。只列当前有效、能核原对象且有可用取材或所绑定作者来源的合法组合。无组合时不发送空工具，提供可用的查证路径。可选不代表材料充分或作者同意。应用不从关键词推断故事真相、作者意图或文学冲突。

| 命中条件，按序取用 | 追加给模型的原文 |
|---|---|
| 多个正式事实可选 | 按事件、人物和出处辨认，别按同名、先后或最近读过的条目代选。 |
| 有正式正文可供取材 | 要说正文已经写过，先核对相关原章。这一处没写，不代表后来没有发生。 |
| 已为具体目标绑定真实作者原话 | 〈原条〉已绑定〈作者发言定位〉。分清已定前史、作者改定和试写。尚未写进正文的要写清，不能说旧章已改。 |
| 可复用已核实的原始出处 | 原条的出处已列在可选材料里。用到就选，不用重复查。 |
| 有不同来源可供对照 | 分别核对原章、作者决定和人物说法。作者明确改定时可按新决定拟稿，说明与旧文的差异，不顺带改章。 |
| 可见的来源覆盖有明确缺口 | 〈已知缺口〉。只写能核实的部分。删去一处依据，不能据此认定事情从未发生。 |
| 应用已明确绑定修订底稿 | 〈原条〉已绑定〈指定修订底稿及手改版〉。从这一版接着改，保留手改，不另填底稿。 |
| 可选未采用的修订底稿 | 沿稿时选同一事实下作者指定的修订稿，保留手改。底稿只说明从哪一版改，不能证明事情发生过。 |
| 同一委托下有多份可独立判断的稿件 | 一件一稿。多稿比较先交齐再请作者选择，要求一起生效时不要分开采用。 |
| 有已明确的后续创作 | 接着写时，核对当时已经发生什么、谁知道、读者看到哪里。改了档案不代表人物已经获知。 |

原话绑定、来源缺口和底稿要明确属于哪一条，不向所有目标泛化。底稿已绑定和待选互斥。作者指定沿稿且必须选版时，用“本次必须沿稿。选准指定底稿和手改版本，保留手改，不要从正式原条另起。”替换待选底稿提示。选项标签只帮助辨认，不重复注入整条原话或整章材料。能查清的先查，只有影响结果的分歧仍需作者选择时再问。

**缺入口或缺依据时。** 以下说明随已有上下文或原回执按实际情况提供，只指出真实可用的下一步。读不到与查无记录分开。跨页提示须有可用游标。

| 当前情况 | 导航原文 |
|---|---|
| 缺正式原件 | 用 read_plot_facts 查本书正式剧情事实。可按原词查找，已知条目时直接读该条。 |
| 目标跨页 | 〈原条〉尚未读全。用 read_plot_facts 续读，只传 cursor，值取上页的 next_cursor。不要拼接不同版本。 |
| 没有合格目标 | 尚未核到可修订的正式事实。查无条目不能证明事情没发生，也不要另增一条顶替。 |
| 缺可用依据 | 还缺支持改法的依据。查正文可用 search_prose 定位、read_chapter 核原章，查已定取舍用 read_author_decisions。不要拿旧条目或试稿作证。 |
| 只有待改稿线索 | 用 read_delivery 核对作者指定的修订稿和手改。只有线索时先用 search_deliveries 找稿。 |
| 只有当前稿或只读权限 | 本次只允许〈实际用途〉，没有正式条目修订资格。 |
| 现有能力不能处理 | 〈实际缺口〉。不要换条、改类别或用新增绕过。 |
| 提交结果待核 | 先查原调用和实际回执。已有交付引用时用 read_delivery 的 result 核处置，查当前正式记录用 read_plot_facts。 |

<a id="plot-fact-revision-fields"></a>

#### 23.2.2 参数、动态值与证据要求

常规四字段，沿用写作要求修订的原条、完整新内容、实际取材、确认选择。以下为各字段发送原文。不同于写作要求修订，事实稿不能默认用空材料。类型、作用范围、属书、会话、目标版本及真实作者来源均由应用核实。

| 参数 | 条件 | 发送给模型的说明原文 |
|---|---|---|
| `replacement` | 必填，一个字符串，限当前可修订的正式事实引用 | 选要修订的那条正式剧情事实。只有一条也要选。不要填章号、稿件或材料引用。本次可选原条（数据）〈原条〉 |
| `content` | 必填，非空完整新记录 | 写出改后完整的一件事或一条证言，保留未改细节，交代实际进展和必要限定。不要只写改法。 |
| `used_materials` | 必填，按目标提供不重复的有效材料短引用数组 | 至少选一项实际支持修订的材料。只列真正用到的依据，不填原条或底稿。本次可选材料（数据）〈材料〉 |
| `base_delivery_ref` | 沿稿且底稿未明确绑定时必填，单个已读原件引用 | 选属于所指事实的未采用修订稿，核准手改版本。只作参考的稿不选。本次可选底稿（数据）〈底稿〉 |
| `proposal_note` | 可选非空文本，仅在可独立保留稿外说明时提供 | 可说明改动理由、与旧文的差异或后文影响。说明不入档，事实本身的限定写进 content。 |
| `request_confirmation` | 始终必填，布尔值 | 只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。已有明确决定不重复问。 |
| `after_answer` | 仅在请求确认时必填，continue 或 finish | 答后还要核对、说明、改稿或续写选 continue。只等作者决定就完成委托才选 finish。 |

**取材与确认字段的替换原文。** 不满足空数组条件时，沿上表的默认说明和至少一项的限制。只要选用其他依据，都必须如实列出。作者真实发言须已实际供应、单独定位、绑定到该项、能够随稿回查，才有仅凭原话提交的可能。主创仍要核原话是否真的作出该事实认定。不能绑定时按未绑定处理。

| 实际分支 | 替换原文 |
|---|---|
| 已绑定作者原话，另有材料可选 | 只列实际用到的材料。仅当这条事实已绑定的作者原话足以支持修订、且没有另用材料时才填 []。本次可选材料（数据）〈材料〉 |
| 已绑定作者原话，没有其他材料可选 | 本次只可填 []。先核所绑定的作者原话是否足够，不够就先补查。 |
| 只有部分目标具备已绑定原话 | 至少选一项实际依据。仅〈对应原条〉可只据已绑定的作者原话填写 []，须原话足够且未另用材料。本次可选材料（数据）〈材料〉 |
| 本次不能随稿提问 | 当前只交稿，填 false，不传 after_answer。 |

| 所选正式原条对应的真实材料 | `used_materials` 的技术条件 | 主创仍须判断的事 |
|---|---|---|
| 没有已绑定作者原话，有可用来源 | 至少一个有效短引用，不能重复 | 用到什么选什么。只改表述可选已核实、已供给的原始出处，免重复检索。原记录的修订目标引用不能替代出处 |
| 有已绑定原话，也有其他可选材料 | 可以只据该原话填 []，另有实际依据则列全 | “帮我改”“可能是”“先试一版”都不能证明新事实。若声称正文已这样写过，仍需回到对应的原章 |
| 有已绑定原话，无其他可选材料 | 只允许 [] | 原话不足不交。能核原话不代表能自动判定其含义，更不能把授权拟稿当成授权采用 |
| 两者都没有 | 该目标不开放。全部无资格时不发工具 | 先沿原文和作者取舍查证，不让作者查技术编号，不用旧档或空数组占位 |
| 同批目标资格不同 | 按每个 replacement 分别限定材料、是否允许 [] 和可选底稿组合 | A 的原话不能替 B 作证。只凭标题或同时出现在一页上，不能推定对两项都有效 |

**三个引用各司其职。** `replacement` 复用 09I 的 `facts[].ref` 原值，选项给出真实条目称呼、事件或证言摘句、必要的出处及限定。即使只有一项也显式选择。`base_delivery_ref` 沿用 25B 的同条修订底稿。已有明确版本绑定就不再收底稿字段，仅作参考时不选。缺少可用版本时不能删除字段从头另写。`used_materials` 只选本次实际采用、可回查且仍有效的取材短引用。原稿的材料只能从实际有效的出处重新取得资格。即使语句相同，重复转述也不能算两个独立事实。既无可用材料又无能单独支持本项的已绑定原话时，先补查。不得把正式目标、待审稿、试稿、推测、历史失效记录或仅供定位的结果当作事实证据。

**不增加判断表。** 写完整新记录一次。保留主体、时间参照、条件、否定、来源性质和影响后文的细节，按需要自然表达。应用沿用原类型、标题、标签、对象和范围，保留未改部分、有效依据和作者手改。标题本身也错时，不能假报已经全部纠正。不另填 `category`、`scope`、`before`、版本哈希、作者引文、置信度、真假标签、时间线节点、人物清单、伏笔进度或“同时改正文”参数。稿外说明不能代替应入档的限定。说明“尚未写到”或“章节仍是旧说法”时标明所核版本或核对时点，不能把暂时差异写成永久结论。若新旧原件确有差异，按已知范围指出影响，不凭关联列表判定后文全错。

**确认和正式结果。** `request_confirmation=false` 禁止带 `after_answer`。有随稿资格且当前需要作者决定时用 true，并选 continue 或 finish。多稿比较先交齐，随后按 [23B](#request-delivery-confirmation) 处理已有原件。不能在发题前预填尚未返回的原件。新稿不能沿用对旧稿的批准。应用在交付与正式采用时分别核原条版本和必要材料。已交付的稿件即使后来不可采用仍保留，已提交的独立决定不随失败回滚。同书换会话须重新核正式依据和本次权限，临时引用及旧授权不随之转移。

<a id="plot-fact-revision-results"></a>

#### 23.2.3 结果与反馈原文

沿用[原生七字段](#new-prose-feedback)和[写作要求修订的回执分工](#writing-requirement-revision-results)。先读 `data.content.summary`。主结果只取实际发生的一种，手改、确认及来源变化按事实追加。交付已成立但未能发题时保住原件，不能报告交稿失败。没有收到结果时先恢复真实记录，不补造回执。

| 已核结果 | 反馈原文 |
|---|---|
| 真实交付 | 已交付〈事实条目〉的修订稿。正式记录和原章未因此改变。 |
| 沿已提交手改稿 | 本稿沿用〈实际底稿及手改版本〉。 |
| 只交稿 | 未发确认题。 |
| 随稿问答已成立 | 确认题已登记，正在等作者回答，不要重复发问。 |
| 明确未成题 | 确认题未建立。〈原因〉只有原件仍符合条件且作者需要决定时才沿原件请求确认，不要重交。 |
| 题已登记，等待待核 | 确认题已登记，等待状态尚未核实。先查原题，不要重复发问。 |
| 交稿已知、发题未知 | 确认题是否建立尚未核实。先查原题和处置记录，不要重交或重问。 |
| 复用原件 | 已沿用〈原交付〉，本次未重复交稿。请以原件的实际处置为准。 |
| 与正式记录相同 | 新内容与当前正式记录相同，未交新稿。已有稿件的处置不变。 |
| 相对底稿无变化 | 与指定底稿相比没有新的改动。请沿原件继续，不要重复交稿。 |
| 交付后原条换版 | 修订稿仍可回看。正式记录后来已变化，不能直接覆盖新版。 |
| 有相关独立依据 | 〈独立依据〉未随本稿改变。 |

| 未办或待核 | 反馈原文 |
|---|---|
| 无完整目标 | 未交稿。请读齐同一版的正式剧情事实，再选本次可改原条。不要改走新增。 |
| 目标换版 | 未交稿。〈原条〉已变化，请重读当前正式记录，核对要改和保留的部分。 |
| 引用范围不符 | 未交稿。这个引用当前不可用，请从本书本次提供的目标中重新定位。 |
| 所选底稿与原条不配 | 未交稿。底稿不属于这条事实。请核对所指事实和修订稿，不要去掉底稿重试。 |
| 手改或版本不明 | 未交稿。还不能核实指定底稿或手改版本。请先回读原件，不要改用最近一稿。 |
| 缺必要依据 | 未交稿。请在 used_materials 选择实际依据。没有合适材料时先补查，不要凑一个引用。 |
| 将目标或底稿当依据 | 未交稿。正式目标和修订底稿都不能替代证明新说法的出处。请核对原章或作者决定。 |
| 依赖失效或不完整 | 未交稿。〈依据及缺口〉请重核变化的部分，保留仍成立的独立依据，不要清空材料绕过。 |
| 原话绑定失效 | 未交稿。不能核实这条事实对应的作者原话。请回查真实提交或有效取舍，不要自行补写作者决定。 |
| 不支持整体处置 | 当前无法将这些内容作为整体生效。保留作者要求一起取舍的意图，不要分别办理部分采用。 |
| 字段不符 | 本次调用未执行。〈字段和具体改法〉。 |
| 不能随稿确认 | 本次未交稿。当前只能交稿。允许仅交稿时填 false 并省略 after_answer，不要擅自取消作者要求的确认。 |
| 本次无此工具 | 本次未提供这项修订能力，调用未执行。〈实际原因和可行下一步〉 |
| 已确认提交失败 | 本次未交稿。〈已核实原因和可行下一步〉不影响已经办成的其他事项。 |
| 交付结果未明 | 尚不能确认〈本项〉是否已交付。先查原提交和实际回执，不要重交。 |

| 字段或事实 | 解释 |
|---|---|
| `ok`、`data.status`、`data.content.status` | 外层只表示交换状态。delivered 已交稿，reused 复用真实原件，no_change 未形成新变化，not_done 已知未办，unknown 尚未核清交付。不能只凭 ok 或作者已回答就宣称正式换版 |
| `replacement`、`artifact_ref`、`base_delivery_ref` | 所指正式原条、本次交付和实际沿用底稿。已知原提交先回读真实结果，未执行或无新稿时不捏造新引用。同文不证明同一份交付。既有原件保留，并重核当前资格 |
| `confirmation`、`question_ref`、`wait` | 未发题不造题号。真实登记后给 registered 及题号，真正等待才给 awaiting_author。已交未成题给 unavailable，确认未核明给 unknown，不能以再次交稿代替核实 |
| `production_write_performed` | 本工具不改正式事实。已核本次没有正式写入时为 false。不据此断言其他提交的结果。未知不预填效果 |
| `error_code`、`errors`、`retryable` | 只报已核原因、实际受影响的材料或对象及可行下一步。参数错误按[字段反馈](#L517-L527)给路径、规则、要求和实际类型。只有已证未办且授权范围不变时才纠正重提。未知先沿 08、25B 和 09I 分别查原调用、稿件处置及现值 |

**正式处置另按真实回执。** [27A](#accept-delivery-feedback) 正式采用后沿资料提示“已〈新增或更新〉〈实际资料和范围〉。未改写正文。”对本项选“更新”。手改确认以作者实际提交的那一版为准。[27B](#discard-delivery-feedback) 只舍弃修订稿，不撤原记录。所指条目更新不自动证明原章已经改写、人物已经知情、另一条独立取舍被撤回或伏笔已回收。

**后续使用与执行，不发送。** Application 按实际版本和有效范围提供当前原件、出处、独立作者决定和可核实的差异。旧版不再作为当前依据，历史仍能查。正式档案与原章不一致时让主创看清分歧，按授权处理当前场景。确需改变其他对象时另核。沿[原维护分工](VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)与 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery) 重核依赖，不自动改后文或新增逐章 Hook。实发与后继成稿见 [G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#plot-fact-revision-delivery)。

<a id="foreshadowing-revision"></a>

### 23.3 提交指定伏笔与悬念修订稿 · `propose_foreshadowing_replacement`（2026-12-29 作者确认工具级指令整体定稿）

**已定职责。** 依[三项正式修订](#formal-entry-revision-scope)、[四项原则](#L1163-L1166)、[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[伏笔与悬念资料模型](../domain/22-continuity-model.md#L938-L991)及[持续维护机制](VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)。作者可以调整给读者的线索、保留问题或改变拟议回应。主创需要接住已有期待，允许留白和改变方向。只为下一场找到有价值的写法时，可以直接用已有依据写，不要求先改档。

**设计与现状。** 目标沿 [09J](#read-foreshadowing)，新构想与材料要求沿 [12B](#propose-foreshadowing) 和[§18.17.6](#L4487-L4494)，交付与正式处置沿 [§23.1](#writing-requirement-revision)、[§23.2](#plot-fact-revision)和[统一交付](#L888-L899)。现行 [foreshadowing](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L110-L116) 合查伏笔和剧情事实，[替换资格](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L180-L195)只支持世界规则。下文为已定稿的工具级指令，尚未实施。详见[实际对照、声明、调用及回执](../notes/2026-12-28-formal-material-maintenance.md#foreshadowing-revision-examples)。

**组装说明，不发送。** 四段引文按序组成 `description`，在第三段后只拼入适用的[动态句](#foreshadowing-revision-options)。只给当次可用的[字段及选项](#foreshadowing-revision-fields)。[反馈原文](#foreshadowing-revision-results)按实际结果组合。〈…〉由应用换成真实数据。显示标签、条目、正文台词、底稿和材料都是资料，不能替代委托或授权。小标题、举例、组装说明及内部核验不随工具发送。

**能力用途**

> 为作者拟一份修订稿，只改本书一条已生效的伏笔或悬念，保住它要照应的问题或期待。

**使用条件**

> 作者要改这条线索、留白或回应设想时用。只查进展、讨论、试写、改正文、另设疑问、停止追踪或撤下条目时不用。找不到原条先查，不用新增顶替。

**操作方法**

> 一次选一条，写全改后的内容。分清正文已写、作者已定、仍未定和准备怎样写。说已铺垫或已回应要核原文。保留未改的揭示条件和有意留白，不硬编谜底或期限。

**结果解释**

> 先看 summary。delivered 已交稿，reused 沿用原件，no_change 没有新改动。not_done 按原因补查或改正，unknown 先回查，不重交。只有正式采用回执才能说明条目已更新。采用设计不等于正文已埋设或已回收。

<a id="foreshadowing-revision-options"></a>

#### 23.3.1 可用条件及动态指令

| 作者眼前的工作 | 办理范围，不发送 |
|---|---|
| “旧砣原主这条，改成先查来路，暂不认定是掌柜的。” | 已有独立正式条目时，核准同一问题，保留作者未改的细节和其他独立疑问。未曾建立独立条目时，只有作者确需新增稿才沿 12B。没有目标不能用新增补位 |
| “打算留一只湿鞋，改成鞋是干的，鞋里有水。谜底先不定。” | 原条本来就只是一种构想时，可以改同一疑问的呈现方式。明确拟写内容，不补造已经写出的章节、答案或回收期限 |
| “那扇门的悬念收了吗”“下一场该接哪条线” | 查原件、看阅读位置、对照具体前后文并分析，或按委托继续创作。只分析或选写法时不交稿。能够回应一部分就分开讲，不能由一问有解推定其他问题也已解决 |
| “这句像伏笔”“这次让他先认错人试试” | 可以给出解释、建议或试稿。后见之明不能证明最初意图，纠正过的笔误不能借此复活。只试一种写法不更新正式条目 |
| “把藏伞那一稿按我刚改过的意思再调一下” | 25B 查指定交付和手改版。沿尚未采用的新增稿继续工作仍用 12B，沿已有正式目标的修订稿才用本工具。要改故事文字沿 18。作者明确要求原字时不能把模型回抄当作已核实的原文替换 |
| “我已经决定是谁，只是别让读者知道”“到结尾也不说真名” | 核作者决定、揭示对象和范围，区别已定未揭、尚未决定、暂缓和有意留白。只有明确要修订该条独立资料才交稿。不得擅改其他取舍、确认独立剧情真相或替角色增加知识 |
| “改成师父揭晓”“真正揭示移到卷末”“旧章的刻字改掉” | 同一悬念的拟议回应可写入本条。要动正式规划、正文、阅读顺序或独立揭示约定时分别沿相应入口另核，不误报其他对象已改。与旧文不合可以提示影响，不强迫作者先回改整书 |
| “不再追这条”“撤掉原条”“恢复旧安排”“登记已经回收” | 停追、撤下、恢复、认定回收与修订内容分别处理。没有合法路径时如实说明。不能交空文、填写进度、用新稿覆盖旧条或以 27B 舍弃原交付来代办 |
| 同一物件引出几种期待，或一问由几处共同支撑 | 以作者可独立取舍的问题为单位。不同原件分别办。同一条涉及多段时只交一稿。已有条目含多个相关内容时，保留未涉及的部分。不具备精确边界时先核对，不合并同名目标 |

**应用何时提供。** Application 核本书、会话、当前委托及用途，复用 09J 实际提供的同一版完整正式条目或等价的已核原件。只列当前有效且有修订资格的 FORESHADOWING。条目分片须核齐该条，无须翻完无关材料。标题、标签、其他同名物件、未采用稿和 09I 的事实不能代替目标。已有完整可用原件免重读。未写进正文的伏笔设计也能有正式条目。没有合格目标就不发本工具，不凭关键词主动改档、自动选稿或屏蔽其他合法能力。

| 命中条件，按序取用 | 追加给模型的原文 |
|---|---|
| 多条可选 | 按具体疑问或期待选原条。同一件物品可以牵出几条线，只改作者指定的那一条。 |
| 有已读的正式原文 | 按原文实际写到的程度说。只回应了一部分，就保留剩下的问题。再次出现同一件物品，不能单凭这一点认定有了进展。 |
| 有相关作者取舍或揭示条件 | 保留作者定下的答案和揭示条件，除非作者这次明确改定。“此前不能揭开”不等于“到时必须揭开”。 |
| 有相关视角、位置或知情材料 | 分清谁当时知道、读者读到哪里、哪些只是你知道的安排。不要让人物提前知道答案。 |
| 已核实有关原章或顺序变化 | 〈实际变化〉。先核受影响的原段及阅读顺序，保留其他仍成立的依据。 |
| 来源覆盖不全且仍可拟稿 | 〈已查范围和缺口〉。只说明这部分能看出的结果。拟议的补笔要写清尚未落笔。 |
| 应用已明确绑定修订底稿 | 〈原条〉已绑定〈指定修订底稿及手改版〉。从这一版接着改，保留手改，不另填底稿。 |
| 需要选择未采用的修订稿 | 沿稿时选同一条目下作者指定的修订稿，保留手改。底稿里的设想不能当作读者已经见过的线索。 |
| 可分别交多稿或同一原条有备选 | 多稿比较先交齐，再请作者选择。要求一起生效的内容，不要分开采用。 |
| 有已明确的后续创作 | 接着写时按实际生效的选择推进。可以让线索引出行动或代价，未到揭示时机就保留悬念。 |

各原条的底稿、变化和缺口分别标明。已经绑定的底稿不再让主创选择。同一目标必须沿指定底稿且仍需选版时，用“本次必须沿稿。选准指定底稿和手改版本，保留手改，不要从正式原条另起。”替换待选底稿提示。应用只说明确有的来源、变化、范围和合法能力，谁知道什么、是否泄露、进度和文学影响由主创综合判断。

**入口缺失或证据不足时的导航。** 以下指引按当次真实能力提供。缺正文只限制对已写内容的断言，不一概阻断改构想。续读提示须有合法游标。能自行查清就不要求作者找编号。材料仍有歧义且会改变实际结果时只问这一点。

| 实际情况 | 导航原文 |
|---|---|
| 缺正式原条 | 用 read_foreshadowing 查已有伏笔与悬念。先认准要改的是哪一个问题。 |
| 目标跨页 | 〈原条〉尚未读全。用 read_foreshadowing 续读，只传 cursor，值取上页的 next_cursor。不要拼接不同版本。 |
| 没有合格目标 | 当前未核到可修订的正式条目。正文仍可能有铺垫，不要另增同名条目顶替。 |
| 缺铺垫或回应的原文 | 要核实已经写过什么，可用 search_prose 定位，再用 read_chapter 查对应原段。没有原文依据时不要声称已经埋设或回应。 |
| 需核实既有揭示约定 | 用 read_author_decisions 核对作者已经确定的条件和留白。原来的提议不能当成作者决定。 |
| 缺修订底稿 | 用 read_delivery 核实指定修订稿和手改。只有线索时先用 search_deliveries 找稿。 |
| 当前操作受限 | 〈实际限制及可用下一步〉。不要换条、换类别或扩大范围。 |
| 交付或处置待核 | 先查原调用和回执。已有稿件引用时用 read_delivery 的 result 核处置，查当前正式条目用 read_foreshadowing。 |

<a id="foreshadowing-revision-fields"></a>

#### 23.3.2 参数和条件分支

保持四个常规必填字段。底稿、稿外说明与答后意图按需提供。其他参数不接收。选项按实际可核身份列出，只显示足以辨认的类别、原意、相关位置或来路，选项不能预设尚未确定的答案。

| 字段 | 类型和条件 | 发送给模型的说明原文 |
|---|---|---|
| `replacement` | 必填一个字符串，动态枚举 | 选要修订的那条正式伏笔或悬念。只有一条也要选，不填标题、事实、稿件或材料引用。本次可选原条（数据）〈原条〉 |
| `content` | 必填，非空完整新条目 | 写清还要照应什么。已有铺垫与拟写内容分开说，保留关键细节、揭示条件和留白。不要只写改法。 |
| `used_materials` | 必填，不重复的本次有效材料短引用数组 | 只列真正另用的原文、取舍等材料，包括用到的揭示限制。原条和底稿不重复列，没有另用填 []。本次可选材料（数据）〈材料〉 |
| `base_delivery_ref` | 沿稿且底稿未明确绑定时必填，单个已读交付引用 | 选属于该条目的未采用修订稿，核准手改版本。只作参考的稿不选。本次可选底稿（数据）〈底稿〉 |
| `proposal_note` | 可选非空文字，仅在稿外说明可独立保存时提供 | 可说明创作考虑、备选或影响。说明不入档，要保留的条件和未决之处写进 content。 |
| `request_confirmation` | 始终必填，布尔值 | 只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。已有明确决定不重复问。 |
| `after_answer` | 仅在请求确认时必填，continue 或 finish | 答后还要核对、说明、改稿或续写选 continue。只等作者决定就完成委托才选 finish。 |

| 字段分支 | 替换原文 |
|---|---|
| 没有可选的额外材料，used_materials 仅允许空数组 | 当前没有可选材料。未另取材的设想填 []。要依据正文或独立取舍时先补查。 |
| 本次不能随稿提问，request_confirmation 只允许 false，不提供 after_answer | 当前只交稿，填 false，不传 after_answer。 |

**三种引用。**

- `replacement` 复用 09J 的 `facts[].ref`，指向要修订的正式原条。只有一个可选也要明确选择。应用继承类型、标题、标签、对象和效力范围，核同版原文、旧值及真实依赖。改类、只改标题、撤下、恢复和改变适用范围另核。标题本身泄露谜底时明确说明未解决，不能把只改内容报告成全部完成。
- `base_delivery_ref` 只认同一条目、同一目的、已读且能准确恢复所指版本的未采用修订稿。确定绑定时省略。未绑定且沿稿时选准一份，仅供参考的稿件不能抢占底稿。多条同时可选时限定原条和底稿的配对。多版手改无法区分时先按 25B 核准。指定版本读不到，不能删除字段从头另写、改用最新或回到未手改的版本。
- `used_materials` 只列这次真正另用的有效短引用。原条与底稿由应用绑定，不重复抄入。只有原条和当前委托、仅重拟尚未落笔的安排且没有另用材料时，填 []。使用了有效独立取舍、已有正文、规划或其他材料就按实际填写。只读未用的不列。应用不能从数组长度判定主创是否读懂或作品已经铺垫。

**如何掌握证据。**

| 新稿中要表达的内容 | 主创所需依据 | 不要额外做什么 |
|---|---|---|
| 修改未来的提法、线索或情感回应方式 | 完整有效原条和当前委托，另用材料再列。新构想标明拟议，留白可以一直保留 | 不要求证明未来已发生，不造章节、日期、谜底或引用，不因没有额外材料就隐藏入口 |
| “正文已经给了这条线索” | 核当次正式版的对应原段及必要上下文。已有同版有效原文可复用。原条说“已埋”本身不充当原章 | 不能把规划、未采用稿或被替代的文字充作现行正文 |
| “后文已回答其中一部分” | 核前文具体期待、后文实际回应、读到的位置和阅读顺序。需要时按 09F 分清人物和读者知道什么。只有一端时说清缺口 | 可把有据的已知部分和余问写进内容，不提交阶段、回收或读者理解的状态变更 |
| “作者已决定暂不揭开” | 保留本次真实原话、现有决定或相应规划各自的性质。实际依赖的可选材料列入取材。作者明确改向时遵从新意图，提示独立旧安排尚待协调 | 不能把“等她亲眼看见后才可以说”写成“当场必须说”。不能把试写解释成改定 |
| 旧章改字、移章或来源失效 | 按新原文与新位置核相关证据。旧稿可对照，另有独立依据时保留。判断只覆盖实际查看的范围 | 不能因为章节没改字就沿用旧揭示次序，不能因一处删去就宣告全部线索失效 |

**完整内容与交付。** `content` 一次交全，包含换会话后仍需知道的线索、原问题、已有条件和留白。需要说明已见范围时用实际版本或阅读位置限定，不能把暂时未知写成永远无解。主创可以提出新的回应写法，无需每条都设计答案。不额外填写谜底、重要性、首次埋设章、预计回收章、强制期限、进度、人物清单、工作区编号、版本或 Hook 参数。应用在稿外给出实际对照，不强制说明理由。已有决定和未改内容保留，不把当前修订稿本身当成正式进展。

`request_confirmation=false` 不传 `after_answer`。true 仅在具备随稿确认条件且确需决定时提供，必须选答后意图。多条可独立决定时各交一稿，可同一回复分别提交。多稿比较先交齐，按 [23B](#request-delivery-confirmation) 询问已有原件，已有真实授权与处置不重问。不能把要求一起生效的内容拆成无条件的单项。正式条目、当前交付和手改版本分别核实，确认时重新核准原对象和必要依据。跨会话重核本书来源，本次能力不沿用旧授权，跨作品绝不混用。

<a id="foreshadowing-revision-results"></a>

#### 23.3.3 结果及反馈原文

沿[七字段观察](#new-prose-feedback)，先给 `data.content.summary`。真实交付、复用、无变化、已知未办和结果未知按实选择。底稿和相关变化只在核实时追加。确认情况互斥。交付已成但发题未知或未成题时保住原件，不重交。完全断线没有反馈时不虚构一条未知回执。

| 已核实结果 | 反馈原文 |
|---|---|
| 真实交付 | 已交付〈条目〉的修订稿。正式条目和正文未因此改变，未登记回收。 |
| 沿已提交手改稿 | 本稿沿用〈实际底稿及手改版本〉。 |
| 只交稿 | 未发确认题。 |
| 随稿问答已成立 | 确认题已登记，正在等作者回答，不要重复发问。 |
| 明确未成题 | 确认题未建立。〈原因〉只有原件仍符合条件且作者需要决定时才沿原件请求确认，不要重交。 |
| 题已登记，等待待核 | 确认题已登记，等待状态尚未核实。先查原题，不要重复发问。 |
| 交稿已知、发题未知 | 确认题是否建立尚未核实。先查原题和处置记录，不要重交或重问。 |
| 复用原件 | 已沿用〈原交付〉，本次未重复交稿。请以原件的实际处置为准。 |
| 与正式原条相同 | 新内容与当前正式条目相同，未交新稿。已有稿件的处置不变。 |
| 相对底稿无变化 | 与指定底稿相比没有新的改动。请沿原件继续，不要重复交稿。 |
| 交付后原条换版 | 修订稿仍可回看。正式条目后来已变化，不能直接覆盖新版。 |
| 独立事项保留 | 〈其他条目或独立取舍〉未随本稿改变。 |

| 未办或待核情况 | 反馈原文 |
|---|---|
| 没有完整有效目标 | 未交稿。请读齐同一版的正式伏笔或悬念，再选可改原条。不要改走新增。 |
| 目标换版 | 未交稿。〈原条〉已变化，请重读当前条目，核对要改和保留的部分。 |
| 引用不符 | 未交稿。这个引用当前不可用，请从本书本次提供的目标中重新定位。 |
| 底稿不属于该条 | 未交稿。底稿不属于这条伏笔或悬念。请核对原条和修订稿，不要去掉底稿重试。 |
| 手改或版本不明 | 未交稿。还不能核实指定底稿或手改版本。请先回读原件，不要改用最近一稿。 |
| 材料失效或不完整 | 未交稿。〈材料及缺口〉请补查实际使用的依据，不要改填空数组绕过。 |
| 必要的作者取舍变化 | 未交稿。〈相关取舍〉已变化，请核对现在的要求和仍需保留的部分。 |
| 不支持整体处置 | 当前无法将这些内容作为整体生效。保留作者要求一起取舍的意图，不要分别办理部分采用。 |
| 字段不符 | 本次调用未执行。〈字段和具体改法〉。 |
| 不能随稿确认 | 本次未交稿。当前只能交稿。允许仅交稿时填 false 并省略 after_answer，不要擅自取消作者要求的确认。 |
| 本次无此工具 | 本次未提供这项修订能力，调用未执行。〈实际原因和可行下一步〉 |
| 已确认提交失败 | 本次未交稿。〈已核实原因和可行下一步〉不影响已经办成的其他事项。 |
| 交付结果未明 | 尚不能确认〈本项〉是否已交付。先查原提交和实际回执，不要重交。 |

| 字段或事实 | 模型如何理解 |
|---|---|
| `ok`、`data.status`、`data.content.status` | 外层只说明工具交换。delivered 是交付修订稿，reused 是复用原件，no_change 表示未形成新变更，not_done 表示已知未办理，unknown 表示尚未核清。均不代表线索进度 |
| `replacement`、`artifact_ref`、`base_delivery_ref` | 分别为正式目标、实际交付原件和沿用底稿。原值按用途复用。重放先核真实提交，同名、同文或同章不能代认同一提交。无新稿时不能伪造新引用 |
| `confirmation`、`question_ref`、`wait` | 真实登记才给 registered 和题号，确实等待才给 awaiting_author。已交未成题给 unavailable，发题未明给 unknown。只交稿无需题号。等待结束不证明已更新 |
| `production_write_performed` | 本工具只交稿。已核本次未正式写入给 false。未核实不预填。不能据此否认另一提交的真实结果 |
| `error_code`、`errors`、`retryable` | 按[字段与恢复约定](#L517-L527)说明原件、缺口、字段路径、规则和可行下一步。已知未执行且授权不变才可纠正重提，未知先按 08、25B、09J 分别核原调用、交付处置和当前正式资料。材料中确有疑问时由主创说明，不把模型推测伪装成应用核实 |

**正式操作另有回执。** 真实采用沿 [27A](#accept-delivery-feedback) 报告具体采用版本与更新的伏笔或悬念，未改写正文。舍弃沿 [27B](#discard-delivery-feedback) 只结束那份交付的采用资格。原条更新只证明档案换版。判断进展沿[读者期待与实际回应](../domain/22-continuity-model.md#L995-L1017)，正式记录回收另需作者授权及真实处理结果，不得用本工具代办。

**后续使用与验证，不发送。** 同一原条在提交修订稿和正式换版时均需核准，旧版只作历史，真实直接关联与独立依据分开维护。主创可据当前方向与有据的未了期待提出建议，不强迫揭谜或每章提醒。已有维护沿原业务及 [Hook](../domain/25-maintenance-hooks.md#hook-first-phase)，不新增自动扫描、判定或补写。见 [G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#foreshadowing-revision-delivery)、[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#suspense-review) 和 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)。

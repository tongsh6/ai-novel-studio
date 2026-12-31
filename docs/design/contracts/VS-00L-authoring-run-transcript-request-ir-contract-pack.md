# VS-00L Authoring Run Transcript / Request IR Contract Pack（统一 AgentRun 原生多轮）

> 状态：**Frozen（2026-10-31，B71 CP1；ADR-0033 Accepted 目标方向的替换契约）**。本 pack 只冻结目标契约与迁移映射，不授权产品代码/schema/provider 实现。CP1 已由作者复核通过（2026-10-31）：ADR-0030/0031 已转 Superseded，原则由 ADR-0033 §3 承接，实现迁移进行中（B71 CP2–CP4）。**2026-11-04 R1 请求边界重构已实现（已提交并通过确定性门禁，2026-11-04/05，见 §19.1/§19.2 与 §17 表末行）；Frozen 契约内容未变，实施状态以 B71 原任务为准。**
> **2026-11-08 ADR-0035 批准（作者）**：本 pack 保持 Frozen 判据不变；按 ADR-0035 补充 §16.1/§16.6/§16.12/§16.16/§17/§18 的落地说明——canonical authoring transcript 作用域=会话（跨 turn），AgentRun 为执行段；压缩作用域=会话历史。实施待承重 slice，未实现前不代签。
> **2026-11-12 实施状态复核（Frozen 判据不变）**：B71 机制层（R1 请求边界、R2 三 wire 流式）与 G1/G2/G4/G6 证据、B81 CP1–CP6（会话级 canonical 上下文，done 2026-11-11）均已完成；本 pack 只保留契约与阶段结论，实施状态维护在 [B71](../../../tasks/slices/B71-provider-message-fidelity.md)/[B81](../../../tasks/slices/B81-session-canonical-authoring-history.md)/[B82](../../../tasks/slices/B82-b71-golden-slice-evidence.md) 原任务。
> **2026-12-05 作者确认 B94 有界工作上下文**：完整 canonical 不变，供给/容量/整理触发前向契约见 §20；与旧 §16/18 冲突的策略以 §20 为准，实施与证据仅见 B94，不宣称已经迁移。
> **2026-12-24 现役实现复核**：保留本契约的 canonical 会话事实、真实路由/能力证据、无损原生 wire、来源与作者主权不变量。旧 planner/使命/evaluator、角色固定流水线、独立 provider_runs/agent_runs/decision_traces 持久追踪与独立验收驱动已在 ADR-0037 及其 Clean 迁移中退役；下文历史实施记录不作为当前执行入口或持久化要求，也不代表这些未来设计价值永远废弃。现役统一 AuthoringAgent、会话消息/执行段、Provider Gateway、真实请求响应 JSONL 及原任务直接验证为准。有限模式的声明与能力缺失拒绝仍有原设计边界；当前没有生产端构建 finite_mode 的真实消费者，不宣称已运行有限模式，见 §6.4。
> **2026-12-24 第四完整 Clean 周期校准**：现役 system 权限唯一来源为 SystemIdentity 与 SessionHistory/ReviewAnalysis 显式 instructions，经 RequestIR.system_envelope/1 生成；缺少指令拒绝，不猜旧角色，canonical 历史中的 system 消息不再合法，三 wire 只消费此同一信封。旧 run_role/constitution_version/output_protocol_version/output_schema_ref 及旧角色 fallback 退役；产品身份与实际应用指令字节不变，历史契约和未来设计意图仍作为追溯记录。
> 上游：[ADR-0033](../adr/ADR-0033-authoring-run-transcript-request-ir-v3.md)、[Provider 抽象 §26](../foundation/08-provider-abstraction.md#26-ai-novel-studio-原生多轮创作请求体2026-10-30-目标设计2026-10-31-作者选-a方向-accepted)、[00 §2.2–§2.4](../00-vision-and-engineering-roadmap.md)。
> 承接与对账：`VS-00K`、`UA-01`、`VS-00I`、`VS-00H`、`VS-02`、`VS-02A`、`VS-04`、`VS-06`、ADR-0030/0031。
> 执行与验收：[B71 CP1–CP5](../../../tasks/slices/B71-provider-message-fidelity.md)。
> 非目标：不冻结具体 provider 能力等级、模型参数数值、工具全集、schema 列名或预算常数；不冻结 writer 私有循环。

## 1. 要纠正的根问题

现行请求把角色规则、作品状态、会话摘要、能力目录和作者输入压进一个大型 `user` 文档，`normalize_messages/1` 又只保留 `role + string content`。它能支撑单次结构化调用，但无法无损表达项目已经定义的 AgentRun、原生工具调用与观察、校验失败、tentative artifact、作者裁决、恢复与回放，并会在纠错时产生 `user/user` 伪多轮。

本 pack 冻结替代方案：**统一 AgentRun 是唯一运行事实源；Authoring Run Transcript 是 run 内的丰富事实；Request IR 是每次 Provider 请求的内部中间表示；HTTP body 只是 IR 的 provider 投影。**

## 2. 术语与不变量

| 概念 | 定义 | 边界 |
|---|---|---|
| AgentRun | 一次有界创作运行（目标、预算、权限、步骤、工具、作者出口） | 唯一运行事实源；不因 provider 私有 id 改变 |
| Authoring Run Transcript | run 内有序消息、工具调用、观察、校验、候选、作者出口与 checkpoint 的事实序列 | 可重建 IR；不等于任意 prompt 字符串 |
| Request IR | 一次 Provider 请求的内部中间表示（本节 §4） | 内部契约，不直接暴露给作者 |
| Projection | IR → 某 provider HTTP body 的无损（或显式有限）映射 | 不支持能力必须声明有限模式或拒绝 |
| Observation | 真实只读探索结果（含来源 refs/版本/覆盖/省略） | 不得由 APP 伪造为模型选择 |
| Validation Result | 工具参数/权限/结构校验结果，绑定 call_id | 校验通过≠执行批准 |
| Tentative Artifact | 待作者采纳的候选产物 | 模型无 adopt/canon_write/自我批准 |
| Checkpoint | 显式压缩消息（覆盖 turn 范围、来源 refs、版本、省略范围） | 不得不可见截断；作者原文/artifact 字节不改写 |
| Base | APP 主动提供的不可猜测信息（目标、坐标、权限、预算、必要版本与契约材料） | 不声称穷尽知识；知识经只读观察进入 |

**不变量**

| ID | 不变量 | 违反示例 |
|---|---|---|
| I-ART-1 | AgentRun 唯一事实源；IR 可由 run 事实重建；provider 私有 response id/推理签名/缓存元数据不入事实源 | 用 `previous_response_id` 代替项目 trace |
| I-ART-2 | 作者原话独立 `user` 消息，provenance=author，字节不变、可追溯 | 把作者话与规则拼成一段 application 文本 |
| I-ART-3 | `application_base` provenance=application，不冒充作者新指令或模型输出 | 把 Base 渲染成 `user` 角色假装作者要求 |
| I-ART-4 | 观察必须绑定真实查询与 `call_id`，并以 status 如实表达 ok/partial/truncated/unavailable/stale；直接原生观察身份由唯一 canonical `call_id` 确定性派生 `observation:<call_id>`，三 wire 同源，不另存身份、不改变原始状态或授予额外资格；显式叶身份保留。可变只读结果的 `versions[observation_ref]` 绑定实际来源快照（不同读取的版本不会在整理证据合并时互相覆盖），分页 `coverage` 仅证明实际字符区间，`source_refs` 不授未覆盖的完整条目；仅同源同版实际覆盖可合并，末页非全读；检索绑定正文集合版本（含零命中），历史回查非当前事实。请求前仅核定实际供应的可用可变观察，同源一次，变化 stale，无法核定 unavailable；现 scope_update 由 owner 追加真实资格变化，不改原件、不恢复失效身份。 | 失败输出“作品没有该事实”、最后一页冒充整章、旧观察冒充当前事实、或身份缺失导致失效不能生效 |
| I-ART-5 | 工具校验失败是该 tool_call 的原生失败结果回流；不得追加 `user` 消息冒充纠错历史 | `user: 你刚才漏了…` |
| I-ART-6 | 模型动作集只有只读/计划/创作/提问/报告缺口；不存在 adopt/canon_write/自我批准工具 | 工具名为 `accept_candidate` |
| I-ART-7 | 压缩只经显式 checkpoint；canonical 完整保留覆盖选择器、来源 refs、版本与省略范围；可信 Session 的实际供给携带必要摘要与真实回查地址（§20.8.3）；作者原文与 artifact 字节可回查 | 静默截断 transcript |
| I-ART-8 | 投影无损；能力不足必须显式 `finite_mode` 或 `reject`，禁止静默丢字段后宣称完整 AgentRun | 丢弃 tool_call 字段仍报 completed |
| I-ART-9 | 最小 Base + 按需求证；`used_refs ⊆ base_refs ∪ 实际 observation_refs`；越界引用不得通过 | writer 使用未被观察的记忆内容 |
| I-ART-10 | 缓存/推理/服务端历史优化不得改变消息顺序、证据保真、作者字节和采纳边界 | 为缓存把作者原话提前到 system |
| I-ART-11 | 普通文本、工具参数、观察内容来源边界清晰；CoT/thinking 不进入作者可见叙事 | 把 reasoning 原文写入 assistant_message |
| I-ART-12 | 历史兼容：旧字段/场景按 §8 映射处理；不删除历史证据或在途任务 | 以“新协议”删除旧失败批次 |

## 3. Authoring Run Transcript 逻辑模型

### 3.1 Run envelope

```text
run_id, work_id, workspace_id, session_id,
goal {text, source_ref, version},
generation/turn_ref,
budget {max_provider_calls, max_tool_calls, remaining},
authority_scope {production_write, allowed_tools, mode},
trace_ref, created_at
```

约束：envelope 字段来自 run 事实；投影只可增补 provider 专用请求参数，不得改变 envelope 语义。

### 3.2 消息类型（Transcript 事实）

| role/provenance | 用途 | 关键字段 |
|---|---|---|
| `system` / product | 产品宪法 + run 角色与输出协议 | `identity_ref`、`constitution_version`、`output_protocol_version` |
| `application_base` / application | 目标、坐标、权限、预算、Base refs | `base_refs[]`、`versions`、`budget`、`authority` |
| `user` / author | 作者原话（每轮独立消息） | `author_turn_ref`、字节原文、`source_ref` |
| `assistant` / model | 作者可见叙事 + tool_call 列表 | `message_id`、`tool_calls[]`、`narrative`（author-visible） |
| `tool` / tool_result | 观察或校验结果 | `call_id`、`result_kind`、`payload`、`source_refs`、`versions`、`coverage`、`omissions` |
| `checkpoint` / application | 显式压缩摘要 | `covers`（turn 范围）、`source_refs`、`versions`、`omissions`、`summary` |
| `author_exit` / application | 作者出口（问题/裁决/追加预算） | `kind`、`question_ref`/`available_actions`、`behavior_ref` |

`result_kind` ∈ `observation` / `validation_result` / `capability_gap_report`；观察 payload 至少含 `status`、`content`、`next_offset`、`authority`、`coverage`、`omissions`。

**system 落地（2026-11-06 作者裁决 A）**：`identity_ref` 由 `SystemIdentity` 唯一真源派生；`instructions` 承载本次 run 的角色规则与输出协议（判断/使命/计划/创作/评审与三个文本消费者均写入）；`constitution_version` 取 `AuthoringTaskPolicy.version()`、`output_protocol_version` 取工具契约/共同语义版本（`JudgmentToolContract.version()` 或 `AuthoringSemantics.version()`）。`output_schema_ref` 暂无统一真源，字段保留但当前不写入。`application_base` 只声明应用数据职责与来源边界（`RequestIR.application_base_text/0`），不承载角色规则；投影 system 前缀 = 身份原文 + 版本行 + 规则。

**统一 Agent System 目标裁决（2026-12-01 作者确认，前向设计，覆盖下述旧阶段角色裁决）。** 依据愿景 §2.1，主创作 Agent 是持续理解作者意图、作品事实、当前目标和待满足义务的同一会话参与者；AgentRun 仍是有界执行段。主 Agent 的 System 承载统一身份与稳定的协作/执行规则，不因判断、规划、求证、使命、写作、修订、评估等任务阶段而被替换。能力的参数/结果契约、真实开放权限、当前目标/版本/对象/材料及调用结果沿现役工具定义、AuthoringTask、Scope、Observation 与反馈职责供给；不把多份旧角色全文合并成巨型 System 或搬到每步 Scope/notice，不以应用固化阶段顺序代替模型按需推进。保留同一 canonical 会话、作者原话、目标版本及恢复/压缩证据；合法作者目标变更不等于身份切换。模型可在有界预算内提出行动、求证、调整计划或结束，APP 校验和执行并保持采纳主权。已证明有独立业务职责的辅助文本任务可作为可归属的独立调用保留，但不得被用来包裹旧角色链、重释主目标或形成隐蔽第二 Agent loop；其具体边界须在实现前逐一核定。

**独立验收原则**：在同一主 Agent 身份、配置与执行链中，当前能力或任务阶段变化不改变主 System；真实工具可用集、Scope、观察与合法压缩可以随状态演进，不能把整个 HTTP body 永远不变当目标。应按实际同源请求验证 System 稳定、未被压缩历史的逐字保留、原生工具调用与响应关联、目标和版本连续，以及作者可观察交付。独立辅助调用、模型提议、拒收回执、正式接收、执行与持久结果分开核账，不遗漏真实调用分母。原 R17 在旧契约下的证据为历史事实，不作为新目标的签收证明。现阶段仅冻结作者确认的架构方向；工具全集、专业能力是否需要独立模型执行、角色规则迁移方式、具体 schema 及性能预算须经存在性审查和独立正反例后再定，不增加第二套事实源或协议。

**R17 历史角色裁决（2026-11-25；2026-12-01 起主 Agent 目标由上段前向裁决替换，原件保留用于审计）。** `system` 是本次 Provider 请求的有效角色与输出规则，不是全 run 首角色永久指令。首次与继承的专业操作均由现 `RequestIR.Operation.prepare/3` 设置完整当前 system；判断/续行由现 JudgmentProtocol 设置各自当前角色。共享规则仍由 AuthoringSemantics 唯一持有，每次角色规则只组合一次；计划/续行不得混入 Judgment 的 execute/reply 契约。判断固定能力定义随当前判断角色供给，不写入历史 application_base。`application_notice` 只承载实际应用反馈，不追加整份角色规则。跨角色允许 system 前缀改变，同角色连续请求保持静态 system 字节一致；I-CACHE-1 仍按同角色实际请求前缀测量，不为缓存保留错误角色。历史作者/模型消息、Scope、工具定义/调用/真实结果及版本原样保留；实际 Provider 请求日志记录各调用当时规则，checkpoint/restore 保留当前 system 字节，不重建或再拼共享规则。已有历史原件不重写、不以字符串判重/隐藏伪造 clean；历史运行记录与当前执行控制的迁移需据真实消费者核定。无新角色实体、表或第二套 IR，实际可执行工具仍由现 prepare_request/gate 裁决。

**R17 CP2 专业文本操作与历史边界（2026-11-25，作者确认后实施）。** 章摘要/设定盘点复用独立 `Operation.text_operation/1`，现共同 `static_block` 与角色固定输出纪律归 system，现 `dynamic_block`、实际材料、条件词表/缺位/在档事实归 Base；退役完整 render 与盘点旧 prompt builder，不另建渲染器。盘点坏 JSON 的既定一次重试保留同一 system、同一 Base 和实际任务，以版本化 Scope 的 prior_result/纠错事实供给本次真实失败片段及原因，不伪造独立文本调用没有的 AgentRun、工具回执或作者原话。当前执行的 application_notice 只允许现有结构化响应拒收，旧纯文字 notice 不再有生产构造入口；真实旧日志/会话原件可供原文审计但不作为当前有效执行控制，发现不满足当前执行形状的历史显式拒收而非静默过滤、猜测或删数据。实际 dev DB canonical 记录数为 0、按 Tauri 代码约定定位的默认/已见 profile 未发现作品 DB；没有实际旧行可据以迁移，不建假想数据迁移/兼容双轨，也不宣称全机器无历史。若后来发现存量，须单独核原始来源及安全迁移，不能改作者资产或伪造回执。

### 3.3 Tool call 与 observation 绑定

- 每个 `assistant.tool_calls[i]` 有 `call_id`、`name`、`arguments`、`schema_version`、`dispatch_ref`（Orchestrator 决定记录）。
- 每个 `tool` 消息以 `call_id` 关联；禁止无 call 的“观察”消息。
- 工具结果只表示执行结果；工具计划批准、权限与预算仍由 Orchestrator/gate 掌握（ADR-0031 承接）。
- 观察来源与 N-NARR：`source_refs` 必须来自同一次真实查询；`used_refs` 在后续请求中不得超出 Base ∪ 观察。

### 3.4 Base / Observation / used refs 证据绑定

- `base_refs`：APP 主动提供；逐项记录 `source_type`、`ref`、`version`、`policy`（author-visible 或 internal）。
- `observation_refs`：来自真实工具调用，携带 `call_id` 与读取时刻。
- `used_refs`：模型在后续请求/候选中的使用声明，机械校验 ⊆ Base ∪ observation；越界即为证据缺口（I-ART-9）。
- 未读/失败/截断/过期必须进入请求可见状态，不得渲染为“为空”或“完整”。

### 3.5 Tentative artifact 与作者出口

- 创作工具只产出 `tentative artifact`（pending 候选），字段继续满足 I1 因果绑定（title/body/rationale 来自 provider 字节或合法作者消息）。
- 模型不得调用 adopt/confirm/canon_write；作者采纳/拒绝/编辑开启**新的授权边界**与新的 run/投影，旧 `tool_call` 不跨不明授权状态继续执行。
- `ask_author` / 需要裁决或追加预算时结束机器消息链，由 application 持久真实问题与可用动作（TurnResult）；不把作者回答伪装成工具自动返回。

### 3.6 压缩 checkpoint

- 长会话只通过 `checkpoint` 消息压缩：必须记录覆盖的 turn 范围、来源 refs、版本、省略范围与不可见性说明。
- 作者原文与 artifact 字节不因压缩被改写；回查能力保留（trace/replay 可定位被压缩 turn）。

## 4. Request IR v1 结构与版本策略

```text
AuthoringRequestIR v1 = {
  ir_version: "authoring-request-ir/v1",
  run: RunEnvelope,
  system: {
    identity_ref, constitution_version, output_protocol_version,
    run_role, output_schema_ref
  },
  messages: [TranscriptMessage...],   // §3.2 的投影输入
  tools: [ToolSchema...],             // run 角色最小完整目录
  projection: {
    tool_choice: nil | "auto" | "none" | "required" | ToolName,
    usage_streaming: boolean,
    finite_mode: nil | FiniteMode
  },
  refs: { base_refs: [...], observation_refs: [...], used_refs: [...] }
}
```

版本策略：

- `ir_version` 采用 major/minor：major 变更需 ADR 与 projection matrix 更新；minor 只能 additive。
- 字段增删必须同步 §6 投影矩阵、§7 黄金请求与迁移映射；不得只改 IR 不改投影。
- **2026-11-12 字段收口（未发布、不保留预留字段）**：早期目标字段 `projection.cache_hints` / `projection.reasoning_options` 落地时未实现（全仓零消费者），`provider_session` 已由 B71 删除（provider 私有回放只经 assistant 消息 opaque `provider_state`），三者从冻结结构移除；需要时按 minor/additive 规则重新提交契约 + 投影 + 黄金请求。
- provider 私有字段只允许出现在 assistant 消息的 opaque `provider_state`（或 `projection` 中显式声明的传输选项）；`provider_state` 绑定来源 provider/model，只供同源 adapter 回投，不进入作品事实、ProviderOutput/作者事件或 Why 文案。默认及跨 Provider/model 投影不输出这些私有字段。
- `RunEnvelope` 只保存运行身份与目标快照（run_id/work_id/workspace_id/session_id/parent_turn_ref/profile_ref/goal）；运行进程、策略 struct、执行函数与热状态不进入 IR。统一构造边界解析一次，保证 durable JSON 可恢复。
- 同一 run 续行时，`RequestIR.continue_run_envelope/2` 统一核定 run/work/workspace/session/parent 归属并用实际当前 AgentRun 更新运行目标快照（含 goal.version/source_ref）及有效 profile；Judgment 与 Operation 共用，不从历史 transcript 推定当前目标，不改写已登记的历史请求、作者原话及工具结果。空运行事实和身份冲突须拒绝；Scope 仍独立消费当前权限与真实材料，不因 envelope 更新授予授权。
- legacy 输入（旧 giant prompt 组装结果）可在 CP2 迁移期经 `legacy_adapter` 转成 v1 IR；`legacy_adapter` 必须有显式标记并在 CP4 前退役（§8）。

### 4.1 App 信息与模型 API 请求对象（2026-12-11 前向设计）

承接[愿景 §2.6](../00-vision-and-engineering-roadmap.md#26-架构元原则领域对象能力封装与结构保真2026-12-11-作者确认方向)。作者确认发给模型的请求由两层语义组合：**App 信息对象（业务语义）与模型 API 对象（通信协议）**。这是职责与组合边界，不预设新 class、第二个 IR、额外消息 envelope 或运行时服务。

| 层次 | 现实际 owner | 前向责任 |
|---|---|---|
| App 信息 | SessionHistory/AuthoringAgent 准备；RequestIR.run/system/messages/tools/refs/supply、Scope/Observation | 组合真实作者意图、角色/规则、最小作品上下文、实际材料、历史、真实裁决、可用能力与目标；保留来源/覆盖/版本、真实顺序及供给身份。App 私有事实不自动成为模型可见信息，RequestIR 仍是唯一逻辑表达 |
| 模型 API | Provider.Execution/Gateway、InferenceParams、RequestIR.Projection 三个 target、各 Adapter | 实际路由及能力、映射已确定的消息/工具协议和推理参数，产生实际 provider body；模型/endpoint/header/认证/超时各留现 owner，只有 API 规定字段进入 body，不复制领域内容定义 |
| JSON 表达（最终边界） | Projection.structured_content、RequestIR.json_value、现 HTTP.post/post_event_stream（Req json 参数） | 在必要的 wire 通道编码结构化值，保留语义、解码后原文字节与身份；不以 JSON 字符串充当业务对象。供应商规范要求字符串型 tool arguments/results 时仅在相应投影编码一次，外层 body 由现 HTTP 负责，不能误称双层 JSON 必然错误 |

**操作契约**（prepare / toWire / toJson 为责任示意，不要求新增三个方法）：

1. 准备阶段：现 AuthoringAgent/SessionHistory 依据授权、目标、真实材料、版本、历史及工具确定供给。保留现 `RequestIR.Transcript.select_supply`、准备后的资格核定、Provider 真实容量/维护机制。维护改变请求时由原 owner 重新准备、计量、准入，保留实际因果证据，不以序列化副作用完成。
2. 协议投影：只消费已确定逻辑请求及 API 参数，映射为三类 provider DTO；不查询 Repo、补造事实、选择业务材料、静默裁剪或合并作者原话。能力不足仍按 finite_mode/reject。当前 Projection.project 内部可调用 select_supply 是查实的职责缝隙；核实际消费者后收敛为只投影明确选定值。已有纯操作、prepare-only、compaction、实际重试及容量计量入口须同批核，不能简单移除导致漏选。
3. toJson：最终合法对象的无副作用序列化；重复调用不写库、不启动运行、不访问模型、不改变目标、授权、角色、材料范围、历史或预算。优先现 map/JSON 值接口，不强制每个领域对象实现 JsonEncoder 或依赖 Provider/common。Domain→Application→Common 的值转换保持现依赖方向；禁止 Ecto schema/进程/凭证/未授权材料整对象 dump。两层逻辑对象不等于 HTTP 线上有自定义 app_info 字段；App 信息仅通过现合法 system/messages/input/tools/result 等通道进入模型，作者与 application 来源明确分离。

**S4b 实施裁决（2026-12-12）**：查实现役 Gateway.execute/measure_pair 已仅接收 `RequestIR.supply` 已选定值；四个实际 adapter（及 OpenAI-compatible 家族）统一经过 Projection.project。旧 Execution.execute 内 `source=prepared`、`prepared_from?`、双参数 callback 及无 callback 自动选择没有第二个真实 producer，退役；AuthoringAgent 先调用 SessionHistory.prepare_execution(唯一 canonical source, commit)，准备事务、来源资格、目标事实与容量维护闭包均留 application，失败明确返回未准入。独立章摘要同样先选供给再走 Execution，不伪造作者/会话。摘要实际材料采用现 Scope 的结构化章节事实（真实 ref/title/source_hash/prose_text），不拼接章标题与正文、不建立专用 wire；保留真实 Base 来源绑定，既有主会话 scope/text/observation 不变。Projection.project 只接受已选 RequestIR，未选显式拒绝；三 target 只映射合法消息/工具协议，使用已有 JSON 表达，不再选择或访问业务数据。Gateway 容量候选与 prepare_only 同样消费已选值，原 adapter frozen route/body/dispatch continuation 保留，重试使用已采用的实际供给，不再次执行业务准备。`select_supply` 唯一选择行为留 RequestIR；App 因已提交事实变化可重新选择，不把原 canonical 与 selected 互换，不为此创建新 IR、接口层级或持久实体。测试将旧隐式选择调用迁至明确的生产选择边界，保持原内容/角色/资格/计量/取消/重试断言，并增加未选拒绝、重复投影不重选、三wire真实结构值与同源 body 证据。具体执行证据归 P1 S4b。

**S4b 对象行为边界（2026-12-12，作者强调对象化而非仅结构化）**：`RequestIR` 持有 canonical source 与已选供给两种合法生命周期形态；`select_supply/1` 是唯一完整选择/资格物化行为，`extend_supply/2` 只对 canonical source 追加实际准备事实或 checkpoint 并派生新供给，原 source 与已选值不改。实际 supplied_messages、Scope.active_supply/usable_refs、Observation 可见/可用/本轮读取仅消费已选值，不从未选历史再次推导，不重复核定已物化的 observation status。应用的提案回执筛选使用实际消息列表，不改写已选 RequestIR 使其供给元数据失真；档案/正文来源消费者只接受实际供给。已选值是本次实际发送材料，不是永久历史，也不因其存在证明已物理发送。业务事实准备仍由 SessionHistory/应用维护 owner 完成；实际路由、推理参数、容量计量、发送及物理重试归 Provider，协议投影不再承担上述业务行为。此为对现对象合法行为、身份、状态及不变量的收敛，不引入第二套类或兼容协议。

**验收与取舍**：相同已准备业务语义及 API 参数产生相同 JSON 值（不强制键字节序；实际容量与发送 body identity 沿现机制）；同一逻辑请求三类 wire 解码后的内容/身份/角色及 tool call/result 绑定相容；改变 API 参数只影响合法技术字段。新增实际领域字段/文档结构不要求每个 adapter 解析领域对象。无私有字段泄漏，失效、取消、失败及真实请求维护仍由现准备/事务负责。以实际选中请求、真实 body、后续工具消费及作者可见结果独立验收，不以序列化器自测试或历史日志代签当前供应。具体字段与版本沿 §4 原 ADR、投影矩阵、黄金请求同步核定，本阶段不冻结新 wire schema。首例见 [VS-00C 结构保真](VS-00C-creative-context-assembly-contract-pack.md#结构保真的材料供给2026-12-11-前向设计)。

## 5. 消息/工具/观察/校验/候选/作者出口/checkpoint 语义规则

1. **Base 与作者消息分离**：Base 是 application 消息；作者原话每条轮次独立、字节不变；不得渲染为 `system` 或 `user` 合并。
2. **历史与压缩**：历史保留真实 user/assistant/tool 顺序；压缩替换为 checkpoint 消息，不静默删除。
3. **工具目录**：按 run 角色提供最小完整目录；工具 schema 与描述稳定形成缓存前缀的一部分（VS-00I 承接）。
4. **观察回流**：观察/校验失败作为 tool 消息进入下一请求；同一 `call_id` 只允许一个结果消息。
5. **校验失败**：失败结果必须带 `reason_code`/`schema_version`/可执行的修正信息；模型修正仍受 Orchestrator、预算与权限约束。
6. **候选**：tentative artifact 作为 tool 结果/assistant 输出之一进入 IR；pending 状态由 application 投影，模型不得声称已采纳。
7. **作者出口**：`ask_author` 以 author_exit 消息结束本轮机器链；作者回答后开启新投影，旧 run 状态只读。
8. **checkpoint**：仅由压缩策略产生；携带覆盖范围与来源；不得改变作者字节或 artifact 字节。
9. **推理/thinking**：只作 provider 私有回放参数；不进入 author_visible 叙事，不落作者可见 trace 原文。
10. **投影失败**：能力不足时 `finite_mode` 必须声明受限能力（如 no_tools / single_turn / no_streaming），或 `reject` 路由；不得静默降级后记 PASS。

## 6. Provider 投影与能力门槛

### 6.1 Chat Completions（openai-compatible）

| IR 元素 | 投影 |
|---|---|
| system | `messages[0].role=system`（identity + 宪法 + 输出协议） |
| application_base | `messages[i].role=user` + 明确标记为 application data 的文本块（不得冒充作者）→ 若 provider 无结构化 channel，必须在文本 header 标 provenance，且作者原话仍独立 user 消息 |
| user | 独立 `role=user`，字节原文 |
| assistant + tool_calls | `assistant.tool_calls[]`（`id`=call_id, `function.name/arguments`） |
| tool result | `role=tool` + `tool_call_id` |
| checkpoint | `role=user`/`role=assistant` 的显式压缩块，带 covers/refs/omissions（若 provider 无专用位，按声明格式） |
| 推理回放 | DeepSeek 仅按原生要求回放 `reasoning_content`（assistant 消息 opaque `provider_state`） |

### 6.2 Anthropic Messages

| IR 元素 | 投影 |
|---|---|
| system | `system` blocks（可用 cache_control 断点） |
| user/application_base | `content: [{type:"text", ...}]`；application data 必须有 provenance 标记 |
| assistant tool_calls | `content: [{type:"tool_use", id: call_id, name, input}]` |
| tool result | `content: [{type:"tool_result", tool_use_id: call_id, content}]` |
| 缓存断点 | 稳定 system/tools/Base 前缀；易变观察/作者输入置后 |
| thinking/signature | 仅 provider 私有回放数据，不展示、不作事实源 |

**相邻 role 处理（2026-11-06 作者裁决 A）**：客户端投影**不做相邻 user/assistant 合并**，IR 消息按 1:1 进入 `messages`。连续同 role 是 Anthropic 官方允许的请求形态，由服务端按其文档语义合并为单个 turn（"Consecutive `user` or `assistant` turns in your request will be combined into a single turn."）；客户端自行合并会压平 I-ART-2 的作者独立 user 消息与 §14.3 G7 的严格前缀，因此不为该 provider 保留未登记例外。真实 Anthropic 服务端合并与缓存行为待实模验证。

### 6.3 Responses API

| IR 元素 | 投影 |
|---|---|
| input | 完整 input items（message/function_call/function_call_output） |
| tools | 原生工具项 |
| reasoning | 推理句柄（opaque `provider_state`），不得成为 replay 唯一来源 |
| `previous_response_id` | 仅优化；项目 trace/replay 仍由 run 事实重建 |

### 6.4 能力门槛与显式有限模式

完整 AgentRun 必备能力（最小集合）：native multi-turn、tool calls + results、streaming parse、structured output、usage recovery。任一缺失：

- `finite_mode`：显式声明受限（例：`no_tools`、`single_turn`、`no_streaming`、`no_structured_output`），只在被声明的消费者/场景使用；
- 或 `reject`：拒绝路由并给作者可见原因，不得静默丢字段后宣称完整运行。

有限模式必须写入 IR `projection.finite_mode`、trace 与验收报告；不得用有限模式冒充 CP3–CP4 的完整场景。

**现役与历史落点区分（2026-12-24）**：Gateway 仍按实际 adapter/route 派生并拒绝不满足完整能力且没有相符有限声明的请求，`ProviderRun.metadata.finite_mode` 仍能表达实际调用的声明；但当前 Application 没有生产 finite_mode 的具体业务入口，旧 `provider_runs.finite_mode_name` 列、ProviderRunLog 与独立判卷已退役。有限模式的设计原则保留；将来确有作者场景需要受限执行时，应重新核定实际业务目标、投影、能力匹配、持久来源和验证，而不是仅填写声明绕过能力门或恢复旧表。当前不能宣称有限模式已获真实应用验收。

**历史落点（2026-11-06 作者裁决 D；旧实现已退役）**：有限模式事实落在**持久执行事实**，而不是仅存在于 IR 私有内容：

- `ProviderRun.metadata.finite_mode`：原样保存 IR 声明（`name`、`not_supported`、`durable_recovery`）；缺省 = 完整模式；
- `provider_runs.finite_mode_name`：可查询/可索引的受限模式名（可空列，迁移 `20261106000001`；历史行不回填）；
- 验收读侧（`authoring_call_evidence`）从持久行读取并报告 `finite_modes.restricted` / `complete_count`；**是否把「完整模式」设为 PASS 必要条件另行裁决**，旧证据不回溯；
- `DecisionTrace` 记录裁决语义，不承载传输模式；有限模式经 ProviderRun 事实可达。`ProviderEvent` 事件层暂不加入该技术字段（`started` 事件当前 `visibility=:author`，改可见性或插事件会改变作者可见事件面与序列），留待 R2 统一流式/事件语义时以 developer 事件补充。

### 6.5 缓存、推理句柄与服务端历史

- 稳定 system、工具 schema、Base 前缀可缓存；易变观察、作者输入、校验结果置后。
- 缓存/推理/`previous_response_id` 只优化请求，不改变消息顺序、证据保真、作者字节与采纳边界（I-ART-10）。
- 缓存命中率/`cached_tokens` 只作观察指标，不设固定阈值、不作 PASS 判据。

### 6.6 前缀稳定性承接（VS-00I）

- VS-00I L0–L4 分层、工具 schema 稳定、易变内容置后、I-CACHE-1 共享前缀测量保留，重锚到「每个投影的稳定前缀」。
- VS-00I 的“单调用语义”断言（旧 call1/none 口径）在 CP2 后转为历史；新守卫必须按 IR 投影复跑，不静默放宽门禁。

## 7. 六类黄金请求

黄金请求是 IR + 投影的可复跑基线（fixture 化）；每类必须同时断言 IR 结构与 provider body 关键字段，禁止只比较 JSON 形状相似。

| 编号 | 场景 | 输入 transcript 切片 | 期望投影要点 | 关键断言 |
|---|---|---|---|---|
| G1 | 首轮 | system + application_base + 作者原话 | 作者原话独立 user 消息、Base 标 provenance、tools 目录 | 字节保真；无伪 user；工具目录与角色一致 |
| G2 | 观察后 | G1 + assistant tool_call + tool observation(status=ok) | tool 消息按 call_id 关联、observation refs/版本/覆盖进入下一请求 | 观察真实进入；used_refs ⊆ Base∪观察；I-ART-4 |
| G3 | 校验失败后 | G2 + tool validation_result(status=failed, reason_code) | 失败作为原生 tool 结果回流，无追加 user 纠错 | 无 `user/user`；模型修正受预算/gate；I-ART-5 |
| G4 | 候选后 | G3 + assistant tentative artifact tool_call + 作者 pending 投影 | 候选为 tentative，无 adopt 工具；下一请求 Base 含 pending refs | 模型不得声称已采纳；I1 因果绑定；I-ART-6 |
| G5 | 作者边界后 | G4 + 作者真实采纳/拒绝动作 | 新授权边界；旧 tool_call 不跨边界；新 run/投影含采纳结果 refs | 作者动作开启新边界；canon 只在采纳后变化 |
| G6 | 压缩后 | 长会话 + checkpoint(covers/refs/versions/omissions) | checkpoint 是唯一压缩表达；可信 Session 供应覆盖摘要、必要内容与真实坐标，完整审计事实及作者原文/artifact 字节可回查 | 无不可见截断；I-ART-7；replay 可重建 |

黄金请求要求：

- 数据来自合成 fixture 或脱敏真实样本；真实模型行为证据另计（CP4），不把 golden 通过当模型语义通过。
- G1–G6 在 CP2 先以 adapter/golden 测试冻结；CP3 首个消费者接入后以真实 run trace 复跑；CP4 在真实 Tauri 场景中复验。

## 8. 与现役契约/ADR 的迁移映射（逐条）

处置枚举：**保留**（语义不变，继续有效）/ **重命名**（概念改名/换载体）/ **转换**（语义保留、实现形态迁移）/ **退役**（旧形态停止使用，历史证据保留）/ **历史兼容**（只读旧数据/旧断言，不再成为目标）。

| 对象 | 现役语义 | 目标处置 | 承接 CP | 复核/证据 |
|---|---|---|---|---|
| ADR-0030 原则 | 最小 Base、统一只读探索、观察/来源分账、有界预算、诚实缺口 | **保留** | CP2–CP4 | ADR-0033 §3；本 pack §2/§3 |
| ADR-0030 实现形态 | 单调用 + giant prompt 表达全部会话结构 | **退役**（CP4 前完成消费者迁移） | CP3–CP4 | 旧 ADR 复核后转 Superseded；历史证据只读 |
| ADR-0031 原则 | 统一裁决、逐步 gate、作者主权、真实来源、tentative/adoption 边界 | **保留** | CP2–CP4 | ADR-0033 §3；B43 保持 |
| ADR-0031 实现形态 | 单调用共享入口承载判断/执行 | **转换** | CP2–CP3 | 同一 Orchestrator/decision producer 投影到多轮 run |
| UA-01 单调用共享入口（B26/B27 联合修订） | 一次调用完成判断+执行，终态表/工具 schema/持久问题 | **转换**：能力目录、终态表、tool schema 语义保留；调用形态改为 run 内多轮 | CP2–CP3 | B26 终态/工具语义对账；B71 CP3 首个消费者 |
| VS-00I 前缀稳定性 | L0–L4 分层、工具恒定、I-CACHE-1 | **保留并重锚**：重锚到每个投影的稳定前缀 | CP2 | §6.5/§6.6；I-CACHE-3 单调用断言转历史 |
| VS-00K 求证式创作 | 最小 Base、Requested Observation、证据使用、AU-15 | **保留**：载体从 prompt 段迁移为 IR messages | CP2–CP4 | §3.4、§7 G2/G3；AU-15 验收保留 |
| VS-00H 系统身份 | 身份唯一真源、唯一注入点、system_identity_ref | **保留并重命名**：进入 IR `system.identity_ref` 投影 | CP2 | §6.1–6.3 |
| VS-02 / VS-02A / VS-04 / VS-06 | ToolRequest/Result 溯源、tentative artifact、adoption、replay | **保留**（引用不变） | CP2–CP4 | 本 pack §3.3/§3.5 |
| B26 判断协议工具/终态 | 单调用判断工具、capability、终态表 | **保留**工具与终态语义；**转换**调用载体 | CP3 | 首个消费者真实验收 |
| B39 CP1–CP4 | 求证式创作实施与验收 | **重锚**至 B71 CP3 首个消费者；历史证据只读 | CP3–CP4 | B39 完成状态不因本 pack 自动改变 |
| B01 来源列 | `origin_turn_ref`/`origin_frame_ref` 来源 | **转换**：映射到 IR provenance/source_refs；旧列迁移由 B01 原任务承接 | CP2 | B01 仍待迁移授权 |
| B43 统一裁决 producer | `MissingPolicy` 门序、统一 decision | **保留**：decision producer 不变；输入 frame 从 IR 派生 | CP2–CP3 | B43 裁决仍待作者终选（A/B/C/D） |
| B45 schema legacy 治理 | 现役/legacy schema、wire 兼容 | **保留**：IR v1 版本策略承接；legacy_adapter 有退役期限 | CP2–CP4 | §4 版本策略 |
| B27/B33 判断与纠错 | 判断协议、纠错 gate、wrong-route | **保留**：纠错改为 tool result 回流，不再 user/user | CP2–CP3 | 纠错语义对账 |
| giant prompt 组装（ContextAssembler / prompt builder） | 固定 packet/段落 + 动态事实 | **转换/退役**：Base 组装保留为 application_base；固定 packet 段落按 B39/AU15 迁移，不新增专用 packet | CP3–CP4 | §2 I-ART-9；B39 承接 |
| `normalize_messages/1` 丢 tool 字段 | 最低公分母字符串消息 | **退役** | CP2 | 投影矩阵取代 |

**旧 ADR 退役执行记录（ADR-0033 §7）**：本 pack 与映射冻结（2026-10-31）→ 作者复核通过（2026-10-31，B71 CP1 汇报后作者确认 A）→ ADR-0030/0031 已转 Superseded → design README、00c、contracts/ADR 索引与 B39/UA-01/VS-00I/VS-00K 已同步迁移注记 → CP2 起按新契约实现。旧实现与证据只读保留，不形成长期双轨。

## 9. 验收与证据分层

| 层 | 证据 | 不代签 |
|---|---|---|
| CP1 | 本 pack、迁移映射、六类黄金请求定义、场景预注册、链接/索引/静态扫描 | 不声称产品验证 |
| CP2 | IR struct/投影、adapter golden G1–G6、能力门槛/有限模式/拒绝路由单测、I-CACHE 重锚 | 局部测试不替代真实页面/模型 |
| CP3 | 首个真实创作 AgentRun：自然输入→只读求证→观察回流→tentative candidate→作者出口；预算/gate/trace/恢复 | 真实 Tauri 页面证据 + 真实请求/DB/trace |
| CP4 | 规划/修订/质量、压缩恢复、真实 Tauri 全链、真实模型行为、缓存/usage、replay/Why、全门禁 | 真实模型行为单列；I10 文学质量不由协议代签 |

真实 Tauri 验收由外部自动化驱动当前 WorkspaceChat；产品代码不新增验收感知逻辑；观察进入下一真实请求与 used refs 不越界必须由请求字节/持久 trace 证明，不能只看 JSON 结构。

## 10. enforcement_gaps（未实现/未验后果）

| 未实现/未验后果 | 承接与关闭证据 |
|---|---|
| IR struct、投影实现、能力门槛代码 | B71 CP2；adapter/golden 与单测 |
| 首个创作 AgentRun 原生多轮与观察回流 | B71 CP3；真实请求/页面/DB/trace |
| 压缩恢复、规划/修订/质量、replay/Why | B71 CP4；真实 Tauri + 实模 |
| ADR-0030/0031 Superseded 与索引/任务重锚 | CP1 复核通过后执行；不提前宣称 |
| giant prompt/`normalize_messages`/固定 packet 实际退役 | CP3–CP4 消费者迁移证据 |
| 三类 provider 的有限模式/拒绝路由反例 | CP2；缺能力 provider 的实测/声明 |

## 11. 版本与兼容策略

- IR v1 冻结后，CP2 实现必须按 major/minor 规则演进；additive 字段需同步 §6/§7/§8。
- legacy 输入（旧 prompt 组装）只允许经 `legacy_adapter` 进入 v1；adapter 必须在 CP4 前退役，不留长期双轨。**2026-11-04 R1：`RequestIR.from_legacy` 已删除，legacy 入口已退役（已提交并通过确定性门禁，2026-11-04/05）。**
- 历史 trace/replay/验收证据保留只读，不删除作者数据。2026-11-04 作者明确项目未发布、不要求旧版本兼容：现役消费者完成迁移后删除旧格式运行时适配与专属测试；旧证据不构成永久兼容要求。
- 未决：具体 schema 列名、trace 存储结构、provider capability 探测方式由 CP2 落地时冻结，本 pack 只冻结语义与投影规则。

## 12. 明确不在本 pack 冻结的内容

- 具体数据库 schema/列名、migration 方案、trace 表结构。
- 模型参数默认值、预算常数、缓存阈值。
- 工具全集与每个工具的最终 description 文案（由 run 角色目录在 CP2 冻结）。
- 外部 provider 能力探测协议细节；只冻结“必须显式有限模式或拒绝”的规则。
- 真实页面的具体场景脚本与截图证据（CP1 只做预注册，执行归 CP3/CP4）。

## 13. CP1 文档验收

- [x] ADR-0033 Accepted（作者选 A，2026-10-31）；旧 ADR 状态边界明确。
- [x] 本 pack 冻结术语/不变量/transcript/IR v1/投影矩阵/能力门槛/黄金请求/迁移映射。
- [x] 迁移映射逐条覆盖 ADR-0030/0031、UA-01、VS-00I、VS-00K、VS-00H、VS-02/02A/04/06、B26/B39/B01/B43/B45/B27/B33。
- [x] 场景与证据预注册写入 `artifacts/model-contracts/b71-cp1/scenario-preregistration.json`（真实 Tauri + 证据分层；执行归 CP3/CP4）。
- [x] `docs/design/contracts/README.md`、`tasks/slices/B71-provider-message-fidelity.md`、`tasks/NEXT.md`、`docs/project-ledger.md` 同步。
- [x] 复核通过（2026-10-31，作者确认 A）：ADR-0030/0031 已转 Superseded，索引/00c/契约包/任务同步；实现迁移归 B71 CP2–CP4。

## 14. 稳定层、动态 scope 与可恢复 transcript（2026-11-01，Accepted）

### 14.1 目标投影模型

每次 Provider 请求由三部分构成：

```text
初始请求快照（首次构造后不可重写）
  稳定 Base：产品宪法、run 角色、输出协议、工具 schema
  初始 scope：当前应用范围/来源/版本
  作者原话：独立 user 消息、原始字节与来源
追加式 transcript
  scope_update（版本化权限/预算/作品 revision/观察与恢复状态，含 source_refs/change_reason）
  user（新的作者 turn，原字节）/ assistant / tool / application_notice / checkpoint / author_exit
Request IR / Provider body（初始 Base + 追加事实的投影）
```

- 消息体本质上是**追加式运行 transcript**：初始 Base 后只追加新事实，旧消息不删、不改、不替换；最新 scope 决定后续执行视图，旧 scope 继续作为证据。
- 稳定层不得随 scope 更新被重写；scope_update 必须独立标识版本、来源与变更原因，不能重写任务规则或历史消息。
- `application_base` 不是每次重新生成的整段文本。当前 `refresh_prompt` 全量替换前缀只属于迁移实现，不是本 pack 接受的终态。
- `judgment_prompt_override` 曾是请求投影，不是 canonical transcript；首个判断消费者已移除该状态通道，canonical transcript 由持久 run 事实恢复。

### 14.2 新增不变量（Proposed）

| ID | 不变量 | 违反示例 |
|---|---|---|
| I-ART-13 | 同一 run 的初始 Base 与既有消息来源、顺序与字节稳定；scope 只能以新的 `scope_update` 消息追加，不得重写稳定层或旧消息 | 为更新预算而重发不同任务规则或替换旧 body |
| I-ART-14 | `scope_update` 必须准确反映当前权限、预算、作品 revision 和操作目录；最新 scope 决定执行视图，旧 scope 仅作证据，旧权限不得复活 | 为保持缓存继续显示已耗尽额度仍可用 |
| I-ART-15 | canonical transcript 可由持久 run 事实恢复并重建 Request IR；`judgment_prompt_override` 不得成为唯一恢复来源 | 进程重启后只能读取上一请求文本 |
| I-ART-16 | 动态更新与恢复不得改变执行授权边界；实际执行仍逐步经 Orchestrator/gate，replay 默认不调模型 | 用 scope 或旧 prompt 直接批准执行 |

### 14.3 G7/G8 黄金请求与实施顺序

- **G7 动态 scope 后**：前次 body 是后次 body 的严格前缀；新增内容仅为 `scope_update`、assistant/tool 或 checkpoint，预算关闭、撤权和作品 revision 更新正确，旧权限不复活。
- **G8 恢复后**：恢复所得 transcript 与恢复前语义等价、消息顺序与 call_id 关联保留、scope 为当前版本，replay 无 Provider 调用。

实施顺序：先修订本 pack 与 B71，再写 G7/G8 红测试，最后修改生产。CP3a 的机制证据只能证明原生回流可用，不能证明整段 Base 刷新是优秀终态；CP4 必须同时提交稳定前缀、动态更新与恢复证据。

### 14.4 CP3c 实现映射与边界（2026-11-01）

- `JudgmentProtocol` 在每次调用及纠错时只追加 assistant/validation/application_notice；`DialoguePlanningService` 只追加真实观察，二者共享同一 `AuthoringTranscript`，没有第二份 prompt 状态。`append_author_turn/3` 保证同一 turn 幂等，新 turn 保留字节并追加。
- 三类 Provider 投影共用 scope 文本和版本信息。工具调用 ID 在进入 transcript 前统一分配；原始参数与 Provider 私有推理引用可以经 checkpoint 恢复，但不成为作者事实或执行授权。
- 原生独立读取（B87 U1-B 前向裁决，见 VS-00M §2.2）：一个或多个 `judgment_decision.explore` 在同一响应中按原 call_id 有序、整组资格/预算原子准入；每次真实读取各产生一个 observation，与该 call_id 一一绑定。同一模型响应不虚构多次模型调用。其它控制操作仍单调用，读取组不得混入控制/执行/计划/提问。模型计划中的实际子读取沿现计划契约保留真实材料与覆盖，不预支未返回页资格。
- `AuthoringTranscript.checkpoint/1` / `restore/1` 形成版本化 JSON 边界。durable run 将其写入 LongRunTask checkpoint，进程消失后可离线恢复等价投影；没有 Provider 调用。旧 checkpoint 缺少 transcript 时不伪造历史事实。
- 当前证据只覆盖首个判断消费者的确定性 G7/G8 与离线恢复。**不代签** durable 自动重启执行、全写作 profile、真实模型语义、真实缓存收益或完整 CP4/CP5。

## 15. CP4a 创作与质量迁移方案（2026-11-01，Accepted）

### 15.1 同一 run 的能力切换

目标链路：`judgment_decision(execute)` → 创作 `scope_update` → assistant 原生 tentative-artifact tool_call → 应用校验/物化结果 → 质量 `scope_update` → assistant 原生 quality tool_call → 真实质量结果 → continuation。Provider body 只投影该序列；不得每次以新的 giant prompt 重新开始。

- `CreativeRequest` / `QualityEvaluationRequest` 携带前序 Request IR，而不是另传一份覆盖式 prompt。创作与评审工具定义只能以增加新定义的方式扩展，既有 schema 不改写；scope 决定当前允许的效果。
- canonical transcript 的工具目录是历史事实，不等于当前请求的授权目录。Provider 投影必须以 `tool_names` 选择当前阶段真实允许的工具：创作只开放 tentative-artifact、质量只开放 quality-findings、续行只开放续行契约；单工具阶段以同名 `tool_choice` 强制绑定。目录之外或未知工具名必须显式报错，不能静默重选历史工具。过滤只影响当次 body，不回写或删除 canonical 工具历史。
- 复用历史 transcript 进入续行时，scope 必须同时携带续行角色/输出契约、目标、偏离与观察；不能只过滤工具名而缺少阶段语义，否则模型可能继续上一阶段的 judgment_decision。创作/质量 scope 同样要显式声明角色与材料覆盖。
- 续行响应与后续创作发生在同一 AgentRun step 时，先进入该次执行快照，再由后续创作结果统一持久化；不得用事后 patch 覆盖新 transcript。等待作者等终局保留同一组 step meta，真实 Provider 调用只计一次，不叠加默认规划调用。
- creative/quality adapter 返回业务结果及内部 `request_ir + provider_result`。`TurnExecutionService` 是唯一的应用组装点：校验、生成 tentative artifact、质量结果与 canonical transcript 在此对齐，不能把原始响应直接暴露给作者 UI。
- writer/evaluator 的原生工具调用必须进入 transcript；旧 JSON 文本生成和 `user` 纠错属于迁移期显式有限模式，不是目标。原生校验失败回流 tool result，无工具响应的协议反馈使用 application_notice。
- `TurnExecutionService` 返回 TurnResult、DecisionTrace 和更新后的 canonical transcript，由 AgentRun flow 持久化并供续行/恢复使用。业务 gate、采纳边界、N-NARR 与 I1/I2/I3 不变。

### 15.2 验收

- G4 扩展：观察后 writer 与 evaluator 的请求保留前序 body；原生工具 schema 与调用参数一致，tentative artifact 不产生 canon 写入，质量结果不直接授权修订。
- 校验失败和真实模型错误均保留原始响应与有界反馈；不得以旧 JSON prompt 代替正常路径，不得复制两次 Provider 调用来兼取候选与 transcript。
- 真实 Tauri 创作页面证明 candidate、quality、request body 与持久 transcript 同源。真实模型行为、缓存收益、其它规划 profile 和显式压缩恢复仍归后续窗口/CP4b，不由 CP4a 代签。

## 16. CP4b 统一创作 profile、显式压缩与旧协议退役（2026-11-01，Accepted）

### 16.1 单一 canonical 会话边界

- **2026-11-08 ADR-0035 落地说明（判据不变）**：canonical authoring transcript 的作用域是**会话**（session）：同 session 跨 turn 连续运行历史是唯一上下文主体；AgentRun 是该历史中的执行段，不拥有独立于会话的上下文事实；新 run 不重置上下文，每轮请求由会话派生（窗口压力时以 checkpoint 投影替代更早历史）。

- `AgentRunFlows.AuthoringSession` 是 application 层唯一的会话读写边界：从 `stage_state.judgment_transcript` 派生 Request IR，合并成功结果，并在失败时保留可恢复状态。它不是第二控制环，不决定 gate、预算、计划、候选或采纳。
- `character_design`、`character_evolution`、`plot_outline`、`world_building`、`judgment_plan` 与正文 flow 必须携带同一个 run 和前序 Request IR；不得只接收三元组返回值后丢弃 transcript，也不得复制五套私有 prompt/session 实现。
- `AgentRunServer` 的错误结果允许携带应用状态，先合并 canonical transcript 和真实预算，再保持原有失败/停等语义。不能把失败改成成功，也不能因错误丢失后续恢复所需的模型响应和校验结果。
- `TurnExecutionService` 继续是业务结果与 transcript 的唯一组装点；作者只消费 author-safe TurnResult/UI 投影，内部 run/tool/call/ref 不得转写为作者文案。

### 16.2 显式压缩而非历史丢弃

- 压缩只能由 application 在明确边界调用，携带 `covers`、source_refs、versions、 omissions 和自然语言摘要。不得按消息数、字符数或 provider 私有句柄静默丢弃。
- canonical 消息永久追加保留。`checkpoint` 是独立压缩事件，Provider 投影按 `covers` 精确替代合法选定历史；闭合工具组、旧 Scope 与纯讨论的唯一有效规则见 §16.2.1。会话压缩计划从作者回合归属派生 `turn_range`，用于说明覆盖范围。仅有 `turn_range` 的 checkpoint 无法进入 canonical IR。禁止部分选择同一 assistant 的并行调用、重复覆盖、覆盖未知或未完成调用。稳定 Base、作者原话、当前 scope 和未覆盖消息保持原序。选中观察的 refs/version 必须与 checkpoint 一致，摘要不得冒充未读或已采纳事实。
- 三种 Provider 投影必须对同一 canonical checkpoint 给出一致语义；恢复后再次投影保持幂等，不重复插入 checkpoint。长会话的原始 artifact 字节、来源和真实版本仍由 canonical trace/refs 支撑，不依赖 provider 服务端历史。

- **2026-11-11 变更记录（判据不变，Frozen 下登记）**：本节「仅有 `turn_range` 的 checkpoint 无法进入 canonical IR」的判定由 B81 CP3/CP4 落地为 `RequestIR.Compaction.require_call_ids/1` 与三类投影的折叠校验（提交 `473e1339`）；依据是 ADR-0035 §Contract 影响的「补齐覆盖 turn 范围落地」授权，原文语义（显式压缩、原文不删不改、covers/refs/versions/omissions/summary 完整）不变。


### 16.2.1 R03 覆盖契约与纯讨论摘要（2026-11-15 工程裁决）

**当前签收边界（2026-11-18，作者明确：研发应用，不是测试模型能力）**：以下“真实模型跨轮义务验收”“实模语义后 PASS”及责任判断条款，当前签收对象明确为整理前后承重信息、来源性质与应用集成，不是保证模型所有后继判断正确。本条前向取代其过宽解释，不改历史实证。摘要遗漏重要范围/限制/真实承诺、错误附加权威或义务分类、原文不可回查或观察未进入后继请求，仍须按 R03 修复；只有原文字节正确不够，须独立审摘要的信息保真。材料完整正确后模型自行升级排序条件、误判交付或文学质量不足，单列模型质量观察与未知归因，不自动阻断 R03，亦不授权新建评审循环或不断补提示。

R03 PASS 必须有合法覆盖/来源/持久化/三 wire、真实摘要与后继请求、原文回查回流、取消与同源恢复、原生页面及适用门禁的实际证据；模型回答正确不能代替这些证据，回答错误也不能单独证明应用损坏。真实 run 的工具与观察闭环要求保留。3/10/20 及负例按应用责任核账，旧 FAIL/partial 与未执行保持；当前证据和缺口由 B87 §14.48 维护，不能仅据本修订宣布 PASS。

本节依据愿景 §2.1/§2.4 和作者本次「审核设计后实现、无历史兼容、不得改小目标」授权修订；实施/验收状态仅见 B87 §14。不是 R00 的历史批准，不由 Frozen/Accepted 标签代替目标审查。

**唯一覆盖结构。** 保留现役 `checkpoint` 块与 `covers`：`call_ids` 精确表示完整闭合工具组；`message_refs` 精确表示旧 Scope 或纯文本 assistant 消息。两个键均为必填数组，至少一类非空；未使用的一类显式写 `[]`，缺键拒绝，不以兼容分支或构造器补齐。`turn_range` 仍只作解释，不能作为删消息选择器。每项 message_ref 包含真实 `run_id/run_sequence/role/source_refs/versions`；坐标复用已有会话消息行，不造 UUID，不以数组下标、文本相同、scope_revision 或时间猜身份。同一坐标不可重复，来源与版本逐消息核对，不能合并不同版本后丢失早期来源。闭合工具组仍是现役支持的正常覆盖种类，不另建 v1/v2 压缩分支。

**身份与生命周期。** SessionHistory 在请求视图上临时传递真实消息坐标及 run 所有权/状态；IR 转回 transcript 时先去除本 run 的派生坐标，下次投影从未变的原序重建。外 run 的坐标只随同一步请求视图保留，并在剥离外 run 历史时一起去除；持久化不携带派生定位字段，原消息不回填。持久读取 owner 在同一事务内核消息/段/run 的作品、会话、工作区、格式、角色、连续序号与段 bounds。checkpoint 只追加到本 run；最终提交在原写事务内重新核对最新会话，未来/未知/错归属/错版本/重复/部分工具组覆盖拒绝，失败不推进内存或发布。没有合法覆盖，全部历史保留。

**保护集优先。** 所有作者原文、当前有效 Scope、当前工作回合、最近 K 项、未完成交换、真实未答问题及其它活动 run 的责任必须保留。最近 K 以全会话已闭合项计数，包括当前回合及活动外 run 的完整讨论/已闭合交换；先按完整时间序列计数，再判定可压缩资格，不能把受保护项从计数中剔除。并行工具组不可拆分，纯讨论消息各为一项，当前回合整体保护另行成立；协议返回成功、run completed 或模型「已完成」文字均不构成作者目标/承诺已满足的事实。无法证明已解除的责任继续保留。旧 Scope 只能在存在实际有效替代时被覆盖，不能靠旧快照恢复权限。早期纯讨论正文必须真的可以被合法替代，不能以只整理其 Scope 代签本项。

**当前回合是共同校验不变量。** 每个 checkpoint 仅以它之前的 canonical 历史为时点，按 checkpoint 所属 run 的最后一条真实作者消息确定当前工作回合；不能借 checkpoint 之后的新作者消息追溯授权。当来源属于该作者回合时，完整工具组、纯讨论与已被替代的 Scope 也一律保留，不因 run completed、最近 K=0 或当前尚无完整项而放开。首次作者消息之前的初始 Scope 归属于该 run 的首个作者回合；后续来源按同 run 最近在先作者归属，交错 run 不能互借作者位置。当前作者与被覆盖来源无法证明真实作者归属时失败关闭。规划器与 common 压缩校验消费同一作者位置事实；直接追加、恢复与三 wire 投影均不能绕过，最近 K 仍是规划策略，不代替此不变量。

**模型派生摘要（现役唯一 v3，§20.8.3）。** 以真实作者工作单元组织本次可整理材料，范围由现保护集、真实来源与实际资源决定。摘要操作沿现 RequestIR/Provider.Execution 单次合法执行，不另建运行或后台 Agent。完整输入按现 JSON 131072 UTF-8 字节边界与实际准备体容量/输出预留核定，不截断原文、不再以四条单独回复定批。输出只允许：

```json
{"version":"authoring-discussion-summary/v3","summary":"历史工作单元的连续性概括","entries":[{"source_index":0,"retained_fragment_indices":[0,1]}]}
```

精确选择仍按真实消息坐标及原字节：编号是完整原文行的有序唯一整数，保留 CRLF/LF/CR、空行及末行，不 trim、不 Unicode 归一、不拼造非相邻引文。每个选定源恰有一项，未知版本、额外字段、缺项、坏类型与越界拒绝。工作单元的作者输入及其余交互是上下文证据，不取得额外覆盖或来源准入；完整材料超预算时保留原件。摘要是历史派生材料，不是作者授权、作品事实或承诺闭合证明。真实语义保真另验。
**实际提供范围与责任解除分责（2026-11-18，R03）**：摘要必须忠实概括来源实际提供的材料种类、对象与讨论范围，并保留其限制；“曾给出某项比较/解释/示例”是历史材料描述，不等于作者要求全部满足、承诺闭合、采纳或执行授权。不得因防止虚报完成而抹掉来源实际已提供的部分，也不得仅凭原文自称“完成”认定各项已交付。现役 `summary` 描述实际覆盖，`retained_fragment_indices` 继续保留未闭合义务及其完整语境；不新建完成台账、义务状态或第二份正文。摘要目标字数是概括目标，不是删去关键范围/限制的授权，亦不要求把全部历史永久保留在请求中。


**保留信息不等于交付责任（2026-11-18，R03 批30独立语义复核）**：保留来源、限制、建议、未决选择与未知范围，是防止失真，不是将它们统一登记为欠账。判断仍欠交付前，须按真实原话及后续变更区分作者要求与模型自身承诺，并限定到当前有效范围；模型的真实承诺不能被抹去，也不能冒称作者明确要求。建议、可选实现手法、未采纳假设与范围外未核验信息可以继续作为讨论材料，但不因出现在摘要、保留片段或未决列表中就成为作者必须决策、模型必须补做或执行工具的责任。目标确有必要条件时，应区分该条件与实现它的某一种手法，不能将后者未经论证升级为唯一必需项；来源或必要性无法确认时如实限定结论，不另造责任。作者要求列出“仍未闭合的讨论事项”时，可以列出未决选择、待验证假设和范围边界，但应保持各自性质，不能统一错标为未交付或必须补做。信息保留、历史交付、作者选择与执行授权分别判断，不能以其中一项替代其它项。

该澄清复用现有来源角色、作者原文、summary/保留片段、source/locator及只读回查，不新增实体、字段、协议、完成台账或后台评审循环。现有“不强制重复排版”“按后续作者变化承接”等规则已经成立；批30读全原文后仍按格式挂账、重开已替换决定，属于模型执行与语义判断未达标，不因本段增加就获修复或机制保证。独立正反判据见 B87 §14.40；确定性接线与检索成功均不能代签正确责任判断。

**摘要消费的证据边界**：RequestIR.Projection 是 checkpoint 展示的唯一 owner，须明确摘要与保留片段不是穷尽清单，未提及不证明原文不存在，沿已有 source/locator 按需回查。后继对“已提供/未提供”的判断都受实际观察范围约束；针对被整理历史作缺项、从未交付等否定结论前，应通过既有 `session_message_read` 核对相关来源的足够原文及 coverage/omissions，不能从节选缺省推导欠项。未读、分页未覆盖或权限/预算不足时只能说明当前不能核实的具体范围，不能改记为未交付；已经有充分原文证据不机械重复读取。不强制扫描全会话来证明“从未”，应缩小结论到已核回合/材料范围，无法覆盖则保持未知。共同材料确实适用时认可其覆盖，不强制重复排版或固定表格格数；作者后续撤回/重开选择按真实顺序承接，不把先前选择抹成从未发生。共有语义规则由既有 AuthoringSemantics 消费，读取/分页/观察回流复用现役 owner，不加后台求证循环或关键词完成判定器。



**保留片段的中性展示契约**：现役 v3 投影用 `retained_source_fragments` 记录原字节，附真实 `source/locator`，不把片段类别解释成未履行义务。整体摘要与引用不是穷尽清单；不因未提及推断从未提供。原真实 Provider 响应、执行归属和 canonical 原件完整保留。原 v1/v2 历史协议和投影分支已退役，不再支持运行时解释；已有旧验收副本是真实历史证据，不因此取得当前兼容承诺。原 B87 §14.46 的语义反例继续有效。
checkpoint 的 `discussion` 只存 `response_text/response_sha256/provider_call_ref/provider_run_ref`：原始响应字节及真实执行归因；entries 从原文解析，不双存第二份摘要真源。SHA-256 对真实 UTF-8 响应计算，并由既有 ProviderOutput 的安全内容摘要持有同一 hash；实际 Provider 事实提交成功且身份/状态/hash匹配后，才允许 checkpoint 生效。恢复同样核验来源，不补造调用或猜相同长度。普通系统整理说明与模型讨论摘要分开，后者不能升格为 canon、观察、已执行结果或授权。

**已接收摘要的持久恢复（2026-11-17，实施前责任修订）。** 仅保存 hash 不能恢复尚未提交的摘要，日志不是恢复真源。沿既有 ProviderRun 执行归属增加唯一私有 `operation_checkpoint` JSON 列：准入事务冻结版本、原目标版本及精确计划（不复制 canonical 来源原文），终态事实事务将实际公开输出文本加入该载荷；ProviderOutput 继续只存安全摘要/hash。只有该事务成功才称本地已持久接收，失败或此前进程消失保持未知且不重发，不以一次内存接收冒充持久保证。该列不进入 Logger、owner_refs、metadata、activity、usage 或作者事件，普通字段投影不得更新它；不保存 reasoning/密钥。新增列用增量迁移保留真实作者数据，不恢复旧请求生产路径；下述严格历史读取只服务已经存在的不可改写内容与执行事实。

恢复是原响应的确定性提交，不是重新执行旧 bounded run。现役维护安全点先检查同作品/会话的待提交响应：本 run 或已经结束的旧 run 可作为执行来源，活动外 run、取消/暂停、方向版本已变者不得被接管；真实源坐标、冻结材料 digest、ProviderOutput hash、合法覆盖及当前保护集均重新核验，原计划不重新挑选来源，恢复不计第二次 Provider 调用且不消耗新模型预算；已合法启动的维护继续按真实进展恢复，普通低压业务请求不启动待恢复整理的选择，待提交原响应留在原权威 owner，后续实际维护触发时再核定。跨 run 应用时 checkpoint 归属当前提交 run、discussion 仍引用原 Provider 执行，两个身份不可混淆。checkpoint、作者事件和私有载荷清除在同一 immediate 事务内完成；任一失败全部回滚、保留待提交原响应；并发消费者由同一写事务和 canonical 覆盖校验裁决，成功后重复终态不能重新建立恢复载荷。canonical 成为唯一摘要正文所有者，来源执行资格始终不释放。已有完成事实却缺原文不得从日志补造，也不自动再调用模型。
恢复提交必须在同一写锁内、upsert 之前同时核实原执行 run 和接收 run 的已持久事实。旧接收快照不能覆盖已经提交的取消/暂停或新目标版本再自行证明可恢复；身份/目标版本必须与持久接收方一致，缺行不猜测可用。复用既有运行行、ProviderFactMerge 纯判据与 ProviderRunLog 事务，不新增锁或恢复状态。


**冻结请求协议与恢复版本（2026-12-06 前向裁决）**：现役准入、恢复和历史校验只接受 `provider-operation-checkpoint/v2` 完整键集及其 `discussion_protocol_version=authoring-discussion-summary/v3`；摘要原响应也只能是 v3。覆盖 digest 绑定本次真实工作单元、当前唯一协议及会话身份。旧 capsule / 旧摘要明确不支持，不当作无历史、空来源或可重新执行的资格。pending 先核冻结材料、身份及真实 ProviderOutput hash，再作输出校验；不从坏响应猜协议。对实际旧数据另按作者数据保护的一次性处置核定，不新建迁移兼容轨、不改原响应或释放原占用来源。
**确定性无效响应不占据恢复选择入口（2026-11-18，R03 责任修订）。** 持久收到响应不等于存在可提交摘要。恢复沿既有归属判据筛选候选（活动、失活不合资格或归属不可确定者不取得接管权）；对资格成立的候选，先核实冻结计划、真实来源与完整性、ProviderOutput hash，这些恢复事实缺失、冲突或读取未知仍失败关闭，不能据模型内容错误掩盖事实损坏。只有来源事实和原响应 hash 均已证实后，纯输出契约判定为无效的响应才不作为可提交候选，继续检查同会话其它合格原响应；没有合格候选时返回现役规划流程。原私有响应、调用事实、来源执行资格和未覆盖 canonical 原文全部保留，不清空、不修补、不重新调用，不把排除候选解释为整理成功或责任解除。不新增拒绝状态、恢复表或第二权威集；重复安全点从同一持久事实确定同一选择。合法响应的提交失败仍阻断并可按原事务重试，事实未知不得跳过。此项只解除不合格候选对独立工作的阻塞，不解决模型引文质量、不代签整理成功；后续来源表达审查和真实跨轮验收仍属 R03。

**唯一执行归属（2026-11-17 来源身份裁决）**。每份摘要来源最多取得一次执行资格。唯一所有者仍是既有 ProviderRun：在同一个 immediate 事务内核对实际 canonical 来源并提交 initialized 事实，提交成功才允许唯一 Provider dispatch 路径继续。来源身份只绑定 workspace/work/session 与真实 run_id/run_sequence，不包含模型正文、作者原文、source_index、摘要协议版本或其它可变内容；这些内容变化不能创造新来源。完整冻结讨论材料及协议版本由独立的 coverage_key 校验完整性，不受无关 Scope/工具覆盖影响。Summary 必须把来源核验作为 ProviderRunLog 的必需准入依赖：在同一事务内从 AuthoringSessionHistory 的现役读边界解析实际已完成外 run 的纯讨论，逐项比较坐标、角色、来源、版本、模型原文与对应作者原文；未持久、错绑、保护中或不一致均不取得资格。来源核验失败及归属竞争失败都在 dispatch 前返回，不能先调用再靠最终 checkpoint 查错。同会话/operation 已有来源归属，或本次执行身份已存在，均不能再次授予资格。普通阶段/最终结果写入只能更新已经准入的执行，其 operation、coverage_key、discussion_source_keys、真实 route/ref 与业务归属不可删除或改写；不能从普通事实入口创建另一份资格。不新建任务表、第二注册表或内存权威集。planner 的既有来源集合只是可处理材料的查询投影，不负责保证唯一性，也不证明该来源已经成功整理；已提交覆盖只由 canonical checkpoint 证明。原 §14.3 的“正文/协议进入来源指纹”实现决策由 B87 §14.7 记录替代，不做旧指纹兼容。 当前 discussion_source_keys 编码为 `authoring-session-source/v1:` 加固定顺序 `[workspace_id, work_id, session_id, run_id, run_sequence]` 的规范 JSON；已有记录缺少当前编码或来源集合损坏时，归属读取与准入均返回 unsupported 并保留原事实，不能视为空集合或生成新资格。来源作者回合必须由真实历史定位，不能以空原文补未知。 归属键必须解码为当前 scope 下的实际坐标，并与重新规范编码逐字相同；不接受其它空白/转义形式作为新身份，也不用内容 hash 代替消息身份。
**有界执行与取消。** 维护使用当前 run 明确传入的 Provider dependency、取消 token、TimeoutPolicy、实际日志及调用预算；不增加业务 step/replan。initialized 占用待定预算，不能宣称网络调用已发生；成功/失败/取消的真实调用均计费，Task DOWN 后从同次执行持久事实恢复计数；读取实际调用计费事实失败时显式报告 unknown 错误，保留已知预算与持久预留，沿既有 run 失败边界停等，不得推导为 0、猜作 1 或重新 dispatch。事实恢复可读后，后续作者新回合仍查询原来源执行资格，不另建状态或恢复框架。取消、崩溃、重启与来源重分组都不释放已授予资格；未知外部结果保留未知，不能通过再次发送来猜测或补全。暂停、取消或目标改变后迟到摘要不得提交，已接受的作者方向继续沿现役 run 状态机恢复。维护完成后推进业务执行，不靠记忆已尝试集合循环拦截。维护用途不会覆盖主会话的上下文压力测量。

**业务回应与运行事实。** 模型业务回应生成不等于 AgentRun 已终止；其后安全点仍可能执行维护。既有 AgentRunServer 结果事务是交付时运行事实的唯一所有者：先从当前真实 run 归一输入结果，再完成本次状态/预算/selection 裁决，以事务最终 run 的真实 status/phase/身份归一本次新增交付与新增事件载荷，沿同一持久化裁决提交后才发布。调用方提供的 settle 意图不能预测运行终态；不得重写历史事件或把后来终态倒写到先前业务回应。恢复读取继续投影实际持久 run，二次派生结果写入失败使整笔交付回滚。纯白名单投影归现役 AgentFinalizer，Server 和恢复消费者共用，不增加状态模型、事件或查询通道。前端只在真实终态后收起控制坞，保留真终态对迟到非终态的单调性；业务回应先交付且维护仍在途时，作者仍能使用既有终止动作。外部验收的完成判据必须同时核对同 run 的已交付业务结果和真实运行终态，不能由 TurnResult 预测值代签。

**原文按需可达。** 新增的唯一只读探索入口为 `session_message_read`，仍经 ExplorationService/既有 Observation 回流。会话与作品由可信 run 绑定；模型仅给 `run_id/run_sequence/offset` 等有界定位，不可指定其它 work/session。复用 AuthoringSessionLog 原消息，返回作者或模型可见文本的真实 grapheme 分页、完整原文 hash、格式/来源与 coverage/omissions，不返回私有推理/provider_state。来源引用为 `session_message:<run_id>:<run_sequence>`、当前消息格式版本 1；它证明读过历史文字，不证明其中陈述是 canon。作者端复用已有 Interaction 历史分页/精确回合定位；Why 摘要不是完整原文。

**投影与验收。** 三 wire 共用 Compaction 校验和投影；被覆盖正文只由已验证 checkpoint 替代，未覆盖原序/作者字节不变。真实整理事件区分工具交换、Scope、讨论数量，0 tool_call 的合法整理也必须可见。独立 3/10/20 轮场景覆盖原文、承诺、未答问题、交错 run、取消/坏版本/持久化失败/重复整理/重启与原文回查；期望来自预注册输入及独立持久事实，不从 projector/摘要反推。完整 R03 仅在机制、实模语义、原生页面和适用门禁均有实际证据后 PASS。

### 16.3 旧协议与 replay/Why

- creative/quality 只有一条原生 Request IR 主链。旧独立 JSON prompt、字符串纠错和重复实现删除；仅为历史调用保留的 `generate/evaluate` 兼容外观也在消费者迁移后删除（2026-11-04 作者确认，见 §19）。仍服务现役业务的调用先直接迁入统一入口，不能删功能来伪造退役。JSON 内容仅可作为显式有限模式的 Provider 响应解析，不再构造第二条请求协议。
- Replay/Why 从持久 DecisionTrace 与 canonical checkpoint 派生 author-safe 解释，不重新调用模型，不返回原始推理、私有 session 或内部工具标识。缺 trace/checkpoint 时必须报告真实不完整状态，不能伪造完整回放。
- CP4b-1 以其它创作 profile、统一失败恢复、显式压缩/恢复和旧协议退役为闭环，附真实 Tauri 创作页与全量门禁；CP4b-2 继续真实模型行为、缓存/usage 和剩余 replay/Why 证据，不能用确定性替身代签真实模型效果，也不缩小 CP4b 原验收范围。

### 16.4 实现落点（CP4b-1）

- `AuthoringSession.request_ir/1` 只从外层运行快照的 `stage_state.judgment_transcript` 派生 IR；不得把外层快照误当成内部 transcript。成功结果沿用 flow pipeline 合并，失败结果由 `AgentRunServer` 先合并 transcript 与实际预算，再执行原有失败语义。
- `AgentRunService.compact_transcript/2` 是显式压缩入口，只在没有执行中任务的安全点调用 `AuthoringSession.compact/2`。durable checkpoint 成功提交后才更新内存并报告成功，失败保留旧状态。`AuthoringTranscript.compact` 在同一入口追加含可选 discussion 证据的可恢复事件，`RequestIR.Compaction` 统一校验范围/证据并为三类 Provider 派生压缩视图；**显式压缩有两类入口：作者命令与会话安全点按上下文压力的自动维护（2026-11-04 §18 修订，见 §16.16）**，不覆盖原始消息，同一 checkpoint 重放幂等。
- `AuthoringReplay` 从按作品、会话和轮次定位的 DecisionTrace/durable checkpoint 生成作者历史说明。`TraceSummaryView` 只呈现自然语言摘要、省略说明与已有来源显示名；未知工具、审批、使命状态使用通用作者文案，不把 code、call_id、作品/章节 ref、Provider 私有状态或推理原文作为显示兜底。
- creative/quality 的旧 `generate/evaluate` 公开入口共享 `generate_with_session/evaluate_with_session` 的原生 Request IR 执行，不再建立独立 JSON 请求。响应中的 JSON 解析只能服务已标记的有限模式，不能恢复第二套提示协议。

### 16.5 CP4b 边界补全（2026-11-01）

- `Provider.NativeToolExchange` 统一 writer/evaluator 的单工具交换。响应包含多个或未授权工具时整体验证失败，每个原生 call 都保留并获得失败结果；不会挑第一个物化。重试最多一次，末次拒绝也闭合，应用只为仍待处理的成功调用追加业务校验结果。
- `RequestIR.Transcript` 校验工具调用和结果时序，canonical 可保存待处理响应，请求发出前必须全部闭合。生产请求由当前应用 owner 构造真实工具目录与 `tool_choice`，经 `RequestIR.Transcript.select_supply/1` 校验并物化实际供应窗口（2026-12-10：旧 prepare_request/2 二次选择入口已退役）；能力门只在 Gateway 按本次实际 route 派生并执行，IR 不携带构造侧 `capability_profile`，也不接受伪造能力声明绕过。JSON 有限模式必须由请求事先声明，不允许因响应缺少 tool call 而自动降级。具体路由模型的真实能力声明与验证仍为 CP4b 后续证据，不由 IR 内声明代签。
- `AuthoringReplay` 以真实父轮次或已持久步骤查找同作品/会话的 durable checkpoint，并核对 checkpoint 的运行归属；缺失、损坏或错绑使 ReplayReport 与 Why 一致为 `partial`。来源只有引用无显示名时不展示内部 ref，历史摘要不输出私有推理或内部协议标识。
- 失败 flow 沿同一 `AuthoringSession` 返回会话与真实执行计数；工具计数来自实际派发边界，前置任务校验失败为零。失败不能抹去 planner 已消耗预算，也不能用错误文案估算调用次数。
- 判断成功同样需要原生结果：非求证操作返回“协议有效、未授权执行”的 validation；只读求证由真实 observation 闭合。计划若内联读取，判断调用留到应用分流产生聚合观察，其余计划校验调用先闭合。非法多调用逐一返回失败，不能只关闭第一项。
- Provider HTTP 参数的原始 JSON 与解析值同时保留；Chat/Responses 回投保留参数原字节。只能表示对象的投影遇到不可解析原文时必须拒绝或显式有限模式，不可悄悄替换为 `{}`。路由模型先解析为单一配置快照，实际 HTTP body、ProviderRun 记录与超时使用同一结果。

### 16.6 独立计划与使命的同一会话边界

- **2026-11-08 ADR-0035 落地说明（判据不变）**：canonical 会话边界的作用域是**会话**（session）：同 session 跨 turn 连续运行历史是唯一上下文主体，AgentRun 是该历史中的执行段。独立计划/使命与判断仍写入**同一会话 canonical 历史**（消息以 `run_id` 归因到执行段）；「已有会话保留全部消息」在会话级成立；新阶段必须追加该角色完整规则、scope 与工具目录的规则不变。实施待 B81 CP1–CP6；未实现前不代签。
- 统一主 Agent 通过 SessionHistory 准备真实作者输入和作用范围。自动章摘要退出后，删除专用独立文本请求构造器。操作作用域及历史记录仍沿各自契约处理。
- 独立 draft/revise 与 chapter/planning mission 复用 `NativeToolExchange`；每次响应、原始参数、原生校验及实际调用数同源。计划的传输重试与结构纠正共享一次额度，使命保留既有“传输失败直接返回、结构错误最多纠正一次”语义；不得用重新拼接 user 文本的第二协议重试。
- 计划/使命的领域校验成功后，应用追加 passed validation（非执行授权、非采纳），成功与失败 meta 均携带更新的 canonical transcript 与实际 provider_call_count。预检未发请求为零，传输失败同样记真实调用。
- AgentRun 在执行后续 step **之前**将规划结果的会话放入同一快照；step 结果只在缺少更新会话时继承此前会话，禁止旧 planner meta 覆盖新 writer/mission 历史。终局、预算停止与失败亦须保存已发生的计划事实。
- 公开 prompt 构造辅助入口与实际生产调用必须使用同一 IR producer，不保留用于测试的 legacy prompt。原有计划目标、完成前缀、N-NARR、使命来源绑定与作者版优先规则不因迁移改变。
- 尚未迁移的独立创作/评审外观若缺 AgentRun，只可显式标为 `standalone_operation`（不提供 durable run 恢复），使用请求自身的操作会话标识，不把 source_turn_ref 伪装成 work_id。已有真实 run/IR 的生产路径不得走该模式；修订/确认消费者迁移时必须消除此未绑定入口，不能据此签 CP4/CP5 完成。**2026-11-04 R1 更新（已提交并通过确定性门禁，2026-11-04/05）**：章摘要 `ChapterSummaryGenerator`、设定盘点 `FactInventoryService`、工具结果叙述（`Planner.narrate_tool_result/3`）三个直接文本消费者已迁移到 canonical IR：经 `RequestIR.text_operation/1` 以真实操作 profile 与来源 refs 构造请求，材料作为 `application_base`，**不伪造 run/session 或作者消息**；adapter/Gateway 的 legacy prompt 分支已删除。三者仍非 AgentRun（无 durable run 恢复），`standalone_operation` 语义不变。

**原文登记的单操作寻源约束（2026-12-04，B87 R08 M18 CP1，作者选方案 B）。** 登记已有作者原文与创作新设定是不同的业务效果。直接单操作场景中，主 Agent 可在原有 `judgment_decision.explore` 上显式给出 `for_operation: "register_author_content"`，表达本次读取服务于当前作者的原文登记；普通查询/创作取材不提供此字段，不新增模型调用或确认阶段。只有当前真实 run/goal.version/source_ref、同源应用 Scope 与实际已闭合的该读调用/观察才能确立寻源约束；未提交、被拒的探索、其他 run/目标的标记或模型正文自报均不能确立。实际原文登记因缺少/冲突来源被拒时，同样保留已选择的登记操作，不允许纠错后转为新创作。应用沿 AuthorContentRegistration 纯规则 owner 从 canonical 事实派生当前 Scope.operation_materials.source_registration，限定该直接操作的真实可用工具与接收分支（只读探索、register_author_content、ask_author、reply、report_capability_gap）；不新建状态表/语义路由器/Agent，不修改作品数据或授权。普通回复/必要具体澄清仍可诚实结束，不能声称未完成的登记成功；真正作者改变 goal.version/source_ref 后按原目标更新机制重新判断。读过正文只提供真实正文来源，不因此取得历史作者消息资格；找到了相关正文而历史原话缺失，应指出实际内容、出处与来源边界，不擅自替换或扩写。源登记仍按 Q3C 逐字物化完整真实作者消息。此约束只保持主 Agent 已明确选择的直接登记操作，不声称机械证明首次自然语言理解正确，不为混合目标新设全局锁或额外确认；现有已接收计划不使用该直接操作寻源标记，独立登记与新创作的多义务编排另核真实消费者。源保持与请求资格按现 canonical/三 wire 共同投影；真实模型独立语义另验。暂不扩展正文片段物化能力或放宽冻结 M18。

**2026-12-09 B93 REV-03 原文实际供给替代旧寻源实现**：当前 register_author_content/v4 不复活上段旧 AuthorContentRegistration/judgment_decision 多阶段机制，具体唯一业务协议见 [UA-01 原文登记](UA-01-unified-agent-run-loop-contract-pack.md)。保留真实原文义务：实际 RequestIR 供应作者消息复用 MessageCoverage.author_source，明确历史消息回查使用真实完整连续页；同作同会话原作者提交字节二次核对，明确选择范围由应用复制并保存来源证据，旧无证登记不可继续执行，正常模型提炼不冒称原文；同一消息多段选择是明确作者登记能力，不自动解析正文或指令。原“仅完整消息物化”及旧实现锁定机制已被该当前契约替代，不为历史兼容保留并行实现。缺失原文时登记失败而非生成替代，普通讨论/明确新创作仍依真实目标处理；不声称完全验证模型意图，实际 provider 语义验收尚待完成。详 B93 REV-03。

### 16.7 修订结果校验、同一交换预算与作者动作边界

- 原生协议解析与应用修订范围校验属于同一次工具交换。`NativeToolExchange` 是该交换唯一反馈循环；先保存 assistant 原始响应，再校验原生调用集合和输出结构，最后执行应用提供的纯结果校验。任一校验失败都以原 call_id 追加 failed validation 和具体纠正依据，仍失败的末次响应也闭合。**2026-11-26 B91 CP0 目标修订**：旧「最多两次实际 Provider 调用」作为历史实现/验收策略保留，不再是目标契约。现 NativeToolExchange、AuthoringOperation 与 JudgmentProtocol 的硬截断须在 B91 CP1 同源迁移，依据 [UA-01 §6.1](UA-01-unified-agent-run-loop-contract-pack.md#61-b91-多轮多步与唯一资源账2026-11-26-作者确认方向cp0-实施契约) 的同一 run 授权、资源准入和真实进展继续；不新增外层嵌套重试，不因切换角色或续轮重置额度，不放宽原协议/范围校验。传输尝试与收到反馈后的新逻辑步分开，实际派发前入账，错误原件不改写，未知结果不补造工具回执。B91 CP1–CP3 尚未实现/验收，当前两次实现仍是事实，不以设计替代验证。
- 应用校验以内部调用选项传递：`AuthorizedToolExecutor → Toolbox → creative adapter → Real → NativeToolExchange`。应用只接收已归一的 ToolResult，返回 `:ok` 或包含 `reason_code/detail/message` 的失败事实；不得修改创作字节、执行 I/O 或授予采纳权限。回调、进程、函数不进入 ToolRequest.input、Request IR、RunEnvelope 或 checkpoint。agent 仅消费回调契约，不引用 application/domain 模块。
- 阶段输出契约与 companion 范围校验在交换内拒绝；只有所有校验通过的响应才返回应用组装 tentative artifact。ArtifactAssembler 成功/失败由 application 通过统一 AuthoringSession 结果边界闭合仍 pending 的当前调用；协议已经拒绝的调用不得重复闭合。成功、失败、前置拒绝返回同一会话形状与实际调用数，已有历史优先保留，零调用不能伪造模型响应。
- 对话修订继承当前作者输入所创建 run 的判断/观察与权限快照；同一修订中的纠错只追加原生结果，不重复作者 user 消息、不改写旧材料。质量发现卡片修订使用 Channel 已创建的新修订 run，保留源候选、finding refs、目标版本与新作者动作的 provenance，不创建嵌套 run，不继承源 run 权限。
- 工具确认必须单独迁移真实作者动作运行归属、幂等及持久结果链；采纳确认仍由 AdoptionWorkflow 管理。bounded 历史留存与 durable 恢复须分别验收，不能为了证据把实际 bounded 入口改成 durable。该持久化/确认后果仍属于 CP4b，不能由前两类修订接线代签。
- 运行 snapshot 与当前会话持久投影分属不同数据边界：前者提供 canonical 历史/运行态，后者决定当前只读状态、候选可用性和版本。禁止用 snapshot 的同名字段覆盖新读取的持久事实，查询失败也不得回退到旧投影继续派发。内部 `stage_state`/transcript/IR 只随 flow 结果返回运行时，不写入对作者返回或广播的 TurnResult。
- 每次模型实际消费的 scope、应用通知与 checkpoint 都是 canonical 历史的一部分，不能在 workflow 返回前过滤。JSON 数据的稳定表示由共享 producer/projection/restore 边界负责；consumer 不得先做 checkpoint 往返或预处理 fixture 掩盖恢复差异。fresh 内存会话与 JSON 恢复后的三类 Provider 投影须逐字相同，字符串正文、作者空白和已有 raw_arguments 原文保持不变。
- 有限兼容外观只能选择上下文或投影返回形状，不得复制执行、组装、trace 和校验管线。flow 返回本步的状态增量，由运行时合并；不得把执行开始时整份旧 snapshot 再写回覆盖期间更新。Provider 调用上限与实际消耗分开记录：`provider_call_budget` 表示该操作实际允许的上限，实际 Provider/工具次数来自 session 的 `execution_counts`，不得用实际次数回填预算或以预算冒充消耗。旧调用点的预算口径在 CP5 对账中须统一，不能漏项。
- **B91 CP1c 增量（2026-11-26）**：run-owned 的最终交付 `trace_summary.execution_counts` 不再采信 session 的请求次数。与根累计消费同一次读取 `ProviderRunLog` 物理事实，按实际生成结果的 AgentStep 投影 `provider_calls`（已消费物理尝试）、`provider_attempts`（全部有持久记录的物理尝试，含明确未派发）、`provider_reserved`（尚不能释放占用）、`model_steps`（实际已消费物理事实的不同 logical_step_ref；缺锚时保持未知）、`tool_calls`（已准入工具请求事实）。`execution_count_scope.kind=agent_step`、step_ref 明确统计范围。延后交付的工具结果按真实 tool_request_id 对应的 tool_admitted 事件归属生产步骤，不把末尾机械 finalize 的零调用覆盖真实消费；无该工具归属时按当前实际执行单位投影，不用旧 trace 预测。局部 exchange 的请求统计仅作本操作反馈/有限独立操作观察，不是 run-owned 物理消费权威；provider_call_budget 仍与实耗独立。未发布的阶段结果不能作为累计账。

**B87 统一 Agent 的计数展示裁决（2026-12-01）**：B91 CP1c 的 `trace_summary.execution_counts` / `execution_count_scope` 仍是产物实际执行步骤的物理事实，不改成整 run 累计、不用局部 exchange 覆盖。真实 U2-B 原生证据（同一 run 两次模型请求、一次读取与一次世界规则候选交付）暴露 Why 把最后一步 1 次称为“本轮实际调用模型”，实际持久 AgentRun 消费为 2。现 `TraceReplayService` 仅在真实持久 TurnResult 与 trace identity 核实后，经现 `AgentRunHistory.resolve` 获取该 work/session/turn 实际归属的 run，在 replay trace_summary 投影 `run_execution_counts` 的已记录 `consumed_budget.provider_calls/tool_calls`；只接受非负整数，缺失/错绑/多义不补零、不猜其它 run，不从前端、预算上限或局部计数求和。字段为只读回放投影，不新增账本、持久字段、运行状态或修改历史 TurnResult；同一 run 后续继续时表述为“该运行已记录累计”，不是旧作者轮次的消耗。回放保留原已持久交付步骤的计数与 scope，UI 明确区分累计、产物生成步骤及未标范围的操作记录；未获得累计事实不称“本轮”，已知 0 与未知严格区分。已有专业 profile 的局部统计不重复冒充累计。证据见 R08。

### 16.8 私有历史存储、提交与回查身份（CP4b 后续实施契约）

- **2026-11-08 ADR-0035 落地说明（判据不变；2026-11-12 复核）**：私有历史作用域按 ADR-0035 调整为**会话**——`authoring_session_messages`（会话消息流）+ `authoring_run_segments`（run 执行段头），`NovelPersistence.AuthoringSessionLog` 为唯一存储边界，`AgentRunLog.commit_snapshot/2` 单事务追加；`agent_runs.authoring_transcript` 私有列按未发布原则退役（零残留）。durable 执行 checkpoint v3 只存 `authoring_segment_ref`，引用同一事务提交的会话段；坏段/未知版本/身份错绑一律 fail-closed，不回退旧内嵌副本。本节其余事务/发布/回查身份判据不变；实施由 B81 CP1–CP6 承接（done，见 B81 §12）。
- bounded 与 durable 共用 `agent_runs.authoring_transcript` 私有 nullable JSON 列，保存现有 `authoring-transcript/v1` 完整 canonical checkpoint。未产生会话时为空；已存在的历史不得因不含新 transcript 的状态更新被清空。新写入必须校验完整不可变身份（run/work/workspace/session/parent turn）及旧消息的完整前缀；goal/profile 等可变 scope 不作为不可变身份。该列不进入 Domain AgentRun、公开 JSON Schema、TurnResult、事件或 HTTP DTO。
- durable 执行 checkpoint 升为 v3，只存 `authoring_transcript_ref`（run_id 与 transcript 格式版本），引用同一事务中保存的 run 私有历史，不再复制 canonical。旧 v2 内嵌历史仅允许只读兼容：必须通过身份和格式校验，缺少可验证身份时报告 partial，不能补造来源。新私有字段损坏或新引用错绑时不得回退到旧副本掩盖错误。保留完整原消息提供历史回查；此处不引入第二套按步骤历史台账。
- run、step、非流式事件及 durable checkpoint 使用同一持久化提交操作；问题/答复事务复用该操作。显式压缩对两种 run 都必须先提交再确认，任一写入失败则回滚且内存历史不推进。结果 Interaction/DecisionTrace 与本步运行事实也须处于同一结果提交边界，成功后才广播作者结果；实际 Provider 消耗和收到的历史在失败内存状态中保留，不能因为交付失败退回执行前计数。流式进度通知不冒充已提交的结果。
- 结果事务开始前，Provider/工具执行必须已经结束；事务内只做持久登记、状态投影与事实提交，不等待模型或作者。作者原文登记可能返回既有候选，状态投影和后续广播必须使用该持久化裁决后的结果。成功结果、失败结果、预算/范围停止和问题交付都复用同一 snapshot 构造与事务原则；step 记录不得异步逃出该边界。发布回调只能在事务返回成功后调用，发布失败不撤销已提交事实，也不重新执行模型。事务失败时终止本次交付，保留 live 的真实历史/消耗，仅发安全失败通知，不广播未提交的成功结果。取消晚到的成功或失败响应仍记录实际历史和消耗，但不重新发布候选。
- 按轮次回查首先使用同作品、同会话的已提交 assistant Interaction 中的真实 run 身份，并校验该记录绑定；不得按 parent turn 的“最新 run”推断。无此持久绑定的旧数据只能在唯一且有证据的 parent/step 匹配时回退；多义或错绑必须 partial。`turn_rev_*` 与 source turn 独立定位，不能把修订子运行覆盖到源结果。
- Interaction 的服务端 `content.agent_run_id` 与 TurnResult 中已有的 `agent_run.run_id` 必须一致；存在显式绑定而记录缺失、错作用域或互相冲突时，不走旧数据回退。Why、Provider activity 和会话重载摘要共用这一定位规则；活动列表不得把 child 的 Provider 费用汇总给 source，重载也不能把 TurnResult 中过期摘要当作最新运行事实。历史缺口可以保留已提交结果本身，但不补造运行状态。
- `workspace_id` 与 `work_id` 不得强制相等：现有 Channel 的 workspace 来源于 topic suffix，work 来自独立的作品解析，旧 `workspace:lobby` 也能绑定真实作品。运行查询按真实 work/session 隔离；workspace 必须非空，并与 canonical 保存的运行命名空间一致。Interaction 与 LongRunTask 表的历史 `workspace_id` 字段实际存 work_id，不能把其列名误当成运行的 Channel 命名空间。
- 有历史可回查不等于可恢复执行。bounded 失活后仍不重建运行；durable 离线恢复不启动 Provider，也不继承过期权限。作者 Why 仍仅显示安全摘要/省略说明/来源显示名；原始消息与 Provider 私有状态仅供内部投影与审计。
- 实施分步：先统一私有存储、引用与回查消费者，再收拢普通结果的跨表提交和广播顺序，最后由真实 Tauri 修订场景验证新 run、结果、历史与可见反馈的同源性。任何单步通过不替代后两步，也不签 B71 done。

### 16.9 逐调用执行引用与请求/响应证据

- `provider_call_ref` 是 Gateway 在实际调用前分配的项目执行引用，`provider_run_ref` 指向同一 ProviderRun；不得从 turn、时间、工具名、内容 hash 或重试序号推造。Gateway 在 adapter 执行的日志作用域内绑定这两个已有引用，完成、失败和异常退出后恢复原上下文；嵌套和并发调用不得串线。LLMLog 保存同次 request/response 及这两个引用，未经过执行边界的调用如实保持未绑定。
- **同请求材料引用事实（R03 修订，编码前）**：Gateway 将实际交给 adapter 的最终 `RequestIR.refs` 与本次调用身份在既有 LogContext 作用域中绑定；LLMLog 的现有 `request.refs` 保存 `base_refs / observation_refs / used_refs` 原值，并与同记录的真实原生 `request.body`、pcall/prun 一起审计。它是应用侧材料供应事实，不是新增 wire 参数或模型自报；不得混入 HTTP body、从 Scope.source_refs/旧会话累计引用/段头反推，也不新增第二日志或请求存储。作用域恢复、嵌套、并行和异常均保留原绑定，缺失保持未知。现役纯日志层只保存 plain map，不依赖业务结构体；真实读取与正文可见性仍需独立核对，记录 refs 本身不替代取证。
- 原生响应经 Result 回到 RequestIR 时，assistant 消息以可选内部元数据保存真实 `provider_call_ref/provider_run_ref`；JSON checkpoint/恢复保留这些引用。它们不进入 Provider message body、作者 TurnResult 或私有推理内容，不改变消息/参数原字节。旧历史没有引用时不得补造；已有消息仍不可重写。
- R08无工具响应拒收沿现顶层执行引用作有限扩展（VS-00M §6.4）：发布前真实拒收出口可在紧随该响应的application_notice上保存同一pcall/prun，内部validation_result无call_id且仅failed。它绑定已存在的真实响应，不代表新调用、原生工具或作者选择；三wire仅供应拒收事实，不投影内部执行引用。错绑/跨输入/重复回执拒绝，普通通知不推定失败，无响应的运输错误不造响应回执，历史原文与原件不重写。既有无作者应用任务按VS-00M §6.4绑定同运行的Base/Scope与真实响应，仅陈述原任务拒收，不伪造作者消息或来源；有作者的会话保持原来源要求。
- 三种身份分开：项目 `provider_call_ref`、原生工具 id、canonical `call_id`。重复原生 id 可在 IR 内分配唯一 canonical id，原 id 的既有映射仍保留；核验时先按项目执行引用定位同次响应，再按该响应内原生调用顺序/原 id/原始参数核对，不能把 canonical 后缀误当 Provider 原文。一次响应中的多工具调用共享同一执行引用，各自保留独立 canonical 调用身份。 2026-12-10：AuthoringAgent 使用完整 canonical source 已占用 call_id 与实际供应工具定义，复用 ToolCalls.blocks/3 一次构造；同一调用块用于执行、观察关联、持久化与后续回查，解析失败的原始参数保留，nil 不得冒充空对象。
- 现有 `Provider.tool_call` 的 `id` 是可选字段，不能在 verifier 中擅自升级成必填。Provider 未提供 id 时，IR 可为调用/结果图分配内部 call_id，但须以显式空的原 id 映射保留缺失来源；不得把该内部值声称为 Provider 原 id。关联依据为真实 pcall/prun 与同次响应内位置，名称、参数和原始字节仍逐项核对；记录“原生 id 未提供”的数量/状态。旧历史缺少这个来源标记时不得补造其含义。具体 HTTP 协议若要求原生 id，由相应 adapter 的协议契约校验，不用 fixture 形状推断实模能力。 **2026-12-10 现役边界**：三种现役 SSE wire 共同经 native_tool_group_error 拒绝缺失/非法身份与同响应重复原生 ID。跨响应重用 ID 由完整会话历史分配唯一 canonical ID。历史原 ID 来源（含显式 nil）继续原样读取；不为现役成功响应补造身份。未来有真实允许缺失 ID 的协议消费者再核其契约。
- `slice_verify` 仍只位于 test/support。它在真实 adapter 边界记录同次实际收到的请求和返回结果/错误，使用执行 ctx 的真实引用，明确为确定性 fixture 证据；不能把下一请求里的历史回显当成上一响应。每次调用只产生一条配对记录，直接 complete 无 ctx 时保持未绑定，所有正常/拒绝/失败分支共用同一记录路径。不得借此向生产 runtime 注册验收 provider 或增加场景感知逻辑。
- 传输失败没有模型响应，不新增 assistant/native call。它通过配对日志的错误事实与 ProviderRun 的实际执行引用关联 run；没有响应不能生成原生 id、usage 或成功字段。语义证据必须区分实际模型、实际 HTTP 替身和本地 fixture；时间顺序只可辅助定位，不能替代身份绑定。
- 首个消费者是新修订真实 Tauri 场景的 source/child 对账，并同时服务生产调用诊断和历史审计。必须覆盖同 parent 多 run、重复原生 id、协议纠错首轮与末轮、传输失败、日志作用域恢复、JSON 恢复与投影字节不变；未测或关联不足时报告 missing/ambiguous，不推断通过。
- 实现落点（2026-11-02，不改本节判据）：`NovelApplication.AgentRunHistory` 唯一解析 work/session/turn 的持久 run 身份；`AuthoringReplay`、`ProviderActivityService`、`WorkSessionService` 直接消费。scoped 批量读取在 `NovelPersistence.WorkSessionRepo.assistant_entries/3` 与 `NovelPersistence.AgentRunLog.list_by_ids/1`、`list_steps_by_run_ids/1`；不新增平行存储或 web 直查。

### 16.10 作者动作的原子受理与运行回执

- `author_action_receipts` 保存不可变的动作受理事实和原运行绑定；AgentRun 保存执行状态。不得用 receipt 中一次写入的 `running` 充当后续运行真相，也不新增与 AgentRun 并行的执行状态机。
- 触发新 run 的作者动作必须先原子提交 receipt、初始 run 和启动事件，随后才发布启动消息并执行 planner/Provider。事务由拥有运行的进程执行；不得在一个进程的数据库事务内等待另一个进程写入同一事务。提交失败、重复或冲突的候选运行均不能开始执行，也不能广播已启动。
- 幂等键仍使用既有作品/会话/源轮次/动作/客户端键。当前受理记录必须绑定完整动作语义（payload、target、behavior、candidate 等引用，不含每次重传重分配的 input_id），同键同语义返回原 receipt/run 或已提交业务结果，同键异语义明确冲突。2026-12-06 前向收敛：缺少当前受理版本的旧回执及不支持的版本只保留原始历史证据，不授权成功回放或重新执行；不补造摘要、不修改原记录。不维护 Channel 本地幂等账本、payload-only 重放或事后补写回执路径。
- 首次受理从当前作品/会话的持久 source Interaction 核验动作、目标、有效期与可用性，不把 socket 缓存或调用方传入的 source 当作授权真源；同次事务核验与提交。新 run 只消费自身 profile 的权限/预算，源 run 仅为来源。确认与拒绝同一确认行为的竞争还须原子消费该行为，不能只靠不同动作键分别去重。
- 回放新 receipt 时，按 receipt 的作用域与 run/source/action 身份读取当前 AgentRun 和已经提交的结果。`source_turn_ref` 始终指向源轮次；`turn_id` 只能指向已存在的子结果，尚无结果时省略，不能用源轮次冒充。缺失或错绑运行返回明确错误，不能回退为固定 running。受理后的 bounded 进程丢失沿用既有 runtime-lost 收口规则，不重放模型；离线历史恢复不等于自动继续执行。
- Channel 回执与前端均消费已有 AgentRun 状态投影及已提交 TurnResult，不根据“收到 run_id”合成 `running/executing/runtime_live=true`。动作来源用于锚定原卡片，子结果用于展示新候选，不能把子结果当作运行的 parent。跨作品/会话的迟到回执不得进入当前视图；修订受理不等于原候选被采纳或放弃。
- 动作回执公开 wire 形状在现有 foundation schema/codegen 中维护，包含 `received/action_status`、稳定 receipt/run/source 引用及可选 `agent_run_state/turn_results`；运行与 TurnResult 仍引用各自现有契约，不复制状态枚举或整套手写 TS 类型。前端沿既有运行态漂移降权、结果校验与 upsert/merge 边界处理；缺运行事实不猜成 live，明确身份冲突不能进入当前视图。公开回执不携带私有受理摘要或 canonical 历史。
- 质量发现修订和非采纳工具确认消费同一持久受理边界，保留确认时重新裁决与独立作者动作 run。确定性采纳、编辑采纳、放弃、方向选择和采纳确认由现有 AuthorActionCommit 在持久事务内提交业务效果、TurnResult、DecisionTrace 与严格 receipt；持久能力不可用时不模拟成功。2026-12-06 退役 Channel 的非持久化执行分支，不缩小 CP4b 的确认、拒绝零调用、source/child、持久化、Why 与真实页面验收范围。
- bounded 运行没有检查点执行恢复契约，异常退出不得用旧启动参数自动重建 owner；单个运行的失败不能消耗公共监督器的重启额度并连带终止其它运行。明确失活后沿既有持久 runtime-lost 边界关闭原 run，不新建 receipt、不重放 Provider。失活写入失败或运行记录消失必须明确失败，不能吞错误后返回旧 running；durable 的恢复能力仍须单独通过持久 checkpoint/历史/执行证据证明。

### 16.11 确认边界消费的行为快照保真

- `BehaviorState.snapshot/summary` 继续是既有 TurnResult/Interaction 行为快照的唯一生产者，不新增行为状态表或平行台账。新快照在原有兼容 `status` 外保留精确 `lifecycle_status`、`constraints` 与 `resolution`，使 JSON 往返不把 superseded/failed/resolving 等域事实折叠成其它状态或丢失解决引用及细节。
- `status` 仍使用既有 BehaviorStatus 集合和映射，active/history 的现有分流与动作策略不在此改动。精确域生命周期与兼容状态同时出现时必须一致；显式但非法/冲突的字段不能回退到旧 status，更不能默认恢复为 awaiting_author。
- 同时给出的 `resolution` 与兼容 `resolution_ref` 必须一致，显式空 resolution 不能同时声称非空解决引用；已知字段的 atom/string 双键冲突不能任选。身份仅以 trim 判全空，不裁剪合法原字节。
- 旧快照没有精确字段时按其既有、可识别的 status 读取；不补造过去丢失的 resolution 内容或精确终态，不改写旧记录。已有 resolution_ref 只作为原引用保留，不从名称、时间或前缀猜造完整事件。无法识别的边界数据不恢复为可提交的开放行为。
- 该步首先由现有 TurnResultBuilder/AdoptionWorkflow 消费；按 behavior_id 查询当前持久事实、同一行为的确认/拒绝原子竞争、新确认 run 与真实页面仍属后续完整闭环，不因快照往返通过而关闭。


### 16.12 Provider 执行事实的有序提交（2026-11-02）

- **2026-11-08 ADR-0035 落地说明（判据不变）**：transcript 持久化身份与恢复的作用域按 ADR-0035 调整为**会话**：会话 canonical 存储承载跨 turn 的消息序列与 run 归属，恢复时从会话存储读取本 run 的执行段；run 级私有 transcript 列按 ADR-0035 决策 9 退役。checkpoint 版本与引用语义由 B81 CP1 落地裁决；本节 run/event/output 单一事务、身份不可换绑与发布时序判据不变。实施待 B81 CP1–CP6；未实现前不代签。
- 同一 Provider 调用的事件与运行快照由其当前执行路径顺序提交；`ProviderActivityProjector` 不再为每个事件分派互不排序的后台写入任务，也不按 SQL Sandbox 与生产池切换正确性语义。应用只在该事实事务成功后向 stage sink 发布对应进展；失败不发布声称已提交的进展，保留实际模型结果，提供不含原始内容的持久失败诊断，不重发模型请求。
- `ProviderRunLog` 是 run/event/output 的唯一持久提交边界。晚到或重复事件仍按真实 event identity/sequence 收录；重复相同事实幂等，冲突事实拒绝，不能用到达时间或 updated_at 决定覆盖。既有同次调用的身份与归属不可换绑；已经提交的 completed/failed/cancelled 终态及输出不能被早期 running/chunk 快照回滚或清空。正常 initialized/running/cancel_requested 到终态的推进与取消事实必须保留，不把成功、失败、取消视为可互换终态。
- run、事件和输出在单一事务内一致提交，冲突或写入失败不得留下部分事实；无新后台队列、第二运行台账或生产验收开关。既有事件 sequence 是同调用内部顺序事实，不能替代跨调用的 pcall/prun 身份。
- 首个消费者是现有 ProviderActivityService 与 B71 原生 source/child 逐调用核验。必须有乱序终态保护、重复/冲突、身份隔离、发布时即能读到已提交事实及事务失败测试，并由新 Tauri 批次确认真实入口；旧失败批次不回写状态或重签。

### 16.13 当前行为的统一读取（确认迁移实施细化，2026-11-02）

- `Interaction.turn_result.behavior_state` 仍是行为事实来源。当前行为取同一作品、会话内按既有 transcript 顺序最后一份**明确携带**的行为快照；后续不携该字段的普通回复不表示行为已关闭。明确 `active: nil` 表示当前没有开放行为，不向前寻找旧 active。这两种含义来自现有 `TurnResultBuilder` 和 `BehaviorState.snapshot` 的真实生产契约。
- 纯领域投影负责区分字段缺席、明确空状态和活动状态，并复用 §16.11 的既有 codec；持久层负责精确作品/会话查询。模型 Base 的行为摘要及动作受理消费同一持久语义。Channel 重连只读取及转发实际会话结果；2026-12-06 退役专用于旧非持久化采纳分支的 current_turn_id/active_behavior 镜像与候选授权缓存查找，不改变作者可见结果和只读候选继续讨论。按 behavior_id 的受理仍须在事务中重新核验，不根据最后 assistant/turn 推导权限。
- 旧无 session 的上下文读取保留明确的只读兼容边界，不能用作新作者动作的权限回退。新代码不得将会话不匹配、读取失败或历史终态恢复成可提交行为。
- 本步不新增行为状态表，不回写历史 Interaction，不提前声称同一行为的竞争受理、确认新 run、父子运行交接或结果事务已实现。上述后果继续按 §16.10 在统一 AgentRun 中实现并独立验证。
- **实现纪律（2026-11-02 作者明确纠偏）**：新增校验或拦截前先追溯真实 producer、转换、持久化与 consumer，说明异常如何实际产生；源头不会产生的问题不增设拦截。优先修正源头数据结构、状态提交和单一所有权，内部消费已经确定的契约；不能因为人工构造的非法 map 或变异分数而持续叠加防御层。外部验收器保留真实证据身份、字节、时序与采集完整性判据，同时遵守一次解析、内部信任的边界。

### 16.14 非采纳工具确认的运行交接（CP4b 实施方案，2026-11-02）

- 当前真实来源是 `WorkspaceChannel → DialogueGateway.confirm_with_plan → TurnExecutionService` 的同步支路。它复用源 turn、把应用生成的“确认执行”当作者输入、不创建 AgentRun/ProviderRun，且确认后没有行为关闭事实。迁移应删除这条执行支路，确认和拒绝均消费统一作者动作受理；采纳确认继续归 AdoptionWorkflow。
- receipt 仍是不可变受理事实。在既有 receipt 增加可空 `behavior_ref` 与 work/session/behavior 的唯一约束，用同一事实表达“该行为已由哪个作者动作消费”，不新增状态表或执行状态机。原幂等键与完整语义摘要保留；相同动作回放原 receipt/run，相反动作竞争不能各自取得一次执行权。旧记录不回填已消费事实。
- 事务内读取同 work/session 的真实 source Interaction 和最后明确行为快照，使用既有动作契约核验一次。source plan、作者原文与来源从持久事实读取，不从 socket 缓存或按钮文案拼造。新 run 的 scope/budget 来自本次操作，不继承源运行的剩余授权。
- 同次提交 receipt、初始子 run/启动事件、作者决定的子 TurnResult/DecisionTrace 与行为关闭快照。确认行为在作者决定受理时即 resolved（只表示已回答），拒绝为 cancelled；不等待模型成功才关闭，也不把“已确认”当作 re-gate 或创作成功。任何提交失败均不发布成功、不开始 Provider。后续创作结果仍经过已有 AgentRun 结果事务。
- **写入所有权**：源运行仍在线时，由其 AgentRunServer 串行处理交接，在一个事务中完成自身收束与上述子运行受理；事务内不等待另一个进程写库。新子运行在提交后接管自己的执行状态，初始事件不重复生成。原运行 completed 只表示执行已交接，使用明确的 handoff 原因与后继引用，不产生 goal_satisfied 或虚构 artifact。离线源运行不重建旧模型执行；当前恢复入口只恢复历史，缺 owner 时由本次新运行的受理事务读取并收束非终态源记录，已有终态不改写。
- 交接或新 owner 启动中断时，沿既有 receipt/runtime-lost 事实诚实返回结果，不能自动重放已受理的 Provider。重复请求只回查同一 receipt/run。对源运行的交接不覆盖原 canonical 模型消息、调用计数、候选或已提交结果。
- 确认子 run 重新读取当前上下文并经过 Orchestrator；通过后调用已有 TurnExecutionService/AuthoringSession 主链，保留真实预算、pcall/prun、原生 writer/quality 交换及持久历史。新 IR 只引入有来源的作者原消息和本次应用范围/作者动作事实，不回放旧 assistant/tool 执行，不把确认按钮文案伪装成作者原话，也不添加固定作品知识 packet。
- 拒绝子 run 只处理作者决定，Provider/工具/canon 消耗为零。确认被当前 gate 阻止、工具失败和交付失败均有真实子结果与 trace，不只返回一个“已确认”ACK。Frontend 继续消费既有动作回执和运行事实，不猜运行状态。
- 首个验收消费者为当前 WorkspaceChannel 的真实非采纳确认入口：覆盖确认/拒绝、两 Channel 竞争与重传、持久写入失败、离线来源、源子身份、调用与字节、当前上下文 re-gate、恢复/Why 和原生页面；局部测试不关闭整项范围。

## 16.15 传输能力事实的落地细化（2026-11-03，CP4b 实施约束）

- **单一派生边界**：`NovelCommon.CapabilityProfile` 是能力事实唯一派生点（2026-11-07 作者裁决 A1 后由 `novel_agent` 下沉 `novel_common`；此前位置见 §17）；事实来源是 adapter 的 `capabilities/1` 与 `projection_target/1`（按实际 route/state 派生），provider descriptor 只提供配置/UI 属性；adapter 未声明一律视为不可证，禁止默认置 true。必备清单唯一来自 `RequestIR.required_capabilities/0`，不得复制。
- **实际路由单源（2026-11-04 源头重构）**：canonical IR 不查询 Gateway、不保存猜测的 target/capability_profile/provider_route。Gateway 根据本次 provider/model/purpose/route_hint 解析唯一配置快照，并据该 adapter/state 派生能力。adapter 消费同一 state 和完整 IR，直接投影自身原生协议；不经 Chat 形态转译，不再比较构造路由和执行路由。设置页能力查询只是诊断，不作为随后一次执行的授权事实。
- **有限模式必须覆盖缺失项**：`finite_mode` 只有其受限集合覆盖每一个 missing 能力时才放行；`standalone_operation` 等不声明覆盖集合的模式不能绕过门槛（§6.4「显式有限模式」的落地语义）。
- **流式工具调用无损**：SSE 响应中的原生 tool_calls 必须按 provider 协议累积（OpenAI `tool_calls[].index`；Anthropic `content_block_start(tool_use)` + `input_json_delta.partial_json`），保留 arguments 原始字节（`raw_arguments`）并复用非流式解析；带工具调用的流不得被误判为空响应。
- **Responses 传输**：wire 目标由 adapter 声明；`wire_api: :responses` 走真实 `POST /responses` 与 items/function_call/function_call_output/usage 解析。**2026-11-07 R2 更新**：Responses SSE 已实现（`stream: true`；事件累积 `response.output_text.delta` / `response.function_call_arguments.delta|done` / `response.output_item.added|done` / `response.completed|incomplete` / `response.failed|error`），该 wire 的能力声明翻正为 `streaming: true`；终止必须见到 `response.completed` 或 `response.incomplete`，截断流 fail-closed（不得把半截增量冒充完整响应）。能力门槛语义不变：adapter 未声明 streaming 时仍显式拒绝路由，不得静默降级。
- **作者安全**：能力拒绝文案只输出中文能力名；内部 capability atom 仅出现在 reason details/诊断，不进入作者文案。

## 16.16 显式压缩的产品触发（2026-11-03，2026-11-04 §18 修订）

- **产品触发入口（2026-11-04 二次修订，A 方案「作者零操作」对齐）**：唯一产品触发 = **安全点自动维护**（无执行中任务时按上下文压力阈值自动发起，理由与影响见 §18）。原「作者命令入口」（`WorkspaceChannel` 的 `agent_command: compact_transcript`）**在 A 方案下未产品化、已从 Channel 撤销**；`AgentRunService.compact_transcript/2` 保留为应用层 **internal 能力**（自动维护共用 `compact_and_commit`、测试与未来手动入口场景可复用），不提供作者可见命令通道。自动维护仍属显式压缩，必须满足：产生带 §16.2.1 唯一 covers、source_refs/versions/omissions/summary 及必要 discussion 来源的独立 checkpoint；不删除不改写原始消息（§16.2 不变）；成功后向作者可见面投影一条 author-safe 整理记录（真实数量与范围，不静默无形）；阈值只决定触发时机、不决定丢弃范围，且不得压缩未完成/未闭合交换、保留最近 K 项已完成交换（运行策略参数、不对作者暴露）；同批交换幂等；失败保留原文与已知状态；后续安全点仅可在既有来源资格核准后继续，已准入来源不得再次派发，计费事实未知按 §16.2.1 沿原 run 失败边界停等；作者原话/当前 scope/未覆盖消息保持原序；作者可见面不出现技术用量与 `checkpoint`/`compact` 内部词。
- **2026-11-15 R03 目标审查修订（替代 2026-11-08 的当前回合放宽表述）**：自动维护作用域仍为会话历史；跨 turn/run 的合法较早来源可按 §16.2.1 整理。原先将「保留当前作者回合」视为额外收紧的裁决退役：当前工作回合始终保留，并在每个 checkpoint 的历史时点由共同校验拒绝非法覆盖，不只依赖触发入口或规划器。
- **命令只表达意图**：public 入口收敛为 `compact_transcript(run_id)`；covers、source_refs、versions、保护集与省略说明由 application 的 `TranscriptCompaction` 从 canonical 事实确定性派生；纯讨论摘要按 §16.2.1 复用同一 run 的有界模型调用。调用方不能传入或伪造压缩内容，旧 tool-only/不调用模型的实现假设由 R03 同批退役。
- **持久与回执**：先经既有 durable checkpoint 提交边界持久化，成功后才推进内存并回报；回执只含作者可见的整理项数、摘要、省略说明与来源显示名，不含 call_id/ref 原值/版本/canonical 内容。无剩余交换时返回幂等 `nothing_to_compact`，不是错误。

## 16.17 验收分层与实现记录（2026-11-03）

- 机制层（确定性 adapter/投影/流式/压缩派生/确认交接测试）、页面层（真实 Tauri 外部自动化）、模型行为层（实模）必须分别报告；本节记录实现状态，不代签未执行的层级。
- 非采纳确认交接的验收覆盖：确认/拒绝、两 Channel 竞争与重传、持久写入失败不启动、离线与已终态 source、源子身份、作者字节与应用范围、当前上下文 re-gate、恢复/Why、拒绝零 Provider；证据见 `tasks/slices/B71-provider-message-fidelity.md` 的 CP4b 收口记录与 `artifacts/b71-resume/worker-confirmation-acceptance-report.md`。
- 显式压缩的前端入口存在真实设计缺口（UI 46 §9.7 冻结两槽位、Pencil 原型无对应帧、UI 47 无文案模板且禁作者界面出现 checkpoint 字样），在作者设计授权前不实现，不自行发明 UI。**任务登记（2026-11-08）**：无实现任务，作为待作者产品设计授权的显式未授权项登记（见 B81 §7.4）；ADR-0035 不改变此边界（当前唯一触发=安全点自动维护）。

## 17. 实施状态更新（2026-11-03）

§10 表格的当前状态（CP4b 确定性收口后；实模与页面级证据仍按分层单列）。**2026-11-04 R1 更新见表格末行。**

| 未实现/未验后果 | 当前状态 |
|---|---|
| IR struct、投影实现、能力门槛代码 | **已实现**（CP2；CP4b 补齐能力事实单一来源/身份比对/finite_mode 覆盖/作者安全拒绝文案）。**2026-11-04 R1 更新：执行侧双身份比对已删除，改为 Gateway 按本次实际 route 单次解析与派生（已提交并通过确定性门禁，2026-11-04/05）** |
| 首个创作 AgentRun 原生多轮与观察回流 | **确定性原生页面已通过**（CP3c/CP4a/callrefs-07/pending 系列）；**实模 CP3b 协议层机制 PASS + G1–G4 真实切片已覆盖**（见下一行），G5 由确定性批次请求字节覆盖、G6 未触发 |
| 压缩恢复、规划/修订/质量、replay/Why | 规划/修订/质量、离线 canonical 恢复与确定性页面已有证据；自动维护及其 UI 已实现；G6 实际压缩后请求未闭环。离线恢复不等于自动重启模型执行 |
| ADR-0030/0031 Superseded 与索引/任务重锚 | 已完成（CP1 复核后执行） |
| giant prompt/`normalize_messages`/固定 packet 实际退役 | 生产判断/创作/质量链已不使用 giant prompt 构造；`RequestIR.from_legacy` 迁移适配器已删除（§11 要求）；`normalize_messages/1` 保留为 provider wire 形状规范化，不是双轨 |
| 三类 provider 的有限模式/拒绝路由反例 | **已实现**（能力矩阵 + finite_mode 覆盖校验；2026-11-07 R2 后 Responses SSE 已具备，但「adapter 未声明 streaming 时拒绝路由」反例继续保留；单测覆盖） |
| Responses 投影的生产消费者 | **已实现（2026-11-04 R1，已提交并通过确定性门禁）**：Responses adapter 直接消费 `RequestIR.Projection.ResponsesAPI` 投影，不再从 chat 形状转换，IR 投影目标不再由默认 route 决定。SSE 仍开放（见下一行） |
| Responses 流式 SSE | **已实现（2026-11-07 R2，确定性机制层）**：`stream: true` + Responses decoder（文本增量、工具参数增量→call_id/raw_arguments 归一、usage completed、failed/error 失败、截断 fail-closed）；能力声明翻正 `streaming: true`；旧「Responses SSE 未实现时拒绝」反例迁移为「adapter 未声明 streaming 时拒绝」。**未代签**：真实模型 Responses 流事件顺序/usage 与真实页面流式预览 |
| purpose/model 级能力差异 | **已实现（2026-11-04 R1，已提交并通过确定性门禁）**：canonical IR 不携带构造侧 target/capability_profile/provider_route；Gateway 按本次 provider/model/purpose/route_hint 解析唯一配置快照并派生能力；三类 adapter 直接投影原生协议。已删除 `to_provider_prompt/2`、构造/执行双身份比对与 Chat 中间层。剩余验证：真实 route/原生 body 回归、I-CACHE 独立输入、R1 后全量门禁 |
| 实模 CP3b/CP4b-2（真实模型行为/缓存/usage） | **CP3b 协议层机制 PASS**（2026-11-03 cp4b-live-03-cp3b：L1–L10 全 true、真实模型创作链、usage 9/9、strata 卸载核验；L11 Why 未观察如实记 null）；**G1–G5 切片已覆盖**（G1–G4 来自实模批次 03 的 9 条真实请求字节离线分析：追加式前缀全通过、G1 结构/G2 唯一 call_id 绑定/G3 failed validation 回流/G4 tentative artifact 工具；G5 来自 pending-08 确定性批次 followup 新 turn 请求字节：resolved_adoptions 携带 ACCEPTED/DISCARDED 真实处置数据，按数据形态判定不误报规则文本）；**未代签** G6（压缩未触发）、完整 G1–G6 语义、I10 与作者行为覆盖（B70/B72 另列） |
| 作者行为覆盖（B70/B72 资产接入的实模批次） | **接入已实现 + pilot 已执行**：冻结 cases 选择器 + oracles HO1–HO6 + behavior 驱动（判据加固 B1–B18）；B11 seed 补齐 S1/S3 的 memory/chapter_plans（pending 无 API 构造，S3 差异如实登记）。**pilot #1（01c2，C-F1-003 holdout 零写）clean PASS**（真实模型正确进度事实、零写、state_checks 与 states.yml S1 逐项一致）；**pilot #2（#6，C-F3-002 保存请求）真实模型执行失败**（3 调用 0 工具 0 候选，产品 fail-closed，verdict violation——真实模型能力限制，不重跑/不调判据）；B1 effect echo 档位 A 已合入（append 已 echo，真实批次未触发验证）。**未代签完整 G1–G6/I10；未 done** |
| §16.14 工具确认/拒绝原生页面 | **双路径原生 clean PASS**（2026-11-03：`cp4b-confirmation-01i-confirm` C1–C11 全过、`cp4b-confirmation-02c-reject` C1–C11 全过；含 Why 真打开 delta=0、重复不可触发且 delta=0、恢复可见+restart delta=0、运行态清理实测；此前 01–02b 失败均为驱动/判据缺陷，只读保留不用于 PASS）。作者可见 code 泄漏（displayName）另行修复 |
| G6 压缩后 / CP4b-2 usage·缓存 | 投影/恢复机制已测试；安全点自动维护已启用（`06a296bb`），前端整理记录已接线，Pencil 两帧 Draft。**真实压缩后的后续请求未取证**。实模 03 的 usage/缓存仅作观察，不作为压缩或质量通过证明 |
| 作者可见 displayName 机制（2026-11-04，作者要求「分析后重构机制彻底解决」） | **P0+P1 完成并在真实页面验证**：SSOT `docs/design/schemas/author_visible/display_names.json`（13 domains）+ 双端 codegen（同 source_hash、`--check` 漂移校验、生成期未登记 code 失败）+ `AuthorVisible.Presenter/Registry` 唯一出口 + 前端 branded/literal union + 共享全类别扫描器（无收窄开关、无手写 token 列表双轨）+ AX 通用断言。P1-AX `01k2`/`02e2` clean PASS：真实 AX 全类别扫描 **hits=[]、internal_terms_zh_hits=[]**（12 文件），六中文术语与 `Stub/slice_verify/prose_writing/[stub]/request_ir` 零命中。净删除：5 张前端映射表 + 1 函数 + 4 copy 表 + 6 处手写 token 列表 + 迁移期开关（合计净 −112 行以上）。**未闭环**：低优先 a11y 重复读（`推理 推理`）与 driver 证据文本 `会话 0` 拼接（扫描器已不误报） |
| 压缩自动维护 AX（§16.16） | **未闭环，纠正原失败归因**：smoke6 首次 ask_author 参数失败后已自行纠正，smoke6/7 回答后的 judgment 均 passed，随后失败源为应用 `pending_artifact_invalid/incomplete_scope`；smoke8 两次调用均 passed，第三次响应未采完时 harness 结束。更早回合完整交换按 canonical blocks 重算为 2/1/1，仍不足 K=4；不能由此断言模型无法构造。原始证据与独立复核见 B71 末节「A3b 失败归因纠正」 |
| CP5 收口与全量静态扫描 | **主体完成**：B71 状态行/恢复指引/NEXT、§17 状态表、ADR-0033、§26、三处索引与事实台账已对齐（2026-11-03）；全量静态扫描 20 passed/1 failed（既有 gitleaks 5 项，touched=0、blocking=0）。最终收口随剩余项（§16.14 页面、行为覆盖、压缩前端、CP4b-2）完成后再补一次 |
| **有限模式持久事实（2026-11-06 作者裁决 D）** | **已实现（待提交/门禁）**：`ProviderRun.metadata.finite_mode` + `provider_runs.finite_mode_name` 可空列（迁移 `20261106000001`）+ 验收读侧 `finite_modes` 报告；`DecisionTrace` 不扩展、事件层暂缓（理由见 §6.4 落点）。PASS 必要条件未启用，旧证据不回溯 |
| **system 规则/版本落地（2026-11-06 裁决 A）** | **已实现（已提交并通过确定性门禁）**：`RequestIR.system_envelope/1` 支持 `instructions`/`constitution_version`/`output_protocol_version`；投影 `system_text/1` 渲染身份 + 版本行 + 规则；判断/使命/计划/创作/评审与三个文本消费者把角色规则/输出协议移入 system，`application_base` 只留应用数据声明；`AuthoringTranscript` 持久化 run 级规则与版本字段。真实模型行为（规则位置对遵循度的影响）未做对照实验，不代签 |
| **R1 请求边界与原生输入迁移（2026-11-04）** | **已实现（R1，已提交并通过确定性门禁）**：`RequestIR.prepare_request/2` 选本次工具与 tool_choice；Gateway 按实际 route 单次解析并派生能力；Chat/Anthropic/Responses 三类 adapter 直接消费原生投影；测试替身移出生产注册表；初始快照按 §19.2 构造。**剩余未闭环**：R1 独立验证与 R1 后全量门禁/I1–I3、真实 route/原生 body 回归、I-CACHE 独立输入、Responses SSE（R2）、G6/真实页面/实模、CP5。三个直接文本消费者已完成 IR 迁移（见 §16.6/§19.1）。**2026-11-04/05 确定性门禁已通过**：后端全量 3085/0、credo no issues、xref 无环、arch 通过、I1 4/4、I2 3 pairs/0 violations、I3 3/3、N-NARR、I-CACHE 4/4、前端 486 tests；未代签真实模型/真实页面/Responses SSE/G6/CP5 |
| **2026-11-08 审核轮：clean 度、门禁真实性与契约执行边界修复** | **已实现（本轮提交）**：① 门禁真实性——`SSEStream.Result` 逐字重复 `materialize/1`（95 行）使干净编译 `--warnings-as-errors` 失败；增量编译跳过该文件造成 2026-11-07「mix check EXIT=0」假绿，已如实更正并把 `mix check` 首步改为强制全量编译；② 契约——`standalone_operation` 运行恢复受限不再写入传输有限模式持久事实（`IR.projection.finite_mode`/`ProviderRun.metadata.finite_mode`）；Chat 流式请求声明 `stream_options.include_usage`（OpenAI 官方语义，usage 才能回收）；Provider behaviour 收敛为唯一 `execute/5` 执行入口（删除 `complete/4` callback 与不可达 final-only 兜底）；删除无消费者 Gateway 诊断 API/`AdapterExecution.non_stream_timeout/2`/`TimeoutPolicy.local?/profile`/`CapabilityProfile.complete?/1`/测试专用 `AuthoringTranscript.append_checkpoint/6`；③ 架构——私有历史 checkpoint v2/unversioned/legacy 只读链退役（未发布原则；未知版本诚实拒绝）；error3 增量与 flow state 形状按 runtime 契约收紧（flow state canonical=`stage_state.judgment_transcript`；error3 第三元素=stage_state 增量顶层键），删除跨形状兼容读取与不一致兜底；前端生产代码与作者可见名不再认知测试替身（统一 fallback「当前模型服务」，代码生成双端同步）；`AuthorProseStream` 正确解码 `\uXXXX`；`ResponsesDecoder` 参数累积键与 item 身份同源；④ 测试资产——R2 预览 verifier 改真实 turn_result/流式增量判据并补负例、system 规则/版本测试、重编号采纳账面重算回归；⑤ 按作者要求测试/验收入口统一运行时前置（`scripts/lib/test_env.sh`）。**未代签**：真实模型行为、实模 usage 回收、真实页面证据与 I10 |
| **依赖图下沉与测试 helper 迁移（2026-11-06 裁决 4 C；2026-11-07 作者 A1 定稿）** | **已实现（已提交并通过确定性门禁）**：`RequestIR`/`Tools`/`SystemEnvelope`/`Compaction`/`Operation`/`SystemIdentity`/`Projection`（+`ChatCompletions`/`AnthropicMessages`/`ResponsesAPI`）/`CapabilityProfile` 全部下沉 `novel_common`（`NovelCommon.*`；A1 按原计划恢复统一归属，执行边界只保留实际路由选择、传输发送与运行时监督）；`RequestIR.rejection_message/1` 回迁 canonical IR；`novel_test` 去 `novel_agent` 依赖并承载 `NovelTest.TestRequestIR`/`TestProviderPrompt`；`arch_check` 新增 common/test 边界与跨 app test-support 白名单。wire 与持久化字节未改变；实模、页面与 CP5 不代签 |
| **会话级 canonical 上下文（ADR-0035，2026-11-08 作者批准；2026-11-11 复核完成）** | **CP1–CP6 全部完成**（B81 done，分项见 B81 §7，实模页面/门禁证据见 B81 §12）：canonical 作用域=会话（跨 turn）、run 为执行段；`authoring_session_messages` + `authoring_run_segments` 两表，`NovelPersistence.AuthoringSessionLog` 为唯一存储边界，`AgentRunLog.commit_snapshot/2` 单事务追加（`mode: :immediate`）；恢复/回查/durable 段引用为 `authoring_segment_ref`；run 级 `agent_runs.authoring_transcript` 列已按未发布原则退役且零残留；格式版本 `authoring-session-message/v1` / `authoring-run-segment/v1`。CP2 请求派生、CP3 压缩/自动维护、CP4 投影与审计回查、CP5 真实页面+G6、CP6 旧材料退役均已实现；G6 证据见 B81 §12；G2/G3/G5 与 Responses/Anthropic 实模归 B82；CP5 最终收口与 I10 归 B71/原验收任务。实现目标映射见 B81 §7.4，CP1 实施设计见 B81 §8.1。 |

## 18. 变更记录（Accepted，2026-11-04）：显式压缩的自动维护触发（提案 2026-11-03）

> 状态：**Accepted（2026-11-04，作者批准）**。作者于 2026-11-03 拍板方案 A（无感自动整理 +
> 行内可展开细条）并同意提交评审；2026-11-04 作者回复「按 A 推进」正式批准。本记录已按
> 18.3 新条款替换 §16.4 / §16.16 原文（见上两节），本 pack 的 Frozen 状态与其余条款保持
> 不变。**自动触发的工程启用仍待实现收口**：当前 `ContextPressure`/`plan_maintenance` 已就绪
> 但无生产消费者，前端行内细条已接线；启用自动触发需要完成 AX 场景验收与最终门禁。

> **历史记录的阅读边界（2026-11-15）**：§18.1–18.5 保留 2026-11-03/04 的提案与评审语境，上述阶段性“待启用”也不表示当前实现状态。R03 现役覆盖、当前回合保护、每源执行资格及计费未知的失败边界以 §16.2.1 为准；产品触发以 §16.16 为准，实施与证据状态只在 B87 §14 维护。旧文本的“后续安全点重试”不授权已准入摘要来源再次 dispatch。

### 18.1 提案摘要

将现行「显式压缩只能由作者动作触发、无隐式触发器」修订为：显式压缩可有两类显式入口——
① 作者显式请求；② 应用在**安全点**按可配置的**上下文压力阈值**自动发起**上下文维护**。
自动维护仍是显式压缩（完整 `covers`/证据/省略/摘要的独立 checkpoint 事件），
**不是**按消息数/字符数静默丢弃历史；作者原话、当前 scope 与原始消息永久保留并可回查。

### 18.2 原条款

§16.4（`AgentRunService.compact_transcript/2` 段，原文摘录）：
> `AgentRunService.compact_transcript/2` 是显式压缩入口，只在没有执行中任务的安全点调用
> `AuthoringSession.compact/2`。durable checkpoint 成功提交后才更新内存并报告成功，失败
> 保留旧状态。…**无隐式触发器**，不覆盖原始消息，同一 checkpoint 重放幂等。

§16.16 第 1 条（原文）：
> **触发者是作者**：显式压缩由作者动作经真实入口触发（`WorkspaceChannel` 的
> `agent_command: compact_transcript`），只在无执行中任务的安全点受理；不按消息数/字符数/
> 上下文规模自动触发，不引入隐式压缩触发器。

### 18.3 历史评审替换文本（2026-11-03/04）

> 显式压缩可由两类显式入口发起：① 作者显式请求；② 应用在**安全点**（无执行中任务）按
> 可配置的上下文压力阈值自动发起**上下文维护**。自动维护必须：
> a) 仍产生带 `covers.call_ids`、`source_refs`、`versions`、`omissions`、`summary` 的独立
>    checkpoint 事件；
> b) 不删除、不改写任何原始消息（§16.2 原文保留条款不变）；
> c) 成功提交后向作者可见面投影一条 author-safe 整理记录（真实数量与范围说明），不得
>    静默无形；
> d) 阈值只决定**触发时机**，不决定丢弃范围，且不得压缩未完成或未闭合交换；应保留最近
>    K 项已完成交换（K 为运行策略参数，不对作者暴露）；
> e) 同一批交换幂等（重放不重复插入 checkpoint 或整理记录）；
> f) 失败保留旧状态、不影响作者继续创作，并可在后续安全点重试；失败不产生作者可见错误；
> g) 作者原话、当前 scope、未覆盖消息保持原序；
> h) 作者可见面不得出现技术用量（token/百分比/窗口）、`checkpoint`/`compact` 等内部词。

### 18.4 理由

**产品与作者要求**（2026-11-03 作者明确指示）：作者原话「从真实作者出发，不让作者产生
认知负担、使用负担」「不做缝合怪」。作者长任务中最怕三件事：a) 上下文爆了导致能力下降/
失败；b) 创作记录丢失；c) 被要求管理技术细节。方案 A 让作者零操作、只保留一行可展开的
事实细条（「较早的 N 项创作过程已整理」），同时用「原始记录仍然保留，不会被删除或改写」
消解恐惧 b。方案 B（自动但主界面零反馈）无法让作者在「模型忘掉早期细节」时归因；
方案 C（提示+一键）每次提示都制造一次决策负担，与作者指示直接冲突。

**业界证据**（产品参考，非契约依据）：
- Claude API 官方压缩能力含阈值压缩、后台压缩、保留最近轮次（`platform.claude.com/docs/zh-CN/build-with-claude/compaction` 及其子页）。
- Claude Code 官方上下文窗口文档与自动压缩行为（`code.claude.com/docs/zh-CN/context-window`）。
- GitHub Copilot 官方上下文管理（自动管理上下文，用户可查看引用）。
- 开发者向的百分比/命令（Cursor、Claude Code `/context`）不适合网文作者，未纳入本设计。

**安全边界**：
- 自动维护不改变 §16.2 的实体承诺：checkpoint 显式、范围/证据/摘要完整、原文不删不改、
  作者可回查；
- 「不得静默」由 c) 落实：作者可见面必须出现整理记录（行内细条 + 可展开面板），
  因此「自动」不等于「隐式/不可见」；
- 阈值只决定时机，不能成为「按规模丢弃」的借口（d)）；
- 未完成/未闭合交换不得压缩（d)），与 §16.2「禁止覆盖未完成调用」一致。

### 18.5 影响面

| 维度 | 影响 |
|---|---|
| 触发语义 | 从「仅作者命令」扩展为「作者命令 + 安全点自动维护」；安全点 = step 完成后无执行中任务 / 进入 `awaiting_author` 前 / durable 恢复后 |
| 幂等 | 同一批交换重放不重复插入 checkpoint/整理记录；多次整理在作者可见面合并计数 |
| 失败 | 原提案主张静默保留并在下一安全点重试；R03 现役按 §16.2.1 保留原文、已知预算与持久资格，已准入源不重发。计费事实未知沿既有 run 失败边界停等，不再承诺无条件静默继续。 |
| 作者可回查 | 原提案使用 Why `authoring_history`；R03 现役的「查看完整记录」按 §16.2.1 导航到既有 Interaction 历史的真实来源回合，Why 解释不能替代原文。 |
| 原文 | canonical 原消息永久保留，作者可见消息流不变（§16.2 不变） |
| 压缩策略 | 从「全部未覆盖完整交换」改为「保留最近 K 项 + 整理更早的已完成交换」（K 可配置、作者不可见） |
| 工程 | 需新增：保守模型窗口配置（不向作者展示）、真实 `ProviderRun.usage.input_tokens` 压力信号、安全点触发器、`checkpoint_created` author-safe 事件在 `:compaction` 提交边界持久化、前端行内细条与展开面板、Pencil 帧（已 Draft 落地）、ExUnit/前端门禁与 AX 场景 |
| 验收分层 | 机制层/页面层/模型行为层分别报告（§16.17 不变）；G6 压缩后真实请求证据在实现后补 |

### 18.6 替代方案与不选理由

- **方案 C（上下文健康度提示 + 一键整理）**：保留作者控制权，但每次提示产生一次判断与
  操作负担，且要求作者理解「上下文很长」这一技术判断；与作者「不让作者产生负担」直接
  冲突。仅在作者未来明确要求「手动控制」时整体替换方案 A，不作为叠加选项（叠加即缝合）。
- **方案 B（自动整理但主界面零反馈）**：操作负担同样为零，但作者无法在「模型忘记早期
  细节」时归因，且外部 AX 无法观察整理是否发生；不满足「可回查 + 可验收」。
- **菜单/快捷键入口**：主界面零新增但把发现成本留给作者（问题发生才发现没操作），
  不解决认知负担。

### 18.7 评审与落地状态

- **2026-11-04 已按本提案替换 §16.4/§16.16 原文**（见上两节），Frozen 状态不变；§11 版本
  记录、§17 状态表、B71 任务文档、UI 46 §9.9、UI 47 §7.9 已同步。
- **实现进度（2026-11-04）**：后端基础设施已提交（`ContextPressure` 只读压力派生、`plan_maintenance/2`
  保留最近 K 项、`checkpoint_created` author-safe 事件同边界持久化；**自动触发未激活、无生产消费者**）；
  前端行内细条 + 展开面板 + copy 文案 + Why 入口已接线并过前端门禁；Pencil 两帧已 Draft。
- **剩余**：安全点自动触发启用（需 AX 8 场景验收 + 最终门禁）、Pencil PNG 导出（环境限制待补）、
  G6 压缩后真实请求证据。
- 证据索引：
  - 设计与业界对比：`artifacts/b71-resume/compaction-ux-design-v2.md`（方案 A/B/C、业界证据、
    Pencil/46/47/AX/负担评估与 §4.7 提案原文）。
  - 文档落地：`docs/design/ui/46-state-and-feedback.md` §9.9、`docs/design/ui/47-ui-copy-guidelines.md` §7.9。
  - 原型：`docs/design/ui/novel-studio.pen` 的 `46§9.9-transcript-compaction-inline`（`fjkkm`）与
    `46§9.9-transcript-compaction-expanded`（`AYpEe`），登记于
    `docs/design/ui/traceability/screen-to-doc-map.md`（Draft；PNG 待有 Pencil 环境补导出）。
  - 接口对齐（阶段 5 准备）：`artifacts/b71-resume/compaction-stage5-interface-alignment.md`
    （`checkpoint_created` 事件 → activity 投影 → 前端细条的端到端核对）。
  - 后端现状与作者命令入口：`artifacts/b71-resume/worker-compaction-consumer-report.md`。

## 19. 未发布阶段的源头重构（2026-11-04，作者确认）

- 不为历史实现保留兼容分支；现役消费者迁移、职责重置与退役删除按可验证单元完成。既有历史证据继续只读保留，不改写为新实现证据。
- Request IR 是运行事实的 provider-neutral 投影输入；实际路由选择、能力事实与 wire 投影归同一执行边界。构造时猜默认路由、执行时再校验两套事实的做法退役。
- 运行循环依赖统一模型调用结果与事件，供应商请求形态与私有回放材料归适配边界。此职责划分参考 [OpenAI Agents SDK Model interface](https://openai.github.io/openai-agents-python/ref/models/interface/) 和 [Model/provider boundaries](https://github.com/openai/openai-agents-python/blob/main/.agents/references/model-provider-boundaries.md)，具体 canonical、作者主权与证据绑定仍以本项目契约为准。
- Responses 原生 items 与流式协议直接投影/解析，不以 Chat 消息为内部上限。外部协议解析一次；内部已建立的状态不加重复兜底。不能丢弃原始参数或 Provider 私有回放材料来换取请求通过。
- 本节是职责与退役规则。**2026-11-04 R1 已按 §19.1 实现（已提交并通过确定性门禁，2026-11-04/05）**：`prepare_request/2`、Gateway 实际路由单能力门、三投影原生消费、测试替身移出生产注册表；`to_provider_prompt/2`、`RequestIR.from_legacy`、构造/执行双身份比对已删除。Responses SSE（R2）、真实原生页面与实模验收仍未完成，不得据 R1 实现标 CP4b/CP5 done。

- **2026-11-06/2026-11-07 裁决 4 C 实施记录（A1 定稿）**：canonical Request IR 契约族（数据结构/校验/构造/工具视图/压缩/身份事实/三类 wire 投影/能力事实派生）迁 `novel_common`，属跨 app 纯契约；`novel_agent` 执行边界消费这些契约，负责实际路由选择、传输发送与运行时监督。本节「实际路由选择、能力事实与 wire 投影归同一执行边界」中的实现归属按 2026-11-07 作者裁决 A1 调整为：能力事实与 wire 投影的**纯函数实现**归 `novel_common`，执行边界保留其**使用与传输**。生产请求字节、ProviderRun 持久字段、作者可见面均无变化；`rejection_message/1` 归位 canonical IR（`NovelCommon.RequestIR`）。

### 19.1 R1 请求边界与迁移顺序

- `RequestIR.Transcript.select_supply/1` 校验交换闭合并选出实际供应的消息。应用在原有权限内依据这些消息收窄工具，计量、传输和执行复用本次实际声明。历史不被本次选择覆盖，应用不负责选择供应商。
- Gateway 对实际路由执行能力门；IR 的 finite_mode 是明确限制声明，不能携带伪造 capability_profile 绕过真实能力。能力不足的错误沿既有 ProviderRun/Event/Output 返回，禁止新增构造侧/执行侧双重身份校验。
- 各 adapter 直接消费 IR 的原生 projector；产品身份与角色规则由投影形成稳定 system 前缀，不把普通 wire message 插进 canonical messages。**2026-11-06 裁决 A 已落地**：run 角色规则/输出协议进入 `IR.system.instructions`（判断/使命/计划/创作/评审与三文本消费者），`application_base` 只声明应用材料职责；因此 system 前缀 = 身份 + 版本 + 规则。DeepSeek 既有私有状态仍仅按真实 provider/model 回放；原始工具参数保持原字节。Responses SSE 和其私有输出块由 R2 承接，不在 R1 中假报具备。
- R1 首步迁移判断、使命、计划、writer、evaluator 与测试替身，删除旧 `to_provider_prompt` Chat 中间层及只服务该中间层的公开 helper（2026-11-04 已完成，已提交并通过确定性门禁）。现有章摘要、设定盘点等直接文本调用仍按真实消费者分别迁移；不得为了让它们符合 AgentRun envelope 而伪造 run/session 或作者消息。此分步只降低实施风险，不缩小 CP4b/CP5。
- **三个文本消费者已迁移（2026-11-04 R1，已提交并通过确定性门禁）**：设定盘点 `FactInventoryService`、章摘要 `ChapterSummaryGenerator`、工具结果叙述 `Planner.narrate_tool_result/3` 经 `RequestIR.text_operation/1` 构造 canonical IR（真实操作 profile + 材料作为 `application_base` + 来源 refs），不伪造 run/session 或作者消息；四个 adapter 与 Gateway 的 legacy prompt 子句、`Provider.normalize_messages/2`、`SystemIdentity.inject/1`、`put_openai_tools/2` 已删除。三者仍非 AgentRun，`standalone_operation` 语义不变。

### 19.3 R2 同一流式生命周期（2026-11-07，确定性机制层）

- **单一生命周期骨架**：`NovelAgent.Provider.SSEStream` 统一三 wire 的取消（token 取消即 halt 并物化 cancelled，不伪造成功）、最长 wire 静默窗口（有数据即续命）、显式配置的总时长兜底、SSE 帧分割/JSON 失败标记、ProviderEvent chunk 与作者叙事增量、终止物化与错误分类。Chat/Anthropic/Responses 只提供 decoder，不再各自复制传输生命周期。
- **正常终结的必要事实（2026-11-18，B87 R03 来源完整性）**：HTTP 2xx/连接结束只证明传输返回；文本增量、完整 JSON 工具参数、usage 或 choice 级 `finish_reason` 都不能单独证明整条流已正常结束。Chat 由完整 SSE 帧中的 `[DONE]`，Anthropic 由 `message_stop`，Responses 继续由 `response.completed/incomplete` 确认各自终结；其它 wire 的结束标记不得替代。SSE framing 将 `[DONE]` 作为无正文的协议事实交给既有 decoder，不复制生命周期、不合成终结帧。EOF 时未封闭的 SSE 帧不得补成事件。缺终结或显式错误必须沿既有 error 路径结束：已收到的预览/调用身份保留，不生成成功 ProviderOutput、可执行工具结果或已完成交付，不自动重发；完整终结也不代签内容语义或作者目标完成。协议依据沿 VS-00M §12，并核对 WHATWG SSE parsing/interpreting 的 EOF 不派发未封闭事件规则。
- **2026-11-27 B87 R08/S3 原生结束事实技术细化（IR02）**：既有 decoder 从实际原生事件保留 `termination={wire,event,reason,completion}`，Chat 附实际 choice index/finish_reason 观察列表；event/reason 未观察为 nil，completion 为 complete/incomplete/unknown/failed，表达供应商内容结束事实，不替代 ProviderRun/Output 的传输执行状态或作者目标。Chat [DONE] 加 stop/tool_calls、Anthropic message_stop 加 end_turn/stop_sequence/tool_use、Responses completed 为原生 complete；length/content_filter、max_tokens/pause_turn/refusal/context_window 上限、Responses incomplete 保留对应不完整原因，不按内容猜测。缺必要终止事件仍按既有 parse/error；已观察 reason 不补终止标记。正常结束但缺或未知原因不宣称 complete。现 Result 透传同次 termination，沿既有 ProviderOutput.content、终态 event、日志 resp_body 与持久 content_summary 保真投影，不新表/状态机/HTTP 字段；失败/取消仍保持原状态及已观察事实。部分真实响应保留，不凭本事实层改签业务成功或一律销毁正文；完整对象/工具接收、作者部分交付与 goal_satisfied 的资格继续由现业务合同及 K05/K06 纵向核定。历史缺字段不补造。本次原件与反例见 B87 §108。
- **2026-11-27 B87 R08/S3 原生调用组完整性（IR03/04）**：原三 wire decoder 逐项保留实际调用，统一 Provider 参数解析（坏 JSON/非对象不补空对象）；Chat 以 choice/index 归组，Anthropic 保留实际 input/分片，Responses 不拿 item id 代 call_id。缺真实身份/名称、非法对象参数或已知内容截断且含工具组，不从组中删掉失败成员再发成功 Result，沿现失败出口保存结构性错误与实际日志原参数；不给无资格组工具派发/伪造回执。合法组的原 native schema/业务拒收反馈保持；可原样表达的坏参数拒收反馈与不同 wire 表达约束须按 §16.5/§51.2 继续核定，本窗口不代签。现 AgentNarrativeSource.verify_tool_call 消费实际 ProviderOutput，原调用身份、原 raw 参数字节（若有）及解析对象同源；canonical ID 重映射不允许重写原参数。无新表、第二协议或 prompt 分支。原 §51.2 provider-neutral 内部缺 ID 语义不变。证据和剩余边界见 B87 §109。
- **2026-11-27 B87 R08/S3 可表达坏参数的原生反馈（§110 前向细化 §109）**：正常终态且实际调用身份/name 完整时，Chat/Responses 原生字符串参数可无损表达非法 JSON；保留原字节和 nil 解析事实，不补空对象，不把 wire 成功当业务成功。canonical raw 与对应解析值一致；现 NativeToolExchange 和 Judgment 共同在业务解析前拒收非法组，按真实调用身份反馈失败并复用当前 owner 的实际额度及不进展裁决。Anthropic 不可表达的对象、缺原身份/参数及已知截断组仍明确失败，不伪造回执；独立传输重试遵守明确 retryable=false。文本专用消费者不得将含原生工具组响应当正文成功。详 B87 §110，外部实模仍待矩阵。
- **流状态与外部消费分责（2026-11-18，B87 R03）**：SSE accumulator 只解析、累积并按序分配事件，不在状态更新闭包内运行任意 event_sink。既有 HTTP on_data 回调取得本次新事件后同步投递，再核取消/显式deadline；EOF flush 复用同一边界。保持原传输背压、initial→chunks→terminal 顺序与每事件恰一次投递，不新增异步队列/发布任务/重放路径，不扩大或隐藏失败。sink 返回前不能声称取消已抢占；返回后取消/deadline必须阻止继续读取及假成功。外部消费耗时不能由状态容器默认5秒RPC期限误判为provider_internal，也不能靠简单增大该期限掩盖职责错误。原协议终结、真实wire静默和配置deadline规则不变；任意执行异常不得遗留本次accumulator。
- **静默传输取消（2026-11-18，B87 R03）**：作者取消不是等待下一字节才检查的请求。现役 HTTP.post_event_stream 是唯一网络生命周期 owner，须在连接/首 header 前、首正文前及中途无数据时响应现有 CancellationToken；不靠轮询、伪 chunk、供应商心跳、缩短 receive_timeout 或外部代理超时唤醒。SSEStream 仍唯一分配/发布事件并经原 Result/ProviderRunLog 物化 cancelled，来源执行资格不释放、不重发，保留已收到的原始事实；断开本地传输不证明远端推理停止。26批首正文后静默取消延迟至外部30秒上限的失败证据不改签。
  - 存在性与边界：复用 HTTP、CancellationToken、SSEStream 三个现役模块，不新增 provider、后台服务、轮询器或事件发布队列。HTTP 为每次请求拥有唯一 linked/monitored transport Task，继续原同步 Req/Finch、JSON/headers/error分类、retry:false、连接/静默参数。直接使用 Req into:self 在返回句柄前仍阻塞 status/headers，且 Finch async 无逐块确认，不满足全部取消阶段和原背压，故不采用。现役依赖 Req.Finch 默认 protocols=[:http1]，HTTP 仅设置 connect timeout，项目无协议/自定义 Finch 覆盖；三 wire 是模型协议而非 HTTP2 声明。本步不新增协议限制或降级，只证明现役 HTTP1/TLS-HTTP1；未来开启 HTTP2 必须另证池内 request 的显式取消句柄，不能把杀同步调用方当作 H2 reset。
  - 单块握手：transport worker 只进行网络 IO；每次真实 data 以本请求唯一 ref 和 worker 身份交给原 HTTP caller，等待 caller 同步 on_data/sink 返回 cont/halt 后才继续读取。最多一个在途 data，不缓存发布队列、不在 worker 执行 sink。caller 等网络时可响应 token 通知并仅终止该 transport Task；sink 运行期间不异步杀 caller，sink 返回后先复核 token/原显式 deadline 再放行，保持原事实顺序、每事件恰一次与不可假报抢占边界。
  - Token 沿原模块增加原子 subscribe/unsubscribe，由现有状态进程维护一次通知与 caller monitor；原 cancel/snapshot/reason API 保持。取消状态先提交再发送带本次订阅 ref 的通知，已取消订阅立即返回，不启动 HTTP；取消和派发并发时在启动放行前复核。注销、owner DOWN、已发送取消后清理 monitor/登记，token不接管网络资源。
  - HTTP 所有出口含 callback异常/owner退出/正常完成均收敛本 Task与订阅；worker内部异常转真实错误，不由链接杀死SSE caller、不伪报取消。只选择性接收本 Task/ref/订阅消息，不吞其它业务消息。HTTP返回前确认worker退出并清理本ref迟到消息；正常EOF与取消竞态以原token在归还结果前的复核为准，终态仍由既有SSE Result唯一决定，不把网络错误冒充成功。receive_timeout仍只按wire静默计时，原显式deadline规则不放宽。已取消退出时不再 flush/publish 尚未消费的 SSE buffer；保留原已投递前缀及诊断，正常EOF才沿原flush边界。仅本 owned transport Task 使用立即shutdown并等待其退出，不能默认再等5秒；真实对端close须独立证明，进程已死本身不代签传输释放。现有显式deadline在静默中仅chunk/EOF检查的缺口未因本步取消修复而获通过，本步不擅自改deadline配置/计时。
  - 七问：Contract为本节同一流式生命周期；Invariant为无新wire时也能取消且不破坏同步sink/唯一终态；Boundary仅上述现役Provider层与后端测试，Application/UI/代理不改；Consumer为三wire共用SSEStream；Proof为真实本地HTTP首header前、首chunk前、中途静默取消（不再发字节/关服务/等timeout），另核sink阻塞、已取消不dispatch、重复/并发取消、正常EOF竞态、worker/owner异常、订阅与socket/消息无泄漏；Acceptance仍为冻结C8原生链，局部绿灯不代签、旧26不重跑；Exploration不适用，不改变作品知识或模型请求内容。
- **取消执行的同次请求审计（2026-11-18，B87 R03 批28缺口）**：真实取消不能删除已发生请求的原 body、同次 provider_run/provider_call 双ID和已观察用量。批28已接收正文且迅速取消，但 Result 取消分支跳过既有 LLMLog，完整请求审计为0；该失败证据不补写、不由外部代理副本替代。取消仍是 cancelled，不是完成响应或可用摘要。
  - 事实与权限：HTTP worker 通过启动放行及 token 复核、进入既有 Req 调用边界时产生唯一「本地传输尝试」通知，不宣称字节已送达供应商、更不宣称计费完成。subscribe/start gate 前取消没有该事实，不生成 attempt 日志。header前已尝试但无响应仍须审计原请求，HTTP状态/usage维持未知；已接收真实chunk是额外响应证据，不能成为唯一审计前置。线性化点是worker复核token后进入本地Req尝试并发出唯一通知，不是caller收到通知或初始化。取消与尝试通知交错时先停止并等待同worker的已知监视退出屏障，利用同sender信号顺序收取该worker在退出前已产生的本次事实，不能以无屏障的零超时猜测消息已齐，不因先收到取消消息丢弃真实attempt，也不重发。
  - 单一owner：SSE caller继续唯一运行log_fn并读取原LogContext（双ID/请求refs），不能移到不继承进程字典的worker。HTTP只通知本次attempt，不写业务日志或新状态台账。SSE的prepared初始事件不能提前冒充request_dispatched；在真实attempt事实到达时沿原ProviderEvent序列恰一次发布该phase。现役TranscriptCompactionSummary预算/恢复仍消费同一phase，initialized预留与实际尝试计数分离，不建立第二计费权威。eventsource_fn是可替换传输边界，也须遵守同attempt通知契约；不得按函数身份特判或把替身一律算派发。真实响应可佐证已尝试，但无attempt也无响应的失败不得推计1。attempt事件必须先于该次chunk和终态发布，重复通知幂等而非重复计费。非流式/其它adapter不在本步扩大迁移。
  - 终态归属：Result取消分支在原materialize_cancelled之前恰一次调用现log_fn，保留原请求body/URL且不添加认证头；响应诊断明确cancelled、非成功、已观察部分量，不编造HTTP200/完整响应/最终token量。只对真实attempt（或已有真实响应）记录；未尝试取消不产生调用日志。日志失败走既有可观察失败边界，不允许通过代理回填原执行。
  - 已观察usage：decoder保留的原usage按原三wire归一化职责映射到既有Usage；本取消路径缺字段为nil/unknown而非0，明确供应商给出的0仍保留，部分input/output/cache事实不补齐。复用现usage函数的显式missing策略，不复制vendor字段解释/新usage模型，不变更成功路径既有默认。AdapterExecution.materialize_cancelled沿既有usage事件和ProviderOutput.usage保留同一已观察量，无量时不造usage事件；ProviderFactProjection沿现safe_value边界将nil保留为持久JSON null，不把未知改成字符串“nil”或0；取消output仍empty、原chunk诊断保留，不把增量变成功正文。预算调用次数不由token用量反推。
  - 七问：Contract为本节及§14同次调用审计；Invariant为attempt有唯一原请求与终态、预取消无假调用、未知不填0、双ID不换绑；Boundary为现HTTP/SSE/Result/AdapterExecution/Usage及三decoder归一化和既有后端测试；Consumer为LLMLog、ProviderRunLog、既有预算恢复及三wire；Proof为真实本地HTTP首正文后静默取消原请求日志红绿、headers前与预gate取消、三wire无/部分/显式零usage、错误/重复通知与单终态、原caller双ID与请求refs、现预算计数，保留批28FAIL；Acceptance为后续经独立review和门禁的真实C/D，不降低oracle；Exploration不适用，无新业务实体/表/module/后台任务。
- **2026-11-27 B87 R08/S3 计量技术裁决（前向替代旧成功默认）**：依据 VS-00M §6.1、§6.5.2 与 B87 §50.4/§106，成功、失败、取消共用现 Usage 单一归一：缺失字段为 nil/JSON null，明确报告 0 保留，退役可选 missing 回退及成功补零。成功响应仍可保留实测耗时；失败/取消完全未观察 usage 仍不造计量事件。当前查询总量仅在所有实际调用均有明确 total 或完整 input/output 时相加；有未知调用则 total_tokens=null，已知逐次量保留；无调用的空集才为 0。缓存不重复加总，不由 token 反推物理派发/预算/收费；不迁移或猜修历史已存零，不扩大 B83 vendor 覆盖。
- **失败执行的已观察用量（2026-11-18，普通20轮已证缺口）**：普通20轮第14轮两次HTTP200空正文均失败，但原请求日志已有真实用量而失败Output为{}。失败不等于零消耗，也不能因日志有量而把执行改签成功。复用本节取消路径的三wire已观察usage归一化（missing=nil）并由Result传入原AdapterExecution失败物化，原usage_recorded事件、失败Output.usage及LLMLog保同一17/null/0等部分事实；完全未观察usage保持{}且不造usage事件，缺字段不填0、显式0不丢。成功路径默认与错误类型/重试/请求计数保持原规则，不推测reasoning或供应商原始协议、不修改旧批证据。
  - 七问与边界：Contract为本节及同次审计；Invariant为失败终态仍唯一、usage先于error且每次恰一、未知不冒充0；Boundary只Result和AdapterExecution现owner及既有后端测试，无新模块/台账/后台任务；Consumer为ProviderRunLog与现日志/usage查询；Proof为真实本地HTTP200完整结束却空正文的失败红绿、三wire部分/全未知用量、传输失败/超时后已观察量、同execution重复持久往返，错误仍failed/empty。timeout诊断不是token用量，保原error.details并在日志resp_body.diagnostics表达，不塞入usage或丢弃。Acceptance仍需普通20轮及后继独立原生证据，C8 PASS不得代签，原14无raw SSE原因仍unknown；Exploration不适用。复用现Usage/decoder missing策略与ProviderFactProjection原nil透传，明确不变更历史数据。
- **工具调用不再隐式非流式**：三 wire 的 tool_calls / tool_use 均走 SSE，参数在结束前只作增量事实，结束时由同一 wire 解析归一为 canonical `Result.tool_calls`（保留 `call_id` 与 `raw_arguments` 原字节）；不存在「带工具调用就退化为 final-only」的旁路。
- **R08 P5/P6 进展与纠错边界（2026-11-30）**：实际接收器按尚未解决的证据义务（含同一finding内每条精确引文）报告缺陷，只有明示且可比较的缺陷度量才可用于无进展裁决；无度量仍以实际拒绝证据区分不同响应并由所属grant准入。Provider chunk的全局序号只证明同次调用的顺序，text与tool_calls的累计字符分别计量，不能跨类别比较累计量。公开运行活动仅消费已提交的真实Provider生命周期及安全计量/身份字段，不开放内部事件、任意开发者payload、原始参数、私有推理或身份内容。活动增加只延续静默观察，不代表完成业务义务，既有总期限、真实终态、取消与预算不变。保持ProviderRun唯一持久活动事实，实时chunk不重建另一份持久事件台账。
- **Responses 事实边界**：非流式 `output` 与流式 done items 共用 `ResponsesWire` 解析；工具身份只认 `call_id`，`item.id` 是 provider 私有输出标识不得混用；`response.completed`/`response.incomplete` 是正常终止事实，`response.failed`/`error` 是显式失败，两者都不允许被静默改写为成功。
- **私有推理**：供应商私有 reasoning 增量只在流内累积为私有事实，由 adapter 绑定 provider_state 并经真实 provider/model 门回放；正文与作者可见事件不携带。
- **I-CACHE 多投影**：`run_icache_prefix.exs` 在既有 Chat 判据不变的前提下新增 Anthropic/Responses 投影的连续轮共享前缀度量（按各 wire 的真实投影顺序序列化，稳定 system 前缀在流首），三行均 enforce；CI 既有 step 自动强制。
- **未闭环**：真实模型 Responses 流事件顺序/usage/失败重试、真实页面流式正文预览、G6 与 CP5 另证，不据本记录代签。

### 19.2 初始快照与追加历史的职责（R1 真实前缀反例）

- 真实判断入口的首次构造曾先记录作者消息，再追加包含作品半稳定上下文的初始 scope；旧 I-CACHE 读取退役的 giant prompt helper，未覆盖这一顺序。两个独立输入的真实请求测得共享前缀 16332 字节、边界 18379 字节，不满足既有门禁；不得给第二个样本拼接第一轮历史规避失败。
- 新判断 run 在构造初始快照时一次建立 `application_base → initial scope_update → user`；`AuthoringTranscript.new` 的 `initial_scope` 消费当前实际 Scope 结构值、版本与来源（B87 R02 字段见 VS-00M §5.2.1），作者仍是独立 user/provenance=author，原文字节与 author_turn 来源不变。只调整首次构造的责任，不在 projector 中排序，不移动或重写已记录消息；旧 transcript 与恢复后的继续执行仍按原追加规则处理。
- Scope 结构值由当前事实入口生成一次，初始构造和后续更新消费同一事实，三 wire 共用唯一 renderer。历史 text block 保持原始证据，不重写或静默过滤；不再生产旧字符串 Scope。不能拆出重复固定 packet、复制作者文字、改 scope 授权或改变模型请求材料集合来改善前缀。初始快照一经建立即受 I-ART-10/13 保护；缓存不能改写它。
- 2026-11-15 R03 真实反例触发的材料责任复核见 VS-00M §5.2.2：允许按上位最小供给原则修正新判断请求的默认材料生产，并同批补齐既有按需求证链；这不是以缓存前缀为理由删材料。稳定能力/探索定义归 profile Base，Scope 归当前允许集/目标/状态/版本，历史文字归 canonical。专业调用必要完整基线、既有作者字节、旧消息和显式 checkpoint 规则继续保留。
- B87 R02 的专业首阶段与续行同样遵循来源契约：TurnInteractionService 从同一真实命令/receipt 选择 `turn_id/text`，调用方不得从 normalized goal、旧闭包或裁剪预览回填原文。Operation 的显式 `source_input_ref` 与 `author_text` 来自该次选择；continued 先由 AuthoringSession/AuthoringTranscript 记录作者输入。相同来源与相同字节在整个消息序列内幂等，来源相同但字节冲突必须拒绝；新来源只按原顺序追加，不重排 system/Scope/历史。应用 continuation 未携作者输入时不合成 user 消息。
- 新作者消息统一经过既有 RequestIR.author_input_messages 的完整配对校验；Judgment/Transcript 不从 parent_turn_ref、占位 ref 或合成 run_id 建立新来源，Judgment 使用调用方实际运行上下文，恢复段保留其原运行身份。Scope 刷新必须明确区分普通 source_refs 和实际供应的 base_refs，唯一追加接口为 append_scope_update/5；来源关联不会获得材料使用权限，相同 Scope 新供应材料仍需登记。续行摘要的计划/观察/evidence 关联仅为来源，不冒充完整材料；原 Base 和真实 Observation 继续保留。
- 同批辅助结果叙述沿既有 Planner/AuxTaskBuilder/text_operation 分层：静态任务规则进入 system，动态目标/结果材料保留 application_base，真实作者原文通过同一输入的 turn_id/text 独立 user。text_operation 只消费显式配对，不猜作者来源；无作者输入的内部文本操作不合成 user。该修正不建立额外消息模型、不伪造工具、不承担 R05 材料压缩。
- 2026-11-15 职责复核：Scope 的构造/校验/绑定/revision/append 归唯一纯值子模块 RequestIR.Scope，RequestIR 组合使用；独立文本构造直接迁已有 RequestIR.Operation.text_operation 并删除旧 parent 入口。作者消息仍复用 RequestIR.author_input_messages，三 wire/codec 仍消费同一 IR；存在性审计、迁移边界及测试责任见 B87 §13.2。历史 R1 记录保留当时名称，不表示继续支持旧 API。
- 此设计结合 [OpenAI 前缀缓存指南](https://developers.openai.com/api/docs/guides/prompt-caching) 的稳定内容前置和历史追加原则；共享字节通过不等于真实缓存命中。当前只冻结来源与构造职责；实现已落地（已提交并通过确定性门禁，2026-11-04/05），实际模型语义与页面验收仍归 B71。

### 18.8 2026-11-08 ADR-0035 作用域修订（Accepted）

- 作者于 2026-11-08 批准 [ADR-0035](../adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md)：canonical 上下文作用域=会话（跨 turn 连续运行历史），run 为执行段；压缩作用域=会话历史中更早的已完成交换（覆盖 turn 范围）。
- 2026-11-08 的落地记录曾将「更早作者回合」视为需放宽的限制；该放宽表述已由 2026-11-15 R03 目标审查退役（§16.2.1 / §16.16）。会话作用域不授权覆盖当前工作回合，当前回合按每个 checkpoint 之前的真实作者归属机械保护。
- 此处保留 ADR 批准时的范围记录，不代表 R03 当前实施状态或验收通过；当前状态见 B87 §14。

## 20. 有界会话工作上下文（2026-12-05，作者确认方案 B；前向重构契约）

> 作者已确认方向；基础机制生产迁移及证据见 [B94](../../../tasks/slices/B94-bounded-authoring-context.md)，2026-12-06 作者裁决长历史合法退出与有界性独立由 [B95](../../../tasks/slices/B95-long-history-bounded-supply.md) 承接。本节前向替代 §3.6、§16.2/16.2.1、§16.16、§18 中与「完整历史默认随请求、所有旧作者原话永远随请求、固定 K 决定容量、上一调用 usage 决定下一次维护、已准入来源永久不可再整理」冲突的旧策略。原历史设计、失败证据按当时契约解释；未迁移消费者不得声称已满足新契约，也不能先删旧保护断言。原 §3.4/3.5、I-ART-9、授权/采纳、来源版本、当前任务保护及三 wire 执行边界不降级。上位 [ADR-0035 前向裁决](../adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md#2026-12-05-有界上下文前向裁决)，模型交互衔接 [VS-00M §13](VS-00M-model-interaction-request-response-contract-pack.md#13-有界会话工作上下文的模型交互边界2026-12-05)。

### 20.1 三个职责与目标

- **历史事实**：session canonical 是唯一历史事实源。原作者字节、模型原响应、真实调用/观察/拒收、作者动作、run 归属、checkpoint/来源仍永久保存；不删除、不改写、不恢复 run 私有历史。
- **当前有效事实与责任**：当前 goal/Scope/权限、作品已确认事实、未解决问题/承诺、活动 run、观察资格由现有权威 owner 派生；摘要、模型自报与历史排序不能成为新的权威事实、授权或责任解除证明。
- **本次请求供给**：从可信历史和当前任务派生有限工作上下文。完整保存不等于每次全部发送；按需探索、读回与观察回流复用同一 AgentRun。不得另建背景 Agent、摘要树、历史向量库或平行记忆/任务/事实源。

目标是实际上下文规模可控、连续创作可回查、合法当前责任不丢失，而非提高 checkpoint 数、缩短摘要字数或保证模型总能回答正确。任意多不可缩减的受保护材料不能保证塞进有限窗口；必须诚实停等/分解/询问，禁止静默丢弃。原生作者整理说明与展开/回查保留实际价值，不为验收加 hook。

### 20.2 容量与同源测量

区分实际路由模型总容量 C、有效输出/推理预留 R、安全余量 S、应用维护窗口 W；独立输入上限 I 与独立输出上限 O 分别适用，缓存 token 仍占输入容量。已知总窗口先扣 R，与已知 I 取较小者得 H0（只存在 I 时不重复扣输出；只存在 C 但 R 未知时不能推出完整输入上界）。独立输出上限及已知物理超界由实际 RequestCapacity 判定。CP1b2a 初始应用政策：H0 已知时 S=max(1,ceil(max(0,H0)/100))，H=H0-S；H<=0 或精确计量证明输入超过 H 时不准入；上界大于 H 仅说明尚未证明适格，不等于实际越界。S 是工程预留，不是供应商估算误差的数学上界。W 是应用维护策略，不是供应商最大容量，复用 B85 当前/已保存的真实配置，不造第二份默认表。有效维护窗口取 W 与已知 H 的较小值；无 H 时仍只以 W 作软策略，非法/未知 W 不伪造。保留原主动线 maintenance_ratio（默认0.70），触发输入为 ceil(有效窗口×ratio)，低目标为 floor(有效窗口×max(0,ratio-0.10)) 且严格低于触发线（默认60%）。32K/0.70 时为22400/19200；这是初始策略，不代表已实证长期收益或错误率。旧0.90 hard_due 与事后 usage 安全点仅在 CP2 迁移前保留，迁完退役，不作为本次硬上界。

测量对象是实际即将发送的完整 wire（route/model、system、消息、工具 schema、响应约束和实际参数）；优先模型支持的 tokenizer/供应商可信计量。精确、已证明上界、估算、未知必须分开；事后真实 usage 仅用于验证/校准，不能冒充预检。字符数/上一调用 usage/默认 provider 不构成可信上界。容量未知不以 W 冒充模型事实，计量未知不当零。已知超界必须阻断。CP1b2a 采用有界过渡策略：现未知或仅有估算的可用路由按已有普通调用 grant 继续，明确 hard_status=unknown，不签硬容量适格；可信/估算输入达到软线只标维护需求，缺计量的软压力为 unknown，不因为未知自动加调用或重复尝试。CP2 消费同一准备事实，只在实际维护条件或合法显式整理触发后选择候选、重新计量再决定发送；不可安全缩减且物理硬界不适格时必须停等/返回可理解原因，不靠供应商溢出反复试错。软目标未达但已证物理适格可如实 partial 继续，不能为达软目标裁去保护材料。阶段内保留现安全点维护直到 CP2 替换；不能用阶段性降级宣称已完成发送前维护。身份不一致的准备事实拒绝，不将其当作普通未知。

已知物理容量不适格且最终请求未取得执行准入时，复用现 `provider_execution_not_admitted/context_capacity_exceeded`、AgentRun 失败终局与 Planner 作者安全文案；明确当前请求容量不足、此次请求未发送、保留历史及可分段讨论或更换模型。不归类为连接失败，不建议原样反复重试，不增加状态、重试协议或额外容量阈值。已有合法提交不被撤销。

Gateway/adapter 拥有实际路由与最终请求准备，复用同一发送体进行计量；ContextPressure 消费当前请求/容量事实，application 决定整理；common 保持纯规则。预检不等于 ProviderRun 准入、计费或 HTTP dispatch。若实际 route/参数、历史、goal/Scope、取消变化，原预算结果不得为另一请求背书。发送必须绑定所测的实际准备体，不能另构相似 body；原始 HTTP/usage/估计偏差沿已有 ProviderRun/trace、R01 记录，不暴露秘密或新设计费台账。不得 agent→application 反向依赖。 AgentRun 的实际归属核验通过后，由 AgentRunBudget 调用 ContextPressure 消费本次 initialized ProviderRun 容量事实，在原准入事务中保留派生的 context_pressure 元数据；不改变请求或真实 usage、也不新增执行 grant。旧扩展 adapter 无准备事实时不补造。

**统一执行职责裁决（CP2c，按 §20.8 前向细化）**：会话上下文整理属于 Session 生命周期；请求前维护是当前合法运行执行的内生触发及协调机制，不是 Run 对上下文的所有权，也不是创作工具可选择接入的业务能力。由当前 AuthoringAgent 执行入口以 request_preparation 回调绑定一次；创作判断与原生工具交换调用统一 Execution.execute/2，业务解析器不调用维护组件。2026-12-10 退役无生产消费者的 dependency 对象及 final-only 包装；直接返回完整同源执行事实。RequestIR 的内存上下文归属区分 session 与独立 operation，由既有 AuthoringTranscript / Operation 构造边界派生，不以 purpose、工具名或单有 run_id 猜测，不进入 wire 或新增持久权威。会话归属仍须核当前实际 run/goal/提交 owner；独立文本/事实提取/摘要操作只核其自身容量，不递归整理会话。执行边界同时持有已有完整 canonical 请求源与其本次 tool selection 后的实际准备请求，校验同源；不得因本次工具集合缩窄而缩窄持久工具目录。统一完整执行结果保留实际采用的 RequestIR（不代表已 dispatch）与物理事实，成功、错误、取消、合法重试均由共享消费者继承其真实会话消息和本次供给，原 canonical 工具目录/角色不变。只返回最终文本的独立操作投影不得作为会话执行接口。不存在第二份会话状态、执行 loop 或按业务模块开关。候选写入失败须区分普通事务故障与当前会话/来源已失效；后者必须重新核定或明确停止，不因原请求容量适格就继续派发旧事实。

### 20.3 保护集、容量选择与可发现的原始历史

从可信 session history 与当前 run 构成候选。按身份/时序保护系统职责、实际权限、当前作者输入与工作回合的有效 Scope、活动/等待 run、未闭合工具配对、未解除的真实问题与承诺及当前任务所需有效材料。保持现机械保护，不能借后续消息倒推旧 checkpoint 合法。最近完整工作单元是连续性优先策略，K 不是容量证明；不拆并行工具组、不把部分观察当完整、不以旧权限或跨作品材料填补容量。

未经合法整理的历史作者原话随正常窗口自然保留；真实新信息增长不属于冗余，不以历史轮数、消息年龄、Run 终态或软容量目标自动省略。只有实际必要整理触发后，较早作者原话才可能依明确安全替代判据退出本次供给，前提是保护集仍成立、原文身份/字节可回查、被省略范围与来源可发现、有效作者意图与未解除责任仍保留。当前生产覆盖尚不包含作者原话，不为计量提前放宽。自由文本中未确认的义务不能凭 run completed、模型摘要判已完成；优先复用实际作者裁决、goal、问题/动作、采纳事实、现 memory 与探索读口，不设「权威当前状态摘要」。不能证明关键责任可退出时保留或明确补查/询问；全部保护材料超限时诚实停等。

SessionMessageRead 现按 work/session/run/sequence/offset 分页取原文，仅有读取能力不足以发现未知 locator 的早期伏笔。CP3 先查等价能力；若确有缺口，最小扩展现 ExplorationService/会话历史探索族的有界发现（目录/检索、现消息坐标/分页），冻结实际 query 与来源，禁止预装全部 locator、用关键词替代模型判断、把命中等同已读原文。正例须无预给 locator：早期细节发现→真实分页原文→带来源观察进入实际后续请求；跨作品/会话、错误版本、无命中、截断、取消、未读等反例仍不授信。补齐此路径并证明承重义务信息可用，是移出旧作者消息的前置，不是后续优化。

### 20.4 统一维护编排、真实收益与停止

沿现 AgentRunMaintenance 单一安全点编排，不在 Gateway 内造第二 Agent loop。先组装并测量本次实际业务请求；低压力普通请求直接执行，不查找或启动待恢复整理；真实维护条件、合法显式整理或已经开始的维护继续推进时，优先恢复已有有效、同源、持久待提交原响应；触发主动线或超界时先确定性合法缩减（已替代且无当前责任的 Scope、闭合旧操作、重复供给），重建复量；仍有压力且有合法材料、实际预算与收益可能才用现有单次 Provider.Execution 进行摘要。摘要请求自身也受其真实 route、容量、输出、run 预算限制，不递归调用同一维护循环，不把超界业务请求整份发给摘要模型。

软压力维护以完成作者当前任务为先，触发线不是摘要执行义务，低目标不是派发硬约束。依据实际供给的可替代材料选择整理来源，不把为理解摘要而引用的完整历史工作单元当作本次可缩减材料。真实硬界适格的自动维护中，若纯讨论候选的全部可替代原文连现计划必需的省略声明与整理说明的字节量都不足，则保留原文，不为这种候选执行生成或重复复量；这是保守资源取舍，不是 Token 下界或永久来源禁止。真实硬界压力、合法显式整理仍按原精确复量与准入处理；可带来实际净收益的其它候选不受此取舍影响。不新增阈值配置、估算器、状态机或持久记录。已有原响应的物理事实不因本次不采用而改变；无收益只是本次候选的计量结果，不设独立收益管理生命周期。恢复按 §20.6 的真实事务义务验收。

必要摘要可在当前业务 worker 内作为独立来源操作执行，由同一 Server 当前 owner 裁决实际来源资格及 root Provider grant，不启动第二业务 step、不复用业务物理调用身份，也不让 Server 等待自身准入。摘要的实际预算必须保留后续业务请求至少一个物理调用槽；该限制由同一来源准入事务核实，不设新计费台账。摘要原响应仍使用既有 operation_checkpoint；需要请求级收益证明的响应不得被其它维护入口绕过同源复量直接提交。恢复该响应不得再次调用摘要模型；复量失败或无收益保留原文及真实执行记录，是否提交取决于原子校验及本次实际候选的收益与容量。

每步须在相同可信快照、当前目标、route/参数下证明净收益。无收益、无合法材料、预算耗尽、取消/目标身份变化立即退出本次整理；有收益但未达目标可按核准有限维护次数及 run 步/Provider 预算继续，不由固定两次或无限尝试决定。无需、已达目标、部分有效、无法安全缩减、证据未知分开表达，复用现回执/trace 而非新状态机。低目标未达但可信地处硬界内，可如实 partial 后继续；硬超界不得发送。供应商已确认溢出时按真实已尝试/失败事实与预算处置，只有上下文发生可证变化、仍有合法继续权才形成新的有界请求，绝不把未知调用当未派发重发。手动整理同一规则。

新事实性摘要/覆盖仍走原 checkpoint 原子 commit，核同源选择、历史前缀、真实原响应，成功才发布作者整理事件，不改原始消息。既有覆盖可派生有限供给：合法省略重复技术说明、失效 Scope、非当前必要的旧摘要表示，不把纯投影伪装成新持久 checkpoint 或作者事件。省略 checkpoint 不复活已覆盖历史及旧材料资格；重要来源、作者可见省略/导航、审计仍可回查。必要重新整理以 canonical 原文和合法来源派生，避免层层总结摘要。不得把全部审计 refs/versions/covers 重复灌入模型；具体最小表达及消费者在 CP3 冻结，迁移后无双轨。

### 20.5 资格不等于供给

现 Compaction.project 同时被三 wire 与 Scope/Observation、章使命、AuthorContentRegistration 等消费。禁止直接按 token 截断此共用函数。分离完整 canonical 的资格与撤销派生、实际供给选择、最终 wire；省略本次材料不等于撤销其领域事实，合法但未实际供应/观察也不能成为本次 used_refs 证据。保持 VS-00M 的 S2 当前 Base、实际读口及 ref/coverage/版本约束；实际新读才取得新观察身份，不复活已撤销来源、旧授权、被拒收或未读材料。三 wire 消费同一合法供给语义，真实工具配对/原始字节/覆盖/资格/恢复一致。Provider 私有回放不能绕开选择。必须核真正发出的请求，不能只核 IR 结构。

**CP3b 首个实证收敛点（2026-12-06）**：B94 dev-03 真实运行中，`observation_qualification_changed` 由 `AuthoringOperation` 复制前一 Scope 再合并观察资格；它不是主动 Base 供给（`Scope.current_base_supply/2` 已排除），重复携带 facts/context/goal/operation 不产生新的有效事实。三 wire 共用 `Projection.scope_update_text/1`：该现役单一结构化 Scope 形状仅投影 work_id 与 coverage，并明确它只更新资格、不替换主动范围或授予权限；保留原 versions/source_refs、时间位置及完整 canonical 快照。普通 Scope 仍完整投影，已有作者原话、调用配对、不可逆资格撤销和普通追加的前缀稳定不变。资格/授权/审计仍消费原始 canonical，不从缩减后的 wire 反推。该纵切只消除重复资格快照，不能代签 100/500 轮供给上界；当前回合大观察、旧普通 Scope 与 checkpoint 重复供给继续在 CP3 核定，不为此改变历史验收失败或调高预算。

**CP3b 普通运行范围供给（2026-12-06，基于 dev-03 实测）**：当前会话运行的 `run_scope_refreshed` 是完整主动范围快照，不是新的作者输入。现 Scope 已定义最新主动供给的权威；在 canonical 完整、checkpoint 覆盖投影之后，仅当该最新完整快照实际可供应，且同一已绑定 run/work/workspace/session/parent_turn 的连续旧刷新与它在来源/Base、作品/goal/plan 版本、facts/context/goal/权限/额度上限、工具目录及其余内容完全相等时，旧刷新中的已替代运行消耗量及探索续读/计数状态不再默认进入三 wire。比较只忽略 scope_revision 和现役运行 owner 明确派生的 consumed_budget、探索 budget 中 remaining_tool_calls/total/continuation/continuation_open?；open?、额度上限、authority_scope 及未知字段仍参与等价判断。初始 Scope 保留；作者消息、不同主动范围、未知身份或观察资格声明为边界，资格更新仍原位供给，不因旧普通 Scope 省略而删除、撤销或重授观察事实；不省略计划读取 Scope、活动外 run、被覆盖的最新范围或任何工具交换。canonical、审计与资格 owner 不变，最新主动范围完整呈现，不从旧快照回落。不写新 checkpoint、不发作者整理事件。此种明确的供给省略可改变被替代刷新处的 wire 前缀，§14.3 G7 的普通追加严格前缀不再覆盖这类可证明的供给替换；稳定 system/初始 Base/原作者字节及正常未被替代的追加仍须保持。三 adapter 通过同一现有 Projection→Scope 入口消费，禁止各自裁剪。实际相同请求 count-only 净收益及反例须验证；不代签长会话上界或原生回复。

### 20.6 物理执行权与后续整理资格

在现 ProviderRunLog、ProviderFactMerge、TranscriptCompactionSummary、CompactionRecord 中分离物理执行/审计及未来合法材料选择。已提交覆盖不重复；已有完整持久可恢复原响应优先零新模型调用恢复原 plan/response、同一事务转移载荷、并发至多一次。确认取消/终止或未派发、无可用摘要时保留旧记录及原文，不使迟到响应恢复方向。未来新合法计划可再评估尚未覆盖材料，但必须确认旧执行不再能提交、无活动/unknown 竞争、无待恢复响应、来源与当前目标仍合格、有实际新准入/预算；不复用旧 call_id，不把恢复变新调用。未知 dispatch/终态不能凭超时/缺 response/usage 自动重发，保留原文与审计；格式/质量不合格不供给权威，新的合法整理须有明确新条件与有限预算，不盲重试。CP4 以真实待恢复事务、取消、未知执行、合法来源准入等现役义务验收。作者 2026-12-06 裁决：停止扩展无收益响应生命周期治理；不新增收益状态、永久黑名单、释放调度或预测机制。保留已经证明必要的原响应、执行事实、候选身份与原子提交边界；仅在实际创作闭环证明确有阻断时按现有 owner 最小修复，不另造执行台账。

### 20.7 独立验收

**2026-12-06 最新执行分工**：作者裁决长历史合法退出与有界供给独立立项 [B95](../../../tasks/slices/B95-long-history-bounded-supply.md)，承接本节及 §20.8.5 的未闭合旧作者原话安全替代、100/500 上界终验及该新机制真实消费。B94 继续承担当前机制的实际容量、完整原文/有效责任保护、统一维护、原文发现/读取及实际后继消费、恢复、原 G6 同源证据与剩余完整门禁。以下产品判据及反例不降级，未知责任原文仍保留；B95 不反向阻塞 B94/R19，不将转交当实现或 PASS。

**B94 实模验收范围（2026-12-07 作者裁决）**：本地实际模型证据即可；跨 Provider/model/wire 的容量、计量可信等级、路由身份变化、独立上限、取消/准入等机制仍由真实准备体和直接确定性测试验证。无需逐云端供应商实际调用或校准才能签 B94；云端未实测部分按真实证据保留 estimate/unknown，不宣称远端已中止或硬容量已验证，不修改 B82/B83 等独立义务，也不改变 §20.2 的产品安全契约。

- 低压力无多余整理/模型；大工具观察、模型切换、输出预留扩大检查当前实际准备体，未 HTTP dispatch 不记已发送。确定性整理达到目标时摘要为零；同源前后实际净收益，部分/无收益/不可压缩/未知明确、有限退出。
- 100/500 轮合成历史在保护集能装入的条件下保持工作上下文上界，不能用无限追加 checkpoint、locator 目录、旧原话绕过预算；巨大保护底座反例明确停等。容量、目标、计量误差、输入、预算和失败条件事前冻结。
- 独立核原历史、作者动作、实际来源资格/撤销、当前 Scope、工具配对、原文发现读取、三 wire；并发/取消/原响应持久失败恢复零重复调用，迟到结果/旧权威不复活。不能以模型答对或 checkpoint 数代签。
- 复用 R01 request_cost，绑定同一历史/当前输入/route/输出配置下整理前后准备体与实际 usage，分开记录业务/摘要 input/output/cached/unknown、TTFT/延迟、总成本与信息保真；不同轮 token 差不是同源缩减率。
- 现役确定性测试、真实隔离 DB/Provider 替身承担机制与反例；承重作者场景保留真实 Tauri 外部验收、独立明确前态的 BEAM 重启/原响应恢复、真实交错/取消/原文回查与必要实模摘要及后继。旧 G6 随机串行路径须迁完真实共享消费者和独立义务才退役，不删有效保护或改写历史 FAIL。B94 按最新责任范围完整验证，B87 只接受对应当前同源 G6 证据，不自动 PASS。2026-12-05 作者明确 R19 以 B94 完整 DoD 为前置；2026-12-06 上述独立转交生效后，R19 仍依 [B94 剩余完整 DoD](../../../tasks/slices/B94-bounded-authoring-context.md#5-dod-与依赖)，不等待 B95，R19 自身最终验收不变，不形成反向依赖。

### 20.8 统一工作集供给结构（2026-12-06）

> 作者复核统一 Agent N 轮 N 步设计后确认：**Session 是上下文与整理的作用域；Run 是执行、授权和资源归属；模型逻辑 Step 是实际交互边界。** 本节细化 §20.1–20.7，前向替代将工作窗口视为每次请求重新选材、将整理所有权归于运行中 AgentRun、完整 source 必须以 RequestIR 表达及已替代的过渡裁剪策略。原历史决策与证据按当时实现解释。保持 UA-01 §6.1、B91、VS-00M §2 的轮步、反馈、执行授权和累计资源契约，不新增 Agent 框架或第二份会话状态。

#### 20.8.1 权威边界与实际消费者

| 职责 | 复用当前 owner | 目标边界 |
|---|---|---|
| Session 历史与工作窗口 | AuthoringSessionLog / AuthoringSessionHistory / AuthoringTranscript / AuthoringCheckpoint；现 Compaction/MessageCoverage/Scope 纯规则 | canonical 是完整历史唯一真源。会话工作窗口是由可信已提交前缀、合法整理事实与真实新增材料连续派生的视图，不是一个 Run 的私有状态。复用现有会话边界建立唯一窗口派生与维护候选语义。 |
| 执行状态与业务事实 | AgentRun / AgentRunBudget / AgentEvent / AgenticPlanDraftPlanner.current_goal_plan / AgentObservationAssembler；ContextAssembler / CarryRegistry / AuthoringOperation / JudgmentProtocol；现作品、问题、动作与采纳 owner | 当前 Run 的目标/版本/权限/预算、当前有效计划与实际责任由权威 owner 提供。应用只提供事实、有效性和合法能力，不替主 Agent 决定创作相关性或任务路径。不将全领域状态治理纳入 B94。 |
| 资格与回查 | Scope / Observation / ObservationQualification / MessageCoverage；SessionMessageRead / ExplorationService | 完整历史派生有效资格及不可逆撤销，实际请求绑定实际供给；未供给不等于撤销。历史原文可发现、分页读回并取得新真实观察；摘要、目录、旧权限不是实际读取证据。 |
| 整理及触发 | 会话窗口同一候选语义；现 AgentRunMaintenance、TranscriptCompaction、TranscriptCompactionSummary、CompactionRecord、现持久提交/执行 owner | 整理改变 Session 派生窗口，不改变 Run/Round/Step 或作者目标。现 AgentRunMaintenance 为请求前触发与协调入口，不拥有会话窗口。候选合法性与正常供给共用同一语义，不从已退出窗口的原历史重复选整理对象。 |
| 物理执行及交付 | RequestIR / Provider.Execution / Gateway / AdapterExecution / ContextPressure / AgentRunBudget；三类 Projection；真实响应/章使命/作者注册/评审/Why 消费者 | RequestIR 表达一次实际采用请求，实际准备、计量、准入、发送同源。结果的新增事实和实际请求分离；历史追加不使用缩减请求覆盖原文。 |

逻辑数据流（职责示意，不要求节点对应新模块）：

```text
Session canonical（完整原始历史、实际观察、已提交 checkpoint）
  -> 派生会话连续工作窗口（有效整理表示 + 未替代的真实后续事实）
  -> 同一窗口候选与保护规则
     -> 合法触发整理：准备候选、真实复量、原子追加整理事实
     -> 普通交互：结合实际 Run 当前状态、原作者输入及可用工具
  -> 本次选定 RequestIR -> 真实 route/wire 准备与容量/预算准入
  -> 主 Agent 判断 -> 实际工具/响应/校验/反馈
  -> canonical 追加真实新增事实；已有领域 owner 更新状态
  -> 窗口继续演进（下一逻辑 Step、Round 或 Run）
```

采用方案 A：以既有历史和有效 checkpoint 派生工作窗口。普通实现可以重新物化视图；逻辑连续性不要求独立常驻 Session 进程或可变内存对象。只有量化历史读取/派生耗时证明瓶颈，才考虑局部增量复用（方案 B），它只能是可丢弃的派生优化。拒绝独立持久工作窗口（方案 C）、新承诺库、摘要树、背景 Agent 和第二预算账。

#### 20.8.2 会话窗口演进与整理归属

| 真实事件 | 工作窗口的合法变化 |
|---|---|
| 普通模型响应、已接收工具交换、拒收与新观察 | 按 canonical 真实顺序追加当前窗口；复用已获得材料，不从空窗口重新求证。工具调用和结果/校验以完整组为单位，未闭合组不得拆分或失去对应；保留原作者及模型原始字节和来源。 |
| 新作者输入、steer、目标/权限/预算/作品版本变化 | 保留真实输入及已完成效果，替换当前有效状态供给；历史 Scope 留档。只由实际 Run/领域 owner 产生当前权威状态，不把旧快照、另一个 Run 的目标或权限带作当前授权。 |
| 合法整理成功 | 以相同可信窗口的真实候选和实际收益证明追加 checkpoint/覆盖事实；旧原文不改写，窗口中合法替代的表示退出。下次派生继承已生效整理，不把被覆盖原文或已替代 checkpoint 复活。 |
| Run / Round 结束、开始、等待、取消与恢复 | 会话窗口不随之清空或重置；续行绑定真实当前授权和身份，保持未解除责任和实际进展。恢复从完整历史、有效整理和真实运行证据重建，不从旧 RequestIR 逆向恢复历史。 |
| 传输 attempt | 同一逻辑模型请求的合法重发不制造新逻辑步或会话轮。保持已提交整理及其实际请求绑定；新语义纠正则是新逻辑步。未知派发不自动重发。 |

**Session 所有权与执行归属分开。** 整理的目标是同一 work/session 的连续窗口，触发者或记账 owner 可以是当前合法执行的 Run，但整理事实不随该 Run 结束而失效。Run 内请求前安全点是现有实际触发路径；两个 Run 之间、恢复后及真实显式整理操作也是合法的会话生命周期位置，不能以存在活动创作 Run 作为整理成立的领域条件。并不要求空闲时定时后台整理或自动耗费模型额度。独立整理若有真实消费者，必须通过既有合法操作身份、来源、预算与同一会话提交边界，不能虚构创作 Run、作者 Turn、Round、Step 或借用已结束 Run 的预算。没有合法执行/计量/提交 owner 时，保留完整历史和有效视图，等待下一合法触发，不声称已经持久整理或派发。现 AuthoringSessionLog.append_run、authoring_session_messages 的必填 run_id/run_sequence、authoring_run_segments 及 CompactionRecord→AgentRunPersistence 仍按真实 Run 记录整理，证明现路径的提交归属尚有该耦合；先审现 operation 与会话事件身份的复用能力，有实际独立整理消费者时再按真实缺口收敛原会话提交契约，不预造表/操作入口，不把尚未实现的无活动 Run 提交当 PASS。

同会话多个活动/等待 Run 共享历史真源而非一份可随意覆盖的当前授权或未闭合交换。窗口从可信 session 前缀派生，结合每个实际消费者的当前状态和保护需要。会话级整理不可破坏任一仍受保护的活动交换或责任；提交沿现有会话/来源/版本原子边界重新核对，真实并行追加或目标变化导致原准备不再同源时重新派生或安全停止，不用旧窗口覆盖新事实。已派发请求按其真实输入身份审计，迟到结果仍走原执行授权与版本门，不 retroactively 改写已发送请求。

#### 20.8.3 单一窗口选择与保护语义

正常供给、合法替换与维护选择基于**同一已派生工作窗口、同一保护集和实际消费者**。默认保持未被合法替代的连续工作材料与真实增量，而不是把完整历史作为每次模型请求，也不从当前任务文本重新猜测需要哪些作品知识。稳定 system/工具规则、当前有效 Scope、真实作者输入、活动/待答及未解除责任、未闭合调用组和必要有效观察受保护。现有作者问题、计划交付、采纳及作品事实由原 owner 提供；不能以 run completed、模型自报、时间久远或摘要证明自由文本责任解除。未知责任的原文仍保留，必要时补查/询问；不为证明所有自由文本承诺可结构化而全面重构业务系统。较早作者原话退出仍须满足 §20.3，保护材料装不下则诚实停等。

**正常演进先于容量整理（2026-12-06 作者确认）**：以实际 Request Body 连续变化而非最终 Token 数为首要诊断对象。稳定规则/工具的跨请求必要重复发送不等于同一 body 内重复累积；完整主动 Scope 是同一真实 owner 的当前状态，不是每次更新都新增一份有效材料。已被同一可信会话内同一完整运行身份的后续完整主动范围替代的旧快照，不因该运行成为会话历史、轮切换、恢复或当前消费者变化而重新进入正常窗口；原历史、独立读取、资格变化及未解除责任完整保留。其它运行最后一份仍有必要性或释放证据不足的范围保留，不用 completed 推定作者义务解除。正常替换不生成 checkpoint，不将已退出供给的快照列为新整理候选。按实际请求序列记录真实新增、继承、替换、重复及退出、来源 owner、字节与可信计量差异；先证明无整理的连续步骤与跨 Run/轮行为，再测合法容量维护。不新增通用 JSON 去重、独立监控或语义相关性框架。

**主动范围的状态生命周期与独立材料**：判断 producer 在既有 Scope 中按职责生产当前事实、交互、目标、能力、运行状态及 `operation_materials`（可空）。`operation` 只承载当前能力、运行与目标目录等状态；真实使命输入/使命、质量动作及反馈、当前计划及交付、寻源约束和 finding 由原 owner 装配至材料分区，goal 保留真实目标绑定。三 wire 与现材料消费者共用此结构，不保留过渡 `scope_lifetime` 分类字段，不新增持久实体或状态库。同一可信 Session 内，已结束运行的状态只有在后续实际判断状态已覆盖其已知来源时才退出工作窗口；以 canonical 时序和真实 owner/coverage 为依据，非 JSON 内容比较、completed 推断作者义务解除或新 checkpoint。来源为 partial/complete 的旧状态需要后续 complete 证据；已经合法替代的状态不因后续操作变换或暂时不可用复活。若仍选定的历史范围材料分区非空，状态退出后只供应其原材料分区、原目标绑定、canonical 运行坐标与真实来源，显式标记为历史操作材料、非当前授权；不改原消息、不恢复 Base 资格。活动/待答/未知运行、状态替代缺证与生命周期未核明的原件保留必要范围。原作者输入、工具交换、planned read、不可逆资格及未解责任不受此替代影响。现 Scope.workset 与维护候选共用供给坐标；未经独立材料释放或合法替代证明，不把含实际材料的 Scope 纳入整理覆盖。该纵切只解耦混合状态与材料，不以最新材料集合代签全部自由文本责任，不自动释放历史材料；对旧未分类原件及材料自身的合法退出、回查和完整有界容量仍按 R2/R3/R4 核证。历史过渡实现与证据见 B94。
**材料地址与材料同生命周期**：按 VS-00M 的 B94 来源裁决，作者原文的实际可寻址身份由原 canonical source_refs 派生，三 wire 用紧邻原文前的独立简短应用标识表达，不把标识混入作者原话或创建新历史事件；不在当前 Scope 重建全历史作者来源目录。当前目标绑定、真实分页观察和原文登记资格分别保留；历史材料合法退出时地址表达同步退出，不凭来源标识、目录或摘要授信。模型需要未供给原文时沿现发现/读取能力取证。实际 RequestIR 选择决定材料是否供应，Projection 只编码该材料已存在的身份，不增选材料或判断语义。

**作者提交与实际供给。** 同次提交派生会话发言和交互记录，沿作品、会话、提交号和原执行段关联。模型需要的作者原话来自该发言。完整回查与原消息按原执行段及消息序号识别同一来源。两次提交即使文字相同仍是两次发言。工具依据本次实际请求的来源和交互记录核定用途，原话进入请求只表明主创有此依据。原文选段坐标用于指明引用范围。按[工作台回执规则](../07-workbench-ui-contract.md#统一创作决策问答)用原投递号查询，重新编辑另行提交。原样登记与稿外保护各按相应契约核准。实发验收沿同一提交对照会话记录和实际供应商请求。

按实际合法覆盖、完整交换、状态替代和来源可回查条件治理窗口。历史 checkpoint 的覆盖事实与其向模型供应的表达分开：历史记录永久保留，已经替代的整理表示可退出窗口，但其覆盖效果及撤销资格继续有效。只保留承担连续性/未解责任/必要导航的整理表示；不得无限供应全部旧 checkpoint 文本与 covers/refs，也不得借省略 checkpoint 复活旧原文或把摘要层层再摘要当作权威状态。重新整理需由 canonical 原始来源核定，证明被替代表达所需的连续性、保护及可回查仍成立。正常状态替换/合法派生选择不是新整理提交，不制造 checkpoint 或作者事件。必须由模型通过现有读取工具决定语义需求；不增加关键词相关性算法、整库目录默认供应或通用上下文管理器。

**整理事实与实际表达分离（B94 R2/R3）**：原 I-ART-7 的精确 covers、source_refs、versions、omissions、原讨论摘要响应及其校验属于 canonical checkpoint 的持久事实；合法 Session checkpoint 已有可信会话消息坐标时，默认工作窗口不再完整传输逐项审计清单，而提供覆盖数量、可用的回合范围（不是精确选择器）、原省略声明、必要摘要/保留片段、资格变化和现 `session_message_read` 的真实 checkpoint 坐标。原 checkpoint 的完整记录通过同一会话现有历史发现与分页读取取得。**2026-12-08 作者批准方案 C**：精确读取 checkpoint 时，应用从该 checkpoint 的真实历史前缀、既有 covers 及与窗口选择共用的覆盖规则，派生原始消息目录 `covered_sources`；按 canonical 时序每个被覆盖消息只登记一次，包含真实 `locator`（run_id/run_sequence）、role、相关原始调用的 call_id/name、来源关联；并行调用/结果仍按真实消息坐标，不把块当成独立消息。只在按需回查时提供目录，普通请求不新增目录。现行结构化分页详见下述 S4a：record、原 block 和 covered_source 独立供应，覆盖目录是派生导航，不是原文或读取回执，不附带无界列表。对普通历史消息仍读取原公开字段，字面 query 仅负责未定址材料发现，不再作为已知 call_id 到原始消息的必经步骤。沿用真实 canonical 的结构化 scope、checkpoint、原生 assistant 调用及 tool 结果读取；不携带 provider 私有状态，不重写作者或模型纯文本字节。按既有分页、会话归属和实际观察资格核定；checkpoint 读取只授予该 checkpoint 自身的读取身份，不授予目录中来源或旧材料当前 Base、执行许可或作品版本资格，不让目录、摘要、partial 页冒充原文；模型需按需实际读取所选 locator。缺真实会话坐标的操作级投影仍显式供给原覆盖证据，不能编造回查地址。普通追加不改动此前合法 checkpoint 的投影位置及回查目录；实际准备、计量、提交与恢复同源，原精确覆盖校验和原文保留不变。此纵切解决审计清单持续供应和结构化材料回查阻断，不以读口存在或 run completed 自动释放未解操作材料/作者义务。旧未分类范围与历史材料自身合法退出仍需实际证据。
**S4a 历史材料结构保真（2026-12-12 前向实施设计，替代上文 summary JSON字符分页）**：现 `session_message_read` 精确回查以真实 work/session 下的 run_id/run_sequence 选择原 canonical 行，返回同一公开记录的有序 `entries`，首项 kind=record（原公开元数据 role/provenance/source_refs/base_refs/versions，独立 block_count/covered_source_count），后续 kind=block（原 block、零基 index），最后仅 checkpoint 有 kind=covered_source（真实覆盖目录项、零基 index）。完整 entry 的 data 保持原 JSON 值；仅超长独立 entry 沿 S1 档案实际字段分片能力，以 part_index/part_count、path（字段/数组下标）、value、长字符串 text_offset/text_total（UTF-8 字节）表达，绝不按 JSON 字符截断。复用现档案 18000 UTF-8 JSON 数组字节预算及同一分页算法；offset/returned/total 为有序供给单元计数，next_offset 由实际页产生，非整条原文字符坐标；记录版本为真实公开内容及覆盖目录的确定性指纹，绑定实际观察。搜索从公开原记录的真实字符串字段查字面（不查序列化键名/逃逸表示），命中带字段路径、角色及真实消息坐标，不授原文资格。回查本身的查询参数、命中摘要及分页副本不能再次成为搜索出处。只在发现时排除这些派生字段，保留同条消息中的其他原始内容和实际下标。按确切坐标读取时仍返回完整的原始调用及回执。目录不是源消息，provider_state 等私有回放字段不供应；后续追加不改变已存记录的历史分页与目录。原文登记的历史消费只接受实际可用同会话同记录版本完整 entries（允许长文本块按真实连续字节重组），仅真实 user/author 文本块及其原 author_input 来源，与已提交原作者消息复核；缺页、目录、checkpoint、助手引述及跨范围不具登记资格。旧 JSON 分页协议和派生数据退役，不保留兼容；真实原始消息和原材料按作者追加裁决保全。普通历史查看不要求任何当前文学材料资格，原 compaction 覆盖规则与唯一 canonical log 不变。S4b 另按 §4.1 收敛实际供给准备与三wire，不能用读口改造代签请求边界。具体进展与验收归 P1 S4。

**作者追加裁决（2026-12-12）**：不保留旧 JSON 分页记录。已退役的整条 JSON 字符切片是原历史的派生读取副本，不是独立作者原文或权威材料。现库一次性清理旧分页载荷及其旧分页/版本/覆盖元数据，不引入自动破坏性迁移、旧解析、兼容读口、备份库或历史分页存储。已核真实原记录仍存在；对于被现役完整消息链、checkpoint 引用的真实调用，不删除消息行、不重排顺序，仅按现 observation historical_reference/unavailable 语义保留真实调用身份与原消息定位，明确旧派生副本已清理，必须按新结构化协议从 offset=0 实际重新读取。不得把新的 entries 伪装为过去实际供应的结果。原作者原话、模型原始回复、非分页工具原始结果、作品、候选/裁决、checkpoint 及真实调用关联保持不变；原始独立诊断证据不因运行时协议退役擅自删除。实际清理数量及事务证据归 P1 S4。

**历史工作单元与连续性摘要（2026-12-06，作者批准 C，第一实施纵切）**：以真实 canonical 作者消息坐标及同一 run 的后继交互直到下一真实作者输入为工作单元，不新增持久实体。摘要输入从现保护规则许可的较早纯讨论来源定位工作单元；每个作者原文只进入该单元一次，按原顺序携带实际模型回复、工具调用与结果、可见校验及操作材料。已覆盖的原事实可供理解，但不重新获得摘要准入；活动/待答、最近保留项及当前回合仍受保护，不以 completed 判断作者要求解除。当前正常生成改用 `authoring-discussion-summary/v3`：`{version, summary, entries:[{source_index, retained_fragment_indices}]}`，一份跨选定工作单元的连续性概括，原选定纯讨论来源各有一项精确片段选择（可空），不再要求每条消息各自一段摘要。实际工作窗口仅供给整体摘要、非空保留片段与真实回查地址；精确选择及原响应继续归原 checkpoint。工作单元输入及片段均按原 canonical 真实坐标、角色和字节派生；摘要属于历史材料，不授予当前授权、事实或责任闭合。不截断完整工作单元迁就输入预算；选择复用131072字节完整输入边界与实际模型容量/8192输出预留及累计资源，不再按4条单独回复划分批次。真实同源复量、来源一次准入、原子提交、取消与恢复规则不变；v3 是唯一现役协议，v1/v2 生产、解析、投影和恢复均退役，遇到旧派生记录明确报告不支持，不自动跳过或重写。本纵切仍保留全部作者原话与非选定独立材料，覆盖集合只含既有合法类型；正常会话保留全部尚未合法整理的作者原话；只有实际必要维护触发后，才按§20.3核定作者原话、操作材料和旧摘要的合法替代，禁止因计量目标、消息年龄、Run终态或摘要生成直接省略。真实语义及原生验收未签。

维护候选以 RequestIR.supplied_messages 已选择的真实工作窗口为唯一供给范围，经现 canonical 消息坐标回到原始来源和回合位置；完整工具组须实际供应且闭合，最近项保护也消费实际窗口。完整 canonical 继续用于作者归属、响应资格、覆盖校验及原始事实；规划器不再另行实现 checkpoint 覆盖过滤。省略或替代的消息不计作可缩减材料，精确复量仍为净收益和提交证据。已有合法持久摘要候选按实际材料价值选择，低价值候选不阻断其他合法候选；提交核验绑定该次已选 provider_run_ref 与完整原计划/响应，而非把查询排序的第一项当作执行身份。原响应仍由既有事务消费，不因跳过低价值候选而删除、重发或授予新权限；不将无收益或历史响应资格细化为独立研发目标；只处理实际创作阻断及 §20.6 必要恢复义务。

#### 20.8.4 实际请求、容量与恢复

保留 R1 的三个边界：完整可信执行来源由 application 持有；选定 RequestIR 仅表达本次实际材料、工具和当前范围；Execution 完整结果独立返回实际采用请求、真实 Provider/响应及已提交新增事实。按 §4.1 S4b 现行裁决，SessionHistory 对唯一 canonical source 完成准备并经 RequestIR 选择，追加事实经 extend_supply 重新形成选值；Execution/Gateway 只接收选定请求，三 wire 只转码，退役 prepared_from? 与旧双输入/回调准备路径。禁止任意子集自证或把缩减请求回写历史。实际材料资格为当前合法资格与本次实际发送供给的交集；实际采用并不单独证明 dispatch。作者注册、真实材料及正文候选消费者同一语义；接受、采纳继续核当前权威 owner，不能因摘要、目录、未供应 ref、partial、撤销或旧版本授信。Provider 私有回放不得复活已退出供给。

以实际工作窗口和当前必要状态构造真实准备体并按 §20.2 的 C/I/O/R/S/H/W 计量。复用 B85、70%/60% 策略、ContextPressure 和真实路由参数；确定性合法缩减优先，只有必要连续性材料、合法来源、实际资源和可证收益才使用摘要。已有同源原响应先恢复；候选在相同准备身份下严格净减少且合法才原子提交，已提交整理在后继失败/取消/重试时仍保留。低目标未达而可信处硬界内可以如实 partial；硬界超限或不可缩减保护集超限停等/协商分解。未知计量依既有有限未知政策，不假称保证。由实际执行 owner 按现 B91 逻辑步/attempt、累计预算、取消/恢复事务核算真实成本；会话整理不能重新开轮、清预算、伪造作者输入或重做已完成效果。整理自身的合法独立操作不递归维护会话。无实际后继业务请求的合法显式整理若确有消费者，应按实际触发及可证容量策略取证，不虚构后继模型调用或 Run grant。

#### 20.8.5 独立判据与先后顺序

- 先以真实已有历史、当前任务、实际 route/参数和输出预留，冻结 100/500 作者输入历史规模样本及保护集（明确作者输入数不等于运行轮/模型步数），复用现 R01/准备体 count-only 取得当前基线，分解 system、工具、作者原话、交换/观察、Scope、checkpoint 及其它实际供给占用和读取/选择成本。合成可控历史与真实模型交互证据区分；不刷模型、不以全量历史存储字节或跨轮 token 差冒充净收益，不先为推测优化建缓存。
- 连续性正例：同一 Session 中一个 Run 多个 Round/N 逻辑 Step、等待后续行及不同 Run 先后消费同一有效整理，新增事实与当前状态更新正确，原作者字节/未解除责任和工具配对不丢；同一会话整理不依赖旧 Run 存续。通过真实生命周期入口验证会话派生与已有合法触发；若已存在无活动 Run 的实际整理入口，必须核其真实提交/预算归属，若不存在则登记该实现边界而非造假入口或宣称已经实现。无合法操作不得产生费用或冒充提交。
- 反例：活跃或待答 Run 受保护材料、并行组、作者未解除自由文本约束、旧版本/撤销及跨会话、同一已覆盖原文和已替代 checkpoint 不可因 Run 结束、窗口重建、压力或 late result 丢失/复活；已退出供给的材料不能成为无净收益维护候选。steer/取消、恢复及合法重试不改变原物理事实或重复效果。
- 容量：先证明普通无整理 N 步/跨 Round/Run 的实际新增作者原话与真实交互自然保留，重复状态及派生表达不无意义累积。相同任务、保护集可装入、存在合法可替代材料的 100/500 作者输入样本，在真实维护触发后候选充足时达到有效低目标（32K/0.70 仍为22400/19200）；保真优先，合理真实信息增长不判架构失败。软目标未达而实际硬界适格时如实 partial 继续；不可安全缩减且物理不适格时停等/协商分解，未知诚实。不得为数字目标裁去受保护原文或调阈值；一次 count-only 不代签长会话实模。
- 真实纵切：早期未知 locator 自主发现→真实分页原文→新观察回流→后继实际请求和合法交付；整理前后实际引用、真实作品效果、作者可见原文/Why/Replay 以及真实 Tauri/WS/AX、必要实模摘要、交错/取消/重开/独立恢复按 CP2d2、CP4/5 和原 R19 义务分别验证。R01 同源净收益、真实 input/output/cache/unknown、整体调用与耗时及信息保真共同衡量。保留历史 FAIL，不改阈值或用新增测试数量代签。

工作范围以 B94 §3.1 与最新责任裁决、[B95](../../../tasks/slices/B95-long-history-bounded-supply.md) 为准：先测量承重问题，再统一窗口演进与维护选择；B95 独立承接历史合法退出及100/500有界目标，复用 B94 已有同源基础和证据，不反向阻塞 B94/R19。业务状态缺陷只有确证阻断相应目标、实际材料资格或原始作者效果时才进入必要修复，否则按实际责任登记；不得为构造「完美上下文」全面重构各业务生命周期。

#### 20.8.6 单主 Agent 收敛后的会话窗口实现方案（2026-12-07，Proposed）

> 依据：ADR-0035 2026-12-06 的会话派生连续工作窗口裁决、ADR-0037 的统一主 Agent 收敛，以及 [R19](../../../tasks/slices/B87-model-interaction-request-projection/R19.md) T7/T8 的实证故障。此处是既有目标的最小实施提案，不修改已生效产品裁决；手动独立整理入口的取舍及一次性数据处置须作者确认。尚未实施或验收。不做历史技术兼容，不复活旧 Agent 编排、审计体系或平行存储；保护作者原文及真实执行、裁决、有效整理与故障证据。

**目标与基本机制。** Session 是持续工作面，Run 是执行单元，真实作者回合和完整原生工具交换是窗口的工作材料。完整历史永远不是本次请求的同义词。系统只从已有真实身份、完整交换与仍有效材料派生工作窗口。正常状态替换不生成整理记录；只有已实际采用并改变窗口表达的整理才成为持久事实。未采用的候选只是临时计算值，不是 canonical message，也不进入任何运行的新增事实缓冲；不设计 pending checkpoint 状态、事后过滤器或重复校验门。外部输入、实际容量和真实并发提交仍由原权威边界负责，不能以内部结构正确为由移除这些独立责任。

| 现有 owner | 拟实施职责与唯一来源 |
|---|---|
| AuthoringSessionLog、两张现有历史表 | 由消息行与真实段头联合恢复 work/session/run/parent_turn_ref/run_sequence/sequence/真实运行状态；既有 canonical_ref 为内存派生，不能复制一份持久身份。完整新增事实与段状态在实际事务中追加/更新；以真实 TurnResult 和实际状态转换为同源，不让 UI 结果与段头分别形成两个终态来源。当前已有 InteractionRepo 作为展示/裁决消费者，不新建第三份历史。 |
| SessionHistory | 唯一 application 会话窗口入口：加载有真实归属的历史，调用现有 MessageCoverage/Compaction/Scope 纯规则派生已生效整理及未替代材料；同一派生结果提供正常请求与整理选择。当前新消息在真实 Run 下获得坐标（不能把无归属历史注解为当前 Run），同一 run 中作者答复/steer 使用真实作者输入身份。没有合法归属的历史不得虚构归属。 |
| Compaction、MessageCoverage、Scope | 复用现有 work_unit_sources、turn_positions、交换/来源语义，提取共用工作单元及保护规则，不再另写按 call_id 列表筛选的生产者。会话窗口中真实较早、完整、适格、实际供应的工具组是操作对象；保留活动/待答/未完成责任、当前回合、作者原文、待裁决及需要保留的材料；不拆混合或并行组。P0 优先有可回查路径且无未解责任的旧只读工具组，提案/作者问答或不能证明可替代的材料继续供给。作者原话合法退出与 100/500 规模目标仍归 B95，不以年龄、completed 或 K 当作释放依据。 |
| RequestIR、Provider.Execution、Gateway、ContextPressure | application 经 SessionHistory 明确准备唯一 canonical source，并消费 RequestIR 的选择及追加行为；Execution/Gateway 只消费选定值和实际 Gateway prepared continuation，复用 ContextPressure.prepared，不保留旧 request_preparation。选定 RequestIR 只代表本次供给，三 wire 共用；按实际 route/model/body、保留输出、实际计量及维护/硬容量政策决定是否整理。普通状态替换不写 checkpoint。若实际需要整理，从适格工作单元直接派生候选窗口并在同源准备体测量；只有具有真实净收益、实际合法采用的整理才追加为已生效记录。软线未达而实际硬界适格可继续，硬界不适格按既有容量反馈退出；未知计量遵循现行政策。不使用完整历史 JSON/3、固定消息数、调大阈值或重试来消除 P0。 |
| AuthoringAgent | 唯一真实主循环、Run/轮/步/终态 owner。缓冲区只记录已经发生的作者输入、模型响应、工具调用/观察等事实。整理提交从普通 Run 成败收尾移出，已提交记录随完整 execution result 返回，继承实际采用请求；后续成功、失败、取消均不回滚合法整理，不将选定请求反写历史、不重复提交。真实失败/取消不伪造工具成功或模型回复；已发生事实保留，下一合法 Run 由 Session 重建工作窗口。 |
| AgentTools + SessionHistory/AuthoringSessionLog | 当前 projection 仍承诺 session_message_read，但 AgentTools 目录缺此入口。以现历史存储最小实现同 work/session 的有界历史发现与坐标分页回查（沿既有 session_message_read 名称与现工具形状，必要的发现方式复用其接口）；返回真实原文/结构化观察、来源及完整/部分覆盖，而非摘要或 UI 文本冒充原文。现 WorkSessionRepo.search_hits 只检索展示 interaction，不能替代 canonical 工具记录。禁止恢复旧 ExplorationService 等多层链，不新增索引库/历史副本；实际回查未成立的材料不作为本次整理对象。 |

**KISS / YAGNI 与防御必要性裁决（作者 2026-12-07 明确）。** 沿 AGENTS 已有禁止过度假设与过度防御规则执行。先画清实际 producer → 数据/对象身份及生命周期 → 唯一权威 owner → consumer：明确输入是否来自外部、关系由何处建立、哪些不变量已经成立、何处在 I/O/并发后可能变化，再决定是否需要检查。默认不增加防御；新增、改动或保留的承重防御必须能说明实际可达路径、具体损害、责任边界和为何上游结构/既有约束不能消除它。若已成立的不变量贯穿可信内部链，直接消费该结构，不重复判空、查重、核归属、校验 schema、捕获异常或构造降级值。以下是本纵切必要边界的设计判断，不是新增校验清单；实施时对照真实调用链确定最终唯一检查点，不将表中每行机械转成新函数或新门禁。

| 上下游关系与数据所有权 | 必要处理与保留理由（以及不做什么） |
|---|---|
| WebView/WS 作者消息或动作 → application 实际 work/session/run owner；模型工具参数 → AgentTools → 现只读/采纳领域 owner | 外部参数与指定对象不可预先信任；一次核实际身份、权限、工具参数及必要版本/读取范围，防跨作品、错误采纳及未读材料冒充事实。通过后向内部传递已绑定对象；不在各查询、投影、循环中重复判断同一归属，不用空对象/默认作品/其他会话替代失败。现采纳 P1 的真实事务责任按原 owner 承接，不另造 P0 权限体系。 |
| AuthoringSessionLog 的真实消息行/段头 → SessionHistory → MessageCoverage/Compaction/Scope | 会话坐标来自现持久列，作者回合来自真实输入，工具交换由实际调用与其结果组成；状态替换、适格工作单元与 checkpoint 由同一结构派生。保留实际历史损坏与存储错误的明确失败边界，当前已见两条坏 checkpoint；正常内部生成不允许任意填写 covers、不独立反查归属或覆盖完整性，不在 Run、RequestIR、三 wire 层各重验一次。现历史读取/构造责任与 RequestIR 公共输入契约须一起审查，删除已经由可信构造保证且无其它现役不可信消费者的重复规则；不盲删尚有独立真实消费者的契约。 |
| 当前已绑定 Run 与作者输入/完整交换 → AuthoringSessionLog + InteractionRepo | 段头和展示取同一实际状态转换，现数据库唯一约束 (session_id, sequence)、(run_id, run_sequence) 及 immediate 事务已提供序号一致性；复用它们，不先查重再写、不创建第二状态或锁表。提交只接受真实新增事实及实际采用的整理；失败候选根本不是持久对象，不靠异常收尾扫描删除。数据库 I/O 失败和真实事务回滚必须处理，否则会丢作者原话或制造部分提交；不吞掉持久化错误或假报成功。 |
| 已派生窗口/真实会话前缀 → Provider.Execution 预检与复量 → 短事务采用整理 | 现 Registry 以 run_id 为 key，不能把会话内多次操作天然视为串行；网络准备期间可能有真实新增输入/裁决/取消。只在权威提交或实际使用边界核该次所依赖前缀/来源仍成立，若现有串行所有权或数据库事务已经排除对应变化，则不加重复检查。复用既有坐标与事务，不新造 epoch/版本库、全局锁、CAS 框架或自动重试链；真实冲突按现有效操作重新派生或明确结束，不重放已发生的效果。 |
| 实际准备体/route/ProviderRun → ContextPressure → Gateway/adapter 物理发送 | 本次路由、实际容量和输出预留来自真实外部模型；软维护策略与物理硬界不是同一含义。保留现有一次测量、既有硬容量边界和必要应用余量/软线判断，统一消费同一准备事实；2026-12-10 已退役无消费者的 ContextPressure.admit_prepared 和 window 包装；真实应用预检由 SessionHistory 消费 ContextPressure.prepared，配置查询由 window_info 承担，Provider 实际发送前 RequestCapacity.check 仍保护物理容量。后续仅按真实重复条件收敛，不删除独立语义。只有整理改变实际准备体才复量，不为同一 body 重测；未知沿现行明确未知政策，不以零、默认模型、JSON/3 或无界重试兜底。 |
| 真实 Provider/工具 I/O、进程生命周期 → AuthoringAgent → 作者反馈 | 外部失败、真实取消和异常退出可达；只在真正可能改变状态的等待/提交/派发边界处理，不在连续纯函数之间重复检查。保留实际已发生事实和已生效整理，失败原因真实归类；不伪造成功/空回复/工具观察，不加通用 catch-all、隐式重试、吞错或自动新建会话。无合法整理对象/无净收益本身是正常未采用结果，不是异常，也不进入历史。 |

**实现审查方式。** 优先缩减生产路径与重复数据表达，再评估现有防御；每项拟增加/保留的非正常分支，在原 R19 实施记录中就实际改动简要说明「来源→真实可达性→影响→唯一处理位置→为何不可由现有结构消除」。已由结构排除的情况随实现及专属测试退役，不为说明理由新增登记表、审批流程、静态扫描器或验证框架；新增测试只覆盖真实产品行为和仍存在的承重边界。

**构造与生效（逻辑步骤，不新增模块名或状态机）：**
1. 以真实 session 前缀 + 当前真实新增事实构成带归属工作单元；已生效整理、真实状态替换和新材料共同派生工作窗口。身份/保护/选择语义唯一，已退出工作窗口的材料不再被选中整理。
2. 正常调用经选定 RequestIR 及已存在的真实准备边界；实际软/硬压力需要维护时，使用窗口已有适格材料构造替代表达，覆盖、来源、turn 范围从选中工作单元派生，不提供可任意填写 covers 的应用级生产接口。不为本次 P0 引入新的生成式摘要流水线，保留原有效摘要的当前版本语义；是否需恢复必要摘要能力由真实容量/连续性需求证明，不删既有产品义务。
3. 准备体复量决定实际采用哪个窗口；只有采用整理时才在原会话提交边界原子追加整理事实、使用同一真实身份/坐标并发送相应准备体。实际运行中存在并发写入与取消（现 Registry 按 run_id），因此在真实提交事务中使用同一会话前缀及真实来源状态，不从旧快照覆盖新事实；不持 SQLite 写事务跨网络，真实变化时重新派生或使用仍适格的原窗口，不能将过期准备体冒充已采用。无候选/无净收益/维护失败没有 checkpoint 事实，原窗口自然仍是当前窗口。此提交不是事后对已入库对象补一道校验；它是整理生效事件本身。
4. 事实落库由现有历史/段头/展示记录的短事务协调。作者消息接收、完整工具交换/作者等待及实际运行终局等已有生命周期是明确提交时点，不在终局一次性回写整段混合缓冲；每次只追加真实新增部分。运行终态不能使用更新前的 state.status。失败或取消时保留真实已发生的原始输入/输出和未闭合交换证据，非闭合工具组不作为新的合法 wire 交换（当前 Run 完成真实闭合，或已结束的未闭合执行以真实终止事实表示而非虚构 tool result）。已生效整理先于后继执行，不依赖其结果；记录事件/作者 UI 提示以实际已提交整理为源，不提前 emit checkpoint_created。

**手动整理的产品裁决（2026-12-07，作者明确要求保留）。** 自动整理与手动整理是同一会话材料整理机制的两种真实触发方式。手动整理不是生成回复的创作回合，也不是预约下一轮自动整理：作者在当前可写、空闲会话触发，实际选定历史窗口、核定净收益、合法采用并即时反馈。禁止凭空构造作者原话、模型回复、旧 Run 或虚假 parent_turn_ref；旧伪 Run 实现不恢复。当前 compact 命令明确不可用，尚不能签功能 PASS。

- 身份与所有权：以作品/会话及实际作者操作提交身份建立真实整理操作，复用 B91 已收敛的同 scope 唯一 Registry owner，避免整理与正在进行的创作并发改同一历史。现 `authoring_run_segments` 的物理段身份与 `authoring_session_messages` 序号可复用；仅在确有必要时将段的创作回合约束收敛为真实触发来源（创作段仍要求实际 parent_turn_ref，手动整理段由真实操作身份承担归属），同批迁移 hydrate、覆盖校验及直接消费者。禁止新增第二套历史表、会话锁、永久工作窗口或另一个维护流水线；先查现有字段/约束及消费者，选择最小 schema/合同变更。现有历史不重排、不伪造父回合。
- 同一整理算法：现 SessionHistory/RequestIR/Compaction 的窗口派生、只读完整交换、原文回查与保护规则共用。自动触发依实际软/硬压力；手动触发不依赖已达到软线，但保留合法工作单元、最近作者回合及已采用覆盖保护。手动没有当前作者回合，校验按该真实操作发生时的会话前缀和应保护的真实作者回合派生，不能借后继消息追溯授权或虚构当前回合。
- 同一准备与计量：从现 Provider.Execution/Gateway 的真实请求准备/计量边界提取最小可复用的只准备/计量入口；用当前实际选择的 route/model/参数，在同一历史快照、相同准备条件下比较原窗口和候选窗口。手动不需要向模型发送生成请求，不为构造请求虚构下一轮作者输入；若当前模型无法提供足够可信的计量、没有合法材料、净收益不成立或实际容量策略不允许，明确说明未整理，不提交 checkpoint。手动测量不保证未来未知作者输入一定能放入模型窗口，下一真实创作仍走原自动预检。
- 生效与界面：只在同一真实操作 owner 仍持有会话且被依赖前缀仍成立时，复用现短事务追加有效整理事实；不持数据库写事务跨网络，不反写或删除原文，不重复覆盖。作者实际得到“已整理较早的创作记录”或“目前没有需要整理的记录”等基于真实结果的反馈，繁忙、未知计量、失败分别表达；不显示技术协议错误。完成、失败、取消和窗口离开遵循现 ownership 生命周期。退役现永远返回不可用的 compact 分支与伪成功测试，保留真实入口。

实施与独立验收归 R19 本次 P0 的手动整理 checkpoint；已有 B91 的运行所有权、查询和消息交付机制作为依赖，不另开并行任务体系。该裁决不授权创建数据库、变更作者历史或跳过现数据库迁移/集成验收。 2026-12-08 实现进展：手动 `compact` 已接通同 scope owner、count-only、独立段身份与前端终态反馈；原不可用分支已退役。数据库迁移及真实桌面验收尚未执行，完整状态与证据见 R19，未签 PASS。
**一次性数据处置（2026-12-07 作者授权，实施证据归 R19）。** 原缺陷定位时开发库共有 10 条 checkpoint，已实证 T7/T8 的 seq48、seq52 无效，其他 8 条存在且未逐项核定，不得一概删除或静默跳过。先用只读结构与真实运行/请求证据确认有效性、归属、格式和实际消费者；保留原作者/模型/工具/作者裁决、故障原件。此次授权仅限 T7/T8 两条无效派生记录，按精确会话/Run/消息身份及原内容摘要留证后一次性事务移除，关联段的计数/范围据剩余真实记录派生、不重排有效消息坐标；8 个段头 status=running 与同源实际 TurnResult 6 completed/2 failed 的矛盾按真实终态一次性纠正。其余记录有实际问题才提出精确处理，不批量重置或自动推断历史合法；有效当前格式保留，旧技术格式不在运行时适配。禁止删库/复制库、删除真实原文或将所有失效历史当空历史。不得先清数据冒充结构修复，须用原失败会话与全新正常会话对照验证。
**退出范围。** 不新增持久工作窗口、历史版本兼容层、通用验证框架、额外运行/摘要/承诺实体。不修改原 B95 作者原话保护或 R19 当前版本独立有效业务矩阵与三 wire 义务。2026-12-08 作者明确退出 R19 历史版本配对 A/B，不再以其为 B87 关闭条件；实际窗口整理的同源计量、真实多轮及保护义务不减。现有通用 RequestIR 边界及真实数据完整性、外部输入、容量/并发保护仍保留其独立必要性；内部不变量由同一生产机制成立，重复的内部筛选/拦截和独占无价值测试随重构退役。执行顺序、证据及范围统一由 R19 维护。

#### 20.8.7 单主 Agent 的运行控制与物理执行边界（2026-12-07，作者确认实施，部分实窗验收）

依据 B91 §7.6 与 R19 第10轮真实取消失败。逻辑 Agent 唯一不等于同步 I/O 占据状态进程。AuthoringAgent 仍为唯一 Run/轮/步/目标、命令顺序、事件序号、历史提交和终态 owner；每次模型执行使用现 BackgroundTaskSupervisor 下一个与 owner 链接、受监控的 Task，以及该次执行专属的一次性 CancellationToken。不复活旧 AgentRunServer，不新建监督树、调度器、数据表或中断框架。真实耗时的 Provider 准备/容量计量/流式传输进入 Task；现本地只读及暂定提案工具组仍由 owner 直接推进，尚未证明任意耗时工具均可立即中断。

- 取消：在真实 work/session/run 范围内绑定作者命令，owner 受理后直接通知该次 token；phase=cancelling 仍为 running/live。实际 Task 退出后按真实事实提交 cancelled，不把命令受理冒充终态。取消先于模型结果被 owner 接纳时不派发其后续工具；终态先成立时不再接受实时命令。异常退出独立记录失败。
- steer：复用 turn_id、goal_version，先持久化真实新作者原话，再中断旧执行；旧 Task 退出后使用新 token、当前历史继续同一 Run，不重置已消耗步数，不生成第二 Run。已发生的合法事实不回滚；旧目标未接纳结果不执行。外部版本竞争仅在实际 owner 处核定。
- 整理：Task 只计算和准备候选，实际采用由 owner 命令序和既有 expected_sequence/短事务与控制排序；取消/steer 先受理的旧 Task 不可再采用，已提交整理与后续终态独立。只在实际提交时发整理事件，不随结果重复提交。
- 退出、事件和查询：真实 Task ref/PID、monitor DOWN、实际并发的迟到分片、owner/token 异常退出是独立生命周期边界；不为理论非法内部状态重复防御。事件序号只由 owner 分配，前端按 run/sequence 合并实时与恢复事件并派生预览，中断时旧文本不再续接。查询超时不冒充不存在/空事件。退役测试专用同步执行路径，测试通过现生产异步入口。
- 实施/验收由 B91 §13.9 和 R19 最新记录承接；运行中重连、Task 异常和控制/整理竞态及完整资源生命周期仍欠实际验证，不代签整项。

#### 20.8.8 目标驱动执行、真实终态与资源边界（2026-12-09，作者确认，B91 待实施）

本裁决前向覆盖本包及 UA-01 中以固定普通任务步数、默认步数 grant、剩余步数或预算扩容裁决驱动统一主 Agent 继续/停止的旧规则；保留原历史证据及独立有效权限、容量、传输、事务和计量合同。不恢复 ADR-0037 已退役的 AgentRunBudget、Plan/Step 编排、Goal/DAG、预算审批及平行状态体系。

1. **执行是目标驱动的。** Session 仍是工作历史作用域，AuthoringAgent 仍是当前 Run 的唯一执行/命令/终态 owner。每次实际模型推理及其原生工具交换是逻辑 Step，一轮可以有 N 步；实际模型正常回复、继续工具交换、必要等待及终止由真实事实决定，不按累计步数触发。删除现 `@default_max_steps 8`、20 硬帽、普通任务 `max_steps`、`remaining_steps` 及相应无现役价值配置/投影/测试。不以更大数字、环境变量、用户设置或自动续开 Run 代替取消固定步数。实际步、物理调用、工具调用及 Token/耗时仍可按已有来源统计，不作默认停止条件。
2. **停止不等于目标达成。** 模型正常给出最终答复时结束本次执行；已交付内容及目标成果以真实结果为准，不将正常停止、部分交付、失败、取消、等待、资源受限或无进展冒充全部目标完成。可机械核实的成果用现有真实对象/裁决/交付判断；开放式语义任务保留模型原答复和可证事实，不为了逐步证明目标达成而增加模型评审、规划器或固定流程。明确未完成时如实展示实际进展及原因。
3. **继续与作者主权。** 真实工具请求在原授权内执行并供应真实反馈；可纠正错误可继续，不因次数自动结束。候选及时独立交付，作者可裁决；仅剩余工作确实依赖决定时等待。作者补充/取消沿 §20.8.7 owner、goal_version、真实输入与物理 Task 退出边界办理。作者明确限定本次工作范围的语义保持，不把它变成常规步数配置；具体表达按现役消费者核定，不擅自增加作者选项或权限。已结束 Run 不自动复活。
4. **仅保留真实资源边界。** 复用现 RequestCapacity、模型上下文及实际合法整理、TimeoutPolicy、取消和可证安全传输重试；受限时说明实际原因。固定步数并不是有限资源的证据。若确有新增成本/资源控制需要，先给出真实风险、资源口径、授权和必要性证据，不能以任意次数或独立预算框架替代。无进展按实际工具目标、来源/版本/覆盖、候选及反馈变化核定；先处理真实发生过的无进展反例，不将合法重复查证、不同章节读取、明确要求的不同候选或正在修正的参数一概拦截；不得借防御未知循环扩大架构。
5. **运行事实同源。** 复用 AuthoringSessionLog 段头、现 Interaction/TurnResult 与 SessionHistory 的 canonical 供应路径；实际停止/等待/失败/取消/部分交付及资源限制的必要结构化原因与归属在原真实事务内形成事实，作者页面与后续模型读取同源。后续实际请求能区分应用终止原因与模型正常输出，不伪造作者原话、模型回复或未发生的工具效果，不全量注入运行日志、旧会话目标或旧授权。具体最小字段先核现有契约与消费者，再实现；不新增历史表、事件账本或通用状态模型。

**阶段1字段落点（2026-12-09）**：沿现 AuthoringAgent 终态/等待事务，由实际状态变化形成同一 `transition_reason`（稳定 code，若实际存在则含 Provider completion/reason 或 timeout_kind）；写入现运行段 header 与 TurnResult.agent_run，并在同一事务追加 application provenance 的 `scope_update`，change_reason 为 `run_transition_committed`。其 `run_transition` 携带 run_id、原始 source_turn_ref、当时 goal_version、状态和该原因。它是历史状态变化，不是主动 Base、目标达成证明或新的授权；后继实际选窗保留该事实，不把它作为范围替换/压缩依据。正常模型响应原文不变；明确不完整的 Provider 响应保留实际已返回文本，另以系统失败通知呈现实际退出，不把截断说成完成。继续运行时当前段原因清空，过去已提交的等待记录仍是历史事实。缺少旧运行原因的历史不推测、不补造。长期合法退出仍按 B95 核定，不增全量运行日志供给。上述为本阶段落点；真实集成和桌面验收见 B91 最新检查点。

**P1 前向设计（2026-12-15，未实施）。** 见 [P1 交付协议设计](VS-00M-model-interaction-request-response-contract-pack.md#14-p1-内部起草与实际交付)。下方阶段 2 是原实现记录。执行历史保留配对调用和反馈，只有实际交付形成作者可回读的创作版本。下方暂存答案隔离与同组已确认稿件的区别见 [VS-00C](VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)。

**阶段2交付落点（2026-12-09）**：每个已闭合的真实原生工具交换，将其工具回执与本批实际产出的候选、可操作动作及可选真实公开叙事在既有 AuthoringSessionLog/Interaction 事务中一并提交；未提交不得通知或授予裁决。候选无公开叙事时 assistant_message.text 为空，不生成应用假话或虚假流引用；同批 ask_author 的真实问题仍是独立交互，候选不依附问题或 Run 终态。运行 owner 不累计候选，不维护 pending_artifact_refs 或最后整份结果；等待、取消、失败、正常收束不得再次投递已经提交的候选。现 AdoptionRepository 及 Interaction 仍为当前裁决权威，早期采纳/舍弃按同一事务办理，不写第二份状态；实际作者历史中原有重复交付及裁决由现权威投影保护，不改写历史。已提交作者裁决经现 SessionHistory.prepare_execution 在后续实际请求供给；已派发的请求不会被追溯修改。本阶段不增加重复意图判断、自动采纳或全量事件历史，模型明确生成的不同版本仍是不同真实候选。工具执行事实不再从模型调用次数推测，实际步骤与传输计量仍取现 canonical/telemetry。原 ui_cards 候选重复表达退役，当前实际 UI 直接消费已提交候选及 available_actions；验收状态见 B91。

**问答进度与主动范围（2026-12-14）。** 沿 [VS-00C 定稿](VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)，同组部分回答只保存进度，取代下方阶段 3 基线中逐题提交原话和裁决的做法。答齐前，暂存答案不得经问答进度、历史回查、查证或重开提前进入模型请求。整组提交后，后继创作请求保留每题和答复的对应关系，作品取舍以实际生效记录为准。

追问、候选试接、跳过、接回和答后续行的范围消息沿 `question_progress` 标明历史身份。问题进度不能替换原重议来源、底稿选区或目标授权。实际请求选择、整理覆盖与三类传输投影使用同一事件身份。新目标仍以实际作者提交为准。稳定的主创作角色指令保留创作准则，操作名称、调用条件与参数随本次真实工具目录供应。范围收窄后，不在系统指令中继续引导模型调用已经关闭的登记、交稿或提问工具。

**中断后的明确停止（2026-12-15）。** 作者从接回区直接停止时，沿原作品、会话及运行提交 `cancel`。仍有运行所有者时沿原有取消流程。无所有者时沿同一会话注册并从 `question_wait` 核定尚未结束的原等待，仅为结束原运行恢复必要状态。原问题随取消关闭，不重签题目、不把未提交答复变成决定、不新增暂缓或模型请求。接回继续回答仍走 `resume_questions`。下文关于补充会替换目标的记录描述现有 `steer` 行为。等待选稿时的普通创作补充以 [UA-01 已确认的处理原则](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)为准。现有实现与该原则的差异由 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一作者问答收敛2026-12-15) 跟进。

**阶段3等待与作者控制落点（2026-12-09，实际应用集成通过）**：`ask_author` 只在成功工具交换提交真实问题/动作/来源，回执携带独立 question_ref；多个问题分别交付，未答本身不阻止独立执行。`wait_for_author` 在同组工具交换完成后明确绑定当前尚未回答的 question_refs（省略则取当前所有未答，含同组先前提问），after_answer=resume 或 finish（2026-12-14 增加 `ask_next`，按[问答范围](VS-00C-creative-context-assembly-contract-pack.md)核下一项的要求原文）；非法、空或失效依赖只返回工具失败，不进入假等待。等待无 Provider Task；部分回答原子提交作者原话及该问题裁决，剩余必要问题未解决则不派发模型。finish 只表达当前剩余任务是收集实际答复、无需额外生成，且全部开放问题答复完成才以 author_answers_recorded 直接收束，不代签创作或采纳完成。运行中回答先提交该问题原话及裁决，再沿现 token/Task 退出边界中断尚未接纳的旧推理，保持其他问题及 goal_version；明确补充则递增版本、关闭旧问题并续行同一 owner；取消/终态关闭尚未回答问题，等待定时器按真实等待身份管理。问题裁决在现 AuthoringSessionLog 事务内更新其真实 Interaction，并追加 author_question_resolved canonical scope_update，供后继实际模型请求，不是主动 Base 或新授权。作者输入身份取 work/session/turn_id；同一提交的类型、内容、实际 run 与问题/动作/目标版本一致才返回已提交身份（无 live owner 不造状态），异内容拒绝，原写事务核身份未占用；不自动启动已结束运行或重派未确认 Outbox。无需新表、调度器、模型评审。保留真实采纳、运行控制与资源义务。实现采用两类原生工具、收集型直接结束和运行中回复沿现中断边界的具体技术取舍，实际业务集成及实窗证据见 B91，不以代码成立代签验收。

**阶段4无进展识别落点（2026-12-09，实际应用集成通过）**：仅对当前 Run 实际物理请求供应的相邻完整原生工具交换，以及当前已执行的真实回执比较。相同工具及实参、同源非空版本、相同实际内容/来源/覆盖/分页/状态，或同一明确不可以原参数重试的确定性校验失败，才产生同源 progress_feedback；工具回执原材料及真实身份不丢失。第一次确认性复读正常执行；仅在前一整个已供应交换均具有该反馈、无公开叙事，当前各操作仍分别与该反馈对应结果相同，且本次没有公开叙事、候选、问题交付、开放问题或等待时，才以 failed + no_progress 真实收束。末次真实工具交换及 repeated_calls（工具、实际当前/前次调用身份、unchanged_read/unchanged_rejection）与原终态事实同源提交，后继实际请求可知原因。不同参数、版本、分页、检索范围、新候选/答复/作者事实，或不确定重试资格/缺版本/过期材料不构成此判据；不以全部历史、同名目标、自然语言相似、固定次数推断失败。只处理上述可证相邻重复；不推断任意长周期交替循环或开放式文学目标达成，后续根据真实用例调整，不新增循环评估框架。实际已产生不同内容的同章候选不能仅凭章序判定无进展。已交付成果及原作者权限、取消边界保持，当前集成/实模/桌面证据见 B91。

**2026-12-10 作者明确现役与历史边界。** 不因历史旧会话数据不符合最新版本架构而兼容。历史运行记录证明当时已提交的事实，不自动证明最新版本存在缺陷；实际 Registry owner 是当前 live 执行与命令的权威，不复活旧 Run。撤回依据历史 B93 存量等待记录提出的读取时失活结算方案；不新增历史扫描、自动修补、迁移、兼容解析或专属验证。历史会话退出和作者真实内容保护遵循 AGENTS.md。当前版本若有真实运行退出、资源释放或后继事实供给问题，以当前可达行为、实际生产者/消费者和独立证据确定必要修复，不预设新结构或状态机制；当前独立有效的作者控制、真实终态及资源义务不变。
执行与独立验收统一归 [B91](../../../tasks/slices/B91-agent-turn-step-execution.md#目标驱动执行与固定步数退出2026-12-09作者裁决)。优先固定步数/真实终态及事实供给，再候选交付、等待与控制、真实无进展、桌面验收；现行来源、采纳、会话隔离、同源展示与资源回收义务不变。本节为现行产品/设计裁决及实施落点；阶段1–4的实际集成与阶段5的限域原生证据见 B91，不据此宣称开放式模型语义/文学质量全部通过。

**2026-12-10 现役观察协议减法（测试资产治理）**：旧 planned_exploration 聚合工具回执及应用计划读取 Scope 已无当前生产者，实际常驻开发库1647条 canonical 消息无此类型。退役聚合叶展开、父子观察资格继承、独立计划读取 Base 及压缩叶证据派生；不维护旧协议兼容入口。当前可用 Observation 只从实际供应的 tool/tool_result 原生 observation 块派生，来源身份、版本、实际覆盖和分页依该观察，资格撤销不因后来正向声明复活。Base 仅来自当前实际主动供给中已登记且实际可见的显式绑定。Compaction 直接使用真实观察的 source_refs/versions 与消息选择器，不补造材料。保留原作者数据、历史设计和原验收证据，不把缺少旧生产者等同删除历史数据；此裁决覆盖本契约历史聚合和计划读取描述，不改变当前真实原生读写、作者控制与三 wire 义务。具体实测及保留验证见 [B84 测试资产治理](../../../tasks/slices/B84-web-slow-tests-and-arch-debt.md#第三批旧计划聚合协议和固定结构测试退役2026-12-10)。

**2026-12-10 现役消息形状收敛**：依 B91 已实施的真实工具交换、Interaction 候选裁决和 run_transition_committed/author_question_resolved/author_decision_committed 作用域事实，退役旧 tentative_artifact、author_exit block 与 author_exit role。作者原话仍是独立 user/author；模型不拥有采纳、正式写入或伪造作者出口的工具。当前候选和运行状态只由其真实生产者提交，现行历史读取、供给、验证及三 wire 不再构造或接受这两个历史 block。常驻库1647条 canonical 消息中均不存在该旧类型，不改写数据。此前 G4/G5 旧结构用例及相应旧契约描述不再作为现役门禁；真实候选/作者裁决/等待/取消不变量继续由 Application、Persistence 与实际原生场景验证。

**2026-12-10 作者裁决：过时会话退出，不保留旧回执兼容。** 真实工具成功/失败统一使用 observation；旧 validation_result block、无工具响应拒收专用绑定、历史 hydration 和三 wire 兼容退役。application_notice 仅为 Compaction/Scope 在本次工作集派生的应用文本，不再是合法 canonical role。实际清理唯一含两条旧回执的 B94 合成验收会话，其余作品、稿件及会话原数据不变，原始日志和截图保留。此前 R08 旧协议和证据是历史事实，不再要求历史兼容或专属矩阵；现行工具身份、作者控制、材料资格与合法压缩保护仍由实际生产路径承担。详 B84 第九批。

**2026-12-10 现役构造与材料职责收敛**：当前 SessionHistory 装配实际创作 Run，已无旧专业阶段 Operation.prepare、旧 run envelope 续接、旧 Scope append/revision 及工具追加生产者；同步退役这些接口。2026-12-12 取消写后自动章摘要及其独立应用文本请求，保留作者原话、会话整理及回查。used_refs 在当前生产请求恒空且现行段头无此字段，删除旧声明与其专属验证；实际 Base 绑定、Observation 可见性/资格、候选材料真实校验以及实际请求引用审计继续沿现责任。讨论摘要生成输入、独立来源编码和范围计算等无消费者接口退出；当前仅保留对有效 v3 摘要的实际验证与读取，不恢复生成流水线。现库唯一 v3 形状记录的原文回查成功，但实际响应 hash 不符且段头缺少 run 状态，不将其认定为有效当前摘要，不为其补写兼容。该历史合成会话按 AGENTS 清理边界另核。

**2026-12-10 旧讨论摘要协议完全退出**：第十批关于 C8 存量摘要 hash 不符的判断经直接原始字节复核纠正：存储响应 hash 实际相符；问题是旧段头结构缺少现役 status，实际 SessionHistory.load_messages 后 Compaction.validate 返回 checkpoint_protected_or_repeated_message。按作者过时会话退出裁决精确回收该已退出合成会话，保留原始证据与其它作者资产。现有 20 个 checkpoint 均为 call_ids 原生工具覆盖，未有讨论覆盖或摘要存量；无现役生成者或读取消费者，故旧 DiscussionSummary 模块、discussion 字段、assistant 消息选择器、摘要原文分片与投影整体退出。保留实际作者及模型原文、完整只读工具组、适格旧 Scope 的独立覆盖与真实材料资格/原文回查。当前作者可见 checkpoint_created 事件的 covered_counts 仅含 tool_exchanges、scope_updates，不再表达没有来源的 discussion_messages；运行事件由当前 owner 发送，不加旧事件兼容。上文旧摘要协议的写入、读取及专属验收矩阵仅为历史设计，不再作为现役要求；B95 独立的长期供给、未解除责任与原文保护义务不变。详 B84 第十一批。

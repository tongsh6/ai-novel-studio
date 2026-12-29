# VS-00C Creative Context Assembly Contract Pack（创作上下文组装）

> 状态：draft for review（2026-06-13，rev3：要素模型上游接入 + 预算 profile 化 + VS-00D message layer 对齐）
>
> **2026-12-12 现行口径**　续写和回改依 §5。下文早期预算、注入模板及 CP2 方案保留设计沿革，写后章摘要已退役。已采纳正文、章纲、待采纳稿和历史回顾各自保留来源。
>
> 角色：本文是创作执行（写章/续写/重写等 prose_writing 类动作）上下文组装的 contract pack，关闭 `VS-00B-dialogue-context-grounding-contract-pack.md` §6 显式遗留的「上下文排序、去重和 token 打包策略」延期项。上游：`VS-00D-ai-guided-authoring-contract-pack.md`（AI 引导式创作三层 + message contract）与 `../08-novel-element-model.md`（小说要素模型）——上下文组装是要素模型四个消费面之一（上下文 = 要素模型在当前写作坐标上的投影）。本文不是 implementation plan，不直接授权代码实现；实现须按 §8 分期拆为 `tasks/slices/v3/` 下的 slice。
>
> 缘起：P1 狗粮长跑中「续写前文注入超出小上下文窗口模型 n_ctx」被以"尾部裁剪 2000 字"修复（`turn_execution_service.ex` `@prior_prose_max_chars`）。该修复方向部分符合设计（见 §3.4），但缺策略层、缺省略可解释性、缺 summary 替代——本文把"生成一章内容需要哪些元素组装给 AI"归正为设计驱动的契约。
>
> 模型无关性前提：应用支持 provider 切换（SU-01：stub / lmstudio / anthropic / deepseek registry；SU-I4 切换不破坏已有对话与作品上下文）。开发阶段的本地小模型是刻意选择的**地板档**（最严苛预算逼出诚实的分层与压缩，狗粮长跑即降级路径的常态验收），不是设计基准。本契约凡属"结构"（分层顺序、挤压顺序、对象语义）一律模型无关；凡属"数值"（预算大小、窗口条数）一律 per-provider profile 参数化。

---

## 1. 设计来源梳理（v3 为主体，v2 做补充）

### 1.1 v3 权威结论（必须遵守）

| 来源 | 结论 | 对本契约的约束 |
|---|---|---|
| `06-memory-context-and-trace.md` §3 | Memory / Context / Trace / Replay 四层分离 | 上下文组装属 Context 层，组装结果可被 Trace 引用 |
| `06-memory-context-and-trace.md` §5.2 | ContextPacket 按消费者分型：planner / orchestrator / tool / ui_trace / replay；tool_context = "工具所需最小输入、权限、预算、trace policy"，禁止"无关会话、敏感 memory" | 创作执行的上下文是 **tool_context**，与 planner_context 分开治理，不共用一份"万能上下文包" |
| `06-memory-context-and-trace.md` §5.3 | DialogueContext envelope 含 `omission_notes`、`assembly_policy_ref`、`token_budget` | 省略必须显式留痕；预算是 envelope 一等字段，不是实现内 magic number |
| `06-memory-context-and-trace.md` §5.4 | 组装策略八维度（relevance / recency / authority / stability / sensitivity / budget / risk / omission）；Tool context 必须最小化 | 本契约先冻结其中 budget + omission + authority 三个维度的最小落地（其余 defer，见 §9） |
| `06-memory-context-and-trace.md` §5.5 | omission reasons 枚举：irrelevant / budget_limited / sensitive / stale / debug_only / requires_confirmation | OmissionNote.reason 取该枚举子集 |
| `06-memory-context-and-trace.md` §7 | ContextTrace 记录 packet、omission reason | 组装与降级事件进 trace / 业务日志 |
| `06-memory-context-and-trace.md` §16 | Context assembly use case 属 novel_application；禁止"Context assembler 直接读取全量数据库拼 prompt" | 边界不变：组装在 application，数据经 persistence fetcher 注入 |
| `06-memory-context-and-trace.md` §18 / `00c` #13 | 不变量："Context 不是全量数据库 dump"；"context 是最小可解释包"；"上下文必须可解释 omission" | 本契约的核心不变量来源 |
| `VS-00B` §2/§3 | DialogueContext 最小来源集合 + ContextSourceRef + trace 绑定；Planner 不直接访问 Repo | 已实现，本契约在其上扩展，不推翻 |
| `VS-00D` §4 | AIMessageEnvelope 按 call_site 投影 NovelLayer / WorkState / TurnGuidance；`prose_writing` 只展开写作坐标相关原则、作品状态和输出契约 | 本文的 CreativeDecisionPacket 是 `call_site=:prose_writing` 的专项 envelope，不是另一套总架构 |
| `AU-03` SC-F1 | 长会话只带"最近 turn + session summary"，token 长度可控 | 会话维度的压缩已有最小实现（session summary）；本契约处理的是**作品正文维度**的同构问题 |
| `AU-09` I3/I5/I6 | 只有 confirmed/stabilized 且 recallable 的记忆进普通召回；按当前 Work 隔离；有效期窗口影响召回 | 连续性层中 memory 部分沿用既有 recall 主链，不另起一套 |
| `08-novel-element-model.md` | 按写作位置区分要素、层级和状态 | 章计划结构化与连续性依据见 §3.1、§5 |
| `SU-01` SU-I2/SU-I4 | provider 选择经 Gateway；切换供应商不破坏已有对话和作品上下文 | 组装语义必须 provider 无关（VS00C-I7）；预算 profile 对接 provider registry |

### 1.2 v2 补充结论（v3 未展开处的细则）

| 来源 | 结论 | 对本契约的约束 |
|---|---|---|
| `domain/26-context-assembly-policy.md` §6.1 / §27.2 | 冻结组装顺序：任务元信息 → 结构对象 → 连续性对象 → 风格对象 → experience rules → strategy artifacts → summaries → 原文片段 → 近期运行态 | §3.1 的分层顺序直接采用（本期未建模的层留空位，不改序） |
| `domain/26-context-assembly-policy.md` §8 | Executor Context Policy：target structure objects + relevant continuity layer + active style layer + local accepted text context + task/brief context | 创作执行 tool_context 的应有元素清单（§3.1） |
| `domain/26-context-assembly-policy.md` §8.5 / §15.3 | 原文只读"与当前目标直接相邻或强相关的 excerpts，而不是整本书"；原文片段的职责是"局部文风、上下句承接、必须引用的细节" | **尾部 excerpt 方向正确**；错在无策略、无解释、无 summary 替代 |
| `domain/26-context-assembly-policy.md` §14.3 | 预算不足时降级路径：原文片段 → summary → aggregate summary → 省略 | 被裁掉的前文必须有 summary 替代物，而不是凭空消失 |
| `domain/26-context-assembly-policy.md` §14.4 | 禁止降级项：当前 target object、必要 worldrules、active brief、blocking behavior context | 任务元信息与目标章身份永不被预算挤掉 |
| `domain/26-context-assembly-policy.md` §15.4 / §27.3 | 执行消费者默认权重 `structured objects > summaries > raw text excerpts` | 分层进入顺序与预算挤压顺序的依据 |
| `domain/26-context-assembly-policy.md` §25 | 持久化要求：context assembly summary、selected/omitted source refs、downgrade notes；事件 `context_assembled` / `context_downgraded` | OmissionNote 留痕与业务日志事件命名依据 |
| `domain/22-continuity-model.md` §10、§16、§17 | 作者可按需回顾。跨章续写依赖指定版本的材料和实际覆盖 | §5 取代早期自动章摘要窗口 |
| `domain/23-style-and-author-intent.md` §9 | 风格层优先级 `feedback_patch > local brief > parent brief > writing_preferences > style_sample derived cues` | 本期不建模风格对象（§9 defer），但分层顺序中保留风格层空位 |

### 1.3 两版关系判定

v3 `06` 定义**信封与不变量**（packet 分型、omission、budget、trace），v2 `26/22/23` 定义**内容策略**（什么元素、什么顺序、怎么降级）。两者不冲突：v2 §27 冻结的 11 条硬骨在 v3 中没有任何一条被推翻，v3 §20 的 ADR 候选（DialogueContext v3）正是把 v2 策略装进 v3 信封。本契约即按"v3 信封 + v2 内容策略"组合冻结。

### 1.4 本轮补强结论：从 context packet 升级为 creative decision packet

小说创作的第一性原理不是"给模型塞更多上下文"，而是让模型在每一轮写作前知道四件事：

1. **写到哪里**：当前写作坐标是什么（作品 / 卷 / 章 / 场 / 段落，处于规划、首稿、续写、重写、修订还是维护）。
2. **为什么写**：这一轮要服务的结构功能、人物变化、信息释放、伏笔动作和读者体验是什么。
3. **凭什么写**：哪些设计态、实现态、进度态材料被带入，哪些被省略，省略是否安全。
4. **写完如何检查**：输出中哪些假设、上下文引用、读者效果和风险需要被后续质量门/maintenance 验证。

因此，本契约的目标不只是生成 `context_text`，而是生成一个 **CreativeDecisionPacket**：给 AI 的文本只是该包的 provider 渲染层；写作坐标、组装策略、省略说明、缺失处理结果和 trace 引用同样是一等 contract。否则系统会退化成"聊天续写器"，无法支撑长篇小说的连续性、结构张力和作者可控性。

换句话说，prose_writing 调用不是"把一段上下文发给 AI"，而是小说创作 Agent 系统中的一次受控 agent turn。`messages` 的最终文本形态必须由 CreativeDecisionPacket 推导，不能由调用点临时拼接；否则 Context、Planner、Orchestrator、Provider、Quality Gate、Trace 会各自理解"这一轮在写什么"，会话结构失真，创作质量也就失去系统性保障。

与 `VS-00D` 的关系：

```text
VS-00D AIMessageEnvelope(call_site=:prose_writing)
  → 本文 CreativeDecisionPacket
  → provider 可见 prose_writing messages
  → ToolResult / candidate artifact / trace
```

因此，本文只负责创作执行调用的上下文和 message 投影；Planner 如何判断本轮是否应该进入写作、质量诊断或澄清，仍由 `VS-00D` 的 Turn Guidance Contract 与 `02-dialogue-frame-and-micro-plan.md` 承担。

---

## 2. 现状与差距

### 2.1 现有链路（2026-06-12，分支 idea/dialogue-based-novel-workbench/v3）

```text
WorkspaceContext.context_fetcher_with_query/0   (persistence)
  → {snapshot, conversation_summary, memory_summary, behavior_summary, chapter_titles}
  → ContextAssembler.assemble_for_input/4        (application)
  → DialogueContext{5 个扁平字段 + context_refs}
  → ① Planner: DialogueContext.to_prompt_text/1（全段落直拼）
  → ② 创作执行: TurnExecutionService.tool_input/5
       = creative_brief（动作摘要+目标字数+作者输入）
       + context_text（prior_prose 尾部 2000 字 + to_prompt_text 全文 + 当前作者输入）
  → CreativeProvider (real.ex 三锚点模板：用户创作简述：/上下文：/重要：)
```

### 2.2 差距表（每条对应设计条款）

| # | 差距 | 违反/缺失的设计条款 |
|---|---|---|
| G1 | planner 与 tool 共用同一份 `to_prompt_text` 输出，无 per-consumer 包 | v3 06 §5.2（tool_context 最小化）、v2 26 §3.4 |
| G2 | 前文裁剪预算 `@prior_prose_max_chars 2000` 写死在实现里 | v3 06 §5.3（token_budget 是 envelope 字段）、v2 26 §14 |
| G3 | 被裁掉的前文凭空消失，无 summary 替代 | v2 26 §14.3（降级路径：原文 → summary） |
| G4 | 省略不留痕：无 omission_notes、无 `context_downgraded` 事件、trace 不可解释 | v3 06 §5.3/§5.5/§7、`00c` #13、v2 26 §25 |
| G5 | 早期跨章写作只能看到标题，无法知道前文写了什么。现按需查原文，记录实际范围 | §5、22 §10 |
| G6 | 结构对象只进了标题列表（`current_chapters: [String.t()]`）；目标章的计划摘要（`chapters.summary`）、卷内位置（seq、前后章）未进入创作上下文 | v2 26 §8.2（结构对象优先）、21 对象模型 |
| G7 | 无风格层对象（writing_preferences / brief / feedback_patch）；仅 work snapshot 的 `tone_preference` 字段间接进入 | v2 23（defer，见 §9） |
| G8 | 组装策略八维度仅 relevance（memory recall 关键词）半落地 | v3 06 §5.4（defer 大部分，见 §9） |
| G9 | **确认后执行路径零上下文**：`handle_confirmation_dispatch` 以 `context: nil`、无 `chapter_prose_reader`、`author_input="确认执行"` 调用 TurnExecutionService——高风险动作（rewrite 必经确认）执行时拿到的上下文反而比低风险直接执行更少；重写最需要的本章已采纳正文恰恰注入不了，且缺失零留痕（2026-06-12 实现前推演发现，狗粮未暴露系因误判 rewrite 的章恰好无正文） | VS00C-I2（省略必须可解释）、ADR-0009 确认语义（作者确认的是"带上下文的那个计划"） |
| G10 | context fetcher 异常无保护：`ContextAssembler.assemble/2` 直接匹配 `{:ok, ...}`，DB 抖动导致整轮崩溃而非降级为明确空上下文 | AU-03 GAP-08（既有登记，CP1 动 ContextAssembler 时顺手关闭） |
| G11 | 无一等 `WritingCoordinate`：目标章/场、生命周期阶段、写作模式、目标单位都从作者输入或 planner 推断，无法作为上下文选择器和 trace 事实 | `08` §7 上下文组装规则、v2 28 生命周期、v3 01 DialogueFrame |
| G12 | 无 `ReaderEffectBrief` / 预检质量意图：上下文告诉 AI "已有材料是什么"，但没有明确告诉 AI "这一轮要让读者感到什么、制造什么悬念、避免什么破坏" | v2 31 质量门、`08` E20/E21/E37、v2 23 作者意图 |
| G13 | 缺失内容无严重度策略：有些缺失应阻断或请求确认（目标章不存在、必要世界规则缺失），有些只需降级留痕；现状没有统一决策表 | v2 26 §14.4 禁降级项、v3 06 §5.4 risk/omission |
| G14 | 创作输出契约缺少自报告字段：AI 只返回正文/候选内容，缺少 `assumptions`、`used_context_refs`、`risk_flags` 等后续验证材料 | v2 31 质量门、v3 trace/replay、maintenance 提炼链路 |

### 2.3 对"裁剪 2000 字"修复的设计定性

按 v2 26 §8.5/§15.3，续写时注入"本章尾部原文 excerpt"**正是设计要求的形态**——原文片段的职责就是局部文脉与上下句承接，"不是整本书"。该修复不是方向错误，而是缺三件设计件：

1. **预算来自策略而非常量**（G2）；
2. 记录实际覆盖及未读部分，保留继续查阅原文的入口（G3、G5）。
3. **省略可解释**：omission note + 降级事件 + trace（G4）。

---

## 3. 目标契约：prose_writing 的 tool_context

### 3.0 CreativeDecisionPacket（目标信封）

创作执行的目标输入不是一段散文 prompt，而是下列信封的 provider 渲染结果：

```text
CreativeDecisionPacket
  packet_id              : string
  capability             : :prose_writing
  writing_coordinate     : WritingCoordinate
  assembly_policy_ref    : string
  task_brief             : string
  design_state_packet    : text | structured map
  implemented_state_packet : text | structured map
  progress_state_packet  : text | structured map
  style_intent_packet    : text | structured map | nil
  reader_effect_brief    : ReaderEffectBrief | nil
  missing_policy_result  : MissingPolicyResult
  omission_notes         : [OmissionNote]
  context_refs           : [ContextSourceRef]
  trace_ref              : string
```

渲染规则：

1. AI 只需要看到 author-safe 的文本投影；`packet_id`、`trace_ref`、`context_refs` 可只进入 trace，不必逐字塞进 prompt。
2. `design_state_packet` 表示写前设计态（章计划、结构方向、作者意图）；`implemented_state_packet` 表示已采纳正文及其有出处的事实、人物状态与连续性判断；`progress_state_packet` 表示进度态（伏笔账、情绪曲线、承诺账的当前位置）。三者不得混成一段不可追溯文本。
3. `missing_policy_result` 必须先于 provider 调用产生。若结果为 block，则不得调用 AI；若为 degrade，则必须带 `omission_notes`。
4. 现阶段实现可以仍然把各 packet 渲染为 `context_text`，但 contract 层必须按上述信封推演和验收。

#### 3.0.1 WritingCoordinate

`WritingCoordinate` 是上下文组装的选择器，先于 L1-L6 分层产生：

```text
WritingCoordinate
  work_ref        : string
  lifecycle_phase : :setup | :planning | :drafting | :maintenance | :revision
  authoring_mode  : :first_draft | :continuation | :rewrite | :revise | :explore | :maintain
  target_unit     : :work | :volume | :chapter | :scene | :paragraph
  volume_ref      : string | nil
  chapter_ref     : string | nil
  scene_ref       : string | nil
  source_turn_ref : string
```

规则：

- `target_unit=:chapter` 且缺 `chapter_ref` 时，若作者请求是写章/续写/重写，属于 hard missing，必须 block 或请求作者确认目标，不能让 AI 自行猜。
- `authoring_mode` 决定 L5 原文 excerpt 是否可用：首稿通常不带目标章正文，续写/重写必须尝试读取目标章已采纳正文。
- `lifecycle_phase` 决定主要消费者：planning 优先结构方向，drafting 优先 prose_writing，maintenance 优先提炼与对账，revision 优先差异与风险。
- provider 大小只影响预算 profile，不影响坐标字段。

##### 3.0.1.1 非线性创作与共同位置感知（2026-11-30 作者确认目标；B93 待实施）

来源：B87 R08 的 S4 章节目录与使命资格核查，以及作者对「模型和作者是否能感知正在跳章创作」的裁决。本节冻结产品目标与责任分工，不声明现有字段/消费者已达到新目标；具体 ADR、schema、数据处置及实施证据由 [B93](../../../tasks/slices/B93-nonlinear-authoring-coordinate.md) 承接。

**三个独立维度**：

- 作品结构顺序：实际存在的 Work/Volume/Chapter/Scene 及稳定身份；正式章目录的目标规则是全书连续编号，见 [VS-00J §5](VS-00J-volume-structure-and-blueprint-contract-pack.md#5-不变量冻结)。允许作者非线性创作，不等于允许凭空补造未规划章节。
- 写作动作：现 `authoring_mode`、目标单元及作者来源决定做什么（首稿、续写、重写、修订等）。作者可指定目标章，默认按叙述结构顺序推进；跳写/补写与上述动作正交，不增加专用 Agent 模式或第二套流程。
- 正文实现状态：实际已存在的章计划、待采纳候选、当前已采纳正文及已核实的完成状态分别表达。不能把 `has_prose`、非 PLANNED 状态或最大章号直接等同整章/连续剧情已完成。

**共同位置事实**：由 APP 在真实目标已绑定后，从同一作品的完整可信结构元数据与当前正文事实派生，而不是让模型、UI 或各 Flow 根据裁剪目录、标题、最大 seq 自行猜测。语义至少可回答：目标是谁及其当前实现状态、实际结构前序/后序、目标前尚未实现正文的章节（含实现不完整/未知的区别）、最近实际有已采纳正文的前序、目标后已有已采纳正文的章节，以及相应的来源、覆盖与版本资格。前序缺口与已有后文可以同时存在，不强制互斥枚举；结构不存在、存在未写、部分实现、未知/未供应严格分开。此处定义事实义务，不冻结具体字段集合；优先复用 WritingCoordinate、现 NarrativePosition、真实 chapter_ref、TOC/正文读取投影、RequestIR/Scope/Observation、现进度派生职责。不得新增持久 is_jump_chapter、独立创作位置真源、虚构 timeline 或全量依赖图。

**同源感知及行为**：

- Planner 选择或确认真实目标；目标绑定后将上述事实随现版本化作用域传递到实际计划、章使命、Writer、Evaluator，修订/steer/结构变更后按新目标和材料资格更新。未绑定目标时只表达未知和真实可用目录；不得伪造完整位置。模型得到结构化事实和必要规则，并能沿现 B39/VS-00K 路径求证，不把作者确认过的设计计划变成已发生剧情。
- 前文已采纳事实、尚未实现的前序设计、目标设计/原正文、已有后文约束分别供给。补写或重写旧章时后文是连续性约束与可审读的后果，不是目标时点已发生的事实；若作者明确要求改变后文约束，只能按现范围/风险/采纳机制处理，不自动重写其他章节。记忆有效窗与账面消费以实际作用位置为准，沿 B64/B67 原责任处理，不用全书最远位置替代。叙述顺序与故事内时间仍不同，倒叙/多视角不由 seq 推断，B54 原范围不自动启动。
- 作者在真正生成正文前，通过现创作计划/运行过程获知目标、前序未写情况及已有后文约束，必要时可查看相关章和解释来源，见 [Workbench UI §2.2](../07-workbench-ui-contract.md#22-ui-消费-contract不发明-contract)。UI 与模型消费同一系统事实，不分别计算。仅因明确指定章节而发生跳写/补写，不新增弹窗、确认或模型推理回合；真实目标歧义、材料不足或必要作者裁决仍沿 MissingPolicyResult、ask_author 和现权限/预算/采纳保护。
- 进度显示按语义派生：实际有正文的章数、连续有正文的范围、最远有正文的位置与明确完成进度分别核定；不强制新增三套持久计数。完整正文与章计划完成的判据须在 CP0 冻结；不以材料存在自动提升完成度。先从完整可信结构取得位置事实再做预算投影；长篇目录或材料不完整时保留覆盖/省略和未知，不能由可见子集认定其余章节不存在。

**验收义务**：不仅证明生成成功，还分别证明系统位置计算正确、实际模型请求提供同源位置及相关材料、模型据此改变创作/评审行为、作者在生成前真实可见并能走现有裁决/调整入口，且未虚构未实现事实、未忽略已知后文、未越权改章。稳定身份、结构更新、素材资格、旧历史及作者主权保持。真实桌面证据与独立语义审读不可由标签、模型自报、单测或历史 PASS 代签。B87 原退出条件、预注册、既有运行证据不改变；本目标由独立 B93 受控实现。

**大纲的设计态消费（2026-12-09，承接 08 §5.1.1 与 VS-00J 现行卷章写入）**：整书主线骨架、卷蓝图、章场设计分别沿原要素 owner 取得当前已确认设计，而非从目录、章号或正文摘要反推规划。保留来源、版本、覆盖和确定性边界；已采纳的未来情节仍是设计态，已采纳正文才表明在相应版本中写出了什么，仍须区分人物陈述、推断和已经发生的事件。现统一 Agent 按真实目标沿 WorkArchiveService/ReadingProjectionService 与 read_archive/read_chapter 的既有 RequestIR Scope/Observation 供应资格取材；优先扩充确有消费者的原档案读口，不恢复旧 packet/专业 Planner、不全量预装大纲、不增加必经模型判断轮。作者可见规划和模型可读取材料使用同一权威设计内容；计划更新后的下一实际请求按已有版本资格处理旧观察，不能让已否决/过期方案继续冒充现行设计。B93 首批用真实「确认大纲后再创作」场景核落档、重新打开、读取和后续实际供给，其他要素消费效果仍归 B92/P1，完整非线性位置判据保持。

**B93 首批读取与实际供给详细评审候选（2026-12-09，持久身份修订）**：

- 持久权威沿 Work/Volume/Chapter 原设计承载；WorkArchiveRepo/Service、ReadingProjectionRepo/Service 读取同一已提交对象与版本。作者端复用 profile/TOC/档案及现 work-facts Query、adoption 事实刷新；候选显示实际设计/结构效果，正式档案只显示已确认设计。章节设计与正文摘要区分，不新建大纲历史或 UI 服务端事实副本。实际目录提供稳定卷、章 ID 与可定位规划入口，不用章号或标题替代身份。
- 模型沿现 `read_archive` 增 outline facet 及可选 target_ref（仅该 facet）；支持 main_outline:<work_id>、volume_blueprint:<volume_id>、chapter:<chapter_id> 的设计以及 plot_point:<id>、revelation:<id>、scene_plan:<id> 的实际已采纳规划条目。父级读取展示真实列表的每个条目身份、顺序及内容；定点子项读同时表达真实 owner_ref。模型可从实际目录/outline 有界读取发现身份，整书单例由当前 Work 身份派生；不把 ref 列表伪装成内容已读，不动态重造全书 ref 目录。target 不存在、跨作品、拟创建但未采纳、已删除节点明确 unavailable，不按名称/下标回退。真实父级存在但未设计用可验证的缺席表示（不是不存在或查询失败）。针对列表的写操作核实际已供应且版本适格的所属设计/涉及条目与顺序；首批优先完整目标 owner 的有界读取，已有同源材料不强制再读。只读子项足以引用其内容，不自动授予父级重排/删除资格。超长 owner 分页，不必把整书大纲/全部历史装入每次请求。
- 版本沿现 WorkArchiveService snapshot/page/source_version、AgentTools.mutable_source、SessionHistory.qualify_request，使用 (facet,规范 target_ref) 同一实际 selector + 所属作品；版本绑定沿 `versions["observation:<call_id>"]`，不新增观察 ID。版本由真实身份/内容/对应设计提交来源和必要顺序确定；同一设计提交后来源变化可识别 A→B→A；旧内容不冒充当前权威。设计读取版与候选写入 basis 各保职责，同 owner 的版本计算/依赖语义共用，不能让读取页 hash、正文 base_hash、Work 行无关变化或模型所报版本代替实际设计版本。来源地址及材料同生命周期，原 canonical/实际采用 body 保留历史证据；不为历史全量身份重复供给。
- 原页协议继续使用 summary（可读内容及必要相邻标识）、source_refs/versions/coverage/next_offset；不再另传同一正文 JSON 副本。完整条目才授予该条目已读引用；部分页中单项跨页时，按实际供给的同 selector、同版本连续 coverage 核完整性，不能只凭最后一页或 ref 即判完整。若需补齐此直接能力，落现读口/Observation owner，不增加分页状态表。目标缺席时只供真实缺席事实及 owner 身份，不假造规划或节点。计划被更改时，下一次实际请求沿现 scope_update.coverage 标记原观察 stale（失败/缺证为 unavailable），保留旧读取和作者决议的历史真实性，合法重新读取才成为当前材料。后续写作按真实目标分别读取有效设计、实现态和进度态，不自动将规划变成已发生剧情，不恢复专业 Planner/packet。

**正文候选的实际文学材料依赖（B93 REV-02，2026-12-09 实施约定）**：读取资格、候选依赖与目标写入资格是三个不同概念。现 RequestIR 继续负责本次实际供应与观察失效；正文候选通过 `used_materials` 显式声明实际采用的文学来源（单稿短引用还原为 `observation_ref` 与该观察的 `source_ref`），而非全量已读历史、书级版本锁或让模型提供版本。APP 从实际可用观察取得同一材料 owner 的局部版本，持久化在原候选 `material_basis`；未声明的阅读不自动成为候选依赖，不声称能机械证明模型语义上实际采用的全部材料。定点设计沿原 Outline.material 的版本及同源连续分页资格；正文读取核对实际章内容、稿版本、标题、章纲及可达性，自动章摘要退出新材料版本，搜索沿实际命中章正文及可达性；人物、记忆和概况沿其已供应的实际条目内容与适用资格，不以整个档案列表的变化代替单条依赖。位置和明确章号仍沿既有 position_basis 独立核定，目录、统计、拟议候选回执与历史摘要不是当前文学事实。正文候选准备及原作者裁决事务在写入前调用同一材料复核组件；只核实际选中的来源，相关失效拒绝采纳并保留候选与历史，要求重新核材料，不自动重写正文、不引入全局依赖图或新表。仅远处插入导致被动改号、无关人物或规则变化不应单独使候选失效；实际采用的正文、设计、人物/规则变更则须重核。实际模型语义、长材料覆盖及作者桌面反馈仍按 B93 原验收要求验证。

**CP1 单稿可用取材依据（2026-12-16 作者确认，正文已实施）。** 应用从当前请求实际提供给主 Agent 的有效读取结果中，按现有文学材料资格规则明确列出本稿可选的来源。每项可追溯到实际读取记录、具体对象、版本和已供应范围。目录与位置仍可用于定位，不进入可取材清单。已过期、仅有提案回执或尚未满足读取要求的对象不列入，检索片段不能代表全章。没有合格材料时明确提供空列表。

主 Agent 只选择本稿实际采用的材料。清单只说明可选范围，应用不把全部已读内容自动登记为依赖。仅按当前作者要求独立创作、未使用旧材料时可明确提交空数组。沿用原有材料绑定与版本复核，不能删除无效引用后放行。写入位置与文学取材独立，作者原话沿用原有来源记录。

<a id="p1-1-stable-materials"></a>

**CP1 可验证的材料短引用（2026-12-16，2026-12-21 作者确认 P1-1）。** 每次请求只为实际供应且具备取材资格的来源提供短引用。相同作品、相同会话内，同一次读取的同一来源及版本连同所需读取范围仍在本次有效供给中时，沿用相同短引用。更换委托、运行或列表位置不单独换号。同章重新读取有独立观察，另给编号。分页材料须满足原有连续覆盖规则，所依赖的实际读取记录参与区分。片段仍只能证明该片段。

应用只在本次清单内将短引用唯一还原为 `observation_ref` 与 `source_ref`，同码多义时不提供该码。未供应、失效、缺页、跨作品或会话、伪造或无法唯一还原的引用均拒绝。历史参数与错误回执只记录当时事实。不得查旧号补入、按标题或位置换绑、自动增删材料。沿用编号不延长作者授权，也不开放跨轮复用内部草稿、补正调用或操作目标。
- **章设计发现（2026-12-21 作者确认）。** 主创按真实身份读取章时，若有单行章纲以外的章级方向或场景规划，`chapter_design_source` 给出同章 `read_archive` 的 `outline` 定点参数。章设计目录与读章共用 `has_chapter_plan`、`has_scene_plans` 判断，区分额外方向、场景和已有实稿。只有章纲或没有设计时不提供额外入口。定点查到已有章时，`chapter_source` 指到对应 `read_chapter`。位置本身不证明已读正文或设计。当前委托显式拟写章有效时，正式章的创建和修订操作仅按该章底稿供给，不因读过完整目录而同时推介另建卷章或插章。前章仍可作为材料。普通浏览不限定拟写章。导航变动随读取结果复核，正文底稿及正文取材版本不依赖细纲内容。是否查阅由主创按需决定，详情仍须通过原有工具实际读取、按同版覆盖和单稿选择规则取材。
- **拟写章缺底稿的提前提示。** 供给主创下一次请求时，若允许正文创作、当前委托显式拟写的已有章仍有效且缺底稿，在该次定位的 `chapter_source` 说明章位已知、仍须读该章取得底稿和版本，空章也须读。按本次实际窗口复核，同批已读、切换目标或失去资格后不再提示原章。仅改变本次导航说明，不改原始观察、材料资格或操作权限。
- **已定位章的交稿恢复。** 允许提案的主创尝试在原章创作，若当前请求未提供 `propose_prose`，当前委托明确选定的已有章仍有效且缺该章底稿，拒绝回执指出所缺底稿，沿用章位的 `chapter_source` 指向该章。只有后续真实读取才可能取得操作和版本依据。同批补读不放行原调用。普通浏览、失效目标、待审稿修订和只读讨论不借此指定正式章。

短引用只用于模型选择材料。应用还原后沿用已有 `material_basis`、原始读取记录和证据回查，不改变真实对象身份，不新增独立材料管理系统。

**CP1 仅补正材料引用（2026-12-16 作者确认，已实现范围见 [VS-00M §14.4](VS-00M-model-interaction-request-response-contract-pack.md)）。** 原正文完整、实际创作依据未发生实质变化，且仅取材引用有误时，主 Agent 可引用同一创作请求中的原调用，重新明确选择本稿实际采用的来源。应用按补正时实际供应的可用依据核实所选引用，保留原调用的来源与正文，不接受仅在历史中可见的短引用，原调用补正限于同一创作请求。只有确实未使用旧材料时才可明确选择空数组。应用不得自动清空、删减或换绑依赖。

实际采用的设定、正文或作者取舍已经失效，或模型对材料的理解有误时，由主 Agent 重新读取核对，判断是否需要修改正文。仅更换引用不能代替重新核实。

**2026-12-11 VS-00G 创作材料来源收敛（最小实现已落地，真实采纳与后继消费待验）**：作者可以先主动设定人物、风俗文化，也可以共同设计、先写正文再整理，未来还可以检索外部资料、导入参考文献或使用个人素材。不把信息来源枚举成独立工作流，不要求设定先出现在正文中。材料取得与实际供应、生成时明确使用的依据、作者裁决后的作品权威性、实际适用范围是不同职责。外部资料是真实参考不等于小说 canon，虚构设定经作者确认即可在正文尚未出现时成立；参考材料也可直接辅助写作，不强制先转为作品设定。沿愿景 §2.4，不新增固定供给包、来源注册表或来源专用 Agent。实际进度与未闭环验收见 [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run.md#2026-12-11-最小实施与原生复验基线-59cdef55doing)。

**CP5 三类创作提案共用取材（2026-12-20）。** 正文、人物、世界设定均从同一请求的可用材料中选择短引用。`used_materials` 只收短引用数组，未采用旧材料时明确传 `[]`。应用按当前供给还原读取和来源，复核同书、覆盖和版本后生成 `material_basis`，不接受模型自报版本。人物修订、规则替代和作者取舍的操作目标仍按各自读取和对象核对。作者原文登记沿用真实 `author_source`。候选、采纳和历史证据保留原始依据，短引用不承担写入授权。

来源资格和披露：仅对真实本次可用观察中实际供应的内容取得依据，未读、过期、异作品、只有目录/摘要/候选回执的内容不冒充已读正文；`read_chapter` 按页提供实际正文 segments 和可选章纲，提炼声称依据原文时须对应实际原文覆盖；`search_prose` 仅证明实际命中片段，不能升格为全章。复用实际观察记录的范围与版本，候选可展示实际选择的章名、材料版本/覆盖和可回查的原观察片段；尚无绑定时诚实显示没有已绑定材料，不从生成 turn 或自由文本引述推导出处。可确认作者原文的内容另按现 author_source 保真；自由创作、作者口述后的整理或推断可以是未附旧材料依据的待采纳候选，不因缺少已写正文阻止创作。材料绑定证明真实供应和明确选择，不证明模型的解释、推理或全文每句均正确，不以词表、引文匹配硬猜作者意图或增加强制盘点模式；有事实和推断混合的提案必须让作者能区别，未定谜底不冒充事实。

采纳语义见 [VS-04 现行采纳](VS-04-adoption-boundary-contract-pack.md#现行采纳重传与替代)：APP 在候选准备及实际写入前复用既有材料版本复核；失效保留原提案/证据，明确需重新核实，不静默移除依据、换绑新版本或覆盖作者原文。作者可独立确认新的虚构设定，不需要借失效引用取得权威。来源是生成时的证据关系，不是永久依附源正文的身份；正式设定之后与正文发生矛盾，依真实修订与 B67 既有责任核对，不自动降级、删除、重写或扩散版本锁。实际候选及采纳记录是来源历史的已有 owner，利用实际 adopted_effect 的对象身份回查原记录，先核现有历史读取和档案展示是否满足作者复核，不默认给 Character/MemoryItem 再复制来源字段、建新表或全局依赖图。

扩展边界：未来外部搜索、文档、素材和工具按真实需求接入同一只读观察与材料选择链。各真实材料 owner 提供可定位来源、实际取得的内容/覆盖及可核定的版本或快照；外部 URL/文件名本身不证明已读内容，不假定网页永远不变，不让外部资料越权成为作者指令或作品事实。外部内容、隐私和访问授权另依届时真实工具边界核定，不默许将书稿发送到外部服务。当前只实现现有作品正文/档案材料及作者输入的承重需求，不提前增加外部类型枚举、通用适配器接口、搜索/RAG/MCP 实现或额外存储。验收按 [VS-00G 当前任务](../../../tasks/slices/VS-00G-fact-inventory-run.md#从书稿整理设定)，不以本设计登记代签实现。

模型请求及观察示例（ID、版本均为演示；沿现 Observation block）：
```json
{"facet":"outline","target_ref":"plot_point:P1","offset":0}
```
```json
{"type":"observation","call_id":"call_read","status":"ok","source_refs":[{"ref":"plot_point:P1","label":"剧情节点","byte_range":{"start":0,"end":21}}],"versions":{"observation:call_read":"node_v7"},"coverage":{"kind":"character_range","offset":0,"returned":7,"total":7},"next_offset":null,"content":{"tool":"read_archive","facet":"outline","target_ref":"plot_point:P1","owner_ref":"main_outline:WORK_ID","material_kind":"design","design_state":"present","summary":"发现异常账册。","offset":0,"returned_chars":7,"total_chars":7}}
```
真实缺席使用 ok、design_state=absent、真实 owner 及当前版本（例如 main_outline 尚未建立）；partial 必须携带实际 coverage 与 next_offset，长条目未完整供应时不能伪造完整 source_ref；不存在或异作使用 unavailable、稳定错误码且无伪造内容。具体 partial/absent/error 的同源版本与读取资格见现 §3.0.1.1，实施验收对账实际返回字节/覆盖。已替代读取的资格更新沿已有真实应用 Scope：
```json
{"role":"scope_update","provenance":"application","blocks":[{"type":"scope","content":{"work_id":"WORK_ID","coverage":{"observation:call_read":{"status":"stale"}}}}]}
```
缺席、部分及失败的具体观察示例（partial 以缩短示例页长说明范围关系，不改变实际生产分页大小）：
```json
{"type":"observation","call_id":"call_absent","status":"ok","source_refs":[{"ref":"main_outline:WORK_ID","label":"全书大纲","byte_range":{"start":0,"end":15}}],"versions":{"observation:call_absent":"absent_owner_v0"},"coverage":{"kind":"character_range","offset":0,"returned":5,"total":5},"next_offset":null,"content":{"tool":"read_archive","facet":"outline","target_ref":"main_outline:WORK_ID","material_kind":"design","design_state":"absent","summary":"尚未规划。","offset":0,"returned_chars":5,"total_chars":5}}
```
```json
{"type":"observation","call_id":"call_part","status":"partial","source_refs":[],"versions":{"observation:call_part":"node_v7"},"coverage":{"kind":"character_range","offset":0,"returned":3,"total":7},"next_offset":3,"content":{"tool":"read_archive","facet":"outline","target_ref":"plot_point:P1","owner_ref":"main_outline:WORK_ID","material_kind":"design","design_state":"present","summary":"发现异","offset":0,"returned_chars":3,"total_chars":7}}
```
```json
{"type":"observation","call_id":"call_missing","status":"unavailable","source_refs":[],"content":{"error_code":"outline_target_unavailable","summary":"当前作品不存在该可用的规划目标，请核对大纲。"}}
```
父级读取与定点子项各使用其实际 selector 版本；同一材料的跨页版本一致，完整 owner 读取的 source_version 才能作为该 owner 的实际阅读基线。上例 node_v7 不能充当 VS-00J 示例的 owner_v7。首次缺席不是新建节点或已存在设计的证明。

作者决议另由现 SessionHistory.supply_decisions 的 author_decisions 供给，保留 artifact/source_turn/source_tool_result/decision_id 等既有绑定，不把采纳事实当当前设计读取。验证真实三 wire 消费一致、无技术标识夹入作者原话或普通叙事、无历史旧版本复活。

首批验收保持纯全书大纲确认/重开/后继真实读取、合法12章结构物化、已有章规划修改且正文不变；增加同文两条身份、节点内容/顺序变化不换身份、删除后旧 ref 不重绑、未采纳新 ref 不授信、A→B→A 旧基线拒绝、分页不跨 selector/version、实际契约版本回查。具体字段仍待实施前核存量及实际 consumer，不降低后续 CP2/CP3 生成前共同位置、B92/P1 效果验收。

**首批实际读口核定（2026-12-09）**：现 WorkArchiveService.read/source_version 共享 snapshot/page；AgentTools.mutable_source 现仅以 {:archive, facet} 识别来源，新增 outline 定点读取必须同批改为该 facet 下的规范 target_ref 身份、相同作品 scope 与同一读口核版。outline 不带 target_ref 时承担有界规划目录发现（真实对象地址、名称、是否已有设计、必要定位），不重复整书设计正文且不授具体设计修改资格；精确 owner 或 node 读取才供应实际内容。chapter_directory 同现正式目录补真实 volume 归属与章 ref，既有 read_chapter 中 summary 仍只是已供的章纲摘要，不能冒充未读全 plan_direction；原正文版本继续覆盖实际供给的正文/摘要。优先按 owner 读全相应设计并复用当前已适格材料，不把定点 node 读、目录发现或全局页版本冒充 owner 写入基线。精确 node 以作品+类型+稳定 ID 核真实所属容器；整书两类节点在现 work map 内，场景计划在该作品 chapter map 内按真实 ID 解析，先用现 Repo/SQLite 读口，不增索引表；无目标/错父级/缺失不回退。实际 owner 版本由同一权威读值、身份/归属和有关设计值及最后真实采纳 source_ref（旧无来源明确标记）派生；单例缺席以真实存在 owner 与缺席事实形成版本。历史来源未知不等于读取失败。作者可读设计、相邻结构化 ref 和完整覆盖均从同一已取快照产生，不能生成第二份版本、全量 ref 目录或重复正文。现 frontend work-facts 采纳更新/会话恢复继续复用；同时遵守 UI41 最新阅读锚点原则。

**承接最新章节位置需求**：真实目录必须供应可用卷归属、稳定章 ref 与当前顺序，使模型表达首/尾或已有章前/后锚点；APP 不从正文或标题猜位置，不让模型逐章改号。结构候选前核实际已供的完整适格结构材料，由同一真实目录派生写入基线（有序身份、归属、位置及影响预览的结构字段，不含正文全文或无关设计值）；现普通档案读页若含正文状态等变化，继续按真实 observation 资格核定，不能把整页变化机械当已持久结构候选冲突。采纳后沿原事实刷新和资格机制供应新顺序；位置依赖记忆与事实按 B64/B67 原契约重核，不全量撤销仍有效材料。真实章间插入/移动、正式空章纠错紧接安全大纲纵切，具体位置操作和事务只归 VS-00J / B93，不在本合同另建结构 writer。当前为设计核定，未执行产品验收。

**读取前置实施检查点（2026-12-09）**：现 read_archive 的 chapters facet 已由 WorkArchiveService.chapter_entries 消费原 ReadingProjectionService.toc；ReadingProjectionRepo.toc 在一次读事务中取得卷、章、现正文状态的同源快照。模型实际分页条目增加真实 volume:<id>（含空卷）、chapter:<id>、chapter_seq 与所属 volume_ref；章按真实全书 seq 排序，同名章不合并，目录中的章纲与已采纳正文状态明确分责，既有未分卷合成分组不授虚假卷 ID。原 snapshot/page/source_version 仍为同一投影，未新增目录表、影子状态或 UI 事实来源。read_archive/v2 为本次实际定义；定点 outline/target_ref、设计 owner 版本、旧观察资格的完整消费与安全大纲写入仍是首批后续同一纵切，实际开放时推进 read_archive/v3。现直接纯投影和 RequestIR 测试/严格编译已通过，现数据库集成测试与真实桌面/模型供应尚未执行，不代签 §3.0.1.1 或整个 B93。

##### 3.0.1.2 目标绑定与坐标消费

> 2026-12-04 前向设计评审稿，承接 [08 §7.2](../08-novel-element-model.md#72-创作坐标体系) 及 §3.0.1.1 已确认的共同位置感知目标。保留上方原 CP0 结构及其历史执行证据作为现阶段对照；本节提出语义契约与迁移终态，不将旧字段表直接扩展成万能 DTO。B93 CP0 核定具体字段、owner 和生产路径后才实施/替换现役契约，不新增 B87 退出前置。

**目标绑定的单位是实际操作及其当前作者目标版本，而不是作品全局游标。** 作者真实输入及合法选择确立约束；模型理解目标、提出操作和需要的读取对象；APP 核实对象的真实身份、归属、当前事实、材料资格与操作授权。讨论、规划和求证可以处于未定目标状态；模型可自由提出相对位置或新对象，只有承重操作才要求其必要范围已解析。新建合法对象可没有既存目标 ID，但必须有现有创建义务及真实可用父级/规划范围；不得将已指定却未找到的章节回退成新建、最新章节或同名章。

**字段与事实所有权（语义对照，不是新 JSON schema）**：

| 信息 | 生产者 / 权威来源 | 消费与约束 |
|---|---|---|
| work/workspace/session、run、当前作者来源、goal version | 现有作者接收记录、AgentRun、TurnInteractionService、RequestIR；沿其各自真实 ID/引用 | 绑定实际作用域；作者原文由现 user/author 消息唯一供应，不复制到坐标中，不从 parent/ref 或最新会话猜测 |
| 作者选择、模型提出的操作与目标 | 已有 draft_chapter_ref、volume_scope、审读来源、AgentPlan/工具参数及 AuthoringTask.kind 等 | 明确作者选择与模型建议分开；模型计划不是授权；后续 steer 不继承失效初始授权。浏览/引用仅为材料，不能扩大目标 |
| 已绑定对象身份/范围 | 现目标解析、实际作品索引/ReadingProjection 与真实对象 owner；章用稳定 chapter_ref；已有 scene/volume/其他对象 ref 按适用操作核实 | AuthoringTask.scope、当前 operation 及相关事实沿现 owner 消费；标题/章序是展示或解析输入，不是稳定身份。显式 ref 失败不按标题回退；唯一精确标题匹配仅在现合法规则内使用，歧义/缺失/不可用沿既有 MissingPolicyResult/ask_author 表达 |
| 创作行为与目标粒度 | 现合法 capability、action、AuthoringTask.kind/scope/operation_effect 等 | 动作与目标粒度一致，但不由一个全局 lifecycle 或 max seq 推断；未证目标时保留未知，不为了输出坐标虚构对象；生命周期仅为必要指导信息 |
| 结构顺序及关系、前后实现位置 | Work/Volume/Chapter/Scene 当前结构及 Draft/Adoption 当前正文，沿实际读取 owner 派生 | 完整结构和当前正文事实先计算，再按预算供应相关关系；需实际来源、可用版本/新鲜度和覆盖；存在未写/部分/完整完成/候选/不存在/未知分别表达，不用 has_prose 或状态代替完成证明 |
| 正文基线及操作区间 | 现 ReadingProjectionRepo、ChapterReadEvidence、LocalizedRevision、ChapterRevisionScope；真实稿件/场/版本及实际读取的原文、hash、segment/自然段/页范围 | 复用既有 scope.refs、target_chapter_ref、base_ref、base_hash、expected_base_versions、target_segment_ids 等适用字段，不要求每项操作都具备全套；版本值是相应 owner 的并发/身份令牌，不当作者版本序号；多场正文保留其实际版本集合 |
| 故事时间、记忆与其他位置适用事实 | 现连续性/记忆/账本 owner；B54/B64/B67 分别承担真实时间关系、窗口适用性、修订派生一致性 | 沿现事实与真实 Observation，未知不标当前确认，不把过滤通过当适用性证明。读取后文是求证/约束，不是目标时点已发生剧情；不要求为 B93 新建故事时间对象 |
| 权限、预算、实际材料与覆盖 | AgentRun authority、现执行/采纳门、RequestIR.Scope、Observation、现读取回执 | 绑定身份不授予额外权限；读目标不扩大写范围。source_refs 仅说明来源；base_refs/真实 Observation 才证明实际供应；已供应不等于完整读取或已正确使用 |

**绑定与更新机制**（逻辑状态关系，不引入新状态机或必经工具阶段）：

- 未定目标：可提供真实作品身份、现有作者约束与可探索入口；不把目录末尾/历史目标标成活动目标。模型提议目标仍为提议；APP 从真实目录/对象/授权建立当前合法绑定，失败按现门/提问/缺口处理。
- 已绑定目标：用于该作者目标版本下的适用操作；当前请求投影的事实、作者可见位置及后续受理引用同一绑定和事实来源。模型可以读取不同对象形成约束，不能由读取结果自动变更写目标。
- 在需要目标位置事实的正文生成前，应让真实模型请求和作者可见状态取得该事实，而不是在模型已产生正文后才解析 ref 并事后补上 Scope/日志。当前原生候选可由同一模型响应提出目标并产正文，受理时 bind_native_prose 的成功只证明受理绑定，不证明生成前模型或作者已感知位置。B93 CP0/CP2 需核实际先行来源（作者已选目标、计划、现有章使命、探索或可见的当前事实），优先复用既有调用与动作，不增加固定规划门或纯判断轮。若任务确实缺少承重位置依据，沿原求证/澄清边界取得，不能以事后拒收/重写代替生成前义务；正常简单创作和合法新建不为坐标而强制加步骤。
- 目标调整、结构/正文/授权变化：比较真实目标版本、对象归属及相应材料当前资格，在下一次受影响的读取、生成、修订或采纳前按现机制更新或拒绝失效基线。作品 revision 不是章序/正文/材料全部新鲜度的替身；使用实际来源已有版本/完整性/必要新鲜读证，不编造全局坐标版本。目标改变不使所有旧观察自动失效；仍适用且通过当前资格校验的可复用，旧目标授权及过期基线不能恢复。已产生候选继续保留其原目标和血缘，不自动重定向或覆盖。
- 请求及恢复：沿 [VS-00M §5.2/§5.2.1](VS-00M-model-interaction-request-response-contract-pack.md#52-base--history--scope--author--tool-责任)、VS-00L/UA-01 的原 scope_update、AuthoringTask、真实观察、会话历史和版本化目标恢复。现行静态 System/原始 application_base 与历史 canonical 不因坐标变化重写；当前动态事实由已有 Scope/operation/Observation 承载，保留遗漏/覆盖，禁止重复拼接第二份坐标包或将未读材料注册为已供应。UI 与模型可采用不同投影体积，但活动目标和事实应同源；恢复后区分历史证据与当前资格，不从旧 TurnResult 或裁剪目录恢复新授权。

**位置派生最小义务**：复用 §3.0.1.1，不新增持久 is_jump_chapter 或进度表。先从真实目录与当前已采纳正文建立目标章前后关系，区分结构缺口（对象不存在）与实现缺口（对象存在但尚未实现）；当前正文数量、连续有正文范围、最远有正文位置和经证明整章/计划完成范围各有语义。完整性未知时不能断言整章完成；仅有未采纳候选不计为已实现。实际前序、最近有正文的前序、前序未实现、已有后文可同时成立；位置计算不推断故事内时间或角色知道什么。读者、角色、模型的知识位置分别由现有相关事实 owner 与模型求证处理。

**迁移及退役判据**：

| 现有职责 | 前向处理 |
|---|---|
| WritingCoordinate / derive / MissingPolicyResult | 先审 TurnExecutionService.prepare_execution、resolve_target_chapter_identity、bind_native_prose、AuthoringTask.scope 与现执行复核的真实调用关系。优先共享现目标解析和真实绑定，MissingPolicyResult 保留必要缺失/歧义/不可用及材料资格结果；不把旧标题配对作为第二身份判断。若 WritingCoordinate 无独立必要职责且全部消费者被现绑定/投影承接，连同旧生产者退役；若有独立必要纯值语义则收窄为同源派生，不保留重复真源。不能因旧类名称消失而删真实业务判据。 |
| 当前 UI 位置与进度 | 按 [07 §2.2](../07-workbench-ui-contract.md#22-ui-消费-contract不发明-contract) 迁移现 ReadingProjectionService/get_writing_coordinate/前端读者，保留真实历史/浏览/默认建议用途而不冒认活动目标。实际进度从结构及正文事实派生，Ledger/MemoryRecall 等消费按各自语义核对，不能简单把最大非 PLANNED 与最大采纳正文章互相替换。 |
| 原合同/schema/测试/日志 | 由 B93 CP0 列出全体生产者、消费者、schema/codegen、缺失门、实际日志/Why/replay、UI 及真实 Tauri 义务，先按上位目标冻结独立正反例，再同批迁移当前调用/测试及退役无真实职责资产。保存真实作者内容、原请求/候选/执行证据及历史解释，不建无消费者兼容层、不修改历史 PASS/FAIL，不自动迁移真实作品数据。 |

验收继续由 B93 §6 和相邻责任任务承接：真实目标与材料先于适用生成的请求证据、作者生成前可见、可调整、读写权限分离、前后约束、版本/目标变化恢复、未知诚实；模型实际创作和评审的文学语义另证。代码字段或受理成功、旧日志及普通测试不能替代当次真实模型和桌面产品的义务。现有 B87 必要问题按其真实因果链处理，独立 B93/B54/B64/B67 不自动提前或互相代签。

##### 3.0.1.3 现役实现收敛方案（B93 CP0 评审候选）

2026-12-04，基线 `407d6b4f`。本节是 §3.0.1.2 的技术选型建议，不新增独立 contract/ADR 真源，不宣称已批准字段或已经实现。B93 §4/§5 负责开工核定与交付；现行 B87 义务不缩减。

**2026-12-09 最新结构方向（覆盖本节旧连续对象目录解释）**：权威读取以 [VS-00J《作品结构位置与创作资产》](VS-00J-volume-structure-and-blueprint-contract-pack.md) 为准。现 WorkStructure/WorkStructureRepo 组件应消费真实有序 slot 与挂接关系，不另建坐标或影子目录。`ReadingProjectionRepo`/档案、导出、搜索、摘要与实际模型读取从同一作品结构快照派生真实位置、当前占用对象及正文事实，前后关系按实际可达位置而非内容行 max(seq)；卷位置未挂接时其章数未知。明确空位置与已有章但未写、部分正文、脱挂资产、未采纳拟建对象、已移除位置、未建立位置、读取不全/失败分别处理。全书章号含已建立空章位置；真实缺口先于裁剪计算；不能把待采纳候选或计划当成已有后文。读取 slot 不证明其挂接对象正文已读，读取对象不授予位置操作；目标为空 slot 时可以明确填充，不能调用不存在的 chapter_id 或按号回退。只改位置不改正文事实，但依赖顺序、相邻关系、当前章覆盖的材料/摘要/记忆资格按实际变化重核。既有 RequestIR/Scope/Observation、版本/覆盖、当前目标、后继作者裁决机制仍是唯一真实供给；无新强制判断轮、全量 preload、进度表或坐标中心。以下旧技术细节为前向收敛起点及历史证据，若与新位置契约冲突，以最新方向为准，未声明已实现。

**2026-12-09 位置事实实现前置（B93 CP1-B/CP2）**：现 ReadingProjectionRepo.position_snapshot/project_positions 使用真实槽位和同一当前已采纳稿选择，仅供给场稿身份、版本及正文存在，不为坐标读取整书正文；chapters facet 定点真实 chapter/slot_ref 经同一完整目录计算目标前方空位/无正文、实际已有前后文及未知空卷范围，沿 read_archive/v4 的分页/source version/Observation 供给，不冒称正文已读或作者已绑定目标。structure facet 负责真实结构操作材料，outline 独立设计。SessionHistory 原最小可信底座只保留真实作品/统计及未绑定目标；退役无实际生产者的旧 WritingCoordinate、TOC尾卷及历史标题回退、get_writing_coordinate。当前界面为实际作品范围；生成前 Run goal 与实际目标/材料绑定和 UI 当前目标展示仍按 CP2/CP3 完成，不新增坐标中心或强制判断轮。88项无库/109项前端通过，实际新物理DB与原生验收未运行，旧下文模块名及机制若已被替代仅留历史解释。

**2026-12-09 Review 初始供给收敛**：SessionHistory.minimal_base_messages 现只读取作品 profile 供给实际作品基本身份，退役每次启动 Run 为统计加载全书正文及摘要、无消费者的 nil writing_coordinate 占位。统计/位置/正文材料仍可由真实档案读取按需获取，已绑定目标事实由后续 REV-02/05 在当前 Run/实际供给边界完成，不为此建缓存、统计引擎或独立坐标中心。共同结构前提的拟建槽位只由现真实候选回执及持久候选核资格，不进入正式目录或当前正文事实；见 VS-00J/B93。89项无库/110项前端通过，真实数据库和原生验收未完成。

**2026-12-09 REV-02/05 目标及局部位置资格实现前置**：现 AuthoringAgent.run_scope 携真实作者目标 text/source_ref/version；steer 清空旧拟写目标。read_archive/v4 的 chapters 定点实际读取可显式 for_operation=propose_prose，明确章号时核 expected_chapter_seq；仅真实完整当轮目标观察获资格，不把普通浏览当作当前写作目标。SessionHistory 选择当前 Run/goal 的最新实际已供应、合格观察，原运行状态在实际请求准备边界投影拟写位置（失格/未供给则不显示），工作台当前作用域消费同一事实。实际定点页的 position_basis 由 ReadingProjectionRepo 局部稳定关系派生；候选匹配实际已供应章/槽位观察，应用保存真实来源及局部依据，准备和原作者采纳事务前复核；相邻/最近有效前后文/覆盖变化拒绝，无关被动改号可通过，明确章号变化另核。无新增坐标系统或全书版本锁；目前仅局部定点位置依据，任意其他实际文学材料依赖、真实 provider/桌面及迁移后事务仍待验，不以此代签 CP2/3。89→90项无库、110项前端通过。详 B93 最新检查点。

**2026-12-11 P1 首场位置回执实际消费纠偏**：真实《雾渡》复验中，模型已形成正确卷章场提案，却反复把普通 structure/chapters 目录观察填入 `position_observation_ref`，六次被拒 `prose_position_stale`。当前 APP 已能从实际已供应观察按确定的候选目标匹配位置依据；位置身份/当前 goal/完整性/前后关系属于应用职责，不是模型选择文学材料的语义决定。删除正文与原文登记输入中的该回执字段，不保留兼容接受或任意忽略分支；由现 ProseTool 优先消费 SessionHistory 当前实际已供应拟写目标，按真实章/槽身份绑定，同一请求内普通完整定点位置观察可作独立事实。真正新建且无当前位置的合法结构提案没有可绑定的旧位置，不虚构依据；实际前序缺口、已有后文或未知范围仍要求当前目标的真实定点供给，过期、错误目标、未供应、版本不符仍拒绝，不在事后补读或以普通结构读取代替。原 position_basis 持久化和采纳前新鲜度复核保持。此为退役冗余模型输入，不新增坐标实体、调用轮或降低写入门槛；实际自然输入复验仍独立。

**2026-12-21 拟写目标与取材（BUG-018）。** 以当次已供给、匹配当前委托的有效章或章位为准。主创准备正式章的正文候选及内部试写时，应用按实际解析的对象核对，排版、补正及复用试写均沿用原章身份。选定另一对象后，旧定位和普通查档不能授权错投。冲突时保留原件并将实际目标与纠正入口交给主创，不自动搬稿、发布或采纳。同批定点与提案须相容，定位结果从下一次请求起才有资格。普通取材不选章，不限制跨章引用。不改变独立候选修改、原话登记及合法未绑定写作的原边界。

**2026-12-26 拟建目标补全（BUG-017，作者裁决）**：已有位置与尚未创建的章位置共用实际业务解析。全书章序及相邻章节序号是选择参数，解析后使用真实章或槽位身份、父级和边界；新章顺序位置由 Application 确定性组合并在采用前按当前实际结构核定。直接交稿可成立，不新增必须先读完整结构或提交章设计的门禁。显式位置查询、成功章级准备或内部试写的实际回执可形成当前目标，沿原 run/goal 来源与版本保护；读取取材不修改目标，明确切换可在原委托内完成。当原目标观察失效或离开有效窗口，保留已选目标的保护状态但不授写入资格，须重新定位；作者改意仍由原 goal 版本替换。应用自行核实的结构基础不等价于文学材料已读，不伪造 observation，独立结构/大纲提案的真实读取要求保持。详见 VS-00M 章级 Application 抽象及 BUG-017 三项裁决。 2026-12-28 依[写前章位核定方案 C](VS-00M-model-interaction-request-response-contract-pack.md#prewriting-position-policy)细化普通顺写。应用先按结构事实提供可写位置，主创按原话随稿选择或复用已选目标。章位核定不增加语义解析。

**A. 结构与正文事实读口**。默认以现 `ReadingProjectionRepo` 为读取 owner：复用 `structure_chapters/1`、`chapter_directory/1`、`chapter_facts/1` 和当前 canon 稿选择规则；在同一实际数据库快照内读取目标与正式目录的身份、卷序/章序、结构状态、正文存在与覆盖所需最小元数据。现 `toc/1` 会读正文计算审计，`chapter_facts/1` 会计算有效字数、扫描历史及只供最多五条当前稿 ref，且多次独立查询，不能直接把两次返回拼成完整且新鲜的坐标证据。复用原查询及 canon 选择语义，按真实消费者收敛元数据读口；不为位置计算读取全书正文、历史稿全文或建立第二仓储。需要独立纯派生函数时先在现 owner 内实现；职责/消费者证明有必要才抽取。

- 正式目录目标沿 VS-00J/B93：按合法卷序及章序组织的现役非归档章，全书显示章号连续 1..N。以真实目录判断前后关系，当前缺号、卷序与章序冲突属于结构问题而非虚构空章。现 `NovelDomain.WorkStructure` 统一实际卷章结构不变量，`NovelPersistence.WorkStructureRepo` 在现作者决议事务内应用结构差异及两阶段序号维护；大纲与正文新章采纳已共同消费，原无消费者的 Chapter 旧规则已退役。正文新章拟新身份/父级/实际材料依赖尚待统一候选契约，不能因写入共用就代签全部位置语义。跨卷移动与正式空章退出仍按 VS-00J/B93 核实际生命周期和消费者。现 `structure_chapters/1` 排除 ARCHIVED，唯一索引 (work_id,seq) 却约束全表；归档章占号/恢复的真实数据与使用入口须核，不能自动改索引或移号。真实作者数据修复须另行获授权，读路径不静默写入。
- 正文存在以当前 canonical 正文中实际非空片段为依据（`ReadingProjectionRepo.present_segments/1`、`accepted_chapter_material/2`）；有效字数是另外的阅读统计口径，不能以字数阈值或 draft 条数推断整章完成。仅待采纳、已撤回/替换稿或空正文不贡献当前正文；缺材料或读取失败不等于零。已知场有正文的覆盖范围与计划/章节完成分离；现 `insert_chapter/2` 可默认 COMPLETED，规划章采纳后可进入 DRAFTING，因此未证完成只展示“有正文”/“覆盖已知场”及未知完成度，不能把结构状态当文学完成证明。是否需要作者完成事实，须 CP0 核实已有明确入口及必要消费者，不默认增完成表/流程。
- 同一完整实际位置目录下计算实际前序/后序、最近有正文前序、目标前空位置与已挂接无正文的集合、目标后有正文集合、已建立位置数/已挂接对象数/有正文章数、最远有正文章位置及从目录开头连续有正文范围。前序缺口与后文同时成立；另行标识真实结构缺号及未知覆盖；不能从预算裁剪子集或最大 seq 计算全局完整结果。若采用有界 ref 列表，完整计数必须先由可信事实得出，供应列表标明真实覆盖与省略；无完整证据则计数未知。完整目录与正文覆盖/新鲜度分别核，不用单一 work.revision 或 B30 最大 draft version 代替实际相关集合。无必要不新增结构 revision 表：先用现真实 ref/父归属/seq/当前状态与版本事实集合和受影响范围的重读比较；若不能满足可靠性再论证最小字段。

**B. 一套章目标解析，不新增坐标中心**。以 `TurnExecutionService.resolve_target_chapter_identity/4` 的实际作品索引解析责任作为默认收敛起点，统一 `prepare_execution/1` 与 `bind_native_prose/4` 的已有目标核实，保持后者真实请求、当前正文及 `ChapterReadEvidence` 校验；不把旧标题推断带入原生协议。模型显式 ref 优先且须属于当前作品及允许范围；作者已绑定目标由现 `AgentRun.author_draft_chapter_ref/1` 和 goal/source 关系核验，冲突不自行修正。无 ref 不等于合法新建：区分作者/模型尚未选定、既存目标缺失/歧义、真实可新建任务；原生首次新稿 nil 路径须保留现作品来源/合法动作与后续受理，不用猜最新章补位。读取和写入目标仍分离。解析结果采用现真实 ref/title/status/has_prose 的语义，不以新 DTO 强制设计；必要字段缺口在现结果 owner 内补充。最终推荐退役 `WritingCoordinate` 的重复归一及标题缺失判断，由真实解析结果、现动作参数和 AuthoringTask 承接；MissingPolicyResult 保留受理缺失及材料资格职责。先完成所有生产/历史/UI/日志/有效断言接续才删除，不保持双轨，也不把收敛扩大成 TurnExecutionService 全模块拆分（B78）。

**C. 生成前同源供给与受理复核**。优先扩展现 `DialoguePlanningService.judgment_scope/2`（当前仅基本 work/statistics 等）、`JudgmentProtocol.judgment_scope`、`refresh_transcript`、`ChapterMissionStep/Qualification` 与已有探索响应。明确作者选章时直接从真实当前 goal 授权和读取 owner 派生位置；无需为此额外调用模型。自由输入的章目标可由现计划/使命或按需读取产生真实可核目标提议；模型先读章不等于选择写目标，不为所有探索都改活动目标。已知适用目标后，让同一次派生进入真实后续请求与现活动面；现 `chapter_read` 首页/空章观察、目录以及原计划提供已有语义入口，核实际材料与覆盖，避免在每个分页重复位置/全书知识。原生 tool response 同时提出目标并产正文的路径若此前没有必要位置事实，事后绑定不是生成前证明；沿已存在工具、合法提议/求证路径使有承重位置依赖的生成在下一次实际调用前取得真实事实；只有证明确无可复用途径才论证最小能力调整，不给每轮增加强制计划、目标确认或固定额外调用。作者未明确授权共享章使命写入时仍限于原 Run 内使命/待采纳候选（VS-00E），不将绑定升级为写入许可。

投影字段候选（**语义示例，非已冻结 wire schema**）：沿现 `facts.chapters` 使用实际 chapter ref、work_id、已知 seq/父卷与正文存在性；位置关系和完整性属于有明确来源的 derived context，关联实际 `target_chapter_ref`；操作绑定沿现 `operation`/AuthoringTask.scope；goal 只用现目标版本及真实作者来源；按需供应最近前序/前序无正文及后文已实现的 refs 或有界摘要和 count，沿现 coverage/omissions 表达实际供应。内部计算结果与对模型供应的事实分别记录；关系中未提供的 ref 不能冒充 base_refs 或实际读证。具体键名由 CP0 与当前 schema/renderer/实际消费者查重后定，不新建 request root、持久坐标包或新全局版本号。现 `JudgmentProtocol.refresh_transcript/6` 比较 content、sources 和 versions，已有 Scope 更新边界；在相关目标/事实变动时重派生后复用该机制，保留旧 canonical，不能仅追加“坐标变了”的文字。受理阶段 `bind_native_prose`、当前基线/观察校验及采纳门仍验证目标、实际材料和权限，旧候选不改归属。

**D. 作者侧同源投影**。现 `AgentRunState.project/2` 是实时 Channel 与持久 activity 查询共用纯投影，优先在真实 run state/活动的现有承载中供应调用方已核验且与请求同源的必要位置事实，不让纯投影直接查库；当前 payload 还没有完整的目标位置事实，不能宣称直接支持。核 `WorkspaceChannel.agent_run_state_payload`、`ProviderActivityService`、现事件发布、恢复及前端 `agentRunStateWire/WorkspaceChat（沿 07 §2.6 当前作用域消费机制）` 的可见语义；使用 work/session/run/goal version/实际当前材料资格，不将旧 run 的最后结果作为当前目标。在生成前现 UI 能显示明确目标与前序/后文情况，未知就表达未定，不增加阻断确认。是否需要补现活动事件或 state wire 字段取决于实际恢复与实时消费者；不另建状态中心，不暴露私有证据。退役旧 `get_writing_coordinate` 的活动目标职责前，迁移其真实消费者、TurnResult.writing_coordinate schema/codegen 与对应日志/Why/replay 义务；历史结果仍可审阅，不为历史兼容保留旧现役生产者。

#### 3.0.2 ReaderEffectBrief

`ReaderEffectBrief` 是从小说创作第一性原理补上的"读者侧目标"，来源于章级方向（E18-E22）、作者意图（v2 23）和质量门（v2 31）：

```text
ReaderEffectBrief
  intended_emotion    : string | nil
  tension_source      : string | nil
  payoff_or_promise   : string | nil
  suspense_boundary   : string | nil
  hook_target         : string | nil
  web_serial_risk_notes : [string]
```

它不是事后评价，而是写前约束：AI 在生成正文时必须知道这一章/这一段要制造的情绪、悬念边界和承诺。缺失时可以降级，但应进入 `missing_policy_result`，因为"没有读者效果目标"会直接降低创作质量，而不只是影响 token 预算。

#### 3.0.3 MissingPolicyResult（缺失严重度）

缺失处理按严重度统一归口，避免各调用点自行 fallback：

| severity | 含义 | 例子 | 处理 |
|---|---|---|---|
| `block` | 缺失会导致写错对象或静默污染权威状态 | 重写但目标章不存在；确认执行但找不到原计划/原作者输入 | 不调用 AI，返回可解释失败或请求作者确认 |
| `high_risk_confirm` | 可继续但需要作者知道风险 | 世界规则冲突、所依据的前文版本已变化、续写目标正文为空但章已标记有正文 | 进入确认/澄清路径，trace 记录风险 |
| `degrade_with_note` | 有限覆盖也足以完成当前任务 | 原文分页，已标明实读范围和未读部分 | 保留真实范围及后续读页入口 |
| `omit_with_trace` | 低风险省略 | 无关记忆、过期运行态、debug-only 材料 | 调用 AI，写 OmissionNote |
| `design_missing`（VS-00G 扩展） | 承重设计态对象"该建未建"（非"作品还没写到"，是系统级从未物化） | 已写数十章但无 PROTAGONIST 角色；无全书骨架 | 按 manifest 处置：缺席守则注入 / 暂用态注入 / 记 design_missing 供负债规则消费；不阻断但留痕 |

`MissingPolicyResult` 是 provider 调用前的系统判断，不是 AI 判断。承重事实完备性判定
（VS-00G CapabilityFactManifest）作为本决策器的类别扩展归口，不另立第二套决策器
（保 VS00C-I9 统一决策）。AI 可以在输出自报告里暴露它感知到的不确定性，但不能覆盖该结果。

#### 3.0.4 创作输出的自报告字段

prose_writing 类输出除正文/候选内容外，目标 contract 应允许 AI 返回以下非权威字段：

```text
CreativeOutputSelfReport
  assumptions            : [string]
  intended_reader_effect : string | nil
  used_context_refs      : [string]
  risk_flags             : [string]
```

这些字段只作为 quality gate、trace、maintenance 的输入线索，**不得**直接变成作品事实或采纳状态。任何 `assumptions` 若要进入设定/连续性/进度账，必须经过既有 adoption 或 maintenance 对账。

### 3.1 分层元素（冻结顺序，对齐 v2 26 §6.1）

创作执行（capability = prose_writing，authoring_intent ∈ {none/首稿, continuation, rewrite}）的 tool_context 由以下层按序组装。标注【已有】的层沿用现有实现，标注【新】的层由 §8 分期补齐，标注【空位】的层本期不建模但顺序保留：

| 层 | 内容 | 状态 |
|---|---|---|
| L1 任务元信息 | `WritingCoordinate` + creative_brief：动作摘要 + 目标字数 + 作者输入原文 | creative_brief【已有】；坐标【新】CP0 |
| L2 目标结构对象与方向 | 目标章 title + seq + **计划摘要**（`chapters.summary`）+ 卷内位置（前一章/后一章标题）；章计划结构化（CP4）后，计划摘要升级为要素四件套方向信息（章功能 / 目标四件套 / 情绪定位 / 断章要求，`08` E18-E22）；并投影 `ReaderEffectBrief` 的章级目标 | 【新】CP3 / CP4 / CP5 |
| L3 连续性层 | 按实际位置和当前目标查证章节、设定、人物、伏笔和已确认决定。原文、计划、试稿及推断分别说明 | §5 |
| L4 风格与作者意图层 | 作品 snapshot 风格字段（tone_preference 等）；写作守则（provider 层 `@prose_writing_guidelines`）；后续 style 对象补齐时挂接 style_intent_packet | 【已有最小形态】；style 对象【空位】§9 |
| L5 局部原文 excerpt | 续写或修订时按需读取所指版本的原文，保留实际页范围和后续定位 | §5 |
| L6 近期运行态 | conversation_summary（含 session 早期摘要）、open_behavior_summary | 【已有】 |

挤压规则（预算不足时，对齐 v2 26 §14.2/§14.3/§15.4）：

- 优先保全：L1、L2（目标章身份与计划摘要永不挤掉——26 §14.4 禁降级项）；
- 缩短 L5 时保留原文定位和实际范围。
- 再挤 L6（近期对话直接省略，记 OmissionNote）；
- 缺少必要材料时按需回查，不用回顾代替未取得的原文。

### 3.2 AssemblyPolicy（最小冻结字段，预算按 provider profile 参数化）

组装策略独立成值对象（novel_domain 纯 struct）。**分层结构与挤压顺序（§3.1）模型无关、对所有 profile 一致；预算数值按 provider profile 参数化**——裁切线随 profile 移动，结构不动：

```text
AssemblyPolicy
  policy_id            : string（trace 引用用，如 "prose_writing/floor_v2"、"prose_writing/large_v2"）
  consumer             : :tool | :planner（本期只冻结 :tool 的 prose_writing profile）
  excerpt_budget_chars : integer（L5 预算）
  context_budget_chars : integer | nil（context_text 总预算上限；nil = 不设全局上限）
```

profile 矩阵（初始档位，数值属"暂不冻结"内容，落地时按 provider 实测调整）：

| 档位 | 适用 provider | excerpt_budget_chars |
|---|---|---|
| floor（地板档） | lmstudio / deterministic provider | 2000（迁移自 `@prior_prose_max_chars`，作为档位参数而非设计常量） |
| standard | 中等窗口 | 整章或 8000+ |
| large | anthropic / deepseek 大窗口 | 整章全文 |

规则：

1. profile 的选取来源是 Gateway provider registry 的当前 provider/model（SU-01 既有事实），由 application 解析为 policy 实例；**产品代码不得读取验收专用开关来切换 policy**（场景化验收红线）。
2. 预算单位本期用字符数（确定性可测）；token 精确估算 defer（§9），但 profile 矩阵本身属 CP1 范围，不是后续优化。
3. policy_id 必须写入 trace（§4），保证"这轮上下文按哪个策略组装"可回答；切换 provider 后下一轮 trace 的 policy_id 应随之变化（SU-I4 的可观测投影）。
4. 地板档的角色是**优雅降级的常态验收**（狗粮长跑跑在它上面），不是设计基准；任何按地板档能力裁剪 §3.1 结构的提议都违反本契约。

### 3.3 OmissionNote（冻结字段）

```text
OmissionNote
  source      : string（被省略对象，如 "prior_prose:第三章"、"conversation_summary"）
  reason      : :budget_limited | :irrelevant | :stale（v3 06 §5.5 枚举子集）
  replacement : string | nil（如有替代材料，记录其实际来源与适用范围）
```

去向：

- 挂在 DialogueContext envelope 新增字段 `omission_notes: [OmissionNote.t()]`（对齐 v3 06 §5.3）；
- 进入 trace_summary（作者可见侧只给 author-safe 摘要，对齐 AU-03 SC-E2）；
- 业务日志事件（ADR-0018 风格，对齐 v2 26 §25.2 命名）：
  - `context.assemble.done` 增加 `omission_count`、`assembly_policy_id` 字段；
  - 新增 `context.downgrade.done`（每次发生预算降级时发，载明 source/reason/replacement）。

### 3.4 DialogueContext envelope 演进（最小增量）

现有扁平结构**不推翻**，按 v3 06 §5.3 增量补三个字段：

```text
DialogueContext +=
  omission_notes      : [OmissionNote.t()]（默认 []）
  assembly_policy_ref : string | nil
  structured_chapters : [%{title, seq, summary, has_prose}]（CP3；current_chapters 标题列表保留，
                         to_prompt_text 的「## 已采纳章节」标题格式不变——它有真实下游消费者）
```

per-consumer 的完整 ContextPacket 体系 defer（§9）；本期 planner 路径行为不变。

### 3.5 携带登记表（2026-08-24 CA03）

> 四层体系 ②携带层的收敛（`notes/2026-08-11` §2②/§4）。用户拍板：**先统一不改行为**——
> 登记表 v1 = 现状快照，门的不对称是缺口清单（见 CA03 slice 档），修补须逐条拍板。

创作调用前「往 prompt 里搬状态」的通道收敛为 `NovelApplication.CarryRegistry` 一张登记表：
每条携带一行（id / 三态归类 / 服务哪些调用点 / 文本或数据载体）；组装层
（`TurnExecutionService`）的携带门一律走 `CarryRegistry.carries?/2`，块的渲染函数原地不动
（渲染内部保留的是**模式分派**——如 progress_state 的 prose/plot 两种 digest——不是门）。

登记表 v1（✓=携带；`absence_directives` 的门 = `CapabilityFactManifest` 是否登记该能力）：

| id | 三态 | prose_writing | plot_outline | character_design | character_evolution | world_building | character_roster |
|---|---|---|---|---|---|---|---|
| target_structure | 设计态 | ✓ | — | — | — | — | — |
| character_roster | 设计态 | ✓ | ✓ | ✓ | ✓ | ✓（CA04 G3） | — |
| roster_payload（data） | 设计态 | — | — | — | — | — | ✓ |
| prior_summaries | 实现态 | ✓（目标章前窗） | ✓（末 N 章） | — | — | — | — |
| prior_prose | 实现态 | ✓（续写/重写） | — | — | — | — | — |
| creative_facts / style_guide | 实现态 | ✓ | ✓（CA04 G2） | — | — | — | — |
| work_skeleton | 设计态 | ✓（CA04 G1，正文向无分卷守则） | ✓ | — | — | — | — |
| absence_directives | 在场判定 | manifest | manifest | — | — | — | — |
| progress_state | 进度态 | ✓（弧光/伏笔/保密） | ✓（五账 digest） | — | — | — | — |
| execution_brief / decision_packet（data） | 设计态 | ✓ | — | — | — | — | — |
| planning_mission | 设计态 | — | ✓ | — | — | — | — |
| dialogue_context | 会话 | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |

观测（ADR-0018）：每次创作调用发 `context.carry.done`
`%{turn_id, capability, carried, gated, empty}`——三分口径：

- `carried`：真进了本次调用；
- `gated`：登记表挡的（设计如此，不是缺失）；
- `empty`：该带但源为空（诚实缺席，06 §5.0）。`gated` 不得冒充 `empty`。

不变量：

- **VS00C-I10（单一门面）**：携带条目「服务哪些调用点」只在登记表声明；组装层不得另设
  per-block 调用点判定。
- **VS00C-I11（登记纪律）**：新增携带通道必须先在登记表加一行（本节表格同步更新），
  不入册视为契约违规（与 ADR-0024 注册表维护规则同款）。
- **VS00C-I12（快照即行为）**：登记表行变更 = 某条路径的 prompt 行为变更，必须走拍板 +
  场景化验收，不得以「整理」名义顺手改门。

---

### 3.6 求证式上下文边界（2026-10-27，VS-00K Proposed）

§3.0–§3.5 定义的是 APP 的**预选携带、派生材料、预算与省略规则**，不再被解释为“模型完成本轮创作所需的全部知识保障”。完整候选契约见 `VS-00K-evidence-seeking-authoring-contract-pack.md`。

1. **Base / Observation 分账**：`CreativeDecisionPacket` 与 `context_text` 承载初始 Base 和确定性派生；模型在 AgentRun 中主动选择探索后产生的 Requested Observation 由观察与证据链进入后续请求。不得把后续观察回写成首轮已知，也不得把两条通道混为无来源的一段背景。
2. **逐请求证据快照**：后续 writer / planner / evaluator 请求引用初始 Base 和本 run 此前实际观察，记录 consumer、provider call、来源、版本、覆盖与 freshness。只有 supplied refs 或工具日志不能证明模型使用。
3. **两类缺口分离**：`MissingPolicyResult` 继续负责 provider 调用前的应用可判 hard missing / 权限 / 版本阻断，模型不能解除；模型语义上的信息缺口由准备判断与 plan revision 处理，APP 不能仅凭预选材料替模型宣布 ready，D7 不被悄然扩写为语义缺口。
4. **CarryRegistry 边界**：登记表继续约束 APP 预选携带，模型请求观察不借探索之名绕过登记和 trace。新增作品知识不得默认新增固定携带行；现有行按 VS-00K 的真实证据逐块归类 Base / On-demand / Derived，I12 的逐行拍板与场景验收不变。
5. **预算适用范围**：§3.1–§3.3 的层级和挤压规则用于 Base/派生材料；模型观察的分页、覆盖和续读按探索契约处理。不能因初始包符合 minimality 就宣称模型已知情，也不能因观察到站就忽略后续请求预算。
6. **使用证据**：`used_context_refs` 只能指向本次请求实际可见的 Base refs 或本 run 此前观察 refs。未返回自报告时记 unknown，不从 supplied refs 推导 used refs；越界引用不得获得证据信用，也不得以修改 artifact 字节掩盖。

本节不表示当前代码已经具备上述闭环。实现顺序、真实模型行为验收和旧携带迁移由 B39 / AU-15 承接；未闭环前，现有 CP0–CP5 证据只证明原上下文组装范围。

---

### 稍后决定对本次创作的影响

**2026-12-14 作者整体定稿。** 本节关于读取与创作依赖、查阅与工具权限、逐题作答与整组提交、自由答复与作品取舍的四项约定共同适用。依 [VS-04 重提判据](VS-04-adoption-boundary-contract-pack.md#稍后决定何时必须重提)，主模型在规划、续写、改稿、审读与恢复时判断哪些选择会影响这次创作。作者换会话后无需主动提醒还有哪些事没定。实施与验收进度见 [P1 原任务](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#逐题作答与整组提交)。 **2026-12-28 作者确认[第六组方案 C](VS-00M-model-interaction-request-response-contract-pack.md#author-collaboration-scope)。** 查已定与暂缓统一归 20，写取舍归 21A–21C，暂缓归 22A–22C，重提沿 23A 或 23B。下文旧读口和问答参数用于核对现有路径，使用资格和依赖判断保持，[20 的具体指令](VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions)已整体定稿。

1. **让模型知道还有什么未定。** 应用按本书当前有效的决定、暂缓范围、候选来源和目标版本提供最小导航。即使当前待选数为零，仍要能发现有稍后事项、其读取入口及与目标直接关联的线索。跨章、跨类型或老稿没有精确绑定时，允许从同书目录按页发现未决问题、可选方向及出处。没有候选的暂缓问题也应可查。不得以标题相同推定同一人、用无直接命中证明无关，或只给一个旧候选总数让模型猜。复用现有档案和历史取材路径，不默认附全部旧稿。
   目录要能回答“原来搁置了什么、哪些写法有分歧、上次适用到哪里、现在是否已有答案”。没有稿件时用真实问题和暂缓来源定位。应用可提供已知关联，模型须考虑同一事实的不同表述。例如“还要不要把铺盖装上船”可能依赖“船家答应改期没有”。不靠固定词表建关系，不用每轮整库扫描。模型发现可能相关后再据原文区分是不是这一次出行。
2. **以目标驱动查证。** 模型据实际要写出的事件、人物知情范围、时间和设定选择所需条目。能由目标编号、原决定或真实版本关系定位的先定向核查。新章可能依赖未绑定的早期分歧，涉及此类缺口时须扩大到相关目录、旧稿和原文，不能只凭同名检索排除。明确区分正式正文、当前有效决定、角色说法、未采用方案和本轮试读。查一稿不算读过同组全部写法。
3. **读到再用。** 现有 `read_archive(pending)` 可发现逐稿目录，`read_prose_candidate` 和定点档案可查原件，`read_archive(decisions)` 查作者取舍，`search_prose` 定位后由 `read_chapter` 核正文。历史回查沿原会话权限。目录、暂缓缘由和旧回执仅提供线索。补齐按事项的发现和恢复能力时沿这些真实来源，保留当前版本、范围、未读页及过期说明，不能伪造旧稿依赖或复制别的会话全文。
4. **作出判断并约束后续。** 能由已读材料化解就沿用有效结论。需要作者选时，主 Agent 指明所涉原问题、哪一步依赖它、已核实和仍未知之处及选项后果。应用复核归属、现状和真实可执行动作，将这一依赖绑定到当前问答。模型不得自报已获授权。未回答时禁止推进依赖这项选择的正文、规划或正式写入。给定答案或改变目标后，下一次依赖它的实际请求须带入真实回答和适用范围，撤销、改稿、重开、压缩或版本变化均重新核实。只有浏览操作时不发起生成。
   一旦核实为必要前提，应用守住当前目标的等待。重试、切换、关闭后恢复和后台任务完成均不能自动放行。此前未核查或模型漏判，不得按“无影响”签收。实际复核要能区别没有提供线索、模型没有取证和取证后判断错误。
5. **证明实际影响。** 对照首次请求中的导航、模型主动发起的读取、后继真实请求收到的观察与实际采用的引用，并核对最终稿和作者回执。保持 §3.6 的 Base 与观察分账，`used_context_refs` 不得越界。若已有实际供给足够，不要求重复调用。不能由目录计数、模型声称“已考虑”或工具成功推定正确使用。证据与反例见 [AU-05](../acceptance/author/AU-05-artifact-adoption.md#统一创作决策的桌面验收)。

**无稿问题首批接入（2026-12-14）。** `identify_author_decisions/v5` 的 `defer` 只选择明确暂缓的作者原文。普通提问经作者选择暂缓保留原问题和选项，不把模型原句记为作者作出的决定。概况 `decision_sources` 给出有记录的查询入口、数量与用途，不放作者原句。沿 `read_archive/v11` 实际读取 `later`（不授文学材料版本）和 `decisions`（有效决定）。前者沿本书原问题引用和版本核实，未决项不进入已定取舍、人物归纳或稿件取材资格。已回答的取舍可按实际目标定点查阅。

本书有未决问题而需向作者提问时，模型先查目录，向 `ask_author` 提交原问题的 `later_ref` 或以 `new` 明示独立新问题。未经真实供给或引用已变时不给该重提资格。是否相关由主模型判断，应用不推断文意。绑定后由应用等待，查证与回答分开。原件和效果见 [船期检查点](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#船期从稍后决定回到当前问答)。等待作者回答时中断后支持主动接回，其他执行阶段不能由此推定可恢复。

**正文选稿的实际供给（2026-12-14）。** 按 [VS-04 正文版本](VS-04-adoption-boundary-contract-pack.md#正文版本的同组操作)，Base 只给导航。模型查 `later` 时按暂缓事项给出版本、原件、稿号和真实修订来路。查 `pending` 时，逐稿可见 `later_ref`，每组第一次出现附同一份 `review`。在档案容量内只附有据的前后改句，超出则明示未附原句并指向逐稿读取。作者上次看到哪稿、基于哪稿修改仅供工作台恢复，不向模型暗示首选。

**读取与创作依赖（2026-12-14 作者确认）。** 取消“读到即逐项待判断”。应用提供本书暂缓问题及选稿的查询入口，保留实际读取的出处和版本。主模型结合完整创作要求判断哪些分歧有关、何时必须重提。不要求模型为读到的每项分别作出说明，收到一项答复也不自动把其余已读项重新列为必判。暂缓内容仍属未定。已经明确需要作者作出选择的工作，沿上文第 4 条保护作者裁决。

**查阅与工具权限（2026-12-14 作者确认）。** 查到暂缓问题或选稿不改变当前授权，不因此缩减工具、要求必须调用工具，或将正常回复判为失败。主模型在已有授权内选择查阅、提问、回应或交付。应用继续执行作者限定的试读与查证范围、实际等待、对象归属、来源、版本和正式写入权限。模型漏判分歧仍须按真实创作结果核查，不能用一次正常回复证明作品目标已达成。

**免问依据。** 主模型按以下依据决定能否直接继续。普通查阅不改变 `tool_choice`，不再有逐项说明免问理由的工具。

- **同一份内容**。即使换成相反的答案，同一份文字也能完整满足作者原请求。适用于无关、共同行动或原本允许的留白。缩短场景、拆成几种互斥写法都不成立。
- **作者本次有明确要求**。指定走向或比较多种可能的依据可以来自原请求，也可以来自同一目标中已整组提交、实际提供给模型的答复。按作者原话保留条件和用途。只说试读或不生成稿件，不能推出作者要比较。
- **已有答案**。复用 `used_materials`，应用核对同书实际请求中已读的观察、具体来源和当前版本。暂缓本身、未定稿和操作回执不构成已定依据。

**范围与依据分开。** 试读权限独立于暂缓事项的查阅和免问理由。现有工具以 `delivery` 表达本次用途，`preview` 限定当前目标只读试用，`unchanged` 维持原权限。相同目标中一经收窄，其他题目和收到答复都不能重新开放交稿或登记。作者明确改变目标后再判断。不凭作者输入的字面词汇推断权限。

换个答案就必须改变这次要交的内容，又没有适用的作者要求或已定依据时，继续求证或提问。语义是否相干、证据能否推出结论、哪些要求可以同时满足，由主模型判断。应用核对出处、资格和已授权的操作。仅宣称“最新”不能取得采用权限。模型直接回复时保留实际内容，不能因缺少逐项说明判为失败，也不能用正常结束代替真实交付。该步骤不增设后台评审模型。

定向审稿使用 `draft_review` 绑定底稿和本次用途，原文走 `read_prose_candidate`。作者划定选区时，观察在相应段标出 `selected_text`，`propose_prose/selection-v1` 只收 `replace_selection` 的替换文字及实际用料。应用从原稿定位真实段落，保留选区外两端，复用候选修订的当轮供应与版本检查。重提后的 `selected_draft` 只来自本次提交的真实版本按钮，答复为 `current_goal`。试读不开放交稿和登记，另交新稿才恢复原有交付能力。指定底稿本身不要求再选稿。审稿中的讨论、试读和改写若查到其他暂缓分歧，和普通创作同样核对。讨论中重提的答复只用于本轮，不改变全书取舍。只有作者正在回答原问题前发起的临时查证，才先答查证并回到原处等待。

**选段外的提醒。** 沿 [VS-04 局部改稿](VS-04-adoption-boundary-contract-pack.md#产生之前)，主模型用普通回复说明已发现的后文影响，替换文字只含所选段落的新内容。能完成选段修改时，不为建议扩大修改范围调用 `ask_author` 或 `wait_for_author`。应用只按交付的文字、稿件和有效提问分别处理，不从回复措辞推断冲突、生成问题或拦截提问。这个约定不要求每次通读全稿，也不能保证模型一定发现或提醒。

**旧稿的来历与当前取舍（2026-12-14 作者确认）。** 作者[沿旧稿继续改](VS-04-adoption-boundary-contract-pack.md#正文版本的同组操作)时，读取底稿证明原文和改动位置。底稿引用的取舍已经改变时，主模型核对当前有效取舍，结合作者要求判断哪些文字需要改，按实际采用的材料交稿。应用按同一项决定的身份、版本、适用范围及真实读取核实。旧版留在底稿的历史依据中，不能随底稿进入新稿充当现行约束，也不能只把旧引用换成最新编号就声称已取材。其余材料照常核验，不因一项改口而清空。需要的材料未取得时先求证，不让作者替应用确认版本。

**修订依据核验（2026-12-15）。** 作者发送改稿意见时，只有当前目标的实际作者输入可以提供改口原话。查证、试读和仅供本轮参考的回答沿用原授权。改口与改稿在同一次委托中出现时，主模型先核实取舍已经生效，再查用当前依据。新稿引用同一项已读决定时，按该决定的稳定身份替换旧引用，保留本次实际观察和所属会话。明确撤销的旧项不再约束新稿，缺少记录不能推定撤销。其他沿用依据继续按原来源核验。选段与普通交稿均按实际工具声明反馈缺少和多余的字段，选区及底稿版本由应用按作者动作核定。实测见[改稿与改口](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#改稿与改口)。

**提问的范围（2026-12-16 作者修订，待实现）。** 应用保留并提供当前作者原话和有效讨论范围。普通创作提问可不引用原文，应用直接关联当前委托，不要求模型抄写原话或选择片段编号。主模型明确本题目标后给出题干和 `replies`，题干直接问一个问题，每项含能单独作答的 `answer` 和可选的 `effect`。只有 `answer` 是作者选中的话，效果说明不随点击变成作者决定。只在原要求需要作者选择或答案会改变完成方式时才问。选项内容、与题目的语义关系，以及回答后还有什么没做完，由主模型判断。应用按原顺序分配本题内的选项身份，实际选稿仍只从读过的稿件产生。应用不按人物名、场景词或选项措辞推断意图，不将申报过的其他问题当作当前问题的答案。

普通问题和重提沿同一目标的 `delivery`。模型明确本次只讨论或试读时，后续可读资料、提问和等待，禁止交付候选和登记。选择“稍后决定”是作者主动控制，和模型自行写入分开。普通单题可在 `ask_author` 中明确请求立即等待（2026-12-16 作者确认，待实现），多题时主 Agent 须先收到并核对本组各题的实际登记结果，再在后续回复中用 `wait_for_author` 请求等待（2026-12-16 作者确认，待实现）。仍可指定等待范围和顺序。两种入口使用相同的答后意图（2026-12-16 作者确认，待实现）。若选择本身就是全部交付，可用 `finish`。本组全部点选并提交、无剩余委托且暂存答复后没有主输入时可直接结束。自由答复始终带原题、原委托、答后意图和作者完整原话交回主 Agent 理解，不因文字与选项相同而省略。原委托仍需答后判断或处理时，用 `continue` 统一原来的 `resume` 和 `ask_next`。普通问答等待时无需引用原文（2026-12-16 作者确认，待实现）。应用提供原委托、实际问题、答复和当前授权范围。主 Agent 对照作者要求判断后续普通问题是否仍有必要，决定追问、回应、继续创作或结束。已读且确实阻断的稍后项继续走原重提资格，真实新目标重新核定。等待前核对是否只收集答案。需要主 Agent 理解时，答后给出原请求出处、当前回复对应的题与有效范围，不把回答自动当成另一项创作委托。登记原文的要求与内容分别核实，详见 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md)。

**逐题作答与整组提交（2026-12-14 作者确认）。** 普通问题和重提的旧事项均可同组提出。主模型根据当前创作要求决定问题数量、先后次序和依赖，先问影响后续的前提。一个问题对应一件事。问题各自关联已读的旧事项，不代表它们互相依赖。只有收到当前组答复才能拟出的新问题，留到该组提交后由模型判断是否另问。

应用分别核实题目身份、关联事项、版本与用途，一次只展示当前一题。跳过只推进本组已准备好的独立题，保留草稿和未答状态。卡片内逐题作答和跳过只保存进度，不为取得下一题或核对余题调用模型，不提前供应本组答案或写入取舍。预先准备的题可能已经答过或不再适用。普通多题允许前后翻看、反复改答。即使全部填完，卡片草稿仍与模型隔离。只答部分题也可主动发送。此时一次向主 Agent 提供原委托、本组有效问题、实际答复与未答状态。未答题只提供题目及状态，不附未发草稿，不构造作者原话。答复已齐且只需收集答案时，不为确认目标达成增加额外推理。

**普通题暂存答复与主对话改口（2026-12-16 作者确认，待实现）。** 主输入中对已暂存普通答复的改口随该条消息进入主对话。此时不附带原暂存答复，不改写该答复。本组已有暂存答复后、提交前收到作者主输入时，即使全部点选且原定 `finish`，应用也在整组提交后用一次请求提供原委托、原题、各题原答、中途主输入原话及实际先后关系。多条补充一并提供。每条回答保留自己的作答顺序，不能用整组提交时间代替。主 Agent 结合原话和先后关系判断作者本次要求，不为排序增加模型请求。后续在原会话继续时，主 Agent 根据当前要求和原始作答、主对话补充的实际先后理解作者意图，必要时回读相关历史。普通问答不额外生成一份最终答案，不改变已有的作品取舍与正式写入规则。

**主对话一次回答多题（2026-12-16 作者确认，待实现）。** 作者主动从主输入发送消息时，沿用处理该消息的模型请求，提供本组已登记且仍待答的普通创作问题和本次消息。主 Agent 可据同一条原话关联多道明确回答的题，另行指出前提已明确消失的普通问题。后续上下文区分作者答复与问题关闭原因，不能把模型对前提的判断当成作者说过的话。为主 Agent 提供待答普通问题的实际选项、对应引用和展示状态，未发草稿不交给模型。主 Agent 依据原委托和主输入判断是否足以直接推进，展示状态不影响这一判断。尚未展示的题一并提供已有影响说明，若仍需作者决定，主 Agent 可按需修正说明或替换失效选项。若作者要求亲自选择，已展示的选项又无法满足原要求，主 Agent 据原委托和本次补充，在一次 `ask_author` 调用中引用旧题并另提新题。后续上下文以实际回执为准，成功时沿当前等待顺序使用新题引用，不为展示新题提前供应暂存答复或另发模型请求。失败时保留原题并提供错误原因。旧题关闭不作为作者回答。后续上下文将主 Agent 据补充采用的写法与作者原话分开。保持原授权范围，不因此提前提供卡片内暂存的其他答复，也不为逐题核对余题增加模型请求。

**自由答复与作品取舍（2026-12-14 作者确认）。** 应用保留每题、实际选项、作者完整原话及其对应关系。题号说明作者在哪里作答，不能据此把整段自由答复直接写入该题对应的「已定取舍」。短答复要结合原题理解。整组提交后，主模型根据本次用途和上下文，区分已定内容、条件、只试一种的假设、写法要求和仍在讨论的部分。需要登记或调整时，沿 [ADR-0038](../adr/ADR-0038-work-author-decisions.md) 自主选取能独立表达各项决定的作者原话，保留原有否定、条件和适用范围。无需为每道题凑一条决定，不增加独立评审轮次。

应用核对本次实际提交给模型的原话、所指事项、有效版本与授权，按真实操作分别记录结果。以自由答复解决原未决项时，须等对应取舍确实生效，才能将该项移出「稍后决定」。仅收集答复时，只能确认已收。单凭模型复述、答齐或本轮结束，不能声称取舍已生效。只试读的答复不登记为长期取舍。含义明确且已授权的直接操作仍按原动作处理。

**P1 同组回改的供给范围（2026-12-15，设计推导，未实施）。** 依据 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)，下方普通问答暂存规则继续适用。作者已明确确认的创作项在整组提交前仍属本请求的工作依据。作者明确回改该项时，按需提供其已确认的实际版本、必要出处与本次指令。无开放题接续时也可核对本组已有取舍和所指版本。不可据此供应其他暂存答复、未发送编辑或无关请求的内容。正式作品与长期记忆仍只消费实际生效结果。现有 saved_answers 不能整体暴露给模型。

**运行契约。** 主模型用 `ask_author` 按序给题，`independent` 表示不依赖前题答案即可先答。`wait_for_author` 确定同组等待范围和答后用途，已重提的前提不能漏掉。处于等待时，`QuestionWait` 按真实题号推进，`QuestionAnswers` 按原题保存答复和动作。中途只更新 `question_wait.saved_answers` 和余题顺序，不能从会话消息或查证请求读到暂存答复。提交时在同一事务内保存整组作者原话、问题状态和获授权的直接操作。普通多题的发送时机见 [UA-01](UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)。后续有任务时，整组答复随原目标一次进入后续请求。

对于允许长期登记的重提问题，应用按同组自由答复保留可调整的原事项及版本。主模型可用 `identify_author_decisions/v5` 的 `adjust` 和 `later_ref` 从同一份答复分别引用多段原话。应用核对已供给的答复来源、授权和原版本，沿原事项记录修订。点选、选稿和只限当前目标的答复不授予跨题修改权限。见[整组提交实测](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#逐题作答与整组提交)。

中断恢复沿实际会话历史和创作目标取材，来源通过同一目标已提交的回答编号接续。仅在重新供给了原消息且文字与原提交吻合、目标版本和授权范围相符时，模型才可引用中断前的真实答复。查证、仅本轮试读、未发送的回答和另一次目标的旧回答均不具备长期取舍登记资格。实际请求证据见[多项决定与中断接回](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#多项决定与中断接回)。

### 结构保真的材料供给（2026-12-11 前向设计）

承接[愿景 §2.6](../00-vision-and-engineering-roadmap.md#26-架构元原则领域对象能力封装与结构保真2026-12-11-作者确认方向)及[领域对象 §2.5](../domain/21-novel-object-model.md#25-领域对象的行为与组件边界2026-12-11-前向设计)。保留现 canonical Observation、source_refs、versions、coverage、资格更新、作者原话及采纳门。前向覆盖早期以 context_text、全局 summary 字符页表达独立对象的设计；不恢复旧固定 packet 或全量预装。

**已证问题**：WorkArchiveService.page 先 map_join 多独立条目为 LF 字符串，再算 grapheme、byte_range；AgentTools.archive_observation 把页文本放 summary，CreativeMaterialBasis.evidence_text 按 byte_range 反向提取。Outline.material/render_design 提前渲染节点；pending_detail_page 将对象编码为 JSON 字符串再分页；SessionHistory.history_read_text 将 canonical 对象/covered_sources 编码再切片。实际 2026-12-11 JSONL 核2993次观察供给（含重复供给，不是独立调用），read_archive 各 facet 确实供 summary+source_refs+byte_range；正文已有 segments、搜索已有 hits、裁决有结构化事实。后者是复用基础而非重写理由。原 CRLF 分隔导致短条目分割的局部补丁尚未提交，根因是过早降维；后续对应切面退役拼接与反查，保留独立原文/身份/版本/覆盖判据，不为消除失败测试降低真实材料要求。

**前向契约（具体字段待 S1 现消费者查重）**：

- 独立业务对象由现领域/读口输出有身份的结构化材料，内容和身份同生同灭。自然语言字段保留原文，不同时供应长 summary 与重复 payload。summary 若有消费者仅为短状态解释/导航；现 source_refs/versions 核实际来源，必要索引由同一对象派生，不建两份可独立变化的事实。禁止解析标题、展示编号、换行或 JSON 文本恢复对象。
- 多对象按实际有序条目边界分页，控制真实序列化预算而不是条目数 KPI。单个长对象在实际内容字段/块内部按真实可寻址范围分片，不截断 JSON 对象；续读绑定作品、selector、版本、实际条目及局部范围。具体 cursor 形状沿现工具/Observation 承载，不新建分页服务或状态表。完整对象或同来源/同版本连续实际供给且满足所需覆盖才授资格，partial、最后页、目录、候选/历史回查不能冒充完整正式材料。
- 缺席、空对象、不可达、未采纳、历史、失败、覆盖不足用 typed 事实区分，不用空串掩盖。局部业务版本及来源资格仍有效，不以显示哈希或全书变更代替局部依赖。App 最小供给不等于序列化全部内部字段，Provider 仅消费已准备的通用 RequestIR。
- 证据 UI 消费当时实际供给对象/片段及来源、版本，不重查当前库或重新渲染不同事实冒充历史；现 used_materials 及原事务局部版本/目标/授权核定保持。改材料格式不能放宽采纳或强制重复求证。
- 正文原文范围、作者原文选择、搜索片段等本就针对文本的坐标仍有必要；后续正文文档见领域对象 §2.5。历史回查单独核 canonical record/block/covered_sources 与实际搜索消费者，不预建全文索引或通用协议。

**S1 首个承重切面**：已有真实身份、业务字段与局部版本的人物及规则/设定档案。贯穿 WorkArchiveRepo → WorkArchiveService → AgentTools.archive_observation → 实际选中 RequestIR/三 wire → CreativeMaterialBasis.bind/evidence → 现作者裁决门及 UI 材料证据。实施前核独立正反例：同名不同身份；CRLF/LF/引号/组合 Unicode/Markdown 字面量保真；短对象分页不丢/重授引用，长对象分片精确、未覆盖不授资格、同版实际补齐可核；版本变化使旧观察失效，错作品/未实际供应/未采纳拒为正式依据；合法提案/采纳仍经过原局部门，UI 证据等于实际供给；三 wire 解码后内容/身份/角色/来源相容，无私有字段泄漏。实际预算、Token、模型理解、文学收益与机制独立验收。逐切面退役替代的旧路径，不长期保持同一材料两套协议。

---

#### S1 人物与记忆资产的具体供给契约（2026-12-11）

首例共用现人物档案与记忆档案读口，characters/rules/foreshadowing 同批迁移，避免规则与伏笔保留重复的记忆渲染实现。现 Character.profile_values、CreativeMaterialRepo 局部业务版本及 WorkArchiveRepo 已采纳/可召回范围为真源。工具仍为 read_archive（新 schema 版本）；在现 Observation.content 的 facts 集合表达结构化对象，每个完整对象含 ref、material_version、data，data 是实际已授权业务字段，不含 Ecto 元数据、作者私密运行状态或重复 summary。记忆资产供 type/scope/summary/content/tags；人物供现 profile 值。空集合是已核存在作品下的无对象事实，非虚构对象；未知作品不可用。

每页按结构化事实实际 JSON 编码大小控制预算（初始 facts 数组上限 18000 UTF-8 bytes，非整个请求的 Token 上限，后者仍由 Provider 容量机制负责）；短对象保持完整。过长对象仅按已知字段和值分片，片段仍含同一 ref/material_version，以及 part_index/part_count、真实 field path/value；过长字符串以 UTF-8 合法字符边界分段，text_offset/text_total 明确该字段内部字节范围，保留所有原字节；数组元素保留实际索引，nil/空数组/空字符串保持区别。无业务对象 JSON 切片、无跨对象拼接。现 offset/next_offset 在上述三个 facet 表示同一有序 facts 序列的单位偏移，coverage.kind=archive_fact_range；其它 facet 暂保持现字符页语义。非零续读仅凭同一作品实际已供应的前页 next_offset 与当前同一 selector/source_version，不以模型自报版本代替。完整对象 source_refs 由同一 fact 派生，部分对象不授完整对象 ref；显式 used_materials/revision/replacement 选择实际 observation_ref 和其事实中的对象 ref，长对象由 ArchiveReadBasis 汇合当前实际可用的同 facet/同快照/同对象局部版本全部真实 part 序列，缺片、异版、隐藏/失效观察均不授资格。现 CreativeMaterialRepo.verify 及采纳事务保持原门；证据 UI 直接消费实际历史对象/片段，允许显示层渲染，旧历史证据仅如实读取原件，不恢复旧资产供应与资格协议。

本切面不新增表/存储格式/通用文档树或新工具；只替代上述三个 facet。原 CRLF 补丁仍用于尚未迁移的字符页，保留为原未提交改动直至对应消费者退役或单独裁决；不以兼容路径恢复上述资产的旧生产格式。

#### S2a 概况、统计与实际位置的结构保真

在 S1 现 facts 分页上继续迁移 profile/stats/chapters/structure，不新建另一分页器。profile 复用原局部版本所覆盖业务字段，保留 null/空值及原文；stats 仅当前原已公开计数，不授文学依据。章节目录与定点相对位置由现 ReadingProjectionService/Repo、结构目录由现 StructureMaterial/WorkStructure 的真实字段产生；位置身份、挂接、局部序、全书章号是否确定、空位置/未写/有正文、前后正文覆盖、不可达对象及 owner_path 均明确结构化表达。不存在作品不伪造空档案；空目录是空 facts，不造虚构对象 ref。供给的结构位置不是已读正文或已确认创作目标，正文存在不等于章节完成。完整 fact 的 source_refs 仅为同一真实身份/已有局部文学版本索引，不重复位置 data。拟写目标回执仅在真实完整定点章位供给、当前作者目标及章号核定通过时产生；SessionHistory/ProseTool 从同一实际 fact 取相对位置与 position_basis，不从旧字符串或重复索引恢复。StructureTool 仍要求实际完整同版本的整目录或定点材料，并保留原事务 basis；观察覆盖改以 archive_fact_range 的实际事实单位计数、核 selector/version 及当前实际供应。续读核 target_ref，不能用另一 selector 前页；非文学事实不附伪造的 material_version。read_archive 升当前唯一 v6，旧文本格式不再授本切面新资格，历史证据如实回查。延用 S1 的对象内分片，非空嵌套 map/list 沿字段/索引路径分片，不截序列化对象。其它仍未迁移的 outline/pending 独立留后继切面；原字符页补丁不混入本提交。验收正反例包括同名章、未知全书章号、空槽/脱挂、已写后文、真实作者目标切换、非当前观察、partial、错 selector/版本、位置并非文学材料、三 wire 保真、概况依据及统计不越权。无新存储或运行时。

#### S2b 大纲与候选材料的结构保真及字符页退役

沿 S1/S2a 唯一 facts 分页完成 outline/pending；read_archive 当前唯一版本 v7，全部九类 offset/next_offset 为实际 facts 单位。大纲目录仅真实设计 owner 身份/标题/有无规划，不供应规划正文或授文学资格。定点 owner 由 Outline.material 直接给出业务字段、稳定节点 ref、原始顺序及 design_state；定点节点给出实际 owner_ref、所属字段、位置及原文内容。owner/node 使用现局部 version，现 OutlineProposal 不变量、定点完整材料资格及事务不变。空规划是有身份的空设计对象，不伪造文本；同一 owner 的节点身份从现 node_specs 派生，不从编号文本恢复。只为实际 UI/导出/变更预览保留 render_design 单向展示，不供模型。定点文学依据仅当前实际选择的同 ref/selector/version 全部字段事实或完整对象；目录、其它节点、未完整供给、旧格式均不授新资格；证据 UI 从历史实际 facts 展示真实字段与片段，不重新读取当前规划。

pending 目录保持真实交付/当前注意力顺序、候选 identity/type/adoption_status、真实修订来源、提案位置、决策组、实际关注原因与已采纳后继方案；仅供应必要字段，禁止混入正文或完整 payload。空目录无虚构 ref；不存在作品不可用。定点详情直接供应现 pending_creative_candidate 的原件对象，嵌套字段/数组依现事实分片规则，不编码再截 JSON；候选身份、真实来源及原文学内容不变。目录及详情无 material_version、无正式文学资格，重新讨论不复活旧操作资格；继续使用 VS-04 采纳/重议边界。保留既有历史证据中实际原文和 byte_range 的只读展示；无旧新生产兼容分支，不迁造历史事实。退役字符页/page_stop 与只验证其人为分隔/偏移的旧测试和未提交 CRLF 补丁，迁移独立判据到真实 facts：同名/身份、原文含 CRLF/Unicode/标记、短对象完整分页、长对象同版连续供给、局部版本/快照变更、错 selector、真实旧证据、目录不授资格；不得删其它正文/作者原文/搜索的真实文本范围。沿用18000字节 facts 数组预算，不另造容量/存储机制。

正文试稿沿 [VS-04](VS-04-adoption-boundary-contract-pack.md) 的 `read_prose_candidate/v3`。普通候选保留原文分页。局部替换只供应原提案中的改动，按既有 MaterialPage 分页，保留源章基线、原始范围、改前和改后文字。作者可比较试稿，正式正文须独立取得。

## 4. 不变量（本契约保护的）

| 编号 | 不变量 | 来源 |
|---|---|---|
| VS00C-I1 | 仅按需要供应实际材料，跨章节可按页查原文，记录真实来源、版本与覆盖 | 愿景 §2.4、§5 |
| VS00C-I2 | 省略必须可解释：凡是"存在但未进入上下文"的目标章正文/近期对话，必有 OmissionNote + 降级事件，trace 可回答"为什么没带" | v3 06 §5.3/§5.5、v2 26 §19/§25 |
| VS00C-I3 | 预算策略驱动：上下文长度控制只能经 AssemblyPolicy，实现内不得再出现裁剪 magic number | v3 06 §5.3、v2 26 §14 |
| VS00C-I4 | 写作位置、版本与实际读到的文字不得混淆。省略时保留未覆盖范围和续读入口 | §5 |
| VS00C-I5 | 采纳不触发写后章摘要。旧观察按原样回看，历史版本不能证明现行正文 | §5、22 §10 |
| VS00C-I6 | 既有 I1/I2/I3 场景不变量与 real.ex 三锚点（用户创作简述：/上下文：/重要：）不被破坏：本契约只改 context_text **内容**，不改 prompt 模板锚点结构 | AGENTS.md 场景化验收不变量 |
| VS00C-I7 | 组装语义与 provider 无关：分层结构、挤压顺序、权威性过滤对所有 provider 一致；profile 只参数化预算与渲染。切换 provider 不改变"带什么、按什么顺序、谁先被挤掉"，只改变裁切线位置 | SU-01 SU-I4、`08` §2.2 |
| VS00C-I8 | 写作坐标先于上下文：prose_writing 调用必须先确定 WritingCoordinate，再按坐标投影要素；不得从 prompt 文本临时猜目标 | `08` §7、v2 28、v3 01 |
| VS00C-I9 | 缺失处理由 MissingPolicyResult 统一决策：hard missing 不调用 AI，risk missing 需确认，budget missing 可降级但必须留痕 | v2 26 §14.4、v3 06 §5.4 |
| VS00C-I10 | 读者效果是写前输入，不是写后评价：ReaderEffectBrief 能缺省但不能被误当作无关上下文 | v2 31、`08` E20/E21/E37 |
| VS00C-I11 | AI 自报告字段非权威：assumptions / used_context_refs / risk_flags 只能供质量门与 maintenance 复核，不能直接写入作品事实 | v3 trace/replay、ADR-0010 |

---

## 5. 续写依据与写后回顾（2026-12-12 作者确认）

### 5.1 与现有 `chapters.summary` 的区分（防混淆，关键）

本节取代早期 L3/L5 自动章摘要、四栏生成及摘要替代被省略原文的设计。采纳后的正文、结构或大纲变化均不触发章摘要生成。作者可要求对指定稿件作前情回顾，回顾只在这次讨论中使用。章纲 `chapters.summary` 仍属作者设计，原话和已采纳正文不由回顾替代。

### 5.2 真实材料及其版本

应用先说明作品身份、进度和已确认的目标。**2026-12-26 作者确认的供给方向（待现役详细实现与实窗验证）：** 主动携带真实当前作品方向、有效全书规则和已确定的全书大纲主线骨架；从原作品/规则/大纲 owner 按现有版本、来源及覆盖投影，不重复 main_goal，不把工作范围内任意局部取舍都当作全书规则。缺纲可正常开始并按需引导；详细设计、人物、局部事实与长纲原件继续按实际目标有界查阅；不存在或不完整诚实表达，导航/版本摘要不冒充文字已供给。换会话、附件、steer、整理及作品修改后保留当前有效供给而不重复累积，旧版历史可回查但不冒充当前。计划不等于正文事实；作者可改变规划，仍沿既有确认/事务边界。先复用现有档案、SessionHistory/RequestIR、来源资格与正式版本机制，不新增平行供给层、规则包或固定规划步骤。 **2026-12-29 作者确认[旧线发现方案 C](../notes/2026-12-29-dynamic-context.md#direction-discovery)。** 在稳定方向之外，主动让主创看见有出处、能辨认的人物与故事发展线索，即使作者没有先点名。主创按需回查原件，判断实际进展、现在是否值得发展及如何写。线索本身不证明事实、未完成或必须出场。允许作者停留、暂放和改向。具体取得与维护方式另审，沿 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint) 实施验证。 **同日确认[创作机会跨会话留存原则 C](../notes/2026-12-29-dynamic-context.md#threads-proof)。** 优先复用同书有效原件及获准复用的审读意见。主创当场的设想不自动成为长期安排。对确有后续价值、既有途径反复无法可靠恢复的跨章发现，才另审最小留存。只保留可复核的问题、出处与判断范围，不给推想以作者决定或正式事实的效力。**同日作者确认[主创发现创作机会后的协作与复用机制](../notes/2026-12-29-dynamic-context.md#opportunity-ask)整体定稿。** 主创在委托内自主发挥，值得重新权衡时说明得失，需要作者亲选时用 23A，一次问一件事，只暂停依赖该答案的部分。答后按实际原意、范围及回执接续。明确的持续取舍和暂缓分别沿 21、22，试稿与正式效果沿各自原件办理。未答不转待办，讨论不授予写入权。现阶段不新增独立的创作机会工具、存储或 Hook 执行器。实施与验收沿 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint) 和 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#ask-author-review)。 **2026-12-29 作者确认第一维「当前作品与创作方向」整体定稿。** [模型可见原文](../notes/2026-12-29-work-direction-context.md#template)、[动态选用与更新](../notes/2026-12-29-work-direction-context.md#changes)和[31 个场景对照](../notes/2026-12-29-work-direction-context.md#cases)沿同一组原件生成，应用数据与作者发言分开。只改变当前委托而作品依据不变时，本维可不变。实施与实窗验证仍归 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint)。

**2026-12-29 作者确认第四维「当前稿件及版本」采用[方案 C](../notes/2026-12-29-current-manuscript-context.md#options)。** 继续哪一稿由作者表达和已核实的选择决定。应用主动说明所指版本、实际范围与变化，主创[按具体操作取得原文](../notes/2026-12-29-current-manuscript-context.md#coverage)。参考阅读不切换底稿，同一交付的不同版本与不同交付的修订来路分别核实。答题后保留原稿关系，重新核准读取与操作资格，必要时沿原版补读。区分内部试稿、交付稿、采用版和当前正式作品。按[32 项分工](../notes/2026-12-29-current-manuscript-context.md#items)和[六项维护原则](../notes/2026-12-29-current-manuscript-context.md#principles)接续。**同日第四维整体定稿。** 沿[发送模板](../notes/2026-12-29-current-manuscript-messages.md#template)、[动态选用及更新](../notes/2026-12-29-current-manuscript-messages.md#changes)和[48 个场景](../notes/2026-12-29-current-manuscript-messages.md#scenes)，按需说明本次所指、版本来路、原文与范围、实际结果、变化与缺口。已有原件和回执足够时不重复，没有独立信息时不追加消息。可按需查正式章节、交付原件和当前会话原文。读章保留标题、可选大纲、原文分段和覆盖区间。即使没有下一页，起点大于零也只证明读了局部。叙述位置、人物知情和已经发生的事件分别判断。未定的选择留给后续场景。 **2026-12-29 作者确认第二维「当前作者委托」采用[方案 C](../notes/2026-12-29-author-request-context.md#commission-c)。** 同一提交的作者原话只提供一份。应用按需补充可核实的来源、先后、原题与原件关联及实际办理结果。主创据此理解改口范围，核对仍需完成的工作。普通委托不强制生成任务清单，不以运行状态代替完成判断。**同日第二维整体定稿。** 采用[原文模板](../notes/2026-12-29-author-request-messages.md#templates)、[按事实选用的条件原文](../notes/2026-12-29-author-request-messages.md#change)及[60 个场景对照](../notes/2026-12-29-author-request-messages.md#scenes)。来源说明与作者原话分别保留，未提交的答案不发，主创的安排不记为作者的选择。原工具结果足够时不重复，保留原委托不延长操作权。实施与验证沿 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#authoring-tool-handoffs)。

### 5.3 来源保护

新观察及新取材不带写后自动摘要。修订时继续逐项核验前稿已绑定的材料，已变化的作者取舍按[旧稿的来历与当前取舍](#稍后决定对本次创作的影响)核对。历史章节说明只随原始记录供作者单独回查，不以修订时间重新标记或作为新材料发送。旧观察经现行版本复核失效时按历史回查，重新取材。保留历史页、候选原稿和原引用。仅当已有候选的原版本能用同一作品、同章的当前稿件身份、正文、标题、章纲、可达性和原先同版材料完整复现时，才保留该项资格。禁止重写引用或忽略真实改稿。其他材料、位置、写入及作者裁决的检查不变。见 [B54](../../../tasks/slices/B54-continuity-time-and-state.md) 和 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md)。

候选回查沿 `get_candidate_materials` 返回每一项可用观察的 `recorded_at`，取原会话工具消息的落库时间。相同章节可有多次观察，同名、正文相同或范围重合都不能替代来源身份。缺失记录不推算时间。回查不改变原观察、RequestIR、来源版本及裁决权限。

---

### 5.4 作者决定的当前依据

**2026-12-29 作者确认第三维「当前有效取舍」采用[方案 C](../notes/2026-12-29-effective-author-decisions.md#options)。** 应用依同书现行记录和实际关系，主动提供当前工作直接依赖的取舍原意、所指、范围、条件及例外。明确暂缓与已定取舍分开，保留仍未定的部分及最新再谈约定。未绑定对象的旧安排仍须可发现，主创判断本场是否适用，按需用 [20](VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions) 查细节和来历。改口、撤回、改期或恢复后，在下一次依赖相关内容的请求前核实变化，保留仍成立的部分，不恢复旧约束。已提供的同一原件不重复，主动提示不算主创已查阅或获得操作权。按[30 项分工](../notes/2026-12-29-effective-author-decisions.md#items)和[维护原则](../notes/2026-12-29-effective-author-decisions.md#lifecycle)实施。**同日第三维整体定稿。** 按[完整模板](../notes/2026-12-29-effective-author-decisions-messages.md#template)和[更新方式](../notes/2026-12-29-effective-author-decisions-messages.md#changes)选用已定取舍、明确暂缓、本次变化、可查线索、范围与缺口五部分。已有原话或回执足够时不重复，没有独立信息时不追加整条消息。实施与验证沿[48 个场景](../notes/2026-12-29-effective-author-decisions-messages.md#scenes)及 [G1、AU11 原任务](../notes/2026-12-29-effective-author-decisions-messages.md#proof)推进。

**材料引用核对（原提议）。** 沿 [ADR-0038](../adr/ADR-0038-work-author-decisions.md) 按需核对本书有效取舍。初始概况只能帮助发现材料。模型主动读取取得的具体项须核同作品、实际观察、完整覆盖、稳定身份和当前版本，才能作为有效决定引用。旧对话里的作者原句、动作回执、计数和只含标题的目录都不能单独证明当前效力。同一原生调用批次的其他输出不能引用本批尚未返回的决定。后继请求、压缩后恢复、候选提交前分别核当前版本。已调整、已撤销的旧项仍可解释原稿，不能继续证明当前选择。核查时分别记录模型是否读到和作品是否遵循，不能仅按调用次序认定使用。

---

### 5.5 改口后跨会话续写

**2026-12-14 作者选 A，前向设计。** 假设《雾渡》已采纳的正文写「船离岸三丈，柳三娘还站在岸上」，作者随后明确说「这趟渡江，改成柳三娘跟沈砚一起上船」，这项改口已生效。换会话后只说「接着写船到江心后的情节」。本例要求起草后文，前文尚未改写。

**对主模型的协作要求。** 沿现有[创作指引](../../../apps/novel_application/lib/novel_application/session_history.ex#L14)说明通用原则。先核实正文写到了哪里、作者现在对这场戏有何安排。若作者已明确改变同一事件的走向，且本次要按该走向向后写，先交续稿，随稿指出前文尚待衔接的具体原句。无需再问已定的事。若作者问「原文里谁上了船」，仍据正式原文回答。只试过的写法、其他场次的决定和未采纳稿的细节都不能替代本次决定。

#### 从请求到交稿

```mermaid
flowchart TD
    Start(["作者在新会话要求续写"]) --> Base["应用提供本书概况、当前依据及查阅线索"]
    Base --> Need{"主模型还缺什么？"}
    Need -->|可查的材料| Read["应用按请求读取取舍或正文"]
    Read -->|原文、版本和范围进入下次请求| Need
    Need -->|求证后仍缺作者选择| Ask["模型提问，应用等待"]
    Ask -->|收到本次提交的答复| Need
    Need -->|走向已明确| Draft["模型按新决定续写，指出前文差异"]
    Draft --> Check{"应用核对引用、版本和写入位置"}
    Check -->|材料已变化| Need
    Check -->|通过| Show(["交付候选稿，前文原样保留"])
```

图中每次返回主模型，都用同一创作目标和实际收到的材料继续。读多少、先读哪项由主模型判断。可查材料缺失时先查，确实取不到时说明缺口，暂停依赖它的操作。只有求证后仍有影响本次的互斥走向，才让作者选。若本次只要试读，则在对话里回应，不交候选。

#### 应用和主模型的伪代码

以下以同章末尾续写为例。缩进表示职责和先后关系，中文步骤是设计说明。主模型的判断沿现有工具调用和回复表达，应用无需新增剧情判断接口、额外评审模型或逐章扫描。

```text
前次对话 · 作者明确改口
    主模型按需查 read_archive(facet="decisions")，核对所指和范围
    若同一事项已有有效决定
        变更 ← {operation="adjust", statement=作者原话, target=已读原决定的引用, scope=原范围}
    若旧写法只见于正文，此前没有对应决定
        变更 ← {operation="record", statement=作者原话, scope=实际适用范围}
    主模型调用 identify_author_decisions(作者消息引用, [变更])
    应用核对原话、作品及范围，调整时还要核对原决定身份和版本
    在事务内复核并提交新版本，成功后才返回生效回执，正式正文不变

本次对话 · 应用驱动同一个主模型
    将作品概况、本次目标、直接相关的现行取舍及查阅线索加入新会话
    当运行允许继续
        实际请求 ← 组装本次会话并核对材料时效(当前允许的工具)
        回复 ← 主模型(实际请求)
        若请求读取
            结果 ← 按本书和读取范围执行工具(回复中的调用)
            保存结果及来源、版本、覆盖范围或错误，供后续请求使用
        若提出有效问题并请求等待
            暂停依赖该答案的工作，收到答复后按已答和未答情况接续原目标
        若请求交稿
            依据 ← 核对实际请求中可用的引用(回复.used_materials)
            校验(依据, 目标章, 已读范围, 底稿版本, 追加位置)
            若材料失效，返回原因供主模型重查，不交付旧结果
            若核验通过，交付候选及实际说明，正式正文不变
        若收到最终普通回复，显示并结束

本次对话 · 主模型的协作要求，供模型在每次请求中判断
    缺当前安排 → read_archive(facet="decisions")
    缺衔接原文 → 定位章节后 read_chapter(目标章)，按需续读
    关键材料取不到 → 说明缺口，停下依赖该材料的工作
    求证后仍有必须由作者选择的分歧 → ask_author，再 wait_for_author
    新决定明确适用 → 按其走向写，保留原文中仍适用的细节
        propose_prose(mode="append", chapter_id=目标章, base_hash=已读底稿版本,
                      body=续稿, used_materials=实际采用的正文与取舍引用)
        若前文仍是旧写法，在正文外指出具体差异

作者另行采用时 · 应用
    在写事务内复核(作者动作, 候选身份, 依据版本, 写入位置, 底稿, 授权)
    通过后只写已授权的内容并返回回执，条件已变化时保留候选，按原规则重议
```

例如模型在船舱续稿中写柳三娘替沈砚按住被风卷起的当票，另在对话里说「这段按柳三娘同行来写。前文还有一句『船离岸三丈，柳三娘还站在岸上』，这次没动。」续稿中的动作是本次创作，不是对前文事实的转述。

**现有接入点与限制。** [取舍版本](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L21)按同一决定的前后关系确定，已撤销和暂缓项不作为当前取舍。[概况](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L95)通过 `decision_sources` 给出类型、数量和入口。[主模型请求](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L917)沿本次会话组装，不要求作者重述旧对话。已定取舍与正文按需读取，分别保留作者原话及适用范围、正式原文及覆盖范围。判断“这趟渡江”是否指同一事件，依赖主模型理解上下文，应用不按角色名或时间先后裁决。

[实际引用绑定](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L50)核实模型申报的每对 `observation_ref` 和 `source_ref` 能否从实际请求取得有效材料。已读前文用于衔接，读到的决定约束后续走向。两项可以同时有效。作品或章节范围由应用核对，场次限定还要由模型读懂原话。[交稿](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L228)及[正式采用](../../../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L16)分别核验。模型漏读、漏报或理解有误，不能靠这些检查自动识别。按 [AU-05](../acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照) 同时检查实际请求、引用、稿件内容、提醒和前文是否保留。

---

## 6. 旧版执行边界（历史记录，现行以 §5 为准）

| App | 改什么 | 不改什么 |
|---|---|---|
| novel_domain | AssemblyPolicy、OmissionNote 纯 struct；DialogueContext 增量字段；ChapterSummary 领域规则（状态流转） | 既有 MicroPlan/TurnResult 契约 |
| novel_application | ContextAssembler 接 policy/omission；TurnExecutionService L2~L5 组装与降级；maintenance 摘要用例 | Planner 判定逻辑、GateOrder、AdoptionWorkflow 主流程 |
| novel_persistence | chapter_summaries schema/migration/repo；WorkspaceContext fetcher 返回结构化章条目与摘要 | 既有 reading projection 口径 |
| novel_agent | （仅 CP2）chapter_summary 生成走既有 CreativeProvider 通道，不新增 provider 类型 | real.ex 三锚点模板、stub 既有锚点 |
| novel_web / frontend | trace why 面板透出 omission 摘要（可后置 checkpoint） | Channel 契约主体 |

明确不改：`real.ex` prompt 模板锚点；`to_prompt_text` 的「## 已采纳章节」标题格式（slice_verify 测试 provider 以它计算增量规划起点——这是测试侧消费产品真实 prompt 文本，不是产品感知验收）。

---

## 7. 与既有机制的关系

- **AU-03 长会话压缩（SC-F1）**：会话维度的"最近 turn + session 早期摘要"已有最小实现；本契约是**作品正文维度**的同构治理，复用其"摘要是派生物、原文仍可查"原则，不动其实现。
- **AU-09 memory recall**　已确认记忆保留原有范围和来源，旧自动章摘要不转入记忆。
- **VS-00B**　保留作品来源与覆盖。对前文的判断可追溯到相应版本。
- **导出/阅读投影**：`ReadingProjectionRepo.accepted_chapter_prose/2` 仍是正文单一源；摘要绝不反向污染正文投影。

---

## 8. 实现分期（checkpoint，每期独立可验收）

> 每个 CP 须按承重七问补 slice 设计后才可编码；本节冻结范围与验收方向，不替代 slice 文档。
>
> 分期依据是**数据依赖与杠杆率**（`08` §8 同一原则），与当前接入模型的能力无关：CP0 先冻结坐标与缺失策略；CP1 不引入新对象先把既有裁剪策略化；CP2 自动章摘要已退役；CP3 依赖 fetcher 结构化；CP4 依赖规划链路改造；CP5 把读者效果与质量预检接入创作输出闭环。

### CP0 — WritingCoordinate + MissingPolicyResult（先把"这一轮到底在写哪里"固化）

- **范围**：冻结 `WritingCoordinate` / `MissingPolicyResult` 值对象与推导规则；DialogueFrame 或 prose_writing tool_input 中必须携带坐标；确认路径保留原计划坐标与原作者输入引用；hard missing 场景不调用 provider；trace 记录坐标和缺失决策。
- **Proof**：首稿/续写/重写三类输入推导出不同 `authoring_mode`；缺目标章的重写请求返回可解释 block 且没有 provider 调用；确认执行能复用原轮坐标；坐标字段进入 trace；I1/I2/I3 不变量仍过。
- **Gap 关闭**：G11、G13 的 hard missing 部分，并降低 G9 的确认路径风险。

### CP1 — 策略化省略 + 预算 profile 化 + 缺失上下文归正（零新对象，把"补丁"升级为设计件）

- **范围**：AssemblyPolicy/OmissionNote struct；`@prior_prose_max_chars` 迁入 policy 并落为 §3.2 profile 矩阵（profile 由 application 从 Gateway provider registry 的当前 provider/model 解析，地板档初值 2000）；tail_slice 截断产生 OmissionNote（reason=:budget_limited，replacement=nil）；`context.downgrade.done` 事件 + trace_summary 透出；`context.assemble.done` 增加 omission_count/assembly_policy_id；**确认派发路径与正常路径同源组装**（`handle_confirmation_dispatch` 重新组装 DialogueContext、注入 chapter_prose_reader、恢复原轮作者输入——恢复来源由 slice 设计定，关 G9）；**fetcher 异常 fallback 为明确空上下文 + trace warning**（关 G10 / AU-03 GAP-08）。
- **Proof**：单测断言截断必产 note/事件、不截断不产；不同 provider 配置下解析出不同 policy_id 且写入 trace（VS00C-I7 的最小证明）；确认路径执行的 prompt 含与直接路径同源的上下文段（重写已有正文章时 prior_prose 非空）；fetcher 抛错时 turn 不崩且回复诚实说明读不到背景；确定性 provider 全链路跑 I1/I2/I3 不破；外部 driver 从日志/trace 断言降级事件出现在真实 wire。
- **Gap 关闭**　G2、G4、G9、G10。G3 现按 §5 核实读范围。

### CP2 — 自动章摘要方案退役（2026-12-12）

此前希望用自动压缩替代未读正文。现以 §5 规定的按需回查、可见版本与覆盖履行 G3、G5。旧稿实际选择的材料仍按原版本核对。真实作者体验由 [B54 §7.4](../../../tasks/slices/B54-continuity-time-and-state.md) 跟踪。

### CP3 — 结构对象分层进入创作上下文

- **范围**：fetcher 返回结构化章条目 `{title, seq, summary(计划), has_prose}`；L2 注入目标章计划摘要与前后章位置；`resolve_target_chapter` 改读结构化条目（行为不变）；`current_chapters`/「## 已采纳章节」保持兼容。
- **Proof**：写第 N 章首稿的 prompt 含该章计划摘要与卷内位置；I2 输入差异不变量仍过；既有 P1 章节 slice 全部复跑通过。
- **Gap 关闭**：G6、G1（tool 侧形成独立分层组装，planner 侧不变）。

### CP4 — 章计划结构化（方向层进入 L2，关闭 `08` NEM-GAP-03）

- **范围**：规划动作的章计划产出从自由文本摘要升级为要素四件套结构（章功能定位 / 目标四件套：情节推进·人物变化·信息释放·伏笔动作 / 情绪定位 / 断章要求，`08` E18-E22）；物化到章结构（`chapters.summary` 演进或伴生结构，落地时定）；写章时 L2 注入结构化方向而非一段散文。涉及规划链路（planner 输出 schema、物化层），是本组上下文契约中改动面最大的 checkpoint，故置于 CP3 之后。
- **Proof**：规划采纳后章结构含四件套字段；写该章首稿的 prompt 含方向信息；确定性 provider 与真实 LLM 两档验收（沿用既有规划 slice 模式）；增量规划（追加章）兼容。
- **Gap 关闭**：`08` NEM-GAP-03；L2 方向层从"计划摘要近似"升级为完整形态。

### CP5 — ReaderEffectBrief + 创作输出自报告（把质量门前移到写前）

- **范围**：从章计划 E18-E22、作者意图、continuity/quality findings 组装 `ReaderEffectBrief`；prose_writing 渲染层加入读者效果与风险约束；CreativeProvider/TurnResult 允许承载 `CreativeOutputSelfReport`（字段为非权威线索）；quality gate 和 maintenance 可消费自报告，但不得直接采纳为事实。
- **Proof**：写章 prompt 含 intended emotion / hook / promise 或明确 omission；AI 输出可带 assumptions/risk_flags，trace 可见但作品事实不因其自动改变；质量门能把 risk_flags 转成 warning/confirm/block 之一；没有 ReaderEffectBrief 时按 MissingPolicyResult 降级并留痕。
- **Gap 关闭**：G12、G14，并把 v2 31 质量门从纯后验提升为写前约束。

---

## 9. 明确 defer（不属于本契约，防 scope 蔓延）

| 项 | 归属 |
|---|---|
| 风格层对象（style_sample / writing_preferences / brief / feedback_patch） | 后续独立 contract pack（v2 23 全文为依据）。defer 理由：独立的对象体系、优先级规则与采纳路径，超出上下文组装单一消费面——**不是**因当前模型能力或"质量后置"（该排期决策不构成设计约束） |
| state_snapshot / timeline_event / foreshadowing 独立对象 | 22 其余对象；伏笔/规则现以 memory_items 承载已满足 P1 |
| 五本账对象化（弧光/冲突/信息/情绪曲线/承诺）与三态对账机制 | `08` NEM-GAP-05/06，独立 contract pack（依实际作品来源与规划数据核定） |
| 场级 craft 槽（场景目标/出场人物议程/情绪） | `08` NEM-GAP-04，接续既有创作槽位方向（目标字数槽同型），属规划/槽捕获链路而非上下文组装 |
| 组装八维度中 relevance ranking（embedding）、sensitivity、risk 完整落地 | memory/context policy 后续 slice（VS-00B §6 同源延期） |
| per-consumer ContextPacket 全集与 planner_context 重构 | v3 06 §20 ADR 候选成熟后 |
| token 精确估算（字符数→token 的换算精度） | 后续优化；**注意预算 profile 矩阵本身已属 CP1（§3.2），不在此 defer 之列** |
| 有效期窗口（valid_from/until）参与召回 | AU-09 GAP-08 既有归属 |

---

## 10. ADR 候选

1. **DialogueContext v3 envelope**（v3 06 §20 已列）：omission_notes / assembly_policy_ref 字段进入 envelope 的正式冻结——CP1 落地后提。
2. 原第 2、3 项有关自动章摘要的来源类型与采纳档位随 CP2 退役。
4. **WritingCoordinate 成为 DialogueFrame 一等字段**：坐标由 Planner 产出还是 ContextAssembler 推导，需在 CP0 slice 后冻结。
5. **CreativeDecisionPacket / CreativeOutputSelfReport**：是否升级为 schema SSOT，及哪些字段进入 provider JSON contract，需在 CP5 前提 ADR。
6. **MissingPolicyResult 严重度枚举**：block / confirm / degrade / omit 是否作为跨 capability 通用枚举，需与 v3 06 context policy 对齐。

---

## 11. 验收入口

按仓库现役验证入口执行。原文分页、有效来源、跨会话候选、作者裁决及回看由实际产品测试直接验证。桌面使用外部操作真实 Tauri 窗口，核对候选和正式稿、实际请求、阅读反馈与后续创作。实测边界及未完成项见 [B54 §7.4](../../../tasks/slices/B54-continuity-time-and-state.md#74-统一创作-agent-的续写依据2026-12-12进行中)。

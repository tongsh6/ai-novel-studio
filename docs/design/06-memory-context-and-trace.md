# Memory、Context 与 Trace 草案

> 状态：历史设计草案（2026-05-02），含后续业务裁决。ADR-0037 退役旧 ContextPacket、独立记忆治理及 Trace/Replay 运行机制；保留真正创作所需的信息、真实来源与作者取舍。当前 Memory、决策跟踪和实际模型日志的责任见 [能力图谱 §4](00f-capability-atlas.md#4-2026-12-23-现役职责与暂退能力)；不得按旧字段与表恢复功能。
>
> 角色：定义 v3 中 memory、DialogueContext、ContextPacket、DecisionTrace、BehaviorTrace、ToolTrace 与 replay 的职责边界、候选结构和不变量。本文是 ADR 前的 contract 草案，不直接冻结最终 schema。
>
> 相关文档：
>
> - `00-vision-and-engineering-roadmap.md` — v3 愿景与工程推进方式
> - `00b-end-to-end-dialogue-flow.md` — 一次 turn 的动态主链
> - `00d-runtime-architecture.md` — v3 运行时架构视图
> - `01-user-llm-workbench-interaction-model.md` — 用户、LLM、工作台交互模型
> - `02-dialogue-frame-and-micro-plan.md` — DialogueFrame / MicroPlan 协议草案
> - `03-capability-toolbox-contract.md` — Capability Toolbox 协议草案
> - `04-execution-orchestrator.md` — Execution Orchestrator 协议草案
> - `05-turn-behavior-and-state-model.md` — Turn Behavior 与状态模型草案
> - `contracts/VS-00D-ai-guided-authoring-contract-pack.md` — AI 引导式创作三层 contract 与 AI message layer
>
> 本文不做：
>
> - 不定义数据库表、migration 或索引细节
> - trace summary 的 UI 消费契约由 `07-workbench-ui-contract.md` 收束；前端面板视觉仍不在本文冻结
> - 不定义全局 contract 索引，留给 `00c-state-and-contract-atlas.md`
> - 不定义具体 embedding、向量检索或 provider 实现
> - 不要求 replay 重新调用 LLM

---

## 1. 定位

v3 中，memory、context、trace、replay 是四个不同概念。

```text
Memory = 系统可长期或中期引用的事实、偏好、作品状态、候选和历史摘要。
Context = 本轮给某个消费者使用的受控上下文包。
Trace = 本轮认知、建议、裁决、工具、行为和输出的结构化事实链。
Replay = 基于 trace 与版本引用重建“为什么发生”的能力。
```

它们位于 v3 主链的横切层：

```text
AuthorInput
→ DialogueContext assembly
→ Dialogue Planner
→ DialogueFrame
→ MicroPlan
→ Execution Orchestrator
→ ToolRequest / ToolResult
→ BehaviorState
→ TurnResult
→ DecisionTrace / Memory update / Replay
```

本文的目标不是“把所有信息都喂给 LLM”，也不是让 Context Assembler 替模型穷举本轮相关知识。

本文的目标是：

1. 让 APP 提供可审查、可回放的最小可信底座，并执行权限、预算和版本边界。
2. 让模型能在 run 中按需求证，让真实观察进入后续模型请求，而不是只留在工具日志。
3. 让 Orchestrator 能审查 context provenance、权限、预算和状态快照。
4. 让 ToolRequest / ToolResult / Observation 的来源、版本与后续消费可追踪。
5. 让 BehaviorState open / update / close 可回放。
6. 让 TurnResult 说出的每个执行事实都有 trace 支撑。
7. 让后续 UI 可以展示解释摘要，而不是暴露内部日志。

一句话：

```text
Context 提供可信底座与证据索引，模型按需求证；
Trace 让系统解释已经做过的；
Replay 让工程能复盘为什么这样做；
Memory 让长期协作不会每轮失忆。
```

---

## 2. 为什么必须单独定义

没有独立的 memory/context/trace/replay 设计，v3 会出现三种失控：

| 失控方式 | 典型表现 | 后果 |
|---|---|---|
| Prompt dump | 把会话、作品、工具结果、数据库对象全塞进 prompt | 成本高、隐私不清、输出不稳定 |
| Log dump | 把 provider logs 当成 DecisionTrace | 无法解释系统裁决，无法验证状态采纳 |
| Memory drift | LLM 一句话就变成长期记忆 | 错误事实长期污染创作上下文 |

v3 的关键不是“记住更多”，而是“知道为什么记、给谁看、什么时候忘、怎么回放”。

设计原则：

1. Memory 需要 provenance，不是 prompt 片段。
2. Context 是按消费者和目的组装的，不是全局对象 dump。
3. Trace 是系统事实链，不是自然语言日志。
4. Replay 默认不重新调用 LLM。
5. UI 消费 trace 摘要，不直接消费原始内部 trace。
6. 写入 memory 必须经过 Orchestrator 或明确 adoption / confirmation 边界。

---

## 3. 四层模型

| 层 | 对象 | 主要问题 | 主要消费者 |
|---|---|---|---|
| Memory Layer | `MemoryItem`, `MemorySet` | 系统长期或中期应该记住什么 | Context assembler, Planner, tools |
| Context Layer | `DialogueContext`, `ContextPacket` | 本轮给谁看哪些上下文 | Planner, Orchestrator, tools |
| Trace Layer | `DecisionTrace`, `BehaviorTrace`, `ToolTrace` | 本轮做了什么、为什么做或不做 | Replay, audit, debug, UI summary |
| Replay Layer | `ReplayCase`, `ReplayView` | 如何不靠猜测重建决策链 | tests, debug, regression review |

关键分界：

```text
Memory 可以被未来 context 引用；
Context 是本轮输入快照；
Trace 是本轮发生事实；
Replay 是读取 trace 后的解释和校验能力。
```

---

## 4. Memory Layer

### 4.1 Memory 不是 prompt

MemoryItem 是带来源、作用域、置信、生命周期和权限的结构化对象。

它不是：

- 原始聊天记录的全文堆积。
- LLM 自己生成后自动永久保存的“事实”。
- 为了省事塞进下一轮 prompt 的字符串。
- UI 可以随意修改的本地状态。

它是：

- 可被 context assembler 引用的事实或摘要。
- 有 provenance 的作品状态、作者偏好或会话结论。
- 可过期、可替代、可撤销、可降权的对象。

### 4.2 Memory 分类

| 类型 | 含义 | 示例 | 写入边界 |
|---|---|---|---|
| `author_preference` | 作者长期偏好 | 喜欢慢热、偏现实主义 | 作者确认或多轮稳定信号 |
| `project_canon` | 已采纳的作品事实 | 主角姓名、世界观规则 | adoption / confirmation 后 |
| `session_summary` | 当前会话摘要 | 最近讨论了三个女主方向 | Orchestrator 采纳的摘要 |
| `candidate_memory` | tentative 候选 | 三个开局方向 | 工具或 Planner 生成，经 trace 记录 |
| `behavior_memory` | open / closed behavior 摘要 | 等待确认第二个方向 | BehaviorState lifecycle |
| `tool_observation` | 工具返回事实 | 检索、校验、预算估计 | ToolResult 集成后 |
| `system_capability` | 系统能力说明 | 当前可用工具、限制 | registry / config |
| `debug_memory` | debug / replay 辅助 | 失败原因、重试 lineage | trace / replay 工具 |

约束：

1. `project_canon` 必须来自 adoption / confirmation / explicit write。
2. `candidate_memory` 不能被当成 canon。
3. `author_preference` 不应由一次随口输入永久写入。
4. `debug_memory` 不能进入普通创作 prompt，除非明确 debug context。

### 4.3 MemoryItem envelope 草案

| 字段 | 必须 | 含义 |
|---|---|---|
| `memory_id` | 是 | MemoryItem 唯一标识 |
| `memory_type` | 是 | 类型，如 author_preference / project_canon |
| `scope` | 是 | author / project / session / workstream / system |
| `content_ref` | 是 | 内容引用或摘要引用 |
| `content_summary` | 是 | 可用于 context 组装的简短摘要 |
| `provenance_refs` | 是 | 来源 turn / frame / decision / behavior / tool |
| `confidence` | 是 | high / medium / low |
| `stability` | 是 | tentative / confirmed / canonical / archived |
| `sensitivity` | 是 | public / private / sensitive / debug_only |
| `write_policy` | 是 | 谁可以创建、更新、归档 |
| `read_policy` | 是 | 哪些消费者可以读取 |
| `freshness` | 是 | 是否新鲜、可能过期或被替代 |
| `supersedes_ref` | 否 | 替代的旧 memory |
| `expires_at` | 否 | 过期时间或策略引用 |
| `trace_ref` | 是 | 创建或更新它的 trace |
| `version` | 是 | memory contract 版本 |

### 4.4 Memory lifecycle

```mermaid
stateDiagram-v2
    [*] --> Observed
    Observed --> Candidate: captured as tentative
    Candidate --> Confirmed: author confirms / adoption
    Confirmed --> Canonical: project state accepted
    Candidate --> Archived: not used
    Confirmed --> Superseded: revised
    Canonical --> Superseded: revision adopted
    Candidate --> Expired: freshness policy
    Confirmed --> Archived: author removes / project closes
    Superseded --> [*]
    Archived --> [*]
    Expired --> [*]
```

生命周期约束：

1. `Observed` 不能直接成为 `Canonical`。
2. `Candidate` 可以进入 context，但必须标记 tentative。
3. `Confirmed` 仍可能被后续 revision 替代。
4. `Canonical` 的撤销必须走 revision / compensation，而不是删除 trace。
5. 每次状态变化必须留下 MemoryTrace 或 DecisionTrace 引用。

### 4.5 记忆写入治理策略（实现层契约，AU-09 反馈 16/17）

§4.2 是设计层抽象分类；本节冻结**实现层**写入治理，落到 `NovelFoundation.Enums.MemoryType` 枚举与采纳链路，回答“写什么类型、何时写、不写什么、如何更新/废弃、召回是否消费”。这是 `AU09-memory-taxonomy-write-policy` 的冻结契约。

#### 4.5.1 实现层 MemoryType 与归属层

| MemoryType | 含义 | 归属层 |
|---|---|---|
| `CHARACTER_PROFILE` | 角色长期演化设定（核心欲望/缺陷/弧光变化等，**超出主档案的演化事实**） | 角色记忆 |
| `CURRENT_STATE` | 角色/世界**当前状态**（伤势、所在、知道什么、此刻处境） | 角色记忆 |
| `RELATIONSHIP` | 角色间关系**变化**（结盟、敌对、背叛） | 角色记忆 |
| `WORLD_RULE` | 世界硬规则 | 设定记忆 |
| `STYLE_RULE` | 文风/语气规则 | 风格记忆 |
| `CONSTRAINT` | 创作约束 | 约束记忆 |
| `FORESHADOWING` | 伏笔/线索与回收 | 伏笔记忆 |
| `PLOT_FACT` | 已确认剧情方向事实 | 剧情记忆 |
| `DRAFT_CONTEXT` | 大纲/草稿上下文 | 草稿记忆 |
| `AUTHOR_PREFERENCE` | 作者长期偏好 | 偏好记忆 |
| `IDEA` | 未定型灵感 | 灵感记忆 |

**角色主档案 ≠ 角色记忆**：角色的**主体身份**（姓名、别名、叙事角色 `narrative_role`、长期设定底座）写 `Character` 主档案（`character_seed` 采纳，**不写记忆**，见 `21-novel-object-model §7.2` 与 `AU09-character-dossier-roundtrip`）。角色的**演化/当前状态/关系变化**写**角色记忆**（`character_evolution_seed` 采纳 → `CHARACTER_PROFILE`/`CURRENT_STATE`/`RELATIONSHIP`）。两者互补：主档案是稳定底座、单一源；角色记忆是随剧情累积、可召回、可废弃的连续性事实。

#### 4.5.2 采纳写入映射（artifact_type → 落位）

| 采纳的 artifact_type | 落位 | MemoryType |
|---|---|---|
| `character_seed` | `Character` 主档案 | —（不写记忆） |
| `character_evolution_seed` | 角色记忆 | `CHARACTER_PROFILE` / `CURRENT_STATE` / `RELATIONSHIP`（按内容分类，默认 `CHARACTER_PROFILE`） |
| `foreshadowing_seed` | 记忆 | `FORESHADOWING` |
| `world_rule_seed` | 记忆 | `WORLD_RULE` |
| `style_rule_seed` | 记忆 | `STYLE_RULE` |
| `constraint_seed` | 记忆 | `CONSTRAINT` |
| `plot_direction` | 记忆 | `PLOT_FACT` |
| `outline_draft` | 记忆 | `DRAFT_CONTEXT` |
| `world_setting`（历史兼容） | 记忆 | 按内容分类 |
| `prose_fragment` / `scene_draft` | Reading Projection（作品事实） | —（不写记忆） |

#### 4.5.3 写入时机与“不写”边界

上述记忆类候选经作者采纳后才写入已确认记忆（status=`CONFIRMED`、source=`AUTHOR_CONFIRMED`、scope=`WORK`、`recallable=true`）。作者本人在对话中作出的明确创作决定按 [§4.5.5](#455-对话中的作者决定) 生效，无需先转成候选。以下内容本身不写入长期记忆：

- 只读查询（如“主角是谁”“列出角色”“查看伏笔”）。
- 普通对话/解释/探索候选（未采纳）。
- 失败 turn、provider 错误、工具失败。
- 角色主体创建（`character_seed`）——只写主档案。

“少写、写准、可解释、可废弃”：若某类记忆不能改善创作上下文，不默认写入。

#### 4.5.4 更新、废弃与召回过滤

- **更新/修订（2026-12-10 Q1C 现役范围）**：作者明确替换同一已确认全书世界规则，经现候选/作者裁决事务使旧版 `SUPERSEDED`、新版 `CONFIRMED`，复用 `version`（同一修订链递增）和既有 `supersedes_ref` / `superseded_by_ref`（同一事务写双向关系）。不静默覆盖锁定内容；不把剧情时间推进、例外规则或追加素材当替代。不新增当前版本表、`is_active`、历史兼容或通用版本引擎。
- **废弃/归档**：`DEPRECATED` / `ARCHIVED` 表达撤下与归档，不混作内容修订；具体作者入口与有效期操作由实际消费者核定，不声称当前存在独立记忆管理服务。
- **现役读取事实**（`WorkArchiveRepo`）：普通规则/伏笔读取及计数消费当前 work、status∈{`CONFIRMED`,`STABILIZED`}、`recallable=true`；`SUPERSEDED` 自然退出正常取材。有效期窗口字段尚未进入该读口的现役判定，沿 B64/B54 核实际位置适用性，不在 Q1C 实现。
- **来源可解释**：现已提交 Interaction 裁决与实际 memory_id/adopted_effect 承载写入来源，历史作者输入及版本原文不改写；`source_id` 尚无现役记忆消费者，不再为本次替代另建来源账。

#### 4.5.5 对话中的作者决定

**2026-12-13 作者确认方案 B，产品边界已定，尚未实施。** 作者在对话中明确纠正、否定或确定创作方向时，这次表达本身就是对该项取舍的授权。应用保存作者原话和实际适用范围，提交成功后向作者展示记住了什么，允许查看依据、调整和撤销。无需另说“记住”、填写档案或再次点击采纳。

| 《雾渡》中的表达 | 后续应尊重的决定 | 不得推导出的结论 |
| --- | --- | --- |
| 沈怀舟不是反派 | 不按反派塑造沈怀舟 | 他是正面人物，或从未做过坏事 |
| 北坡埋着前妻是已经删掉的想法 | 后续创作不再沿用这一构想，允许作者主动重议 | 删除旧讨论、旧稿，或另定墓地 |
| 柳三娘的年龄也没定 | 保留未定，不擅自给出确切年龄 | 抹掉正文已有的年龄描写 |

同一句话中的独立取舍可以分别调整。人物、章节、时间和用途按作者原意限定。“这里的老陈不是陈树生”只排除这处指向。“这章先别揭谜”只约束这一章。“试试父亲还活着”只用于试写。讨论、举例、角色台词、假设、模型推断或仅仅舍弃一个候选，均不足以据此确立长期决定。指向未明时先查证，不能确定的部分保持未定，不耽误其他已明确事项。

模型负责结合上下文理解意图和判断适用性。应用核对真实作者输入、作品、所指对象、范围和可执行效果，保留原句与生效结果的联系。不能靠关键词判定作者已拍板，也不能用模型改写代替授权。决定可作为同一作品后续创作的依据，不因此自动采纳方案、改写正文或正式档案、归并人物或跨作品建立偏好。涉及这些效果时分别遵守 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#作者直接管理作品资产2026-12-11)。

后续创作按 [§5.1](#51-dialoguecontext) 从当前作品按需取得仍有效的决定。查阅相关人物、章节或创意时应能发现相应决定，即使该人物尚无小传。换会话不要求作者重述，也不复制全部旧对话。之后明确改口只替代实际冲突的部分。调整或撤销后，旧记录可回查，不能因重新读取旧消息或候选而恢复效力。撤销本身不确立相反结论。

以上约定作者可观察的效果，不预定新增表、记忆类型或模型工具。[跨会话验收与现状](../../tasks/slices/VS-00G-fact-inventory-run.md#对话决定的跨会话使用)

#### 4.5.6 作者决定怎样进入现有创作链

**2026-12-13 首步契约。** 产品授权以 §4.5.5 为准。具体对象、提交与查阅契约见 [ADR-0038](adr/ADR-0038-work-author-decisions.md)。先让没有小传的沈怀舟也能带着作者的取舍进入下次创作。作者说过什么、当前哪几项仍有效、模型这次读到了什么，分别有可核对的依据。

| 要回答的问题 | 既有落点与缺口 | 当前职责 |
| --- | --- | --- |
| 作者说了什么 | [作者输入](../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1097)和[原文选择](../../apps/novel_application/lib/novel_application/author_content_tool.ex#L74)能定位实际消息。现有原文登记交付的是候选 | 复用同作品、会话、提交和原句区间的核验。主 Agent 结合完整上下文分辨取舍、条件、否定和试写。保留能说明含义的原话，不能只截“反派”二字或拿模型概括充当作者授权 |
| 哪些取舍已生效 | [InteractionRepo](../../apps/novel_persistence/lib/novel_persistence/interaction_repo.ex#L146)已有作者动作记录。[现行裁决供给](../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L328)主要处理本会话动作和已绑定候选的结果 | 优先复用本书已提交的作者动作。保留每项决定与原始提交、对应原句的联系，同一消息中的多个决定各自可辨。调整、替代、撤销指向具体旧项，保留原话与先后关系。由同一处计算当前有效结果，档案、对话回执和模型取材共用 |
| 决定指向谁 | 正式人物有稳定身份，名字允许重复。未写小传时也可能已有正文或作者明确指称 | 有真实目标时绑定目标，只有原文时保留该处指称、出处和范围。没有正式人物也能从本书取舍中查到原句。名称用于发现，不能凭同名关联正式人物。不能唯一定位时不扩展到全书，影响眼前操作再问 |
| 整理结果怎样复用 | [人物与称呼整理](contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理)要求复用有效结果和实际查阅范围。当前档案与查章工具能读原材料，尚无可重开的经历整理结果 | 模型可整理已有文本，应用保留可回查的出处、版本与范围。整理结果可随原文失效。作者独立决定仍按其范围有效。两者冲突时能对照，不能以重整覆盖作者判断 |
| 哪些内容已经写进作品 | 正文由当前阅读投影提供，人物由正式主档案提供，已确认规则和伏笔由可召回记忆提供 | 继续使用原有正式读写入口。不能为一个否定、一个留白或一次称呼纠正自动建人物、写世界规则、把候选改成已采纳，或在另一处重复维护小传 |

**一次表达从提交到反馈。** 当前 [工具执行](../../apps/novel_application/lib/novel_application/authoring_agent.ex#L847)合成观察、候选和问题，[会话提交](../../apps/novel_persistence/lib/novel_persistence/authoring_session_log.ex#L17)同时写入消息与可见交互。沿同一主 Agent 的原生工具交换交付结构化的原话选择、所指和范围。只复用 `register_author_content` 的来源选择能力，保留该工具现有的候选语义。模型没有提交作品的权限。应用检查当前实际供给的作者来源及已提交原文，核对作用对象、可执行效果和当前版本。引用旧话讨论、历史工具返回、助手复述都不能单独触发新的决定。原句存在也不能证明文学理解正确，因此必须让作者看到具体结果并能纠正。

同轮既有取舍又有续写要求时，已生效的取舍要能进入同轮下一次实际请求。若模型在同一批调用中也提出旧方向的稿件，不能把尚未返回给模型的决定回填为该稿的创作依据。先保留真实稿件和前后次序，按已有候选规则核定可用动作。模型仅在聊天中复述取舍而未交付可核定来源时，按未完成记录取证，不在前端解析回复补写。

同一项的生效结果和可恢复回执在同一事务提交。收到消息、模型说“记住了”、本轮结束都不能替代提交事实。重试同一提交不重复生成决定，后续作者主动改口则保留为新的选择。部分未定不阻止其他明确项生效。提交失败、取消或断线时按已有提交恢复，保留未发输入，不靠流式文字推断成功。调整或撤销前核对该项仍是作者看到的版本，避免旧窗口覆盖后来的决定。

**下次创作如何发现。** 在[现有作品档案读取](../../apps/novel_application/lib/novel_application/work_archive_service.ex#L18)中让模型与界面都能发现本书有效取舍。作品概况只需提供发现入口所需的导航事实，详细内容按需查阅。读取相关人物、章节、创意时能发现相关决定及范围。沈怀舟没有小传时，也可经本书决定的原话和相关出处查证，不要求模型预先知道旧会话编号或猜到曾有争议。对已明确的对象、相关但尚待辨认的指称、仅供历史回查的旧决定分别表达。不能把姓名检索结果直接作为该人的约束。

**求证路径。** 模型判断这次创作缺什么依据、哪些已读材料还适用、何时足以回答。应用给出真实可读入口、范围、续读位置和版本。变更后没有可用的同源新版时，应用通过 `reread` 指出重新查阅的工具和参数，不把改后的答案直接塞入初始资料。操作回执只证明当时发生的事。查不到某份小传不能推出作者从未决定过这个人物的写法。会话导航里的有效取舍数供模型发现资料，作品概览页面不消费这个计数。

沿 [VS-00C §5.3](contracts/VS-00C-creative-context-assembly-contract-pack.md#53-来源保护) 处理材料。实际观察连同来源、版本和覆盖范围进入后继请求。引用只能指向实际供应的有效材料。已选依据被撤销或替代时，旧依据不再授予当前使用资格。还要核对候选交付后才出现的相关决定，不能只检查旧稿当时选择的材料。应用能指出具体变化，语义影响交主 Agent 与作者判断。独立旧稿可重议，讨论和试写都不恢复旧决定的效力。

**先验证复用，再定存储。** 第一选择是复用已有作者来源与提交记录形成唯一的作品读取结果。会话历史用于核对原话，候选收件箱用于处理方案，已确认记忆保留原适用类型。实施前先验证同句多项的稳定定位、会话归档后回查、版本竞争、按作品分页和真实请求引用。若现有记录无法保证这些后果，按缺口评估最小持久化调整。不要同时在会话、人物和记忆里各写一份当前结论。具体字段、工具及迁移尚未冻结。[实施顺序与证明](../../tasks/slices/VS-00G-fact-inventory-run.md#人物档案与作者决定的实施方案)

---

**与真实创作位置衔接（2026-12-04，前向设计评审）**：沿 [08 §7.2](08-novel-element-model.md#72-创作坐标体系) 与 [VS-00C §3.0.1.2](contracts/VS-00C-creative-context-assembly-contract-pack.md#3012-目标绑定与坐标消费)，记忆适用性是基于真实作用位置、有效窗及来源事实的判定，不是全书进度或独立坐标。B64 的章级规则当前允许目标/边界未知时不约束；通过过滤仅意味着未被该规则排除，不证明在该位置确认有效。明确适用、不适用、未知的语义应分别处理，允许必要求证及历史/未来材料的按需读取，不将未知直接写成确定当前事实，不修改当前 AU09 的默认过滤/权限策略或强制 fail-hard。B64 原 owner 核实际消费者是否已有适当表达并决定最小契约，保留原实模验收义务；故事内时间适用性与角色/读者知识范围沿 B54/现信息账，不在本条增加第二记忆机制、存储或全量预装。

## 5. Context Layer

### 5.0 当前作品层职责

在 AI 引导式创作主链中，Context Layer 负责 `VS-00D` 定义的 **当前作品层（Work State Contract）**。它不是把数据库对象直接塞给模型，而是把当前作品状态投影成可供不同消费者使用的 ContextPacket，并最终渲染为 AI message layer 中的 `WorkStateMessage`。

当前作品层必须回答：

```text
这本书现在有哪些可被引用的真实状态？
这些状态来自哪里？
哪些状态缺失、过期、冲突或被预算省略？
这些缺失会影响本轮 Planner 判断、工具执行或质量诊断吗？
```

候选投影范围：

| 投影 | 典型来源 | 进入 AI message 的规则 |
|---|---|---|
| work snapshot | 当前作品元信息、类型、定位、tone | 可以压缩为 snapshot summary，但必须保留来源 ref |
| writing coordinate | 当前 work / volume / chapter / scene / lifecycle / mode | 先于上下文选择产生；不能让 AI 从自由文本里静默猜成事实 |
| chapter state | 章节标题、顺序、计划摘要、前后章位置 | 目标章身份和相邻关系优先级高于普通背景材料 |
| prior prose excerpt | 已采纳正文相邻片段 | 只带与坐标强相关片段；超预算必须有 omission note |
| 作者要求的回顾 | 基于指定版本按需讨论 | 取消写后自动章摘要。回顾不授予原文资格，章纲仍表示设计 |
| character state | 人物当前动机、关系、伤势、立场、弧光阶段 | tentative / confirmed / canonical 必须分开 |
| 连续性依据 | 正文、人物、规则、伏笔与作者决定 | 按写作位置核对，不推断存在独立账本，不自动以摘要补齐 |
| style intent | 作者偏好、风格样本、feedback patch、局部 brief | 与作品事实分层，不得改写 canon |

缺失处理：

1. `absent`：需要的材料不存在，AI message 必须明示缺失。**（VS-00G 守则化升级：承重事实
   缺席时不止"明示缺失"，还注入缺席守则+行为约束——AbsenceDirective，防真空被模型想象填补）**
2. `omitted`：材料存在但因预算、权限或相关性被裁剪，必须产生 omission note。
3. `stale`：材料可能过期，必须进入 freshness note 或降权。
4. `conflicting`：设计态、实现态或记忆冲突时，必须暴露冲突，不能在 context assembly 阶段自行合并。
5. `unauthorized`：当前消费者无权读取时，不进入 provider 可见文本，只进入 redacted trace。

因此，`DialogueContext` 的目标不是“一份给所有 AI 调用的文本”，而是当前作品层的结构化投影；AI message 中的 `WorkStateMessage` 只是该投影按 call site 渲染后的可见部分。

### 5.1 DialogueContext

DialogueContext 是一次 turn 的初始上下文或某次组装的证据快照，**不是“本轮全部作品知识”的同义词**。

它面向本轮主链，回答：

```text
Planner、Orchestrator 和 tools 在这一轮分别应该看见什么；
哪些是 APP 主动提供的最小可信底座与契约必要材料；
这些上下文来自哪里；
哪些内容被省略了；
省略是否会影响执行安全；
这些上下文对应哪个版本和预算。
```

DialogueContext 不是全量数据库快照，也不保证 APP 已预先选尽模型所需知识。它是可审查、可回放、可裁剪的 context assembly 结果。模型后续主动求证产生的观察不静默回写这份初始快照，而是由同一 run 的后续证据快照引用初始 Base 与实际观察。

**同作品会话初始化（2026-12-11 作者确认）**：创建/恢复会话由应用执行现有会话身份、激活与档案恢复，不自动启动模型、不复制旧 transcript 或生成交接摘要。已有作品的空白会话不等于空白作品。每个实际创作 Run 的 `SessionHistory.minimal_base_messages` 以当时真实作品身份、题材及轻量进度概况起步：已挂接卷章、已知位置、正文存在的章节、未知卷位置、已采纳人物/当前已确认记忆数量、概况是否已有实际创作字段、现待采纳候选数量。该概况是有限的导航事实，不授予正文/设计/候选内容读取资格，不推断最后章为当前目标，不宣称有正文即整章完成。沿 `ReadingProjectionRepo.position_snapshot` 与档案现统计的同一权威筛选口径，避免为初始化载入整部书稿；候选存在性及目录来自唯一 `AdoptionRepository.inbox`。会话恢复投影与 UI 同源消费进度和待采纳状态，未知或读取失败不冒充空作品。正文、详细设计、人物、规则、伏笔、候选原文按需读取。普通另开不继承旧会话执行目标；明确从历史位置另开仍遵循 AU03。作品资产跨会话可发现不等于开放全部旧聊天或将未采纳内容混入 canon。初始化事实在每个真实 Run 重新读取，而非为整个会话冻结或另设状态机。

### 5.2 ContextPacket

ContextPacket 是给具体消费者的上下文子包。

| packet | 消费者 | 内容倾向 | 禁止 |
|---|---|---|---|
| `planner_context` | Dialogue Planner | 创作目标、近期对话、候选、open behavior、相关 memory | 全量权限细节、隐藏 policy |
| `orchestrator_context` | Execution Orchestrator | state snapshot、authority、budget、open behavior、trace lineage | 未标注 provenance 的 LLM 摘要 |
| `tool_context` | Capability tool | 工具所需最小输入、权限、预算、trace policy | 无关会话、敏感 memory |
| `ui_trace_context` | Workbench UI | 可展示解释摘要、trace refs、行为摘要 | provider raw logs、敏感内部 prompt |
| `replay_context` | Replay/debug | 结构化对象引用、版本、hash、omission reasons | 依赖实时 LLM 状态 |

### 5.3 DialogueContext envelope 草案

| 字段 | 必须 | 含义 |
|---|---|---|
| `context_id` | 是 | DialogueContext 唯一标识 |
| `turn_id` | 是 | 当前 turn |
| `author_session_ref` | 是 | 作者会话或工作区 |
| `workstream_ref` | 否 | 当前 pending path |
| `context_purpose` | 是 | plan / orchestrate / tool / replay / ui_summary |
| `packet_refs` | 是 | 子 ContextPacket 列表 |
| `included_memory_refs` | 是 | 被纳入的 MemoryItem |
| `included_artifact_refs` | 是 | 被纳入的作品、候选、产物引用 |
| `open_behavior_refs` | 是 | 当前 open BehaviorState |
| `recent_turn_refs` | 是 | 近期对话或摘要引用 |
| `state_snapshot_refs` | 是 | 需要审查的状态快照 |
| `authority_context_ref` | 是 | 权限上下文 |
| `budget_context_ref` | 是 | 成本与预算上下文 |
| `omission_notes` | 是 | 哪些内容被省略以及原因 |
| `assembly_policy_ref` | 是 | 使用的上下文组装策略版本 |
| `token_budget` | 是 | context token 或大小预算 |
| `sensitivity_summary` | 是 | 敏感信息摘要 |
| `trace_ref` | 是 | ContextTrace 引用 |
| `version` | 是 | context contract 版本 |

### 5.4 Context 组装策略

Context assembly 必须显式记录策略。

候选策略维度：

| 维度 | 说明 |
|---|---|
| relevance | 与当前 frame / workstream / target 的相关性 |
| recency | 最近对话、最近修改、最近候选 |
| authority | 消费者是否有权限读取 |
| stability | candidate / confirmed / canonical 是否需要区分 |
| sensitivity | 是否允许进入 LLM prompt 或 UI 摘要 |
| budget | token、成本、工具调用预算 |
| risk | 高风险写入时是否需要更多 provenance |
| omission | 被裁剪内容是否影响安全判断 |

约束：

1. Planner context 可以含创作素材，但不能把 tentative 伪装成 canonical。
2. Orchestrator context 必须足以审查 state、authority、budget 和 open behavior。
3. Tool context 必须最小化，只给工具完成任务所需内容。
4. UI trace context 必须可读，但不能泄露敏感内部 prompt。
5. Context assembly 失败必须进入 recovery 或 fail trace，不能继续假装上下文完整。

### 5.5 Context omission

被省略内容也需要记录。

`omission_notes` 不是为了保存全文，而是为了回答：

```text
哪些内容没有进入本轮 context；
为什么没有进入；
省略是否可能影响安全或输出质量；
如果需要恢复，应该如何重新组装。
```

常见原因：

| reason | 含义 |
|---|---|
| `irrelevant` | 与本轮目标无关 |
| `budget_limited` | 超出 token / 成本预算 |
| `sensitive` | 当前消费者无权读取 |
| `stale` | 已过期或被 superseded |
| `debug_only` | 只能用于 debug/replay |
| `requires_confirmation` | 需要作者确认后才可纳入（**指普通材料**；与 VS-00G 工作假定切分：暂用态是显式【暂定】标注的系统判断，经专用可标注通道注入，非本条约束的"材料"）|

---

### 5.6 求证观察与逐请求证据快照（2026-10-27，VS-00K Proposed）

`02` 的创意探索与作品求证是不同语义：前者共同展开方向，后者为既有事实取得证据。作品求证产生的 Observation 是已执行读取结果的运行视图，不自动成为长期 MemoryItem、candidate 或 canon。

模型调用的知识来源分为：

| 来源 | 责任 | 证据要求 |
|---|---|---|
| Base / APP 预选与派生 | 提供不可猜测的作者意图、坐标、权限、工具、预算、必要版本与契约材料 | 来源、版本、权限、omission 可解释，不声称知识完备 |
| Requested Observation / 模型请求观察 | 模型在统一 AgentRun 中选择只读查询，runtime 返回真实结果 | 必须能关联查询、ToolResult、source/evidence refs、覆盖与可获得的版本/权威信息 |

每次后续模型请求使用自己的证据快照，而不是改写首轮 DialogueContext：

```text
initial_base_ref
+ observation_refs（只含本 run 此前实际返回）
+ request_ref / consumer
+ work/source revision 与 freshness
+ omission / coverage / unknown
```

必须保留的因果链是：

```text
模型信息需求或计划
→ ToolRequest / 只读执行
→ ToolResult / Observation
→ 后续真实模型请求中的观察或安全投影
→ 输出中的 used_context_refs / 假设 / 风险
```

只有工具被调用、只有 trace 记录或只有 `supplied_context_refs`，都不能证明模型实际使用。未返回 used_context_refs 时记 unknown，不由 supplied refs 推导 used refs。越出 Base 公开 refs 与实际观察 refs 的既有事实引用不得获得证据信用；新创作 tentative 不要求旧来源。

Orchestrator、Replay、纯 Reader、确定性 Maintenance / Validator 等非模型创作消费者仍使用各自最小输入，不为了形式统一而强行 agent 化。求证式创作的完整候选契约见 `contracts/VS-00K-evidence-seeking-authoring-contract-pack.md`。

---

## 6. Trace Layer

Trace 是结构化事实链，不是日志文本。

它必须回答：

```text
系统看见了什么上下文；
Planner 如何理解；
MicroPlan 建议了什么；
Orchestrator 为什么允许、拒绝、降级、确认或恢复；
调用了哪些工具；
工具返回了什么；
哪些状态被采纳；
哪些 behavior 被打开或关闭；
TurnResult 为什么这样呈现。
```

### 6.1 Trace 类型

| 类型 | 记录对象 | 作用 |
|---|---|---|
| `InputTrace` | AuthorInput / UI event | 原始输入和入口信息 |
| `ContextTrace` | DialogueContext / ContextPacket | 上下文组装、包含和省略 |
| `FrameTrace` | DialogueFrame | Planner 的结构化理解 |
| `PlanTrace` | MicroPlan | Planner 的行动建议 |
| `GateTrace` | Orchestrator gates | slot / authority / policy / budget 等门禁 |
| `ToolTrace` | ToolRequest / ToolResult | 工具调用和结果 |
| `BehaviorTrace` | BehaviorState lifecycle | durable behavior open / update / close |
| `StateTrace` | state transition / adoption | 状态采纳、tentative、production |
| `MemoryTrace` | MemoryItem lifecycle | memory 创建、更新、归档、替代 |
| `TurnResultTrace` | TurnResult | 对外输出和可见状态 |
| `ReplayTrace` | replay attempt | 回放校验和差异 |

### 6.2 DecisionTrace envelope 草案

DecisionTrace 是一次 turn 的主 trace。

| 字段 | 必须 | 含义 |
|---|---|---|
| `trace_id` | 是 | 主 trace id |
| `turn_id` | 是 | 当前 turn |
| `trace_version` | 是 | trace contract 版本 |
| `input_trace_ref` | 是 | 输入 trace |
| `context_trace_refs` | 是 | context 组装 trace |
| `frame_trace_ref` | 是 | DialogueFrame trace |
| `plan_trace_ref` | 否 | MicroPlan trace |
| `gate_trace_refs` | 是 | Orchestrator gate trace |
| `tool_trace_refs` | 是 | ToolRequest / ToolResult trace |
| `behavior_trace_refs` | 是 | BehaviorState trace |
| `state_trace_refs` | 是 | state / adoption trace |
| `memory_trace_refs` | 是 | memory 更新 trace |
| `turn_result_trace_ref` | 是 | TurnResult trace |
| `reason_codes` | 是 | 机器可读原因码 |
| `author_visible_summary` | 否 | 可给 UI 展示的摘要 |
| `redaction_policy_ref` | 是 | 脱敏策略 |
| `replay_policy_ref` | 是 | replay 策略 |
| `lineage_refs` | 是 | 前序 trace / retry / idempotency 关系 |

约束：

1. 每个 turn 必须有 DecisionTrace。
2. DecisionTrace 必须能解释执行与不执行。
3. 原始 provider logs 不能替代 DecisionTrace。
4. author_visible_summary 不能泄露敏感内部信息。
5. trace id 必须可被 TurnResult 引用。

---

## 7. ContextTrace

ContextTrace 记录上下文组装。

候选字段：

| 字段 | 含义 |
|---|---|
| `context_trace_id` | ContextTrace 唯一标识 |
| `context_id` | DialogueContext |
| `consumer` | planner / orchestrator / tool / ui / replay |
| `assembly_policy_ref` | 使用的策略版本 |
| `included_refs` | 被纳入的 memory/artifact/turn/behavior refs |
| `omitted_refs_summary` | 被省略内容摘要 |
| `omission_reasons` | 省略原因 |
| `token_budget_used` | 使用预算 |
| `sensitivity_summary` | 敏感级别摘要 |
| `state_snapshot_refs` | 相关状态快照 |
| `hash_refs` | 用于 replay 的内容 hash 或版本引用 |

ContextTrace 必须能解释：

1. 为什么 Planner 看到了这些素材。
2. 为什么 Orchestrator 拥有足够信息审查。
3. 为什么某些 memory 没有进入 prompt。
4. 如果 replay 时 context 不一致，差异来自哪里。

---

## 8. BehaviorTrace

BehaviorTrace 承接 `05-turn-behavior-and-state-model.md`。

它记录 BehaviorState 的生命周期，不记录 UI 本地状态。

候选字段：

| 字段 | 含义 |
|---|---|
| `behavior_trace_id` | BehaviorTrace 唯一标识 |
| `behavior_ref` | BehaviorState |
| `event_type` | open / update / resolve / cancel / expire / supersede / fail |
| `event_turn_ref` | 触发事件的 turn |
| `decision_ref` | 触发事件的 OrchestratorDecision |
| `actor` | author / system / tool |
| `previous_status` | 变化前状态 |
| `next_status` | 变化后状态 |
| `target_ref` | 目标对象 |
| `resolution` | 解决方式 |
| `reason_codes` | 原因码 |

不变量：

1. author-blocking behavior open 必须有 BehaviorTrace。
2. confirmation answer 必须能追到 open confirmation。
3. cancellation 必须能追到被关闭对象。
4. recovery 必须说明 actor 与可恢复路径。
5. `completed` TurnResult 不得引用未关闭的 primary author-blocking behavior。

---

## 9. ToolTrace

ToolTrace 记录工具调用事实。

它不要求保存所有原始敏感内容，但必须保存足以解释和回放的引用、版本和摘要。

候选字段：

| 字段 | 含义 |
|---|---|
| `tool_trace_id` | ToolTrace 唯一标识 |
| `tool_request_ref` | ToolRequest |
| `tool_result_ref` | ToolResult |
| `tool_registry_version` | 工具 registry 版本 |
| `decision_ref` | 批准调用的 OrchestratorDecision |
| `input_summary` | 输入摘要或引用 |
| `output_summary` | 输出摘要或引用 |
| `input_hash_ref` | 输入 hash 或版本引用 |
| `output_hash_ref` | 输出 hash 或版本引用 |
| `write_scope` | 写入范围 |
| `budget_used` | 消耗预算 |
| `duration_ms` | 耗时 |
| `error_ref` | 错误引用 |
| `state_delta_refs` | 工具建议的状态变化 |
| `adopted_state_refs` | Orchestrator 采纳后的状态变化 |

约束：

1. ToolRequest 必须进入 ToolTrace。
2. ToolResult 必须进入 ToolTrace。
3. ToolResult 的 `state_delta` 不能直接成为 adopted state。
4. debug/replay 工具不能参与普通生产写入。
5. ToolTrace 必须关联 registry version，避免工具含义漂移。

---

## 10. StateTrace 与 MemoryTrace

### 10.1 StateTrace

StateTrace 记录状态变化。

| 状态变化 | 必须记录 |
|---|---|
| tentative artifact created | 来源 tool / plan / decision |
| candidate adopted | candidate、author action、confirmation |
| production state written | write scope、authority、decision |
| projection hint emitted | 被刷新对象、原因 |
| behavior state changed | BehaviorTrace ref |
| recovery path opened | failure reason、actor |

原则：

1. 写入生产状态必须有 StateTrace。
2. tentative 与 production 必须区分。
3. projection hint 不是 production write。
4. StateTrace 不直接暴露给 UI 主渲染。

### 10.2 MemoryTrace

MemoryTrace 记录 MemoryItem 生命周期。

| 事件 | 含义 |
|---|---|
| `memory_observed` | 观察到可记忆信息 |
| `memory_candidate_created` | 创建 tentative memory |
| `memory_confirmed` | 作者确认或 adoption |
| `memory_canonicalized` | 进入 project canon |
| `memory_superseded` | 被新 memory 替代 |
| `memory_archived` | 归档 |
| `memory_expired` | 过期 |

约束：

1. LLM 输出不能自动成为 canonical memory。
2. MemoryTrace 必须能连接来源 turn / decision / behavior。
3. 被 superseded 的 memory 不能消失，必须保留 lineage。
4. 敏感 memory 的 trace summary 必须可脱敏。

---

## 11. Replay Layer

Replay 的目标是解释和验证，而不是重新创作。

v3 默认 replay 不重新调用 LLM。

### 11.1 Replay 等级

| 等级 | 名称 | 是否调用 LLM | 目标 |
|---|---|---|---|
| L0 | Trace inspection | 否 | 查看结构化事实链 |
| L1 | Structural replay | 否 | 按 trace 重建主链顺序 |
| L2 | Gate replay | 否 | 用记录快照重跑纯门禁规则 |
| L3 | Context replay | 否 | 重组 context 并比较 hash / refs |
| L4 | Regeneration replay | 可选 | 在明确 debug 模式下重新生成 frame/plan |

默认产品能力只要求 L0-L2。

L4 只用于 debug / evaluation，不能作为业务事实来源。

### 11.2 ReplayCase envelope 草案

| 字段 | 必须 | 含义 |
|---|---|---|
| `replay_case_id` | 是 | replay case id |
| `trace_ref` | 是 | 被 replay 的 DecisionTrace |
| `replay_level` | 是 | L0 / L1 / L2 / L3 / L4 |
| `snapshot_refs` | 是 | 使用的状态快照 |
| `contract_versions` | 是 | frame / plan / tool / behavior / trace 版本 |
| `registry_versions` | 是 | tool registry / policy registry |
| `redaction_policy_ref` | 是 | replay 可见范围 |
| `expected_chain` | 是 | 期望结构链 |
| `actual_chain` | 否 | 实际 replay 结构链 |
| `diff_summary` | 否 | 差异摘要 |
| `result` | 是 | pass / mismatch / incomplete / blocked |

Replay 必须回答：

1. 本轮为什么进入或没有进入 MicroPlan。
2. 本轮为什么要求 clarification / confirmation / recovery。
3. 本轮工具调用是否由 Orchestrator 批准。
4. 工具结果是否被采纳。
5. TurnResult 是否宣称了真实发生的状态。

---

## 12. Redaction 与可见性

Trace 必须分层可见。

| 视图 | 可见内容 | 不可见内容 |
|---|---|---|
| `author_summary` | 简短原因、可操作状态、确认范围 | provider raw prompt、敏感内部策略 |
| `developer_debug` | 结构化 refs、gate result、tool summary | 未授权敏感内容全文 |
| `audit` | 完整决策链、版本、权限、预算摘要 | 不必要的原始创作内容全文 |
| `replay` | 快照 refs、hash、版本、状态链 | 当前实时数据库替代历史快照 |

原则：

1. UI 可以展示 trace 摘要，但不能把 trace 当主渲染数据源。
2. 敏感 memory 不应进入 author_visible_summary。
3. Provider logs 与 DecisionTrace 分层保存和展示。
4. Debug 视图不能改变 production state。

---

## 13. 与 TurnResult 的关系

TurnResult 是外部 canonical 输出。

Trace 是解释 TurnResult 的依据，不替代 TurnResult。

TurnResult 应引用：

| 字段 | 含义 |
|---|---|
| `trace_ref` | 主 DecisionTrace |
| `context_trace_refs` | 本轮上下文摘要引用 |
| `behavior_trace_refs` | active / closed behavior trace |
| `tool_trace_refs` | 需要 UI 解释的工具 trace |
| `memory_trace_refs` | 本轮记忆变化摘要 |
| `author_visible_trace_summary` | 可展示解释摘要 |

约束：

1. TurnResult 不能引用不存在或未完成的 trace。
2. TurnResult 的 `assistant_message` 不能宣称 trace 中未发生的动作。
3. UI cards 的状态必须和 BehaviorTrace / StateTrace 一致。
4. projection hints 必须能追到 StateTrace。

---

## 14. 错误与恢复

Context / trace / replay 自身也会失败。

| 场景 | 处理 |
|---|---|
| Context assembly 失败 | `fail_with_recovery` 或降级为安全对话 |
| 关键 memory 缺失 | 打开 recovery 或 clarification，不假装知道 |
| trace writer 失败 | 写入动作必须阻断或进入安全降级 |
| non-critical trace summary 失败 | 主流程可继续，但必须记录可发现错误 |
| replay snapshot 缺失 | replay result = incomplete |
| trace redaction 失败 | 不展示 trace summary |
| memory canonicalization 冲突 | 进入 correction / confirmation / recovery |

关键规则：

1. 生产写入不能在关键 trace 缺失时继续。
2. 作者可见回复可以在非关键 trace summary 失败时降级。
3. replay incomplete 不能被报告成 pass。
4. context 不完整不能被静默吞掉。

---

## 15. 示例

### 15.1 探索上下文

作者输入：

```text
我想写一个偏冷感的女主，但还没想好背景。
```

ContextPacket：

```text
consumer = planner
included_memory_refs = [author_preference_recent_style]
included_artifact_refs = []
open_behavior_refs = []
omission_notes = [project_canon omitted because no active project]
```

DecisionTrace：

```text
frame_type = exploration
decision_type = reply_only
behavior_trace_refs = []
turn_status = conversational
```

关键点：没有 blocking path，不打开 clarification；trace 仍记录为什么只是自然引导。

### 15.2 confirmation replay

作者要求采用候选设定：

```text
采用第二个方向。
```

Trace chain：

```text
InputTrace
→ ContextTrace(candidate_direction_2, project_state_snapshot)
→ FrameTrace(execution_candidate)
→ PlanTrace(adopt_candidate_to_project_setting)
→ GateTrace(write_scope requires confirmation)
→ BehaviorTrace(open confirmation)
→ TurnResultTrace(needs_confirmation)
```

Replay 应能回答：

```text
为什么没有立即写入？
因为 GateTrace 中 adoption/write_scope 触发 confirmation policy。
```

### 15.3 ToolResult 不等于 adopted state

工具生成候选：

```text
ToolTrace(output_summary = three candidate openings)
StateTrace(tentative_artifact created)
MemoryTrace(candidate_memory_created)
TurnResultTrace(candidate_presented)
```

关键点：候选进入 memory，但 stability = tentative；不能在后续 context 中当成 project canon。

### 15.4 recovery trace

工具超时：

```text
ToolTrace(error_ref = timeout)
GateTrace(retry allowed within budget)
BehaviorTrace(open recovery)
TurnResultTrace(failed_recoverable, next_action=retry_action)
```

Replay 应能回答：

```text
为什么 UI 显示可重试？
因为 GateTrace 判断预算仍允许一次 retry，BehaviorTrace 打开 recovery。
```

---

## 16. 与 umbrella 边界的关系

本文不冻结模块归属，但给出边界约束。

| 责任 | 倾向位置 | 原因 |
|---|---|---|
| MemoryItem / ContextPacket / Trace envelope 纯结构 | v3 schema / foundation 纯结构 | 无 I/O，可跨层引用 |
| Context assembly use case | `novel_application` | 需要协调 domain、persistence、agent 输入 |
| Memory write decision | `novel_application` + domain 纯规则 | 需要结合 adoption / confirmation |
| ToolTrace runtime capture | `novel_agent` + application 边界 | 工具执行在 agent，采纳在 application |
| Trace persistence | `novel_persistence` 经 repository port | 只保存事实，不决定业务语义 |
| Replay / debug read model | application 或 debug tooling | 读取 trace，不写 production |
| UI trace summary | `novel_web` / frontend | 只消费 TurnResult 和可见摘要 |

禁止方向：

1. `novel_web` 直接写 MemoryItem 或 DecisionTrace。
2. `novel_agent` 把 ToolResult state_delta 直接写成 memory canon。
3. `novel_persistence` 根据 trace 字段反向决定业务裁决。
4. `novel_foundation` 引入 Repo、GenServer 或业务编排。
5. Context assembler 直接读取全量数据库拼 prompt。

最终归属仍必须由承重垂直切面证明。

---

## 17. 后续测试与证明方向

本文仍是设计阶段，不进入代码实现。

后续进入 slice 前，至少需要把以下 proof 写入 slice 设计：

| Proof | 证明什么 |
|---|---|
| context minimality test | Planner context 不包含无关或敏感对象 |
| context provenance test | 每个 context ref 都能追到来源 |
| observation consumption test | 非 Base 作品知识能沿同一 run 找到“真实观察 → 后续 provider 请求”的消费边，而非只有工具日志 |
| evidence usage binding test | used_context_refs 不越出 Base 公开 refs 与实际观察 refs；未报告记 unknown，越界引用不修改 artifact 字节 |
| generic evidence-seeking test | 至少两个未配置专用 packet 的要素复用同一求证链，且真实模型行为与 stub 接线证据分开 |
| omission trace test | 被省略内容有 reason |
| memory stability test | candidate memory 不能当成 canonical |
| memory canonicalization test | project canon 必须来自 adoption / confirmation |
| decision trace chain test | frame / plan / decision / tool / behavior / TurnResult 可串起 |
| tool trace adoption test | ToolResult state_delta 不能直接变 adopted state |
| behavior replay test | BehaviorState open / update / close 可回放 |
| replay no LLM test | 默认 replay 不调用 LLM |
| redaction test | author summary 不泄露内部 prompt 或敏感 memory |
| trace writer gate test | 关键 trace 缺失时阻断生产写入 |

---

## 18. 不变量

Memory、Context、Trace 与 Replay 必须保护以下不变量：

1. Context 不是全量数据库 dump。
2. Memory 不是 prompt 文本堆积。
3. Candidate memory 不能被当成 project canon。
4. Canonical memory 必须来自 adoption、confirmation 或明确采纳。
5. 每个 DialogueContext 必须有 ContextTrace。
6. 每个 turn 必须有 DecisionTrace。
7. 每个 ToolRequest / ToolResult 必须进入 ToolTrace。
8. BehaviorState open / update / close 必须进入 BehaviorTrace。
9. Production write 必须有 StateTrace。
10. TurnResult 不能宣称 trace 中未发生的事实。
11. Replay 默认不重新调用 LLM。
12. Trace summary 必须经过 redaction policy。
13. Provider logs 不能替代 DecisionTrace。
14. Trace failure 不能在关键写入路径中被静默忽略。
15. Debug / replay 工具不能写 production state。

---

## 19. 反模式

v3 禁止以下设计和实现方向：

1. 把 DialogueContext 做成全量数据库 dump。
2. 把 memory 做成“下一轮 prompt 追加文本”。
3. LLM 输出自动写成长期记忆。
4. candidate 与 canon 不区分。
5. 只保存 provider raw logs，不保存 DecisionTrace。
6. ToolResult 直接变成 adopted state 或 canonical memory。
7. trace 只记录成功路径，不记录拒绝、降级、等待和恢复。
8. replay 默认重新调用 LLM。
9. UI 直接读取内部 trace 作为主渲染数据。
10. trace redaction 失败时仍展示 debug 信息。
11. 关键 trace 写入失败后继续 production write。
12. Context assembly 省略内容但不记录 reason。

---

## 20. 后续 ADR 候选

本文建议后续拆出以下 ADR：

| ADR | 冻结内容 |
|---|---|
| MemoryItem v3 | memory 类型、稳定性、provenance、读写策略 |
| DialogueContext v3 | context envelope、packet、组装策略和 omission |
| DecisionTrace v3 | trace envelope、trace 类型、reason code |
| BehaviorTrace v3 | BehaviorState lifecycle trace |
| ToolTrace v3 | ToolRequest / ToolResult trace 和 registry version |
| Replay v3 | replay 等级、默认不调用 LLM、差异报告 |
| Trace Redaction v3 | author / developer / audit / replay 可见性 |

ADR 前置材料已经具备：

1. `00c-state-and-contract-atlas.md`

原因是 `07-workbench-ui-contract.md` 已经承接 trace 摘要如何给 UI 消费，`00c-state-and-contract-atlas.md` 已经完成 memory/context/trace 进入全局 contract 索引和 ADR backlog 的汇总。

---

## 21. 下一步

本文完成后，v3 已具备：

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

- `02` 到 `06` 已经定义系统内部如何理解、建议、裁决、等待、记录和回放。
- `07` 已经定义 Workbench UI 如何消费 TurnResult、BehaviorState、available actions、trace summary 和 projection hints。
- `00c` 已经把 memory/context/trace 与其他 contract、ADR 候选、slice 入口统一索引。
- `adr/README.md` 已经建立 v3 ADR 编号、状态、模板和首批 ADR 顺序。
- `ADR-0001` 已经将 trace/replay 需要引用的 frame 语义升级为 Accepted 决策。
- `ADR-0003` 已经提出 trace/replay 需要证明的 Planner 权限边界。
- `ADR-0004` 已经提出 trace/replay 需要引用的裁决节点。
- `ADR-0005` 已经提出 trace/replay 需要记录的 gate 顺序。
- `tasks/slices/v3/DAG.md` 已经安排 trace / replay proof 在首批 slice 中的位置。
- VS-00 / VS-00A / VS-00B / VS-01 / VS-02 / VS-02A / VS-03 / VS-04 / VS-05 / VS-06 的文档 blocker 已关闭；下一步需要用户明确批准后，才可创建 implementation plan 或进入代码实现。

VS-00 到 VS-06（含 VS-00A、VS-00B、VS-02A）的具体 slice 文件、contract pack 和核心 ADR 已齐备；VS-00D 已补 contract pack、AU-11 验收入口和 slice 入口。下一步必须由用户明确批准后，才可创建 implementation plan 或进入代码实现。

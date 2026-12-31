# v3 愿景与工程路线

> 状态：§1–2 是当前愿景与元原则（2026-12-24 对齐 ADR-0037 与作者后续裁决）；§3–11 是2026年旧阶段路线、当时决定与历史索引，不再作为现役开工顺序、架构或授权。当前架构及任务分别见 [ADR-0037](adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)、[架构护栏](../engineering/architecture-guardrails.md) 和 [NEXT](../../tasks/NEXT.md)。
>
> 角色：v3 设计文档体系的入口文档。本文定义 v3 为什么存在、如何从 idea 推进到正式工程、每个阶段产出什么、何时允许进入实现，以及如何保持长期可持续迭代。
>
> 关联文档：
> - `01-user-llm-workbench-interaction-model.md` — v3 用户-LLM-工作台交互模型

---

## 1. v3 为什么存在

v3 不是 v2 的局部补丁，也不是“把 Router 追问写得更自然”的实现任务。

v3 的出发点是一个结构性判断：

```text
用户应该通过 LLM 进行创作；
LLM 应该是作者可感知的创作伙伴；
工作台应该是 LLM 和执行系统背后的装备库、技能库、武器库；
Router-first 不应继续作为目标交互拓扑。
```

v2 的价值在于验证了很多底层工程骨架：

- TurnResult 合同出口
- clarification / confirmation / adoption 基础链路
- slot schema 与 intent registry
- provider gateway
- memory / trace 初步能力
- 承重垂直切面（Vertical Slice）执行纪律

但 v2 的默认交互心智仍然偏 `Router-first`：

```text
User → Router → TurnService / Orchestrator → Executor / LLM
```

这个拓扑让工作台站到了作者和 LLM 之间。v3 要重新把 LLM 放回作者体验前台，把工作台移到后台工具箱位置。

---

## 2. v3 总愿景

**模型擅长写好眼前这一章，应用要帮助它[持续写好整本书](#whole-book-navigation)。** 让主创在每次接续时既知道写到了哪里，也知道作品要往哪里走，能看到值得发展的人物与故事线。作者始终可以改变方向。

核心愿景：

| 维度 | v3 目标 |
|---|---|
| 体验 | 作者面对 LLM 创作伙伴，而不是 slot 表单 |
| 架构 | Dialogue-first / Agent-native，不再 Router-first |
| 契约 | Contract-first，不把系统约束藏进 prompt |
| 执行 | 统一主 Agent 负责语义判断与创作推进，应用提供真实用例、授权和事务 |
| 工具 | Workbench 是工具箱，不是用户前台流程 |
| 产物 | 交付与正式写入分离，作者问答或明确原话及真实业务回执决定正式效果 |
| 审计 | canonical 会话、真实模型请求/响应、工具记录与正式写入回执 |
| 迭代 | 先设计体系，再 ADR，再承重垂直切面，再实现 |

一句话版本：

```text
v3 要做的是一个可审计、可规划、可持续迭代的 LLM 创作伙伴系统，而不是一个会调用 LLM 的表单工作台。
```

### 2.1 Agent 系统的核心：会话结构

v3 的本质是一个小说创作 Agent 系统。它的核心不是模型供应商、prompt 模板、UI 表单或工具数量，而是**每一轮用户与 AI 交互时的会话结构**。

会话结构定义了：

- AI 当前以什么身份参与创作；
- 本轮作者意图、写作坐标、作品状态、可用工具、权限、预算和风险是什么；
- 哪些材料进入上下文，哪些材料被省略，省略如何解释；
- AI 的输出如何成为真实交稿、独立作者问答、当前正式事实或只读整理；
- 哪些文学取舍由 Agent 判断，哪些身份、版本、权限和事务由 Application 保证；
- 作者的显式诉求如何跨 turn 存续：诉求在被满足或被作者撤回前是**待满足的义务**，
  不随单 turn 消费而消失；同一义务重复未满足必须升级（诚实告知+最近可行路径），
  不得每轮从零判定（D8 判例：五次「存档」五次从零判、稳定地错，2026-08-30）。

因此，v3 的首要设计对象不是"最终 prompt 文案"，而是每个 agent turn 的结构化会话合同。prompt 只是该合同在某个 provider 上的渲染结果。只要会话结构没有设计好，模型越强只会更快地产生不可追溯、不可控、不可持续的创作漂移；会话结构设计好以后，不同 provider 只是预算、渲染和质量上限的差异。

**统一创作 Agent（2026-12-01 作者确认）**：作者面对的是持续理解作品、会话历史和当前目标的同一个创作伙伴。主 Agent 保持统一 System 与持续目标，规划、求证、写作、修订、评估是它按需使用的能力，不是 APP 按预定业务阶段更换 Agent 身份。应用负责事实、工具、真实权限、状态、预算、事务与作者裁决，不替模型预先编排所有语义路径。统一身份不要求单次 HTTP 请求或禁止合理的独立辅助任务；辅助能力不能取代主 Agent 的目标连续性，也不得把现有固定角色链改名后隐藏在工具中。动态任务、材料、工具契约及真实反馈各归其应有的结构化位置；不通过集中拼接多份角色 prompt 实现表面统一。具体交互契约沿 [VS-00L §3.2](contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 和现有 [B87](../../tasks/slices/B87-model-interaction-request-projection.md) 前向核定，未实现与历史验收分别留证。

### 2.2 AI 引导式创作

[主 Agent 的创作职责](contracts/VS-00D-ai-guided-authoring-contract-pack.md#主-agent-的创作职责)从作者委托出发，区分 Agent 可以发挥的空间、需要查证的事实和作者保留的决定。作者于 2026-12-16 确认该职责边界。

本应用应当帮助作者**通过 AI 的引导完成小说创作**，而不是要求作者先学会系统字段、工具面板或工程化流程。

AI 引导式创作的含义：

- 作者可以用模糊、片段化、情绪化的语言开始创作；
- AI 负责把模糊想法推进成可讨论的方向、对比方案、关键取舍和下一步行动；
- AI 在适当时机提醒作者补齐前提、角色动机、冲突、读者期待、章节功能、伏笔与风险；
- AI 能根据当前作品状态主动指出"现在更应该规划、续写、重写、修订还是维护"；
- 系统通过统一 Agent、真实 RequestIR、应用用例及可追溯工具反馈承接作者委托，不让作者直接面对 schema。

AI 可以引导、建议、整理、试写与暴露风险，但不能替作者静默决定作品权威状态。应用在现有正式写入事务内核定作者授权、实际范围、原文与版本，留下真实回执。作者在对话中已明确作出的[创作决定](06-memory-context-and-trace.md#455-对话中的作者决定)可以在本书内直接生效，应用展示结果并允许调整、撤销。模型提案与修改正式作品仍遵守各自的采纳和确认边界。

**随创作减少重复决定（2026-12-13 作者确认）。** 作者在对话里说定、在正文里写明的内容，应用应当随创作吸收。既有提案只把仍需作者亲自判断或授权的差异留在当前事项里，全部内容与预期效果均已成立时可以自动采纳。作者能查到依据、纠正归纳、找回旧想法。具体边界见 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#随创作吸收信息与结束待办)。

**作者决定优先于操作（2026-12-15 作者确认）。** 创作伙伴主动发起的作者交互只有统一问答；提问是为了获得当前确实需要的决定，不是让作者管理候选稿。创作产物与问题各自存在，交付不自动产生待答或待采纳任务。作者可在自然对话中作出同等有效的明确决定，也可使用轻量选项；采纳、舍弃、继续修改、暂缓只是决定及其真实业务效果，不是平行交互流程。长文与差异是问题所需的阅读材料，不能反过来让稿件管理占据主输入区。合法确定性直接操作仍归原业务入口。详见 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 与 [07](07-workbench-ui-contract.md#统一创作决策问答)。

**作者供给权（2026-08-30 增补，D8 判例；当前交付契约承接）**：作者亲手提供的大纲、设定、素材应以作者消息原字节为来源，不经模型重写；明确授权的内容由真实业务用例登记，未授权的交付只供阅读讨论。作者既拥有对 AI 产物的否决权，也拥有自己内容的创设权。不得通过旧候选库存或独立采纳流程阻碍作者。

**作者操作与 AI 协作分责（2026-12-11 作者澄清）**：AU-12 的事实核对/从档案发起修订意图与 B93 的确定性作者操作均有合理职责，不整体替代。对话式创作仍是 AI 协作默认方式。作者亲自给出明确对象、内容和合法效果时，可由应用直接执行已有或经设计确认的确定性业务操作；需要理解意图、文学判断、创作、推理或协调内容变化时，回到主 Agent 对话。事实浏览、派生证据仍只读。对正式资产的合法直接保存即为作者裁决；对已交稿的合法编辑及确认仍经过统一问答的权威业务事务。不以资产类型一刀切，不把全部档案字段变为可编辑，也不把明确的作者修正强制转成 AI 调用。具体判定依据见 [VS-04](contracts/VS-04-adoption-boundary-contract-pack.md#作者直接管理作品资产2026-12-11)，逐对象核定及实现归 B101 CP0；原 AU-12/B93 有效业务边界不变。

### 2.3 产品形态：判断驱动的创作伙伴（2026-07-15 用户拍板收敛）

一句话形态：**小说创作的 Codex——一个可审计的、判断驱动的 LLM 创作伙伴：作者用
自然语言创作，AI 全程出声地思考、行动，并在每个关键处把裁决权交还作者；系统只做
门禁、记账和归档，自己不说话。**

四个形态支柱（现行契约）：

| 支柱 | 含义 |
|---|---|
| 对话即界面 | 真实模型可见叙事、实际活动、交稿原件、必要的作者问答与终结回复构成统一创作会话；不要求展示私有推理。 |
| 判断驱动 | 同一个主创 Agent 根据作者委托按需求证、讨论、构思、试写、修订和交付；应用不预编排文学路径。 |
| 作者主权 | 正式写入由当前作者授权及实际业务效果决定；合法直接保存与对话问答分责，交稿本身不是待办。 |
| 作品事实库 | 角色、设定、伏笔、正文、设计与作者取舍拥有各自真实身份及版本。模型依最小可信底座按需求证，区分派生材料、讨论、稿件和正式事实。 |

与代码 Agent 的差异：小说的文学取舍最终由作者裁决。系统保证证据、对象身份、原件、版本、权限与事务，不替作者决定文风或故事。

实现以 [ADR-0037](adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)、[统一 Agent](contracts/UA-01-unified-agent-run-loop-contract-pack.md)、[VS-00L](contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 与 [主创职责](contracts/VS-00D-ai-guided-authoring-contract-pack.md#主-agent-的创作职责) 的现行裁决为准；不再要求旧 Planner、Frame、MicroPlan、独立质量门或 trace 编排。

### 2.4 创作信息获取元原则：最小供给、按需求证、证据闭环（2026-10-27 用户拍板）

**模型是创作过程的信息求证者，APP 是可信事实、工具与边界提供者，不是全知的内容投喂者。**

如果每当模型缺少一类知识，APP 就增加一个固定 packet、携带表条目或 prompt 段，系统就会退化成不断补漏洞的投喂清单：APP 试图预先枚举模型所有可能需要的知识，也必然持续遗漏。创作连续性的目标不能停留在“本轮预装材料是否足够”，而必须落实为“模型能否在创作过程中发现缺口、取得可信证据并据此继续”。

本原则分为五项：

1. **最小供给，而非全知预装。** APP 主动提供作者原始意图、作品与写作坐标、权限、可用工具、预算、必要版本与采纳边界等不能让模型猜测的信息，以及契约明确要求的安全底座。最小供给不等于最少字数，也不等于取消所有主动携带；它意味着 APP 不声称预选材料已经穷尽本轮所需知识。
2. **相关性由模型在行动中判断。** 规划、正文和修订 run 中的模型都可以判断信息缺口，通过只读探索、引用续读和 plan revision 获取材料，并决定继续求证、准备就绪、诚实降级或询问作者。APP 负责工具执行、作品隔离、权限与预算，不用关键字或新增专用 packet 替模型预测所有相关性。
3. **观察必须形成证据闭环。** 探索结果必须有真实来源、权威性和版本边界，并进入后续模型请求；模型声称使用的既有事实引用，必须能绑定到最小底座公开材料或本 run 实际观察，未读取的 ref 不得冒充依据。证据绑定只防止编造来源，不替代语义质量判断；新创作的人物、事件和想象仍可作为 tentative，不要求都有旧来源。
4. **求证必须有界且不越过作者主权。** 求证复用统一 AgentRun 的计划、观察、预算、重复查询处理、取消、恢复与留痕，不另建隐蔽的平行 agent loop。探索默认只读，推理和自报告不直接写 canon；作品事实仍由现行明确作者授权、真实业务操作及正式事务进入权威层。信息缺失、冲突、过期或预算耗尽必须诚实呈现，不得用默认值填平。
5. **通用求证先于专用投喂。** 新作品维度出现时，默认先评估它能否进入同一可探索事实与引用体系，而不是先增加固定 prompt 携带。现有携带块不因本原则一次性删除；应通过真实 run 证据区分必须保留的底座、可按需获取的材料和可从当前证据推导的内容，再按承重 slice 逐块迁移。

**2026-12-26 作者确认稳定创作底座。** 应用主动给主创 Agent 当前已确定的作品方向、适用的全书规则及已有大纲的真实主线信息；与按目标取材互补，不穷举所有作品细节。全书大纲以自然引导为默认但不强制，允许作者直接开写、逐步完善和修改。具体已确认设计及供给边界归 [08 §5.1.1](08-novel-element-model.md#511-大纲作品结构与三态2026-12-09-作者同意承接原设计)、[VS-00C §5.2](contracts/VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)。

验收这一原则时，不要求答案预先出现在首轮 prompt。应证明模型在真实 run 中选择了必要探索，真实观察进入后续模型请求，生成结果与证据相容，并能用一个未配置专用 packet 的要素复用同一求证链。确定性替身只能证明执行接线，不能单独证明模型会自主求证。

---

### 2.5 文学创作元原则：有效场景优先，篇幅自然形成（2026-12-10 作者裁决）

**作者裁决：不以章节字数为目的，以有效场景为目的，自然就会有相应的字符；对于文学创作来说，字数不是硬约束。**

创作的目标是完成作者希望表达的内容及读者体验。场景因其叙事作用而成立，例如推进事件、深化人物或关系、铺垫情绪、营造氛围、提供必要的信息、调整节奏或形成留白；不要求每场都发生冲突、显式状态变化或满足固定模板。场景的有效性及所需篇幅由作品语境、作者意图和实际表达判断，章节按叙事节奏自然组织。这里的场景是文学表达单位，不要求与持久化 Scene 对象一一映射，不设每章场次数或场景长度 KPI。

字数是正文的可复算统计事实，而非文学质量、创作完成、候选准入或采纳资格的默认硬门槛；短而完整的章节可以成立，长而注水的章节也可能不成立。不得为了满足字数而强制扩写、重复、拆并章节、自动重试、判失败或拒绝采纳。作者明确提出的篇幅/连载约束由真实意图承接，不升级为全局默认；单独的系统容量与持续产出取证可以记录规模，但不得以追求计量值代替文学创作。验证以具体作品语境下场景表达是否充分、叙事节奏、连续性、作者实际裁决及返工为依据，正文统计、权限、预算、结构完整性、实际写入与阅读导出等系统不变量仍独立有效。不新建场景质量打分、强制标签、固定评审流程或机械完成门禁；细化机制必须由实际创作缺口拉动。

---

### 2.6 架构元原则：领域对象、能力封装与结构保真（2026-12-11 作者确认方向）

**以具有完整业务语义和合法行为的领域对象组织系统。内容、身份、关系、版本及不变量由唯一责任组件维护；调用者表达业务意图，不承担对象内部实现。** 在 Elixir 中以纯值、struct、模块函数和行为组合实现面向对象的思想，不追求 class、继承体系、进程化对象或更多 Service。复用现工程深模块原则，保持 umbrella 依赖方向。应用编排跨对象协作，持久化承接事务；Agent 判断作者意图、选择与组合应用能力，作者拥有文学裁决权。确定性操作由应用保证，不把已有结构和不变量降为提示词。

**结构保真与表现分离。** 作品卷章场结构、正文文档结构与自然语言原文是不同层次。大纲节点、人物、设定、候选、会话各保有真实身份和内容边界。文本、Markdown、HTML 是具体内容或表现形式，不能成为所有业务对象默认的内部结构。不先拼接独立对象再靠偏移恢复身份；真实文本局部读取、选择与编辑仍可保留必要坐标。结构类型以作者实际表达及产品需求为限，不强制文学语义标注，不预建通用富文本平台。

**模型请求由模型 API 与 App 信息两层语义组合。** App 信息是经过真实准备、最小供给及来源核定的业务对象组合；模型 API 负责通信协议及推理参数。沿唯一现行 RequestIR、实际准备及三类 Provider 投影实现，最终 JSON 序列化仅表达已确定的值，不查询业务、不选择材料、不补造来源、不扩大授权、不静默压缩。App 私有事实不因序列化进入模型，作者原话与 application 数据保持独立。

具体职责见 [领域对象模型 §2.5](domain/21-novel-object-model.md#25-领域对象的行为与组件边界2026-12-11-前向设计)，材料保真见 [VS-00C](contracts/VS-00C-creative-context-assembly-contract-pack.md#结构保真的材料供给2026-12-11-前向设计)，请求边界见 [VS-00L §4.1](contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#41-app-信息与模型-api-请求对象2026-12-11-前向设计)。本原则为前向设计，不代表具体数据形态、数据库迁移或真实验收已完成；按实际承重切面收敛现实现。

---

<a name="iterative-authoring"></a>

### 2.7 创作元原则 · 以持续协作达成创作意图（2026-12-21 作者确认）

**以作者与主创 Agent 围绕作品的一段协作来判断创作成效。** 作者可以带着一个模糊的念头开始，读过一稿才发现自己想保留什么、推翻什么。一次交付可以满足需要，几轮讨论、试写和修订也可以。首轮表现可以帮助定位问题。轮数本身不决定成败，应用也不预设创作的必经步骤。

- **让作者把精力花在作品上。** 作者决定方向、取舍和授权。主创在委托范围内主动查证、动笔和纠偏，自行处理能解决的操作问题。确需作者判断时，说清分歧对作品的影响，给出建议。作者只想讨论，就把问题谈清楚。
- **语义协作而非数据录入（2026-12-25 作者确认）。** 本产品是写小说的 Agent，不是 ERP 式录入工具。作者的自然表达是创作意图及其约束，不默认要求逐字复制到结构化字段。主创应理解已提供的作品上下文、主动组织材料、补充有价值的设定、优化表达并提出建议；允许合理的推断、探索和多种写法，在不扩大现有授权及不混淆既定事实、未定假设和新建议的前提下推进创作。应用提供面向创作意图的业务能力和确定性的来源、版本、授权与真实写入保障。仅对作者明确要求保留原文、未被授权修改的正文/内容范围等独立保真义务做字节级验证；普通设定整理和创作协作以语义、作者意图和文学效果为准，不以逐字入档、字段填满或工具调用顺序作为验收标准。
- **让反馈有下文。** 接着作者所指的稿件和最新决定往下做。改口只改变涉及的部分，仍有效的要求和已认可的细节继续保留。应用提供可靠的上下文、原件、版本和执行结果，让作者能比较、否决、改回或继续。保留上下文不延长授权，也不自动续跑。
- **每一步都要说得准。** 本轮结束、交出待审稿、作者认可、正式写入各有依据。主创如实说明做到了什么、还差什么。应用核实对象、版本、权限和实际变更，保留可追溯的记录。后续修正不能抹去曾经的误报、越权或数据损害。

设计和验收要看作品离作者当前意图还有多远、偏差能否纠正、作者为此做了什么。作者读后改变人物动机，属于创作取舍。作者被迫反复重述同一决定、替系统找稿或教它调用工具，属于应当调查的额外负担。

评审时对照作者原话、主创实际收到的材料、可用操作和真实结果。应用漏传作者的修正，与主创收到修正却仍沿用旧设定，应分别归因。证据不足时保留疑问，不因一次偏差就增加必填项、固定流程或针对某个模型的补丁。

<a id="authoring-value"></a>

### 2.8 以小说创作效果决定设计取舍（2026-12-27 作者确认）

**以小说创作效果为最终目的，充分发挥模型对自然语言的理解、判断和创造能力。应用只对需要可靠保存、准确定位、独立修订、确定性计算、权限保障及长期一致性维护的信息进行必要的结构化。任何新增资料、字段、工具或操作流程，都应当能够说明它如何改善实际创作、降低错误或减少作者负担。**

本原则统领领域资料、模型指令与工具、上下文供给、执行机制、任务规划及验收。它也适用于已定稿的设计。对不同方案，先用同一段作者委托和书稿比较以下问题。

- **这场戏要写好什么？** 指出希望读者感受到的变化，或作者需要保留、修改、接续的内容。考虑如果不增加这项设计，主创能否利用现有原文、取舍、稿件和能力完成。
- **哪些事交给谁？** 主创主动选材、求证、判断、构思、落笔和纠偏。作者保留方向、审美、关键取舍和正式授权。应用保证真实对象、可用依据、范围、版本、执行及回执。技术上可以确定的事情不让模型猜，证据只能支持多种读法时允许保持开放。
- **值得长期维护到什么程度？** 优先沿用原件和明确取舍。有反复查用、独立纠正或可靠计算的实际用途时再保留相应结构。文学观察维度可以只用于当次判断。身份隔离、授权、原件保护和真实写入等必要保障，按实际风险保留，不以使用频次决定去留。
- **怎样知道有用？** 沿 §2.7 对照实际供给、主创使用、成稿、作者反馈与下一次使用。既看作品有没有更好，也看作者是否被迫重述、查错或补录。资料项数、结构化程度、调用次数和首稿通过率不能单独证明收益。正确地直接写作同样成立。

这是项目设计与审查的依据。主创不必逐轮回答这些问题，作者不需要填写评审表。调整已确认职责时列明原目的、替代路径、代价和保留的验收义务，按原裁决范围处理。

<a id="literary-knowledge-scope"></a>

#### 2.8.1 资料模型的落地范围与工具粒度（2026-12-27 作者确认）

**已经定稿的资料模型，首先作为专业小说家及全书创作统筹需要具备的知识视野、创作问题和分析维度。只有确实需要独立保存、准确查询、局部修订、可靠计算或跨章一致性维护的内容，才进一步落实为应用中的独立数据结构和操作能力。其余内容允许由模型结合原文、已有资料和当前创作意图自主理解与判断。**

判断一项资料时，先看写哪场戏、改哪一处、需要保留什么。已有原文、小传、决定或规划足以回答时，沿用对应来源。一份材料可以回答多个文学问题。即使已有独立查改需求，也要分别判断是否需要独立保存、是否需要单独工具。能由应用沿原对象完成的操作，不要求作者或主创重复登记。

主创可以在委托内自主解释和创作。作者明确的取舍、原文、保留范围及有意留白始终受保护。只在当前场景成立的理解不自动成为长期事实。本原则是复核依据，具体资料项、工具和既有承诺的变更仍按各自裁决处理。

<a id="timeline-authoring-purpose"></a>

### 2.9 时间线贯穿全书，支撑故事发展与叙事创作（2026-12-27 作者确认）

**时间线是贯穿整部小说的基础创作维度。** 将人物、世界、事件、关系、信息、矛盾和读者期待放回各自的发展过程，帮助主创理解过去、把握当下、统筹并行发展、构思未来，并通过讲述次序、视角、详略和节奏实现作者希望读者获得的体验。

规划时能从想要的转折或结局反推前提，也能从已有选择发现新的方向。写作时能看清一场戏为什么在此刻发生，人物还有什么选择，哪些后果已经无法绕开。修订时能分辨改的是事情发生的时机、人物理解的时机，还是读者看到它的时机，保住仍然成立的内容和有意的空白。

没有精确年月、采用非线性叙述、暂时无法相互对齐的故事线，同样适用。日期全部正确也不能代替对人物、因果和阅读效果的判断。应用与主创按[连续性模型 §30](domain/22-continuity-model.md#story-time-management)分工，资料是否值得独立维护仍按[创作效果](#literary-knowledge-scope)决定。

<a id="whole-book-navigation"></a>

### 2.10 帮助主创持续写好整本书（2026-12-28 作者明确）

**作者决定目的地和行程，应用负责导航，模型负责开车。** 模型能顺着眼前这一场写出精彩的下一章。应用的核心价值在于让主创持续知道写到了哪里、这本书要往哪里走、还有哪些人物和故事线值得发展。即使眼前这条路好走，也要能看见它对整本书的影响。

- **知道写到了哪里。** 沿本次委托和实际版本，认清要接的场景、已经发生的改变、不同人物和故事线上一次有据的处境。换线、回写和换会话时仍能找到相关依据。讲到第几章与故事过了多久分开看。
- **知道往哪里走。** 依[稳定创作底座](contracts/VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本)持续提供作者现行方向、适用的全书规则及已有大纲主线。主创能从前文找出尚未兑现的承诺、未充分展开的人物选择和新出现的机会。没有大纲也可起写，允许方向逐渐清楚。
- **在值得重新权衡时主动建议。** 应用让全文依据和阶段进展可查，主创结合具体段落指出哪些发展受到挤压、眼前的支线带来了什么、接下来有哪些可行写法及各自代价。一次绕路可能正好让人物成长。没有证据时不硬接因果，不按离场章数催人物出场，不把大纲、提醒或建议变成写作关卡。
- **作者随时可以改变方向。** 作者选择绕路、继续原路或改目的地后，按新的有效选择接续，保留仍成立的原文和其他取舍。只试一稿、暂缓和正式改向分别处理。后续建议也随之调整，不反复把作者带回旧计划。

按[主创职责](contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)与 §2.4、§2.7–2.9 共同验收。看作者不提醒时主创能否兼顾眼前和全书，作者改口后下一稿能否接住。供给、使用、成稿与作者反馈分别取证。具体承接见 [G1](../../tasks/slices/VS-00G-fact-inventory-run.md#knowledge-delivery)、[主创协作](../../tasks/slices/AU11-creative-partner-conversational-voice.md#authoring-instructions-delivery)及[全书方向审读](../../tasks/slices/VS-00F-five-ledgers-three-state.md#whole-book-navigation)。自动化仍按 [B56](../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery) 各项条件推进。

<a id="identity-and-references"></a>

### 2.11 项目级设计原则 · 对象身份、引用、版本与授权（2026-12-31 作者确认）

**对象靠身份识别，关系靠引用表达，变化靠版本追踪，业务判断依据真实状态和授权。**

同一句「接着写。」发两次，是两次委托。两份稿件即使文字相同，作者也可以只采用其中一份。人物改名仍是原来的人。设计和审查时，先分清要回答的是「哪一次、哪一份」「内容有什么变化」还是「现在能否执行」。

- 能被独立选择、修改、撤回或追溯的对象，由负责它的组件维护身份。跨页面、进程和会话传递可回查的业务引用，带上必要的作品、会话、来源和版本范围。优先复用已有记录。局部选段可沿原件、版本和范围定位，无需给每句话另编号码。
- 作者用自然语言表达，主创判断所指，应用从真实记录解析引用。名称、原句和相似内容可以帮助查找。需要区分多份原件时，不凭同名、同文、排列顺序或内容摘要替作者选定。已有明确绑定就沿绑定取原文，避免主创重抄和各层反复核对全文。
- 区分原件、所依版本、当时实际读到的范围和当前可执行的动作。读过某稿不自动获得写入授权。重试查原提交及回执，复核与交付指向同版，正式写入还要核对当前目标、授权和实际状态。内容相同不能把一次操作的结果归给另一次。
- 当问题本身涉及内容时，可以比较原值，例如查找引文、展示差异、判断有无实质改变、核实保留范围。摘要可用于已定位对象的内容版本或完整性检查。若需要区分发生过的两次修订，即使改回原文，也要能沿修订记录分辨。引用不能替代主创实际需要读的作品与作者原话。

本原则适用于设计、实现和验收。结合 §2.6、[28 类对象及复用边界](notes/2026-12-29-identity-and-version-checks.md#objects)与[变化影响的资格](notes/2026-12-29-identity-and-version-checks.md#changes)落实。检查一条业务链时，应能说清谁保存原件、谁能据引用找到它、变化使哪项依据失效、结果由哪份记录证明。

---

## 3. v3 的工程推进阶段

> 以下 §3–11 保留历史方案与当时决策、反模式、开放问题；其旧阶段、旧模块及旧门禁已经被 ADR-0037 与后续前向裁决取代，不作为当前实现入口。

v3 按 6 个阶段推进。每个阶段都有明确产物，不能跳过。

### 3.1 Stage 0：Idea / Exploration

目标：收集问题、隐喻、候选模型、关键分歧。

允许产物：

- 问题备忘录
- 交互隐喻
- 候选方案分析
- 开放问题列表
- 失败模型分析

禁止产物：

- 直接写代码
- 直接冻结 ADR
- 直接切 implementation plan

当前已完成的探索输入：

- v2 `03a-user-llm-workbench-interaction-model.md`
- v3 `01-user-llm-workbench-interaction-model.md`
- “工作台是工具箱，LLM 是创作伙伴”的核心隐喻

### 3.2 Stage 1：Direction / Architecture

目标：确定 v3 的方向、主链、边界、反模式。

必须产物：

- v3 愿景与工程路线
- v3 阅读地图
- v3 端到端主链
- v3 运行时架构图
- v3 反模式清单

阶段完成标准：

- 新人能在 10 分钟内讲清 v3 和 v2 的根本差异。
- 工程师能判断一个新想法属于哪个 v3 子系统。
- 维护者能知道哪些内容只是草案，哪些内容准备进入 ADR。

### 3.3 Stage 2：Contract / ADR

目标：把稳定决策冻结成机器可测试、可引用、可追踪的 contract。

候选 ADR：

| ADR | 主题 |
|---|---|
| DialogueFrame | 每 turn 必有的结构化认知帧 |
| MicroPlan | Planner 到 Execution Orchestrator 的行动建议协议 |
| Capability Toolbox | 工具 / capability registry 与调用边界 |
| Execution Orchestrator | 执行权、状态机、门禁、TurnResult 出口 |
| Behavior Model | clarification / confirmation / correction / cancellation 的 v3 表达 |
| Trace / Replay | DecisionTrace、ToolResult、回放要求 |
| Workbench UI Contract | UI 如何消费 TurnResult、cards、actions、trace summary |

阶段完成标准：

- 每个核心对象有字段、状态、生命周期和消费者。
- 每条冻结决策有 ADR 编号、状态和替代方案。
- 后续实现不能靠口头约定解释 contract。

### 3.4 Stage 3：Slice Planning

目标：把 v3 切成承重垂直切面 DAG。

每条 slice 必须回答：

| 问题 | 含义 |
|---|---|
| Contract | 固化或消费哪个契约、schema、ADR、状态字段 |
| Invariant | 保护哪个系统不变量 |
| Boundary | 切穿哪些真实 app 边界，哪些 app 明确不改 |
| Consumer | 第一个真实消费者是谁 |
| Proof | 用什么测试或命令证明链路成立 |

禁止切法：

- 只建表
- 只写 API
- 只搭 UI 壳
- 只加 provider / repository / service 抽象
- 只做 happy path，没有状态、契约、不变量测试

### 3.5 Stage 4：Implementation

目标：按 slice 实现、验证、扫描、复盘。

实现前置条件：

- 对应设计文档存在。
- 相关 ADR 或草案 contract 足够清晰。
- slice 文档已写明 Contract / Invariant / Boundary / Consumer / Proof。
- 任务不再依赖“实现时再想清楚”的关键架构问题。

完成标准：

- 代码实现完成。
- 测试通过。
- 架构边界检查通过。
- AI 静态扫描闭环完成。
- slice 文档记录决策、验证、剩余风险。

### 3.6 Stage 5：Iteration

目标：基于真实使用和实现反馈持续修正。

允许动作：

- 草案文档修订。
- 新增 ADR。
- Supersede 旧 ADR。
- 重排 slice DAG。
- 将探索结论降级为备忘录或升级为 contract。

禁止动作：

- 为了赶实现绕过 ADR。
- 用局部代码事实反向污染顶层愿景。
- 将临时 prompt 行为当成系统 contract。

---

## 4. v3 文档体系

v3 文档不继承 v2 编号。v3 使用独立目录：

```text
docs/design/
```

建议骨架：

```text
docs/design/
  00-vision-and-engineering-roadmap.md
  00a-reading-map.md
  00b-end-to-end-dialogue-flow.md
  00c-state-and-contract-atlas.md
  00d-runtime-architecture.md
  01-user-llm-workbench-interaction-model.md
  02-dialogue-frame-and-micro-plan.md
  03-capability-toolbox-contract.md
  04-execution-orchestrator.md
  05-turn-behavior-and-state-model.md
  06-memory-context-and-trace.md
  07-workbench-ui-contract.md
  adr/
```

各文档职责：

| 文档 | 角色 |
|---|---|
| `00` | v3 为什么存在、怎么推进、如何从设计进入实现 |
| `00a` | 按角色阅读路径 |
| `00b` | v3 主链：用户输入如何变成 DialogueFrame / MicroPlan / TurnResult |
| `00c` | 状态机、contract、ADR 的索引图 |
| `00d` | 运行时架构图：控制面、数据面、横切层 |
| `01` | 用户、LLM、工作台三者交互模型 |
| `02` | DialogueFrame / MicroPlan 协议 |
| `03` | Capability Toolbox 与工具注册 |
| `04` | Execution Orchestrator 执行权边界 |
| `05` | clarification / confirmation / correction / cancellation |
| `06` | memory、context assembly、trace、replay |
| `07` | Workbench UI 如何消费 v3 输出 |
| `adr/` | 冻结的 v3 决策 |

---

## 5. v3 与 v2 的关系

v3 从 v2 分支签出，但不继承 v2 的目标拓扑。

### 5.1 v2 可复用资产

| v2 资产 | v3 处理 |
|---|---|
| TurnResult 合同思路 | 保留“唯一 canonical 出口”的原则，字段可重新评估 |
| 状态机纪律 | 保留终态、等待态、门禁态的设计方式 |
| ADR-0008 / ADR-0010 | 作为 intent / slot 早期素材，不作为 v3 最终冻结约束 |
| Provider Gateway | 保留 provider 抽象方向 |
| Adoption Boundary | 保留 tentative-first 与生产写入门禁方向 |
| Memory / Trace | 升级为 v3 主链一等对象 |
| 承重垂直切面方法 | 完整保留 |

### 5.2 v2 不继承约束

| v2 内容 | v3 处理 |
|---|---|
| Router-first turn 拓扑 | 废弃为目标架构 |
| `Router` 顶层概念 | 拆解为后台工具，不再作为 turn 第一站 |
| TurnService 巨型编排心智 | 后续拆分为 Dialogue Planner / Execution Orchestrator / Toolbox |
| slot 缺失直接机械 clarification | 改为 DialogueFrame + MicroPlan + durable behavior 分层 |
| UI 面对表单式补槽 | 改为作者面对自然创作引导 |

---

## 6. 从设计进入实现的门槛

v3 不允许“有一个想法就直接写代码”。

进入实现前必须满足：

1. 该方向至少有一份 docs/design 文档说明背景、目标、边界。
2. 若涉及核心 contract，必须有 ADR 草案或 Accepted ADR。
3. 若涉及状态字段、schema、行为对象，必须说明生命周期和消费者。
4. 若涉及代码，必须切成承重垂直切面。
5. 每条 slice 必须回答 Contract / Invariant / Boundary / Consumer / Proof。
6. 不允许只因“当前实现方便”而违背 v3 顶层愿景。

实现计划的触发顺序：

```text
设计文档
→ ADR / schema 草案
→ slice DAG 节点
→ slice 设计
→ implementation plan
→ 代码实现
→ 验证 / 静态扫描
→ slice 复盘
```

---

## 7. v3 首批设计里程碑

当前阶段已经形成 Stage 1：Direction / Architecture 的主文档链路，并开始进入 Stage 2：Contract / ADR。

建议首批里程碑：

| 顺序 | 产物 | 目标 |
|---|---|---|
| 1 | `00-vision-and-engineering-roadmap.md` | 确立 v3 工程推进方式 |
| 2 | `00a-reading-map.md` | 给不同角色入口 |
| 3 | `00b-end-to-end-dialogue-flow.md` | 画清 v3 主链 |
| 4 | `00d-runtime-architecture.md` | 画清控制面 / 数据面 / 横切 |
| 5 | `02-dialogue-frame-and-micro-plan.md` | 把核心协议从 `01` 拆成 contract 草案 |
| 6 | `03-capability-toolbox-contract.md` | 定义工具箱注册与调用边界 |
| 7 | `04-execution-orchestrator.md` | 定义执行权和门禁 |
| 8 | `05-turn-behavior-and-state-model.md` | 定义 durable behavior 与 phase/status/next_action |
| 9 | `06-memory-context-and-trace.md` | 定义上下文、trace、replay 的可回放边界 |
| 10 | `07-workbench-ui-contract.md` | 定义 UI 如何消费 TurnResult 与行为动作 |
| 11 | `00c-state-and-contract-atlas.md` | 汇总状态、contract、ADR 与 slice 索引 |
| 12 | `docs/design/adr/README.md` | 定义 v3 ADR 编号、状态、模板和首批顺序 |
| 13 | `docs/design/adr/ADR-0001-dialogue-frame-v3.md` | 提出每 turn 必有的认知锚点决策 |
| 14 | `docs/design/adr/ADR-0002-micro-plan-v3.md` | 提出 Planner 到执行层的行动建议协议决策 |
| 15 | `docs/design/adr/ADR-0003-planner-authority-boundary.md` | 提出 Planner 不能批准执行的权限边界 |
| 16 | `docs/design/adr/ADR-0004-orchestrator-decision-v3.md` | 提出 OrchestratorDecision 的裁决表达 |
| 17 | `docs/design/adr/ADR-0005-execution-gate-order-v3.md` | 提出执行门禁顺序 |
| 18 | `tasks/slices/v3/DAG.md` | 准备进入承重垂直切面规划（已创建，待评审） |

在第 18 步之前，不建议写代码实现计划。

---

## 8. 当前已确认决策

以下内容已在 v3 探索中确认，可作为后续文档输入：

1. v3 不继承 v2 文档编号。
2. v3 从 v2 分支签出为 `idea/dialogue-based-novel-workbench/v3` 分支，远端为 `origin/idea/dialogue-based-novel-workbench/v3`。
3. v3 采用 Dialogue-first / Agent-native 方向。
4. 不再让 `Router` 这个名字暗示 turn 第一站。
5. 顶层采用双层协作：Dialogue Planner + Execution Orchestrator。
6. 每个 turn 必有 DialogueFrame。
7. DialogueFrame 按需升级 MicroPlan。
8. Planner 可以提出行动建议，但不能批准自己的执行。
9. Workbench 是工具箱，不是作者前台流程。
10. 设计体系和承重垂直切面 DAG 先于代码实现。
11. 不是所有探索都打开 durable clarification，只有阻塞下一步安全推进时才进入 BehaviorState。
12. Replay 默认不重新调用 LLM，优先基于结构化 trace 和版本引用解释系统决策。
13. Workbench UI 只消费 TurnResult、available actions、trace summary 和 projection hints，不直接写 BehaviorState 或调用工具。
14. `00c-state-and-contract-atlas.md` 作为 v3 状态、contract、ADR 候选和垂直切面入口总索引；垂直切面 DAG 之前应先建立 v3 ADR 目录与首批 ADR 顺序。
15. v3 ADR 目录采用独立编号、Proposed / Accepted / Superseded / Deferred 状态，并要求 ADR 回连 `00c` 的 contract、invariant 和 slice 入口。
16. `ADR-0001-dialogue-frame-v3.md` 已将每 turn 必有 DialogueFrame 升级为 Accepted 决策。
17. `ADR-0002-micro-plan-v3.md` 已将 MicroPlan 作为下一步行动建议 envelope 升级为 Accepted 决策。
18. `ADR-0003-planner-authority-boundary.md` 已将 Planner 只有建议权、没有执行批准权升级为 Accepted 决策。
19. `ADR-0004-orchestrator-decision-v3.md` 已将 OrchestratorDecision 作为执行裁决 envelope 升级为 Accepted 决策。
20. `ADR-0005-execution-gate-order-v3.md` 已将 Execution Gate Order 升级为 Accepted 决策。
21. `ADR-0006` 至 `ADR-0009` 已将 phase/status、AvailableAction、BehaviorState 与 ConfirmationBinding 升级为 Accepted 决策。
22. `ADR-0010` 已将 State Adoption Boundary 升级为 Accepted 决策。
23. `ADR-0011` 至 `ADR-0013` 已将 Toolbox Registry、ToolRequest / ToolResult 与 DecisionTrace 升级为 Accepted 决策。
24. `ADR-0014` 至 `ADR-0015` 已将 Trace Redaction 与 TurnResultViewModel 升级为 Accepted 决策。
25. `ADR-0016` 至 `ADR-0017` 已将 ProjectionHint 与 ReplayReport 升级为 Accepted 决策。
26. 首批 v3 slice 需要同时证明“系统不会乱执行”和“AI 像创作伙伴”：VS-00A 证明模糊创作想法先自然展开，VS-00B 证明 AI 带着当前小说上下文回应。
27. 产品默认体验是 AI 引导作者进行小说创作；作者面对的是自然创作引导，系统内部再把引导结果结构化为 DialogueFrame / MicroPlan / CreativeDecisionPacket / TurnResult。
28. 创作信息获取采用“最小供给 + 模型按需求证 + 证据闭环”（§2.4）；新增作品知识维度不得默认通过增加固定 prompt packet 补漏，必须优先评估通用探索、观察与证据绑定能力。

---

## 9. 当前开放问题

以下问题暂不冻结，后续在对应文档或 ADR 中收束：

| 问题 | 建议归属 |
|---|---|
| JSON Schema 或代码级 contract 如何从 contract pack 生成 | implementation plan 前置工作 |
| v2 代码迁移是重构还是旁路新链路 | implementation plan 阶段 |
| 具体 umbrella 模块归属与测试切入点 | 每个 slice 的 implementation plan |
| trace store / replay report 是否持久化 | VS-06 implementation plan 或后续 persistence ADR |
| 创作伙伴体验是否需要独立 ADR | 先由 VS-00A / VS-00B 证明；若后续多个 slice 复用，再升级为 ADR |

---

## 10. 反模式

v3 禁止以下推进方式：

1. 直接把 v2 Router 改名成 Dialogue Planner。
2. 只改 prompt，不改主链 contract。
3. 只做自然语言回复，不留下 DialogueFrame / trace。
4. Planner 直接写生产状态。
5. 为了跑通 demo 跳过 confirmation / authority / budget。
6. 用 UI 表单反向定义 slot contract。
7. 用“之后再抽象”绕过 capability toolbox 设计。
8. 在没有 slice Contract / Invariant / Boundary / Consumer / Proof 的情况下写实现计划。
9. 把 v2 当前代码结构当成 v3 不可变约束。
10. 把 v3 顶层设计做成一次性大爆炸重写，而不是承重垂直切面。
11. 把“模型缺少某类知识”一律转化为“APP 再增加一个固定 prompt packet”，却不给模型真实探索、证据回传和复核能力。
12. 以“模型自主求证”为名绕过预算、权限或采纳边界，或允许未被真实读取的 ref 冒充创作依据。

---

## 11. 下一步

v3 下一步应继续完善设计体系，而不是进入代码实现。

推荐顺序：

1. 已完成 `00a-reading-map.md`，建立 v3 阅读路径。
2. 已完成 `00b-end-to-end-dialogue-flow.md`，把 DialogueFrame / MicroPlan / Execution Orchestrator 主链画清。
3. 已完成 `00d-runtime-architecture.md`，给出控制面、数据面、横切层。
4. 已完成 `02-dialogue-frame-and-micro-plan.md`，形成 frame / plan contract 草案。
5. 已完成 `03-capability-toolbox-contract.md` 与 `04-execution-orchestrator.md`，形成工具箱与执行权草案。
6. 已完成 `05-turn-behavior-and-state-model.md`，收束 clarification / confirmation / correction / cancellation / recovery。
7. 已完成 `06-memory-context-and-trace.md`，定义 context、trace、replay。
8. 已完成 `07-workbench-ui-contract.md`，定义 UI 如何消费 v3 输出。
9. 已完成 `00c-state-and-contract-atlas.md`，汇总状态、contract、ADR 候选和 slice 入口。
10. 已完成 `docs/design/adr/README.md`，定义 v3 ADR 编号、状态、模板和首批 ADR 顺序。
11. 已完成 `docs/design/adr/ADR-0001-dialogue-frame-v3.md`，将 DialogueFrame 升级为 Accepted 决策。
12. 已完成 `docs/design/adr/ADR-0002-micro-plan-v3.md`，将 MicroPlan 升级为 Accepted 决策。
13. 已完成 `docs/design/adr/ADR-0003-planner-authority-boundary.md`，将 Planner 权限边界升级为 Accepted 决策。
14. 已完成 `docs/design/adr/ADR-0004-orchestrator-decision-v3.md`，将执行裁决表达升级为 Accepted 决策。
15. 已完成 `ADR-0005-execution-gate-order-v3.md`，将执行门禁顺序升级为 Accepted 决策。
16. 已创建 `tasks/slices/v3/DAG.md`、VS-00 / VS-00A / VS-00B / VS-01 / VS-02 / VS-02A / VS-03 / VS-04 / VS-05 / VS-06 slice 文件和对应 contract pack，VS-00 / VS-00A / VS-00B / VS-01 / VS-02 / VS-02A / VS-03 / VS-04 / VS-05 / VS-06 文档 blocker 已关闭。
17. 已完成 `docs/engineering/architecture-guardrails.md` 和 `docs/engineering/quality-gates.md`，把 v3 技术架构、质量门禁和 v2 复用边界收口为实现前护栏。
18. 当前文档阶段已经具备进入 implementation plan 评审的输入；只有用户明确批准后，才可创建 implementation plan 或进入代码实现。

只有用户明确批准后，才进入 implementation plan 或代码实现。

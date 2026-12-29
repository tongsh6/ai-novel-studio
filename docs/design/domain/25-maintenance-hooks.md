# 创作全程的 Hook 与后台维护

> **2026-12-27 作者整体定稿。** 首期按[执行器注册与调度设计](#hook-refactor)迁移已有行为。实施顺序和验收归 [B105](../../../tasks/slices/B105-authoring-hooks.md#hook-start)。新增执行器按业务逐项设计。2026-12-28 作者已将[故事时间与人物处境核对](../notes/2026-12-27-hook-executor-candidates.md#story-time-review)和[人物知情与读者揭示复核](../notes/2026-12-27-hook-executor-candidates.md#knowledge-review)移出独立执行器候选。日常时间管理与当前处境沿原业务处理，知情与揭示复核归入[综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#knowledge-review)。

<a id="hook-lifecycle"></a>

## Hook 在创作中的职责

**2026-12-27 作者确认。Hook 是应用在创作生命周期的关键时机主动触发相应业务能力的机制。** 范围涵盖创作前、创作过程中、交稿时和正式写入后。作者读稿后提出反馈，主创接着修订时同样适用。用[实际创作效果](../00-vision-and-engineering-roadmap.md#authoring-value)判断一次触发有没有帮助，尤其看作者能否少翻一次旧稿、少重复一次已经说清的决定。

下表说明各时机值得解决的创作问题。具体触发条件和执行方式逐项讨论，四个时机不构成每轮必经的流程。

| 时机 | 希望改善的作者体验 | 用来检验设计的例子 |
|---|---|---|
| 创作前 | 主创接得上当前委托和已定取舍 | 作者指定沿上一稿局部修改，主创找到对应版本，保留作者要留下的段落 |
| 创作过程中 | 主创取材遇到缺口时能继续查证 | 核对秤的来路时，地点检索只返回部分章节，主创仍能找到买秤的原段，分清试用、付款与归还 |
| 交稿时 | 作者少花精力反复指出同一处偏差 | 返修稿落实了买秤的事实，也能保留作者有意安排的人物误述 |
| 正式写入后 | 后续创作使用有效版本，作者无须重复处理已解决的事 | 修订原章后，失去依据的整理退出当前资料，另一章的独立证据仍可查 |

**既有分工继续有效。** [主创](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)负责求证、文学判断与创作，作者保留取舍和正式授权。应用核实来源、版本、权限和真实效果。[作品变化任务队列](#作品变化任务队列)承接需要后台处理的工作，前台查证无需等待队列。交稿与正式写入仍按 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223) 分开处理。

<a id="hook-first-phase"></a>

**2026-12-27 作者确认首期范围。** 先把 Hook 机制设计完整，迁移现有执行器，新增执行器后续逐个设计。首期用已有的工作台刷新、旧提案兑现核对、对话人物小传和读章后的人物经历补查，验证同一触发点可挂接多个执行器、执行顺序、[按资源并发](#hook-resources)、失败隔离和恢复。具体迁移与验收见 [B105](../../../tasks/slices/B105-authoring-hooks.md#hook-start)。

触发时机可以覆盖全程。没有现役消费者的节点留在设计里，不注册空执行器。此前已确认的[世界规则分项](#world-rule-hook)和[七项自动化需求](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)保留原有结论和承接任务，不随首期自动启用。作者于 2026-12-28 确认[伏笔与悬念进展审读](../notes/2026-12-27-hook-executor-candidates.md#suspense-review)归入[主动的全书综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#suspense-review)，不单设执行器，自动判定回收的需求保留。

**2026-12-28 作者有条件保留 [07 主动的全书综合审读](../notes/2026-12-27-hook-executor-candidates.md#direction-review)执行器候选。** 主创在普通续写中仍需主动把握全书。只有跨章对照需要额外阅读、独立调度能及时补足主创判断并改善后续创作时，才考虑注册。沿 [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#whole-book-review-hook)核实收益和误报。首期不新增该执行器。[08 人物成长与关系转折](../notes/2026-12-27-hook-executor-candidates.md#growth-review)纳入主动的全书综合审读，作者仍可指定人物专项审读，无须另设 08。

**2026-12-28 作者确认移出 [09 场景效果与语言审读](../notes/2026-12-27-hook-executor-candidates.md#scene-review)独立执行器候选。** 交稿前由主创自审，作者可以指定场景或语言问题[单独审读](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#scene-language-review)。连续章节的节奏、重复和人物口吻归[主动的全书综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#scene-language-review)。这些职责不以 07 注册为前提。

**2026-12-28 作者确认移出 [10 下一章任务建议](../notes/2026-12-27-hook-executor-candidates.md#next-chapter-review)独立执行器候选。** 主创在正常接续时结合[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、实际成稿、作者当前取舍和已有的 07 审读意见形成建议。无需等 07 完成，也不在定稿后固定派单。自动生成建议与起稿、正式写入的授权分开核实，见 [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#next-chapter-suggestion)。

**2026-12-29 作者确认移出 [11 每章全要素检查](../notes/2026-12-27-hook-executor-candidates.md#element-check)独立执行器候选。** 每章全要素检查由主创在交稿前完成。应用提供实际章稿及有效依据，保障版本、范围和交付身份。该职责不依赖 07。[方案 C](../notes/2026-12-29-pre-delivery-self-review.md#execution-choice)已确认。主创在章稿形成后审读，应用核实覆盖及最终交付版本。自主修订最多两轮，第二轮按需执行。[停改后怎样交付](../notes/2026-12-29-pre-delivery-self-review.md#after-limit)已确认，沿 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)核验，不另派后台改稿。至此，11 项中仅 05、07 有条件保留，首期实施范围不变。

> 第 1 至 26 节保留早期维护设计，详述维护类意图、从正文提炼实现态及采纳流程的原始设想，参见[意图目录](24-novel-intent-catalog.md)、[连续性模型](22-continuity-model.md)及[小说要素模型](../08-novel-element-model.md)。

---

<a id="hook-refactor"></a>

## Hook 与执行器的重构设计

**首期定稿包括[静态注册](#hook-static-registration)、[显式依赖](#hook-dependencies)、[按资源并发](#hook-resources)及[失败与恢复](#hook-outcomes)。** 触发点说明发生了什么，执行器决定具体怎么做，调度器负责何时运行。首期按现有职责逐条迁移，保留原事务的授权、版本和生效边界。[B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#hook-delivery)保留对额外查证收益的独立复核。

**先看一次改口。** 作者把同一个人的住处从城里改成渡口。保存成功，人物页应能立即查到这次改口，失去依据的旧归纳也应立即退出。符合整理条件时，后台可以从有效原话重整小传。此时作者继续写，主创可以直接查新取舍。即使旧任务迟到、整理失败或应用重开，也不能又让人物住回城里。

这里有三种不同的后果。正式取舍生效及旧归纳失效由保存事务保证。提醒已打开的工作台重读、安排必要的小传整理，可以由同一项已提交的变化分别触发。怎样写搬家对人物关系的影响，由主创判断。

### 什么值得挂接

- [愿景 §2.3–2.4](../00-vision-and-engineering-roadmap.md#L110)要求同一主创按委托推进。应用知道真实发生的事、手里有哪些版本、查到了多少。只凭检索还有下一页，无法判断“遗漏了买秤那一章”。执行器若要作语义判断，必须说清额外依据、授权、成本和结果去向。
- [持续协作与创作价值](../00-vision-and-engineering-roadmap.md#iterative-authoring)要求写准、改对、可继续。能由取材工具当场解决的续查、由原业务确定的版本校验，沿原入口解决。跨操作要在确定时机复用、独立完成或恢复的工作，才考虑注册。按[单主 Agent](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)和[项目画像](../../engineering/project-operating-profile.yaml)收敛到现有应用、监督树和本地库。
- **去掉一个执行器后，若会造成越权、丢失原文、旧依据仍被当成有效或虚报正式结果，该保障必须留在原业务边界。** 对话授权、问答等待、同组原子提交、重复提交处理、当前版本及跨书隔离均按原契约执行。后台任务及其完成数不产生作者待办。

<a id="hook-registration"></a>

### 触发、注册和执行怎样分工

| 责任 | 输入与结果 | 边界 |
|---|---|---|
| 触发点 | 原用例在真实节点给出已发生的事实和所需引用。一次提交可有多个实际变化 | 不用作者用词、模型自报、界面点击、流式预览或定时器猜测生效。没有匹配项即可结束 |
| 注册 | 应用在代码中声明一个触发点可挂接的全部执行器。同一执行器可以处理多种来源 | 注册顺序不决定执行顺序。依赖、来源版本和资源可用性决定本次执行 |
| 任务队列 | 只保存须跨中断完成的具体工作和来源。每项能独立领取、确认、重试 | 沿用 `work_review_jobs`。即用即弃的提示、当前请求内的工作以及作者待决定的事情各走原路径 |
| 调度器 | 依据真实前置结果、冲突范围与可用资源派发独立工作，分别跟踪让路、取消、到期与恢复 | 沿用 `ReviewDispatch` 和已有监督树。模型资源沿实际请求统一协调，调度器不解释文学内容 |
| 执行器 | 取得限定范围内的材料，判断本项是否仍有必要，执行确定性操作或获准的模型整理，给出结果、出处和覆盖范围 | 各自拥有业务规则。只能沿已授权的写入口提交本项效果，不能自行扩权、发起另一轮创作或替作者回答 |

<a id="hook-static-registration"></a>

#### 执行器静态注册（2026-12-27 作者确认 A）

**执行器和触发点的对应关系写在产品代码里，随应用版本生效。** 增加、移除或调整挂接关系通过代码变更完成。首期不提供运行时注册、注销、启停开关或外部插件入口。

**运行时仍按实际情况选择工作。** 例如人物取舍生效时，工作台刷新和小传整理都已注册。实时刷新不等模型，已有正式小传时可跳过归纳。需要归纳时按实际使用的本地模型排队。跳过、让路、重试和重开都不改变注册关系。

`novel_application` 维护一份静态声明，供任务登记和领取后分派共同使用。队列只存本次工作的来源、目标、种类及执行进度。新增执行器不会因注册自动追溯处理历史作品。切换版本前按 [B105](../../../tasks/slices/B105-authoring-hooks.md#hook-bindings) 核对已有任务的去向。

| 要回答的问题 | 由谁给出 | 在执行中怎样使用 |
|---|---|---|
| 何时触发，作用于谁 | 原业务提供本书、本次已受理操作或提交、真实变化类别、目标及来源。合并提交按实际效果逐项给出 | 只匹配相同作品内符合声明的事实。按稳定身份核对象，不能凭同名、相同文本或最近一次操作替代 |
| 谁处理，何时交付 | 注册声明给出执行器、适用事实、处理时机和资源。可恢复的工作明确对应现有队列种类 | 取全部匹配项。同一个执行器可以接受不同来源。每一类可领取任务都能找到唯一处理者，等待条件不派发 |
| 哪些工作可合并，哪些必须等待 | 执行器说明合并范围，在注册时显式声明需要哪个前置执行器的哪项结果。业务前提还可来自已提交的取舍、已读范围或已保存的上页结果 | 同一目标的连续变化可以合并处理。各次来源、已完成范围和新到变化分开核对，分别确认各执行器的结果 |
| 谁能提交什么结果 | 原业务指定结果的唯一写入者，执行器只返回本次结论、依据和覆盖范围 | 应用按当前版本和领取范围核定，沿原入口提交。即时重读只发通知，不能修改作者决定或代替正式回执 |

**一次触发从哪里开始，到哪里结束。**

1. **产生事实。** 应用从注册声明取出本用例需要的事实类别、任务种类和适用范围，作为内部数据交给持久层。对话批次、问答和直接保存以各自真正写入的事务为准。普通交付的 `turn_result`、前端重连、重复回执都不再生成同一笔工作。
2. **随业务登记。** 保存点核实实际变化，先保存原件和决定、撤下失效结果，再登记全部匹配的可恢复任务。任务保留真实提交及目标引用，正文与原话沿原件读取。立即生效的业务保障即使没有执行器匹配也必须成立。持久层只处理数据，不调用应用模块、模型或任意回调。
3. **提交后分派。** 应用只对成功提交的实际变化执行即时通知。有可运行工作时唤醒原调度器。一批变化可合并同书同类刷新，保留原通知的会话范围。工作台与后台各走自己的路径，一方未收到通知不改变另一方已经提交的事实。
4. **领取并执行。** 调度器根据同一份声明把领取到的工作交给对应执行器。执行器先核是否还有必要，按需取得当前版本与材料，在写事务外完成模型工作。核对同一问题时保留原稿来源与本次采用的材料版本，不能把上次整理当作新的独立依据。
5. **提交与读回。** 原业务在确认本次领取的事务内核定并保存结果。已有结果、续页、让路、失败和过期分别按[结束与恢复规则](#hook-outcomes)处理。派生变化沿原界面刷新路径读回，不冒充作者新提交。

纯业务判断沿 `novel_domain`，队列读写归 `novel_persistence`，模型传输归 `novel_agent`。登记和消费由同一份应用声明连接，新增业务无需让调度器解释文学内容。

**同一事件挂两个执行器的首例。** 在对话中提交有效人物取舍，按原有通知范围合并刷新，同一批的每个人物仍分别保留整理来源。

| 触发事实 | 执行器 | 何时运行 | 结果给谁 |
|---|---|---|---|
| 本书人物取舍已生效 | 通知工作台重读 | 提交后立即沿已有 `work_decisions_changed` 合并通知，替换该路径原调用。重连重读事实，不承诺消息恰好送达一次 | 作者先看到新取舍，旧归纳已不可用 |
| 同一事实 | 整理人物小传 | 事务登记，提交后按人物合并。执行时先核有效原话、正式小传和同版结果，确有需要才用本机模型 | 人物页与主创查阅共用经核实的派生结果。整理完成只刷新相关资料 |

两项都依赖原提交成功，彼此不等待。即时通知不进持久队列。整理后复用同一通知能力刷新派生资料，这一次刷新[依赖小传成功提交](#hook-dependencies)。它不重发原作者决定。重连只读当前结果。

**现有三类工作怎样注册。** 下表按业务结果区分执行器。队列里有五种值，其中两种服务同一项核对，另外两种记录同一项补查的不同阶段。

| 执行器 | 何时需要它 | 排队及返回路径 |
|---|---|---|
| 核对旧提案是否已有结果 | 概况文学字段真实改变，或既有人物正式修订且有可核实的新值 | `profile`、`character` → 确定性核对 → 完整兑现才在原稿记录 `fulfilled_by`。不调用模型 |
| 整理对话人物小传 | 人物取舍生效、修订或撤销，需要重新核当前原话 | `decision` → 执行时核[既有条件](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L122) → 符合条件才整理，按人物保存当前派生小传 |
| 从已读章节补选人物经历 | 正式正文改变后，主创实际读到该版且前台尚未处理这项需求 | `unread_chapter` 等待读取 → `chapter` 可领取 → 逐页核原句和来源，交现有人物经历投影。打开档案不激活任务 |

<a id="hook-points"></a>

### 四个时机与真实入口

首期只迁移下表中已有执行行为。写前准备、交稿和工具自身的约束保留在现有用例。后续新增行为按各自的作者场景单独设计。

| 时机和事实 | 与现有用例的接点 | 本轮设计取舍 |
|---|---|---|
| 写前，作者提交或改口已被本轮受理 | [指定稿绑定](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L108)、[请求准备](../../../apps/novel_application/lib/novel_application/session_history.ex#L133) | 继续由原用例核本轮目标、指定稿和当前版本。全书方向、规则及已有大纲按 G1 供给。若将来需要另行提示，限本次目标和有效材料，作者改变目标或取消即止 |
| 创作中，主创实际获得工具观察 | [工具执行](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1281)、[观察落库](../../../apps/novel_persistence/lib/novel_persistence/authoring_session_log.ex#L88) | 保留读章激活及前台已选段的复用。检索未完由[原工具续查](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)。额外补查须证明原工具无法满足及执行器另有什么依据，见 [B92 对照](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#hook-evidence) |
| 交稿时，某版原件已提交 | [本次交付与提交后发布](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1398)、[统一交付](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223) | 内部试稿、工具受理、正式交付和入书分开。每章全要素自检在交稿前由主创承担。此处已经提交，事后意见不能替代自检、撤回已交稿件或静默改稿 |
| 正式写入后，原事务提交的效果已生效 | [直接保存](../../../apps/novel_persistence/lib/novel_persistence/work_repo.ex#L96)、[正式采纳](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1321)、[人物取舍](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L415) | 首批迁移已有结果核对、人物整理与章节补查。[世界规则分项](#world-rule-hook)跟随 G4 另行设计接入。只读档案、重播消息和重复回执不新建任务 |

前两种前台处理若有独立收益，应在同一运行中完成。只给主创当前可查的来源、覆盖与缺口，受本轮权限、预算和取消约束。进入模型的材料明确区分基础供给、应用补充与真实工具观察，不伪造工具回执。必须核对后继实际请求及所选依据。后台的读取记录不能证明主创读过。

<a id="hook-scheduling"></a>

### 顺序、并发与故障

<a id="hook-dependencies"></a>

#### 执行器之间的显式依赖（2026-12-27 作者确认）

**注册时可以声明 B 依赖 A。** A 成功提供所需结果后，B 才能开始。A 失败时 B 保持等待。独立的 C 在资源允许时可以与 A 并发，也可以在 A 等待重试时继续。注册先后不决定执行顺序。共用同一个本地模型只影响调用次序，不会让一个任务依赖另一个任务的成功。

**首期用人物改口检验。** 作者把住处改为渡口，取舍写入成功后，工作台立即重读新取舍（C），小传整理（A）也可以开始。只有新小传实际保存成功，才触发这次小传结果的刷新（B）。B 和 C 复用同一通知执行器，依赖只约束刷新小传的那一次调用。即使 A 失败，作者仍看得到已经生效的住处。

**依赖的执行规则**

- **声明所需结果。** 在同一触发点的静态声明中，按具体挂接关系指明前置项和所需结果。多项前置都满足才就绪。评审时核对引用有对应的生产者且无循环依赖。原章上页提交是同一执行器的续读条件，不建立执行器对自己的依赖。
- **先核结果，再申请资源。** 按同书、目标、来源版本和所需范围核对已成功提交的结果。收到模型回复、批次结束、队列行消失均不能代替成功。等待期间不占模型、数据库连接或执行名额，不消耗 B 的重试次数。前置成功后仍遵守[按资源并发](#hook-resources)。
- **失败只影响依赖它的工作。** A 让路、重试或等模型恢复时，B 继续等待。A 重试成功后只推进尚未完成的依赖项。A 成功而 B 失败时，沿 B 自己的恢复规则处理，无须重做 A 或 C。
- **按当前依据恢复。** A 因无须处理而跳过时，不能据此触发要求新结果的 B。来源换版或撤销后，旧结果不能解锁新任务。重开时按原业务已经保存的有效结果和剩余工作继续，已提交的资料可直接读回。无需给即时通知新增持久队列或第二份完成记录。

实际接入和反例见 [B105 依赖验收](../../../tasks/slices/B105-authoring-hooks.md#hook-dependency-proof)。

#### 执行与提交顺序

**优先级决定谁先拿资源，依赖决定谁可以开始。**

1. **先落事实。** 原事务核权、保存原件、使失据结果立即不可用，并登记需要恢复的任务。任何必需写入失败一起回滚。提交成功后才可通知和执行。漏掉唤醒仍可恢复，整理失败保留已生效的作品。派生结果不得重新触发自己的来源。
2. **只排必要的顺序。** 正文换版先停用旧整理，再等该版实际被读到，首次从该版首页开始，中断后从已保存的位置继续，上一页保存成功才续下一页。同一人物连续改口可合并，执行时读最新有效依据，保留各次原话与撤销。合并只覆盖本批已领取的同书、同执行器和同一处理范围，不能吞掉新到变化。同等优先级、已就绪的任务按队列编号选取。可独立执行的任务没有完成先后承诺。
3. **按资源并发。** 独立工作可以重叠，同一个本地模型的调用串行。优先级只在争用同一资源时决定先后。详见[首期并发规则](#hook-resources)。
4. **每项独立结束。** 已有有效结果或不再适用可直接结束。完成一页时只提交该页及续读位置。短暂失败沿现有有限退避，资源不可用保留待恢复范围，让路不耗重试次数。失败项不撤销其他已完成项。依赖它的后续工作在缺结果时不能假定成功。只因没有选到原文，不能宣称整章没有相关事实。
5. **只接受当前有效的结果。** 写回前在同一事务核作品、目标、源版本、适用的作者纠正、本次领取凭证及期限。已失权的执行者不得确认任务。旧版结果不得覆盖新稿，不得把新工作标为完成。保存派生结果与确认所领范围一起提交。崩溃后允许重算，实际效果只能生效一次。界面收到通知后重读，不从通知推断成功。

<a id="hook-resources"></a>

#### 按资源并发（2026-12-27 作者确认 B）

**首期就支持并发。** 在依赖已经满足、写入互不冲突的前提下，独立的执行器可以同时工作。调用同一个本地模型的任务排队使用该模型，一次一个调用。按书、按执行器名称或按批次统一串行的限制退出。同一作品仍共享事实和版本边界，不同作品仍严格隔离。

例如后台正在从长章中整理人物经历。作者另行保存作品简介，正好兑现一份旧提案。保存成功即可看到新简介，核对旧提案的执行器可以在模型仍在生成时完成核对并刷新“已有此结果”。另一份小传若也要用这个模型，可以先核原话和版本，等轮到它时再发模型请求。

| 现有工作 | 等待什么 | 同时可以做什么 |
|---|---|---|
| 工作台即时重读 | 对应事实已经提交 | 不占用模型，不等后台批次结束。独立完成的变化及时通知工作台 |
| 旧提案兑现核对 | 同书真实提交、目标及所需资料可核实，提交时核当前值和既有处理结果 | 无需模型，可与同书或另一本书的推理重叠。不能与正式写入争用同一份结果 |
| 人物小传与已读章补查 | 各自的有效依据及页序。只有确实需要推理的步骤申请模型 | 无关的选材、版本核对与结果处理可继续。跨书、跨会话、跨执行器共用同一个本地模型时，推理仍串行 |
| 已有前台创作与主动补查 | 只在共用模型时按前台创作、作者主动补查、空闲整理的顺序使用 | 前台等待作者、读资料、处理回执时不占用模型。不同且可区分的模型资源可以并发，不自动切换模型或增加调用 |

**资源分配与释放规则**

1. **按可用资源领取。** 复用同一持久队列和调度入口，跟踪多项在途工作。逐项核就绪条件、资源及冲突范围，跳过暂时不能开始的项，继续选择其他就绪项。同一执行器的同书同目标可合并，并保留本次领取的实际来源。不能因首项等模型、同书已有领取或前台正在运行而暂停所有派发。批量取数只限制一次读取的范围，不提前占住整批的资源或领取期限。
2. **分开任务归属和模型占用。** 领取凭证决定谁能提交这份工作，模型使用权只覆盖本次推理。等待模型时不占数据库连接或写事务。若需稍后再试，保留可恢复进度，不让排队消耗执行重试。资源可用时重核来源和取消状态，过期任务不发出。已完成一页先提交进度，下一页重新参与调度。
3. **同一模型只有一个准入点。** 应用决定业务顺序和让路，Agent 沿 [Gateway 已选路由](../../../apps/novel_agent/lib/novel_agent/provider/gateway.ex#L451)识别实际使用的本地服务与模型实例，在[实际发出请求前](../../../apps/novel_agent/lib/novel_agent/provider/sse_stream.ex#L94)协调前台和后台对同一资源的使用。请求准备、预检和重试不能重复解析同一次调用的路由，不能把等待当成已经发送。不同作品、会话和调用用途不另分名额。
4. **识别共享资源。** 不同服务上的同名模型可独立运行，指向同一实例的不同配置共用一次调用名额。[Splash](../../../apps/novel_agent/lib/novel_agent/provider/splash.ex#L11) 和 [Strata](../../../apps/novel_agent/lib/novel_agent/provider/strata.ex#L49) 可由服务选择已加载的模型。无法区分实例时，先让该本地服务上可能共用的调用相互等待，不能给“默认模型”另开名额，也不阻塞其他独立服务。后台继续受[本机路由限制](../../../apps/novel_agent/lib/novel_agent/provider/gateway.ex#L219)。
5. **让路与回收。** 前台申请同一模型时，暂停对应后台派发，按原取消机制让路。取消信号发出、领取到期或旧结果失效都不能证明推理已停止。应用确认上一次传输结束或取消收口后才允许下一次发出。完成、失败、超时和进程退出都要回收本次占用。只释放自己持有的资源和任务，不能取消无关工作。应用能证明自己发出的调用没有重叠，不能凭本地日志推断外部服务内部何时停止计算。
6. **结果仍按原业务提交。** 同一目标的冲突更新、同一章节的续页和作者纠正，各自按前置事实和当前版本核定。模型推理与无关核对可以重叠。现有 SQLite 单连接依次处理短读写，不在事务内等模型，不以改大连接池换并发。作者改口、正文换版照常生效，迟到工作只结束自己仍有权处理的范围。

验收见 [B105 同时运行与串行的证据](../../../tasks/slices/B105-authoring-hooks.md#hook-concurrency)。

<a id="hook-outcomes"></a>

### 每项工作如何结束和恢复

各行描述处理后果，沿用[队列的领取与确认](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L159)及[现有结果](../../../apps/novel_persistence/lib/novel_persistence/review_findings.ex#L18)。无需把这些情况逐一增加为数据库状态。

| 实际情况 | 当前项怎么处理 | 其他工作和作者看到什么 |
|---|---|---|
| 原保存失败或回滚 | 不派发，不留下这次登记或失效操作 | 原版本仍有效，不能通知作者保存成功 |
| 保存已成功，通知未送达或唤醒后应用退出 | 正式提交保留。即时刷新由重连重读恢复，持久任务由调度器重开后继续 | 不重放作者操作，不因推送丢失重复写入 |
| 当前已有有效结果，或本项已不适用 | 确认本次已领范围，跳过无用计算 | 不生成虚假更新。暂时无法读取与已确认无须处理分开 |
| 处理成功或只完成一页 | 结果与确认一起提交。有下一页时保留同版续读位置，释放后才续领 | 本页可查，不能声称已覆盖全章。各项只提交自己的结果 |
| 前台需要同一模型 | 只让出该模型，恢复时核当前版本和已完成范围，让路不消耗失败重试次数 | 不用该模型的工作继续，前台可查当前原件 |
| 应用正常退出 | 停止新派发，逐项结束在途工作并释放本次仍持有的任务和资源 | 重开按各项已提交的进度恢复，不重做已完成的页 |
| 资源不可用或短暂失败 | 离线保留任务，暂时失败沿既有有限退避，耗尽后等资源恢复。只重试未完成范围 | 同批其他项可继续，不切到云端，不替作者增加待办 |
| 进程中断、领取到期或旧结果迟到 | 按仍有效的领取凭证处理。到期可重新领取，旧执行者无权确认或释放新领取。来源已换版时只结束仍归本次的旧范围 | 新变化与独立来源继续有效，不能凭旧结果覆盖新稿、抹掉纠正或确认新任务 |

**一次换版的检验。** 主创读到旧章，后台完成首页后开始整理第二页。此时作者改写并正式保存该章。新版本立即可读，失效的旧整理不再使用，补查回到等待读取。旧第二页即使晚到也不能合并。主创下次读到新版才从新版首页开始。若只是关闭重开而原章没变，应从已保存位置继续。

**存储约束。** [现有唯一键](../../../apps/novel_persistence/priv/repo/migrations/20261223000002_initialize_current_schema.exs#L158)对任务按来源、种类、目标去重，来源必须关联同书真实交互。先复用既有种类。未读章是等待条件，激活后仍是同一笔补查。若同一来源和目标需要两个独立的持久任务，必须能按种类区分并各自确认。任务完成会删行，重复提交仍由原业务身份防重。整理结果按作品和目标保存，不能让多个执行器覆盖同一份结果。当前小传与经历沿既有写入者保存。世界规则等新结果由各原任务先证明需要的粒度、独立失效和读回方式。不得把只读请求伪装成作者决定以满足队列外键。

**设计边界。** 旧方案把种类判断散放在队列与消费者中，新增工作要同时改两处。静态注册把这些选择集中起来，代价是各个提交入口必须携带同源登记规则。动态插件、模型派单、通用工作流引擎、自动改稿及全书定时扫描均无本次实施依据。若一个动作只有单一调用者、必须与原动作一起成败且不需独立调度，就继续留在原用例里。

---

## 作品变化任务队列

> 本节说明创作决策重构中的后台核对范围。当前创作必须重提什么由 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#稍后决定何时必须重提) 判断，不沿用下文早期的默认逐项采纳路径。首批支持人物整理与已有成果核对，进度与验证见 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#随创作消化待采纳项)。[世界规则分项按需整理](#world-rule-hook)为 2026-12-27 已确认的职责扩展，实施与验收另记。

**2026-12-13 确定方向，2026-12-14 首次接入。** 作者确定采用任务队列处理创作过程中积累的变化。队列记录“应用还需要核对什么”，[创作决策](../contracts/VS-04-adoption-boundary-contract-pack.md#随创作吸收信息与结束待办)回答“作者还需要决定什么”。十次编辑可以合并分析一次，作者可能一件事也不用处理。排队、重试和等待模型都不增加作者待办。

队列与作品保存在同一 SQLite 库，执行时沿用现有监督树和[单主 Agent](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)。先区分本轮目标和现有实现。

### 后台只核对已有创作决策

**2026-12-14 作者确认收敛范围。** 「稍后决定」是作者明确推迟的选择，任务队列是应用尚待完成的核查，两者没有一一对应关系。前台[按目标核查依赖](../contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)不需要先产生作品写入。作者可以刚暂缓就提出一个必须解决它的新目标，后台没有任务、执行失败或还没运行都不能绕过这道判断。

| 责任 | 本阶段处理方式 |
|---|---|
| 作品提交与 Hook | 原业务对象给出实际变化。需核对的范围随原事务登记，提交后只唤醒。回滚不产生任务，不在保存时请求模型 |
| 后台业务任务 | 原有创作决策核对沿本节执行。世界规则按需整理仅限[方案 D](#world-rule-hook)的明确范围。按对象、版本、原始依据和修订来历缩小范围，必要时请模型核对未绑定的关联。没有待核事项时不派空任务。普通查阅、试读、暂缓本身不新建文学维护任务 |
| 持久队列和调度 | 合并、领取、让路、重试、恢复及按实际范围确认。队列不解释文学内容，不按题材或作品类型派发任务 |
| 模型与应用 | 模型提交有依据的差异、已解决部分及尚需选择的影响。应用按原决策核版本、权限及实际效果，提交后刷新同一投影。后台不得替作者答题、静默解除必要等待、弹出无关问题或自行创建其他任务 |

日常人物资料和正文经历仍按 [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理) 随创作、审读及主动补查形成。已有小传、原文选段、来源失效和跨会话查阅须保留。迁移旧入口先接通正常创作消费者并核对结果。暂不按每次作品变化派发人物、伏笔、规划等独立巡检，也不开发动态任务注册或模型派单。

**P1 前向约束（2026-12-15 反向审查，待实施）。** 依 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-创作版本与整组事务) 保留完整效果核对、实际来源和重复工作消除。下文及旧实现的“自动采纳”在 P1 只表示既有效果有据可查。不得把后台核对写成作者点选、把原件搬入已采纳集合或借此提交同组其余项。按本次实际变化及有关对象查证，避免每次人物或概况修改后遍历全书旧稿。仅保留有实际消费者的核查；内部起草不触发人物补查，正式交付与真实写入分别按已有职责处理。回滚、重复领取、过期结果和让路保护仍适用。

### 首批支持的变化

- [WorkReviewQueue](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex) 在作品提交的同一事务中登记来源、对象和任务种类。变更的原文与前后版本仍以原始记录为准。普通对话、查询档案、署名或封面等不产生整理任务。
- 作品资料变化或正式人物修订后，按同一对象、后续实际提交和当前完整效果核对在先提案。结果显示“已有此结果”，不补造作者点选。单纯交付小传已不再自动入队，见 [P1 对旧入口的处理](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2125)。
- 对话中的人物设定生效、改口或撤销时，旧归纳立即失效。符合 [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物小传随创作形成) 首批范围才重新归纳。正文提交后仅登记未读章节。前台实际读到该章时激活补查，当场已经选取原句则复用。修订再次将该章置为未读。选段只证明实际选取的范围。
- [ReviewDispatch](../../../apps/novel_application/lib/novel_application/review_dispatch.ex) 使用现有任务监督树，前台需要模型时让路。按作品领取、按对象合并，领取有效期内按原任务编号和本次领取凭证确认。单个对象无有效结果时独立退避，其他对象可以完成。重新配置本机模型可唤醒等待资源的任务，重启可接续已提交工作。
- [WorkReview](../../../apps/novel_application/lib/novel_application/work_review.ex) 先核对象和来源。[ReviewAnalysis](../../../apps/novel_application/lib/novel_application/review_analysis.ex) 由应用确定读取该人物的设定或当页正文，复用现有原文分页与版本读口，通过 Scope.operation_materials.review 供给本页实际材料；独立模型请求仅提供 submit_review，不参与读取、页码推进或合并。选段仍按实际供给页、真实原段和当前版本校验。应用复查版本，按同一事务保存结果和确认范围。结果只进入派生档案。现阶段仅使用已选的本机模型回环地址，未开放云端自动调用。
- 首轮实现基线为 `240eb481`。后续统一交付与跨稿处理见 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一创作决策交互与生命周期重构)。当前的固定分支、真实触发条件和迁移差额见 [B105 现状核对](../../../tasks/slices/B105-authoring-hooks.md#hook-baseline)。

### 从业务提交到入队

1. 业务对象给出实际生效的变化。在保存原业务结果的同一事务里，把需要核对的变化写入本地持久化任务队列。队列只存作品、真实提交来源、变化对象、操作及范围、对应版本等定位信息。正文、候选原件与作者决定仍由原对象保存。
2. 事务成功后，应用层的 Hook 唤醒队列消费者。提交成功即可向作者返回结果。模型调用在事务外执行。事务回滚时没有任务。重放同一项提交以原提交身份及其具体效果去重，一次提交中不同对象的变化都要保留。
3. 消费者也在应用恢复、前台让出资源和任务到期时检查未完成工作。提交后即退出或漏掉唤醒，仍可从已提交的任务恢复。分析失败只影响尚未完成的整理。应用退出时停止本次执行，未完成工作留在队列中。

下表仅在有相关决定需要核对时适用。正式原文立即可查，已有过期依据随源变化失效，不依赖后台成功。

| 实际发生的变化 | 核对范围 |
|---|---|
| 作者采纳或修订正文，调整实际章场位置 | 按章节、位置和生效版本核对。新增正文即使没有已知关联，也可能改变早期设定 |
| 作者在对话中说定、改口、撤销，或亲自保存人物、规则、规划等内容 | 按人物或其他对象、决定及适用范围核对。只登记实际生效的变化，撤销时保留原对象和被撤销版本的引用 |
| 新方案首次交付 | 前台先判断是否需要交付，已有相关事项才需核对后续关系。不能用生成新稿推断已采纳、已暂缓或已解决 |
| 只读、普通聊天、未发送的手改、重传旧回执、仅改变关注方式 | 不触发文学分析。已有裁决、暂缓、保留及手改仍约束后续处理 |

打开档案只展示已有结果。主动补查可按明确范围优先处理。此前没有变化记录的旧书，在创作实际触及相关内容或作者要求补查时定向纳入，不在启动时回扫所有作品。

### 领取与让路

- **合并范围。** 只合并同一作品、同一执行器、同一处理范围内的真实来源。连续改动可读最新有效内容，保留改口、撤销及原始出处。领取一组来源不会独占整本书。
- **保护前台。** 按[首期并发规则](#hook-resources)处理同一模型的争用。没有争用的工作继续。后台按已有配置、权限和预算执行，不自行切换到云端。主创可直接查有效原件，不等后台完成。
- **只完成所领的工作。** 领取后到达的新变化继续排队。完成时只确认已核实的范围，并核对本次领取仍有效。进程中断后可重新领取，旧执行迟到的结果不能覆盖新结果。仅短暂故障做有限次退避重试，持续不可用时保留缺口，等待资源恢复或主动补查。

### 一批任务怎样被消化

1. **应用先核事实。** 按所指编号、目标版本、实际取材和稿件来历找到直接关联。能核定的已完成效果、失效依据和重复处理由应用直接处置，跳过模型步骤，仍须核验并提交结果。
2. **按已确认的范围整理。** 当前提案兑现由应用核实。人物小传和经历整理沿[后台角色分工](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)，应用选择对象、页和版本，模型仅提交本页有依据的内容。需要跨稿理解未绑定的关联时，仍需确认具体执行者、可用材料和操作范围，不为每章固定发起模型调用，不恢复[自动章摘要](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L796)。
3. **逐项交回判断。** 对每个独立问题说明对象、依据、实际读过的范围、已成立或被纠正的内容、剩余差异及尚未核实之处。本次维护只开放只读求证与提交分析的能力，结论不能直接写正文、替作者选择或发送消息。姓名相同、提案多数、作者没有反对都不能证明同一人或同一效果。没有精确绑定的旧稿可供比较，不能倒填历史依据。
4. **应用核实并提交。** 核对当次实际供应的来源、当前版本、作者选择和允许效果。分析期间对象已变，只重核受影响部分。有效结果与本批完成范围一起提交，重试不重复写入或关闭。更新档案与待选投影后再通知界面。派生更新不重复触发同一来源的分析。仅在整份要求已兑现时沿原交付记录实际来源，不重做已生效的操作。
5. **只留下真正的问题。** 按 VS-04 核定信息吸收、已有结果归属和待办退出。明确留白可作为已理解的结果保留，无须循环重试。材料尚未读全时标明未核范围，保留续查位置。对尚需选择的差异保留依据和范围。由当前创作根据真实目标重提，不从后台发问或代办授权。

### 《雾渡》示例

作者先明确“沈砚寄过信”，随后改了《归》，又说明“父亲为什么改口先留白”。三次提交分别有据，若三次变化均待处理，后台可一次核对。旧稿中“只寄钱不寄信”失去依据，父亲未回信与父亲是否写过信仍要分清。若作者在分析途中又修订《归》，旧批次不能把新章节版本标为查过。人物档案按需整理，四份旧稿的去留按各自尚未解决的效果判断，作者无需处理三条任务或逐份清理原稿。

<a id="world-rule-hook"></a>

### 世界规则分项的按需整理（方案 D 已定，执行器有条件保留）

[分项取得方式 D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-part-selection)在上述队列中增加一种明确的业务用途，仅处理[正式世界规则](41-worldbuilding-and-world-rules.md#world-rule-authority)中具有持续维护价值的辅助分项。原有创作决定核对与人物整理职责保持。应用统一提供前台工具，主创能用有效原文解决眼前问题时即可继续。世界规则的后台工作不接管本轮创作和作者授权。

**2026-12-28 作者确认有条件保留 [05](../notes/2026-12-27-hook-executor-candidates.md#rule)。** 先明确后续哪次查改、核算或创作还要用这项资料，再核同版已有结果与前台已完成的部分。只有余下工作需要独立接续时才派单。登记、恢复和后续实际取用沿 [G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#world-rule-parts-delivery)核实，首期迁移不新增此执行器。

| 时机 | 应用立即保障 | 后台范围 |
|---|---|---|
| 讨论、拟稿、待审手改、只读或规则进入上下文 | 保留原件、来源、权限和实际覆盖。待审稿的改动只作用于该稿 | 不因这些动作自动提炼。查阅次数、打开档案或收到 09G 结果本身均不构成整理需求 |
| 正式新增或换版成功 | 保存作者实际采用的完整条文及版本。随正式变更立即停用不符、失据或待核的分项及依赖计算，独立依据保留 | 只登记仍需持续维护且尚未处理的受影响分项。随原事务记录必要任务，回滚不入队，提交后只唤醒，不在事务里调用模型 |
| 精确查改、跨条比较、持续核算、阶段审读或作者明确要求整理 | 当次有足够依据即可处理，缺输入就交代前提或缺口。先核已有同版结果和前台已经完成的工作 | 只补需要复用而尚未解决的范围。一次临时判断不默认保存。由应用按真实业务意图登记，主创不传任务开关，09G 不另发模型请求 |
| 重核、失败、重开或新变化到达 | 查阅和计算继续核当前版本。原条文明白时不重复提问。无可用分项也能写作 | 按作品、真实目标和来源限定处理，合并重叠需求。前台优先，沿既有本机模型、让路、退避与恢复机制，旧批次不得吞新变化。无需语义判断时应用直接处理 |

仅在需要解释材料时，后台依[已定整理角色](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)使用独立任务上下文和受限提交。应用选定条文版本、材料页及关联依据。跨页条件未齐不得断言完整，原句匹配不证明计算语义。逐项核对象、条件、单位、例外、来源版本和领取资格后，才可保存或恢复对应结果。迟到旧版不得重新生效，派生结果不得循环触发任务。后台不创设规则、补定例外、判定特定角色必然符合条件、改写正文或向作者另发确认题。争议保留依据，交前台按委托处理。

**现状边界。** 基线 `e2b2430b` 的[任务类型](../../../apps/novel_persistence/lib/novel_persistence/schemas/work_review_job.ex#L9)、[登记分支](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L42)、[任务消费](../../../apps/novel_application/lib/novel_application/work_review.ex#L45)和[后台提交](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L44)尚无世界规则分项链路。唤醒队列不证明存在任务。[G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#world-rule-parts-delivery)按既有机制核定真实触发、来源、结果粒度及消费，不另建通用任务平台，也不预设现有存储可以直接满足所有分项。

---

> **适用范围。** 本文第 1 至 26 节保留原维护设计及其他场景的边界。首期触发与调度以[定稿方案](#hook-refactor)为准，已有业务沿[作品变化任务队列](#作品变化任务队列)与 VS-04 的生效边界执行。早期的逐章摘要、五本账、专职执行链、维护结果默认进入待采纳等约定，不作为 P1 的实现要求。

## 1. 文档定位

本文回答 8 个问题：

1. maintenance hook 为什么必须存在
2. 哪些动作会触发 maintenance hook
3. maintenance hook 会产出哪些对象
4. 这些产物先进入哪一层，何时 adoption
5. validator 在维护链路里扮演什么角色
6. maintenance 失败、漂移或冲突时怎么处理
7. long-run 与 checkpoint 如何接 maintenance
8. UI 如何稳定呈现维护结果

本文不负责：

- 具体 prompt 文案
- continuity 对象最终字段细节
- UI 布局

本文只冻结 maintenance 运行 contract。

---

## 2. 为什么 maintenance hook 必须存在

如果系统只会“写正文”，不会“维护状态”，长篇很快就会坏掉。

常见问题：

- 写完一章后没人更新当前状态
- 埋下的伏笔没有入表
- 已回收的伏笔还挂着 active
- 章节摘要缺失，后续续写只能重读正文

因此 maintenance 不是附属功能，而是正文链路的正式后处理层。

---

## 3. maintenance hook 的定义

maintenance hook 是：

**在正文或结构性创作动作完成后，系统自动触发的一组维护动作，用于把文本推进转换成连续性层、摘要层和运行层的结构化结果。**

它不是：

- 直接静默写生产状态
- 替代用户显式确认的后台黑箱

它必须遵循：

```text
trigger
  -> maintenance generation
  -> pending artifacts
  -> validation
  -> adoption / correction / discard
```

---

## 4. 设计目标

### 4.1 自动触发，但不静默定稿

maintenance 应默认自动跑，减少用户手工负担；  
但结果通常先进入 pending adoption，而不是直接成为权威层。

### 4.2 正文和连续性解耦但可追踪

正文是原始 source layer。  
maintenance 产物是从正文提炼出的结构化层。

二者必须：

- 解耦
- 可追溯
- 可修正

### 4.3 maintenance 结果必须可验证

maintenance 产物不能因为是“系统自己维护的”就免检。

它们必须经过：

- schema validation
- continuity validation
- adoption validation

### 4.4 maintenance 必须支持纠错

如果维护结果和事实不符，系统必须支持：

- correction
- supersede
- invalidate

---

## 5. hook 总览

小说层默认的维护 hook 至少包括：

1. `hook.SUMMARIZE_CHAPTER`
2. `hook.UPDATE_STATE_SNAPSHOT`
3. `hook.SCAN_NEW_FORESHADOWING`
4. `hook.SCAN_FORESHADOWING_RESOLUTION`
5. `hook.RECORD_TIMELINE_EVENT`
6. `hook.UPDATE_LEDGERS`（ADR-0026 / VS-00F 扩员：正文采纳后增量更新五本账受影响账目，输入=章摘要四栏+章计划映射）

### 5.1 说明

- `hook.SUMMARIZE_CHAPTER`
  - 生成章节摘要

- `hook.UPDATE_STATE_SNAPSHOT`
  - 更新关键状态切面

- `hook.SCAN_NEW_FORESHADOWING`
  - 发现新埋下的伏笔

- `hook.SCAN_FORESHADOWING_RESOLUTION`
  - 检测旧伏笔是否被回收

- `hook.RECORD_TIMELINE_EVENT`
  - 提炼关键事件进入时间线

---

## 6. 触发边界

maintenance 不应对所有动作都一视同仁。

### 6.1 默认触发动作

至少包括：

- `DRAFT_SCENE`
- `REVISE_SCENE`
- `DRAFT_CHAPTER`
- `REVISE_DRAFT`

### 6.2 条件触发动作

在特定 policy 下，也可包括：

- `GENERATE_CHAPTER_OUTLINE`
- `REVISE_CHAPTER_OUTLINE`

但这类通常不直接触发完整连续性维护链。

### 6.3 不应默认触发的动作

例如：

- 纯阅读
- 纯解释 / 总结当前状态
- 风格偏好修改

---

## 7. Trigger Contract

每次 maintenance hook 触发都必须有明确 trigger record。

### 7.1 trigger 最小字段

至少包括：

- `trigger_id`
- `source_intent`
- `source_turn_ref`
- `source_task_ref`（可空）
- `source_artifact_refs`
- `anchor_type`
- `anchor_ref`
- `triggered_at`

### 7.2 trigger 的作用

它至少要能回答：

- 是哪次创作动作触发了维护
- 针对哪一章 / 哪一场
- 基于哪些正文或结构源

---

## 8. maintenance artifact 类型

maintenance hook 默认产出的不是直接对象写入，而是 maintenance artifacts。

### 8.1 主要类型

至少包括：

- `chapter_summary_artifact`
- `state_snapshot_artifact`
- `foreshadowing_artifact`
- `timeline_event_artifact`
- `continuity_warning_artifact`
- `ledger_update_artifact`（ADR-0026 扩员：增量账面更新提议，LOW 风险走 §9.3 自动通过通道）
- `reconciliation_report_artifact`（ADR-0026 扩员：周期性账面 vs 设计态对账报告，永远作者裁决）

> 切分注记（ADR-0026）：`continuity_warning_artifact` = validator **逐项即时**冲突警告
> （§10/§14 语义，事件驱动）；`reconciliation_report_artifact` = **周期性批量**的账面
> vs 设计态漂移扫描（VS-00F §3）。触发与粒度不同，两名并存。

### 8.2 artifact 最小字段

至少包括：

- `artifact_id`
- `artifact_type`
- `source_trigger_ref`
- `source_artifact_refs`
- `target_object_type`
- `status`
- `content_ref`
- `revision_base`
- `requires_adoption`
- `created_at`

### 8.3 为什么先产 artifact

因为维护结果本质上仍是“提议”：

- 可能漏了
- 可能提错了
- 可能和当前权威层冲突

因此先进入 artifact 层更安全。

---

## 9. Pending Adoption Layer

maintenance 产物默认应进入 pending adoption layer。

### 9.1 默认路径

```text
source text / structure
  -> maintenance hook
  -> maintenance artifacts
  -> validation
  -> pending adoption
  -> accepted continuity objects
```

### 9.2 为什么不能默认直写

因为 maintenance 很容易出现：

- 误判伏笔
- 状态抽取过度简化
- timeline 事件粒度不对

### 9.3 哪些结果可自动通过

只有在 policy 明确允许且风险低时，少量 maintenance 结果可以自动进入权威层。

默认仍以 adoption 为主。

---

## 10. Maintenance Validator

maintenance validator 是专用校验层。

### 10.1 职责

至少负责：

- schema 合法性
- target object 合法性
- source traceability
- 基本连续性合理性
- 与当前权威层冲突检查

### 10.2 不负责的内容

不负责：

- 重新写正文
- 替作者拍板世界观方向

### 10.3 validator 的输出

至少包括：

- `is_valid`
- `warnings`
- `conflict_refs`
- `recommended_action`

### 10.4 recommended_action

至少支持：

- proceed_to_adoption
- require_review
- block_and_correct
- invalidate_artifact

---

## 11. 默认 hook 链路

### 11.1 章节正文完成后的默认链路

建议默认：

```text
DRAFT_CHAPTER / REVISE_DRAFT
  -> hook.SUMMARIZE_CHAPTER
  -> hook.UPDATE_STATE_SNAPSHOT
  -> hook.SCAN_NEW_FORESHADOWING
  -> hook.SCAN_FORESHADOWING_RESOLUTION
  -> hook.RECORD_TIMELINE_EVENT
```

### 11.2 场景正文完成后的默认链路

建议默认：

```text
DRAFT_SCENE / REVISE_SCENE
  -> provisional state snapshot updates
  -> provisional foreshadowing scan
  -> optional provisional timeline events
```

### 11.3 provisional 的意义

scene 级维护结果通常更适合作为 provisional continuity，在章级 checkpoint 或章完成时再进一步聚合。

---

## 12. 聚合与提升

maintenance 结果并不总是一步到位进入最终层级。

### 12.1 scene -> chapter 聚合

典型路径：

- scene-level provisional artifacts
- 在 chapter completion 或 checkpoint 时聚合
- 形成 chapter-level continuity artifacts

### 12.2 章级优先原则

对大多数连载创作来说，chapter 仍是默认的 continuity 结算边界。

### 12.3 允许例外

如果某些 scene 已经是强结算点，也可提前 adoption。

---

## 13. hook 与 long-run 的关系

maintenance hook 必须和 long-run 配合，而不是脱节。

### 13.1 long-run 内的 hook 触发

至少支持两类：

- per-unit hook
- checkpoint hook

### 13.2 per-unit hook

在每个 scene 或 chapter unit 完成后跑。

### 13.3 checkpoint hook

在 checkpoint 时聚合整理：

- summary
- state changes
- unresolved continuity issues

### 13.4 checkpoint 不等于 adoption

checkpoint 时可以生成更多 pending maintenance artifacts，  
但不意味着它们已经 accepted。

---

## 14. 失败与漂移处理

maintenance 结果可能失败，也可能漂移。

### 14.1 失败类型

至少包括：

- `SCHEMA_FAILURE`
- `SOURCE_MISSING`
- `CONTINUITY_CONFLICT`
- `AMBIGUOUS_EXTRACTION`

### 14.2 默认处理

- schema failure -> invalidate artifact or retry
- source missing -> fail hook
- continuity conflict -> require review / correction
- ambiguous extraction -> require review

### 14.3 漂移处理

当 maintenance 结果与已有权威层冲突时，不应静默覆盖。

默认路径：

- warning / correction
- adoption blocked
- supersede / invalidate

---

## 15. correction、supersede、invalidate

maintenance 结果天然容易需要这三条路径。

### 15.1 correction

用于：

- 系统提取方向不准
- 用户明确指出维护结果错了

### 15.2 supersede

用于：

- 新维护结果比旧结果更完整或更准确

### 15.3 invalidate

用于：

- 该 artifact 基于错误正文理解
- 相关 source 已被撤销或改写

---

## 16. adoption 规则

maintenance adoption 默认应逐项处理，而不是全自动吞掉。

### 16.1 默认可见动作

至少包括：

- accept
- edit_then_accept
- discard

### 16.2 batch adoption

可以支持 batch adoption，但前提是：

- 每项仍有独立 validator 结果
- 每项仍可追溯 source

### 16.3 高风险 adoption

以下通常应更谨慎：

- worldrule-like maintenance outputs
- 大范围 state snapshot 变化
- resolved foreshadowing 判定

---

## 17. Maintenance 结果的权威层落点

被接受的 maintenance 产物进入：

- chapter_summary
- state_snapshot
- foreshadowing
- timeline_event

### 17.1 不直接写回 source

例如：

- `chapter_summary` 不应直接变成 `chapter.summary` 唯一真相
- `snapshot` 不应直接覆盖 `character` 档案

### 17.2 结果是新增或 superseding 对象

维护结果更适合表现为：

- 新对象
- 新版本
- superseding 关系

而不是无痕覆盖旧对象。

---

## 18. 与 Memory 的关系

maintenance hook 直接喂给 Memory 的 warm tier。

### 18.1 主要 warm sources

至少包括：

- accepted chapter summaries
- accepted latest snapshots
- active foreshadowings
- accepted timeline events

### 18.2 provisional 与 memory

未被接受的 maintenance artifact 不应默认进入主 retrieval 路径，但可在 debug / review 视图中可见。

### 18.3 long-run resume

恢复时优先依赖 accepted maintenance 结果，而不是 provisional 草稿。

---

## 19. 与 UX 的关系

maintenance hook 的很多结果直接决定工作台卡片流。

### 19.1 常见卡片

至少包括：

- `adoption_card`
- `warning_card`
- `checkpoint_card`
- `result_card`

### 19.2 必须可见的内容

至少包括：

- 来源章节 / 场景
- 维护类型
- 关键提炼结果摘要
- 当前 validator 状态

### 19.3 不应只隐藏在后台

特别是：

- 新伏笔提取
- 伏笔回收判定
- 大状态变更

这些都不应完全静默。

---

## 20. 与 Intent Catalog 的关系

维护 hooks 不是替代维护族 intent。

### 20.1 hook 与 intent 的关系

- hook：自动触发
- intent：显式动作

### 20.2 维护族 intent 的意义

当用户想显式要求：

- 重新总结
- 强制刷新 state snapshot
- 手工触发伏笔扫描

仍应有对应 intent。

### 20.3 默认策略

优先自动触发；必要时可显式重跑。

---

## 21. 与对象模型的关系

maintenance 主要作用于连续性对象，而不是主结构对象本身。

### 21.1 主要产出对象

至少包括：

- chapter_summary
- state_snapshot
- foreshadowing
- timeline_event

### 21.2 间接影响

虽然 maintenance 不直接改 worldbuilding / chapter / scene 主结构，但它可能通过 correction 影响这些对象的后续使用。

---

## 22. 持久化与事件要求

至少要持久化：

- trigger records
- maintenance artifacts
- maintenance validator results
- adoption decisions
- supersede / invalidate links

### 22.1 最小事件集合

至少包括：

- maintenance_triggered
- maintenance_artifact_emitted
- maintenance_validated
- maintenance_adopted
- maintenance_discarded
- maintenance_invalidated
- maintenance_superseded

---

## 23. 契约测试要求

### 23.1 trigger tests

验证：

- draft / revise 完成后正确触发 hook
- 非创作动作默认不触发

### 23.2 artifact tests

验证：

- 每类 maintenance artifact 字段完整
- source traceability 存在

### 23.3 validator tests

验证：

- continuity conflict 能被检出
- ambiguous extraction 能进入 review 路径

### 23.4 adoption tests

验证：

- maintenance artifact 默认先进入 pending
- accepted 后进入权威 continuity 层

### 23.5 long-run integration tests

验证：

- checkpoint hook 能正确聚合
- scene provisional -> chapter-level continuity 的提升路径成立

---

## 24. 本文冻结的硬骨

本文正式冻结以下 maintenance hook 硬骨：

1. maintenance hook 是正文链路的正式后处理层
2. 默认维护 hook 至少包括：章节摘要、状态更新、伏笔扫描、伏笔回收、时间线记录
3. maintenance 结果默认先进入 artifact / pending adoption 层
4. maintenance validator 是独立校验层
5. scene 级维护结果通常先作为 provisional continuity，再在章级聚合
6. maintenance 失败、漂移和冲突必须显式处理，不能静默覆盖权威层
7. hook 不替代显式维护 intent；二者并存

---

## 25. 本文暂不冻结的内容

以下只定边界，不定最终实现：

1. ~~各 maintenance artifact 的最终 schema~~ ✅ 最小公共字段集合（`hook_name` / `revision_base` / `proposed_change` / `requires_adoption` / `adoption_status` / `risk_class` / `auto_adoption_hint`）由本文和 `../contracts/VS-04-adoption-boundary-contract-pack.md` 共同约束；UI 展示使用 `candidate_set` + `available_actions`，不恢复旧 `adoption_card` payload 作为动作来源；各 hook 私有字段仍通过 `proposed_change.payload` 扩展。
2. scene -> chapter 聚合的具体算法
3. ambiguity threshold 的默认值
4. 哪些低风险维护结果可自动 adoption 的最终策略（ADR-0007 已留 `auto_adoption_hint` 字段位置；策略由 W9 工单与 `32-human-approval-policy.md` §13.1 联合冻结）

---

## 26. 下一步

maintenance hooks 之后，最自然的是：

1. `26-context-assembly-policy.md`

因为对象、连续性、风格、intent、maintenance 都有了，下一步就该把 Router / Executor / LongRunner / Reader 各自到底取什么上下文正式定下来。

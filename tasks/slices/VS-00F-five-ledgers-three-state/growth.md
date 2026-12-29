# VS-00F · 成长、关系与伏笔的阶段审读

[总任务](../VS-00F-five-ledgers-three-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　围绕人物成长与关系、伏笔核作者选择及后文。保留人物专项，独立审读按原条件。


<a id="growth-review-delivery"></a>

## 从已有经历审读人物成长与世界变化（2026-12-27）

**四层落实与验收**　从几章中选一条反复出现的选择、一处关系转折和一条读者期待。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创结合全书方向判断人物变化和剧情进展，允许有意偏离。 | 给出原文、替代解释与具体后果，单次举动不判成长完成。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 按需查 [09C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-experiences)、[09D](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships)、[09J](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-foreshadowing) 和正式原章，重要分歧沿 [23A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question)。 | 无纲也能审读，不以出场次数评分，不把提议的伏笔当作已回收。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给阶段范围、适用方向、实际成稿与已知取舍，未读部分保留未知。 | 旧线未点名仍可发现，作者改向后不再反复建议回到旧路线。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 区分只读审读、要求修订及实际采用，保护明确保留的段落。 | 一处接受建议不改变其他取舍，旧章换版后重查受影响判断。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　选一处保留、一处委托修改。对照实发、引用、建议、修订稿及下一次审读，确认后文接住两项选择，自动检查另验。

**todo，承接 [40 成长与弧光](../../../docs/design/domain/40-character-growth-and-arcs.md) 及 [事实与伏笔资料的后继使用](../VS-00G-fact-inventory-run.md#knowledge-delivery)。** [26 项落地范围与维护原则](#growth-implementation-scope)已定稿。先从阶段书稿选择一条反复出现的选择和一条世界规则或读者期待。主创按需读方向、规划、正式原章、转折与反例，分开计划、已写表现和当前进展，交代证据范围及不同解释。没有大纲也能按真实委托和成稿审读。不增加人物成长打分或强制资料录入。

实窗让作者保留一次有意偏离、另选一处修订。后续成稿和下次审读须保留作者取舍，不将一次表现判成成长完成，不把伏笔稿、传闻或旧版本当回收。自动触发与全要素检查按 [B56](../B56-quality-maintenance-gates.md#automation-delivery) 单独核实，不以前述手动审读代签。

<a id="growth-implementation-scope"></a>

## 人物成长怎样用于续写和阶段审读（2026-12-27）

**作者已确认 26 项落地范围与维护原则，实施 todo。** 沿 [40 成长与人物弧光](../../../docs/design/domain/40-character-growth-and-arcs.md#growth-implementation-scope)、[VS-00M 人物工具分工](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2369)及本任务原有承诺。以 `6e9c5196` 对应的[实际场景与源码对照](../../../docs/design/notes/2026-12-27-character-growth-and-arcs-scope.md#growth-cases)为起点，复用正式原章、当前规划、作者决定、人物选段和已有稿件。本节不调整原有审读范围、阶段安排或其他要素义务。

**2026-12-28 作者确认移出 [08](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#growth-review) 独立执行器候选。** 主动的全书综合审读要留意人物在相似压力下的决定和彼此影响。作者也能只点一个人或一段关系深入审读，无需先做全书复盘。两种场景共用原稿、作者取舍和反例，均不等待 [07](#whole-book-review-hook) 注册。以下实施与验收仍待完成。

1. **先从一个作者问题回读。** 选“张小葵到这里是否已经能独当一面”，从[第 37、46、48 章](../../../docs/design/notes/2026-12-27-character-growth-and-arcs.md#L72-L81)查人物身份、章位、已选原稿、规划和实际选择，区分能商量、先作判断、制止同伴与真正承担后果。此前已有判断，不能每次重写成首次。未见原规划时可从正文归纳。在未查完整范围时不报告全书首次或最近一次。
2. **让反例左右下一稿。** [第 61 章](../VS00D-G-GAP-RECONCILIATION.md#L4538)、[第 62 章](../VS00D-G-GAP-RECONCILIATION.md#L4545)、[第 63 章](../VS00D-G-GAP-RECONCILIATION.md#L4551-L4552)核搭手留空、韩本人答应、最后亲签与试行，分清代签旧稿和正式选择。用[第 63 章三稿及逐次请求](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#growth-review)核作者提醒前能否分清口头应允和亲手落字。对照[第 64 章保簿](../VS00D-G-GAP-RECONCILIATION.md#L4559)及[第 74 章验秤](../VS00D-G-GAP-RECONCILIATION.md#L4628-L4632)，区别本领进步、伤后限制和情愿托付。审读意见应指出具体原段和另一种可能解释。只要续写时，验证主创能用选择、动作或后果写出差异，无须另交固定报告。
3. **验证作者取舍和修订。** 沿前节在真实桌面保留一次有意偏离，另选一处局部修订。对照[许澄试写](../../../docs/design/notes/2026-12-27-character-growth-and-arcs-scope.md#growth-revisions)中的选择余地，核“只在弟弟面前”与全书性格的区别。沿 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)在指定稿和正式生效后分别回读。复核依赖被改段落的结论，保留独立例证、未改好句和作者留白。重开、同书新会话及下次阶段审读核新决定是否沿用。
4. **验收对照。** 核实际原件、真实请求中分别出现的基础上下文和按需查阅、主创采用的依据、作者所见成稿与反馈、实际授权和回执。跨卷须另核上一卷收束与下一卷实际选择，不能用单卷案例代签。现有入口反复漏掉同一问题且无法可靠回查时再核定最小查询缺口。自动判断成长合理性、全要素检查和触发条件沿 [B56](../B56-quality-maintenance-gates.md#automation-delivery)继续，手动审读不能代签。

<a id="suspense-review"></a>

### 主动的全书综合审读如何照应伏笔与悬念（2026-12-28）

**作者确认移除独立执行器 [06](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#suspense-review)，复核效果待验证。** 沿[正常接续](navigation.md#whole-book-navigation)和阶段审读共用全书方向、作者取舍与实际前后稿。先用可读原文，独立留档的伏笔沿 [G6](../VS-00G-fact-inventory-run/G6-suspense.md#foreshadowing-scope)核取材。自动判定仍归 [B56 CP2](../B56-quality-maintenance-gates.md#automation-delivery)，具体时机另审。

1. **先核短悬念。** [第 75–76 章](../VS00D-G-GAP-RECONCILIATION.md#L4639-L4645)先认出井边的人，再看有没有回答今天为何开门。对照初稿和定稿，核主创能否在作者指出之前发现只解释了昨天开门的原因。来客按约回来与旧秤砣原主是否查明分别判断。
2. **再核无人点名的长线。** 沿[第 25 章的威胁](../VS00D-G-GAP-RECONCILIATION.md#L4032)和[第 87–88 章](../VS00D-G-GAP-RECONCILIATION.md#L4724-L4752)，从真实桌面普通续写检查旧承诺如何进入本次取材、建议或人物选择。保留阿婆的保密要求。允许另有充分依据的接续，不能预设两案同源。只在作者追问后才能找回旧线，不能证明主动照应已经生效。
3. **核作者取舍。** 分清部分回应、有意留白、暂缓和停止追踪。重开后尊重最新决定，不反复催促，不把“停止追踪”记成“已回收”。正式确认仍按[已有授权与回执](../../../docs/design/domain/22-continuity-model.md#foreshadowing-response)核实。

<a id="whole-book-review-hook"></a>

### 07 主动的全书综合审读执行器候选（2026-12-28）

**作者确认[有条件保留 07](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#direction-review)，尚未注册或实施。** 主线与创作方向纳入主动的全书综合审读。需要时同读[人物知情与读者揭示](perspective.md#knowledge-review)、[伏笔与悬念](#suspense-review)、[人物成长与关系转折](#growth-implementation-scope)、[跨章节奏与语言](perspective.md#scene-language-review)。已有审读意见可供主创形成[下一章建议](../B92-creative-capability-effectiveness-audit/chapter-use.md#next-chapter-suggestion)。日常主动判断沿[普通续写](navigation.md#whole-book-navigation)进行，不等后台。自动判断方向偏离的产品要求仍归 [B56](../B56-quality-maintenance-gates.md#automation-delivery)。

1. **先看常规续写。** 复用上节的实际书稿与作者委托，核 [G1](../VS-00G-fact-inventory-run.md#knowledge-delivery) 供给、主创补读、作者所见建议及下一稿。用[第 28 章后的取舍](../VS00D-G-GAP-RECONCILIATION.md#L4120)核李秋平的线能否逐步发展，同时保留谷口妇人身份未定。只在作者点名后复述旧决定，仍缺主动发现。
2. **再核独立安排的收益。** 若前台反复遗漏重要发展，比较同一委托下额外阅读哪些旧章、反例或新后果，能否在下一次重要选择前提出有据的写法，减少重述。以[第 70 章的停留](../VS00D-G-GAP-RECONCILIATION.md#L4601-L4604)和作者正式转向作反例，保留有人物价值的日常戏，拒绝用旧计划反复催促。没有新增可用发现就不单独注册。
3. **接入另审。** 有独立调度需要时再设计触发事实、读稿范围、结果交回主创和换版后的复用。按真实桌面中的取材、判断、建议与后继成稿验证。与 [B50](../B50-multi-agent-current-boundary.md#按需的独立复核)的第二视角分别判断，不默认每章调用另一个模型。

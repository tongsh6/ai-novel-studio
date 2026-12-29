# VS-00F · 时间、知情、节奏与语言效果

[总任务](../VS-00F-five-ledgers-three-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　沿同一阶段稿核时间安排、知情与揭示、节奏和语言。给出有出处的建议，作者可保留偏离。


<a id="timeline-reading-review"></a>

## 时间安排对成稿和读者体验的影响（2026-12-27）

承接[已确认的创作定位](../../../docs/design/00-vision-and-engineering-roadmap.md#timeline-authoring-purpose)，按[叙事](../../../docs/design/domain/22-continuity-model.md#time-narration)及[规划](../../../docs/design/domain/22-continuity-model.md#time-plan)两部分定稿取材。具体取得与取用方案见 [B54](../B54-continuity-time-and-state/timeline.md#time-material-delivery) 待审部分。沿[原有长篇审读](../VS-00F-five-ledgers-three-state.md#长篇审读与裁决)与 [B54 的四种对照](../B54-continuity-time-and-state/timeline.md#timeline-authoring-review)共用原稿、作者取舍和真实版本，不另起审读流程。

从作者想保留的一次选择或一份期待开始，先核人物当时能做什么，再核读者何时看到了什么。保持事件本身不变，比较先写后果与先写起因对悬念、理解和情绪的影响。遇到重复叙述，判断第二次是否改变了读者对人的理解。倒推下一场还缺的准备，明确哪些已经写成、哪些尚属计划。只讨论时不改原稿。作者决定改写后，保留未改部分并核下次续写是否沿用。未读完的范围、可能的读法和真实反馈分开报告，不能凭日期一致或计划存在判定完成。

<a id="knowledge-review"></a>

### 综合审读中的人物知情与读者揭示（2026-12-28）

**四层落实与验收**　以“他怎么知道这件事”为起点，对照亲历、转述和读者先知的两章。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创审视消息来源、时间、视角、节奏与声音，解释阅读效果。 | 能指出依据和疑点，保留刻意留白。只讨论不改稿。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 沿 [09F](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-information-gap)、[09E](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-state) 与 [07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 查证，必要时用 [15](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary) 的时间依据。 | 原文够用不强制额外调用，未证转述不当人物亲见。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 按故事时间、叙述位置和人物范围给已见证据与信息缺口。 | 前后章对同一消息的知情程度不同，主创能说明揭示顺序。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 核原稿、修订稿和正式版本，授权只涉及指定处。 | 正文改动后旧判断不冒充新审读，无独立授权不写入资料。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照第 78、79 章的在场问题和三日起算。核原句、后继请求与作者保留或修订后的两章效果，不以报告代读成稿。

**作者确认将 [04](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#knowledge-review) 归入综合审读，待验证。** 沿上节审读入口，作者可以直接问“这句他是怎么知道的”。只讨论时保留原稿，不新增逐章模型调用或交稿拦截。

1. 先对照[第 78、79 章](../VS00D-G-GAP-RECONCILIATION.md#L4668)的原文、初稿与修订稿。核实谁在现场、谁听了转述、读者看到什么。指出初稿“我那日在门口听着”的出处问题，保留修订稿中对三日如何起算的疑问。已有原文足够即可判断，取材及回改分别沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope) 和 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)。
2. 从真实桌面发起审读，核对实际取材、审读意见、作者取舍和后续成稿。用 [B64 当票两稿](../B64-coordinate-aware-memory-consumption.md#knowledge-scope)验证只让读者先看到金额时，弟弟不会提前知道。保留有依据的试探、谎言和误认。缺少来路时说明已查范围，不能补造告知。作者要求修订后再核有无改准、是否保住悬念、是否还要作者重述旧情节。

<a id="scene-language-review"></a>

### 主动的全书综合审读怎样判断跨章节奏与语言（2026-12-28）

**作者确认移出独立执行器 [09](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#scene-review)，效果待验证。** 沿[普通续写与阶段审读](navigation.md#whole-book-navigation)对照相邻章节及更早的同类场景。作者没有先指出重复时，主创也要留意读者刚读过什么、这次重提改变了什么、不同人物的对白是否仍能听出各自的处境。具体稿件的自审与专项审读归 [AU11](../AU11-creative-partner-conversational-voice/story-review.md#scene-language-review)。

- 先读[第 83 章](../VS00D-G-GAP-RECONCILIATION.md#L4692)两人核对半页纸的作用，再对照[第 88 章结尾](../VS00D-G-GAP-RECONCILIATION.md#L4746)与[第 89 章前两稿](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#scene-review)。分清澄清证据、改变决定与复述旧线索，指出该保留的对话及可压缩的部分。同一意象可以有新的作用，不能仅按词频判定重复。
- 在真实桌面核普通接续、作者要求多停留一场、作者要求加快节奏三种情形。对照实际取材、作者反馈和下一稿，核主创能否保住有效段落、把判断落实到成稿且不反复催促。自动评价的收益与误报沿 [B56](../B56-quality-maintenance-gates.md#automation-delivery)另验，不依赖 07 注册。

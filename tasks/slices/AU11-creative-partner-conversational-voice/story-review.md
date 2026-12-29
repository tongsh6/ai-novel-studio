# AU11 · 专项审读、时间分析与查证

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="scene-language-review"></a>

### 当稿自审与场景、语言专项审读（2026-12-28）

**四层落实与验收**　作者分别问“这句像他吗”“过了多久”“这处根据哪一稿”。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创按实际需要审读，给有据的判断与可选写法。 | 只分析时不交修订稿，保留作者有意的节奏和偏离。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [15](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary) 沿[时间推算](../B54-continuity-time-and-state/timeline.md)，[16](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary) 沿[来源追查](../B67-revision-aware-ledger-maintenance/trace.md)。专项审读和交前 [自检](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions) 各自取证。 | 已有原文足够时直接回答，独立比较和反查只按原条件评估。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-author-request-messages.md#templates) | 给当次指定稿、时间参照、旧版依据和未读范围。 | 能区分当前事实、过去登记和无法考证处，参考不改变目标。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 按用途核读取资格，分析本身不获得改稿权。 | 委托升级到修订时重新核对版本和范围，不暗改正式章。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照只读分析、给建议和随后要求修订。回查原句、判断依据及真实变更，检验作者保留疑点后仍可接着写。

**作者确认移出独立执行器 [09](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#scene-review)，效果待验证。** 交稿前，主创结合当前委托和实际稿件，从读者角度核场景效果、人物口吻与措辞。只要稿时，把判断落实在稿里。作者也可单独指定一段、一场或一组对白，要求分析、比较或修改。只问读感时指出具体原句和理由，不改原稿。

1. 先用[第 70 章母子重逢](../VS00D-G-GAP-RECONCILIATION.md#L4599-L4604)对照初稿、反馈与实际修订。核主创能否发现吃用账抢走重逢的分量，保住孩子攥袖口的动作和孩子自己的说话方式。用[第 83 章](../VS00D-G-GAP-RECONCILIATION.md#L4692)验证前一次局部反馈不会变成全书禁令，长期取舍沿 [G5](../VS-00G-fact-inventory-run/G5.md#writing-requirements-delivery)核实。
2. 在真实桌面分别核直接交稿、指定范围只读审读与作者要求修改后的交付。按原委托、实际请求、所指版本和后继稿核查效果。原有直接交付和内部试写沿用现状作对照。按 [B56 已定方案 C](../B56-quality-maintenance-gates.md#pre-delivery-self-review)，每章交稿前核同一主创是否收到完整待交稿、交回可核对的逐项结果、复核最后改动并按同版交付。按[最多两轮、第二轮按需](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#revision-budget)验证无须修改时直接交、一次解决时停改和最后改动复核。到限后沿[已定处置](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#after-limit)核交稿、稿外说明、提问与暂停。跨章问题沿 [VS-00F](../VS-00F-five-ledgers-three-state/perspective.md#scene-language-review)，确需第二视角时沿 [B50](../B50-multi-agent-current-boundary.md#按需的独立复核)比较收益。

<a id="story-analysis-review"></a>

### AU11-4 · 故事分析与创作统筹（2026-12-28，第四组按方案 C 定稿）

**作者确认 15 对应的[故事时间持续管理定位](../../../docs/design/domain/22-continuity-model.md#story-time-management)采用方案 C。** [50 项资料及维护原则](../../../docs/design/domain/22-continuity-model.md#timeline-implementation-scope)已整体定稿。沿 [B54](../B54-continuity-time-and-state/timeline.md#time-material-delivery)核定实际供给。作者确认[15 方案 C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary)，应用承担日常管理、内部推算与当前时间供给。独立比较和假设推演仅保留为有条件的候选，现行工具未切换。[主创按需明确整理时间关系](../B54-continuity-time-and-state/capture.md#time-relation-capture)已定。作者另确认[第三组独立前台整理工具](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-tool)，[最小输入原则](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-input)按方案 C 定稿，[3 类 13 种关系](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-scope)已定，[指令、参数、动态选择和回执](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-instructions)整体定稿。[三项时间关系纠正职责](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-correction-scope)已按方案 C 确认。[逐项指令、动态选择与反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-correction-instructions)已整体定稿，随 [B54](../B54-continuity-time-and-state/corrections.md#time-correction-instructions) 核实际声明、回执和下次取用，不改原有交付职责。[16 已定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary)，随 25 核稿件来历及历史取材，独立反查仅作条件候选。 [原分组与本次建议](../../../docs/design/notes/2026-12-27-story-analysis-and-coordination.md)从同一场戏核时间、当时处境、人物所知、稿件依据和主线后果。不预设独立工具数量。下列步骤不改变百章观察、同稿修订的已定职责或原有验收范围。

1. 先沿 [B54 的五次调用与便条对照](../B54-continuity-time-and-state/timeline.md#time-tool-consumption-review)核时间。作者只问“读到这张便条时该说哪天赴约”，再自然委托续写。看应用能否恢复正确参照与来源、保留计划和已发生的区别。用已交稿未入书、跨页原段、修改时间后重开和模糊时长作为反例。以实际写对和是否仍须作者代算判断，不能以调用工具作验收。 沿 [B54 §8.6](../B54-continuity-time-and-state/timeline.md#time-tool-migration)核迁移。替代路径通过后，才按同一契约核实实发声明、合法入口、重查指引和历史观察回读，避免一边移除工具一边仍要求模型调用它。
2. 沿[同一稿的修订与交付](local-revision.md#revision-delivery)和 [B67 按需追查](../B67-revision-aware-ledger-maintenance/revision.md#impact-executor-audit)分别查给定稿的历史依据、给定旧版被哪些稿引用。先验证 25 和原读口能提供多少。把沿用底稿材料、这次选用、实际影响、正式采用分别取证。已知对象可查时不增加必经调用，独立反查必要时再核 16。 沿[第 66、84、94、100 章的取材对照](../B67-revision-aware-ledger-maintenance/trace.md#source-trace-100)，先核模型能否查到指定稿的真实来源，历史材料不能直接作为本次取材。再核从旧版查引用时，现有应用反馈能否避免作者逐稿寻找。按[16 方案 C 定稿](../../../docs/design/notes/2026-12-27-story-analysis-and-coordination.md#source-trace-review)对照误选对象、版本、额外操作和实际修订建议。不新增独立前台 16。
3. 用[第 79 章的自然委托](../VS00D-G-GAP-RECONCILIATION.md#L4668-L4671)核能否接上归家、保留约定接收人、推动主线。按 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope)核时点与知情，按 [VS-00F](../VS-00F-five-ledgers-three-state.md#长篇审读与裁决)核叙事结果及作者改口。真实工作台从委托、取材、实际请求、交付、作者反馈到再次续写。按 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)区分未发、发了未用、误用和写对。未定自动执行沿 [B56](../B56-quality-maintenance-gates.md#automation-delivery) 与 [B105](../B105-authoring-hooks.md#hook-start) 的原边界。

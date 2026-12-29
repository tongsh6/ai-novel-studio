# B56：建立/规划/维护期质量门与读模型

- 状态：**deferred（按阶段真实消费者拆 slice，不并入 B39 CP1）**。
- 登记日期：2026-10-27；来源：`worldrule_conflict`、`timeline_and_state`、`foreshadowing`、`serialization_retention` 在质量门实现对照中仍为仅设计/无运行钩子。
- 上游：`docs/design/quality/31-novel-quality-gates.md` §6.1/6.3/6.4/6.10/6.12、[B54](B54-continuity-time-and-state.md)、[B39](B39-evidence-seeking-authoring.md)、I10。

## 按作者问题拆开质量检查

<a id="future-authoring-automation"></a>

**2026-12-26 · 作者明确以下七项能力以后仍需建设。** 本次确认需求，具体工具形态、触发时机、执行成本、检查未通过时的处理和实施顺序待设计。保留原任务和当前排期。不能将“本轮不设专用工具”理解为取消需求。

| 后续能力 | 对应职责和已有入口 |
|---|---|
| 自动评价小说质量 | B56 结合实际作品、阶段目标和读者体验评价。保留自动评价要求，复用[当稿与专项审读](AU11-creative-partner-conversational-voice.md#scene-language-review)和[跨章综合审读](VS-00F-five-ledgers-three-state.md#scene-language-review)的场景，单次自审不能代签自动评价。 |
| 自动判定伏笔是否回收 | B56 与 [VS-00F](VS-00F-five-ledgers-three-state.md#长篇审读与裁决) 对照原承诺、后文回应和有意留白。 |
| 自动判断人物成长是否合理 | [VS-00F](VS-00F-five-ledgers-three-state.md#growth-implementation-scope) 在主动的全书综合审读中对照人物处境、选择、关系变化和前后后果。保留人物专项审读，移出独立执行器 08 不取消自动判断要求。 |
| 自动生成下一章任务 | 沿 [B92 章级创作](B92-creative-capability-effectiveness-audit.md#next-chapter-suggestion) 由主创在正常接续时根据全书方向与实际成稿自动形成可修改、可舍弃的建议。生成任务不自动授权执行、续写或定稿，连续起草另见 [B52](B52-longrun-batch-draft.md#逐章交稿与恢复)。 |
| 自动判断故事是否偏离方向 | [VS-00F 主动的全书综合审读](VS-00F-five-ledgers-three-state.md#whole-book-review-hook)对照作者最新意图、规划和正文，允许作者认可新的走向。07 仅有条件保留，自动判定的要求仍在。 |
| 自动管理全书时间线 | [B54](B54-continuity-time-and-state.md) 与 [B64](B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) 承接时间、时点与适用范围，保留不确定性和出处。 |
| 每章强制检查所有创作要素 | [主创交稿前自检方案 C](#pre-delivery-self-review)已确认。按 [B92 所列 37 项](B92-creative-capability-effectiveness-audit.md#L38-L50)核对同版结果，区分已核、无关、缺证和问题。允许有据地说明某项无关，未查范围不能算作无关或缺证。未核完或仍有冲突时按[到限后的处置](#pre-delivery-self-review)办理。 |

全面质量门仍 deferred。已采纳规则冲突用 VS-00G/Q1C 的有效规则与原文，两处时间矛盾用 B54/B64，伏笔与连载节奏用 VS-00F 的设计及进度。主 Agent 给出对应章段和证据范围，作者可接受偏离或指示局部修订。切实发生的冲突、被误报的有意转折及采纳后正文分别核对。是否需要机械阻断应由实际权限或数据不变量决定，文学判断只形成建议。

## 1. 范围与拆分原则

四个质量门不能靠一个“质量门大全”任务假装闭环，应按阶段和读模型拆开：

| 质量门 | 前置读模型与消费者 | 启动边界 |
|---|---|---|
| `worldrule_conflict` | 已确认 worldrule、候选与冲突证据 | 建立期设定/规则维护；高置信硬冲突可 BLOCK，低置信 WARN，大影响 CONFIRM |
| `foreshadowing` | 伏笔生命周期、预期与正文证据 | 规划期伏笔维护；不拿关键词当埋设/回收判定，语义判断与作者裁决分开 |
| `timeline_and_state` | 故事时间、时点状态与版本 | 维护期；依赖 B54 的读模型裁决，不先建 timeline schema |
| `serialization_retention` | 章节群结构、读者承诺与题材契约 | 建立/规划期；需要真实留存参照，不用形式指标冒充网文留存 |

各门可先冻结独立读模型，再实现运行钩子。模型可以查证和提出冲突，系统提供确定性边界与证据，作者处理语义裁决。

## 2. 开工七问

1. **Contract**：31 的各门 action、ADOPTION_REVIEW/CONFIRM/BLOCK/WARN、真实作品事实与 VS-00E finding/adoption。各门先明确输入和阶段，不统一塞入 prose 产出期评估。
2. **Invariant**：事实有来源与版本；缺失不伪造；高置信硬冲突才阻断；语义冲突进入审阅/作者裁决；不静默改写 canon 或正文；文学收益由 I10 独立评估。
3. **Boundary**：按门复用 application 读模型/maintenance/quality、domain 纯规则、persistence 当前事实、web/frontend 现有审阅/裁决；不以新增表为默认，不新建统一 evaluator。
4. **Consumer**：建立/规划/维护期作者与编辑、规划/修订/审读工作流和 why。
5. **Proof**：每门都有真实输入、运行钩子、可解释 finding/action 和作者处置；负例冲突与缺失可区分；真实页面验收和必要实模语义复核。
6. **Acceptance Driver**：外部驱动真实工作台产生相应事实冲突，审阅并处置；产品验收感知逻辑 **no**。
7. **Exploration**：规则/伏笔/时间/留存事实均可从通用探索读取并引用，不把四门的读模型只塞固定 packet。

## 3. 预计 Checkpoint（按门分别立项）

| CP | 范围 | 状态 |
|---|---|---|
| CP0 | 每门冻结读模型、触发阶段、冲突类型与 action；先证明真实消费者，不默认四表 | deferred |
| CP1 | `worldrule_conflict` 建立期最小闭环：已确认规则→候选→冲突检测→作者处置 | deferred |
| CP2 | `foreshadowing` 规划期最小闭环：生命周期/预期→正文证据→语义复核与作者裁决 | deferred |
| CP3 | `timeline_and_state` 维护期闭环：依赖 B54 的时间/状态读模型→冲突与依据→审阅，不先建 schema | deferred |
| CP4 | `serialization_retention` 建立/规划期闭环：章节群结构/题材承诺→可解释风险→作者处置；不以形式指标冒充留存 | deferred |

每个 CP 只有在对应真实消费者与读模型成立时才启动，不能为了凑四个 CP 改任务名。

## 4. 非目标

- 不把四门塞进 B39 CP1 或 prose 产出期 evaluator，不新建统一“质量门平台”。
- 不用关键词、句长/对白数等形式代理替代世界规则、伏笔、时间或留存语义。
- 不以脚本 finding 或 stub 通过代替真实模型语义判断与 I10 人工盲评。
- 不把 finding 直接写成自动修改正文/设定，作者主权不变。
- 不提前实现 timeline_event/state_snapshot；B54 先决定读模型。

## 5. 验证与恢复

- 每门都有真实运行钩子和作者可见证据，不是只在目录里存在。
- 冲突与缺失/不确定分别呈现；可重放来源、版本与处置，replay 不调 provider。
- 恢复时先读 31、B54、VS-00E 和 I10；若某门仍无真实消费者，保持 deferred，不为完成率提前实现。

<a id="automation-delivery"></a>

## 七项长期能力怎样接入现有阶段（2026-12-27）

[Hook 首期定稿](../../docs/design/domain/25-maintenance-hooks.md#hook-refactor)由 [B105](B105-authoring-hooks.md#hook-start)承接现有执行器迁移。新增自动化接入前须分别说明真实触发时机、执行者、依据、结果给谁及检查未完成的后果。既有七项需求和各自的启动条件保持，机制可用不等于已允许自动执行或拦截交稿。

**deferred，按下表各自条件复核。** 保留[作者已确认的七项需求](#future-authoring-automation)。百章复盘和相应真实消费者形成时核对触发条件，满足后在原任务明确可推进步骤并更新 NEXT。下列为接入与验证方案，逐章检查的职责、执行保障、自主修订上限、到限后的处置及[独立结果提交入口](#review-return-choice)均已确认。其他自动化的触发与代价仍待作者决定。原 CP0–CP4 与各业务任务的独立义务保留。

| 触发条件与业务来源 | 自动化部分的下一步与验收 |
|---|---|
| VS-00F 出现同一阶段的实际审读和作者反馈 | 质量评价引用有效场景及具体段落。成长判断同时给出前后选择与反例。方向偏离对照有效作者取舍。三项分别核实可解释性和作者保留有意偏离后的下次结果 |
| VS-00G 可读一条伏笔和前后正文，[VS-00F 主动的全书综合审读](VS-00F-five-ledgers-three-state.md#suspense-review)有实际回应判断 | 作者已确认移出 06 独立执行器候选。CP2 仍核自动判定，区分未回应、部分兑现、完整回收及有意留白。留档和停止追踪均不能代替回收证据 |
| [B92](B92-creative-capability-effectiveness-audit.md#next-chapter-suggestion) 出现跨章接续的实际委托和可用章目标 | 10 已移出独立执行器候选，仍验主创自动生成下一章任务。核它沿用了实际决定和未了事项，没有自动授权起稿或写入 |
| B54、B64 能区分先后和时点，B67 可查原文变化 | 以 CP3 核全书时间线随回改重算的范围，保留来源和未定区间，不将推测当日期 |
| 能按 B92 要素逐项说明章级证据及未覆盖区间 | 沿[主创交稿前自检](#pre-delivery-self-review)核同版覆盖和修订后的复核，保留尚未完成的范围。 |

<a id="pre-delivery-self-review"></a>

## 每章全要素检查归主创交稿前自检（2026-12-29）

**四层落实与验收**　主创交出章稿前做全要素检查，另保留按原条件启动的长期能力。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 由同一主创判断文学效果和实际疏漏，尊重有意偏离。 | 没必要不重写，最多两轮自主修订，不能为用满轮次改坏已达标的稿。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 随[交稿操作](AU11-creative-partner-conversational-voice/check-and-deliver.md)用 [自检](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions) 交判断和依据，不让独立后台代签。 | 可只补漏项或错引。返回检查结果本身不交稿、不发题、不改正式作品。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 对照实际合并全文、分段接点、作者约束与可用出处，更新受影响判断。 | 缺页不能报完整。两处同类错误只修一处时，另一处不会被旧判断掩盖。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 应用核 E01–E37 覆盖、同版及最后复核，累计修订次数随恢复保留。 | 到限按实际影响交稿、稿外说明、只问保留选择或暂停受影响部分，不绕限。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　用第 96 章两处错误和有意留白对照，核主创实际读稿、复核和交付原件。七项长期能力逐项保留触发条件，CP3 仍依赖[时间与状态](B54-continuity-time-and-state/timeline.md)。

**已确认[方案 C](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#execution-choice)，本节随 [AU11-4 同版交付](AU11-creative-partner-conversational-voice.md#handoff-integration) 验证，尚未实施。B56 的 CP3 仍依赖 B54，交前自检按 AU11 的场景推进。** 沿[移除独立 Hook 11 的裁决](../../docs/design/notes/2026-12-27-hook-executor-candidates.md#element-check)，应用把合并修改后的实际待交章稿送入同一主创的后继请求，核完整原文覆盖、E01–E37 逐项结论和依据。主创在委托内修正疏漏，改后复核变化及受影响范围。应用核实交付版与已核版一致，保护手改、范围、材料资格及真实回执。专项审读、07 综合审读和事后整理不能代替逐章自检。作者无需逐项填表，检查覆盖不保证文学判断都正确。

**[自主修订上限已定](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#revision-budget)。** 同一委托下同一拟交章稿最多自主修订两轮，第二轮按需执行。首次检查无须改就不改，第一轮集中纠正。只有复核后仍有明确遗漏或新问题，且有依据、能在授权内改准时才用第二轮。最后改动仍需复核，复核不产生第三轮。作者读后提出的新修改要求按新委托处理。

**2026-12-29 作者确认[达到两轮上限后的处置](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#after-limit)。** 停止自主改写，仍复核最后改动。符合委托或有意留白的稿件正常交付，非阻断疑点必要时在稿外说明。只有作者保留且影响下一步的选择才问。明确违反要求时不把问题稿报成已完成，先核允许使用的合格已检版本。缺页、换版或中断按权限恢复必要检查。没有合格版本就说明完成程度与未解决的问题，只停受影响部分。原有授权及正式回执要求不变。

1. 沿[百章内部稿样本](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#evidence)核实际版本。以第 40 章的原样交付核同文，以第 66、67 章的占位内容被替换和第 34 章末页未回读为反例。分别检查原文是否实际进入后继请求、各要素有无可核对结果、改后的影响是否复核、最终交付版是否一致。仅回读过旧版、只见部分原文或只报“已检查”，均不算完成。
2. 沿[第 96 章](VS00D-G-GAP-RECONCILIATION.md#L4806-L4812)核材料已送达却仍误用时，能否在作者再次指出之前发现并修正。沿[第 70 章](VS00D-G-GAP-RECONCILIATION.md#L4599-L4604)保护安静的重逢。检查覆盖不强迫情节、打斗或人物登场，局部委托不扩大改动授权。
3. 设计定稿后，从真实桌面对照普通续写、作者指定范围修改和作者读后改向。分别核同源请求、逐项依据、实际修改、停止原因、交付原件及作者反馈。验证减少返工、未损伤应保留的段落，未擅自入书。单纯调用次数、内部稿数量或质量评分不能代签。
4. 对照零轮、一轮解决、首轮引入新错后再修和到限仍有问题。用[内部稿样本](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#revision-budget)核多处合改、同文重交、补正失败和恢复。核实际版本变化、继续修订的依据及最后复核，不能把一次多处修改算成多轮，也不能靠换引用或技术重试重新获得两轮。保留作者指定的底稿、手改和未完成事项。
5. 2026-12-29 [四层复核](../../docs/design/notes/2026-12-29-authoring-interaction-review.md#gaps)。随 [AU11](AU11-creative-partner-conversational-voice.md#four-layer-handoff) 对照 17、18A–D 直接交稿、最后一步改稿与原样交出内部稿。局部修改资格、完整待交原文进入同一主创的后继请求、实际检查依据、可以改动的范围和作者可读原件各自取证。重点核严格选区、只交追加部分、正式章差异稿、多场和未发送手改。检查不扩大改稿或阅读权限。核[第 30 章重复写错时长](../../docs/design/notes/2026-12-29-authoring-interaction-review.md#case)与无须强行推进剧情的反例。检查结果的表达已定。覆盖复用已确认，[直接交稿的接入](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prose-tool-scope)按方案 C 确认，未启动实施。
6. 到限后用同一委托分别验证正常交付、有意留白、局部疑点仅在稿外说明、必须亲选才提问、明确事实仍写错、缺证中断及无合格版本时的反馈。沿[第 77 章](B92-creative-capability-effectiveness-audit.md#revision-comparison-audit)核早一版也漏改时不替换指定稿，沿[第 96 章](VS00D-G-GAP-RECONCILIATION.md#L4806-L4812)核作者已明确的事实不再追问。核实稿件、真实请求、作者所见和回执，验证恢复或补查没有产生第三轮自主改写。

<a id="review-return-choice"></a>

### 交前自检结果由第五组独立主创工具接收（2026-12-29 作者确认方案 C）

**现状。** 主检出 `e24314b7`。[第 66、67、96 章的实际请求](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-cases)说明，原底稿回读和最终交付可能不是同一版。第 96 章第二稿有 22 项修改，其中两处仍写成补过秤。交付时已有回执，作者再次指出后才查到该新稿的完整原文。原指令、入口及真实确认结果保持原状。

**作者确认[方案 C](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-options)。** 同一主创在实际待交章稿的自检中，通过 Application 按需提供的第五组独立工具交回该版判断及依据。允许如实指出尚未解决的问题。工具不能改字、交稿、发题或入书，不借用后台 `submit_review`。代价是多一种调用及后继衔接，须验证能否减少漏改、错误交付和作者重复纠正。

**沿现有任务落实。** B56 负责同版检查、逐项覆盖与复核判据，工具接入归 [AU11-4](AU11-creative-partner-conversational-voice.md#chapter-self-check-delivery)。共同对照[全部要素](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-elements)、[合写依据的示例](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-example)及[实发、同版与恢复](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-proof)。先核漏项、无关、缺证、已知问题、换稿及检查后再改字时的可观察后果。依据原则、声明与回执已定，覆盖复用已确认，直接交稿接入同日确认。实施和桌面验收未启动，其他自动化保持原条件。

**2026-12-29 · [最小输入](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#minimal-input)方案 C 经作者确认。** 每条显式列要素和依据，结论键直接承载判断，仅缺证、问题再报影响。用同一短章的 18 条判断核 E01–E37，比较三种表达，保留缺证与漏项、同一冲突涉及四项、同一要素有两处问题及同版补报的反例。文档中的完整示例能核到全部 37 项，故意漏 E25 后仍符合参数形状。应用还要按真实待核范围核覆盖，不能靠字段齐全或主创自报通过。沿 [AU11-4](AU11-creative-partner-conversational-voice.md#chapter-self-check-delivery)核对，未实施或实窗验收。

**[自检依据的供给、选择与核对](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-refs)按方案 C 定稿。** 复用同一批原稿和回执。核《船票》全稿判断与局部冲突能否分别定位，第 96 章两处是否都对上本稿、作者当时已经给出的纠正和前章出处。资料更新后保留原判断的历史，能追到受影响的地方。原文出现次数、短引用有效、主创判断正确和最终成稿改准分别举证。

**[工具指令与反馈](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#self-check-replies)整体定稿。** 核对已收判断与仍未解决的事。实际各项齐备不代表问题解决，判断需改不扩大权限，第二轮后仍报问题不触发第三轮。真实作者已知的事实不再追问，整稿阅读缺口与外部依据缺口分别核实。

**[分段覆盖与复用方案](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-coverage)按方案 C 定稿。** 基线 `e24314b7`，仅对照原请求及文档。47 次运行中有 80 组超过单页的同源读稿，121 页均为 `partial`。39 组覆盖齐全，4 组虽有末页仍有前文缺口，37 组未见末页。含按需局部查阅，不作漏审率。沿第 25、29、34 章、《空椅子》的不同稿件及[《船票》18 条判断](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#coverage-ticket)核接缝、跨稿混页、旧判断适用范围和未解问题逐处复核。不能以章内编号齐全或同页同号代替成稿核实。实际超窗接续与同版交付仍未验。

**[交付衔接方案 C 已整体定稿](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)。** 由 [AU11-4](AU11-creative-partner-conversational-voice.md#chapter-self-check-delivery) 负责五项工具、原件与会话提交接线。本任务核主创见到的实际成稿与作者从原交付按同一底本还原的效果是否一致。分别核第 40 章原样转交、第 96 章最后两处修改、追加稿只接一次、同稿题文与多场完整性、分段预览、第二轮后仍错和检查后作者改意。成功只改授权范围，缺证或结果未知不得直接重交。 对照 [18A 原追加稿与末尾自修](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#append-handoff-join)核正文前缀、两个接点、只追加一次、缺末页与缺前文的不同后果。 对照 [18B 逐项差异与自修](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#revise-handoff-receipts)核未改项、两处问题、选区内外和最终交付。原声明执行成功不能证明每项有变化，变化也不证明符合作者要求。 按 [18C 适配设计](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#rewrite-handoff-limits)核先读全所选底稿、改后重新审读实际整章、全局问题与局部修正分流和自修到限。 参见[18D 待交分段自修](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-handoff-repair)。核说话人和停顿、剩余轮次与授权。交付版须与实际审过的预览一致，正式采用时仍按原版重新计算核准。

**2026-12-30 联验。** 五项适配均已定稿。[整体复核](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-observations)的第 62 章核对补正合法和原委托达成的差别。第 96 章对照只改准一处与两处都改准，再验作者改意后不拿旧取舍压回新稿。以原委托、真实供给、最终文本和作者读回核复用效果，不按判断条数或返工次数单独签收。 [17 首次交付前沿 18C 整体自修](AU11-creative-partner-conversational-voice.md#new-prose-rewrite)权限已确认。对照一处视角错误与整篇越界，核空场的实际前后衔接、第二轮后全章复核、指定原句和已解决问题是否保住。

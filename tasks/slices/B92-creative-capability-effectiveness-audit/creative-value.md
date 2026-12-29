# B92 · 创作效果、取材与多稿修改

[总任务](../B92-creative-capability-effectiveness-audit.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="authoring-value-cases"></a>

## 26. 资料和工具对实际成稿的作用（2026-12-27）

**设计复核已记录，运行效果待核。** 作者已确认[创作效果原则](../../../docs/design/00-vision-and-engineering-roadmap.md#authoring-value)。按本任务 §4 的证据层级复核[七份资料、七组工具及后台整理](../../../docs/design/notes/2026-12-27-authoring-value-review.md)。本次证据限于主检出 `ee422023`、在审设计和当时留下的实际观察，未新跑模型或桌面。复用 §25 已验的局部修订与后继取材，不重开旧验收。建议的接口取舍尚未逐项批准，不能据此撤销原交付义务或启动应用修改。

**百章观察收口后，随 [VS-00G G1](../VS-00G-fact-inventory-run.md#knowledge-delivery) 和 [AU11](../AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) 共用作者旅程做下列核对。** 先以原记录定位，不重造历史环境。顺序取决于影响及实际证据，既有严重阻断与数据保护仍按原规则处理。本节负责跨场景的必要性归因，业务改动与执行状态沿[原任务分工](../../2026-10-27-design-to-execution-reconciliation.md#authoring-design-delivery)维护。

| 切入点 | 首个动作与责任 | 预期及反例 |
|---|---|---|
| [第 69 章只改印记](../VS00D-G-GAP-RECONCILIATION.md#L4593)、[第 70 章局部修订](../VS00D-G-GAP-RECONCILIATION.md#L4603) | 沿 AU11-4 的 17、18、25 与 B71 对照相邻回合的作者原话、指定稿、实际读回、同版资格、可选模式、实际调用、版本关系和正文差异。区分当时只有新建、未重读、窗口丢失或有可用修订却未选，保留未知。与 [BUG-017](../VS00D-G-GAP-RECONCILIATION.md#bug-017) 等原记录查重，不先断言同因 | 只改所指，保留其他场景和手改。答复能准确说明原稿、变化及未完成项。只提供新建时仍须有取得原稿的合法路径。不能用新稿内容相似代签沿稿修订 |
| [第 47 章旧事实](../VS00D-G-GAP-RECONCILIATION.md#L4461)、[第 69 章视角](../VS00D-G-GAP-RECONCILIATION.md#L4594)和[第 70 章旧人回场](../VS00D-G-GAP-RECONCILIATION.md#L4601) | B42 沿同一请求链核方向、依据发现、原句、真实供应、使用与成稿。B54、B64、B67 分别核时点、知情和失效。先证明一个跨来源结果能否少让作者补旧事实，再决定独立结构或查询 | 主创自主选人，有理由、有人情味，又能接住之前的居所和时长。区分亲见与猜测，不能把作者给出答案的修正算成自主能力 |
| [第 39 章局部意见](../../../docs/design/notes/2026-12-26-tool-instructions.md#L24)、[规则分项](../VS-00G-fact-inventory-run/G4.md#worldbuilding-delivery) | AU11 与 VS-00G 分别查当前稿与持续决定的分界、同句多目标效果、原条文和同版分项的消费者。先用原件和现有结构满足委托，再比较额外操作产生的收益与失败代价 | 局部意见不跨稿生效。作者把每次改为首次后，旧累计不再可用，改对一次后不再请作者重述。没有独立价值时不增加通用标注负担 |

**拿什么作结论。** 同源记录由 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、[B71](../B71-provider-message-fidelity/wire.md#instruction-wire)共用。分别列应用能否提供、模型有无使用、作者是否额外返工和成稿是否值得保留。只有个别失败时保留反例与替代解释。确需改变已定契约时，先回该设计说明保留的能力和影响，获得相应裁决。未获实现授权、缺少必要证据或无法做真实桌面复核时如实保留，按现有流程跟进。

**同一作者的连续改稿。** 随 [AU11-4](../AU11-creative-partner-conversational-voice/check-and-deliver.md#handoff-integration) 核[原请求对照](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-observations)。第 44 章看作者是否还得拼题文。第 62 章看局改失败后是否仍选原稿、补正后有无误交。第 96 章看主创能否在作者重述之前改准两处。再看接受新方向后下一章是否接住，保留作者主动改变主意与被迫返工的区别。共用真实现场，不另开一套全书实验。

<a id="hook-evidence"></a>

### 26.1 同一杆秤，整理后能否在续写时找回（2026-12-27）

**实际观察。** [首期 Hook 机制](../../../docs/design/domain/25-maintenance-hooks.md#hook-refactor)已定稿，额外查证的收益复核见[下一节](#hook-delivery)。基线 `8eed6e89`，只读核对《天龙八部神游记》正式 1–76 章时的开发库、工具回执、已有交付和本机请求日志。第 77 章只对照前三份交稿。关联[阶段复盘](../VS00D-G-GAP-RECONCILIATION.md#L4648)和[职责复核](../../../docs/design/notes/2026-12-27-authoring-value-review.md#hook-role-review)，未新跑桌面或模型。

- **已经整理。** 同书 `work_review_findings` 中 69 章有 1,550 条后台人物选段，其中第 17 章 50 条。按 `source_observation` 回查 12 月 25 日的 `review_my26xv1a_3`，原页与保存选段均含“半袋谷种已经换了秤”。同书截至 12 月 27 日 19:20 的会话工具回执中，`read_archive` 查 `character_passages` 共 5 次，均未返回第 17 章。这只描述该入口，不计人物页、直接读章或其他取材，也不以选段数推算利用率。
- **同一出处有找回和漏掉两种结果。** [第 74 章](../VS00D-G-GAP-RECONCILIATION.md#L4630)作者提醒后，`run_my5mois0_5og` 搜“买秤”只命中第 17 章，后继请求有换秤原句。第 77 章首稿和第一次返修（`run_my5q0bc9_17z`、`run_my5qfv5x_2d2`）共 10＋9 次实际请求均未见“谷种”。返修时作者已说明两人在三十里集买秤。该轮搜“三十里集”返回 10 章、状态为部分命中，未含第 17 章。对当时 76 章索引按[现行排序](../../../apps/novel_persistence/lib/novel_persistence/prose_search_repo.ex#L301)只读复核，第 17 章排在 20 个命中的第 18 位，[现行工具](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1147)最多取 10 章，未提供续页。首稿写祖传、赎秤，第二稿写试后递还。不能把明确纠正未落实全归因于检索。
- **有提示后找回。** 作者给出第 17 章及零钱、半袋谷种后，`run_my5r7dsm_3` 读了第 17 章，后继实际请求的工具消息出现换秤原句，第三稿写出付款。只证明这次写回了付款，不能算主创自主发现，也未证明全文正确。

<a id="hook-delivery"></a>

### 26.2 Hook 在创作全程怎样发挥作用（2026-12-27）

**职责边界。** [B105](../B105-authoring-hooks.md#hook-start)负责执行器注册、调度和存量迁移。本节沿用 §26 的场景复核职责，专门查证在已有工具之上主动触发能否改善成稿。百章观察和候选顺序保持。

**补核第 77 章。** 以 `a6c86115` 对照[完整回合](../VS00D-G-GAP-RECONCILIATION.md#L4657)。复查 `run_my5qfv5x_2d2` 的 9 次物理请求，9 次都有作者说的“三十里集买秤”。检索后的 8 次都带有 `partial`、已返回 10 章、`more_chapters=true` 及空的 `next_offset`。应用已提示范围未完，不能从标记推知第 17 章的交易。后来实际读到第 17 章，第三稿写了付款却仍夹有虚构借秤对话。经后续修订才正式写准。分别保留材料发现、事实理解及修订底稿回退的证据。

**对照原则。** 先用已定的[正文续查](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)和[经历查阅](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-experiences)核正常求证。单独再提醒一次“结果未完”已有重复风险。若提出补查，先说明执行器能多获得什么有效依据、怎样限定范围，比较作者代查、误引和干扰。若提出独立判断，沿 [B50](../B50-multi-agent-current-boundary.md#按需的独立复核)比较额外发现与误报。主创没查到本身不能证明再调一次模型会更好。

1. **先核同一杆秤。** 百章观察后，随 [AU11 阅读与修订](../AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery)和 [G3 人物经历](../VS-00G-fact-inventory-run/G3.md#experience-implementation-scope)，用“秤的来路不对，其他地方保留”作为复核场景。先核正常检索、续页和已整理经历能否定位原章，待有具体触发方案获准后再比较额外收益。保留第 74 章换检索词就找得到的反例。
2. **对照实际结果。** [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 核应用主动给出的材料与主创自己查回的材料分别进入哪次真实请求。[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核主创如何取用、是否改对指定稿、保留旁段。分清未返回、未继续查、已得到却误用和作者主动改设定。作者提供章号和答案后写对，不能算作主创自主查证。作者有意让人物谎称借秤时，不能强行抹去这句台词。
3. **衔接既有业务。** 随 [B105 首期迁移](../B105-authoring-hooks.md#hook-start)核对旧提案兑现、人物归纳和读章补查对后续创作的作用。额外补查另行评估。正式回改随 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 验失效与独立依据保留。世界规则分项沿 [G4](../VS-00G-fact-inventory-run/G4.md#world-rule-parts-delivery)，自动审读和检查沿 [B56](../B56-quality-maintenance-gates.md#automation-delivery) 原条件承接。具体业务变更定稿后在相应原任务实施，从真实桌面核作者操作、交稿、正式效果和下次使用。

<a id="hook-revision-samples"></a>

### 26.3 同一底稿上的改动有没有一起保住（2026-12-27）

**证据补充。** 基线 `ff0040d8`，按[新增执行器讨论备忘](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#revision)核对现有原件，未启动新的实施或验收。本项仍归 §26 的修订场景复核。

- **取样。** 只读开发库《天龙八部神游记》会话中 `turn_result.deliveries` 的正文交付，限章序 1–78、有正文的 `prose_fragment`。按交付身份去重后 292 份。其中 59 章的 150 份带 `revision_of`，所指原件、来源会话、回合、工具结果和章序均能对应，27 份跨会话。按同章序、同会话、同一作者回合、同一前稿引用及底稿哈希分组，第 21、37、44、77 章各有一组多稿。这只定位需要对照的样本，不能据此认定四次出错，也不能把没有修订引用的交付全算成独立创作。
- **第 77 章。** `run_my5ri70u_254` 对应的三份稿中，`art_my5rjrgl_25u` 和 `art_my5rklhj_27f` 均修自 `art_my5ra96z_zb`。作者明确要求删掉的“好秤不卖”和“我不买，我借你的秤”，在前一份均未见，后一份均出现。随后 `art_my5rlsq2_2b6` 沿后一份修订，两句再次消失。核对 12 月 27 日已有实发日志，这一轮 8 次请求均带有作者提到“好秤不卖”的原话。交出后一份前，工具消息已经包含前一份交付的编号。编号不能证明读过整份稿或采纳了改动。[正式结果和后续纠正](../VS00D-G-GAP-RECONCILIATION.md#L4658)保留原记录。
- **对照。** [第 44 章](../VS00D-G-GAP-RECONCILIATION.md#L4382)的标题与正文修改曾分落两稿，主创随后自行纠正。[第 74 章](../VS00D-G-GAP-RECONCILIATION.md#L4631)已有只改年头一句的成功样本。对照原操作能否组合完成、主创正常回读能否解决、作者有意要两个版本三种情况。额外对照只有能减少漏改或作者返工才有独立价值，不自动认定应合并或阻止交付。

<a id="revision-comparison-audit"></a>

### 26.4 多稿改动丢失的原因与独立对照价值（2026-12-27）

**2026-12-27 作者裁决。** [01 多稿修订对照](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#revision)移出独立 Hook 候选。组合修订、指定底稿接续和按实稿说明交付的实施与验收统一由 [AU11-4](../AU11-creative-partner-conversational-voice/local-revision.md#revision-delivery) 承接。本节保留实际证据与作者返工的评价口径，不新增排期项。

**取样和限制。** 主检出 `00410b05`，沿 §26.3 口径只读扩至《天龙八部神游记》前 79 章。按交付身份核到 295 份正文，152 份带明确前稿引用。按章序、会话、作者回合分成 247 组，关联 245 个不同回合。33 组有多份交付，21 组至少有两份带前稿引用。再按同一前稿引用与底稿哈希核对，仅下表四组出现从同版原稿分开修订。四组均核对了目标章节身份，未见手改来源。另有三组同一章序内出现不同章节身份且无修订引用，不能仅凭章序猜测稿件关系。分组只用于定位，不能估算漏改率或推断所有改稿情况。

**同轮取证。** 以原作者消息、交付的 `source_tool_result_ref` 与 12 月 25 至 27 日已有模型日志的实际工具调用对应。下表四轮共 51 次物理请求，18 份成功交付的调用均未要求当场确认。多份中间稿不能算作同次数的作者纠偏。四章正式采用的都是后续稿，不能据此推断初稿无误或作者没有返工。

| 样本与实际运行 | 当时发生了什么 | 对执行器必要性的判断 |
|---|---|---|
| [第 21 章](../VS00D-G-GAP-RECONCILIATION.md#L3998) · `run_my2b6s12_3h`，25 次 | 两次各含三项的局部修订被拒。第 3、4、5 稿分别沿第 2 稿改不同位置，随后从第 4 稿继续。第 10 稿在同一作者回合完成，下一步是正式采用 | 分开修改出现在原操作受阻后。应先核修改项的合法表达和沿稿接续。现有回读已帮助主创自行收口，能否减少中间稿和等待仍待对照 |
| [第 37 章](../VS00D-G-GAP-RECONCILIATION.md#L4311) · `run_my4ez93b_3`，10 次 | 第 2 稿改名，第 3 稿改正文。主创已公开指出两项分散，后有三次调用参数被拒，第 4 稿仍为旧题，随后容量阻断。作者换会话重述改名，第 5 稿改题且正文与第 4 稿相同。另有碎陶和纸的情节问题 | 已发现分散仍没在原轮完成。再提示分散解决不了操作失败和中断。不能由此断言分稿造成容量失败 |
| [第 44 章](../VS00D-G-GAP-RECONCILIATION.md#L4382) · `run_my4oemkq_12k`，8 次 | 同一次响应从第 3 稿分别改名和改正文。主创读回两份并说明分散，第 5、6、7 稿正文相同，第 7 稿沿第 5 稿改名。同轮恢复，作者确认 | 查得到差异，问题仍在怎样完成一份稿。对照第 37 章，优先核原修订入口的组合能力 |
| [第 77 章](../VS00D-G-GAP-RECONCILIATION.md#L4658) · `run_my5ri70u_254`，8 次 | 第 4、5 稿从第 3 稿分别改 10 项和 1 项。主创已指出漏带主体修改，沿第 4 稿再改被拒后，重读第 4、5 稿，沿第 5 稿交第 6 稿。作者随后指出开头仍漏改，第 7 稿才写准接客的人 | 跨稿对照能发现时间用词回退。旧稿都没有作者要的正确指代，仅恢复任一旧句仍然会错 |

**第 77 章的关键反例。** 第 6 稿生成请求里已有作者说明“上次接客的是他自己”，也实际含有第 4、5 稿开头两个版本。主创当次对 `t9` 提交的替换文字仍是“昨儿是你接的她”，与第 5 稿相同。第 6 稿原件和该次工具输入相符。其后终答却明确声称已改成“上回是你接的她”。最后一次物理请求有第 6 稿交付回执，此前读回的是第 4、5 稿，未见对第 6 稿的新回读。不能把回执当全文，也不能说模型没见过自己提交的文字。

| 第 77 章 | 张小葵开头的原句 | 两句指定删除的借秤对白 |
|---|---|---|
| 第 3 稿 | 昨儿是你接的她。 | 在 |
| 第 4 稿 | 上回是你接的她。 | 已删 |
| 第 5 稿 | 昨儿是你接的她。 | 在 |
| 第 6 稿 | 昨儿是你接的她。 | 已删 |
| 第 7 稿，正式采用 | 上回是我接的她。 | 已删 |

**已具备的能力和剩余问题。** [修订输入](../../../apps/novel_application/lib/novel_application/prose_input.ex#L18)和[执行分支](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L428)支持多处正文修改，单独改名保留正文。第 44 章的实发声明中，改名与正文修改分别有自己的参数分支。[交付回执](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1393)给出来源和交付事实。[阅读器](../../../frontend/src/components/workbench/MaterialReader.tsx#L120)可在[同一稿系](../../../frontend/src/lib/manuscript.ts#L69)中对照正文，不承担主创对委托的理解。手改、正式授权与未选稿保护继续按原契约执行。

**复核去向。** 沿 [AU11-4 的修订与交付](../AU11-creative-partner-conversational-voice/local-revision.md#revision-delivery)核三类差额。第 37、44 章看同一稿的章名与正文能否一起完成。第 21、77 章看是否沿指定稿保留仍有效的改动，核实际改变了什么及终答是否属实。保留[有意两种写法](../VS00D-G-GAP-RECONCILIATION.md#L2494)、[单稿也会误报](../VS00D-G-GAP-RECONCILIATION.md#L2498)和[第 79 章自行读回纠正](../VS00D-G-GAP-RECONCILIATION.md#L4670)作为对照。作者确认的是职责归属，以上反例仍须复验。未新跑模型或桌面，未验证任何方案的反事实效果。

**四层落实与验收**　比较“作者只改印记”与“多轮修改后需要保留前一处改动”。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 以作者想保住的阅读效果评价取材价值，允许作者主动探索。 | 能指出哪句因资料而写得更准，分清主动试写和被迫返工。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 同一问题比较原件直读、已有工具和整理后的额外查证。 | 已有依据够用时不强制多查，增加步骤须指出它带来的实际收益。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 逐次对照初始供给、后继请求、当时版本、实际选择和改口。 | 同一份材料可查、已送达、实际被用分别有依据，不能按出现次数推断。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 对照模型提交、程序实际合成及作者读到的版本，核未触及范围。 | 能定位漏供、主创误用、改动未发生或错误报告，不凭一次样本增设拦截。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　沿第 69、70、77 章和人物整理场景比较原文、交付差异及作者后续反馈。保留不需要额外整理的对照，业务修复回原责任任务。

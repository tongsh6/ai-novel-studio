# AU11 · 正式采用、舍弃及后续查证

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　27A 采用指定版本，27B 舍弃只动获准的稿。BUG-036 核处置回执能查回。重开后沿正式稿写下一场。 原件范围。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="accept-delivery-review"></a>

#### AU11-4 · 27A 正式采用指定稿（2026-12-28 作者确认方案 C，未实施）

**四层落实与验收**　作者在两份稿中采用乙的指定手改版，另行舍弃甲。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创逐项辨认真实决定，只报告已办理的效果。 | 赞赏、试读、只否定一个版本均不推成整件处置。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [27A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) 采用指定稿，[27B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery) 只舍弃获准的未采用稿。回查走 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery)。 | 明确决定可直接办理。点选已办不再由模型重做，过期与已办能区分。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 绑定真实发言或题面、原件、版本及获准效果。 | 新稿晚到不抢目标。采用后新请求区分当时版本与后来手改。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 不可分的章位和正文共同提交，独立决定分项回执。结果未知先查原操作。 | 一项失败保留其余已办项。舍弃不动正式正文，不删手改历史。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　按 BUG-036 用返回的原件引用查回。对照已办失联、同稿相反指令与重复提交，重开只见一次正式效果，下一场沿乙稿。

**事实与定稿。** [27A 指令、动态范围和反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery)和[实发证据、方案及示例](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#accept-delivery-examples)。基线 `e24314b7`。117 次采用调用里 93 次正式采用，24 次被拒，包括 7 次作者引文不符、6 次原题未供该效果、3 次版本未匹配和 8 次操作不可用。不能把所有拒绝当成应用缺陷。方案 A 每次都配来源和版本，B 新设操作引用，作者确认方案 C，沿用实际原件，只有需要时选版。应用核完整作者提交、当时所指及实际效果。工具级指令、动态选项和反馈已整体定稿。保留当前 G1 排期。尚未授权实施或验收。

1. 沿[第七组](tool-boundaries.md#delivery-tool-review)、[25A](find-manuscript.md#delivery-search-review)、[25B](find-manuscript.md#delivery-read-review)、[26](verbatim.md#verbatim-review) 和 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L69-L83) 核主输入、等答补充、题内自由答复、界面直接确认和手改确认、同句原文例外。对照明确采用、只评价、先试写、选段、条件、改口和新的交付晚到。由实际请求核原件和版本选项，不按术语猜授权。读旧会话原件不继承写权。技术缺口不让作者重复批准。
2. 沿[原作者决定与事务](../../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#L146-L191)、[23B](confirmation.md#delivery-confirmation-review)和 [24](creative-questions.md#resolve-question-review) 核六类交付。用[第 29 章](../VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)核一话多项和实际入书稿，保留[普通题无正式效果](../VS00D-G-GAP-RECONCILIATION.md#L4227)、[必要依据变化](../VS00D-G-GAP-RECONCILIATION.md#L4339)及[同一输入核准版本](../VS00D-G-GAP-RECONCILIATION.md#L4530)反例。27A 与 27B 共用真实冲突保护。独立项逐件生效，不可分效果一次成败。相同提交的回执、另一提交已办、另行兑现、后项失败、结果未知及重开分别核对。
3. 随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、B92、B67、B105 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核同一次作者提交、实发声明、调用、事务、回执、后继实际请求及成稿。外部操作真实 Tauri 确认原件和手改可辨、作品真实写入与回读、重开不重复、下一章按生效依据推进，不把未选稿用作前情。不能以示例、调用成功或口头答复代签。

<a id="bug-036"></a>

- [ ] **BUG-036** 采用或舍弃后，单份工具回执里两处指向同稿的引用写法不一致，其中一个值不能直接用于查稿。2026-12-28 在 AU11-4 复核 27B 时核实，基线 `e24314b7`。本机 `log/llm-calls/dev/2026-12-26.jsonl` 物理行 115–117，[第 29 章](../VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)同一发言三笔调用的后继请求中，`data.source_refs[].ref` 与输入 `artifact_ref` 原值一致，`data.content.target_artifact_ref` 均少了 `artifact:`。核得同一内部对象，无证据说明这次发生错稿或模型曾据此误调。 **2026-12-29 扩样，仍未解决。** [12 月 24–28 日的处置与回读](../../../docs/design/notes/2026-12-29-application-execution-mechanisms.md#evidence)按同书、会话、运行及调用号复核。93 次采用、2 次舍弃的成功工具结果均见此差异。还原前缀后与输入及同一请求中实际决定所指均一致。95 个不同决定编号，未发现这 95 次因该写法错投的证据。未改代码。
  - [事务内部目标](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1192-L1209)经 [Application 合并回执](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L594-L608)与模型可用引用同时发出。[原件读口](../../../apps/novel_application/lib/novel_application/draft_discussion.ex#L125-L147)要求完整引用。区别于 [BUG-025](../VS00D-G-GAP-RECONCILIATION.md#bug-025) 的来路缺漏和 [BUG-034](find-manuscript.md#bug-034) 的搜索命中。按[同用途引用原样复用](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L521-L527)随本项及 [27A](#accept-delivery-review) 统一处理。当前未修复，不改 G1 排期。
  - 在模型实际供给边界复用原件引用，内部决定身份、[关联暂缓](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L477-L497)、重放及历史证据保持真实。验采用与舍弃两条路径的正式回执、同一提交恢复、同源下次请求和 25B 查处置。相同用途的引用原样可读，不暴露用途相同的第二种写法，不扩大写入权限。

<a id="discard-delivery-review"></a>

#### AU11-4 · 27B 舍弃指定未采用稿（2026-12-28 作者确认方案 C，未实施）

**事实与定稿。** [27B 指令、动态范围与反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery)和[实发证据、方案及样例](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#discard-delivery-examples)。基线 `e24314b7`。同书 119 次处置工具调用中仅 2 次舍弃，均来自第 29 章的同一条真实决定，两份不同原件各收到真实舍弃回执，不能作为通用成功率。方案 A 在只有一份时省略参数，B 随稿选版，作者确认方案 C，始终明确选一份原件。主创理解是否整份放弃，Application 核实际来源、权限和整项影响。工具级指令、动态选项和反馈已整体定稿。[BUG-036](#bug-036) 未修复，未授权实施或验收，当前 G1 排期不变。

1. 随 [25A](find-manuscript.md#delivery-search-review)、[25B](find-manuscript.md#delivery-read-review)、[27A](#accept-delivery-review) 先复核 [BUG-036](#bug-036) 及[同名同号的两份早稿](../VS00D-G-GAP-RECONCILIATION.md#L4124-L4134)。核实单项、只否定部分、只撤手改、整份放弃、独立新稿、旧会话新决定、占位后仍可舍弃、迟到稿、同句原文例外不适用、未发编辑保护。沿 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L25-L35) 核六类交付，拟建章不留空位，已有位置及正式内容不变，不自动补稿。
2. 沿 [23B](confirmation.md#delivery-confirmation-review)、[24](creative-questions.md#resolve-question-review)、[22B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-withdrawal-feedback) 核逐件点选、原题自由答复、等待期补充、[择一不连带舍弃](../VS00D-G-GAP-RECONCILIATION.md#L2830)、单稿解决与多稿未决。核后继只沿现有合法选项推进。对照 [BUG-012 已有结果](../VS00D-G-GAP-RECONCILIATION.md#L1044) 保留同句不同稿一取一舍、同稿冲突、先决条件、已办项保留、另一提交已办和断线回查。不得把无正文变化当作未办理或已舍弃的凭证。
3. 随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、B92 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint)，核对真实作者提交、当时所见、实发选项、逐项事务回执和后继请求。外部操作真实 Tauri 核原件、手改、正式原文、重开和跨会话续写，保留[第 9 章误用未采用稿](../VS00D-G-GAP-RECONCILIATION.md#L3767)的反例。舍弃不增正式内容或触发相应正文维护，不把弃稿情节当事实，也不漏掉有独立依据的线索。现有样例不代签。

# AU11 · 原件的正式确认与答后接续

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　23B 区分随稿发题、已有稿补问、逐件与择一。只读不催确认，同稿换题不转移旧授权。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="delivery-confirmation-review"></a>

#### AU11-4 · 23B 请求正式确认（2026-12-28 作者按方案 C 整体定稿；2026-12-31 独立入口实施）

**2026-12-31 23B 实施 checkpoint。** 独立入口 `request_delivery_confirmation/v1` 已实现（`NovelApplication.DeliveryConfirmationTool`）：新确认以 `material_refs` 按呈现顺序选本次已交付且仍待决定的原件（单份 `maxItems 1`、省略 `confirmation_mode`；多份必填 `each` 或 `choose_one`），`after_answer` 必填；应用按真实原件生成确认题（单份/逐件一题一稿，择一用「以下写法中，你要正式采用哪一稿？」），回执摘要按单份、逐件、择一、重提及部分不可办分别给出，`production_write_performed` 恒为 `false`。重提只传 `later_ref + after_answer`，应用按原暂缓事项补齐原稿范围与方式（已读且确为正式确认的来源，由 `WorkDecision.source.candidate_effects` 核实）；存在暂缓而缺已核来源时不发新题分支。声明按可获得原件与来源动态收窄，已有问题、等待或试读时不发本工具。原 `ask_author` 的 `ask_and_wait` 正式确认分支与 `confirmation_mode` 一并退役（普通提问不再提供任何正式处置字段）；随稿确认 `request_confirmation` 与既有原件事务不变。未实施：按可用方式逐项收窄 `confirmation_mode` 的枚举（两种都可能时同时给出）；重复请求回查（已登记未核等待时返回原题）；「已附手改版」等更细的原件说明文案；真实模型与桌面实窗。

**四层落实与验收**　分别试只看稿、随稿请作者决定、已交稿后补问及多稿择一。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创尊重作者是否要决定，区分认可、想再改与明确采用。 | 只读不催确认。已有明确且可办的决定不再问。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 新稿按交付能力随稿成题。[23B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation) 用于已有原件确需确认，[24](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question) 处理已有题。 | 一份稿只交一次。规划稿沿 [确认](confirmation.md#planning-confirmation-check) 核实际参数，内部试排和待检稿不能出题。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 按真实原件给版本、比较范围、可选效果和答后接续。 | 换稿或手改后显示正要决定的一版，逐件与择一不会混用。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 按原题授权、版本及已办事实复核。成题失败与提交未知分开恢复。 | 旧题授权不转移。选中一稿不自动丢弃其他稿，回信丢失不重复问。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照正文、概况和三级大纲的交付、题面、点选、答后请求及正式读回。记录参数仍不能表达的分支，不把建议当成已接入。

**事实和定稿。** 见 [23B 指令、可选项及条件反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation)和[生产对照、三种选择及拟发样例](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#delivery-confirmation-examples)。基线 `e24314b7`。正式确认仍在 `ask_author/v12` 中，同一百章样本的三组调用均先漏固定 mode，后补齐获登记回执。作者已确认分开 23A 和 23B。本次确认方案 C，单份选原件与答后安排，多份新题显式选逐件或择一，固定原项重提沿原件，应用提供正式题面及效果。动态可选项、登记、未办及答后反馈同时定稿。未授权实施或验收，[24 处理已有未决问题](creative-questions.md#resolve-question-review)已定稿。

1. 同[原问答和交付任务](../VS00D-G-GAP-RECONCILIATION.md#L2822-L2830)、[AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L22-L31)和 [17–19](tool-boundaries.md#prose-tool-review) 核六类交付的直接试读、当次随稿确认、已交未成题补问、已有题重开、已有明确授权与真实已办回读。核[23A](creative-questions.md#ask-author-review)附稿和普通答复不取得正式写入或舍弃权。保留原文登记授权例外及第七组真实处置。
2. 沿原 Application、统一问答和真实事务核单章必要结构与正文、整卷规划、独立人物及规则、同名多稿、已提交手改与新版本。检查一次请求逐题办理、择一不舍弃余稿、[一项失效与整组保护](../VS00D-G-GAP-RECONCILIATION.md#L2870-L2872)。不要求文学建议通过才能提交，真实依赖在应用出题和写入时各核一次。
3. 联动 [20](direction.md#decision-read-review)、[22A](deferred-decisions.md#deferred-choice-review) 和 [22B、22C](deferred-decisions.md#withdraw-deferred-choice-review) 核新题与重提、最新再谈约定、原稿范围和顺序、跨会话重新查证以及实际解决。核转讨论不推进余项、插话时保留输入、断线后沿原回执恢复、前项生效不回滚和未知不重做。
4. 随 B71、B42、B92 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核同源真实声明、当轮可见比较和建议、原件引用、实际题面与反馈、答后委托及后文采用。外部操作真实 Tauri 验原件可分辨、题序、手改、舍弃、讨论、提交与重开，再读正式版本并接写。保留[应核读却误结束](../VS00D-G-GAP-RECONCILIATION.md#L513)和[普通题不能处置新稿](../VS00D-G-GAP-RECONCILIATION.md#L3663-L3669)对照。仅静态样例不签收。

<a id="planning-confirmation-check"></a> **2026-12-30 规划稿随稿确认核查，未实施。** [§14.0](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#p1-unified-delivery-tool-contract) 与 [23B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-confirmation-options) 已定分工。建议在 02、03A–C 原有内容声明外统一接回 `request_confirmation`，仅为真时要求 `after_answer`。02 只覆盖所列概况变化，03A 只定全书纲，03B 整卷分章按一份规划决定，不建目录。03C 联合稿只绑定包含全部效果的最终原件，19 试排不发题。多稿先交齐，再按真实原件逐件或择一。已有题沿原题，已明确决定沿 27。交付已成而题明确未建时只补题，条件失效先核依据，同笔回滚或结果未知不当漏问。保留 26 例外。

**落地差额。** 基线 `e24314b7`。核 [QuestionInput](../../../apps/novel_application/lib/novel_application/question_input.ex#L17-L66) 和 [AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L448-L459) 的纯声明及题数。现行概况与大纲均要求确认选择。旧名能计入同批提问，拆分后的大纲名和 23B 尚未接入。沿实际供给、计数、执行及等待一起迁移。[同稿换题](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L280-L340)须核准确前稿，先对照[整卷修订](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L209-L241)，其余目标不能只凭同名或工具可选换题。先核 12 月 24 日第 7、14 行两次概况调用和第 15 行同会话跨运行回读第 37–40 条消息（下标从零起），已交、已成题、已等待后取消不能推成正式采用。同书 12 月 24–28 日所查 8 次大纲调用均选仅交稿，未验证新版各层随稿确认。按本节原实窗范围验改稿、部分失效和恢复。

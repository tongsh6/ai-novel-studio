# AU11 · 创作、问答与稿件处置的共用范围

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="prose-tool-review"></a>

### AU11-4 · 第五组创作与修订能力复核（2026-12-28，方案 C 分工已确认）

**四层落实与验收**　同一份稿依次收到“看看”“改一句”“就用手改版”，另有一份只作比较。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创分清阅读、改稿、交流和正式决定，先处理作者真正保留的选择。 | 只询问不改字，选择比较稿不等于舍弃另一稿。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [25A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries) 查找，[25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 直读，按实际范围交稿。[23A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question)、[23B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation)、[24](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question) 区分问题性质。 | 原件已知不绕行，明确授权沿 [27A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) 或 [27B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery) 办理，不重复交问。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 按原题、原件、已读范围、最新发言和当前可用效果收窄声明。 | 作答、改口与手改后可见操作随之变化，旧依据不自动转给新稿。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 独立效果逐项核来源。收到稿、已问、已答和正式写入分开回报。 | 重复操作可查回，部分成功后不重办已有结果，另一稿保持原状。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　与 [协作](authoring-cases.md#four-layer-handoff) 同用一次真实委托。逐次对照实发参数、受理结果、交付原件、作者选择及重开后的可读版本。

**已定边界。** 沿 [VS-00M §15](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)区分独立起稿与沿稿工作。保留[同一稿的修订与交付](local-revision.md#revision-delivery)、[第四组的来源边界](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary)和既有正式处置条件。作者拿到一份改对的稿，能继续读、改、比较或决定是否入书。只有真实事务才能说明正式效果。

**已定分工。** 见[第五组七项职责](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prose-tool-scope)。方案 C 保留 17 独立起稿和 19 独立目录提案，18 分为末尾续写、局部修订、整体重写、只调分段。[17 号工具级指令](first-draft.md#new-prose-instructions)整体定稿。[18A 末尾续写](append.md#append-prose-review)整体定稿，[18B 局部修订](local-revision.md#revise-prose-review)整体定稿，[18C 整体重写](rewrite.md#rewrite-prose-review)整体定稿，[18D 只调分段](formatting.md#format-prose-review)整体定稿，[19 独立目录提案](structure.md#structure-tool-review)整体定稿。2026-12-29 另确认[主创自检结果提交](check-and-deliver.md#chapter-self-check-delivery)独立成项，工具指令整体定稿。未切换生产工具、授权实施或另排批次。

1. **先核资格和一稿多改。** 用 [B92 百章对照](../B92-creative-capability-effectiveness-audit/tool-evidence.md#prose-tool-100)中的第 10、57、100 章区分拟建章、正式章、作者指定稿、手改与取材。核同一合法引用在后继请求中原样可用，不重配底稿和哈希。第 37、44 章在同一份合资格的稿子上改题及改文。第 21、77 章保住已删内容和正确指代。对照明确要求另试一版和作者选择较早稿件，不能自动合稿、选最新稿或把修订失败改为新建。
2. **逐项验证实际改变范围。** 包括首章、插章和空位，追加到正式章末与沿未入书稿继续，指定选区外不变，多处和新增结尾同稿，整章多场仍保持各场归属，纯排版保持字句，独立目录调整保持现有对象。沿 [B90](../B90-application-formatting-capability.md#排版的当前材料与事务)核原排版义务。18D 职责、声明与适用条件已确认。对只有改动项的稿件、跨章拆并或题文必须同时正式生效的要求先核真实支持范围，未能完成的如实保留。
3. **跟到下一场。** [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint)提供当前方向及约束，主创判断怎么写。由 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)核真实声明、读取与取材、下一次请求、实际交付和终答。核取材补正、仅交稿、授权、取消、重开和正式回读。沿 [B67](../B67-revision-aware-ledger-maintenance/trace.md#source-trace-100)区分历史与当前依据。通过真实 Tauri 对照作者的手改是否保留、是否要重述、下一场有没有沿正确结果推进。旧证据仅限原范围，不修改百章书稿或生成第 101 章。

<a id="author-collaboration-review"></a>

#### AU11-4 · 第六组作者协作（2026-12-28 作者确认方案 C，十项职责定稿）

**分工已定。** [已有约定与实际调用](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#collaboration-evidence)及[三案比较](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#collaboration-options)归本项。按[十项职责](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#author-collaboration-scope)承接，[20 号指令](direction.md#decision-read-review)已定稿，[21A 指令](direction.md#decision-record-review)已定稿，[21B 指令](direction.md#decision-revision-review)已定稿，[21C 指令](direction.md#decision-withdrawal-review)已定稿，[22A 指令](deferred-decisions.md#deferred-choice-review)已定稿，[22B、22C 指令](deferred-decisions.md#withdraw-deferred-choice-review)已定稿，[23A 指令](creative-questions.md#ask-author-review)已定稿，[23B 请求正式确认](confirmation.md#delivery-confirmation-review)已定稿，[24 处理已有未决问题](creative-questions.md#resolve-question-review)已定稿。沿现有队列，先随 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint)核正常创作时能否找到有效方向。下面是确认后的实施与验收去向，未实施或签收新方案。

1. **先核取舍与改口。** 随 [VS-00G](../VS-00G-fact-inventory-run/character-sources.md#对话决定的跨会话使用) 和 [B92](../B92-creative-capability-effectiveness-audit/preparation.md#L116-L127) 从当前稿反馈、持续取舍、同一条原话指向多个独立目标到同书新会话接续。核[第 39 章反例](../../../docs/design/notes/2026-12-26-tool-instructions.md#L24-L26)中误扩范围、分项结果与冲突根因。只改人物情感走向时保住主题，撤回不恢复更早版本，原正文和无关取舍不动。分清未登记、未供给、未读、误用、应用未办和结果未知。
2. **再核暂缓与问答。** 沿[原问答任务](../VS00D-G-GAP-RECONCILIATION.md#L453-L473)、[AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)核无稿暂缓、同书重提、试读和撤下。对照无需打扰、需要亲选和已得到答案。保留多题登记不齐、指定次序、部分作答、插话改口、答后接续、断线重开及无回复结束。比较同一原件的普通讨论、正式确认、已有明确决定、手改换版、已交未成题与实际回执。新分工覆盖相应效果前保留现行能力。
3. **贯通实发与真实作者结果。** [B71、B42 和 B92](roles.md#authoring-instructions-delivery)按同一次请求对照动态声明、真实输入和版本、实际调用与分项回执、下一次供给及成稿。实际 Tauri 核作者可见原话、问题、改口、选稿及正式效果，重开、换会话、换作品核隔离，同一选择不重复问或重复执行。以作者能否继续创作、减少重述且不越权为准。保留 [17–19 随稿确认](#prose-tool-review)和第七组原件、正式处置边界。

<a id="delivery-tool-review"></a>

### AU11-4 · 第七组交付与正式作品维护（2026-12-28 作者按方案 C 确认五项分工）

**已核事实。** [第六组十项](#author-collaboration-review)及 [24 指令](creative-questions.md#resolve-question-review)已整体定稿。第七组沿[原分工与 §22 定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-tool-scope)核定。[当前源码及百章请求](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#delivery-evidence)见基线 `e24314b7`。42 次交付搜索有 29 次多份命中。40 次原文登记集中于 24 日的特定操作，不能推成日常义务。119 次处置中已有同句多项、版本、资格与原题效果的实际对照。

**职责定稿。** [A 三项、B 四项、C 五项](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#delivery-options)。作者确认 C，分别定位与查阅，单独原样登记，采用和舍弃按不同后果拆开。新增声明须用实际场景验证降低误用、已知原件不绕行。五项分工已定，[25A 查找交付稿](find-manuscript.md#delivery-search-review)和[25B 查阅指定稿件](find-manuscript.md#delivery-read-review)的指令已整体定稿，[26 原样登记作者内容](verbatim.md#verbatim-review)按方案 C 整体定稿，[27A 正式采用指定稿](author-decision.md#accept-delivery-review)按方案 C 整体定稿，[27B 舍弃指定未采用稿](author-decision.md#discard-delivery-review)按方案 C 整体定稿，实施与验收另行推进。原 G1 顺序不变。

1. 随[同稿修订与交付](local-revision.md#revision-delivery)、[来源追查](story-review.md#story-analysis-review)、B71 和 B42 验已知引用直读、同书跨会话、同名分支、手改版、续页与历史依据。沿[第 30 章](../VS00D-G-GAP-RECONCILIATION.md#L4182-L4197)核第三稿为底、第二稿为参考、第四稿运行失败后仍能读、第五稿真实入书。保留 [B67 原件取材](../B67-revision-aware-ledger-maintenance/trace.md#source-trace-100)的沿用和新选区别。
2. 按[实际登记纠偏](../VS00D-G-GAP-RECONCILIATION.md#L3661-L3681)对照普通整理、原句保留、登记要求与材料分属两条发言、重复字句和含改写的稿件。原文保真核应用实际取字。核仅看稿、同句明确授权原文例外及不能扩到模型新写内容。沿现有业务验证，不重开已结束的原登记任务。
3. 随 [23B](confirmation.md#delivery-confirmation-review)、[24](creative-questions.md#resolve-question-review)、[第 29 章](../VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)核普通题、只读、作者明确授权、界面已办、同一原话不同目标和保留其余稿。跨会话不继承旧许可。核采用、舍弃、重议、已兑现、部分完成、重复和未知结果回查，防止重写或错误清空。
4. 沿 [B101](../B101-author-direct-work-asset-editing/proofreading.md#L13-L25)、[B105 CP2](../B105-authoring-hooks/CP2.md#L12)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)、B92 及 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核作者亲自保存与委托改稿、提交后版本、旧依据及跨会话续写。由外部操作真实 Tauri 核可见原件、回执、重开、正式读回与后文。用[第 9 章](../VS00D-G-GAP-RECONCILIATION.md#L3767)核未采用情节不进入正式前情。本文静态核查不签收实现。

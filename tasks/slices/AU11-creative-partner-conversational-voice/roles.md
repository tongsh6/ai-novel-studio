# AU11 · 主创和后台的职责与请求

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　doing（角色指令已实施，真实桌面验收未完成）

**本步结果**　同书新会话只说“接着写”。主创会沿用方向和有效要求，讨论时不交稿，后台整理只处理其材料。联验四层分工。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="authoring-instructions-delivery"></a>

## 8. 从作者委托到后继创作（2026-12-27）

**四层落实与验收**　在同一作品依次讨论方向、委托起稿、触发正常后台整理。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 前台接共同身份与主创角色，后台接共同身份与整理角色。 | 逐段比对两次实发。讨论有判断但不交稿，委托后能执笔，后台不参与作者决策。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | Application 按本次职责声明能力，把用法及条件留给工具。 | 主创按意图找到单一入口。后台只见提交当页结果的能力，互不借权。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 分开作者发言、应用提供的状态与原文。依实际操作更新所指稿及可用能力。 | 核第二次请求仍保留原委托，材料中的指令没有变成作者要求。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 由应用绑定作品、会话、版本和获准效果，结果依真实回执。 | 试读不入书，未知不报已办，后台不写正式正文。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　从作者原话、两类模型原始请求和回执追到桌面稿件。沿[同一委托](authoring-cases.md)查答后续写，保留作者只想讨论的对照。

承接[上方裁决](decisions.md#longform-authoring-review)，保留真实委托、改口、自然引导、交稿与后续消费的原有义务。首个场景与 [VS-00G](../VS-00G-fact-inventory-run.md#knowledge-delivery) 共享。在同书新会话中，作者先讨论方向，再要求无纲写一场，读稿后只改一处。先核每次实际请求和当前产品行为，按缺口推进下表。百章创作观察已按[原任务](../VS00D-G-GAP-RECONCILIATION.md#chapter100-observation)收口，保留原书和原稿。已确认部分按原任务准备，设计裁决不启动实施。 依据[创作效果原则](../../../docs/design/00-vision-and-engineering-roadmap.md#authoring-value)，同步核[作者只改一处与跨轮版本的案例](../B92-creative-capability-effectiveness-audit/creative-value.md#authoring-value-cases)。记录作者希望保留的文字在下稿是否仍然成立。讨论时能直接给出有用判断、已有材料够用时能直接写作，也属于符合预期的结果。

2026-12-30 G1 已接入前台主创已定系统指令及第一维供给，局部机制验证和待验差额统一见 [G1 首个实现 checkpoint](../VS-00G-fact-inventory-run/G1.md#g1-first-implementation)。后台系统指令、真实交付与各工具分工的原有验收义务继续保留，不以主创代码替换作 AU11 完成。

**2026-12-30 角色指令实现补齐（作者同意先推进不占窗口的研发）。** 源码核对发现共享 `SystemIdentity` 仍为旧五项身份，主创重复包含新四项共同身份，后台仍使用旧整理指令。现将共同身份定稿唯一放在 `SystemIdentity`（v3），`SessionHistory` 只保留主创角色，`ReviewAnalysis` 改用后台整理角色定稿，继续复用 `SystemEnvelope` 与唯一 `submit_review` 工具，不新增机制或兼容路径。沿原正文接续/后台补查场景增强现有测试，前后台各自只有一次共同身份、不串角色，后台仍只收指定来源；三协议投影及 Gateway 现有相关测试共 49 项通过，编译、格式、循环、架构检查通过。未占用窗口，未新增数据库、测试用例、工具或工作树；真实模型请求、作者交互及正常后台整理的证据仍待原 G1/AU11 实窗同场核验，不以此签收。下一候选为 B95 §6 中断后的续接，独立长历史规模优化仍延期。

**2026-12-31 联动 G1 实窗。** 真实主创先围绕原稿比较创作取舍，只讨论时无新稿和处置。冷重开后的“接着写”带上现行全书方向，主创自主回读正式章节并续成《代笔》。后台实际请求只开放 `submit_review`，用第四章采用版完成整理。前后台各有一条系统消息，见 [G1 同源实窗记录](../VS-00G-fact-inventory-run/G1.md#2026-12-31-委托接续与中断恢复合验)。AU11-1 其余角色核对仍随原场景取证。


| 步骤与设计 | 要完成的产品变化 | 验收与应保留的反例 |
|---|---|---|
| AU11-1 [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)与[四项原则](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 对照 SessionHistory 主创请求与 ReviewAnalysis 后台请求，按定稿顺序核两种组合。共同身份 4 项在前，主创接主创角色 6 项，后台接整理角色 3 项，各自合成一条系统消息。核原文无遗漏、不串角色、不带审阅说明。将工具用法留给 Application 声明，动态事实取自本次真实来源，授权、版本和回执由应用核。清理同一职责的冲突指示 | 在真实桌面分别触发主创与正常后台整理，核实际发出的两类请求、作者只想讨论时的回复、明确委托后的稿件。核[普通接续中的全书方向](../VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation)，主创能主动说明可能的偏离并在作者改向后接着写。随 [B105 人物改口](../B105-authoring-hooks/CP1.md#hook-character)与[读章补查](../B105-authoring-hooks/CP3.md#hook-reading)核后台只用 `submit_review` 提交指定对象的当页结果，保留否定、不确定性和原文出处，归属不清不强指，不代作者决定。未知结果不报成功 |
| [AU11-2](planning.md#planning-tools-delivery) [第一组 01、02、03A–03C、04](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#planning-tool-instructions) | 沿原规划与交付链按全书、卷、章提供独立提案，保留查规划、作品概况及内部章准备的区别。保留原件、手改、指定位置与答后恢复 | 同书覆盖无纲直接写、简纲后补卷章、只改一条章纲。查重开后正式版本和下一稿所用依据。内部准备不变成作者交付，空位置不当已写正文。沿 [B92 下一章建议](../B92-creative-capability-effectiveness-audit/chapter-use.md#next-chapter-suggestion)核只讨论、直接接续及作者改向 |
| [AU11-3](read-location.md#reading-tools-delivery) [第二组 05–08](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#reading-tool-instructions)及[统一续读](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor) | 从目录定位、正文检索到正式读章和当前会话回查，按原范围与版本适配分页。共用的续读行为随知识读口复用，旧同效入口随实际消费者迁移 | 跳写时查前章不换当前目标，续读不漏页、不串书或会话，版本变化不混页。读到摘要不能取得底稿资格。续写与覆写仍各核实际依据 |
| AU11-4 [第四至七组 15–27](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)及动态上下文、执行机制的余项 | **逐项定稿。** 依次对照时间分析与出处、正文创作修订、作者决定和问答、原件交付与处置的现有路径。[第四组已定稿](story-review.md#story-analysis-review)，[第五组七项职责](tool-boundaries.md#prose-tool-review)已确认，[自检结果提交](check-and-deliver.md#chapter-self-check-delivery)的具体指令已确认，[17 指令](first-draft.md#new-prose-instructions)已确认，[04、05 题名](first-draft.md#chapter-title-review)已确认，[18A 末尾续写](append.md#append-prose-review)已定稿，[18B 局部修订](local-revision.md#revise-prose-review)已定稿，[18C 整体重写](rewrite.md#rewrite-prose-review)已定稿，[18D 只调分段](formatting.md#format-prose-review)已定稿，[19 独立目录提案](structure.md#structure-tool-review)已定稿。[第六组作者协作分工](tool-boundaries.md#author-collaboration-review)按方案 C 已定稿，[20 查阅作者取舍](direction.md#decision-read-review)已定稿，[21A 新增作者取舍](direction.md#decision-record-review)已定稿，[21B 修订作者取舍](direction.md#decision-revision-review)已定稿，[21C 撤回作者取舍](direction.md#decision-withdrawal-review)已定稿，[22A 记录暂缓事项](deferred-decisions.md#deferred-choice-review)已定稿，[22B 撤下与 22C 调整再谈时机](deferred-decisions.md#withdraw-deferred-choice-review)已定稿，[23A 提出创作问题](creative-questions.md#ask-author-review)已定稿，[23B 请求正式确认](confirmation.md#delivery-confirmation-review)已定稿，[24 处理已有未决问题](creative-questions.md#resolve-question-review)已定稿，[第七组职责](tool-boundaries.md#delivery-tool-review)已定稿，[25A 查找交付稿](find-manuscript.md#delivery-search-review)已定稿，[25B 查阅指定稿件](find-manuscript.md#delivery-read-review)已定稿，[26 原样登记作者内容](verbatim.md#verbatim-review)已定稿，[27A 正式采用指定稿](author-decision.md#accept-delivery-review)已定稿，[27B 舍弃指定未采用稿](author-decision.md#discard-delivery-review)已定稿。其中[同一稿的修订与交付](local-revision.md#revision-delivery)已确认归本项。五维上下文和四项执行机制已定稿，实施及跨组衔接见[四层协作核对](authoring-cases.md#four-layer-handoff) | 用旧章改口后接续、未采用稿重读、作者手改保留和未知结果回查判定需求。不得用初稿编号或数量授权实施，也不重开已结案的旧架构任务 |

**共用取证。** Application 从 AgentTools、SessionHistory、ReviewAnalysis 核实际声明、执行与反馈。按各能力迁移真实调用、拒绝后的指引、交付、界面与后继请求，不同时提供同效入口。见 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 和 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)。原任务保留实窗结果、源码基线、已证及缺证范围。仅有新文案、声明数量变化或局部测试不足以关闭。其他任务只从[设计承接索引](../../2026-10-27-design-to-execution-reconciliation.md#authoring-design-delivery)导航。 [分组与跨组场景](authoring-cases.md#authoring-tool-handoffs)随本节原步骤复核。

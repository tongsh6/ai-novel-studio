# AU11 · 创作问题、未决事项和答复恢复

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　23A 只问影响创作的选择。24 保留未答题，作者插话不丢底稿，BUG-037 超时先查回。 见协作分工。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="ask-author-review"></a>

#### AU11-4 · 23A 提出创作问题（2026-12-28 作者整体定稿；2026-12-31 新形状实施）

**2026-12-31 23A 实施 checkpoint。** `ask_author/v13` 新形状已实现（`NovelApplication.QuestionInput`、`AuthorQuestionTool`、`QuestionWait`）：单题立即等答（`question + after_answer`，不填 `mode`）、备题（`mode=register`；已等待时只可 `independent=true` 另备独立新题）、核齐后等答（`mode=wait` + `after_answer`，可选 `question_refs`，仅全部未答题可核实时才可省略）、已展示普通题原位换题（`replace_question_ref + question`，仅本次主输入带来新依据且原题仍待答、未被暂存答复占用时开放；新题沿用原顺位、来源、合法附件、答后安排与等待并给新引用，旧题以 `superseded` 关闭，失败保留原题）。声明按状态给互斥分支：`question_refs`、`replace_question_ref` 候选来自真实登记回执与当前状态；`later_ref` 只列已读到的暂缓来源与可独立新题，存在未读暂缓时不发新题分支并在说明里给出 `read_author_decisions {"view":"later"}`，无暂缓时移除该字段。单题/备题/等答/换题回执摘要与等待失败文案按契约更新。独立等待 `wait_for_author` 整体退役：规格、供给、执行分发、权限清单、展示名与测试全部移除，同一次请求不并列旧入口。正式确认的 `ask_and_wait` 分支沿用至 23B 接入。未实施：只接通显式范围的"必须回答前提"分支收窄（12.3.5 只留 wait 的形态）；按 `later_ref` 选项拆分互斥分支与附件组合限制；真实模型与桌面实窗。

**四层落实与验收**　作者要求亲选一个走向，等答时又补充一句改稿要求。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创说明得失和建议，只为影响眼前创作的保留选择停下。 | 能自行解决时直接写。值得作者权衡的机会可问，跳过不当同意。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [23A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question) 发创作题，[24](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question) 接续当前未决题。正式处置走 [23B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation) 的合法分支。 | 同一问题不重复问，普通答复没有采用权，其他未答项仍在。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-author-request-messages.md#templates) | 原题、作者答复、插话次序、原底稿和未完成要求随真实进度更新。 | 回答一个问题后沿原稿改，仍可讨论，未发送编辑不被旧答复覆盖。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 按原题和实际提交核效果。超时先查是否已收、已答及已办。 | 断线后仅补未办部分。明确拒绝与结果未知分开，不重复发题。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　按 BUG-037 对照正常回答、超时重连和转讨论，回看原题、应答回执及恢复后首稿，核未答事项仍可继续。

**定稿与证据。** 作者确认单题等答、备题、核齐后等答、已展示普通题原位换题四种用法及各自动态选项、反馈和答后接续。 见 [23A 指令及条件反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question)和[生产对照、声明与回执](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#ask-creative-examples)。基线 `e24314b7`。同一百章样本 19 次普通形状中 14 次获登记回执，5 次未给暂缓来源。独立等待 9 次都只等一题，不覆盖多题。新声明未接入。G1 次序不变，23B 的工具级原文见[正式确认定稿](confirmation.md#delivery-confirmation-review)，[24 处理已有未决问题](#resolve-question-review)已定稿。

1. 沿 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 和 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L44-L63) 核自由发挥、作者要求亲选、只给建议、全书方向出现有据分歧、原文可查与作者真正保留的选择。正确完成原委托且无不必要停顿，核本次普通题措辞、影响说明及实际答复，不能把技术故障转给作者。对照[作者已定稿的创作机会与 Ask](../../../docs/design/notes/2026-12-29-dynamic-context.md#opportunity-dialogue)核同一发现的自主写法、建议和作者亲选。答复中明确的持续取舍或暂缓才分别按实际范围沿 21 或 22 处理，已办不重记。只试一稿、未答、作者拒绝设为长期规则与真正暂缓分别核跨会话结果。
2. 复用现有登记、等待、提交及恢复。核单题等答、多题逐一备题后按已读回执选定范围、顺序及依赖、仅补失败题、普通与正式题的权限隔离。换题要在同一事务内保留旧题、原顺位、当前输入与未发文字。部分作答、主对话插话、条件追问、答后停与答后写均依原问题及真实提交顺序接续。现有等待与确认职责完全迁移前不撤旧入口。
3. 沿 [20](direction.md#decision-read-review)、[22A](deferred-decisions.md#deferred-choice-review) 和 [22B、22C](deferred-decisions.md#withdraw-deferred-choice-review) 核无暂缓、新题、只改时机、真实重提、已解决、跨会话新提与原问答接回。按[船期必答与免打扰](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)检验查证、试读、按稿继续和真正决定。旧时机、未答和阅读都不能扩大授权。
4. B71、B42、B92 核真实请求中的可用字段、真实登记与答后输入、原文或取舍回读、成稿和作者额外操作。以实际 Tauri 验作者能否只选其中一项、改口、停止或重开后继续原委托。检查稿件原件和正式结果，防重复发题、越权入书与把已登记说成已答。示例静态检查不代签。

<a id="resolve-question-review"></a>

#### AU11-4 · 24 处理已有未决问题（2026-12-28 作者按方案 C 整体定稿；2026-12-31 方案 C 主体实施）

**2026-12-31 24 实施 checkpoint。** `resolve_author_question/v3` 已实现（`NovelApplication.QuestionAnswers`、`SessionHistory.supply_resolution`、`AuthoringAgent.settle_questions`）：应用绑定唯一已提交主输入（输入移除 `author_input_ref`，按 `supplement` 核实来源、运行、目标版本与提交身份）；说明按契约四段并改条件式拼入；结果按题分派——普通题 `answered`/`obsolete`（必填 reason）/`agent_decided`（必填 arrangement），附稿普通题只 `answered`/`obsolete`，正式确认题 `discuss_only`/`withdraw_confirmation`（必填 reason，原 discuss/obsolete 退役）；同批按题去重（重复或冲突整批 `invalid_question_resolution`），每题按合法结果校验必填与多余字段，保存答案时最多处理一道且不得清空最后等待；`summary` 逐题说明并给出剩余题，回执含 `resolved`、`remaining`、`source_refs` 与 `production_write_performed: false`。普通题候选现含 23A 附稿普通题（仍排除暂缓重提 `later_ref` 题）。未展示普通题的选项修正一并落地：应用在暂停、跳过与答题推进等实际呈现当前题的时刻记录 `presented_questions`（随等待快照保存，恢复重发时按新引用映射），从未展示且有选项的普通题才开放 `option_changes`（`effect` 只改影响说明、`replace_with` 原位换新答案并给新选项引用；已展示的题只能沿 23A 完整换题，执行时再核一次）。修正直接更新原题选项并重建选项动作，经 `question_resolutions` 事务更新已交付回执的 `author_question.options` 与 `available_actions`；该题仍等待、不计入 `resolved`，回执 `option_changes` 与摘要逐项说明。题目候选数据按实际展示状态标注「当前展示／已展示／已展示后跳过／未展示」，附稿题加「附稿仅讨论」。未实施：按已核委托移除 `agent_decided` 的资格收窄、已办题目的重复请求回查与对应上下文提示；真实模型与桌面实窗。

**已核事实。** 对照 [24 指令与条件反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question)和[生产、样本、方案及拟发原文](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#resolution-examples)。基线 `e24314b7`。百章 2,775 条请求中 14 次供给均为单稿正式确认分支，三次调用皆关题成功、没有正式写入。第 63、64 章明确改稿后模型选 discuss，后继仅六项查阅，交稿均被拒。第 24 章用 obsolete 后仍交出独立稿。普通题未展示选项调整尚待实现。不能用闭题回执或历史个案证明新方案有效。

**作者已确认方案 C。** 工具指令、动态可选项和反馈整体定稿。保留一次处理多题，应用绑定唯一已提交主输入，主创选原题及实际变化。普通题可按已核展示状态局部修正选项，23A 附稿普通题仍无正式效果。确认题分开只读讨论与撤去被取代的确认，直接改稿不先关题。迁移须同步核原件、展示及选项身份，避免双供给。第六组十项工具级指令均已定稿，尚未授权实施或签收，不改变 G1 的顺序。

1. 沿 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L53-L62)、[23A](#ask-author-review) 核一句话答多题、只答部分、前提失效、无关补充、试探与受托安排。按原意保留作者原话一次，区分主创选择。核同一调用局部改说明、仅换失效选项、新旧引用隔离、展示后必须完整换题、跳过与未发输入保护。新展示或同题冲突时不丢进度。
2. 沿 [23B](confirmation.md#delivery-confirmation-review)、[同稿修订](local-revision.md#revision-delivery) 和 [18B](local-revision.md#revise-prose-review) 对照[第 24 章](../VS00D-G-GAP-RECONCILIATION.md#L4026)与[第 63、64 章](../VS00D-G-GAP-RECONCILIATION.md#L4551-L4558)。作者可只谈、查证保留原题、要求改稿、明确撤去本次确认另派工作或直接决定。核真实后继工具、原文与手改版、真实修订关系、未改范围和新稿是否真交付。不得用解除只读限制、独立起稿或让作者重发代替。沿[已有委托切换正例](../VS00D-G-GAP-RECONCILIATION.md#L3098-L3100)保留同批不得扩权。
3. 沿 20–22C、23A、23B 及 27 核真实暂缓和业务决定已经办理时不重复处理，未决来源、稿件、各自版本和真实效果不串用。沿原会话事务核输入和登记回执同源、当前运行、同题冲突、断线恢复、临时草稿、改口顺序、跨会话与跨作品隔离。
4. 同 B71、B42、B92 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核真实动态声明、原话与选择在后继请求中的供给、取用和续稿。外部操作真实 Tauri 验未发文字、焦点、选项与顺序、回执和重开。不将“女儿不在家”扩成从未见过红印，不将主创安排当作者长期取舍。静态样例不替代真实验证。

<a id="bug-037"></a>

- [ ] **BUG-037** 题内答复的后端处理超时会记为明确拒绝，重连跳过原投递核对
  - 2026-12-29，基线 `e24314b7`。按[回执与失联](../../../docs/design/07-workbench-ui-contract.md#L302-L308)核现役题内提交。作者点选后，[工作台](../../../frontend/src/components/workbench/WorkbenchScreen.tsx#L358-L382)走 [author_choice](../../../frontend/src/lib/socket.ts#L300-L320)，前端等待最长 300 秒。[后端答复](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L144-L154)等待会话进程 30 秒。若超时，返回 [control_timeout](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L2446-L2457)。[提交后复查](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L2344-L2364)此时若已读到原提交就恢复回执，未读到时可能仍返回超时。处理尚未结束时，一次查不到不能证明未提交。
  - [Channel](../../../apps/novel_web/lib/novel_web/channels/workspace_channel.ex#L482-L502)按 error 返回，区别于浏览器端等待超时的独立分支。[发送端](../../../frontend/src/lib/socket.ts#L179-L201)将所有这类 error 交给桌面保存为 rejected。[重连](../../../frontend/src/lib/socket.ts#L130-L149)跳过 rejected，[原样再提交](../../../frontend/src/lib/socket.ts#L226-L250)也不选它。已确认的是分类和跳过逻辑。未实测迟到提交，无重复写入或丢稿的事故证据。与 [BUG-005](../VS00D-G-GAP-RECONCILIATION.md#bug-005) 的断线原样重试、[BUG-006](../VS00D-G-GAP-RECONCILIATION.md#bug-006) 的旧版提示不同。
  - 随 AU11 投递和正式问答复核。按原业务能否确定未生效分流，不能证明时保留原提交并回查，不以换号再发探测。沿同入口核控制超时后晚到成功、明确未收、暂存、业务拒绝与载荷冲突。另核运行中补充的实际超时先后，不将其直接计为已复现。真实桌面重开核投递、原题、手改和正式结果，不自动重派、不覆盖新版。未闭环前不签收这项恢复保证。
  - 2026-12-31，基线 `e3677290` 加本批改动。桌面将 `control_timeout`、`runtime_unavailable` 留在待核投递。主动原样重试先查原提交，已有收讫或暂存就恢复该回执。查无持久记录时先经原会话进程的邮箱确认此前交办有机会完成，再查一次。邮箱未能响应时继续待核。能正常响应的等待进程仍可明确确认未收到，作者可沿原提交再发。已有 Socket 与 Channel 测试实证修复前后的分流、保留同一手改和原编号、明确拒绝及冲突。本次没有实窗控制超时后迟到写入的证据，保留该验收项。
  - 同日作者确认[投递与编辑规则](../../../docs/design/07-workbench-ui-contract.md#L302)。主对话、补充和题内操作按作品、会话和投递号查询。新发拒绝已占用的编号，桌面只在明确未收后取回原件按原目标重试。题内草稿按原问题和动作绑定投递。编辑回到同文仍解除旧关联，相关附稿的手改同步解除关联，单纯阅读不影响。即时和重连回执共用结清规则。已退役全文比较、载荷指纹、重复发送冒充查回执的旧路径和对应重复回归。

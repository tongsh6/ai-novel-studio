# AU11 创作伙伴的自然引导与对话口吻

- 状态为 **todo**。当前范围见[自然对话的真实交付](#自然对话的真实交付)，系统级指令、规划与阅读工具的实施步骤见[从作者委托到后继创作](AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery)。百章观察及本轮系统性设计梳理已收尾。实施与实际验收仍待推进。
- 历史登记：设计（backlog，未开工）
- 观察范围：[主 Agent 的创作职责](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#主-agent-的创作职责)与[日常委托](../../docs/design/acceptance/author/AU-11-ai-guided-authoring.md#日常委托中的创作判断)。沿用当前主会话，历史的口吻专项不单独启动。
- 启动日期：2026-06-29
- 来源反馈：路由校准 + 消除「思考中」验证期间的真实观察——trivial 输入「测试」回应「测试已收到，系统运行正常。随时可以继续创作或讨论。」（系统诊断腔）
- 所属验收：`docs/design/00-vision-and-engineering-roadmap.md` §2 / §2.2（AI 引导式创作）；关联 `docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md`、`docs/design/02-dialogue-frame-and-micro-plan.md`（DialogueFrame.assistant_message）。


## 分文档入口

[全部子文档](AU11-creative-partner-conversational-voice/README.md) · [当前排期](../NEXT.md)

按本次操作打开下表中的原文。各步的进度、反例及验收记录随对应子文档维护，整体状态、共同约束和剩余范围仍归本任务。

**执行步骤**

- <a id="authoring-instructions-delivery"></a>[主创和后台的职责与请求](AU11-creative-partner-conversational-voice/roles.md)
- <a id="reading-tools-delivery"></a>[定位要写的章节和续读规则](AU11-creative-partner-conversational-voice/read-location.md)
- <a id="read-book-passages"></a>[从检索结果回到正式原文](AU11-creative-partner-conversational-voice/read-passages.md)
- <a id="read-session-source"></a>[回查本会话的原话和操作](AU11-creative-partner-conversational-voice/read-session.md)
- <a id="new-prose-instructions"></a><a id="chapter-title-review"></a>[独立起稿、写前章位与题名](AU11-creative-partner-conversational-voice/first-draft.md)
- <a id="bug-034"></a><a id="delivery-search-review"></a><a id="delivery-read-review"></a>[找回指定交付稿和手改版](AU11-creative-partner-conversational-voice/find-manuscript.md)
- <a id="revision-delivery"></a><a id="revise-prose-review"></a>[沿作者指定版本局部修订](AU11-creative-partner-conversational-voice/local-revision.md)
- <a id="ask-author-review"></a><a id="resolve-question-review"></a><a id="bug-037"></a>[创作问题、未决事项和答复恢复](AU11-creative-partner-conversational-voice/creative-questions.md)
- <a id="delivery-confirmation-review"></a><a id="planning-confirmation-check"></a>[原件的正式确认与答后接续](AU11-creative-partner-conversational-voice/confirmation.md)
- <a id="accept-delivery-review"></a><a id="bug-036"></a><a id="discard-delivery-review"></a>[正式采用、舍弃及后续查证](AU11-creative-partner-conversational-voice/author-decision.md)
- <a id="decision-read-review"></a><a id="decision-record-review"></a><a id="decision-revision-review"></a><a id="decision-withdrawal-review"></a>[作者取舍的查阅、记录、修订和撤回](AU11-creative-partner-conversational-voice/direction.md)
- <a id="deferred-choice-review"></a><a id="withdraw-deferred-choice-review"></a>[记录、改期和撤下暂缓事项](AU11-creative-partner-conversational-voice/deferred-decisions.md)
- <a id="append-prose-review"></a>[末尾续写与两次接续](AU11-creative-partner-conversational-voice/append.md)
- <a id="rewrite-prose-review"></a><a id="new-prose-rewrite"></a>[整体重写和新稿首次交付前自修](AU11-creative-partner-conversational-voice/rewrite.md)
- <a id="format-prose-review"></a>[只调分段时的主创操作](AU11-creative-partner-conversational-voice/formatting.md)
- <a id="bug-035"></a><a id="verbatim-review"></a>[原样登记作者内容](AU11-creative-partner-conversational-voice/verbatim.md)
- <a id="profile-only-delivery"></a>[作品定位与读者简介](AU11-creative-partner-conversational-voice/profile.md)
- <a id="book-plan-delivery"></a>[全书大纲与开放结局](AU11-creative-partner-conversational-voice/book-outline.md)
- <a id="volume-plan-delivery"></a>[卷纲和卷内分章的修订](AU11-creative-partner-conversational-voice/volume-outline.md)
- <a id="chapter-plan-delivery"></a>[一章的场景安排](AU11-creative-partner-conversational-voice/chapter-outline.md)
- <a id="structure-tool-review"></a>[独立目录提案](AU11-creative-partner-conversational-voice/structure.md)
- <a id="outline-directory-handoff"></a>[目录与章纲共同决定](AU11-creative-partner-conversational-voice/outline-structure.md)

**协同核查与共用要求**

- <a id="chapter-self-check-delivery"></a><a id="handoff-integration"></a>[完整章稿自检、修订与同版交付](AU11-creative-partner-conversational-voice/check-and-deliver.md)
- <a id="authoring-tool-handoffs"></a><a id="four-layer-handoff"></a>[跨组委托、改口和四层协作的验收](AU11-creative-partner-conversational-voice/authoring-cases.md)
- <a id="planning-tools-delivery"></a>[规划工具的共用约定](AU11-creative-partner-conversational-voice/planning.md)
- <a id="prose-tool-review"></a><a id="author-collaboration-review"></a><a id="delivery-tool-review"></a>[创作、问答与稿件处置的共用范围](AU11-creative-partner-conversational-voice/tool-boundaries.md)
- <a id="scene-language-review"></a><a id="story-analysis-review"></a>[专项审读、时间分析与查证](AU11-creative-partner-conversational-voice/story-review.md)

**原阶段记录与证据**

- <a id="longform-authoring-review"></a>[系统与工具的原始裁决](AU11-creative-partner-conversational-voice/decisions.md)
- [自然创作的早期观察](AU11-creative-partner-conversational-voice/observations.md)
- [原第 1 至 7 节的方案与验证边界](AU11-creative-partner-conversational-voice/initial-plan.md)

## 自然对话的真实交付

**2026-12-26 作者确认全书大纲默认引导但不强制。** 后续与 VS-00G 首个承重创作纵切共证：空白作品可直接开写，主创可在自然需要时引导简纲/详纲、逐步完善与协商方向；未获作者确认的建议不是正式大纲，当前作品方向及适用规则供给由应用负责。以真实作者交流和实际交稿/写入/后继读取验收，不增加固定问卷、规划前置或强制提问。当前百章观察期间只记录，不启动应用实现。

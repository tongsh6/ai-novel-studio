# AU11 · 卷纲和卷内分章的修订

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="volume-plan-delivery"></a>

## 作者要的结果

**四层落实与验收**　第二卷已有分章稿与作者手改，只调整第三项。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创保留卷内因果和其他安排，区分卷蓝图和分章表。 | 第三项改到位，其他条目及作者保留的细节不丢。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [03B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#volume-outline-instructions) 按卷级意图给合法字段，沿 [01](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344) 或 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 取得所指版本。 | 蓝图与分章参数不混用，卷内序号不作实际章节身份。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 给指定卷、规划版本、已有手改及上下文，缺片先续读。 | 跨卷同名和两份草案并存时，第三项仍定位到作者指定的一版。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 按整份卷内规划一次决定，核 [确认](confirmation.md#planning-confirmation-check) 及提交期间另一处手改。 | 换版不覆盖新内容。入书只改变该卷规划，不生成正文或正式章位。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　逐条比较改前改后整卷及应用目录，重开确认第三项、其余手改与正式章节数量。

只改作者指定卷内分章稿的第三项，保留其余条目与手改。

## 从哪里开始

先区分卷蓝图与整卷分章规划。对照 volume_plan 的目标、原件和实际局部修改。卷内序号只在该版规划内使用。

<a id="bug-041"></a>

- [x] **BUG-041** 整卷大纲的查阅、续改和采用不能始终沿用同一次手改。2026-12-31 静态核查，基线 `e3677290` 加当前 G1 工作区。与[正文同文来路](find-manuscript.md#bug-040)不同，结构稿[已经逐次保存来源](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L583-L624)。
  - **查阅。** [运行中的作者补充](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L974-L985)带自己的发言引用。[查稿工具准备](../../../apps/novel_application/lib/novel_application/session_history.ex#L276-L277)只接到附稿。[卷稿默认版](../../../apps/novel_application/lib/novel_application/delivery_read.ex#L302-L334)要同时匹配整份规划和运行的首条投递号。补充的提交号与[首条投递](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1677-L1686)不同，已随补充明确提交的卷稿也可能失去默认所指。
  - **续改。** [工具参数](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L153-L182)只收原稿引用和改动项。[供给检查](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L400-L420)只核到交付原件。[没有随消息附稿时](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L209-L252)优先沿用[汇总手改](../../../apps/novel_persistence/lib/novel_persistence/interaction_repo.ex#L53-L82)。两次改动不同，作者指定旧版只改第三项时，即使先读对旧版，续改也可能把后来那版其他条目带进来。
  - **采用。** [正式决定的版本选择](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1052-L1080)对结构手改按完整值反查，必须恰好命中一次。两次同值会使这个分支拒绝绑定。以上为已核代码路径，尚无实窗错改或误采用证据。
  - 沿[整卷稿真实产品用例](../../../apps/novel_application/test/novel_application/authoring_agent_test.exs#L6223)复验。该用例已保护同文附稿的首发查阅。补充、指定较早版本后续改、同文再提交的正式决定须分别保留真实出处。仅在所指确有歧义时让作者选择。一次只改指定条目，正式目录不随规划变化。
  - 2026-12-31，`e3677290` 加本批工作区。运行中随消息附整卷按本次投递选版，25B 与 03B 共享版本引用，正式处理从所选提交还原。退役裸稿号覆盖为汇总手改、按整份规划值反查与按运行首发号认补充的分支。差异展示跟随实际底稿。原用例让后一次手改另写「卖掉挂钟」，先复现未授权的第三项被带入，修复后跨会话沿较早稿只改第十二项，第三项保留「把表拨慢一刻」，此前修改和本轮修改的标识、整卷决定与正式回读均通过。
  - 同批 Tauri 与 Splash 实窗，合成作品《落潮邮局》，会话 `aa02878c-4791-4ba9-b2f6-4e56fc2a208a`。首次只交卷稿，明确要求确认后复用该原稿。随运行补充提交第一项「蓝绳」版，随后题内提交「红灯」版。实发 `log/llm-calls/dev/2026-12-31.jsonl` 第 203、205、206 行读与改均指向蓝绳版 `delivery-version:722178710e52599820c4295d`，只提交第三项。确认题区分此前和本轮修改。采用第二稿 `art_mybb1vdl_zo` 后正式卷名及三项逐一与交付一致，没有引入红灯版，原目录仍为一卷六章六场。

## 验收与反例

整卷一次决定，原位置和正式章节数量不变。重开核作者手改与改后的分章内容。

沿[三级规划的共用步骤](planning.md)与[正式确认](confirmation.md#planning-confirmation-check)推进。

# VS-00G · 事实、伏笔的工具与修订共用要求

[总任务](../VS-00G-fact-inventory-run.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="plot-tool-review"></a>

#### G6 四项工具定稿及实施与验收（2026-12-27）

**四层落实与验收**　用“物归原主”同时查证言和读者期待，作者只决定其中一件。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创把人物说法、真实事件和可能解释分开。 | 原文没揭示答案时保留未知，不因题名相同并成一个结论。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09I](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-plot-facts) 和 [09J](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-foreshadowing) 分查，[12A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-plot-fact) 和 [12B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-foreshadowing) 分交。修订先定位同一正式条目。 | 先限定类型再翻页，首个混合页只有另一类不能误报查无。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 逐项显示出处、原件版本、可用范围与分片覆盖。 | 选中事实稿或手改后，不抢占另一项修订目标。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 作者可分开处置。按独立结果回报，已办项不因另一项失败撤销。 | 采用事实后悬念仍开放，重复返回不重复建档。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　用同词不同类、部分采用和换版三种操作，查两类正式资料及后继正文。共用结果分别回到[事实](G6-facts.md)和[伏笔](G6-suspense.md)任务。

**2026-12-27 作者确认 09I、09J、12A、12B 的[完整工具级指令、参数及条件分支、结果解释和 17 条条件性提示](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-and-foreshadowing-instructions)整体定稿，实施 todo。** 第三组原 25 项指令全部定稿。当前仍沿 `read_archive` 的 `foreshadowing` 合查及 `propose_world_setting` 分类交稿。以下步骤承接本节两个原有场景，验证 Application 实际供给、执行和作者看到的结果。原有前置依赖和百章观察排期不变。 [事实与伏笔的正式修订](#plot-material-revisions)与 [B101 §6.2](../B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison) 联动，不改变 12A、12B 的新增职责。

1. 先用“物归原主”核真实选择。问原句回原章，核单列证词用 09I，找留给读者的问题用 09J。仅要分析时不交稿。当前生产仍合查两类。核定分查后，先按书和类型限定，再查词、定点和续读。首个混合页只有另一类、相似标题、单条分片和换版重查都要看真实覆盖，不串作品、会话或工具。
2. 同一原段分别拟 12A 证词和 12B 疑问，核两份稿的类型、来源、各自确认范围及重开效果。让作者只决定其中一份，另一份与原章不变。以作者已定的前史、尚无原章的新构想、未采用稿和被否定的说法核[取材差异](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-plot-fact)。12A 仅在应用已明确绑定足以支持事实的作者原话且未另用材料时允许空数组。未绑定且没有可选依据时先提供查证入口。12B 可用空数组提未另取材的新构想，明确尚未写入。
3. 依据当次真实能力核有无底稿、稿外说明、只交稿或随稿发问。核对实际声明、允许的参数组合、执行结果和[条件提示](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-tool-feedback)，仅在真实命中时反馈。核手改原件保留、问答失败不重复交稿、未知结果先查回、旧正式条目不能靠新增覆盖。沿 [VS-04](../../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)确认实际写入及作者可见回执。
4. 按[四个时机](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-tool-hooks)复用上文真实 Tauri 场景。分别核当前已给材料、应用补充、主创查证后实际收到的原段和新稿。用院门、阿禾见药和旧砣对照早章未泄露、短疑问已回答、长线仍开放。移章后重核，不能把作者停止追踪当回收。首期 Hook 不新增执行器。

<a id="plot-material-revisions"></a>

#### G6 · 已生效的关键剧情事实及伏笔与悬念分别修订（2026-12-28）

**按作者确认的[三项正式资料修订分工](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#formal-entry-revision-scope)，G6 承接的[关键剧情事实修订指令](G6-fact-revision.md#plot-fact-revision-delivery)与[伏笔与悬念修订指令](G6-suspense-revision.md#foreshadowing-revision-delivery)均已整体定稿，实施 todo。** 与 [B101](../B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison) 复核真实修订目标和直接维护分工。复用[原 G6](#plot-tool-review)的正式读回、交付、手改和实际处置路径，不将 12A、12B 扩为修改操作。

1. **关键剧情事实。** 从 09I 和第 17、77 章对照找准原条及其出处。核同一事件的原意整理、证言收窄、已定但未写的前史和作者改定。只改事实条目，不动原章、人物经历与另一独立疑问。无据不能把“报秤的姓韩”坐实成韩无忧在场。
2. **伏笔与悬念。** 沿 09J 及木柄内侧原例，核只改同一线索、保留作者已定条件和手改、允许尚未写出的设想。已埋和已回应须另查实际文字，不因改档替作者选定谜底或宣布回收。与事实同名时分别验证两个目标不会串用。
3. **共同验收。** 沿本节 G6 真实桌面标准和 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 核正式原条、提案、确认、回执、换版、独立出处及跨会话续写。定稿职责不代表已授权新增写入或已补齐实证。

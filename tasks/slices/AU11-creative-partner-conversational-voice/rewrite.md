# AU11 · 整体重写和新稿首次交付前自修

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="rewrite-prose-review"></a>

#### AU11-4 · 18C 整体重写（2026-12-28 整体定稿）

**2026-12-31 实施 checkpoint。** 现役整章替换已沿 [G1](../VS-00G-fact-inventory-run/G1.md#g1-formal-prose-review) 先还原实际各场，再复核交稿。独立工具、正式多场自修与实窗仍沿下列步骤核。

**四层落实与验收**　作者要求重写整章并保留一句，另验 [17](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) 新稿首次交付前整体自修。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创在原委托范围内重构，能局改时不擅自扩大到整章。 | 多场顺序、指定原句与留空意图保留，作者只看到可交付版本。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [18C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose) 针对已读整版。首次交付前沿原稿 [自修](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-rewrite-proof)，与 [18B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose) 共用修订次数。 | 漏页能补读。新稿自修不另开独立稿，已交后修改有新的真实来由。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 标明拟建与正式章、各场归属、已提交手改、页覆盖及最新待交版。 | 同名分支不混页，改后按实际成稿复核受影响判断。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 执行前核整写资格和底稿，保护原件。到两轮上限仍核最后一版。 | 不得换引用重置轮数。没有合格版时说明缺口，不用旧稿冒充。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　以两页多场稿先局改再整写，对照正式章与拟建稿。串起请求、覆盖、自检和唯一交付，重开查保留原句与场次。

**原设计已定，按交付衔接调整的[18C 说明](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#rewrite-prose-handoff)已整体定稿。** [18C 说明、参数、动态选项和结果](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose)及[八组实际形态示例](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#rewrite-prose-examples)按定稿承接。沿 [B92 读回与重交](../B92-creative-capability-effectiveness-audit/tool-evidence.md#whole-rewrite-samples)、[18B 范围保护](local-revision.md#revise-prose-review)和现有同章事务核验。本次只确认设计，下面的实施及真实桌面验收尚未完成。G1 排期不变。

1. 先核同一实际请求中每项整稿能力所指的真实版本、读页覆盖、题文资格和将来采用的范围。用第 27 章两页原件、额外设计字段与第 100 章拟建稿反例，对照漏页、同批未回执、多版混页、作者手改、指定旧稿、跨会话原件与已处置稿。不能把“通读后只改一句”、有明确选区或局部操作失败扩大为整章。能按需补证，不要求作者提供技术编号、额外确认或逐章规划。
2. 真实 Tauri 展示原件、整份稿件与确认范围。核正式章单正文场、多个有正文的场及其间空位、未入书新章稿、原空章首稿、追加稿和单份替换稿。重点核场引用、原归属、原序、空位和完整同版范围，缺场或题文有一项不能办时不部分交稿。原章和旧稿保持可回读。试写、重写后复用、补正、取消、等待、结果不明及按真实授权一次生效都须按原记录核实。
3. 随 B71、B42 核动态声明、真正返回的原文、后继调用及回执，沿 B92 核作者所选视角、要保留的动作、手改或原句、新方向和已读后文的影响。对照作者能否直接继续打磨，正式采用后下一场是否接住新版本。多场的原执行路径及[现工作台效果](../../../frontend/src/lib/candidateDecision.ts#L147-L156)同验，静态示例不代签真实模型或产品结果。
4. [18C 接入自检的十一组声明与回执](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#rewrite-handoff-cases)已定稿。已读全与获准整写分别核实。对照单正文、正式多场、手改和追加稿等输入范围。检查先报待交，主创复核后才出现真实原件。仅待交整写自修免重复选择，只需改一句时沿 18B 处理。用前一版错误和新版原文核全章视角、保留句及后文承接，不能以工具调用成功代签。 [17 本次新稿整体自修](#new-prose-rewrite)沿独立起稿的原范围核实，不改用正式章替换。

**2026-12-29 静态复核，基线 `e24314b7`。** 第 27 章同文 9,319 字符重交和后续局改失败转全文、第 100 章拟建稿误用正式章入口均已按真实请求查回。按[18C 定稿声明与验证边界](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#rewrite-handoff-proof)核 11 例及 256 份参数、现行领域层多场归属与空位保护。后续验证原稿已读全不能取得额外授权，单场与多场的真实声明、局部退回和正式效果需分开核实，尚未接入运行时或实窗验收。

<a id="new-prose-rewrite"></a>

#### AU11-4 · 17 新稿首次交付前沿 18C 整体自修

**todo，2026-12-30 作者确认[方案 C 的适用范围](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-authority-question)。** [工具级指令、可选项和结果](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-prose-rewrite)同日整体定稿。沿[同版交付步骤](check-and-deliver.md#handoff-integration)实施，继续由[17](first-draft.md#new-prose-instructions)保留原请求、[18C](#rewrite-prose-review)改原授权内的本次新正文，[自检](check-and-deliver.md#chapter-self-check-delivery)只收判断。未实施。其他交稿与正式作品权限不变。

1. **先从同一位置核真实来路。** 用[第六章弟弟视角](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-rewrite-case-1)对照一句越界、整篇依赖姐姐内心、只缺结尾。核 Application 当前准备结果、同一主创实际取得的完整合并稿、原问题与本次可用范围。原委托只能沿稿改时，按[第 62 章误交反例](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-observations)核实不能把错误的新建调用变成新授权。不增加额外审批、整写原因字段或关键词分类。
2. **沿当前版接续。** 核原试稿准备、原样请求交付、参数补正与已交付后再改的区别。对照[空章、指定原句及随稿确认](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-rewrite-case-2)、[空场先局改再整体修正](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-rewrite-case-3)。确认不重复选位、报设计或发题，既有场、手改、指定原句和原交付选择保留。两份同名备选、作者改口、仅授权局改、中断换版或未知结果时不误选或另起。整份更新后逐一核原问题，跨工具共用两轮，到限仍复核。
3. **交出去再读回。** 实际 Tauri 原对话只出现一次这份新稿或填空稿，25B 能读到最后审过的原件，按原位置还原整章，确认指向最终版本。仅看稿不发题、不入书，正式采用另核。随 B42、B71 核同源请求和结果，随 B56、B92 核读者视角、留白、前后因果、作者是否重复委托及下一章是否接住有效方向。

**静态核查。** [六份声明与三次拼合](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-rewrite-proof) 已在 `e24314b7` 上核对。仅限拟议输入、回执示例和现行正文拼合，不能据此标记已实现或实窗通过。

# AU11 · 只调分段时的主创操作

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　用 18D 只调整分段，跨页也保留换行以外的原文。与 [B90 排版任务](../B90-application-formatting-capability.md#format-tool-delivery) 一起核对自检过的预览、正式采用和重开后的正文。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="format-prose-review"></a>

#### AU11-4 · 18D 只调分段（2026-12-28 整体定稿，独立入口未实施）

**2026-12-31 实施 checkpoint。** 现役分段预览沿 [G1](../VS-00G-fact-inventory-run/G1.md#g1-formal-prose-review) 接入交付前复核。分段自修、独立工具及专项实窗仍由本步承接。

**四层落实与验收**　主创只把一段过密的对白重新分段，下一页接着同一句。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创选择断点，原文内容由应用保留。 | 即使有错字也不擅改，页边界不被写成自然分段。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [18D](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose) 只给合法分合位置，预览形成后沿 [同版交付](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)。 | 工具不要求重抄全文，不能借分段修改题名、空格或措辞。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 给已入书章的同版段落、跨页衔接和当前预览，变更后更新检查范围。 | 作者提交手改后先对准新版，旧断点不可转用。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 核授权范围、非换行字节及交付版本。采用由真实决定触发。 | 失败不改原件，已采用重放不重复插入换行。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　随[B90 排版](../B90-application-formatting-capability.md)核模型输入、预览、检查回执、交付和重开。按非换行字节与预期断点两方面分别比较。

**原设计已定，按交付衔接调整的[18D 说明](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-prose-handoff)于 2026-12-30 整体定稿。** [18D 工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose)与[四组声明和两组异常回执](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-prose-examples)按定稿承接。沿 [B90 §8](../B90-application-formatting-capability.md#format-tool-delivery)保留已有正式章及真实预览、采用、历史和维护的完整义务。G1 排期不变。原实施与真实桌面验收步骤保留。

1. 用“只调整第三章分段，不要改字句”从真实对话核实 07 的可发现性、完整同版供给、选中位置的真实读页和后继声明。查到位置仍由主创判断是否要改。无分段委托、只问读感、缺页、已有普通读页、旧版位置和无合法位置分别核对。不让模型重填章节哈希、字节坐标、全文或版本。目标与已选章节冲突须核实，不凭最近读过的章或同名稿改投。
2. 对照对白换人、故意连读、揭示前留白、重复句、空格、引号、已有多种换行和多场。核 0、1、2 的结果与未选处保真，同号跨章、漏读、重复或非法位置不产生半份方案。原文无需改变时不为验收制造变化。验证已生成方案、只阅、随稿问答、预览未成题、正式采用或舍弃、版本变化和重做方案，具体证据随 B90。
3. 由 B71/B42 核模型实际请求及下一次消费，真实 Tauri 核作者能否辨认应用生成的预览、选择和正式结果。不得将“能调工具”当成“分段更合适”。原件、手改、文案和授权沿当前工作台，不新增独立卡片、后台评判或发布路径。
4. 按[18D 七组声明和两组异常](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-handoff-cases)区分首次提交、同请求自修和作者读后重做。07 的位置与 18D 逐项配对，同次待交仅从正式原文重建完整计划，原选择保留。核实前次保留、新增和恢复原状的三处变化与授权。自检结果不授予改字权限，作者只看到实际交付的预览。

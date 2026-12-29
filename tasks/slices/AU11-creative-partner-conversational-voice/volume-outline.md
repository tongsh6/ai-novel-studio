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

## 验收与反例

整卷一次决定，原位置和正式章节数量不变。重开核作者手改与改后的分章内容。

沿[三级规划的共用步骤](planning.md)与[正式确认](confirmation.md#planning-confirmation-check)推进。

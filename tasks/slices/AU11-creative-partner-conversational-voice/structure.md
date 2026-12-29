# AU11 · 独立目录提案

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　19 用《旧墙》验建空章、留位置和调序。只要目录就不交分章表。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="structure-tool-review"></a>

#### AU11-4 · 19 独立目录提案（2026-12-28 整体定稿，现行入口未切换）

**设计已定。** 依[19 工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure)、[八组声明与原目录对照](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#structure-tool-examples)及[已确认的试拟和一次新增](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L963-L967)承接。G1 队首不变。第五组原六项具体指令均已确认，自检结果提交的具体指令同日确认。以下实施和真实桌面验收尚未完成。

**证据与边界。** 基线 `e24314b7`。[B93 历史首场纠偏](../B93-nonlinear-authoring-coordinate.md#L9-L15)有把卷位当章位、位置和对象别名混用、普通目录稿与共同预留混用的实际反例，后续首稿能力已另行改进，不能把旧错误率沿用到当前工具。只读复核 [B92 百章作品](../B92-creative-capability-effectiveness-audit/tool-evidence.md#prose-tool-100) 在 12 月 24–28 日现存本机日志，按作品筛选全部物理请求的实际声明，调用只取对应响应顶层。命中 320 个提供 `propose_structure` 的请求，未见调用。12 月 25 日第 11 行的声明提供九项原操作，当次回复实际准备章工作设计。与[早期分段取样](../../../docs/design/notes/2026-12-26-tool-instructions.md#tool-propose-structure)的 315 次按不同窗口保留，不能推断作者有独立调目录需求或已经实测目录交付。

**四层落实与验收**　用《旧墙》对照只留位置、新建有名空章、改名和跨卷调序。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创分清实际目录与卷内规划。只要目录不附加剧情安排。 | 空章可见且无正文，预留位置不伪装成已写成的章。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [05](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure) 读结构，[19](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure) 只提交目录变化。需要章纲共同决定时沿 [联合](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#outline-structure-words)。 | 同一位置不要求重复提供同一题名。独立提案与内部试排不可混用。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 给当前目录版本、章与位置的区别、相邻参照和本次合法动作。 | 跨卷移动后能识别新的位置和原章身份，不把卷位置当章位置。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 按真实结构与授权一次提交，保留原章正文和来源。 | 失效时不误移其他章。取消试排无正式变化，重试不重复建章。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照预览、真实目录、重开阅读和下一次选位，核作者没要分章表时未创建规划稿。

1. 先从 05 的同版结构定点页及应用层的真实后继请求核查。授权对象、空位、可插入处、正式父级与拟建对象分开。空书一次创建卷章场、已有卷留三处空位、填已有空位、已有章改名及单独结构试拟都要由原结构执行能力承接。保留纯讨论、只改纲、按 17 直接起稿、未采用稿改题与正式空章直接纠错。没有新增语义判意、独立发布或先采纳目录的固定步骤。
2. 以相同目录对照整位前移、移内容留空、交换、跨卷章移动、撤出留空或收位、恢复对象与单独收空。核原对象、子结构、历史、空位、现行阅读顺序、未知章号、实际影响和重新取用。联动检查试拟不占位、原样交付、经授权字段调整、预留依赖、无效引用、缺页、目标变化、冲突回滚和重复处置。对照同案多项及需要单独决定的方案，不把上层目录变化当成故事事实或正文改写。
3. B71/B42 对照模型的实际声明、已读页、响应和原始回执，B92 核真实阅读及作者负担。真实 Tauri 核作者看到的预览、手改与确认效果，采用或舍弃后重开核 05、07、25、阅读和导出。沿 B64、B67 核调序后的依据适用性。目录顺序变动的技术事实由应用提供，揭示时机、人物知情和前后文是否需要调整由主创说明，不能自动改正文。

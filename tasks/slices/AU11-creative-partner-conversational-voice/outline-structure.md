# AU11 · 目录与章纲共同决定

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　03C 与 19 对照简单插章和跨卷试排。一份联合稿按同一决定生效，下一次起稿不重复建章。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="outline-directory-handoff"></a>

#### AU11-2 与 AU11-4 · 一章的位置和章纲一起决定

**四层落实与验收**　作者希望新章连同位置和章纲一起定，另有一次只要求试排。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创辨认必须共同决定的范围，保留只改目录和只改章纲的选择。 | 无需作者拆开答两次。只试排不产生正式效果。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 按 [联合](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#outline-structure-words) 处理，简单插章由 [03C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#chapter-outline-instructions) 一次提稿，复杂结构由 [19](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure) 同案试排后交接。 | 试排不发题。一次完整预览含两项效果，补问只认最终原件。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 提供同版结构、合法章位、唯一章纲目标、题名和作者手改。 | 跨卷、空位及已有空章能区分，刷新后无效试排不再可选。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 以一个决定核两项效果，采用共同提交或回滚。 | 其中一项失效不落半份，舍弃不残留章位，重放不重复建章。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　分别走简单插入和跨卷试排。核手改、题面、失败回滚、重开目录与章纲，随后起稿定位到同一章。

**todo，2026-12-30 作者确认方案 C。** [03C](planning.md#planning-tools-delivery) 与 [19](structure.md#structure-tool-review) 保留同一份联合预览、一次处置和共同成败的既定要求。[已定协作边界和现状](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#outline-directory)归本处承接。普通插章或填空连同章纲由 03C 一次提稿，复杂目录先沿 19 内部试排再选整份效果。两者都不直接生效。[声明、动态选项及结果](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#outline-structure-words)同日整体定稿，尚未实施。当前 G1 与 AU11 顺位不变。

- **已核到哪里。** `e24314b7`。按[原请求与现有纯业务入口](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#outline-directory-facts)核《旧墙》只建空章却交了分章规划的反例，和模拟插入、原位填空、已建章改名修纲、手改与版本失效。当前能预演一份联合稿，不等于新入口已能实发。清空唯一章纲后仍有结构变化、重新准备相同内容会得到另一个目标，均保留为原流程对照，未签收桌面或数据库结果。
- **第一步。** 先在同一实际卷的委托中对照只看规划、只留空位、只建有名空章、为已有章拟纲、插章和定纲必须一同决定。核完整结构和相关定点供给、实际选项与失败后的可用读法。明确要求的是目录时不让 03B 代办，纯章纲不创建目录。按已定分工保留原有合法复杂组合，不能因新声明更短就丢掉原能力。
- **完整验收。** 沿 [23B](confirmation.md#delivery-confirmation-review)、[25B](find-manuscript.md#delivery-read-review)、[27A](author-decision.md#accept-delivery-review)、[27B](author-decision.md#discard-delivery-review) 和共用采用事务核同一章、同一版本及手改的全部效果。真实 Tauri 原对话和共享阅读能辨认插入、填空、顺延、规划及正文差别。核同名跨书、调序导致不相邻、空位被占、章纲被清空、作者只要一半、舍弃、回滚和结果未知。重开后 05、01、07 分别对上正式位置、章纲和未写正文，17 首次写入沿已建空章，不重复创建。随 B71、B42 核实际供给，随 B92 核下一章信息揭示与作者是否还得替模型纠正。
- **方案 C 的实施顺序。** 沿[七组声明和原件](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#joint-tools-examples)，先核同卷插入与已有空章，题名只给一次，读结构后才给有资格的联合目标。再验证 19 同案试排交接 03C，一份完整交付、一次确认、真实采用和重开。区分只试排和另可单交的资格。原件引用、试排引用、正式对象和联合选项不能互换。保留《旧墙》只建章的反例。作者只改拟建章名的最小表达已确认，不靠重抄章纲补齐缺项。
- **静态核查。** 见[参数与业务预演对照](../../../docs/design/notes/2026-12-29-authoring-interaction-review.md#joint-tools-proof)。`e24314b7` 已核样例参数、插入与填空、跨卷和拟名修改。手工对应业务参数不能证明新工具已经接入，仍按上方完整范围核实际采用与作者读回。

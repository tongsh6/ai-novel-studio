# AU11 · 从检索结果回到正式原文

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　06 找到十章前的情节，07 续读同版原文。跨页不漏读，摘要不给改稿资格。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="read-book-passages"></a>

**四层落实与验收**　从十章前的一句线索找到正式原段，再读到下一页。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分搜索命中、原文和推断。 | 片段未命中不宣称全书没有，人物的说法不自动成为事实。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [06](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-prose) 定位，[07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 读原章。后续页只传本工具返回的 cursor。 | 命中后能抵达对应原段，读末尾、选段、整章分别取得适用范围。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 保留写作目标、所读章版、已读范围及剩余页。 | 核实发续读前后仍以原章取材，跨页无漏段或重段。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 应用适配底层分页并核作品、条件、版本及权限。 | 正文换版不拼旧页。只读摘要时不能开放正文替换。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　让关键动作跨页，查观察原文、下一请求实际引用和续文。再改来源后续读，复核提示与重新取回的段落。


| 作者场景 | 第一步与接续 | 验收与反例 |
|---|---|---|
| 06 不知章节，07 核正式原文 | 先用第 17 章买秤与[第 77 章回用](../B92-creative-capability-effectiveness-audit/creative-value.md#hook-evidence)对照。沿正文命中、同查询续页和真实章内片段核源，最新作者发言后读准所改正式版 | 验十章后仍有命中、换词、版本变化、选段、末页、排版、工作设计和整章多场。片段不授整章改写，已交未入书的稿改查 25B。保留[已知误传选位字段与续查缺口](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1977-L1982) |

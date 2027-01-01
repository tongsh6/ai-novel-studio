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


**2027-01-02 G1 合批实模发现与导航 checkpoint。** 原始 HTTP 请求/响应及后继工具回执 `log/llm-calls/dev/2027-01-02.jsonl` 36–39：模型以不真实的 chapter_id 三次调用（均 unavailable），随后以实际章号/真实 UUID 读回第4、3、5章。现行 06 检索只返回 `chapter:<uuid>`，多章目录也未提供每个真实章的直接读参数，未完全承接 [17.3 定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter)。实施：沿 `AgentTools.search_observation/3` 与目录观察投影复用 `MaterialSource.chapter_path/1`，由应用按检索或实际目录对象给出可直接调用的 chapter_source；空位不冒充章，原 facts/source_refs、写作目标和版本资格不变。工具说明和读不到章的反馈优先使用已确定章号/实际导航；不强制先读目录、不加关键词或新的对象身份。Proof 复用真实档案/检索测试核直接参数回读、空位和异书隔离，并更新既有历史消息的实际编码断言；后端全量 754 tests/0 failures（既有测试数不增）、编译无警告、架构与格式检查通过，借用现有开发库 Sandbox 回滚；实际原生、cursor 统一续读、跨页同版覆盖仍待本任务完整验收。

| 作者场景 | 第一步与接续 | 验收与反例 |
|---|---|---|
| 06 不知章节，07 核正式原文 | 先用第 17 章买秤与[第 77 章回用](../B92-creative-capability-effectiveness-audit/creative-value.md#hook-evidence)对照。沿正文命中、同查询续页和真实章内片段核源，最新作者发言后读准所改正式版 | 验十章后仍有命中、换词、版本变化、选段、末页、排版、工作设计和整章多场。片段不授整章改写，已交未入书的稿改查 25B。保留[已知误传选位字段与续查缺口](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1977-L1982) |

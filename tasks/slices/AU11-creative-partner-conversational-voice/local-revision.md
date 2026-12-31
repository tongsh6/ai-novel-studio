# AU11 · 沿作者指定版本局部修订

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　18B 沿同一底稿保留手改和选区外原文。对照第 44、96 章，题文同稿、两处漏改分别复核。专项审读按需进行。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="revision-delivery"></a>

### AU11-4 · 同一稿的修订与交付

**2026-12-27 作者确认。** 从独立 Hook 候选中移除 01。以下需求由原有修订与交付能力承接，随本项审查 17、18、25，实施与真实验收待完成。具体参数及组合方式仍沿[原工具设计](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)审定。取证基线和反例见 [B92 §26.4](../B92-creative-capability-effectiveness-audit/creative-value.md#revision-comparison-audit)。

| 作者要完成的事 | 从现有入口先查什么 | 交付判据 |
|---|---|---|
| 改章名，同时改正文 | 第 37、44 章。对照[修订输入](../../../apps/novel_application/lib/novel_application/prose_input.ex#L18)及[实际处理](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L428)，核同一委托的两项修改能否落在同一份合资格的稿上 | 作者看到一份同时改对标题和正文的稿。无需作者自行拼接，不扩大正式章的改名权限，不要求每次只能有一次工具调用 |
| 沿指定版本继续改 | 第 21、77 章。对照作者指定稿及手改、读回原件、修订来源和后续实际交付，核连续修改有没有退回旧底稿 | 保住仍有效的修改，未获授权的部分保持原样。作者明确换底稿、撤回改动或要两种写法时尊重该选择，不按章号或时间自动合稿 |
| 读到准确的交稿说明 | 用第 77 章第六稿及单稿漏改反例，核实际交付的文字、回执、主创后继请求和答复 | 准确说明交的是哪一份、改了什么、还缺什么。只交稿不能报成已入书。确需正式采用时另核授权和读回 |

沿原工作台从作者的自然委托到读稿、反馈、接续和重开验证。保留原有版本对照。B92 复核作者是否仍被迫返工，B71 核同源实发和回执。本次不新增独立对照任务、自动合稿或拦截。

<a id="revise-prose-review"></a>

#### AU11-4 · 18B 局部修订（2026-12-28 整体定稿，未实施）

**四层落实与验收**　作者在乙稿手改版圈定几个字，另一次要求同稿两处一起改。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创只改获准位置，核对委托是否真的解决。 | 替换未变或只改了一处，不能把两处都报成完成。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [18B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose) 只给合法选区和修改方式，改完走 [同版交付](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)。 | 局改可按需读取，严格选区不得顺改题名。自检只读不扩大改写权。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 保留底稿、已发手改、选区和参考稿之别。审读时给真实合并稿。 | 先读甲再改乙、答题后续改仍指原处。无权看全文时不宣称全章已检。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 同版合成多处修改，保护选区外字句和场次。提交时重核所指版本。 | 旧范围失效不覆盖新手改。逐处比较实际差异，保留未改部分。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照第 44 章题文同稿和第 96 章漏改，逐字比底稿、实参、合并稿、自检稿和交付稿。重开复读保留作者改字。

**原设计已定，按交付衔接调整的[18B 指令](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#revise-prose-handoff)整体定稿。** [18B 参数与行为](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose)、[七组模型请求](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#revise-prose-examples)及 [B92 片段证据](../B92-creative-capability-effectiveness-audit/tool-evidence.md#local-revision-samples)。沿[同稿修订](#revision-delivery)、[18A 末尾](append.md#append-prose-review)与 G1 当前创作依据承接。原定稿包含工具指令、参数、动态选项、结果反馈及补正。下列实施步骤和真实桌面验收仍由本项承接，未改代码或排期。

1. **先核作者所指的底稿和选区。** 从真实选段及已提交手改出发，查同版 07、25 及后继请求，应用只给当前授权范围。作者圈定段中几个字时只给选区替换，未读、越界、只读、跨作品或失效引用不得放行。局部修改普通章节只读需要的部分。保留指定旧稿、跨章参考、作者改意和内部试改恢复。
2. **按同版真实文档核定变更。** 第 21 章连续范围与第 83 章长列表核首尾还原、中间缺页和场边界。用第 37、44 章核题文同改与只改题，第 77 章核已删内容保留、人物指代与无变化项。核真实选区外字节、混合换行、重复句、段内和段间插入、合法删除、同章跨场分项、重叠、局部修改加末尾续写。区分声明可表达、执行可办理和真正采用的效果。新增组合要同时覆盖作者手改、回读、严格原位及一次事务，不能借全稿替换冒充。
3. **交付和持续协作。** 从 Tauri 的自然委托到原件、改前改后对照、终答、补正、断线恢复、作者决定及正式回读。同一稿的有效修改可继续，原版与手改版均保留。作者只改一处时，主创指出确实读到的后文冲突，范围外不自动改。B71/B42 核实发与实际供给，B92 核作者是否还需重述、拼稿或恢复旧改动。仅静态声明与本机样例不能代签真实模型行为。
4. 按[18B 定稿说明与十个场景](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#revise-handoff-cases)核单片、连续范围、真实选区和待交阶段的字段互斥。原稿到首次准备、首次准备到自修、作者原件到实际交付的差异分别核实。待交自修只修原范围，不重新请求交付，选区失去精确对应时不扩大。用“昨儿是你”改为“上回是我”再复核为“昨儿是我”检查是否只给作者最后一份。

**2026-12-29 设计静态核对，基线 `e24314b7`。** 复核第 96 章原请求的 22 项修改，16 项文字有变化、6 项同文，按原稿合成结果与实际读回的 4,243 字符一致。不能把 22 项输入报成 22 项已改。见[声明、同版原文与校验边界](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#revise-handoff-proof)。十个场景、197 份参数已核结构，正式章局部删除、插入、同稿交付和自修仍待接入和真实验收。

**2026-12-29 现状复核。** [《北归》同一委托的 11 次实际请求](../../../docs/design/notes/2026-12-29-dynamic-context.md#beigui)。`e24314b7` 下已核正文模式只取最近作者消息后的读取。28-304 至 305 作者答复前后，旧稿和第 87 章仍可见，修订模式退出，28-307 实际以 create 交整稿。沿步骤 1、3 核指定稿经答复后如何重获同版可改范围，区别另换稿、手改、原件失效、只讨论与正式章取材。比较原件关系及作者要求不动的文字。现象已查，具体供给方案未定，未改变 18B 的授权与底稿要求。

**2026-12-31 G1 实窗发现普通局改跳过末版复核。** 《落潮邮局》引用第四章《回信》第 1 稿，以原话指定只改一句。实际 `read_delivery` 后，`propose_prose` 的 `revise_candidate_segments` 直接产出第 2 稿 `art_myah1cj5_1uh` 及确认题。逐字比对只改了指定句，题文与采用对象一致。`log/llm-calls/dev/2026-12-31.jsonl` 第 50–53 行没有交付前的 `submit_chapter_self_check`，会话记录将交付对应到第 51 行的写作调用。第 52 行是确认之后的正式正文读取，不能证明交付前的复核。此前圈选交稿的实证没有覆盖这个普通引用入口。

**已修复并重验普通引用局改的交付。** `revise_candidate_segments` 的交稿沿用 [18B 同版交付](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)，先准备实际合成稿，复核后从原调用原样交付和发题。退役该模式原来的直交分支。原有两项回归核错版拒绝、真实同版检查及手改底本换题。真实《代笔》第 2 稿仅替换指定的一处连续原文，实际复核覆盖同版 37 项，待交与交付正文哈希前 16 位均为 `2255f7806cd6e14d`。见 [G1 实窗记录](../VS-00G-fact-inventory-run/G1.md#2026-12-31-委托接续与中断恢复合验)。本步不代签 18B 的其他操作形态。

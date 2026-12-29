# VS-00G · 关键剧情事实

[总任务](../VS-00G-fact-inventory-run.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　用 09I、12A 区分人物声称已还款和书中确已还款。取材和交付时都能查回相应原文。

[正式事实、伏笔和修订的共同验收](G6-shared.md)

<a id="plot-fact-scope"></a>

### G6 关键剧情事实怎样用到下一场戏（2026-12-27）

**四层落实与验收**　人物声称还了钱，原章只写到他把钱取走。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创保留说话人、证言强度和未证部分。 | 能把陈述用于人物冲突，叙述者不擅自断定已经还款。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09I](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-plot-facts) 查关键事实，[12A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-plot-fact) 仅为确需独立留存的事实拟稿。已有条目走 [修订事实](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-fact-revision)。 | 查无独立条目仍可回原章，问原句不自动建档或交稿。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给事件出处、已确认范围和作者改口，区分证言、事实与计划。 | 原文和人物说法不同可同时查到，同名伏笔不冒充事实。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 绑定正式原件及证据，分开提案和采用。 | 只采用证言不连带采纳推断，旧章回改后保留其他独立依据。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　沿买秤或还款场景核原句、首次提案、正式回读和后文。再只改证言，核叙述未把它写成已发生的行为。

**2026-12-27 作者确认[关键剧情事实 26 项分工与维护原则](../../../docs/design/domain/22-continuity-model.md#plot-implementation-scope)按方案 C 整体定稿，实施 todo。** 正文与取舍可直接取用，确需单独查改时才独立留档。4 项必要结构、7 项自然语言、3 项按需结构、8 项关联原资料、4 项主创判断。先核谁在何时能据什么行动，再沿[修订原则](../../../docs/design/domain/22-continuity-model.md#plot-fact-maintenance)区分改概括、改原章与改正式条目。09I、12A 按[指令定稿](G6-shared.md#plot-tool-review)实施。[伏笔与悬念](G6-suspense.md#foreshadowing-scope)另有定稿。未启动实施，不改变 G1 的次序。

1. **先用买秤核已有能力。** 以[第 17 章原件、检索与实际请求](../B92-creative-capability-effectiveness-audit/creative-value.md#hook-evidence)和[第 77 章多次修订](../VS00D-G-GAP-RECONCILIATION.md#L4658-L4659)为基线。作者只说“把这杆秤的来路写准”，不先给章号或答案。先核能否从 06、07 和 09C 等原入口回到当前原段，再看单独确认的事实能解决哪一处反复查找或误引。未命中、取得一部分、已读仍写错、作者补充后才写对分别记录。
2. **再验分查、提案和采用。** 复用当前 `PLOT_FACT` 和材料引用。Application 先按书和类型确定范围，再沿[统一游标](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)续读。09I 只查已单列的事实，查无条目仍能回原章。只查不交稿。确需新稿时，12A 只提一件有据的事。以“女客说报秤的姓韩”为例，核真实来源、限定、作者处置和同书新会话再读。不能认定韩无忧在场，不能连带登记伏笔，未采用稿、别书同名资料和旧会话授权不能混入。
3. **查明改的是哪里。** 用[回改推演](../../../docs/design/notes/2026-12-27-key-plot-facts.md#plot-maintenance)区分改概括、改试稿、改原章和纠正正式条目。沿 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)核失效与独立依据，沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope)核前史未揭示及人物所知。正式剧情事实纠正与撤下沿 [B101](../B101-author-direct-work-asset-editing.md#L41) 和 [B92](../B92-creative-capability-effectiveness-audit.md#L52) 核现役需求与入口。不能借世界规则替换或 12A 新增顶替。Hook 沿 [B105](../B105-authoring-hooks.md#hook-start)，不预设新执行器。
4. **以成稿和下一次续写验收。** 真实 Tauri 对话穿过实际授权、档案和回读。用[三段对照](../../../docs/design/notes/2026-12-27-key-plot-facts.md#plot-proof)核普通叙述没有把买写成借、作者指定的误述可以保留、后续行动与人物知情相符。按 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 对照实际送出请求，按 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 区分主动供给、按需取回、实际使用和作者代查。记录作者是否必须重复纠偏，不能凭存了一条或调了工具就签收。

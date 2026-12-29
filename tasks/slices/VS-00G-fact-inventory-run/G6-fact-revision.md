# VS-00G · 修订正式剧情事实

[总任务](../VS-00G-fact-inventory-run.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　只为指定的正式剧情事实拟修订稿，分清证言和实际发生的事。生效后按更正内容续写，保留历史版本、独立依据和原正文。

[正式事实、伏笔和修订的共同验收](G6-shared.md)

<a id="plot-fact-revision-delivery"></a>

#### G6 · 提交指定关键剧情事实修订稿（2026-12-29 作者确认工具级指令整体定稿，未实施）

**四层落实与验收**　作者指出正式条目把“借秤”记成了“买秤”，同名证词另有出处。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创核原事件，区分事实写错、证词变化与正文需要改写。 | 只纠正条目，不擅改旧章或把证词当真相。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09I](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-plot-facts) 读准原条，[修订事实](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-fact-revision) 只提同一事件或证言的修订。 | 无正式目标不假装换版，改经历概括与改正文各用原入口。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给完整旧条、原段、独立证词和已提交修改。 | 同名线索与异书同名事件不混用，后补的证据可追溯。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 以正式版本核提交与生效，保留其他来源。 | 只交稿时现值不变，采用后旧结论退出现行依据，冲突不误覆盖。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　用同一场景对照交稿前、采用后与回写旧章。比对档案、历史原件和新正文，核独立证言仍有出处。

**已定范围。** [三项职责及边界](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#formal-entry-revision-scope)和写作要求修订已确认。依 [09I 与 12A](G6-shared.md#plot-tool-review)、[B101 正式维护](../B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison)，本项只交同一事件或证言的一条修订稿。[指令、条件、字段和反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-fact-revision)及[生产对照和示例](../../../docs/design/notes/2026-12-28-formal-material-maintenance.md#plot-fact-revision-examples)已整体定稿，尚未实施。伏笔的修订指令[另列](G6-suspense-revision.md#foreshadowing-revision-delivery)。保留原有 G1 顺序和作者权限。

1. **先核实能改什么。** 基线 `e24314b7`。以第 17、70、77 章原段和实际请求为观察依据。正式条目误记借秤仅作推演，区分回答纠正、14C、正文修订与独立条目换版。对照同名证言和悬念、正式原条与稿件、部分页、异书同名、旧会话引用、沿用手改及只给试写资格。没有授权和正式目标时不得退到新增。
2. **实际依据与原件。** 从 Application 的原件读取、取材选择和真实作者来源分别核对已读完整原条、可复用旧出处、新证据、仅据作者前史或改定、作者明确要求与原章冲突、所指材料过期。没有原话绑定不得因为通用空数组有效就报有据。核同批不同目标的空数组和手改组合。实际来源由应用核，主创判断“报秤的姓韩”能支持到哪一步。尚未写到付款不能推断没有付款。
3. **作者操作到后续写作。** 联动 [AU11](../AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs)、[B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)。核旧条与新稿对照、手改、只交稿、题未成、确认后继续或结束、明确采用和舍弃、旧原件已换版、重复提交及断线回查。核旧版退出当前使用，独立决定及原章仍在。应用不得顺带改后文、人物认知或伏笔。
4. **验到下一场。** 获准后由外部操作真实 Tauri 核对第一个场景。采用后同书换会话核实际新条、真实旧章、现在的作者决定及后继稿，保住有意误述、尚无证据的细节和认知差。沿 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 区分已提供、已取材、实际使用和写准。记录首次误选、作者代找原句或重复纠偏，静态样例不代签。

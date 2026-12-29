# VS-00G · 伏笔与悬念

[总任务](../VS-00G-fact-inventory-run.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　用 09J、12B 分清已埋线索、后续回应和有意不揭晓的部分。作者采用一条事实时，保留对伏笔解释的独立选择。

[正式事实、伏笔和修订的共同验收](G6-shared.md)

<a id="foreshadowing-scope"></a>

### G6 伏笔与悬念怎样服务后续场景（2026-12-27）

**四层落实与验收**　院门人影已经出现，旧秤砣原主与刻痕仍留有两个疑问。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分已埋线索、读者期待、拟议解释、局部回应与刻意留白。 | 回应人影不代表原主已揭晓，作者保留悬念时不强迫解谜。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09J](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-foreshadowing) 查线索与回应，[12B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-foreshadowing) 提新伏笔稿。改变既有方向走 [修订伏笔](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#foreshadowing-revision)。 | 作者只问进展时能据原文回答，同词命中的事实不当作谜底。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给已写段落、适用的揭示安排、人物所知和作者最新决定。 | 回写前章不提前透露，未采用的解释不当作正文已有回应。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 按问题及其版本核正式选择，事实和伏笔分别处理。 | 修改一处提示后只重查受影响的依据，保留独立线索。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照第 75–78 章短线与长线。查作者确认、下一请求和两次实际回应，逐一说明哪些疑问仍在。

**2026-12-27 作者确认[伏笔与悬念 30 项分工与维护原则](../../../docs/design/domain/22-continuity-model.md#foreshadowing-implementation-scope)按方案 C 整体定稿，实施 todo。** 4 项必要结构、8 项自然语言、5 项条件结构、7 项关联已有资料、6 项主创判断。先用已有原件，独立留档的线索或期待按[实际进展及留白](../../../docs/design/domain/22-continuity-model.md#foreshadowing-response)分别核实。保留[场景、历史机制及试写](../../../docs/design/notes/2026-12-27-foreshadowing-and-suspense.md)。09J、12B 按[指令定稿](G6-shared.md#plot-tool-review)实施。本次未启动实施。

1. **先复核一短一长两个疑问。** 以[第 75–76 章的院门和人影](../VS00D-G-GAP-RECONCILIATION.md#L4639-L4645)及[第 76–78 章的旧秤砣和刻痕](../VS00D-G-GAP-RECONCILIATION.md#L4645-L4665)对照。只问“上回留了什么，下一场该接什么”，先核现有原章和作者决定能否回答。看能否说清眼前人影、来客、物件原主分别回应到哪里，避免把“三日”误写成“三年”后继续当谜。原章足够时不要求建档。
2. **核独立查阅与提案。** 复用本书 `FORESHADOWING` 及真实材料引用，按类型筛选后再分页。09J 查记录，查无条目仍可沿 06、07 核正文。12B 交一条可独立取舍的新稿。用[伞柄手改](../VS00D-G-GAP-RECONCILIATION.md#L1565-L1572)核试稿、手改、正式条目、原文与实际结果。允许先提设想再写正文。同源事实与伏笔可分别处置，不能相互代签。已入档的纠正或撤下沿 [B101](../B101-author-direct-work-asset-editing.md#L41) 核缺口，不以重复新增替代。
3. **看约束能否改变写法。** 以[阿禾见药的条件](../VS00D-G-GAP-RECONCILIATION.md#L3206-L3207)延伸到实际两稿。跨会话先写听闻，再写亲见，按作者原意比较允许揭示和真正写出的内容。分清角色所知与读者所见。改早章、移章或撤回一项取舍后，沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope) 和 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 复核受影响判断，保留独立依据和有意留白。已有样本只证明讨论时取回条件。
4. **核实际效果。** 真实 Tauri 工作台中查阅、交稿、正式处置、重开续写，核同书与别书、当前正式版本和未采用稿。按 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 对照实发请求、原段、回执与下一稿，检查有无提前泄露、重复吊胃口或虚报回收。[VS-00F](../VS-00F-five-ledgers-three-state.md#长篇审读与裁决)负责审读和作者取舍，[B56 CP2](../B56-quality-maintenance-gates.md#automation-delivery)保留未来自动判定，Hook 首期沿 [B105](../B105-authoring-hooks.md#hook-start)。对照[旧验证与裁决](../VS00F-information-ledger.md#L117-L131)，保留逐条预期、模型分析和作者裁决，分别验证已回应与作者停止追踪。未定期限不自动催促。本轮不启动自动执行或调整排期。

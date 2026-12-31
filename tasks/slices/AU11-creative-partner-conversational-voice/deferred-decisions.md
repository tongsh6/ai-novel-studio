# AU11 · 记录、改期和撤下暂缓事项

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　22A 暂缓，22B 撤下或 22C 改期。只改时机不算解决，不重复追问。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="deferred-choice-review"></a>

#### AU11-4 · 22A 记录暂缓事项（2026-12-28 整体定稿；2026-12-31 独立入口实施）

**2026-12-31 实施 checkpoint。** 独立入口 `defer_author_choice` 已实现（`NovelApplication.WorkDecisionDeferral`）：本次作者发言 `statement` + `scope`（work 或已读章节）。旧综合工具 `identify_author_decisions` 已整体退役。`topics`、`question_ref`、`material_refs` 分支尚未开放；`as_condition` 未开放。真实模型与桌面实窗沿 G1 原任务继续。

**四层落实与验收**　同一问题从“渡口再谈”改为“回城再谈”，随后只撤掉另一项等待。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创分清延后、取消等待、已作决定和有意留白。 | 改期不替作者解题。未到约定时机不反复追问。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [22A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#defer-author-choice) 记录，[22B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-deferred-choice) 撤下，[22C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing) 只调时机。真需再问沿 [23A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question)。 | 保留原问题和范围，不因改期另立重复事项，不处置关联稿件。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 关联原话、原题、适用章节及最新时机，按需查关联取舍。 | 重开后旧时机退出，未解决的原意仍然可见。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 核作者来源和指定事项，分别回报同句各项的实际效果。 | 点选与对话重复提交只发生一次，失败不清除其他等待。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　跨会话分别经过渡口、回城，查取舍与实际提问。对照单纯跳过、改期和明确撤下，确认只有需要时才重提。

**设计已定。** [22A 说明、动态选项、参数与结果](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#defer-author-choice)及[生产对照、四份声明和九组调用回执](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#deferred-choice-examples)已整体定稿。基线 `e24314b7`。既有普通题点选与主对话原话登记各有路径，百章样本 34 次查暂缓中 28 次读到同一版本同一事项，不能推断创建次数或新入口效果。原 G1 优先级不变，未授权实施。

1. 沿[船期旧记录](../VS00D-G-GAP-RECONCILIATION.md#船期从稍后决定回到当前问答)与 [20](direction.md#decision-read-review) 核无题无稿、限定章节、同句两项、已定留白、暂存未发、跳过及断线。合格发言、原题和实际原件随当次供给，缺失不默认扩大为全书。记录暂缓不确立事实、不授材料资格、不撤销已定取舍。共用原话必须能各自查阅、单独决定和退出。
2. 对照作者主动说稍后与界面有效点选，核同一原题一次提交、同一选择多稿一项、独立分支不误纳、手改版本保护、参数拒绝、事务失败、换版、重复与结果未知。暂缓题面和真实作者动作分开回显，其他待答项和未发稿不动。重提不新增，回答或撤下只影响对应选择。
3. 结合 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint)、B71/B42、B92 和 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照) 核真实 Tauri 下换会话、换书、重开后的导航与实发。写收拾桌子可继续，明确要求写船期结果且缺答案则在落笔前带回原问题。答后接续，已定不重复问。原稿查证和按假设试接不变成定案。分别核实际收到的原话、原题、后继材料、下一稿和作者负担。

**再谈时机已定。** 作者只改变再谈时机、原问题仍未定时，沿 [22A 既定边界](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-choice-feedback)保留同一事项，不重复登记或自动结束。沿 [22C](#withdraw-deferred-choice-review) 维护明确的跨会话新约定，单次免问仍按当前委托处理。

<a id="withdraw-deferred-choice-review"></a>

#### AU11-4 · 22B 撤下暂缓事项与 22C 调整暂缓事项的再谈时机（2026-12-28 两项整体定稿；2026-12-31 22B 与 22C 独立入口实施）

**2026-12-31 22B 实施 checkpoint。** 独立入口 `withdraw_deferred_choice` 已实现（`NovelApplication.WorkDecisionDeferredWithdrawal`，目标来自已读的当前暂缓事项 `WorkDecisionTargets.deferred/1`）：每组 `statement` + `later_refs`（可多个，同一句授权），只撤指定的未决项，其它未决与来历保留。

**2026-12-31 22C 实施 checkpoint。** 独立入口 `revise_deferred_timing` 已实现（`NovelApplication.WorkDecisionTimingRevision`，领域 `WorkDecision.retime/3`）：每组 `timing` + `later_refs`（可多个）；原问题、范围与 `options`/`material_refs` 等原件关系保留，新版本以 `previous` 接前版并写 `source.timing`；`later_entry` 数据的 `timing` 进入 20 的 later facts，重提绑定（`LaterQuestion.link`）与续接（`question_progress`）带 `later_timing`。无变化（同文本）不另建版本；`existing` 状态回执未实现。

**设计已定。** [22B 说明、动态参数与反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-deferred-choice)、[22C 说明及反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing)及[生产对照与示例](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#deferred-withdrawal-examples)归本项。基线 `e24314b7`。现有界面可用“不再考虑”动作，模型的原 withdraw 办理已定取舍，带 later_ref 的 adjust 用于定案。重提中现有工具资格收窄。模型独立撤下及跨会话只改再谈时机未接通。保留 G1 次序和现有实施授权范围。

1. 沿 [20](direction.md#decision-read-review) 和 [22A](#deferred-choice-review) 复核原问题、实际来源、当前未决版本、同书新会话、跨书隔离和真实执行资格。对照作者明确放弃、单次免问、已定留白、原问题已有答案、只结束当前提问、由主创发挥和只取消提醒。多个共用原话的事项可独立撤下，稿件一组只算一个问题。沿 [21C](direction.md#decision-withdrawal-review) 对照同源多目标与同目标冲突，不能用已定取舍入口冒领未决事项。
2. 沿[稍后决定必答与免打扰对照](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)核重提中收到主消息、其他题和未发文字保护、界面已办、部分完成、真实稿件效果、旧动作换版及断线重开。逐项回执区分已撤下、真实解决、未办、同次重放与未知。撤下不作答、不写稿、不动其他事项，仍有重要依赖时不擅自选边。
3. **22C 只改再谈时机。** [同一未决事项的更新指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing)已按方案 C 整体定稿。跨会话更新时，原事项、范围、选项和原件不变，核 20、重提、档案、当前等待与后续实际请求均使用最新约定。检查旧节点、新节点、改为作者主动提出、依赖提前、其他事项独立及旧回执重放。当前无可核入口时如实说明未更新。不得以先撤后建、直接定案或新增定时 Hook 替代。
4. B71、B42 与 B92 沿 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 同场核真实 Tauri、同源请求、回执、换会话后的取材和下一稿。核对作者无需反复提醒、原稿与未决问题各守范围。设计示例未代替代码实施或真实验收。

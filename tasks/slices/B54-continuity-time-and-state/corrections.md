# B54 · 更正时间解释与错误关联

[总任务](../B54-continuity-time-and-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　按三项纠正职责验改解释、撤误连和作者改口，重开后沿新证据计算。


<a id="time-relation-correction"></a>

### 8.12 已有时间关系的纠正与后续取用（2026-12-28 作者确认方案 C 的三项职责）

**定稿与未决。** [`record_time_relation`](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-instructions)已整体定稿，新增入口不承担纠正。[纠正对象、三方分工与入口比较](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-relation-correction)，作者已确认方案 C 的三个独立前台入口和职责。[§8.13](#time-correction-instructions)的指令、动态选项与回执已整体定稿，未启动实施。原 §8.7–8.11 的交付要求全部保留。

**真实反例，先核是否存在待改的记录。** 基线 `d7ec9d7d`，只读核对[第 84 章修订与正式回读](../VS00D-G-GAP-RECONCILIATION.md#L4698-L4702)和本机 `log/llm-calls/dev/2026-12-27.jsonl` 第 920–932 行。第 923 行 `pcall_my5z07bu_1rn` 的作者输入要求去掉这次凭空出现的第五日交人约定，保留孩子想娘、局部改错字及“别的不用动，改好定稿”。第 923→924 行读回 `art_my5ywyfc_xw`，第 924→925 行沿该稿修订出 `art_my5z30i0_1sb`。第 927 行操作被拒，第 929 行再交出 `art_my5zbdbn_1u3`，第 931 行再读正式第 84 章。实际正式结果与稿件回执分开，以原观察记录为准。第 930 行是另一运行的后台人物整理。这段请求没有新增或纠正持久时间关系的调用，不能拿真实稿件纠错作为新入口已使用的证据。

**三项职责已确认，以下为后续实施与验证安排。**

1. **首个场景。** 同一自然委托分别核“错在稿里，没有记录”“同一邀约认错起算日”“两次托付被错误连接”。先复用原章、相关材料和解释的真实读回，认准所见的具体记录、出处与版本，核现有读口能否发现有效和已撤下项。原段号及单独时点不可替代关系目标。无可用目标时不猜选，不凭改稿创建长期取舍。
2. **授权和生效。** 与 [B48 已验局部纠正](../B48-character-revision-noop-and-ambiguity.md#L228-L245)对照，区分主创有据更正、只撤下错误对应、执行作者明确局部裁决和应用换版失效。验证纠正前后同一事项的实际提交，替换失败保护原状态。作者撤回、明确恢复、一次改向和只试一稿分别核当前效力。与 [AU11](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)比较主创的真实误选、漏办和额外操作，不要求每次审读都调用。
3. **后继影响。** 沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery) 和 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)检查单一证据丢失、独立来源仍在、仅换读条日、改原文、移章、真实改期和两条线唯一联系撤下。补同书换会话、同名异书、结果未知、重复提交及旧结果晚到。即时停用无效前提，相关推算重核，不从冲突单独判定原文哪句错，不自动改后续正文。
4. **真实作者结果。** 同批从真实 Tauri 对话查原件、提出局部纠正、重开后正常续写。由 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)和 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)分开核实际可用选项、真实回执、下一请求重新取得的依据、主创选用、成稿和作者重述。保住第一次约定、第二次估计与人物选择。按 [VS-00F](../VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation)核方向改变后的新建议，不依赖独立执行器先上线。当前仅核现状和设计，没有新机制实窗证据。

<a id="time-correction-instructions"></a>

### 8.13 时间关系三项纠正指令（2026-12-28 作者确认整体定稿，实施 todo）

**四层落实与验收**　同一事件分别出现解释写错、误连了另一事件和作者改口。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创只自主纠正有据的 AI 整理，作者指定安排按原话办理。 | 不能把对剧情的猜测冒充作者决定，未确定的部分继续保留。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [更正解释](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-ai-time-relation)、[撤误连](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#retract-ai-time-relation)、[作者纠正](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#apply-author-time-correction) 分开使用。先确认有可纠正记录。 | 缺少目标时能回查。改解释不另建重复关系，撤关联不删原句。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 给当前记录、所据原件及与本次纠正相关的真实决定。 | 旧解释有历史可查，后继请求只用有效解释，独立证据仍在。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 核归属、授权和现行版本，只让受影响的推算退出。 | 同一纠正不重复写，旧记录已变时保留新事实并提示重查。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　用同一条关系分别走三种处理，重开从原文查回并重算。核下一场不再沿错误日期行动。

**已定范围。** 沿[方案 C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-correction-scope)，作者确认 `revise_ai_time_relation`、`retract_ai_time_relation`、`apply_author_time_correction` 的[工具级指令、最小输入、13 种关系表达、动态授权与选项、28 条条件反馈及 5 条参数提示](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-correction-instructions)整体定稿。应用核对身份、证据和版本，负责失效、重算及后续有效供给。实现时对照[七种请求示例](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-correction-examples)和下列场景，保留 15 的迁移条件。未切换生产工具，未改变 [NEXT](../../NEXT.md) 的任务顺序。

1. **先接实际已读目标。** 从 §8.12 的便条和两次托付核同书、会话、委托、原文、已读记录和版本。先验证从已有原章和相关资料能否找到所需的一条，再核当前、已撤下、已替代的可办效果。无目标、旧会话原号、同名异书和只改稿件不产生写入。读取缺口保留在本任务，不用猜号代签。
2. **三项分别验。** 更正时同一事项一次替换，沿用与换证分开。撤下只排除错误对应，补证与替换分开。作者明确纠正时核真实原话、只否定、改正、恢复和改口，区分唯一发言、唯一片段及操作已绑定。无新证据不能翻转先前 AI 撤下，作者裁决不能被 AI 覆盖。旧版本、同批冲突、结果未知和重试沿既有事务核实。保留原稿和独立依据。
3. **跟到下一场。** 与 [AU11](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)、[B71](../B71-provider-message-fidelity/wire.md#instruction-wire)核对实际声明、三个协议的字段与调用回执。沿 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、[B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)核立即停用旧结果、独立取材、重算和跨会话写法。按真实桌面对照只改稿与纠正已有资料，作者改向后不再被旧期限误导。原 §8.7–8.12 的反例、无须调用也能写对和未验义务保留。

**定稿前设计核对。** 在 `d7ec9d7d` 查生产基础，期间 `71c79ce6` 增补[第 89 章](../VS00D-G-GAP-RECONCILIATION.md#L4757)观察，可对照“只纠正稿件”和“另有错误整理”。使用项目已有 Ajv 离线核对审阅稿的 7 组声明与对应调用、4 份成功回执外层形状。两项可接受结构的工具均可表达已定的 13 种关系，21 个格式反例均被拒绝。虚构引文和旧原段号仍可具有合法形状，来源真伪、实际授权、所见版本及后续创作效果须沿产品链另核。本次没有运行产品、调用模型或执行新工具。

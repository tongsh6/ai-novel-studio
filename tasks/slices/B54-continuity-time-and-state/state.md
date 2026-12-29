# B54 · 指定时点的人物处境

[总任务](../B54-continuity-time-and-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　09E 按状态范围核船期、交接及受伤后的动作。条件、推测和已经发生的变化分开用。


<a id="character-state-delivery"></a>

## 指定时点的人物处境（2026-12-27）

**四层落实与验收**　回写交接前的一场戏，人物刚受伤，约好的船还未到。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创结合处境安排动作，区分能力、承诺、推测和已发生的变化。 | 角色不提前用到尚未到手的物件，伤势不凭一次沉默消失。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09E](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-state) 按人、目标时点和问题取状态，必要时回 [07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 读依据。 | 能指出成立条件、来源及未知范围，查询不生成新的事实。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 带入目标时点的经历、有效条件和相关时间依据，区分书末现状。 | 移到交接后再查，只有发生变化的状态随之更新。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 核人物、原文和状态适用区间，试稿与正式变化分开。 | 条件未证实不把预期当现状，旧版失效仍保留其他独立依据。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照交接前后及受伤前后的原文、请求、动作和台词。撤去唯一交接依据后查回，核不会继续当成已经交接。

**todo，承接 [38 动态状态](../../../docs/design/domain/38-character-dynamic-state.md) 和 [09E](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-state)。** [27 项落地范围与维护原则](#character-state-scope)已定稿。先复核原 §7 的船期、交接和已知失败，查明当前原文、实际供给、已验证的时间关系各能证明什么。按已认准人物、目标时点和具体问题查现有来源，组合直接事实、条件推论、最后有据位置、冲突和未知。与 B64 核对目标章，沿 B67 重核失效依据。工具 15 的时间计算不能代替人物所处状态。

实窗先写交接后，再回写交接前。核两次查到的物品持有人和成稿行动有据不同。“准备交付”不能当已交付。时点难分时保留未知。原 CP1a 未通过范围继续保留，不在此先建逐章快照。

<a id="character-state-scope"></a>

## 人物状态如何用于一场戏（2026-12-27）

**作者已确认[人物动态状态 27 项落地范围与维护原则](../../../docs/design/domain/38-character-dynamic-state.md#state-implementation-scope)，时点查询仍待实施。** 以 `d0dfadfe` 的[真实场景与实现对照](../../../docs/design/notes/2026-12-27-character-dynamic-state-scope.md#state-cases)为起点，沿 §7、领域 22 和 38 及 09E 细化 CP1b。先从有效原件、变化和适用条件回答具体时点问题。需要独立保存的部分按实际查改和复算缺口核定。保留原 CP1a 未通过的真实消费问题与 CP2、CP3 的原有条件。

1. **先验一件物品和两个时点。** 接续 §7.6 簿子、船期和[38 §4 钥匙交接](../../../docs/design/domain/38-character-dynamic-state.md#4-同一场戏的前后)。对照已有原章、指定稿、选段、取舍、实际时间比较与缺口。先写接走后，再倒叙写递出未接时。核对同一物件、主人、实际持有人、位置、前后依据和未查区间。已有材料能支持的直接沿用，不先建逐章状态表。
2. **核改稿真正改变了什么。** 删去一次交接，试稿和正式变更分开核。正式生效后再查交接处和后续有独立持有依据之处，原结论不能沿用旧版，独立后证不得消失。与 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery) 核故事位置和当事人所知，与 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 核来源更换、旧结果和保留项。
3. **核查到的限制是否改变写法。** 从[第 64 章](../VS00D-G-GAP-RECONCILIATION.md#L4559)、[第 68 章](../VS00D-G-GAP-RECONCILIATION.md#L4588)追到[第 74 章《验秤》](../VS00D-G-GAP-RECONCILIATION.md#L4628-L4632)。保留左肩伤、已有好转和仍受限的动作。主创在作者指定分工后能写出客人提斗、张小葵看秤报数，未指定写法时允许其他合乎前情的安排。另核[第 47–48 章谷西落脚](../VS00D-G-GAP-RECONCILIATION.md#L4415-L4422)及 §7.9 写条日，不能从计划推出抵达、从时间推出应约。
4. **分开判断应用与主创。** 真实桌面续写、回写、改稿后重开或同书新会话，分别核对有效原件和作用范围、是否进入相应的真实请求、主创如何使用、成稿和作者返工。记录未取到、已取到仍误用、答复正确但成稿未体现、可直接写对等不同结果。保留证据不足、冲突和作者留白。以问题能否解决衡量，不要求每次都调用 09E。

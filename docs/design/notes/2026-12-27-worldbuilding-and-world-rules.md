# 世界观与世界规则定稿时的设计与实现对照

> 2026-12-27。作者先确认方案 C，随后确认[世界观与世界规则资料模型](../domain/41-worldbuilding-and-world-rules.md)整体定稿。本页保留设计依据、实现对照和原方案取舍。38 项明细、分工与修订方式统一维护在领域文档。实施承接及验收标准见 [VS-00G G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery)。

## 1. 定稿依据

| 项目依据 | 已经确定的方向 | 定稿细化的内容 |
|---|---|---|
| [08 §4–5](../08-novel-element-model.md#L81) 的 E05、E06、E09、E12、E13、E26、E31、E32、E35、E37 | 世界、能力、命名、时空、连续性、悬念、信息差和承诺互有关联。规划、实际呈现和进展要分开 | 同一件事分别保留客观条件、社会说法、角色理解和读者所见 |
| [21 §6.2](../domain/21-novel-object-model.md#L292)、[§7](../domain/21-novel-object-model.md#L340) 和 [§11](../domain/21-novel-object-model.md#L498) | 世界观负责总览与组织，势力、地点、物品、能力等可以跨章复用，使用引用 | 总览按需形成，重复用到的背景可以单独整理，原件与独立资产只指回来源 |
| [22 §9](../domain/22-continuity-model.md#L310) 和 [§14.3](../domain/22-continuity-model.md#L514) | 硬规则有独立范围、历史和较高的修改敏感性。设计提过生效、替代、归档 | 区分物理上做不到、制度上不准、习俗上少见、角色以为不能。分开规则改版和故事中变法 |
| [34 §4.8–4.10](../domain/34-novel-element-field-priority.md#L383)、[§5–6](../domain/34-novel-element-field-priority.md#L602) | 世界观结构化或半结构化，硬规则必须结构化。长期属性、当前状态、时间事件、文学表达各有归属 | 结构化定位、约束和可核条件，保留自然语言原意。精确可比的数字带单位和基准。含混处不伪造精度 |
| [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#统一主-agent-下的盘点路径)、[作者决定](../06-memory-context-and-trace.md#455-对话中的作者决定)、[VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223) | 可以先设定再写，也可从正文回查。明确取舍、提案、正式采用和正文各有来源 | 在委托内主动构思。现有依据可以直接使用。正式变更按实际授权及回执处理，不为日常整理反复表决 |
| [VS-00C §5.2](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L656) | 已确认主动提供当前方向、有效全书规则及已有大纲主线，详细材料按需求证 | 读旧章时另核适用时期。主动供给与后继使用分别核实，不能以条目数代替内容 |

## 2. 当前实现及实际观察

### 2.1 源码能证明什么

以下核对主检出 `b5ca2d01` 的生产路径，结合当前工作区的设计文档。实际模型请求的内容仍按该次请求与回执核实。

| 环节 | 当前能做什么 | 尚不能据此声称什么 |
|---|---|---|
| 作品与世界总览 | [WorkProfile](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L4) 有前提、主题、主目标、基调和简介等。另有大纲、正式正文与作者取舍 | 没有从这些入口核到可独立查改的完整世界总览、主题分项及通用世界资产目录。作品简介不承担全部设定 |
| 规则保存 | [现行枚举](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4) 和 [MemoryItem](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L14) 有作品、资料身份、类型、作用范围、状态、内容、摘要、标签、来源类型、版本及替代指向 | `WORK` 表示资料属于本书。地点、人物、时段、触发、代价和例外可写在内容里，没有独立适用条件求值。状态只有 `CONFIRMED`、`SUPERSEDED` |
| 读取与取材 | [WorldSetting](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6) 把三类要求放在 `rules`。[查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)取本书当前已确认的全书条目。[应用](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)返回类型、范围、摘要、内容、标签、引用和材料版本 | 尚无独立的 09G 实发入口。返回顺序不是故事先后。条目来源类型不能证明哪一章写过它，也不能证明角色知道 |
| 设定提案与作者采用 | [现行声明](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)共用 `propose_world_setting`。[替换核对](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590)和[采用事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)支持新增及同书已确认全书世界规则的完整内容替换。重核旧值和版本，保留标题、类型、标签、范围，新条目指向旧条目，旧版退出日常读取 | 没有据此获得任意字段编辑、独立撤下、按时期自动切换、自动追改前文或其他类型替换能力。用文字写出例外和能按条件自动应用例外是两件事 |
| 作者决定、界面与后台 | [作者取舍](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L53)区分作品和章的要求，可以[关联已有条目](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L206)。[作品档案](../../../frontend/src/components/archive/ArchiveDrawer.tsx#L103)查询规则与伏笔。[后台整理](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L15)有既定处理范围 | 登记决定不等于已替换正式规则。不能假设后台已能从正文自动建立、修改世界规则或检查全书矛盾 |

### 2.2 两份已有作品记录

- [《西门听钟》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565)中，核正文只能确认赵叔说过钟倒走。作者另请主创拟全书规则时，稿件还加入“逆时针”的细化。这个方向需要审阅。说话、现象、机制和新拟细节必须能分开。
- [连续创作前 50 章复盘](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4463)按当次交稿请求逐字核对八条正式世界规则，11 章出现全部八条全文，39 章没有命中任何一条完整原文。不能据此断言其余章节完全没有等价依据或都违反了规则。它说明需要分别查资料是否存在、实际送达了什么、模型使用了什么和正文写得怎样。这些是既有观察，本轮没有重跑模型或桌面。

**执行路径。** [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#knowledge-delivery)核现有规则真实供给，[G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery)承接本次设计及 09G、11A、11B。[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)承接指定位置的适用性，[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)承接旧章与规则变更后的有效依据，[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#growth-review-delivery)承接跨章审读。实施顺序与触发条件看原任务及 [NEXT](../../../tasks/NEXT.md)，设计定稿未改变当前运行时。

## 3. 资料明细

[38 项定稿原文](../domain/41-worldbuilding-and-world-rules.md#3-资料明细) · [建立与修订](../domain/41-worldbuilding-and-world-rules.md#4-如何建立和修订) · [模型如何取得和使用](../domain/41-worldbuilding-and-world-rules.md#5-模型如何取得和使用)

## 4. 资料组织方式

作者于 2026-12-27 确认方案 C，正式结论见[领域设计 §4.10](../domain/34-novel-element-field-priority.md#410-worldbuilding--worldrule)。下表保留三种方案的取舍。[第三组工具职责](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries)保持不变。

| 方案 | 做法 | 对长期创作的影响 |
|---|---|---|
| A | 总览长文加独立规则 | 起步最轻，反复修订某地、某行当时容易牵连整篇 |
| B | 各类背景从第一次出现就建立独立结构化资料 | 易逐项查找，容易把随手描写、未定解释和偶发细节过早固定下来 |
| **C，已确认** | 总览按需形成，值得反复使用或独立修订的背景保留分项文字，硬规则独立结构化，原件和已有对象用引用 | 一句话可开写。复杂世界可以逐步展开。需要区分原始材料、可重做的归纳与作者亲定文字，分项独立维护仍有待补的应用能力 |

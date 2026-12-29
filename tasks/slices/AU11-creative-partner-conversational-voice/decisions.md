# AU11 · 系统与工具的原始裁决

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

<a id="longform-authoring-review"></a>

**2026-12-26 · 系统级指令已定稿，尚未实施。** 作者审阅后明确“系统级指令先按照这一版定稿”。[共同身份、主创角色与后台整理角色全文](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)只在 VS-00D §3 维护。主创兼顾执笔和全书统筹，能在委托内解决就落实到稿中，值得权衡的方向变化再说明具体后果。此次只确认系统级指令。工具级指令进入实发内容分析，尚未定稿。未替换运行指令或调整百章观察排期。

工具级指令的[实发原文及逐条分析](../../../docs/design/notes/2026-12-26-tool-instructions.md)按能力用途、使用条件、操作方法、参数及结果解释整理。审阅时对照同次提供的操作和后继回执，区分历史样本、当前供给与实际效果。稿件状态如何解释、已读版本如何影响修订、普通讨论与正式确认如何区分，均沿已有工具和交付职责核对，未据此新增执行约束。

**2026-12-26 · 工具设计原则及拆分依据已确认。** 作者同意以小说家的创作意图设计接口，由应用承担能够确定性完成的技术操作，要求从降低模型误用概率出发设计和实现，并强调单一职责。作者认可按意图和操作后果区分独立起稿与沿已有文本继续工作。“接着写”仍要区分新章和章末追加。沿用 Application 统一提供业务工具的边界。[七组工具方案](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)和[现有 22 项去向](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-mapping)由 VS-00M §15 维护。其余具体接口未定稿，未启用新工具或改变排期。

**2026-12-27 · 第四项原则及第一组定稿。** 作者明确“认可，把这一条作为工具设计的第四项原则。第一组工具先按照这一版定稿”。[作用域与身份隔离](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)适用于全部模型工具，沿用 Application 统一提供、绑定身份和核实权限的分工。[第一组六项工具原文](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#planning-tool-instructions)按方案 B 定稿。正式规划在同书范围共享，旧会话交付的指定原稿需按出处回查，不自动继承底稿和授权。设计已确认，尚未切换运行版本。

**2026-12-27 · 第二组定稿。** 作者明确“同意方案 B，模型统一使用 cursor，由 Application 层适配现有的分页机制”。[阅读与查证 05–08](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#reading-tool-instructions)按此定稿。[统一续读约定](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)适用于所有分页工具。首读按原意图查，续读仅用该工具返回的标记。应用保留真实接续单位、覆盖、来源、版本和权限，换条件另查，不能用游标跨作品或会话取材。定稿未代替实现和实窗验证。

**2026-12-27 · 第三组人物资料查阅 09A–09F 整体定稿。** 作者确认六项独立查阅（方案 B）和有限业务分类配合自然语言限定查询范围（方案 C），并确认完整工具级指令、参数与结果解释。定稿由 [VS-00M §18.10](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-read-instructions) 统一维护。[第三组其余工具](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-tool-boundaries)仍待审，运行时、读写权限和排期不变。

**2026-12-27 · 第三组人物资料提案 10A、10B 定稿，10C 确认拆分。** 作者明确“同意方案 B。10A、10B 就按照这一版定稿。10C 拆成三个独立的工具”。[10A 新人物、10B 已有角色](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-proposal-instructions)沿上一版完整指令、参数与结果定稿。[10C-1 建立关系、10C-2 纠正原认定、10C-3 关系演变](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#relationship-proposal-instructions)只确认三项职责，具体指令仍待审。关系提案不代替正式采用、作者纠正或原文修订。[B99](../B99-character-and-faction-views.md) 仍为 CP0 设计，未改运行时和排期。

**2026-12-27 · 三项人物关系提案整体定稿。** 作者明确“同意方案 B。10C 这三个工具就按照这一版定稿”。[VS-00M §18.12](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#relationship-proposal-instructions) 的 10C-1、10C-2、10C-3 按上一版完整指令、参数及结果定稿。10C-2 可只纠正一次单独定位的转折，不扩大到整层关系。[13、14A–14C 人物经历整理与纠正](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-passage-instructions)进入审阅。定稿和审阅均未切换当前实发工具或调整排期。

**2026-12-27 · 人物经历整理与纠正四项整体定稿。** 作者明确“同意，13、14A–14C 这四项工具就按照这一版整体定稿”。[VS-00M §18.13](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-passage-instructions) 的选段、撤下 AI 误认、落实作者局部纠正、单独修正 AI 概括按上一版定稿。第三组十五项人物工具设计已确认。09 的非人物部分、11、12 的[职责划分](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries)当时待审。未授权实施，现有工具、数据权限与排期不变。

**2026-12-27 · 第三组其余十项工具确认方案 B。** 作者同意[VS-00M §18.14](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries)的四项查阅（09G–09J）与六项提案（11A–11D、12A–12B）。第三组共 25 项职责已确认，其中 15 项人物工具的指令已定稿。此次仅确认其余十项的能力划分和职责边界，具体资料模型、工具指令、参数及结果解释另审。未改变运行时、授权和排期。

沿 [VS-00G](../VS-00G-fact-inventory-run.md#从书稿整理设定) 和 [B48](../B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) 复核同名、无小传身份、提案与原文的区别、按段归属及作者纠正的优先性。范围与时点仍按 [B64](../B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) 的实际证据判断。

后续核对同名异书、同书不同会话、原件版本变化、作者手改和运行中切换。对照主创在“聊想法”“给我看一版”和“为自己准备写法”时的选择，核实无纲开写、局部改稿、交稿与入书及工作设计的后继使用。作者批注的[七项未来自动化能力](../B56-quality-maintenance-gates.md#future-authoring-automation)仍保留，包括每章强制检查所有创作要素。本次不变更运行时、工具实现和排期。

后续获准实施时，沿[日常委托](../../../docs/design/acceptance/author/AU-11-ai-guided-authoring.md#日常委托中的创作判断)与 [VS-00G](../VS-00G-fact-inventory-run/character-decisions.md#人物档案与作者决定的实施方案)核对下列作者可见结果。阶段性全书审读仍由 [VS-00F](../VS-00F-five-ledgers-three-state.md#长篇审读与裁决)承接。

- **主创会判断何时提醒。** 作者只想聊父子就谈父子。新情节改变了前文承诺时，能指出具体得失。作者若决定保留偏离，下一稿和新会话按该决定继续，不反复拉回旧纲。无纲可直接写，伏笔未到时机可继续留白。
- **主创会分辨来源。** 以[第37章](../VS00D-G-GAP-RECONCILIATION.md#2156-补核第37章设计依据冲突50章审查样例)的原文与旧章设计冲突为线索，区分已发生的事、作者改口和未兑现构想。以[第38章](../VS00D-G-GAP-RECONCILIATION.md#2142-第38章日结正式完成同会话)的跨轮改稿核对所指底稿、修改范围、交付来源及正式回执。历史记录只说明问题背景，不能据此断言错误成因或新指令有效。
- **四层各自有证据。** 与 B42、B71 共用真实桌面创作的同次请求和后继结果。分别核对两种角色实际收到的指令、工具说明与可用操作、材料来源与版本、执行回执和作者读到的稿件。转移具体说明前核实工具或结果已承接，尤其是历史稿件状态、试写回读和人物局部纠正。后台按页核实出处，不把整理意见写成正式事实。

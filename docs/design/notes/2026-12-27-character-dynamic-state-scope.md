# 人物动态状态落地范围定稿时的场景与实现对照

> 2026-12-27。作者已确认[人物动态状态 27 项落地范围与维护原则](../domain/38-character-dynamic-state.md#state-implementation-scope)。本页保留真实创作场景、当时的实现、回写推演与工具分工。实施与验收沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)，排期见 [NEXT](../../../tasks/NEXT.md)。

[真实场景](#state-cases) · [设计与实现](#state-baseline) · [27 项逐项去向](#state-items) · [回写与修订](#state-revisions) · [工具与验收](#state-tools)

**先看下一句要让人物做什么。** 写“他伸手接过炭斗”，要知道他哪边受了伤、眼下还受什么限制。写“他眯着眼看秤星”，用同一段前情也许就足够。应用提供这一刻有依据的条件、变更和缺口。主创根据人物的需要、意愿和风险写出下一步，作者不必先替全书人物更新状态。

<a id="state-cases"></a>

## 1. 实际写作在哪里需要帮助

以下根据已有真实创作与作者反馈记录复核。原章写了什么、当轮读到了什么、最后怎样改好分别判断。这里没有新跑模型或桌面验收。

| 实际创作记录 | 当时能确定什么 | 对应用和主创分工的启发 |
|---|---|---|
| [第 64 章受伤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4559)、[第 68 章复看](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4588)、[第 74 章《验秤》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4628-L4632) | 张小葵左臂一度举不起来，后来伤势好转、停药，仍忌挑担。第 74 章修订已能引述旧伤和限制，稿中却仍让左手承重。作者提出买炭的人提斗，张小葵看秤报数，最终写进书中 | 应用能查回伤处、哪一项限制还适用、什么动作已有恢复依据。主创让他在限制内继续参与验秤和观察来客。能说清旧伤与把动作写对是两项结果。没有依据把这次偏差归因于少一个伤势字段 |
| [第 47 章《认路》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4415)和[第 48 章《谷西》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4421-L4422) | 前章写到“往谷西去”，当时的答复却说已经搬去。下一章才实际写到落脚。另有札记丢失、爷爷失踪和油布包裹内容未明 | 写第 47 章末尾时要能保留下一步，写完第 48 章后要能找到实际抵达。回写旧章不能用后来的抵达补前情。人物下落、物品去向和包裹内容分别取证 |
| [第 68 章约定](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4588)和[第 69 章河堤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4596) | 沿堤走、不过桥、不靠近船栈、日落前回家有约在先。张按时回来，远看牌上像有个“带”字，没看清细纹 | 复用同一段话核期限、活动范围和履行情况。所站的位置允许远望，不足以确认货物归属。主创仍可让他为这个字冒险或克制 |
| [第 71 章托付](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4611)与[第 72 章回改](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4616) | 孩子托在第八户几日，后一稿一度睡回里屋，经作者指出后才改顺 | 留住实际托付、期限原话和后续接回证据。“几日”不能算出一个精确接回日。第八户可以按原称查到，不为这次托付虚构一个实名人物。母子名分沿 37 |
| [《雾渡》簿子与船期](../../../tasks/slices/B54-continuity-time-and-state/readback.md#L33) | 正文有灯台、长凳、桌上、柜顶几处不同时间的位置，挪簿人未明。船家尚未答完改期请求。旧试读中七章原文已经进入实际请求，仍出现移错先后和擅自确认改期 | 位置可证、经手人未明可以同时成立。原计划、提出改期、得到答复、到场乘船分别查。不能把给足全文或列出引用当作创作已经改善 |
| [《归乡》便条](../../../tasks/slices/B54-continuity-time-and-state.md#cp5-guixiang-note) | 昨天写下的“后日辰时”，今天读就是明日辰时。曾有写错或避而不答的稿件，后续在作者提醒后也有保留便条原文并自行改对的记录 | 时间换算要找写条日，不能拿读条日直接替代。能算出所约时间，仍不能确认有人应约。允许依据充分时直接写对，无固定工具调用要求 |

<a id="state-baseline"></a>

## 2. 既有设计、任务与当前实现

**已有设计。** [34 §4.13](../domain/34-novel-element-field-priority.md#413-state_snapshot)列出全书连续性关心的 17 项。[38 §1.3](../domain/38-character-dynamic-state.md#13-原有-17-项如何承接)从人物视角承接，细化成 27 个创作问题。时间先后、章内出现位置、人物知情和作者改稿时间各自有意义。正式作品、指定试稿、规划与人物说法的效力各有限定。方案 C 允许主创补写普通衔接，关键事实、重要取舍和有意留白受保护。

**已有任务。** [B54](../../../tasks/slices/B54-continuity-time-and-state.md#L68)在进行中。CP1a 已有局部时间推算和来源核验，真实创作效果仍有未通过项。CP1b 的时点查询待落实，存储方式尚未冻结。[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)负责回写旧章时的适用范围和知情边界，[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)负责改稿后旧依据与独立证据的去留。现有局部结果各有范围。

**当前实现。** 对照[原实现核对](2026-12-27-character-dynamic-state.md#3-当前实现与实际样本)，以 `d0dfadfe` 的生产源码再查。下表和[领域模型 38 §5](../domain/38-character-dynamic-state.md#state-implementation-scope)逐项表中的“当前实现”只说明现有材料入口及可核实的行为。

| 已经能用的能力 | 能回答什么 | 仍然缺什么 |
|---|---|---|
| [人物档案](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)、[作者决定](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L63)、[档案查询](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L177) | 本书身份、小传、作者原话及适用范围，取舍可以更改、撤回 | 人物的 `status` 表示资料采纳状态。它不能回答人物是否活着。决定针对某一章也不能直接确定场中某个动作先后 |
| [读原章与检索](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L135)、[读交付稿](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L539)、[人物选段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46) | 可以分别查正式原文、指定交付稿和有出处的言行。原文修订后依据原段与上下文重核部分归属 | 命中一个选段不能证明中间没有交接、归还或复发。查到原句也无法直接推出这一刻的行动条件 |
| [世界资料](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L12)、[章场计划](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8) | 可以保留已写剧情事实、规则、预期变化、人物目标、情绪与信息释放规划 | 现行结构未提供通用时点状态。计划里写“已脱险”不能提前解除正文中的监视 |
| [时间工具入口](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L671)、[实际来源](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L256)、[时间比较](../../../apps/novel_domain/lib/novel_domain/story_timeline.ex#L43)、[版本复核](../../../apps/novel_application/lib/novel_application/material_source.ex#L138) | 可对有实际选段支持的局部事件按给定前提比较先后、时长或矛盾。区分正文和交付稿，事件编号限于本次分析 | 现有 `analyze_story_time` 不能仅凭时间算出已到达、已接物或已康复。核过出处仍可能解释错误 |

复查[实际工具目录](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L49)和[档案类别](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L23)，尚未见完整的 09E 按人物、具体时点和所问事项查询的生产入口。已定指令、能找到原文、主创实际取用及成稿写对需分别验证。

<a id="state-items"></a>

## 3. 人物动态状态的 27 项落地范围

[正式定稿见领域模型 38 §5](../domain/38-character-dynamic-state.md#state-implementation-scope)。沿指定故事时点的有效依据查阅和推导。下文以同一把钥匙为例，说明回写旧场景和改动一次交接时，哪些结论仍有依据。

<a id="state-revisions"></a>

## 4. 同一段材料，怎样回写和改稿

沿[38 §4 的许澄与钥匙](../domain/38-character-dynamic-state.md#4-同一场戏的前后)作虚构推演。作者要写第四日清晨，许澄独自走到库房门前。她是钥匙的主人。前一日先把钥匙递到弟弟面前，弟弟起初没接，后来才把钥匙系到腰上。

| 问法或改动 | 应用需要给出的依据 | 主创据此怎样接写 |
|---|---|---|
| 倒叙回到弟弟低头看纱布时 | 此时尚未接过。后一刻的收下可供核衔接 | 许澄仍可收回伸出的右手。若要保持后面的交接，就要把动作接得上 |
| 写弟弟将钥匙系到腰上之后 | 这一刻弟弟实际拿着，许澄仍是主人 | 可以写她提醒他别弄丢，不因此给弟弟处置库中物品的权限 |
| 问第四日开门前 | 最后一次证实在弟弟手上。若夜间无其他依据，去向仍有缺口 | 可以写许澄临门找钥匙或去叫弟弟。不能称书中早已交代昨夜归还 |
| 仅在试稿里加一场夜间归还 | 指定试稿可以用那一场。正式版与其他试稿各按原来版本 | 在本稿中接着写开门。回正式稿时仍查正式依据 |
| 作者正式删掉弟弟接过的末句 | 失效的是这处交接依据。若第四日另一段独立写他从腰间解下该钥匙，第四日此刻持有仍有证据 | 交接经过可以未知，不能倒推出从未接过或一定仍在姐姐手里。后文若需改另依作者要求 |
| 作者说“左手写错了”和“从今天能端杯了” | 前者沿错误原件核对受影响的前后用手，后者从这次动作起保留新依据 | 早先的伤和限制照旧，端得起杯子不保证能拉弓。只改受托的段落 |

**试写，不入书。** 仅用第四日清晨走到门前、左手刚受过伤、上一次由弟弟收下钥匙这几项条件。

> 许澄到了库门口，右手往腰间摸了个空。
>
> “阿弟，把钥匙……”
>
> 院里有人经过。她把剩下的半句话咽了回去。
>
> “你过来一趟。”

摸空、有人经过和临时改口都是这场戏的新动作。读者可以感觉到她有所顾忌，钥匙仍在谁手里、来人是否听清，都可以暂时不说。若关键谜底是昨夜谁进过库房，作者尚未给出答案，主创可以保留疑团。普通过渡不必反复请示。若必须推翻已定限制或揭开作者有意保留的谜底才写得下去，再提出这一处取舍。

<a id="state-tools"></a>

## 5. 对查阅工具和实施的影响

**沿用既定分工。** [09E](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-state)通过 Application 层一次查一个人、一个可辨时点和一个方面。十个方面依次覆盖 01–05、06–10、11–12、13–14、15–16、17–18、19、21、23–25、26–27。20 沿 [09D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships)查关系，22 沿 [09F](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-information-gap)查认知。十个方面是查找入口，查情绪可以返回已写反应和反例，不必先生成情绪定论。查原话、长期身份、实际经过或只比时长，各沿已定入口。无需新增 27 个状态操作或通用“覆盖当前状态”动作。

**09E 的五组结果仍沿原设计。** 有直接依据、在条件下可推出、最后确认、材料冲突和暂时未知可以分别覆盖同一问题的不同部分。比如“钥匙属于许澄”有据，“最后在弟弟手中”也是有据记录，“第四日此时由谁拿着”却可能未知。若两份材料对同一时刻同一把钥匙的独占持有人说法相反，先保留双方出处。保存得晚不代表故事中发生得晚。检索遗漏、读取失败与故事中明确没有也要区分。

**主创、后台与作者。** 仅在所写的动作依赖这些情况时查证，能直接用已读有效原文就直接写。应用绑定真实对象、作用范围、版本、查阅范围和续读。后台只从实际取得的材料整理可回查的变化，不补写隐秘经过或判定伤愈。主创可以修正自己的理解。作者正式改变原件或决定后，按授权和真实回执重核相关结果，独立来源仍有效。角色自己作了决定不产生作者授权。

**实施与验收。** [B54 原任务](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)先核 13 的交接前后和回写，再用 08 的旧伤、02 的实际抵达、21 的约定对照。区分相关依据能否查到、有没有进入对应的真实请求、主创是否准确理解、动作最终有没有写对。保留既有 CP1a 未闭环范围。后续自动时间线与全要素检查沿 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)，不据此要求逐章填齐 27 项。

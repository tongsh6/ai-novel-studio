# 人物成长与人物弧光定稿时的设计与实现对照

> 2026-12-27。[人物成长与人物弧光模型](../domain/40-character-growth-and-arcs.md)已按方案 C 整体定稿。这里保留创作目标、项目原有设计、任务、定稿前的实现依据与跨章样本。对实际书稿的文学解读仅供讨论。

[创作目标](#1-从作者想读到的变化出发) · [已有设计与任务](#2-已有设计与任务) · [实现和真实书稿](#3-当前实现与跨章样本) · [完整定稿](../domain/40-character-growth-and-arcs.md#2-资料与创作判断)

## 1. 从作者想读到的变化出发

作者说“她这一回终于开口了，我却觉得她突然换了个人”。主创需要读回她上次为什么不肯开口，看看这次有什么不同，辨认哪一笔没写够。委托改稿时，保留作者喜欢的戏，改动真正影响说服力的部分。作者也可以先写出一个意外的选择，再与主创讨论它对全书的影响。

| 本次会话已定目标 | 怎样评价这次设计 |
|---|---|
| [主创负责执笔和全书统筹](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 当下能写出人物的压力、选择和后果。回望全书能辨认哪里在推进、哪里只是重复、哪些意外值得保留 |
| [有效场景与持续协作](../00-vision-and-engineering-roadmap.md#L149) | 无纲也能写，允许安静的戏、作者改口和人物反复。作者保有创作取舍和正式写入的决定权 |
| [按需求证](../00-vision-and-engineering-roadmap.md#L129) | 查到真实作者取舍、恰当版本和可回读的原段。说明已核范围，不凭取材次数判断质量 |
| [四项工具原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 按创作意图提供能力，减少误用，单一职责。Application 核作品、会话、人物和版本。阅读、解释、提议与正式修改分开 |
| [长篇产出目标](../../product/novel-output-milestones.md#L156) | 跨章、跨卷、换会话后能接着写。读者仍认得人物，重要变化有来处，作者少重复交代或被迫返工 |

## 2. 已有设计与任务

### 2.1 已有设计

| 项目依据 | 已有职责与边界 |
|---|---|
| [08 小说要素](../08-novel-element-model.md#L83) | E07 人物的欲望、深层需要、缺陷与弧光。E09 境界、等级、资源与能力成长。E14 卷内阶段。E19 本章人物变化。E23–E29 场内的目标、阻力、选择、信息差、对白、动作和内心。E33 跨章对照人物变化进度 |
| [08 三态](../08-novel-element-model.md#L137)与[结构边界](../adr/ADR-0028-volume-structure-and-open-volume-action-v3.md#L38) | 原先打算怎样写、正式正文写了什么、到此兑现了多少分别核对。人物变化可以跨卷，允许先写后归纳。文学弧光不受目录中某个结构单元限制 |
| [34 §4.6](../domain/34-novel-element-field-priority.md#46-character)与[35 第 32–33 项](../domain/35-character-profile.md#36-一份小传和两项关联规划) | 成长弧线、能力成长路径分别关联规划和经历。人物可以坚持、反复、退步或走向悲剧 |
| [历史弧光账 E33](../contracts/VS-00F-five-ledgers-three-state-contract-pack.md#L60) | 按人物记录变化设计、当前步骤、最近出场章和出场说明。旧方案有正常、停滞、偏离、恢复、完成、退出等状态，曾用 8 章窗口提示可能停滞。[历史实现](../../../tasks/slices/VS-00F-five-ledgers-three-state/ledger-history.md#L9)主要依摘要中的姓名和别名记出场 |
| [ADR-0037](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md#L138)与[统一主创审读](../contracts/VS-00F-five-ledgers-three-state-contract-pack.md#统一主-agent-下的审读路径) | 旧五本账与自动对账机制已经退役。按需对照正式文字、原有规划和作者取舍的需求保留。允许改纲、改稿、保留有意偏离或忽略误报 |
| [人物逻辑检查](../quality/31-novel-quality-gates.md#L173) | 已提出检查行为是否符合人物动机、关系、状态和所知，弧光有无突兀跳变。历史规则不代表现行自动判定或拦截能力 |

### 2.2 与已定稿的五个人物模型怎样分工

| 已定模型 | 继续由它提供 | 本次要回答 |
|---|---|---|
| [35 长期资料](../domain/35-character-profile.md#33-性格欲望与目标) | 欲望、恐惧、价值取舍、习惯和声音 | 旧习惯曾怎样保护他，后来又让他失去什么。哪些长处应保留 |
| [36 人物经历](../domain/36-character-experiences.md#23-有后续影响时关联的内容) | 具体选择、放弃、代价和后果 | 后来的行动如何受到前次经历影响，有哪些可比较的处境 |
| [37 人物关系](../domain/37-character-relationships.md#24-共同经历与关系演变) | 各自态度、转折和共同经历 | 他只对某个人松了口，还是已改变对一类人的做法 |
| [38 动态状态](../domain/38-character-dynamic-state.md#2-状态资料明细) | 当时能做什么、是否受限、已做什么、即时情绪 | 这次是自己选择还是别无选择，是持续改变还是处境暂时不同 |
| [39 认知与信息差](../domain/39-character-knowledge-and-information-gaps.md#2-资料与创作判断) | 人物相信什么、何时改观，读者看到了什么 | 人物懂了是否能做到。是他真的改变了，还是读者终于看懂了他 |

### 2.3 任务承接

| 任务 | 核对到的范围 |
|---|---|
| [当前 P1](../../../tasks/NEXT.md#当前任务)、[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决) | 当前进行真实长篇连续创作观察。VS-00F 原任务现为待办，保留阶段审读和作者决定。每 10–20 章的观察安排及作者主动发起服务审读，人物变化没有固定周期 |
| [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L76) | E33 有卷章规划来源，已写变化的跨卷核对仍未证实 |
| [B54](../../../tasks/slices/B54-continuity-time-and-state/basis.md#L33)、[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口)、[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 分别承接故事时间、旧章适用范围和修订后证据。B67 已有局部独立出处保留的验证，未证明弧光可以自动重判 |
| [VS-00G](../../../tasks/slices/VS-00G-fact-inventory-run.md)、[B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L228)、[B99](../../../tasks/slices/B99-character-and-faction-views.md) | 有身份、决定和单处经历纠正的基础。关系视图和完整转折展示仍在设计范围 |
| [B42](../../../tasks/slices/B42-model-behavior-evidence-tier.md)、[B56](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation) | 分开核材料是否可用、实际送达、模型采用和成稿效果。自动判断成长合理性等七项后续能力已保留，具体触发与处置另定 |

## 3. 当前实现与跨章样本

### 3.1 当前代码提供的能力

基线 `e849725a`。核过人物读写、规划、工作设计、实际正文、工具目录和归属纠正。未找到可按人物与变化问题直接返回跨卷进展、反证和依据的专用读写入口。已定稿的领域模型还不能直接当成运行中的工具或持久化能力。

| 生产入口 | 能提供 | 不能据此认定 |
|---|---|---|
| [Character](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)、[WorkDecisionTool](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45) | 姓名、别名、身份、叙事角色、小传，以及按真实来源保留的独立作者取舍 | 可以把成长方向写进文字，不表示已经按人物分出多条成长线并持续核对 |
| [Outline](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8) | 卷纲 `arc_stage`、章纲 `character_change`，场景的目标、议程、阻力、转折、后果、信息变化 | 卷章目前可用文字表达多个人的计划，不能按字段存在就判定谁已发生某种转变 |
| [prepare_chapter_work](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L88)、[历史工作设计](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L184) | 主创能拟本章写法，后续按原来源回查当时的工作设计 | 写前构想与作者确认的大纲、实际采纳的正文各自独立。采用一稿不自动确认对人物的全部解释 |
| [人物经历](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)、[作品档案](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L341)、[正文依据](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437) | 可选实际言行，按章或全书查已有整理，回到正式章和实际片段核对。改章后核对有关出处 | 一处选段不足以证明一贯如此，查不到也不能推断从未发生。未见按人物保证查全所有关键选择的入口 |
| [当前主创指令](../../../apps/novel_application/lib/novel_application/session_history.ex#L17)、[后台整理](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L9) | 主创可以按委托理解、查证、写作和回读，后台可整理指定材料中的言行 | [本次会话确认的系统级全文](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#longform-authoring-review)与[分组工具设计](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)要和当前实发区分。没有依据宣称已有连续自动弧光评判 |

### 3.2 真实书稿里，张小葵和韩岳勋分别前进了哪一步

只读核对已有章节记录、正式原文读取、工作设计、提案与采用回执。这里明确区分作者委托、模型构想、实际发生和本次读法。

| 来源 | 可以核实的内容 | 对结论的限制 |
|---|---|---|
| [第 37 章《灯下》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4315) | 张小葵提出两人以后共同记账、当晚交换所得，韩岳勋答应。两人商量了去留和分工 | 双方此前已经能商量。不能把后来的合作笼统写成第一次 |
| [第 46 章《北道》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4403) | 韩岳勋教过他如何观察。到谷口时张小葵先判断不进镇，韩岳勋接着提出落脚处 | 他已能主动判断。若后续还只设计成他第一次敢提建议，就会重复前文 |
| [第 48 章委托与工作设计](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4421) | 作者要看韩岳勋主动查爷爷，张小葵也能帮上忙。主创工作设计希望表现他从跟着学走向能搭手，也让她开始认他的判断 | 委托要求本章写出行动。关于阶段、第一次和长期变化的解释仍需对照前文 |
| [第 48 章《谷西》已选稿](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4422) | 韩岳勋主动问路、追查，想往炭道深处走。张小葵拉住她，说明巡道换班的风险。她收回脚步，决定撤退。巡逻随后出现。两人后来分工，韩岳勋肯定他看得细 | 主动追查、制止、根据对方的理由改变行动、同意分工分别成立。讲定下一步不证明两人都已经完成各自任务 |

**本次文学判断。** 张小葵的可见差异从提出自己的判断，进一步到对方已迈步时敢冒着冲突的风险制止。他手心有汗，旧有顾虑仍在。韩岳勋愿意听取具体理由并亲自决定退，仍保留追查爷爷的主动权。两人的相互影响比一句“他成长了”更有说服力。

**最强的另一种解释。** 巡道风险很快就能验证，听对方一次也可能只是当场权衡。若要判断她是否真正愿意分担决策，后续可选一个无法马上验证、又事关爷爷的情境，看她怎样处理他的异议。若要判断他是否能独当一面，可看判断失误后他如何承担后果。都只是后续写法的可能性，无须马上安排一场专门考验。

**取证范围。** 2026-12-26 本机调用记录第 393、395 行，已选第 37 章全文 3,099 字，重点 t59–60。2026-12-27 第 124–136 行，核对委托、`character_change`、第 46 章 3,366 字原文 t62–64、第 48 章第三稿 4,747 字及其同一交付的采用回执。第 48 章工作设计和正式选中稿所对应的请求中，均见第 46 章原文及取材引用，未见第 37 章整章读取结果。第 37 章的比较来自此次回查。没有断言主创当时已经做过这份跨章分析，也未核查全书每次出现。

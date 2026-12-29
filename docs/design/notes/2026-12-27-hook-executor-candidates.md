# 哪些创作问题值得新增 Hook 执行器

> 2026-12-29，11 项候选的必要性审核结束。仅 [05](#rule) 和 [07](#direction-review) 有条件保留，均未批准注册。首期仍按 [B105](../../../tasks/slices/B105-authoring-hooks.md#hook-start) 迁移已有执行器。保留全部原编号、裁决与证据。

**已移出独立执行器候选。** [01 多稿修订对照](#revision)、[02 正式改稿后的影响追查](#impact-review)、[03 故事时间与人物处境核对](#story-time-review)分别归回修订交付、按需追查、时间管理与人物处境取用。[04 人物知情与读者揭示](#knowledge-review)、[06 伏笔与悬念进展](#suspense-review)、[08 人物成长与关系转折](#growth-review)归入全书综合审读，保留人物专项审读。[09 场景效果与语言审读](#scene-review)按当稿和跨章分工，保留场景与语言专项审读。[10 下一章任务建议](#next-chapter-review)归主创正常接续创作。[11 每章全要素检查](#element-check)归主创交稿前自检。

[05 有条件保留](#rule) · [07 主动的全书综合审读（有条件保留）](#direction-review) · [11 已移出，转交稿前自检](#element-check) · [暂不另设](#outside) · [已移出项](#removed)

## 为什么值得在某个时机主动做

按[愿景 §2.3–2.5](../00-vision-and-engineering-roadmap.md#L110)、[持续协作](../00-vision-and-engineering-roadmap.md#iterative-authoring)和[创作效果原则](../00-vision-and-engineering-roadmap.md#authoring-value)，优先考虑能少让作者重讲一次、保住好段落、让人物的选择更可信，或让读者等到回应的工作。沿[首期设计](../domain/25-maintenance-hooks.md#hook-refactor)把触发时机和执行能力分开看。

按[愿景 §2.10](../00-vision-and-engineering-roadmap.md#whole-book-navigation)再问一步。作者只说“继续”，主创也没先想起某条长线时，应用怎样让值得发展的旧线、人物选择和当前方向重新进入创作判断？评估执行器时，既要审查漏掉重要发展的代价，也要看能否尊重作者选择绕路、保留悬念或改向。

- **时机。** 有真实变化或明确委托，晚一步可能已经交出有问题的稿，或作者又得从头翻书。一次查阅足以解决的事情，先由原工具完成。
- **额外依据。** 程序能比较原件、版本、实际变更与明确的先后关系。文学审读要说清本次多看了哪些前后文、反例或相互独立的来源。给同一份材料再问一次，不足以证明有增益。
- **接下来谁用。** 要能指出主创下一处可以改什么，或作者可以据此做哪项取舍。按真实成稿、反馈与下一次使用评估。保留无需检查就能写对的样本，以及误报、等待和打断创作的代价。

<a id="rule"></a>

## 05 世界规则分项整理与重核（2026-12-28 作者确认有条件保留）

**已定范围。** [方案 D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-part-selection)确认按需复用作品变化 Hook。正式采用的完整条文为准，前台可以直接用。正式换版时，原业务立即停用失据的分项及其计算结果。[原任务 G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#world-rule-parts-delivery) 仅对有持续维护价值、后续确实要用且前台尚未完成的分项安排整理与重核。

**实际观察。** 在 `ece5ca0e` 对照生产路径和《天龙八部神游记》前 87 章的开发库记录。8 条正式世界规则均为第 1 版，均无被替换的前版，8 份设定交付也都未指定替换目标。“力量体系”已写明无忧心法在成长中的作用。[第 87 章复盘](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4732)发现正文写了走避、桩架与受伤，尚未充分展开内功成长。应先核主创取得了哪些依据、怎样安排下一场戏。这个样本无法证明分项重核能改善武学线，也没有检验过换版重算。

[正式替换](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)已核旧文和版本，[历史桌面验证](../../../tasks/slices/Q1C-adopted-content-revision.md#L44-L52)覆盖旧提案不能覆盖新版及重开取材。当前[任务登记](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L42)和[后台处理](../../../apps/novel_application/lib/novel_application/work_review.ex#L45)尚无世界规则分项链路。

**什么情况下值得排队。** 按[设计中的寿命代价例](../domain/41-worldbuilding-and-world-rules.md#L273)，同一人三次成功突破，均由本人支付，无豁免、替付和恢复。作者把“每次损十年”追溯改成“首次损十年”，累计损耗由三十年变为十年。若故事里第三次之后才改法，前三次仍损三十年。

- 当场问一次，依据齐全就直接计算。只改待审稿、反复查阅或刚保存一条新规则，都不自动增加一次模型调用。
- 若作者要求持续跟踪多人代价，或已有多处还在使用的累计结果依赖旧版，应用能依据明确的来源找到受影响的部分。前台已经核完的直接复用。余下确需跨次接续的工作才有单独调度的价值，重开后能继续核实，作者不必逐人重述。
- 执行器只能沿已知依据核对。缺少实际突破次数、支付者或新法生效时间时保留缺口。条文要求“心甘情愿”时，人物的动机仍交主创结合原文判断。

**承接。** 按[执行器范围](../domain/25-maintenance-hooks.md#world-rule-hook)核实后台接续能否减少重复核对及后续成稿实际用了哪一版结果。没有需要独立接续的工作时不派单。具体接入与验证归 G4，首期 B105 的迁移范围不变。

<a id="direction-review"></a>

## 07 主动的全书综合审读（2026-12-28 作者确认有条件保留）

**原“主线与创作方向复盘”升级为[主动的全书综合审读执行器候选](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#whole-book-review-hook)。** 主线与创作方向是综合审读要回答的核心问题。按[愿景 §2.10](../00-vision-and-engineering-roadmap.md#whole-book-navigation)，作者只说“继续”，主创也要看得出眼前这一段正在推动什么、哪些重要发展可能被挤掉。已有[人物知情与读者揭示](#knowledge-review)、[伏笔与悬念进展](#suspense-review)、[人物成长与关系转折](#growth-review)、[跨章节奏与语言](#scene-review)可在同一次审读中按需对照。不再单列只看主线的复盘执行器。作者仍可指定人物、场景或语言问题单独深读。

**现有能力与缺口。** [第 28 章后](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4116-L4124)作者主动点出四条长线，主创查档案和正文后提出走向，新会话能找回相关取舍。[第 31 章前](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4201-L4205)又是作者先指出调查占用过多篇幅。两次都说明有人发起时可以复盘，尚不能证明普通续写中能主动发现问题。

当前[开轮概况](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L119)提供进度、数量和配置情况，[应用补上](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L110)作者决定与已有大纲的读取入口。单看这份概况无法判断无忧谷受威胁后，主人公采取了什么行动。先沿 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#knowledge-delivery)补齐已有方向与依据的主动供给，沿[主创职责](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)把全书判断用于本次创作。两项都不应等后台任务结束。

**实际请求。** 基线 `d7ec9d7d`，只读核对《天龙八部神游记》前 88 章。按章位取初次交付的正文，用同一回合、运行和交付调用引用定位实际 `propose_prose` 请求，88 章各对应一份。与[正式稿交付取样](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4654)口径不同。

- 60 份请求消息能匹配本书完整主目标原句。第 29–88 章的 60 份请求中，55 份在工具消息里能同时找到[四项取舍](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4120)各自的原话与引用。这四项分别涉及回谷、李秋平逐步显形、保留谷口妇人的身份疑问和实际学武。历史消息也会随请求带入，不能算作 55 次主动查阅。未匹配原句也不证明没有等价材料。
- [第 76 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4643)和[第 81 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4679)首稿交付后的答复都提到没有碰李秋平这条线。值得审的是，作者希望她逐步显形，同时没让主创坐实谷口妇人的身份。能否在保持身份存疑的前提下，让早先有人寻找张小葵这件事影响人物眼下的选择？既不能从未点名推出人物全无进展，也不能把暂不认定身份扩大成整条线无限搁置。

| 对照 | 对创作方向的判断 |
|---|---|
| [第 59 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4521-L4524)首稿请求 `pcall_my53gx3s_341` 含主目标和第 25 章的威胁。作者已要求一品堂重新进入调查 | 张小葵验出深沿秤盘的问题并自报身份，处境有变化。商行与一品堂是否有关仍待求证。要看后来这个选择给谁带来什么后果，不能只按开头重提一品堂就宣布主线已经推进 |
| [第 64 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4555-L4559)首稿请求 `pcall_my59zk4j_2ep` 含主目标及第 43 章习武材料 | 张小葵遇袭时用上桩架，护住簿子也受了伤。人物能做的事和承担的代价都变了。作者这次明确要求看学武效果，不能拿它证明系统已经能主动发现机会 |
| [第 70 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4601-L4604)作者想暂离调查，孩子攥住归来的母亲的袖口 | 重逢回应了人物牵挂。保留作者选择的停留，不因调查暂停而硬塞线索或发出警告 |

**何时值得独立执行。** 作者当场要求复盘，或主创凭本轮材料已能提出建议，直接用同一主创完成。独立调度的理由是跨章对照确实需要额外阅读，而且若等作者先问，下一场重要选择可能已经写过。例如正式书稿已有新的后果，需要结合早先的取舍和上一次审读范围，重新比较几条长线的变化。执行器可在已授权范围内补读并把具体段落、已发生的变化和仍未定的判断交回主创。作者改向或依据换版后先复核适用性，不把旧意见当新要求。不能把“已确认跑偏”设为启动前提，不能只靠固定章数、人物缺席或名字再现作结论。

**何时才值得注册。** 沿 [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#whole-book-review-hook) 和 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery) 对照同一书稿。先看主动供给和主创正常判断能做到哪一步，再看独立安排的一次综合审读有没有提前发现影响下一稿的选择、减少作者重述，并在作者选择绕路或改向后停止旧建议。若只重复已有判断，或多出催促却没有改善成稿，就不单独注册。具体触发、结果复用和资源调度未定，首期 B105 迁移范围不变。

<a id="first"></a>
<a id="reading"></a>
<a id="shared"></a>

## 七项已确认的自动化需求如何承接

[七项自动化需求](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)中，全书时间线沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#time-relation-capture) 和 B56 CP3 继续承担跨章维护与回改重算。伏笔回收的自动判定由 [B56 CP2 与主动的全书综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#suspense-review)共同承接。人物成长合理性沿 [B56 与人物审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#growth-implementation-scope)核实。自动评价小说质量沿 [09 的分工](#scene-review)与 B56 核实。自动生成下一章任务沿 [10 的分工](#next-chapter-review)由主创承接。方向偏离见 [07](#direction-review)。[11](#element-check) 归主创交稿前自检，覆盖义务不变。

<a id="outside"></a>

## 当前先沿原入口解决

- **写前。** 方向、现行规则和已有大纲归 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#knowledge-delivery)。找对作者指定的原稿、保护手改、恢复已交稿件沿现有会话和稿件职责。不能把跨会话重述一概归因于没有后台任务。
- **取材中。** [买秤查证](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#hook-delivery)已见检索不全和读过后仍写错。优先核正文续查、[人物经历](../../../tasks/slices/VS-00G-fact-inventory-run.md#experience-implementation-scope)与[关键剧情事实](../domain/22-continuity-model.md#plot-implementation-scope)能否找到对应原件。仅凭搜索未完，额外执行器也不知道第 17 章最重要。
- **交稿与正式写入。** 版本、实际写入范围、授权、撤销及回执由原业务直接保证。提案兑现、对话小传、读章补查和工作台刷新已经在首期范围。暂不恢复固定逐章摘要、全书无差别巡检、自动合稿、自动改正文或自动作答。

逐项讨论时，先看已有入口能把同一份委托和原稿处理到哪一步，再看执行器额外发现了什么、作者是否少做了无谓的返工。允许得出“改原有能力就够了”的结论。

<a id="removed"></a>

## 已移出候选的历史记录

<a id="revision"></a>

### 01 多稿修订对照（2026-12-27 作者确认移除）

**不新增独立执行器。** 作者确认将标题与正文的组合修订、沿指定底稿保留有效改动和核实最终交稿说明归回 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revision-delivery)。保留现有阅读器版本对照及[原验收反例](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#revision-comparison-audit)。以下为当时的判断依据。

[第 44 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4382)作者既要换成《蜡方》，又要删去无依据的关联。第四稿标题对了，正文仍在。第五稿删对了，标题仍是《一炉蜡》。主创自行读稿后，最终第七稿做到了两件事。这里已有自纠能力。若改名和改正文能沿同一稿一次完成，额外复核的收益就会降低。

[第 77 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4658)作者已明确要求删除两句虚构对白。第四稿删掉两句，第五稿又从第三稿起修，两句都回来了，第六稿再删。第七稿才是最终采用的版本。两次修订各自有合法的底稿，单看任何一次的版本校验，都答不出同一委托的前一项修改有没有保住。

现有[版本辨认](../ui/42-card-system.md#p1-2-draft-recognition)和[修订来源](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L400)可以帮助找稿。值得讨论的增量是跨几次实际交付对照同一项修改。若作者要“留一版借秤的误会，再试一版真买”，这两份不同的稿子都应保留。更不能把“正文中两句消失”扩大解释为整段买秤经历都写对了。[第 78 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4665)终答与实稿仍有出入，说明还要按实稿检查结论。

**最有力的支持证据。** 第 77 章第六稿沿第五稿修改。第四稿把“昨儿”改为“上回”，第五、六稿却都保留“昨儿”。只比较第五和第六稿看不到这次回退，跨稿对照能指出它。可第四稿仍写“上回是你接的她”，作者要求的是“上回是我接的她”。照搬第四稿会把人物指代继续写错。主创还在终答里说已经改成“上回”，与实际交稿不符。

**移除理由**

- **修订操作。** 第 37、44 章主创都已明确说出改名与改正文分散在两稿。现有[工具输入](../../../apps/novel_application/lib/novel_application/prose_input.ex#L18)分开表达这两种修改。应先核同一稿能否一次承接两项要求，或沿已改好的正文继续改名。再提示“有两份稿”不能把两项修改落到一稿。
- **版本对照。** 已有[阅读器对照](../../../frontend/src/components/workbench/MaterialReader.tsx#L120)和主创的原件回读。程序可以指出哪句回来了，但不能靠出现顺序判断作者要合并、另试一版，还是撤回上次改动。把每处分歧都上报会打断正常试写。
- **确认结果。** 最终答复要核对作者所指的稿和实际交出的文字。只改出一份新稿也会漏改或说错。[已有实窗样本](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2498)中，删掉了认出名单上第一人的交代，答复仍称认出了他。单靠同底稿多稿触发会漏掉这种情况。

**后续验证。** 沿原修订和交付入口复验这些场景。现有裁决不增加独立模型审读、自动合稿或交稿拦截。

[前 78 章取样](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#hook-revision-samples) · [前 79 章必要性复核及逐次请求](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#revision-comparison-audit)

<a id="impact-review"></a>

### 02 正式改稿后的影响追查（2026-12-27 作者确认移除）

**不新增独立的通用自动追查执行器。** 作者确认将有效需求归回原有能力。原业务负责版本和失效，已有派生资料按各自职责重核，主创按需查来源、重读后文并说明影响，作者决定是否修改。执行与复验见 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#impact-executor-audit)。[16 的独立反查](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary)已另行定为有条件候选。

**审核依据。** 假设作者把第 64 章张小葵受伤的部位从左肩改成右肩，担心几十章以后又写错。这里要回答三个不同的问题。

| 作者关心什么 | 可依靠的能力 | 是否需要 02 |
|---|---|---|
| 下次还会把旧材料当现状吗 | 原提交、版本核对和读取资格应立即排除失据材料。独立依据保留，待审稿不改变正式事实 | 这项保障不能等后台成功 |
| 哪些稿曾经明确用过这版材料 | 给定稿可查历史取材。从一版材料反找相关稿，由 [16 的反查候选](2026-12-27-story-analysis-and-coordination.md#source-directions)与原读口比较 | 值得按需查。是否需要单独工具与是否自动追查分别判断 |
| 后文哪些地方真的得改 | 主创沿已知关联、原文检索、相关人物与故事时点重读，区分明示、推断和另一处独立依据。作者决定是否改稿 | 存在阅读与判断需求，引用本身不足以触发批量纠正 |

**同一处改动，三种找法。** 这是在[前 80 章正式原文](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#impact-executor-audit)上做的假设对照，实际没有改书。

- 直接反查第 64 章，得到第 65、66、67、68、74 章。第 74 章明确写到伤的是左肩，但第 67、68 章有关伤势的文字未点明左右，只换侧别时可能仍然成立。
- 读后文还能在第 76、78、80 章看到左肩下垂或恢复的文字。三章都没有直接引用第 64 章，值得重读。第 31 章也写过左肩伤，不能仅凭同一个词判定是哪一次受伤。
- 沿每一层取材关系继续追，会把第 65–80 章全部列出。若作者只改了第 64 章一处无关措辞，按章反查仍会列出同一批旧关联。这样的清单很难直接替作者省下翻书工作。

**支持自动追查的最强理由。** 作者未必记得很久以后哪一句还用着旧设定。如果同一条规则被多次修订，且已有少数明确绑定旧版、还在使用的计算或资料，合并重核能避免下一次误用。已有[世界规则分项重核](../domain/25-maintenance-hooks.md#world-rule-hook)承接其中一类需求。即使只在有明确引用时触发，先要看这些稿是不是仍在用。实查 14 次取舍调整与撤销，12 次关联到旧引用，去重后涉及 7 份交付稿，均未正式采用。给作者列成 7 处后文冲突会凭空增加负担。

**保留的反例。** 只改措辞、另有独立来源、人物故意说错或换版后仍成立时，不能仅凭引用判定后文有错。确有遗漏时沿原任务核实，不能自动改写后文。

<a id="story-time-review"></a>

### 03 故事时间与人物处境核对（2026-12-28 作者确认移除）

**从独立 Hook 执行器候选中移出，业务需要保留。** [15 方案 C](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary)已将时间接续、可靠推算和提供当前前提交给应用。当前处境沿 [09E 和人物动态状态](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)核实。原业务保障材料资格、正式版本和失效，主创解释时间语境、人物选择和写法。知情与揭示另见 [04](#knowledge-review)。

[第 74 章的伤势](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4630)需要知道伤在哪一侧、下一场要做什么，不能仅按经过天数推断恢复。[第 78 章的复核](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4718-L4722)和[第 83 章的取材核对](../../../tasks/slices/B54-continuity-time-and-state.md#time-material-delivery)表明，仅再送一遍原文没有已证实的独立收益。人物也可能有意逞强或说错，不能用时间检查直接拦稿。

原有自动时间线、跨次接续、改稿重算与原生验证义务沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#time-relation-capture) 和 [B56 CP3](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery) 承接。[主创按需明确整理](../domain/22-continuity-model.md#time-relation-decision)与[独立前台工具](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-tool)均已定。若将来出现新的独立整理需求，应明示额外依据与使用者，另行裁决，不随本次自动注册或调用模型。

<a id="knowledge-review"></a>

### 04 人物知情与读者揭示复核（2026-12-28 作者确认移除）

**复核归入 [VS-00F 综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#knowledge-review)，不单设 Hook 执行器。** 创作时沿 [B64 与 09F](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-scope)按需核对消息来源、人物获知和读者所见。正式改动一次告知后，依据的失效与后续追查沿 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)办理。

主创写[第 79 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4668)初稿前读过第 78 章，仍把韩岳勋回家转述的三日之约写成张小葵在场亲耳听见。修订稿纠正消息来路，保留张小葵对起算日的疑问。[第 69 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4593)远望木牌时，远处看不清仍可引出夜里的担心。两例都需要对照成稿与前文，也要容得下有意试探、误认和谎言。尚无证据表明为此另跑一次专门审读比综合审读更有效。

<a id="suspense-review"></a>

### 06 伏笔与悬念进展审读（2026-12-28 作者确认移出独立执行器候选）

**作者确认归入[主动的全书综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#suspense-review)。** [B56 CP2](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)保留自动判定伏笔是否回收的需求。[连续性模型 §29](../domain/22-continuity-model.md#foreshadowing-response)要求对照前后原文，逐条说明回应和留白。作者决定是否正式确认、修订或停止追踪。

**对照前后稿。** 基线 `d7ec9d7d`，只读核对《天龙八部神游记》第 75–88 章最新正式回执所指的已采用稿、第 76 章五份交付及首稿请求。以下是对原稿的审读，未运行新执行器。

| 当时读者可以追问什么 | 后文实际写了什么 | 对创作的用处 |
|---|---|---|
| [第 75–76 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4639-L4645)井边是谁，约好闩上的门为什么开着 | 首稿认出张小葵，只解释了昨天迎客。第二稿补上今天打水忘闩，正式稿保留 | 回应了人影，仍会漏掉门。核对续写稿时读前章结尾，区分两天的开门缘由，无须为两个短悬念先建档 |
| [第 76–78 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4645-L4665)来客会不会再来，旧秤砣该还给谁 | 第 77 章来客如约出现，称报秤人姓韩，原主身份仍未证实。第 78 章拓片与井台刻痕相似 | 下一场可以从查原主推进，无须再猜她是否赴约。“第五日再来”也没许诺当日揭开原主身份 |
| [第 87–88 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4724-L4752)伙计在怕什么 | 伙计说怕那张纸要动，另说“我烧我的”。他自己烧什么还没说 | 已答一部分，又引出新疑问。人物的说法仍需查证，保留读者继续追问的空间 |

第 76 章首稿 `art_my5oy4us_3jz` 的交付调用与物理请求 `pcall_my5ov8im_3jg` 对应。请求中的第 75 章读章结果已有门闩约定、当下门开着和人影。第二稿 `art_my5pb7xa_1m` 补上今日开门的解释，第五稿 `art_my5pt65n_tv` 与正式正文相同。说明读过仍可能漏答。没有同稿对照能证明单独再审比综合审读少漏、少误报。

**作者没有提醒时，应用能否帮助主创想起更早的承诺。** [第 25 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4032)一品堂来人说“药铺怎么办的，谷就怎么办”。[第 29 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4124)仍在追问药铺和谷的先后。[第 87 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4724)阿婆说自家铺子叫一纸存单搬走了。[第 88 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4746)又留下“伙计自己烧什么”的新疑问。查清无忧谷遇袭、看清一品堂渗透、保护谷里人仍是[本书方向](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4732)。旧威胁让阿婆的遭遇多了一层意义，但还不足以认定两案同源。

第 88 章三次交稿分别对应物理请求 `pcall_my62drr0_ca`、`pcall_my62xxj6_1af`、`pcall_my64e16l_h`。核对交付引用及请求消息，三次均未逐字匹配第 25 章上述原话或本书完整主目标。首稿请求确有第 29 章关于药铺和谷的证词，也有阿婆讲存单的原话。不能据此说主创没有相关依据，或仅补一句话就能改善成稿。

**续写建议示例，未写入作品。** 作者只说“继续”时，可以让张小葵面临一个选择。现在给谷里报信，怎样才不牵连阿婆？等查清初一的火再报信，会不会太迟？也可以先写两人商量怎么守信，暂不回谷。旧威胁改变了眼下的选择，纸号和一品堂有没有关系仍可留待后文。作者决定继续查火，就沿这个选择写。作者明确另定全书方向后，再按新意图看旧承诺还有什么意义。

**独立执行器能多做什么。** 截至第 88 章，本书没有单列的 `FORESHADOWING` 条目。只查[已有档案](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L110)会漏掉正文中这条威胁。[G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#foreshadowing-scope)的 09J 查已留档内容，12B 拟新增伏笔，两项都不裁定回收。要发现上述机会，仍需把全书方向、旧章、当前人物的承诺和新稿放在一起审读。另做一次同样的跨章阅读，尚未证明能补上综合审读的遗漏。

**需要主动照应的场景。** 若作者明确要求最迟在某章揭晓，应用可依据有效决定和实际章位，主动把这条问题交给主创核对。即使没有期限，关系到全书方向的期待也应在相关续写或阶段审读时有机会重新进入视野。不能等到主创已经判断“后文回应了”才触发。明确期限、最早允许揭示的条件与有意留白分别对待。调序、撤去铺垫后沿[已有依据](../domain/22-continuity-model.md#foreshadowing-maintenance)重核。沿用[逐条预期和作者裁决](../../../tasks/slices/VS00F-information-ledger.md#L155-L161)，不从[早期草案](../quality/31-novel-quality-gates.md#L203)推定已授权扫描、拦稿或更新正式状态。

<a id="growth-review"></a>

### 08 人物成长与关系转折审读（2026-12-28 作者确认移出独立执行器候选）

**作者确认纳入[主动的全书综合审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#whole-book-review-hook)，保留[人物专项审读](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#growth-implementation-scope)。** 主创当稿自审、正常续写和作者点名深读均不等 07 注册。[B56 自动判断成长合理性](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)与 [B99 关系和转折的查改](../../../tasks/slices/B99-character-and-faction-views.md#relationship-scope)仍由原任务承担。

**要解决的创作问题。** 主创准备写两个人再次共同冒险时，能否在作者提醒前看出他们现在敢对彼此说什么、哪些事仍得各自作主？按[人物成长与弧光](../domain/40-character-growth-and-arcs.md#growth-implementation-scope)对照相似处境下的选择、代价和反例，按[人物关系](../domain/37-character-relationships.md#relationship-implementation-scope)核双方意愿、合作条件、名分和对外说法。已有审读要求见 [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#growth-implementation-scope)。

**同一对人物，几次不同的选择。** 在 `d7ec9d7d` 只读核对《天龙八部神游记》的正式稿与实际交付。下列为审读意见，未据此修改作品或人物资料。

| 书稿 | 可以支持什么判断 | 应保留的另一种可能 |
|---|---|---|
| [第 37、46、48 章](2026-12-27-character-growth-and-arcs.md#L72-L77)两人商量去留，张小葵先提出不进镇，后来拉住韩岳勋的袖口，说出换班的风险。她收回脚步，自己说“退” | 张小葵已有主见。对方已经迈步时，他开始敢当面拦她，手心仍有汗 | 巡道随后印证了他的判断。判断失误时两人如何相处，单凭这件事还看不出 |
| [第 61–63 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4534-L4552)张小葵肯为抱档的事签自己的名，却把保状上搭手的位置留空。韩岳勋答应合作，明说查旧册未必事事相告，最后自己写下“韩” | 一处是替同伴担风险，一处是让同伴选择要不要担风险。这两次签字放在一起，能看出互信的分寸 | 她肯搭手，仍有自己的目的。不能据此推定张小葵可以替她决定下一次冒险 |
| [第 85 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4704-L4708)初稿旁白称“两口子”。作者纠正后，正式稿保留两人谈孩子和家里哪一样“是真格的” | 共同照料孩子带来的牵挂可以继续发展 | 亲近、对外掩护和正式名分分别核实。纠正称谓时不要删掉已经写出的感情 |

**第 63 章的三稿能证明什么。** 对照第 61–63 章共 12 份正文交付，各章末稿均与最新正式回执所指的已采用正文一致。第 63 章三次交稿的调用引用分别对应 `pcall_my58o3li_gn`、`pcall_my591owg_kp`、`pcall_my59bhcp_1ka`。每次请求中的第 61、62 章读章结果按原顺序拼接，均与两章正式正文逐字相同。

- 初稿把前夜口头约定写成誊本上已有“韩”字。作者指出后，第二稿又写成张小葵代她落字，随后却称是她亲手画的。作者再次指出后，第三稿才写出她在炭行亲自提笔。核对这次行动的主体，直接影响读者能否看见她自己的选择。
- 另核第 62 章的[人物经历来源](../../../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex#L105)。观察时后台留有 3 条选段，均未选中她应允并说明条件的对话，未见该章前台成功选段记录。仅依靠这些选段会漏掉关键条件。第 63 章实际请求已有原文，不能把这次误写归因于选段不全。沿 [G3](../../../tasks/slices/VS-00G-fact-inventory-run.md#experience-implementation-scope)复核相关经历能否带回原文，后台选段不负责判断弧光是否成立。

**单设执行器最有力的理由。** 全书复盘可能看见两人共同接下差事，却忽略谁有机会拒绝、谁实际签字。次要人物的选择尤其容易被主线遮住。但作者只想看韩岳勋这条线时，主创可以围绕她单独回读。普通续写时，[07](#direction-review)也可以把同一组段落放在一起看。正式入书后再启动审读，已经来不及免去本次两轮纠正。额外模型调用能否更早发现问题，尚无对照证据。

<a id="scene-review"></a>

### 09 场景效果与语言审读（2026-12-28 作者确认移出独立执行器候选）

**当稿归主创自审，跨章问题归主动的全书综合审读，保留场景与语言专项审读。** [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#scene-language-review)承接当稿的场景效果、人物口吻、措辞和作者指定范围的深读。[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#scene-language-review)承接跨章节奏、叙事反复和人物口吻趋同。日常审读不等 [07](#direction-review) 注册。[B56 自动评价小说质量](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)继续保留。

**审核的问题。** [有效场景优先](../00-vision-and-engineering-roadmap.md#L149)看读者在这一场经历了什么。[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)还要看连续几章读下来，熟悉的写法有没有带来新的感受。作者只说“继续”时，主创能否在交稿前发现一段话抢走了重逢的分量，或上一章刚说清的事又讲了一遍？

**同一种写法，三种取舍。** 基线 `d7ec9d7d`，只读核对《天龙八部神游记》原稿、修订及试写中的作者侧反馈。第 70、83 章末稿与正式回执所指正文逐字相同。第 89 章只比较前两稿和紧接着的反馈，不据此认定正式结果。

| 场景 | 具体读感与反馈 | 审读应帮助主创做的选择 |
|---|---|---|
| [第 70 章《上门》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4599-L4604)母子重逢 | 第二稿让久别的乌氏拿出孩子的吃用账，孩子也说起大人的画圈规矩。反馈希望先感受重逢。第三稿孩子攥住母亲袖口，下一轮明确喜欢这个动作。正式稿让母亲教他把圈画圆 | 让孩子用自己的动作表达依恋。保住袖口和画圈带来的变化。这里要改的是谁在说、此刻会怎样说，不能把孩子的台词改得更像大人的道理 |
| [第 83 章《半页》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4692)两人回家对纸 | 这一次反馈明确要求回家对账。纸上有十二册，韩家也有十二本。两人对上了数，仍不能认定是同一批东西。修后反馈认可对纸这一段 | 保留对照的过程。它让两人看见证据的限度，改变下一步能下的判断。若把第 70 章的意见当全书禁令，会误删这一场 |
| [第 88 章《递话》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4746)接第 89 章试稿 | 上章末已数过纸号、初一、城外和伙计自己的火。初稿又把四格逐一摊开，商量探路，到章末还没有出城。反馈要求保留两人谈能否当场许诺，压缩复述。第二稿让韩岳勋出城看路，随后反馈认可节奏改善，也指出计划往北却从南关出城 | 留下会改变两人做法的谈话，让读者看到做决定的后果。节奏有改善，路线仍要另核。单看“出城”一词，两稿都出现四次，无法看出行动是否发生 |

**交稿前能取得什么。** 第 70 章五稿、第 83 章三稿、第 89 章头两稿，均按回合及交付调用引用定位同一份物理请求。十次都带有[交稿前从读者角度连读的指令](../../../apps/novel_application/lib/novel_application/session_history.ex#L21)，工具均开放内部试写和直接交付，十份均直接交稿。对应回合未见内部试写或按内部稿引用回读。指令出现不能证明做过独立通读，直接交稿也不能推断主创没有自行斟酌。

- 第 70 章第三稿请求 `pcall_my5hbm2z_1ao` 带有重逢时别急于对账的反馈，第 83 章第二稿 `pcall_my5y0fl3_3t4` 带有回家对账的要求。一次委托的对象与后续适用范围沿[风格与约束](../domain/23-style-and-author-intent.md#writing-implementation-scope)和 [G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirements-delivery)核实。
- 第 89 章初稿 `art_my6538fz_vn` 对应 `pcall_my651ibr_v3`，工具消息已有上章四格原文。第二稿 `art_my65qdoy_t` 对应 `pcall_my65p3dl_h`，请求已有压缩复述、让出城行动实际发生的反馈。以上是现有创作回合的对照，尚未验证独立审读能否提前发现这些问题。

**单设执行器最有力的理由。** 起草者知道自己打算写什么，容易把计划中的行动当作读者已经读到的经历。让另一个读者先看原稿和相邻段落，不看起草者对成稿的评价，可能更容易发现这种落差。若要减少第一次返工，检查必须发生在交稿前。交稿后才启动，作者已经读到了问题稿。现有[内部试写](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1352)和[回读原稿](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L248)可以支持主创按需重读。独立视角的新增发现、误报和同一本地模型串行等待，先沿 [B50](../../../tasks/slices/B50-multi-agent-current-boundary.md#按需的独立复核)比较。没有依据要求每稿再读一轮。

<a id="next-chapter-review"></a>

### 10 下一章任务建议（2026-12-28 作者确认移出独立执行器候选）

**建议归主创正常接续创作。** [G1 全书导航](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint)提供当前方向与有效依据。[07 主动的全书综合审读](#direction-review)有适用的审读意见时供主创参考，日常接续不等它注册或完成。作者想商量时给出可调整、可舍弃的建议，写作委托明确时可直接起稿，作者改向后按新取舍继续。由 [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#next-chapter-suggestion)与 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#authoring-instructions-delivery)核对接续效果，不增加每章必答、固定任务单或独立后台预生成。

**已定需求。** [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)保留自动生成一项作者能改、能舍弃的下一章任务。按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)，这项建议要让主创看见眼前事件的后果和全书值得发展的方向，说明下一场谁要作什么选择、为什么此刻值得写、还有什么可以暂缓。只讨论时不擅自起稿，生成建议也不授权写入。

**百章中的三种接续。** 基线 `e24314b7`，只读核对《天龙八部神游记》的对话、交付、正式稿和对应模型请求。除第 89 章起笔记录为作者本人输入外，以下采用百章观察中的模拟作者交互，不据此推断真实作者的使用频率。

| 场景 | 实际发生了什么 | 对 10 的启发 |
|---|---|---|
| [第 28 章前先听想法](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4099-L4101) | 主创查阅后建议先商量再分道。作者喜欢分道，但暂不让韩岳勋取纽，张小葵到汊口再决定上不上船。明确要求写稿后，正式章保留了这两处取舍 | 一条建议可以只采纳一半。主创能先讨论，再根据反馈安排本章。不能把讨论稿变成默认要执行的章纲 |
| [第 88 章后只说“开始”](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4754-L4757) | 上轮答复已提回家对账、赴约答复伙计两条路。主创选了前者，原工作设计准备先复约、再出城。经反馈，韩岳勋在第 89 章就出了城。[第 90 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4761-L4766)再带着所见去答复伙计 | 主创能主动选路，但建议的价值要看有没有给读者新进展。修订后应从实际成稿重新判断，不能把旧计划里尚待发生的行动照搬给下一章 |
| [第 97–99 章先接续再转向](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4814-L4833) | 第 97 章后主创建议去柳头湾，作者接着要求核实。第 98 章首稿只看到椅上有人，反馈后才查到姓李的人坐过、现在已换人。正文仍留着“换成谁”的疑问，作者却让这条线先停，转写两人为何想回谷 | 有了目的地，还要想清楚这一趟会让人物或读者多知道什么。上一章留下的问题可以继续悬着，不能自动占据下一章 |

**用第 98 章举例。** 根据两稿和反馈，回看时可以这样建议主创：“让张小葵借验秤和守卡的人说上话，弄清那条‘第三道卡子姓李’的旧消息现在还管不管用。让这次核实改变两人下一步的选择，幕后是谁可以暂时不揭。”这是从改稿中归纳的写法，初稿前还没有验证主创能主动提出它。

**已有能力的边界。** [主创](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)根据当前委托提出推荐写法。[07](#direction-review)在需要时提供全书审读依据，常规续写不等它注册。[章节工作设计 04](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591)供主创在目标明确后按需组织写法。现有[工具](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L89)和[引用核对](../../../apps/novel_application/lib/novel_application/chapter_work.ex#L116)按本书、会话、章目标及材料版本绑定，不能证明已实现可改、可舍弃的自动建议。批量初稿另按 [B52](../../../tasks/slices/B52-longrun-batch-draft.md#逐章交稿与恢复)的委托范围推进。

- 按章序、交付时间和同回合交付次序核 100 章的 362 份正文交付，100 份首个交付中 73 份带工作设计引用。这个数字只说明随稿绑定情况。第 28 章讨论回合只查档、读章、检索，随后收到调整和起稿委托，才准备本章并交稿。
- 第 89 章准备请求 `pcall_my651dt5_uq` 与首稿请求 `pcall_my651ibr_v3` 均含上轮两种建议及“开始”。五份交付沿用同一份工作设计，末稿正文已改变行动顺序。第 90 章准备与首稿请求 `pcall_my66wrju_1f6`、`pcall_my66yp4g_1fj` 均有第 89 章读章结果中的实际出城段落。这是有效接续的例子，没有证据表明历史设计应被删除或自动改写。
- 第 98、99 章准备请求 `pcall_my6fpz34_ji`、`pcall_my6gwpfd_48x` 分别收到核实柳头湾、暂放李先生转向回谷的委托。两章的实际成稿按正式回执所指正文核实，不能把准备时的构想当成已经写出的情节。

**单独执行最有力的理由。** 作者离开后再回来，希望已经有一条能接着写的建议，尤其是跨会话时不想重述前因。提前准备也可能找回主创尚未意识到的后果。要证明独立执行有用，应比较同一稿下提前准备与接续当下生成，核前者有没有多找回一项重要依据、减少重述或等待，作者改稿、改向后能否及时让旧建议退出。每章定稿都预生成，仍然要在接续时复核新委托、章位和版本。这批记录没有验证独立预生成的额外收益。

<a id="element-check"></a>

### 11 每章全要素检查（2026-12-29 作者确认移出独立执行器候选）

**每章全要素检查归主创交稿前的自我检查。** [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)保留全部覆盖要求，沿 [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#scene-language-review)核实际交稿效果。无需等待 07 或再单设 11。作者已确认[执行保障方案 C](2026-12-29-pre-delivery-self-review.md#execution-choice)。[自主修订最多两轮，第二轮按需执行](2026-12-29-pre-delivery-self-review.md#revision-budget)。[停改后仍有问题的处置](2026-12-29-pre-delivery-self-review.md#after-limit)已确认，不增加后台改稿职责。

**已确认的需求。** [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)保留每章强制检查全部创作要素的要求，按 [B92 的范围](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#L38-L50)核对[全书、卷或弧、章、场、跨层级的 37 项要素](../08-novel-element-model.md#L71-L133)。每项都要考虑本章是否涉及，允许有依据地判为无关。[有效场景](../00-vision-and-engineering-roadmap.md#L149)可以只写一次重逢，无须把所有要素都写进正文。检查结果如何影响交稿和入书另审。

**为什么单靠 07 还不够。** [07 全书综合审读](#direction-review)关心哪些发展机会或偏移值得主创注意。[当稿自审](#scene-review)关注本次写作效果。两者都能提供依据，但一次审读可能只看了几章、几个问题。即使 07 当次没有运行，应用仍应能回答“这一章的这一版，还有哪些方面没检查”。只汇总已返回的结果，最容易漏掉从来没有人查的那一项。

**百章实况。** 基线 `e24314b7`，只读核对《天龙八部神游记》100 个正式章位。按作品及章身份查 [后台结果与前台选段](../../../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex#L105-L139)，91 章有后台人物选段，另 5 章有前台成功选段记录、无后台结果，余下第 40、66、97、100 章仍有 `unread_chapter` 等待记录。[现行队列](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L57-L94)在前台实际回读后才启动这项补查，[章级整理](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L24-L41)提交人物言行选段。等待记录不证明作者未读，选段数量也不能折算成全要素检查完成率。

| 真实对照 | 这一次能核实什么 | 哪些结论还不能下 |
|---|---|---|
| [第 96 章《问路》第二稿](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4806-L4812) | 张小葵去问学武的方向，也给了阿松答复。两件事都写了，章目标中的这部分可核。但伙计又说补过秤，与作者明确纠正的经历不符，连续性仍有问题 | 不能从情节推进推断整章无误。第 94 章掌柜说“昨儿就过了”，不能证明后来应张小葵要求补验过 |
| [第 84 章《沟口》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4698-L4702)正式写入后又局部替换 | 第一次正式稿里夹入了英文 `image`，替换后的正式稿已去掉。旧版上的这一处问题应对新版原段重新核对 | 只看章号会沿用旧结论。不能由改对这一句推断全章已核，也无需仅因此重做与改动无关且依据仍有效的检查 |
| [第 70 章《上门》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4599-L4604)母子重逢 | 孩子攥住母亲袖口，能支撑这场重逢的情绪判断。这里没有安排武打，具体招式衔接不适用 | 不能因此跳过实际动作是否合理，也不能为满足检查强加一场打斗 |

第 96 章第二稿 `art_my6ddzfn_7ib` 对应请求 `pcall_my6dbyzn_6yj`，有交稿前自审指令、第 94 章米行原段及“米没过秤”的作者纠正，仍交出“补过了一遍”。第三稿 `art_my6dqjdn_rc` 与正式正文一致，已去掉强行补验成功的说法。这说明给过材料不等于核对成功。仅多跑一次相同推理能否减少返工，尚无对照证据。

**移出理由。** 为了让作者第一次读到的稿件少些疏漏，主创需要在交付前发现问题、在委托范围内纠正，并核准所交版本。交稿后的后台意见无法替代这项职责。先前有条件保留 11 的提议到此结束，覆盖和缺口由主创与应用在原交付流程中处理。

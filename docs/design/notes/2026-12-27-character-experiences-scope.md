# 人物经历落地范围定稿时的场景与实现对照

> 2026-12-27。作者已确认[人物经历 22 项落地范围](../domain/36-character-experiences.md#experience-implementation-scope)。本页保留当时的实际观察、源码对照和场景推演。实施与验证归 [VS-00G G3](../../../tasks/slices/VS-00G-fact-inventory-run.md#experience-implementation-scope)，局部归属纠正沿 [B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery)。

[实际创作场景](#experience-cases) · [设计与实现](#experience-baseline) · [逐项复核](#experience-items) · [改稿与查证](#experience-revisions) · [工具与验收边界](#experience-tools)

**已定范围。** 原文已能支撑创作时直接使用。值得留下的经历，用“这是谁的哪一处、一句经过、能证明到哪里”帮助主创找回原件。模型整理“一句话”时要说清谁亲历、谁听说、事情到了哪一步。身份、出处、版本、作者局部纠正及已查范围由应用保证。跨章关联只有在影响后续选择、查证或改稿时再细化。

<a id="experience-cases"></a>

## 1. 先看主创接下来要写哪一场

### 1.1 第 71 章，乌氏讲自己的经历

[第 70 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4604)写到准备带孩子去水边。[第 71 章的实际交互](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4608)中，作者希望乌氏自己讲、自己作决定。主创回查了前文，首稿仍把从前误写成母子一起登船。作者要求回查后，修正了同行与水路方向，却又具体写了脱身办法。随后作者明确她当时独自走、孩子留家，要求暂不说透脱身细节，后续稿保住了这处留白。

| 要辨别的事 | 依据与可用范围 | 对下一次写作的实际影响 |
|---|---|---|
| 当年她离开时，孩子在哪里 | 当年所指的事情与作者本次澄清 | 不能让孩子凭同行者身份作证，也不能倒推孩子完全不知道母亲的去向 |
| 这一次，母子有没有一起去水边 | 准备出门与实际同行分别核对，回看第 70 章只使用当时写到的进度 | 不能用本次同行证明当年同船，也不能把当年独行写成后来从没一起出门 |
| 她现在选择讲多少 | 她的自述、作者的留白要求、听者接触到的内容分别处理 | 主创可写停顿、避答或主动选择新去向，不能替作者补定脱身办法 |
| 她认出什么 | [成稿观察](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4611)只支持认出旧药行挂标的样式 | 可以循线再查，尚不足以认定具体箱子、组织或丈夫下落 |

这说明同一个人可同时有离开、回来、讲述、再次出行等不同经历。一件往事在当前被讲述，又可能改变另一人的所知。需要保住不同的时间、视角、出处和限制。材料曾被查过不能证明每个必要细节已送到或被正确使用。作者在此既提供事实，也作出了创作选择，不能把最终修正全算成模型自主找回。

### 1.2 其他反例

| 项目记录 | 检验的问题 | 取舍 |
|---|---|---|
| [第 53 章第一次出手](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4484) | 学过、练习、出手、仍然手抖与已经熟练怎样区分 | 保留行动和局限，能力现状结合实际时点，成长意义由主创判断。邻人的“韩兄弟”不自动建立正式别名 |
| [第 69 章河堤观察](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4593) | 听见、看清、猜测和前文印记会不会混淆 | 保留原句和当时距离等条件。主创判断视角能支撑的细节。第二次反馈直接提供了印记事实，不能视为自主查准 |
| [同一动作两处的纠正](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L235) | 作者只改后院关门的人，名字可以不在原文中 | 只纠正选中的归属，原文、前院那次行动以及其他人物保留。后台晚到不能把旧归属改回来 |
| [删除第一处告知](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 删去一处依据，另一章独立告知仍在 | 依现行正文修正最早可证的获知位置，保留另一处和独立作者决定。这个样本只验证所列来源范围 |

<a id="experience-baseline"></a>

## 2. 已有设计和定稿时的实现

**已有设计。** [36 §1–3](../domain/36-character-experiences.md#1-故事事件与人物经历)采用“共同事件，各自经历”。01–04 是可复用经历要回答的四个问题，05–16 依具体创作需要展开，17–22 有后续影响时才关联。作者定下的前史可以早于正文。梦见过、打算做、听人说、事实上发生，各自保留相应性质。允许先有一处独立经历。[22 §7](../domain/22-continuity-model.md#7-timeline_event)给出关键事件的长期方向，[ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md#L27)确定单处选段和重读边界。

**当前实现。** 以下为主检出 `377e5aee` 的生产源码和已留存的项目记录。上节是连续创作观察与既有局部实窗证据，本轮只核对源码和已有记录，未运行模型、读写数据库或进行新的桌面验收。

| 实际环节 | 已经可用 | 仍缺少什么 |
|---|---|---|
| [主创选段](../../../apps/novel_application/lib/novel_application/character_passage_tool.ex#L10)及[来源核对](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9) | `record_character_passage` 选择本次已读正文页、完整言行段、原文称呼、必要时同页的称呼依据段，提交一句 `event`。应用保留原段、章节、版本、来源及必要上下文 | 这条记录定位某处归属。没有凭此获得正式人物编号、持久的全书事件编号或整章覆盖。即使称呼存在，指代仍需主创判断 |
| [前后台结果合用](../../../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex#L98)及[读回](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L360) | `read_archive` 的 `character_passages` 可浏览或按章查。区分有效和已撤下的归属。[人物页](../../../frontend/src/components/archive/PeoplePanel.tsx#L231)能回看原段、称呼依据和作者纠正 | 按当前书稿倒序不等于故事时间。尚不能按正式人物身份保证查齐所有经历，不能凭同章自动确认共同参与 |
| [归属权限](../../../apps/novel_application/lib/novel_application/character_passage_correction.ex#L221)与[结果合并](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L51) | 现行 `correct_character_passage` 支持有原文依据的 AI 撤错及作者明确的局部撤下、改指、恢复。改稿后重核原段及必要上下文 | [展示的 event](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L154)在改指后可能直接显示作者原话。没有独立修订 AI 概括的现行入口。撤下归属不证明另一人做过，也不等于删除正文 |
| [时间分析](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L84)与[实际取材资格](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437) | 可对有来源的局部时间关系作条件分析。正式创作材料按实际供给和版本核对 | 局部时间推算不能证明因果或自动建立全书时间线。单处人物整理目前没有单独成为正文取材类别。以原章为据时仍须取得实际原文 |
| [已定工具设计](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-passage-instructions) | 09C、13、14A–14C 的设计已经确认。13 沿用选段，14A、14B 对应原合并工具内的不同权限 | 09C 的增强查阅、拆出的两个纠正入口和 14C 独立更正概括仍有实施与验证工作。设计与当前工具的数量不能相互替代 |

<a id="experience-items"></a>

## 3. 二十二项逐项去向

[逐项定稿及分层对照](../domain/36-character-experiences.md#experience-implementation-scope)转入领域模型 36，原文选段、共同事件和各自经历仍沿同一套证据处理。

<a id="experience-revisions"></a>

## 4. 实际写作与改稿怎样检验

**下面是设计推演，沿用[许澄典当镯子](../domain/36-character-experiences.md#4-同一件事的三个视角)的虚构例子。** 同一笔典当有三个不同的读回问题。只看这几段，也不能断定何婶答应过保密、她就是传话人，或弟弟已经给了钱。

| 作者这次要什么 | 保留或重核什么 | 可直接写到哪里 |
|---|---|---|
| 回写第二章许澄离开后 | 许澄交当票，请求暂时保密。何婶接票夹入账本 | 可写何婶合上账本，不能称她已答应或已失信 |
| 第四章弟弟想帮忙，先别让姐姐知道 | 沿转述和取钱原段。没有别的依据时，弟弟未获证实知道金额 | 可问“姐，你那副镯子呢？”不直接报出六两。怎么试探由主创决定 |
| 第八章让弟弟看到当票 | 核对他这次直接看清了金额，区分早先的听闻 | 可以改变他的判断。目录中多一处来源不会让姐姐又典当一次 |
| 只删第四章跑堂传话，保留取钱 | 正式改稿前沿旧原件。正式改后，若两句在同一段，旧选段无法沿用就回读新段，必要时重选仍在的动作 | 不再以已删告知证明弟弟当时知情。保留取钱事实，第八章见票与作者独立决定仍可用。若无其他来路，不能替取钱编一个已定原因 |
| 作者只说“不是他传的” | 核是改一句解释、一个已整理的所指，还是改原文。只否定某人时不推定另一人 | 能确定其范围就直接处理。确有两种会改变作品的后果且无法消歧时，只问这一处 |

**一句话可以少到什么程度。** “弟弟听跑堂的说姐姐当了镯子，随后回屋取出积蓄。”这句话配上原段及归属已足够支持一次续写。不同人物各自需要回查时才分别保留他们的经历。两个人共用出处不表示他们知道同样多。原文容易查到、没有独立整理价值时直接用原文，无须先做选段。

**什么情况下值得建立独立关联。** 同一件往事是否被重复计算，已经影响欠款、时间或次数。作者要单独纠正某个见证人。回改源头以后需要确定哪些后果还有独立证据。这些场景先试用已有材料和引用，仍解决不了的具体部分才补可靠结构。彼此矛盾的叙述无法判定时，保留分歧。模型不能用合并事件消掉悬念，也不应把原本能回查的事实交给作者重新录入。

<a id="experience-tools"></a>

## 5. 已定工具怎样使用

| 设计入口 | 沿用的职责 | 应避免的结果 |
|---|---|---|
| [09C 人物经历查阅](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-experiences) | 按实际材料和范围回答，区分原段、概括、作者纠正与已撤下的归属。共同经历先有依据再关联 | 无可靠身份时假称按人查全，只因同章出场就报告共同经历，或把返回顺序当故事先后 |
| [13 整理一处](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-passage-instructions) | 保留已有同页选段、称呼依据、单句说明和真实来源。概括已经能说清参与方式时不重复填写 | 不强制建全书事件、不为每人每章补齐 22 项、不用重选绕过已撤下的归属 |
| [14A 主创撤错](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#retract-ai-attribution) | 依据同版原文与必要语境撤下没有作者裁决保护的 AI 误认 | 无法证明认错时擅自撤下，或顺便指定另一人 |
| [14B 作者纠正](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#apply-author-attribution) | 按真实作者原话落实这一处撤下、改指或恢复。改指一次完成，保留原称 | 越过现行归属、合并同名处、改原文或让覆盖后的旧认定再次生效 |
| [14C 只改 AI 概括](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#correct-character-passage-summary) | 人物和出处正确且存在独立可改的 AI 概括时，按实际原件改正。例如“已交钱”改为“取出积蓄” | 覆盖作者纠正或把回复中的误读写回档案。人与概括都错时先处理归属，再回查是否还有独立概括可改 |
| 后台整理 | 在给定页内保留有据材料，可没有选段。作者纠正优先 | 后到结果恢复旧错误、自动确立关系、自动判定知情或完成成长 |

不增加模型必填的参与类别、事件编号、情绪、伏笔或结果字段。已有工具分工和长期需求仍保留。真实查阅、改动和后继成稿按 [G3](../../../tasks/slices/VS-00G-fact-inventory-run.md#experience-implementation-scope) 及关联任务核实。

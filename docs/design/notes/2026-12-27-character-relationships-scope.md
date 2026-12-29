# 人物关系落地范围定稿时的场景与实现对照

> 2026-12-27。作者已确认[人物关系 25 项落地范围](../domain/37-character-relationships.md#relationship-implementation-scope)。本页保留实际场景、当时实现、修订推演和工具分工。实施与验收见 [B99](../../../tasks/slices/B99-character-and-faction-views.md#relationship-scope)，排期见 [NEXT](../../../tasks/NEXT.md)。

[创作场景](#relationship-cases) · [设计与实现](#relationship-baseline) · [25 项逐项去向](#relationship-items) · [修订与回写](#relationship-revisions) · [查阅与提案](#relationship-tools)

**应用记准作者可以单独改变的关系事实，主创读懂这段关系对眼前这场戏意味着什么。** 对同一对人物，师徒名分、一次合作和心里愿不愿相信用不同依据。作者说“他们仍是师徒，但这一趟生意已经散伙”，要能结束这一趟合作，保留此前的同路、未清的欠款和后文仍可写出的师徒情。

<a id="relationship-cases"></a>

## 1. 哪些写作问题值得单独维护

下表按原任务的作品观察和局部验收记录作判断。原章事实、当时模型的误读、作者的反馈分别对待。此处没有新跑模型或桌面，也不把一次写错直接归因为缺少某个字段。

| 实际场景 | 已有材料能证明什么 | 应用应帮助保住什么 | 主创仍然可以怎样写 |
|---|---|---|---|
| [第 53 章授艺与称呼](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4484) | 韩岳勋教过张小葵练法，邻居和孩子用“韩兄弟”“韩叔叔”等称呼他 | 保留授艺和称呼的具体出处、说话场合。单凭这些不能自动改姓、确认成婚或确立正式师徒名分 | 他为什么没有纠正称呼，可以写默许、权宜或来不及答，仍要尊重已定身份与留白 |
| [第 70 章母子重逢](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4603) | 攥袖口、掰饼等实际表现与住处、离开多久、夜宿安排是不同问题。修订住处时曾丢失别的安排 | 准确找回上一稿及真正发生的互动。改地点不牵连母子关系和作者喜欢的段落 | 亲近和委屈能同时存在。可写孩子抓住袖口却不肯回答，不必确认“已经原谅” |
| [第 71 章托付](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4611)与[第 72 章作者纠偏](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4616) | 乌氏把孩子托在柳头湾第八户几日。后稿一度又把孩子写回里屋。乌氏与孩子的母子关系没有因此改变 | 分清亲缘、临时照料安排和这一夜孩子实际在哪里。能沿有效托付找到起点、期限及是否有后续交接。“第八户”还不能直接当成有正式人物身份的某个人 | 判断乌氏为什么放心或不放心、孩子怎么体会再次分别。不能凭托付推出收养、背弃或信任彻底恢复 |
| [第 72 章互通消息](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4617) | 韩、张交换线索，各自掌握的仅是部分观察。看到类似标记仍不能确定归属 | 各自的消息来源、后来转述和共同确认的内容分开。不能因为关系亲近就给两人同步全部知识 | 一个人继续追查，另一个将信将疑。互相关照可以由行动表现 |
| [既有三人关系盘点](../../../tasks/slices/B91-agent-turn-step-execution.md#L660) | 读人物、引用出处有帮助，仍有把未确认解释推成定论的记录 | 让原话、试稿、已舍弃内容及已确认事实可区分。保留实际查阅范围 | 对同一行为给出有依据的多种解释，不能把推断自动登记为名分 |
| [两位同名阿青](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L24)和[单处改指](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#L235) | 身份分开、只纠正同句中的一处已有局部实窗证据 | 先确认主体和实际所指。纠正一句“谁喊师父”之后重核关系依据 | 能直接沿用可靠事实，也允许暂时只有称呼。单处改指不同时改完整师承 |

<a id="relationship-baseline"></a>

## 2. 既有设计与当前实现

**已有设计。** [34 §4.7](../domain/34-novel-element-field-priority.md#47-relationship)与[37 §1–3](../domain/37-character-relationships.md#1-十二类关系的处理)允许一对人物有多层关系。十二类帮助发现问题，保留具体原称，类型可以并存。亲缘、师徒、上下级与约定各有角色方向。交情、爱慕、仇怨、暧昧未必双方对等。对手也可以合作，组织成员不必两两建关系。隐藏关系要区分真实关系、对外宣称、别人知道多少及何时揭露。只读讨论、直接用已写事实、另建一份正式关系资料分别处理。

**设计已确认、仍待实现的独立结果。** [09D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships)支持从任一方查关系，必要时限定另一人及故事时点。[10C-1、10C-2、10C-3](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#relationship-proposal-instructions)分别向作者提出新关系、纠正原有认定、让实际成立的关系后来变化。纠正可以只指一处误记的转折。交付、作者决定、正式生效和正文改写分别核实。已确认的正式关系视图及势力变化目标仍由 B99 维护。

**当前生产路径。** 核对基线 `7c134858`。对照[原实现审查](2026-12-27-character-relationships.md#3-当前实现)。以下是现行材料能力，不能据此认定新工具已经实际提供。

| 现有入口 | 当前能复用 | 仍缺少的能力 |
|---|---|---|
| [正式人物](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)、[已有身份和档案](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L394) | 同书身份、姓名、别名、职业、叙事角色、小传和无小传的已有身份 | 小传写“他是甲的师父”不保证从甲查到同一份关系。叙事角色为反派不等于与全体人物敌对 |
| [作者取舍](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L64)、[按目标查询](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L322) | 原话、所指对象、限定范围、改变与撤回 | 一条原话可以涉及双方，现有单项所指不能保证双向可查、并存名分或一次转折能单独纠正 |
| [人物选段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)、[归属读回](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L360)、[人物页](../../../frontend/src/components/archive/PeoplePanel.tsx#L231) | 查实际言行、称呼依据、局部纠正及原章。可以作为判断关系的证据 | 没有保证按两人查全互动。撤下一处 AI 误认不会自动撤下另一份独立正式关系 |
| [档案类别](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L20)、[设定分类](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[局部时间推算](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L84) | 可分别读取规划、事实、伏笔与规则，对明确的事件先后作有条件推算 | 当前未见独立的成对关系档案、指定时点关系查询、三项独立关系提案与采用链或关系图入口。现有工具不能把“已经替换一条规则”的能力套到关系上 |

<a id="relationship-items"></a>

## 3. 人物关系的 25 项落地范围

[正式定稿见领域模型 37 §5](../domain/37-character-relationships.md#relationship-implementation-scope)。保留原编号、主要维护责任与逐项创作场景。下文用同一组人物验证不同修订的作用范围。

<a id="relationship-revisions"></a>

## 4. 同一对人物要怎样查、怎样改

**虚构推演。** 沈砚拜赵衡为师。两人后来签了一份只管护送药材的盟约。沈砚另欠赵衡一笔银子。在渡口，两人当众摔杯，向追兵声称已经解盟。主创现在要写他们分开后的第一封信。

可从任一方查回同一份有据的师徒名分、同一份护送之约和各自的方向。师徒与盟约是两件可以分别决定的事情。债务取自原借据、约定和后续履行材料。摔杯和宣称有原文出处，只有伪装得到确认时才按伪装处理。追兵是否信了、徒弟还愿意说多少、师父如何理解这封信都要看各自的依据。

| 作者改口或查询 | 只处理哪里 | 不得波及 |
|---|---|---|
| “他们从未结盟” | 原来只是模型猜错，纠正当次解释。有正式误认且需要关系稿，沿 10C-2 处理所选整层。旧章若明写签约，指出差异，另核修订意图 | 已发生的同行、独立师承、借据和旧章原文 |
| “结盟没错，渡口解盟那条记错了” | 10C-2 只指向那次误记。没有单独可核目标时不得扩大撤下 | 保留原盟约和其他独立转折。不能由撤错推出此后一直合作 |
| “到交清最后一船药时才解盟” | 10C-3 以交清条件作为结束分界，条件满足另找依据 | 此前有效的联盟、独立的欠款和师徒名分 |
| “只是演给追兵看” | 只改本场表现就沿原稿处理。需要长期改变这层关系的公开说法时才用 10C-3 修改公开说法 | 实际名分、其他场合的称呼、谁知情和读者揭示时间 |
| “他原谅师父了，但没有答应再押一趟” | 保留该人的明确态度与范围。主创在下一封信里写出拒绝的分寸 | 不能反推双方已经和好、盟约恢复或债务消失 |
| “这一声师父是后院那个阿青喊的” | 按 14B 或对应原件入口只纠正所指，再查哪些判断依赖该处 | 前院同名人物和其他独立证据。不得借 10C-2 直接更换当事人 |
| “把真正的师承放到第十二章再揭开” | 改揭示安排，核前文已有暗示或矛盾，另需改正文时沿原稿办理 | 已确定的拜师时间、双方身份和各自获知时间 |

**试写，不入书。** 假设信必经追兵之手，作者确认师徒暗中仍合作，当众的说法要继续维持。

> 东家台鉴。
>
> 沈砚写完这四个字，搁了笔。案上摊着师父上回退给他的账页，最底下一行朱批。
>
> “又忘了添件衣裳。”
>
> 他把那页纸折好，接着写。
>
> “货已过江。夹袄也收到了。”

主创可以创造这处反差。朱批与夹袄是本次试写增加的细节，不能反向证明前文早已出现这些物件，或两人有固定暗号。若作者希望关系更疏远，可以换掉朱批或结尾，仍不需要改变师承和债务。

<a id="relationship-tools"></a>

## 5. 工具职责及落地顺序

| 已定入口 | 能可靠承接的目标 | 实施前要补齐的依据 |
|---|---|---|
| [09D 查关系](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships) | 从任一方看同一组有据关系，按需限定另一人及故事位置。事实、各方理解、公开说法和转折分开呈现 | 能核关系双方、名分、相关阶段、来源和已查范围。只有有限材料时说明限制，不能让主创为得到答案先补录 25 项 |
| [10C-1 建立关系](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-new-relationship) | 单独交付一层新关系，双方角色、必要条件和对外说法随稿表达 | 两个可靠身份，区分新层、同一旧层和未采用稿。单方爱慕只说明一方，另一人无需回应 |
| [10C-2 纠正认定](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-relationship-correction) | 对指定关系、阶段或一次转折纠错，排除从未成立的一项误认 | 已读真实目标、原来认定的范围及版本。显示拟改与保留内容，不能用一对人物编号猜是哪一条 |
| [10C-3 演变](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-relationship-change) | 对同一层关系提出后来的变化、结束或恢复。保留原来确实成立的历史 | 前阶段及可靠时间分界或条件。已提出的条件、条件成真、正式采用三件事分别核实 |

**实施建议。** 先沿 [35 的身份](../domain/35-character-profile.md#profile-implementation-scope)、[36 的出处和归属](../domain/36-character-experiences.md#experience-implementation-scope)、当前原文与有效决定做双向回查。验证同名、两层并存和单次转折是否可单独选择。原来源能可靠承接就沿用，只有缺口明确时才增加必要的关联。已确定的名分可直接用于写作，加入正式资料或改稿依据相应授权和真实回执。源头删除后重核依赖，保留其他独立证据。读者与人物所知、状态、成长、世界制度各沿 38–41 分工。

**仍由 B99 负责的产品结果。** 真实桌面应支持从双方进入同一关系，定位依据、比较变化前后、局部纠正，刷新、重开及同书新会话后仍然准确。不同作品不得共用目标或授权。关系图、势力图和势力变动时间线继续保留。仅完成文字分析或模型工具不能代签这些界面能力。不默认建立全人物两两配对表、逐章全量快照、情感分值或每次对话后的固定整理流程。

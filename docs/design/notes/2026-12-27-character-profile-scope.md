# 人物长期资料落地范围定稿时的场景与实现对照

> 2026-12-27 作者确认[30 项实际落地范围](../domain/35-character-profile.md#profile-implementation-scope)。本页保留判断依据、当时的实现对照及场景推演。后续工作由 [VS-00G G2](../../../tasks/slices/VS-00G-fact-inventory-run.md#character-profile-scope) 承接。

[真实场景](#profile-scenes) · [现有设计和实现](#profile-baseline) · [逐项去向](#profile-items) · [改口与接续](#profile-changes) · [工具影响](#profile-tools)

<a id="profile-scenes"></a>

## 1. 从哪些场景看得出差别

以下引用已有项目记录。桌面验收、连续创作观察和文末的虚构推演各自保留证据边界。此次未跑模型或桌面，不能由旧记录证明新设计已经实现。

| 真实场景与已有观察 | 需要应用准确处理 | 留给主创的部分与判断界限 |
|---|---|---|
| [《北岸来信》两名阿青](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L24)。作者只把修伞姑娘的左手改成右手，又只给送信人补小传 | 本书两个人的身份、所选决定、修改前后版本各自独立。补传沿用原身份 | 职业和场合帮助辨人。“右手”可以由该人的一条决定承载。这一例证明了准确修改的价值，尚不能证明每人都需要惯用手字段 |
| [《风停之后》改年龄](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L43)。比较三十六岁的写法没有改变决定，明确改口时保留寄信方向，新会话能回查 | 同一个人的两项决定各自有出处和范围。试想不落成正式修改，后续读取有效版本 | “改成三十六”要辨别改的是开篇设定还是剧情过了两年。已有决定能支持单项改口，跨时点自动算龄仍需独立验证 |
| [连续创作第 53 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4484)。有人叫张小葵“韩兄弟”“韩叔叔”，他没有纠正。学过的动作第一次派上了用场 | 找回说话人、原称和实际动作，不改姓、不自动建立别名、不把学习记录改成已经精通 | 人物为什么没有解释，动作为什么笨拙，读者能猜到多少，可以有不止一种写法 |
| [第 70 章老熟人回场](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4601)。作者未点名，主创选择乌氏。相隔多久、过去住哪、孩子原来跟谁在一起曾经写错 | 取到可定位的旧章、居住和离开的时间依据。沿同一稿局部修改，保留其他好段落 | 由主创选人，决定用攥袖口、掰饼还是量袖口写重逢。回查过多章仍有矛盾，先核供给和使用，不能由此认定缺少“母爱程度”或固定性格字段 |

**最小单位可以很小。** 作者只说“她在弟弟面前从不提钱，原因先别定”，就足以开始创作。要保住的是人物所指、对谁、避免什么、原因留白和原话出处。没有必要把同一句拆成恐惧、价值观、执念、情绪触发点四条结论。

<a id="profile-baseline"></a>

## 2. 既有设计与当前实现

**既有设计。** [35 §4.1](../domain/35-character-profile.md#41-资料按什么方式保留)确定四项保留结构、十八项按需形成分项文字、八项随文保留。它规定某方面需要单独取用时能怎样表达。本次复核的是日常创作默认需不需要独立维护、用什么原件、谁判断。两种统计回答不同问题。例如“核心恐惧”可以成为作者独立决定的一段话，也可以暂时只是一种解释。[31 小传及 32、33 两项规划](../domain/35-character-profile.md#36-一份小传和两项关联规划)是综合文字或关联去向，不计入 30 项。

**当前实现。** 以主检出 `ee422023` 的生产路径为限。当前运行代码与[新工具说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-read-instructions)分别核对。

| 位置 | 可确认的能力 | 对这次取舍的影响 |
|---|---|---|
| [正式人物字段](../../../apps/novel_persistence/lib/novel_persistence/schemas/character.ex#L18)和[档案查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L89) | 五个业务字段为 `name`、`aliases`、`role`、`narrative_role`、`summary`，另有身份、作品及状态等 | 前四个对应 01、02、05、07。`role` 是已有可单改的自然语言，`summary` 承载第 31 项整篇小传。没有三十个独立写入口 |
| [工作台人物检索](../../../frontend/src/lib/people.ts#L52)、[档案详情](../../../frontend/src/components/archive/PeoplePanel.tsx#L153)、[稿件编辑](../../../frontend/src/components/workbench/AgentRunAnswerPrompt.tsx#L335) | 可以按姓名或已定别名查找，人物页分别展示职业、叙事角色、别名，稿件可选择分类和编辑别名 | 02、07 有真实消费者。07 可以空缺。谁在某章担当视角、谁在阻碍谁，不能从全书分类推出 |
| [人物身份](../../../apps/novel_domain/lib/novel_domain/work_decision_subject.ex#L9)、[作者取舍](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L105)、[应用读口](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L394) | 可以先有决定和人物身份。尚无档案时能读到身份及决定数，有条件提供整理摘要。正式档案与实际决定各有来源 | 没有小传也能按原人继续。要核当前决定仍须读相应来源。后台整理、正式小传和未采用稿不能互替 |
| [交人物稿](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L52)、[目标版本](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L197)、[正式处置](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1823) | 现行 `propose_character` 按已有身份补传、另创新人或修订。正式修订核已读对象、版本、原值及实际变更 | 只改 `role` 可以按字段提交。只改藏在小传里的一句话，当前仍需保护整份 `summary`。别名当前按整份数组核改。独立年龄及分项写入需要另有真实目标和消费者 |
| [选段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L9)与[作者局部纠正](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) | 能保留一处言行及其必要的称呼依据，读章时区分原文与作者纠正 | 足以支持从具体言行查语气与反例。不能据一次选段宣称已经识别全书身份、性格和成长 |

<a id="profile-items"></a>

## 3. 三十项逐项去向

[逐项定稿与原设计的交叉核对](../domain/35-character-profile.md#profile-implementation-scope)已转入领域模型 35。没有为年龄和各项文学判断预设额外存储。

<a id="profile-changes"></a>

## 4. 怎样保留、修改和接着写

**先看这句话来自哪里。** 同一句“他怕水”可以是原话、正式人设、角色说辞或主创推测，其操作不同。

| 资料来自哪里 | 作者现在说“这一点改掉”时怎么处理 | 应当保住什么 |
|---|---|---|
| 一条明确且有效的作者决定 | 锁定原人物、决定和范围，按原意调整或撤回。只说撤回不能推出他从此不怕水 | 独立的职业、别名、其他决定及既有正文。正式小传若仍不同，说明差异 |
| 已选小传中的一句话 | 读全同版小传，提出保留其余内容的修改稿，按作者授权和真实结果生效 | 作者手改、原件、其他人物与其他字段。不能仅凭主题摘录重写全文 |
| 正文中他曾拒绝登船 | 只否定“怕水”的解读就修正解释。要改拒绝登船的情节另走正文修订 | 发生过的行为、说话人、原文及视角。改解释不能删除实际经历 |
| 尚未采用的稿或本次试写 | 只改指定版本或当前写法。旧稿不冒充已定事实 | 正式人物、其他备选稿和全书有效要求 |
| 模型推断他怕水 | 直接修正当次理解。若有独立的 AI 言行概括误写，沿其真实位置和权限另行更正 | 作者原话和原章，不为纠正一个猜想再创建一条相反的长期决定 |
| 他后来终于敢登船 | 记住改变发生时的处境和选择，在回写早年时保留当时局限 | 变化前后的历史。一次勇敢也不能证明恐惧消失 |

**怎样判断需要单独维护。** 同一个事实跨章反复用错、作者需要独立修订却会误伤其他字句、现有来源不能可靠定位或存在确定性核算要求时，优先补现有对象的可查范围、引用或精确操作。再决定是否需要新值。必须有身份、权限和原文保护的场景，即使只出现一次也要保障。对信息有分歧时，先核时点、版本、出处和作者范围，不能以最新出现的一句话直接压掉其他来源。

**推演，非实际运行。** 沿用[许澄在渡口管账的例子](../domain/35-character-profile.md#43-一位人物从一句话到改稿)。假设作者只说“她不向弟弟借钱。原因先留着”。这同时约束 22 的行为和 16、20 的解释范围。一份作者决定可以承接。主创可以写她如何避开话题。

> 弟弟把银子推过来。
>
> 许澄拿算盘压住了那张当票。
>
> “你替我跑一趟。”她把银子推了回去，“问问他们，过了十五还肯不肯收利钱。”

这里新写的是她请人跑腿。她可以接受帮助，也可以仍不借钱。不能据此给 15–18 四项各编一个动机，或将试写当成已经发生的事。若作者说“她后来为父亲破了一次例”，先定位发生位置，保持开篇的她。若说“原先就可以向弟弟借，只是那次不愿”，才调整原来约束的范围，另核受影响的已定内容。

<a id="profile-tools"></a>

## 5. 已定工具与实施范围

| 入口 | 既有设计 | 落地核对要点 |
|---|---|---|
| [09A 找人](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#find-characters) | 目录、姓名、别名和未绑定线索 | 已认准身份时不要求再查。未消歧时提供真实区别与出处，不能按首个同名结果执行 |
| [09B 读长期资料](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-profile) | 七类主题可选，区分小传、分项与 AI 整理 | 主题按问题找有据材料，同一出处可回答多个主题。没有已定动机时保留未知，可沿相关出处另查原章。不得因为模型问了某类问题就补出该类人设。缺独立结果时说明覆盖 |
| [10A、10B 人物提案](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-proposal-instructions) | 新人和已有身份分责。设计中的 `changes.age`、`changes.sections` 均按真实能力开放 | 先用已有人物、决定和小传实现准确查改。年龄与参照需要独立使用时再接年龄对象。17 个可选文字名称是可表达范围，05 沿 `role`。不能仅为了让参数可用就为所有人物预建 17 份记录 |
| 作者取舍、经历和规划 | 决定、正式小传、局部言行和规划各有来源与作用范围 | 先确定作者要动的是哪一处，再选择对应入口。仅纠正一处归属沿 [B48](../../../tasks/slices/B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery)，时点和知情分别沿 38、39，成长判断沿 40 |

**本次定稿的边界。** 保留 30 项的创作视野和已定查改目的。先验证实际材料能否支持相应的文学判断和精准修改，证实独立需求后才评估新增结构。模型自主判断不能替代对原件的可靠查找，也不能自动确认人物设定。此处没有变更任何已定工具声明、数据库或现有正式档案。

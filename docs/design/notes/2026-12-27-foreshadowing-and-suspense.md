# 伏笔与悬念定稿时的场景与实现对照

> 2026-12-27。作者确认[连续性模型 22 §29 的 30 项分工与维护原则](../domain/22-continuity-model.md#foreshadowing-implementation-scope)按方案 C 整体定稿。[关键剧情事实](../domain/22-continuity-model.md#plot-implementation-scope)另有 26 项定稿。实施与验收见 [VS-00G G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#foreshadowing-scope)，排期沿 [NEXT](../../../tasks/NEXT.md)。

[创作场景](#suspense-cases) · [设计与实现](#suspense-baseline) · [何时留档](#suspense-options) · [30 项分工](#suspense-items) · [怎样判断进展](#suspense-response) · [建立、使用和修订](#suspense-maintenance) · [试写对照](#suspense-proof)

作者说“院门那个人影把我吊住了”时，下一场戏得接住这份担心。读者看清了人影，就可以松一口气。随后来客留下的旧秤砣又引出一个问题。把两件事都记为“院门疑云”，下一章很容易把人影再猜一次，或把来客的目的也一并说破。

**以一条值得继续照应的线索、疑问或期待为单位。** 主创能说清前面给过读者什么、眼下兑现了哪一层、还值得写什么。长篇中只有需要跨章查回、单独取舍或修订的部分才独立留档。一个很短的悬念可以直接在相邻两场里完成。

<a id="suspense-cases"></a>

## 1. 从真实创作中找问题

下表沿项目已有试写、回读和请求记录复核。右列是本次设计判断。未重新读取作品库或调用模型，也不把后面的推演计作原书情节。

| 原有场景 | 已有记录能证明什么 | 对下一场戏有什么影响 |
|---|---|---|
| [第 75 章末](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4639)与[第 76 章反馈及归家](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4643-L4645) | 韩岳勋隔河认不清人影，作者追问家中出了什么事。首稿未交代今日为何开门。后稿写清井台是张小葵，今日打水忘闩，青衣女人昨日到访 | 先回答眼前的人和门，再把叙述转到昨天的事。作者这一条反馈有实据，其他读者会有什么感受只能推测 |
| [第 76 章旧秤砣](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4645)、[第 77 章证言](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4659)、[第 78 章《买字》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4665) | 来客留下旧砣，说物归原主。女客提到报秤的姓韩。后文有拓片与刻痕相似的观察，未确认同源 | “旧砣原主是谁”“报秤人是谁”“刻痕是否同源”可以互相启发。现有记录不足以把三问合成一个答案，也不足以断言都是作者安排的伏笔 |
| [第 78 章多稿纠偏](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4663-L4665) | 原本约定三日后摘匾。稿件一度把三年当作悬念，后面才改正。师父亲眼见原掌柜离开，是否携秤还有推断成分 | 先排除已经被作者纠正的错字、错时长和废稿情节。保留原掌柜去向未明的空间。不能用神秘感解释已知错误 |
| [第 25、59 章与阶段复盘](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4651-L4652) | 深沿秤盘有呼应，形似不能证明同物。作者已要求减少循环谜语，推进人物和主线 | 同一个物件又出现，可能只提醒读者。看它这次改变了哪种可能、谁的选择或代价。把术语再说一遍不能证明主线向前 |
| [第 70 章母子重逢](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4604) | 乌氏回来，孩子认娘、攥袖口，母子在院中重新相处。回返原因仍有她自己的说法 | 情感上的回应可以由一个动作完成。她为何此时回来、水上的事怎样发展，仍可继续写。无需为每个动作增设线索 |
| [阿禾见药后再揭开](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3206-L3207) | 作者定下“等阿禾亲眼看到有人用它再揭开”。新会话实际读回取舍及原章，后继请求含完整条件，讨论保留条件，尚未写下一章 | 听人讲、亲眼看见、知道用途、读者看到解释是不同进展。若作者已明确要求如何揭示，沿原话执行。这个样本只验证讨论时成功取回 |
| [《西门听钟》藏伞与木柄内侧](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565-L1572) | 正文能证阿绫藏伞。伏笔稿夹入了对刻字和来历的猜测。作者手改并采用所选内容，档案可读到“木柄内侧”，原章字节未变 | 可以先收下伏笔设计，随后再写铺垫。不能因此向作者报告读者已见刻字，更不能把被否定的动机当谜底 |

<a id="suspense-baseline"></a>

## 2. 现有设计、当前实现与实际缺口

### 2.1 已有设计解决了哪些问题

| 设计依据 | 已有分工和约束 |
|---|---|
| [创作价值原则](../00-vision-and-engineering-roadmap.md#authoring-value)、[08 要素模型](../08-novel-element-model.md#L105) | E19、E21、E25 分别关心章内推进、章尾拉力和场内信息差。E32 看铺垫与回收，E35 看真相与各方知情，E37 看读者承诺。创作意图、已写内容和兑现进度分开 |
| [22 §8](../domain/22-continuity-model.md#L260)、[§11.4](../domain/22-continuity-model.md#L388)、[34 §4.11](../domain/34-novel-element-field-priority.md#L481) | 既有设计要求能表达信息、情感、情节、规则等伏笔，区分硬承诺和软暗示。提出编号、埋设与回收、延迟、误导、关联及多个生命周期状态。下面逐项核定哪些要实际保存 |
| [早期信息账设计](../contracts/VS-00F-five-ledgers-three-state-contract-pack.md#L80-L87)、[现行审读路径](../contracts/VS-00F-five-ledgers-three-state-contract-pack.md#L15-L17)、[ADR-0037](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md#L136-L140) | 有的几章就收，有的贯穿全书。预期跟着具体伏笔，未定不造期限。五本账与自动对账暂退。保留对照计划、正文、兑现程度和作者裁决的目标，先由同一主创查证 |
| [39 §6.4](../domain/39-character-knowledge-and-information-gaps.md#L278)、[关键剧情事实定稿](../domain/22-continuity-model.md#plot-implementation-scope) | 情节已经发生、人物知道什么、读者已读到什么、主创为统筹看到什么，各有依据。人物报告了某事可记为事实，报告是否属实还可以保留为疑问 |
| [VS-00M §18.14](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries) | 09J 只查单列的伏笔与悬念。12B 只拟新增一条线索、悬念或读者期待，允许构思早于正文。两项均不决定谜底或回收进度。09I 和 12A 分管剧情事实 |
| [质量设计 §6.4](../quality/31-novel-quality-gates.md#L203)、[VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)、[B56 CP2](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery) | 审读要识别重复使用、缺铺垫、承诺被改坏、部分兑现及有意留白。既有阶段审读安排与单条线索的期限各自独立。未来自动判断需求保留，具体触发、代价及是否拦截尚未定稿 |

**过去跑通过什么。** [2026-08-11 的任务记录](../../../tasks/slices/VS00F-information-ledger.md#L111-L131)记载，旧信息账做过单条揭示预期、超期审读、模型提出回收意见、作者采用后显示已揭示的 Tauri 验证。旧任务的“已回收”和“不再追踪”曾共用一个状态变化。今后要能区分这两种结果。上表所列 ADR-0037 随后明确暂退这套实现。下文核对现役入口，保留原来的作者需求和历史验证范围。

[原有裁决](../../../tasks/slices/VS00F-information-ledger.md#L155-L161)和[写作取材备忘](2026-08-11-establish-carry-process-write-pipeline.md#L36-L44)仍有三个直接用途。逐条尊重揭示预期，按当前相关性取材，回收由模型分析、作者裁决。主创可以在审读中自主提出判断。若要把“已回收”作为正式结论保存，仍要有作者对这项结论的实际授权与真实处置结果。普通续写不要求先办一次确认。

### 2.2 当前生产源码能做到什么

基线 `ff0040d8`。以下为源码和既有场景记录能支持的结论。旧设计里的状态名不能直接当成现行字段。

| 能力 | 已实现的基础 | 不能据此认定的能力 |
|---|---|---|
| 规划与表达 | [大纲领域](../../../apps/novel_domain/lib/novel_domain/outline.ex#L10-L11)已有章级伏笔动作、信息释放、首尾安排以及场内读者得知、主角得知和保持隐蔽等内容 | 写过揭示计划不证明后文已经展示。未见由这些内容自动确认回收的现役路径 |
| 正式资料 | [现行枚举](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4-L8)与[资料结构](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L14)有独立 `FORESHADOWING` 类型，含身份、范围、文字、摘要、标签、确认来源、版本等 | `CONFIRMED`、`SUPERSEDED` 表示资料效力。条目自身未提供结构化的埋设原段、多次推进、回收证据或各个疑问的兑现程度 |
| 查阅与界面 | [领域分组](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)、[模型读口](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)与[桌面档案](../../../frontend/src/components/archive/ArchiveDrawer.tsx#L247)按书读取正式资料。当前 `read_archive` 的 `foreshadowing` 还包含剧情事实 | 未提供独立 09J。按资料更新时间排序不能推出叙事顺序，档案为空也不能说明书中没有铺垫 |
| 查证与决定 | [检索与读章](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L135)、[实际命中片段](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1163)、[决定的原话与范围](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45)、[决定对象](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L207)已有入口 | 可以回原章，也可以对已有条目表达取舍。取舍不直接改写条目或原章。不能从一次文字搜索判定隐含回应、全文缺失或所有相关场景已读完 |
| 提案、采用和后续纠正 | [现行提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)用 `propose_world_setting` 选择 `foreshadowing`，有[材料引用](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L76)、[采用时核对](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1806)及[正式写入](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1927) | 未提供独立 12B。[正式替换](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)只覆盖全书世界规则。已确认伏笔的独立纠正、撤下、改章后重核依据仍有缺口。历史手改稿样本没有证明上述能力 |

<a id="suspense-options"></a>

## 3. 哪些线索值得留下

### 3.1 从读者读到这里的感受来分

| 观察角度 | 具体创作问题 | 适合的处理 |
|---|---|---|
| 伏笔 | 后来看懂某件事时，回头能在哪一处发现早有准备 | 允许当时没有疑问。主创后来发现旧细节可用，看它能否自然支撑新发展，保留最初原意 |
| 悬念 | 读者眼下想知道什么，或担心接下来会怎样 | 即使真相已经明说，读者仍可为不知情的人捏把汗。相邻两场直接兑现即可 |
| 线索与误导 | 谁能从这一处看出什么，哪一步推断可能走偏 | 同一细节可以既给真相留路，又让人物误判。写清观察和解释，不强制选择唯一类别 |
| 读者期待与承诺 | 故事让人盼着看到哪种行动、相遇、选择或代价 | 可以通过行动兑现，未必有谜底。题材对整本书的承诺沿作品方向和阶段审读核实，普通角色承诺沿人物经历和关系取证 |
| 意象、气氛与留白 | 旧物重现是唤起一种感受，还是确实指向后文 | 可以只承担情绪。作者有意不解释的部分留在原范围，不自动催办或补谜底 |

以上是可以重叠的文学用途。书里的同一杆秤可以先是谋生工具，后来成为身份线索。没有必要在第一次出现时就确定它将来担任的每一种作用。

### 3.2 三种维护方案

| 方案 | 处理办法 | 适合场景与代价 |
|---|---|---|
| A．原章和大纲为主 | 主创需要时回读，仅在作者点名时单独留档 | 短悬念省事。跨卷多次推进或作者要求暂不揭示时，要反复找散落的依据 |
| B．每条线索都跟踪全程 | 逐章登记疑点、预期答案、进度和期限 | 方便统一盘点。普通细节容易被强行解释，误读容易反复流入后文，作者要花时间排除误报 |
| **C．按创作需要保留一条可独立照应的期待** | 近处直接写，远处可独立保留。把创作意图、正文表现、读到某处的判断分开，按需复核 | 主创可以随情节发展改变构思。要证明重要线索能找回、原章修改后会重看、同一疑问不被反复当成新发现 |

**作者已确认方案 C。** 留档时机和如何划分一条期待见[连续性模型 22 §29](../domain/22-continuity-model.md#foreshadowing-implementation-scope)。

<a id="suspense-items"></a>

## 4. 30 项资料和创作判断

[完整定稿见连续性模型 22 §29](../domain/22-continuity-model.md#foreshadowing-implementation-scope)。本页保留场景、原有设计与实现、方案比较和试写依据。

<a id="suspense-response"></a>

## 5. 怎样回答“这条伏笔收了吗”

[回应程度、作者取舍与六种生命周期用语的分工](../domain/22-continuity-model.md#foreshadowing-response)已定稿。下面保留一份独立留档的示例。

### 5.1 一条值得独立留下的示例

以下用已有章节记录作设计示例，未交付或写入作品。

> **旧秤砣的原主**
>
> 青衣女人把旧砣留在院里，说是物归原主。她指的是谁，眼下没有坐实。砣底的刻痕和井台上的笔路有几分相像，后面可以让人顺着这点去查。先别拿相似当成同一人所刻的证明。

这几句分别保住了已有描写、要追的疑问、可能的写法和不能越过的证据范围。最后的写法是示例建议，未经作者说定不升为长期约束。应用绑定可核实的书、来源、原段、版本和真实处置。主创不用猜内部编号、制造回收章号或编造谜底。只为写下一章时，连这份条目也可以省去。

<a id="suspense-maintenance"></a>

## 6. 怎样建立、使用和修订

[建立、使用、原件调整与 Hook 维护原则](../domain/22-continuity-model.md#foreshadowing-maintenance)见领域定稿，含改章顺序和真名留白两个反例。

<a id="suspense-proof"></a>

## 7. 同一处悬念的写法对照

下面是基于第 75–76 章观察的假设试写，均非原稿。只看这一小段能否接住“院里有没有人出事”，并保留来客的疑问。

> **只把问题又问了一遍**
>
> 门还是开着。井台边那人忽然动了动。韩岳勋攥紧了拳头。来的是谁？他又在等谁？

> **先让读者松一口气**
>
> “进来了就闩门，风大。”
>
> 韩岳勋扶着门框，把气喘匀了才骂道：“张小葵，你自己怎么不闩？”
>
> “出来打水，忘了。”
>
> 门闩刚插进槽里，他又在井台边叫她：“有样东西，你来认认。昨儿一个女人送来的，说叫我还给人家。”
>
> “还给谁？”
>
> 张小葵把一枚旧秤砣翻过来，底朝上，搁在井沿。

对照稿用声音、称呼和动作交代人影与开门缘由，新的问题落在旧砣上。风、门边的对白和摆放动作是本次试写补入的细节，未据此改动原章。示例没有决定来客身份或刻痕来历。

建议用[原任务 G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#foreshadowing-scope)从真实委托核验。先看原件是否足够，再比较独立留档后是否少一次重复解释、少一次泄露或让一次回应更有依据。记录作者代查、主创自主查到、没有查到及读到仍写错的区别。未运行本轮新设计的桌面或模型验证。

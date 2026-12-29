# 关键剧情事实定稿时的场景与实现对照

> 2026-12-27。作者确认[连续性模型 22 §28 的 26 项分工与维护原则](../domain/22-continuity-model.md#plot-implementation-scope)按方案 C 整体定稿。本文保留实际创作场景、当时实现、方案取舍和试写对照。实施与验收沿 [VS-00G G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#plot-fact-scope)，排期见 [NEXT](../../../tasks/NEXT.md)。

[实际创作场景](#plot-cases) · [设计与现状](#plot-baseline) · [留档取舍](#plot-options) · [26 项分工](#plot-items) · [修订和取用](#plot-maintenance) · [成稿对照](#plot-proof)

**主创写下一场戏前，需要知道前文把事情写到了哪一步，哪些地方还可以自由发挥。** 买来的秤要不要还给秤匠，答应付的诊费还用不用凑，女客说的那个人究竟能不能认作失踪的爷爷，这些差别都会改变人物下一步的行动。

<a id="plot-cases"></a>

## 1. 从已经遇到的创作问题出发

以下来自项目既有创作记录和请求复核。本次未重读作者数据库，未重新调用模型。最后一列为本次判断。

| 场景及记录 | 当时实际发生的事 | 需要保住的内容 |
|---|---|---|
| [第 17 章买秤并入书](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3907-L3911)、[第 74、77 章取材对照](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#hook-evidence) | 第 17 章已有含换秤原句的人物选段。第 74 章按“买秤”能找到。第 77 章返修按“三十里集”只取得前 10 个命中，复核时第 17 章排第 18 位 | 按地名没找到那一章，不能据此否定交易。先看能否换个问法、续查并取回原段。已有整理找不到，单纯多存一份也可能照旧漏掉 |
| [第 77 章七份交付和正式回读](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4658-L4659) | 先出现祖传、赎秤、借秤及废稿内容。作者指出第 17 章后，后继请求有原句，第三稿写了付款却仍夹入借秤对白。末稿落实了零钱加半袋谷种买秤 | 分开核“依据能否找回”“主创实际看到什么”“返修后全文是否沿用”。作者指定章号才找到，不能计作自主发现。此例也未证明新增档案必然有效 |
| [第 63 章暂委验秤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4552)、[第 70 章诊费](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4604) | 收卷后暂委试行，手续仍未齐。张小葵答应付诊费，这一处未写付款 | 丢掉“暂”“答应”就会写错资格和付款进展。后来正式获准、付清均可成为新进展，不能倒改此前的处境 |
| [第 77 章证言](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4659)、[《西门听钟》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565-L1566) | 女客说报秤的姓韩。赵叔说钟倒走，作者后来才另提世界规则 | 可以确信某句话说过，仍不知道那人是不是韩无忧、钟是否真会倒走。确认这句话、保留一个疑问、确定世界规律，后果各自独立 |
| [两章独立告知的回改](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 删除第一章的告知并正式采用后，第二章的独立告知与作者有关船票的取舍保留，后续首知判断改变 | 同一件事可能有多个出处。只重新核定受影响的部分。该例已验证正文和独立依据，未验证剧情事实条目的独立换版 |

<a id="plot-baseline"></a>

## 2. 哪些已经决定，今天能做到哪里

### 2.1 愿景和已有设计

- [创作效果与持续协作](../00-vision-and-engineering-roadmap.md#authoring-value)要求从成稿、改稿和作者少重复说明来判断价值。[按需整理](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理)允许直接沿用正式正文和明确取舍。采纳正文不附带一轮逐项确认。
- [08 §5、§7.2](../08-novel-element-model.md#L137)区分设计、已经写出的内容和兑现进度。[22 §7](../domain/22-continuity-model.md#L196)区分事件、时点、状态、陈述与真相。[34 §4.12](../domain/34-novel-element-field-priority.md#L500)提出时间线上的主支线、关系变化等节点。它们提供创作视角，当前没有逐章填满节点的要求。
- [36 人物经历](../domain/36-character-experiences.md#experience-implementation-scope)允许一次共同事件关联多个人各自的经历。剧情事实可以只涉及一件物品、一项制度的实际执行，或尚不知道当事人的行动。不能要求先建一个人物、一条全书时间线事件或一份名册才能留住原文。
- 按[四项工具原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)，09I 只查本书已单独确认的剧情事实，12A 只拟新增一件有据的关键事实。09J、12B 分别查和拟伏笔。一次查证可以直接结束。两类稿件只有两个独立目的才分别提出。

### 2.2 当前生产入口

以下按 `a6c86115` 的生产源码核对。实现能力与上节的目标分开判断。

| 环节 | 当前已有 | 还不能据此保证 |
|---|---|---|
| 条目 | [类型和状态](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4)、[正式条目](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L14)已有作品、条目身份、类型、范围、内容、摘要、标签、版本、状态、来源类别与替代引用 | `PLOT_FACT` 与 `FORESHADOWING` 类型已分开。`AUTHOR_CONFIRMED` 表示确认来源，不能说明这句话是谁说的、真假如何或出现在哪一章 |
| 查阅 | [领域分类](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)、[模型所读字段](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)、[桌面档案](../../../frontend/src/components/archive/ArchiveDrawer.tsx#L247)将两类合查。模型用 `read_archive` 的 `foreshadowing`，读取本书已确认的全书条目、引用和材料版本 | 当前按资料更新时间等排序。普通查阅未直接给出每句事实对应的有效原段、故事先后或角色所知。尚无独立 09I。没有条目不能推断全书没写 |
| 新增与生效 | [提案声明](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)用 `propose_world_setting` 选 `plot_fact`，交内容与实际使用的材料。[材料选择](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L76)、[采用时复核](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1806)及[正式写入](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1927)已有相应路径 | 尚无独立 12A。提案能引用材料，未证明采用后能从普通档案直接逐项追到依据，或原段一改就能甄别哪些说法仍成立 |
| 纠正 | [正式替换](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)限定全书世界规则。[人物原段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46)另有归属纠正和重用条件 | 人物纠正不会改剧情事实。[B101 原有维护需求](../../../tasks/slices/B101-author-direct-work-asset-editing.md#L41)仍需核定剧情事实的独立纠正与撤下。现有条目上没有旧设计所列的生效起止字段 |
| 关联取材 | [读章与搜正文](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L135)、[作者原话及范围](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45)、[有限时间关系分析](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L14)均有入口 | 有条件的时间比较无法证明因果。局部选段、片段命中和档案列表均不代表全书已核完。作者的创作取舍和书中人物听到的内容还要分开查 |

<a id="plot-options"></a>

## 3. 什么才值得单独留一条

**作者已确认方案 C。** 一件事有依据，会改变后文的行动或判断，值得单独查回或纠正，就可以作为关键剧情事实独立保留。可以是一次确有其事的言行、一个已经发生的结果，也可以是作者明确说定、正文尚未展示的前史。

| 方案 | 怎么做 | 好处与代价 |
|---|---|---|
| A．以原文查证为主 | 只在作者点名时提独立事实稿 | 维护很少。跨章反复依赖、散落多处的依据仍要靠作者叫主创去找 |
| B．把主要事件逐一登记 | 每章提取事件，统一填写人物、起因、结果、时间、因果关系和揭示进度 | 便于按统一项目盘点。推测容易被写成定论，回改要同步多份记录，作者要不断复核系统归纳 |
| C．直接用原件，少量事实独立维护 | 普通续写直接取证。主创可主动识别值得独立保留的一件事，整理时保留出处和限定。需要新增正式资料才提案 | 保留跨章取材能力与创作弹性。需要实际验证哪些资料能减少返工，以及原文改后哪些说法仍有依据 |

主创先想清楚漏掉或写反这件事，人物下一步选择、谜底公平性、前后因果或作者改稿成本会怎样变化。再看已有原章、明确决定、人物资料是否能直接解决。**值得写准和需要独立建档是两次判断。**

- 查“买还是借”能从原章直接答，就答。反复写到秤的来路、又要与几件相似旧物分开核对时，可以提出只保留这次交易。作者也可明确要求单独留下一件看似很小的事。
- 以能独立复用、否定或修改的一件事为单位。“用零钱和半袋谷种买下这杆秤”一起保留。把价款拆成两条会丢失交易关系。后来把秤交给谁、另一枚旧砣来自谁，分别找依据。
- 给出一份带出处的回顾即可满足时，直接在对话中交付。没有独立需要就不新增。无须作者重述已确认的事，也不按出场次数、重要性评分或每章指标挑选。

### 如果确实要留下“秤的来路”

下面是依据创作记录拟的一条示例，未向作品提交。实际采用前须回到本书有效原章。

> 张小葵在三十里集用零钱和半袋谷种买下这杆秤，复验后带走。

**主创写到这里就够了。** 使用时若涉及来客留下的旧秤砣，再查[第 76 章的相关记述](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4645)。仅凭买秤经过无法认定砣的原主或来客说法的真假。这个疑问可以继续悬着。

**应用随原件保留依据。** 在正式条目中能回到本书第 17 章《三十里集》相应原段及所据版本，能分清目前是提案还是已经写入。主创选择实际使用的材料，应用绑定内部编号和处置结果。没有证据的历史条目只展示已有内容和可核实来源。不要要求模型自己填写作品号、会话号、版本号或确认状态。

<a id="plot-items"></a>

## 4. 26 项资料和创作判断

[完整定稿见连续性模型 22 §28](../domain/22-continuity-model.md#plot-implementation-scope)。[09I、12A 的详细指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-and-foreshadowing-instructions)随后整体定稿。

<a id="plot-maintenance"></a>

## 5. 建立、使用和改错

[建立、修订、依赖和后续取用](../domain/22-continuity-model.md#plot-fact-maintenance)按正式设计执行。下文保留复核创作效果的例子。

<a id="plot-proof"></a>

## 6. 设计能否改善实际成稿

以下为本次对照试写，取材于前述记录，均未写入作品。

> **遗忘来路。** 张小葵把秤往肩上一搭。“走吧，借了这么久，也该还他了。”
>
> **保住来路。** “还秤？”张小葵把秤杆往回一抽，“那你倒把我那半袋谷种还来。”

第二段中人物有了反驳的理由。若作者偏要他假称借秤，另一种写法也成立。

> “借的。”张小葵说。韩岳勋刚要开口，他在桌下轻轻碰了碰她的鞋尖。

最后一段需要另核韩岳勋当时的知情和在场条件。它说明“借”这个字可以保留，关键在于人物为什么这样说，叙述有没有误把说辞写成过去的交易。主创也可以让这杆秤只作为道具出现，整场不提来路。

**建议验收先让主创凭现有原件写一次，再看独立资料解决了哪一步。** 分别核原件是否可达、主创实际拿到什么、修订后文字和后续行动是否正确、作者是否需要重报章号或纠正同一错误。包含作者先给答案、主创自主查到、查到仍用错、刻意误述四种情况。实际记录已有的失败和修订照实保留。具体实施及原生验证沿 [G6](../../../tasks/slices/VS-00G-fact-inventory-run.md#plot-fact-scope)，定稿不代表实施或验收完成。

[七项长期自动化能力](../../../tasks/slices/B56-quality-maintenance-gates.md#automation-delivery)保留原有安排。全书时间线可以利用有依据的事件，伏笔回收判断还需核实铺垫和实际后文。单条剧情事实不能代替这两项工作。

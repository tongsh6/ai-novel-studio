# 人物认知与信息差落地范围定稿时的场景与实现对照

> 2026-12-27。作者已确认[人物认知与信息差 25 项落地范围与维护原则](../domain/39-character-knowledge-and-information-gaps.md#knowledge-implementation-scope)。本页保留真实反馈、当时实现、两稿对照及工具分工。实施与验收沿 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-scope)，排期见 [NEXT](../../../tasks/NEXT.md)。

[实际创作场景](#knowledge-cases) · [设计与实现](#knowledge-baseline) · [25 项逐项去向](#knowledge-items) · [改稿推演](#knowledge-revisions) · [查阅与验收](#knowledge-tools)

**一句话需要多少知情依据，取决于作者想让它起什么作用。** 看见院门开了，想起两个人的约定，已经足够让人加快脚步。若要断言院门被人从里头打开，还得另有依据。主创可以写出怀疑、试探、误认和谎言。应用要让主创分清亲历、转述和作者已经说定的事，保留一句话中仍未揭开的部分。

<a id="knowledge-cases"></a>

## 1. 哪些资料直接影响一场戏

以下复核原任务记录中的作者反馈、实稿差异和实际使用范围。本轮未新跑模型或桌面。作品写错、供给缺失和主创已有材料却理解错误分开核对。

| 实际创作场景 | 记录能支持的判断 | 对落地范围的影响 |
|---|---|---|
| [第 75 章《下水》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4636-L4639) | 先让已离家的韩岳勋知道张小葵闩门，修订时又补出她曾回来。作者指出她没回来过，让她看见开门、想起约定即可。后稿改用约定和眼前所见。隔河的人影仍认不真 | 区分约定、实际闩门、韩是否见过、此刻门开着、谁开的。有约在先不能证明实际闩过门，谁开的门仍可留作悬念。优先改动作依据，保留出门调查和紧张感。该记录不足以断定哪一项材料当时漏供 |
| [第 23 章名册](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4017-L4021) | 作者指出人物没有携带名册，也没亲见新墨和名字。后稿收回到传闻和猜测，保留查访。人物提到听见三个字，正文没有把名字写给读者。该次模型回读也仅覆盖修订稿的一部分 | 听说有册、看过一页、认出墨迹、确认其人各需依据。证人声称自己听到名字，读者可以只读到“他说听见了”。查阅覆盖要诚实，不把缺失的名字补进台词 |
| [第 69 章远望](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4596)、[第 71 章挂法](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4611)、[第 72 章对牌](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4616-L4617)、[第 73 章近看](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4624) | 张小葵远望像“带”字和一团印子，乌氏认得挂法。第 72 章作者追问两人到底知道多少。第 73 章韩岳勋近看才多见绳结，印团仍未辨清 | 同一疑点中分别保留观察者、细节及早晚。能推进一步去查挂法，不能倒用次日的新证据。尚不能确定是否同一块牌，也不能断言一定是两块 |
| [阿禾与药的跨会话讨论](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3206-L3207) | 已保存“等阿禾亲眼看到有人用它再揭开”的独立条件。同书新会话能查回原话、读章并在后续请求中使用。该轮只讨论写法 | 复用作者决定。亲眼见用、听说用途、认出药物、允许揭示和正文实际揭示逐一分开。该样本没有验证下一章已写对或应用会自动认定条件成立 |
| [B67 暗门告知的实窗记录](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#L30) | 正式删去首章的告知后，旧依据退出当前使用，第二章独立告知与作者船票决定保留。模型回读两章后改变了回答，第三章继续使用新依据 | 先复用已验证的来源版本和重读能力。还需检查两次告知之间的台词与行动，以及他把消息传给第三人的后果。不能据这一次成功推定全书传播已经可自动追溯 |

<a id="knowledge-baseline"></a>

## 2. 既有设计与当前实现

**已有设计。** [E25 场内信息差](../08-novel-element-model.md#L116)、[E35 全书信息](../08-novel-element-model.md#L131)和 [39 §1.2](../domain/39-character-knowledge-and-information-gaps.md#12-原有认知与揭示要求逐项对应)承接人物认知、公开范围、不同人群的秘密及揭示限制等八项要求。以影响创作的一件事为单位，共用真实依据，按人物各自经历和读者实际读到的位置分别理解。[ADR-0037 §7](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md#L138)保留原有创作需求，旧五本账与自动对账暂时退役。

**工具与任务。** [09F](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-information-gap)已定查阅职责。能只查人物、只查读者，也能比较双方。[B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)承接应用的实际查询和回写旧章，原 CP3 真实模型消费仍待完成。[B54](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)提供时点和处境方面的协作，[B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)负责修订后来源和影响。前述局部实窗结果不代表 09F 已可调用。

**当前生产路径。** 对照[模型定稿时的实现审查](2026-12-27-character-knowledge-and-information-gaps.md#3-当前实现与观察)，按 `6e9c5196` 复核。现行生产工具及档案中未见 09F 的完整消息查询入口。下表说明已有能力及可以从中取得的材料。

| 已有入口 | 已能提供 | 能力边界 |
|---|---|---|
| [主创指令](../../../apps/novel_application/lib/novel_application/session_history.ex#L19)、[后台整理](../../../apps/novel_application/lib/novel_application/review_analysis.ex#L10) | 已要求主创分清作品真相、人物所知与读者能察觉的事。后台按当页保留有据事实 | 指令不能证明每次写对。当页整理不具备认定全书知情名单、蓄意说谎或读者理解的资格 |
| [章场规划](../../../apps/novel_domain/lib/novel_domain/outline.ex#L10)、[全书揭示顺序](../../../apps/novel_domain/lib/novel_domain/outline.ex#L66) | 大纲揭示顺序、章级信息释放、场内读者获知、主角获知、仍隐瞒的内容、人物目的与隐藏冲突 | 场内主角一栏不能代表所有人。计划、实际写进正文和读者可能看懂多少分别判断 |
| [档案类别](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L23)、[取舍原话](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L107)、[作用范围](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L183)、[设定与剧情事实](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6) | 可以查本书资料、人物、伏笔、规则和有效取舍，保留工作所需的原话与条件。取舍支持全书或章节范围 | 能记住作者限制。条件有无发生、哪些人物满足、正文是否意外泄露仍要看具体材料 |
| [原章与检索](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L135)、[交付原件](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L539)、[选段归属](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L359)、[改稿后重核](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46) | 可以回查原话、原段、语境、局部人物所指及纠正，按指定版本复核 | 查到发言人不能确定谁听清。角色归属更正也不能自动确定新的听者或全部后续传播 |
| [局部时间比较](../../../apps/novel_application/lib/novel_application/story_time_tool.ex#L85)、[材料来源](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L437) | 在给定解释下核有据事件先后，区分被引用的正式材料和其他说明 | 顺序不能单独证明传播或理解。主创读过后文，可以据此校对，不能把后文自动带进人物当时的记忆 |

<a id="knowledge-items"></a>

## 3. 人物认知与信息差的 25 项落地范围

[正式定稿见领域模型 39 §6](../domain/39-character-knowledge-and-information-gaps.md#knowledge-implementation-scope)。下文比较同一张当票的两种写法，单独改变读者获取信息的时机，保留人物的实际经历。

<a id="knowledge-revisions"></a>

## 4. 同一个人物，两种读者体验

沿[原设计的许澄与当票](../domain/39-character-knowledge-and-information-gaps.md#5-同一条消息怎样改变一场戏)推演。第二章许澄把票交给何婶，第四章弟弟听跑堂说姐姐当了镯子，取出积蓄，到第八章才有他亲见票面六两的证据。以下是比较用的试写，弟弟手里五两是新构思，不反推为原有设定。

| 只改第二章的一个镜头 | 读者读完第四章能用的依据 | 第四章弟弟能用的依据 |
|---|---|---|
| 甲稿。何婶接过当票，折起来收进了袖里。 | 只见交票，暂未见金额 | 仍只听说当了镯子 |
| 乙稿。何婶接过当票，拇指在“六两”两个字上擦了一下。 | 已见票面金额。读者可以先替弟弟着急 | 仍只听说当了镯子。这个镜头没有让他看见票 |

两稿第四章都可以沿用同一段话。

> 弟弟把桌上的银子分成两堆，又拢到一处。
>
> “姐，五两银子，换成碎的，是不是看着能多些？”
>
> 许澄拣了最小的那一块，放回他手心。
>
> “这块留着吃早饭。”

甲稿让读者去猜姐姐看出了多少。乙稿还多了一层担心，弟弟的积蓄比票面少一两。票面数额、实际赎价与人物是否知道差额仍须分别看依据。两稿都未替作者决定姐姐当初为什么不向弟弟借钱。第八章可以是弟弟首次亲眼见票，即使乙稿读者早已看到金额，仍可写他如何反应。

### 4.1 改动一处以后，沿哪条依据继续

| 作者反馈 | 需要重新核实或调整什么 | 哪些仍然成立 |
|---|---|---|
| “让读者先知道，别让弟弟知道。” | 选乙稿的镜头，核视角允许展示票面，检查弟弟是否有其他消息来源 | 只改变文字呈现，不新增弟弟在场或收到消息的经历 |
| “他只听说典当，没看过票。” | 收回依赖亲眼看见的措辞和动作。若原话确实提到金额，则保留听闻金额的可能，不能把未见票直接等同于不知金额 | 调查动机与有依据的传闻 |
| “跑堂没跟他说过。” | 指定稿中删改传话后，核他为何取钱、向谁打听、后来告诉过谁。只有正式生效才影响正式前情。先查其他出处，不自动删动作 | 第八章独立见票和其他人各自的消息来源。只删一次告知不能证明他此前始终不知 |
| “当票是假的。” | 核作者改的是真实交易、票面文字，还是后来识破的安排。假票也可能恰好写对数额 | 读者看过该文字、人物被误导及此前基于它做过的事仍可能成立 |
| “把见票那场提到开头作预叙。” | 更新读者首次可见的位置和后文的阅读效果，核章名和称谓是否抢先泄露 | 故事中人物见票的先后不因移动一段叙述而改变 |
| “别把谜底定死，但这一章要有进展。” | 主创可以排除一个猜想、改变调查方向或付出代价。检查旁白有没有把猜测坐实 | 既有事实、作者留白和已经得到的线索，不退回到每个人都一无所知 |

<a id="knowledge-tools"></a>

## 5. 对查阅与实施的影响

**沿用已定 09F。** 由 Application 层提供，一次围绕一件消息。按已有消息引用或一个具体词句查找。查询里的“六两”不能充当正文证据，命中多个对象须保留出处逐一辨认。查人物看故事时点，查读者看实际正文截止位置，两者都要时分别给出。比较两个故事时点分开查。应用明示绑定的值免填，续读只传 `cursor`。原指令详见 [VS-00M §18.10.6](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-information-gap)。

返回结果仍分作品真相及留白、各人物的依据和说法、读者可见的正文、作者限制、后续规划五部分。只答实际查过的部分。把正文中已有的内心描写和主创的推断分开。应用按作品、来源会话及真实版本核对资料，正式决定可跨同书会话取用，指定稿内安排只作用于该稿。原文、作者决定、规划或归属有误，各沿既有入口处理。只读查阅不发布秘密、不写回作品。后台仅就实际页整理有据内容。无需另设“让某人知道”或批量改全书知情名单的操作。

**实施顺序建议。** [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-scope)先核同一消息查人物、查读者和双方对照，随后对照传递与接收、跨会话揭示条件、回改和实际成稿。时间与现场沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)，回改与独立来源沿 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)。[七项后续自动化需求](../../../tasks/slices/B56-quality-maintenance-gates.md#future-authoring-automation)继续保留。自动审读可利用有出处的差异，识别提前泄露、无故失忆或悬念迟迟未推进，不能仅因人物说错话就拦下交稿。

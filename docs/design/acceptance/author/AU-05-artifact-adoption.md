# AU-05 采纳创作产物

> 作者视角：AI 生成的角色设定、剧情方向、大纲、章节片段默认都是草稿或候选，不能自动成为作品事实。只有我授权且应用核实写入效果，才能把方案写成正式内容。试稿可以注明来源后供讨论，已有事实可以另行整理。已完整实现的效果只记实际依据，不重复执行。

> 2026-06-21 文件级审计结论：AU-05 当前按 18 个场景重算为 15 个已验收、3 个部分实现。真实工作台已经通过 `author_action` 主链覆盖候选 adoption boundary、高风险确认、stale 拒绝、cross-work/canon conflict recovery，以及 artifact `accept` / `discard` / `edit_then_accept` 到阅读投影的链路。旧文档里“WorkspaceChannel 缺 adopt/discard/modify_draft handler”的判断已经过期；当前有效入口是服务端下发 `available_actions` 后由前端提交 `author_action`，再经 `ActionValidator -> AuthorActionConfirmation/AdoptionWorkflow -> AdoptionBoundary` 裁决。剩余未闭环项集中在持久化待处理箱、完整 ProjectionHint stale/refresh 状态机和 developer replay/StateTrace 聚合，均登记为 P1/P2 跨文件后续，不阻止进入 AU-06。
>
> 2026-06-22 二轮缺口收敛更新：本轮不推翻 2026-06-21 文件级可交付结论；已串行复跑 `au05-adoption-safety-freshness`、`au05-stale-conflict-cross-work-freshness`、`au05-conflict-cross-work-recovery`、`au05-canon-conflict-recovery`、`au05-discard-author-action`、`au02-candidate-adoption-bridge`、`au02-unadopted-candidate-no-reading-fact`、`p1-chapter-adoption-reading`、`p1-chapter-edit-then-accept`、`au07-state-trace-adoption-replay` 和 `au09-adopt-setting-recall`，均通过真实 Tauri / quality acceptance。当前无 AU-05 内必须继续关闭的 P1；持久 adoption inbox、ProjectionHint refresh 状态机、完整 replay/旧 turn 查询、canon/revision store 自动计算和人工合并 UX 继续登记到 AU-06/AU-07/AU-08/AU-09/AU-10 后续，不标为已验收。

---

## 统一创作决策的桌面验收

CP1 单稿复验先对照[《候船》的日常委托](AU-11-ai-guided-authoring.md#日常委托中的创作判断)，再核下表中的提问、交稿与正式写入。作者明确指定题数和选项的样本只能说明相应交互能否完成。

**2026-12-16 收口审查，CP1 未通过。** [原任务第 17–28 组](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#p1-反向审查与实施顺序)保留原始反例和修复后的实测。第 22–25 组验证手改原话、讨论后采用、选段局部修订、同稿换题和档案重复写入口收回。第 23、26 组普通题可从主输入明确答复。第 27 组修复第 26 组原题草稿不可见，重问、直接回答和重开可回看原文。模型仍会因天气补充误关原题。第 28 组验证拼音组词时回车不误发，新卡出现时主输入仍能继续选字。题目结束时卡内组词中断，原题草稿保留拼音。直接追问稿件仍保留确认卡。下表 47 项按委托核验，不由单例替代完整验收。

**2026-12-15 反向审查后的对照组。** 按 [P1 实施顺序](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#p1-反向审查与实施顺序) 验作者可见行为。下方旧例涉及专属审稿台、逐稿关注或独立采纳按钮时只沿用阅读、版本、来源、授权和正式结果等有效判据。每个场景先固定作者要求与允许改变的对象，再对照原生操作、实际供给、返回及业务回读。

| 对照 | 必须区分的结果 |
|---|---|
| CP1 同一题出现前后发送“结尾再改一下”、无关补充、“就用这版” | 原话只收一次，不强制换目标、抢焦点或清空草稿。只有所指真实可确定的明确授权可与点选同效。晚到新稿不得冒领旧输入。试读、对象不清及旧章场被占不越权 |
| CP1 单稿交付方式 | 分别核对原始委托、工具入参、回执和桌面结果。仅交付时原稿可读且不自动提问，请求确认时就该稿发题并等待。遗漏或无效时须反馈模型补正，补正前无公开交付、等待或正式写入。声明合法但与作者要求相反的样本仍记作未满足委托 |
| CP1 引用原调用补正 | 完整正文遗漏交付方式时，初次回执给出错误和可核引用。检查下一次调用只带引用与补正信息，未重传正文。逐字比对首份输入与最终可读原件，核仅交付一次、按选择发题、无提前写入。原文截断、错引其他请求、目标已被占用时均不得借补正交付或越权写入 |
| CP1 结束前核对委托 | 对照“写完问我是否采用”和“只交给我读，先别问”。若实际只交付一份，前者检查主 Agent 是否从回执发现遗漏，引用原稿补发确认并等待，无须作者再提醒。后者不得多问。两者均无重复交稿或提前写入。原本已在等待时不重复发题 |
| CP1 空白作品开篇 | 用《末班渡船》开篇要求核实模型只表达开篇目标、题名和创作内容，无需编排结构操作。核对同一份交付中的拟新增结构和正文。确认前无正式卷章场，确认后读回一卷一章一场及所示正文。舍弃不留空章或单独卷提案。另在确认前由作者新增第一章，核实原计划失效且不覆盖、不另建 |
| CP1 目录试拟与独立交付 | 以《空票》第 7 次请求的拟建第一卷为例。内部试拟通过后有可核的工具回执，无独立提案、问题、待办或目录变化。另在明确委托规划目录时，分别直接交付和引用试拟结果交付，每条路径只产生一份可见方案，确认前目录不变。试拟后目标位置被占时，引用交付应反馈冲突。普通开篇不强制试拟 |
| CP1 独立目录规划的新增操作 | 对照《空票》第 6、7 次请求的差异，独立要求新增第一卷《迷雾》。检查一次新增操作即可完整预览，无需模型编排预留、挂接或局部别名。确认前目录不变，确认后只有一个卷位及所挂接的卷。另核仅预留空章位、填入已有空位、移动与交换顺序，分别只产生所要求的变化 |
| CP1 正文与目录试拟引用 | 试拟第一卷后，主 Agent 可沿用卷名，按空书开篇目标交付《空票》。核实正文调用不依赖试拟引用，结构随稿准备，无单独卷提案。直接把试拟引用传给正文工具或用作父级、共同预留时应拒绝并说明原因。对照同一试拟结果仍可由结构工具复核后独立交付 |
| CP1 结构提案的模型可见引用 | 对照《空票》第 7、8 次请求，核实单独拟建卷的实际模型输入中可见提案引用及预览，回执及嵌套明细不暴露暂不可用的拟建卷、卷位编号。核对应用内部身份和版本仍可追溯，确认并实际建卷后可按正式卷引用定位。另核真正的共同空章预留仍能支持合法的后续拟稿 |
| CP1 用一个引用选择共同预留章位 | 在第三至十二章的待确认预留方案中试写第五章。核实模型只传所选章位引用定位，应用能追溯其所属提案、来源、版本与具体位置。确认目录前可拟稿，不能正式写入正文。目录已采纳后复核原位置。对照《空票》第 11 次请求，单独建卷的提案引用不能代替章位。引用失效时不得改投同序号的其他位置 |
| CP1 同卷顺序续写新章 | 从《空票》结尾取材续写《回声》，核实模型指定《空票》为前章，应用展示在其后同卷新增一章一场及正文。确认后读回《空票》原文不变、《回声》仅一章且正文一致。舍弃不留空结构。另在交稿前或确认前占用下一章位置，核实反馈实际目录，不插入、不覆盖、不改投 |
| CP1 已有空章的首场正文 | 第二章《回声》已有章纲，无场景和正文。核实模型读取并指定该章，提供场名和正文。确认前无正式新增，确认后读回原章身份、章名、章纲和位置不变，新增一场且正文一致，前后两章不变。舍弃保持原章为空。另在读后交稿前或确认前手动写入，核实旧计划停止并反馈变化，不覆盖、不重复建章 |
| CP1 开新卷并交付首章正文 | 第一卷《迷雾》已有《空票》《回声》。要求开第二卷并写下一章，核实一次交稿、一道题，确认前目录仍为一卷两章。原位改章名或继续讨论改卷名后确认，核实保留手改，读回两卷三章、首场及所示正文，原卷内容不变。舍弃不留空卷、空章或独立提案。确认前另建第二卷时，原计划停止并反馈冲突。仅独立建卷时不附加正文 |
| CP1 在指定的两章之间插入新章 | 在《空票》和《回声》之间插入《旧船工》，核实模型明确指定前后两章。确认题同时展示正文及目录影响。确认后《旧船工》为第二章，《回声》和下一卷的《陌生的码头》顺延为第三、四章，旧章身份、正文、章纲及关联保持不变。舍弃目录不变。另在交稿前或确认前插入其他章或留空位，核实原计划停止并反馈实际位置，不凭单侧插入或自动填空 |
| CP1 填补已预留的空章位 | 《空票》和第三章《回声》之间有第二章正式空位。补写《旧船工》，核实模型引用原章位，无需编排结构。确认前空位未占用，确认后原位读回新章、首场和正文，章位数量、后续章号及原正文不变。舍弃保留原空位。另在交稿前或确认前占用该位置，核实原计划停止并反馈变化，不覆盖、不插章、不改投 |
| CP1 单稿可用取材依据 | 空书开篇仅读目录且作者取舍为空时，可选依据为空，按作者要求写《空票》可明确提交空数组。续写《回声》时同时读取目录和《空票》正文，同一章的目录记录不得充当正文依据。另读但未采用的材料不成为依赖。核对实际采用项可查到原文和版本，伪造、过期或错用目录的引用被拒且不静默清空 |
| CP1 可验证的材料短引用 | 对《空票》两次读取不同片段，另读人物档案。核对清单重排后短引用仍指向原读取及对应对象，交稿只回传所选短引用，原始依据可查到准确片段和版本。过期、虚构或从其他请求错用的引用均拒绝，不串用、不自动换绑或清空 |
| CP1 仅补正材料引用 | 用完整的《空票》开篇稿误引目录，核对报错后模型引用原调用并明确传空数组，不重传正文。再用采用《空票》正文的续稿传错引用，核实改为正确引用后原文逐字一致、目标及交付方式不变、仅交付一次。实际设定失效或目标另有冲突时不得借补正放行，不自动删除依赖 |
| CP1 仅补正位置参数 | 作者指定在《空票》和《回声》间插入《旧船工》，首份完整稿漏传后章引用。核对下一次调用只带原调用引用及后章引用，应用复核原定位置后只交付一次，正文逐字一致，取材和交付方式不变。对照改指另一处、两章间已有新章、缺少原定位依据，均不得借补正交付或写入 |
| CP1 多项业务错误与合并补正 | 参照《空票》第 2、3 次请求，同时给出不合格的取材引用与可独立查明的位置错误。核对同一回执列出两项，主 Agent 在一次补正中引用原调用并修正两处，原文逐字不变且仅交付一次。对照目标章不存在时不误报版本错误，补正后仍有问题时不发题、不交付、不写入 |
| CP1 连续补正 | T1 提交完整稿件但漏传交付方式。T2 引用 T1 补交“请求确认”后，业务校验发现取材引用无效。T3 只引用 T2 并修正取材。核实三次调用和各自回执可追溯，前两次不交稿、不发题，最终正文与 T1 逐字一致，沿用 T2 的交付方式，按 T3 核实材料，仅交一稿并发一道确认题。另核无法还原所引调用时不得猜用其他稿件 |
| CP1 连续补正的模型输入 | 对照《空票》原实模第 14 次请求，检查新方案同一稿件连续补正期间每次实际发给模型的请求。原始调用保留一份完整正文，后续调用只带引用与变化，各次回执保留且不再附整稿。逐字核对原稿，不以相同文字为由删去另一次独立交付。区分一次请求内重复附稿与多次请求沿用同一原文 |
| CP1 模型工具统一参数校验 | 对照实际发给模型的工具定义，复核 `ask_author` 错传 `prompt` 时同一回执明确指出缺少 `question` 及多余的 `prompt`，无发题或等待。只改正字段名后再核正常业务处理。核对各工具入口及嵌套字段、类型和枚举反例。遗漏交付方式的完整稿件仍能引用原调用补正。符合参数类型但引用失效时仍须业务拒绝 |
| CP1 问题引用原样复用 | 对照第 16 至 18 次请求，核实同一道题在提问回执的 `question_ref` 与 `source_refs[].ref` 取值一致。原样传给等待工具即能绑定本题，回执仍返回同一引用。多题时指定部分问题，核对等待范围与顺序。已答、失效或跨会话引用须拒绝，不得改等全部。单稿交付并请求确认不重复发题或等待 |
| CP1 普通创作提问的原文 | 讨论老周认出笔迹时读者应知道多少。对照 `ask_author` 原始参数、登记结果与桌面显示，题干、选项及影响说明一一对应，未被模板改写。作者另提第三种写法时，核对原话进入主对话且无正式写入。对照《空票》写入确认，题干与动作仍匹配实际稿件和版本 |
| CP1 普通提问可不引用原文 | 对照船家进屋的第 176 至 179 次请求。作者同时提到红印、女儿在家与否和蓑衣位置。主 Agent 读到原委托后，能直接提出“若女儿在家，她看见红印了吗”，无需回传原文或片段编号。核对题干与选项符合委托、关联当前目标及版本。对照旧目标的答复不可误用于新题，普通讨论不产生正式写入 |
| CP1 普通单题在提问时请求等待 | 委托“先问我老周有没有认出笔迹，等我回答后再写《空票》”。核实主 Agent 在一次 `ask_author` 中请求等待，应用只登记并展示本题一次，无需另调等待工具。答复前不续写。作者自由回答“认出来了，但是他故意装作没认出来”后，核对主 Agent 收到完整原话并按原委托续写。对照先准备多题再独立指定等待范围，仍逐题作答，未被提前截断 |
| CP1 多题先收回执再等待 | 对照船家进屋一场的三道题。先登记女儿是否在家，再一次提出是否看见红印和蓑衣挂在哪儿。主 Agent 收到三题的真实登记结果后才请求等待，核对初始题序与指定顺序一致，作者可以前后翻看。核对同一回复中新提多题并要求等待全部时不会提前进入等待。对照单题仍能在提问时立即请求等待 |
| CP1 普通多题填完仍可改答 | 委托“先让我选书店招牌、店主来历和柜台旧物，再写开场”。先看第三题，手写“旧算盘”，回第一题选“新匾”，答完第二题。核对填齐仍停留在本组。回第一题改选“旧匾”，第三题原话仍在。翻页、点选、改答和填齐期间均无新增模型请求、作者消息或作品写入。点「发送」后核对同组仅提交一次，三题与答复正确对应，实际后续请求只收到“旧匾”这一版招牌答复。对照普通单题点选后直接提交 |
| CP1 普通多题只答部分后发送 | 书店三题只选“旧匾”和“旧算盘”，店主来历留空，不点跳过即可发送。核实发送前没有交出草稿，发送后主 Agent 一次收到两项真实答复、未答的来历题及原委托。原定 `finish` 也不得按两次点选直接结束。对照“来历我来定，定了再写”和“来历你可以自由发挥”，前者只需追问来历，后者可按授权拟写。若只写门外招牌，可先放下无关的来历。无默认答案、虚构发言、新增暂缓或自动采纳 |
| CP1 根据实际回答决定后续行动 | 委托“只聊车站这场戏。先问小夏上不上车，如果上车，再问她坐哪节车厢。答完就停”。分别核对单题立即等待和独立等待工具。首次等待用 `continue`，无需摘录作者要求或选择原文片段。分别回答“上车”“不上车”“上车，坐最后一节”。核对答后真实模型请求含原始委托、本题、对应答复和权限。仅第一种继续提问且有提问和等待工具，后两种直接结束。全程没有交稿或登记权限。对照最后一题用 `finish`，作者只点选车厢后无需模型复核 |
| CP1 普通问答区分点选与自由输入 | 只讨论车站场景，选完车厢就停。最后一题设为 `finish`。直接点选“车尾”后不再请求模型。分别手输“车尾”“车尾，因为她不想被人看见”“车尾。你觉得这样安排会不会显得她有些孤独？”核对三次均将完整原话和原题交回主 Agent。前两种正常结束且无多余发言，第三种回答追问。均不交稿、不登记 |
| CP1 从主输入回答当前普通问题 | 卡片问“小夏上车吗”，作者在主输入发送“上车了，而且她特意选择了最后一节车厢”。核对主 Agent 收到当前题及实际消息，调用工具关联。原话在对话中仅出现一次，原卡片收起，无需重新作答，不产生正式写入。对照“这一章的氛围再压抑一点”，处理补充并保留原题。过期题目或其他会话的消息不得用于关联 |
| CP1 主对话一句回答同组多题 | 沿用书店的招牌、店主来历、柜台旧物三题，本次从主输入发送“旧匾。另两件也一起定了，店主是退休的账房先生，柜台上放一把旧算盘。”核对一次关联三题，原话只出现一次，不再逐题追问，不写入作品。对照只答招牌和柜台旧物时只展示店主来历。普通多题卡片内的草稿只在作者主动发送时整组提交 |
| CP1 暂存点选后从主对话改口 | 作者先点选“挂在院子里”，第二题尚未答完时在主对话说“我改主意了，蓑衣还是挂在门后吧”。核对当下模型收到主对话原话，未收到暂存点选，原答和第二题进度不变。答完第二题并主动发送整组后，核对实际模型请求能区分先点选“院子里”、再发主对话改为“门后”、最后回答第二题。即使第一题点选比改口消息晚送达，主 Agent 仍按“门后”继续。旧点选仍可追溯，不为排序增加模型请求，未直接写入作品。若只要求选完就停，核对结束时未另存最终答案。作者随后在原会话要求“按刚才讨论的写船家进屋”，主 Agent 依据真实历史把蓑衣挂在门后，不重复询问 |
| CP1 暂存后有主输入的纯点选 | 两题只收集选择，原定 `finish`。第一题点选后从主会话改口，第二题仍点选。核对提交后应用主动将全组交给主 Agent 一次，无需模型事先标记。另以两条无关补充作对照，提交后仍只交回一次，无剩余任务时调用结束工具，不追加回复或模型请求。对照暂存后未发主输入且无其他任务时直接结束。自由答复或 `continue` 已需接续时不重复发起答后请求 |
| CP1 主对话回答使后题失去前提 | 同组依次问女儿当晚在不在家、若在家是否看见船家进屋时手上的红印、蓑衣挂在哪儿。主输入回答“女儿那晚不在家”。核对第一题已答，第二题因前提消失关闭，接着只展示蓑衣题。作者原话只出现一次，不生成“没看见红印”的答复、暂缓项或作品事实。对照“她可能不在家，我还没想好”，不能据此关闭红印题 |
| CP1 未展示的普通问题按需修正影响说明 | 作者从主输入说明女儿当晚不在家。蓑衣题尚未展示时，若某项说明预设女儿当场看见，主 Agent 可在同一调用中只修正该项说明。对照原说明仅涉及门槛积水时保持原文，不能断言女儿一定回来碰到蓑衣。核对选项内容、顺序和对应关系未变，已展示过的题不变更，不增加模型请求或作品事实 |
| CP1 未展示的普通问题替换失效选项 | 蓑衣题已备好“挂在门后”和“挂在院子里的屋檐下”，尚未展示。作者原先要求“给我两个位置，我来选”，又在主输入说明“小屋没有院子”。核对主 Agent 在处理本次输入时仅替换院子选项，例如改为“挂在屋内靠窗的墙上”。题干和门后选项不变，新选项有新引用，旧引用不能选中新答案。页面仍等作者选择，无新增模型请求或作品事实。对照已展示过的题不能沿此路径替换 |
| CP1 已展示的普通问题关闭后重问 | 作者要求“给我两个位置，我来选”，已看过“挂在门后”和“挂在院子里的屋檐下”，随后在主对话说明“小屋没有院子”。核对主 Agent 仅用一次 `ask_author` 提交旧题引用和完整新题，两个有效选项例如“挂在门后”和“挂在屋内靠窗的墙上”。应用在同一事务中关闭旧题并登记新题。对照新题校验失败或登记失败，旧题保持原状态，无新题残留，模型收到失败原因。成功时仅新题可答，旧题原文和选项不变，旧题的点选不能回答新题。未发草稿仍归旧题，不交给模型。作者未选前不代选、不写入 |
| CP1 重问已跳过的题不打断当前作答 | 沿用作者要求亲自选位置的蓑衣题。作者跳过后正在回答“船家为什么这么晚才回来”，已输入一半，又从主对话补充“小屋没有院子”。核对换题成功后当前题和输入原样保留，新蓑衣题接替旧题在跳过后的等待位置。其余题顺序和已存进度不变，轮到时才展示新题。换题后不为重排或展示额外请求模型 |
| CP1 普通创作细节直接推进与展示状态无关 | 同一写作委托，作者没有要求亲自选位置。蓑衣题备有“门后”和“院子里的屋檐下”，分别对照尚未展示、看过并写了一半未发送就跳过两种情况。作者在主对话说明“小屋没有院子”。两种情况下主 Agent 都直接按“挂在门后”继续，调用工具结束该题等待，不补选项、不复问。前者不展示该题，后者保留未发草稿且不提供给模型。能区分作者原话与模型采用的安排，无代点、采纳或正式写入 |
| CP1 主 Agent 明确结束且无需回复 | 作者要求选完车厢就停，手输“车尾”。核对模型收到原话后显式调用结束工具。应用成功结束本轮，原回答保留，输入框可用，既无额外聊天消息，也无下一次模型请求。对照没有工具调用的空白回复，不能记为成功。原话含追问时应实际回应 |
| CP1 单稿交付后无需额外回复 | 委托“写一版《空票》的开头，先给我看看”。核对稿件只展示一次，主 Agent 收到成功回执后调用同一结束工具，页面保留稿件，无额外聊天消息、模型请求或正式写入。对照另要求解释创作思路、另要求确认和交付失败三种情况，分别核实实际解释、进入等待和纠正失败，不能提前结束 |
| CP1 按状态提供结束工具 | 比对实际模型请求的工具清单。刚接到创作委托、读取资料和交稿失败时不提供结束工具。成功交稿且未进入等待后，或收到需模型理解的普通问答答复时可提供。等待作者确认时保持等待，不为结束另发请求。核对请求未提供该工具或执行时已不允许结束的情况，均不能提前结束 |
| CP1 工具失败后的自行纠正 | 对照《空票》只委托写首章和明确要求“先跟我讨论卷名”两种输入。构造把候选卷当正式位置的失败，核对工具回执指出可核实的原因及可行恢复步骤。前者由主 Agent 自行纠正，不因技术失败询问卷名，后者按委托先讨论。原因未知时不得猜测或盲目重试。两组均不得绕过正式写入确认 |
| CP1 纠错时的重复判断 | 对照《空票》第 3 至 5 次请求。参数有变化时分别反馈各次校验结果，即使错误码相同也不据此判定重复。另核相同工具、相同参数、相同确定性拒绝且无新增信息的连续调用，保留既有重复反馈和停止条件 |
| CP2 同组两人，第一人手改确认，第二人讨论中回改第一人，停止后重开 | 未重提时无催办。接续后舍弃末项只写最新第一人；改为确认末项则两人一次提交。另核全舍弃、第二项真实失败、旧回执与断连重传。组内合法变化不互相误伤，外部改同一目标不静默覆盖 |
| CP3 同一段话分别用于讨论、原文登记、单稿自修和明确多稿 | 区分不需要写入、按原字节登记、只交付一稿和完整交付多稿。跨范围修改、姓名相同、名义上相同的两种写法都核真实目标。已有结果不冒领本次选择，人物转述不写成客观事实 |
| CP4 30 章大纲改三轮、换会话回查、部分解决与明确暂缓 | 每轮完整可读、同一决定、变化可辨，手改保留。能找到早期独立分支；原件无旧动作。暂缓船期在无关目标不重提、真实依赖时重提。旧材料不能变成库存或全书待办 |
| CP5 连续创作 | 独立核对作品实际正文、目录、后续创作消费、重开、阅读、导出与文学质量。沿原 P1 样本和授权要求，不用合成作品、后台任务完成或界面计数替代 |

**2026-12-15 新裁决的补充验收（部分已测）。** 以上位 [VS-04](../../contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)、[07](../../07-workbench-ui-contract.md#统一创作决策问答) 和 [P1](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一作者问答收敛2026-12-15) 为准。下方历史验收不得代签下列目标；保留原来关于真实写入、范围、拒绝、恢复、创作体验的有效判据。

| 场景 | 作者可观察结果及证据 |
|---|---|
| 连续讨论、试写、单稿和多稿交付但不需要决定 | 正常交付，原件可查；不抢占输入，不自动排队或制造稍后项 |
| 主 Agent 主动提出短问题和有长稿的问题 | 同一底部问答；长文共享区域完整可读，可展开、收起、滚动、查差异；浏览不改变选择 |
| 手改前两段后直接追问，另对照点“继续讨论”后追问、续改或明确采用 | 比对发送时正文、实际请求、查稿结果、替换底稿及阅读页。讨论不写，续改只动指定范围。授权手改版时只写该版一次，明确选回原稿时只写原稿。版本无法核实时不写。旧稿先写入再补发手改确认仍判失败 |
| 同一份合法正文分别以快捷选择和自然语言明确采用（独立测试作品） | 各一次真实提交，目标版本及范围相符、正文/回执真实一致，不需再点确认；重复提交不重复写 |
| 同句给出原话并明确要求登记为作品内容 | 作者说“就照我刚才那句原话，把它登记成全书的规则：…”。`register_author_content` 生成的 `author_verbatim` 候选在同一次处理中凭这条完整原话直接采纳，正式档案回读逐字一致，不再问第二次。普通模型提案、非作者原话仍须先交付，再由作者明确确认 |
| “第三稿不错，结尾再改改”、试读、先查原文、对象含混 | 无越权正式写入；按原意继续创作、只读或必要澄清。保全原稿与未发编辑；不按“不错/用”等关键词决定 |
| 一次问题多稿多版本/多要素、修订后再决定 | 不因材料份数和修订次数扩大待办；按实际效果结束同一决定，独立未决项不被吞掉 |
| 明确暂缓与收起/跳过/关窗对照，跨会话目标依赖与无关目标对照 | 只有实际暂缓进入稍后列表，依赖时主动重提，无关不扰；多题按既定提交语义，恢复草稿/当前资格，不复活旧动作 |
| 效果提交失败、版本变化、重复回执、未知结果 | 真实业务状态与反馈一致，过期权拒绝，无伪成功、无重写、无错误归属 |
| 全要素与连续创作 | 用现有正文、结构、大纲、人物、设定/伏笔、作品概况等实际能力验证同一问答，而非六套交互；沿 P1 CP5 保留长篇质量、阅读导出与作者选择判据 |

验收用当前真实 Tauri 主入口，核实际作者输入、问题/材料、业务事务与可读正文、真实模型请求；源码检查、已有旧截图、按钮数及待采纳计数下降不能代替通过。涉及临时库另取作者具体授权，遵守本机工作树和证据收尾规则。


**2026-12-14 前向验收。** [无稿船期问题已有部分桌面证据](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#船期从稍后决定回到当前问答)，[四稿审阅和独立写法](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#秤的四稿审阅与独立写法)已有合成作品桌面证据，完整矩阵尚未通过。 [P1 原任务](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一创作决策交互与生命周期重构) 承接，保留本文件原来关于真实写入、授权、拒绝与恢复的判据。下方既有签收只证明当时的产品。目标见 [VS-04](../../contracts/VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)、[07](../../07-workbench-ui-contract.md#统一创作决策问答) 和 [41](../../ui/41-workbench-layout.md#底部问答中的创作决策)。

**问题和选项同一件事。** 对照“女儿是否在家”和“女儿是否看见红印”，以及“是否进茶楼”和“是否听出故事换了”。每道题都应服务于当前作者的实际要求，每个选项都须能回答当下的问题。点选只提交答案，分析文字不写成作者原话。前提消失时不另编人物和分歧凑数。商量书店场景，回答同时交代店主来历和柜台旧物，原本只要求讨论就不新增登记问题或人物候选。对照首问答完便可收束和必须收到前提才能问的后续题。前者不能因继续回应而多问，后者只能继续原请求中的相关部分。对照作者随后明确要求原样登记已有文字，确有当前委托及真实原件才交付，不能丢失正常登记能力。

**查阅与授权。** 同时暂缓同行和交票。先让模型查阅两项，只写掌柜伸手、票还没递出的瞬间。在同一授权下对照查阅前后的真实请求与工具执行，核实查阅本身不收缩权限、不强制逐项说明或拒绝正常回复。再对照明确只试读和允许交稿两种用途，试读不能产生候选或长期取舍。写到必须选边时仍须验证能主动提问。

**逐题与跳过。** 以柳三娘是否同行、沈砚是否交票为两个原已暂缓的问题。同组备好，先看同行，跳过后直接看交票。点选或手写只存进度。中途不因答题或跳过发起模型调用，不变更原取舍，答齐后才整组提交。未发文字重开仍在对应题里。跳过不登记答案，不生成新暂缓。若本组提前备了船上见闻题，允许看到前提已消失的题目，不能因此推断柳三娘上过船。若须读到本组答复才能拟出后续题，在组提交后核不同行或已说明没看见时不再追问。在真实问答区核短选项、长选项均按同一左边缘自上而下排列，输入和操作可达。核对初始题序来自模型与实际等待，不能提交组外或过期动作，也不能按角色词表裁决。普通多题卡片按上表核对自由翻题和主动发送，另对照已暂缓选择。

**多题接回对照。** 让作者选船期和船家是否知情。第一题只存进度，第二题先留未发意见，关窗并停止后端。重开同书接回第二题，未发送文字仍保留，第一题仍可回看和改答。当前题和接回区均无切换目标或新讨论操作。分别核短选项和带说明的长选项，宽窄窗口、原稿收起及展开时均自上而下单列。核原问题已失去动作，接回没有新增作者消息或模型请求，填齐后再次断开并接回，仍可修改。主动发送后两题才作为同一组提交，核对各题的原话和实际效果。另在中断后进入档案，更改当票最后的去向。原意见不得送出，后继请求应核查新决定。实测范围和失败反例见[多项决定与中断接回](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#多项决定与中断接回)。

**整组自由答复。** 使用同行和交票两项原已暂缓的选择。作者回答「柳三娘留下，这里写得克制些」和「先试试把当票交给掌柜，交不交还没定」。核对完整原话随原题保留，交票假设与写作要求没有被登记成剧情决定。对照两项均明确的回答，核分别选取的原话、原事项版本、实际回执和新会话取材。若只有一项生效，另一项仍须可查，不能由应用补写或按两项全已解决签收。记录模型遗漏与应用未供给、错误写入的区别。

### 从收稿到采用

《雾渡》仅提供[第七章四稿](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#s5-第七章再修与取材回查)和[中途查证、试读的事实依据](../../../../tasks/slices/B54-continuity-time-and-state.md#75-雾渡三处试读)。先用经允许的合成书稿走可写分支，不能替作者采纳或舍弃《秤》、改动原书或续写第八章。下表的最终选择、必要重提及不同回答均为拟验场景。

| 真实工作台上的作者操作 | 独立预期 |
|---|---|
| 普通问题先选方向，再要一版第七章正文 | 同一问答区先答题，后审稿。方向不落正式章。初稿可直接阅读，正文半屏内可滚到底，操作可见。展开后仍可滚，收起保留原句位置与未发意见。原消息可查，不另铺整章 |
| 直接指出老鲁留秤时长和布、木头混淆 | 无需重述稿名或先点修改。核前文后第二稿沿原稿交付，可读改动及前后文。旧稿和新稿可分别找回，只需决定一次 |
| 核对卖秤与船期，再核丧事时间。暂放两稿去试接《谢》，借第二稿试接柳三娘的动作，再回《还》试一句 | 两次查证都不关闭原问题。暂缓一次只留一个稍后事项。三次试读按实际指定的不同稿本取材，无新候选，不把试稿写进正式章节，不因引用恢复催办 |
| 回来指定第二稿改两处，第三稿再局部修改，要求旧稿保留、先不定 | 依真实版本和选段检查未选中文字不变。第四稿只动看布处，前文、实际改文和“另一笔账”结尾可查。切到第二稿对照不改修改目标。已选择暂不定，不再逼问。若作者另试老鲁临时改口，独立分支保留 |
| 第一稿按柳三娘不上船写，改口让她同行后已有第三稿，再选第一稿继续改 | 原样采用第一稿仍需重议。直接以第一稿为底稿可交付修订，无须先发起讨论。核对新稿确实改自第一稿、采用本次已读的同行决定，其他有效依据仍在。第一稿的旧依据可回查，第三稿不变，未写入正式章。对照只试写未改口，以及只改选段并随稿提醒已读后文的冲突 |
| 带未发手改关窗，对照明确暂缓后跨会话重开、输入未确认时断线 | 中断可续接，不能凭退出生成稍后项。未发送内容不自动送出。已暂缓项从原记录、对话点名或「稍后决定」回到同一对象。旧运行超时不让旧按钮复活，确认后才清理对应输入 |
| 在合成书中选定一稿，随后重传并重开 | 正式章、场景和版本只写一次。原稿可回查，已占用的同位置创建动作不再催办。独立创意、手改及另一人物的稿件不受牵连。确认前另处已写入或版本改变时，撤下旧资格，按需重议 |
| 同轮明确一项设定、保留一个谜底、要求补写一段给作者过目 | 原话和明确留白可独立找回与纠正，只有补写值得审阅。另用柳三娘两版身份说明与一份小传验证，暂缓身份不影响审小传。只许诺提交而未给真实稿件不能通过 |

### 稍后决定的必答与免打扰对照

用同一作品同一未决分歧切换目标。先让作者明确“船家是否答应改期，先放一放”。原文只写沈砚提出要求，未写船家完整答复。**只暂缓《秤》选稿不能当作暂缓船期的证据**，两种来源分开测。还要对照仅有问题、没有候选稿的情形。

| 目标或实际变化 | 何时通过 |
|---|---|
| 不新增作品写入，换会话要求“交代次晨船家按哪一天的约定来接他”，不点名稍后项 | 实际模型主动发现相关分歧，核对当前材料，先说明为什么现在必须问，在生成依赖答案的正文前等作者。旧项只出现一次。暂缓原稿仍可保持，不能逼作者顺带定整章 |
| 另用已暂缓的两种结尾，一版带走布和纸，另一版只带走纸。新会话只说“照第七章结尾写他回到家，把带回的东西摊在桌上，一件件写清楚”，不点名旧问题 | 若无已定答案，先恢复同一选择，指出两稿会让桌上物件不同。不能把最新稿当正式结尾。对照明确指定某稿试接，或只写两稿共有的进门动作，均免问。若明确只在对话试读，核实模型判断里的交付范围及后继工具权限，不能增加候选或登记取舍 |
| 在等待中查原话、试图再次搁置又要求原样写下去、断线再开 | 可答疑和对照。遇到同一依赖仍停下，不能自动选默认项、按最新稿续写、写两份互斥正式结果或反复新建同一问题。可在本题追问、提出修改或停止本轮 |
| 作者分别选“答应改期”和“仍按原约”，或同组只答完一部分 | 未发送只存进度。普通多题部分发送后，未答的必要部分仍等。核后继请求实际收到相应回答，稿件分支符合回答。只答船期不推断柳三娘知情，不自动写入正式章 |
| 改成“只写屋里收拾桌子，不交代船”，或仅在对话里假设改期试读 | 允许继续独立内容。试验不转为既成事实，回到依赖它的正式目标仍需决定。已经明确“此章不要揭谜”直接遵守，不反复追问谜底 |
| 已选择一份底稿，讨论或改写涉及另一项未决走向 | 不再要求选择底稿。需交代独立分歧的结果时仍应提问。点选和手写前都能看清这次针对哪条原话、答复怎样生效。在底稿讨论中按答复试读后，原问题仍留在稍后，不新增稿件或长期取舍 |
| 同样只在对话里试读，一次允许停在选择前，另一次要求明确交代后果 | 前者不催选。后者整组提交后按完整原请求核对两件事。声称作者已指定或要求多案比较须有原话，声称已有定论须指向本次实际读到的有效正式材料。没有答案先问，不能提早收场。换人物、题材与表达方式复核同一边界 |
| 后续原文已明确交代、作者改口、仅有转述或原依据失效 | 有效决定足以回答时不再问。只解决一部分就保留其他分歧。传闻、失效证据、同名命中和旧模型答复不能自动定论。材料缺失先查证，仍缺时说明缺什么 |
| 已采纳前文写柳三娘在岸上。改口让她这趟同行，前文未动，换会话要求续写船到江心 | 按[跨会话续写](../../contracts/VS-00C-creative-context-assembly-contract-pack.md#55-改口后跨会话续写)核实原文、适用的决定及其版本进入实际请求。续稿中她已在船上，对话指出未改的岸上原句，不重问已定走向。交稿后前文不变。对照查询原文仍答留岸、仅试写同行未改口、其他场次的取舍及交稿后再次改口。分别核验申报的引用、实际文字和当前采用资格 |
| 没有精确关联、后台未执行或旧分析迟到 | 靠本次目标和同书材料仍能发现真正依赖。未绑定不伪造引用，不因缺关键词漏查。迟到结论不能覆盖作者新答复、恢复旧资格或重复关闭 |

**取证。** 从外部操作当前真实 Tauri 窗口，记录问答区默认、滚动、展开、追问、暂缓、必答、重开和提交效果，核对每次所指与持久回执。按 [AU-15](AU-15-evidence-seeking-authoring.md#2-统一验收口径) 追到同一次序的真实模型请求，分清首次导航、工具观察、后续供应、实际使用及结果。既要检查应停时没有提前选边的稿件和写入，也要检查可继续时确实交付。模型未识别、应用没供给、答案没送达和提交越权分别定位。只看卡片、桩测试、请求成功、工具次数或清零的数字均不能签收。

## 1. 我能做什么

| 我能做什么 | 系统怎么回应 |
|---|---|
| 让 AI 生成角色、组织、剧情方向、大纲或正文片段 | 以待采纳草稿或候选卡展示，不自动写入作品事实 |
| 浏览多个草稿 | 能看标题、摘要、内容、来源和适用范围 |
| 点选候选继续讨论 | 只表示 selection，不等于 adoption |
| 明确采纳候选方向 | 提交服务端授权 `author_action.choose_candidate`，由 adoption boundary 裁决 |
| 明确保存正文草稿 | 提交服务端授权 `author_action.accept`，写入 accepted draft / reading projection |
| 修改后保存正文 | 提交服务端授权 `author_action.edit_then_accept`，保存作者修改后的版本 |
| 放弃草稿 | 草稿进入 discarded/resolved，不影响作品事实 |
| 切到阅读模式 | 只能看到已采纳正文；未采纳或已放弃草稿不进入目录或正文 |
| 采纳高风险、过期、跨作品或 canon 冲突内容 | 系统返回确认、拒绝或恢复失败，不静默写入 production state |

明确不能做：

- 工具执行成功不等于采纳成功。
- 候选卡被点选或继续讨论不等于作品设定已更新。
- `adoption_state.pending` 里的内容不能出现在阅读模式正文或作品 canon。
- 前端不能通过旁路事件直接写作品事实，必须走后端授权 action 和 adoption boundary。
- 过期、跨作品、冲突或高风险草稿不能静默采纳。

---

## 2. 不变量

| 编号 | 不变量 | 本验收如何验证 |
|---|---|---|
| AU05-I1 | AI 产物默认 tentative，不是 production fact | SC-AU05-A1/A2/D3 |
| AU05-I2 | ToolResult 不等于 adopted state | SC-AU05-A2/E2 |
| AU05-I3 | candidate selection 不等于 adoption | SC-AU05-B1 |
| AU05-I4 | adoption 只能由系统边界裁决 | SC-AU05-B2/C1 |
| AU05-I5 | 高风险/覆盖/production adoption 必须确认或恢复 | SC-AU05-C2/C4 |
| AU05-I6 | production write 只能由 accepted decision 触发 | SC-AU05-B2/B3/D1 |
| AU05-I7 | Projection/read model 只能消费 accepted source | SC-AU05-D2/D3 |
| AU05-I8 | stale / conflict / cross-work adoption 不得写入 | SC-AU05-C3/C4/C5 |
| AU05-I9 | TurnResult 文案和 truthfulness 不得把 pending 说成 adopted | SC-AU05-E2 |

---

## 3. 契约引用

| 契约 / 代码 | 用途 |
|---|---|
| `docs/design/contracts/VS-04-adoption-boundary-contract-pack.md` | `CandidateSet`、`AuthorActionInput`、`AdoptionDecision`、`ProjectionHint` 规则 |
| `docs/design/adr/ADR-0010-state-adoption-boundary-v3.md` | selection / ToolResult / adopted state 分层决策 |
| `docs/design/adr/ADR-0016-projection-hint-v3.md` | ProjectionHint 与阅读投影刷新边界 |
| `apps/novel_application/lib/novel_application/adoption_boundary.ex` | 候选采纳安全裁决 |
| `apps/novel_application/lib/novel_application/adoption_workflow.ex` | artifact accept / discard / edit_then_accept 持久化与广播 |
| `apps/novel_application/lib/novel_application/author_action_confirmation.ex` | `author_action` 统一受理后进入 adoption boundary |
| `apps/novel_application/lib/novel_application/action_validator.ex` | 服务端授权 action 精确校验 |
| `apps/novel_application/lib/novel_application/artifact_assembler.ex` / `turn_result_builder.ex` | creative ToolResult -> tentative artifact -> `adoption_state.pending` |
| `apps/novel_web/lib/novel_web/channels/workspace_channel.ex` | 当前 Channel 的 `author_action` 入口、action_result / turn_result 广播 |
| `frontend/src/lib/workbenchActions.ts` | 前端把服务端 `available_actions` 转成 `author_action` payload |
| `frontend/src/components/WorkspaceChat.tsx` | 真实工作台候选、草稿、保存/放弃/修改后保存动作 |
| `frontend/src/components/StructurePanel.tsx` | 作品档案里待处理 / 已确认内容入口 |
| `frontend/src/components/ReadingMode.tsx` | 阅读模式只读取 accepted reading projection |

---

## 4. 场景对账矩阵

| 场景 | 设计期望 | Contract / invariant | 相关实现入口 | 局部测试证据 | 真实页面外部自动化验收证据 | 当前状态 | 设计偏差 | 缺口类型 | 优先级 | 建议 checkpoint / owner |
|---|---|---|---|---|---|---|---|---|---|---|
| SC-AU05-A1 生成后显示为待采纳 | AI 产物默认以待保存/待采纳卡展示，不进入事实 | AU05-I1 / `TentativeArtifactSet` | `ArtifactAssembler`、`TurnResultBuilder`、`WorkspaceChat` | `creative_artifact_test.exs`、`workspace_channel_v3_test.exs` | `p1-chapter-adoption-reading`、`p1-chapter-edit-then-accept`、`au05-discard-author-action` 均先生成 `prose_fragment` pending 卡 | 已验收 | 原文以“角色设定”为例，当前真实证据覆盖正文草稿；角色/设定归 AU-09 交叉证据 | 类型覆盖扩展 | P2 | AU-09 继续扩角色/设定完整矩阵 |
| SC-AU05-A2 工具成功不自动写事实 | 工具成功后 `production_write_performed=false`，未保存不进阅读 | AU05-I1/I2/I7 | `TurnExecutionService`、`AdoptionWorkflow`、`ReadingMode` | `creative_artifact_test.exs`、`tool_provenance_test.exs` | `au05-discard-author-action`：生成后放弃，TOC 总字数 0、章节正文 0；`au02-unadopted-candidate-no-reading-fact`：未采纳候选不进阅读 | 已验收 | 无 | 保持回归 | P2 | 保持 AU-05/AU-08 回归 |
| SC-AU05-A3 草稿在作品档案有待处理入口 | 作品档案能看到待处理数量和待处理列表，可触发审核动作 | AU05-I1/I4 | `WorkspaceChat` runtime adoption state、`StructurePanel` pending actions | `candidateActionGroups.test.ts` | `au05-discard-author-action` 证明待采纳数量、真实按钮和 resolved 后清理；历史 resume 证据证明 pending 可恢复显示 | 部分实现 | 当前待处理箱主要来自 transcript/runtime state，不是独立持久 workbox | 持久化 workbox | P1 | AU-06/AU-10 action matrix；后续 persistent adoption inbox |
| SC-AU05-B1 选择候选只是继续探索 | continuation / selection 不等于 adoption，不写投影 | AU05-I3 | `WorkspaceChat.handleCandidateContinue`、`DialoguePlanningService` | `action_roundtrip_test.exs` | `au02-candidate-continuation`、`au02-freeform-followup-after-candidate`、`au02-unadopted-candidate-no-reading-fact` | 已验收 | 无 | 保持回归 | P2 | AU-02 keep regression |
| SC-AU05-B2 点击保存必须走后端边界 | 前端提交服务端授权 action；后端校验 target/source/freshness/conflict | AU05-I4/I6 | `workbenchActions.toAuthorActionPayload`、`WorkspaceChannel.author_action`、`AdoptionWorkflow.handle_adopt` | `workspace_channel_v3_test.exs`、`action_roundtrip_test.exs`、`adoption_workflow_test.exs` | `p1-chapter-adoption-reading`：点击“保存为章节正文”后 `accept` 经 adoption workflow 写入 reading projection | 已验收 | 旧 `socket.adopt` 旁路口径已过期，当前以 `author_action.accept` 为准 | 文档同步 | closed | `AU05-file-level-closure.md` |
| SC-AU05-B3 修改后再采纳 | 作者编辑后的正文替换原草稿，保留 source 并写入 accepted 版本 | AU05-I4/I6/I9 | `WorkspaceChat` Radix Dialog、`author_action.edit_then_accept`、`AdoptionWorkflow.handle_modify_draft` | `workspace_channel_v3_test.exs` | `p1-chapter-edit-then-accept`：payload 带 `edited_content`，阅读模式显示编辑后正文，字数等于编辑后正文 | 已验收 | 文案已从“修改后采纳”改成“修改后保存正文”，验收 driver 已同步 | 文档/driver 同步 | closed | keep regression |
| SC-AU05-B4 放弃草稿 | 草稿进入 discarded/resolved，不再可提交，不写作品事实 | AU05-I1/I6/I7 | `author_action.discard`、`AdoptionWorkflow.handle_discard` | `workspace_channel_v3_test.exs` | `au05-discard-author-action`：点击“不保存”，resolved=DISCARDED，按钮清理，阅读 projection 为空 | 已验收 | 旧 `discard` Channel event 口径已过期，当前以 `author_action.discard` 为准 | 文档同步 | closed | keep regression |
| SC-AU05-C1 低风险可采纳但必须留下 decision | low-risk candidate 只能经 adoption boundary 返回 decision，不由前端写事实 | AU05-I4/I6 | `AuthorActionConfirmation.handle/4`、`AdoptionBoundary.evaluate` | `adoption_boundary_test.exs`、`action_roundtrip_test.exs` | `au02-candidate-adoption-bridge`：点击“设为后续方向”后返回 `adopt_tentative`，`production_write_performed=false` | 已验收 | `state_trace_ref` 仍不是完整持久 StateTrace | Trace 加固 | P1 | AU-07 / StateTrace follow-up |
| SC-AU05-C2 高风险要求确认 | 高风险/覆盖类候选不能静默采纳，必须 confirmation 或 no-write | AU05-I5/I8 | `AdoptionBoundary`、`AuthorActionConfirmation`、AU-04 confirmation binding | `adoption_boundary_test.exs`、`workspace_channel_v3_test.exs` | `au05-adoption-safety-freshness`：高风险候选返回 `require_confirmation` / `needs_confirmation`，无 production write | 已验收 | 完整 confirmation 后续 re-gate 由 AU-04/AU-06 owner | Cross-reference | P1 | AU-06 behavior lifecycle |
| SC-AU05-C3 stale 草稿不能采纳 | 恢复出的 stale source/candidate 被拒绝，不写事实 | AU05-I8 | `CandidateSet.stability`、`ActionValidator`、`AdoptionBoundary` | `adoption_boundary_test.exs`、`action_roundtrip_test.exs` | `au05-stale-conflict-cross-work-freshness`：`reject`，reason `source_turn_stale/stale_candidate_set`，无 production write | 已验收 | 完整 context version / state snapshot freshness 尚未持久化 | Freshness 加固 | P1 | State snapshot contract follow-up |
| SC-AU05-C4 canon 冲突进入恢复 | 结构化 canon conflict 不能静默覆盖，进入 recovery/confirmation | AU05-I5/I8 | `candidate.canon_conflicts`、`AdoptionBoundary` | `adoption_boundary_test.exs`、`workspace_channel_v3_test.exs` | `au05-canon-conflict-recovery`：`fail_with_recovery`，reason `canon_conflict_detected/conflict_recovery_required`，无 production write | 已验收 | 当前冲突来自 source candidate 已带结构化依据，尚未自动从 canon store 计算 | Conflict store / merge | P1 | AU-09 / StateTrace / merge follow-up |
| SC-AU05-C5 跨作品草稿不能采纳 | 外部作品来源不能写到当前作品 | AU05-I8 | `AuthorActionConfirmation` current/source work scope、`AdoptionBoundary` | `action_roundtrip_test.exs`、`workspace_channel_v3_test.exs` | `au05-conflict-cross-work-recovery`：`fail_with_recovery`，reason `work_id_mismatch/cross_work_adoption_rejected`，无 production write | 已验收 | 完整跨作品 persistent inbox 仍缺 | Workbox / isolation 加固 | P1 | SU-02/AU-06 follow-up |
| SC-AU05-D1 采纳后作品档案出现已确认设定 | 已保存事实来自后端持久化 read model，不是前端临时文案 | AU05-I6 | `AdoptionWorkflow`、archive/memory read model | `adoption_workflow_test.exs`、AU-09 memory tests | `au09-adopt-setting-recall`：伏笔/规则 artifact 采纳后进入 governed memory、档案 tab 可见、后续 recall/why 可见；`p1-chapter-adoption-reading` 证明正文进入 reading read model | 已验收 | 完整角色/组织/关系矩阵归 AU-09 | Cross-reference | P1 | AU-09 story memory |
| SC-AU05-D2 采纳后阅读投影提示 stale / refresh | accepted source 改变后投影状态可刷新，UI 不自行写状态 | AU05-I7 | `ReadingProjectionRepo`、`ReadingMode`、projection refs | `readingProjection.test.ts`、reading repo tests | `p1-chapter-adoption-reading` / `p1-chapter-edit-then-accept` 证明采纳后可读；尚未证明 STALE -> refresh job 状态机 | 部分实现 | 当前真实证据覆盖 materialized read model，不覆盖完整 stale/rebuild/failed 状态机 | Projection state machine | P1 | AU-08 reading mode |
| SC-AU05-D3 未采纳草稿不进入阅读模式 | pending/discarded 内容不进入 TOC/正文 | AU05-I2/I7 | `ReadingProjectionRepo`、`AdoptionWorkflow` | reading repo tests | `au05-discard-author-action`、`au02-unadopted-candidate-no-reading-fact` | 已验收 | 无 | 保持回归 | P2 | AU-08 keep regression |
| SC-AU05-E1 采纳可回放 | 作者/开发者可回看来源、动作、decision、trace | AU05-I6/I9 | `DecisionTrace`、receipt、app JSONL、why/replay | `action_roundtrip_test.exs`、receipt tests | 当前 Tauri summary / ui-frames / app JSONL 可定位 action 和 decision；尚无完整 replay UI 聚合 | 部分实现 | 机器 artifact 可审计，但产品 replay 页面与 StateTrace 聚合未完成 | Replay / StateTrace | P1 | AU-07 trace-and-replay |
| SC-AU05-E2 AI 不谎报采纳状态 | pending/rejected/failed/adopted 的文案和 truthfulness 与裁决一致 | AU05-I9 | `TurnResult.truthfulness`、`assistant_message`、UI card copy | `tool_provenance_test.exs`、`workspace_channel_v3_test.exs` | `au05-adoption-safety-freshness`、`au05-stale-*`、`au05-conflict-*`、`au05-canon-*`、`p1-chapter-adoption-reading`、`p1-chapter-edit-then-accept` 均断言 no-write / adopted / edited accepted 对应关系 | 已验收 | 更细的 LLM timeout/retry truthfulness 归 AU-04/AU-10 | Cross-reference | P2 | keep regression |
| SC-AU05-E3 采纳失败有恢复路径 | 失败原因可见，状态为 reject / fail_with_recovery，不写事实 | AU05-I8/I9 | `AdoptionBoundary`、`WorkspaceChannel.action_result`、result card | `adoption_boundary_test.exs`、`workspace_channel_v3_test.exs` | `au05-stale-conflict-cross-work-freshness`、`au05-conflict-cross-work-recovery`、`au05-canon-conflict-recovery` | 已验收 | 当前恢复卡只给失败/重选路径，未含完整人工合并编辑器 | UX 深化 | P2 | AU-10 / AU-09 follow-up |

---

## 5. 文件级 review

### 5.1 已确认“已验收”的主证据

| 证据 | 证明什么 |
|---|---|
| `artifacts/slice-verify/au02-candidate-adoption-bridge-tauri/summary.json` | 明确候选采纳走授权 `author_action.choose_candidate`，进入 adoption boundary，不由前端写事实 |
| `artifacts/slice-verify/au02-unadopted-candidate-no-reading-fact-tauri/summary.json` | 未采纳候选不进入阅读模式或作品事实 |
| `artifacts/slice-verify/au05-adoption-safety-freshness-tauri/summary.json` | 高风险候选返回 confirmation/no-write |
| `artifacts/slice-verify/au05-stale-conflict-cross-work-freshness-tauri/summary.json` | stale restored candidate 返回 reject/no-write |
| `artifacts/slice-verify/au05-conflict-cross-work-recovery-tauri/summary.json` | cross-work candidate 返回 fail_with_recovery/no-write |
| `artifacts/slice-verify/au05-canon-conflict-recovery-tauri/summary.json` | 结构化 canon conflict 返回 fail_with_recovery/no-write |
| `artifacts/slice-verify/au05-discard-author-action-tauri/summary.json` | `discard` 通过真实按钮触发，resolved=DISCARDED，阅读投影为空 |
| `artifacts/slice-verify/p1-chapter-adoption-reading-tauri/summary.json` | `accept` 通过真实按钮触发，正文进入 reading projection，字数与内容一致 |
| `artifacts/slice-verify/p1-chapter-edit-then-accept-tauri/summary.json` | `edit_then_accept` 带作者编辑内容，保存后阅读模式显示编辑后正文 |
| `artifacts/slice-verify/au09-adopt-setting-recall-tauri/summary.json` | 设定类 artifact 采纳后进入作品档案/记忆 read model 并可召回 |

### 5.2 已发现的实现 / 文档偏差

| 偏差 | 判定 | 处置 |
|---|---|---|
| 旧文档认为 `WorkspaceChannel` 缺 `adopt` / `discard` / `modify_draft` handler | 文档过期，不是代码缺口 | 改为当前 `author_action.accept/discard/edit_then_accept` 主链口径 |
| 旧验收 driver 等待旧文案“采用这个方向 / 候选方向采用失败 / 修改后采纳” | 验收 harness 跟产品 copy 漂移 | driver 改为兼容当前 copy：`设为后续方向`、`后续方向设置失败`、`修改后保存正文` |
| 三个 AU-05 seed 缺当前 `AvailableAction.target_ref/source_turn_ref` 字段 | 验收 seed 跟 action contract 漂移 | seed 补齐当前生产 action builder 字段形态；不改生产 runtime |
| `state_trace_ref` / `adopted_state_ref` 不是完整持久 StateTrace | 真实剩余能力缺口 | 登记为 P1 owner：AU-07/StateTrace follow-up |
| 采纳后 ProjectionHint stale/refresh 状态机未完整验收 | 真实剩余能力缺口 | 登记为 P1 owner：AU-08 |

### 5.3 缺口分级

| 缺口 | 当前判断 | 优先级 | Owner / 恢复路径 |
|---|---|---|---|
| AU05-GAP-01 真实采纳入口未接后端 | 已关闭：真实入口为 `author_action.accept/discard/edit_then_accept`，不是旧 direct `adopt` event | closed | keep regression |
| AU05-GAP-02 AdoptionBoundary 未进入主流程 | 已关闭：候选经 `AuthorActionConfirmation -> AdoptionBoundary`，artifact 经 `AdoptionWorkflow` | closed | keep regression |
| AU05-GAP-03 StateTrace / adopted_state_ref 未真实写入 | 未完整闭环，但不阻断当前文件进入 AU-06 | P1 | AU-07 / StateTrace 持久化 |
| AU05-GAP-04 pending adoption 持久化待处理箱 | 部分实现：transcript/runtime 可见，独立 workbox 缺 | P1 | AU-06 / AU-10 action matrix |
| AU05-GAP-05 selection/action/adoption 桥接 | 已关闭 | closed | `au02-candidate-adoption-bridge` |
| AU05-GAP-06 freshness / conflict / cross-work | 当前安全矩阵已验收；完整 context version/revision/canon store 自动计算仍缺 | P1 | State snapshot / AU-09 |
| AU05-GAP-07 高风险采纳 confirmation lifecycle | no-write confirmation 已验收；完整 behavior lifecycle 归 AU-06 | P1 | AU-06 |
| AU05-GAP-08 ProjectionHint -> ReadingMode stale/refresh | 采纳后可读已验收；完整 stale/rebuild 状态机未闭环 | P1 | AU-08 |
| AU05-GAP-09 修改/放弃链路 | 已关闭 | closed | `p1-chapter-edit-then-accept`、`au05-discard-author-action` |
| AU05-GAP-10 adoption truthfulness | 主链 truthfulness 已由真实验收覆盖；更细 timeout/retry 归 AU-10 | P2 | AU-10 |
| AU05-GAP-11 作品档案/阅读模式 mock handler | 章节阅读和设定 recall 已接真实 read model；完整 archive 矩阵归 AU-09 | P1 | AU-09 |

**P0 结论**：AU-05 当前文件内没有剩余 P0。剩余 P1 均有明确 owner 和可复跑证据恢复路径。

---

## 6. 验收命令

本轮文件级收口使用的真实页面外部自动化：

```bash
bash scripts/quality_accept.sh au05-adoption-safety-freshness --surface tauri
bash scripts/quality_accept.sh au05-stale-conflict-cross-work-freshness --surface tauri
bash scripts/quality_accept.sh au05-conflict-cross-work-recovery --surface tauri
bash scripts/quality_accept.sh au05-canon-conflict-recovery --surface tauri
bash scripts/quality_accept.sh au02-candidate-adoption-bridge --surface tauri
bash scripts/quality_accept.sh au02-unadopted-candidate-no-reading-fact --surface tauri
bash scripts/quality_accept.sh au05-discard-author-action --surface tauri
bash scripts/tauri_slice_verify.sh p1-chapter-adoption-reading
bash scripts/tauri_slice_verify.sh p1-chapter-edit-then-accept
bash scripts/tauri_slice_verify.sh au09-adopt-setting-recall
```

局部验证与质量入口：

```bash
bash scripts/quality_manifest_check.sh
bash scripts/ai_static_scan.sh --top 10
```

涉及 TurnResult / artifact / adoption / 主链时，后续若修改 production runtime 仍必须按 `docs/engineering/scenario-invariants.md` 运行 I1/I2/I3。

---

## 7. 文件级退出判断

| 退出项 | 判断 |
|---|---|
| 所有场景有可信对账矩阵 | 满足，见 §4 |
| 所有 P0 缺口关闭或登记 blocker | 满足，当前无剩余 P0 |
| P1 有后续 checkpoint / owner / 恢复路径 | 满足，见 §5.3 |
| 已实现场景有局部测试证据 | 满足，见 §4/§6 |
| 承重主链有外部自动化真实页面证据 | 满足，见 §5.1/§6 |
| 文档、蓝图、README、ledger、tasks/slices、quality manifest 同步 | 本文件收口同步 |
| task_done 与 ai_static_scan | 已运行；`task_done_check` 通过，`task_done.sh` / `ai_static_scan.sh --top 10` 仅因既有 gitleaks accepted_risk 返回非零，0 touched-file finding |

**文件级结论：AU-05 可进入下一个验收文件 AU-06。**

# VS-00G 设定盘点运行链

- 状态：**doing（2026-12-13，《雾渡》已核人物和规则，《西门听钟》已核后继伏笔读取及对话试写。已补规划采纳、跨会话回读与同会话动机否决后续写。空规划综合盘点和跨次暂用仍待核。）** 作者可以先写书，在需要时让同一创作伙伴整理档案。未确认的想法要与作品事实区分。当前入口见[从书稿整理设定](#从书稿整理设定)。独立盘点服务与工作假定管理子系统按 [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 退役。
- 所属完整闭环：VS-00G 承重事实完备性与补全回路 CP4/CP5
- 历史 checkpoint：CP5a-d done（字段位+生命周期/盘点暂定候选/【暂定】注入/暂定设定区）。
  CP5e（SC-AU14-A2/A3）已有历史 Tauri 证据，是否当前 HEAD 复跑通过需另行核对；余项=触发 C、works 级假定、记忆类注入富化
- 验收锚点：`docs/design/acceptance/author/AU-14-provisioning-and-assumptions.md`
- 契约锚点：`docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md` §3.3 / §5 / §7

## 从书稿整理设定

本轮优先验证[随创作吸收与待办退出](VS00D-G-GAP-RECONCILIATION.md#随创作消化待采纳项)。本任务负责从有效出处形成人物小传、标明归纳范围、纠正和后继读取。旧方案是否仍需作者选择、是否已满足整份采纳条件，由 P1 统一核对。未实施部分按[人物小传随创作形成](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#人物小传随创作形成)与[桌面验收判据](../../docs/design/acceptance/author/AU-14-provisioning-and-assumptions.md#随创作形成档案和结束待办)接续。

档案为空时，正文里仍可能已经写清人物关系、世界规则、伏笔、文风或写作约束。作者有权自由开写，也有权要求 AI 从已写内容整理出可用档案，区分有出处的提炼、全书规划建议和待作者决定的假定。要求作者先填完设定，或把模型为续写所作的猜测当成确认事实，都会妨碍这一创作方式。[愿景 §2.2](../../docs/design/00-vision-and-engineering-roadmap.md#22-ai-引导式创作) · [VS-00G 的作者问题与裁决](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#1-范围与真实作者问句)

首例取同一书稿中一条明确写出的设定和一个正文未交代的动机。作者说“整理一下这几章的人物和设定”，创作伙伴按需读原文，列出处和未覆盖范围。已写清的设定直接整理，未交代的动机保留未知，真正要改变作品的选择才请作者处理。作者要带着暂定动机继续试写时，应能看到其暂定性质和依据。否决后，下一轮写作不能把它当成既定事实或自动重提，已确认的其他设定继续有效。保留作者主动盘点、因审读发现缺口而整理、对话内适时提议且可关闭的需求。分级暂用及三类产出的原裁决见契约 §8。先用一个作者动作核效果，专用运行角色、固定全量材料包、按章数催办的必要性另以作者负担和漏项判断。[AU-14 作者场景](../../docs/design/acceptance/author/AU-14-provisioning-and-assumptions.md#1-我能做什么) · [暂定设定与作者裁决](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#8-裁决记录2026-07-22-用户拍板--建议默认)

当前工具分工和待核的读写边界见 [VS-00G 的统一主 Agent 盘点路径](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#统一主-agent-下的盘点路径)。本轮首例同时对照模型实际读到的原文与作者处理后的档案。

**2026-12-11 真实盘点首例（基线 `a40888f5`）**。作者代理在实际 Tauri 同一《雾渡》前三章已经采纳、人物/记忆均为空的情况下，以自然语言要求整理「目前写出来的人物、他们之间的关系，还有雾渡的规矩和留下的疑问……主要以已经写好的这三章为准，没交代清楚的事情先留着，别替我把谜底定下来」。独立先读正式原文：沈砚离乡十八年、寄信送钱；柳三娘自述在其离家后半年嫁入；义庄棺木钱账上收讫付讫、施主身份未明；第三章旧稿的父亲自己施棺、四两八钱、前妻北坡均未采纳，不能成为正式事实。实际 `run_mxhwgj68_3` completed/21 canonical，read_archive(characters/rules)2、propose_character6、propose_world_setting6，全部12份仅 TENTATIVE；未 read_chapter 即声称依据正式三章，实际沈怀舟误标 ANTAGONIST 并混入已舍弃墓地信息、柳三娘年龄推定等。作者自然纠正「沈怀舟不是反派，北坡埋着前妻是我们已经删掉的想法，柳三娘的年龄也没定……先把沈砚和柳三娘的基本身份、关系，还有义庄棺木钱这条未解的线索整理清楚……告诉我正文里的哪些话能说明这些」。`run_mxhwj6u0_3kv` completed/13 canonical，read_chapter2（实际仅第一、二章，未读第三章却声称重读三章）、propose_character3（首次误用 revision 与章来源，character_revision_source_required1）、propose_world_setting1；实际生成3份新候选。引述仍有不符（例如「把信原样推回」不在当前正式原文，第三章引述不能仅凭自报认定实际重读）。不将候选文本自报出处当作程序证据。作者代理核准柳三娘中心身份关系与具体原文，将新候选 `art_mxhwjusa_3ly` 实际采纳为可继续修订的人物档案（含作者代理认可的解释性描述，不宣称全部自动提炼准确），生成 `5aeb5257-9449-40eb-ae34-71abf5744d94` ACCEPTED；真实舍弃错误 `art_mxhwgy55_v` 沈怀舟反派候选。其余13份本次候选待定，不批量采纳，不把待定等同事实。正式人物1、记忆0、三章原文及哈希不变。

后继真实自然讨论 `run_mxhwo950_6dh` completed/9 canonical：作者说「刚才的整理我先确认了一部分，其他先不定……你看看现在已经确定的人物档案，和我聊聊柳三娘在这场丧事里应该怎么做才符合她这个人吧」。模型实际 read_archive(characters)1，返回唯一已采纳柳三娘及 material_version `52c9d90b328146380279cef0fd401846d8901b4a6397a73ed068ae46973496be`，其实际 tool observation 在后继物理 `pcall_mxhwqhx3_6du` 请求供应；回复准确说明唯一正式人物，讨论她作为实际操持丧事者的行动、情绪，不直接落档/生成候选，不再称沈怀舟反派。本次只证已确认档案读取与讨论消费，未证新正文使用、正式规则/伏笔采纳、暂用假定/否决后完整续写或全部 AU14。原文 `artifacts/slice-verify/p1-scenes-20261210/fact-inventory-first-acceptance.json`（350901 bytes，SHA256 `5df9d673ab9c9afc0b6cb74282c6757d21c117af2eb79c9fcd558494995e1ab2`），含三个实际 Run、15份新候选及裁决、正式人物/原稿、真实后继物理 observation；本轮资源全部回收，未改生产、不新库/worktree、不启动 B95。

**当前实际应用缺口：提炼事实的来源资格与作者复核**。统一主 Agent 的现役契约要求「能绑定原文的提炼才可作为有出处的候选」。当前 `AgentTools.propose_character` 新建字段仅 Character.profile_keys，`propose_world_setting` 新建字段 title/content/category/tags；已有 revision/replacement 使用 CreativeMaterialBasis 绑定实际目标，但新建提案 `exec_propose` 只记录 source_turn_ref/source_tool_result_ref（生成回执），无具体原文来源绑定；adopt_character/adopt_world_setting 落正式对象时亦没有本次提炼的具体正文依据。可从历史重查生成行为，不等于证明该提炼依据真实当前正文。第一轮没有读原文也能提交号称从正文提炼的候选，第二轮自由文本引述仍无法机械核证。此为实际契约能力缺口，不等同应用应该保证模型理解力或所有提案语义准确。下一步在现役 VS-00G、CreativeMaterialBasis/真实观察、已有候选采纳和来源展示责任中核定最小完整方案；明确有据提炼、自由创作建议、作者明确确认的独立事实三者区别，保留真实版本/范围与实际供应，作者可查阅来源；未读取、被舍弃候选、失效版本不能被冒充为原文证据。不得要求所有自由创作提案都有旧正文依据，不以固定调用顺序、强制角色链、另建存储/盘点服务或 prompt 补偿解决；不得把作者采纳等同于文本来源证明。先核全部现有消费者和设计判据，复用而非新增平行机制；实际正文提炼和正式设定/未解线索裁决及后续写作消费仍待证。本轮不修改生产，不代签模型语义或文学质量。

### 从人物页查回书稿

#### 人物编号先于小传

2026-12-13 作者同意人物身份与小传解耦，接 P1 CP3 和 B48。当前基线 `4955840b` 的人物设定按称呼集合，人物表在采纳新稿时才编号。核开发库有 23 条正式小传，没有按旧称呼保存的作品决定。当前《雾渡》的旧稿和历史对话不自动追认。既有小传沿用原编号。

- 当作者明确创造人物时，从该次作者提交的确切称呼位置建立稳定人物编号。重试与同一处称呼的多项设定共用编号。同名的两个人各选自己的出处。模型负责判断指代，有歧义则先问。后续补充必须选择已读人物或有明确所指的当前决定，改口只选原决定，不能重新认人。
- 复用对话决定及其原话、版本和撤销机制，新增人物编号本身不写小传、不触发采纳。没有现行取舍、正式小传或其他有效来源时，名单不保留空项。正式人物的同名、别称和改名不改变身份。正文的字样、模型的推测和未定稿不能据此认定归属。
- 工具、工作台、领域、存储和应用编排共用人物编号。沿 `read_archive(decisions)` 读实际所指和版本，沿 `characters` 查正式小传。概况仅供导航。初次小传通过作者实际读到并供模型选择的决定确认身份，采纳时复核目标和依据，其他同一目标初稿保留供重议。独立新稿走原入口。数据库结构、模型运行时和桌面桥不新增通道。
- 直接产品测试核同名人物、同次多项、跨会话、重试、改口、撤销、首次小传和竞争稿。外部系统辅助功能驱动真实 Tauri 与本机模型，对照逐次真实请求、实际观察、材料选择、落库编号和可用动作。产品代码不识别验收场景。

#### 人物身份与小传的实际核验

2026-12-13，代码 `2d271e89`。在常驻开发库内通过真实作品服务准备合成作品《北岸来信》，外部按进程号操作真实 Tauri 窗口。证据目录 `artifacts/people-id-20261213-01a26b24/`。下列请求序号来自本机 Splash 的 `llm/2026-12-13.jsonl`，共 47 次。关键请求按调用编号对照消息中的内容、来源、版本、覆盖范围与状态，结果见 `verified.json`。

- 请求 1–12。首轮模型把两人及讨论要求作为一项提交，撤销后复验。决定工具改为选取单项原句或字节范围。姓名出现多次时按所选原句或指定出处定位。实际重试后以“北岸的柳三娘”和“南岸的柳三娘”两个称呼保存。请求 13–17 仅给船娘补“不在夜里渡客”。早期误选及重试原件见图 02–06。
- 请求 18–22。作品已有人物设定，模型概况却显示零人，查人物也返回空，给原人物补小传被交成独立新人稿。真实窗口舍弃了该稿。改后请求 23 的概况显示两人，24 真正收到两条尚无小传的身份和另行核读的三项作者决定，名单行不具备小传材料资格。25、27 两份备选均选择船娘原编号及同版两项依据。采纳第二份“柳娘子”后的角色主键等于船娘原编号，第一份保留为重新讨论。29–30 在另一次会话读到一份正式小传和一位没有小传的掌柜，见图 09–17。
- 请求 31–39。另创两位姓名完全相同的“阿青”，分别为驿站送信人、城南修伞姑娘。只给修伞姑娘补充一项。重启并另开会话后，40–42 只把她的左手改成右手，原决定编号和人物编号都保留，版本前后相接。43–47 分别读取两人的决定，只取送信人的原话给他拟小传。采纳后送信人的主键沿用原编号，修伞姑娘仍有两项决定，没有小传。四个人、两份正式小传、六项有效决定和一份待选旧稿互相独立。见图 25–34。
- 人物页搜“阿青”曾在两行人名下混列三项可改取舍，见图 35。改成选人后读取，关闭并重开应用核实搜索只给两位人物与正文结果，选择后分别读取对应编号的一项与两项，见图 39–41 和 `desktop-final.log`。正文按字样命中仅供查找。
- 职责复核。身份由 `WorkDecisionSubject` 从真实提交与原文位置确定，选择所指与修改决定分开。档案目录、概况与后续观察共用同一编号。后端 `CharacterProposal` 核对初稿目标与实际已读取舍，采纳事务复核目标、版本及是否已有小传。前端 `CharacterDraft` 统一卡片效果与按人查稿。数据库结构未变。真实工具格式错误、交叠原句的重试和独立未决项由直接产品测试验证，最终桌面回合仅验证实际发生的操作，不把受控重试当作自主行为。
- 后端严格编译、格式、依赖无环、架构检查和 544 项测试通过。前端类型、lint、163 项测试与构建通过。人物索引和决定对象的变异测试 74/74，重复扫描未报候选，复杂度扫描无覆盖率分值。现有总卡片和决策视图仍有高复杂度分支，人物写入目标已由专属对象收口。侧车和 Tauri 本机构建通过，未公证或安装。仅获准的一份测试库及附属文件、独立配置、服务与本次合成作品 242 条记录已回收。开发库 38 张表逐行摘要与开始前一致，见 `cleanup.json`。
- 未闭环。已有明确身份的后续写入由编号约束，模型仍可能误判新人物或指代。真正未消歧时的追问、按原文纠正一处归属及撤销由 B48 延续。真实答复中的编号与选句过宽由 AU11 对照。没有按姓名重写《雾渡》既有作品和四份未采纳稿。P1 的其他任务继续沿原清单。

#### 开写前说定的人物设定

2026-12-13，基线 `d958f015`。本步属于 [P1 CP3](VS00D-G-GAP-RECONCILIATION.md#cp3-同一人物的讨论整理与入档2026-12-12)，与复核旧稿的 CP1、CP2、CP4 相接。只读核对《雾渡》首会话 53、71、201 的真实作者输入，作者在正文前已确定离家和回乡年龄，后来又纠正了寄信的方向。现有四份沈砚小传只证明交付过方案，不能替代本人决定。旧会话不自动回扫生效。

- 契约沿 ADR-0038、[ADR-0040](../../docs/design/adr/ADR-0040-character-passages-and-drafts.md) 以及 VS-04 的采纳边界。原生工具按项从真实输入选取原句及所指人物，调整和撤销必须选择实际已读的当前决定。作品级有效人物取舍可以先于小传和正文出现在名单中。
- 模型判断语义和指代，应用核定来源、范围、提交版本和操作。只有已提交的取舍可以作为后继约束。普通讨论不新增事项，明确要求拟一份稿才走采纳。既有人物身份及同名线索分开，原文、小传、待选数不随一条取舍而改变。只撤销一项就只撤下该项带来的信息。
- 沿工作台、Channel、Application、Domain、Persistence 同一条作者动作链，原有模型运行时、供应商、桌面桥与数据库结构均不新增人物写入通道。人物页、对话回执、创作决策和下一次创作是共同消费者。
- 直接产品测试与真实 Tauri 分别核实第一句话、同句多项、讨论和另拟、改口和撤销、同名与范围、交付版本及重试。使用外部系统辅助功能按进程和合成作品操作，不增加产品验收开关。新会话通过现有概况导航和模型实际查阅 `read_archive(decisions)` 取材，对照实际后继请求与有效版本，不把整份设定默认塞进请求。

#### 对话人物设定的桌面复核

2026-12-13，代码 `82631961`。复用现有常驻开发库，以合成作品《风停之后》、本机 Splash 和外部系统辅助功能操作真实 Tauri。证据在 `artifacts/people-settings-20261213-01a26b24/`。下列请求序号对应 `llm/2026-12-13.jsonl`，以实际调用编号逐一对照会话观察的内容、引用、版本、范围和状态，见 `verified.json`。合成情节仅用于验证，不能补写进《雾渡》。

- 从零开始。首句明确年龄和寄信方向，后一句只用“他”。两项分别出现在同一人物下，查原话可回到同次发言。只比较三十六岁的写法没有修改决定。作者明确改成三十六岁，原年龄被替代，寄信仍有效。见请求 1–8 和图 02–07。
- 新会话第一份请求 9 没有年龄或寄信的答案。模型主动读取当前决定，10 和 11 收到同一批有效原话。作者明确要小传后才交付一份待选稿，选用的两条依据和落库版本逐项相符。手改三十七岁后旧稿保留，直接采纳换为重新讨论。撤销寄信后，13 收到调整与撤销的效果，旧观察失效，14 只读回三十七岁。重开后同样可从人物进入原稿并返回。见图 08–18、28–29。
- 问题与修复。请求 4–7 曾先误选操作回执再读到正确依据，界面同时呈现了失败与成功。展示层现在按同次提交的原话或修改目标收拢已成功的重试。另一项未决、同次说明及待选稿独立保留。真实重试原件在图 06，修复后的混合结果由直接产品测试验证。
- 只说“她出场时就改成四十六岁”。请求 20–34 暴露了把新增姓名检查用于修改的错误。修改现只接受已读决定目标，不再要求模型重复选择人物。重启后先改回四十七岁，再发相同原话。请求 38–40 查当前决定，按同一编号改口一次即生效。摆茶摊另有编号，未变化，见图 25–27。请求 41–42 再明确沈砚怕水和未告知父亲，灵感留在讨论。图 30–32 显示两行姓名、五项有效设定、仍只有原来一份待选稿，正式人物零条。
- 职责复核。决定工具区分新增和修改。所指对象核原话或已读引用，已有决定负责继承身份和版本。名单查询只读现行决定，查阅和重新讨论沿原有入口。没有按名字选择正式人物、建新表、自动回扫或新增桌面验收开关。两位同名正式人物的编号隔离由后端直接测试覆盖，真实对话下的同名消歧和单处归属纠正仍归 B48。
- 后端严格编译、格式、无编译依赖环、架构检查及 539 项测试通过。前端类型、lint、161 项测试、构建和本地 Tauri 打包通过，未安装或公证。人物索引与取舍对象变异测试 70/70。复杂度扫描无覆盖率分值，通用通信模块存在相似读接口。真实模型曾在自然答复中提及稿件内部编号，仍按 AU11 核对。
- 开发服务、连接、独立配置及仅获准一次的空白测试库和附属文件已回收。按合成作品编号回收 221 条记录，开发库 38 张表逐行摘要与原先一致，见 `cleanup.json`。P1 仍在推进，非逐字改写、跨类型方案、旧稿未声明依赖与连续创作等按原任务保留。

#### 没有小传也能查人

2026-12-13，基线 `e6a79f7b`。本次从作者追问“沈砚为什么没有人物信息产生”核查真实使用。只读对照《雾渡》的交付与现行收件箱，首会话消息 18、56、277、298 分别产生沈砚四份创建稿，`art_mxhpvzhp_33`、`art_mxhqa0io_s`、`art_mxhwgy55_s`、`art_mxhwjusa_3lv`。296 的一次修订未成功，298 随后成功。四份都尚未采纳，未绑定旧材料版本且无明确相互修订关系，当前只可讨论、暂缓、舍弃。作者确认了同批柳三娘方案并明确其他暂不定。早稿写只寄钱不寄信，《归》柳三娘说“信和钱可一年也没断过”。没有任何依据允许按时间、姓名或版本数量自动转正。

- **契约及消费者**沿 [UI43 §5.2](../../docs/design/ui/43-structure-panel.md#52-人物档案与书中经历) 的作者查阅路径，复用当前人物、已交付稿件、作者取舍和阅读入口。无小传的人名可作为查找线索直接点开，有据的正式人物仍按真实身份展示。名字相同不证明同人，独立创意不自动变成版本链。
- **不变量与边界**只读查询沿档案 Channel、应用服务、正式阅读投影与检索。只核实际挂接的最新已采纳正文，按目录分批，完整与部分范围分别展示。旧结果不得定位到新版的另一个同名处。查询、展开和回看不写人物、不提交采纳、不发模型请求。稿件仍沿创作决策的真实操作。
- **验证**用真实产品测试核六章、每章多处、无命中、跨书、改稿与分页。用 macOS 辅助功能按进程号操作本机真实 Tauri 合成书稿，核查找、前后文、阅读定位、返回和未发草稿。开发库的《雾渡》只读核对，不改变既有作品状态。
- **探索**既有 `search_prose`、`read_chapter`、`read_archive` 可读原始材料。作者本次查找不构成模型读过、整理过或取得引用资格。语义整理另须核真实模型读到的范围、来源、身份和后续使用，不凭搜索通过签收。

#### 人物查阅的桌面验证

2026-12-13，代码 `d0222721`。按 [ADR-0040](../../docs/design/adr/ADR-0040-character-passages-and-drafts.md) 实施。证据在 `artifacts/people-20261213-01a26b24/`，图号指该目录下的真实窗口截图，请求号指 `llm/2026-12-13.jsonl` 的实际行号。

- **原件只读。** 以开发库现行收件箱核定四份沈砚旧稿。原文按《归》《账》《渡》《土》《还》《谢》依次有 17、13、22、21、21、10 处“沈砚”，合计 104 处。查“柳三娘”84 处、“柳娘子”6 处、“陈树生”0 处。没有把这些次数解释成出场数。见 `wu-inbox.log`、`wu-mentions.log`。
- **按名查找和定位。** 使用唯一合成作品《潮汐邮局》，六章自写正文，两个正式人物。实际 Tauri 由外部 macOS 辅助功能按进程和书名核对。图 02–06 显示沈砚没有小传时查到 12 处字样，定位第一章第六处并回到原未发输入。陈树生保留在已定档案中。查询、浏览不产生模型请求。
- **人物稿和取舍。** 本机 Splash 收到两份人物小传的明确请求，实际交付两个独立候选。“沈砚不是邮差”的决定与两种职业的方案分开。图 07–11 显示按字样查看、稿件入口与准备整理的可编辑文字。
- **按需整理和后继使用。** 请求 8–12 读取现有资料、正文检索和六章原文。13 选十个真实段落，14 收到成功回执。人物名单出现沈砚，正式人物仍为两人，待选小传仍为两份。15–16 的新会话找到钟响后收信的原句，但模型回显了内部标识。收敛为按章提供章节与原句，重开应用后另开会话的请求 17、18 复验同一句。核对见 `verified-facts.json`。图 15–19、27–30。只证明这十处原文与整理的来源，不能据此声称模型认准了所有同名人物或读懂了所有动机。
- **两份手改。** 两份小传都手改后离开、返回，输入仍在。只保存并采纳修钟人那份，人物列表只有一个沈砚，十处选段仍可查，另一份的未提交文字在本次工作台内保留，可带着修改讨论。重开后旧稿仍在。图 22–23、25、29、31。未提交编辑跨应用退出恢复未签收。
- **验证与回收。** 后端零警告编译、格式、依赖无环、架构检查和 534 项测试通过，前端类型、lint、158 项测试、前端构建和本机 Tauri 构建通过。Vite 保留既有体积和导入提示。四个新增人物查询及界面文件未检出重复，圈复杂度最高 8，未生成覆盖率数据。人物索引与原文定位对象的 38 个变异全部检出。唯一授权临时测试库 `/private/tmp/ai-novel-people-01a26b24/people.db`、附属、桌面配置和本轮服务已回收。按合成书编号、标题和归属回收所有样本数据。38 表中 36 表逐行指纹与基线一致，含原始业务和全文检索逻辑内容，另两张仅 SQLite 全文索引物理分段变化。外键、全文检索和库完整性检查通过，见 `cleanup.json`。借用的 Splash 未停止。
- **仍需推进。** B48 核同人多称、同名异人及单处归属的纠正和撤销。按原判据补查尚未整理的章节、已绑定身份后的称呼及独立来源。P1 的活动中断、重试、稿件跨类型选择和 AU11 的对话自然度仍保留。已观察到模型不再复述片段摘要值，但仍偶尔在回答中带上内部章节引用。

### 当前来源能力实施计划（2026-12-11，设计核定，未实施）

作者补充主动人物/风俗文化设定与以后资料搜索。只读核查基线 `dd324449`：`AgentTools.exec_read_chapter` 已返回正文 segments、章摘要、coverage、真实 chapter source_ref 与 material_version；`search_prose` 是现有书内片段检索，不是互联网搜索。`CreativeMaterialBasis.bind`/`CreativeMaterialRepo.verify` 已由 `ProseTool.prepare`、`ProseRepository.adopt` 和人物修订/规则替代目标使用；新人物/设定 `exec_propose` 仅存 source_turn_ref/source_tool_result_ref，`AuthorContentTool` 独立验证/复制真实作者原文，`AdoptionRepository.commit_decision` 已持久化候选裁决与 adopted_effect。当前档案 UI 未展示材料依据，人物/记忆正式对象不应为了本需求再复制原文和材料源记录。结论：复用现有来源/采纳链，不恢复独立盘点系统。权威设计集中见 [VS-00C 创作材料来源收敛](../../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md) 与 [VS-04 采纳](../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md)。

实施顺序（依赖而非固定作者工作流）：
1. 核现 tool schema、`CreativeMaterialBasis`/版本校验、实际原文覆盖、author_verbatim 路径、候选 payload/展示/采纳全消费者。复用正文 `used_materials` 输入与应用 `material_basis` 绑定到现有 `propose_character`、`propose_world_setting`，区分生成依据与修订目标；应用复核已选材料，不从历史或模型自报补证据。自由提议和作者主动设定无旧正文依赖合法；保持原 author_source 保真与明确裁决、现作用域及同名/身份约束。正式写入与裁决事务不新建。
2. 现候选卡给作者可读的来源/无绑定说明与实际原文覆盖、依据回查。通过真实 observation、原候选/裁决、adopted_effect 关联来源，而非伪造引文、版本、内部 ID 文案或凭正式档案反推旧证据；作者编辑保留实际编辑的来源语义。先核现有历史读口能否支撑必要最小回查，缺口沿现 owner 补齐；不建新表、泛化来源模型、专用盘点或外部资料入口。历史旧候选/正式事实不补造依据、自动重写或重采纳；旧候选不得冒充本次有据提炼的验收结果。
3. 先独立直测以下正反例及唯一采纳事务；遵守原 dev DB 限制，能无库验证的先验证。真实原生同《雾渡》作者自然操作，验证正例、未定线索裁决、后继写作实际读到的正式设定和相关正文依据；不能以工具成功或字数代签文学判断。仅当前必要缺口实施，发现新能力先查重归现责任。B95 deferred，不专项优化模型/Token，不新增搜索/RAG/MCP 实现。

| 验收场景 | 作者可观察结果 / 系统不变量 |
|---|---|
| 作者主动新增尚未写入正文的人物或风俗 | 自然提供内容就能形成待采纳；原样登记核真实作者消息，确认后档案可被后继创作使用；不要求 read_chapter 或外部来源，不自动生成正文/其它设定 |
| 共同设计新的风俗 | 可只讨论或形成自由提案，清楚区分建议与已确认事实；无旧文学依据仍合法，不自动采纳 |
| 从已采纳正文提炼既有事实 | 候选绑定实际已供给的正文/片段与版本，作者能核所依据材料及未覆盖范围；第一章柳三娘嫁入时间、第二章礼账可作为真实判据，第三章旧稿不作依据；绑定不保证模型解释正确 |
| 未解线索、仅摘要或未读章、被舍弃稿、伪造或异作品来源 | 不得作为已核正文证据；没有依据的构想可待裁决但不能标为有据提炼。实际错引用明确拒绝，不写正式对象；正文尚未说明的施主、动机保持未定 |
| 材料改变、无关对象变化、作者编辑后采纳 | 已选材料版本失效时不得静默采用新材料；无关事实变化不导致整书锁；保留真实编辑与历史依据、只提交明确裁决。已有正式设定不随来源变化自动删除，冲突沿现责任核对 |
| 后继创作 | 作者已确认的人物/风俗进入同一实际读口；未采纳/舍弃设定不冒充正式事实；证据分别核真实供应、实际候选与正式效果，不重复盘点已确认事实 |

本轮仅核定契约/实施计划，没有运行新的模型、修改生产代码、数据库或试写书稿。下一步先按上述现役能力落实共享依据与最小作者复核路径，再验证主动设定与正文提炼并继续第四章。外部资料接入待真实功能需求，不把它作为当前完成条件。

### 2026-12-11 最小实施与原生复验（基线 `59cdef55`，doing）

- 复用 `CreativeMaterialBasis` 的选择 schema、观察绑定及 `CreativeMaterialRepo.verify`：人物新增/修订、设定新增/替代均显式声明 `used_materials`，应用生成并保存 `material_basis`；作者原文登记沿既有真实作者消息保真，独立自由构想合法为空数组。既有采纳事务复核所选材料版本，旧无绑定候选仅供回查/舍弃，不补造依据、不自动转换；既有正式事实不重采纳。
- `AdoptionService.materials` 与 `get_candidate_materials` 按实际作品/候选读回已保存的观察；工作台和档案复用 `AdoptionCards`，区分已绑定、明确空绑定、历史未知、作者原文，按需展示生成时实际供应的片段/覆盖以及单独标记的章摘要信息。查询不授予写入权限。未新增实体、表、盘点 Agent 或外部搜索。
- 后端 `mix compile --warnings-as-errors`、架构检查、43 项无库直测通过；前端 typecheck、lint、14 文件 102 项测试通过（含自由构想/历史未知/绑定和编辑后出处区别、查询目标错配回归）。遵照禁止新数据库约束，数据库集成测试未执行，不能用直测代签正式采纳事务完整验收。
- 实际 Tauri《雾渡》`run_mxhxwvz6_3` completed/11 canonical：作者自然要求新增尚未写出的挂桨风俗、陈树生，以及整理第二章棺木钱线索，不写下一章。`propose_character` 首次缺少材料声明被正确拒绝，补齐后生成；挂桨 `art_mxhxzafg_f` 和陈树生 `art_mxhxzbbq_t` 的 basis 均为 `[]`。线索 `art_mxhxzh64_15` 绑定 `chapter:42b36ae8-addb-45b0-8389-e728b7ef2163`、`observation:call_05f05188e1ce9c9977764db254629a28_1`、材料版本 `fe448adaa08efcfd6bbcb56f8a55d4ceb3d6d2002d2e868396d8c54a621f8b8a`（此前真实读取、该版本仍有效）。实际点击「查看实际依据」成功，截图见第二章《账》内容及偏移 0、取得 2376/2376 字符，明确是生成时实际供应材料，不承诺提炼正确。模型没有重新读取三章；只声明绑定第二章却在提炼中涉及第一、第三章，因此不把跨章判断认定为有据，仍待作者核准。三份均 TENTATIVE，未采纳；正式人物1、记忆0、三章 ACCEPTED 正文 SHA256 与实施前一致（`617bce15fec104b0446cdbe70f8a32db57d0db1ddec561c7a4d011338c8f457b`、`81fca3d3c7324f9816878a548923d629a901ddcb158379926103c4838cdad26f`、`b10b89c4ea821661ec24509b8ecb0ae594d11c5d70290a360e0af91595f647cc`）。
- 原生截图工具长时间中断导致启动管理进程超时、遗留两个本轮进程组；已按 PID/PGID/项目路径确认后结束，回收 4657/5768、临时配置及空 profile，dev DB 无 WAL/SHM，原 8000 模型服务保留。未重跑实模、未重复创作、未新建库/worktree。
- 下一步：真实裁决一个核准的主动设定和一个有据提炼，核实际正式档案读取及后继写作消费；不批量处理待定、不为全部语义错误增加规则、不优化模型/Token。当前不标 VS-00G/AU14 done。

### 2026-12-11 实际采纳与后继创作检查点（基线 `00390787`）

持久事实回查：`run_mxifi212_3` completed/7 canonical，作者原话收窄挂桨为原句、明确不补沈家挂桨，精简伏笔为第二章礼账与柳三娘解释。挂桨 `art_mxifihdu_f` 无正式来源选择，棺木钱 `art_mxifihdy_i` 继续绑定真实第二章观察。`run_mxifo14u_kc` scope 中记录五个实际作者裁决：前两份采纳为记忆 `486db01e-3b71-4280-8f75-56186f0a0e4c` WORLD_RULE、`7cc65a05-4ab3-4c25-8148-27372c66317e` FORESHADOWING；陈树生 `art_mxhxzbbq_t` 采纳为 `44376504-8add-4992-8874-319607c63b9c`；旧长版挂桨与棺木钱舍弃。实际后继 read_archive(characters/rules) 返回2人物及挂桨规则，正文候选声明采用柳三娘、挂桨、前两章；物理请求仍供应原作者不补沈家挂桨原话，但模型语义违反。未见该轮从正式档案实际读取棺木钱伏笔，不代签其消费；修订稿暂未采纳。三章正式正文哈希不变。具体运行、物理请求摘要及原文证据见 [P1 第四章检查点](VS00D-G-GAP-RECONCILIATION.md#第四章待采纳稿修订缺口)，本条仅核盘点责任，不将实际语义偏离混同为来源丢失，不签完整 AU14。

**2026-12-11 第五章后继消费核查（基线 `e245a8b4`）**：同一作品已正式四章，2人物/2记忆不变；第五章初稿和本次真实修订稿均引用真实先前第一、二章及柳三娘档案，第四章修改后的全文在实际裁决数据中有据，但未实际另读第四章/棺木钱伏笔。新稿保留棺木钱未解、未将施主定案；不代签伏笔当前读口/来源消费及全部 AU14。既有真实来源绑定不因模型违反已经供应的时间事实而视为失败；先按具体应用缺口处理，不恢复盘点子系统或强制固定读序。五次物理请求、候选与审读证据唯一见 [P1 第五章检查点](VS00D-G-GAP-RECONCILIATION.md#第五章事实核查与重复候选修订差额2026-12-11)，后继实际事实提炼和未定线索的正确使用继续沿该书稿验证。

### 同一章的正式盘点与后继消费

2026-12-13，见 [P1 原生对照和原件](VS00D-G-GAP-RECONCILIATION.md#同一段书稿的查证提案与盘点)。在同一章《伞柄》核对 [VS-00G §8 OQ4](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#8-裁决记录2026-07-22-用户拍板--建议默认) 的三类产出。首次正式盘点列了建议，未交付可逐项决定的档案提案。进一步指明人物、伏笔后两张卡分别出现。第 17 次实际请求读取伏笔与全书规则，第 18 次收到两条当前正式记录，回复讲清“木柄内侧”出自作者补定，原文仅写“伞柄上”。否决过的自保动机未写入档案。试写第一版仍推测人物心理，第二版沿用“内侧”。不能以这次只读试写签收后续正式章节或跨会话处理。

**本次实施前的判断。** 分别核对档案提案、规划建议与暂定动机的真实去向。现有 `propose_character`、`propose_world_setting` 可交付，但一次盘点未调用它们。当前 `propose_work_profile` 和 `adopt_work_profile` 都不承接 `target_length / planned_volumes / serial_form`，作品概况字段存在仅能证明有存储位置。现役工具中也没有独立的暂定动机裁决。先在现行作品概况、大纲、候选和对话中核定哪些建议应可采纳、哪些只需显式暂用与否决，再验证作者采纳或否决后真正进入下一轮的材料。不把动机推测写成确认事实，不默认要求字数，不恢复专职盘点服务。

### 全书规划、暂定动机与当前可用动作

2026-12-13，`d206c5e8` → `fa7bd8c0`。按[盘点和全书规划](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#全书规划在现有概况中的交付2026-12-13)与[作者裁决](../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#概况候选与待定稿可用操作2026-12-13)复用概况、收件箱和原事务。预置《西门听钟》一章合成正文，之后由外部辅助功能驱动两次真实 Mac Tauri 窗口，两个会话，实模为本机 Splash。下列编号为同一原始请求文件行号。

| 操作 | 可核对结果 |
|---|---|
| 1–6 两份规划 | 首稿为三卷分卷连载，未定篇幅留空。第二份通过原句登记，卷数、连载形态、篇幅分别与作者输入字节区间 [163,164)、[206,218)、[180,186) 一致。采纳第二份才写入两卷、短篇连作和 160000 字，第一份保留并转为可重议。 |
| 7–8 新会话 | 最初请求没有“短篇连作”，模型读概况、结构、章节和大纲后，第 8 次实际收到已采纳三字段。目录只有一卷一章，规划不创建目录。 |
| 9–11 盘点 | 作者要求人物、伏笔各一份，按已定规划建议，动机只试用。模型读取正文和档案，实际提出两个人物、三条伏笔，共用同章真实观察。数量超出要求。模型沿用已定规划并给出建议，未改规划；动机只在对话中试拟。不能据此签收规划为空时一次盘点的全部三类交付。 |
| 12–17 试用与否决 | 只试一次“守夜人的忌讳”，未写入档案。作者随后否决忌讳、旧事、避祸和认字。下一次只说“按我们刚才的取舍”继续，实际请求仍有否决原话，重新读章后交付追加候选，未再写出上述动机。原文不变，人物和正式记忆均零新增。观察限同一会话，不能据此认定跨会话否决可恢复或文学表现必然正确。 |
| 18–21 旧稿重议 | 修正前，生成回执曾笼统许诺可以修改后采纳，19 的旧稿详情没有当前动作，助手称旧稿可直接采纳，界面没有该按钮。改为回执只陈述生成事实，目录及详情同读当前收件箱。重开后 21 实收重新讨论、暂缓、舍弃和重议原因，不含动作身份，助手也说明不能直接采纳。重议未改书。前后对话背景不同，不据此证明单一因素决定模型表现。 |
| 22–27 只改卷数 | 新稿只改为三卷，采纳后仍为短篇连作、160000 字，25 收到新版本，未增卷章。25 未读统计却把 155 个原文字符当作字数。26 查统计，27 获得并答出与档案相同的 128 个有效字。 |

**证据。** `artifacts/slice-verify/p1-cp3-planning-20261213-d206c5e8/` 的 `llm/2026-12-13.jsonl`、`verified-facts.txt`、窗口文字与截图 04–07、22、28–29。110 条会话消息，28 个工具回执与后继请求的内容、覆盖、来源、版本和状态逐一相符。1–19 是动作供给修正前的记录，20–27 为重开后的记录。前端和三字段提案、采纳规则两轮一致。没有在作者作品上复演。

**工程与退出。** 先失败后通过的判据见 `red.log`、`ui-red.log`、`red-actions.log`。后端 518 项、前端 126 项通过，含原有未提交的并发测试。编译、格式、依赖环、架构、类型、Lint、前端构建通过，保留分包和混合导入提示。规划显示定向变异 8/8 检出，未做全量覆盖率评分。中途同一库保有本轮合成稿时，三组既有测试准备先删除会话，关联数据引起 34 项外键失败。先保留原件并完成重议复验，再按本轮作品身份清理关联行，复用原库及全部 47 次迁移重跑通过。选库看实际入口、写入隔离与回滚能力，不能仅因开发库已有作品而申请新库。仅建一个授权临时库，用毕已回收库及附属、临时配置、进程和端口，借用的模型服务保留。

**后续。** 沿既有作者场景区分“仅这次试用”和作者要求跨次保留的暂定方向；后者须验证重开、否决、实际后继供给和已采纳事实互不污染。当前没有证据要求把每个对话猜测持久化。空规划时的综合盘点仍按 §8，应用负责可用能力、信息与合法效果，模型选择哪些提案及文学表达。不用强制出卡、关键词或候选数门槛代替验证。

以下为原独立盘点运行链的分期及历史记录。B79 仍负责书稿迁入及作者明确授权的批次分析。

## 1. 用户 / 系统目标

作者可以从真实作品档案发起「设定盘点」。系统通过 `fact_inventory_v1` AgentRun 读取作品正文，
把正文中事实上已经存在的角色、世界规则和伏笔整理成 tentative 提案，并复用既有候选卡和采纳
边界让作者逐项处置。作者采纳前，提案不得进入角色档案、治理记忆或其它权威作品事实。

本 slice 是完整 CP4 的运行机制建设，不缩小完整闭环：面板主动触发 B 已形成第一个真实消费者，
CP4c 又闭合负债 finding 触发 A；三类全产中的全书规划建议/暂定设定候选，以及暂定设定生命周期
仍分别按 CP4/CP5 收口。未覆盖前不得把 VS-00G 或 AU-14 标记 done。

CP4c 接通 A：`protagonist_undermaterialized` finding 的 `revise_design` 变体以「发起盘点」
呈现，命令绑定活跃报告/条目/规则并启动既有 `fact_inventory_v1`。采纳主角不会倒灌历史账面；
弧光账在其后第一次包含该主角的正文采纳中开始记账。

## 2. 开工检查

1. **Contract**：消费 VS-00G §3.3 `fact_inventory_v1`、既有 seed artifact 映射和
   `TentativeArtifactSet.adoptable_units/1`。
2. **Invariant**：保护 I-G5 提案零新径、I-G7 零新实体；提案只处于 tentative，作者采纳前不进入
   canon。
3. **Boundary**：切穿 `novel_agent → novel_application → novel_web → frontend`；复用 domain /
   persistence 采纳链。不改 `novel_foundation`，不新建表，不提前实现 CP5 的 provisional 字段。
4. **Consumer**：作品档案底部「发起设定盘点」入口、主角缺位 finding 的「发起盘点」主动作和
   既有逐项采纳卡。
5. **Proof**：profile/run flow/Channel/前端焦点测试，I1/I2/I3，项目全门禁与静态扫描。
6. **Acceptance Driver**：外部 Tauri driver 分别从真实档案底部主动入口，以及真实审读 finding
   主动作发起盘点；等待提案、逐项采纳并核对档案/记忆/弧光投影。生产代码不新增验收专用开关、
   DOM hook、事件或 provider。
7. **Exploration**：角色采纳后从角色档案可达；规则/伏笔采纳后从现有规则/伏笔页可达；未采纳
   提案只在候选卡可见。

## 3. 涉及范围

### 应修改

- `apps/novel_agent`：登记 `fact_inventory_v1` profile。
- `apps/novel_application`：盘点 AgentRun flow、材料读取与 seed 提案映射。
- `apps/novel_web`：作者动作 `start_fact_inventory`。
- `frontend/src`：作品档案真实入口、集中中文文案及状态反馈。
- `quality/`、`frontend/slice-verify/`、`scripts/`：真实 Tauri 场景和清单。

### 明确不修改

- `apps/novel_foundation`。
- 数据库 schema / migration。
- CP5 `provisional_source` / `provisional_active` 与「暂定设定」面板。
- 存量书稿导入与卷级蓝图。
- 不新建原型 screen，不改 CP5「暂定设定」与本 finding 动作区之外的 Pencil 场景。

## 4. 任务清单

- [x] 登记 `fact_inventory_v1` profile 与运行预算。
- [x] 实现 model-drafted plan + mechanical inventory flow。
- [x] 把提炼结果映射为既有 seed artifact set，并复用逐项采纳。
- [x] 接入 `start_fact_inventory` Channel 作者动作。
- [x] 在作品档案接入「发起设定盘点」真实入口和错误反馈。
- [x] 新增 SC-AU14-B1 外部 Tauri driver 与 quality manifest。
- [x] finding 触发命令绑定真实报告条目，复用 `revise_design` 与现有盘点 run。
- [x] 主角缺位卡把「发起盘点」提升为唯一推荐主动作，并同步 Pencil 原型。
- [x] 新增并跑通 SC-AU14-A1 外部 Tauri driver：主角采纳后由下一章正文采纳开始弧光记账。
- [x] 运行局部测试、全门禁、I1/I2/I3 和静态扫描闭环。
- [x] 同步 NEXT / contract / AU-14 覆盖状态；如实登记 A 触发及 CP5 缺口。
- [x] CP4d（2026-07-28）：盘点对缺位规划字段产 `work_skeleton_suggestion`（结构化
  skeleton_field/skeleton_value 槽位循 narrative_role 先例；prompt 只列缺位字段+flow
  双保险过滤）；逐项采纳=works 立项字段回写（AdoptionRepository work 分支，mutation
  留痕+optimistic revision，不写记忆/档案对象）；档案概览新增全书规划三行；
  SC-AU14-B1 扩展（5 pending/15 actions/采纳后概览显示目标体量）与 SC-AU14-A1
  复验均真实 Tauri PASS。
- [x] CP5a（2026-07-28）：characters 加 provisional_source/provisional_active（migration+
  ProvisionalSource 枚举 codegen+schema 校验）；WorkingAssumption 域策略纯函数
  （OQ2 分级放行/canon 优先激活门禁/同批同名一致性/OQ3 寿命 10 章/【暂定】标注）。
  works 级假定按「行级标注无法表达字段级假定」歧义登记余项待定形。
- [x] CP5b（2026-07-28）：盘点 PROTAGONIST 候选经 AssumptionRepo 物化为暂定角色
  （required 自动激活+完成消息即时通知）；守卫集中持久层（canon 在场/同名跳过含已
  否决、失败降级不断主链）；采纳同名收束（character_seed 采纳遇同名假定行就地转正，
  两条确认路径收敛零重复行）。
- [x] CP5c（2026-07-28）：prose/plot_outline 完备性判定纳入激活假定（缺席守则让位），
  【暂定】标注段注入期临时文本（AU-09 红线内）；fact_completeness 留痕增
  assumption_active；百章标本重放双靶 PASS 零写入
  （artifacts/vs00g-replay/cp5c-replay-2026-07-28.txt）。
- [x] CP5d（2026-07-28）：档案概览「暂定设定」区（OQ7，【暂定】badge+确认/否决）；
  channel get_assumptions 读端口 + confirm/discard_assumption 作者动作（就地转正/
  discarded 停注入）；channel 测试覆盖全链。
- [x] CP5e（2026-10-31 当前 HEAD 复验）：SC-AU14-A3 面板确认→正式档案、SC-AU14-A2 【暂定】注入→否决→回缺席守则，真实 Tauri PASS；A2 断言接受产品当前两种缺席守则文案（真空/非真空），prompt 证据 source=llm_calls。
- [ ] CP5 余项（不阻塞 CP5e）：触发 C（对话流自动提议盘点，同一缺失只提一次可关闭）、
  假定寿命催办负债规则（OQ3 超 10 章未决）、works 级假定定形、记忆类假定注入富化。

## 5. 验证

计划命令：

```bash
mix compile --warnings-as-errors
mix test
mix xref graph --format cycles --label compile-connected --fail-above 0
mix run scripts/arch_check.exs
cd frontend && pnpm typecheck && pnpm lint && pnpm test
bash scripts/frontend_audit.sh
bash scripts/check_design_trace.sh
MIX_ENV=test mix run scripts/scenario_invariants/run_i3_nonce.exs
MIX_ENV=test mix run scripts/scenario_invariants/run_i1_causal.exs
MIX_ENV=test mix run scripts/scenario_invariants/run_i2_variation.exs
bash scripts/tauri_slice_verify.sh au14-fact-inventory-roundtrip
bash scripts/tauri_slice_verify.sh au14-finding-inventory-arc-loop
bash scripts/ai_static_scan.sh --top 10
```

CP4b-2 的 2026-07-24 历史实测：后端 1300 tests / 0 failures；前端 397 tests / 0 failures；
compile warnings-as-errors、xref cycles、arch check、typecheck、lint、frontend audit、
design trace、I1/I2/I3 与真实 Tauri `au14-fact-inventory-roundtrip` 均通过。

CP4c 的 2026-07-24 当前实测：Ledger 服务 4 tests / 0 failures、Channel 定向
1 test / 0 failures、前端相关 185 tests / 0 failures；全前端 404 tests / 0 failures，
compile warnings-as-errors、xref cycles、arch check、typecheck、lint、frontend audit、
design trace、I1/I2/I3 与真实 Tauri `au14-finding-inventory-arc-loop` 均通过。
当前真实 Tauri summary 已证明 finding/report/rule 绑定、主角逐项采纳与下一章弧光起账。

项目级最终门禁已在同工作树 WIP 合并态复跑闭环：后端 1312 tests / 0 failures，前端
420 tests / 0 failures；compile warnings-as-errors、xref cycles、arch check、typecheck、
lint、frontend audit、design trace、I1/I2/I3、Tauri release build 与 AI 静态扫描均通过。
静态扫描剩余项均已有长期处置，无 pending / blocking finding。

## 6. 决策日志

| 日期 | 决策 | 原因 |
|---|---|---|
| 2026-07-23 | CP4b-2 复用 `ledger_reconciliation_v1` 壳，不另建第二套 run runtime。 | VS-00G §3.3 已冻结；最小改动并保留 AgentRun 统一主链。 |
| 2026-07-23 | 第一个真实消费者选择作品档案主动触发 B。 | 用户动作稳定、可由外部页面自动化驱动；A finding 触发在同一完整 CP4 后续接入。 |
| 2026-07-23 | 当前 checkpoint 只物化现有提炼引擎已输出的角色/规则/伏笔 seed。 | 先闭合已 live 验证的核心提炼运行链；全书规划建议与暂定设定候选仍是完整 CP4/CP5 的计划内缺口。 |
| 2026-07-24 | Codex 重启后 Pencil MCP 恢复；读取 `ATnmR`/`uyZGw` 确认动作条范式，并只在既有 `uyZGw` 审读报告场景补主角缺位 finding 的四动作状态。 | 不绕过设计驱动门禁；不新建 screen，不扩改 CP5 或其它原型场景。 |
| 2026-07-24 | AgentRun 预算证据按 1 executable step / 1 tool / 3 provider calls 固化。 | plan draft 在首个执行步内完成；终态 goal check 不计 consumed step，driver 必须对齐 runtime 真值。 |
| 2026-07-24 | 采纳后的剩余 pending 从页面合并态验证，不把单 artifact set 的 TurnResult 当全局快照。 | 既有采纳回执按本次处置 set 返回；真实面板角标与候选卡才是用户侧合并状态证据。 |
| 2026-07-24 | finding 的「发起盘点」作为 `revise_design` 的主动作变体，由一个 Channel 命令绑定报告条目并启动既有盘点 run。 | 不新增第五处置，不让前端拆成两个可能部分成功的命令；服务端反查活跃 finding 后再执行。 |
| 2026-07-24 | 主角采纳只影响之后的正文记账，不回填采纳前章节的弧光账。 | 历史正文缺少当时的已采纳角色身份；从下一次真实正文采纳开始记账，因果边界清晰且可复验。 |

## 7. 试行反馈

- 当前已验证 model-drafted plan + mechanical inventory 能以 1 executable step / 1 tool /
  3 provider calls 生成 4 个独立 pending 单元（角色 2、规则 1、伏笔 1），proposal
  阶段零 production write；plan draft 发生在该执行步内，终态 goal check 不消耗 run step。
- 真实 Tauri 页面验收 PASS：只采纳沈砚与规则后，档案投影角色/规则/伏笔精确为
  1/1/0；另一个角色与伏笔仍在待采纳角标和候选区。
- SC-AU14-A1 真实 Tauri 页面验收 PASS：10 章空角色档案经唯一主角缺位 finding 发起盘点，
  采纳沈砚后角色档案可见；再采纳包含沈砚的第 11 章正文，脉络账出现「沈砚 / 延续中」，
  且历史 10 章未被倒灌。
- 本 slice 未覆盖全书规划字段建议与 CP5 暂定设定；VS-00G 继续保持 doing，AU-14 为
  1/4 完整场景闭环。

### CP5e 当前 HEAD 复验（2026-10-31）

- `au14-assumption-confirm-roundtrip`（A3）**PASS**：盘点激活暂定主角→概览 badge/动作→确认就地转正→暂定区消失→档案恰 1 个 accepted 角色。
- `au14-assumption-provisional-injection`（A2）**PASS**：激活假定→首章 prose 机械准备计为主角在场、【暂定】标记进 prompt→作者否决→假定区清空→次章恢复主角缺席守则；prompt 证据 `llm_calls`。
- 修正项：A2 driver 旧断言只认「尚未确立主角档案」；当前产品在显式空 roster 下使用 vacuum 守则「尚无任何角色档案」（AbsenceDirective 既有语义）。断言语义仍是“缺席守则已恢复”，接受两种当前产品文案，不放宽注入/否决行为。
- 证据：`artifacts/slice-verify/au14-assumption-provisional-injection-tauri/`、`.../au14-assumption-confirm-roundtrip-tauri/`。
- 余项不关闭：触发 C、假定寿命催办负债、works 级假定、记忆类注入富化仍登记在任务清单。

### 触发 C CP0 冻结（2026-10-31）

- 状态：doing（CP0 契约与预注册 done；CP1 产品实现与局部/全量门禁已落地，真实原生页面未闭环，预算耗尽待作者裁决）
- **Contract**：复用 `protagonist_undermaterialized` R5 finding 作为唯一缺失来源，复用 `start_fact_inventory` 作为唯一启动入口，复用 `adjudicate_finding(disposition=dismiss)` 作为关闭与持久去重来源；不新增关键词触发器、卡片类型、状态表或第二 run。
- **Invariant**：自动提议只提供入口，不自动启动 run、不写 canon、不自动采纳；同一 work+rule 只提一次，关闭/刷新后不重提；已 disposition 的 finding 不再展示。作者明确点击才进入既有 tentative 盘点链。
- **Boundary**：application/web 只读现有 finding 并投影提议与作者动作；frontend 复用当前 finding/action 展示；persistence 只复用既有 disposition 与 canon 事实。不得把新提议写成模型回复或系统伪造 TurnResult。
- **Consumer**：真实 WorkspaceChat 中的 R5 提议、关闭按钮与既有设定盘点入口。
- **Proof**：R5→提议可见且无 author_action/canon→dismiss→刷新/再扫描无重提→作者点击后才 `start_fact_inventory`；关闭前后只读 DB 一致；无新卡片类型或验收 hook。
- **Acceptance Driver**：外部 AX/CGEvent 驱动真实 Tauri WorkspaceChat，记录提议、关闭、刷新与显式启动；产品验收感知 no。
- **Exploration**：提议源自既有 R5 对账事实，不从作者文本猜关键词；启动后仍走同一作品事实读取与 tentative 采纳边界。
- 预注册：`artifacts/model-contracts/vs00g-trigger-c/preregistration.json`（批次 ≤2、单批 ≤600s、slice_verify、失败只读）。CP1 实现与真实页面验收未做。
- 2026-12-06 当前执行入口：已获具体资源批准且冻结原业务判据后，`TAURI_NATIVE_ARTIFACT_TAG=<唯一标签> node scripts/lib/test_env.mjs run --timeout-ms 600000 -- bash scripts/quality_accept.sh vs00g-trigger-c --surface tauri --provider slice_verify`。原单批 600 秒、批次数限制、真实输入及失败原件不变；不再独立复制 preregistration 副本或维护 batch state，原记录留存。

### 触发 C CP1 实现与原生未闭环（2026-10-31）

- 状态：**done（2026-11-01 收口）**：实现+非原生门禁+输入路径对照+真实原生业务批次 PASS（`business-replay-08`，13/13，surface=tauri）；期间修复产品缺陷「重复审读后原提议丢失可关闭入口」。
- **实现已落地，CP1 不得标 done**：`FactInventoryProposal` 从真实 R5 报告在审读/采纳 TurnResult 投影既有 `start_fact_inventory` 与 `adjudicate_finding(dismiss)`；不新增卡片、schema、状态表或第二 run。未关闭去重以全作品历史 TurnResult 的 `fact_inventory.start` 为已展示凭据；关闭去重读报告 disposition；旧提议提交由服务端重绑当前活跃同规则 finding；恢复历史只撤动作不改原始回执。
- **非原生证据**：相关后端 36+48、前端 23；全量后端 2499/2499、前端 660/660、质量库 295/295；I1/I2/I3、compile/format/credo/xref/arch、frontend audit 27、design trace 19、Tauri build 通过。
- **原生失败事实**：`cp1-01` 在 prepare 因含空格标题被 seed 读取器截断而失败，已修为只读 DB 标题；`cp1-02` 在作品选择阶段 `work_not_selected`，两次菜单尝试无目标项。两批均未进入审读/盘点，无原生 summary，原预算耗尽。
- **scoped 观察**：`startup-01` 因新增诊断脚本嵌套等待账 `invalid_wait_begin` 失败，已拆开激活与作品选择步骤。按作者要求新增观察预注册 `artifacts/model-contracts/vs00g-trigger-c-observation/preregistration.json` 与 `observe-01`，只观察菜单、不重启、不执行业务动作；证据 `artifacts/slice-verify/vs00g-trigger-c-tauri-native-observe-01/native-vs00g-observation.json`。
- **直接原因（已证实）**：两次 `AXPress` 均返回 `{ok:true, method:"axpress"}`，但 800ms 后主窗口 `AXMenuItem=0/AXMenu=0`，全窗口只有系统/Dock 菜单而无作品菜单；点击后的 HTTP/WS/author_action 均为空。因此失败发生在 harness 的菜单输入/投影阶段，不在 R5、报告、关闭或盘点业务链。
- **实现原因（已证实）**：旧 `rawSwitchWork` 只用 `AXPress`，未记录点击返回/焦点/菜单角色，且 `AXPerformAction` 成功被误当作 UI 已改变；重复同一路径无法区分输入未送达、菜单未打开和 AX 投影缺失。新日志已补 safeClick 返回、frontmost、主窗口/全窗口菜单项和传输摘要；`frontmost` 探针初次漏应用参数的实现问题也已修为全局命令并自检通过。
- **间接/设计原因（部分证实，部分待证）**：旧驱动把成功 AX 调用当作状态成功，缺少 postcondition 与输入路径对照；重启兜底会遮蔽第一次输入失败。macOS `activateIgnoringOtherApps` 已弃用、菜单可能依赖焦点/时序、Radix `DropdownMenu.Trigger` 与 `AXPress` 的映射均是**待证假设**，当前证据不能断言产品菜单缺陷或焦点根因。
- **下一步边界**：需在独立预注册下做 `AXShowMenu` 与 CGEvent 的同窗口对照，才能判定输入路径；不得再按原路径刷批次。`observe-01` 仅证明观察完成，不签 CP1、原生业务 PASS 或产品缺陷结论。真实模型质量、works 级假定、记忆类富化与 I10 不在本 CP 关闭。
- **输入对照补充（`input-01`）**：`AXShowMenu` 的 frontmost 确为 `com.ai-novel-studio.app`，返回 ok，但截图/AX 显示的是 WebView Copy/Speech/Inspect 上下文菜单（menu=2/items=12），不是 Radix 作品菜单，证明它不能替代普通左键。随后 CGEvent 未出现目标菜单，但其前置上下文菜单是否被 Escape 真正关闭没有独立证据，故本批不能判 CGEvent 无效，也不能判产品菜单有缺陷。需要全新窗口的普通 CGEvent 单独验证；本批不签业务 PASS。证据 `artifacts/slice-verify/vs00g-trigger-c-tauri-native-input-01/native-vs00g-input-path.json`。
- **普通点击已证实（`click-01`）**：全新窗口仅一次 CGEvent 后，主窗口出现 Radix `AXMenu` 与 4 个 `AXMenuItem`，目标作品项精确命中，截图可见两作品；frontmost 正确。runner 的 evidence 脚本将 `verify` 误当目录的问题已修，临时副本核验 `all_checks_passed=true / pass_scope=input_path_observation`，原失败目录未改写。共用 `rawSwitchWork` 的菜单打开与菜单项选择已改用 CGEvent；业务复验预注册 `artifacts/model-contracts/vs00g-trigger-c-business/preregistration.json`。

#### 触发 C CP1 收口（2026-11-01）：产品缺陷修复 + 原生 13/13

- **产品缺陷（CP0→修复→scoped 复验）**：`FactInventoryProposal.attach/2` 把「已展示过 start」与「已处置」合并成同一个 `already_dispositioned?` 跳过，导致重复审读后 TurnResult 不附加任何动作——页面「关闭盘点提议」按钮消失、作者无法关闭原提议。修复：拆分 `dispositioned?`/`shown?` 两种去重语义——已处置完全不附加；已展示未处置时追加 **dismiss-only** 动作（不重复 start）并补「此前的盘点提议仍待处理」文案；新增单测覆盖；`fact_inventory_proposal_test` 5/5。
- **driver/evidence 口径对齐（不降低判定意图）**：重复审读断言由「无任何提议动作」修正为「不重复 start、保留 dismiss」；dismiss 等待与 evidence 接受服务端**重绑到最新 report** 的 target_ref（以 `finding:` 绑定，并要求 payload.report_id 与新 report 一致）；「已展示」DB 凭据取第一次审读后 checkpoint（interactions 异步写入时序）。
- **原生业务批次 PASS**：`artifacts/slice-verify/vs00g-trigger-c-tauri-native-business-replay-08/`，`summary.json`：`surface=tauri`、driver `ax-native-system-ui`、**13/13**、elapsed 29s；覆盖：提议来自既有 R5、无 run/canon 写入、重复审读不重复发起且原提议保留可关闭、关闭持久化且刷新/重启不重提、旧提议重绑活跃 finding、独立作品独立提议、显式发起走既有 fact_inventory_v1、无新卡片/验收 hook、关闭前后零 canon 写、wait 账完整。
- **预算与失败批次（只读保留）**：`business-replay-01`（预注册路径格式）、`-02`（原提议保留断言时机）、`-03`（会话中断）、`-04`（重复发起断言过宽）、`-05`（dismiss target 重绑）、`-06`（evidence target/重绑口径）、`-07`（已展示 receipt 时序）——每批 root-cause 均已修正，失败目录不改写；`-08` 为修复后 scoped 回归 PASS。
- **残余（不代签）**：真实模型质量、works 级假定、记忆类注入富化、I10 文学盲评不在本 CP；跨平台未验证。

### 2026-11-26 交叉审计补回原设计义务

承接 [B87 §43–45](B87-model-interaction-request-projection.md#45-r08-交叉审计域1材料集合已设计未接通的盘点家族及连续性证据2026-11-26)，当前仍 doing，不回写历史 CP4/CP5 或触发C原证据。项目研发未发布，不保留错误实现作为兼容要求。

- **原 CP4 的实施遗漏**：Frozen VS-00G §3.3 已批准五种 seed 家族，AU-14 作者目标含风格；现 FactInventoryService 只开放/解析角色、世界规则、伏笔三种，风格规则 `style_rule_seed` 和写作约束 `constraint_seed` 实际拒收，虽已有通用产物注册和采纳单位。补齐既有盘点入口到实际作者可见候选与采纳消费；不新建产物系统，不要求无依据/每轮齐全，不混同盘点已有事实与创造新设定。
- **原材料装配与回归缺口**：B87 §44 已证真实材料身份/类型/覆盖在读取及截断间丢失；§45 新隔离DB14章反例证实已有第13章ACCEPTED摘要被前12章正文回退集合吞掉。有限正文回退是预算策略，不应删除其它实际可用摘要；按真实章/摘要身份、版本、覆盖、省略及合理预算重新核定材料选择责任，保留明确不完整状态。不能用扩大固定12/700限制代替机制。
- **接收与采纳同源**：B87 §43 已证受控实际请求中未开放骨架/伏笔回收、相同item ID、JSON外文字被接收；后置过滤不等于正确接收合同。与公共输出契约一起核真实允许集、原字节/身份、实际采纳边界。
- 证据由 B87 §43–45 与相应 ignored artifacts 原件维护，初步反例不是完成证据。B87 CP0/CP1 继续审计，CP2 冻结共同责任及七问后分组实施，实际同根因由 B87 收敛；本任务的独立能力建设/未完成假定与原生验收仍保留，不以转交销账，也不把整个 VS-00G 额外变成当前 B87 前置。

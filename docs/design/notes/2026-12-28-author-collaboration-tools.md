# 第六组作者协作工具的能力边界

> 2026-12-28 作者确认[第六组方案 C 的十项职责](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#author-collaboration-scope)。[20 工具级指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions)和[实发对照、声明与回执示例](#decision-read-examples)已整体定稿。[21A 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-author-decisions)及[声明与回执](#decision-record-examples)已整体定稿。[21B 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-author-decisions)及[声明与回执](#decision-revision-examples)已整体定稿。[21C 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-author-decisions)及[声明与回执](#decision-withdrawal-examples)已整体定稿。[22A 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#defer-author-choice)及[声明与回执](#deferred-choice-examples)已整体定稿。[22B 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-deferred-choice)及[声明与回执](#deferred-withdrawal-examples)已整体定稿。[22C 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing)及[示例](#deferred-timing-examples)已整体定稿。[23A 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question)及[声明与回执](#ask-creative-examples)已整体定稿。[23B 请求正式确认](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation)及[声明与回执](#delivery-confirmation-examples)按方案 C 整体定稿。[24 处理已有未决问题](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question)及[声明与回执](#resolution-examples)按方案 C 整体定稿，第六组十项指令均已确认。未改变执行权限、生产代码或队列顺序。

[已有设计](#collaboration-design) · [当前实现和实发](#collaboration-evidence) · [创作场景](#collaboration-scenes) · [分工建议](#collaboration-scope) · [方案比较与实施去向](#collaboration-options)

<a id="collaboration-design"></a>

## 1. 已有设计

**作者换了方向，下一稿应当跟得上。** [全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)要求应用让主创持续看见创作位置、全书方向和仍有潜力的线索。主创可以提醒作者一次选择会牺牲什么，也可以在明确委托内自己落笔。协作效果看作者改口后要不要反复提醒、同书换会话能不能接着写、后文还能不能尊重留白。工具调用多少不证明这些效果。

| 已有依据 | 需要保留的约定 |
|---|---|
| [主创与作者的分工](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)及[四项工具原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 根据创作意图选操作，减少猜测与抄录，按主要业务结果划分职责。工具统一由 Application 提供并隔离作品、会话、委托、对象、来源、版本和权限 |
| [ADR-0038](../adr/ADR-0038-work-author-decisions.md#L32-L62)、[决定的取材资格与跨会话改口](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L668-L680) | 作者可以独立改口的事分开保留。来源、对象和范围可查。旧版本可解释旧稿，不能恢复旧决定。作者改变后续写法不自动改写已入书文字 |
| [稍后决定](../contracts/VS-00C-creative-context-assembly-contract-pack.md#稍后决定对本次创作的影响)、[问答和交付](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223) | 只保留作者明确暂缓的具体选择，允许无稿。先查有没有答案，再判断当前工作是否真的依赖它。选稿、讨论、试写、正式处置分开，同一作者选择对应的不可分效果一起办理 |
| [现行问答契约](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L888-L937)、[会话接续](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#统一问答的答复与业务效果)及[工作台](../07-workbench-ui-contract.md#统一创作决策问答) | 普通提问与已有稿正式确认现用同一个工具的互斥形状。真实登记后才能等答。单题可随问随等，多题先看登记结果。已确认回改、部分发送、插话次序、按需换题和无需回复时结束，各项实施进度不同 |

[§15 原案 20–24](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1242-L1250)提出五项能力。20 查决定和暂缓，21 新增、改动和撤销取舍，22 记下或取消暂缓，23 问作者并衔接等待，24 处理作者另发消息对原题的影响。原案已提出把单独等待并入提问，[合并的条件](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1312)现已随[方案 C](#collaboration-scope)确定，原有作者体验和实际效果保持。

<a id="collaboration-evidence"></a>

## 2. 当前实现和实发证据

基线 `e24314b7`。代码用于核职责与可达路径，历史记录用于核实际发生过的事。未运行新模型或新一轮桌面验收。

| 原案 | 现役入口和能力 | 现有边界 |
|---|---|---|
| 20 | [作品概况](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L99-L119)列有记录的入口。`read_archive` 分 `decisions`、`later`，沿[同一版本链](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L35-L64)分开查 | [暂缓项](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L207-L230)只供发现和重提。实际档案有原话入口，不据此声称模型已能一站查全历史和撤销原因 |
| 21、22 | [`identify_author_decisions/v6`](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L19-L117) 共用 `record / adjust / withdraw / defer`。选真实输入中的原话，支持作品或已有章、所指人物、旧目标和保留片段。已有[分项回执](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L12-L92) | [重提后的自由答复](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L230-L281)可按本组 `later_ref` 和原范围调整。[题内稍后决定、重提及查证](../../../apps/novel_application/lib/novel_application/later_question.ex#L95-L209)已有路径。未见模型可直接按指定暂缓引用撤下该问题的独立分支，不据此否定档案和题内已有动作 |
| 23 | [`ask_author/v12`](../../../apps/novel_application/lib/novel_application/question_input.ex#L123-L231) 普通题可登记或立即等待。正式题用 `ask_and_wait` 和 `each / choose_one`。[单稿交付时也可请求确认](../../../apps/novel_application/lib/novel_application/question_input.ex#L17-L66)。[`wait_for_author/v4`](../../../apps/novel_application/lib/novel_application/question_wait.ex#L31-L119) 在实际登记回执可见时才提供 | [提问时](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L199)只要本书有暂缓项，就要核当前目录及来源。新问题也需明示 `new`。普通题附稿无正式操作。[正式选项](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L100-L158)由应用按交付资格核定 |
| 24 | [`resolve_author_question/v2`](../../../apps/novel_application/lib/novel_application/question_answers.ex#L125-L263) 绑定实际补充和可处理的题。普通题有已答、前提消失、主创已作安排，合资格的确认题有转讨论或前提消失 | [已暂存答复与插话次序](../../../apps/novel_application/lib/novel_application/question_answers.ex#L73-L123)有处理。[现有提交路径](../../../apps/novel_application/lib/novel_application/question_answers.ex#L340-L400)仍按剩余题数暂存或提交。不能签收任意回改、部分发送和有序换题等全部约定 |
| 第七组和运行控制 | [`apply_author_answer`](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L343-L406) 依据真实授权处置指定稿，界面已办按回执核实。[无需回复时结束](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L316-L322)已有设计 | 处置不属于 24。现有直接结束分支与待实现的无参 `finish_without_reply` 有别，后者跨问答和交稿共用 |

### 2.1 用实际调用检验入口

复核 [B92 百章作品](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#prose-tool-100) 12 月 24–28 日现存本机模型日志。按同一作品筛选 2,775 条物理请求，调用只计对应响应顶层，按同一运行和调用编号回查后续请求里的结果。下列“日/行”对应 `log/llm-calls/dev/` 下当天的原始行号，例如 26/453 指 `2026-12-26.jsonl` 第 453 行。只作为当时样本，不给不同工具排成功率，不以一次调用推断一个作者意图。

| 直接观察 | 对设计的约束 |
|---|---|
| `read_archive` 选 `decisions` 85 次、`later` 34 次。取舍工具 85 次。26/453 的一次撤六项和 26/455 的同轮六次分别提交，后继 454、456 各六项均为 `competing_decisions`。26/460 → 461 外层成功，逐项为撤下一项、六项未解决 | [第 39 章](2026-12-26-tool-instructions.md#L24-L26)先有本稿意见被当全书取舍的模型失误，后有[同一选段被当成竞争](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L193-L205)的应用限制。换工具名或循环调用都不够。结果须逐项可核，不能由这三次推断最终状态 |
| `ask_author` 25 次，17 次在后继请求见到登记成功，8 次被退回。25/8、25/61、26/200 指定正式确认却缺必填 `mode`。26/474、27/628、28/57、28/133、28/301 未交代暂缓来源，后续五次均读目录再以 `new` 登记成功 | 固定的确认方式可以由应用补齐。暂缓与新问题的关系仍需主创判断，应在调用前给足依据和可选项。五次成功登记不证明语义判断都正确 |
| `wait_for_author` 9 次均明确选了一题。26/196、197 两次漏 `after_answer`，198 补齐，199 见等待请求回执。28/301–305 一道普通题经历退回、读目录、重新登记、单独等答 | 常见单题可以省去独立等答。9 次并未检验多题，仍须保留选择顺序、依赖和异常恢复。等待请求回执不证明已经收到答案 |
| `resolve_author_question` 本次窗口提供 14 次，调用 3 次，25/801 为前提消失，27/436、455 为转讨论。另有 `apply_author_answer` 119 次 | 作者另发消息确有独立处理需求。调用成功不能判断主创理解正确，处置次数也不能当作正式写入成功次数 |

另有两项独立证据。[B92 开篇记录](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L116-L127)出现作者说过却未登记，换会话需要重述。后来把父子主题与儿子的情感变化合成一项，改后者时，前者从当时的有效取舍消失。后续已有保留片段机制，仍应验证实际效果。[百章复盘与 G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint)另有全书依据供给不足。漏登记、旧项被整体替换、已有决定没送到、读到了却没用好，分别追查。

<a id="collaboration-scenes"></a>

## 3. 从小说创作看哪些事需要操作

以下是设计推演。先问作者希望下一稿发生什么变化，再判断需要长期保留什么。

| 作者和主创正在做的事 | 应有结果 | 需要哪项能力 |
|---|---|---|
| 连写数章支线后，父子的选择始终没有相互影响 | 结合原定主线、实际正文和人物处境，指出支线带来的收获及继续延伸的代价，建议让儿子的下一次查证牵动父亲的安危。作者可以保留支线、换主线，也可以暂时不决定 | G1 与既有查阅提供依据，主创自然建议。眼前写法确实需要作者选择，或作者要求先问时才发题 |
| “这版让儿子恨得狠一点，给我看看” | 交一个可对照的版本，后续仍能回到原来的方向 | 17 或 18，必要时 25。第六组可以零调用 |
| “父子还是主线，但从现在起，他越查越舍不得恨父亲” | 保住主线，只改变人物发展方向。同书新会话能延续新动力。查旧稿仍能看见旧写法，前文需要衔接处交代清楚 | 先有有效依据。只改已有取舍走 21B，没有旧项才按实新增。若还要改正式大纲或前文，按该委托另行办理 |
| “死因永远不要揭晓”与“死因以后再定” | 前者为持续的留白选择，后者为未决问题。写整理遗物可以继续，写验尸结果须先核对作者是否已有答案 | 前者 21A 或 21B。后者 22A，必要时 20 与 23A。不能擅自选定死因，也不能提前替作者定开放式结局 |
| “死因那个问题不用再留着，支线已经删掉了” | 撤下明确指定的待决问题。保留先前讨论和备选原件，不从这句话猜一个死因 | 22B。若明确改为全书留白，用实际决定承接，无需手动撤下再登记 |
| “这两稿你更看好哪份”“沿第二稿改结尾”“请让我选一份正式入书”“把刚才那份手改版入书” | 依次为比较、沿稿改、请求正式选择、执行已有明确授权 | 25 后直接讨论、18、23B、27。已在界面办理则回读结果。选择一稿不会自动舍弃其他稿 |
| 等作者选“院里还是门后”时，作者补充“小屋没有院子” | 若作者要求亲选两个位置，仍要提供合适的新选择。若允许自由安排且可以直接写，主创可安排门后，并说明是谁做的选择 | 前者按展示状态更新或由 23A 原位换题。后者按 24 说明具体安排。无关补充保留原题，不能把排除一项当作作者点了另一项 |
| 作者先点选、再在主对话改口，另两题还没答 | 保护未发送输入，提交时保留真实先后。未答部分继续按是否影响委托判断，不变成默认答案或稍后事项 | 应用保留顺序和恢复，主创读实际原话。真有持续决定、正式稿件效果时分别核实 |

<a id="collaboration-scope"></a>

## 4. 方案 C 的十项职责（2026-12-28 作者确认）

**保留 20–24 五类意图，拆成十个按需出现的前台入口。** 原九项分工补入 22C，指令按各节确认进度执行。复用同一套作者决定版本、同一套问答、同一套原件与事务。作者无需知道编号或指挥工具。应用依据已经供给的来源、可选目标和合法效果决定哪些入口可用，不按关键词揣测意图。若多个操作同时合法，主创依作者本意选择。

| 编号与建议名 | 唯一结果 | 何时出现、哪些事不做 |
|---|---|---|
| 20 `read_author_decisions` [查作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions) | 得到这次要核的决定及其依据。当前有效、明确暂缓分区，变更历史按需回查 | 复用现有两处档案查询。按对象或范围查，可只看一类。撤销项只供回查。题面、选项、作者实际答复、主创的安排和正式原文分开标明 |
| 21A `record_author_decisions` [新增作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-author-decisions) | 新增作者明确作出、仍需持续遵循的独立取舍，包括本人已决定的留白 | 有可核的本次作者输入及合法范围时提供。若是原暂缓问题的首次定案，关联原项并沿原链生效。仅讨论、试写和这稿反馈不登记 |
| 21B `revise_author_decisions` [修订作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-author-decisions) | 只替换已有决定中作者改口的部分，仍有效的条件和独立部分保留 | 有可核的旧决定及当前版本才列出。原对象、原范围由应用带出，不另建一条相反的全书要求。无需另走先撤销再新增 |
| 21C `withdraw_author_decisions` [撤回作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-author-decisions) | 指定决定的全部或明确部分停止约束未来创作 | 仅列当前有效的可撤项目。没有新结论。撤下新版不恢复更早的版本，不改正式正文，不放弃历史稿 |
| 22A `defer_author_choice` [记录暂缓事项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#defer-author-choice) | 记下作者主动推迟的一件具体选择，保留原问题、范围及有关材料，可无题无稿 | 可来自主对话。点击“稍后决定”已经生效时不重记。若同时明确撤销旧决定才依其授权处理旧项。未答、跳过、断连、未采用都不产生暂缓 |
| 22B `withdraw_deferred_choice` [撤下暂缓事项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-deferred-choice) | 结束作者明确不再需要解决的原问题，保留原件，无新增答案 | 只有本次已核实可处理的暂缓目标才提供。与撤销有效决定分开。若已得到决定或真实处置，应用沿原项收尾，不再调用本工具 |
| 22C `revise_deferred_timing` [调整再谈时机](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing) | 只修改何时再谈，保留同一未决事项 | 沿原身份和版本关联更新。只在本次免问时不改长期约定，不会撤下、定案、改稿或强制故事事件发生 |
| 23A `ask_author` [提出创作问题](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question) | 一次提出普通问题、重提原分歧或按需替换已展示的问题。附稿供讨论，选项可说明创作影响 | 说明为什么现在要选、可行写法及推荐。允许开放题。提出时可一并明确要求等答。不给正式采用或舍弃权限，不要求引用作者原句 |
| 23B `request_delivery_confirmation` [请求正式确认](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation) | 对已有、可正式确认的原件，生成绑定真实版本和合法效果的统一确认题 | 只有取得实际原件及可办资格时提供。独立事项逐件决定，真正互斥的多稿可择一。应用生成效果并组织等答。没有正式提交权，不重复随稿确认或已有明确授权 |
| 24 `resolve_author_question` [处理已有未决问题](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question) | 核实作者另发的真实消息改变了哪道未决题，返回实际变化和剩余题 | 仅在有合资格的原题和本次输入时出现。普通题分别处理已答、前提消失、获委托后主创已作安排。确认题仅给合资格的转讨论或撤去已失去前提的确认。未发生变化就不调用。不能代作者点选、保存长期取舍或处置稿件 |

### 4.1 合并、沿用与取消重复操作

- **查阅合并，取材资格分开。** 20 沿用两种资料的查询与权限。作者问“上回定了什么，还留了什么”时可以一次得到分区结果，按需续读沿用 `cursor`。仅已核实有效的决定可按已有材料规则取用。原件回读归 25，查正文归 07，查正式风格和约束归 09H。新会话可见同书有效取舍及必要出处，不能借此读走别的会话私稿或复用历史操作权限。
- **新增、修改、撤回分开，同一动作可多项。** 三者分别需要新范围、旧项加新内容、旧项失效。改动或撤销整个独立项无需手填空的保留清单。局部改动须明确涉及和保留的部分，无法定位时保留旧项并说明。仅允许一次绑定真实输入、逐目标核实，不能按消息相同拒绝全部独立项，也不能把一项授权复制给未指明的目标。同一目标同一前版的冲突仍需阻止，已办项按原事实回读。
- **暂缓的解决随真正结果发生。** 重提走 23A 或 23B。原题已绑定、作者点选已生效时应用沿用真实结果。自由答复由主创理解，该落实的决定走 21，该处置的稿走 27。只讨论、只答这次试读、只写了一稿、处置失败或结果不明都不自动结束暂缓。已核实的同一问题仅解决一部分时保留其余部分。没有同一事项的可靠关系就不能自动冲销。
- **单题等答随问办理，多题保留真实核对。** 主创说明等待范围、依赖及答后是否仍有工作。普通单题明确要求立即等待时，应用按真实登记结果衔接等待。普通多题可同轮备题，应用逐题返回登记结果。主创看到回执、核齐本组后，在后续请求里沿 23A 选定要等的范围与顺序，不重发原题。登记不齐先补缺项，不能擅自等半组或全部未答题。正式确认沿 23B 的已核原件顺序办理。只有这些路径都可用时才收回独立的 `wait_for_author`，多题仍保留确认等答范围这一步。
- **统一问答，分开模型能提出的请求。** 23B 复用已有原件核验、展示和等待。只有一种合法的立即等待方式时由应用确定，不再要求模型填固定模式。答后是否继续仍由主创表达。作者普通选稿用于继续打磨可走 23A。第五组等交付工具已经能随稿请求确认，继续沿原入口。已交但未成题时，23B 只补所缺的题。27 沿作者对指定稿的明确授权或当前题内合法选择办理，已有真实回执不重复执行。
- **不再拆 24。** 同一条补充可能回答第一题、取消第二题的前提、对第三题毫无影响。一次给出所涉题的变化，应用逐题核可用选项。已展示需重问的题由 23A 换题，成功后替换原顺位，失败保留旧题。未展示题按已有裁决只更新必要的选项或影响说明。未提交答复不交模型改写。应用已有确切题内操作或处置结果时，无需模型再关题。直接点选、跳过、取消、顺序、保存、恢复和重开归应用。

### 4.2 目前需要补齐的能力

| 缺口或未完承诺 | 主创负责 | 应用负责 |
|---|---|---|
| 本稿和后续要求混淆，改口会连带覆盖 | 将可独立改口的意思分开。分清本稿、本章、全书、特定条件和有意留白，保住条件及例外。根据原委托判断，不能只看“以后”二字 | 仅供可证明的原话、原题关联和实际目标。已有结构化范围先用作品、已建章，人物所指另核。限定卷、时间或场景的细节保留原文和可用关联，不虚构已支持精确自动截止。不能定位时不退到全书，不因未建章阻断本稿修改 |
| 一个明确决定涉及多个目标 | 明确各项所指及效力。相同来源可以指向多个明确目标，原话含糊时只处理明确部分 | 分开同一依据和同一业务目标的重复提交。核来源、目标及版本，保持原有真正不可分的效果。回执先给已办、未办、部分完成或未知，再给逐项结果、原因和合法后续。未知先回查，已办不重做 |
| 暂缓事项在新会话既可能被漏掉，也可能让无关问题绕远 | 根据不同答案是否真的改变这次要写的内容，决定何时重提。若作者只想试一种写法，范围留在本次试读 | 沿现有导航提供可核对的原问题及查阅路径。无暂缓时省去来源字段。有暂缓且当次已具备有效查阅时，在提问前列“独立新题”和真实可重提项。确实缺少目录依据时，在发题前说明缺什么以及 20 的可用读法，读到后再开放相应分支。不得因有暂缓项一概阻断普通对话、无关写作或实际可办的随稿确认。已见的同版来源直接复用，不必每次翻全书。不默认选新题，也不因只剩一项自动关联 |
| 作者中途改意、只答部分或需要换题 | 按实际答复、插话先后和原委托判断剩余问题。作者要求亲选时保留选择，明确委托主创处理时据此行动 | 沿[已确认的部分发送和换题](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L915-L931)保留输入、原顺位和来源。自由答复交主创理解。已明确要求作者决定的部分不得自动放行，其余合法工作继续。重开复核原题和稿件版本 |
| 正式采用、换方向、实际正文有时不同步 | 在新要求下继续创作，指出仍需衔接的旧句。作者问原稿时按当时实际原文回答。只在有证据时说清对主线、人物、伏笔的影响 | 沿 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint) 更新现行创作依据，按授权复核材料和真实版本。旧稿来历保留。明确授权只针对被指明的原件及版本，不随新稿继承。不能从答过、登记过、交过、等过推定已经入书 |

**本组不另建的能力。** 提醒作品走向、给出建议、比较写法、委托内自主处理、解释旧稿与新方向的差异，依主创判断和已有查阅完成。作者指向明确的临时试写沿当前委托和原件，不新增长期偏好分类或[跨次暂用生命周期](../../../tasks/slices/VS-00G-fact-inventory-run.md#rd-provisional-necessity-20261224)。需要正式设定、改纲或改正文沿各自工具。应用按真实身份和效果维护状态，不增语义解析器、逐章催问、新 Hook、候选待办库存或独立采纳入口。运行结束由原契约承接，不能用关闭问题代替。

<a id="collaboration-options"></a>

## 5. 三种方案与本次决定范围

| 方案 | 降低错用的方式 | 代价与未解决点 |
|---|---|---|
| A．沿用现役入口，改动态声明和反馈 | 保留现有两种档案读取、取舍工具、问答、独立等待和原题处理。补齐来源提示与分项结果 | 迁移最小。同份声明里仍有多种不同后果，容易将普通选稿与正式确认混用。仍须解决共用原话与未完成的问答约定 |
| B．沿用 §15 五项原案 | 合并查阅和等待，分开已定和暂缓，保留统一提问和 24 | 入口少，同一条话里多种改动容易表达。已有决定可查时，新增、替换、撤回仍可能同时可用。附同一份稿时也仍要从参数辨认讨论与正式确认 |
| **C．五类意图、原九项，确认后补入 22C 共十项** | 20 和 24 各一项，21、22 各分三项，23 分两项。不同后果分开供给，沿用同一操作的多目标和实际办理链 | 混合意图有时需要多个调用。须让各入口共用一次真实输入及目标核验，跨调用仍返回分项结果。若实测出现反复查同一来源、改口误选新增、作者被迫重述，先查供给和回执，再复核拆分是否有收益 |

**对 C 最强的反例。** 若当前只有讨论权，B 也能只给普通提问，拆分不会改善这次调用。同一份可确认稿既能讨论又能正式确认时，两种选择才真正并存。作者手上已有取舍时，也能同时要求新增、撤回和修改。C 以这些真实分歧为界，不继续把每种资料、每种发问方式、每个选项或每个业务步骤都变成工具。正式确认缺模式的调用可以通过应用确定固定值解决，单凭缺参次数不能证明必须拆分。

**本次裁决。** 作者确认 C 的能力划分和职责边界。以[§21](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#author-collaboration-scope)为准。[§14.0](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L888-L899) 同名提问工具和 [§14.1](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L911-L917) 独立等答调用保留为迁移前对照。问答、取舍与材料原有的真实来源、权限、恢复及 17–19 随稿确认均保留。详细指令逐项另审。实施路径见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#author-collaboration-review)，不据此启动开发或把候选提前到 G1 之前。

<a id="decision-read-examples"></a>

## 6. 20 查阅作者取舍 · 现状与定稿原文对照（2026-12-28 作者确认）

[能力、条件、方法、结果解释](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions) · [参数与动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-read-options) · [按需反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-read-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-read-review)

### 6.1 为什么默认合查并分区返回

在[上述同一窗口](#collaboration-evidence)内，2,639 条请求声明了 `read_archive`，未见 `read_author_decisions`。85 次 `decisions` 中 80 次未限定目标，5 次明确按决定查。34 次 `later` 均未指定目标，其中 6 次返回空清单。119 次均在同一运行的后继请求中找到了对应回执。共 86 次运行查过其中至少一种，22 次两类都查过，不能据此断言每次都可以省掉一次调用。28/255 调用查决定，256 收到 26 条后查暂缓，257 收到 1 条。全部样本中单页最多 27 条已定、1 条暂缓，没有续页，未证明大书分片、章节限定或历史检索已经实测。这里只记录必要统计，不保留日志副本。

| 当前真实路径 | 实际限制 | 20 的建议 |
|---|---|---|
| [现有声明](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L65-L92)和[执行](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L888-L933) | 必填类别，续读用偏移，已定查不到时可能是失效，绝不能据此宣布作者撤回 | 默认合查。一个目标直达同一条目的现效与有据来源，能证实撤回时才明说 |
| [当前与暂缓](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L35-L64)、[工作台查找](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L281-L375) | 现有工作台暂缓分支直接返回暂缓查询，不执行其后的字面和目标过滤。当前决定搜索只查文字和称呼。按版本回读原话限真实绑定输入。不能把这些入口改个工具名就宣称合查、筛选和历史都已支持 | 沿版本、前版及独立保留关系核同一事项。按证据查历史，保留已撤项目的发现途径。同一条件逐来源执行，无法覆盖的范围明示，禁止悄悄取消筛选 |
| [题内动作](../../../apps/novel_persistence/lib/novel_persistence/author_question_resolution.ex#L85-L145)与[改口、撤销](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L118-L149) | 作者点稍后时，保存的文字可以是模型题面。点选内容也不一定是作者手写。撤销版本会保留原有 statement。手写与点选缺证时不能自行认定 | 明示题面、可核答复方式、变更依据和实际效果。只报告有据的原因。不能由全书存放范围推断问题里的假设是全书设定 |
| [档案分页](../../../apps/novel_application/lib/novel_application/material_page.ex#L9-L68)、[已定和未定条目](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L207-L235)和[材料资格](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L92-L131) | 当前按单一类别提供 facts。可用取舍和仅定位暂缓的来源不同。同次真实提交的当前有效取舍可以直接成为可选材料，旧回执不自动沿用 | 按分区复用条目。优先让合查第一页看得到两类，受容量限制时明确另一类尚未读到。只将已完整供给、仍有效的已定项交给现有取材逻辑。保留[重提的实际来源与版本核验](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L199) |

**建议取舍。** 合查给两类明确的结果，模型需要集中查看某一类时只选一次。对象与字面条件二选一，防止无身份的人物被字样和绑定双重筛选漏掉。已知目标可直接查，不要求先翻目录。回看历史能共用本工具的条件和授权，无须额外的逐版本查询工具。遇到明确相反的旧稿时说明具体衔接影响，不为重查全部原件打断普通续写。

### 6.2 四种动态声明及调用

以下按定稿示意模型可见形状，引用只在所举请求真实提供时可用。四种配置说明同一个工具如何随状态删减字段。同一请求只发一份声明。无历史能力时不出现历史说明。有目标时列表只列本次可读引用及辨识信息，不能凭例号猜其他引用。这里的展示名、题面与正文都是资料。字符串形状用现有 [ToolArgumentSchema](../../../apps/novel_common/lib/novel_common/contracts/tool_argument_schema.ex#L40-L98) 能处理的子集，纯空白查找词也须在应用输入边界明确拒绝。

#### 6.2.1 只提供两类当前资料

作者问“上次说定了什么，还有什么没定”。应用没有为本次请求提供目标、文字查找、变更或续读。

```json
{
  "name": "read_author_decisions",
  "description": "查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。\n作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。\n传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。\n先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。",
  "input_schema": {
    "type": "object",
    "properties": {
      "view": {"type":"string","enum":["decisions","later"],"description":"decisions 只看已定取舍。later 只看暂缓事项。"}
    },
    "additionalProperties": false
  }
}
```

以下每行都是一次独立调用，按实际需要选择。

```jsonl
{}
{"view":"decisions"}
{"view":"later"}
```

#### 6.2.2 已能查原项、范围和历史，还有同版续读

姓名相同的人按身份线索分别列。C6 是已确认章范围，S1 只选择条目标注的全书范围，不选择作品。J1、L1 是事项，传对应值即可读现况，不必预判是否已改口。N1 来自第六章那次未完查询。

```json
{
  "name": "read_author_decisions",
  "description": "查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。\n作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。\n传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。\n先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。\nhistory 只解释来历。撤回不恢复旧版，也不代表作者选了相反的写法。",
  "input_schema": {
    "type": "object",
    "properties": {
      "view": {"type":"string","enum":["decisions","later","history"],"description":"decisions 只看已定取舍。later 只看暂缓事项。history 查变更、撤回和暂缓事项的去向。"},
      "target_ref": {"type":"string","enum":["S1","C6","P1","P2","K1","J1","L1"],"description":"从本次选项中选一项。选事项查原意和出处，选对象或范围只查明确关联的记录。具体事项单独查，回看变更才加 view=history。可选目标（数据）[{\"value\":\"S1\",\"label\":\"仅全书范围\"},{\"value\":\"C6\",\"label\":\"第六章《拆信》\"},{\"value\":\"P1\",\"label\":\"沈砚，收信人\"},{\"value\":\"P2\",\"label\":\"沈砚，县衙书吏\"},{\"value\":\"K1\",\"label\":\"资料《旧渡口》\"},{\"value\":\"J1\",\"label\":\"已定 · 父子主线\"},{\"value\":\"L1\",\"label\":\"暂缓 · 父亲死因\"}]"},
      "query": {"type":"string","minLength":1,"description":"填一个可能出现的称呼或词句，按字面找。命中只帮助定位，不能凭同名认人。target_ref 和 query 只选一个。"},
      "cursor": {"type":"string","enum":["N1"],"description":"只传本次要续读的 next_cursor。换条件重新查。可续读（数据）[{\"value\":\"N1\",\"label\":\"继续读第六章直接关联的取舍\"}]"}
    },
    "additionalProperties": false,
    "oneOf": [
      {"not":{"anyOf":[{"required":["target_ref"]},{"required":["cursor"]}]}},
      {"required":["target_ref"],"properties":{"target_ref":{"enum":["S1","C6","P1","P2","K1"]}},"not":{"anyOf":[{"required":["query"]},{"required":["cursor"]}]}},
      {"required":["target_ref"],"properties":{"target_ref":{"enum":["J1","L1"]},"view":{"enum":["history"]}},"not":{"anyOf":[{"required":["query"]},{"required":["cursor"]}]}},
      {"required":["cursor"],"not":{"anyOf":[{"required":["view"]},{"required":["target_ref"]},{"required":["query"]}]}}
    ]
  }
}
```

以下每行都是一次独立调用，按实际需要选择。

```jsonl
{"target_ref":"J1"}
{"target_ref":"L1"}
{"target_ref":"C6"}
{"view":"decisions","target_ref":"S1"}
{"target_ref":"P1"}
{"target_ref":"K1"}
{"query":"旧渡口"}
{"view":"history","target_ref":"J1"}
{"cursor":"N1"}
```

#### 6.2.3 只有称呼或原话，尚未取得可靠的对象引用

可依已获准的取舍文字和出处发现当前或旧项。字面命中只给出线索。

```json
{
  "name": "read_author_decisions",
  "description": "查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。\n作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。\n传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。\n先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。\nhistory 只解释来历。撤回不恢复旧版，也不代表作者选了相反的写法。",
  "input_schema": {
    "type": "object",
    "properties": {
      "view": {"type":"string","enum":["decisions","later","history"],"description":"decisions 只看已定取舍。later 只看暂缓事项。history 查变更、撤回和暂缓事项的去向。"},
      "query": {"type":"string","minLength":1,"description":"填一个可能出现的称呼或词句，按字面找。命中只帮助定位，不能凭同名认人。"}
    },
    "additionalProperties": false
  }
}
```

以下每行都是一次独立调用，按实际需要选择。

```jsonl
{"query":"沈砚"}
{"view":"later","query":"死因"}
{"view":"history","query":"北坡"}
{"view":"history"}
```

#### 6.2.4 已找到一条旧取舍，只查这件事

沿已核的同一事项查现况或查变更。不能将上一例的查找词和这次取得的引用混用。

```json
{
  "name": "read_author_decisions",
  "description": "查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。\n作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。\n传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。\n先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。\nhistory 只解释来历。撤回不恢复旧版，也不代表作者选了相反的写法。",
  "input_schema": {
    "type": "object",
    "properties": {
      "view": {"type":"string","enum":["decisions","later","history"],"description":"decisions 只看已定取舍。later 只看暂缓事项。history 查变更、撤回和暂缓事项的去向。"},
      "target_ref": {"type":"string","enum":["J2"],"description":"从本次选项中选一项。选事项查原意和出处，选对象或范围只查明确关联的记录。具体事项单独查，回看变更才加 view=history。可选目标（数据）[{\"value\":\"J2\",\"label\":\"旧项 · 北坡埋着前妻\"}]"}
    },
    "additionalProperties": false,
    "oneOf": [
      {"not":{"required":["target_ref"]}},
      {"required":["target_ref"],"properties":{"target_ref":{"enum":["J2"]},"view":{"enum":["history"]}}}
    ]
  }
}
```

以下每行都是一次独立调用，按实际需要选择。

```jsonl
{"target_ref":"J2"}
{"view":"history","target_ref":"J2"}
```

### 6.3 结果怎样回给模型

下方九例用[原生七字段](../../../apps/novel_common/lib/novel_common/request_ir/content.ex#L133-L166)示意完整回执。除标明相接的翻页外，各例独立。引用、版本、覆盖和标记展示模型端语义，用于审阅，不能照抄到现有执行器。现有内部偏移由应用换成可用的单个续读值。没有该值时不出现续读字段。历史和暂缓本身的身份与来源仍须核实，不放入可取材的有效决定列表。后继写作工具根据实际覆盖、现行版本和权限单独提供可用材料引用。

#### 6.3.1 合查到两条取舍和一个暂缓事项

调用 `{}`。收信这场可以写。不能让收信人从尚未揭晓的信件中断定死因。第六章的限制没有扩大到全书。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "本页读到已定2项，暂缓1项。作者把这件事留到以后再定。原题和选项供核对，不是已定写法。",
      "decisions": [
        {
          "ref": "J1",
          "material_version": "vJ1",
          "data": {
            "statement": "全书最要紧的还是父子。",
            "scope": {
              "kind": "work"
            },
            "source": "作者原话"
          }
        },
        {
          "ref": "J3",
          "material_version": "vJ3",
          "data": {
            "statement": "这章只写他把信收起来，别揭晓信里写了什么。",
            "scope": {
              "kind": "chapter",
              "ref": "C6",
              "label": "第六章《拆信》"
            },
            "source": "作者原话"
          }
        }
      ],
      "later": [
        {
          "ref": "L1",
          "revision_ref": "vL1",
          "data": {
            "statement": "父亲的死因是意外，还是有人动了手脚？",
            "scope": {
              "kind": "work"
            },
            "source": "原题，作者点选稍后决定",
            "options": [
              "意外",
              "有人动了手脚"
            ]
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J1",
        "material_version": "vJ1"
      },
      {
        "ref": "J3",
        "material_version": "vJ3"
      }
    ],
    "versions": {
      "decisions": "decisions1",
      "later": "later1"
    },
    "coverage": {
      "decisions": "本书，已读完",
      "later": "本书，已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 6.3.2 只读暂缓，沿实际题面回查

调用 `{"view":"later"}`。一次只问这件事是否仍有待决内容。只有确实写到必须确定死因时才重提，沿本次可用的原项关联，不能把界面点选“稍后”当作选择其中一种死因。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "本页读到暂缓事项1项。未查已定取舍。作者把这件事留到以后再定。原题和选项供核对，不是已定写法。",
      "later": [
        {
          "ref": "L1",
          "revision_ref": "vL1",
          "data": {
            "statement": "父亲的死因是意外，还是有人动了手脚？",
            "scope": {
              "kind": "work"
            },
            "source": "原题，作者点选稍后决定",
            "options": [
              "意外",
              "有人动了手脚"
            ]
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {
      "later": "later2"
    },
    "coverage": {
      "later": "本书，已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 6.3.3 查同名人物的真实关联

调用 `{"target_ref":"P2"}`。不能把另一位沈砚的决定套过来。若还需要核对未关联的称呼，可在获准时只传查找词。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "没有查到与沈砚，县衙书吏明确关联的记录。可按称呼或原话再找，不能据此断定没有相关取舍。",
      "decisions": [],
      "later": []
    },
    "source_refs": [],
    "versions": {
      "decisions": "decisions3",
      "later": "later3"
    },
    "coverage": {
      "decisions": "仅 P2 的直接关联，已读完",
      "later": "仅 P2 的直接关联，已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 6.3.4 核实一次点选

调用 `{"target_ref":"J1"}`。本例为另一份独立原题。能说作者选了这一项，不能声称选项的每个字都是作者亲自输入。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "查到父子主线的现行记录。请按所列范围和条件理解。作者点选了“保留父子主线”。这是所选内容，不要说成作者亲自写下的原句。",
      "decisions": [
        {
          "ref": "J1",
          "material_version": "vChoice",
          "data": {
            "statement": "保留父子主线",
            "scope": {
              "kind": "work"
            },
            "source": "作者点选",
            "question": "父子与追查两条线，哪条作为主线？"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J1",
        "material_version": "vChoice"
      }
    ],
    "versions": {
      "decisions": "decisions4"
    },
    "coverage": {
      "decisions": "指定一项，已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 6.3.5 在历史里找到已撤下的要求

调用 `{"view":"history","query":"北坡"}`。撤回表示不再沿用，不证明换了墓地，不改旧章。这里只给了历史，不能据此取材。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "以下是所查范围的变更记录，仅供回查。要按现行取舍创作，请查当前有效项。这项已撤回，当前不再约束写法。更早的版本不会自动恢复。已查到撤回记录，未取得撤回原因。不能补写作者原话或改口原因。",
      "history": [
        {
          "ref": "J2",
          "revision_ref": "v1",
          "data": {
            "statement": "把前妻埋在北坡。",
            "scope": {
              "kind": "work"
            },
            "source": "旧版作者原话"
          }
        },
        {
          "ref": "J2",
          "revision_ref": "v2",
          "data": {
            "source": "作者撤回",
            "previous_ref": "v1",
            "outcome": "已撤回"
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {
      "history": "history5"
    },
    "coverage": {
      "history": "北坡命中的同一事项及已核去向，已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 6.3.6 第六章分页，暂缓还未读到

调用 `{"target_ref":"C6"}`。下次声明才出现 N1。待续部分没有用空数组替代。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_author_decisions",
      "summary": "这里只列和第六章《拆信》明确关联的记录。未绑定的称呼、其他范围的约定可能仍有关。暂缓事项本页尚未返回。本次只读到部分结果。要继续，向本工具只传 {\"cursor\":\"N1\"}。",
      "decisions": [
        {
          "ref": "J3",
          "material_version": "vJ3",
          "data": {
            "statement": "这章只写他把信收起来，别揭晓信里写了什么。",
            "scope": {
              "kind": "chapter",
              "ref": "C6",
              "label": "第六章《拆信》"
            },
            "source": "作者原话"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J3",
        "material_version": "vJ3"
      }
    ],
    "versions": {
      "decisions": "decisions6",
      "later": "later6"
    },
    "coverage": {
      "decisions": "本页已读到一条完整取舍",
      "later": "尚未返回"
    },
    "omissions": [
      "暂缓事项尚未返回"
    ],
    "next_cursor": "N1"
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 6.3.7 续页只发标记

调用 `{"cursor":"N1"}`。按两页的实际范围使用。同一作品其他范围的记录没有随之查完。

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_author_decisions",
      "summary": "本页读到已定0项，暂缓1项。作者把这件事留到以后再定。原题和选项供核对，不是已定写法。",
      "later": [
        {
          "ref": "L2",
          "revision_ref": "vL2",
          "data": {
            "statement": "第六章最后要不要让妹妹看见这封信，留到以后再定。",
            "scope": {
              "kind": "chapter",
              "ref": "C6",
              "label": "第六章《拆信》"
            },
            "source": "作者原话"
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {
      "decisions": "decisions6",
      "later": "later6"
    },
    "coverage": {
      "decisions": "第六章直接关联，上页已读完",
      "later": "第六章直接关联，本页已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 6.3.8 同一查询续页时原资料已变化

调用 `{"cursor":"N1"}`。与上一例互斥。没有取得第二页，不拼接异版。确认仍有可用章引用后按原条件重查。

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "read_author_decisions",
      "summary": "资料已变化，旧结果不能与当前内容拼接。请重新查第六章《拆信》直接关联的取舍。",
      "error_code": "source_changed"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "资料已变化，旧结果不能与当前内容拼接。请重新查第六章《拆信》直接关联的取舍。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 6.3.9 错误混用了续读和新条件

调用 `{"view":"later","cursor":"N1"}`。不执行查询，不丢弃原条件重试。

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "read_author_decisions",
      "summary": "未读取。cursor 不能和 view 同传。继续原查询只传 cursor，另查暂缓只传 view。",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未读取。cursor 不能和 view 同传。继续原查询只传 cursor，另查暂缓只传 view。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

### 6.4 落地与验收

先复用有效取舍与暂缓的现有读取，再把定点、原话、历史及分页的资格核实接入同一声明和执行路径。尤其要核对[取材选择](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L390-L450)、[暂缓重提](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L199)、[已有稿确认](../../../apps/novel_application/lib/novel_application/question_input.ex#L69-L101)各自的实际消费者。不得因合查把暂缓项升为创作材料，或漏掉原本有资格的关联稿。保留旧稿的取材来历，仍需核实下一稿是否真的遵从当前决定。具体实施与验收回到 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-read-review)。

<a id="decision-record-examples"></a>

## 7. 21A 新增作者取舍 · 现状与定稿原文对照（2026-12-28 作者确认）

[完整说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-author-decisions) · [动态供给](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-record-options) · [参数原文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-record-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-record-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-record-review)

### 7.1 怎样让决定进入下一稿

**已定的产品结果。** 作者说“全书最要紧的是父子，这一稿先试试第一人称”，主创应该写出第一人称试稿。换会话要能接着发展父子关系，不依靠作者再次提醒，也不自动把第一人称变成全书规则。沿[作者意图](../00-vision-and-engineering-roadmap.md#iterative-authoring)及[第六组定稿](#collaboration-scope)，普通创作交给主创理解。这里选引文是为了证明作者确实作过这项决定，文本由应用沿原输入取回。无需作者把自然话语整理成字段，也不把主创的理解伪装成作者原话。

**实发复核。** 在[同一百章窗口](#collaboration-evidence)查原生声明、对应响应顶层的调用和同一运行后继请求中的同号回执。基线 `e24314b7`。2,632 条物理请求提供现有取舍工具，未见独立 21A。85 次 `identify_author_decisions` 中，53 次参数数组含 `record`，35 次单项、18 次多项，其中 1 次还带了调整。79 个新增输入项中 78 个使用 `statement.quote`。按调用统计，不将同一件事的纠错、重发算作新增作者需求。

| 现象 | 影响与建议 |
|---|---|
| 53 次中 20 次回执只见提交，1 次只见重放，2 次同时有提交及未解决项，29 次外层成功但只有未解决项，另 1 次外层报错 | 不能把返回成功认成已记住。按项返回当前效力和未办原因。登记失败不等于作者没有说过。28/291 → 292 有一项未办、一项生效。28/151 → 152 有五项重放 |
| 上述回执中 19 次见 `author_source_required`。一次来源拒绝可以覆盖整份调用。另有 16 项 `invalid_decision_input`，此错误可由多种原因产生 | 来源唯一时绑定，多条时只列合格选项。28/291 的一条选句在当前原发言里没有逐字命中，另一条命中并生效。27/857 直接把 statement 填成字符串，858 改成对象也改变了选句，859 见成功，不能把原因全归为类型 |
| 26/439 → 440 两项本章反馈被选成全书并确实提交。另见[父子主题与情感方向同项的旧例](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L116-L127) | 全书始终需主动选择。拆开可独立改变的意思，保留不能拆散的条件和否定。格式正确仍可能误判范围，须以作者本意、实际供给与后继成稿一起核实 |

### 7.2 现有能力和需要调整的边界

| 现有依据 | 21A 建议 |
|---|---|
| [输入权限](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L92)、[模型实际所见](../../../apps/novel_application/lib/novel_application/session_history.ex#L901-L926)、[真实选句](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L43-L71) | 唯一可信来源无需再传身份。同一来源里的具体决定由主创选择。复用 14C 和时间纠正中的原话选择，应用算字节范围。不把唯一发言视为唯一决定，不要求给一整个混合委托盖章 |
| [原工具](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L19-L117)及[人物、章和资料定位](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L183-L227) | 保留 `items`，省掉动作、调用号、字节区间和版本。原 `scope.kind/chapter` 改为直接选范围。首次人物用原称呼，已有身份用短引用，应用还原实际读取及来源，不要求模型填写成对的内部引用 |
| [人物位置与编号](../../../apps/novel_domain/lib/novel_domain/work_decision_subject.ex#L8-L43)、[身份与小传解耦](../../../tasks/slices/VS-00G-fact-inventory-run/character-sources.md#L11-L16) | 同一处称呼可供多项独立决定复用。有编号也可暂时没有小传。现有[人物取舍的后台触发路径](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L42-L56)只按原职责处理真实变化，不重复建 Hook 或把后台建议当决定 |
| [题内点选](../../../apps/novel_persistence/lib/novel_persistence/author_question_resolution.ex#L85-L145)、[答复来源](../../../apps/novel_application/lib/novel_application/question_answers.ex#L391-L419)及[原暂缓调整](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L229-L246) | 现行 `adjust + later_ref` 只接本组有效自由答复。建议由 21A 表达首次说定。作者在主对话主动回答时，也须能沿本次真实输入与 20 已核的同一原项、范围和版本办理。该扩展未实现。只有阅读或仅有一项暂缓都不授予处理权。所指已清楚时不要求作者重答 |
| [原句与重放](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L160-L205)、[批次](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L12-L65)、[事务](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L398-L444) | 保留同目标幂等与真实版本竞争保护。对明确涉及多个对象的同一原句，联动核对操作键、原文重叠、同批竞争和[历史回执呈现](../../../apps/novel_persistence/lib/novel_persistence/work_decision_transcript.ex#L23-L44)。只拆调用不解决同源多目标。区分 [输入未通过](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L352-L376)、独立项未办、整个提交失败和提交结果暂时未知 |

### 7.3 完整声明、调用与回执

以下是设计示例，独立举例。各例先列应用已提供的真实来源条件，不将场景说明发给模型。每份声明只面向当次请求。完整回执沿[七字段](../../../apps/novel_common/lib/novel_common/request_ir/content.ex#L133-L166)示意，引用、版本与选项为示例数据。生产未接通。

#### 7.3.1 完整指令只要求选出持续有效的部分

这一稿按委托试第一人称。下次续写仍须把父子关系放在心上，不得把第一人称当全书要求。

> 全书最要紧的是父子。这一稿先试试第一人称。

**当次完整声明**

```json
{
  "name": "record_author_decisions",
  "description": "记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。\n作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。改口、撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。\n一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。\n本次已绑定一条作者发言（数据）当前委托的主输入\n只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。\n人物设定要指明是谁。同名先辨人，已有身份即使没有小传也沿用。\n已有对象未列出时先查清，不能省去人物或另建同名人物。\n先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。未办的说明原因，结果不明先查原回执。按有效取舍继续原委托，不把创作方向说成已经写进书里的事实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言中的新决定，一项也放在数组里。一项只记一件可以独立改变的事。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选择这项决定的连续原话。只选决定，保留理解它所需的上下文。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从所选发言中原样选取，不能概括、拼接或删掉限定。"},
                "occurrence": {"type":"integer","minimum":1,"description":"相同引文重复时，填它在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {"type":"string","enum":["work"],"description":"只在确属全书约定时选 work。"},
            "subject": {
              "description": "有明确对象时指明所指。作品方向等没有特定对象的取舍省略。",
              "type": "object",
              "properties": {
                "new_person": {"type":"string","minLength":1,"description":"仅作者这次明确引入新人时，填本条发言中的姓名或称呼原字。不能用代词、题面或自己补的名字。"},
                "occurrence": {"type":"integer","minimum":1,"description":"同名无法定位或多项需指明同一处称呼时，填它在整条发言中第几次出现，从 1 开始，按不重叠的称呼计数。同一人沿用同一处。"}
              },
              "required": ["new_person"],
              "additionalProperties": false
            }
          },
          "required": ["statement","scope"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"全书最要紧的是父子。"},"scope":"work"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "本次新增1项，均已生效。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J1",
          "revision_ref": "V1",
          "statement": "全书最要紧的是父子。",
          "scope": {"kind":"work"}
        }
      ]
    },
    "source_refs": [{"ref":"J1","material_version":"V1"}],
    "versions": {"decisions":"B1"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 7.3.2 从两条真实来源中选出一条，限定到章和同名人物

本例中的 A1、A2 已在同一组普通答复提交后按本次委托核过，若仅一条合格则不提供选择。写到第七章不能凭这条限制继续禁止拆信。

> A1　第六章改稿，先给我看一版。
>
> A2　只在第六章，收信的沈砚不能拆信，以后改这章也照办。

**当次完整声明**

```json
{
  "name": "record_author_decisions",
  "description": "记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。\n作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。改口、撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。\n一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。\n本次有多条可用发言，选真正作出决定的那一条。不同发言分开提交。\n只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。\n人物设定要指明是谁。同名先辨人，已有身份即使没有小传也沿用。\n要把以前暂缓的事定下来，先核对原项。不能另记一条绕过原问题。\n简短答复要能核对唯一所指。保留实际答复，不用题面或建议代写作者原话。\n先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。未办的说明原因，结果不明先查原回执。按有效取舍继续原委托，不把创作方向说成已经写进书里的事实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选本次说定这些取舍的作者发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"本组已提交的答复 · 第六章读稿安排\"},{\"value\":\"A2\",\"label\":\"本组已提交的答复 · 拆信限制\"}]"
      },
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言中的新决定，一项也放在数组里。一项只记一件可以独立改变的事。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选择这项决定的连续原话。只选决定，保留理解它所需的上下文。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从所选发言中原样选取，不能概括、拼接或删掉限定。"},
                "occurrence": {"type":"integer","minimum":1,"description":"相同引文重复时，填它在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {
              "type": "string",
              "enum": ["work","C6"],
              "description": "只在确属全书约定时选 work。只限一章且以后回改仍要遵守，选对应章。本次可选章节（数据）[{\"value\":\"C6\",\"label\":\"第六章《拆信》\"}]"
            },
            "subject": {
              "description": "有明确对象时指明所指。作品方向等没有特定对象的取舍省略。",
              "oneOf": [
                {
                  "type": "object",
                  "properties": {
                    "ref": {
                      "type": "string",
                      "enum": ["P1","P2","K1"],
                      "description": "选已核实的对象。已有身份不要按姓名另建。本次可选对象（数据）[{\"value\":\"P1\",\"label\":\"沈砚，收信人\"},{\"value\":\"P2\",\"label\":\"沈砚，县衙书吏\"},{\"value\":\"K1\",\"label\":\"资料《旧渡口》\"}]"
                    }
                  },
                  "required": ["ref"],
                  "additionalProperties": false
                },
                {
                  "type": "object",
                  "properties": {
                    "new_person": {"type":"string","minLength":1,"description":"仅作者这次明确引入新人时，填本条发言中的姓名或称呼原字。不能用代词、题面或自己补的名字。"},
                    "occurrence": {"type":"integer","minimum":1,"description":"同名无法定位或多项需指明同一处称呼时，填它在整条发言中第几次出现，从 1 开始，按不重叠的称呼计数。同一人沿用同一处。"}
                  },
                  "required": ["new_person"],
                  "additionalProperties": false
                }
              ]
            }
          },
          "required": ["statement","scope"],
          "additionalProperties": false
        }
      }
    },
    "required": ["author_content_source_ref","items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "author_content_source_ref": "A2",
  "items": [{"statement":{"quote":"只在第六章，收信的沈砚不能拆信，以后改这章也照办。"},"scope":"C6","subject":{"ref":"P1"}}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "本次新增1项，均已生效。未改正式作品。此项仅在第六章《拆信》适用。未改动其他取舍。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J3",
          "revision_ref": "V3",
          "statement": "只在第六章，收信的沈砚不能拆信，以后改这章也照办。",
          "scope": {"kind":"chapter","ref":"C6","label":"第六章《拆信》"},
          "subject": {"ref":"P1"}
        }
      ]
    },
    "source_refs": [{"ref":"J3","material_version":"V3"}],
    "versions": {"decisions":"B2"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 7.3.3 一项暂缓首次定案，另一项继续开放

L1 与 L2 是本组可以独立核实的两个问题。当前答复只让 L1 产生第一次有效决定，L2 原来已经暂缓，不能再次登记。示例的两项都沿原范围，无需指定人物。

> 全书都不揭晓父亲的死因。他到底怎么死的，以后再说。

**当次完整声明**

```json
{
  "name": "record_author_decisions",
  "description": "记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。\n作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。改口、撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。\n一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。\n本次已绑定一条作者发言（数据）本次自由答复 · 第一个问题\n只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。\n人物设定要指明是谁。同名先辨人，已有身份即使没有小传也沿用。\n首次说定暂缓事项时选原项，沿用原范围。只解决一部分就保留其余。界面已经办妥的不用再记。\n简短答复要能核对唯一所指。保留实际答复，不用题面或建议代写作者原话。\n先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。未办的说明原因，结果不明先查原回执。按有效取舍继续原委托，不把创作方向说成已经写进书里的事实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言中的新决定，一项也放在数组里。一项只记一件可以独立改变的事。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选择这项决定的连续原话。只选决定，保留理解它所需的上下文。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从所选发言中原样选取，不能概括、拼接或删掉限定。"},
                "occurrence": {"type":"integer","minimum":1,"description":"相同引文重复时，填它在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {"type":"string","enum":["work"],"description":"只在确属全书约定时选 work。"},
            "subject": {
              "description": "有明确对象时指明所指。作品方向等没有特定对象的取舍省略。",
              "oneOf": [
                {
                  "type": "object",
                  "properties": {
                    "ref": {
                      "type": "string",
                      "enum": ["P1"],
                      "description": "选已核实的对象。已有身份不要按姓名另建。本次可选对象（数据）[{\"value\":\"P1\",\"label\":\"沈砚，收信人\"}]"
                    }
                  },
                  "required": ["ref"],
                  "additionalProperties": false
                },
                {
                  "type": "object",
                  "properties": {
                    "new_person": {"type":"string","minLength":1,"description":"仅作者这次明确引入新人时，填本条发言中的姓名或称呼原字。不能用代词、题面或自己补的名字。"},
                    "occurrence": {"type":"integer","minimum":1,"description":"同名无法定位或多项需指明同一处称呼时，填它在整条发言中第几次出现，从 1 开始，按不重叠的称呼计数。同一人沿用同一处。"}
                  },
                  "required": ["new_person"],
                  "additionalProperties": false
                }
              ]
            },
            "later_ref": {
              "type": "string",
              "enum": ["L1","L2"],
              "description": "只选本次确已说定的原暂缓事项，不再填 scope。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"是否在书里揭晓父亲死因？ · 全书\"},{\"value\":\"L2\",\"label\":\"父亲究竟怎么死的？ · 全书\"}]"
            }
          },
          "required": ["statement"],
          "additionalProperties": false,
          "oneOf": [
            {"required":["scope"],"not":{"required":["later_ref"]}},
            {"required":["later_ref"],"not":{"anyOf":[{"required":["scope"]},{"required":["subject"]}]}}
          ]
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"全书都不揭晓父亲的死因。"},"later_ref":"L1"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "是否揭晓父亲死因已首次说定，原暂缓事项已结束。未改正式作品。只解决了是否揭晓。真正死因仍未定。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "L1",
          "revision_ref": "V5",
          "statement": "全书都不揭晓父亲的死因。",
          "scope": {"kind":"work"},
          "question": "是否在书里揭晓父亲死因？"
        }
      ]
    },
    "source_refs": [{"ref":"L1","material_version":"V5"}],
    "versions": {"decisions":"B3"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 7.3.4 同一句话明确指向两个可独立改口的对象

这里是希望两人各自成立的设定。若作者说的是“他们从不一起下水”，关系是一个完整意思，不拆成两条不会游泳的设定。这份回执是调整同源多目标约束后的预期。

> 沈砚和柳三娘都不会游水。

**当次完整声明**

```json
{
  "name": "record_author_decisions",
  "description": "记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。\n作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。改口、撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。\n一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。\n本次已绑定一条作者发言（数据）当前委托的主输入\n只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。\n人物设定要指明是谁。同名先辨人，已有身份即使没有小传也沿用。\n先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。未办的说明原因，结果不明先查原回执。按有效取舍继续原委托，不把创作方向说成已经写进书里的事实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言中的新决定，一项也放在数组里。一项只记一件可以独立改变的事。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选择这项决定的连续原话。只选决定，保留理解它所需的上下文。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从所选发言中原样选取，不能概括、拼接或删掉限定。"},
                "occurrence": {"type":"integer","minimum":1,"description":"相同引文重复时，填它在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {"type":"string","enum":["work"],"description":"只在确属全书约定时选 work。"},
            "subject": {
              "description": "有明确对象时指明所指。作品方向等没有特定对象的取舍省略。",
              "oneOf": [
                {
                  "type": "object",
                  "properties": {
                    "ref": {
                      "type": "string",
                      "enum": ["P1","P3"],
                      "description": "选已核实的对象。已有身份不要按姓名另建。本次可选对象（数据）[{\"value\":\"P1\",\"label\":\"沈砚，收信人\"},{\"value\":\"P3\",\"label\":\"柳三娘\"}]"
                    }
                  },
                  "required": ["ref"],
                  "additionalProperties": false
                },
                {
                  "type": "object",
                  "properties": {
                    "new_person": {"type":"string","minLength":1,"description":"仅作者这次明确引入新人时，填本条发言中的姓名或称呼原字。不能用代词、题面或自己补的名字。"},
                    "occurrence": {"type":"integer","minimum":1,"description":"同名无法定位或多项需指明同一处称呼时，填它在整条发言中第几次出现，从 1 开始，按不重叠的称呼计数。同一人沿用同一处。"}
                  },
                  "required": ["new_person"],
                  "additionalProperties": false
                }
              ]
            }
          },
          "required": ["statement","scope"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "items": [
    {"statement":{"quote":"沈砚和柳三娘都不会游水。"},"scope":"work","subject":{"ref":"P1"}},
    {"statement":{"quote":"沈砚和柳三娘都不会游水。"},"scope":"work","subject":{"ref":"P3"}}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "本次新增2项，均已生效。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J7",
          "revision_ref": "V7",
          "statement": "沈砚和柳三娘都不会游水。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P1"}
        },
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J8",
          "revision_ref": "V8",
          "statement": "沈砚和柳三娘都不会游水。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P3"}
        }
      ]
    },
    "source_refs": [{"ref":"J7","material_version":"V7"},{"ref":"J8","material_version":"V8"}],
    "versions": {"decisions":"B4"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 7.3.5 一条发言首次引入人物，原话分项

假设这是作者明确新设的人物。两个意思对应同一发言里唯一的“沈砚”，各有独立决定。可以撤掉怕水，保留账房。

> 沈砚是账房。他怕水。

沿用 7.3.1 的声明形状，绑定本例本条实际来源。

**模型调用**

```json
{
  "items": [
    {"statement":{"quote":"沈砚是账房。"},"scope":"work","subject":{"new_person":"沈砚"}},
    {"statement":{"quote":"他怕水。"},"scope":"work","subject":{"new_person":"沈砚"}}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "本次新增2项，均已生效。未改正式作品。已按这次称呼关联沈砚，尚未写入正式小传。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J9",
          "revision_ref": "V9",
          "statement": "沈砚是账房。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P4","name":"沈砚"}
        },
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J10",
          "revision_ref": "V10",
          "statement": "他怕水。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P4","name":"沈砚"}
        }
      ]
    },
    "source_refs": [{"ref":"J9","material_version":"V9"},{"ref":"J10","material_version":"V10"}],
    "versions": {"decisions":"B5"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 7.3.6 一项有效，另一条选句并未出现在原话里

此为错误调用示例。第二项漏掉限定且改了意思，无法核准原句。只从原发言重新选择“结尾不解释那声钟。”，第一项不再办。

> 全书以父子关系为主线。结尾不解释那声钟。

沿用 7.3.1 的声明形状，绑定本例本条实际来源。

**模型调用**

```json
{
  "items": [{"statement":{"quote":"全书以父子关系为主线。"},"scope":"work"},{"statement":{"quote":"全书不能出现钟声。"},"scope":"work"}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "已生效1项，另有1项未办。只处理未办项。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J11",
          "revision_ref": "V11",
          "statement": "全书以父子关系为主线。",
          "scope": {"kind":"work"}
        },
        {"outcome":"unresolved","reason":"invalid_decision_input","summary":"没有在所选发言中找到这段连续原话。请核对原句，不要改写。"}
      ]
    },
    "source_refs": [{"ref":"J11","material_version":"V11"}],
    "versions": {"decisions":"B6"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 7.3.7 一次登记重放时，原版已经撤回

同 7.3.1 的原提交在后续撤回后被重放。现有回执解释当时办过什么，不能由此恢复旧要求。

> 全书最要紧的是父子。这一稿先试试第一人称。

沿用 7.3.1 的声明形状，绑定本例本条实际来源。

**模型调用**

```json
{"items":[{"statement":{"quote":"全书最要紧的是父子。"},"scope":"work"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "这次提交曾生效，所指版本现已失效。没有恢复旧内容。",
      "facts": [
        {
          "outcome": "replayed",
          "active": false,
          "decision_ref": "J1",
          "revision_ref": "V1",
          "statement": "全书最要紧的是父子。",
          "scope": {"kind":"work"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 7.3.8 参数形状错误，整次未执行

这里没有通过参数校验。修正原调用前不能说已登记。

> 全书最要紧的是父子。

沿用 7.3.1 的声明形状，绑定本例本条实际来源。

**模型调用**

```json
{"items":[{"statement":"全书最要紧的是父子。","scope":"work"}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "record_author_decisions",
      "summary": "参数有误，本次未登记。items[0].statement 需要原话选择对象，请在 statement.quote 中选择连续原话。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["items",0,"statement"],"rule":"type","expected":"object","actual_type":"string"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "参数有误，本次未登记。items[0].statement 需要原话选择对象，请在 statement.quote 中选择连续原话。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

### 7.4 需要保留的反例

- “这是反派的自白。‘沈砚就是凶手。’你觉得可信么？”可以直接分析。角色台词和提问不能登记成作者决定。
- “这一版别拆信”只约束当前稿。“这章以后怎么改都不能拆信”是章级取舍，要有实际章引用。尚未建章时保留眼前委托，不改投全书。作者明确要留白与把具体选择推迟到日后区分处理。
- 作者在主对话说定已有暂缓问题时，若原项尚未核实，补查 20。只有查到了不等于已获作者授权。作者说“同意”且有多个可能指向时，先找真实的原题和选项，不得把建议当作手写输入。
- 一条决定已经提交成功，可在同轮实际收到并核实回执后取材。不能把未返回的结果补到同批稿件。新会话检验是否按当前决定继续创作，读过旧稿不能恢复已撤项。
- 旧授权重放、范围选择错误、部分未办、断线结果未知分别核实。仍要交稿时完成原委托，不能用一句“记住了”代替作品交付。

<a id="decision-revision-examples"></a>

## 8. 21B 修订作者取舍 · 现状与定稿原文对照（2026-12-28 作者确认）

[四段说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-author-decisions) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-revision-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-revision-parameters) · [反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-revision-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-revision-review)

### 8.1 已有设计和当前证据

**创作结果。** 早期[父子主线样本](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L125-L127)里，主创曾把主题和情感走向记在同一项。作者只改“越查越恨父亲”，后来“全书最要紧的是父子”从当时的有效取舍中消失。大纲与试稿里仍写父子。已有[同项局部保留及分别登记的直接产品测试](../../../apps/novel_application/test/novel_application/work_decisions_test.exs#L1364-L1473)覆盖这两种情况。本次审查代码和已有证据，未运行测试。期望换会话写下一场时，主创仍能以父子关系为主线，用儿子追查时的新犹豫改变选择，不为复述旧决定打断作者。

**当前调用。** 按[同一百章窗口](#collaboration-evidence)复核，生产基线 `e24314b7`。模型工具内未见独立 21B。85 次现有取舍调用中 9 次包含指向已定目标的 `adjust`，均未带 `later_ref`。按响应顶层的实际调用与同运行后继请求中相同调用号核对，只计相应修订项，不能把其他新增或撤销结果算进来。2 次参数拒绝，4 次目标核验未通过，1 次竞争未办，2 次提交。它们包括重试和混合操作，并非九次独立的作者改口。

| 日/行，含后继回执 | 核实的现象 | 设计含义 |
|---|---|---|
| 25/52 → 53、54 → 55 | 同批撤回与修订返回竞争，下一次修订返回 work_decision_changed | 区分同一次输入分别授权不同项和对同一目标的竞争。不能让作者重复发送同一句话 |
| 26/443 → 448 | 首次多填 subject 且少 keep。444 的调整收到 work_decision_changed。重读后又因 subject 被拒。447 提交，448 有一条调整、四条独立保留 | 原对象、已绑定范围和版本由应用从已读同版取舍取得。修订一项带出四份保留内容，作者只改了一项 |
| 26/447 对照[第 39 章实际结果](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2197-L2199) | 对同请求中确切引用的旧项逐段核对，69 个字符中 66 个被四段保留，余下 3 个均为标点。原本仅指一章的意见仍列作全书范围 | [现有检查](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L63-L85)能核不重叠、长度小于整项，无法证明真正换掉了哪一处。局部须正面选出被替代的旧意。范围本身错误时不沿错范围写入 |
| 27/200 → 204 | 一次调整未办，同批另一项新增成功。201 再次调整仍未办，203 核到原项后提交并独立保留一项 | 结果按目标给出。4 次 work_decision_changed 都未在对应物理请求中找到所填读取号和原项原件的组合。[原分支](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L265-L284)把读取、范围、当前身份、版本不符都归在同一原因下。不能推定有四次真实并发修改 |

### 8.2 设计取舍

| 可选做法 | 代价和判断 |
|---|---|
| 保留现有 `keep:[]` 表达整项替换 | 旧契约的显式空数组能防漏填，仍需让主创理解空数组的业务后果。[第六组定稿](#collaboration-scope)已经明确整项不再要求空清单 |
| 只选新原话，缺 keep 即整项覆盖 | 最短，但漏选保留内容和主动替换整项完全相同。只靠应用把旧话按标点分开也不能判断前后条件或两句话是不是同一个意思 |
| **已确定用显式 replace** | 整项只选 whole。局部多指明一处被替换的旧原话，换来可核对的旧文去留。新旧原话均沿真实来源定位。只在需要时选择仍有效的旧内容，已单独登记的其他项无须重抄 |

沿[原话和独立项](../adr/ADR-0038-work-author-decisions.md#L97-L109)，整项内部可适配现有空清单，局部的独立保留沿用[原有身份、旧区间和来源](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L87-L116)。明确替换区间、限定条件和按目标汇总已按本次设计确认，尚未接通。只在同一旧项内核对文字关系，不能自动决定语义，不能把“没选”当成对其他取舍的撤销。同源多目标涉及[现有重叠判断](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L160-L205)与[按目标还原回执](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L25-L65)，与 21A 一起核实。

**条件的反例。** 如果旧决定是“只有父亲在场时，她才会把账本交给掌柜”，改成“交给女儿，条件不变”，把“只有父亲在场时”拆成另一个独立决定，主创仍可能在父亲缺席时交出账本。只有在应用能沿现有决定来源保留本次限定、向 20 和后继取材提供真实关系，并能在再改口时准确处理时，才给 `as_condition`。不再增加一个工具。若没接通且新原话不完整，不能用整项替换造成永久丢失，可以按当次委托试写，说明未办之处。不能把旧原句、应用拼接或模型改写冒充作者新原话。

**作者纠正适用范围。** “我说的是这一稿”时，普通改稿沿 18。确曾误登记时，依据作者实际决定处理错误项，明确要求取消旧限制沿 21C。若另有独立章级约定才核对应章，不得为了通过 21B 而把“仅此章”存回全书或擅自一撤一建。需要整体迁移范围的场景不在已有 21B 资格内，不能先撤旧项造成决定丢失。作者只改变内容且前文未改时，沿[跨会话续写](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L676-L680)交出新方向的续稿，并指出待衔接原句。

### 8.3 四份完整声明与九组调用回执

下列按定稿列出假设状态。短引用由当次请求提供，示例身份和版本不能照抄。第一例仅说明本次只提供整项时的行为，不按目标多少判断是否支持局部。第二例给独立保留，第三例才提供条件，第四例演示同次委托内多条已提交答复。其他情形沿相应声明。来源标签是数据，不能替代原始输入。各例除明确沿用外互相独立。

#### 8.3.1 原本分开登记，只改人物走向

假设本次仅开放整项替换。主题原已另记，与 J2 无关。即使只剩 J2，仍明确选它和整项。成功后还须按委托交简纲，不改正式大纲。

> 我改主意了，儿子越查越舍不得恨父亲。其他照旧，先给我一版简纲。

**当次完整声明**

```json
{
  "name": "revise_author_decisions",
  "description": "按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。\n已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。\n一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。\n本次已绑定作者发言（数据）当前委托的主输入\n整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。\n本次只提供整项替换。若原项还有别的意思须保留，不要提交。\n未列出的目标先查作者取舍，读全当前有效项后再选。\n先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
        "items": {
          "type": "object",
          "properties": {
            "target_ref": {
              "type": "string",
              "enum": ["J2"],
              "description": "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）[{\"value\":\"J2\",\"label\":\"全书 · 儿子越查越恨父亲。\"}]"
            },
            "statement": {
              "type": "object",
              "description": "选本次作者发言中能说明新决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，保留所指、否定、条件和例外，不改写、不拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "replace": {"type":"string","enum":["whole"],"description":"whole 表示这条原决定整体被替代。"}
          },
          "required": ["target_ref","statement","replace"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"target_ref":"J2","statement":{"quote":"儿子越查越舍不得恨父亲。"},"replace":"whole"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订1项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J2",
          "previous_ref": "J2v1",
          "revision_ref": "J2v2",
          "statement": "儿子越查越舍不得恨父亲。",
          "scope": {"kind":"work"}
        }
      ]
    },
    "source_refs": [{"ref":"J2","material_version":"J2v2"}],
    "versions": {"decisions":"B1"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 8.3.2 主题和人物走向原来混在一条

主创选出旧说法和仍独立成立的主题。修订沿 J1，独立主题取得自己的引用和原出处。另一条已有约定 J3 完全不动。后续既能沿用主题，也能单独再改。

> 我改主意了，儿子越查越舍不得恨父亲。其他照旧。

**当次完整声明**

```json
{
  "name": "revise_author_decisions",
  "description": "按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。\n已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。\n一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。\n本次已绑定作者发言（数据）当前委托的主输入\n整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。\n只改原项中的一部分，replace 选被替代的旧原话，keep 逐项选仍独立成立的旧原话。不能只替换标点，也不能漏掉仍有效的意思。\n本次只能独立保留旧取舍。旧条件无法分开时不要拆成单独要求，也不要改用整项覆盖。\n未列出的目标先查作者取舍，读全当前有效项后再选。\n先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
        "items": {
          "type": "object",
          "properties": {
            "target_ref": {
              "type": "string",
              "enum": ["J1","J3"],
              "description": "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）[{\"value\":\"J1\",\"label\":\"全书 · 全书最要紧的是父子，我想让儿子越查越恨父亲。\"},{\"value\":\"J3\",\"label\":\"全书 · 父亲为什么离家，永远不直接揭晓。\"}]"
            },
            "statement": {
              "type": "object",
              "description": "选本次作者发言中能说明新决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，保留所指、否定、条件和例外，不改写、不拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "replace": {"description":"whole 表示这条原决定整体被替代。局部修订时选原项中被替代的连续原话。"},
            "keep": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "逐项选原项中仍有效的部分，保留必要语境。与被替代部分不能重叠，不能整条照留。",
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"只从目标当前的 statement 里原样选取。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              }
            }
          },
          "required": ["target_ref","statement","replace"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"replace":{"type":"string","enum":["whole"]}},"not":{"required":["keep"]}},
            {
              "properties": {
                "replace": {
                  "type": "object",
                  "properties": {
                    "quote": {"type":"string","minLength":1,"description":"只从目标当前的 statement 里原样选取。"},
                    "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                  },
                  "required": ["quote"],
                  "additionalProperties": false
                }
              },
              "required": ["keep"]
            }
          ]
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "items": [
    {
      "target_ref": "J1",
      "statement": {"quote":"儿子越查越舍不得恨父亲。"},
      "replace": {"quote":"我想让儿子越查越恨父亲。"},
      "keep": [{"quote":"全书最要紧的是父子"}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订1项，另保留1项原有取舍。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J1",
          "previous_ref": "J1v1",
          "revision_ref": "J1v2",
          "statement": "儿子越查越舍不得恨父亲。",
          "scope": {"kind":"work"},
          "retained": [
            {
              "decision_ref": "J8",
              "revision_ref": "J8v1",
              "active": true,
              "statement": "全书最要紧的是父子",
              "scope": {"kind":"work"},
              "retained_from": "J1v1"
            }
          ]
        }
      ]
    },
    "source_refs": [{"ref":"J1","material_version":"J1v2"},{"ref":"J8","material_version":"J8v1"}],
    "versions": {"decisions":"B2"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 8.3.3 旧条件仍然限定新决定

以已真实核到“她”是柳三娘为前提。只改交给谁，“只有父亲在场时”要继续约束交付行为。假设条件已能保真进入 20、后继取材和再次改口。未接通时不发送此选项，不把条件单独存成另一条决定。

> 她改把账本交给女儿。条件不变。

**当次完整声明**

```json
{
  "name": "revise_author_decisions",
  "description": "按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。\n已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。\n一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。\n本次已绑定作者发言（数据）本次对原题的自由答复\n简短答复只沿能核准的原题和唯一所指理解。不能用题面代替作者答复。\n整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。\n只改原项中的一部分，replace 选被替代的旧原话，keep 逐项选仍独立成立的旧原话。不能只替换标点，也不能漏掉仍有效的意思。\n旧条件只限定这次新说法时，在 keep 的对应片段填 as_condition=true，不把条件单独记成决定。\n未列出的目标先查作者取舍，读全当前有效项后再选。\n先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
        "items": {
          "type": "object",
          "properties": {
            "target_ref": {
              "type": "string",
              "enum": ["J4"],
              "description": "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）[{\"value\":\"J4\",\"label\":\"全书 · 柳三娘 · 只有父亲在场时，她才会把账本交给掌柜。\"}]"
            },
            "statement": {
              "type": "object",
              "description": "选本次作者发言中能说明新决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，保留所指、否定、条件和例外，不改写、不拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "replace": {"description":"whole 表示这条原决定整体被替代。局部修订时选原项中被替代的连续原话。"},
            "keep": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "逐项选原项中仍有效的部分，保留必要语境。与被替代部分不能重叠，不能整条照留。",
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"只从目标当前的 statement 里原样选取。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"},
                  "as_condition": {"type":"boolean","const":true,"description":"仅在这段旧话是新决定仍需沿用的条件时填 true。独立保留的意思不填。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              }
            }
          },
          "required": ["target_ref","statement","replace"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"replace":{"type":"string","enum":["whole"]}},"not":{"required":["keep"]}},
            {
              "properties": {
                "replace": {
                  "type": "object",
                  "properties": {
                    "quote": {"type":"string","minLength":1,"description":"只从目标当前的 statement 里原样选取。"},
                    "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                  },
                  "required": ["quote"],
                  "additionalProperties": false
                }
              },
              "required": ["keep"]
            }
          ]
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "items": [
    {
      "target_ref": "J4",
      "statement": {"quote":"她改把账本交给女儿。"},
      "replace": {"quote":"她才会把账本交给掌柜。"},
      "keep": [{"quote":"只有父亲在场时","as_condition":true}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订1项。未改正式作品。“只有父亲在场时”仍限定这项新决定，不单独生效。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J4",
          "previous_ref": "J4v1",
          "revision_ref": "J4v2",
          "statement": "她改把账本交给女儿。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P1","name":"柳三娘"},
          "conditions": [{"quote":"只有父亲在场时","source_revision_ref":"J4v1"}]
        }
      ]
    },
    "source_refs": [{"ref":"J4","material_version":"J4v2"}],
    "versions": {"decisions":"B3"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 8.3.4 同一句改口对应两个不同人物

两条答复已提交且可独立处理。先只办 A1，两人原各有取舍，共用同一作者原句不共用人物身份。假设应用已经接通同源多目标。A2 另选来源办理。

> A1　沈砚和柳三娘以后都改用短刀。
> A2　第六章回去时改走旱路。

**当次完整声明**

```json
{
  "name": "revise_author_decisions",
  "description": "按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。\n已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。\n一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。\n多条发言分开提交，选择真正作出这次改口的发言。\n简短答复只沿能核准的原题和唯一所指理解。不能用题面代替作者答复。\n整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。\n只改原项中的一部分，replace 选被替代的旧原话，keep 逐项选仍独立成立的旧原话。不能只替换标点，也不能漏掉仍有效的意思。\n本次只能独立保留旧取舍。旧条件无法分开时不要拆成单独要求，也不要改用整项覆盖。\n未列出的目标先查作者取舍，读全当前有效项后再选。\n先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。",
  "input_schema": {
    "type": "object",
    "properties": {
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选作者这次确实改口的发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"第一题答复 · 改兵器\"},{\"value\":\"A2\",\"label\":\"第二题答复 · 第六章返程\"}]"
      },
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
        "items": {
          "type": "object",
          "properties": {
            "target_ref": {
              "type": "string",
              "enum": ["J5","J6","J7"],
              "description": "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）[{\"value\":\"J5\",\"label\":\"全书 · 沈砚 · 沈砚以后用长刀。\"},{\"value\":\"J6\",\"label\":\"全书 · 柳三娘 · 柳三娘以后用长刀。\"},{\"value\":\"J7\",\"label\":\"仅第六章《夜渡》 · 两人乘船回去。\"}]"
            },
            "statement": {
              "type": "object",
              "description": "选本次作者发言中能说明新决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，保留所指、否定、条件和例外，不改写、不拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "replace": {"description":"whole 表示这条原决定整体被替代。局部修订时选原项中被替代的连续原话。"},
            "keep": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "逐项选原项中仍有效的部分，保留必要语境。与被替代部分不能重叠，不能整条照留。",
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"只从目标当前的 statement 里原样选取。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              }
            }
          },
          "required": ["target_ref","statement","replace"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"replace":{"type":"string","enum":["whole"]}},"not":{"required":["keep"]}},
            {
              "properties": {
                "replace": {
                  "type": "object",
                  "properties": {
                    "quote": {"type":"string","minLength":1,"description":"只从目标当前的 statement 里原样选取。"},
                    "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                  },
                  "required": ["quote"],
                  "additionalProperties": false
                }
              },
              "required": ["keep"]
            }
          ]
        }
      }
    },
    "required": ["author_content_source_ref","items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [
    {"target_ref":"J5","statement":{"quote":"沈砚和柳三娘以后都改用短刀。"},"replace":"whole"},
    {"target_ref":"J6","statement":{"quote":"沈砚和柳三娘以后都改用短刀。"},"replace":"whole"}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订2项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J5",
          "previous_ref": "J5v1",
          "revision_ref": "J5v2",
          "statement": "沈砚和柳三娘以后都改用短刀。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P2","name":"沈砚"}
        },
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J6",
          "previous_ref": "J6v1",
          "revision_ref": "J6v2",
          "statement": "沈砚和柳三娘以后都改用短刀。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P1","name":"柳三娘"}
        }
      ]
    },
    "source_refs": [{"ref":"J5","material_version":"J5v2"},{"ref":"J6","material_version":"J6v2"}],
    "versions": {"decisions":"B4"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 8.3.5 另一条作者发言，只改既有章范围

沿上一例声明，假设原题已明确是第六章的持续安排，且这一轮仍有两个合格来源和同版 J7。原范围直接沿用，不能把章节号改成全书。若只是试写另一版，则无需此调用。

> A2　第六章回去时改走旱路。

调用形状沿 8.3.4。

**模型调用**

```json
{
  "author_content_source_ref": "A2",
  "items": [{"target_ref":"J7","statement":{"quote":"第六章回去时改走旱路。"},"replace":"whole"}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订1项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J7",
          "previous_ref": "J7v1",
          "revision_ref": "J7v2",
          "statement": "第六章回去时改走旱路。",
          "scope": {"kind":"chapter","ref":"C6","label":"第六章《夜渡》"}
        }
      ]
    },
    "source_refs": [{"ref":"J7","material_version":"J7v2"}],
    "versions": {"decisions":"B5"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 8.3.6 两个目标，一项已变化

第 4 例的另一种结果。两项明确可分别办理，J6 在准备时已经换版。核 J6 后再看这次原话是否仍适用，不能重新提交已成功的 J5。事务本身失败则按实际回滚说明。

> A1　沈砚和柳三娘以后都改用短刀。

调用形状沿 8.3.4。

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [
    {"target_ref":"J5","statement":{"quote":"沈砚和柳三娘以后都改用短刀。"},"replace":"whole"},
    {"target_ref":"J6","statement":{"quote":"沈砚和柳三娘以后都改用短刀。"},"replace":"whole"}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "本次已修订1项，1项未办。只处理未办项。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J5",
          "previous_ref": "J5v1",
          "revision_ref": "J5v2",
          "statement": "沈砚和柳三娘以后都改用短刀。",
          "scope": {"kind":"work"},
          "subject": {"ref":"P2","name":"沈砚"}
        },
        {
          "outcome": "unresolved",
          "decision_ref": "J6",
          "reason": "work_decision_changed",
          "summary": "这项取舍已变化。原调用未改动它，重读现行内容再判断。"
        }
      ]
    },
    "source_refs": [{"ref":"J5","material_version":"J5v2"}],
    "versions": {"decisions":"B6"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 8.3.7 旧内容只剩标点被替代

错误示例。结构能解析，但把实际上应替代的旧走向也放进了保留项，不能提交。此处假设应用已经具备核对选段覆盖的能力。

> 儿子越查越舍不得恨父亲。

调用形状沿 8.3.2。

**模型调用**

```json
{
  "items": [
    {
      "target_ref": "J1",
      "statement": {"quote":"儿子越查越舍不得恨父亲。"},
      "replace": {"quote":"，"},
      "keep": [{"quote":"全书最要紧的是父子"},{"quote":"我想让儿子越查越恨父亲。"}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "本次没有修订生效。没有选出实质被替代的旧内容。不能整条照留或只改分隔符。",
      "facts": [{"outcome":"unresolved","decision_ref":"J1","reason":"invalid_kept_selection"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 8.3.8 同一提交重放，原修订已失效

第 1 例原提交的回查结果。该版本后来又被修订或撤回，不重新向模型开放已失效目标。回查不会恢复旧版。

> 我改主意了，儿子越查越舍不得恨父亲。其他照旧，先给我一版简纲。

调用形状沿 8.3.1。

**模型调用**

```json
{"items":[{"target_ref":"J2","statement":{"quote":"儿子越查越舍不得恨父亲。"},"replace":"whole"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "这次修订已办过，没有重复改动。请按当前效力使用。这版后来已变化或撤回，没有恢复旧内容。请查当前取舍。",
      "facts": [
        {
          "outcome": "replayed",
          "active": false,
          "decision_ref": "J2",
          "previous_ref": "J2v1",
          "revision_ref": "J2v2",
          "statement": "儿子越查越舍不得恨父亲。",
          "scope": {"kind":"work"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 8.3.9 没有选择替换范围

错误示例。缺少 replace 时不允许默认为整项，也不把现有正文交给其他写入口。

> 儿子越查越舍不得恨父亲。

调用形状沿 8.3.2。

**模型调用**

```json
{"items":[{"target_ref":"J1","statement":{"quote":"儿子越查越舍不得恨父亲。"}}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "请明确整项替换或指出局部改动。不能省略 replace，也不要填空的 keep。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["items",0,"replace"],"rule":"required","expected":true,"actual_type":"missing"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "请明确整项替换或指出局部改动。不能省略 replace，也不要填空的 keep。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

<a id="decision-withdrawal-examples"></a>

## 9. 21C 撤回作者取舍 · 现状与定稿原文对照（2026-12-28 作者确认）

[工具级原文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-author-decisions) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-withdrawal-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-withdrawal-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#decision-withdrawal-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#decision-withdrawal-review)

### 9.1 已有设计、当前情况和已定分工

**作者能够收回一项限制，后面仍然有选择。** 取消“儿子最后必须原谅父亲”只让结局重新开放。前文为和解留下的铺垫仍在，下一稿可以继续探索这些铺垫，也可以让人物走向别处。若作者已明确改成“儿子永远不原谅父亲”，按 21B。只让当稿试写另一种结局，交给创作工具。若已另有正式大纲、作品约束或原文证据，21C 不改变它们。主创说明真正影响后文的差异，不要把每次撤回都变成一次问答。

| 已有依据 | 已有能力与缺口 | 工具设计定稿 |
|---|---|---|
| [作品决定及撤回后效力](../adr/ADR-0038-work-author-decisions.md#L97-L120)与[现有输入](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L71-L100) | 原工具要填动作、作者来源、原读取身份、范围和 keep，整项明确空清单。撤回记录保留旧文字，不能把旧文字当本次指令 | 沿 20 和已定 21A、21B，唯一发言自动绑定，明确选出授权原句和范围。应用沿原项还原对象与版本。界面[亲自撤回](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L500-L526)继续走原路径，已经成功不再让主创重办 |
| [同一来源与版本竞争](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L158-L205)及[真实提交](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L389-L467) | 批内重叠原话可被当成竞争，原操作键仅依作者输入和选段生成。按同句拆成多调用仍会遇到竞争或不同目标的原提交冲突 | 由应用把同一段授权对应的明确目标分别核实，既保护对同一目标的重放，也允许同源的不同目标。不能简单放开重复提交和任意换绑。真实提交、目标、版本及原文范围同时参与核对，不能按数组顺序或模型调用号判断是否已经办理 |
| [旧项内保留](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L63-L141)及[直接产品测试](../../../apps/novel_application/test/novel_application/work_decisions_test.exs#L1474-L1527) | 已支持局部撤销时保留两项独立原话，现有模型接口只明确选择保留部分。现有[回执](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L25-L92)将保留项也列入结果 | 沿 21B 正面选择要撤的旧内容，保留部分随目标给出。原项 inactive 是撤回效果。条件不能单独成立时不把它当成新决定 |
| [旧稿与原依据](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L566)、[实际依赖查询](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L154-L171)和[沿稿修订](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L410-L423)及[独立依据继承](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L224-L238) | 已经区分明确撤回和没有查到。相关稿件的原版本及依赖仍需保留 | 旧稿继续可读，撤回部分退出当前依据。保留项成为独立项时按新身份和来源供给、按实际使用取材。现有旧稿仅凭原引用退出不能证明新身份已经被模型读到，须核对后继请求。不把原项失效扩大成其他方向、正式事实及手改一起失效 |

### 9.2 真实调用为什么需要一次明确指定多项

沿[本页同一作品和统计口径](#collaboration-evidence)，源码基线 `e24314b7`。12 月 24–28 日现存物理请求未见独立 21C。在 85 次原工具调用中，4 次运行内共 24 次调用含 `withdraw`，含 56 个撤回输入项。其中 43 个带空 `keep`，另 13 个分属两次缺少 `keep` 的拒绝调用，没有非空局部保留样本。24 次中 5 次只见撤回成功，1 次既有成功也有未办，16 次外层成功但只有未办结果，2 次形状不合规。按调用数统计，包含重复尝试及一次混合修订，不推断作者提出了 24 个独立要求。

- [第 13 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1719-L1725)的稿件评价和一次性入书委托需要从长期取舍中解除。25/435 两个目标共用一处原话均未解决。436 撤掉一项，438、440 再办另一项收到原提交冲突。只把长原话换成同一句中的另一截不解决身份核实。
- [第 39 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2197-L2204)的 26/452 漏填保留数组。453 一次撤六项与 455 同轮分别提交六次，后继请求中各有六项竞争未办。460 的七个目标中一个生效、六个未办。原任务记录了后续作者在界面逐条撤下余下五项，最终七条误写或重复均已撤回，另外两条人物设定保留。不能把中间失败误报为目前还有六项待办。
- 27/207 两个目标未核准，后来 209 与 211 重新办理，分别在后继请求看见 `committed` 和 `active=false`。不能把撤回后不再有效理解成工具失败。

**输入取舍。** 单目标字段最接近 21B，但同一句撤多项时会重复摘录同一原话。按定稿保留单来源和 `items`，每组使用一次 `statement` 和一个非空 `target_refs` 数组。整项可多目标，局部每组一个目标。一个旧项内撤多处时按同版选段一次办理，防止多次操作竞争同一旧版。代价是单项也需用数组。禁止另设单数别名、依赖展示次序、通配清空或见到相似内容自动代选。动态声明减少可选范围，不能代签语义和合法授权。

### 9.3 四份声明及九组调用回执

下列按定稿列出假设状态，引用和版本只用于示意，不能贴进现行工具。除注明的重放外，按各自的输入及回执独立理解。用于对照整项、多项、局部、多来源、部分成功和重放。没有假设真实桌面已经提供新入口。

#### 9.3.1 整项撤回，结局重新开放

例中当前只提供整项。作者放开了结局，儿子仍可能原谅父亲。既有故事和已经写成的结尾保持原样。

> 取消儿子最后必须原谅父亲这条要求。

**当次完整声明**

```json
{
  "name": "withdraw_author_decisions",
  "description": "按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。\n作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。\n一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。\n本次已绑定作者发言（数据）当前委托的主输入\n整项撤回填 whole，不传 keep。只撤所选目标，不能按列表位置或最近一批代选。\n本次只可整项撤回。只想撤一部分时不要提交整项。\n缺目标时先查作者取舍，读全当前有效项。没查到不代表已经撤回。\n先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按本次发言中的撤回要求分组，只有一组也放进数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取连续原话，保留对象、范围、否定和例外，不概括或拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "target_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）[{\"value\":\"J1\",\"label\":\"全书 · 儿子最后必须原谅父亲。\"}]",
              "items": {"type":"string","enum":["J1"]}
            },
            "withdraw": {"type":"string","enum":["whole"],"description":"whole 只撤回列出的整项。"}
          },
          "required": ["statement","target_refs","withdraw"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"取消儿子最后必须原谅父亲这条要求。"},"target_refs":["J1"],"withdraw":"whole"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已撤回1项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J1",
          "previous_ref": "J1v1",
          "revision_ref": "J1v2",
          "scope": {"kind":"work"},
          "withdrawn": ["儿子最后必须原谅父亲。"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 9.3.2 撤去合并项中的一处，留下两项独立原话

旧项内只撤“用刀”。原合并项退出，两项保留内容沿原出处取得独立身份，指向同一个沈砚。柳三娘的水性不受影响。

> 只撤掉沈砚用刀这条，职业和水性都照旧。

**当次完整声明**

```json
{
  "name": "withdraw_author_decisions",
  "description": "按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。\n作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。\n一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。\n本次已绑定作者发言（数据）本次主对话补充\n整项撤回填 whole，不传 keep。只撤所选目标，不能按列表位置或最近一批代选。\n同一句明确撤回多项时，原话只选一次，在 target_refs 逐一列出原项。不同撤回要求分组，同一原项只列一次。\n局部撤回每组只选一个目标。withdraw 列要撤的旧原话，keep 列仍独立成立的旧原话。两边不能重叠或漏掉实质内容。\n不能只撤条件让原要求变得更宽，也不能把条件单独留下。无法完整保留其余意思时先不改这项。\n缺目标时先查作者取舍，读全当前有效项。没查到不代表已经撤回。\n先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按本次发言中的撤回要求分组，只有一组也放进数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取连续原话，保留对象、范围、否定和例外，不概括或拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "target_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）[{\"value\":\"J2\",\"label\":\"全书 · 沈砚 · 沈砚是捕快，用刀，不识水性。\"},{\"value\":\"J3\",\"label\":\"全书 · 柳三娘 · 柳三娘不识水性。\"}]",
              "items": {"type":"string","enum":["J2","J3"]}
            },
            "withdraw": {"description":"whole 只撤回列出的整项。只撤部分时，用数组选出同一原项内要撤的旧原话。"},
            "keep": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"只从所选目标当前的 statement 中原样选取。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              },
              "description": "逐项选出同一原项里仍独立有效的旧原话，连同必要的条件和例外保留。"
            }
          },
          "required": ["statement","target_refs","withdraw"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"withdraw":{"type":"string","enum":["whole"]}},"not":{"required":["keep"]}},
            {
              "properties": {
                "withdraw": {
                  "type": "array",
                  "minItems": 1,
                  "uniqueItems": true,
                  "items": {
                    "type": "object",
                    "properties": {
                      "quote": {"type":"string","minLength":1,"description":"只从所选目标当前的 statement 中原样选取。"},
                      "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                    },
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                },
                "target_refs": {"maxItems":1}
              },
              "required": ["keep"]
            }
          ]
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "items": [
    {
      "statement": {"quote":"只撤掉沈砚用刀这条，职业和水性都照旧。"},
      "target_refs": ["J2"],
      "withdraw": [{"quote":"用刀"}],
      "keep": [{"quote":"沈砚是捕快"},{"quote":"不识水性"}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已办理1项撤回，其中1项只撤一部分，另保留2项原有取舍。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J2",
          "previous_ref": "J2v1",
          "revision_ref": "J2v2",
          "scope": {"kind":"work"},
          "withdrawn": ["用刀"],
          "subject": {"ref":"P1","name":"沈砚"},
          "retained": [
            {
              "decision_ref": "J13",
              "revision_ref": "J13v1",
              "retained_from": "J2v1",
              "statement": "沈砚是捕快",
              "active": true,
              "scope": {"kind":"work"},
              "subject": {"ref":"P1","name":"沈砚"}
            },
            {
              "decision_ref": "J14",
              "revision_ref": "J14v1",
              "retained_from": "J2v1",
              "statement": "不识水性",
              "active": true,
              "scope": {"kind":"work"},
              "subject": {"ref":"P1","name":"沈砚"}
            }
          ]
        }
      ]
    },
    "source_refs": [{"ref":"J13","material_version":"J13v1"},{"ref":"J14","material_version":"J14v1"}],
    "versions": {"decisions":"B2"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 9.3.3 同一句明确撤回六项，保留另一项

假设这六条限制都曾误记为全书取舍，模型已经逐一核对。授权只选一次。J10 不提交。以下是解决同源多目标冲突后的预期，非原记录复原。

> 查案、旧布包、渡口、寄信、雪天和对白这六条限制全撤。沈砚是捕快这条别动。

**当次完整声明**

```json
{
  "name": "withdraw_author_decisions",
  "description": "按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。\n作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。\n一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。\n本次已绑定作者发言（数据）当前委托的主输入\n整项撤回填 whole，不传 keep。只撤所选目标，不能按列表位置或最近一批代选。\n同一句明确撤回多项时，原话只选一次，在 target_refs 逐一列出原项。不同撤回要求分组，同一原项只列一次。\n局部撤回每组只选一个目标。withdraw 列要撤的旧原话，keep 列仍独立成立的旧原话。两边不能重叠或漏掉实质内容。\n不能只撤条件让原要求变得更宽，也不能把条件单独留下。无法完整保留其余意思时先不改这项。\n缺目标时先查作者取舍，读全当前有效项。没查到不代表已经撤回。\n先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按本次发言中的撤回要求分组，只有一组也放进数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取连续原话，保留对象、范围、否定和例外，不概括或拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "target_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）[{\"value\":\"J4\",\"label\":\"全书 · 不再查案。\"},{\"value\":\"J5\",\"label\":\"全书 · 不用旧布包。\"},{\"value\":\"J6\",\"label\":\"全书 · 不写渡口。\"},{\"value\":\"J7\",\"label\":\"全书 · 不再寄信。\"},{\"value\":\"J8\",\"label\":\"全书 · 不写雪天。\"},{\"value\":\"J9\",\"label\":\"全书 · 省去对白。\"},{\"value\":\"J10\",\"label\":\"全书 · 沈砚是捕快。\"}]",
              "items": {"type":"string","enum":["J4","J5","J6","J7","J8","J9","J10"]}
            },
            "withdraw": {"description":"whole 只撤回列出的整项。只撤部分时，用数组选出同一原项内要撤的旧原话。"},
            "keep": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"只从所选目标当前的 statement 中原样选取。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              },
              "description": "逐项选出同一原项里仍独立有效的旧原话，连同必要的条件和例外保留。"
            }
          },
          "required": ["statement","target_refs","withdraw"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"withdraw":{"type":"string","enum":["whole"]}},"not":{"required":["keep"]}},
            {
              "properties": {
                "withdraw": {
                  "type": "array",
                  "minItems": 1,
                  "uniqueItems": true,
                  "items": {
                    "type": "object",
                    "properties": {
                      "quote": {"type":"string","minLength":1,"description":"只从所选目标当前的 statement 中原样选取。"},
                      "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                    },
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                },
                "target_refs": {"maxItems":1}
              },
              "required": ["keep"]
            }
          ]
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "items": [
    {
      "statement": {"quote":"查案、旧布包、渡口、寄信、雪天和对白这六条限制全撤。沈砚是捕快这条别动。"},
      "target_refs": ["J4","J5","J6","J7","J8","J9"],
      "withdraw": "whole"
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已撤回6项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J4",
          "previous_ref": "J4v1",
          "revision_ref": "J4v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不再查案。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J5",
          "previous_ref": "J5v1",
          "revision_ref": "J5v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不用旧布包。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J6",
          "previous_ref": "J6v1",
          "revision_ref": "J6v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不写渡口。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J7",
          "previous_ref": "J7v1",
          "revision_ref": "J7v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不再寄信。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J8",
          "previous_ref": "J8v1",
          "revision_ref": "J8v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不写雪天。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J9",
          "previous_ref": "J9v1",
          "revision_ref": "J9v2",
          "scope": {"kind":"work"},
          "withdrawn": ["省去对白。"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 9.3.4 多条作者来源，原要求只限一章

本组两个答复均已提交，主创判断只有 A1 取消了既有要求。撤回 J11 不表示柳三娘已经上船，保留同书另一条关于信件的要求。

> A1　把柳三娘第六章不能上船的限制取消。
> A2　拆信的事先讨论。

**当次完整声明**

```json
{
  "name": "withdraw_author_decisions",
  "description": "按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。\n作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。\n一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。\n多条发言分开提交，选实际提出撤回的那一条。\n简短答复须能核实唯一所指。题面、建议和旧答复不能代替本次授权。\n整项撤回填 whole，不传 keep。只撤所选目标，不能按列表位置或最近一批代选。\n同一句明确撤回多项时，原话只选一次，在 target_refs 逐一列出原项。不同撤回要求分组，同一原项只列一次。\n局部撤回每组只选一个目标。withdraw 列要撤的旧原话，keep 列仍独立成立的旧原话。两边不能重叠或漏掉实质内容。\n不能只撤条件让原要求变得更宽，也不能把条件单独留下。无法完整保留其余意思时先不改这项。\n缺目标时先查作者取舍，读全当前有效项。没查到不代表已经撤回。\n先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。",
  "input_schema": {
    "type": "object",
    "properties": {
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选作者这次明确撤回要求的发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"第一题答复 · 原先的登船限制\"},{\"value\":\"A2\",\"label\":\"第二题答复 · 信件\"}]"
      },
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按本次发言中的撤回要求分组，只有一组也放进数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取连续原话，保留对象、范围、否定和例外，不概括或拼接。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "target_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）[{\"value\":\"J11\",\"label\":\"仅第六章《夜渡》 · 柳三娘不得上船。\"},{\"value\":\"J12\",\"label\":\"全书 · 沈砚 · 沈砚不能拆信。\"}]",
              "items": {"type":"string","enum":["J11","J12"]}
            },
            "withdraw": {"description":"whole 只撤回列出的整项。只撤部分时，用数组选出同一原项内要撤的旧原话。"},
            "keep": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"只从所选目标当前的 statement 中原样选取。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              },
              "description": "逐项选出同一原项里仍独立有效的旧原话，连同必要的条件和例外保留。"
            }
          },
          "required": ["statement","target_refs","withdraw"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"withdraw":{"type":"string","enum":["whole"]}},"not":{"required":["keep"]}},
            {
              "properties": {
                "withdraw": {
                  "type": "array",
                  "minItems": 1,
                  "uniqueItems": true,
                  "items": {
                    "type": "object",
                    "properties": {
                      "quote": {"type":"string","minLength":1,"description":"只从所选目标当前的 statement 中原样选取。"},
                      "occurrence": {"type":"integer","minimum":1,"description":"旧引文重复时，填在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"}
                    },
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                },
                "target_refs": {"maxItems":1}
              },
              "required": ["keep"]
            }
          ]
        }
      }
    },
    "required": ["author_content_source_ref","items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [{"statement":{"quote":"把柳三娘第六章不能上船的限制取消。"},"target_refs":["J11"],"withdraw":"whole"}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已撤回1项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J11",
          "previous_ref": "J11v1",
          "revision_ref": "J11v2",
          "scope": {"kind":"chapter","ref":"C6","label":"第六章《夜渡》"},
          "withdrawn": ["柳三娘不得上船。"],
          "subject": {"ref":"P2","name":"柳三娘"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 9.3.5 同一原项撤去两处不相邻的内容

同一版 J2 只交一次。保留下来的“用刀”沿用原人物身份和出处。不能把其中一处先提交后拿旧版办理另一处。

> 把沈砚是捕快和不识水性这两条撤掉，用刀保留。

调用形状沿 9.3.2。

**模型调用**

```json
{
  "items": [
    {
      "statement": {"quote":"把沈砚是捕快和不识水性这两条撤掉，用刀保留。"},
      "target_refs": ["J2"],
      "withdraw": [{"quote":"沈砚是捕快"},{"quote":"不识水性"}],
      "keep": [{"quote":"用刀"}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已办理1项撤回，其中1项只撤一部分，另保留1项原有取舍。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J2",
          "previous_ref": "J2v1",
          "revision_ref": "J2v2",
          "scope": {"kind":"work"},
          "withdrawn": ["沈砚是捕快","不识水性"],
          "subject": {"ref":"P1","name":"沈砚"},
          "retained": [
            {
              "decision_ref": "J15",
              "revision_ref": "J15v1",
              "retained_from": "J2v1",
              "statement": "用刀",
              "active": true,
              "scope": {"kind":"work"},
              "subject": {"ref":"P1","name":"沈砚"}
            }
          ]
        }
      ]
    },
    "source_refs": [{"ref":"J15","material_version":"J15v1"}],
    "versions": {"decisions":"B5"},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 9.3.6 独立目标中一项在准备时已换版

第 3 例的另一种结果。J7 已变化，其他五项可独立办理。若原事务发生整体回滚，则不能报五项成功。只补查 J7 当前有效内容，不自动转投。

> 查案、旧布包、渡口、寄信、雪天和对白这六条限制全撤。沈砚是捕快这条别动。

调用形状沿 9.3.3。

**模型调用**

```json
{
  "items": [
    {
      "statement": {"quote":"查案、旧布包、渡口、寄信、雪天和对白这六条限制全撤。沈砚是捕快这条别动。"},
      "target_refs": ["J4","J5","J6","J7","J8","J9"],
      "withdraw": "whole"
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已办理5项，另有1项未办。只处理未办项。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J4",
          "previous_ref": "J4v1",
          "revision_ref": "J4v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不再查案。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J5",
          "previous_ref": "J5v1",
          "revision_ref": "J5v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不用旧布包。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J6",
          "previous_ref": "J6v1",
          "revision_ref": "J6v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不写渡口。"]
        },
        {
          "decision_ref": "J7",
          "outcome": "unresolved",
          "reason": "work_decision_changed",
          "summary": "目标已变化，未撤回新版。请重读当前决定，核对本次要求是否仍适用。"
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J8",
          "previous_ref": "J8v1",
          "revision_ref": "J8v2",
          "scope": {"kind":"work"},
          "withdrawn": ["不写雪天。"]
        },
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J9",
          "previous_ref": "J9v1",
          "revision_ref": "J9v2",
          "scope": {"kind":"work"},
          "withdrawn": ["省去对白。"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 9.3.7 重放原提交，原项已失效

已核到第 1 例的原提交和对应结果。这是原提交的幂等回读，不会把 J1 的旧版重新列成可撤目标。

> 取消儿子最后必须原谅父亲这条要求。

调用形状沿 9.3.1。

**模型调用**

```json
{"items":[{"statement":{"quote":"取消儿子最后必须原谅父亲这条要求。"},"target_refs":["J1"],"withdraw":"whole"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "这次撤回已办过，未重复执行。请核对仍有效的保留项。",
      "facts": [
        {
          "outcome": "replayed",
          "active": false,
          "decision_ref": "J1",
          "previous_ref": "J1v1",
          "revision_ref": "J1v2",
          "scope": {"kind":"work"},
          "withdrawn": ["儿子最后必须原谅父亲。"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 9.3.8 只交代撤去的内容，遗漏仍应保留的旧意

错误示例。结构有效，但旧项中的“不识水性”既未撤也未保留，不能让职业与水性一起消失。核准后只补正该目标。

> 只撤掉沈砚用刀这条，职业和水性都照旧。

调用形状沿 9.3.2。

**模型调用**

```json
{
  "items": [
    {
      "statement": {"quote":"只撤掉沈砚用刀这条，职业和水性都照旧。"},
      "target_refs": ["J2"],
      "withdraw": [{"quote":"用刀"}],
      "keep": [{"quote":"沈砚是捕快"}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "本次未撤回任何取舍。“不识水性”尚未说明去留。请核对原项，不能默认为已撤回。",
      "facts": [{"decision_ref":"J2","outcome":"unresolved","reason":"invalid_kept_selection"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 9.3.9 漏填撤回范围，形状不成立

错误示例。原句中有“撤掉”也不能替代对范围的明确选择。不能将漏填处理成整项。

> 只撤掉沈砚用刀这条，职业和水性都照旧。

调用形状沿 9.3.2。

**模型调用**

```json
{"items":[{"statement":{"quote":"只撤掉沈砚用刀这条，职业和水性都照旧。"},"target_refs":["J2"]}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "请明确整项或所撤部分。不能省略 withdraw，不能用空的 keep 表示整项。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["items",0,"withdraw"],"rule":"required","expected":true,"actual_type":"missing"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "请明确整项或所撤部分。不能省略 withdraw，不能用空的 keep 表示整项。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

<a id="deferred-choice-examples"></a>

## 10. 22A 记录暂缓事项 · 现状与定稿原文对照（2026-12-28 作者确认）

[工具说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#defer-author-choice) · [条件原文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-choice-options) · [字段](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-choice-parameters) · [反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-choice-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#deferred-choice-review)

### 10.1 先用作品判断该不该记

按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)与[统一交付](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)，作者可以先写再选。应用需要在同书下一次真正用得上时找回当初的问题，主创能分清已经写明、仍待作者决定和仅作试用的不同依据。

| 作者表达或实际动作 | 处理及边界 |
|---|---|
| “这章先不揭晓。” | 当章写法已明确。仅改当稿沿 18，明确持续遵循时沿 21A 或 21B。不能推断作者另有一件“等我定谜底”的委托 |
| “到底是谁送的信，返乡时再决定。” | 22A 只记送信人未定及原话条件。可以写收信，不能给送信人编一个确定答案。返乡是重提线索，不是作品内部章节引用 |
| “先按父亲送的试两段。” | 只按这次假设写，不自动记暂缓或定案。若原来已经暂缓，该选择仍在 |
| “两个结尾都留着。”“这两个结尾选哪个，等我读完后文再定。” | 前者是保留稿件，后者才明确暂缓一次选择。只关联作者所指的两个真实版本。推迟选稿不等于另行推迟稿中所有情节 |
| “原来必须和解那条取消。结局怎么收，写完第三卷再选。” | 有两种明确效果。21C 核实撤回原限制，22A 留下独立待定问题。不能靠一项成功同时宣称另一项已办。依赖原要求已解除才能成立时先核撤回结果 |
| 只跳过一道题、放下尚未采用的稿件、关闭窗口或只说想听听建议 | 无实际暂缓授权，不记。真实原件、问答及恢复点保留各自语义 |
| 明确点选“稍后决定”并已提交 | 确认应用实际结果，不再调用 22A。不是所有问题都提供同样的按钮。未提交的输入不作为授权 |

### 10.2 源码与实际证据

**当前源码，基线 `e24314b7`。**

| 现行入口 | 真实行为及本次调整 |
|---|---|
| [主对话原话](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L91-L118)与[登记分支](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L229-L252) | 已支持选发言、原话、work 或有依据的 chapter，`defer` 不接受 subject 和 target。没有 22A 的原题、选稿和共用原话分项字段。选句的来源核准继续由 [AuthorInput](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L92) 承担 |
| [作者界面](../../../frontend/src/components/workbench/AgentRunAnswerPrompt.tsx#L189-L217)、[实际可用动作](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L2184-L2187)、[重提与普通题](../../../apps/novel_application/lib/novel_application/later_question.ex#L201-L209) | 普通可办原题可点稍后。已是重提的题有查证入口，确认组受其自身实际选项约束。[提交](../../../apps/novel_persistence/lib/novel_persistence/author_question_resolution.ex#L85-L114)使用原题面和 work 范围，带问题、实际选项及可得原件。[答题原题标为暂缓](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L663-L670)。这条路径不等于主对话已有相同的定向办理能力 |
| [现有回执](../../../apps/novel_application/lib/novel_application/work_decision_batch.ex#L52-L91)、[领域记录](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L37-L46)与[两种查询](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L39-L64) | 暂缓记录仍可能 active=true，当前取舍查询和有效材料选择均排除 defer。模型要看到“已经记下，答案尚未确定”。[later_entry](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L207-L219)有 ref、版本、范围及可用原件线索，后续沿 20 使用 |
| [已有暂缓重提](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L204)与[同组自由答复](../../../apps/novel_application/lib/novel_application/question_answers.ex#L391-L418) | 原记录及实际已读版本决定能否沿用。只读查证和授权试读仍按[真实状态](../../../apps/novel_application/lib/novel_application/later_question.ex#L20-L61)处理。首次定案沿 21A，已有实际选项或稿件处置按真实结果接续，不新建第二项 |

**证据分开看。** [2026-12-14 船期的真实桌面记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1211-L1224)既有对话暂缓也有按钮暂缓。同书换会话写收拾桌子未被船期打断，写次晨是否接人时重提了原题，答后同一事项进入已定并继续试写。另一次[两项分别暂缓](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1268-L1272)只处理了同行问题，仍未写到作者要求的交票结果。不能靠少问问题、缩短交稿来代替完成委托。这里引用当时原任务的结论，没有重新取回已清理的历史原件，也未复跑旧环境。

复核[同一百章作品窗口](#collaboration-evidence)的 2,775 条物理请求，2,632 条提供现有取舍工具，未见独立 22A。85 次相关调用中没有在可解析的条目里看到 `operation=defer`，其中一次 items 结构不合规。34 次实际查询 later 在同运行后继请求中均找到对应回执，6 次为空，28 次返回同一条记录、同一版本。其中 26/475 → 476 的条目含题面所在的 statement、范围和选项。不能凭这些数字断定暂缓是从哪个入口提交的，更不能声称新版已实测。[第 39 章原任务](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2202)另有真实点选记录。

**设计定稿。** 最小输入保留一项作者原句及一种范围依据。只有多个独立问题共用一次延期意愿才加 `topics`。原题的选项、原件和已核范围由应用继承。无题选稿将实际原件放在一个 `material_refs` 数组里，不要求模型重编问题、摘要、理由、选项或期限。后续仍沿[必答与免打扰对照](../acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)，不新建逐章提醒 Hook、稿件库存或定时器。

### 10.3 四种动态声明和九组调用回执

以下按定稿示意不同状态下发给主创的内容，独立入口尚未实施。示例编号不代表固定目标，不把当前题面、稿件名或作者数据当工具指令。具体选项只在声明和执行都能兑现时发送。材料线索沿原件使用，不增加底层范围类型。第 6 例说明并发时如何识别已有结果，不要求按界面再做一次工具调用。

#### 10.3.1 无题无稿，留到具体场景再决定

原话足以辨认船期，第二天是故事中的重提线索。可继续写收拾桌子，不应替船家给出答复。

> 船家去哪天接沈砚，留到写第二天的场景时再定。先写他在屋里收拾桌子。

**当次完整声明**

```json
{
  "name": "defer_author_choice",
  "description": "记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。\n作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。\n一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。\n本次已绑定作者发言（数据）当前委托的主输入\n本次只能按原话和适用范围登记。\n没有原题或稿件也能记。原话要说清待选的事和暂缓意愿，适用范围与再谈时机分开。\n缺少对应的章、原题或稿件时，先核对已有资料，不能改成全书问题来绕过。\n先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从本次发言中原样选取。不要抄题面或用自己的概括替代。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {"type":"string","enum":["work"],"description":"独立问题用 work 表示本书层面的选择。"}
          },
          "required": ["statement","scope"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"船家去哪天接沈砚，留到写第二天的场景时再定。"},"scope":"work"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下1件暂缓事项，答案仍未定。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L1",
          "revision_ref": "L1v1",
          "statement": "船家去哪天接沈砚，留到写第二天的场景时再定。",
          "source": "作者原话",
          "scope": {"kind":"work"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 10.3.2 两件事共用一次暂缓意愿

沿原话里的两个独立所指各产生一个未决事项，均带返乡时再谈的条件。决定死因时不能把儿子也当成已经知情。

> 父亲的死因和儿子是否知道真相，都等返乡再定。

**当次完整声明**

```json
{
  "name": "defer_author_choice",
  "description": "记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。\n作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。\n一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。\n本次已绑定作者发言（数据）本次委托的主输入\n本次只能按原话和适用范围登记。\n没有原题或稿件也能记。原话要说清待选的事和暂缓意愿，适用范围与再谈时机分开。\n同一句话把几件独立的事一起推迟，才用 topics 分别指出。一个问题的不同答案不用拆。\n缺少对应的章、原题或稿件时，先核对已有资料，不能改成全书问题来绕过。\n先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从本次发言中原样选取。不要抄题面或用自己的概括替代。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {
              "type": "string",
              "enum": ["work","C6"],
              "description": "独立问题用 work 表示本书层面的选择。只涉及某一章时选该章。可选章节（数据）[{\"value\":\"C6\",\"label\":\"第六章《拆信》\"}]"
            },
            "topics": {
              "type": "array",
              "minItems": 2,
              "uniqueItems": true,
              "description": "仅限同一范围、共用一句暂缓原话的多个独立问题。每个问题选一处，不列备选答案。",
              "items": {
                "type": "object",
                "properties": {
                  "quote": {"type":"string","minLength":1,"description":"从本项 statement.quote 中原样选出一件能单独决定的事。"},
                  "occurrence": {"type":"integer","minimum":1,"description":"相同片段重复时，填在本项 statement.quote 里第几次出现，从 1 开始，重叠也计入。"}
                },
                "required": ["quote"],
                "additionalProperties": false
              }
            }
          },
          "required": ["statement","scope"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "items": [
    {
      "statement": {"quote":"父亲的死因和儿子是否知道真相，都等返乡再定。"},
      "scope": "work",
      "topics": [{"quote":"父亲的死因"},{"quote":"儿子是否知道真相"}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下2件暂缓事项，答案仍未定。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L2",
          "revision_ref": "L2v1",
          "statement": "父亲的死因和儿子是否知道真相，都等返乡再定。",
          "source": "作者原话",
          "scope": {"kind":"work"},
          "topic": "父亲的死因"
        },
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L3",
          "revision_ref": "L3v1",
          "statement": "父亲的死因和儿子是否知道真相，都等返乡再定。",
          "source": "作者原话",
          "scope": {"kind":"work"},
          "topic": "儿子是否知道真相"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 10.3.3 作者在主对话明确推迟其中一题

假设 Q1、Q2 均为本次真实提供的待答题，只有 Q1 明确暂缓。Q2 转入讨论还是仍需回答按原话和问答契约判断，不能替它点选。这里假设原题与定向暂缓已能在一个事务中处理。

> 同行这件事以后再定。交不交当票这题我还想听听你的看法。

**当次完整声明**

```json
{
  "name": "defer_author_choice",
  "description": "记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。\n作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。\n一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。\n本次已绑定作者发言（数据）本次主对话补充\n每项只填scope、question_ref中的一个。\n没有原题或稿件也能记。原话要说清待选的事和暂缓意愿，适用范围与再谈时机分开。\n作者指的是已有问题时选 question_ref。应用沿原题保留范围、选项和关联原件，不把题面当作作者说过的话。\n只有“这个以后再定”之类的简答时先查清所指。只看见一个问题或一份稿，仍须核对作者说的是不是它。\n已有暂缓事项不重复登记，也不因再次暂缓就算作已答或代选。\n缺少对应的章、原题或稿件时，先核对已有资料，不能改成全书问题来绕过。\n先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从本次发言中原样选取。不要抄题面或用自己的概括替代。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {"type":"string","enum":["work"],"description":"独立问题用 work 表示本书层面的选择。"},
            "question_ref": {
              "type": "string",
              "enum": ["Q1","Q2"],
              "description": "选这次确实要推迟的原题。本次可选问题（数据）[{\"value\":\"Q1\",\"label\":\"柳三娘明早是否同行？\"},{\"value\":\"Q2\",\"label\":\"沈砚进店后交不交当票？\"}]"
            }
          },
          "required": ["statement"],
          "additionalProperties": false,
          "oneOf": [
            {"required":["scope"],"not":{"anyOf":[{"required":["question_ref"]}]}},
            {"required":["question_ref"],"not":{"anyOf":[{"required":["scope"]}]}}
          ]
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"同行这件事以后再定。"},"question_ref":"Q1"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下1件暂缓事项，答案仍未定。未改正式作品。原题已转为稍后决定，不再等这次回答。其余问题按原状态继续。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L4",
          "revision_ref": "L4v1",
          "statement": "同行这件事以后再定。",
          "source": "作者原话",
          "scope": {"kind":"work"},
          "question_ref": "Q1",
          "question": "柳三娘明早是否同行？",
          "options": ["同行","留下"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 10.3.4 交付了两份结尾，还没有选稿原题

当前委托只有所指的两份实际交付。A1 的两稿择一是一件事。按甲稿试接的要求留在本次委托，不能据此定稿，也不创建“下一章任务”。

> A1　第七章这两个结尾用哪一个，等我读完下一章再选。先按甲稿试接一小段。
> A2　渡口搬到哪里我们先讨论。

**当次完整声明**

```json
{
  "name": "defer_author_choice",
  "description": "记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。\n作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。\n一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。\n多条发言分开提交，选作者明确要求稍后再定的那一条。\n每项只填scope、material_refs中的一个。\n没有原题或稿件也能记。原话要说清待选的事和暂缓意愿，适用范围与再谈时机分开。\n没有对应原题、作者明确把选稿留到以后，才用 material_refs。只选这次一起待选的实际版本，不按标题、稿号或先后猜。\n只有“这个以后再定”之类的简答时先查清所指。只看见一个问题或一份稿，仍须核对作者说的是不是它。\n已有暂缓事项不重复登记，也不因再次暂缓就算作已答或代选。\n作者指定某稿或某种假设试写，只在本次授权内使用，原选择仍未定。\n缺少对应的章、原题或稿件时，先核对已有资料，不能改成全书问题来绕过。\n先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。",
  "input_schema": {
    "type": "object",
    "properties": {
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选实际表达暂缓的发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"主输入 · 第七章两份结尾\"},{\"value\":\"A2\",\"label\":\"本次答复 · 渡口的去向\"}]"
      },
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从本次发言中原样选取。不要抄题面或用自己的概括替代。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "scope": {"type":"string","enum":["work"],"description":"独立问题用 work 表示本书层面的选择。"},
            "material_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "选择同一件选稿事项涉及的原件。一份也用数组。本次可选原件（数据）[{\"value\":\"D1\",\"label\":\"第七章 · 甲稿 · 带走布和纸\"},{\"value\":\"D2\",\"label\":\"第七章 · 乙稿 · 只带走纸\"}]",
              "items": {"type":"string","enum":["D1","D2"]}
            }
          },
          "required": ["statement"],
          "additionalProperties": false,
          "oneOf": [
            {"required":["scope"],"not":{"anyOf":[{"required":["material_refs"]}]}},
            {"required":["material_refs"],"not":{"anyOf":[{"required":["scope"]}]}}
          ]
        }
      }
    },
    "required": ["author_content_source_ref","items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [{"statement":{"quote":"第七章这两个结尾用哪一个，等我读完下一章再选。"},"material_refs":["D1","D2"]}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下1件暂缓事项，答案仍未定。未改正式作品。2份原件对应一件暂缓事项，未采用或舍弃任何一稿。本次试写或比较不解决原选择，不能据此定稿。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L5",
          "revision_ref": "L5v1",
          "statement": "第七章这两个结尾用哪一个，等我读完下一章再选。",
          "source": "作者原话",
          "material_refs": ["D1","D2"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 10.3.5 仅一个已核实章节适用

问题只涉及第六章。重写第六章时如果必须写到是否拆信，就先核是否已有答案。不能据此约束全书。

> 第六章最后要不要拆信，改这章时再定。

调用形状沿 10.3.2。

**模型调用**

```json
{"items":[{"statement":{"quote":"第六章最后要不要拆信，改这章时再定。"},"scope":"C6"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下1件暂缓事项，答案仍未定。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L6",
          "revision_ref": "L6v1",
          "statement": "第六章最后要不要拆信，改这章时再定。",
          "source": "作者原话",
          "scope": {"kind":"chapter","ref":"C6","label":"第六章《拆信》"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 10.3.6 同一件事再次明确推迟

与第 3 例不同，假设主创调用后，同一原题的界面暂缓已先提交。应用核到同一真实原项，返回既有结果，不能追加一条。若已有成功回执，主创无需再调用。

> 同行这件事以后再定。

调用形状沿 10.3.3。

**模型调用**

```json
{"items":[{"statement":{"quote":"同行这件事以后再定。"},"question_ref":"Q1"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "这件事已在稍后决定中，沿用原项，未重复登记。作者已选择稍后决定，原项已保存，不需要重记。",
      "facts": [
        {
          "outcome": "existing",
          "state": "deferred",
          "later_ref": "L4",
          "revision_ref": "L4v1",
          "source": "作者已在界面选择稍后决定",
          "scope": {"kind":"work"},
          "question_ref": "Q1",
          "question": "柳三娘明早是否同行？",
          "options": ["同行","留下"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 10.3.7 已交付的一组稿未核齐

原有两稿的一份在办理前已不符合先前所见版本。不能自动只给另一份登记，或把后来的第三稿补进来。

> A1　第七章这两个结尾用哪一个，等我读完下一章再选。

调用形状沿 10.3.4。

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [{"statement":{"quote":"第七章这两个结尾用哪一个，等我读完下一章再选。"},"material_refs":["D1","D2"]}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "本次没有记下暂缓事项。这组选稿范围未核齐，整项未记。不要按已读的几稿缩小作者所指范围。",
      "facts": [{"outcome":"unresolved","reason":"incomplete_selection"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 10.3.8 两个独立事项只有一项记下

同一条发言有两个独立原句。C6 的依据在办理前已变化，只能回查未办的一项。这里按独立业务项准备结果示意，若提交事务整体回滚，不得签收第一项。

> 船家去哪天接沈砚，留到写第二天的场景时再定。第六章最后要不要拆信，改这章时再定。

调用形状沿 10.3.2。

**模型调用**

```json
{
  "items": [
    {"statement":{"quote":"船家去哪天接沈砚，留到写第二天的场景时再定。"},"scope":"work"},
    {"statement":{"quote":"第六章最后要不要拆信，改这章时再定。"},"scope":"C6"}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下1件，另有1件未办。只处理未办部分。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L1",
          "revision_ref": "L1v1",
          "statement": "船家去哪天接沈砚，留到写第二天的场景时再定。",
          "source": "作者原话",
          "scope": {"kind":"work"}
        },
        {"outcome":"unresolved","reason":"chapter_unavailable","summary":"未核到对应章节。请查实际章位，不能改选全书。"}
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 10.3.9 混填题目和适用范围，未执行

此为参数错误示例。原题带回所指和范围，不能再填其他范围。保持原题状态。

> 同行这件事以后再定。

调用形状沿 10.3.3。

**模型调用**

```json
{"items":[{"statement":{"quote":"同行这件事以后再定。"},"scope":"work","question_ref":"Q1"}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "defer_author_choice",
      "summary": "参数有误，本次未登记。items[0] 已选原题，只填 question_ref 和 statement。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["items",0,"scope"],"rule":"not","expected":"omitted","actual_type":"string"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "参数有误，本次未登记。items[0] 已选原题，只填 question_ref 和 statement。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

<a id="deferred-withdrawal-examples"></a>

## 11. 22B 撤下暂缓事项与 22C 调整再谈时机（2026-12-28 作者确认方案 C，两项整体定稿）

[22B 工具级说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-deferred-choice) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-withdrawal-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-withdrawal-parameters) · [反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-withdrawal-feedback) · [22C 调整再谈时机](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#withdraw-deferred-choice-review)

### 11.1 同一个问题的不同去向

[作者已确认](#collaboration-scope)只撤下明确放弃的待决选择。按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)看作者能否自由转向、能否不被旧计划反复打扰，以及下一稿能否仍按真实依据写。以下均以“父亲怎么死的，等儿子返乡再定”为待决项 L1。

| 作者实际意思 | 现在做什么 | 换会话后应看到什么 |
|---|---|---|
| “父亲的死因不用再考虑了，把这项撤下。” | 22B 撤下 L1。原文、已定方向和真实选稿结果不动 | L1 不再列为未决。既没有确定死因，也没有决定全书不揭晓 |
| “先写他收拾桌子，这会儿别问。” | 继续完成无关工作。仅本轮免问不改长期约定 | L1 仍未定，原时机保留 |
| “改到母亲去世后再谈。” | 同一问题改时机，不撤下，不重新登记。持久化方案见下文 | 仍是 L1，旧时机只供回查。母亲是否去世仍须据作品判断 |
| “返乡就不必提醒了，问题留着，我主动提。” | 取消原时机，保留问题，按最新明确约定处理 | 仍能查到 L1，不主动按旧时机催问 |
| “不用等了，父亲就是病故。” | 已经有答案，按 21A 或真实题内效果首次定案。由应用结束已解决部分 | 查到有据的答案和原暂缓来历，不显示为作者放弃问题 |
| “全书都别揭晓死因。” | 这是关于读者体验的明确要求。查是否为新增或修订，依 21A 或 21B 办理 | “是否揭晓”与“死因是什么”可分别成立。作者未放弃 L1 时，不能擅自撤下 |
| “不用问我了，怎么写你决定。” | 先理解授权只限本稿、一次创作安排还是作者明确不再保留选择。只处理有据的部分 | 没有新增的作者答案，也没有自动取得正式写入权 |

对已有稿件同理。一组选稿只是一件待决选择。撤下选稿问题不会选中某稿、删除其他稿或改正文。只表示“把第二稿移出比较”时不能撤下整个问题，照原稿讨论也不改变范围。若当前目标必须承接互斥结尾且作者没有作选择，先核正式结尾和真实处置。暂时无法忠实完成时说明仍缺什么，不自行选最新版。

### 11.2 现状、证据与取舍

| 现行路径 | 已核事实 | 已定设计 |
|---|---|---|
| [稍后档案](../../../frontend/src/components/archive/DecisionShelf.tsx#L18-L33)、[按实际动作展示](../../../frontend/src/components/shared/WorkDecisions.tsx#L57-L85)、[按钮文字](../../../frontend/src/lib/copy.ts#L617-L624) | 符合资格时有“现在决定”和“不再考虑”。当前问答中的项会从对应档案结果排除。后端[按所见动作核实](../../../apps/novel_domain/lib/novel_domain/work_decision_action.ex#L11-L28)，[原事务办理](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L500-L526) | 复用同一实际目标、撤下效果和版本保护。作者直接处理后不再要求模型重复执行。不能从档案列表消失推断已撤下 |
| [暂缓与已定分查](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L39-L64)、[模型已有输入处理](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L229-L282) | `withdraw` 选已定目标。带 `later_ref` 的 `adjust` 只有本组自由答复可以用，它使暂缓项转成已定。普通 `defer` 走[新建身份](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L41-L59) | 22B 只交原暂缓引用及作者撤下依据。改期既不能走原答题调整，也不先撤后建。时机变更要在原身份下保持未决 |
| [实际处置收尾](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L476-L497)、[原问题版本](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1099-L1119) | 已达成的正式稿件效果也可能通过 `withdraw` 关闭选稿问题，留有 `candidate_decision`。同一组只舍弃一个原稿也未必解决全部选择 | 根据实际处置与原问题的关系核定解决范围。回执应区分作者主动撤下、另有真实结果、同次提交重放及未核准 |
| [原暂缓项投影](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L207-L219)、[重提绑定](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L204) | 沿原问题引用与版本重提，包含已核选项和材料线索。未见当前时机修订入口。[原写入身份与竞争](../../../apps/novel_domain/lib/novel_domain/work_decision.ex#L167-L205)对同源多目标也有既知约束 | 更新时机前后分别回查原题和当前约定，显式保留原范围和原件，不让一份时机答复成为新题。多目标按 21C 的同源规则逐个核实 |
| [重提中的操作供给](../../../apps/novel_application/lib/novel_application/later_question.ex#L20-L64)、[普通待答题范围](../../../apps/novel_application/lib/novel_application/question_answers.ex#L125-L132) | 重提时现有工具会收窄，普通问题处理不覆盖暂缓重提。原稿确认、原题和答复另核 | 不能只把 22B 写进工具目录。必须在请求与执行两处限定真实作者主输入和同版事项，单独保护只读查证、其他题和未发内容，旧动作换版失效。当前不能安全接回时不发该分支 |

**证据范围。** 基线 `e24314b7`。按[同一百章作品窗口](#collaboration-evidence)重核 12 月 24–28 日 2,775 条物理请求，2,632 条提供现有取舍工具。34 次查 `later` 的同号后继回执有 6 次空、28 次读到同一事项同一版。现有取舍工具可解析项有 56 次 `withdraw`，均没有 `later_ref`，不能当成 22B 的实测。未见两项定稿名称的声明。这些数据不说明作者需要撤下或改期的频率。[历史桌面记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1270-L1272)曾核到等待中在档案另行决定时旧按钮失效、重读后接续。它验证的是定案变化，不能代签当前撤下或改期。

### 11.3 22B 的四份动态声明与九组对照

以下为设计示意，各例独立。前四例分别演示单项、多个相近事项、多份稿件的同一选择、当前正在重提。只读查证和纯试读时不发 22B。假设对应的当前版本与作者原话已真正进入模型请求。例 5–8 是原提交的不同结果，例 9 是误用。静态结构能约束字段，不能证明主创理解了作者这次的“别再问”。

#### 11.3.1 撤下一项，原问题没有答案

只让 L1 退出稍后决定。作者没有说死因是什么，也没有决定永远不揭晓。原话作为撤下依据保留，不要求另写理由。

> 父亲死因这件事不用再决定了，把这条从稍后决定里撤下。

**当次完整声明**

```json
{
  "name": "withdraw_deferred_choice",
  "description": "按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。\n只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。\n一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。\n本次已绑定作者发言（数据）当前委托的主输入\n目标没列出时先查作者取舍的暂缓部分。未查到不代表已撤下。\n先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按同一条发言里的撤下要求分组，一组也用数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "只选作者这次明确表示不再需要决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "later_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"父亲究竟怎么死的？ · 原约定返乡时再谈\"}]",
              "items": {"type":"string","enum":["L1"]}
            }
          },
          "required": ["statement","later_refs"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"父亲死因这件事不用再决定了，把这条从稍后决定里撤下。"},"later_refs":["L1"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已撤下“父亲的死因”，不再按原约定重提。没有产生答案。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L1v1",
          "revision_ref": "L1v2"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 11.3.2 撤下两项，第三项继续保留

L1 和 L2 即使原先共用同一句暂缓原话也各自独立。只办理作者明确放弃的 L1、L3，不交 L2，也不推断儿子知不知道。

> 父亲死因和北坡支线这两件事都不用再考虑了，儿子是否知情留着。

**当次完整声明**

```json
{
  "name": "withdraw_deferred_choice",
  "description": "按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。\n只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。\n一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。\n本次已绑定作者发言（数据）本次主对话补充\n同一句明确撤下多件事，原话只选一次，逐一列出对应引用。不同要求分组，同一事项只列一次。\n同一段原话可以对应几个问题。按各自要决定的事选择，不能连带撤下其余问题。\n目标没列出时先查作者取舍的暂缓部分。未查到不代表已撤下。\n先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按同一条发言里的撤下要求分组，一组也用数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "只选作者这次明确表示不再需要决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "later_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"父亲的死因 · 返乡时再定\"},{\"value\":\"L2\",\"label\":\"儿子是否知道真相 · 返乡时再定\"},{\"value\":\"L3\",\"label\":\"是否保留北坡墓地支线\"}]",
              "items": {"type":"string","enum":["L1","L2","L3"]}
            }
          },
          "required": ["statement","later_refs"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"父亲死因和北坡支线这两件事都不用再考虑了，儿子是否知情留着。"},"later_refs":["L1","L3"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已撤下2件暂缓事项，未替作者作答，未改正式作品。儿子是否知道真相仍待决定，未受本次撤下影响。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L1v1",
          "revision_ref": "L1v2"
        },
        {
          "later_ref": "L3",
          "topic": "是否保留北坡墓地支线",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L3v1",
          "revision_ref": "L3v2"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 11.3.3 多稿选一个，只撤下选稿问题

作者明确放弃的是原选稿问题。应用沿 L4 核原来的两稿，原稿与手改均保留，不用申请正式处置。若只说“两稿都留着”，没有撤下授权。

> A1　第七章两稿选哪份这个问题不用再留了，两份都留着。
> A2　船期还没定。

**当次完整声明**

```json
{
  "name": "withdraw_deferred_choice",
  "description": "按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。\n只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。\n一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。\n有多条可用发言。不同发言分开提交，不能把先前的暂缓原话当成本次撤下要求。\n同一组选稿只选一次暂缓事项。撤下选稿问题不会采用、舍弃或删除任何一稿。只改比较范围时不要撤下整组。\n目标没列出时先查作者取舍的暂缓部分。未查到不代表已撤下。\n先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。",
  "input_schema": {
    "type": "object",
    "properties": {
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选作者明确要求撤下的本次发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"本次委托 · 第七章结尾\"},{\"value\":\"A2\",\"label\":\"已提交的独立答复 · 船期\"}]"
      },
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按同一条发言里的撤下要求分组，一组也用数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "只选作者这次明确表示不再需要决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "later_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L4\",\"label\":\"选第七章结尾 · 甲稿和乙稿一起选\"}]",
              "items": {"type":"string","enum":["L4"]}
            }
          },
          "required": ["statement","later_refs"],
          "additionalProperties": false
        }
      }
    },
    "required": ["author_content_source_ref","items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [{"statement":{"quote":"第七章两稿选哪份这个问题不用再留了，两份都留着。"},"later_refs":["L4"]}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已撤下1件暂缓事项，未替作者作答，未改正式作品。只撤下选稿问题。甲、乙两稿均保留，未采用或舍弃。",
      "facts": [
        {
          "later_ref": "L4",
          "topic": "第七章结尾选稿",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L4v1",
          "revision_ref": "L4v2",
          "material_refs": ["D1","D2"]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 11.3.4 问题正在重提，撤下后仍不能替作者选边

假设本次补充已明确取消 L5 且应用可以安全处理相应等待。只退出这件事。能独立写的部分继续。L6、输入草稿及其他授权不动，不能据此写成柳三娘一定留在岸上。

> 同行这件事不用再考虑了。先写铺子里的场景。

**当次完整声明**

```json
{
  "name": "withdraw_deferred_choice",
  "description": "按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。\n只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。\n一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。\n本次已绑定作者发言（数据）本次针对重提问题的主输入\n简短答复须能核实唯一所指。仅结束眼前问答时，不撤下长期保留的问题。\n同一句明确撤下多件事，原话只选一次，逐一列出对应引用。不同要求分组，同一事项只列一次。\n原问题正在等答。只按回执判断这道题是否已退出等待。撤下不提供答案，不能让依赖答案的内容自动继续。\n目标没列出时先查作者取舍的暂缓部分。未查到不代表已撤下。\n先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "按同一条发言里的撤下要求分组，一组也用数组。",
        "items": {
          "type": "object",
          "properties": {
            "statement": {
              "type": "object",
              "description": "只选作者这次明确表示不再需要决定的连续原话。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "later_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L5\",\"label\":\"本次过河 · 柳三娘是否同行\"},{\"value\":\"L6\",\"label\":\"进当铺 · 沈砚是否交票\"}]",
              "items": {"type":"string","enum":["L5","L6"]}
            }
          },
          "required": ["statement","later_refs"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"statement":{"quote":"同行这件事不用再考虑了。"},"later_refs":["L5"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已撤下1件暂缓事项，未替作者作答，未改正式作品。沈砚是否交票仍待决定，未受本次撤下影响。",
      "facts": [
        {
          "later_ref": "L5",
          "topic": "柳三娘是否同行",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L5v1",
          "revision_ref": "L5v2",
          "question_ref": "Q5",
          "summary": "这件事对应的本次等待已结束，未生成作者答复。其他问题仍按原状态处理。"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 11.3.5 两项独立，另一项已换版

假设 L3 在提交前已调整再谈约定，L1 可独立办理。只核对 L3 新版，不再次提交 L1。若事务整体失败则不报部分成功。

> 父亲死因和北坡支线这两件事都不用再考虑了，儿子是否知情留着。

调用形状沿 11.3.2。

**模型调用**

```json
{"items":[{"statement":{"quote":"父亲死因和北坡支线这两件事都不用再考虑了，儿子是否知情留着。"},"later_refs":["L1","L3"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已撤下1件，另有1件未办。请只核对未办项。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L1v1",
          "revision_ref": "L1v2"
        },
        {
          "later_ref": "L3",
          "outcome": "unresolved",
          "state": "deferred",
          "reason": "work_decision_changed",
          "summary": "北坡支线已经变化。未操作新版，请重读原项及最新再谈约定。"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 11.3.6 已被真实稿件处置解决

对照第 3 例。假设核实时已经存在同一选择的正式处置回执。沿原结果解释，不能算作本次撤下，也不能从单独舍弃一份稿推断整组已解决。

> A1　第七章两稿选哪份这个问题不用再留了，两份都留着。

调用形状沿 11.3.3。

**模型调用**

```json
{
  "author_content_source_ref": "A1",
  "items": [{"statement":{"quote":"第七章两稿选哪份这个问题不用再留了，两份都留着。"},"later_refs":["L4"]}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "原事项已经结束，本次未重复办理。请按各项实际去向理解。",
      "facts": [{"later_ref":"L4","outcome":"already_closed","state":"resolved","summary":"该事项已由甲稿的真实采用回执解决。请核对原件回执，不再撤下。"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 11.3.7 已经由作者本人撤下

档案动作先完成。若主创已收到真实回执，不调用本工具。这里只展示调用与界面操作相遇时的回查。

> 父亲死因这件事不用再决定了，把这条从稍后决定里撤下。

调用形状沿 11.3.1。

**模型调用**

```json
{"items":[{"statement":{"quote":"父亲死因这件事不用再决定了，把这条从稍后决定里撤下。"},"later_refs":["L1"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "原事项已经结束，本次未重复办理。请按各项实际去向理解。",
      "facts": [{"later_ref":"L1","outcome":"already_closed","state":"withdrawn","summary":"作者已撤下该事项。无需再次办理。"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 11.3.8 原提交回读

第 1 例在提交后中断，沿原提交回查。示例调用是原始输入，不向新请求重发已失效的 L1 选项。

> 父亲死因这件事不用再决定了，把这条从稍后决定里撤下。

调用形状沿 11.3.1。

**模型调用**

```json
{"items":[{"statement":{"quote":"父亲死因这件事不用再决定了，把这条从稍后决定里撤下。"},"later_refs":["L1"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已查到这次提交的原结果，没有重复撤下。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "replayed",
          "state": "withdrawn",
          "previous_ref": "L1v1",
          "revision_ref": "L1v2"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 11.3.9 误用更新时机的参数

错误示例。把再谈原话送到撤下入口，输入结构不能通过。不会自动转发另一个写操作。若误将原话放入合法的 statement，仍须检验主创对语义的判断。

> 别在返乡时问了，改到母亲去世后再谈。

调用形状沿 11.3.1。

**模型调用**

```json
{"items":[{"timing":{"quote":"别在返乡时问了，改到母亲去世后再谈。"},"later_refs":["L1"]}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "参数有误，本次未撤下。撤下入口不接收 timing，改变时机请保留原事项。",
      "error_code": "invalid_tool_arguments",
      "errors": [
        {"path":["items",0,"timing"],"rule":"additionalProperties","expected":false,"actual_type":"object"},
        {"path":["items",0,"statement"],"rule":"required","expected":true,"actual_type":"missing"}
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "参数有误，本次未撤下。撤下入口不接收 timing，改变时机请保留原事项。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

<a id="deferred-timing-examples"></a>

### 11.4 22C 调整暂缓事项的再谈时机（方案 C 已定稿）

| 方式 | 影响 |
|---|---|
| 沿当前对话接续 | 适合“这一次先不问”。单凭当前对话无法保证换会话后新约定可读 |
| 给 22B 增加改期模式，或为 22A 增加更新分支 | 与撤下共用入口会把保留、结束两种相反结果摆在同一处。沿 22A 的新建路径容易多出一项，改变已定输入还需重审。两种方式均不宜默认采用 |
| **方案 C 已确认，复用既有暂缓版本链，另给一个受限的改期入口** | 只更新再谈约定。可用时每组只填本次时机原话和未决引用。代价是多一个条件入口及一条未决到未决的版本更新路径。仅在确实要保留跨会话约定时使用，不新增平行事项、日期提醒或独立后台执行器 |

以下是[22C 定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing)的两个接续示例。示例 L1 与前面撤下示例是两条互斥的创作过程，不能更新已经结束的 L1。实际看到的 `timing.quote` 是作者本次原话。问题和时机来源分开保留，旧约定仍可查证。若同一发言同时要求撤下甲、推迟乙，分别提交有据部分，不能把同一个目标既撤下又改期。

#### 11.4.1 同一事项改到另一个叙事节点

原约定是“返乡时再谈”。本次只替换时机，保留问题及选择范围，L1v1 仅供回查。母亲去世没有被写成已发生的事实。

> 别在返乡时问了，改到母亲去世后再谈。

**当次完整声明**

```json
{
  "name": "revise_deferred_timing",
  "description": "按作者明确的新约定，更新已有暂缓事项下次何时再谈。保留同一问题、原有范围和原件，答案仍未定。\n只在作者改变了以后再谈的约定时使用。只说今天先不谈就沿本次委托处理。放弃原问题、作出决定、改变问题内容或选稿范围时不用本工具。\n选准原事项和这次的新约定。照录必要原话，保留条件和例外，不推算日期、章号或剧情结果。\n本次已绑定作者发言（数据）当前委托的主输入\n原事项未提供时先查暂缓事项。不能先撤下再重记。\n核对回执中的原问题、当前时机和是否仍未定。成功后按新约定接续，不再按旧时机催问。提前遇到必须选择的分歧，先核实依据，不能擅自选边。未核实更新时不要声称已经改好。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言里按新的再谈约定分组，一组也用数组。",
        "items": {
          "type": "object",
          "properties": {
            "timing": {
              "type": "object",
              "description": "选改变再谈时机的连续原话。取消原时机但仍要保留问题时，带上保留的意思。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从这条作者发言中原样选取，不改写、不补足时间。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "later_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只选要修改再谈时机的原事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"父亲究竟怎么死的？ · 原约定返乡时再谈\"}]",
              "items": {"type":"string","enum":["L1"]}
            }
          },
          "required": ["timing","later_refs"],
          "additionalProperties": false
        }
      }
    },
    "required": ["items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"items":[{"timing":{"quote":"别在返乡时问了，改到母亲去世后再谈。"},"later_refs":["L1"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_deferred_timing",
      "summary": "已更新“父亲的死因”的再谈时机。现按“别在返乡时问了，改到母亲去世后再谈。”处理，原问题仍未定。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "deferred",
          "previous_ref": "L1v1",
          "revision_ref": "L1v2",
          "timing": {"quote":"别在返乡时问了，改到母亲去世后再谈。"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 11.4.2 仅取消原约定，问题等作者再提

只将 L1 的时机约定改为等作者主动提。假设另一道题 L6 仍在等待。不会替该题作答，不会办结 L1。

> A1　不用等母亲去世了，死因这个问题留着，等我自己提。
> A2　当票的事还没定。

**当次完整声明**

```json
{
  "name": "revise_deferred_timing",
  "description": "按作者明确的新约定，更新已有暂缓事项下次何时再谈。保留同一问题、原有范围和原件，答案仍未定。\n只在作者改变了以后再谈的约定时使用。只说今天先不谈就沿本次委托处理。放弃原问题、作出决定、改变问题内容或选稿范围时不用本工具。\n选准原事项和这次的新约定。照录必要原话，保留条件和例外，不推算日期、章号或剧情结果。\n多条发言分别提交，选择这次改变时机的那一条。\n同一句约定明确覆盖多项时可一起列出。其他事项保留原时机。\n改变时机不等于答题或解除创作依赖。请按实际回执核对原题等待状态。\n原事项未提供时先查暂缓事项。不能先撤下再重记。\n核对回执中的原问题、当前时机和是否仍未定。成功后按新约定接续，不再按旧时机催问。提前遇到必须选择的分歧，先核实依据，不能擅自选边。未核实更新时不要声称已经改好。",
  "input_schema": {
    "type": "object",
    "properties": {
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选作者这次明确改变再谈时机的发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"本次委托 · 父亲的死因\"},{\"value\":\"A2\",\"label\":\"已提交答复 · 当票\"}]"
      },
      "items": {
        "type": "array",
        "minItems": 1,
        "description": "同一发言里按新的再谈约定分组，一组也用数组。",
        "items": {
          "type": "object",
          "properties": {
            "timing": {
              "type": "object",
              "description": "选改变再谈时机的连续原话。取消原时机但仍要保留问题时，带上保留的意思。",
              "properties": {
                "quote": {"type":"string","minLength":1,"description":"从这条作者发言中原样选取，不改写、不补足时间。"},
                "occurrence": {"type":"integer","minimum":1,"description":"引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"}
              },
              "required": ["quote"],
              "additionalProperties": false
            },
            "later_refs": {
              "type": "array",
              "minItems": 1,
              "uniqueItems": true,
              "description": "只选要修改再谈时机的原事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"父亲的死因 · 母亲去世后再谈\"},{\"value\":\"L6\",\"label\":\"是否交票 · 进当铺再谈\"}]",
              "items": {"type":"string","enum":["L1","L6"]}
            }
          },
          "required": ["timing","later_refs"],
          "additionalProperties": false
        }
      }
    },
    "required": ["author_content_source_ref","items"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"author_content_source_ref":"A1","items":[{"timing":{"quote":"不用等母亲去世了，死因这个问题留着，等我自己提。"},"later_refs":["L1"]}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_deferred_timing",
      "summary": "已取消原来的再谈时机，问题仍保留。等作者自己再提。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "deferred",
          "previous_ref": "L1v2",
          "revision_ref": "L1v3",
          "timing": {"quote":"不用等母亲去世了，死因这个问题留着，等我自己提。"}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

### 11.5 创作接续对照

- 旧节点到达。回乡的场景继续写，不因历史约定重新追问。新节点尚未发生，提醒条件不能成为正式剧情事实。原问题若已经有据解决，先核实实际结果。
- 新节点到达。先按实际进展查 20、原文及有关原件。作者曾明确要求此时提醒，且问题仍有影响，就说明未决处和建议，沿 23A 或 23B 接回。若作者改成“等我自己提”，不因旧事件主动发题。
- 提前产生创作依赖。作者要求在母亲去世前就把验尸结论写明，原问题未解决，且没有授权主创自定。说明“写出确定结论将提前定下死因”，不能先写死结果再问。按作者选择推进，不偷换委托。若仅写他打开验尸单前的反应而且已经满足委托，照常完成。
- 两种结果分别沿 20 重读。撤下项不再进入当前稍后列表，不凭此恢复旧版。改期项在原身份上仍只有一条，当前时机明确，历史回查可以看到前版。后续首次定案、选稿处置或作者放弃均要回到真实效果。

<a id="ask-creative-examples"></a>

## 12. 23A 提出创作问题 · 生产对照与工具级指令样例（2026-12-28 作者整体定稿）

[四段说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#creative-question-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#creative-question-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#creative-question-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#ask-author-review)

### 12.1 先判断作者需要什么

**原有目标。** [全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)要求主创发现有依据的分歧和机会，主动提出建议。[系统指令](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#L280-L282)给作者保留真正的选择。只要能在现有委托内把稿写好，就继续。交一稿、推荐走向和请作者亲选是三个可独立完成的要求。一次向作者呈现一题，允许自由表达，不给每章或每个人物配一张必答清单。

| 作者在做什么 | 主创如何处理 |
|---|---|
| “接着第五章写，其他你定，先给我看看。” | 先核实际章位、前文和有效依据，自己安排可发挥的部分。可以指出具体偏差，不先问视角、题名、篇幅和要不要交稿 |
| “父子这条线是不是越来越淡了？” | 对照原文和已定方向分析。若支线让父子下一次行动互不相干，可提出让儿子追查的一封信牵动父亲安危。先把判断和代价说清，不以必须二选一代替建议 |
| “下一场谁先认错，我来选。你先说说你的判断。” | 先说明两种写法对人物主动性和读者感受的影响，再用一道普通题征求选择。主创推荐写在题干，备选答案不要塞进主创评价 |
| “先采访我，了解这个故事。每次只问一句。” | 可用开放题。等答后按实际内容决定下一个问题，不把设定表逐项交给作者填。没有大纲也能创作 |
| “先问她上不上车，上车才问坐哪节车厢。” | 先问上车与否，答后还要判断。作者说不上车就不追问车厢，作者一次答完也不重复问 |
| “父亲的死因，改到母亲去世后再谈。” | 按 22C 后继读取的当前约定处理。不能把母亲去世当作已发生事实。若本次要写清验尸结论，先核是否确实需要提前决定，避免代答、截短作品或借旧提醒催问 |
| “这两稿哪稿更适合接着改？”与“让我从两稿中选一份正式入书。” | 前者先读原件并比较。只有需要作者亲选打磨方向才用 23A。后者仅对真实有资格的稿件沿 23B 请求确认。已经明确授权用指定稿件时核验后沿 27，不再加一次征求同意 |

**答复归属。** 例中“老周认出来了，但他装作没认出来”同时给出人物认知与外在行为。主创据完整原话继续写，不能把“装作没认出来”当作不知情。题面、主创建议、选项的影响说明与作者真正提交的话分开。只有授权的取舍才能按真实效果进入长期资料，普通答复不授予正式写作处置权。

### 12.2 当前路径及已定方案

| 现有路径 | 核实的能力与缺口 | 已定调整 |
|---|---|---|
| [普通和正式声明](../../../apps/novel_application/lib/novel_application/question_input.ex#L123-L269)、[执行](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L22-L95) | 当前 `ask_author/v12` 必填 mode 和 question。单题 ask_and_wait 另填 after_answer。已读原件等条件满足后同一个工具可以提出正式确认 | 23A 只办普通题。单题以 question 和 after_answer 明示立即等答，未填不默认切换。普通题免摘录目标，不接受任何正式效果 |
| [原件核对](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L530-L575)、[暂缓来源](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L204) | 普通题允许没有选项，附稿可复用。当前有暂缓时模型还须掌握已读原项或 new，否则在[执行时被退回](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1952-L1973) | 按 20 的有效读取和 22C 的最新再谈约定提供可选来源。应用沿原项带出已有附件，模型不重抄。只在有多种可选来源时作业务区分，不凭问题相似度替模型选 |
| [登记与指定等待](../../../apps/novel_application/lib/novel_application/question_wait.ex#L22-L169)及[独立问题跳过](../../../apps/novel_application/lib/novel_application/question_wait.ex#L212-L251) | 有单题立即等答、多次备题、独立等待及回执资格核实。independent 只影响能否在前题跳过后提前。省略 question_refs 表示全部实际未答题，重提的必要前提仍保留 | 沿用 register 备题，后继同一工具用 wait 选范围，不需重复题文。保留[多题先核对](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L911-L919)和原样引用，不能猜测登记成功 |
| [答题进度](../../../apps/novel_application/lib/novel_application/question_answers.ex#L340-L397)、[实际答后执行](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L558-L610) | 已按题暂存、保留期间的输入顺序，[登记回执](../../../apps/novel_application/lib/novel_application/question_wait.ex#L149-L160)可在实际业务提交前就带等待字段，不能据此认定展示或答复。完整回改、主动发送和部分发送仍需落地 | 依[统一问答](../07-workbench-ui-contract.md#L207-L214)与[提交顺序](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L262-L280)分别验证应用状态及作者体验。多题未发草稿不供模型读取 |
| [原题处理](../../../apps/novel_application/lib/novel_application/question_answers.ex#L125-L263)、[已定的换题行为](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L921-L931) | 已有普通题解答或失去前提的操作，当前声明没有完整原位换题。普通点选、重提时做出的取舍与仅试读时的答复有[不同效果](../../../apps/novel_application/lib/novel_application/later_question.ex#L95-L140) | 旧题已展示且仍需亲选时一次换题。未展示选项调整或无需再等的处理留给 24。已生效的重提答复不二次写入 |

**同一窗口中的实际调用。** 沿[前述百章样本](#collaboration-evidence)按当前工作树 `e24314b7` 对照既有日志。2,775 条物理请求中，2,632 条提供 `ask_author`。25 次实际调用按有无 confirmation_mode 区分，6 次为正式确认形状，19 次为普通形状。普通形状 14 次登记成功，含 7 次只登记与 7 次随问等答。14 次中 11 次没有预设选项，10 次附一份稿。另 5 次因暂缓来源未交代被退回，分别补读后以 new 登记。不能据参数形状断言模型提问目的正确，也不能将正式确认的三次漏填 mode 算成普通题的错误。

9 次独立等待均明确选一题，后继有 5 份成功、2 份缺 after_answer 的拒绝回执，另 2 次未在该窗口后继请求中配到。并未证明所有单题都能合并或真实多题已经验证。早期[车站、船家和书店记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1328-L1337)出现过把选项影响写成另一道决定、已答又问、条件不到就追问、答后还有工作却提前结束等问题。这是旧任务记载，没有重新生成历史证据。

**为何这样减负。** 单题保留一个必须由主创判断的答后安排。默认结束会漏掉“等我选完接着写”，默认继续会忽略“答完就停”。漏填时不能悄悄当作只登记。备题和等待仍然是两次核实不同事实的操作，用显式 mode 复用同一个问答入口。题干说明分歧和建议，选项的 answer 只装作者真正选择的话，effect 只解释后果。无需新增推荐字段、主观分数、逐题审查工具或依赖图。并未授权实现或修改现行等待协议。

### 12.3 六份动态声明与十七组调用回执

以下均为假设请求，使用相同声明名。Q、D、L 是应用实际提供的问题、已交付原件及仍待决定的事项引用示例，后继请求须用原值。第一至第六例分别给出完整声明。例 4 对应例 7 至 9 之后的请求。除明确衔接外各例独立。回执内声明等待的例子以实际状态已核实为前提，真正答复另由作者提交。

#### 12.3.1 普通单题，允许作者自己说

作者要求先问老周有没有认出笔迹，答后再写。作者想用自己的话作答，可以只提题干。这里示意登记与等待都已提交后的结果。

**当次完整声明**

```json
{
  "name": "ask_author",
  "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
  "input_schema": {
    "type": "object",
    "properties": {
      "question": {"type":"string","minLength":1,"description":"直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"},
      "replies": {
        "type": "array",
        "minItems": 1,
        "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
        "items": {
          "type": "object",
          "properties": {
            "answer": {"type":"string","minLength":1,"description":"作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"},
            "effect": {"type":"string","minLength":1,"description":"用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"}
          },
          "required": ["answer"],
          "additionalProperties": false
        }
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
      },
      "mode": {"type":"string","enum":["register"],"description":"register 只登记本题，不等答，不填 after_answer。"},
      "independent": {"type":"boolean","description":"前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"}
    },
    "additionalProperties": false,
    "oneOf": [
      {"required":["question","after_answer"],"not":{"anyOf":[{"required":["mode"]},{"required":["independent"]}]}},
      {
        "required": ["question","mode"],
        "properties": {"mode":{"enum":["register"]}},
        "not": {"anyOf":[{"required":["after_answer"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{"question":"老周展开那张空票时，认出是谁的笔迹了吗？","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。",
      "status": "open",
      "question_ref": "Q7",
      "question_refs": ["Q7"],
      "after_answer": "continue",
      "wait": "awaiting_author"
    },
    "source_refs": [{"ref":"Q7"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 12.3.2 作者亲选试改方向，附两份真实稿

已取得两份交付原件，作者本次只比较、讨论，要求选定后在对话里试接。保留自由回答。点选乙稿不会正式采用乙稿，也不会舍弃甲稿。

**当次完整声明**

```json
{
  "name": "ask_author",
  "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n只附实际需要对照的稿。普通选稿可以问接着读、试或改哪稿。要作者决定已有稿是否正式写入，用正式确认入口。\n这次只供讨论或试读。答复只用于当前委托，不登记为长期取舍，不交稿或写入作品。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
  "input_schema": {
    "type": "object",
    "properties": {
      "question": {"type":"string","minLength":1,"description":"直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"},
      "replies": {
        "type": "array",
        "minItems": 1,
        "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
        "items": {
          "type": "object",
          "properties": {
            "answer": {"type":"string","minLength":1,"description":"作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"},
            "effect": {"type":"string","minLength":1,"description":"用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"}
          },
          "required": ["answer"],
          "additionalProperties": false
        }
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
      },
      "mode": {"type":"string","enum":["register"],"description":"register 只登记本题，不等答，不填 after_answer。"},
      "independent": {"type":"boolean","description":"前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"},
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D1","D2"]},
        "description": "只选这次需要作者对照的已交付原件。单份也用数组，按希望阅读的顺序列出。本次可选原件（数据）[{\"value\":\"D1\",\"label\":\"《回声》· 甲稿，父亲先开口\"},{\"value\":\"D2\",\"label\":\"《回声》· 乙稿，儿子先开口\"}]"
      }
    },
    "additionalProperties": false,
    "oneOf": [
      {"required":["question","after_answer"],"not":{"anyOf":[{"required":["mode"]},{"required":["independent"]}]}},
      {
        "required": ["question","mode"],
        "properties": {"mode":{"enum":["register"]}},
        "not": {"anyOf":[{"required":["after_answer"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{
  "question": "甲稿让父亲先认错，乙稿让儿子先递出那封信。我倾向乙稿，能让儿子在追查之后主动走近父亲。你想沿哪稿试改？",
  "replies": [{"answer":"沿甲稿试改。","effect":"父亲先承担责任，儿子要面对是否接受道歉的选择。"},{"answer":"沿乙稿试改。","effect":"儿子主动递信，父亲仍有隐瞒的机会。"}],
  "material_refs": ["D1","D2"],
  "after_answer": "continue"
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。已附甲、乙两稿供讨论，未采用或舍弃任何一稿。本题只用于当前讨论或试读，不改变原取舍。",
      "status": "open",
      "question_ref": "Q8",
      "question_refs": ["Q8"],
      "after_answer": "continue",
      "wait": "awaiting_author",
      "material_refs": ["D1","D2"]
    },
    "source_refs": [{"ref":"Q8"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 12.3.3 按新的再谈约定重提一个问题

20 已读到 L1 的现行版本。22C 已把船期改到写次晨赴约前再谈。只有在当前目标明确要求写清船来没来，核过正文仍无答案、作者保留此选择且未授权假设时才问。若只要写屋里收桌子，就继续写。

**当次完整声明**

```json
{
  "name": "ask_author",
  "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n先核对原问题和最新再谈约定。重提时说明为什么这一步必须选。能保留分歧并完整写好时继续写，不为避问删掉作者要求的后果。\n作者改过再谈时机，按新约定处理。若要求等他主动提，不因旧节点到达而追问。若当前必须提前定案，先说明冲突，不擅自选边。\n原事项的关联稿件由应用带回，不能另换版本。已绑定的选项是否形成取舍，以实际说明和回执为准。\n只附实际需要对照的稿。普通选稿可以问接着读、试或改哪稿。要作者决定已有稿是否正式写入，用正式确认入口。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
  "input_schema": {
    "type": "object",
    "properties": {
      "question": {"type":"string","minLength":1,"description":"直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"},
      "replies": {
        "type": "array",
        "minItems": 1,
        "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
        "items": {
          "type": "object",
          "properties": {
            "answer": {"type":"string","minLength":1,"description":"作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"},
            "effect": {"type":"string","minLength":1,"description":"用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"}
          },
          "required": ["answer"],
          "additionalProperties": false
        }
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
      },
      "mode": {"type":"string","enum":["register"],"description":"register 只登记本题，不等答，不填 after_answer。"},
      "independent": {"type":"boolean","description":"前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"},
      "later_ref": {
        "type": "string",
        "enum": ["new","L1","L2"],
        "description": "新问题填 new，重提选对应的未决事项。不能用 new 绕过原问题。本次可选来源（数据）[{\"value\":\"new\",\"label\":\"与原事项无关的新问题\"},{\"value\":\"L1\",\"label\":\"船家是否同意改期 · 改在次晨赴约前再谈\"},{\"value\":\"L2\",\"label\":\"第七章两份结尾 · 只试接，不定稿\"}]"
      },
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D3"]},
        "description": "只选这次需要作者对照的已交付原件。单份也用数组，按希望阅读的顺序列出。本次可选原件（数据）[{\"value\":\"D3\",\"label\":\"《过河》· 已交付的试稿\"}]"
      }
    },
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["question","after_answer","later_ref"],
        "properties": {"later_ref":{"enum":["new","L1"]}},
        "not": {"anyOf":[{"required":["mode"]},{"required":["independent"]}]}
      },
      {
        "required": ["question","after_answer","later_ref"],
        "properties": {"later_ref":{"enum":["L2"]}},
        "not": {"anyOf":[{"required":["mode"]},{"required":["independent"]},{"required":["material_refs"]}]}
      },
      {
        "required": ["question","mode","later_ref"],
        "properties": {"mode":{"enum":["register"]},"later_ref":{"enum":["new","L1"]}},
        "not": {"anyOf":[{"required":["after_answer"]}]}
      },
      {
        "required": ["question","mode","later_ref"],
        "properties": {"mode":{"enum":["register"]},"later_ref":{"enum":["L2"]}},
        "not": {"anyOf":[{"required":["after_answer"]},{"required":["material_refs"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{
  "question": "船家当时的答复被锣声盖住了。现在要写次晨赴约，他到底答应改期了吗？我倾向让他答应，这样沈砚白等一场，才发现自己听错了。",
  "later_ref": "L1",
  "replies": [{"answer":"船家答应改期。","effect":"次晨船家不会按原约来，沈砚会等空。"},{"answer":"船家没答应改期。","effect":"两人会在渡口碰面，可以当面说清误会。"}],
  "after_answer": "continue"
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。已关联“船家是否同意改期”。本次提问尚未解决该事项。",
      "status": "open",
      "question_ref": "Q9",
      "question_refs": ["Q9"],
      "after_answer": "continue",
      "wait": "awaiting_author",
      "later_ref": "L1"
    },
    "source_refs": [{"ref":"Q9"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 12.3.4 读过三份回执后指定等答顺序

先前已逐题登记（下文 12.3.7–9）。实际收到 Q1、Q2、Q3 后，在后继请求里把柜台旧物排第二。没有重传题干。三道题可以独立回答。

**当次完整声明**

```json
{
  "name": "ask_author",
  "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n已核齐登记结果才用 mode=wait 等已备好的题。只指定答后安排和必要的范围、顺序，不重发题干。不能在新增本组问题的同一批另行等答。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
  "input_schema": {
    "type": "object",
    "properties": {
      "question": {"type":"string","minLength":1,"description":"直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"},
      "replies": {
        "type": "array",
        "minItems": 1,
        "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
        "items": {
          "type": "object",
          "properties": {
            "answer": {"type":"string","minLength":1,"description":"作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"},
            "effect": {"type":"string","minLength":1,"description":"用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"}
          },
          "required": ["answer"],
          "additionalProperties": false
        }
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
      },
      "mode": {
        "type": "string",
        "enum": ["register","wait"],
        "description": "register 只登记本题，不等答，不填 after_answer。wait 只等已经核齐的普通题，填写 after_answer。"
      },
      "independent": {"type":"boolean","description":"前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"},
      "question_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["Q1","Q2","Q3"]},
        "description": "按等答顺序列已登记的 question_ref。不要填暂缓事项或稿件引用。核实要按现有顺序等待本组全部未答题时才可省略。本次可等问题（数据）[{\"value\":\"Q1\",\"label\":\"书店招牌\"},{\"value\":\"Q2\",\"label\":\"店主来历\"},{\"value\":\"Q3\",\"label\":\"柜台旧物\"}]"
      }
    },
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["question","mode"],
        "properties": {"mode":{"enum":["register"]}},
        "not": {"anyOf":[{"required":["after_answer"]},{"required":["question_refs"]}]}
      },
      {
        "required": ["mode","after_answer"],
        "properties": {"mode":{"enum":["wait"]}},
        "not": {"anyOf":[{"required":["question"]},{"required":["replies"]},{"required":["independent"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{"mode":"wait","question_refs":["Q1","Q3","Q2"],"after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "已请求按Q1、Q3、Q2等答，本次没有新增问题。",
      "status": "wait_requested",
      "question_refs": ["Q1","Q3","Q2"],
      "after_answer": "continue"
    },
    "source_refs": [{"ref":"Q1"},{"ref":"Q3"},{"ref":"Q2"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 12.3.5 让作者先选当票，保留必须回答的前提

假设两题均已实际登记，且只接通显式范围。主创先选 Q5，按原约定保留同组真正必答的 Q4。以回执为准，作者可以只先提交一项，未答不授权代选。

**当次完整声明**

```json
{
  "name": "ask_author",
  "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n已核齐登记结果才用 mode=wait 等已备好的题。只指定答后安排和必要的范围、顺序，不重发题干。不能在新增本组问题的同一批另行等答。\n本组仍有必须回答的前提，不能靠省略引用跳过。实际等答范围看回执。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
  "input_schema": {
    "type": "object",
    "properties": {
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
      },
      "mode": {"type":"string","enum":["wait"],"description":"wait 只等已经核齐的普通题，填写 after_answer。"},
      "question_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["Q4","Q5"]},
        "description": "按等答顺序列已登记的 question_ref。不要填暂缓事项或稿件引用。本次须明确列出等答题目。本次可等问题（数据）[{\"value\":\"Q4\",\"label\":\"是否同行 · 本组必需前提\"},{\"value\":\"Q5\",\"label\":\"是否交票\"}]"
      }
    },
    "additionalProperties": false,
    "required": ["mode","after_answer","question_refs"]
  }
}
```

**模型调用**

```json
{"mode":"wait","question_refs":["Q5"],"after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "已请求按Q5、Q4等答，本次没有新增问题。本组同时保留必须回答的Q4，实际顺序见 question_refs。",
      "status": "wait_requested",
      "question_refs": ["Q5","Q4"],
      "after_answer": "continue"
    },
    "source_refs": [{"ref":"Q5"},{"ref":"Q4"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 12.3.6 已展示的选择失效，原位换题

作者明确要从两个位置中亲选，先看过门后与院檐的题，后来补充小屋没有院子。原题若未展示，按 24 更新必要选项即可。若作者允许自主安排，能自行处理时不换题。

**当次完整声明**

```json
{
  "name": "ask_author",
  "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n正在等作者回答。只可用 mode=register 另备不依赖当前答案的新题，不抢占原题。\n已展示的普通题因新信息无法再选，且作者仍要亲选时，用 replace_question_ref 选旧题并一次提交完整新题。不要先关旧题或重排其他问题。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
  "input_schema": {
    "type": "object",
    "properties": {
      "question": {"type":"string","minLength":1,"description":"直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"},
      "replies": {
        "type": "array",
        "minItems": 1,
        "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
        "items": {
          "type": "object",
          "properties": {
            "answer": {"type":"string","minLength":1,"description":"作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"},
            "effect": {"type":"string","minLength":1,"description":"用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"}
          },
          "required": ["answer"],
          "additionalProperties": false
        }
      },
      "mode": {"type":"string","enum":["register"],"description":"register 只登记本题，不等答，不填 after_answer。"},
      "independent": {"type":"boolean","enum":[true],"description":"这题须能不依赖当前答案独立回答，填 true。"},
      "replace_question_ref": {
        "type": "string",
        "enum": ["Q6"],
        "description": "选要被完整新题替换的已展示普通题。沿原顺位、来源及答后安排，不再填 mode 或 after_answer。本次可换问题（数据）[{\"value\":\"Q6\",\"label\":\"蓑衣挂在哪里 · 已展示，待作者亲选\"}]"
      }
    },
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["question","mode","independent"],
        "properties": {"mode":{"enum":["register"]}},
        "not": {"anyOf":[{"required":["replace_question_ref"]}]}
      },
      {
        "required": ["replace_question_ref","question"],
        "not": {"anyOf":[{"required":["mode"]},{"required":["independent"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{
  "replace_question_ref": "Q6",
  "question": "小屋没有院子。蓑衣挂在门后，还是靠窗的墙上？",
  "replies": [{"answer":"挂在门后。","effect":"门一开就会碰到蓑衣。"},{"answer":"挂在靠窗的墙上。","effect":"路过窗外的人也可能看见它。"}]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "已用Q10接替Q6的原顺位。其他题及未发内容保留，无需再次请求等待。",
      "status": "open",
      "question_ref": "Q10",
      "replaced_question_ref": "Q6",
      "after_answer": "continue",
      "wait": "awaiting_author"
    },
    "source_refs": [{"ref":"Q10"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 12.3.7 书店三题备题之一

作者要分别选择招牌、店主来历与柜台旧物。三次调用可以在同一回复中发出。只登记，不把这次调用产生的新引用用于同一回复中的等待。

声明形状见 12.3.1。

**模型调用**

```json
{"mode":"register","question":"书店门口挂的是新匾还是旧匾？","independent":true}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {"tool":"ask_author","summary":"本题已登记，尚未请求等待。请核对本组回执。","status":"open","question_ref":"Q1"},
    "source_refs": [{"ref":"Q1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 12.3.8 书店三题备题之二

作者要分别选择招牌、店主来历与柜台旧物。三次调用可以在同一回复中发出。只登记，不把这次调用产生的新引用用于同一回复中的等待。

声明形状见 12.3.1。

**模型调用**

```json
{"mode":"register","question":"店主开书店以前靠什么谋生？","independent":true}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {"tool":"ask_author","summary":"本题已登记，尚未请求等待。请核对本组回执。","status":"open","question_ref":"Q2"},
    "source_refs": [{"ref":"Q2"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 12.3.9 书店三题备题之三

作者要分别选择招牌、店主来历与柜台旧物。三次调用可以在同一回复中发出。只登记，不把这次调用产生的新引用用于同一回复中的等待。

声明形状见 12.3.1。

**模型调用**

```json
{"mode":"register","question":"柜台上留着哪样旧物？","independent":true}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {"tool":"ask_author","summary":"本题已登记，尚未请求等待。请核对本组回执。","status":"open","question_ref":"Q3"},
    "source_refs": [{"ref":"Q3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

#### 12.3.10 等本组全部，答齐即可停

第 4 例的另一种委托。作者明确只收集答案。三道普通题全部仍待答且真实回执可见，沿原顺序可以省略列表。只答部分、自由输入、期间插话仍交回主创一次。

声明形状见 12.3.4。

**模型调用**

```json
{"mode":"wait","after_answer":"finish"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "已请求按Q1、Q2、Q3等答，本次没有新增问题。",
      "status": "wait_requested",
      "question_refs": ["Q1","Q2","Q3"],
      "after_answer": "finish"
    },
    "source_refs": [{"ref":"Q1"},{"ref":"Q2"},{"ref":"Q3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 12.3.11 本书另有暂缓事项，本次问独立问题

已读的两项都与此次亲选无关，选择 new。作者要求只选一项就停。

声明形状见 12.3.3。

**模型调用**

```json
{
  "question": "这场戏的第一句话由谁说？",
  "replies": [{"answer":"掌柜先开口。"},{"answer":"沈砚先开口。"}],
  "later_ref": "new",
  "after_answer": "finish"
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。",
      "status": "open",
      "question_ref": "Q11",
      "question_refs": ["Q11"],
      "after_answer": "finish",
      "wait": "awaiting_author"
    },
    "source_refs": [{"ref":"Q11"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 12.3.12 当前暂缓题已绑定原件，不重填附件

L2 已绑定第七章的两个结尾和本次试接用途。作者要亲自选择先试接哪稿。若已经点名乙稿，无须再问。

声明形状见 12.3.3。

**模型调用**

```json
{"question":"两稿带回的东西不同。回家摊开包袱这一段，你想先试接哪一稿？","later_ref":"L2","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。已关联“第七章的两个结尾”。本次提问尚未解决该事项。本题只用于当前讨论或试读，不改变原取舍。",
      "status": "open",
      "question_ref": "Q12",
      "question_refs": ["Q12"],
      "after_answer": "continue",
      "wait": "awaiting_author",
      "later_ref": "L2",
      "material_refs": ["D4","D5"]
    },
    "source_refs": [{"ref":"Q12"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 12.3.13 有等待时另备一道独立题

作者在主输入里要求补问另一项独立的创作选择。只登记，不抢占当前题和输入焦点。

声明形状见 12.3.6。

**模型调用**

```json
{"mode":"register","question":"你希望屋里弥漫哪一种气味？","independent":true}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {"tool":"ask_author","summary":"本题已登记，尚未请求等待。请核对本组回执。","status":"open","question_ref":"Q13"},
    "source_refs": [{"ref":"Q13"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 12.3.14 旧的暂缓版本不再有效

调用参数与发出时的声明相符，但随后作者在别处改变了再谈时机。重新读取现况，不把旧题改成新题绕过。

声明形状见 12.3.3。

**模型调用**

```json
{
  "question": "船家当时的答复被锣声盖住了。现在要写次晨赴约，他到底答应改期了吗？我倾向让他答应，这样沈砚白等一场，才发现自己听错了。",
  "later_ref": "L1",
  "replies": [{"answer":"船家答应改期。","effect":"次晨船家不会按原约来，沈砚会等空。"},{"answer":"船家没答应改期。","effect":"两人会在渡口碰面，可以当面说清误会。"}],
  "after_answer": "continue"
}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "ask_author",
      "summary": "原暂缓事项已变化或已结束。请先核对现行取舍与再谈约定，不要改填 new 重问。",
      "error_code": "later_question_unavailable"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "原暂缓事项已变化或已结束。请先核对现行取舍与再谈约定，不要改填 new 重问。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

#### 12.3.15 换题失败，原题仍在

假设换题提交失败。只有回滚事实已核实时才承诺原题不变。

声明形状见 12.3.6。

**模型调用**

```json
{
  "replace_question_ref": "Q6",
  "question": "小屋没有院子。蓑衣挂在门后，还是靠窗的墙上？",
  "replies": [{"answer":"挂在门后。","effect":"门一开就会碰到蓑衣。"},{"answer":"挂在靠窗的墙上。","effect":"路过窗外的人也可能看见它。"}]
}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"ask_author","summary":"换题没有生效。原题、顺序和未发输入保留。请核对当前原题后再决定是否仍需换题。","error_code":"replacement_failed"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "换题没有生效。原题、顺序和未发输入保留。请核对当前原题后再决定是否仍需换题。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O15",
  "budget_after": null
}
```

#### 12.3.16 等待与新增同批，整组不得提前交出

与第 4 例相近，但主创还在同一回复里补登记第四题。已登记结果逐项回读，核齐后才可请求等待。

声明形状见 12.3.4。

**模型调用**

```json
{"mode":"wait","question_refs":["Q1","Q2","Q3"],"after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"ask_author","summary":"尚未收到本批新题的登记结果，未开始整组等待。请读回执后再选范围。","error_code":"question_receipt_required"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "尚未收到本批新题的登记结果，未开始整组等待。请读回执后再选范围。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

#### 12.3.17 参数漏填，不能猜成登记或等待

只有题干，不知道要登记还是立即请求等待。请只补实际需要的分支。

声明形状见 12.3.1。

**模型调用**

```json
{"question":"老周展开那张空票时，认出是谁的笔迹了吗？"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "ask_author",
      "summary": "本次调用未执行。单题等答要填 after_answer，只备题要填 mode=register。请核对同批其他问题的实际回执。",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次调用未执行。单题等答要填 after_answer，只备题要填 mode=register。请核对同批其他问题的实际回执。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O17",
  "budget_after": null
}
```

### 12.4 答复后实际还要做什么

| 原委托及提交事实 | 主创和应用的接续 |
|---|---|
| “先问老周认没认出笔迹，再写。”作者答“认出来了，但他故意装作不认识” | 保留识破与掩饰的区别，按实际原话完成所欠正文。不要再问老周认没认出，也不要用答题代替交稿 |
| “只问小夏上不上车，上车再问车厢，问完就停。” | 第一题 continue。若答“不上车”便收束。只答“上车”才问车厢，末题可用 finish。若已说“上车，坐最后一节”，不再问车厢 |
| 作者三题只交回“旧匾”和“算盘”，主创尚欠书店开场 | 仅将两项实际答复与未答题送回。作者要亲定店主身世且开场必须写到时，只接回这一题。若已允许主创发挥，就继续写。若只需门外一景，无需催问身世 |
| 先暂存“院里”，再在主对话改为“门后”，最后才发送整组 | 发送前保护草稿，发送后按实际输入先后核实作者改口，不能仅因旧点选送到得晚就覆盖新要求 |
| 实际已定稿、改期或撤下原题 | 提问时重新核当前可用依据，旧等待凭据失效。答复后按真实效力继续。推荐方案、附件、普通点选和作者未提交的编辑都不能自行确认入书 |

保留[原任务](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#ask-author-review)中正常创作、问答和恢复的完整义务。届时须以实际产品界面、作者输入、后继请求和成稿核实。

<a id="delivery-confirmation-examples"></a>

## 13. 23B 请求正式确认 · 生产对照与工具级指令样例（2026-12-28 作者按方案 C 整体定稿）

[四段说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-confirmation-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-confirmation-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-confirmation-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-confirmation-review)

### 13.1 先问作者到底要决定什么

同是两版《归灯》，作者要的可能是看稿、打磨其中一稿、正式选稿，也可能已经决定采用哪稿。先读真实委托和交付范围。主创结合前文、书的方向和人物处境给建议。若“父子从彼此试探到第一次说真话”是作者确定的全书方向，主创可以说清提前揭晓笔迹归属会怎样改变父亲下一场的选择。作者仍可决定让父子更早摊牌。建议、试接与作者正式采用哪一稿分别核实，不能据一次局部手改擅改全书目标。

| 作者眼前的要求 | 应有体验 |
|---|---|
| “写完先给我看。”“把两版给我比一比。” | 直接交付或读稿比较，交稿本身不制造确认义务。不能仅因有两稿就占用输入区 |
| “第二版好些，接着改。”“让我选一稿继续试。” | 前者沿所指稿修改。后者确需亲选时用普通题。不得入书，不强制记录为长期决定 |
| “交稿时就让我确认是否入书。” | 有资格的单项沿随稿确认一次完成。若已交但明确没成题，沿原稿补题。已在等待时保留原进度 |
| “上次那两版结尾，我现在要挑一版定稿。” | 找到两份准确原件，沿原暂缓事项或独立新选择发一道题。能分清同名稿，选定后按真实版本接续，另一稿保留 |
| “把两个人和世界规则都准备好，逐个问我。” | 所有内容备齐，再用一次 23B，按独立决定逐件展示。任一项可单独改、确认、舍弃或转讨论。已办项不重复，余项不提前生效 |
| “就把第二稿写进第六章。”“两稿我都不要了。” | 已明确所指和授权时，按原话核每一项并执行 27 或读回真实效果，不再请求选择。“都不要了”须先辨明所指是稿件还是某个写法，不能据此删除正式章节 |
| “先等我定哪稿，期间帮我查前面父亲什么时候认出笔迹。” | 按当前权限查证，不重发问题、不代选、不提前续写依赖该决定的段落。保留原题、主输入、手改及其来源 |

### 13.2 为什么保留这些输入

**已有设计。** 沿[第六组分工](#collaboration-scope)、[正式写入边界](../contracts/VS-04-adoption-boundary-contract-pack.md#L84-L112)、[同组逐项提交](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L238-L246)及[工作台问答](../07-workbench-ui-contract.md#L198-L214)。确认件数按作者能分别决定多少件事来分。一个决定所必需的效果一起提交。独立项分别生效。等答期间插话不影响已办进度，作者可以修改意图。仍可办的选择按真实来源和依赖继续。

| 当前生产路径 | 已有能力和缺口 | 已定调整 |
|---|---|---|
| [Application 供给](../../../apps/novel_application/lib/novel_application/session_history.ex#L159-L190)、[原件选取与声明](../../../apps/novel_application/lib/novel_application/question_input.ex#L68-L244) | 实际交付回执、已读的有来源原件或暂缓事项可提供原件引用，排除已知已决项。普通题与确认用同一声明，最终资格仍须在执行时核 | 拆成独立声明，复用同一事实提前收窄。缺依据可见查法，已有有效回执不强制再读一遍。近似标题、内部试写、当前选中的页均不产生资格 |
| [正式确认生成](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L100-L278)、[题面及实际效果](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L571-L645) | 单稿及逐件题面已由应用生成，输入仍强制 question。择一用模型题面及应用按原件顺序生成的选项，实为一次选择。固定 ask_and_wait 仍须模型手填 | 统一由应用生成准确的正式题面，单份不填方式，多份由主创选逐件或择一。[同轮公开文字](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1381-L1416)保留主创可选的比较和建议，不能用建议改授权效果 |
| [随稿成题与替换](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L280-L340)、[暂缓原项](../../../apps/novel_application/lib/novel_application/later_question.ex#L144-L204) | 已有随稿成题及原件已交但确认不可用的分支。重提须核原事项和材料，现正式参数仍要列相同的原件、次序和方式 | 原项确已固定为单份或互斥选稿时只选原事项。沿最新时机，原题无正式选择依据时不升级。新题不得凭同名自动关联或冲销暂缓 |
| [出题前核定](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L211-L248)、[当前原件和作者提交](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L853-L913)、[原问题效果](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L962-L1016) | 已有原件级资格核实、真实答案和处置路径。逐件可跳过已失去写入资格的独立稿并返回原因，择一不可缩小备选范围 | 维持两处真实核实和原事务，明确这次没有发题的成员与原因。依赖变化、未实际交付和错误引用分别反馈。只凭技术上完成一次调用不能概括全组结果 |
| [等待回执](../../../apps/novel_application/lib/novel_application/question_wait.ex#L149-L161)、[逐件可见范围](../../../apps/novel_application/lib/novel_application/question_answers.ex#L117-L155)、[答后路径](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L507-L654) | 当前等待字段可在实际提交前组装。已有回答后按处置、剩余题、讨论和自由答复接续的分支 | 只按已提交事实报告正在等待。应用负责按原顺序接续，主创根据作者真正的选择、手改、插话和回执继续完成委托 |
| [问答的原位编辑](../../../frontend/src/components/workbench/AgentRunAnswerPrompt.tsx#L485-L637)、[选中单稿](../../../frontend/src/components/workbench/ComposerDock.tsx#L152-L179)、[真实提交](../../../frontend/src/components/workbench/WorkbenchScreen.tsx#L369-L408) | 已有单项可编辑内容的确认、手改、舍弃和讨论路径。择一由每份原稿绑定选择，不能从单份编辑推断所有多稿都能在本题内任意改写 | 每项按具体合法效果呈现。多稿沿已有选稿语义，修改请求回到所指版本。应用生成题面不新增交互容器，也不把作者看过的稿当作已选稿 |

**同一百章样本。** 按[本组统计口径](#collaboration-evidence)复看 2,775 条物理请求中的 25 次 `ask_author` 调用。带 `confirmation_mode` 的 6 次组成三对，全部为 each 和 continue。12 月 25 日第 8、61 行和 26 日第 200 行分别为三份、一份、一份原件，后继回执均指向漏填 `mode`。下一次均填入 ask_and_wait，随后收到登记回执。三对不能当成六次独立委托，登记成功也不能证明已入书。此窗口无独立 23B 实发。另有[普通题误当正式确认](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3663-L3669)的旧记录，普通题即使带稿、问了确认，仍无法据此办理新稿。不要用模型写的“确认”两字生成写权。

**原任务的三类对照。** [同名多稿](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2830)曾在两份同名概况之间难以辨认。沿原材料顺序编号后，重开、重提并选第二稿，另一稿保留。[出题与提交间的变化](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2870-L2872)有规则变动时独立人物仍可确认、第二项失效不回滚第一项的记录。[续章后正式核读](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L513)记录过 finish 漏掉核读，另一轮用 continue 才读回。均为历史记录，未据此宣称本次新工具在桌面通过。

| 本次比较 | 作者体验与模型负担 |
|---|---|
| A 沿用现有问答内容要求，只去掉固定等待参数 | 每次仍要求模型拟正式题面和填方式。逐件题面实际上由应用生成，择一时还可能把“想先读哪份”和“正式采用哪一份”混写 |
| B 只交原件，让应用决定如何问及答后是否继续 | 两份人物稿可能逐人决定，也可能只选一人建档。作者选完是否需要续写、核读或停止同样无法从数量判断，容易越过真实委托 |
| **C 已定，保留确需主创判断的选择** | 单份只选原件和答后安排，多份新题明确关系，原项固定时不重填。应用给正式题面和真实可办操作。代价是主创需在有实际分歧时识别意图，应用必须保证原件、题序、可见建议与正式操作对应 |

### 13.3 六份动态声明与十四组调用回执

以下为拟发样例。D、L、Q 和 O 代表实际供给的原件、暂缓事项、问题和观察引用。只在已实际收到这些值时原样使用。示例互相独立，重复请求例明确接回例 1。第 2、3 例只出现一种多份方式，前提是当前业务事实能够排除另一种。若两种都可能，沿第 6 例由主创判断。以下示例只表示实际登记与等待情况，作者的提交和后续处置另核。

#### 13.3.1 已交未发题，沿第五章续稿补问

作者要求确认后核读第五章。真实回执说明已经交稿但没有成题。单份稿也要核所指，不能重交正文。

**当次完整声明**

```json
{
  "name": "request_delivery_confirmation",
  "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n原稿已经交付，仍需确认时只补这次确认，不要重交。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
  "input_schema": {
    "type": "object",
    "properties": {
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D1"]},
        "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D1\",\"label\":\"第五章《灯下》末尾续稿，第一稿，拟追加到本章末尾\"}]",
        "maxItems": 1
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
      }
    },
    "required": ["after_answer","material_refs"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"material_refs":["D1"],"after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已登记《灯下》末尾续稿的确认题，已请求等答。未写入作品。正在等待《灯下》末尾续写确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q1",
      "question_refs": ["Q1"],
      "material_refs": ["D1"],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 13.3.2 三个独立决定，按顺序逐项处理

两份人物小传与一条世界规则已全部交付。该例假定本次业务范围已明确支持逐件处理。作者要逐一确认，办完即停。确认第一题后才展示第二题，余项必须各自决定。

**当次完整声明**

```json
{
  "name": "request_delivery_confirmation",
  "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n本次新增确认选多份时只能逐件决定，填 confirmation_mode=each。需要择一时先核齐实际备选，不改成逐件确认。\n先备齐作者要求的整组内容。只有能分别生效的事项才逐件确认，不能把同一个决定拆开。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
  "input_schema": {
    "type": "object",
    "properties": {
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D4","D5","D6"]},
        "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D4\",\"label\":\"人物小传，新增柳青\"},{\"value\":\"D5\",\"label\":\"人物小传，新增杨帆\"},{\"value\":\"D6\",\"label\":\"世界规则《夜渡》，修订第一条禁令\"}]"
      },
      "confirmation_mode": {"type":"string","enum":["each"],"description":"each 逐件确认，每件单独生效。"},
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
      }
    },
    "required": ["after_answer","material_refs"],
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["material_refs"],
        "properties": {"material_refs":{"maxItems":1}},
        "not": {"required":["confirmation_mode"]}
      },
      {"required":["material_refs","confirmation_mode"],"properties":{"material_refs":{"minItems":2}}}
    ]
  }
}
```

**模型调用**

```json
{"material_refs":["D4","D5","D6"],"confirmation_mode":"each","after_answer":"finish"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已按顺序登记柳青、杨帆、《夜渡》的确认题，已请求逐件等答。各项分别生效，本次未写入作品。正在等待柳青小传确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q2",
      "question_refs": ["Q2","Q3","Q4"],
      "material_refs": ["D4","D5","D6"],
      "confirmation_mode": "each",
      "after_answer": "finish",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q2"},{"ref":"Q3"},{"ref":"Q4"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 13.3.3 两个结尾只选一个，答后还要续写

两份同名稿都是替换第六章正文，本次互斥。确认前先说明有据的差异。例中第一稿让父亲认出笔迹，第二稿让他折起信纸不动声色。作者要选一份入书后再写下一章，主创可以在同次公开回复中说“我倾向第二稿。读者先看见他藏信，下一章父子见面时，儿子还得试探他到底知道多少。”

**当次完整声明**

```json
{
  "name": "request_delivery_confirmation",
  "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n本次新增确认选多份时只能择一，填 confirmation_mode=choose_one。不要借此处理可分别决定的事项。\n择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。\n同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
  "input_schema": {
    "type": "object",
    "properties": {
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D2","D3"]},
        "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D2\",\"label\":\"第六章《归灯》第一稿，来自初次交稿，拟替换整章正文\"},{\"value\":\"D3\",\"label\":\"第六章《归灯》第二稿，沿第一稿修订，拟替换整章正文\"}]"
      },
      "confirmation_mode": {"type":"string","enum":["choose_one"],"description":"choose_one 用一道题从互斥的几稿中选一稿正式采用。"},
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
      }
    },
    "required": ["after_answer","material_refs"],
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["material_refs"],
        "properties": {"material_refs":{"maxItems":1}},
        "not": {"required":["confirmation_mode"]}
      },
      {"required":["material_refs","confirmation_mode"],"properties":{"material_refs":{"minItems":2}}}
    ]
  }
}
```

**模型调用**

```json
{"material_refs":["D2","D3"],"confirmation_mode":"choose_one","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已为《归灯》第一稿和第二稿登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。正在等待《归灯》选稿题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q5",
      "question_refs": ["Q5"],
      "material_refs": ["D2","D3"],
      "confirmation_mode": "choose_one",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q5"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 13.3.4 作者主动重提原来的两稿

作者说“现在咱们就定上回搁下的两版结尾，我选完你接着写”。原项、再谈约定、原件、版本和顺序均已核实。不能再拼入第三稿。

**当次完整声明**

```json
{
  "name": "request_delivery_confirmation",
  "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。\n先看原问题和最新再谈约定。只在作者现在要定或当前委托确实要先定时重提，说明为什么现在需要选。\n重提已绑定原稿的同一选择，只选 later_ref 和 after_answer。不要重新列稿、改变次序或换稿。\n对约定等作者主动再谈的事项，不按旧提醒催问。\n同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
  "input_schema": {
    "type": "object",
    "properties": {
      "later_ref": {
        "type": "string",
        "enum": ["L1"],
        "description": "选本次要重提的原事项。本次可重提（数据）[{\"value\":\"L1\",\"label\":\"第六章《归灯》选稿，约定作者主动再谈，按原顺序从 D2 第一稿和 D3 第二稿中择一替换整章正文\"}]"
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
      }
    },
    "required": ["after_answer","later_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"later_ref":"L1","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已为《归灯》第一稿和第二稿登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。已关联“第六章选稿”。发题没有解决原事项。正在等待《归灯》选稿题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q6",
      "question_refs": ["Q6"],
      "material_refs": ["D2","D3"],
      "confirmation_mode": "choose_one",
      "later_ref": "L1",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q6"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 13.3.5 另有暂缓，本次只决定手改后的整卷大纲

本书有暂缓问题，本次已核实无关。作者指定的手改已提交。即使卷内有三十份章纲，本次确认仅更新整卷规划，不能新建三十章。

**当次完整声明**

```json
{
  "name": "request_delivery_confirmation",
  "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n先看原问题和最新再谈约定。只在作者现在要定或当前委托确实要先定时重提，说明为什么现在需要选。\n核对作者所指的是交付原稿还是已提交的手改版。所指有误或不清楚时先查原件。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
  "input_schema": {
    "type": "object",
    "properties": {
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D7"]},
        "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D7\",\"label\":\"第一卷大纲第二稿，含已提交的第三章手改，拟更新整卷规划\"}]",
        "maxItems": 1
      },
      "later_ref": {"type":"string","enum":["new"],"description":"本次只可确认与暂缓事项无关的新问题，填 new。"},
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
      }
    },
    "required": ["after_answer","later_ref","material_refs"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"material_refs":["D7"],"later_ref":"new","after_answer":"finish"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已登记第一卷大纲第二稿及已提交手改的确认题，已请求等答。未写入作品。正在等待整卷大纲确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q7",
      "question_refs": ["Q7"],
      "material_refs": ["D7"],
      "confirmation_mode": "each",
      "after_answer": "finish",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q7"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 13.3.6 新题和重提均可用，由主创分清意图

此刻既有原暂缓选稿，也有两份已交付的不同人物小传。作者要分别决定两人是否建档，再据实解释下一场戏。仅本次选中的两人进入确认。若作者要只选一个人正式建档，同一批实际原件也能承接择一。

**当次完整声明**

```json
{
  "name": "request_delivery_confirmation",
  "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n新增确认选多份时必须填 confirmation_mode。能逐件决定用 each，同一选择只能正式采用其中一稿用 choose_one。不要按稿件数量或同名猜。\n先备齐作者要求的整组内容。只有能分别生效的事项才逐件确认，不能把同一个决定拆开。\n择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。\n先看原问题和最新再谈约定。只在作者现在要定或当前委托确实要先定时重提，说明为什么现在需要选。\n重提已绑定原稿的同一选择，只选 later_ref 和 after_answer。不要重新列稿、改变次序或换稿。\n对约定等作者主动再谈的事项，不按旧提醒催问。\n同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
  "input_schema": {
    "type": "object",
    "properties": {
      "material_refs": {
        "type": "array",
        "minItems": 1,
        "uniqueItems": true,
        "items": {"type":"string","enum":["D4","D5"]},
        "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D4\",\"label\":\"人物小传，新增柳青\"},{\"value\":\"D5\",\"label\":\"人物小传，新增杨帆\"}]"
      },
      "confirmation_mode": {"type":"string","enum":["each","choose_one"],"description":"each 逐件确认，每件单独生效。choose_one 用一道题从互斥的几稿中选一稿正式采用。"},
      "later_ref": {
        "type": "string",
        "enum": ["new","L1"],
        "description": "独立新问题填 new，重提选对应的原事项。本次可选来源（数据）[{\"value\":\"new\",\"label\":\"本次独立新问题\"},{\"value\":\"L1\",\"label\":\"第六章《归灯》选稿，约定作者主动再谈，按原顺序从 D2 第一稿和 D3 第二稿中择一替换整章正文\"}]"
      },
      "after_answer": {
        "type": "string",
        "enum": ["continue","finish"],
        "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
      }
    },
    "required": ["after_answer","later_ref"],
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["material_refs"],
        "properties": {"later_ref":{"enum":["new"]},"material_refs":{"maxItems":1}},
        "not": {"required":["confirmation_mode"]}
      },
      {
        "required": ["material_refs","confirmation_mode"],
        "properties": {"later_ref":{"enum":["new"]},"material_refs":{"minItems":2}}
      },
      {
        "properties": {"later_ref":{"enum":["L1"]}},
        "not": {"anyOf":[{"required":["material_refs"]},{"required":["confirmation_mode"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{"material_refs":["D4","D5"],"confirmation_mode":"each","later_ref":"new","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已按顺序登记柳青、杨帆的确认题，已请求逐件等答。各项分别生效，本次未写入作品。正在等待柳青小传确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q8",
      "question_refs": ["Q8","Q9"],
      "material_refs": ["D4","D5"],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q8"},{"ref":"Q9"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 13.3.7 出题时才发现一项依赖已过期

发起前所指三件均已备齐。在执行复核时，独立的规则稿依据已变。两份人物小传不依赖该条原规则。模型要据实核对未办项。

声明形状见 13.3.2。

**模型调用**

```json
{"material_refs":["D4","D5","D6"],"confirmation_mode":"each","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已按顺序登记柳青、杨帆的确认题，已请求逐件等答。各项分别生效，本次未写入作品。《夜渡》未发题。原规则的有效版本已变化，请查当前规则。原件保留，不要重提已登记的部分。正在等待柳青小传确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q10",
      "question_refs": ["Q10","Q11"],
      "material_refs": ["D4","D5"],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false,
      "unavailable_deliveries": [{"artifact_ref":"D6","reason":"原规则的有效版本已变化"}]
    },
    "source_refs": [{"ref":"Q10"},{"ref":"Q11"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 13.3.8 择一时一份失效，保留全部选稿

第一稿依据的原规则已经修订，第二稿不依赖该条。即使第二稿可办，也不把二选一改成只确认第二稿。

声明形状见 13.3.3。

**模型调用**

```json
{"material_refs":["D2","D3"],"confirmation_mode":"choose_one","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "《归灯》第一稿不能按原依据确认。第一稿使用的原规则已被修订，请先查当前规则。整组选稿未发题，不能删去这一稿或替作者选。",
      "error_code": "question_material_unavailable",
      "unavailable_deliveries": [{"artifact_ref":"D2","reason":"第一稿使用的原规则已被修订"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "《归灯》第一稿不能按原依据确认。第一稿使用的原规则已被修订，请先查当前规则。整组选稿未发题，不能删去这一稿或替作者选。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 13.3.9 同一问题已经登记，等待状态待核

回查已核实登记，尚未核到是否进入等待。原稿不重交，系统不虚构作者已看见。

声明形状见 13.3.1。

**模型调用**

```json
{"material_refs":["D1"],"after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已找到原确认题Q1，请按当前进度接续。没有重复发题。确认题已登记，是否已进入等待仍待核对。请查原题，不要重发。",
      "status": "open",
      "question_ref": "Q1",
      "question_refs": ["Q1"],
      "material_refs": ["D1"],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

#### 13.3.10 只改再谈时间后，旧请求不能照办

出题前原约定已经变动，必须重新核实当前约定。作者只是调整再谈时间时走 22C。

声明形状见 13.3.4。

**模型调用**

```json
{"later_ref":"L1","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "原事项已变化或结束。请核对最新取舍和再谈时机，不要改填 new 重问。未发题。",
      "error_code": "later_changed"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "原事项已变化或结束。请核对最新取舍和再谈时机，不要改填 new 重问。未发题。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 13.3.11 漏填多件之间的关系

两个独立交付或两种备选都有可能。不能静默选 each 或 choose_one。

声明形状见 13.3.6。

**模型调用**

```json
{"material_refs":["D4","D5"],"later_ref":"new","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "多份原件须说明逐件决定还是互斥择一。请按本次可选方式填写 confirmation_mode，未发题。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["confirmation_mode"],"reason":"选多份时按本次意图提供 each 或 choose_one"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "多份原件须说明逐件决定还是互斥择一。请按本次可选方式填写 confirmation_mode，未发题。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 13.3.12 重复提交同一原稿

同一次请求因恢复再次核对，已从真实记录找到先前题目和等待。没有新增问题。

声明形状见 13.3.1。

**模型调用**

```json
{"material_refs":["D1"],"after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已找到原确认题Q1，请按当前进度接续。没有重复发题。正在等待《灯下》末尾续写确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q1",
      "question_refs": ["Q1"],
      "material_refs": ["D1"],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 13.3.13 重提时另填新稿件

即使是当前可以办理的原件，也不能把暂缓的两版结尾换成两份人物资料。

声明形状见 13.3.6。

**模型调用**

```json
{"material_refs":["D4","D5"],"confirmation_mode":"each","later_ref":"L1","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "重提沿原稿件和原选择。请勿另列稿件或改变确认方式。未发题。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["material_refs"],"reason":"重提时省略 material_refs 和 confirmation_mode"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "重提沿原稿件和原选择。请勿另列稿件或改变确认方式。未发题。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 13.3.14 只确认独立新题中的一份

当前有多份可用，作者此刻只要确认杨帆一人。取一份时不再填确认方式。

声明形状见 13.3.6。

**模型调用**

```json
{"material_refs":["D5"],"later_ref":"new","after_answer":"continue"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已登记杨帆小传的确认题，已请求等答。未写入作品。正在等待杨帆小传确认题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q12",
      "question_refs": ["Q12"],
      "material_refs": ["D5"],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q12"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

### 13.4 作者真正作答后

| 发生的事实 | 怎样继续 |
|---|---|
| 作者确认《归灯》第二稿，正式事务也已完成 | 后继请求取回实际采用的第二稿。若父亲只把信折好，下一章不能写成父子刚在上一章当面摊牌。只因读者看见折信也不能断言父亲已经认出笔迹。按真实选稿接续，不把第一稿的情节带入正文 |
| 作者选第二稿时把“把信放进口袋”改成“把信递给儿子”并已提交生效 | 以实际写入的手改版核实儿子是否有机会读到信，不沿模型交付前的情节续写。若该选稿方式没有手改提交入口，则沿所指版本修订，不能声称手改已提交 |
| 先确认柳青，再对杨帆选择继续讨论 | 核回柳青的实际入档结果。杨帆的原稿和手改保留，回到主对话，不把讨论视为舍弃或跳过，不推进第三项。杨帆随后确认或舍弃生效才按原序继续 |
| 作者先择一试接，此后才明确“就把第二稿正式入书” | 试接不生效。后来的主输入由 27 按当时可指向的真实交付和授权核实，无需再发 23B。若已有真实处置回执，只读结果 |
| 作者在等待期间又说“不要先让父子见面” | 对照当前原题和实际输入判断。无关要求保留原题，影响原稿时先厘清应改哪一版，未发送编辑不进入模型。不能将新要求当作已选某稿 |
| 选稿中断、提交结果不明或后项写入失败 | 依原会话、已登记问题、处置及正式作品回读。只接续仍有效部分，保留已办项和所有交付、所指手改。找不到回执不代表未发生，不能靠重发解决 |

后继反馈逐句见 [§21.9.3](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-confirmation-feedback)。作者已按方案 C 整体定稿，运行时尚未迁移。真实委托、当前声明、桌面上的原件与选项、实际提交、写入及下一章成稿由 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-confirmation-review) 承接。

<a id="resolution-examples"></a>

## 14. 24 处理已有未决问题 · 生产对照与工具级指令样例（2026-12-28 作者按方案 C 整体定稿）

[四段说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolution-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolution-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolution-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#resolve-question-review)

### 14.1 为什么要把作者的一条话放回原问题里

作者希望保留父子关系的走向，同时决定让女儿当晚离家。眼前只改一句设定，后面几章可能都会受影响。主创需要区分人物是否在场、是否看见、此后是否从别人处得知。问答只解决作者眼下要决定的部分。若后面已有她当夜亲眼见到红印的句子，主创按需核读，说明具体矛盾及可选改法，不仅靠关闭题目就擅改后文、重写人物认知或新增全书约束。

| 作者主输入 | 对原题的处理 | 对这次创作的影响 |
|---|---|---|
| “女儿那晚不在家。” | 女儿在不在家已答，以她在家为前提的目击题结束 | 不能捏造她从未见过红印，也不能推断她后来不知情 |
| “她可能不在家，我还没想好。” | 原题和从属题都保留 | 不凭猜测完成后续决定，先推进不依赖这点的内容 |
| “这一章天气再冷些。” | 未改变的题全部保留，不调用 24 | 在原授权范围内处理气氛，不迫使作者重答 |
| “小屋没有院子。” | 若说好由作者在两处中亲选，题从未展示就只换院子选项，展示过则沿 23A 整题替换。若主创有权安排且已决定挂门后，沿 24 记录安排 | 作者只说没有院子。不能把门后写成作者指定。原题展示过也不能悄悄改选项 |
| “第四段的父亲为什么突然改口？先解释，确认留着。” | 直接查证或分析，保留确认 | 不进入会结束原题的只读讨论 |
| “这几处改顺，先给我看。” | 以作者所指的原件和手改为底稿，直接查稿及修订 | 不先用 24 解除确认。修订仍需确认时按真实新版本替换，作者只要看稿时不强加确认 |
| “先把确认收起来，只谈这稿。” | 仅对当前合格的确认用 discuss_only | 保留手改，后续只有查阅和讨论。不能把改稿、正式决定、暂缓或新创作委托走成此分支 |
| “撤掉这道确认，原稿留着，改为先整理父子冲突。” | withdraw_confirmation 只结束原确认，以完整新委托接回 | 旧稿不作处置，不能把关闭请求当成新委托已完成或同批立即扩权 |

### 14.2 已有设计、当前实现及取舍

**已定依据。** [第六组职责](#collaboration-scope)已确定同一条主输入可以影响多题，24 保留一个工具。[23A](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question)负责普通出题及已展示题的原位重问。[23B](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation)负责正式确认。[UA-01](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L268-L280)要求分开已答、前提变化、主创安排、原位更新未展示选项和已展示后的换题。主对话是作者可以随时补充原意的入口，不用再建一套问题清单。

| 核实的生产事实 | 本次建议与取舍 |
|---|---|
| [主输入的所指](../../../frontend/src/components/workbench/WorkbenchScreen.tsx#L412-L440)、[作者发言进入等待](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1002-L1049)、[声明收窄](../../../apps/novel_application/lib/novel_application/session_history.ex#L224-L233)已经有本次真实发言和发送当时的题目，固定一个 author_input_ref 枚举 | 应用直接绑定唯一来源，沿 [AuthorInput](../../../apps/novel_application/lib/novel_application/question_answers.ex#L264-L275)原有核验。模型只选题，不重复发言，不按最后一条历史猜 |
| [现有两种声明](../../../apps/novel_application/lib/novel_application/question_answers.ex#L117-L262)与[实发原文](2026-12-26-tool-instructions.md#tool-resolve-author-question)合看。普通题排除了带材料的题，未开放改选项。两类题都能选 obsolete，但只有确认题同时触发委托切换 | 普通题保留原三种结果，补未展示的局部修正。明确的 23A 附稿普通题只办创作答复，不接受正式操作。正式确认只发专用的 discuss_only、withdraw_confirmation，不与普通结果混用。按既有真实状态决定是否出现 |
| [确认资格](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L280-L305)要求核当时所见原稿、当前同题、单份材料等。[切换结果](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1445-L1473)和[只读供给](../../../apps/novel_application/lib/novel_application/later_question.ex#L20-L84)会影响后继能力，转讨论确实只能查阅与对话 | 供给前就说明后果。仅改稿直接用修订。正式确认下的替代委托按原话在后继请求续行。同批不得用关题取得写权。不以关键词、模型自报或通用“关闭”自动换目标 |
| [结果组装](../../../apps/novel_application/lib/novel_application/question_answers.ex#L264-L338)现给 resolved、remaining 和未写入标志。[会话事实](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L2121-L2146)保留处理依据。[事务](../../../apps/novel_persistence/lib/novel_persistence/author_question_resolution.ex#L14-L83)核同一组实际未决题并处理关闭 | 保留结果字段，补逐题摘要及实际选项变化。修改仍待答选项不能走移除原问答动作的闭题逻辑。需按展示事实核验并保留同一等待、输入、原选项身份及顺序，新答案另给引用 |

**百章实际样本。** 沿[本组口径](#collaboration-evidence)核对本机原请求、同一运行和调用对应的回执。2,775 次请求中 14 次提供 `resolve_author_question`，均为一条主输入、一道正式题、仅 discuss 和 obsolete 两个可选结果。3 次实际调用均有成功回执，各退出一题，remaining 为空且没有正式写入。该窗口不能证明普通题和未展示选项修正已验证。这里的 25、27 是 12 月的日期，斜杠后为当日日志物理行。

| 任务与日志位置 | 发生了什么 | 设计约束 |
|---|---|---|
| [第 24 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4026)，25/801–802 | 模型用 obsolete 退出正式确认，后继仍有 propose_prose，但用 create 交独立稿。原委托要局部修改 | 旧确认结束不代表作对了修订。必须核真实底稿、手改、修订来路和范围，不能用另起稿绕过修订 |
| [第 63 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4551)，27/436–440 | 作者要修改亲签和试行两处，模型用了 discuss。下一请求从 19 项工具降到 6 项查阅，之后调用 propose_prose 返回 tool_not_offered | 只读是所选操作的确定后果。作者要改稿时直接走修订。不能因关题回执成功就认定作者的工作办妥 |
| [第 64 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4557)，27/455–458 | 作者要求修正围堵人数、练功时间等，模型再次用 discuss，后继同样只剩 6 项查阅，交稿请求被拒 | 对照同稿修改、仅讨论、查证保留确认和明确改派。核真实委托能否在原对话里完成，不能据此放宽真正只读请求 |

以上已核清当时这两次缺少交稿工具的直接路径。并未证明只要改名，模型就必然正确选择，或原修订必然成功。另有[撤去旧确认并另行委托的历史正例](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3098-L3100)、[只读路径与恢复反例](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3154-L3162)及[一次受托处理三题](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3204)。原记录不替代新工具验收。

| 可选方案 | 作者体验和风险 |
|---|---|
| A 沿用现行名称和输入，补上未展示选项的调整 | 迁移较少。主创仍需回填唯一发言，容易把确认题中的讨论或前提消失当普通关题 |
| B 让应用推断原题和作者想怎样处理 | 模型输入少，但一句话可同时答题、补充背景并让另外一题失效。应用仅从展示次序和选项无法可靠识别 |
| **C 已定，按当前问题分别提供可办结果** | 应用绑定真实输入，主创逐题判断，只给受影响的题。手改、暂存和正式写入各守原边界。代价是要让应用核清实际展示和选项版本，主创仍需理解作者意图 |

### 14.3 五份动态声明与十四组调用回执

以下为拟发示例。Q 为真实原题、P 为原题内选项、O 为观察引用的示意值，均以当次供给为准。实际用户补充由原通道提供。各例独立，不把同一示例编号当作一次连续执行。前五例列完整声明，其余例指向适用声明。

#### 14.3.1 作者用主输入直接答题

原题问女儿当晚在不在家。作者发来“她不在家，天快亮才回来”。此时已核实作者消息和这一题。应用保存完整语境，不能只截取一个“不”字。

**当次完整声明**

```json
{
  "name": "resolve_author_question",
  "description": "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。\n先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。\n一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。\n作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。\n作者允许你决定，而且你已经选定具体写法时，用 agent_decided 写明安排。作者还要亲选时不能代定。\n作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。\n先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。",
  "input_schema": {
    "type": "object",
    "properties": {
      "resolutions": {
        "type": "array",
        "minItems": 1,
        "maxItems": 1,
        "uniqueItems": true,
        "items": {
          "type": "object",
          "properties": {
            "question_ref": {
              "type": "string",
              "enum": ["Q1"],
              "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q1\",\"label\":\"女儿当晚在家吗？（已展示）\"}]"
            },
            "outcome": {
              "type": "string",
              "enum": ["answered","obsolete","agent_decided"],
              "description": "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。agent_decided 表示你已受托选定写法，填写 arrangement。"
            },
            "reason": {"type":"string","minLength":1,"description":"说明这道题的哪个前提已经改变。不要代拟答案。"},
            "arrangement": {"type":"string","minLength":1,"description":"写你在委托内已选定的具体安排，不要说成作者原话。"}
          },
          "required": ["question_ref","outcome"],
          "additionalProperties": false,
          "oneOf": [
            {
              "properties": {"outcome":{"enum":["answered"]}},
              "not": {"anyOf":[{"required":["reason"]},{"required":["arrangement"]}]}
            },
            {
              "properties": {"outcome":{"enum":["obsolete"]}},
              "required": ["reason"],
              "not": {"anyOf":[{"required":["arrangement"]}]}
            },
            {
              "properties": {"outcome":{"enum":["agent_decided"]}},
              "required": ["arrangement"],
              "not": {"anyOf":[{"required":["reason"]}]}
            }
          ]
        },
        "description": "只处理本次消息改变的这道题。没有变化就不调用。"
      }
    },
    "required": ["resolutions"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"resolutions":[{"question_ref":"Q1","outcome":"answered"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "女儿是否在家已关联本次作者原话，不再等答。本组已无待答题。请核对原委托还有哪些工作。",
      "resolved": ["Q1"],
      "remaining": [],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 14.3.2 一句话答一题、消去一个前提、修正两项并留下余题

四题均已登记，按原委托由作者亲选。作者说“女儿那晚不在家。还有，小屋没有院子。”红印题依赖她在家。蓑衣题还没展示，门后仍可选，原说明预设她当晚开门，院子选项已经失效。船家晚归原因完全未提。应用按原顺序继续，不生成女儿从未见过红印的结论。

**当次完整声明**

```json
{
  "name": "resolve_author_question",
  "description": "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。\n先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。\n一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。\n作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。\n逐题看影响。同一句话可以解决几道题，也可以让另一些题失去前提。没有变化的题不要列。\n作者仍要亲选，题目也仍成立时，只用 option_changes 改有问题的选项。可以和其他题的变化一起提交，这道题继续等答。\n答案仍可选，只是影响说错了，就只改 effect。未发生的情节写成可能性。\n答案已不成立才用 replace_with 给出新答案和必要的影响。保留其余选项，不另加一道题。\n作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。\n先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。",
  "input_schema": {
    "type": "object",
    "properties": {
      "resolutions": {
        "type": "array",
        "minItems": 1,
        "maxItems": 4,
        "uniqueItems": true,
        "items": {
          "oneOf": [
            {
              "type": "object",
              "properties": {
                "question_ref": {
                  "type": "string",
                  "enum": ["Q1","Q2","Q3","Q4"],
                  "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q1\",\"label\":\"女儿当晚在家吗？（已展示）\"},{\"value\":\"Q2\",\"label\":\"若女儿在家，她看见船家手上的红印了吗？（未展示）\"},{\"value\":\"Q3\",\"label\":\"蓑衣挂在哪儿？（未展示，作者要亲选）\"},{\"value\":\"Q4\",\"label\":\"船家为什么这么晚才回来？（未展示）\"}]"
                },
                "outcome": {
                  "type": "string",
                  "enum": ["answered","obsolete"],
                  "description": "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。"
                },
                "reason": {"type":"string","minLength":1,"description":"说明这道题的哪个前提已经改变。不要代拟答案。"}
              },
              "required": ["question_ref","outcome"],
              "additionalProperties": false,
              "oneOf": [
                {"properties":{"outcome":{"enum":["answered"]}},"not":{"anyOf":[{"required":["reason"]}]}},
                {"properties":{"outcome":{"enum":["obsolete"]}},"required":["reason"]}
              ]
            },
            {
              "type": "object",
              "properties": {
                "question_ref": {
                  "type": "string",
                  "enum": ["Q3"],
                  "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q3\",\"label\":\"蓑衣挂在哪儿？（未展示，作者要亲选）\"}]"
                },
                "option_changes": {
                  "type": "array",
                  "minItems": 1,
                  "maxItems": 2,
                  "uniqueItems": true,
                  "items": {
                    "type": "object",
                    "properties": {
                      "option_ref": {
                        "type": "string",
                        "enum": ["P1","P2"],
                        "description": "选择这道题里的原选项。本题可改选项（数据）[{\"value\":\"P1\",\"label\":\"挂在门后。原说明为女儿当晚开门就会看见。\"},{\"value\":\"P2\",\"label\":\"挂在院子里的屋檐下。原说明为从院门就可能望见。\"}]"
                      },
                      "effect": {"type":"string","minLength":1,"description":"只改这项写法的影响，选项答案保持不变。"},
                      "replace_with": {
                        "type": "object",
                        "properties": {
                          "answer": {"type":"string","minLength":1,"description":"写一个作者可以直接选择、能回答原题的新答案。"},
                          "effect": {"type":"string","minLength":1,"description":"需要时说明这一新写法对人物、情节或读者体验的影响。"}
                        },
                        "required": ["answer"],
                        "additionalProperties": false,
                        "description": "提供替代原失效选项的新选项。不沿用原选项的影响说明。"
                      }
                    },
                    "required": ["option_ref"],
                    "additionalProperties": false,
                    "oneOf": [{"required":["effect"]},{"required":["replace_with"]}]
                  },
                  "description": "仅列仍待作者选择、从未展示的这道题里须修正的选项。每项一次，不填 outcome。"
                }
              },
              "required": ["question_ref","option_changes"],
              "additionalProperties": false
            }
          ]
        },
        "description": "同一条消息影响的题放在一起，每题一次。其余题省略。"
      }
    },
    "required": ["resolutions"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "resolutions": [
    {"question_ref":"Q1","outcome":"answered"},
    {"question_ref":"Q2","outcome":"obsolete","reason":"女儿当晚不在家，在家时是否看见红印的前提已消失"},
    {
      "question_ref": "Q3",
      "option_changes": [
        {"option_ref":"P1","effect":"船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"},
        {"option_ref":"P2","replace_with":{"answer":"挂在屋内靠窗的墙上。","effect":"蓑衣可能沾湿窗边那捆干柴。"}}
      ]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "女儿是否在家已关联本次作者原话，不再等答。是否看见红印因女儿当晚不在家已结束。没有生成作者答案。已修正蓑衣位置中挂在门后的影响说明。原答案保留，仍等作者选择。已替换蓑衣位置中失效的挂在院子里的屋檐下。新选项为挂在屋内靠窗的墙上，仍等作者选择。仍待回答蓑衣位置、船家晚归的原因。其余进度保留，无需重新发题或等答。",
      "resolved": ["Q1","Q2"],
      "remaining": ["Q3","Q4"],
      "option_changes": [
        {"question_ref":"Q3","option_ref":"P1","effect":"船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"},
        {
          "question_ref": "Q3",
          "option_ref": "P2",
          "replace_with": {"answer":"挂在屋内靠窗的墙上。","effect":"蓑衣可能沾湿窗边那捆干柴。"},
          "new_option_ref": "P3"
        }
      ],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"},{"ref":"Q2"},{"ref":"Q3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 14.3.3 已跳过的题可以交由主创安排

另题已有暂存答复，内容不给模型。蓑衣题看过后跳过，现有两题待答。作者说“小屋没有院子，蓑衣挂哪儿你定”。模型选了门后。保留原来未发的文字，不重排仍在回答的问题。

**当次完整声明**

```json
{
  "name": "resolve_author_question",
  "description": "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。\n先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。\n一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。\n作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。\n作者允许你决定，而且你已经选定具体写法时，用 agent_decided 写明安排。作者还要亲选时不能代定。\n作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。\n未发送的内容由作者保留。不要推测、代发或改写，不能用本次处理清空整组等待。\n先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。",
  "input_schema": {
    "type": "object",
    "properties": {
      "resolutions": {
        "type": "array",
        "minItems": 1,
        "maxItems": 1,
        "uniqueItems": true,
        "items": {
          "type": "object",
          "properties": {
            "question_ref": {
              "type": "string",
              "enum": ["Q3","Q4"],
              "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q3\",\"label\":\"蓑衣挂在哪儿？（已展示后跳过）\"},{\"value\":\"Q4\",\"label\":\"船家为什么这么晚才回来？（当前展示）\"}]"
            },
            "outcome": {
              "type": "string",
              "enum": ["answered","obsolete","agent_decided"],
              "description": "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。agent_decided 表示你已受托选定写法，填写 arrangement。"
            },
            "reason": {"type":"string","minLength":1,"description":"说明这道题的哪个前提已经改变。不要代拟答案。"},
            "arrangement": {"type":"string","minLength":1,"description":"写你在委托内已选定的具体安排，不要说成作者原话。"}
          },
          "required": ["question_ref","outcome"],
          "additionalProperties": false,
          "oneOf": [
            {
              "properties": {"outcome":{"enum":["answered"]}},
              "not": {"anyOf":[{"required":["reason"]},{"required":["arrangement"]}]}
            },
            {
              "properties": {"outcome":{"enum":["obsolete"]}},
              "required": ["reason"],
              "not": {"anyOf":[{"required":["arrangement"]}]}
            },
            {
              "properties": {"outcome":{"enum":["agent_decided"]}},
              "required": ["arrangement"],
              "not": {"anyOf":[{"required":["reason"]}]}
            }
          ]
        },
        "description": "为保留尚未提交的答复，本次最多处理一道题。不要代发或清空其他题。"
      }
    },
    "required": ["resolutions"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"resolutions":[{"question_ref":"Q3","outcome":"agent_decided","arrangement":"将蓑衣挂在门后"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "蓑衣位置已由你按委托安排为“将蓑衣挂在门后”。没有记作作者回答。仍待回答船家晚归的原因。其余进度保留，无需重新发题或等答。",
      "resolved": ["Q3"],
      "remaining": ["Q4"],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 14.3.4 只讨论眼前的手改稿

作者说“先把这道确认收起来，咱们只聊聊我刚改的结尾为什么太直白”。应用已核同一题、同一手改版和允许的讨论范围。后续只回应，不改、不采用、不舍弃。

**当次完整声明**

```json
{
  "name": "resolve_author_question",
  "description": "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。\n先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。\n一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。\n作者要你改这份稿，就沿所指版本修订，不先关题。作者已明确采用或舍弃时按实际授权办理，不用本工具。只想先查证、要保留确认或另谈无关事情时，保留原题。\n只有作者要结束这道确认、只讨论这份稿时才用 discuss_only。接下来只能查阅和回应，不能交修订稿。\n作者明确撤销这次确认并给出替代委托时，用 withdraw_confirmation 说明原因。原稿保留，等下一次实际提供的能力再办新委托。\n沿作者发送时所指的手改版处理。后来的编辑和别的稿件不在这次范围内。\n先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。",
  "input_schema": {
    "type": "object",
    "properties": {
      "resolutions": {
        "type": "array",
        "minItems": 1,
        "maxItems": 1,
        "uniqueItems": true,
        "items": {
          "type": "object",
          "properties": {
            "question_ref": {
              "type": "string",
              "enum": ["Q5"],
              "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q5\",\"label\":\"是否采用《归灯》第二稿？（当前单稿，含作者已提交的手改）\"}]"
            },
            "outcome": {
              "type": "string",
              "enum": ["discuss_only","withdraw_confirmation"],
              "description": "discuss_only 结束本次确认，只读讨论原稿。withdraw_confirmation 撤去已被新委托明确取代的确认，填写 reason。"
            },
            "reason": {"type":"string","minLength":1,"description":"说明作者撤去了哪次确认、改要你做什么。不要代拟答案。"}
          },
          "required": ["question_ref","outcome"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"outcome":{"enum":["discuss_only"]}},"not":{"anyOf":[{"required":["reason"]}]}},
            {"properties":{"outcome":{"enum":["withdraw_confirmation"]}},"required":["reason"]}
          ]
        },
        "description": "只处理本次消息改变的这道题。没有变化就不调用。"
      }
    },
    "required": ["resolutions"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"resolutions":[{"question_ref":"Q5","outcome":"discuss_only"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "已结束《归灯》第二稿的本次确认。原稿和手改保留，未采用或舍弃。接下来只能查阅和回应。",
      "resolved": ["Q5"],
      "remaining": [],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q5"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 14.3.5 附有稿件的普通题

作者在主对话说“先打磨第一稿，第二稿也留着”。本例只允许选择打磨方向，作者尚未作出入书决定。当前实现尚不对这种附稿普通题开放此处理。

**当次完整声明**

```json
{
  "name": "resolve_author_question",
  "description": "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。\n先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。\n一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。\n作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。\n作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。\n所附稿件只供讨论。作者选哪稿继续打磨，只回答这次创作问题，不表示正式采用。\n先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。",
  "input_schema": {
    "type": "object",
    "properties": {
      "resolutions": {
        "type": "array",
        "minItems": 1,
        "maxItems": 1,
        "uniqueItems": true,
        "items": {
          "type": "object",
          "properties": {
            "question_ref": {
              "type": "string",
              "enum": ["Q6"],
              "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q6\",\"label\":\"先按哪一版继续打磨？（已展示，附《归灯》第一稿和第二稿，仅讨论）\"}]"
            },
            "outcome": {
              "type": "string",
              "enum": ["answered","obsolete"],
              "description": "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。"
            },
            "reason": {"type":"string","minLength":1,"description":"说明这道题的哪个前提已经改变。不要代拟答案。"}
          },
          "required": ["question_ref","outcome"],
          "additionalProperties": false,
          "oneOf": [
            {"properties":{"outcome":{"enum":["answered"]}},"not":{"anyOf":[{"required":["reason"]}]}},
            {"properties":{"outcome":{"enum":["obsolete"]}},"required":["reason"]}
          ]
        },
        "description": "只处理本次消息改变的这道题。没有变化就不调用。"
      }
    },
    "required": ["resolutions"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"resolutions":[{"question_ref":"Q6","outcome":"answered"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "先打磨哪稿已关联本次作者原话，不再等答。本组已无待答题。请核对原委托还有哪些工作。",
      "resolved": ["Q6"],
      "remaining": [],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q6"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 14.3.6 明确撤去旧确认，接回替代委托

作者说“撤掉现在这道入书确认，原稿留着，改为先帮我整理父子两次对话”。先只办原题变化。等应用按作者真实原话重新提供能力后再办理新委托。

声明形状见 14.3.4。

**模型调用**

```json
{"resolutions":[{"question_ref":"Q5","outcome":"withdraw_confirmation","reason":"作者撤回本次入书确认，改要先整理父子的两次对话。"}]}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "已撤去《归灯》第二稿的本次确认。原稿保留，未采用或舍弃。新委托尚未办理，请按本次原话和下一次提供的能力继续。",
      "resolved": ["Q5"],
      "remaining": [],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q5"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 14.3.7 一次答多题，仍保留后题

作者说“女儿在家，但她背对着门，没见到红印。船家是等潮退才回来”。只关联三个已有明确答复的问题。蓑衣位置未决定。应用保留同一条完整原话。

声明形状见 14.3.2。

**模型调用**

```json
{
  "resolutions": [
    {"question_ref":"Q1","outcome":"answered"},
    {"question_ref":"Q2","outcome":"answered"},
    {"question_ref":"Q4","outcome":"answered"}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "女儿是否在家已关联本次作者原话，不再等答。是否看见红印已关联本次作者原话，不再等答。船家晚归的原因已关联本次作者原话，不再等答。仍待回答蓑衣位置。其余进度保留，无需重新发题或等答。",
      "resolved": ["Q1","Q2","Q4"],
      "remaining": ["Q3"],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"},{"ref":"Q2"},{"ref":"Q4"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 14.3.8 只修正影响说明

作者说“女儿那晚不在家，天亮才回”。此例小屋有院子，原来两个位置都仍成立。只修门后选项对女儿当晚观察的错误预设。

声明形状见 14.3.2。

**模型调用**

```json
{
  "resolutions": [
    {"question_ref":"Q1","outcome":"answered"},
    {"question_ref":"Q2","outcome":"obsolete","reason":"女儿当晚不在家，在家时是否看见红印的前提已消失"},
    {"question_ref":"Q3","option_changes":[{"option_ref":"P1","effect":"船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"}]}
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "女儿是否在家已关联本次作者原话，不再等答。是否看见红印因女儿当晚不在家已结束。没有生成作者答案。已修正蓑衣位置中挂在门后的影响说明。原答案保留，仍等作者选择。仍待回答蓑衣位置、船家晚归的原因。其余进度保留，无需重新发题或等答。",
      "resolved": ["Q1","Q2"],
      "remaining": ["Q3","Q4"],
      "option_changes": [{"question_ref":"Q3","option_ref":"P1","effect":"船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"}],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q1"},{"ref":"Q2"},{"ref":"Q3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 14.3.9 只替换失效答案

作者只补充“小屋没有院子”。女儿是否在家没有答案。作者仍要两个有效位置亲选，未展示的蓑衣题更换失效选项，其他问题仍在。

声明形状见 14.3.2。

**模型调用**

```json
{
  "resolutions": [
    {
      "question_ref": "Q3",
      "option_changes": [{"option_ref":"P2","replace_with":{"answer":"挂在屋内靠窗的墙上。","effect":"蓑衣可能沾湿窗边那捆干柴。"}}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "已替换蓑衣位置中失效的挂在院子里的屋檐下。新选项为挂在屋内靠窗的墙上，仍等作者选择。仍待回答女儿是否在家、是否看见红印、蓑衣位置、船家晚归的原因。其余进度保留，无需重新发题或等答。",
      "resolved": [],
      "remaining": ["Q1","Q2","Q3","Q4"],
      "option_changes": [
        {
          "question_ref": "Q3",
          "option_ref": "P2",
          "replace_with": {"answer":"挂在屋内靠窗的墙上。","effect":"蓑衣可能沾湿窗边那捆干柴。"},
          "new_option_ref": "P3"
        }
      ],
      "production_write_performed": false
    },
    "source_refs": [{"ref":"Q3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

#### 14.3.10 发出请求后原题已展示

请求形成时尚未展示，作者随后已看到原选项。应用无法再原位修改，若仍须亲选两项，用 23A 完整换题。

声明形状见 14.3.2。

**模型调用**

```json
{
  "resolutions": [
    {
      "question_ref": "Q3",
      "option_changes": [{"option_ref":"P2","replace_with":{"answer":"挂在屋内靠窗的墙上。","effect":"蓑衣可能沾湿窗边那捆干柴。"}}]
    }
  ]
}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "resolve_author_question",
      "summary": "蓑衣位置已展示，选项未改变。若仍须作者重选，请沿原题完整换题。本次所列变化均未生效。原选项已展示。请重新核对仍需处理的题。",
      "error_code": "question_changed",
      "errors": [{"path":["resolutions",0,"option_changes"],"reason":"原选项已展示"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "蓑衣位置已展示，选项未改变。若仍须作者重选，请沿原题完整换题。本次所列变化均未生效。原选项已展示。请重新核对仍需处理的题。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 14.3.11 同一题出现两个冲突结果

同一道题不能同时记已答和前提消失。各项单独看都可通过形状，应用按题核重并保留整批进度。

声明形状见 14.3.2。

**模型调用**

```json
{
  "resolutions": [
    {"question_ref":"Q2","outcome":"answered"},
    {"question_ref":"Q2","outcome":"obsolete","reason":"女儿当晚不在家，在家时是否看见红印的前提已消失"}
  ]
}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "resolve_author_question",
      "summary": "是否看见红印重复或处理方式冲突。本次未执行，同一题只列一次，修正选项放在该题内。",
      "error_code": "invalid_question_resolution",
      "errors": [{"path":["resolutions",1,"question_ref"],"reason":"Q2 重复"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "是否看见红印重复或处理方式冲突。本次未执行，同一题只列一次，修正选项放在该题内。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 14.3.12 旧确认已被同稿新版本接替

调用到达时原题已经被新版本确认接替。不可把旧讨论请求换绑新题。

声明形状见 14.3.4。

**模型调用**

```json
{"resolutions":[{"question_ref":"Q5","outcome":"discuss_only"}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "resolve_author_question",
      "summary": "当前确认与作者发送时所指稿件或手改不符。请先核实原件，未结束确认。",
      "error_code": "question_changed",
      "errors": [{"path":["resolutions",0,"question_ref"],"reason":"已换版"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "当前确认与作者发送时所指稿件或手改不符。请先核实原件，未结束确认。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 14.3.13 错误地把普通题操作用于正式确认

没有正式题的 answered 入口。作者已明确决定时核对真实原话及正式处置路径。

声明形状见 14.3.4。

**模型调用**

```json
{"resolutions":[{"question_ref":"Q5","outcome":"answered"}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "resolve_author_question",
      "summary": "本次调用未执行。正式确认不能填 answered。请按这道题本次提供的选项修正。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["resolutions",0,"outcome"],"reason":"当前确认未提供 answered"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次调用未执行。正式确认不能填 answered。请按这道题本次提供的选项修正。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 14.3.14 作者仍要亲选时试图代定

此例的助手代定资格已经按已知范围排除。若只有自然语言要求亲选，则由主创理解，不能假设应用识别了文意。

声明形状见 14.3.2。

**模型调用**

```json
{"resolutions":[{"question_ref":"Q3","outcome":"agent_decided","arrangement":"将蓑衣挂在门后"}]}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "resolve_author_question",
      "summary": "蓑衣位置仍需作者亲选，不能由你代定。保留原题。",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["resolutions",0,"outcome"],"reason":"未提供 agent_decided"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "蓑衣位置仍需作者亲选，不能由你代定。保留原题。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

### 14.4 不应调用 24 的对照

| 场景 | 应该保留什么 |
|---|---|
| 原题问是否上船，作者说“船上风很大”，仍没说上不上船 | 原问题、原等待和作者想要的氛围。不主动生成“没上船”的答案 |
| 作者希望亲选，看到两处位置以后才说没有院子 | 已展示选项不静默修改。按 23A 完整换题，原未发文字留在原题，失败保留原进度 |
| 已暂存“院里”，又在主对话说“我改主意了，挂门后” | 应用保留两次输入的先后，暂存提交前不交模型处理，实际提交后再连同主输入交还主创一次 |
| 作者只想先查证，或指出本稿问题并要求修订 | 保留真实底稿与手改，读原件、核前文或直接按授权改稿。主创不先调用 discuss_only 进入只读 |
| 眼前确认已点选、明确暂缓、撤下或改期 | 题内动作和 22A–22C 沿真实效果收尾，不重复关题。作者一句明确的处置决定沿 27 或读回已办理结果 |
| 第一次消息没有收到办理回执，重开后当前题号已变化 | 沿原对话和实际进度找回已办结果，核当前资格，不把原操作投给新题。结果待核时不能宣称已办或自动重做 |

实际接续原文见[§21.10.3](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolution-feedback)。后续按 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#resolve-question-review) 验证真实桌面、模型请求、问答效果与后文创作。

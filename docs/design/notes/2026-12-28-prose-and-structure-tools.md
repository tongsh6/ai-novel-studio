# 第五组创作与修订工具的能力边界

> 2026-12-28 第五组方案 C 已确认。[第四组已定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary)。[原六项职责定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#prose-tool-scope)。[17 号具体指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)整体定稿。[04、05 题名要求](#title-timing)按方案 C 定稿。[18A 末尾续写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose)整体定稿。[18B 局部修订](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose)整体定稿。[18C 整体重写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose)整体定稿。[18D 只调分段](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose)整体定稿。[19 独立目录提案](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure)整体定稿。2026-12-29 增列[自检结果提交](2026-12-29-pre-delivery-self-review.md#review-options)，第五组共七项，新增工具[具体指令、选项和反馈](2026-12-29-pre-delivery-self-review.md#review-instructions)整体定稿。[交前自检与五项工具的衔接](2026-12-29-pre-delivery-self-review.md#review-delivery)按方案 C 定稿。[17 号接入自检的调整稿](#write-new-prose-handoff)整体定稿。[18A 调整稿](#append-prose-handoff)整体定稿。[18B 调整稿](#revise-prose-handoff)整体定稿。[18C 调整稿](#rewrite-prose-handoff)整体定稿。[18D 调整稿](#format-prose-handoff)于 2026-12-30 整体定稿。[首次交稿前整体自修](#new-prose-rewrite)权限范围按方案 C 已确认，两项工具的指令调整稿于 2026-12-30 整体定稿。未变更生产代码、作者权限或排期。任务见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#prose-tool-review)，实际证据见 [B92 §26.5](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#prose-tool-100)。

[已有设计](#existing-prose-design) · [实现](#prose-baseline) · [实证](#prose-cases) · [六项分工](#prose-boundaries) · [容易错选的委托](#prose-routing) · [差额及方案](#prose-options) · [17 号声明及回执示例](#new-prose-examples) · [起稿前的章位核定（已确认）](#prewriting-position) · [位置与题名的衔接](#title-timing) · [18A 声明与回执](#append-prose-examples) · [18B 局部修订声明与回执](#revise-prose-examples) · [18C 整体重写声明与回执](#rewrite-prose-examples) · [18D 只调分段声明与回执](#format-prose-examples) · [19 独立目录提案及回执](#structure-tool-examples) · [交前自检适配](#write-new-prose-handoff) · [五项交付复核](2026-12-29-pre-delivery-self-review.md#handoff-audit) · [17 新稿交前整体自修](#new-prose-rewrite)

**方案 C 已定。** 保留独立起稿和独立目录提案。把沿稿工作按能改变的范围分成只接着写、指定范围修订、整体重写、只调分段。以上为原六项职责。新增的第七项由同一主创提交当前待交章稿的自检判断及依据，不能改稿或发起交付。应用按可核的目标与权限只提供本次可做的操作。内部试写、沿底稿、版本、取材、交付与恢复共用原机制。作者不必知道工具名称。

<a id="existing-prose-design"></a>

## 1. 已有设计的承诺与未决部分

按[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)和[持续协作](../00-vision-and-engineering-roadmap.md#iterative-authoring)，作者说“接着写”，主创应当能看见上一场留下了什么、整本书想走到哪里、还有哪些值得发展的人物和选择。作者读后只改一处，也应能保住已经写好的东西。操作要能照顾这两种需求。

| 已有设计 | 对第五组的约束 |
|---|---|
| [VS-00M §15](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)与[原 17–19](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1232-L1240) | 已认可按创作意图与操作后果分开独立起稿和沿稿工作。原案 17 写新正文，18 汇集追加、局部改写、整体重写、排版与合资格的拟建章名，19 处理独立目录调整。已按方案 C 拆分 18 的四项职责 |
| [写作位置与多场章节](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1047-L1055) | 05 定位可按需使用，04 是可选的章工作设计。普通起稿不要求先建位置、先编大纲或先登记资料。读其他章取材不改变拟写目标。文学场景与存储场分别对待，整章重写保留真实场和空位 |
| [同一稿修订与交付](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revision-delivery) | 作者已要求合资格的拟建章名与正文能在同一份稿同时改好。沿指定版本和作者手改继续，保留仍有效的修改，说明真实变化与未办项。允许明确要求的不同写法，不自动合稿。独立 Hook 01 已移出 |
| [内部试写、交付和补正](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L939-L945)及[实际供给](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L973-L990) | 内部准备仅限合法范围。试写原件可以在允许时继续改或原样交付，不能当成已交稿。明确交稿方式，交付、提问、授权和正式写入分开。只错在交付方式、位置或取材时，具备补正条件则保留已收到的正文 |
| [指定旧稿和手改](../contracts/VS-04-adoption-boundary-contract-pack.md#L236-L244)与[章名资格](../contracts/VS-04-adoption-boundary-contract-pack.md#L142) | 作者可选择较早稿件，沿它按现在的取舍继续。未入书稿不具备正式章身份。原稿、手改和其他分支保留。只在该正文提案确实拟建本章时才可随稿改其章名 |
| [目录试拟、交付与表达](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L963-L967) | 已定方向为主创表达一次目录意图，应用解析父级、位置、对象及挂接。可以内部试拟后沿用，或直接交目录方案。不能把内部目录草案当作正式写章资格。拆并正文另核范围，见 [VS-00J](../contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#L197) |
| [第四组 15、16 定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary) | 当前方向、适用约束与时间前提由应用按目标提供，主创主动求证和取舍。历史来源在 25 和相应原件回查。作品时间维护、文学分析及事后影响判断不用塞入正文写入参数 |

<a id="prose-baseline"></a>

## 2. 当前实现，基线 `e24314b7`

主创目前从 [Application](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L201-L206) 取得 `propose_prose` 与 `propose_structure`。现有 [SessionHistory](../../../apps/novel_application/lib/novel_application/session_history.ex#L159-L210) 会按当前目标、已读材料和可用目录依据进一步组装。不能把旧稿中的 17、18 名称当成已上线。

| 实际入口与形状 | 已有能力 | 现有限制 |
|---|---|---|
| [`create`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L280-L297) | 开篇、明确章序、接在章后、插章、开卷、空卷、空章、未写场、已有空章位及合格预留位置。应用可以随稿准备必要结构 | 位置和取材依据不同。空章与空位不能混用。不同条件下提供的目标类型不同。不能由具备新建资格推断本次应该另写 |
| [正式正文的四种操作](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L685-L802) | `append` 看章末，`replace_segments` 核所改范围，`replace_scope` 核全版，`format_only` 核完整正文和实际换行边界 | 章末追加不等于下一章。多场整章替换按[已有场逐一提交](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L89-L125)，不合并场次。分段不可换字 |
| [未采用稿的三种操作](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L386-L472) | `revise_candidate_segments` 可多处改，`replace_candidate` 可完整改写合资格的稿，`retitle_candidate` 可只改其拟建新章名。应用保留真实前稿和取材 | [输入分支](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L35)分别收题名或正文，不能在同一操作里兼收。未采用稿没有与正式章 `append` 完全相同的专用追加分支。只有变更清单或排版预览的交付不能冒充完整稿 |
| [已绑定选区](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L25-L63)及[文本操作](../../../apps/novel_domain/lib/novel_domain/prose_document.ex#L73-L86) | `replace_selection` 限在当前指定的交付稿选区。普通局部项区分 `replace_text` 与 `replace_range`，保护文字与换行 | 选区并非全稿权限。删一处文字、改变分段和调整真实场归属有不同后果 |
| [内部准备与复用](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L65-L87) | 支持的分支可用 `purpose=draft` 内部试写。以 `reuse_draft` 回用原文或带修改项交付。[补正](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L264-L295)用 `correction_of` 恢复部分合格的原调用 | 内部稿限实际执行上下文。没有通用跨会话私稿库存。补正不重新解释作者意图，不能把已变化的目标或原文直接重放 |
| [`propose_structure/v4`](../../../apps/novel_application/lib/novel_application/structure_tool.ex#L10-L84) | [领域九项操作](../../../apps/novel_domain/lib/novel_domain/structure_proposal.ex#L67-L78)覆盖预留、挂接、创建并挂接、脱挂、移动位置、移动挂接、交换挂接、移除空位、改名。多步可组成一份提案 | 仍要主创填写 `operations`，区分位置与对象、父级和局部别名。尚未形成已定的普通一次新增表达和目录内部试拟复用。结构变化不能代替正文拆并 |

现有 [ProseInput](../../../apps/novel_application/lib/novel_application/prose_input.ex#L73-L102) 和[范围筛选](../../../apps/novel_application/lib/novel_application/prose_input.ex#L227-L269)已按本次读取收窄可用模式。真正薄弱的地方是“哪些模式可用”和“哪一版原件能用于这个操作”仍然可以脱节。[现有参数](../../../apps/novel_application/lib/novel_application/prose_input.ex#L319-L349)里的正式章标识、未入书稿引用及其版本分别填写，内部稿已有按实际选项提供的先例。执行层最终拒绝不合法对象是必要保护。

<a id="prose-cases"></a>

## 3. 用作品中的场景检验拆分

- **先找对稿。** [百章样本](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#prose-tool-100)中 14 次正式章操作都把当时尚未入书的拟建章当作正式章目标。第 100 章先沿前稿修订，换会话后又读了中间稿，但正式稿对应新建调用，未见正式的 `revision_of` 关系。要能沿实际选择的底稿工作，不能只看最后采用时是新建还是替换。是否本应继承该稿需要核作者委托和当次版本，不能伪造关系。
- **一次保住多项。** [第 37、44 章](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#revision-comparison-audit)要求换题并改文。只把改名独立成另一个工具，仍可能产生两份各改一半的稿。第 77 章的不同稿分别改了多处和一处，后来删除的对白曾重新出现。需要认准从哪一稿接，不自动拼接同章的不同改动。
- **把作者的选择写进场景。** [第 32 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4235-L4246)“回去接孩子”和“赶往无忧谷”共同影响人物行动。应用提供两处有据前提，主创可以写成分头行动。若作者已经认可分头走，只要求理顺天数和陆路，就沿该稿局部改，不能重写掉人物决定。第 89 章从对账改到实际出城，也要保留两人说开的情感变化，见[原记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4754-L4759)。不为此发明“推进主线”或“安排人物出场”按钮。
- **支持不需要大改的成功路径。** 保留[第 74 章只改一句](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4631)、[第 84 章正式局部替换](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#source-trace-100)和[多物理场限定实窗](../../../tasks/slices/B92-creative-capability-effectiveness-audit/chapter-use.md#L58-L61)。原有正确的局部、整体与结构保护不能为简化界面而丢失。

<a id="prose-boundaries"></a>

## 4. 已确认的六项分工

**先看允许改变什么，应用再核哪一版能做。** 17、18A–18D、19 的职责与具体指令均已定稿。表内权限指能提出什么稿件，正式入书或改目录另需授权和实际事务。

| 入口 | 主创只负责表达 | 应用必须保住 | 必要性与取舍 |
|---|---|---|---|
| 17 独立起稿 `write_new_prose` | 写新章、开卷首章、插入一章、给已有空章或未写场第一次写正文。明确位置、内容及必要题名 | 核准新位置或原空对象，按现有规则生成必要的目录动作。参考上一章不会追加到上一章。明确要求全新备选时保留另一份稿 | 必要。各种新位置共用“首次写这份正文”的效果，合并在一个入口。不得为绕开修订失败改走新建 |
| [18A 只在原稿末尾续写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose) `append_prose` | 在指定版本的末尾接着写，只给新增文字 | 核末页、版本和末尾位置，原有正文完整不动。正式章追加仍是给该章的追加提案。已有可编辑全文的未采用稿只产生该稿的派生版，不借此追加正式章 | 必要。与写下一章及改已有文字分开。未采用稿的直接续接为已定职责中的待补能力，须先证明能保留原稿目标及真实写入范围 |
| [18B 局部修订](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose) `revise_prose` | 对指定稿改一处或多处，含删、补、局部改写及合资格的拟建章名。作者圈选时仅替换选中内容 | 同一版组合，未授权范围原样保留。已有明确选区不要求重找位置，不开放额外改名或整篇覆盖。允许同一份拟建章稿只改题，或题文一次交齐 | 必要。保留原 18 名称，缩小为局部结果。多处变化合为一稿。润色、改视角、换对白按实际范围处理，不按文学手法拆工具 |
| [18C 整体重写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose) `rewrite_prose` | 明确重写指定整份稿件或完整正式章节。作者指定保留的选择、事实和好段落继续约束新稿 | 要求同版完整覆盖和整体改写许可。多场按各真实正文场交齐并保序。未采用的追加稿整体重写只涉及这份追加内容，不能升级为重写整章 | 必要。不能因局部操作报错而把权限扩大为整稿替换。只改某场或一段仍走局部 |
| [18D 只调分段](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose) `format_prose` | 只选允许变动的换行边界，正文一字不改 | 沿 B90 完整版本、边界位置、非换行字节、预览和正式重核。没有合格排版材料时不发这个入口。先保留现有正式章适用范围 | 只改分段的能力必须保留。按定稿将原操作作为有条件的独立前台入口，避免误传正文。保留现有领域操作和交付，不新增引擎、稿种或独立采纳。与[原单工具模式](../../../tasks/slices/B90-application-formatting-capability.md#L36)有差异，收益仍待实证 |
| [19 独立目录提案](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure) `propose_structure` | 作者明确要求单独保留空位、建立目录对象、移动、交换、改正式名称或解除挂接等。一次说明希望看到的目录变化 | 应用解析真实层级、位置、相邻目标、对象归属和相关版本，预览差异，保全正文。移除空位、移走挂接与删除作品内容严格区分 | 必要且按条件提供。九种底层操作继续由原领域承接。普通写新章的配套结构归 17。没有相应授权不能借目录调整改文或删除内容 |

**现有操作去向。** 下表按主创当下要做的动作对应。最终正式写入仍按原稿合法的业务效果核准，不能只按拟入书方式给工具归类。

| 现有操作 | 已定职责归属 | 分合理由 |
|---|---|---|
| `create` | 17 | 不同位置归同一起稿意图。由应用决定建立必要结构还是使用已有空对象 |
| `append` | 18A | 只收末尾新增文字，不能同时覆盖前文 |
| `replace_selection`、`replace_segments`、`revise_candidate_segments` | 18B | 共用局部改变的目的。已圈选时只给这一处的操作，其他场景按有效底稿及可改范围提供 |
| `retitle_candidate` | 只改题归 18B，改题并改正文随相应沿稿动作 | 只改拟建章名不重传正文，题文共同修改不产生两份互相竞争的稿 |
| `replace_scope`、`replace_candidate` | 18C | 都要取得所承诺整体的完整来源。正式章、单份待审稿和多场内容保留各自的成立条件 |
| `format_only` | 18D，条件开放 | 只提供可改换行边界，不接收改写文字。实现仍归现有排版与正文事务 |
| `reuse_draft`、`correction_of` | 原目标的稿件复用与原调用补正 | 不另设面向作者的内容类型。原样复用与沿稿修改分别按实际效果核资格，不要求为了重发而重写 |
| `propose_structure` | 19 | 保留独立目录结果，应用完成技术步骤。正式章名和目录顺序与未采用稿中的拟建章名分开 |

### 4.1 目前不另拆的能力

- **合资格的题文修改。** 只改拟建新章的章名由 18B 办理，保留正文和原取材。连同正文一起改时，题名是这份稿的可选字段，按实际正文变化选择 18A、18B 或 18C，仅在本稿确有该资格时提供。正式章名归 19。作者要求正式章名和正文必须一并生效时，需要真实支持整体授权与事务，不拆成两次独立生效后声称已完成。
- **润色、纠错、扩写、缩写、换视角、加强冲突、推进人物和伏笔。** 这些是创作意图。主创决定怎样写，由变化范围选择入口。不能因“重写这一句”就开放整章重写，也不能把只调整分段误当润色。
- **不同对象的同一创作动作。** 已入书正文、指定未采用稿或手改版、内部试稿各有读取资格和真实后果。前台复用动作，应用按本次选中的对象分别给出合法范围和结果。若换对象会改变授权，不允许靠替换同名参数偷换。没读到真实版本时先回到正确读口。按真实能力提供各对象的可用动作。
- **试写、交稿和补正。** 能内部试写的入口继续保留该用途。原样交出合格内部稿时在原业务入口直接选内部结果，不再贴正文。需要改动时沿具体稿按相应动作处理，保留内部原目标和合法交付后果。既有多场、选区、排版等限制继续有效。补正只修原失败调用允许修的部分，不借机改写内容、另交新稿或变更目标。已交付就不另增“发布”工具。
- **只读对照与多稿。** 由 25 取得指定版本、来源和实际差异，主创判断得失。作者指定以第一稿为底，吸收第三稿的结尾，就以第一稿为目标、第三稿为参考，交一份派生稿。保留两份原件和真实取材，不擅自合并。若作者实际要两个版本，分别交出可分辨的原件，不强行合并或去重。
- **独立业务继续归原口。** 01、03A–C、04 管规划、提案和可选工作设计。05–08 与第三组供定位和求证，第六组管取舍和问答，25 管原件，26 管明确的逐字登记，27 管正式处置。作者亲自校改仍沿 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md)。逐章批量交稿与恢复沿 [B52](../../../tasks/slices/B52-longrun-batch-draft.md#逐章交稿与恢复)，不新增一次性写完整部书的万能入口。

<a id="prose-routing"></a>

### 4.2 容易错选的委托

| 作者怎么说 | 应当看到的结果 | 防止误用的办法 |
|---|---|---|
| “第九章结束了，接着写第十章” | 17 新章。已有空章时写在原位置。若第十章已有作者所指的未采用稿，先核是沿稿还是另试 | 第九章只供取材和相邻位置参考。已有正文的第十章不能按空章处理。不能因目录没有第十章就忘了已有交付 |
| “就接在这段结尾后，不动前面” | 章末或指定稿末用 18A。若指定的是章中某一处插入，则为 18B | 应用确保追加前正文不被覆盖。章中插入须有可核的相邻位置，不能改走章末追加 |
| “把上一句改掉，再接两段，其他别动” | 同一稿由 18B 同时处理已授权的局部与末尾增加，须同时具备所改处和末尾的资格 | 单纯末尾添加归 18A。混合委托的组合能力待验证，不能擅自扩大成整体重写。能力不够时保留已办项和未办项 |
| “这段换成她的视角”和“这一章从头改成她的视角” | 前者 18B，后者具备全版依据时 18C | 修改动词相同，取决于作者授权的边界。只有选区权限时不能拿读全章当作扩权 |
| “只分段，标点也别动” | 18D，保留所有非换行内容 | 没有排版边界时沿 07 获取当前可用材料。不能改用整章重写绕过保真限制 |
| “刚才那稿改个章名，顺手删掉旧对白” | 拟建章名可改时由 18B 交一份稿。若是正式章改名和正文两项，要分别说明各自的原件及真实效果 | 不因标题是独立字段就给作者两份互相缺改动的稿。目录改名不得混进普通正文修改 |
| “第六章挪到第三章前，再把其中一幕分出去” | 19 可以处理合资格的目录位置。正文拆分涉及文字、身份和前后来源，另核实际支持范围 | 目录移动不等于正文拆并，不能假称已经拆章。要求一起生效时未具备整体能力不先执行一半 |
| “只讨论要不要留这一幕”或“把这个原稿采纳” | 前者直接讨论，后者由授权和实际处置办理。只换写作方向不自动重写前文 | 不把讨论变为交稿，不为采纳原件再做一份内容相同的稿。结果不明先核原回执 |

<a id="prose-options"></a>

## 5. 需要补齐什么

| 差额 | 建议从哪里解决 | 以什么结果判断 |
|---|---|---|
| **当次可用操作与确切目标没有配在一起** | Application 按已读对象、作者选稿或选区、当前版本、覆盖及权限给出每项操作能选的目标。沿[原样复用引用](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L521-L525)恢复内部身份、版本和位置。可辨信息含章位、题名、稿件状态、手改与可改范围。正式章引用、拟建身份、稿件引用、取材引用不能互代 | 第 10、57、100 章的拟建章即使编号在历史里可见，也不能当成可改的正式章。已核定的目标不用重配编号和哈希。缺底稿时给 25 或 07 的真实读取路径。多个可能目标不猜最新 |
| **同一稿的多项修改容易分散或回退** | 在同一明确版本上一次交齐合资格的变化，应用保留范围外内容、原稿、手改、当前取舍及未改字段。后续沿已经选中的版本继续。支持项是否可组合按真实业务结果判断 | 第 37、44 章标题和正文同时正确。第 77 章删除项未复活。先展示两版供比较与只交一份改好的稿均能满足 |
| **局部修改只有改动清单时，如何沿它再改** | 区分已交的局部修改、对应原章和实际合成结果。只有能按同版底稿准确还原、展示并保护范围时，才提供继续修订。不能只给变更片段却把它当成全文。保留无须重写全文的原委托 | 作者指出漏改处后不用重新解释全部修改，实际执行的目标、范围和保留文字均可复核。新版本已变时先核原件和当前差异 |
| **正文已收到，附加字段或操作被拒** | 复用现有补正和内部稿，区分错误对象、缺页、重叠范围、未改动、取材失效和交付选项。局部项指明具体出错位置及可行路径。只在能保持原意、范围和完整正文时复用。目标不明不能从修订退回新建 | 既不让作者替系统找编号，也不让主创因改名或取材失败重复写整章。已交稿未成题、仍待授权、已提交等效果可查，断线后不盲重交 |
| **“改好了”与实际结果不一致** | 应用按真实原件提供变更位置、前后差异、题名变化、未发生变化的操作及回读入口，主创核作者真正要求的文字和情节是否落实。不能只凭工具成功、命中词或修改项数宣称完成 | 第 66、77 章对照原要求、实际文字和终答。内容不变不能报已改好。只核局部时不声称全章已查。只要看稿时不强制附报告或反复提问 |
| **新章与改稿都要接住全书** | 沿 G1、已有工作设计、作者取舍、人物与时间资料取有效依据，区分历史参考和现在约束。作者明确改向后允许沿旧稿写新选择。遗漏前提先查读口和后继请求 | 既保留作者认可的段落，又能让人物选择产生新后果。查证原章不改变写作目标。无需强制先交规划、填人物表、每章打分或固定出场 |
| **结构提案对模型仍偏技术化** | 按[既定一次新增表达](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L963-L967)收敛父级、槽位和挂接操作，补结构试拟与真实复用。正式作品的批量改稿、跨章拆并及结构与正文必须共同生效的请求另核事务、回读、未办结果和授权 | 插章或填空不要求预先创建空壳。只调序保留实际正文。不能把可单独提交多项当成整组原子生效，也不把独立结构操作并入每次正文生成 |

未指定章位的独立片段另需分清两件事。只想讨论一句写法、看一小段示范可以在对话内完成。若作者要保留可反复修改、暂不归章的独立原稿，核[历史无章首稿意图](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L132)在现行交付下的实际承接。当前创建有位置要求，不能偷建正式空章或把内部草稿冒充长久交付。先留在 17 的目标资格问题中核实，不据旧接口直接恢复历史运行机制。

### 5.1 三种方案用同一标准比较

| 路径 | 作者只要原稿往后写 | 只改标题与两处正文 | 整体重写或只排版 | 代价 |
|---|---|---|---|---|
| A．原 17、18、19 三项，18 内按目标裁剪 | 仍在同一入口选择追加或修改 | 能增加题文组合 | 同一入口仍要区分局部、全稿与排版授权 | 名称最少，改动较小。若目标只有一种合法用途很合适，多个操作都合法时仍要判断改变范围 |
| B．18 按底稿来源拆分，正式正文、未采用稿和内部稿各自一个入口 | 容易分清稿件身份 | 对未采用稿可组合 | 同一正式章仍同时面对追加、局部、全章和排版 | 能暴露权限差异，但把当前材料状态的判断更多交给主创。同样改一句话会因稿件阶段改变而换工具 |
| **C．17、18A–18D、19 按创作结果分六项（已确认）** | 只增不改，独立入口 | 同一稿的变化合并，原件由应用绑定 | 高影响覆盖和纯分段分别提供，不能混填 | 模型按作者要的结果选操作。名字增加，仍须解决真实目标、读取范围、同稿组合和操作重叠问题 |

**对 C 的反证。** 如果正式章、未采用稿、内部稿都已经只剩一个允许动作，A 同样能把操作收得很窄。B 对错用拟建章号的防护也很直接。仅仅增加工具名不会解决无效段落、漏改、旧取材或文学判断失误。C 的理由是同一已读正式章可以同时有几种不同的合法后果，且“只追加”“仅改选区”“整章替换”“不动一个字”被误选的代价不同。分开后仍应在同一篇稿上完成合资格的组合要求。若纯排版单列没有独立收益，再沿 B90 比较只在具备边界时提供原模式，不扩大改字权限。不能用少一次拒绝代替作者读到正确版本。

### 5.2 任务与决定范围

第一步建议沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#prose-tool-review)先核指定原件和题文同稿，以 [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#prose-tool-100) 对照实际交付与作者返工。上游方向供给继续由 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint)承接。用作者自然委托核同一场景下的真实声明、主创选择、应用回执、阅读器、手改、正式结果和跨会话取用，保持原有稳定标识和授权保护。不强制每次读全书、先做工作设计、走独立 Hook 或生成多份原稿。

**本次决定范围。** 作者已确认方案 C 的六项分工、写前章位核定及 17 号工具的说明、动态分支、参数和反馈。04、05 题名要求按 §8 定稿。18A 见[续写指令定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose)。[18B 局部修订](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose)整体定稿，[18C 整体重写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose)整体定稿，[18D 只调分段](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose)整体定稿，[19 的详细声明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure)整体定稿。旧界面或旧稿中的模式名称保留为源码与证据对照，不能向同一请求同时提供同效的新旧两套入口。

<a id="new-prose-examples"></a>

## 6. 17 号独立起稿 · 七个请求的声明与反馈示例（按定稿示意，非当前实发）

对应 [VS-00M §20.1](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) 的[参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#new-prose-parameters)、[动态分支](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#new-prose-options)和[反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#new-prose-feedback)。本节保留交付衔接定稿前的样例。待检与最终交付如何拆分见[17 号接入自检的定稿](#write-new-prose-handoff)。本节仅展示语义声明 `name`、`description`、`input_schema`，由现有协议层映射。示例均为虚构。每次只发送符合本次实际范围的声明。不能用例中请求间的选项变化推断现有运行时会自动切换。下例中的短引用均是示意值，实际值由应用给出，不能照抄。展示用的标签和标题不发送。

**意图由主创判断。** 相同目录和相同声明可以服务“写第六章”“只给第五章加结尾”“先聊聊第六章”。应用不凭这些话选章或限定可用参数。作者只要先看一稿时，主创选直接交付供阅读。下列第 1、3、7 例分别展示位置可选、新章位置已选、已选且沿用已有章名。在普通只交稿、未附加其他选项的情况下，分别需要六、五、四个字段。第 3 例另演示选用设计并随稿确认，实际填写数相应增加。

### 6.1 普通顺写，主创随稿选择第六章并拟名

“接着第五章写第六章，先写出来给我看看。”应用已核实卷末可以建第六章。没有已选目标，也没有指定章名。当前只给一个新章选项，主创仍须决定是否选择。无需先调 04 或 05。正文从简展示输入。

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n要给作者看就直接交稿。只有自己还要推敲时才内部试写。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target": {"type":"integer","enum":[6],"description":"只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":6,\"label\":\"第一卷《渡口》· 第五章《夜航》之后新建全书第六章，需拟章名\"}]"},
      "chapter_title": {"type":"string","minLength":1,"description":"填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"},
      "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"},
      "purpose": {"type":"string","enum":["deliver","draft"],"description":"deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先写一版给我看”用 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["target","chapter_title","body","used_materials","purpose"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**一次调用的参数**

```json
{
  "target": 6,
  "chapter_title": "最后一班船",
  "body": "她把两张船票都塞进弟弟手里。\n“姐，你呢？”\n她替他拢好衣领，往跳板下退了一步。",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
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
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D1",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O1",
  "budget_after": null
}
```

### 6.2 空书开篇，直接交一稿

确定为空书，起笔位置尚未选择。作者委托代拟卷名和章名，没有采用已有材料。只允许交给作者阅读。

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target": {"type":"string","enum":["opening"],"description":"只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":\"opening\",\"label\":\"空书开篇，新建首卷和首章，需拟卷名、章名\"}]"},
      "volume_title": {"type":"string","minLength":1,"description":"填写这次新建卷的卷名。作者指定时照用，未指定时自行拟名。"},
      "chapter_title": {"type":"string","minLength":1,"description":"填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"},
      "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可选材料。独立创作填 []。要依据已有内容写时，先取得可用原件。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["target","volume_title","chapter_title","body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**一次调用的参数**

```json
{
  "target": "opening",
  "volume_title": "渡口",
  "chapter_title": "来信",
  "body": "父亲失踪的第七年，渡口收到一封写给他的信。收信人一栏，用的是我的笔迹。",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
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
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D2",
      "position": "拟建首卷《渡口》第一章《来信》",
      "production_write_performed": false,
      "summary": "拟建首卷《渡口》第一章《来信》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O2",
  "budget_after": null
}
```

### 6.3 章设计已选定位置，随稿调整暂名并请求确认

04 已核实在第五章之后拟建第六章。W1 中曾暂拟《渡船》，作者未要求保留此名。主创结合成稿改拟《最后一班船》。这一次作者还要当场决定是否入书，答后仍有工作。M1、M2 是本稿另行实际采用的材料。

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第一卷《渡口》· 第五章《夜航》之后新建全书第六章\",\"title_hint\":\"暂名《渡船》，可调整\"}\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n要给作者看就直接交稿。只有自己还要推敲时才内部试写。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "chapter_title": {"type":"string","minLength":1,"description":"填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"},
      "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"},
      "working_design_ref": {"type":"string","enum":["W1"],"description":"只选本次实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）[{\"ref\":\"W1\",\"label\":\"本次第六章工作设计 · 让船票替她作决定\"}]"},
      "purpose": {"type":"string","enum":["deliver","draft"],"description":"deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先写一版给我看”用 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["chapter_title","body","used_materials","purpose"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**一次调用的参数**

```json
{
  "chapter_title": "最后一班船",
  "body": "“拿着，别掉了。”\n弟弟低头一数，掌心里躺着两张票。等他抬起头，姐姐已经解了缆。",
  "used_materials": [
    "M1",
    "M2"
  ],
  "working_design_ref": "W1",
  "purpose": "deliver",
  "request_confirmation": true,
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
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D3",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "working_design_ref": "W1",
      "confirmation": "registered",
      "question_ref": "Q3",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O3",
  "budget_after": null
}
```

### 6.4 已有空章与章内空场，内部试写

已经有两个经原件核实的可写位置。这次委托允许主创选择其中一处，先自己推敲再交稿。此处展示仅可试写的分支，不能重命名或改写其他已有正文。

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n只填所选空章或空场，沿用原名，保留其他正文。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target": {"type":"string","enum":["T2","T3"],"description":"只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":\"T2\",\"label\":\"第一卷第六章《最后一班船》· 已有空章\"},{\"value\":\"T3\",\"label\":\"第一卷第七章《靠岸》· 第二场尚无正文，保留其他场\"}]"},
      "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"}]"},
      "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试写，填 draft。尚未交给作者。"}
    },
    "required": ["target","body","used_materials","purpose"],
    "additionalProperties": false
  }
}
```

**一次调用的参数**

```json
{
  "target": "T2",
  "body": "末班船靠岸的时候，弟弟把她留给自己的那张票撕成了两半。",
  "used_materials": [
    "M1"
  ],
  "purpose": "draft"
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
      "material_kind": "internal_prose",
      "draft_ref": "I1",
      "position": "第一卷第六章《最后一班船》",
      "summary": "第一卷第六章《最后一班船》已内部试写，尚未交稿、发题或入书。用 draft_ref 读回或原样交稿。"
    },
    "source_refs": [],
    "versions": {
      "I1": "v1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I1",
  "budget_after": null
}
```

### 6.5 上次试写不用改，直接交给作者

在上例同一运行和委托内，主创决定把成功的内部稿 I1 原样交给作者。应用仍能复原原件，按本次分支只提供原样交稿。没有新增取材。

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "本次只可原样交付已列出的内部新稿。按原位置、原题和原文办理，不重传正文。核对交付原件和确认状态。未有正式写入回执，不能说已入书。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "draft_ref": {"type":"string","enum":["I1"],"description":"选本次已成功试写的新稿，按原位置和内容原样交稿，不重传正文。要改内容先沿这版修改。本次可用内部稿（数据）[{\"ref\":\"I1\",\"label\":\"第一卷第六章《最后一班船》· 内部稿第一版\"}]"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["draft_ref","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**一次调用的参数**

```json
{
  "draft_ref": "I1",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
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
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D4",
      "position": "第一卷第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O4",
  "budget_after": null
}
```

### 6.6 交付选择漏填，原样补正

另一次调用已经收到了完整正文，指定交付，但漏填是否随稿确认。应用已核实原位置与材料均未改变，且本次只能供阅读。下列失败回执给出 C1 后，才有该项专用声明。

**原调用的失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "invalid_tool_arguments",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": [
            "request_confirmation"
          ],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "invalid_tool_arguments",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
  "retryable": null,
  "observation_ref": "C1",
  "budget_after": null
}
```

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "本次只补正尚未交付的原调用，按回执列明的字段修正。不换目标，不重传正文。按回执核对是否已试写、已交稿或已发题。交稿不等于入书。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补该回执列明的字段。不要重传正文或换位置。本次可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第六章《最后一班船》· 只补 request_confirmation\"}]"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["correction_of","request_confirmation"],
    "additionalProperties": false
  }
}
```

**一次调用的参数**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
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
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D5",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O5",
  "budget_after": null
}
```

### 6.7 已选定有名称的空章，交稿只需四项

作者要填写已有的第六章。05 已选中，07 读回同版空章，位置与底稿仍有效。应用沿用章名，不再给位置或题名字段。这里以只可交稿供阅读的声明为例。没有提前建章来减少参数。

**本次工具声明**

```json
{
  "name": "write_new_prose",
  "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第一卷《渡口》已有第六章，已核实为空\",\"chapter_title\":\"最后一班船\"}\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n只填所选空章或空场，沿用原名，保留其他正文。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**一次调用的参数**

```json
{
  "body": "她把两张船票都塞进弟弟手里。\n“姐，你呢？”\n她替他拢好衣领，往跳板下退了一步。",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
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
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D6",
      "position": "第一卷《渡口》已有第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》已有第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O6",
  "budget_after": null
}
```

### 6.8 其他位置与补正的最小差异

| 条件 | 本次填写的差异 | 原有保护 |
|---|---|---|
| 已明确全书第六章，尚未绑定 | `"target":6`，拟建章按需加 `chapter_title` | 已有第六章时先核是否真为空章。取材章的序号不会被当成目标 |
| 插在相邻第五、六章之间 | 已给具体插入选项时只交一个值，如 `"target":"T5"`。未列出时先按 05 核实两侧，已选后省略整个 `target` | 插入前同卷相邻。结构已变化时不可擅改 |
| 在第五章所在卷的卷末另写一章 | 选本次给出的唯一写法，如 `"target":"next"`，数据同时注明所在卷和第五章。已选后省略 | 须确为卷末。只加原章结尾时改用 18A |
| 书末开新卷 | 选给出的新卷位置，按需给 `volume_title`、`chapter_title` | 空卷已有名称和身份时不另建卷 |
| 请求再独立写一份备选 | 选当次明确标为独立备选的目标，仍交一份新正文 | 原稿可读。互斥稿只供比较时均不发确认题，真正需要择一入书时沿 23 处理 |
| 仅交付选择与取材有误 | 按允许同时补这两项的回执提交 `{"correction_of":"C2","request_confirmation":false,"used_materials":["M1"]}` | 原插入位置已核。禁止重传正文、前后章或换位置，重新核实全部输入 |

每个示例的结果为独立情形，第四、五例专门说明同一稿的前后关系。摘要只给实际情况。未交稿不产生交付引用，原稿已有交付但问题没建立时不返回补正引用。断线时没有收到回执就先核历史，不把拟返回的数据当成已经收到的证据。

<a id="prewriting-position"></a>

## 7. 17 号起稿前要核清哪些位置（2026-12-28，作者确认方案 C）

**[方案 C 已定](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#prewriting-position-policy)。** 主创模型理解自然语言。章位核定只使用结构事实与明确选择，不增加语义解析工具、额外模型判断或关键词选章。 在模型收到可以提交新正文的请求前，Application 先核实本次能写的具体位置。已选的有效目标直接沿用。可以直接写的选项允许主创随稿选择。要写的位置尚未包含在这些选项里，先以最少信息查清它，再写正文。作者照常用自然语言委托。讨论、构思、短段示范无需选章。新稿的内部试写也按同样的位置规则处理。

### 7.1 现有依据与本次取舍

- **已有设计。** [全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)要求看清写作处境、作者方向和前后文。[BUG-017 三项裁决](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1943-L1947)允许随稿定位、按需选位和明确切换。[位置与取材](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L316-L328)要求保护已选目标，不能把取材、当前显示的章或目录末尾当成作者的选择。原件、授权与正式写入各自核实。
- **当前实现。** [SessionHistory](../../../apps/novel_application/lib/novel_application/session_history.ex#L159-L214)按当前实际请求供给工具，核本次运行、委托来源和版本匹配的[位置回执](../../../apps/novel_application/lib/novel_application/session_history.ex#L300-L347)。[ProseInput](../../../apps/novel_application/lib/novel_application/prose_input.ex#L67-L101)能收窄操作，但无目标时仍可按[运行和委托是否有效](../../../apps/novel_application/lib/novel_application/prose_input.ex#L173-L211)给多种位置写法。具体对象可在[收到正文后](../../../apps/novel_application/lib/novel_application/prose_creation_tool.ex#L23-L95)才解析。已定位置仍要填目标。复杂已有位置还受[定点材料要求](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L555-L579)保护。见 [B92 首次起稿对照](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#prewriting-position-samples)。
- **已定机制与题名。** 让 17 的可用目标在本次请求里具体到已核的落点。保留随稿选择，收回“交整份正文时再尝试一个应用从未核过的位置”的用法。未列的明确章号和相邻位置可交 05 直接核，免读全书。按[§8 定稿](#title-timing)核位不要求题名。[当前章序声明](../../../apps/novel_application/lib/novel_application/prose_input.ex#L661-L671)仍要求章名。

| 方案 | 普通开篇或顺写 | 不明确或易错的位置 | 主要取舍 |
|---|---|---|---|
| A 保留随稿首次解析 | 无专门定位调用 | 主创自行判断是否先查 | 现有成功路径短，可能在整稿生成后才发现位置或参数错误 |
| B 每次先显式选位 | 每次多一次查位及结果返回 | 动笔前明确选定 | 目标已知时重复工作，选错章或重抄出错仍可能发生 |
| C 写前核可用位置，按需选定（已确认） | 已有适用选项时无需额外调用 | 缺目标或前提时才查，已取得合格结果直接用 | 应用需提前核准选项。陌生目标可能多一次定点查证，保留明确换位能力 |

### 7.2 写第六章时主创能看到什么

**同一目录，不同委托。** 同一本书刚写完第五章，应用可核实第五章末尾和拟建第六章的位置。“接着写第六章”由主创选择 17 的新章位置。“给第五章补一句结尾”由主创按 18A 取得原章末尾底稿。“先聊聊第六章”只需讨论。应用无需读懂三句话的差别，也不能因为都提到章号就替主创选位置。

| 当前事实 | 17 的新写分支 | 主创需要做的事 |
|---|---|---|
| 本次 04 或 05 已成功核定第六章，或该委托已有合格试写目标 | 说明“本次已选第一卷第五章之后，拟建全书第六章”。不再收目标、内部编号、前章引用或位置类型 | 按需拟章名，写正文。已有内部稿可按原文交付或沿稿修改，不能因已选位置重复起稿 |
| 本书只有一卷，前五章已顺序写到卷末。核实可在其后新建第六章，本次尚未选定 | 提供“可选 6 · 在第一卷第五章后新建第六章”。不再同时给同一位置的多种写法 | 作者意图相符时随稿选 `target: 6`。只要延长第五章则转 18A。即使仅此一个位置可选，应用也不替作者选择 |
| 第六章只是空章位 | 说明空位及其邻接关系。有前序空缺、已有后文等需要定点依据时先补 05 | 填原位，按需拟名。没有章对象时不用 07 读不存在的章节 |
| 第六章已建、无正文，或某真实场尚未写 | 缺底稿时给 07 路径。读到该版并满足相应位置条件后，只列可填的原章或实际空场 | 沿用原身份及已有题名。取材阅读不自动选位。已有章别处有正文仍可只填合格空场 |
| 第六章已有正式正文或作者所指的是交付稿 | 不能用整章起稿覆盖已有正文。有未入书稿时列明实际稿件及状态，不把同号视为同一稿 | 沿指定稿时按需经 07 或 25 读原件和手改版，再按 18 的范围处理。明确另写独立备选且位置仍适用时才沿 17 |
| 跳写、插章、新卷、临时改向 | 位置已核且所需依据齐全即可选。缺少对应位置时给 05 的定点入口，已有 04 正常准备可一并取得相同目标 | 先核所需位置。没有合法位置不能用最大章号加一、自动补空章或静默顺延代替。有影响的创作分歧仍无法判断时才请作者决定 |

**位置和章名分开。** 上文 §6.7 的四字段只适用于位置与题名都已明确绑定并告知主创的情况。仅位置已选，新章待命名，通常还须提供 `chapter_title`。位置可选且新章待命名时再给 `target`。工作设计、章纲中有暂拟标题不自动冻结章名。作者明确指定的名称优先，未指定可由主创随稿拟定。位置本身不靠题名识别。纯核位不要求提前拟名。

### 7.3 执行与恢复边界

1. 复用当前目录、位置投影、委托和已有工具的回执。按当前范围只提供必要的落点、相邻关系和实际稿件状态。没有当前已选目标时，可核实空书开篇、合法卷末接续及当前已知的相关位置。避免向模型枚举全书、每轮重载全文或另建一套位置记录。没有相关目标时也应能找到按章序或相邻位置查证的入口。
2. 先区分已有正文、前面留空、后文已写、未知范围与未正式采用的稿件。必要时显出最近有正文的前后章，提示可查的关键取舍和人物处境。章序只决定落点，人物当时知道什么另看故事时间和实际原件。保留主动建议、故意留白、非线性创作与随时改向。
3. 工具声明、可选值和执行核验沿同一作用域。先前的回执必须进入本次真实请求并仍有效。未返回的同批选位与起稿不能相互作证。对已选目标，普通取材不改变它。作者改变目标或主创在委托内显式切换后重新核位。跨会话可按权限查阅历史原件，不沿用原会话的位置资格与授权。
4. 提交及正式入书前按实际效果再核位置、依赖、底稿、取材、版本与授权。若写作期间目录改变，指出原目标、实际变化和未完成项。能还原的正文保留。只有同一位置、同一原文和有效依据可证，且确未交付时才可按回执补正。改投另章、改变原意或有新底稿时须按新情况处理。交付结果未知先查记录。不能承诺消除模型误解、所有参数错误或并发变化。

写前章位机制与 [17 号完整指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)均已确认。沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#new-prose-instructions)核直接起稿、补查、改口与恢复，未授权实施。

<a id="title-timing"></a>

## 8. 04、05 的章名、卷名与场景短称（2026-12-28 方案 C 已确认）

**方案 C 已定稿。05 查位置时不收拟名。04 有创作用途时才写暂名。17 按已定规则在首份稿件上补齐还需要的题名。** 已确认的是[写前章位机制](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#prewriting-position-policy)和[17 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)。本次已同步 04、05 设计契约，未切换生产声明，不新增语义解析、作者确认题或独立取名工具。

### 8.1 已有设计和现行实现

| 对象 | 调整前设计 | 当前生产路径 |
|---|---|---|
| 04 准备单章工作设计 | [§16.4](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591-L1617) 的 `chapter_title`、`volume_title` 在需要拟名时提供，设计和取材另列 | [prepare_chapter_work](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L89-L122) 使用嵌套 `target`。已有章用引用时不用重填章名，拟建章位及按全书章序提交的分支均要求章名，开篇或卷后新卷分支还要卷名 |
| 05 查阅作品结构 | [§17.1](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure) 的浏览、统计、按已有引用核位不需要拟名。本轮调整前，使用 `chapter_target` 定位拟建章要求章名，开篇和卷后开卷要求卷名 | [read_archive](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L95-L129) 的拟建章位分支复用[正文位置声明](../../../apps/novel_application/lib/novel_application/prose_input.ex#L615-L672)。显式按章序核位也要传章名，即使解析后发现章已存在。部分结构分支还允许多传 `scene_title` |
| 04 的场景安排 | [§16.5](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1643-L1649) 允许只准备章设计。自选 `scene_plans` 后，新增项的 `title` 是能辨认这一场的短称 | [工作设计校验](../../../apps/novel_domain/lib/novel_domain/outline.ex#L262-L289)要求每项有短称。它只辨认设计内的一场，不自动成为章名、目录名或正式正文场的名称 |
| 17 独立起稿 | 位置已选则省 `target`。新章需要题名时提交 `chapter_title`，实际新建卷才按需提供 `volume_title`。已有名称已明确绑定并告知主创时省去相应字段 | 现行仍是 `propose_prose`，新章题名与结构输入组合。17 的独立声明及七组示例尚未实施 |

**实际负担。** [B92 配对记录](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#prewriting-title-samples)显示，第 62、67 章在核位、设计、内部试写三处重复同一章名。在能匹配同一运行内工作设计和独立交稿的 43 对样本中，两处提交的章名都相同。字段重复、填错层级和混用场景字段有实证。样本不证明必须强制沿用暂名，不能将所有拒绝都算作题名问题。

### 8.2 三种做法

| 方案 | 对普通起稿的影响 | 对确实需要题名参与构思的影响 |
|---|---|---|
| A 两个入口都保留现行拟名要求 | 位置查证可能先要编一个名字，直至交稿还要再填 | 暂名可见，但查询位置与确定表达混在一起 |
| B 两个入口都移除卷章拟名字段 | 前期输入最少，17 集中拟名 | 想围绕《失约》设计一章时可写进构思，但原工作设计无法单独展示拟名，容易把题名夹入摘要或误用场景短称 |
| C 05 不收拟名，04 按需暂拟（已确认） | 普通查位和章准备均可完全不填卷章名。没有 04、05 前置调用要求 | 保留已有创作选择。若主动写下暂名，成稿时仍由主创明确本稿采用的名称 |

举例，作者说“先把第五章和第六章之间那一章的位置找出来”，05 只需两侧关系。主创想用《失约》构思人物的选择，可在 04 暂拟。写完后发现《最后一班船》更贴切，作者没有限定名称时，17 可以用新题，不重新定位。若作者原话要求“就叫《失约》”，主创照用。应用不从对话抽取题名，不自行将参考标题变成决定，也不因为有新暂名就覆盖旧稿或正式目录。

### 8.3 动态字段与指令定稿

**04 `prepare_chapter_work`。** 保留 `target`、有实质内容的 `design` 和实际使用的 `used_materials`。将暂名作为可选的顶层字段，每种名称只有一个入口。应用按位置类型控制可用字段，不按自然语言猜作者是否有灵感。普通设计只给一项必要构思也可以，不能只交题名。

| 参数 | 何时出现 | 发给模型的原文 |
|---|---|---|
| `chapter_title` | 仅拟建新章，包括填空章位，可选 | 暂拟章名。题名对本章构思有用时再填。未想好就省略。作者指定时照用。 |
| `volume_title` | 仅空书开篇或实际另开新卷，可选。已有空卷不提供 | 暂拟新卷名。需要围绕这个卷名构思时再填，未想好就省略。 |
| `design.scene_plans[].title` | 只在主动列场景时按原要求填写 | 用几个字辨认这一场，如“码头送别”。填在这项的 title，不用另取正式场名。 |

操作方法追加“先想清这一章要发生什么。卷章暂名可省略，不用为定位起名。已有卷章沿用原名。” 回执按实际结果给出“第六章工作设计已备好。位置已核定，未建章、未交稿。” 有暂名才注明“暂名《失约》，供起稿参考。” 有效 `working_design_ref` 与位置回执分别核验。只有设计成立时不宣称已核位。没有实际采用设计时，沿用位置不要求填写设计引用。

**05 `read_structure`。** 只改拟写位置查询的入参和说明。普通浏览、统计、已有对象定点查询、按游标续读的职责保持。所有纯核位分支均不声明 `chapter_title`、`volume_title` 或 `scene_title`，回读真实目录仍显示已有卷章名。操作方法追加“核位只需指明准备写在哪里。按全书章号、已有章位或相邻关系选择，不用提供卷名、章名或场名。只查资料时不要选位。”

| `chapter_target.kind` | 除类型外的保留输入 | 发给模型的原文 |
|---|---|---|
| `chapter_seq` | `chapter_seq` | 按全书章号核对位置。看结果分清已有章、空章位和可建新章。 |
| `opening` | 无 | 核对空书的首卷首章位置。 |
| `after_chapter` | `after_chapter_ref` 或 `after_chapter_seq` | 核对卷末章之后的位置。引用和全书章号只用一种。 |
| `between_chapters` | 前后章引用或两侧全书章号 | 核对同卷相邻两章之间的位置。用插入前的顺序，两侧用同一种写法。 |
| `chapter_slot` | `slot_ref` | 核对已有的空章位。 |
| `empty_volume` | `volume_ref` | 核对已有空卷的第一章位置。 |
| `after_volume` | `after_volume_ref` | 核对书末已有卷之后的新卷首章位置。 |

成功时可返回“已核定第一卷原第五章与原第六章之间的位置。尚未创建章节或交稿。” 已有章则沿用真实名称，按实际底稿状态提示是否还需 07。未核位时直接说明缺少哪一侧、哪一章有正文或相邻关系的变化，不要求补名。位置回执须真正进入后继请求，查位成功不产生目录修改、稿件或采用权。

### 8.4 同一位置的三种调用示例（按需使用）

以下按设计中的工具名示意，现行入口不能照抄调用。为单独对照，三个例子都以拟建第六章为目标，`M1` 指实际取得的前章原文。第一、二例可以分别取得核位回执。第三例假设 05 已核位，直接起稿，未另做工作设计。无需依次调用三项工具。

**05 查位，不需要任何题名。**

```json
{"facet":"chapters","for_operation":"write_new_prose","chapter_target":{"kind":"chapter_seq","chapter_seq":6}}
```

**04 可以无题准备。** 已有构思，不先拟名。

```json
{"target":6,"design":{"chapter_role":"让姐姐第一次为送弟弟离开而放弃自己的退路。"},"used_materials":["M1"]}
```

**17 已选位置，写稿时拟名。**

```json
{"chapter_title":"最后一班船","body":"跳板收了。弟弟这才发现，姐姐那张票也在他手里。","used_materials":["M1"],"purpose":"deliver","request_confirmation":false}
```

普通顺写若没有先选位，但第六章已核实可写，17 只多提供 `target: 6`。现有空章已选且同版原件已读时省去章名。空书开篇若没有任何已绑定题名，17 则补首卷名和首章名。已交付稿改题与正式目录改名保持 18B、19 的分工。

### 8.5 实施与验收须贯通的实际路径

1. 区分[04 工作设计声明](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L99-L131)、[05 查位声明](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L115-L129)和后续真实稿件。当前工作设计输入按三个顶层键接收，不能只改说明或只改参数表。纯查位不暴露正文场名。沿原业务对象消除重复字段，不增加 `title_confirmed`、标题来源分类或另一次判意。
2. [身份判断](../../../apps/novel_domain/lib/novel_domain/prose_creation.ex#L34-L42)已排除卷章名。[04 的目标检查](../../../apps/novel_application/lib/novel_application/chapter_work.ex#L76-L112)与[05 的位置预演](../../../apps/novel_application/lib/novel_application/prose_creation_tool.ex#L156-L185)仍走[带题名的结构准备](../../../apps/novel_domain/lib/novel_domain/prose_creation.ex#L289-L308)。复用卷、章、槽位、顺序及版本核验，纯核位不必构造带名新对象。不能只删声明里的必填项、用空串或“未命名”蒙混，也不放宽真正建章、建卷、目录提案或正式事务的要求。
3. 工作设计版本保留当时的暂名及来源。[随稿引用](../../../apps/novel_application/lib/novel_application/chapter_work.ex#L115-L146)按实际已供给的同一章位、设计版本与材料核对。改拟题名不使原位置自动失效，也不反写旧设计，不免除对真实改动的复核。身份、版本、权限由 Application 按当前作品、会话、运行及委托绑定，选位和取材各守原边界。
4. [工作台接收的目标](../../../frontend/src/lib/schemas.ts#L328-L347)目前要求 `title` 是字符串，[顶栏](../../../frontend/src/components/workbench/WorkbenchTopBar.tsx#L140-L150)会呈现标题。未拟名时只显示真实位置，例如“拟写 第六章”。暂名按暂名显示，已有正式章显示原名，目录和历史稿不受影响。对应验证沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#chapter-title-review)。

<a id="append-prose-examples"></a>

## 9. 18A 末尾续写 · 实际输入与反馈（按定稿示意，非当前实发）

本节保留交付衔接定稿前的示例，待交准备和真实交付的分工见[第 15 节定稿](#append-prose-handoff)。配合 [VS-00M §20.2](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose)定稿阅读。下列为六组虚构的独立请求示例，第四、五例有前后关系。展示工具语义声明、主创的实际输入和七字段回执，不发送表外说明。例中引用只对各自当次请求有效。读原件的真实版本、可回读身份、来源和操作资格由应用核实。示意的中文范围说明只用于让主创读懂结果，不能据此执行写入。交付反馈均不证明已正式采用。

### 9.1 正式章已选，直接给作者看

作者要求给第五章末再接一段，保留船夫身份的悬念。本次已明确选定这一章的这个版本，07 已读到末页。M1、M2 真正参与了续写。普通交稿只填四项。

**当次声明**

```json
{
  "name": "append_prose",
  "description": "在指定版本的正文末尾接着写，只增加新文字，原文保持不变。\n作者要把这一章或这一稿接下去时用。写下一章或给空章起稿用独立起稿。要插在中间、改原句再续或只改题名，用局部修订。只讨论就直接回答。\n先认准作者要接的版本，读到它的真实结尾。接住最后的动作、视角和语气，结合人物此刻所知和作者最新方向往下写。缺关键依据再查。只交新增正文，不抄原结尾，不改投别稿。\n本次已选底稿，直接沿用，不传 target_ref（数据）{\"label\":\"第五章《夜航》 · 正式版\",\"end\":\"她把票塞进弟弟手里。\"}\n要接的版本不在这里，先核原件。不要为了交稿改选别的版本。\n续正式章时只交章末新增部分。原章保留，采用后才会接上去。\n给作者看可直接交稿。只供自己推敲时选内部试写。\n对照回执核实接的是哪一版、交出了什么。内部试写还没交稿，交稿或发出确认题都还没入书。只要看稿时不在对话里重抄。结果不明先回查，不重复续写。",
  "input_schema": {
    "type": "object",
    "properties": {
      "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留新增内容内部的换行。不要重写旧句、抄标题、加分隔空行或写稿外说明。"},
      "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选这次续写实际用到的材料，包括影响写法的取舍和留白。只用来定位的不选。无需重列原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她把票交给弟弟\"},{\"ref\":\"M2\",\"label\":\"本次仍不揭晓船夫身份\"}]"},
      "purpose": {"type":"string","enum":["deliver","draft"],"description":"deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先接一段给我看”用 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["body","used_materials","purpose"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "body": "“你那张呢？”弟弟问。\n船夫没抬头，只把跳板往岸上多推了半尺。",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D11",
      "position": "第五章《夜航》",
      "scope": "章末追加",
      "production_write_performed": false,
      "join": "paragraph",
      "summary": "第五章《夜航》末尾的追加稿。仅含新增内容，原章未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O11",
  "budget_after": null
}
```

### 9.2 多个底稿，接手改版并同时改拟建章名

两份版本都已读到末尾，允许沿稿。原稿与手改稿都拟建第六章，均有改题资格。作者指定手改版继续并把本稿改名为《回潮》，还要当场决定是否入书，答后仍要核对。模型沿用所选版本，不拼合两个结尾。

**当次声明**

```json
{
  "name": "append_prose",
  "description": "在指定版本的正文末尾接着写，只增加新文字，原文保持不变。\n作者要把这一章或这一稿接下去时用。写下一章或给空章起稿用独立起稿。要插在中间、改原句再续或只改题名，用局部修订。只讨论就直接回答。\n先认准作者要接的版本，读到它的真实结尾。接住最后的动作、视角和语气，结合人物此刻所知和作者最新方向往下写。缺关键依据再查。只交新增正文，不抄原结尾，不改投别稿。\n只选作者要接的那一版。章号相同也可能是不同稿，不能默认选最新稿。\n要接的版本不在这里，先核原件。不要为了交稿改选别的版本。\n续未入书稿时，沿所选原稿或作者已提交的手改版形成新版本，不另建一章。\n只有选中的稿件本身拟建新章，且本次还要改章名时，才一起给新章名。\n对照回执核实接的是哪一版、交出了什么。内部试写还没交稿，交稿或发出确认题都还没入书。只要看稿时不在对话里重抄。结果不明先回查，不重复续写。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["D2","H2"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《归舟》第二稿原件\",\"end\":\"弟弟把票退了回来。\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《归舟》第二稿 · 作者已提交手改版\",\"end\":\"弟弟收了票，把她的手指一根根掰开。\"}]"},
      "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留新增内容内部的换行。不要重写旧句、抄标题、加分隔空行或写稿外说明。"},
      "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。"},
      "chapter_title": {"type":"string","minLength":1,"description":"仅在续写这份拟建新章稿时一并改题。沿用原名就省略。不能用标题换章。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M2"]},"uniqueItems":true,"description":"只选这次续写实际用到的材料，包括影响写法的取舍和留白。只用来定位的不选。无需重列原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"本次仍不揭晓船夫身份\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "target_ref": "H2",
  "body": "她的掌心还拢着，直到渡船转过了芦苇荡。",
  "chapter_title": "回潮",
  "used_materials": [
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D12",
      "position": "拟建第六章《回潮》",
      "scope": "拟建新章的完整派生稿",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2",
        "source": "作者已提交手改版"
      },
      "join": "paragraph",
      "confirmation": "registered",
      "question_ref": "Q12",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "沿第六章第二稿的作者已提交手改版接写，已保留这版原文。新版本仍写到第一卷第五章之后。本稿拟用章名已从《归舟》改为《回潮》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O12",
  "budget_after": null
}
```

### 9.3 继续一份尚未采用的追加稿

原件 D3 是第五章的追加稿，最后一句只写到“他这才看清”。本次只可交稿供阅读。作者要接完原句，旧文字不需要重交。

**当次声明**

```json
{
  "name": "append_prose",
  "description": "在指定版本的正文末尾接着写，只增加新文字，原文保持不变。\n作者要把这一章或这一稿接下去时用。写下一章或给空章起稿用独立起稿。要插在中间、改原句再续或只改题名，用局部修订。只讨论就直接回答。\n先认准作者要接的版本，读到它的真实结尾。接住最后的动作、视角和语气，结合人物此刻所知和作者最新方向往下写。缺关键依据再查。只交新增正文，不抄原结尾，不改投别稿。\n只选作者要接的那一版。章号相同也可能是不同稿，不能默认选最新稿。\n要接的版本不在这里，先核原件。不要为了交稿改选别的版本。\n续已有追加稿时，只写这份追加稿之后的新文字。交出的新版本包含此前的追加内容，采用一份即可。\n对照回执核实接的是哪一版、交出了什么。内部试写还没交稿，交稿或发出确认题都还没入书。只要看稿时不在对话里重抄。结果不明先回查，不重复续写。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["D3"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"D3\",\"label\":\"第五章追加稿第一版 · 只扩展已有追加部分\",\"end\":\"他这才看清\"}]"},
      "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留新增内容内部的换行。不要重写旧句、抄标题、加分隔空行或写稿外说明。"},
      "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响续写的原文或取舍时先查证。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "target_ref": "D3",
  "body": "，浸透了水的两张票，一直贴在一起。",
  "join": "inline",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D13",
      "position": "第五章《夜航》",
      "scope": "沿原追加稿形成一份合并追加稿",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D3"
      },
      "join": "inline",
      "summary": "沿第五章追加稿第一版继续接写，新版含此前追加内容和本次续文。采用新版时只追加一次。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O13",
  "budget_after": null
}
```

### 9.4 沿已经读过结尾的内部稿再试写

I4 是本次委托的内部追加稿。主创真正要再加一段，应用此时只开放内部试写。

**当次声明**

```json
{
  "name": "append_prose",
  "description": "在指定版本的正文末尾接着写，只增加新文字，原文保持不变。\n作者要把这一章或这一稿接下去时用。写下一章或给空章起稿用独立起稿。要插在中间、改原句再续或只改题名，用局部修订。只讨论就直接回答。\n先认准作者要接的版本，读到它的真实结尾。接住最后的动作、视角和语气，结合人物此刻所知和作者最新方向往下写。缺关键依据再查。只交新增正文，不抄原结尾，不改投别稿。\n只选作者要接的那一版。章号相同也可能是不同稿，不能默认选最新稿。\n要接的版本不在这里，先核原件。不要为了交稿改选别的版本。\n续内部稿时，沿本次读到的那一版继续。\n对照回执核实接的是哪一版、交出了什么。内部试写还没交稿，交稿或发出确认题都还没入书。只要看稿时不在对话里重抄。结果不明先回查，不重复续写。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["I4"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"I4\",\"label\":\"第五章内部追加稿 · 第一版\",\"end\":\"她在岸上没有动。\"}]"},
      "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留新增内容内部的换行。不要重写旧句、抄标题、加分隔空行或写稿外说明。"},
      "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响续写的原文或取舍时先查证。"},
      "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试写，填 draft。尚未交给作者。"}
    },
    "required": ["target_ref","body","used_materials","purpose"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "target_ref": "I4",
  "body": "船开出去很远，她才听见自己的名字。",
  "used_materials": [],
  "purpose": "draft"
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I5",
      "position": "第五章《夜航》",
      "scope": "内部合并追加稿",
      "join": "paragraph",
      "summary": "沿第五章内部试稿第一版继续接写，新版含此前追加内容和本次续文。采用新版时只追加一次。已内部试写，未交稿、未发题、未入书。可用 draft_ref 读回或原样交出。"
    },
    "source_refs": [],
    "versions": {
      "I5": "v2"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I5",
  "budget_after": null
}
```

### 9.5 把上一步试好的续稿原样交给作者

同一运行和委托中可以沿用 I5。此时只开放原样交付，未再写文字。

**当次声明**

```json
{
  "name": "append_prose",
  "description": "本次只可原样交出已列出的内部续稿。核实所接版本和交付范围，不重传正文，不再加字。按回执核实试写、交稿和确认状态。未有正式写入回执不能说已入书。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "draft_ref": {"type":"string","enum":["I5"],"description":"选已成功试写的续稿，按原底稿和原内容交出，不重传文字。还要往下写时改用续写底稿选项。可原样交出的续稿（数据）[{\"ref\":\"I5\",\"label\":\"第五章内部合并追加稿 · 第二版\"}]"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["draft_ref","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "draft_ref": "I5",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D15",
      "position": "第五章《夜航》",
      "scope": "合并追加稿",
      "production_write_performed": false,
      "join": "paragraph",
      "summary": "沿第五章内部试稿第一版继续接写，新版含此前追加内容和本次续文。采用新版时只追加一次。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O15",
  "budget_after": null
}
```

### 9.6 续文完整但未交稿，只补交付选择

原目标、版本、末尾、接法和依据可核，正文已经收齐。应用回执给的是 C1，只允许补是否确认。

**原失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "invalid_tool_arguments",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": [
            "request_confirmation"
          ],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "invalid_tool_arguments",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
  "retryable": null,
  "observation_ref": "C1",
  "budget_after": null
}
```

**当次声明**

```json
{
  "name": "append_prose",
  "description": "本次只可补正尚未交稿的续写。照回执补指定字段，不换底稿，不重传正文。按回执核实试写、交稿和确认状态。未有正式写入回执不能说已入书。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补该回执列明的字段。不重传正文，不换底稿。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第五章《夜航》章末 · 只补 request_confirmation\"}]"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["correction_of","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D16",
      "position": "第五章《夜航》",
      "scope": "章末追加",
      "production_write_performed": false,
      "join": "paragraph",
      "summary": "第五章《夜航》末尾的追加稿。仅含新增内容，原章未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O16",
  "budget_after": null
}
```

<a id="revise-prose-examples"></a>

## 10. 18B 局部修订 · 声明、调用与回执（按定稿示意，非当前实发）

本节保留交付衔接定稿前的七个示例。待交准备、复核及交付后的实际反馈见[第 16 节定稿](#revise-prose-handoff)。对应 [VS-00M §20.3](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose) 的[参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose-parameters)、[动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose-options)和[反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose-feedback)。七组虚构请求展示该次实际可见的声明、参数及七字段结果。第五、六例前后相连，其余独立。引用只在对应请求及其有效后继中使用。示例为了说明范围附有已读短句，实际供给不必重复正文。工具声明先限形状，实际已读范围、版本、题名资格、合法换行和交付后果仍由应用核定。现行 `propose_prose` 尚不能接收这些声明。

### 10.1 圈选一句，只替换选区

作者已发送手改版并圈定一句话，指出接人的是说话者自己。只有这段原文在本次授权范围内。

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第六章《归舟》第二稿 · 作者手改版\",\"selected_text\":\"昨儿是你接的她。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
  "input_schema": {
    "type": "object",
    "properties": {
      "body": {"type":"string","description":"只写选区替换后的全部文字，保留所需换行。作者明确要删掉整个选区时，才填空字符串。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "body": "上回是我接的她。",
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D21",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2",
        "source": "已提交手改版"
      },
      "changes": [
        {
          "item": 1,
          "ref": "选区",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "summary": "仅替换第六章第二稿的作者手改版的选区，选区外原文不变。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O21",
  "budget_after": null
}
```

### 10.2 从两版中选手改稿，同稿改题、改一句并删对白

两个版本都已读到相同的可改片段，其他地方有差异。两份稿都拟建本章。作者指定用手改版，改名、纠正说话者、删掉相邻两句及它们之间的换行。题内点选后还需继续。

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。合资格的拟建章稿也可以只改章名，或连同正文一起改。\n改字句、删补对白、在文中插入内容或局部重写时用。只在末尾接写用末尾续写，整稿重写、只调分段、正式目录改名各用对应操作。只讨论就直接回答。\n认准作者指定的版本，读准要改的原文。按作者最新取舍保留已经写对的内容，顾及人物当时所知和前后因果。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n从可改版本中选作者指定的那一版。参考稿只供取材，不默认选最新稿。\n要改的版本或范围未列出，先核对原件或补读缺少的部分，不改投其他稿。\n沿所选原件或作者已提交的手改版交出一个新版本，不另起一稿。\n每次只改一版。用同一版的原文引用，一次列齐相关修改。分开的地方分项写，不能把中间要保留的文字圈进来。\n引用指本次给出的原文片段。缺引用、只读到一部分或跨场时，不要猜编号。可改范围（数据）{\"versions\":[\"D2\",\"H2\"],\"text\":{\"t9\":\"昨儿是你接的她。\",\"t54\":\"“借你的秤用用。”\",\"b54\":\"\\n\",\"t55\":\"“拿去吧。”\"}}\n要一起改这份稿拟建的章名时带上 chapter_title。只改题名就省略 items，used_materials 填 []。\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["D2","H2"],"description":"只选一个本次可改的底稿引用。核对章名、稿次、手改和允许范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《归舟》第二稿原件\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《归舟》第二稿 · 作者已提交手改版\"}]"},
      "items": {"type":"array","minItems":1,"items":{"type":"object","properties":{"ref":{"type":"string","enum":["t9","t54","b54","t55"],"description":"从已读原文中原样选一个引用。改一处选该片段，改连续范围选起点，插入时选紧邻的原文。"},"end_ref":{"type":"string","enum":["b54","t55"],"description":"只在连续改多片时选最后一片，包含它和中间所有文字及换行。单片省略。不能跨过未读、保留或换场的部分。"},"operation":{"type":"string","enum":["replace_text","replace_range"],"description":"只换一个文字片段通常省略。只选本次允许的操作。replace_text 只替换一个文字片段，不引入换行。replace_range 明确替换整段范围，跨片、删空或改变换行时用。要改变原有换行，须将它选入范围。"},"body":{"type":"string","description":"写所选范围改后的完整内容，保留其中不想改的字句。明确删除所选范围时用 replace_range 并填空字符串。不要用空格占位。"}},"required":["ref","body"],"additionalProperties":false,"oneOf":[{"properties":{"ref":{"type":"string","enum":["t9","t54","t55"]},"operation":{"type":"string","enum":["replace_text"]},"body":{"minLength":1}},"not":{"required":["end_ref"]}},{"required":["operation"],"properties":{"operation":{"type":"string","enum":["replace_range"]}}}]},"description":"每项对应同一版的一处修改，位置都按改前原文选择。相邻内容一起改可以合成一项。不同场或不连续处分别列项，范围不要重叠。"},
      "chapter_title": {"type":"string","minLength":1,"description":"只在本次要改拟建章名时填写新章名。只改正文就省略。不能借改名换章。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["target_ref","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ],
    "anyOf": [
      {"required":["items"]},
      {"required":["chapter_title"],"properties":{"used_materials":{"maxItems":0}}}
    ]
  }
}
```

**调用参数**

```json
{
  "target_ref": "H2",
  "items": [
    {
      "ref": "t9",
      "body": "上回是我接的她。"
    },
    {
      "ref": "t54",
      "end_ref": "t55",
      "operation": "replace_range",
      "body": ""
    }
  ],
  "chapter_title": "回潮",
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D22",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2",
        "source": "已提交手改版"
      },
      "chapter_title": "回潮",
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        },
        {
          "item": 2,
          "ref": "t54",
          "end_ref": "t55",
          "before": "“借你的秤用用。”\n“拿去吧。”",
          "after": ""
        }
      ],
      "question_ref": "Q22",
      "confirmation": "registered",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "沿第六章第二稿的作者手改版形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1、2 项。本稿拟用章名从《归舟》改为《回潮》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O22",
  "budget_after": null
}
```

### 10.3 正式章改两处，再接一个结尾

两处以及末页均有本次同版依据。应用已核准在 t8 之前插入，紧邻前文以换行结束。原章已有最后一句，允许另起一段。交付同一份带差异的稿，原章保持不变。

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。合资格的拟建章稿也可以只改章名，或连同正文一起改。\n改字句、删补对白、在文中插入内容或局部重写时用。只在末尾接写用末尾续写，整稿重写、只调分段、正式目录改名各用对应操作。只讨论就直接回答。\n认准作者指定的版本，读准要改的原文。按作者最新取舍保留已经写对的内容，顾及人物当时所知和前后因果。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"第五章《夜航》正式版\"\n要改的版本或范围未列出，先核对原件或补读缺少的部分，不改投其他稿。\n修改正式章时交出同一份局部修改稿，采用前原章保持不变。\n每次只改一版。用同一版的原文引用，一次列齐相关修改。分开的地方分项写，不能把中间要保留的文字圈进来。\n引用指本次给出的原文片段。缺引用、只读到一部分或跨场时，不要猜编号。可改范围（数据）{\"t3\":\"她说：“我知道。”\",\"t8\":\"船夫收了跳板。\",\"before\":[\"t8\"],\"end\":\"她没有再喊。\"}\n要插入的地方不在可选范围内，先核对相邻原文，不用相似句代替。\n还要在这一版末尾接写时，读到末尾后随本稿一起交。只接不改用末尾续写。\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {"type":"array","minItems":1,"items":{"type":"object","properties":{"ref":{"type":"string","enum":["t3","t8"],"description":"从已读原文中原样选一个引用。改一处选该片段，改连续范围选起点，插入时选紧邻的原文。"},"operation":{"type":"string","enum":["replace_text","insert_before"],"description":"只换一个文字片段通常省略。只选本次允许的操作。replace_text 只替换一个文字片段，不引入换行。insert_before 把新文字插在所选片段之前，保留原片段。"},"body":{"type":"string","minLength":1,"description":"替换时写所选范围改后的完整内容，保留其中不想改的字句。插入时只写新增内容，带上实际需要的换行。"}},"required":["ref","body"],"additionalProperties":false,"oneOf":[{"properties":{"operation":{"type":"string","enum":["replace_text"]}}},{"required":["operation"],"properties":{"ref":{"type":"string","enum":["t8"]},"operation":{"type":"string","enum":["insert_before"]}}}]},"description":"每项对应同一版的一处修改，位置都按改前原文选择。相邻内容一起改可以合成一项。不同场或不连续处分别列项，范围不要重叠。"},
      "append_body": {"type":"string","minLength":1,"description":"只有同一稿还有局部修改时才填写末尾新增的正文。不重抄结尾，也不要在修改项里再加一次。"},
      "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M2"]},"uniqueItems":true,"description":"只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"作者要求保留船夫的秘密\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["items","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "anyOf": [
      {"required":["append_body"]},
      {"not":{"required":["join"]}}
    ]
  }
}
```

**调用参数**

```json
{
  "items": [
    {
      "ref": "t3",
      "body": "她点了点头。"
    },
    {
      "ref": "t8",
      "operation": "insert_before",
      "body": "那只手从袖中伸出来，又缩了回去。\n"
    }
  ],
  "append_body": "直到灯火转过芦苇荡，她才松开掌心里攥着的半张票。",
  "used_materials": [
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D23",
      "production_write_performed": false,
      "changes": [
        {
          "item": 1,
          "ref": "t3",
          "before": "她说：“我知道。”",
          "after": "她点了点头。"
        },
        {
          "item": 2,
          "ref": "t8",
          "operation": "insert_before",
          "after": "那只手从袖中伸出来，又缩了回去。\n"
        }
      ],
      "join": "paragraph",
      "append_body": "直到灯火转过芦苇荡，她才松开掌心里攥着的半张票。",
      "summary": "第五章《夜航》局部修改稿，原章未改。正文实际改动第 1、2 项。已在同一稿末尾接入新增内容。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O23",
  "budget_after": null
}
```

### 10.4 只改拟建章名

已核实作者指定稿的身份、版本和拟建资格。仅有改题选择，不能改正文。

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "本次只可改这份稿所拟建的章名。原正文和取材不动。要改正文先读准相应原文。\n只交拟用的新章名，used_materials 填 []。章名不能改变位置，正式章改名走目录提案。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"拟建第六章《归舟》第二稿\"\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
  "input_schema": {
    "type": "object",
    "properties": {
      "chapter_title": {"type":"string","minLength":1,"description":"只在本次要改拟建章名时填写新章名。只改正文就省略。不能借改名换章。"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"只改拟建章名时填 []，沿用原稿依据。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["chapter_title","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "chapter_title": "过河",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D24",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2"
      },
      "chapter_title": "过河",
      "summary": "第六章第二稿的拟建章名从《归舟》改为《过河》，正文未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O24",
  "budget_after": null
}
```

### 10.5 内部试改一处

已选未采用的第六章稿，本次只开放内部试改。只提供已读的一个文字片段。

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。合资格的拟建章稿也可以只改章名，或连同正文一起改。\n改字句、删补对白、在文中插入内容或局部重写时用。只在末尾接写用末尾续写，整稿重写、只调分段、正式目录改名各用对应操作。只讨论就直接回答。\n认准作者指定的版本，读准要改的原文。按作者最新取舍保留已经写对的内容，顾及人物当时所知和前后因果。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"拟建第六章《归舟》第二稿\"\n沿所选原件或作者已提交的手改版交出一个新版本，不另起一稿。\n引用指本次给出的原文片段。缺引用、只读到一部分或跨场时，不要猜编号。可改范围（数据）{\"t9\":\"昨儿是你接的她。\"}\n本次只允许改已列出的单个文字片段。每项只填 ref 和 body。\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
  "input_schema": {
    "type": "object",
    "properties": {
      "items": {"type":"array","minItems":1,"items":{"type":"object","properties":{"ref":{"type":"string","enum":["t9"],"description":"从已读原文中原样选一个引用。改一处选该片段，改连续范围选起点，插入时选紧邻的原文。"},"body":{"type":"string","minLength":1,"description":"填写这一片改后的完整文字，保留未改字句，不带换行。"}},"required":["ref","body"],"additionalProperties":false},"description":"每项对应同一版的一处修改，位置都按改前原文选择。相邻内容一起改可以合成一项。不同场或不连续处分别列项，范围不要重叠。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"},
      "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试改，填 draft。尚未交给作者。"}
    },
    "required": ["items","used_materials","purpose"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "items": [
    {
      "ref": "t9",
      "body": "上回是我接的她。"
    }
  ],
  "used_materials": [
    "M1"
  ],
  "purpose": "draft"
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I5",
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "summary": "沿第六章第二稿形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1 项。已内部试改，未交稿、未发题、未入书。可用 draft_ref 读回或原样交出。"
    },
    "source_refs": [],
    "versions": {
      "I5": "v1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I5",
  "budget_after": null
}
```

### 10.6 原样交出试改版

沿上例同一作品、会话、运行和委托，已有合格的 I5。没有再次修改，原样交稿。

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "本次只可原样交出已列出的内部修订稿。保留原底稿和已做的修改，不重新提交正文或修改项。核对回执中的版本、交付和确认状态。交付不等于入书。结果不明先查记录。",
  "input_schema": {
    "type": "object",
    "properties": {
      "draft_ref": {"type":"string","enum":["I5"],"description":"原样交出这一版内部修订稿，不重传修改内容。要继续改它，先读对应范围并选作底稿。可原样交出（数据）[{\"ref\":\"I5\",\"label\":\"第六章第二稿的内部试改版\"}]"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["draft_ref","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "draft_ref": "I5",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D26",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2"
      },
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "summary": "沿第六章第二稿形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1 项。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O26",
  "budget_after": null
}
```

### 10.7 只补交付选择

另一次修改已完整收到，目标、原文范围、修改内容与材料都可核。明确未交稿，唯一缺项是确认选择。

**原失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "invalid_tool_arguments",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传修改内容。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": [
            "request_confirmation"
          ],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "invalid_tool_arguments",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传修改内容。",
  "retryable": null,
  "observation_ref": "C1",
  "budget_after": null
}
```

**当次声明**

```json
{
  "name": "revise_prose",
  "description": "本次只可补正未交出的原调用。按回执补指定字段，不换稿，不重传修改内容。核对回执中的版本、交付和确认状态。交付不等于入书。结果不明先查记录。",
  "input_schema": {
    "type": "object",
    "properties": {
      "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补回执指定的字段。不能换底稿、改范围或改正文。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第六章第二稿 · 只补 request_confirmation\"}]"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["correction_of","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D27",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2"
      },
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "summary": "沿第六章第二稿形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1 项。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O27",
  "budget_after": null
}
```

### 10.8 同样有修改项，处理后果不同

- **原文相同。** 若第二例中的第一项照抄原句，第二项确实删除了对白且标题也改了，交付一份包含实际变化的版本，指出“正文实际改动第 2 项。本稿拟用章名从《归舟》改为《回潮》。第 1 项与原稿相同，未改。请核对作者要求。”不能把第 1 项报作已改。若全部相同则不生成新稿。
- **范围无效。** 第 1 项选 `t54` 至 `t55`，第 2 项又改 `t55` 时，提示“未交稿。第 1 项和第 2 项重叠。请按同一版原文合并重叠改动，保留其余各项。”题名也不单交。端点合法但中间未提供时先补读，不能以两个端点各自合法代替整段可核。
- **选区外冲突。** 作者只选中“她在岸上挥手”要改成“她跟着上了船”。如果还读到后面写她站在岸上，先只交选区内能完成的改稿，并在对话里指明具体后句未改。没有读到后文时不宣称已经全章核对。

<a id="rewrite-prose-examples"></a>

## 11. 18C 整体重写 · 声明、调用与回执（按定稿示意，非当前实发）

本节保留交付衔接调整前的八个示例。按已定机制区分准备、自检与交付的[第 17 节](#rewrite-prose-handoff)整体定稿。对应 [18C 工具级指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose)、[参数说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose-parameters)、[动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose-options)和[回执原文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose-feedback)。以下都是虚构的短稿，供核对定稿的模型声明和七字段回执，未在运行时部署。第五、六例前后相关，其余互相独立。实际请求只给当次可用分支，例中引用不是稳定编号。只允许交稿或只允许内部试写的示例只展示相应真实条件成立时的声明，应用不从自然语言猜测授权。回执的范围说明便于主创核对，实际处置由原件与授权决定。

### 11.1 正式章已选，直接交稿

作者要求把第五章从头到尾换成弟弟的视角重写，仍让姐姐留在岸上。已读全原章，本章只有一个实际正文场。保留关键取舍，允许主创试写或直接交稿。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n已选且已读全这一版，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》 · 正式章全文\"}\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n这次重写指定章的全部正式正文。原章在采用前保持不变。\n这次只填一份 body。正文里可以转场，不用按段落或情节另外建场。\n作者要看稿可直接交稿。只供自己推敲时才内部试写。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "body": {"type":"string","minLength":1,"description":"写出这一版重写后的全部正文，包含要保留的原句和所需换行。不交改动清单，不用“其余不变”代替原文，不夹带稿外说明。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"},{\"ref\":\"M2\",\"label\":\"第四章结尾 · 弟弟从未见过姐姐说谎\"}]"},
      "working_design_ref": {"type":"string","enum":["W1"],"description":"只选本次实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）[{\"ref\":\"W1\",\"label\":\"本章工作设计 · 从码头的告别写起\"}]"},
      "purpose": {"type":"string","enum":["draft","deliver"],"description":"deliver 交给作者。draft 只在内部试写，不传确认或答后字段。作者说“重写一版给我看看”用 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["body","used_materials","purpose"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "body": "姐姐从来不说谎。\n所以她把我推上船，说一会儿就来，我还替她在身旁留了个座。\n船离岸时，她仍站在系缆的石墩旁。我把手里的包袱往膝盖上挪了挪。",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D31",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "第五章《夜航》整章重写稿。采用后替换该章全部正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O31",
  "budget_after": null
}
```

### 11.2 指定手改版重写，同时改拟建章名

同章两版均确已读全且可以重写，均为拟建第六章。作者要沿发送过的手改版改题重写，保留原句“别把灯吹了。”，随稿决定是否入书，答后尚需处理另一项委托。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n只选作者指定的一版作为底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n这次重写所选未入书稿，沿原位置和原范围交出新版本。不要把它当成正式章。\n这次只填一份 body。正文里可以转场，不用按段落或情节另外建场。\n仅在作者还要一起改这份稿拟建的章名时才给新题。正式章名不在这里改。\n底稿所带的工作设计随稿保留。不要重抄设计引用。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["D2","H2"],"description":"原样选一个本次可整体重写的底稿引用。核对章、版本、手改和将来采用的范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《渡口》第二稿原件\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《渡口》第二稿 · 作者已提交手改版，保留这版的取舍\"}]"},
      "body": {"type":"string","minLength":1,"description":"写出这一版重写后的全部正文，包含要保留的原句和所需换行。不交改动清单，不用“其余不变”代替原文，不夹带稿外说明。"},
      "chapter_title": {"type":"string","minLength":1,"description":"只在重写时一起改这份拟建章稿的章名。保留原名就省略，不能用标题换章。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "target_ref": "H2",
  "chapter_title": "留灯",
  "body": "“别把灯吹了。”\n弟弟捂着灯罩上了船。\n隔着一层起雾的玻璃，姐姐的脸慢慢缩成了岸上那一点光。",
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D32",
      "position": "第一卷第五章之后",
      "scope": "整份拟建章稿的派生版",
      "production_write_performed": false,
      "chapter_title": "留灯",
      "revision_of": {
        "artifact_ref": "D2",
        "source": "作者手改版"
      },
      "confirmation": "registered",
      "question_ref": "Q32",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "沿第六章第二稿的作者手改版重写了整份稿。仍拟在第一卷第五章之后新建第六章，原件保留。本稿拟用章名从《渡口》改为《留灯》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O32",
  "budget_after": null
}
```

### 11.3 多个有正文的场，保留中间空场

07 已读全第五章及实际场序。本次给出的真实场引用为 S1 和 S3。第二场没有正文，表单中没有它的位置。仅示意本次可直接交给作者阅读的分支。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n已选且已读全这一版，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》 · 正式章全文，第二场为空\"}\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n这次重写指定章的全部正式正文。原章在采用前保持不变。\n这一章有多个实际正文场。按下列场逐一交齐，每场写完整。保留原场、次序和空位，不把全文放在一个场里。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "scene_replacements": {"type":"object","properties":{"S1":{"type":"string","minLength":1,"description":"第一场的完整新正文。原场起于码头告别。"},"S3":{"type":"string","minLength":1,"description":"第三场的完整新正文。原场起于渡船离岸。"}},"required":["S1","S3"],"additionalProperties":false,"description":"依次填写列出的全部正文场。每项只填该场完整新正文，保留场内换行。不要填空场、复制场名或添加场间分隔符。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["scene_replacements","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "scene_replacements": {
    "S1": "姐姐先把我的箱子扔上船。我只好跟着跳了上去。",
    "S3": "等我转过身，跳板已经抽走。她还站在岸上，朝我做了个拧紧箱扣的手势。"
  },
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D33",
      "position": "第五章《夜航》",
      "scope": "按原场替换整章",
      "production_write_performed": false,
      "sections": [
        {
          "ref": "S1",
          "changed": true
        },
        {
          "ref": "S3",
          "changed": true
        }
      ],
      "empty_positions_preserved": true,
      "summary": "第五章《夜航》整章重写稿。已按原顺序交齐2个有正文的场，保留空场和空位。整章一次决定，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O33",
  "budget_after": null
}
```

### 11.4 重写的是追加稿

原正式章 A 到“船开了。”为止。D3 是后来交出、至今未入书的追加稿 B。作者要重写 B 的全部内容。05 核位或读完 A 都不能替代对 B 的原件读取。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n只选作者指定的一版作为底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n只重写这份追加稿的全部新增内容。不要带上前面的正式正文，也不要在旧追加稿后再接一份。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["D3"],"description":"原样选一个本次可整体重写的底稿引用。核对章、版本、手改和将来采用的范围。可选底稿（数据）[{\"ref\":\"D3\",\"label\":\"第五章追加稿第一版 · 仅追加部分\"}]"},
      "body": {"type":"string","minLength":1,"description":"只写重写后的完整追加部分，包含仍要保留的新增文字。不要抄入已有正式正文。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "target_ref": "D3",
  "body": "我怕姐姐听不见，趴在船尾喊了两遍。她朝我扬了扬手里的钥匙，我这才想起自己忘了锁门。",
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D34",
      "position": "第五章《夜航》",
      "scope": "仅重写原追加部分",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D3"
      },
      "summary": "沿第五章追加稿第一版重写了整份追加内容。采用新版时只追加新版一次，原章正文未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O34",
  "budget_after": null
}
```

### 11.5 沿未采用的整章替换稿，先内部试写

D5 的原效果是替换第五章，已取得完整同版底稿。当前选择只供内部准备的合法组合。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n已选且已读全这一版，不传 target_ref。重写范围（数据）{\"label\":\"第五章整章替换稿第二版\"}\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n这次重写的是尚未采用的整章替换稿。沿这版重写，仍只提议替换原来那一章。\n这次只填一份 body。正文里可以转场，不用按段落或情节另外建场。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "body": {"type":"string","minLength":1,"description":"写出这一版重写后的全部正文，包含要保留的原句和所需换行。不交改动清单，不用“其余不变”代替原文，不夹带稿外说明。"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响重写的原文或取舍时先查证。"},
      "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试写，填 draft。尚未交给作者。"}
    },
    "required": ["body","used_materials","purpose"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "body": "开船前，我问姐姐还有多久。她低头把我的鞋带又系紧了一遍。\n直到汽笛响了，她才说：“够了。”",
  "used_materials": [],
  "purpose": "draft"
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I5",
      "position": "第五章《夜航》",
      "scope": "内部整章替换稿",
      "summary": "沿第五章整章替换稿第二版重写了整份替换稿。采用后仍替换第五章《夜航》正文，原章目前未改。已内部试写，未交稿、未发题、未入书。可用 draft_ref 读回或原样交出。"
    },
    "source_refs": [],
    "versions": {
      "I5": "v1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I5",
  "budget_after": null
}
```

### 11.6 同一委托内，原样交出试写结果

承接上例，此刻还原原目标和完整内容的条件仍然成立，作者需要看稿。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "本次只可原样交出已列出的内部重写稿。核对原底稿和范围，不重传正文或改题。核对回执中的版本、交付和确认状态。交付不等于入书。结果不明先查记录。",
  "input_schema": {
    "type": "object",
    "properties": {
      "draft_ref": {"type":"string","enum":["I5"],"description":"选本次已试写成功的重写稿，按原版本和范围原样交出。还要重写时先读全这版再选作底稿。可原样交出（数据）[{\"ref\":\"I5\",\"label\":\"第五章整章替换稿第二版的内部重写结果\"}]"},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["draft_ref","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "draft_ref": "I5",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D36",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D5"
      },
      "summary": "沿第五章整章替换稿第二版重写了整份替换稿。采用后仍替换第五章《夜航》正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O36",
  "budget_after": null
}
```

### 11.7 原文已收齐，补正交付选择

另一次完整重写因漏传是否请求确认而未交稿。原版本和依据未变，仅允许交给作者阅读。先有真实的失败回执，后有下列补正选项。

**原失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "invalid_tool_arguments",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": [
            "request_confirmation"
          ],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "invalid_tool_arguments",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
  "retryable": null,
  "observation_ref": "C1",
  "budget_after": null
}
```

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "本次只可补正尚未交出的重写稿。按回执补指定参数，不换底稿、不改内容、不重传正文。核对回执中的版本、交付和确认状态。交付不等于入书。结果不明先查记录。",
  "input_schema": {
    "type": "object",
    "properties": {
      "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补列明的字段。不换底稿，不改题，不重传正文。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第五章整章重写 · 只补 request_confirmation\"}]"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["correction_of","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D37",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "第五章《夜航》整章重写稿。采用后替换该章全部正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O37",
  "budget_after": null
}
```

### 11.8 正式章与拟建稿同时可选

两个版本都已读全。只有 D4 有随稿改名资格，选择 F5 时不能提交章名。作者选择的是正式章。该例与其他例子的版本和权限相互独立。

**当次声明**

```json
{
  "name": "rewrite_prose",
  "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n只选作者指定的一版作为底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n先看清每个版本标明的范围。整份追加稿只含追加内容，不能据此替换整章。\n这次只填一份 body。正文里可以转场，不用按段落或情节另外建场。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["F5","D4"],"description":"原样选一个本次可整体重写的底稿引用。核对章、版本、手改和将来采用的范围。可选底稿（数据）[{\"ref\":\"F5\",\"label\":\"第五章《夜航》正式章 · 单正文，采用后替换整章\"},{\"ref\":\"D4\",\"label\":\"拟建第六章《潮声》第一稿 · 可同时改拟建章名\"}]"},
      "body": {"type":"string","minLength":1,"description":"写出这一版重写后的全部正文，包含要保留的原句和所需换行。不交改动清单，不用“其余不变”代替原文，不夹带稿外说明。"},
      "chapter_title": {"type":"string","minLength":1,"description":"只在重写时一起改这份拟建章稿的章名。保留原名就省略，不能用标题换章。"},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M2"]},"uniqueItems":true,"description":"只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"第四章结尾 · 弟弟从未见过姐姐说谎\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次交稿只能填 false，不传 after_answer。"}
    },
    "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"target_ref":{"type":"string","enum":["F5"]}},"not":{"required":["chapter_title"]}},
      {"properties":{"target_ref":{"type":"string","enum":["D4"]}}}
    ]
  }
}
```

**调用参数**

```json
{
  "target_ref": "F5",
  "body": "“我在对岸等你。”姐姐说。\n我信了。整条江上只剩下这一条船，我也信了。",
  "used_materials": [
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**返回结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D38",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "第五章《夜航》整章重写稿。采用后替换该章全部正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O38",
  "budget_after": null
}
```

### 11.9 同一个“重写”动词的不同效果

| 委托 | 正确的可见结果 |
|---|---|
| “通读全章，重写最后一场，其他一字不动” | 沿 18B 只改原场。看完全文也没有获得改整章的委托 |
| “给我看看整章换成弟弟视角会有什么问题，先不动稿” | 先分析，不交重写稿。读原文和授权重写分别判断 |
| “用第一稿作底，吸收第三稿最后的做法，整份重写” | 只选第一稿作底，第三稿是参考。核实际依据和作者要保留的内容，不自动合并两稿 |
| “改完最后一句再补一段”，但局部修改引用失效 | 先恢复同一底稿和原范围。不能为绕过失败交一份全文替换 |
| “重写这章，第三场和第一场换个顺序，把空场也填上” | 指明结构变化和填空超出整体替换。不能把文字交换到其他场、偷偷删除空场或只交一半声称全部完成 |
| “第五章整章重写，别动第六章” | 写前核与实际已读后文的衔接，合成后只交第五章。发现第六章某句与新稿抵触，可以指出，不自动改它 |

<a id="format-prose-examples"></a>

## 12. 18D 只调分段 · 声明、调用与回执（按定稿示意，非当前实发）

本节保留交付衔接调整前的示例。准备、审读和交付的时序见[第 18 节调整稿](#format-prose-handoff)。对应 [18D 指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose)、[参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose-parameters)、[动态供给](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose-options)和[反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose-feedback)。四组声明及两组异常回执均为按定稿编写的虚构示例，展示不同条件，不能当成生产实发记录或作者授权。每例只给当次能用的参数和选项。左、右原文由 07 给出，应用核对具体版本和顺序。说明文字、章节编号和作者可见预览不由模型作为正文提交。

**第一例的读取和预览。** 主创首次通过 07 用 `{"chapter_seq":3,"formatting":true}` 读取。尚未读全时只传 `{"cursor":"〈上次的 next_cursor〉"}`。以下原文是同版单场的完整极短示例。

```text
她按下门铃。

屋里没有动静。“是我。”
门开了。
```

| 07 位置 | 左边摘录 | 右边摘录 | 当前换行数 | 主创的选择 |
|---|---|---|---:|---|
| f1 | 她按下门铃。 | 屋里没有动静。 | 2 | 设为 0，动作与反应连读 |
| f2 | 屋里没有动静。 | “是我。” | 0 | 设为 1，让对白另起一行 |
| f3 | “是我。” | 门开了。 | 1 | 设为 2，在开门前留一行空白 |
| f4 | 门开了。 | 章末 | 0 | 省略，原样保留 |

应用根据第一例计划得到的预览应为

```text
她按下门铃。屋里没有动静。
“是我。”

门开了。
```

第二例的另一章原文为「“别走。”她说。“别走。”这一次，他听见了。」两次对白之后的位置分别是 `f5` 和 `f7`，另有 `f6` 在“她说。”之后、`f8` 在章末。本例用独立短引用示意应用对同窗多章的位置映射，原句相同不自动同改。第三例在两个真实场内各有一个本次允许调整的位置。第四例独立使用第一例的原版。

### 12.1 已选章节，三处变化，只给作者看

“开头两句连起来，‘是我’单独一段，开门前空一行。” 已选第三章，读全这一版，允许交预览。只选要变的三个位置，未提交的 f4 原样保留。

**本次声明**

```json
{
  "name": "format_prose",
  "description": "只调整本书一章正式正文的分段和段间留白。你选换行位置，应用按原文生成只读预览，字句、标点和空格都保留。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时另按修改范围处理。不要用重写全文代替分段。\n先读全指定章的同一版正文，认准作者允许调整的范围。结合说话人、动作、视角和揭示时机判断哪里该停、哪里应连读。只报确实要改的位置和改后的换行数。不要提交正文。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第三章《门外》 · 当前正式版\"}\n从本次 read_chapter 返回的 formatting_boundaries 中选。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n没有所需位置时先核本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。\n其余位置按原样保留，不要逐处填写“保持不变”。\n按回执核对实际改动和未变处。预览已交付时，正式正文仍未改变。没有需要调整的地方就说明理由，不为交方案硬改。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "line_break_changes": {"type":"array","minItems":1,"uniqueItems":true,"description":"只列要调整的位置，每处一次。同一章的多处变化合在一起交。没有变化就不调用。","items":{"type":"object","properties":{"boundary_id":{"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。看清前后文字，不传句子、段号、字节位置或原文片段编号。"},"lines":{"type":"integer","enum":[0,1,2],"description":"填改后这里一共有几个换行。0 连在一起，1 另起一行，2 中间空一行。不要填增减量。"}},"required":["boundary_id","lines"],"additionalProperties":false}},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"只可填 deliver，交给作者看应用生成的分段预览。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只能交预览，填 false，不传 after_answer。"}
    },
    "required": ["line_break_changes","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f1",
      "lines": 0
    },
    {
      "boundary_id": "f2",
      "lines": 1
    },
    {
      "boundary_id": "f3",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应的七字段结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D41",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f1",
          "before_lines": 2,
          "after_lines": 0,
          "changed": true
        },
        {
          "boundary_id": "f2",
          "before_lines": 0,
          "after_lines": 1,
          "changed": true
        },
        {
          "boundary_id": "f3",
          "before_lines": 1,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的分段预览已交付。应用按原文调整了3处换行，字句、标点、空格和未选位置保持不变。未发确认题，正式正文未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O41",
  "budget_after": null
}
```

### 12.2 两章都读过，调整重复对白的第二处

这一轮还可以选第七章。实发声明将两章的可选值分开。主创按作者委托选择第七章的第二处“别走。”之后，依据一项已读节奏要求安排停顿，作者需要当场决定，答后还有核对工作。

**本次声明**

```json
{
  "name": "format_prose",
  "description": "只调整本书一章正式正文的分段和段间留白。你选换行位置，应用按原文生成只读预览，字句、标点和空格都保留。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时另按修改范围处理。不要用重写全文代替分段。\n先读全指定章的同一版正文，认准作者允许调整的范围。结合说话人、动作、视角和揭示时机判断哪里该停、哪里应连读。只报确实要改的位置和改后的换行数。不要提交正文。\n只选作者要调的那一章。一份方案只处理同一章、同一版。\n从本次 read_chapter 返回的 formatting_boundaries 中选。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n没有所需位置时先核本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。\n其余位置按原样保留，不要逐处填写“保持不变”。\n按回执核对实际改动和未变处。预览已交付时，正式正文仍未改变。没有需要调整的地方就说明理由，不为交方案硬改。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["F3","F7"],"description":"从已读全且允许分段的正式章中选一个引用。只用它对应的换行位置。可选章节（数据）[{\"ref\":\"F3\",\"label\":\"第三章《门外》 · 正式版\"},{\"ref\":\"F7\",\"label\":\"第七章《渡口》 · 正式版\"}]"},
      "line_break_changes": {"type":"array","minItems":1,"uniqueItems":true,"description":"只列要调整的位置，每处一次。同一章的多处变化合在一起交。没有变化就不调用。","items":{"type":"object","properties":{"boundary_id":{"type":"string","enum":["f1","f2","f3","f4","f5","f6","f7","f8"],"description":"原样选一个本次给出的换行位置引用。看清前后文字，不传句子、段号、字节位置或原文片段编号。"},"lines":{"type":"integer","enum":[0,1,2],"description":"填改后这里一共有几个换行。0 连在一起，1 另起一行，2 中间空一行。不要填增减量。"}},"required":["boundary_id","lines"],"additionalProperties":false}},
      "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选实际影响这次分段的有效材料，如作者的节奏要求。原文版本和换行位置由应用记录。没有另用材料填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"已读写作约束 · 让关键回应前的沉默独立成段\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"只可填 deliver，交给作者看应用生成的分段预览。"},
      "request_confirmation": {"type":"boolean","description":"false 只交预览供阅读。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核实、回应或继续创作，选 continue。只有作者点选后本次委托就完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["target_ref","line_break_changes","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"target_ref":{"type":"string","enum":["F3"]},"line_break_changes":{"items":{"properties":{"boundary_id":{"type":"string","enum":["f1","f2","f3","f4"]}}}}}},
      {"properties":{"target_ref":{"type":"string","enum":["F7"]},"line_break_changes":{"items":{"properties":{"boundary_id":{"type":"string","enum":["f5","f6","f7","f8"]}}}}}}
    ],
    "anyOf": [
      {"properties":{"request_confirmation":{"enum":[false]}},"not":{"required":["after_answer"]}},
      {"properties":{"request_confirmation":{"enum":[true]}},"required":["after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "target_ref": "F7",
  "line_break_changes": [
    {
      "boundary_id": "f7",
      "lines": 2
    }
  ],
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**对应的七字段结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D42",
      "position": "第七章《渡口》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f7",
          "before_lines": 0,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "question_ref": "Q42",
      "confirmation": "registered",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "第七章《渡口》的分段预览已交付。应用按原文调整了1处换行，字句、标点、空格和未选位置保持不变。确认题已登记，正在等作者回答。正式正文未改，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O42",
  "budget_after": null
}
```

### 12.3 多场只调指定范围，一处已经符合

第八章有两个正文场。这个例子假设本次能核对的允许范围只含两个场内位置，f9 当前已有一次换行，f10 原本是两次。主创多报了一个已经符合的目标，只有 f10 发生变化。两场之间的系统分隔不在选项内。

**本次声明**

```json
{
  "name": "format_prose",
  "description": "只调整本书一章正式正文的分段和段间留白。你选换行位置，应用按原文生成只读预览，字句、标点和空格都保留。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时另按修改范围处理。不要用重写全文代替分段。\n先读全指定章的同一版正文，认准作者允许调整的范围。结合说话人、动作、视角和揭示时机判断哪里该停、哪里应连读。只报确实要改的位置和改后的换行数。不要提交正文。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第八章《纸船》 · 当前正式版\"}\n从本次 read_chapter 返回的 formatting_boundaries 中选。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n只改本次允许的范围。读完全章也不要动范围外的换行。\n不同场内可分别选位置，不能改变场的顺序、合并场或删除场间分隔。\n其余位置按原样保留，不要逐处填写“保持不变”。\n按回执核对实际改动和未变处。预览已交付时，正式正文仍未改变。没有需要调整的地方就说明理由，不为交方案硬改。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "line_break_changes": {"type":"array","minItems":1,"uniqueItems":true,"description":"只列要调整的位置，每处一次。同一章的多处变化合在一起交。没有变化就不调用。","items":{"type":"object","properties":{"boundary_id":{"type":"string","enum":["f9","f10"],"description":"原样选一个本次给出的换行位置引用。看清前后文字，不传句子、段号、字节位置或原文片段编号。"},"lines":{"type":"integer","enum":[0,1,2],"description":"填改后这里一共有几个换行。0 连在一起，1 另起一行，2 中间空一行。不要填增减量。"}},"required":["boundary_id","lines"],"additionalProperties":false}},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"只可填 deliver，交给作者看应用生成的分段预览。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只能交预览，填 false，不传 after_answer。"}
    },
    "required": ["line_break_changes","used_materials","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f9",
      "lines": 1
    },
    {
      "boundary_id": "f10",
      "lines": 1
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应的七字段结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D43",
      "position": "第八章《纸船》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f9",
          "before_lines": 1,
          "after_lines": 1,
          "changed": false
        },
        {
          "boundary_id": "f10",
          "before_lines": 2,
          "after_lines": 1,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第八章《纸船》的分段预览已交付。应用按原文调整了1处换行，字句、标点、空格和未选位置保持不变。另有1处原本就符合要求，未改。未发确认题，正式正文未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O43",
  "budget_after": null
}
```

### 12.4 未绑定时只提供一个真实章节

已读全第三章。作者尚未通过实际选稿操作绑定目标。即使可用列表只有一项，也仍由主创选择。这次只把门开前改为空一行，问答允许当场决定，点选即可结束。

**本次声明**

```json
{
  "name": "format_prose",
  "description": "只调整本书一章正式正文的分段和段间留白。你选换行位置，应用按原文生成只读预览，字句、标点和空格都保留。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时另按修改范围处理。不要用重写全文代替分段。\n先读全指定章的同一版正文，认准作者允许调整的范围。结合说话人、动作、视角和揭示时机判断哪里该停、哪里应连读。只报确实要改的位置和改后的换行数。不要提交正文。\n只选作者要调的那一章。一份方案只处理同一章、同一版。\n从本次 read_chapter 返回的 formatting_boundaries 中选。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n其余位置按原样保留，不要逐处填写“保持不变”。\n按回执核对实际改动和未变处。预览已交付时，正式正文仍未改变。没有需要调整的地方就说明理由，不为交方案硬改。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "target_ref": {"type":"string","enum":["F3"],"description":"从已读全且允许分段的正式章中选一个引用。只用它对应的换行位置。可选章节（数据）[{\"ref\":\"F3\",\"label\":\"第三章《门外》 · 正式版\"}]"},
      "line_break_changes": {"type":"array","minItems":1,"uniqueItems":true,"description":"只列要调整的位置，每处一次。同一章的多处变化合在一起交。没有变化就不调用。","items":{"type":"object","properties":{"boundary_id":{"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。看清前后文字，不传句子、段号、字节位置或原文片段编号。"},"lines":{"type":"integer","enum":[0,1,2],"description":"填改后这里一共有几个换行。0 连在一起，1 另起一行，2 中间空一行。不要填增减量。"}},"required":["boundary_id","lines"],"additionalProperties":false}},
      "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"只可填 deliver，交给作者看应用生成的分段预览。"},
      "request_confirmation": {"type":"boolean","description":"false 只交预览供阅读。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核实、回应或继续创作，选 continue。只有作者点选后本次委托就完成，才选 finish。自由答复仍由你理解。"}
    },
    "required": ["target_ref","line_break_changes","used_materials","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"request_confirmation":{"enum":[false]}},"not":{"required":["after_answer"]}},
      {"properties":{"request_confirmation":{"enum":[true]}},"required":["after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "target_ref": "F3",
  "line_break_changes": [
    {
      "boundary_id": "f3",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "finish"
}
```

**对应的七字段结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D44",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f3",
          "before_lines": 1,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "question_ref": "Q44",
      "confirmation": "registered",
      "wait": "awaiting_author",
      "after_answer": "finish",
      "summary": "第三章《门外》的分段预览已交付。应用按原文调整了1处换行，字句、标点、空格和未选位置保持不变。确认题已登记，正在等作者回答。正式正文未改，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O44",
  "budget_after": null
}
```

### 12.5 两个不可交付的调用

沿第一例的原始底稿及其已给出的位置。位置编号本身合法仍须核对计划整体，不能把两项对象不同误当成引用不重复。无变化时原句和正式章都不改。

**同一位置报了两个值**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f2",
      "lines": 1
    },
    {
      "boundary_id": "f2",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "invalid_formatting_plan",
    "content": {
      "summary": "未生成分段预览，正式正文未改。第 1 项和第 2 项指向同一位置。每处只保留一个最终值。",
      "errors": [
        {
          "path": [
            "line_break_changes",
            1,
            "boundary_id"
          ],
          "rule": "duplicate"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "invalid_formatting_plan",
  "message": "未生成分段预览，正式正文未改。第 1 项和第 2 项指向同一位置。每处只保留一个最终值。",
  "retryable": null,
  "observation_ref": "O45",
  "budget_after": null
}
```

**原来就是一次换行**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f3",
      "lines": 1
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "formatting_no_change",
    "content": {
      "summary": "所选位置的换行已符合方案，没有实际变化。未生成新预览，正式正文未改。",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "formatting_no_change",
  "message": "所选位置的换行已符合方案，没有实际变化。未生成新预览，正式正文未改。",
  "retryable": null,
  "observation_ref": "O46",
  "budget_after": null
}
```

<a id="structure-tool-examples"></a>

## 13. 19 独立目录提案 · 声明、调用与回执（按定稿示意，非当前实发）

对应 [19 的指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure)、[参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#structure-tool-parameters)、[动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#structure-tool-options)与[反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#structure-tool-feedback)。以下声明是按定稿构造的假设状态，不能照抄到现行 `propose_structure/v4`。只显示与该例相关且可实际办理的分支，不能据作者的用词预先猜测、限制其他合法操作。除前两例外，各例相互独立。短引用与展示名只供辨识，实用时由同书当前结构与调用产生，不按示例编号推算。 配合一份章纲共同决定时，另按[已确认协作边界](2026-12-29-authoring-interaction-review.md#outline-directory-options)和[已定稿的交接文案](2026-12-29-authoring-interaction-review.md#outline-structure-words)。

**相同源目录的三个不同效果。** 第一卷原六个位置依次为《起雾》《江上》《旧港》、空位、《夜航》《回潮》。C3 是《旧港》，C6 是《回潮》，G3 指原第二、三章之间，E4 是第四空位。下表操作项均可用 §13.3 的同一声明表达。应用需要核实来源以及两个目标的真实资格。

| 托付意图 | 单项输入 | 预览中的顺序 |
|---|---|---|
| 《回潮》整章前移，原处不留位 | `{"op":"move","target_ref":"C6","at":"G3"}` | 起雾、江上、回潮、旧港、空位、夜航 |
| 把《回潮》放进第四空位，原处留空 | `{"op":"move_into","target_ref":"C6","into":"E4"}` | 起雾、江上、旧港、回潮、夜航、空位 |
| 只对调《旧港》和《回潮》 | `{"op":"swap","target_ref":"C6","other_ref":"C3"}` | 起雾、江上、回潮、空位、夜航、旧港 |

### 13.1 试排三个空位

第一卷已有五章。本次先在内部比较方案，尚未给作者看，也没有可供起稿的预留引用。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\nat 表示插入处。先核对所属卷或章以及两侧次序，不能拿空位代替。\n同一处要连留几个空位时只写一项，用 count 给出数量。\n作者要看目录方案就直接交付。只有自己还要推敲时才内部试排。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"type":"object","properties":{"op":{"type":"string","enum":["reserve"],"description":"每项只选一种本次可用的目录变化。预留空位，不建卷、章或场，也不取名。"},"kind":{"type":"string","enum":["chapter"],"description":"volume 是卷，chapter 是章，scene 是实际目录中的场。按要建立的层级选。"},"at":{"type":"string","enum":["G5"],"description":"选择要插入的位置，核对所属目录和前后关系。可插入位置（数据）[{\"ref\":\"G5\",\"label\":\"第一卷第五章之后，卷末\"}]"},"count":{"type":"integer","minimum":1,"description":"要连续留几个空位。一个时省略。"}},"required":["op","kind","at"],"additionalProperties":false},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["draft","deliver"],"description":"draft 只在内部试排。deliver 把方案交给作者。作者说“先排给我看看”用 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交目录预览。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对目录、回应或继续创作时选 continue。只有作者点选后本次委托就完成才选 finish。自由答复仍由你理解。"}
    },
    "required": ["operations","purpose"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "reserve",
      "kind": "chapter",
      "at": "G5",
      "count": 3
    }
  ],
  "purpose": "draft"
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_structure",
      "draft_ref": "I1",
      "preview": "拟在第一卷第五章之后预留3个空章位，不创建内容对象。",
      "changes": [
        {
          "before": "第一卷末尾 · 原第五章之后",
          "after": "同卷新增三个连续空章位，拟为全书第六至八章"
        }
      ],
      "production_write_performed": false,
      "summary": "拟在第一卷第五章之后预留3个空章位，不创建内容对象。目录已在内部试排，未交付、未占位、未改正式目录。原样交出可用 draft_ref。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O51",
  "budget_after": null
}
```

### 13.2 原样交出已试拟方案

同一运行和委托内，原试拟可完全还原。本例只开放交出它。作者想当场决定，答后还要处理原委托。只有实际独立交付的回执才能给出这里的可用预留引用。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "本次只能原样交出已列出的内部目录方案。核对所指版本，不另传操作。交付不改变正式目录，正式结果看采用回执。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "draft_ref": {"type":"string","enum":["I1"],"description":"选同一委托里已成功试排的方案，按原安排交付。不能当成正式卷章、空位或正文起稿引用。可复用方案（数据）[{\"ref\":\"I1\",\"label\":\"第一卷末预留三个空章位\"}]"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交目录预览。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对目录、回应或继续创作时选 continue。只有作者点选后本次委托就完成才选 finish。自由答复仍由你理解。"}
    },
    "required": ["draft_ref","purpose","request_confirmation"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "draft_ref": "I1",
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D52",
      "preview": "拟在第一卷第五章之后预留3个空章位，不创建内容对象。",
      "changes": [
        {
          "before": "第一卷末尾 · 原第五章之后",
          "after": "同卷新增三个连续空章位，拟为全书第六至八章"
        }
      ],
      "production_write_performed": false,
      "reserved_chapters": [
        {
          "ref": "R6",
          "label": "第一卷拟第6章 · 空位，待目录确认"
        },
        {
          "ref": "R7",
          "label": "第一卷拟第7章 · 空位，待目录确认"
        },
        {
          "ref": "R8",
          "label": "第一卷拟第8章 · 空位，待目录确认"
        }
      ],
      "question_ref": "Q52",
      "confirmation": "registered",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "拟在第一卷第五章之后预留3个空章位，不创建内容对象。三个位置可按返回的预留章位引用准备正文。该目录尚未生效，须先采用这份目录方案并核实空位，正文才能入书。目录方案已交付，确认题已登记，正在等作者回答。正式目录未改，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O52",
  "budget_after": null
}
```

### 13.3 挪到第三章之前

第一卷原有六个章位，第四个为空。作者要把《回潮》挪到《旧港》之前。原第三至第五个位置顺延，原第四空位变成第五空位。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\nat 在所列位置新插或移入一个位置，后续顺序可能改变。into 只填已有空位，不新增位置。两者只选一个。\n要把内容移进空位并留下原位用 move_into。连位置一起移、原处不留空位用 move。两个位置都已有内容且要对调用 swap。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"oneOf":[{"type":"object","properties":{"op":{"type":"string","enum":["move"],"description":"每项只选一种本次可用的目录变化。移动整个位置，已有内容及下属内容一起走，原处不留空位。"},"target_ref":{"type":"string","enum":["C6"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"},"at":{"type":"string","enum":["G3"],"description":"选择要插入的位置，核对所属目录和前后关系。可插入位置（数据）[{\"ref\":\"G3\",\"label\":\"第一卷原第二、三章之间\"}]"}},"required":["op","target_ref","at"],"additionalProperties":false},{"type":"object","properties":{"op":{"type":"string","enum":["swap"],"description":"每项只选一种本次可用的目录变化。交换两个已占位置上的内容。两个位置本身不动。"},"target_ref":{"type":"string","enum":["C6"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"},"other_ref":{"type":"string","enum":["C3"],"description":"选另一处已有内容的同层位置。不能选自身或空位。可交换目标（数据）[{\"ref\":\"C3\",\"label\":\"原第三章《旧港》· 第一卷，已在目录\"}]"}},"required":["op","target_ref","other_ref"],"additionalProperties":false},{"type":"object","properties":{"op":{"type":"string","enum":["move_into"],"description":"每项只选一种本次可用的目录变化。把现有内容移到一个已有空位，原位置变空，两处位置都保留。"},"target_ref":{"type":"string","enum":["C6"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"},"into":{"type":"string","enum":["E4"],"description":"只选已经留出、当前仍空着的同层位置。可填空位（数据）[{\"ref\":\"E4\",\"label\":\"第一卷原第四章位，空位\"}]"}},"required":["op","target_ref","into"],"additionalProperties":false}]},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只交目录预览，填 false，不传 after_answer。"}
    },
    "required": ["operations","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "move",
      "target_ref": "C6",
      "at": "G3"
    }
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D53",
      "preview": "拟把第一卷原第六章《回潮》移到原第三章《旧港》之前。原处不留空位，原第三至五章位依次后移一位。",
      "changes": [
        {
          "before": "第六章《回潮》",
          "after": "第三章《回潮》"
        },
        {
          "before": "第三章《旧港》",
          "after": "第四章《旧港》"
        },
        {
          "before": "第四章位空缺",
          "after": "第五章位空缺"
        },
        {
          "before": "第五章",
          "after": "第六章"
        }
      ],
      "production_write_performed": false,
      "summary": "拟把第一卷原第六章《回潮》移到原第三章《旧港》之前。原处不留空位，原第三至五章位依次后移一位。目录方案已交付供作者查看。未发确认题，正式目录未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O53",
  "budget_after": null
}
```

### 13.4 在已有空位新建一个有名字的章

可选择插入处 G3，也可使用已有空位 E4。作者只要在 E4 建名为《潮汐》的章节，暂不写正文。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\nat 在所列位置新插或移入一个位置，后续顺序可能改变。into 只填已有空位，不新增位置。两者只选一个。\n卷放在书下，章放在卷下，场放在章下。单纯留空没有建立对象，不能在空位下面安排子项。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"oneOf":[{"type":"object","properties":{"op":{"type":"string","enum":["create"],"description":"每项只选一种本次可用的目录变化。新建一个有名称的卷、章或场，插在新位置或填入已有空位，不写正文。"},"kind":{"type":"string","enum":["chapter"],"description":"volume 是卷，chapter 是章，scene 是实际目录中的场。按要建立的层级选。"},"at":{"type":"string","enum":["G3"],"description":"选择要插入的位置，核对所属目录和前后关系。可插入位置（数据）[{\"ref\":\"G3\",\"label\":\"第一卷原第二、三章之间\"}]"},"title":{"type":"string","minLength":1,"description":"填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。"}},"required":["op","kind","at","title"],"additionalProperties":false},{"type":"object","properties":{"op":{"type":"string","enum":["create"],"description":"每项只选一种本次可用的目录变化。新建一个有名称的卷、章或场，插在新位置或填入已有空位，不写正文。"},"kind":{"type":"string","enum":["chapter"],"description":"volume 是卷，chapter 是章，scene 是实际目录中的场。按要建立的层级选。"},"into":{"type":"string","enum":["E4"],"description":"只选已经留出、当前仍空着的同层位置。可填空位（数据）[{\"ref\":\"E4\",\"label\":\"第一卷原第四章位，空位\"}]"},"title":{"type":"string","minLength":1,"description":"填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。"}},"required":["op","kind","into","title"],"additionalProperties":false}]},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只交目录预览，填 false，不传 after_answer。"}
    },
    "required": ["operations","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "create",
      "kind": "chapter",
      "into": "E4",
      "title": "潮汐"
    }
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D54",
      "preview": "拟在第一卷第四章空位新建《潮汐》，不增加位置。",
      "changes": [
        {
          "before": "第四章空位",
          "after": "第四章《潮汐》，尚无正文"
        }
      ],
      "production_write_performed": false,
      "summary": "拟在第一卷第四章空位新建《潮汐》，不增加位置。目录方案已交付供作者查看。未发确认题，正式目录未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O54",
  "budget_after": null
}
```

### 13.5 新建卷并把已有章节移入

作者要求新增第二卷《北归》，先放一个有名字的新章，再把原第六章整体移过来，两件事一起决定。只写了一个新建卷的意图，不给拟建卷自编身份。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\nat 表示插入处。先核对所属卷或章以及两侧次序，不能拿空位代替。\n卷放在书下，章放在卷下，场放在章下。单纯留空没有建立对象，不能在空位下面安排子项。\n同一方案新建父级并排子项时，放在父级的 children 里。先留一个空卷位不能容纳章节。\n父级就是上面新建的对象。按列出的次序放入，不再选外部位置。\n多项按给出的顺序办理。引用始终指向原来那一项，不随改号换对象。能分别决定的独立安排分开交。\n跨卷移章或跨章移场时，核对移出和移入两处。卷带着章走，章带着场走。正文原字句不变，阅读顺序可能改变。\n作者要看目录方案就直接交付。只有自己还要推敲时才内部试排。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"type":"object","properties":{"op":{"type":"string","enum":["create"],"description":"每项只选一种本次可用的目录变化。新建一个有名称的卷、章或场，插在新位置或填入已有空位，不写正文。"},"kind":{"type":"string","enum":["volume"],"description":"volume 是卷，chapter 是章，scene 是实际目录中的场。按要建立的层级选。"},"at":{"type":"string","enum":["G2"],"description":"选择要插入的位置，核对所属目录和前后关系。可插入位置（数据）[{\"ref\":\"G2\",\"label\":\"在第一卷之后，书末新增卷位\"}]"},"title":{"type":"string","minLength":1,"description":"填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。"},"children":{"type":"array","minItems":1,"items":{"oneOf":[{"type":"object","properties":{"op":{"type":"string","enum":["create"],"description":"每项只选一种本次可用的目录变化。新建一个有名称的卷、章或场，插在新位置或填入已有空位，不写正文。"},"kind":{"type":"string","enum":["chapter"],"description":"volume 是卷，chapter 是章，scene 是实际目录中的场。按要建立的层级选。"},"title":{"type":"string","minLength":1,"description":"填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。"}},"required":["op","kind","title"],"additionalProperties":false},{"type":"object","properties":{"op":{"type":"string","enum":["move"],"description":"每项只选一种本次可用的目录变化。移动整个位置，已有内容及下属内容一起走，原处不留空位。"},"target_ref":{"type":"string","enum":["C6"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"}},"required":["op","target_ref"],"additionalProperties":false}]},"description":"只列这次新建的卷或章下面要一起安排的直接子项。按阅读顺序列出，无须重复填父级和插入位置。"}},"required":["op","kind","at","title"],"additionalProperties":false},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["draft","deliver"],"description":"draft 只在内部试排。deliver 把方案交给作者。作者说“先排给我看看”用 deliver。"},
      "request_confirmation": {"type":"boolean","description":"false 只交目录预览。确需作者当场决定是否采用时填 true，并给出 after_answer。不要重复发题。"},
      "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对目录、回应或继续创作时选 continue。只有作者点选后本次委托就完成才选 finish。自由答复仍由你理解。"}
    },
    "required": ["operations","purpose"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
      {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
    ]
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "create",
      "kind": "volume",
      "title": "北归",
      "at": "G2",
      "children": [
        {
          "op": "create",
          "kind": "chapter",
          "title": "离港"
        },
        {
          "op": "move",
          "target_ref": "C6"
        }
      ]
    }
  ],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "finish"
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D55",
      "preview": "拟在书末新建第二卷《北归》，卷首新建《离港》，再移入《回潮》。原第一卷不留空位。",
      "changes": [
        {
          "before": "书末只有第一卷",
          "after": "新增第二卷《北归》"
        },
        {
          "before": "无",
          "after": "第二卷第一章《离港》，无正文"
        },
        {
          "before": "第一卷第六章《回潮》",
          "after": "第二卷第二章《回潮》，原场与正文随章保留"
        }
      ],
      "production_write_performed": false,
      "question_ref": "Q55",
      "confirmation": "registered",
      "wait": "awaiting_author",
      "after_answer": "finish",
      "summary": "拟在书末新建第二卷《北归》，卷首新建《离港》，再移入《回潮》。原第一卷不留空位。目录方案已交付，确认题已登记，正在等作者回答。正式目录未改，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O55",
  "budget_after": null
}
```

### 13.6 放回原章并改名

同一安排要求把已暂时撤下的《北渡》放回原第四空位，并将它改名为《夜渡》。两个动作都指向同一对象，放回后不另找章号。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\ninto 表示填已有空位。原处有对象就不能覆盖，章或场还没写正文也算已有对象。\n多项按给出的顺序办理。引用始终指向原来那一项，不随改号换对象。能分别决定的独立安排分开交。\n单独调整正式卷章场的名称才用 rename。改未入书稿的拟建章名请沿那份稿件处理。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"oneOf":[{"type":"object","properties":{"op":{"type":"string","enum":["attach"],"description":"每项只选一种本次可用的目录变化。把已有但当前未挂在目录里的对象放回目录，不复制一份。"},"target_ref":{"type":"string","enum":["U8"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"U8\",\"label\":\"《北渡》· 已脱挂，原章节及正文仍在\"}]"},"into":{"type":"string","enum":["E4"],"description":"只选已经留出、当前仍空着的同层位置。可填空位（数据）[{\"ref\":\"E4\",\"label\":\"第一卷原第四章位，空位\"}]"}},"required":["op","target_ref","into"],"additionalProperties":false},{"type":"object","properties":{"op":{"type":"string","enum":["rename"],"description":"每项只选一种本次可用的目录变化。给已有卷、章或场改正式名称，位置不变。"},"target_ref":{"type":"string","enum":["U8","C6"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"U8\",\"label\":\"《北渡》· 已脱挂，原章节及正文仍在\"},{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"},"title":{"type":"string","minLength":1,"description":"填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。"}},"required":["op","target_ref","title"],"additionalProperties":false}]},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只交目录预览，填 false，不传 after_answer。"}
    },
    "required": ["operations","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "attach",
      "target_ref": "U8",
      "into": "E4"
    },
    {
      "op": "rename",
      "target_ref": "U8",
      "title": "夜渡"
    }
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D56",
      "preview": "拟把《北渡》放回第一卷第四章空位，并改名为《夜渡》。不增加位置，原有内容随对象保留。",
      "changes": [
        {
          "before": "《北渡》已撤出，第四章位留空",
          "after": "第一卷第四章《夜渡》，沿用原章对象及原文"
        }
      ],
      "production_write_performed": false,
      "summary": "拟把《北渡》放回第一卷第四章空位，并改名为《夜渡》。不增加位置，原有内容随对象保留。目录方案已交付供作者查看。未发确认题，正式目录未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O56",
  "budget_after": null
}
```

### 13.7 撤出已有章，明确保留空位

作者要让《回潮》先退出阅读顺序，保留第六章位置和原稿。只有空位 E4 能直接收掉，不能把 C6 交给 remove_empty。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\n撤出对象要说清原位置留空还是收掉。对象、正文和下属内容都保留，撤出后不再出现在当前阅读顺序里。\n只收空位用 remove_empty。已有对象即使没有正文，也要先分清是否要把整个对象撤出目录。\n只调整这一份方案里的目录关系。不能借目录操作拆并正文或永久删除内容。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"oneOf":[{"type":"object","properties":{"op":{"type":"string","enum":["detach"],"description":"每项只选一种本次可用的目录变化。把已有对象从当前目录撤出，保留对象及下属内容，明确原位如何处理。"},"target_ref":{"type":"string","enum":["C6"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"},"vacancy":{"type":"string","enum":["keep","close"],"description":"keep 撤出后原位留空。close 同时收掉原位，后续顺序前移。两者都保留原对象及其内容。"}},"required":["op","target_ref","vacancy"],"additionalProperties":false},{"type":"object","properties":{"op":{"type":"string","enum":["remove_empty"],"description":"每项只选一种本次可用的目录变化。只收掉一个确实没有对象的空位。已有章即使没写正文也不能这样收掉。"},"target_ref":{"type":"string","enum":["E4"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"E4\",\"label\":\"第一卷原第四章位，空位\"}]"}},"required":["op","target_ref"],"additionalProperties":false}]},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只交目录预览，填 false，不传 after_answer。"}
    },
    "required": ["operations","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "detach",
      "target_ref": "C6",
      "vacancy": "keep"
    }
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D57",
      "preview": "拟从第一卷第六章位置撤出《回潮》，原位留空。对象及下属内容保留，退出当前阅读顺序。",
      "changes": [
        {
          "before": "第六章《回潮》",
          "after": "第六章位空缺，原章移出阅读顺序，原场及稿件保留"
        }
      ],
      "production_write_performed": false,
      "summary": "拟从第一卷第六章位置撤出《回潮》，原位留空。对象及下属内容保留，退出当前阅读顺序。目录方案已交付供作者查看。未发确认题，正式目录未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O57",
  "budget_after": null
}
```

### 13.8 只改正式卷名

原第二卷存在且已读取。只改卷名，阅读顺序不变。这里展示只可交预览的声明。

**本次声明**

```json
{
  "name": "propose_structure",
  "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\n单独调整正式卷章场的名称才用 rename。改未入书稿的拟建章名请沿那份稿件处理。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
  "input_schema": {
    "type": "object",
    "properties": {
      "operations": {"type":"array","minItems":1,"items":{"type":"object","properties":{"op":{"type":"string","enum":["rename"],"description":"每项只选一种本次可用的目录变化。给已有卷、章或场改正式名称，位置不变。"},"target_ref":{"type":"string","enum":["V2"],"description":"原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"V2\",\"label\":\"第二卷《远岸》\"}]"},"title":{"type":"string","minLength":1,"description":"填写新对象的名称或本次要改用的新名称。只写名称，不用序号代替位置，不填正文。"}},"required":["op","target_ref","title"],"additionalProperties":false},"description":"按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"},
      "purpose": {"type":"string","enum":["deliver"],"description":"本次只可交给作者，填 deliver。"},
      "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只交目录预览，填 false，不传 after_answer。"}
    },
    "required": ["operations","purpose","request_confirmation"],
    "additionalProperties": false
  }
}
```

**调用参数**

```json
{
  "operations": [
    {
      "op": "rename",
      "target_ref": "V2",
      "title": "归途"
    }
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**实际效果的示意回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D58",
      "preview": "拟把第二卷《远岸》改名为《归途》。归属和顺序不变。",
      "changes": [
        {
          "before": "第二卷《远岸》",
          "after": "第二卷《归途》"
        }
      ],
      "production_write_performed": false,
      "summary": "拟把第二卷《远岸》改名为《归途》。归属和顺序不变。目录方案已交付供作者查看。未发确认题，正式目录未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O58",
  "budget_after": null
}
```

### 13.9 不能以目录替代其他委托

- 作者只问“把《回潮》提前，悬念会不会太早破掉”，先用已知原件讨论。若确实读到原第五章才交代钥匙来源，可以指出第三章先拿钥匙的后果。可以有意制造悬念，不凭目录认定因果错误。作者明确要试排才为独立目录方案使用 19，不把分析改写成正式目录。
- 作者要直接写新卷第一章，沿 17 新卷首章的合法选项随稿交付。作者要求只建新卷《北归》供日后创作，沿 19。作者要的是卷纲或分章构想，沿 03B。空章位没有题名，创建命名章需要题名但不写正文。作者只要调整一份未入书新章稿的题名，由 18B 在真实稿件上处理。
- §13.3 原第二、三章之间被插入其他章时，原插入条件改变。本次不继续按原显示号执行。示意反馈为“未交付，正式目录未改。原第二、三章的相邻关系已经变化。请重新核对两侧和归属，不能自动改放到别处。”真实处置已成功的，回查原回执，不能重复移动。
- §13.7 原位也要收掉时，主创必须明确给出 `vacancy="close"`。只想收掉原空位则在同例中选 `{"op":"remove_empty","target_ref":"E4"}`。仅有“删掉这章”且无法确定作者要移出阅读、是否留位或永久删除时，先澄清实际效果，不用 `remove_empty` 或 `detach` 猜测。
- 同一试拟引用只可在原委托内原样交付，无效后不能换用名称相同的试拟。§13.2 的 R6–R8 只在明确返回的合法条件下用于 17 拟稿，不能用于其他目录操作，不把 D52 当父卷。目录未被采用，不能把对应正文写入。目录已采用，核实正式空位的实际身份后才能继续。若该方案已舍弃或位置另有占用，先查变化，不能重建同号位置。

<a id="write-new-prose-handoff"></a>

## 14. 17 号独立起稿接入交前自检（2026-12-29 作者确认整体定稿）

**一次请求交稿，先看实际成稿，应用沿原请求交出审过的版本。** 作者说“接第五章写第六章，先给我看看”，主创直接用 `write_new_prose` 的 `deliver`。不用先试写、再原样转交。作者只会看到实际交出的稿。主创仍要核实作出的选择有没有接住人物的处境、前文承诺和作者新方向。

[原文](#new-prose-words) · [动态字段与位置](#new-prose-choices) · [反馈全文](#new-prose-receipts) · [七个场景的声明、实参与结果](#new-prose-requests) · [任务与验证](#new-prose-checks)

| 层次 | 范围 |
|---|---|
| 已定 | [17 原职责与输入](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)、[四项原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)、[写前章位](#prewriting-position)、[04、05 与 17 的题名](#title-timing)、[交付衔接方案 C](2026-12-29-pre-delivery-self-review.md#review-delivery)。新增检查由同一主创用[自检工具](2026-12-29-pre-delivery-self-review.md#review-instructions)交回，不交给后台 |
| 当前 | 主检出 `e24314b7` 仍由 [ProseInput](../../../apps/novel_application/lib/novel_application/prose_input.ex#L558-L600) 区分试写与交付，[AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1349-L1489) 准备原件及回执，[会话保存成功后发布](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1378-L1442)。已有[试稿恢复](../../../apps/novel_application/lib/novel_application/session_history.ex#L349-L396)、[原交付回执识别](../../../apps/novel_application/lib/novel_application/session_history.ex#L435-L492)和[失败补正](../../../apps/novel_application/lib/novel_application/prose_correction.ex#L37-L66)。尚未切换独立 17 和交前自检 |
| 已定 | 保留原 12 个可能出现的字段、三种互斥输入和首次交稿选择。调整模型看到的用途、阶段提示、动态开放与结果发生时机。沿现有 `data.content.status` 用 `prepared` 表示 17 已准备待交，配合本工具名区分 04 的工作设计。该值不新增调用参数、操作资格或独立状态表 |

<a id="new-prose-words"></a>

### 14.1 模型收到的工具说明

以下以可起新稿且可请求交付为例。标题、条件、示例和应用核准规则不发给模型。四段用换行组装为一次 `description`。操作方法之后只插入有用的条件句。各字段自己的说明只放在 `parameters` 中。

**能力用途**

> 为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。

**使用条件**

> 开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。

**操作方法**

> 先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。

**参数及结果解释**

> “已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。

**操作方法后按条件追加的原文。** 先给已选或待选其中一句，再依次给本次有效的提示。只给试写时，用“内部试写只供本次工作使用，未交稿、未发题、未入书。结果不明先查记录。”替换结果段，不暗示本次能够交给作者。已选择或用途仅有一个合法值时，仍按原契约区分哪些字段省略、哪些选项须明确传入。

| 条件 | 发送原文 |
|---|---|
| 位置已选且仍有效 | 已选位置，直接沿用，不传 target（数据）〈已选位置及题名状态〉 |
| 尚未选定 | 从本次可写位置中选一处。即使只有一处，也要核对是否符合作者委托。 |
| 当前能用 05 核位 | 要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。 |
| 空章或空场 | 只填所选空章或空场，沿用原名，保留其他正文。 |
| 有合资格独立备选位置 | 该位置已有稿件。只有作者明确要独立备选时才另起一版，原稿保留。 |
| 多份只供比较 | 作者只要比较时，各稿分别请求交付，不逐份请求采用。 |
| 同时有原样交付入口 | 原样交出已试好的内部新稿，选 draft_ref，不重写正文。 |
| 同时有补正入口 | 补正失败调用，选 correction_of，只补回执指定的字段。 |

混合多个位置时，空场、备选等不同条件只写进对应选项标签，不能让其中一项的限制变成对所有位置的命令。应用不根据作者原话中的关键词筛掉合法分支，也不让主创到处试工具猜资格。

若新写同时有原样交付或补正分支，追加“〈本次实际提供的互斥键〉只选一个。” 例如“body、draft_ref、correction_of 只选一个。” 缺少的键和分支都不列。只给原样交付和补正时使用下列合并短文，不重复这句。

**没有新写分支时的专用短文。** 只发实际可办的一段，替代以上新写说明及位置提示。

仅原样交出内部新稿

```text
本次只可原样交出已列出的内部新稿。选准稿件，沿用原位置、题名和正文，不重传正文。要改内容就沿稿修改。
“已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。
```

仅补正原交付请求

```text
本次只补正未办成的原调用。选失败回执给出的引用，只补列出的字段，不换位置、不改内容、不重传正文。
“已准备”还没交稿。按提示自检，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿。交稿不等于入书。结果不明先查记录。
```

原样交付与补正都可选

```text
原样交出内部新稿选 draft_ref。补正失败的原调用选 correction_of。只用一种，不换稿、不重传正文。
按回执区分内部试写和待交稿。待交稿按提示自检，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿。交稿不等于入书。结果不明先查记录。
```

只补正且原调用尚未选择用途时，首行沿用补正短文，按实际可办用途换用最后一行。可试写也可请求交付用“按回执区分内部试写和待交稿。待交稿按提示自检，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿。交稿不等于入书。结果不明先查记录。” 仅能试写用“内部试写只供本次工作使用，未交稿、未发题、未入书。结果不明先查记录。” 只能请求交付用上面的补正结果句。没有可办分支不提供工具。

<a id="new-prose-choices"></a>

### 14.2 参数说明与动态可选项

**一次只处理一份稿，三种输入只选一种。** 用内容字段直接区分，不新增 `mode`。

| 这次要做什么 | 实际输入 | 不得混用 |
|---|---|---|
| 独立写正文 | `body`、`used_materials`、`purpose`，再加当前必需的位置、题名和交付选择。有实际沿用才选同章设计 | 不传 `draft_ref`、`correction_of`、修改项或自检表 |
| 已有内部新稿原样请求交付 | `draft_ref`、`used_materials`、`purpose=deliver`、`request_confirmation`，确需确认时加 `after_answer` | 沿用原位置、题名、正文和成立的依据。不传 `target`、正文、题名、设计或修改项。只认本工具同一工作内合格的内部新稿，不接续稿或重写稿 |
| 纠正失败调用 | `correction_of` 和本次失败回执允许且需要补的字段 | 不改写内容、换目标或借补正改变已明确的用途。必须能核实完整原文、原目标、实际依据及确实未交付 |

| 字段 | 条件与类型 | 发送原文 |
|---|---|---|
| `target` | 新写且未选位时必填。一个已给正整数或字符串值 | 只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）〈位置〉 |
| `chapter_title` | 新章还须定题时必填，非空文本 | 填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。 |
| `volume_title` | 本次新建卷且还需拟名时必填，非空文本 | 填写这次新建卷的卷名。作者指定时照用，未指定时自行拟名。 |
| `scene_title` | 仅新建场确有独立命名需要且支持时可填 | 只在确需给新场命名时填写。正文里的场景切换不必逐一命名。 |
| `body` | 新写必填，完整非空正文，单份 | 写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。 |
| `used_materials` | 新写、原样交付必填，材料短引用数组，去重。补正只在获准时传 | 只选本稿实际用到的材料短引用，包括影响写法的取舍和留白。仅定位或只读未用的不选。没有用到才填 []。本次可选材料（数据）〈材料〉 |
| `working_design_ref` | 可选，仅本次同一拟写章实际可用的一份 04 设计 | 只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）〈设计〉 |
| `purpose` | 新写必填，合法枚举 `deliver`、`draft`。原样交付只给前者 | 作者要看稿，哪怕只说“先写一版给我看”，也选 deliver。仅供自己推敲时选 draft，不传确认或答后字段。 |
| `request_confirmation` | `deliver` 必填布尔值。`draft` 禁止 | 只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。 |
| `after_answer` | 仅确认选择为 `true` 时必填。`continue` 或 `finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 仅原样交付时必填，限当前给出的内部新稿 | 选择本次已试好的内部新稿，原样请求交付。不要重传正文或位置。可用内部稿（数据）〈内部稿〉 |
| `correction_of` | 仅补正时必填，限当次真实失败回执的选项 | 选择失败回执给出的 correction_ref，只补对应字段。不要重传正文或换稿。可补正项（数据）〈补正项〉 |

**本次只给一处可写位置也不替主创选稿。** 选位数据用值和可辨标签。下表中各行是独立条件，同一目标只给一种表示。由 Application 用真实目录和已有选择绑定作品、会话、运行、委托、位置、版本和限权。主创不传内部 ID、哈希、章位结构对象、临时检查号或是否允许发布。

| 情形 | 可见值与标识示例 | 字段如何变化 |
|---|---|---|
| 已有真实定位回执或明确绑定 | 已选第一卷《渡口》第六章，暂名《渡船》 | 去掉 `target`。暂名仍传 `chapter_title`。已绑定并告知的确定题名不重填 |
| 空书开篇 | `"opening"`　新建首卷和第一章 | 只填尚需拟定的卷名、章名 |
| 顺写、跳写、已核具体章号 | `6`　第一卷第五章之后新建全书第六章 | 按本次给出的正整数填写。仅有目标章号但不具备合法落点时不给这个选项 |
| 已核接续点 | `"next"`　第一卷卷末，接第五章新写一章 | 只在确有该位置时给。不是给第五章补结尾。不再为同处并列给 `6` |
| 两章间插章 | `"T5"`　在同卷原第五和第六章之间插章 | 只选这个值。未列出时按 05 的 `for_operation=write_new_prose` 核位，取得有效选择后省去 `target`，不在 17 填两侧章号 |
| 目录空位 | `"T6"`　已排顺序，尚未建章 | 复用目录空位，按需拟章名 |
| 合资格预留章位 | `"R6"`　已交付的目录提案预留，尚待决定 | 限本会话真实结构提案回执，保留依赖及原有效范围。私下试拟目录不生成此资格，交正文不等于目录已生效 |
| 既有空卷 | `"T7"`　沿用第二卷《返航》写首章 | 不给 `volume_title`，按需拟章名 |
| 书末新卷 | `"T8"`　第二卷后新建第三卷并写首章 | 按需给卷名、章名 |
| 已有空章 | `"T2"`　第一卷已有第六章《最后一班船》，正式原件为空 | 沿用章名、身份，不另建同号章。仍须有实际正式原件和版本依据 |
| 章内已有空场 | `"T3"`　已有第七章《靠岸》，只填第二场 | 沿用原章、原场名称。交前看完整章内效果，不重抄或改其他场 |
| 独立备选 | `"T9"`　同一拟写位置已有一稿，另起独立备选 | 主创按作者委托判断是否真要另一份。保留原稿及手改，不能借此覆盖正式正文或改投受阻修订 |

**场名的边界。** [现有创建规则](../../../apps/novel_domain/lib/novel_domain/prose_creation.ex#L9-L35)允许部分新建目标带场名，`existing_scene` 不接受改名。已定 17 进一步按实际需要裁剪。普通新章省略 `scene_title`。即使开篇有两次叙事转场，也不为它们增设字段。只有确实新建场且独立场名有用时才给 `scene_title` 可选非空文本。例如主创按已明确的要求填“码头送别”。04 用来辨认构思的场景短称不自动成为场名。

作者只在自然对话中给出题名时，主创按原话填写。04 暂名、章纲题名和参考章名不能代替已确定且已绑定的名称。若作者所指与已绑定对象不符，先核位或核对原件。已有空章、空场的原名不能在这里更换。位置和取材彼此独立。没有实际可用位置时不提前接收一篇正文。按需查 05、07、25A、25B，不强制作者确认技术位置。

**条件性字段原文。** 只在对应字段上使用，选项数据沿实际供给列一次。选项的标识、版本和短说明由应用提供。〈…〉在实发前替换，不把占位符交给主创。

| 适用情况 | 发送原文 |
|---|---|
| 新写无可选材料，数组上限为 0 | 本次没有可选材料。独立创作填 []。要依据已有内容写时，先取得可用原件。 |
| 原样交付，有新增材料可选 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交付，无新增材料可选 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 仅请求交付 | 本次只可填 deliver，请求交给作者。 |
| 仅内部试写 | 本次只供内部试写，填 draft，不传确认或答后字段。 |
| 不能合法随稿确认，布尔值仅 `false` | 本次只可填 false，不传 after_answer。 |
| 补用途，有两种选择 | 补 purpose。仅内部试写填 draft，不传确认字段。要给作者看填 deliver，同时补齐本次交付选择。 |
| 只补确认选择，两种均可用 | 只补交付选择。只看稿填 false，省略 after_answer。随稿确认填 true 并给出 after_answer。 |
| 已要求确认，答后安排有误 | 仍需随稿确认时补 after_answer。改为只看稿就填 request_confirmation=false，省略 after_answer。 |
| 重报取材 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |
| 重报取材但当前没有合法材料 | 只补本稿的取材选择。本次没有可选材料，确实未取材才填 []。 |
| 原位置独立可核，回执明确允许补 `target` | 只补回这份原稿已经核实的位置。位置已变时不要补正。可补位置（数据）〈原位置唯一值〉 |

**应用执行，不作为主创指令。** `draft` 不给两个确认字段。`deliver` 只供阅读时要求 `false` 且省略 `after_answer`，合法随稿确认才给 `true` 和答后选项。已有等待、同题已登记、只供比较或不能合法等待时按已定问答资格处理，不把失败的确认请求默认降成只交稿。未实际取得的材料、不能复原的试稿和补正、其他会话的临时资格不供选。不得删掉真实取材来通过校验，设计已绑定的依据不用重抄，自检 `refs` 也不会自动进入取材。多分支同一次声明按各自必填、互斥、对象与组合核对，不接受多余字段。正文按作者提供或实际生成的原字、空白和换行处理，不硬设篇幅下限，不增加剧情配额。

<a id="new-prose-receipts"></a>

### 14.3 结果反馈原文

**先看是谁在说什么。** 一次 17 调用只有一个配对的原生结果。新写、原样转交或补正成功按恢复后的用途分流。原交付请求进入待检时不产生可供作者选择的交付原件或确认题。自检工具只收判断。实际提交后，应用才在原会话发布交付，并在需要继续工作时给主创真实结果，不改写第一条工具回执。作者无需看到内部步骤和自检表。

**第一类　17 本次调用的结果。** 复用 `ok`、`data`、`error_code`、`message`、`retryable`、`observation_ref`、`budget_after` 七项。按[已定回执规则](2026-12-29-transactions-and-receipts.md#receipts)读 `data.content.summary` 和对应事实。`ok=true` 可以只说明准备成功。〈位置〉必须能辨别卷、章、题名、空场、插入位置或备选稿。只需附本次有用的结构预览、实际工作设计和已核来源，不复述正文。结构预览不能证明已经建章。

| 实际情况 | `summary` 原文或组合句 |
|---|---|
| 内部试写成功 | 〈位置〉已内部试写，尚未请求交付。 |
| 内部稿可以继续查阅或转交 | 需要核对时读这份内部稿。原样给作者看时用 draft_ref，不重传正文。 |
| 请求交付，已形成待交版 | 〈位置〉已准备，尚未交稿。 |
| 按内部新稿原样准备 | 〈位置〉已按所选内部稿原样准备，尚未交稿。 |
| 沿原调用补正成功 | 〈已补齐的实际字段〉已补齐。 |
| 已明确选择随稿确认 | 已保留随稿确认要求，当前未发题。 |
| 待交版需要初次检查 | 请审读这版完整章稿并提交自检，不要重复交稿。 |
| 首次填现有空场 | 请连同本章其他原文审读，仍只交所选空场的内容。 |
| 本次同版检查已有部分结果 | 沿用仍有效的判断，只补本次待核内容，无需重交正文。 |
| 该版所需检查已核实 | 这版所需检查已齐，正在核实原交付请求，无需重交。 |
| 核到同一次交付已经提交 | 本次没有再次交稿。沿原交付记录核对当前状态。 |

试写只给当前合法的 `draft_ref` 和版本，不能据此询问正式采用。待交只给实际位置和已准备的事实，建议用 `tool=write_new_prose`、`status=prepared`，不供可再次转交的 `draft_ref`、`correction_ref`、`artifact_ref`、`question_ref` 或等待引用。只有在确定未写入时才给 `production_write_performed=false`。原调用已办时恢复原件及当前事实，不重新退回待检。补正成功的前缀按实际修复内容写，后接试写或待交结果，不能把补正当成公开发布。

**第二类　缺口、失败和补正。** 以下文字按实际条件选用。本次未交且内部试写也未成立时，依本次真实意图用“未形成内部稿。”替换交稿失败前缀。已确认原件已交或结果未知时不得使用“未交稿”模板。只在确有合法后续入口时给该工具或引用。字段问题沿 `errors` 给准确路径和原因，一次列齐本次可修项。

| 条件 | 原文 |
|---|---|
| 可沿原调用补正 | 未交稿、未发题、未入书。〈具体问题〉用 correction_of 引用本回执，只补〈字段和选择〉，不重传正文。 |
| 原稿完整，只漏确认选择，且仅可供读 | 未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。 |
| 只看稿却多传答后安排 | 已选只看稿，请省略 after_answer。 |
| 选择随稿确认却未说明答后安排 | 请求随稿确认时还要填 after_answer。答后仍有工作选 continue，点选后本次委托就全部完成才选 finish。 |
| 既传原文又选内部稿 | body 和 draft_ref 只能选一种。原样用内部稿就不重传正文，要改它请沿稿修订。 |
| 试写夹带确认字段 | 内部试写不传 request_confirmation 或 after_answer。 |
| 没有该位置，且可核位 | 未交稿。〈所需位置〉不在本次可写位置中。先用 read_structure 核位，不改投其他位置。 |
| 位置不明 | 未交稿。〈待核位置〉尚不能确定。请核对〈可用查证入口〉，不要根据最近读过的章推算。 |
| 已选位又多传位置 | 已选〈位置〉。请省略 target。要换位置先重新核位。 |
| 缺空章或空场实际原件 | 未交稿。先读〈章或场〉的正式原件，确认目标确实没有正文。 |
| 原位置已有正式正文 | 未交稿。〈位置〉已有正文。要接着写、局部修改或整体重写，先读准指定版本，沿稿处理。 |
| 作者所指是已有交付稿 | 未交稿。要改〈所指稿件〉，先核对指定原件或已提交手改版，沿稿处理。 |
| 位置或底稿失效 | 未交稿。〈原位置及变化〉请先重新核位。原文可用范围见本次回执，不自动顺延或改投。 |
| 题名或正文不全 | 未交稿。〈字段及具体问题〉请按本次要求提供完整的新稿。 |
| 取材或设计不可用 | 未交稿。〈引用及原因〉请先核对〈所需原件〉，不要删掉真实取材来通过。 |
| 试稿或失败调用不能还原 | 未交稿。〈引用〉不能复用。〈原因〉请先查原调用和回执，不换用最近一稿。 |
| 同批结果还没回来 | 未执行。先取得〈所需结果〉的实际回执，再使用其中可用的引用。 |
| 同份请求已有待交稿 | 〈位置〉已经准备，尚未交稿。请沿原待交版继续，不要重复起稿。 |
| 当前没有可办分支 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读。 |
| 仅供讨论 | 本次只可查阅或在对话中回应，不要交稿或登记。 |
| 其他参数错误 | 未执行。请按本次工具声明修正〈字段路径和原因〉，数组下标从零开始。 |
| 交付结果未知，有实际查法 | 本次交付结果待核。先回查原调用和交付记录，查明前不要重交或重复发题。 |

**仅对合资格的失败提供补正引用。** 必须已有配对的完整原文，原交付确实没办成、没有待检操作正在接续、原位置和必要依据仍可核准。遗漏用途可明确补，已明确的用途不能改变。可一并补齐获准的确认组合、完整取材选择和能独立核实的原位置表达。只补最新回执明确允许的内容。若此前 `false` 多带了答后安排，沿允许的补正明确 `false` 并省略 `after_answer`。缺正文、要换位置、想改题文或资格已变时，不能借补正改稿。输入不合法只指出指向真实原因的字段，不返回另一分支的必填项。

**第三类　17 的工作已经转入检查与修订。** 这些提示来自当前稿件、可用能力或[自检回执](2026-12-29-pre-delivery-self-review.md#self-check-replies)，按真实条件择一，不给原来的 17 再返回一次结果。没有可用的新操作时不提示调用。重复出现的说明只保留一份。

| 条件 | 原文示例 |
|---|---|
| 待交正文分多页，确有缺口 | 这版章末尚未提供。请沿本次续读入口补齐，不能把缺页当作缺少外部依据。 |
| 尚缺检查判断 | 这版还缺 E25 场内信息差。只补这一项，不要重交正文。 |
| 待交新稿一处要改，已有合法沿稿位置 | 仍在处理第六章《最后一班船》。请沿本版修改指定处，原交稿选择已保留，无需重新起稿。 |
| 作者改变要求 | 原待交稿尚未交出。请先对照作者最新要求，核对仍适用的内容。 |
| 两轮已用完，仍有明确违反要求的地方 | 最后复核已收。停止自主改写，不能把这版当作完成稿交付。按已核结果说明完成了什么、还有哪里受到影响。 |
| 无结果可查或连接已中断 | 应用尚未核实原提交的结果。保留当前稿件，不重复交稿。 |

17 不兼作待交版修改入口。沿稿追加、局改或整体重写分别用当次合法的 18A、18B、18C，按[待交自修分工](2026-12-29-pre-delivery-self-review.md#handoff-revision)核范围和轮次。18D 仍限合资格的正式章分段。待交稿需要修正时，若确属同一唯一有效请求，应用带回原交付选择。主创不再为这一稿选 `purpose` 或答后安排。没有唯一所指或作者改意时不能沿用。自检的 `refs` 不直接授予修改资格。已准备、在修订、已自检但待交及结果未明时，都不为同一请求继续给 17 的重写、转交或补正选项。另一份独立合法委托或作者明确要的备选可分别办理。 本次独立新写的内容确需整份自修时，按[已定权限与交接说明](#new-prose-rewrite)处理。

**第四类　实际交付的反馈。** 由应用提交会话交付后，沿原对话展示作者可读原件。若主创仍有工作，随当前稿件和应用事实更新给对应结果。以下为结果正文，沿应用事实提供，不给原调用追加第二条工具消息。没有后续工作或正在等待时，不为展示反馈额外请求模型。

| 真实效果 | 原文 |
|---|---|
| 只交给作者看 | 〈位置〉已交稿，作者可读。未发确认题，未入书。 |
| 确认已登记且正在等答 | 〈位置〉已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交稿、明确未成题 | 〈位置〉已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 已成题、等待还未核准 | 〈位置〉已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 已交稿、确认状态未知 | 〈位置〉已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |
| 同笔保存已回滚 | 这次交付没有保存，随稿确认也未成立。已保存的自检判断保留。请先核实原交付能否接续，不要重交正文。 |

只有真实提交才给 `status=delivered` 和本次合资格的 `artifact_ref`。题已登记才给 `question_ref`、`confirmation=registered` 与实际 `after_answer`，实际等待才给 `wait=awaiting_author`。只在已知时说明未入书。正文已交、题明确未成且仍需确认时沿 23B 补题，不能借 17 重交。只看稿时不给采用问题。正式处置沿 27A、27B 和原有授权机制。已办、明确未办和未知分开，不能用 `retryable`、一段相同文字或没有看到回执决定再交一份。无真实反馈时不给假工具结果。

<a id="new-prose-requests"></a>

### 14.4 七个请求时点的工具原文

对照[原七个示例](#new-prose-examples)，沿用原来相同的写作输入。下列为拟发送的 Chat 形式，`tools[]` 中只截取本工具的完整一项。`description` 中的换行与转义按实际 JSON 显示。除第 4、5 例接续外，各例彼此独立。示例正文短，只说明参数和时序。每个位置和资格均假设已从真实来源核准。

**阅读方式。** 声明是发给主创的内容。实参来自主创，不预填答案。17 的配对回执只有一个，随后按需进入[同版原文、检查及自修](2026-12-29-pre-delivery-self-review.md#handoff-paths)。各例后列的交付事实均假设相应同版判断已齐、未解事项已按规则处理，应用按原操作取得了真实交付。示意中列出可供后续使用的事实内容，不追加第二个 `role=tool`，不生成虚构的调用号。不向正在等答的主创另发一轮。后续确认效果与原交付按实际状态分别查证。

<a id="new-prose-request-1"></a>

#### 14.4.1 顺写新章，选择位置并拟名

只有数字 6 这一个选项，尚未选定。主创用到前章承诺与暂不揭露身份的取舍。作者要先看一稿。

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对是否符合作者委托。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n“已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {"type":"integer","enum":[6],"description":"只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":6,\"label\":\"第一卷《渡口》· 第五章《夜航》之后新建全书第六章，需拟章名\"}]"},
        "chapter_title": {"type":"string","minLength":1,"description":"填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"},
        "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选本稿实际用到的材料短引用，包括影响写法的取舍和留白。仅定位或只读未用的不选。没有用到才填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"},
        "purpose": {"type":"string","enum":["deliver","draft"],"description":"作者要看稿，哪怕只说“先写一版给我看”，也选 deliver。仅供自己推敲时选 draft，不传确认或答后字段。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["target","chapter_title","body","used_materials","purpose"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target": 6,
  "chapter_title": "最后一班船",
  "body": "她把两张船票都塞进弟弟手里。\n“姐，你呢？”\n她替他拢好衣领，往跳板下退了一步。",
  "used_materials": ["M1", "M2"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O1",
  "budget_after": null
}
```

**满足交付条件并实际提交后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D1",
  "position": "第一卷《渡口》拟建第六章《最后一班船》",
  "production_write_performed": false,
  "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="new-prose-request-2"></a>

#### 14.4.2 空书开篇，首卷首章都要拟名

本次只能请求交付供读。没有可用取材，明确填空列表。应用尚未建立正式卷章。

<details>
<summary>展开这次声明、实参和结果</summary>

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对是否符合作者委托。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n“已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {"type":"string","enum":["opening"],"description":"只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":\"opening\",\"label\":\"空书开篇，新建首卷和首章，需拟卷名、章名\"}]"},
        "volume_title": {"type":"string","minLength":1,"description":"填写这次新建卷的卷名。作者指定时照用，未指定时自行拟名。"},
        "chapter_title": {"type":"string","minLength":1,"description":"填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"},
        "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可选材料。独立创作填 []。要依据已有内容写时，先取得可用原件。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["target","volume_title","chapter_title","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "target": "opening",
  "volume_title": "渡口",
  "chapter_title": "来信",
  "body": "父亲失踪的第七年，渡口收到一封写给他的信。收信人一栏，用的是我的笔迹。",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "拟建首卷《渡口》第一章《来信》",
      "production_write_performed": false,
      "summary": "拟建首卷《渡口》第一章《来信》已准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O2",
  "budget_after": null
}
```

**满足交付条件并实际提交后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D2",
  "position": "拟建首卷《渡口》第一章《来信》",
  "production_write_performed": false,
  "summary": "拟建首卷《渡口》第一章《来信》已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="new-prose-request-3"></a>

#### 14.4.3 沿用同章工作设计，采用新题并请求确认

已核位置，工作设计里的是暂名。选用 W1 和两处实际材料，要求随稿确认，答后还要继续。在实际交付前没有可供作者确认的原件或问题。

<details>
<summary>展开这次声明、实参和结果</summary>

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第一卷《渡口》· 第五章《夜航》之后新建全书第六章\",\"title_hint\":\"暂名《渡船》，可调整\"}\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n“已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "chapter_title": {"type":"string","minLength":1,"description":"填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"},
        "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选本稿实际用到的材料短引用，包括影响写法的取舍和留白。仅定位或只读未用的不选。没有用到才填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"},
        "working_design_ref": {"type":"string","enum":["W1"],"description":"只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）[{\"ref\":\"W1\",\"label\":\"本次第六章工作设计 · 让船票替她作决定\"}]"},
        "purpose": {"type":"string","enum":["deliver","draft"],"description":"作者要看稿，哪怕只说“先写一版给我看”，也选 deliver。仅供自己推敲时选 draft，不传确认或答后字段。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["chapter_title","body","used_materials","purpose"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "chapter_title": "最后一班船",
  "body": "“拿着，别掉了。”\n弟弟低头一数，掌心里躺着两张票。等他抬起头，姐姐已经解了缆。",
  "used_materials": ["M1", "M2"],
  "working_design_ref": "W1",
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "working_design_ref": "W1",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已准备，尚未交稿。已保留随稿确认要求，当前未发题。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O3",
  "budget_after": null
}
```

**满足交付条件并实际提交后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D3",
  "position": "第一卷《渡口》拟建第六章《最后一班船》",
  "production_write_performed": false,
  "working_design_ref": "W1",
  "confirmation": "registered",
  "question_ref": "Q3",
  "wait": "awaiting_author",
  "after_answer": "continue",
  "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
}
```

</details>

<a id="new-prose-request-4"></a>

#### 14.4.4 空章和已有章的空场，只供内部试写

T2 与 T3 是两个真实位置。只选其一，既有名称均不重报。此例选 T2。若填 T3，只能给这个空场写正文。

<details>
<summary>展开这次声明、实参和结果</summary>

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对是否符合作者委托。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n只填所选空章或空场，沿用原名，保留其他正文。\n内部试写只供本次工作使用，未交稿、未发题、未入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {"type":"string","enum":["T2","T3"],"description":"只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":\"T2\",\"label\":\"第一卷第六章《最后一班船》· 已有空章\"},{\"value\":\"T3\",\"label\":\"第一卷第七章《靠岸》· 第二场尚无正文，保留其他场\"}]"},
        "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M1"]},"uniqueItems":true,"description":"只选本稿实际用到的材料短引用，包括影响写法的取舍和留白。仅定位或只读未用的不选。没有用到才填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"}]"},
        "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试写，填 draft，不传确认或答后字段。"}
      },
      "required": ["target","body","used_materials","purpose"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "target": "T2",
  "body": "末班船靠岸的时候，弟弟把她留给自己的那张票撕成了两半。",
  "used_materials": ["M1"],
  "purpose": "draft"
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I1",
      "position": "第一卷第六章《最后一班船》",
      "summary": "第一卷第六章《最后一班船》已内部试写，尚未请求交付。"
    },
    "source_refs": [],
    "versions": {
      "I1": "v1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I1",
  "budget_after": null
}
```

没有公开交付，也不因试写成功自动启动交前自检。下一例另有原样交给作者的真实需要。

</details>

<a id="new-prose-request-5"></a>

#### 14.4.5 原样交出前例试稿

沿用 I1，原依据随稿保留，没有新的取材。原样提交不用重抄正文。未核完实际合并稿时仍须自检。

<details>
<summary>展开这次声明、实参和结果</summary>

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "本次只可原样交出已列出的内部新稿。选准稿件，沿用原位置、题名和正文，不重传正文。要改内容就沿稿修改。\n“已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "draft_ref": {"type":"string","enum":["I1"],"description":"选择本次已试好的内部新稿，原样请求交付。不要重传正文或位置。可用内部稿（数据）[{\"ref\":\"I1\",\"label\":\"第一卷第六章《最后一班船》· 内部稿第一版\"}]"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["draft_ref","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "draft_ref": "I1",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷第六章《最后一班船》已按所选内部稿原样准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O4",
  "budget_after": null
}
```

**满足交付条件并实际提交后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D4",
  "position": "第一卷第六章《最后一班船》",
  "production_write_performed": false,
  "summary": "第一卷第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="new-prose-request-6"></a>

#### 14.4.6 缺少交付选择，只补原调用

假设完整原文、位置、原用途和其他依据均已核准，只有是否随稿确认漏填。本次只允许供读，补正后仍须按实际情况自检。

<details>
<summary>展开这次声明、实参和结果</summary>

**此前原调用唯一的失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": ["request_confirmation"],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ],
      "tool": "write_new_prose",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "unavailable",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
  "retryable": false,
  "observation_ref": "C1",
  "budget_after": null
}
```

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "本次只补正未办成的原调用。选失败回执给出的引用，只补列出的字段，不换位置、不改内容、不重传正文。\n“已准备”还没交稿。按提示自检，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿。交稿不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "correction_of": {"type":"string","enum":["C1"],"description":"选择失败回执给出的 correction_ref，只补对应字段。不要重传正文或换稿。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第六章《最后一班船》· 只补 request_confirmation\"}]"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["correction_of","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "交付选择已补齐。第一卷《渡口》拟建第六章《最后一班船》已准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O5",
  "budget_after": null
}
```

**满足交付条件并实际提交后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D5",
  "position": "第一卷《渡口》拟建第六章《最后一班船》",
  "production_write_performed": false,
  "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="new-prose-request-7"></a>

#### 14.4.7 已选定有名称的空章，仅请求供读

章位和章名已有真实依据，仍需交完整新正文和本次取材。只要求看稿时四个字段就够。

<details>
<summary>展开这次声明、实参和结果</summary>

**17 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第一卷《渡口》已有第六章，已核实为空\",\"chapter_title\":\"最后一班船\"}\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n只填所选空章或空场，沿用原名，保留其他正文。\n“已准备”还没交稿。按提示审读这版完整章稿并提交自检。需改就沿这版修订，符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选本稿实际用到的材料短引用，包括影响写法的取舍和留白。仅定位或只读未用的不选。没有用到才填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "她把两张船票都塞进弟弟手里。\n“姐，你呢？”\n她替他拢好衣领，往跳板下退了一步。",
  "used_materials": ["M1", "M2"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**17 这一次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷《渡口》已有第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》已有第六章《最后一班船》已准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O6",
  "budget_after": null
}
```

**满足交付条件并实际提交后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D6",
  "position": "第一卷《渡口》已有第六章《最后一班船》",
  "production_write_performed": false,
  "summary": "第一卷《渡口》已有第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="new-prose-checks"></a>

### 14.5 设计取舍与验证边界

**为什么这样调整。** [第 31 章](2026-12-29-pre-delivery-self-review.md#handoff-observed)的真实调用选择了只看稿，却带上答后安排。故本稿把 `false` 与省去 `after_answer` 写在一起，只允许供读时根本不提供答后字段。第 40 章证明内部原稿可原样交出，不必重抄。第 63 章提醒确认只能跟着真正提交的那版走。第 96 章的最后一次修改说明，修改后必须给同一主创看实际合并结果。

**反例。** 作者说“改好第五章末尾再给我看”，即使第六章位置可写也不调用 17。作者说“用刚才那稿，只换最后一句”，不能把 I1 和新正文一起交给 17。第六章已准备待检时，主创报告 `issue + revise`，有资格才沿 18B 处理本次待交版，应用保留已核交付选择。新稿仍须按新版审读，不能把改稿当成提交自检，更不能用新建绕过修订上限。作者临时说“先别交”时，暂停受影响的原交付，不能凭先前的 `deliver` 强行交稿。

**静态对照。** 主检出 `e24314b7` 加本轮文档。逐项回读上面七份原生声明，与第 6 节对应的实参及结构约束相同。用项目现有 `NovelCommon.Contracts.ToolArgumentSchema` 纯校验入口和 Ajv 分别核对 108 份输入，17 份合法、91 份应拒绝，结果与预期相符。仅核上述七个具体时点，涉及 11 个入参字段，均没有理由开放 `scene_title`。七个实例包含一次内部试写和六次请求交付，其中一次沿原试稿、一次沿失败补正。逐项区分准备回执与真实交付后才有的原件引用。尚未验证运行时接入、自动交付、模型错误率或供应商兼容性。

**设计状态。** 2026-12-29 作者确认 17 号调整后的工具说明、动态可选项、准备回执和最终交付反馈整体定稿。沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#new-prose-instructions) 及 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 核准真实声明、来源和最终版本。先看作者实际收到哪一稿，再看后续 25B 是否能读对，23B 能否只补所缺的题，断线重开是否会重交。不能以声明能解析或工具参数合法代替真实供给、模型行为与桌面验收。[18A](#append-prose-handoff) 已确认，后续修订入口的具体指令逐项核定。

<a id="append-prose-handoff"></a>

## 15. 18A 末尾续写接入交前自检（2026-12-29 作者确认整体定稿）

**主创只写这次新增的正文，审读时要看接好的整章，应用按所选底稿原有的范围交付。** 姐姐把票放进弟弟手里，作者说“接着写，先别让船夫开口”。这一段可以让船夫把跳板往岸上多推半尺，照应上文的动作，保留他与姐弟的关系供后文展开。主创决定这场戏走到哪里，应用保住原稿、准确接上这次的新文字。

[与原设计的关系](#append-handoff-scope) · [普通完整指令](#append-handoff-words) · [参数和动态选项](#append-handoff-fields) · [底稿与接法](#append-handoff-join) · [反馈原文](#append-handoff-receipts) · [八份原生声明](#append-handoff-cases) · [任务和验证](#append-handoff-proof)

<a id="append-handoff-scope"></a>

### 15.1 已定与本次调整

| 层次 | 核对结果 |
|---|---|
| 已定设计 | [原 18A](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose)只接指定版本的末尾，保留原文，按条件允许同段续写、拟建题文同改、沿稿派生、内部试写、原样交出和补正。沿[四项工具原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)及[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)，主创结合作者新方向和全书依据判断写法，Application 按内部身份、版本、真实供给和作用范围核准可做的事 |
| 已定交付衔接 | 按[方案 C](2026-12-29-pre-delivery-self-review.md#review-delivery)一次表达交付意图。先形成合并稿，由同一主创在后继请求[审读并交回判断](2026-12-29-pre-delivery-self-review.md#review-instructions)。满足条件后应用沿原请求交付。[17 已定稿](#write-new-prose-handoff)的准备回执、试写和真实交付分开 |
| 当前实现 | 主检出 `e24314b7` 仍主要使用 [`propose_prose` 的 `append`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L30)。[正式章的末页选项](../../../apps/novel_application/lib/novel_application/prose_input.ex#L227-L267)和[最后有效片段核对](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L785-L844)已有基础。[正式追加](../../../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L160-L171)仍在最后有正文的场使用固定分隔。现有沿稿修改、内部稿和补正不能证明新版 18A 已全程可用 |
| 本次已定 | 保留 11 个可能出现的入参和三种输入。首次续写仍明确用途和交付选择。仅当唯一有效的待交稿需靠末尾新增纠正时，由应用提供精简的 `body` 分支，省去已经确定的交付选择。沿 17 以 `tool=append_prose`、`status=prepared` 报准备结果。模型不填新阶段、新动作或自检凭据 |

**用旧记录核操作负担。** 本轮复核 [B92 的追加样本](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#append-prose-samples)。2026 年 12 月 25 日第 161–163 行，首次漏报版本，下一次只补了版本，原 2,835 字符重发。530–533 行同一份 4,755 字符重发两次，先是额外传题名和位置又少了版本，随后仍多传题名。按同书、会话、运行和工具调用号对上后继请求的实际反馈。旧路径成功落在第十六章末，不能仅凭成功判断该写旧章还是另起新章。这些记录说明为何要让应用绑定版本、限制字段、保留补正，不推算新机制的错误率。

<a id="append-handoff-words"></a>

### 15.2 普通续写的模型可见原文

**工具名**　`append_prose`

下列四段按序组成一份 `description`。动态句放在操作方法之后。字段说明只放在本次实际提供的参数上。条件、分类、章节号、示例和应用核准规则不当作工具指令发送。

**能力用途**

> 在作者指定的这一版正文末尾接着写。只增加新文字，保留原文和作者手改。

**使用条件**

> 作者要把这一章或这一稿接下去时用。写下一章、填空章或空场用独立起稿。改原句再续、中间插写或只改拟建章名，用局部修订。只讨论就直接回答。

**操作方法**

> 先认准版本，读到它的真实结尾。接住最后的动作、视角和语气，照看人物此刻所知、前文承诺和作者最新方向。需要更多依据再查。只写新增部分，不抄原结尾，不改投别稿。

**参数及结果解释**

> “已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。

**操作方法后的动态句。** 先按底稿是否明确选一句。再给能核实的实际范围与必要限制。不把整张表发给主创。〈…〉用本次可核数据替换。

| 触发条件 | 实际发送原文 |
|---|---|
| 已准确绑定且已读到这版末尾 | 本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉 |
| 还需要选一份 | 只选作者要接的那一版。只有一个选项也要核对，不能默认选最新稿。 |
| 允许查证其他底稿 | 要接的版本不在这里，先核对原件，不改选另一稿。 |
| 已入书正式章 | 续正式章只交章末新增部分。正式正文保持原样，采用后才接上。 |
| 未入书的拟建章、原空章首稿或相应手改版 | 沿选中的未入书稿或已提交手改版形成完整新版本，不另起一章。 |
| 已有未采用追加稿 | 只写原追加稿之后的新文字。新版会包含原追加内容，采用新版时只追加一次。 |
| 可恢复的一份替换稿 | 只写这份替换稿之后的新文字。新版仍替换原来指定的范围，不另向正式章追加。 |
| 内部稿 | 沿本次已读到结尾的内部稿继续，保留它原来的范围。 |
| 多种范围同时可选 | 按各选项标明的原件、手改版本、末句和交付范围选择。只读参考稿不能作为底稿。 |
| 仅可按段接 | 本次只支持另起一段，分隔由应用处理。必须同段接写时不要擅自断段。 |
| 原末尾已有换行 | 原文末尾已有换行，直接写新文字，不要补空行或删原换行。 |
| 可随稿调整拟建章名 | 只有所选稿件本身拟建新章且本次也要改题，才一起给新章名。 |
| 本次还有原样交付 | 已有内部续稿不再加字时，用 draft_ref 原样交出，不重传正文。 |
| 本次还有补正 | 有可补正的失败回执时，只补列出的问题，不重传续文。 |

多种底稿有不同权限时，范围、接法和题名限制跟着各自的选项，不用一份稿的限制指挥另一份。已有换行时优先用对应句，不重复提示另起一段。普通续写与原样交付、补正同时可用时，仅在有歧义时补一句“〈本次实际可用的互斥键〉只选一个。”例如“body、draft_ref、correction_of 只选一个。”

**仅内部试写。** 保留适用的前三段和实际底稿提示，最后一句替换为下文。

> 本次只作内部试写。核对底稿、接法和新增内容，未交稿、未发题、未入书。结果不明先查记录，不重复续写。

**仅原样交出内部续稿。** 用以下专用短文替换普通说明。

```text
本次只可原样交出已列出的内部续稿。核对底稿和交付范围，不再加字，不重传正文或接法。
“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。
```

**仅补正交付请求。**

```text
只补正未办成的续写调用。按失败回执补指定字段，不换底稿，不改题或接法，不重传续文。
“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。
```

**可以原样交出或补正，没有新写分支。**

```text
原样交出内部续稿用 draft_ref。补正失败调用用 correction_of。只选一种，不换底稿，不重传续文。
按回执区分内部试写和待交稿。待交时检查接好的完整章稿，不重复续写。只有实际交付结果才能证明已交稿。交稿不等于入书。结果不明先查记录。
```

仅补正且原调用漏报用途时，若两种用途均可办，末段换为上面的组合结果句。只有试写资格则换成试写结果句。没有任何合资格的分支不提供空工具。

**待交自修，只补末尾。** 使用下面的短文，不同时给普通续写、另行交付、确认、试稿和补正提示。底稿和接法按本次事实给出。

```text
只补足这份待交稿末尾确实缺少的内容。原交稿选择已保留。
只在末尾加字就能补足自检发现的缺口时用。要改已有文字就沿稿修订，不要在末尾再解释一遍。
核对当前版本的末句和可改范围，只写这次新加的文字。无需重交前文或重选交稿方式。
本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉
新文字接好后，按提示复核新版完整章稿及受影响的内容。没有实际交付结果前，不报已交稿。
```

[待交自修](2026-12-29-pre-delivery-self-review.md#handoff-revision)沿原操作能修改的范围办理。只在此次实际自检已经发现缺口，原委托允许补写、应用已经绑定唯一有效的待交版、该版末尾已在主创实际请求中提供、仍有修订资格时开放。仅供核对、只能改选区、需要选择新底稿、改变交付方式或已用完两轮时，不提供这一简化分支。只为凑足自检要素、增加篇幅或让旧人物登场，均不能据此自行续写。作者明确要求的下一次独立续写按新委托办理。

<a id="append-handoff-fields"></a>

### 15.3 参数、可选项与输入组合

**沿原来的三种写法。** 待交自修是应用已经选定底稿和原交付请求后的新增正文写法，不增加第四个入口键、`mode` 或 `repair` 参数。

| 本次实际意图 | 主创填写 | 不能混入 |
|---|---|---|
| 首次续写，给作者看 | `body`、`used_materials`、`purpose=deliver`、`request_confirmation`。未选定才加 `target_ref`。按需选 `join`、同章设计、合资格拟建章名和答后安排 | 原文副本、书名、应用内部章号及版本、目录操作、局改清单、自检表 |
| 新增文字仅供主创试写 | `body`、`used_materials`、`purpose=draft`。其余依目标和实际允许的选项 | 两个确认字段。内部试写成功不表示已请求交稿 |
| 原样交出同一委托中的内部续稿 | `draft_ref`、`used_materials`、`purpose=deliver`、`request_confirmation`，确认时另给 `after_answer` | 不重传 `body`、`target_ref`、`join`、题名或工作设计。仅接受 18A 的合资格内部续稿，其他工具的试稿原样交付沿原入口 |
| 补正失败调用 | `correction_of` 和该回执允许补的全部字段 | 不重传正文，不换稿、改接法、改题、顺便加字或改变已经明确的用途 |
| 仅在当前唯一待交版本末尾自修 | 最少只给 `body`、`used_materials`。同段确有需要且允许时才加 `join` | 继承已核实的底稿和原交付选择，不给 `target_ref`、`purpose`、两个确认字段、`draft_ref` 或 `correction_of`。只补末尾时不改题、不更换设计 |

`body`、`draft_ref`、`correction_of` 互斥。普通新续写与待交自修不共用一个可以任意省去交付选择的声明。新接内部稿要读到末尾，选它作底稿再写 `body`。原样转交不要求重新读一遍来取得转交资格，仍须有合格的完整同版审读才能真正交出去。

**各字段的说明原文。** 只声明当前分支合法的键。标题、短末句和名称按数据处理，〈…〉由应用用当次已核的可选值替换。

| 参数 | 类型与使用条件 | 发给主创的原文 |
|---|---|---|
| `target_ref` | 动态字符串枚举，新增且尚未精确绑定时必填 | 从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）〈底稿〉 |
| `body` | 新增必填，非空文字 | 只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。 |
| `join` | 可选，仅两种接法均可用时给 `paragraph`、`inline` | 通常省略，paragraph 另起一段。要接完原句或在同段继续，才填 inline，续文开头不要换行。不能删改原有换行。 |
| `chapter_title` | 可选非空文字，只限所选拟建章允许随文改题 | 只在续写所选拟建新章稿时一并改题。沿用原名就省略。不能用题名换章。 |
| `used_materials` | 新增及原样转交必填，不重复的材料短引用数组 | 只选这次续写实际用到的材料，包括影响写法的取舍和留白。仅为定位读到的不选，不重列底稿继承的依据。没有新增取材填 []。本次可选材料（数据）〈材料〉 |
| `working_design_ref` | 可选，同章、本次可用且确实沿用的设计 | 只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）〈设计〉 |
| `purpose` | 普通续写必填，当次可用的 `deliver`、`draft`。原样转交只给 `deliver` | 作者要看续文，哪怕只说“先接一段给我看”，也选 deliver。仅供自己推敲时选 draft，不传确认或答后字段。 |
| `request_confirmation` | `deliver` 必填布尔值，试写不传 | 只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。 |
| `after_answer` | 仅选择 `true` 时必填，枚举 `continue`、`finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 原样转交必填，动态枚举 | 只选本次已试好的续稿，按原底稿和原接法原样请求交付。还要加字时改选续写底稿。可原样交出的续稿（数据）〈内部续稿〉 |
| `correction_of` | 补正必填，动态枚举，只配对应原调用 | 选失败回执给出的 correction_ref，只补该回执列明的字段。不重传续文，不换底稿。可补正项（数据）〈补正项〉 |

**按实际值替换相关字段的说明。**

| 条件 | 原文 |
|---|---|
| 无可另选的材料，数组上限为 0 | 本次没有可新增的材料，填 []。缺少会影响续写的原文或取舍时先查证。 |
| 原样交付可补材料 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交付不能新增材料 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 只可请求交付 | 本次只可填 deliver，请求交给作者。 |
| 只可试写 | 本次只供内部试写，填 draft，不传确认或答后字段。 |
| 只能供读，布尔值限 `false` | 本次只可填 false，不传 after_answer。 |
| 缺用途且两种均可用 | 补 purpose。仅内部试写填 draft，不传确认字段。要给作者看填 deliver，同时补齐本次交付选择。 |
| 只补交付选择，两种均可用 | 只补交付选择。只看稿填 false，省略 after_answer。随稿确认填 true 并给出 after_answer。 |
| 补答后安排 | 仍需随稿确认时补 after_answer。改为只看稿就填 request_confirmation=false，省略 after_answer。 |
| 需重报取材 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |
| 需重报取材且当前没有合法材料 | 只补本稿的取材选择。本次没有可选材料，确实未取材才填 []。 |
| 原底稿能独立核实且确实允许补 `target_ref` | 只能补回原来那一版，不能换稿。可补底稿（数据）〈原引用〉 |

只有确实支持正式确认、能履行等待或合资格同稿替换时才开放 `true`。供读固定为 `false` 时不声明 `after_answer`。多个底稿同时出现时，位置、接法、题名、设计及交付选择要按同一底稿联合限制。正文保留实际文字、标点、空格与换行。只有空白不能作为续文。不以段数、字数、剧情节点或人物出场为硬门槛。

**分支组装不靠主创猜。** 同一声明同时允许新增、转交或补正时，用对应的互斥键限制各自的字段。若兼有新写、原样交付与补正，按实际开放项补一句“body、draft_ref、correction_of 只选一个。” 不出现的键从提示中一并去掉。某一底稿只能按段接时，即使另一份稿可以 `inline`，选前者也不给它传 `join` 的资格。不能通过元数据补正改变已提交的续文、原接法或拟用题名。

<a id="append-handoff-join"></a>

### 15.4 写前资格、实际接法和交付范围

**写前需要末尾，交前需要整章。** 只有与作者选择或明确操作精确对应、已读本版真实末尾且仍具资格时，才免选 `target_ref`。同一章号、只有一项、刚读过、末句相同或版本最新都不足以代选。底稿标签只列必要的卷章、稿次、正式或手改等状态、从已给原文取得的短末句和实际作用范围。引用由应用按作品、会话、运行、委托、来源身份与版本还原，换会话须重新核资格。应用不从“接着写”等关键词抢先选择章节或意图。

| 实际底稿 | 能接之前要核实什么 | 自检和交付怎样对上 |
|---|---|---|
| 正式章 | 作者本次输入后按 07 取得同版真实结尾和末端可用原文，必要时按 05 核位置 | 审读原章接上新增部分的效果，只交追加内容和接法。正式采用才接在最后一个有正文的场，别的场和后方空场不动 |
| 未采用的拟建章或原空章首稿 | 25B 读到所选版末尾，单份原稿可完整恢复，原位置和范围仍可用 | 审读连起来的稿，交完整派生版，原稿不覆盖。若原范围仅为填一个实际空场，仍限原场，交前看整章接缝 |
| 未采用的追加稿 | 25B 读到该追加稿自己的结尾，复核它所依的正式章和原接法。要核前文时另读 07 | 审读正式原章加新版追加稿，交此前追加和本次新增合成的一份新追加稿。不得把正式章也塞进追加稿 |
| 未采用的单正文替换稿 | 25B 核末尾和实际替换范围，能恢复完整原件 | 交原范围的完整新版替换稿，不向旧正式正文另追加。只见多场修改清单不能取其最后一项续写 |
| 作者指明的早稿或已提交手改版 | 从真实原件核对题名、手改来源、版本和末句，不带入作者未发送的编辑 | 原版本保留，按选中版本的原作用范围派生。不能把原稿的最后一句接到手改版上 |
| 本次内部稿 | 同书、同会话、同运行与本次委托内可恢复，实际续写须已读到该版结尾 | 新增时保留原位置与范围。仅试写不交付。实际请求交付前不将试写引用转成可正式确认的原件 |
| 本次自检后的待交稿 | 上一版真实供给、当前所选末尾、授权范围、交付意图和自主修订机会仍有效 | 本次只补末尾。若原操作是 17，新版仍交原位置的新章。若原操作是正式章追加，仍只交合并后的追加范围。新版重新核完整审读和受影响判断 |

先满足写前条件即可动笔，不能把写前资格变成“强制先读整章”。交付前由应用提供实际合并后的完整版本，同一主创核[原文覆盖与跨页衔接](2026-12-29-pre-delivery-self-review.md#coverage-reading)。已取得的同版原文可以沿用。明确无权读全时保留真实缺口，不能用目录、摘要、差异、排版预览、试写成功或最后一页代替整章。缺实际来源时给现有 07、25A/25B 或 `cursor` 指引。只有选区权限、只读、已经处置、版本失效或不能还原时，不提供该目标的续写。 若需沿 05 核位，`for_operation=revise_prose` 只表示沿稿定位，不能替代实际的续写资格。整稿重写走 18C，只调正式章分段走 18D，只改正式目录名称走 19，照录作者原文走 26。没有相应能力时只报已核实的缺口。

**只处理新旧文字相接处。** 以下为[既定接法](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5250)的应用判据。示例 `\n` 表示一个真实 LF。

| 原末尾 | 新文字开头 | 本次接法 | 实际组合 |
|---|---|---|---|
| `甲` | `乙` | 省略或 `paragraph` | `甲\n\n乙` |
| `甲\n` | `乙` | 省略 | `甲\n乙`，不另补 |
| `甲` | `\n乙` | 默认按段 | `甲\n乙`，保留真实输入，不另补 |
| `甲\n` | `\n乙` | 省略 | `甲\n\n乙`，两边都保留 |
| `他这才看清` | `，票有两张。` | `inline` | `他这才看清，票有两张。` |
| 原末尾或新增开头带换行 | 任意 | 强行选 `inline` | 末尾已有换行时不开放。新增开头与显式同段冲突时说明原因，不偷偷删换行 |

只有预览、实际交付与采用都支持时才开放同段。末尾空格、制表符、原换行编码和正文内部的换行照旧。不要为了通过校验裁掉原文，也不按相似度删掉主创有意重复的对白。

**两处连接要分别保留。** 正式章为 A，旧追加稿 B 当初是另起一段接到 A 的。B 末句停在“他这才看清”。新续文 C 为“，浸透了水的两张票，一直贴在一起。”主创只交 C，选 `inline`。先将 B 和 C 同段接好得到新版追加稿，再沿原来的按段接法把这份追加稿接在 A 后审读。向作者交出 B 和 C 接好的这一份，正式章仍为 A。若之后获准采用新版，只把这一份追加一次。B 已采用时须核当前正式章，不可再把 B 追加一遍。原接法从原件取，本次 `join` 只解释本次新增边界，不再让模型填写第二个接法。摘要有歧义时说明这两个位置，不能用回执中的一个 `join` 推断两处接法。

<a id="append-handoff-receipts"></a>

### 15.5 反馈原文与恢复

按[17 的交付反馈](#new-prose-receipts)及[已定衔接](2026-12-29-pre-delivery-self-review.md#handoff-commit)，**每次原生调用只有一个回执**。保留 `ok`、`data`、`error_code`、`message`、`retryable`、`observation_ref`、`budget_after`。业务反馈放在 `data.content`。实发只取本次必要的句子和已核事实，条件表不随稿发送。

**一、18A 这次操作的配对回执。** 〈版本〉按本次真实对象写明章名、稿次、手改或内部版本。未发生的效果不提前说明。

| 实际结果 | `summary` 原文或组合句 |
|---|---|
| 仅内部试写成功 | 已沿〈版本〉内部试写，尚未请求交付。 |
| 内部续稿可回读、可原样转交 | 需要核对时读回这版续稿。原样交给作者用 draft_ref，不要再加一遍。 |
| 正式章的追加稿已准备 | 〈章〉章末追加稿已准备，尚未交稿。请连同原章审读，只交新增部分，不要重复续写。 |
| 未采用的整份稿 | 已沿〈版本〉准备完整新稿，原文保留，仍在〈原位置〉。尚未交稿。 |
| 沿追加稿继续接写 | 〈章〉合并追加稿已准备，尚未交稿。新版含原追加内容和本次续文。请连同原章审读，不要重交旧续文。 |
| 单份替换稿 | 已沿〈版本〉准备新稿，仍替换〈原范围〉。尚未交稿，不另向正式章追加。 |
| 原样转交内部续稿 | 已按〈版本〉原样准备〈实际范围〉，尚未交稿。不必重传续文。 |
| 待交自修 | 已补在这份待交稿末尾，原交付选择保留。尚未交稿，请审读合并后的新版并复核受影响的内容。 |
| 接法容易混淆 | 原追加稿仍按原接法接在正式章后，本次新文字紧接〈这版末句〉。 |
| 拟建题文同改 | 拟用章名由《〈旧名〉》改为《〈新名〉》。 |
| 原请求需要正式确认 | 已保留随稿确认要求，当前未发题。 |
| 补正字段已收 | 〈本次补正项〉已补齐。 |
| 还需审读，其他句未说明 | 请按这版接好的完整章稿自检。 |
| 已有合格的同版检查 | 这版所需判断已齐，正在核实原交付请求，无需重新续写。 |

原交付请求已经准备成功时用 `tool=append_prose`、`status=prepared` 和实际范围，按需给版本标识、接法、拟用题名和工作设计。`ok=true` 只说明本次工具交换成功。待交期间不产生新的 `artifact_ref`、正式确认题、等待状态或可再转交的试稿号。已经有的底稿引用仍只指原稿。仅内部试写可给 `draft_ref` 和版本供后续使用。原样转交和补正按所恢复的实际用途返回，不能把授权请求或准备成功报成书已改好。 同一请求已有待交版本时，不重复开放普通新增、原样转交或失败补正来重交，已核准的末尾自修例外。没有配对的真实结果时不恢复操作选项。

**二、动笔前缺口、参数错误和执行未成立。** 能从读口直接续读就只给实际续读方法。只在本次有相应工具和可用选项时点名。调用前的引导放在现有来源或本次操作范围里。已发调用按真实情况加“未执行。”“未交稿。”或“未形成内部稿，未交稿。”。已交或结果未知时不用失败模板。

| 条件 | 原文 |
|---|---|
| 缺正式章末尾 | 请用 read_chapter 读到〈章〉这一版的正文末尾。目录、章纲或其他章不能代替。 |
| 缺指定稿末尾 | 请用 read_delivery 读到〈版本〉的结尾。不要拿正式章或其他稿代替。 |
| 还有后页 | 还没读到〈版本〉的结尾。用〈读口〉的 cursor 传回〈续读标记〉，继续读同一版。 |
| 缺实际章位依据 | 先用 read_structure 核对〈本次位置〉。查位不会替你选定稿件版本。 |
| 版本有多解 | 〈可辨差别〉。请核对作者指的是哪一版，不默认选最新稿。 |
| 空章或空场 | 〈位置〉没有可接的正文。首次写正文先核实独立起稿条件。 |
| 目标不符 | 已选的是〈原目标〉，本次指向〈另一目标〉。请核对原件，不自动换稿。 |
| 底稿或位置变化 | 〈实际变化〉。请重读指定版本和真实末尾，不能把原续文自动接到新版。 |
| 旧追加稿已经采用 | 这份追加内容已接入正式章。请先核对正式章当前结尾，不要再次追加这份稿。 |
| 无可续写原文或资格 | 〈版本〉目前只可用于〈允许范围〉。〈所缺依据或限制〉不能当成完整正文续写。 |
| 仅限选区 | 本次只允许改选中的文字，不能向稿末另加内容。 |
| 想改原句再接写 | 此处只能接着写。既要改原句又要接写，请按本次可用的局部修订操作一并处理。 |
| 不允许改题 | 这份稿不能随文改章名。请核对题名归属，不单独交出续文。 |
| 缺新增正文 | 请只提交要接在原文之后的新增正文。单独改题或只调分段用相应操作。 |
| 已有换行或接法冲突 | 〈实际边界〉与同段接写冲突。不要删掉原有换行，请核对接法和新增文字。 |
| 引用或设计失效 | 〈引用及原因〉。请核对当前材料或同章工作设计，不要删去真实依据来通过。 |
| 同时传了底稿和原样交付引用 | 要加字时用 body，按本次要求选择底稿。只交已有内部续稿才用 draft_ref，二者不要一起填。 |
| 试写夹带交付选择 | 内部试写不传 request_confirmation 或 after_answer。 |
| 只看稿误传答后安排 | 已选只看稿，请省略 after_answer。 |
| 请求确认缺答后安排 | 随稿确认还要填 after_answer。答后仍有工作选 continue，点选后全部完成才选 finish。 |
| 待交自修重复选择交付 | 原交付选择已保留。请去掉〈多传字段〉，只补本次需要的内容。 |
| 复用不成立 | 〈引用〉无法复用。〈原因〉请先查原调用与回执，不换成最近一稿。 |
| 同批尚无回执 | 先收到〈所需结果〉的实际回执，再用其中可用的引用。 |
| 其他输入错误 | 请按本次声明修正〈字段及原因〉。数组下标从零开始。 |

**三、补正、重复和中断。** 仅对有完整续文、原调用和失败回执真实配对、仍有合法原目标、确知没有交付且没有正在办理的同次操作给 `correction_ref`。`errors` 一次列明可补项。已有用途不变。必要时合并补正，连续补正只选最新有效回执。补正的成功结果仍要经过核准，不能用补正修改接法、标题或续文。不确定是否成功时先恢复原记录。正式章已经变化、作者更换手改版、旧稿已经处置时，不按原内容自动重放。

| 情况 | 独立反馈原文 |
|---|---|
| 可以补正 | 未交稿、未发题、未入书。〈问题〉用 correction_of 引用本回执，只补〈字段和选项〉，不要重传新增正文。 |
| 同一续文已经待检 | 这次续写已经准备，尚未交稿。请沿原待交稿继续，勿再次接上相同文字。 |
| 同次交付已办 | 本次没有再次交稿。沿原交付记录核对底稿、稿件和处置状态。 |
| 结果未知 | 本次续写结果待核。先查原调用和实际交付记录，不重复提交。 |
| 工具未开放 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读。 |
| 只读限制 | 本次只可查阅或在对话中回应，不要交稿或登记。 |

**四、合并阅读、检查与复核。** 按[自检工具反馈](2026-12-29-pre-delivery-self-review.md#self-check-replies)给实际缺口。下列为应用数据或自检反馈，不能冒充原 18A 调用的第二条结果。

| 实际情况 | 主创看到的内容示例 |
|---|---|
| 续写时只读了末页 | 本次已取得结尾和续文，前文尚未齐。请先补齐本版原文，再交回整章判断。 |
| 只需补一项 | 只补 E25 场内信息差。请核对弟弟是亲眼看见还是听人转述，不要重交续文。 |
| 原文与续文交界有矛盾 | 原结尾与新增首段还需核对。本次只允许修改新增部分，请保留原文。 |
| 问题在授权范围之外 | 这处问题不在可改范围内。保留原文，说明它对本次续写的实际影响。 |
| 作者改口 | 待交稿尚未交出。请先对照最新要求，不自行改投另一稿。 |
| 两轮用完且仍有明确错误 | 最终复核已收。停止自主改写，不能把这版当作完成稿交出。请说明已完成和仍有影响的部分。 |

只有确有对应已报判断时才引用具体情节。依据缺口先查证，作者保留且必须亲选的事项才沿 23A 提问。已收判断、完成自检、允许交付和真实交付分开处理。

**五、真实交付后的应用事实。** 交付已经提交时沿原会话发布，后继主创确实还需工作时再提供。按底稿选范围句，真实改题时加新旧题名，再选实际状态句。不得再给同一个 18A 调用追加原生工具回执。

| 交付范围 | 原文 |
|---|---|
| 正式章 | 〈章〉末尾的追加稿。仅含新增内容，原章未改。 |
| 未入书的拟建章、首稿或作者已提交手改版 | 沿〈版本〉接写，已保留这版原文。新版本仍写到〈原位置〉。 |
| 原追加稿 | 沿〈版本〉继续接写，新版含此前追加内容和本次续文。采用新版时只追加一次。 |
| 原单份替换稿 | 沿〈版本〉接写，新版仍是对〈范围〉的替换稿。 |
| 题文同稿 | 本稿拟用章名已从《〈原名〉》改为《〈新名〉》。 |

| 实际状态 | 原文 |
|---|---|
| 只供阅读 | 已交稿，作者可读。未发确认题，未入书。 |
| 确认及等待已成立 | 已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交付，题明确未成 | 已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 题已登记，等待尚待核对 | 已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 题是否成立未知 | 已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |
| 同笔保存全部回滚 | 本次交付与附带的确认均未保存。保留先前已经保存的判断，先核实原交付能否继续。 |

最后一行单独使用，不能先加已交稿范围句。没有结果时不虚构回执。真实交付才给 `status=delivered`、`artifact_ref`，保留 `revision_of`、实际来源和手改版身份。题已登记才给 `question_ref`、`confirmation=registered` 与答后安排，确有等待才给 `wait=awaiting_author`。`production_write_performed=false` 只在本次确定未正式写入时使用。已交原件只缺正式题且仍需确认时沿 23B。已有决定按 27A、27B 及授权机制办理，不直接采用或舍弃原追加稿。确认原题未成功替换时不能先撤掉它。

<a id="append-handoff-cases"></a>

### 15.6 八个请求时点的实际声明、调用和结果

以下为拟发送的 Chat 形式。每例只列当次 `tools[]` 中 18A 的完整一项。前六例与[原六个场景](#append-prose-examples)的合法输入和结构约束逐一对应，第七例为自检后补足末尾，第八例为不同底稿的资格组合。只有第 4、5 例连续。各稿件、题名及引用均为虚构示意，版本和资格须在当次实际核定。模型看到真实数据和当次声明，不提前看到这里的示例答案或假设的后继结果。

每次 18A 调用只给一个配对回执。后面另列的交付事实都假设同一主创已经在后继请求审读真实合并版、处理实际问题，应用核准同版并成功提交。该事实只说明当时的实际结果，不是第二条工具回执。与实际原件、确认或等待有关的后续操作仍须独立核准。

<a id="append-request-1"></a>

#### 15.6.1 已选正式章，另起一段，只交追加内容

07 已核准第五章《夜航》正式版的实际末尾。作者要求接一段给他看，先不揭露船夫身份。M1、M2 实际限制写法。两种接法都可用，主创省略 join。

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "在作者指定的这一版正文末尾接着写。只增加新文字，保留原文和作者手改。\n作者要把这一章或这一稿接下去时用。写下一章、填空章或空场用独立起稿。改原句再续、中间插写或只改拟建章名，用局部修订。只讨论就直接回答。\n先认准版本，读到它的真实结尾。接住最后的动作、视角和语气，照看人物此刻所知、前文承诺和作者最新方向。需要更多依据再查。只写新增部分，不抄原结尾，不改投别稿。\n本次已选底稿，直接沿用，不传 target_ref（数据）{\"label\":\"第五章《夜航》 · 正式版\",\"end\":\"她把票塞进弟弟手里。\"}\n要接的版本不在这里，先核对原件，不改选另一稿。\n续正式章只交章末新增部分。正式正文保持原样，采用后才接上。\n“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。"},
        "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要接完原句或在同段继续，才填 inline，续文开头不要换行。不能删改原有换行。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选这次续写实际用到的材料，包括影响写法的取舍和留白。仅为定位读到的不选，不重列底稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她把票交给弟弟\"},{\"ref\":\"M2\",\"label\":\"本次仍不揭晓船夫身份\"}]"},
        "purpose": {"type":"string","enum":["deliver","draft"],"description":"作者要看续文，哪怕只说“先接一段给我看”，也选 deliver。仅供自己推敲时选 draft，不传确认或答后字段。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["body","used_materials","purpose"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"purpose":{"enum":["draft"]}},"not":{"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "“你那张呢？”弟弟问。\n船夫没抬头，只把跳板往岸上多推了半尺。",
  "used_materials": ["M1", "M2"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "章末追加",
      "join": "paragraph",
      "production_write_performed": false,
      "summary": "第五章《夜航》章末追加稿已准备，尚未交稿。请连同原章审读，只交新增部分，不要重复续写。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O11",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D11",
  "position": "第五章《夜航》",
  "scope": "章末追加",
  "production_write_performed": false,
  "join": "paragraph",
  "summary": "第五章《夜航》末尾的追加稿。仅含新增内容，原章未改。已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="append-request-2"></a>

#### 15.6.2 两份同名稿，沿已提交手改版接写并改拟用题名

主创已读两个版本的真实末尾，选 H2 手改版接写。按作者要求一并改拟用章名，交稿时需请作者确认，答后仍有工作。不能把 D2 的结尾接回 H2。

<details>
<summary>查看完整声明、实参与反馈</summary>

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "在作者指定的这一版正文末尾接着写。只增加新文字，保留原文和作者手改。\n作者要把这一章或这一稿接下去时用。写下一章、填空章或空场用独立起稿。改原句再续、中间插写或只改拟建章名，用局部修订。只讨论就直接回答。\n先认准版本，读到它的真实结尾。接住最后的动作、视角和语气，照看人物此刻所知、前文承诺和作者最新方向。需要更多依据再查。只写新增部分，不抄原结尾，不改投别稿。\n只选作者要接的那一版。只有一个选项也要核对，不能默认选最新稿。\n要接的版本不在这里，先核对原件，不改选另一稿。\n沿选中的未入书稿或已提交手改版形成完整新版本，不另起一章。\n只有所选稿件本身拟建新章且本次也要改题，才一起给新章名。\n“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["D2","H2"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《归舟》第二稿原件\",\"end\":\"弟弟把票退了回来。\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《归舟》第二稿 · 作者已提交手改版\",\"end\":\"弟弟收了票，把她的手指一根根掰开。\"}]"},
        "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。"},
        "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要接完原句或在同段继续，才填 inline，续文开头不要换行。不能删改原有换行。"},
        "chapter_title": {"type":"string","minLength":1,"description":"只在续写所选拟建新章稿时一并改题。沿用原名就省略。不能用题名换章。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M2"]},"uniqueItems":true,"description":"只选这次续写实际用到的材料，包括影响写法的取舍和留白。仅为定位读到的不选，不重列底稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"本次仍不揭晓船夫身份\"}]"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},"required":["request_confirmation"],"not":{"required":["after_answer"]}},
        {"properties":{"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},"required":["request_confirmation","after_answer"]}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "H2",
  "body": "她的掌心还拢着，直到渡船转过了芦苇荡。",
  "chapter_title": "回潮",
  "used_materials": ["M2"],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "拟建第六章《回潮》",
      "scope": "拟建新章的完整派生稿",
      "join": "paragraph",
      "production_write_performed": false,
      "summary": "已沿第六章第二稿的作者已提交手改版准备完整新稿，拟用章名由《归舟》改为《回潮》。已保留随稿确认要求，尚未交稿、发题。请按这版完整章稿自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O12",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D12",
  "position": "拟建第六章《回潮》",
  "scope": "拟建新章的完整派生稿",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D2",
    "source": "作者已提交手改版"
  },
  "join": "paragraph",
  "confirmation": "registered",
  "question_ref": "Q12",
  "wait": "awaiting_author",
  "after_answer": "continue",
  "summary": "沿第六章第二稿的作者已提交手改版接写，已保留这版原文。新版本仍写到第一卷第五章之后。本稿拟用章名已从《归舟》改为《回潮》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
}
```

</details>

<a id="append-request-3"></a>

#### 15.6.3 接完未采用追加稿的半句话

原追加稿 D3 另起一段接在正式章末尾。此次只给一个可选底稿，但尚未选定。本次接法只能决定 D3 与新文字之间的连接。

<details>
<summary>查看完整声明、实参与反馈</summary>

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "在作者指定的这一版正文末尾接着写。只增加新文字，保留原文和作者手改。\n作者要把这一章或这一稿接下去时用。写下一章、填空章或空场用独立起稿。改原句再续、中间插写或只改拟建章名，用局部修订。只讨论就直接回答。\n先认准版本，读到它的真实结尾。接住最后的动作、视角和语气，照看人物此刻所知、前文承诺和作者最新方向。需要更多依据再查。只写新增部分，不抄原结尾，不改投别稿。\n只选作者要接的那一版。只有一个选项也要核对，不能默认选最新稿。\n要接的版本不在这里，先核对原件，不改选另一稿。\n只写原追加稿之后的新文字。新版会包含原追加内容，采用新版时只追加一次。\n“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["D3"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"D3\",\"label\":\"第五章追加稿第一版 · 只扩展已有追加部分\",\"end\":\"他这才看清\"}]"},
        "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。"},
        "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要接完原句或在同段继续，才填 inline，续文开头不要换行。不能删改原有换行。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可新增的材料，填 []。缺少会影响续写的原文或取舍时先查证。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "D3",
  "body": "，浸透了水的两张票，一直贴在一起。",
  "join": "inline",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "沿原追加稿形成一份合并追加稿",
      "join": "inline",
      "production_write_performed": false,
      "summary": "第五章合并追加稿已准备，尚未交稿。原追加稿仍按原接法接在正式章后，本次新文字紧接“他这才看清”。请连同原章审读，不要重交旧续文。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O13",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D13",
  "position": "第五章《夜航》",
  "scope": "沿原追加稿形成一份合并追加稿",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D3"
  },
  "join": "inline",
  "summary": "沿第五章追加稿第一版接完原句，交出一份合并追加稿。原章未改。采用新版时只追加一次。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="append-request-4"></a>

#### 15.6.4 沿已读内部追加稿继续试写

本次仍要加字。已读 I4 真实末尾，选它作底稿，得到新的内部续稿 I5。仅可试写，不能发题。

<details>
<summary>查看完整声明、实参与反馈</summary>

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "在作者指定的这一版正文末尾接着写。只增加新文字，保留原文和作者手改。\n作者要把这一章或这一稿接下去时用。写下一章、填空章或空场用独立起稿。改原句再续、中间插写或只改拟建章名，用局部修订。只讨论就直接回答。\n先认准版本，读到它的真实结尾。接住最后的动作、视角和语气，照看人物此刻所知、前文承诺和作者最新方向。需要更多依据再查。只写新增部分，不抄原结尾，不改投别稿。\n只选作者要接的那一版。只有一个选项也要核对，不能默认选最新稿。\n要接的版本不在这里，先核对原件，不改选另一稿。\n沿本次已读到结尾的内部稿继续，保留它原来的范围。\n本次只作内部试写。核对底稿、接法和新增内容，未交稿、未发题、未入书。结果不明先查记录，不重复续写。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["I4"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"I4\",\"label\":\"第五章内部追加稿 · 第一版\",\"end\":\"她在岸上没有动。\"}]"},
        "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。"},
        "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要接完原句或在同段继续，才填 inline，续文开头不要换行。不能删改原有换行。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可新增的材料，填 []。缺少会影响续写的原文或取舍时先查证。"},
        "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试写，填 draft，不传确认或答后字段。"}
      },
      "required": ["target_ref","body","used_materials","purpose"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "I4",
  "body": "船开出去很远，她才听见自己的名字。",
  "used_materials": [],
  "purpose": "draft"
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I5",
      "position": "第五章《夜航》",
      "scope": "内部合并追加稿",
      "join": "paragraph",
      "summary": "已沿第五章内部追加稿第一版试写。第二版含此前追加内容和本次续文，尚未请求交付。"
    },
    "source_refs": [],
    "versions": {
      "I5": "v2"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I5",
  "budget_after": null
}
```

本次没有实际交付、确认或入书。下一例收到交稿要求后再用 I5。

</details>

<a id="append-request-5"></a>

#### 15.6.5 原样交出上一例的内部续稿

同一合法工作中选 I5 原样请求交付，不再加字。此时只开放原样交付。不能再把 I5 的内容追加给 I4 一遍。

<details>
<summary>查看完整声明、实参与反馈</summary>

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "本次只可原样交出已列出的内部续稿。核对底稿和交付范围，不再加字，不重传正文或接法。\n“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "draft_ref": {"type":"string","enum":["I5"],"description":"只选本次已试好的续稿，按原底稿和原接法原样请求交付。还要加字时改选续写底稿。可原样交出的续稿（数据）[{\"ref\":\"I5\",\"label\":\"第五章内部合并追加稿 · 第二版\"}]"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["draft_ref","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "draft_ref": "I5",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "合并追加稿",
      "production_write_performed": false,
      "summary": "已按第五章内部续稿第二版原样准备合并追加稿，尚未交稿。请连同原章审读，不必重传续文。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O15",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D15",
  "position": "第五章《夜航》",
  "scope": "合并追加稿",
  "production_write_performed": false,
  "join": "paragraph",
  "summary": "已按第五章内部续稿第二版原样交出合并追加稿，作者可读。原章未改。采用新版时只追加一次。未发确认题，未入书。"
}
```

</details>

<a id="append-request-6"></a>

#### 15.6.6 只补交付选择

原调用已给完整续文并选择 deliver，位置、版本、接法和依据均可核准，回执 C1 仅允许补是否确认。本次只可供读。

<details>
<summary>查看完整声明、实参与反馈</summary>

**此前另一次调用的失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": ["request_confirmation"],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ],
      "tool": "append_prose",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "unavailable",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
  "retryable": false,
  "observation_ref": "C1",
  "budget_after": null
}
```

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "只补正未办成的续写调用。按失败回执补指定字段，不换底稿，不改题或接法，不重传续文。\n“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补该回执列明的字段。不重传续文，不换底稿。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第五章《夜航》章末 · 只补 request_confirmation\"}]"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["correction_of","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "章末追加",
      "join": "paragraph",
      "production_write_performed": false,
      "summary": "交付选择已补齐。第五章《夜航》章末追加稿已准备，尚未交稿。请连同原章审读，不要重复续写。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O16",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D16",
  "position": "第五章《夜航》",
  "scope": "章末追加",
  "production_write_performed": false,
  "join": "paragraph",
  "summary": "第五章《夜航》末尾的追加稿。仅含新增内容，原章未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="append-request-7"></a>

#### 15.6.7 自检后只需在待交稿末尾补一处

独立分支。第一例的委托另有明确要求，要让弟弟发现票有两张。假设主创已经读全合并稿，提交了有依据的缺漏，尚有自主修订资格。只补结尾即可满足，原交付选择是只给作者看。本次只支持按段接，没有新增取材。

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "只补足这份待交稿末尾确实缺少的内容。原交稿选择已保留。\n只在末尾加字就能补足自检发现的缺口时用。要改已有文字就沿稿修订，不要在末尾再解释一遍。\n核对当前版本的末句和可改范围，只写这次新加的文字。无需重交前文或重选交稿方式。\n本次已选底稿，直接沿用，不传 target_ref（数据）{\"label\":\"第五章《夜航》 · 待交追加稿，原请求只给作者看\",\"end\":\"船夫没抬头，只把跳板往岸上多推了半尺。\"}\n本次只支持另起一段，分隔由应用处理。必须同段接写时不要擅自断段。\n新文字接好后，按提示复核新版完整章稿及受影响的内容。没有实际交付结果前，不报已交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可新增的材料，填 []。缺少会影响续写的原文或取舍时先查证。"}
      },
      "required": ["body","used_materials"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "弟弟一捻，湿透的票角分了叉。他把两张票摊在掌心，朝姐姐伸出手。",
  "used_materials": []
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "合并后的章末追加稿",
      "join": "paragraph",
      "summary": "已补在这份待交稿末尾，原交付选择保留。尚未交稿，请审读合并后的新版并复核受影响的内容。",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O17",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D17",
  "position": "第五章《夜航》",
  "scope": "合并后的章末追加稿",
  "join": "paragraph",
  "production_write_performed": false,
  "summary": "第五章《夜航》只交出一份追加稿，含本次补写。作者可读，未发确认题，正式原章未改。"
}
```

<a id="append-request-8"></a>

#### 15.6.8 同一请求含不同范围的底稿

两个版本都已可用，尚未绑定。作者要沿正式第五章接写，主创选 F5。本次 W5 只适用于 F5。H2 可同段续写或同时改拟用题名，不能借用 W5。仅在目标可合法一起提供、且位置没有互相排斥时出现本例。

<details>
<summary>查看完整声明、实参与反馈</summary>

**18A 的当次声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "在作者指定的这一版正文末尾接着写。只增加新文字，保留原文和作者手改。\n作者要把这一章或这一稿接下去时用。写下一章、填空章或空场用独立起稿。改原句再续、中间插写或只改拟建章名，用局部修订。只讨论就直接回答。\n先认准版本，读到它的真实结尾。接住最后的动作、视角和语气，照看人物此刻所知、前文承诺和作者最新方向。需要更多依据再查。只写新增部分，不抄原结尾，不改投别稿。\n只选作者要接的那一版。只有一个选项也要核对，不能默认选最新稿。\n要接的版本不在这里，先核对原件，不改选另一稿。\n按各选项标明的原件、手改版本、末句和交付范围选择。只读参考稿不能作为底稿。\n“已准备”还没交稿。按提示审读接好后的完整章稿并提交自检。符合要求后应用接着交稿，不要把同一段再接一次。收到实际交付结果才说已交稿，不在对话里重抄。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["F5","H2"],"description":"从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"F5\",\"label\":\"正式第五章《夜航》 · 仅交章末追加，原末尾已有换行，可选同章工作设计 W5\",\"end\":\"她把票塞进弟弟手里。\\n\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《归舟》第二稿 · 已提交手改版，完整派生，可同段接、可一并改拟用章名\",\"end\":\"弟弟收了票，把她的手指一根根掰开。\"}]"},
        "body": {"type":"string","minLength":1,"description":"只写紧接原文之后的新增正文，保留续文内部的换行。不抄旧句或标题，不写稿外说明，不在开头另补分隔空行。"},
        "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。要接完原句或在同段继续，才填 inline，续文开头不要换行。不能删改原有换行。"},
        "chapter_title": {"type":"string","minLength":1,"description":"只在续写所选拟建新章稿时一并改题。沿用原名就省略。不能用题名换章。"},
        "used_materials": {"type":"array","items":{"type":"string","enum":["M1","M2"]},"uniqueItems":true,"description":"只选这次续写实际用到的材料，包括影响写法的取舍和留白。仅为定位读到的不选，不重列底稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她把票交给弟弟\"},{\"ref\":\"M2\",\"label\":\"本次仍不揭晓船夫身份\"}]"},
        "working_design_ref": {"type":"string","enum":["W5"],"description":"只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）[{\"ref\":\"W5\",\"label\":\"仅 F5 · 第五章让渡船晚开一刻\"}]"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"target_ref":{"enum":["F5"]}},"not":{"anyOf":[{"required":["chapter_title"]},{"required":["join"]}]}},
        {"properties":{"target_ref":{"enum":["H2"]}},"not":{"required":["working_design_ref"]}}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "F5",
  "body": "船夫把缆绳在桩上又绕了一圈。“再等等。”",
  "used_materials": ["M1", "M2"],
  "working_design_ref": "W5",
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18A 本次调用的唯一回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "append_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "章末追加",
      "join": "paragraph",
      "working_design_ref": "W5",
      "summary": "第五章《夜航》章末追加稿已准备。沿用原末尾换行，没有另加空行。尚未交稿，请连同原章审读。",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O18",
  "budget_after": null
}
```

**核准完成并真实交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D18",
  "position": "第五章《夜航》",
  "scope": "章末追加",
  "join": "paragraph",
  "working_design_ref": "W5",
  "production_write_performed": false,
  "summary": "第五章《夜航》末尾的追加稿。仅含新增内容，原章未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="append-handoff-proof"></a>

### 15.7 验证范围及原任务

**应用还须保障的效果。** 只在同一有效请求中绑定作者要求、底稿身份与真实末尾，保存原追加与新接点各自的接法，核题文共同成败。按原文、实际操作和真实接法还原自检稿、交付预览和正式采用效果。旧稿已有手改、部分已经入书或底本发生变化时分别核实。禁用重复追加不能靠删除内容相似的文学重复来实现。现有纯函数[追加正文](../../../apps/novel_domain/lib/novel_domain/prose_document.ex#L51-L59)配合[当前正式分隔](../../../apps/novel_domain/lib/novel_domain/prose_text.ex#L11-L16)在两侧各已有一个 LF 时会得到四个 LF。定稿规则保留原来的两个。正式路径与预览尚未完成这项适配前不开放无法兑现的接法。

**静态核对。** 从本文回读 8 份原生声明及 32 个 JSON 示例块，与原六例逐项比对实参和声明的结构约束。项目现有 `NovelCommon.Contracts.ToolArgumentSchema` 纯校验入口和 Ajv 分别核对 156 份参数，21 份符合预期、另 135 份按预期拒绝，覆盖全部 11 个输入字段。包括同一稿交付与试写互斥，漏交用途、旧稿与新文字混填、未知底稿或材料、误传改题、跨底稿挪用接法或工作设计、待交自修多传交付选择等。另逐例核对准备回执不提前给出新交付引用。原文前后是否实际含换行、是否真的重复接写、原件能否完整恢复与作者所指是否正确，不能靠参数形状验证。本轮未接入生产工具或运行真实模型、桌面验收。

**状态。** 2026-12-29 作者确认 18A 的工具级指令、动态可选项、待交自修分支、准备回执及最终交付反馈整体定稿。沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#append-prose-review) 及 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 对照[交付衔接](2026-12-29-pre-delivery-self-review.md#handoff-five)核实际请求、同版检查、交付、重开、原稿保护和授权内的正式操作。[18B 调整稿](#revise-prose-handoff)同日整体定稿。

<a id="revise-prose-handoff"></a>

## 16. 18B 局部修订接入交前自检（2026-12-29 作者确认整体定稿）

**圈到几个字就只交这几个字的替换，按片段改就交那一片改后的完整文字。** 同一份稿有几处关联修改，按改前的同一版一次列齐。主创看改后的人物所知、行动和前后因果，应用把未涉及的文字、手改、范围和交付意图保留下来。作者说“只把你改成我”，最后应能对照出动的是这一个字。

[设计与真实证据](#revise-handoff-scope) · [四段指令和动态句](#revise-handoff-words) · [专用分支](#revise-handoff-special) · [参数及操作](#revise-handoff-fields) · [版本和范围](#revise-handoff-limits) · [反馈](#revise-handoff-receipts) · [十个完整请求示例](#revise-handoff-cases) · [验证与原任务](#revise-handoff-proof)

<a id="revise-handoff-scope"></a>

### 16.1 已有设计、当前实现与本次建议

| 层次 | 对本次修订的影响 |
|---|---|
| 已定设计 | [原 18B](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose)保留明确选区、同版多项、首尾引用、插入、删除、题文同改、局部加续写、试改和补正。按[四项原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)及[持续创作目标](../00-vision-and-engineering-roadmap.md#iterative-authoring)，主创结合作者最新意图和全书影响判断怎样改，Application 绑定作品、会话、委托、底稿、操作与版本 |
| 已定交付 | [交付衔接方案 C](2026-12-29-pre-delivery-self-review.md#review-delivery)下只表达一次交稿意图。沿[17](#write-new-prose-handoff)、[18A](#append-prose-handoff)区分内部准备、待交、自检和实际交付。待交修订按原操作允许的范围处理。自检只交判断，不授予扩大修改的权利 |
| 当前实现 | 基线 `e24314b7`。[`propose_prose`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L18-L35) 分选区、正式章、指定稿、内部稿和改题等模式。[选区前后缀](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L28-L64)由应用还原。[普通片段修改](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L127-L215)校验原版上给出的完整连续引用序列。[现有修改](../../../apps/novel_domain/lib/novel_domain/prose_document.ex#L73-L104)支持文字替换和范围替换。[沿稿修改](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L378-L472)和[失败补正](../../../apps/novel_application/lib/novel_application/prose_correction.ex#L37-L66)已有部分能力 |
| 尚缺 | 独立 `revise_prose`、端点简写、插写、正式章局部删空、题文或续写联合提交、多项补正、差异反馈、待交版本上的自修和完整同版检查仍要打通。不能把新选项提前声明给实际应用 |
| 本次已定 | 维持原输入职责，按本次真实位置裁剪说明和选项。新增待交版自修的精简声明，不新增函数或操作类型。首次交稿先报 `prepared`。每次改动对照当次底稿，最后交付对照作者指定的原底稿，避免把中途改错又修回的内容算给作者 |

**为什么要这么设计。** 只读复核 [B92 的原请求坐标](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#local-revision-samples)和[第 96 章](2026-12-29-pre-delivery-self-review.md#review-cases)。以下数字描述同一部作品的几次实际操作，不能当成新工具的运行效果。

- 第 21 章，12 月 25 日 694 和 698 行，两次把 `t306` 后的真实换行 `b305` 写成 `b304`，原范围均被拒绝。第 83 章，12 月 27 日 909 行，一处从 `t35` 到 `t87` 的修改给了 105 个引用。端点简写让主创只抄两个引用，应用仍须核完中间全部原文。
- 第 44 章，12 月 27 日 40–42 行，同一底稿分两次调用改题、改文，实际产生了两份不同的交付。要题文同改，必须作为同一稿一次提交。
- 第 77 章，12 月 27 日 780–781 行，十项中前三项与同版原文相同。第 96 章，12 月 28 日 181 行，22 项中第 4、6、8、13、16、18 项逐字未变，16 项发生变化。按原文还原的结果与 184 行消息下标 116（从 0 起）的 4,243 字符交付原件逐字相同。两处对白仍写成补过秤。**有改动和改对了，需要分别核实。**

<a id="revise-handoff-words"></a>

### 16.2 普通修订的工具说明原文

**工具名**　`revise_prose`

四段按顺序组成一次 `description`。只插入适用的条件句，参数说明跟随实际开放的字段。专用分支见下节。标题、案例、表格和内部规则不发给模型。〈…〉只替换为当前合法、已核实的数据。

**能力用途**

> 在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。

**使用条件**

> 改字句、删补对白、在文中插写或局部重写时用。只接末尾、整稿重写、只调分段或改正式章名，各用对应操作。只讨论就直接回答。

**操作方法**

> 先读准作者指定版本中要改的原文。按最新取舍，照看人物此刻所知、前后因果和全书走向。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。

**参数及结果解释**

> 核对实际改动和未变项。“已准备”还没交稿。按提示审读合并后的完整章稿并提交自检。需再改就沿新版处理，符合要求后应用接着交稿，不重交原修改。收到实际交付结果才说已交稿，交稿或发题都不等于入书。结果不明先查记录。

**操作方法之后的条件句。** 确切绑定与待选二选一。多个范围并列时只给混合提示，具体范围、题名和操作随各自版本给出。已有引用就在原文旁，不重复整稿。

| 当次条件 | 发送原文 |
|---|---|
| 版本及范围已经核准 | 本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉 |
| 未绑定 | 只选作者要改的那一版。参考稿只供取材，不默认选最新稿。 |
| 可以补读或查证 | 版本或范围未列出，先核原件或补读缺少的部分，不改投其他稿。 |
| 正式章 | 修改正式章只交局部修改稿，正式采用前原章不变。 |
| 已交未采用的单份原件、早稿或手改 | 沿所选原件或作者已提交的手改版形成一份新版本，保留原稿。 |
| 尚未采用的追加稿 | 只改尚未采用的追加内容。采用新版时只追加修订后的这一份。 |
| 内部试稿 | 沿已读到的内部稿继续修改，保留此前改对的部分。 |
| 多类底稿并列 | 每版只用自己名下的引用和操作。核对实际交付范围，不合并不同稿的改动。 |
| 可以修改多处 | 一次只改一版。位置一律按本次改前的原文选择。分开的地方分项写，别把中间要保留的文字选进去。 |
| 需要说明引用 | 只用本次可改的原文引用，不猜编号。可改范围（数据）〈底稿及片段〉 |
| 只允许单片改字 | 这次每项只改一个文字片段，只填 ref 和 body。 |
| 可以插入 | 只在已给出的相邻位置插写。找不到位置先核原文，不用相似句代替。 |
| 可以改拟用章名 | 同稿还要改拟建章名时填 chapter_title。只改题就省略 items，used_materials 填 []。 |
| 原文与末尾可同改 | 同稿改文又要接写时，用 append_body。从改后的末尾只接一次。只接不改用末尾续写。 |
| 只可按段接 | 本次末尾只支持另起一段。必须紧接原句时不要擅自断段。 |
| 另有原样转交分支 | 原样交出已试改好的稿用 draft_ref，不重提修改项。 |
| 另有补正分支 | 补正只补回执列明的字段，不换稿，不重传改动。 |

只可试改时将结果段替换为“已内部试改不等于已交稿。核对实际改动和未变项，结果不明先查记录，不重复修改。” 若只有某一种内容可提交，不给无关分支和参数。普通题文同改、局部加续写都在同一次操作中完成，不能笼统要求从 `items`、`chapter_title` 和 `append_body` 中三选一。

<a id="revise-handoff-special"></a>

### 16.3 选区、改题、原样转交、补正与自修

**作者圈选。** 以下替换普通四段。即使跨片，也只有一个真实选区。让模型看到选中文字和必要上下文，不能把只读上下文变成第二个可改范围。

```text
只替换作者这次圈定的文字，保留选区外的原文和手改。发现其他问题可以指出，不擅自扩改。
用 body 写整个选区改后的文字。不要抄两侧原文，不另选底稿或片段，不改题或补结尾。选区（数据）〈选区〉
“已准备”还没交稿。按提示审读选区改后的完整章稿并提交自检。自检不扩大可改范围。符合要求后应用沿原请求交稿，不用重交。交稿或发题都不等于入书。结果不明先查记录。
```

**只改未入书稿所拟建的章名。** 中间行按实际绑定或可选版本替换。

```text
本次只改这份稿拟建的章名，正文和原取材保留。只交新题名，used_materials 填 []。不能用章名换位置，正式章改名用目录提案。
本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉
核对新旧题名和所指版本。按提示复核题名与成稿是否相合。“已准备”还没交稿，符合要求后应用沿原请求交稿，不要重提。交稿不等于入书。结果不明先查记录。
```

**仅原样交出内部修订稿。**

```text
本次只可原样交出已列出的内部修订稿。选 draft_ref，保留底稿关系和已经做过的修改，不重传文字或修改项。
按回执核对版本和实际变化。“已准备”还没交稿。按提示完成自检，应用接着交稿，不用重交。交稿不等于入书。结果不明先查记录。
```

**仅补正原调用。**

```text
只补正失败的原调用。选 correction_of，只补回执列明的字段，不换稿、不改范围、不重传改动。
按回执核对版本和实际变化。“已准备”还没交稿。按提示完成自检，应用接着交稿，不用重交。交稿不等于入书。结果不明先查记录。
```

**原样交出和补正都可选，没有新编辑入口。**

```text
原样交出已试改的版本选 draft_ref，补正失败的原调用选 correction_of。只选一种，不换稿，不重传改动。
按回执核对版本和实际变化。“已准备”还没交稿。按提示完成自检，应用接着交稿，不用重交。交稿不等于入书。结果不明先查记录。
```

原调用漏填用途且允许试改时，在补正中仍需明确用途。只有内部试改资格时采用内部试改结果句。没有任何可办分支就不提供工具。

**同一待交稿需要局部自修。** 仅在已形成唯一待交版、主创已读准这一版、自检有明确问题且原范围和自主修订次数允许时开放。应用提供原来已经选好的交付要求，不让主创再选择一次。这里只插入本版实际可用的片段、操作和范围句。

```text
只修正当前待交稿中已查明且允许改的地方。原交稿选择已保留。
对照当前稿和未解问题，一次列齐能改准的地方。只用本版可改的引用，不要重复上次已完成的改动。
本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉
只用本次可改的原文引用，不猜编号。可改范围（数据）〈底稿及片段〉
改后核对实际差异，按提示审读新版完整章稿，复核受影响的内容。未解决的地方如实指出，不要重新请求交稿。
```

**同一待交稿仅允许修正原选区。**

```text
只修正当前待交稿中原选区对应的文字。原交稿选择已保留。不要把选区扩到相邻句。
用 body 写整个选区改后的文字。不要抄两侧原文，不另选底稿或片段，不改题或补结尾。选区（数据）〈选区〉
改后核对实际差异，按提示审读新版完整章稿，复核受影响的内容。未解决的地方如实指出，不要重新请求交稿。
```

**同一待交稿仅需纠正拟用题名。** 只在原操作允许、指向明确且本次确有改题资格时开放。

```text
只修正当前待交稿的拟用章名。原交稿选择已保留。只给新章名，used_materials 填 []。
本次已选底稿，直接沿用，不传 target_ref（数据）〈底稿〉
改后核对实际差异，按提示审读新版完整章稿，复核受影响的内容。未解决的地方如实指出，不要重新请求交稿。
```

若作者刚改变目标、稿件或交付要求，先核新委托。自修不改变原来拟建、追加、局部替换或整体替换的范围。17 起稿修两句仍交一份新章。18A 待交追加稿只能修可改的新增部分，不能改原正式章。18C 可核的待交版本局部修正后仍交原范围的完整替换。18D 的排版任务不能借 18B 改字。自修第二轮按需，到限仍复核，不能用换稿号或补正重置轮次。

<a id="revise-handoff-fields"></a>

### 16.4 参数原文及合法组合

**12 个顶层字段按实际分支给出，`items` 内最多 4 个字段。** 不是要求每次填满。精确选区与普通改稿二选一，内部成果原样转交、失败补正和本次新修改分开。一次只处理一份稿。

| 这次的需要 | 最少给出的修改内容 | 同稿边界 |
|---|---|---|
| 精确选区 | 顶层 `body` | 不选目标、不传片段、不改名、不补结尾。首次只提供交付用途 |
| 普通局改 | 非空 `items` | 同一版一处一项。只改单个文字片时，每项只填 `ref` 和 `body` |
| 只改拟建章名 | `chapter_title`，`used_materials=[]` | 不交正文和修改项，首次只请求交付。正式章改名走 19 |
| 改文并改拟用章名 | `items` 和 `chapter_title` | 同一底稿、两项都有资格。不能分两次新建修订稿 |
| 改文并接写 | `items` 和 `append_body` | 还须具备本版末尾资格。可同稿改题须另核改题资格。只有追加或追加同时改合资格题名走 18A |
| 原样交出内部修订稿 | `draft_ref` | 只选本工具的内部修订成果，不重新执行原修改。要再改时读回原文并选作底稿 |
| 只补失败参数 | `correction_of` 和允许补的字段 | 只能补被核准的用途、交付组合或完整取材选择。改位置、改正文、改题名或重选版本都要重新核 |
| 已绑定的待交自修 | `items` 或严格选区 `body` 或只改拟用题名 `chapter_title`，另给 `used_materials` | 按原授权只给适用的一种写法。合法同稿组合仍按实际资格。原请求的用途、确认及答后安排不重报。不能拿来替代首次交付 |

普通新修订和原样转交另填 `used_materials`、`purpose`。首次请求交付明确填 `request_confirmation`。`false` 禁止答后安排，`true` 才要求 `after_answer`。试改不带确认字段。普通未绑定的局改或改题还需 `target_ref`。正式章局部清单、严格选区、只改题和原样交出仍只允许 `deliver`。仅具备资格的单份稿件才提供 `draft`。补正遵循原失败回执，不能擅改已确定的用途。待交自修只在单独的、目标和交付意图已经有效绑定的声明中免填，不能通过普通声明的参数缺失触发。

| 字段 | 何时提供 | 发给主创的原文 |
|---|---|---|
| `target_ref` | 未绑定版本时必填，动态字符串枚举 | 只选一个本次可改的底稿引用。核对章名、稿次、手改和允许范围。可选底稿（数据）〈底稿〉 |
| `body` | 仅严格选区。允许删空时 | 只写整个选区替换后的文字，保留所需换行。作者明确要删除整个选区时，才填空字符串。 |
| `body` | 选区不允许删空时替换 | 只写整个选区替换后的文字，保留所需换行。此处不能删空。 |
| `items` | 普通正文修改必填，非空数组 | 每项改同一版的一处。一次列齐相关修改。同一片里改几处合成一项。不同场或不连续处分别列项，范围不要重叠。 |
| `items[].ref` | 当次真实片段，必填 | 原样选择本次可改的片段。改一片选它，改连续范围选起点，插写选紧邻的原文。 |
| `items[].end_ref` | 仅在多片替换时必填，包含末片 | 连续改多片时选最后一片，包含末片和中间的文字与换行。不能跨过未读、要保留或换场的部分。单片和插写省略。 |
| `items[].operation` | 单片文字替换为默认，其他动作显式选择 | 只改一个文字片段通常省略。只选本次提供的操作。 |
| `items[].body` | 每项必填，支持插写时 | 替换时写所选范围改后的完整内容，保留其中不想改的字句。插写时只写新增内容，带上实际需要的换行。 |
| `chapter_title` | 仅拟建本章且允许改题，非空 | 只在本次要改拟建章名时填新章名。沿用原名就省略。不能借改题换章。 |
| `append_body` | 修正文且允许同时续写，非空 | 同一稿还有局部文字修改时，才写末尾新增的正文。不重抄原结尾，不在修改项里再加一次。 |
| `join` | 仅附带续文且两种接法可用 | 通常省略，paragraph 另起一段。紧接改后的末句或同段继续才填 inline。不能删改已有换行。 |
| `used_materials` | 不重复的本次材料短引用列表 | 只选这次修订实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重列沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）〈材料〉 |
| `purpose` | 按资格列 `draft` 和 `deliver` | 作者要看改稿就选 deliver。仅供自己推敲才选 draft，不传确认或答后字段。 |
| `request_confirmation` | 请求交付时必填布尔值 | 只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。 |
| `after_answer` | 仅请求确认时，枚举 `continue`、`finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 仅原样转交时，限本次可恢复的内部修订稿 | 只选已试改完成的内部修订稿，原样请求交付。还要改它时读准相关部分，选它作底稿。可原样交出（数据）〈内部稿〉 |
| `correction_of` | 仅补正时，限真实配对回执 | 选失败回执给出的 correction_ref，只补该回执列明的字段。不能换底稿、改范围或改正文。可补正项（数据）〈补正项〉 |

**实际允许哪些操作就给哪些说明。** 这里只给普通单片替换时省去 `operation` 与 `end_ref` 两个字段。有多种操作时省略操作仍只代表 `replace_text`，不能根据正文是否为空或是否有末片猜测删除或跨片。

| 操作 | 位置要求 | 原文 |
|---|---|---|
| `replace_text` | 一个文字片，非空且无换行 | replace_text 只换一个文字片段，不引入换行。 |
| `replace_range` | 同一实际场的连续范围。单片可不传 `end_ref` | replace_range 替换完整范围。跨片、删空或连同文字改换行时用。要改变原换行就把它选入范围。 |
| `insert_before` | 有效锚点前，不填 `end_ref` | insert_before 在所选片段前插入，保留原片段。 |
| `insert_after` | 有效锚点后，不填 `end_ref` | insert_after 在所选片段后插入，保留原片段。 |

**字段的条件性替换文字。**

| 条件 | 实际原文 |
|---|---|
| 仅单片可改，`ref` | 只选本次给出的一个文字片段。 |
| 只有替换，`ref` | 改一处选该片段，连续替换选起点。 |
| 单片文字，`items[].body` | 填写这一片改后的完整文字，保留其余字句，不带换行。 |
| 可改范围、不能插写 | 写所选范围改后的全部内容，保留其中不想改的字句。 |
| 确有资格删空，追加一句 | 明确删除所选范围时用 replace_range 并填空字符串，不用空格占位。 |
| 不可删空 | 本次不能将所选内容删空。 |
| 只改题名 | 只改拟建章名时填 []，沿用原稿依据。 |
| 没有新增材料选项 | 本次没有可另选的材料，填 []。缺少会影响改稿的原文或取舍时先查证。 |
| 原样交出，可增加依据 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交出，无新增依据 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 只能交稿 | 本次只可填 deliver，请求交给作者。 |
| 只能试改 | 本次只供内部试改，填 draft，不传确认或答后字段。 |
| 只可供读 | 本次只可填 false，不传 after_answer。 |
| 原调用漏用途 | 补 purpose。内部试改填 draft，不传确认字段。交给作者填 deliver，同时补齐本次交付选择。 |
| 补交付选择 | 只补交付选择。只看稿填 false，省略 after_answer。随稿确认填 true 并给出 after_answer。 |
| 补答后安排 | 仍需随稿确认时补 after_answer。改为只看稿就填 request_confirmation=false，省略 after_answer。 |
| 补实际取材 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |
| 补材料无可选值 | 只补本稿的取材选择。本次没有可选材料，确实未取材才填 []。 |

<a id="revise-handoff-limits"></a>

### 16.5 怎样让主创容易选对，应用能核准

**版本和范围。** 本节是应用职责，不能全部塞进模型说明。

| 来源 | 写之前 | 实际审读与交付 |
|---|---|---|
| 严格选区 | 准确绑定已提交版本及这一个真实连续选区。选区内原字要实际可见。即使跨片也只交整个选区的新文字 | 应用保留两端原字、空格和换行。审读改后完整章稿，授权始终只到选区。选区只读权限不足以看全文时，保留未核范围，不能声称通读或擅取未发编辑 |
| 正式章 | 作者最新输入后沿 07 取得同版修改范围，位置需要时查 05。写前不强制读完整章 | 应用合并实际场稿供自检。交一份可对照的局部修改稿，采用前正式章不变，空场、其他场及未选部分保留 |
| 未采用原稿、作者指定早稿或已发送手改 | 25B 或等价的可核原件供给，读准所指版本和相关片段。仅改题也要有原件及题名资格 | 沿原拟建、原空对象或原替换范围交一份派生稿。历史稿不覆盖，不能把另一版的手改混入 |
| 未采用的追加稿 | 核追加稿本身的片段和所依正式章版本 | 看正式章接上修后追加稿的整章，只交修订后的追加部分。不能改前面正式正文。采用新版只追加一次 |
| 内部稿 | 本书、本会话、本次运行和委托可恢复，继续改之前读准这一版 | 沿原范围继续试改或提出交稿。试改结果本身没有作者可见交付和写入权 |
| 待交版 | 可恢复当前改后内容、实际需改位置和原授权。普通改用当前片段，严格选区只能用改后对应选区 | 自修只更新本次待交版，保留原交付要求和轮次。新版本须核完整覆盖及受影响判断。最后交付对照作者选的原始版本 |
| 只有清单、预览、摘要、搜索命中或其他会话线索 | 先取得合法的真实原件。只读资格不提供修订。重开或换会话重核所指和权限 | 不把历史引用当作当前可改文字，不把一处差异当成整份稿，也不自动改投正式原文 |

1. **同一段号可能属于不同稿。** 先确认书、会话、委托、所选对象、手改和版本。每项位置都以同一份改前稿为准。只有一个合法候选也不能代替作者选择。标签和可见引用随各版分别给出。未绑定时先选 `target_ref`，不能借另一版的可用范围、章名或末尾。05 的 `for_operation=revise_prose` 只核位置，不授权改字。
2. **选区与片段分开。** 只圈“你”就只交“我”。若作者圈的是一整句，就交这一整句改后的内容。普通 `t9` 即使只改一个字也要交该片改后的完整文字。片内没打算改的字不能遗漏。选区不允许删空时不开放空字符串。作者仅允许改几个字，即使能读整章也不允许更改其他字。
3. **连续范围不靠算号。** 取已读的 `tN` 文字片或 `bN` 真实换行。应用按本版原始顺序展开包含终点的完整区间，逐片核对来源、同场、连续、已读及权限。不得跨过未读页、明确保留区或合成场间分隔。可见范围天然分成几段时，按已核的连续区间限制起止组合。长范围无需让主创逐一抄写中间引用。自检用的 `refs` 不能直接当成修改资格，原文位置可准确映射时应用给当次真正可用的编辑引用。
4. **多项合成。** 一个片段里改几处写成一项。不连续或跨场的改动分项，不能重复、覆盖、倒置同一区间或从不同底稿拼接。同次各项不使用前一项执行后才出现的新片号。要保留的中间段不能被顺带圈入。若同一处被两个修改影响，先整理成不冲突的同稿方案。全部核准后才形成一份结果。
5. **插入和删除。** 插入要有足以确定同场位置的真实相邻原文。同一间隙只给一种明确的锚点和方向，插入不删锚点。显式保留所需换行。改文时要删去相邻换行，应把相应 `bN` 包进范围，应用不顺带吞掉换行。不得清空一份稿或任一原本有正文的场。漏字段和空格不能推断为删除。删光选区后不能把邻句自动当新选区。只有实际能保护空场、边界和未改原文的分支才提供删除。
6. **改文、改题和补结尾。** 题名随文修改以同一底稿、预览和操作为准，正式改名另办。局改并追加要同时满足[18A](#append-handoff-join)的同版末尾资格。先按原位置完成局改，再核改后的实际末尾，按新旧两侧的换行和接法只接一次。若新末尾已经换行，不能把 `inline` 强行套上去。补结尾不作为第二个独立交付。插入不能冒充末尾追加，不能用很多局部项绕过明确的整体重写条件。
7. **未变和不合法分开。** 某一处合法但与原文相同，可以保留其他有效改动并标清这一项未变。题名、末尾另核。全部实际相同就不生成新稿，不能把同文尝试算作一轮自主修订。任何一处不合法，整份不产生新版本，题名和结尾也不单独交。已有合法版本保留。明确错误尚未解决时不把它当作完成稿。
8. **自修后的来路。** 复核只向主创提供当前待交版已核位置和仍应解决的问题。历史短引用不能自动指向新内容。若已删、已移或授权无法准确对应，不把相邻原文当替代。应用在交付前核准原操作与最终稿可以按同一底本准确还原。真实接续要保住多次修改的来路，不要求主创重传历史操作。

<a id="revise-handoff-receipts"></a>

### 16.6 实际反馈原文、纠错和恢复

**每次 18B 调用只有一个原生回执。** 沿用七个外层字段。按真实情况选范围、差异和状态句。〈版本〉须能分辨原稿、早稿、已提交手改、内部试改和当前待交版。`data.content.changes` 沿原项次序提供可辨位置、实际替换前后或明确的未变项。插入说明相邻位置、新增内容和方向，不把保留的锚点误报为被替换。题名及末尾单独说明。大段原文按需给有标记的节选和合法回查路径，不为说明结果再抄全文。

**第一类　操作范围与实际差异。**

| 真实范围 | 原文 |
|---|---|
| 正式章 | 〈章〉局部修改稿，正式原章未改。 |
| 已有单份原稿或手改 | 沿〈版本〉修订，原位置和未涉及的原文保留。 |
| 追加稿 | 只修改〈版本〉的追加内容。采用新版时只追加修订后的这一份。 |
| 严格选区 | 只替换了〈版本〉的选区，选区外原文未动。 |
| 只改拟建题名 | 拟用章名从《〈旧题〉》改为《〈新题〉》，正文未动。 |
| 一处或多处实际变化 | 正文实际改动第〈序号〉项。 |
| 插入 | 第〈序号〉项在〈位置〉插入了新文字，原片段保留。 |
| 删除 | 第〈序号〉项已删除〈范围〉。 |
| 同稿改题 | 拟用章名从《〈旧题〉》改为《〈新题〉》。 |
| 局改同时接写 | 已按〈实际接法〉从改后的末尾接入新增内容。 |
| 有相同项 | 第〈序号〉项与原稿相同，未改。请核对作者要求。 |
| 对照 | 第〈序号〉项原文“〈原文〉”，改后“〈新文〉”。 |
| 差异节选 | 第〈序号〉项只显示部分差异，需要核实完整文字时请读回这一版。 |

**第二类　这次调用实际办到了哪里。**

| 情况 | 原文 |
|---|---|
| 内部试改 | 已内部试改，尚未请求交付。需要核对时读回这一版，原样交出可用 draft_ref。 |
| 修订稿准备成功 | 修订稿已准备，尚未交稿。请对照作者要求审读合并后的完整章稿并提交自检，不用重交修改项。 |
| 选区已替换 | 修订稿已准备，尚未交稿。请核对改后的整句和前后关系。选区外仍不可改。 |
| 只改拟用题名 | 改题稿已准备，尚未交稿。请核对新题与本稿的关系。 |
| 原样转交 | 已按原底稿和原改动准备这份内部修订稿，尚未交稿。请按提示完成自检，不重做修改。 |
| 已补正 | 〈实际补正项〉已补齐。 |
| 已选随稿确认 | 原确认要求已保留，当前未发题。 |
| 已经有有效待交请求的自修 | 已更新本次待交稿，原交付选择保留。尚未交稿，请按新版复核受影响的内容。 |
| 相同项占全部 | 本次没有产生新稿。〈项目或题名〉与底稿相同。请核对作者要改的具体内容。 |
| 已准备，重复提稿 | 同一份修订稿已准备，尚未交稿。请沿这份稿继续，不要把相同改动再做一遍。 |

`ok` 只按该次工具交换解释。试改时才给可恢复的 `draft_ref`。请求交稿并已准备时沿 17 和 18A 给 `tool=revise_prose`、`status=prepared`、实际范围和差异。不能提前给本次新稿的 `artifact_ref`、`question_ref`、等待状态或新的入书资格。已补正时接实际用途结果。同文没有新版本时不给“已准备”或“已交稿”。自修无变化仍保留原待交状态和原问题，不能把先前已有的状态误报成刚才办成的新结果。

**第三类　缺少依据、参数错误或无法成立。** 操作前只指出真实需要的查法。有实际调用才配对结果。参数未受理加“未执行。”，确认没有交付时加“未交稿。”，试改未成立用“未形成内部稿。”。模型阅读的项次从 1 开始，错误路径保留从 0 开始的实际下标。不能回显无权查阅的原文。

| 条件 | 原文 |
|---|---|
| 需正式原文 | 用 read_chapter 读取〈章及所缺范围〉的同版原文，目录或搜索命中不能代替。 |
| 需交付原件 | 用 read_delivery 读回〈稿件或手改版〉的相关原文，不拿正式章或其他版本代替。 |
| 需续读 | 还缺〈范围〉。用〈读口〉的 cursor 传回〈续读标记〉，补读同一版后再改。 |
| 版本不明确 | 〈底稿差别〉。先核对作者指的是哪一版，不自动选择最新稿。 |
| 选区越界 | 本次只允许替换作者选中的内容。请只交选区的新文字，不能同时改题、改别处或补结尾。 |
| 选区无法还原 | 当前无法核准原选区在新版中的范围。请先核对所指原件，不改用附近的相似句。 |
| 版本失效 | 无法核实〈版本〉仍适用。请读回指定原件，核实范围后再改。不要套用其他版本的片段引用。 |
| 底稿不可改 | 〈所指对象〉只供〈允许用途〉。〈实际原因及查法〉。 |
| 缺少或越过真实范围 | 第〈序号〉项的〈引用〉不适用。〈未读、缺片、顺序或边界原因〉。请按同一版改前原文核对。 |
| 范围缺终点 | 第〈序号〉项要替换多片时，选 replace_range 并在 end_ref 填最后一片。 |
| 范围重叠 | 第〈甲〉项和第〈乙〉项重叠。请按同一版原文整理成不重叠的修改，一次提交整份方案。 |
| 跨场 | 第〈序号〉项越过真实场的边界。请按场拆成同一稿内的多项，保留场间分隔。 |
| 片内换行 | 第〈序号〉项涉及换行。确需连同文字改写时用 replace_range 并选全原范围。只调分段用分段操作。 |
| 删除不成立 | 第〈序号〉项不能按当前范围删除。〈具体限制〉不要填空格占位。 |
| 插入不成立 | 第〈序号〉项的插入位置尚未核实。请核对〈相邻原文〉及所在场，不改用章末追加。 |
| 改题不成立 | 〈版本〉不能这样改名。请核对题名归属，未另交只改正文的稿。 |
| 末尾不成立 | 还不能在〈版本〉末尾加字。〈缺末页、接法或范围原因〉。未另交只改前文的稿。 |
| 无局改、仅追加 | 只接写末尾用 append_prose。要一起修改原文时才给 append_body。 |
| 取材不成立 | 〈材料及原因〉。先核对实际取材和当前取舍，不要删去真实来源来通过。 |
| 未选定确认方式 | 给作者看填 request_confirmation=false。确需随稿确认且本次允许时，才填 true 并给出 after_answer。 |
| 只供阅读 | 已选只看稿，省略 after_answer。 |
| 自修重复选交付 | 原交付选择已保留，请去掉〈多传的字段〉，只交这次要改的内容。 |
| 原调用不能恢复 | 〈引用〉无法复用。〈原因〉请先核对原调用与回执，不换成最近一稿。 |
| 同批结果尚未回传 | 先取得〈所需结果〉的实际回执，再使用其中可用的引用。 |
| 其他参数错误 | 请按本次声明修正〈字段及原因〉。数组下标从零开始。 |

示例。“未交稿。第 1 项包含 t54 到 t55，第 2 项又选了 t55，两项重叠。请合并这两项并保留其余修改，一次重交本稿方案。题名也未单独交付。” 可以附 `items[1].ref` 的实际错误路径。**改动本身错了，重交同一版完整修改方案。只有元数据可补时，才不用重交修改内容。** 不能静默删除错误项，也不能以局部失败为由要求重写整章。

**第四类　补正和恢复。**

| 情况 | 原文 |
|---|---|
| 允许补正 | 未交稿、未发题、未入书。〈问题〉用 correction_of 引用本回执，只补〈允许的字段和选项〉，不重传修改内容。 |
| 已有交付证据 | 本次没有重复交稿。请沿原交付记录核对版本和处置结果。 |
| 结果未知 | 本次修订结果待核。先查原调用和交付记录，不重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读。 |
| 仅讨论 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |

只有原操作、所选版本、每项内容、范围、题名与末尾要求、实际依据均可还原，确定未交且没有同一次待交工作在接续，才给 `correction_ref` 和实际可补的 `errors`。原用途明确时不能改为另一种。只按最新有效回执补。查 08 原调用与配对结果、25 实际原件和当前问答进度各用合法入口，完全断线不造失败回执。未证实结果前不根据 `retryable`、同文或“界面没出现”重新提交。

**第五类　自检与实际交付。** 以下分别由[已定自检工具](2026-12-29-pre-delivery-self-review.md#self-check-replies)和提交后的[应用事实](2026-12-29-pre-delivery-self-review.md#handoff-commit)提供，不给同一次 18B 调用再补一个结果。补查、裁决和正式入书各走原入口。终答失败不撤销已提交交付。

| 已核事实 | 后续反馈原文示例 |
|---|---|
| 仅有修改清单 | 目前只有差异，尚未核到合并后的完整章稿。先补齐本版实际原文。 |
| 同一问题还有一处 | 第一处已核。第二处对白仍待核，请对照新稿分别确认。 |
| 明确问题在选区外 | 此处不在作者允许修改的范围内。保留原文，说明它对本次要求的影响。 |
| 原问题需作者决定 | 先用已有答复。仍须作者亲选时，只问本次写法必须确定的分歧。 |
| 已到修订上限且仍违反明确要求 | 最终复核已收。停止自主改写，不能把这版当作完成稿交出。请说明完成了什么，哪里仍未解决。 |
| 只交稿成功 | 〈版本及实际范围〉已交稿，作者可读。未发确认题，未入书。 |
| 随稿确认并等待 | 已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 交付成立但明确未成题 | 已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 已登记，等待待核 | 已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 确认结果未知 | 已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |
| 同次交付和问答事务回滚 | 这次交付与附带确认均未保存。先前已保存的判断仍保留，先核对本次提交状态。 |

仅当真实提交成立才有 `status=delivered` 和新 `artifact_ref`。有明确来源时给 `revision_of` 和对应手改关系。登记问题才给 `question_ref`、`confirmation=registered` 及实际 `after_answer`，真实等答才给 `wait=awaiting_author`。已证明未正式写入才给 `production_write_performed=false`。原题仅在合法替换成立后更新，旧版本授权不转给新稿。已交稿只缺确认时按 23B 办，正式采用和舍弃沿 27A、27B。只需看稿时不主动加题或附自检清单。

<a id="revise-handoff-cases"></a>

### 16.7 十次请求的完整工具声明、调用和结果

沿[原七例](#revise-prose-examples)保留主创输入，再给三个对照。第 1 和 8 例为同一稿的两步，第 5 和 6 例也是同一份稿，其他例子彼此独立。人物、选项和短引用只用于展示，不从例子建立新的业务规则。每例展示 Chat 形式 `tools[]` 中的完整一项。本次实际发送时不附示例答案、表格和下次结果。

**先认清两个对照对象。** 准备回执的差异相对于这次修改前的版本。最终的交付对照相对于作者指定的起点。实际交付事实均假定应用已核实完整原文实际供给，同一主创已完成逐项判断，应用核过最终版本且真实提交成功。它们由原交付操作办理，只有需要继续的工作才再提供给模型，不是 18B 的第二条工具回执。

<a id="revise-request-1"></a>

#### 16.7.1 严格选区，初次改动多改了时间

沿用原例的整句选区和原调用，明确作者只要求把接人的人改成说话者本人，时间要留作“昨儿”。这次提交改对了人，却也把“昨儿”写成“上回”。允许读整章，只准改这句。应用能确认选区外未动。主创在合并后发现时间偏差，见例 8。

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "只替换作者这次圈定的文字，保留选区外的原文和手改。发现其他问题可以指出，不擅自扩改。\n用 body 写整个选区改后的文字。不要抄两侧原文，不另选底稿或片段，不改题或补结尾。选区（数据）{\"label\":\"拟建第六章《归舟》第二稿 · 作者手改版\",\"selected_text\":\"昨儿是你接的她。\"}\n“已准备”还没交稿。按提示审读选区改后的完整章稿并提交自检。自检不扩大可改范围。符合要求后应用沿原请求交稿，不用重交。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","description":"只写整个选区替换后的文字，保留所需换行。作者明确要删除整个选区时，才填空字符串。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次修订实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重列沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "上回是我接的她。",
  "used_materials": ["M1"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第六章《归舟》第二稿 · 已提交手改版 · 仅限所选一句",
      "changes": [
        {
          "item": 1,
          "ref": "选区",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "production_write_performed": false,
      "summary": "只替换了选区，选区外原文未动。修订稿已准备，尚未交稿。请对照作者要求核实改后的整句，并审读完整章稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O21",
  "budget_after": null
}
```

主创对照合并稿发现“昨儿”被改成了“上回”，时间不符合作者要求。此时不交付、不发题。按已给出的自检依据报出这一处问题，沿[第 8 例](#revise-request-8)修正。

<a id="revise-request-2"></a>

#### 16.7.2 选手改版，题文同改，删除两句及中间换行

两版已按真实身份提供相同的相关片段。选 H2 作者已提交的手改版，作者这次明确要说“上回”、改说话者、删除两句连同中间换行，并改拟用题名，交付后请作者确认。t9 与 t54 之间未完整提供，不给跨过这段的组合。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。\n改字句、删补对白、在文中插写或局部重写时用。只接末尾、整稿重写、只调分段或改正式章名，各用对应操作。只讨论就直接回答。\n先读准作者指定版本中要改的原文。按最新取舍，照看人物此刻所知、前后因果和全书走向。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n只选作者要改的那一版。参考稿只供取材，不默认选最新稿。\n版本或范围未列出，先核原件或补读缺少的部分，不改投其他稿。\n沿所选原件或作者已提交的手改版形成一份新版本，保留原稿。\n一次只改一版。位置一律按本次改前的原文选择。分开的地方分项写，别把中间要保留的文字选进去。\n只用本次可改的原文引用，不猜编号。可改范围（数据）{\"versions\":[\"D2\",\"H2\"],\"text\":{\"t9\":\"昨儿是你接的她。\",\"t54\":\"“借你的秤用用。”\",\"b54\":\"\\n\",\"t55\":\"“拿去吧。”\"}}\n同稿还要改拟建章名时填 chapter_title。只改题就省略 items，used_materials 填 []。\n核对实际改动和未变项。“已准备”还没交稿。按提示审读合并后的完整章稿并提交自检。需再改就沿新版处理，符合要求后应用接着交稿，不重交原修改。收到实际交付结果才说已交稿，交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["D2","H2"],"description":"只选一个本次可改的底稿引用。核对章名、稿次、手改和允许范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《归舟》第二稿原件\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《归舟》第二稿 · 作者已提交手改版\"}]"},
        "items": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "object",
            "properties": {
              "ref": {"type":"string","enum":["t9","t54","b54","t55"],"description":"改一处选该片段，连续替换选起点。"},
              "end_ref": {"type":"string","enum":["b54","t55"],"description":"连续改多片时选最后一片，包含末片和中间的文字与换行。不能跨过未读、要保留或换场的部分。单片和插写省略。"},
              "operation": {"type":"string","enum":["replace_text","replace_range"],"description":"只改一个文字片段通常省略。只选本次提供的操作。replace_text 只换一个文字片段，不引入换行。replace_range 替换完整范围。跨片、删空或连同文字改换行时用。要改变原换行就把它选入范围。"},
              "body": {"type":"string","description":"写所选范围改后的全部内容，保留其中不想改的字句。明确删除所选范围时用 replace_range 并填空字符串，不用空格占位。"}
            },
            "required": ["ref","body"],
            "additionalProperties": false,
            "oneOf": [
              {
                "properties": {
                  "ref": {"type":"string","enum":["t9","t54","t55"]},
                  "operation": {"type":"string","enum":["replace_text"]},
                  "body": {"minLength":1}
                },
                "not": {"required":["end_ref"]}
              },
              {"required":["operation"],"properties":{"operation":{"enum":["replace_range"]}},"not":{"required":["end_ref"]}},
              {
                "required": ["operation","end_ref"],
                "properties": {"operation":{"enum":["replace_range"]},"ref":{"enum":["t54"]},"end_ref":{"enum":["b54","t55"]}}
              },
              {
                "required": ["operation","end_ref"],
                "properties": {"operation":{"enum":["replace_range"]},"ref":{"enum":["b54"]},"end_ref":{"enum":["t55"]}}
              }
            ]
          },
          "description": "每项改同一版的一处。一次列齐相关修改。同一片里改几处合成一项。不同场或不连续处分别列项，范围不要重叠。"
        },
        "chapter_title": {"type":"string","minLength":1,"description":"只在本次要改拟建章名时填新章名。沿用原名就省略。不能借改题换章。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次修订实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重列沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["target_ref","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},
          "required": ["request_confirmation"],
          "not": {"required":["after_answer"]}
        },
        {
          "properties": {"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},
          "required": ["request_confirmation","after_answer"]
        }
      ],
      "anyOf": [{"required":["items"]},{"required":["chapter_title"],"properties":{"used_materials":{"maxItems":0}}}]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "H2",
  "items": [
    {
      "ref": "t9",
      "body": "上回是我接的她。"
    },
    {
      "ref": "t54",
      "end_ref": "t55",
      "operation": "replace_range",
      "body": ""
    }
  ],
  "chapter_title": "回潮",
  "used_materials": ["M1"],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "拟建第六章《回潮》· 沿第二稿已提交手改版派生",
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        },
        {
          "item": 2,
          "ref": "t54",
          "end_ref": "t55",
          "before": "“借你的秤用用。”\n“拿去吧。”",
          "after": ""
        }
      ],
      "chapter_title": "回潮",
      "production_write_performed": false,
      "summary": "已沿第六章第二稿的作者手改版准备修订稿。正文实际改动第 1、2 项，拟用章名从《归舟》改为《回潮》。已保留随稿确认要求，尚未交稿、发题。请按新版自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O22",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D22",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D2",
    "source": "已提交手改版"
  },
  "chapter_title": "回潮",
  "changes": [
    {
      "item": 1,
      "ref": "t9",
      "before": "昨儿是你接的她。",
      "after": "上回是我接的她。"
    },
    {
      "item": 2,
      "ref": "t54",
      "end_ref": "t55",
      "before": "“借你的秤用用。”\n“拿去吧。”",
      "after": ""
    }
  ],
  "question_ref": "Q22",
  "confirmation": "registered",
  "wait": "awaiting_author",
  "after_answer": "continue",
  "summary": "沿第六章第二稿的作者手改版形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1、2 项。本稿拟用章名从《归舟》改为《回潮》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
}
```

</details>

<a id="revise-request-3"></a>

#### 16.7.3 正式章改一处、插一句并接结尾

以改前原文为准，t8 前方的原文已换行。第一项替换 t3，第二项插在 t8 前，末尾另接一段。只有原章不变的局改交付资格，不能把它作为内部试稿。这里的同段选项假设已具备一致的合并、回读和采用能力。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。\n改字句、删补对白、在文中插写或局部重写时用。只接末尾、整稿重写、只调分段或改正式章名，各用对应操作。只讨论就直接回答。\n先读准作者指定版本中要改的原文。按最新取舍，照看人物此刻所知、前后因果和全书走向。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"第五章《夜航》正式版\"\n版本或范围未列出，先核原件或补读缺少的部分，不改投其他稿。\n修改正式章只交局部修改稿，正式采用前原章不变。\n一次只改一版。位置一律按本次改前的原文选择。分开的地方分项写，别把中间要保留的文字选进去。\n只用本次可改的原文引用，不猜编号。可改范围（数据）{\"t3\":\"她说：“我知道。”\",\"t8\":\"船夫收了跳板。\",\"before\":[\"t8\"],\"end\":\"她没有再喊。\"}\n只在已给出的相邻位置插写。找不到位置先核原文，不用相似句代替。\n同稿改文又要接写时，用 append_body。从改后的末尾只接一次。只接不改用末尾续写。\n核对实际改动和未变项。“已准备”还没交稿。按提示审读合并后的完整章稿并提交自检。需再改就沿新版处理，符合要求后应用接着交稿，不重交原修改。收到实际交付结果才说已交稿，交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "object",
            "properties": {
              "ref": {"type":"string","enum":["t3","t8"],"description":"原样选择本次可改的片段。改一片选它，改连续范围选起点，插写选紧邻的原文。"},
              "operation": {"type":"string","enum":["replace_text","insert_before"],"description":"只改一个文字片段通常省略。只选本次提供的操作。replace_text 只换一个文字片段，不引入换行。insert_before 在所选片段前插入，保留原片段。"},
              "body": {"type":"string","minLength":1,"description":"替换时写所选范围改后的完整内容，保留其中不想改的字句。插写时只写新增内容，带上实际需要的换行。"}
            },
            "required": ["ref","body"],
            "additionalProperties": false,
            "oneOf": [
              {"properties":{"operation":{"type":"string","enum":["replace_text"]}}},
              {
                "required": ["operation"],
                "properties": {"ref":{"type":"string","enum":["t8"]},"operation":{"type":"string","enum":["insert_before"]}}
              }
            ]
          },
          "description": "每项改同一版的一处。一次列齐相关修改。同一片里改几处合成一项。不同场或不连续处分别列项，范围不要重叠。"
        },
        "append_body": {"type":"string","minLength":1,"description":"同一稿还有局部文字修改时，才写末尾新增的正文。不重抄原结尾，不在修改项里再加一次。"},
        "join": {"type":"string","enum":["paragraph","inline"],"description":"通常省略，paragraph 另起一段。紧接改后的末句或同段继续才填 inline。不能删改已有换行。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M2"]},
          "uniqueItems": true,
          "description": "只选这次修订实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重列沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"作者要求保留船夫的秘密\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["items","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "anyOf": [{"required":["append_body"]},{"not":{"required":["join"]}}]
    }
  }
}
```

**主创调用实参**

```json
{
  "items": [
    {
      "ref": "t3",
      "body": "她点了点头。"
    },
    {
      "ref": "t8",
      "operation": "insert_before",
      "body": "那只手从袖中伸出来，又缩了回去。\n"
    }
  ],
  "append_body": "直到灯火转过芦苇荡，她才松开掌心里攥着的半张票。",
  "used_materials": ["M2"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第五章《夜航》正式版 · 局部改动和末尾新增",
      "changes": [
        {
          "item": 1,
          "ref": "t3",
          "before": "她说：“我知道。”",
          "after": "她点了点头。"
        },
        {
          "item": 2,
          "ref": "t8",
          "operation": "insert_before",
          "after": "那只手从袖中伸出来，又缩了回去。\n"
        }
      ],
      "join": "paragraph",
      "append_body": "直到灯火转过芦苇荡，她才松开掌心里攥着的半张票。",
      "production_write_performed": false,
      "summary": "第五章《夜航》局部修改稿已准备。第 1、2 项有实际改动，末尾已接入新增内容。正式章未改，尚未交稿。请审读合并后的整章。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O23",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D23",
  "production_write_performed": false,
  "changes": [
    {
      "item": 1,
      "ref": "t3",
      "before": "她说：“我知道。”",
      "after": "她点了点头。"
    },
    {
      "item": 2,
      "ref": "t8",
      "operation": "insert_before",
      "after": "那只手从袖中伸出来，又缩了回去。\n"
    }
  ],
  "join": "paragraph",
  "append_body": "直到灯火转过芦苇荡，她才松开掌心里攥着的半张票。",
  "summary": "第五章《夜航》局部修改稿，原章未改。正文实际改动第 1、2 项。已在同一稿末尾接入新增内容。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="revise-request-4"></a>

#### 16.7.4 只改拟建题名

同一版已绑定，确认是拟建新章，用户只要求改题。原取材和题名之外的文字保留。仍须核新题会不会泄底，不能只看题名格式。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "本次只改这份稿拟建的章名，正文和原取材保留。只交新题名，used_materials 填 []。不能用章名换位置，正式章改名用目录提案。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"拟建第六章《归舟》第二稿\"\n核对新旧题名和所指版本。按提示复核题名与成稿是否相合。“已准备”还没交稿，符合要求后应用沿原请求交稿，不要重提。交稿不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "chapter_title": {"type":"string","minLength":1,"description":"只在本次要改拟建章名时填新章名。沿用原名就省略。不能借改题换章。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"只改拟建章名时填 []，沿用原稿依据。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["chapter_title","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "chapter_title": "过河",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第六章第二稿 · 只改拟用章名",
      "chapter_title": "过河",
      "production_write_performed": false,
      "summary": "拟用章名从《归舟》改为《过河》，正文未动。改题稿已准备，尚未交稿。请核对新题与本稿的关系。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O24",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D24",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D2"
  },
  "chapter_title": "过河",
  "summary": "第六章第二稿的拟建章名从《归舟》改为《过河》，正文未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="revise-request-5"></a>

#### 16.7.5 内部试改一个文字片段

已选第六章第二稿。这一例允许改成“上回是我接的她。”只作内部试改，尚无交付请求。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。\n改字句、删补对白、在文中插写或局部重写时用。只接末尾、整稿重写、只调分段或改正式章名，各用对应操作。只讨论就直接回答。\n先读准作者指定版本中要改的原文。按最新取舍，照看人物此刻所知、前后因果和全书走向。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"拟建第六章《归舟》第二稿\"\n沿所选原件或作者已提交的手改版形成一份新版本，保留原稿。\n只用本次可改的原文引用，不猜编号。可改范围（数据）{\"t9\":\"昨儿是你接的她。\"}\n这次每项只改一个文字片段，只填 ref 和 body。\n已内部试改不等于已交稿。核对实际改动和未变项，结果不明先查记录，不重复修改。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "object",
            "properties": {
              "ref": {"type":"string","enum":["t9"],"description":"只选本次给出的一个文字片段。"},
              "body": {"type":"string","minLength":1,"description":"填写这一片改后的完整文字，保留其余字句，不带换行。"}
            },
            "required": ["ref","body"],
            "additionalProperties": false
          },
          "description": "每项改同一版的一处。一次列齐相关修改。同一片里改几处合成一项。不同场或不连续处分别列项，范围不要重叠。"
        },
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次修订实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重列沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"
        },
        "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试改，填 draft，不传确认或答后字段。"}
      },
      "required": ["items","used_materials","purpose"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "items": [
    {
      "ref": "t9",
      "body": "上回是我接的她。"
    }
  ],
  "used_materials": ["M1"],
  "purpose": "draft"
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I5",
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "summary": "已沿第六章第二稿内部试改，第 1 项有实际变化。尚未请求交付。"
    },
    "source_refs": [],
    "versions": {
      "I5": "v1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I5",
  "budget_after": null
}
```

本次仅试改。作者没有收到交付，不能拿 I5 请求正式确认。原样交付请求见下一例。

</details>

<a id="revise-request-6"></a>

#### 16.7.6 原样请求交出内部修订稿

接例 5，已决定给作者看同一份内部修订结果。原操作保持一次，不再执行一次替换。实际交付前仍核审读资格。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "本次只可原样交出已列出的内部修订稿。选 draft_ref，保留底稿关系和已经做过的修改，不重传文字或修改项。\n按回执核对版本和实际变化。“已准备”还没交稿。按提示完成自检，应用接着交稿，不用重交。交稿不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "draft_ref": {"type":"string","enum":["I5"],"description":"只选已试改完成的内部修订稿，原样请求交付。还要改它时读准相关部分，选它作底稿。可原样交出（数据）[{\"ref\":\"I5\",\"label\":\"第六章第二稿的内部试改版\"}]"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["draft_ref","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "draft_ref": "I5",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第六章第二稿 · 沿内部修订结果原样转交",
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "production_write_performed": false,
      "summary": "已按原底稿和原改动准备这份内部修订稿，尚未交稿。请按提示完成自检，不必重传修改项。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O26",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D26",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D2"
  },
  "changes": [
    {
      "item": 1,
      "ref": "t9",
      "before": "昨儿是你接的她。",
      "after": "上回是我接的她。"
    }
  ],
  "summary": "沿第六章第二稿形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1 项。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="revise-request-7"></a>

#### 16.7.7 只补交付选择

另一份合法原稿的改动和依据已完整取得，只漏交稿选择。确认没有交出，C1 仅可补 request_confirmation。此例限定为单独、可恢复且已获准的补正。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**此前另一次调用的失败结果**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传修改内容。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": ["request_confirmation"],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ],
      "tool": "revise_prose",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "unavailable",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传修改内容。",
  "retryable": false,
  "observation_ref": "C1",
  "budget_after": null
}
```

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "只补正失败的原调用。选 correction_of，只补回执列明的字段，不换稿、不改范围、不重传改动。\n按回执核对版本和实际变化。“已准备”还没交稿。按提示完成自检，应用接着交稿，不用重交。交稿不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补该回执列明的字段。不能换底稿、改范围或改正文。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第六章第二稿 · 只补 request_confirmation\"}]"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["correction_of","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第六章第二稿 · 局部修订",
      "changes": [
        {
          "item": 1,
          "ref": "t9",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "production_write_performed": false,
      "summary": "交付选择已补齐。原修改稿已准备，尚未交稿。请按实际合并稿自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O27",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D27",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D2"
  },
  "changes": [
    {
      "item": 1,
      "ref": "t9",
      "before": "昨儿是你接的她。",
      "after": "上回是我接的她。"
    }
  ],
  "summary": "沿第六章第二稿形成一份修订稿。原位置和未涉及的原文保留。正文实际改动第 1 项。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="revise-request-8"></a>

#### 16.7.8 原选区改后复核，再只改对应范围

接例 1，读过新版且已核准唯一待交稿，原整句选区在当前版本仍可精确还原，作者要求保留时间，应用给出的当前选区不许删空。不能凭旧选区坐标或自检引用扩大改动。新增依据为空。本例仅首次自主修正，不重置原请求。

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "只修正当前待交稿中原选区对应的文字。原交稿选择已保留。不要把选区扩到相邻句。\n用 body 写整个选区改后的文字。不要抄两侧原文，不另选底稿或片段，不改题或补结尾。选区（数据）{\"label\":\"待交修订稿 · 原选区在本版对应的整句\",\"selected_text\":\"上回是我接的她。\"}\n改后核对实际差异，按提示审读新版完整章稿，复核受影响的内容。未解决的地方如实指出，不要重新请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"只写整个选区替换后的文字，保留所需换行。此处不能删空。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响改稿的原文或取舍时先查证。"}
      },
      "required": ["body","used_materials"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "昨儿是我接的她。",
  "used_materials": []
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第六章《归舟》第二稿 · 已提交手改版 · 仅限所选一句",
      "changes": [
        {
          "item": 1,
          "ref": "本版选区",
          "before": "上回是我接的她。",
          "after": "昨儿是我接的她。"
        }
      ],
      "production_write_performed": false,
      "summary": "仅更新了本版选区内的文字，原交付选择保留。尚未交稿。请复核新版及受影响的内容。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O28",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D28",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D2",
    "source": "已提交手改版"
  },
  "changes": [
    {
      "item": 1,
      "ref": "原选区",
      "before": "昨儿是你接的她。",
      "after": "昨儿是我接的她。"
    }
  ],
  "summary": "沿第六章第二稿的作者手改版仅改原选区，选区外原文未动。已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="revise-request-9"></a>

#### 16.7.9 待交稿两处对白都要改

借第 96 章的错误类型另写的短例，未重放真实稿。假设本次待交的是 17 起的新章，主创已从自检发现两处问题，作者说米没有过秤，前章正式原文 M9 是本次新增取材。应用已标明当前稿可改的两处文字片段。两个问题一次改，原交付范围仍为拟建新章。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "只修正当前待交稿中已查明且允许改的地方。原交稿选择已保留。\n对照当前稿和未解问题，一次列齐能改准的地方。只用本版可改的引用，不要重复上次已完成的改动。\n本次已选底稿，直接沿用，不传 target_ref（数据）{\"label\":\"待交新章《问路》第一版\",\"scope\":\"两处对白\"}\n一次只改一版。位置一律按本次改前的原文选择。分开的地方分项写，别把中间要保留的文字选进去。\n只用本次可改的原文引用，不猜编号。可改范围（数据）{\"t27\":\"伙计说：“上回米补过秤了。”\",\"t29\":\"他又说：“那石米昨儿就称过。”\"}\n这次每项只改一个文字片段，只填 ref 和 body。\n改后核对实际差异，按提示审读新版完整章稿，复核受影响的内容。未解决的地方如实指出，不要重新请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "object",
            "properties": {
              "ref": {"type":"string","enum":["t27","t29"],"description":"只选本次给出的一个文字片段。"},
              "body": {"type":"string","minLength":1,"description":"填写这一片改后的完整文字，保留其余字句，不带换行。"}
            },
            "required": ["ref","body"],
            "additionalProperties": false
          },
          "description": "每项改同一版的一处。一次列齐相关修改。同一片里改几处合成一项。不同场或不连续处分别列项，范围不要重叠。"
        },
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M9"]},
          "uniqueItems": true,
          "description": "只选这次修订实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重列沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M9\",\"label\":\"前章已读原文 · 裴把头拒验\"}]"
        }
      },
      "required": ["items","used_materials"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "items": [
    {
      "ref": "t27",
      "body": "伙计说：“我们把头还记着你。”"
    },
    {
      "ref": "t29",
      "body": "他又说：“那天你让了半步，还非要验那石米。”"
    }
  ],
  "used_materials": ["M9"]
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "《问路》待交新章 · 两处对白",
      "changes": [
        {
          "item": 1,
          "ref": "t27",
          "before": "伙计说：“上回米补过秤了。”",
          "after": "伙计说：“我们把头还记着你。”"
        },
        {
          "item": 2,
          "ref": "t29",
          "before": "他又说：“那石米昨儿就称过。”",
          "after": "他又说：“那天你让了半步，还非要验那石米。”"
        }
      ],
      "production_write_performed": false,
      "summary": "第 1、2 项均有变化，仍为本次待交新章。原交付选择保留，尚未交稿。请按新版复核两处对白和前后事实。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O29",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D29",
  "position": "拟建新章《问路》",
  "production_write_performed": false,
  "summary": "《问路》已按复核后的版本交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="revise-request-10"></a>

#### 16.7.10 插入一句，另有一项未变

第五章正式原文已读。t8 后面已有换行及下一段，不是章尾。原文引用和插入方向已经核准。第一项与原句相同，第二项才有实际变化。此例假设第一项本来就符合作者要求，主创复核过这一点，第二项未破坏留白。

<details>
<summary>展开这次声明、调用、准备回执及真实交付条件</summary>

**本次 18B 声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "在同一版稿件上修改指定的一处或多处，保留其余文字和作者手改。\n改字句、删补对白、在文中插写或局部重写时用。只接末尾、整稿重写、只调分段或改正式章名，各用对应操作。只讨论就直接回答。\n先读准作者指定版本中要改的原文。按最新取舍，照看人物此刻所知、前后因果和全书走向。只交要变的部分。发现范围外的冲突可以指出，不擅自扩改。\n本次已选底稿，直接沿用，不传 target_ref（数据）\"第五章《夜航》正式版\"\n修改正式章只交局部修改稿，正式采用前原章不变。\n一次只改一版。位置一律按本次改前的原文选择。分开的地方分项写，别把中间要保留的文字选进去。\n只用本次可改的原文引用，不猜编号。可改范围（数据）{\"t3\":\"她点了点头。\",\"t8\":\"她退开一步。\",\"after\":[\"t8\"]}\n只在已给出的相邻位置插写。找不到位置先核原文，不用相似句代替。\n核对实际改动和未变项。“已准备”还没交稿。按提示审读合并后的完整章稿并提交自检。需再改就沿新版处理，符合要求后应用接着交稿，不重交原修改。收到实际交付结果才说已交稿，交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "object",
            "properties": {
              "ref": {"type":"string","enum":["t3","t8"],"description":"原样选择本次可改的片段。改一片选它，改连续范围选起点，插写选紧邻的原文。"},
              "operation": {"type":"string","enum":["replace_text","insert_after"],"description":"只改一个文字片段通常省略。只选本次提供的操作。replace_text 只换一个文字片段，不引入换行。insert_after 在所选片段后插入，保留原片段。"},
              "body": {"type":"string","minLength":1,"description":"替换时写所选范围改后的完整内容，保留其中不想改的字句。插写时只写新增内容，带上实际需要的换行。"}
            },
            "required": ["ref","body"],
            "additionalProperties": false,
            "oneOf": [
              {"properties":{"operation":{"type":"string","enum":["replace_text"]}}},
              {
                "required": ["operation"],
                "properties": {"ref":{"type":"string","enum":["t8"]},"operation":{"type":"string","enum":["insert_after"]}}
              }
            ]
          },
          "description": "每项改同一版的一处。一次列齐相关修改。同一片里改几处合成一项。不同场或不连续处分别列项，范围不要重叠。"
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响改稿的原文或取舍时先查证。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["items","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "items": [
    {
      "ref": "t3",
      "body": "她点了点头。"
    },
    {
      "ref": "t8",
      "operation": "insert_after",
      "body": "\n她的手指还攥着半张船票。"
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18B 本次唯一的原生结果**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_prose",
      "status": "prepared",
      "scope": "第五章《夜航》正式章 · 局部修改",
      "changes": [
        {
          "item": 1,
          "ref": "t3",
          "before": "她点了点头。",
          "after": "她点了点头。"
        },
        {
          "item": 2,
          "ref": "t8",
          "operation": "insert_after",
          "after": "\n她的手指还攥着半张船票。"
        }
      ],
      "production_write_performed": false,
      "summary": "第 2 项已插入。第 1 项与原稿相同，未改，请核对作者要求。局部修改稿已准备，正式章未改，尚未交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O30",
  "budget_after": null
}
```

**完成同版核对与真实交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D30",
  "changes": [
    {
      "item": 1,
      "ref": "t3",
      "before": "她点了点头。",
      "after": "她点了点头。"
    },
    {
      "item": 2,
      "ref": "t8",
      "operation": "insert_after",
      "after": "\n她的手指还攥着半张船票。"
    }
  ],
  "production_write_performed": false,
  "summary": "第五章《夜航》局部修改稿已交稿。正文实际改动第 2 项，第 1 项未变。未发确认题，原章未改。"
}
```

</details>

<a id="revise-handoff-proof"></a>

### 16.8 设计取舍与验收边界

**为什么要收窄几个旧选项。** 第 2 例中 t9 是一处，t54、b54、t55 是另一段。只给一个平铺的引用列表时，t9 到 t55 的中间文字并未取得。示例在声明上限制实际合法的起止组合，模型不必逐一抄出 b54。真实长稿按当前可改片段和连续性核验，不把全书所有起止排列组合塞进提示词。仅凭参数形状不能证明没有跨过保留内容。第 1、8 例则说明应用可以确认选区外一字未动，但只有主创对照原要求，才能发现选区内“昨儿”也被改了。

**本轮核对。** 主检出 `e24314b7` 加本轮文档。回读十个场景的 39 个 JSON 块，原七例的调用实参未改。按场景去重后，以现有 `NovelCommon.Contracts.ToolArgumentSchema` 纯校验入口和已有 Ajv 交叉核对 197 份输入。23 份形状合法、174 份应拒绝，两边均与预期相符。核对 12 个顶层字段、修改项 4 个字段及准备与交付的不同结果。另用现有领域纯函数复核前后缀、重复字、混合换行、两次替换后只改原句一个字、缺中间换行、跨场、重叠和删除。独立稿能局部删除，现有正式章普通文字项仍会拒绝删空，需沿原任务接通。

**校验边界。** 两项一起选中同一片、单片文字里夹了换行，可以符合本例声明的字段形状。实际执行仍须由应用按同版原文及领域规则核实，不能用声明代替。未经产品验证不能宣称插入、合稿、自修或最终交付已经可用，也不能据此报告模型误用率降低。

**实际验证方向。** 沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revise-prose-review) 及 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 对照真实原件、后继请求、结构化修改、同版完整审读、每处未解问题和作者原对话中的改后稿。核串稿、错范围、手改、换行、局部删空、题文同改、先改原末句再接写、部分未变、整批拒绝、参数补正、中断及到限。真实窗口要能看清最终相对作者底稿的改动，不把被纠正的内部版当成另一份作者交付。

**状态。** 2026-12-29 作者确认 18B 的工具级指令、动态选项、待交稿自修、逐项差异反馈和交付机制整体定稿。尚未切换运行时。[18C](#rewrite-prose-handoff)、[18D](#format-prose-handoff) 均已确认。

<a id="rewrite-prose-handoff"></a>

## 17. 18C 整体重写接入交前自检（2026-12-29 作者确认整体定稿）

**“整份”由作者选定的原件和该稿原有范围决定。** 作者说“把第五章从头到尾换成弟弟的视角，姐姐留在岸上，别揭穿她为什么留下”，主创可以重新组织叙述、动作和悬念。若作者说“只把你刚才续的那一段整份重写”，即使应用把第五章全文交给主创检查，最终也只能交新的追加部分。先让主创看清自己要重写什么，再动笔。

[已有设计及现状](#rewrite-handoff-scope) · [普通声明原文](#rewrite-handoff-words) · [专用短文与自修](#rewrite-handoff-special) · [参数与组合](#rewrite-handoff-fields) · [底稿和范围](#rewrite-handoff-limits) · [反馈与恢复](#rewrite-handoff-receipts) · [十一组完整示例](#rewrite-handoff-cases) · [原任务与验证](#rewrite-handoff-proof)

<a id="rewrite-handoff-scope"></a>

### 17.1 已有设计、实际行为与本次建议

| 层次 | 范围 |
|---|---|
| 已定 | [原 18C](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose)的职责、单份正文、逐场固定键、同版读全、原稿派生、题名及取材、内部试写、原样交出和补正。[四项工具原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)要求主创判断创作意图，Application 统一提供并核实对象、权限、范围和结果 |
| 已定交付 | [交付方案 C](2026-12-29-pre-delivery-self-review.md#review-delivery)和[同版检查](2026-12-29-pre-delivery-self-review.md#review-coverage)区分交稿意图、真实准备、自检、交付和正式结果。首次沿 [17](#write-new-prose-handoff)、[18A](#append-prose-handoff)、[18B](#revise-prose-handoff)的交付约定。应用续办原请求，不能给同一次原生调用再发一次回执 |
| 当前实现 | 主检出 `e24314b7`。[现行输入](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L33)按 `propose_prose` 的 `replace_scope` 或 `replace_candidate` 分流。[读取资格](../../../apps/novel_application/lib/novel_application/prose_input.ex#L230-L278)有按原件、版本和连续范围核对的基础。正式章[多场输入](../../../apps/novel_application/lib/novel_application/prose_input.ex#L331-L347)仍为列表，应用核全原文后[转成原场的整段修改](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L765-L800)，前端按[整章效果](../../../frontend/src/lib/candidateDecision.ts#L138-L156)解释。沿未入书的可恢复单稿另核[来源和原稿](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L378-L472)。[失败补正](../../../apps/novel_application/lib/novel_application/prose_correction.ex#L37-L66)当前有完整单正文前提。新声明、自检接续、多场补正等尚未整体验收 |
| 本次已定 | 维持 11 个可能出现的顶层字段。调整范围提示、交前与交后回执、原样转交和补正。已有稿整写自修沿原明确委托，17 首次新稿另按[已定方案 C](#new-prose-rewrite)核原范围。不向其他操作开放一条绕过原范围的整写路径 |

**实际代价。** 复核[第 27 章和第 100 章](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#whole-rewrite-samples)的历史请求。12 月 26 日第 48、49 行读得同版 9,083 字符原件，分 6,000 和 3,083 两页。第 50 行多传 `working_design_ref` 被拒，第 51 行仅去掉这个字段，相同的 9,319 字符才成功交付，原设计仍随稿保留。后续读回同一交付，两页拼回的原文与提交内容一致。12 月 28 日第 288 行把目标当正式章处理未找到，第 289 行读回 4,255 字符的《北归》原件，第 290 行沿实际未入书稿重写，第 291 行结果仍拟新建第 100 章。**提前配对原件和合法字段，能避免让主创写完长稿才发现选错范围。** 这些旧调用不证明作者在每次尝试中都授权整写，也不能证明新工具已经减少误用。

**读全不代表获准整写。** 第 27 章同一后续修订里，作者要求只理顺孩子接送的时间，保留其余情节。26 日第 55、56 行对同一版的局部修改因范围不合法被拒，第 57 行转为提交全文，第 58 行的实际结果为交付。原稿在此前两次读到，技术上有全文也应沿 18B 核对原来要改的位置。该例能证明操作方式发生切换，不能单凭这次交付认定其他情节一定被改动。遇到这类情形沿原错误说明给正确的局改恢复路径，不新增关键词拦截或例行追问。

<a id="rewrite-handoff-words"></a>

### 17.2 普通重写的四段原文

**工具名**　`rewrite_prose`

按顺序组成一次 `description`。动态句放在操作方法之后，字段说明随实际参数提供。适用条件、内部编号、表格、样例答案和验收要求不发给模型。〈…〉换成当次可核的数据。题名、场名和原文片段只作为资料。

**能力用途**

> 沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。

**使用条件**

> 作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。

**操作方法**

> 先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。

**参数及结果解释**

> 核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。

**按条件追加的原文。** 已绑定与待选二选一。不同范围并列时用混合提示，在各自的选项中注明范围和填法。不能同时要求用 `body` 和 `scene_replacements`。

| 当前条件 | 实发文字 |
|---|---|
| 精确绑定且已提供完整同版原文 | 本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）〈底稿〉 |
| 未绑定 | 只选作者指定的一版作底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。 |
| 可查其他版本或补读 | 要改的版本未列出，先核原件并读全，不换用同章的其他版本。 |
| 正式章 | 重写这一章的全部正式正文。采用前原章不变。 |
| 未入书新章或首稿 | 沿所选未入书稿重写，保留原位置和原范围，不另建一份独立稿。 |
| 原空场的首稿 | 这份首稿只填原来的空场。重写整份首稿仍然只涉及这一场。 |
| 作者已提交的手改 | 以作者已提交的手改版为底，保留仍有效的手改和指定原句，不退回手改前的版本。 |
| 未采用的追加稿 | 只重写这份追加稿。不要抄入前面的正式正文，也不要把新稿接在旧追加稿后。审读时要看它与原章接起来的效果。 |
| 尚未采用的整章替换稿 | 底稿是尚未采用的整章替换稿。沿这版重写，仍只提议替换原来那一章。 |
| 可恢复的内部稿 | 沿本次已读全的内部稿重写，保留原目标和原交付范围。 |
| 多种范围并列 | 先核对每个版本标明的范围和写法，只用所选版本对应的字段。 |
| 单正文 | 本次只写一份 body。正文里可以转场，不用按段落或情节另建场。 |
| 多个有正文的场 | 按列出的正文场一次写齐，保留的场也写出原文。保留原场、次序和空位，不把全文塞进一个场。 |
| 拟建本章且可一并改题 | 只在本次还要改这份拟建章稿的题名时一并给新题，正式章名不在这里改。 |
| 沿用底稿已有设计 | 底稿所带的工作设计随稿保留，不重填设计引用。 |
| 同时允许原样转交内部重写稿 | 原样交出已试好的重写稿用 draft_ref，不再写一遍。 |
| 同时允许补正 | 补正失败的原调用用 correction_of，只补列出的字段，不重传正文。 |
| 刚有同稿局改失败，尚未说明恢复路径且仍可查阅 | 刚才的局改没有办成。先核对作者要改的范围。只改原处就补读那一版、修正局部引用，不要改交全文。 |

仅内部试写时，最后一段改为“本次只作内部试写。核对实际底稿、范围和保留处。未交稿、未发题、未入书。结果不明先查记录。” 只有原件已完整、位置和权限有效时才开放相应的重写分支。若没有合资格的整体底稿，按可用读口说明缺口。不影响独立合法的原样转交或补正。全无可办分支就不发工具。

<a id="rewrite-handoff-special"></a>

### 17.3 原样交付、补正和待交自修

**只有原样交出内部重写稿时**

```text
本次只可原样交出已完成的内部重写稿。选 draft_ref，沿原底稿和原范围办理，不重传正文，不改题。
按回执核对版本与范围。待交稿按提示完成自检，应用沿原请求交稿。只有实际交付结果才能证明已交稿。交稿不等于入书。结果不明先查记录。
```

**只有补正失败的原调用时**

```text
本次只补正失败的原调用。选 correction_of，按回执补指定字段。不换版本，不改题文，不重传正文。
按回执核对版本与范围。待交稿按提示完成自检，应用沿原请求交稿。只有实际交付结果才能证明已交稿。交稿不等于入书。结果不明先查记录。
```

**同时可原样交出或补正，没有新写分支时**

```text
原样交出内部重写稿选 draft_ref，补正失败调用选 correction_of。只选一种，不换稿、不重传正文。
按回执核对版本与范围。待交稿按提示完成自检，应用沿原请求交稿。只有实际交付结果才能证明已交稿。交稿不等于入书。结果不明先查记录。
```

原调用漏报用途且只能内部试写时，最后一段用试写结果句。原样交出可以直接沿本次 18C 的合格内部结果办理，不能把 17、18A、18B 的试稿当作 18C 的完成稿转交。若实际要重写一份可合法沿用的内部稿，读全该版后把它当底稿处理。

**仅在作者原本委托整体重写的待交版确需再次整体写作时**。17 独立新写的待交版按[第 19 节](#new-prose-rewrite)另给专用短文。

```text
仍在处理这份待交稿，原交付选择已保留。只在作者原本委托整体重写、你已读全当前版且问题确实牵动整体时使用。
对照原要求和自检发现的问题，在原范围内重写。保住已经改对的内容和指定原句。只需改几处就沿稿局部修订，不再重写整份。
本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）〈底稿〉
新稿形成后，重新审读完整章稿并核对原问题。只交本次需要的自检判断，不要重复请求交稿。
```

实际声明在底稿数据之后加该稿的具体范围和唯一合法写法。整份追加稿说明只写追加部分。多场列齐真实正文场，不能合为一个 `body`。不再次选择交付用途、是否确认和答后安排。

**自检不会把权限变大。** 仅当同一份明确的整体重写委托仍然有效，当前唯一待交版本已获完整供给、可重写范围和必要依据未失效，且剩余自主修订资格足够时，才使用本段短文。主创依据已发现的问题判断局部能否解决。应用不按 `impact=revise`、字数、问题数量、阅读次数或关键词判定必须重写。

- 作者要弟弟第一人称，整份待交稿的叙述和因果却建立在姐姐未说出口的想法上。若确需全稿重组，可在原范围内重写。新版本重新从头读，E01–E37 按整章复核，旧稿的已知问题保留供对照，不能用旧结论代替新版审读。
- 只有一句“我知道她为什么留下”越过弟弟所知，沿 18B 改这一句。只缺最后一个动作且追加即可解决，用 18A。两者都不能改变原整章替换的交付范围。
- 原先只委托局改或续写，即使整章读完、主创认为值得推倒重写，也不能自动开启 18C。先保留原范围，确实影响方向才向作者说明取舍。作者已改向时按新委托核实，不强行拉回旧纲。
- 初次落实作者的重写要求不计自主修订。自检后实际改稿计入同一份工作的最多两轮，不因整写、局改或换版本而各算两轮。第二轮只处理有据的遗漏或新问题。到限仍审读最后一版，依[已定处置](2026-12-29-pre-delivery-self-review.md#after-limit)处理，不通过内部试写或补正再获一轮。

<a id="rewrite-handoff-fields"></a>

### 17.4 参数及互斥组合

一次只重写作者指定的一份完整对象。`body`、`scene_replacements`、`draft_ref`、`correction_of` 四种入口只选一种。只在多种入口同时开放且需要辨别时追加“〈本次可用的入口键〉只选一种。” 不增加 `mode`、`rewrite_type`、`scope`、作品编号、会话编号、底稿哈希或检查通过标志让主创填写。

| 本次任务 | 输入 | 不能混入 |
|---|---|---|
| 单份连续正文 | `body`、`used_materials`、`purpose`。未绑定时加 `target_ref`。按实际条件选择题名、设计与交付方式 | 不交省略稿、差异清单、末尾续文或逐场对象 |
| 正式章多个正文场 | `scene_replacements`、`used_materials`、`purpose=deliver`、`request_confirmation`。未绑定时加目标，按资格选设计与答后安排 | 不传顶层 `body`、拟建题名、场序号、空场、结构动作或 `draft` |
| 原样请求交出内部重写稿 | `draft_ref`、`used_materials`、`purpose=deliver` 和实际交付选择 | 不传原文、底稿引用、场次、题名或设计。保留原版本、原位置和已有依据 |
| 补正元数据 | `correction_of` 加原失败回执允许的全部补项 | 不重传正文，不借补正补场、改题、换稿、填残篇或改变已明确的用途 |
| 原委托整体重写的待交自修 | `body` 或 `scene_replacements`，另给 `used_materials` | 沿原范围和已核选择，不重报 `target_ref`、`purpose`、确认字段、试稿或补正引用。不因自修新增改题或换设计资格 |

首次请求交付时，`request_confirmation=false` 表示只给作者看，省略 `after_answer`。本次能合法随稿确认且确需作者当场决定入书，才允许 `true` 并要求 `after_answer`。只试写不用两项确认字段。没有其他选择时也按已定首次交稿规则显式填写。只有已绑定的待交自修分支才按上表省去已选项。补正按本次许可补齐实际缺口。

| 参数 | 何时提供 | 发送原文 |
|---|---|---|
| `target_ref` | 未绑定时必填，限本次合格版本 | 原样选一个本次可整体重写的底稿引用。核对章、稿次、手改和采用范围。可选底稿（数据）〈底稿〉 |
| `body` | 单正文范围必填，非空文本 | 写出所选范围重写后的全部正文，包含要保留的原句和换行。不交修改清单，不用“其余不变”代替原文，不夹带稿外说明。 |
| `body` | 单独重写追加稿时换用 | 只写重写后的整份追加内容，包含应保留的新增文字。不要抄入已有正式正文。 |
| `scene_replacements` | 正式章有多个正文场时必填。对象的每个合法场键都必填 | 按列出的场逐一填齐。每项只写该场完整新正文，保留场内换行。不填空场，不抄场名，不加场间分隔符。 |
| `scene_replacements` 下每个键 | 应用按实际顺序给场的短引用，值为非空文字 | 〈场的位置〉的完整新正文。〈本场识别信息〉 |
| `chapter_title` | 仅合资格的拟建本章稿可选。非空文本 | 只在重写时一起改这份拟建章稿的章名。保留原名就省略，不能用题名换章。 |
| `used_materials` | 新写、待交自修、原样转交必填。材料短引用数组，不重复 | 只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）〈材料〉 |
| `working_design_ref` | 仅本次可并用工作设计的正式整章，可选 | 只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）〈设计〉 |
| `purpose` | 普通整体重写必填，按条件开放 `deliver`、`draft` | 作者要看重写稿，哪怕只说“先重写一版给我看看”，也选 deliver。仅供自己推敲才选 draft，不传确认或答后字段。 |
| `request_confirmation` | 首次请求交稿必填布尔值 | 只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。 |
| `after_answer` | 仅请求正式确认时必填 `continue` 或 `finish` | 答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。 |
| `draft_ref` | 仅原样转交，当前合格内部重写稿引用 | 选本次已试写成功的内部重写稿，按原范围原样请求交付。还要整体改时，先读全这一版再选作底稿。可原样交出（数据）〈内部稿〉 |
| `correction_of` | 仅补正，取当前可用失败回执引用 | 选失败回执给出的 correction_ref，只补列明的字段。不换底稿，不改题文，不重传正文。可补正项（数据）〈补正项〉 |

**按需替换字段说明。**

| 条件 | 发送原文 |
|---|---|
| 无可新增材料 | 本次没有可另选的材料，填 []。缺少会影响重写的原文或取舍时先查证。 |
| 原样交稿且有额外依据 | 原有依据随稿保留。只列本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 原样交稿且不能新增材料 | 沿用这份内部稿的原依据。本次没有可新增的材料，填 []。 |
| 仅可交稿 | 本次只可填 deliver，请求交给作者。 |
| 仅可试写 | 本次只供内部试写，填 draft，不传确认或答后字段。 |
| 只可交稿供读 | 本次只可填 false，不传 after_answer。 |
| 补用途，两种可用 | 补 purpose。仅内部试写填 draft，不传确认字段。要给作者看填 deliver，同时补齐本次交付选择。 |
| 补交付选择 | 只补交付选择。只看稿填 false，省略 after_answer。随稿确认填 true 并给出 after_answer。 |
| 补答后安排 | 仍需随稿确认时补 after_answer。改为只看稿就填 request_confirmation=false，省略 after_answer。 |
| 补取材 | 只重报本稿实际采用的完整材料选择。本次可选材料（数据）〈材料〉 |
| 补取材且无可选材料 | 只补本稿的取材选择。本次没有可选材料，确实未取材才填 []。 |

**为什么保留完整正文。** 要交一份真正的整体重写稿，主创应交齐该份正文，包括继续采用的原句。只改几处时选 18B，原样转交试稿用 `draft_ref`，实际只缺元数据时沿回执补正。不能让应用猜测“其他照旧”包括哪些字，也不能让主创为了改一个参数再抄整章。保留要求有真实选段或原文依据时要核对相应原件；无法核实时不能凭相似、字数或主创自报宣称逐字未变。

<a id="rewrite-handoff-limits"></a>

### 17.5 先确定重写对象，再确定要写和要审的范围

| 实际对象 | 写前须核实 | 主创提交和应用审读 | 真实交付与采用范围 |
|---|---|---|---|
| 正式章只有一个有正文的场 | 本次作者输入后按 07 取得该版完整正式原文，章位和空位都能对应 | 主创交一份 `body`，应用按原归属还原整章供检 | 一份整章替换稿。采用才替换原来有正文的场，空场不动 |
| 正式章有多个正文场 | 读全同版原章，07 的 `prose_sections` 给出原场引用和顺序 | `scene_replacements` 交齐每个正文场。按实际场序合并，检查接缝、场内与跨场因果 | 一份整章替换稿，一次决定。哪怕内部用全场修改清单保存，也要让主创和作者知道替换整章 |
| 尚未采用的新章稿、原空章或空场首稿 | 25B 读全选定原件，目标及继续处理资格仍有效 | 交该稿完整新文。只填一个原空场时，写前读全这份场稿，交前连同章内其他原文审读 | 新的派生版仍只拟新建原章、填原空章或填原空场。不能把一份填空稿扩大为替换整章 |
| 未采用的追加稿 | 25B 读全追加原稿 B，核准它所依的正式章 A 和原接法。必要时用 07 查 A | 只提交完整新追加稿 B′。交前按[18A 连接规则](#append-handoff-join)核实际的 A 接 B′，不把 B 再接进去 | 只交 B′，保留旧稿。后续获准采用才将 B′ 追加一次。B 已采用时先查当前正式原文，不能自动重放 |
| 未采用的整章替换稿 | 读全指定替换稿及其来路，原正式基线仍适用 | 沿选定版本重写，审读新版完整效果。多场若只有清单、无法完整还原，先不给整写资格 | 仍提议替换原来那章。不能退回正式原文另起，也不能把差异当单正文 |
| 作者选定的早稿或已提交手改版 | 确认实际所选版本、题名、来源与全部文字。多份都读过也不默认最新 | 保留有效手改和指定原句。参考稿按实际用途另选材料。检查新版及该处后果 | 沿所选版本原范围派生。题文同改一次形成、一并交付。原稿和其他分支保留 |
| 内部单份稿件 | 同书、同会话、同一运行与委托能恢复。真正重写时先读全这一版 | 继续整写时作为底稿。原样交出一份合资格的内部重写结果时不再生成正文。转交不豁免交前自检 | 仍按原范围。仅内部准备不产生正式确认或入书资格 |
| 选区、摘要、清单、只读预览、失效稿 | 只给真实缺口和合法查法。已处置或未发送的本机修改不取得新授权 | 读完全文不扩大选区。零正文场走起稿。读到两端但中间缺页，先补读 | 没有相应整体重写资格就不给该目标。保留讨论、参考和其他独立合法工作 |

**应用要保证的几件事，不发送给主创。**

1. **同一工作的一份稿。** 由 Application 先核作品、会话、当前委托、来源、版本、全范围、写作位置和允许的效果。主创理解作者指的是哪一稿。只有一项合法选择但没有实际绑定，仍须选择。完整取得的参考章也不自动变成目标。05 的沿稿核位不赋予整写权限。不新增语义解析、专门定位工具或强制确认题。
2. **写前与交前各有证据。** 写前读全同一份底稿。已有有效完整供给不要求为了打标再读。缺页时用原读口的 `cursor` 补同一版。不能拼旧版与新版、借同批尚未回来的结果或把历史摘要当全文。原稿写成新版后，交前须让同一主创读实际新版。整体重写从头核整章，当前有效的外部原件和旧问题线索可以沿用。长章可分段审读，不能分几次随意交残稿或用局改明细拼一个未经授权的整章替换。
3. **多场按真实归属。** 空场不入键，叙述转场和 `scene_plans` 不新建正文场。键由应用提供，每键只出现一次，取原顺序和原场归属，不能依赖 JSON 键书写顺序。漏场、多场、空白、错版、跨范围、全部正文塞一场都不能提交半份。重复键须在仍可发现时核准，普通 JSON 对象解码后不能声称单靠键集合证明无重复。原场拆并、填空、调序等超出本次能力的要求先核清，不能把两场文字互换冒充改目录。
4. **字段随对象变化。** 已有单稿派生不重填原有工作设计。只有明确允许同时改拟建章名的那份稿才能给 `chapter_title`。单改拟题用 18B，正式改名沿 19。只调分段用 18D，照录作者原文沿 26。应用不允许把正式章的场列表、另一稿的题名或设计资格拼到一起。多份稿只供比较时各自独立，不提前逐份请求采用。
5. **不为通过而硬改。** 某场已符合原意可以原样保留，仍需交齐。全部文字无变化不产生新重写稿。相同不证明作者的要求已经满足。重写稿只要一处矛盾未解决就要判断实际影响，不自动全盘否定，也不擅改相邻章节。作者主动改线时按最新要求继续，已读后文有必要改动时可以在稿外提示。

<a id="rewrite-handoff-receipts"></a>

### 17.6 准备、自检、交付与恢复的反馈原文

**只在事情真正发生后说相应一句。** `ok`、`data`、`error_code`、`message`、`retryable`、`observation_ref`、`budget_after` 沿[原生回执机制](2026-12-29-transactions-and-receipts.md#receipts)。原始 18C 调用只回一次。业务说明进 `data.content.summary`，实际版本、位置、范围、场和题名根据需要提供。〈版本〉可辨认指定稿次、作者已提交手改版或内部稿，〈范围〉标明日后采用会影响的位置。没有重复贴全文或公开自检清单的要求。

**一、写前缺口与调用未成立。** 动笔前就在现有阅读结果或能力说明中给实际缺口。有合法续读标记优先给它，没有合法查法不指向虚构入口。发起调用后视真实情况加“未执行。”“未形成内部稿。”或“未交稿。”。失败路径按实际字段返回，不回显无权查阅的材料。

| 实际条件 | 原文 |
|---|---|
| 缺正式章 | 请用 read_chapter 读全〈章〉同一版的正式正文。章纲和摘要不能代替。 |
| 缺交付稿或内部稿 | 请用 read_delivery 读全〈版本〉的原件。不要拿同号正式章或别稿代替。 |
| 有缺页可续读 | 〈版本〉还缺〈实际缺口〉。用〈读口〉的 cursor 传回〈续读标记〉，先补读同一版。 |
| 版本变化或混页 | 〈版本〉的完整原文已无法核实。〈缺失或变化〉请核对指定版本，不拼接不同稿件。 |
| 作者所指不明 | 〈稿件差别〉。请先核清底稿和重写范围，不默认选最新稿。 |
| 空章或空场 | 〈位置〉还没有可重写的正文。首次创作请按实际位置起稿。 |
| 仅限选区 | 本次只允许改〈范围〉，不能重写整个对象。请按原范围处理。 |
| 只读、已处置、预览或清单 | 〈对象〉目前只提供〈实有内容〉，不能据此整体重写。〈实际可查的原件〉 |
| 所选底稿与当前操作不符 | 已选〈原版本〉，这次却指向〈另一版本〉。请核对原件，不自动改投。 |
| 追加稿越界 | 这份稿只覆盖〈章〉的追加部分。只交重写后的追加内容，不能替换正式章。 |
| 旧追加稿已经采用 | 旧追加内容已在正式章里。先核对当前正式版本和本次允许改动的范围，不要再追加一次。 |
| 单正文不完整 | 请提交〈范围〉的完整非空 body，不拆成场，不用“其余不变”代替。 |
| 多场不齐或错场 | 〈章〉须按原场交齐。〈缺少、多交、重复、空白或不匹配的场〉。请按本次列出的各场交一份整章稿，不会先交一部分。 |
| 多场误交整块正文 | 这章请用 scene_replacements，给〈本次正文场〉各写完整正文。不要传顶层 body，也不要填空场。 |
| 多场误选内部试写 | 本次多场整章只能请求交稿。请勿把多个原场合并成单份内部稿。 |
| 题名不适用 | 〈版本〉不能同时改章名。请核对题名归属，未另交一份只改正文的稿。 |
| 额外设计字段 | 这份底稿沿用原来的工作设计，不传 working_design_ref。 |
| 取材或设计失效 | 〈引用及原因〉。请核对实际采用的材料和适用的设计，不要删去真实依据来通过。 |
| 原样转交混入新正文 | 要原样交出就只选 draft_ref 和本次交付所需字段。还要重写时，读全这一版再选它作底稿。 |
| 未选交付方式 | 只给作者看请填 request_confirmation=false。确需确认且本次允许时才填 true 并给出 after_answer。 |
| 仅供阅读却传答后安排 | 已选只看稿，请省略 after_answer。 |
| 自修又选交付 | 原交付要求已经保留。请去掉〈多传的字段〉，只交本次完整重写内容和新增取材。 |
| 原调用无法恢复 | 〈引用〉不能复用。〈原因〉请先核对原调用和回执，不换成最近一稿。 |
| 同批结果尚未收到 | 请先取得〈所需结果〉的实际回执，下一次再用其中可用的引用。 |
| 其他参数错误 | 请按本次声明修正〈字段和原因〉。数组下标从零开始。 |

**二、这次 18C 调用的真实结果。** 先辨对象，再说明实际变化和当前阶段。准备成功可用 `tool=rewrite_prose`、`status=prepared`、`position`、`scope`。确有多场时说明各场实际变化和空位保留情况，必要时说明新旧拟用题名。尚未交付不给新稿 `artifact_ref`、确认题、等待事实或可重复转交的试稿号。

| 情况 | 原文或组合句 |
|---|---|
| 正式章单正文 | 〈章〉整章重写稿已准备，尚未交稿，正式原章未改。 |
| 正式章多场 | 〈章〉已收齐〈数量〉个有正文的场，按原场序合成，〈空位〉保留。整章重写稿已准备，尚未交稿。 |
| 拟建章或填空稿 | 已沿〈版本〉准备完整新稿。仍拟〈原来的新建或填充效果〉，原件保留，尚未交稿。 |
| 追加稿 | 〈章〉新版追加稿已准备，原章未改，尚未交稿。请连同正式原文审读，实际只交新版追加部分，不要再追加一次。 |
| 原整章替换稿 | 已沿〈版本〉准备完整新稿，仍只提议替换〈章〉。原章未改，尚未交稿。 |
| 题文同改 | 拟用章名从《〈旧名〉》改为《〈新名〉》。 |
| 部分场未变 | 〈场〉与底稿相同，未改。请核对作者的保留要求。 |
| 仅内部试写 | 已沿〈版本〉内部试写，原件保留。未请求交付，未发题，正式章未改。 |
| 有真实内部稿可恢复 | 可用 draft_ref 读回或原样交出，不必再写一遍。 |
| 已原样准备 | 已按所选内部重写稿原样准备〈范围〉，尚未交稿。请按提示完成自检，不用重传正文。 |
| 已补正 | 〈实际补正项〉已补齐。 |
| 已选随稿确认 | 已保留随稿确认要求，尚未发题。 |
| 尚须审读 | 请审读新版完整章稿，核对重写要求、保留内容和前后承接。 |
| 待交整体自修 | 这份待交稿已更新，原交付选择保留。尚未交稿，请从头审读新版，复核原问题。 |
| 全部内容相同 | 本次没有产生新稿。所交正文与底稿相同，请核对还要改什么。 |
| 只有题名变化 | 正文与底稿相同。只改拟建章名请用局部修订。本次未交稿。 |

仅内部试写形成可恢复结果时提供 `draft_ref` 和版本。若原请求尚在待检，未产生新内容时保留已有状态和未决问题，不重置轮次。同一处事实与提示只给一次。准备时绝不提前用“已交稿”或“确认已登记”。

**三、补正、重复和中断。** 只有真实完整的原调用及其失败结果能配对、明确未交、没有同一请求正在待交、底稿版本和资格仍有效，才给 `correction_ref` 和 `errors`。只补回执允许的用途、确认组合或完整取材选择。补多场元数据也须能准确恢复全部场。只拿到部分内容时不能默补、只交余场、用同章其他版本凑齐或让作者重贴已经可恢复的原件。

| 情况 | 原文 |
|---|---|
| 允许补正 | 未交稿、未发题、未入书。〈问题〉用 correction_of 引用本回执，只补〈字段和选择〉，不重传正文。 |
| 已准备 | 原重写稿已准备，尚未交稿。请沿这份待交稿继续，不要重复提交全文。 |
| 已交出同一稿 | 本次没有重复交稿。请沿原交付记录核对版本和处置状态。 |
| 结果未知 | 本次重写结果待核。先查原调用和交付记录，不重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读。 |
| 仅讨论 | 本次只可查阅或在对话中回应，不要交稿或登记。 |

已办或结果不明时不用“未交稿”的补正提示。08 原调用、25 原件及问答记录各按真实可用入口查，应用自行核准模型无权取得的内部状态。完全断线不补造一条失败回执。不能用 `ok`、`retryable` 或模型的终答代替实际业务结果。

**四、自检、实际交付和作者确认。** 交前的阅读、自检、缺证、授权边界及到限沿[已定反馈](2026-12-29-pre-delivery-self-review.md#self-check-replies)。只有应用成功提交交付后才给真实效果。按底稿选范围句，必要时加实际改题或未变场，再给真实状态。没有后续工作不为展示反馈再开请求。

| 真实交付范围 | 原文 |
|---|---|
| 正式章单正文 | 〈章〉整章重写稿。采用后替换该章全部正文，原章目前未改。 |
| 正式章多场 | 〈章〉整章重写稿。已按原顺序交齐〈数量〉个有正文的场，保留空场和空位。整章一次决定，原章目前未改。 |
| 拟建或填空稿 | 沿〈版本〉重写了整份稿，仍拟〈原来的新建或填充效果〉，原件保留。 |
| 追加稿 | 沿〈版本〉重写了整份追加内容。采用新版时只追加新版一次，原章正文未改。 |
| 原整章替换稿 | 沿〈版本〉重写了整份替换稿。采用后仍替换〈原章〉正文，原章目前未改。 |

| 状态 | 原文 |
|---|---|
| 交稿供读 | 已交稿，作者可读。未发确认题，未入书。 |
| 确认及等待成立 | 已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 已交稿，题明确没建立 | 已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 题已登记，等待未核实 | 已交稿，确认题已登记，等待状态待核。未入书。先查原题，不要重复发题。 |
| 确认结果未知 | 已交稿，确认状态待核。先回查原题和处置结果，不要重交或重复发题。 |
| 同笔交付与确认全部回滚，单独使用 | 这次交付与随稿确认均未保存。先前已保存的判断仍保留，请先核实本次提交状态。 |

实际交付后由应用更新原对话、可读原件与后继可用事实，不为同一次 18C 追加第二条工具结果。有真实原件才给 `status=delivered`、`artifact_ref` 及实际来源 `revision_of`。保留手改版来路，不能将原稿授权搬到重写稿。真实成题才有 `question_ref`、`confirmation=registered` 和 `after_answer`，正在等待才给 `wait=awaiting_author`。只有能核实本次未写入才给 `production_write_performed=false`。只需补问时沿 23B 用真实原件，已有原题按合法替换和 24 的边界处理。27A、27B 和正式采用另核作者决定与实际结果。

<a id="rewrite-handoff-cases"></a>

### 17.7 十一组完整声明、调用和回执

前八例沿用[原八组场景](#rewrite-prose-examples)的调用输入及结构约束。第五、六例前后相接，其余独立。第九、十例是已绑定待交稿的两种自修。第十一例说明两种不同的正文形状如何同时可选。示例用完整短文展示参数，沿用示意引用。底稿已经完整送达是这些可重写请求的前提。不能用短标签替代原件，也不预先把示例答案或其他版本的权限给主创。

以下按 Chat 形式列当次 `tools[]` 内的完整一项。初次已准备后只按事实给原生回执。其后另列的应用事实均假设同一主创已经审读新版并完成相应判断，问题和授权按实际情况核实，最终确实提交了同一版。它们不与前一条回执同时发送，不增加虚构的调用或作者发言。

<a id="rewrite-request-1"></a>

#### 17.7.1 正式章单正文，沿弟弟视角重写

作者要求整章换成弟弟视角，保留姐姐留在岸上的结果。正式章版本已明确且完整读到，W1 可用但这次没有沿用。主创只需交四个字段。不替弟弟解释姐姐留下的原因。

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》 · 正式章全文\"}\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n重写这一章的全部正式正文。采用前原章不变。\n本次只写一份 body。正文里可以转场，不用按段落或情节另建场。\n核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"写出所选范围重写后的全部正文，包含要保留的原句和换行。不交修改清单，不用“其余不变”代替原文，不夹带稿外说明。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1","M2"]},
          "uniqueItems": true,
          "description": "只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"},{\"ref\":\"M2\",\"label\":\"第四章结尾 · 弟弟从未见过姐姐说谎\"}]"
        },
        "working_design_ref": {"type":"string","enum":["W1"],"description":"只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）[{\"ref\":\"W1\",\"label\":\"本章工作设计 · 从码头的告别写起\"}]"},
        "purpose": {"type":"string","enum":["draft","deliver"],"description":"作者要看重写稿，哪怕只说“先重写一版给我看看”，也选 deliver。仅供自己推敲才选 draft，不传确认或答后字段。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["body","used_materials","purpose"],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {"purpose":{"enum":["draft"]}},
          "not": {"anyOf":[{"required":["request_confirmation"]},{"required":["after_answer"]}]}
        },
        {
          "properties": {"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},
          "required": ["request_confirmation"],
          "not": {"required":["after_answer"]}
        },
        {
          "properties": {"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},
          "required": ["request_confirmation","after_answer"]
        }
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "姐姐从来不说谎。\n所以她把我推上船，说一会儿就来，我还替她在身旁留了个座。\n船离岸时，她仍站在系缆的石墩旁。我把手里的包袱往膝盖上挪了挪。",
  "used_materials": ["M1", "M2"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "第五章《夜航》整章重写稿已准备，尚未交稿，正式原章未改。请审读新版完整章稿，核对视角和人物所知。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O31",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D31",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "production_write_performed": false,
  "summary": "第五章《夜航》整章重写稿。采用后替换该章全部正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="rewrite-request-2"></a>

#### 17.7.2 指定手改版重写，保留原句并改拟用题名

作者指定第二稿的已提交手改版 H2，要一并改题，保留“别把灯吹了。”这句原话。D2 也是可读原件，不能替 H2 作底。确认题只有在实际交付成功后才可能成立。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n只选作者指定的一版作底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n沿所选未入书稿重写，保留原位置和原范围，不另建一份独立稿。\n本次只写一份 body。正文里可以转场，不用按段落或情节另建场。\n只在本次还要改这份拟建章稿的题名时一并给新题，正式章名不在这里改。\n底稿所带的工作设计随稿保留，不重填设计引用。\n核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["D2","H2"],"description":"原样选一个本次可整体重写的底稿引用。核对章、稿次、手改和采用范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《渡口》第二稿原件\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《渡口》第二稿 · 作者已提交手改版，保留这版的取舍\"}]"},
        "body": {"type":"string","minLength":1,"description":"写出所选范围重写后的全部正文，包含要保留的原句和换行。不交修改清单，不用“其余不变”代替原文，不夹带稿外说明。"},
        "chapter_title": {"type":"string","minLength":1,"description":"只在重写时一起改这份拟建章稿的章名。保留原名就省略，不能用题名换章。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[false]}},
          "required": ["request_confirmation"],
          "not": {"required":["after_answer"]}
        },
        {
          "properties": {"purpose":{"enum":["deliver"]},"request_confirmation":{"enum":[true]}},
          "required": ["request_confirmation","after_answer"]
        }
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "H2",
  "chapter_title": "留灯",
  "body": "“别把灯吹了。”\n弟弟捂着灯罩上了船。\n隔着一层起雾的玻璃，姐姐的脸慢慢缩成了岸上那一点光。",
  "used_materials": ["M1"],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第一卷第五章之后",
      "scope": "整份拟建章稿的派生版",
      "chapter_title": "留灯",
      "production_write_performed": false,
      "summary": "已沿第六章第二稿的作者手改版准备完整新稿，拟用章名从《渡口》改为《留灯》。已保留随稿确认要求，尚未交稿、发题。请核对新题、指定原句和完整章稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O32",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D32",
  "position": "第一卷第五章之后",
  "scope": "整份拟建章稿的派生版",
  "production_write_performed": false,
  "chapter_title": "留灯",
  "revision_of": {
    "artifact_ref": "D2",
    "source": "作者手改版"
  },
  "confirmation": "registered",
  "question_ref": "Q32",
  "wait": "awaiting_author",
  "after_answer": "continue",
  "summary": "沿第六章第二稿的作者手改版重写了整份稿。仍拟在第一卷第五章之后新建第六章，原件保留。本稿拟用章名从《渡口》改为《留灯》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
}
```

</details>

<a id="rewrite-request-3"></a>

#### 17.7.3 正式章多场，保留中间空位

07 已提供真实的 S1、S3 同版全文及其顺序。第二场是空位。该场不声明，也不填写占位字样。即使读完两处，仍须合成后审读整章。

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》 · 正式章全文，第二场为空\"}\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n重写这一章的全部正式正文。采用前原章不变。\n按列出的正文场一次写齐，保留的场也写出原文。保留原场、次序和空位，不把全文塞进一个场。\n核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "scene_replacements": {
          "type": "object",
          "properties": {
            "S1": {"type":"string","minLength":1,"description":"第一场的完整新正文。原场起于码头告别。"},
            "S3": {"type":"string","minLength":1,"description":"第三场的完整新正文。原场起于渡船离岸。"}
          },
          "required": ["S1","S3"],
          "additionalProperties": false,
          "description": "按列出的场逐一填齐。每项只写该场完整新正文，保留场内换行。不填空场，不抄场名，不加场间分隔符。"
        },
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["scene_replacements","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "scene_replacements": {
    "S1": "姐姐先把我的箱子扔上船。我只好跟着跳了上去。",
    "S3": "等我转过身，跳板已经抽走。她还站在岸上，朝我做了个拧紧箱扣的手势。"
  },
  "used_materials": ["M1"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "按原场替换整章",
      "sections": [
        {
          "ref": "S1",
          "changed": true
        },
        {
          "ref": "S3",
          "changed": true
        }
      ],
      "empty_positions_preserved": true,
      "production_write_performed": false,
      "summary": "第五章《夜航》已收齐两个有正文的场，按原场序合成，第二场仍为空。整章重写稿已准备，尚未交稿。请连起来核对两场的承接。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O33",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D33",
  "position": "第五章《夜航》",
  "scope": "按原场替换整章",
  "production_write_performed": false,
  "sections": [
    {
      "ref": "S1",
      "changed": true
    },
    {
      "ref": "S3",
      "changed": true
    }
  ],
  "empty_positions_preserved": true,
  "summary": "第五章《夜航》整章重写稿。已按原顺序交齐2个有正文的场，保留空场和空位。整章一次决定，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="rewrite-request-4"></a>

#### 17.7.4 只重写一份未采用的追加稿

正式章 A 以“船开了。”收束。D3 是尚未入书的追加稿 B。只重写 B，按原接法与 A 合读，实际只交新版追加部分。选项仅有一个，但底稿尚未绑定。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n只选作者指定的一版作底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n只重写这份追加稿。不要抄入前面的正式正文，也不要把新稿接在旧追加稿后。审读时要看它与原章接起来的效果。\n核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["D3"],"description":"原样选一个本次可整体重写的底稿引用。核对章、稿次、手改和采用范围。可选底稿（数据）[{\"ref\":\"D3\",\"label\":\"第五章追加稿第一版 · 仅追加部分\"}]"},
        "body": {"type":"string","minLength":1,"description":"只写重写后的整份追加内容，包含应保留的新增文字。不要抄入已有正式正文。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "D3",
  "body": "我怕姐姐听不见，趴在船尾喊了两遍。她朝我扬了扬手里的钥匙，我这才想起自己忘了锁门。",
  "used_materials": ["M1"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "仅重写原追加部分",
      "production_write_performed": false,
      "summary": "第五章《夜航》新版追加稿已准备，原章未改，尚未交稿。请连同正式原文审读，实际只交新版追加部分，不要再追加一次。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O34",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D34",
  "position": "第五章《夜航》",
  "scope": "仅重写原追加部分",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D3"
  },
  "summary": "沿第五章追加稿第一版重写了整份追加内容。采用新版时只追加新版一次，原章正文未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="rewrite-request-5"></a>

#### 17.7.5 沿未采用的整章替换稿，先内部试写

已读完第五章尚未采用的整章替换稿 D5。本次仅内部试写。底稿为替换稿，不能把它改成新建第五章。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）{\"label\":\"第五章整章替换稿第二版\"}\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n底稿是尚未采用的整章替换稿。沿这版重写，仍只提议替换原来那一章。\n本次只写一份 body。正文里可以转场，不用按段落或情节另建场。\n本次只作内部试写。核对实际底稿、范围和保留处。未交稿、未发题、未入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"写出所选范围重写后的全部正文，包含要保留的原句和换行。不交修改清单，不用“其余不变”代替原文，不夹带稿外说明。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响重写的原文或取舍时先查证。"},
        "purpose": {"type":"string","enum":["draft"],"description":"本次只供内部试写，填 draft，不传确认或答后字段。"}
      },
      "required": ["body","used_materials","purpose"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "开船前，我问姐姐还有多久。她低头把我的鞋带又系紧了一遍。\n直到汽笛响了，她才说：“够了。”",
  "used_materials": [],
  "purpose": "draft"
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "internal_prose",
      "draft_ref": "I5",
      "position": "第五章《夜航》",
      "scope": "内部整章替换稿",
      "summary": "已沿第五章整章替换稿第二版内部试写，原件保留。未请求交付，未发题，正式章未改。"
    },
    "source_refs": [],
    "versions": {
      "I5": "v1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "I5",
  "budget_after": null
}
```

这是一次内部试写。没有实际交付或作者确认，原样转交见下一例。

</details>

<a id="rewrite-request-6"></a>

#### 17.7.6 原样交出上一步的内部重写稿

沿例 5 同一委托。恢复 I5 的已核内容、底稿和原范围，作者要看稿。原样转交不用再生成全文。进入交前检查仍需实际审读待交版。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "本次只可原样交出已完成的内部重写稿。选 draft_ref，沿原底稿和原范围办理，不重传正文，不改题。\n按回执核对版本与范围。待交稿按提示完成自检，应用沿原请求交稿。只有实际交付结果才能证明已交稿。交稿不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "draft_ref": {"type":"string","enum":["I5"],"description":"选本次已试写成功的内部重写稿，按原范围原样请求交付。还要整体改时，先读全这一版再选作底稿。可原样交出（数据）[{\"ref\":\"I5\",\"label\":\"第五章整章替换稿第二版的内部重写结果\"}]"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"沿用这份内部稿的原依据。本次没有可新增的材料，填 []。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["draft_ref","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "draft_ref": "I5",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "已按所选内部重写稿原样准备第五章整章替换稿，尚未交稿。请按提示完成自检，不用重传正文。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O36",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D36",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "production_write_performed": false,
  "revision_of": {
    "artifact_ref": "D5"
  },
  "summary": "沿第五章整章替换稿第二版重写了整份替换稿。采用后仍替换第五章《夜航》正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="rewrite-request-7"></a>

#### 17.7.7 正文完整，只补漏掉的交付选择

另一份完整单正文已收，底稿、版本、范围和材料仍有效。实际只漏交稿选择。C1 只允许补这一个字段，不能借此改正文。

<details>
<summary>展开这次声明、实参和结果</summary>

**此前另一次调用的失败回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "summary": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
      "correction_ref": "C1",
      "errors": [
        {
          "path": ["request_confirmation"],
          "rule": "required",
          "expected": true,
          "actual_type": "missing"
        }
      ],
      "tool": "rewrite_prose",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "unavailable",
  "message": "未交稿、未发题、未入书。缺少交稿选择。用 correction_of 引用本回执，只补 request_confirmation=false，不重传正文。",
  "retryable": false,
  "observation_ref": "C1",
  "budget_after": null
}
```

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "本次只补正失败的原调用。选 correction_of，按回执补指定字段。不换版本，不改题文，不重传正文。\n按回执核对版本与范围。待交稿按提示完成自检，应用沿原请求交稿。只有实际交付结果才能证明已交稿。交稿不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "correction_of": {"type":"string","enum":["C1"],"description":"选失败回执给出的 correction_ref，只补列明的字段。不换底稿，不改题文，不重传正文。可补正项（数据）[{\"ref\":\"C1\",\"label\":\"第五章整章重写 · 只补 request_confirmation\"}]"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["correction_of","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "correction_of": "C1",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "交付选择已补齐。第五章《夜航》整章重写稿已准备，尚未交稿。请按实际新版完成自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O37",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D37",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "production_write_performed": false,
  "summary": "第五章《夜航》整章重写稿。采用后替换该章全部正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="rewrite-request-8"></a>

#### 17.7.8 正式章和拟建稿同时可选

同次可选 F5 正式第五章与 D4 拟建第六章，均为单正文。仅 D4 可以一并改拟用章名。作者指定的是正式第五章。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n只选作者指定的一版作底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n先核对每个版本标明的范围和写法，只用所选版本对应的字段。\n本次只写一份 body。正文里可以转场，不用按段落或情节另建场。\n只在本次还要改这份拟建章稿的题名时一并给新题，正式章名不在这里改。\n核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["F5","D4"],"description":"原样选一个本次可整体重写的底稿引用。核对章、稿次、手改和采用范围。可选底稿（数据）[{\"ref\":\"F5\",\"label\":\"第五章《夜航》正式章 · 单正文，采用后替换整章\"},{\"ref\":\"D4\",\"label\":\"拟建第六章《潮声》第一稿 · 可同时改拟建章名\"}]"},
        "body": {"type":"string","minLength":1,"description":"写出所选范围重写后的全部正文，包含要保留的原句和换行。不交修改清单，不用“其余不变”代替原文，不夹带稿外说明。"},
        "chapter_title": {"type":"string","minLength":1,"description":"只在重写时一起改这份拟建章稿的章名。保留原名就省略，不能用题名换章。"},
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M2"]},
          "uniqueItems": true,
          "description": "只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"第四章结尾 · 弟弟从未见过姐姐说谎\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["target_ref","body","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"target_ref":{"type":"string","enum":["F5"]}},"not":{"required":["chapter_title"]}},
        {"properties":{"target_ref":{"type":"string","enum":["D4"]}}}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "F5",
  "body": "“我在对岸等你。”姐姐说。\n我信了。整条江上只剩下这一条船，我也信了。",
  "used_materials": ["M2"],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "已按第五章《夜航》正式版准备整章重写稿，尚未交稿，原章未改。请审读完整新稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O38",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D38",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "production_write_performed": false,
  "summary": "第五章《夜航》整章重写稿。采用后替换该章全部正文，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
}
```

</details>

<a id="rewrite-request-9"></a>

#### 17.7.9 已绑定待交稿，确需从头重做叙述视角

独立短例。原委托明确要求整章以弟弟第一人称重写，姐姐留下的原因先不揭开。主创读全最新待交版，确认从第一句到结尾都站在姐姐视角，局部替换不足以成立。应用已核版本和整写范围，原交付只供读，仍有修订资格，无新增取材。

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "仍在处理这份待交稿，原交付选择已保留。只在作者原本委托整体重写、你已读全当前版且问题确实牵动整体时使用。\n对照原要求和自检发现的问题，在原范围内重写。保住已经改对的内容和指定原句。只需改几处就沿稿局部修订，不再重写整份。\n本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》待交重写稿 · 已读全\",\"scope\":\"本次整章替换，原交付只供阅读\"}\n本次只写一份 body。正文里可以转场，不用按段落或情节另建场。\n新稿形成后，重新审读完整章稿并核对原问题。只交本次需要的自检判断，不要重复请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {"type":"string","minLength":1,"description":"写出所选范围重写后的全部正文，包含要保留的原句和换行。不交修改清单，不用“其余不变”代替原文，不夹带稿外说明。"},
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响重写的原文或取舍时先查证。"}
      },
      "required": ["body","used_materials"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "body": "我上了船才看见姐姐没带箱子。\n她在岸上朝我指了指脚下。我低头把鞋带系好，再抬头，已经看不清她的脸了。",
  "used_materials": []
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "production_write_performed": false,
      "summary": "第五章《夜航》待交版已更新，原交付选择保留。尚未交稿。请从头审读新版，核对原问题及前后影响。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O39",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D39",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "production_write_performed": false,
  "summary": "第五章《夜航》整章重写稿已交稿，作者可读。未发确认题，正式章未改。"
}
```

<a id="rewrite-request-10"></a>

#### 17.7.10 多场待交版确需整体自修

独立短例。作者原本委托整章重写，第一、三场都有越过弟弟所知的叙述，二者的因果也要一起重组。当前完整待交版的场引用为 K1、K3，第二场仍空。此次只更新同一份待交结果，保留原来只交稿供读的选择，不创建多场试稿。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "仍在处理这份待交稿，原交付选择已保留。只在作者原本委托整体重写、你已读全当前版且问题确实牵动整体时使用。\n对照原要求和自检发现的问题，在原范围内重写。保住已经改对的内容和指定原句。只需改几处就沿稿局部修订，不再重写整份。\n本次已选定这一版，同版原文已完整提供，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》待交整章 · 第一、三场有正文，第二场为空\"}\n按列出的正文场一次写齐，保留的场也写出原文。保留原场、次序和空位，不把全文塞进一个场。\n新稿形成后，重新审读完整章稿并核对原问题。只交本次需要的自检判断，不要重复请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "scene_replacements": {
          "type": "object",
          "properties": {
            "K1": {"type":"string","minLength":1,"description":"第一场的完整新正文。原场从交票开始。"},
            "K3": {"type":"string","minLength":1,"description":"第三场的完整新正文。原场从船离岸开始。"}
          },
          "required": ["K1","K3"],
          "additionalProperties": false,
          "description": "按列出的场逐一填齐。每项只写该场完整新正文，保留场内换行。不填空场，不抄场名，不加场间分隔符。"
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。缺少会影响重写的原文或取舍时先查证。"}
      },
      "required": ["scene_replacements","used_materials"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "scene_replacements": {
    "K1": "姐姐把厚的那张票给了我。她自己捏着另一张，朝我晃了晃。",
    "K3": "我在船上把票一搓，掌心里忽然多了一张。姐姐还站在岸上。"
  },
  "used_materials": []
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "sections": [
        {
          "ref": "K1",
          "changed": true
        },
        {
          "ref": "K3",
          "changed": true
        }
      ],
      "empty_positions_preserved": true,
      "production_write_performed": false,
      "summary": "已按原顺序更新这份待交稿的两个正文场，空场保留。尚未交稿。请通读合并后的新版，复核原问题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O40",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D40",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "sections": [
    {
      "ref": "K1",
      "changed": true
    },
    {
      "ref": "K3",
      "changed": true
    }
  ],
  "empty_positions_preserved": true,
  "production_write_performed": false,
  "summary": "第五章《夜航》整章重写稿已交稿，两个正文场合为一份，空场保留。未发确认题，正式章未改。"
}
```

</details>

<a id="rewrite-request-11"></a>

#### 17.7.11 多场正式章与一份追加稿都可以选

本例有两个完整合法对象，各自的范围和输入形式不同。主创选 F5，沿用 W1。作者要求第三场的最后一句原样留下，这一句就是本场全部内容。仍要逐字填入 S3。若改选 D3，只能交该稿的完整追加内容。

<details>
<summary>展开这次声明、实参和结果</summary>

**本次 18C 的完整声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿作者指定的版本，重写一整章或一整份已有正文，形成可与原稿对照的新版本。\n作者明确要整体重写，且你已读全所指的同一版原文时才用。通读后只改几处用局部修订，只接结尾用末尾续写，另起独立一稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n先分清作者要改变什么、要保留什么。按最新方向重新组织人物的行动与因果，顾及人物此刻所知、前文留下的后果和后文的承接。缺关键依据先查。只交指定范围内的完整新正文。\n只选作者指定的一版作底稿。参考稿只供取材，不按稿号大小或阅读顺序选稿。\n要改的版本未列出，先核原件并读全，不换用同章的其他版本。\n先核对每个版本标明的范围和写法，只用所选版本对应的字段。\n核对底稿、范围和指定保留处。“已准备”还没交稿。按提示审读实际合并后的完整章稿并提交自检。只剩局部问题就沿新版改。符合要求后应用接着交稿，不用重交全文。收到实际交付结果才说已交稿。交稿或发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["F5","D3"],"description":"原样选一个本次可整体重写的底稿引用。核对章、稿次、手改和采用范围。可选底稿（数据）[{\"ref\":\"F5\",\"label\":\"第五章《夜航》正式版 · 整章替换，按 S1、S3 填 scene_replacements，第二场保持空位，本章可用 W1\"},{\"ref\":\"D3\",\"label\":\"第六章《回灯》未采用追加稿 · 只重写追加部分，填 body，沿用原依据，不填工作设计\"}]"},
        "body": {"type":"string","minLength":1,"description":"只写重写后的整份追加内容，包含应保留的新增文字。不要抄入已有正式正文。"},
        "scene_replacements": {
          "type": "object",
          "properties": {
            "S1": {"type":"string","minLength":1,"description":"第一场的完整新正文。原场起于码头告别。"},
            "S3": {"type":"string","minLength":1,"description":"第三场的完整新正文。原场起于渡船离岸。"}
          },
          "required": ["S1","S3"],
          "additionalProperties": false,
          "description": "按列出的场逐一填齐。每项只写该场完整新正文，保留场内换行。不填空场，不抄场名，不加场间分隔符。"
        },
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选这次重写实际用到的材料，包括影响写法的取舍和留白。仅定位的不选，不重报原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"
        },
        "working_design_ref": {"type":"string","enum":["W1"],"description":"只选实际沿用的一份同章工作设计。没有采用就省略。设计中的安排还不等于已经发生。本次可用设计（数据）[{\"ref\":\"W1\",\"label\":\"本章工作设计 · 从码头的告别写起\"}]"},
        "purpose": {"type":"string","enum":["deliver"],"description":"本次只可填 deliver，请求交给作者。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只可填 false，不传 after_answer。"}
      },
      "required": ["target_ref","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"target_ref":{"enum":["F5"]}},"required":["scene_replacements"],"not":{"required":["body"]}},
        {
          "properties": {"target_ref":{"enum":["D3"]}},
          "required": ["body"],
          "not": {"anyOf":[{"required":["scene_replacements"]},{"required":["working_design_ref"]}]}
        }
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "F5",
  "scene_replacements": {
    "S1": "姐姐替我把帽檐压低，遮住了眼睛。我只听见水响。",
    "S3": "我扶正帽子，她还在岸上。"
  },
  "used_materials": ["M1"],
  "working_design_ref": "W1",
  "purpose": "deliver",
  "request_confirmation": false
}
```

**18C 本次唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第五章《夜航》",
      "scope": "正式章整章替换",
      "sections": [
        {
          "ref": "S1",
          "changed": true
        },
        {
          "ref": "S3",
          "changed": false
        }
      ],
      "empty_positions_preserved": true,
      "working_design_ref": "W1",
      "production_write_performed": false,
      "summary": "第五章《夜航》两个正文场已齐，原第二场仍为空。第一场有变化，第三场与底稿相同，请核对保留要求。整章稿已准备，尚未交稿。请通读合并后的新版。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O41",
  "budget_after": null
}
```

**核准并实际交付后才成立的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D41",
  "position": "第五章《夜航》",
  "scope": "正式章整章替换",
  "sections": [
    {
      "ref": "S1",
      "changed": true
    },
    {
      "ref": "S3",
      "changed": false
    }
  ],
  "empty_positions_preserved": true,
  "working_design_ref": "W1",
  "production_write_performed": false,
  "summary": "第五章《夜航》整章重写稿已交稿。第三场仍保留原文，第二场仍为空。未发确认题，正式章未改。"
}
```

</details>

<a id="rewrite-handoff-proof"></a>

### 17.8 原任务和实际验证边界

**从最终读稿判断是否实现。** 原稿中姐姐知道真相，作者指定弟弟视角且不揭开原因。要核新版有没有换成弟弟能够看到、听到和误解的事情，姐姐留在岸上的行动和保留句是否仍在，第六章能否接得上。原章直到正式采用前不变。只剩一句越界时，按 [18B 的待交自修](#revise-handoff-special)改这一句，不让主创再抄整章。不能靠替换比例、场次相同、写满字数或创作工具返回成功推断重写成功。

**本轮静态核对。** 主检出 `e24314b7` 加当前设计文档。回读 11 个场景中的 44 个 JSON 块，前八例保留原实参和结构约束。按场景去重，用项目现有 `NovelCommon.Contracts.ToolArgumentSchema` 纯校验和 Ajv 交叉核对 256 份参数，26 份应接受、230 份应拒绝，两边均符合预期，涉及 11 个顶层字段。另核第 27、100 章原件、同版读页与后继真实回执。

**领域核对。** 用现役 `ProseRevision.whole_chapter_items` 和 `apply` 的列表输入，核实逆序提交第一、三场仍按原序映射，保留中间空位、原换行与一个未变场。缺一场、多填空场、重复引用、空白场和错场均被拒绝。只能证明已有领域路径。新声明的固定键映射、原始重复键识别、完整重写委托、全量同版供给、原句保护、自检接续及真实交付仍待产品验证。

**承接。** 沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#rewrite-prose-review) 与 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 核真实请求、同版底稿、完整合并版、主创自检和原对话交付。保留 [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#whole-rewrite-samples) 的缺页、错选正式章和额外工作设计字段反例。按 [B71](../../../tasks/slices/B71-provider-message-fidelity.md#instruction-wire) 与 [B42](../../../tasks/slices/B42-model-behavior-evidence-tier.md#instruction-consumption) 核实际声明与使用、额外字段、重复输出长文、作者是否需要再纠正一次。多场原序、空位、只追加一次、原样转交、补正、成题和取舍结果均需实窗对照。

**2026-12-29 作者确认 18C 整体重写的调整稿定稿。** 工具级指令、动态可选项、待交稿整体自修、准备回执和最终交付反馈均已确认，未切换生产工具。[18D 调整稿](#format-prose-handoff)已于次日确认。

<a id="format-prose-handoff"></a>

## 18. 18D 只调分段接入交前自检（2026-12-30 作者确认整体定稿）

**主创判断文字在哪里连读、哪里停顿，应用只改变指定位置的换行，作者看到的是主创实际审读过的预览。** 一句“是我。”跟在“屋里没有动静。”后面，和单独成段，可能让读者对谁在说话有不同的判断。要看调整前后的完整读感，不能靠段落数量判断好坏。没有改善就不必为了交一份方案而多加空行。

[范围与现状](#format-handoff-scope) · [四段说明](#format-handoff-words) · [07 与位置](#format-handoff-read) · [参数](#format-handoff-fields) · [待交自修](#format-handoff-repair) · [反馈与恢复](#format-handoff-receipts) · [七个请求和两个异常](#format-handoff-cases) · [任务与验证](#format-handoff-proof)

<a id="format-handoff-scope"></a>

### 18.1 已有设计、当前实现和这次的取舍

| 层次 | 对本工具的影响 |
|---|---|
| 已定职责 | [18D 原契约](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose)首版仅处理本书一章已经入书的正式正文。主创按作者意图、人物行动、对白归属、叙述视角、情绪和信息揭示节奏选择位置。沿[四项原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)，Application 提供真实可选位置、核准身份与范围、生成预览并保护原文 |
| 已定衔接 | [同版检查](2026-12-29-pre-delivery-self-review.md#review-coverage)与[交付方案 C](2026-12-29-pre-delivery-self-review.md#review-delivery)要求先看到实际完整预览，再交自检判断。检查只收判断。满足条件后由应用沿原请求交出该版，采用或舍弃另办。不得借自检改字或把预览作为新的正式原文 |
| 当前实现 | 主检出 `e24314b7`。现有 [`propose_prose` 的 `format_only`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L17-L35) 仍需传章标识和版本。已有[按页取位置](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L220-L242)、[全文与所选位置核验](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L721-L741)、[生成预览](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L244-L330)、[逐场保真](../../../apps/novel_domain/lib/novel_domain/prose_document.ex#L105-L172)及[正式采用重算](../../../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L116-L135)。独立 `format_prose` 与本轮交前自检尚未按新声明实发 |
| 本次定稿 | 保留 6 个可能出现的顶层字段和每项 2 个字段。普通请求和作者看稿后重做按各自委托明确交付选择。唯一待交稿在授权内自修时，只给换行清单、取材两项。准备成功与实际交付分开反馈。不给模型提交正文、预览或版本的入口，不加专用 Hook、审批或发布工具 |

**为什么不重复发送全部位置。** 复核 [B90 的原始请求坐标](../../../tasks/slices/B90-application-formatting-capability.md#format-tool-delivery)。12 月 25 日第 379 行的 `read_chapter(formatting=true)` 对应第 380 行同作品、会话和运行中消息下标 36 的实际结果。第十二章 4,398 字符，共 262 个不同位置，164 处已有两次换行，98 处为零。该次位置含 `before` 和 `byte_offset`，后继声明的 `boundary_id` 仅要求非空字符串。后继响应没有提交分段操作。该例证明位置规模和现有传参形式，不证明需要调段或分段成效。已给过的邻文不在工具说明里再贴一遍。

<a id="format-handoff-words"></a>

### 18.2 模型收到的普通声明

**工具名**　`format_prose`

四段按序组成 `description`。只在操作方法后加当前需要的条件句。参数文案随真实可用字段发送。小标题、条件表、执行规则、示例不一起发送。所有〈…〉按当次真实可用数据替换。

**能力用途**

> 只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。

**使用条件**

> 作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。

**操作方法**

> 先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。

**参数及结果解释**

> “已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。

**动态追加原文。** 前两句按是否明确绑定选一句。其余根据本次可见的原件、范围和资格按需提供。句子是作品资料，不能产生权限。

| 条件 | 发给模型的原文 |
|---|---|
| 已选精确章与版本 | 已选定这一章和版本，直接沿用，不传 target_ref（数据）〈章节及版本〉 |
| 没有明确绑定 | 只选作者要调的那一章。一份方案只处理同一章、同一版。 |
| 取得位置 | 只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。 |
| 有明确范围 | 只调本次允许的范围。读完全章也不要改范围外的换行。 |
| 多个正文场 | 可以分别调整不同场内的位置。保留原场次序、空位和场间分隔，不合并场。 |
| 存在补查需要及合法入口 | 找不到所需位置，先核对本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。 |
| 多处可选 | 未选位置保持正式原文的样子，不要逐处填写“保持不变”。 |
| 作者要求重做尚未采用的预览 | 上次预览尚未采用。这次仍从当前正式原文开始，连同上次仍要保留的调整，提交一份完整方案。 |

**何时不给。** 无正式正文、只剩其他版本、没有完整的同版原文、没有当前可用的位置或没有提交资格时，不发空工具。未采用的正文稿、内部试稿、作者未提交的编辑、受限交付选区、其他只读预览、批量跨章调整均不改投同名正式章。只讨论读感时主创直接答复，工具可用本身不等于委托成立。指定改字又涉及换行时按授权范围沿 18B 或 18C，只有分段委托绝不借机改字。

<a id="format-handoff-read"></a>

### 18.3 07 怎样把可选位置给主创

沿 [07 正式章读取](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1842-L1884) 和[当前稿件场景 36](2026-12-29-current-manuscript-messages.md#case-36)。保留已定读口短文。第一次可以用 `{"chapter_seq":3,"formatting":true}`。返回真实 `next_cursor` 后，下一次只交 `{"cursor":"C2"}`，这里 C2 仅示意上次给出的标记。不能拿别的章、版本或其他视图的标记来续读。

| 实际条件 | 发给主创的指引原文 |
|---|---|
| 07 的只调分段指引 | 只调正式章分段时，用 read_chapter 读取目标章，首次带 formatting=true。需要续读时只传 cursor，值用上次的 next_cursor。 |
| 本页有合法位置 | 看左边的末句和右边的开头来定位。current_lines 是现有换行数。只用本次列出的 boundary_id，未选位置原样保留。 |
| 本页没有完整位置，尚有后页 | 本页没有可选的完整换行位置。还有后文，按 next_cursor 继续读取。 |
| 部分页未覆盖 | 〈章及版本〉还缺〈范围〉。先补读同一版正文，不能只凭最后一页提交。 |
| 已读完普通正文，未取得所需位置 | 已经取得正文。要调分段还需用 read_chapter 的 formatting=true 取得相关页的换行位置。 |
| 整章及边界查询已完成，确实无位置 | 这一版没有可调的换行位置。不要为分段重抄正文或改动标点。 |

**两项资格分别核。** 最新作者输入后读准同一正式版的完整原文。普通页可以贡献原文覆盖，只有分段视图实际提供的位置才可以选。已经读到的同版原文无需为取得“已读”标志重复读取。还想全面评估全章可选位置时，分段页也须覆盖所需范围。没有完整位置的一页不证明整章没有可调处。已收到的页与同批尚未回传的读取分开。跨页断开的换行需要读口先提供完整位置，不让主创拼接编号。

在当前分页函数的 6,000 字素边界上核过两类情形。句末零换行位置正好落在页尾，前后页可能返回同一个引用。在一组两个 LF 正中分页，两页可能均未完整返回这个位置。前者按同一原件去重，后者须由 07 沿合法读页提供完整位置，无法取得时只说明缺口。不能把翻到末页当作所有位置都已可选。

**位置数据。** 应用按实际场和原文给 `boundary_id`、`scene_seq`、`left`、`right`、`current_lines`。原始换行编码和偏移由应用保留。以下是第一例的短邻文示意，原文按第 12 节的[《门外》](#format-prose-examples)提供。旁边的摘录用于辨认位置，不替代原文。

```json
{
  "formatting_boundaries": [
    {"boundary_id":"f1","scene_seq":1,"left":"她按下门铃。","right":"屋里没有动静。","current_lines":2},
    {"boundary_id":"f2","scene_seq":1,"left":"屋里没有动静。","right":"“是我。”","current_lines":0},
    {"boundary_id":"f3","scene_seq":1,"left":"“是我。”","right":"门开了。","current_lines":1},
    {"boundary_id":"f4","scene_seq":1,"left":"门开了。","right":"","current_lines":0}
  ]
}
```

一次只调一章。应用按实际请求绑定作品、会话、运行、委托、正式章和版本。07 返回的短引用供 18D 原样使用。现有原始 `fN` 在各版内从头编号，Application 应在同时可见的对象之间消除同号歧义，同一版同一位置在重复页中只给一个可选值。`F3` 这类章节选项和 `f3` 这类位置各有所属字段，不能靠首字母、顺序或相同对白猜测。`tN`、`bN`、自检 `refs`、预览引用均不代替可调位置。

只有一个可用章但没有明确绑定，也应由主创按作者原话选择。实际有明确的范围约束才按该范围收窄枚举。仅由作者自然语言限定“只改门口对话”时，主创对照原文遵守，不增加应用语义分类器。05 只用于必要的章位查证，纯分段不要求先查前后章、大纲或重新做工作设计。

<a id="format-handoff-fields"></a>

### 18.4 参数原文和可选组合

| 字段 | 类型与出现条件 | 发给主创的原文 |
|---|---|---|
| `target_ref` | 尚未精确绑定时必填，限本次可选的一个正式章版本 | 从已读全且允许分段的正式章中选一个引用。只用该版对应的换行位置。可选章节（数据）〈章节〉 |
| `line_break_changes` | 必填，非空数组，同一位置不能重复 | 只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。 |
| `line_break_changes[].boundary_id` | 必填，限定本章本版确实提供的可调位置 | 原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。 |
| `line_break_changes[].lines` | 必填，整数 `0`、`1`、`2` | 填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。 |
| `used_materials` | 必填，实际采用的短引用数组，去重 | 只选实际影响本次分段的有效材料，如作者已定的节奏要求。正式原文和位置由应用记录，不必重报。没有另用材料填 []。本次可选材料（数据）〈材料〉 |
| `purpose` | 首次请求交付必填，枚举只有 `deliver` | 只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。 |
| `request_confirmation` | 首次请求交付必填布尔值 | 只给作者看预览填 false，省略 after_answer。确需作者在交付时决定是否采用才填 true，并给出 after_answer。不要重复发题。 |
| `after_answer` | 仅确认选择为 `true` 时必填，`continue` 或 `finish` | 答后还要核实、回应或继续创作，选 continue。只有作者点选后本次委托就完成，才选 finish。自由答复仍由你理解。 |

**动态替换原文。**

| 本次条件 | 字段说明 |
|---|---|
| 没有额外可选材料，数组上限为 0 | 本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。 |
| 只允许供读，确认选择固定 `false`，不提供 `after_answer` | 本次只能交预览，填 false，不传 after_answer。 |
| 本次是待交自修，替换清单说明 | 只列最终仍与正式原文不同的位置，每处一次。保留上次调整要再列，恢复原样就省略。不要只交相对上次预览的差异。 |
| 自修可以增加材料 | 上次仍有效的依据随原方案保留。只列这次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| 自修无新增材料选项 | 原有依据保留。本次没有可新增的材料，填 []。 |

**普通请求只用四至六个顶层字段。** 已绑定、仅供读需清单、取材、用途、确认选择四项。未绑定增加一个 `target_ref`，确实要作者当场决定且可以合法等待时再加 `after_answer`。申请确认不代表已经登记题目。没有 `draft`、`draft_ref`、`correction_of`、`working_design_ref`、题名、段落理由、`body`、`items`、`append_body`、替换文本或预览全文。一次方案只允许已给出、与目标组合合法的字段。多个章节同时合格时，`target_ref` 与本章位置在同一分支核对，不能仅用所有位置的并集。

**怎样确定数字。** 屏幕自动折行、字号和显示段距都不属于真实换行。两个连续换行之间空一行。0 只去掉该处换行，不删左右空格。现有三个或更多换行时，若要保留，直接不选。主动设置的最终值仍只有 0、1、2。`current_lines` 描述正式原文，模型不回传。若作者要在两句之间留两行空白，原文不具备该效果且需设成 3，当前不能准确办理，应如实说明，不擅自近似成 2。

| 原来 | 作者要的效果 | 主创填什么 |
|---|---|---|
| 0 | 两句分成相邻两行 | 1 |
| 1 | 两句之间多留一行空白 | 2，不填增量 1 |
| 2 | 消掉中间空白，仍另起一行 | 1 |
| 2 | 两句直接连读 | 0 |
| 3 或更多 | 原样保留 | 不列该位置 |
| 已符合要求 | 不改 | 不列。整章均符合时不调用 |

**只改合法换行。** 已有真实换行组或读口认定的句末、闭引号后的合法位置才可调。原文已有的分隔优先。不自行扫描标点、不拆开组合字符、不凭相似句挪位。CRLF 算一次，单独 CR 或 LF 各算一次。减少保留原换行前缀，增加沿最后一个原换行的编码，无原换行时新增 LF。未选位置保留原字节。每个场中的非 CR/LF 字节及其顺序不变，包括空格、制表符、标点、符号和组合字符。不能拆并或移动真实场，也不能改动场间系统分隔、空场、空位及其他章。

<a id="format-handoff-repair"></a>

### 18.5 唯一待交预览在交付前自修

**专用短文。** 只在同一委托还有效、唯一待交预览已实际供给主创、已发现可用换行纠正的问题、原正式底本和相应可调范围仍有效、还有合法自主修订机会时提供。此时不并列提供普通交付分支。应用给上一次真正发生的变化，原文中的位置和换行数仍从 07 取。上次的短表可与当前预览一起给，不要求模型重抄预览。

```text
只修正这份待交分段方案。原交付选择已保留，不改字句。
自检发现的问题能在允许范围内靠调整换行解决时才用。不要为改分段重写正文。
仍以同一版正式原文为底，一次列齐最终要改的位置。上次仍要保留的调整也要列，恢复原状的位置不列。不要按预览重新编号。
本次仍按正式原文选位置（数据）〈章节及版本〉
上一份待交方案相对正式原文的变化（数据）〈位置与前后换行数〉
应用会从正式原文重新生成完整预览。请审读新版，按提示复核受影响的内容，不重复请求交付。
```

有范围或多场限制时只补对应的普通范围句。原请求已有随稿确认选择且需要提醒时追加“已保留原随稿确认要求，交付前不另发题。” 已完成一轮自主调整、尚有资格时追加“已自主调整一轮。只有仍有明确遗漏或新问题，且能在原范围内改准时，才用第二轮。” 到限仍复核最后的预览，不再开放第三轮操作。

**本次仅两个顶层参数。** 保留 `line_break_changes` 和 `used_materials`。原正式章、版本、操作范围、交付及答后选择沿原请求恢复并重核。没有第二次选择目标、发题、补正文或试写。应用只接受当前版已给出的合法位置。预览内展示的文字片段、自检 `refs` 和旧版同号位置均不自动取得调整资格。

**完整清单只指相对正式原文要改变的那些位置。** 不能只报与上一份预览相比又动了什么。下例相对于同一版正式原文计算，应用给出上一版的实际变化，避免主创凭记忆补号。

| 位置 | 正式原文 | 前一次待交预览 | 这次希望得到 | 当前怎么填 |
|---|---:|---:|---:|---|
| f1 门铃后 | 2 | 0 | 0 | 保留前一次合并，仍列 `f1 → 0` |
| f2 对白前 | 0 | 0 | 1 | 新增 `f2 → 1` |
| f3 开门前 | 1 | 2 | 1 | 恢复原来的一个换行，不列 f3。填 0 会把两句接起来 |
| f4 章末 | 0 | 0 | 0 | 不列 |

**两份对照分别核。** 相对正式章，最终改变 f1、f2。相对上次预览，实际变化在 f2、f3。若本次仍是原待交方案，应用核同版，不产生新版本或多算一轮。若自检发现全部调整都不值得保留，不发空清单或假改动。如实交回判断，保留正式原文，不能把有未解问题的待交预览自动交出去。是否暂停和如何说明按[已有到限及问题处置](2026-12-29-pre-delivery-self-review.md#after-limit)办理。重复提交原请求时只查回原结果。只有确实存在待处理问题且允许自修时，才能更新待交预览。

**与作者看稿后再改分开。** 已交预览尚未采用时，按 25B 回看原方案，再按 07 核当前正式原文及合法位置。作者另请重做是新要求，重新明确交付与确认方式，不沿用内部自修的省参资格。原预览保留，不叠加或覆盖。若前一份已采用，改以采用后的新正式版重读。正式底稿中途改字或换版时，旧计划不得自动套到新版，也不能将另一版的确认转来使用。

**审读的实际意义。** 应用保证字句没变，主创仍须看换行后“是我。”像谁说的，动作是否还跟着原来的人，是否把悬念提前揭开，停顿是否符合当前意图。按已定[覆盖与复用](2026-12-29-pre-delivery-self-review.md#coverage-reuse)看完整新版和受影响处，不能只凭非换行字节一致宣称全部判断成立。不强制逐句分段或固定留白。若问题需要改字，只指出授权外的影响，不自动切到 18B 或 18C。

<a id="format-handoff-receipts"></a>

### 18.6 结果反馈和恢复原文

**一、18D 本次调用的唯一回执。** 沿原生七字段。`ok` 和 `data.status` 说明工具交换，业务内容沿 `data.content` 返回。建议用 `tool=format_prose`、`status=prepared`、`position`、`preview_kind`、`changes`、可核准的 `production_write_performed=false` 及 `summary`。`changes` 按原正式版与实际预览逐处给 `boundary_id`、`before_lines`、`after_lines` 和 `changed`。长清单按需要节选并标明范围，不能拿节选代替完整预览审读。待检阶段不给新的作者交付原件、问题、等待、试写或补正引用。

| 事实 | 模型收到的原文或按需追加句 |
|---|---|
| 已经形成预览 | 〈章〉的分段预览已准备，尚未交付。实际调整〈数量〉处换行。正式正文未改。请审读整章预览并提交自检。 |
| 部分相同 | 另有〈数量〉处与原文相同，未改。 |
| 单处变化 | 〈位置说明〉从〈原状态〉改为〈预览状态〉。 |
| 已经选择随稿确认 | 随稿确认要求已保留，当前未发题。 |
| 自修有变化 | 〈章〉的待交预览已更新，尚未交付。相对正式原文调整了〈数量〉处。〈与上次预览的必要区别〉正式正文未改。请复核新版整章预览，原交付选择已保留。 |
| 同一待交方案已准备 | 这份方案已经准备，尚未交付。沿原预览继续检查，不重复提交。 |
| 自修结果与待交版相同 | 本次与当前待交预览相同，没有生成新版。请核对原问题是否仍在。 |
| 全部与正式版相同 | 所选位置的换行已符合方案，没有实际变化。未生成新预览，正式正文未改。 |

**二、尚未能调整或提交失败。** 按实际情况加“未执行。”或“未生成分段预览，正式正文未改。”。实际已经提交、等待状态未明或结果未知时不用失败模板。具体错误指出项次和可核的字段路径，项次从 1 开始，数组下标从 0 开始。动笔前只给当前确实可用的查证路径。

| 触发条件 | 原文 |
|---|---|
| 未读全章 | 〈章〉还缺〈范围〉的同版原文。先补读，不能只凭最后一页调整分段。 |
| 只有普通阅读 | 本次还没取得可用换行位置。请用 read_chapter 带 formatting=true 读取该章。 |
| 尚未取得同批结果 | 先收到实际读章结果，再选择其中给出的换行位置。 |
| 没有正式正文 | 〈章或位置〉没有可供分段的正式正文。 |
| 目标是其他稿件 | 本次只能调整正式章。〈指定稿件〉未作为当前正式正文提供，不会改动同名章节。 |
| 底稿不明或不符 | 〈底稿差别〉。请核对作者所指章节，不能把一章的位置用在另一章。 |
| 旧版或失效 | 〈章〉的底稿版本已失效或无法核实。请重读当前正式版及其换行位置，不照搬旧编号。 |
| 位置未提供 | 第〈序号〉项的位置不在本次可用范围。先核对原文和已提供的位置，不自行编写编号。 |
| 场间或句中无合法位置 | 这里没有可用的换行位置。不能拆开未提供的句中位置或改变场间分隔。 |
| 重复位置 | 第〈甲〉项和第〈乙〉项指向同一位置。每处只保留一个最终值。 |
| 行数有误 | 第〈序号〉项请填整数 0、1 或 2，表示最终换行数。 |
| 包含正文或越权字段 | 只提交换行位置和目标换行数及本次交付参数，不传正文、标题或替换文字。 |
| 不完整或空计划 | 请在同一方案中列齐要调整的位置。无需调整时直接说明，不提交空方案。 |
| 取材失效 | 〈材料及原因〉。请核对本次分段实际采用的有效依据。 |
| 确认组合有误 | 只交预览填 false，不传 after_answer。允许并需要当场决定时才填 true 和答后安排。 |
| 只可供阅读 | 本次只能交预览，填 false，不传 after_answer。 |
| 保真校验未通过 | 无法保证字句、未选位置或场归属不变。已停止本次处理，不改用全文重写。 |
| 其他参数错误 | 请按本次声明修正〈字段和原因〉。数组下标从零开始。 |
| 自修重复选择交付 | 原交付选择已经保留。请去掉〈多传字段〉，只交本次完整换行方案和新增取材。 |
| 复用过期位置 | 这些位置来自先前版本。请回到当前同一正式版核对，不用预览里的文字片段编号代替。 |

一个位置重复、同一项冲突、越界、跨章或任何一项不合法时，整份方案不成立。不能只挑合法项生成另一份预览。`uniqueItems` 能拒绝完全相同的重复项，位置相同但 `lines` 不同的两项仍须按 `boundary_id` 核唯一性。错误不能静默删项。没有 `correction_of` 分支。明确没办成、版本与资格仍有效时，按实际提示重新提交完整必要清单和当次必填项，永远不重抄正文。

| 恢复条件 | 独立反馈原文 |
|---|---|
| 已经交付 | 本次没有重复交付。请沿原预览核对实际变化和处置状态。 |
| 交付结果未知 | 预览交付结果待核。先回查原调用和交付记录，查明前不要重复提交。 |
| 工具未提供 | 本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。 |
| 只读 | 本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。 |
| 同笔提交回滚 | 这次预览交付和随稿确认都没有保存。先前已保存的检查结果仍保留，请先核实本次提交状态。 |

**三、自检与实际交付。** 实际预览形成后给同一主创后继请求审读，先核全章覆盖，再按[独立自检回执](2026-12-29-pre-delivery-self-review.md#self-check-replies)保留进度和问题。缺原文只补实际缺口。主创不报告是否允许发布，不重填 37 项表到 18D。已知偏差、作者改口、暂停及到限均按已有机制处理。无权限或用尽轮次时，仍可在授权内读回和复核，不能借重做开第三轮。

实际提交后沿原对话供作者阅读。需要继续判断时才给主创下面的应用事实。按真实变化数计算，不能把模型所报项数、最终总行数或段数当作变化数。用户可见提示用相关句子定位，不要求作者辨认技术引用。

| 事实 | 原文 |
|---|---|
| 有实际变化 | 〈章〉的分段预览已交付。应用按原文调整了〈数量〉处换行，字句、标点、空格和未选位置保持不变。 |
| 部分位置原本相同 | 另有〈数量〉处原本就符合要求，未改。 |
| 一处对照 | 〈位置说明〉从〈原状态〉改为〈新状态〉。 |
| 只交预览 | 未发确认题，正式正文未改。 |
| 已确认登记并等待 | 确认题已登记，正在等作者回答。正式正文未改，不要重复发题。 |
| 预览已交，确认未建立 | 确认题未建立。〈原因〉正式正文未改。仍需确认时沿这份预览发题，不要重交。 |
| 确认已登记，等待待核 | 确认题已登记，等待状态待核。先查原题，不重复发题。 |
| 预览已交，确认结果未知 | 确认状态待核。先查原题和处置结果，不重交预览。 |

真实交付才给 `status=delivered`、`artifact_ref`、章节和应用生成的分段预览标识。只有题登记成功才给 `question_ref`、`confirmation=registered`、`after_answer`，真实等答才给 `wait=awaiting_author`。实际预览交付后，不对 18D 追加第二个工具回执。只给作者看不自动发题。已交原件仅缺确认且仍需确认时沿 23B。原题不因内部重做提前关闭，旧答复不自动移给新版。应用不为显示每一步进度额外向模型请求。完全断线无回执时先查原提交，不虚构失败。

**四、后续正式处置或查证。** 按统一授权和真实原件办理 27A、27B。只读预览只能按实际资格采用或舍弃，不能直接编辑预览后采用。选择采用前仍要核同一章、同版原文、原计划、真实授权和作者看到的预览，重新生成的内容必须与该预览一致。只给有实际变化的场生成新版本。禁止因只改换行就省略作者正式决定。

| 实际处置 | 原文 |
|---|---|
| 正式采用成功 | 〈章〉已按核实的预览采用，实际调整〈数量〉处换行，原稿保留。 |
| 已舍弃 | 本次分段方案已舍弃，正式正文未改。 |
| 底稿或预览变化 | 本次未写入。〈变化或不一致〉。请核对当前正式章和作者看到的预览，不能沿用旧确认。 |
| 事务未成立 | 本次采用未生效。〈真实原因〉。正式正文未改。 |
| 采用结果未知 | 本次采用结果待核。先查原处置回执和正式正文，暂不重复执行。 |

已证事实才用上述各句。08 查原调用与回执，25 查已交付原件和版本，正式处置回执说明是否实际办理，07 查当前在书正文。原文相同不证明某次提交已经成功。重试要恢复同次真实结果，不能再次应用历史方案。

<a id="format-handoff-cases"></a>

### 18.7 七个完整请求和两个异常结果

沿[原四个场景和两份异常](#format-prose-examples)保留主创调用及原有参数组合，增列同一委托的待交自修与作者读后重做。前四例、第五例及第七例分别有各自委托。第六例接第五例。示例引用只在相应章、版本和有效请求中适用。

以下用 Chat 形式展开当次 `tools[]` 里的完整一项。主创只交参数，示例答案不随声明发送。示意短章省去无关上下文。标明“应用生成”的文字从正式原件按实际计划取得，交给主创审读，绝不让主创把预览当 `body` 填回。实际交付后才可能成立的事实另列，假设已核完整阅读、实际判断、授权和同一版本，没有第二条工具回执。

**第三章《门外》同一版正式原文。** 用于第 1、4、5、6、7 例。文末代码块收行不计入正文。

```text
她按下门铃。

屋里没有动静。“是我。”
门开了。
```

<a id="format-request-1"></a>

#### 18.7.1 已绑定第三章，合并、拆段和留白

作者指定开头两句连读，“是我。”单独成段，开门前空一行。引用和预览见本节《门外》。选了三处，f4 没有提交。

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。\n先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第三章《门外》 · 当前正式版\"}\n只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n找不到所需位置，先核对本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。\n未选位置保持正式原文的样子，不要逐处填写“保持不变”。\n“已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只能交预览，填 false，不传 after_answer。"}
      },
      "required": ["line_break_changes","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f1",
      "lines": 0
    },
    {
      "boundary_id": "f2",
      "lines": 1
    },
    {
      "boundary_id": "f3",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f1",
          "before_lines": 2,
          "after_lines": 0,
          "changed": true
        },
        {
          "boundary_id": "f2",
          "before_lines": 0,
          "after_lines": 1,
          "changed": true
        },
        {
          "boundary_id": "f3",
          "before_lines": 1,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的分段预览已准备，尚未交付。实际调整 3 处换行。正式正文未改。请审读整章预览并提交自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O41",
  "budget_after": null
}
```

**应用生成，随后供主创审读的实际短章预览**

```text
她按下门铃。屋里没有动静。
“是我。”

门开了。
```

**实际交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D41",
  "position": "第三章《门外》",
  "preview_kind": "应用生成的分段预览",
  "changes": [
    {
      "boundary_id": "f1",
      "before_lines": 2,
      "after_lines": 0,
      "changed": true
    },
    {
      "boundary_id": "f2",
      "before_lines": 0,
      "after_lines": 1,
      "changed": true
    },
    {
      "boundary_id": "f3",
      "before_lines": 1,
      "after_lines": 2,
      "changed": true
    }
  ],
  "production_write_performed": false,
  "summary": "第三章《门外》的分段预览已交付。应用按原文调整了3处换行，字句、标点、空格和未选位置保持不变。未发确认题，正式正文未改。"
}
```

<a id="format-request-2"></a>

#### 18.7.2 两章可选，仅改重复对白的第二处

例中正式第七章有两处“别走。”，只在第二处后留白。正式第三章也可读，不能混用位置。作者要求交付后决定是否采用，答后仍有工作。

<details>
<summary>展开实际声明、模型参数及对应结果</summary>

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。\n先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。\n只选作者要调的那一章。一份方案只处理同一章、同一版。\n只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n找不到所需位置，先核对本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。\n未选位置保持正式原文的样子，不要逐处填写“保持不变”。\n“已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["F3","F7"],"description":"从已读全且允许分段的正式章中选一个引用。只用该版对应的换行位置。可选章节（数据）[{\"ref\":\"F3\",\"label\":\"第三章《门外》 · 正式版\"},{\"ref\":\"F7\",\"label\":\"第七章《渡口》 · 正式版\"}]"},
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f1","f2","f3","f4","f5","f6","f7","f8"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {
          "type": "array",
          "items": {"type":"string","enum":["M1"]},
          "uniqueItems": true,
          "description": "只选实际影响本次分段的有效材料，如作者已定的节奏要求。正式原文和位置由应用记录，不必重报。没有另用材料填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"已读写作约束 · 让关键回应前的沉默独立成段\"}]"
        },
        "purpose": {"type":"string","enum":["deliver"],"description":"只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看预览填 false，省略 after_answer。确需作者在交付时决定是否采用才填 true，并给出 after_answer。不要重复发题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核实、回应或继续创作，选 continue。只有作者点选后本次委托就完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["target_ref","line_break_changes","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "target_ref": {"type":"string","enum":["F3"]},
            "line_break_changes": {"items":{"properties":{"boundary_id":{"type":"string","enum":["f1","f2","f3","f4"]}}}}
          }
        },
        {
          "properties": {
            "target_ref": {"type":"string","enum":["F7"]},
            "line_break_changes": {"items":{"properties":{"boundary_id":{"type":"string","enum":["f5","f6","f7","f8"]}}}}
          }
        }
      ],
      "anyOf": [
        {"properties":{"request_confirmation":{"enum":[false]}},"not":{"required":["after_answer"]}},
        {"properties":{"request_confirmation":{"enum":[true]}},"required":["after_answer"]}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "F7",
  "line_break_changes": [
    {
      "boundary_id": "f7",
      "lines": 2
    }
  ],
  "used_materials": ["M1"],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第七章《渡口》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f7",
          "before_lines": 0,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第七章《渡口》的分段预览已准备，尚未交付。实际调整 1 处换行。随稿确认要求已保留，当前未发题。正式正文未改。请审读整章预览并提交自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O42",
  "budget_after": null
}
```

**应用生成，随后供主创审读的实际短章预览**

```text
“别走。”她说。“别走。”

这一次，他听见了。
```

**实际交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D42",
  "position": "第七章《渡口》",
  "preview_kind": "应用生成的分段预览",
  "changes": [
    {
      "boundary_id": "f7",
      "before_lines": 0,
      "after_lines": 2,
      "changed": true
    }
  ],
  "production_write_performed": false,
  "question_ref": "Q42",
  "confirmation": "registered",
  "wait": "awaiting_author",
  "after_answer": "continue",
  "summary": "第七章《渡口》的分段预览已交付。应用按原文调整了1处换行，字句、标点、空格和未选位置保持不变。确认题已登记，正在等作者回答。正式正文未改，不要重复发题。"
}
```

</details>

<a id="format-request-3"></a>

#### 18.7.3 同章不同场，报了两项，实际只改一处

第八章有两个实际正文场，应用能核准的允许范围只有 f9 和 f10。f9 已经换行一次，f10 由两次改为一次。列表出现两项，实际只改一处。场间分隔不在选项中。

<details>
<summary>展开实际声明、模型参数及对应结果</summary>

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。\n先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第八章《纸船》 · 当前正式版\"}\n只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n只调本次允许的范围。读完全章也不要改范围外的换行。\n可以分别调整不同场内的位置。保留原场次序、空位和场间分隔，不合并场。\n未选位置保持正式原文的样子，不要逐处填写“保持不变”。\n“已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f9","f10"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只能交预览，填 false，不传 after_answer。"}
      },
      "required": ["line_break_changes","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f9",
      "lines": 1
    },
    {
      "boundary_id": "f10",
      "lines": 1
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第八章《纸船》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f9",
          "before_lines": 1,
          "after_lines": 1,
          "changed": false
        },
        {
          "boundary_id": "f10",
          "before_lines": 2,
          "after_lines": 1,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第八章《纸船》的分段预览已准备，尚未交付。实际调整 1 处换行。另有 1 处与原文相同，未改。正式正文未改。请审读整章预览并提交自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O43",
  "budget_after": null
}
```

本例用两个短场核对结构。第一场为 `甲。\n乙。`，第二场为 `丙。\n\n丁。`，两场之间另有应用固定分隔。这里的 `\n` 表示真实 LF。`f9`、`f10` 是 07 给出的两处场内位置。实际预览如下，第一场和场间分隔保持原样。

```text
甲。
乙。

丙。
丁。
```

**实际交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D43",
  "position": "第八章《纸船》",
  "preview_kind": "应用生成的分段预览",
  "changes": [
    {
      "boundary_id": "f9",
      "before_lines": 1,
      "after_lines": 1,
      "changed": false
    },
    {
      "boundary_id": "f10",
      "before_lines": 2,
      "after_lines": 1,
      "changed": true
    }
  ],
  "production_write_performed": false,
  "summary": "第八章《纸船》的分段预览已交付。应用按原文调整了1处换行，字句、标点、空格和未选位置保持不变。另有1处原本就符合要求，未改。未发确认题，正式正文未改。"
}
```

</details>

<a id="format-request-4"></a>

#### 18.7.4 只有一个可选章但尚未绑定，要求随稿确认

第三章虽已完整提供且只有一个合资格版本，仍未明确绑定。本次只调整开门前的停顿。实际允许随预览发题，作者点选后可以结束。

<details>
<summary>展开实际声明、模型参数及对应结果</summary>

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。\n先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。\n只选作者要调的那一章。一份方案只处理同一章、同一版。\n只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n未选位置保持正式原文的样子，不要逐处填写“保持不变”。\n“已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {"type":"string","enum":["F3"],"description":"从已读全且允许分段的正式章中选一个引用。只用该版对应的换行位置。可选章节（数据）[{\"ref\":\"F3\",\"label\":\"第三章《门外》 · 正式版\"}]"},
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。"},
        "request_confirmation": {"type":"boolean","description":"只给作者看预览填 false，省略 after_answer。确需作者在交付时决定是否采用才填 true，并给出 after_answer。不要重复发题。"},
        "after_answer": {"type":"string","enum":["continue","finish"],"description":"答后还要核实、回应或继续创作，选 continue。只有作者点选后本次委托就完成，才选 finish。自由答复仍由你理解。"}
      },
      "required": ["target_ref","line_break_changes","used_materials","purpose","request_confirmation"],
      "additionalProperties": false,
      "oneOf": [
        {"properties":{"request_confirmation":{"enum":[false]}},"not":{"required":["after_answer"]}},
        {"properties":{"request_confirmation":{"enum":[true]}},"required":["after_answer"]}
      ]
    }
  }
}
```

**主创调用实参**

```json
{
  "target_ref": "F3",
  "line_break_changes": [
    {
      "boundary_id": "f3",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "finish"
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f3",
          "before_lines": 1,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的分段预览已准备，尚未交付。实际调整 1 处换行。随稿确认要求已保留，当前未发题。正式正文未改。请审读整章预览并提交自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O44",
  "budget_after": null
}
```

**应用生成，随后供主创审读的实际短章预览**

```text
她按下门铃。

屋里没有动静。“是我。”

门开了。
```

**实际交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D44",
  "position": "第三章《门外》",
  "preview_kind": "应用生成的分段预览",
  "changes": [
    {
      "boundary_id": "f3",
      "before_lines": 1,
      "after_lines": 2,
      "changed": true
    }
  ],
  "production_write_performed": false,
  "question_ref": "Q44",
  "confirmation": "registered",
  "wait": "awaiting_author",
  "after_answer": "finish",
  "summary": "第三章《门外》的分段预览已交付。应用按原文调整了1处换行，字句、标点、空格和未选位置保持不变。确认题已登记，正在等作者回答。正式正文未改，不要重复发题。"
}
```

</details>

<a id="format-request-5"></a>

#### 18.7.5 同一委托的第一次待交预览

独立于第一例。作者只要求前两句连读、让门外人的声音清楚，开门别故意拖长。主创提出下列方案。预览里对白仍跟在“屋里没有动静。”之后，开门前反而多了空行。这里没有产生作者可读的交付。

<details>
<summary>展开实际声明、模型参数及对应结果</summary>

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。\n先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第三章《门外》 · 当前正式版\"}\n只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n找不到所需位置，先核对本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。\n未选位置保持正式原文的样子，不要逐处填写“保持不变”。\n“已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只能交预览，填 false，不传 after_answer。"}
      },
      "required": ["line_break_changes","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f1",
      "lines": 0
    },
    {
      "boundary_id": "f3",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f1",
          "before_lines": 2,
          "after_lines": 0,
          "changed": true
        },
        {
          "boundary_id": "f3",
          "before_lines": 1,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的分段预览已准备，尚未交付。实际调整 2 处换行。正式正文未改。请审读整章预览并提交自检。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O49",
  "budget_after": null
}
```

**应用生成，随后供主创审读的实际短章预览**

```text
她按下门铃。屋里没有动静。“是我。”

门开了。
```

主创读过预览后指出对白仍可能被误会成从屋里传来，开门前的留白也影响了作者要求的即时回应。问题能在原范围内只改换行解决。该版尚未交给作者，原选择保留，接[第 6 例](#format-request-6)。

</details>

<a id="format-request-6"></a>

#### 18.7.6 交前自修，保留 f1、增加 f2、撤去 f3

承接例 5。同一主创已读整章预览，实际自检发现说话人可能被误读、开门停顿过长。假设仍有修订资格，原正式版未变。选项均指原正式版，先前的有效交付选择由应用保留。与正式原文相比实际改动 f1、f2。与上份待交方案相比 f1 未再变，f2 新调，f3 恢复正式原状。

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只修正这份待交分段方案。原交付选择已保留，不改字句。\n自检发现的问题能在允许范围内靠调整换行解决时才用。不要为改分段重写正文。\n仍以同一版正式原文为底，一次列齐最终要改的位置。上次仍要保留的调整也要列，恢复原状的位置不列。不要按预览重新编号。\n本次仍按正式原文选位置（数据）{\"label\":\"第三章《门外》 · 原正式版\",\"scope\":\"同一份待交分段方案\"}\n上一份待交方案相对正式原文的变化（数据）[{\"boundary_id\":\"f1\",\"before_lines\":2,\"after_lines\":0,\"changed\":true},{\"boundary_id\":\"f3\",\"before_lines\":1,\"after_lines\":2,\"changed\":true}]\n应用会从正式原文重新生成完整预览。请审读新版，按提示复核受影响的内容，不重复请求交付。",
    "parameters": {
      "type": "object",
      "properties": {
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列最终仍与正式原文不同的位置，每处一次。保留上次调整要再列，恢复原样就省略。不要只交相对上次预览的差异。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"原有依据保留。本次没有可新增的材料，填 []。"}
      },
      "required": ["line_break_changes","used_materials"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f1",
      "lines": 0
    },
    {
      "boundary_id": "f2",
      "lines": 1
    }
  ],
  "used_materials": []
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f1",
          "before_lines": 2,
          "after_lines": 0,
          "changed": true
        },
        {
          "boundary_id": "f2",
          "before_lines": 0,
          "after_lines": 1,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的待交预览已更新，尚未交付。相对正式原文调整了 2 处。上一版开门前多留的空行已撤去，正式正文未改。请复核新版整章预览，原交付选择已保留。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O50",
  "budget_after": null
}
```

**应用生成，随后供主创审读的实际短章预览**

```text
她按下门铃。屋里没有动静。
“是我。”
门开了。
```

**实际交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D46",
  "position": "第三章《门外》",
  "preview_kind": "应用生成的分段预览",
  "changes": [
    {
      "boundary_id": "f1",
      "before_lines": 2,
      "after_lines": 0,
      "changed": true
    },
    {
      "boundary_id": "f2",
      "before_lines": 0,
      "after_lines": 1,
      "changed": true
    }
  ],
  "production_write_performed": false,
  "summary": "第三章《门外》的分段预览已交付。相对正式原文调整了 2 处换行。未发确认题，正式正文未改。"
}
```

<a id="format-request-7"></a>

#### 18.7.7 作者看过预览，另请重做

独立分支。作者看了例 1 的 D41 但未采用，明确说只保留“是我。”另起一行，其余照原书。已查明 D41 的位置与原章版本，按作者新要求重新取得有效正式原文和位置。采用前旧预览与目前正式章仍是两份材料。此次是新的供读请求，仍须明确交付选择。

<details>
<summary>展开实际声明、模型参数及对应结果</summary>

**本次 18D 声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选位置和换行数，应用保留原字、标点和空格，生成只读预览。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时按修改范围另办，不要用重写全文代替分段。\n先读全指定章的同一版正式原文。看清谁在说话、谁在行动、视角落在哪里、读者何时该知道这件事。只选作者允许且确需改变的位置，填改后的换行总数。不要提交正文。无需调整就说明理由，不调用。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第三章《门外》 · 当前正式版\"}\n只用本次 read_chapter 给出的 formatting_boundaries。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n上次预览尚未采用。这次仍从当前正式原文开始，连同上次仍要保留的调整，提交一份完整方案。\n“已准备”还没交稿。按提示通读应用生成的整章预览并提交自检，核对实际变化和前后读感。符合要求后应用接着交付，不用重交。只有实际交付后才说作者可读，采用前正式正文不变。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要改变的位置，每处一次。同章多处一起交。不需要改变就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {"type":"string","enum":["f1","f2","f3","f4"],"description":"原样选一个本次给出的换行位置引用。核对左右文字，不传句子、段号、偏移量或正文片段引用。"},
              "lines": {"type":"integer","enum":[0,1,2],"description":"填这里改后的换行总数。0 连读，1 另起一行，2 中间空一行。不要填增减量。"}
            },
            "required": ["boundary_id","lines"],
            "additionalProperties": false
          }
        },
        "used_materials": {"type":"array","items":{"type":"string"},"maxItems":0,"description":"本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"},
        "purpose": {"type":"string","enum":["deliver"],"description":"只填 deliver，请求交给作者看分段预览。应用先准备，完成自检并符合要求后再交付。"},
        "request_confirmation": {"type":"boolean","enum":[false],"description":"本次只能交预览，填 false，不传 after_answer。"}
      },
      "required": ["line_break_changes","used_materials","purpose","request_confirmation"],
      "additionalProperties": false
    }
  }
}
```

**主创调用实参**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f2",
      "lines": 1
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**本次 18D 唯一的原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "format_prose",
      "status": "prepared",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f2",
          "before_lines": 0,
          "after_lines": 1,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的新版分段预览已准备，尚未交付。相对正式原文只调整 1 处。旧预览保留，正式正文未改。请审读本次预览。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O51",
  "budget_after": null
}
```

**应用生成，随后供主创审读的实际短章预览**

```text
她按下门铃。

屋里没有动静。
“是我。”
门开了。
```

**实际交付后才有的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D47",
  "position": "第三章《门外》",
  "preview_kind": "应用生成的分段预览",
  "changes": [
    {
      "boundary_id": "f2",
      "before_lines": 0,
      "after_lines": 1,
      "changed": true
    }
  ],
  "production_write_performed": false,
  "summary": "第三章《门外》的新版分段预览已交付。只调整了“是我。”之前的换行。未发确认题，正式正文未改。"
}
```

</details>

<a id="format-negative-examples"></a>

#### 18.7.8 同一位置两个值和全无实际变化

两次均用例 1 的声明及其正式底稿。外层沿[当前七字段映射](../../../apps/novel_common/lib/novel_common/request_ir/content.ex#L130-L166)及[错误投影](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1976-L1990)展示，`data.content.error_code` 区分具体原因。两者均未生成待交预览，不因没有变化就要求重试。

**重复位置，整份方案拒绝**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f2",
      "lines": 1
    },
    {
      "boundary_id": "f2",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "summary": "未生成分段预览，正式正文未改。第 1 项和第 2 项指向同一位置。每处只保留一个最终值。",
      "errors": [
        {
          "path": [
            "line_break_changes",
            1,
            "boundary_id"
          ],
          "rule": "duplicate"
        }
      ],
      "tool": "format_prose",
      "error_code": "invalid_formatting_plan"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "unavailable",
  "message": "未生成分段预览，正式正文未改。第 1 项和第 2 项指向同一位置。每处只保留一个最终值。",
  "retryable": false,
  "observation_ref": "O45",
  "budget_after": null
}
```

**全部已是目标值，没有新预览**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f3",
      "lines": 1
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "summary": "所选位置的换行已符合方案，没有实际变化。未生成新预览，正式正文未改。",
      "production_write_performed": false,
      "tool": "format_prose",
      "error_code": "formatting_no_change"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": "unavailable",
  "message": "所选位置的换行已符合方案，没有实际变化。未生成新预览，正式正文未改。",
  "retryable": false,
  "observation_ref": "O46",
  "budget_after": null
}
```

<a id="format-handoff-proof"></a>

### 18.8 实施与验证边界

**本轮核对。** 主检出 `e24314b7` 加当前文档。回读 32 个 JSON 块，原四例调用实参和结构约束保留。现役 `NovelCommon.Contracts.ToolArgumentSchema` 纯校验与 Ajv 对照 273 份输入，32 份形状合法、241 份应拒绝，结果符合预期。包括同一位置传不同值、全部与原状相同这两种形状合法但不能产出预览的输入，分别由领域规则拒绝和返回无变化。

**现有正文机制。** 对照七份示例的实际清单，按每章位置对应关系还原领域引用，用 `ProseRevision.format` 核七份预览，字节与预期相同。另核重复对白、混合 CRLF、CR 和 LF、空格、制表符、空场、未改场、冲突位置、无变化及跨页位置。这里只验证现有纯领域效果，没有证明新版短引用供给、待交自修及交付已接入，也不能代表作者满意或正式采用成功。

沿 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#format-prose-review) 核主创收到的同版正式原文、实际候选位置、调用、待检和最终反馈。沿 [B90 §8](../../../tasks/slices/B90-application-formatting-capability.md#format-tool-delivery) 核实际换行、预览、只读、采用或舍弃、历史、跨页和重开。沿 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 核同版预览进入后继请求、文学判断、范围和修订上限。以真实 Tauri 原对话、共享阅读和正式作品核对最终效果，不依赖内部状态字样代签。

**2026-12-30 作者确认 18D 调整稿整体定稿。** 本节的工具级指令、动态选项、待交自修、准备回执和实际交付反馈均已确认。五项创作修订工具已完成设计适配，尚未切换生产工具或完成真实桌面验收。

<a id="new-prose-rewrite"></a>

## 19. 17 首次交稿前沿 18C 整体自修（2026-12-30 作者确认整体定稿）

**17 起一份新稿。18C 可在原委托内重写这次新写的全部内容。应用最后交出的仍是同一份新稿或填空稿。** 例如，作者要弟弟讲述送别。只错一句，改一句。若从头到尾靠姐姐未说出口的秘密推动情节，光换人称无法成立，主创可以重写自己还没有交出的这一章。作者不必再次委托。姐姐为什么留下仍由作者决定何时揭晓。

[权限分工](#new-rewrite-boundary) · [17 原文](#new-rewrite-17) · [18C 原文](#new-rewrite-18c) · [动态选项](#new-rewrite-supply) · [结果与恢复](#new-rewrite-replies) · [拟发声明和示例](#new-rewrite-cases) · [实施与验证](#new-rewrite-proof)

<a id="new-rewrite-boundary"></a>

### 19.1 既有设计、当前实现和这次的取舍

| 层次 | 本次范围 |
|---|---|
| 已定设计 | [17 首次起稿](#write-new-prose-handoff)、[18C 原委托整体重写](#rewrite-prose-handoff)、[交前自检及同版交付](2026-12-29-pre-delivery-self-review.md#review-delivery)。读全、可改、可交付、可正式采用分别核实。主创在当前委托下最多自主修订两轮，最后仍须复核 |
| 本次确认 | [方案 C](2026-12-29-pre-delivery-self-review.md#handoff-authority-question)。已有稿整体重写的明确授权条件保留。增加一项独立的适用情形，17 本次新写、尚未交付的完整范围可以在首次交稿前由同一主创沿 18C 整体自修。不能借此改已有原文、改方向或生成另一份独立结果 |
| 当前实现 | 主检出 `e24314b7`。仍由 [propose_prose](../../../apps/novel_application/lib/novel_application/prose_input.ex#L419-L425) 提供操作。[内部稿复用](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L65-L91)按试稿引用还原并可附局改项。[已交稿整写](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L379-L409)核交付原件及[实际读全](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L463-L473)。把待交稿伪装成已有交付会提前产生错误身份。当前尚未实发这一对新声明或完成产品验收 |
| 本次定稿 | 17 把交接说清，不添参数。18C 只在本次确实有资格时改用下文短文，复用单正文加新增取材的两字段输入。沿既有交付结果恢复，不增加工具、授权开关、原因字段、独立 Hook 或语义解析 |

**给模型的操作由当前稿件决定。** 按[四项原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)，主创判断哪里违背作者要求、能否局部解决及怎样写好。Application 提供同一作品、会话、当前委托和运行接续中真实可用的稿件、位置与范围，记住确认方式并核对版本。首次交稿以这一份独立成果为单位。同名、尚未采用、上一次调用名、字数、改动比例或自检有 `issue` 都不能单独证明它有整写资格。

| 实际对象 | 主创这次做什么 | 作者最终收到什么 |
|---|---|---|
| 17 新章，含开篇、跳写、插写和沿预留位置拟建 | 只重写已定位置的本次新正文，卷章位置、原结构依赖、题名不重选 | 原位置的一份新章稿，不再新建第二个位置 |
| 17 填已有空章 | 只重写本次填入的章正文，沿用原章名和原空章身份 | 一份填空章稿，不替换已有正式正文 |
| 17 只填已有章的一个空场 | 读全本章，单独重写本次填入的这一场。应用把它放回原位供整章复核 | 只交该场。原来有多少正文场都不要求主创重写其他场 |
| 作者明确要的独立备选 | 仅当前已经绑定的那一份首次新写内容。若只是沿旧稿另改一版，仍核旧稿权限 | 各稿单独检查、分别交付，保留原备选和手改。不得借自修多交一稿 |
| 已有正式章、已交未采用稿、作者手改稿、只准续写或局改的部分、分段预览 | 不以本节打开整写。已有明确整体重写委托按第 17 节的原条件处理 | 前一份作者可见交付保留。正式改变须另有作者决定 |

<a id="new-rewrite-17"></a>

### 19.2 17 独立起稿 · `write_new_prose`

**普通起稿四段全文。** 只替换最后一段。无需让主创在写第一稿时就研究自修资格。前三段、位置和材料说明沿[第 14 节](#new-prose-words)。四行依次为能力用途、使用条件、操作方法及结果解释。实际位置提示仍置于第三行之后。

```text
为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。
开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。
先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。
“已准备”还没交稿。审读完整章稿并提交自检。需改就沿这份稿修订，不要重新起稿。符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。
```

**来源不同，接受交付请求后的交接相同。** 以下短文使用原分支，按本次成立的情况选一种发送。

| 适用情况 | 首行原文 | 后接的结果原文 |
|---|---|---|
| 只可原样转交内部新稿 | 本次只可原样交出已列出的内部新稿。选准稿件，沿用原位置、题名和正文，不重传正文。要改内容就沿稿修改。 | 同上普通起稿第四段 |
| 只可补正尚未办成的交稿请求 | 本次只补正未办成的原调用。选失败回执给出的引用，只补列出的字段，不换位置、不改内容、不重传正文。 | “已准备”还没交稿。按提示自检，需改就沿本稿修，不要重新起稿。符合要求后应用接着交稿。收到实际交付结果才说已交稿。交稿不等于入书。结果不明先查记录。 |
| 只可原样转交或补正，需要按真实结果区分内部试写 | 原样交出内部新稿选 draft_ref。补正失败的原调用选 correction_of。只用一种，不换稿、不重传正文。 | 按回执区分内部试写和待交稿。待交稿按提示自检，需改就沿本稿修，不要重新起稿。符合要求后应用接着交稿。收到实际交付结果才说已交稿。交稿不等于入书。结果不明先查记录。 |
| 只作内部试写 | 保留当前可用的起稿或补正说明 | 内部试写只供本次工作使用，未交稿、未发题、未入书。结果不明先查记录。 |

仅补正用途且用途可选时也用上表区分试写与待交的结果句。新写、试稿转交及补正同时可用时沿[原互斥提示](#new-prose-words)。试写成功本身不赋予交前自修资格。若作者明确指定“这份稿一字不改，原样给我”，遵守该限制。技术上用 `draft_ref` 省去传输，不能擅自解释为作者准许重写或禁止任何纠错。

**17 的字段不变。** 沿[原字段逐项说明](#new-prose-choices)。新写按需给位置、题名及工作设计，给作者看的请求仍须明确 `purpose=deliver` 和 `request_confirmation`，仅 `true` 时给 `after_answer`。若已有合格内部新稿并原样请求交付，沿 `draft_ref`。补正只按失败回执给 `correction_of` 和许可补项。已成功准备同一稿后，不再提供能把它重新起草、转交或补正的 17 分支。另一独立委托仍按其真实资格提供。

<a id="new-rewrite-18c"></a>

### 19.3 18C 整体重写 · `rewrite_prose`

**三种情形只发适合当前对象的一种说明。** 已有稿普通重写沿[§17.2](#rewrite-handoff-words)。作者原本委托整体重写、交前需要再次整体修正，沿[§17.3](#L7495-L7511)。本次独立新写的首次交稿沿本节。后两者都只更新唯一有效的待交版。不能同时给同一稿“作者必须先要求重写”和“可自主修正新稿”两条相冲突的条件，也不让模型通过填一个类型来自选权限。

**17 新稿自修专用四段全文。** 依次为能力用途、使用条件、操作方法、参数及结果解释。第三行之后按下节插入范围和必要提示。只有当前真实提供时才提及其他可执行操作。

```text
为完成原委托，整体重写你这次新写、尚未交给作者的内容。仍是同一份稿。
读全当前待交章稿后，只有自检发现的问题靠局部修改无法解决时才用。改几处就能解决时用局部修订，只缺结尾时用末尾续写。
按作者最新要求重写。接住前文，写准人物此刻所知，保住已经改对的内容、指定原句和有意的留白。不要擅自改变方向。
只提交本次范围内的完整新正文和新增取材。原交付选择已保留。更新后从头审读新版整章，重新自检并逐处核对原问题。不重复请求交稿。
```

若本次没有其他修订操作可提示，第二段仅保留第一句。只提供一种较小改法时，分别用“改几处就能解决时用局部修订。”或“只缺结尾时用末尾续写。”作为第二句。整体重写不能因局改工具暂不可用、一次参数失败或可选项较少而自动成立。

**参数全文。** 仅下列两个顶层字段，均必填。两种 `body` 描述选一种，两种 `used_materials` 描述选一种。无其他参数。位置、卷章场名、工作设计、原依据、是否确认及答后安排随原请求重新核实。

| 字段及条件 | 发送原文 |
|---|---|
| `body` 新章、空章或同范围备选，非空字符串 | 填写这次新写范围的完整修订正文，保留指定原句和所需换行。不填题名、修改清单、自检结果或说明。 |
| `body` 填空场，非空字符串 | 只填第〈序号〉场重写后的完整正文。不要抄写前后场、场名或场间分隔。 |
| `used_materials` 有材料，按实际短引用列出，去重 | 原稿仍有效的依据已保留。只选本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）〈材料〉 |
| `used_materials` 没有可新增材料，只接受空数组 | 原稿仍有效的依据已保留。本次没有可新增的材料，填 []。 |

沿用原稿仍有效的取材，新增取材与自检依据各有用途。新查到的原件确实改变写法才选其可用材料引用。旧材料被撤回或换版，先定位受影响的要求或内容，不能自动沿用过期依据，也不能静默去掉必要依据。应用准确绑定了范围时，主创不选作品、会话、稿件、章节、场或版本。不报轮次、是否属于新稿、为何不能局改、检查号或授权结论。

17 一次提交一份新正文，空场只对应一处新写范围。即便合并版包含多个已有场，当前可写的也只有这一份 `body`。不发 `scene_replacements`、`target`、`target_ref`、题名、`working_design_ref`、`purpose`、`request_confirmation`、`after_answer`、`draft_ref`、`correction_of` 或自检 `refs`。原委托确需改拟题时沿合格的 18B，不能顺便改既有章名。

<a id="new-rewrite-supply"></a>

### 19.4 动态可选项与使用时机

**实际追加原文。** 以当次数据替换〈…〉。应用给一个可辨认的版本称呼和唯一范围，供主创核对，不让主创把这些值填回去。已在当次上下文中展示的长引文只指明所在处，不重复展开。

| 条件 | 发送原文 |
|---|---|
| 唯一已核版本 | 本次已选定（数据）〈稿件及版本〉 |
| 新章 | 只重写这份新章正文，沿用原位置和拟用题名。 |
| 首填已有空章 | 只重写本次填入空章的正文，沿用已有章名。 |
| 首填章内某个空场 | 只重写本次填入第〈序号〉场的正文。其他场只供对照，不抄入、不改动。 |
| 当前稿是独立备选 | 只改这份备选稿，不与另一稿合并。 |
| 有必须照录的句段且已核实保护办法 | 原样保留以下内容及其中的换行（数据）〈保留内容〉 |
| 确有必要提示原确认方式 | 已保留随稿确认要求，交付前不另发题。 |
| 已完成一轮并复核，尚有第二轮资格 | 已自主修订一轮。这是最后一次机会。只有仍有明确遗漏或新问题且能改准时才用。 |

**决定是否提供的事实由 Application 核实。** 当前还在完成这一份独立新写委托，已真实请求交稿，能恢复原请求和最新未交版本，原写作位置与授权仍有效。整章合并结果已经进入同一主创的实际后继请求，已收到对应自检中需要改正的问题，仍允许自主修订。只发起内部试写、已交未采用、原件不明、问题只待查证或待作者决定、当前明确只许局部操作、作者要求停笔或按原样交出时，不开放本分支。几份稿可同时存在，应用要能区分本次正在检查哪一份。所指不清不猜最新稿。作者新输入到达先核影响，无关补充不重置进度。

**决定是否使用的文学判断由主创完成。** `issue + revise` 说明有明确问题，无法证明必须整体重写。应用只按真实作用域、依据和操作资格给选择，不用问题数量、字数、视角关键词或一个额外声明字段去推断创作意图。主创发现结尾只少一个动作可沿 18A，个别句子越过人物所知沿 18B，叙事从头到尾依赖错误视角才考虑 18C。无需故意试一次局改。只有改变作者保留的方向才能解决时，用已有取舍，确实未定才通过 23A 与作者讨论。

**版本和保留内容。** 当前版本可能已经由 18A 或 18B 修正。可改范围沿用 17 的原委托，动笔以最新读全的有效待交版为准。保留先前改对的内容。不能从“最后一次工具是 18B”或“将来拟新建”推导资格。指定原句有实际原件和明确位置时按[原句保护要求](#rewrite-handoff-limits)核文字、换行及范围。不能准确保护时不提供该整体操作。不给错误版本套用同号位置，不扫描整本寻找同名稿兜底。

**改后处理。** 原委托的初稿不计自主修订。按[实际改变计轮](2026-12-29-pre-delivery-self-review.md#revision-budget)，同一稿各工具共用上限，第二轮按需。新章、原空章和只填一场都从头读新版完整章稿，按[覆盖与复用](2026-12-29-pre-delivery-self-review.md#coverage-reuse)重新核全章 E01–E37，旧问题逐处复核。原稿的外部依据仍有效可用，不能沿用旧稿的整章结论代签新稿。第二轮后仍要审读，按[到限处置](2026-12-29-pre-delivery-self-review.md#after-limit)办理，不再给第三轮。

<a id="new-rewrite-replies"></a>

### 19.5 主创收到的结果反馈原文

下列是按实际事实选用的完整句子。17、18C 和自检各有自己的原生回执，依次闭合。条件变化只在主创仍有工作时随原应用上下文提供。没有调用就不造回执。实际交付不回填此前的准备结果。

**一、17 的本次结果与后续指引。** 沿[§14.3](#new-prose-receipts)。补正、试稿来源、是否随稿确认只在对应事实成立时说明。准备阶段不预言需要整体重写。

| 情形 | 原文 |
|---|---|
| 初次准备 | 〈位置〉已准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。 |
| 空场替换上行审读句 | 请连同本章其他原文审读并提交自检，仍只交所选空场的内容。 |
| 已保留随稿确认 | 已保留随稿确认要求，当前未发题。 |
| 同一稿又请求起稿 | 〈位置〉已经准备，尚未交稿。请沿原待交版继续，不要重复起稿。 |
| 确有缺页且可补读 | 〈版本〉还缺〈实际范围〉。沿〈本次实际读法〉补齐这一版，不能拿旧稿代替。 |
| 有一处已知问题，仅局部可改 | 〈问题所在〉仍需修正。只改允许的部分，保留其他内容。 |
| 已具备新稿整份自修资格，且需要指明本次所指 | 仍在处理〈版本〉。沿这份稿修正已经发现的问题，不另起一稿。 |

**二、18C 更新成功。** 只对实际发生的变化返回 `tool=rewrite_prose`、`status=prepared` 及这一次的实际范围。按章或场选一句，补上审读要求。原确认方式、剩余机会只在需要时提醒。

| 情形 | 原文 |
|---|---|
| 新章 | 〈位置〉的待交新稿已更新，仍拟在原位置新建本章。尚未交稿，未入书。 |
| 空章 | 〈位置〉的待交正文已更新，仍只填原空章。尚未交稿，正式章未改。 |
| 空场 | 〈位置〉的待交正文已更新，只改了本次新写的第〈序号〉场。其他场未动，尚未交稿，正式章未改。 |
| 新章或空章复核 | 请从头审读新版完整章稿，重新自检并复核原问题。原交付选择已保留，不要重交。 |
| 空场复核 | 请连同本章其他原文从头审读新版整章，重新自检并核对衔接。原交付选择已保留，不要重交。 |
| 有原确认要求 | 随稿确认尚未发出。 |
| 已用完两轮 | 两轮自主修订已用完。仍要完成最后复核，不再自行改写。 |

**三、未提供、未更新与恢复。** 只在能核实确实未办成时说“未更新”。查回已完成结果时按事实恢复。技术错误的具体原因和字段沿原工具给，模型不抄内部标识。

| 情形 | 原文 |
|---|---|
| 仅试写 | 这份稿目前只作内部试写，尚未请求交付。 |
| 所指不唯一 | 当前还不能确定要修哪一稿。请核对本次委托和稿件版本，不按最近一稿推定。 |
| 已交付 | 〈版本〉已经交给作者。要再改，按作者现在的要求沿那一版办理。 |
| 委托、底本或位置改变 | 〈变化〉。原待交版暂不继续，请核实当前委托和底稿。 |
| 授权不足 | 这次只允许〈实际范围〉。不能整份重写或另起新稿。 |
| 已核对到保护内容缺失或改变 | 未更新。〈位置〉须保留的原文或换行有变化，请对照指定原件。 |
| 不能核准原句保护 | 还不能准确核实〈保留处〉。请先核对原件，不能借重写改动作者指定的文字。 |
| 误传目标、标题、交付或其他字段 | 未更新。请去掉〈多传字段〉。只交 body 和 used_materials，原位置与交付要求已保留。 |
| 漏填正文 | 未更新。body 请填写〈本次允许范围〉的完整新正文，不填修改清单。 |
| 材料失效 | 〈材料和实际原因〉。请核对目前仍有效的依据。不要删去真实取材来通过检查。 |
| 与待交稿完全相同 | 本次正文未变，没有生成新版，也没有增加修订轮次。请核对原问题是否仍在。 |
| 重复提交，已核实同次更新 | 这次修改已保存。沿现有待交版复核，不要再提交正文。 |
| 更新或交付结果未知 | 〈本次修改或交付〉结果待核。先查原记录，不要重复提交。 |
| 最后复核仍违反要求且无合格版本 | 已停止自主改写，尚未交稿。请说明已完成的部分和仍未解决的问题，不擅自换稿。 |

**四、真正交付以后。** 沿[17 原交付反馈](#L4009-L4020)，用最初核准的实际落点和最后核准的题文。作者只读最终稿。稿件的真实来源仍能追到首次起稿及后续改动，不能把自修改成正式章替换、给作者同时发布两稿或用检查回执冒充交付。

| 实际事实 | 原文 |
|---|---|
| 只给作者看 | 〈位置〉已交稿，作者可读。未发确认题，未入书。 |
| 随稿确认已登记并实际等待 | 〈位置〉已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。 |
| 交付已成，仅缺题 | 〈位置〉已交稿，确认题未建立。未入书。〈原因〉仍需确认时沿这份原件发题，不要重交。 |
| 确认状态未明 | 〈位置〉已交稿，确认状态待核。未入书。先回查原题和处置结果，不要重交或重复发题。 |

已登记但等待未核准、同笔回滚和中断恢复按[真实交付回执](#new-prose-receipts)与[同版恢复](2026-12-29-pre-delivery-self-review.md#handoff-proof)处理。交出去的是核过的版本，作者阅读、正式确认、最终入书各以真实结果为准。

<a id="new-rewrite-cases"></a>

### 19.6 三组完整声明、实参、原文和回执

以下是拟发的 Chat 形式工具声明。每例独立，分别展示 17 和 18C 实际可选的一项。仅展示这两项的输入和回执，自检按[独立工具](2026-12-29-pre-delivery-self-review.md#review-instructions)另行提交，省略其调用内容。假设原文已实际进入相应后继请求，主创提交判断，应用核过来源与资格。短章只为看清范围，示例中的错误和答案均不发给主创。正文块末尾的代码块换行不计入正文。

<a id="new-rewrite-case-1"></a>

#### 19.6.1 新章只供阅读

作者说“接第五章写《最后一班船》，让弟弟用第一人称讲。姐姐留在码头，为什么留下先别揭晓。写好给我看。”本例已核定位置和题名。

**17 本次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第一卷《渡口》拟建第六章，题名已定\",\"chapter_title\":\"最后一班船\"}\n“已准备”还没交稿。审读完整章稿并提交自检。需改就沿这份稿修订，不要重新起稿。符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M1"
            ]
          },
          "uniqueItems": true,
          "description": "只选本稿实际用到的材料短引用，包括影响写法的取舍和留白。仅定位或只读未用的不选。没有用到才填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末，姐姐买了两张票\"}]"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可填 deliver，请求交给作者。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "本次只可填 false，不传 after_answer。"
        }
      },
      "required": [
        "body",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**首次请求交付的实参**

```json
{
  "body": "我攥着姐姐买来的两张票踏上跳板时，姐姐已经决定留下。她怕我回头看见追来的债主，就伸手替我掸了掸后背。她想，只要我上了船，剩下的债她一个人慢慢还。",
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**17 唯一原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已准备，尚未交稿。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O51",
  "budget_after": null
}
```

本例交前审读的正文与上面 17 实参的正文一致，由应用在成稿后的请求实际供给。

这一稿靠姐姐的隐秘决定推动全篇，弟弟没有看到债主，也不知道她的计划。改一句代词无法保住悬念。以下假设同一主创已实际读全这一版，先交回有本稿和作者要求为依据的自检判断，应用已收。新版继续用前章两张票，让弟弟给姐姐留座，不解释姐姐留下的原因。

**18C 本次声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "为完成原委托，整体重写你这次新写、尚未交给作者的内容。仍是同一份稿。\n读全当前待交章稿后，只有自检发现的问题靠局部修改无法解决时才用。改几处就能解决时用局部修订，只缺结尾时用末尾续写。\n按作者最新要求重写。接住前文，写准人物此刻所知，保住已经改对的内容、指定原句和有意的留白。不要擅自改变方向。\n本次已选定（数据）{\"label\":\"第六章《最后一班船》待交初稿\"}\n只重写这份新章正文，沿用原位置和拟用题名。\n只提交本次范围内的完整新正文和新增取材。原交付选择已保留。更新后从头审读新版整章，重新自检并逐处核对原问题。不重复请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "填写这次新写范围的完整修订正文，保留指定原句和所需换行。不填题名、修改清单、自检结果或说明。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "原稿仍有效的依据已保留。本次没有可新增的材料，填 []。"
        }
      },
      "required": [
        "body",
        "used_materials"
      ],
      "additionalProperties": false
    }
  }
}
```

**主创只提交这两个字段**

```json
{
  "body": "我把两张票一齐递过去。船家撕了一张，把另一张塞回我手里。\n“后头还有一个。”我说。\n他探头看了看。我也跟着回头。\n跳板已经抽了。姐姐站在缆桩旁，冲我掸了掸自己的左肩。我伸手一摸，肩上果然沾着一小块稻壳。\n船家问那张票退不退。我把它展平，压在了身旁的空座上。",
  "used_materials": []
}
```

**18C 唯一原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "scope": "拟建新章",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》的待交新稿已更新，仍拟在原位置新建本章。尚未交稿，未入书。请从头审读新版完整章稿，重新自检并复核原问题。原交付选择已保留，不要重交。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O52",
  "budget_after": null
}
```

**应用给同一主创重新审读的完整新版**

```text
我把两张票一齐递过去。船家撕了一张，把另一张塞回我手里。
“后头还有一个。”我说。
他探头看了看。我也跟着回头。
跳板已经抽了。姐姐站在缆桩旁，冲我掸了掸自己的左肩。我伸手一摸，肩上果然沾着一小块稻壳。
船家问那张票退不退。我把它展平，压在了身旁的空座上。
```

**实际复核通过且已提交交付后的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D51",
  "position": "第一卷《渡口》拟建第六章《最后一班船》",
  "scope": "拟建新章",
  "production_write_performed": false,
  "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="new-rewrite-case-2"></a>

#### 19.6.2 填空章，保留确认选择和指定原句

作者说“把《回声》这一空章写出来，用守夜人的视角。留下“门外又响了一声。”这句话，别写明是谁。交稿时让我决定是否采用，选完还要接着商量下一章。”本例已核定位置和题名。

**17 本次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第二卷已有第八章，已核实为空\",\"chapter_title\":\"回声\"}\n只填所选空章或空场，沿用原名，保留其他正文。\n“已准备”还没交稿。审读完整章稿并提交自检。需改就沿这份稿修订，不要重新起稿。符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "本次没有可选材料。独立创作填 []。要依据已有内容写时，先取得可用原件。"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可填 deliver，请求交给作者。"
        },
        "request_confirmation": {
          "type": "boolean",
          "description": "只给作者看、比较或继续改，填 false，不传 after_answer。确需作者在交稿时决定是否入书，填 true 并给出 after_answer。不要另发同一确认题。"
        },
        "after_answer": {
          "type": "string",
          "enum": [
            "continue",
            "finish"
          ],
          "description": "答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"
        }
      },
      "required": [
        "body",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "request_confirmation": {
              "enum": [
                false
              ]
            }
          },
          "not": {
            "required": [
              "after_answer"
            ]
          }
        },
        {
          "properties": {
            "request_confirmation": {
              "enum": [
                true
              ]
            }
          },
          "required": [
            "after_answer"
          ]
        }
      ]
    }
  }
}
```

**首次请求交付的实参**

```json
{
  "body": "门外又响了一声。\n阿林躲在檐下，正用左手拧干外套。他想再敲一次，又怕守夜人认出那枚铜戒指的声音。他拔下戒指，塞进了口袋。",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**17 唯一原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第二卷已有第八章《回声》",
      "production_write_performed": false,
      "summary": "第二卷已有第八章《回声》已准备，尚未交稿。已保留随稿确认要求，当前未发题。请审读这版完整章稿并提交自检，不要重复交稿。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O61",
  "budget_after": null
}
```

本例交前审读的正文与上面 17 实参的正文一致，由应用在成稿后的请求实际供给。

起稿时的已定空章和作者原话由应用提供，未另选材料。整个叙述跟着门外人走，还直接报了姓名。自检时补查到门环和换班两条材料。新版实际用到门环，只选 M3。原句及换行有准确依据可核。原请求要求随稿确认，选答后继续，不在准备阶段发题。

**18C 本次声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "为完成原委托，整体重写你这次新写、尚未交给作者的内容。仍是同一份稿。\n读全当前待交章稿后，只有自检发现的问题靠局部修改无法解决时才用。改几处就能解决时用局部修订，只缺结尾时用末尾续写。\n按作者最新要求重写。接住前文，写准人物此刻所知，保住已经改对的内容、指定原句和有意的留白。不要擅自改变方向。\n本次已选定（数据）{\"label\":\"第八章《回声》首填空章待交初稿\"}\n只重写本次填入空章的正文，沿用已有章名。\n原样保留以下内容及其中的换行（数据）{\"text\":\"门外又响了一声。\"}\n已保留随稿确认要求，交付前不另发题。\n只提交本次范围内的完整新正文和新增取材。原交付选择已保留。更新后从头审读新版整章，重新自检并逐处核对原问题。不重复请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "填写这次新写范围的完整修订正文，保留指定原句和所需换行。不填题名、修改清单、自检结果或说明。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M3",
              "M4"
            ]
          },
          "uniqueItems": true,
          "description": "原稿仍有效的依据已保留。只选本次新增且实际用到的材料，没有新增填 []。本次可选材料（数据）[{\"ref\":\"M3\",\"label\":\"第七章，旧门环七天前已换下，放在值房桌上\"},{\"ref\":\"M4\",\"label\":\"相邻章节，换班后才开东门\"}]"
        }
      },
      "required": [
        "body",
        "used_materials"
      ],
      "additionalProperties": false
    }
  }
}
```

**主创只提交这两个字段**

```json
{
  "body": "门外又响了一声。\n守夜人吹熄了灯，把搁在门槛上的脚收回来。七天前换下的旧门环还在桌上，他用指节碰了碰，细细的一声，像刚才那样。\n门缝里慢慢洇进一线水。他弯下腰，没敢把眼睛凑过去。",
  "used_materials": [
    "M3"
  ]
}
```

**18C 唯一原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第二卷已有第八章《回声》",
      "scope": "填已有空章",
      "production_write_performed": false,
      "summary": "第二卷已有第八章《回声》的待交正文已更新，仍只填原空章。尚未交稿，正式章未改。随稿确认尚未发出。请从头审读新版完整章稿，重新自检并复核原问题。原交付选择已保留，不要重交。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O62",
  "budget_after": null
}
```

**应用给同一主创重新审读的完整新版**

```text
门外又响了一声。
守夜人吹熄了灯，把搁在门槛上的脚收回来。七天前换下的旧门环还在桌上，他用指节碰了碰，细细的一声，像刚才那样。
门缝里慢慢洇进一线水。他弯下腰，没敢把眼睛凑过去。
```

**实际复核通过且已提交交付后的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D61",
  "position": "第二卷已有第八章《回声》",
  "scope": "填已有空章",
  "production_write_performed": false,
  "confirmation": "registered",
  "question_ref": "Q61",
  "wait": "awaiting_author",
  "after_answer": "continue",
  "summary": "第二卷已有第八章《回声》已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
}
```

<a id="new-rewrite-case-3"></a>

#### 19.6.3 只填第二场，先局改再用第二轮

作者说“只写空着的第二场。我在门外，只能靠听，先别说谁签了字。前后两场保留。”本例已核定位置和题名。

**17 本次声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要独立备选时用。接写、修改或重写作者指定的稿件，沿那一版处理。修订受阻不要另起一稿。只讨论就直接回答。\n先核对作者委托和位置。取材不改变写作位置。接住前文的后果，照看人物此刻的处境和全书走向，尊重作者改向和留白。缺关键依据再查，无须先列大纲、做章设计或建目录。\n已选位置，直接沿用，不传 target（数据）{\"position\":\"第一卷第七章《靠岸》第二场，已核实为空\",\"chapter_title\":\"靠岸\"}\n只填所选空章或空场，沿用原名，保留其他正文。\n“已准备”还没交稿。审读完整章稿并提交自检。需改就沿这份稿修订，不要重新起稿。符合要求后应用接着交稿，不用重交。收到实际交付结果才说已交稿，不在对话里重抄正文。交稿和发题都不等于入书。结果不明先查记录。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单、自检结果或稿外解释。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "本次没有可选材料。独立创作填 []。要依据已有内容写时，先取得可用原件。"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可填 deliver，请求交给作者。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "本次只可填 false，不传 after_answer。"
        }
      },
      "required": [
        "body",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**首次请求交付的实参**

```json
{
  "body": "姐姐在仓里把认罪书推到灯下。她认得纸上的字，迟迟不肯签。对面的人推过一支笔，笔杆碰翻了一只茶杯。",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**17 唯一原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "write_new_prose",
      "status": "prepared",
      "position": "第一卷第七章《靠岸》第二场",
      "production_write_performed": false,
      "summary": "第一卷第七章《靠岸》第二场已准备，尚未交稿。请连同本章其他原文审读并提交自检，仍只交所选空场的内容。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O71",
  "budget_after": null
}
```

**应用供给首次审读的整章**

```text
我把耳朵贴在仓门上。

姐姐在仓里把认罪书推到灯下。她认得纸上的字，迟迟不肯签。对面的人推过一支笔，笔杆碰翻了一只茶杯。

后来我每逢听见瓷碗磕碰，总会想起那扇门。
```

前一轮 18B 只修正了器物，复核时才发现整场都写出了门外的叙述人看不到的事。这个例子验证首轮遗漏时的接续，首次检查已经看见的问题应尽量一起解决。保留改对的瓷碗。其他两场原文由应用放回原位。以下以两次 LF 作为本例实际场间分隔，主创不提交分隔。

**第一轮局改后进入复核的最新整章**

```text
我把耳朵贴在仓门上。

姐姐在仓里把认罪书推到灯下。她认得纸上的字，迟迟不肯签。对面的人推过一支笔，笔杆碰翻了一只粗瓷碗。

后来我每逢听见瓷碗磕碰，总会想起那扇门。
```

**18C 本次声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "为完成原委托，整体重写你这次新写、尚未交给作者的内容。仍是同一份稿。\n读全当前待交章稿后，只有自检发现的问题靠局部修改无法解决时才用。改几处就能解决时用局部修订，只缺结尾时用末尾续写。\n按作者最新要求重写。接住前文，写准人物此刻所知，保住已经改对的内容、指定原句和有意的留白。不要擅自改变方向。\n本次已选定（数据）{\"label\":\"第七章《靠岸》第二场待交修订版\"}\n只重写本次填入第二场的正文。其他场只供对照，不抄入、不改动。\n已自主修订一轮。这是最后一次机会。只有仍有明确遗漏或新问题且能改准时才用。\n只提交本次范围内的完整新正文和新增取材。原交付选择已保留。更新后从头审读新版整章，重新自检并逐处核对原问题。不重复请求交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "只填第二场重写后的完整正文。不要抄写前后场、场名或场间分隔。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "原稿仍有效的依据已保留。本次没有可新增的材料，填 []。"
        }
      },
      "required": [
        "body",
        "used_materials"
      ],
      "additionalProperties": false
    }
  }
}
```

**主创只提交这两个字段**

```json
{
  "body": "门里有人把纸抖开了。我把呼吸憋住，等着听笔尖刮过纸面。\n先是瓷碗一响，紧接着，有人把门闩往下按了按。我赶紧离开那块木板。\n等我再贴上去，纸已经在撕了。",
  "used_materials": []
}
```

**18C 唯一原生回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "rewrite_prose",
      "status": "prepared",
      "position": "第一卷第七章《靠岸》第二场",
      "scope": "只填原有空场",
      "production_write_performed": false,
      "summary": "第一卷第七章《靠岸》的待交正文已更新，只改了本次新写的第二场。其他场未动，尚未交稿，正式章未改。请连同本章其他原文从头审读新版整章，重新自检并核对衔接。原交付选择已保留，不要重交。两轮自主修订已用完。仍要完成最后复核，不再自行改写。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O72",
  "budget_after": null
}
```

**应用给同一主创重新审读的完整新版**

```text
我把耳朵贴在仓门上。

门里有人把纸抖开了。我把呼吸憋住，等着听笔尖刮过纸面。
先是瓷碗一响，紧接着，有人把门闩往下按了按。我赶紧离开那块木板。
等我再贴上去，纸已经在撕了。

后来我每逢听见瓷碗磕碰，总会想起那扇门。
```

**实际复核通过且已提交交付后的应用事实**

```json
{
  "artifact_type": "prose_fragment",
  "status": "delivered",
  "artifact_ref": "D71",
  "position": "第一卷第七章《靠岸》第二场",
  "scope": "只填原有空场",
  "production_write_performed": false,
  "summary": "第一卷第七章《靠岸》第二场已交稿，作者可读。未发确认题，未入书。"
}
```

<a id="new-rewrite-proof"></a>

### 19.7 实施与验证边界

**跨工具核对。** 先对照第一个示例，若只有一句“我知道姐姐为什么留下”越过视角，局改即可。若全文依赖她的隐秘动机，局部修正无法成立，主创可以在原范围内整体自修。另以一章有意隐去去向的原稿对照，不为追求明确答案强改悬念。以[第 62 章历史误交](2026-12-29-pre-delivery-self-review.md#handoff-observations)为反例，作者要沿旧稿修改却错误另起新稿，不能因后来有了新建动作、参数补正或读全错误稿而取得本分支资格。要保住作者真正指定的原件。

**本次静态核查。** 在 `e24314b7` 及当前文档上回读三组示例中的六份声明。现役 `NovelCommon.Contracts.ToolArgumentSchema` 和已有 Ajv 对照 248 组输入，15 组合规、233 组应拒绝，均符合预期。逐例核对 17 与 18C 的准备回执、位置和最终交付选择。用 [ProseText.join](../../../apps/novel_domain/lib/novel_domain/prose_text.ex#L26-L30) 按场拼合第三例，初次起稿、只改器物、重写第二场后的三份实际整章与示例逐字节一致。相同正文、漏掉受保护原句或越过叙述视角等情况不靠参数形状判定。实际授权、动态供给、主创判断、同版交付和正式作品仍待产品验证。

**真实承接。** [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#new-prose-rewrite) 沿该稿原调用和实际待交内容接续，[B56](../../../tasks/slices/B56-quality-maintenance-gates.md#review-return-choice) 核问题、轮次和最终整章复核。随 B71、B42、B92 核实际供给、主创选择、原对话和共享阅读、后继版本及作者是否还要重复纠正。2026-12-30 作者确认两项工具的交接说明、首次新稿整体自修专用指令、动态选项、最小输入与结果反馈整体定稿。尚未切换生产入口或完成真实验收。

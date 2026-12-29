# 第七组交付与正式作品维护工具的能力边界

> 2026-12-28 作者确认第七组方案 C。第六组已按[十项分工及逐项指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#author-collaboration-scope)定稿。第七组以[原分组](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1252-L1258)为起点，已确认[五项分工](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-tool-scope)。[25A 查找交付稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries)及[声明与回执](#search-delivery-examples)已整体定稿。[25B 查阅指定稿件](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery)及[声明与回执](#read-delivery-examples)已整体定稿。[26 原样登记作者内容](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content)及[声明与回执](#verbatim-examples)按方案 C 整体定稿。[27A 正式采用指定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery)及[声明与回执](#accept-delivery-examples)按方案 C 整体定稿。[27B 舍弃指定未采用稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery)及[声明与回执](#discard-delivery-examples)按方案 C 整体定稿，运行时未切换。任务归 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-tool-review)。

<a id="delivery-scenarios"></a>

## 1. 先看作者希望保住什么

一本长篇往往同时有正式正文、尚在试写的分支、作者自己的手改和已改变的方向。[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)要求主创既知道作者想往哪走，也能说清已经写进了什么。过几周再回来，作者说“用我上次改过的那版，结尾留着”，应用应帮助主创找准稿件、认清取舍，并让下一章接上实际生效的那一版。不能只消除写入错误，却让主创把另一稿情节当作前情。

| 作者委托 | 主创应该做什么 | 应用需要保住什么 |
|---|---|---|
| “写两个结尾，先给我看看。” | 用相应创作工具交付两份，必要时主动说清对人物弧光、读者预期及后文的影响 | 原稿分别可读。内部试写不变成交付，未要求选择时不发题、不自动写入 |
| “我记得有一版父亲把信烧了，后来还留着吗？” | 有明确引用直接读，只有线索时查同书交付。要核对正式情节再查正式正文 | 识别同名稿、分支、原交付与当前正式值。不以没搜到断言没有写过 |
| “沿第三稿改，补回第二稿里那两句，别丢掉我改的结尾。” | 明确第三稿及其指定手改是底稿，第二稿只是参考。读准两处后沿 18B 修改，核对新交付 | 保护未改范围、真实来路和未发送编辑。若要原样恢复，两处须与实际参考文字对得上，不把第二稿误当作者本次发言 |
| “把我的这段题记一字不动放在章首。” | 明确原文来源和位置，按已有合法正文范围提出原文稿。若同时明确授权入书，再核正式授权 | 应用原样取字，保留段落、空行和重复句的真实位置。约定未包含的部分不参与修改 |
| “这个人表面冷淡，其实怕欠情，帮我补一下小传。” | 读人物与有效取舍，用 10B 组织人物稿，区分作者明确设定和主创发挥 | 普通创作允许提炼。不得把主创补充的文字冒充作者原话，或据此前置同意直接入档 |
| “我选第二稿入书，第一稿先留着。另一个单独提的规则不要了。” | 核对真实所指，分别办理第二稿的采用和规则稿的舍弃。第一稿无动作 | 采用、保留、舍弃互不代替。规则稿舍弃不删除已有规则，已办结果可查 |
| “上一章断线了，刚才有没有写进去？” | 先查原操作与原件回执，必要时核正式正文，再决定如何接续 | 区分没有交稿、已交未决定、已实际采用、结果仍未核实。不能为了探明结果再写一次 |
| “上卷那段改回原来的，但我上周加的几句要留着。” | 核当前正式版本、指定历史原件和手改，给出最小修订。原件不足先说明缺哪版，不猜写 | 历史版本可作对照。保留所指定的新内容，不能靠重播旧采用决定覆盖现行作品 |

## 2. 已有设计已经确定的事

- [创作价值及语义协作](../00-vision-and-engineering-roadmap.md#L178-L195)约定，普通设定和文学表达由主创按意图组织。只有明确要求原样保留的内容和未授权修改的范围等有独立保真义务。
- [原 25、26、27](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1252-L1258)分别承接交付回查、指定作者原文提案和实际稿件决定。[四项原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)要求 Application 统一供给工具，按创作目的与结果分责，减少抄录，绑定内部真实身份及权限。
- [统一交付](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)区分内部稿、已交稿、作者决定及真实作品效果。沿各领域原工具交付，正式确认用[随稿机制或 23B](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation)。不恢复全书待采纳库存、独立采纳卡或另外一次发布。无关变动和文学疑点不自动否决合格提交。
- [授权和问答](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L236-L258)约定，一项不可分决定按原业务效果一起生效，独立决定逐项核验和提交。同一句明确授权可支撑多项，已办部分只回查。题内操作由应用办理，自由答复限原题提供的实际效果。普通讨论不能升级为写入。[原文同句授权例外](../contracts/VS-04-adoption-boundary-contract-pack.md#L117)只适用于从作者原文确实取出的指定内容和明确写入要求。
- [16 号定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary)要求按指定稿回查来路和历史取材，区分原稿沿用、本次新选、实际改动和最终采用。未立项独立双向追查。[17–19](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#prose-tool-scope)已承接沿稿修改、内部结果复用、正式章修订和独立目录提案，原地补正仍归原工具。
- [作者直接管理](../contracts/VS-04-adoption-boundary-contract-pack.md#L25-L39)与模型代办分开。作者在工作台亲自保存已开放的明确改动，不需要模型先生成替代内容或批准。已入档内容再改，按当前正式对象和版本处理。正式删稿、整章清空、结构脱挂和历史回滚不能从“舍弃这份稿”推导出来。

<a id="delivery-implementation"></a>

## 3. 当前实现与实发证据

核对当前工作树基线 `e24314b7`，状态来源为生产源码、原任务的历史记录及同书现存模型请求。没有重新启动应用，也未读写作品数据库。

| 当前生产入口 | 已经具备的能力 | 仍须区分的边界 |
|---|---|---|
| [`read_delivery/v2`](../../../apps/novel_application/lib/novel_application/prose_input.ex#L729-L774) | [同一个入口](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L677-L767)支持用 query 在本书历史交付中检索、按 candidate_ref 读原件及按合法 draft_ref 读内部正文试稿。检索、原件和内部稿是互斥形状 | 实发仍使用 offset，部分版本需指定 candidate_base_hash。检索回执的 matches 负责定位，不能当作已读。没有单独的 25A，也没有已切换的统一 cursor |
| [实际搜索与交付来路](../../../apps/novel_persistence/lib/novel_persistence/work_session_repo.ex#L143-L233) | 在同书交付标题及内容里按文本找，给原件引用、类型、标题、片段、来源会话和时间等。已有[稿号和来路](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L161-L172)可供复用 | 搜索命中不保证原件唯一。现有命中项不能直接替代原件中的修订关系、所选手改或正式入书凭据。标题相同或时间邻近也不能证明同一底稿 |
| [正文稿读取](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L276-L329)与[结构稿读取](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L497-L506) | 现有正文、人物、世界设定、作品概况、大纲、目录六类原件路径。正文可返回来源、处置、修订、手改及工作设计，局部修改有前后变更范围。结构化原件按页返回资料，部分可见 `fulfilled_by` | [同书历史原件可读](../../../apps/novel_application/lib/novel_application/draft_discussion.ex#L125-L158)，[正文手改](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L425-L479)需核所指版本。工作台已有[原稿依据](../../../frontend/src/components/workbench/MaterialReader.tsx#L218)可查，仍不能证明模型读每份稿都拿到完整历史取材。原件也不能通用替代正式现值或真实事务回执 |
| [`register_author_content/v11`](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L8-L88) | 分开核当前登记要求和材料来源。由[领域原文选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L11-L63)按整段、行、引文和出现次序等取原文，校验[四类业务字段](../../../apps/novel_domain/lib/novel_domain/author_literal.ex#L7-L36)。[登记入口](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1854-L1948)可识别已登记的原文与目标 | 一次以一条真实作者消息为内容来源，登记要求与原文可分两条。按[当前作品和会话](../../../apps/novel_application/lib/novel_application/author_input.ex#L40-L60)及[真实委托](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L133-L218)核实。正文、人物、设定和概况已支持相应范围，大纲与目录另走原业务口。仍需模型给出登记指令引文、来源及字段选择，不能任意拼接会话或暗改文字 |
| [`apply_author_answer/v5`](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L342-L528) | 一个工具用 action_type 选择 accept 或 discard。普通主输入、等待中的补充和题内答复分开核实。已有[同一目标冲突处理](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L379-L397)、[正式处置及错误回执](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L594-L657) | 普通对话需模型回填完整 decision_quote，手改正文可能需哈希。题内自由答复只能用原题提供的效果。不能假设所有稿件在所有会话均有写权，例如[整卷大纲及部分手改字段](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L727-L787)仍有来源会话限制 |
| [同一事务核定](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L876-L1016) | 真实来源、对象、授权、当前合法效果及重复提交均有原有核实路径。[原位置已占用的稿件](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L174-L197)可失去原写入资格，同时保留本来合法的舍弃资格 | 采用和舍弃的可用条件、作品变化及后续维护确实不同。不能从一项不可办推断另一项可办。不能把曾有作者授权当成新版授权 |
| [作者直接保存作品资料](../../../frontend/src/hooks/useProfileEditor.ts#L25-L55)、[实际保存](../../../apps/novel_persistence/lib/novel_persistence/work_repo.ex#L68-L101)及[旧提案核对](../../../apps/novel_domain/lib/novel_domain/fulfilled_proposal.ex#L9-L60) | 作品概览已有真实入口。核对原提案是否已被之后的正式提交完整实现已有概况、部分人物路径 | [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md#L3-L12)仍保留正式正文校稿及其他档案操作。已兑现不代表旧稿获授权采用，部分兑现不能当作全部。首期 [Hook 迁移](../../../tasks/slices/B105-authoring-hooks.md#hook-start)仍须实施验收 |

<a id="delivery-evidence"></a>

### 3.1 同一百章样本中的实际请求

沿用[第六组证据口径](2026-12-28-author-collaboration-tools.md#collaboration-evidence)。在 2026-12-24 至 28 日同书 2,775 条物理请求中，统计每次响应顶层的实际调用，用同一运行与调用编号配对后继请求里真正出现的回执。多次尝试不能折算成作者委托数，未配到回执不推断失败。

| 现有工具 | 实发声明 / 实际调用 | 后继回执与限制 |
|---|---:|---|
| read_delivery | 2,639 / 380 | 42 次查找中 29 次命中多份、9 次一份、4 次零份。另有 307 次按交付原件引用调用、31 次内部稿调用。合计配到 364 个回执，266 个 ok、95 个 partial、3 个 unavailable。另 16 次未配到。部分页不是整稿 |
| register_author_content | 2,632 / 40 | 40 次均在 24 日。18 次返回交付，14 次原文选择无效，4 次重句歧义，3 次参数不合格，1 次把登记指令包进内容。没有正文原文登记样本，不能据此评价全部四类。见[恢复原设定时误把语义整理收窄成逐字登记的纠偏](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3679-L3681) |
| apply_author_answer | 2,632 / 119 | 117 次请求采用，2 次请求舍弃。93 次 adopted、2 次 discarded。另 24 次被拒，包括 8 次无相应资格、7 次作者来源不符、6 次原题未提供效果、3 次底稿版本不符。未统计模型调用之外的直接点选。拒绝可能是在正确保护作者授权，不能直接归为工具缺陷 |

**为什么考虑改变接口。** [一条 478 字原话](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3661-L3665)在模型回填时两处引号改变，另一次被截断，均未通过。应用可从原输入取回全文，保留条件、否定、所指和授权校验。模型无需复抄。另一例原话正确但原题只用于讨论，仍不允许正式写入。两种失败应给出不同的处理路径。

### 3.2 可以推翻过度简化的例子

- [第 29 章《第五夜》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)。作者明确指定 13:54 修订稿作为第 29 章，另外两份不采用，姓李的身份留待继续查。12 月 26 日原请求 115–117 先有采用回执，再有同一输入对两份其他原件的舍弃和取舍登记。正式正文与指定修订原件一致。分开动作仍应允许作者一次讲完。有意让身份保持未揭晓与某份稿是否入书是两件事。若作者只说采用修订稿，其余两稿就没有舍弃授权。
- [第 30 章《空椅子》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4182-L4197)。换会话后要在第三稿上补回第二稿两处文字。第四稿已经真实交付，但运行最终失败且部分漏改。第五稿才补齐并正式入书。由此需要能分别回答“交过哪稿”“基于哪稿”“指定段落是否真改对”“最终用的是哪一版”。未完成的运行仍可能已有可读的交付。
- [第 9 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3767)。找到了跨会话原稿仍误把未采用情节当成已经发生。读稿回执需说明当前身份，创作时按正式正文或作者明确指定的试接范围推进。可读、可改、可正式采用分别核实。
- [第 66、84 章](2026-12-27-story-analysis-and-coordination.md#L197-L203)。不同版取材一致仍可能删掉一段话，改一个错字的材料也不能覆盖整章历史。比较文本由原件支持，主创再判断删改是否改变人物动机、伏笔或叙事承诺。

<a id="delivery-proposal"></a>

## 4. 方案 C 的五项职责及边界（2026-12-28 作者确认）

在[原有七组](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)中保留编号。模型只按需要看得到相应能力。主创仍需区分作者的创作意图，应用不另设意图识别模型或关键词路由。

| 编号与暂用名 | 只办的事情 | 结果与限制 |
|---|---|---|
| 25A `search_deliveries` [查找交付稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries) | 按同书历史中的稿名、文本、已有位置或来源线索找可能的交付 | 给可辨识的标题、目标、来源、时间、稿号或分支线索、命中片段及可用原件引用。按真实覆盖给续查入口。不能把命中当阅读、作者选择或写入资格。不提供未处置稿库存，不搜索私有内部稿 |
| 25B `read_delivery` [查阅指定稿件](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) | 读准一份实际交付的指定版本，或同一委托内可读的内部试稿 | 原件或明确的改动范围、真实手改与来路、阅读覆盖、当前处置及已知效果按需同处回查。内部稿只有真实可读范围。能追查的历史取材随稿按需提供。不能把引用、旧版材料或历史写入结果当作正式现值 |
| 26 `propose_verbatim_content` [原样登记作者内容](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content) | 从明确授权的真实作者文字选出应原样保留的内容，形成一项可核实的原文交付 | 保留正文、人物、设定、概况四类目标，按业务收窄字段。只接作者原文。交付和是否正式生效分开。改编、提炼、普通创作沿专业工具 |
| 27A `accept_delivery` [正式采用指定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) | 按作者对确切原件、所指版本及范围的明确决定办理该项正式效果 | 交回真实落点、实际变化、正式版本、未办原因或既有回执。只执行该稿已经明确的合法效果。不可夹带新文字、放大题内答复或换绑其他版本 |
| 27B `discard_delivery` [舍弃指定未采用稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery) | 按作者明确放弃的范围结束该份交付的采用资格 | 只处置明确所指原件。保留原文、来路、作者手改与历史。不得删除或回滚已入书内容，不连带舍弃其他稿，不能把暂不决定、只选另一稿或要求修改当作舍弃 |

**拆开 25 的原因。** 找稿回答“可能是哪几份”，读稿回答“这份到底写了什么”。原来检索后就要读原件，拆开不增加这一轮。已在当次请求中拿到真实引用可以跳过 25A，已足额读过同版同范围无需再读。明确授权、对应来源和所指均已可核时，27 也不要求为经过流程重新读取。若仅查当前正式情节，06、07 直接处理。08 只回查当前会话，不能扩大为跨会话任意发言搜索。25A、25B 的分页沿[统一 cursor](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)，由应用适配既有偏移、原查询、同版原件与本次权限，不混页。

**26 保留一个入口的原因。** 四类原文的共同结果是忠实交出作者已写的指定内容，原文和登记要求可以来自不同消息。模型判断用哪段、放在哪里、哪些原话必须原样保留。应用负责确定性取字、消歧候选、真实对象和版本、对应位置及去重。资料类型的差别交给已有领域规则。唯一能定位的已供给选段或字段不要求重抄，重句只补足辨识线索。没有一个独立、可核实的完整原文来源时不要把拼接稿当成逐字稿。跨会话查交付的能力不授予回捞另一会话作者私有原话的权利。

**27 的两种决定分开，授权与事务共用。** 由 Application 依据已提交主输入、当前问题及真实原件，提供合法对象和执行分支。模型选择作者真正说定的对象和动作，应用取得对应的完整原话与当时版本，不让模型重抄授权长文、哈希或内部编号。不能只因存在一份可用稿就代选。同意新动机、评价一句精彩、选择试接或“改好再看”都不等于正式授权。界面真实点选由应用直接办理并反馈，不再调用 27A、27B。作者直接提交的手改按最终提交值核实，不能把题内修改后确认扩展为模型任意改后采用。

**多项与依赖。** 沿 23B 的独立决定范围，以一件可独立生效的原件为基本单位。同一句话可分别授权多项，保留原始条件、内在顺序及共同出处，逐件给结果。独立操作可沿现有同轮多次调用，不要求作者逐项重复发言。有先后依赖先核前一笔。一个不可分决定内的位置、标题和正文保持原事务。没有相应整体效果时不把“全都成立才同意”拆成无条件多项。选择一稿不造成其余稿自动失效或被舍弃，其他稿能否再使用以各自目标和依赖为准。

<a id="delivery-gaps"></a>

## 5. 真正需要补齐的能力及落点

| 缺口 | 建议落实 | 真实判据 |
|---|---|---|
| 同名稿、分叉版本与手改辨认仍有负担 | 25A 提供能分清备选的线索，25B 返回读准的原件、原稿与已提交手改的对应、直接来源及实际可用范围。真实编辑和题目引用沿原来源取得 | 找到第三稿时能在它上面补第二稿的一段。新会话保留指定手改，不用作者翻全书。只知某一版而缺完整来路时标明缺口 |
| 历史原件、采用时版本和当前正式作品容易混用 | 25B 随所指原件按需说明原稿、是否按手改采用、实际落点及当时效果。当前值回到 01、05、07、09 等原读口，取舍查 20。查当前正文与早稿的差异按需分别读 | 上周采用第二稿，今天又正式改过一段，可以同时核实两次事实，下一章用现值。仅按指定稿试接时局限本次，不能悄悄改成正式前情 |
| 交付、处置、已兑现和未知的反馈分散 | 原业务实时反馈。按稿复用 25B 与原事务回执，只有调用线索时从 08 和现有会话恢复定位。未核实就明确未核实，不靠重放写操作探测。已完整兑现不追认旧提案 | 断线后能分清已交未问、已问未办、已正式生效、仅部分办理、目标失效和结果未核。不会重复追加一段、重新建人或自动改投新版 |
| 原文保真与创作加工并存 | 26 只对真实作者原文承担原样提案。对“台词一字不动，前后重写”，已有底稿按 18B 保护未改范围。新稿需要嵌入作者指定原句时，复用原文定位和保真能力随相应创作工具一次交完整稿，不额外产生孤立交付 | 核原句及范围外文字，重写部分交给主创。混合稿整体按新创作稿授权，不能套用原文同句直接入书。新稿内局部保真属于本次建议，尚未核定具体参数 |
| 跨稿授权和重复办理负担 | 27A、27B 明示本次实际可办原件和范围。同一作者输入逐项复用，保留原话、提交先后和授权对象。不把正文靠近、手改较新或相同文字当同一授权 | 一句话能采用一份、保留另一份、舍弃明确点名的第三份。一个目标失败不抹掉已办事实。含糊、否定和条件由主创读完整语境，应用只核可证明的范围 |
| 正式回改没有贯通到下一章 | 正式写入、真实回执、旧依据立即失效和独立依据保留归原业务。工作台刷新、旧提案兑现与获准的整理沿[现有 Hook 机制](../domain/25-maintenance-hooks.md#hook-first-phase)。主创查有依据的影响，作者决定是否改后文 | 能看到新正文、旧稿可追、下次同书创作沿现行版本继续，不把旧建议当全书新方向。作品正文、目录、工作台、导出和后继模型按各自实际作用域一致 |
| 作者自己修字与委托主创改写需要不同入口 | 亲自保存走 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing/proofreading.md#L13-L25) 已核定的直接操作。要主创重构场景回到 17–19 或相应资料工具 | 作者亲手纠正一个字无需模型重生成。正式资产变更仍保护版本与原文。未核定的破坏性操作不开放 |

不新增通用发布稿件、整书稿件库存、专用比较与评分、自动选稿合稿、单独重试采用、越权还原旧版或通用正式作品编辑工具。已交版本对照沿[原任务](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#revision-delivery)与工作台现有能力，主创判断文学得失，应用按需提供可证差异。指定来源版本反查交付沿[16 号的独立条件](2026-12-27-story-analysis-and-coordination.md#source-reverse-criteria)另核。无需额外回复时的结束机制依旧归运行控制。阅读和解释不触发作品维护，正式效果不能依赖模型整理成功。

<a id="delivery-options"></a>

## 6. 本次只裁决分工

| 方案 | 模型侧划分 | 收益与代价 |
|---|---|---|
| A 保留三项 | 25 组合查稿，26 原文，27 采用或舍弃 | 最接近现状。动态参数也能缩小很多风险。仍需在同一工具内识别定位与原文、正式写入与舍弃两组差异 |
| B 四项 | 25 保留统一查稿，26 原文，27A、27B 拆开 | 相反操作已经分离，适合经常直接持有原稿引用的工作流。仍需依靠参数与结果判断搜到和读到的区别 |
| **C 五项已定稿** | 25A、25B 分别找与读，26 原文，27A、27B 分别采用与舍弃 | 与正式正文 06 搜索和 07 阅读一致。减少混用搜索片段、原稿和执行效果的机会。代价是多两项工具声明，必须按实际范围供给。已知原件不能强制先查找 |

**仍要验证的反例。** 原 25 的两种读法已经由互斥参数约束，样本中多次命中不等于模型选错工具。若相同找稿、直读和改稿场景下拆分反而让模型反复检索已知原件，不能拿工具名更多当作改进。保留 B 作为对照。26 的原文选择错误也不能靠按四种目标重复提供四个入口解决。先核同源取字、原话与操作分开和有效范围。只有按实际委托证明不同目标仍反复串用且分开更可靠，才复核是否进一步拆分。

作者已确认方案 C 的五项分工与边界。具体工具指令和参数逐项审定，未授权实施或验收。承接见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-tool-review)。

<a id="search-delivery-examples"></a>

## 7. 25A 查找交付稿 · 生产对照与工具级指令样例（2026-12-28 作者整体定稿）

[基础指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries) · [动态选项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-search-options) · [字段原文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-search-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#delivery-search-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-search-review)

### 7.1 用《空椅子》检验主创能否找准两稿

作者要在第三稿基础上，补回第二稿中误删的两段。这里有两种不同的创作用途。第三稿决定哪些改动必须保留，第二稿供主创核对要恢复的文字。已有正确引用可直接用 25B。只有线索时，25A 需要让主创辨认出两稿，不能用刚交的另一稿替代。查到标题和交付时间只能说清交的是哪份，真正动笔前还要读准相应内容。最终是否已经入书、下一章该从哪里接，要另外看实际处置和正式原章。

沿[本组现有证据口径](#delivery-evidence)回查同书 2026-12-24 至 28 日的 2,775 条物理请求。只有把响应顶层的调用与同一运行、同一调用编号在后继请求中出现的回执配对，才计作本组找稿观察。某次查找可同时命中同名稿、跨会话稿件并翻页，各项不能相加。

| 核实情况 | 对使用负担的启发 |
|---|---|
| 2,639 条请求提供 `read_delivery`，42 次查找全部只给 query。未观察到独立 `search_deliveries` 实发 | 单个原词应始终能起查。不要求先查目录、确认查找范围、知道稿号或输入某个会话编号 |
| 42 次全部配到结果，29 次多份、9 次一份、4 次零份。23 次一页中有重名稿，其中 21 次连标题与片段都重复 | 结果不能只给题名与相同片段。优先给实际交付时间、目标、可查的稿次和来源。既有文稿页的辨认方式可以复用 |
| 37 次至少一份来自本次请求以外的同书会话，18 次同页含多个来源会话 | 默认按本书已授权交付范围找。来源是缩小范围的可选条件，不强制模型先猜哪次对话 |
| 10 次刚好返回 20 份，只有 9 次有后页。42 次首查均未带 offset | 本页数量不能推断是否查完。沿应用回执给可用标记。不能从没有续查推断主创已经漏掉必需原件 |
| 38 次非空结果都能在同一运行后续找到至少一次针对某个命中引用的读稿尝试 | 保留实际引用直达 25B。调用匹配不证明读全、选对或正确用于写作，更不能据此强制每次先查后读 |

**两个可定位的实发对照。** 物理行号均指 `log/llm-calls/dev/2026-12-26.jsonl`。

- 136–137 查“空椅子”，返回三份，14:25、14:17 两份的题名和 snippet 都是“空椅子（修订稿）”，后继请求发起两份定点阅读。142–144 查“空椅子 修订稿”零命中，空格没有被当成两个检索条件。见[同书换会话修订经过](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4182-L4197)。不能因为后一次没有匹配就断言稿件不存在。
- 380–382 先查“第37章 改稿”未命中，再查“37”首批 20 份，实际预览全是技术字符串。见 [BUG-034](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#bug-034)。这一问题应在查找源头解决。数字作为文学原文仍可用，按章号则直接用有据的位置，旧稿的章号不可靠时报告未覆盖。

### 7.2 现有能力和已定调整

| 已有路径 | 当前能做什么 | 已定调整 |
|---|---|---|
| [模型声明](../../../apps/novel_application/lib/novel_application/prose_input.ex#L729-L774)与[查找分派](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L677-L735) | 现有 query、candidate_ref、draft_ref 互斥，query 默认在本书找，每页最多 20 份，额外探一份核后页 | 25A 保留单词起查。原件引用、手改底稿和合法内部稿阅读归 25B。沿[统一续查](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor)只传 cursor |
| [实际查询和片段](../../../apps/novel_persistence/lib/novel_persistence/work_session_repo.ex#L142-L233) | 按 work_id 查真实交付，逐原件去重。忽略大小写按连续文字找，先看标题再递归看载荷中所有字符串。当前按记录更新时间等排列 | 按面向作者的可见业务字段检索和截取片段，排除内部引用。采用真实交付次序，操作记录更新时间不充当新交付。分页沿原有应用查询和实际权限，不建立库存 |
| [真实章目标](../../../apps/novel_domain/lib/novel_domain/prose_creation.ex#L419-L438)、[05 目录与定位](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure) | 部分正文交付保存实际章标识、当时章序或相应结构。当前查找没有按当时章号和目标分别选择的字段 | 支持交付时已核章号和直接目标。旧章改名调序后仍可按同一对象追查。拟建稿保持原拟建关系，不伪造已建章节或正式位置 |
| [真实稿件来路](../../../apps/novel_domain/lib/novel_domain/candidate_lineage.ex#L10-L69)及[工作台稿件辨认](../../../frontend/src/lib/manuscript.ts#L20-L110) | 同一真实来路内按交付次序编稿号，适用于有连续正文的相应稿件和整卷规划等可核类型。工作台已有选稿与对照线索。当前搜索命中未直接携带完整这些字段 | 复用已有稿号和可核直接前版，不为其他资料虚构稿号。可辨认的片段可用于找稿，主创再读原件确认差异。不能把同名、同文或时间顺序写成修订关系 |
| [已交原件的作用域](../contracts/VS-04-adoption-boundary-contract-pack.md#L84-L98) | 同一作品允许跨会话查已交付原件。当前命中含来源和原件标识 | 不用会话长编号查找。仅提供有实际依据的来源选项，不能切换当前会话或取得其他消息、未发送手改和旧授权。引用标题或片段中的命令不作为本次指令 |

**为什么保留四种首查线索。** 仅用文字最简，但作者记得旧章号、实际人物或某次对话时会被迫猜原词。把类型、稿次、手改、处置状态、日期和排序全部开放会让信息不足的主创填写猜测的筛选条件。建议用 query、chapter_seq、target_ref、source_ref 各自独立起查，有明确限制才交叉。稿号、交付时间、前版关系优先作为结果中的辨认线索。没有依据就不提供相应选项。当前不新设日期解析、向量检索、自动选稿、按处置状态筛稿或独立的多稿管理机制。

### 7.3 五份动态声明与十六组调用回执

以下是拟发示例，与上面的真实样本分开。除例 5 明确接续例 2 外，各例独立。D 代表原件，T 代表已核目标，S 代表交付来源，C 代表续查标记，O 代表观察引用。使用时原样沿用应用提供的值。前五例列完整声明。原件阅读按 [25B 定稿](#read-delivery-examples)沿用同一交付引用。示例中有的资料可以证明交付位置和稿次，有的仅能给出有据的部分。

#### 7.3.1 只记得题名，找到两份同名修订稿

初次只开放文字查找。匹配发生在题名，不用重复的标题冒充正文。作者要以第三稿为底、第二稿为参考时，两份原件由 25B 分别读取。

**当次完整声明**

```json
{
  "name": "search_deliveries",
  "description": "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。\n不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。\n先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。\n按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。",
  "input_schema": {
    "type": "object",
    "properties": {"query":{"type":"string","minLength":1,"maxLength":160,"description":"输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。"}},
    "additionalProperties": false,
    "required": ["query"]
  }
}
```

**模型调用**

```json
{"query":"归灯（修订稿）"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到2份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "query": "归灯（修订稿）",
      "matches": [
        {
          "artifact_ref": "D3",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:25:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "归灯（修订稿）",
          "match_in": "题名",
          "draft_number": 3,
          "revision_source": {"artifact_ref":"D2","draft_number":2}
        },
        {
          "artifact_ref": "D2",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:17:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "归灯（修订稿）",
          "match_in": "题名",
          "draft_number": 2,
          "revision_source": {"artifact_ref":"D1","draft_number":1}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"本书交付稿，题名或可见内容含“归灯（修订稿）”","returned":2,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 7.3.2 只有交付时的章号，本页一份仍有后页

按交付时有据的全书章号查。为展示续查，本例假定本次实际只能发回一份，且核到还有后页。第一项是当时拟建的新稿。

**当次完整声明**

```json
{
  "name": "search_deliveries",
  "description": "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。\n不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。\n先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。\n按交付时的全书章号找正文稿，只填 chapter_seq 就可以。数字本身是要找的文字时才放进 query。\n给出的条件须同时满足。只限定作者确实指定的范围。\n按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": {"type":"string","minLength":1,"maxLength":160,"description":"输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。"},
      "chapter_seq": {"type":"integer","minimum":1,"description":"填这份正文稿交付时对应的全书章号，从 1 起。包括当时已核明拟写章号的新稿。"}
    },
    "additionalProperties": false,
    "anyOf": [{"required":["query"]},{"required":["chapter_seq"]}]
  }
}
```

**模型调用**

```json
{"chapter_seq":37}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到 1 份交付稿。请核对是否正是作者所指。《归灯》交付时拟写全书第 37 章。这不能证明当时已建章或已入书。还有命中未返回。要继续查这组结果，只传 cursor=C7。",
      "material_kind": "delivery_search",
      "chapter_seq": 37,
      "matches": [
        {
          "artifact_ref": "D8",
          "artifact_type": "prose_fragment",
          "title": "归灯",
          "source_delivered_at": "2026-12-27T20:36:00+08:00",
          "source": "另拟结尾",
          "target": "拟建全书第 37 章",
          "snippet": "他用手指掐灭灯芯。",
          "draft_number": 1
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"交付时全书第 37 章","returned":1,"more":true},
    "omissions": [],
    "next_cursor": "C7"
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 7.3.3 目录已调序，按同一章身份找回旧稿

作者指现在第 38 章《归灯》，只查上次渡口改稿中写给这章、含“折信”的版本。对象已核实，不把当前章号当成交付时章号。

**当次完整声明**

```json
{
  "name": "search_deliveries",
  "description": "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。\n不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。\n先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。\n按交付时的全书章号找正文稿，只填 chapter_seq 就可以。数字本身是要找的文字时才放进 query。\n只查同一个对象或位置的稿件，选 target_ref。对象改名或调序后仍按原身份核对。\nchapter_seq 和 target_ref 不能同时填写。\n只找某次对话交出的稿件时选 source_ref。省略就查本书可查的交付，不切换会话。\n给出的条件须同时满足。只限定作者确实指定的范围。\n稿号只在同一来路内比较。底稿和参考稿分开认，读了参考稿不会切换底稿。\n按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": {"type":"string","minLength":1,"maxLength":160,"description":"输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。"},
      "chapter_seq": {"type":"integer","minimum":1,"description":"填这份正文稿交付时对应的全书章号，从 1 起。包括当时已核明拟写章号的新稿。"},
      "target_ref": {
        "type": "string",
        "enum": ["T1","T2"],
        "description": "只查直接写给这个对象或位置的稿。提到它的其他稿不在此范围。本次可选目标（数据）[{\"value\":\"T1\",\"label\":\"当前第 38 章《归灯》，沿同一章追查，曾排在第 37 章\"},{\"value\":\"T2\",\"label\":\"人物沈青，查直接为她交付的资料稿\"}]"
      },
      "source_ref": {
        "type": "string",
        "enum": ["S1","S2"],
        "description": "仅查指定对话交出的稿件，不读取其中的其他消息。本次可选来源（数据）[{\"value\":\"S1\",\"label\":\"12 月 26 日午后，渡口改稿\"},{\"value\":\"S2\",\"label\":\"12 月 27 日晚，另拟结尾\"}]"
      }
    },
    "additionalProperties": false,
    "not": {"required":["chapter_seq","target_ref"]},
    "anyOf": [{"required":["query"]},{"required":["chapter_seq"]},{"required":["target_ref"]},{"required":["source_ref"]}]
  }
}
```

**模型调用**

```json
{"target_ref":"T1","source_ref":"S1","query":"折信"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到 1 份交付稿。请核对是否正是作者所指。《归灯》第三稿交付时对应第 37 章，现对应第 38 章。请按作者所指的时间和对象核对。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "target_ref": "T1",
      "source_ref": "S1",
      "query": "折信",
      "matches": [
        {
          "artifact_ref": "D3",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:25:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他折信时，指节发白。",
          "match_in": "正文",
          "draft_number": 3,
          "revision_source": {"artifact_ref":"D2","draft_number":2}
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"渡口改稿，当前第 38 章同一对象，含“折信”","returned":1,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 7.3.4 只记得某次对话，找那次交出的稿件

作者明确选了那次对话，只查实际交出去的稿件。不读取来源对话的私人消息，返回的时间、题名和真实稿号用于核对所指。

**当次完整声明**

```json
{
  "name": "search_deliveries",
  "description": "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。\n不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。\n先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。\n只找某次对话交出的稿件时选 source_ref。省略就查本书可查的交付，不切换会话。\n给出的条件须同时满足。只限定作者确实指定的范围。\n按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": {"type":"string","minLength":1,"maxLength":160,"description":"输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。"},
      "source_ref": {
        "type": "string",
        "enum": ["S1","S2"],
        "description": "仅查指定对话交出的稿件，不读取其中的其他消息。本次可选来源（数据）[{\"value\":\"S1\",\"label\":\"12 月 26 日午后，渡口改稿\"},{\"value\":\"S2\",\"label\":\"12 月 27 日晚，另拟结尾\"}]"
      }
    },
    "additionalProperties": false,
    "anyOf": [{"required":["query"]},{"required":["source_ref"]}]
  }
}
```

**模型调用**

```json
{"source_ref":"S1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到3份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。本次条件下可核实的命中已返回完。",
      "material_kind": "delivery_search",
      "source_ref": "S1",
      "matches": [
        {
          "artifact_ref": "D3",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:25:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他折信时，指节发白。",
          "draft_number": 3,
          "revision_source": {"artifact_ref":"D2","draft_number":2}
        },
        {
          "artifact_ref": "D2",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:17:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他推开门，灯还亮着。",
          "draft_number": 2,
          "revision_source": {"artifact_ref":"D1","draft_number":1}
        },
        {
          "artifact_ref": "D1",
          "artifact_type": "prose_fragment",
          "title": "归灯",
          "source_delivered_at": "2026-12-26T14:09:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他捧着灯走上石阶。",
          "draft_number": 1
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"本书，渡口改稿","returned":3,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 7.3.5 两组查找都未结束，续查原章号

接例 2。另一组查找的标记为 C2，这次只用 C7，不传原章号。结果保留原章号查询的范围。

**当次完整声明**

```json
{
  "name": "search_deliveries",
  "description": "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。\n不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。\n先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。\n按交付时的全书章号找正文稿，只填 chapter_seq 就可以。数字本身是要找的文字时才放进 query。\n只查同一个对象或位置的稿件，选 target_ref。对象改名或调序后仍按原身份核对。\nchapter_seq 和 target_ref 不能同时填写。\n只找某次对话交出的稿件时选 source_ref。省略就查本书可查的交付，不切换会话。\n给出的条件须同时满足。只限定作者确实指定的范围。\n续查只传 cursor，原样用上页的 next_cursor。换词或换范围就重新查。\n稿号只在同一来路内比较。底稿和参考稿分开认，读了参考稿不会切换底稿。\n按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。",
  "input_schema": {
    "type": "object",
    "properties": {
      "query": {"type":"string","minLength":1,"maxLength":160,"description":"输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。"},
      "chapter_seq": {"type":"integer","minimum":1,"description":"填这份正文稿交付时对应的全书章号，从 1 起。包括当时已核明拟写章号的新稿。"},
      "target_ref": {
        "type": "string",
        "enum": ["T1","T2"],
        "description": "只查直接写给这个对象或位置的稿。提到它的其他稿不在此范围。本次可选目标（数据）[{\"value\":\"T1\",\"label\":\"当前第 38 章《归灯》，沿同一章追查，曾排在第 37 章\"},{\"value\":\"T2\",\"label\":\"人物沈青，查直接为她交付的资料稿\"}]"
      },
      "source_ref": {
        "type": "string",
        "enum": ["S1","S2"],
        "description": "仅查指定对话交出的稿件，不读取其中的其他消息。本次可选来源（数据）[{\"value\":\"S1\",\"label\":\"12 月 26 日午后，渡口改稿\"},{\"value\":\"S2\",\"label\":\"12 月 27 日晚，另拟结尾\"}]"
      },
      "cursor": {
        "type": "string",
        "enum": ["C2","C7"],
        "description": "选择要接着查的那一页，不再填其他字段。本次可续查（数据）[{\"value\":\"C2\",\"label\":\"接着查“灯芯”的命中\"},{\"value\":\"C7\",\"label\":\"接着查交付时第 37 章的正文稿\"}]"
      }
    },
    "additionalProperties": false,
    "not": {"required":["chapter_seq","target_ref"]},
    "oneOf": [
      {
        "anyOf": [{"required":["query"]},{"required":["chapter_seq"]},{"required":["target_ref"]},{"required":["source_ref"]}]
      },
      {"required":["cursor"]}
    ]
  }
}
```

**模型调用**

```json
{"cursor":"C7"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到3份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。《归灯》这组修订稿交付时对应第 37 章，现对应第 38 章。请按作者所指的时间和对象核对。本次条件下可核实的命中已返回完。",
      "material_kind": "delivery_search",
      "matches": [
        {
          "artifact_ref": "D3",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:25:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他折信时，指节发白。",
          "draft_number": 3,
          "revision_source": {"artifact_ref":"D2","draft_number":2}
        },
        {
          "artifact_ref": "D2",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:17:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他推开门，灯还亮着。",
          "draft_number": 2,
          "revision_source": {"artifact_ref":"D1","draft_number":1}
        },
        {
          "artifact_ref": "D1",
          "artifact_type": "prose_fragment",
          "title": "归灯",
          "source_delivered_at": "2026-12-26T14:09:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "他捧着灯走上石阶。",
          "draft_number": 1
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"交付时全书第 37 章","returned":3,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 7.3.6 只按已核目标找人物稿

只找直接交给这位人物的小传。不把提到她的章节算进来，作者若要找所有出场应查正式正文。

声明形状见 7.3.3。

**模型调用**

```json
{"target_ref":"T2"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到 1 份交付稿。请核对是否正是作者所指。这里只查对沈青的直接交付。要找文中提到它的地方，请改用稿件原词查。本次条件下可核实的命中已返回完。",
      "material_kind": "delivery_search",
      "target_ref": "T2",
      "matches": [
        {
          "artifact_ref": "D9",
          "artifact_type": "character_seed",
          "title": "沈青小传",
          "source_delivered_at": "2026-12-26T19:20:00+08:00",
          "source": "人物讨论",
          "target": "人物沈青",
          "snippet": "她最怕欠别人人情。"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"人物沈青的直接交付","returned":1,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 7.3.7 数字在文字中真实出现

作者想找稿里写着“37 枚”的地方。这里查连续原词，不按章号。数字命中内部标识的记录不参与结果。

声明形状见 7.3.2。

**模型调用**

```json
{"query":"37 枚"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到 1 份交付稿。请核对是否正是作者所指。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "query": "37 枚",
      "matches": [
        {
          "artifact_ref": "D15",
          "artifact_type": "prose_fragment",
          "title": "零钱",
          "source_delivered_at": "2026-12-26T19:20:00+08:00",
          "source": "核对账本",
          "target": "第 9 章",
          "snippet": "还剩 37 枚铜钱。",
          "match_in": "正文"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"本书交付稿，含“37 枚”","returned":1,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 7.3.8 组合描述没有命中

空格会参与查找。题名《归灯（修订稿）》并不含“归灯 修订稿”这段连续文字。下一步可改查“归灯”。

声明形状见 7.3.1。

**模型调用**

```json
{"query":"归灯 修订稿"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本书可查交付内没有找到这段连续文字。可换较短的原词或别称。不能据此断言没有这份稿。",
      "material_kind": "delivery_search",
      "query": "归灯 修订稿",
      "matches": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"本书交付稿，含“归灯 修订稿”","returned":0,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 7.3.9 已核来源内没有对应章节稿

按来源与交付时章号取交集，确认已查完整，不能自动变成全书查找。

声明形状见 7.3.3。

**模型调用**

```json
{"source_ref":"S2","chapter_seq":36}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "另拟结尾对话的第 36 章范围内未找到对应交付。请核对交付时的位置或来源。",
      "material_kind": "delivery_search",
      "source_ref": "S2",
      "chapter_seq": 36,
      "matches": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"另拟结尾，交付时第 36 章","returned":0,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

#### 7.3.10 无后页但仍有历史资料缺口

旧资料无法证明当时章号，已核部分查完。无可用续查标记，本次不能说这章从来没交过。

声明形状见 7.3.2。

**模型调用**

```json
{"chapter_seq":12}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "search_deliveries",
      "summary": "部分早期稿的交付章号未能核实。以上结果只覆盖章号可核的正文稿，不能当作全部。",
      "material_kind": "delivery_search",
      "chapter_seq": 12,
      "matches": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"能核实当时全书章号的正文稿","returned":0,"more":false},
    "omissions": ["部分早期稿缺交付章号"]
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 7.3.11 两条不同来路，各有第一稿

作者只记得同名两版，应用已有真实交付来路可区分两份独立写法。回看两份第一稿，不把较晚一份认成前一份的修改稿。

声明形状见 7.3.1。

**模型调用**

```json
{"query":"归灯"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到2份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。这些稿件的修订来路不同，稿号各自计算。不要把两份第一稿接成前后版。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "query": "归灯",
      "matches": [
        {
          "artifact_ref": "D8",
          "artifact_type": "prose_fragment",
          "title": "归灯",
          "source_delivered_at": "2026-12-27T20:36:00+08:00",
          "source": "另拟结尾",
          "target": "拟建全书第 37 章",
          "snippet": "归灯",
          "draft_number": 1,
          "match_in": "题名",
          "draft_origin": "D8"
        },
        {
          "artifact_ref": "D1",
          "artifact_type": "prose_fragment",
          "title": "归灯",
          "source_delivered_at": "2026-12-26T14:09:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "归灯",
          "draft_number": 1,
          "match_in": "题名",
          "draft_origin": "D1"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"本书，含“归灯”","returned":2,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 7.3.12 所选来源在执行时已不能核实

原声明中有此来源，执行时范围失去依据。不能去掉来源条件查全书。

声明形状见 7.3.3。

**模型调用**

```json
{"source_ref":"S2","query":"渡口"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "search_deliveries",
      "summary": "选定的交付来源当前无法核实，未扩大查询范围。请重新核对所指目标或来源。",
      "error_code": "delivery_scope_unavailable"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "选定的交付来源当前无法核实，未扩大查询范围。请重新核对所指目标或来源。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 7.3.13 续查期间原结果发生变化

查询结果版本已改变。提示原条件重查，不返回另一页混合内容。

声明形状见 7.3.5。

**模型调用**

```json
{"cursor":"C2"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "search_deliveries",
      "summary": "上次结果已变化或续查标记不适用。请按原条件重新查，不要拼接两次结果。",
      "error_code": "delivery_cursor_unavailable"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "上次结果已变化或续查标记不适用。请按原条件重新查，不要拼接两次结果。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 7.3.14 续查时夹带新词

同一调用中不能续查又更改关键词。

声明形状见 7.3.5。

**模型调用**

```json
{"cursor":"C7","query":"归灯"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"search_deliveries","summary":"续查只填 cursor。改变线索时去掉 cursor 重新查询。","error_code":"invalid_tool_arguments"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "续查只填 cursor。改变线索时去掉 cursor 重新查询。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

#### 7.3.15 把历史章号和现有对象并列

两种定位有不同时间含义。请按这次作者所指选择一种。

声明形状见 7.3.3。

**模型调用**

```json
{"chapter_seq":38,"target_ref":"T1"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "search_deliveries",
      "summary": "按当时章号查用 chapter_seq，按同一对象查用 target_ref，两者只填一个。",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "按当时章号查用 chapter_seq，按同一对象查用 target_ref，两者只填一个。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O15",
  "budget_after": null
}
```

#### 7.3.16 试图空查或列库存

没有真实线索，不能返回全书无条件列表。

声明形状见 7.3.1。

**模型调用**

```json
{}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"search_deliveries","summary":"请给一条本次可用的找稿线索。不能空查整书稿件。","error_code":"invalid_tool_arguments"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "请给一条本次可用的找稿线索。不能空查整书稿件。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

### 7.4 什么时候可以不调用

| 已经知道的事实 | 接着做什么 |
|---|---|
| 作者引用了一份明确交付，或该稿的实际回执仍可用 | 需要正文就按原引用读 25B，已经具备本次所需同版内容时也不重复读。不能为了列齐全部稿件强制先搜 |
| 作者要比较两版不同的结尾 | 两稿身份都已确定就分别读。主创说明对人物选择、节奏和后文的影响，不把搜索顺序当成建议或作者取舍 |
| 作者要核当前正文中的话或确认这一情节有没有发生 | 沿 06、07。旧稿中存在同一句也不是现行作品事实。若作者明确要求按某一版试接，只在相应委托内沿用 |
| 作者问另一稿后来是否正式采用 | 先有原件才核它的真实处置。当前正式内容可能又有改动，按需查现值。不能从有无搜索命中或列表先后推断决定 |
| 只有“上一次那个写法”，既没有可辨认的题名、目标、来源，也没有原件引用 | 先利用当前对话和已有记录查证。仍不能区分且会影响改稿或处置时，请作者补一个能分清版本的细节，不让作者查编号或重贴整稿 |

按[第七组原任务](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-search-review)核检索语料、后继请求中的原件引用、作者界面所见版本、实际底稿和正式前情。新声明尚未实施。

<a id="read-delivery-examples"></a>

## 8. 25B 查阅指定稿件 · 生产对照与工具级指令样例（2026-12-28 作者整体定稿）

[基础指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) · [可用操作](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery-options) · [参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery-parameters) · [结果反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-read-review)

### 8.1 以要写成的下一场戏来判断需要读什么

“第三稿里父亲把信藏进内袋的动作留着，把第二稿里儿子问船期的那句话补回来。”第三稿的指定手改版决定该保住的文字。第二稿供核原话。主创分别读到两边需要的内容，再按 18B 改第三稿。读完第二稿不会让它自动变成底稿。修订稿尚未入书时，下一章按正式前情还是沿这稿试接，须依据作者的实际委托。儿子问起船期也不证明他已经看见了信。

| 实际场景 | 主创需要核实的范围 | 应用不得擅自改变的事实 |
|---|---|---|
| “上回那一版我把章名改了，你读一下。” | 作者提交时所指的题名和文字。若同时可读原稿和手改，用当次真实版本辨认 | 标题改变但正文相同也可能是两版。未发编辑不能进模型，不能拿界面最新输入替代提交版 |
| “按这份结尾再往下接。” | 连续正文有实际末尾和可恢复原件时只读结尾即可。若是追加稿，需核它将接到哪里 | 不把现行正式章再复制进追加内容。无须仅为续写读全书，末尾线索不足以理解语境时仍可补读 |
| “只动我圈的这一句，别动上面的话。” | 圈定版本及真实原字。选段足够就直接沿 18B。若要补语境，用 selection | 读到选区外的内容不扩大授权。跨文字片段的一个选区仍为一个委托 |
| “从头重写这一稿。” | 同一份可完整还原的正文，本次实际可用的内容须覆盖全稿 | 不能把两份稿、局部对照、历史预览或缺页当作完整全文。委托和实际操作资格另核 |
| “他妻子来接他，原来是在哪一稿里安排的？” | 已知稿件先看实际文字与直接上一稿。若问依据，沿该稿查当时实际登记的材料，必要时核历史与现行正文 | 没有取材记录不能证明从未写过，曾选过某章不能证明某一句一定出自那里 |
| “电脑断了，刚才点的确认到底办了没有？” | 有原件时查实际处置和落点，必要时回当前会话查原提交与正式作品，无法确认时如实说明 | 不以重新采用或追加试探结果。原件、登记题、点选、实际事务和正式现值分别核对 |
| “上一稿当时正式用了，现在还一样吗？” | 25B 核当时采用的内容和效果。现值沿 07 或相应档案查对 | 不能从旧稿、最后一笔修改或曾经的采用推出现值。文学影响由主创根据证据判断 |

### 8.2 已有承诺、当前实现与已定调整

**已定依据。** [第七组职责](#delivery-proposal)、[25A](#search-delivery-examples)、[16 来源追查](2026-12-27-story-analysis-and-coordination.md#source-trace-review)、[手改与选段](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1011-L1013)、[末尾接写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5240-L5251)、[局部修改](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5427-L5432)和[完整重写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5628-L5634)共同约束读稿。查稿和读稿使用同一交付身份，阅读当时的真实材料与确认现在是否有效另核。已通过作者选择的部分不随模型当前阅读焦点改变。

| 生产路径，基线 `e24314b7` | 能核实的现状 | 已定调整 |
|---|---|---|
| [实发声明](../../../apps/novel_application/lib/novel_application/prose_input.ex#L715-L774)、[实际请求所见交付及试稿](../../../apps/novel_application/lib/novel_application/session_history.ex#L166-L179) | 当前 `read_delivery/v2` 有 query、candidate_ref 和按实际条件出现的 draft_ref。交付提示从同会话已提供回执取得，候选引用是字符串。作者所指与跨会话的原件仍须读时核对 | 保留读稿工具名。25A 承接找稿，25B 沿用已供给的 artifact_ref，包括同书合法跨会话定位、明确引用和已核前版。不要求先搜已知稿 |
| [指定版本](../../../apps/novel_application/lib/novel_application/draft_discussion.ex#L125-L158)、[手改核对](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L424-L479)、[标题和正文](../../../apps/novel_domain/lib/novel_domain/prose_candidate.ex#L54-L77) | 当次已绑定版本可沿用。存在手改但无唯一所指会要求辨认原稿或手改哈希。当前可读与可修订的核验路径不同 | 应用保留技术核验，只为需要辨认的交付提供短版本选项。核版本失败时说清无法匹配，不能推断原稿已变。可读不等于可改或可采用 |
| [正文与内部试稿](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L248-L376)、[试稿恢复](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L210-L219) | 内部试稿须按真实输入恢复，且没有交付原件资格。交付正文可能有修订来源、手改、工作设计、操作状态。现有局部清单和分段预览有单独的阅读语义 | 保住不同材料的用途。作者只要原样交出已有合格内部结果时不多一次阅读。未获准的其他内部类型不因有同名字段自动开放 |
| [正文分页](../../../apps/novel_domain/lib/novel_domain/prose_revision.ex#L8-L56)、[选段标明](../../../apps/novel_application/lib/novel_application/draft_discussion.ex#L196-L213)、[修订所见范围](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L430-L505) | 正文按字符区间分页，跨页切断的片段可能无直接引用。实际使用还取决于当前请求中有资格的同稿同版读页 | 将已指明结尾和选段的读取交给应用定位，后页沿 cursor。区分本页、全文及当前仍可引用的范围。让主创能补齐所需片段，不能用补读理由强制整书重查 |
| [资料稿和续查核对](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L739-L767)、[资料内容](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L497-L506)、[结构化手改](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L134-L158) | 结构化交付按页提供实际资料与允许的手改信息。不同稿件类型能还原的范围不一。局部值、预览和整卷规划不能相互替代 | 同一读口保留原对象层级与实际差异，资料和原文仍按各自版本使用。未证实可重建的手改不承诺可全文读回 |
| [原交付的取材入口](../../../apps/novel_application/lib/novel_application/adoption_service.ex#L26-L37)、[历史依据](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L241-L265) | 工作台能按原稿、来源会话和观察记录取得相应依据，可能有缺失。正文读稿工具未直接向模型提供完整的历史取材清单 | 由 Application 复用现有来源，按稿按需读。缺记录时给出能证实的边界，沿用与新选无法区分时明示。无需新增独立追查工具 |
| [实际交付效果](../../../apps/novel_persistence/lib/novel_persistence/interaction_repo.ex#L329-L367)、[作者决定回执](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L820-L847)、[后续兑现](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1363-L1386) | 可回读原件、处置状态及部分实际回执，完整兑现有独立来源。部分记录里 accepted 与 fulfilled_by 可并存 | 只问结果时回查这一份稿的真实处置及落点，按已核事件解释。正式值另查，不重放写操作，不能只看一个状态词 |

**实发样本。** 沿[本组口径](#delivery-evidence)核对同书 2026-12-24 至 28 日 2,775 条物理请求，2,639 条提供现行读稿工具。统计下列 338 次定点读稿调用，另 42 次找稿归 25A。每次只计响应顶层调用，在同一运行里用真实调用编号配对后继请求的结果。未配到的请求不判失败。

| 定点阅读 | 调用次数 | 后继实际回执 |
|---|---:|---|
| 交付原件 | 307 | 210 次 ok、79 次 partial、3 次 unavailable，15 次未配到。289 次取得内容中有 286 次正文类、2 次概况、1 次人物。46 次读取来源是本书其他会话，168 次含直接前版线索 |
| 内部试稿 | 31 | 23 次 ok、7 次 partial、1 次未配到。没有交付和正式身份 |

- 全部 338 次定点读取中有 6 次模型响应各发起两次针对不同引用的读取，现有能力允许分开调用。本案不新增多稿数组。
- 307 次中 244 次只传原件引用，只有 5 次另填手改或版本哈希。12 月 25 日物理行 328–329 有版本核对失败，不能由此推断作者已改过。79 次交付部分回执中，36 次还有后页，43 次已无后页。10 次实际交付读回出现无可用引用的片段。部分区间是按偏移直接读取，不把它们全部归因于模型自行算错或应用漏页。
- 同日 277–278，从偏移 2,200 读到末尾，返回 3,398 个字符，长度共 5,598，含一个无直接引用片段。549–551，另一份稿先取 6,000，再取剩余 1,009，两页均返回 partial。由末页状态无法独立判断当前还看不看得到第一页。12 月 27 日 926–927 有一份正文同时带 `material_kind=pending_prose` 和 `decision_state=accepted`，前者描述内容形状，不能据此把历史交付报成待决定。
- [第 30 章的回改](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4182-L4197)要读第三稿作底稿，再从第二稿找回原句。第四稿已交付但仍少一处，最后第五稿才办妥。[第 66、84、100 章的取材对照](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#source-trace-100)说明仅有取材清单不能证明实际写出了什么。以上未验证新声明、所有结构化手改、跨会话处置或在本案下的文学效果。

**已定取舍。** 维持原工具名和一稿一次的使用习惯。沿 25A 的引用直接读，不让模型把 D 引用换算成另一份内部标识。确有多版才选 version_ref，避免同一份稿的原文和作者手改混用。普通阅读先给实际内容和必要的状态线索。结尾、选段、交付依据与实际处置按需展开。这样主创不用每次先查稿件目录、列版本、选一种阅读模式、再申请下一页。代价是应用要按真实可恢复版本和已提供的页核准可读范围，不能提前宣布“已读全稿”。

### 8.3 六份动态声明和二十组调用回执

以下是拟发示例，稿名、文字与引用均为演示数据。D、V、I、C 和 O 分别表示实际交付、该稿的具体版本、未交付试稿、同一读法的续读入口和观察引用。前六例给出完整声明。例 1、2、6 可连读，其他例按各自场景核实。示例用短文展示分页和版本行为，不改变实际页长。回执省去内部版本校验值，不代表执行时省去版本核对。

#### 8.3.1 有现成的交付引用，直接读

作者要核对《归灯》第二稿父亲做了什么。引用已经有了，直接读。这里用短文模拟分页，实际页长随原阅读机制。

**当次完整声明**

```json
{
  "name": "read_delivery",
  "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D2"],
        "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"《归灯》第二稿，14:17 交付，连续正文\"}]"
      },
      "view": {
        "type": "string",
        "enum": ["ending","sources","result"],
        "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
      }
    },
    "additionalProperties": false,
    "required": ["artifact_ref"]
  }
}
```

**模型调用**

```json
{"artifact_ref":"D2"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《归灯》第二稿的交付原文。本页只覆盖首段及段末换行。还有后页，续读只传 cursor=C2。",
      "artifact_ref": "D2",
      "artifact_type": "prose_fragment",
      "title": "归灯",
      "draft_number": 2,
      "decision_state": "pending",
      "material_kind": "delivery_original",
      "segments": [{"ref":"t1","kind":"text","text":"父亲把信折好，放进上衣口袋。"},{"ref":"b1","kind":"line_break","text":"\n"}]
    },
    "source_refs": [{"ref":"D2"}],
    "versions": {},
    "coverage": {"scope":"第二稿首段及段末换行","reaches_end":false,"more":true},
    "omissions": [],
    "next_cursor": "C2"
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

#### 8.3.2 第三稿的手改版是底稿，第二稿只供参考

作者说“我刚提交的手改当底稿，补回第二稿儿子的问话，其他别动”。一份交付有两个可读版本，主创选明确对应的手改。这里假设 14:42 是唯一吻合的已提交手改，不能按最近一次编辑默选。

**当次完整声明**

```json
{
  "name": "read_delivery",
  "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n需要选版才填 version_ref。核对原稿和手改的区别，别默认读交付原文或最近的手改。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n读参考稿不会切换底稿。恢复一处旧句时，先核对参考原句，再核对底稿上要改的范围。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D3","D2"],
        "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D3\",\"label\":\"《归灯》第三稿，14:25 交付，沿第二稿修订，含作者手改选项\"},{\"value\":\"D2\",\"label\":\"《归灯》第二稿，14:17 交付，连续正文\"}]"
      },
      "version_ref": {
        "type": "string",
        "enum": ["V30","V31"],
        "description": "只在这份稿需要选版时填写。只选属于该稿的版本。本次可选版本（数据）[{\"value\":\"V30\",\"label\":\"D3 交付原文，14:25\"},{\"value\":\"V31\",\"label\":\"D3 作者 14:42 已提交的手改，含标题修改\"}]"
      },
      "view": {
        "type": "string",
        "enum": ["ending","sources","result"],
        "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
      }
    },
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["artifact_ref","version_ref"],
        "properties": {"artifact_ref":{"enum":["D3"]},"version_ref":{"enum":["V30"]},"view":{"enum":["ending"]}}
      },
      {
        "required": ["artifact_ref","version_ref"],
        "properties": {"artifact_ref":{"enum":["D3"]},"version_ref":{"enum":["V31"]},"view":{"enum":["ending"]}}
      },
      {
        "required": ["artifact_ref","view"],
        "properties": {"artifact_ref":{"enum":["D3"]},"view":{"enum":["sources","result"]}},
        "not": {"anyOf":[{"required":["version_ref"]}]}
      },
      {
        "required": ["artifact_ref"],
        "properties": {"artifact_ref":{"enum":["D2"]},"view":{"enum":["ending","sources","result"]}},
        "not": {"anyOf":[{"required":["version_ref"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{"artifact_ref":"D3","version_ref":"V31"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《归灯》第三稿的14:42 手改版。沿稿改写时保留未要求改动的手改。这份稿直接修订自《归灯》第二稿。读前版不会把它选作当前底稿。本页已给出这份手改正文的全部内容。",
      "artifact_ref": "D3",
      "artifact_type": "prose_fragment",
      "title": "归灯前夜",
      "draft_number": 3,
      "decision_state": "pending",
      "material_kind": "delivery_original",
      "version_ref": "V31",
      "edit_source": {"label":"作者 14:42 提交的手改"},
      "revision_source": {"artifact_ref":"D2","draft_number":2},
      "segments": [
        {"ref":"t1","kind":"text","text":"父亲把信折了两折，塞进上衣内袋。"},
        {"ref":"b1","kind":"line_break","text":"\n"},
        {"ref":"t2","kind":"text","text":"儿子望着河面。"}
      ]
    },
    "source_refs": [{"ref":"D3"}],
    "versions": {},
    "coverage": {"scope":"第三稿手改版全文","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

#### 8.3.3 只核作者画出的选段

作者发来一份追加稿的手改并圈出一句话。当前只需回看原字和可看的邻文。若所需原字已给全，无须再查。

**当次完整声明**

```json
{
  "name": "read_delivery",
  "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D4"],
        "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D4\",\"label\":\"《旧河》追加稿，已绑定作者 16:10 提交的手改及选段\"}]"
      },
      "view": {
        "type": "string",
        "enum": ["selection","sources","result"],
        "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
      }
    },
    "additionalProperties": false,
    "required": ["artifact_ref"]
  }
}
```

**模型调用**

```json
{"artifact_ref":"D4","view":"selection"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《旧河》追加稿的16:10 手改版。沿稿改写时保留未要求改动的手改。这里只是拟追加的部分。要核前文请另读原章，不要把两部分重复接入。作者圈定的是本次第一个文字段内的“船绳松了。”。只按 selected_text 核对选段，邻文供理解。本页已给出选段的全部内容。",
      "artifact_ref": "D4",
      "view": "selection",
      "material_kind": "delivery_original",
      "artifact_type": "prose_fragment",
      "title": "旧河",
      "mode": "append",
      "edit_source": {"label":"作者 16:10 提交的手改"},
      "decision_state": "pending",
      "segments": [{"ref":"t1","kind":"text","text":"她一回头。船绳松了。","selected_text":"船绳松了。"}]
    },
    "source_refs": [{"ref":"D4"}],
    "versions": {},
    "coverage": {"scope":"本次选段及邻文","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

#### 8.3.4 查看本次内部试稿的末尾

只需要接着写。应用核准这是同一运行及委托内可还原的试写，末尾原文仅证明该处实际内容。

**当次完整声明**

```json
{
  "name": "read_delivery",
  "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读本次未交付的内部试稿用 draft_ref。不能把它当成交付稿、正式正文或作者决定。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "draft_ref": {
        "type": "string",
        "enum": ["I1"],
        "description": "选择当前委托内可以读回的试稿。本次可读内部稿（数据）[{\"value\":\"I1\",\"label\":\"本次《灯下》内部试稿，未交付\"}]"
      },
      "view": {"type":"string","enum":["ending"],"description":"ending 只读这一版连续正文的结尾。"}
    },
    "additionalProperties": false,
    "required": ["draft_ref"]
  }
}
```

**模型调用**

```json
{"draft_ref":"I1","view":"ending"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "读到本次内部试稿《灯下》，尚未交给作者。读到内部试稿的实际末尾，前文尚未核齐。",
      "draft_ref": "I1",
      "title": "灯下",
      "material_kind": "internal_prose_page",
      "view": "ending",
      "segments": [{"ref":"t68","kind":"text","text":"门轴忽然响了一声。"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {"scope":"内部试稿末尾","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O4",
  "budget_after": null
}
```

#### 8.3.5 查看一份局部修改的真实前后对照

这份原件只保存交付时两处修改。不能用现在的正式正文倒推原句。

**当次完整声明**

```json
{
  "name": "read_delivery",
  "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n读参考稿不会切换底稿。恢复一处旧句时，先核对参考原句，再核对底稿上要改的范围。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D5","D6","D7","D8","D9"],
        "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D5\",\"label\":\"《家书》两处局部修改提案\"},{\"value\":\"D6\",\"label\":\"《风声》分段预览\"},{\"value\":\"D7\",\"label\":\"第一卷大纲，第二稿\"},{\"value\":\"D8\",\"label\":\"《过河》第一稿，已有正式结果\"},{\"value\":\"D9\",\"label\":\"作品概况提案\"}]"
      },
      "view": {"type":"string","enum":["sources","result"],"description":"sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"}
    },
    "additionalProperties": false,
    "oneOf": [
      {"required":["artifact_ref"],"properties":{"artifact_ref":{"enum":["D5"]},"view":{"enum":["sources","result"]}}},
      {"required":["artifact_ref"],"properties":{"artifact_ref":{"enum":["D6"]},"view":{"enum":["result"]}}},
      {"required":["artifact_ref"],"properties":{"artifact_ref":{"enum":["D7"]},"view":{"enum":["sources","result"]}}},
      {"required":["artifact_ref"],"properties":{"artifact_ref":{"enum":["D8"]},"view":{"enum":["sources","result"]}}},
      {"required":["artifact_ref"],"properties":{"artifact_ref":{"enum":["D9"]},"view":{"enum":["result"]}}}
    ]
  }
}
```

**模型调用**

```json
{"artifact_ref":"D5"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "这是交付时的局部改动对照。before 是当时原句，body 是拟改文字，不代表整章或现行正文。本页已给出两处改动的全部内容。",
      "artifact_ref": "D5",
      "artifact_type": "prose_fragment",
      "title": "家书",
      "decision_state": "pending",
      "mode": "replace_segments",
      "material_kind": "delivery_changes",
      "facts": [{"ref":"D5","data":{"items":[{"before":"我走了。","body":"我先走了。"},{"before":"纸上没有字。","body":"纸上只剩一个姓。"}]}}]
    },
    "source_refs": [{"ref":"D5"}],
    "versions": {},
    "coverage": {"scope":"本次两处改动对照","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O5",
  "budget_after": null
}
```

#### 8.3.6 同时有多份稿与续读标记，只接第二稿的下一页

接例 1。当前还留着另一份稿的取材续页标记。本例前页也在本次可用请求里，应用仍须合核两页。即便后读第二稿，也不改变例 2 指定的第三稿手改底稿。

**当次完整声明**

```json
{
  "name": "read_delivery",
  "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n读本次未交付的内部试稿用 draft_ref。不能把它当成交付稿、正式正文或作者决定。\nartifact_ref 和 draft_ref 只填一个。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n续读只传 cursor，原样使用这份稿、这一版和这类内容的 next_cursor。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D2"],
        "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"《归灯》第二稿，14:17 交付，连续正文\"}]"
      },
      "draft_ref": {
        "type": "string",
        "enum": ["I1"],
        "description": "选择当前委托内可以读回的试稿。本次可读内部稿（数据）[{\"value\":\"I1\",\"label\":\"本次《灯下》内部试稿，未交付\"}]"
      },
      "view": {
        "type": "string",
        "enum": ["ending","sources","result"],
        "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
      },
      "cursor": {
        "type": "string",
        "enum": ["C2","C8"],
        "description": "选择上页返回的续读标记，不再填稿件、版本或 view。本次可续读（数据）[{\"value\":\"C2\",\"label\":\"D2《归灯》第二稿，接读原文\"},{\"value\":\"C8\",\"label\":\"D8《过河》第一稿，接查历史取材\"}]"
      }
    },
    "additionalProperties": false,
    "oneOf": [
      {
        "required": ["artifact_ref"],
        "properties": {"artifact_ref":{"enum":["D2"]},"view":{"enum":["ending","sources","result"]}},
        "not": {"anyOf":[{"required":["draft_ref"]},{"required":["cursor"]}]}
      },
      {
        "required": ["draft_ref"],
        "properties": {"draft_ref":{"enum":["I1"]},"view":{"enum":["ending"]}},
        "not": {"anyOf":[{"required":["artifact_ref"]},{"required":["cursor"]}]}
      },
      {
        "required": ["cursor"],
        "properties": {"cursor":{"enum":["C2","C8"]}},
        "not": {"anyOf":[{"required":["artifact_ref"]},{"required":["draft_ref"]},{"required":["view"]}]}
      }
    ]
  }
}
```

**模型调用**

```json
{"cursor":"C2"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《归灯》第二稿的交付原文。本页已到第二稿正文末尾。是否读全还要核对前面的同版内容。",
      "artifact_ref": "D2",
      "artifact_type": "prose_fragment",
      "title": "归灯",
      "draft_number": 2,
      "decision_state": "pending",
      "material_kind": "delivery_original",
      "segments": [{"ref":"t2","kind":"text","text":"“明早还坐头班船吗？”儿子问。"}]
    },
    "source_refs": [{"ref":"D2"}],
    "versions": {},
    "coverage": {"scope":"第二稿正文第二页","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O6",
  "budget_after": null
}
```

#### 8.3.7 直接看交付稿结尾

与例 1、6 不同，本例只看末尾。末句相同不能证明前文都读过。

声明形状见 8.3.1。

**模型调用**

```json
{"artifact_ref":"D2","view":"ending"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《归灯》第二稿的交付原文。读到第二稿的实际末尾，前文尚未核齐。",
      "artifact_ref": "D2",
      "artifact_type": "prose_fragment",
      "title": "归灯",
      "draft_number": 2,
      "decision_state": "pending",
      "material_kind": "delivery_original",
      "view": "ending",
      "segments": [{"ref":"t2","kind":"text","text":"“明早还坐头班船吗？”儿子问。"}]
    },
    "source_refs": [{"ref":"D2"}],
    "versions": {},
    "coverage": {"scope":"第二稿正文末尾","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O7",
  "budget_after": null
}
```

#### 8.3.8 明确改回原始交付文字

作者明确要重新读第三稿的交付原文，与手改对照。两个版本共用交付身份，但题名和内容有别。

声明形状见 8.3.2。

**模型调用**

```json
{"artifact_ref":"D3","version_ref":"V30"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《归灯》第三稿的交付原文。这份稿直接修订自《归灯》第二稿。读前版不会把它选作当前底稿。本页已给出第三稿原文的全部内容。",
      "artifact_ref": "D3",
      "artifact_type": "prose_fragment",
      "title": "归灯",
      "draft_number": 3,
      "decision_state": "pending",
      "material_kind": "delivery_original",
      "version_ref": "V30",
      "revision_source": {"artifact_ref":"D2","draft_number":2},
      "segments": [
        {"ref":"t1","kind":"text","text":"父亲把信收进口袋。"},
        {"ref":"b1","kind":"line_break","text":"\n"},
        {"ref":"t2","kind":"text","text":"儿子望着河面。"}
      ]
    },
    "source_refs": [{"ref":"D3"}],
    "versions": {},
    "coverage": {"scope":"第三稿交付原文","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 8.3.9 分段预览

作者问上次怎么分了段。只能对照预览，不把它当作新的连续底稿。

声明形状见 8.3.5。

**模型调用**

```json
{"artifact_ref":"D6"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "这是交稿时的分段预览，只供核对排版，不可当成整稿重写的底稿。本页已给出分段预览的全部内容。",
      "artifact_ref": "D6",
      "title": "风声",
      "artifact_type": "prose_fragment",
      "decision_state": "pending",
      "mode": "format_only",
      "material_kind": "delivery_preview",
      "segments": [
        {"ref":"t1","kind":"text","text":"灯灭了。"},
        {"ref":"b1","kind":"line_break","text":"\n"},
        {"ref":"t2","kind":"text","text":"院子里有人。"}
      ]
    },
    "source_refs": [{"ref":"D6"}],
    "versions": {},
    "coverage": {"scope":"当时分段预览","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

#### 8.3.10 整卷大纲仍处于规划

读第二份整卷规划的实际层次，示例只含两章。不能据此声称正式章节已经建立，书里也未必已经发生相应情节。

声明形状见 8.3.5。

**模型调用**

```json
{"artifact_ref":"D7"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到第一卷大纲第二稿中两章规划的实际资料。按字段和层级核对，不把规划当成已经发生的情节。本页已给出这份卷稿的全部内容。",
      "artifact_ref": "D7",
      "title": "第一卷",
      "draft_number": 2,
      "artifact_type": "outline",
      "decision_state": "pending",
      "material_kind": "delivery_original",
      "facts": [{"ref":"D7","data":{"title":"追信","chapters":["儿子追到码头。","父亲在对岸等他。"]}}]
    },
    "source_refs": [{"ref":"D7"}],
    "versions": {},
    "coverage": {"scope":"整卷大纲","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 8.3.11 历史材料只核实一部分

只查写《过河》时登记过哪些材料。可核当次读章片段，另一条缺对应的历史依据。不能从这些记录断言某句话的唯一来历。

声明形状见 8.3.5。

**模型调用**

```json
{"artifact_ref":"D8","view":"sources"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "这是《过河》第一稿交付时登记的依据。沿用和本次新选按实际记录区分，不代表现在仍有效。现有记录无法区分沿用和新选。不要把全部依据都归到这次改动。另一条历史记录没有核实。只能说明下列有据片段，不能补猜缺失内容。",
      "artifact_ref": "D8",
      "view": "sources",
      "title": "过河",
      "sources": [
        {"kind":"chapter","source":"当时的第六章，交付所据历史片段","excerpt":"父亲赶上了末班船。","available":true},
        {"kind":"character","available":false}
      ]
    },
    "source_refs": [{"ref":"D8"}],
    "versions": {},
    "coverage": {"scope":"交付取材","reaches_end":true,"more":false},
    "omissions": ["一条人物资料缺少可核的历史片段"]
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 8.3.12 核手改后采用与后来正式变更

本例只问实际采用哪一版。正式章后来又修过。若还要核现在写了什么，再读该章。

声明形状见 8.3.5。

**模型调用**

```json
{"artifact_ref":"D8","view":"result"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "实际写入当时的第七章的是作者提交的手改版，不能用手改前的文字代替。该章后来又有正式修订。上面的交付或生效记录只说明当时情况。",
      "artifact_ref": "D8",
      "view": "result",
      "decision_state": "edited_accepted",
      "title": "过河",
      "adopted_effect": {"target":"写入时第七章","version":"作者提交的手改版"},
      "current_target": "现第七章，正文已有后续修订"
    },
    "source_refs": [{"ref":"D8"}],
    "versions": {},
    "coverage": {"scope":"这份稿的实际处置","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 8.3.13 别的操作已实现相同结果

作者直接保存作品简介，应用已核实这份旧提案的全部效果由那次真实保存实现。沿用已记录的状态及 fulfilled_by，不把它说成作者当时点选了旧提案。

声明形状见 8.3.5。

**模型调用**

```json
{"artifact_ref":"D9","view":"result"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "后来保存的作品概况已实现这份提案的全部效果。不能说作者采用了这份原稿，也不要重复办理。",
      "artifact_ref": "D9",
      "view": "result",
      "decision_state": "accepted",
      "fulfilled_by": "已核实的作品概况保存记录",
      "adopted_effect": {"target":"作品简介"}
    },
    "source_refs": [{"ref":"D9"}],
    "versions": {},
    "coverage": {"scope":"概况提案实际处置","reaches_end":true,"more":false},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 8.3.14 交付已保存，处置暂时无法证明

中断后先核实际处置。未获得正式结果，不替作者重交。

声明形状见 8.3.2。

**模型调用**

```json
{"artifact_ref":"D3","view":"result"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "尚未核实这份稿的实际处置。先查原回执和正式内容，不要重交或重做决定。",
      "artifact_ref": "D3",
      "view": "result",
      "title": "归灯"
    },
    "source_refs": [{"ref":"D3"}],
    "versions": {},
    "coverage": {"scope":"交付已核，正式处置待核","reaches_end":true,"more":false},
    "omissions": ["缺少可确认处置的业务回执"]
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

#### 8.3.15 内部试稿失去恢复条件

执行时已不能按原委托复原内部稿。没有创建新稿或自动退回别的底稿。

声明形状见 8.3.4。

**模型调用**

```json
{"draft_ref":"I1"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"read_delivery","summary":"本次无法恢复这份内部试稿。请核对原委托和试稿回执，不要当作已交稿。","error_code":"trial_unavailable"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次无法恢复这份内部试稿。请核对原委托和试稿回执，不要当作已交稿。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O15",
  "budget_after": null
}
```

#### 8.3.16 版本不再匹配

读取时已无法核实所指手改。不能据此推断作者刚修改了作品。

声明形状见 8.3.2。

**模型调用**

```json
{"artifact_ref":"D3","version_ref":"V31"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"read_delivery","summary":"未能核实《归灯》第三稿的指定版本。请核对所指原件和手改，这不证明原稿已经改变。","error_code":"stale_candidate_base"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未能核实《归灯》第三稿的指定版本。请核对所指原件和手改，这不证明原稿已经改变。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

#### 8.3.17 续页条件已失效

只回查同一份稿的材料。原来的来源条件已无法核实，不能选另一份稿继续。

声明形状见 8.3.6。

**模型调用**

```json
{"cursor":"C8"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "read_delivery",
      "summary": "本次无法沿原标记续读。请从指定原件和版本重新查，不要拼接异版内容。",
      "error_code": "delivery_cursor_unavailable"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次无法沿原标记续读。请从指定原件和版本重新查，不要拼接异版内容。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O17",
  "budget_after": null
}
```

#### 8.3.18 混入查稿参数

名称查找已迁往 25A。

声明形状见 8.3.1。

**模型调用**

```json
{"query":"归灯"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "read_delivery",
      "summary": "查找交付稿用 search_deliveries。已有原件引用时直接选稿读取。",
      "error_code": "invalid_tool_arguments"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "查找交付稿用 search_deliveries。已有原件引用时直接选稿读取。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O18",
  "budget_after": null
}
```

#### 8.3.19 拿其他稿的版本引用来读

V31 只属于 D3，不能和 D2 拼在一起。

声明形状见 8.3.2。

**模型调用**

```json
{"artifact_ref":"D2","version_ref":"V31"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"read_delivery","summary":"本次未读取。V31 不属于 D2，请按对应稿件选择版本。","error_code":"invalid_tool_arguments"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未读取。V31 不属于 D2，请按对应稿件选择版本。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O19",
  "budget_after": null
}
```

#### 8.3.20 已知有多版，漏选所指版本

已有两个实际可选版本。本次未读出内容，不默认其中任一版。

声明形状见 8.3.2。

**模型调用**

```json
{"artifact_ref":"D3"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "read_delivery",
      "summary": "《归灯》第三稿有多个版本，本次还没读到内容。请按本次可选版本确认所指，不要猜。",
      "error_code": "invalid_tool_arguments",
      "versions": [{"version_ref":"V30","label":"交付原文，14:25"},{"version_ref":"V31","label":"作者已提交手改，14:42"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "《归灯》第三稿有多个版本，本次还没读到内容。请按本次可选版本确认所指，不要猜。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O20",
  "budget_after": null
}
```

### 8.4 把读到的内容交给下一步

| 读到什么 | 接下来可以依据什么工作 |
|---|---|
| 真实末尾，前面没有全部读过 | 只说明这一版的结尾。原件可完整恢复且委托、目标和依赖有效时，按 18A 继续。需要更早的语境就补读 |
| 作者圈定的一句话及邻文 | 沿明确选区按 18B 改，应用保住两端和其他手改。邻文能说明牵连，不能扩大修改范围 |
| 只差一页就能读全 | 核同版续读入口及本次真实可用范围，再决定能否用 18C。不能把两次不同版本的页相加，也不能因前页已经不在本次请求里而仍声称可整体重写 |
| 历史局部稿或分段预览 | 如实展示当时差异。需核现行正文或做正式章排版时回 07，18D 仍只处理已核定范围内的正式章 |
| 正式采用后的历史原件 | 说明当时具体采用了什么。后续若提到同章现值，另核当前正文。撤销既有写入不能通过读旧稿或舍弃一份稿完成 |
| 同书其他会话的旧稿和历史材料 | 保留来路，只用被授权的内容。不能借此读原会话私有消息、沿用旧材料资格或取得旧授权 |
| 决定结果未知 | 先查真实处置、原交付和当前正式落点。缺哪一环就说清哪一环，不把“再试一次正式写入”当作查询 |

未交付的内部稿继续受当前实际范围限制，25B 不为它建立历史库存。寻稿仍按 [25A](#search-delivery-examples)，正式确认和处置沿 23B、27A、27B 各自的真实入口。作者已确认工具级指令整体定稿，实施、迁移和真实桌面验收见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#delivery-read-review)。

<a id="verbatim-examples"></a>

## 9. 26 原样登记作者内容 · 生产对照与工具级指令样例（2026-12-28 作者按方案 C 整体定稿）

[基础原文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content) · [动态说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#verbatim-options) · [选字及参数](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#verbatim-parameters) · [四类去向](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#verbatim-targets) · [反馈](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#verbatim-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#verbatim-review)

### 9.1 一封信在书里起什么作用

作者给出“娘，我到渡口了。灯替我留着。”时，要先分清所要的结果。这封信可能只是创作参考，可能是一封要照录的信，可能是要主人公改口说出来的一句假话。字面相同，读者得到的信息却不同。按[全书方向](../00-vision-and-engineering-roadmap.md#whole-book-navigation)和[语义协作](../00-vision-and-engineering-roadmap.md#L178-L182)，主创可以指出这封信若在母亲收信之前出现，读者会先于她得知消息。作者要求原样保留时不为了消除疑点改字。即使信已经进入正文，也不能仅凭写信人的说法把“确实到过渡口”记成全书客观事实。

| 作者的真实要求 | 处理方式 |
|---|---|
| “你觉得这封信是不是太直白？” | 先作文学判断，不交原文稿 |
| “大意照这个来，写得像少年给母亲的信。” | 用相应创作工具写稿，不声称保留了每个字 |
| “把下面这封信原样放到第五章末尾，先让我看。” | 第五章位置和末尾已核后，以 26 交拟追加稿。原章未改变，不重复发确认题 |
| “把我上一条消息里的信按原文正式放进去。” | 取当前真实要求，核上一条确为完整作者原文。交付后对真实原件核同句授权资格。只在正式回执成立后说明入书 |
| “把我两次说的几句都整理进小传。” | 先分清整理还是分别保留原句。常规按 10B 处理，不把两条消息拼成一份连续的作者原文。不能保真的部分要说明 |
| “信一字不改，收信人的反应你写。” | 单一混合稿应由相应创作工具交出，信件范围沿原文保真要求处理。未落实混合保真能力之前不能假定已能自动嵌入或取得整份授权 |
| “这段是船夫在吹牛，以后不要写成事实。” | 作为创作取舍判断适用范围。不能将吹嘘登记为世界规则或剧情事实。明确长期决定沿 21 |
| “把刚才那份手改稿定下来。” | 沿 25B 核对已提交手改和真实授权，直接办理已明确的正式决定。不要借 26 再建一稿 |

### 9.2 现状、样本和已定调整

[第七组已定分工](#delivery-proposal)保留一个原文交付入口。已有的[原文来源及连续性要求](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L584-L596)和[原话同句授权例外](../contracts/VS-04-adoption-boundary-contract-pack.md#L117)继续成立。下表核对基线 `e24314b7`。

| 生产路径 | 实际作用和限制 | 已定调整 |
|---|---|---|
| [v11 声明](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L8-L131)及[当次正文分支](../../../apps/novel_application/lib/novel_application/prose_input.ex#L104-L150) | 五项顶层字段均必填。正文模式和目标按已有正文资格收窄，未取得所需位置或版本时不能登记正文，其他类型仍可用 | 用一次真实去向选择承接类别、位置、范围和版本。保持一个工具，不按四种资料另建四套性质相同的复制工具 |
| [作者输入](../../../apps/novel_application/lib/novel_application/author_input.ex#L7-L60)、[当前及历史供应](../../../apps/novel_application/lib/novel_application/session_history.ex#L902-L1020)及[取字与登记依据](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L133-L220) | 当前真实要求与内容来源可不同。历史发言须从同书同会话完整回读，核实本次可见内容与持久原文，排除仅本次试读输入。当前仍需指令引文和长来源引用 | 保留要求来源的显式选择，应用核相应原话和真实范围。引用来自已提交消息及实际可定位的片段，既非按语义推断的同意，也不是预先获取正式授权 |
| [原文选择](../../../apps/novel_domain/lib/novel_domain/author_selection.ex#L11-L71)和[领域原样取字](../../../apps/novel_domain/lib/novel_domain/author_literal.ex#L7-L111) | 支持整条、行范围、逐字引文、重复次序和有效字节区间。局部正文的操作位置与替换文字分两组，按次序配对 | 将已知位置交给应用，通过 ref、连续首尾、唯一原词和独立整条取字。局部正文一处只填一项，原稿位置和新文字一起给。重句仅返回确实命中的原位置和邻文，原消息保持完整 |
| [人物](../../../apps/novel_application/lib/novel_application/character_proposal.ex#L40-L112)、[设定](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1589-L1651)、[概况](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L4-L23) | 文字与业务分类分开。人物已有目标修订与新增不同。原文入口未提供普通人物首次补传的全部参数。现行设定完整替换只适用于世界规则。概况标签与设定标签的实发及消费差异见 [BUG-035](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#bug-035) | 按目标限制可选字段。已知人物的真实身份和必要依据沿原业务核，未能保全时不能按新人办。后续新字段须由相应领域本身支持才开放。概况标签只取一段文字，设定标签逐项选取 |
| [实际防重及交付](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1854-L1949)、[原件身份](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1428-L1480)、[正式处置](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L876-L961)和[来源复核](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1387-L1402) | 应用核登记来源、字段路径和真实目标。原件附原文字节范围与出处，创建原件与批准该件分两步。普通问答不产生正式写入权。现行 26 无随稿确认字段 | 维持交付与批准分开。原样交稿后已有明确授权才用 27A。仍需作者亲选时沿 23B。重复提交、旧目标失效、未办与结果未知分别说明。正式写入后的回读和维护沿原业务，不能只依赖助手终答 |

**同书实发复核。** 沿[本组证据口径](#delivery-evidence)按同一运行和调用编号核本机实际请求。2,775 条物理请求中 2,632 条提供 `register_author_content`，40 次调用均在 12 月 24 日，均能配到后继请求的回执。18 次实际交付中 8 次人物、8 次设定、2 次概况。22 次退回含 14 次无效选段、4 次重复引文、3 次参数不合格、1 次把整条登记要求包含在内容内。这个窗口没有正文原文登记调用，不能据此估算日常使用率、正文登记效果或正式入书次数。40 次中 39 次的登记要求和待取原文指向同一条作者消息。这能说明分开表达“哪句是要求、哪段是正文”的必要性，不能据此推定所有委托都来自同一条发言。

- 按 `log/llm-calls/dev/2026-12-24.jsonl` 的原始行号与每次工具所指的作者消息复核，不拿最后一条 user 角色的应用数据当原话。第 11 行概况两个字段各带 source_ref 被拒。第 15、32 行有重复引文。第 34–36 行用整条发言填姓名等资料，先有形状错误，再触发指令混入的拒绝。
- 14 次无效选择中，第 33、42、43 行共 6 次把只出现一次的姓名选成第二或第三处。第 37、40、41 行共 6 次所选姓名夹有边缘空白，整行选择会保留行尾分隔。第 44 行 2 次手填字节范围切开字符。这里核实了不满足条件的具体选择，不将所有拒绝都归因于系统。保留[作者后来对逐字入档的纠偏](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3679-L3681)，避免把恢复设定的特殊操作变成每次创作的流程。
- [第六轮 B 的正文正反例](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3106-L3109)另有真实原文首章。实际内容只有五行，模型两次填第 3 到 7 行失败，后来按引文交出原稿，下一条授权后正式回读原文一致。保留原位置机制和精确复制，减少模型自己计算范围。旧资料没有证明新声明生效，未重建历史验收环境。

| 方案 | 取舍 |
|---|---|
| A 保留旧五项输入 | 已有适配较多，但模型仍要对齐多层目标、重复来源及两组局部修改参数 |
| B 只让模型交文字和用途 | 表面最短。模型重录改变引号、空行时无法履行原样承诺，把定位交给应用猜也会混淆要求和内容 |
| **C 已定，明确选要求、目标和原文** | 模型判断意图，应用沿被选的真实来源复制。多条可用来源才需要多选一步。代价是要把来源、选段和目标准确供给，按现有业务约束核实，不靠文字相似或推测填补缺口 |

### 9.3 七份动态声明与二十组调用回执

以下均为拟发样例。原始作者消息与正式作品由原有渠道提供。R、A、P、T、D、O 依次表示要求来源、原文消息、该消息中的实际范围、业务去向、交付和观察引用，t 是已读正文片段。字母和序号只为演示，实际只选应用提供的原值。前七例给完整声明。示例只有本次列出的目标和范围，不根据消息用词自动过滤其他合法分支。独立示例不合并为同一串实际提交，只有明确关联时才沿原回执办理。

#### 9.3.1 本条消息的信件，保留中间空行

作者提交如下原文。要求在首行，P1 和 P2 标明实际起止，应用保留两行之间的空行。示例原消息含 CRLF，文档展示换行，下面同时列出应取的精确字符串。作者只要先看。

> 把下面的信原样接在第五章末尾，先给我看。
> 娘，我到渡口了。
>
> 灯替我留着。

应取 `娘，我到渡口了。\r\n\r\n灯替我留着。`，不含第一行及其分隔。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n有符合要求的片段就选 ref。连取几段时另选末段 end_ref，保留中间的原字、空行和换行。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n按所列范围选正文去向。原位置不可用时先核对，不能改投其他章节。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R1"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R1\",\"label\":\"把下面的信原样接在第五章末尾，先给我看。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T1"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T1\",\"label\":\"追加到第五章《归灯》末尾，默认另起一段\"}]"
      },
      "source_fields": {
        "type": "object",
        "properties": {
          "body": {
            "oneOf": [
              {
                "type": "object",
                "properties": {
                  "ref": {"type":"string","enum":["P1","P2"],"description":"选这处作者原文，连取时选起点。"},
                  "end_ref": {"type":"string","enum":["P2"],"description":"只在连取时填同一发言中最后一段的引用，包含末段和中间分隔。"}
                },
                "required": ["ref"],
                "additionalProperties": false,
                "anyOf": [{"not":{"required":["end_ref"]}},{"properties":{"ref":{"enum":["P1"]}}}]
              },
              {
                "type": "object",
                "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                "required": ["quote"],
                "additionalProperties": false
              }
            ],
            "description": "选择这一份要原样交出的正文。只追加时只选新增文字。"
          }
        },
        "required": ["body"],
        "additionalProperties": false,
        "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P1\",\"label\":\"第 2 行原字“娘，我到渡口了。”（不含行尾分隔）\"},{\"value\":\"P2\",\"label\":\"第 4 行原字“灯替我留着。”（原文到此结束）\"}]",
        "minProperties": 1
      },
      "join": {
        "type": "string",
        "enum": ["paragraph","inline"],
        "description": "paragraph 另起一段，inline 紧接原句。没有特别要求时按已说明的接法，不重复加换行。"
      }
    },
    "required": ["request_ref","target","source_fields"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"request_ref":"R1","target":"T1","source_fields":{"body":{"ref":"P1","end_ref":"P2"}}}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付信件原文稿，拟在第五章《归灯》末尾另起一段追加。本次没有写入正式作品。原文取自本次发言的第 2 至 4 行。原章其他内容保持原样。已交给作者查看，没有发起确认。无需为交稿再问一次。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D1",
      "target": "T1",
      "selected": {"body":{"ref":"P1","end_ref":"P2"}},
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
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

#### 9.3.2 当前要求指定早先原文，并明确直接入书

本次要求已经核实，旧消息 A1 是作者单独提交的一封信，A2 是补记。只取 A1。此处只展示 26 的实际结果，是否能沿 27A 办理还要核本次授权、所指和回执。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n本次的登记要求和要复制的文字可以来自不同发言。选一条完整的内容来源，本次所有取字都沿用它。\n旧消息只提供原文。是否现在要登记、用在哪里，按本次作者要求判断。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n整条发言都是作者要收录的内容时，才用 whole=true。含登记要求的发言不能整条收录。\n按所列范围选正文去向。原位置不可用时先核对，不能改投其他章节。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R2"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R2\",\"label\":\"昨天那封信，一字不改接到第五章末尾，直接入书。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T1"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T1\",\"label\":\"追加到第五章《归灯》末尾，默认另起一段\"}]"
      },
      "author_content_source_ref": {
        "type": "string",
        "enum": ["A1","A2"],
        "description": "选择实际要复制的那条作者发言。不能在不同字段里换来源。本次可选原文（数据）[{\"value\":\"A1\",\"label\":\"昨日作者单独发出的整封信\"},{\"value\":\"A2\",\"label\":\"昨日另一条作者发言，寄信人的补记\"}]"
      },
      "source_fields": {
        "type": "object",
        "properties": {
          "body": {
            "oneOf": [
              {
                "type": "object",
                "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                "required": ["quote"],
                "additionalProperties": false
              },
              {
                "type": "object",
                "properties": {"whole":{"type":"boolean","enum":[true],"description":"整条独立原文全部照录时填 true。"}},
                "required": ["whole"],
                "additionalProperties": false
              }
            ],
            "description": "选择这一份要原样交出的正文。只追加时只选新增文字。"
          }
        },
        "required": ["body"],
        "additionalProperties": false,
        "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。",
        "minProperties": 1
      }
    },
    "required": ["request_ref","target","author_content_source_ref","source_fields"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"request_ref":"R2","target":"T1","author_content_source_ref":"A1","source_fields":{"body":{"whole":true}}}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付整封信，拟追加至第五章末尾。本次没有写入正式作品。原文取自昨日作者发言 A1的全文。补记和已有正文保持原样。若作者已明确要求正式写入，只对本次授权的确切原件办理。确需作者现在决定时才请求正式确认。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D2",
      "target": "T1",
      "selected": {"author_content_source_ref":"A1","body":{"whole":true}},
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D2"}],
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

#### 9.3.3 同一正文稿一次替换两处

t8 和 t19 是同版已读的原稿片段，P3 与 P4 是作者提供的新原文。两处分别换成“别回头。”和“船已走了。”，不重交其他段落。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n有符合要求的片段就选 ref，不要重抄。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n按所列范围选正文去向。原位置不可用时先核对，不能改投其他章节。\n每个修改点把原来的位置和作者给的新文字配在一起。原稿片段用来选位置，作者原话用来取字。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R3"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R3\",\"label\":\"第六章这两处对白按下面两句依次原样替换，别的不要动。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T3"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T3\",\"label\":\"第六章《雨夜》已读正文，按原位置局部修改\"}]"
      },
      "source_fields": {
        "type": "object",
        "properties": {
          "items": {
            "type": "array",
            "items": {
              "type": "object",
              "properties": {
                "ref": {
                  "type": "string",
                  "enum": ["t8","t19"],
                  "description": "选已读原稿中要改的片段。连续替换选起点，插入选相邻片段。本次可用位置（数据）[{\"value\":\"t8\",\"label\":\"门口的对白，快回去。\"},{\"value\":\"t19\",\"label\":\"末句，船快开了。\"}]"
                },
                "end_ref": {"type":"string","enum":["t8","t19"],"description":"只在替换多个连续片段时选末片，含中间的文字和换行。"},
                "operation": {
                  "type": "string",
                  "enum": ["replace_text","replace_range"],
                  "description": "replace_text 只换一片无换行的文字，单片时可省略。replace_range 替换一个连续范围，跨片或改变分隔时明确选它。"
                },
                "body": {
                  "oneOf": [
                    {
                      "type": "object",
                      "properties": {"ref":{"type":"string","enum":["P3","P4"],"description":"选这处作者原文，连取时选起点。"}},
                      "required": ["ref"],
                      "additionalProperties": false
                    },
                    {
                      "type": "object",
                      "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                      "required": ["quote"],
                      "additionalProperties": false
                    }
                  ],
                  "description": "只选要放到这处的作者原文。需要保留的字和分隔必须在允许范围内准确对应。"
                }
              },
              "required": ["ref","body"],
              "additionalProperties": false,
              "anyOf": [
                {"not":{"required":["end_ref"]}},
                {"required":["operation"],"properties":{"operation":{"enum":["replace_range"]}}}
              ]
            },
            "minItems": 1,
            "uniqueItems": true,
            "description": "同一版上每一处局部修改列一项。各项指向改前位置，不能重叠。"
          }
        },
        "required": ["items"],
        "additionalProperties": false,
        "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P3\",\"label\":\"第一句替换文字，别回头。\"},{\"value\":\"P4\",\"label\":\"第二句替换文字，船已走了。\"}]",
        "minProperties": 1
      }
    },
    "required": ["request_ref","target","source_fields"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "request_ref": "R3",
  "target": "T3",
  "source_fields": {"items":[{"ref":"t8","body":{"ref":"P3"}},{"ref":"t19","body":{"ref":"P4"}}]}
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
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付《雨夜》局部稿，拟替换第六章所指的两句。本次没有写入正式作品。同一份稿包含2处修改。请按所列位置与原文逐项核对。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D3",
      "target": "T3",
      "selected": {"items":[{"ref":"t8","body":{"ref":"P3"}},{"ref":"t19","body":{"ref":"P4"}}]},
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D3"}],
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

#### 9.3.4 同名重复，按出现位置选一处

来源里两次出现沈青。应用依据已核实的原字提供位置和邻文。选姓名栏 P5，不用再猜在全文出现第几次。作者还明确指定了主角，叙事角色按分类处理。同条发言另有沈望的独立要求，按例 13 单独办理。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n有符合要求的片段就选 ref，不要重抄。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n核对新人物还是已有身份。同名未分清先查人物。只登记作者给出的资料，不补经历、角色或别名。\n按返回的字段和原文位置修正。不要试猜次数、行号或字节位置，不扩大要保留的范围。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R4","R8"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R4\",\"label\":\"另建人物，姓名、身份、别名和小传照原文登记。沈青是主角。\"},{\"value\":\"R8\",\"label\":\"沈望也按下方这行“身份”原样登记，其他内容保留。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T4","T5"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T4\",\"label\":\"为独立新人交一份资料稿\"},{\"value\":\"T5\",\"label\":\"修订已读人物沈望的资料，仅改变选定项目\"}]"
      },
      "source_fields": {"type":"object","description":"只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。"},
      "narrative_role": {
        "type": "string",
        "enum": ["PROTAGONIST","ANTAGONIST","SUPPORTING","MINOR","ENSEMBLE_POV"],
        "description": "仅在作者明确指定叙事角色时选对应项。未定就省略。本次可选角色（数据）[{\"value\":\"PROTAGONIST\",\"label\":\"主角\"},{\"value\":\"ANTAGONIST\",\"label\":\"反派\"},{\"value\":\"SUPPORTING\",\"label\":\"配角\"},{\"value\":\"MINOR\",\"label\":\"次要人物\"},{\"value\":\"ENSEMBLE_POV\",\"label\":\"群像视角人物\"}]"
      }
    },
    "required": ["request_ref","target","source_fields"],
    "additionalProperties": false,
    "oneOf": [
      {
        "properties": {
          "target": {"enum":["T4"]},
          "source_fields": {
            "type": "object",
            "properties": {
              "name": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择作者给出的姓名或稳定称呼。"
              },
              "role": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择作者写出的身份、职业或职责。"
              },
              "summary": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择要原样保留的小传全文，不能拿补充的一句覆盖整份旧传。"
              },
              "aliases": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "items": {
                  "oneOf": [
                    {
                      "type": "object",
                      "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                      "required": ["ref"],
                      "additionalProperties": false
                    },
                    {
                      "type": "object",
                      "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                      "required": ["quote"],
                      "additionalProperties": false
                    }
                  ],
                  "description": "逐个选择姓名以外的长期别名。只列本次明确新增的别名，保留其他别名。"
                },
                "description": "逐个选择姓名以外的长期别名。只列本次明确新增的别名，保留其他别名。"
              }
            },
            "required": ["name"],
            "additionalProperties": false,
            "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P5\",\"label\":\"姓名栏的沈青\"},{\"value\":\"P6\",\"label\":\"“沈青是主角”里的沈青\"},{\"value\":\"P7\",\"label\":\"身份栏的渡口账房\"},{\"value\":\"P8\",\"label\":\"别名栏的阿青\"},{\"value\":\"P9\",\"label\":\"小传全文，她替父亲保管那本旧账。\"}]",
            "minProperties": 1
          }
        }
      },
      {
        "properties": {
          "target": {"enum":["T5"]},
          "source_fields": {
            "type": "object",
            "properties": {
              "name": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择作者给出的姓名或稳定称呼。"
              },
              "role": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择作者写出的身份、职业或职责。"
              },
              "summary": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择要原样保留的小传全文，不能拿补充的一句覆盖整份旧传。"
              },
              "aliases": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "items": {
                  "oneOf": [
                    {
                      "type": "object",
                      "properties": {"ref":{"type":"string","enum":["P5","P6","P7","P8","P9"],"description":"选这处作者原文，连取时选起点。"}},
                      "required": ["ref"],
                      "additionalProperties": false
                    },
                    {
                      "type": "object",
                      "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                      "required": ["quote"],
                      "additionalProperties": false
                    }
                  ],
                  "description": "逐个选择姓名以外的长期别名。只列本次明确新增的别名，保留其他别名。"
                },
                "description": "逐个选择姓名以外的长期别名。只列本次明确新增的别名，保留其他别名。"
              }
            },
            "additionalProperties": false,
            "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P5\",\"label\":\"姓名栏的沈青\"},{\"value\":\"P6\",\"label\":\"“沈青是主角”里的沈青\"},{\"value\":\"P7\",\"label\":\"身份栏的渡口账房\"},{\"value\":\"P8\",\"label\":\"别名栏的阿青\"},{\"value\":\"P9\",\"label\":\"小传全文，她替父亲保管那本旧账。\"}]",
            "minProperties": 1
          }
        }
      }
    ]
  }
}
```

**模型调用**

```json
{
  "request_ref": "R4",
  "target": "T4",
  "narrative_role": "PROTAGONIST",
  "source_fields": {"name":{"ref":"P5"},"role":{"ref":"P7"},"aliases":[{"ref":"P8"}],"summary":{"ref":"P9"}}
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
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付沈青人物稿，拟新增独立人物沈青。本次没有写入正式作品。原文取自本次发言的姓名、身份、别名和小传。其他人物资料保持原样。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D4",
      "target": "T4",
      "selected": {"name":{"ref":"P5"},"role":{"ref":"P7"},"aliases":[{"ref":"P8"}],"summary":{"ref":"P9"}},
      "production_write_performed": false,
      "narrative_role": "PROTAGONIST"
    },
    "source_refs": [{"ref":"D4"}],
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

#### 9.3.5 替换已有世界规则，保留题名和标签

作者明确要求用完整条文替换已读的《夜渡》规则。原条文与新条文不同。P10 包含“持驿符者除外”，不能漏掉例外。即使同时有新增入口也必须选择已有规则。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n有符合要求的片段就选 ref，不要重抄。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n按作者指定的用途选目标。台词、传闻和猜想不能直接当作已确认的事实。\n替换时选原规则和作者给出的完整新条文，沿用原标题和标签。只说改一个词时不要擅自补写整条。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R5"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R5\",\"label\":\"《夜渡》原规则换成下面这一整条，原样登记，先看稿。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T6","T7"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T6\",\"label\":\"新建一条全书世界规则\"},{\"value\":\"T7\",\"label\":\"整条替换本书已读的《夜渡》规则，保留题名和标签\"}]"
      },
      "source_fields": {"type":"object","description":"只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。"}
    },
    "required": ["request_ref","target","source_fields"],
    "additionalProperties": false,
    "oneOf": [
      {
        "properties": {
          "target": {"enum":["T6"]},
          "source_fields": {
            "type": "object",
            "properties": {
              "title": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P10"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择这条资料的题名。"
              },
              "content": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P10"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择完整的设定、规则或剧情资料原文，保留条件和例外。"
              },
              "tags": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "items": {
                  "oneOf": [
                    {
                      "type": "object",
                      "properties": {"ref":{"type":"string","enum":["P10"],"description":"选这处作者原文，连取时选起点。"}},
                      "required": ["ref"],
                      "additionalProperties": false
                    },
                    {
                      "type": "object",
                      "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                      "required": ["quote"],
                      "additionalProperties": false
                    }
                  ],
                  "description": "逐个选择作者指定的资料标签，不从正文自行提炼。"
                },
                "description": "逐个选择作者指定的资料标签，不从正文自行提炼。"
              }
            },
            "required": ["content"],
            "additionalProperties": false,
            "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P10\",\"label\":\"新条文，日落后禁渡，持驿符者除外。\"}]",
            "minProperties": 1
          }
        }
      },
      {
        "properties": {
          "target": {"enum":["T7"]},
          "source_fields": {
            "type": "object",
            "properties": {
              "content": {
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {"ref":{"type":"string","enum":["P10"],"description":"选这处作者原文，连取时选起点。"}},
                    "required": ["ref"],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                    "required": ["quote"],
                    "additionalProperties": false
                  }
                ],
                "description": "选择完整的设定、规则或剧情资料原文，保留条件和例外。"
              }
            },
            "required": ["content"],
            "additionalProperties": false,
            "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P10\",\"label\":\"新条文，日落后禁渡，持驿符者除外。\"}]",
            "minProperties": 1
          }
        }
      }
    ]
  }
}
```

**模型调用**

```json
{"request_ref":"R5","target":"T7","source_fields":{"content":{"ref":"P10"}}}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付《夜渡》替换稿，拟替换原规则的完整条文。本次没有写入正式作品。原文取自本次发言的整条新规则。原标题和标签保持原样。已交给作者查看，没有发起确认。无需为交稿再问一次。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D5",
      "target": "T7",
      "selected": {"content":{"ref":"P10"}},
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D5"}],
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

#### 9.3.6 概况字段逐一取原字

作者的内容为“书名 归灯，标签 亲情、悬疑，简介 一封家书，两代人的秘密。预计卷数 3”。字段均能唯一定位。概况 tags 保留一段原字。数字来源保留字符 3，正式字段沿原约束取整数。该分支须先修复 BUG-035。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n只选本次指定的概况字段。不换算数字，不拆写标签，不填“待定”占位。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R6"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R6\",\"label\":\"书名、标签、简介、预计卷数按下面的原文登记。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T8"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T8\",\"label\":\"更新本书作品概况，未提到的字段保持原样\"}]"
      },
      "source_fields": {
        "type": "object",
        "properties": {
          "title": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的书名原文。"
          },
          "genre": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的题材或类型原文。"
          },
          "core_selling_point": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的核心卖点原文。"
          },
          "premise": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的故事前提原文。"
          },
          "theme": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的主题原文。"
          },
          "main_goal": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的全书目标原文。"
          },
          "target_reader": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的目标读者原文。"
          },
          "tone_preference": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的整体基调原文。"
          },
          "style_summary": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的总体文风原文。"
          },
          "reader_blurb": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的读者简介原文。"
          },
          "tags": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者给出的整段标签文字，保留顺序和分隔。"
          },
          "serial_form": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选择作者写出的连载形态原文，不能用平台名代替。"
          },
          "planned_volumes": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选表示预计卷数的完整十进制正整数原字，不含单位。"
          },
          "target_length": {
            "type": "object",
            "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
            "required": ["quote"],
            "additionalProperties": false,
            "description": "选以字计的目标篇幅的完整十进制正整数原字，不含单位。"
          }
        },
        "additionalProperties": false,
        "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。",
        "minProperties": 1
      }
    },
    "required": ["request_ref","target","source_fields"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{
  "request_ref": "R6",
  "target": "T8",
  "source_fields": {
    "title": {"quote":"归灯"},
    "tags": {"quote":"亲情、悬疑"},
    "reader_blurb": {"quote":"一封家书，两代人的秘密。"},
    "planned_volumes": {"quote":"3"}
  }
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
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付《归灯》作品概况稿，拟只更新书名、标签、读者简介及预计卷数。本次没有写入正式作品。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D6",
      "target": "T8",
      "selected": {"fields":["title","tags","reader_blurb","planned_volumes"]},
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D6"}],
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

#### 9.3.7 新章标题和正文一起交出

本书空书开篇位置已核实，作者在同条消息分别给出标题和原文。实际交付一份新章原文稿，不先建空章。

**当次完整声明**

```json
{
  "name": "propose_verbatim_content",
  "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n有符合要求的片段就选 ref，不要重抄。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n按所列范围选正文去向。原位置不可用时先核对，不能改投其他章节。\n只需在新写或改写中保留几句时，沿相应创作工具交完整稿。不要再把这几句单独交一次。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
  "input_schema": {
    "type": "object",
    "properties": {
      "request_ref": {
        "type": "string",
        "enum": ["R7"],
        "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R7\",\"label\":\"按下面原文交第一章，章名也照用，先给我看。\"}]"
      },
      "target": {
        "type": "string",
        "enum": ["T9"],
        "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T9\",\"label\":\"已核开篇位置，拟写第一章，需原样取章名和正文\"}]"
      },
      "source_fields": {
        "type": "object",
        "properties": {
          "chapter_title": {
            "oneOf": [
              {
                "type": "object",
                "properties": {"ref":{"type":"string","enum":["P11","P12"],"description":"选这处作者原文，连取时选起点。"}},
                "required": ["ref"],
                "additionalProperties": false
              },
              {
                "type": "object",
                "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                "required": ["quote"],
                "additionalProperties": false
              }
            ],
            "description": "选择作者明确给新章的题名，沿用已定题名时省略。"
          },
          "body": {
            "oneOf": [
              {
                "type": "object",
                "properties": {"ref":{"type":"string","enum":["P11","P12"],"description":"选这处作者原文，连取时选起点。"}},
                "required": ["ref"],
                "additionalProperties": false
              },
              {
                "type": "object",
                "properties": {"quote":{"type":"string","minLength":1,"description":"填写一处能唯一定位的连续原字，不增删空格、标点或引号。"}},
                "required": ["quote"],
                "additionalProperties": false
              }
            ],
            "description": "选择这一份要原样交出的正文。只追加时只选新增文字。"
          }
        },
        "required": ["chapter_title","body"],
        "additionalProperties": false,
        "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P11\",\"label\":\"作者所给章名，过河\"},{\"value\":\"P12\",\"label\":\"开篇原文，河面上没有船。\"}]",
        "minProperties": 1
      }
    },
    "required": ["request_ref","target","source_fields"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"request_ref":"R7","target":"T9","source_fields":{"chapter_title":{"ref":"P11"},"body":{"ref":"P12"}}}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付《过河》原文稿，拟作为第一章正文。本次没有写入正式作品。这是拟建位置，尚未因此建立正式章节。已交给作者查看，没有发起确认。无需为交稿再问一次。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D7",
      "target": "T9",
      "selected": {"chapter_title":{"ref":"P11"},"body":{"ref":"P12"}},
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D7"}],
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

#### 9.3.8 重句定位失败后，只纠正选项

这里演示仍使用 quote 的歧义回执。姓名原字有两处，未交人物稿。保留其他选择，按邻文改成例 4 的 P5 再提交。不要将姓名扩成‘沈青是主角’。

声明形状见 9.3.4。

**模型调用**

```json
{
  "request_ref": "R4",
  "target": "T4",
  "narrative_role": "PROTAGONIST",
  "source_fields": {"name":{"quote":"沈青"},"role":{"ref":"P7"},"aliases":[{"ref":"P8"}],"summary":{"ref":"P9"}}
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
      "tool": "propose_verbatim_content",
      "summary": "未交稿。姓名有多处相同原文，请按前后文选对应引用。候选位置（数据）P5 姓名栏，P6 角色说明。",
      "status": "not_done",
      "error_code": "ambiguous_author_selection",
      "errors": [{"path":["source_fields","name"],"choices":["P5","P6"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。姓名有多处相同原文，请按前后文选对应引用。候选位置（数据）P5 姓名栏，P6 角色说明。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O8",
  "budget_after": null
}
```

#### 9.3.9 同一来源重复提交

原提交已经形成 D1。应用按真实来源、选段、目标和原有回执复核并返回原引用。

声明形状见 9.3.1。

**模型调用**

```json
{"request_ref":"R1","target":"T1","source_fields":{"body":{"ref":"P1","end_ref":"P2"}}}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "这份原文和目标已有对应原件D1，没有重复交稿。请核对实际版本和处置结果。",
      "status": "reused",
      "origin": "author_verbatim",
      "artifact_ref": "D1",
      "target": "T1",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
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

#### 9.3.10 同一发言不能整条收录

同一发言既有指令又有作品内容。whole 分支不提供。

声明形状见 9.3.1。

**模型调用**

```json
{"request_ref":"R1","target":"T1","source_fields":{"body":{"whole":true}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。正文含登记要求。请只选要进作品的原文，保留作者指定的标点和换行。",
      "status": "not_done",
      "error_code": "instruction_in_content",
      "errors": [{"path":["source_fields","body"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。正文含登记要求。请只选要进作品的原文，保留作者指定的标点和换行。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 9.3.11 原始要求与作品范围重叠

原文中确实有这一整句，但它是要求，不能把它当信件内容交稿。

声明形状见 9.3.1。

**模型调用**

```json
{"request_ref":"R1","target":"T1","source_fields":{"body":{"quote":"把下面的信原样接在第五章末尾，先给我看。"}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。正文含登记要求。请只选要进作品的原文，保留作者指定的标点和换行。",
      "status": "not_done",
      "error_code": "instruction_in_content",
      "errors": [{"path":["source_fields","body"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。正文含登记要求。请只选要进作品的原文，保留作者指定的标点和换行。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 9.3.12 目标版本变化

当前版本发生变化，先读回这条规则。仍是这条原文，不能自行改为新增。

声明形状见 9.3.5。

**模型调用**

```json
{"request_ref":"R5","target":"T7","source_fields":{"content":{"ref":"P10"}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。《夜渡》规则当前无法按这一版办理。请先核对当前条文。不要换目标或扩大修改。",
      "status": "not_done",
      "error_code": "setting_revision_source_required",
      "errors": [{"path":["target"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。《夜渡》规则当前无法按这一版办理。请先核对当前条文。不要换目标或扩大修改。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 9.3.13 同一人物原文已是现值

同一条发言还有单独的 R8。沈望的身份与 P7 文字相同，只报告无变化，不新建同名人物。

声明形状见 9.3.4。

**模型调用**

```json
{"request_ref":"R8","target":"T5","source_fields":{"role":{"ref":"P7"}}}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "沈望的身份已是该内容，本次没有产生新稿或新的正式写入。",
      "status": "no_change",
      "target": "T5",
      "production_write_performed": false
    },
    "source_refs": [],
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

#### 9.3.14 局部两处冲突

模型误把两句都指定到 t8。两处要组成同一项，不能只提交其中一句。

声明形状见 9.3.3。

**模型调用**

```json
{
  "request_ref": "R3",
  "target": "T3",
  "source_fields": {"items":[{"ref":"t8","body":{"ref":"P3"}},{"ref":"t8","body":{"ref":"P4"}}]}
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
      "tool": "propose_verbatim_content",
      "summary": "本稿未交付。t8 的两项不能同时修改，其余各处也没有单独提交。",
      "status": "not_done",
      "error_code": "invalid_prose_segments",
      "errors": [{"path":["source_fields","items"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本稿未交付。t8 的两项不能同时修改，其余各处也没有单独提交。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

#### 9.3.15 概况标签不能用设定标签数组

改用单段选择，不要让应用重新拼入标点。

声明形状见 9.3.6。

**模型调用**

```json
{"request_ref":"R6","target":"T8","source_fields":{"tags":[{"quote":"亲情"},{"quote":"悬疑"}]}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。标签数组不适用于作品概况。请选完整的一段标签文字。",
      "status": "not_done",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["source_fields","tags"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。标签数组不适用于作品概况。请选完整的一段标签文字。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O15",
  "budget_after": null
}
```

#### 9.3.16 没有选择多条发言中的原文来源

不能凭最近发言默认整条入稿。

声明形状见 9.3.2。

**模型调用**

```json
{"request_ref":"R2","target":"T1","source_fields":{"body":{"whole":true}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。请选一条完整的内容来源，不要给各字段分别指定消息。",
      "status": "not_done",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["author_content_source_ref"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。请选一条完整的内容来源，不要给各字段分别指定消息。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

#### 9.3.17 读过的历史内容已不能核实

执行时完整原消息或有效来源缺失，不能用摘要直接交稿，也不能要求作者重发技术编号。

声明形状见 9.3.2。

**模型调用**

```json
{"request_ref":"R2","target":"T1","author_content_source_ref":"A1","source_fields":{"body":{"whole":true}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。指定信件还没有完整取得。请先回查同一会话里的作者原话。",
      "status": "not_done",
      "error_code": "author_source_required",
      "errors": [{"path":["author_content_source_ref"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。指定信件还没有完整取得。请先回查同一会话里的作者原话。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O17",
  "budget_after": null
}
```

#### 9.3.18 传入模型生成的新文字

body 仅接受实际原文选择。润色和原样保留的要求需分别核实。

声明形状见 9.3.1。

**模型调用**

```json
{"request_ref":"R1","target":"T1","source_fields":{"body":"我早就走了。"}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "本次未执行。body 请选择作者原文，不直接提交正文。保留原目标和已核准的原文选择。",
      "status": "not_done",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["source_fields","body"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未执行。body 请选择作者原文，不直接提交正文。保留原目标和已核准的原文选择。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O18",
  "budget_after": null
}
```

#### 9.3.19 末段早于首段

选取范围必须从前到后。

声明形状见 9.3.1。

**模型调用**

```json
{"request_ref":"R1","target":"T1","source_fields":{"body":{"ref":"P2","end_ref":"P1"}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "未交稿。正文的范围无法连续取出。请核准首尾、原文来源及中间分隔。",
      "status": "not_done",
      "error_code": "invalid_tool_arguments",
      "errors": [{"path":["source_fields","body","end_ref"]}],
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未交稿。正文的范围无法连续取出。请核准首尾、原文来源及中间分隔。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O19",
  "budget_after": null
}
```

#### 9.3.20 交付结果待核

恢复时只核到登记尝试，交付原件与回执仍未能核实。仅在应用实际可以反馈未知时给出该结果，彻底断线不虚构回执。

声明形状见 9.3.7。

**模型调用**

```json
{"request_ref":"R7","target":"T9","source_fields":{"chapter_title":{"ref":"P11"},"body":{"ref":"P12"}}}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {"tool":"propose_verbatim_content","summary":"尚不能确定是否已经交付。请先查原调用及交付原件，不要重复登记。","status":"unknown","target":"T9"},
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "尚不能确定是否已经交付。请先查原调用及交付原件，不要重复登记。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O20",
  "budget_after": null
}
```

### 9.4 交付后的核读

| 要核实什么 | 对应已有入口 |
|---|---|
| 这次原样交的是哪段 | 按 D 引用沿 25B 核实际原文稿与相应范围。若作者只要求原样交付，已经核实原件就不另加确认 |
| 这次明确要求正式写入，是否已经办妥 | 先看原件回执，再核这次的实际作者授权和 27A 处置。已有界面决定只查结果。标题、正文、资料与未涉及范围按正式读口回读 |
| 仍需作者亲自确认 | 23B 沿实际原件的版本、目标及合法效果办理。25B 的查阅、作者说“这段真好”或普通选稿都不算正式批准 |
| 有原文但还想加工 | 由专业创作工具沿真实目标处理。对明确要保留的部分核原句，新增部分按模型新稿处理，不能把旧原文授权搬到混合稿 |
| 不确定是否交稿，或处置过程被中断 | 沿 08、25B 和原会话结果核对，不用重做故障步骤来猜状态。未确认生效的内容不冒充下一章的正式前情 |

作者已确认方案 C，工具级指令、动态选项与结果反馈整体定稿。实施、稿件和作者实际效果沿[原任务](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#verbatim-review)核验。

<a id="accept-delivery-examples"></a>

## 10. 27A 正式采用指定稿 · 生产对照与工具级指令样例（2026-12-28 作者按方案 C 整体定稿）

[四段基础指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) · [动态条件](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery-options) · [参数和资格](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery-parameters) · [回执和恢复](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#accept-delivery-review)

### 10.1 用同一个“好”字核定是否可以写入

“第二稿好。”在两稿文学讨论里可能只是审美评价。若作者接着说“就用第二稿定稿，接着写第七章”，要把决定落实到准确版本再继续。若他手改了父亲处理信件的动作，把“藏进口袋”改成“递给儿子”，后文就要考虑儿子有没有读信的机会。应用提供实际采用的版本和后续有效依据，主创结合人物认知判断，不凭递信动作断言儿子已经读过。一次决定也不会自动重写全书大纲或后来所有章节。

| 作者眼前的事 | 是否调用与理由 |
|---|---|
| “我同意你的分析，第二稿更有余味。” | 继续讨论。未明示要改变作品时不调用 |
| “就用这版。” | 结合原问题、作者发言时所指、版本、目标与完整语境判断。若是在正式采用语境中指向唯一明确稿，可以直接办。若是“用这版继续试写”的回答，只试写。只能确认技术上有一个选项，仍不足以代选 |
| “选第二稿接着改，先别入书。” | 沿指定版本修订，不能调用。第三稿交出后第二稿的旧授权不延续 |
| “第二稿正式入书，第一稿留作参考。” | 只采用第二稿。保留第一稿原件。其他版本后来是否还有合法操作要重新核，不自动舍弃 |
| “只收下这个结尾，前面别动。” | 已有恰好只改结尾的独立交付且获明确批准时办这一项。只有整章替换稿时不整章写入，也不能在本工具里剪取末段 |
| “那两份人物小传都入档，规则先别定。” | 分别核人物原件，独立项逐件办。已开始的有序确认按实际回执继续。规则稿保留，不能擅自定为有效或舍弃 |
| “这两条要一起生效，少一条我都不接受。” | 现有一份原件本来就包含不可分的两项效果才按整体办理。若实际是两次独立提交，不能承诺一起回滚，先说明限制并保留原件 |
| “把这封信原样正式写入第五章。” | 先核 26 的交付回执，再核对应的本次完整要求、原字节及真实去向。符合原文例外可沿同句办理。改编稿、仅供试读或“排好让我看”均不适用 |
| “刚才点了确认，断线了，写进去了吗？” | 查实际回执和正式落点。已处理不重复采用，未核明不以写操作探测 |
| “我后悔了，想改回上一版，但保留昨天加的两句。” | 查实际正式版和指定参考稿，沿专业修订工具形成正确的新稿。不能把重放旧采用当成回滚或合稿 |

### 10.2 已有设计、当前实现、作者确认的取舍

**已有设计。** 依[作者主权和全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)、[第七组采用与舍弃分工](#delivery-proposal)、[统一问答和自然授权](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L236-L258)、[单项事务和恢复](../contracts/VS-04-adoption-boundary-contract-pack.md#L146-L191)、[引用与恢复规则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L521-L527)。主创选择作者真正同意的稿件和内容，应用负责取得相关事实、核实版本及办理。应用能核实作者在什么时候看到了哪些合法选项、提交了什么，不能靠字面匹配替作者决定所指。文学判断不构成正式写入门槛。原件、已生效结果、后续正式变更各自可核。

| 现行入口，基线 `e24314b7` | 现行事实与差额 | 定稿设计 |
|---|---|---|
| [实际声明与准备](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L342-L388)、[真实作者输入](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L60) | `apply_author_answer/v5` 同时提供 accept 和 discard，声明要求 author_input_ref、artifact_ref、action_type。普通对话需回传完整 decision_quote，同稿多版可能要求 candidate_base_hash。检查实际提交与本次提供的原话是否一致 | 应用直接取本次已提交的完整输入，保留真实来源、范围、先后与全文核对。删除重复抄录和固定动作。模型必须主动选稿，不得伪造授权 |
| [三种作者表达与原件来源](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L389-L528) | 等答期间的主输入核可见原件和原题，题内自由答复核真实提交，普通主对话还核显式附件、已提供的同会话回执或合格原件读取。旧会话点选、仅查阅、局部选段均不能代替本次整件授权 | 按入口列实际可办原件。技术上没有真实来源或不能确认当时版本时不给写入选项。已有可核依据免重复读，但不能把 25A 命中当原件，更不能随同一次调用预填尚未交出的稿件 |
| [单稿及结构化手改](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L725-L803)、[正文版本](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L424-L479) | 采用不收替换正文。正文手改按真实版本取得，整卷规划与部分结构稿手改有来源会话限制。能查历史原件不等于支持随处采用每版手改 | 复用 25B 的 artifact_ref 和实际可用的 version_ref，绑定发送时版本，区分只改名、改正文和只读版本。无法准确恢复的组合不得开放。新交付保留独立身份 |
| [普通决定事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L876-L959)、[正式题和逐项接续](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L962-L1098) | 普通路径核先交稿后决定。原文例外的先后检查按 origin 与动作分支，原件另有[字节核验](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1387-L1402)。题内只认绑定的真实效果，有序后项还核前项办理依据 | 26 的例外要在实际调用和正式提交时都能对回同次要求、原文证明和范围。不得推定现有每个分支都已完成这一核对。原题自由答复不能改用普通主输入绕过。只收已核实当前有效的独立授权 |
| [同目标冲突](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L379-L397)、[稿件及业务提交](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1192-L1258)、[六类正式效果](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1784-L1817) | 原冲突检查按同一作者输入和同一原件分组。写入端核真实位置、目标与必要材料。原有同题选择与当前已办状态由各入口另核 | 两个新工具须共同核同一决定中的相反请求，核同题择一或已证实的同一写入范围冲突。不同版本未必冲突，独立目标仍能分别办。复用现有事务，不新建模型审批或授权台账 |
| [正式回执与维护](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L594-L657)、[重复办理与回查](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L805-L845)、[提交与暂缓收尾](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1307-L1335) | 已有真实回执、重复提交和暂缓处理。实际写入才唤醒相关后台维护。[完整兑现](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1337-L1386)有另一来源 | 先给实际结果摘要，保留真实决策记录和有效落点。不把完整兑现、部分相同或已有同名稿都说成本次采用。不借模型重发来核断线结果 |

<a id="accept-delivery-evidence"></a>

**实发样本。** 沿[本组口径](#delivery-evidence)在 2026-12-24 至 28 日同书 2,775 条物理请求中核到 2,632 次提供原工具，119 次调用含 117 次 accept 与 2 次 discard。以同一运行与调用编号配对真实后继工具回执，不计请求历史里重复出现的调用，不包括界面直接点选。样本没有独立 accept_delivery 的实发证据。

| 观察 | 对本次设计的影响 |
|---|---|
| 117 次 accept 中 86 次提交动作、作者输入、完整引文及原件四个字段，另 31 次还传版本哈希 | 应用已能取得完整提交。技术位置与版本不必交模型抄写。不能从哈希出现推断作者一定手改过 |
| 93 次 adopted，均 duplicate=false，其中 77 次是正文 create，8 次人物，8 次设定。成功回执有 action_status、decision_ref、duplicate、effect 等，未带 summary | 保留详细事实，补准确的作者可读摘要。正文 create 可能来自较早稿的修订，指的是写入效果。没有据此证明另外几种正式效果或重复投递已验完 |
| 7 次 author_source_required | 对照每次调用实际引用的作者消息和模型填写的完整引文，7 次均不一致。其中[首轮 478 字原话](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3661-L3664)被替换两处引号，另一次只剩 69 字。取消回抄仍须核真实原话、当时所指和写入范围。不能推断去掉回抄这七次就都应成功 |
| 6 次 question_effect_not_offered | 引文一致也不能扩大权限。[第 31 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4227)原题为普通讨论。后续按同一稿真正提出正式确认后，才有作者提交和正式结果 |
| 3 次 stale_candidate_base | 12 月 26 日物理行 221–224、27 日 349–352、28 日 108–111，均在同一运行下查回同一份原件，沿同一作者消息换为核实的版本值后得到 adopted。不能因此断言作者曾改稿。保留[第 60 章对照](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4530) |
| 8 次 adoption_action_unavailable | 其中 26 日 471、473 伴随 work_decision_changed。其余不从统一错误号猜具体原因。沿[第 39 章](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4339)核必要依据已变的解决路径，不重新交出相同正文绕过校验 |

[第 29 章《第五夜》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)作者一句话指定 13:54 的修订稿入书，另两份不采用，并保留一项关于人物身份的约定。12 月 26 日第 115–117 行先办采用，再分别办理两个舍弃和一项独立取舍。保留这一体验，不能让作者为了工具分开重说四次。这里的“其他两份不采用”以当时明确放弃的语境及真实回执为依据，不能把作者只选了一份推广为舍弃其余稿。

| 输入方案对照 | 对同一委托的影响 |
|---|---|
| A 每次都显式选来源、稿件和版本 | 作者输入有清楚对应时仍需模型重复配对。一个引用填错即可导致返工 |
| B 每次只选临时组合编号 | 组合合法性较容易表达，但另设一套操作编号会使已读原件和实际办理之间多一次辨认，且难看出两次操作是否同稿同版 |
| **C 作者确认沿用原件，只有必要时选版** | 稿件引用必选，沿用既有版本引用。应用从本次作者实际提交核唯一有效的来源，不能可靠绑定时先查证。代价是供给与执行必须共用真实资格，支持多版时要保证每一项和每一版严格对应 |

### 10.3 八份动态声明与二十二组调用回执

以下是拟发示例，与上面实际请求分开。D 为原件，V 为该稿一个实际可选择版本，Q 为原题，J 为真实处置回执，O 为本次观察的示意引用。应用保持原始记录及对应关系。前八个例子列完整声明。各例独立，只有明确接续时共用上下文。本次只展示工具声明、调用和结果，完整作者输入仍沿原有通道提供。一个调用只有一份回执。

#### 10.3.1 已有交付，作者指定第二稿正式入书

作者说“14:17 交的《归灯》第二稿就定为第六章，其他稿先留着”。应用已核只有所列版本和原定位置可办。建立章、必要首场和写入正文在同一决定内。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n核清这一项同时会改变的内容。作者只同意其中一部分时，不要采用整份。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D1"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D1\",\"label\":\"《归灯》第二稿，14:17 交付。拟建第一卷第六章及首场，写入该稿正文。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用《归灯》第二稿。已在第一卷第六章的位置建立《归灯》及首场并写入正文。",
      "action_status": "adopted",
      "artifact_ref": "D1",
      "decision_ref": "J1",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"prose","mode":"create","chapter_title":"归灯","chapter_seq":6,"structure_effect":"新增第六章及首场"}
    },
    "source_refs": [{"ref":"D1"}],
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

#### 10.3.2 同一份交付有两个可指向的版本

原稿和作者已提交的手改版都存在。主对话明确说“用我 14:42 改过的版本替换第六章”。没有固定到另一版的作者附件。两个选项复用本次 25B 的版本引用。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n要选版时再填 version_ref。只选作者明确指定的版本，不能用另一稿或后来的编辑代替。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D3"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D3\",\"label\":\"《归灯》第三稿，14:25 交付。替换第六章整章正文，需选版本。\"}]"
      },
      "version_ref": {
        "type": "string",
        "enum": ["V30","V31"],
        "description": "仅在所选原件要求选版时填写。选择属于该稿、符合这次决定的具体版本。本次可选版本（数据）[{\"value\":\"V30\",\"label\":\"D3 交付原文，14:25。\"},{\"value\":\"V31\",\"label\":\"D3 作者 14:42 提交的手改，父亲将信交给儿子。\"}]"
      }
    },
    "required": ["artifact_ref","version_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D3","version_ref":"V31"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已按作者提交的14:42 手改版正式采用。已替换第六章《归灯》的正文。",
      "action_status": "adopted",
      "artifact_ref": "D3",
      "decision_ref": "J2",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"prose","mode":"replace_scope","chapter_seq":6,"chapter_title":"归灯"},
      "version_ref": "V31"
    },
    "source_refs": [{"ref":"D3"}],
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

#### 10.3.3 已提交手改随作者发言固定

“把我刚发给你的两句按这个版本追加，别动前面正文。”原稿有手改，但实际提交已经唯一指向 V41。模型不再配版本，也不能提交替换文字。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n作者已提交并指明的手改随原件一起办理，不重抄手改，不退回原稿。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D4"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D4\",\"label\":\"《旧河》追加稿，沿作者发送时指明的 16:10 手改版，只把本稿新增的两句对白接到第七章末尾。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D4"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已按作者提交的16:10 手改版正式采用。已将两句手改对白接到第七章《旧河》末尾一次。",
      "action_status": "adopted",
      "artifact_ref": "D4",
      "decision_ref": "J3",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"prose","mode":"append","chapter_seq":7,"chapter_title":"旧河","scope":"追加两句手改对白"},
      "version_ref": "V41"
    },
    "source_refs": [{"ref":"D4"}],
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

#### 10.3.4 原正式确认题的明确自由答复

作者在原择一确认题中明确回复“就把父亲留下的这版正式定下来，接着写下一章”。题内原有对 D6 的采用效果。先等这一笔回执。后续写作沿所选版本，D5 不自动舍弃。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n按作者所指选稿，不按最新、同名、编号顺序或当前阅读位置代选。采用一份不会自动舍弃其他稿。\n只办理原题向作者实际提供的采用效果。题外新稿、未选稿和其他题不随之生效。\n本题只可采用一份。作者只选来打磨或试读时，不要入书。\n作者还要核读、回答或续写时，先核实采用结果，再按生效版本完成剩下的工作。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D5","D6"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D5\",\"label\":\"《夜航》第一稿，父亲离开。替换第八章正文。\"},{\"value\":\"D6\",\"label\":\"《夜航》另一写法，父亲留下。替换第八章正文。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D6"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用《夜航》父亲留下的版本。已替换第八章《夜航》的正文。本次只采用父亲留下的版本，其余版本未因此被舍弃。",
      "action_status": "adopted",
      "artifact_ref": "D6",
      "decision_ref": "J4",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"prose","mode":"replace_scope","chapter_seq":8,"chapter_title":"夜航"},
      "question_ref": "Q1"
    },
    "source_refs": [{"ref":"D6"}],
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

#### 10.3.5 26 原样登记的同句授权

作者要求“把下面的信一字不改直接写入第五章末尾”。26 已交付，应用核对本次要求、文字来源、目标与范围。主创没有增加过渡句。这里只展示收到真实原件后的下一次调用。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n只有作者在本次原样登记要求中已明确要求正式写入，才可凭这次要求采用对应的原文稿。只要先看或含有你新写的内容时不能沿用。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D7"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D7\",\"label\":\"本次按作者原文交付的信件。只追加到第五章《灯下》末尾。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D7"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已按作者明确要求原样写入第五章《灯下》末尾。已将信件原文接到第五章《灯下》末尾一次。",
      "action_status": "adopted",
      "artifact_ref": "D7",
      "decision_ref": "J5",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"prose","mode":"append","chapter_seq":5,"chapter_title":"灯下","scope":"原文信件"},
      "origin": "author_verbatim"
    },
    "source_refs": [{"ref":"D7"}],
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

#### 10.3.6 一句话采用两份独立小传，第一份成功

作者说“柳青、周衡这两份分别入档，其他先别动”。两人资料已经备齐，没有互为条件。主创可在同一回复分别调用本例与例 9。此处只证明柳青已办。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n按作者所指选稿，不按最新、同名、编号顺序或当前阅读位置代选。采用一份不会自动舍弃其他稿。\n一句话明确采用多份时，每份分别调用。只办理已说定的部分，不把附条件的整组要求拆开执行。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D8","D9"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D8\",\"label\":\"柳青小传，建立柳青的人物档案。\"},{\"value\":\"D9\",\"label\":\"周衡小传，建立周衡的人物档案。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D8"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用柳青小传。已建立柳青的人物资料。未改写正文。",
      "action_status": "adopted",
      "artifact_ref": "D8",
      "decision_ref": "J6",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"character","name":"柳青","change":"建立档案"}
    },
    "source_refs": [{"ref":"D8"}],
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

#### 10.3.7 换会话后明确选择较早稿

作者在本书新会话中要求采用第二稿，已经核读合法原件，正式目标和直接办理资格均能核实。第二稿和有手改的第三稿属于不同交付。选择 D2 不得带入 D3 的 V31。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n按作者所指选稿，不按最新、同名、编号顺序或当前阅读位置代选。采用一份不会自动舍弃其他稿。\n要选版时再填 version_ref。只选作者明确指定的版本，不能用另一稿或后来的编辑代替。\n可以核对本书早先的原件。只按本次真实决定办理，旧会话的授权不能沿用。\n若几份稿会覆盖同一处，先核对作者到底选哪一份。不能把相互替代的稿件都写进去。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D2","D3"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D2\",\"label\":\"另一会话的《归灯》第二稿，已核本次所指。替换第六章正文。\"},{\"value\":\"D3\",\"label\":\"《归灯》第三稿，14:25 交付。替换第六章整章正文，需选版本。\"}]"
      },
      "version_ref": {
        "type": "string",
        "enum": ["V30","V31"],
        "description": "仅在所选原件要求选版时填写。选择属于该稿、符合这次决定的具体版本。本次可选版本（数据）[{\"value\":\"V30\",\"label\":\"D3 交付原文，14:25。\"},{\"value\":\"V31\",\"label\":\"D3 作者 14:42 提交的手改，父亲将信交给儿子。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false,
    "oneOf": [
      {"properties":{"artifact_ref":{"enum":["D2"]}},"not":{"required":["version_ref"]}},
      {"properties":{"artifact_ref":{"enum":["D3"]},"version_ref":{"enum":["V30","V31"]}},"required":["version_ref"]}
    ]
  }
}
```

**模型调用**

```json
{"artifact_ref":"D2"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用《归灯》第二稿。已替换第六章《归灯》的正文。",
      "action_status": "adopted",
      "artifact_ref": "D2",
      "decision_ref": "J7",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"prose","mode":"replace_scope","chapter_seq":6,"chapter_title":"归灯"}
    },
    "source_refs": [{"ref":"D2"}],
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

#### 10.3.8 等待期间明确同意同组多项，接续后项

主输入已明确同意两项，第一项真实回执和本组来源均已核实。应用重新开放第二项，先前一项改变了无关的人物资料，未改变这份规则稿的必要依据。此处仅办第二项。

**当次完整声明**

```json
{
  "name": "accept_delivery",
  "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n只办理原题向作者实际提供的采用效果。题外新稿、未选稿和其他题不随之生效。\n先看前一项的真实结果和下一次可选范围，再办依赖它的事项。\n按实际变动核对影响。可以提出有依据的建议，不因文学分歧擅改作者的选择或其他正文。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D10"],
        "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D10\",\"label\":\"本组第二项，《夜渡》规则原稿。新增一条全书世界规则。\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D10"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用《夜渡》规则稿。已新增全书世界规则《夜渡》。未改写正文。本组第二道确认题已随本次采用办结。不要重复登记或关题。",
      "action_status": "adopted",
      "artifact_ref": "D10",
      "decision_ref": "J8",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"world_setting","type":"world_rule","change":"新增《夜渡》"},
      "question_ref": "Q2"
    },
    "source_refs": [{"ref":"D10"}],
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

#### 10.3.9 第二份办理时真实前置已失效

接例 6。周衡稿所依据的具体决定发生变化，应用保留两份原件，第一份正式效果不回滚。未办原因来自实际依赖，不能只凭第一人已经入档判定。

声明形状见 10.3.6。

**模型调用**

```json
{"artifact_ref":"D9"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。周衡稿依据的身世取舍已变。请先核对当前有效取舍和周衡原稿，不要重交相同内容绕过。已办柳青小传。周衡小传尚未写入。不要重复提交已办项。",
      "action_status": "not_done",
      "error_code": "creative_material_stale",
      "artifact_ref": "D9",
      "production_write_performed": false,
      "discussion_reason": "work_decision_changed"
    },
    "source_refs": [{"ref":"D9"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。周衡稿依据的身世取舍已变。请先核对当前有效取舍和周衡原稿，不要重交相同内容绕过。已办柳青小传。周衡小传尚未写入。不要重复提交已办项。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O9",
  "budget_after": null
}
```

#### 10.3.10 同一提交重复到达

接例 3。这里演示应用识别重复投递后恢复原回执，不指示模型为了查结果再写一次。原决定仍为 J3，追加只发生一次。

声明形状见 10.3.3。

**模型调用**

```json
{"artifact_ref":"D4"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "这次决定已办理过。已将两句手改对白接到第七章《旧河》末尾一次。本次没有重复写入。",
      "action_status": "adopted",
      "artifact_ref": "D4",
      "decision_ref": "J3",
      "duplicate": true,
      "production_write_performed": false,
      "effect": {"kind":"prose","mode":"append","chapter_seq":7,"chapter_title":"旧河","scope":"追加两句手改对白"},
      "version_ref": "V41"
    },
    "source_refs": [{"ref":"D4"}],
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

#### 10.3.11 消息先到，另一项提交已办结同一原件

在执行复核时已经有另一提交完成对应的采用。回读真实已有处置，不能用本次输入冒领，也不额外问作者。

声明形状见 10.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "《归灯》第二稿已有正式采用记录。本次没有再次写入。请按原回执核对。",
      "action_status": "already_resolved",
      "artifact_ref": "D1",
      "decision_ref": "J9",
      "prior_outcome": "accepted",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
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

#### 10.3.12 实际章位已经被占

发出请求后本书新增了第六章，原稿的拟建位置不能照旧写入。不能转为覆盖、追加到第五章或另建第七章。

声明形状见 10.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。原拟建的第六章位置已被占用，请核对当前目录。保留原稿及手改，不另建、不覆盖、不改投其他位置。",
      "action_status": "not_done",
      "error_code": "adoption_action_unavailable",
      "artifact_ref": "D1",
      "production_write_performed": false,
      "discussion_reason": "原拟建章位被占"
    },
    "source_refs": [{"ref":"D1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。原拟建的第六章位置已被占用，请核对当前目录。保留原稿及手改，不另建、不覆盖、不改投其他位置。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 10.3.13 版本已无法核准

读过对应材料后执行时无法再匹配原版。保留真实原因，不声称作者改稿，更不能擅改为 V30。

声明形状见 10.3.2。

**模型调用**

```json
{"artifact_ref":"D3","version_ref":"V31"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。《归灯》第三稿的所指版本未能核实。请先查原件和已提交的手改，不要默认换版。",
      "action_status": "not_done",
      "error_code": "stale_candidate_base",
      "artifact_ref": "D3",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。《归灯》第三稿的所指版本未能核实。请先查原件和已提交的手改，不要默认换版。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 10.3.14 正式确认题在提交前已变化

这次答复对应的题已被新确认替代。旧选项不能跨题或改指新版。

声明形状见 10.3.4。

**模型调用**

```json
{"artifact_ref":"D6"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。原问题或关联事项已变化，请核对当前决定和实际结果。",
      "action_status": "not_done",
      "error_code": "question_changed",
      "artifact_ref": "D6",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D6"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。原问题或关联事项已变化，请核对当前决定和实际结果。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

#### 10.3.15 原文例外无法成立

复核时不能证明这份原件由所指登记要求按原字、原目标产生。即使仍标为作者原文，也不凭标签放行。

声明形状见 10.3.5。

**模型调用**

```json
{"artifact_ref":"D7"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。无法核实原样登记要求、对应原文稿和本次直接写入的授权。请先查原件及原要求。",
      "action_status": "not_done",
      "error_code": "author_source_required",
      "artifact_ref": "D7",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D7"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。无法核实原样登记要求、对应原文稿和本次直接写入的授权。请先查原件及原要求。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O15",
  "budget_after": null
}
```

#### 10.3.16 断线后尚未取得正式回执

恢复时只能证实输入已收到，尚未核明正式效果。这是恢复上下文确实取得未知结果时的示例。没有任何反馈时不能编造一条回执。

声明形状见 10.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "还不能确认《归灯》第二稿是否已生效。请先查原回执和正式内容，不要重试写入。",
      "artifact_ref": "D1",
      "action_status": "unknown",
      "error_code": "outcome_unknown"
    },
    "source_refs": [{"ref":"D1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "还不能确认《归灯》第二稿是否已生效。请先查原回执和正式内容，不要重试写入。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

#### 10.3.17 同一轮对互斥稿同时请求采用

本例与例 18 是同一组相互冲突的调用。不得用先到先得替作者决定。

声明形状见 10.3.4。

**模型调用**

```json
{"artifact_ref":"D5"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。《夜航》选稿题收到互相冲突的决定，请核对原话和版本，不按先后任选一项。",
      "action_status": "not_done",
      "error_code": "conflicting_answer",
      "artifact_ref": "D5",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D5"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。《夜航》选稿题收到互相冲突的决定，请核对原话和版本，不按先后任选一项。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O17",
  "budget_after": null
}
```

#### 10.3.18 同一轮的第二个冲突请求

接例 17。两个请求都未执行。只要作者没有选定真实一稿，就继续保留选择。

声明形状见 10.3.4。

**模型调用**

```json
{"artifact_ref":"D6"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。《夜航》选稿题收到互相冲突的决定，请核对原话和版本，不按先后任选一项。",
      "action_status": "not_done",
      "error_code": "conflicting_answer",
      "artifact_ref": "D6",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D6"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。《夜航》选稿题收到互相冲突的决定，请核对原话和版本，不按先后任选一项。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O18",
  "budget_after": null
}
```

#### 10.3.19 漏填必须选择的版本

当前同一交付存在两版，且都可能是作者所指。不能以缺参作为默认采用原文的依据。

声明形状见 10.3.2。

**模型调用**

```json
{"artifact_ref":"D3"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "未写入。《归灯》第三稿有多个版本，请从本次给出的版本中选择作者所指的一版。",
      "action_status": "not_done",
      "error_code": "invalid_tool_arguments",
      "artifact_ref": "D3",
      "production_write_performed": false,
      "errors": [{"path":["version_ref"],"reason":"须明确选择所指版本"}]
    },
    "source_refs": [{"ref":"D3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "未写入。《归灯》第三稿有多个版本，请从本次给出的版本中选择作者所指的一版。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O19",
  "budget_after": null
}
```

#### 10.3.20 把第三稿的手改配给第二稿

不能把阅读不同稿件时取得的引用拼成新的写入目标。

声明形状见 10.3.7。

**模型调用**

```json
{"artifact_ref":"D2","version_ref":"V31"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "本次调用未执行。V31 属于第三稿，不能与 D2 合用。不需要作者重复批准。",
      "action_status": "not_done",
      "error_code": "invalid_tool_arguments",
      "artifact_ref": "D2",
      "production_write_performed": false,
      "errors": [{"path":["version_ref"],"reason":"所选版本不属于 D2"}]
    },
    "source_refs": [{"ref":"D2"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次调用未执行。V31 属于第三稿，不能与 D2 合用。不需要作者重复批准。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O20",
  "budget_after": null
}
```

#### 10.3.21 试图在正式采用时另带文字

采用时不能夹带修改，仍要改稿就先按相应能力交出新版本。

声明形状见 10.3.1。

**模型调用**

```json
{"artifact_ref":"D1","body":"另写几句"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "accept_delivery",
      "summary": "本次调用未执行。不得在采用时另写正文。不需要作者重复批准。",
      "action_status": "not_done",
      "error_code": "invalid_tool_arguments",
      "artifact_ref": "D1",
      "production_write_performed": false,
      "errors": [{"path":["body"],"reason":"不能在采用时改稿"}]
    },
    "source_refs": [{"ref":"D1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次调用未执行。不得在采用时另写正文。不需要作者重复批准。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O21",
  "budget_after": null
}
```

#### 10.3.22 只确认一份，同组另一份仍保留

作者这次仅说“周衡先放着，只把柳青正式入档”。即使两份都能操作也只处理柳青，不能凭‘先放着’舍弃另一份。

声明形状见 10.3.6。

**模型调用**

```json
{"artifact_ref":"D8"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用柳青小传。已建立柳青的人物资料。未改写正文。",
      "action_status": "adopted",
      "artifact_ref": "D8",
      "decision_ref": "J10",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {"kind":"character","name":"柳青","change":"建立档案"}
    },
    "source_refs": [{"ref":"D8"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O22",
  "budget_after": null
}
```

### 10.4 不发出采用调用的对照

| 实际情况 | 正确处理 |
|---|---|
| 作者选的是下一稿写法、讨论或试读，原题不含正式效果 | 不将它作为采用依据。确需正式决定且没有其他独立合法授权时对合格原件沿 23B 办理 |
| 作者已经在正式题里确认或手改确认 | 应用直接按真实动作办理。主创只核原结果，包括状态未核实的情况。不能补调一次 27A |
| 作者只同意整章稿中的一小段 | 不能在 27A 拆改。按授权沿原稿专业入口形成独立范围。旧同意不能自动覆盖后来交的稿件 |
| 作者说“就用这版”后才收到另一稿 | 只核作者发言时可以指向的原件。迟到稿不能冒领。受托创作和正式采用分开 |
| 原文交付中包含模型另写的过渡句 | 不适用 26 同句原文例外。保留作者原字，整份新稿另核真实决定 |
| 作者只希望查“上次有没有用这版” | 已知引用从 25B 的 result 和真实决定记录查，不调用 27A 来判断 |
| 正式作品后来改过，作者要恢复一部分 | 先核历史稿和现在的正式版本，按实际改动范围回到专业工具。旧回执只能回查 |
| 现有选择可能影响后文 | 指出实际变化和需要核对的后文，不自动改稿或强制回到旧大纲。正文、人物认知和真实创作方向分别核对 |

作者按方案 C 整体定稿，尚未实施。见 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#accept-delivery-review) 里的后继请求、真实事务、界面和下一章验证。

<a id="discard-delivery-examples"></a>

## 11. 27B 舍弃指定未采用稿 · 生产对照与工具级指令样例（2026-12-28 作者按方案 C 整体定稿）

[四段基础指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery) · [动态条件](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery-options) · [参数和范围](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery-parameters) · [结果和恢复](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery-feedback) · [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#discard-delivery-review)

### 11.1 作者决定放弃哪一种写法

“父亲拆信”只写在这份结尾修订稿里。作者舍弃整份修订后，下一章不能直接认定父亲已经拆信。儿子仍可能误以为父亲拆过信，前提是另有理由让他这样想。若信件本身、父亲的怀疑和儿子出走的想法在正式正文中已有依据，仍可发展。作者否定了这一种写法，是否要延后揭开谜底、谁最终读信、要不要重写，都须另看委托和作品。依[全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)，应用要让主创换会话还能分清已发生的事情和试过的写法，作者也能找回旧稿，不必先管理稿件清单。

| 同一个写作场景 | 应有行为 |
|---|---|
| “父亲拆信的那份结尾修订稿，整份不要了。” | 只要原件和整件范围清楚，直接舍弃这一项。既有章节不动，其他交付不动，作者无需解释 |
| “我不想让他现在就拆信。后两段重写。” | 指定范围修订。否定一个动作不等于放弃整份交付 |
| “我手改的结尾不用了，还是按原稿写。” | 核作者指向的原版继续。不能结束同一交付的采用资格，也不代删手改。若是另一份独立交付，仍先分清作者仅换底稿还是明确放弃它 |
| “先别用甲稿，试接乙稿。”“定乙稿。” | 前者试写，后者在确有正式决定时按 27A 采用乙。两者都保留甲 |
| “甲稿整份舍弃。以后都别让父亲拆信。” | 先区分稿件决定与另一项持续创作约定。后者按 20、21 核原取舍及范围，不能从前者推导 |
| “把这次确认撤了”“以后不必再问我选哪稿” | 分别核 24 与 22B 的条件。撤去问题、退出比较和舍弃交付是不同的结果 |
| “甲入书后再舍弃乙”“这两个改动要么都生效要么都不办” | 前者先核甲的真实效果，未知或失败时不舍弃乙。后者没有原生整体效果时不拆办、不承诺跨件回滚 |
| “上次弃掉的开场有一句好，找给我看。” | 25A 定位或沿 25B 读回。仅供回看。若后续还要用，依新委托和当前版本另核，不把回读当作恢复旧授权 |

### 11.2 已有设计、当前实现与作者确认的取舍

**已有设计。** [四项原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)、[第七组五项分工](#delivery-proposal)、[正式取舍和单项舍弃](../contracts/VS-04-adoption-boundary-contract-pack.md#L103-L109)、[工作台直接决定](../07-workbench-ui-contract.md#L198-L214)、[原题及新输入](../contracts/UA-01-unified-agent-run-loop-contract-pack.md#L246-L258)已要求保留真实交付和手改。27A 的单件采用按实际版本执行，27B 则需确定整份交付的去留。作者直接点选一次就能舍弃，真实业务回执决定后续进度，不增加二次确认。

| 当前入口，基线 `e24314b7` | 现行事实 | 定稿设计 |
|---|---|---|
| [模型声明和真实作者输入](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L342-L471)、[授权原件](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L473-L528) | `apply_author_answer/v5` 合办两种动作，普通对话要求原件、动作、作者消息和完整引文。已有[核对实际提交](../../../apps/novel_application/lib/novel_application/author_input.ex#L14-L60)和本轮原件依据的能力 | 动作由工具确定，完整提交由应用取。按实际委托、时间和合法原件核准各自的证据。主创读完整意图，不能从只有一份稿推断授权 |
| [逐件题和择一题](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L196-L251)、[实际单项选项](../../../apps/novel_application/lib/novel_application/author_question_tool.ex#L577-L580)、[题内效果](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L961-L1059) | 逐件题有合法采用时生成各题，按资格提供舍弃。择一题给各稿的采用和继续讨论，不给逐稿或整组舍弃。题内答复核该题实际提供的目标和动作 | 原题无此效果就不列为该答复的目标。已点选只读结果，不能替作者创建另一条授权，也不为一次明确的主对话舍弃专门造题 |
| [真实交付决定](../../../apps/novel_domain/lib/novel_domain/author_action_input.ex#L8-L47)、[手改和版本](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L725-L803)、[实际舍弃分支](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1192-L1258) | 舍弃按交付原件及来源办理。采用时的正文选版和编辑内容不会用于舍弃。舍弃记录决定，不执行正式作品的采用效果 | 明确本项影响的整份范围。用手改信息辨认稿件，不新增仅舍弃某一手改的隐含操作，不把已有版本保护删掉 |
| [实际资格](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L174-L197)、[依赖变化](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1752-L1759)、[主对话事务](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L875-L959) | 原章位占用或某些依赖变化后会过滤为只保留本来合法的舍弃。交付先后例外限原样采用 | 两工具分别列出资格。既不因为不能采用就代作者放弃，也不因章位已占而一律拒绝真实舍弃。26 不能用同句例外舍弃刚登记的稿 |
| [事前核对](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L352-L397)、[原回执重放](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L805-L829)、[登记与收尾](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1307-L1335) | 原实现按同一作者输入和同一原件识别冲突，逐件保留回执。已办项不会因另一稿办理失败自动撤销 | 跨 27A、27B 共用核验，不允许同一稿一取一舍。支持同一句话对不同稿分别办理。下例的 conflicting_answer 沿 27A 拟发样例，现行[冲突对外编码](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L422-L435)为 submission_conflict |
| [暂缓与实际决定](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L470-L498)、[等答期间限制](../../../apps/novel_application/lib/novel_application/later_question.ex#L20-L64) | 当前按交付目标、来源回合和实际动作匹配，舍弃还要求原项仅有一份材料。重提期间有实际工具限制 | 只据真实结果报告 22B 所指的解决。多稿未决不自动变成选定、放弃全部或另设提醒。原有等待和提问范围不能被模型工具绕开 |
| [处置返回](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L594-L610)、[后继运行](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1313-L1340)、[中止时反馈](../../../apps/novel_application/lib/novel_application/author_visible/presenter.ex#L134-L150) | 新提交的舍弃有决定事实，只有新采用在该工具路径唤醒正式写入核查。中止时已有区分已写入、已舍弃的计数 | 在摘要中明确哪稿已办、哪项仍待核。舍弃可成功且未写正式作品。[正文原件](../../../apps/novel_application/lib/novel_application/prose_tool.ex#L282-L314)与[资料原件](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L739-L767)已有处置线索，按 25B 补全原决定回查，不能用正式内容未变证明舍弃发生 |

<a id="discard-delivery-evidence"></a>

**真实样本与反例。** 按[本组口径](#delivery-evidence)核 2026-12-24 至 28 日同书 2,775 次实际请求。共 119 次 `apply_author_answer`，其中舍弃 2 次。两次同一作者输入、同一运行、不同原件，单次均传 `author_input_ref`、`artifact_ref`、`action_type`、73 字全文 `decision_quote`。12 月 26 日物理行 115 先请求采用，116 已有采用回执并分别请求两次舍弃，117 收到对应的两个 `discarded`、`duplicate=false` 和不同决定引用。两份回执都有 action_status、decision_ref、duplicate、source_turn_ref、target_artifact_ref 和 tool。无采用 effect、summary 或 production_write_performed。尚无独立 `discard_delivery` 的实发证据，不能用这一条作者发言推算误用率。

- [第 29 章《第五夜》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4124-L4134)有两份独立交付都显示为第 1 稿。13:49 的稿是 13:54 修订稿的直接前稿。作者另说“其他两份不采用”，结合当时整个选稿语境明确放弃，两份各有回执。不能仅按稿号、同名、最新或“其余”自动选择。保留正式稿中“姓李”这个仍可查证的线索，不能借弃稿把它抹去或直接定下身份。
- [同名概况择一](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L2830)只选了三卷方案，原两卷稿未被自动舍弃。《第五夜》的作者另有明确放弃决定，概况择一时没有。沿[旧问题实窗复验记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1044)保留同句一取一舍和逐件重放。
- 第 29 章三笔实发回执的 `data.source_refs` 保留带前缀的模型引用，`data.content.target_artifact_ref` 则是同一稿件不带前缀的内部编号。现行[原件回读](../../../apps/novel_application/lib/novel_application/draft_discussion.ex#L125-L147)只接带前缀的值。按[同用途引用原样复用](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L521-L527)沿 [BUG-036](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#bug-036)收口。已核实写法不一，没有证据说明这个差异在该场景造成了误操作。

| 输入方案 | 操作与影响 |
|---|---|
| A 只有一份时不传参数，多份时明确选稿 | 一份时少填一个字段，但合法列表因一份已被处理而缩小时，剩下的未必是作者所指。模型还要区分两种调用形状 |
| B 仿照 27A 在需要辨认手改时选版本 | 对正式采用有必要。现有舍弃只能办整份，接受版本会让作者和主创误以为可以只排除某次手改 |
| **C 作者确认固定只选一份交付** | `artifact_ref` 永远是唯一必填字段。应用给辨识信息、核完整授权和整件范围。明确放弃多份时各调用一次，可在同一回复表达。不能只舍弃其中一版手改或一键舍弃整组 |

### 11.3 六份动态声明与十七组调用回执

以下是拟发示例。实际声明只发送一份，后面的例子按标注复用声明形状。D、J、O 分别示意原件、处置和本次观察的原始引用。除明确说明接续的情形外，各例独立。展示错误输入用于审阅，不能作为模型应照做的示例。对应字段和结果沿实际请求、事务与原回执组装。

#### 11.3.1 只放弃独立交付的结尾修订稿

“第六章那个父亲拆信的结尾修订稿，整份不要了。”原交付本身只涉及结尾，正式正文仍然保留。无需通读全章、重述理由或重发题目。

**当次完整声明**

```json
{
  "name": "discard_delivery",
  "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D1"],
        "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D1\",\"label\":\"第六章《归灯》结尾修订稿 · 父亲拆信 · 只涉及末段\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃《归灯》结尾修订稿。原件保留，正式作品未因此改动。",
      "action_status": "discarded",
      "artifact_ref": "D1",
      "decision_ref": "J1",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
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

#### 11.3.2 两份同名同号的早稿，先办第一份

取材于第 29 章，额外假设作者还委托继续写。作者已另外明确放弃两份早稿，已核 13:54 稿入书及原比较范围。两份早稿都称第 1 稿，用实际时间和来源区分。先展示一份，另一份见例 7。

**当次完整声明**

```json
{
  "name": "discard_delivery",
  "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n核对稿次、来路和内容差别。不能只凭同名、最新、列表顺序或当前打开的稿件代选。\n明确放弃多份时逐份调用。作者说“其余都不要”时，先核清当时比较的是哪几份，不要把当前可选列表当作全部。\n即使稿件已不能按原计划采用，也只在作者明确放弃时才舍弃。\n要接着写时，核对仍生效的正文和取舍。放弃一种写法不会自动否定人物、线索或其他稿件。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D2","D3"],
        "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D2\",\"label\":\"第二十九章《第五夜》· 13:44 交付的第 1 稿 · 独立起稿 · 原章位已有正式正文\"},{\"value\":\"D3\",\"label\":\"第二十九章《第五夜》· 13:49 交付的第 1 稿 · 13:54 定稿的直接前稿 · 原章位已有正式正文\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D2"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃 13:44 交的《第五夜》早稿。原件保留，正式作品未因此改动。第二十九章正文仍按正式版本保留。",
      "action_status": "discarded",
      "artifact_ref": "D2",
      "decision_ref": "J2",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D2"}],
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

#### 11.3.3 较早会话的原件有手改，作者明确整份放弃

本次已通过 25B 核准原件和已提交手改。作者说“昨晚那份整章替换稿，连我改过的那版也不用了，整份舍弃”。此后没有新增手改。

**当次完整声明**

```json
{
  "name": "discard_delivery",
  "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n舍弃后，这份交付的原稿和手改版都不能再直接采用。只想撤掉手改或换回原稿时不要调用。\n这里只能舍弃整份交付。只改其中一段、一个字段或一章时，保留原稿，按要求修订。\n只按本次决定处理已核实的本书原件，不沿用旧会话的授权。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D4"],
        "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D4\",\"label\":\"本书较早会话 · 第六章《归灯》整章替换稿 · 有作者 14:42 提交的结尾手改 · 整份处理\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D4"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃《归灯》整章替换稿。原件保留，正式作品未因此改动。已提交的手改保留。这份交付的原稿和手改版都不能再直接采用。",
      "action_status": "discarded",
      "artifact_ref": "D4",
      "decision_ref": "J4",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D4"}],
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

#### 11.3.4 逐件确认，题内明确答复放弃第二项

第一项的真实回执已到。作者在第二题自由回答“周衡这份小传就舍弃吧”。原题提供该效果。若是直接点选舍弃，沿界面回执接续，不走这次调用。

**当次完整声明**

```json
{
  "name": "discard_delivery",
  "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n只办理原题提供的这份稿的舍弃。题内已经点选的先看结果，不重复调用。\n先核对前一项的真实回执，再按当前可选范围处理下一项。条件未满足时不先办。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D5"],
        "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D5\",\"label\":\"本组第 2 项 · 周衡小传新建稿 · 当前确认项 · 舍弃后不新增人物\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D5"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃周衡小传新建稿。原件保留，正式作品未因此改动。周衡小传的确认已结束，不要再次关题。",
      "action_status": "discarded",
      "artifact_ref": "D5",
      "decision_ref": "J5",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D5"}],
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

#### 11.3.5 单份交付绑定的暂缓事项确已解决

作者在主对话明确放弃整卷方案，原暂缓仅问是否采用这份规划。本例以已核实原项、版本和舍弃效果及真实办结为前提。卷内各章不逐一调用。

**当次完整声明**

```json
{
  "name": "discard_delivery",
  "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n这里只能舍弃整份交付。只改其中一段、一个字段或一章时，保留原稿，按要求修订。\n舍弃稿件和撤下问题分开判断。只按回执说明原问题是否已解决。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D6"],
        "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D6\",\"label\":\"第一卷整卷规划乙稿 · 全卷十二章一起决定 · 暂缓事项为是否采用此方案\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D6"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃第一卷整卷规划乙稿。原件保留，正式作品未因此改动。是否采用第一卷乙稿这一项已随这次舍弃解决，无需再撤下。",
      "action_status": "discarded",
      "artifact_ref": "D6",
      "decision_ref": "J6",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D6"}],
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

#### 11.3.6 只舍弃比较中的一份，原问题未决

原问题是第八章结尾如何处理，曾暂缓。现在主对话明确要求“渡河这份整个舍弃，留岸那份还得想想”。没有活跃的题内答复限制。不能把舍弃甲稿当作选择乙稿或撤下原问题。

**当次完整声明**

```json
{
  "name": "discard_delivery",
  "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n核对稿次、来路和内容差别。不能只凭同名、最新、列表顺序或当前打开的稿件代选。\n明确放弃多份时逐份调用。作者说“其余都不要”时，先核清当时比较的是哪几份，不要把当前可选列表当作全部。\n舍弃稿件和撤下问题分开判断。只按回执说明原问题是否已解决。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
  "input_schema": {
    "type": "object",
    "properties": {
      "artifact_ref": {
        "type": "string",
        "enum": ["D7","D8"],
        "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D7\",\"label\":\"第八章《旧河》甲稿 · 母亲渡河 · 列入待比较的两稿\"},{\"value\":\"D8\",\"label\":\"第八章《旧河》乙稿 · 母亲留岸 · 列入待比较的两稿\"}]"
      }
    },
    "required": ["artifact_ref"],
    "additionalProperties": false
  }
}
```

**模型调用**

```json
{"artifact_ref":"D7"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃《旧河》甲稿。原件保留，正式作品未因此改动。第八章结尾如何处理仍未决定。不要替作者选定其他稿。",
      "action_status": "discarded",
      "artifact_ref": "D7",
      "decision_ref": "J7",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D7"}],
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

#### 11.3.7 同一次作者发言，分别取得两个结果

与例 2 同一回复中另一独立调用。按各自原件形成两份回执，不传一个剩余列表。13:54 稿的正式效果归原 27A，不算这两次舍弃带来的变化。

声明形状见 11.3.2。

**模型调用**

```json
{"artifact_ref":"D3"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃 13:49 交的《第五夜》早稿。原件保留，正式作品未因此改动。第二十九章正文仍按正式版本保留。",
      "action_status": "discarded",
      "artifact_ref": "D3",
      "decision_ref": "J3",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D3"}],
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

#### 11.3.8 相同提交在传输中重复抵达

承接例 1。应用识别同一作者提交、原件与动作，回读 J1。例子不授权模型发起第二次调用试探结果。

声明形状见 11.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "这次决定已办理过。《归灯》结尾修订稿已舍弃，本次没有重复办理。",
      "action_status": "discarded",
      "artifact_ref": "D1",
      "decision_ref": "J1",
      "duplicate": true,
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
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

#### 11.3.9 另一提交刚采用同一交付

本次办理前已由另一真实提交采用。不能再舍弃，也不能声称章末仍和采用前一样。

声明形状见 11.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "《归灯》结尾修订稿此前已正式采用，本次没有舍弃或回滚。要改正式内容请先核对当前版本。",
      "action_status": "already_resolved",
      "artifact_ref": "D1",
      "decision_ref": "J9",
      "prior_outcome": "accepted",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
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

#### 11.3.10 同一次请求又要采用这份手改

假设同批另有 27A 采用 D4 的手改版。应用须先识别两者对同一交付的相反操作，两项都不执行。这里只列 27B 的结果。

声明形状见 11.3.3。

**模型调用**

```json
{"artifact_ref":"D4"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "本次未执行。对《归灯》整章替换稿的采用和舍弃互相冲突。先核对作者原话与实际处置。",
      "action_status": "not_done",
      "error_code": "conflicting_answer",
      "artifact_ref": "D4",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D4"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未执行。对《归灯》整章替换稿的采用和舍弃互相冲突。先核对作者原话与实际处置。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O10",
  "budget_after": null
}
```

#### 11.3.11 后项变化，已办的前项保留

与例 4 互为对照。提交前本项确认题已更换，先前第一项已采用的决定仍在。不得回滚第一项或借旧答复操作新题。

声明形状见 11.3.4。

**模型调用**

```json
{"artifact_ref":"D5"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "本次未舍弃。周衡小传的确认题已经变化，请核对最新记录和实际处置。",
      "action_status": "not_done",
      "error_code": "question_changed",
      "artifact_ref": "D5",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D5"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未舍弃。周衡小传的确认题已经变化，请核对最新记录和实际处置。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

#### 11.3.12 错误地只舍弃手改版

刻意展示无效输入。模型不得在收到提示后径直删掉 version_ref 当作纠正。先回到原话，若只否定手改，整份稿不办。

声明形状见 11.3.3。

**模型调用**

```json
{"artifact_ref":"D4","version_ref":"V41"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "本次未执行。version_ref 不能单独舍弃一版手改，请先核对是否要放弃整份交付。不需要作者重复批准。",
      "action_status": "not_done",
      "error_code": "invalid_tool_arguments",
      "artifact_ref": "D4",
      "production_write_performed": false,
      "errors": [{"path":["version_ref"],"rule":"additionalProperties","expected":false,"actual_type":"string"}]
    },
    "source_refs": [{"ref":"D4"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未执行。version_ref 不能单独舍弃一版手改，请先核对是否要放弃整份交付。不需要作者重复批准。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O12",
  "budget_after": null
}
```

#### 11.3.13 试图把其余稿件当成一个原件

刻意展示无效输入。作者只说“其他稿”时应先核实当时指向的集合。即使集合已知，也要逐份选实际原件。

声明形状见 11.3.2。

**模型调用**

```json
{"artifact_ref":"all_others"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "本次未执行。artifact_ref 只可选本次列出的一份原件，不能传其余全部。不需要作者重复批准。",
      "action_status": "not_done",
      "error_code": "invalid_tool_arguments",
      "production_write_performed": false,
      "errors": [{"path":["artifact_ref"],"rule":"enum","expected":["D2","D3"],"actual_type":"string"}]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未执行。artifact_ref 只可选本次列出的一份原件，不能传其余全部。不需要作者重复批准。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

#### 11.3.14 新到手改改变了整份舍弃的范围

声明发出后，应用核到较新提交增加了一版作者手改，旧决定不覆盖它。无关的目录改名或其他人物手改不会因此挡住本项。

声明形状见 11.3.3。

**模型调用**

```json
{"artifact_ref":"D4"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "本次未舍弃。《归灯》整章替换稿的新增手改版需要先核对，不能把原决定扩大到变化后的范围。",
      "action_status": "not_done",
      "error_code": "adoption_action_unavailable",
      "artifact_ref": "D4",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D4"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "本次未舍弃。《归灯》整章替换稿的新增手改版需要先核对，不能把原决定扩大到变化后的范围。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O14",
  "budget_after": null
}
```

#### 11.3.15 已知有提交，结果待核

恢复时只核到已收到本次要求，未取得该项决定。若连反馈都没收到，不得自造这份 unknown。回查 25B 时用原件加 view=result，不传版本。

声明形状见 11.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "还不能确认《归灯》结尾修订稿是否已舍弃。先查原决定回执，不要重试舍弃。",
      "artifact_ref": "D1",
      "action_status": "unknown",
      "error_code": "outcome_unknown"
    },
    "source_refs": [{"ref":"D1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "还不能确认《归灯》结尾修订稿是否已舍弃。先查原决定回执，不要重试舍弃。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O15",
  "budget_after": null
}
```

#### 11.3.16 后一份事务失败

与例 7 互斥。例 2 的处置与 13:54 稿采用已生效，本项已核回滚。只报告有依据的部分，不把此前的两个结果重做。

声明形状见 11.3.2。

**模型调用**

```json
{"artifact_ref":"D3"}
```

**对应回执**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "discard_delivery",
      "summary": "13:49 交的《第五夜》早稿本次未舍弃。本项事务已回滚，请核对原处置记录。已办项保持原结果。",
      "action_status": "not_done",
      "error_code": "unavailable",
      "artifact_ref": "D3",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D3"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": "13:49 交的《第五夜》早稿本次未舍弃。本项事务已回滚，请核对原处置记录。已办项保持原结果。",
  "error_code": "unavailable",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

#### 11.3.17 另一提交已舍弃原件

办理前已核到不同提交的真实舍弃回执，不能冒领为本次办理，也不能重新生成替代稿。

声明形状见 11.3.1。

**模型调用**

```json
{"artifact_ref":"D1"}
```

**对应回执**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "《归灯》结尾修订稿此前已经舍弃。本次没有再次办理。",
      "action_status": "already_resolved",
      "artifact_ref": "D1",
      "decision_ref": "J10",
      "prior_outcome": "discarded",
      "production_write_performed": false
    },
    "source_refs": [{"ref":"D1"}],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O17",
  "budget_after": null
}
```

### 11.4 后继写作与无调用对照

- 同一句“交的那稿不要了”若只剩原件定位线索，先查 25A、25B。若确知比较的两稿身份但不知作者指哪一稿，只问这一个分歧。不要求作者查编号或再点一次确认。
- 明确只选乙稿、去掉一份比较对象、尚未作决定或仅否定某个情节，不发 27B 调用。正式确认题已经由作者直接舍弃也不调。题目关闭、稿件未入书、作品原文没有变化都不足以证明作者已舍弃。
- 后续只要核对 D1 有没有舍弃，按 25B 发 `{"artifact_ref":"D1","view":"result"}`。若仅能证明正式正文从未出现“拆信”，仍需原决定回执，不能推定舍弃。读弃稿不附带写入或作为正式前情的资格。
- [第 9 章未采用稿](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3767)曾在跨会话时被误当成前情。该例只证明有必要核稿件状态及其后继使用，并未证明当时已执行舍弃。只在弃稿试写的事件不进入成稿，仍有独立依据的剧情线、人物认知和约定应保留。

作者按方案 C 整体定稿，尚未实施。后续由 [AU11-4](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#discard-delivery-review)核对真实供给、提交、处置、重开与创作结果。

# AU11 · 找回指定交付稿和手改版

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo（G1 内 25A/25B 首批代码与确定性验证已完成。同文手改来路 BUG-040 已实窗复验。其他验收范围沿原任务）

**本步结果**　25A 找到 25B 能读的同一原件。两份同名稿不串用，BUG-034 复验内部编号不作正文命中。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="bug-034"></a>

- [ ] **BUG-034** 交付稿查找命中内部编号并把技术字符串当作稿件预览。2026-12-28 在 AU11-4 查找交付稿复核中确认，基线 `e24314b7`。同书 `log/llm-calls/dev/2026-12-26.jsonl` 物理行 380–382，主创用 `read_delivery` 查“第37章 改稿”未命中，再查“37”，实际回流首批 20 份的标题均不含 37，20 条 snippet 都是内部引用、标识或摘要串，其中七条为调用观察引用，五条为作品引用。此处证实了命中依据和预览不适用，不能断言这些稿件的可见内容都不含 37，亦未由此证明主创错改了某章。
  - [基线模型查稿入口](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L677-L713)经 [WorkSessionRepo](../../../apps/novel_persistence/lib/novel_persistence/work_session_repo.ex#L178-L220)递归遍历整个 payload 的字符串，拿第一处命中当片段。内部字段可以单独使稿件命中，也会遮住真实内容。按症状与根因查重，区别于已关闭的 [BUG-025](../VS00D-G-GAP-RECONCILIATION.md#bug-025) 指定稿来源回读。
  - 归本项查找交付稿，随该入口的设计落地整改，未修复，不改变 G1 顺序。查找依据和片段均取作者可见的已交付内容。不能只隐藏预览、屏蔽数字或依字符串长相猜字段。复验“内部编号含 37、交付文字无 37”“正文确有 37”“交付时第 37 章”三种情况，连同同名稿、真实后继模型请求及桌面找回指定稿核实。
  - **2026-12-30 代码修复及回归**：[G1 checkpoint](../VS-00G-fact-inventory-run/G1.md#g1-delivery-search-implementation)。独立 25A 按真实可见字段，原递归字符串查询退役。专项反例及既有 Agent 后继采用测试通过，真实桌面复验尚未进行，缺陷暂不关闭。

<a id="delivery-search-review"></a>

#### AU11-4 · 25A 查找交付稿（2026-12-28 作者整体定稿；2026-12-30 代码实施）

**证据与定稿。** [25A 指令及动态分支](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries)和[生产路径、实发样本、拟发声明与回执](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#search-delivery-examples)。基线 `e24314b7`。42 次查找都只给原词，23 次同页有重名稿，21 次连题名和预览都相同。37 次包含其他会话的同书交付。作者确认保留一个线索起查，章号按交付当时核，对象按真实身份核，来源限可查交付，按需组合。分页只传 cursor。纯关键词难区分历史位置，放开库存及所有筛选又容易猜错。已知引用仍直读，应用承担版本来路、可见文字和范围核实。指令、动态可选项和结果反馈整体定稿。未实施，[BUG-034](#bug-034) 未修复，未改变 G1 排期。

1. 沿[第七组分工](tool-boundaries.md#delivery-tool-review)和[同稿修订](local-revision.md#revision-delivery)先核 [BUG-034](#bug-034) 与同名同片段。核“空椅子”和含额外空格的组合词、按章号找历史稿、按同一对象找调序前稿、已知具体位置、独立备选与拟建新章。实际章序或目标来路缺证时报告未查范围，不借同名对象填空。
2. 沿 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核同源实发、动态对象和来源选项、同书跨会话、异书隔离、合法内部试稿边界、游标同版接续与失效、末页和部分覆盖。真实命中须可由后续 25B 读取其允许范围，不生成取材、等答或写权。迁移时清理旧 query 入口与重复模型指引，保持实际读稿、修订及作者操作的消费者。
3. 随 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 与 [B92](../B92-creative-capability-effectiveness-audit/creative-value.md#revision-comparison-audit) 由外部操作真实 Tauri，核作者指定第三稿为底、第二稿为参考，已知引用不额外查找。看到搜索结果不能代替实际找回和使用。核后继实际选择、应保留的文字和最终成稿，区分曾写过与正式前情。保留 25B、26、27A、27B 的独立审定和完整验收范围。

**2026-12-30 25A 实际实现（G1 内）**：`search_deliveries/v1` 唯一查找入口，已删除 `read_delivery` query 和 WorkSessionRepo 递归技术字段查找；查询、章号、实际目标/来源、组合及同一结果版本续查的代码与测试见 [G1](../VS-00G-fact-inventory-run/G1.md#g1-delivery-search-implementation)。不改变当前排期；25B 原件直读已与查询分开，短版本身份及续读迁移见下方第一截面。实窗及真实模型 25A/B 共用场景待验。

<a id="delivery-read-review"></a>

#### AU11-4 · 25B 查阅指定稿件（2026-12-28 作者整体定稿；2026-12-30 第一截面已实现）

<a id="bug-040"></a>

- [x] **BUG-040** 同一正文稿多次提交相同手改，查稿时只能还原其中一次来路。2026-12-31 静态核查，基线 `e3677290` 加当前 G1 工作区。[25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7631)及[同一交付内的版本](../../../docs/design/notes/2026-12-29-current-manuscript-context.md#L117)要求保留每次提交来历，[同值示例](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#case-23)又要求如实说明没有文字变化。
  - [原提交](../../../apps/novel_persistence/lib/novel_persistence/interaction_repo.ex#L13-L33)有各自的投递号。[手改索引](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L713-L720)按正文和可选章名的摘要只留首项，并排除与原件同值的项。[跨会话候选版本](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L522-L570)再次按摘要取首项。[读回](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L468-L503)据此生成手改来源。差距在版本选择和来路投影，原始提交仍在。这里不涉及两份不同交付稿被合并，未据此认定已错写正式稿。
  - 复验沿[既有手改修订](../../../apps/novel_application/test/novel_application/authoring_agent_test.exs#L6598)与[指定版采用](../../../apps/novel_application/test/novel_application/authoring_agent_test.exs#L6847)。用同一原稿先后提交同样手改，再指定后一次。查稿、修订来路及采用都应指向实际所选提交。原文可共用，决定和授权各归原提交。改回原文时能回查提交，不能虚报改字。关联[整卷稿](volume-outline.md#bug-041)。
  - 2026-12-31，`e3677290` 加本批工作区。原手改用例先复现第二次指定稿读回 `author_input:earlier`。现沿原件、会话和投递生成手改版本，读取和执行从同一提交取稿，正式决定独立保存所选手改来源。退役正文同值去重、按题名和正文摘要还原手改、选区重复比对原字的旧路径。保留选区身份、合法范围、未改文字和版本失效判据。
  - 同批 Tauri 与 Splash 实窗。在《落潮邮局》会话 `aa02878c-4791-4ba9-b2f6-4e56fc2a208a` 找到上个会话《回音》第一稿 `art_myb9553o_6q`，作者手改开头，连续两次提交相同正文。实发 `log/llm-calls/dev/2026-12-31.jsonl` 第 212、214 行分别读到 `7e096d07337886c7da0b02ae`、`8655482b8f96ab34234836c6` 两个版本。215 行修订沿第二次提交 `message_e07780da-b595-458e-9d7b-875c86deb831` 仅换末段，216、217 行含完整合并稿，E01–E37 同版复核后交付 `art_mybbddg7_22g`。确认写入后第七章正文与复核和交付一致，章名、开头手改与其余文字都保留。

**四层落实与验收**　同章有两份同名稿，作者改过乙稿，主创还需参考甲稿。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 认准作者指定的一版，查阅参考稿不改变修改目标。 | 不能凭最后读过、题名相同或内容相同替作者选稿。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [25A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries) 查找，[25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 读指定版本、范围或历史依据。已知原件可直读。 | 内部编号不作为正文命中或预览。命中、部分读到、读全分别反馈。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 给交付出处、已提交手改、当前所指版本与未读范围，标清历史和现值。 | 乙有两个手改版时能选准，甲仍只作参考，未发送文字不进入请求。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 同书跨会话按原件与用途重新核权，异书同名隔离。 | 旧稿可回查不自动可改。选版不清能查明，过期引用不指向新版。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　沿 BUG-034 查作者可见片段，跨页读乙、查甲再改乙。对照原件、后续请求及交付差异，甲和另一手改版均保留。

**证据与定稿。** [25B 工具级指令及条件反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery)和[实发证据、选择依据、声明与回执](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#read-delivery-examples)。基线 `e24314b7`。307 次交付原件阅读和 31 次内部稿阅读中，交付原件有 79 次 partial，43 次已无后页。6 次模型响应各有两次不同稿的定点阅读。作者确认一次读一份，已知引用直读，只有无法唯一定位时明确选版。按需读结尾、选段、历史取材或实际处置。应用核当前请求同版覆盖和真实授权，不能仅按页尾、旧稿名或手改时间推定。工具级指令、参数、动态选项及结果反馈整体定稿。未实施或验收，G1 顺序不变。

**2026-12-30 25B 代码第一截面**：[G1](../VS-00G-fact-inventory-run/G1.md#g1-delivery-read-implementation) 已替换原生输入、输出身份和续页合约，原稿真实版本条件供给及确切手改/旧版对照、同版分页、正式处置与影响消费者的回归通过。剩余按指定 view 实现 ending、selection、sources、result 的真实范围与资格，并核历史取材/处置结果分片及实际模型桌面场景。仍为 todo，不改变 G1 或 NEXT 顺序。

**2026-12-30 25B 独立查阅范围**：[G1](../VS-00G-fact-inventory-run/G1.md#g1-delivery-read-views) 已实现按实际稿件和版的 ending/selection、原件独立 sources/result 及各自 cursor/覆盖，末尾不算整稿读全、选区仅严格绑定原字，历史取材和实际处置不能作为写权。真实 Agent Stub 与受影响回归通过；结构化手改独立版本、真实模型及实窗仍待收口，当前排期不变。

**2026-12-30 25B 结构化版本收口**：沿 [G1](../VS-00G-fact-inventory-run/G1.md#g1-delivery-read-views) 的实际提交与裁决分别还原原稿、逐次手改和可核实采用版；不以合并后的编辑冒充某次提交，历史衍生预览不能由当前正式作品重演。已有业务编辑消费保持不变。人物答复、整卷附稿、全书大纲采用版、相同文字不同提交、多页设定分片的专项反例通过。25A/B 代码 checkpoint 已收口；当前 G1 仍 doing，真实桌面、真实模型及 B103 长书性能待验；保持原任务次序，继续 26、27A、27B。


1. 沿 [25A](#delivery-search-review)、[同一稿的修订与交付](local-revision.md#revision-delivery)和 [18A](append.md#append-prose-review)、[18B](local-revision.md#revise-prose-review)、[18C](rewrite.md#rewrite-prose-review)、[18D](formatting.md#format-prose-review) 核[第 30 章](../VS00D-G-GAP-RECONCILIATION.md#L4182-L4197)多原件对照、已知引用直读、同名分支、发送时手改和严格选区。对照末尾、普通翻页、只改拟建章名、缺页、资料分片、局部对照、分段预览及内部试稿。读参考稿不能改变底稿，同稿旧版不能覆盖作者新改动。保留[错版本反馈](../VS00D-G-GAP-RECONCILIATION.md#bug-020)核验。
2. 随 [B67](../B67-revision-aware-ledger-maintenance/trace.md#source-trace-100) 核第 66、84、100 章按稿取材、沿用、新选、材料缺口与当前依据。沿 [23B](confirmation.md#delivery-confirmation-review)、[24](creative-questions.md#resolve-question-review)、B101、[B105 CP2](../B105-authoring-hooks/CP2.md#L12) 和 27A、27B 区分交付、手改、实际采用、舍弃、另行兑现和正式现值。中断回查不能造成重复办理。跨会话核原件及手改实际归属，跨作品、未发编辑和旧权限均不能串用。
3. 同 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、[B92](../B92-creative-capability-effectiveness-audit/creative-value.md#revision-comparison-audit) 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核原调用、配对结果、当前真实后继请求收到的同版范围以及实际续写与修订。外部操作真实 Tauri，核阅读、手改、历史回查、重新打开、交稿与正式版本。同步迁移现有 Application 使用旧引用的调用和指引，静态示例不能代替真实验证。

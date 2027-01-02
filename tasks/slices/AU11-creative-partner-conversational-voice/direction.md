# AU11 · 作者取舍的查阅、记录、修订和撤回

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　20 查当前要求，21 的新增、修订、撤回按真实范围生效。拿临时试稿和正式改向做对照。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="decision-read-review"></a>

#### AU11-4 · 20 查阅作者取舍（2026-12-28 整体定稿，独立入口未实施）

**四层落实与验收**　作者先说“这稿试一下”，再明确改长期方向，只撤回其中一条限制。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创识别本稿、单章及持续决定，保留未变条件。 | 试写不改全书走向，正式改向后不再按旧选择催促。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [20](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions) 查，[21A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-author-decisions) 新增，[21B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-author-decisions) 修订，[21C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-author-decisions) 撤回。每项只办对应效果。 | 先查已有取舍，已有依据不强求重述。改一项不整组重建。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 给当前有效内容、范围、原话及冲突线索，变化后刷新受影响的取舍。 | 旧页失效能重取未变项，同句其他限制和暂缓事项各自保留。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 依据作者实际发言逐项核版本、条件和处理结果。 | 撤回不复活前版。外层调用成功但分项未办时不能报已生效。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　用第 39 章同句多项对照部分成功和重放。读回现值、下次请求与下一章实际写法，核局部意见没有扩大全书范围。

**设计已定。** 作者确认 [20 的说明、参数、动态选项及反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions)，见[现状、四种声明和九份回执](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#decision-read-examples)。基线 `e24314b7`。同一百章作品 12 月 24–28 日原始请求中，85 次查有效决定、34 次查暂缓，22 次运行两者都查过。结果没有续页，未验证历史、分片和合查。G1 排期及实施授权不变。

**2026-12-29 · 第三维[当前有效取舍](../../../docs/design/notes/2026-12-29-effective-author-decisions.md#proof)的信息分工和维护原则已按方案 C 确认。20 指令保持定稿，第三维[模型可见原文和 48 个场景](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#scenes)已整体定稿，尚未实施。** 本次只看同一作品 26-37 至 28-308 的 1,678 次状态 200 的主创请求，按会话及调用号去重，60 次查已定、30 次查暂缓。38 个读回的决定版本中 27 个没有对象引用。沿 27-211/27、50–51、74 核局部保留的代词来路，联动 21B。沿 28-302 至 304 核发新题前的暂缓查阅、最新时机与实际登记结果，联动 22C、23A。已定与暂缓分别核实，应用主动提供的线索不算主创已经查过。先核 15–22 的完整回执免重复、换会话取回、旧页过期与只撤一项，再核 40–42 提问前缺来源与已补齐的不同供给。

1. 沿 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核作者已明确改向、同书新会话、当前稿局部反馈与正文仍沿旧写法的对照。已有当前有效依据可直接使用，仍缺原话或对象时从 20 精确补读。分别查无小传的人物、同名、只在本章、全书约定和身份未绑定。不能把当前查空说成从未讨论，不能扩大范围。
2. 核[同一项原文与版本](../../../docs/design/adr/ADR-0038-work-author-decisions.md#L122-L133)、保留部分、撤回、明确留白、点选与手写、暂缓去向、异版续页、历史与失效材料。真实读口提供什么，模型才见到什么参数和目标。同步检查取材、提问、同书原件和会话历史的不同资格，不把跨会话来源变成整段旧消息读取权限。未迁移实际消费者前不退出现有能力。
3. 按 B71、B42 和 [B92](../B92-creative-capability-effectiveness-audit/creative-value.md#authoring-value-cases) 对照同源实际调用、回执、后继请求、材料选择及成稿。真实 Tauri 对照无需提问的收信情节、确需决定死因的后文、已答后继续、改口与撤回后重开和换书，检查作者是否被迫重述、有效决定是否得到遵守、正式原文是否保全。仅完成文档、样例或单工具接线不能签收。

<a id="decision-record-review"></a>

#### AU11-4 · 21A 新增作者取舍（2026-12-28 整体定稿）

**设计已定。** 沿[第六组方案 C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#author-collaboration-scope)，本项只管新增已定取舍及原暂缓问题的首次定案。[21A 指令、动态参数和反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-author-decisions)与[现状、声明及回执对照](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#decision-record-examples)已整体定稿。基线 `e24314b7`，同一百章作品 53 次含新增的调用中有 18 次多项，29 次外层成功但只见未解决项。不能据此判定作者需要重说。该次定稿的实施与验收沿 G1 原排期承接。

**2026-12-31 实施与实窗。** 21A 独立登记按真实来源和连续引文执行，新增与首次定案沿原事务。旧综合工具只处理修订、撤回和暂缓。已在 [G1 合批](../VS-00G-fact-inventory-run/G1.md#g1-direction-and-final-review) 证实两项自然表达的全书方向生效并进入同书新会话。其他范围与改向场景沿原任务验收。

**作者澄清。** 凡设计要求主创收到作者原话，应用都应沿真实提交直接提供原文，以提交的来源和流转关系确定身份。具体差距见 [G1 原话供给](../VS-00G-fact-inventory-run/G1.md#g1-author-source)。21A 继续区分原话出处和一条发言中独立生效的各项决定。此前提出用主创归纳替代选句的建议撤回。

1. 核[作用域和同书接续](../VS-00G-fact-inventory-run/character-sources.md#对话决定的跨会话使用)及[父子主线改口](../B92-creative-capability-effectiveness-audit/preparation.md#L116-L127)。当前发言、已提交答复、较早讨论与只读试接的资格分开。按实际声明核单来源和多来源、选句重复、条件及否定、单稿和限定本章、未建章、身份未有小传和同名人物。无需作者复述，不自行指定全书范围。真实原件与无关已定项不变。
2. 对照[第 39 章](../../../docs/design/notes/2026-12-26-tool-instructions.md#L24-L26)、同一句明确对多个目标生效和同一目标竞争。沿原事务、原回执、历史与现有后台消费核分项未办、整批拒绝、原提交重放、已失效、断线和回执未知。沿[稍后决定](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#稍后决定的必答与免打扰对照)核同组答复、主对话主动定案、只答部分、点选已经生效与试写。原暂缓状态随真实结果接续，不新建重复决定。
3. B71、B42 对照同源实际声明、输入、选择、提交、下一次请求和真实取材。B92 与真实 Tauri 核作者看到的有效范围，换会话续写能遵守人物动机、暂缓和有意留白，换书不串入。同轮另一稿不能引用尚未返回的结果。保留修订、撤回与交付工具的既有资格，后续按各自定稿迁移。示例检查不签收生产能力。

<a id="decision-revision-review"></a>

#### AU11-4 · 21B 修订作者取舍（2026-12-28 整体定稿；2026-12-31 独立入口实施）

**2026-12-31 实施 checkpoint。** 独立入口 `revise_author_decisions` 已实现（`NovelApplication.WorkDecisionRevision`，规则归 `NovelDomain.WorkDecision.revise/5`）：整项用 `replace="whole"`，局部从目标当前 `statement` 选被替代的旧原话并用 `keep` 逐项保留其余实质内容；`target_ref` 只来自本轮已读全且版本仍有效的当前取舍或当前方向供给。旧 `identify_author_decisions` 的 `adjust` 分支已退役，相关测试迁到新入口。`as_condition` 条件承接未开放；真实模型与桌面实窗沿 G1 原任务继续。

<a id="bug-042"></a>

- [x] **BUG-042** 作者直接调整取舍时，发送失败后重新编辑再改回同文，仍沿用上次提交号。2026-12-31 静态核查，基线 `e3677290` 加当前 G1 工作区。这里是对话回执或档案里的直接调整，与主对话投递和模型选择取舍原句分开。
  - 修复前，[编辑器](../../../frontend/src/components/shared/WorkDecisions.tsx#L19-L48)在每次改字时已有新的 [DecisionEdit](../../../frontend/src/lib/workDecisions.ts#L37-L55)，保存时只交出动作和文字。提交端按作品、会话、动作及文字相等复用编号，失败后保留上次尝试。原项未换版时，先把甲改为乙、提交未确认，再改成丙后改回乙，会认作上次尝试。没有证据显示已重复写入。若原项已换版，现有目标版本校验仍有效。
  - 依 [ADR-0038](../../../docs/design/adr/ADR-0038-work-author-decisions.md#L101-L105) 区分查询原结果、重新编辑和实际无变化。复验沿[现有编辑用例](../../../frontend/src/lib/__tests__/socket.test.ts#L435)和[旧窗口重试](../../../apps/novel_application/test/novel_application/work_decisions_test.exs#L2962)，核迟到结果不会让旧版再生效。不能只删文字比较后无条件换号重发。
  - 2026-12-31，`e3677290` 加本批工作区。[直接调整](../../../frontend/src/hooks/useWorkDecisions.ts#L61-L92)沿编辑实例、会话及原动作持有本次提交。[查收和再发](../../../frontend/src/lib/socket.ts#L666-L716)分开，手动重试只在查无凭据时再送。超时后刷新并按提交号查一次，不据列表内容猜成功。[持久回执](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L723-L776)返回原结果和当前效力，已占用编号拒绝再写。未改变主创登记多条取舍或档案版本冲突规则。
  - 同批实窗用本轮独占且空闲的 Phoenix 暂缓处理 23 秒后恢复。首次调整「想写得温暖克制」已生效，提示却仍为结果未知。修正后在同一窗口复验「这本书是一个海边小镇的故事」。16:47:57 一次 `author_action`，再一次 `get_work_decision_receipt` 仅带作品、会话及 `message_159eee27-6fe1-45ae-9210-563a9beb1368`，无二次写入。界面显示已查到保存记录，重开仍只有一个有效版本。两次调整各自沿用原记录的前版关系。失败后再编辑回同文另发、原稿不变时重试查收与撤销后查原回执由直接测试验证，本场未模拟永久丢包。

**设计已定。** [21B 四段说明、参数与结果](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-author-decisions)及[实际证据、四份声明和九组示例](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#decision-revision-examples)已整体定稿。基线 `e24314b7`。同一百章作品 9 次含已定取舍调整的调用包括重试，2 次提交。26/447 的局部保留覆盖旧项 69 字符中的 66 个，余下仅为标点。维持原 G1 次序，设计审阅不启动实施。

1. 对照[父子主线与情感走向](../B92-creative-capability-effectiveness-audit/preparation.md#L125-L127)，原来分别登记和误合在一项两种状况均保住主题。沿 [20](#decision-read-review) 读全当前有效版，核旧片段、条件、作者本次新原话和原项保留来历。整项明确选择，局部核实际替换、遗漏与重叠。条件只有随同一决定进入查阅、取材、后继创作和再次修订时才能开放。没有对应能力时不能整项覆盖。
2. 保留[原有提交边界](../../../docs/design/adr/ADR-0038-work-author-decisions.md#L97-L109)。对照[第 39 章](../VS00D-G-GAP-RECONCILIATION.md#L2197-L2199)纠正范围、同名、同一原话多目标、同目标竞争、同批形状拒绝、业务部分成功、换版重放与断线。核单一目标事务完整、独立保留可追溯、真实分项回执、旧稿来源和同一版本的当前效力。与 21A 共用来源与幂等核准，不把首次定案、仅撤回、试写或换稿归入 21B。
3. 沿 B71、B42、B92 与 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核物理请求的真实来源、选项和新回执、后继取材及作者看到的下一稿。真实 Tauri 核改口、按原文回答、按新方向接写、必要衔接提示、不同会话与作品、再次改口和旧项不复活。原正文与未涉及的决定无授权不动。不得以调用成功或静态声明通过代替真实验收。

<a id="decision-withdrawal-review"></a>

#### AU11-4 · 21C 撤回作者取舍（2026-12-28 整体定稿；2026-12-31 独立入口实施）

**2026-12-31 实施 checkpoint。** 独立入口 `withdraw_author_decisions` 已实现（`NovelApplication.WorkDecisionWithdrawal`，领域规则 `NovelDomain.WorkDecision.withdraw/5`；已读目标经 `WorkDecisionTargets` 共用）：整组 `withdraw="whole"` 可列多个 `target_refs`（同一句授权，各目标分别撤回）；局部仅一个目标，`withdraw` 选要撤的旧话、`keep` 保留仍独立成立的旧原话。旧 `identify_author_decisions` 的 withdraw 分支已退役（旧工具现仅剩 defer）。真实模型与桌面实窗沿 G1 原任务继续。

**设计已定。** [21C 说明、动态选项、参数与反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-author-decisions)及[源码、实发与九组示例](../../../docs/design/notes/2026-12-28-author-collaboration-tools.md#decision-withdrawal-examples)已整体定稿。基线 `e24314b7`。百章同一作品四次运行中有 24 次调用含撤回，16 次只有未办项而外层成功，2 次缺 keep 被拒。第 39 章原任务已记录最终撤回事实。保留 G1 次序和现有授权范围。

1. 沿 [20](#decision-read-review)、[21A](#decision-record-review)、[21B](#decision-revision-review) 同源核对实际供给、当前身份、目标、来源与操作冲突。对照[第 13 章](../VS00D-G-GAP-RECONCILIATION.md#L1719-L1725)和[第 39 章](../VS00D-G-GAP-RECONCILIATION.md#L2197-L2204)同句多目标、同目标重复与竞争、重放、部分成功、参数拒绝和事务回滚。一次明确授权能够办理多个独立目标，不能靠关闭原句防重或强迫作者重复发话解决。已在界面撤回时不再执行。
2. 独立验证整项、同一合并项撤一处及撤多处、应当继续有效的原话和限定、撤掉例外反而扩大限制、暂缓、试写、仅舍弃稿件、明确替代要求。保护作者实际原话、原范围及其他决定。撤回不恢复原先版本，未读到不代表已撤回。无法保住有效条件时保留原决定，报告未办。对象或范围迁移缺口仍按 21B 的边界保留。
3. 沿 B71、B42、B92 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核真实模型请求、事务与分项目标回执、旧稿历史和新稿材料。真实 Tauri 核重新打开、同书换会话、换书、作者不再重复办理。撤销“儿子必须原谅父亲”后不强制和解或决裂，保留正式原文和其他有效依据，按委托继续写。未运行新入口或真实桌面时不能以文档检查签收。

**2027-01-02 真实反例及纠正（[G1 合验](../VS-00G-fact-inventory-run/G1.md)；HTTP 67–71）。** 作者只为尚未创建的第8章选择老人真正动身，并要求记录构思、暂不写正文。模型 67 同时调用 `record_author_decisions`，scope=work，取原句「让老人真的走出去吧」，应用实际 committed 且终答承认全书范围。现行工具说明已明确只适用全书才选 work、只改眼前一版不记、限定已有章用真实 read_chapter 引用；尚未建章不能直接使用该章引用，而 04 的真实作用域是章位置/工作设计。因而不能将此样本简单判为 JSON 校验缺失；首先区分模型范围判断与未建章时应用提供的决策表达能力，核原有设计中未建章、临时章设计、长期决定之间的职责（不新造平行规则表或关键词判断）。普通作者随后要求撤掉全书约定而留第8章设计，70 实调 withdraw_author_decisions 精确原引用，实际 active=false；71 实际终答与 UI 均正确说明已撤销，章工作设计的旧回执仍可在 propose_prose 声明出现。其材料依据含该已撤回决定，需按 04→17 当前版绑定进一步核对，不能仅凭枚举判定可交稿。未交/未采用正文，实际章目录不变。保留反例、按本任务核定必要性，不提前改机制或改变 NEXT。
**后续源码反查。** VS-00M §21.2.1 已确认普通新增分支必须实际供给「只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。」67 的实发完整 description 及 WorkDecisionTool.specs/supply 均缺该条件原文，已定位设计→实现→实际请求的明确遗漏；同时字段说明已有范围约束而模型仍扩大了范围，不能将行为完全归因于遗漏。另核 ChapterWorkBasis.available_refs 目前仅检查实际同会话回执、版本哈希及位置，未核材料当前版本；ChapterWork.bind 执行时才调用 CreativeMaterialRepo.verify，决定版本以 WorkDecisionRepo.find 当前记录为准，撤回更新 revision。需按既有「只列当前合法选择」契约统一目录资格和执行资格，并区分历史设计保留/当前可交稿资格。实际绑定未运行，不宣称真实 stale 拒绝已验证；后续先核该链与已定设计再落地。

**已按定稿收敛（2027-01-02）。** WorkDecisionTool.supply 恢复普通新增分支未建章范围说明、单/多来源提示、实际 later 条件和结果解释；未调整原取舍写入结构或以程序推断作者语义。真实供给测试断言说明进入实际 RequestIR，现有「提案依据」用例联验同章两份工作设计，撤回一项后只供应仍有效的设计引用，历史回执保留；直接绑定失效依据仍拒绝。7项受影响机制测试通过，尚需同一普通作者表达的实模对照，不将已定指令到位等同模型判断必然正确。见 G1 原任务本批记录。
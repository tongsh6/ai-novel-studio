# B105 · 创作 Hook 的执行器注册与调度

- 状态　**doing（CP1–CP3 代码及首批真实桌面验证，CP4 部分）**。2026-12-27 作者确认[首期 Hook 机制](../../docs/design/domain/25-maintenance-hooks.md#hook-refactor)整体定稿。CP0 已完成；2026-12-30 CP1 已完成真实人物取舍的静态挂接、事务登记、即时重读与逐项结果通知，真实传输的模型准入、独立领取和退出旧全局停派已实现，CP1 实窗本机模型让路与成功恢复已实证；CP2 已迁移正式变更兑现核对，CP3 已迁移真实读章与分页复用，受影响 200 项测试通过；CP2/CP3 首批实际保存兑现及短章后台补查均实证；CP4 同书独立确定性工作与本地实际传输协调已核，完整应用重开、跨书等仍缺。新增 [BUG-039](B105-authoring-hooks/CP2.md#bug-039) 最终回复误归因。
- 类型　行为、持久化与工作台投影。首个作者场景是修改人物住处后立即续写，随后核对原提案及跨章人物经历。
- 下一步　[CP4 并发、重开与收口](#hook-recovery)，收口实窗缺证并沿处置反馈核 BUG-039，后续合批补真实重开与适用场景。百章观察收口后按 [NEXT](../NEXT.md) 与 G2、G3 协同推进。实施、模型调用和资源使用沿既有授权边界。


## 分文档入口

[全部子文档](B105-authoring-hooks/README.md) · [当前排期](../NEXT.md)

按本次操作打开下表中的原文。各步的进度、反例及验收记录随对应子文档维护，整体状态、共同约束和剩余范围仍归本任务。

**执行步骤**

- <a id="hook-character"></a>[人物改口、即时重读与小传整理](B105-authoring-hooks/CP1.md)
- <a id="hook-fulfilled"></a>[正式变更后核对旧稿是否兑现](B105-authoring-hooks/CP2.md)
- <a id="hook-reading"></a>[读章后分页补查人物经历](B105-authoring-hooks/CP3.md)
- <a id="hook-recovery"></a>[并发、重开与旧分派退出](B105-authoring-hooks/CP4.md)

## 1. 要解决的问题

作者改口、改旧章或亲自保存资料后，应该可以立即继续写。后台整理要跟上真实变化，不能拖住作者、重问已经解决的问题或把过时的内容带回来。

目前触发条件分散在多处保存和通知代码中。队列知道如何判断具体文学对象，消费者再按另一套分支决定做什么。新增一项工作很容易同时改动业务提交、排队、调度与结果保存。本任务让同一事实可以绑定多项工作，各自按正确的时机和来源执行，保留原有的作者操作及有效结果。

**为何单列。** [P1](VS00D-G-GAP-RECONCILIATION.md#随创作消化待采纳项)负责作品与创作决定的真实效果，[VS-00G](VS-00G-fact-inventory-run.md#knowledge-delivery)负责资料可用，[B92](B92-creative-capability-effectiveness-audit/creative-value.md#hook-delivery)负责判断额外触发有没有创作收益。三者都不能单独交付跨业务的注册、执行顺序、并发控制和旧路径退役。B105 只维护这次共同迁移的执行状态，具体能力仍在[原任务](../2026-10-27-design-to-execution-reconciliation.md#hook-task-routing)验收。

<a id="hook-baseline"></a>

## 2. 源码、实物与差额

**2026-12-27，主检出 `a6c86115`。** 以下按实际入口和读回核对。[领域总览](../../docs/design/domain/20-novel-domain-overview.md#hook-registration-scope)已有注册方向，[旧工程目录示例](../../docs/design/tech-stack/12-development.md#L57)中的 `hook_registry.ex` 和 `hook_registration.ex` 在当前生产路径没有对应模块。现有 Agent 事件注册用于消息订阅，工作台的 React Hooks 用于界面交互，均不负责下表的任务分派。

| 已核链路 | 现行行为 | 重构中的处理 |
|---|---|---|
| [直接操作](../../apps/novel_application/lib/novel_application/adoption_service.ex#L11)、[问答写入](../../apps/novel_application/lib/novel_application/agent_tools.ex#L594)、[会话提交](../../apps/novel_application/lib/novel_application/session_history.ex#L53) | 多处发出唤醒。保存工具消息也能唤醒调度。真正登记看[正式动作](../../apps/novel_persistence/lib/novel_persistence/interaction_repo.ex#L301)和[取舍](../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L415) | 沿[问答事务](../../apps/novel_persistence/lib/novel_persistence/author_question_resolution.ex#L113)、对话批次和作者直接操作分别核对相同效果的来源。用实际提交身份登记。保留启动、模型配置恢复和前台让路后的调度入口，唤醒次数不等于业务发生次数 |
| [交付保存](../../apps/novel_persistence/lib/novel_persistence/authoring_session_log.ex#L130)与[交付内容](../../apps/novel_persistence/lib/novel_persistence/interaction_repo.ex#L157) | 新交付的内容包含 `turn_result`，[已有登记条件](../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L42)只匹配 `author_decision`。新小传交付自动入队已在 [P1](VS00D-G-GAP-RECONCILIATION.md#L2125)退役 | 迁移后移除无效果的登记调用，保留真实交付、原件查阅与另行确认。问答已在其他事务生效的效果不能因稍后交付再做一次 |
| [作品资料与人物](../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1338) → [整份兑现规则](../../apps/novel_domain/lib/novel_domain/fulfilled_proposal.ex#L9) | `profile`、`character` 按实际来源核对。人物新建有 `profile`，修订才有 `changes.after`。新建也登记，但不能以该回执匹配旧修订稿。当前匹配先取本书交付再筛选 | 把筛选移到实际来源，保留新建时旧归纳失效。核实无其他用途后省去这类空核对。按变更对象查相关在先原件，保留跨会话、完整兑现、部分未决、同名隔离和 `fulfilled_by` 实际归属 |
| [人物取舍](../../apps/novel_application/lib/novel_application/work_review.ex#L68) → [整理输入](../../apps/novel_application/lib/novel_application/review_analysis.ex#L122) | `decision` 只指向人物。当前无派生结果、无正式档案记录、同页至少两条且均为全书范围才整理。[人物页](../../frontend/src/components/archive/PeoplePanel.tsx#L198)和[主创](../../apps/novel_application/lib/novel_application/work_archive_service.ex#L405)读取派生小传 | 迁移先保行为。条数、单页和范围条件是否适合实际写作，随 G2 复核，不能上升为所有执行器的条件 |
| [读章和选段](../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L67) → [按页保存](../../apps/novel_application/lib/novel_application/work_review.ex#L78) | 采纳正文登记 `unread_chapter`，成功读到可达章才转成 `chapter`。前台当场选段可消化尚未领取的同章补查。换版清理旧结果并撤回旧领取 | 保留按页续读、原段与称呼依据、局部纠正、迟到结果保护。选一处不证明完整覆盖，详见 [P1 的范围裁决](VS00D-G-GAP-RECONCILIATION.md#L3569) |
| [队列领取](../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L102) → [调度](../../apps/novel_application/lib/novel_application/review_dispatch.ex#L51) → [处理](../../apps/novel_application/lib/novel_application/work_review.ex#L13) | 先选最早就绪任务所属作品，再领同书最多 32 条。当前调度实例只运行一批，批内按处理对象分组、排序后串行。前台占用可请求取消，失败按领取范围释放 | 保留事务去重、领取期限、重试、重开与前台优先。改为按实际资源、业务前置结果和冲突范围选取可并发的工作，各自持有领取凭证 |
| [完成通知](../../apps/novel_application/lib/novel_application/review_dispatch.ex#L98) → [Channel](../../apps/novel_web/lib/novel_web/channels/workspace_channel.ex#L111) → [工作台](../../frontend/src/hooks/useWorkspaceConnection.ts#L77) | 当前批次结束会通知重读，包括让路或失败。界面通过查询取得事实 | 每项实际变化可独立通知，不等其他在途工作。保留断线重读。不能从一次通知或队列变空推断成功，避免重复派发和无变更的刷新 |

**运行证据的范围。** 开发库只读核对《天龙八部神游记》的 77 章观察截面，最新会话消息时间为北京时间 19:50:50。按正式效果类型计，有 77 条正文、11 条人物和 8 条世界设定回执。人物分为 8 条带新建资料、3 条带修订后值的回执。队列当时仅有 2 项未读章，整理结果有 70 章共 1,604 条选段和 1 份人物归纳。这些数据说明书中已有相应来源和整理结果，不能推算过去执行次数、遗漏率、实际取用或成稿正确性。此前 [76 章样本](B92-creative-capability-effectiveness-audit/creative-value.md#hook-evidence)保留原时间窗口。世界设定已有写入，尚无世界规则分项执行器。

## 3. 开工检查

| 检查 | 完整交付要求 |
|---|---|
| 契约 | [Hook 注册和分工](../../docs/design/domain/25-maintenance-hooks.md#hook-registration)、[作品变化队列](../../docs/design/domain/25-maintenance-hooks.md#作品变化任务队列)、[VS-04](../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)、[VS-00G](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理)、[ADR-0040](../../docs/design/adr/ADR-0040-character-passages-and-drafts.md) |
| 不变量 | 原业务拥有授权、真实来源和提交。回滚不留任务。过时结果不能复活。重试只覆盖未完成范围。先前已实现不等于作者本次确认，整理不给正式写权 |
| 边界 | Application 管注册、就绪选择和业务让路，Persistence 同事务登记且按领取范围提交，Domain 沿用纯业务判断。Agent 在真实传输入口协调同一本地模型。Web 与前端消费真实通知和查询。保持现有应用依赖方向和请求协议 |
| 首个消费者 | 作者在对话里改口后立即打开人物页，再让主创续写。已有页面应先读到生效取舍，稍后可回查有依据的更新 |
| 证明 | 下列各步复用直接产品测试和现有真实入口。区分代码、实际提交、真实模型行为、成稿与界面，不给验收驱动添加自测 |
| 验收驱动 | 从仓库统一开发入口启动真实 Tauri，用现有系统 UI 外部操作驱动工作台。查原对话、人物页、原章、重连和重开，交叉核对同书提交及请求。产品验收感知为零 |
| 探索 | 通过已有取舍、人物和人物经历查阅、正文搜索与读章回到有效原文。分别核基础供给、执行器整理输入、主创主动观察、后继实发请求、实际选择的 `used_materials` 与成稿。后台见过的内容不算主创已读。保留有意留白与独立来源 |

<a id="hook-start"></a>

## 4. 首期实施顺序与退出条件

**四层落实与验收**　同一人物改口带来即时重读和小传整理，读章补查与提案兑现各有触发事实。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创保留文学取舍。后台按指定来源整理，不判断作者是否应该采用。 | 无需后台完成即可按新决定继续写，整理结论不能成为新的写权。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 沿已有注册和调度，区分确定性核对与当页模型提交。 | 同一触发下各执行器各办所需工作，未启用的候选不派发。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 声明每项依赖、资源和版本。只给该执行所需页，续接时核对已有结果。 | 前台改口后旧页退出，独立核对无需等待模型空闲。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 核真实业务登记、执行资格、撤销、提交及恢复，保留来源关系。 | 同模型无交叠，独立工作可并发。断连后只补缺项，异书不串。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　依次沿[人物改口](B105-authoring-hooks/CP1.md)、[兑现核对](B105-authoring-hooks/CP2.md)与[分页补查](B105-authoring-hooks/CP3.md)、[并发恢复](B105-authoring-hooks/CP4.md)取证。保留依赖次序及原授权条件，查实际调用与下一次作者所见。

**2026-12-27 首期范围已确认。** 作者原话“首期先把 hook 机制设计完整，迁移现有的执行器，新增执行器后续再逐个设计”。[首期设计](../../docs/design/domain/25-maintenance-hooks.md#hook-first-phase)覆盖现有工作台刷新、旧提案兑现核对、人物小传整理和已读章经历补查。按现有真实业务逐条替换，首期不增加业务执行器、模型调用场景或新的交稿检查。

**启动与第一步。** 百章观察收口、按排期启动实施后，先核当前主检出与[源码基线](#hook-baseline)的差异，核对已有任务、领取和整理进度。以同一人物的住处由城里改到渡口为首例，沿真实取舍提交到工作台重读、后台小传整理及提交后的再次刷新，先保住原有作者操作和结果。与 [G2](VS-00G-fact-inventory-run/G2.md#character-profile-scope) 共用改口场景，与 [G3](VS-00G-fact-inventory-run/G3.md#experience-implementation-scope) 共用读章及后续取用场景。B105 负责执行机制，资料是否准确可用仍由 G2、G3 分别验证。

| 步骤 | 依赖和实施动作 | 通过条件与反例 |
|---|---|---|
| CP0 · 机制设计，**done** | 2026-12-27 作者确认当前方案整体定稿，含[静态注册](#hook-bindings)、[显式依赖](#hook-dependency-proof)、[按资源并发](#hook-concurrency)、结果归属与中断恢复 | 仅关闭设计评审。保留单批执行的现状证据，后续按真实迁移结果验收 |
| [CP1](B105-authoring-hooks/CP1.md) | 人物改口、即时重读与小传整理 | 见本步原文 |
| [CP2](B105-authoring-hooks/CP2.md) | 正式变更后核对旧稿是否兑现 | 见本步原文 |
| [CP3](B105-authoring-hooks/CP3.md) | 读章后分页补查人物经历 | 见本步原文 |
| [CP4](B105-authoring-hooks/CP4.md) | 并发、重开与旧分派退出 | 见本步原文 |

CP2 与 CP3 可并行推进，均须完成后才能进入 CP4。每步均核作者操作、实际结果和恢复。G1 的稳定供给和普通检索续查沿原用例推进，不依赖本次迁移。

**首期完成标准。** 同一人物改口能触发即时重读与独立整理，概况和正式人物修订能共用兑现核对，未读章能在实际读取后激活。分别验证依赖项只在所需结果生效后执行、无关任务可以重叠、同一模型调用互斥。原有任务、已保存的页及作者纠正都能沿同一套来源继续处理。按[各项结束与恢复规则](../../docs/design/domain/25-maintenance-hooks.md#hook-outcomes)核实回滚、重放、让路、部分失败、重开和迟到结果。注册声明有真实消费者，旧分派已经退出，实际桌面和同源读回均有证据。无需为证明可扩展性新增业务执行器。

**后续逐项设计。** [G4 世界规则分项](VS-00G-fact-inventory-run/G4.md#world-rule-parts-delivery)、[B92 额外查证](B92-creative-capability-effectiveness-audit/creative-value.md#hook-delivery)及 [B56 七项自动化](B56-quality-maintenance-gates.md#automation-delivery)保留原有需求和已定边界。将来哪一项需要新执行器，就在对应原任务确认它的输入、触发、成本、权限、结果和验收，不预定新增顺序。

<a id="hook-bindings"></a>

### 执行器注册的决策与验收

**2026-12-27 作者选择注册方案 A。** “执行器采用静态注册即可。” 按[静态注册设计](../../docs/design/domain/25-maintenance-hooks.md#hook-static-registration)实施。挂接关系随代码版本调整，便于查清每种效果由谁处理。代价是变更挂接需要更新应用代码。调度仍按[资源并发方案 B](#hook-concurrency)执行。

- **CP1 验同一事实的多项结果。** 对话改口后，工作台立即读到新取舍。需要整理时，重试不得重复写入同一结果。已有正式小传时跳过归纳。两种情况下刷新都有效，重开后未完成的工作仍能接续。
- **CP2、CP3 验共用处理与等待。** 概况和既有人物修订分别核原稿是否兑现。正式章从未读到实际读到，只激活原补查。以同书原件、任务来源和实际读回核对分派，不能用注册条数代替效果。
- **CP4 验迁移。** 按[现有任务种类](../../apps/novel_persistence/lib/novel_persistence/schemas/work_review_job.ex#L9)核对每项可领取工作只有一个处理者，未读章保持等待。若有未完成工作失去处理者，先核对应的承接路径，保留原来源与进度，不能静默删除、错派或标记完成。

<a id="hook-dependency-proof"></a>

### 显式依赖的决策与验收

**2026-12-27 作者同意[执行器显式声明依赖](../../docs/design/domain/25-maintenance-hooks.md#hook-dependencies)。** 前置成功后才执行依赖项，前置失败时依赖项等待，独立工作按资源继续。沿用首期执行器，保留已确认的静态注册和同一本地模型串行。

**当前差额。** 基线 `ff0040d8` 的[结果保存](../../apps/novel_application/lib/novel_application/work_review.ex#L92)区分更新、续页和过期。[队列确认](../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L159)核领取范围，[调度器](../../apps/novel_application/lib/novel_application/review_dispatch.ex#L98)在批次结束时统一通知重读，包括失败或让路。这条通知不能证明某一份小传已成功保存。

- **CP1 验两次刷新的不同前提。** 沿[工作台通知](../../apps/novel_web/lib/novel_web/channels/workspace_channel.ex#L111)和[界面重读](../../frontend/src/hooks/useWorkspaceConnection.ts#L84)，核改口生效后即可查新取舍。让小传整理暂时不可用，不能提前发布这份小传的更新。恢复后核实际提交和可见内容，不以界面刷新次数判定。
- **CP4 验失败、重试和换版。** 同次处理有独立结果时照常提交和刷新。只让失败项重试，核前置成功后依赖项才得到对应版本。期间再次改口，迟到的旧结果不能让新版依赖项提前执行。重开按实际结果恢复，不能为了刷新重跑模型或重放作者决定。

<a id="hook-concurrency"></a>

### 首期按资源并发的决策与验收

**2026-12-27 作者明确选择 B。** “既然是设计完整的 hook 机制，就应该支持按资源并发，调用同一个本地模型的任务串行即可。” 按[资源分工](../../docs/design/domain/25-maintenance-hooks.md#hook-resources)落实。原建议 A 的全队列串行不再采用。首期应以现有工作证明并发和互斥，不增加新执行器，也不自动配置第二个模型。

**当前差额。** [调度器](../../apps/novel_application/lib/novel_application/review_dispatch.ex#L37)只有一个运行中批次，前台忙时暂停派发。[领取查询](../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L106)排除整本已被领取的书，[批内处理](../../apps/novel_application/lib/novel_application/work_review.ex#L13)逐组执行。只把其中一处改为异步仍可能使无关工作排队。按资源并发还需处理各项的取消、释放与写回归属。

**实施衔接。** [主创请求](../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1158)和[后台整理](../../apps/novel_application/lib/novel_application/work_review.ex#L33)均进入 `Execution`。让 `Gateway` 沿[同一次路由解析](../../apps/novel_agent/lib/novel_agent/provider/gateway.ex#L451)识别资源。在[实际传输边界](../../apps/novel_agent/lib/novel_agent/provider/sse_stream.ex#L94)协调调用，保留现有预检、取消与真实请求记录。[开发库](../../config/dev.exs#L86)使用单连接，验收要证明模型等待期间已归还连接，数据库短事务照常串行。

| 用已有入口制造的交错 | 要看到的独立证据 |
|---|---|
| 同书正在整理长章，作者保存简介，满足一份旧概况稿 | 对照该次后台请求的开始和结束、真实保存回执、`fulfilled_by` 所指的提交及原稿重读。让无关核对在推理期间到达并在推理结束前完成。只看到“保存成功”不够 |
| 小传和章节都需要同一模型，期间前台也要用它 | 按实际本机服务和模型，核每次请求发出至结束或取消收口的区间。共享模型的区间互不重叠，前台先于仍在等待的后台项。跨书、跨会话和重试均不另开名额，核对期间无关工作继续 |
| 模型离线、推理被取消，或一次领取过期 | 不占模型的核对仍可完成，失权项不能确认新任务。模型恢复后只续未完成部分，不自动转云端，不重复提交已完成的结果 |
| 作者在整理期间改口或换版，另一独立工作已提交，随后重开 | 新版本立即可用。旧结果无法覆盖新版本或释放别人的领取，已完成项保留，未完成项按自己的来源、页码和有效期恢复 |

同一次真实桌面操作与传输、数据库和界面结果相互核对。记录实际发生的重叠和等待，完成时长相近或两个任务同时入队均不能证明并发。不同服务的独立调用在现有配置确有两个可区分资源时另核，缺少实测条件就注明。

## 5. 切换、验证和恢复

- **按业务逐条替换。** 切换前核待处理、未读、已领取、离线及已保存结果。先停止该范围的旧派发，核已启动工作实际退出或按原领取协议释放。每个任务种类只由一条路径处理，沿用同一身份、有效页和未完成范围。新旧不得双写，禁止清空存量、复制作者库或重扫全书。若新旧持久语义无法共用，先停该项，列明存量和具体迁移影响再审。
- **恢复与退出。** 迁移期间保留 Git 中可核实的原基线。若该步失败，先停新派发，核已提交的实际结果和未完成任务，确认原版本能够读懂后按该步切回，不能撤回作者的新改动或重放正式写入。通过后删除旧分派、无效登记、重复唤醒及专属失效夹具，保留有独立消费者的刷新、恢复、真实原件和直接测试。无需旧路径运行时兼容开关。
- **直接验证。** 随每步核 [资料编辑](../../apps/novel_application/test/novel_application/work_profile_edit_test.exs#L156)、[人物取舍与失败隔离](../../apps/novel_application/test/novel_application/work_decisions_test.exs#L618)、[读章与分页](../../apps/novel_application/test/novel_application/authoring_agent_test.exs#L7953)和[迟到纠正](../../apps/novel_application/test/novel_application/authoring_agent_test.exs#L8493)。用真实多项工作核先后依赖、允许的重叠、模型让路、不重复写与中断恢复。并发验证在首期完成，保留真实时序和各项来源。不为证明并发制造无消费者的任务。[工程和实窗门禁](../../AGENTS.md#场景化验收红线)按实施范围运行，资源须先核可复用性和授权，缺少授权的验证保持未闭环。
- **定稿记录。** 2026-12-27 作者明确“同意，按当前方案定稿，整理好任务和任务队列”。基线 `ff0040d8`，本次核对[正式设计](../../docs/design/domain/25-maintenance-hooks.md#hook-refactor)、[任务池分工](../2026-10-27-design-to-execution-reconciliation.md#hook-task-routing)和 [NEXT](../NEXT.md)。B105 从设计条件项转入后续候选，沿用先前与 G2、G3 共验的安排，保留当前百章观察及其他候选相对次序。恢复时从[首期实施顺序](#hook-start)开始。

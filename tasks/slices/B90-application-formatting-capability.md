# B90 · 应用侧排版能力与模型工具调用闭环

**状态**：**doing（2026-12-12，S3c CP0 核定并实施 CP1/CP2 机制；原生/实模待验）**。唯一执行状态源为本文件，排期见 [NEXT](../NEXT.md)，P1 S3c 保留 B101 与综合验证义务。

## 排版的当前材料与事务

作者要求的变化只限分段时，选定实际章与版本，由主 Agent 提议必要位置，应用确定性应用允许的换行并校验全部非换行字节。经现有候选预览、采纳和 ReadingProjection 核结果。沿 ProseRevision/AdoptionRepository 验源版本、范围与无改动反馈；是否需一个新的工具操作在 CP0 查重后决定。

**2026-12-11 S3a CP0 前向核定**：现 ProseRevision 的 LF/CRLF 被包含在可替换文字区间，是普通局部修订丢分段的直接根因。见[领域对象 §2.5 S3](../../docs/design/domain/21-novel-object-model.md#s3-正文文档能力首个真实编辑纵切与存储收敛)。由正文文档能力分离实际内容与边界、明确文字替换与结构范围操作，原样保留非目标原文/边界。此首例不等同独立 format_only；原 B90 只分隔不改字句、实际边界计划、非换行字节校验、预览/采纳/原生实模及 no-op 义务仍需完成，不恢复已退役 Writer/平行算法。

## 1. 来源、目标与范围

作者于 2026-11-25 明确：排版不是核心价值，若继续解决应单独起 slice；应用提供可靠能力给模型调用。同次讨论确认另起 [B91](B91-agent-turn-step-execution.md) 处理多轮多步和局部两次限制。本任务继承 [ADR-0029](../../docs/design/adr/ADR-0029-prose-formatting-plan-v3.md) 与 [B28](B28-whole-chapter-revision.md)，承接 [B87 §28](B87-model-interaction-request-projection.md#28-排版与多轮多步的独立承接2026-11-25) 中 P2 的排版产品交付目标。

作者提出“只调整分段和排版，不改字句”，能够得到真实变化的预览，采纳后形成正确章节的新版本，阅读与重新打开一致。需要语义判断的分段位置可由模型选择；原文变换、字节保真、版本保护与事务由应用保证。明确的机械操作由应用确定执行，不要求模型重新抄写整章。

首个范围沿 ADR-0029：只改变受授权位置的 CR/LF，全部非换行字节（字句、标点、空格、Unicode 组合与顺序）不变。没有实际变化时诚实说明，不为凑成功制造改动。是否需要简化现有工具包装，由 CP0 的真实消费者审计决定，不预设新增工具或字段。

不扩展为出版排版系统、通用编辑器或文本处理框架；不润色或改写，不另建候选、采纳、权限、预算、历史或证据体系。运行循环由 B91 承接，通用意图、来源、目标消歧和作者可见内容职责仍按 B87 保留范围核定。

## 2. 已核实基础与查重复用

下表是登记基线 `6598b151` 的历史复用清单。12 月 8 日在 `f448832d` 复核，旧独立排版分析器和 Writer 包装已退役。下次 CP0 从现行 [正文工具](../../apps/novel_application/lib/novel_application/agent_tools.ex)、[正文修订](../../apps/novel_domain/lib/novel_domain/prose_revision.ex) 及采纳事务核对换行授权、预览与字节保真。优先级由连续创作中实际出现的排版需求校准。

| 责任 | 既有 owner | 取舍 |
|---|---|---|
| 合法边界、源 hash、确定性应用 | `NovelDomain.ProseFormatting` | 复用纯函数算法；不新建第二套排版引擎 |
| 模型计划与输出契约 | `CreativeProvider.Real`、`ToolOutputContract` | 模型提交 `line_break_changes`；审查通用 Writer 包装是否造成无必要负担 |
| 真实章节材料、独立预览、对话调整 | `PendingArtifactWorkflow` | 复用现入口与 `formatting_preview`，不把应用预览冒充模型原文 |
| 版本、覆盖、事务重算、同章替代 | `AdoptionRepository`、`AdoptionWorkflow` | 保持原子性、幂等、历史及人工采纳 |
| 候选、预览与操作 | 现 `candidate_set`、`UICards`、`available_actions` | 复用真实产品入口；不新增验收钩子或旁路页面 |
| 共享维护证据 | R17 原生摘要消费者 `scripts/native_r17_auxiliary.mjs`、共享 `scripts/lib/native_ui/chapter_summary_maintenance_evidence.mjs` 与 B33 已有判据 | 单一维护 owner；按实际消费者复用，不放宽正文/事实保护 |

开工仍须按最新 HEAD 逐项审计 `reuse / refactor-and-retire / truly-new / reject`，证明目标一致、职责合理且有真实消费者；查到已有实现不等于它已经满足当前目标。任何契约调整先回原设计文档，同批迁移现役消费者，不保留无消费者的兼容分支。

**2026-12-12 CP0 实施裁决**：基线 d34bd0c1，S3b 现唯一开发库已切换。核现 ProseDocument（文档块与范围替换唯一 owner）、ProseRevision（真实稿件/源范围与分页）、ProseTool/AgentTools（现真实读章与提案）、ProseCandidate、AdoptionRepository/ProseRepository、AdoptionCards、读/摘要/FTS/导出。旧 ProseFormatting/Writer/独立排版候选无生产消费者，不恢复。`format_only` 为现 propose_prose 的一项明确模式，read_chapter 可选 formatting 供应实际页合法 fN 边界，提交 line_break_changes，应用派生预览与 hash、同一作者裁决只允许采纳或舍弃，事务重新应用原计划。实际业务语义落于领域21 §2.5、VS-00M §6.2 与 VS-04，非另一个排版引擎。完整源覆盖及选中边界供应均必须实际成立；纯排版不要求无关文学位置探索。首个真实消费者为作者对话中的当前章排版、既有正文候选卡，界面只展示应用预览，不发明独立卡型/动作。七问按下表业务目标，具体旧 owner/类型/driver 已被现单主 Agent、ProseDocument/Revision、ProseTool、同一 AdoptionRepository/ProseRepository、AdoptionCards 及真实 Tauri 外部操作替代。原验收义务完整保留，不绕原生启动限制，不新建/复制库或工作树；先机制验证、未实证的原生与真实模型独立保留。

## 3. 开工七问

| 项 | 本任务的约束 |
|---|---|
| Contract | ADR-0029、[VS-02A](../../docs/design/contracts/VS-02A-tentative-creative-artifact-contract-pack.md)、[VS-04](../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md) 与现 `prose_formatting_plan`；契约修改先审目标和消费者 |
| Invariant | 非换行字节不变；正确作品/章节/源版本；预览等于实际采纳；未采纳不写 canon；失败回滚、历史和幂等成立 |
| Boundary | domain 纯算法，common/agent 工具契约，application 材料/预览，persistence 事务，web/frontend 现入口；不另建预算循环 |
| Consumer | Tauri 作者对话 → 模型调用应用能力 → 预览 → 应用/放弃 → 阅读与重开 |
| Proof | 合法计划、损坏/越界/重复/过期/no-op、字节保真、预览/事务/恢复分别留证；真实模型调用与确定性执行分开证明 |
| Acceptance Driver | 复用 B28 外部原生驱动和共享证据消费者，从真实可见入口操作；产品验收感知逻辑为 no |
| Exploration | 从真实作品/章节获取完整源与版本；仅暴露绑定该版本的操作位置；Base/Observation/source_refs/coverage 与实际供应一致 |

## 4. Checkpoint 与完整 DoD

| CP | 工作 | 结束条件 |
|---|---|---|
| CP0 | 核 ADR-0029 → 真实工具目录/请求 → 计划 → 应用 → 采纳 | 明确应用缺口、模型调用负担、最小工具契约和消费者；不把 P2 协议拒收误判为算法缺失 |
| CP1 | 在现 owner 内修正已证明的耦合/调用负担及可操作反馈 | 真实入口使用可靠应用能力，无排版特例预算和平行状态 |
| CP2 | 预览、采纳/放弃、同章版本、阅读、维护、重开及异常 | 全链机制和原生页面成立，内容/对象/版本/采纳保护无回归 |
| CP3 | 固定真实输入、源、模型配置、运行预算并取得真实调用证据 | P2 与必要独立对照达成作者目标；适用工程门与分组交付完成 |

全满足才可改为 done：

1. 模型实际调用应用能力；正文由原文和确定性操作形成，不由模型抄写整章。
2. 需要改变时产生符合要求的分段；无需改变时准确反馈。非选定位置换行和全部非换行字节保持原样。
3. 参数损坏、未知/重复边界、非法行数、错作品/错章/缺来源均给准确反馈且不写入。
4. 预览后源变化、版本过期、preview hash 不符、事务失败得到拒绝或回滚；重复采纳不重复产生效果。
5. 模型说明与应用预览分离；采纳作用于正确同章版本，历史、阅读、重开及必要摘要/账本维护一致。
6. 真实模型、确定性机制、真实页面各有证据，互不代签；适用 AGENTS/quality-gates 门禁、引用和可审查提交完整。

必须覆盖：模型偷偷改字/标点/空格/Unicode；只改说明但计划无效果；重复句选错位置；局部材料冒充全章；旧源边界；预览后并发修改；未采纳写正文；说明进入作品记忆。最小 checkpoint 不缩小上述完整闭环。

## 5. 移交证据与共享缺口

- 承接 B87 §19.45、§19.51、§23 的 P2 排版专属成功交付与验收。原输入：“只调整第03章分段和排版，不要改字句。”
- 最新历史原件：`artifacts/slice-verify/b87-r08-20261122/feedback-20261124-01/delivery-final-01.json`。该场次两次 Writer 响应拒收，0 候选、0 采纳、0 mutation；没有证明成功预览、采纳后保真与重开。
- 首次非法 self_report 字段、随后说明含内部边界 ID 是通用输出接收链问题，不证明排版算法失败。已交付的 schema＋引用资格联合反馈不重复实现；后续通用反馈/循环修正归 B91，R08 的真实语义与作者可见判据保留。
- 所有原始失败、原预算、调用与 hash 保留，不回签 PASS；B28 既有 scoped 成功与历史完成事实也保留。
- B87 §21.3 的四项维护核账错误来自 P1 整章重写，影响共享 B28 证据消费者。本任务只是消费者之一，不将 `canon_only_bound_draft_and_receipt`、`auxiliary_rows_unchanged`、`provider_calls_complete`、`provider_request_settings_match` 整体迁成排版债务。

- **P1 新实证（2026-12-11）**：同作品跨会话普通待采纳正文定向修订 run_mxipbkj7_558（art_mxipc38g_6x7），实际 s33 与 s151 的 replacement body 均漏掉选段原末尾 LF，导致两处段间空行减少；独立组合核验范围外字节完全不变，原正式计划/材料依据保留。这是选段内排版控制差额，不是已证明的范围越界；作者代理以文学正确性采纳合成《雾渡》第五章，未实际编辑空行。原件 `artifacts/slice-verify/p1-scenes-20261210/cross-session-fifth-adopted-20261211.json`。沿本任务 CP0 查原段落边界与确定性应用能力是否可共享，不能盲目 trim/补换行而改变作者明确编辑/删除语义，也不为此重开完整 P1 或增加提示补偿。仍 todo。

- **同类差额复现（2026-12-11）**：第六章普通待采纳稿局部修订 run_mxiqx9z3_7k3 / art_mxiqxwzg_8uz，七个选段 replacement body 漏原末尾 LF，独立按供应原稿和实际替换项拼接与交付正文全同，未选范围字节保真。原件 `artifacts/slice-verify/p1-scenes-20261210/sixth-chapter-new-session-20261211.json`。此稿未采纳，理由为剩余文学连续性问题；排版差额继续归现 B90，不改变 P1 主线，不新增专项或靠提示要求模型逐字抄写分隔符。

## 6. 排期、依赖与恢复

B91 优先于本任务；本任务 CP0 可独立审计，不等待 B91 整项完成。实际工具/预算接口发生变化后，按受影响消费者绑定验证，不建立 B90/B91 的循环依赖。

B87 R08 继续核意图、对象、授权和材料范围；R18/R19 仍回归已有字节、版本、采纳保护，但不等待本任务的新排版产品方案或专属实模成功窗口。共享核账与通用不变量不能因 P2 移交而销账。

恢复时读 NEXT、本任务、关联 ADR、现源码和原失败；先冻结本批改动与模型窗口。只有具体新根因、源码变化或缺失证据才开新模型窗口，不靠重复抽样挑成功。

## 7. S3c 机制交付 checkpoint（2026-12-12）

基线 d34bd0c1。CP0 已核现行 domain、application、request、采纳及前端消费者；沿 `ProseDocument`、`ProseRevision`、`ProseTool`、`ProseRepository`、`AdoptionRepository` 与 `AdoptionCards`，实现 `propose_prose/v8` 的 `format_only`。仅在 `read_chapter(formatting=true)` 提供实际 fN 换行位置；计划只含实际选中位置与 0/1/2 换行数，绑定完整当前正文供应、真实观察、版本与 base hash。应用计算逐字节保真的 `formatting_preview` 与 hash；采纳时真实事务重新计算，拒绝错误/过期预览、未供给位置、重复位置、非换行修改和无效果计划。保留原稿、场身份及未改场；不恢复旧独立排版 artifact/Writer，不加持久化、工具、卡型或裁决状态。界面明确区分应用预览和正文编辑，动作仍由服务端授权，仅采纳/舍弃。详细边界见现 21、VS00M §6.2、VS04、42。

严格编译、format、0 compile cycles、arch_check；113 项无库后端测试和 119 项前端测试通过（typecheck/lint 同过）。覆盖重复句、混合 CRLF/CR/LF、引号、Unicode、跨场、完整供应、无效及过期计划、预览标识与禁止编辑动作。新增持久化集成测试已编写，完整需库测试未获新库授权，未运行。

真实现库外层回滚：从合成《雾渡》第六章真实 read_chapter 观察、构造本轮 RequestIR 与计划，经生产 propose_prose 生成预览；独立以选中原位置的二字节 LF LF 改为 LF 核预期，所有非换行字节及未选范围一致。生产采纳事务验证同场新 Draft、原 Draft 不变、预览相等；舍弃不写正文、重复采纳幂等、旧计划拒绝、伪造预览即使附对应 hash 也被拒绝，前五章不变，真实 ExportDocument 渲染与预期一致。该场使用构造模型计划及测试交付、模拟作者裁决，并非真实模型调用或原生作者点击。外层 rollback 后全39张表行指纹、6章投影、50原待裁决候选完全相同；Repo 已关闭，库 SHA256 8ee21a2772adf12a7fc081e953022d6e68a548e4b36b0b4a2b4d371af78f230b 不变。无新库、迁移、worktree 或后台服务。

CP1 确定性机制及 CP2 生产持久化链路通过；CP2 原生显示/操作/重开、真实维护消费及 CP3 实模任务义务仍开放。原验收范围不减，不以无库测试或模拟动作代签。S3c 下一可执行项为 B101 CP0/CP1 正式正文作者局部直接校稿；可达原生/实模环境后补 B90 真实闭环。

<a id="format-tool-delivery"></a>

## 8. 第五组 18D 只调分段（2026-12-28，独立工具级指令已整体定稿，未切换现行入口）

**四层落实与验收**　作者只要重分段，原稿有跨页对白、空行、标点和重复句。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创只判断阅读节奏与断段，不顺手润色。 | 人名、引号、空格和措辞全部保留，发现错字另行说明。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [18D](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose) 使用原文边界和应用预览，沿[主创操作](AU11-creative-partner-conversational-voice/formatting.md)与 [同版交付](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery) 衔接。 | 可见选项只容许分段，不能在一次调整中改题或替换字词。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 只给本次已核的正式章、页间衔接和可选断点，检查时回传实际预览。 | 首尾页连贯，手改换版后不沿用旧断点或旧检查。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 应用只改换行，按字节核对其余内容，采用绑定已审版本。 | 失败保留原件，重试不多拆一段，取消不改正式正文。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　实窗核预览、交付、采用、重开。比较非换行原字节，再逐段核对正式版和作者看到的断点一致。

**现有机制与本轮证据。** 在 `e24314b7` 对照[第五组定稿](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prose-tool-scope)及[百章样本](B92-creative-capability-effectiveness-audit.md#prose-tool-100)。只读核对该书 12 月 24–28 日现存 `log/llm-calls/dev` 请求与响应顶层工具调用。共见 414 次 `read_chapter`，其中 1 次显式传 `formatting=true`。12 月 25 日第 379 行 `pcall_my22fkmr_3q6` 的读章结果进入同一运行第 380 行 `pcall_my22g2nd_3qi`。第十二章一页 4,398 字符，实际有 262 个边界，164 处已有两个换行、98 处没有换行。后继请求开放了 `format_only`，`boundary_id` 仅声明为非空字符串，行数为 0、1、2。该轮原话要求保持内容、将先前交稿入书，并无分段委托。样本中未见 `format_only` 提交，不能称调用失败或据此签收分段效果。仅用这个样本核位置数量和声明，不重放原请求，不读取或修改真实作品库。

**职责与实施承接。** [18D 定稿](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose)对应[请求示例](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-prose-examples)。[AU11-4](AU11-creative-partner-conversational-voice.md#format-prose-review)核主创实发、选章与交付协作。本任务仍负责原分段计划、真实预览、授权、采纳后阅读、重开和维护实证。独立工具只改变模型前台入口。沿原 `prose_fragment`、`format_only`、`ProseRevision`、`ProseDocument` 和正式事务，不恢复独立 Writer、稿件类型、卡片或直接采用入口。上方历史状态、原 P2 及 CP2/CP3 义务保留。 [接入同版审读的 18D 调整稿](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-prose-handoff)于 2026-12-30 整体定稿，未切换运行时。

**实施首步及对照。** 保留现有领域操作，先在 Application 真实供给路径上核清同版完整正文和本次选中边界分别来自哪些实际页，比较原字符串参数与已确认的按目标限定选项。使用原 P2 作者委托、重复对白和无须修改的对照。核原计划、每处原值与结果、预览、采用或舍弃、同章冲突、版本失效、重开与后续消费。应用层按已读原件执行，验收按作者看到的预览与采用后真实正文核对。混合 CRLF、CR、LF 与原末尾空白须逐字节核实。模型意图、应用正确性、实际桌面效果分开记录。

**交前自检适配设计核查（2026-12-30，基线 `e24314b7`）。** 对照[正文机制和定稿声明](../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-handoff-proof)。七份清单的领域预览符合预期。分隔在第 6,000 字素切页的对照中，零长度位置可能出现两次，跨页 LF 组可能两页都不具备完整位置。沿现有 07 和 [AU11-4 同版交付步骤](AU11-creative-partner-conversational-voice.md#handoff-integration) 核实实际供给、同版去重、完整取得及无权时的反馈。按核准的同一版正式原文重新计算自修方案，不能把前一份预览当正式底本。仍须按原任务完成真实产品验证。

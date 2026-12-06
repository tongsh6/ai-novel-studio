# B94 · 有界会话工作上下文与压缩治理

**状态**：**doing（2026-12-06，CP0 设计完成；CP1 核心机制已实现，实测缺证保留；CP2a/b/c/d1 已验；CP2d2 已取得真实 partial-stop、后继回复、155/155 专项及工程证据，dev-03 正式原生复验仍 FAIL；CP3a/CP3b 已取得局部证据；作者批准工作集结构重构，CP3-R0 设计/规划完成，下一步 R1 来源与实际请求分离）**。排期见 [NEXT](../NEXT.md)。本文件只负责执行/证据，不复制产品契约；B87/R19 保持 doing / NOT PASS，B94 不等待 B87 整体关闭。
## 1. 来源与裁决

作者确认方案 B：完整历史永久保存、当前上下文有界供给、模型按需读取、应用负责容量和事实治理；先正式设计与实施规划，不另建长期记忆系统/第二 Agent loop。上位 [愿景 §2.1/2.4](../../docs/design/00-vision-and-engineering-roadmap.md)、[ADR-0035 前向裁决](../../docs/design/adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md#2026-12-05-有界上下文前向裁决)，唯一详细契约 [VS-00L §20](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#20-有界会话工作上下文2026-12-05作者确认方案-b前向重构契约)，[VS-00M §13](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#13-有界会话工作上下文的模型交互边界2026-12-05)。

基线主工作树 `deac48aa849a052e0728a2ce3cc760e2d155b7c8`，未发布系统重构、clean、ahead153。原 G6 `artifacts/slice-verify/r19-g6-deac48aa-01/` 冻结原20+5输入及原模型，32K维护窗口/0.70/keep4；exit1/source_unchanged=true/tree_finalized=true，无完整 summary，FAIL 原件保留。16/25普通消息发送与 ACK 对应，15 run 正常完成、1按预期取消；20业务 ProviderRun、11完成摘要、1取消摘要、11 checkpoint。实际观察交错答复、在途取消、客户端重开；第16轮业务完成、日志 checkpoint_persistence_failed、checkpoint 11→11，无新摘要，driver failure_summary_admission_missing，BEAM重启/原摘要恢复未执行。第15轮取消来源已有 claim 无可用 response_text；现 TranscriptCompactionSummary.prepare/3 对空 discussion_sources 直接返回 plan，AgentRunMaintenance 支持确定性整理，不能恢复本次失败 plan 的具体覆盖，不假称已取得原摘要。强制第16轮产生新摘要的随机前置不成立。

真实用量 `native/r03-after-failure-db.json` ProviderOutput 与 `native/llm-calls/`：业务 input 16382→59381，末次11份 checkpoint、6份 Scope；32K 是维护预算非实际模型上限。已证旧维护策略未控制总体规模；无同源未压缩对照不推导零收益。现役9个后端文件104/104（`artifacts/slice-verify/r19-g6-deac48aa-mechanism-audit-01/focused.log`）包含真实 DB 回滚/原响应恢复、取消、方向、预算；不能代签 BEAM 真重启、桌面或模型语义。前次 Node 3212/3212 是原验收资产工程证据，不是 B94 实现证据。

## 2. 存在性审查与职责

| 目标 | 现役 owner 与消费者 | 迁移方向 |
|---|---|---|
| 容量与准备体 | ContextPressure、Gateway.execution_route/execute_admitted、adapter 三 wire、InferenceParams、B85 配置 | 核实际路由计量/输出能力，统一准备/计量/发送身份；未发现可信通用 tokenizer，MemoryManagementService 文本估计不等价完整请求计量；不造配置表或第二 gateway。 |
| 编排 | AgentRunMaintenance/Server 安全点、AgentRunBudget、Provider.Execution | 请求前实际判定、确定性先行、复量/有界停止；迁移并删除无消费者旧 hard_due 路径。 |
| 历史及供给 | AuthoringSessionHistory、AuthoringTranscript、RequestIR.Compaction/MessageCoverage/Projection | 事实资格与供给分离；核 Scope/Observation、章使命、作者注册、Planner/Writer 等真实消费者，不能按 token 裁剪资格 owner。 |
| 历史发现/读取 | SessionMessageRead、ExplorationService/Policy、AuthoringSessionLog、ObservationQualification | 现 read 要已知 locator；查重现探索能力后最小扩展有界发现与真实回流，不造历史服务/向量库。 |
| 作者决定/权限 | 现 goal、作者动作/DecisionTrace、采纳、ContextAssembler/CarryRegistry/memory | 复用权威 owner，不新建权威当前状态摘要，不以模型自报解除责任。 |
| 执行与恢复 | TranscriptCompactionSummary、CompactionRecord、ProviderRunLog、ProviderFactMerge、AgentRunPersistence | 分离物理准入与未来整理资格，保留原响应、取消、计费、事务、排他提交、跨 run/重启。 |
| 验收与成本 | context_pressure、auto_maintenance、transcript_compaction 系列、authoring_checkpoint、agent_run_compaction_event；native_b71_batch/driver/evidence、R01 request_cost* | 复用现后端机制测试；R01 有共享 evaluator/DB reader，answer-mode 共用 driver/scanAuthorVisibleFiles；迁移直接消费者后退役旧串行专属资产，不整文件盲删。 |

七问：Contract=VS-00L §20/VS-00M §13；Invariant=原历史、当前责任、资格/来源/容量/真实身份、事务预算；Boundary=application 编排、common 纯规则/投影、agent route/wire/执行、persistence 原事务、web/frontend 消费；Consumer=实际规划/创作/工具续行/恢复/桌面；Proof=真实准备/发送/DB/HTTP/WS/AX/日志与原文核对；Acceptance Driver=现 Tauri/native、R01 证据；查重见表。CP1–5 具体字段/值对象经真实消费者核定再冻结，不预造 schema、服务、表、缓存索引或兼容双轨。

## 3. 实施批次与退出条件

| CP | 状态 | 交付与独立判据 |
|---|---|---|
| CP0 设计/排期 | **done（仅设计）** | 作者确认方向，既有权威契约/ADR、任务及独立反例可达，原 FAIL/B87 责任不变；无生产实现。 |
| CP1 真实容量与计量 | **doing（核心机制已实现，实测待补）** | 已有实际准备体/计量/硬界及维护策略（§6、CP1a/b1/b2a）；Splash 真实计数与原 usage 对照成立，三云端适配为确定性证据。OpenAI 窗口来源、动态模型身份、云端校准及远端取消缺证保留；未知不冒充硬保证。 |
| CP2 请求前维护 | **doing（CP2a/b/c/d1 已验，统一续行/恢复与旧触发退役待完成）** | CP1 可消费后迁移旧触发及无效 hard_due；优先恢复原响应→测量当前准备体→确定性整理→复量→必要有界摘要。超硬界/无材料/无收益/预算/取消/steer/未知各明确，保护底座超限安全停等；摘要不递归，同源实际预算、原子提交，低压零额外调用；旧触发消费者迁完退役。此批不代签长历史容量目标。 |
| CP3 有界历史供给 | **doing（CP3a/b 局部证据保留；按 §3.1 R0–R5 结构重构，R0 设计完成）** | 先证明无预给 locator 的历史发现/分页原文/真实观察回流；收敛供给与资格、checkpoint/旧 Scope/较早作者原话。保留原历史、当前原话、活动/未闭合责任、撤销/版本及实际 used_refs；100/500轮合成历史有界、超保护底座停等、早期细节可回查、旧决定不复活、三 wire 真请求/受影响桌面。同源净收益，不用跨轮 token 差；迁完现资格/章使命/作者注册/R01 消费者再删旧投影。不先删保护再补发现。 |
| CP4 执行权/原响应恢复 | todo | 现 ProviderRun/来源/事务 owner 中区分原调用与未来合法整理；零新模型原响应恢复、明确终止与 unknown 区分、并发/取消/迟到/重复/跨会话/错版本/已覆盖负例，合法新计划有准入/预算才选；保留真实审计。复用真实 DB/运行时测试，补必要独立进程重启，不留双轨、不把未知当确定终止。 |
| CP5 集成、退役 | todo | 按 §4 独立义务替换旧 G6 串行入口与无消费者资产；真实 Tauri 主链、受控实模摘要及后继、发现原文回流、真实交错/取消/重开、独立 BEAM 重启恢复、长历史容量及成本/语义保真；适用工程门禁/三 wire/源码/资源收尾。向 R19 回交必要 G6 同源证据，不代签 A/B 或其它任务。 |

各 CP 冻结实际契约细节、源码与反例，实施、验收、分组 commit；不得用兼容双轨延后必要消费者迁移。真实模型/桌面仅在必要场景/明确前态/有界预算预注册后执行，不新 worktree、不触碰真实作者数据，不假定 provider 能力。

### 3.1 CP3 结构重构的执行顺序（2026-12-06）

作者审查发现 CP3b 有逐项裁剪倾向，批准按 [ADR-0035 工作集供给结构裁决](../../docs/design/adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md#2026-12-06-工作集供给结构裁决) 与 [VS-00L §20.8](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#208-统一工作集供给结构2026-12-06) 前向实施。以下是同一 CP3 内的执行 checkpoint，不新增独立 slice，不取消 CP1/2/4/5 义务。CP3a/CP3b 原始已验证事实保留；不再围绕工具大观察、checkpoint、Scope 的 JSON 逐项编写删除规则。CP2d2 正式原生仍未签，等关联结构收敛后按新实际源码独立复验。

| Checkpoint | 实施范围与第一真实消费者 | 独立退出判据 |
|---|---|---|
| CP3-R0 结构设计 | ADR-0035、VS-00L §20.8、VS-00M §13、本任务；核源/执行/资格/责任/恢复真实 owner | 目标职责、归属、独立反例、容量与迁移顺序明确；自由文本责任覆盖缺证登记为 R2/R3 退出条件，不宣称已实现。 |
| CP3-R1 来源与实际请求分离 | AuthoringTranscript/History、AuthoringOperation、AgentRunMaintenance→Provider.Execution/Gateway、JudgmentProtocol 和 NativeToolExchange；核现 prepared_from?/inherit_execution_view/实际结果及 checkpoint append | 第一个真实判断→实际读取→后继调用纵切上，完整 source 不被 request 替换、actual_request 与真实 wire 同源，接受/拒收/失败只追加真实事实，工具选择不缩窄原目录；实际供给的响应资格消费者同批贯通。先用现有材料选择验证边界，不提前移出旧作者责任。共享生产入口不得新增长期双轨，尚未迁完的消费者不得签 PASS。 |
| CP3-R2 正向供给与当前状态 | 在现 application owner 从 AgentRun/ContextAssembler/CarryRegistry/AuthoringOperation、作者问题、计划交付/采纳及可信观察构建工作集；统一 AgentRunMaintenance 决策 | 同一当前有效范围只供应一次，旧预算/权限/快照默认不进实际请求；当前必要材料、未闭合组、活动/待答及未解责任保留。先查 D8 类自由文本承诺当前表达和实际解除证据；缺证原文保留，不建假想通用责任库。现有资格快照和 Scope 字段裁剪的生产职责被整体替代后删除相应分支/专属测试。 |
| CP3-R3 实际材料资格及回查 | Scope/Observation/ObservationQualification、AuthorContentRegistration、ChapterMissionQualification/Service、ChapterReadEvidence、AuthoringReadMaterials、CreativeProviderResult、TurnExecutionService、ProseRevisionService、TraceSummaryProjection；SessionMessageRead/ExplorationService | 核每个真实引用消费者使用实际供应∩有效资格，无未读/撤销/旧版本/跨会话授信；早期未知 locator 自主发现、真实分页读回、后继实际请求与有效来源。证明可安全退出的旧作者/讨论及摘要的责任、原文和导航；否则保留。迁完后删除 Compaction.project 的旧 wire/资格混用及旧双轨。 |
| CP3-R4 统一容量与维护 | 现 AgentRunMaintenance、ContextPressure、Gateway/adapter、原摘要恢复/预算 owner，复用 R01 | 冻结相同保护集和当前任务的 100/500 轮产品样例、实际完整 wire count-only、可替代候选足够时达低目标；保护集过大停等、未知诚实、真实净收益/调用预算、必要摘要独立证据。量化读取/供给开销及总任务成本，不以单请求省 token 或构造填充达标代签。 |
| CP3-R5 退役及真实纵切 | 当前三 wire、真实 Tauri/WS/AX、状态/Why/Replay/原文导航、原 R03/G6/R19 依赖，复用现 native/request_cost 入口 | 不再有全历史默认供给、wire 特判筛选或请求回写历史的兼容路径；现作者可观察连续创作、回查、保留责任、真实模型与必要原生证据；完整产品和工程门禁。CP2d2、CP4/5 独立义务仍按 §3–5，不用 CP3 R5 代签 B94/R19。 |

各 checkpoint 是可 review 的实现顺序，不允许只完成横向 helper/新增结构后宣称产品交付。R1 红测以真实判断与原生工具回流、完整历史追加和实际请求资格的独立预期为准；随后实现与验证共享入口、必要直接消费者，分组提交。R2/R3 的依赖可交错，但不得先省略责任/材料再补读取或实际资格。对当前工作区已存在的 2dc0987e、29191d84：保留验证原件与设计价值，迁移时收敛到正向供给 owner，退役字段比较/投影裁剪，而非盲目 revert 或长期兼容。58b939c3 独立协议纠错、CP1/CP2 实际计量与原子恢复、CP3a 实际发现读取能力继续复用。未发现需要新数据库、工作树、索引、长期记忆或通用上下文管理器；如真实消费者证明缺口，先核责任及存在性，再按上位契约更新。

**本轮 R0 设计核证（2026-12-06）**：本机 HEAD 29191d84，主工作树约 517 个变更且未逐一审计其它 WIP。现 `RequestIR.prepared_from?` 仅允许工具选择差异，`inherit_execution_view` 在 NativeToolExchange/JudgmentProtocol/AgentRunMaintenance 有真实消费者；Scope/Observation 以及作者注册、章使命、creative result 仍调用 Compaction.project，三 wire 另消费 Projection.messages/Scope.wire_supply。AuthorQuestionService.open_results 已有真实待答 owner；AgentObservationAssembler 按真实交付绑定当前 plan obligation，未证明覆盖所有自由文本跨轮义务。由此确定第一条重构纵切及消费者范围。R0 是设计/规划通过，不是代码、全量测试或原生验收；原 dev-02/03 FAIL 与既有 45891→38081 count-only 均原样保留。未执行生成模型、数据库或产品变更。

## 4. 原 G6 义务交接及退役计划

保留 B81 §8.6.2/G6-1..6 与 R03/R19 的原始失败和未闭合义务。前向替换执行方式，不降低产品结果：

| 原义务 | 承接 | 必要证据 |
|---|---|---|
| C1/G6-1 自然压力与触发 | CP1/2/5 | 当前真实准备体/usage，低压/单大观察/换模型、容量/收益，实际长会话，不以有 checkpoint 为标准。 |
| C2/C5/C6/G6-2/4/6 覆盖、后继请求、原文/保护 | CP3/5 | 独立 canonical/实际三 wire、容量/资格/字节，活动/未闭合、原文回查及真实模型消费。 |
| C3/C4/C9/G6-5 整理细条/展开及安全 | CP5 | 真实 Tauri 外部 AX/截图/实际导航，旧控件断言按作者效果迁移，不能用文案代签事实或浏览器代签。 |
| C7/G6-3 刷新/幂等 | CP2/4/5 | DB 事务不重复、真实客户端重开前后对账。 |
| C8 故障/原摘要恢复 | CP4/5 | 现确定性真实 DB 故障/待提交原响应；明确独立前态下 BEAM 实际换代、同 plan/response/hash/唯一 canonical、零新同源调用。无需随机第16轮自然生成摘要。 |
| A/B 交错、C 在途取消、D 后端重启 | CP3/4/5 | 各自独立合法前态，复用真实 native/Provider transport；A 问题/版本/答复与 B 独立进展，C 实派发/流/命令/终态/无迟到写，D 如上。 |
| C10 资源/序列身份 | 各相关 CP | 预注册实际场景分母、源码绑定、owned cleanup；原25发送/26 canonical/25run 是旧冻结判据，保留原未达结果，不再强制串行所有故障。 |
| R01 成本、实模摘要/原文回流 | CP1/3/5；B87 A/B 仍原责任 | 复用现计量 owner，同源前后、有限实模；新素材服从天龙统一裁决，旧雨港成绩不冒充新 A/B。 |

退役时核 native_b71_auto_maintenance_drive.mjs#runRecoveryProbes、native_b71_batch.sh、authoring_auto_maintenance_evidence.mjs、capture/manifest/fixtures/Node 与共享 R01/answer-mode。不得只删 assert(failure.admission) 或将缺证变 optional；先有独立现役入口与正反例，再退役串行/无消费者测试及索引，保留真实共享证据读口，无平行框架。登记阶段仅暂停原长串行重跑，未实际删除。

## 5. DoD 与依赖

VS-00L §20.7 真实容量/保护/三 wire/原生/实模证据完整、旧实现清理、源码与工程门禁闭环；原文/作者权限不降级，未知诚实，无法缩减有可理解结果。R19 必要 G6 同源替代证据未取得时仍不能 PASS；B87 独立 C9/ref、3/10/20 同源 A/B、B27/B82/I10、原有安全保持，不能用 B94 登记关闭 B87。B94 新扩展100/500轮等由本任务自己验收，不将全部新功能隐性倒挂为 B87 新前置；B87 独立事项先推进、穷尽后按 NEXT 切 B94，不等待 B87 完成形成循环依赖。历史 A/B 仍不得擅自切换 checkout/worktree。

最强反例：第1轮自由文本伏笔在第100轮使用且未预给 locator；旧摘要把假设当作者决定；已撤销观察/授权复活；巨大保护底座无法容纳。禁止用漂亮 token 曲线掩盖信息/权限缺失。CP1 计量可行性/未知政策、B85 实际设置迁移、CP3 发现能力/全历史读性能/非 wire 消费者、CP4 未知终态的资格仍需实证，先核定再冻结必要字段，不预造基础设施。

本次仅 CP0 文档及登记，scope `artifacts/slice-verify/b94-design-deac48aa-01/scope.json`。生产/测试/驱动未改，不运行实模/桌面；设计门禁与提交以实际记录为准。

## 6. CP1 开工：跨模型计量前提核查（2026-12-05）

基线 `d58beffe`，本次仅能力核查及前向设计细化，未修改生产代码、未实施 CP1 机制、未运行生成/桌面验收。scope `artifacts/slice-verify/b94-cp1-capability-d58beffe-01/scope.json`，原件 `splash-count-probe.json`。本机 Splash 1.6.1 的 GET /v1/models 对 local/Q4-PLE4 返回 context_length/max_model_len=262144；POST /v1/chat/completions/count_tokens 对两份合成请求（无/有工具）返回 66/325，对原 G6 三份隔离测试请求的完整 body 分别返回 16382/43962/59381，与各自历史实际 usage 一致，计数耗时8–10ms。仅本机只读元数据与 count-only，无生成、无云端调用、无作者库或模型配置变更。三对证据不外推为所有部署、别名、未来请求或模型切换的精确性证明。

作者特别关注切换 DeepSeek、GPT、Opus 后的机制。按 VS-00L §20.2，CP1 的承重目标是**跨实际 Provider/模型/wire 的统一计量语义**，Splash 只是已取得真实接口证据的首个路由，不是通用前提。官方接口核查：

| 路由 | 可信能力来源及限制 |
|---|---|
| Splash Chat | 当前本机实测上述接口；输出预留来自实际 body，未指定模型时服务端管理模型身份，不可从列表第一项猜实际选择或擅自改成固定模型。 |
| OpenAI Responses | [input_tokens API](https://developers.openai.com/api/reference/resources/responses/subresources/input_tokens/methods/count)、[模型规格](https://developers.openai.com/api/docs/models)；计数请求需对应实际 Responses 输入与参数，不能把 Chat Completions 重投影为 Responses 后宣称原 wire 精确。具体账号/网关/版本能力尚未实测。 |
| Anthropic Messages | [count_tokens](https://platform.claude.com/docs/en/build-with-claude/token-counting)、[Models API](https://platform.claude.com/docs/en/models/overview)；官方计数可能与实际 usage 有少量差异，不能称绝对精确；分别解释 max_input_tokens、max_tokens 和适用上下文窗口，不重复扣减输出预算。当前凭证/兼容网关未实测。 |
| DeepSeek | [官方 tokenizer 与 usage](https://api-docs.deepseek.com/quick_start/token_usage/)、[Models API](https://api-docs.deepseek.com/api/list-models/) 的 context_window/max_output_tokens 等字段；字段可缺省。文本 tokenizer 并不证明完整 wire（chat template、工具 schema 等）精确；当前未确认适用原生请求计数能力，也未进行实际云端验证。 |

**实施前细化方向**：复用现 Gateway 路由、各 adapter 请求准备及 ContextPressure；按实际 Provider、endpoint、模型身份/版本、wire、准备体及有效推理参数绑定容量/计量事实，禁止跨路由复用旧 usage/计数，禁止另造 provider 注册表。各 adapter 只承担适用接口与字段映射，业务层仅消费统一的容量、输出预留、计量值及可信等级（精确/可证明上界/估算/未知）。当计数 API 形状与生成 API 不同，必须核对所有影响 token 的内容/模板/工具/参数语义一致，计量请求不是业务生成、准入或计费事实；不同 wire 的结果不得混用。换路由或模型/配置/输入变化后重新准备、计量；服务端动态选模、别名无法绑定或元数据缺失，明确 unknown，不伪造硬容量保证。维持现未知路由生产行为直到有证据及明确降级裁决；已知硬超界不得靠发生成请求试错，受保护材料不得静默截断。CP1 的未知降级政策、可信上界、安全余量和低目标仍需核定，不因本次文档记录冻结未验证常数。

下一实施动作：先核原三 wire adapter 真实准备/派发唯一边界及现 ProviderRun/配置消费者，再写跨路由与同源计量正反例、决定最小契约及实现；不先把 Splash 特殊逻辑植入 application，也不凭官方文档把云端计量标已实现/验收。

### CP1a 实施冻结（899bb2a4）

三类原生 stream adapter 最终共同消费 `SSEStream.execute` 的实际 body；不另建 RequestIR 投影或调用路径。现 Gateway 在 body 构建前准入，且 ProviderFactMerge 只填空 metadata，故不能在已准入后再补测量作为可信持久事实。此批迁移实际原生 SSE 准入至准备体边界，既有非 SSE 扩展/测试 adapter 的入口准入保持；二者复用同一个 AdapterExecution 准入函数。无 body 的 auth/能力错误仍保留原未派发事件语义。新增 RequestCapacity 纯事实归一与测量入口，复用 adapter 已有 GET/POST/实际 body、现 ProviderRun metadata（无原文/secret）和取消信号。Splash Chat 显式模型且匹配真实元数据才以同源 count-only 得到 provider 报告精确计数；有效输出预留取 body，不取通用默认。无模型绑定/冲突元数据/不支持或失败的计量明确 unknown，不冒充零或硬保证；保留现未知路由行为。已知 input+output 超出声明总容量时拒绝准入/生成，不占预算或来源，不自动重试；这只是已知物理超界判据，安全余量、软目标和未知降级策略、应用侧请求前整理仍待后续 CP1b/CP2。反例先行：计量 body 与真实生成 body 完全相同（含工具/覆盖输出），计量先于准入，硬超界/取消不准入，隐式或不匹配模型不猜，跨模型重新测量，其他协议真实输出字段而非旧计量，原拒绝和流式终态维持。scope `artifacts/slice-verify/b94-cp1a-prepared-request-899bb2a4-01/scope.json`。

**CP1a 实施与证据**：统一 `Provider.RequestCapacity` 直接消费 SSE 最终 body；三 wire 共享准备后准入，ProviderRun metadata 绑定实际 model/wire、body/endpoint SHA、输出预留与可证计量（不含原文及凭证）。既有未知计量路由继续执行但不宣称已满足容量限制。独立 7 个反例先红（`red.log`，7 failures）后绿（`green.log`，7/7）；Provider、事实投影、预算及摘要恢复专项 585/585（`provider-regression.log`）；全量 `MIX_ENV=test mix check` 4235/4235，exit=0，隔离进程树已回收（`full-mix-check.log`）。实际本机 Splash 生产 Gateway/HTTP 路由，合成含工具请求 count-only 返回 396 input tokens / 128 output reserve / 262144 context_window，quality=exact（provider 报告的计数）、assessment=within_reported_limit；准入回调主动拒绝，生成 transport 设置为禁止，零派发/零输出，原件 `live-count-only.log`。此前三个历史请求实测一致仅适用当时明确模型与路由；不外推为服务端 alias 版本变动的硬保证。

**未闭环/下一步**：CP1a 只完成共同准备/计量/准入主链及本机 Splash 显式模型的已知超界拒绝。云端实际容量与计量适配（OpenAI Responses、Anthropic Messages、DeepSeek）、动态模型身份与未知路由的产品降级策略、输出预算与安全余量、应用层 ContextPressure 对准备事实的消费/重新准备、取消期间 count-only IO 的及时中止仍需核定。当前仅在计量前后检查取消，底层同步探测受现 probe timeout 约束；不宣称可即时中断计量 HTTP。CP1/CP2 未完成，不签 B94 或 B87/G6。此阶段无生成实模、真实桌面/作者数据改动、额外 worktree 或 push。

### CP1b1 跨供应商适配实施冻结（9ae11843）

独立语义：OpenAI 官方 Responses input_tokens 接口可计当前实际 input/instructions/tools/tool_choice；标准 Models API 不给容量，不猜窗口，不对 Chat/订阅或兼容代理发 Responses count；Anthropic 官方 count_tokens 明确估算，Models API 的 max_input_tokens 与 max_tokens 是独立输入/输出约束，不把输入上限再减输出；DeepSeek 官方 /models context_window 是输入+输出总量，max_output_tokens 是单次生成上限，未证完整计数则 unknown。两种云端计数先保守标 estimate（尚无同源实测校准），确定的独立输出上限仍可拒绝超界，不用估计拒绝输入，不将未知标安全。只从真实准备 body 去除已证生成专属参数，保留工具及输入材料，未知计数形状不静默漏字段。绑定本次实际官方路由、显式模型与实际凭证头，其他兼容路由维持 unknown。复用 RequestCapacity/HTTP/TimeoutPolicy/CancellationToken；计量 worker 随当前 caller 生命周期，取消停止等待、回收 worker，准入前无生成，不新建执行 loop。独立反例：三类实际供给、路由隔离、估计与独立容量语义、明确超限零准入、缺字段及换模型、取消阻塞计量。未获云端实测凭证，不发送真实云端生成/作者内容。scope `artifacts/slice-verify/b94-cp1b-cloud-capacity-9ae11843-01/scope.json`。

**CP1b1 实施与证据**：OpenAI 官方 Responses count 只从实际 body 移除已知生成参数，保留 instructions/input/tools/tool_choice；官方模型接口无窗口字段，容量仍 unknown，计数保守 estimate；Chat、订阅和未证兼容路由不借用。Anthropic 官方 Messages count 为 estimate，模型元数据只在 id 精确匹配时取独立 input_limit/output_limit，不误作总窗口；DeepSeek 官方元数据取 context_window/output_limit，完整请求计数保持 unknown。统一 RequestCapacity 检查确定的输出预留超限，即使 input unknown 也可在准入前拒绝；estimate 不能签硬输入安全或硬拒输入。共享 count_body 的字段检查、model_entry、reported_count 与 probe_options，Splash 迁入共同读口并保留原计量语义；计量有取消 token 时用随 caller 退出的受控 worker，取消回收 worker，不准入、不生成。独立新测试原 7 项中6红1绿（`red.log`），实施后 CP1a+b1 14/14（`green.log`）；Provider 与预算/恢复等受影响测试 590/590（`regression.log`）；共享读口收敛后定向 29/29（`final-focused.log`），各 run 资源树回收。保留原 wire 验收的生成传输断言，同时以明确 count-only/metadata 替身隔绝网络。实际云端 API 未发送请求，未取得 GPT/Opus/DeepSeek 实测计量或模型窗口证据；适配以官方 API 契约与确定性集成证据为限，不能签实模。无新 worktree、作者数据、真实生成或 push。

**CP1b2 余项**：OpenAI 模型实际容量来源、动态模型别名绑定、云端计数同源校准及真实可用性、计量 HTTP 对端中止/有界时延证据、未知计量下的产品降级、安全余量与有效维护目标仍待核定。计量 worker 的取消只证明本地所有权/回收与零准入，不承诺供应商已停止计数处理；未知路由现行为不改，未实证的估计不作硬上界。CP1 尚未整体通过，CP2 前需使 ContextPressure 真实消费容量/计量事实并明确可用/不可评估的处理边界，不再复跑旧 G6。

### CP1b2a 应用预算判定实施冻结（4a6bbca6）

核定现 ContextPressure.window_info 是唯一 B85 维护配置读取；现 AgentRunBudget.admit_provider 在 Server 当前 task/goal/round 归属检查后、持久 grant 前取得本次 initialized.request_capacity。复用此边界，派生并在同一初始 ProviderRun metadata 内记录 context_pressure；不改 ProviderRun 物理 usage、执行身份或计费，不加表/后台任务/第二 Gateway。纯策略以当次绑定的 provider/model/wire/body identity 为输入，不读取上一轮 usage。明确已知的总窗口减有效输出预留，与独立输入上限取最小得到 H0；输出独立限制由现 RequestCapacity 检查。初始安全余量策略 S=max(1,ceil(H0/100))，H=H0-S，1% 是工程预留而非估计误差上界；H<=0 或精确计量证明超过 H 时零准入/零生成。没有 H0 则余量/硬界未知，W 不可替代容量。维护有效工作窗口取 W 与正 H 的较小值，沿现 maintenance_ratio 默认70%触发，低目标较触发线低10个百分点（默认60%，整数舍入保证目标严格低于触发线）；既有32K场景得到22400/19200，历史首请求16382有可用区间。阈值是初始策略，不签实际信息保真或长期收益；保留现 B85 配置与旧安全点维护，CP2 迁移后删旧触发/hard_due。estimate/upper_bound 不把超预算估计冒充精确越界，未知/缺计量为不可评估，当前阶段沿原普通调用 grant 有界降级、没有额外重试或压缩循环；明确拒绝已知超界、当前软压力仅记录待维护，CP2 接手重整与复量，不能把本阶段当成压缩已前置。缺少准备事实的现扩展/测试 adapter 不补造；显式身份冲突拒绝，不将动态未选模当已绑定。反例：输出预留变化、独立上限不重复减、W 不能扩大硬界、低压/软压力/硬超界/未知/估算、上界不足以证明超界、身份变化；真实 AgentRun+Gateway+持久事实验证软线不额外消费、仅安全余量超界不准入，取消/预算来源不改。scope `artifacts/slice-verify/b94-cp1b2-policy-4a6bbca6-01/scope.json`。

**CP1b2a 实施与证据**：`ContextPressure.prepared/1` 读取实际准备的 ProviderRun 容量事实，`AgentRunBudget` 在既有当前 task/goal/round 核验后、物理 grant 前消费同一规则。已知超界拒绝，无物理行、无生成、无预算消耗；软线/unknown 保留真实准入及 context_pressure 派生元数据，原 usage 与执行事实不改。初始默认安全预留1%、目标低于主动线10个百分点，正式契约 VS-00L §20.2 已同步；这是本次工程策略而非供应商误差保证。红测33项10失败（8个独立政策及2个真实运行时缺口，`red.log`）；实现后修正非法W不得借实际容量伪造软线，最终33/33（`green-final.log`）。真实原生 Gateway + 隔离 AgentRun/持久行验证25000输入软压力只消耗一次真实调用、895输入+100输出/1000容量进入预留区拒绝且零物理 grant；Application 全量2009/2009、Provider容量29/29，合计2038/2038（`regression.log`），owned进程树全部回收。未更改 B85 设置接口或前端，既有配置仍只表示维护窗口。本轮不重复实模/桌面、无真实云端调用/作者库操作。

**后续边界**：已具备 CP2 在已核计量路由上消费本次预算判据的实现前提。CP2 须让当前任务在准入前请求合法整理/复量，消费明确结果，避免当前原始物理超界拒绝挡在整理入口之前；保持唯一 AgentRun，不重入旧步骤或重复物理调用，不延长 grant、不丢保护集。成功迁移后退役旧 usage 触发/hard_due；此时仍有合法的过渡消费者，不能先删。OpenAI 实际窗口来源、动态别名身份、真实云端计量校准与远端 HTTP 取消缺证保持 CP1 未闭环，不能以代码/确定性测试代签；不要求为开始 CP2 在已核路由的编排工程而先采购或猜测所有供应商能力。CP2 未实现、CP1/B94/B87 仍不签 PASS；最终原生与实模仍按 B94 §4/DoD。

### CP2a 开工冻结（27b95f1a）

真实业务 step 内可发生多个模型/工具交换，不能在高压后重启 step，或让正在同步准入的 Server 再等待必须向自己准入的摘要 task。`AuthoringSession.with_request_view` 目前一次 step 绑定会话视图，直接把 checkpoint 插入 Server canonical 段还会使 worker 的未提交尾部失去持久前缀一致性。首个检查点把真实 prepared IR/计量的维护裁决移至 SSE 物理容量 gate 与 grant 之前，复用现 `AgentRunMaintenance`、`ContextPressure` 和 `TranscriptCompaction`，只对高压业务请求用同一选择器派生确定性候选，保留最近项/当前回合/未闭合及活动任务保护，不假称覆盖已提交，不执行模型。低压/未知/禁用不额外规划，摘要操作不递归进入维护。准入和最终 ProviderRun 记录同次安全判定及候选类别/数量（不保存原文或计划），已知超界保持零准入；软压力仍按 CP1 过渡策略继续，不宣称压缩已发生。该边界是 CP2 后续确定性提交、同一业务请求重新准备的实际前置；CP2a 不改现安全点的唯一提交路径，不退役仍有消费者的旧 usage 触发。CP2b 必须先解决 worker 与 Server 同一 canonical 前缀及真实供给/used_refs 的更新后再续行，禁止隐式改写请求后让旧 IR 验证响应，禁止重跑含已发生工具/Provider 的业务 step。独立反例：原物理超界也能先见维护裁决，低压/未知/关闭不额外规划、实际 IR 的合法确定性选择与混合讨论的保护、仅一次物理 grant、无 checkpoint 假事件及原文变更。scope `artifacts/slice-verify/b94-cp2a-preflight-27b95f1a-01/scope.json`。

**CP2a 实施与证据**：Gateway 绑定实际 IR 的 application preflight，经现 SSE 准备体计量、取消检查后，在物理容量 gate 和 grant 之前由 AgentRunMaintenance 使用 ContextPressure 判定；TranscriptCompaction.plan_maintenance 直接消费实际 RequestIR，确定性选择排除纯讨论，最近项/当前工作回合及原覆盖规则保持。候选只记录状态、类别数与同源 body SHA，不写 checkpoint，不改实际请求、不占新模型额度；原 ContextPressure/AgentRunBudget 仍核实际准入。原 42 项3失败（`red.log`），修正编译缺失 alias 后42/42（`green-2.log`），新增启用维护的真实 Gateway/AgentRun 运行时场景后43/43（`active.log`）：实际准备请求识别1组较早完整工具交换，原材料/当前作者原话仍在本次真实发送体、一次派发/一次额度、无 checkpoint_created；该结构候选不等于持久来源资格已复核。实际物理超界可先见维护裁决，零物理 grant/零生成/零输出；测试关闭维护时显式 disabled。Provider493/493 + Application2012/2012，共2505/2505（`regression.log`），隔离资源树回收。本轮无真实生成/桌面、作者库改动、额外 worktree 或 push。

**CP2b 解除条件**：让同一正在准备的请求明确取得合法整理后的实际 IR/会话视图、候选同源复量与有效收益证据；当前 task 与持久 canonical 前缀、实际请求验证/观察资格必须同步，提交失败/无材料/无收益/取消等不得继续冒充成功。不依赖重新启动业务 step 或让 Server 阻塞等待自身准入。真正的确定性提交、复量、必要摘要编排仍未实施；CP2 整体未通过，现安全点与旧 usage 触发暂保留，待新消费者完整迁移再退役。CP1 云端实证等缺口与 B87 R19 历史失败/验收义务不变。

### CP2b 实施冻结（a68dce01）

首个真实纵切为 JudgmentProtocol 当前创作判断请求：沿现 Gateway 冻结的 route/params/call身份，以原 SSE 准备体的计量触发确定性候选，复用同一 adapter 准备候选，实际两份完整 body 同源精确复量；只有严格净缩减且候选已知在硬界内时，当前 worker 经 Server 命令序复用 CompactionRecord/AuthoringCheckpoint 原事务提交，原历史及未提交尾部不可变、事务内核实际候选消息/refs 与当前会话视图一致。成功才选择候选并单次准入/派发；无收益/不可信计量/候选仍硬超界保留原请求，原硬超界仍拒绝。checkpoint 写失败可在原请求适格时继续原业务，不伪称整理成功；已过期 owner/取消不得准入。实际采用的 IR 与 checkpoint 回到 JudgmentProtocol，重新派生真实 supplied_observations/used_refs 资格，成功、失败、已授权物理重试均不得丢弃已提交 checkpoint 或重发旧 IR。非 canonical 消费者仍只做原裁决，不隐式改写其请求。独立反例：实际 Gateway/AgentRun 的跨 run 原文、候选两份真实 body、一次物理 grant、实际 judgment 响应和持久 checkpoint、原硬超界救回、无收益与真实事务故障；不重复 step、不新增编排环、不改旧安全点直至完整迁移。scope `artifacts/slice-verify/b94-cp2b-deterministic-a68dce01-01/scope.json`。

**CP2b 实施与证据**：原业务请求在现 SSE 准备/计量处暂停于 grant 之前；Gateway 沿同一已冻结 route/params/call身份复用 adapter 准备候选，不创建物理调用行；仅在同源 exact 计量严格缩减且候选硬界适格时，由当前 worker 经 Server owner 校验、既有 CompactionRecord 事务提交。事务内 AuthoringCheckpoint 重新 compose 并比对实际候选 messages/refs；失败保留原请求/原历史，适格原请求可继续，超界仍拒绝。JudgmentProtocol 消费实际 IR 与更新的 canonical 消息，再派生本次材料资格；已合法物理重试沿提交后的同一逻辑请求，不重跑维护/旧 IR。低压无额外计量，非 exact 无可证净收益不进行候选复量；没有真实提交不发布 checkpoint。4个冻结用例旧实现4失败（`red.log`），实现后4/4（`green.log`）；扩展9/9（`edge.log`）：真实 Judgment/跨 run 历史、硬超界救回、无收益、真实 DB 事务失败、低压、候选仍超界、同会话并发追加使候选失效、实际取消及探测 worker 回收、真实本机拒绝连接及合法重试只用已提交候选。计量为确定性替身，真实 adapter 生成体与候选计量体相等并有实际 JSON 缩减，不宣称实测 token 节省或真实模型语义。Provider493/493、Persistence522/522、Application2021/2021，共3036/3036（`regression.log`），隔离进程树回收。

**下一步**：复用现执行接口将同样的 actual_request/原子前缀约束迁移至其余有 canonical 请求/响应校验责任的消费者；旧 safe-point 路径仅待完整替换，非 canonical 消费者不擅自改写。必要摘要与待提交原响应恢复仍须纳入同一当前 task/准入/有限收益循环；不可阻塞 Server 等待自身准入，不引入第二编排。不在 CP2b 纵切代签 CP2 整体、CP1 云端缺证、CP3 长历史/发现、CP4 恢复、CP5 真桌面和实模；B87 R19 NOT PASS 保持。无真实作者数据、真实模型生成/桌面、额外 worktree 或 push。

### CP2c 统一执行机制重构冻结（7d4c50ad，作者确认方案 B）

只读审查核实唯一直接业务维护调用 JudgmentProtocol，NativeToolExchange 是创作和质量评审共用边界，final-only 投影丢失 actual_request；独立 Operation.text_operation 即便带完整 run 身份也不拥有 canonical 会话维护职责。按 VS-00L §20.2/VS-00M §13 前向裁决，收归既有 runtime 执行依赖绑定，删除业务专用 execute_request；不要求业务逐个接入。完整 canonical IR 与工具选择后的实际准备 IR 是已有不同职责的值，由 Execution 同源绑定，完整结果在共享消费边界继承实际消息/资格而不缩窄源工具目录；内存上下文归属由既有构造边界派生并核实际 run owner，不进入 wire/持久第二事实源。旧 CompactionRecord 将 maintenance_view_changed 抹平为 checkpoint_persistence_failed，导致并发新增作者决定后发送原请求；保留失效原因，当前保守停止而不重发。普通事务失败且原请求有效仍按旧适格回退。独立正反例：新增原生工具只用 NativeToolExchange、无业务维护接入即获得压缩，实际解析收到压缩 IR，源工具目录/持久原文不丢；独立同 run 请求不压缩；会话失效零派发；既有 Judgment、低压、取消/重试、事务失败和恢复测试保持。scope `artifacts/slice-verify/b94-cp2c-unified-execution-7d4c50ad-01/scope.json`。

**CP2c 实施与证据**：`ProviderActivityProjector` 是唯一生产维护绑定点；`JudgmentProtocol` 与 `NativeToolExchange` 同用 `Execution.execute` 完整执行事实，移除业务专用 `AgentRunMaintenance.execute_request`。RequestIR 的 `context_scope` 为构造边界派生的内存归属，不持久化/不进入 wire；完整 source 与实际工具选择同源核验，继承实际消息/refs 保留工具目录。独立 operation 不参与会话整理；已有 final-only 独立操作仍有合法消费者，会话运行时不允许使用其丢失实际 IR 的结果投影。事务内 `maintenance_view_changed` 等语义失效原因不再折叠成存储故障，失效时零 grant/零派发；真实存储失败保留原请求适格回退。现阶段对无法证明会话未失效的并发变化保守停止，不宣称无关变化重准备已经完成。红测11项9失败（`red.log`），定向最终47/47（`green-final.log`）；首次全量回归发现预览消费者旧返回形状及测试注入依赖分类缺陷，已停止失败运行并回收进程树（`regression.log`，exit143/tree_finalized=true），修复实际契约；独立操作和无收益候选的旧状态断言按新机制核定，不削弱原零 checkpoint/零多余 dispatch 断言。相关消费者71/71（`consumer-regression.log`），最终后端全量4266/4266（`regression-final.log`，exit0/tree_finalized=true）。新增普通原生工具无需维护接入即获候选复量/提交，解析消费实际 IR，完整工具目录及原文保留；同 run 独立操作不压缩；并发失效不发旧请求。仅确定性 adapter/计量及真实运行/DB 机制证据，不代签实模/桌面。下一步：在同一运行时维护路径中完成合法的原响应恢复及必要有界摘要、真实预算与停止条件，再退役旧事后 usage/hard_due 自动触发；不回到逐业务接入，不另建 loop。CP2/B94/B87 未整体 PASS。

### CP2d1 请求前必要摘要及响应复用（e2947f01）

复用 CP2c 唯一运行时绑定及现有 TranscriptCompactionSummary/ProviderRunLog/CompactionRecord。当前物理准备的 session 请求且计量 exact、维护启用时先核可恢复的持久原响应；有合法响应则直接构造候选，不调用摘要模型；没有响应时先确定性选择。此纵切仅在无合法确定性候选、实际软/硬压力与合法较早讨论存在时，允许当前 worker 在真实业务派发前执行一次必要摘要操作；不启动第二 step/Agent，不递归维护。摘要独立路由与真实请求容量仍受原 gate，source_check 与 root grant 同一事务，预留至少一次后续业务 grant；记录原 operation owner 以及 request_preflight 来源事实，不沿用业务 call/step 身份。摘要的真实原响应仍在已有 operation_checkpoint 内，候选按 CP2b 同一实际 route/params 精确复量，严格净收益且候选适格才提交；提交时重新验证该持久响应、来源及 canonical 前缀。无收益/失效/计量未知不能由旧安全点绕过复量提交新请求前摘要（其不可变来源归属标记用于过渡期排除）；后续适格请求可零新摘要调用复量原响应，原始 bytes/hash/owner 不改。既有旧来源响应继续原恢复路径，旧自动触发与明确操作入口待下一步收敛。本检查点不承诺在已有确定性候选部分有效后同一请求进一步摘要，也不改变 CP4 终止来源资格。独立反例：真实运行无确定性来源时先摘要后复量/提交/业务发送；低压/最后一份业务额度不调用摘要；无收益不提交、后续请求只复用同一原响应；真实摘要/业务用量及 canonical 原文不丢。scope `artifacts/slice-verify/b94-cp2d-summary-e2947f01-01/scope.json`。

**CP2d1 实施与证据**：复用 CP2c 统一 runtime 绑定、原摘要规划/请求/准入/持久响应与 CompactionRecord，不增业务 step 或模型循环。对于当前精确计量的 session 请求，优先核合法 pending 响应并同源复量；无 pending 且无确定性候选时，按真实软/硬压力和合法来源尝试必要摘要。当前 worker 获原 Server 来源操作准入，原预算事务以根额度减一为摘要上限，保留后续至少一份业务调用额度；摘要独立物理身份、原始响应、实际路由与容量 gate、不可递归。新摘要 owner 的 maintenance_origin=request_preflight 记录实际执行来源，暂阻旧安全点无复量直接消费；原响应仍在既有 operation_checkpoint，成功候选原子提交才转移载荷，无收益保留待复量响应与原始历史。当前源资格变化时保留具体失效原因，零摘要/业务派发。4 个新增初始用例中3红1绿（`red.log`），实现并修正测试真实摘要 wire 识别后15/15（`green-2.log`）；同一实际 step 的两个业务请求复用同一摘要响应，第二请求仅剩1次业务额度且候选复量证明净收益，无第二摘要，16/16（`recovery.log`）。新增来源在摘要计量期间变为活动 run 的真实 DB 反例先红后绿（`stale-red.log`）；最终17/17（`final-focused.log`），Provider493/493、Persistence522/522、Application2029/2029，合计3044/3044（`regression.log`），各隔离资源树回收。当前计量与生成内容为确定性替身，真实 Gateway/adapter 请求体、AgentRun 准入/预算及 DB 源/事务机制，未作实模质量或桌面验收。

**仍需收敛**：CP2d1 在无确定性候选时完成必要摘要纵切，不代签已有确定性候选部分有效后同一请求内进一步有界摘要。当前 prepared 请求恢复以可信 exact 计量为前提，旧安全点仍承担旧来源、低压/未知下既有恢复及手动维护；新来源的收益证明边界为过渡责任，不能成为长期两套机制。下一步基于本次实际供给及有限收益/预算统一续行、合法原响应恢复和手动维护，再删除旧 usage/hard_due 自动触发及无消费者分支。CP1 云端实证、CP3 供给、CP4 来源资格/独立进程恢复、CP5 真桌面及实模保留，CP2/B94/B87 未整体 PASS。未触真实作者数据、未进行实模生成、未创建额外 worktree、未 push。

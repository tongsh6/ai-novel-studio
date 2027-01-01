# AU11 · 正式采用、舍弃及后续查证

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　doing（27A/B 代码迁移与相关验证完成，实窗及实际模型验收待办）

**本步结果**　27A 采用指定版本，27B 舍弃只动获准的稿。BUG-036 核处置回执能查回。重开后沿正式稿写下一场。 原件范围。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

**27A/B 正式采用与舍弃的现役入口（基线 7f155915，G1 仍 doing）。** 旧 `apply_author_answer/v5` 及其模型自抄作者输入、动作、字面引文、版本哈希全部退出，唯一现役 `accept_delivery/v1`（artifact_ref，需辨版才 version_ref）与 `discard_delivery/v1`（只有 artifact_ref）沿实际 RequestIR 作者提交、原题效果、同会话交付及实际 read_delivery 绑定，搜索命中不授处置资格。无可办组合不提供，采用与舍弃资格独立。由应用把本次真实完整原话、所指原件、提交/版本先后及来源还原至同一事务，不增加语义分类器或要求重问。同句原文采用不再只凭 origin：当前作者提交与完整登记要求、真实内容证明均须相符；晚到普通稿及晚到舍弃拒绝。真实已提交的手改按发生时间和版本选择；明确绑定省略版号，多个实版才给短引用，不能拿最新手改代替原决定。仍复用原正式题及界面直接提交路径；跨会话不可按原方案采用的手改不回落原文。批内同原件相反动作、两版及实际重叠正式目标在办理前一起拒绝，独立原件逐项提交；有序确认只供当前实际项。回执明确 adopted/discarded/duplicate/already_resolved/not_done，只有本次采用才报告正式写入，已办取原真实回执；BUG-036 模型回执只保留统一 artifact_ref，删除重复裸号，内层事务身份不变。实窗未知状态仍须按原件查回，不虚构真实桌面结果。

**验证与测试治理（作者 15:11–15:12 指出测试/回归不应机械膨胀）。** 先迁移既有真实产品测试，删除原工具的旧输入断言，不建并行套件。原逐组人物确认 `:all` 与有序逐项在现行合同下重复，收敛一项；原文目标投影与带真实交付的同一场景合并，将原人物/两类规则/章位/局部资格断言全部移入真实交付测试，避免相同 fixture 与 runtime 重跑。既有冲突测试加入两个不同稿件触碰同一概况字段与前项保留，既有采用/舍弃/重放测试核统一 artifact_ref 及 production_write_performed，无新增独立 test 声明。G1 起点 95b2ab75 后端源码 test 声明 664，盘点时 686，合并后一轮 685（净增21；源声明非实际参数化运行数，不直接认定21份都冗余），当前 G1 收尾需按业务不变量回查新增资产、合并真正重复及退役入口专属验证，保留实际反例，避免追数量。此次阶段受影响回归合并前 300 项 297 通过（3 个同基线问题）；末次针对改动后的 authoring_agent/adoption_service 146 项 144 通过（2 个旧问题），合并场景通过；66 RequestIR、10 领域及5个实际Web channel用例全过；严格编译、格式、编译/运行依赖环、架构、diff 通过。未把全部前后端都跑一遍作为每次改动的门槛。开发库1书100章，未建库/worktree、未改作品、未占实窗、未本地打包、未推远端。

<a id="structured-draft-lineage-gap"></a>

**2026-12-30 · 结构资料稿版本族的正式处置差额（G2 10A/10B 发现，未实施）。** 25B `structured_version_choices`、`read_delivery` 与 `MaterialSource.version` 已能只读精确交付原稿、每次真实提交的手改及其当前版本；`delivery_detail_page` 实际返回原件及分片。`CandidateVersion.content/revision_parent` 当前只为正文和卷计划建立前版关系，人物、世界规则等资料稿仍落到 `:unreadable`，`CandidateLineage.number_drafts` 也只识别这两类。现有 27A `DeliveryDecisionTool.target_keys` 的人物冲突键来自正式 `revision.basis.ref` 或 `profile_for.ref`，独立新人物无稳定正式身份；`AdoptionRepository.new_profile` 对独立新人直接分配新 ID。若仅接入 10A 的沿稿字段，两份实际属于同一未采用新人创建意图的稿，在不同提交中可能各建一人；既有回读和使用相同姓名均不解决它。另须承接 `CreativeMaterialBasis.revision/4` 的旧依据来源、旧决定撤回与新选，避免改一项丢全稿依据。现无事故断言，属于已确认设计的前向条件尚未承接。

**后续实现边界（沿本任务与 G2 联验，不增独立任务/储存体系）：** 复用 25B 的实际同版完整覆盖、精确已提交手改和当前未处置状态；扩展现有 `CandidateVersion` / `CandidateLineage` 表达资料稿直接来路与业务意图，不按同名或文字相似归组，不给未采用新人伪造正式人物身份；在现有 27A 的目标冲突与正式事务共同保护同一创建意图，旧版本仍可独立读、比较或合法舍弃，选择任一版本正式生效后其余同意图稿不重复创建；已有身份补传/现档修改仍使用既有稳定人物目标与版本，不能换人。原件、手改、旧依据、新变更、真实处置分别核实；先用指定新人两版、一人正式生效后另一版不可再建、与主动另创新同名者的反例对照。仅在该能力实际贯通时打开 `base_delivery_ref`，同一机制将来可承接已定稿的其他资料工具，不为人物另建专属谱系。确切落地方案待按统一交付与采用原约束进一步核定；G1/NEXT 原序不改。

**2026-12-30 · G2 人物资料稿已承接共同版本与采用机制（代码 checkpoint）。** `CandidateVersion.structured_hash` 复用真实原件与提交手改算法，`CandidateVersion` 只对实际人物资料交付及可核实直接前版建立谱系；`ArchiveReadBasis` 共用实际同版完整页覆盖，`DeliveryRead` 复用原 `structured_version_choices`，新工具仅选择真实已读待处置资料版。`CandidateVersion.character_intent/character_target_id` 统一正式版本目标和独立新人创建意图（正式采用才物化人物），`DeliveryDecisionTool.target_keys`、现资格投影和 `AdoptionRepository` 唯一正式事务共用保护，模型侧不接触派生人物编号。已用 G2 新人原稿、作者手改、续改、同族两版互斥、独立同名与现档原身份版本反例验证；`FulfilledProposal` 仍按真实业务字段核对，不把 `revision_of` 元数据当字段；原文登记和原有正文/卷规划版本机制不变。作者所见交付卡真实显示稿号及手改来路，不用旧稿摘要冒称所选手改。详见 [G2](../VS-00G-fact-inventory-run/G2.md)。未将其他资料工具提前接入，不代签全 AU11 或桌面。

**2027-01-02 · 世界规则稿承接同一资料稿版本族（G4 代码 checkpoint）。** `CandidateVersion`/`CandidateLineage` 以同一结构化 hash、替换目标与直接前版机制承接世界规则稿的新增创建意图与替换同一原条，不为世界规则另建专属谱系或表；11A/11B 的 `base_delivery_ref` 只列本次实际读全且仍可处置的指定版本，同创建意图两版在 27A 冲突，采用一版后另一版不能再建正式规则但仍可读、可舍弃，独立另设同名新规则仍可另建。详见 [G4](../VS-00G-fact-inventory-run/G4.md#worldbuilding-delivery)。

<a id="accept-delivery-review"></a>

#### AU11-4 · 27A 正式采用指定稿（2026-12-28 作者确认方案 C，未实施）

**四层落实与验收**　作者在两份稿中采用乙的指定手改版，另行舍弃甲。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创逐项辨认真实决定，只报告已办理的效果。 | 赞赏、试读、只否定一个版本均不推成整件处置。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [27A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) 采用指定稿，[27B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery) 只舍弃获准的未采用稿。回查走 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery)。 | 明确决定可直接办理。点选已办不再由模型重做，过期与已办能区分。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 绑定真实发言或题面、原件、版本及获准效果。 | 新稿晚到不抢目标。采用后新请求区分当时版本与后来手改。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 不可分的章位和正文共同提交，独立决定分项回执。结果未知先查原操作。 | 一项失败保留其余已办项。舍弃不动正式正文，不删手改历史。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　按 BUG-036 用返回的原件引用查回。对照已办失联、同稿相反指令与重复提交，重开只见一次正式效果，下一场沿乙稿。

**事实与定稿。** [27A 指令、动态范围和反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery)和[实发证据、方案及示例](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#accept-delivery-examples)。基线 `e24314b7`。117 次采用调用里 93 次正式采用，24 次被拒，包括 7 次作者引文不符、6 次原题未供该效果、3 次版本未匹配和 8 次操作不可用。不能把所有拒绝当成应用缺陷。方案 A 每次都配来源和版本，B 新设操作引用，作者确认方案 C，沿用实际原件，只有需要时选版。应用核完整作者提交、当时所指及实际效果。工具级指令、动态选项和反馈已整体定稿。保留当前 G1 排期。尚未授权实施或验收。

1. 沿[第七组](tool-boundaries.md#delivery-tool-review)、[25A](find-manuscript.md#delivery-search-review)、[25B](find-manuscript.md#delivery-read-review)、[26](verbatim.md#verbatim-review) 和 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L69-L83) 核主输入、等答补充、题内自由答复、界面直接确认和手改确认、同句原文例外。对照明确采用、只评价、先试写、选段、条件、改口和新的交付晚到。由实际请求核原件和版本选项，不按术语猜授权。读旧会话原件不继承写权。技术缺口不让作者重复批准。
2. 沿[原作者决定与事务](../../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#L146-L191)、[23B](confirmation.md#delivery-confirmation-review)和 [24](creative-questions.md#resolve-question-review) 核六类交付。用[第 29 章](../VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)核一话多项和实际入书稿，保留[普通题无正式效果](../VS00D-G-GAP-RECONCILIATION.md#L4227)、[必要依据变化](../VS00D-G-GAP-RECONCILIATION.md#L4339)及[同一输入核准版本](../VS00D-G-GAP-RECONCILIATION.md#L4530)反例。27A 与 27B 共用真实冲突保护。独立项逐件生效，不可分效果一次成败。相同提交的回执、另一提交已办、另行兑现、后项失败、结果未知及重开分别核对。
3. 随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、B92、B67、B105 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核同一次作者提交、实发声明、调用、事务、回执、后继实际请求及成稿。外部操作真实 Tauri 确认原件和手改可辨、作品真实写入与回读、重开不重复、下一章按生效依据推进，不把未选稿用作前情。不能以示例、调用成功或口头答复代签。

<a id="bug-036"></a>

- [ ] **BUG-036** 采用或舍弃后，单份工具回执里两处指向同稿的引用写法不一致，其中一个值不能直接用于查稿。2026-12-28 在 AU11-4 复核 27B 时核实，基线 `e24314b7`。本机 `log/llm-calls/dev/2026-12-26.jsonl` 物理行 115–117，[第 29 章](../VS00D-G-GAP-RECONCILIATION.md#L4130-L4134)同一发言三笔调用的后继请求中，`data.source_refs[].ref` 与输入 `artifact_ref` 原值一致，`data.content.target_artifact_ref` 均少了 `artifact:`。核得同一内部对象，无证据说明这次发生错稿或模型曾据此误调。 **2026-12-29 扩样，仍未解决。** [12 月 24–28 日的处置与回读](../../../docs/design/notes/2026-12-29-application-execution-mechanisms.md#evidence)按同书、会话、运行及调用号复核。93 次采用、2 次舍弃的成功工具结果均见此差异。还原前缀后与输入及同一请求中实际决定所指均一致。95 个不同决定编号，未发现这 95 次因该写法错投的证据。未改代码。
  - [事务内部目标](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1192-L1209)经 [Application 合并回执](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L594-L608)与模型可用引用同时发出。[原件读口](../../../apps/novel_application/lib/novel_application/draft_discussion.ex#L125-L147)要求完整引用。区别于 [BUG-025](../VS00D-G-GAP-RECONCILIATION.md#bug-025) 的来路缺漏和 [BUG-034](find-manuscript.md#bug-034) 的搜索命中。按[同用途引用原样复用](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L521-L527)随本项及 [27A](#accept-delivery-review) 统一处理。当前未修复，不改 G1 排期。
  - 在模型实际供给边界复用原件引用，内部决定身份、[关联暂缓](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L477-L497)、重放及历史证据保持真实。验采用与舍弃两条路径的正式回执、同一提交恢复、同源下次请求和 25B 查处置。相同用途的引用原样可读，不暴露用途相同的第二种写法，不扩大写入权限。
   - **2026-12-30 实现及专项验证已通过。** 模型方向回执只返真实 `artifact_ref`，内部 `target_artifact_ref` 进入原事务/readback 时保持不变；复用既有采用、舍弃及同一次提交重放的测试核实际引用、真实 effect 与是否正式写入。实窗、真实模型后继请求仍待验，不签收整个 BUG。


<a id="discard-delivery-review"></a>

#### AU11-4 · 27B 舍弃指定未采用稿（2026-12-28 作者确认方案 C，未实施）

**事实与定稿。** [27B 指令、动态范围与反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery)和[实发证据、方案及样例](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#discard-delivery-examples)。基线 `e24314b7`。同书 119 次处置工具调用中仅 2 次舍弃，均来自第 29 章的同一条真实决定，两份不同原件各收到真实舍弃回执，不能作为通用成功率。方案 A 在只有一份时省略参数，B 随稿选版，作者确认方案 C，始终明确选一份原件。主创理解是否整份放弃，Application 核实际来源、权限和整项影响。工具级指令、动态选项和反馈已整体定稿。[BUG-036](#bug-036) 未修复，未授权实施或验收，当前 G1 排期不变。

1. 随 [25A](find-manuscript.md#delivery-search-review)、[25B](find-manuscript.md#delivery-read-review)、[27A](#accept-delivery-review) 先复核 [BUG-036](#bug-036) 及[同名同号的两份早稿](../VS00D-G-GAP-RECONCILIATION.md#L4124-L4134)。核实单项、只否定部分、只撤手改、整份放弃、独立新稿、旧会话新决定、占位后仍可舍弃、迟到稿、同句原文例外不适用、未发编辑保护。沿 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L25-L35) 核六类交付，拟建章不留空位，已有位置及正式内容不变，不自动补稿。
2. 沿 [23B](confirmation.md#delivery-confirmation-review)、[24](creative-questions.md#resolve-question-review)、[22B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#deferred-withdrawal-feedback) 核逐件点选、原题自由答复、等待期补充、[择一不连带舍弃](../VS00D-G-GAP-RECONCILIATION.md#L2830)、单稿解决与多稿未决。核后继只沿现有合法选项推进。对照 [BUG-012 已有结果](../VS00D-G-GAP-RECONCILIATION.md#L1044) 保留同句不同稿一取一舍、同稿冲突、先决条件、已办项保留、另一提交已办和断线回查。不得把无正文变化当作未办理或已舍弃的凭证。
3. 随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、B92 和 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint)，核对真实作者提交、当时所见、实发选项、逐项事务回执和后继请求。外部操作真实 Tauri 核原件、手改、正式原文、重开和跨会话续写，保留[第 9 章误用未采用稿](../VS00D-G-GAP-RECONCILIATION.md#L3767)的反例。舍弃不增正式内容或触发相应正文维护，不把弃稿情节当事实，也不漏掉有独立依据的线索。现有样例不代签。


**2026-12-30 实窗 22:40–22:52（3fae108b）。** 《落潮邮局》真实第一章交付卡打开、可见正文全文 1008 字符，作者引用该稿并自然说定稿入书（明确本稿，不靠旧候选按钮），实际 `accept_delivery` 一次、后继读正式章，正式内容与原件哈希一致。作品概况两次直接保存实现原稿，实窗「已有此结果」正确；主创最终仍误称点击采用，沿 [BUG-039](../B105-authoring-hooks/CP2.md#bug-039) 核作者处置来路的动态供给与回复。另见 B48 实际同句局部改指和真实跨会话原件查回。旧稿谱系完整复验、手改后跨轮、容量故障后接续等仍不代签。

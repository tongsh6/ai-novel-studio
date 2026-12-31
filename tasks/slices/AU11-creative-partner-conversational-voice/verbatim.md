# AU11 · 原样登记作者内容

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo（G1 内 26 首个代码 checkpoint；BUG-035 声明/领域/Stub 正式读回已修，目标与短引用迁移及实窗待继续）

**本步结果**　26 核原样登记及BUG-035。混合稿用“原信照录、前后重写”对照，不能按整份照录直接入书。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="bug-035"></a>

- [ ] **BUG-035** 作品概况的原文标签按设定标签数组供给，概况却只收一段文字。2026-12-28 在 AU11-4 复核 26 时确认，源码基线 `e24314b7`。本机 `log/llm-calls/dev/2026-12-24.jsonl` 第 11 行实际 `register_author_content/v11` 声明中，`work_profile.source_fields.tags` 和 `world_setting.source_fields.tags` 都要求数组。沿[模型字段声明](../../../apps/novel_application/lib/novel_application/author_content_tool.ex#L53-L70)、[选段数组转换](../../../apps/novel_domain/lib/novel_domain/author_literal.ex#L50-L69)、[列表校验](../../../apps/novel_domain/lib/novel_domain/author_literal.ex#L113-L130)、[概况交付](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1844-L1852)及[概况字段类型](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L89-L108)，按声明选取的概况标签会成为列表，无法通过概况文本校验。实发形状与生产消费不相容已核实，未据此认定样本有作者提交该字段失败，更不能把 40 次调用中的其他拒绝算到本项。
  - 区别于已关闭的 [BUG-030](../VS00D-G-GAP-RECONCILIATION.md#bug-030) 的人物操作参数。由 AU11-4 在 26 落地时按对象与字段共同核定，不只改描述。作品概况 tags 按[02 定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1406-L1410)选单段标签文字，保留原标点、空格和顺序。设定 tags 仍逐一选择。不能拆词或拼接改变作者原文。用真实 Tauri 的两类原样委托、实发声明、交付和正式回读核实，分别验证只看稿与明确采用。2026-12-30 已修声明和业务选字，真实 Agent Stub 的交稿→同句明确采用→正式概况读回与原文完全一致；真实 Tauri 验收尚未完成，不改变 G1 顺序。

<a id="verbatim-review"></a>

#### AU11-4 · 26 原样登记作者内容（2026-12-28 作者确认方案 C，未实施）

**2026-12-31 作者裁决，待本专项实施。** 按 [26 原件取字原则](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content)收口交稿和采用。人物、设定、概况及历史稿件的正式写入从绑定的原件和范围取值，保留正式授权和目标版本约束。同步退役被替代的文本比对和专属回归。验收对照原件与最终读回，核实际保留效果。G1 消息与重试批次只确定该原则。

**四层落实与验收**　作者一回要求整封信照录，另一回要求保留信件、重写前后动作。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创辨认引文和委托，原样要求不自行润色，保留原格式。 | 纯照录逐字相同，混合稿只在获准部分创作。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [26](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content) 只登记作者原件，混合创作沿 [17](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)、[18B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose) 或 [18C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose) 保护原段。 | 概况可用类别与实际接收一致，缺原文不能靠模型重抄宣称保真。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-author-request-messages.md#templates) | 指向同会话实际提交、准确片段及其分隔，区别未发编辑和重复原句。 | 读取相同文字的不同位置能还原作者所指处，异书材料不混入。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 应用按真实来源取字，核同句直接采用例外。混合稿另核正式授权。 | 登记成功不冒充采用成功。后者失败保留已交原件。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　按 BUG-035 对照概况、重复片段、混合换行和改写。比原始提交、交付原件与正式读回，核信内字节和前后范围。

**事实与定稿。** 基线 `e24314b7`，见 [26 指令及条件反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content)和[实发样本、三种方案与声明示例](../../../docs/design/notes/2026-12-28-delivery-and-formal-work-tools.md#verbatim-examples)。40 次调用均在 24 日，18 次交付，22 次被拒，不能推广为日常创作成功率。作者确认方案 C，由主创选登记要求、具体去向和原文范围，应用复用真实作者输入取字。保留完整来源和作者主权，代价是按实际请求准确提供定位、目标和版本。工具级指令、动态选项和反馈已整体定稿。[BUG-035](#bug-035) 未修复，未实施或签收，不改 G1 排期，不重开历史原文登记范围。

**2026-12-30 26 首个代码 checkpoint（基线 4fe02823）。** 以 [G1](../VS-00G-fact-inventory-run/G1.md#g1-verbatim-source-checkpoint) 记录实际复验：概况标签单段选择、设定标签逐项选择的 cardinality 由 AuthorLiteral 同一字段契约供给并用于选字与列表保真校验。包含重复标签、全角分隔及空格的实际作者原文进入真实 Stub 交付和同句明确采用后字节相同；旧错误形状拒绝。把实体作者输入恢复（直接原话/完整实际历史页）移入 AuthorInput 单一 owner，SessionHistory 不再拥有第二处取字，Question/Decision/登记共用。仅枚举当前实际可复现的作者来源，拒绝冲突同身份、未完整历史及模型转述；单一来源查询仍限指定引用。没有额外数据、工具调用或新持久化。295 应用回归 291 通过（4 既有），66 RequestIR 与 10 领域全过，最终专项 16 通过，严格编译/架构/资源边界验证。下一截面才统一新工具名、动态 request_ref/content source/target、短片段和恢复回执，当前唯一现役 register_author_content/v12 未并行发布第二个工具。实窗与实模待验。


**2026-12-30 26 第二段（基线 6d023cdb）。** 实际 RequestIR 选中的完整作者来源按会话一次查询提交行并逐字校验（同身份歧义拒绝），动态声明只提供当前有资格的要求和实际可用原文，跨目标旧要求提前在 schema 拒绝，旧内容仍可明确选用。沿用现役唯一工具，未增加第二入口；答复资格随真实运行 answer_refs 进入准备。VerbatimSource 投影按书/会话/委托/原文绑定短引用、原行首尾和有界重句邻文；保留 CRLF、空行、空格，错误来源、逆序、同段首尾、未供给命中及旧数值选区均拒绝。真实 Stub 双来源明确选择及同句标签采用、14 专项通过，297 应用回归 293 通过（同4旧失败），66 RequestIR、10领域全过；严格编译、全运行依赖环/架构、开发库 quick_check/FK/1书100章。该截面尚未将短引用作为模型输入，也未迁移具体目标、重句实际观察恢复及交付回执；继续一次完整迁移至 propose_verbatim_content，不保留并行旧工具。未新建库/worktree/实窗/打包。

**26 确切业务目标第三段（基线 6619d460）。** 普通正文和原文稿沿同一 StructureMaterial.prose_target_options 还原真正空书、卷末、邻章插入、空章位/空章/既有未写场；ProseInput.literal_target_options 复用实际普通正文声明，按可用章版本、末页/全章、局部连续已读段供给，未读/截断、不同场及受目标限制的范围不扩大。VerbatimTarget.catalog 分业务对象生成短目标，新增/首次身份小传（来自真实有效取舍、未有小传）/修订人物、五类新增设定/已核世界规则替代、概况（reader_blurb业务字段）独立。已有别名不提供有风险的覆盖。实际 Stub 读人物、两类规则和本章验证精确去向，以及同轮有效取舍首次小传；空书、插章及末卷等结构反例验证。299应用回归295通过（同4旧失败），66 RequestIR、10领域通过，最新45专项通过，严格编译/全运行依赖环/架构和开发库1书100章检查通过。目标目录已具备，但新的短引用合同尚未接到正式工具：下一段迁移唯一原文入口、源字段与业务参数映射、精确局部操作、重复匹配反馈和最终原件 proof/回执；不得把内部目录测试标为26整项完成。

**26 唯一原文交付入口第四段（基线 0c0a42a2）。** 运行时只提供 `propose_verbatim_content/v1`，旧 `register_author_content/v12` 与旧选字/payload 供给已退出。当前实际委托 R、完整原文 S、具体目标 T 各自绑定，单来源省略 S，唯一来源不供 whole。模型仅选择字段和短片段/唯一原句；应用重核原目标和字节，保留完整委托，实际重句失败回执提供有界真实位置，后继仅恢复实际可见回执。章末、整章、局部与新章复用现行正文资格；同项绑定局部位置和新原文，连段不能跨未读或不同场；单片文字默认 replace_text。新章、卷、场题名按源字段选字并复核最终落点；身份首次小传复用真实取舍和固定身份，设定替换保留原标题/标签，概况标签与简介映射按实际字段。原件回执区分 delivered/reused/no_change/not_done，不直接正式写入；同句明确授权仍走现役正式处置，不重复问。实际 Stub 通过新章正文及题名逐字采用、同句世界规则与概况、旧原文选择、重句恢复、人物修订/首次身份小传采用、规则不变/完整替代、局部正文、复用及越界拒绝。301 应用回归 298 通过，较基线的 4 个已知失败减少一项：原文新章通过；仍有3个既有章位/交付边界失败（outline_integration:550、authoring_agent:1474、3353），未改其断言。66 RequestIR、10领域通过，严格编译、格式、编译及运行依赖环、架构和 diff 全通过。限现有业务能力，不提供增量别名覆盖、严格选区混合稿、插入及 join 等尚无无损业务能力的分支，保留专业创作入口。尚需实窗/实模及 27A/B 整体迁移和 G1 验收，不称全项签收；不建库/worktree、不占桌面、不打包、不改百章作品。


1. 复核 [BUG-035](#bug-035)、[旧声明修正与首章实证](../VS00D-G-GAP-RECONCILIATION.md#L3106-L3109)、[逐字登记纠偏](../VS00D-G-GAP-RECONCILIATION.md#L3679-L3681)。对照作者讨论、允许整理、明确逐字照录、已交手改、原句与新增内容混合。核同一发言或较早同会话完整来源、精确重复片段与 CRLF、来源不全、不同作品及会话隔离。验证无须作者代查编号、重发整段或重复批准。
2. 随 02、04、05、07、08、10、11、12、17–18 和 [25B](find-manuscript.md#delivery-read-review) 核空书开篇和已读正文、两处局改、真实章位与来路、人物同名和已有身份、别名保全、世界规则与其他设定分工、概况标签及数字。只开放声明、领域和后续使用都能承接的组合。同步核正文局部修改与新稿内原句的保真复用，混合稿不套同句直接写入例外。
3. 按 [AU-05](../../../docs/design/acceptance/author/AU-05-artifact-adoption.md#L69-L83)、[23B](confirmation.md#delivery-confirmation-review) 及 27A 核仅交稿、实际需确认、同一句明确授权、后续改口及原件复用。不重复交稿，不让未采用的信件或人物原文变成正式事实。随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、B92 和 G1 核真实请求、所选的原始文字、实际回执、后继消费和正式读回。外部操作真实 Tauri 核作者可见结果、重开和未涉及部分，静态样例不代签。

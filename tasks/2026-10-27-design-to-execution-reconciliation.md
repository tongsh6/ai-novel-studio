# 2026-10-27 全量设计到执行任务对账

- 状态：**done（2026-10-27，全量盘点、任务拆解与登记完成；未进入产品实现）**。
- 类型：跨周期设计/任务对账，不是产品 slice，不授权代码实现。
- 来源：作者要求不能只同步元原则与台账，必须分析全部设计及 `tasks/slices`（含 v3），把未实现、要修改、将要实现的内容拆成有依赖和验收的任务。
- 既有边界：`docs/design/` 为唯一设计真源；v3 是当前主导设计血缘，`tasks/slices/v3/` 是历史命名的当前承重工作区；B39 / VS-00K / ADR-0030 / AU-15 已有工作保留，不重复发明求证架构。

> 2026-10-30 口径补充：历史分组的覆盖数字表示当时的盘点范围，不能当作所有设计条款已有任务或实现完成的证明。当前逐文件归属、部分承接与缺项以 §14 为准。

## 1. 目标产物

本任务只负责全量覆盖、证据对账、跨任务去重和登记，不直接实现产品能力：

```text
设计条款与任务原文
→ 当前生产实现 / 测试 / 真实页面与实模证据
→ 保留 / 修改 / 未实现继续 / 将实现 / 补验 / 退役
→ 原任务承接或新增任务
→ 依赖、阻塞与 NEXT 当前可执行顺序
```

完成标准不是“所有文件被提到”，而是每个可行动项都有来源、当前证据、真实消费者、承接任务和验收方向；每个不需要行动的文件也有可解释的不行动理由。

## 2. 全量范围

按盘点开始时的当前工作树：

| 分组 | 范围 | 覆盖要求 |
|---|---|---|
| 主链与领域 | `docs/design/00*`–`08*`、`domain/`、`foundation/`、`tech-stack/`、`notes/`、`docs/product/` | 主链逐条；notes 只作输入；技术约束不机械造任务 |
| 契约与决策 | `contracts/`、`adr/`、`schemas/` 全部 Markdown/JSON | 区分 Accepted/Frozen/Proposed、代码实现、schema/前端消费与真实验收 |
| v3 slices | `tasks/slices/v3/` 全部 20 份 + `tasks/2026-06-14-design-v2-to-v3-absorption.md` | 原任务、DAG、后续承接和退役逐一对账 |
| 后续 AU/B 轨 | `tasks/slices/` 根目录全部 AU/B/BEHAVIOR 文件 | 以原任务状态和剩余后果为准，不以索引摘要替代 |
| 其余任务 | `tasks/slices/` 根目录其余全部文件及 `tasks/` 顶层文档 | 去重、识别临时文件、保留最新并行完成状态 |
| 验收与 UI | `acceptance/`、`quality/`（设计与运行）、`docs/engineering/`、`docs/coding-standards/`、根 `AGENTS.md`、`docs/design/ui/`、quality scenarios/fixtures | 区分未实现、已实现缺验收、机制证据与真实模型行为；工程约束不机械造任务 |

基线数量（父子目录不叠加）：`docs/design/` 165 份 Markdown、`tasks/` 192 份、`tasks/slices/` 189 份（其中 v3 20 份）、`docs/design/schemas/` 38 份 JSON、`quality/acceptance/scenarios/` 214 个 yml。

## 3. 分类与登记纪律

| 分类 | 判定与动作 |
|---|---|
| 已实现保留 | 当前实现与证据满足目标，不重复建任务；历史证据保留 |
| 要修改 | 已有实现/机制，但责任、数据流、契约或消费面需要改变；优先修改原任务或明确承接者 |
| 未实现继续 | 原任务未闭环且仍有效，沿原任务推进，不新建重复任务 |
| 将要实现 | 目标需要新增能力或新承重 slice，必须写清七问、依赖和验收 |
| 补验 | 已有实现，缺真实页面、真实模型、原生交互或恢复证据，不重做产品功能 |
| 退役/被取代 | 已被新设计或后续任务取代，标 superseded/deferred 并链接承接者，不进入实现队列 |
| 需裁决 | 证据冲突、范围选择或作者主权事项，列出具体决策，不由 AI 擅自拍板 |

登记要求：

1. 原任务是执行状态唯一真源；本文件是覆盖与处置总账，不复制每份任务的详细执行记录。
2. `tasks/NEXT.md` 只保留一个当前任务、已核实有明确下一步的候选和阻塞/延期引用；候选按优先级与依赖列全，不设数量上限（2026-10-30 作者确认，见 §12），不写成混合历史与未核事项的完整 backlog。
3. 新增文件只放既有 `tasks/` / `tasks/slices/`，同步所属 README 与 `00c`；不新建 plans/specs 目录。
4. 新实现任务必须有 Contract / Invariant / Boundary / Consumer / Proof / Acceptance Driver / Exploration；只有设计输入时先标“需设计/评审”，不得直接授权代码。
5. 真实模型行为、确定性机制、真实页面、局部测试分别标证据，不互相代签。
6. 时间线等领域读模型按依赖排序，不抢通用求证架构的前置；不为每个领域新增固定 prompt packet。
7. 并行任务与 WIP 按当前状态保留；完成项不留在 NEXT，未闭环后果不得因合并或移出队列销账。

## 4. 分组结果汇总

> 六组只读审计结果将在此合并。未完成前本节只保留占位，不把待核对项写成事实。

### 4.1 主链、领域与技术设计

覆盖：主链 15、domain 12、foundation 6、tech-stack 18、notes 16、product 3，合计 **70/70**。notes 只作设计输入，不自动授权实现；旧技术选型“锁定/必须”不自动等于当前生产事实。

| 对账 ID | 分类与当前证据 | 承接与依赖 |
|---|---|---|
| A01 求证主链 | 未实现继续：B39 已证正文 profile 白名单、Base refs、used refs、replay 仍未闭环；CP0/预研已有 | 沿 **B39 CP1→CP4**，不另建架构；ADR-0030 Accepted、Base refs 形状/探索预算/CP1 边界先决 |
| A02 guidance 与 AU11 语义 | 要修改：`guidance_mode/element_focus` 非完整当前实现，AU11 旧场景 blocked；B27 34/40 known-gap | 沿 **B27**：G3 schema/旧 envelope 退役边界、五个失败定向硬化；B40 只做 AU11 场景重锚，不另起 envelope 项目 |
| A03 VS-00G 完备性与假定 | 未实现继续：CP5e 证据冲突，触发 C、寿命、works 假定、记忆富化开放 | 沿 **VS-00G**：先 A3 确认→正式档案、A2 否决→缺席守则，再按真实触发安排 C；不重复五账或新假定表 |
| A04 LongRunner 批量初稿 | 将实现（延期触发）：`TaskRunner` 异步仍只是 sleep/checkpoint/complete，真实生产消费者只有导出，批量入口未开放 | **条件式新任务 LONGRUN-BATCH-DRAFT，当前不排期**：作者重新开放批量需求；多单元后台、逐章 tentative、跨重启不重复、外部真实页面；B39/UA01 durable 不顶替 |
| A05 Projection 刷新生命周期 | **主审冲突，暂不据此新建**：一组只见 STALE/读取服务，另一组已证 B28/ReadingMode 有 FRESH/STALE/REBUILDING/FAILED 与 refetch/retry | 先按 **AU08/AU10 现有实现补验**，不重造 projection job；需核当前 ReadingMode、adoption hint、失败/重试契约，FAILED 与旧内容处理以现实现为准 |
| A06 Developer replay matrix | 未实现继续（深层 replay）：scoped old-turn/partial 已闭环，developer 权限、多类型、registry/redacted、reason catalog 开放 | 沿 **AU07 file-level follow-up**，不另建重复 `AU07-DEVELOPER-REPLAY-MATRIX`；先冻 developer 权限与真实消费者，B39 CP3 的 observation replay 分属其内 |
| A07 注入安全边界 | 补验先于实现：未检出专用 injection guard，但 GateOrder/Orchestrator/adoption 已有结构防线，不能据模块缺席断言无防护 | **新任务 SEC-INJECTION-BOUNDARY（先补验）**：作者输入/作品观察中的越权写库、伪采纳、泄密对抗；失败才做最小防线，不预建空 Guard，不重复 B39/SU01 |
| A08 PaperTrail 生产真相 | 要修改/待裁决：依赖与 versions migration 有，生产调用未检出；现有 `source_revision_ref + StateTrace` 是另一实现路径，spike 未勾 CI | **新任务 REV-AUDIT-PRODUCTION-TRUTH（先裁决）**：保留 PaperTrail 还是正式采用现有 revision/trace 替代；先只读 versions 存量与消费，再 ADR，不能直接删表或把 spike 当生产证据 |
| A09 技术栈当前重定 | 要修改：langchain/instructor/GenStage/Horde/OTel 等声明与当前 mix.exs、Provider、自研 codegen、Tauri sidecar 不一致；PaperTrail 例外单列 | **新任务 TECH-STACK-CURRENT-REBASE（doc/必要 ADR，非倒装依赖）**：逐项给当前证据或 supersession；以代码/lock/CI/Tauri 配置为准，不重装旧库，联动 A10 |
| A10 Multi-Agent 当前边界 | 要修改（必须作者裁决）：tech08 把 process-isolated Multi-Agent/24x7 当 day-1 绝对约束且“全部通过”，当前承重为统一 AgentRun，B39 禁第二 runtime | **新任务 ADR-MULTI-AGENT-CURRENT-BOUNDARY（只先裁决）**：保留/延期/supersede 由作者定；不得由审计擅自推翻历史拍板或借 B39 偷建第二 loop；tech08“全部通过”不得当验收事实 |
| A11 Canonical 引用与状态纠偏 | 要修改（doc-only）：glossary 错 ADR/死链、07 退役卡仍作前提、D6/I5/B22/B34 等状态前后矛盾 | 归 **本全量对账任务/必要时的 TECH-STACK-CURRENT-REBASE** 统一修正，不重做 absorption、B13B 或 DS01 产品实现；多 Agent 不确定项交 A10 |
| A12 时间线与时点状态 | 将实现（B39 后评估）：无同名 timeline_event/state_snapshot 生产对象，MemoryItem/Ledger 可能替代部分语义但无 Accepted 映射 | 沿 **B39 CP4**：先通用 chapter_read/prose_search 观察回流证明，再决定建立/映射/退役；不先建表、不把 08“已覆盖”当实现、不硬补模糊时间 |
| A13 创作方向长期召回 | 未实现继续：会话级软约定，跨会话/压缩无召回、why 与生命周期 | 沿 **AU09-work-direction-memory-recall**：先类型裁决，再采纳写入/召回/why；不把主档案更新当召回证明，不重复 B27 输入审计 |
| A14 B3 toolbox 遥测关联 | 未实现（B3 子项）：VS-10 spine 已有，但 toolbox run/turn 绑定 todo；AU-15 也要求 query→observation→provider call 对账 | 沿 **B3 observability 批**：统一 LogContext/异步边界与 B39 证据词表，不新建日志平台 |
| A15 B10 omission/摘要质量/why | 未实现（B10 子项）：OmissionNote 主要只覆盖 prior_prose，summary window/roster/ledger cap 缺省略记录；四栏结构不等于摘要质量 | 沿 **B10**：逐项 omitted refs+reason+恢复；区分 APP 未提供与模型未读取；why 面板只在真实消费者出现时做，不加固定 packet |
| A16 live vendor / SI T5/T6 | 补验（凭据）：SU01 矩阵/离线完成，live vendor、OAuth、DeepSeek live、SI T5/T6 仍 blocked | 沿 **B4 + SI + SU01**：真实凭据/订阅环境与生命周期；无凭据保持 blocked，不以 stub 或旧 live 代签 |
| A17 P1 word-count B/C | 未实现：A 已证空章/短章/阈值，重复段/重复章、缺章率与 word-count.json 补全未做 | 沿 **P1-word-count-audit B/C**：确定性段落比对和计划 seq↔已采纳章对账，不把计划章当正文，不先跑重型全量 |
| A18 P2 500K 里程碑 | 将实现（后续里程碑）：P1 已关闭，P2 尚无 500k；ReadingProjectionRepo 仍 `@audit_stage :p1`，不能直接复用阈值 | **条件式新任务 P2-500K-MILESTONE，当前不抢 B39 队首**：依赖 P1 B/C、作品级阈值、作者预算/排期，≥500k 有效字、每章≥2000、分卷/连续性/重开/导出；P3/P4 不提前吞并 |
| A19 AU04-AU06 行为矩阵 | 补验/未实现余项：高风险确认、取消、supersede 已有，但成功 terminal history、blocking clarification、持久 BehaviorBinding/timeout 未全闭 | 沿 **AU04-AU06**：先真实可达 producer，S4 只在误判/产品要求时另评；不伪造 producer，不重复 DS03 awaiting 恢复 |
| A20 外部探索翼 | 将实现（条件触发）：内部探索已有，SearchProvider/web_search 未生产；出站授权、来源可信度、query 脱敏未决 | 沿 **UA01-CP6**：真实研究需求+作者拍板出站粒度/来源信任/脱敏；外部资料只产带 URL 的 tentative 候选，采纳前零 canon，非 B39 CP1 前置 |
| A21 狗粮 runner 余项 | 要修改（验收 harness）：P1 实模已完成，B6/B7/B9 的帧分类多源、确认路径、Q1 空章、Q4 重复观察仍有债 | 沿 **P1 dogfood/对账**：只迁移真实旅程所需分类/确认/恢复，不改生产配合 runner，不做全 runner 框架重构；needs_confirmation 显式确认或 skip 计数 |
| A22 历史会话与档案矩阵 | 补验/将实现后续：历史搜索缺命中高亮/定位 turn，stats/detail current、pending inbox 等仍 partial | 沿 **AU03/AU09 已登记后续 checkpoint**：按实际 UI 需求拆小步，不重复 AU07 persisted query 或 AU12 快照；D09 持久 inbox 与档案视图统一承接 |
| A23 I10 文学盲评 | 补验（人工门控）：canonical-3e 与原生 scoped 提供样本，未指定负责人/时机 | 沿 **I10 既有条件项**：作者指定负责人、样本、时间、rubric；`walkthroughs/<date>/` 归档，工程/实模/文学结论分开，不用 LLM-as-judge 代签 |

**不另立任务组**：domain/33 Experience、NEM-GAP-02/04、domain/25 与 NEM-GAP-05/06 维持真实消费者触发；tech-stack 的 PostgreSQL/Horde/分布式/OAuth/OTel collector 属阶段 2；P3/P4 不跳过 P2；`structured-output-library-choice` 不重装 instructor/langchain；notes 中已承接的 Agentic loop、判断循环、容器调查、M5/M6、业务审计只保留后续原任务，不重复开。

**主审冲突单列**：A05 与 D13 对 Projection 当前实现程度判断不同，必须先核代码，不能按较旧设计新建生命周期；A06 与 D11 同指 AU07 后续，统一沿 AU07，不另立重复任务；A08/A09/A10 涉及历史明确技术拍板，必须由作者裁决，不能仅按“当前没有模块”就宣布 superseded。

### 4.2 契约、ADR 与 schema

覆盖：contracts 21/21、ADR 31/31、schemas+索引 41/41，合计 **93/93**。Accepted 只表示决策接受，Frozen 只表示设计冻结，codegen 只表示可生成；三者都不自动证明实现或验收。

| 对账 ID | 分类与当前证据 | 承接与依赖 |
|---|---|---|
| B01 Planner 语义边界 | 要修改/未实现继续：`PlannerBoundary` 仍偏局部 forbidden/ref 检查，完整 judgment→frame→plan 语义边界未闭合；B26/B27 不替代 | 沿 **B27 CP5 + B26 后继校验**，不建第二 Router/关键词分类器；与 B02 裁决联动，真实 gate/replay 验收 |
| B02 主链语义收窄 | 需裁决/部分退役：primary、reply-only decision、next_action、只读 output 的 Accepted 字面与当前实现不同，直接补字段会造无消费者对象 | **新评审任务**：主链语义收窄 ADR，先拍板再改 schema/代码；与 B01/B03/B18 联动 |
| B03 Gate 残余 | 要修改：12 门与 allow 已有 PASS，但 blocked 页面、真实 behavior/slot、同键异 payload 一致性未闭合 | **新后续任务 GATE-ORDER-RESIDUAL**，沿原 done 不重复；依赖 B02/B01，局部故障矩阵+可控真实页面 |
| B04 ChapterSummary 转换边界 | 要修改：Draft 矩阵已落地，`ChapterSummaryRepo` 仍可绕矩阵，非法转换没有仓储级保证；不是宣称已有非法数据 | **新小型后续 CHAPTER-SUMMARY-ADOPTION-BOUNDARY** 或 Q1CB 明确 follow-up；ADR-0019，非法注入回滚、合法 supersede 不回归 |
| B05 账本 StateTrace | 未实现继续：VS-00F 原任务仍记只有业务日志，契约要求的权威账面 StateTrace 未闭合 | 原 **VS-00F maintenance-trace checkpoint**；与 B04 分验，自动/作者两类变更均可 replay、失败无权威 diff |
| B06 其余五账 schema | schema 脱节：conflict/promise/emotion 在 Elixir 硬编码，JSON 只有 arc/info，`ledger_entry.status/payload` 过宽 | 原 **VS-00F CP2/CP3 schema checkpoint**；先确定真实 wire consumer，否则走收窄 ADR，不为生成而生成 |
| B07 VS-00G 余项 | 要修改/补验：CP5e 契约写 PASS 且有历史 summary，原任务未勾，状态冲突；触发 C、R8、works 假定、记忆类富化仍开放 | 原 **VS-00G**：先核 CP5e 证据/当前复跑，再按真实消费者推进；不得重复 CP5a-d |
| B08 VS-00D/B27/AU11 | 要修改/补验/部分退役：CP3 已接 AuthoringTask，旧 Envelope 退役；CP4 34/40、CP5 todo，AU11 blocked | 原 **B27 CP5 + B40** 分责：B27 做语义/调用点/G 项，B40 做 AU11/判断纪元验收重锚；不做第七次全量 retest |
| B09 I10 文学盲评 | 补验（人工）：样本已有，未归档人工盲评；AI 不得代签 | 沿 **P1/原 I10 候选**，等作者指定负责人和时机，写 `walkthroughs/<date>/`，工程 PASS 与文学结论分开 |
| B10 ADR-0022 评审 | 需评审：Proposed 但 N-NARR/PlanStep/重规划已有实现；历史“每次 observe 都 evaluate”和旧协议已被后续决策改变 | **新评审任务**：接受现行语义、另立新 ADR或标旧段 superseded；转 Accepted 才补 enforced_by/gaps，不直接改历史 |
| B11 ADR-0030/VS-00K/B39 | 需评审；Accepted 后将实现：CP0 done，CP1 只有预研，创作 run 探索/Base refs/used refs/准备判断/实模求证未闭合 | 沿 **B39**，不新建第二 agent runtime、writer 内循环或时间线 schema；SC-AU15 A0/A1/A2 分证 |
| B12 S7 非预算 awaiting surface | 未实现继续（条件触发）：预算短缺已闭环，no_progress/非预算 await 与恢复动作 schema 未闭合 | 沿 **ADR-0024 CP3 / DS03 尾项**，只有真实非预算 await 场景才实施；不与 S4 混任务 |
| B13 失败日志 turn 关联 | 要修改/补验：`agent_run.run_failed` 缺 turn_id，噪声断言的场景级兜底不能证明关联键协议 | 沿 **UA01 provider execution stream / VS10 尾项**，不新建观测平台；补 base turn/work/session 与三源串联 |
| B14 判断纪元证据重锚 | 补验/退役：11 份退役事件 manifest、VS10 过期、AU11/AU07 等不能当 current-HEAD PASS | **已登记 B40**：只处理质量资产与证据；功能修复回各 owner，不能用改断言掩盖缺陷 |
| B15 CA04 卷蓝图增量回归 | 补验：ADR-0028 明说 additive 后未复跑，旧 summary 仍在 | 原 **CA04 仅回归**：当前 HEAD 验证三条 carry 行为与 deferred gate，不新建卷功能 |
| B16 vendor cache/live | 补验（凭据/环境门控）：字段与部分 live 有证据，Anthropic/其他 vendor 未闭环 | 原 **prompt hardening + B4 条件项**；有凭据和消费者才排，缺凭据保持 blocked，不恢复双协议 |
| B17 B28/ADR-0029 证据 | 文档更新+补验残余：B28 已 done，ADR gap 落后；原生 48 项单批未跑 | 原 **B28 最新证据回链**；是否补 A3 由主审决定，不新建排版实现、不重跑换分 |
| B18 schema legacy 治理 | 要修改/部分退役：v2 `$ref` 缺失导致 `z.any()`，旧 enum 与现行 v3 不同，不能当完整 SSOT | **新小任务 SCHEMA-LEGACY-GOVERNANCE**：标 legacy/现役/消费者，隔离、显式 opaque、补本地定义或退役；依赖 B02/B06，不破坏兼容测试 |
| B19 文档/状态真源 | 要修改：contracts README、 slices README、VS-00G CP5e、ADR-0029 等落后于原任务 | 归 **本全量对账任务**统一修正，不新造产品任务；索引不替代原任务，开放项不得因文案同步被误销账 |
| B20 developer 身份引用展示 | 未实现继续（有消费者才做）：`system_identity_ref` 已进 activity summary，developer UI 显式版本/hash 未做 | 沿 **UA01 provider stream / T7 尾项**；与 B16 vendor 补验分开，作者视图不含身份原文 |

**无独立新任务组**：VS-00A、VS-00C 原 CP、VS-00E 质量主链、VS-00J 卷结构，以及 ADR-0006/0010/0011/0013/0014/0015/0016/0017/0021/0023/0027/0028 的当前核心实现均保留；只按上表或既有条件项处理。外部探索翼、adoption revive、durable 定期对账、Experience dismiss、S4 显式 clarification、卷 design_ref、writer 内 native 工具循环、时间线/state_snapshot 专用 schema 等均维持 Deferred/触发制，不因对账批量复活。

**主审特别抽验**：B02 的“补实现还是收窄”不能混同；B04/B05/B06 的事实链不能被 Q1CB、五账页面或 ADR 门禁绿外推；v2/legacy schema 的 `z.any()` 与现行 v3 有意局部校验必须分开。

#### B01 入口来源与语义边界

- 状态：**doing（作者 2026-11-13 选 A；CP0 来源方案确认，CP1 首个来源链实现及隔离迁移/专项/全量回归通过，真实页面与完整来源反例待补证，NOT PASS）**。
- 范围：保留原 B01 的完整 judgment→frame→plan 语义边界与 B26/B27 后继校验；新增明确承接 [B49 R7](slices/B49-core-semantics-and-adr-review.md#715-c02-r7-裁决记录) 的真实入口引用。R7 修复只是原 B01 的一个 checkpoint，不代替其它语义/权限/registry/ref 校验。
- 下一步：按 CP1 实施记录复核最终源码下的真实工作台/Why 来源与当前作用域、引用存在性、幂等恢复等 CP2/CP3 独立判据；保留现有来源 owner，不为字段名造空对象、不建第二 Router。
- Checkpoint：CP0 明确来源契约、七问与原语义校验剩余矩阵（来源已裁决）→ CP1 真实来源贯穿生成/存储/状态/回放并保留历史读取（首个实现已落 WIP，专项及全量通过，未签）→ CP2 原 B01 反例及引用存在性/作品会话隔离/幂等恢复（待完整核定）→ CP3 外部真实工作台触发与 Why/持久回放验证（待）。
- 边界与消费者：domain 纯绑定规则，application 入口/PlannerBoundary，必要 persistence 引用读取与兼容；web/frontend 消费已有 trace/Why。消费者是统一裁决、逐步执行与作者追溯，不新增数据事实或无用途层。
- 不变量与证明：来源类型与真实对象一致、不得跨作品/会话；Planner 不自批执行；回放不重调模型、不伪补历史。局部测试不能代签 UI，原 B01 全范围未覆盖时不标 done。
- 状态只维护在本小节；上表保留设计差距与承接说明。具体驱动与字段迁移由 CP0 冻结，未触发存量数据修复授权。

#### B01 CP0 记录（2026-10-31，partial）

**冻结目标（待 CP1 前置确认）**：按 R7=A，入口 lineage 必须是可解析的真实 frame ref 或显式 turn ref；有真实 frame 对象时用 frame，否则显式 turn，不构造 `frame_<turn_id>` 冒充 frame；旧记录按 legacy 读取，不伪造/不回填。

**真实调用链盘点：**

| 环节 | 当前事实 | 判断 |
|---|---|---|
| `DialoguePlanningService.run_spec_for_profile/4` | `origin_frame_ref = input[:origin_frame_ref] || "frame_#{turn_id}"`；持久到 AgentRun | **合成串**，run 创建时没有对应的真实 `DialogueFrame` 对象 |
| `workspace_channel` 全审读/事实盘点/修订入口 | `origin_frame_ref: "frame_#{source_turn_ref}_ledger_review"` 等后缀合成 | 同上；仅表达动作来源，不是 frame 身份 |
| `AgentRunFlows.plan_from_decision/3` | 初始 `MicroPlan.frame_ref = run.origin_frame_ref`；随后各 flow 在 decide 前覆盖为真实 step frame | 合成串只在覆盖前短暂存在；step frame 本身真实 |
| AgentRun 持久化/状态/事件 | `agent_run_records.origin_frame_ref`、`AgentRunService.state`、channel `agent_run_state`、run trace | 没有 turn/input ref 字段；合成串被当作 frame ref 暴露 |
| 真实 primary frame | `judgment_frame/4` 等在 run 启动后才生成 `frame_<hash>`；没有建立到 run.origin 的映射 | 入口只能证明 turn，不能证明 frame |
| Replay/Why | 读取 DecisionTrace/frame_ref、turn_result；不校验 origin_frame_ref 是否存在对应 frame | 当前不消费合成串做身份校验，但保留了不可验证 lineage |

**CP1 修改清单（拟）**：
1. `NovelDomain.AgentRun` 增加显式 `origin_turn_ref`（可选）；`origin_frame_ref` 只接受调用方提供的真实 frame ref，不再默认合成（无真实 frame 时为 nil）。
2. persistence `agent_run_records` 增 nullable `origin_turn_ref` 列/读取兼容；旧 `origin_frame_ref` 合成值按 legacy 读取，不回填/不伪修；migration 只加列不改旧数据。
3. application 入口（普通 user_message、全审读、事实盘点、修订、profile routing）写 `origin_turn_ref = turn_id`；若已有真实 frame ref（例如由调用方持有）才写 frame。
4. `AgentRunService.state`/channel `agent_run_state`/trace/replay 消费新字段；step `MicroPlan.frame_ref` 保持真实 step frame，不使用合成串。
5. 测试：真实 turn ref 贯穿生成→持久化→状态→回放；无真实 frame 时不得输出 frame ref；旧记录读取兼容；本地测试不代签 CP3 页面。

**未决/风险**：是否新增列需确认 migration 审批（本记录主张“只加列、不回填”）；前端/Why 是否展示 origin turn 引用需按现有 trace 消费面决定；B65 的 origin 检查与本任务无关。

**阻塞（2026-10-31）**：`agent_run_records.origin_frame_ref` 当前 `null: false`，而 run 创建时没有真实 frame；CP1 三个可行方案均涉及 schema/历史兼容，按规则需作者授权：

- **A（推荐）**：新增 nullable `origin_turn_ref`，同时把 `origin_frame_ref` 改为 nullable → SQLite 需表重建 migration；新 run 写 turn ref，旧合成值按 legacy 读取，不回填；语义最干净，迁移/回滚成本最高。
- B：保留 `origin_frame_ref` 列，增加 `origin_ref_kind`（frame|turn），turn 时值写 `turn:<id>`；无需表重建，但字段名仍有历史债，读取方需双格式解析。
- C：暂不实现，B01 保持 known-gap（lineage 仍不可验证）。

A/B 都需要作者确认是否允许 schema migration/历史兼容策略；C 则明确不关闭 R7。未裁决前不改 schema/DB，不造空 frame。

#### 2026-11-13 作者选 A：origin_turn_ref + origin_frame_ref nullable

- **决策**：作者选择 A——新增 nullable `origin_turn_ref`，同时把 `origin_frame_ref` 改为 nullable；SQLite 表重建 migration；新 run 写真实 turn ref，旧合成值按 legacy 读取、不回填。
- **实施顺序**：先冻结 migration 设计（nullable 改造 + 历史兼容读取），再改 domain/persistence/application 入口与 Replay/Why 消费；未授权前不改表。
- **边界**：不伪造 frame；无真实 frame 时 `origin_frame_ref = nil`；旧记录不回填；前端/Why 是否展示 origin turn 按现有 trace 消费面决定。
- **验收**：真实 turn ref 贯穿生成→持久化→状态→回放；无真实 frame 时不得输出 frame ref；旧记录读取兼容；本地测试不代签 CP3 页面。

#### B01 CP1 实施窗口（2026-11-27，B87 S1 独立来源依赖）

- Contract：作者已批 A、AgentRun/AgentRunRecord/AgentRunState；Invariant：父执行段 `parent_turn_ref` 与真实入口 `origin_turn_ref` 职责分离，真实入口 turn 取调用方已提供的 turn/source turn；仅为运行分配的 parent 不得冒充入口，未获真实 frame 不合成。现 `origin_frame_ref` 保留显式真实 frame 入口和旧行原值，历史未证明来源不补签；原 frame/plan/trace 关系不变。
- Boundary：Domain 结构与校验、Persistence 单表 nullable 迁移及快照恢复、Application 判断/确认入口及六个现役专业 Flow、Web 已受理作者动作入口、原 AgentRunState schema/codegen。Consumer：普通输入/真实作者动作→run 创建→同源持久/恢复/状态→真实 step MicroPlan/Frame；不新增来源实体/路由或独立状态账。Proof：真实 turn 与空 frame、无实际 turn 的生成 parent、显式 frame、真实步骤 frame、旧行/索引不变、迁移前后行值比较、跨作用域与实际入口/回放；外部驱动沿现有 run/Why/恢复场景，未通过不得签 CP1/CP3。Exploration：只调整来源身份，不新增作品材料/写权限。
- 实际 schema 核定：原生补验08 隔离 SQLite `agent_runs` 为30列（含后增 trigger）、3个显式索引及主键自动索引，无引用该表的外键；实际 SQLite adapter 的 modify/ALTER COLUMN 不支持。migration 在事务内建同形临时表（origin_frame_ref 可空并增 nullable origin_turn_ref），显式列复制、删除旧表、改名、重建原索引；既存行不回填、不改写旧值。降级若存在 NULL frame 或新真实 turn 则不应静默丢来源；采用不可逆 forward migration、隔离副本先验，实际作者库不运行。原 B01 全范围尚未签收。
- **实际实现及证据（2026-11-27）**：AgentRun/AgentRunRecord、DPS/ToolConfirmationRun、真实作者动作入口、AgentRunPersistence/State/Service 同源迁移；六个现役专业 Flow 先产生实际步骤 Frame，再将真实 turn/frame 交给 MicroPlan，不再暂填合成入口。schema/codegen 消费 origin_turn_ref，保留 parent_turn_ref 原职责与历史 frame 原值。入口没有显式 turn 时不把为运行分配的 parent 当作 origin；显式 frame 的存在性和跨作用域证明仍属 CP2。migration `20261127000001_add_agent_run_origin_turn_ref.exs` 只在补验08的独立 SQLite 备份验证：3条历史 run 的30个原字段逐值一致、3个显式索引保留、旧 origin_turn_ref 全空、外键/完整性检查通过、既有业务表行数不变；未在实际作者库执行迁移。明确选择 forward-only（旧 NOT NULL 无法无损表达新真实来源与空 frame，需以迁移前备份恢复）。证据目录 `artifacts/slice-verify/b87-r08-cp3-s1-b01-20261127/`，事前 scope 已冻结。Domain/Application/Web 专项 15+19+24=58/58；最终全量后端 3975/3975，前端 615/615，warnings-as-errors、xref cycles、arch_check、typecheck、lint、schema codegen、diff check 均通过。初次专项中的两个测试构造错误（无合法工具权限、helper 误读不存在的回执字段）已按实际合同修正并重验；不改产品迁就测试。当前 WIP 未提交、未 push；未进行新源码独立原生 UI/Why 完整验收和 task-done，B01 CP1/CP2/CP3 不代签。

#### B01 CP2 实际入口归属补验（2026-11-27，B87 §101）

- 入口构造仅声明拟受理 turn，不接受无实际 Frame owner 的显式字符串；实际受理回执绑定 run 与 turn，未证 origin 留空，独立面板任务不借 parent 冒充作者消息。新消息以原事务核 work/session 归属，重传不重新受理。确认/修订动作原事务核 source result turn、已存在 source run scope；在线交接进一步核具体 run 身份，错误整事务回滚。历史行不回填、不改写，原步骤 Frame 语义保持。没有新持久结构或迁移。
- `artifacts/slice-verify/b87-r08-cp3-s1-origin-20261127/` 事前 scope 与实际验证：69/69 首专项、116/116 扩展专项、工具准入7/7、后端第二轮全量4007/4007（integration/real_llm 排除）、compile warnings-as-errors、xref cycles、arch_check 通过。扩展测试外 run 初态预设修为真实记录不变，首轮全量6个工具准入夹具不再借旧 origin 充当步骤 Frame，保留原业务断言。已证明实际入口、拒绝错源、幂等、历史读取与状态的代码路径；完整原生/Why/回放外部签收、面板动作完整受理、全 B01 task-done 仍待原判据，CP1/2/3 不代签。当前 WIP 未提交、未 push、未改真实作者库。





### 4.3 v3 slices 与整合台账

覆盖：`tasks/slices/v3/` **20/20** + `tasks/2026-06-14-design-v2-to-v3-absorption.md` **1/1**。v3 是当前主导设计血缘，不是废弃目录；主要问题是旧状态、后续承接和证据口径未同步，不是整包重做。

| 文件 | 当前处置与真实承接 |
|---|---|
| `VS-00-implementation-plan.md` | 作为可执行计划已被 UA01/B26/B27 取代，只保留历史，不重做删建主链 |
| `VS-00-reply-only...` | 原始最小能力已落地；AU01 保体验，UA01/B26/B27 保当前协议与语义，旧 live 断言只重锚 |
| `VS-00A-creative-exploration-loop.md` | AU02 保自然探索；B26/B27 保当前业务工具与语义；不恢复旧 form_frame 口吻任务 |
| `VS-00B-dialogue-context-grounding.md` | VS-00C/CA01–04/WR 保实现；缺上下文不编造随 AU11/VS-00D 重锚，B39 接按需求证 |
| `VS-00C-creative-context-assembly.md` | 原 CP0–CP5 已完成，不新增 CP6；CA/WR 保留现有携带，B39 CP1–CP4 承接求证增量 |
| `VS-00D-ai-guided-authoring-message-contract.md` | 旧 Envelope 路线退役；B27 CP3 已落 AuthoringTask，CP5/AU11 重锚与 G 项处置待办，不恢复旧对象 |
| `VS-01-micro-plan-downgrade-confirmation.md` | GATE-ORDER/UA01/B22/B37 已承接执行与预算；`e2e-01-downgrade` 需重锚或退役，不能反推 gate 未实现 |
| `VS-02-tool-request-result-trace-loop.md` | 主链无需重建；UA01/AU07 保运行与 replay，B39 复用只读探索，旧证据按当前锚点重跑 |
| `VS-02A-tentative-creative-artifact.md` | 原能力已由 P1/AU09/Q3C/B28 扩展；durable 由 UA01 承接，禁止恢复 synthetic task_state_events |
| `VS-03-clarification-confirmation-behavior-lifecycle.md` | AU04/AU06/BEHAVIOR/B26/DS03 保当前停等；旧 surface 不恢复，8-1/9-2 仅既定触发再评估 |
| `VS-04-candidate-selection-adoption-boundary.md` | AU05/DS02/Q1CB/B28–30 已承接；revive/un-archive 仍是作者需求触发的条件项 |
| `VS-05-ui-available-action-roundtrip.md` | AU04/AU06/AU10/DS01/DS02/E2E 保 action 安全；FU-3 只有出现真实绕过 guard 消费者才升级 |
| `VS-06-trace-summary-replay-explanation.md` | AU07/UA01 保现有 replay；B39 CP3 新增 observation replay，不重建 ReplayService |
| `VS-07-frontend-workbench-ui-consumer.md` | 作为最小 UI 指南已被当前 WorkspaceChat/AU/SU/UA/P1 取代，不重造样板组件 |
| `VS-08-end-to-end-integration-tests.md` | 原固定 LM Studio CI 方案被 E2E/SI/Tauri/P1 取代；只保留验收维护，不另建集成层 |
| `VS-09-work-management.md` | SU02/AU03/AU08/AU09/AU12 已承接，高级异常与大列表仍按 SU02 P2，不重开原 slice |
| `VS-10-observability-spine.md` | 核心已存在；D11 只需判断纪元证据重锚，远程聚合/PII/OpenTelemetry 仍是非目标 |
| `VS-11-desktop-stage-process-ownership.md` | stage ownership 保留；生产 sidecar 归 SU04，签名公证/跨架构/tag 由外部条件触发 |
| `2026-06-14-design-v2-to-v3-absorption.md` | 整合本身完成；尾部 adoption repository 遗留已由 Q1CB/DS02 承接， revive 仍按条件 deferred |

**v3 需要行动的承接项**：

1. **B39 保留为唯一求证实现主线**：不新建 VS-00C CP6、时间线专用 slice 或 writer 内第二 agent loop；前置是 ADR-0030/VS-00K/AU-15 评审与既有 AgentRun/ExplorationService，不依赖 VS-09/10/11。
2. **判断纪元验收重锚（候选新任务 B40）**：承接 B27 CP5、VS00D-G 的 AU11 两条 blocked、B13B D7/D11 与 AU07 ToolTrace 证据漂移。只重写/退役旧断言、重跑当前链并修台账，不复活 envelope/form_frame，不重写产品功能；B27 的 34/40 known-gap 单列，不做第七次全量 retest。
3. **纯文档状态修正（不占产品队列）**：修 DAG/v3 README/absorption/slices 索引的历史状态与承接链接；当前实现/验收状态仍以原任务和 quality 证据为准。

**DAG 已核实的失效点**：主图缺 VS-00C/09/10/11；VS-00D→VS-00C 的投影关系未表达；VS-05→VS-06 缺边；VS-09/10/11 不应被伪串成业务尾部；VS-00D“implementation plan not authorized”和 VS-07 运行 blocker 已失效；多个子文件 batch 编号与 DAG 漂移，应只保留 DAG 链接。B39 的真实前置是 ADR-0030 与既有运行能力，不是“全部旧 VS 完成”。

**主审已抽验**：B27 CP5 仍 todo（`B27:117-128`）；AU11 blocked 的触发已经是 B27/G7 落地（`quality/acceptance/known-gaps.md:11-12`）；AU07 文件仍写独立 ToolTrace 未闭（`AU07-file-level-closure.md:49,57`），而当前 `TraceWriter/ReplayService` 已有对应实现，场景仍要求旧 `planner.form_frame/form_micro_plan`（`au07-tooltrace-registry-redacted-io.yml:67`）。这些证据支持“验收重锚+状态修正”，不支持重新实现产品。

### 4.4 AU / B 轨任务

覆盖：根目录 AU 67 + B/BEHAVIOR 23，合计 **90/90**。最新完成状态必须保留，B28/B29/B30/B31/B33–B37/P1 不因旧顶部备注或中间态重开。

| 对账 ID | 分类与剩余后果 | 承接与依赖 |
|---|---|---|
| D01 B39 与预注册 | 未实现继续：ADR-0030 已于 2026-10-29 Accepted（本条其余缺口仍有效，历史记录不重写）；CP1 已有只读预研。当前预注册漏 AU-15 A0，A1 时间例与首选人物承诺/关系锚点不一致 | 沿 **B39**：先主审并校准预注册，Accepted 后从既有 CP1a/b/c 切口实施；不重做 CP0/readiness，不另立架构 |
| D02 B27 known-gap | 未实现继续：CP4 measured FAIL、CP5 todo；B31 done 不自动关闭 M01/M02/M08/M16/M18 | 沿 **B27 CP5/定向硬化**：定向案例、争议复核和第二方人工记录；不全量 retest 换分，未改判前保持 known-gap |
| D03 AU09 创作方向长期召回 | 未实现继续：跨会话/压缩后仍缺结构化消费者；类型与多方向语义待拍板 | 沿 **AU09-work-direction-memory-recall**：先定 CREATIVE_DIRECTION vs CONSTRAINT，再做采纳写入、recall/why、废弃和真实场景；不改成 run Observation 或仅加固定携带 |
| D04 B29 no-op 与同名歧义 | 要修改/补验（先裁决）：主业务 done；实模 T2 出现 old==new no-op 候选，且“跨轮已唯一消歧”与“同名必澄清”冲突 | **待作者裁决后考虑新后续任务**：区分 no-op 守卫与上下文感知歧义，不能一律追问，也不能接受无意义候选；B29 done 不重开，T2 不冒充 PASS |
| D05 高风险 confirmation 语义 | 要修改/补验（先裁决）：旧高风险 rewrite→needs_confirmation producer 已变化，AU04/AU10 旧证据不能直接代表当前产品 | **先裁决恢复高风险工具确认，还是以 AgentRun awaiting/ask_author 为新契约**；再在原 AU04/AU10 场景重锚，不新建重复任务，不用 adoption seed 掩盖语义变化 |
| D06 durable clarification / BehaviorBinding ledger | 要修改/部分可能退役：B26 ask_author 与旧 durable clarification 不是同载体，独立 ledger 也可能与 TurnResult/receipt/DecisionTrace 重复 | **先裁决统一还是 supersede**；若保留则复用 B26/B31/BEHAVIOR 绑定并证明真实 producer，ledger 由 AU07 真实查询消费者拉动，不先建表 |
| D07 AU11 旧 envelope 路线 | 退役旧实现+修改场景：旧 envelope 无 producer，底层质量诊断/缺上下文目标已由 B27 承接 | 旧 `AU11-guidance-mode-schema-freeze`、`AU11-prose-writing-envelope-projection` 不排队；两场景归 **B40** 重锚，原任务只更新承接，不复活旧对象 |
| D08 AU11 口吻与真实语义 | 要修改：旧 Planner.form_frame 已不存在，但机械诊断腔和 truthfulness 问题仍真实 | 改写原 backlog：以 **B27 AuthoringSemantics + B34 真实语料**做 baseline/treatment；不新建 persona 旁路，不逐条恢复旧 Planner driver |
| D09 持久 adoption inbox + pending view | 未实现继续：transcript/runtime pending 不等于跨会话 workbox；AU05/AU09 若分开建会重复 | **新建一个统一任务**：上游持久 inbox + 下游 pending view 同一契约；依赖 pending/receipt 与 B31 恢复，真实重开/新会话可处理、accept/discard 后消失、作品隔离 |
| D10 canon/revision 自动冲突与 freshness | 将实现：当前安全门依赖候选预声明冲突，不能证明系统从持久事实发现冲突/过期 | **先 contract 后新后续任务**：复用 B28/B29/B36 base version/fingerprint/stale，逐对象接持久基线，不造泛化 canon store；自动识别→fail_with_recovery/覆盖确认、stale 零写入 |
| D11 AU07 replay/developer/multi-type | 未实现继续：基础 scoped/partial/no-provider/State/Behavior 已完成，但 developer 权限、ToolTrace、multi-type、reason catalog、MemoryTrace 聚合仍开放 | 沿 **AU07 file-level follow-up** 一条工作线，先冻 developer 权限/字段与消费者；独立 ToolTrace/MemoryTrace 实体只在确有查询需求时做，确认终态 replay 也归此 |
| D12 AU03/AU11 空上下文与失败矩阵 | 补验：empty/no-facts、work-only、fetcher failure 尚未系统证明不编造与恢复 | 沿 **AU03/AU11 robustness follow-up**：先按 B27 重锚，B39 Accepted 后再核 Preparation Decision，不新建第二上下文架构 |
| D13 AU08 projection refresh/status/failure | 补验：旧账写无 producer，但 B28/ReadingMode 已有 FRESH/STALE/REBUILDING/FAILED 与 refetch/retry；不需要第二套 projection job | 沿 **AU08 follow-up / AU10 recovery**：只补当前实现的 FAILED/retry/no-write/离线证据；按现契约确认失败时旧内容保留 |
| D14 AU10 FAILED task_state 与 action/card 矩阵 | 补验：成功 task_state 已有，FAILED 真实页面、action_result 全状态与 unknown card fallback 未系统验收 | 沿 **AU10 原 follow-up**：确定性 FAILED export/task driver + action/card 矩阵；保留 Option A，不重开不稳定双击专属验收 |
| D15 AU09 角色演化记忆召回 | 补验+后续分解：能写 evolution memory 不等于后续创作实际召回；广义 CP2 不能无限打包关系/时间线/其他 tab | 沿 **memory-taxonomy CP2 窄范围召回补验**：采纳演化→新会话/后续创作 recall+why→主档案身份 SSOT→superseded 不召回；关系对象/时间线另评，不重做 B29/AU12 |
| D16 AU12 accepted world_setting 物化 | 未实现继续：pending correction 已完成，采纳后 works 字段/后续 prompt 是否同源未闭环；不同类型不能一律覆盖 works | 沿 **AU12 原 CP2/P2 contract**：先定哪些 artifact 物化 works、哪些只留 governed memory/档案，再做采纳事务与同源投影，未采纳不变 |
| D17 I10 文学盲评 | 补验（人工）：canonical-3e 与原生 scoped 是材料，不是文学收益证明 | 沿 **P1/既有对账任务**，等负责人和时机；人工报告与工程证据分开，不自动评分代签 |
| D18 stage 历史数据修复 | 将实现（仅授权后）：ch1/ch17、历史矛盾 memory、重复章/误建蓝图行仍是只读清单，产品修复不自动修数据 | **只有作者单独授权才新建数据修复任务**：备份+sha、逐对象 diff、明确 replace/merge/保留、可回滚；不得按 title 静默合并或删除证据批次 |

**条件触发，不进入当前实现队列**：

- B22 自适应 p99/语义 stall/run 级预算、B11D 多场正文/只替换规划场/逐场评审、B36 多段局部替换、B31 重传版本潜在问题，均先抽验真实消费者或新需求，不重开原任务。
- B38 只有真实产品链复现或作者请求才启动；AU05B revive、UA01-CP6 外部探索、VS-00F durable 对账、Experience dismiss、R2 design_ref、完整新卷流等维持既定触发。
- E28–E30、卷蓝图手编、人工合并编辑器、旧 workspace_id 迁移、长 turn 实时并发读取、AU09 排序分页/locked overwrite/独立 Channel 管理等，先证明真实消费者，不为了“更完整”排队。
- I10 人工盲评、签名公证/跨架构/tag CI、live vendor 等外部条件项只能 blocked/待触发，不用 stub 或本机证据代签。

**仅状态清理，不生成新任务**：B33/B34/B35/B36/B11A 等文件后文已有完成记录但顶部夹带历史中间态；tasks/slices/README 的 DS01 todo、UA01 dynamic budget registered 与原任务 done 冲突；这些只修正导航，不重跑实现。

**主审裁决优先于任务创建**：D04 同名歧义/no-op、D05 高风险 confirmation、D06 durable clarification/ledger 不能由 AI 擅自选架构；D09/D10 是少数确实没有统一承接、可独立立项的能力。

### 4.5 其余任务

覆盖：指定 slices 79/79 + tasks 顶层 1/1，合计 **80/80**。`tasks/slices/README.md` 只用于去重，不以摘要代替原任务。

| 对账 ID | 分类与承接 |
|---|---|
| E01 E2E 聚合假绿 | **B41 优先修复**：aggregate 对必需 blocked 场景失败/blocked，重算 E4；不得接受旧 artifact 冒充当前证据。E4 re-anchor/退役归 B40 |
| E02 Gate 幂等、behavior/slot 与 blocked | **B43**：同 key 异 payload 拒绝、open behavior 统一进门、真实 blocked 页面/replay；B02 同键异 payload 另测 `edited_content` |
| E03 相邻 persistence 矩阵 | **B44**：ChapterSummaryRepo + ReconciliationReportRepo 移除 update_all 绕过，逐行矩阵校验；不扩成所有 persistence 改造 |
| E04 DS03 `agent_run_state` schema | 沿 **DS01/DS03 尾项**：additive schema/codegen/safeParse，覆盖 live/dead/unknown 与恢复，不改状态机 |
| E05 UA prompt T3–T9 | 沿 **UA01-agentic-loop-prompt-hardening**：app 保留完成前缀、D2 finding 结构保真、PlanStep.description N-NARR、`success_criteria` 无消费者则退役，不新造评判机 |
| E06 P1 word-count B/C | 沿 **P1-word-count-audit**：确定性重复段/章、缺章率和 word-count.json；不能用 runner 统计代替 ReadingMode |
| E07 CA01 works 写入与假定 | 沿 **CA01 + VS-00G + Q1c**：先统一 premise/theme/main_goal 的候选、暂定/确认、supersede/revision，再写 repo；不能只加字段白名单 |
| E08 AU09 创作方向 | 沿 **AU09-work-direction-memory-recall**：先写入映射与类型，再 recall/why；B39 可消费证据但不能代替物化 |
| E09 B3 toolbox 遥测 | 沿 **B3 observability**：补 turn_id/run_id 与 LogEmit 关联，不改 verifier 规避；与 B39 证据词表一致 |
| E10 VS-00F StateTrace/R2 | 沿 **VS-00F**：摘要/账本权威变化可 replay；R2 新主线无 design_ref 的 finding 要有真实结构化来源，rail 完成不能掩盖 |
| E11 AU08/P1 projection | 沿 **AU08 follow-up**：B28 已有 FRESH/STALE/REBUILDING/FAILED 与 refetch/retry，只补失败/重试/no-write/离线证据，不新建 projection job |
| E12 P1 里程碑口径 | 不新建 P1-100K 任务：旧 100K 与 canonical 12,894 字分属不同证据，不能把 canonical 当里程碑或 I10；P2 归 **B53**，先 P1 B/C 和作品级阈值 |
| E13 OpenAI 订阅 | 沿 **SU01**：真实 OAuth/专用传输才可实现；若近期不做，应隐藏/退役“订阅”可选项，不能让展示大于能力 |
| E14 VS00D B10/B5 可解释性 | 沿 **B27/VS-00C**：roster/摘要窗/ledger cap 的来源化省略与 trace；47 机械步状态行是结构词，不冒充模型叙事 |
| E15 Q1c native | 沿 **Q1C + native driver**：Q1c-specific world_setting 的原生修订/覆盖/刷新/追问；B28 原生正文证据不能替代，先分辨 harness 漂移与产品回归 |
| E16 live vendor / DeepSeek / 平台 | 沿 **SU01 + SI + UA + Strata**：真实账号/平台后跑双变体、ProviderExecution、nightly、Windows/Linux secret、Strata Bearer；缺凭据 exit 65 不装 PASS |
| E17 SU04 签名/公证/release | 沿 **SU04**：Apple 证书和 release runner 分两步；本机 ad-hoc .app 不等于下载零提示或 tag 多平台通过 |
| E18 D6 purpose 路由 UI | 沿 **D6**：真实 LM Studio 双模型验证 select→保存→重启→writer 实际模型；填表/跨供应商不承诺 |
| E19 D1/D5/D7 模型效果 | 沿下一次经批准的实模/狗粮：D1 空 roster 取名、D5 真退化降批、D7 M10 无 continuation→overwrite 误判，不另起长跑 |
| E20 创作效果观察 | 沿真实复验：CA01/02、伴生不凑数、WR01/02 使命牵引、Codex 观感；机制 PASS 不代签，不新造固定 packet/评分器 |
| E21 I10 文学盲评 | 沿 **I10 原条件项**：作者指定负责人/样本/时机，人工记录与工程/实模结论分开 |
| E22 B27 known-gap | 沿 **B27/B31/硬化周期**：M01r2/M02/M08r2/M16r1/M18r1 scoped 与第二方复核；不得用其他 PASS 抵消或全量 retest |
| E23 VS00I/B22/B24 后置 | 沿 **UA prompt hardening/B22/B24**：凭据或真实长章/存活问题触发；cache/TTFT 未知不等于 0，长章续读/批量预算不擅自放宽 |
| E24 CA02 风格对象与四门 | 风格对象归 **B55**；worldrule/timeline/foreshadowing/serialization 四门归 **B56**，先真实消费者和读模型，不堆固定 packet |
| E25 CA03/CA04 固定 packet 余项 | **退役原实现方式、保留问题**：统一交 B39 CP2/CP3 的通用探索/观察/证据回流，不另做一套求证，不误写“问题不存在” |
| E26 VS-00G 触发 C | 沿 **VS-00G + B39 CP2**：同缺失只提一次可关闭，关闭后不追问、不自动起 run、不写 canon；不另造关键词触发器 |
| E27 Q1CB revive | 继续 deferred：只有作者真实需要才开 AU05b；矩阵可回 TENTATIVE 不等于已有生产入口，不先造 UI |
| E28 VS-00F durable/dismiss | 继续条件触发：超 bounded/跨重启才复用 LongRunTask；Experience Engine 有批准与真实消费者才收编，不提前建引擎/调度 |
| E29 E2E/developer/身份 UI | 沿 **AU07 replay owner + developer UI owner**：多类型 replay/scoped/no-provider/脱敏；system_identity_ref 只显示 version/hash/ref，不显示原文 |
| E30 UA CP6 外部探索 | 沿 **UA01-CP6**：真实研究需求+作者出站授权/来源策略；外部资料带来源和 tentative，内部求证完成不等于互联网研究能力 |
| E31 SU02 P2 | 沿 **SU02/AU10 recovery**：后端不可用/损坏数据/恢复归档/大列表/并发冲突/OS preference 按真实价值拆 CP，不推翻 13/13 核心 |
| E32 ChapterSummary 静态债 | 沿 **DS02/Q1B 既有 deferred**：只在下次修改解析器时顺带抽取映射并复跑，不单独泛泛重构；多处登记不变成独立产品任务 |

**状态冲突需同步而不是生成新任务**：VS-00G 原 doing/CP5e 与 AU14 4/4 和 R8 实现证据冲突；UA bounded 顶部 active/T5 blocked 与末尾通过冲突；slices README 的 DS01/Q1B/UA judgment-driven/CA03 等与原任务不一致；Q1c 的 browser 边界不能被 B28 原生证据覆盖；DeepSeek 单变体证据不能关闭 SI T5/UA ProviderExecution/live 矩阵；OpenAI 订阅的 UI 可选项大于实际 OAuth 能力。以上只修正真源与承接，不重跑全部实现。

**完成/被承接组**：D3/D4/DS01/NEM04/Q1B/Q3B/Q3C/Q3D/R10R11、SI-001–004、SU01 最小 checkpoint、UA01 多数声明范围、WORKBENCH-CURRENT-VOLUME、WR01b/c、CA03/CA04 G1–G3、Q1CB 主矩阵、VS-00G CP5a-d 与 AU14 A1/A2/A3/B1 的现有证据、VS-00F rail 等，不因新原则或旧备注重做。`SU01-strata-local-models` 已 Superseded，`UA01-judgment-structured-call-reliability` 的旧两段式不恢复。

### 4.6 验收、UI 与质量证据

覆盖：**333/333**（acceptance 24、design quality 3、engineering 9、UI 29 条目、quality 运行 258、coding-standards 9、AGENTS 1、必要证据 289 份 summary 与 walkthrough 索引）。214 个场景全部纳入，49 个场景家族；3 个 YAML 损坏文件也已人工覆盖。未读大日志，不把历史 PASS 当本批复跑。

#### A. 证据现状的关键事实

- 场景注册：212；未注册：`b27-natural-author-intent`、`b34-author-intent-corpus-fixtures`。默认 active 200 + 显式 active 7 + blocked 5；nightly 210、pr-smoke 2；release/release-real-llm 均为 0。
- YAML 损坏但已人工覆盖 3 个：`agentic-loop-budget-deviation-replan`、`au13-review-adjudication-roundtrip`、`b27-prompt-lifecycle-consistency`。
- 61 份 summary 是 `surface=browser / driver=headless-chromium`，只有 9 份明确 native system/CGEvent 类 driver；不能用 `tauri_window_launched=true` 或 summary 存在推断 macOS 原生交互。
- AU-15 场景文件为 0；B39 未注册、未运行，不能拿历史探索场景或 stub 代替。
- 至少 22 个 verifier 仍引用旧 `planner.form_*`，其中 19 个仍 active；5 个 active 场景无 summary。先动态抽 2–3 个 run，再决定 re-anchor/blocked，不机械批量改状态。

#### B. P0/P1 验收基建与真实证据分层

| 对账 ID | 分类与承接 |
|---|---|
| F01 三个 YAML 与解析器 | **B41 CP0/CP1**：先修 3 个文件，再以受控 YAML 解析替代正则，增加非法 YAML、重复 ID、未注册和缺键硬失败；不能靠历史业务 PASS 消除 manifest 无效 |
| F02 tier 与 blocked 行为 | **B41 CP2**：`ids-by-tier` active-only；blocked=skipped+reason，fail=真实失败，evidence_missing=缺证据，not_run=未执行；blocked 不因跳过而变整批 PASS |
| F03 E2E 假绿 | **B41 CP3**：aggregate 增加 blocked/freshness/来源判断，E4 blocked 不得写已验收；当前/历史/局部/缺失证据分开 |
| F04 verdict 与 evidence schema | **B41 CP4**：schema 增加 status/reason/artifact links/surface/driver/provider/model/attempts/timeouts/git_head/mechanism/model_behavior，并让 runner 真正消费；缺字段不能默认 PASS |
| F05 实模 tier | **B42 CP0/CP1**：`release-real-llm` 建立独立结果层，实模与 deterministic 不混 verdict；自然输入、参数、禁答集、独立重复、保留措辞、失败分母和凭据 blocked 先冻结 |
| F06 求证证据字段 | **B42 CP2**：补 `base_refs`、请求观察、observation refs/outcome/source_revision/coverage、observation_to_provider_call、used/unbound/unknown、preparation_outcome、stale_on_restore、replay_provider_called；集合与请求顺序可判 |
| F07 原生证据发现 | **B42 CP3**：run/final/failure/scoped/termination/native-transport/AX/DB snapshot 统一 run manifest，记录生产指纹、driver 与 scoped 范围；final/failure 并存不得只看 final 写 PASS |
| F08 known-gaps 分类 | **B41 CP5 + B40**：增加 retired/driver_stale/evidence_missing/implementation_missing，避免全用 blocked；先修确定项，其余动态复核，不把“无 summary”直接写成实现缺失 |

#### C. 场景重锚、退役与证据恢复

| 对账 ID | 分类与承接 |
|---|---|
| F09 AU11 两场景 | **B40 CP1 + B27 CP5**：退役旧 envelope 断言，按 AuthoringTask/普通回复来源/覆盖/缺失处理重锚；同步删除 AU03/AU07/蓝图中以 blocked 证据回填 PASS 的写法 |
| F10 ProviderProgress | **B40/验收维护**：退役 `provider_progress_v1` 旧 manifest/driver，保留 unified/error-author-safe 场景；修正 blocked_reason 中不存在的场景引用名 |
| F11 E4/au07-gate/multi-step | **B40 + B41**：合并退役不可达旧场景，把 why 断言挂当前 gate/agent-step-regate；E2E 聚合重算，不能恢复多步伪生产者 |
| F12 5 个 active 无 summary | 先恢复/重跑证据并记 evidence_missing，不先开产品实现；区分后续失败覆盖/清理与实现退化，取得当前外部 UI summary 再恢复结论 |
| F13 19 个 active 旧事件场景 | **B40**：先动态抽 `au07-trace-why-entry`、`p1-chapter-draft-generation`、`e2e-01-readonly-tool-trace`，再逐个 re-anchor；不能只改 known-gaps 文本或把旧 event 名简单替换当成语义等价 |
| F14 legacy au10-micro-plan | **B40/验收维护**：退役 pr-smoke，选当前可运行最小真实路径替换；不恢复 MicroPlan，不把旧 Tauri summary 当 browser PASS |
| F15 重复 bounded roster 场景 | **B40/验收维护**：合并为一个场景+两类断言或 evidence alias，保留 roster Observation→character design 独立断言，避免 nightly 双重运行 |

#### D. 原有消费者与后续工作

| 对账 ID | 分类与承接 |
|---|---|
| F16 AU03 空上下文/失败矩阵 | 沿 **AU03/AU11 robustness**：empty/no-facts、只有 Work 无“刚才讨论”、fetcher 失败作者可见且恢复；旧 AU11 blocked 不能补签，B39 后再核 Preparation Decision |
| F17 AU08 Reading/Projection | 沿 **AU08**：先把 B28 R4 与现有 manifest 对齐，再补 FRESH/FAILED/整组失败/旧内容保留/恢复/no-write；REBUILDING 未覆盖不得称四态全验收，不新建 projection job |
| F18 AU07 replay/developer | 沿 **AU07**：developer 权限/字段差、多类型 replay；B39 CP3 才增加 Observation/version/stale/replay no-provider；先重锚现有 ToolTrace，不混淆旧 prompt 与当前观察 |
| F19 AU13 D1 体量负债 | 沿 **VS-00G/AU13**：单独完成 finding→作者补体量→规划 prompt→后续不再终局章；保留 D2/D3 合并场景，计数改为可复核场景+D1 未闭环，不写“5/5 全完成” |
| F20 AU14 后续触发与对象类型 | 沿 **VS-00G**：A1/A2/A3/B1 已证不否定；触发 C、works 级假定、记忆类富化单列，不能写整个 AU-14 完成；实模盘点质量另评 |
| F21 四个质量门 | **B56**：worldrule/timeline/foreshadowing/serialization 按阶段拆 slice；其余语义 evaluator 的文学收益归 I10，不用脚本分数或 stub finding 代签 |
| F22 作者批准策略 | **B58**：先对账 author_action/adoption/receipt/StateTrace/DecisionTrace 是否满足批准语义，再决定是否需新 approval_record；死亡/结局/高预算等风险矩阵和不可 bypass 验收，不直接建表 |
| F23 SU01 live/OAuth/平台 | 沿 **SU01**：真实账号成功/失败/权限矩阵、OAuth 真流程、Windows/Linux 原生 secret 页面；不可用必须 blocked，不能用 harnessed HTTP 代签 |
| F24 SU02 P2 边缘矩阵 | 沿 **SU02/AU10 recovery**：后端不可用、损坏数据、恢复/归档、大列表/并发冲突按真实价值，不重复切换主链 |
| F25 B27 fixtures/arms/未注册草案 | 沿 **B27 下一硬化周期**：M14/B28/B30 已实现的“缺口”需重冻，不能继续当 capability_gap；arms retired 元数据与 integrated/pending 口径由主审确认，不手改 hash；不立即全量 retest |
| F26 b27-natural/b34 未注册草案 | **文档治理**：b27-natural 只保留独特页面表达增量，否则退役；b34 是 deterministic fixture，留 fixture/test 索引，不注册 nightly |
| F27 UI clarification 边界 | 归 **B39 CP2**：最小 Base→通用求证→仍不可决才 clarification；非要素表单场景保留原边界，不能把缺专用 packet 等同缺作者输入 |
| F28 UI freeze/traceability | 归 **本全量对账任务**：`.pen` 仍是初版原型，freeze-review 不是最终冻结；同步 ADR/status/导出清单和后续 AgentRun/质量场景，不用 PNG 代替运行时验收 |
| F29 AGENTS I1 与 Mock 口径 | 小范围文档同步：I1 补“Provider 响应或合法作者消息字节”；Mock 注明仅作局部测试，不能代签真实模型语义/自主求证，不改变求证主原则 |

**验收基建优先于新增场景**：先让非法 manifest、blocked、缺证据和假绿无法被写成 PASS，再做场景重锚和实模分层。B39 的实现/验收仍以 ADR-0030 评审为前置，不因基础设施完成而提前写成已落地。

### 4.7 覆盖汇总

| 分组 | 覆盖 |
|---|---:|
| 主链、领域、技术设计 | 70/70 |
| 契约、ADR、schema | 93/93 |
| v3 slices + 整合台账 | 20/20 + 1/1 |
| AU / B 轨任务 | 90/90 |
| 其余任务 | 80/80 |
| 验收、UI、质量与必要证据 | 333/333 |

各组均报告未覆盖 0；交叉索引、场景和证据条目存在重叠，以上数字不用于计算独立功能数或任务数。主审已抽验高影响项，包括 E2E 假绿、Gate 幂等、两个相邻 repo 的 `update_all`、ReadingMode 当前四态、AU11/AU07 旧断言和 B39 预注册不一致。

## 5. 跨组去重与依赖

### 5.1 统一承接，避免重复任务

- **求证唯一实现主线是 B39**：v3 VS-00C、CA03/CA04 固定 packet 余项、VS-00G 记忆类注入、时间线和未来读模型都不得另起第二套求证架构。CA03/CA04 的旧固定注入方案退役的是实现方式，不是问题本身。
- **验收重锚统一由 B40**：AU11、AU07、B13B D7/D11、E4/au07-gate、ProviderProgress、重复 roster、legacy au10 等共享同一“当前生产链重锚或退役”工作，不重复修产品。B41/B42 提供 verdict 和实模证据地基。
- **B27 保持全调用点语义主线**：G1–G7、guidance/schema、AU11 口吻、M01/M02/M08/M16/M18 和第二方复核都在原任务，不以 B31/B28/B29/B30 的完成代签，也不做第七次全量 retest。
- **VS-00F/VS-00G 各保原任务**：账本 StateTrace、R2、其余 schema、durable/dismiss、触发 C、works 假定与记忆富化不重复建项目；只淘汰旧固定 packet 方案并转 B39。
- **AU07 统一深层 replay**：developer/multi-type/ToolTrace/MemoryTrace/reason catalog/confirm terminal 都沿同一工作线，B39 CP3 只增加 Observation 特化，不复制 ReplayService。
- **AU08/AU10 统一 projection 与 recovery**：B28/ReadingMode 已有四态与 refetch/retry，不新建 projection job；只补失败、重试、no-write、离线和 R4 范围外证据。
- **B 轨新能力只补真正空缺**：持久 inbox 统一 AU05/AU09，canon freshness 复用 B28/B29/B36，Gate residual 复用 GATE-ORDER，摘要/审读 persistence 复用 Q1CB 的矩阵。原任务 done 不重开。

### 5.2 依赖顺序

1. **B41 质量证据地基**：先阻止非法 YAML、blocked 混入、缺证据和 E2E 假绿被写成 PASS。
2. **B42 实模与求证证据分层**：在 B41 的 verdict 上区分机制/模型行为/native/browser，补齐 AU-15 的观察与 used refs 证据。
3. **B40 判断纪元验收重锚**：按当前生产链重跑或退役旧场景，同步 known-gaps 和文档，不再以旧 summary 代当前证据。
4. **B39 求证式创作**：先评审 ADR-0030/VS-00K/AU-15；Accepted 后 CP1，复用 B41/B42 的证据，不先做时间线。
5. **B49 主链语义与 ADR 评审**：可与 B41/B42 并行评审，约束 B43 Gate、B45 schema、B06 五账和其他字段/动作退役，不预先授权实现。
6. **B43/B44/B05/B06 安全与事实边界**：Gate 幂等/behavior/blocked、摘要与审读矩阵、账本 StateTrace 和 schema 按真实消费者推进，可并行于 B39。
7. **B46/B47 作者工作箱与事实新鲜度**：持久 inbox、canon freshness 分别形成统一能力，不与 B39 混合。
8. **既有任务续作**：B27、VS-00F/G、AU07、AU09 work-direction、AU03/AU10 recovery、UA01 prompt/provider、CA04、Q1c、DS03 等按各自余项和触发条件。
9. **B50/B51 技术决策**：先由作者裁决 Multi-Agent、PaperTrail 与技术栈旧锁定，再决定 B52 批量、B53 P2 及是否还有独立子 Agent 消费者。
10. **B54/B55/B56/B57/B58 后续领域与安全**：时间/状态读模型看 B39 CP4；风格对象看真实编辑消费者；四门按阶段拆；注入先补验；批准策略先对账再决定是否需新实体。

### 5.3 必须作者裁决，不能由对账直接选择

| 事项 | 可选方向与当前处理 |
|---|---|
| B29 no-op 与同名歧义 | B48 已登记 blocked：拒绝 no-op、显式幂等回执或仅收紧歧义；不得一律同名追问，也不得把 T2 写成 PASS |
| 高风险工具 confirmation | 恢复为可行动 TurnResult，或以 AgentRun awaiting/ask_author 为当前契约；裁决后才 re-anchor AU04/AU10，不能用 adoption seed 掩盖 |
| durable clarification / BehaviorBinding ledger | 统一 B26 ask_author 与旧行为，或 supersede 旧方案；ledger 须由 AU07 真实查询消费者拉动，不先建表 |
| Multi-Agent day-1 约束 | B50 保留/延期/supersede 由作者决定；不新建 runtime，tech08“全部通过”不得当验收事实 |
| PaperTrail | B51 保留、替换或 supersede 由只读 versions 与现有 revision/trace 证据和 ADR 决定，不直接删表 |
| 主链 Accepted 文本与实现偏差 | B49 先评审保留/收窄/退役，再改 schema/代码；不能把“文档化偏差”当所有问题的答案 |
| I10 文学盲评 | 等作者指定负责人、样本、时机和 rubric；AI 不用自动评分代签 |
| stage 历史数据修复 | 只有作者单独授权才新建数据修复任务；备份、diff、回滚和保留策略先行 |

### 5.4 不进入当前实现队列的条件项

外部探索、adoption revive、durable 定期对账、Experience dismiss、S4 显式 clarification、卷 design_ref、E28–E30、卷编辑/重排、B11D 多场正文、B36 多段替换、LongRunner 批量（B52）、P2 500K（B53）、时间/状态读模型（B54）、风格对象（B55）、四门（B56）、live vendor/OAuth、签名公证/跨平台、I10 人工盲评、stage 数据修复，均按既定触发条件执行，不因全量对账批量复活。

## 6. 最终任务登记清单

### 6.1 新登记任务文件（已创建）

| 任务 | 状态 | 主要承接与依赖 |
|---|---|---|
| [B40](slices/B40-judgment-era-acceptance-reanchor.md) | todo | 判断纪元验收重锚；依赖 B27 CP3 与 B41 verdict，不依赖 ADR-0030 |
| [B41](slices/B41-quality-evidence-foundation.md) | todo，队首候选 | 先修 YAML/parser、blocked 分层、E2E 假绿和 verdict 契约，再支撑 B40/B42/B39 |
| [B42](slices/B42-model-behavior-evidence-tier.md) | todo | 依赖 B41；实模/机制/native/browser 分层、求证证据字段与原生 run 索引 |
| [B43](slices/B43-gate-order-residual.md) | todo | Gate 幂等、behavior/slot、真实 blocked 页面；与 B49 语义裁决联动 |
| [B44](slices/B44-persistence-transition-boundary.md) | todo | 两个相邻 repo 的矩阵强制；ADR-0019，合法 supersede 不回归 |
| [B45](slices/B45-schema-legacy-governance.md) | todo | legacy/现役/真实消费者治理；依赖 B49 与五账 schema 决策，不增加业务字段 |
| [B46](slices/B46-persistent-adoption-inbox.md) | todo | AU05/AU09 统一持久 inbox 与待处理视图，依赖现有 pending/receipt 和 B31 恢复语义 |
| [B47](slices/B47-canon-freshness-and-conflict-detection.md) | todo | 持久冲突/stale 自动发现与重新 gate；复用 B28/B29/B36 的版本/fingerprint，不建泛化 canon store |
| [B48](slices/B48-character-revision-noop-and-ambiguity.md) | blocked，待作者裁决 | B29 no-op 与上下文感知同名歧义；裁决前不改代码、T2 不算 PASS |
| [B49](slices/B49-core-semantics-and-adr-review.md) | todo，评审先行 | 主链语义收窄与 ADR-0022 现行评审；约束 B43/B45/B06 等后续，不直接改生产 |
| [B50](slices/B50-multi-agent-current-boundary.md) | blocked，待作者裁决 | Multi-Agent 保留/延期/supersede；不新建 runtime，不重复 UA01/B39 |
| [B51](slices/B51-tech-stack-current-rebase.md) | todo | 依赖与 canonical 引用重定、PaperTrail 生产真相；依赖 B50/B49，非倒装依赖 |
| [B52](slices/B52-longrun-batch-draft.md) | deferred，作者重新开放批量需求才启动 | 多单元后台、逐章 tentative、跨重启不重复；B39/UA01 durable 不顶替 |
| [B53](slices/B53-p2-500k-milestone.md) | deferred，P1 B/C 与作者预算后 | ≥500K、每章≥2000、分卷、连续性/恢复/导出；作品级阈值，非脚本堆字 |
| [B54](slices/B54-continuity-time-and-state.md) | deferred，B39 CP4 后评估 | 时间/时点读模型建立、映射或退役；先通用探索，不先建 timeline_event/state_snapshot |
| [B55](slices/B55-style-objects-and-consumption.md) | deferred，真实风格编辑/版本消费者触发 | style_sample/preferences/brief/feedback_patch 的真实消费；作者当前 brief 仍属 Base，不堆固定 packet |
| [B56](slices/B56-quality-maintenance-gates.md) | deferred，按阶段拆 slice | worldrule/timeline/foreshadowing/serialization 四门的读模型与运行钩子；B54 时间项依赖其后，I10 独立 |
| [B57](slices/B57-sec-injection-boundary.md) | todo，先补验 | 作者输入/观察/外部资料注入对抗；失败才做最小防线，不预建空 Guard |
| [B58](slices/B58-human-approval-policy-unification.md) | todo | 先对账现有 receipt/trace 再决定是否需新实体；高风险批准与不可 bypass 审计，不直接建表 |

### 6.2 继续原任务，不新建重复任务

- **B27**：CP5/known-gap、G1–G7、guidance/schema、AU11 口吻与第二方复核。
- **B39**：CP1–CP4 求证、ADR-0030 评审与预注册校准，不新建第二求证架构。
- **VS-00F**：StateTrace、R2、其余五账 schema、durable/dismiss 与长期效果。
- **VS-00G**：CP5e 证据复核、触发 C、works 级假定、记忆类富化；CP5a-d 不重复。
- **AU07**：developer/multi-type/replay、ToolTrace/MemoryTrace/reason catalog/confirm terminal。
- **AU09**：work-direction、evolution recall、accepted world_setting 后续物化；AU12 correction 的 works 同源。
- **AU03/AU04-AU06/AU10**：空上下文/confirmation/behavior/recovery/FAILED/task_state/action 矩阵与 clarification 裁决。
- **UA01**：prompt T3–T9、provider stream、developer 身份、VS00I/vendor cache、CP6 外部探索与 durable 条件项。
- **CA01/CA02/CA03/CA04**：works 写入、创作效果、G4/G5 只淘汰固定 packet 方案后转 B39；CA04 卷蓝图增量回归。
- **Q1C/Q1CB**：Q1c-specific native 与旧 AU 回归；revive 仍 deferred；相邻 repo 已由 B44 独立承接。
- **DS01/DS03**：`agent_run_state` schema/codegen 与 S7 非预算 awaiting surface。
- **SU01/SU02/SU04/SI**：live vendor/OAuth、跨平台、签名公证、DeepSeek/SI T5/T6、Strata 可选 Key 与真实平台条件。
- **P1-word-count/P1 dogfood/I10**：重复段/章与缺章率、runner 余项、实模效果、人工盲评；不重跑 100K 换分。

### 6.3 纯文档状态修正，不占产品队列

- v3 DAG 缺边/失效 blocker/历史 batch 漂移、v3 README 与 absorption 尾部的 Q1CB 已闭环事实。
- tasks/slices/README 的前缀、DS01/UA dynamic budget/Q1B/CA03 等旧摘要；contracts README 的 VS-00F 状态、ADR-0029 的 B28 旧 gap。
- VS-00D、AU11、AU07、E2E/acceptance README 中“blocked 证据仍回填 PASS”和“known-gaps 为空”的错误口径。
- tech-stack/glossary/UI 的错 ADR、死链、退役卡仍作推荐、S4/S7 与当前裁决不一致；多 Agent 交 B50，不倒装依赖。
- B33/B34/B35/B36/B11A/UA bounded 等顶部历史中间态只保留为历史，不据此重开实现。
- AGENTS I1 补作者原文字节与 coding standards 的 Mock 边界，不改变求证主原则。

以上修正由本全量对账任务及 B40/B41/B49/B50/B51 按归属承接，不另造“文档修复”产品任务。

## 7. 验证与恢复

完成后至少执行：

```bash
node scripts/next_task_check.mjs
mix run scripts/adr_trace.exs
git diff --check
```

另需检查：新增任务文件及所有链接可达、原任务状态与 NEXT 一致、开放 ID 没有意外减少。此次为文档/任务对账，不以这些检查代替产品功能或真实模型验收。

本次实际结果（2026-10-27）：

- `node scripts/next_task_check.mjs`：ok；当前为 B41，候选为 B42/B40/B39/B49/B38。
- `mix run scripts/adr_trace.exs`：28/28 Accepted ADR enforced_by 通过；ADR-0022/0030 按 Proposed 跳过。
- `bash scripts/gap_ledger.sh`：维持 20 项开放差距，无意外销账。
- 新任务及总账本地链接检查：20 份全部通过。
- `git diff --check`：通过。
- 未运行后端/前端功能测试、真实模型或 Tauri；本任务只完成审计、任务登记和文档治理，不表示产品能力或真实模型行为已通过。

恢复时先读本文件、NEXT 和各原任务；不得只按索引摘要或历史完成记录继续。若审计期间并行任务完成，按最新原任务更新处置，不回滚他人证据。

## 8. 2026-10-28 排期与决策材料复核

- 状态：**done（任务体系与决策材料更新、检查器与验证完成；不授权下游产品实施）**。
- 来源：作者要求「1 帮我完善 next task 体系 2 决策补充更新」。本轮授权排期、规则/检查器完善和决策材料纠错；不是作者逐项接受 ADR-0030/0031 或 D1–D7/R1–R7。
- 复核范围：NEXT、tasks 规则、B39/B40/B42–B51/B57/B58/B60/B63 的原任务与高影响代码事实；开放来源另由 `next_task_check --open` 即时列出。没有逐一裁决全部历史任务，不能声称全仓无可推进项。

### 8.1 排期理由与承接

1. **先补证据判定**：B42 §12 已复现 partial+缺观察元数据仍 pass 的局部反例，回补属于 CP1/CP2 原反假绿目标；不受 CP4 的 ADR/模型窗口阻塞。
2. **独立安全边界与验收恢复**：B44 可先审计仓储转换；B40 §10.2 接回原同族清单，过去批次 done 不代表完整任务 done。
3. **条件候选保留依赖**：B39 等 ADR-0030/D1–D7；B43 等 B49。候选顺序不是必须等待前项解锁的串行依赖，可先选择已满足前置的项；B47 先做对象级 CP0。
4. **尚未进入近期五项的工作仍有原入口**：[B46 持久 Inbox](slices/B46-persistent-adoption-inbox.md) 先核事实源与跨会话恢复；[B57 注入边界](slices/B57-sec-injection-boundary.md) 可先做既有作者输入/作品观察的对抗矩阵，新增求证/外部资料部分等对应入口；[B58 批准策略](slices/B58-human-approval-policy-unification.md) 先对账 receipt/trace；[B51](slices/B51-tech-stack-current-rebase.md) 先做只读依赖与 PaperTrail 证据。这里登记承接理由，不复制执行状态，不建立第二队列。
5. **条件项与待裁决不销账**：B38 从近期候选转条件引用；B29 T2 统一指 B48；B50 与 B51 的裁决入口补入 NEXT；I10、stage 修复、B27 已裁决 known-gap 与既有外部条件仍由原任务承接。原生覆盖与 release 空 registry 的事实留 B40/B42/B61/B62，不在 NEXT 堆历史数字。

### 8.2 决策材料更新边界

- B39 校准 D1–D7，区分逐请求 Base/Observation、累计预算、CP1 局部报告、正式 AU-15 前置与未执行 replay；建议不写成 Accepted。
- B49 推荐加上 typed contract、历史兼容、真实 lineage 和 enforcement_gaps 的限制；R1–R7 仍待作者。
- B63 R2 纠正 task=nil 的完整失败链与 C 选项，推荐不回退 turn_id；B48 区分普通无变化说明与结构化业务回执，避免把 no-op 与重复请求幂等混为一谈。
- B50 补延期推荐和重新开放条件；B51 保留“先取证、后裁决”，不凭本轮文档更新选定 PaperTrail 去留。

### 8.3 体系验证与未闭环

本轮人工改动仅在 `tasks/` 和排期检查脚本/索引；`reports/gap-ledger/latest.json` 由原脚本刷新，不改产品、ADR 状态、release 判定代码或已有验收判据。新增 `--open` 清单从原文派生、不落盘；检查器阻止 blocked/deferred 占队首、多个状态来源、空队首但有可推进候选，以及借用子标题状态。

验证记录（2026-10-28）：

- `mix compile` 通过；`node --test scripts/next_task_check.test.mjs` **25/25**；`node scripts/next_task_check.mjs` 与 `--open` 通过。清单仍显式列出未识别顶部状态的历史文档，不把它们默认为 done，也不在本轮机械改名。
- 修改文档的本地链接核对 **137/137**；`mix run --no-start scripts/adr_trace.exs` **28/28 Accepted、296 refs**；ADR-0022/0030/0031 仍按 Proposed 跳过。
- `bash -n scripts/gap_ledger.sh`、`bash scripts/gap_ledger.sh` 通过；开放 ID 前后相同、均 **20 项**，只刷新日期/连续计数；`git diff --check` 通过。
- `bash scripts/ai_static_scan.sh --top 10` 首跑发现旧 completion manifest 过期；用 `bash scripts/task_done.sh --top 10` 重建并复扫，**19/20 checks passed，blocking=0**。I1/I2/I3、N-NARR、I-CACHE、前端 typecheck/lint/test 与架构检查通过；本次无 UI 改动，manifest 如实记录 UI evidence not_required。
- 剩余 Top 10 实际为 **4 条历史 gitleaks 命中**：B63 历史文档行、E10 spec 标识符、Pencil 元数据为既有 `false_positive`；历史 `tools/company-console/server/config.mjs` 为既有 `accepted_risk`。本次未修改处置台账、未忽略扫描、未重写历史。原始 gitleaks check 仍失败，不能写“全扫描零发现”；结果及处置见 `artifacts/static-scan/top10.md`、`disposition.md`、`report.json`。

B42 §12 仅登记缺陷并排期，尚未修复；B39/B42 CP4、B49/B48/B50 等仍待各自裁决。本文档更新不能用作产品/真实页面/真实模型验收证据。

## 9. 2026-10-29 队列收口复核（Lead）

- 状态：**done（本轮排期复核；不授权未选入 backlog 的实施）**。
- 本轮执行：B42 §12 证据完整性回补 → B44 持久化转换边界（CP0–CP3）→ B40 §10.2 同族场景重锚（18 场景，17 PASS + 1 retired）→ B47 canon freshness（CP0–CP3）。逐项状态与证据见各原任务；NEXT 只留排期结论。
- 收口前开放来源复核：`node scripts/next_task_check.mjs --open` 所列 `todo/doing` 与未识别历史文档已按本文件 §8.1 与各原任务核对；**未识别历史文档不是待办证据**，其执行状态仍以原文档头部/正文为准，不因本轮收口自动改状态。
- **NEXT 空置理由（范围限定）**：本轮入选的 4 个任务均达到各自 slice 的 CP 标准（B42 §12 / B44 / B40 §10.2 / B47 CP3）；剩余开放项均不满足“已授权且本轮可开工”：
  1. 作者裁决类：ADR-0030/VS-00K/AU-15（B39、B42 CP4）、B49 R1–R7、B63 R2、B48、B50（见 NEXT 阻塞节）。
  2. 人工/数据授权：I10 盲评、stage 存量修复（B28）。
  3. 产品裁决：`au02-candidate-fallback-ui` 无可达生产者；B47 §10 memory/设定对象纳入自动冲突需先补对象 contract。
  4. 未选入本轮的 backlog（不销账、不在 NEXT 累积日志）：B45（schema/legacy 治理，依赖 B49 五账决策）、B46（持久 adoption inbox，需产品 slice 设计+真实页面验收）、B51（技术栈/PaperTrail 先取证后裁决）、B57（注入边界，可先做既有作者输入/观察对抗矩阵）、B58（批准策略，先对账 receipt/trace）、B39/B43（条件候选）。承接入口仍是各自原任务与 §8.1；下一周期由作者排期或按触发条件启动。
- 本轮新增已知残余（不冒充闭环）：① 页面证据均为 `surface=browser/driver=headless-chromium`，native AX 覆盖缺口仍按 B61/B62 已交付范围；② 页面 verdict 的 `git_head` 固定在运行时机，后续提交会使既有页面证据在新 freshness 检查中判 stale，按需 scoped 复跑，不自动续期；③ B47 CP3 只覆盖 O1 章正文（stale/conflict/fresh），O2 角色 fingerprint 页面矩阵未纳入；④ B44 CP3 单活跃报告替换链无现成页面场景（repo 测试覆盖）；⑤ B42 CP4/AU-15 真实模型仍 blocked-by-author。
- 本轮未运行：真实模型、native 系统驱动、长跑批处理；未修改 ADR decision 文本（仅 B44 作者确认的 ADR-0019 适用范围补充）、未修历史 stage 数据、未重写历史证据。

## 10. 当前阻塞裁决包（2026-10-29）

本节是跨任务的评审材料与讨论顺序，**不是第二份执行状态表**。选项依据 HEAD `e1685675` 的任务、ADR 和必要代码只读核对；下文保留提出时的方案与推荐，不代表所有事项仍未裁决。每次裁决的结论、日期、理由与实施后果只写回链接的原任务；C01 的裁决及后续讨论见 [B39 路线裁决记录](slices/B39-evidence-seeking-authoring.md#972-c01-路线裁决记录)，其余状态同样回原任务读取。

**逐项处理规则**：先 C01，再其 D1–D7，随后 C02 的 R1–R7，再 C03–C08；作者可以指定跳项。只回复“同意/按推荐”时，仅针对当时明确展示的一项，不扩为整包批准。接受路线、接受 ADR、实施排期、真实模型资源窗口、数据写入授权分别处理；本轮整理不执行产品改动、真实模型或数据修复。

### 10.1 议程与原任务

| 编号 | 要决定什么 | 推荐摘要 | 主要影响 / 原任务 |
|---|---|---|---|
| C01 | 求证式创作是否进入实施准备，以及 CP1 的边界 | 统一 AgentRun 求证；先正文，再准备/恢复/迁移 | [B39](slices/B39-evidence-seeking-authoring.md)、[B42 CP4](slices/B42-model-behavior-evidence-tier/cp4.md#10-cp4blocked-登记不执行不代签) |
| C02 | 主链现行语义与旧 ADR 如何收敛 | 新 ADR 承接，逐项收窄，保留历史兼容 | [B49 §7](slices/B49-core-semantics-and-adr-review.md#7-交付物五作者裁决包一页式)；解锁 B01/B43/B45 对应范围 |
| C03 | 质量评估缺正文引用时是否回退轮次 ID | 不回退，保留语义评估 unavailable | [B63 R2](slices/B63-known-gaps-remediation.md#62-r2-质量物料引用裁决) |
| C04 | 角色无需修改时如何反馈、同名何时追问 | 普通无变化说明；真正歧义才问 | [B48](slices/B48-character-revision-noop-and-ambiguity.md)；承接 B29 T2 |
| C05 | 独立多 Agent / 24x7 是否仍是 day-1 必须 | 延期，保留真实消费者触发条件 | [B50](slices/B50-multi-agent-current-boundary.md)、B51 技术文档 |
| C06 | 坏/空创作方向候选是否要由 APP 自动补出 | 退役旧补候选目标，保留失败恢复保障 | [B40 候选策略](slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料) |
| C07 | 角色持久层是否与入口一样严格拒绝过期候选 | 统一严格指纹校验，保留真实重复请求幂等 | [B47 §10.1](slices/B47-canon-freshness-and-conflict-detection.md#101-角色持久层过期策略裁决材料)；这是新补入的裁决入口 |
| C08 | I10 文学盲评何时启动、由谁评 | 先冻结已有样本的人工基线方案，再安排评审 | [既有对账：I10 安排](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排) |

**已从本次裁决中排除**：B42 §12 证据完整性缺口已有 2026-10-29 修复记录；不得再把“允许 partial 缺证据也 PASS”作为普通产品选项。B27 known-gap 已有裁决，B38 仍为条件触发；本次不重新要求作者选择已决定事项。B46/B57/B58 等未排期工作不自动变成作者阻塞。

### 10.2 C01：求证式创作路线与实施边界

**事实**：2026-10-27 的“最小供给、按需求证、证据闭环”元原则已拍板；本次不重选元原则。待确认的是 [ADR-0030 提案](../docs/design/adr/ADR-0030-evidence-seeking-authoring-v3.md) 的具体路线和实施边界。正文 run 的求证尚未完成；B42 基建修复不代表 AU-15 已通过。

| 选项 | 具体含义 | 影响 |
|---|---|---|
| **C01-A（推荐）** | 同意 ADR-0030 方案 C：系统提供意图/章节坐标/权限预算等必要底座；模型通过现有 AgentRun 按需读取作品事实，观察进入使命与写作，并留下可核对的引用 | 进入契约收口与 D1–D7 选择；随后按 CP1 正文探索 → CP2 准备判断/引用绑定 → CP3 规划修订/恢复 → CP4 携带迁移推进。增加读调用和证据处理工作，换取可扩展的事实获取能力；不一次清空现有材料 |
| C01-B | 保留元原则和提案，暂缓该实施线 | 可以先做其他已授权任务；正文求证与 AU-15 继续未闭环，须明确重新开放条件 |
| C01-C | 指定不接受的路线边界，要求修改提案后再审 | AI 只重写相关契约与影响分析；不依据现提案编码，时间和成本须随修改重新估计 |

**推荐理由**：现有判断循环、计划、观察和预算可以复用；无需新建第二运行时，也不把所有作品知识改成固定 prompt 携带。路线成立不保证真实模型一定主动查询，仍由 AU-15 实模证据判断。

**C01-A 不批量接受下面 D1–D7**。本项只确认路线，具体未决边界逐项处理，完成记录与 ADR 接受手续后才解除相应实施前置；原生实模窗口与数据操作不在此默认授权。

| 子项 | 可选方案 | 推荐与影响 |
|---|---|---|
| D1：模型实际收到的材料如何可查 | 原存放位置比较已收敛为同源、逐调用的产品约束 | 原任务维护 [D1 裁决与实施边界](slices/B39-evidence-seeking-authoring.md#974-d1-产品约束裁决记录)；具体 Context/trace/快照结构由工程评估，不预建第二事实源 |
| D2：探索预算如何控制 | A 耗尽后保留进度并由作者追加/停止；B 契约允许时输出受限结果；C 终止后重新发起 | 原任务维护 [D2 裁决与实施后果](slices/B39-evidence-seeking-authoring.md#976-d2-裁决记录)。旧 a/b/c 预算组织方式留作工程比较，次数不由本裁决凭空冻结 |
| D3：关键事实未核清时是否继续写作 | A 默认先求证/询问再给符合目标的正文候选；B 允许范围内先给明确假设的候选 | 原任务维护 [D3 裁决及实施边界](slices/B39-evidence-seeking-authoring.md#978-d3-裁决记录)。查过资料不等于准备就绪，局部接线不代签完整用户场景 |
| D4：局部进度与正式验收口径 | 原 c+a 合为分层报告：局部完成如实报告，正式场景必需证据齐全才 PASS | 原任务维护 [D4 裁决与实施后果](slices/B39-evidence-seeking-authoring.md#9710-d4-裁决记录)；不以 CP/单场景/浏览器/机制结果代签完整 slice、原生交互、真实模型或文学收益 |
| D5：只读探索的授权与执行边界 | 授权内自主只读；执行前守卫、取消/预算、观察与写入分离、真实留痕；内联/独立 gate 由工程评估 | 原任务维护 [D5 裁决与实施边界](slices/B39-evidence-seeking-authoring.md#9712-d5-裁决记录)。复用优先但不能豁免边界校验，不让作者以对象名选择架构 |
| D6：正式验收的前置作品怎么来 | A 真实模型创作并经 UI 采纳（原 ii）；B 正式使用预置资料（原 i，须修订前置要求） | 原任务维护 [D6 裁决与证据边界](slices/B39-evidence-seeking-authoring.md#9714-d6-裁决记录)；正式与机制证据分别报告，样本准备和测量分账 |
| D7：观察如何进入 writer | 内容/来源/版本/覆盖同批进入实际请求，并明确引用边界（原 i+ii） | 原任务维护 [D7 裁决与实施后果](slices/B39-evidence-seeking-authoring.md#9716-d7-裁决记录)。复用同一材料源和共享规则，不把后台留痕当模型已知来源 |

C01/D1–D7 的结果与正式接受范围统一见 [B39 实施基线收口](slices/B39-evidence-seeking-authoring.md#9717-c01-实施基线收口)；本包不复制三份文件的状态。

### 10.3 C02：主链语义与 ADR 收敛

**评审记录**：以下保留 R1–R7 的选项与影响；实际选择及 2026-10-30 正式接受见 B49 §7.16。ADR-0031 已 Accepted，ADR-0022 已 Superseded；执行状态仍在原任务，不由本表复制。

| 子项 | 选项 | 推荐 | 影响 |
|---|---|---|---|
| R1：回复轮与执行轮 | a 恢复旧 primary frame/plan 唯一性；b 回复轮一个 frame，执行轮逐步 frame/plan/re-gate；c 只留偏差记录 | 结论见 [B49 R1](slices/B49-core-semantics-and-adr-review.md#72-c02-r1-裁决记录) | 总体任务/计划保留，执行逐步检查；不连带批准 R2–R7 |
| R2：普通回复是否另建执行裁决 | A 所有回合统一执行 decision；B 无业务执行时由 frame/trace 解释；C 保持偏差 | 实际选择与实施后果见 [B49 R2](slices/B49-core-semantics-and-adr-review.md#75-c02-r2-裁决记录) | 两方案都保留审计；差异是统一裁决载体还是复用现行分工，不改变权限 |
| R3：统一裁决的类型与生命周期 | A 完整类型族及裁决生命周期；B 真实所需类型（含 reply_only）与运行状态分工 | 实际选择见 [B49 R3](slices/B49-core-semantics-and-adr-review.md#77-c02-r3-裁决记录) | 原“仅 8 类”已失效；统一裁决不等于必须复制执行状态机，实际类型须逐出口映射 |
| R4：ADR-0022 去向 | A 明确修订旧 Proposed 稿后接受；B 新 ADR 承接、旧稿 Superseded；C 保留 Proposed 加关系说明 | 实际选择见 [B49 R4](slices/B49-core-semantics-and-adr-review.md#79-c02-r4-裁决记录) | 保留历史与有效规则；选 B 时旧稿状态变更以新 ADR 正式接受为前提 |
| R5：旧动作与 next_action | A 按旧集合补齐真实产品链；B 退出无现役消费者的旧规范要求并保留兼容 | 实际选择见 [B49 R5](slices/B49-core-semantics-and-adr-review.md#711-c02-r5-裁决记录) | 保留现役按钮/恢复能力；清理需逐字段核消费者与历史读取，不盲删、不永久禁止未来扩展 |
| R6：输出校验方式 | A 各类输出正式 schema 并统一校验；B 按消费边界分层契约与验证 | 实际选择见 [B49 R6](slices/B49-core-semantics-and-adr-review.md#713-c02-r6-裁决记录) | 两者都校验；内部也有使用方，opaque 不免检，同源 schema 跨层复用不等于两份真源 |
| R7：入口来源引用是否补齐 | A 引用与真实来源一致且可解析；B 暂留明确缺口 | 实际选择见 [B49 R7](slices/B49-core-semantics-and-adr-review.md#715-c02-r7-裁决记录) | 优先复用真实 turn/输入关联，不为字段名造 frame；生产/存储/回放与历史兼容一起闭合 |

**接受后**：逐项把选择写回 B49；解决其 Accepted 门槛与 `enforcement_gaps` 登记口径，再更新 ADR 关系，按 B01/B43/B45 执行。B49 §9.3 已按既有 ADR 治理规则对齐：已实现项核实真实引用，未实现项保留 enforcement_gaps 与承接，不形成“先实现才能接受”的循环，也不删除缺口冒充完成。只选某个 R 不等于接受其余 R。

C02 已接受的范围与实施承接见 [B49 §7.16](slices/B49-core-semantics-and-adr-review.md#716-c02-实施基线收口)；本包不复制执行状态。

### 10.4 C03：质量评估缺正文引用

**事实**：当前不回退 turn_id。正文物料引用缺失时，确定性检查继续；配置语义评估器时，缺 AuthoringTask 在 provider 调用前报错并成为 unavailable，不是“已经成功评估”。原任务 [B63 R2](slices/B63-known-gaps-remediation.md#62-r2-质量物料引用裁决)。

| 选项 | 推荐 | 影响 |
|---|---|---|
| A：保持不回退及 unavailable | **推荐** | 无主链行为变化，正文身份不被轮次 ID 替代；确认后可关闭“兜底原意”悬案，但不宣称缺引用评估成功 |
| B：source_ref 缺失时回退 turn_id | 不推荐 | 改变物料身份语义，须重做来源绑定契约与回归；不能仅改一行 fallback |
| C：保持 A，并补缺引用原因的可观测性 | 需先核现有事件/trace | 若已有足够信息则不新增；若不足，仅补必要原因。改成 skipped/completed 是另一个行为选择 |

C03 的实际选择与关闭范围见 [B63 裁决记录](slices/B63-known-gaps-remediation.md#621-c03-裁决记录)；本包保留原选项，不维护第二份状态。

### 10.5 C04：角色无变化与同名歧义

**事实**：B29 T2 曾生成 old==new 候选；未采纳、零写入，不等于澄清场景通过。两种可接受反馈都必须以正确角色身份为前提，真正歧义必须询问。原任务 [B48](slices/B48-character-revision-noop-and-ambiguity.md)。

| 选项 | 推荐 | 影响 |
|---|---|---|
| A：普通回复说明无需修改，不生成候选/新 revision | **推荐** | 作者少处理一张无意义卡；复用现有回复与 trace，仍需无变化/真变更/歧义/已消歧四场景验证 |
| B：结构化“无变化”业务回执 | 有明确查询消费者时选 | 可在 receipt/why/replay 查询结果；增加回执契约与展示工作，不默认新增表或卡型 |
| C：只处理真正同名歧义，暂不处理 no-op | 不推荐 | 身份安全改善，但无意义候选仍会打扰作者，no-op 债务保持开放 |

状态已满足的 no-op 与同一请求重复提交的幂等不是一回事；任何方案都保留原请求幂等保护，不用“同名一律追问”代替上下文身份判断。

C04 的实际选择与完整实施后果见 [B48 §6–§7](slices/B48-character-revision-noop-and-ambiguity.md#6-c04-裁决记录)；原选项保留，B29 T2 不因作者裁决冒充验收通过。

### 10.6 C05：多 Agent 与全天候运行承诺

原任务 [B50](slices/B50-multi-agent-current-boundary.md)。当前有统一 AgentRun，但不能因此冒充独立进程多 Agent/24x7 已交付。

| 选项 | 推荐 | 影响 |
|---|---|---|
| A：保留 day-1 必须 | 不作为当前优先推荐 | 先明确独立消费者与父子预算、权限、取消、崩溃恢复和交接，再设计实现；不能仅靠补模块名兑现 |
| B：延期，保留未来委派方向与触发条件 | **推荐** | 当前聚焦统一 AgentRun 的创作闭环；不再用旧 24x7 承诺反向阻塞，但不永久取消未来多 Agent |
| C：正式 supersede 旧 day-1 路线 | 可选 | 当前技术权威改为统一 AgentRun，需记录替代 ADR/文档关系；未来多 Agent 需新的正式决策 |

B 的重新开放条件：真实独立任务、清楚的输入/输出与价值、父子预算/故障边界、可执行验收同时具备。选择只影响本项目产品架构，不涉及本次开发助手是否启动子代理。

C05 的实际选择、首期边界与延期实施条件见 [B50 §6](slices/B50-multi-agent-current-boundary.md#6-c05-裁决记录)；不把裁决完成写成多 Agent 产品已完成。

### 10.7 C06：坏候选后如何恢复

原任务 [B40 §13](slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料)。当前协议先拒绝/降级坏空候选；本轮代码核对 `judgment_candidates/2` 没有调用旧 `Planner.fallback_candidates/1`，旧函数仍定义着通用三方向。不能为了跑通旧场景把这三段文案装成模型创作结果。

| 选项 | 推荐 | 影响 |
|---|---|---|
| A：退役 APP 固定补候选目标，沿现有有界纠错；仍失败时明确反馈并可重试 | **推荐** | 不取消已有自动纠错；先核当前覆盖并补替代证据，不额外承诺候选专用再生成能力，不盲删或降低负例 |
| B：把候选专用自动再生成列为本阶段必须验证的能力 | 可选 | 先核既有通用纠错能否满足，缺什么才补；不保证无限重试或必成功，可能增加调用/等待和专门验收范围 |
| C：暂不决定，继续保留 blocked | 可选 | 生产行为保持，旧场景缺口仍在；不能因暂缓而记 PASS |

C06 实际选择与退役/替代验证承接见 [B40 §13.2–§13.3](slices/B40-judgment-era-acceptance-reanchor.md#132-c06-裁决记录)；设计已定不等于 registry 已退役或替代场景已通过。

### 10.8 C07：角色持久层的过期校验

原任务 [B47 §10.1](slices/B47-canon-freshness-and-conflict-detection.md#101-角色持久层过期策略裁决材料)。边界当前严格拒绝 fingerprint 变化；仓储 `validate_character_fingerprint/3` 在 fingerprint 不同但 old_role 等于当前角色值时仍放行。代码差异已核实，不据此声称已有误写事故。

| 选项 | 推荐 | 影响 |
|---|---|---|
| A：变更写入在持久层也严格核对整体 fingerprint | **推荐** | 权威写入边界一致；无关角色字段改变也会使旧候选失效，需要重新生成/确认。补直接仓储、并发/事务、页面和幂等回归 |
| B：保留差异，明确依赖应用入口 strict | 可暂留 | 无行为变化；直接仓储消费者仍有不同边界，需保留风险和来源限制，不标统一收口 |
| C：改为修改字段级版本语义 | 后续设计候选 | 减少无关字段更新造成的 stale，但须先定义字段版本、冲突类型与回执；不能简单用 old_role 相等替代完整版本契约 |

真实重复请求的幂等重放与新写入分开验证，不因收紧指纹把重复成功改成第二次写入；未有证据的“已是目标值”也不能自动等同同一请求重放。该后果留在 B47，不并入 B48 的候选体验裁决。

C07 的实际选择与后续原子性/幂等/页面验证见 [B47 §10.3–§10.4](slices/B47-canon-freshness-and-conflict-detection.md#103-c07-裁决记录)；没有修改生产守卫，也不改写旧批次证据。

### 10.9 C08：I10 文学盲评安排

来源与安排状态：[I10 人工盲评](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排)。已确认 canonical-3e 导出和报告存在，但尚未核定符合 I10 的可比样本对；工程 PASS 不代表文学收益，也没有本次人工盲评结论。

| 选项 | 推荐 | 影响 |
|---|---|---|
| A：现在启动样本/匿名材料/方案准备，安排第一轮人工基线评审 | **推荐** | 先核来源与可比性，再由作者指定评审人/时间；不足时登记缺口，不自动运行模型补样，也不把单套终稿评分当收益证明 |
| B：保留基线资料，人工评审延期至 B39 第一批真实样本后 | 可选 | 减少当前评审负担，后续集中比较；预先保护基线与比较口径，期间不宣称质量收益已验证 |

A 只决定开始组织评审，不授权 AI 代评签字；具体样本包准备后再提交你审阅。只有已有文本阅读评分不能单独证明“比旧方案更好”，收益结论须有可比基线。

C08 的实际选择、基线保留与重新开放条件见 [I10 裁决记录](slices/VS00D-G-GAP-RECONCILIATION.md#c08-裁决记录2026-10-30)；上表保留提出时的推荐，不替代作者实际选择。

### 10.10 先补证据，不在本轮要求最终裁决

| 事项 | 后续可选方向 | 当前推荐与缺少材料 | 影响 / 承接 |
|---|---|---|---|
| PaperTrail 去留 | 保留、替代或延期 | **先做 B51 CP1 只读取证**：versions 存量、真实生产消费者、现有 revision/trace 替代覆盖尚未齐；现在不推荐直接卸载或删表 | [B51](slices/B51-tech-stack-current-rebase.md)；证据齐后再形成最终去留选项 |
| stage ch1/ch17 历史数据 | 保持现状，或按明确差异修复并保留历史 | **先刷新只读影响清单与逐项修复预案**：当前记录/引用、目标正文差异、备份校验、回滚与 ch17 保留方案；本轮不取得也不执行写库授权 | [B28](slices/B28-whole-chapter-revision.md)；正式修复批准须针对可审阅结果 |
| memory/设定自动冲突扩展 | 延期，或选择首个真实对象进入 contract 设计 | **先补真实对象与可靠 revision/fingerprint 方案**，不能把“想扩大覆盖”直接变成泛化 store 实现 | [B47 §10](slices/B47-canon-freshness-and-conflict-detection.md#10-残余-known-gap不伪称完成)；与 C07 现有角色边界问题分开 |

以上准备材料可由 AI 在已授权只读范围内推进；仅缺证据时不向作者索要空白最终批准。新的外部访问、真实模型资源或破坏性操作仍按各自范围单独处理。

### 10.11 裁决落实方式

1. 每次只呈现当前项的事实、选项、推荐和影响；作者回复具体项号/选项或自己的方向。
2. AI 在对应原任务记录原话、日期、选择和仍未决定的子项；只解除已满足条件的前置，必要时更新 ADR/契约关系。
3. 决策相关实施依已有 slice 的完整范围排期；授权边界、验收缺口与模型窗口不会因“同意路线”自动消失。
4. 本包不复制执行状态，不自动提交 Git、不改产品、不因整理或接受路线就把 Proposed 变为 Accepted；只有作者明确接受具体实施基线时才更新对应 ADR/契约关系。未选事项继续从原任务恢复。

## 11. 2026-10-30 裁决收口与实施排期

- 状态：**done（本轮 C01–C08 裁决记录与排期维护；不代表承接任务实现或验收完成）**。
- 本轮八组问题及 C01 D1–D7、C02 R1–R7 均已逐项取得作者明确选择并回写原任务。ADR-0030/VS-00K/AU-15 与 ADR-0031 的正式接受、ADR-0022 的 Superseded 关系已按明确授权更新；具体取舍、原话和剩余后果从 §10 链接的原任务读取，不在此复制执行状态表。
- 换队依据：已重新运行 `node scripts/next_task_check.mjs --open`，核对 B43、B01、B39、B45、B47 §10.1、B48 的实际来源与设计前置。优先 B43 的全回合裁决、幂等与真实阻断/回放基础；B01 承接真实入口引用；B39 消费统一执行边界并提供首批求证样本；B45 承接契约/历史兼容；B47 与 B48 分别闭合持久安全和作者交互。当前选择与候选顺序只维护在 [NEXT](NEXT.md)。
- 依赖处理：候选顺序不是要求每个 slice 全部 done 后才启动下一个。B43 CP0 必须与 B01 来源及 B45 必需的类型/校验对齐；具体实现 checkpoint 在各原任务细化，不等待全量 schema 清理，也不跳过同源生产者、真实消费者和外部页面验收。
- 未进入近期五个候选的工作保留原承接：[B40 §13](slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料) 的旧场景退役与替代失败恢复证据、[B46](slices/B46-persistent-adoption-inbox.md) 的持久采纳入口、[B51](slices/B51-tech-stack-current-rebase.md) 的技术栈与 PaperTrail 取证、[B57](slices/B57-sec-injection-boundary.md) 的输入/观察对抗矩阵、[B58](slices/B58-human-approval-policy-unification.md) 的批准策略对账等仍按原任务推进。未排期不等于 blocked；其它历史与长尾仍沿 §8/§9 和原来源恢复，本次不机械改写开放清单全部状态。
- 尚需条件或证据的事项：I10 和独立多 Agent/24x7 按原触发条件延期；AU-15 仍需产品/driver、预注册与真实模型窗口；PaperTrail、stage 数据修复和 memory/设定冲突扩展先补 §10.10 的具体材料。本轮不再就已选事项重复索要裁决，也不把这三项的最终去留/写入授权视为已经取得。
- 本次交付仅为文档与已有基线材料的校验清单；没有开始产品实现、运行模型、联系评审人、修复存量数据或提交 Git。清单不等于质量证据，队首选定不等于 CP 已开工。
- 验证：`node scripts/next_task_check.mjs --open` 通过，NEXT 为 28 行；`node --test scripts/next_task_check.test.mjs` 25/25 通过；本轮累计文档差异新增的 140 处本地链接/锚点核对无缺失；基线清单 15/15 文件复核 SHA-256 一致；`git diff --check` 通过。以上均为文档/治理及材料完整性检查，不是产品或文学质量验收。

## 12. 2026-10-30 候选容量与就绪性复核

- 状态：**done（本轮候选规则、来源复核与检查器更新完成；下游产品实施未启动）**。
- 作者选择：本聊天提出“当前任务仍为 1 项，取消候选最多 5 项限制，按明确下一步、优先级与依赖列全；阻塞/延期单列，每次完成或受阻后复核补位”，作者回复 **“同意”**。据此取代先前五项硬上限，§8/§11 保留当时的历史排期依据；当前规则见 tasks/README，当前排序只维护在 NEXT。
- Contract / Invariant：原任务状态真源、NEXT 三节简表、单一队首和有效来源不变；有明确下一步的候选不限数，阻塞/延期不能混作就绪项，父批次完成不能掩盖开放子项，历史终态不能因队列扩展自动重开。
- Boundary / Consumer：只修改 tasks 原文、索引与 scripts/next_task_check 检查器/测试；消费者为真实 CLI 与进入仓库的执行者。没有 app、schema、UI、数据或模型调用改动。Proof 使用规则反例、真实 CLI、链接与来源核对、ub 工具和统一静态扫描；真实页面 Acceptance Driver 与作品 Exploration 不适用本治理任务，产品验收感知逻辑 no。
- 复核方法：从 `--open` 回查原文，同时追 §4–§6 中已有开放承接，防止非标准历史顶部状态漏报。加入既有可推进的 CP0/材料核对/补验入口，不把审计准备等同于后续所有实现前置已满足。已有章节保持完整验收范围，只有明确子项以锚点精确排期；无法识别的其它历史文件仍需回原文，不宣称全仓所有任务都已获得实施授权。
- 承接处理：B40 C06、B46、B51、B57/B58 的既有范围可推进；AU04-AU06、B27、VS-00G 先做现役入口/定向残余/证据核对；B13 运行失败日志、CA04 B15、VS-00F 维护 StateTrace、DS03 agent_run_state 及其它已明确尾项落回既有 owner 的开放小节。B43、B01、B45 先对齐核心来源与契约，B39 消费这些边界；其它工作按当前可推进步骤排序，不要求所有前项整包 done。
- 去重与条件：B34 顶部 doing 按 §8 的历史 done 记录校正，5 PASS / 1 INCONCLUSIVE 及 B38 触发条件保留；旧 UA streaming reasoning 的残余先与 B40 同族资产核对，unified mainchain 不重建；vendor live 的历史缺凭据须重新核实，叙述体裁、人工复核、非预算 awaiting、durable/dismiss 等仍按各自真实消费者/契约/资源触发，不用排期替代授权。
- 实施记录：先补超过五项、超过旧总长度仍有效、候选状态受阻等反例，确认旧检查器按预期失败后修改；总篇幅检查调整为说明篇幅与单行限制，表格任务行不占说明配额；按布局、来源、状态、阻塞和旅程拆分原大型检查函数，保留既有错误类型与开放清单行为。未创建第二任务目录或常驻自动化，未提交 Git。
- 验证：`node --test scripts/next_task_check.test.mjs` **27/27**；`node scripts/next_task_check.mjs --open`、语法与 `git diff --check` 通过；本轮排期为 1 个当前、21 个候选（18 todo / 3 doing），NEXT 45 行。200 项候选的反例证明数量与旧总长度不会截断来源核验，末项终态/缺文件仍被拒绝；当前累计文档差异新增链接经逐项核对，无新增断链。
- ub-mode：Crapper 将检查器最大函数复杂度从 40 降至 9，本次变更函数 CRAP 最大 9.1；原 `main/taskFiles` 的 CLI 子进程覆盖没有被 LCOV 合并，报表值仍为 90/12，真实 CLI 已通过隔离执行及仓库检查，不能宣称全文件 CRAP 均达标。Dryer 对隔离目录中字节相同的 TypeScript 后缀副本按 0.8 阈值未检出重复（工具不直接支持 `.mjs`）；Mutator 对新增篇幅/状态规则执行 7 个变异，7/7 killed、0 survived，未把全文件未执行站点计为通过。详细记录见 验证摘要（`../artifacts/next-task-check/2026-10-30-expand/verification.json`）。
- 统一扫描：`bash scripts/ai_static_scan.sh --top 10` 首次被沙箱 Mix.PubSub TCP 与工具访问限制阻断，失败报告已保留；按所需权限重跑后 **19/20 checks passed、blocking=0**，退出 0。修复项为本轮队列上限/状态校验与检查器复杂度；没有通过修改产品或放宽扫描规则消除环境报错。剩余 Top 10 实际为 4 条历史 gitleaks：B63 文档/E10 spec/Pencil 元数据为既有 `false_positive`，ProjectGod 历史配置为既有 `accepted_risk`；沿原处置保留，不重写历史、不轮换他人凭据。原始 gitleaks check 仍失败，不写成全扫描零发现。报告与处置见 Top 10（`../artifacts/static-scan/top10.md`）、处置视图（`../artifacts/static-scan/disposition.md`）。

## 13. 2026-10-30 从设计反查任务遗漏

- 状态：**done（本轮设计/任务/代码交叉审计、补登记与文档验证完成；新旧产品任务仍按各自原文推进）**。
- 来源：作者要求“重新帮我梳理，看看有没有任务遗漏，或者从设计出发规划出新任务”。本轮允许补原任务、规划新 slice 和重排候选，不替作者接受尚未冻结的备份/资料落位/方向语义，不执行真实作品数据修复、实模运行、依赖安装或 Git 提交。
- 基线：`develop/dialogue-based-novel-workbench` / HEAD `e1685675`，包含本聊天此前未提交的 C01–C08、ADR-0030/0031 与队列扩展；工作区先备份，保留所有已有 WIP。C01–C08 结论继续有效，ADR-0022 保持 Superseded；不复活第七次 B27 全量 retest 或已延期的多 Agent/批量/云部署。

### 13.1 复核范围与判定方法

先从愿景 00 §2、交互 01、主链 00b/00c/00d/02–06、08、ADR/contract/schema 进入，再对照 domain/foundation/quality、tech-stack 05/06/11、UI 41/43/44/46、AU/SU、产品旅程/里程碑和现有 quality 场景，追到真实 producer、消费点与原任务。设计库存为 166 份 Markdown、原 slices 为 213 份；这些是入口盘点规模，**不是宣称 379 份正文及所有代码已经逐行审完**。深核范围是下表列出的承重边界和明确开放承接；没有检查 Pencil 视觉布局，不据未找到模块就认定功能不存在。

按三种结果处理：已有任务缺排期入口→补原任务小节；设计/现役实现有独立闭环缺口→新 slice；已交付/明确延期/无当前消费者→保留历史或条件。功能实现、页面证据、真实模型行为与人工质量结论分别判断。排队仅代表该行具体下一步可推进，CP0 准备不能代签后续契约与资源条件。

### 13.2 新登记的四个承重任务

| 设计要求与真实场景 | 已核实证据及其边界 | 唯一执行来源与下一步 |
|---|---|---|
| 06/VS-00C/AU09：回到第 3 章创作，应按真实目标章选择适用记忆，而非全书已写到第 10 章 | 普通 recall 以最大已采纳 seq 定位置；CA02 `creative_facts/1` 未消费窗口/目标章，writer/evaluator 共用事实段。是静态接线缺口，未证明线上某次文本已错误；独立 revision 路径单列核查 | [B64](slices/B64-coordinate-aware-memory-consumption.md)：先验证目标/窗口/消费者反例，复用既有章身份与有效窗，不等 B54 时间线对象 |
| 阶段 1 loopback/Tauri：HTTP 与 WS 应执行明确来源边界 | CORS 前缀表达式会接受伪 localhost/127/tauri 后缀，prod WS `check_origin:false` 与连接入口需同批核对。已离线验证表达式，无网络攻击/产品利用证据；CORS 不等于认证 | [B65](slices/B65-local-http-websocket-origin-boundary.md)：核 dev/stage/release 与实际来源矩阵，再修精确来源和连接边界；新增鉴权另冻结 |
| 阶段 1 SQLite/Tauri：作者能备份并恢复工作区，正文导出不承担完整恢复 | 当前 ExportService/前端是 Markdown 导出，Tauri 注册未发现备份恢复消费者；运维/验收复制不能代替作者入口。每日/每章、敏感文件、恢复覆盖口径未冻结 | [B66 CP0](slices/B66-local-workspace-backup-restore.md#cp0-最小本地快照恢复契约准备)：先提交一致快照、范围、敏感文件、恢复目标/回滚与自动触发选项；CP1+ 仍需具体接受 |
| VS-00F/ADR-0026/生命周期：旧章改稿或删去出场后，脉络/审读应基于当前有效正文 | 纯 LedgerEntry 反例：最近 ch10→处理旧 ch3 后变 ch3→ch12 被判 STALLED；完整章/fragment、贡献撤回与持久原子性仍待完整链证明。不是数据库或页面复现 | [B67](slices/B67-revision-aware-ledger-maintenance.md)：先冻结旧贡献失效、重算/版本与作者裁决保护；不以 max(seq) 或单纯补 trace 替代完整一致性 |

四份新任务均有七问、真实消费者、CP 与完整验收后果；没有新增 schema、ADR 或产品代码。未知语义先做具体契约准备，只有发现实际缺口才选择最小实现机制。

### 13.3 回原任务补入的十一处可推进入口

| 遗漏类型与设计依据 | 原任务承接与边界 |
|---|---|
| VS-00F 分账状态/payload 与 schema/codegen，真实脉络 DTO 已消费但没有完整契约校验入口 | [VS00F-B06](slices/VS-00F-five-ledgers-three-state/trace-history.md#b06-分账契约与真实消费-checkpoint)：先区分领域信封与面板 DTO；B45 协同，不新建五账体系 |
| AU-15 已可做预注册/驱动设计，却被整个 CP4 blocked 隐藏 | [B42-PREP](slices/B42-model-behavior-evidence-tier/cp4.md#101-au-15-预注册与-driver-准备)：准备与真实运行分开，资源/产品接线不自动放行 |
| AU03 B1/B2/B3 空作品、仅背景和 fetcher 失败的完整证据 | [AU03-CONTEXT](slices/AU03-file-level-closure.md#当前上下文缺失与读取失败补验)：按 B27 当前语义重锚，不恢复 envelope |
| AU03 C3 / Journey B4 搜索命中消息定位/高亮 | [AU03-SEARCH](slices/AU03-file-level-closure.md#历史搜索命中定位与只读回看)：稳定 turn 身份、分页与只读/作品隔离 |
| AU08 C2–C4 当前已有四态和重试，但 FAILED/REBUILDING/恢复/no-write 未形成完整矩阵 | [AU08-REFRESH](slices/AU08-file-level-closure.md#阅读投影状态与失败恢复补验)：先核现有实现与旧内容口径，不造第二 projection job |
| AU10-D2 已有任务成功链，FAILED 仍缺实际页面证据 | [AU10-FAILED](slices/AU10-workbench-recovery-taskstate.md#failed-任务状态真实页面补验)：用已有导出消费者，不启动 B52 批量 |
| AU10 现役卡片/动作结果、未知/失效与跨状态消费仍有原 P1/P2 | [AU10-MATRIX](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对)：与 B43/B48/AU07/AU08 分责，不恢复退役卡型 |
| 06 §4.5 / AU09 CP2：角色演化已写入，不等于新会话真正召回 | [AU09-EVOLUTION](slices/AU09-memory-taxonomy-write-policy.md#cp2-角色演化记忆的真实召回)：复用 B64 窗口、主档案身份与真实 Why/请求证据；不包办新关系/时间线对象 |
| AU12-I1/I7 与 CA01：立项修订采纳后，works/档案/后续请求同源 | [AU12-WRITEBACK](slices/AU12-correction-intent-roundtrip.md#p2-立项修订的采纳落位与同源消费)：先字段/提案/版本契约，不将任意 world_setting 覆盖 works；已有三字段 skeleton 回写不足以代签 |
| AU09 已要求长期方向，类型/并存替换/废弃还缺可审阅材料 | [AU09-DIRECTION](slices/AU09-work-direction-memory-recall.md#6-当前契约与裁决材料准备)：准备独立可推进，父任务实施保持 blocked；旧类型建议不是新拍板 |
| SU04 仅正常冷启动/退出历史证据，设计要求失败/就绪/优雅退出生命周期 | [SU04-LIFECYCLE](slices/SU04-desktop-sidecar-packaging.md#现役故障与生命周期契约核对)：先核现役真实状态、迁移/端口/半解包失败与恢复；不被签名/跨平台条件遮住 |

此外补强 [B39 §4.1](slices/B39-evidence-seeking-authoring.md#41-求证不变量的-cp-与证据承接)：#20–#23 显式映射到 CP、场景 verifier、确定性 CI 与实模 tier，防止产品场景局部通过后漏掉工程门禁后果；此项不另增队列条目。00b/00c 的当前 VS-00K/#20–#23 口径校正为已接受设计、尚待实现，历史 Proposed 记录不机械改写。

### 13.4 优先级、去重与仍需条件的事项

B43 保持当前任务；新候选优先放 B65 的本机来源核对、B64/B67 的事实消费与派生正确性，随后与 B01/B45/B39 的既定主线衔接。五账/运行状态 schema 按真实消费者协同；旧体验补验、资料/方向契约与备份准备依次排入。唯一当前顺序见 [NEXT](NEXT.md)，不在本节复制活动状态表。

没有新建第二份 memory/trace/五账/求证架构；B57 提示注入、B58 作者批准与 B65 传输来源分责，B54 故事时间对象与 B64 章节有效窗分责，VS00F-TRACE 与 B67 派生值正确性分责。BIZ-01–06 已有收口证据，不能因 notes 索引陈旧重开；P1 的 100K 历史、后续 10 章 scoped 与 I10 人工盲评继续分证。

多 Agent/24x7、LongRunner 批量、P2 大规模长跑、完整时间线/风格对象/四门、外部搜索、durable 对账、Experience dismiss、未批准复活/合并、live vendor/OAuth、签名公证/跨平台与 stage 数据修复保留原条件。I10 仍按 C08=B 等 B39 首批真实样本；本轮不给任何条件项补签 PASS，不自动运行备份、模型或修复作者数据。

### 13.5 入口完整性与验证

- 补齐 `tasks/slices/README` 漏列的 17 份既有任务，均只增加导航角色，不改变其历史状态或自动重开实现；tasks、slices、v3 三层的 Markdown 文件逐项检查无漏列。slice 模板补回 Exploration 第七问，并将“写不出来就缩小 slice”校正为“先补设计，checkpoint 不缩小完整验收”。
- `node scripts/next_task_check.mjs --open` 通过：1 个当前任务、36 个候选，其中新增 4 个 slice 入口和 11 个既有任务入口；B39 的不变量矩阵不重复排期。`node --test scripts/next_task_check.test.mjs` 27/27 通过，检查器未在本轮修改。
- `mix run --no-start scripts/adr_trace.exs` 首次因沙箱 Mix.PubSub 本地 TCP 权限未执行；以所需权限重跑后 30/30 Accepted、338 refs、0 pending。它只证明引用可达，不证明运行时语义已正确。
- `bash scripts/gap_ledger.sh` 刷新后原 G/NEM/B 轨开放 ID 保持 20→20，无新增/丢失 ID；其中 B3 仅校准方向/演化/B64 的承接，余项保留。该计数不是项目全部任务数，也不会因为新增 B64–B67 自动关闭原差距。
- 新文件索引、文档差异新增链接/锚点、NEXT 来源与 `git diff --check` 通过；本轮证据落于 `artifacts/task-audit/2026-10-30-design/`。只有文档、任务和派生差距快照变更，纯表达式/纯函数探针按 B65/B67 的限制单独披露；未运行产品页面、真实模型或数据库操作，未新跑产品功能/静态扫描，也不将上一轮扫描结果冒充本轮产品验证。

## 14. 2026-10-30 逐文件设计承接核对

- 状态：**done（文件清单与主要承接关系核对完成；设计条款任务化仍不完整）**。
- 来源：作者询问“所有的设计文档是否都已经有对应的任务”。本节逐文件回答归属，补足 §4 历史分组统计与 §13 重点审计的证明范围；不把引用命中、存在同名任务或已有代码当作全条款覆盖。
- 范围：当前 `docs/design/` 的 **166 份 Markdown、38 份 JSON schema、1 份源原型，共 205 项**；10 张导出 PNG 是派生产物，由其源原型/导出索引解释，不逐图创建产品任务。没有逐帧审查 `.pen`，不据此作视觉实现判断。
- 证据：逐文件核对原文标题/章节/场景/余项/目录摘要与对应原任务，并复用 §13 的定向代码核对；机器清单与映射（`../artifacts/task-audit/2026-10-30-design-coverage/coverage.json`） 保留文件集合及分类，源文件指纹（`../artifacts/task-audit/2026-10-30-design-coverage/inventory.json`） 记录基线。下表是本日审计结果，不维护任务执行状态；进度与阻塞仍只回原任务读取。

> 后续登记（本节核对之后）：作者已要求将 schema 后续纳入队列；Experience Engine 已补 [B68 延期入口](slices/B68-experience-rule-governance.md)，见 §15。本节数字与机器映射保留为登记前的审计快照，不再据其中 gap=1 断言当前没有承接；41 项部分承接也不会因登记任务自动变成条款已闭环。

### 14.1 当前可以确认的结论

**尚不能认定所有设计要求都已有具体、完整的执行任务。** 每份文件都已纳入本次清单，但“主要范围有承接”只证明主题与已明确后果有接收方；它不表示所有字段、状态转换、消费者、失败恢复和验收条款都已逐条任务化，更不表示实现完成。

| 文件范围 | 主要范围有承接 | 部分承接 | 导航/约束/资产，无需独立产品任务 | 历史/被替代，有保留或后继 | 缺完整承接 | 合计 |
|---|---:|---:|---:|---:|---:|---:|
| Markdown 设计文档 | 82 | 28 | 40 | 15 | 1 | 166 |
| JSON schema | 24 | 13 | 0 | 1 | 0 | 38 |
| 源原型 | 0 | 0 | 1 | 0 | 0 | 1 |
| 总计 | 106 | 41 | 41 | 16 | 1 | 205 |

- **缺完整承接**：`domain/33-experience-engine.md`。VS-00F 仅登记 Engine 出现后的 dismiss 日志收编；B55 风格对象不能代替经验提炼、审阅、规则生命周期与后续消费的完整任务。它仍属既定延期方向，本次没有自动立项或启动引擎。
- **部分承接**包含两类：已找到具体未分配后果；或范围较宽、尚未逐字段/逐状态核清映射。两类都不能盖章完整覆盖，也不能直接解释为当前产品全部有缺陷。
- 已找到的具体缺项包括：桌面自动更新完整链；通用 schema versioning/自动 Ecto migration 草稿；telemetry opt-in/out、audit 加密与 sampling；AU13 D1 的体量 finding→补体量→规划消费→不再误终局 checkpoint。它们不能靠 B51 文档重定或主题相近的大任务代签。
- 其余待逐条映射的重点：MemoryScope/Retention/Mutation 等通用枚举生命周期、maintenance hook 全目录、所有上下文消费者的预算/省略规则、旧引导协议的保留/退役映射、生命周期各阶段转换。明确延期项继续延期；补映射时先判断保留、收窄、转交或条件登记，不按旧设计机械造无消费者能力。
- 因此应区分“文档已列入清单”“主要范围有承接”“全部适用条款有任务”“实现/验收完成”四个结论。166/166 文件列入清单不能表述为 166/166 功能已完整任务化。

### 14.2 逐文件映射

分类说明：主要范围有承接＝文件主题/当前已明确后果有原任务；部分承接＝仍有下列具体范围待分配或核清；导航/约束/资产＝由现有索引/工程检查/源资产流程消费，不强造独立产品任务；历史/被替代＝保留历史或明确后继；缺完整承接＝只有局部依赖/触发记录，未找到完整责任任务。表内任务链接是职责归属，不是完成证明。

#### 主链与入口（15 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [00-vision-and-engineering-roadmap.md](../docs/design/00-vision-and-engineering-roadmap.md) | 导航/约束/资产 | [B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B52-longrun-batch-draft](slices/B52-longrun-batch-draft.md)、[B53-p2-500k-milestone](slices/B53-p2-500k-milestone.md) | 愿景、分期与开工门槛由各切片消费，不需另建愿景实现任务。 仅列明确主线承接，不能据此声称所有愿景场景或后续里程碑已覆盖。 |
| [00a-reading-map.md](../docs/design/00a-reading-map.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 按角色导航与阅读顺序，是设计入口。 目录可达不等于被链接文件的条款已有实现任务；旧阶段标签需随原文解释。 |
| [00b-end-to-end-dialogue-flow.md](../docs/design/00b-end-to-end-dialogue-flow.md) | 主要范围有承接 | [B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 输入、判断、执行、作者回传与裁决同源分别有现役任务承接。 owned表示主链主题有承接任务；旧示例与ADR-0031的逐出口对齐仍待B43。 |
| [00c-state-and-contract-atlas.md](../docs/design/00c-state-and-contract-atlas.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 对象、状态、契约、ADR与切片索引，不是独立实现计划。 索引列出的任务不证明每个不变量已落地；不得把导航覆盖当条款覆盖。 |
| [00d-runtime-architecture.md](../docs/design/00d-runtime-architecture.md) | 部分承接 | [UA01-unified-agent-run-mainchain-closure](slices/UA01-unified-agent-run-mainchain-closure.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B50-multi-agent-current-boundary](slices/B50-multi-agent-current-boundary.md)、[SU04-desktop-sidecar-packaging](slices/SU04-desktop-sidecar-packaging.md) | 统一运行时、裁决、桌面进程及多Agent边界已有分别承接。 控制面/数据面/恢复/横切组件未逐格映射；多Agent当前延期，不是runtime全覆盖。 |
| [01-user-llm-workbench-interaction-model.md](../docs/design/01-user-llm-workbench-interaction-model.md) | 主要范围有承接 | [B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[AU11-creative-partner-conversational-voice](slices/AU11-creative-partner-conversational-voice.md) | 对话优先、模型创作伙伴、执行权及作者可见反馈有明确主链与体验任务。 伙伴口吻尚有体验后续；旧form_frame实现建议不能直接恢复，owned不代表体验通过。 |
| [02-dialogue-frame-and-micro-plan.md](../docs/design/02-dialogue-frame-and-micro-plan.md) | 主要范围有承接 | [2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B49-core-semantics-and-adr-review](slices/B49-core-semantics-and-adr-review.md) | 真实来源、逐步计划与统一裁决、schema兼容已由ADR-0031承接到原任务。 历史草案字段不逐项强补；设计接受与运行时实现分开。 |
| [03-capability-toolbox-contract.md](../docs/design/03-capability-toolbox-contract.md) | 部分承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B57-sec-injection-boundary](slices/B57-sec-injection-boundary.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B13B-adr-enforcement-reconciliation](slices/B13B-adr-enforcement-reconciliation.md) | 分层输出校验、探索证据、权限对抗与历史ADR差距有承接任务。 registry字段、版本与工具错误/trace全矩阵未逐字段挂接；不能由B45泛称全包覆盖。 |
| [04-execution-orchestrator.md](../docs/design/04-execution-orchestrator.md) | 主要范围有承接 | [GATE-ORDER-CLOSURE-execution-gate-order-12](slices/GATE-ORDER-CLOSURE-execution-gate-order-12.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B58-human-approval-policy-unification](slices/B58-human-approval-policy-unification.md) | 门序、逐回合裁决、幂等阻断与批准审计均有明确完整范围。 已有allow证据不代签blocked，后续统一裁决与真实页面矩阵仍待实施。 |
| [04a-planning-and-long-run.md](../docs/design/04a-planning-and-long-run.md) | 主要范围有承接 | [B52-longrun-batch-draft](slices/B52-longrun-batch-draft.md)、[UA01-CP5-durable-agent-run-resume](slices/UA01-CP5-durable-agent-run-resume.md)、[AU10-workbench-recovery-taskstate](slices/AU10-workbench-recovery-taskstate.md) | durable恢复、作者任务状态与批量初稿差距均有明确任务。 B52仅条件触发；已有导出和AgentRun恢复不证明批量创作已实现。 |
| [05-turn-behavior-and-state-model.md](../docs/design/05-turn-behavior-and-state-model.md) | 主要范围有承接 | [AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 行为绑定/历史/恢复与统一裁决状态映射有现役承接。 旧NextAction等按ADR-0031收敛；非预算await与S4仍须实际消费者触发。 |
| [06-memory-context-and-trace.md](../docs/design/06-memory-context-and-trace.md) | 部分承接 | [B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md)、[VS-00F-five-ledgers-three-state · 小节](slices/VS-00F-five-ledgers-three-state/trace-history.md#维护-statetrace-后续-checkpoint)、[AU09-work-direction-memory-recall](slices/AU09-work-direction-memory-recall.md) | 记忆窗口、求证、回放、维护trace与长期方向分别有承接任务。 存储分层/遗忘保留、全量省略说明与每类MemoryTrace条款未逐条完成映射。 |
| [07-workbench-ui-contract.md](../docs/design/07-workbench-ui-contract.md) | 部分承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[DS02-adoption-status-canonicalization](slices/DS02-adoption-status-canonicalization.md)、[AU10-file-level-closure](slices/AU10-file-level-closure.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md) | 决策面、采纳动作、卡片矩阵和持久待处理入口有明确任务。 旧卡集合及每个状态/流式/回传组合尚未逐条核对到现役消费者。 |
| [08-novel-element-model.md](../docs/design/08-novel-element-model.md) | 部分承接 | [B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B54-continuity-time-and-state](slices/B54-continuity-time-and-state.md) | 卷、账本、事实补全、通用求证与时间线方向有具体承接任务。 NEM-GAP-02及E24/E26/E28–E30仍按真实动作触发，未有逐要素实施任务。 |
| [README.md](../docs/design/README.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 设计唯一真源、吸取原则与目录入口。 它证明组织规则和导航，不代替各设计条款任务映射。 |

#### 领域设计（12 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [domain/20-novel-domain-overview.md](../docs/design/domain/20-novel-domain-overview.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 领域边界、对象分组和生命周期总览，具体能力下沉各领域设计与切片。 全生命周期愿景不能由总览自动变成已排任务；本项无独立功能承接任务。 |
| [domain/21-novel-object-model.md](../docs/design/domain/21-novel-object-model.md) | 部分承接 | [B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[B29-existing-character-role-revision](slices/B29-existing-character-role-revision.md)、[B54-continuity-time-and-state](slices/B54-continuity-time-and-state.md)、[B55-style-objects-and-consumption](slices/B55-style-objects-and-consumption.md) | 卷章、角色身份、连续性与风格对象各有局部承接。 地点/势力/道具及完整对象生命周期未逐对象定位；无真实消费者不因设计有名就建表。 |
| [domain/22-continuity-model.md](../docs/design/domain/22-continuity-model.md) | 主要范围有承接 | [B54-continuity-time-and-state](slices/B54-continuity-time-and-state.md)、[B56-quality-maintenance-gates](slices/B56-quality-maintenance-gates.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 时间/状态读模型、连续性门、摘要状态和修订后派生一致性有明确承接。 时间对象和部分质量门仍deferred；owned不表示事件/快照已存在或全文字段已冻结。 |
| [domain/23-style-and-author-intent.md](../docs/design/domain/23-style-and-author-intent.md) | 主要范围有承接 | [B55-style-objects-and-consumption](slices/B55-style-objects-and-consumption.md)、[CA02-writing-facts-context](slices/CA02-writing-facts-context.md)、[AU09-work-direction-memory-recall](slices/AU09-work-direction-memory-recall.md) | 样本/偏好/brief/反馈补丁由B55明确承接，现有CA02和长期方向另有原任务。 B55待真实编辑/版本消费者；多方向生命周期仍待具体契约裁决。 |
| [domain/24-novel-intent-catalog.md](../docs/design/domain/24-novel-intent-catalog.md) | 导航/约束/资产 | [B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B34-author-intent-corpus-validation](slices/B34-author-intent-corpus-validation.md) | 是动作族词汇与职责边界，供语义主链和真实意图语料验证消费。 不是Router分类表；13个意图族的全部能力未逐项证明已有任务或已实现。 |
| [domain/25-maintenance-hooks.md](../docs/design/domain/25-maintenance-hooks.md) | 部分承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md)、[B54-continuity-time-and-state](slices/B54-continuity-time-and-state.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 摘要/账面维护与修订失效已有承接任务；时间维护方向归B54。 完整hook目录、trigger/validator/聚合/重试与低风险策略没有逐hook任务映射。 |
| [domain/26-context-assembly-policy.md](../docs/design/domain/26-context-assembly-policy.md) | 部分承接 | [CA01-planning-context-completion](slices/CA01-planning-context-completion.md)、[CA02-writing-facts-context](slices/CA02-writing-facts-context.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md) | 规划/写作消费、求证和目标有效性有明确承接任务。 Reader/Maintenance/Replay等全部消费者的预算、省略、解释与失效规则未逐格核对。 |
| [domain/27-reading-projection.md](../docs/design/domain/27-reading-projection.md) | 主要范围有承接 | [AU08-file-level-closure](slices/AU08-file-level-closure.md)、[B28-whole-chapter-revision](slices/B28-whole-chapter-revision.md)、[P1-word-count-audit](slices/P1-word-count-audit.md) | 阅读投影来源、刷新失败恢复与阅读审计有对应原任务。 owned不表示reader_recap全字段落地；当前四态须沿AU08真实页面补验。 |
| [domain/28-authoring-lifecycle.md](../docs/design/domain/28-authoring-lifecycle.md) | 部分承接 | [AU12-correction-intent-roundtrip](slices/AU12-correction-intent-roundtrip.md)、[B28-whole-chapter-revision](slices/B28-whole-chapter-revision.md)、[B52-longrun-batch-draft](slices/B52-longrun-batch-draft.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 立项修订、正文改稿、批量和维护一致性分别有承接。 五阶段间全部回退/主导态/推荐模式与done判据未形成逐转换任务矩阵。 |
| [domain/33-experience-engine.md](../docs/design/domain/33-experience-engine.md) | 缺完整承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 仅有dismiss日志在Engine出现后的条件收编；未发现经验提炼/审阅/规则生命周期的完整承接任务。 当前明确延期，不能把VS-00F或B55泛挂成整个Engine已覆盖，也不据此自动启动引擎。 |
| [domain/34-novel-element-field-priority.md](../docs/design/domain/34-novel-element-field-priority.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 字段结构化优先级、对象落位和治理约束，随真实消费切片采用。 该规则不是为全字段建表的任务；逐字段覆盖仍须看08及实际对象承接任务。 |
| [domain/README.md](../docs/design/domain/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 领域设计目录索引。 列出文件不意味着所有领域条款均已分配任务。 |

#### 基础契约（6 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [foundation/00e-architecture.md](../docs/design/foundation/00e-architecture.md) | 历史/被替代 | [UA01-unified-agent-run-mainchain-closure](slices/UA01-unified-agent-run-mainchain-closure.md)、[B50-multi-agent-current-boundary](slices/B50-multi-agent-current-boundary.md) | 原文明确Router-first部分superseded；现运行时与多Agent取舍已有后续。 只保留横切/部署参照；未逐项证明全部历史组件仍应实现。 |
| [foundation/08-provider-abstraction.md](../docs/design/foundation/08-provider-abstraction.md) | 部分承接 | [UA01-provider-execution-stream-unification](slices/UA01-provider-execution-stream-unification.md)、[B22-provider-liveness-and-budget-policy](slices/B22-provider-liveness-and-budget-policy.md)、[UA01-dynamic-agent-run-budget](slices/UA01-dynamic-agent-run-budget.md)、[SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini](slices/SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini.md) | 统一Provider执行、liveness、run预算和vendor矩阵有承接任务。 全接口/事件/错误/取消/选择策略未逐字段映射；live凭据及数小时后台通知不能外推完成。 |
| [foundation/09-observability-and-audit.md](../docs/design/foundation/09-observability-and-audit.md) | 部分承接 | [VS-10-observability-spine](slices/v3/VS-10-observability-spine.md)、[UA01-provider-execution-stream-unification · 小节](slices/UA01-provider-execution-stream-unification.md#10-b13-运行失败日志关联)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md) | 三源关联日志、失败链和回放解释有明确承接任务。 Metrics全集、Retention分级/删除、全审计事件生命周期尚未逐项挂接任务。 |
| [foundation/10-security-and-budget.md](../docs/design/foundation/10-security-and-budget.md) | 部分承接 | [B57-sec-injection-boundary](slices/B57-sec-injection-boundary.md)、[B58-human-approval-policy-unification](slices/B58-human-approval-policy-unification.md)、[B65-local-http-websocket-origin-boundary](slices/B65-local-http-websocket-origin-boundary.md)、[UA01-dynamic-agent-run-budget](slices/UA01-dynamic-agent-run-budget.md)、[B50-multi-agent-current-boundary](slices/B50-multi-agent-current-boundary.md) | 注入、批准、入口来源与run预算有任务，多Agent继承当前延期。 authority各scope、写限、父子/跨任务消耗与escalation全矩阵未逐条对应。 |
| [foundation/30-contract-glossary.md](../docs/design/foundation/30-contract-glossary.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 命名/字段/状态词汇约束，B51核canonical引用，B45核实际契约。 术语存在不表示相应对象已实现；不将全词汇自动转成新字段任务。 |
| [foundation/README.md](../docs/design/foundation/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 基础契约目录索引。 索引本身没有独立产品实现任务。 |

#### 质量设计（3 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [quality/31-novel-quality-gates.md](../docs/design/quality/31-novel-quality-gates.md) | 部分承接 | [B56-quality-maintenance-gates](slices/B56-quality-maintenance-gates.md)、[P1-prose-quality-evidence-and-scoped-revision](slices/P1-prose-quality-evidence-and-scoped-revision.md)、[CA02-writing-facts-context](slices/CA02-writing-facts-context.md) | 正文质量/evaluator与四个阶段性延期门有明确承接任务。 跨章疲劳、全部门术语与validator目录、运行钩子未逐门核对；I10不由工程通过代签。 |
| [quality/32-human-approval-policy.md](../docs/design/quality/32-human-approval-policy.md) | 主要范围有承接 | [B58-human-approval-policy-unification](slices/B58-human-approval-policy-unification.md)、[AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md) | B58明确承接批准语义、receipt/trace与风险矩阵，现有确认链由AU04-AU06维护。 先证明现有事实不足再加实体；新自动采纳策略并未因挂接任务而被接受。 |
| [quality/README.md](../docs/design/quality/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 区分质量设计、运行体系、证据和长期处置台账的索引。 不是质量门功能实现或验收状态来源。 |

#### ADR（32 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [adr/ADR-0001-dialogue-frame-v3.md](../docs/design/adr/ADR-0001-dialogue-frame-v3.md) | 主要范围有承接 | [2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 普通回复来源、frame语义与真实绑定分别承接。 Accepted不表示新统一裁决及完整语义校验已实现。 |
| [adr/ADR-0002-micro-plan-v3.md](../docs/design/adr/ADR-0002-micro-plan-v3.md) | 主要范围有承接 | [2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md) | 逐步MicroPlan、绑定及旧primary语义由现行任务承接。 总体AgentPlan保留；旧字段清理须核消费者。 |
| [adr/ADR-0003-planner-authority-boundary.md](../docs/design/adr/ADR-0003-planner-authority-boundary.md) | 主要范围有承接 | [2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | Planner越权、registry与真实来源校验有完整承接。 未把关键词扫描或局部合法结构当完整语义证明。 |
| [adr/ADR-0004-orchestrator-decision-v3.md](../docs/design/adr/ADR-0004-orchestrator-decision-v3.md) | 主要范围有承接 | [B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 所有回合统一裁决及trace/wire/回放同源由B43/B45承接。 R2=A；原trace-only偏差不是最终目标。 |
| [adr/ADR-0005-execution-gate-order-v3.md](../docs/design/adr/ADR-0005-execution-gate-order-v3.md) | 主要范围有承接 | [GATE-ORDER-CLOSURE-execution-gate-order-12](slices/GATE-ORDER-CLOSURE-execution-gate-order-12.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 十二门已有原任务；幂等输入、行为/slot及blocked残余归B43。 无消费者的泛化policy规则不自动实施。 |
| [adr/ADR-0006-turn-phase-status-v3.md](../docs/design/adr/ADR-0006-turn-phase-status-v3.md) | 主要范围有承接 | [B13B-adr-enforcement-reconciliation](slices/B13B-adr-enforcement-reconciliation.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | dialogue与failed_recoverable历史修复、现役状态映射有归属。 旧枚举兼容仍需B45逐项核对。 |
| [adr/ADR-0007-next-action-available-action-v3.md](../docs/design/adr/ADR-0007-next-action-available-action-v3.md) | 主要范围有承接 | [B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md) | 现役动作、旧next_action退役兼容和恢复面分别承接。 不恢复无消费者的旧动作集。 |
| [adr/ADR-0008-behavior-state-v3.md](../docs/design/adr/ADR-0008-behavior-state-v3.md) | 主要范围有承接 | [BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY](slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md)、[AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | supersede、终态历史及关闭裁决出口有承接。 VS-03关闭权偏差保留条件；新统一裁决须核对。 |
| [adr/ADR-0009-confirmation-binding-v3.md](../docs/design/adr/ADR-0009-confirmation-binding-v3.md) | 主要范围有承接 | [AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY](slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 确认绑定、幂等及真实open behavior复核有承接。 binding强一致的历史触发条件未被自动解除。 |
| [adr/ADR-0010-state-adoption-boundary-v3.md](../docs/design/adr/ADR-0010-state-adoption-boundary-v3.md) | 主要范围有承接 | [Q1CB-ADOPTION-TRANSITION-ENFORCEMENT](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md) | 采纳边界、失败回执、持久转换及待处理恢复有归属。 选择不等于采纳；新恢复能力仍待验收。 |
| [adr/ADR-0011-toolbox-registry-v3.md](../docs/design/adr/ADR-0011-toolbox-registry-v3.md) | 主要范围有承接 | [VS-02-tool-request-result-trace-loop](slices/v3/VS-02-tool-request-result-trace-loop.md)、[B13B-adr-enforcement-reconciliation](slices/B13B-adr-enforcement-reconciliation.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | registry生命周期与Tool契约治理有现役及历史承接任务。 deprecated旧登记与当前证据仍须沿原任务核对。 |
| [adr/ADR-0012-tool-request-result-v3.md](../docs/design/adr/ADR-0012-tool-request-result-v3.md) | 主要范围有承接 | [VS-02-tool-request-result-trace-loop](slices/v3/VS-02-tool-request-result-trace-loop.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 请求/结果来源与R6分层输出校验由VS-02/B45承接。 opaque不免检；不制造不存在的请求对象。 |
| [adr/ADR-0013-decision-trace-v3.md](../docs/design/adr/ADR-0013-decision-trace-v3.md) | 主要范围有承接 | [VS-02-tool-request-result-trace-loop](slices/v3/VS-02-tool-request-result-trace-loop.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[AU07-trace-replay-integrity · 小节](slices/AU07-trace-replay-integrity.md#p1-消费者与余项核对) | DecisionTrace链、统一裁决同源和深回放有归属。 文件归属不代表新旧全部trace矩阵已验证。 |
| [adr/ADR-0014-trace-redaction-v3.md](../docs/design/adr/ADR-0014-trace-redaction-v3.md) | 主要范围有承接 | [AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md)、[AU10-file-level-closure · 小节](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对)、[SU01-api-key-secret-redaction](slices/SU01-api-key-secret-redaction.md) | 作者/开发者可见性与trace脱敏由回放及UI任务承接。 不同类型trace的P1矩阵仍开放。 |
| [adr/ADR-0015-turn-result-view-model-v3.md](../docs/design/adr/ADR-0015-turn-result-view-model-v3.md) | 主要范围有承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[AU10-file-level-closure · 小节](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对) | 现役TurnResult、决策面schema与前端动作消费有归属。 ViewModel是设计名；不新造同义envelope。 |
| [adr/ADR-0016-projection-hint-ui-v3.md](../docs/design/adr/ADR-0016-projection-hint-ui-v3.md) | 主要范围有承接 | [P1-chapter-adoption-reading](slices/P1-chapter-adoption-reading.md)、[AU08-file-level-closure · 小节](slices/AU08-file-level-closure.md#阅读投影状态与失败恢复补验)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 采纳投影提示和阅读失败/恢复由已有任务承接。 域struct未接线是已记录偏差，不自动补空对象。 |
| [adr/ADR-0017-replay-report-v3.md](../docs/design/adr/ADR-0017-replay-report-v3.md) | 主要范围有承接 | [VS-06-trace-summary-replay-explanation](slices/v3/VS-06-trace-summary-replay-explanation.md)、[AU07-trace-replay-integrity · 小节](slices/AU07-trace-replay-integrity.md#p1-消费者与余项核对)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 结构回放、partial与求证观察增量已有原承接任务。 LLM辅助解释不默认开启；回放不重调模型。 |
| [adr/ADR-0018-business-log-schema-v3.md](../docs/design/adr/ADR-0018-business-log-schema-v3.md) | 主要范围有承接 | [B13B-adr-enforcement-reconciliation](slices/B13B-adr-enforcement-reconciliation.md)、[UA01-provider-execution-stream-unification · 小节](slices/UA01-provider-execution-stream-unification.md#10-b13-运行失败日志关联) | 日志噪声历史门禁及失败turn/三源关联有承接。 关联残余未由整场景噪声兜底关闭。 |
| [adr/ADR-0019-adoption-status-transition-v3.md](../docs/design/adr/ADR-0019-adoption-status-transition-v3.md) | 主要范围有承接 | [Q1CB-ADOPTION-TRANSITION-ENFORCEMENT](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md) | 采纳七态转换和相邻仓储强制有明确任务。 复活/unarchive仍是条件项，不因矩阵许可自动开启。 |
| [adr/ADR-0020-prose-quality-finding-and-revision-candidate-boundary-v3.md](../docs/design/adr/ADR-0020-prose-quality-finding-and-revision-candidate-boundary-v3.md) | 主要范围有承接 | [P1-prose-quality-evidence-and-scoped-revision](slices/P1-prose-quality-evidence-and-scoped-revision.md)、[B36-localized-revision-algorithm](slices/B36-localized-revision-algorithm.md)、[VS00D-G-GAP-RECONCILIATION · 小节](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排) | 质量发现、局部修订及人工文学评价分别有承接。 工程PASS不代签I10；人工评审按C08=B延期。 |
| [adr/ADR-0021-agent-run-and-turn-boundary-v3.md](../docs/design/adr/ADR-0021-agent-run-and-turn-boundary-v3.md) | 主要范围有承接 | [UA01-unified-agent-run-mainchain-closure](slices/UA01-unified-agent-run-mainchain-closure.md)、[UA01-CP5-durable-agent-run-resume](slices/UA01-CP5-durable-agent-run-resume.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 有界/持久运行、作者输入绑定及求证扩展有归属。 运行时历史完成不代表后续所有profile均验收。 |
| [adr/ADR-0022-agentic-loop-plan-reasoning-authorship-v3.md](../docs/design/adr/ADR-0022-agentic-loop-plan-reasoning-authorship-v3.md) | 历史/被替代 | [B49-core-semantics-and-adr-review](slices/B49-core-semantics-and-adr-review.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md) | 已被ADR-0031取代；有效逐步执行与N-NARR仍有承接。 保留历史正文；不得恢复旧两段式或旧primary要求。 |
| [adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md](../docs/design/adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md) | 主要范围有承接 | [UA01-agentic-loop-plan-driven-execution](slices/UA01-agentic-loop-plan-driven-execution.md)、[UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B40-judgment-era-acceptance-reanchor](slices/B40-judgment-era-acceptance-reanchor.md) | 计划机械游标、重规划及判断纪元验收由原任务承接。 旧调用计数是历史；按B26当前协议复核。 |
| [adr/ADR-0024-decision-surface-registry-v3.md](../docs/design/adr/ADR-0024-decision-surface-registry-v3.md) | 主要范围有承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md)、[AU10-file-level-closure · 小节](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对)、[AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md) | 决策面注册、schema、恢复和UI消费有明确承接任务。 S4、非预算等待及新卡型按原条件，不整包解锁。 |
| [adr/ADR-0025-judgment-driven-interactive-loop-v3.md](../docs/design/adr/ADR-0025-judgment-driven-interactive-loop-v3.md) | 主要范围有承接 | [UA01-judgment-driven-loop](slices/UA01-judgment-driven-loop.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 单调用交互、作者问题和内部求证有承接。 外部探索仍按原CP6网络授权与消费者触发。 |
| [adr/ADR-0026-five-ledgers-three-state-reconciliation-v3.md](../docs/design/adr/ADR-0026-five-ledgers-three-state-reconciliation-v3.md) | 主要范围有承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md)、[VS00F-information-ledger](slices/VS00F-information-ledger.md) | 五账、信息账、维护trace/契约和修订重算已分责。 durable定期对账与Experience收编仍条件触发。 |
| [adr/ADR-0027-author-obligation-state-v3.md](../docs/design/adr/ADR-0027-author-obligation-state-v3.md) | 主要范围有承接 | [Q3D-message-outcome-roundtrip](slices/Q3D-message-outcome-roundtrip.md)、[Q3C-author-content-materialization](slices/Q3C-author-content-materialization.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md) | 输入记录、处置结果与跨轮作者来源已分配原任务。 不恢复未接受的第六账；索引旧未实施摘要不可作状态。 |
| [adr/ADR-0028-volume-structure-and-open-volume-action-v3.md](../docs/design/adr/ADR-0028-volume-structure-and-open-volume-action-v3.md) | 主要范围有承接 | [B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[R10R11-VOLUME-DEBT-SCENARIO](slices/R10R11-VOLUME-DEBT-SCENARIO.md)、[CA04-carry-gap-closure · 小节](slices/CA04-carry-gap-closure.md#7-b15-卷蓝图增量回归)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 卷蓝图/开卷历史交付及携带回归、design_ref尾项有归属。 卷编辑及design_ref接线保留原条件。 |
| [adr/ADR-0029-prose-formatting-plan-v3.md](../docs/design/adr/ADR-0029-prose-formatting-plan-v3.md) | 主要范围有承接 | [B28-whole-chapter-revision](slices/B28-whole-chapter-revision.md) | 分段计划、确定性应用及整章修订由B28承接。 原生48项单批未重跑；stage修复须单独授权。 |
| [adr/ADR-0030-evidence-seeking-authoring-v3.md](../docs/design/adr/ADR-0030-evidence-seeking-authoring-v3.md) | 主要范围有承接 | [B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B42-model-behavior-evidence-tier](slices/B42-model-behavior-evidence-tier.md)、[VS00D-G-GAP-RECONCILIATION · 小节](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排) | 求证产品、证据预注册和人工评价分别有承接任务。 设计接受不表示实现；CI与实模后果在CP矩阵保留。 |
| [adr/ADR-0031-core-chain-semantics-narrowing-v3.md](../docs/design/adr/ADR-0031-core-chain-semantics-narrowing-v3.md) | 主要范围有承接 | [B49-core-semantics-and-adr-review](slices/B49-core-semantics-and-adr-review.md)、[2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 语义接受与来源、统一裁决、输出/兼容执行明确分责。 R2=A保留；新行为尚待实现与真实页面证明。 |
| [adr/README.md](../docs/design/adr/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | ADR状态、冻结、索引与追溯规则入口。 索引不等于实现证明，无需另建产品slice。 |

#### Contract packs（21 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [contracts/README.md](../docs/design/contracts/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 契约目录、冻结前输入与实施入口索引。 条目摘要不是契约已实现或整包授权。 |
| [contracts/UA-01-unified-agent-run-loop-contract-pack.md](../docs/design/contracts/UA-01-unified-agent-run-loop-contract-pack.md) | 部分承接 | [UA01-unified-agent-run-mainchain-closure](slices/UA01-unified-agent-run-mainchain-closure.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md) | 运行、问题、绑定与求证均有承接任务。 长篇历史协议/全部profile断言未逐条核清现役映射。 |
| [contracts/VS-00-reply-only-contract-pack.md](../docs/design/contracts/VS-00-reply-only-contract-pack.md) | 主要范围有承接 | [VS-00-reply-only-dialogue-frame-turn-result-trace](slices/v3/VS-00-reply-only-dialogue-frame-turn-result-trace.md)、[2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 普通回复frame/trace与新增统一裁决有原承接。 旧draft字段须按ADR-0031/当前wire解释。 |
| [contracts/VS-00A-creative-exploration-contract-pack.md](../docs/design/contracts/VS-00A-creative-exploration-contract-pack.md) | 主要范围有承接 | [VS-00A-creative-exploration-loop](slices/v3/VS-00A-creative-exploration-loop.md)、[AU02-file-level-closure](slices/AU02-file-level-closure.md)、[B40-judgment-era-acceptance-reanchor · 小节](slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料) | 创意探索、方向候选及失败恢复有原承接任务。 不把方向探索等同作品求证；旧固定fallback已裁退役。 |
| [contracts/VS-00B-dialogue-context-grounding-contract-pack.md](../docs/design/contracts/VS-00B-dialogue-context-grounding-contract-pack.md) | 主要范围有承接 | [VS-00B-dialogue-context-grounding](slices/v3/VS-00B-dialogue-context-grounding.md)、[AU03-file-level-closure](slices/AU03-file-level-closure.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 对话上下文来源、缺失诚实与求证后续有归属。 原延后排序/打包由VS-00C体系承接。 |
| [contracts/VS-00C-creative-context-assembly-contract-pack.md](../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md) | 部分承接 | [VS-00C-creative-context-assembly](slices/v3/VS-00C-creative-context-assembly.md)、[CA03-carry-selection-registry](slices/CA03-carry-selection-registry.md)、[B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 原组装、窗口修复及固定携带迁移已有承接任务。 全字段预算/省略策略与当前各flow尚未逐项核清。 |
| [contracts/VS-00D-ai-guided-authoring-contract-pack.md](../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md) | 部分承接 | [B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 三层消息、全调用点语义与求证由现有主线承接。 G1–G7旧envelope表述与新语义尚未逐条闭合。 |
| [contracts/VS-00E-prose-execution-quality-contract-pack.md](../docs/design/contracts/VS-00E-prose-execution-quality-contract-pack.md) | 主要范围有承接 | [P1-prose-quality-evidence-and-scoped-revision](slices/P1-prose-quality-evidence-and-scoped-revision.md)、[B11C-scene-craft-completion](slices/B11C-scene-craft-completion.md)、[B11D-quality-field-granularity](slices/B11D-quality-field-granularity.md)、[WR01-chapter-mission-pre-writing-reasoning](slices/WR01-chapter-mission-pre-writing-reasoning.md)、[VS00D-G-GAP-RECONCILIATION · 小节](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排) | 正文/质量/场级归因/使命与人工评价有分项任务。 多场替换等按B28/B36条件；文学收益未代签。 |
| [contracts/VS-00F-five-ledgers-three-state-contract-pack.md](../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md) | 主要范围有承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md)、[VS00F-information-ledger](slices/VS00F-information-ledger.md) | 五账、分账契约、StateTrace及修订后重算有承接任务。 R2、durable与Experience仍按原条件。 |
| [contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md](../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md) | 部分承接 | [VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md)、[P1-prose-companion-artifacts](slices/P1-prose-companion-artifacts.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 盘点、暂定设定与求证富化有主承接。 works级假定/触发C等全部冻结条款未逐项映射完成。 |
| [contracts/VS-00H-system-identity-message-contract-pack.md](../docs/design/contracts/VS-00H-system-identity-message-contract-pack.md) | 主要范围有承接 | [UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md)、[UA01-provider-execution-stream-unification](slices/UA01-provider-execution-stream-unification.md) | 系统身份唯一注入、provider适配与身份引用有承接。 developer显式身份展示依真实消费者。 |
| [contracts/VS-00I-prompt-prefix-stability-contract-pack.md](../docs/design/contracts/VS-00I-prompt-prefix-stability-contract-pack.md) | 主要范围有承接 | [UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[UA01-provider-execution-stream-unification](slices/UA01-provider-execution-stream-unification.md) | 前缀、单调用迁移与逐vendor缓存增量有归属。 跨vendor实模需凭据/窗口，不能外推局部命中率。 |
| [contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md](../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md) | 主要范围有承接 | [B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[AU08-volume-structured-planning](slices/AU08-volume-structured-planning.md)、[CA04-carry-gap-closure · 小节](slices/CA04-carry-gap-closure.md#7-b15-卷蓝图增量回归)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 卷容器、蓝图、开卷、携带与账面尾项有承接。 arc对象/卷编辑/记忆卷归属不在已关闭范围。 |
| [contracts/VS-00K-evidence-seeking-authoring-contract-pack.md](../docs/design/contracts/VS-00K-evidence-seeking-authoring-contract-pack.md) | 主要范围有承接 | [B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B42-model-behavior-evidence-tier](slices/B42-model-behavior-evidence-tier.md) | Base/观察/引用/恢复及证据/CI后果已映射CP。 产品未完成；字段全集与预算数值未预先冻结。 |
| [contracts/VS-01-execution-authority-contract-pack.md](../docs/design/contracts/VS-01-execution-authority-contract-pack.md) | 主要范围有承接 | [VS-01-micro-plan-downgrade-confirmation](slices/v3/VS-01-micro-plan-downgrade-confirmation.md)、[2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 执行建议、权限门与裁决真实链有原承接。 旧多步MicroPlan验收不能复活；保留历史兼容。 |
| [contracts/VS-02-tool-provenance-contract-pack.md](../docs/design/contracts/VS-02-tool-provenance-contract-pack.md) | 主要范围有承接 | [VS-02-tool-request-result-trace-loop](slices/v3/VS-02-tool-request-result-trace-loop.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[AU07-trace-replay-integrity · 小节](slices/AU07-trace-replay-integrity.md#p1-消费者与余项核对) | 工具registry/请求结果契约与来源回放有承接任务。 只读输出校验仍待R6落实，opaque不免检。 |
| [contracts/VS-02A-tentative-creative-artifact-contract-pack.md](../docs/design/contracts/VS-02A-tentative-creative-artifact-contract-pack.md) | 主要范围有承接 | [VS-02A-tentative-creative-artifact](slices/v3/VS-02A-tentative-creative-artifact.md)、[P1-prose-companion-artifacts](slices/P1-prose-companion-artifacts.md)、[B28-whole-chapter-revision](slices/B28-whole-chapter-revision.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md) | 暂定产物、伴生产物、格式计划与持久待处理有承接。 不把未采纳内容当canon或把局部交付当全闭环。 |
| [contracts/VS-03-behavior-lifecycle-contract-pack.md](../docs/design/contracts/VS-03-behavior-lifecycle-contract-pack.md) | 部分承接 | [AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY](slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md) | 现役确认、关闭与恢复已有任务。 draft关闭权/强绑定偏差及S4尚需按触发核定。 |
| [contracts/VS-04-adoption-boundary-contract-pack.md](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md) | 主要范围有承接 | [VS-04-candidate-selection-adoption-boundary](slices/v3/VS-04-candidate-selection-adoption-boundary.md)、[Q1CB-ADOPTION-TRANSITION-ENFORCEMENT](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md)、[B28-whole-chapter-revision](slices/B28-whole-chapter-revision.md) | 选择、采纳、转换、格式与跨会话恢复分责。 旧候选操作与新对象落位须按现役契约，不扩写canon。 |
| [contracts/VS-05-ui-roundtrip-contract-pack.md](../docs/design/contracts/VS-05-ui-roundtrip-contract-pack.md) | 主要范围有承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[AU10-file-level-closure · 小节](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对)、[AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md) | 决策面、动作往返、卡片降级与脱敏有承接。 已退役卡型不恢复；完整矩阵仍待核验。 |
| [contracts/VS-06-replay-surface-contract-pack.md](../docs/design/contracts/VS-06-replay-surface-contract-pack.md) | 主要范围有承接 | [VS-06-trace-summary-replay-explanation](slices/v3/VS-06-trace-summary-replay-explanation.md)、[AU07-trace-replay-integrity · 小节](slices/AU07-trace-replay-integrity.md#p1-消费者与余项核对)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 结构回放六问、权限与求证增量有承接任务。 不将LLM解释或当前目录补写为历史证据。 |

#### Schema 与索引（41 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [schemas/README.md](../docs/design/schemas/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | schema/枚举索引及codegen真源规则入口。 不需要逐索引新建开发任务；索引非运行证明。 |
| [schemas/foundation/README.md](../docs/design/schemas/foundation/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | schema/枚举索引及codegen真源规则入口。 不需要逐索引新建开发任务；索引非运行证明。 |
| [schemas/foundation/artifact_adoption_entry.json](../docs/design/schemas/foundation/artifact_adoption_entry.json) | 主要范围有承接 | [DS02-adoption-status-canonicalization](slices/DS02-adoption-status-canonicalization.md)、[Q1CB-ADOPTION-TRANSITION-ENFORCEMENT](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md) | 采纳条目与七态转换、待处理恢复有任务承接。 现役历史读取还需随消费者验证。 |
| [schemas/foundation/author_choice_action.json](../docs/design/schemas/foundation/author_choice_action.json) | 主要范围有承接 | [B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md) | 明确问题选项/自由回复源动作由B26/B31承接。 问题有效性与持久恢复须连同运行权限核验。 |
| [schemas/foundation/candidate_direction.json](../docs/design/schemas/foundation/candidate_direction.json) | 主要范围有承接 | [AU02-candidate-schema-codegen](slices/AU02-candidate-schema-codegen.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[AU10-file-level-closure · 小节](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对) | 候选方向生成/组合校验与UI消费有承接。 方向not_adopted不等于artifact采纳七态。 |
| [schemas/foundation/enums/README.md](../docs/design/schemas/foundation/enums/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | schema/枚举索引及codegen真源规则入口。 不需要逐索引新建开发任务；索引非运行证明。 |
| [schemas/foundation/enums/adoption_status.json](../docs/design/schemas/foundation/enums/adoption_status.json) | 主要范围有承接 | [DS02-adoption-status-canonicalization](slices/DS02-adoption-status-canonicalization.md)、[Q1CB-ADOPTION-TRANSITION-ENFORCEMENT](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md) | 七态canonical及转换仓储强制有原任务。 复活仍按触发，不因枚举存在自动执行。 |
| [schemas/foundation/enums/agent_type.json](../docs/design/schemas/foundation/enums/agent_type.json) | 部分承接 | [B50-multi-agent-current-boundary](slices/B50-multi-agent-current-boundary.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 角色分类有延期裁决与现役/历史审计承接任务。 各枚举到当前运行profile的完整映射未核清。 |
| [schemas/foundation/enums/arc_ledger_status.json](../docs/design/schemas/foundation/enums/arc_ledger_status.json) | 主要范围有承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 弧光机械状态/作者裁决及修订重算有承接任务。 不得因重算撤销作者终态。 |
| [schemas/foundation/enums/behavior_status.json](../docs/design/schemas/foundation/enums/behavior_status.json) | 主要范围有承接 | [BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY](slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md) | 行为现役值、终态历史和枚举漂移有承接。 旧集合缺现役状态，需兼容核对。 |
| [schemas/foundation/enums/chapter_mission_status.json](../docs/design/schemas/foundation/enums/chapter_mission_status.json) | 主要范围有承接 | [WR01b-chapter-mission-author-decision](slices/WR01b-chapter-mission-author-decision.md)、[WR01c-mission-why-brief-and-planning-decision](slices/WR01c-mission-why-brief-and-planning-decision.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 使命暂定/确认/编辑及求证消费有承接任务。 作者确认版不可被新推理静默覆盖。 |
| [schemas/foundation/enums/defaultability.json](../docs/design/schemas/foundation/enums/defaultability.json) | 部分承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 槽位默认性现役/历史归属与门后slot余项有承接任务。 每种默认来源与实际消费者未逐值核清。 |
| [schemas/foundation/enums/inferability.json](../docs/design/schemas/foundation/enums/inferability.json) | 部分承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[2026-10-27-design-to-execution-reconciliation · 小节](2026-10-27-design-to-execution-reconciliation.md#b01-入口来源与语义边界) | 旧槽位推断元数据与现役语义边界有承接。 原Router前提与当前模型输出对应尚未逐值核定。 |
| [schemas/foundation/enums/information_ledger_status.json](../docs/design/schemas/foundation/enums/information_ledger_status.json) | 主要范围有承接 | [VS00F-information-ledger](slices/VS00F-information-ledger.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 信息揭示/回收作者采纳与修订后来源有承接任务。 不将机械观察当人物知情或自动语义回收。 |
| [schemas/foundation/enums/ledger.json](../docs/design/schemas/foundation/enums/ledger.json) | 主要范围有承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 五账分类与分账契约checkpoint有明确归属。 分类存在不表示每账完整运行校验已闭合。 |
| [schemas/foundation/enums/memory_class.json](../docs/design/schemas/foundation/enums/memory_class.json) | 部分承接 | [AU09-memory-taxonomy-write-policy](slices/AU09-memory-taxonomy-write-policy.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 现役记忆写入分类及旧枚举审计有承接任务。 四类Foundation语义与小说记忆映射未逐条核清。 |
| [schemas/foundation/enums/memory_scope.json](../docs/design/schemas/foundation/enums/memory_scope.json) | 部分承接 | [AU09-AU03-session-memory-layering](slices/AU09-AU03-session-memory-layering.md)、[B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | work/session分层和目标窗口有承接。 GLOBAL/VOLUME/ARC等完整读写生命周期未逐项分配。 |
| [schemas/foundation/enums/memory_source_type.json](../docs/design/schemas/foundation/enums/memory_source_type.json) | 部分承接 | [AU09-memory-taxonomy-write-policy](slices/AU09-memory-taxonomy-write-policy.md)、[Q3C-author-content-materialization](slices/Q3C-author-content-materialization.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 作者/模型来源写入与规范归属有承接。 导入等全部来源分支与权威优先级未逐类核清。 |
| [schemas/foundation/enums/memory_status.json](../docs/design/schemas/foundation/enums/memory_status.json) | 主要范围有承接 | [AU09-memory-taxonomy-write-policy](slices/AU09-memory-taxonomy-write-policy.md)、[Q1C-adopted-content-revision](slices/Q1C-adopted-content-revision.md)、[B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md) | 确认/失效/替代与当前召回过滤有原承接任务。 记忆状态不同于artifact采纳矩阵。 |
| [schemas/foundation/enums/memory_type.json](../docs/design/schemas/foundation/enums/memory_type.json) | 部分承接 | [AU09-memory-taxonomy-write-policy](slices/AU09-memory-taxonomy-write-policy.md)、[AU09-work-direction-memory-recall](slices/AU09-work-direction-memory-recall.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 当前写入分类及创作方向待定类型有承接任务。 全部十一类的具体生成/治理消费者未逐类覆盖证明。 |
| [schemas/foundation/enums/mutation_status.json](../docs/design/schemas/foundation/enums/mutation_status.json) | 部分承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md) | 旧Mutation枚举归属与现役持久边界可审计。 通用Mutation六阶段是否仍有完整消费者未核定。 |
| [schemas/foundation/enums/narrative_role.json](../docs/design/schemas/foundation/enums/narrative_role.json) | 主要范围有承接 | [AU09-character-role-taxonomy-protagonist-policy](slices/AU09-character-role-taxonomy-protagonist-policy.md)、[B29-existing-character-role-revision](slices/B29-existing-character-role-revision.md)、[B48-character-revision-noop-and-ambiguity](slices/B48-character-revision-noop-and-ambiguity.md) | 角色叙事身份、修订与no-op/歧义有承接任务。 主角缺失不得默认首人；新变化仍须采纳。 |
| [schemas/foundation/enums/next_action.json](../docs/design/schemas/foundation/enums/next_action.json) | 主要范围有承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md) | 旧next_action退役/兼容与现役恢复动作有承接。 不存在的旧按钮不因枚举被恢复。 |
| [schemas/foundation/enums/provisional_source.json](../docs/design/schemas/foundation/enums/provisional_source.json) | 主要范围有承接 | [VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md) | 暂用AI假定来源与生命周期由VS-00G承接。 works级假定及触发C未由此枚举自动实现。 |
| [schemas/foundation/enums/requiredness.json](../docs/design/schemas/foundation/enums/requiredness.json) | 部分承接 | [B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 必需/可选slot边界由Gate残余与schema审计承接。 所有现役槽位和缺失策略尚未逐项映射。 |
| [schemas/foundation/enums/retention_tier.json](../docs/design/schemas/foundation/enums/retention_tier.json) | 部分承接 | [AU09-AU03-session-memory-layering](slices/AU09-AU03-session-memory-layering.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 会话/作品记忆分层及旧枚举归属有承接任务。 hot/warm/cold完整迁移/保留生命周期未逐层核清。 |
| [schemas/foundation/enums/scope_dependency.json](../docs/design/schemas/foundation/enums/scope_dependency.json) | 部分承接 | [B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 槽位依赖范围的门禁/契约归属有审计入口。 十种范围的实际消费者及无消费者值未逐项判定。 |
| [schemas/foundation/enums/slot_type.json](../docs/design/schemas/foundation/enums/slot_type.json) | 部分承接 | [B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | slot结构约束与现役/历史schema有承接。 九种类型与当前所有入口的语义覆盖尚未核清。 |
| [schemas/foundation/enums/source_type.json](../docs/design/schemas/foundation/enums/source_type.json) | 部分承接 | [Q3D-message-outcome-roundtrip](slices/Q3D-message-outcome-roundtrip.md)、[AU09-memory-trace-roundtrip](slices/AU09-memory-trace-roundtrip.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 消息/记忆来源及trace存在原任务。 与memory_source_type两套词表的用途差异未逐项闭合。 |
| [schemas/foundation/enums/status.json](../docs/design/schemas/foundation/enums/status.json) | 主要范围有承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B13B-adr-enforcement-reconciliation](slices/B13B-adr-enforcement-reconciliation.md) | 旧通用Status与现役小写wire映射有承接。 不把历史大写族强套当前TurnResult。 |
| [schemas/foundation/enums/structure_status.json](../docs/design/schemas/foundation/enums/structure_status.json) | 主要范围有承接 | [B30-chapter-structure-maintenance](slices/B30-chapter-structure-maintenance.md)、[B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 卷章结构维护和旧枚举兼容有承接任务。 场级完整结构能力不能由此枚举外推。 |
| [schemas/foundation/enums/task_phase.json](../docs/design/schemas/foundation/enums/task_phase.json) | 主要范围有承接 | [AU10-workbench-recovery-taskstate](slices/AU10-workbench-recovery-taskstate.md)、[UA01-CP5-durable-agent-run-resume](slices/UA01-CP5-durable-agent-run-resume.md)、[B52-longrun-batch-draft](slices/B52-longrun-batch-draft.md) | 任务生命周期、FAILED补验及长跑延期有归属。 批量真实生产仍按B52触发，不给桩追加无消费者能力。 |
| [schemas/foundation/enums/turn_phase.json](../docs/design/schemas/foundation/enums/turn_phase.json) | 主要范围有承接 | [B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B13B-adr-enforcement-reconciliation](slices/B13B-adr-enforcement-reconciliation.md) | 现役turn状态与旧枚举血缘有任务承接。 旧phase族不得混同当前运行状态。 |
| [schemas/foundation/enums/volume_blueprint_status.json](../docs/design/schemas/foundation/enums/volume_blueprint_status.json) | 主要范围有承接 | [B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[CA04-carry-gap-closure · 小节](slices/CA04-carry-gap-closure.md#7-b15-卷蓝图增量回归) | 卷蓝图裁决状态与增量消费回归有承接任务。 作者手编留位不等于编辑/重排入口已开放。 |
| [schemas/foundation/ledger_entry.json](../docs/design/schemas/foundation/ledger_entry.json) | 主要范围有承接 | [VS-00F-five-ledgers-three-state · 小节](slices/VS-00F-five-ledgers-three-state/trace-history.md#b06-分账契约与真实消费-checkpoint)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 分账契约、真实DTO与修订来源正确性有明确承接任务。 当前status/payload宽泛，不能直接强套领域信封。 |
| [schemas/foundation/ledger_information_payload.json](../docs/design/schemas/foundation/ledger_information_payload.json) | 主要范围有承接 | [VS00F-information-ledger](slices/VS00F-information-ledger.md)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md) | 信息账计划/伏笔载荷与修订来源由原任务承接。 人物知情字段刻意留空，不按形式完整性自动补造。 |
| [schemas/foundation/phase_next_action_compat.json](../docs/design/schemas/foundation/phase_next_action_compat.json) | 主要范围有承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 旧phase/next_action兼容矩阵由现役/历史治理承接。 实际消费者未逐条复验；不得恢复旧规范。 |
| [schemas/foundation/turn_result_v2.json](../docs/design/schemas/foundation/turn_result_v2.json) | 历史/被替代 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md) | 明确为v2历史冻结，当前v3及兼容处置有承接任务。 保留历史读取；缺ref不能当现役完整校验。 |
| [schemas/foundation/turn_result_v3.json](../docs/design/schemas/foundation/turn_result_v3.json) | 主要范围有承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 现役wire、作者问题与统一裁决/兼容均有承接。 局部开放性是现行契约，不自动全面封闭。 |
| [schemas/foundation/ui_card.json](../docs/design/schemas/foundation/ui_card.json) | 主要范围有承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[AU10-file-level-closure · 小节](slices/AU10-file-level-closure.md#现役动作与卡片矩阵核对)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md) | 三类现役信息卡、禁actions及降级消费有承接任务。 新增卡型须走契约；不恢复旧十卡集合。 |
| [schemas/foundation/user_message_submission.json](../docs/design/schemas/foundation/user_message_submission.json) | 主要范围有承接 | [Q3D-message-outcome-roundtrip](slices/Q3D-message-outcome-roundtrip.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md) | 不可变作者投递、结果回填与重传绑定有承接。 原话/作用域/版本的端到端证明仍按原任务。 |

#### 验收设计（24 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [acceptance/README.md](../docs/design/acceptance/README.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md)、[B40-judgment-era-acceptance-reanchor](slices/B40-judgment-era-acceptance-reanchor.md)、[B41-quality-evidence-foundation](slices/B41-quality-evidence-foundation.md) | AU/SU/E2E验收索引与覆盖导航，证据规则由B40/B41维护。 旧覆盖率和历史artifact不代表当前HEAD通过。 |
| [acceptance/SCENARIO-BLUEPRINT.md](../docs/design/acceptance/SCENARIO-BLUEPRINT.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md)、[B40-judgment-era-acceptance-reanchor](slices/B40-judgment-era-acceptance-reanchor.md)、[B41-quality-evidence-foundation](slices/B41-quality-evidence-foundation.md) | 跨旅程场景地图与验收模板；具体任务从AU/SU/E2E原承接任务恢复。 不是执行状态真源，本轮未逐条证明蓝图所有场景成立。 |
| [acceptance/author/AU-01-chat.md](../docs/design/acceptance/author/AU-01-chat.md) | 主要范围有承接 | [AU01-file-level-closure](slices/AU01-file-level-closure.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md)、[AU10-file-level-closure](slices/AU10-file-level-closure.md) | 普通对话、无副作用、回放及恢复有原closure与后续承接任务。 普通回复统一裁决仍在B43；历史聊天PASS不证明新增裁决已接线。 |
| [acceptance/author/AU-02-explore.md](../docs/design/acceptance/author/AU-02-explore.md) | 主要范围有承接 | [AU02-file-level-closure](slices/AU02-file-level-closure.md)、[B40-judgment-era-acceptance-reanchor · 小节](slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md) | 自然探索、候选互动与失败策略由AU02/B27及C06承接。 旧APP补候选PASS已不代表现行目标；C06退役与替代覆盖尚需落实。 |
| [acceptance/author/AU-03-context.md](../docs/design/acceptance/author/AU-03-context.md) | 主要范围有承接 | [AU03-file-level-closure](slices/AU03-file-level-closure.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md) | 上下文、历史会话、搜索定位、缺失/失败及求证分别有原承接任务。 长会话摘要与P2矩阵保持原范围；owned不代表每个上下文场景已补验。 |
| [acceptance/author/AU-04-execute-and-confirm.md](../docs/design/acceptance/author/AU-04-execute-and-confirm.md) | 主要范围有承接 | [AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B58-human-approval-policy-unification](slices/B58-human-approval-policy-unification.md) | 确认绑定、re-gate、幂等与批准策略已有原任务。 当前确认producer须先核定，旧高风险示例不能直接恢复为现役契约。 |
| [acceptance/author/AU-05-artifact-adoption.md](../docs/design/acceptance/author/AU-05-artifact-adoption.md) | 主要范围有承接 | [AU05-file-level-closure](slices/AU05-file-level-closure.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md)、[B47-canon-freshness-and-conflict-detection](slices/B47-canon-freshness-and-conflict-detection.md)、[Q1C-adopted-content-revision](slices/Q1C-adopted-content-revision.md)、[AU08-file-level-closure](slices/AU08-file-level-closure.md) | 采纳、持久待处理、过期冲突、修订与投影余项均有承接。 历史15/18等只代表当时场景口径，C07持久层及原生补验仍未完成。 |
| [acceptance/author/AU-06-behavior-lifecycle.md](../docs/design/acceptance/author/AU-06-behavior-lifecycle.md) | 主要范围有承接 | [AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md) | 行为停等/回复、确认终态及回放由原任务分责。 S4显式clarification和非预算await仍按原触发；没有批量复活旧behavior形态。 |
| [acceptance/author/AU-07-trace-and-replay.md](../docs/design/acceptance/author/AU-07-trace-and-replay.md) | 主要范围有承接 | [AU07-trace-replay-integrity · 小节](slices/AU07-trace-replay-integrity.md#p1-消费者与余项核对)、[B43-gate-order-residual](slices/B43-gate-order-residual.md)、[B59-agent-run-step-trace-persistence](slices/B59-agent-run-step-trace-persistence.md)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 多类型/双视图回放、统一裁决、step与维护StateTrace有明确承接任务。 查询/partial已验与完整开发者UI分开，历史旧turn证据不代表新producer完成。 |
| [acceptance/author/AU-08-reading-mode.md](../docs/design/acceptance/author/AU-08-reading-mode.md) | 主要范围有承接 | [AU08-file-level-closure · 小节](slices/AU08-file-level-closure.md#阅读投影状态与失败恢复补验)、[AU08-reading-return-context](slices/AU08-reading-return-context.md)、[P1-chapter-adoption-reading](slices/P1-chapter-adoption-reading.md)、[P1-word-count-audit](slices/P1-word-count-audit.md) | 阅读只读与返回、投影失败恢复、字数审计均有原任务。 四态已有消费不等于FAILED/REBUILDING/离线矩阵全验，Tentative预览仍条件化。 |
| [acceptance/author/AU-09-story-memory.md](../docs/design/acceptance/author/AU-09-story-memory.md) | 主要范围有承接 | [AU09-file-level-closure](slices/AU09-file-level-closure.md)、[AU09-work-direction-memory-recall](slices/AU09-work-direction-memory-recall.md)、[B64-coordinate-aware-memory-consumption](slices/B64-coordinate-aware-memory-consumption.md)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md) | 记忆治理、方向物化、坐标召回与来源解释均有承接任务。 方向类型/写入契约及坐标消费未完成，旧终态排除测试不覆盖新增语义。 |
| [acceptance/author/AU-10-workbench-ui.md](../docs/design/acceptance/author/AU-10-workbench-ui.md) | 主要范围有承接 | [AU10-file-level-closure](slices/AU10-file-level-closure.md)、[AU10-workbench-recovery-taskstate](slices/AU10-workbench-recovery-taskstate.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md)、[B52-longrun-batch-draft](slices/B52-longrun-batch-draft.md) | 工作台实时状态、FAILED/action深矩阵及运行恢复有原承接任务。 LongRunner完整消费者仍条件触发；布局/成功task_state历史通过不等于全部状态完成。 |
| [acceptance/author/AU-11-ai-guided-authoring.md](../docs/design/acceptance/author/AU-11-ai-guided-authoring.md) | 部分承接 | [B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md)、[B40-judgment-era-acceptance-reanchor](slices/B40-judgment-era-acceptance-reanchor.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 现役引导语义、旧验收重锚与求证有承接任务。 旧guidance_mode schema、clarify/confirm proof和envelope条款尚未逐项对齐保留/退役，不能以B40场景PASS代签整文。 |
| [acceptance/author/AU-12-work-profile.md](../docs/design/acceptance/author/AU-12-work-profile.md) | 主要范围有承接 | [AU12-file-level-closure](slices/AU12-file-level-closure.md)、[AU12-correction-intent-roundtrip](slices/AU12-correction-intent-roundtrip.md)、[AU12-character-identity-merge](slices/AU12-character-identity-merge.md)、[AU12-profile-read-failure-degrade](slices/AU12-profile-read-failure-degrade.md) | 档案读取/隔离/失败、修订采纳回写和角色归并有原任务。 完整8模块与更丰富立项要素仍为原P2；本轮未证明同轮模型所有字段消费。 |
| [acceptance/author/AU-13-ledgers-and-reconciliation.md](../docs/design/acceptance/author/AU-13-ledgers-and-reconciliation.md) | 部分承接 | [VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[B67-revision-aware-ledger-maintenance](slices/B67-revision-aware-ledger-maintenance.md)、[VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md) | 五账、修订后账面一致性和设定负债有主题承接任务。 D1体量finding→补体量→规划→不再误终局的独立完整checkpoint在原任务中未核到；对账转交不等于已规划齐全。 |
| [acceptance/author/AU-14-provisioning-and-assumptions.md](../docs/design/acceptance/author/AU-14-provisioning-and-assumptions.md) | 主要范围有承接 | [VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[AU12-correction-intent-roundtrip](slices/AU12-correction-intent-roundtrip.md) | 盘点/暂定设定及CP5e、触发C、works假定和知识消费沿原承接任务。 触发C、works对象定形与记忆富化未完成；旧4场景PASS不代表全部对象/触发闭环。 |
| [acceptance/author/AU-15-evidence-seeking-authoring.md](../docs/design/acceptance/author/AU-15-evidence-seeking-authoring.md) | 主要范围有承接 | [B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[B42-model-behavior-evidence-tier](slices/B42-model-behavior-evidence-tier.md) | A0–D1矩阵由B39完整CP与B42实模证据分层承接。 Accepted仅为实施基线；产品/driver、预注册、资源与实模运行仍未闭环。 |
| [acceptance/author/README.md](../docs/design/acceptance/author/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 作者验收文件导航。 具体范围按每份AU记录，不把索引当全量通过。 |
| [acceptance/e2e/E2E-01-full-chain.md](../docs/design/acceptance/e2e/E2E-01-full-chain.md) | 主要范围有承接 | [E2E01-file-level-closure](slices/E2E01-file-level-closure.md)、[B41-quality-evidence-foundation](slices/B41-quality-evidence-foundation.md)、[B40-judgment-era-acceptance-reanchor](slices/B40-judgment-era-acceptance-reanchor.md)、[B63-known-gaps-remediation](slices/B63-known-gaps-remediation.md) | 全链路场景、聚合证据真实性、旧入口重锚和E10持久证据有承接任务。 E10已证不保证整条aggregate在当前HEAD通过；旧多步/降级场景不自动恢复。 |
| [acceptance/e2e/README.md](../docs/design/acceptance/e2e/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 端到端验收文档导航。 独立运行场景和聚合结果必须分别读取。 |
| [acceptance/system/README.md](../docs/design/acceptance/system/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 系统用户验收导航。 具体设置/作品/显示名范围按SU原任务，不要求索引单建slice。 |
| [acceptance/system/SU-01-model-provider.md](../docs/design/acceptance/system/SU-01-model-provider.md) | 主要范围有承接 | [SU01-file-level-closure](slices/SU01-file-level-closure.md)、[SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini](slices/SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini.md)、[SU01-api-key-secret-redaction](slices/SU01-api-key-secret-redaction.md)、[SU01-strata-local-provider](slices/SU01-strata-local-provider.md)、[D6-purpose-model-routing](slices/D6-purpose-model-routing.md) | 设置、provider矩阵、密钥、Strata及用途路由有原任务和条件登记。 真实OAuth/订阅传输、vendor和跨平台仍有条件；local-file已接受，不重开Keychain方案。 |
| [acceptance/system/SU-02-work-switching.md](../docs/design/acceptance/system/SU-02-work-switching.md) | 主要范围有承接 | [SU02-file-level-closure](slices/SU02-file-level-closure.md)、[SU02-work-lifecycle-management](slices/SU02-work-lifecycle-management.md)、[SU02-work-restart-recovery](slices/SU02-work-restart-recovery.md)、[SU02-artifact-projection-trace-isolation](slices/SU02-artifact-projection-trace-isolation.md) | 作品切换/生命周期/恢复/隔离及P2异常有原承接任务。 恢复归档、大列表、损坏数据和OS偏好矩阵仍按原P2，13/13不外推这些后果。 |
| [acceptance/system/SU-03-model-nickname.md](../docs/design/acceptance/system/SU-03-model-nickname.md) | 主要范围有承接 | [SU03-file-level-closure](slices/SU03-file-level-closure.md)、[SU03-assistant-display-name-boundary](slices/SU03-assistant-display-name-boundary.md) | 显示名持久化、作品隔离和不进模型协议有原任务。 未来新增assistant展示面须继续复用边界；未复跑当前HEAD页面。 |

#### UI 与源原型（17 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [ui/40-ui-overview.md](../docs/design/ui/40-ui-overview.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | UI共同原则、设计token与状态来源约束，由具体UI任务消费。 未逐token或逐画面核验，不要求总则另建产品任务。 |
| [ui/41-workbench-layout.md](../docs/design/ui/41-workbench-layout.md) | 主要范围有承接 | [AU10-file-level-closure](slices/AU10-file-level-closure.md)、[SU02-file-level-closure](slices/SU02-file-level-closure.md)、[AU03-file-level-closure](slices/AU03-file-level-closure.md)、[B46-persistent-adoption-inbox](slices/B46-persistent-adoption-inbox.md) | 工作台布局、作品切换、历史入口及待处理区有原任务承接。 窄屏/扩展viewport仍为AU10后续；有承接任务不代表所有布局状态已验证。 |
| [ui/42-card-system.md](../docs/design/ui/42-card-system.md) | 主要范围有承接 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[AU04-AU06-author-action-binding](slices/AU04-AU06-author-action-binding.md)、[AU05-file-level-closure](slices/AU05-file-level-closure.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[B58-human-approval-policy-unification](slices/B58-human-approval-policy-unification.md) | 卡片schema、授权动作、采纳与确认边界有对应消费者和任务。 旧clarification/card_type表述须沿现行ADR核对，未据旧图恢复退役卡型。 |
| [ui/43-structure-panel.md](../docs/design/ui/43-structure-panel.md) | 主要范围有承接 | [AU12-work-profile-overview](slices/AU12-work-profile-overview.md)、[AU12-correction-intent-roundtrip](slices/AU12-correction-intent-roundtrip.md)、[AU12-character-identity-merge](slices/AU12-character-identity-merge.md)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md)、[VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md)、[B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[WR01c-mission-why-brief-and-planning-decision](slices/WR01c-mission-why-brief-and-planning-decision.md) | 概览/档案、角色归并、脉络/盘点、卷蓝图与使命面均有原承接任务。 Experience和未冻结扩展对象按条件；未证明全部8模块或每个画板都已完成。 |
| [ui/44-reading-mode.md](../docs/design/ui/44-reading-mode.md) | 主要范围有承接 | [AU08-file-level-closure · 小节](slices/AU08-file-level-closure.md#阅读投影状态与失败恢复补验)、[AU08-reading-return-context](slices/AU08-reading-return-context.md)、[P1-chapter-adoption-reading](slices/P1-chapter-adoption-reading.md)、[P1-word-count-audit](slices/P1-word-count-audit.md) | 阅读只读、返回上下文、采纳投影及四态失败恢复由原任务承接。 Tentative preview在无安全契约时明确Deferred，不因覆盖映射自动开启。 |
| [ui/45-guided-conversation-flows.md](../docs/design/ui/45-guided-conversation-flows.md) | 部分承接 | [AU12-correction-intent-roundtrip](slices/AU12-correction-intent-roundtrip.md)、[B30-chapter-structure-maintenance](slices/B30-chapter-structure-maintenance.md)、[B55-style-objects-and-consumption](slices/B55-style-objects-and-consumption.md)、[B52-longrun-batch-draft](slices/B52-longrun-batch-draft.md)、[B58-human-approval-policy-unification](slices/B58-human-approval-policy-unification.md) | 立项/卷章及风格/长跑主题有承接任务；四条旧引导流的intent-slot-confirmation逐步映射未核清。 B55/B52仍deferred；风格提取标签确认等细节不能仅凭主题承接任务视为完整任务。 |
| [ui/46-state-and-feedback.md](../docs/design/ui/46-state-and-feedback.md) | 主要范围有承接 | [DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md)、[AU10-file-level-closure](slices/AU10-file-level-closure.md)、[UA01-codex-style-narrative-alignment](slices/UA01-codex-style-narrative-alignment.md) | 运行工作区、作者问答/steer、失败反馈、叙述体裁由对应原任务承接。 旧五态/两段式示例与新主链需分别读取；未逐帧或实模验证视觉体感。 |
| [ui/47-ui-copy-guidelines.md](../docs/design/ui/47-ui-copy-guidelines.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 文案术语、copy集中管理与按钮映射是所有相关UI任务的约束。 B51仅校准旧术语引用；本表不宣称全部文案逐行合规。 |
| [ui/README.md](../docs/design/ui/README.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | UI目录、阅读顺序与原型追溯规则的导航节点。 目录维护归原对账；不能把索引中的状态摘要当实现状态。 |
| [ui/exports/README.md](../docs/design/ui/exports/README.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | PNG/PDF评审导出登记；从原型派生，不是独立产品任务。 包含已删除旧画板的历史PNG说明；未逐图与当前原型比对。 |
| [ui/exports/pdf/README.md](../docs/design/ui/exports/pdf/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | PDF导出暂缓及恢复条件说明。 导出链路恢复后再补评审包；不将暂缓PDF视为产品功能缺口。 |
| [ui/exports/png/README.md](../docs/design/ui/exports/png/README.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 单屏PNG索引；本轮盘点10张派生产物，不逐PNG建任务。 清单历史数量/名称可能陈旧，未逐图核验当前画板。 |
| [ui/freeze-review.md](../docs/design/ui/freeze-review.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 冻结前评审记录，明确尚非最终冻结，并保留PDF/polish/引导原型暂缓项。 未获得最终视觉冻结或逐帧覆盖结论；不因参考记录自动开新UI范围。 |
| [ui/novel-studio.pen](../docs/design/ui/novel-studio.pen) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 唯一可编辑原型资产，由UI文档和追溯表供产品任务引用。 未逐帧审查；10张导出PNG为派生产物，未逐PNG建立任务或做视觉验收。 |
| [ui/pre-implementation-checklist.md](../docs/design/ui/pre-implementation-checklist.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | UI实现前后设计、原型、技术栈、文案、追溯的检查约束。 由每个UI任务执行，无须为清单本身单建slice。 |
| [ui/traceability/README.md](../docs/design/ui/traceability/README.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 文档—画板追溯的目录与粒度约定。 最小8屏等历史计数未等同当前全部画板已审。 |
| [ui/traceability/screen-to-doc-map.md](../docs/design/ui/traceability/screen-to-doc-map.md) | 导航/约束/资产 | [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 画板与UI/ADR引用映射资产，供实现任务定位设计来源。 仍含ADR-0022 Proposed等陈旧引用；未逐帧验证映射，维护不代签视觉实现。 |

#### 技术栈（18 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [tech-stack/00-overview.md](../docs/design/tech-stack/00-overview.md) | 部分承接 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[B50-multi-agent-current-boundary](slices/B50-multi-agent-current-boundary.md)、[SU04-desktop-sidecar-packaging](slices/SU04-desktop-sidecar-packaging.md) | 阶段1桌面和当前依赖/多Agent取舍有承接任务。 阶段2B/S、多租户/跨节点与零业务改动假设只有路线，未有完整实施映射；不自动启动阶段2。 |
| [tech-stack/01-decision-rationale.md](../docs/design/tech-stack/01-decision-rationale.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[B50-multi-agent-current-boundary](slices/B50-multi-agent-current-boundary.md) | 技术选择的推理与历史约束记录，作为当前重定输入。 首期多Agent等前提已变化；引用推理不代表重新授权旧实现。 |
| [tech-stack/02-alternatives.md](../docs/design/tech-stack/02-alternatives.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 技术候选比较与剔除理由，不是要求实现所有候选的任务清单。 比较时点与外部生态结论未实时核验，不据此安装或替换依赖。 |
| [tech-stack/03-backend.md](../docs/design/tech-stack/03-backend.md) | 部分承接 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[UA01-unified-agent-run-mainchain-closure](slices/UA01-unified-agent-run-mainchain-closure.md)、[B43-gate-order-residual](slices/B43-gate-order-residual.md) | 后端依赖重定和现役AgentRun/Gate有承接任务。 旧supervision/GenStage/langchain/instructor样例未逐条对到现役或延期，B51文档任务不能代签所有运行能力。 |
| [tech-stack/04-frontend.md](../docs/design/tech-stack/04-frontend.md) | 部分承接 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[AU10-file-level-closure](slices/AU10-file-level-closure.md) | 框架约束、schema消费与真实工作台有承接任务。 主题切换、国际化、富文本编辑器等TBD未逐项找到冻结/延期和实施承接任务；不视为已批准功能。 |
| [tech-stack/05-desktop.md](../docs/design/tech-stack/05-desktop.md) | 部分承接 | [SU04-desktop-sidecar-packaging · 小节](slices/SU04-desktop-sidecar-packaging.md#现役故障与生命周期契约核对)、[B65-local-http-websocket-origin-boundary](slices/B65-local-http-websocket-origin-boundary.md)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 打包/生命周期与本机传输边界有具体任务。 §8更新检查/下载/确认安装/迁移闭环未找到具体产品checkpoint；签名条件不等于更新流程已承接。 |
| [tech-stack/06-database.md](../docs/design/tech-stack/06-database.md) | 主要范围有承接 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[B44-persistence-transition-boundary](slices/B44-persistence-transition-boundary.md)、[B47-canon-freshness-and-conflict-detection](slices/B47-canon-freshness-and-conflict-detection.md)、[B66-local-workspace-backup-restore · 小节](slices/B66-local-workspace-backup-restore.md#cp0-最小本地快照恢复契约准备)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 当前revision取舍、持久转换/过期、维护trace及备份恢复有承接任务。 PaperTrail去留与备份契约仍待证据/接受；PostgreSQL/RLS/跨adapter路线保持阶段2条件。 |
| [tech-stack/07-provider.md](../docs/design/tech-stack/07-provider.md) | 主要范围有承接 | [SU01-file-level-closure](slices/SU01-file-level-closure.md)、[UA01-provider-execution-stream-unification](slices/UA01-provider-execution-stream-unification.md)、[B22-provider-liveness-and-budget-policy](slices/B22-provider-liveness-and-budget-policy.md)、[D6-purpose-model-routing](slices/D6-purpose-model-routing.md)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | Gateway配置/流式、用途路由、错误预算及旧选型重定均有承接任务。 live vendor矩阵与结构化partial streaming按凭据/明确需求触发，不以旧示例证明现役实现。 |
| [tech-stack/08-multi-agent.md](../docs/design/tech-stack/08-multi-agent.md) | 主要范围有承接 | [B50-multi-agent-current-boundary · 小节](slices/B50-multi-agent-current-boundary.md#61-延期实施与重新开放)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | C05=B已将首期常驻/委派/24x7延期，原任务保存重新开放条件。 映射历史与未来方向保留；统一AgentRun不冒充完整多Agent交付。 |
| [tech-stack/09-schema-codegen.md](../docs/design/tech-stack/09-schema-codegen.md) | 部分承接 | [B45-schema-legacy-governance](slices/B45-schema-legacy-governance.md)、[DS01-decision-surface-schema-gate · 小节](slices/DS01-decision-surface-schema-gate.md#9-ds03-agent_run_state-schema-承接)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 现役schema、legacy边界和agent_run_state生成消费有承接任务。 自动Ecto migration草稿、通用schema versioning/domain_ext保证尚未逐条对应冻结范围；B45必要契约不等于整套生成平台。 |
| [tech-stack/10-observability.md](../docs/design/tech-stack/10-observability.md) | 部分承接 | [UA01-provider-execution-stream-unification · 小节](slices/UA01-provider-execution-stream-unification.md#10-b13-运行失败日志关联)、[B59-agent-run-step-trace-persistence](slices/B59-agent-run-step-trace-persistence.md)、[AU07-trace-replay-integrity](slices/AU07-trace-replay-integrity.md)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 真实日志关联、step持久与回放有承接任务，旧OTel选型可由B51核对。 telemetry opt-in/out、audit加密与sampling等TBD未找到具体交付承接任务；阶段2collector不自动恢复。 |
| [tech-stack/11-deployment.md](../docs/design/tech-stack/11-deployment.md) | 部分承接 | [SU04-desktop-sidecar-packaging](slices/SU04-desktop-sidecar-packaging.md)、[B65-local-http-websocket-origin-boundary](slices/B65-local-http-websocket-origin-boundary.md)、[B66-local-workspace-backup-restore · 小节](slices/B66-local-workspace-backup-restore.md#cp0-最小本地快照恢复契约准备)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 本地打包、来源边界与灾备已有任务。 自动更新完整产品链和阶段2迁移/运维仅有设计路线，未逐项落执行任务；不将B51对账视为产品交付。 |
| [tech-stack/12-development.md](../docs/design/tech-stack/12-development.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[B41-quality-evidence-foundation](slices/B41-quality-evidence-foundation.md)、[B42-model-behavior-evidence-tier](slices/B42-model-behavior-evidence-tier.md) | 开发/测试/发布工作流约束，现有门禁与证据工具供各slice复用。 安装命令/版本和CI示例可能陈旧；本映射不授权安装或云发布，未逐条执行工作流。 |
| [tech-stack/13-risks.md](../docs/design/tech-stack/13-risks.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 技术风险、监控与回退条件登记，作为选型复核输入。 风险条目不是自动实施指令；月度review、人员与生态假设未作为产品已交付。 |
| [tech-stack/README.md](../docs/design/tech-stack/README.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 技术栈目录、阶段术语和阅读顺序导航。 索引中的共识需按现役/历史/延期拆开，不能证明各层功能完整。 |
| [tech-stack/verification/README.md](../docs/design/tech-stack/verification/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 技术spike索引与验证模板。 spike通过不是生产接线或场景验收；不为每条索引新建产品任务。 |
| [tech-stack/verification/paper-trail-ecto-compatibility.md](../docs/design/tech-stack/verification/paper-trail-ecto-compatibility.md) | 主要范围有承接 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 历史PaperTrail实验与尚未迁入CI的后果由B51版本/消费者核对及去留裁决承接。 2026-04实验不证明当前生产采用；是否迁CI取决于实际保留选择，不直接补装PG。 |
| [tech-stack/verification/structured-output-library-choice.md](../docs/design/tech-stack/verification/structured-output-library-choice.md) | 导航/约束/资产 | [B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md) | 结构化输出历史选型实验，供当前Provider/依赖重定参考。 D主/A副/C回退是当时结论，未逐条证明与现役自研Gateway一致，不据实验恢复旧库。 |

#### 讨论与历史输入（16 项）

| 设计来源 | 分类 | 对应任务或局部承接 | 范围与限制 |
|---|---|---|---|
| [notes/2026-05-01-llm-call-logging-design.md](../docs/design/notes/2026-05-01-llm-call-logging-design.md) | 历史/被替代 | [VS-10-observability-spine](slices/v3/VS-10-observability-spine.md)、[UA01-provider-execution-stream-unification](slices/UA01-provider-execution-stream-unification.md) | HTTP日志备忘由三源日志spine及Provider调用事实继续承接。 notes索引中的旧VS-018路径已不存在；此映射不证明该备忘所有日志后续均完成。 |
| [notes/2026-05-02-claude-code-runtime-lessons.md](../docs/design/notes/2026-05-02-claude-code-runtime-lessons.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 外部runtime对照和讨论输入，原文明确不冻结也不要求立即实现。 agent package/技法包等仅讨论，无完整产品承接任务；不从参考建议自动生成实施任务。 |
| [notes/2026-07-01-agentic-loop-reasoning-stream-ui.md](../docs/design/notes/2026-07-01-agentic-loop-reasoning-stream-ui.md) | 历史/被替代 | [UA01-agentic-loop-streaming-reasoning-card-simplification](slices/UA01-agentic-loop-streaming-reasoning-card-simplification.md)、[UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md) | 推理流骨架/模型叙事权已有UI和提示词后续任务。 旧阶段及两段式假设已演变，历史UI提案不能直接复活；现役尾项须核N-NARR。 |
| [notes/2026-07-04-agentic-loop-plan-driven-execution.md](../docs/design/notes/2026-07-04-agentic-loop-plan-driven-execution.md) | 历史/被替代 | [UA01-agentic-loop-plan-driven-execution](slices/UA01-agentic-loop-plan-driven-execution.md)、[B49-core-semantics-and-adr-review](slices/B49-core-semantics-and-adr-review.md) | 计划起草/偏离重规划进入ADR-0023切片，后续语义由B49评审收敛。 备忘中的调用次数和未冻结建议不构成当前实现要求；ADR-0031为现基线。 |
| [notes/2026-07-05-agentic-verification-system.md](../docs/design/notes/2026-07-05-agentic-verification-system.md) | 历史/被替代 | [B41-quality-evidence-foundation](slices/B41-quality-evidence-foundation.md)、[B42-model-behavior-evidence-tier](slices/B42-model-behavior-evidence-tier.md)、[B34-author-intent-corpus-validation](slices/B34-author-intent-corpus-validation.md)、[VS00D-G-GAP-RECONCILIATION · 小节](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排) | 证据地基、模型分层、语料与人工盲评有后续承接任务。 故障矩阵/mini-dogfood/分析指标未按备忘逐格核完；实模资源与I10仍独立。 |
| [notes/2026-07-15-dialogue-flow-decision-surface-review.md](../docs/design/notes/2026-07-15-dialogue-flow-decision-surface-review.md) | 历史/被替代 | [DS01-decision-surface-schema-gate](slices/DS01-decision-surface-schema-gate.md)、[DS02-adoption-status-canonicalization](slices/DS02-adoption-status-canonicalization.md)、[DS03-awaiting-author-runtime-validity-and-recovery-surface](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md) | 决策面注册、采纳状态与停等恢复已有DS系列承接。 旧10/3/9卡片数只是当时证据，不能作为当前缺口或恢复退役卡的依据。 |
| [notes/2026-07-15-judgment-driven-interactive-loop.md](../docs/design/notes/2026-07-15-judgment-driven-interactive-loop.md) | 历史/被替代 | [UA01-judgment-driven-loop](slices/UA01-judgment-driven-loop.md)、[B26-single-call-judgment-protocol](slices/B26-single-call-judgment-protocol.md)、[B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md) | 判断循环、单调用迁移与内部求证有明确后继；外部翼留原CP6。 两段式建议已被B26取代；外网探索仍待真实需求和出站/来源策略。 |
| [notes/2026-07-22-prompt-as-function-of-state.md](../docs/design/notes/2026-07-22-prompt-as-function-of-state.md) | 历史/被替代 | [UA01-agentic-loop-prompt-hardening](slices/UA01-agentic-loop-prompt-hardening.md)、[VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md)、[B27-systematic-prompt-and-intent-integration](slices/B27-systematic-prompt-and-intent-integration.md) | 状态感知提示、事实完备性/假定与调用语义由后续任务吸收。 原拍板点以现行契约和原任务为准，备忘不是直接改prompt的授权。 |
| [notes/2026-07-29-container-utilization-survey.md](../docs/design/notes/2026-07-29-container-utilization-survey.md) | 历史/被替代 | [B11A-volume-blueprint](slices/B11A-volume-blueprint.md)、[B51-tech-stack-current-rebase](slices/B51-tech-stack-current-rebase.md)、[VS-00F-five-ledgers-three-state](slices/VS-00F-five-ledgers-three-state.md) | 卷蓝图、PaperTrail真相和账面消费有明确后续，保留原四类病因。 25表是旧样本调查；其余资产/留位字段未逐表映射，不能宣称所有空容器都已有任务。 |
| [notes/2026-08-11-establish-carry-process-write-pipeline.md](../docs/design/notes/2026-08-11-establish-carry-process-write-pipeline.md) | 历史/被替代 | [B39-evidence-seeking-authoring](slices/B39-evidence-seeking-authoring.md)、[CA03-carry-selection-registry](slices/CA03-carry-selection-registry.md)、[VS00F-information-ledger](slices/VS00F-information-ledger.md) | 设立/携带/处理/写作方向由通用求证、carry及伏笔信息账继续承接。 不恢复固定packet扩张；四层所有对象组合并未逐项验收。 |
| [notes/2026-08-25-m5-dogfood-observations.md](../docs/design/notes/2026-08-25-m5-dogfood-observations.md) | 历史/被替代 | [D6-purpose-model-routing](slices/D6-purpose-model-routing.md)、[D4-planner-transient-retry](slices/D4-planner-transient-retry.md)、[VS-00G-fact-inventory-run](slices/VS-00G-fact-inventory-run.md)、[B22-provider-liveness-and-budget-policy](slices/B22-provider-liveness-and-budget-policy.md) | M5中的路由、重试、盘点与长等待债有后续任务。 当夜修复是历史事实；D1-D6及runner九项未在本轮逐项重新证明当前闭合。 |
| [notes/2026-08-26-m6-gptoss-contrast.md](../docs/design/notes/2026-08-26-m6-gptoss-contrast.md) | 历史/被替代 | [D6-purpose-model-routing](slices/D6-purpose-model-routing.md)、[D7-continuation-intent-safe-default](slices/D7-continuation-intent-safe-default.md) | 用途路由与破坏性续写默认分别由D6/D7承接，文末已纠正早期模型归因。 不恢复已撤回的模型定版建议，也不把旧对照结论当当前模型性能。 |
| [notes/2026-08-30-stage-session-archive-loop.md](../docs/design/notes/2026-08-30-stage-session-archive-loop.md) | 历史/被替代 | [Q3B-capability-gap-exit](slices/Q3B-capability-gap-exit.md)、[Q3C-author-content-materialization](slices/Q3C-author-content-materialization.md)、[Q3D-message-outcome-roundtrip](slices/Q3D-message-outcome-roundtrip.md)、[Q1B-live-archive-recheck](slices/Q1B-live-archive-recheck.md) | 能力缺口、原文物化、消息结果和真实多轮存档有后续承接。 故障现场和症状缓解建议保留历史；不得把旧失败直接判成当前缺陷。 |
| [notes/2026-10-08-agentic-business-scenario-audit.md](../docs/design/notes/2026-10-08-agentic-business-scenario-audit.md) | 历史/被替代 | [Q1B-live-archive-recheck](slices/Q1B-live-archive-recheck.md)、[B31-author-reply-run-binding](slices/B31-author-reply-run-binding.md) | BIZ修复追记与BIZ-06多轮复验有原任务，作者输入身份由B31继续保护。 前半历史反例非当前状态；本轮未重验BIZ-01至06所有具体断言。 |
| [notes/2026-10-26-story-timeline-management.md](../docs/design/notes/2026-10-26-story-timeline-management.md) | 主要范围有承接 | [B54-continuity-time-and-state](slices/B54-continuity-time-and-state.md) | 模型承接跨章故事时间、来源版本和时点状态有明确条件式任务。 B54在B39后评估；需求登记不冻结时间schema，也不承诺全部倒叙/多线首期实现。 |
| [notes/README.md](../docs/design/notes/README.md) | 导航/约束/资产 | 无独立产品任务；原因见右栏 | 讨论备忘目录与非授权边界；列明时间线等后续入口。 历史输入与现决策必须分开，目录链接数量不等于产品任务覆盖率。 |

### 14.3 本轮验证边界

机器库存与矩阵严格相等：205 个源文件、205 条唯一记录，无漏项或重复；553 处原任务引用及锚点、§14 的 760 处本地链接均可达。源文件指纹在核对期间未变化，`node scripts/next_task_check.mjs` 与 `git diff --check` 通过。该验证证明清单、归属引用和排期结构可读，不证明所有设计条款已拆成任务或产品已实现。本轮只补覆盖矩阵与索引，不新增产品任务、不修改当前排期、不运行服务/模型/数据库。

## 15. 2026-10-30 Schema 映射与条件任务入队

- 状态：**done（任务范围与排期登记完成；schema 映射、实现和真实验收仍未开工）**。
- 作者请求：在建议先做 B45 CP0、与 B43 对齐，并处理统一裁决/agent_run_state/五账三条链和十三个部分承接 schema 后，作者询问“是否可以把这些纳入任务对列”。本次据此落实为原任务交付物与排期；Experience Engine 只补责任入口，保持既定延期。

### 15.1 Schema 范围落实

| 原任务 | 本次补入的明确交付 |
|---|---|
| [B45 §7](slices/B45-schema-legacy-governance.md#7-字段与消费者映射交付2026-10-30-纳入队列) | 初始38份 schema 清单；字段/状态→设计语义→producer→转换/序列化→运行时校验→consumer→持久化/历史兼容→处置/验证映射；首批三链的具体修改清单 |
| [B43 §7](slices/B43-gate-order-residual.md#7-cp0-与-schema-映射协同2026-10-30) | 与 B45 共同核对普通回复、执行、等待和失败出口；保留真实来源、幂等/behavior/blocked 与回放完整范围，契约不替代 producer 接线 |
| [DS01 §9](slices/DS01-decision-surface-schema-gate.md#9-ds03-agent_run_state-schema-承接) | 首批 agent_run_state 真实 wire、schema/codegen/safeParse 与 live/dead/unknown/恢复权限，实施状态仍由原小节维护 |
| [VS-00F B06](slices/VS-00F-five-ledgers-three-state/trace-history.md#b06-分账契约与真实消费-checkpoint) | 首批五账 status/payload 与面板 DTO 的明确投影、生成/校验、历史读取及真实消费；领域信封不直接等同面板响应 |

十三个部分承接 schema 在 B45 §7.3 逐一列名与待核问题；CP0 对每项作现役补链、历史兼容、未来预留或语义待裁决的有据处置，不另建十三个平行任务。它们当前仍待核，不因为存在一个审计入口就被写成完整消费者已覆盖。自动 migration 平台、无消费者枚举或新鉴权等不因本次入队直接启动。

### 15.2 Experience Engine 的条件承接

新增 [B68](slices/B68-experience-rule-governance.md)，完整承接 domain/33 的经验来源、证据/提炼建议、审阅、规则激活/禁用/替换/归档、真实后续消费与解释。原 VS-00F 的 dismiss 日志是潜在输入，B55 风格对象不是整个引擎的替代 owner；两者继续负责各自现役范围。

B68 为 deferred，只在 NEXT 条件区登记。需要真实经验复用需求、首个消费者、与现有记忆/方向/风格能力的复用判定及具体 contract/验收方案，才能重新开放 CP0。登记不批准常驻学习、多 Agent、自动政策调整、模型窗口或作者数据操作。此前 §14 的缺完整承接登记已有明确去处，历史审计快照保留；新增 owner 不表示条款已冻结或功能完成。

### 15.3 排期与验证边界

B43 保持当前任务；B45、B01、DS01-RUN-STATE、VS00F-B06 前移为首批候选，协同准备所需契约/来源；其余候选保持存在，未因排序被关闭。当前仍为 1 个当前任务、36 个候选，B68 仅新增条件引用。任务进度只维护原任务，NEXT 仅维护选择与顺序。

本次只改任务/设计导航与排期，保留已有 WIP；没有改产品、schema、数据库或代码生成器，没有运行模型、恢复数据或提交 Git。映射实际执行后仍须逐项局部/历史兼容/真实页面验证，不能以本次文档检查代签。

验证结果：`node scripts/next_task_check.mjs --open` 与 `git diff --check` 通过，治理测试 27/27；当前累计 Markdown 差异及新增文件的 1107 处本地链接/锚点可达，B68 已进入 slices 索引与 NEXT 条件区。候选仍为 36 项，首四项为 B45、B01、DS01-RUN-STATE、VS00F-B06；无重复来源或被移除的原候选。以上只证明任务结构与文档可达，不是 schema 或产品链验收。

## 16. 2026-10-30 愿景与元原则的全任务审查

- 状态：**done（222份任务/规划/治理文件的方向与关键机制审查完成；整改、完整产品复验未执行）**。
- 作者要求：先理解项目愿景与元原则，再核对所有任务；强调“元原则是用于指导项目所有的决策方向的”，并要求“已完成的旧实现、明确延期的能力，以及正常的机械校验”同样接受检查。
- 本轮以[愿景 00 §2](../docs/design/00-vision-and-engineering-roadmap.md)、[交互模型 01](../docs/design/01-user-llm-workbench-interaction-model.md)、已接受的 [ADR-0030](../docs/design/adr/ADR-0030-evidence-seeking-authoring-v3.md)/[ADR-0031](../docs/design/adr/ADR-0031-core-chain-semantics-narrowing-v3.md) 和最新作者裁决为依据。下面是源原则的审查解释，不另造一份设计权威，也不擅自推翻 C01–C08 或既有延期。

### 16.1 愿景、元原则与派生约束

**愿景**：可审计、判断驱动、可持续创作小说的 LLM 伙伴。作者可以自然表达目标、情绪和材料，模型据作品事实推进创作；工作台提供能力和可信状态，作者保有作品权威的决定权。作者主权同时包含对模型产物的否决权，以及亲自提供内容并经同一采纳链创设作品事实的权利。

**核心元原则**（00 §2.4）：模型是创作过程的信息求证者，APP 是可信事实、工具与边界提供者。它首先决定认知责任如何分配，再指导 schema、工具、上下文、规划、UI、验证与维护方案。不能把“工程检查都过了”或“任务表填齐了”当作该方向已经成立。

| 元原则展开 | 用于审查决策方向的问题 |
|---|---|
| M1 最小可信供给 | APP 提供的是不可让模型猜测的意图/身份/坐标/权限/能力/预算/版本与安全底座，还是在替模型穷举所有创作知识？最小不等于字数最少。 |
| M2 模型判断需求和相关性 | 信息缺口、需要读取什么、如何继续创作由谁判断？系统是否通过关键词、固定轨道或后置否决，实质上重新决定了创作意图与能力？“输出校验”的名称不构成豁免。 |
| M3 真实证据进入后续判断 | 工具读到、APP取到、实际送入请求、模型声称使用、引用可绑定、语义正确分别是什么证据？时间相邻、日志存在或字段存在不能代替真实材料进入该请求。 |
| M4 有界自主与作者主权 | 模型是否在明确权限/预算/恢复边界内工作，作者条件和最终权威是否保留？推断、候选、运行结束不能直接变成已采纳事实。 |
| M5 通用求证优先 | 新知识维度是否同批进入通用探索、观察回流和引用体系？是否又以专用固定包或另一个隐蔽loop填漏洞？既有carry须据证迁移，不一刀切删除。 |

**派生约束**：Contract/schema、逐步 Gate、统一 AgentRun、trace/replay、七问、外部真实页面验收、SSOT、app边界和最小改动，都服务上述责任分工；仍须遵守当前 Accepted 决策，但不能与元原则混成同一层清单。机械的身份/权限/版本/字节/确定性计算是 APP 应做的工作，审查的是它有没有把无法机械证明的语义当作确定事实或授权。已批准的 LOW 维护、确定性账务和政策仍按原边界执行；出现上位方向与具体规则的张力，应明确复核语义/适用性，而不是直接改交模型或撤销裁决。

**任务方向与实现结果分开**：B64/B65/B67 等修复任务本身朝正确方向推进，它们所承接的旧机制仍可能有偏差。done、deferred、historical 或“机械”都只是状态/方式，不是通过结论。延期项核未来方案，旧实现核仍生效或已替代的关键路径；治理任务则核它实际产生的规则和导航，而非因无模型调用免检。

### 16.2 全量范围与证据边界

以本轮开始的 `tasks/**/*.md` 为清单，共 **222份**，没有其它格式的任务文件。分组逐项读取目标、当前范围/余项、边界、最新裁决及完成/恢复说明，并补查当前关键生产者、校验与消费链或明确后继。长历史没有被当成当前执行要求，也没有因历史完成而跳过当前机制。

| 核对方式 | 文件数 | 可支持的结论 |
|---|---:|---|
| 当前关键代码/消费路径 | 161 | 所核责任分工与边界的静态判断；不等于重验全部代码 |
| 现行替代链 | 34 | 核对旧方案实际由何种机制承接，不能恢复旧流程 |
| 计划或治理产物方向 | 27 | 核延期/未实施方案及治理规则的方向，不声称运行行为已成立 |
| 合计 | 222 | 每份均有记录，无以状态或“机械”免检的文件 |

逐项机器记录（`../artifacts/task-audit/2026-10-30-principles/report.json`） 保存每项方向、当前机制结论、检查范围、代码/原文位置、引文与建议；审查基准（`../artifacts/task-audit/2026-10-30-principles/review-basis.json`） 记录元原则与派生约束的分层。初稿把工程约束混作平级原则的清单已标为不再采用，最终判定按作者澄清后的口径。

本轮没有修改生产代码、任务状态或排期，没有启动服务、真实模型、数据库或页面。B29/B30/B33 仅做当前纯谓词/guard的隔离求值，B42 仅对当前纯函数输入合成元数据；静态/纯函数反例不冒充线上事故、真实模型复现或完整 release 验收。

### 16.3 结论分布（不是产品通过率）

| 任务及其承接机制的审查结论 | 文件数 | 含义 |
|---|---:|---|
| 所核范围未发现明显方向偏离 | 180 | 含计划方向正确的项；不代表所有功能或文学效果通过 |
| 现役关键机制存在明确偏离/失真 | 14 | 归并为下列9类问题；不是14个独立漏洞，也不表示14个任务的修复目标错误 |
| 需要校准方向、政策解释或恢复边界 | 28 | 有证据指出需澄清处；不把疑点强判为当前代码违规 |
| 合计 | 222 | 任务方向与现役机制不能混为一个done标签 |

独立看任务目标/规则取向：199份未见明确方向冲突，23份仍需校准规则或恢复表述；这一维度不能覆盖上表的现役机制问题。审查中对34份初始证据不足项做了有界补核，记录了实际当前或替代路径；没有因缺本轮UI/实模运行就把方向留作不可判断，也没有据历史测试直接判绿。

### 16.4 九类现役偏离与修复归属

| 问题族 | 元原则与现役证据 | 应保留的目标与纠偏方向 |
|---|---|---|
| F01 后置词法语义路由（B29/B30/B33，影响B26/B27共通入口） | M2/M4。当前判断decode先按原话词语判维护/角色/写作意图，再否定模型合法reply并要求特定能力。纯函数反例：明确“只解释，不要修改”仍被判维护；“讨论…先不要生成候选”仍被判角色修订；“若没有错别字就说明无需修改”仍被要求执行/重问。见 纯规则证据（`../artifacts/task-audit/2026-10-30-principles/b33-probe.json`） 与 [JudgmentProtocol](../apps/novel_application/lib/novel_application/judgment_protocol.ex) 699–725、834–874。 | 防止请求被忽略的目标保留；应核模型的语义判断、真实目标/结果和作者条件，不能靠再加关键词豁免维持后置Router。身份/权限/采纳/真实副作用校验继续保留。沿 B27 与 B29/B30/B33 原owner明确整改范围，不恢复两段式。 |
| F02 否定范围被当作正面授权（B28） | M2/M4。[PendingArtifactWorkflow](../apps/novel_application/lib/novel_application/pending_artifact_workflow.ex) 657–671 以“整章/全文/通读”词命中选 whole_chapter，未处理否定；“不要整章重写，只改第一段”静态仍可能扩大范围，而整章分支放宽目标外差异校验。未做真实改稿。 | 保留确定性段落/字节保护和作者采纳；本轮授权范围不能由词语出现替代语义。B28/B35/B36需从真实作者目标到结构化范围再到diff验证闭合，不以原话进prompt代替权限边界正确。 |
| F03 读取失败被解释为无作品（AU03） | M1/M3。[ContextAssembler](../apps/novel_application/lib/novel_application/context_assembler.ex) 89–134 将异常/非ok降为空；失败只写日志，当前 [判断输入](../apps/novel_application/lib/novel_application/dialogue_planning_service.ex) 1809–1810 把nil说成新对话或未创建作品。未见同次请求的并行失败标签。 | 允许有界降级，必须保留 unavailable/unknown 与真实空作品的区别。由 AU03 当前失败补验、B27/B39修复可信底座，不能通过多塞知识包遮住失败。 |
| F04 已取到的memory引用被标为supplied，对应材料未渲染（AU09分层/trace） | M3。ContextAssembler 314产生memory ref；[DPS](../apps/novel_application/lib/novel_application/dialogue_planning_service.ex) 1106全收context refs，1163–1169/1786–1794不渲染对应memory_summary；[reply_record](../apps/novel_application/lib/novel_application/judgment_protocol.ex) 1202仍记录supplied。实际取到、实际提供与模型使用没有同源区分。 | B27/B39/B42/AU07按真实请求材料建立引用记录；不能简单把全部memory塞回首轮，也不能将ref存在或模型自报当作理解正确。后续memory_recall可补读，不消除初始供给记录失真。 |
| F05 时间顺序冒充输入绑定（B42） | M3。[evidence_chain](../scripts/lib/quality/evidence_chain.mjs) 398–426可按time_order关联，527–531据ordered+real认可。合成元数据中明确 request_observation_refs=[]，当前函数仍返回 binding_status=verified。见 纯函数证据（`../artifacts/task-audit/2026-10-30-principles/b42-probe.json`）；没有真实provider调用或整体release PASS结论。 | 时间先后只能支持排序，不能证明观察进入该请求。B42与B39应按真实请求材料同源关联；缺关联和明确未包含须诚实处理，先防止证据地基把未证明之事标已验证。 |
| F06 全书进度代替本轮目标与记忆适用性（AU09/CA02/B64） | M1/M3。[MemoryRecallRepo](../apps/novel_persistence/lib/novel_persistence/memory_recall_repo.ex) 40–74以max已采纳章过滤；[creative_facts](../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex) 125–134无目标/窗口；[专业消费](../apps/novel_application/lib/novel_application/turn_execution_service.ex) 1188–1196只传work_id。作者回旧章时不能一概当作最新进度。 | B64的修复方向正确；按真实目标/未知位置/历史查询分工供给适用材料，不删除历史，也不新增专用时间线包来掩盖现有读取边界。 |
| F07 处理顺序冒充故事进度（B67承接的旧维护机制） | M3。[LedgerEntry](../apps/novel_domain/lib/novel_domain/ledger_entry.ex) 的最近出场/推进可被本次旧章覆盖，已登记ch10→处理ch3→ch12误判停滞的纯函数反例。不是页面或数据库复现。 | B67方向正确；APP应计算当前有效事实的派生进度，不能让模型猜账面真假。保留来源/版本、旧贡献失效与作者裁决，不能只取max或补一条trace就关闭。 |
| F08 字符串前缀冒充本机来源（B65承接的旧边界） | M4。现有 [CORSPlug](../apps/novel_web/lib/novel_web/plugs/cors_plug.ex) 以starts_with接受伪localhost/127/tauri后缀；B65已登记纯表达式证据，未进行网络攻击。 | B65方向正确；权限边界应由APP精确保证，不交模型判断，也不能只凭“机械检查”称安全。HTTP/WS、最终配置、合法客户端与身份边界须分别核实。 |
| F09 持久角色指纹校验仍可放宽（B47） | M3/M4。[AdoptionRepository](../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex) 1675–1677整体指纹不匹配仍可因old_role相同放行，与已确认C07=A不同；入口gate存在不代替持久/竞争窗口证明。 | B47新裁决方向正确，需完成既定整体基线与原子性/幂等后果；不是让模型自报是否过期，也不是删除fallback就声称整条采纳已验证。 |

以上问题分别属于认知责任越界、可信供给/证据失真或事实/权限边界实现缺陷。后两类不说明其任务目标错误，却会破坏元原则赖以成立的条件；不得因“只是机械bug”而免检，也不得据此要求模型接管版本比较或权限判断。

### 16.5 需要校准的方向与既有政策

- **专业路径的取证自主性**：WR01/WR02、plot_outline/prose profile及旧Context切片的当前代码仍预选材料、限定可用目标/固定专业步骤；B39应闭合模型发现缺口、补读和真实观察回流。既有carry按证据迁移，不直接删除；新余项不能默认继续扩“planner补四段资料”或专用包。
- **已批准的机械创作政策**：CA04/B11A收官守则、VS-00F情绪词面匹配必须审查其向作者/模型宣称的语义和当前brief优先级。保留原作者政策、ADR-0026确定性规则与LOW采纳；词面匹配信号不能无说明地等同情绪语义已经实现，进度阈值也须明确是作者约束还是创作建议。必要时复核具体契约，不能借审计直接改交LLM或重置裁决。
- **来源、类型与保护阈值**：Q3C的指代词/8字/40字规则可误拒含“刚才”的短原文；AU08/B30后继按标题“卷蓝图”等词否决对象类别；B35通用50%长度下限需区分截断丢稿与明确大幅缩写。各安全目标应保留，但词法/长度代理不能自动获得完整语义决定权；先核实际保留字/能力边界和合法反例，不一刀切删除守卫。
- **步内预算和验收见证**：D5的provider事件已补计失败调用，问题在同一步递归子调用前的额度准入；有限递归不等于满足run额度。B41允许runner见证且会拒空目录，应明确“未探测到文件”与“真实必需证据缺失”的界限；本轮没有证明它发生了整体假PASS，也不否定合法见证。
- **能力与验收边界**：订阅provider UI与未实现OAuth/专用传输的限制需如实表达；StructurePanel隐藏data-archive元数据被验收助手消费，须核真实产品用途，不能只因是data-*就删除，也不能因该场景另用了可见文本就免查。
- **旧任务恢复入口**：旧persona的form_frame/stub正则锚点要求已有B27后续规则覆盖；旧两段式流式任务、judgment恢复CP和v3 DAG“排序/状态总表”入口需就地回链最新执行源。它们不能作为恢复旧协议的理由。这里明确是历史/导航风险，不冒充现役代码已经退回两段式。

### 16.6 处理顺序建议与本轮边界

1. 先明确并修正 F01/F02 的语义与授权范围责任，以及 F03–F05 的可信输入/证据判据，再用真实场景验证；这些直接影响“模型据什么判断”与“系统是否真的尊重作者条件”。不以增加更多字段、关键词例外或单纯提高测试通过率替代责任纠偏。
2. B64/B67/B65/B47继续按已登记修复范围闭合事实和权限基础；B39推进通用求证，WR/CA余项在同一方向下迁移。新的schema必须服务这些真实producer、边界与消费者，而不是反向创造业务。
3. 对收官/情绪/来源启发式等已批准政策与边界张力，先给具体语义、反例和可比较影响，再按原裁决流程修订；不将本次审查当作自动放宽或撤销授权。
4. 延期能力已按未来方向审查，但仍保持原触发条件；本轮不启动Experience Engine、多Agent/24x7、批量长跑、外部搜索或数据修复。

上述是审查处置建议。当前任务状态、执行队列和既有完成/失败证据未改；本轮只新增本节审计记录与导航。完整功能验收、真实模型行为和文学质量仍需各原任务的证据，不能用本次静态审查代签。

### 16.7 逐任务记录

下表覆盖全部222份。标签“未见偏离”只对应本行已核范围；“现役偏离”可出现在正确的修复任务上，表示它承接的旧机制仍有问题。完整代码/引文/限制见机器记录，不把文件定位或历史状态当作审查结果。

#### 治理与整合（6份）

| 原任务 | 原则核对结论 | 核对方式 | 决策方向与范围说明 |
|---|---|---|---|
| [2026-06-14-design-v2-to-v3-absorption.md](2026-06-14-design-v2-to-v3-absorption.md) | 所核范围未见偏离 | 计划/治理方向 | 历史吸收按创作伙伴/权威边界保留领域知识；不是恢复旧Router或照旧11条继续实现。 |
| [2026-10-27-design-to-execution-reconciliation.md](2026-10-27-design-to-execution-reconciliation.md) | 所核范围未见偏离 | 计划/治理方向 | 按真实消费者分配任务并保留延期；覆盖矩阵不授权为凑字段造功能，非产品完成。 |
| [NEXT.md](NEXT.md) | 所核范围未见偏离 | 计划/治理方向 | 首批schema映射服务真实裁决/运行状态/五账消费者；条件项不自动开启，状态回原任务。 |
| [README.md](README.md) | 所核范围未见偏离 | 计划/治理方向 | 排期与执行真源分工避免重复权威；准入依真实下一步与完整范围，不以数量推进产品。 |
| [slices/README.md](slices/README.md) | 所核范围未见偏离 | 计划/治理方向 | 索引保留历史角色，七问含探索与完整闭环；不为模板预建抽象或以缩范围换完成。 |
| [slices/v3/README.md](slices/v3/README.md) | 需校准/复核 | 计划/治理方向 | 页首仍把DAG写成排序和状态总表，页尾又说明历史；恢复导航口径需统一。 |

#### B/CA及边界任务（56份）

| 原任务 | 原则核对结论 | 核对方式 | 决策方向与范围说明 |
|---|---|---|---|
| [slices/B11A-volume-blueprint.md](slices/B11A-volume-blueprint.md) | 需校准/复核 | 现役代码 | 现役收官守则确有APP阈值化创作策略；已有作者批准且含明示例外，需核与当前意图的优先级，不能按机械/已批自动通过。 |
| [slices/B11C-scene-craft-completion.md](slices/B11C-scene-craft-completion.md) | 所核范围未见偏离 | 现役代码 | 已核现役场级字段由规划文本解析、投影到writer；APP未补写因果/感官内容，模型继续负责创作。 |
| [slices/B11D-quality-field-granularity.md](slices/B11D-quality-field-granularity.md) | 所核范围未见偏离 | 现役代码 | 已核现役finding场标签从真实场边界或brief引用映射，语义质量仍交evaluator；不会凭空制造场对象。 |
| [slices/B13B-adr-enforcement-reconciliation.md](slices/B13B-adr-enforcement-reconciliation.md) | 所核范围未见偏离 | 当前替代链 | 现治理区分已裁决/待实现/历史证据，最新Accepted与原owner优先；引用存在性门禁不被当作运行正确性或作者批准。 |
| [slices/B21-first-append-scene-naming.md](slices/B21-first-append-scene-naming.md) | 所核范围未见偏离 | 现役代码 | 只修整章正文的真实场名归属，机械命名不替模型创作；历史证据按原范围保留。 |
| [slices/B22-provider-liveness-and-budget-policy.md](slices/B22-provider-liveness-and-budget-policy.md) | 所核范围未见偏离 | 现役代码 | 现役时钟按wire存活、显式deadline及取消控制资源，未见以文本内容决定创作步骤；非流式与自适应仍有限制。 |
| [slices/B23-awaiting-author-reason-and-exit-surface.md](slices/B23-awaiting-author-reason-and-exit-surface.md) | 所核范围未见偏离 | 现役代码 | 现役计划未完成先允许模型重规划；预算不足才以结构事实停等，UI显示真实summary，未给模型预制创作内容。 |
| [slices/B24-exploration-chapter-full-read.md](slices/B24-exploration-chapter-full-read.md) | 所核范围未见偏离 | 现役代码 | 已核当前chapter_read按真实章返回页范围/来源与续读，不替模型判断哪些事实相关；全Run预算另属B39。 |
| [slices/B25-chapter-identity-unification.md](slices/B25-chapter-identity-unification.md) | 所核范围未见偏离 | 现役代码 | APP统一章身份、歧义与事务，模型继续决定创作；机械寻址不替代相关性判断。 |
| [slices/B26-single-call-judgment-protocol.md](slices/B26-single-call-judgment-protocol.md) | 需校准/复核 | 现役代码 | 单调用/共享语义的目标合理，但当前主链受后置词法语义门影响；具体冲突归B33/B29/B30，不重复计根因。 |
| [slices/B27-systematic-prompt-and-intent-integration.md](slices/B27-systematic-prompt-and-intent-integration.md) | 需校准/复核 | 现役代码 | 单调用/共享语义的目标合理，但当前主链受后置词法语义门影响；具体冲突归B33/B29/B30，不重复计根因。 |
| [slices/B28-whole-chapter-revision.md](slices/B28-whole-chapter-revision.md) | 现役关键机制偏离 | 现役代码 | 整章材料与采纳目标合理，但现役范围选择按词命中；否定整章的原话仍可被扩大为whole_chapter，保护面随之改变。 |
| [slices/B29-existing-character-role-revision.md](slices/B29-existing-character-role-revision.md) | 现役关键机制偏离 | 现役代码 | 任务意图是提供真实维护能力，但当前词法后置门也拦截明确只讨论/解释的回复；不能以机械校验名义代替语义判断。 |
| [slices/B30-chapter-structure-maintenance.md](slices/B30-chapter-structure-maintenance.md) | 现役关键机制偏离 | 现役代码 | 任务意图是提供真实维护能力，但当前词法后置门也拦截明确只讨论/解释的回复；不能以机械校验名义代替语义判断。 |
| [slices/B31-author-reply-run-binding.md](slices/B31-author-reply-run-binding.md) | 所核范围未见偏离 | 现役代码 | 已核按问题身份、作者焦点和已接受的活动序选择输入对象，发送与版本检查消费同一run；未用文字类型决定创作能力。 |
| [slices/B33-authoring-intent-judgment-reliability.md](slices/B33-authoring-intent-judgment-reliability.md) | 现役关键机制偏离 | 现役代码 | 目标是可靠达成请求，但现役后置词法门把条件意图和据证无变化回复锁为execute/澄清，已确认M2/M4冲突。 |
| [slices/B34-author-intent-corpus-validation.md](slices/B34-author-intent-corpus-validation.md) | 所核范围未见偏离 | 现役代码 | 现分类脚本只是离线覆盖分析，确定性分支在test/support；语料关键词没有因此成为生产意图路由，存疑模型结果仍保留。 |
| [slices/B35-revision-adoption-scope-integrity.md](slices/B35-revision-adoption-scope-integrity.md) | 需校准/复核 | 现役代码 | 现役覆盖/版本校验保护真实正文，但通用“少于一半即不完整”把长度当完整性；明确大幅缩写的授权语义仍需复核。 |
| [slices/B36-localized-revision-algorithm.md](slices/B36-localized-revision-algorithm.md) | 所核范围未见偏离 | 现役代码 | 已核局部编辑纯算法按版本/显式范围校验字节，未决定改写意义；可用表达范围有限，不冒充所有修订已核。 |
| [slices/B37-acceptance-wait-supervision.md](slices/B37-acceptance-wait-supervision.md) | 所核范围未见偏离 | 现役代码 | 已核外部等待/进程监督，不决定故事或替模型出答案；验收硬窗口须与批准运行预算区分，非产品存活策略。 |
| [slices/B38-world-rule-save-intent.md](slices/B38-world-rule-save-intent.md) | 所核范围未见偏离 | 计划/治理方向 | 仅在真实保存需求或产品链复现后核因，不把单次模型异常变成预制能力或关键词映射。 |
| [slices/B39-evidence-seeking-authoring.md](slices/B39-evidence-seeking-authoring.md) | 所核范围未见偏离 | 计划/治理方向 | 直接让模型发现信息缺口、取证并据证创作；APP提供最小底座、真实观察和有界权威边界。 |
| [slices/B40-judgment-era-acceptance-reanchor.md](slices/B40-judgment-era-acceptance-reanchor.md) | 所核范围未见偏离 | 现役代码 | 现候选title/pitch由模型directions映射过滤，没有执行旧APP补方向；C06后续退役与替代证据仍待做，未实现不等于方向违规。 |
| [slices/B41-quality-evidence-foundation.md](slices/B41-quality-evidence-foundation.md) | 需校准/复核 | 现役代码 | manifest/verdict/聚合已分缺证据和模型层；deterministic入口将runner成功视作required全部见证，需明确合法见证与真缺证据的边界。 |
| [slices/B42-model-behavior-evidence-tier.md](slices/B42-model-behavior-evidence-tier.md) | 现役关键机制偏离 | 现役代码 | 证据层目标合理，但现役基础件可把“先观察后调用”判成binding verified，显式空请求引用仍被回填，违反M3。 |
| [slices/B43-gate-order-residual.md](slices/B43-gate-order-residual.md) | 所核范围未见偏离 | 现役代码 | 已核现役GateOrder的结构/权限检查方向；统一reply_only新producer仍待任务实施，未据此宣布全链合规。 |
| [slices/B44-persistence-transition-boundary.md](slices/B44-persistence-transition-boundary.md) | 所核范围未见偏离 | 现役代码 | 持久转换和回滚守住已接受维护政策，机械状态检查不替作者作故事裁决。 |
| [slices/B45-schema-legacy-governance.md](slices/B45-schema-legacy-governance.md) | 所核范围未见偏离 | 计划/治理方向 | 字段状态连接真实生产者、校验与消费者，不为形式完整扩知识模型或恢复旧流程。 |
| [slices/B46-persistent-adoption-inbox.md](slices/B46-persistent-adoption-inbox.md) | 所核范围未见偏离 | 计划/治理方向 | 恢复同一待采纳对象供作者继续裁决，保持待定/确认分离，不自动升级为作品事实。 |
| [slices/B47-canon-freshness-and-conflict-detection.md](slices/B47-canon-freshness-and-conflict-detection.md) | 现役关键机制偏离 | 现役代码 | B47/C07修复方向正确；现役持久入口在整体指纹不匹配时仍可凭old_role放行，不能以已有domain比较代签权威边界。 |
| [slices/B48-character-revision-noop-and-ambiguity.md](slices/B48-character-revision-noop-and-ambiguity.md) | 所核范围未见偏离 | 计划/治理方向 | 按真实身份确认无需修改，尊重跨轮消歧，避免作者处理伪候选或反复解释。 |
| [slices/B49-core-semantics-and-adr-review.md](slices/B49-core-semantics-and-adr-review.md) | 所核范围未见偏离 | 计划/治理方向 | 最新R1–R7区分模型计划、系统决定与真实来源；统一裁决不恢复形式主义空对象。 |
| [slices/B50-multi-agent-current-boundary.md](slices/B50-multi-agent-current-boundary.md) | 所核范围未见偏离 | 计划/治理方向 | C05=B先支持统一AgentRun创作/求证；独立多角色和24x7须真实收益与权限预算后再开放。 |
| [slices/B51-tech-stack-current-rebase.md](slices/B51-tech-stack-current-rebase.md) | 所核范围未见偏离 | 计划/治理方向 | 按真实消费者校正技术承诺，避免旧依赖反向规定产品；先取证再作去留和数据操作选择。 |
| [slices/B52-longrun-batch-draft.md](slices/B52-longrun-batch-draft.md) | 所核范围未见偏离 | 计划/治理方向 | 批量逐单元复用单章和通用求证，保留预算恢复与逐章采纳，无真实需求时不扩运行时。 |
| [slices/B53-p2-500k-milestone.md](slices/B53-p2-500k-milestone.md) | 所核范围未见偏离 | 计划/治理方向 | 长篇按真实连续创作和恢复取证，不用脚本堆字代替伙伴能力；预算和文学评价独立。 |
| [slices/B54-continuity-time-and-state.md](slices/B54-continuity-time-and-state.md) | 所核范围未见偏离 | 计划/治理方向 | 先证明模型能通用取证，再按真实缺口决定时间读模型，不由对象名驱动建表或预装答案。 |
| [slices/B55-style-objects-and-consumption.md](slices/B55-style-objects-and-consumption.md) | 所核范围未见偏离 | 计划/治理方向 | 风格由真实编辑需求拉动；作者当前brief属Base，旧样本按需取证而非默认扩包。 |
| [slices/B56-quality-maintenance-gates.md](slices/B56-quality-maintenance-gates.md) | 所核范围未见偏离 | 计划/治理方向 | 模型查证并提出语义冲突，APP守确定性边界、作者裁决，不以形式指标替代作品判断。 |
| [slices/B57-sec-injection-boundary.md](slices/B57-sec-injection-boundary.md) | 所核范围未见偏离 | 计划/治理方向 | 验证观察指令不能提升权限，不以关键词黑名单替代创作判断，也不预建空Guard。 |
| [slices/B58-human-approval-policy-unification.md](slices/B58-human-approval-policy-unification.md) | 所核范围未见偏离 | 计划/治理方向 | 批准对象、版本和结果可核验；低风险按已接受政策，不把模型每步判断变成作者确认。 |
| [slices/B59-agent-run-step-trace-persistence.md](slices/B59-agent-run-step-trace-persistence.md) | 所核范围未见偏离 | 现役代码 | 补真实内部步trace持久链，让观察和动作可回查，不伪造行为或为验收重建执行轨道。 |
| [slices/B60-backend-dialyzer-baseline.md](slices/B60-backend-dialyzer-baseline.md) | 所核范围未见偏离 | 现役代码 | 现类型门配置未全局ignore，关键只读修订拒绝已是解释性错误；类型治理不以工具分数改变创作语义或作者权限。 |
| [slices/B61-native-acceptance-driver-coverage.md](slices/B61-native-acceptance-driver-coverage.md) | 所核范围未见偏离 | 现役代码 | 现原生驱动/证据按外部AX、实际窗口、等待与传输事实判定，明确替身机制范围；无新运行不等于职责方向未知。 |
| [slices/B62-native-coverage-b40-family.md](slices/B62-native-coverage-b40-family.md) | 所核范围未见偏离 | 现役代码 | 现二批沿同一外部原生规则和聊天族证据脚本，保留驱动面/模型层区别，不凭旧PASS刷新当前有效性。 |
| [slices/B63-known-gaps-remediation.md](slices/B63-known-gaps-remediation.md) | 所核范围未见偏离 | 现役代码 | 已核R2现役链以正文artifact构造评审任务，失败不回退turn_id；配置语义评估时明确unavailable，未冒充模型判断完成。 |
| [slices/B64-coordinate-aware-memory-consumption.md](slices/B64-coordinate-aware-memory-consumption.md) | 现役关键机制偏离 | 现役代码 | B64修复方向符合元原则；现役目标记忆消费仍缺真实作用坐标/有效窗，不能把待办规划计为当前机制通过。 |
| [slices/B65-local-http-websocket-origin-boundary.md](slices/B65-local-http-websocket-origin-boundary.md) | 现役关键机制偏离 | 现役代码 | B65拟修来源边界方向合理；现役前缀守卫不能兑现声明的可信来源，属于权威/隔离护栏问题。 |
| [slices/B66-local-workspace-backup-restore.md](slices/B66-local-workspace-backup-restore.md) | 所核范围未见偏离 | 计划/治理方向 | 备份保护作者事实和待处理状态，先定范围与覆盖政策，不恢复时自动重放模型或采纳。 |
| [slices/B67-revision-aware-ledger-maintenance.md](slices/B67-revision-aware-ledger-maintenance.md) | 现役关键机制偏离 | 现役代码 | B67修复方向合理；现役机械维护仍把处理顺序当最近故事进度，真实来源事实未满足，规划不能代签修复。 |
| [slices/B68-experience-rule-governance.md](slices/B68-experience-rule-governance.md) | 所核范围未见偏离 | 计划/治理方向 | 模型提炼有出处经验，作者决定规则权威；通用读取与延期边界防止自动永久偏好或政策。 |
| [slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md](slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md) | 需校准/复核 | 现役代码 | 旧关闭权偏差与新统一裁决承接未标明；需澄清恢复口径，不能将旧豁免视作永久规则。 |
| [slices/CA01-planning-context-completion.md](slices/CA01-planning-context-completion.md) | 需校准/复核 | 计划/治理方向 | 既有carry可保留按证据迁移；未执行planner四段补料余项仍默认APP预装知识，应回接B39最小底座/模型求证与真实消费。 |
| [slices/CA02-writing-facts-context.md](slices/CA02-writing-facts-context.md) | 现役关键机制偏离 | 现役代码 | 当前事实段同源不等于适用：未读目标窗却将记忆标成必须遵循的事实，窗口外知识会失去适用性证据；B64待修。 |
| [slices/CA03-carry-selection-registry.md](slices/CA03-carry-selection-registry.md) | 所核范围未见偏离 | 现役代码 | 当前登记表确实是固定调用点携带选择，但此任务只统一存量行为与诚实可见性；相关性和新增供给不能由登记表自证。 |
| [slices/CA04-carry-gap-closure.md](slices/CA04-carry-gap-closure.md) | 需校准/复核 | 现役代码 | 现役收官守则确有APP阈值化创作策略；已有作者批准且含明示例外，需核与当前意图的优先级，不能按机械/已批自动通过。 |

#### 作者/系统旅程与采纳任务（90份）

| 原任务 | 原则核对结论 | 核对方式 | 决策方向与范围说明 |
|---|---|---|---|
| [slices/AU01-empty-message-guard.md](slices/AU01-empty-message-guard.md) | 所核范围未见偏离 | 现役代码 | 空输入仅机械阻断；有效输入回到模型判断，不把无MicroPlan误读为无reply_only裁决。 |
| [slices/AU01-file-level-closure.md](slices/AU01-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 自然聊天、无副作用和同源恢复的方向保留；旧文件级通过不替代B43统一裁决及后继trace证据。 |
| [slices/AU01-frame-validation-friendly-error.md](slices/AU01-frame-validation-friendly-error.md) | 所核范围未见偏离 | 现役代码 | 非法结构/授权语义由APP拒绝，友好错误不编造创作结论；现役判断协议是后继校验入口。 |
| [slices/AU01-garbage-json-recovery.md](slices/AU01-garbage-json-recovery.md) | 所核范围未见偏离 | 当前替代链 | 旧frame JSON场景已被重锚/退役；现役纯文本和原生工具响应不能重新套强制frame JSON。 |
| [slices/AU01-ordinary-chat-two-turn-roundtrip.md](slices/AU01-ordinary-chat-two-turn-roundtrip.md) | 所核范围未见偏离 | 现役代码 | 两轮自然聊天由模型出字、APP记录回传；普通回复不执行业务但仍须按ADR0031统一裁决。 |
| [slices/AU01-turnresult-recorder-ui-consistency.md](slices/AU01-turnresult-recorder-ui-consistency.md) | 所核范围未见偏离 | 现役代码 | 任务方向与现役关键链均明确：模型结果原文经记录事务存储，实时UI与恢复UI读取同一assistant文本；不因未跑当前页面就把原则方向留未判。 |
| [slices/AU02-candidate-adoption-bridge.md](slices/AU02-candidate-adoption-bridge.md) | 所核范围未见偏离 | 现役代码 | 讨论选择和采用明确分开，APP校验服务端动作而不替作者采纳；方向持久语义另有原owner。 |
| [slices/AU02-candidate-fallback-ui.md](slices/AU02-candidate-fallback-ui.md) | 所核范围未见偏离 | 当前替代链 | 旧APP补创意目标已由C06否决；现役候选转换未调用兜底，保留失败/纠错完整后果。 |
| [slices/AU02-candidate-multiturn-context.md](slices/AU02-candidate-multiturn-context.md) | 所核范围未见偏离 | 现役代码 | 当前继续讨论入口发送所选模型候选的可见标题/简介及稳定selection refs；普通后续输入不默认附selection，历史摘要供模型继续判断而不自动采纳。 |
| [slices/AU02-candidate-schema-codegen.md](slices/AU02-candidate-schema-codegen.md) | 所核范围未见偏离 | 现役代码 | schema只约束模型候选结构与未采纳身份，不替模型写创意或决定采用。 |
| [slices/AU02-file-level-closure.md](slices/AU02-file-level-closure.md) | 所核范围未见偏离 | 当前替代链 | 文件级历史探索矩阵须按新协议重读；primary与APP补候选不能作为恢复施工要求。 |
| [slices/AU02-freeform-followup-after-candidate.md](slices/AU02-freeform-followup-after-candidate.md) | 所核范围未见偏离 | 现役代码 | 自然追问不隐式选择或采纳候选，作者无需按卡片轨道走，符合自然创作伙伴方向。 |
| [slices/AU02-natural-exploration-no-slot-form.md](slices/AU02-natural-exploration-no-slot-form.md) | 所核范围未见偏离 | 当前替代链 | 不把缺槽变表单的意图仍有效；旧primary/no工具断言不能限制现役模型必要的只读取证。 |
| [slices/AU02-unadopted-candidate-no-reading-fact.md](slices/AU02-unadopted-candidate-no-reading-fact.md) | 所核范围未见偏离 | 现役代码 | 候选仅供讨论，未采纳不进入权威正文；机械隔离保护作者作品裁决权。 |
| [slices/AU03-branch-from-history.md](slices/AU03-branch-from-history.md) | 所核范围未见偏离 | 现役代码 | 历史只读并通过明确操作开新会话，来源可追而不复制旧内容冒充当前事实。 |
| [slices/AU03-current-work-archive-evidence-entry.md](slices/AU03-current-work-archive-evidence-entry.md) | 所核范围未见偏离 | 现役代码 | 区分当前作品、当前会话与历史回看；证据入口修复不把历史artifact自动升级为现役。 |
| [slices/AU03-file-level-closure.md](slices/AU03-file-level-closure.md) | 现役关键机制偏离 | 现役代码 | 新余项明确读取失败与缺事实分开、搜索只读；当前错误供给链仍有元原则冲突，不能因旧闭环豁免。 |
| [slices/AU03-session-history-readonly.md](slices/AU03-session-history-readonly.md) | 所核范围未见偏离 | 现役代码 | 历史回看不恢复旧授权或pending，当前会话按真实身份恢复，不替模型建立错误作品背景。 |
| [slices/AU03-session-new-active.md](slices/AU03-session-new-active.md) | 所核范围未见偏离 | 现役代码 | 会话创建只管理真实身份/生命周期；不继承旧transcript来填充新会话知识。 |
| [slices/AU04-AU06-author-action-binding.md](slices/AU04-AU06-author-action-binding.md) | 所核范围未见偏离 | 现役代码 | 授权动作、幂等、版本与确认后re-gate属于APP责任；继续矩阵先核B43/B58现役producer，不复活旧等待模型。 |
| [slices/AU04-file-level-closure.md](slices/AU04-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 计划不自批权限，作者确认与真实执行分层；历史确认矩阵不等同所有新回合语义已实现。 |
| [slices/AU05-adoption-safety-freshness.md](slices/AU05-adoption-safety-freshness.md) | 所核范围未见偏离 | 当前替代链 | 旧高风险方向producer已退役，安全目标由B43/B47/B58与实际采纳链续接，不能伪造高风险候选复原场景。 |
| [slices/AU05-canon-conflict-recovery.md](slices/AU05-canon-conflict-recovery.md) | 所核范围未见偏离 | 现役代码 | 结构化身份/版本证据驱动拒绝或作者覆盖，不让模型文案自行批准canon；自动检测范围仍按B47。 |
| [slices/AU05-conflict-cross-work-recovery.md](slices/AU05-conflict-cross-work-recovery.md) | 所核范围未见偏离 | 现役代码 | 跨作品/冲突来源机械拦截是安全边界，不是APP裁定创作内容；恢复不静默写入。 |
| [slices/AU05-file-level-closure.md](slices/AU05-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 产出和采纳事实分开，持久待办/过期/投影分别有owner；文件级done不覆盖所有后续。 |
| [slices/AU05-stale-conflict-cross-work-freshness.md](slices/AU05-stale-conflict-cross-work-freshness.md) | 所核范围未见偏离 | 现役代码 | 旧来源不得静默变当前授权；任务以真实版本/作用域为边界，B47续接自动快照计算。 |
| [slices/AU06-file-level-closure.md](slices/AU06-file-level-closure.md) | 所核范围未见偏离 | 当前替代链 | 保留旧confirmation lifecycle证据；现役ask_author/AgentRun恢复需读B26/DS03，不强造所有回合active behavior。 |
| [slices/AU07-behavior-trace-terminal-replay.md](slices/AU07-behavior-trace-terminal-replay.md) | 所核范围未见偏离 | 现役代码 | 真实取消/终态留痕、无provider回放，APP解释保存事实而非补写模型思路。 |
| [slices/AU07-file-level-closure.md](slices/AU07-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 最新B59/B61承接及旧gate场景退役已区分；继续双视图/多类型时只消费真实producer。 |
| [slices/AU07-gate-reason-why.md](slices/AU07-gate-reason-why.md) | 所核范围未见偏离 | 当前替代链 | 旧action_scope降级已退役；解释门禁仍有效，但不得为旧页面证据恢复不存在的多步producer。 |
| [slices/AU07-partial-replay-ui.md](slices/AU07-partial-replay-ui.md) | 所核范围未见偏离 | 现役代码 | 缺引用显示partial且不重调模型，明确证据不足，符合M3而非补齐假回放。 |
| [slices/AU07-state-trace-adoption-replay.md](slices/AU07-state-trace-adoption-replay.md) | 所核范围未见偏离 | 现役代码 | 采纳与投影引用真实状态变化，回放不产生新内容或新权威事实。 |
| [slices/AU07-trace-query-scope-negative-matrix.md](slices/AU07-trace-query-scope-negative-matrix.md) | 所核范围未见偏离 | 现役代码 | scope隔离和拒绝是机械身份校验，保护作者作品边界，不代模型解释内容。 |
| [slices/AU07-trace-replay-integrity.md](slices/AU07-trace-replay-integrity.md) | 所核范围未见偏离 | 现役代码 | 当前P1按真实producer和版本核回放，B43/B39/VS00F分责，不把查询可见当模型已使用。 |
| [slices/AU08-file-level-closure.md](slices/AU08-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 阅读消费已采纳事实，当前失败恢复明确未知/旧版本，未以读模型状态代作者采纳。 |
| [slices/AU08-reading-return-context.md](slices/AU08-reading-return-context.md) | 所核范围未见偏离 | 现役代码 | 返回仅恢复同一作品会话，不隐式发送或执行；投影失败等仍由原owner补。 |
| [slices/AU08-volume-structured-planning.md](slices/AU08-volume-structured-planning.md) | 需校准/复核 | 现役代码 | 模型给出卷章规划、作者采纳、APP解析并维护身份/seq的方向合理；现役后继另有按标题词面否决已声明chapter对象的规则，需与类型契约澄清。 |
| [slices/AU09-AU03-session-memory-layering.md](slices/AU09-AU03-session-memory-layering.md) | 现役关键机制偏离 | 现役代码 | 来源分层目标正确，但现役memory refs与实际判断内容不一致，旧通过不能豁免当前M3供给核对。 |
| [slices/AU09-archive-memory-roundtrip.md](slices/AU09-archive-memory-roundtrip.md) | 所核范围未见偏离 | 现役代码 | 模型产设定、作者采纳、APP按显式类型物化；后续模型消费不能只由档案可见或召回日志代签。 |
| [slices/AU09-archive-stats-current.md](slices/AU09-archive-stats-current.md) | 所核范围未见偏离 | 现役代码 | 档案统计来自当前权威数据，不由APP虚构创作事实；待审入口和模型使用是独立后果。 |
| [slices/AU09-character-candidate-per-item-adoption.md](slices/AU09-character-candidate-per-item-adoption.md) | 所核范围未见偏离 | 现役代码 | 当前代码把独立候选拆为set::item身份和单item载荷，动作/采纳按目标单元处理；APP没有以集合存在替作者挑选角色。 |
| [slices/AU09-character-dossier-roundtrip.md](slices/AU09-character-dossier-roundtrip.md) | 所核范围未见偏离 | 现役代码 | 角色主体从已采纳character_seed写入Character，并由档案/探索读同源字段；专业能力不等于另建角色Agent。后续关系/演化消费者仍按原条件推进。 |
| [slices/AU09-character-role-taxonomy-protagonist-policy.md](slices/AU09-character-role-taxonomy-protagonist-policy.md) | 所核范围未见偏离 | 现役代码 | 当前叙事角色只接受结构化合法值，缺省为nil；主角事实按已采纳PROTAGONIST筛选而非首行默认。查询提示追加的是明确事实边界，不在该路径改写角色。 |
| [slices/AU09-cross-work-memory-isolation.md](slices/AU09-cross-work-memory-isolation.md) | 所核范围未见偏离 | 现役代码 | work隔离是来源与权限边界；不把另一作品记忆供给模型，不替模型评判本作品相关性。 |
| [slices/AU09-file-level-closure.md](slices/AU09-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 治理、作用域和状态是APP边界；旧召回窗口/trace完成不外推当前模型实际材料与使用证明。 |
| [slices/AU09-memory-list-ux-redesign.md](slices/AU09-memory-list-ux-redesign.md) | 所核范围未见偏离 | 现役代码 | 颜色和筛选消费真实治理状态，作者判断管理对象，UI不选择小说语义或改召回策略。 |
| [slices/AU09-memory-management-workbench-entry.md](slices/AU09-memory-management-workbench-entry.md) | 所核范围未见偏离 | 现役代码 | 作者显式创建/确认/锁定/废弃记忆；APP状态门不把provider候选静默升级权威。 |
| [slices/AU09-memory-taxonomy-write-policy.md](slices/AU09-memory-taxonomy-write-policy.md) | 所核范围未见偏离 | 现役代码 | 类型映射和治理边界机械化；新CP2要求实际模型请求与通用观察消费，不能以写入行数充数。 |
| [slices/AU09-memory-trace-roundtrip.md](slices/AU09-memory-trace-roundtrip.md) | 现役关键机制偏离 | 现役代码 | 治理来源可追目标成立；当前reference在模型前记录且supplied ref与内容不齐，used表述需按M3收紧。 |
| [slices/AU09-validity-window-recall.md](slices/AU09-validity-window-recall.md) | 现役关键机制偏离 | 现役代码 | 有效窗是必要边界，但当前仍用最大已采纳章代目标坐标；B64已接债，现役偏差不能由历史closed遮蔽。 |
| [slices/AU09-work-direction-memory-recall.md](slices/AU09-work-direction-memory-recall.md) | 所核范围未见偏离 | 计划/治理方向 | 最新§6明确先冻结方向语义与通用消费，旧最新N条和枚举建议不再当基线；未来不应让APP预定全部相关方向。 |
| [slices/AU10-action-idempotency-stale-disabled.md](slices/AU10-action-idempotency-stale-disabled.md) | 需校准/复核 | 现役代码 | 动作身份/幂等是安全机械校验；旧后续建议为验收保留可重复点击需回链新红线，不自动改产品配合测试。 |
| [slices/AU10-file-level-closure.md](slices/AU10-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 当前矩阵只验证真实状态与授权消费，并与B43/投影/回放去重，不以卡片显示替代执行事实。 |
| [slices/AU10-workbench-recovery-disconnect-timeout.md](slices/AU10-workbench-recovery-disconnect-timeout.md) | 所核范围未见偏离 | 现役代码 | 失败/取消/断线不写作品，恢复不伪报成功；技术错误copy不冒充创作叙述。 |
| [slices/AU10-workbench-recovery-taskstate.md](slices/AU10-workbench-recovery-taskstate.md) | 所核范围未见偏离 | 现役代码 | 状态来自真实任务事件，FAILED不得被完成掩盖；未恢复无真实消费者的批量运行。 |
| [slices/AU10-workbench-render-stability.md](slices/AU10-workbench-render-stability.md) | 所核范围未见偏离 | 现役代码 | 性能任务的主要方向可由当前机制判断：稳定消息身份用于DOM保留，作者文本/执行语义未被渲染优化替换；条件重构不因历史测量自动开启。 |
| [slices/AU11-creative-partner-conversational-voice.md](slices/AU11-creative-partner-conversational-voice.md) | 需校准/复核 | 计划/治理方向 | 自然创作伙伴目标正确，但旧form_frame/stub锚点/no-tool待办须按B27当前语义重新限定后才能恢复。 |
| [slices/AU11-file-level-closure.md](slices/AU11-file-level-closure.md) | 所核范围未见偏离 | 当前替代链 | 文件已显式退役Envelope并指B27/B40；须核现役接线，不能因历史标签不审或复造旧对象。 |
| [slices/AU11-missing-workstate-policy.md](slices/AU11-missing-workstate-policy.md) | 所核范围未见偏离 | 现役代码 | 空作品不编造的重锚方向有效；读取失败不是空作品，当前共同context降级另有明确冲突owner。 |
| [slices/AU11-quality-diagnosis-message-envelope.md](slices/AU11-quality-diagnosis-message-envelope.md) | 所核范围未见偏离 | 现役代码 | 最新记录按真实reply来源/供给与实模分层重锚；不再恢复三层Envelope对象，质量取舍由模型完成。 |
| [slices/AU12-archive-concurrent-model-run-read-snapshot.md](slices/AU12-archive-concurrent-model-run-read-snapshot.md) | 需校准/复核 | 现役代码 | 同作品已有快照保留、更新/错误提示及跨作品清空的方向与当前机制相符；共享档案组件还把计数/身份写到隐藏data属性供验收读取，D4用途需单独核清。 |
| [slices/AU12-character-identity-merge.md](slices/AU12-character-identity-merge.md) | 所核范围未见偏离 | 现役代码 | 同名不自动合并，作者选择身份；APP确定性迁移别名/账面并让探索可达，遵守作者主权。 |
| [slices/AU12-correction-intent-roundtrip.md](slices/AU12-correction-intent-roundtrip.md) | 所核范围未见偏离 | 现役代码 | 修订从自然意图回主链并经采纳落位，最新P2要求档案/探索/实际模型同源，不能以pending卡代写入完成。 |
| [slices/AU12-file-level-closure.md](slices/AU12-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 档案展示与修改权分离，真正字段回写及模型消费在原P2接续，不把读取green当全部认知闭环。 |
| [slices/AU12-profile-read-failure-degrade.md](slices/AU12-profile-read-failure-degrade.md) | 所核范围未见偏离 | 现役代码 | UI读取失败不得伪装空档案；重试只读真实数据，APP不发明内容或生成成功结论。 |
| [slices/AU12-work-profile-overview.md](slices/AU12-work-profile-overview.md) | 所核范围未见偏离 | 现役代码 | Work字段只读展示服务作者核对，不由面板改canon；模型输入同源证明和修订落位仍须独立核。 |
| [slices/AU12-work-profile-status-isolation.md](slices/AU12-work-profile-status-isolation.md) | 所核范围未见偏离 | 现役代码 | accepted/tentative和作品scope是机械状态与身份，不用空字段或异作品数据补作者知识。 |
| [slices/Q1B-live-archive-recheck.md](slices/Q1B-live-archive-recheck.md) | 所核范围未见偏离 | 现役代码 | BIZ06已完成语义反例修复：模型消解指代、工具拿实际目标、APP投影真实回执；不重开旧失效批次。 |
| [slices/Q1C-adopted-content-revision.md](slices/Q1C-adopted-content-revision.md) | 所核范围未见偏离 | 现役代码 | 作者裁决保留/替代，版本与来源由APP守护；当前原生补验不缩减已采纳内容修订闭环。 |
| [slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md) | 所核范围未见偏离 | 现役代码 | 持久化转换矩阵保护作者采纳权；已授权LOW维护不自动违规，revive仍按既定延期。 |
| [slices/Q3B-capability-gap-exit.md](slices/Q3B-capability-gap-exit.md) | 所核范围未见偏离 | 当前替代链 | 诚实能力缺口目标保留，旧流程路径候选与call2形态已被Q3D/B26后继收敛，不能恢复为可采纳方向。 |
| [slices/Q3C-author-content-materialization.md](slices/Q3C-author-content-materialization.md) | 需校准/复核 | 现役代码 | 作者原文是合法创作来源，模型判意图、APP保真复制；current来源词法guard仍需复审而非因机械命名豁免。 |
| [slices/Q3D-message-outcome-roundtrip.md](slices/Q3D-message-outcome-roundtrip.md) | 所核范围未见偏离 | 现役代码 | 模型解释record_only/用途，APP记真实消息/运行/采纳与幂等；不从有卡或有文字推断作者已完成。 |
| [slices/SU01-api-key-secret-redaction.md](slices/SU01-api-key-secret-redaction.md) | 所核范围未见偏离 | 当前替代链 | secret脱敏目标有效；旧Keychain后续已被local-file决策替代，当前仍须查真实存储与输出边界。 |
| [slices/SU01-file-level-closure.md](slices/SU01-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 用户配置真实能力和secret边界，live/vendor条件保留；静态配置与离线matrix不证明真实账号可用。 |
| [slices/SU01-lmstudio-disconnected-health.md](slices/SU01-lmstudio-disconnected-health.md) | 所核范围未见偏离 | 现役代码 | 连接状态来自真实health，不静默换provider；属于能力底座而非创作相关性判断。 |
| [slices/SU01-provider-endpoint-validation.md](slices/SU01-provider-endpoint-validation.md) | 所核范围未见偏离 | 现役代码 | URL合法性是参数边界，APP拒绝非法地址不替模型决定创作；现役HTTP范围另由B65治理。 |
| [slices/SU01-provider-model-list-success.md](slices/SU01-provider-model-list-success.md) | 所核范围未见偏离 | 现役代码 | 模型列表由实际adapter返回而非前端编造；替身只证管线，未代签live服务。 |
| [slices/SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini.md](slices/SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini.md) | 需校准/复核 | 现役代码 | 统一Provider和独立secret的方向清楚；现役订阅项仍只有OpenAI兼容传输而在UI普通可选，需明确未实现OAuth/专用传输的能力状态，不能仅凭旧离线matrix判断完整可用。 |
| [slices/SU01-strata-local-models.md](slices/SU01-strata-local-models.md) | 所核范围未见偏离 | 当前替代链 | per-profile发现明确被统一后台替代；当前不能因旧任务完备就恢复扫描本机profile的实现。 |
| [slices/SU01-strata-local-provider.md](slices/SU01-strata-local-provider.md) | 所核范围未见偏离 | 现役代码 | 按最新统一后台提供真实模型目录与请求，不将旧端口/模型名作为恒定创作能力。 |
| [slices/SU02-artifact-projection-trace-isolation.md](slices/SU02-artifact-projection-trace-isolation.md) | 所核范围未见偏离 | 现役代码 | 跨作品隔离以真实身份约束所有结果/状态，APP不代作者跨作采纳或混入旧事实。 |
| [slices/SU02-empty-start-unnamed-work.md](slices/SU02-empty-start-unnamed-work.md) | 所核范围未见偏离 | 现役代码 | 空启动创建真实空作品身份是最低可用元数据，不补造故事内容；作者仍可命名和决策。 |
| [slices/SU02-file-level-closure.md](slices/SU02-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 作品scope和生命周期有明确事实源，P2损坏/恢复等未以13/13伪关闭，后续按真实范围核。 |
| [slices/SU02-pending-result-work-isolation.md](slices/SU02-pending-result-work-isolation.md) | 所核范围未见偏离 | 现役代码 | 迟到消息按原work/run归属，切换视图不改变生成内容或跨作品授权。 |
| [slices/SU02-work-lifecycle-management.md](slices/SU02-work-lifecycle-management.md) | 所核范围未见偏离 | 现役代码 | 新增/改名/移出由用户发起且保留身份，机械生命周期不等于APP代作者创作。 |
| [slices/SU02-work-restart-recovery.md](slices/SU02-work-restart-recovery.md) | 所核范围未见偏离 | 现役代码 | 恢复真实可用Work，不以lobby或已移出作品造状态；偏好落盘矩阵未自动升级为已验。 |
| [slices/SU03-assistant-display-name-boundary.md](slices/SU03-assistant-display-name-boundary.md) | 所核范围未见偏离 | 现役代码 | 当前显示名仅作为按work保存的本地UI偏好，被assistantRoleLabel消费；发送白名单payload不含该字段，静态边界足以判断不接管模型身份/认知。 |
| [slices/SU03-file-level-closure.md](slices/SU03-file-level-closure.md) | 所核范围未见偏离 | 现役代码 | 当前显示名仅作为按work保存的本地UI偏好，被assistantRoleLabel消费；发送白名单payload不含该字段，静态边界足以判断不接管模型身份/认知。 |
| [slices/SU04-desktop-sidecar-packaging.md](slices/SU04-desktop-sidecar-packaging.md) | 所核范围未见偏离 | 现役代码 | 当前启动/故障/退出是能力基础，先核真实状态；不借恢复默默重放创作或越过数据授权。 |

#### 运行时、正文、契约及v3任务（70份）

| 原任务 | 原则核对结论 | 核对方式 | 决策方向与范围说明 |
|---|---|---|---|
| [slices/D1-character-vacuum-closure.md](slices/D1-character-vacuum-closure.md) | 所核范围未见偏离 | 现役代码 | 角色缺席守则只解释真实快照；具名创作归模型、入档归作者，不把字段缺席直接当创作选择。 |
| [slices/D3-summary-maintenance-reliability.md](slices/D3-summary-maintenance-reliability.md) | 所核范围未见偏离 | 现役代码 | 摘要由模型生成，APP补做/失败容忍与后续读取提供可信材料，不把摘要存在当知识充分。 |
| [slices/D4-planner-transient-retry.md](slices/D4-planner-transient-retry.md) | 所核范围未见偏离 | 当前替代链 | 旧两段阶段仅留历史；现计划provider/结构错误共享一次重试额度并诚实失败。 |
| [slices/D5-inventory-thinking-model-adaptation.md](slices/D5-inventory-thinking-model-adaptation.md) | 需校准/复核 | 现役代码 | 盘点方向仍是模型提炼/作者采纳；现总账用provider事件补计失败调用，但步内递归子调用的预算准入边界仍需明确。 |
| [slices/D6-purpose-model-routing.md](slices/D6-purpose-model-routing.md) | 所核范围未见偏离 | 现役代码 | 用途路由服从作者配置，空表跟随全局不猜模型；剩余双模型UI观察不能由旧stub代签。 |
| [slices/D7-continuation-intent-safe-default.md](slices/D7-continuation-intent-safe-default.md) | 所核范围未见偏离 | 现役代码 | 续写/覆盖由模型表达，APP保护真实章身份、版本和显式作者采纳；机械解析不决定情节。 |
| [slices/DS01-decision-surface-schema-gate.md](slices/DS01-decision-surface-schema-gate.md) | 所核范围未见偏离 | 现役代码 | 现wire检测与运行状态契约服务真实消费，unknown不获得执行权；类型存在不代签接线。 |
| [slices/DS02-adoption-status-canonicalization.md](slices/DS02-adoption-status-canonicalization.md) | 所核范围未见偏离 | 现役代码 | 历史已知采纳状态只在读取归一，不改写原文和存量；不让呈现状态代替真实采纳。 |
| [slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md) | 所核范围未见偏离 | 现役代码 | 真实runtime、作用域与非空作者补充决定恢复；历史快照不能假装live。 |
| [slices/E2E01-file-level-closure.md](slices/E2E01-file-level-closure.md) | 所核范围未见偏离 | 当前替代链 | 现聚合按实际artifact、registry和版本证据计算，旧完成矩阵不作PASS依据；不再因缺本轮运行一律unknown。 |
| [slices/GATE-ORDER-CLOSURE-execution-gate-order-12.md](slices/GATE-ORDER-CLOSURE-execution-gate-order-12.md) | 所核范围未见偏离 | 现役代码 | 独立Orchestrator逐步审权并记录真实理由，模型不能自批执行；门禁不承担创作相关性选择。 |
| [slices/NEM04-scene-craft-planning.md](slices/NEM04-scene-craft-planning.md) | 所核范围未见偏离 | 现役代码 | 解析模型显式场次槽位并供后续消费；结构转换不替模型决定场景或人物行动。 |
| [slices/P1-chapter-adoption-reading.md](slices/P1-chapter-adoption-reading.md) | 所核范围未见偏离 | 现役代码 | 当前正文仅经作者采纳进入阅读事实，未采纳草稿与章节计划不能冒充已写正文。 |
| [slices/P1-chapter-draft-generation.md](slices/P1-chapter-draft-generation.md) | 所核范围未见偏离 | 现役代码 | 真实模型产物保持tentative；专业写作可补读范围仍有限，短稿通过不等于按需求证完成。 |
| [slices/P1-chapter-expansion.md](slices/P1-chapter-expansion.md) | 需校准/复核 | 现役代码 | 现稳定章ref承接早期续写；不恢复title猜归章，当前材料有效窗差距仍须B64。 |
| [slices/P1-chapter-plan-minimum.md](slices/P1-chapter-plan-minimum.md) | 所核范围未见偏离 | 现役代码 | 模型规划经采纳成为结构输入；parser不生成情节，但专业规划固定取材仍需校准。 |
| [slices/P1-prose-companion-artifacts.md](slices/P1-prose-companion-artifacts.md) | 所核范围未见偏离 | 现役代码 | 模型主产物/伴生items保留来源并默认tentative；作者逐项处置，不凑数或自动写canon。 |
| [slices/P1-prose-quality-evidence-and-scoped-revision.md](slices/P1-prose-quality-evidence-and-scoped-revision.md) | 所核范围未见偏离 | 现役代码 | 形式候选不是问题结论，语义evaluator须引用原文并限制范围；统计不代文学判断。 |
| [slices/P1-word-count-audit.md](slices/P1-word-count-audit.md) | 所核范围未见偏离 | 现役代码 | 字数/缺章/重复是可复算事实，现只统计已采纳正文，数值达标不等于文学收益。 |
| [slices/R10R11-VOLUME-DEBT-SCENARIO.md](slices/R10R11-VOLUME-DEBT-SCENARIO.md) | 所核范围未见偏离 | 现役代码 | 卷计划与事实差异产finding交作者，不静默改写卷；机械事实对照不替作者定方向。 |
| [slices/SI-001-scenario-invariants-i3-nonce.md](slices/SI-001-scenario-invariants-i3-nonce.md) | 所核范围未见偏离 | 现役代码 | nonce贯通只验证产物来源，不在产品中创造内容，不声称模型理解或文学质量。 |
| [slices/SI-002-scenario-invariants-ci-enforcement.md](slices/SI-002-scenario-invariants-ci-enforcement.md) | 所核范围未见偏离 | 当前替代链 | 旧Layer-A阶段不恢复，现CI分别强制三不变量；工程守卫不代模型创作。 |
| [slices/SI-003-scenario-invariants-i1-causal.md](slices/SI-003-scenario-invariants-i1-causal.md) | 所核范围未见偏离 | 当前替代链 | 当前I1允许合法作者原文字节；旧Provider-only表述不能否定作者创设权。 |
| [slices/SI-004-scenario-invariants-i2-variation.md](slices/SI-004-scenario-invariants-i2-variation.md) | 所核范围未见偏离 | 现役代码 | 两两差异与空产物拒绝是外部防伪计算，产品不得据验收分支硬编码创作。 |
| [slices/SI-model-behavior-contracts.md](slices/SI-model-behavior-contracts.md) | 所核范围未见偏离 | 现役代码 | 现探针复用生产planner形状；live/nightly仍依真实凭据资源，旧pass_rate不外推当前。 |
| [slices/UA01-CP5-durable-agent-run-resume.md](slices/UA01-CP5-durable-agent-run-resume.md) | 所核范围未见偏离 | 现役代码 | 现恢复区分live与持久状态，stale不静默继续，避免快照自授执行权。 |
| [slices/UA01-CP6-stream-cancel-readonly-batch.md](slices/UA01-CP6-stream-cancel-readonly-batch.md) | 所核范围未见偏离 | 现役代码 | 统一运行时提供作者取消/恢复并诚实回执；未据此声称所有vendor物理cancel均已验证。 |
| [slices/UA01-agent-plan-native-tool-calling.md](slices/UA01-agent-plan-native-tool-calling.md) | 所核范围未见偏离 | 当前替代链 | 现计划tool_prompt已用auto；旧forced方案不是恢复基线，结构校验不替模型规划。 |
| [slices/UA01-agentic-loop-plan-driven-execution.md](slices/UA01-agentic-loop-plan-driven-execution.md) | 需校准/复核 | 现役代码 | 判断和专业profile已分工；当前规划固定三步仍在，不能以历史后继标记免审认知分配。 |
| [slices/UA01-agentic-loop-prompt-hardening.md](slices/UA01-agentic-loop-prompt-hardening.md) | 所核范围未见偏离 | 现役代码 | 新T3–T5以现役来源审历史前缀、观察保真和叙事绑定，不另造planner或恢复两段式。 |
| [slices/UA01-agentic-loop-streaming-reasoning-card-simplification.md](slices/UA01-agentic-loop-streaming-reasoning-card-simplification.md) | 需校准/复核 | 现役代码 | 现代码已auto，流式反馈目标有效；仍doing的两段式后续范围需明确退役与现验收owner。 |
| [slices/UA01-bounded-run-single-candidate-termination.md](slices/UA01-bounded-run-single-candidate-termination.md) | 所核范围未见偏离 | 现役代码 | 作者采纳事实进入run状态，预算挡住未请求额外候选；这是范围控制，不是APP选创作内容。 |
| [slices/UA01-character-evolution-agent-profile.md](slices/UA01-character-evolution-agent-profile.md) | 所核范围未见偏离 | 现役代码 | 角色演化输出仍经tentative与作者采纳，已核共同执行/产物边界，未外推全部专业取证完成。 |
| [slices/UA01-codex-style-narrative-alignment.md](slices/UA01-codex-style-narrative-alignment.md) | 所核范围未见偏离 | 现役代码 | 现UI消费author_narrative/实际事件，流式字节按provider refs归组，状态计数来自运行事实；体裁观感未复跑不妨碍判定其职责方向。 |
| [slices/UA01-dynamic-agent-run-budget.md](slices/UA01-dynamic-agent-run-budget.md) | 所核范围未见偏离 | 现役代码 | 预算按计划成本、作者限制与硬上限分工，扩展须授权，不能暗扩总账或用常量替创作需求。 |
| [slices/UA01-judgment-driven-loop.md](slices/UA01-judgment-driven-loop.md) | 需校准/复核 | 现役代码 | 现判断按模型tool/query取证并留观察；末尾恢复仍指旧CP1，须校准当前CP6与单调用边界。 |
| [slices/UA01-judgment-structured-call-reliability.md](slices/UA01-judgment-structured-call-reliability.md) | 所核范围未见偏离 | 当前替代链 | 现单调用替代call2病灶；作者已停止参数对照转业务审计，不重启旧协议修补线。 |
| [slices/UA01-natural-language-steering.md](slices/UA01-natural-language-steering.md) | 所核范围未见偏离 | 当前替代链 | 现输入选择包含open question、版本与失活状态；旧active一律steer不能覆盖新答复语义。 |
| [slices/UA01-plot-outline-agent-profile.md](slices/UA01-plot-outline-agent-profile.md) | 需校准/复核 | 现役代码 | 大纲仍由模型产出、作者采纳；现flow固定读取/使命/写作，信息相关性与补读自主性需校准。 |
| [slices/UA01-provider-execution-stream-unification.md](slices/UA01-provider-execution-stream-unification.md) | 所核范围未见偏离 | 现役代码 | 统一Provider事实和日志/回放有现代码，B13关联键仍需审计，不把入口存在当日志完整。 |
| [slices/UA01-quality-revision-action-run-anchoring.md](slices/UA01-quality-revision-action-run-anchoring.md) | 所核范围未见偏离 | 现役代码 | finding动作修订保留原文/来源并产tentative sibling，动作身份一致，系统不自动采纳建议。 |
| [slices/UA01-unified-agent-run-mainchain-closure.md](slices/UA01-unified-agent-run-mainchain-closure.md) | 需校准/复核 | 现役代码 | 统一runtime承接模型判断/作者控制，但专业取证仍受固定目标限制，旧四阶段完成不能豁免。 |
| [slices/VS-00F-five-ledgers-three-state.md](slices/VS-00F-five-ledgers-three-state.md) | 需校准/复核 | 现役代码 | LOW账务与作者裁决分工有效；词面情绪匹配对外称符合/偏差，需要复核信号的语义宣称。 |
| [slices/VS-00G-fact-inventory-run.md](slices/VS-00G-fact-inventory-run.md) | 需校准/复核 | 现役代码 | 现显式盘点保留模型提案/作者采纳；开放自动提议和假定富化未明确认知来源，不默认扩知识包。 |
| [slices/VS00D-G-GAP-RECONCILIATION.md](slices/VS00D-G-GAP-RECONCILIATION.md) | 所核范围未见偏离 | 计划/治理方向 | 原文区分历史/开放债务/I10条件；治理不代模型或文学结论，无当前产品实现动作。 |
| [slices/VS00F-information-ledger.md](slices/VS00F-information-ledger.md) | 所核范围未见偏离 | 现役代码 | 信息账按已接受机械规则记进度，伏笔回收由模型提议/作者裁决；不把LOW记账泛化成语义判断。 |
| [slices/WORKBENCH-CURRENT-VOLUME.md](slices/WORKBENCH-CURRENT-VOLUME.md) | 所核范围未见偏离 | 现役代码 | 现卷坐标由真实TurnResult优先、TOC回退，标明source；当前连接身份核对后显示卷名或全书，属于事实定位。 |
| [slices/WR01-chapter-mission-pre-writing-reasoning.md](slices/WR01-chapter-mission-pre-writing-reasoning.md) | 需校准/复核 | 现役代码 | 使命由模型推导但APP预选材料且限制可读目标；引用字段存在不能代签模型可发现和补足缺口。 |
| [slices/WR01b-chapter-mission-author-decision.md](slices/WR01b-chapter-mission-author-decision.md) | 所核范围未见偏离 | 现役代码 | 现repo保留作者确认/改写使命，直接遵守作者约束是主权而非APP替创作；暂定不覆盖权威。 |
| [slices/WR01c-mission-why-brief-and-planning-decision.md](slices/WR01c-mission-why-brief-and-planning-decision.md) | 所核范围未见偏离 | 现役代码 | 规划使命作者版仍优先，当前暂定不覆盖；why/replay目标同源，但未复核全部UI字段来源。 |
| [slices/WR02-planning-mission-pre-outline-reasoning.md](slices/WR02-planning-mission-pre-outline-reasoning.md) | 需校准/复核 | 现役代码 | 现规划固定三步且APP选使命材料，仍有认知分工迁移缺口；B39应承接补读自主性，合法作者约束保留。 |
| [slices/v3/DAG.md](slices/v3/DAG.md) | 所核范围未见偏离 | 当前替代链 | 历史DAG不能代替当前原任务/NEXT；旧Proposed/todo不授权重开已完成实现。 |
| [slices/v3/VS-00-implementation-plan.md](slices/v3/VS-00-implementation-plan.md) | 所核范围未见偏离 | 当前替代链 | 现回复消费模型响应与trace；旧每turn造Frame/fallback计划不可复建，统一decision新增链仍待B43。 |
| [slices/v3/VS-00-reply-only-dialogue-frame-turn-result-trace.md](slices/v3/VS-00-reply-only-dialogue-frame-turn-result-trace.md) | 所核范围未见偏离 | 当前替代链 | 无工具回复可追溯目标由现链承接；真实来源/decision缺口不能靠补空壳满足旧对象要求。 |
| [slices/v3/VS-00A-creative-exploration-loop.md](slices/v3/VS-00A-creative-exploration-loop.md) | 所核范围未见偏离 | 当前替代链 | 现判断模型选择回复/方向/提问，未强迫slot表单；旧docs-ready不是新增实施授权。 |
| [slices/v3/VS-00B-dialogue-context-grounding.md](slices/v3/VS-00B-dialogue-context-grounding.md) | 需校准/复核 | 现役代码 | 现探索由模型请求并记观察；专业消费者仍有预选材料限制，不能把上下文在场等同求证闭环。 |
| [slices/v3/VS-00C-creative-context-assembly.md](slices/v3/VS-00C-creative-context-assembly.md) | 需校准/复核 | 现役代码 | 现坐标/材料投影仍使用，目标有效窗与补读范围有差距；历史CP完成不能豁免当前认知责任。 |
| [slices/v3/VS-00D-ai-guided-authoring-message-contract.md](slices/v3/VS-00D-ai-guided-authoring-message-contract.md) | 所核范围未见偏离 | 当前替代链 | 现输入责任由AuthoringTask与调用链承接；旧Envelope不是目标，仍须核实际材料适用性。 |
| [slices/v3/VS-01-micro-plan-downgrade-confirmation.md](slices/v3/VS-01-micro-plan-downgrade-confirmation.md) | 所核范围未见偏离 | 当前替代链 | 现独立门禁保护执行权，旧多动作降级不能为验收倒造producer；语义建议仍归模型。 |
| [slices/v3/VS-02-tool-request-result-trace-loop.md](slices/v3/VS-02-tool-request-result-trace-loop.md) | 所核范围未见偏离 | 当前替代链 | 现工具授权和回放不重调provider；日志/工具存在不能代签模型已消费全部材料。 |
| [slices/v3/VS-02A-tentative-creative-artifact.md](slices/v3/VS-02A-tentative-creative-artifact.md) | 所核范围未见偏离 | 当前替代链 | 现assembler接合法模型/作者字节到tentative，不把工具成功当采纳；同步伪任务状态不恢复。 |
| [slices/v3/VS-03-clarification-confirmation-behavior-lifecycle.md](slices/v3/VS-03-clarification-confirmation-behavior-lifecycle.md) | 所核范围未见偏离 | 当前替代链 | 现动作校验、显式问题与恢复保护作者输入/执行边界；缺字段不能自动造表单或空行为。 |
| [slices/v3/VS-04-candidate-selection-adoption-boundary.md](slices/v3/VS-04-candidate-selection-adoption-boundary.md) | 所核范围未见偏离 | 当前替代链 | 现动作匹配服务端允许项并经采纳边界，呈现/选择/采纳分离；旧入口不重造权威层。 |
| [slices/v3/VS-05-ui-available-action-roundtrip.md](slices/v3/VS-05-ui-available-action-roundtrip.md) | 所核范围未见偏离 | 当前替代链 | 现输入绑定和动作校验让UI不是裁决器；旧FU回退应先核当前owner实现。 |
| [slices/v3/VS-06-trace-summary-replay-explanation.md](slices/v3/VS-06-trace-summary-replay-explanation.md) | 所核范围未见偏离 | 当前替代链 | 现回放按scope/ref且不调用模型；完整developer权限矩阵本轮未逐项核，不能外推全面完成。 |
| [slices/v3/VS-07-frontend-workbench-ui-consumer.md](slices/v3/VS-07-frontend-workbench-ui-consumer.md) | 所核范围未见偏离 | 当前替代链 | 现wire解析、author_action提交与服务端source/scope校验保持UI收集动作/消费事实职责；不恢复旧卡型或前端裁决。 |
| [slices/v3/VS-08-end-to-end-integration-tests.md](slices/v3/VS-08-end-to-end-integration-tests.md) | 所核范围未见偏离 | 当前替代链 | 旧固定模型/Channel清单不直接恢复；现承接由质量入口按真实artifact来源/内容和分层verdict判定，缺证据不默认为通过。 |
| [slices/v3/VS-09-work-management.md](slices/v3/VS-09-work-management.md) | 所核范围未见偏离 | 当前替代链 | 现WorkService提供显式创建/更名/移出并核版本；Tauri偏好只恢复仍存在的作品ID，管理身份不代作者写内容。 |
| [slices/v3/VS-10-observability-spine.md](slices/v3/VS-10-observability-spine.md) | 所核范围未见偏离 | 现役代码 | 现LogContext使用真实已分配/恢复身份并跨异步透传；日志不产创作结论，B13缺键不由此代签。 |
| [slices/v3/VS-11-desktop-stage-process-ownership.md](slices/v3/VS-11-desktop-stage-process-ownership.md) | 所核范围未见偏离 | 现役代码 | 现脚本按本次PID清理，保护作者服务与环境；属于可信运行边界，不替模型做相关性判断。 |

### 16.8 本轮验证

任务库存与逐项矩阵严格相等：222份、222条唯一记录，无遗漏/重复；50条具体发现的引文/行号与现有源文件一致，代码证据路径/行号可达，纯规则/纯函数探针记录的源码指纹未变。§16共243处本地链接/锚点校验通过，`node scripts/next_task_check.mjs` 与 `git diff --check` 通过。审查后仅在本既有对账和 tasks/README 增加报告/导航；其余原任务、NEXT、产品代码及状态保持审查基线。本轮没有以静态扫描、旧PASS或合成元数据替代真实模型/页面验收。

## 17. 2026-10-30 元原则整改任务与排期梳理

- 状态：**done（本轮文档与队列梳理完成；任何产品/质量判定修复均未实施）**。
- 作者同意按元原则审查结果安排整改；随后明确纠正范围：“我没有想让你改代码哦，只是梳理文档和任务队列”。该限制优先，本轮只保留任务描述、整改 checkpoint、回归要求与排期。
- 越界纠正：AI 曾把“同意”误读为代码实施，临时修改证据链模块、两份测试与质量证据 schema；收到纠正后立即停止，逐文件按进入本轮时的快照恢复。四文件字节一致，其余质量代码无本轮差异；原有 WIP 和本轮文档保留。临时运行结果不是当前修复证据，不得记为B42已修或将CP标完成。

### 17.1 整改范围回到原任务

| 事项 | 唯一执行来源与本次文档交付 |
|---|---|
| 实际请求输入绑定 | [B42 §13](slices/B42-model-behavior-evidence-tier/input-proof.md#13-元原则整改实际请求输入绑定)：明确时间不能代替输入、未知与空区分、输出调用/used信用及旧派生缓存重算；CP0–CP3和反例表均待执行 |
| B29/B30/B33后置语义路由 | [B33整改小节](slices/B33-authoring-intent-judgment-reliability.md#元原则整改语义判断与机械守卫分工)：统一机制族责任、三条已有反例与完整回归；B29/B30只留交接，不复制状态 |
| 否定范围与整章授权 | [B28整改小节](slices/B28-whole-chapter-revision.md#元原则整改作者范围与否定约束)：读取范围与修改授权分开，接回目标、diff、采纳及B35/B36保护；原业务历史完成不改 |
| 读取失败与缺事实 | [AU03现有入口](slices/AU03-file-level-closure.md#当前上下文缺失与读取失败补验)：补CP0–CP3，区分失败/未知/真实空并进入真实模型输入，不默认全失败都阻断 |
| 实际供给与引用 | [B27 §9](slices/B27-systematic-prompt-and-intent-integration.md#9-元原则整改实际请求材料与引用同源)：实际材料同源、历史/故障与请求证据；原retest6已裁决范围不重开 |
| 专业run求证后续 | [B39交接](slices/B39-evidence-seeking-authoring.md#10-当前初始供给整改的消费交接)：消费B27当前供给整改，保留自身探索/引用/恢复/迁移完整范围，不默认全量memory首轮注入 |
| 事实与权限基础 | B64、B47-C07、B65、B67按既有原任务依次承接；本轮只重排，不复制新的执行状态或假装修复 |

“固化反例”在本轮落实为各任务中的正式回归要求；新增/修改测试属于后续代码实施，不在本轮执行。各项均仍须按完整范围及实际资源条件验证，文档检查不能代签。

### 17.2 排期与范围边界

NEXT当前项改为B42-BINDING的CP0梳理入口；后续优先B33-SEMANTICS、B28-SCOPE、AU03-CONTEXT、B27、B39，再接记忆/指纹/来源/账面基础。原B43移入候选，与B45/schema工作服务实际整改链，其他原候选没有删除或关闭。共1个当前项、39个候选；真实顺序仅维护在NEXT。

收官、情绪等已批准政策保持具体复核流程；Experience Engine、多Agent、批量、实模窗口、历史数据修复等原条件不变。本次重排不授权本轮改代码，也不改任何既有ADR状态或验收标准。

本轮最终核对：11份任务/索引文档净变更，43处新增本地链接/锚点有效；NEXT与空白检查通过。误改的4份代码/测试/schema文件均与本轮开始快照逐字节一致，质量代码目录无本轮差异；验证记录位于 `artifacts/task-audit/2026-10-30-remediation-doc-only/validation.json`。代码修复及新增测试均未保留。

## 18. 本轮任务池复核

**2026-12-08，基线 `f448832d`。** 核对了当时 `tasks/slices/` 顶层的 227 份非索引文档入口、v3 历史 DAG、B87/B89 子卡归属、原 NEXT 及 GitHub 全部 4 个开放需求。以下判断深入到影响本次调序的契约、实现和证据。原任务保存执行状态，[NEXT](NEXT.md) 保存唯一当前顺序。

### 从愿景核对到产品

| 判断依据 | 对任务池的实际影响 |
|---|---|
| 作者用自然语言和同一个创作伙伴工作，作品由作者裁决。模型从最少必要材料开始，按需要查证，使用的事实有来源。[愿景 §2.1–2.4](../docs/design/00-vision-and-engineering-roadmap.md) | 首先看作者能否指明原文、及时接手、纠正错误，已采纳内容能否被后续创作正确读取。 |
| 统一主 Agent 负责模型和工具循环，应用提供作品事实、权限与采纳事务，桌面工作台和阅读视图消费已提交结果。项目处于研发阶段，须保护真实作者内容。[项目画像](../docs/engineering/project-operating-profile.yaml) · [ADR-0037 §5](../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md#5-收敛后的唯一核心产品边界) · [现行能力图谱](../docs/design/00f-capability-atlas.md) | 愿景与作者操作决定项目需要交付什么。设计确定责任和约束，实现与验收用于核定已经做到哪里。官方模型、桌面交互和文学质量各按自己的证据判断。 |
| 桌面 [WorkbenchScreen](../frontend/src/components/workbench/WorkbenchScreen.tsx) 经 [WorkspaceChannel](../apps/novel_web/lib/novel_web/channels/workspace_channel.ex) 调用 [AuthoringAgent](../apps/novel_application/lib/novel_application/authoring_agent.ex) 与 [AgentTools](../apps/novel_application/lib/novel_application/agent_tools.ex)。采纳走一个[写入事务](../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex)，读者和导出消费正式正文。 | B87 的本地 12/12 批次已按应用范围签收。最后一批 6 条真实调用的日志和裁决截图散列与 R19 原卡一致。已有采纳、舍弃、重订阅和整理证据可复用。步数耗尽仍会走完成出口、多个问题只留最后一个，运行和作者交互继续放在 B91。[最终证据范围](slices/B87-model-interaction-request-projection.md#3-r19-当前关闭条件与签收边界) · [B91](slices/B91-agent-turn-step-execution.md#1310-前后端业务事实交付与消费收敛) |

### 新增与复用的来源

| 来源与独立判据 | 归属 |
|---|---|
| 12 月 8 日真实模型先返回字符串大纲，随后返回合法 12 章数组。原调用 11/12 和后续包含第 13 章真实身份的调用可对应。源码的候选入口接受两者，事务把错误形状当单章。 | 在 [B93](slices/B93-nonlinear-authoring-coordinate.md#大纲候选准入) 增加防止误建的独立检查点。已采纳空章的[作者纠错](slices/B93-nonlinear-authoring-coordinate.md#正式空章纠错)另行验收。早期 B28/B30 曾记录重复章与卷章混淆，原因不能从症状相似推定。 |
| 愿景 §2.2 要求作者原文字节可追溯。在同一真实生产入口上用合成材料对照，当前作者文字和改写文字都能取得 `author_verbatim`。这次证据止于候选生成，未观察真实作品误采。 | 在 [Q3C](slices/Q3C-author-content-materialization.md#现行原文登记) 登记现行架构的回归。B27 对模型会不会选择**正确的一段真实原话**另有语义判据，两者分别承担。 |
| 作者 12 月 7 日明确以当前桌面连续创作 10–20 章来检验创作价值。7 月 P1 十万字已由作者签收并登记质量豁免。10 月连续十章的完整样本来自浏览器，另有范围较小的原生样本。12 月 R18 按应用范围收口，长章/连续样本的历史失败与 I10 人评仍在。 | 复用 [P1 真实创作复验](slices/VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作) 开一轮。记录同书的内容连续性、作者风格、修订成本和导出。章节数单独统计。[产品里程碑](../docs/product/novel-output-milestones.md#5-阶段-definition-of-done) · [R18](slices/B87-model-interaction-request-projection/R18.md) |
| 远端 [#3 作者创作资产](https://github.com/tongsh6/ai-novel-studio/issues/3) 明确要求先登记 CP0 设计。一段作者素材授权给甲书、不给乙书，是与整本迁入、作品内记忆或风格偏好不同的作者动作。 | 新增 [B97](slices/B97-author-creative-assets.md)，只排 CP0。B79 承接旧书迁入，B55 承接风格对象。 |
| 远端 [#1 单书资料库](https://github.com/tongsh6/ai-novel-studio/issues/1) 和 [#2 人物与势力图](https://github.com/tongsh6/ai-novel-studio/issues/2) 各有独立需求。 | 初次复核由 B92 收集样本，全池复核已分别补 [B98](slices/B98-work-reference-library.md) 和 [B99](slices/B99-character-and-faction-views.md) 设计入口。远端 [#4](https://github.com/tongsh6/ai-novel-studio/issues/4) 开放，本地 B87 原应用范围已签。 |

### 退出排期的依据

- **已结案的前置从队列移除。** [B87 总表](slices/B87-model-interaction-request-projection.md#2-批次状态与执行入口)已签 R00–R08、R17–R19 各自范围，原 R09–R16 移交 B89。原 NEXT 中逐批等待的条目和 R19 旧阻塞失效。[B80](slices/B80-system-capability-cleanup.md) 的能力盘点、[B81](slices/B81-session-canonical-authoring-history.md) 的会话历史、[B94](slices/B94-bounded-authoring-context.md) 的窗口治理和 [B96](slices/B96-frontend-design-system-and-componentization.md) 的界面重构均有本任务范围的交付。G6 原有历史证据和后来 B94/R19 的补证各有归属，B95 仍负责长历史上限。
- **产品目标与旧方案重新核定。** 12 月 8 日把四个原任务一起标为退役，漏掉了作者仍需要的独立操作。12 月 9 日已回原任务更正，详见[四项退役决定的复核](#四项退役决定的复核)。
- **旧步骤与重复入口退出。** [UA01 T3′](slices/UA01-agentic-loop-prompt-hardening.md#t3-t5-当前语义审计与承接) 的原目标是重规划后不重复已完成的动作。真实执行记录和恢复效果能验证这一点，重复输出完整计划无法证明副作用是否已经发生。该义务归 B91。[B01](#b01-cp1-实施窗口2026-11-27b87-s1-独立来源依赖) 的迁移步骤已有实施记录，真实来源仍按原任务核对。[B82](slices/B82-b71-golden-slice-evidence.md) 是 G3/G5 和官方协议取证的唯一排期入口，[B71](slices/B71-provider-message-fidelity.md) 保留独有的流式预览和 CP5。B87/R19 的历史 A/B 与指定 EXITED 会话按作者明确裁决退出，合法会话恢复与当前多轮事实仍按原边界验证。
- **有条件价值的工作延期。** [B78](slices/B78-module-size-debt.md) 在现役模块发生可说明的职责冲突时恢复。前端已由 B96 承接。[B72](slices/B72-author-behavior-offline-corpus-expansion.md) 在有限语料有真实消费入口时恢复。过去的模型额度和文件行数本身不足以触发一批工作。

### 四项退役决定的复核

2026-12-09。作者可以自由起步，AI 对既有作品的判断需有来源，创作方向和正式改动由作者裁决。用这三点反问：如果删掉某项能力，作者会失去哪一个操作，哪个设计承诺会落空？ADR-0037 约束方案选择，任务是否必要取决于作者仍需取得的结果。[愿景 §2.1–2.4](../docs/design/00-vision-and-engineering-roadmap.md#21-agent-系统的核心会话结构) · [架构裁决](../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)

| 原任务 | 项目为什么需要这个结果 | 如何承接 |
|---|---|---|
| VS-00F 长篇审读 | 小说可以有意偏离大纲。作者看清原计划、正文和承诺的兑现进度，才能决定是否保留转折。历史长篇也曾出现要角消失、另一条线无计划地接手。[小说要素 §5](../docs/design/08-novel-element-model.md#5-三态与对账) · [原始创作问题](../docs/design/adr/ADR-0026-five-ledgers-three-state-reconciliation-v3.md#背景) | 恢复[长篇审读与裁决](slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)。作者可主动或阶段性审读，有出处、有逐项处置。先用主 Agent 对照书稿。真实长篇若反复漏掉某一维度，再判断该维度需要怎样持续维护。 |
| VS-00G 设定盘点 | 作者可能先写再建档。正文里写明的、AI 推测的和作者确认的设定，后续可用的方式不同。把猜测写成正式设定会替作者做主，强迫先填齐档案则妨碍开写。[VS-00G §1](../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#1-范围与真实作者问句) · [AU-14](../docs/design/acceptance/author/AU-14-provisioning-and-assumptions.md#1-我能做什么) | 恢复[从书稿整理设定](slices/VS-00G-fact-inventory-run.md#从书稿整理设定)。按需读原文、逐项裁决、暂用有标识、否决后停止使用。独立盘点子系统及固定催办阈值维持退役。 |
| B67 修订后的事实 | 删掉第 3 章唯一的揭密对白后，它便不能再证明人物当时知情。若第 10 章另有揭密，人物从第 10 章起仍可知情。只验证单章摘要或章节定位，无法证明这个跨章结果。[创作生命周期 §12.3](../docs/design/domain/28-authoring-lifecycle.md#123-修订后也必须再维护) · [位置与版本不变量](../docs/design/08-novel-element-model.md#722-共同不变量与消费边界) | 恢复 [B67](slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据)。核对改稿前后哪些证据仍有效，以及后续写作真正采用的根据。旧版可回查，作者另作的裁决保留。 |
| B43 执行约束与回执 | 作者讨论修改、同意执行、作品实际写入，是三个不同事实。重复写入和用第一次的成功答复冒认第二份编辑都会破坏作者控制。约束应落在可能产生该后果的动作之前，成功回执只在提交之后。[采纳边界](../docs/design/adr/ADR-0010-state-adoption-boundary-v3.md#最终决策) · [工作台契约 §2.6](../docs/design/07-workbench-ui-contract.md#26-业务事实的交付与消费2026-12-07作者同意方案-c) | [原十三门改造](slices/B43-gate-order-residual.md#作者主权与动作回执) 维持退役。B91 核运行授权、预算与真实终态，B46 核裁决与重传回执，B47/B93 分别核对象版本与目标身份。让普通讨论也穿过全部写入检查只会增加无关耦合。 |

VS00F-TRACE 的业务责任一并恢复。作者重开后应能查明依据哪一版、谁作了决定、维护或裁决实际改变了什么。失败和重复操作不能留下虚假变更。原裁决要求最小持久依据，独立表和回放引擎的必要性须由实际追溯缺口证明。[维护留痕原任务](slices/VS-00F-five-ledgers-three-state/trace-history.md#维护-statetrace-后续-checkpoint)

三个恢复的产品任务可以共用 P1 书稿与操作机会，各自验收。一个样本能证明该场景的作者结果，跨题材的文学收益仍需独立判断。

### 原队列其余事项

| 原事项 | 接收方与恢复条件 |
|---|---|
| 自然语言判断和真实求证 | [B27](slices/B27-systematic-prompt-and-intent-integration.md#2026-12-04-r08-限域结案后的模型语义残余承接) 保留 M02/M18、旧 34/40 和重启条件。M01/M08/M16 已有定向实证。R08 已接受限域结案。[B39](slices/B39-evidence-seeking-authoring.md) 的旧 setup 停止独立驱动，真实观察进入后续请求由 B71/B42 核。[B38](slices/B38-world-rule-save-intent.md) 保留作者批准的一次定向观察与真实保存意图复现条件。 |
| 正文回修、写作位置与事实有效期 | [Q1C](slices/Q1C-adopted-content-revision.md) 保留原生失败、有限诊断和定向复验。[B28](slices/B28-whole-chapter-revision.md) 的历史误建根因与 B93 新事故分别求证。[B64](slices/B64-coordinate-aware-memory-consumption.md) 的目标章有效窗实模义务仍在，重跑前先找当前真实读取者。B93 全面跳写/补写待最小纠错及首轮真实书稿反馈，B54/B55/B56 按各自真实消费者触发。 |
| 阅读统计、连接和导出 | [AU08](slices/AU08-file-level-closure.md) 核阅读失败与恢复。[P1 字数 B/C](slices/P1-word-count-audit.md) 核缺章/重复与阅读的真实结果。[AU10](slices/AU10-workbench-recovery-taskstate.md) 核导出失败的作者反馈。B91 的会话断线、P1 的导出成功各只覆盖自己的效果。原作者批准的 scoped 复验仍按各原任务资源和真实入口判定。 |
| 作者动作、候选收件箱与失败 | [AU04/AU06](slices/AU04-AU06-author-action-binding.md) 的操作归属与 [UA01/B13](slices/UA01-provider-execution-stream-unification.md) 的真实失败、取消、恢复，先对照 B91 的状态和现有原生记录。[B46 §12](slices/B46-persistent-adoption-inbox.md#12-残差矩阵-cp0-冻结2026-10-31) 已登记跨会话与隔离矩阵结果，再以 R19 的当前正例核具体差额。旧 DecisionTrace、Why/Replay 的专属实现退出。[B40 §13](slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料) 已退役自动补候选，安全失败及作者恢复仍核现役入口。 |
| 限定资源与独立能力 | B84、B85、B88、B65、SU04 各依实际平台和取证条件。B79 等作者决定启动旧稿迁入，B53/B68/B77 各依原条件。B50/B52/B89 已按[三项目标的前向设计](#协作委托与批量初稿)入候选。I10 保留人工评审条件。 |

排期先保护正式书稿的写入，再以连续创作核实作者体验。12 月 8 日的源码和日志定位了大纲与原文来源缺陷，12 月 9 日的退役复核以愿景、领域模型和作者场景为据。两次排期工作均未执行新的整书、桌面或实模验收。

## 19. 全任务池的产品必要性与架构适配

**2026-12-09。** 从本书作者必须能做什么开始核对，再用设计约束判断责任，最后核当前结果由谁产生和消费。承接范围包括复核开始时 `tasks/` 的 276 份 Markdown（228 份顶层 slice、其余 48 份为子卡、规划和导航）、本分支历史中已删除或改名的 51 个旧路径、散在原对账中的独立欠项，以及 GitHub 的 4 个开放需求。此次补入 B98、B99 后，逐项索引涵盖 278 份当前文档。索引是此次设计审查的记录，执行状态和未通过证据回原任务，活动顺序只维护在 [NEXT](NEXT.md)。

工作树开始于 `f448832d`。审查期间，`8594a3c9` 合入了公开叙事流与正式历史的同来源接管，本次据此复核 B71/B91/R19 的分工。此提交不证明两份不同模型候选是重复渲染，也不代签持久化事务、原生窗口和真实模型效果验收。[R19 专项](slices/B87-model-interaction-request-projection/R19.md#2026-12-09-既有能力回归同源流式接管专项修复尚未闭环)

### 决定任务去留的依据

- 作者通过自然语言与同一创作伙伴工作。讨论、试写和设定可以先于建档。应用应提供可信事实、来源和授权边界，允许作者纠正 AI，并以作者实际采纳作为作品生效条件。[愿景 §2.1–2.4](../docs/design/00-vision-and-engineering-roadmap.md#21-agent-系统的核心会话结构)
- 长篇必须能改旧章、继续写、查出处、阅读、导出，并区分计划、实际写出的内容和兑现进度。历史签收证明当时的范围，接口仍在或旧界面消失都不足以判断作者是否需要这个结果。[小说要素 §5](../docs/design/08-novel-element-model.md#5-三态与对账) · [产出目标](../docs/product/novel-output-milestones.md#4-通用验收标准)
- 每项先选一个作者可观察的正常结果和一个反例。若已有责任可以独立交付，归并并保留验收义务；若作者有独立操作且现有任务无法交付，恢复原任务或补一个设计入口。明确暂停的方向保留原触发条件。历史实现恢复、数据写入和模型预算各按原授权处理。[项目画像](../docs/engineering/project-operating-profile.yaml) · [任务规则](README.md#问题登记与闭环)

### 当前架构如何承接

| 作者问题 | 真实边界与前向设计 |
|---|---|
| 我说的话、模型看到的材料、已经提交的结果分别是什么？ | [SessionHistory](../apps/novel_application/lib/novel_application/session_history.ex) 装配会话与底座，[RequestIR](../apps/novel_common/lib/novel_common/request_ir.ex) 选择和投影供给，[Gateway](../apps/novel_agent/lib/novel_agent/provider/gateway.ex) 执行真实传输。[AuthoringSessionLog](../apps/novel_persistence/lib/novel_persistence/authoring_session_log.ex) 保存会话事实。原文、所选材料、公开回复、工具参数和系统裁决不能互换。 |
| 什么时候应查资料、等我或让工作继续？ | [AuthoringAgent](../apps/novel_application/lib/novel_application/authoring_agent.ex) 持有本运行，[AgentTools](../apps/novel_application/lib/novel_application/agent_tools.ex) 提供显式工具。运行控制与实际采纳分开；已提交事实由 [WorkspaceChannel](../apps/novel_web/lib/novel_web/channels/workspace_channel.ex) 通知 [sessions 查询](../frontend/src/lib/sessions.ts) 重读，实时预览按真实调用身份交给正式历史。 |
| 什么已经是作品事实？ | [AdoptionService](../apps/novel_application/lib/novel_application/adoption_service.ex) 进入 [AdoptionRepository](../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex) 的同一事务，写入正式对象和真实回执。以原对象、候选来源、授权及必要基线决定新增、替代、舍弃、重复或冲突。当前事实与原文历史可各自合法保留。 |
| 小说在哪一章发生了什么？ | [档案读取](../apps/novel_application/lib/novel_application/work_archive_service.ex)、[阅读投影](../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex)、[正文搜索](../apps/novel_persistence/lib/novel_persistence/prose_search_repo.ex) 共享作品身份及已采纳材料。位置有效性、版本、覆盖与未知是下一次求证的输入，取消写后自动摘要，旧依据按原历史核对。 |
| 我的书能看、能改、能带走吗？ | [WorkbenchScreen](../frontend/src/components/workbench/WorkbenchScreen.tsx)、[ArchiveDrawer](../frontend/src/components/archive/ArchiveDrawer.tsx) 与 [ReadingScreen](../frontend/src/components/reading/ReadingScreen.tsx) 消费真实数据与可用动作。[ExportService](../apps/novel_application/lib/novel_application/export_service.ex) 导出正式正文；本地配置、选择文件、进程和恢复属于 [Tauri](../frontend/src-tauri/src/lib.rs) 的桌面生命周期。 |

已将[审读](../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md#统一主-agent-下的审读路径)、[盘点](../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#统一主-agent-下的盘点路径)、[只读求证](../docs/design/contracts/VS-00K-evidence-seeking-authoring-contract-pack.md#现行工具与证据归属)、[卷章纠错](../docs/design/contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md#现行卷章写入与纠错)和[采纳替代](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#现行采纳重传与替代)的前向设计写入已有 contract pack。涉及新增产品结构的内容属于规划，历史 Frozen/Accepted 决策和原始证据保留其当时的范围。

### 哪些决定改变了排期

| 变化 | 产品理由与可验证的差额 |
|---|---|
| 前移 B46，恢复 Q1C | 正式写入的错误很难靠后续模型修正。当前已决候选能直接返回通用“已处置”，尚须对照作者原编辑内容；设定采纳的当前写入路径是插入新记录。前者核同动作异内容、后者核明确替代旧对象，分别由原任务承接。[B46](slices/B46-persistent-adoption-inbox.md#裁决重传的当前落点) · [Q1C](slices/Q1C-adopted-content-revision.md#替代一条正式设定) |
| 恢复阅读统计与导出终态 | 作者需要知道是否有未完成、过短或重复的章节，并能拿到完整成稿。目录目前只给每章空/正常、作品级 audit 为 nil，而桌面已消费完整审计形状。导出对单章读取错误映射为空场景，文件系统错误路径需核实际作者反馈。均有真实边界，尚未把源码线索当作发生过的数据事故。[P1 阅读审计](slices/P1-word-count-audit.md#现行阅读审计) · [AU10 导出](slices/AU10-workbench-recovery-taskstate.md#导出完整性与失败) |
| 恢复历史另开、阅读恢复与自然引导 | 作者应能在本书沿一段历史另开对话，原会话不被改变。动作要显式引用正确来源；普通新建仍是隔离的新会话。读失败要能恢复，无工具讨论也应真能推进写作。三项均复用原任务，不能拿旧的退出会话验收或固定台词替代。[历史另开](slices/AU03-branch-from-history.md#从历史来源另开) · [阅读恢复](slices/AU08-file-level-closure.md#阅读失败与重读) · [自然引导](slices/AU11-creative-partner-conversational-voice.md#自然对话的真实交付) |
| B64 前移，B54/B55/B56 按场景触发 | 回写第三章时，已经确认但第八章才生效的知识不应影响第三章叙事。WorkArchiveRepo 当前规则/伏笔读取限定作品与权威状态，未供给有效窗口。B64 是本轮直接差额；专门的故事时间、风格版本和质量门须等各自真实材料与需求，P1 可以先取样。[B64](slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) |
| 维持四项上轮裁决并适配实现 | VS-00F、VS-00G、B67 和维护留痕分别保护有依据的审读、设定整理、旧章修订及可解释的真实变化。保留 B43 的动作前提与真实回执，退役固定十三门。各能力现在有具体工具、读取、交付和事务边界。[逐项理由](#四项退役决定的复核) |
| 补两个设计入口 | Issue #1 要求管理本书外部参考和分类，Issue #2 要求作者实际查看与纠正关系及势力变化。B92 的审计无法交付这两种操作。两项只排 CP0 设计，优先级低于把同一部书写好。#3 的 B97 保留跨作品明确授权；#4 对应已限域签收的 B87，近期专项独立取证。[B98](slices/B98-work-reference-library.md) · [B99](slices/B99-character-and-faction-views.md) |
| 退役独立工程或固定角色 | B40 的旧通用重锚、UA01 分段叙事及统一运行编排转给真实业务任务。AU02 自动补候选、CA03/04 固定投喂、每次创作前的专职使命、独立记忆管理台、多轨回放、schema 生成和递归测试退出独立排期。有效业务判据分别见逐项处置。 |
| 其余条件项 | B53 等书稿与预算，B68 等跨次经验需求，B72 等真实语义反例，B78 等具体职责冲突。B77 的跨设备常驻平台依原研究边界。平台资源和官方凭证仅阻塞对应范围。 |

### 协作、委托与批量初稿

12 月 9 日，作者要求对这三项直接判断必要性，并适配现有架构。三项都是当前有下一步的设计工作。10 月 C05 和 11 月的排期记录保留其历史含义。

| 作者问题 | 必要性和取舍 | 首个适配与验收 |
|---|---|---|
| 能不能让它在我划的边界内继续做，随时能收回？ | **需要 B89。** 对每一次已允许的起草都询问会打断作者，泛化为“全权”又可能覆盖未授权的正文。 | 明确作品、目标、允许效果、预算/期限与撤销，把真实作者动作交给主运行；正式写入前在采纳事务重核。作者在首项后撤销，剩余操作应停止，重开能核实际发生了什么。四模式的取舍与 critical 逐次确认分别留义务。[委托设计](slices/B89-author-controlled-execution.md#作者委托的最小闭环) |
| 能不能只说一次，把指定的几章初稿给我？ | **需要 B52。** 已有章节目标时反复发同一条指令没有新的创作判断。章节之间可能有未决内容，批量也要保留逐章纠错。 | 同一 AuthoringAgent 按稳定章身份逐个求证、出候选，与交付一并记该单元进度。三章中途重开只接未完成项；作者可分别采纳、舍弃或暂存。只出草稿不依赖多 Agent 或 B89 全部模式。[逐章交付设计](slices/B52-longrun-batch-draft.md#逐章交稿与恢复) |
| 一个不同的审读视角会发现主笔漏掉的问题吗？ | **需要验证独立复核的价值，通用多 Agent 平台及 24×7 常驻角色退出本期设计。** 同一伙伴可以在需要时借助辅助判断，长期常驻和增加角色数量本身没有作者结果。 | 父运行限定问题、只读材料、版本、预算与取消。对照一次普通审读和一次不看主笔结论的辅助调用，依据作者实际采用的独有发现、误报和成本决定。子操作不能写 canon 或成为第二个会话控制者。[协作设计](slices/B50-multi-agent-current-boundary.md#按需的独立复核) |

按独立价值排序先安排 B89 的授权与撤销，再安排 B52 的逐章交付，B50 用同书审读样本核增益。该顺序不要求完整 B89 成为 B52 起草的硬前置，也不把 B50 设为两者依赖。

### 在库原任务逐项处置

下表按原文件导航。**随某任务**表示其独立不变量在该作者动作上验证，**历史结案/留证**只认可原受测范围，**恢复核对**表示目标需要且当前达成度尚待验证。编号相近或使用同一书稿的任务仍各有独立结果。

#### 作者旅程

| 原任务 | 处置与归属 | 当代设计及理由 |
|---|---|---|
| [AU01 空消息](slices/AU01-empty-message-guard.md) | 随 B91 | 输入框与服务端受理都应拒绝空输入，历史和预算不多出一轮。 |
| [AU01 普通对话验收总项](slices/AU01-file-level-closure.md) | 归并 B91/B27 | 保留作者正常发送和连续两轮的效果，由当前会话历史核实。 |
| [AU01 结构错误的可读反馈](slices/AU01-frame-validation-friendly-error.md) | 随 B91 | 错误工具响应由主循环给可理解的反馈或有限纠正，不重建 DialogueFrame。 |
| [AU01 损坏响应恢复](slices/AU01-garbage-json-recovery.md) | 随 B91/B82 | 按具体适配器响应、运行终态及后续正常输入判定恢复，不用固定兜底回复。 |
| [AU01 普通两轮对话](slices/AU01-ordinary-chat-two-turn-roundtrip.md) | 随 P1/B27 | 讨论不影响书稿，第二轮仍理解上下文，直接核模型回复与零正式写入。 |
| [AU01 历史与界面一致](slices/AU01-turnresult-recorder-ui-consistency.md) | 随 B91 | 以已提交 Interaction 和作用域查询重读核对，停用专用 recorder 的第二份结果。 |
| [AU02 候选到采纳](slices/AU02-candidate-adoption-bridge.md) | 随 B46 | 把作者选择与采纳区分，候选卡提交服务器给出的动作，由采纳事务决定正式效果。 |
| [AU02 失败时补候选](slices/AU02-candidate-fallback-ui.md) | 退役独立方案 | 虚构备选会混淆作者。模型失败应诚实结束或在预算内纠正，责任归 B91/B27。 |
| [AU02 多轮讨论候选](slices/AU02-candidate-multiturn-context.md) | 随 B46/B91 | 回到持久候选身份继续讨论，避免引用上一轮同名候选。 |
| [AU02 候选代码生成](slices/AU02-candidate-schema-codegen.md) | 退役独立方案 | 实际交付由服务端候选和 Zod 入站校验保护，不再维护跨语言快照代码生成。 |
| [AU02 候选旅程总项](slices/AU02-file-level-closure.md) | 归并 B46/Q3C | 讨论、登记原文和采纳各用自身业务回执。无须再跑一套候选总矩阵。 |
| [AU02 候选后自由追问](slices/AU02-freeform-followup-after-candidate.md) | 随 B27 | 允许作者继续提问或改主意，问题本身不表示采纳。 |
| [AU02 自由探索创意](slices/AU02-natural-exploration-no-slot-form.md) | 随 B27/VS-00G | 创意模糊时由主 Agent 提议或必要时提问，强制填槽会打断构思。 |
| [AU02 未采纳正文不入阅读](slices/AU02-unadopted-candidate-no-reading-fact.md) | 随 P1 | 读取已采纳事实的阅读投影，检查生成候选前后阅读与导出都不变。 |
| [AU03 从历史另开会话](slices/AU03-branch-from-history.md) | 恢复独立核对 | 显式选中本书历史位置，新开会话记录出处，旧会话仍只读。独立于 R19 已排除的原 EXITED 续行。 |
| [AU03 本书档案证据入口](slices/AU03-current-work-archive-evidence-entry.md) | 随 B42/B92 | 档案与模型共读 WorkArchiveService，按实际页与来源核对作者看到的事实。 |
| [AU03 上下文与会话总项](slices/AU03-file-level-closure.md) | 归并 AU03/B91 | 搜索定位、只读历史、最新会话各沿 sessions 查询，不重建全量会话快照。 |
| [AU03 只读历史](slices/AU03-session-history-readonly.md) | 随 B91/AU03 | 回看旧会话不授予控制权。若要续写，使用新会话的明确作者动作。 |
| [AU03 建立新会话](slices/AU03-session-new-active.md) | 随 AU03 | WorkSessionService 建新 active 后重新订阅；原历史不复制成新作者输入。 |
| [AU04/AU06 作者动作绑定](slices/AU04-AU06-author-action-binding.md) | 当前随 B91 | 按作品、会话、当前问题和运行身份核对答复与撤销。待定风险模式仍归 B89。 |
| [AU04 执行与确认总项](slices/AU04-file-level-closure.md) | 归并 B91/B46 | 权限先于效果，写入和实际回执同源。独立十三门或二次通用确认卡退出。 |
| [AU05 采纳安全旧场景](slices/AU05-adoption-safety-freshness.md) | 维持替代 | 已有目标与版本保护由 B47、跨作品写入由 B46 直接核对。旧高风险卡不能充当需求来源。 |
| [AU05 作品事实冲突](slices/AU05-canon-conflict-recovery.md) | 归并 B47/Q1C | 用正式对象和基线版本识别冲突，作者决定替代，旧候选不得静默覆盖。 |
| [AU05 跨作品冲突恢复](slices/AU05-conflict-cross-work-recovery.md) | 随 B47 | 按作品限定读写和回执，拒绝后返回原作品仍可继续。 |
| [AU05 采纳门禁总项](slices/AU05-file-level-closure.md) | 归并 B46/B47 | 采纳、弃置、冲突和重传走一次事务。误弃恢复保留原条件。 |
| [AU05 过期与异作目标](slices/AU05-stale-conflict-cross-work-freshness.md) | 随 B47 | 目标或版本失效时不写且说清原因，不靠候选自报无冲突。 |
| [AU06 等待与行为总项](slices/AU06-file-level-closure.md) | 归并 B91 | 只等待真正依赖的决定，重入核 live owner，旧 BehaviorState 总账退出。 |
| [AU07 终态历史](slices/AU07-behavior-trace-terminal-replay.md) | 随 B91 | 重开按已提交事实展示真实结局，回看不能重跑动作。 |
| [AU07 作者解释与回看总项](slices/AU07-file-level-closure.md) | 归并 VS00F-TRACE/B91 | 需要解释依据、权限及效果；独立多轨回放及 developer 面板留到有明确使用者。 |
| [AU07 阻断原因](slices/AU07-gate-reason-why.md) | 随 B91/B46 | 说明为何暂不能继续、下一步能做什么。实际受理结果优先于通用门序号。 |
| [AU07 不完整的历史解释](slices/AU07-partial-replay-ui.md) | 随 VS00F-TRACE | 缺证时只解释已知部分。通过历史记录读取，避免再次调用模型来补造过去。 |
| [AU07 采纳变更来源](slices/AU07-state-trace-adoption-replay.md) | 随 VS00F-TRACE | 用真实候选、作者动作、版本与事务回执说明变更，并与系统摘要维护区分。 |
| [AU07 历史查询隔离](slices/AU07-trace-query-scope-negative-matrix.md) | 随 B91/VS00F-TRACE | 查询只读且按作品、会话限定，回看甲书不会看见乙书材料。 |
| [AU07 历史链完整性](slices/AU07-trace-replay-integrity.md) | 随 VS00F-TRACE | 只能重建有真实记录的因果顺序；缺链接显式不足，不建立第二条权威历史。 |
| [AU08 阅读失败后恢复](slices/AU08-file-level-closure.md) | 恢复定向核对 | ReadingScreen 与 readingProjectionQuery 区分未加载、失败、真实空章。重试或重开恢复同作品，不产生正式写入。 |
| [AU08 从阅读返回](slices/AU08-reading-return-context.md) | 随 AU08 | 保留本书、所选章节及创作会话，以稳定章身份返回，不按同名或位置猜。 |
| [AU08 按卷规划](slices/AU08-volume-structured-planning.md) | 随 B93/VS-00F | 卷目标和章目录可按需读取。合法创建卷与讨论卷纲分开，不复活卷蓝图专职 Agent。 |
| [AU09 会话与作品记忆分层](slices/AU09-AU03-session-memory-layering.md) | 随 B95/VS-00G | 对话历史可回看，采纳事实才进作品。压缩不能改变其来源或作用范围。 |
| [AU09 档案往返](slices/AU09-archive-memory-roundtrip.md) | 随 VS-00G/Q1C | 对照作者采纳后档案和下一请求的真实值，舍弃项不得成为正式规则。 |
| [AU09 作品统计](slices/AU09-archive-stats-current.md) | 随 P1 字数审计 | 明确统计口径，作品统计与阅读/导出对比当前正文，不把版本总数当字数。 |
| [AU09 逐人物采纳](slices/AU09-character-candidate-per-item-adoption.md) | 随 B46/B48 | 同批多个对象分别裁决，一项同意不能变成整组写入。 |
| [AU09 人物档案](slices/AU09-character-dossier-roundtrip.md) | 随 B47/B48 | 用稳定人物身份修改并从同一作品档案读取，演化与时间有效性归 B64/B67。 |
| [AU09 主角角色含义](slices/AU09-character-role-taxonomy-protagonist-policy.md) | 随 VS-00G | 书稿可先于档案。明确已有主角、有根据的推断和正式确认之间的差别。 |
| [AU09 作品记忆隔离](slices/AU09-cross-work-memory-isolation.md) | 随 B64/B98 | 作品只读查询先限定 work，跨书作者素材只能走 B97 的明确授权。 |
| [AU09 故事记忆总项](slices/AU09-file-level-closure.md) | 归并 VS-00G/Q1C/B64 | 分别核事实采纳、修订和目标位置读取，避免再造通用记忆管理系统。 |
| [AU09 记忆列表重设计](slices/AU09-memory-list-ux-redesign.md) | 退役旧管理面 | 档案抽屉展示正在使用的规则和出处，真实修改走 Q1C。布局改动沿 B96 原语。 |
| [AU09 独立记忆工作台](slices/AU09-memory-management-workbench-entry.md) | 退役独立方案 | 作者需要读、改、否决具体材料，已有档案与采纳链可承载，独立全功能后台缺独立目标。 |
| [AU09 记忆类型与写入](slices/AU09-memory-taxonomy-write-policy.md) | 随 Q1C/B64 | 以采纳的角色、方向或规则为来源，对应读面能找回；类型名本身不能证明作用。 |
| [AU09 记忆变更轨迹](slices/AU09-memory-trace-roundtrip.md) | 随 VS00F-TRACE/Q1C | 对已生效的规则才能给出真实来源、版本与作者处置，未经采纳推断不升级。 |
| [AU09 按章节有效的记忆](slices/AU09-validity-window-recall.md) | 随 B64 | 以目标章节检索生效窗口，旧章回改不能套用后来才生效的规则。 |
| [AU09 创作方向跨轮保留](slices/AU09-work-direction-memory-recall.md) | 补充 B64/B55 | 已确认的本书方向须有后续实际读者。区分本轮要求、作品方向与跨书偏好。 |
| [AU10 过期动作与重复点击](slices/AU10-action-idempotency-stale-disabled.md) | 随 B46 | 按钮禁用只能改善体验。同一动作内容相同可重传，内容不同须说明且不再写。 |
| [AU10 工作台旅程总项](slices/AU10-file-level-closure.md) | 归并 B91/AU10 | 把连接、导出和交互恢复分到具体操作，不建立全局任务面板。 |
| [AU10 断线与超时恢复](slices/AU10-workbench-recovery-disconnect-timeout.md) | 随 B91/AU08 | 按当前 scope 重订阅和重读，区分未确认送达与真实终止，不自动重复创作。 |
| [AU10 导出失败可见](slices/AU10-workbench-recovery-taskstate.md) | 恢复独立核对 | 导出成功须有完整成品。文件错误、取消和空作品分别回到同一导出对话框。 |
| [AU10 界面渲染稳定](slices/AU10-workbench-render-stability.md) | 随 B91/B96 | 验作者是否丢草稿、重复显示流或看到错误按钮，不以渲染计数替代体验。 |
| [AU11 创作伙伴口吻](slices/AU11-creative-partner-conversational-voice.md) | 恢复随试写 | 由统一 System 和模型回复承载。用真实作品谈话检验是否给出有根据的下一步，拒绝预制台词。 |
| [AU11 引导合同旧 Envelope](slices/AU11-file-level-closure.md) | 维持替代 | 小说判断、作品事实和本轮意图仍必要，沿 SessionHistory、按需观察和主 Agent 验证。 |
| [AU11 作品状态缺失](slices/AU11-missing-workstate-policy.md) | 随 VS-00G/B42 | 查询失败、未读和确实没有资料分别表达，允许作者在不确定处继续构思。 |
| [AU11 有依据的质量诊断](slices/AU11-quality-diagnosis-message-envelope.md) | 随 B56/B92 | 从作者说要改好的段落出发，引用正文并提供可拒绝的建议，不为诊断添加固定 envelope。 |
| [AU12 运行中查看档案](slices/AU12-archive-concurrent-model-run-read-snapshot.md) | 随 B91 | 档案读取选定作品的已提交事实。慢请求或切换不能覆盖新作用域。 |
| [AU12 相似人物身份与合并](slices/AU12-character-identity-merge.md) | 随 B48 | 姓名和别名只提供线索，明确对象和作者选择后才合并，不因同名自动更新。 |
| [AU12 自然语言纠错](slices/AU12-correction-intent-roundtrip.md) | 随 B93/Q1C | 先辨认作者是讨论还是要改指定对象，再走正式写入口并回读结果。 |
| [AU12 作品档案总项](slices/AU12-file-level-closure.md) | 归并 VS-00G/B93 | 作品资料、设定和待采纳是不同权威状态，分别从作品查询和收件箱消费。 |
| [AU12 档案读取失败](slices/AU12-profile-read-failure-degrade.md) | 随 AU08/B91 | 暂时失败应保留可理解的失败与重读入口，不能显示成作者从未填写。 |
| [AU12 作品概览](slices/AU12-work-profile-overview.md) | 随 VS-00G | 概览读取 WorkArchiveService 的正式字段，模型建议不直接覆盖书名与定位。 |
| [AU12 档案状态隔离](slices/AU12-work-profile-status-isolation.md) | 随 B46/VS-00G | 跨书、空值、暂定及已采纳的标识由事实来源给出。 |

#### B 轨与作者需求

| 原任务 | 处置与归属 | 当代设计及理由 |
|---|---|---|
| [B11A 卷蓝图](slices/B11A-volume-blueprint.md) | 归并 B93/VS-00F | 卷目标是设计态，章是实际结构。复用稳定卷章身份、候选和阅读目录，卷纲不得物化成章。 |
| [B11C 场景技法](slices/B11C-scene-craft-completion.md) | 随 B92 | 回到目标场景和原文，检验冲突、情绪或对白改善，停用每章固定供给的技法字段。 |
| [B11D 质量定位粒度](slices/B11D-quality-field-granularity.md) | 随 B28/B92 | 意见须能指到正文范围及版本，由作者选择局部修订，场级诊断不授权整章重写。 |
| [B13B 历史 ADR 对账](slices/B13B-adr-enforcement-reconciliation.md) | 结案留证 | 原裁决可追溯。失败回执、采纳恢复与授权事项按具体接收方核验，不恢复逐 ADR 扫描。 |
| [B21 首章及续写场名](slices/B21-first-append-scene-naming.md) | 随 P1/B93 | 以实际创建或追加的场和章身份显示，旧占位场号不应冒充作者标题。 |
| [B22 模型存活与预算](slices/B22-provider-liveness-and-budget-policy.md) | 随 B91/B82 | Gateway 的活动、超时和取消分开记录，预算耗尽须说明；新模型档位按真实调用校准。 |
| [B23 等待作者的出口](slices/B23-awaiting-author-reason-and-exit-surface.md) | 当前随 B91 | 问题有原因、对象与合法回答方式，重新进入仍识别同一运行。 |
| [B24 完整读取目标章](slices/B24-exploration-chapter-full-read.md) | 随 B42/B71 | 用 read_chapter 的分页与可核来源取得需要的原文，首页预览不代表已读完整章。 |
| [B25 章节身份](slices/B25-chapter-identity-unification.md) | 随 B93 | 稳定 chapter_id 与可变章号、标题分离，结构和修订均按作者指明对象。 |
| [B26 单次判断协议](slices/B26-single-call-judgment-protocol.md) | 退役独立协议 | 判断是否讨论、求证或行动仍重要，沿主 Agent 原生循环验，不恢复强制 judgment_decision。 |
| [B27 自然语言判断](slices/B27-systematic-prompt-and-intent-integration.md) | 保留条件复验 | B27 负责真实语义原分母及 M02/M18；作用域错误可先修，单次模型表现不启动无限调词。 |
| [B28 整章修订](slices/B28-whole-chapter-revision.md) | 随 B67/B90/P1 | 沿 propose_prose 的真实版本与模式交候选，核只修授权范围、采纳与阅读结果。 |
| [B29 已有角色修订](slices/B29-existing-character-role-revision.md) | 随 B47/B48 | 先读角色稳定身份和来源，提案后由采纳事务改同一人，避免按名字生成另一个人物。 |
| [B30 章节重排](slices/B30-chapter-structure-maintenance.md) | 随 B93 | 作者发出结构操作时按稳定身份在单事务更新，目录和后续定位同步。B30 历史通过不代签当前入口。 |
| [B31 作者答复绑定](slices/B31-author-reply-run-binding.md) | 当前随 B91 | 工作台发送的答复与当前问题、运行、作用域一致，迟到答复不得激活别项工作。 |
| [B33 创作意图可靠性](slices/B33-authoring-intent-judgment-reliability.md) | 随 B27/P1 | 以自然语言的真实结果查错对象、错操作，固定关键词与历史调用轮数不作为产品规则。 |
| [B34 意图样本](slices/B34-author-intent-corpus-validation.md) | 历史证据沿用 | 历史输入和已知失败留给 B27 作有比较意义的样本；专属离线评分管线退役。 |
| [B35 修订采纳范围](slices/B35-revision-adoption-scope-integrity.md) | 随 Q1C/B67 | 将来源版本和目标范围带到事务提交，舍弃或局部改动应留下未选正文原样。 |
| [B36 局部修订算法](slices/B36-localized-revision-algorithm.md) | 随 B67/B90 | 复用 ProseRevision、真实段落与基线，作者修改后再采纳须核未选字节。R19 未观测的细分项仍缺证。 |
| [B37 外部等待与清理](slices/B37-acceptance-wait-supervision.md) | 工程约束 | 真实窗口与进程 owner 自己结束并释放资源；不因旧监督器通过而给产品运行盖章。 |
| [B38 保存世界规则的意图](slices/B38-world-rule-save-intent.md) | 条件保留 | 真实请求或原授权的一次观察触发。Q3C 保护原文字节，Q1C 保护之后修改，B38 只核语义分流。 |
| [B39 最小供给与求证](slices/B39-evidence-seeking-authoring.md) | 归并实现、保留语义 | 用 read_archive/read_chapter/search_prose 的观察进后继请求。请求侧归 B71，模型是否真的查证归 B42。 |
| [B40 旧判断纪元验收重锚](slices/B40-judgment-era-acceptance-reanchor.md) | 退役独立工程批次 | 旧 fallback、注册表及通用总跑退出。坏响应、真实失败和作者恢复分别回 B91/B27/B42。 |
| [B41 质量证据基础设施](slices/B41-quality-evidence-foundation.md) | 历史结案 | 保留独立业务预期、真实来源和缺证标注；通用 verdict、tier 调度与自测不作当前交付。 |
| [B42 模型行为证据](slices/B42-model-behavior-evidence-tier.md) | 随试写优先 | 沿真实 Provider 请求、只读观察、后续正文及作者判断核效。使用实际 Tauri 与真实模型，文学盲评另算。 |
| [B43 固定执行门序](slices/B43-gate-order-residual.md) | 维持替代 | 授权、预算必须在效果发生前，成功在提交后。B91/B46/B47/B93 各负实际边界。 |
| [B44 持久状态转换](slices/B44-persistence-transition-boundary.md) | 随采纳与维护 | 正式变更入事务，派生摘要有来源版本。只为真实写入验证转换，不恢复已退出报告实体。 |
| [B45 历史 schema 与代码生成](slices/B45-schema-legacy-governance.md) | 退役旧治理方式 | Elixir 纯契约、边界 Zod 和真实作者数据分别保护，未发布的旧内部格式无默认兼容义务。 |
| [B46 候选收件箱与回执](slices/B46-persistent-adoption-inbox.md) | 前移至写入安全 | 复用持久 Interaction、真实裁决和当前可执行动作。已处置仅凭标识判重复，须区分同内容和冲突内容。 |
| [B47 采纳时版本冲突](slices/B47-canon-freshness-and-conflict-detection.md) | 优先正式事实 | 同一人物两份不同候选依序采纳，按该人物当前版本和作者明确字段判定。单候选防重不能保护不同候选。 |
| [B48 同名与无变化修订](slices/B48-character-revision-noop-and-ambiguity.md) | 优先正式事实 | 明确 ID、同名待消歧、实际无改动应得到不同结果。先核作者入口与名称查询，再决定最小变更。 |
| [B49 旧主链语义裁决](slices/B49-core-semantics-and-adr-review.md) | 历史结案 | 统一语义的理由保留；现在的约束分别落在主 Agent、采纳、历史与边界类型。 |
| [B50 多 Agent 与独立复核](slices/B50-multi-agent-current-boundary.md) | 适配后入池 | 按需取得不受首稿结论影响的复核意见，父运行保有预算、控制和写权。默认常驻多角色平台退出。 |
| [B51 技术栈重定](slices/B51-tech-stack-current-rebase.md) | 历史结案 | 实际依赖和 ADR 是工程边界；继续维护可追溯来源，无需复活 PaperTrail 或技术名录。 |
| [B52 多章批量初稿](slices/B52-longrun-batch-draft.md) | 恢复并改设计 | 单主 Agent 逐章交待采纳稿，以已提交的候选恢复。仅起草不要求自动采纳或多个 Agent。 |
| [B53 五十万字里程碑](slices/B53-p2-500k-milestone.md) | 维持延期 | 按同书可读、修订、重开、导出与连续性验收；P1 统计及作者预算到位后启动，不用脚本凑字。 |
| [B54 故事时间与时点状态](slices/B54-continuity-time-and-state.md) | 条件保留 | 倒叙、相对时间和人物当时知情不同于章序。用 B67/VS-00F 的有效原文验证现有读取，不预建全书时间库。 |
| [B55 作品风格与作者偏好](slices/B55-style-objects-and-consumption.md) | 条件保留 | 试写中的本书风格和当前 brief 可直接核查。独立样本库及版本治理等真实编辑需要，跨书授权归 B97。 |
| [B56 质量与维护提醒](slices/B56-quality-maintenance-gates.md) | 按实际问题保留 | 规则冲突、时间、伏笔、连载节奏分别看当次证据。先由主 Agent 提醒与建议，作者决定修订。 |
| [B57 不可信材料边界](slices/B57-sec-injection-boundary.md) | 随主链核验 | 作品文字和外部材料是数据，实际授权与写入由应用决定。原缺证按当前真实入口补防护证据。 |
| [B58 人工确认与采纳策略](slices/B58-human-approval-policy-unification.md) | 随 B46/B89 | 普通候选经作者明确采纳。自动采纳需委托明确覆盖具体效果，不能借一次同意扩大写权限。 |
| [B59 运行步来源](slices/B59-agent-run-step-trace-persistence.md) | 随 B91/VS00F-TRACE | 以真实物理调用、持久事实和回执说明发生了什么。独立步骤审计表无默认恢复要求。 |
| [B60 类型检查基线](slices/B60-backend-dialyzer-baseline.md) | 历史结案 | 按现役质量门核静态类型，旧基线及扫描数量没有独立作者效果。 |
| [B61 原生场景覆盖](slices/B61-native-acceptance-driver-coverage.md) | 历史证据 | 保留真实 Tauri 操作与版本范围。现产品按具体业务取证，不恢复统一 driver 扫描。 |
| [B62 旧判断家族的原生覆盖](slices/B62-native-coverage-b40-family.md) | 历史证据 | 已验场景按当时范围引用，持续的失败恢复、来源解释回当前业务入口。 |
| [B63 历史已知缺口治理](slices/B63-known-gaps-remediation.md) | 归并原任务 | 失败记录、条件与修复来源保留，按对应消费者决定工作，旧汇总门禁退役。 |
| [B64 目标章有效窗](slices/B64-coordinate-aware-memory-consumption.md) | 前移至连续创作 | WorkArchiveRepo 按作品、状态、种类读取，现有查询不表达指定目标章的窗口。与 B93 的稳定目标及 B67 的改稿事实协同。 |
| [B65 本机来源边界](slices/B65-local-http-websocket-origin-boundary.md) | 条件保留 | OriginPolicy 与真实打包端点共同界定合法客户端，单独记录 release 证据条件，不要求扩开放行范围。 |
| [B66 工作区备份与恢复](slices/B66-local-workspace-backup-restore.md) | 保留独立交付 | 用 Tauri profile 文件与 SQLite 一致性建立手动恢复，排除秘密和日志。Markdown 导出不能恢复会话与待采纳项。 |
| [B67 改旧章后的有效事实](slices/B67-revision-aware-ledger-maintenance.md) | 随书稿恢复 | 摘要源版本、实际读取和后续请求都要对回改负责，有其他独立出处的结论仍可成立。 |
| [B68 经验规则治理](slices/B68-experience-rule-governance.md) | 维持作者延期 | 单次否决仅在原作用域生效。有跨任务重复需求、审阅与撤销决定后才讨论持久经验规则。 |
| [B69 重编号时的重复写](slices/B69-renumber-idempotent-temp-seq.md) | 随 B93 | 旧实现的临时序号算法只留历史，验证稳定章身份、原子重排、重复操作不产生额外变更。 |
| [B70 作者行为测试体系](slices/B70-author-behavior-corpus-and-state-exploration.md) | 退役专用体系 | 作者行为反例按具体入口直接验证；离线状态空间生成、专用判定器及其自测不必恢复。 |
| [B71 供应给模型的信息与预览](slices/B71-provider-message-fidelity.md) | 保留独有义务 | SessionHistory/RequestIR→Gateway→作者可见流分别核。额外官方实模取证由 B82 统一负责。 |
| [B72 批量作者语料](slices/B72-author-behavior-offline-corpus-expansion.md) | 维持延期 | 有限样本须对应真实失误和真实消费入口；既有额度本身不是重新生成几百条语料的理由。 |
| [B73 运行与动作覆盖](slices/B73-author-behavior-runtime-and-action-coverage.md) | 归并 B91/B46 | 以真实停止、回答和采纳证明，不把离线作者模拟矩阵重建为第二套门禁。 |
| [B74 逐候选的主要动作](slices/B74-candidate-actions-grouped-primary.md) | 随 B46/B96 | AdoptionCards 只展示该候选真实 available_actions，逐项裁决不因同组而扩大。 |
| [B75 浮层外部关闭](slices/B75-workbench-popover-outside-close.md) | 随 B96 | 使用共用 UI 原语处理关闭和焦点，真实可用性随受影响界面回归。 |
| [B76 叙事段落间距](slices/B76-dialogue-narrative-paragraph-spacing.md) | 随 B96/B71 | MarkdownText 与设计令牌承载流式排版，保留段落层次，不增加叙事加工环。 |
| [B77 常驻目标架构研究](slices/B77-goal-centric-runtime-architecture.md) | 维持作者延期 | B91 承接一个目标内的继续、预算与恢复。独立 Watchdog、Router/Worker 和跨设备架构需另有产品决策。 |
| [B78 历史模块规模清单](slices/B78-module-size-debt.md) | 条件保留 | 实际业务事务或读写职责出现冲突时在该任务拆分，行数不足以触发全仓工程。 |
| [B79 整本旧稿迁入](slices/B79-work-import-and-analysis.md) | 待作者启动 | 作者授权的批次、直接写入或分析、软替换与可撤销需有真实持久归属。单主 Agent 负责必要分析，不恢复旧盘点引擎。 |
| [B80 现有能力盘点](slices/B80-system-capability-cleanup.md) | 历史结案 | 以 00f 查真实入口，功能变动时修所属项，避免再立长期巡检。 |
| [B81 单会话权威历史](slices/B81-session-canonical-authoring-history.md) | 沿用基础 | 以 AuthoringSessionLog 追加事实为依据，B95 处理窗口，B91 处理运行；历史 CP 不代签新效果。 |
| [B82 真实供应商的请求证据](slices/B82-b71-golden-slice-evidence.md) | 保留独立取证 | Chat 可先核 G3/G5 与 R19 交集；Responses/Anthropic 的原始请求、响应及流须用相应授权供应商。 |
| [B83 供应商用量选项](slices/B83-vendor-stream-options-matrix.md) | 有窗口再补 | 区分请求选项、返回字段与真实用量，按各适配器验证；本地 Splash 与官方数据分列。 |
| [B84 测试环境与平台](slices/B84-web-slow-tests-and-arch-debt.md) | 维持作者延期 | 具体业务复用生命周期、资源回收与直接测试。平台剩余按设备、CI 条件，旧测试器的自测退出。 |
| [B85 模型上下文窗口设置](slices/B85-model-context-window-settings.md) | 保留打包余项 | settings 读取真实有效值，Rust 偏好在 sidecar 启动边界生效，核重启及 profile 隔离。 |
| [B86 内部标识与材料隔离](slices/B86-structured-model-materials-internal-ref-isolation.md) | 维持历史转交 | 作者看书名章名，模型按真实来源寻址。实际范围由 B87/R06/R19 与 B71 原件分别界定。 |
| [B87 统一模型交互改造](slices/B87-model-interaction-request-projection.md) | 限域结案 | 12 批按原边界签收。实际语义、供应商、人评及运行余项按 B27/B82/I10/B91，没有新的整包回验。 |
| [B88 桌面服务端口](slices/B88-configurable-sidecar-port.md) | 保留产品需求 | Rust 选择端口并交给 sidecar、HTTP/WS 与来源策略；默认、冲突和显式配置共用同一实际值。 |
| [B89 作者可控委托](slices/B89-author-controlled-execution.md) | 恢复并改设计 | 作者限定作品、目标、效果和预算/期限，可撤销；运行前和正式提交前均核实际权限。 |
| [B90 只改排版](slices/B90-application-formatting-capability.md) | 试写后独立 | 让模型提议换行位置，应用验证非换行字节、源版本、预览与提交；沿 ProseRevision/Adoption，不另建 Writer。 |
| [B91 作者接手与运行生命周期](slices/B91-agent-turn-step-execution.md) | 唯一当前 | 指令、候选、问题、作者决定和真实终态各有归属。以同一 AuthoringAgent、已提交历史、实时 owner 和实际工作台核定。 |
| [B92 创作能力实际价值](slices/B92-creative-capability-effectiveness-audit.md) | 随书稿审计 | 覆盖 E01–E37，保留实际作品样本、模型消费与作者返工。审计负责判断价值，具体产品交付回各责任人。 |
| [B93 章节结构与非线性位置](slices/B93-nonlinear-authoring-coordinate.md) | 优先防错 | 错误大纲先拒绝；正式空章更正须由作者决定。阅读、目录、后继取材共用稳定章身份。 |
| [B94 窗口与整理基础](slices/B94-bounded-authoring-context.md) | 限域结案 | 沿用实际容量、合法整理及原文导航。100/500 的长期有界性独立归 B95。 |
| [B95 长历史供给](slices/B95-long-history-bounded-supply.md) | 试写后优先 | RequestIR.select_supply 与 Compaction 只移出已有合法替代的材料，当前约束/未决事项与按需回查仍须真实消费。 |
| [B96 前端设计系统](slices/B96-frontend-design-system-and-componentization.md) | 限域结案 | WorkbenchScreen、ReadingScreen、组件自有样式与基础原语延续，历史全量 UI 重写不重开。 |
| [B97 作者个人素材](slices/B97-author-creative-assets.md) | 仅设计 | 作者明确授权不同作品使用同一原件，素材、推断、采纳各自有来源；B55 管偏好，B98 管本书资料。 |
| [B98 单书参考资料](slices/B98-work-reference-library.md) | 新增，限设计 | 分类、外部出处及作品隔离需独立交付。用作品级只读来源和真实后继引用，不能把参考书目当 canon。 |
| [B99 人物与势力图](slices/B99-character-and-faction-views.md) | 新增，限设计 | 作者需要能看和纠正人物关系，势力事件只在相关题材展示。先核关系依据与采纳，再设计档案视图。 |

#### 上下文、采纳、成稿与工程不变量

| 原任务 | 处置与归属 | 当代设计及理由 |
|---|---|---|
| [BEHAVIOR 行为生命周期裁决](slices/BEHAVIOR-LIFECYCLE-DECISION-AUTHORITY.md) | 归并 B91/B46 | 回答当前问题和采纳候选各自产生真实效果，保留唯一作用域与历史；通用 BehaviorState 决策面退出。 |
| [CA01 规划上下文](slices/CA01-planning-context-completion.md) | 随 VS-00G/B42 | 规划时按需读取当前作品及已确认方向，不为了覆盖所有字段拼一个固定规划包。 |
| [CA02 写作事实与风格](slices/CA02-writing-facts-context.md) | 随 B64/B55 | 从目标章、已有事实与本轮 brief 出发，按后续实际请求核材料资格与风格使用。 |
| [CA03 固定携带注册表](slices/CA03-carry-selection-registry.md) | 退役独立机制 | 保留防止遗漏的目标。最小底座以外由主 Agent 读取，观察和后继请求可核。 |
| [CA04 固定材料补齐](slices/CA04-carry-gap-closure.md) | 退役旧方案、保留判据 | 卷目标缺失时可求证或澄清，B42/B93 负责可达材料与作用位置，不回填通用 packet。 |
| [D1 空角色档案开写](slices/D1-character-vacuum-closure.md) | 随 VS-00G | 允许作者先自由写作，草稿人物与已确认主角分开。没有档案不等于没有正文线索。 |
| [D3 章节摘要可靠性](slices/D3-summary-maintenance-reliability.md) | 随 B67 | ChapterSummaryMaintenance 按已采纳整章和源哈希派生；迟到摘要不能覆盖新版。 |
| [D4 生成暂时失败](slices/D4-planner-transient-retry.md) | 随 B91/Gateway | 区分传输失败和工具参数纠正，核有界结果及取消，无须恢复专用 Planner。 |
| [D5 盘点遇到模型退化](slices/D5-inventory-thinking-model-adaptation.md) | 随 VS-00G/B42 | 忠实记录可用材料、部分产出和未完成，按实际模型能力核对，不硬编码思考模型特例。 |
| [D6 按用途选模型](slices/D6-purpose-model-routing.md) | 条件复核 | 当前本地入口聚合、Gateway 路由与真实生效模型分别核对。双模型 UI 仅随原授权场景，不借此恢复固定多角色。 |
| [D7 续写安全默认](slices/D7-continuation-intent-safe-default.md) | 随 B91/B67 | 续写与整章替代需不同范围，输入含糊不能覆盖已采纳正文，实际候选和事务作证。 |
| [DS01 决策面 schema](slices/DS01-decision-surface-schema-gate.md) | 退役代码生成、保留边界 | 以实时状态、服务端动作和 Zod 校验真实消息，等待/失败的作者出口随 B91。 |
| [DS02 采纳状态映射](slices/DS02-adoption-status-canonicalization.md) | 随 B46/Q1C | 同一采纳态从事务到 UI 语义一致，写入失败不能显示成成功。 |
| [DS03 等待与恢复界面](slices/DS03-awaiting-author-runtime-validity-and-recovery-surface.md) | 当前随 B91 | 实际 live 状态与持久事实共同决定能否回答，重开不能凭旧按钮获得运行控制。 |
| [E2E01 端到端总验收](slices/E2E01-file-level-closure.md) | 历史结案 | 保留产品全链验收，复用真实桌面与原始证据，不恢复聚合器及其自测。 |
| [GATE 固定十二门](slices/GATE-ORDER-CLOSURE-execution-gate-order-12.md) | 维持替代 | B43 已将权限、目标、幂等、结果分给 B91/B46/B47/B93，门数不是验收标准。 |
| [NEM04 场景技法规划](slices/NEM04-scene-craft-planning.md) | 随 B92 | 对目标场景提出有依据的建议，按文本质量和作者使用核对，不把技法列表预装进每轮。 |
| [P1 章节采纳到阅读](slices/P1-chapter-adoption-reading.md) | 随 P1 | 候选未采纳不可读，正式采纳后从相同阅读源核对正文、字数和导出。 |
| [P1 单章成稿](slices/P1-chapter-draft-generation.md) | 随 P1 | 按明确章节生成 tentative，可读成稿来自真实作者采纳，核实际正文质量。 |
| [P1 章节追加与扩写](slices/P1-chapter-expansion.md) | 随 P1/B67 | 以真实章与修订基线区分追加和重写，已采纳部分和素材来源可追溯。 |
| [P1 章节计划](slices/P1-chapter-plan-minimum.md) | 随 B93/P1 | 在真实作品形成合法计划，规划条目不当作已写正文，卷纲不额外建章。 |
| [P1 正文伴生素材](slices/P1-prose-companion-artifacts.md) | 随 VS-00G/B92 | 有依据的设定按需提案，不能为凑数复制正文或静默入档。 |
| [P1 质量意见与局部修订](slices/P1-prose-quality-evidence-and-scoped-revision.md) | 随 B56/B67 | 意见指向实际段落与版本，采纳受授权范围约束；自动评分不证明文学收益。 |
| [P1 书稿字数与缺章审计](slices/P1-word-count-audit.md) | 恢复现行检查点 | ReadingProjectionRepo.toc 目前返回 audit=nil。正式目录、实际正文经同源聚合供阅读展示，区分合法跳写和缺章。 |
| [Q1B 实时作品档案回读](slices/Q1B-live-archive-recheck.md) | 随 Q1C/B64 | 追问实际采纳的设定或角色，重开后仍依据作品事实，不以同轮回复自证已保存。 |
| [Q1C 已采纳设定修订](slices/Q1C-adopted-content-revision.md) | 恢复、优先正式写入 | 现 world_setting 采纳会插入新记录。需显式绑定目标/版本、确认替代并在同一事务退旧立新。 |
| [Q1CB 采纳转换矩阵](slices/Q1CB-ADOPTION-TRANSITION-ENFORCEMENT.md) | 沿用、复活有条件 | 确认和拒绝的合法转换仍重要。撤回误丢弃仅按原触发回到 tentative，不能自动成为正式内容。 |
| [Q3B 能力缺口的诚实出口](slices/Q3B-capability-gap-exit.md) | 随 B27/B91 | 实际动作受理失败如实说明最近可行路径。作者明确暂缓模型能力认知整治，不建立专用建议拦截。 |
| [Q3C 作者原文登记](slices/Q3C-author-content-materialization.md) | 优先正式来源 | 从合法作者消息或原文回查取相应字节，模型改写只能算模型候选，编辑后采纳另记作者动作。 |
| [Q3D 一条输入的最终后果](slices/Q3D-message-outcome-roundtrip.md) | 当前随 B91 | 可区分讨论、候选、等待、失败和真实写入，重开从 Interaction/运行事实还原。 |
| [R10R11 卷结构偏离](slices/R10R11-VOLUME-DEBT-SCENARIO.md) | 随 VS-00F/B93 | 对照计划的卷和实际内容后给出证据并交作者处置，无条件阈值不能判定一本书应收官。 |
| [SI-001 真实作者输入贯通](slices/SI-001-scenario-invariants-i3-nonce.md) | 保持产品不变量 | 从作者输入到实际请求/结果可追踪，旧 nonce 驱动不恢复，直接在对应产品链核证。 |
| [SI-002 统一不变量 CI](slices/SI-002-scenario-invariants-ci-enforcement.md) | 退役独立设施 | 保留 CI 和真实功能回归，已删除的脚本不重建为递归测试门禁。 |
| [SI-003 内容因果来源](slices/SI-003-scenario-invariants-i1-causal.md) | 保持产品不变量 | 作者字节、模型输出、确定性派生和动作回执分清，Q3C/B71 直接核来源。 |
| [SI-004 不同输入的产出](slices/SI-004-scenario-invariants-i2-variation.md) | 保持产品不变量 | 两个独立请求不能共用伪造结果。用主链真实输入与生成记录验证。 |
| [SI 模型行为契约](slices/SI-model-behavior-contracts.md) | 归并 B42/B82/B83 | 保留需要真实模型才能证明的行为与厂商条件，专属 nightly 与离线自证退役。 |

#### 桌面与供应商

| 原任务 | 处置与归属 | 当代设计及理由 |
|---|---|---|
| [SU01 密钥脱敏](slices/SU01-api-key-secret-redaction.md) | 保持产品约束 | Tauri 原生 secret 存取、Provider 传输和日志脱敏各守边界，证据与备份排除密钥。 |
| [SU01 供应商管理总项](slices/SU01-file-level-closure.md#现役模型配置保存与恢复) | 保留，恢复独立配置回归 | 2026-12-10 已核保存按钮只改内存 runtime，实际保存—重启待闭环；SU01 承担配置与 key，B85 承担窗口，B82/B83 独立厂商取证。不用旧签收或模拟保存代签当前能力。 |
| [SU01 本地服务断连](slices/SU01-lmstudio-disconnected-health.md) | 随 B85/B91 | 设置和创作均显示真实连接结果，断连不丢草稿或谎报成功。 |
| [SU01 供应商端点校验](slices/SU01-provider-endpoint-validation.md) | 保留直接约束 | 由配置入口和适配器校验实际选定端点，配置成功不能等于模型调用成功。 |
| [SU01 实际模型列表](slices/SU01-provider-model-list-success.md) | 随 B85 | ProviderController 与设置页的真实响应只属当前服务商，过期请求不得覆盖当前选择。 |
| [SU01 多厂商兼容矩阵](slices/SU01-provider-vendor-matrix-openai-minimax-zhipu-kimi-gemini.md) | 条件保留 | 凭据和原始流式证据到位才签厂商能力，B82/B83 分别维护协议与用量。 |
| [SU01 Splash 本地接入](slices/SU01-splash-local-provider.md) | 沿用供应商入口 | 产品本地模型选择与实际后端路由分别核对，不再造一个作者必须区分的品牌入口。 |
| [SU01 旧 Strata 管理本地模型](slices/SU01-strata-local-models.md) | 维持退役 | 作者选择可用本地模型的目标由当前统一入口承接，旧的加载/卸载专职产品流程不恢复。 |
| [SU01 Strata 适配器](slices/SU01-strata-local-provider.md) | 沿用真实传输 | 已有 transport 与统一本地选项可各有职责，单一供应商上的结果不外推所有协议。 |
| [SU02 作品间产物与轨迹隔离](slices/SU02-artifact-projection-trace-isolation.md) | 随 B46/B91 | 跨书切换不得混入另一书候选、正文或历史，按真实 scope 查询。 |
| [SU02 空工作区启动](slices/SU02-empty-start-unnamed-work.md) | 沿用桌面基础 | 作品身份与初始书单由 WorkService 创建或恢复，只读核查不启动可自动建库的流程。 |
| [SU02 作品管理总项](slices/SU02-file-level-closure.md) | 保留条件余项 | 启动、重开、切换和弃置的实际作者结果随真实入口核；重名和并发等余项按原条件。 |
| [SU02 迟到结果作品隔离](slices/SU02-pending-result-work-isolation.md) | 当前随 B91 | 结果回到原作用域，不能替换当前书的历史/候选或按钮。 |
| [SU02 作品生命周期](slices/SU02-work-lifecycle-management.md) | 沿用基础 | 通过 WorkService 与作品选择处新建、切换、弃置，真实作者作品操作保护不因重构取消。 |
| [SU02 作品重开](slices/SU02-work-restart-recovery.md) | 随 P1/B91 | 恢复真实书、会话、正式内容与有效动作；失效最近选择应明确恢复。 |
| [SU03 助手显示名](slices/SU03-assistant-display-name-boundary.md) | 历史独立行为边界 | 显示名不得改变模型身份与行为；现役 UI 无消费者，本次必要性和恢复/退役裁决由 [SU03 总项](slices/SU03-file-level-closure.md#助手昵称的现役产品必要性) 唯一承担，不重复排期。 |
| [SU03 外壳身份总项](slices/SU03-file-level-closure.md#助手昵称的现役产品必要性) | 保留产品必要性复核 | 2026-12-10 现役界面无昵称消费者；原结案保留为历史。先核作者价值与数据归属，由作者裁决是否恢复 UI 或整体退役。 |
| [SU04 桌面打包与 sidecar](slices/SU04-desktop-sidecar-packaging.md#现役启动失败反馈) | 保留本机启动反馈与原条件余项 | 2026-12-10 核当前 React 未消费 Rust 启动状态；真实作者恢复反馈与生命周期由 SU04 承担，和 B88 端口边界共享证据。原跨平台/签名等资源条件独立保留。 |

#### Agent 的运行与交付

| 原任务 | 处置与归属 | 当代设计及理由 |
|---|---|---|
| [UA01 可恢复运行](slices/UA01-CP5-durable-agent-run-resume.md) | 随 B91、委托另排 | 从已有已提交步骤和授权恢复当前合法工作，不能重发历史效果或激活已终止实体。 |
| [UA01 取消及只读批次](slices/UA01-CP6-stream-cancel-readonly-batch.md) | 随 B91/B42、对外有条件 | 只读探索可取消，已发生的调用可查；作品外研究须实际需求和出站许可。 |
| [UA01 旧结构化计划工具](slices/UA01-agent-plan-native-tool-calling.md) | 退役专属协议 | 原生工具要可核，作者不需每轮先有计划对象。按需计划由同一 Agent 决定。 |
| [UA01 固定计划循环](slices/UA01-agentic-loop-plan-driven-execution.md) | 退役独立编排 | 遇到新事实应能调整目标与计划，已提交效果沿 B91 保护，绝不能由重抄旧计划授权。 |
| [UA01 提示与计划前缀](slices/UA01-agentic-loop-prompt-hardening.md) | 归并 B91/B42 | 保留恢复不重复、观察不足如实说明与厂商条件，独立完整前缀校验和 fixture 退出。 |
| [UA01 流式呈现与精简卡片](slices/UA01-agentic-loop-streaming-reasoning-card-simplification.md) | 归并 B71/B91 | ConversationTimeline 展示作者可见流和真实操作，终态以已提交历史替换，私有推理不进作者界面。 |
| [UA01 有界运行终止](slices/UA01-bounded-run-single-candidate-termination.md) | 当前随 B91 | 达到预算与实现目标是两种结果，多候选各有作者决定。旧“必须恰一项”的终止器退出。 |
| [UA01 角色演化专职 Agent](slices/UA01-character-evolution-agent-profile.md) | 退役角色、保留业务 | 从本书人物事实提出有依据的修订，沿 B47/B48/B64，不换主 Agent 身份。 |
| [UA01 叙事呈现](slices/UA01-codex-style-narrative-alignment.md) | 归并 B71/AU11 | 模型的作者可见文字与真实活动分开；统一会话呈现，避免阶段卡复述同一段文字。 |
| [UA01 动态预算](slices/UA01-dynamic-agent-run-budget.md) | 随 B91/B95 | 真实物理开销与授权累计，窗口容量和目标终态分别判断，不用固定步骤猜完成度。 |
| [UA01 判断驱动主循环](slices/UA01-judgment-driven-loop.md) | 沿用目标、归并 B91 | 讨论、探索、产候选按目标进行。完整旧 judgment 协议退出，外部探索保留条件。 |
| [UA01 结构化调用可靠性](slices/UA01-judgment-structured-call-reliability.md) | 随 B82/B91 | 在实际传输和工具接收的边界核验、有限纠正，不能由客户端伪造成功结构。 |
| [UA01 自然语言补充要求](slices/UA01-natural-language-steering.md) | 当前随 B91 | 向同一活跃运行提交 steering，更新目标范围，原提交事实与预算保留。 |
| [UA01 大纲专职 Agent](slices/UA01-plot-outline-agent-profile.md) | 退役角色、保留创作 | 大纲建议走主循环与 propose_outline，B93 校验形状和身份，采纳后核目录。 |
| [UA01 Provider 流与失败证据](slices/UA01-provider-execution-stream-unification.md) | 归并 B71/B82/B91 | 实际传输、取消和失败能关联到运行，作者看到真实终态；独立 DecisionTrace 不再作前置。 |
| [UA01 按质量意见修订](slices/UA01-quality-revision-action-run-anchoring.md) | 随 B56/Q1C/B67 | 明确目标、原版本及提议改动，由作者决定。一个质量建议不自动串行启动新任务。 |
| [UA01 统一运行主线](slices/UA01-unified-agent-run-mainchain-closure.md) | 归并 B91 | 单主 Agent 与应用事务承担现役目标，原多代主链整包不再另行建设。 |

#### 审读、盘点、创作技法与通信

| 原任务 | 处置与归属 | 当代设计及理由 |
|---|---|---|
| [VS-00F 长篇审读和裁决](slices/VS-00F-five-ledgers-three-state.md) | 随 P1 恢复 | 比较大纲、已采纳正文和承诺兑现进度，作者决定改计划或改正文。证据与实际决定持久可查。 |
| [VS-00G 从书稿整理设定](slices/VS-00G-fact-inventory-run.md) | 随 P1 恢复 | 基于原文按需读取，提炼有出处、暂定有标识、逐项采纳和拒绝都影响下一次写作。 |
| [VS00D-G 跨旅程遗留与试写](slices/VS00D-G-GAP-RECONCILIATION.md) | 保持原归属 | P1 同一本书取证，I10 人评另列，B3–B10 及可撤回误弃等触发条件见原小节。 |
| [VS00F 读者与角色知情](slices/VS00F-information-ledger.md) | 随 VS-00F/B64 | 可阅读的研究材料不等于人物当时知情。用出处和揭示位置核，不预建全量知识图谱。 |
| [WORKBENCH 当前卷的含义](slices/WORKBENCH-CURRENT-VOLUME.md) | 随 B93 | 目录所看卷、要写的卷和正文实现进度分别来自身份和实际采纳，不能互相推断。 |
| [WR01 写前章节使命](slices/WR01-chapter-mission-pre-writing-reasoning.md) | 退役固定预调用 | 作者意图和章目标仍可在需要时读出、讨论；每次固定一次使命生成无独立收益依据，质量归 B92。 |
| [WR01b 作者裁决章节使命](slices/WR01b-chapter-mission-author-decision.md) | 随 B46/VS-00F | 作者认定的章节方向可查可修，沿候选与作者动作，避免独立使命对象成为第二权威。 |
| [WR01c 创作简报的依据](slices/WR01c-mission-why-brief-and-planning-decision.md) | 随 B42/VS-00F | 从实际供给和采纳依据解释为何这样写，避免固定 Why 面板或每轮多次推理。 |
| [WR02 规划前使命](slices/WR02-planning-mission-pre-outline-reasoning.md) | 退役固定预调用 | 规划意图由单主 Agent 在本次目标内按需确认，卷章效果用 B93/VS-00F 检查。 |
| [bidirectional 双向通信缺口](slices/bidirectional-gaps-optimization.md) | 归并 B91/B46 | 命令进唯一运行入口、已提交事实通过 scoped Query 重读。停止旧事件清单工程，实际断连及迟到仍需验。 |

### 子卡、早期竖切与规划文件

子卡从属原任务，表中给出每个编号的结果或解锁条件。

| 来源 | 现行设计与理由 |
|---|---|
| [2026-06-14-design-v2-to-v3-absorption](2026-06-14-design-v2-to-v3-absorption.md) | 既有设计吸取的历史依据，原合并批次不重开。 |
| [2026-10-27-design-to-execution-reconciliation](2026-10-27-design-to-execution-reconciliation.md) | 跨任务设计与去向的本次核定，执行状态仍在原任务。 |
| [2026-11-13-project-operating-context-adoption](2026-11-13-project-operating-context-adoption.md) | 工程画像采用记录。保护作者数据、资源授权与生命周期继续生效。 |
| [NEXT](NEXT.md) | 唯一活动顺序。 |
| [README](README.md) | 任务状态、问题登记、转交与关闭规则。 |
| [B87 / R00](slices/B87-model-interaction-request-projection/R00.md) | 契约审计留在原范围，当前对照 ADR-0037 和真实消费者，避免重复造实体。 |
| [B87 / R01](slices/B87-model-interaction-request-projection/R01.md) | 历史测量只作基线。新长历史问题用 B95 的实际供给与计量核。 |
| [B87 / R02](slices/B87-model-interaction-request-projection/R02.md) | 作者原话与作品事实在 IR 内须分源。候选来源的实现差额由 Q3C 负责。 |
| [B87 / R03](slices/B87-model-interaction-request-projection/R03.md) | 合法整理和原文导航留 B94，长历史的未解承诺及重新取材留 B95。 |
| [B87 / R04](slices/B87-model-interaction-request-projection/R04.md) | 一个有效作用范围投影三类 wire。独立官方实模由 B82 留证。 |
| [B87 / R05](slices/B87-model-interaction-request-projection/R05.md) | 维持最小底座与按需读取。实际逐请求和语义分别由 B71/B42 负责。 |
| [B87 / R06](slices/B87-model-interaction-request-projection/R06.md) | 作者可见称谓与机器身份分界按原范围结案。真实局部修改仍按相应产品任务。 |
| [B87 / R07](slices/B87-model-interaction-request-projection/R07.md) | 工具身份、接收结果和后继观察留真实来源。新出现的错误大纲归 B93。 |
| [B87 / R08](slices/B87-model-interaction-request-projection/R08.md) | 原应用范围限域签收，M02/M18、未测官方模型仍按 B27/B82 的独立条件。 |
| [B87 / R17](slices/B87-model-interaction-request-projection/R17.md) | 旧平行协议退役，后续变更只维护当代单主链。 |
| [B87 / R18](slices/B87-model-interaction-request-projection/R18.md) | 专业创作应用范围已签。原长章/连续失败、文学收益与 I10 保留，P1 另取本代书稿。 |
| [B87 / R19](slices/B87-model-interaction-request-projection/R19.md) | 原应用范围已签。另有 12 月 9 日同源流式接管回归，当前专项依据本卡末节，事务和原生证据分别核，不重新打开 12 批。 |
| [B87 / README](slices/B87-model-interaction-request-projection/README.md) | 父任务的共享执行说明，不是独立交付。 |
| [B89 / A01](slices/B89-author-controlled-execution/A01.md) | 实际能力与允许效果。从真实 AgentTools 的规格/执行分派、WorkspaceChannel 的作者命令以及候选的 available_actions 核合法动作。 |
| [B89 / A02](slices/B89-author-controlled-execution/A02.md) | 按本次效果定风险。复用目标对象、当前已采纳状态、修改范围及可回滚性算实际风险。 |
| [B89 / A03](slices/B89-author-controlled-execution/A03.md) | 持久授权与撤销。明确作品/目标/效果、上限、有效期和委托来源。 |
| [B89 / A04](slices/B89-author-controlled-execution/A04.md) | 作者能看见并取消的委托。用工作台现有原语显示授权给哪本书、哪几章、能做什么、何时停及撤销动作。 |
| [B89 / A05](slices/B89-author-controlled-execution/A05.md) | 关键动作的一次确认。在会改变正式作品的具体动作处展示对象、范围、版本和后果。 |
| [B89 / A06](slices/B89-author-controlled-execution/A06.md) | 最小有界委托。在作者明确发起时登记作品、稳定目标、允许的效果、资源/期限和撤销来源。 |
| [B89 / A07](slices/B89-author-controlled-execution/A07.md) | 已授权效果的原子采纳。仅在确切委托允许本目标、仍有效且该操作非 critical 时，应用把它作为有来源的审批主体带入唯一采纳事务。 |
| [B89 / A08](slices/B89-author-controlled-execution/A08.md) | 可重算策略与人工回退。Smart 只对合法动作及现有授权选择操作方式，不能推断新权限。 |
| [B89 / README](slices/B89-author-controlled-execution/README.md) | 父任务的共享执行说明，不是独立交付。 |
| [v3 / DAG](slices/v3/DAG.md) | 历史实施依赖索引，活动顺序以 NEXT 为准。 |
| [v3 / README](slices/v3/README.md) | 子目录导航，旧编号保留检索。 |
| [v3 / VS-00-implementation-plan](slices/v3/VS-00-implementation-plan.md) | 历史计划作为血缘，真实对话改由 B91/B71 和作品采纳任务验证。 |
| [v3 / VS-00-reply-only-dialogue-frame-turn-result-trace](slices/v3/VS-00-reply-only-dialogue-frame-turn-result-trace.md) | 普通回复保持可解释与零意外写入，旧 DialogueFrame 由统一会话取代。 |
| [v3 / VS-00A-creative-exploration-loop](slices/v3/VS-00A-creative-exploration-loop.md) | 自由构思和候选建议归 B27/AU11，不因没选方向就强制停等。 |
| [v3 / VS-00B-dialogue-context-grounding](slices/v3/VS-00B-dialogue-context-grounding.md) | 作者明示输入和按需作品证据归 B39/B42，固定上下文包退出。 |
| [v3 / VS-00C-creative-context-assembly](slices/v3/VS-00C-creative-context-assembly.md) | 真实目标、材料出处、覆盖与版本归 SessionHistory/B64，原字段列表只作设计来源。 |
| [v3 / VS-00D-ai-guided-authoring-message-contract](slices/v3/VS-00D-ai-guided-authoring-message-contract.md) | 小说层、作品层与本轮意图保留，B27/B71/VS-00G 审实际调用的交付。 |
| [v3 / VS-01-micro-plan-downgrade-confirmation](slices/v3/VS-01-micro-plan-downgrade-confirmation.md) | 按需制定计划与诚实降级归 B91，MicroPlan 固定阶段退出。 |
| [v3 / VS-02-tool-request-result-trace-loop](slices/v3/VS-02-tool-request-result-trace-loop.md) | 实际工具调用、观察与后继使用归 B71/B42，查询不自动写入。 |
| [v3 / VS-02A-tentative-creative-artifact](slices/v3/VS-02A-tentative-creative-artifact.md) | 所有创作提案默认暂定，B46 与 Q3C 区分模型及作者来源。 |
| [v3 / VS-03-clarification-confirmation-behavior-lifecycle](slices/v3/VS-03-clarification-confirmation-behavior-lifecycle.md) | 必要澄清、确认及过期退出归 B91/B46，不恢复行为总账。 |
| [v3 / VS-04-candidate-selection-adoption-boundary](slices/v3/VS-04-candidate-selection-adoption-boundary.md) | 选择不等于采纳，正式效果只经作者裁决事务，归 B46/Q1C。 |
| [v3 / VS-05-ui-available-action-roundtrip](slices/v3/VS-05-ui-available-action-roundtrip.md) | 工作台仅用服务端动作，按当前会话和对象执行并读真实结果。 |
| [v3 / VS-06-trace-summary-replay-explanation](slices/v3/VS-06-trace-summary-replay-explanation.md) | 能解释依据和结果，不能为了回看再执行。源头归 VS00F-TRACE/B91。 |
| [v3 / VS-07-frontend-workbench-ui-consumer](slices/v3/VS-07-frontend-workbench-ui-consumer.md) | Tauri 工作台、真实消息、作用域查询和设计原语承担界面消费。 |
| [v3 / VS-08-end-to-end-integration-tests](slices/v3/VS-08-end-to-end-integration-tests.md) | 以当前原生产品检查作者旅程，旧集成汇总测试器退出。 |
| [v3 / VS-09-work-management](slices/v3/VS-09-work-management.md) | 真实作品创建、切换、弃置和阅读继续沿 WorkService/桌面入口。 |
| [v3 / VS-10-observability-spine](slices/v3/VS-10-observability-spine.md) | 保留 Gateway/NovelTelemetry 的调用来源和脱敏观测，避免另做业务审计平台。 |
| [v3 / VS-11-desktop-stage-process-ownership](slices/v3/VS-11-desktop-stage-process-ownership.md) | 真实 Rust sidecar 的生命周期、隔离与回收由 SU04/B84 按条件验。 |
| [slices / README](slices/README.md) | 单项任务导航，负责链接原任务。 |

### 没有单独文件的工作项

下表与 §4 的对账号对应。相同原因的项目一起列出。编号只在各自原表内有效，例如对账 B10 与历史 B 轨 B10、B89/A01 与对账 A01 均非同一工作。产品优先级跟其接收任务，独立失败、历史门槛与作者的重新开放条件保留。

| 上游编号 | 当代承接与判据 |
|---|---|
| A01、B11、D01、F06 | B39 的正文、规划、修订及恢复须能请求真实资料。请求投影归 B71，实模是否按需读取与引用归 B42。 |
| A02、B08、D07、D08、F09、F25、F26、E22 | B27 留原失败、AU11 验自然引导，退役固定 Envelope、旧规则臂运行器和场景文案模板。能讨论、正确求证或如实拒绝比结构齐全重要。 |
| A03、B07、D16、E07、E26、F19、F20 | VS-00G 负责依据正文整理和暂定，作品规划与规则按各自真实写入口采纳，不能全都更新作品表。VS-00F 审读过早收束。 |
| A04、E28 | B52 逐章提交初稿与检查点，B91/B52 处理恢复。VS-00F 按需审读，忽略本次意见不能自动生成 B68 的长期规则。 |
| A05、D13、E11、F17 | AU08 核连接失败与重读，P1 核正式阅读统计。有效旧内容、真实空章和读取失败有不同用户后果。 |
| A06、B05、D11、E10、F11、F18 | 保留受权写入和维护的持久原因、前后值及只读回看，归 VS00F-TRACE/B91。无请求重放、领域无关的大型开发者面板与多轨审计不排期。 |
| A07 | B57 保护工具输入、作品材料及作者权限。独立 guard 或验证器不是保护成立的证据。 |
| A08、A09、A11、B18、B19、E01、F01、F02、F03、F04、F08、F28、F29 | B51/B45 等历史治理结果留证。当前靠实际边界契约、直接产品门禁、原生证据及 B96 视觉规范。PaperTrail、全量快照/代码生成、通用 verdict、扫描测试器退出。 |
| A10 | B50 采用可隔离的只读复核。B91 维持单一作者运行控制，通用多角色常驻和 24×7 自治退出当前设计。 |
| A12、D15、E24、F21 | B64 保护写作位置的材料资格，B54 只在真实故事时间问题出现时核专门读模型。角色演化归 B47/B48/B67，B55 风格与 B56 四类质量问题按实际样本分开。 |
| A13、D03、E08 | 作品方向的真实长期消费沿 AU09、B64/B55 核；一次聊天要求不自动升级为作品规则。 |
| A14、B13、E09 | Provider 与工具的实际物理调用来源关联到作者输入/运行；沿 Gateway、NovelTelemetry 和 B71/B91 取证，不恢复审计平台。 |
| A15、B15、E14、E25 | B42/B95 核材料覆盖、省略、恢复，B93 核卷章目标。退役为每一类知识硬添的固定材料包。 |
| A16、B16、E13、E16、F05、F23 | B82/B83/SU01 按真实授权与实际协议取证。OAuth 不是普通 API key，缺外部账号只阻塞对应能力。 |
| A17、A18、E06、E12 | P1 阅读审计核正式正文的空、短、缺与重复，10 万字历史签收保留，50 万字新目标由 B53 按原资源条件承接。 |
| A19、B02、B03、B12、D05、D06、E02、E04、F22、F27 | B91 确保当前问题和运行所有者，B46 确保真实裁决与幂等，B47/B93 绑定对象。B89 负责后续委托。退役 BehaviorBinding 总账、固定门序以及无人消费的回执模型。 |
| A20、E30 | 外部资料探索由 UA01-CP6 在真实研究需求、出站授权和来源约束成立时恢复。保存本地资料或 URL 的设计归 B98。 |
| A21、A23、B09、D17、E20、E21 | 同一当前 Tauri 书稿取多章创作、改稿与导出的作者证据。P1 实写和 I10 独立人评分别负责，不用统计量证明文学质量。 |
| A22、E31、F24 | 作品与历史会话的选择、只读、定位和显式另开沿 SU02/AU03，迟到结果不串书归 B91。 |
| B01、B10、B14、E05、F07、F12、F13、F14、F15 | 真实作者输入和完成步骤留痕归 B91/B71，历史迁移及已验的原生批次留原处。旧 frame、十二/十三门、两层调用、nightly 总跑及重复候选注册退出。 |
| B04、E03、E32 | 维护只允许合法状态转换，章摘要只基于仍有效的整章来源。现有业务边界归 B67/VS00F-TRACE，静态告警不是业务义务。 |
| B06 | 五类贯穿问题属于 VS-00F 的审读维度。由书稿证据决定持久读视图，旧五种 payload 的代码生成不单独恢复。 |
| B17、E15 | B90 确保仅排版时非换行字节不变；Q1C 替代已确认设定。两者的阅读/后继取材需分别验证。 |
| B20、E29 | 作者看到的是可理解的业务名与来源，技术身份仅用于确有需求的诊断。普通作者视图不依赖 developer 面板。 |
| D02、D04、D09、D10 | B27 的定向语义失败、B48 的同名/无变化、B46 的真实收件箱、B47 的目标版本分别查证，单次采纳不能替它们全部销账。 |
| D12、F16 | 无作品事实、尚未读取、读取失败分别表达，普通创作可继续到证据允许的位置。归 AU03/AU11、VS-00G 与 B42。 |
| D14、F10 | AU10 核导出进度、失败和能否取得完整文件；B91/B71 核模型流及最终来源。旧消息名不能顶替产品结果。 |
| D18 | 历史书稿数据处置须有具体作者授权。B93 防止误建并提供作者纠错，不把开发修复当作删除旧内容的许可。 |
| E17、E18、E19、E23 | SU04 保留签名/平台条件，D6/B85 核实际模型配置。空人物档案、暂时模型退化、续写/覆盖分责交 VS-00G/B91/B67。B22/B24 保留真实长章、超时和分页的触发条件。 |
| E27 | 原 Q1CB 误丢弃/恢复旧版本仍待作者实际使用触发。若恢复，须产生新的待裁决状态，不能把历史动作原封重放。 |

§10 的 C01–C08 是已经作出的路线或资源选择。C01 求证归 B39/B42，C02 主链语义归 B91/B46，C03 正文有据质量判断归 B56/B92，C04 人物无变化归 B48，C05 多 Agent 归 B50，C06 空候选诚实失败归 B91/B27，C07 实际对象冲突归 B47，C08 文学盲评保留作者指定评审条件。

旧 B 轨的 B3（作品方向、过期候选、遥测）、B4（厂商凭证）、B5（文案）、B6/B7（驱动与旧多段判断）、B9（确认、空章及重复）、B10（省略与摘要质量）逐项留在[开放债务原表](slices/VS00D-G-GAP-RECONCILIATION.md#6-开放债务状态)。现行消费分别归 B64/B46/B71、B82/B83、AU11、B27/P1、P1 与 B42/B67/B95。其余早期 B 号由[历史 B 轨](../docs/project-ledger.md#历史-b-轨快照)与[原任务转交](slices/VS00D-G-GAP-RECONCILIATION.md#7-条件项与未关闭后果)定位。试写不覆盖真实旧记录的历史事实。

B1 的失主运行与 B2 的预算/无进展归 B91，B8 的本地模型窗口持久性归 B85。B11 的卷章目标归 B93，B12 的工作台稳定性归 B91/B96，B13A/B 的历史 ADR 追溯归 B13B/B51。B14、B17–B20 的等待、超时、预算与失败回执仍按 B91/B46，B15 按真实调用日志核关联。B16 已有依赖维护历史记录，本次不触发升级。

领域 G1–G7 与 NEM-GAP-01–08 仍由原差距源维护：小说层/引导和实际消息归 B27/B71，作品事实按需探索归 B42/B64，场级技法与文学效果归 B92/I10，账面、三态和设定补全归 VS-00F/VS-00G，卷章结构归 B93。成长体系、命名、动作、内心、转场等先在具体样本判断，不能从缺少一个字段推导需要一套子系统。[原差距对账](slices/VS00D-G-GAP-RECONCILIATION.md#1-cp0-侦察结论2026-10-24) · [要素差距源](../docs/design/08-novel-element-model.md#62-缺口编号-nem-gap供后续-contract-pack-引用)

G1/G3 核小说层与自然引导（B27/AU11），G2 核本书事实与风格（B64/B55），G4 核章目标与实际决策（B93/VS-00F），G5 核材料选择和解释（B42），G6 核质量意见、修订和文学判断（B56/B92/I10），G7 核现行 IR 投影（B71/B82）。NEM-GAP-01 的主题/前提消费由 VS-00G/B27 接，02 的题材体系与 04 的场景技法由 B92 依实际使用核，03 的章级设计与 07 的卷结构归 B93，05/06 的跨章进展和对账归 VS-00F，08 的骨架与事实补全归 VS-00G。

### 已删除及改名的历史路径

用本分支 `git log --no-renames --diff-filter=D -- tasks` 查得 51 个已不在工作树的路径。30 项源于 `b2752549` 的整合，可用 `git show 1efedafb:tasks/<旧路径>` 查原文；另 21 项为 `42159908`、`4007758d`、`7af913d0` 的改名/迁移。以下只记录承接，不恢复文件或历史数据。

| 原路径（相对 tasks/） | 产品目标与处置 |
|---|---|
| `2026-04-26-phase-0-week-1-bootstrap.md` | 仓库脚手架及首批 schema 作为历史，当前架构检查和实际纯契约足以承接。 |
| `2026-04-27-phase-0-week-2-supervision-persistence.md` | 监督与持久化是产品基础，当前以主运行 owner、AuthoringSessionLog 与作品事务为边界。 |
| `2026-04-28-contract-enforcement.md` | 契约约束仍需实际产品检查，旧跨语言快照/重复强制设施退出。 |
| `2026-04-28-phase-0-week-3-cross-cutting-provider.md` | Provider、日志与适配器保留真实运行责任，按 B71/B82 和 telemetry 复用。 |
| `2026-04-28-phase-0-week-4-e2e-smoke.md` | 端到端验收直接操作真实桌面，保留正常/失败效果，不恢复历史 smoke 总包。 |
| `2026-04-28-phase-1-consistency.md` | 并发与版本的产品责任由 B46/B47/B67 的具体写入事务承担。 |
| `2026-04-28-phase-1-long-runner.md` | 由 B52 以主 Agent、真实候选和逐章断点承接，B91 管单次运行控制。 |
| `2026-04-28-phase-1-memory-foundation.md` | 当前历史、窗口、作品事实分别归 B81/B95/VS-00G，旧冷热层架构无默认恢复义务。 |
| `2026-04-28-phase-1-multi-agent.md` | 按需独立复核归 B50，作者的业务授权归 B89。通用常驻多角色平台退出本期建设。 |
| `2026-04-29-memory-system-v2-analysis.md` | 历史记忆分析留作设计来源，长历史与可采纳设定分别核实际目标。 |
| `2026-04-30-engineering-operating-system.md` | 旧工程阶段计划保留历史，排期、验证和追踪使用 tasks 既有入口。 |
| `slices/B73-dialogue-narrative-paragraph-spacing.md` | 更名为 B76 段落间距。当前 B73 的作者行为任务与它不同。 |
| `slices/B85-model-interaction-request-projection.md` | 早期模型交互总计划重编号 B87，当前 B85 的窗口设置是独立需求。 |
| `slices/B85-model-interaction-request-projection/R00.md` | R00 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R01.md` | R01 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R02.md` | R02 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R03.md` | R03 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R04.md` | R04 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R05.md` | R05 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R06.md` | R06 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R07.md` | R07 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R08.md` | R08 的旧 B85 目录在 4007758d 转入 B87。该批目标及剩余责任见上面的 B87 子卡。 |
| `slices/B85-model-interaction-request-projection/R09.md` | R09 的旧 B85 目录在 4007758d 转入 B87。早期 R09 的内容版本及后来授权批次的去向，须依对应提交，现 B89 按 A01–A08 接收授权范围。 |
| `slices/B85-model-interaction-request-projection/README.md` | 早期 B85 模型交互共享说明迁入 B87，当前 B85 是模型窗口设置。 |
| `slices/B87-model-interaction-request-projection/R09.md` | 在 7af913d0 迁入 B89/A01，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R10.md` | 在 7af913d0 迁入 B89/A02，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R11.md` | 在 7af913d0 迁入 B89/A03，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R12.md` | 在 7af913d0 迁入 B89/A04，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R13.md` | 在 7af913d0 迁入 B89/A05，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R14.md` | 在 7af913d0 迁入 B89/A06，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R15.md` | 在 7af913d0 迁入 B89/A07，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/B87-model-interaction-request-projection/R16.md` | 在 7af913d0 迁入 B89/A08，按有界委托的新设计承接。B87 的原签收范围独立。 |
| `slices/DAG.md` | 旧实施依赖索引，只作历史导航，现行排期在 NEXT。 |
| `slices/VS-001-turn-result-contract-spine.md` | 已提交的实际结果由 Interaction、受理回执与当前历史表达，归 B91/B46。 |
| `slices/VS-002-clarification-card-loop.md` | 关键问题经 ask_author/当前运行回复，归 B91。 |
| `slices/VS-003-confirmation-before-execute-loop.md` | 执行前的真实作者授权归 B91/B46/B89，不能由一次普通同意扩大范围。 |
| `slices/VS-004-tentative-artifact-adoption-boundary.md` | 创作候选默认 tentative，作者选中与正式采纳沿 B46/Q1C 区分。 |
| `slices/VS-005-accepted-artifact-marks-projection-stale.md` | 采纳后刷新本书阅读与档案查询，归 AU08/P1，不以 stale 字串证明正确。 |
| `slices/VS-006-turn-memory-write-through.md` | 对话历史和长期作品事实分源，Q3C/VS-00G 保留作者裁决。 |
| `slices/VS-007-intent-registry-expansion.md` | 模型决定意图与探索；旧 intent registry 路由独立扩张退役，B27 验语义。 |
| `slices/VS-008-provider-gateway-real-adapter.md` | 本地适配器的真实可用性与设置由 SU01/B85 核。 |
| `slices/VS-009-governed-memory-recall-pipeline-close.md` | 有效记忆的工作范围、来源与目标章归 B64/B95，恢复旧管线无独立必要。 |
| `slices/VS-010-novel-domain-core-objects.md` | 作品、卷、章、人物的稳定身份归现领域与 B93/B48。 |
| `slices/VS-011-real-provider-gateway.md` | 真实 Anthropic 协议由 Gateway/B82 按官方条件验证。 |
| `slices/VS-012-end-to-end-creative-turn-pipeline.md` | 创作端到端效果归 P1 的真实桌面、采纳、阅读及导出。 |
| `slices/VS-013-modify-draft-closed-loop.md` | 草稿与正式内容的精确修订分别沿 ProseRevision、Q1C、B67。 |
| `slices/VS-014-reading-mode-real-content-projection.md` | 正式阅读投影归 AU08/P1，未采纳材料不得当作成稿。 |
| `slices/VS-015-create-character-candidates.md` | 人物建议交逐项采纳；已有人物身份归 B47/B48。 |
| `slices/VS-016-quality-pass-character-outline.md` | 大纲及人物的真实结构与逐项裁决分别归 B93/B46，质量评价归 B92。 |
| `slices/VS-017-cross-turn-slot-accumulation.md` | 跨轮作者意图/未决问题由 B91/B95 保持，旧 slot 表单退出。 |
| `slices/VS-018-llm-call-logging.md` | 物理调用日志、关联与脱敏归 Gateway/NovelTelemetry 与 B71/B82。 |


## 20. 2026-12-11 以实际创作价值重排任务池

作者要求先登记 B101 的深入分析，并重新梳理任务池顺序。此处记录本次重排的决策与范围，不维护第二份活动队列或进度源。依据 AGENTS 2026-12-11 阶段裁决、项目画像、tasks/README 及 §19 的全量去向；在 12 月 9 日全池复核基础上增量核对当前 NEXT 原候选/条件项、此后改变的主要原任务及相关原文现役小节。没有重新逐份阅读所有历史 Markdown，不宣称本轮全仓任务状态完成审计。基线 `8c2a48ed`，开工时 8 份 B101 文档 WIP 为上一轮会话遗留的同一登记工作；无生产改动。实际只读核合成《雾渡》仍为4章，第五章候选 run `run_mxiho9n5_aq3` completed/13，与 [P1 原记录](slices/VS00D-G-GAP-RECONCILIATION.md#第四章待采纳稿修订缺口)一致。

### 排期判断

- **主线是可持续创作的应用能力，不是完成历史编号。** 当前 P1 保持唯一队首，以本次自然创作检查点为切换边界；能安全写就写，影响主线的真实缺陷同批解决。B101 是作者亲自指出、在当前使用中可直接验证的核心缺口，优先成为下一独立候选（先 CP0，再按核定设计做 CP1），不必等10–20章全部写完。P1 原连续创作、重开、阅读、导出、文学质量退出标准不缩减。此轮只登记和排序，未启动 B101 实施。
- **先让作品可控、可信、可读、可带走，再扩大工作量。** B101 的编辑、B67 的旧章来源、VS-00G 的设定供给、B64 的目标章窗口、B48 的人物身份、AU11/B42 的实际交互与材料证据、VS-00F 的设计/实现/进度审读优先；B57 的来源与写入安全按真实风险及时核查；AU08/P1 统计/AU10/B66 覆盖正式作品读取、输出和可恢复性。备份/恢复的具体资源授权仍在，不能以“保护数据”为由擅建数据库，也不强制等待全 B66 才允许合法非破坏性编辑。
- **当前实际运行问题优先于形式化证据或平台扩展。** B71 12-10 原参数与调用身份治理有实际消费，B82 G3/G5 可先核已有/实际本地证据，R19 仅保留未闭环专项及资源条件。它们不与文学质量、供应商可用性混签。B90、AU03 仍有独立作者价值，按真实操作安排；B92 先用书稿判创作能力价值，再讨论提高产量及独立复核。
- **保留委托与规模的正确因果关系。** B89 授权及撤销先于委托自动采纳，B52 纯起草有独立可执行价值，不要求全 B89 才能交多章候选。B50 比较独立复核真实增益，不建通用多 Agent 平台。B99 的人物纠正承接 B101 的实际身份/权限设计，B98 与 B97 分别核单书资料和跨书作者素材，B100 仅封面首场景 CP0。B88 与 SU04 共享实际打包启动证据，B85 核已有设置，B83 核实际计量而非 Token 优化；SU03 不预设恢复。
- **状态与可推进性分开。** B46、B47（人物范围）、B91、B93、Q1C（全书规则范围）、Q3C、B94、B87 各自已经在原文限域结案，不恢复为大型前置；新独立问题沿 B101/P1/B67 等现责任核定。AU08 文件级 done 不代签其独立“阅读失败与重读” todo；SU04 的本机启动反馈可独立准备。R19/官方凭证/额外数据库等按原条件；B95 保持作者本日延期，B54/B55/B56 仅有实际触发才启动独立能力，B77 等原延期不解除。Q3C 已结案的旧引用不冒充现开放事项。B57/B82/B66 等准备或核查可列候选，实际受限执行不自动获得授权。历史归并与退役项按 §19，不复活旧 driver、协议或测试体系。

### 新登记及真实差额

[B101](slices/B101-author-direct-work-asset-editing.md) 是“作品档案的作者操作与创作协作闭环”，保留 AU-12/B93 有效边界。正文校稿不能等同整章 replace_scope；概况旧候选与直接更新的版本竞争为当前源码风险待核，归 B101 CP0/CP2，不重开 B47；AU-12 correction 的现役消费者待核。实际对象、三态、结构身份、来源、合法效果、派生维护及正反例已登记，逐操作最终写入资格和破坏性删除政策尚待 CP0 核定。

本次重排原 NEXT 30 个候选均保留独立责任入口（有些只可准备/设计/补证），按业务优先重新排序，不以数量、历史编号或截止日期机械排期；条件项不冒充已就绪工作。B77 原延期补回明确引用；未删任务文件、未宣称未测场景通过、未以重排销账。后续唯一实际顺序见 [NEXT](NEXT.md)，原任务仍是各自状态与实施授权真源。

### 同日复核：优先级不能由新需求本身推出

作者追问 B101 排首原因后，同意重新评估。上方初排以直接编辑的作者价值和复用性为由将整个 B101 置首，尚未证明它是当前最大返工来源或必须先解决的依赖；该排序判断由本节校准，不撤销 B101 需求或修改其他产品裁决。基线 `65d674f8`，复核 P1 第四章/第五章原记录、B67、VS-00G、B42、B64、B101 现行入口；未重跑模型或读写作者数据。

| 比较对象 | 实际证据及限制 | 下一步价值 |
|---|---|---|
| VS-00G | 已发生盘点混入未采纳信息、违反已供应挂桨要求、伏笔未实际另读；部分人物和规则采纳/读取已证 | 用第五章审读先核作者裁决、事实来源与实际消费，分清应用未供给与模型没有使用；不假定所有设定缺口需要新机制 |
| B67 | 第四章实际修改后采纳，第五章未实际重读第四章新版；此前前三章当前摘要版本已匹配，语义不等于版本正确 | 利用已经发生的修订核新版、旧观察资格及实际后继错误；不为新建编辑入口而等待 B101，不把未重读自动判成错误 |
| B42 / AU11 | 现有真实请求、拒绝与改稿记录已出现错对象、错误自述、未实际读全等现象 | 沿原件查因果、真实可观察交付和最低成本修复；与前两项同书共享取证，不新设模型能力专项 |
| B101 | 作者明确提出直接修改，实际现有稿件可继续交付；没有对照证据证明缺少直接编辑阻断 P1 或占最大返工 | 保留 CP0 和首个正文局部校稿 CP1 的高优先独立价值；出现真实校稿摩擦、依赖或危险写入时前移相应 CP，而非全批锁定首位 |
| B64 / B48 | 现有有效窗和人物修订各有独立义务；本轮尚未确认相关时点或同名造成当前第五章的实际错误 | 通过真实回写、人物操作与材料适用性取证；一旦成为当前必要前置即时解决 |
| VS-00F | 已积累若干真实设计/实现偏差，可供审读 | 对照原文，作者裁决偏差；不以自动重写代替裁决 |

判断顺序：先处理已确认损害、越权和主线不可继续；再比较实际创作正确性与返工影响、真实依赖、证据强度及下一最小行动；便利性与扩展不能凭最新登记自动抢占。证据不足先作低成本核查而非大规模实现，不编造权重分数或新治理机制。P1 唯一当前任务，优先以已有第五章候选审读和真实后继取材消除不确定性；候选顺序仅表达当前最值得推进的下一步。确认缺陷即回现有责任任务处理，已证机制不重做；到实际校稿、阶段完成或新阻断时重新比较。B101 后续完整义务、AU-12/B93、B95 延期及其他原候选的既有启动条件不变。本次仅修正前八项的相对顺序/下一步，其他二十二项保留，不宣称新的产品验收或完成状态。

## 21. 采纳项重构排期复核

2026-12-12，基线 `8544ff3f`。作者要求回到采纳项重构，复核 CP1–CP4 再推进 CP5。沿 §19 全量去向和 §20 取舍，核对原 30 个候选的状态入口、条件项及其后变化的相关任务。执行与样本见 [P1 采纳项重构复核](slices/VS00D-G-GAP-RECONCILIATION.md#采纳项重构复核)，唯一排期见 [NEXT](NEXT.md)。

**偏离发生在恢复工作时。** `ad1e1dbb` 留下的目标是用连续创作验证候选从产生到退出。桌面启动一度受阻，期间经作者确认先做结构保真。到 `0183ad1b` 桌面已恢复，NEXT 却把修第七章和继续写后文列为下一步，只在末尾保留 CP1–CP4。随后时间线反例转入 B54（`f7ff00e4`），登记 B102 时又把研究列在队首（`67ca1e4b`，未实施）。B102 暂停后，`8544ff3f` 又只列了等待作者选稿，漏掉了可独立推进的验证。问题出在用最近一次试写的后续动作覆盖了原验收目标。原文查阅、修订保真和时间疑点各有价值，均不能说明作者是否少做了无意义的决定。

**重排依据。** 旧提案集中于自然开场和整理书稿，先核当前应用怎样处理这两类意图，以及真正需要入档时能否交付可裁决方案。VS-00G 负责出处、否决和后继使用，AU11 负责自然引导，二者可复用这次取证。B67 核旧章修订后的独立依据，B54 保留原失败并单列领域问题，B42 核实际请求、观察与交付之间的证据。B101 保留作者直接编辑范围，局部版本竞争按真实风险处理。保留原 30 项，另列已启动的 B54，未以调整顺序关闭任何事项。B102 暂停、B95 延期条件不变。

**回到主线的条件。** 发现问题先指出它妨碍哪一步作者操作，有何证据。涉及作品损害、越权或确实阻断当前判据时，按原责任解决必要部分，解除后回到被打断的判据。仅影响某次选稿的疑问只暂停相应写入，继续其余可做的核查。其余发现留在原任务，单独登记不自动前移。NEXT 只指向当前可执行动作，试写记录和验证结果留在原任务。

## 22. 人物档案和作者决定的任务衔接

2026-12-13，代码基线 `3984f2ce`，结合本轮已确认的设计。按 §21 保留 P1 当前任务和候选顺序。[VS-00G 实施方案](slices/VS-00G-fact-inventory-run/character-decisions.md#人物档案与作者决定的实施方案)负责把新增需求拆进现有创作链。下表只解释分工与依赖，实际进度回原任务。

| 作者遇到的问题 | 由谁推进 | 如何共用证据 |
| --- | --- | --- |
| 同一想法反复改，另一个创意也想留下 | [P1](slices/VS00D-G-GAP-RECONCILIATION.md#两种身世和一盏灯) 继续 CP1、CP2 的手改、打断和重试，CP4 核非逐字及跨类型关联 | 作者否定一个方向不等于舍弃所有相关稿。旧稿的执行资格、讨论、比较与结束由 P1 判断，不从人物列表或记忆状态另算一遍 |
| 一次说定三件事，换会话后不想再重复 | VS-00G 承接 P1 CP3 的作品级决定与后继消费，[AU11](slices/AU11-creative-partner-conversational-voice.md#自然对话的真实交付) 核是否理解和交付，[B42](slices/B42-model-behavior-evidence-tier.md#真实观察的取证链) 核实际请求 | 用同一轮原话、回执、新会话观察和作品结果分别判断。先做无小传的取舍，已有档案跨会话可读不能证明这条路径 |
| 正文里有人，或者 AI 认错了人 | [VS-00G 查阅](slices/VS-00G-fact-inventory-run/character-sources.md#从人物页查回书稿) 与 [B48 身份](slices/B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) | 检索不判身份。整理引用原文，身份纠正核影响范围。两人正式档案需归并时回 [B101](slices/B101-author-direct-work-asset-editing.md#1-目标与边界) 核操作资格和后果。人物关系展示沿 B99，不能成为查人前置 |
| 回改旧章后继续写，旧解释仍影响后文 | [B67](slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 核来源，[B54](slices/B54-continuity-time-and-state/readback.md#75-雾渡三处试读) 核故事时点，[B64](slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) 核局部决定的适用范围 | 在同一书稿对照改前、改后、撤销及不同章节。三者随首次实际依赖处理，不要求先完成整个时间线或档案编辑计划 |

**排期取舍。** 《雾渡》的[历史请求对照](slices/VS-00G-fact-inventory-run/character-sources.md#对话决定的跨会话使用)证明正式人物和普通纠正存在不同去向。这是先核查决定如何生效的依据，尚不能证明模型写错了后文。查正文可独立推进，人物归属的自动纠正要先能回到有效原句、尊重作者决定和撤销。遇到实际作品损害、越权或阻断，按 §21 先处理相应责任再返回。保留原有 31 个候选、暂停与延期条件及 P1 CP5 全部连续创作判据。

## 23. 统一创作决策的排期衔接

**2026-12-15 作者已确认排期，CP1 进行中。** 同一 P1 优先按[反向审查与实施顺序](slices/VS00D-G-GAP-RECONCILIATION.md#p1-反向审查与实施顺序)执行，先贯通单份正文，再验整组，保留下方各批次映射、未验义务及原九项判据。旧实施记录不代表新交互已验收。

2026-12-14，作者确认统一问答与稍后决定，并补充“创作必须选边时主动重提”。[原 P1](slices/VS00D-G-GAP-RECONCILIATION.md#统一创作决策交互与生命周期重构) 更名并调整内部顺序。§21 的历史复核和 §22 的任务分工保留。没有新增独立队列项目或重开 B91、B46、B47，也没有删减 [NEXT](NEXT.md) 的后续候选或解除既有条件。

原计划先用沈砚四份旧稿核对已经解决的内容。此次优先核查创作中主动发现仍未解决的分歧。两者都需要同源的原稿、取舍与版本，但后者在**没有作品提交**时也可发生，单靠后台响应写入会错过首次依赖。先用《秤》对应场景贯通前台与跨会话，再按原任务接续版本、源头分流、持续核对和连续创作。

| 共同场景 | 原责任和不可替代的证据 |
|---|---|
| 暂缓后换会话，创作走到分歧处 | P1 核同一问题的重新呈现、回答、授权、恢复和正式结果。[B42](slices/B42-model-behavior-evidence-tier.md#真实观察的取证链) 核真实观察回流，[B54](slices/B54-continuity-time-and-state/readback.md#75-雾渡三处试读) 核船期时点和知情范围，[B64](slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) 核适用范围。无需先完成各自全部专项 |
| 对话、日常整理、明确写入和稿件回改 | 沿 §22 的 VS-00G、AU11、B67 和 B101 职责。P1 保留跨稿消化、操作资格与作者原文保护。档案自然形成须有消费者接替，不能用减少后台任务删掉现有能力 |
| 组件替换、旧入口退役 | 在 P1 对应纵切同步核 UI 设计、前后端消费者及实际 Tauri 验收。原记录、旧原型和历史截图只证明当时情况。按同一承接关系处理过时的专属检查，保留全部独立业务判据 |

## 24. 2026-12-26 由真实长篇观察反推终点与后续排期（审查提案）

作者要求从愿景、设计、任务队列、现役实现及本书实际观察整体回查，明确完成当前长跑之后怎样迈向产品终点。本节为排期审查与设计提案，不是执行状态源，不自动解除 deferred/blocked、变更已签收范围或授权实施。当前唯一 NEXT 仍是 P1《天龙八部神游记》，20→50→100 章，按已确认自然作者互动、逐章分析及记录推进；到 100 章收尾，不自动续开 B53 或发版。真实严重损害/越权/无法恢复的阻断按原规则停止受影响操作；非阻塞 bug 留原 owner。

### 24.1 反向核定：终点不等于任务都变成 done

- 愿景以 00 §2.1–2.7、ADR-0037 为准：作者用自然语言与同一创作伙伴从想法、制定/修订方向、写稿、讨论、合法定稿、继续创作到阅读、带走作品；应用负责可信事实/身份/权限/事务/实际状态和有界工具，不代替创作判断。项目终点是可长期演化的小说创作 Agent，而不是固定十步流程、独立五账、多 Agent 平台、提交数量或模型无限上下文。
- 产品验收沿 novel-output-milestones 的 P1 10万、P2 50万、P3 100万、P4 500万规模能力与独立文学审读。P1 的历史 75章/101421字签收只证明旧范围；当前长篇试用 30 正式章/174778 字，且 20章104029字、622 请求、504.79 分钟；这些不是当前 P1 完整 DoD 或 P2 签收。50/100章必须以实际作品、自然作者互动、原件与正式回读、真实请求、失败和返工、读/导出/重开证据取证，不能以凑字代替文学结果。P2 后的规定结构完整、固定每10章摘要、P3 卷数及自动检测旧措辞与最新裁决存在不一致，需按现役产品愿景改写为**支持能力与按作品需要的真实验收**，而非每书每章强制；保留历史原证据和各阶段规模能力，不以更新标准降低内容/数据保护。
- 实现态 00f / ADR-0037：主 Agent、现 RequestIR、作者问答与事务、档案分页/检索/版本、阅读和 Markdown 导出、持久历史、三类 provider 投影、桌面启动与真实进度机制均有现役实现，部分有真实窗口证据。不能用旧 MicroPlan/Planner/独立 Ledger/自动章摘要/runner 或历史 PASS 签收新架构。对账 §19 已逐项处置当时 278 份文档及历史路径；本轮复核当前 278 份 slice 文档清单、NEXT 1+30 候选及全部 49 个不同原任务链接，逐项比对状态入口和 §19/20–23 归属；不是对每个历史子卡重跑。AU04/AU06 归 B91/B89、B39 归 B71/B42、UA01 provider 流归 B71/B82/B91，旧父文件仍有 doing 并非恢复整个任务的理由。
- 实证差额：本书历史主线/人物/信息揭示曾漂移；当前第31章首稿有真实已提供的第30章材料和当前作者要求，却复写已发生情节，属于材料使用/模型语义问题不能一律归因应用；同一生成请求 191990 input tokens、有 main_goal 的按需工具回执但没有 8条全书规则完整原文，证明主动底座缺口并与语义质量分开。容量硬界已在本书修订中实际触发并可换会话回查恢复；高 token 消耗本身不是错误。不能将多写到100章认作已治愈全部根因。

### 24.2 首个实施纵切（作者已确认产品方向，具体实现待审查）

| 层 | 现有责任与真实差额 | 前向落地 |
|---|---|---|
| 作品/设计 | WorkProfile.fields、WorkArchiveRepo.profile/current rules、Outline（主线三个标量及 plot_points/revelation_order；另有独立分卷计划节点）、works.planning_direction 的 main_outline、现 propose_outline 和采纳事务。正式大纲本书确实缺席，非实体缺失。VS-00C §3.0.1.1/§5.2、VS-00J、34 §4.3、NEM-GAP-01。 | 作品方向、适用的当前确认全书规则作为主动底座；大纲默认引导不强制，允许简纲或完整纲及随写随改。正式大纲存在时主动提供真实可用的主线骨架、核心冲突/主要节点/揭示顺序/结局意向等实际已定内容；没有就诚实缺席，不生成虚假默认。详细分卷及章设计和长 owner 沿原有有界读取/覆盖取材，不新增摘要库、规则索引或固定前置工作流。 |
| Application | WorkArchiveRepo.creation_overview 119–133 仅身份题材计数、has_main_outline；WorkArchiveService.outline_navigation 122–133 仅导航；profile_fact/asset_entries 有现有结构化、有版本材料。 | 复用既有对象/档案投影，区分全书稳定底座、当前实际创作位置（原目标保护）、相关材料。去重不复制 main_goal、不把每条 work scope 的临时确认都当永久规则，明示未知。短的大纲可以直接提供真实内容；较长规划复用有界真实字段/节点及完整覆盖状态、按需取材，不能将未获取部分说成完整。不以词表或匹配推断作者文学意图。 |
| 请求生命周期 | SessionHistory.minimal_base_messages 72–110 创建初始 Scope；prepare_execution 133–156 是实际发送前供给资格与正式版本核查点，CreativeMaterialRepo.formal_context_basis 41–94 已在读事务提供现有 profile/rules/outline 等版本（不是文字）。附件/steer 等新 Scope 可能替换旧事实，源码风险待验证。 | 从 prepare_execution 中的既有独立业务材料供给责任核定来源/版本/覆盖与真实实际请求；复用同一 RequestIR 与 base_refs/Observation 资格，保持独立作用域、不重复累积、旧版退出工作窗口但原历史不删。不把摘要/hash 或导航 ref 冒充全文，不伪造模型已查证/选用，不将 provider adapter 变成查询器。APP 保证当前权威值及目标；Agent 判断文学适用性、讨论和按需求证。 |
| 作者交互 | AU11/VS-00G/B27 自然引导与作品决定，现统一问答与作者明确指示可合法产生效果。B93 已限域结案，B92 章级能力和 P1 有实际消费者。 | 新书、作者问到方向、出现必要重大取舍时自然提出建议；作者可以开写、做简纲、改口或暂缓。模型建议在讨论阶段不是正式规划；明确作者决定按现授权/事务生效。已发生正文、计划、人物已知信息严格区分。不能以规划和正文不一致强制拒写或自动重写。 |
| 验收 | B42/B71 查真实 wire；VS-00G/AU11/P1 看效果；B64/B67 核有效版本、B92 核创作价值。 | 一条最小贯通案例：空纲直接开写→自然商议简纲并合法确定→换会话写章请求带实际当前方向、规则和大纲适用信息→作者改方向/规则后下一实际请求准确替换旧值、正文已发生事实不变→查看/修订/回读可追溯。附同书附件/steer、整理、无纲、局部大纲、长大纲、撤销/旧版及跨书边界反例；先核实际可达，定向验证受影响契约，劳逸和资源按现规则。供给成功不等于模型一定遵循，不增加固定检查模型、不做模型横评。 |

原责任归并：先由 P1 原观察/设计收口，将 NEM-GAP-01 供给及自然引导独立义务落到 VS-00G/AU11（B27 已有语义边界，B42/B71 共享真实证据）；VS-00C 与 00 §2.2/2.4 最小主动供给、VS-00J 的现行大纲契约修订，B93 不整体重开。具体实现前查重现有 field projection、version、base_refs、scope lifecycle，不新表/模块而产生重复责任。B92/P1 完成真实写作验证。无额外测试库、工作树或模型预算授权。

### 24.3 后续候选按产品阶段分组（建议次序，非第二份 NEXT）

| 阶段 / 退出结果 | 原 30 个候选的每项落点（顺序依真实依赖及下一动作微调） | 条件/共同证据 |
|---|---|---|
| A 当前观察收口 | 当前 P1 继续到50/100；阶段审读 VS-00F 的已有材料不妨碍取样。 | 每章实际原件、回执、文学与系统因果、时耗/请求；100章停止连续派发，按当前任务退出判据审查，不自动启动后批。 |
| B 让 Agent 写得对、知道在写什么 | 1 VS-00G，2 AU11，3 B42，4 B71，5 B82 本地可证范围，6 B64。 | 先用本书实证归责，方向/规则/大纲统一供给、人物与事实发现、当前目标与证据版本。B27/B39/B92 共享原义务；R19 未证专项不重复；B71/B82 以本阶段需要的物理请求核查为准，不等待云端凭证。 |
| C 让长篇可纠错并真正发展 | 7 B67，8 B54，9 B48，10 B101，11 VS-00F，12 B90。 | 旧章回改、不同叙述时间和角色身份、同源修订/直接作者操作、按需审读主线与实际正文/伏笔兑现；B55/B56 在有风格/质量真实触发时接入。已有通过只复验未知或变更范围，不恢复五账；B90 独立排版仅改表现。 |
| D 作者能安全掌控和带走作品（现役 P1 的完整产品闭环） | 13 B57（安全跨阶段优先），14 AU08，15 P1-word-count-audit，16 AU10，17 B66，18 AU03。 | 真实目录/正式正文、读失败恢复、完整导出、重开续接、源隔离、备份/恢复设计与受控验证、从历史来源另开。保护内容/权限风险立即前移；备份/恢复库需另授权；BUG-001/006/011/017/028 与 BUG-033 按真实归属、严重度和原记录关闭或明确条件，不因一次正常交稿自动勾销。 |
| E 长期可持续运转，再扩展到 P2 | 19 B89，20 B52，21 B50（仅比较独立复核真实价值）。 | 先按已有 B95 触发条件核上下文硬界/可恢复性，B104 动态计划可见、可更新、不等同全书大纲；二者经作者确认再启动实际设计。作者有界委托先于自动正式写入，纯批稿可独立，批量写作和多 Agent 并非人工协作长篇的硬前置。B53 50万里程碑另核预算、实际作品和 P1 完整闭环，不把100章自动算500K有效字。 |
| F 扩充创作资产与作品管理，同时推进 P3/P4 实证 | 22 B99，23 B98，24 B97，25 B100。 | 人物势力关系应基于已有身份与正文依据；本书外部资料与跨书个人素材分权。B79 导入须作者启动，B100 先封面场景验证，不先产品化多模态平台。B103 合成500–1000万字容量与派生数据在实际 P3/P4 扩展前专项验证，不复制整书或将压测算文学能力。P3 100万/P4 500万按阶段验证长期人物、主支线、伏笔、跨卷取材、修订/恢复、阅读/导出。 |
| G 可安装可使用的发布准备（随各阶段核实实际阻断，最终统一验收） | 26 B88，27 SU04，28 B85，29 B83，30 SU03（必要性取舍）。 | 模型与窗口设置实际有效、供应商错误/用量如实、桌面服务/进程资源与恢复一致。SU01/BUG-033 本地配置可先核，官方实模/签名/平台凭证与 B65 打包态仍依对应授权；CI 正式 Tag 才打包、不在本地复制应用。发布前至少证明目标环境可安装启动、正常作者独立操作、数据保护与可取回作品，再由作者决定目标版本/正式发布。无需因所有历史观察、偏好或远期功能排列而无限推迟。 |

原候选30项均保留可定位入口；上述阶段里的检查点不等于整批必须串行关闭。其他原 NEXT 条件：B102 暂停但已在人物/全书方向等实际领域观察到能力消费差额，先用本次统一供给纵切核通用根因，不另起能力平台；B95 正确性触发与独立 token 优化分别处理；B103/B104 Clean 条件已完成但仍待作者排期及设计；B53 真实长篇里程碑依作者预算；B55/B56、B68、B72、B78、B84、B77 保留原实际触发/延期裁决；B79/B65/SU01/R19/Responses/Anthropic/B82/B83/I10 依原相应许可与证据。按 §19 的历史去向，不恢复旧 runner/固定门禁/Planner/五账、不开大量并行任务；B38 的语义分流按实际存书规则意图触发，不重复 Q1C/Q3C 已限域工作。推进的意义是每阶段交付一个可真实使用的完整产品结果，下一阶段在当前结果及实际差额上扩展。作者确认后调整唯一 NEXT 的候选顺序；保留当前 P1 不插队、无状态假销账、具体实施先审设计。

### 24.4 17:44–17:48 逆向审查（作者选择暂不重排）

作者明确「继续审查阶段顺序，暂不重排」。§24.3 七阶段初稿只是一种任务分组，不作为串行门槛。反对假设：若照此先完成全部 B/C，再做读/导出/恢复，或把上下文持续性与桌面可用性一律拖到后期，可能长期得到越来越多功能，但仍没有一份普通作者可以独立完成、保存、带走并继续的书稿。按真实依赖修正：

1. **把第一次完整产品闭环前移，不等待所有领域功能。** 现 AU08 正式阅读已有 scoped 实窗；AU10 原任务仍写逐章异常映射空列表，但现 ExportService.export/2 已直接消费 ReadingProjectionService.snapshot/1，ReadingProjectionRepo.snapshot/1 在同一事务读目录与可达正文，write_export 先 staging 写完关闭再 rename 并清理；BUG-032 已处理文件写入失败。故只需用真实多章现有样本核读、导出、重开及异常，不应重写导出系统或等待所有 B54/B101/B67。B66 官方工作区备份/恢复尚无完整实证，现 Tauri 注册未查到对应 backup/restore 命令，Markdown 不是恢复包。正式资料恢复前置于对外发布/高风险写入，不是普通写章或非破坏性编辑的总前置；具体库资源单独授权。B57 安全、真实目标/作者授权/正确回执跨阶段随实际改变直接核。
2. **方向、事实、修订与可恢复性并非串行四套工程。** 第31章跨会话容量失败后可回读原稿；两次局部修订后回执出现 chapter_slot_unavailable 并退回正确第31章 create（新候选/新拟对象，失去原修订关系）；最终作者在非采纳问答里明确要求入书，apply_author_answer 被 question_effect_not_offered 拒，进入精准新章确认后真实写入正式第31章。这是实际交互摩擦与结构保护的可查证据，不自动判缺陷：必须回 P1/B93/B101 与 VS-04 评审合法作者明确原话、新章候选谱系/能力保真，不能以绕过确认解决。正式31章179576字符，前26聚合及27–30原文hash均未变。该反例说明 B42/B71 真请求证据是每项验收方法，不是一个必须先完成整批的独立阶段；B64/B67/B54 等实际材料有效性与回改是第一完整创作纵切所需，不应等后一阶段才核。每个纵切贯通作者意图→实际材料→候选/正式提交→读回/续写，按实际缺口实施而非追一个修一个。
3. **规模隐患不能迟至 P3/P4 才发现。** 17:47 当前唯一 Dev 库 31,019,008 bytes，dbstat canonical 消息 20,721,664，interactions 4,927,488，drafts 839,680；两天 dev LLM JSONL 文件合计 432,877,711 bytes（所有开发调用，不能全归本书）。31章已发生 context capacity exceeded，换会话可恢复。源码 ProseSearchRepo.search_snapshot/source_version、AdoptionRepository.delivery_history、WorkSessionRepo.transcript_page（先 transcript 再 paginate）、SessionHistory.load_messages 确有全量物化/重读可能；实际延迟/峰值内存未测。B103 在 50/100 观察总结时先以现有库与真实日志只读核容量根因/趋势，完整专用库规模实测待明确授权、在 P2 扩大前安排；不顺手重构或清理运行日志、不为虚构规模引入缓存。B95 的长历史正确性是当前纵切责任，独立 Token 降耗仍按原条件。50万以前至少证明从任意位置有界取材和恢复，避免到百万后发现数据层不可持续。
4. **不把效率和扩展变成核心前置。** B104 动态计划可见性独立于全书大纲，是复杂任务作者体验，可用真实长任务先核现 goal/events/steer、只做真实沟通收益的 CP0，不要求每轮显示；B89 有界授权是自动正式写入前置，B52 纯逐章初稿不是 B89 或 B50 硬依赖；B50 独立复核效果不佳可不推广。B99/B98/B97/B79/B100 是各自真实作者价值，按本书实际需求决策，不要求全做才达 P2 或 P3，也不取消原需求；当前仅设计/延期依原批准。
5. **发布准备独立于文学质量和规模阶段，不应列成最后才有第一次验收。** 目标 Mac 正常启动/真实本地 provider/数据安全/可恢复是最小可用结果；Windows/Linux、云端凭证、签名和正式 Tag CI 需各自真实授权及条件。BUG-033 health_check key-only 仍当前源码存在，云端未探活不可显示实连；不应因为本地 Splash 通过而宣称全部 provider 可用。SU04/B88/B85/B83 先按目标使用环境核必要断点，跨平台扩展后置。发布决策与 P4 成熟规模不可混签，不默认发布或打包。

**修正建议不是再新增一张阶段任务表，而是按递进的产品成果验收：** 当前 P1 观察到 50/100 → 现役完整作者闭环（从空白/已有书到自然引导、大纲可选、写章、纠错、正式作品、读/导出/重开；主动方向/事实供给是首个承重改进）→ 可持续中长篇 P2（阶段主线、人物、规则/剧情、修订后的连续性、容量/恢复真实验证）→ P3/P4 随作品与规模逐步成熟、验收100万/500万规模及500–1000万容量。安全、可观察真实状态、资源/恢复与实际平台可用性在每次产品成果验收中贯穿；增量效率/资产/多模态依真实消费者与实际收益启动，不冒充必要前置。NEXT 只在该产品成果内部按真实依赖、原任务剩余范围和已验证现状选择可执行 CP；完整候选和条件保留于原唯一队列。由作者确认这一阶段逻辑后，再核每个进入阶段的最小独立 CP、更新原文档当前标准及唯一 NEXT；本次没有重排、不开新实现。

### 24.5 18:06–18:09 任务级前置与退出审查（仍不调 NEXT）

四阶段仅为建议的产品结果，作者尚未批准排序变更。按最强反对者立场，若缺少一个任务也能达成相应产品结果，就不能把它整个列为该阶段硬前置；但原愿景明确承诺的功能不得因此销账。以下只列各原任务的实际剩余 CP、前置和不做会失败的作者结果；同一实际纵切的实现、证据和消费者共同验收，不要求先完成整批。先证实应用缺口，再设计/实施，并按现役合同和真实受影响路径验收。

| 建议排序及类别 | 原责任和具体下一步 | 实际前置、缺席导致的失败 |
|---|---|---|
| A0 当前观察（不变） | P1 20/50/100 真实普通作者创作；50/100 集中汇总实际失误、返工、材料/版本、读回及实际用量；VS-00F 以该书真实方向/阶段承诺对原文，未立纲不强制补。 | 章数是观察规模，不能把真实问题与模型调用数量当能力通过；若实际作品损害或不可恢复硬阻塞先处理必要边界。 |
| A1 现在已发生的核心正确性（条件前置，不开新宏观任务） | P1/B92 章级用例和目标保护、B93 已限域结案，仅新章位/修订谱系/明确作者原话与问答的真实反例按原义务核；B94 容量准入与恢复；B42/B71 真实请求探针及 R19/B82 对应局部证据。 | 31章实际，正确候选在新会话回读但局部修订遭章位不可用后退回新稿，问答合法确认恢复；32章完整读了31章及10条决定仍混淆孩子期限、同日伤。若错误来自确定性位置、版本、权限、恢复，修该 application 链；若实际供给完整而模型误用，不加关键字/强制步骤。先前 B92《神仙》106请求19次 propose_prose、0次 propose_outline，有真实设计组合缺口，但当前应用已实现 prepare_chapter_work，不能原样重开整批。 |
| 1.1 P1完整闭环首个实施纵切（必要） | VS-00G + AU11：在同一《天龙八部神游记》或作者明确授权同类真实样本中核作品方向、全书规则、可选大纲的已确认信息主动供应，现稿/当前目标与局部作者改口各归适格来源。B27/NEM-GAP-01 共享自然语义责任。 | 现 WorkProfile/Outline/WorkArchiveService 已可查，SessionHistory/RequestIR 负责可靠有效底座；不建新大纲或默认流程。空纲开写、已有简纲、更新/撤销、换会话/整理及附件Scope，实际 wire 和文学结果分别核证。无此步，主创可忘长期方向或隔会话要求作者重讲；已有实际问题。 |
| 1.2 P1同一纵切按实际依赖（条件必要） | B64 指定章事实窗口、B67 有效来源/回改、B48 同名人物、B54 故事时点。先检查现役目标/出处/TimeTool/MaterialSource，补实际暴露且无法现能力解决的部分。 | 1.1 当前作品与目标身份、实际版本资格；错误前文知识提前泄露、旧版推断继续生效、错人、将请求/估计当成已发生事件。B67 12/23 已有原文与独立来源通过、B48 12/13 同名部分通过，不整批重复；B64 特定旧章有效窗才需要独立实现，B54 CP1a 已有机制且真实消费有失败，32章计划/返程错用触发真实审查但不能直接推出缺 timeline 表。 |
| 1.3 P1完整作者操作（必要结果，具体 CP 按需） | B101 概览CP0/CP2/CP5部分已实窗，仅核正文准确直接校稿、人物/规则/目录真正需要修改的原入口；B90 只排版独立保真任务，不是文学质量或创作主链前置。 | 直接操作必须有精准对象、合法效果、原件与版本；复杂文学影响回对话。缺少编辑不一定阻断一章，但作者反复为单处机械纠错付模型成本。B101 与 B67/B48共享版本/身份，不要求整个前者先于后者；B90 恰有分段真实需求才推进。 |
| 1.4 P1同一书的产品验收（必要，可与1.1–1.3实际取证穿插） | AU08 阅读失败与重读；P1-word-count-audit 真实目录/正式正文计量；AU10 当前多章导出及异常；AU03 普通新会话先验，显式历史来源另开作为独立作者价值。 | 作品已存在可读可导的 31章；不等待所有领域重构。当前 ExportService 同一快照读、staging→rename 已修复写入失败，先验真实现役行为而非按旧失效描述重建；作者能读取正确章、退出重开继续、完整带走书稿。AU03 显式分支非普通跨会话恢复前置；UI未传来源相关 CP 真实场景才推进。 |
| 贯穿P1—P4（硬底线/必要保障） | B57 真实可达来源和权限反例，B66 工作区备份/恢复，B71/B82/R19 对受影响实际协议，SU04 当前环境真实启停与反馈，SU01/BUG-033 实际配置与探活，B85 实际窗口设置核验；B88 端口消费者按实际端口需求。 | 不能为追进度带来作品损坏、越权或假报结果。B57 先证实际现役防护，避免建 Guard；B66 最小恢复设计和受控验证是对外真实数据使用/高风险恢复的前置，不自动增每日备份或阻塞普通合法编辑。B71/B82 本地/云端分别明确实际协议，后者不阻塞本地；B85 与 SU01 同源不重做设置，B88 自定义端口不是固定端口健康启动必需，SU04 可独立验。 |
| 2.1 P2核心能力（必要验收） | VS-00F 同书阶段审读主支线、人物、规则、伏笔及知情信息，作者对照大纲（有则用）/阶段方向与真实正文决定保留偏离或修订。B92 文学价值与有效场景，B55/B56 只按已证风格/质量真实问题接各 owner。 | 1.1–1.4 的真实可靠闭环及已验证材料不变量；不允许重复建设五账、固定质量门或每章规则扫描。若作者已经可以对有据偏差作不同取舍，则不需恢复专用账本；若持续漏重要差异再以实际症状核必要机制。 |
| 2.2 P2扩大之前（必要方向，不先开整批） | B95 合法长历史退出，当前正确性沿P1/B94；B103 DB/查询/呈现规模：50/100用相同书稿只读取样比较大小/请求/延迟可观测量；更大合成库实测另授权。 | B95 12/11四章已发生窗口拒绝，新会话可恢复，不能将31MB数据库当窗口阻断原因；B103 现全量物化是独立链。先按真实影响、保持原文和身份，才决定是否优化。若不在扩张前验证，可能在更大书稿无法有界查阅和恢复；纯成本优化保持原延期。 |
| 2.3 P2规模里程碑 | B53 50万字连续创作/多卷或篇章按实际作品需要、连续性审读、读回及完整导出，原人评 I10 独立；不硬建摘要/完整大纲或每章字数阈值。 | 当前100章观察与完整P1不相等；1.1–2.2实际达到相应结果且作者批准额外预算/排期。50万为能力取证而非单章硬门。 |
| 2.4 作者体验与效率独立措施（按需，不阻断P2） | B104 动态计划和后继可见进度（现 goal/events/steer 已有）；B89 有界委托；B52 两至三章逐章初稿的独立能力；B50 只读独立复核增益。 | B104 需要真实复杂任务及作者可见意图，不能将它作为小说大纲；B89 只有合法授权/撤销及明确范围才能自动正式入书；B52 纯起草可以先于 B89 完整任务，正式自动采用依 B89；B50 没有净新增发现可不推广。B52 长期批次属于原 P4 明确承诺，阶段后置不是永久取消。 |
| 3.1 P3/P4规模能力（原承诺） | B103 500–1000万真实容量专项及现域跨卷治理；B52 长期有界批稿与真实恢复；B89 自动正式写入按授权才需要；B53后继P3/P4按原分期验收，不虚构已存在独立新任务。 | 先P2实际稳定、容量/真实性条件；百万/500万规模与文学审读双证据；不得用合成数据算真实书稿、不恢复LongRunner平台。如果需削减P4长期批量等原产品承诺，单独让作者裁决。 |
| 并行产品扩展（原独立需求、按消费者） | B99 人物势力关系（P2/P3可读/可纠正，优先有证实关系样本）；B98 本书参考资料；B97 作者个人素材；B79 导入（待作者启动）；B100 多模态先封面样本。 | B99 依 VS-00G/B48/B101 的人物真实身份及关系来源；B98/B97 依 B57 来源、作品范围、授权分责；B79 导入依合法读入和作品事实归属；B100 独立作者消费。不以这些范围尚未完成否定普通创作闭环；不是取消已登记需求。 |
| 每个发布目标的可用性（必要/条件） | SU04/B88/B85/B83，SU01、B65真实打包态/安全边界；SU03 昵称做必要性裁决；外部签名/平台/官方协议待具体条件。 | B83 计量来源不冒充内容质量，缺字段报未知；SU03 不作为里程碑硬前置；本机 Dev 通过不能代签正式安装、多平台或全部供应商。只有正式Tag CI打包，用户决定发布范围；无授权不打包。 |

原NEXT 30候选均在本节出现：VS-00G、AU11、B67、B54、B42、B101、B64、B48、VS-00F、B57、AU08、P1-word-count-audit、AU10、B66、B71、B82、B90、AU03、B89、B52、B50、B99、B98、B97、B100、B88、SU04、B85、B83、SU03。原条件项 B27/B39/B92/B94/B95/B102/B103/B104/B53/B55/B56/B79/SU01/B65/R19/I10 已对应真实责任或条件，B38/B68/B72/B77/B78/B84 原延期保留，不在无新增证据时硬开。BUG-001/006/011/017/028/033 逐个原任务核当前可达与阻断/风险，未验证不销账；无模型或任务词表门禁。以上是具体任务依赖和退出审查，不是新的任务状态源，也未改变原 NEXT；作者确认后才更新它的唯一候选顺序及现役原合同的必要划分。

### 24.6 作者裁决定稿

2026-12-26 18:14，作者选择「同意，定稿并整理 NEXT」。采纳 §24.4–24.5 的产品结果及任务依赖审查，四个阶段为当前百章观察、现役 P1 完整作者闭环、稳定 P2、P3/P4 成熟长篇，P2 50万、P3 100万、P4 500万原规模承诺与P4长期批量任务保持。安全、实际运行/资源、读回/恢复贯穿。确定现行大纲默认引导不强制、作品方向及有效全书规则/已有主线信息主动提供，与原按需求证及作者决定机制同源，详细实现待首个纵切审核。唯一 NEXT 后续30项按§24.5真实依赖重排，B103 50/100阶段只读容量核查，实际扩量前专项依授权；B95 与 B104 原独立启动条件、其他任务开放/延期及所需权限保留。当前唯一 P1 不变，未完成100章不自动切换研发，若发现硬阻断按原责任最小处理。无应用代码修改、不签收新的功能验收。

**18:20 作者补充决定：** 当前顺位是暂定基线，不锁死于这次审查。继续至50章做阶段复盘、100章观察收口后，按真实书稿、应用/模型问题归因、实际资源与返工、剩余义务及真实依赖重新审查并重排 NEXT。观察中先登记发现，仅实际严重阻断按原规则处理；不因为新反例随手启动研发，不因这份排序先验免除后续核查。原阶段目标、产品原则与候选的独立责任保持。

<a id="authoring-design-delivery"></a>

## 25. 2026-12-27 创作指令、人物与世界知识的实施去向

**发现与处置。** 作者指出设计、方案、执行任务和队列可能脱节。核对时 AU11 已有裁决记录，若干设计仅指向大任务，索引还写旧顺位。现沿 §24.6 的既有顺序把具体工作写回各原任务。下表只作导航，执行状态与验收结果回各原文，顺位见 [NEXT](NEXT.md)。本次没有改变百章观察、产品阶段或资源授权。 2026-12-29 补[四层设计与任务的纵向核对](#authoring-vertical-review)，查定稿范围、首个场景及条件项。

| 设计或需要交付的结果 | 唯一实施位置及分工 |
|---|---|
| [共同身份、主创、后台](../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)、[第一组 01–04](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#planning-tool-instructions)、[第二组 05–08 与统一续读](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#reading-tool-instructions) | [AU11-1 至 AU11-3](slices/AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) 负责实际指令、规划及阅读工具。第四至七组由 [AU11-4](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 对接原业务。七组已定稿的每一项、时间关系四项及 15、16 的分工见[逐项执行入口](#seven-tool-delivery)，跨组取舍见[场景复核](../docs/design/notes/2026-12-27-authoring-value-review.md#seven-group-review) |
| 五维动态上下文与四项执行机制 | [G1](slices/VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 核全书方向及持续供给。[AU11 跨组接续](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 核当前委托、原件、可用能力和真实结果。各业务操作在执行时核对对象、权限、完整性与实际提交。按[四层分工](#authoring-vertical-review)查各维度及机制的原任务。按[全书导航目标](../docs/design/00-vision-and-engineering-roadmap.md#whole-book-navigation)与 [VS-00F](slices/VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation) 核正常接续中的主动建议和作者改向 |
| [人物模型 35–36](../docs/design/domain/README.md) 与 [人物工具分工](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-tool-boundaries) | [VS-00G G2](slices/VS-00G-fact-inventory-run/G2.md#character-profile-scope)、[G3](slices/VS-00G-fact-inventory-run/G3.md#experience-implementation-scope) 承接 09A–09C、10A、10B、13、14C。[B48](slices/B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery) 承接 14A、14B |
| 37 人物关系，38 动态状态，39 认知与信息差，40 成长与弧光 | [B99](slices/B99-character-and-faction-views.md#relationship-delivery) 接 09D、10C-1 至 10C-3。[B54](slices/B54-continuity-time-and-state/state.md#character-state-delivery) 接 09E。[B64](slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery) 接 09F。VS-00F 接[知情与揭示的综合审读](slices/VS-00F-five-ledgers-three-state/perspective.md#knowledge-review)和[成长与弧光的跨章消费](slices/VS-00F-five-ledgers-three-state/growth.md#growth-review-delivery) |
| [四项查阅、六项提案](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries) | [VS-00G G4](slices/VS-00G-fact-inventory-run/G4.md#worldbuilding-delivery) 接[世界观与世界规则定稿](../docs/design/domain/41-worldbuilding-and-world-rules.md)和 09G、11A、11B。[G5](slices/VS-00G-fact-inventory-run/G5.md#writing-rule-tool-review) 接 09H、11C、11D。[G6](slices/VS-00G-fact-inventory-run/G6-facts.md#plot-fact-scope) 接[关键剧情事实定稿](../docs/design/domain/22-continuity-model.md#plot-implementation-scope)和 09I、12A。[G6 伏笔](slices/VS-00G-fact-inventory-run/G6-suspense.md#foreshadowing-scope) 按[伏笔与悬念定稿](../docs/design/domain/22-continuity-model.md#foreshadowing-implementation-scope)接 09J、12B。四项[工具指令](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-and-foreshadowing-instructions)已定稿，[共用验收](slices/VS-00G-fact-inventory-run/G6-shared.md#plot-tool-review)沿 G6 推进 |
| [创作 Hook 首期定稿](../docs/design/domain/25-maintenance-hooks.md#hook-refactor) | [B105](slices/B105-authoring-hooks.md#hook-start)承接现有执行器迁移，随 G2、G3 核[静态注册](slices/B105-authoring-hooks.md#hook-bindings)、[显式依赖](slices/B105-authoring-hooks.md#hook-dependency-proof)、[资源并发与同模型互斥](slices/B105-authoring-hooks.md#hook-concurrency)。新增执行器由对应业务逐项设计，[B92 §26.2](slices/B92-creative-capability-effectiveness-audit/creative-value.md#hook-delivery)核额外查证的收益。详见[任务池分工](#hook-task-routing) |
| 改动后的有效依据、实际请求、模型如何使用 | [B67](slices/B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 核修订影响，[B71](slices/B71-provider-message-fidelity/wire.md#instruction-wire) 核请求与传输，[B42](slices/B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核实际取用与成稿。共用场景，分别保留缺证与失败 |
| [七项后续自动化](slices/B56-quality-maintenance-gates.md#future-authoring-automation) | [B56 条件与验收](slices/B56-quality-maintenance-gates.md#automation-delivery) 依赖既有业务结果。手动审读、自动判断、强制检查的证据不能互相替代 |

<a id="hook-task-routing"></a>

### 创作 Hook 在现有任务池中的分工（2026-12-27）

本次按[全任务池复核](#L1532)、未单列工作、已退役和条件项查重，对照[当前调度](NEXT.md)、原任务和[现役实现](slices/B105-authoring-hooks.md#hook-baseline)。[原领域覆盖表](#L849)的缺口涉及几种不同责任。共用触发、领取、执行和恢复由 [B105](slices/B105-authoring-hooks.md#hook-start)承接。各项文学效果和授权仍由原业务验收。以下只作导航。

| 创作需要或旧方案 | 承接位置与取舍 |
|---|---|
| 作品变化登记、任务重试、旧稿已经兑现 | [B105 CP1–CP4](slices/B105-authoring-hooks.md#hook-start)负责迁移、同一触发点多项工作与退役旧分支。直接维护沿 [B101](slices/B101-author-direct-work-asset-editing.md)，实际确认、重传和完整效果沿 [P1](slices/VS00D-G-GAP-RECONCILIATION.md#统一创作决策交互与生命周期重构)。不重开 B46、B47 或已退役的候选库存 |
| 写前准备、取材未完、修订反馈及原件 | [G1](slices/VS-00G-fact-inventory-run.md#knowledge-delivery)负责稳定供给，[AU11](slices/AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery)负责工具和续查，[AU11-4](slices/AU11-creative-partner-conversational-voice/local-revision.md#revision-delivery)承接原候选 01 的组合修订、指定底稿接续和实稿说明，[B92](slices/B92-creative-capability-effectiveness-audit/creative-value.md#hook-delivery)比较额外帮助。[B42](slices/B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)和 [B71](slices/B71-provider-message-fidelity/wire.md#instruction-wire)区分应用主动供给、主创主动观察和成稿。保持 [B102](slices/B102-application-capability-consumption.md) 的暂停条件 |
| 人物小传、经历、关系和规则分项 | [G2–G4](slices/VS-00G-fact-inventory-run.md#knowledge-delivery)核人物与同版规则，[B48](slices/B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery)核归属纠正，[B99](slices/B99-character-and-faction-views.md#relationship-delivery)核关系。既有小传和补查随 B105 迁移。[规则分项 D](slices/VS-00G-fact-inventory-run/G4.md#world-rule-parts-delivery)由 G4 给出真实触发和消费者，不在迁移时预置空任务 |
| 写作风格、反馈与经验规则 | [G5](slices/VS-00G-fact-inventory-run/G5.md#writing-requirements-delivery)核本书要求和单稿例外。[四个时机的风格用例](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#writing-rule-hooks)保留为审阅建议。[B55](slices/B55-style-objects-and-consumption.md)及 [B68](slices/B68-experience-rule-governance.md)保留各自条件。重复反馈和正式采用均不能自动建立长期偏好 |
| 原章节摘要、场到章聚合、通用维护提案与低风险自动采纳 | [自动章摘要已退役](../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md#L796)。按需从原文和原件取证，页内整理只证明已查范围。保留 [B44](slices/B44-persistence-transition-boundary.md) 的历史结论与 [B43](slices/B43-gate-order-residual.md#作者主权与动作回执) 的写入前提。[B67](slices/B67-revision-aware-ledger-maintenance/revision.md#impact-executor-audit)承接原候选 02 的旧章回改、按需追查和独立依据复核，不单设通用自动追查执行器。无通用自动采纳或固定十三道检查 |
| 更新状态、记录时间线，发现伏笔与判断回收，更新五账与周期对账 | [B54](slices/B54-continuity-time-and-state/state.md#character-state-delivery)、[B64](slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)负责时点与认知。[G6](slices/VS-00G-fact-inventory-run.md#knowledge-delivery)负责剧情、伏笔资料。[VS-00F](slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决)核承诺、成长和方向，保留[维护与裁决留痕](slices/VS-00F-five-ledgers-three-state/trace-history.md#L7)。旧账表、定期跑批和独立回放按原裁决暂退 |
| 自动评价质量、判定伏笔回收、成长与方向，生成下一章任务、管理时间线、逐章检查全要素 | [B56 七项需求](slices/B56-quality-maintenance-gates.md#automation-delivery)分别沿原触发条件。自动检查、强制覆盖和是否拦截分开审。额外只读复核由 [B50](slices/B50-multi-agent-current-boundary.md#按需的独立复核)验证新增发现与误报 |
| 逐章起草、恢复、运行进度与委托 | [B52](slices/B52-longrun-batch-draft.md#逐章交稿与恢复)管逐章交付，[B89](slices/B89-author-controlled-execution.md#作者委托的最小闭环)管授权和撤销。单主运行沿 [B91](slices/B91-agent-turn-step-execution.md)，[B104](slices/B104-agent-dynamic-plan-feedback.md)管作者可见计划。队列恢复不恢复新的写权，不启动 [B77](slices/B77-goal-centric-runtime-architecture.md) 常驻目标研究 |
| 权限、容量、查询与索引 | [B57](slices/B57-sec-injection-boundary.md)保留权限边界，[B95](slices/B95-long-history-bounded-supply.md)保留上下文约束。正文索引当前[检索时核新鲜度](../apps/novel_persistence/lib/novel_persistence/prose_search_repo.ex#L119)，其增量化与全书物化归 [B103](slices/B103-long-work-scale-and-storage.md)，不因名称适合挂接就改为写章必跑 |

<a id="seven-tool-delivery"></a>

### 七组工具从定稿到原任务（2026-12-28）

按[最终分工与早期编号的区别](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design)核对。主创工具由 Application 提供，工具按主责原任务列一次，协作方另见下文。按独立职责计数，按组为 6、4、32、0、7、10、5，共 64 项。主表含原 60 项和 2026-12-29 确认的独立自检入口，后附[三项修订职责](#three-revision-tools)的定稿与原任务入口。含自检结果提交在内的 64 项指令已定稿。第四组两项为必须承接的能力，独立工具仍有条件。后台 `submit_review` 单列。下表按相同落点合行，第二列直达定稿，第三列直达该工具实施步骤。第四列是查找相应场景的线索，验收及执行状态读原任务。先从 [NEXT](NEXT.md) 的任务名找顺位，不复制排期。

| 组 | 已确认职责与指令 | 执行入口 | 要找的场景 |
|---|---|---|---|
| 一 | [01 查阅作品方向与规划](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344)、[02 提交作品概况稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1377) | [AU11-2 方向与简介](slices/AU11-creative-partner-conversational-voice/profile.md#profile-only-delivery) | 原方向能查，读者简介不泄底，改简介不改主线 |
| 一 | [03A 全书大纲](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#book-outline-instructions) | [AU11-2 全书大纲](slices/AU11-creative-partner-conversational-voice/book-outline.md#book-plan-delivery) | 保留开放结局，改向后下一场使用新方向 |
| 一 | [03B 卷纲](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#volume-outline-instructions) | [AU11-2 卷纲](slices/AU11-creative-partner-conversational-voice/volume-outline.md#volume-plan-delivery) | 只改指定条目，整卷分章不占正式章位 |
| 一 | [03C 章纲](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#chapter-outline-instructions) | [AU11-2 章纲](slices/AU11-creative-partner-conversational-voice/chapter-outline.md#chapter-plan-delivery) | 只改一场不改上层规划。需连同章位决定时联验[联合稿](slices/AU11-creative-partner-conversational-voice/outline-structure.md#outline-directory-handoff) |
| 一 | [04 准备单章工作设计](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591) | [AU11-2 单章准备](slices/AU11-creative-partner-conversational-voice/first-draft.md#chapter-title-review) | 按需准备，准许无纲起稿，旧设计不冒充实际前情 |
| 二 | [05 查阅作品结构](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure) | [AU11-3](slices/AU11-creative-partner-conversational-voice/read-location.md#reading-tools-delivery) | 查目录不换目标，明确选位时才核接续处 |
| 二 | [06 检索正式正文](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-prose)、[07 阅读正式章节](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) | [AU11-3 检索与读章](slices/AU11-creative-partner-conversational-voice/read-passages.md#read-book-passages) | 按查找、原章两种覆盖续读。章末、局部、全文的修改资格分开 |
| 二 | [08 回查当前会话](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#session-message-read) | [AU11-3 本会话原话](slices/AU11-creative-partner-conversational-voice/read-session.md#read-session-source) | 找回原话、原调用及真实回执。仅本会话，旧同意不复活 |
| 三 | [09A 查找人物](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#find-characters)、[09B 查阅人物长期资料](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-profile)、[10A 提交新人物资料稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-new-character)、[10B 提交已有角色资料稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-existing-character-profile) | [VS-00G G2](slices/VS-00G-fact-inventory-run/G2.md#character-profile-scope) | 查明身份、沿用旧人、补传与修订，手改及同名另一人保留 |
| 三 | [09C 查阅人物经历](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-experiences)、[13 整理一处人物言行](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-passage-instructions)、[14C 更正一处 AI 言行概括](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#correct-character-passage-summary) | [VS-00G G3](slices/VS-00G-fact-inventory-run/G3.md#experience-implementation-scope) | 原段可定位，只改单处 AI 概括，不动作者纠正 |
| 三 | [14A 撤下 AI 的一处错误归属](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#retract-ai-attribution)、[14B 按作者原话纠正一处归属](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#apply-author-attribution) | [B48](slices/B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery) | AI 撤误归与作者指认分权，改指一次完成 |
| 三 | [09D 查阅人物关系](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships)、[10C-1 提交新关系稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-new-relationship)、[10C-2 提交关系纠正稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-relationship-correction)、[10C-3 提交关系演变稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-relationship-change) | [B99](slices/B99-character-and-faction-views.md#relationship-delivery) | 双方同源。新名分、从未结盟、后来解盟分别验证 |
| 三 | [09E 查阅人物动态状态](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-state) | [B54](slices/B54-continuity-time-and-state/state.md#character-state-delivery) | 用所指时点的处境判断能不能行动 |
| 三 | [09F 查阅人物认知与信息差](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-information-gap) | [B64](slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery) | 分开亲见、传闻、人物采信与读者已知 |
| 三 | [09G 查阅世界规则](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-world-rules)、[11A 提交新增世界规则稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-new-world-rule)、[11B 提交世界规则替换稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-world-rule-replacement) | [VS-00G G4](slices/VS-00G-fact-inventory-run/G4.md#worldbuilding-delivery) · [规则分项](slices/VS-00G-fact-inventory-run/G4.md#world-rule-parts-delivery) | 新增与替换依据分开。只改禁令时辰，保留例外及旧时期 |
| 三 | [09H 查阅全书写作要求](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-writing-rules)、[11C 提交新增全书风格规则稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-style-rule)、[11D 提交新增全书创作约束稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-writing-constraint) | [VS-00G G5](slices/VS-00G-fact-inventory-run/G5.md#writing-rule-tool-review) | 合查、分稿、独立确认，单稿意见不过界 |
| 三 | [09I 查阅关键剧情事实](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-plot-facts)、[12A 提交新增关键剧情事实稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-plot-fact) | [VS-00G G6 剧情事实](slices/VS-00G-fact-inventory-run/G6-facts.md#plot-fact-scope) | 核证词和发生过的事，查无条目仍可读原章 |
| 三 | [09J 查阅伏笔与悬念](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-foreshadowing)、[12B 提交新增伏笔稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-foreshadowing) | [VS-00G G6 伏笔与悬念](slices/VS-00G-fact-inventory-run/G6-suspense.md#foreshadowing-scope) | 区分计划、已埋、实际回应和作者不再追踪 |
| 三 | [整理一条时间关系](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-instructions) | [B54 §8.11](slices/B54-continuity-time-and-state/capture.md#time-relation-instructions) | 按需提交可复用的原文依据，文字与计算关系分开 |
| 三 | [更正一条 AI 时间解释](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-ai-time-relation)、[撤下一条 AI 错误关联](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#retract-ai-time-relation)、[落实作者对一条时间解释的纠正](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#apply-author-time-correction) | [B54 §8.13](slices/B54-continuity-time-and-state/corrections.md#time-correction-instructions) | 同一解释换证、撤错、作者改正和下次重算 |
| 四 | [15 时间供给与推算](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary) | [B54 §8.6](slices/B54-continuity-time-and-state/timeline.md#time-tool-migration) · [AU11-4](slices/AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review) | 保留有效推算，普通创作无需先重建时序。替代验明再退旧入口 |
| 四 | [16 来源追查](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary) | [B67 修订影响](slices/B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) · [25B 原件](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-read-review) · [B67 追查](slices/B67-revision-aware-ledger-maintenance/trace.md#source-trace-100) · [AU11-4](slices/AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review) | 给定稿件正查走 25B，真实旧版反查有必要才另审 |
| 五 | [17 独立起稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) · [交付适配](../docs/design/notes/2026-12-28-prose-and-structure-tools.md#write-new-prose-handoff) | [AU11-4](slices/AU11-creative-partner-conversational-voice/first-draft.md#new-prose-instructions) | 先核可写位置，已确定就不重填，写完另核入书 |
| 五 | [18A 末尾续写](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose) · [交付适配](../docs/design/notes/2026-12-28-prose-and-structure-tools.md#append-prose-handoff) | [AU11-4](slices/AU11-creative-partner-conversational-voice/append.md#append-prose-review) | 读准末尾，只接一次。原稿已有修改不丢 |
| 五 | [18B 局部修订](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose) · [交付适配](../docs/design/notes/2026-12-28-prose-and-structure-tools.md#revise-prose-handoff) | [AU11-4](slices/AU11-creative-partner-conversational-voice/local-revision.md#revise-prose-review) | 单稿多处、严格选区、拟名与结尾，保护未动范围 |
| 五 | [18C 整体重写](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose) · [交付适配](../docs/design/notes/2026-12-28-prose-and-structure-tools.md#rewrite-prose-handoff) | [AU11-4](slices/AU11-creative-partner-conversational-voice/rewrite.md#rewrite-prose-review) | 整版读全才重写，保留多场归属及空位 |
| 五 | [18D 只调分段](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose) · [交付适配](../docs/design/notes/2026-12-28-prose-and-structure-tools.md#format-prose-handoff) | [AU11-4](slices/AU11-creative-partner-conversational-voice/formatting.md#format-prose-review) · [B90 预览与采用](slices/B90-application-formatting-capability.md#format-tool-delivery) | 纯分段不改非换行字节，预览、生效和重开联验 |
| 五 | [19 独立目录提案](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-structure) | [AU11-4](slices/AU11-creative-partner-conversational-voice/structure.md#structure-tool-review) | 独立调序、预留、正式改名，保留原文与对象身份 |
| 五 | [主创自检结果提交](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#chapter-self-check)（[声明与反馈](../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions)已定稿） | [AU11-4](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#chapter-self-check-delivery) · [随起稿接入](slices/AU11-creative-partner-conversational-voice/first-draft.md#new-prose-instructions) · [五项同版交付](#chapter-handoff-routes) | 只交当前实际待交版的判断和依据，补漏不改稿。与 B56 核同版覆盖和真实交付 |
| 六 | [20 查阅作者取舍](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-author-decisions) | [AU11-4](slices/AU11-creative-partner-conversational-voice/direction.md#decision-read-review) | 当前取舍、暂缓和历史原话分开查 |
| 六 | [21A 新增作者取舍](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#record-author-decisions) | [AU11-4](slices/AU11-creative-partner-conversational-voice/direction.md#decision-record-review) | 明确持续约定才登记，保留条件和否定 |
| 六 | [21B 修订作者取舍](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-author-decisions) | [AU11-4](slices/AU11-creative-partner-conversational-voice/direction.md#decision-revision-review) | 只替换明确改口部分，保留同句其余条件 |
| 六 | [21C 撤回作者取舍](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-author-decisions) | [AU11-4](slices/AU11-creative-partner-conversational-voice/direction.md#decision-withdrawal-review) | 撤回不恢复前版，一句话可涉及多个独立目标 |
| 六 | [22A 记录暂缓事项](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#defer-author-choice) | [AU11-4](slices/AU11-creative-partner-conversational-voice/deferred-decisions.md#deferred-choice-review) | 明确稍后再定，不把未答、未选变成待办 |
| 六 | [22B 撤下暂缓事项](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#withdraw-deferred-choice)、[22C 调整暂缓事项的再谈时机](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-deferred-timing) | [AU11-4](slices/AU11-creative-partner-conversational-voice/deferred-decisions.md#withdraw-deferred-choice-review) | 只取消问题与仅改再谈时机分别办理，不处置稿件 |
| 六 | [23A 提出创作问题](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#ask-creative-question) | [AU11-4](slices/AU11-creative-partner-conversational-voice/creative-questions.md#ask-author-review) | 讨论和征询不产生正式效果，等答前核齐多题 |
| 六 | [23B 请求正式确认](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#request-delivery-confirmation) | [AU11-4](slices/AU11-creative-partner-conversational-voice/confirmation.md#delivery-confirmation-review) | 对已有原件逐项或择一，不重复交稿或发题 |
| 六 | [24 处理已有未决问题](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#resolve-author-question) | [AU11-4](slices/AU11-creative-partner-conversational-voice/creative-questions.md#resolve-question-review) | 只处理有关的未决问题，保留无关等待及未发编辑 |
| 七 | [25A 查找交付稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries) | [AU11-4](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-search-review) | 同书跨会话定位，命中不证明已读 |
| 七 | [25B 查阅指定稿件](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) | [AU11-4](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-read-review) | 选择版本，查内容、历史依据或实际结果，不自动切换底稿 |
| 七 | [26 原样登记作者内容](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-verbatim-content) | [AU11-4](slices/AU11-creative-partner-conversational-voice/verbatim.md#verbatim-review) | 按原文取字与混合创作分开。原文交付后另核正式采用 |
| 七 | [27A 正式采用指定稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#accept-delivery) | [AU11-4](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review) | 只写入授权的原件和版本，独立项分别回执 |
| 七 | [27B 舍弃指定未采用稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#discard-delivery) | [AU11-4](slices/AU11-creative-partner-conversational-voice/author-decision.md#discard-delivery-review) | 放弃整份未采用稿。保留历史及手改，不改正式作品 |

**联动范围。**

- [AU11-1](slices/AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery)与 [G1](slices/VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint)、[VS-00F 正常接续](slices/VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation)承担共同身份、两种角色、当次动态供给及主动建议。后台只向 `submit_review` 提交指定页，随 [B105 人物改口](slices/B105-authoring-hooks/CP1.md#hook-character)、[读章补查](slices/B105-authoring-hooks/CP3.md#hook-reading)核材料与证据，随[中断恢复](slices/B105-authoring-hooks/CP4.md#hook-recovery)核过期结果。[提案兑现](slices/B105-authoring-hooks/CP2.md#hook-fulfilled)只核已有正式结果。主创可以直接讨论、写作或给出建议，不需要逐组调用。
- [跨组委托](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs)随原步骤核完整结果。[B92 对照](slices/B92-creative-capability-effectiveness-audit/tool-evidence.md#seven-tool-comparison)、[B71](slices/B71-provider-message-fidelity/wire.md#instruction-wire)与 [B42](slices/B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)共用真实请求和成稿，区分可用、读过、实际用到、处理成功和作者额外返工。
- 时间关系四项沿[按需整理机制](../docs/design/domain/22-continuity-model.md#time-relation-decision)、[独立前台工具](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-tool)、[最小输入](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-input)、[三类十三种关系](slices/B54-continuity-time-and-state/capture.md#structured-time-relations)及[纠正机制](slices/B54-continuity-time-and-state/corrections.md#time-relation-correction)。[时间线 50 项](../docs/design/domain/22-continuity-model.md#timeline-implementation-scope)的[取得与复用](slices/B54-continuity-time-and-state/timeline.md#time-material-delivery)与[叙事审读](slices/VS-00F-five-ledgers-three-state/perspective.md#timeline-reading-review)共用来源。[原执行器 03](../docs/design/notes/2026-12-27-hook-executor-candidates.md#story-time-review)已移出。
- [第五组](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prose-tool-scope)共用[写前章位](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prewriting-position-policy)、[04、05 题名](slices/AU11-creative-partner-conversational-voice/first-draft.md#chapter-title-review)和[百章证据](slices/B92-creative-capability-effectiveness-audit/tool-evidence.md#prose-tool-100)。18D 的预览、原文保全和真实采用另联 [B90](slices/B90-application-formatting-capability.md#format-tool-delivery)。[第六组](slices/AU11-creative-partner-conversational-voice/tool-boundaries.md#author-collaboration-review)和[第七组](slices/AU11-creative-partner-conversational-voice/tool-boundaries.md#delivery-tool-review)共同核作者真实提交、直接点选、问答、回执及恢复。 03C 和 19 的[共同决定场景](slices/AU11-creative-partner-conversational-voice/outline-structure.md#outline-directory-handoff)沿 AU11 核对，方案 C 及两项工具的联合指令均已定稿。 [规划共用约定](slices/AU11-creative-partner-conversational-voice/planning.md#planning-tools-delivery)及[随稿正式确认](slices/AU11-creative-partner-conversational-voice/confirmation.md#planning-confirmation-check)随 02、03A–03C 与 23B 核同一交付，新增参数建议与已定分工分开。
- [正式作品资料持续维护机制](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)按方案 C 定稿。改口沿 [B101 原对象维护](slices/B101-author-direct-work-asset-editing/maintenance.md#formal-knowledge-maintenance)和 G4–G6 分工核对。三项修订职责已确认，撤下、恢复等其他新增能力仍须分别核定。七项后续自动化沿 [B56 条件](slices/B56-quality-maintenance-gates.md#automation-delivery)，与主创日常判断分开。

<a id="three-revision-tools"></a>

#### 第三组补充 · 四类正式资料的三项修订（2026-12-28 分工与边界定稿）

| 已定职责 | 原任务 | 共同承接 |
|---|---|---|
| [提交指定写作要求修订稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#writing-requirement-revision) | [VS-00G G5](slices/VS-00G-fact-inventory-run/G5-revision.md#writing-requirement-revision-delivery) | 风格与约束继承目标类别，独立交稿。完整指令已定稿 |
| [提交指定关键剧情事实修订稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#plot-fact-revision) | [VS-00G G6](slices/VS-00G-fact-inventory-run/G6-fact-revision.md#plot-fact-revision-delivery) | 保留证言边界、依据和前史范围。完整指令已定稿 |
| [提交指定伏笔与悬念修订稿](../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#foreshadowing-revision) | [VS-00G G6](slices/VS-00G-fact-inventory-run/G6-suspense-revision.md#foreshadowing-revision-delivery) | 已写线索与拟议回应分开。完整指令定稿，待实施 |

三项沿 [B101](slices/B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison)、[AU11](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 核作者直接维护、统一交付、实际采用及后继创作。职责定稿不表示新接口已可调用。

<a id="authoring-vertical-review"></a>

### 四层设计与任务的纵向核对（2026-12-29）

沿[一次完整委托](../docs/design/notes/2026-12-29-authoring-interaction-review.md#case)查实际责任。[工具表](#seven-tool-delivery)和[三项修订](#three-revision-tools)合计 64 项主创职责。[原 63 项声明](../docs/design/notes/2026-12-29-current-capabilities-messages.md#catalog)与[自检声明](../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions)分别取证。拆分后按首次承接该工具的业务步骤去重，落在 35 个[候选步骤](NEXT.md)中。自检从起稿开始，18D 由 AU11 提供工具、B90 核排版。多项工具可共用一步，同一工具也可在其他步骤继续验证。另查 15、16 和后台整理。原任务保留实施与验收状态。

| 责任或跨层场景 | 原任务与核对重点 |
|---|---|
| [系统级指令](../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | [AU11-1](slices/AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) 负责共同身份 4 项、主创 6 项、后台整理 3 项的原文组合。[B71](slices/B71-provider-message-fidelity/wire.md#instruction-wire) 对照实际请求。后台只提交本页，见[七组及后台分工](#seven-tool-delivery) |
| [当前作品与创作方向](../docs/design/notes/2026-12-29-work-direction-context.md#template) | [G1](slices/VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 与 [VS-00F 正常接续](slices/VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation) 核旧线发现、试稿与改向。值得作者权衡的机会沿[创作问答](slices/AU11-creative-partner-conversational-voice/creative-questions.md#ask-author-review)接续 |
| [当前作者委托](../docs/design/notes/2026-12-29-author-request-messages.md#templates) | [AU11 跨组接续](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 联动[本次原话](slices/AU11-creative-partner-conversational-voice/read-session.md#read-session-source)、[答后续办](slices/AU11-creative-partner-conversational-voice/creative-questions.md#ask-author-review)与[中断恢复](slices/B95-long-history-bounded-supply.md#continuity-recovery)，核作者插话后仍应保留的要求 |
| [当前有效取舍](../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | G1 与[取舍查改](slices/AU11-creative-partner-conversational-voice/direction.md#decision-read-review)、[暂缓及改期](slices/AU11-creative-partner-conversational-voice/deferred-decisions.md#deferred-choice-review)核改口的实际范围、旧页失效后的重取和新会话复用 |
| [当前稿件及版本](../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | AU11 从[指定稿](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-read-review)、[选区修订](slices/AU11-creative-partner-conversational-voice/local-revision.md#revise-prose-review)到[正式处置](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review)，核底稿、参考稿、作者手改、正式现值及其变化 |
| [当前实际可用能力](../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | AU11 与 G1 核每次请求的声明、参数、选项、变化提示与反馈。结合[续读](slices/AU11-creative-partner-conversational-voice/read-passages.md#read-book-passages)、[确认](slices/AU11-creative-partner-conversational-voice/confirmation.md#delivery-confirmation-review)、[同版交付](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#handoff-integration)及 B71 核补读后开放、失效后退出和结果未知时回查 |
| [身份与版本核对](../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | [章位](slices/AU11-creative-partner-conversational-voice/read-location.md#reading-tools-delivery)、[指定版本](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#delivery-read-review)、[局改](slices/AU11-creative-partner-conversational-voice/local-revision.md#revise-prose-review)、[正式处置](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review)按用途复核同名异书、同稿多版和读过但无权改的情形 |
| [作者授权核对](../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | [普通问答](slices/AU11-creative-partner-conversational-voice/creative-questions.md#ask-author-review)、[正式确认](slices/AU11-creative-partner-conversational-voice/confirmation.md#delivery-confirmation-review)、[采用与舍弃](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review)、[取舍](slices/AU11-creative-partner-conversational-voice/direction.md#decision-read-review)、[暂缓](slices/AU11-creative-partner-conversational-voice/deferred-decisions.md#deferred-choice-review)、[原样登记](slices/AU11-creative-partner-conversational-voice/verbatim.md#verbatim-review)及[直接维护](slices/B101-author-direct-work-asset-editing/maintenance.md#formal-knowledge-maintenance)分别核实际来源、效果和范围 |
| [数据完整性保护](../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | [局改](slices/AU11-creative-partner-conversational-voice/local-revision.md#revise-prose-review)、[追加](slices/AU11-creative-partner-conversational-voice/append.md#append-prose-review)、[整写](slices/AU11-creative-partner-conversational-voice/rewrite.md#rewrite-prose-review)、[分段](slices/B90-application-formatting-capability.md#format-tool-delivery)、[照录](slices/AU11-creative-partner-conversational-voice/verbatim.md#verbatim-review)和[作者校稿](slices/B101-author-direct-work-asset-editing/proofreading.md#author-proofreading)核真实差异。[回改影响](slices/B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)与[后台恢复](slices/B105-authoring-hooks/CP4.md#hook-recovery)核独立依据及迟到结果 |
| [真实事务与回执](../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | [稿件处置](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review)与[取舍](slices/AU11-creative-partner-conversational-voice/direction.md#decision-read-review)核一取两舍与部分成功。[章纲与目录联合决定](slices/AU11-creative-partner-conversational-voice/outline-structure.md#outline-directory-handoff)核共同成败。[答复](slices/AU11-creative-partner-conversational-voice/creative-questions.md#ask-author-review)与[中断恢复](slices/B95-long-history-bounded-supply.md#continuity-recovery)核已办、拒绝、未知及重放 |
| [四项机制的共同验证](../docs/design/notes/2026-12-29-application-execution-mechanisms.md#checks) | [AU11 四层协作](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#four-layer-handoff) 沿真实委托验到重开后的下一稿。[B57](slices/B57-sec-injection-boundary.md) 核材料权限，[B71](slices/B71-provider-message-fidelity/wire.md#instruction-wire) 核实发，[B42](slices/B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核实际采用，[B82](slices/B82-b71-golden-slice-evidence.md#三种协议的实际验证) 核真实交换。保留[跨层未验证项](../docs/design/notes/2026-12-29-authoring-interaction-review.md#gaps) |
| 同版自检、恢复与重开 | [AU11-4 交付步骤](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#handoff-integration)与[任务去向](#chapter-handoff-routes)可分别查阅。[B56 交前自检](slices/B56-quality-maintenance-gates.md#pre-delivery-self-review) 核完整待交版、最后复核与到限后的交付和恢复。[B95 连续创作恢复](slices/B95-long-history-bounded-supply.md#continuity-recovery) 单列现阶段最小范围，独立规模优化仍按原条件。[B67](slices/B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 和 [B101](slices/B101-author-direct-work-asset-editing/maintenance.md#formal-knowledge-maintenance) 核改稿、资料及下次仍成立的依据 |

<a id="chapter-handoff-routes"></a>

### 五项创作与修订工具、自检及同版交付的任务去向（2026-12-30）

从[复核依据](../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-audit)到[共用实施步骤](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#handoff-integration)。[17 新稿首次交付前的整体自修](slices/AU11-creative-partner-conversational-voice/rewrite.md#new-prose-rewrite)的适用范围和工具级指令均已定稿，沿同一交付步骤接续。上表六个入口仍分别归 AU11-4，按 [NEXT](NEXT.md) 中的具体作者场景接续。按同一份章稿串起以下协作检查。原任务维护实施与验收事实。

| 需要验证什么 | 原任务与入口 | 当前排期方式 |
|---|---|---|
| 自检、准备、反馈、作者读回及再用原件 | [AU11-4](slices/AU11-creative-partner-conversational-voice/check-and-deliver.md#chapter-self-check-delivery) 主责。随 [B56](slices/B56-quality-maintenance-gates.md#review-return-choice) 核逐项依据、复用、两轮和停改 | AU11 带动 B56 对应范围。B56 其他自动化和 CP3 保持原条件 |
| 同一主创是否用了依据，后续是否接住最新方向 | [B42](slices/B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 和 [B92](slices/B92-creative-capability-effectiveness-audit/creative-value.md#authoring-value-cases) | B42 随 G1 和 AU11 的实际场景取证。B92 在条件区随场景复核 |
| 原生工具配对、交付来源与中断后回读 | [B71](slices/B71-provider-message-fidelity/wire.md#instruction-wire)、[B95 §6](slices/B95-long-history-bounded-supply.md#continuity-recovery) | B71 同场取证。B95 只提前处理已阻断创作的恢复范围 |
| 18D 只改换行、边界供给及真实采用 | [B90 §8](slices/B90-application-formatting-capability.md#format-tool-delivery) | B90 随 18D 联验，不替代 AU11-4 的交付与自检检查 |

<a id="authoring-queue-order"></a>

## 26. 创作交互的系统性梳理收尾与后续排期（2026-12-30）

**作者同意本轮系统性梳理收尾，并要求重新梳理队列、实际拆分大任务文档。** 系统角色、七组工具、五维上下文和四项执行机制的设计范围见[四层复核](../docs/design/notes/2026-12-29-authoring-interaction-review.md#result)。已确认的裁决继续有效。尚未接入或验证的范围在各任务继续，规划稿确认等现有差额随真实场景核实。收尾不代表任务已实现、P1 已签收或资源已获授权。

**为什么原来只有 31 项。** 重排前 [NEXT](NEXT.md) 的 31 行编号对应 31 份不同的候选任务文档。当前 G1 与候选 G2–G6 同属 VS-00G，另有随 G2、G3 推进的 B105。原 AU11 一行承接 32 项主创工具职责，还包括跨组交付和恢复。工具职责、任务文档、能单独核对的执行步骤是三种口径。一个步骤可以用几项工具，一种能力也可能穿过多个步骤。历史记录、辅助文档和主任务不重复算工作量。

**文档拆分。** 本轮将 AU11、VS-00G、B54、B105、B101、VS-00F、B67、B42、B71 和 B92 原文按执行、协同与阶段记录拆开。[各任务索引](slices/README.md)列出同名目录。总任务保留共同边界和整体状态，具体步骤的实施记录只在对应文档更新。旧小节可沿总任务入口定位。主任务和旧记录不重复排期。

**本轮排序的依据。** 沿[作者确认的百章复盘方向](slices/VS00D-G-GAP-RECONCILIATION.md#chapter100-observation)和[阶段依赖](#246-作者裁决定稿)，用现有真实入口先取得一份读得回、改得准、下一章还能接住的稿件。只以 [NEXT](NEXT.md) 维护当前选择和后续顺序。

- **保留 G1。** 百章故事局部能接，远期方向仍会逐渐丢失。先让同书新会话收到可靠的当前方向、适用规则与已有主线，再看实际成稿。用不立纲也能起笔、作者只试一稿和正式改向作对照。权限、实际请求、模型使用和本地协议证据由 B57、B71、B42、B82 随对应场景验，不要求四个整批先结案。
- **把连续创作中断的恢复前移。** 425 个运行片段中有 40 次容量拒绝。只提前 [B95 §6](slices/B95-long-history-bounded-supply.md#continuity-recovery) 的原件、授权、未完事项和同版恢复。纯成本与规模优化仍按原条件。自检、按指定版本修订、作者决定与重开先沿 [AU11 四层协作](slices/AU11-creative-partner-conversational-voice/authoring-cases.md#four-layer-handoff) 做同一条真实路径，不等待全工具迁完。
- **按来源排人物与事实。** G2 人物身份与 G3 经历支撑 B48 纠错，B67 验回改后的有效性。B105 的执行器按现有前置分批，不重开 CP0。时间先有可追溯依据，再验时点和知情。B101 直接维护与 G4–G6 的提案共验，B99 在双方身份和可靠来源成立后就能验证，保留其关系视图义务。
- **整书结果与后续规模分开。** 既有书稿可以提前核 AU08、P1 计量及 AU10 导出。VS-00F 的普通导航先随 G1，阶段复核另验。两至三章纯初稿可以先于自动正式写入，B89 的授权与撤销要求不因此放松。B50 有独立增益才扩展。B53、B103 的原规模、资源条件和 P3/P4 承诺保留。
- **复核范围。** 已核现行候选、协同任务及原条件区。旧 AU04/AU06、UA01、B39 等历史入口沿[全任务池分工](#19-全任务池的产品必要性与架构适配)追到现役责任，不因旧标题载有 doing 重开同一范围。独立条件未满足时仍在原任务保留，未改动历史验收结论。

<a id="identity-reference-audit"></a>

## 27. 对象身份、引用与原值判断核查（2026-12-31）

**结论。** 目前最容易丢掉作者所指的是「同一稿之下的哪次手改」。应用已经有作品、会话、交付原件、作者提交和版本记录。问题出在有的下游步骤只拿到文字、内容摘要或一份汇总结果，随后必须重新猜来路。建议优先接通现有引用。无需给每句话编号，也无需重建通用版本库。

本轮只核设计与实现。依据[愿景 §2.11](../docs/design/00-vision-and-engineering-roadmap.md#identity-and-references)、[执行机制的 28 类对象](../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects)和[事务与回执](../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations)。基线为 `e3677290` 加当前未提交的 G1 工作区，含 `prose_review.ex`。检索范围为设计目录 231 份 Markdown 和八个应用、工作台、桌面桥接的 284 份源码文件。按真实入口追查候选分支的生产者、消费者及写入后果，包含模式匹配、集合去重、摘要键、默认选择和引用丢失。文件数表示检索范围，不代表逐行证明。仅对现有开发库做只读汇总，未启动产品、重跑测试或新建验收。以下风险没有推定为作者已遭遇的事故。

### 27.1 最影响作者的三条路径

以下为实施前的核查。2026-12-31 后续实施、退役项及合批实窗结果见 [G1 手改版本与重试](slices/VS-00G-fact-inventory-run/G1.md#g1-submitted-version-acceptance)。三条问题的状态和复验边界各归原任务。

| 优先核的场景 | 已确认的机制与影响 | 责任及复验 |
|---|---|---|
| 旧卷稿只改第三项 | 可读到作者指定版，续改却未接入该版本。没有随消息附稿时会用汇总手改。运行中补充还可能被按首发号查找，正式决定另按整份修改反查。风险是带入未选版本的其他章节，或已明确的选择不能办理。 | [BUG-041 · 卷内分章](slices/AU11-creative-partner-conversational-voice/volume-outline.md#bug-041)。把本次实际发言和选版结果传到读、改、采用三个入口。先看未指定修改的条目是否保住。 |
| 同稿先后提交相同正文手改 | 原投递各自存在，版本索引按内容摘要只留首个来源。即使正文相同，后来修订据谁的哪次提交、当时可见或获准的是哪版仍需可查。 | [BUG-040 · 25B](slices/AU11-creative-partner-conversational-voice/find-manuscript.md#bug-040) 联动 [27A](slices/AU11-creative-partner-conversational-voice/author-decision.md#accept-delivery-review)。按原件和实际提交找稿，内容相同可共用呈现，不多算实质改动。 |
| 直接调整一条取舍，未确认后改回同文 | 编辑器已建立新草稿实例，发送端仍用上次文字认重试。主对话发送已用投递号，不能替这条独立入口作证。 | [BUG-042 · 直接调整取舍](slices/AU11-creative-partner-conversational-voice/direction.md#bug-042)。沿编辑实例、原动作和提交号处理，保留迟到回执与旧版保护。 |

**证据边界。** [整卷用例](../apps/novel_application/test/novel_application/authoring_agent_test.exs#L6348-L6393)已经区分同文的两次附稿并读取第二次，但后一次续改所用的两份正文相同，无法据此判断改的是哪版。现有开发库 517 条作者交互中，按当前提交字段只查到 1 次随稿提交编辑正文，未查到同稿同会话的重复手改样本。不能用没有样本排除源码中的合并，也不能声称实窗已重现。此前[G1 实窗](slices/VS-00G-fact-inventory-run/G1.md#g1-author-source)证明的是两次同文发言、指定交付稿、同版复核与重开后续写。

### 27.2 仍用整份值复核来路的地方

以下按原有责任处理。已有引用但又核全文，与根本未传来源的后果不同。退役旧比较之前须先证明新路径仍能拒绝错版、未供给和权限不足。

| 范围 | 当前做法 | 建议保留的依据与边界 |
|---|---|---|
| 当前主动供给的位置 | [选择消息](../apps/novel_common/lib/novel_common/request_ir/transcript.ex#L27-L35)用整条消息相等找位置，[材料资格](../apps/novel_common/lib/novel_common/request_ir/scope.ex#L217-L227)再次比较，[工作窗口](../apps/novel_common/lib/novel_common/request_ir/scope.ex#L307-L329)检查整条消息是否仍在。 | 会话消息已有[执行段与段内序号](../apps/novel_common/lib/novel_common/request_ir/message_coverage.ex#L71-L76)。可在窗口选取时确定本次实际保留的那一条及位置。须区分完整消息、仅保留的历史材料和被省略的状态，缺少会话坐标的独立操作沿本次实际选择处理。 |
| 后台读章和人物整理 | [后台整理](../apps/novel_application/lib/novel_application/review_analysis.ex#L95-L115)用模式匹配要求实发材料与准备材料整份相等，包含段落或整组取舍。再拿准备时的值解释结果。 | 从实际请求中取材料处理，核本次工作、原始来源、版本、页范围与提交记录的对应关系。保留[派发前](../apps/novel_application/lib/novel_application/work_review.ex#L53-L74)和[落盘前](../apps/novel_application/lib/novel_application/work_review.ex#L114-L125)的任务归属及来源有效性检查。 |
| 重提「稍后决定」 | [已读判断](../apps/novel_application/lib/novel_application/author_decision_read.ex#L357-L370)去掉来源字段后比较整条记录。[重新提问](../apps/novel_application/lib/novel_application/later_question.ex#L151-L165)、[方向展示去重](../apps/novel_application/lib/novel_application/work_direction_context.ex#L225-L236)都用它。 | 已有[事项与修订引用](../apps/novel_domain/lib/novel_domain/work_decision.ex#L210-L220)。核本次可用观察确实含该版完整事项。只见目录、片段或旧版不能当作已读。 |
| 已提交选区 | [附稿绑定](../apps/novel_application/lib/novel_application/draft_discussion.ex#L74-L94)先截取选段，再把原字一并带回比较。[所指来源](../apps/novel_application/lib/novel_application/manuscript_context.ex#L79-L95)、[选区改写](../apps/novel_application/lib/novel_application/prose_tool.ex#L35-L45)均再核文字，[窗口中的附稿](../apps/novel_application/lib/novel_application/manuscript_context.ex#L224-L239)还比较整份选区。 | 先解决原件和手改版的准确绑定。由同一版及边界取字，模型仍读选中文字。保留边界合法、选区外不变、局部阅读不得扩大权限。 |
| 明确要求原样登记 | [委托证明](../apps/novel_application/lib/novel_application/author_content_tool.ex#L216-L229)、[原件证明](../apps/novel_application/lib/novel_application/author_content_tool.ex#L361-L388)仍含原话摘要，[同句采用](../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1345-L1365)和[正式核验](../apps/novel_domain/lib/novel_domain/author_literal.ex#L185-L215)再验摘要及各字段原字。 | 已定方向见 [26 专项](slices/AU11-creative-partner-conversational-voice/verbatim.md#verbatim-review)。交稿与采用从同一绑定原件取字，分别核用途与授权。保留当前保护直至专项替代成立。 |
| 人物言行与概括 | [选段](../apps/novel_domain/lib/novel_domain/character_passage.ex#L42-L44)和[再查出处](../apps/novel_application/lib/novel_application/character_passage_tool.ex#L111-L140)在同版段号外核原句。[经历引用](../apps/novel_domain/lib/novel_domain/character_passage.ex#L224-L240)由章、段号、称呼与段文派生。[概括变化](../apps/novel_application/lib/novel_application/material_source.ex#L140-L160)比较事件文字。 | [G3](slices/VS-00G-fact-inventory-run/G3.md) 先区分发生的事、言行出处、归属裁决、概括修订。优先沿实际记录与纠正来路。跨版失去原段坐标时仍可用[唯一原段与语境](../apps/novel_domain/lib/novel_domain/character_passage.ex#L166-L215)重新定位，不据姓名合并人物。 |

### 27.3 不能只凭比较语句判错

| 需要区分的判断 | 核查结论 |
|---|---|
| 回执身份与冲突保护 | [取舍回执](../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L607-L621)先按操作键找旧记录，[效果检查](../apps/novel_domain/lib/novel_domain/work_decision.ex#L179-L193)再比文字、范围、目标等。[概况编辑](../frontend/src/hooks/useProfileEditor.ts#L26-L46)已按草稿实例分配提交号，[保存回执](../apps/novel_persistence/lib/novel_persistence/work_repo.ex#L67-L82)按会话和提交号查询后比[修改指纹](../apps/novel_domain/lib/novel_domain/work_profile_edit.ex#L19-L33)。这些比较在拦截旧号夹新值。要精简应先分开只读查收和新写入，并保留同一来源不同效果的冲突判定。不能单删保护。 |
| 独立交付与重复工作 | [提案复用](../apps/novel_application/lib/novel_application/agent_tools.ex#L1887-L1941)在同一实际委托和待审范围内，以选区稿的完整载荷、人物或设定稿的依据与载荷、[纯章设计效果](../apps/novel_domain/lib/novel_domain/outline_proposal.ex#L34-L50)判断可否复用。需要明确哪些调用只重复同一操作，哪些是作者要分别选择的方案。已有[纯章设计复用约定](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#L323)和[原调用补正](../apps/novel_application/lib/novel_application/prose_correction.ex#L82-L124)应保留。没有证据表明任意同文交付都被合并。 |
| 版本核验与前后值 | [正式目标](../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L203-L235)按作品、对象及材料版本定位。[人物和设定修订](../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L2357-L2403)又比较变动前字段或旧条文。可审查哪些重复校验能从同一版本派生。原文对照、未变字段保护、确有变化与否仍有独立用途。概况、人物的内容版本适合判断资料是否等效，不能代替修订事件。 |
| 排版与局改 | [排版采用](../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L118-L137)同时核底稿、重演预览、预览摘要。先确认预览及实际写入同源，再精简重复校验。[只变换行](../apps/novel_domain/lib/novel_domain/prose_document.ex#L140-L165)、[范围内替换](../apps/novel_domain/lib/novel_domain/prose_document.ex#L83-L97)是内容保护。[原话内选引文](../apps/novel_domain/lib/novel_domain/author_selection.ex#L61-L76)是在已经认准的发言中定位片段。 |
| 观察是否新增信息 | [相邻工具结果](../apps/novel_application/lib/novel_application/agent_tools.ex#L1497-L1540)在判断模型是否获得新信息，[协议参数](../apps/novel_common/lib/novel_common/request_ir/tool_calls.ex#L10-L27)在核原始参数和解析事实，[另行兑现](../apps/novel_domain/lib/novel_domain/fulfilled_proposal.ex#L32-L85)在核实际变化是否满足提议。它们不能用不同调用编号直接否定同效，也不能从同效推成同一次采用。 |

### 27.4 已有引用可以继续复用

- **01–06 作品、会话、作者与委托。** [作者来源](../apps/novel_application/lib/novel_application/author_input.ex#L129-L166)已按本次实际供给、作品、会话、投递和原执行段核实。[答复](../apps/novel_application/lib/novel_application/authoring_agent.ex#L1921-L1969)按当前问题、动作、目标、版本核定。[对话重试](../frontend/src/lib/socket.ts#L298-L330)先查收，再按原件重发。单次提交、已收、正式生效和当前仍有效须分别判断。
- **07–11 概况、卷章场与正文。** [规划归属](../apps/novel_domain/lib/novel_domain/outline.ex#L88-L136)、[结构回放](../apps/novel_domain/lib/novel_domain/structure_proposal.ex#L108-L132)和[正文底稿](../apps/novel_persistence/lib/novel_persistence/reading_projection_repo.ex#L600-L633)已有对象、实际位置或修订依据。检索用的正文摘要只说明文本，正式底稿还包含章、场、稿件与修订。[空章动作](../apps/novel_domain/lib/novel_domain/author_action_input.ex#L153-L180)比较的是身份和挂接版本，不能按标题删章。
- **12–19 人物、设定、事实与时间。** [首次指认](../apps/novel_domain/lib/novel_domain/work_decision_subject.ex#L9-L22)从实际输入及位置派生人物身份，[另创新人](../apps/novel_domain/lib/novel_domain/candidate_version.ex#L67-L93)沿创建意图。[称呼检索](../frontend/src/lib/people.ts#L17-L53)只帮助查找。[时间分析](../apps/novel_application/lib/novel_application/story_time_tool.ex#L185-L254)按实际观察和材料取证。独立关系、事件、伏笔与跨阶段纠正仍依各自设计和现有任务推进，本次不凭查询入口签收尚未落地的长期身份能力。
- **20–28 试稿、交付、证据与办理结果。** [工作设计](../apps/novel_application/lib/novel_application/chapter_work.ex#L116-L144)按实际观察绑定，[复核记录](../apps/novel_application/lib/novel_application/prose_review.ex#L164-L225)换版时重建本版判断，[实际供给](../apps/novel_application/lib/novel_application/prose_review.ex#L446-L463)核原调用和版本，[交付](../apps/novel_application/lib/novel_application/agent_tools.ex#L1670-L1724)消费待交原件。[完整章与正文相同](../apps/novel_application/lib/novel_application/prose_review.ex#L20-L35)时省去冗余副本，不是以全文相等认出同一次交付。分页核查询版本，选材核实际来源与覆盖，处置核事务回执。手改所指、实际读页及后台材料的差距见上。

**设计文字需要对齐的地方。** 当前对话按[工作台回执规则](../docs/design/07-workbench-ui-contract.md#L302-L307)和[实际供给](../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#L951)执行。[VS-04 断线重发](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#L187)仍写核完整载荷，[VS-00L 阶段 3](../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#L1057)记的是早期依内容返回回执的实现。[事务场景 08–10](../docs/design/notes/2026-12-29-transactions-and-receipts.md#L254-L256)要求防止冒用结果。后续整理时区分历史记录、对话收讫与直接维护的事务约束，避免把保护目标又写成运行时全文比较。旧版[一起比较提示](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#L352)即使匹配文字，也不能授予修订关系或采用权。

**推进建议，未改变队列。** 先在同一批核准 25B、03B、27A 共用的版本来路。两次提交可以共用同值内容，各自的来源和权限不能合并。作者已选定或效果唯一时不要求再选，只有多个合法选项会改变结果且无法确定时再问。直接调整取舍随原入口处理，26 沿专项。其他项按负责模块触达时核减重复比较，复用现有业务场景，不添全仓拦截器或按比较次数扩充回归。

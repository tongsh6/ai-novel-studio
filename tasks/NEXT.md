# NEXT

> 本文件只维护排期；执行状态与决策以原任务为准，规则见 [tasks/README](README.md)。每次完成或受阻后运行 `node scripts/next_task_check.mjs --open` 复核并补位；队列扩展依据见 [全量对账 §17](2026-10-27-design-to-execution-reconciliation.md#17-2026-10-30-元原则整改任务与排期梳理)。

## 当前任务

| 任务 | 说明 | 状态来源 |
|---|---|---|
| B87 | **R08 doing / NOT PASS（正式9/12）**。[R08退出清单与最新主线裁决](slices/B87-model-interaction-request-projection/R08.md)：B87唯一主线，关联机制/UI/测试验收同步重构或退役，无历史兼容，真实Tauri正式验收。A1–A6核定、A7 TOC/单窗口历史/候选已修；S4真实采纳61/61+22/22，语义残余保留。UI01/05实现live+版本/不可变提交、多问题显式选择；**B26当前三种回答/空白/16轮分页、B31任务选择+真实Rust Outbox steer重传、Q3D普通消息终态/失败/断连/owned后端换代/拒绝留存/相同文本新发均标准quality_accept原生PASS（3个verdict证据4/4、exit0）**，恢复active/nightly，删除三套重复browser/旧判据；Q3D旧来源缺失非失败及原restart准入失败证据保留，现精确准入与真实换代通过。前端635/635、runtime/channel59/59、保留verifier247/247、原生监督/代理33/33、B26 checker59/59、manifest/shell16/16。B26补强当前author_choice真实丢ACK/应用重开/原提交重传及跨run拒绝已标准原生PASS（verdict 4/4、exit0、11截图、专项53/53）；首次离屏断言失败保留，现实际滚动后AX唯一通过。UI09方案B第一实施窗已接通实际Interaction ID、正式结果、回执及历史/分页身份；后端4187/4187、前端最终639/639、typecheck/lint通过，静态17/21（既有Credo/module-size/task_done/gitleaks未解除）；改动producer后标准Q3D原生PASS（4帧/2回执/4历史对账真实row、verdict4/4）。UI09续窗短动作首次ACK及历史source真实row投影已修，动作Channel50/50、问题24/24（同work换session原问题不可提交）；AU02真实方向采纳首次ACK/广播/row/重开历史唯一标准原生PASS（证据4/4、3截图），首次同消息正文与卡片重复失败原样保留，producer职责修复后方向11/11。既有原生B26跨work/历史只读证据保留。UI09有限退役窗已删除旧cancel/同步gateway正式结果及广播后写库、限制现役receipt入口，旧缓存/历史receipt反例通过；前端639/639、保留verifier246/246、Channel专项71/71、最终后端4189/4189，AU02旧独立驱动核验退役而保留AU10共享步骤。不再扩大UI09或重复已过原生。C1待作者明确S2/S3/S6/S4语义欠项验收边界（A6原owner排序保留）；C2续窗来源校验职责收敛、夹具/证据与alias修复，专项132/132、静态17/21（Credo56/module-size37/task_done缺scope/manifest/6历史凭据仍阻塞；5条本地upstream祖先、1条未在upstream祖先，真实性未确认），禁止push；C3独立AGENTS提交a06bf51a及精确业务hunk提交87ca761e（作者输入真实work/session作用域；候选树独立编译、专项11/11、全后端3967/3967、I1/I2/I3确定性/arch/xref通过，HEAD tree与验证树一致）；C3 Provider/RequestIR/直接受理与来源证明、持久计量投影精确提交0711874f（37文件、候选独立编译、专项168/168、全后端4032/4032、前端615/615及typecheck/lint、I1/I2/I3确定性/arch/xref通过，HEAD tree同验收树）；C3持久来源/唯一动作授权/跨运行交接精确提交47f68fbb（6文件，候选编译/专项68/68/全后端4034/4034/I1/I2/I3确定性/arch/xref/format通过，HEAD tree同验收树；B01夹具依赖首次FAIL保留，真实源fixture修复后通过）；C3正式模型结果身份生产精确提交cb3d8d2e（12文件、候选编译/专项108/108/全后端4034/4034/前端615/615/typecheck/lint/I1/I2/I3确定性/arch/xref/format通过，HEAD tree同验收树；保持既有回执数量）；C3短动作原子事务精确提交cef6f376（27文件，采纳/方向/确认/取消/回执及旧同步出口退役；独立候选编译/format、专项140/140、迁移专项20/20、全后端4060/4060、I1/I2/I3确定性/arch/xref通过，HEAD tree同验收树；首夹具/格式/旧入口5项失败原件保留）；C3全量回执/历史恢复消费者精确提交2b9734f8（17文件，持久版本不按turn折叠、同ID原位/异ID独立、活动/历史/迟到恢复、旧无ID及旧通用动作退役；独立候选编译/专项56/56/全后端4060/4060/前端620/620/typecheck/lint/format/I1/I2/I3确定性/arch/xref通过，完整WIP前端639/639，HEAD tree同验收树）；C3 AC01候选授权/编辑保存UI消费精确提交e6dac827（15文件，实际候选引用/当前reoffer/编辑真实结果/替代披露；独立前端632/632/typecheck/lint/prettier通过，HEAD tree同验收树）；C3 D1–D3候选单元完整生产/持久采纳合同精确提交e2556861（25文件，整章单item/独立设定逐item/角色演化明确单事件子类型，统一物化与动作/卡/待采纳/实际写入；独立编译/专项233/233/全后端4069/4069/format/I1/I2/I3确定性/arch/xref通过，HEAD tree同验收树）；上述为历史提交记录；随后12提交至6b109dab已完成剩余代码整理并与本地upstream一致。当前作者批准方案B有限收口G1–G5全部实施并验证，24e12c56/dde66426/0ac3a724/14bcf424/c7670fba；最新受测c7670fba clean/领先5，mix check全后端4190/4190、前端639/639、verifier246/246、I1/I2/I3确定性及N-NARR/I-CACHE通过。目标15项Credo/5个超限解除；全局静态17/21，Credo41/module-size34，gitleaks 9条已处置（8误报/1既有风险，原始扫描仍非零、报告阻断0），正式scope/manifest缺证。最新作者严格裁决：[B87总计划](slices/B87-model-interaction-request-projection.md) 与R08 E1–E3/S/V1/V2/F清单；S2/S3/S6/S4及原A6五案定向实模/独立复核全部通过、剩余41 Credo/34超限和全门禁/同源完成绑定均在R08解决，不转B78/B27后结案、不调阈值、改历史或刷分。裁决提交eb5a7f50；E1 d128b094已完成（12文件，5专业Flow派发职责、6空事件入口退役、Alias收敛；Common/Application全量2197/2197后最终专项77/77、compile/format/xref通过；Credo41→22，module-size34不新增）。下一E2共同请求/产物/来源合同职责治理，随后按冻结清单E2/E3/S/V1/V2/F推进；未重跑整仓/原生/实模、未签门禁、不push。CP4未签，R18/R19待前置。 | [B87](slices/B87-model-interaction-request-projection.md) |

## 后续候选

| 任务 | 承接结果 / 依赖 | 状态来源 |
|---|---|---|
| B91 | **CP2 doing，CP1a/b/c 已验，跨轮预算原生 D5 已验**：§13.7–13.8 保留适用 durable 继续、真实逐轮统计与 UI/Why/Replay 消费迁移（含 WR01 正文预览重复拼接及终态残留的已观察缺口）、CP2/CP3 原生及实模完整验收；R17原范围已签，非直接依赖不反向阻塞R08。 | [B91](slices/B91-agent-turn-step-execution.md) |
| B90 | 应用侧排版能力的后续完善：CP0 复用 ADR-0029/B28 核工具易用性和交付链，完整排版产品验收独立承接；优先级低于 B91，不反向阻塞 B87。 | [B90](slices/B90-application-formatting-capability.md) |
| B71-CP4b | 承接 B82 的 G3/G5 补证与 Responses/Anthropic 实模证据（[B82](slices/B82-b71-golden-slice-evidence.md)）；B81 CP5 的 G6 证据已于 2026-11-11 复核（[B81 §12](slices/B81-session-canonical-authoring-history.md#12-2026-11-11-完成度复核)）；**实模窗口已由 Splash 解除（2026-11-13 全局授权，预注册 `scenario-preregistration-splash-20261113.json` 已冻结）**；B71 的 CP5 最终收口含契约/索引/台账回写。 | [B71](slices/B71-provider-message-fidelity.md) |
| B85 | 模型上下文窗口用户设置（UI 入口）：作者反馈「窗口不应写死、要开放给用户配置」；初始能力已落（`preferences.json` 的 `context_windows` + Tauri 启动注入 sidecar env，`044092df`），现设置 UI、局部验证与待验收范围见原任务；暂停其后续原生验收，优先 B87 主线，不由本排期代签完成。 | [B85](slices/B85-model-context-window-settings.md) |
| B88 | sidecar 端口可配置（产品功能）：默认 4658，支持冲突回退/显式配置；前端 API/WS/CSP 与 OriginPolicy 跟随；受益 B65 release Origin 采集与多实例调试，不是验收钩子。 | [B88](slices/B88-configurable-sidecar-port.md) |
| B82 | B71 G2/G3/G5 黄金切片证据补证 + Responses/Anthropic 实模（G6 移交 B81 CP5，不在本任务）；G2 done；**2026-11-13 作者选 A：Splash 补 G3/G5 Chat wire**；Responses/Anthropic 待官方凭证；**B87 R04 后执行**（请求体稳定后再测请求字节）。 | [B82](slices/B82-b71-golden-slice-evidence.md) |
| B78 | 存量大模块拆分（P1：WorkspaceChat / dialogue_planning_service / agent_run_server / turn_execution_service / adoption_repository）；治理机制与 ratchet 门禁已落地，本任务只做结构化拆分，**B87 R17 后**按「一次一个文件、独立 refactor commit」排期 | [B78](slices/B78-module-size-debt.md) |
| B79 | 存量书稿导入 + 导入后分析建档；**待作者确认启动**，且 **B87 R02/R05 后**（材料/来源结构化稳定）按 [B79](slices/B79-work-import-and-analysis.md) CP0 契约冻结 → CP1 确定性导入链推进；B80 前置梳理已完成（2026-11-08）。 | [B79](slices/B79-work-import-and-analysis.md) |

依赖排序：B87 按原任务 §4、§20.2、§34 与 §36 最新裁决及共享 README 推进；B91 不等待 R17 整体签收才开工，R17/R08 的实质缺证须闭合，不因重排自动 PASS；R18/R19 原前置不变。其余层次保持：B81、B71 机制、VS-00L/ADR-0035为基础；B42/B64在R05/R06后；B28根因在R06后；Q1C/B48/B27独立完整矩阵/B57/B38在R07/R08后（B27原A6五案及独立复核按最新裁决为R08必要前置）；B82/B71实模在R04/R17后；I10在R18/R19后。B85/B88/B72/AU08可按原条件并行，B78/B79在B87后；B83凭证阻塞，B50/B68不重开。

## 阻塞

- **B89（deferred）**：原 R09–R16 独立承接，不阻塞 B87；作者重新排期后恢复，见 [B89](slices/B89-author-controlled-execution.md)。

- **B84（deferred，2026-11-14 作者决定退出当前任务队列）**：scope 74/74；REV-01 待独立复核，REV-02 未闭环；A2/R01、b71-pending、driver/G2、dogfood、lefthook 等债务保留。恢复：作者重新排期或 B87 对应批次后；退出队列不等于销账。见 [B84](slices/B84-web-slow-tests-and-arch-debt.md)。

- **B83 vendor `stream_options.include_usage` 矩阵（2026-11-13 作者选 A）**：Splash 作为本地 vendor 补测 include_usage；OpenAI/Anthropic 官方凭证仍缺，未测项登记为未验证；矩阵结论不得用于伪造能力声明。见 [B83](slices/B83-vendor-stream-options-matrix.md)。
- **B72 作者行为语料扩增（2026-11-13 作者选 D）**：放弃离线规则扩增（mutation known-gap 只读保留，不再阻塞），转真实 LLM 语料扩增；Splash 全局授权用于 CP1 ≤60 校准，待冻结预注册后执行；生成≠冻结≠PASS。见 [B72](slices/B72-author-behavior-offline-corpus-expansion.md)。
- **UA01 B13 完整失败矩阵**：独立 run_failed 触发与三源 join 已原生 8/8 done；独立 DecisionTrace、真实供应商、取消/恢复/跨作品及 AU04 漂移仍未闭环；见 [UA01](slices/UA01-provider-execution-stream-unification.md#可独立推进-受控最终-run_failed-触发2026-10-31)。
- **AU08 原生故障恢复（2026-11-13 作者选 A；B87 R03/R04 后更稳）**：新 scoped 预注册只重放 parent_ref 修复后的单链（1 批/0 重试），预注册 `artifacts/model-contracts/au08-channel-fault/preregistration-scoped-single-chain-20261113.json` 已冻结，待真实 Tauri 页面执行；不整批刷分。见 [AU08](slices/AU08-file-level-closure.md)。
- **Q1C 原生补验（2026-11-13 作者选 A；B87 R07/R08 后）**：新诊断预注册已冻结（1 诊断批 + 1 scoped replay，0 重试），先查 owned_native_window_process_exited 根因，再只重放失败类型单链；不整批刷分。见 [Q1C](slices/Q1C-adopted-content-revision.md)。
- **SU04 外部后续**：CP1 与真实 release app 四场景已 done；签名/公证（需 Apple 证书）、Intel/Windows/Linux CI 真实跑通、失败分类外部 AX 渠道改进为条件后续；见 [SU04](slices/SU04-desktop-sidecar-packaging.md#cp1-缺陷修复与四场景复验2026-10-31收口)。
- **UA01 T3′（2026-11-13 作者选 A）**：维持完整计划契约；把 slice_verify 修订 fixture 修正为「已完成前缀 + 尾部」后接入 `validate_completed_prefix/2`；不改 schema、不恢复 revised_tail。见 [UA01](slices/UA01-agentic-loop-prompt-hardening.md)。
- **B27 CP4 语义（2026-11-13 作者选 A；2026-11-29 现役重锚）**：原五个 known-gap（M01r2/M02/M08r2/M16r1/M18r1）+ 第二方复核义务未闭合；旧 `b27-natural-author-intent` 草案已退役，不复活旧driver/freeze。原预注册及34/40 measured FAIL保留；最新作者裁决五案定向实模及独立复核全部通过后才关闭R08，在R08内执行；独立完整矩阵仍按原任务后续推进；不全量刷分、不改历史阈值/分母。见 [B27](slices/B27-systematic-prompt-and-intent-integration.md)及 [R08](slices/B87-model-interaction-request-projection/R08.md)。
- **B72 CP1 模型窗口**：离线生成器已入候选，真实模型资源窗口与生成预算未授权；见 [B72](slices/B72-author-behavior-offline-corpus-expansion.md#阻塞记录2026-10-31-cp1)。
- **VS00F-TRACE CP1（2026-11-13 作者选 A）**：新增最小持久 StateTrace 实体；先冻结 schema/迁移设计并获授权，再实施；字段含 before/after、source refs、mutation receipt、idempotency key。见 [VS00F](slices/VS-00F-five-ledgers-three-state.md)。
- **B57 CP1 B/C/D（2026-11-13 作者选 A；B87 R02/R07 后）**：授权受控 fixture/seed（隔离 DB），补内容夹带/观察夹带/伪完成三场景；A/E/F 已 PASS。见 [B57](slices/B57-sec-injection-boundary.md)。
- **P1-AUDIT-BC 页面**：两次 stale projection banner 断言失败，依赖 AU08 投影新鲜度缺口或断言重锚；见 [P1](slices/P1-word-count-audit.md#checkpoint-b-c未做slice-内后续非范围外)。
- **B01 后续（2026-11-13 作者选 A；B87 R02 后）**：新增 nullable `origin_turn_ref`、`origin_frame_ref` 改 nullable；SQLite 表重建 migration，旧合成值按 legacy 读取、不回填；待实施。见 [B01](2026-10-27-design-to-execution-reconciliation.md)。
- **B43 后续（作者选 A，B87 R08/S3 承接）**：显式 missing_policy 第13门（ADR-0005 v2）、六 Flow/TES 及确认 re-gate 真实缺失同源执行已实施，证据见 B87 §104；剩余真实 open_behavior/slot、Why/Replay 与完整 CP2/CP3/CP4 外部验收。见 [B43](slices/B43-gate-order-residual.md)。
- **B67 后续**：维护 StateTrace 依赖 VS00F-TRACE 先冻结；见 [B67](slices/B67-revision-aware-ledger-maintenance.md)。
- **B65 后续（2026-11-13 检查；B88 后）**：release app 可冷启动（端口 4658 listen），但无 sudo 无法 tcpdump、sidecar 端口硬编码无法代理拦截；release Origin 外部采集仍缺手段，CP3 保持 blocked。见 [B65](slices/B65-local-http-websocket-origin-boundary.md)。
- **B64 实模（2026-11-13 作者选 B；B87 R05/R06 后）**：用 Splash 按新预注册重跑一次 B64 CP3 真实模型消费；失败只读保留，仍失败则转 B39/B27 判断协议处理。见 [B64](slices/B64-coordinate-aware-memory-consumption.md)。
- **B39 重锚**：目标实现由 B71 CP3/CP4 承接；原 setup 第02章候选区 AX 同因失败记录只读保留，不再单独驱动实现；见 [B39](slices/B39-evidence-seeking-authoring.md)。
- **AU10-FAILED**：缺真实页面确定性失败触发（产品外 fixture/原生目录替身可先构造，真实页面证据仍需窗口）；见 [AU10](slices/AU10-workbench-recovery-taskstate.md#failed-cp0-盘点2026-10-31)。
- **B71 实模（2026-11-13 作者选 A；B87 R04/R17 后复验）**：Splash 全局授权，预注册 `artifacts/model-contracts/b71-cp1/scenario-preregistration-splash-20261113.json` 已冻结；下一步跑 CP4b-2/G6。R2 预览确定性证据、Responses/Anthropic 凭证边界与 I10 不代签见 [B71](slices/B71-provider-message-fidelity.md)。
- **B48 CP3（2026-11-13 作者选 A；B87 R07/R08 后）**：先实现 native_b48_drive/evidence 并注册 allowlist，再用 Splash 按新预注册跑四场景；预注册 `artifacts/b48-cp3/preregistration-splash-20261113.json` 已冻结。见 [B48](slices/B48-character-revision-noop-and-ambiguity.md)。
- **B28 stage 重复章根因（2026-11-13）**：stage work 在仓库 `data/*.sqlite3` 未检出（可能已删除），数据修复关闭；作者要求“为什么写了重复的章”在 B87 R06 后调查。见 [B28](slices/B28-whole-chapter-revision.md)。
- **B42 AU-15（2026-11-13 作者选 A；B87 R05 后）**：用 Splash 补 AU-15 预注册/driver，先跑 A0/A1/A2（每场景至少 2 次独立重复）；预注册 `artifacts/model-contracts/b42-au15/preregistration-splash-20261113.json` 已冻结。见 [B42](slices/B42-model-behavior-evidence-tier.md)。
- **B38 世界规则保存意图（2026-11-13；B87 请求材料与工具协议稳定后）**：允许用 Splash/真实页面主动复现一次；缺陷观察放到请求体重构后，不据此关闭；保持 deferred。见 [B38](slices/B38-world-rule-save-intent.md)。
- **延期/条件**：多 Agent/24x7 [B50](slices/B50-multi-agent-current-boundary.md#61-延期实施与重新开放)；I10 盲评 [安排](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排)（B87 R18/R19 后）；B68 Experience [B68](slices/B68-experience-rule-governance.md)（2026-11-13 确认保持 deferred）。


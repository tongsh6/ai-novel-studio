# NEXT

> 本文件只维护排期；执行状态与决策以原任务为准，规则见 [tasks/README](README.md)。每次完成或受阻后直接核对原任务、当前队列与依赖并补位；队列扩展依据见 [全量对账 §17](2026-10-27-design-to-execution-reconciliation.md#17-2026-10-30-元原则整改任务与排期梳理)。
## 当前任务

| 任务 | 说明 | 状态来源 |
|---|---|---|
| 架构收敛后实窗/实模重锚 | **2026-11-29 ~ 2026-12-07 已完成从 63.4 万行到 6.0 万行（-90.5%）的序幕 + 5 轮代码必要性收敛**（全程前因后果、节点实测与退役清单见 [ADR-0037](../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 与 [project-ledger.md](../docs/project-ledger.md)）：退役静态契约快照/codegen、外层验收与递归测试、未证重型业务与审计子系统及 Gen1/Gen2 叠层，收敛为统一单主 Agent 原生循环（`AuthoringAgent` + `AgentTools` + `SessionHistory` + `AdoptionService`）与精简前端工作台。当前机制层验证全绿（后端 8 app 409/409、前端 11 files 80/80、`tsc`/`eslint`/`vite build`/`arch_check`/`xref` 零告警零循环），历史 `artifacts/` 证据原样保留；**原 B87/R19 等历史验收项在收敛后架构上均未签 PASS，需按收敛后的真实 Tauri 桌面窗口与实模重新定锚验证**。 | [ADR-0037](../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) / [00f](../docs/design/00f-capability-atlas.md) |
| B87 R19 | doing / NOT PASS。历史 A/B 已退出；方案 C、C9、ref 核心能力限域结案。作者裁决反馈 CP4 444/444、CP5 4轮15请求、同会话旧观察退出与正确新事实已证，首次语义/真实编辑后采纳与舍弃后模型供给仍PARTIAL。0a37d29f/d4dc497b 前端93/93、typecheck/lint/build通过，整理终态组件及重复 no_change DB已证，真实 Tauri 终态/重复操作和设置弹窗生命周期仍缺证；现役门禁文档已收敛。作者已批准原 T7/T8 特定 EXITED 实体续行退出强制关闭条件，历史原件/失败及合法恢复判据保留。剩余真实编辑/舍弃后供给、整理终态/重复点击、设置弹窗合并最后一轮原生验收；原生编辑工具限制仍在。唯一拟用 tmp/r19-final-native-closure-20261208.db 已预检，具体建库待授权；旧库已回收，不扩大B91。 | [B87 / R19](slices/B87-model-interaction-request-projection/R19.md) |
| B91 §13.10 | 保留既证 S0–S4 真实事务/阅读/采纳舍弃、等待恢复/停止补充等证据。作者批准交互与运行生命周期分责：候选独立真实交付、必要等待条件、裁决后继续/直接完成、多个问题与资源终态另行核定，非 B87 全部前置。离开期间完成、完整分页顺序、连接故障等原生补证仍待核。 | [B91](slices/B91-agent-turn-step-execution.md#1310-前后端业务事实交付与消费收敛) |

## 后续候选

| 任务 | 承接结果 / 依赖 | 状态来源 |
|---|---|---|
| B90 | 应用侧排版能力的后续完善：CP0 复用 ADR-0029/B28 核工具易用性和交付链，完整排版产品验收独立承接；优先级低于 B91，不反向阻塞 B87。 | [B90](slices/B90-application-formatting-capability.md) |
| B92 | 创作能力有效性审计：先 CP0 复用 08 的 E01–E37、现有差距与证据，核生产/作者入口/模型消费/维护及创作价值；按作者独立排期，不阻塞 B87，不在登记时启动。 | [B92](slices/B92-creative-capability-effectiveness-audit.md) |
| B93 | 章节结构与非线性创作位置感知：CP0 核连续章号、稳定 ref、实际实现进度、同源目标位置、作者/模型消费及既有 B30/B64/B67 边界；按作者独立排期，不阻塞 B87，登记不等于开工。 | [B93](slices/B93-nonlinear-authoring-coordinate.md) |
| B95 | 长历史合法退出与有界工作上下文：独立承接 B94 未闭合的旧作者原话合法替代、100/500有界终验及真实回查消费；CP0 先核现有权威事实与最小设计，原冻结证据/保护不降级。依 B94 基础，建议主线 B87/R19 后独立排期；不反向阻塞 B94/R19，登记不启动。 | [B95](slices/B95-long-history-bounded-supply.md) |
| B71-CP4b | 承接 B82 的 G3/G5 补证与 Responses/Anthropic 实模证据（[B82](slices/B82-b71-golden-slice-evidence.md)）；B81 CP5 的 G6 证据已于 2026-11-11 复核（[B81 §12](slices/B81-session-canonical-authoring-history.md#12-2026-11-11-完成度复核)）；**实模窗口已由 Splash 解除（2026-11-13 全局授权，预注册 `scenario-preregistration-splash-20261113.json` 已冻结）**；B71 的 CP5 最终收口含契约/索引/台账回写。 | [B71](slices/B71-provider-message-fidelity.md) |
| B85 | 模型上下文窗口用户设置（UI 入口）：作者反馈「窗口不应写死、要开放给用户配置」；初始能力已落（`preferences.json` 的 `context_windows` + Tauri 启动注入 sidecar env，`044092df`），现设置 UI、局部验证与待验收范围见原任务；暂停其后续原生验收，优先 B87 主线，不由本排期代签完成。 | [B85](slices/B85-model-context-window-settings.md) |
| B88 | sidecar 端口可配置（产品功能）：默认 4658，支持冲突回退/显式配置；前端 API/WS/CSP 与 OriginPolicy 跟随；受益 B65 release Origin 采集与多实例调试，不是验收钩子。 | [B88](slices/B88-configurable-sidecar-port.md) |
| B82 | B71 G2/G3/G5 黄金切片证据补证 + Responses/Anthropic 实模（G6 移交 B81 CP5，不在本任务）；G2 done；**2026-11-13 作者选 A：Splash 补 G3/G5 Chat wire**；Responses/Anthropic 待官方凭证；**B87 R04 后执行**（请求体稳定后再测请求字节）。 | [B82](slices/B82-b71-golden-slice-evidence.md) |
| B78 | 存量模块职责债务复核：旧 `dialogue_planning_service` / `agent_run_server` / `turn_execution_service` 已随 ADR-0037 退役，不恢复；前端组件职责解耦与样式去寄生转由 [B96](slices/B96-frontend-design-system-and-componentization.md) 唯一承接；其余后端现役模块（如 AdoptionRepository 等）按实际消费者核必要性，**B87 主线收尾后**独立核定是否仍需推进。 | [B78](slices/B78-module-size-debt.md) |
| B79 | 存量书稿导入 + 导入后分析建档；**待作者确认启动**，且 **B87 R02/R05 后**（材料/来源结构化稳定）按 [B79](slices/B79-work-import-and-analysis.md) CP0 契约冻结 → CP1 确定性导入链推进；B80 前置梳理已完成（2026-11-08）。 | [B79](slices/B79-work-import-and-analysis.md) |

**收敛后推进原则（作者同意 2026-12-07）**：先闭合 R19/B91 当前产品目标，再核存量任务的真实必要性；原任务的历史证据与尚有效的产品判据保留，已被 ADR-0037 取代的实现名、旧驱动/门禁不能再作为新增实现义务。完成当前闭环后优先使用真实桌面产品连续创作 10–20 章，结合情节、人物、作者文风与采纳修订体验确定 B95/B90/B92/B93 等独立任务的实际优先级，逐步推进既有 P1 10 万字目标（[产出阶段目标](../docs/product/novel-output-milestones.md)）。不新增独立验收框架、按测试数或字数代签，不改变原任务状态或授权边界。

依赖排序：B87 按原任务 §4、§20.2、§34 与 §36 最新裁决及共享 README 推进；B91 不等待 R17 整体签收才开工，R17/R08 的实质缺证须闭合；R18 原前置不变，B94 最新范围已结案，R19 继续核其 G6 对应证据及当前整体门禁；当前后端427/427，历史版本配对 A/B 已由作者裁决退出。B95 承接长历史有界性、独立排期，不反向阻塞 B94/R19。其余层次保持：B81、B71 机制、VS-00L/ADR-0035为基础；B42/B64在R05/R06后；B28根因在R06后；Q1C/B48/B27独立完整矩阵/B57/B38在R07/R08后（B27原A6五案及独立复核按最新裁决为R08必要前置）；B82/B71实模在R04/R17后；I10在R18/R19后。B85/B88/B72/AU08可按原条件并行，B78/B79在B87后；B83凭证阻塞，B50/B68不重开。

## 阻塞

- **R19 独立资源/证据缺口**：B94 与 B96 任务前置已解除，当前后端427/427；合成库已回收，原生可写验收须再获一次性明确授权。原故障 EXITED 会话续行须有合法作者操作边界；C9/ref/stale、整理终态/重复整理及其余未通过证据仍由 [R19](slices/B87-model-interaction-request-projection/R19.md) 核定，不擅自恢复已退役机制或提前签 B87。历史 A/B 前态与隔离执行不再是阻塞，也不另设后续任务。

- **B89（deferred）**：原 R09–R16 独立承接，不阻塞 B87；作者重新排期后恢复，见 [B89](slices/B89-author-controlled-execution.md)。

- **B84 其余债务与平台补证（deferred）**：本轮紧急治理已交付；原独立债务、Mac release 隔离运行证明、Windows/Linux 实机及远端 CI 授权通道仍未验收，详见 B84，不阻塞当前主线。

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

# Scripts Index

- `release_app_lifecycle_check.sh`：SU04/B85 正式 release 启动、正常退出与 owned 清理的生命周期入口。

- `native_b85_context_window_drive.mjs`：真实窗口设置外部驱动，消费 release owner 身份。
- `native_provider_stream_proxy.mjs`：C8 外部 Provider HTTP/SSE 原字节透传及明确场景绑定暂停。

本目录是项目内可复跑工程脚本入口。脚本应只服务构建、验收、扫描、开发启动、seed 或调试，不作为设计真源；设计和任务仍登记到 `docs/design/` 与 `tasks/`。

## 子目录

| 路径 | 角色 |
|---|---|
| `lib/` | 被多个脚本复用的 helper（shell + driver 模块）；原生 UI 驱动见 [`lib/native_ui/`](lib/native_ui/README.md)。 |
| `scenario_invariants/` | I1/I2/I3、N-NARR 与 I-CACHE 前缀共享度量 driver。 |
| `model_contracts/` | [模型契约索引](model_contracts/README.md)：计划/判断 MBC、VS-00I 真实单调用缓存与独立控制样本与原生 HTTP/SSE 证据，支持 Gateway 注册的真实 Provider；exit 65=凭据/环境阻塞。 |

## 顶层脚本

| 文件 | 角色 |
|---|---|
| `adr_trace.exs` | **ADR 追溯硬门禁（B13a）**：校验每个 Accepted ADR 的 `## enforced_by` 实装证据清单存在且引用路径有效；缺失/空清单/坏引用 exit 1。Proposed/Superseded/Deferred 不参与门禁。CI `backend` job 已强制运行。 |
| `ai_static_scan.sh` | AI 静态扫描统一入口。B84：解析参数后、资源初始化前经 `novel_node_test_scope_ensure` 申请一次 owned run（嵌套入口继承父 scope）；原始 argv/退出码透传，`--help`/非法参数不构造 run。 |
| `ai_static_scan_report.mjs` | 静态扫描报告生成器。 |
| `arch_check.exs` | Umbrella 架构边界检查。 |
| `before-tauri-dev.sh` | Tauri `beforeDevCommand` 启动 Vite 的入口。 |
| `build_sidecar.sh` | Tauri sidecar 构建辅助。 |
| `check_design_trace.sh` | 前端组件设计追溯检查。 |
| `check_single_call_protocol.exs` | **单调用协议源码守卫（B26 CP2，L2 静态门禁）**：扫 `apps/*/lib/**/*.ex`，禁止旧两段式判断/计划协议构造（`request_narrative(`、`narrative_fn`、`draft_reasoning_prompt(`、`revision_reasoning_prompt(`、`tool_choice: "none"`）。行为级守卫见 `scripts/model_contracts/single_call_compliance.exs`。2026-11-04 从 application 测试迁出（原测试每次 `mix test` 全量扫描约 2.45s），CI `backend` job 强制运行。 |
| `check_log_noise.sh` | **业务日志噪声静态门禁（B13b BB-10 / ADR-0018 §6）**：扫生产 lib 的 `Logger.warning`，只允许既有 17 处 provider 适配器 unknown-error 分支（allowlist 显式登记）；新增 warning exit 1。CI `backend` job 强制运行；运行时 per-base-turn 行数/error 级断言由 Tauri verifier `log_noise` 通用断言承担。 |
| `chapter_identity_audit.exs` | **B25 CP0 章节身份历史数据审计（只读）**：扫 chapters 的重复 `(work_id,title)` / 重复 `(work_id,seq)` / 空 title，输出 `artifacts/chapter-identity/audit.{md,json}`；不修复、不静默合并，修复动作由 B25 CP3 显式执行。 |
| `chapter_identity_repair.exs` | **B25 CP3 章节身份历史数据显式修复**：默认只读报告重复 `(work_id,title)` / `(work_id,seq)` / 空 title；`--fix-dup-seq` 显式重排重复 seq（每 work 1..n、保持相对顺序、事务、永不合并/删除/改 title）。修复后再执行唯一索引迁移；回滚 `mix ecto.rollback`。 |
| `dev.sh` | 本地开发启动入口。 |
| `lib/test_env.mjs` | 工程长跑由同一已批准 run owner 持有完整批次与子进程；使用前台命令或执行工具自身的受监督 Job，不另起 detached 进程。进度读当前日志/状态证据，停止由所属执行入口处理。 |
| `probe_run.sh` | 模型契约探针统一入口（端口/构建隔离、原始日志 tee、并发预警——历史事故的机械化）；B84 起经统一 run scope 运行，作者模型服务仅借用、原始日志保留在 `artifacts/model-contracts/logs/`。 |
| `frontend_audit.sh` | 前端依赖、Tauri 配置和桌面约束审计。 |
| `grep_turn.sh` | 按 turn 检索日志/证据辅助。 |
| `grep_workspace.sh` | 按 workspace 检索日志/证据辅助。 |
| `lint_enum_literals.exs` | 枚举字面量 lint 辅助。 |
| `macos_cgevent_local_secret_file_driver.swift` | macOS 本地 secret 文件 UI 驱动辅助。 |
| ~~`b27_case_freeze.exs`~~ | **已退役（2026-11-06 作者裁决）**：B27 CP0 案例冻结器在 R1 后不可运行（`SystemIdentity.inject/1` 已删除、请求形态改为 canonical IR）；历史快照（`quality/acceptance/fixtures/b27-semantic-cases/`）只读保留，不再提供 `--check` 可复跑性；需要规则臂对照时按 R1 形态作为独立任务重建。 |
| `next_task_check.mjs` | 检查 NEXT 三段简表、唯一状态来源、当前/候选可推进、锚点与说明篇幅；候选无数量上限，阻塞/延期另列引用；拒绝借子标题状态及旅程双写。`--open` 只读列出原任务/小节开放项、是否排期及未识别历史状态，不生成第二份台账。 |
| `quality_accept.sh` | quality acceptance 统一入口。 |
| `quality_manifest_check.sh` | 使用标准 YAML 解析与现役 manifest 语义校验；直接核真实仓库，统一 scope 自回收且不建库。 |
| `author_behavior_live_case.mjs` / `lib/quality/author_behavior_live_cases.mjs` | B71 实模作者行为输入选择器与 CLI：只从 B70 冻结 cases 取 `expression` 原文（`expression_frozen=true`；`generated_frozen` 必须带 generator/generated_at），按已批准 pilot 组/目标族/状态/split 选 case，persona 仅记录表达风格（不评分）；`--case/--field state_env` 供批次入口读取；拒绝现场造输入/未批准 case，explore split 默认拒绝。 |
| `native_b71_behavior_drive.mjs` | B71 作者行为现役原生驱动：只消费已登记 Splash 预注册的完整 `config.steps`；入口同时提供 `B71_PROVIDER=splash`、`B71_SLICE=b71-first-consumer`、`B71_BEHAVIOR_CASE`、`B71_LIVE_PREREGISTRATION` 和对应 `B71_BEHAVIOR_ARTIFACT_DIR`，运行 `bash scripts/native_b71_batch.sh <tag>`。真实输入、ACK/终态、canon、独立语义审读由现役 owner 负责；原话与 expected 来自冻结 corpus，中途等作者即停止后继，不补答、不重发、不控制外部模型服务；结果仅写 summary。旧 Strata holdout 专属生成器及裸入口已退役，历史原件保留。 |
| `native_b71_confirmation_drive.mjs` / `lib/native_ui/authoring_confirmation_evidence.mjs` | B71 §16.14 非采纳工具确认/拒绝原生场景：真实作者高风险请求 → needs_confirmation（awaiting_author behavior + confirm_before_execute/reject_or_cancel_confirmation）→ 按用户可见语义与所属消息块定位「确认执行」/「拒绝」→ 确认子执行/拒绝零 Provider → Why 前后 Provider delta → 重复点击幂等 → 重启恢复不可再触发；C1–C11 判据（source 持久、受理身份、run 绑定、行为唯一消费、重复幂等、拒绝零副作用、确认子执行真实、作者字节、Why/replay、恢复、cleanup）。批次入口 `B71_SLICE=b71-first-consumer B71_PROVIDER=slice_verify B71_CONFIRMATION_ACTION=confirm|reject bash scripts/native_b71_batch.sh <tag>`，seed=`seed_p1_chapter_draft_generation.exs`，输出 `b71-authoring-confirmation-tauri-native-<tag>`；不手造 needs_confirmation 帧、不改产品代码。 |
| `seed_vs00g_trigger_c.exs` / `native_vs00g_trigger_c_{drive,evidence}.mjs` | VS00G 触发 C：两作品 R5 提议、未关闭/关闭后去重、原生恢复、活跃 finding 重绑与显式盘点；直接由现役 runner 管理真实 driver，600 秒冻结批次总预算沿现有 test_env owner 执行。 |
| `seed_b27_cp4_targeted.exs` | B87 R08/V2：原五案现役原生验收隔离种子，`B27_TARGET_CASE` 选择冻结案例，实际读口核对章节/候选/版本与来源；仅夹具前态，不运行模型、不复活旧 runner。 |
| `native_b27_cp4_targeted_batch.mjs` | B87 R08/V2：`--plan` 只读核定原五案与原预注册；`--run` 须最终源码 clean，独占原批次目录，按原 Splash 模型、一次批次/零同因重试串行调用现役 B71 原生入口。保留每案与未执行分母、原始证据和清理结果；不自动签语义。 |
| `seed_author_behavior_states.exs` | B70/B71 author-behavior 状态夹具 seed（S1 部分多章/S2 空骨架/S3 待采纳候选），隔离测试库使用。 |
| `seed_au03_context_status.exs` / `seed_au03_long_session_compression.exs` | AU-03 原生场景夹具 seed。 |
| `verify_b65_origin_boundary.sh` / `b65_origin_probe_server.exs` | B65 隔离来源探针：test env 独立端口启动真实 Phoenix Endpoint，外部 curl 构造允许/拒绝 Origin 的 HTTP 与 WebSocket 握手；输出 WS 101/403、HTTP CORS 头证据。 |
| `seed_au11_quality_diagnosis_message_envelope.exs` / `seed_au14_fact_inventory.exs` | AU11 / R17 现役原生验收 seed。 |
| `seed_e2e_01_readonly_tool_trace.exs` | E2E-01 只读工具 trace 原生验收 seed。 |
| `seed_p1_chapter_draft_generation.exs` / `seed_p1_prose_revision_candidate.exs` | P1 章节正文草稿生成与修订候选原生验收 seed。 |
| `seed_r17_auxiliary_summary.exs` / `seed_b29_character_role_revision.exs` / `seed_b30_chapter_structure.exs` / `seed_b33_authoring_intent.exs` / `seed_b71_authoring_pending.exs` / `seed_au09_character_evolution.exs` / `seed_ca04_carry_gaps.exs` / `seed_judgment_explore_chapter_full_read.exs` / `seed_wr01_chapter_mission.exs` | 各原生桌面验收场景专属隔离测试库 seed。 |
| `seed_request_cost_work.exs` | B87 R01 完整副本的声明准备：通过现役 WorkService/WorkSessionService 为目标作品改可见名并建立新会话；独立 setup 对账由成本采集入口完成，不裁剪源数据。 |
| `slice_verify_server.exs` | 原生桌面验收后端服务辅助入口；R01 可在同一进程写白名单 runtime facts（`SLICE_VERIFY_RUNTIME_FACTS_PATH`，不改产品/provider 行为）。 |
| `request_cost_runtime_facts.exs` | B87 R01 白名单 runtime facts 观察模块：只读 Gateway 现有 `provider_metadata/0` 与 `provider_options/0` 及 Application 配置，输出实际 provider/model、脱敏 endpoint、ContextPressure.window、自动维护/摘要策略、pid/mix env；thinking/effort/max_tokens/timeout 在配置层标记为未观察（`settings_observed=false`），请求层事实由 `llm-calls` 的 `request.body` 单独记录，不冒充 raw HTTP/SSE 或模型内部思考；不读密钥、不 dump 全 env。 |
| `tauri_slice_verify.sh` | **唯一桌面原生场景验收入口**：构建并启动真实 Tauri macOS 应用，统一使用外部系统级 UI 驱动（AX / CGEvent）操作真实窗口并采集原生证据；浏览器/Headless Chromium 模式已退役禁用。 |
| `native_question_transport_proxy.mjs` | B26/AU08/B71 原生验收外部 WebSocket/HTTP 代理；基于 `lib/native_ui/ws_minimal.mjs`（零 Playwright/外部 npm 依赖），按证据目录 control 文件丢 ack/断线、改绑负例，或对 `get_toc`/`get_chapter_content` 注入一次性 error/有界 delay；HTTP 只对真实 session resume / turn replay 额外记录 method/完整 path/status/request_id/scope 与有界 response JSON 完成状态（非候选路径保持旧日志字段），对外原样透传压缩字节、仅对证据副本解压（gzip/x-gzip/deflate/br）后判定完整 JSON，未知编码标 unsupported、超限/截断/非法 JSON 不冒充完整；不改请求头、不记录密钥，生产代码无感知。 |
| `native_au08_projection_drive.mjs` / `native_au08_projection_evidence.mjs` | AU08 原生 ReadingMode 故障恢复：真实生成/采纳→STALE→一次章节读取 error→FAILED→重试恢复；核验同 ref、AX、恢复帧与只读 DB 快照。 |
| `native_ua01_run_failed_drive.mjs` / `native_ua01_run_failed_evidence.mjs` | UA01-LOG 原生最终 run_failed：既有 SliceVerify 标记触发，核验 wire/app-log/AgentRunLog/AgentEvent 的 turn/work/session/run 关联与作者安全；2026-10-31 `ua01-cp1-01` 原生 8/8 PASS。 |
| `native_q1c_drive.mjs` / `native_q1c_evidence.mjs` | Q1c 原生已采纳设定修订与版本链；现役 runner 管理 driver 生命周期。场景登记及历史局部结果不代签当前产品验收，见 Q1c 原任务。 |
| `native_au02_direction.mjs` | AU02/R08 UI09 单一原生方向选择与正式回执：复用现 NativeScenarioHarness、代理、隔离 SQLite，对账首次 ACK/广播/持久行/重开历史，零正文写入，不新增产品钩子。 |
| `native_b26_drive.mjs` | B26 真实桌面主输入、三种回答、空白反例、多问题显式选择、分页及重开；标准 quality_accept 通过现原生 runner 自动启动，复用 NativeScenarioHarness。 |
| `native_question_evidence_check.mjs` | B26 原生问题回复：本次启动 nonce、原生截图、源动作日志与持久输入字节对账；不驱动产品、不接受 Chromium 证据。 |
| `native_ui_wait.mjs` | 原生外部驱动的 begin/finish/status/wait 账本，分型预算（既有实模固定 turn 360 秒；冻结 run_progress_v1 由同 run WS 事实更新静默截止、原 owned 根总时限不变），10秒心跳不算执行进展、owned 进程/后端异常快速失败；进程观测复用 `process_observation.mjs`。R03 的 `requestBackendRestart` 只能请求原 runner 单次换代；`claimBackendRestart`/`observeBackendLifecycle` 的同批 run/旧 PID/活动 restore 监督握手先于回收，`completeBackendRestart` 核真实新 PID/同 DB/相同运行参数/health 200 后落一次完成记录。`readBackendRestartReceipt(dir)` 是驱动和事后验收共同的只读身份、等待窗、文件哈希核验边界，cleanup 后不把旧健康事实当当前探活；产品不读取。 |
| `native_b31_evidence.mjs` | B31 当前原生选择与 Q3D 共享 steer 物理 Outbox 重传。`drive <dir>` 消费现 `NativeScenarioHarness`、准备隔离 no-progress live 前提，全部被测提交来自原生 UI；`verify <dir>` 对账真实 WS、已受理丢回执、实际 profile 文件、持久输入与版本、app PID 与 AX。仅现 native runner + transport proxy；旧五 trial 和 Chromium driver 退役。 |
| `native_b30_drive.mjs` | B30 原生外部系统 UI 驱动（AX/CGEvent）：两场景确定性矩阵 + strata scoped 真实模型流程；作品切换经真实重开+测试数据准备；模型生命周期记录/结束 unload 验证。 |
| `native_b30_evidence.mjs` | B30 原生证据核验：场景1 30 项 + 类型边界 T8 6 项、场景2 12 项；strata scoped 模式 26 项（不冒充全矩阵）；只读 DB/transport/app-log/llm-calls/AX/生产指纹。 |
| `native_b33_drive.mjs` | B33 / R08 外部原生 Tauri 真实模型驱动：冻结场景串行执行，不补话、不重发或自动代答；S4 专属选稿后复用共同采纳维护结算，在原回合期限内观察摘要 / ledger 终态；外部模型生命周期只读记录。 |
| `native_b33_evidence.mjs` | B33 CP3 证据 prepare/capture/verify（strata provider、零写入差分、seq/正文/角色不变断言、模型 unload 核验、summary）。 |
| `native_au03_drive.mjs` | AU03-CONTEXT CP3 外部原生 Tauri 真实模型驱动（H3 baseline→外部注入投影表故障→H1 fault→解除→H2 recovery；故障仅外部 harness 执行 DDL，产品无感知；strata 单槽生命周期/卸载）。 |
| `native_au03_evidence.mjs` | AU03-CONTEXT CP3 证据 prepare/capture/verify（同一 turn provider 请求可用性段、context.assemble source_status、trace unavailable_sources、零 canon 写入、投影表恢复与 unload 核验、summary）。 |
| `native_b29_drive.mjs` | B29 原生外部系统 UI 驱动（AX/CGEvent）：确定性 T1–T5 + Strata T1/T2；R03 `r03-candidate` 复用 T1 生成步骤，在同 run 业务结果与真实运行完成后停止于采纳前。发送前捕获作者基线，复用共享 capture writer 保存原始 AX/文本/窗口图；当前作者边界内只接受真实单候选的完整标题、正文及所属可见保存按钮。T5-repeat 等待同轮无候选/动作的系统 `result_card` 与独立模型说明；只用页面可见语义操作。 |
| `native_b29_evidence.mjs` | B29 证据 IO：确定性/Strata 与 R03 各保留自身范围；复用 history/call/request 原事实，核目录→详情→下一请求→同源候选。`readB29NativeView` 从同批 capture 的原始节点、文本及窗口图内容绑定，独立重算作者基线、实际完成与前后作者时间边界；三个 native 模式不回退全页文字。`b29NoChangeSourceBound` 与既有 `receiptMatchesArtifact` 由 native 和 browser B29 共用，按实际来源核模型说明、系统结果与零采纳边界；明确报告范围，不重新签署旧全矩阵。 |
| `native_au11_drive.mjs` / `native_au11_evidence.mjs` | B61 AU11×2 原生验收（AX/CGEvent 真实 Tauri 窗口）：打开工作台→发送质量诊断/缺 WorkState 用户话术→等回复可见→点「为什么」；核验 frame_type/decision_type/reply_record 覆盖/prompt 作品事实/回复字节/provider-free why/无工具无采纳无写入。 |
| `native_au07_drive.mjs` / `native_au07_evidence.mjs` | 单一原生旅程：真实只读角色工具、持久 Trace 回查、registry/合同/授权/redaction、ReplayReport 六问及零 Provider/生产写入；旧两份 E2E 重复入口退役。 |
| `native_b40_family_drive.mjs` / `native_b40_family_evidence.mjs` | B40 五个原生场景：普通聊天两轮（唯一 `pr-smoke-core-reply`）、空消息守卫、校验错误、探索候选、每步重新 gate；保留真实 AX/传输/持久事实判据，不再另跑重复聊天登记。 |
| `native_request_cost_drive.mjs` / `native_request_cost_batch.sh` / `model_contracts/request_cost_baseline.mjs` | R01/R19 适格同源原生多轮测量：`REQUEST_COST_MANIFEST=<frozen> REQUEST_COST_SNAPSHOT=<dir> REQUEST_COST_LENGTH=3\|10\|20 bash scripts/native_request_cost_batch.sh <tag>`。具体建库须作者事前授权；仅消费当前批准的基线，preflight/prepare 核物理与业务身份、运行安全与 setup，驱动只操作真实 AX，verify 对账真实请求/响应、字节、usage/缓存/TTFT、canon 与可见结果；缺测按 not_collected，语义独立审阅。共享 runtime recipe 与同进程 runtime facts 保留。旧构造、历史重算及独立无模型探针已退役。 |
| `native_b71_drive.mjs` / `native_b71_evidence.mjs` / `native_b71_batch.sh` | B71 原生请求验收：默认驱动全章阅读并核验观察回流；`B71_SLICE=b71-authoring-transcript` 驱动超时后的同 run 续行，核验原生创作/质量、应用结果闭合、阶段工具、严格前缀、durable checkpoint 与作者安全文案；`B71_SLICE=b71-authoring-profiles` 驱动角色设计 durable run，核验前序判断与创作共享 canonical transcript；`B71_SLICE=b71-authoring-planning` 驱动主 Agent 三条计划路径，核暂停/继续、完整计划双交付、在途换目标、逐调用回执及重开与跨作品恢复。 | `B71_SLICE=b71-authoring-pending` 驱动空作品 Q1B 原稿→对话修订→采纳/放弃→重启恢复→新请求，核验三 run、两稿、Why 0 调用、精确 receipt/canon 与 followup 真实 ACCEPTED/DISCARDED scope。 |
| `native_b71_auto_maintenance_drive.mjs` | R03 现役交错、取消与恢复流程，复用已冻结作者输入、现有原生 driver 和实际 ACK/来源事实；不接管外部模型服务，不以机械证据代签语义。 |
| `native_b71_live_drive.mjs` / `native_b71_strata_state.mjs` | WR02 Why/恢复在首输入前记录原 JSONL 行书签，保留此后首 attempt 原行及当时 run/应用/generation；前后调用计数与身份由同次只读快照派生，after 采样完成后才记 end，合法重启不伪改旧 PID/generation。其它原 counts 消费者语义不变。现役实模外部驱动：Splash G2/R05 只接受冻结输入、种子和 runtime，复用真实页面入口、独立 Canon 与请求判据，不执行模型 load/unload；R05 保留只读/候选边界与人工语义复核。Strata CP3b（单槽预注册模型；历史 iq3_s，2026-11-07 起按 `B71_STRATA_MODEL` 可指定 q2_0）沿用槽位核验 CLI：`B71_PROVIDER=strata B71_SLICE=b71-first-consumer bash scripts/native_b71_batch.sh <tag>` 使用 live 证据目录 `b71-first-consumer-live-<tag>`；驱动只像作者一样输入自然语言创作请求并等待 WS/DB run 终局（不轮询固定回复文本、不假设工具调用次数），采集 AX/WS/llm-calls/DB/canon（live 表级内容签名）/usage/Why 前后 Provider 计数，开始落 `strata-slot-before.json`、finally 只写一次 `strata-slot.json`（证据不可覆盖）并核验 loaded=null；Why 按钮在长消息流下方不可见时先按完整 AX 树定位并滚动后重试（记录 scroll 证据，区分“不存在”与“存在但不可见”）；`native_b71_strata_state.mjs` 供 batch 前后读取/卸载 /v1/models 与 /api/models。判据见 `lib/native_ui/authoring_live_evidence.mjs`（L1–L12 分层 mechanism/model_behavior/not_signed，模型未触发切片如实登记、不代签 G2–G6/I10）。 |
| `StreamingSliceVerify`（test-support）+ `native_b71_drive.mjs` streaming preview journey | B71 R2 后续 checkpoint 真实页面流式正文预览：`B71_PROVIDER=streaming_slice_verify B71_SLICE=b71-authoring-transcript bash scripts/native_b71_batch.sh <tag>`；`novel_agent/test/support/provider/streaming_slice_verify.ex` 仅由 `slice_verify_server.exs` 显式注册（不入生产 registry），把确定性写作 fixture 经真实 OpenAI-compatible SSE 发送（`submit_tentative_artifact` arguments 分片 + 逐片延迟），由统一 SSEStream/decoder 产出 author_content_delta；driver 在生成中从真实窗口 AX 采样「正文生成中」与真实正文片段，`native_b71_evidence.mjs` 的 `verifyStreamPreview` 校验预览不泄漏协议字节（submit_tentative_artifact/item_id）、最终 turn_result 完成；输出 `b71-authoring-transcript-tauri-native-<tag>`（02-prose-preview.*、03-final.*、summary.json）。 |

- 任务收尾直接按 [quality-gates §2.3.1](../docs/engineering/quality-gates.md) 核实 Git 基线、真实原生证据、完整工程检查及原任务 DoD；不再生成独立任务完成签收 manifest。历史原件保留。


### B26 原生系统 UI 验收

运行 `bash scripts/quality_accept.sh b26-author-question-roundtrip --surface tauri` 或 `bash scripts/quality_accept.sh b31-author-reply-run-binding --surface tauri`。现 runner 自动选择真实 embedded-native Tauri、独立 profile/DB、外部传输代理及本批精确 native driver，使用现 typed wait ledger 监督和回收，输出唯一批次目录、真实 native-transport/AX/截图、summary。不得手工恢复旧卡片回复流程，不另跑 Chromium。B26 当前主输入三种回答、多问题分页恢复、author_choice 真实 ACK 丢失重开重传与跨 run 拒绝，B31 当前任务选择与 Rust Outbox steer 重传均已由标准入口实跑通过；跨 work/session 及历史只读和非问题正式结果的独立义务按现役责任继续核定。历史批次仅保留证据。


B26 当前标准原生入口自动启用外部传输代理：`drop_next_author_ack: {work_id, run_id, question_ref}` 仅对指定问题的真实上游 ACK 丢弃回执并保持连接至原应用关闭；`tamper_next_author_action: {work_id, run_id, question_ref, target_ref}` 仅改变真实上游帧的 target_ref，原帧另存。生产代码无感知。完成记录必须包含 `transport_replay`、`paged_question_refs`、`cross_run_rejection`，checker 对账实际帧、重开 PID、Rust Outbox、版本、原文持久化及 AX；不接受仅凭人工布尔断言。分页16轮必须成功且零方向/产物；失败批次应独立保留，不覆盖为成功。
AU08 只读 channel 故障复用同一 control 文件，例如 `{"channel_faults":{"get_toc":{"mode":"error","count":1},"get_chapter_content":{"mode":"delay","count":1,"delay_ms":200}}}`。事件仅限 `get_toc` / `get_chapter_content`；`error` 返回同 ref/topic 的 `phx_reply(status=error, reason=external_channel_fault)` 且不调用上游，`delay` 上限 30000ms、到期真实转发；次数 1–10，耗尽自动恢复。代理日志以 `channel_error_injected` / `channel_delay_started` / `channel_delay_released` 记录实际命中，不能用控制文件本身冒充故障已发生。


原生验收可加 `TAURI_NATIVE_ARTIFACT_TAG=scope` 等目录标签（仅小写字母/数字/连字符，最多32字符），保留不同矩阵批次；标签只用于脚本证据路径，不进入产品。B26 作用域变体先完成两种问题答复，再创建未答问题、开启新会话并从历史入口只读查看，切换到新作品后用外部代理构造跨作品 target 负例；保存历史只读快照及完整帧，`scope_switch` 对账原问题版本/状态与两个作品输入均未改变。

旧 B26 业务大矩阵（人工外部 CUA + 专用判定器）已经退役：角色身份修改不再是假定能力缺口。现役普通回复、方向、原文来源/采纳、结果重传、续行与 Why 分别按 AU02/B26/Q3D/B29/B71 和 B26 原业务义务核验；未复验不代签。

**确定性单场景唯一编排入口**：取得具体数据库资源批准后，使用 `TAURI_NATIVE_ARTIFACT_TAG=<唯一标签> bash scripts/quality_accept.sh <scenario-id> --surface tauri --provider slice_verify`。AU08、AU12、Q1c、UA01-LOG、VS00G、D5 直接由 `tauri_slice_verify.sh` 管理 driver、等待、证据与清理，不再维护六套 `*_batch.sh`、ready 轮询及派生状态报告。VS00G 原冻结批次按 `TAURI_NATIVE_ARTIFACT_TAG=<唯一标签> node scripts/lib/test_env.mjs run --timeout-ms 600000 -- bash scripts/quality_accept.sh vs00g-trigger-c --surface tauri --provider slice_verify` 执行，原批次数、输入、判据及失败原件不变。实际实模/成本任务保留不可替代的冻结输入、运行配置、单槽和预算 owner。

## 单场景结果与证据（W2）

原生 verifier 的 `summary.json` 和实际原始证据是本次验收依据；`quality_accept.sh` 只在真实 runner 退出 0 后调用现役 `manifest_cli.mjs evidence <id> <dir>` 核必需证据，并保留真实 provider 不自动签收的 67 出口。通用 Verdict 生成/校验/归档体系、重复 authoring checks 与 WS 帧副本已退役；历史原件不改写。

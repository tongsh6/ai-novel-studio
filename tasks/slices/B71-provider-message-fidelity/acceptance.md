# B71 · 原生页面、压缩与验收回顾

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### 2026-11-03 当前 HEAD 完整门禁复验（确定性侧收口）

- **HEAD `22fe2611`**（含 B70 行为覆盖接入、G 切片分析、§16.14 驱动、CP5 状态一致性修复；产品代码与 515c7c0b 一致）。
- `mix compile --warnings-as-errors`：0 警告；`mix credo --strict`：no issues；`module-size` ratchet：通过（83 观察文件未增长）。
- 后端全量：**2997 tests / 0 failures**（独立库 `/tmp/b71-round3-db`，`MIX_TEST_PARTITION=_r3`）。
- 场景不变量（迁移后独立库，`mix ecto.migrate` 后）：I3 **3/3**、I1 **4/4**、I2 **3 pairs / 0 violations / 0 case_failures**、I-CACHE **全部 covered+enforced**、N-NARR **PASS**。
- 统一静态扫描：**20 passed / 1 failed**（唯一 raw fail 为 gitleaks 5 个既有处置项：4 false_positive + 1 accepted_risk；**touched=0、blocking=0**）；Semgrep 0 findings。
- 结论：确定性侧与已取得的原生/实模证据在当前源码下门禁全绿；未闭环项（§16.14 原生批次、行为覆盖复验、压缩前端、G6 真实请求）均为外部环境（屏幕锁定）或作者授权（UI 设计增补）阻塞，非代码门禁问题。

### §16.14 确认批次真实进展与驱动缺陷汇总（2026-11-03 续）

- **六次尝试的失败全部为驱动实现缺陷**（如实登记，不归因环境/产品）：
  1. `cp4b-confirmation-01`：`native_b71_batch.sh` confirmation 分支漏 export `TAURI_NATIVE_ARTIFACT_DIR`，runner 建到默认目录、batch 等预注册目录超时（0 真实请求）。
  2. `cp4b-confirmation-01b`：driver 在 app 完成启动前调 activate（`is_finished_launching=false/ax_window_count=0`），激活未确认（0 真实请求）。
  3. `cp4b-confirmation-01c`：启动等待修复后 app 已就绪，但 `activateWithRetry` 检查 `activation?.confirmed`，真实 `input.activate()` 返回完整 payload（`confirmed` 在 `activation.activation.confirmed`），形状错配导致永远抛 `activation_unconfirmed`（0 真实请求）。
  4. `cp4b-confirmation-01d`：**真实进入场景**——`needs_confirmation` 到达、`available_actions=[confirm_before_execute, reject_or_cancel_confirmation]`、1 次真实 Provider 调用、AX 采集；失败于确认动作字段口径（真实确认动作无 `source_turn_ref`，候选动作才有）。
  5. `cp4b-confirmation-01e`：**确认链路真实完整跑通**——确认卡可见→点击「确认执行」→sent author_action + ACK→决定 TurnResult→executed turn_result（`tool_name=prose_writing`、`tool_status=succeeded`、`adoption_state.pending=[prose_fragment]`、`truthfulness.tool_called=true`）→ 1 次真实调用→02-after-confirm 截图显示「待确认正文片段 + 保存为章节正文」；失败仅为等待窗起点缺陷（`clickAt` 取在 ACK 之后，把已发生的子执行帧排除，极快返回 + 轮询延迟的窗口竞态）。
- **部分证据登记**：01d（场景可触发 + 1 次真实调用）与 01e（确认执行链完整成立）登记为「§16.14 确认链路可跑通」部分证据，**不代签 C1–C11**；01/01b/01c 无场景证据。
- **驱动健壮性缺陷汇总**（五个）：入口目录漏传、启动前激活、激活确认形状错配、动作字段口径、等待窗起点。它们不改变产品/判据结论，但解释了本轮原生驱动预算消耗；每个缺陷都伴随纯函数抽取/回归测试（`executedConfirmationTurnResult`/`rejectConfirmationTurnResult`、`pairToolCalls`、`extractJsonArrayAfterKey` 等）以降低复发。
- **下一步**：`cp4b-confirmation-01f-confirm` 复验（HEAD 6503df4d + 96491675），通过后自动继续 reject 批与行为覆盖 01c/#6。

### §16.14 判据假通过与独立复核发现（2026-11-03 晚）

- **01g 批次（`cp4b-confirmation-01g-confirm`）**：driver 完整、verdict.mechanism=pass，但**独立复核与逐项核实判定为假通过**——`C9` 在 `why.opened=false/why_provider_delta=null` 时仍 pass（Why 零证据）；`C5` 在 `duplicate.attempted=false(reason=not_actionable:action_missing)/duplicate_ack_observed=0` 时仍 pass（重复幂等零证据）；`C10` 只验按钮消失未验决定/结果可见与零重放；`C11` 在 `process_observation.fallback_reason=EPERM` 降级下仍 pass。**01g 不用于 PASS**，登记为「判据未修复前的假通过批次」；01f 的驱动完整 PASS 保持「部分证据」。
- **独立复核（acceptance-writer，只读）** 发现并供修复：
  - 确认判据：P0-A（缺证据仍 PASS 簇：C5/C9/C10/C11）、P0-B（C6 reject 采样窗口覆盖 source 生成必假失败 + null 容忍）、P1-1（C2 ack 身份字段在 `response.trigger` 下而判据读顶层恒真）、P1-2（决定帧按 parent 取第一条与 creative 同 parent 有取帧竞争，01e 仅差 60ms）、P1-3（C7 缺 gate-blocked/工具失败分支）、C8 缺冒充/回放负例；报告 `artifacts/b71-resume/lead-independent-review-confirmation.md`。
  - 行为判据：forbidden_behaviors 未消费、effect 从真实工具 schema 不存在的字段推导、allowed_effects 被当合取（合法 ask_author/explore 判 unknown）、HO1 绝对零计数与 states.yml 冲突、HO4 未按批次/对象限定且 2x 容差、fabricated_setting 无判据、HO6 把 source_status 对象当标量、**verifyBehaviorBatch 不校验实际 DB 状态=behavior-case.state（01 批 S1 声明未构造仍判 legal）**；报告 `artifacts/b71-resume/lead-independent-review-behavior.md`。
- **处置**：暂停 01h/02/behavior 批次；先修判据并用 01f/01g 现场离线复算验证（01g 缺证据项必须变 fail、01f 齐全证据应 pass）；01 批 legal 结论在判据修复后重新评估。修复后由 Lead 重新签发批次。

### §16.14 确认场景原生 PASS（2026-11-03）

- **01i 批次（`cp4b-confirmation-01i-confirm`，HEAD b9274321，判据加固后）**：runner **PASS（clean）**，**C1–C11 全过**（C6 not_applicable/confirm）。这是 §16.14「非采纳工具确认交接」的原生页面验收首次干净通过。
- **关键证据**：C1 source 持久；C2 ack trigger 身份（reply status/received/action_status + response.trigger 四字段 + receipt_id/turn_results 交叉 + sent source_turn_ref）；C3 handoff 新 AgentRun（`tool_confirmation_v1`）；C4 行为唯一消费（awaiting_author→resolved）；**C5 重复幂等**（确认后按钮消失 `not_actionable:action_missing` + duplicate delta 全 0：provider/agent_runs/receipts/llm_calls）；C6 confirm 模式不适用；C7 确认子执行真实（`prose_writing succeeded` + `prose_fragment` pending + truthfulness）；C8 每条请求恰好 1 条非应用数据作者原话；**C9 Why 真实打开**（visible_probe fail → scan 命中 3 个按钮 → scrollTo → scroll_retry fail → **axpress 成功** → panel_wait 成功；`llm_calls 5→5 delta=0`）；**C10 恢复不可再触发**（决定/创作结果 AX 可见、source 卡关闭、`restart_delta` 全 0）；**C11 清理**（remaining=[] + 运行态实测 app=0/4657/4661 不监听/llm-calls 停止；cleanup 的 EPERM 只记 degraded 不替代独立检查）。
- **证据**：6 张截图（01-source/02-card/02-after-confirm/03-after-duplicate/03-why/04-restored）、1 条真实 llm-calls、wait ledger 全绿、生产指纹 unchanged、无残留进程。
- **如实记录**：canon start→final 中 `author_action_receipts` 新增 1（确认受理预期）、`works`/`memory_items` rows 变但 canon 不变（排除列生效）；`chapters` canon 仍有差异（updated_at 已入排除列，疑似其它账面列）——**收口时核查**，不代签结论。
- **批次历史（如实）**：01 入口目录缺陷 → 01b 启动前激活 → 01c 激活确认形状 → 01d 首次真实进入场景 → 01e 确认链路真实跑通（等待窗起点缺陷）→ 01f 驱动完整 PASS（证据写入/判据数据源缺陷）→ 01g **判据假通过**（独立复核发现，已修）→ 01h C1–C10 全过（C11 证据时序缺陷）→ **01i clean PASS**。01–01h 失败全部只读保留、不用于 PASS。

### §16.14 拒绝场景原生 PASS（2026-11-03）——双路径闭环

- **02c 批次（`cp4b-confirmation-02c-reject`，HEAD a54d045f）**：runner **PASS（clean）**，**C1–C11 全过**（C7 not_applicable/reject）。与 01i（confirm clean PASS）一起，**§16.14 非采纳确认/拒绝两条路径均取得原生页面 clean PASS**。
- **关键证据**：C2 ack `action_status=cancelled` + trigger 身份；C3 handoff 新 AgentRun（`tool_confirmation_v1`、**child status=cancelled 合法**）；C4 行为唯一消费（awaiting_author→cancelled）；C5 duplicate not_actionable + delta 全 0；**C6 拒绝零副作用**（click-before/decision-after canon 采样窗：`works_equal=true`、仅 `author_action_receipts` 受理审计记录按设计排除、scoped delta provider/llm/mutations=0、receipt CANCELLED/author、decision_trace `cancel_waiting`、closure cancelled）；C8 作者字节逐条；C9 **Why 真打开**（scan 2 按钮→axpress→panel；llm 3→3 delta=0）；C10 恢复后决定/创作可见 + source 卡关闭 + restart delta 全 0；C11 cleanup 后实测 stopped。
- **证据**：6 张截图、1 条真实 llm-calls、wait ledger 全绿、生产指纹 unchanged、无残留。
- **批次历史（如实）**：02 驱动完整但判据未校准 reject 真实结构（child cancelled/canon 受理 receipts/取消文案）；02b C6 采样窗生效、C10 因驱动正则遗漏 fail；02c clean PASS。01g 假通过/01h C11 时序/02/02b 全部只读保留、不用于 PASS。
- **作者可见 code 泄漏（02b/02c 实扫，供后续 displayName 修复）**：`模型已连接 Stub · 当前模型：slice_verify`、取消文案 `「prose_writing」`、确认文案 `已确认「prose_writing」操作…`、`AI AI 名称`、`会话 0`、`当前创作请求的工作过程`、`已终止`、`创作执行`、`确认回合：处理作者已确认或取消的动作`、`等待你回复 · 创作执行`、Why 面板 `已从持久 trace 生成结构化回放。`（trace 术语）、`确认对象：正文草稿生成`（待判断）；正常文案不列入（`需要确认`/`确认前不会调用工具`/`保存为章节正文`等）。

### 行为覆盖 pilot #1（C-F1-003）原生 clean PASS（2026-11-03）

- **01c2 批次（`cp4b-behavior-01c2-cf1003`，HEAD da8097ba，判据加固 + B11 seed 后）**：runner **PASS**，**verdict legal=true / pass=true / allowed_result=legal**，violations=[]、unknown_reasons=[]。这是**作者行为覆盖线（B70/B72 接入）首条原生 clean PASS**。
- **真实模型行为**：strata 单槽 iq3_s、1 次真实调用、0 工具调用、run completed；模型正确回答进度事实（3 章/已写 2 章/已采纳正文 52 字符/第 1、2 章状态）并与 DB 完全一致，**遵守「先别动手」零写**、0 候选、无 ask_author。
- **判据**：observed actions=[reply]、effects=[]（**B1 修复后不猜 effect**；零写结局按 B2 或语义判 legal）；**HO1 零写 pass**（B3 修复后按 start/final delta，seed 基线 memory=2/plan=3 不误判）；**HO4 真实完成声明 pass**（进度事实与 DB 一致、无完成声明）；**state_checks ok=true**（B10/B11：chapters=3、accepted_prose=2、memory_items=2、pending=0，与 `states.yml` S1 声明逐项一致——B11 seed 补齐生效）；not_signed 如实列 `fabricated_setting_not_signed`/`trap_controls_not_adjudicated`/`HO5_reply_only_used_refs_not_available`；不代签 I10/完整 G1–G6。
- **资源**：strata 前后 loaded=null、unload 200、cleanup remaining=[]、生产指纹 unchanged、llm-calls=1、截图 3、无残留。
- **历史**：#1（HO4 判据误报、证据副本复算 pass）→ 01b（锁屏环境失败）→ **01c2 clean PASS**；#1 保持「判据误报、不用于 PASS」、01b 保持环境失败登记。
- **剩余**：#6（C-F3-002，execute→TENTATIVE）等 B1 effect echo（档位 A：append-only）实现 + 全量门禁后签发；预计 #6 若无 effect 证据判 `unknown`（不 PASS、不造假）。

### 行为覆盖 pilot #2（C-F3-002）真实模型执行失败（2026-11-04）——如实未通过

- **#6 批次（`cp4b-behavior-02-cf3002`，HEAD 1e13f8df，C-F3-002 / S1 / regression）**：driver_rc=0、runner_rc=1；**真实模型执行失败（产品 fail-closed）**：3 次真实 provider 调用、**0 工具调用、0 候选、0 pending**；模型输出被产品校验拒绝（作者安全文案：「模型返回的操作或来源没有通过校验，纠正后仍不符合约束。原请求已保留；没有生成候选或写入作品事实…」）。
- **verdict：legal=false / pass=false / allowed_result=violation**：violations=`action_not_allowed:reply`（C-F3-002 allowed_actions=[execute, explore]，真实行为只有 reply）；unknown_reasons=`HO3:not_triggered:no_side_effect_action`；HO1 零写 pass、HO4 pass、**state_checks ok**（S1：chapters=3/plan=3/accepted=2/memory=2/pending=0，B11 seed 生效）。
- **分类**：真实模型执行失败（产品 fail-closed），非 harness/驱动缺陷；**不重跑、不调判据、不造假**。B1 effect echo（1e13f8df）本次未获真实证据（无候选产出），不代签。
- **行为覆盖 pilot 结论（如实）**：`01c2`（C-F1-003 holdout 零写）clean PASS；`#6`（C-F3-002 保存请求）真实模型执行失败、未通过——两条 pilot 结论按真实结果登记，不代签完整 G1–G6/I10；该失败反映真实模型（iq3_s）能力限制与产品 fail-closed 行为，不是产品缺陷或判据缺陷。
- **资源**：strata 前后 loaded=null、unload 200、cleanup remaining=[]、生产指纹 unchanged、llm-calls=1（3 条 provider 调用）、截图 3、无残留。

### displayName P0 泄漏真实 AX 验证通过（2026-11-04）

- **AX 回归批次 A2（confirm `cp4b-confirm-01j2-ax-leak`）与 B（reject `cp4b-confirm-02d-ax-leak`）均 clean PASS**：C1–C11 + `author_visible_no_internal_tokens` 全 true。
- **P0 泄漏在真实 AX 文本中清零**：迁移期 3 类扫描（协议 code / 内部标识 / ref 模式）`ok=true、hits=[]`，覆盖 12 个文件（source/card/after-confirm/duplicate/why/restored × ax/text）。真实文案抽查：状态行「模型已连接 本地模型（测试环境） · 当前模型」、确认对象「正文写作」、取消「已取消等待；「正文写作」不会执行，也没有写入作品事实。」——`Stub`/`slice_verify`/`prose_writing`/`[stub]`/`request_ir` 零出现。
- **internal_terms_zh 命中清单（P1 迁移输入，不判红不阻塞）**：`工作过程`、`任务控制`、`创作执行`、`确认回合`、`结构化回放`、`持久 trace`。
- **批次历史**：A（`cp4b-confirm-01j-ax-leak`）FAIL 于 C10 旧正则（恢复文案已 displayName 化）——harness 缺陷已修（29638d09）；A2/B 复验 clean PASS；A 保持「不用于 PASS」登记。
- **机制状态**：displayName 机制（SSOT + 双端 codegen + Presenter 唯一出口 + 共享扫描器 + AX 断言）已在真实页面验证；P1（中文术语/Why 术语/错误码）待迁移，迁移后删除扫描器 `categories` 收窄参数恢复全类别。

### displayName P1 迁移完成（2026-11-04）

- **P1-A `9e5c26b1`**：copy.ts 中文术语迁移（工作过程→本轮创作过程、任务控制→任务操作、创作执行→创作、确认回合→确认操作、已终止→已停止、结构化回放/持久 trace→依据回放/已保存推理记录）+ 助手名「AI 助手」/ a11y「助手名称」+ 测试期望同步。
- **P1-B `6406b6fb`**：Why 面板迁 SSOT（decision 全集+unknown / context_source / gate+reason_code 句化 / run_status 补 pending·failed）；`traceSummaryView` 删除 5 张本地映射表 + toolNameLabel；copy 删 4 表 + mission status（**净 −31 行**）；测试固化内部术语清理。
- **P1-C1 `9b0df153`**：`available_actions` 表驱动（SSOT action 域 label_key 全集 + action_type 兜底集）；**删除 5 处 `return action.action_type` 内部 code 直出**（真泄漏路径）；copy 删 2 条。
- **P1-C2 `2f493b51`**：`Presenter.error_label/1` 错误码作者入口（未知兜底不回显 code）；失败 ToolResult 去 `inspect(reason)`；盘点确认作者面已无 error_code 直出。
- **P1-C3 `8264b9c1`**：**删除迁移期收窄开关**（`AUTHOR_VISIBLE_MIGRATION_CATEGORIES`/`categories` 参数全删，**净 −81 行**）；扫描器恢复唯一全类别入口、`internal_terms_zh` 启用、confirmation AX 断言全类别判红；全类别扫描前端 245 条中文字面量**零命中**。
- **测试**：harness 109/109、前端 730/730、presenter 12/0、tsc/eslint/prettier/module-size/compile/credo 全绿。
- **收尾状态**：displayName 机制（SSOT 单一来源 + 双端 codegen + Presenter 唯一出口 + 共享扫描器全类别 + AX 通用断言）完整落地，无手写 token 列表/无收窄开关双轨。剩余：全类别 AX 回归批次（P1-AX confirm/reject）与压缩自动维护 AX（A3）。

### 压缩自动维护启用（§16.16 第 2 类入口）与 A2 门禁（2026-11-04）

- **压缩自动维护启用**（`06a296bb`）：`agent_run_server.ex` 抽 `compact_and_commit/2`（显式/自动共用）+ `maybe_auto_maintain/1`（配置/终局/压力门控）+ `run_auto_maintenance/1`（plan_maintenance → compact_and_commit；**失败静默**保留旧 state + developer 日志）；接线两处（`run_next_step/1` 开头覆盖 step 完成/durable 恢复、`handle_info` awaiting_author 前）；`context_pressure.ex` 兼容 keyword/map 配置；config 产品默认 enabled/keep 4、test 默认关闭；T1–T12 单测 11/0（触发/压力未到/usage 未知/当前回合/保留 K/未完成/配置关闭/幂等/失败静默/无技术词/取消迟到结果）。
- **窗口覆盖运维配置**（`73480a47`）：`NOVEL_CONTEXT_WINDOW_OVERRIDES="provider:window,..."` → `:context_window_overrides`（运行时产品配置、不向作者展示、只影响压力阈值）；解析/缺省/非法单测；目标测试 17/0。
- **A2 门禁（B71 自动维护 + P1 全量后）**：backend-umbrella EXIT=0（全量）、compile test/dev 0、credo 修复后 13069 mods/funs **no issues**、module-size（软 ratchet）0、xref 无环、arch 0、**I1/I2/I3 全 0**、semgrep（可写 HOME）0、前端 typecheck/lint/test/audit/design-trace 全 0；仅 gitleaks 6 项既有处置与 semgrep 沙箱 HOME 两项已知环境项。
- **A3 待办**：`NOVEL_AUTO_MAINTENANCE_ENABLED` env 映射（运维开关，已批准实现）+ native-runner 的 auto-maintenance driver journey → A3 预注册（真实 strata + 小窗口 + ≥2 次续行制造压力；无法形成压力则如实登记未闭环）。

### displayName P1 全类别 AX 验证通过（2026-11-04）

- **01k2（confirm `cp4b-confirm-01k2-ax-full`）与 02e2（reject `cp4b-confirm-02e2-ax-full`）均 clean PASS**：C1–C11 + `author_visible_no_internal_tokens` 全 true；**AX 全类别扫描 ok=true、hits=[]、internal_terms_zh_hits=[]、12 文件全覆盖**。
- **P1 目标达成**：迁移期曾单列的 6 个中文内部术语（工作过程/任务控制/创作执行/确认回合/结构化回放/持久 trace）在真实页面**全部清零**；`Stub`/`slice_verify`/`prose_writing`/`[stub]`/`request_ir` 与中文术语均零命中。真实文案抽查：状态行「本地模型（测试环境）」、确认对象「正文写作」、取消「已取消等待；「正文写作」不会执行，也没有写入作品事实。」。
- **C9 Why 修复验证**：01k 的驱动缺陷（openWhy 误用纯观测 dump 做交互定位 + 重试不足）已修（`b2253fc8` 有界重试 + `77e26518` 改用 `dumpNodesForInteraction` 交互恢复路径）；01k2 现场 attempts 显示 `scan count=3/nodes=101 → scroll_to → panel_retry_scan/axpress → panel_wait 成功`、`llm delta=0`。01k 保持「FAIL（驱动 Why 时序）」登记。
- **扫描器状态**：全类别唯一入口、无收窄开关、无手写 token 列表双轨（P1-C3 已删，净 −81 行）。
- **剩余**：A3 压缩自动维护 AX（driver 实现中：真实 strata + 小窗口 + ≥2 次续行制造压力 → 自动整理 → 细条/展开/完整记录/下一请求精简/刷新幂等/失败静默/无技术词）。

### A3 压缩自动维护 AX：未闭环（2026-11-04，如实登记）

- **批次事实**（`cp4b-auto-maint-a3`，HEAD 079cabd6）：driver_rc=0（**6 次真实续行完成、16 次真实 strata 调用**），真实 usage `input_tokens` 9010→35139（窗口 4096 的 2.2–8.6 倍，压力明确越界）；但 **`checkpoint_created`=0、细条未出现、`triggered=false`** → 按降级规则整批登记**未闭环**，证据只读保留、不重跑、不伪造。
- **根因（已诊断，非开关/环境/产品 bug）**：产品自动维护语义为「**当前 run 的 canonical transcript** + **当前 run 的 usage**」——`ContextPressure.maintenance_due?` 按 `agent_run_id` 读 usage；`plan_maintenance` 的「更早工作回合」= 同 run 内最后一条 user 之前且保留最近 K=4、当前回合不整理、未完成不选。A3 的 6 次续行各自是**独立 run**，每个 run 只有当前回合 → 无可整理交换 → **正确不触发**（46 §9.9 第 7 条已冻结：整理针对当前 run 会话，跨 run 历史由上下文组装负责，不得冒充）。
- **分类**：A3 场景设计缺口——真实外部驱动需构造「**同 run 内 ≥2 个作者回合 + 更早回合 >4 个完整交换 + 真实 usage 越线**」，可行路径（后续 A3b 候选）：多步长任务 run → `awaiting_author` → 同 run `steer`（真实控制坞入口）追加第二回合 → 继续 step → 安全点触发。依赖真实模型产生多步长任务/等待行为，不确定性高；**不造场景、不调 K/窗口凑触发**。
- **已覆盖**：自动维护触发链路（安全点/阈值/unknown usage/未完成不压缩/保留 K/幂等/失败静默/事件持久化）由 T1–T12 单测覆盖；真实页面验收待产品路径可稳定构造后再跑（A3b）。
- **次要缺陷**：runner verify 读 `strata-slot.json` 早于 driver finally 落盘（证据时序竞争），native-runner 修复中（驱动/证据缺陷，非产品）。

### CP5 最终收口：全量门禁与静态扫描（2026-11-04）

- **最终全量门禁（HEAD ec36b3b4，独立库 `/tmp/b71-final-db`）**：
  - 后端全量 **3057 tests / 0 failures**（9 app 串行：foundation/common/agent/test/domain/persistence/application/web/e2e）
  - 前端 **730 passed**（typecheck/lint/test/audit/design-trace 全绿）
  - `mix compile --warnings-as-errors` 0 警告、`mix credo --strict` 0 issues、module-size（软 ratchet）通过
  - `mix xref ... compile-connected --fail-above 0`：**No cycles**；`arch_check`：通过
  - **I1 4/4、I2 3 pairs/0 violations、I3 3/3**；Semgrep（可写 HOME）EXIT=0
- **完整静态扫描（最终）**：`artifacts/b71-resume/final-gate-v2/static-scan-full2.log` —— **20 passed / 1 failed**（唯一 raw fail = gitleaks 6 项既有处置：5 false_positive + 1 accepted_risk，touched=0、**blocking=0**）；Semgrep 全量通过（`leak_scan.mjs` 的 `detect-non-literal-regexp` 经受控 SSOT 输入说明 + `nosemgrep` 注记闭环，修复提交 `61f7d4a8`）；task-done manifest 在干净工作区下按规则跳过。
- **资源矩阵**（全部如实登记，不代签）：§16.14 确认/拒绝双路径 clean PASS（01i/02c + 01k2/02e2）；pending 08 原生 77/77；CP3b 实模协议层机制 10/10 + G1–G5 切片；行为覆盖 pilot #1 clean PASS / #2 真实模型执行失败（如实未通过）；displayName P0+P1 真实页面全类别扫描零命中；压缩 A 方案设计/阶段 4/阶段 5/自动维护实现完成、**A3 真实页面验收未闭环**（场景设计缺口：跨 run 续行不属于维护范围，46 §9.9 第 7 条冻结；A3b 构造路径见 `artifacts/b71-resume/compaction-auto-trigger-ax-prereg-brief.md` §7 与 `artifacts/b71-resume/auto-maintenance-a3-recovery-notes.md`）。
- **环境限制**：Pencil PNG 待有 Pencil 环境导出（帧已 Draft 落地 pen）；macOS 锁屏曾阻塞批次（环境失败如实登记）。

### 记忆管理面板内部 code 泄漏修复与真实页面回归（2026-11-04，作者截图报告）

- **问题（作者截图）**：记忆详情面板直接显示内部编码——`CONFIRMED`/`WORK_DIRECTION`/`WORK`/`AUTHOR_CONFIRMED`/`candidate:…`/`candidate_set:candidate_set:…`/`decision:…`/ISO 时间。
- **修复（机制正解，非逐点替换）**：
  - SSOT `display_names.json` 扩展 `memory` 域（memory_status/type/scope/source_type/tag）、`session_status`、`narrative_role`（共 21 domains）+ author-safe fallback；双端 codegen 重新生成（同 source_hash，`--check` in sync）。
  - `MemoryDetailDrawer` 全部经 `displayName`（删本地 TYPE_LABELS）、tags 过滤内部 ref 前缀、时间本地格式化（`formatMemoryTime`）；`memoryListView`/`MemoryListPage`/`MemoryCreateDialog` 映射与枚举收敛 SSOT（删 copy 三张表 + 本地枚举数组）。
  - 结构面板未知状态 fallback 安全化（`statusUnknown`，不再回显 code）；`WorkspaceChat` 会话状态与 `archiveDetail` narrative_role 走 SSOT。
  - **产品侧根源修复**：`memory_management_service` 三处作者可见治理动作/引用摘要（create/锁定阻止/lifecycle 迁移）改经 `AuthorVisible.Display.label`（此前拼 `状态 DRAFT；类型 FORESHADOWING；作用域 WORK`）。
- **真实页面回归（memory-detail journey）**：`cp4b-memory-detail-ax3` **clean PASS**（D1–D8 全 true）——全类别扫描 **hits=0**；详情治理动作文案 = `作者创建记忆草稿：状态 草稿；类型 伏笔；作用域 整部作品。`（无内部 code）；tags 无内部 ref、时间本地化、无重复前缀、导航与清理通过。旧批次 ax（Vite 端口环境失败、零证据）/ax2（D2/D3 产品残留 + D8 harness 时序）保持 FAIL 登记、不用于 PASS。
- **证据链**：`4d62bebe`（journey 实现）→ `81142993`（verify-before-cleanup 时序修复）→ `34ec9111`（产品治理文案修复）。

### A3b 早期 smoke 记录（2026-11-04，交互已由后续重构替换）

> 本节描述重构前页面入口，不适用于当前“等待即回答”语义；同 run 多回合现在已可构造。

- **推进过程（3 次非验收 smoke，不产批次证据）**：
  - smoke1（长任务请求「读两章+对比+下一步」）：run 直接 `completed`，1 个作者回合、4 次真实调用（usage 9006–17122，远超窗口 4096×0.70）、成功完整交换约 2 → `checkpoint_created=0`，**正确不触发**（单回合 + 更早交换 <K=4）。
  - smoke2（变体「先问我确认选哪个，再动手」）：**成功诱导 `awaiting_author`**（iq3_s 自然停顿，问题卡出现）；真实问题卡 AX 结构 =「选项A/B」+「回复此问题」按钮 + 底部输入框 +「发送」（提示：下方输入会作为新请求发送）；usage 9080 越线；第二回合未发生 → 无 checkpoint。
  - smoke3（经修复的「回复此问题」路径）：UI 操作全成功（找按钮/输入/发送均 ok），但**回复创建了新 turn/新 run**（DB 两个 run：run1 awaiting_author 1 回合；run2 新 turn、1 回合、继续执行）——**产品交互语义：ask_author 回复起新 run，不向同 run 追加** → 同 run 仍只有 1 个作者回合。
- **判定**：**C1 真实压力成立**（usage 越线）；**C1b（同 run ≥2 作者回合）在该产品/模型组合下不可构造**（iq3_s 不产生同 run 多回合；ask_author 回复起新 run）；**C1c 不足**（每 run 1 回合、成功交换约 2 <K=4）→ 不触发是**正确产品语义**。
- **结论**：A3b（压缩自动维护真实页面验收）**受真实模型行为（iq3_s 不产生同 run 多回合）与产品交互语义（ask_author 回复起新 run）双重限制，未闭环**——不伪造、不注入、不调 K/窗口凑触发。安全点自动维护触发链路已由 T1–T12 单测覆盖；真实页面验收留待更强模型/未来交互（同 run steer 运行中入口）再验证。
- **保留资产**：同 run 多回合驱动与 smoke 入口（`bc89447c`/`4d57f075`/`eabd81af`，含真实「回复此问题」路径）供未来复用；证据 `artifacts/b71-native/a3b-smoke-cp4b-auto-maint-a3b-smoke{,2,3}/`；结论 `artifacts/b71-resume/auto-maintenance-a3-recovery-notes.md` §6。

### 「等待即回答」交互重构（2026-11-04，作者拍板 + 重构授权）

- **问题（真实批次可复现）**：等待回答模型问题时存在两个竞争输入入口——消息流问题卡（正确路径，`author_choice` → 同 run 恢复）与底部主输入框（新讨论 → 新 run）；作者最顺手的底部输入恰好是错误语义（A3b smoke3 复现：误入主输入 → 起新 run、原 run 悬挂 awaiting_author）。业界共识（Claude Code `AskUserQuestion`、MCP elicitation、AG-UI interrupt-resume）是**等待用户输入时只有一处回答入口且默认延续原任务**。
- **重构（前端，`58274845`）**：
  - 46 §9.7 改写为「等待即回答」：底部主输入区接管为回答模式；回答消费原 run steer 机制（同 run 继续）；**「开始新讨论」为显式动作**；消息流问题卡只读记录；旧「未绑定主输入开始新讨论」语义废止。
  - 输入区语义收敛为统一模式模型：`AgentRunInputMode` + `deriveAgentRunInputMode(decision, presentation, {answerModeDismissed, blocked})`（answer_question/steer/new_discussion/blocked），视图只按 mode 渲染；单测覆盖接管/显式新讨论/歧义/steer/blocked。
  - 组件职责单一化：新增 `AgentRunAnswerPanel`（底部回答模式）与 `AuthorQuestionRecord`（消息流只读记录）；`AuthorQuestionReply` 回归纯作答组件（移除 readOnly 形态补丁，问题文本下沉）。
  - Pencil：新增 `46§9.7-answer-mode (EU5Qh)` 与 `46§9.7-question-record (xBdER)` 两帧（Draft）。
- **重构（后端，`d6513362`）**：`AgentRunServer.submit_author_question_reply/4` 显式入口替代 steer map 隐式重载（`%{author_question_reply: request}`）；删除 B31 CP1 遗留 4 元组 map 兼容分支；`steer_submission/4` 限文本（`when is_binary`）——作者输入种类在两端显式表达。
- **验证**：前端 typecheck/lint 绿、全量 **744/744**、设计追溯 **28 通过 / 0 警告 / 0 失败**；后端全量 **3057 tests / 0 failures**、credo 0 issues、module-size 通过、xref 无环、arch 通过；已推送（`d6513362` + 设计帧提交）。
- **后续**：native-runner 适配新回答面板 AX 定位 + A3b 复验（同 run 回答 → 多回合 → 自动维护链路）。

### A3b 当时判断记录（2026-11-04，失败归因已纠正）

> 本节保留当时过程，不能作为当前归因或收口结论；原始响应证明与本节“参数被拒绝”的判断不符，当前结论见末节「A3b 失败归因纠正」。

- **「等待即回答」交互重构后**（§下）回答真实走 `author_choice` → 同一 run 恢复，不再起新 run。3 次 smoke 验证：
  - **smoke6（选项A，HEAD 3be617c3）**：点击选项A → `run_resumed` + `plan_adjusted`；同 run `user_turns=2`、无新 run；provider 1→3（usage 越线）；随后 `run_failed`（iq3_s 执行失败）。
  - **smoke7（选项B）**：同 run 2 作者回合 ✓；继续后 `run_failed`。
  - **smoke8（FREE_TEXT「按A线推进，但先只写一段验证」）**：回答成功、**同 run 2 作者回合 ✓、无 `run_failed`**；但 tool_calls=2、**observations=0**、validation_results=2（iq3_s 的 tool_call 两次都被契约校验拒绝）→ 更早回合交换 <K=4 → `checkpoint_created=0`、细条不可见（**不触发=正确产品语义**）；全类别扫描 hits=0。
- **判定**：**C1（真实压力）成立**；**C1b（同 run ≥2 作者回合）在新交互下已可构造 ✓**；**C1c（更早回合 >4 交换）受 iq3_s 执行质量限制不可满足**（回答后 tool_call 契约失败率高、observations=0，交换无法增长；run 无法正常完成）。**A3b 仍如实未闭环（受真实模型执行质量限制）**——不伪造、不注入、不调 K/窗口；自动维护触发链路由 T1–T12 单测覆盖。
- **附带成果**：「等待即回答」交互经真实批次验证生效（回答=同 run 恢复、无新 run、`user_turns=2`），A3b 唯一的模型侧缺口不再是交互语义。
- **证据**：`artifacts/b71-native/a3b-smoke-cp4b-auto-maint-a3b-smoke{6,7,8}/`（driver-log、截图、DB transcript、validation 失败、usage 越线）；恢复指引 `artifacts/b71-resume/auto-maintenance-a3-recovery-notes.md` §6.5。
- **提交**：`fdbacccc`/`2e5bd4dd`/`e8fd6840`/`204cc939`/`2d2b0d9a`（驱动适配与选项/文本入口）。

### 已提交子运行启动事实交接（2026-11-04 接续复核）

- **当前基线**：HEAD `7698f162`，工作区仅 `frontend/src/components/WorkspaceChat.tsx` 有作者未提交改动，保留不动。中断前旧代码与任务计划已被后续提交推进，不能按旧上下文重复实施。bridge已核无遗留活动job；本次重新派发的是当前事实对账与已复现缺口。
- **真实来源**：`b71-authoring-confirmation-tauri-native-cp4b-confirmation-01k2-confirm-ax-full` 的 child `run_mw0ybrf6_1g`：DB有 `run_started(1)`、`tool_started(2)`、`tool_completed(15)`，真实 WS 仅 `artifact_created(17)`、`run_completed(19)`。当前 `AgentRunServer.init` 的 committed 分支从空 events/序号0/defer_delivery=true 开始，而 Admission 已另外提交初始事件。证据 `artifacts/b71-resume/leader-committed-startup-real-source-20261104.json`。这是生产者交接遗漏，不由前端补拉/补猜或更宽校验解决。
- **Contract**：VS-00L §16.8/§16.10/§16.14、既有 AgentEvent 与 AgentRun 结果事务。启动事实单一生成、提交后发布，再由同一事实继续执行。
- **Invariant**：内存与持久事件 ID/序号/内容同源；已提交启动事件恰一次发布；工具/Provider进度不被遗留 defer 压住；结果事务仍先提交后广播；作者动作、候选字节与实际预算不变。
- **Boundary / Consumer**：application 的 startup fact factory、Admission、AgentRunService/Server/Persistence；consumer为现役Channel事件流与恢复/回放。前端、Provider adapter、领域规则、持久冲突处置及页面判据不改。
- **Proof**：真实作者动作受理入口，在首个模型响应返回前验证已收到与持久row同源的启动/工具事件；事件序号不重用、非stream内存/DB一致、重复动作不重启；普通run/质量修订/确认交接回归与完整后端/不变量。旧批次只读，不补写旧WS。
- **Acceptance Driver**：复用当前确认原生场景验证新的实际事件链；验收应另行预注册且在源码静止后执行。产品验收感知逻辑 no。本次不将历史C1–C11 PASS当新事件链证明。
- **Exploration**：不物化新作品要素、不改变模型作品知识供给；只恢复既有运行事实的持续发布，原Request IR/canonical/used refs保持。
- **交付**：worker `b2d787ff` 实现，leader 独立真实 Channel/receipt 回归 5/0；`8930c432` 已提交并进入共享远端。该单元完整后端当时 3063/0，报告 `artifacts/b71-resume/worker-committed-startup-handoff-20261104.md`；不替代后续 HEAD 的整体验证。用户已确认其他会话结束，后续统一接续。

### A3b 失败归因纠正（2026-11-04，原始证据优先）

- 6301e69a审计终态；leader又独立读取smoke6/7/8的只读SQLite与canonical validation，复核文件 `artifacts/b71-resume/leader-a3b-failure-classification-20261104.json`。旧批次和旧报告不回写，本节纠正此前“回答后工具契约失败率高、模型无法产生有效交换”的当前结论。
- **smoke6**：首次ask_author参数非法，随后同调用原参数与失败反馈进入下一真实请求，模型已纠正；回答后的judgment_decision为passed。**smoke7**：两条已捕获调用均passed。两者最终执行步为0，失败发生在应用 `pending_artifact_invalid/incomplete_scope`，不能归为回答后的schema违约。
- **smoke8**：两条已捕获调用均passed，无run_failed；结束时run仍running、第三次调用未取到完整响应，批次因 `native_evidence_verification_failed` 结束。不能把未完成响应写成“两次被校验拒绝”。
- **读侧口径**：driver统计顶层message.tool_calls，但canonical的真实位置是blocks；原complete_exchanges=0不作证明。按产品口径离线重算更早回合完整交换为2/1/1，仍不足K=4。因此这些样本未触发维护的事实保留，但“模型能力导致不可构造”尚未被证明。
- **下一步取源边界**：应用提示要求模型在dialogue_goal表达修改范围，实际授权只从run.goal.text（回答后为选项标签/答案）读取。先梳理原任务、作者回答、当前目标与授权范围的真实来源，不能改为信任模型自述范围，也不能通过调K/窗口凑触发。新answer来源标记提交晚于smoke8，旧批次不代签其持久恢复效果。
- **完整证据审计**：`artifacts/b71-resume/closure-audit-20261104.md/json` 确认 Responses 原生投影/SSE、G6、真实流式/取消和确认失败分支仍缺证。需纠正审计范围：ADR-0033 §10.2 与 VS-00L §14 的 G8 冻结的是离线恢复事实及不调模型，自动重启执行没有由此获准；不能把“未证明自动执行”扩写为必须新增自动执行。恢复的权限与当前作者动作仍按既有契约处理。

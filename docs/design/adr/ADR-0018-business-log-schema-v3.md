# ADR-0018：业务日志 Schema v3

- 状态：Accepted
- 日期：2026-05-11
- 来源文档：
  - `../06-memory-context-and-trace.md`（trace 与 audit 分层）
  - `../00d-runtime-architecture.md`（运行时控制面 / 横切层）
  - `../../engineering/quality-gates.md`（工程门禁层）
  - 已有实现：`apps/novel_telemetry/lib/novel_telemetry/llm_log.ex`、`apps/novel_persistence/lib/novel_persistence/trace_repository.ex`
- 影响范围：Logger / Observability / Audit / Slice
- 相关不变量：`00c` §7 #1、#5、#9、#13（不变量本身不依赖日志，但日志是它们出问题时的回溯通道）
- 首个证明 slice：VS-10 Observability Spine
- 取代：无
- 取代者：无

---

## 背景

v3 已有两条结构化事实链：
- `NovelTelemetry.LLMLog` — Provider HTTP 调用 JSONL（VS-018 引入），按天滚动到 `log/llm-calls/YYYY-MM-DD.jsonl`。
- `DecisionTrace` + `TraceRepository` — 业务决策事实链，写入 SQLite3 `decision_traces` 表，可被 `ReplayService` 重建为 `ReplayReport`。

但 **业务步骤层**（Planner.form_frame、ContextAssembler、Orchestrator、Toolbox.execute、AdoptionBoundary、BehaviorState、ReplayService 自身、TaskRunner、Channel handler）当前只有 ~20 处零散 `Logger.warning`，无结构化字段、无关联键、无统一命名空间。

出现问题时回溯需要跨 Phoenix 控制台日志 + `log/llm-calls/*.jsonl` + SQLite `decision_traces` 三源 grep，没有共同的 `turn_id / workspace_id` 关联键。

LLMLog 与 DecisionTrace 不能替代业务日志：
- LLMLog 只覆盖 HTTP 层，看不到"为什么没有调 LLM"。
- DecisionTrace 是审计事实链，命中失败、HTTP 重试、persistence 写失败等"过程信号"不在其语义里。

## 决策范围

本 ADR 冻结业务日志的最小 schema、命名规则、输出后端，使三源（业务日志 / LLM 日志 / 决策 trace）能基于共同的 `turn_id` 串成完整回溯。

### 1. 关联键协议

每条业务日志**必须**包含的关联键（缺失即视为 schema 违规）：

| 键 | 来源 | 用途 |
|---|---|---|
| `event` | 模块定义 | 点状命名（见 §3）|
| `outcome` | 模块定义 | `ok` \| `error` \| `skipped` \| `degraded` |
| `duration_ms` | 模块测量 | 步骤耗时（无意义时填 `0`）|
| `timestamp` | Logger 自动 | ISO-8601 UTC |

**应当**包含的关联键（取决于上下文，缺失允许）：

| 键 | 来源 |
|---|---|
| `workspace_id` | Logger.metadata（入口写入）|
| `work_id` | Logger.metadata |
| `turn_id` | Logger.metadata |
| `frame_id` | Logger.metadata（form_frame 之后）|
| `behavior_id` | Logger.metadata（behavior 打开后）|
| `decision_id` | Logger.metadata（orchestrator decision 之后）|
| `tool_request_id` | Logger.metadata（dispatch 之后）|

**可选**字段：`reason_code`、`outcome_detail`、`subject_ref`、`count`、自定义业务字段。

### 2. metadata 透传协议

- `NovelTelemetry.LogContext.put_turn(workspace_id, work_id, turn_id)` 在 `DialogueGateway.handle_input` 入口调用；
- 后续每个模块进入前自然继承父进程 metadata；
- 跨 `Task.async_nolink` / `Task.async` 边界时 **必须显式** 把 metadata 透传到子进程（`NovelTelemetry.LogContext.snapshot/0` + `LogContext.restore/1`）。

进程崩溃时 metadata 自动丢失，无需手动清理。

### 3. 事件命名空间

形式：`<module>.<step>.<phase>`

- `<module>`：`planner` / `context` / `orchestrator` / `toolbox` / `adoption` / `behavior` / `replay` / `task_runner` / `channel` / `provider` / `ledger`（ADR-0026 扩员：`ledger.update.*` / `ledger.reconcile.*`，携带 turn_id/work_id）
- `<step>`：模块内步骤的小写下划线名（如 `form_frame`、`evaluate`、`execute`）
- `<phase>`：`start` / `done` / `error`（仅这三个，不发明新词）

例：
- `planner.form_frame.start`
- `planner.form_frame.done`（带 `frame_id` / `frame_type`）
- `planner.form_frame.error`（带 `reason_code`）
- `toolbox.execute.done`（带 `tool_request_id` / `tool_name` / `tool_outcome`）
- `adoption.evaluate.skipped`（带 `reason_code`）

**禁止**：自由文案字符串拼接（`"[Planner] something happened"` 这种）。

### 4. 输出后端

- **console**（默认）：开发态 + 测试态可读，包含 metadata 但不强制 JSON。
- **JSONL 文件 backend**：生产 / 桌面运行态启用，按天滚动到 `log/app/YYYY-MM-DD.jsonl`，与 `log/llm-calls/` 并列。每行格式：
  ```json
  {"timestamp":"2026-05-11T15:30:00.123Z","level":"info","event":"planner.form_frame.done","workspace_id":"ws-1","turn_id":"turn_1","frame_id":"frame_1","duration_ms":482,"outcome":"ok"}
  ```
  `level` 为必填行字段（B13b BB-10 落地，2026-10-23）：由 phase 唯一决定——`start` / `done` → `info`，`error` → `error`；caller 字段不得覆盖。噪声门禁（§6）据此判定「正常路径 0 error 级」。
- 文件 backend 由 `runtime.exs` 控制，测试态关闭以保持快速。

### 5. 与 LLMLog / DecisionTrace 的关系

| 层 | 写谁 | 包含什么 | 不包含什么 |
|---|---|---|---|
| 业务日志（本 ADR）| `log/app/*.jsonl` + console | 业务步骤的 start/done/error、过程信号、耗时 | LLM 完整请求体 / 持久化决策事实 |
| LLMLog（VS-018）| `log/llm-calls/*.jsonl` | LLM HTTP 请求/响应完整体、token 用量 | 业务步骤 |
| DecisionTrace（VS-06）| SQLite `decision_traces` | 决策事实链（gate order、reason、reasons_passed_through、refs）| 过程信号、retry 中间态 |

**关联键**：三源都使用 `turn_id` 作主关联键；`workspace_id` 作次关联键。LLMLog 当前用 `Process.get(:current_step)` 填 `step`，本 ADR 起改为读 `Logger.metadata[:turn_id]`。

### 6. 性能与噪声约束

- INFO 日志的写入开销在桌面单机场景可忽略。
- **行数预算（2026-10-23 B13b BB-10 修订，作者拍板方案 A，取代原「单 turn ≤30 行」）**：
  统计口径 = **base turn** 聚合——用户 turn 的 `turn_id` 与其派生的 AgentRun step turn
  （`<turn_id>:agent:N`）的全部业务日志行；排除 UI 读取（`channel.get_*`）、join /
  work_session / slice_verify / 伪 turn 等非业务行。**正常路径 ≤45 行，失败恢复路径 ≤60 行**。
  依据：300 个真实 turn 实测 p50=7 / p90=21 / p95=28 / p99=37；正常路径 max=42、
  失败恢复路径 max=56（p1 导出 38、judgment-plan-multi-step 42、b17 失败路径 56）。
- **级别约束**：失败路径允许 `error` 级；**正常路径不允许 warning/error 级**（warning 留给
  真正需要关注的异常）。机器化闭环：
  - 静态检查 `scripts/check_log_noise.sh`（CI）扫生产 lib 的 `Logger.warning`；allowlist
    为既有 17 处 provider 适配器 unknown-error 分支，新增须显式豁免并说明理由。
  - Tauri verifier 通用断言按 base turn 计数：正常路径 0 error 级 + 行数 ≤45；失败恢复
    路径行数 ≤60；结果写入 `summary.json` 的 `log_noise` 供场景 manifest 断言引用。

## 非目标

- 不冻结日志远程聚合方案（ELK / Loki / OpenTelemetry）。
- 不冻结 PII 脱敏（v3 桌面单机用户即作者本人，敏感数据语义不存在；上云时再单独 ADR）。
- 不冻结日志查询 UI；命令行 `jq` + shell 工具即可。
- 不替代 LLMLog 或 DecisionTrace；三者并列。
- 不冻结指标 / metrics（Logger 不解决统计聚合）。
- 不强制采样 / 限流；桌面单机 QPS 极低。

## 考虑过的方案

### A. 只增强 LLMLog，不另做业务日志

驳回：LLMLog 语义是 HTTP 层事实，把 Planner / Orchestrator 步骤塞进去会破坏 LLMLog 的现有用途（"我想看那次 LLM 实际请求体"）。

### B. 把业务过程信号写进 DecisionTrace

驳回：DecisionTrace 是 ADR-0013 冻结的审计事实链，加 retry 中间态、persistence 失败等会污染语义，且会让 ReplayReport 变形。

### C. 直接上 OpenTelemetry

驳回：v3 桌面单机，引入 collector / exporter / 后端是过度建设。本 ADR §4 文件 JSONL 已经够用，将来切云端时升级到 OTLP 是增量动作，本 ADR 不阻塞那个未来。

### D. 不冻结 schema，让各模块自由 `Logger.info`

驳回：原状态。问题是命名混乱（`[Planner]` / `[DialogueGateway]` 风格各异）+ 字段不齐 + 缺关联键，回溯成本不可接受。

## 决策结果

采纳上述协议，由 VS-10 Observability Spine 作为首个证明 slice 落地：

1. `NovelTelemetry.LogContext`：入口 metadata 注入 + 跨进程 snapshot/restore。
2. 每个业务模块按 §3 命名加 start/done/error。
3. JSONL 文件 backend 按 §4 启用，与 LLMLog 并列。
4. LLMLog 改为读 `Logger.metadata[:turn_id]`，保持向后兼容。
5. `scripts/grep_turn.sh` 跨三源拉同一 turn 的所有事件。

## 后续工作

- VS-10 落地后回写本 ADR 的"首个证明 slice"为 done。
- 远程聚合 / 采样 / PII 上云时另发 ADR。
- 指标聚合（如 P95 latency）若需要，另发 ADR-0019 metrics。

## 2026-11-08 迁移说明

ADR-0034（可观测性运行时独立 app）把日志运行时从 `novel_common` 迁到
`novel_telemetry`；本 ADR 的语义不变，模块名与实现路径随之更新（历史记录保留）。

## enforced_by

- apps/novel_telemetry/lib/novel_telemetry/log_emit.ex
- apps/novel_telemetry/lib/novel_telemetry/log_context.ex
- apps/novel_telemetry/lib/novel_telemetry/llm_log.ex
- apps/novel_telemetry/test/novel_telemetry/log_emit_test.exs
- apps/novel_telemetry/test/novel_telemetry/log_context_test.exs
- apps/novel_web/lib/novel_web/channels/workspace_channel.ex
- apps/novel_web/test/novel_web/channels/workspace_channel_logging_test.exs
- scripts/check_log_noise.sh
- scripts/tauri_slice_verify.sh
- quality/acceptance/scenarios/ua01-agent-run-failed-log-join.yml
- quality/acceptance/scenarios/b71-first-consumer.yml
- quality/acceptance/scenarios/q3d-message-delivery-recovery.yml
- quality/acceptance/scenarios/wr01-chapter-mission-before-prose.yml
- pending: 原native-tauri-verifier.mjs（2c34c706前版保留）旧通用验证器移除；现原生驱动承接日志关联义务，原完整矩阵按实际场景核证。
- pending: 原native-tauri-verifier.test.mjs（2c34c706前版保留）旧驱动专属测试退役；有效日志关联和脱敏义务不因驱动删除而消失。
- pending: 原vs10-observability-spine.yml（2c34c706前版保留）现桌面真实追溯、应用日志关联、不暴露原始请求的完整证据待核。
- pending: 原p1-chapter-adoption-reading.yml（2c34c706前版保留）已采纳正文进入阅读投影、字数及日志来源关联待现读写链核证。
- pending: 原judgment-explore-chapter-plan.yml（2c34c706前版保留）判断先于探索、设计态章计划与回复出处引用需现探索专项证据，通用观察绑定不代签。
- pending: 原q3d-author-registration-guards.yml（2c34c706前版保留）作者原文登记身份、失败恢复及零创作派发的日志对应尚欠完整原生证据。
- scripts/grep_turn.sh

## enforcement_gaps

（当前没有未裁决的 enforcement gap；原 gap 的裁决与后续动作见下。）

### B13b 裁决（2026-10-22）

- 【修复-本批】§6 噪声约束仍无自动校验/验收断言（`scripts/grep_turn.sh` 仅展示；`vs10-observability-spine` manifest 无行数/级别断言；生产 lib 当前 0 处 `Logger.warning` 但无防回归门禁）。本批：(1) 新增 `scripts/check_log_noise.sh` 静态扫生产 lib 的 warning 级日志并挂 CI；(2) 在已绿 Tauri 场景 verifier 读 app-log.json 断言单 turn 业务日志 ≤30 行、正常路径无 error/warning 事件；(3) 更新对应 manifest data 断言并复跑生成 summary 证据。落地后本 gap 删除。

### B13B-DEFERRED-CLOSURE 落地（2026-10-23，作者拍板方案 A）

- ✅ **关闭** §6 噪声约束无机器门禁的 gap（口径按 300 turn 实测修订）：
  - §6 行数预算改为 **正常路径 ≤45 行 / 失败恢复路径 ≤60 行**，并冻结 base turn 聚合口径
    （父 turn + `<turn>:agent:N` step turn；排除 UI 读取/join/work_session/slice_verify/伪 turn）。
  - §4 JSONL 行新增必填 `level`（`start`/`done`→`info`、`error`→`error`），`LogEmit` additive 落地。
  - 静态门禁 `scripts/check_log_noise.sh`：生产 lib `Logger.warning` allowlist 17 处
    （provider 适配器 unknown-error 分支），新增 warning exit 1；CI `backend` job 已登记。
  - Tauri verifier 通用断言 `evaluateAppLogNoise`（`frontend/slice-verify/native-tauri-verifier.mjs`）：
    正常路径 0 error 级 + ≤45 行、失败恢复路径 ≤60 行；`summary.json.log_noise` 落证据；
    未归属 turn 的 error 记录（既有 `agent_run.run_failed` 缺 turn_id 观测缺口）使整场景按
    失败恢复路径兜底，不误伤真实失败场景。
  - 单测：`apps/novel_common/test/novel_common/log_emit_test.exs` + verifier 噪声断言用例。
  - 执行记录与真实场景复跑见 `tasks/slices/B13B-adr-enforcement-reconciliation.md` §11.4。
  - 诚实边界：`agent_run.run_failed` 的 app-log 记录仍缺 `turn_id`（既有观测缺口，不属本批；
    噪声门禁用整场景兜底规避误判），登记为后续可观测性债。

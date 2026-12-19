# UA-01 — 统一 AgentRun 循环与可打断创作对话流 Contract Pack

> **2026-12-03 B87 R08 U3-E 现役解释入口**：本 pack 的真实运行、事件、预算、授权、打断和恢复合同保留；§0 及下文 UA/ADR-0023 checkpoint、旧角色 profile/机械语义 cursor、固定调用数与旧验收名称描述历史基线，不再提供现役执行规则。主链以 [VS-00M §2](VS-00M-model-interaction-request-response-contract-pack.md)、[07 §2.5](../07-workbench-ui-contract.md#25-统一主-agent-产品交互2026-12-02作者确认-u3) 的已裁决边界为准：普通作者目标进入同一 judgment_loop_v1，主 Agent 自主选择读取、规划、原生创作、修订、回复或停等；同一主 System，实际接收/拒收、目标版本与交付事实驱动后续行动。合法的工具确认、全书审读、事实盘点仍有独立权限/事务义务，不是旧语义角色接管。现 AgentTaskProfileRegistry 仅持有 profile_id 和 allowed_tools，MicroPlan 仍核白名单及真实执行门；不从 profile 元数据决定完成、停等、预算或恢复资格，不用固定策略名冒充真实执行证据。预算与恢复策略来自现 AgentRunBudget、AgentRun、明确作者提交/后续授权及持久 checkpoint。`profile_snapshot` 只记录工具授权目录事实，真实运行由 run/step/event refs 回查，不改写旧 trace。原生验收以现注册场景及 R08 同源证据为准；本注不代签 R08/U4 或提前启动 B89/B91 其余范围。

> **2026-12-01 B87 统一 Agent 前向裁决**：本 pack 的运行状态、权限、预算、真实步骤、事件、打断/恢复合同继续有效；按 [VS-00M §2.1–2.2](VS-00M-model-interaction-request-response-contract-pack.md)，语义推进不再以 profile 切换和机械计划 cursor 为目标。U1-A 退役普通查档的 `readonly_batch_context_v1`，以主循环已有 `archive_read` 与合法只读计划承接；下文旧 profile 的历史证据不再构成现役入口要求。独立审读、采纳与运行门禁不因此取消。

> **2026-10-24 联合修订已接受**：作者确认“确定 开工”，接受 B26/B27 联合设计及 ADR-0001 普通回复来源修订，并授权共享入口实现与验证。下文历史“待 Accepted / 本轮只改文档”描述保留当时语境，不再构成本次实施阻塞；实现和验收仍按各 slice 逐项留证。

> **2026-10-31 迁移注记（ADR-0033 / VS-00L）**：本文冻结的 AgentRun/AgentPlan/AgentStep/AgentObservation/AgentEvent 语义与工具/终态契约继续有效；其“单调用共享入口”的承载形态（一次调用完成判断+执行）在 B71 CP2–CP3 迁移为 run 内原生多轮投影。迁移期间两套载体不得同时被当成目标协议，旧单调用路径的行为证据只读保留；迁移映射见 `VS-00L` §8。

> 状态：UA-CP0 至 UA-CP6 已落地；ADR-0023 CP1 已把普通 `conversation_turn_v1` 从 observation-led next-step planner loop 迁到「模型起草一次 AgentPlan + 机械推进」：profile routing 后目标 profile 起草包含 `context_assemble`、`dialogue_frame`、`strategy_gate`、`response_finalize` 的 per-run AgentPlan，后续按计划机械执行结构步并由完成条件收束；当前 focused/runtime 证据记录 direct path 2 provider calls，routed 验收口径为 4 steps / 0 tool / 3 provider calls，并证明 author_reasoning/conversation provider activity 可见。正文草稿 profile 在旧 observation-led proof 之后已进入 ADR-0023 CP1 首批计划驱动过渡态：`prose_drafting_with_quality_v1` 起草包含 context/prose_writing 的 per-run AgentPlan，context 后按计划机械推进到 `prose_writing`，工具 step 仍重新构造单动作 MicroPlan 并经过 Orchestrator gate，writer/evaluator ProviderExecution activity 继续进入 UI usage 轨迹；focused direct path 记录 2 steps / 1 tool / 3 provider calls，routed 验收口径为 2 steps / 1 tool / 4 provider calls。章节大纲、角色演化、世界设定、角色设计与修订 profile 已在 ADR-0023 CP3 checkpoint 迁到 model-drafted AgentPlan + mechanical cursor；章节大纲/角色演化/世界设定 routed 验收口径均为 2 steps / 1 tool / 3 provider calls，角色设计 routed 验收口径为 2 steps / 2 tool / 3 provider calls，修订 author_action 验收口径为 4 steps / 1 tool / 2 provider calls；world-building 两条真实 Tauri 分别保持 `foreshadowing_seed` / `style_rule_seed`，且 profile selection 因果由 `profile_routing_v1` 到 `world_building_with_context_v1` 的 state transition 与 final TurnResult profile 证明，当前 UI 不再声称展示旧 profile/path 字段。provider progress 与 readonly batch 也已在 ADR-0023 CP3 迁到 model-drafted AgentPlan + mechanical cursor：`agent-provider-streaming-progress` 证明 `provider_complete` 单步计划、3 条 author-safe progress 事件和 3 provider calls；`agent-readonly-batch-profile` 证明两步 `readonly_batch` 计划、4 项只读读取、4 tool calls 和 2 provider calls；`agent-provider-cancel-honest-boundary` 回归证明取消边界仍终态 `cancelled`。生产 `AgentRunSequentialPlanner` 已删除，现存 profile 的 `steps/1` 仅作为拒绝旧入口的 `no_return()` guard。UA-CP5 durable AgentRun + LongRunTask 已通过 backend restart 恢复验收；UA-CP6 provider progress / ProviderExecution cancel / readonly batch 已通过真实 Tauri 验收；自然语言 steering 已通过 `agent-natural-language-steer` 真实 Tauri 验收，章节大纲 profile 已通过 `agent-plot-outline-with-context` 真实 Tauri 验收，角色演化 profile 已通过 `agent-character-evolution-with-context` 真实 Tauri 验收，世界设定 profile 已通过 `agent-world-building-with-context` 与 `agent-world-building-style-rule-with-context` 真实 Tauri 验收，角色设计 profile 已通过 `agent-bounded-roster-to-character-design` / `ua01-agent-bounded-roster-to-character-design` / `agent-provider-call-budget` 真实 Tauri 验收，修订 profile 已通过 `p1-prose-revision-candidate` / `agent-revision-orchestrator-boundary` / `agent-replay-no-provider` 真实 Tauri 验收。已迁移 profile 由 AgentPlan mechanical cursor 推进，创作 act step 仍重新经过 MicroPlan / `ExecutionOrchestrator` gate。provider execution stream 统一架构已推进到 CP4D/CP5/CP6 对话主链活动投影与恢复：`agent-provider-execution-stream-unified` 真实 Tauri 证明普通 `conversation_turn_v1` 的 ProviderRun / ProviderEvent / ProviderOutput success facts 进入 developer telemetry，且 provider purposes 覆盖 author_reasoning / conversation；同一场景现在还证明 adapter 会在同一 execution stream 内投影 request_prepared / request_dispatched / provider_chunk / response_received 中间进展，其中 chunk payload 只携带序号、片段长度和累计长度，不携带 raw text delta。OpenAI-compatible vendor family、DeepSeek、LM Studio 与 Anthropic 已在同一 ProviderExecution runtime 内接入 wire-level SSE adapter：adapter `execute/5` 发送 `stream: true`，解析 SSE data frames，chunk 只投影为 redacted telemetry metadata，最终文本仍只在 terminal ProviderOutput 物化。`Provider.CancellationToken` 已接入同一 runtime：AgentRun cancel 请求 `provider_execution_cancel`，SSE adapter 停止继续读取并物化 `cancel_requested` / `cancelled` ProviderExecution facts。`Provider.Execution` public dependency 不接受裸函数，内部 final-result callback 字段已从 `complete_fn` 收口为 `result_fn`。`agent-provider-execution-error-author-safe` 证明 provider_error facts 也进入 developer telemetry，并收束为安全 TurnResult；`agent-provider-execution-activity-restored` 证明刷新/恢复后 transcript 只保留 AgentRun summary，作者展开同一 assistant 工作详情时通过 scoped AgentRun activity API 按 work/session/turn 异步读取同一批 developer telemetry 与 ProviderRun usage/event/output summary facts。ProviderRun 同一对话流 replay UI 已通过 fresh Tauri：事件序列、输出摘要和 no-provider-recall boundary 从 persisted facts 展示。当前 live provider matrix 只覆盖本地 LM Studio 与 DeepSeek；LM Studio 已有真实 Tauri + HTTP log 证据，DeepSeek 入口因当前 shell 缺 key 标记凭据阻塞，其他供应商等待用户提供 key 后再进入 CP。仍不能以历史 CP6 checkpoint progress、chunk metadata CP 或旧 `complete` 体系冒充 live vendor 真实矩阵已完成。
> ADR-0023 CP2 的 D1-D4、D6-D7 偏离信号、无偏离直通与 steer budget 当前证据（D5 见 B20 修订）：已迁移的 `conversation_turn_v1` 与 `prose_drafting_with_quality_v1` 在 AgentPlan cursor 走完但 profile 完成条件未成立、工具失败、质量行动、gate deny/require_confirmation、预算不足（B20 后先 `plan_budget_shortfall` 停等）、确定性缺口或作者 steer 时，先检查 `max_replans` 并调用 provider-backed 计划修订器；修订路径产出 `plan_revised`、`plan_version+1` 与 `replan_count=1`，随后继续沿修订后的 AgentPlan 机械推进或等待作者。真实 Tauri 已证明：D1 `agentic-loop-tool-failure-replan`（2 steps / 1 tool / 5 provider calls / 1 replan）、D2 `agentic-loop-quality-deviation-replan`（2 / 1 / 5 / 1，pending candidate TurnResult 但 AgentRun 仍 `awaiting_author`）、D3 `agent-natural-language-steer`（同一 active run 调整目标版本且无第二作者 turn/run；现存 artifact `consumed_replans=0`，2026-11-04 校准：原文“消耗 1 replan”与现存 evidence 不符，steer 走 plan_adjusted 不必然触发计划修订）、D4 `agentic-loop-gate-deviation-replan`（2 / 0 / 3 / 1，writer 未 dispatch）、D5 预算缺口 `agentic-loop-budget-deviation-replan`（规划总账 3 步、执行 1 步、0 tool（作者结构化 `author_limits.max_steps=1`）；TurnResult 提供“下一步/接下来 2 步/剩余全部”，勾选 2 步后 `budget_expanded` selected_steps/2 并恢复同一 run；选中 scope 完成后恢复剩余计划 checkpoint，非 `plan_revised`）、D6 `agentic-loop-plan-replan-reasoning`（4 / 0 / 4 / 1）与 D7 `agentic-loop-deterministic-gap-replan`（2 / 0 / 3 / 1，`tool_completed_event_count=0`、`log_toolbox_execute_count=0`）。`agentic-loop-no-deviation-direct` 已证明普通 conversation 初始计划完整、无 `plan_revised`、`consumed_replans=0`。ADR-0023 CP3 已把 `plot_outline_with_context_v1`、`character_evolution_with_context_v1`、`world_building_with_context_v1`、`provider_progress_v1`、`readonly_batch_context_v1`、`character_design_with_context_v1` 与 `prose_revision_from_findings_v1` 迁到 model-drafted AgentPlan + mechanical cursor，并由真实 Tauri `agent-plot-outline-with-context`、`agent-character-evolution-with-context`、`agent-world-building-with-context`、`agent-world-building-style-rule-with-context`、`agent-provider-streaming-progress`、`agent-readonly-batch-profile`、`agent-bounded-roster-to-character-design`、`ua01-agent-bounded-roster-to-character-design`、`agent-provider-call-budget`、`p1-prose-revision-candidate`、`agent-revision-orchestrator-boundary` 与 `agent-replay-no-provider` 证明。ADR-0023 CP4 已把 AgentPlan draft/revision 从 JSON tail 迁到 provider-native tool calls：`AgenticPlanDraftPlanner` 只接受 `agent_plan_draft` / `agent_plan_revision` tool call arguments；`agent-plan-native-tool-calling-protocol` 真实 Tauri 证明 activity summary 暴露 native tool-call count/name 且不泄漏 arguments。
>
> 角色：冻结 UA-CP1 至 UA-CP6 需要消费的 AgentRun / AgentPlan / AgentStep / AgentObservation / AgentEvent contract，以及 bounded/durable runtime、事件流、打断语义、角色/正文/大纲/角色演化 profile 和 durable resume 的验收边界。
>
> 上游：`VS-01-execution-authority-contract-pack.md`、`VS-02-tool-provenance-contract-pack.md`、`VS-06-replay-surface-contract-pack.md`、`VS-00E-prose-execution-quality-contract-pack.md`、ADR-0001 至 ADR-0021。

---

## 0. UA/ADR-0023 历史实施基线（现役解释见文件顶部）

已存在并必须复用：

- 每个作者 turn 的 primary `DialogueFrame`。
- Planner 输出 `MicroPlan`，且不能批准自己的建议。
- `ExecutionOrchestrator` 是工具执行唯一裁决边界。
- 每个工具调用都有 `ToolRequest` / `ToolResult`，工具结果默认不是作品事实。
- 创作产物默认 `TentativeArtifactSet`，采纳必须走既有 adoption boundary。
- replay 默认不重新调用 provider。
- VS-00E 已落地 `ProseExecutionBrief`、`QualityFinding`、writer/evaluator/revision provider call refs 和 revision Orchestrator 边界；UA-CP0 已把 revision 工具执行重新接回 Orchestrator + 授权执行边界。

已落地（UA-CP1 至 UA-CP6）：

- `NovelDomain.AgentRun` / `AgentPlan` / `AgentStep` / `AgentObservation` / `AgentNextStepDecision` / `AgentRunPolicy`、`NovelCommon.Contracts.AgentEvent` 与 `NovelAgent.AgentTaskProfileRegistry`。
- supervised bounded runtime：`NovelApplication.AgentRunRegistry`、`AgentRunSupervisor`、`AgentStepTaskSupervisor`、`AgentRunServer`、`AgentRunService`。
- `agent_run_start` primary MicroPlan action 与 `allow_agent_run` 裁决；run 内部 step 仍逐步生成单动作 MicroPlan 并重新经过 `ExecutionOrchestrator`。
- Channel 快速 ack、`agent_event`、`agent_run_state`、`agent_command`（pause/resume/cancel/steer）协议，以及前端 AgentRun 活动面板。当前真实页面控制已覆盖 pause/resume/cancel/steer；steer 既可由可见“调整方向”输入框提交，也可在 active AgentRun 期间由主聊天输入框自然语言提交，后端 ack 后广播 `plan_adjusted` 与新版 `agent_run_state`。主输入 steer 不创建第二个后端 `user_message` / 作者 turn / run，但前端必须把作者补充文本作为本地作者消息锚在同一 active run 的结构工作态之前。
- `NovelPersistence.AgentRunLog` 与最小持久化表 `agent_runs` / `agent_run_steps` / `agent_events` 已落地；runtime 写入 run/step/event 审计记录，`agent_events` 按 `(run_id, sequence)` 唯一，持久化 payload 会剥离 nested `turn_result`。
- 首个真实切面：复合作者请求触发 bounded run，依次执行 `character_roster` observation 与消费该 observation 的 `character_design` step，输出 tentative `character_seed`，未采纳不写生产角色档案。
- 真实 Tauri 验收入口：`ua01-agent-bounded-roster-to-character-design` 及 `agent-*` 场景，证据目录 `artifacts/slice-verify/<scenario-id>-tauri/`。

CP4 已把正文主链迁入 AgentRun lifecycle；ADR-0023 CP3 后，`prose_revision_from_findings_v1` 已继续迁到 model-drafted AgentPlan + mechanical cursor：一次计划起草给出 `revision_prepare`、`revision_plan`、`prose_writing`、`revision_finalize` 四步，`revision_plan` step 仍重建 revision MicroPlan 并经过 Orchestrator gate，`prose_writing` step 生成 sibling tentative revision candidate，finalize 汇总给作者确认。当前实现保留 revision provider call ref、原稿/修订稿 sibling tentative 边界与 replay no-provider policy；计划起草与 revision writer 都进入 consumed provider budget，author_action 真实 Tauri 口径为 4 steps / 1 tool / 2 provider calls。`prose_drafting_with_quality_v1` 已从旧 observation-led next-step loop 继续迁到 ADR-0023 CP1 计划驱动过渡态：model-drafted AgentPlan 先给出 context/prose_writing 两步，runtime 机械执行 context 后推进到 `prose_writing`；工具 step 仍为单动作 MicroPlan → Orchestrator gate → writer/evaluator provider calls → quality/artifact observations → completion decision。当前实现保留 writer/evaluator provider call refs 与 UI usage/activity 轨迹，direct focused path 记录 2 steps / 1 tool / 3 provider calls，routed 验收口径为 2 steps / 1 tool / 4 provider calls。正文以外更多创作 profile 已从固定 workflow 纯化为真正 loop：`plot_outline_with_context_v1`、`character_evolution_with_context_v1`、`world_building_with_context_v1` 与 `character_design_with_context_v1` 已进一步迁到 model-drafted AgentPlan + mechanical cursor，计划一次性包含只读上下文/阵容读取与目标创作工具步，工具 step 重新构造单动作 MicroPlan 并经过 Orchestrator gate，最终分别生成 tentative `outline_draft` / `character_evolution_seed` / 世界设定类草稿 / `character_seed`；world-building 继续通过原始 `author_goal_text` 约束 artifact type 判定，真实 Tauri 已证明 `foreshadowing_seed` 与 `style_rule_seed` 两条分支均保持 2 steps / 1 tool / 3 provider calls，角色设计保持 2 steps / 2 tool / 3 provider calls。上述产物未采纳前均不写作品事实。

CP5 已落地 durable AgentRun + LongRunTask 恢复闭环：durable run 创建 `LongRunTask`，runtime checkpoint 同步 run state / completed step refs / budget / pending artifacts；Channel join 可重新绑定 live runtime sink，或在 backend restart 后从 checkpoint 广播 author-safe `run_resumed` 与 `agent_run_state`，stale snapshot 进入 `awaiting_author` 而不是静默继续。当前 durable checkpoint contract 为 v2：除 run/checkpoint 自身版本外，启动时的 `work_revision`、`target_revision_ref`、`target_revision` 可作为事实锚点写入 `authority_scope` 与 `checkpoint_data.agent_run`。stale reason 必须进入 `checkpoint_data.stale_reason` 与 run `failure_ref`，当前区分 `goal_version_mismatch`、`checkpoint_goal_version_mismatch`、`checkpoint_version_missing`、`checkpoint_version_mismatch`、`session_ref_mismatch`、`work_ref_mismatch`、`work_revision_mismatch`、`target_revision_mismatch`、`target_ref_missing`、`durable_runtime_not_live`、`forced_stale_recovery`。CP6 已补 provider progress、ProviderExecution cancel 边界和只读 batch：它证明 author-safe progress、同一 ProviderExecution 取消状态和 read-only batch profile。

## 1. AgentRun

`AgentRun` 是一个作者 turn 下的受限执行会话，不是新的作者 turn，也不替代 `DialogueFrame`。

最小字段：

```yaml
run_id: run_xxx
run_mode: bounded
workspace_id: ws_xxx
work_id: work_xxx
session_id: session_xxx
parent_turn_ref: turn_xxx
origin_frame_ref: frame_xxx
profile_ref: judgment_loop_v1
goal: { text, version }
status: running
phase: executing
plan: AgentPlanV1
plan_ref: agent_plan_xxx
plan_version: 1
current_step_ref: step_2
completed_step_refs: [step_1]
authority_scope: { production_write: false, allowed_tools: [judgment, world_building, character_design, character_evolution, plot_outline, prose_writing] }
budget: { max_steps: 28, max_tool_calls: 6, max_provider_calls: 33, max_replans: 1, max_pending_artifacts: 3 }
consumed_budget: { steps: 1, execution_steps: 1, tool_calls: 1, provider_calls: 1, replans: 0 }
interrupt_state: { status: none, requested_at: null }
pending_artifact_refs: []
active_behavior_ref: null
long_run_task_ref: null
```

Bounded run 不强制创建 `LongRunTask`。durable run 必须关联 `LongRunTask`；该语义已在 UA-CP5 实现。

## 2. AgentPlan

`AgentPlan` 是作者可理解的执行步骤计划，不是 `MicroPlan` 数组。

当前实现中 `AgentRun.plan_ref` 指向 `AgentPlan.plan_id`（`ap_*`），`agent_run_start` 的 primary `MicroPlan`（`mp_agent_run_*`）只负责启动 run 的一次性 gate，不作为 AgentRun 的 plan 身份。

```yaml
plan_id: ap_xxx
run_ref: run_xxx
version: 1
goal_version: 1
steps:
  - step_id: inspect_roster
    kind: explore
    status: active
    description: 读取当前角色阵容
    success_criteria: [character_roster_observation_exists]
    depends_on: []
	  - step_id: design_character
	    kind: act
	    status: pending
	    description: 设计新的主要反派
	    success_criteria: [tentative_character_seed_exists]
	    target_tool_ref: character_design
	    write_intent: tentative
	    risk_hint: low
	    authoring_intent: null
	    target_chapter: null
	    requested_chapter_raw: null
	    depends_on: [inspect_roster]
stop_conditions:
  - author_interrupt
  - confirmation_required
  - budget_exhausted
  - no_progress
  - goal_satisfied
```

禁止把 `AgentPlan.steps` 直接转成批量 `ToolRequest`。

### 2.1 AgentNextStepDecision 与 next_step_planner

AgentRun runtime 的下一步只能来自 `next_step_planner(run, sequence, snapshot)` 返回的 `AgentNextStepDecision`，不得由调用方传入裸 `steps` 列表启动运行。

`AgentNextStepDecision` 只回答循环下一步状态：

```yaml
decision_id: and_xxx
run_ref: run_xxx
sequence: 2
decision_type: execute_step # execute_step | goal_satisfied | await_author | no_progress
summary: 基于角色阵容继续设计反派
target_tool_ref: character_design
observation_refs: [obs_roster_xxx]
write_intent: tentative
risk_hint: low
confidence: 0.74
reason_codes: [roster_observation_available]
```

该 decision 不是 `MicroPlan`，也不批准工具执行；当 `decision_type=execute_step` 时，后续仍必须在该 AgentStep 内构造单动作 `MicroPlan` 并重新经过 `ExecutionOrchestrator.decide`。ADR-0023 CP1 后，`conversation_turn_v1` 与 `prose_drafting_with_quality_v1` 已由模型起草 per-run `AgentPlan` 再机械推进；ADR-0023 CP3 当前 profile checkpoint 后，`plot_outline_with_context_v1`、`character_evolution_with_context_v1`、`world_building_with_context_v1`、`provider_progress_v1`、`readonly_batch_context_v1`、`character_design_with_context_v1` 与 `prose_revision_from_findings_v1` 也由模型起草 per-run `AgentPlan` 再机械推进。不得恢复 `steps:` 启动参数、`planner || steps` 隐式 fallback，或把 profile `steps/1` 从拒绝旧入口的 guard 改回可执行 workflow。

ADR-0023 CP0 已加固现有 next-step planner 协议：若 provider 输出的两段式 JSON tail
无法解析为合法 JSON 对象，或未满足必填协议字段 / profile 工具边界，planner 必须携带失败
片段与原始任务重试一次；第二次仍失败则诚实返回 planner error，不伪造 decision。retry
不是免费分支，成功后必须把 `provider_call_count=2` 透传回 AgentRun consumed budget。
planner prompt 中的 observations 必须包含最近若干条 observation 的 author-safe summary
与紧凑 `structured_payload`；不得把完整 ToolResult 原文、raw provider output 或无限上下文
塞进 prompt。该段只描述 legacy 单步 next decision 的加固边界；ADR-0023 CP4 后，
生产 AgentPlan draft/revision 不再解析 JSON tail。

ADR-0023 CP1 首批已把 `conversation_turn_v1` 与 `prose_drafting_with_quality_v1`
迁到 plan-driven 过渡态：目标 profile 先由 provider-backed `AgenticPlanDraftPlanner`
起草 per-run `AgentPlan`，`plan_drafted` 只为整份模型计划广播一次；后续 context /
frame / strategy / finalize 或 context / prose_writing 步由 runtime 沿计划机械推进，
只产生对应结构事件（如 `goal_understood`、`evaluation_made`、`gate_decided`、
`tool_started`、`tool_completed`、`artifact_created`、`turn_result_ready`），不再为
每个确定性下一步追加模型 planner 调用。act step 仍必须重建单动作 `MicroPlan`
并经过 `ExecutionOrchestrator` gate。ADR-0023 CP3 章节大纲、角色演化与世界设定 checkpoint 已把
`plot_outline_with_context_v1` / `character_evolution_with_context_v1` / `world_building_with_context_v1` 加入同一形态：
计划只起草一次，后续按 cursor 机械推进到 act step，章节大纲、角色演化与世界设定真实 Tauri routed 口径均为
2 steps / 1 tool / 3 provider calls。ADR-0023 CP3 后，角色设计与修订也加入同一形态：
`character_design_with_context_v1` 计划为 `character_roster` / `character_design` 两步，
routed Tauri 口径为 2 steps / 2 tool / 3 provider calls；`prose_revision_from_findings_v1`
计划为 `revision_prepare` / `revision_plan` / `prose_writing` / `revision_finalize` 四步，
author_action Tauri 口径为 4 steps / 1 tool / 2 provider calls。不能把旧逐步 next-step
planner 口径反推到已迁移 profile。

U3-D1 前向裁决（2026-12-02）：普通新角色任务不再路由 `character_design_with_context_v1` 接管创作。`judgment_loop_v1` 直接接收 `character_design` 候选；复合先读后设计任务仍由主 Agent 实际请求角色目录、消费观察、提交候选，保持同一运行与 System、工具门、预算、候选/采纳职责及可恢复记录。上段旧 profile 步数和调用数属于历史批次；不能作为现普通角色任务的验收条件。现有计划及其他真实消费者的迁移与退役仍按 U3 逐项闭合。

U3-D4 角色设计退役（2026-12-03）。角色创作沿用上述主 Agent 入口及其实际预算。专属角色设计 Flow、注册、预制计划与单候选配额已退役。现役桌面场景为 `b71-authoring-profiles`。

U3-D4 正文与大纲迁移后，普通作者请求使用主 Agent 的根预算。运行内接收计划只更新当前计划及其版本。已受理的候选细化可按该动作调整实际工具范围，作者明确续行仍由已有预算和恢复机制处理。正文传输途中已观察到唯一原生工具身份时，失败回执保留其归属，未完成的参数不会成为创作结果。工作台按 UI 46 §9.7.2 提供缩小范围的作者动作。

U3-D4 主计划执行（2026-12-03）。主 Agent 在同一运行用原生 `agent_plan_draft`、`agent_plan_revision` 提交计划，模型根据实际回执提出下一操作。独立计划角色及其按位置执行的语义游标已退役。一次已提交的读取至多结算一个匹配的计划项。修订保留当前目标中已完成项的身份、内容和相对顺序；其余步骤可以调整。预算面板仅列当前目标尚待执行的步骤，作者选定的步骤限制本次交付。盘点、审读等固定应用步骤继续使用实际程序导航位置。

协作暂停在下一次准入前生效；已收到的模型响应与拒收回执保留在该运行。暂停期间尚未获准的业务工具不会产生交付。已发生的真实失败仍按失败结算；恢复后重新核对当前目标、预算和候选。作者在途改目标后原目标的迟到结果保留实际消费及来源，不能为新目标授权。失活的 durable 运行继续按 §6.1 返回真实检查点并停等。


ADR-0023 CP2 已补 D1-D7 偏离后的修订语义：已迁移 profile 在 PlanStep 全部走完但完成条件仍缺失、工具失败、质量行动 finding、Orchestrator gate deny/require_confirmation、预算不足、作者 steer 或确定性缺口命中时，不直接完成或失败；runtime 先按 `max_replans` 做确定性预算核对，有预算则调用计划修订器产出修订版 AgentPlan，并通过既有 `plan_revised` 事件携带 `evaluation_of_last.plan_holds=false`、`plan_revision.revision_reason`、`plan_version+1` 和 N-NARR 绑定的作者叙事。修订后的下一步仍只是 `AgentNextStepDecision`，不批准工具执行；act step 必须继续重建单动作 `MicroPlan` 并经过 `ExecutionOrchestrator` gate。

当前真实 Tauri summary 口径：D1 `agentic-loop-tool-failure-replan` 记录 2 steps / 1 tool / 5 provider calls / 1 replan；D2 `agentic-loop-quality-deviation-replan` 记录 2 / 1 / 5 / 1，且 quality confirm 只暴露 pending candidate TurnResult，AgentRun 仍等待作者；D3 `agent-natural-language-steer` 记录 `command=steer` / `command_source=main_input` / `adjusted_goal_version=2` / `consumed_replans=0`（2026-11-04 按现存 artifact 校准；原文“1”与 evidence 不符，steer 走 `plan_adjusted` 不必然消耗 replan）/ `no_second_user_message_for_steer=true`；D4 `agentic-loop-gate-deviation-replan` 记录 2 / 0 / 3 / 1，`gate_decision_type=require_confirmation`、`gate_first_blocking_gate=authority`，writer 未 dispatch；D5 `agentic-loop-budget-deviation-replan` 记录规划总账 3 步、执行 1 步、0 tool；作者选择“接下来 2 步”触发 `budget_expanded` steps/2 并恢复同一 run；D5 `plan_revised` 属旧 conversation 路径，当前不可达；D6 `agentic-loop-plan-replan-reasoning` 记录 4 / 0 / 4 / 1 并证明修订计划恢复 `dialogue_frame` / `strategy_gate` / `response_finalize` 后继续完成；D7 `agentic-loop-deterministic-gap-replan` 记录 2 / 0 / 3 / 1，`tool_completed_event_count=0`、`log_toolbox_execute_count=0`，writer/toolbox 未执行。无偏离直通 `agentic-loop-no-deviation-direct` 记录 `initial_plan_step_count=4`、`plan_revised_event_count=0`、`consumed_replans=0`、`consumed_provider_calls=3`，证明普通路径只消费起草计划且不重规划。

ADR-0023 CP4 已冻结 AgentPlan draft/revision native tool-call schema：计划起草 prompt 强制
`tool_choice=agent_plan_draft`，计划修订 prompt 强制 `tool_choice=agent_plan_revision`；
tool arguments 对象包含 `plan.steps[]`、`reason_codes`、`confidence` 与每步的
`kind` / `description` / `success_criteria` / `target_tool_ref` / `write_intent` /
`risk_hint` / 写作坐标等结构字段。作者可见 planning prose 只能来自 provider output
content，并继续受 N-NARR source binding；tool arguments 不进入作者主视图、activity API
或 persisted provider output summary。`ProviderOutput.content_summary` 与 scoped activity API
只允许暴露 `native_tool_call_count` 与 `native_tool_call_names`，用于 developer telemetry
证明 native protocol 被消费。`agent-plan-native-tool-calling-protocol` 真实 Tauri summary
记录 `native_tool_call_names=[agent_plan_draft, agent_plan_revision]` 与
`native_tool_call_final_output_count=2`，并证明修订后 runtime 继续沿 AgentPlan 机械推进。

> **2026-10-23 B26 修订**：上段「强制 `tool_choice=agent_plan_draft` / `agent_plan_revision`」口径作废，改为 §2.2 单调用 auto 协议；arguments 结构字段、N-NARR source binding、telemetry 只暴露 `native_tool_call_count/names` 三条不变。

### 2.2 单调用判断协议（B26 / B27，2026-10-24 联合修订已接受）

本节为B26/B27共用模型调用协议真源；现役动作、单一正文与直接读取边界按B87 §16.23/16.27及VS-00M的增量裁决对齐。2026-11-25 R06 前向修订按工具职责固定作者正文通道：下列会话控制工具迁到同响应原生 content，旧 author_reasoning 参数退役；ask_author、直接 explore、独立计划与使命保留各自通道，详见 §2.2.4。该合同修订不宣称实现或新实模已通过。历史CP证据仍只证明其原源码与原协议，不因本次文档迁移重签。§2.1历史两段式/forced口径已被单调用auto替代，N-PLAN、执行门禁、采纳与来源保护保持。

“单调用”指每次判断/计划推理不再拆成叙事调用与结构调用。取证后再判断、补起草和纠错可有后续调用，必须按实际次数计预算；不把一次作者请求伪报为一次调用。同响应同源不自动证明语义一致，B27 仍校验目标、对象、效果与证据。

#### 2.2.1 请求形状与唯一探索入口（J4）

~~~yaml
# 对话判断 profile；现役工具职责见 B87 §16.23/16.27 与 VS-00M
tools:
  - judgment_decision
  - ask_author
  - agent_plan_draft
  - register_author_content
  - propose_creative_directions
  - propose_work_profile_revision
  - report_capability_gap
tool_choice: auto
~~~

- judgment_decision.action 仅为 execute / explore。创作经 execute + capability 派发；直接读取唯一入口为 explore + explore_request{tool, query}，不同时注册 chapter_read / archive_read 等为第二套 native tools。explore不要求且不接受dialogue_goal或作者正文字段，完整计划由单一agent_plan_draft承担，不保留plan动作或配对工具兼容。
- 探索目录仍来自 ExplorationService 实际支持项，参数说明与 B24/B25 读取契约一致、身份优先 chapter_ref；应用验证 scope/权限/预算。目录与操作效果由 B27 同源整合。
- 计划起草 tools=[agent_plan_draft]；偏离、计划耗尽及新目标的计划修订 tools=[agent_plan_revision, ask_author, report_capability_gap]，均 auto 且一次只接受一个实际工具调用。合法修订提交后从实际 resume_index 执行；没有可执行的修订时不得合成步骤，作者问题/能力缺口沿既有终态。旧独立续行 profile 已退役。- 每个 call_site/profile 的工具集合/schema 在同 run 内固定且有版本；不同职责 profile 可以不同。合法来源/对象 refs、当前版本、available_operations、权限撤回是动态状态，不每轮塞进工具 schema 枚举破坏前缀；执行前重新校验。
- 普通回复无工具；需要原文物化、可操作方向或结构化缺口时，使用下节明确业务工具。这不是为每次回复再调用一次模型抽结构。
- 模型侧业务工具不自动进入 creative capability registry；handler 复用已有业务边界。调用工具不获得修改 canon 的权限，作品写入仍经既有采纳/确认。

#### 2.2.2 提问与结构化业务输出

##### 统一问答的答复与业务效果

**交付前的自修与已交付的改稿（2026-12-15）。** 按 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 区分内部工作和作者要求的交付。一次创作可以有多个步骤。以作者要求交付的内容为准，不给整轮设置只能产出一份的限制，也不强制每次加做评审。主 Agent 交稿前自行纠错不产生作者待办。已成功交付的创作产物沿原工具交换及时可见，不能在运行结束时只留最后一份。作者随后明确要求修订已交付的稿件时保留真实来源。现有交付记录不变。

**创作版本边界（由上述约定推导，待实现）。** 工具执行成功、作者可回看的交付、正式作品提交分别有各自的记录。一稿在实际交付时形成可引用版本，不能按工具调用次数、文字相似度、窗口是否收到推送或 Run 结束推断。交付保存成功后即使发生断连或后续步骤失败，仍能在原会话读回；重连展示同一原件不产生新版本。中断时保留的部分回复不自动变成完整稿件。多项请求的交付与整组提问时点分别遵循原约定。

**工具交付技术建议（2026-12-15，未实施）。** 见 [P1 交付协议设计](VS-00M-model-interaction-request-response-contract-pack.md#14-p1-内部起草与实际交付)。在原生工具产出进入公开交付集合前区分内部准备与实际交稿。直接交付不要求额外起草或发布步骤。

**手改底稿（2026-12-15 作者确认，单份连续正文已接入，见 VS-00M §14.4）。** 作者针对当前正文发起讨论或要求续改时，以发送时所指的手改版为依据。题内回复和普通对话遵循同一规则。问题结束后，仍能按作者原话回读该版本及其选段，明确确认时核对实际写入的也是所指版本。其他稿件的未发编辑和输入框草稿不随之提交。Agent 读取、选段、应用修改和保留范围外原文应使用同一份手改底稿，保留与原稿的来源关系。不能只给模型补充手改说明却仍在原稿上执行替换。续改请求不授权正式写入，发送后新增的手改仍受保护。

**独立创作决定逐项确认、整组写入（2026-12-15 作者确认，待实现）。** 按 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 划分确认项。一项可涉及多个业务对象，答复关联所示各对象、版本及写入范围，进度只计一次。应用按依赖顺序在同一事务中办理该项的全部效果，不按工具调用或写入次数追加问题。同组对象在第一题开放前一次性生成完整内容，每个对象都有可供确认的实际内容。不能只备好题目或规划，再等作者逐个回答才生成其余对象。这里约定生成与提问的先后，不限定模型调用次数。逐项保存针对具体对象和版本的确认或舍弃，保留修改后实际确认的内容。明确点选舍弃由应用直接处理，不要求模型解释。中途停止保留进度，恢复时沿用有效确认。同组未齐时，不把已确认的对象写入正式作品。继续讨论仅结束当前题的等待。按各项实际取舍判断整组是否完成，不能只数已关闭的题目。舍弃计入完成进度，不纳入作品写入范围。最后一项即使是舍弃，也应在整组处理完且确定性校验通过后统一写入已确认项；全部舍弃时不写作品。按真实事务回执报告结果，不等待文学判断。

**整卷规划的局部调整（2026-12-15 作者确认，待实现）。** 整卷章纲备齐后只提一题。作者手改第 3 章，再在主对话要求调整第 12 章时，沿用发送时的整卷版本，仅修改指定范围，保留第 3 章手改与其他未涉及内容。单纯讨论不触发改稿。交付修订稿时仍按整卷一项确认。连续多轮修改或一轮涉及多章时，每轮交付都提供本轮完整大纲，保留此前各轮交付及作者手改的来源，供界面分别与上一版和本次整卷初稿对照。单纯讨论不推进版本，差异标识不改变确认内容与写入范围。

**同组回改与当前进度（2026-12-15 作者确认，待实现）。** 按 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 将新的明确指令定位到同组已确认对象及其有效版本，不重放旧题动作。仅更新该项在本组中最终采用的内容，保留其他进度。回改不算对当前对象的答复，不增加已处理项数。完成后接续原来正在处理的对象，不能跳至下一项。

**按需提供文学建议（2026-12-15 作者确认，待实现）。** 依 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 区分写入与建议。单项及整组的正式提交不依赖额外的文学分析调用或结果。Agent 可结合实际改动按需查阅档案、检索正文和回读章节，按线索核实原文语境及所指对象。不能凭同名或关键词命中认定矛盾，也不将局部核对表述为全书已核。模型无法判断时保留不确定性，不编造解释。建议不改变已确认内容、写入回执或等待状态。

**创作产物写入确认结束后的接续（2026-12-15 作者确认，待实现）。** 按 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)，作者选择继续讨论时即结束原题的等待，保留所指产物、手改内容及来源。追问和请求 Agent 修改由同一主对话承接，不要求再答原题。修订后仍需确认写入时，以新问题呈现修订结果。讨论后的明确写入授权沿自然语言决定处理，以本次作者输入为依据，无须恢复旧问题的动作。主对话接续原组目标、已处理进度和未展示对象的顺序。讨论、认可修改方向或请求重写均不推进余项。当前对象的确认、修改后确认或舍弃生效后，按原顺序自动呈现下一未处理对象，不重新生成整组或重复询问已处理项。若无余项，沿整组写入规则收尾。不能从题目结束推定写入成功。

**主输入的接收与执行顺序（2026-12-15 设计建议，未实施）。** 见 [P1 桌面契约](../07-workbench-ui-contract.md#p1-桌面输入与回执契约)。`WorkspaceChannel` 核对作用域并传递实际载荷，`AuthoringAgent` 沿原有唯一所有者串行接收普通输入。两种主输入入口先按相同提交身份核重，不能让前端超时后换命令再发。所有者注册竞争时回查并交给实际所有者，先核原请求、作用域与已收事实。旧题点选永远不降级成普通补充。不要为补充另起并行 Agent。

- 新题先提交，主输入随后到达：保留问题、原目标、未决依赖、试读权限与作者原话。主 Agent 当下处理，是否涉及眼前稿件按真实上下文判断。作者未见的新题不自动获得这条输入的授权。无关补充保持原题可答，实际依赖答案的步骤继续等待。
- 输入先提交，旧推理随后返回：沿已有执行所有权与取消机制识别基于旧输入的未提交结果，按最新已收上下文继续。已提交交付和题目不被撤回。不能沿现 `steer` 一律 supersede 全部题目、清空已存答复或重置目标。处理补充期间有效点选到达，沿同一顺序办理，不能让迟到推理重启已结束的问题。
- 同一输入明确讨论、要求改稿或确认时，按实际指向沿原项处理，继续讨论与改稿都不等于采用。只有授权清楚且合法的取舍进入[同一事务](VS-04-adoption-boundary-contract-pack.md#p1-创作版本与整组事务)。模型解释期间已有其他取舍生效时重核所指版本，防止重复或覆盖。

**原目标与新授权来源（2026-12-15 反向审查，待实施）。** 原目标说明本次创作要求，当前作者提交说明这次实际说了什么。保留原目标时，不能再要求每一条补充都等于目标的 source_ref，也不能以“没有开放问题”作为自然语言授权的充分或必要条件。复用 `AuthorInput` 核实当前实际供应且已提交的原话、所属会话与当前请求关联，绑定作者当时能够指向的交付版本、可用效果和适用范围。题内答复另核真实题目。不能借助后来才出现的新稿解释先前的“就用这版”。旧历史引用仅作依据，不自动继承授权。

同一目标下有开放问题时，明确确认当前稿应沿原项办理并同步关闭相应题；对前一项的明确回改只更新该项，无关补充保留当前题。替换 `AuthorQuestionTool.apply_answer` 的全局空题限制时，同时处理 `AuthorInput.for_goal?`、同一原话的多项关联及 `apply_dialogue_decision` 的单一效果回放。先核同一原话涉及的完整效果集合，矛盾或所指不清不按工具顺序抢写。不支持将模板文案、摘要或单纯褒奖扩大为授权。模型承担语义理解，应用不能仅从逐字引用证明理解正确。

**同句原话的登记授权（2026-12-17 作者确认，已实现）。** 按 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)，作者明确要求把其原话登记为作品内容时，该次 `register_author_content` 成功创建的 `origin=author_verbatim` 候选可以由同一 `apply_author_answer(accept)` 凭完整作者原话直接采纳，不再受“候选须在作者输入之前交付”的门禁限制。利用既有的 `decision_quote` 核对原话完整、真实作者来源，仍核对候选真实动作、版本、作用域、当前资格及一次事务；只放宽这一类作者原话候选，普通模型提案仍须先交付再取得明确决定。

**等待选稿时的主输入补充（2026-12-15 作者确认，待实现）。** 作者从主输入框补充与选稿结论无关的创作要求时，当前主 Agent 立即接收并结合上下文处理，无需等作者选完稿。原目标、仍有效的选稿问题和答题进度继续保留。已获授权且不依赖该选择的工作可以继续，必须知道采用哪一稿的步骤仍等待。补充本身不表示换目标、作答、暂缓或授权写入。明确选稿、要求修改或实际改变前提时，依原有[创作决策契约](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)处理。

**普通多题的提交时机（2026-12-16 作者确认，待实现）。** 按[统一创作决策问答](../07-workbench-ui-contract.md#统一创作决策问答)，展示哪道题、哪些题已有草稿、整组是否已发送分别判断。普通多题翻页、改答及填完最后一题均只更新进度，不产生作者发言，不触发答后续行或结束。作者主动发送时核对同组有效题目、来源及版本，每题只提交该次发送时的答复。先前被替换的草稿不能成为另一份答复。普通单题点选直接提交。主对话补充和正式写入的权限保持原约定。

**普通多题部分作答后发送（2026-12-16 作者确认，待实现）。** 核对发送时本组仍有效的问题。只记录作者实际提交的答复，保留未答题的身份与未答状态，不以空串、默认项或跳过记录代答。一次发送后，由主 Agent 结合原委托、已答内容和未答问题，决定哪些必须追问、哪些可在已有授权内自行处理、哪些暂时放下。只需追问时不重问已答部分。未答不解除必须由作者决定的前提，也不自动形成「稍后决定」或正式写入。

即使原定 `finish` 且已答部分全为点选，仍有未答普通题时也要交回主 Agent 判断。与自由答复、中途主输入及 `continue` 共用一次接续，不逐题调用。作者只翻页或编辑、尚未点「发送」时，仍按上文隔离草稿。

**主输入回答同组普通创作问题（2026-12-16 作者确认，已接入，实模仍有误关题）。** 主输入到达时沿原会话交给主 Agent 判断，不按关键词或输入位置自动答题。主 Agent 通过 [VS-00M](VS-00M-model-interaction-request-response-contract-pack.md) 约定的工具请求关联一题或多题。应用核实当前会话、目标版本和本次作者输入，逐题核对发送时已登记、已向模型提供且仍待答的同组普通问题。关联成功后保留一份完整原话，各题分别记录来源，按原顺序继续未答题。明确回答的后续题无需再展示。无关补充或尚不明确的回答保留对应问题。不能以模型复述代替作者原话，不能把关联当成点选或正式写入。

**普通题暂存后改口（2026-12-16 作者确认，已实现，待完整复验）。** 作者在主对话修改已暂存的普通题答复时，按原会话接收补充，保留现有逐题进度和暂存原答。应用保留每次作答与同组期间主对话输入的实际先后关系，整组提交时仍能辨认每条回答发生在补充之前还是之后。本组首次暂存答复后至整组提交前，只要在同一会话收到作者的主输入，整组提交后就交给主 Agent 判断一次。即使原定 `finish` 且全部点选也适用。应用只核对输入来源和先后，不猜测有无改口。多条补充、自由答复或 `continue` 同时存在时共用一次答后请求，不逐条复核。此约定仅涉及普通创作问答，创作产物确认后的同组回改沿用原规则。同一会话继续该项创作时，沿用下文的历史接续方式。保留原题、实际点选、改口原话和先后关系，不另存模型推断的最终答案。

**主输入使普通问题失去前提（2026-12-16 作者确认，已接入，实模仍有误关题）。** 主 Agent 在理解本次主输入时判断哪些题的前提明确不再成立。应用沿用上述来源、同组题目与版本核验，区分已答和因前提消失而关闭的题。同一题不能同时属于这两类。复用现有问题关闭原因，保留依据，不生成作者答复、跳过记录、暂缓事项或作品取舍。其余有效问题继续等待。判断不明确时不关闭，不为此新增逐题模型请求。

**主输入影响后续选项说明（2026-12-16 作者确认，待实现）。** 沿用本次主输入触发的模型请求及关联答复的工具调用。仅对仍需作者选择的问题更新说明。应用核对问题仍属当前组、仍待答且从未展示，并核实所指选项属于该题。只更新主 Agent 指明的影响说明，保持题干、可选答案及其身份和顺序。已展示、已回答或已关闭的题不更新。影响说明不成为作者原话、选择或正式作品事实。不增加逐题复核请求。

**未展示普通问题的选项替换（2026-12-16 作者确认，待实现）。** 仍需作者决定时，主 Agent 才考虑替换失效选项。应用按上述范围核对题目和原选项，沿用普通选项校验。核验通过后只替换失效项，为新选项分配新的引用并使旧引用失效。即使显示位置相同，旧动作也不能指向新答案。仍有效的选项继续可用。不得用于已展示、已回答、已关闭的题或正式写入确认。沿用处理主输入的模型请求，不增加推理轮次，不写入作品。

**已展示的普通问题关闭后重新提问（2026-12-16 作者确认，待实现）。** 作者明确要求亲自选择，补充设定使已展示的选项无法满足原要求时，主 Agent 用一次 `ask_author` 请求关闭旧题并另提新题。应用核对同组待答题、目标版本、本次主输入来源和完整新题，在同一事务内关闭旧题并登记新题。新题沿用原委托并取得新引用，旧题保留原貌。应用只将当前等待顺序中的旧题引用换成新引用，沿用跳过后的位置，其他题的相对顺序与作答进度不变。若作者正在回答另一题，继续显示该题，轮到新题时再展示，不为换序请求模型。校验或事务失败时，本次操作不改变原有问答状态，向主 Agent 返回失败原因。旧题关闭不计作作者答复、暂缓或采纳，旧动作不能用于新题。

**主输入已足够推进普通创作细节（2026-12-16 作者确认，已接入，实模仍有误关题）。** 主 Agent 判断在原委托范围内可以直接处理时，无论该题是否展示过，应用沿用同组待答题、目标版本和主输入来源核验。通过后该题退出等待，不再更新其选项或说明。尚未展示的题无需展示，已展示的题保留原题和未发送的草稿，其余待答题按原顺序继续。保留主 Agent 采用的安排及其来源，不生成作者点选或采纳记录。应用不按剩余选项数量自动代选。

**创作进度归属原会话（2026-12-15 作者确认，待实现）。** 同一次创作请求可以跨越多个 Agent Run、问题和讨论回合。复用原会话的执行历史、交付版本与作者决定保存和恢复进度，不新增独立创作任务实体或任务系统。区分同一会话内的不同请求。结束一次运行或关闭一道题不代表创作完成。当前没有开放题目时，也应能接回原请求、各项有效取舍及所指版本、当前讨论的手改稿和余项原件。恢复不重新执行旧动作，不提前写入作品。

**由主 Agent 阅读历史判断创作进度（2026-12-15 作者确认，待实现）。** 跨 Run 接续时由主 Agent 结合当前输入和原会话历史判断正在处理哪项、讨论到哪一版、下一步做什么。不额外维护创作进度快照，也不由应用重放全会话推算进度。长会话中当前窗口不足时可按需回读原始消息、交付内容和作者决定。模型判断用于接续创作，不产生新的作者授权。已有问题等待、作者原话及点选、手改版本、正式写入回执仍按实际事实保存。

**自然接续（2026-12-15 作者确认，待实现）。** 作者选择继续讨论、原题已结束后，仅重开原会话不触发主 Agent 续作、重发问题或催办。收到作者新输入时，按当前意图结合历史接续。例如“继续”在所指清楚时接着讨论原稿，“把昨天那位大弟子的性格再调整一下”沿所指版本修改。两者均不授权正式写入。新请求与此前取舍无关时直接处理新请求，不要求先处理旧稿。仍有有效等待题时沿用既有问答接回规则。

**交互记录与正式写入（2026-12-15 技术建议，待验证）。** 见 [整组事务](VS-04-adoption-boundary-contract-pack.md#p1-创作版本与整组事务)。主 Agent 依据历史选择接续内容，应用依据最初交付范围、逐项真实决定和正式回执核写入。同组写入确认复用原会话记录，不能仅靠 `question_wait.saved_answers` 保存手改版或闭题后的取舍。问答点选、主对话明确确认及回改共用组内办理逻辑。普通方向题不因本设计提前提交暂存答复。

**取消独立候选流程（2026-12-15 作者确认，待实现）。** 交付回执记录产物及来源。问答、讨论、续改与恢复以真实交付、所指版本、作者决定及当前业务条件为依据，不以进入待采纳清单为前提。点选与自然语言决定遵循同一组处理和提交规则。问题结束、取舍完成、正式写入分别记录实际结果。下列旧检查点中的候选绑定与资格查找由本条取代，具体协议调整待定。

**首个执行检查点的原契约（2026-12-15，保留实现依据）。** 仍沿 `ask_author` → `wait_for_author` → `author_choice`。问题可带 `material_refs`（本次实际供应、同作品的候选引用）；回复可带 `candidate_effect`，仅选定一个材料及其现有 `accept` / `discard` 业务效果。模型不填写业务动作 ID、原件版本、写入范围或授权。应用核实际提案回执或档案观察、查同一真实候选及当前动作，生成实际操作标签并将绑定存入原 question option；不从选项文案推断效果。材料只是阅读对象，单独引用无写入权。试读、只读查证及受限答复不能绑定写入效果。前端仍提交原问题选项身份，不能把客户端传入的业务动作当权威。

已绑定的明确点选在 `AuthoringSessionLog.append_messages` 的现有立即事务内，由 `AuthorQuestionResolution.commit` 读取真实问题及选项，复用 `AdoptionRepository` 的同一业务写入函数和真实裁决记录。答复和稿件在同一事务中生效。动作不可用、竞争或写入失败使本次决定不能冒充成功。只在真实提交后投影答复与业务效果；恢复使用现有问题/来源与当前候选资格，不恢复历史动作。多个问题仍遵循整组提交，不新增裁决表、队列、领域状态。

自由答复不能以 `finish` 直接冒充业务裁决。后继主 Agent 对真实当前输入中的明确授权作语义解释，选择既有合法效果并核其所指、版本及范围；只有解释与合法业务执行都成立才产生采纳结果。`apply_author_answer/v2` 复用点选的业务事务。问题内答复必须绑定原提交、原问题、真实候选及已给动作。普通对话中的明确决定须逐字引用当前作者完整输入，目标必须有整稿引用、同会话真实交付回执或本次输入后对待定原件的有效回读依据。片段、阅读和讨论本身均不构成授权。有开放问题时不得绕过原问题。应用核验来源、资格和重复执行，主 Agent 解释语义，不以关键词判定授权。`identify_author_decisions` 继续处理事实与取舍。有限真实模型样本不能证明所有模糊答复均能正确辨识。

**2026-12-15 作者确认统一交互及自然语言决定的产品方向；以下为 P1 技术设计建议，尚未冻结字段或实现。** 以上位 [VS-04](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期) 为准。主 Agent 是唯一发问者。产物交付、`ask_author` 与 `wait_for_author` 各有职责，不因交付自动等待。问题引用当前有效的创作产物、版本及必要上下文，选项的真实效果由应用提供，不由模型凭文字制造。一次一题，保留现有多题等待、顺序、整组提交、版本保护和恢复能力；已确定的独立方向不重复发问。

**单稿交付与确认（2026-12-16 作者确认，已实现，待完整复验）。** 按 [VS-00M §14.1](VS-00M-model-interaction-request-response-contract-pack.md#141-在创作工具调用时说明用途)，主 Agent 在交付单份正文时显式请求确认，应用用该次真实交付完成统一问答和等待。一次工具调用可表达这两项意图，作者实际决定仍单独办理。

**所有模型工具的参数错误回传（2026-12-16 作者确认，待实现）。** 按 [VS-00M §6.3](VS-00M-model-interaction-request-response-contract-pack.md#63-r07-原始工具接收结果回执与执行事实实施前裁决) 在派发业务操作前统一核验工具参数。失败结果关联原调用，向模型明确反馈字段错误，不进入业务执行，不生成问题、等待或写入效果。参数结构合规但问题引用已失效等情况，由原业务处理方核实并反馈，不能以结构检查代替。

**问题引用统一（2026-12-16 作者确认，已实现，待完整复验）。** 主 Agent 提出问题后，应用登记问题并返回唯一的模型可见引用，如 `question:q_…`。`ask_author` 的 `question_ref` 与同题的 `source_refs[].ref` 取值一致。主 Agent 指定等待范围时，将原值直接放进 `wait_for_author.question_refs`，等待回执沿用同一格式。应用负责解析真实身份，核实当前会话、问题归属和未答状态，不让模型自行转换，不并行暴露两套编号。

保留指定问题、顺序、同组必答前提和省略范围时等待全部未答题的既有语义。显式指定的引用无效时不得扩大为等待全部。单稿交付时明确请求确认仍由应用就该稿登记并等待，无需模型另调等待工具。其余工具同样遵循 [VS-00M §6.3](VS-00M-model-interaction-request-response-contract-pack.md#63-r07-原始工具接收结果回执与执行事实实施前裁决) 的引用原样复用原则。

**普通创作讨论与意图澄清（2026-12-16 作者确认，待完整复验）。** 主 Agent 决定是否发问，按 [VS-00M §14.1](VS-00M-model-interaction-request-response-contract-pack.md#141-在创作工具调用时说明用途) 提供题干、选项和影响说明。应用校验并登记问题，管理引用、展示、等待和答复，向主 Agent 交还所选答案或作者自由回复。讨论内容本身不授予正式写入权限。

**普通提问关联当前委托（2026-12-16 作者修订，已实现，待完整复验）。** 按 [VS-00C](VS-00C-creative-context-assembly-contract-pack.md) 提供实际作者委托与有效讨论范围。应用用现有会话、运行、目标来源及版本关联题目，答复时仍核对当前题目与版本。主 Agent 可直接提问，无需回传原文片段或编号。应用保留工具权限和等待状态的校验，主 Agent 结合原委托和实际答复判断是否应问、是否偏题。普通讨论不授予正式写入权限。

**普通单题的提问与等待（2026-12-16 作者确认，已实现，待完整复验）。** 主 Agent 在 `ask_author/v7` 中选 `mode=ask_and_wait` 并填写 `after_answer=continue|finish` 时，应用登记本题并沿现有等待流程展示、等待和接收答复。以本次实际登记的问题为目标，不因省略待生成的编号而扩大为所有未答题。保留同组必答前提；多题准备和指定等待范围仍支持 `wait_for_author`。提问与等待各有可核实的结果，不重复发题。答复后按原委托、实际答复及授权接续。

**多题登记与等待的先后（2026-12-16 作者确认，已实现，待完整复验）。** 备题时选 `mode=register` 并省略 `after_answer`。主 Agent 依据已收到的各题登记回执核对本组是否备齐，再用 `wait_for_author/v4` 请求等待。应用核对本次请求中已向主 Agent 提供的登记结果和当前未答状态。多题等待不得包含同一模型回复中新提的题，也不能通过省略范围绕过回执核对。过早请求等待时，反馈真实登记情况，不提前进入等待。保留明确指定范围、顺序和同组必答前提。

**普通问答的答后续行（2026-12-16 作者确认，已实现，待完整复验）。** `continue` 时，应用按当前目标及版本把作者原始委托、实际问题、作者答复与当前权限提供给主 Agent，按有效授权提供工具。主 Agent 结合原委托和真实答复判断仍需处理的内容，决定追问、回应、继续创作或结束。应用不再依赖模型回传的引文限制追问范围，仍核对实际等待的问题、版本及操作权限。条件未触发或所需信息已齐且没有其他任务时直接结束，无回复结束工具仍待实现。仅讨论或试读仍能提问和等待，不能交稿或登记。`finish` 下本组均已作答并提交、全部为点选且无其他待处理事项时，只有本组暂存答复后未收到主输入才直接结束。暂存后收到主输入时按上文“普通题暂存后改口”接续。自由答复仍按下文的答复路径处理。

**普通问答无需回复时结束（2026-12-16 作者确认，待实现）。** 主 Agent 可按 [VS-00M](VS-00M-model-interaction-request-response-contract-pack.md) 显式请求无需回复地结束本轮。应用核验当前运行和等待状态，允许结束且成功保存结果后，本轮完成，保留作者答复，输入框恢复可用。该工具成功后不再派发模型请求，不追加聊天消息。结束操作不代替作者作答、确认或写入作品。

**交稿后无需回复时结束（2026-12-16 作者确认，待实现）。** 单稿成功交付且未进入等待时，沿用交稿后的模型请求。主 Agent 对照作者委托与实际交付结果，无其他事项时可复用上述结束工具，保留可阅读的稿件，不追加聊天消息，不再调用模型。交付不代表正式写入。尚欠解释或确认时继续完成相应要求，已进入等待时保持等待。

**结束工具的提供与复核（2026-12-16 作者确认，待实现）。** 沿用现有按状态筛选工具的流程，依据当前运行中的真实答复或成功交付结果，按 [VS-00M](VS-00M-model-interaction-request-response-contract-pack.md) 提供结束工具。执行时复核本次请求实际提供的工具和当前状态。不能以同一回复中尚未回传给模型的交稿调用作为结束依据。未提供或当前不允许执行时拒绝结束，保留尚需处理的工作或等待。

**工具失败后的自行纠正与创作澄清（2026-12-16 作者确认，待实现）。** 主 Agent 结合作者委托和 [VS-00M §6.3](VS-00M-model-interaction-request-response-contract-pack.md#63-r07-原始工具接收结果回执与执行事实实施前裁决) 的工具反馈，在当前授权内优先自行补正参数、回读状态或改用适用的工具。技术失败本身不触发 `ask_author`。只有确实存在影响本次创作、尚待作者决定的选择，或作者明确要求先讨论时，才就该选择提问。保留作者要求的确认和正式写入授权边界。

**纠错时的重复判断（2026-12-16 作者确认，沿用现状）。** 沿用 `AgentTools.repeat_feedback`。相邻交换中，先按工具名和完整参数识别相同操作，再核实实际回执是否满足既有重复反馈和停止条件。参数有变化时，按当次调用重新校验并回传实际结果，由主 Agent 判断如何继续。应用仍提供本次失败原因和恢复指引，不新增跨不同参数的失败归类或进展判断，不凭相同错误码停止。既有授权与资源限制继续适用。

**主 Agent 结束前核对委托（2026-12-16 作者确认，待实测）。** 主 Agent 在结束任务前，依据作者原始要求、后续明确变更和工具实际回执，核对尚未满足的要求。应用分别提供真实交付及版本、是否已发题、是否正在等待和正式写入结果。若作者要求交稿后征求确认，实际只交了稿，主 Agent 应引用该份真实交付补发确认并等待，保留原文，不重新交稿。只要求交稿时可直接收束。目标无法继续时说明缺口，不冒称完成。

复用现有主循环，不靠关键词推定作者意图，不另设审核 Agent。核对可以在既有续行中完成，不要求每次工具调用后额外派发一次模型请求。已经进入等待时保持等待，符合上述直接结束条件的点选按真实事务结果收束。模型判断仍可能出错，是否满足委托须对照原话与实际结果验证。

| 答复路径 | 处理原则 |
|---|---|
| 明确结构化选择 | 核当前问题、运行及目标版本、动作身份与实际业务资格。只涉及答题或已绑定的确定效果时沿用现有提交路径。普通题暂存后的主输入按上述规则交回主 Agent 理解，无需作者重复确认 |
| 自由答复 | 原话与真实来源入现有作者输入。所有自由答复都交回主 Agent 理解（2026-12-16 作者确认，已实现，待完整复验），包括普通问题设为 `finish` 且手输文字与选项一致的情形。应用不按文字匹配代为点选。主 Agent 在原目标及问题范围内识别实际意图，能明确绑定合法业务效果时复用应用写入；不要为清楚的决定追加确认。讨论、追问、修改或改变目标分别按其真实意图处理，不把所有自由文本当作已定取舍 |
| 问答外的自然语言决定 | 同样由主 Agent 识别真实作者意图、所指和权限；不人为发一个问题再要求点同意。没有当前可确定对象或执行资格时核对/澄清；不得复活历史按钮 |
| 明确暂缓 / 中断 | 前者记录真实未决事项，后者只保留合法的等待恢复点；不因收起、超时、离开、重连生成暂缓事实 |

**提交边界建议。** 复用 `AuthoringAgent`、`QuestionAnswers`、`QuestionWait`、`AuthorInput`、`InteractionRepo` 的现有 run/goal/question/submission 绑定与 `AdoptionRepository` 的业务核定及权威写事务。对已绑定确定性动作，答复效果与裁决记录应有一致的提交边界；对需主模型理解的自由答复，先保真记录作者输入，后续按真实回执认定效果，不假装已写入。任何业务变更只经真实合法效果的现有 owner；若现有能力无法承载语义解析结果，应在查重后设计最小的受限调用形状，绑定原输入、真实候选/当前版本及允许的效果，不能赋予模型通用采纳权限。复用现有持久事实及 `decision_materials` 供给主 Agent。无独立真实义务不增加模型调用；不为每种创作对象设计流程、另加持久队列或新执行状态机。旧动作过期、业务失败、重复提交、未提交编辑保留等反例先验。技术落点及尚待核定的事务/权限见 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#统一作者问答收敛2026-12-15)。以下历史问答协议的旧 schema、路由、默认作用域和逐题处理以本节前向裁决及当前 P1 定稿为准，不作为兼容承诺。

> **2026-12-19 对账：** 本节 A–D 是 12-15 统一创作决策之前的旧问答协议/实现基线，保留为历史实现依据，不作为现役兼容承诺；当前产品/事务边界见上文 226–337 及 [VS-04 对账边界](VS-04-adoption-boundary-contract-pack.md#p1-设计对账边界2026-12-19作者逐项确认方向)。

**A. ask_author：模型停等唯一出口（J3；F1 空选项回传与恢复补齐）**

模型输入 schema 保持 question（非空原话）、options（数组，可空）、reason_codes（可选）；每个 option 的 label/value 非空，value 不含首尾空白且在本问题内唯一，kind 为 choice/free_text（缺省 choice），recommended 只提示不自动提交。原始 options 不由应用补成虚构选择。

**A1. 每次提问都产生持久问题与可回复动作**

ask_author 成功处理的最小交付不是一条活动文字，而是独立、可恢复的 TurnResult。无论 options 是否为空，都将实际 run 的 awaiting_author/stopped 与当前问题绑定、问题 TurnResult、源事件作为同一可恢复交付记录后才广播 awaiting_author；不得只写 TurnResult.agent_run 摘要而遗漏运行事实：

~~~yaml
TurnResult:
  turn_id: <本问题独立、稳定的 source_turn_ref>
  agent_run: {run_id: <run_id>, parent_turn_ref: <原输入>, status: awaiting_author}
  author_question:
    question_ref: <app 铸造；同一有效响应重放复用>
    run_id: <run_id>
    goal_version: <提问时实际版本>
    source_turn_ref: <本 TurnResult.turn_id>
    question: <模型原话>
    options: <模型原样结构>
    status: open                 # 恢复投影：open / answered / closed
    close_reason: null           # answered / superseded / cancelled / terminal / runtime_lost
    provider_call_ref: <本次模型来源>
  available_actions:
    - <每个模型 option 对应一个 author_choice>
    - <始终存在一个系统“回复此问题”free_text 动作>
~~~

author_question 是 TurnResult 的拟新增可选 wire 字段，非小说 canon。复用 Interaction.content.turn_result 保存原始问题、AgentEvent 保存状态事件、AuthorActionReceipt 保存回复回执；不新增问题表。问题文本/options/来源不可被状态更新改写；status、close_reason 和动作 enabled 由已提交回复、当前 run/goal、后续问题及运行权威投影。每个 run 最多一个 open 模型问题，不同 run 可各有问题；新问题使该 run 的旧问题 closed/superseded。重放同一个有效 provider 响应不得生成第二个问题/动作 ID。

恢复状态优先级固定为：有已接受回复→answered/answered（即使后续 run 失败也不改为“未答”）；否则新问题/goal version 变化→closed/superseded；否则取消→closed/cancelled、bounded runtime 丢失→closed/runtime_lost、其他终态→closed/terminal；其余当前有效问题为 open。durable 尚未恢复只令动作 disabled，不擅自关闭持久 open 问题。answered/closed 动作全部禁用。

available_actions 的精确增量（其他 action_type 不改变）：
- 共同已有字段：action_type=author_choice，target_ref=run_id，source_turn_ref=该问题 TurnResult；action_id、idempotency_key、trace_ref 由 app 铸造并绑定该问题。
- 拟新增字段：question_ref（非空字符串）、expected_goal_version（正整数）、response_kind（choice/free_text）；可选 label（非空字符串，仅模型 option.label 原话）。这些字段同步进入 wire schema/codegen，不能仅存 UI 私有状态。
- 模型选项：candidate_ref=option.value，response_kind=option.kind，label=option.label；固定 label_key 使用 author_question.option，前端显示 label 原话，不把它当翻译键。kind=free_text 的选项只打开绑定输入框，非空输入提交后才算回答。
- 系统自由文本动作：response_kind=free_text，candidate_ref 与 label 均省略，label_key=author_question.reply；固定按钮文案来自 copy.ts。这是回复入口，不是模型候选，也不改写 options。options=[] 时至少仍有这一动作。
- UI 的 reply composer 持有源动作引用，不根据 latestAgentRun/数组/广播顺序造动作。点击问题卡的回复入口或模型 free_text 选项即绑定该问题并显示其问题摘要；“发送新请求”明确清除回复绑定，沿普通 user_message 发新输入。多个 open 问题时由可见卡片选择，不自动猜目标。

**A2. 统一请求、校验、幂等与原话**

choice 和 free_text 均沿现有 author_action，禁止空选项绕回无问题身份的 agent_command.steer：

~~~yaml
author_action:
  action:
    action_id: <源 available_action.action_id>
    action_type: author_choice
    source_turn_ref: <源问题 turn_id>
    target_ref: <run_id>
    candidate_ref: <模型选项 value；系统回复动作省略>
    idempotency_key: <源动作绑定键，客户端不得改造>
    payload:
      submission_id: <一次作者提交的稳定身份；重传复用，编辑后新发换身份>
      question_ref: <源问题身份>
      expected_goal_version: <源问题版本>
      text: <仅 free_text 必填；保留作者原文>
~~~

- response_kind、显示标签与选项内容均以服务端已持久源动作为准，不信客户端补字段。先按 Q3D 的 work/session/submission_id 核对持久原输入与 payload 摘要，再执行 ActionValidator 的 source/action/scope/disabled 检查和问题状态检查。
- 校验当前 work/session、question_ref、source_turn_ref、run_id、goal_version、真实 open 问题、run.status=awaiting_author 及可执行的 runtime 权威；free_text 仅用 trim 判空，保存和传给后续模型的仍是原始字节。空文本、越界、旧问题、旧版本、失活/终态拒绝，不推进 goal。
- 保留 source action 的 idempotency_key 作为动作绑定键；该动作的提交回执键由 app 机械派生 SHA256(work_id、session_id、question_ref、action_id、绑定键、submission_id 的规范序列化)。查找/写入 AuthorActionReceipt 使用派生回执键，ActionValidator 比较的仍是源动作绑定键，不能混用两个键。复用现有 receipt 字符串字段，不让客户端自造新的授权键。
- 作用域与原输入摘要校验后，已提交的同 submission_id/同 payload 必须先返回原回执，再考虑当前问题是否已关闭；只有无已提交回执的新请求才执行 open/版本/disabled 校验。这样即使问题已经 answered 也不再次 steer；同身份不同 payload 为 submission_conflict。字段校验失败可用新 submission_id 修正重发；同问题的不同提交并发最多一个被接受。
- 接受回复前按 run/question 串行化；持久作者输入、answered 事实、回执及待应用的 steer 来源要有同一提交边界。运行应用该回复按 submission_id/目标 goal version 去重，goal.version 只加1，不重置累计预算。
- choice 的 steer 文本来自已验证的 option.label，且保存 value/问题/动作来源；free_text 用作者原文。用户文本记录先可靠留存再开始后续推理；不新增 Channel 事件或 AgentRunServer 公开命令。
- ack 至少携带 question_ref、submission_id、status（accepted/rejected）、duplicate（布尔）、实际 agent_run_state 与当前 goal_version；重复提交返回原 status 并置 duplicate=true，不新增 duplicate 状态枚举。拒绝给结构化 reason_code 且保留输入；accepted 只说明输入已接收，不等于任务完成。duplicate 只复用原提交的语义结果；agent_run_state/runtime_live 每次取当前持久事实或活 runtime，不把回执中历史 running 快照重新广播成当前运行。

**A3. 刷新、断线与失活恢复**

- HTTP resume/show 与 Channel join 恢复快照均新增 open_author_question_turn_results 数组，返回同活动 work/session 的全部 open 问题源 TurnResult（含 author_question 和真实 available_actions）；不复制成新聊天消息，不复用 pending_adoption_turn_results 冒充问题。列表按 source_turn_ref/question_ref 去重，排序不决定输入目标。模型 options=[] 也必须在其中；闭合问题不再作为可答对象返回。动作验证与重复回执查找仍可按实际 source_turn_ref 读取原持久问题，不能因它移出 open 列表就拒绝合法重复回执。历史会话仅回看、不恢复 enabled 动作。
- 已绑定 composer 或本地 pending submission 恢复时核对 question_ref/版本/源动作；有效则仍指原问题。无法恢复未发送草稿的绑定时，让作者从可见问题卡重新选择，不回退 latestAgentRun；已投递记录必须按 Q3D 原身份恢复。
- 未收到 ack 时先核对 durable receipt；已接受则恢复原回执/当前状态，不重跑模型或加 goal version；未接受且问题仍有效才允许同身份重传。拒绝/过期保留原输入但不自动重发到新问题。
- 回答提交后在 runtime 应用前崩溃：输入/回执仍可查询；活 runtime 或 durable run 按既有恢复机制去重应用。bounded runtime 已死则保留已接收输入，运行按 runtime_lost_on_restart 诚实失败，不自动复活、不改投其他 run；durable 恢复未完成时动作禁用，恢复验证完成后再启用。
- 取消、终态或新问题使旧动作 disabled；校验失败不关闭仍有效的 open 问题。取消与回答按同一 run 串行次序裁决：取消先提交则拒答；回答先提交则保留输入/回执，后续取消终止新执行，不抹掉已接收输入。

**A4. 责任边界**

ask_author 不是覆盖确认或采纳：即使模型选项文字是“同意/保存”，author_choice 也只形成该问题的 steer 输入，不能直接当作 accept/confirm 授权。

B26 独立负责上述明确问题的 wire、持久投影、自由文本/选项动作、恢复、幂等与过期拒绝；不以 B31 未完成为借口省略空选项验收。B31 仅处理没有明确问题动作绑定的一般自由输入、旧 run/新话题辨识等通用归属。两者共享已有 Q3D 原话/身份保护；B26 不依赖 B31 才可验收。预算/no_progress/writer timeout 等应用停机仍走原机制，不伪造模型问题。

**B. register_author_content：原文登记明确通路（J2）**

**2026-12-14 原文登记要求与内容来源。** 现役 `register_author_content/v9` 分别提供 `registration_request` 和 `artifact_type / author_content_source_ref / source_fields / payload`。前者指出当前创作目标或该目标中作者亲自提交的自由回答里，明确要求把原话登记为作品内容的来源与原句。应用核真实供给、同书同会话、当前目标、提交类型和字节范围。模型负责判断原话是否表达登记要求。仅有内容出处、操作按钮、只读查证、临时试读与过往目标不形成这次委托。可在同一条作者输入中同时引用委托和内容，也可用当下的要求登记一段已读的历史原文。同条消息的原文字段不能把登记指令整体当成作品内容。引文重复时，应用指出相应字段，模型可保留原引文并用 `occurrence` 指定从 1 起的实际出现次序，包含相互重叠的出现，应用核定范围并复制原字节。核定要求后仍走原有候选、去重和采纳机制。未获要求时不能另问作者是否要处理应用登记流程。

**沿用 B93 REV-03 的内容资格。** 来源为本次真实供应的同作同会话 `author_input:turn`；历史消息须完整实际回查，不以目录、部分历史、助手转述或旧正文代替。应用复用现 RequestIR 与原作者提交记录核同一消息字节，明确选择字段范围（whole、保留换行的连续 lines、精确 quote（重复时指定 occurrence）或明确 byte_range），同一条作者输入的多个真实章段可独立登记，不自动拆章、trim、归一或摘录指令；模型参数 payload 只提供当前操作/结构/分类等路由信息，实际原文字段由应用复制。普通提炼/创作仍为 propose_*，不允许伪造作者源元数据。持久记录真实来源/hash/字段byte span/登记键，复用同来源范围+明确目标请求的实际待采纳或已采纳候选，旧无证登记只读保留并可舍弃，不继续旧执行协议。采纳前同一现裁决事务核原候选真实来源，作者显式编辑记录独立保全。旧全文限定与旧 author_content_source_ref=current/turn_ref + dialogue_goal 接线不再为现实施指令；原产品原文保全、来源资格、不得自动入canon、避免重复及作者裁决义务保持。代码及96项无库/110项前端定向已证，真实数据库/模型/桌面未验。详B93最新检查点。


~~~yaml
name: register_author_content
required: [author_content_source_ref, dialogue_goal]
properties:
  author_content_source_ref: current 或本轮合法来源清单中的真实 turn_ref
  dialogue_goal: 作者要求登记什么及用途
~~~

- 同响应原生 content 是唯一作者说明，不是待登记的作者原文；工具参数不接受 author_reasoning 或模型提供的 body/content/source_text。应用按验证后的 source_ref 读取原消息字节，复用作者源候选物化/去重/采纳链，不从说明中摘录，不调用 writer 重写，不自动入 canon。
- 来源必须明确且在当前 work/session 可引用；current 要显式给出，缺失不默认当前输入。消息全文/指令前缀边界保留 ADR-0027 D4 口径，不由 app 自动摘录。
- 同来源已有 pending/accepted 时返回真实对象与状态，不重复物化；全版本放弃后是否重登记沿现有规则。原文先提供、后轮再登记必须可用。
- 模型侧撤销旧 author_content_registration=true 与 action=reply/frame_type=capability_gap 的组合要求。handler 归一为明确 author_content_registration 操作，复用来源/字节/去重校验，不再制造旧 reply 协议兼容分支。
- 候选沿现有 TurnResult/adoption_state 输出，区分本轮动作 turn 与历史内容 source_turn；展示帧依据已验证操作投影，不从文字猜授权或来源。
- “只收下、暂不展开”是无工具普通回复：输入正常持久化，不调本工具、不产候选、不追加方向。record_only 不再承担隐式物化开关。

**C. propose_creative_directions：可操作方向明确来源（J1）**

- 工具参数必填 candidate_directions（至少1项），不接受 author_reasoning；每项沿现有 title/pitch/tone_tags，title/pitch 非空。同响应原生 content 是唯一作者说明，方向结构仍只来自原工具参数。
- 方向由模型同次工具响应产出；app 只校验、铸造 direction_id、绑定 provider/source refs，投影既有 creative_exploration 与 choose_candidate 等动作。
- 采纳/删除/查看等操作菜单不是创作方向；不从普通文本列表机械提取、不给回复补默认候选。
- 不调 writer、不生成正文或设定 canon；后续作者选择/采纳保持原边界。纯文字讨论仍可无工具。

**C2. propose_work_profile_revision：显式立项字段修订提案（AU12 A，2026-10-31）**

~~~yaml
name: propose_work_profile_revision
required: [title, body, field, value]
properties:
  title: 作者可见候选标题
  body: 作者可见修订说明（不写正文）
  field: premise | theme | main_goal | core_selling_point | target_reader | tone_preference | target_length | planned_volumes | serial_form
  value: 字符串（文本字段）或正整数（目标体量/卷数）
~~~

- 只接受上述显式字段白名单；数值字段要求正整数，文本字段非空；未知字段/非法值在协议层拒绝，不把 `world_setting` 泛化覆盖 works。
- 一次提案只含一个字段；工具参数不接受 author_reasoning。应用铸造 pending `work_skeleton_suggestion` 候选，title/body 逐字来自原工具参数，rationale 唯一消费已验证的 judgment.narrative（同响应原生 content 原字节），退役 revision.author_reasoning 副本及其优先回退。投影 accept/discard/edit 动作；作者采纳后才写 works（revision 乐观锁），未采纳零工作区写入。
- 与 `work_skeleton_suggestion` 既有采纳链同源；不另建平行资料表、不改 `world_setting` 记忆语义；来源/候选/采纳/幂等沿用 AU-12 既有边界。

**D. report_capability_gap：保留 Q3B 的结构化缺口**

- 工具参数必填 dialogue_goal、missing_effect，不接受 author_reasoning；可选 alternative_operation_refs 只引用当前真实可用操作。同响应原生 content 是唯一作者说明，缺失效果与有证据的可行替代仍遵守现 AuthoringTaskPolicy，不因通道迁移推定新能力。
- 投影既有 capability_gap 事实/回复；不派发近似创作能力、不产候选、不写 canon，不伪造成功的业务 ToolResult。
- 事实尚未读取应先 explore；不能用缺口报告代替取证。可机械核查的可用操作矛盾按统一有界纠错处理，不增加无限自评调用。
- 普通文本不机械猜 capability_gap 标签；本工具承载已有 Q3B 状态，不恢复 reply 的第二次分类调用。

三个业务输出工具只在需要对应结构时调用；状态/失败/重放按 §2.2.3a，名称为目标接口，schema/codegen/handler/页面证明归 B26 CP2–CP4。本轮只改文档，不改 JSON Schema 或代码。

#### 2.2.3 响应映射与副作用原子性（J1–J4）

| call_site / 同响应 tool_calls | 归一操作 | 处理 |
|---|---|---|
| 对话判断：[]，content 非空 | reply | 整段 content 即回复；reply_included 由非空内容判定；仍建立 primary DialogueFrame，按 VS-00D §11.4 标明 casual_reply 展示默认及未知模型判断；candidate_directions=[]，无默认业务动作 |
| [propose_creative_directions] + 非空白原生 content | creative_directions | 原工具参数投影真实方向卡，原生 content 仅作同源作者说明，不从自然文本猜方向 |
| [propose_work_profile_revision] + 非空白原生 content | work_profile_revision | 校验显式 field/value→pending work_skeleton_suggestion 候选，rationale 取同源原生 content，不直接写 works |
| [register_author_content] + 可选原生 content | author_content_registration | 来源验证→保真候选或返回已有对象→completed/stopped；原生 content 仅作说明，不充当作者源原文；等采纳的是候选，不是 awaiting_author 的 run |
| [report_capability_gap] + 非空白原生 content | capability_gap | 初始/续行均 completed/stopped，原生 content 说明缺口；明确 goal_unfulfilled，零新业务写，不自动续行或隐式等作者 |
| [ask_author]（对话/续行） | await_author | 按 2.2.2 A 投影、绑定、回传 |
| [judgment_decision{action: execute, capability}] + 非空白原生 content | execute | 原生 content 仅作判断说明；既有 dispatch 的能力/对象/权限/预算重新校验 |
| [judgment_decision{action: explore, explore_request}] | explore | 验证原始唯一调用与完整参数；不创建作者正文/来源/reply_record，真实观察与系统阅读进度返回后再判断 |
| [agent_plan_draft]（判断或相应计划调用点） | plan | 同一原生调用承载完整计划与整体作者说明；版本、已完成前缀及内联metadata保持，合法只读计划同样保留说明，不另发plan_requested |
| [agent_plan_revision]（相应计划修订调用点） | plan_revision | 消费真实模型计划、修订说明及来源，缺结构不能用文本替代 |
| 空 content 且无工具、控制工具缺合法 content 或仍含 author_reasoning、错 profile 工具、重复工具、未定义组合、ask_author 与其他工具同返、旧判断 reply/await_author 枚举、native chapter_read 等第二入口、必填缺失 | protocol_violation | 同一任务/来源/权限下纠错一次；仍失败诚实失败，零业务派发/写入 |

普通回复不规定“意图说明＋空行＋正文”，不解析空行/标题/列表/关键词来补业务结构。无工具仅在对话判断可结束普通回复；起草与修订调用点须给各自结构。

judgment_decision 的完整闭合分支由JudgmentDecisionToolContract持有：execute的工具参数要求action、dialogue_goal、capability，不接受author_reasoning，作者说明另由同响应原生content提供；可选目标与段范围按实际目标契约校验；explore只接受action与explore_request。平面根object供应字段并集，公共required仅action，不能据此放宽实际分支。reply_included、author_narrative、reason、record_only及回复/登记专属字段不作为旧协议入口；未知、跨分支或互斥字段拒绝。作者正文唯一通道见§2.2.4。

整组响应先验证再派发，非法双工具不能部分登记/执行后再报错。重试保留作者输入、合法来源、目标版本、范围和权限；新provider_call_ref单独留痕，不与前次叙事混绑。失败Provider输出与原参数保留审计，未经接受的模型正文不提前发布；不把失败或结构状态改写成模型完成说明。来源与幂等校验不依赖prompt自觉。

##### 2.2.3a 确定的结果、失败与恢复（F2）

以下 run 状态使用现有枚举，不新建长期目标状态机。Run.phase 与 TurnResult.phase 是不同字段。机械结束可以用现有 terminal/settle 通路；不得为结束缺口回复而伪造 goal_satisfied 决策或继续使用 run_completed 恒带 goal_satisfied 的旧默认。

每个持久 TurnResult.trace_summary 记录 operation_code、outcome_code、source_input_ref、operation_key 及实际 effect_refs；truthfulness 按真实业务副作用填值。native 工具调用数与业务工具 dispatch 数分开统计：前者进 Provider 元数据，consumed_budget.tool_calls 沿真实业务工具语义，不把登记/提问重复算 writer 调用；provider_calls 一律真实计数。

| 结果 / 原状态 | Run.status / Run.phase | TurnResult.status / phase 与事实 | 事件、持久化与下一步 |
|---|---|---|---|
| 普通回复合法（running） | completed / stopped | conversational / dialogue；reply_delivered；不推断作者目标已满足 | 持久原话/trace 后 run_completed；新输入起新判断，不自动续行 |
| propose_creative_directions 成功 | completed / stopped | conversational / dialogue；directions_proposed；真实方向与可操作源，零 canon 写 | 原方向 ID/来源持久，刷新重用；选择是后续作者动作 |
| propose_work_profile_revision 成功 | completed / stopped | conversational / completed；candidate_created；pending 立项修订候选，零 works 写 | 作者采纳后才回写 works；拒绝/未采纳零写，重复请求幂等 |
| register_author_content 首次/合法重登记 | completed / stopped | conversational / completed；candidate_created；pending 候选、字节来源，零 canon 写 | 候选与 assistant Interaction 同提交边界；作者采纳是独立动作，不让本 run 假等待 |
| register_author_content 来源已有 pending | completed / stopped | conversational / dialogue；source_already_pending；引用已有候选，不新增、不采纳 | 复用原来源的合法动作，不伪造 source_turn_ref 或重新登记 |
| register_author_content 来源已 accepted | completed / stopped | conversational / dialogue；source_already_accepted；返回真实已采纳版本，不宣称本轮发生写入 | 不生成新候选；保留实际版本/编辑后正文和来源 |
| report_capability_gap（初始或续行 running） | completed / stopped | conversational / dialogue；frame_type=capability_gap；outcome=capability_unavailable；goal_unfulfilled；零本次新写 | 持久模型说明、缺少效果/可用路径，run_completed 的 reason_codes=capability_gap_reported/goal_unfulfilled；不发 goal_satisfied，不接着执行未完计划；后续作者请求是新判断 |
| ask_author 成功 | awaiting_author / stopped | options非空为 needs_selection、空为 needs_clarification；phase=awaiting_author；waiting_for_author、author_question 与回复动作 | 先持久问题再广播/停机，按 A1–A3 恢复；不自动再调模型 |
| 有效 author_choice 回答 open 问题 | running / planning | 先返回动作 ack，不伪造最终 TurnResult；question=answered，input 保真 | goal.version 增1且预算不清零；同 run 重入判断；后续结果另行记录 |
| malformed/非法组合/来源不合法等，在本次允许纠正内 | running / 原阶段 | 不发布成功业务结果；本尝试无新候选/写入 | 同任务、来源、范围/权限下纠错至多1次；不因换错误类型重置次数 |
| 纠正仍失败或业务前置永久拒绝 | failed / stopped | failed_recoverable / failed；具体 protocol_violation/source_invalid/operation_rejected；无本次副作用 | 记录 run_failed/失败 Interaction；同 run 不自动恢复；作者新请求可重试 |
| 业务提交/结果持久化失败 | failed / stopped（能落盘则持久） | failed_recoverable / failed，outcome=persistence_failed；不广播可采纳成功结果 | 回滚本提交；数据库不可用时仅诚实瞬时失败通知，不宣称恢复记录已保存 |
| 提交前取消赢得串行裁决 | cancelled / stopped | cancelled / cancelled；本次未提交效果为零 | 原输入保留；迟到 provider 响应只审计，不产候选/问题/动作 |
| 完成提交后再取消 | 保留已完成终态 | 返回 terminal/no-op，已提交候选或回执仍真实存在 | 不删除已提交结果，不谎称“没有任何产出”；不再次执行 |

失败/缺口不撤销本 run 早先已提交的其他候选或事实；表中“零写”指当前操作，回执须列已保留效果，不能用统一失败文案否认先前成果。completed 的 failure_ref 为空，真正 failed 时写具体失败引用/代码；gap 通过 outcome/reason_codes 表达未满足，不冒充技术故障。gap 结束是“诚实报告已完成”，不是创作目标完成；除有独立证据外，上表普通回复/方向/登记也不自动附 goal_satisfied。

**R08 S4 交付终态与候选主权（2026-11-30，作者确认重构）**：目标完成依真实当前计划交付证据核定，运行 completed 不等于作品已采纳或质量完美。当前创作目标的有效候选已经正式交付，质量 confirm/adoption_review/warn 是候选裁决属性，不因其存在重新规划、自动生成替代稿或伪造 ask_author；正常机械收束，保留评审及实际可用动作，既有 block/不可覆盖/未评审/版本/权限边界不降级。真正未完成的任务、必须回答的问题及预算/材料阻断仍沿现终态。ADR-0019 明确禁止普通 TENTATIVE→SUPERSEDED，且现会话 WorkSessionRepo.adoption_state 以真实持久 pending/resolved 为权威，旧 CP3b 仅删 run refs/发替代事件从未成为该生命周期事实。因此退役自动替代已正式交付候选的旧机制，不另建一种 TENTATIVE 替换状态；已提交候选不因模型续行、预算、失败、重规划或新候选产生而被撤销。合法作者修订/采纳/放弃与实际 canon 版本替换走现 owner，提交成功才改变权威状态。改进内部未提交稿仍沿现 Writer/Evaluator 及有效纠错机制；需要后续创作按真实目标/作者授权、预算与既有候选修订能力处理。历史原件只读保留，不继续生产虚假替代事件。此裁决取代旧 D2 confirm 作为运行阻断和 CP3b 预算前移除待采纳引用的口径；旧测试须迁移目标判据而非保留双轨。

**R08 专业创作完成资格统一**：沿既有 AgentObservationAssembler 主产物交付 proof 与 JudgmentPlan EX07，当前计划每个必需创作产出须由真实成功工具结果、同 run/goal/plan/计划步骤、实际已完成 runtime 交付步、合法主候选类型/对象/意图与完整 item 集共同证明，正式结果提交裁决不一致时不授予 proof；仅 cursor 耗尽、任意 artifact_created、旧 goal/其他步骤/伴随产物不能满足目标。各专业 flow 复用同一完成证据，不建立新状态机。质量修订的生成与最终交付跨步时，最终正式 TurnResult 必须保留真实原 ToolResult、绑定实际已执行计划的产出义务和当前 goal；不能由候选列表补造 artifact_created 完成证明。有效历史交付仍保留，不将作者随后合法采纳/放弃混同未曾交付。运行资源、既有作者裁决、质量阻断及后续合法纠错仍由现责任层管理。

**R08 统一计划修订与续行裁决（第三组）**：同目标偏离、计划耗尽及作者新目标均复用 AgenticPlanDraftPlanner 的 agent_plan_revision；一次原生响应只选择真实修订计划、既有 ask_author 或 report_capability_gap，校验真实当前工具集合/来源/正文位置后才交付。计划仅在实际修订提交后消耗 replan；问题/缺口不制造 plan_revised，沿现 AuthorQuestion 与 goal_unfulfilled 终态。应用从实际导航及缺失交付义务计算 resume_index；同目标保留此前缀，新目标自身从0推进，不以历史结算步数或 continue guidance 合成执行步骤。任何具体执行仍经过现预算/权限/使命/目标版本门；候选阻断不撤销旧成果。linked plan/observation refs 不冒充实际已读材料。旧 continuation_decision 独立模型协议及合成步骤退役，保留历史证据，不重放旧响应获得当前资格。

**实际交付与完成声明（2026-11-18，R03 实证修订）**：上述边界同样约束普通讨论回复，不只约束工具结果叙述。作者要求多个对象或维度时，完成声明须对应实际已交付内容的覆盖；共同材料不能自动替代所要求的差异比较，共同内容确实适用时可合并表达，不强制重复排版。未交付或证据不足部分应具体保留，不能因偏好选择、承诺、摘要声称或运行结束而关闭；已经交付且有来源的部分也不应被否认。静态规则沿现役 `AuthoringSemantics.shared_rules/0` 单一真源进入判断/专业消费者，不新增目标状态、专用内容审判器或场景识别，不把文学质量硬编码成协议合法性。确定性测试只证明责任规则进入真实请求，实际内容及完成声明仍须独立语义审查；加强规则不等于证明模型必然遵守。

副作用与恢复：
1. operation_key 绑定 run、source_input_ref、goal version、step、有效 provider_call_ref 与 native tool_call_id；一个输入/step 的结果槽只允许一个有效提交，整组响应校验在前。相同响应重放复用既有 artifact/question/direction IDs，不再铸造。
2. 新候选/方向/问题与 assistant Interaction/源 trace/operation outcome 在发布前可靠保存；运行终态以该已提交 outcome 为依据落盘。若仅终态事件/广播丢失，恢复只补记终态与重播持久结果，不重新执行。发布失败但提交成功不得按“未执行”回滚或再调模型。旧来源去重与 operation_key 去重同时保留。
3. payload 记录丢失、运行失活或取消时按 durable facts 裁决，不把“文本曾流出”当已提交。无法确认提交结果时先查持久结果槽；不得盲重试生成新产物。bounded 死 run 不复活，durable 按既有 checkpoint 恢复。
4. 业务来源失败允许一次有依据纠正；无法补全合法来源且模型需要作者决定时只能返回 ask_author。若已形成永久拒绝/失败终态，后续由新输入处理，不在失败分支偷偷转 awaiting_author。
5. 原有 schema/runtime/trace 需同批校准上述枚举使用、状态事件和完成 reason；这是 B26 CP2/CP3 的实施内容，本次不改代码或 JSON。

#### 2.2.4 叙事绑定与结果判断

- **2026-12-04 R08 M18 实模前向裁决**：独立 M18r3 已实际供应历史作者原文，模型两次选择正确来源的原生登记调用，仅因没有另写过程说明遭拒。登记的业务交付是同源保真候选或既有来源的真实复用结果，不是模型说明。沿 execute 的现有 optional_content 机制，register_author_content 的原生 content 可缺失（nil/空字符串），若提供仍按原正文合同校验并保留；禁止空白占位、伪造模型说明、改写来源、跳过来源与持久物化校验。应用事件只记录真实判断事实，frame 绑定同一次 provider_call_ref，非空正文义务继续适用于普通回复、问答及其它原必填说明操作。无说明不授予采纳；旧失败原件不变，须重新冻结实模验证。
- **2026-11-25 R06 前向通道裁决**：普通无工具reply仍消费原生content；judgment_decision.execute、register_author_content、propose_creative_directions、propose_work_profile_revision、report_capability_gap的唯一作者正文固定为同响应原生content，工具schema移除并拒绝旧author_reasoning字段，包括null。通道由工具职责静态确定，不能按哪份更完整、自然或干净动态选择，也不提供旧字段回退。
- ask_author仍仅以question交付完整问题；agent_plan_draft/agent_plan_revision（包括判断内的计划及独立计划）与chapter_mission/planning_mission仍仅以原工件author_reasoning交付说明。上述保留工具的content只能为nil/空串，非空含纯空白仍拒绝；不因控制工具迁移而改变强制使命工具或引入第二模型调用。直接explore的无正文边界见下一条。
- 控制工具的原生content须为非空白字符串，完整原字节经现AgentNarrativeSource绑定同次真实ProviderOutput，并另核原工具名、真实call_id映射及完整arguments与该响应一致；不能借另一响应同文替代、裁剪前后空白、清理占位行、拼接或补写，也不能复用普通reply的占位清理路径。未知或不合格来源整体拒绝。判断事件、reply_record与候选rationale消费这份已验证narrative；有工具的响应仍是structured_tool，不因正文来源为content而冒充无工具plain_text。通过完整接收前不向作者发布。
- 本修订沿原2次实际Provider上限、同call拒收回执及原作品/目标/来源/版本/范围/权限门；正文通道不授予业务效果或采纳权。旧ProviderOutput、canonical、失败回执与页面证据原样保留，按其实际source_type及字段如实验证/回查；历史工具字段来源可读不构成新控制工具的旧参数接收分支，不重写旧响应或重签旧验收。reason回退保持退役。
- 直接explore是结构化读取请求，不创建narrative/narrative_source/reply_record；额外作者字段或非空content拒绝并保留原调用纠错。原始唯一call验证、provider_result、tool_call_id、transcript和计数保留，实际阅读状态由现exploration_observed系统事实表达。所有合法AgentPlan的整体说明照常发布，不因只读或内联隐藏。需要作者正文却没有合法原话时仍诚实失败，应用不能拼写模型说明。
- 同源是必要条件，不替代 B27 的任务/对象/范围/效果一致性。无工具文本的认知记录按 VS-00D §11.4：保留原话与 supplied evidence，不从文本抽模型判断字段、不伪造 used_context_refs；必要结构化业务判断才使用对应工具。文学质量由模型据证据判断，不靠关键词/schema 合法判质量达标。
- 不要求暴露私有 thinking；本节只处理作者可见文本和工具结构。
- 协议错误、未合理取证、真实能力缺口分别记录；不全归模型质量债，也不因模型质量不足恢复两段式降级。

#### 2.2.5 不变量

- I-SC-1：叙事/动作同一有效响应来源，非法/纠错尝试不混绑。
- I-SC-2：模型停等唯一 ask_author；每次均持久问题 TurnResult 和系统自由文本动作，非空模型选项另行投影；无选项/刷新/重传不丢 question_ref、goal version 与提交身份。运行时停机沿原机制。
- I-SC-3：生产判断/计划只有 auto 单调用，不按 provider/model/env 选旧协议。历史文档/隔离离线基线不是生产兼容，旧入口不得参与生产编译/派发。
- I-SC-4：按实际主调用、取证后判断、补计划、重试计数，不硬编码“作者一轮=1”或“判断恒2”。
- I-SC-5：同 call_site/profile 连续轮静态 schema/规则前缀稳定，动态对象/权限不假冻结；保留 VS-00I 与 L4 置尾。
- I-SC-6：普通回复零工具/零业务副作用；方向/登记/缺口只来自明确结构工具，禁止从自然文本猜授权/来源/动作。
- I-SC-7：探索只有封装入口，参数/目录/实现同源；任何副作用前整组验证，原 Orchestrator/采纳门禁有效。

#### 2.2.6 B26 / B27 分工与实施依赖

共同任务输入语义真源为 [VS-00D §11](VS-00D-ai-guided-authoring-contract-pack.md)；本节只定义工具/profile/映射，不各自再维护一份语义定义。

| 工作 | 负责 | 交付 |
|---|---|---|
| 工具 schema、合法组合、结构化业务输出、ask_author、分派/回传、计数/重试、删除双协议 | B26 | 消费 B27 任务语义，保留全部现有业务链 |
| 输入组成、规则真源、能力效果说明、必要提问/取证、跨阶段目标/范围 | B27 | CP0 先设计，共享入口随 B26 一次迁移，不建前置 Router |
| writer/修订/评估/摘要/盘点/叙述与重试的角色整合 | B27 | 共享入口稳定后完成全调用点矩阵，不能只改判断即收口 |
| 全章/角色/结构维护、无明确问题动作的一般多 run 输入归属 | B28–B31 | B26 明确问题的空选项/绑定/恢复独立验收，不以 B31 为前置；不能用文案冒充业务能力 |

顺序：共同设计（B26 CP1＋B27 CP0）→ 共享入口一次迁移（B26 CP2＋B27 CP1/CP2）→ B26 协议/业务保留验证 → B27 专业调用迁移 → B27 语义对照与共同真实页面 → 各自门禁/台账。两项保留独立验收；不先落旧规则的单调用版再重写第二遍，不在双协议生产入口叠 B27 补丁。 B26 的机制通过条件是 QA/OUT、旧业务保留及自身页面/门禁；B27 另需满足 B27 §6.1 语义门槛和全调用点矩阵。B27 模型质量失败不能伪报 B27 done，也不抹掉已有 B26 机制证据；对外宣称联合修复闭环必须两项都满足。

#### 2.2.7 验收矩阵与证据边界

- J1：普通回复不靠空行/固定开场且无默认动作；明确方向工具产可点击方向并在刷新/后续对话保留来源；缺口工具保留 Q3B 结构事实。
- J2：当前/历史原文、缺来源/跨 scope、已有 pending/accepted、全放弃再登记、先收下不展开；字节/去重/刷新/作者采纳完整保留 Q3C/Q3D，不以“注册了工具名”算通过。
- J3：初始/续行 × 有/无 options × 选项/系统自由文本；每次有真实源动作；刷新、ack 丢失、相同提交重传、同身份异内容、并发答复、取消先后、过期/跨 run、bounded 失活、durable 未就绪均断言 A1–A3 状态与恢复；不依赖 B31，无 continuation.await_author 第二入口。
- J4：只经 judgment_decision.explore 读取/分页/返回观察再判断，直接 native 探索调用拒绝；非法组合零部分副作用。
- F2 结果矩阵每行都须有局部测试；普通/方向/登记成功、已有 pending/accepted、初始与续行 gap、空选项提问必须有真实页面。协议/来源错误与持久化/取消/重放通过外部 test/support 故障场景或边界测试补齐；断言当前副作用与先前已提交效果分别真实，不能统一“零写”掩盖历史。
- F3 普通回复 trace 逐项核验：primary frame/turn/trace 引用完整，保存提供材料与覆盖范围、原始回答、来源；没有结构化模型判断时明确 not_provided，不能把 casual_reply 或 supplied refs 当模型实际意图/引用。取证后收尾保留整轮真实工具记录；结构业务输出保留字段级来源。
- 所有确定性协议/状态/来源/恢复矩阵 100% 通过，任一误路由、重复副作用、原文字节漂移、虚报采纳/完成或未授权写入均阻断；真实模型 B27 通过标准以其 §6.1 为唯一口径。
- 先证明合法组合、计数、来源/无副作用、N-NARR/I1/I2/I3/缓存与业务保留，再评价自然语言质量；必要取证不算冗余调用。
- 对照分旧协议＋旧规则/单调用＋等价规则，以及单调用＋旧规则/单调用＋整合规则；旧协议基线只在隔离脚本或历史 checkout，不保留生产开关。报告分母、超时/失败、版本、上下文，不把排除超时后的比例当总体胜率。
- 外部驱动当前真实 Tauri 输入、点选、采纳、刷新、追问，保留截图/WS/app JSONL/持久来源/usage。替身证明状态链，真实模型证明自然语言质量，两类结论分开。

#### 2.2.8 现有承载与最小增量核对（2026-10-24，设计审查）

核查基线：HEAD `60f7c553` 加本轮开始前既有文档 WIP；生产仍为两段式。以下定位用于 B26 CP1 / B27 CP0 共同评审，新增字段均为目标，不代表 schema、处理器或 UI 已支持。

| 契约面 | 已有载体 / 实际消费者 | 必须同批迁移的增量与证明 |
|---|---|---|
| 模型工具输入 | application 的 `JudgmentProtocol`、`AgenticPlanDraftPlanner` 生产构造器与解析器 | 按 §2.2.1–3 的固定 profile/封闭 schema 构造，整组校验后派发；不得只改探针或保留 reply/await_author 旧入口。捕获真实构造器请求验证 schema/hash、auto、计数与非法组合零派发 |
| 普通回复认知锚点 | domain `DialogueFrame`、application `DialoguePlanningService` / `TraceWriter` / `TurnResultBuilder` | primary frame 保留；`no_tool_requested` 及来源语义先与 ADR-0001 修订联合接受。`evidence_summary` → `frame_summary` / `trace_summary.reply_record` → 持久/回放按 VS-00D §11.4 传递，不从文本补分类 |
| 问题与源动作 wire | `schemas/foundation/turn_result_v3.json` → `frontend/src/generated/foundation/turn_result_v3.ts` → `frontend/src/lib/schemas.ts` / `turnResultWire.ts` | 在现有 v3 schema 明确定义 `author_question`、available_actions 的 `question_ref/expected_goal_version/response_kind/label` 与对应条件；action_type 现为字符串，新增 author_choice 不需全局枚举。原生选项与系统 free_text 的必填/禁止字段按 A1 区分；codegen 后用真实 JSON 解析往返证明不丢字段 |
| 作者回复输入 | domain `AuthorActionInput.payload`；web `WorkspaceChannel.handle_in("author_action", ...)`；application `ActionValidator` | A2 的 submission/question/version/text 放既有 payload；response_kind/label 只信持久源动作。输入 DTO 无需为客户端新增权威 response_kind；application 补问题/版本/运行权威和原输入摘要校验，web 仅适配/分派，不直连 Repo |
| 问题、回复与结果持久化 | `Interaction.content.turn_result`、AgentEvent、`AuthorActionReceiptRepo`、`AgentRunService.steer_submission` | 现有 receipt/steer 可复用，但没有证据表明已经满足 A2 的原子提交、问题串行裁决与一次 goal 推进；同批接仓储事务/恢复，不新增问题表。重复/冲突、提交前后故障、ack 丢失按 QA/OUT 验证 |
| HTTP / Channel 恢复 | application `WorkSessionService.resume/show`；web `WorkSessionsController`、`WorkspaceChannel.join`；frontend `sessions.ts` | 增加独立 `open_author_question_turn_results`，不借 pending_adoption 集合。问题项复用生成的 TurnResult schema，集合只组合该 schema 并推导类型，不手写第二份问题形状；跨 transcript 分页、多个 run、历史只读和已回答重复回执均验证 |
| 前端问题交互 | 当前真实 WorkspaceChat 的 TurnResult 消费与 author_action 发送链 | 选项与绑定输入来自源动作，固定入口文案进 copy.ts；先读对应 UI 设计/Pencil 再编码。恢复不选 latest run，不从文字造动作；外部 Tauri 点选/自由输入/刷新验证。不得新增 card_type 或验收专用 DOM hook |

当前 v3 顶层 `additionalProperties=true`、`trace_summary` 为开放对象，仅说明可容纳未知数据；不能代替生成类型、嵌套动作字段校验、服务端合法组合和消费证明。`author_question` 目前没有显式 schema，`ActionValidator` 只检查已有 scope 字段；不能据“action_type 可传字符串”宣称完整提问链已具备。

冻结顺序：先接受 ADR-0001 来源语义修订及本节/VS-00D 的联合设计，再在 B26 CP2＋B27 CP1/CP2 一次迁移上述共享消费者；schema/codegen/解析测试与 handler 同批，不单独交付无人消费的新字段。完整 CP0 请求捕获/模型矩阵和真实页面证据仍按原任务推进，不以本静态核查销账。

## 3. AgentStep

每个 `AgentStep` 最多对应一个可执行 action。

```yaml
step_id: step_xxx
run_ref: run_xxx
sequence: 2
status: completed
goal: 设计主要反派
micro_plan_ref: mp_xxx
decision_ref: decision_xxx
tool_request_ref: tq_xxx
tool_result_ref: tr_xxx
observation_refs: [obs_xxx]
state_snapshot_ref: snapshot_xxx
attempt: 1
idempotency_key: run_xxx:2:character_design:input_hash
```

每一步都必须重新经过：

```text
MicroPlan → PlannerBoundary → GateOrder → ExecutionOrchestrator → ToolRequest → ToolResult
```

每一步还必须记录可审计的 `state_snapshot_ref` 与 `idempotency_key`，至少绑定 `work_id`、`session_id`、`run_id`、step sequence、tool name 和 goal version。durable run 的 checkpoint v2 还可绑定 `work_revision`、`target_revision_ref`、`target_revision`；恢复入口拿当前事实版本比较，若作品事实、目标版本或目标存在性不一致，必须进入 `awaiting_author`，不得静默继续执行旧 snapshot。

## 4. AgentObservation

Observation 是压缩、可引用的 step 结果摘要，不是自动作品事实。

```yaml
observation_id: obs_xxx
run_ref: run_xxx
step_ref: step_xxx
observation_type: character_roster
source_ref: tr_xxx
summary: 当前已有 3 个角色。
structured_payload: { character_count: 3 }
evidence_refs: [tool_result:tr_xxx]
confidence: 1.0
```

Observation 必须有来源和 evidence refs；不得把完整 ToolResult 原文无限塞进后续 prompt。

### 4.1 求证观察与证据因果（2026-10-27，VS-00K Proposed）

Observation 继续是压缩、可引用的运行结果摘要，不自动成为作品事实。用于作品求证时，还需在 `structured_payload` 或等价既有载体中保留可获得的以下信息；无法提供的字段必须显式未知，不得补默认值：

```yaml
requested_by_provider_call_ref: 触发本次读取的模型请求（目标语义，字段名实施时冻结）
work_ref / authority / source_revision
coverage: 页码、offset、读取范围或明确覆盖缺口
freshness: 当前有效 / stale / unknown
outcome: observed / empty / ambiguous / failed / partial
```

每次求证必须能按同一 run 重建有序链，而不只是证明工具曾执行：

```text
model request / AgentPlan revision
→ 只读 ToolRequest 或内联探索步
→ ToolResult / Observation
→ 后续真实模型请求中的观察或安全投影
→ 输出 used_context_refs / 信息缺口 / 最终处置
```

对创作 run 的补充约束：

1. 规划、正文和修订 profile 均可由模型按实际需要排入只读探索步；不强制每个 run 都探索，也不允许 APP 为“完备性”按领域关键字强插统一步。ADR-0025 的唯一 explore 入口不被第二套 native 工具取代。
2. 模型的“知识/证据未就绪”与 `report_capability_gap`、D7 的应用可判确定性缺口分层。它进入 judgment 续行或 evaluate+replan，可选择继续求证、ready、诚实降级或 ask_author；预算耗尽不得伪装 goal_satisfied。具体新信号由 ADR-0030 承接，不直接改写 Accepted 的 D1–D7。
3. Base 公开 refs 与本 run 实际观察 refs 构成可引用证据集合；`used_context_refs` 越界须留下 unbound 记录，未返回自报告时记 unknown。ref 只存在 registry/DB 但未进入实际请求，不算已见证据。
4. 探索执行继续只读，act 步重新经过 MicroPlan / Orchestrator gate；观察与推理不直接写 canon。恢复优先重建观察与版本，不依赖旧 prompt 残留；replay 默认不重调模型。
5. 验收除了步骤/provider 计数，还须断言 Base 内容、模型求因果、观察版本/覆盖、后续真实请求、used refs 与最终处置。真实模型自然输入下的自主求证与 stub 接线分证；Base 已足够时不强制探索。

完整方案见 `VS-00K-evidence-seeking-authoring-contract-pack.md`、ADR-0030、B39、AU-15。本节不表示当前 profile 已全部开放求证。

## 5. AgentEvent

`AgentEvent` 是 author-safe 活动流，不是 `TurnResult`。以下示例展示实际读取完成后的系统事实。依§2.2.4与B87 §16.27，直接读取的exploration_observed不创建author_narrative或author_narrative_source；合法计划的模型说明按其自身事件与来源保留。

```yaml
event_id: evt_xxx
run_ref: run_xxx
step_ref: step_xxx
sequence: 7
event_type: exploration_observed
visibility: author
summary: 已读取当前角色阵容，发现已有 3 个角色。
reason_codes: [character_roster_loaded]
refs: [obs_xxx]
emitted_at: ...
```

46§9工作详情运行中先显示同一assistant turn的结构性工作态骨架；该骨架只能由状态、阶段轨道和工作详情入口等结构UI组成，不得代写模型推理。作者正文按§2.2.4与B87 §16.23/16.27先完成接收及实际来源校验后发布，早期“chunk到达即显示作者正文”的口径不能绕过现边界，也不允许先展示后清洗。直接读取的exploration_observed保留真实系统阅读事实，不要求每次读取制造模型说明；合法plan_drafted/plan_revised及其他作者交付保留原模型说明和来源。普通ProviderRun/ProviderEvent/ProviderOutput事实继续归developer detail；作者面不泄漏raw prompt、chain-of-thought、provider private reasoning/thinking、密钥、未脱敏memory、完整ToolRequest或native工具参数。历史CP6采集事实按原源码保留，本段不将其改签为现役正文接收证明。

## 6. AgentRun 资源与授权事实（旧 AgentRunPolicy 已退役）

**U3-E 现役 owner（2026-12-03）**：重复 `AgentRunPolicy` 及 `agent_runs.run_policy` 退役；构造与恢复直接验证 `AgentRun.authority_scope`，资源仍由 `AgentRunBudget` 准入，`budget` / `consumed_budget` 是唯一 run 额度事实，步骤 patch 只更新实际允许工具与计划版本，不从模型计划重授额度或写权限。历史 migration/审计与作者内容保留原件，前向 migration 仅删除无权威职责的重复列；不重新启用旧 wall-clock/retry/no-progress 固定配置，不扩大 B91。

**历史初始策略示例（非现役配置或审计字段）**：首个 profile 曾使用 `bounded_small_v1`。现役入场预算以 `AgentRunBudget.entry` 与作者明确限制为准，恢复策略为实际 `AgentRun.run_mode`，不再维护该旧策略名：

```yaml
max_steps: 5
max_tool_calls: 4
max_provider_calls: 3
max_replans: 1
max_retries_per_step: 1
max_elapsed_ms: 120000
max_pending_artifacts: 3
no_progress_threshold: 1
allowed_tool_refs: [character_roster, character_design]
durable_promotion_policy: disabled
```

**历史 backstop（已由 §6.1 的 B91 增量契约取代，不再作为当前目标判据）。**

`max_pending_artifacts` 是候选预算 backstop。正常路径仍由模型返回
`goal_satisfied` 完成；若 `pending_artifact_refs` 已达到预算，而下一步
planner 仍提议 `execute_step`，runtime 必须记录该模型提议，然后不执行新的
step/tool，改由系统裁决以 `goal_satisfied` 完成 run。该裁决必须留下
`candidate_budget_exhausted` 与 `model_requested_extra_candidate` reason code。
原批次的单候选创作 profile（`character_design_with_context_v1`、
`prose_drafting_with_quality_v1`、`plot_outline_with_context_v1`、
`character_evolution_with_context_v1`、`world_building_with_context_v1`）预算为 1；
`prose_revision_from_findings_v1`、conversation、readonly 与 provider progress
保持默认 3，避免截断候选后的 revision finalize 或非候选路径。

ADR-0023 后，创作档 `max_replans` 默认提升到 2，conversation / readonly / provider progress 维持 1。当前 CP2 偏离信号验收均只消耗 1 次 replan；若重规划预算耗尽，runtime 必须进入 `awaiting_author` 或既有预算终止语义，不得恢复固定 per-profile step sequence，也不得补发未授权工具调用。

预算计数必须分账：

```text
frame planning
micro planning
writer
evaluator
revision writer
step planning
final synthesizer
```

### 6.1 B91 多轮多步与唯一资源账（2026-11-26 作者确认方向，CP0 实施契约）

本节为 B91 的增量目标，细化 §1、§3、§5、§6、§8–§10；旧 profile 数字与历史验收只说明当时实现。与 VS-00L §16.7 联动。B91 CP1–CP3 尚待实现/验证，不能据本节声称当前运行时已具备目标能力。既有作者授权、版本、采纳、bounded/durable、真实来源及单动作 re-gate 不降级。

**身份与顺序（不新增 Round/TurnRun/Step 表）。** 一次作者输入或绑定作者动作有真实 source ref；AgentRun 绑定 workspace/work/session/parent_turn_ref 与当前 goal.version，内部继续不是新作者 turn。运行轮是同一 run 中一次明确开始、持续执行、到有证据停止的段，第一轮由 run_started，后续轮由已停止后合法继续/续轮的持久化 AgentEvent 开始事实锚定；用既有 run_id + event sequence 标识（原 event payload 承载必要的原因、goal.version 和轮归属）。UI 订阅、断线重连、同轮 checkpoint 恢复、角色切换、普通纠错、重规划均不自动起新轮；只有真实边界结束后合法启动新段才产生新轮。无须作者新输入也不得捏造它。steer 仍由 TurnInteractionService 原始记录，更新 goal.version；同轮安全点切换或确需下一轮由真实运行状态决定。轮终态与 run 终态分开；初始零步停止也有轮事实。实际 ProviderRun 沿现 owner_refs 关联轮起始事件及 AgentStep（没有 AgentStep 的维护不伪造），必要的最小身份字段仅在现记录/事件中补齐并同批迁移真实消费者。

- 模型交互步 = 一次新逻辑请求及该响应的实际工具调用/观察/校验结果，纯回答也是一步；角色与 PlanStep 不是模型步。新语义请求或收到拒收后重新推理均是新步。以本步首次 provider_call_ref 为逻辑锚点，step 序由该轮串行准入顺序派生；真实传输重发使用新的实际 provider_call_ref/provider_run_id，owner_refs 关联相同逻辑锚点和实际 attempt 序号，不能复用唯一物理 ref 覆盖原结果。没有派发的拒绝不算实际模型调用，保留准入失败事实；无法确认派发则标记未知，核实前不能释放其占用或假称成功。当前 Gateway/Execution 统一调用 identity、ProviderRunLog 唯一持久化事实边界仍有效；不创建新的消息/运行记录真源。
- AgentPlan.PlanStep/plan_version/cursor 是计划导航，AgentStep 是实际执行/编排单位，ToolCall/ToolRequest/ToolResult/Observation 是独立的真实工具因果。每次具副作用派发仍逐调用重新过门，已完成效果依据真实回执及幂等键判定，不因 transport retry、plan patch、轮切换、steer 或 restore 重做。每个逻辑模型步可有契约允许的零或多个工具调用；不更改现专业单工具 Schema。预算中计划游标不等于累计消耗：现 consumed_budget.steps 为实际 runtime 步计数，execution_steps 目标改为累计已准入的实际执行单位（含计划执行及非计划的真实工具动作，同一单位内模型纠错不增执行单位）；计划导航保持 stage_state 原 owner；author_max_steps/已选 scope 仍是明确作者额度，不能因重规划或重置游标扩大。计数含失败的真实执行，前置拒收不计作成功。兼顾 UI/Why/Replay 的命名、数据投影与作者已授权选择回执，不能把新累计字段装回旧 cursor 语义。

**资源政策（唯一准入、分账不分裂）。** AgentRunBudget 统一派生 run 入场 grant、硬上限、计划成本估算及已有作者扩额动作；AgentRun.budget 为当前有效 grant，consumed_budget 为同一 run 的累计投影。AgentRunServer 串行裁决准入与状态，ExecutionOrchestrator 继续持有执行授权 gate；ProviderRunLog 复用现唯一持久事实与 initialized 准入/派发/终局事务，推广至实际需核账的业务调用（不可把现仅维护来源的特殊 admit_operation 原样冒充通用准入）。优先复用当前执行依赖与回执边界，不把函数/预算回调塞进模型请求，不建第二套费用表。每次实际派发前对同一 run/goal/version/授权/剩余额度和未结算 reservations 原子核准，避免同一步 Writer/Reviewer/纠错/维护分别用同一旧快照余额。占用额度与实际消费区分，终局后核同一 ref 幂等结算，不能执行后用 max(事件计数, 结果计数)掩盖漏记或双算；旧报告 execution_counts 迁为同一实际 ref 的核账/投影，不保留平行真源。ProviderRun.started、实际 request_dispatched、最终输出、失败/cancel/未知结果语义分开。GET /models 等传输探测单独记录，不是模型步。独立辅助文本调用的 canonical IR 仍无伪 run/author；真正从 run 触发的摘要、盘点、压缩/补偿、质量与规划调用在 Execution owner 绑定真实 run/轮并计同一资源账；独立后台维护有自身合法 owner 和有限政策，不能既不归属又漏记或双算。缺身份/来源不能派发新的受控调用。

D4 原生判断链的准入口径（2026-12-03）：初始上下文与无实际执行的判断不预占执行单位；同一 AgentStep 首次真实工具准入时，若尚无该 step 的 execution_unit_admitted 事实，则在同一资源事务核准执行单位与工具额度并持久化两类事实，成功后才派发。计划执行已预准入单位时不重复扣减；同一步多个工具只追加各自工具消耗。执行额度不足沿现作者 budget action 停等，不阻断零单位的判断或纯回复，不凭计划游标推断单位，不虚构 plan_step_ref；前置拒收与准入事务回滚不扣实际工具或未准入单位。仍以真实 provider 派发事实独立核账，未改变 U4 或 B91 全量验收范围。

默认数值策略：不以 WR01 14 POST 推定所有任务需要14次，不换一个任意局部常量。CP0 已用实际 run_spec_for_profile 冻结12种入场 profile、默认/作者步数1/3 共36个 spec（B91 §10.3）；将这组已有 grant 迁为 AgentRunBudget 的唯一入场政策，不运行两套旧新公式。普通判断入口原 grant=28步/6工具/33 Provider；直入正文 profile 原为6/3/11，旧路由切换后会覆盖成8/3/13。目标普通入口保留其已准入的累计资源 envelope，不因选定正文 profile 或计划变短缩为13，也不自动提高到100；这是有意取消中途缩减同一 run 资源的政策变化，而非额外授权。角色范围、候选限制、显式作者 scope 仍按当前实际授权收紧。AgentRunBudget 现绝对硬帽50执行单位/50工具/100 Provider 调用仅作既有安全天花板而不是每次默认 grant，不自动提高；max_replans 依实际有效 profile 和显式 author grant 核定，不把旧估算 +2 或 +4 当授予次数。CP1 迁移冻结的数值并核所有实际入口及明确作者选择，不能依附于删除的探索/纠错次数公式动态改变默认 grant；没有 AgentRun 的独立操作保留其实际有限操作政策，不能假借普通 run 的33额度。grant 真正不足且未达硬帽时使用现作者 budget action 明确增量且不越硬帽；硬帽耗尽则据实停止。无需因内部交换两次就额外打扰作者。计划可用成本估算解释预计不足、建议选择范围，不等同实际资源耗尽；每项准入按本动作需要的维度检查（零工具操作不因工具额度为0而拒绝）。禁止把 pending_artifact 数量、计划耗尽、模型回复、外部测试等待耗尽直接改写成 goal_satisfied。候选上限仅禁止追加超额候选；目标未达、需评审或需作者判断时保留真实状态。

**继续/停止与时间。** 有可修正错误且剩余授权与资源允许时继续当前逻辑链；复用现 progress_signatures/观察/回执，用已证目标/范围/错误细节/实际请求与结果判断新增进展，不以相同 error_code 或任意两次为停止条件，不添加收费模型/关键词路由。重复相同有效输入、同样失败、没有新信息/效果时停止或等待并说明；不同参数/新观察仍可前进。遇需作者、新授权或资源真耗尽，按原状态/动作协议停等；目标证据满足才完成，取消触达实际 Provider，迟到响应可审计而不再派发旧目标动作。单次 Provider deadline/token 上限、run 累计资源、客户端等待/测试观察期限三者独立；本次不凭 WR01 360s 为产品新设 wall-clock 上限，不把未见有效消费者的 AgentRunPolicy.max_elapsed_ms/max_retries_per_step/no_progress_threshold 静默激活成新硬顶，CP1/CP2 核 schema/调用/既有实际策略后删除无效字段或归唯一政策。客户端断开不等同取消；bounded 实际 runtime 丢失继续走 AgentRunService.close_lost_bounded 的条件终态，保留已完成副作用，不承诺跨进程自动恢复；durable 核 checkpoint、版本、资源及真实执行事实后安全续行。同轮恢复不重置预算，不以新的 process/attempt 号伪造新轮。当前协议演进不新增 B77 外部事件/Goal 总线、B89 自动采纳或 B50 多 Agent。

恢复执行约束：Supervisor 原始 init 参数不是 checkpoint，bounded/durable owner 异常退出均不得用旧目标、cursor 和 grant 自动重建。已确认 runtime 丢失时，bounded 的条件终态与开放轮结束事实原子提交；durable 离线恢复先核真实 checkpoint、作用域、版本、累计消费和未结算占用，在同一事务持久化停等及开放轮结束事实，恢复通知只表示已核验的检查点读取，不授予新的执行权或制造新轮。实际能够安全恢复同轮执行的条件仍按原完整 DoD 验收；live 观察/重连与真实恢复执行分开，不能绕过当前 Server owner 改写运行状态或事件游标。

Live 恢复只由当前 AgentRunServer 命令序列裁决，正常观察不更换执行 owner 或开启新轮；恢复通知与状态快照、checkpoint 在同一事务提交后才推进当前 owner。执行中确认过期先进入既有中断的安全点等待（pausing），停止新增授权，迟到旧结果不取得新的交付/推进资格；实际安全点才提交停等及开放轮关闭。过期停等不能消费旧预算选择来恢复旧计划，合法作者新方向沿现 goal.version 和原累计资源续轮。普通与维护阶段投影随实际 worker、目标版本、执行步（维护可为空）和轮锚归属，迟到非当前 owner 的投影不冒充当前创作进展；独立实际 Provider/工具/历史事实保持原归属。

显式作者续行事务：普通 resume、预算继续（含选步/单步）及 steer 由当前 Server 先 staged，作者输入受理（适用时）、新目标版本、真实授权后的预算/计划、轮边界、状态及 checkpoint 同一持久化事务提交成功才发布回执和进入执行。失败保留此前完整运行事实；已受理的输入重传复用原回执，不制造新轮。问题答复继续使用既有 question receipt 原子提交，保存实际 staged 续行后的 run 而非旧停等快照；live stale 停等不能受理旧问题的新答复，其动作投影与受理共用停等原因，已经接受的回执保留。续行事务本身不替代具体作者动作来源与真实资源占用裁决。

预算续轮动作身份由 run_id、当时真实运行轮开始事件 sequence、动作类型派生，不使用累计执行单位或物理调用次数作为身份。当前 Server 只接受与当前已停止轮及实际交付动作严格绑定的 AuthorActionInput，内部由其派生继续模式并核真实资源；不可直接提交裸模式授予执行权。复用既有作者动作 receipt 与完整语义摘要，receipt、授权后的 grant/plan、来源轮与新轮开始事件、run/checkpoint 同一事务提交。旧已受理动作仅回放原受理身份及当前真实状态，旧未受理动作与异语义冲突不得推进当前轮；same-run receipt 核关联的预算扩展事件，不套用 child run 创建身份，不依赖客户端缓存或连接本地幂等账本。

实施与验收按 B91 原 CP1–CP3：先固化可独立推翻的准入/计数/纠错/预算反例并迁移真实消费者，再迁移既有打断/恢复与可见状态，最后实际原生/实模验证。原 §6 的历史 profile 数值与 CP 证据保留；本节不代签原场景或 R17/R08。

## 7. agent_run_start

Planner 可建议一个 primary action：

```yaml
action_type: agent_run_start
run_mode: bounded
profile_ref: judgment_loop_v1
goal: 先读取角色阵容，再设计主要反派
write_intent: tentative
risk_hint: low
```

`agent_run_start` 只授权创建 run，不授权内部 step。`ExecutionOrchestrator` 必须新增裁决：

```text
allow_agent_run
require_confirmation
require_clarification
downgrade_to_dialogue
reject
```

run 内部每个 step 仍独立 gate。

## 8. Bounded Runtime

`novel_application` 必须启动：

```elixir
{Registry, keys: :unique, name: NovelApplication.AgentRunRegistry}
{DynamicSupervisor, strategy: :one_for_one, name: NovelApplication.AgentRunSupervisor}
{Task.Supervisor, name: NovelApplication.AgentStepTaskSupervisor}
```

`AgentRunServer` 持有 run 状态、发布事件、接收 pause/resume/cancel/steer、启动下一 step、接收 step result、更新预算和停止条件。GenServer callback 内禁止同步调用 LLM；step 执行必须走 `Task.Supervisor.async_nolink`。

第一阶段持久化只保留运行审计所需的最小三张表：

- `agent_runs`：当前 run 状态、goal/policy/budget/interrupt、completed step refs 与 terminal 时间。
- `agent_run_steps`：每步的 MicroPlan/decision/tool/observation refs、idempotency key 与起止时间。
- `agent_events`：作者安全事件流，`unique(run_id, sequence)` 防止同一 run 内事件序号重复。

这些表不把 bounded run 升格为 durable `LongRunTask`。CP5 的重启恢复语义由 durable `AgentRun` + `LongRunTask` checkpoint 共同承担。

**B87 R08 U3-C（2026-12-02）**：正式 `artifact_created` / `turn_result_ready` 在交付事务已取得 Interaction 身份后，将同一 `TurnResult.interaction_id` 投影为事件 payload 的 `interaction_id`。持久化和 Channel 作者安全边界继续剥离嵌套结果，保留该真实身份及 run/sequence；HTTP activity、重连与实时事件消费同一事实。不得生成第二个交付 ID、以时间或正文猜匹配。当前运行末段由一个真实锚点消费；未取得精确交付身份时不伪造历史分段，未载入的正式结果保留其原事件归属。失败/取消仍由运行状态权威决定，不以事件/候选出现推断终态。

## 9. Channel Protocol

Agent 路径新增：

```text
user_message → 快速返回 received + run_id
agent_event → 广播活动流
agent_run_state → 广播运行状态
turn_result → run 完成、暂停、失败或 awaiting author 时广播
agent_command → pause / resume / cancel / steer
```

Agent runtime 不持有 Phoenix socket。bounded runtime 通过 Channel 传入的 application-owned event sink 发布 author-visible 事件和最终 `TurnResult`；durable runtime 在 UA-CP5 中复用该 event sink，并在 Channel join recovery 时重新绑定 live runtime 或从 `LongRunTask` checkpoint 广播恢复状态。

### 9.1 B31 CP1 additive：作者输入 → run 绑定、版本前置与恢复稳定序（2026-10-25）

B31 CP1（`1a1fe079`）在既有 `agent_command` 协议上做 additive 扩展，不改既有字段语义、不新增 Channel 命令/问题表：

- **R08（2026-11-29 作者确认）现役 plain steer 提交契约**：`UserMessageSubmission` 在 `command=steer` 时要求 `run_id`、正整数 `expected_goal_version` 及既有 work/session/submission/作者原话身份；同一完整不可变 submission 先存后发，重传不重新选择 run 或版本。缺版本/无提交身份不是合法产品入口，退役旧迁移期兼容。服务端校验真实 work/session、存活执行实例及当前 goal version；冲突 `goal_version_conflict` 零推进/零写入。已提交相同身份、原话、目标及原版本的重传读取原持久回执，即使当前版本已变化；已提交的 steer Interaction 中 `goal_version` 是受理后版本（严格为前置版本+1），据此核同一提交，改版本不算幂等。不新增版本表/第二提交模型。运行中/paused 等合法状态仍可显式调整；未确认 live 或缺少可用目标版本的快照不授予实时输入资格，问题回复及 durable 恢复沿原各自契约。
- **steer ack additive**：成功回执增加 `resolved_run_id`（实际绑定的 run）与 `binding_source`（如 `explicit_steer` / `active_run`），供前端与外部证据核对；既有 ack 字段（`run_id`/`turn_id`/`source_turn_ref`/`goal_version`/`agent_run_state`）语义不变。
- **前端运行选择语义（Q01/Q02/Q05）**：唯一 open author question（且 goal version 与 run 匹配）所属 run > 作者最近交互/focused run > 唯一 steerable run > 否则 null（歧义不自动 steer）。仅当 active run 唯一确定、且会话中不存在其他 run 的未答 open question、且无 pending answer/计划选项时，主输入才走 plain steer；否则主输入按**新请求**（`user_message` 新 run）处理并给作者可见提示。显式问题/选项回复只走 B26 `author_choice`；多 live run 时输入区/停等坞必须可见“输入将发给哪个任务”，歧义时提示选择。禁止以 Map 插入序/广播到达序作为语义依据。
- **JoinRestore/reconnect 广播稳定序**：恢复广播按 `{inserted_at, id}`（reconnect 用 `{created_at, run_id}`）稳定排序输出，保证刷新/重连/外部证据可复现；该序**仅供可复现，不构成前端选择依据**。

`user_message` 不保留同步 `DialogueGateway` / `sync_turn` fallback。普通 reply-only、direct tool 与创作 profile 都必须先 ack `run_id`，再在 AgentRun lifecycle 内完成 context / frame / plan / gate / execute / finalize。`author_action` 仍走专用 action 入口，但不得作为 `user_message` 的旧同步兼容路径回流。

## 10. Interrupt Semantics

Pause：

```text
agent_command.pause
→ interrupt_requested event
→ run.status = pausing
→ 当前 step 返回后停止
→ 不再启动下一 step
→ run.status = paused
```

Cancel：绑定明确 `run_id`，保留已完成 step / event / trace / tentative artifacts，不自动采纳也不自动删除。

Resume：paused run 检查 snapshot 是否 stale；stale 时 replan 或 awaiting author。

Steer：递增 `goal.version`，旧 plan superseded，已完成 Observation 保留，未执行步骤失效并重新规划剩余步骤。现役产品提交必须绑定正整数 `expected_goal_version` 与完整提交身份；与当前版本不匹配且未曾受理该同一提交时拒绝（详见 §9.1）。ack 保留 `resolved_run_id` / `binding_source`；不再接受无 submission 的旧 Channel steer 路径。

当前已落地的是 ProviderExecution cancellation：AgentRun cancel 绑定明确 `run_id`，请求同一 ProviderExecution token 取消，adapter 在同一 ProviderRun/Event/Output stream 内物化 cancelled facts。

### 10.1 Provider Execution Stream Unification（后续 CP）

provider streaming 不再作为 `complete` 之外的可选支路登记。后续 provider 体感提升必须按 `tasks/slices/UA01-provider-execution-stream-unification.md` 推进完整统一架构。

**2026-12-10 前向裁决（测试资产必要性治理）**：当前创作运行唯一使用 `Execution.execute/2`（canonical source + opts），准备回调及真实 route 进入 `Gateway.execute/4`，调用者直接消费完整执行事实。以下 CP 为历史交付记录；旧 complete 入口、dependency 对象/注入结果包装和将执行身份附回 Result 的迁移层均已退役，不复活为兼容接口或测试支撑。

历史已落地的 CP：

- CP1：`NovelCommon.Contracts.ProviderRun` / `ProviderEvent` / `ProviderOutput`。`ProviderRun.execution_mode` 只接受 `:event_stream`；author-visible `ProviderEvent` 拒绝 raw prompt / chain-of-thought / secret / raw generated text delta payload；`ProviderOutput` 是 provider execution stream 的终态事实。
- CP2：`NovelAgent.Provider.Gateway.execute/4` 成为统一 provider execution 入口；`Gateway.complete/3` 只作为 final-result consumer 读取同一 execution stream 的 final `Result`，不构成第二套 provider 执行路径。
- CP3：`NovelAgent.Provider.AdapterExecution` 接管 final-only adapter 结果到 ProviderRun / ProviderEvent / ProviderOutput 的物化；`Provider` behaviour 增加可选 `execute/5`，支持 adapter 在同一 execution stream boundary 内扩展更细粒度事件。
- CP4A：`NovelAgent.Provider.Execution.complete/2` 会把同一次 `Gateway.execute/4` 的 ProviderRun / ProviderOutput / ProviderEvent refs 附回 `Provider.Result`；writer / evaluator caller 已可从 final result 读取独立 `provider_call_ref`，不再靠测试 map 私有字段补 trace。
- CP4B：`NovelAgent.Provider.Execution.dependency/1` 成为 tool/profile 默认 provider 依赖对象；Toolbox、AuthorizedToolExecutor、ToolAdapterRegistry、CreativeToolAdapter、CreativeProvider.Real、ProseQualityEvaluator、TurnExecutionService、ProseRevisionService 和 AgentRun creative profiles 已消费同一 dependency。存量裸函数测试注入仍可被解析，登记为后续清理项。
- CP4C：DialogueGateway / Planner / DialoguePlanningService / conversation profile 公开入口已迁移到 provider execution dependency；显式 nil provider 会被拒绝，conversation frame planning、micro planning 与 finalization 通过同一 dependency 解析。旧一参函数输入形态仍存在，登记为 provider dependency 纯化债务。
- CP4D / CP5 / CP6：`NovelApplication.ProviderActivityProjector` 已把同一次 ProviderExecution 的 ProviderRun / ProviderEvent / ProviderOutput facts 投影为 developer visibility 的 `agent_event.provider_progress`；conversation / prose drafting / character design / plot outline / character evolution / prose revision flows 在 AgentRun snapshot 上接入 projector。真实 Tauri `agent-provider-execution-stream-unified` 已证明普通对话进入 `conversation_turn_v1`，provider_started / request_prepared / request_dispatched / provider_chunk / response_received / provider_final_output 以 developer provider_progress 进入同一 assistant 工作详情，并携带 provider_run_ref / provider_call_ref / progress phase / chunk length metadata，不泄漏 raw prompt、system prompt、frame JSON、assistant_message 或 raw text delta。真实 Tauri `agent-provider-execution-error-author-safe` 已证明 provider_started / provider_error 也进入 developer telemetry，payload 只暴露 status=error / output_type=empty / refs 等摘要，最终 TurnResult 不调用工具、不采纳、不写作品事实。session resume / show 首屏现在只恢复最近 transcript page 与每条 assistant 的 `agent_run` summary，不同步 hydrate author-safe events / provider_runs；更早 transcript 通过 scoped `GET /api/works/:work_id/sessions/:session_id/transcript?before_id=...` 按 interaction cursor 异步加载，并校验 work/session/cursor 归属。同一 assistant 对话流的“工作详情”默认收起，展开时通过 scoped `GET /api/works/:work_id/sessions/:session_id/turns/:turn_id/agent-run-activity` 异步读取原 work/session/turn 下的 AgentRun author-safe events、provider_run_ref、provider_call_ref、author_reasoning/conversation purpose、events、output summary 与 usage totals，不重新调用 provider，也不泄漏 raw provider content。`agent-session-transcript-lazy-page` 已进一步证明：旧 transcript page 加载出来的历史 assistant 仍只携带 `agent_run` summary，作者展开该旧 assistant 的“工作详情”时通过同一 scoped activity API 原地加载 ProviderRun replay，且加载旧页和展开旧详情都不重新调用 provider。ProviderRun replay UI 的事件序列 / 输出摘要 / no-provider-recall boundary 仍在同一 assistant 对话流内呈现。
- ADR-0022 / 46§9 对上条普通 telemetry 约束作窄化扩展：`purpose=author_reasoning` 的 provider chunk 可投影作者可见 planning prose 的 `author_narrative_delta`，用于作者面实时 reasoning。legacy 两段式 next-step planner 只允许 JSON tail 之前的 delta；AgentPlan native tool-call draft/revision 只允许 assistant content delta，tool arguments 永不作为作者叙事。该 delta 仍必须在最终 ProviderOutput 中通过 streamed-prefix / source binding 验证，不得扩展到正文、工具或 provider private reasoning。
- 历史 profile 纯化：`provider_progress_v1` 与 `readonly_batch_context_v1` 不再通过 fixed-step adapter 进入 AgentRun runtime；两个 profile 均声明自身 `next_step_planner/1`，`steps/1` 显式拒绝运行。生产 `AgentRunSequentialPlanner` 模块已删除，final step 可保留自身 `goal_satisfied` completion decision，避免终态裁决被 execute decision 覆盖。

仍未完成：完整 live vendor 真实矩阵和人工文学质量盲评；当前 live provider CP 按用户可用资源只覆盖本地 LM Studio 与 DeepSeek。LM Studio 已通过真实 Tauri `agent-provider-execution-stream-unified --provider lmstudio`，并由 HTTP log 证明同一 turn 发出 200 `POST /chat/completions`；DeepSeek runner 已接入同一入口，但依赖 `NOVEL_DEEPSEEK_API_KEY` 或 `DEEPSEEK_API_KEY`，当前缺 key 时只能登记为凭据阻塞。OpenAI-compatible / DeepSeek / LM Studio / Anthropic wire-level SSE adapter 与 ProviderExecution cancellation 已接入同一 ProviderExecution runtime；其他供应商等待真实凭据后另行登记，不再规划独立右侧 replay console，ProviderRun replay 已落在同一 assistant 对话流。

后续必须保持：

1. Provider 执行对 application 暴露同一个 provider execution stream，事件包括 started / chunk-or-progress / final-output / error / usage / trace refs。
2. 使用现役完整执行入口与事实；不保留 final-only 包装、依赖对象或合成执行事实的兼容路径。
3. 底层 provider 若只有 final response，也必须由 adapter 物化为同一 provider execution event stream；application 不按 provider capability 切回旧路径。
4. writer / evaluator / revision / conversation / tool provider 调用必须消费同一 execution output，同时保留各自独立 provider_call_ref、usage、budget 和 trace。
5. Channel/UI 只消费 author-safe provider events；不展示 raw prompt、chain-of-thought 或 provider 私有 payload；最终聊天出口仍是一个 `TurnResult`。
6. replay 不重新调用 provider，只回放已保存的 provider execution facts。
7. 真实 Tauri 验收目标场景为 `agent-provider-execution-stream-unified`、`agent-provider-execution-error-author-safe` 和 `agent-provider-execution-activity-restored`；CP0 只登记和审计，不新增产品验收钩子。

## 11. 首个切面

首个真实 Agent slice：

```text
WorkspaceChannel.user_message
→ DialogueGateway / DialoguePlanningService
→ DialogueFrame
→ primary MicroPlan(agent_run_start)
→ ExecutionOrchestrator allow_agent_run
→ AgentRunService.start_bounded
→ AgentStep 1 character_roster
→ AgentObservation(character_roster)
→ AgentStep 2 character_design consumes observation
→ TentativeArtifactSet(character_seed)
→ AgentFinalizer
→ TurnResult
→ UI
```

必须证明：

1. 一个作者请求创建一个 bounded AgentRun。
2. 至少执行两个 AgentStep。
3. 每步都有独立 MicroPlan 和 OrchestratorDecision。
4. 第二步真实消费第一步 Observation。
5. 不使用 multi-action MicroPlan 绕过 gate。
6. 角色设计结果仍是 tentative。
7. 未采纳不写 Character 主档案。
8. AgentEvent author-safe 可见。
9. 运行中可以 pause/cancel/steer。
10. budget 和 no-progress policy 能在真实页面入口阻止继续自动执行。

## 12. Acceptance

CP3 最小真实页面验收已注册到 `quality/acceptance/scenarios.yml`：

```text
ua01-agent-bounded-roster-to-character-design
```

该入口及其 alias 场景由外部 Tauri automation 操作真实工作台，当前已覆盖：

- `agent-bounded-roster-to-character-design`
- `agent-step-regate`
- `agent-no-multistep-plan-bypass`
- `agent-channel-fast-ack`
- `agent-interrupt-safe-point`（pause/cancel 命令协议与终态状态；pause 不请求 ProviderExecution cancel）
- `agent-cancel-target-binding`
- `agent-steer-replan`
- `agent-natural-language-steer`
- `agent-prose-drafting-with-quality`
- `agent-plot-outline-with-context`
- `agent-character-evolution-with-context`
- `agent-loop-budget-limit`
- `agent-no-progress-stop`
- `agent-archive-read-during-run`
- `agent-event-author-safe`
- `agent-tentative-boundary`
- `agent-revision-orchestrator-boundary`（UA-CP0 revision Orchestrator 边界；UA-CP4 revision AgentRun profile 已通过 fresh Tauri）
- `agent-provider-call-budget`（UA-CP0 与 bounded run budget）
- `agent-replay-no-provider`（UA-CP0 replay policy）
- `agent-plan-native-tool-calling-protocol`（ADR-0023 CP4 AgentPlan draft/revision native tool-call 协议）
- `agent-work-isolation`

UA-CP4 fresh Tauri summary 已补齐。UA-CP5 的 `agent-durable-resume-long-run-task` 已转 active/nightly 并通过真实 Tauri 验收，证明 durable run 关联 `LongRunTask`、backend restart 后 stale recovery 等待作者且不重复执行已完成 step。UA-CP6 的 `agent-provider-streaming-progress`、`agent-provider-cancel-honest-boundary`、`agent-readonly-batch-profile` 已转 active/nightly 并通过真实 Tauri 验收：provider progress 事件 author-safe 且不泄漏 raw prompt；cancel 进入 `cancelling`、请求 `provider_execution_cancel` 并最终落 `cancelled`；只读 batch profile 本身不调用内容 provider、不生成 artifact、不触发 adoption。`agent-natural-language-steer` 已证明运行中主输入框文本发送为同一 active `run_id` 的 `agent_command steer`，广播 goal version 2，页面保留本地作者消息锚点，触发同一 run 的 `plan_adjusted` / `plan_revised`，且不产生第二个后端 `user_message`；现存 artifact `consumed_replans=0`（2026-11-04 校准：steer 走 `plan_adjusted` 不必然消耗 replan，原文“1”与 evidence 不符）。当前普通 `user_message` 先进入 `profile_routing_v1`，由运行时 profile router 选择目标 profile；已迁移的 conversation/prose/plot outline/character evolution/world-building/provider-progress/readonly-batch profile 切入 model-drafted AgentPlan + mechanical cursor，未迁移 profile 仍切入 observation-led next-step planner。profile routing 不批准工具执行，后续创作工具 step 仍重新经过 Orchestrator gate。当前预算口径包含一次 profile routing provider call；ADR-0023 CP1 首批迁移后，`agent-conversation-turn` 为 4 steps / 0 tools / 3 provider calls，`agent-prose-drafting-with-quality` 为 2 steps / 1 tool / 4 provider calls；ADR-0023 CP2 D1 `agentic-loop-tool-failure-replan` 为 2 steps / 1 tool / 5 provider calls / 1 replan，D2 `agentic-loop-quality-deviation-replan` 为 2 / 1 / 5 / 1，D3 `agent-natural-language-steer` 为 1 replan 且无第二个作者 turn/run，D4 `agentic-loop-gate-deviation-replan` 为 2 / 0 / 3 / 1，D5 `agentic-loop-budget-deviation-replan` 为规划总账 3 步/执行 1 步/0 tool（`plan_budget_shortfall` TurnResult + 作者选“接下来 2 步” → `budget_expanded`，非 `plan_revised`），D6 `agentic-loop-plan-replan-reasoning` 为 4 / 0 / 4 / 1，D7 `agentic-loop-deterministic-gap-replan` 为 2 / 0 / 3 / 1；ADR-0023 CP2 无偏离直通的 `agentic-loop-no-deviation-direct` 为 4 steps / 0 tools / 3 provider calls / 0 replans；ADR-0023 CP3 章节大纲的 `agent-plot-outline-with-context`、角色演化的 `agent-character-evolution-with-context`、世界设定的 `agent-world-building-with-context` 与 `agent-world-building-style-rule-with-context` 均为 2 steps / 1 tool / 3 provider calls；`agent-provider-streaming-progress` 为 1 plan step / 0 tools / 3 provider calls；`agent-readonly-batch-profile` 为 2 plan steps / 4 readonly tool calls / 2 provider calls 且无 artifact/write/adoption。ADR-0023 CP4 `agent-plan-native-tool-calling-protocol` 为 4 steps / 0 tools / 4 provider calls / 1 replan，activity summary 记录 `native_tool_call_names=[agent_plan_draft, agent_plan_revision]` 与 `native_tool_call_final_output_count=2`，且不泄漏 tool arguments。ADR-0023 CP0/CP1 之后，多步 profile 的 `max_provider_calls` 仍额外预留一次规划协议 retry 余量，retry 发生时按实际调用进入 consumed budget。不得把当前 CP6 progress/cancel/read-only batch 写成 live vendor 真实矩阵已完成；不得把 legacy JSON-tail next-step planner 兼容入口写成 AgentPlan draft/revision fallback。

## 13. 不变量

```text
A1 每个作者 turn 必须有 primary DialogueFrame
A2 AgentPlan 不等于 MicroPlan
A3 每个 AgentStep 只有一个可执行 MicroPlan action
A4 每个 step 都重新经过 ExecutionOrchestrator
A5 Planner 不批准自己的执行
A6 multi-step gate 不得删除
A7 Agent 不得通过 direct Toolbox call 绕过 Orchestrator
A8 创作产物默认 tentative
A9 Agent 不得自主 adoption 或 production write
A10 作者可以 pause、resume、cancel 和 steer
A11 Provider cancel / streaming 必须保持同一 provider execution runtime；不得回退到旧 provider 执行体系
A12 Agent Activity 不得暴露私有 chain-of-thought
A13 AgentEvent 不是 TurnResult
A14 内部 AgentStep 不伪造作者 turn
A15 replay 不重新调用任何 LLM
A16 循环受 budget 和 no-progress policy 限制
A17 同一 workstream 最多一个 primary author-blocking behavior
A18 stale state 不得静默继续
A19 bounded run 不强制创建 LongRunTask
A20 durable run 必须关联 LongRunTask
A21 VS-00E 对象必须复用，不得平行重建
A22 正文 evaluator 默认每篇只运行一次
A23 writer/evaluator/revision provider 调用必须独立计费和追踪
A24 原始正文和修订稿都不得被静默覆盖
A25 ProseRevisionService 不得绕过 Orchestrator
```

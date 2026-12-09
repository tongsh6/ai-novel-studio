# UA01 Unified AgentRun Mainchain Closure

- 状态：**superseded（旧多层主链收敛批次）**。执行入口见[统一运行的责任转交](#统一运行的责任转交)。
- 历史登记：doing
- 类型：Turn Slice / Agent Runtime Slice / UI Contract Slice / Acceptance Slice
- 启动日期：2026-06-29

## 统一运行的责任转交

单一 AuthoringAgent 负责当前目标、工具反馈、停止与重订阅；SessionHistory 和 AuthoringSessionLog 保留作者输入及事实，WorkspaceChannel 只交付对应作用域。原能力缺口中运行控制由 B91、模型投影由 B71、作者写入由 B46 统一验证。

## 1. 用户 / 系统目标

把作者对话框收口为真正统一的 AgentRun 主链。验收口径是：用户输入后的所有主要阶段都发生在 AgentRun 生命周期内，并通过 author-safe `agent_event` / `agent_run_state` 对 UI 可见；单纯把旧同步主链包进一个 AgentRun step 不算完成。

本 slice 覆盖 UA-01 CP4 / CP5 / CP6，以及已经登记但尚未形成可执行 slice 的后续 CP。CP 可以拆 checkpoint 交付，但不能降低完整 CP 范围。

## 2. 开工检查

- Contract: `docs/design/contracts/UA-01-unified-agent-run-loop-contract-pack.md`、`docs/design/adr/ADR-0021-agent-run-and-turn-boundary-v3.md`、`docs/design/contracts/VS-00E-prose-execution-quality-contract-pack.md`、`docs/design/04a-planning-and-long-run.md`。
- Invariant: UA-01 A1-A25；尤其 A3/A4/A7/A10/A12/A13/A18/A20/A21/A23，以及项目级 I1/I2/I3。
- Boundary: 切过 `frontend` / `novel_web` / `novel_application` / `novel_agent` / `novel_domain` / `novel_persistence` / `quality`；`novel_web` 只能做 Channel adapter 和 broadcast，不持有 runtime 状态；`novel_application` 负责编排 AgentRun；`novel_agent` 负责 provider/tool runtime；`novel_domain` 保持纯结构和校验。
- Consumer: 第一个真实消费者是 `WorkspaceChat` 单一对话框；后续消费者包括 prose drafting、LongRunTask durable resume、provider streaming/cancel 和只读 batch。
- Proof: CP inventory + 偏差矩阵；每个 CP 的应用/Channel/前端测试；真实 Tauri driver；`task_done` fresh manifest；AI static scan。
- Acceptance Driver: 本 slice 不允许产品代码感知 slice。外部自动化应从真实 Tauri 工作台输入作者文本，验证 fast ack、AgentRun 生命周期事件、过程面板、最终 TurnResult/trace/projection/no-write 边界。

## 3. 涉及范围

| App / Area | 是否涉及 | 说明 |
|---|---|---|
| novel_foundation | no | 不新增底层工具。 |
| novel_domain | yes | 可能补 AgentRun durable 字段、step lifecycle 和 policy 校验。 |
| novel_agent | yes | profile registry、provider/tool step 边界、stream/cancel 能力声明。 |
| novel_application | yes | AgentRun lifecycle、context/frame/plan/gate/execute/finalize 分阶段编排。 |
| novel_persistence | yes | CP5 durable resume 需要 LongRunTask 关联和恢复证据；bounded 审计表已存在。 |
| novel_web | yes | Channel fast ack、event/state broadcast、command binding；不能回退同步旧主链。 |
| frontend | yes | `WorkspaceChat` active run 状态、活动面板、loading 替换策略。 |
| docs/design | yes | 若新验收口径收紧 ADR/contract，必须同步登记。 |
| quality | yes | 每个 CP 必须有真实页面 scenario/driver/proof。 |

## 4. CP Inventory

| CP | 设计出处 | 当前证据 | 状态 | 主要缺口 |
|---|---|---|---|---|
| UA-CP0 VS-00E 修订边界回收 | `UA-01` §0 / ADR-0021 / VS-00E | `agent-revision-orchestrator-boundary`、VS-00E CP3 tests | 已实现且有证据 | 作为回归保持；不得在后续重构中绕过 Orchestrator。 |
| UA-CP1 AgentRun contract | `UA-01` §1-7 | domain/common/agent modules、ADR-0021 | 已实现且有证据 | 新验收口径需要补充“所有主要阶段在 run 内”的 contract 文字。 |
| UA-CP2 bounded runtime + Channel protocol | `UA-01` §8-10 | `AgentRunServer` / `AgentRunService` / Channel `agent_event` / `agent_run_state` / `WorkspaceChat` ack state / `agent-conversation-turn` | 已实现且有证据 | 普通对话已拆为 context / frame / strategy / finalize 四个 run 内 step，并由真实 Tauri 验证；后续 CP4/CP5/CP6 不能用 CP2 冒充。 |
| UA-CP3 roster-to-character-design | `UA-01` §11-12 | `ua01-agent-bounded-roster-to-character-design` 及 alias scenarios | 已实现且有证据 | 已改为 provider-backed `next_step_planner`：三次 next-step decision + 一次 writer，共 4 次 provider call；不再接受 `steps:` 启动参数。 |
| UA-CP4 正文 Agent Profile 迁移 | ADR-0021 后续工作；`agent-prose-drafting-with-quality` / `agent-revision-orchestrator-boundary` scenarios | `prose_revision_from_findings_v1` observation-led flow fresh Tauri summary；`prose_drafting_with_quality_v1` ADR-0023 CP1 plan-driven fresh Tauri summary；application tests | 已实现且有证据 | revision 已 fast ack 为 bounded AgentRun，并继续纯化为 `revision_prepare` → `revision_plan` → `prose_writing` → `revision_finalize` → `goal_satisfied` 的 observation-led next-step loop；工具 step 仍重新经过 Orchestrator，fresh Tauri 记录 4 steps / 1 tool / 6 provider calls。正文草稿已在 ADR-0023 CP1 中迁为 model-drafted AgentPlan + mechanical cursor：context/prose_writing 两步来自一次计划起草，`prose_writing` 仍重建单动作 MicroPlan 并经过 Orchestrator gate，writer/evaluator provider execution 与 UI provider activity/usage 断言保留；fresh Tauri 记录 2 steps / 1 tool / 4 provider calls。 |
| 章节大纲 Agent Profile | ADR-0021 后续工作；`agent-plot-outline-with-context` scenario | `plot_outline_with_context_v1` model-drafted AgentPlan flow；application tests；fresh Tauri summary | 已实现且有证据 | 已由 ADR-0023 CP3 从 observation-led next-step planner 升级为 model-drafted AgentPlan + mechanical cursor：计划包含 context / `plot_outline` 两步，工具 step 仍经 MicroPlan/Orchestrator gate，产物为 tentative `outline_draft`，未采纳不写作品事实。 |
| 角色演化 Agent Profile | ADR-0021 后续工作；`agent-character-evolution-with-context` scenario | `character_evolution_with_context_v1` model-drafted AgentPlan flow；application tests；fresh Tauri summary | 已实现且有证据 | 已由 ADR-0023 CP3 从 observation-led next-step planner 升级为 model-drafted AgentPlan + mechanical cursor：计划包含 context / `character_evolution` 两步，工具 step 仍经 MicroPlan/Orchestrator gate，产物为 tentative `character_evolution_seed`，未采纳不写角色记忆或作品事实。 |
| 世界设定 Agent Profile | ADR-0021 后续工作；`agent-world-building-with-context` / `agent-world-building-style-rule-with-context` scenarios | `world_building_with_context_v1` model-drafted AgentPlan flow；application tests；fresh Tauri summaries | 已实现且有证据 | 已由 ADR-0023 CP3 从 observation-led next-step planner 升级为 model-drafted AgentPlan + mechanical cursor：计划包含 context / `world_building` 两步，工具 step 仍经 MicroPlan/Orchestrator gate；原始作者目标继续约束 artifact type，真实 Tauri 分别证明 tentative `foreshadowing_seed` / `style_rule_seed`，未采纳不写作品事实。 |
| UA-CP5 durable AgentRun + LongRunTask 真实消费者 | ADR-0021 后续工作；`UA-01` A18/A20 | `AgentRunService.start_durable/2` + LongRunTask checkpoint；Channel join recovery；`WorkspaceChat` durable/recovered panel；`agent-durable-resume-long-run-task` summary | 已实现且有证据 | 已证明 backend restart 后 stale checkpoint 进入 `awaiting_author`，不重复执行已完成 step；CP6 streaming/cancel/read-only batch 不属于 CP5。 |
| UA-CP6 streaming / provider cancel / read-only batch | ADR-0021 后续工作；`UA-01` A11/A12；ADR-0023 CP3 follow-up | 子 slice `UA01-CP6-stream-cancel-readonly-batch.md`；`agent-provider-streaming-progress` / `agent-provider-cancel-honest-boundary` / `agent-readonly-batch-profile` fresh summaries | 已实现且有证据 | 当前证明同一 ProviderExecution runtime 下的 author-safe progress、ProviderExecution cancel 和 read-only batch；2026-07-04 已继续升级为 model-drafted AgentPlan + mechanical cursor（provider progress routed 3 provider calls，readonly routed 2 provider calls）；live vendor 真实矩阵仍未完成。 |
| Ordinary conversation unified AgentRun | 新验收口径；`agent-conversation-turn` scenario | `conversation_turn_v1`、`agent-conversation-turn`、ack active run UI、`artifacts/slice-verify/agent-conversation-turn-tauri/summary.json` | 已实现且有证据 | 已从 fixed steps workflow 纯化为 observation-led next-step planner loop，并在 ADR-0023 CP1 中继续迁为 model-drafted AgentPlan + mechanical cursor。当前验收口径为 context / frame / strategy / finalize 四个执行 step，计划起草只广播一次，后续结构步机械推进，`steps=4`、`tool_calls=0`、`provider_calls=3`，其中包含 profile routing、AgentPlan draft 与 conversation frame provider call；无 `sync_turn` fallback。 |

## 5. 偏差矩阵

| ID | 严重度 | 证据 | 违反口径 | 影响 | 修复方向 |
|---|---|---|---|---|---|
| UA01-GAP-01 | P0 | 已修：`DialoguePlanningService.plan_agent_run/3` 不再调用 `DialogueGateway.handle_input/5`；`WorkspaceChannel.user_message` 不再处理 `{:turn_result, ...}` fallback。 | 用户输入后的主要阶段必须在 AgentRun 生命周期内。 | run 外同步主链已拆除。 | 保持无 `sync_turn` fallback；继续在 CP4/CP5/CP6 中按相同口径加严。 |
| UA01-GAP-02 | P0 | 已修：`ConversationTurn.steps/1` 不再调用完整 `DialogueGateway.handle_input/5`，已拆为 context assemble、frame form、strategy/gate、response/finalize 四个 step。 | 单纯把旧同步主链包进一个 AgentRun step 不算完成。 | 普通对话黑盒 step 已拆除；剩余同类风险转入 CP4 正文 profile review。 | `agent-conversation-turn` verifier 固定四阶段 step/observation、`steps=4`、无 tool/write/adoption。 |
| UA01-GAP-03 | P1 | 已修：`WorkspaceChat` 从 `sendMessage` ack 的 `run_id` 建立 optimistic active run；有 active run 时不再渲染独立“思考中...”；AgentRun 面板保留最近 12 条事件以覆盖四阶段过程。 | 前端必须从 ack 建立 active run 状态并用事件/状态展示过程。 | 普通对话页面已可见四阶段 step 摘要。 | 由真实 Tauri `agent-conversation-turn` 复跑确认。 |
| UA01-GAP-04 | P1 | 已修：CP5/CP6 已拆出独立子 slice，相关 quality scenarios 已 active/nightly 并通过真实 Tauri。 | 未实现项必须先补任务设计和验收入口。 | CP5/CP6 已形成生产实现、driver、verifier 和 summary artifact。 | 后续只保留 live vendor 真实矩阵与更细前端流式体感等能力扩展，不新增第二 provider 体系。 |
| UA01-GAP-05 | P1 | 已修当前入口：`AgentRunService.start_bounded/start_durable` 只接受 profile planner；`WorkspaceChannel.start_agent_run` 不再接受 steps list；`DialoguePlanningService` 不再使用 `planner || steps` 隐式 fallback。 | AgentRun runtime 不能同时保留旧 steps 启动链路和新 planner 链路。 | `conversation_turn_v1`、`prose_drafting_with_quality_v1` 已由 ADR-0023 CP1 改为 model-drafted AgentPlan + mechanical cursor；`plot_outline_with_context_v1`、`character_evolution_with_context_v1`、`world_building_with_context_v1`、`provider_progress_v1`、`readonly_batch_context_v1` 已由 ADR-0023 CP3 改为 model-drafted AgentPlan + mechanical cursor；`character_design_with_context_v1` 与 `prose_revision_from_findings_v1` 仍由 profile 自身 `next_step_planner/1` 驱动；生产 `AgentRunSequentialPlanner` 已删除；profile `steps/1` 仅作为拒绝旧入口的 `no_return()` guard。 | 保持新增 profile 必须明确选择 plan-driven 或 observation-led planner；不得恢复 `steps:` 启动、`planner || steps` fallback 或裸 provider callback public API。 |

## 6. 执行顺序

1. **CP inventory 与偏差登记（本文件）**：先固定事实边界，不直接改 runtime。
2. **CP2/普通对话主链纠偏**：让有效 `user_message` 先创建 AgentRun，并把 context/frame/plan/gate/finalize 迁入 run lifecycle；前端 ack 即显示 active run。
3. **CP4 正文 Agent Profile review + 纠偏**：复用 VS-00E，不重建正文质量链；证明正文写作/质量复核主要阶段在 AgentRun lifecycle 内可见。
4. **CP5 durable AgentRun + LongRunTask**：先补子 slice，再实现真实消费者、checkpoint/resume、stale policy 和重启恢复验收。
5. **CP6 streaming / cancel / read-only batch**：先补子 slice，再实现 provider event、ProviderExecution cancel 边界和只读 batch profile。
6. **全量回归与台账收口**：同步 `tasks/NEXT.md`、`docs/project-ledger.md`、`quality/acceptance/scenarios*` 和 task_done/static scan。

## 7. 任务清单

| # | 任务 | Status | 备注 |
|---|---|---|---|
| T1 | 登记 CP inventory / 偏差矩阵 / 执行顺序 | done | 本文件是当前事实审计落点。 |
| T2 | 更新 `tasks/NEXT.md` 和 `tasks/slices/README.md` 链入本 slice | done | 让 CP5/CP6 不再只是 ADR 后续一句话。 |
| T3 | 加严 `agent-conversation-turn` 验收 | done | 复用现有真实 Tauri driver/verifier，断言普通输入 fast ack、同 run_id event/state/TurnResult、无 `sync_turn` fallback。 |
| T4 | 拆除 `DialoguePlanningService` run 外同步主链 | done | `plan_agent_run/3` 不再调用 `DialogueGateway.handle_input/5`；Channel `user_message` 不再保留同步 `turn_result` fallback。 |
| T5 | 拆分 `conversation_turn_v1` 黑盒 step | done | 普通输入已拆成 context / frame / strategy / finalize 四个 AgentRun step；46§9 纯化后 verifier 应只认可 plan / exploration / evaluation 这一条作者叙事链，最终保持无 tool/write/adoption。 |
| T6 | CP4 正文 Agent Profile review 与纠偏 | done | `revise_from_findings` 已实现 `prose_revision_from_findings_v1` 四步 bounded AgentRun，并已形成 fresh Tauri summary。`agent-prose-drafting-with-quality` 当前已从旧四步 fixed workflow 继续迁到 next-step planner loop，application tests 与 fresh Tauri 均通过。 |
| T7 | CP5 子 slice + durable resume 实现 | done | `agent-durable-resume-long-run-task` 已从 blocked 转 active/nightly，并通过真实 Tauri backend restart 验收。 |
| T8 | CP6 子 slice + stream/cancel/read-only batch 实现 | done | 三条 CP6 scenarios 已 active/nightly 并通过真实 Tauri；当前证明同一 runtime 下的 progress、ProviderExecution cancel 和 read-only batch。 |
| T9 | 自然语言 steering | done | `agent-natural-language-steer` 已通过真实 Tauri；主输入框 steering 绑定 active `run_id`，不创建第二个 turn/run。 |
| T10 | 章节大纲 Agent Profile | done | `agent-plot-outline-with-context` 已通过真实 Tauri；`plot_outline_with_context_v1` 当前由 model-drafted AgentPlan + mechanical cursor 推进到 `plot_outline` re-gate，生成 tentative `outline_draft`，不自动采纳或写生产事实。 |
| T11 | 角色演化 Agent Profile | done | `agent-character-evolution-with-context` 已通过真实 Tauri；`character_evolution_with_context_v1` 当前由 model-drafted AgentPlan + mechanical cursor 推进到 `character_evolution` re-gate，生成 tentative `character_evolution_seed`，不自动采纳或写角色记忆。 |
| T12 | AgentRun runtime planner 纯化 | done | 已去除外部 `steps:` 启动参数和隐式 `planner || steps` fallback；conversation、正文草稿、章节大纲、角色演化、世界设定、provider progress 与 readonly batch 已继续升级为 model-drafted AgentPlan + mechanical cursor；`character_design_with_context_v1` 与修订 profile 仍接入 profile 自身 `next_step_planner/1`。AgentRun profile/flow 生产代码已清零 `spec[:complete_fn]` / `spec[:quality_complete_fn]` / `input[:quality_complete_fn]` 旧输入 key；`Provider.Execution` public dependency 不再接受裸函数，内部 callback 字段已收口为 `result_fn`。 |
| T13 | profile selection 因果体感 | done / current evidence narrowed | profile routing 仍在同一 `run_id` 内先执行 `profile_routing_v1`，再 patch 为目标 profile。最新 `agent-world-building-with-context` 与 `agent-world-building-style-rule-with-context` fresh summary 用 state transition / final TurnResult profile 证明进入 `world_building_with_context_v1`；当前 UI 不再声称旧 `ui_profile_selection_*` / execution path 字段可见，作者侧仍可见工作详情、模型执行流、完成态和草稿卡。 |

## 8. 验证

- [x] 外部自动化驱动真实页面的场景化验收：`bash scripts/quality_accept.sh agent-conversation-turn --surface tauri` 通过；summary 记录 `profile_ref=conversation_turn_v1`、`consumed_steps=4`、`consumed_tool_calls=0`、`consumed_provider_calls=3`，并断言 AgentPlan / author reasoning / conversation provider activity 可见。
- [x] CP3 回归外部验收：`bash scripts/quality_accept.sh agent-bounded-roster-to-character-design --surface tauri` 通过；summary 记录 `profile_ref=character_design_with_context_v1`、`consumed_steps=2`、`consumed_tool_calls=2`、`consumed_provider_calls=4`、`pending_artifact_type=character_seed`。
- [x] CP4 drafting 外部验收（ADR-0023 CP1 plan-driven 实现）：`bash scripts/quality_accept.sh agent-prose-drafting-with-quality --surface tauri` 通过；summary 记录 bounded `prose_drafting_with_quality_v1` 为 2 completed steps / 1 tool / 4 provider calls，并证明 UI 可见 AgentPlan draft / writer / evaluator provider activity，且 pending `prose_fragment` 恰 1、`prose_writing` dispatch 恰 1。
- [x] CP4 execution brief 外部验收：`bash scripts/quality_accept.sh p1-prose-execution-brief --surface tauri` 通过；summary 记录 `turn_id=turn_3:agent:2`，verifier 关联同一 AgentRun 内 `turn_3:agent:1` context step 与 `turn_3:agent:2` execution brief/prose step。
- [x] CP4 quality 外部验收：`bash scripts/quality_accept.sh p1-prose-quality-finding-roundtrip --surface tauri`、`bash scripts/quality_accept.sh p1-prose-quality-evaluator-degrade --surface tauri`、`bash scripts/quality_accept.sh p1-prose-revision-candidate --surface tauri`、`bash scripts/quality_accept.sh p1-prose-quality-adoption-boundary --surface tauri` 均通过；summary 均记录 `turn_id=turn_3:agent:2`。
- [x] CP4 revision 外部验收：`bash scripts/quality_accept.sh agent-revision-orchestrator-boundary --surface tauri` 通过；summary 记录 bounded `prose_revision_from_findings_v1`（4 steps / 1 tool / 6 provider calls）和 `recall_provider=false` replay policy。`agent-replay-no-provider` 是同一 replay 边界的回归场景，验收文案已同步到 6 provider calls。
- [x] PR smoke 质量入口：`bash scripts/quality_accept.sh --tier pr-smoke` 通过；`au10-micro-plan-entry` 与 `vs10-observability-spine` 均通过真实 browser surface verifier。
- [x] CP5 外部验收：`bash scripts/quality_accept.sh agent-durable-resume-long-run-task --surface tauri` 通过；summary 记录 durable `long_run_task_ref`、backend restart 后 `runtime_not_live` stale recovery、completed step 数保持 1、恢复后 `toolbox.execute` 次数为 0。
- [x] CP6 / ADR-0023 CP3 外部验收：`bash scripts/tauri_slice_verify.sh agent-provider-streaming-progress`、`bash scripts/tauri_slice_verify.sh agent-provider-cancel-honest-boundary`、`bash scripts/tauri_slice_verify.sh agent-readonly-batch-profile` 均通过；fresh summary 分别记录 provider progress model-drafted `provider_complete` plan + author-safe progress（3 provider calls）、ProviderExecution cancel terminal `cancelled`、readonly batch model-drafted two-step `readonly_batch` plan + no content provider/no artifact/no write（2 provider calls / 4 readonly tool calls）。
- [x] 自然语言 steering 外部验收：`bash scripts/quality_accept.sh agent-natural-language-steer --surface tauri` 通过；summary 记录 `command_source=main_input`、`adjusted_goal_version=2`、`no_second_user_message_for_steer=true`。
- [x] 章节大纲 profile 外部验收：`bash scripts/quality_accept.sh agent-plot-outline-with-context --surface tauri` 通过；ADR-0023 CP3 fresh summary 记录 `profile_ref=plot_outline_with_context_v1`、`pending_artifact_type=outline_draft`、`consumed_steps=2`、`consumed_tool_calls=1`、`consumed_provider_calls=3`，并断言 `outline_tool_step_followed_model_drafted_plan_and_reentered_orchestrator_gate`。
- [x] 角色演化 profile 外部验收：`bash scripts/quality_accept.sh agent-character-evolution-with-context --surface tauri` 通过；ADR-0023 CP3 fresh summary 记录 `profile_ref=character_evolution_with_context_v1`、`pending_artifact_type=character_evolution_seed`、`pending_memory_subtype=CURRENT_STATE`、`consumed_steps=2`、`consumed_tool_calls=1`、`consumed_provider_calls=3`，并断言 `character_evolution_tool_step_followed_model_drafted_plan_and_reentered_orchestrator_gate`。
- [x] 世界设定 profile 外部验收：`bash scripts/tauri_slice_verify.sh agent-world-building-with-context` 与 `bash scripts/tauri_slice_verify.sh agent-world-building-style-rule-with-context` 通过；ADR-0023 CP3 fresh summary 记录 `profile_ref=world_building_with_context_v1`、`consumed_steps=2`、`consumed_tool_calls=1`、`consumed_provider_calls=3`，并分别保持 `pending_artifact_type=foreshadowing_seed` / `style_rule_seed`；profile 因果由 same-run state transition 证明，当前 summary 中旧 UI profile/path 字段为 false。
- [x] 后端：本 checkpoint 已通过 `mix compile --warnings-as-errors`、全量 `mix test`（1162 runnable tests, 0 failures；23 excluded）、`mix run scripts/arch_check.exs`、`mix xref graph --format cycles --label compile-connected --fail-above 0`。`mix test` 中 provider timeout/unauthorized warning 为既有模拟失败用例输出。
- [x] AgentRun runtime planner 纯化局部验证：`mix compile --warnings-as-errors` 通过；`mix test apps/novel_domain/test/novel_domain/agent_run_contract_test.exs apps/novel_application/test/novel_application/dialogue_planning_service_test.exs apps/novel_application/test/novel_application/agent_run_character_design_flow_test.exs apps/novel_application/test/novel_application/agent_run_runtime_test.exs apps/novel_application/test/novel_application/agent_run_plot_outline_flow_test.exs apps/novel_application/test/novel_application/agent_run_prose_drafting_flow_test.exs apps/novel_application/test/novel_application/agent_run_prose_revision_flow_test.exs apps/novel_application/test/novel_application/agent_run_character_evolution_flow_test.exs` 通过（novel_domain 8 tests / 0 failures；novel_application 35 tests / 0 failures）；`node --check frontend/slice-verify/external-ui-driver.mjs` 与 `node --check frontend/slice-verify/native-tauri-verifier.mjs` 通过。
- [x] AgentRun profile provider 输入纯化验证：`rg "Map\\.get\\(spec, :complete_fn\\)|Map\\.get\\(spec, :quality_complete_fn\\)|map_get\\(input, :quality_complete_fn\\)|quality_complete_fn:" apps/novel_application/lib/novel_application/agent_run_flows apps/novel_application/lib/novel_application/dialogue_planning_service.ex -n` 无结果；`mix compile --warnings-as-errors` 通过；`mix test apps/novel_application/test/novel_application/agent_run_character_design_flow_test.exs apps/novel_application/test/novel_application/agent_run_prose_drafting_flow_test.exs apps/novel_application/test/novel_application/agent_run_prose_revision_flow_test.exs apps/novel_application/test/novel_application/agent_run_plot_outline_flow_test.exs apps/novel_application/test/novel_application/agent_run_character_evolution_flow_test.exs apps/novel_application/test/novel_application/dialogue_planning_service_test.exs apps/novel_application/test/novel_application/agent_run_runtime_test.exs` 通过（35 tests / 0 failures）；`bash scripts/quality_accept.sh agent-bounded-roster-to-character-design --surface tauri` 通过，summary 仍记录 `consumed_steps=2`、`consumed_tool_calls=2`、`consumed_provider_calls=4`。
- [x] 剩余历史 profile 与 provider callback 命名纯化验证：`provider_progress_v1`、`readonly_batch_context_v1` 真实 Tauri 回归已在 ADR-0023 CP3 下刷新为 model-drafted AgentPlan + mechanical cursor（`agent-provider-streaming-progress`、`agent-readonly-batch-profile`）；`rg -n "AgentRunSequentialPlanner|from_steps\\(|sequential_profile_pending_agentic_migration" apps/novel_application/lib apps/novel_agent/lib apps/novel_domain/lib apps/novel_application/test` 无匹配；`rg -n "complete_fn|Execution\\.complete_fn|%Execution\\{[^\\n]*complete_fn" apps scripts` 无匹配；targeted provider/runtime tests 80 tests / 0 failures。
- [x] profile routing runtime 化后的 fresh Tauri 回归：当前 driver/verifier 与 scenario 文档已更新为 profile route event + provider budget 口径；ADR-0023 CP1 后 conversation/prose 最新真实 Tauri summary 已刷新为 conversation=3、prose=4。其他未迁移 profile 仍按各自 observation-led next-step 口径保留。
- [x] 主链不变量：`MIX_ENV=test mix run scripts/scenario_invariants/run_i3_nonce.exs`、`MIX_ENV=test mix run scripts/scenario_invariants/run_i1_causal.exs`、`MIX_ENV=test mix run scripts/scenario_invariants/run_i2_variation.exs` 均通过。
- [x] 前端：本 checkpoint 已通过 `node --check frontend/slice-verify/native-tauri-verifier.mjs`、`node --check frontend/slice-verify/external-ui-driver.mjs`、`pnpm --dir frontend typecheck`、`pnpm --dir frontend lint`、`pnpm --dir frontend test`（28 files / 374 tests）、`pnpm --dir frontend build`、`bash scripts/frontend_audit.sh`、`bash scripts/check_design_trace.sh`。
- [x] `bash scripts/task_done.sh`：已生成 fresh task_done manifest，UI evidence 指向 `artifacts/slice-verify/agent-world-building-style-rule-with-context-tauri/summary.json`。
- [x] `bash scripts/ai_static_scan.sh --top 10`：复跑退出码 0；17 passed / 1 failed / 0 skipped，失败项为历史 gitleaks `generic-api-key`，disposition 分别为 `false_positive` / `accepted_risk`，且 Top10 `0 in touched files`、无 pending/blocking。

## 9. 决策日志

- 2026-06-29 — 根据用户收紧后的验收口径开工：旧 CP0-CP3 兼容口径不再足以证明“所有对话统一 AgentRun”。本轮先登记偏差，不把 `conversation_turn_v1` 的单 step 黑盒视为完成。
- 2026-06-29 — 已把 `tasks/NEXT.md` 当前队首切到本 slice，并把需要真实供应商账号的 `SU01-provider-failure-matrix-live-vendor` 从 `next` 调整为 `blocked` 后续；`node scripts/next_task_check.mjs` 通过，当前唯一 `next` 为本 slice。
- 2026-06-29 — `DialoguePlanningService.plan_agent_run/3` 已拆除 run 外 `DialogueGateway.handle_input/5`；`WorkspaceChannel` 的 `user_message` 不再广播同步 fallback `turn_result`，ack 返回 `run_id` / `run_mode` / `profile_ref` / `goal`。`WorkspaceChat` 已从 ack 建立 active AgentRun state，有 active run 时不再显示独立“思考中...”。`agent-conversation-turn` driver/verifier 已改为检查无 `sync_turn` fallback。
- 2026-06-29 — `conversation_turn_v1` 已从单 step 黑盒改为 context / frame / strategy / finalize 四阶段 AgentRun flow。`agent-conversation-turn` driver/verifier 不再认可旧三段兼容事件，要求页面可见四阶段摘要、最终 `steps=4` / `tool_calls=0` / `provider_calls=1`。
- 2026-06-29 — `agent-prose-drafting-with-quality` 已从单步黑盒拆成正文上下文、策略/授权、正文生成+质量复核、最终汇总四步；verifier 不再接受 `steps=1` 或缺 context step，改为要求 context observation、strategy/prose/finalization step、gate/tool/质量观察/草稿观察、`steps=4` / `tool_calls=1` / `provider_calls=2`、无 `sync_turn` fallback。真实 Tauri fresh summary 已通过。
- 2026-06-29 — `revise_from_findings` 已从 Channel 同步 `DialogueGateway.handle_action/3` 迁出，新增 `prose_revision_from_findings_v1` AgentRun profile：读取/校验修订对象、修订计划与授权、`prose_writing` 修订执行、最终候选汇总四步均通过 author-safe `agent_event` / `agent_run_state` 可见；最终 `TurnResult.agent_run.profile_ref=prose_revision_from_findings_v1`。应用层测试与真实 Tauri summary 均已通过。
- 2026-06-29 — 正文 AgentRun 拆成 context 与 prose 子 step 后，VS-00E verifier 的旧假设（`context.assemble.done` 与 `prose_execution_brief.built.done` 必须同一 child turn）已改为绑定同一 AgentRun sibling turn：context 可在 `:agent:1`，正文/brief/quality 在 `:agent:2`，仍要求真实 UI state、真实 Toolbox success、tentative/adoption 边界。
- 2026-06-29 — CP5/CP6 已从 ADR 后续一句话拆成可执行任务设计：新增 `UA01-CP5-durable-agent-run-resume.md` 与 `UA01-CP6-stream-cancel-readonly-batch.md`，并登记 blocked quality scenarios `agent-durable-resume-long-run-task`、`agent-provider-streaming-progress`、`agent-provider-cancel-honest-boundary`、`agent-readonly-batch-profile`。当前只代表任务设计和验收入口可达，不代表实现完成。
- 2026-06-29 — CP5 durable AgentRun + LongRunTask 已闭环：作者可通过真实文本请求启动 durable AgentRun，bounded run 仍不强制 LongRunTask；durable run 创建并 checkpoint LongRunTask，Channel join 可恢复 live runtime sink 或在 backend restart 后从 checkpoint 广播 author-safe `run_resumed` / `agent_run_state`。真实 Tauri `agent-durable-resume-long-run-task` 已通过，证明 stale recovery 等待作者且不重复执行已完成工具 step。
- 2026-06-29/30 — CP6 provider progress / cancel boundary / readonly batch 已闭环：新增 `provider_progress_v1` 和 `readonly_batch_context_v1`，`provider_progress` 事件不暴露 raw prompt；当前验收证明同一 runtime 下的 checkpoint progress、ProviderExecution cancel 和 read-only batch。运行中 cancel 先广播 `cancelling`，请求 `provider_execution_cancel`，最终 `cancelled`；三条真实 Tauri summary 均已通过。2026-07-04 ADR-0023 CP3 已继续把 provider progress 与 readonly batch 升级为 model-drafted AgentPlan + mechanical cursor。
- 2026-06-29 — 自然语言 steering 已闭环：active AgentRun 期间主输入框文本路由为同一 `run_id` 的 `agent_command steer`，不追加聊天消息、不创建第二个 `user_message` 或新 run；`agent-natural-language-steer` 真实 Tauri summary 已通过。
- 2026-06-30 — 章节大纲 Agent Profile 当时已纯化为 next-step planner loop；2026-07-04 ADR-0023 CP3 已继续升级为 model-drafted AgentPlan + mechanical cursor。最新 `agent-plot-outline-with-context` 真实 Tauri summary 记录 2 steps / 1 tool / 3 provider calls。
- 2026-06-30 — 角色演化 Agent Profile 当时已纯化为 next-step planner loop；2026-07-04 ADR-0023 CP3 已继续升级为 model-drafted AgentPlan + mechanical cursor。最新 `agent-character-evolution-with-context` 真实 Tauri summary 记录 2 steps / 1 tool / 3 provider calls。
- 2026-07-04 — 世界设定 Agent Profile 已由 ADR-0023 CP3 升级为 model-drafted AgentPlan + mechanical cursor。最新 `agent-world-building-with-context` / `agent-world-building-style-rule-with-context` 真实 Tauri summary 均记录 2 steps / 1 tool / 3 provider calls，并分别保持 `foreshadowing_seed` / `style_rule_seed`。
- 2026-06-30 — AgentRun runtime planner 入口已纯化：`AgentRunService.start_bounded/start_durable` 不再接受 `steps:`，Channel 只传 `next_step_planner`，`DialoguePlanningService` 去掉 `agent_next_step_planner(...) || AgentRunSequentialPlanner.from_steps(...)` 隐式 fallback。新增 `AgentNextStepDecision` contract；`character_design_with_context_v1` 用 provider-backed next-step planner 根据 observations 决定读阵容、设计角色或完成。
- 2026-06-30/07-01 — AgentRun profile provider 输入形态继续纯化：生产 flow 不再读取 `spec[:complete_fn]`、`spec[:quality_complete_fn]` 或 `input[:quality_complete_fn]`，测试侧用 `%NovelAgent.Provider.Execution{}` 显式表达 provider execution dependency；随后修订、provider progress、readonly batch 也迁为 profile 自身 `next_step_planner/1`，生产 `AgentRunSequentialPlanner` 删除；`Provider.Execution` 内部 callback 字段从 `complete_fn` 收口为 `result_fn`，public dependency 不接受裸函数。
- 2026-07-01 — AgentRun profile selection 已继续从 application 层关键字选择迁入运行时 loop：普通 `user_message` 先启动 `profile_routing_v1`，第一跳调用 profile router provider 并发出 `profile_route_decided` author-safe event，再 patch 为目标 profile 的 plan/authority/budget。fast ack 不再作为最终 profile 证据；最终 profile 由 route event、completed state 和 final TurnResult 证明。profile routing 不批准工具执行，目标 profile 后续 step 仍逐步规划并重新过 Orchestrator gate。
- 2026-06-30 — 正文草稿 Agent Profile 当时已从旧四步 workflow 迁为 next-step planner loop：`prose_drafting_with_quality_v1` 先记录正文 context observation，再由 provider-backed planner 决定 `prose_writing` 工具 step；工具 step 重新构造单动作 MicroPlan、重新经过 Orchestrator gate，并继续通过 ProviderActivityProjector 投影 writer/evaluator provider refs 与 usage UI。2026-07-04 ADR-0023 CP1 已继续迁为 model-drafted AgentPlan + mechanical cursor，最新 fresh Tauri summary 为 2 steps / 1 tool / 4 provider calls。

## 10. 试行反馈

- `agent-conversation-turn` 现在能证明普通输入带 `run_id` 和 final `TurnResult.agent_run`，且 context/frame/strategy/finalize 四阶段均在 AgentRun lifecycle 内通过 author-safe event/state 对页面可见；ADR-0023 CP1 后这些阶段来自一次 model-drafted AgentPlan，后续机械推进。CP4 revision profile 已由 fresh Tauri summary 覆盖；正文草稿当前代码已迁为 model-drafted AgentPlan + mechanical cursor，并由 fresh Tauri 覆盖；章节大纲 `plot_outline_with_context_v1`、角色演化 `character_evolution_with_context_v1`、世界设定 `world_building_with_context_v1`、provider progress `provider_progress_v1` 与 readonly batch `readonly_batch_context_v1` 已由 ADR-0023 CP3 升级为 model-drafted AgentPlan + mechanical cursor，并由 fresh Tauri 覆盖。CP5 durable resume 已通过 backend restart Tauri 验收；CP6 provider progress / ProviderExecution cancel / readonly batch 已通过真实 Tauri 验收；自然语言 steering 已通过真实 Tauri 验收。profile selection 继续由 same-run state transition / final TurnResult profile 证明，当前 world-building fresh summary 不再把旧 UI profile/path 字段列为可见。剩余能力是 live vendor 真实矩阵、更细前端流式体感与更多创作 profile。

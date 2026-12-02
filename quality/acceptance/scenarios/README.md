# quality/acceptance/scenarios/

> B41 CP1 起：本目录每个 `.yml` 必须被 `../scenarios.yml` 的 `scenarios` 或 `drafts` 引用；所有正式场景均为 `surface: tauri` 并由外部系统级原生驱动（`scripts/native_*` / `scripts/macos_cgevent_*.swift`）操作真实 Tauri 桌面窗口。标 **draft** 的文件只登记不执行、永不计 PASS。

## Active Scenarios (40)

| 文件 | Tier | 外部原生驱动 | 场景 |
|---|---|---|---|
| `pr-smoke-core-reply.yml` | `pr-smoke` | `scripts/native_b40_family_drive.mjs` | PR smoke 核心回复链（判断纪元普通聊天两轮） |
| `au01-ordinary-chat-two-turn-roundtrip.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 普通聊天两轮真实工作台闭环 |
| `au01-empty-message-guard.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 空消息不会创建聊天 turn |
| `au01-frame-validation-friendly-error.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | frame 校验失败时作者友好提示 |
| `au02-natural-exploration-no-slot-form.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 模糊想法自然探索且不弹机械表单 |
| `agent-step-regate.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 每个 AgentStep 重新经过 Orchestrator gate |
| `su01-local-secret-file-roundtrip.yml` | `nightly` | `scripts/macos_cgevent_local_secret_file_driver.swift` | 真实 Tauri WebView 本地密钥文件写读与脱敏 |
| `au02-candidate-adoption-bridge.yml` | `nightly` | `scripts/native_au02_direction.mjs` | 候选方向选择与采纳边界 |
| `b26-author-question-roundtrip.yml` | `nightly` | `scripts/native_b26_drive.mjs` | B26 明确问题选项与自由回复的持久回环 |
| `b26-business-output-roundtrip.yml` | `nightly` | `scripts/native_business_evidence_check.mjs` | B26 原生业务结果与续行问题回环 |
| `b31-author-reply-run-binding.yml` | `nightly` | `scripts/native_b31_evidence.mjs` | B31 原生任务选择与不可变 steer 提交及桌面重传 |
| `q3d-message-delivery-recovery.yml` | `nightly` | `scripts/native_q3d_delivery.mjs` | Q3D 消息重传身份与事实回执 |
| `judgment-plan-multi-step.yml` | `nightly` | `scripts/macos_cgevent_plan_matrix_driver.swift` | 判断①判复杂 → 模型自产多能力计划 → 多产物停待采纳 |
| `b71-first-consumer.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71：AgentRun 原生多轮创作请求与观察回流 |
| `b71-authoring-transcript.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4a：续行、原生创作与质量复核共享 canonical transcript |
| `b71-authoring-profiles.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4b：角色设计与前序判断共享 canonical transcript |
| `au09-character-evolution-roundtrip.yml` | `nightly` | `scripts/native_b71_drive.mjs` | AU09/R08：主 Agent 单事件、采纳前零 canon 写入与角色记忆物化 |
| `b71-authoring-planning.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4b：独立计划与重规划进入双创作候选的同一原生会话 |
| `b71-authoring-revision.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71：质量发现卡片触发局部修订的真实原生验收 |
| `b71-authoring-pending.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4b：对话候选修订→作者采纳/放弃→恢复→新请求 |
| `wr01-chapter-mission-before-prose.yml` | `nightly` | `scripts/native_b71_live_drive.mjs` | 正文写作前由模型推导本章使命并进入执行简报 |
| `wr02-planning-mission-before-outline.yml` | `nightly` | `scripts/native_b71_live_drive.mjs` | 大纲起草前由模型推导本轮规划使命并进入规划 prompt |
| `au07-tooltrace-registry-redacted-io.yml` | `nightly` | `scripts/native_au07_drive.mjs` | ToolTrace registry snapshot 与 redacted I/O |
| `e2e-01-readonly-tool-trace.yml` | `nightly` | `scripts/native_au07_drive.mjs` | E2E-01 只读工具调度与 trace 回查 |
| `e2e-01-replay-report.yml` | `nightly` | `scripts/native_au07_drive.mjs` | E2E-01 ReplayReport 六问结构化回放 |
| `au08-reading-projection-failure-recovery.yml` | `nightly` | `scripts/native_au08_projection_batch.sh` | 阅读投影读取失败与手动重试恢复 |
| `au11-quality-diagnosis-message-envelope.yml` | `nightly` | `scripts/native_au11_drive.mjs` | AI 引导式创作质量诊断（判断纪元普通回复来源/覆盖） |
| `au11-missing-workstate-policy.yml` | `nightly` | `scripts/native_au11_drive.mjs` | AI 引导式创作缺 WorkState 不编造（判断纪元覆盖如实） |
| `au12-correction-intent-roundtrip.yml` | `nightly` | `scripts/native_au12_batch.sh` | 作品档案立项修订意图回到对话与采纳边界 |
| `q1c-adopted-content-revision.yml` | `nightly` | `scripts/native_q1c_batch.sh` | Q1c 已采纳内容修订、覆盖确认与后续上下文 |
| `ua01-agent-run-failed-log-join.yml` | `nightly` | `scripts/native_ua01_run_failed_batch.sh` | 最终 run_failed 的 wire/app-log/DB 三源关联 |
| `vs00g-trigger-c.yml` | `nightly` | `scripts/native_vs00g_trigger_c_drive.mjs` | R5 对话流盘点提议去重关闭与作者显式启动 |
| `agentic-loop-budget-deviation-replan.yml` | `nightly` | `scripts/native_agent_budget_drive.mjs` | ADR-0023 D5 预算缺口步骤多选 |
| `p1-chapter-draft-generation.yml` | `nightly` | `scripts/native_p1_drive.mjs` | 章节草稿生成闭环 |
| `b28-whole-chapter-revision.yml` | `nightly` | `scripts/native_b28_evidence.mjs` | B28 整章修订/排版范围/同章采纳（真实工作台闭环） |
| `b28-scope-authorization.yml` | `nightly` | `scripts/native_b28_scope_drive.mjs` | B28-SCOPE 章级修订作者授权范围（真实模型原生） |
| `b29-existing-character-role-revision.yml` | `nightly` | `scripts/native_b29_drive.mjs` | B29 已有角色叙事身份修订（真实工作台 roundtrip + 多主角/同名/负例） |
| `b30-chapter-renumber-roundtrip.yml` | `nightly` | `scripts/native_b30_drive.mjs` | B30 章节重编号 roundtrip（维护意图→可审阅映射→原子 seq→刷新/消费者） |
| `b30-volume-blueprint-kind-boundary.yml` | `nightly` | `scripts/native_b30_drive.mjs` | B30 卷蓝图/卷章类型边界（Volume 设计态 vs Chapter 行） |
| `b33-authoring-intent-judgment-reliability.yml` | `nightly` | `scripts/native_b33_drive.mjs` | B33 语义判断与机械守卫分工（真实模型条件性 no-op/讨论/守卫/正例） |
| `au03-context-read-failure.yml` | `nightly` | `scripts/native_au03_drive.mjs` | AU03-CONTEXT 读取失败/未知 vs 真实空（原生故障注入 + 真实模型） |

## Blocked Real-LLM Scenarios (3)

| 文件 | Tier | 外部原生驱动 | 场景 |
|---|---|---|---|
| `b27-request-source-native.yml` | `release-real-llm` | `scripts/native_b27_request_source_drive.mjs` | B27 §9 CP3 外部原生 Tauri + 真实模型 M1/M2（供给声明与 memory 观察回流） |
| `au15-evidence-seeking-native.yml` | `release-real-llm` | `scripts/native_au15_evidence_seeking_drive.mjs` | B39 CP1 AU-15 外部原生 Tauri + 真实模型 A0/A1/A2（最小供给/按需求证/证据闭环） |
| `author-behavior-real-llm-subset.yml` | `release-real-llm` | `scripts/native_b71_behavior_drive.mjs` | B70 author-behavior 真实模型 holdout 语义子集（预注册入口） |

## Drafts (1)

| 文件 | 场景 |
|---|---|
| `b87-r01-request-cost.yml` | **draft（仅历史诊断/显式测量，不进入全局自动实模执行）**：B87 R01 可重算请求成本，真实桌面驱动 3/10/20 轮与事后 session/turn/pcall/prun 关联；见 [B87 §11](../../../tasks/slices/B87-model-interaction-request-projection.md#11-作者纠正后的目标一致性复核2026-11-13当前裁决)。 |

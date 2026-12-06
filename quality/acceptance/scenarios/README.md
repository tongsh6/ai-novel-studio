# quality/acceptance/scenarios/

> 本目录 `.yml` 文件是场景事实源，文件名与 id 一致，显式 `status: active|blocked|draft`；此表仅供阅读导航，不作为执行配置。正式场景由外部系统级原生驱动操作真实 Tauri 桌面窗口；draft 不进入通用执行入口。当前状态以 `bash scripts/quality_accept.sh --list` 与各文件为准。

## Active Scenarios (33)

| 文件 | Tier | 外部原生驱动 | 场景 |
|---|---|---|---|
| `pr-smoke-core-reply.yml` | `pr-smoke` | `scripts/native_b40_family_drive.mjs` | PR smoke 核心回复链（判断纪元普通聊天两轮） |
| `au01-empty-message-guard.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 空消息不会创建聊天 turn |
| `au01-frame-validation-friendly-error.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | frame 校验失败时作者友好提示 |
| `au02-natural-exploration-no-slot-form.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 模糊想法自然探索且不弹机械表单 |
| `agent-step-regate.yml` | `nightly` | `scripts/native_b40_family_drive.mjs` | 每个 AgentStep 重新经过 Orchestrator gate |
| `su01-local-secret-file-roundtrip.yml` | `nightly` | `scripts/macos_cgevent_local_secret_file_driver.swift` | 真实 Tauri WebView 本地密钥文件写读与脱敏 |
| `au02-candidate-adoption-bridge.yml` | `nightly` | `scripts/native_au02_direction.mjs` | 候选方向选择与采纳边界 |
| `b26-author-question-roundtrip.yml` | `nightly` | `scripts/native_b26_drive.mjs` | B26 明确问题选项与自由回复的持久回环 |
| `b31-author-reply-run-binding.yml` | `nightly` | `scripts/native_b31_evidence.mjs` | B31 原生任务选择与不可变 steer 提交及桌面重传 |
| `q3d-message-delivery-recovery.yml` | `nightly` | `scripts/native_q3d_delivery.mjs` | Q3D 消息重传身份与事实回执 |
| `b71-first-consumer.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71：AgentRun 原生多轮创作请求与观察回流 |
| `b71-authoring-transcript.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4a：续行、原生创作与质量复核共享 canonical transcript |
| `b71-authoring-profiles.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4b：角色设计与前序判断共享 canonical transcript |
| `au09-character-evolution-roundtrip.yml` | `nightly` | `scripts/native_b71_drive.mjs` | AU09/R08：主 Agent 单事件、采纳前零 canon 写入与角色记忆物化 |
| `b71-authoring-planning.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4b：短计划修订、暂停与继续、完整计划双交付、在途换目标及跨作品恢复 |
| `b71-authoring-revision.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71：质量发现卡片触发局部修订的真实原生验收 |
| `b71-authoring-pending.yml` | `nightly` | `scripts/native_b71_drive.mjs` | B71 CP4b：对话候选修订→作者采纳/放弃→恢复→新请求 |
| `wr01-chapter-mission-before-prose.yml` | `nightly` | `scripts/native_b71_live_drive.mjs` | 正文写作前由模型推导本章使命并进入执行简报 |
| `wr02-planning-mission-before-outline.yml` | `nightly` | `scripts/native_b71_live_drive.mjs` | 大纲起草前由模型推导本轮规划使命并进入规划 prompt |
| `au07-tooltrace-registry-redacted-io.yml` | `nightly` | `scripts/native_au07_drive.mjs` | 只读工具、Trace registry/redaction、持久回查及 ReplayReport 六问统一旅程 |
| `au08-reading-projection-failure-recovery.yml` | `nightly` | `scripts/native_au08_projection_drive.mjs` | 阅读投影读取失败与手动重试恢复 |
| `au11-quality-diagnosis-message-envelope.yml` | `nightly` | `scripts/native_au11_drive.mjs` | AI 引导式创作质量诊断（判断纪元普通回复来源/覆盖） |
| `au11-missing-workstate-policy.yml` | `nightly` | `scripts/native_au11_drive.mjs` | AI 引导式创作缺 WorkState 不编造（判断纪元覆盖如实） |
| `au12-correction-intent-roundtrip.yml` | `nightly` | `scripts/native_au12_drive.mjs` | 作品档案立项修订意图回到对话与采纳边界 |
| `q1c-adopted-content-revision.yml` | `nightly` | `scripts/native_q1c_drive.mjs` | Q1c 已采纳内容修订、覆盖确认与后续上下文 |
| `ua01-agent-run-failed-log-join.yml` | `nightly` | `scripts/native_ua01_run_failed_drive.mjs` | 最终 run_failed 的 wire/app-log/DB 三源关联 |
| `vs00g-trigger-c.yml` | `nightly` | `scripts/native_vs00g_trigger_c_drive.mjs` | R5 对话流盘点提议去重关闭与作者显式启动 |
| `agentic-loop-budget-deviation-replan.yml` | `nightly` | `scripts/native_agent_budget_drive.mjs` | ADR-0023 D5 预算缺口步骤多选 |
| `b29-existing-character-role-revision.yml` | `nightly` | `scripts/native_b29_drive.mjs` | B29 已有角色叙事身份修订（真实工作台 roundtrip + 多主角/同名/负例） |
| `b30-chapter-renumber-roundtrip.yml` | `nightly` | `scripts/native_b30_drive.mjs` | B30 章节重编号 roundtrip（维护意图→可审阅映射→原子 seq→刷新/消费者） |
| `b30-volume-blueprint-kind-boundary.yml` | `nightly` | `scripts/native_b30_drive.mjs` | B30 卷蓝图/卷章类型边界（Volume 设计态 vs Chapter 行） |
| `b33-authoring-intent-judgment-reliability.yml` | `nightly` | `scripts/native_b33_drive.mjs` | B33 语义判断与机械守卫分工（真实模型条件性 no-op/讨论/守卫/正例） |
| `au03-context-read-failure.yml` | `nightly` | `scripts/native_au03_drive.mjs` | AU03-CONTEXT 读取失败/未知 vs 真实空（原生故障注入 + 真实模型） |

## 真实模型任务

旧三条 blocked 登记已于 2026-12-06 退役。真实模型任务按 B27/B39/B70/B42 原义务、B71/B33/R18/B94 现役专项原生入口执行；缺证与未完成义务见 [known-gaps](../known-gaps.md)，不将 registry 中零 blocked 理解为全量通过。

## Drafts (1)

| 文件 | 场景 |
|---|---|
| `b87-r01-request-cost.yml` | **draft（仅历史诊断/显式测量，不进入全局自动实模执行）**：B87 R01 可重算请求成本，真实桌面驱动 3/10/20 轮与事后 session/turn/pcall/prun 关联；见 [B87 §11](../../../tasks/slices/B87-model-interaction-request-projection.md#11-作者纠正后的目标一致性复核2026-11-13当前裁决)。 |

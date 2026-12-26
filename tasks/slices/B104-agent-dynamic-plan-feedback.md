# B104 · 主创 Agent 可更新的执行计划与进度反馈

**状态：deferred（2026-12-24 17:57 作者同意登记，明确回到 Clean 主线；未启动设计或实现）**。

## 目标和来源

作者展示 Codex 计划截图：显示上一条消息之前的执行计划，包含正在进行、待处理等步骤；作者在执行中发新消息后计划可以更新。目标是让普通作者知道 Agent 正准备如何完成当前创作目标、已经做到哪里、补充要求如何影响接下来的工作，并能自然干预。它是当前 Agent 的执行意图及进度，不是小说的大纲、卷章结构或强制创作流程。

现役统一 Agent 运行目标、goal.version / target、实时 runtime state/event/snapshot、提交回执以及 steer 机制已经存在（[P1 第31轮](VS00D-G-GAP-RECONCILIATION.md#p1-governance-round31)）；但运行代码与前端没有 AgentPlan/MicroPlan 或 plan_drafted/plan_revised（[第33轮](VS00D-G-GAP-RECONCILIATION.md#p1-governance-round33)）。历史 [ADR-0023](../../docs/design/adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md) 曾有计划设计及验证，旧机械推进和多阶编排已由 [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 退役；其设计价值可参考，不意味着恢复原协议。不同于 [B77](B77-goal-centric-runtime-architecture.md) 的持续运行控制面研究、[B52](B52-longrun-batch-draft.md) 的批量创作和 B103 容量治理。

## 后续评审边界（非定稿协议）

- 先查重并核实当前单一 Agent/goal、真实事件、会话历史及界面消费者可提供什么，选择最小可用设计。不新增第二个 Planner、调度器、角色、工作流引擎、平行状态源或固定写作流程。仅复杂、确有沟通价值的任务由 Agent 按需使用计划；普通聊天不强制建计划。
- Agent 负责表达和修订执行意图；Application 负责真实身份、版本归属、应用一致性和更新投影。计划项完成不能冒充稿件已交付或作者已确认；产品不替模型编造计划。作者新消息可要求继续、补充、改方向或停止；保留已有已发生事实，过时目标及其计划不得接管新目标。如何持久化、是否显示旧计划快照、最小版本与事件形状须结合现有历史/状态设计评审，不能先造新实体。
- 界面表现参考截图而非照搬；不要求作者认识工具或内部场/章模型，也不让计划取代正常的问答交互。需核查长任务、新消息注入、取消、失败、等待反馈、重连及旧计划顺序。

## 启动与验收条件

作者明确结束 Clean 治理后，按优先级核定本任务设计；当前仅登记，不建立新库、不调用模型、不修改生产实现。未来先评审方案与真实现有能力，再以普通作者自然输入的真实桌面验证：复杂任务有可读计划，执行中补充或改变要求后计划合理修订，已完成/进行中/待办状态不虚构或混淆正式创作效果，正常简单聊天无需计划；取消、失败、重连及旧目标失效时 UI 和真实执行一致。保留实际工具调用、模型请求响应、交付数据与原生交互证据，区别模型选择与应用传递/更新缺陷；按资源授权与退出清理规则执行。

## 2026-12-26 作者反馈：当前创作过程可见性（仅登记，待50/100章观察后评审）

作者指出执行中可见反馈太少，希望知道实际在读哪个人物、哪一章、大纲等作品材料，读到了什么、分析了什么、如有联网查询做了什么，以及判断依据。参考 Codex、ChatGPT、DeepSeek Harness、Claude Desktop。不是把技术日志、私有推理或提示词原样显示，也不是强制每次先生成计划。

- **现状**：AgentEvent 已有 tool_started/tool_completed/provider_progress 等真实事件；AuthoringAgent 1284–1329 仅用通用工具名称生成开始/完成文案，payload 为 tool 与 observation_status，无具体业务对象、读取结果。ConversationTimeline.tsx 380–391 运行中仅显示 latestActivity.summary 和 spinner，另有回复流及可展开创作过程。第34章首轮46请求（29次搜索、5次读章、4次档案读取）累计22分钟，作者反馈后又反复查阅；真实“补充”同一run，在后继实际请求送达后两次模型调用即交稿。已有 canonical 历史和真实回执可供核对，不复制全量日志。
- **候选方向**：区分计划（准备做什么、可按需调整）、已发生操作（真实事件及具体业务对象，例如“已读第31章，查到第五日接孩子的约定”，须核来源覆盖，不把搜索命中当全文读取）、Agent 公开的简短判断与依据（实际引用、区分推断，不暴露私人推理）。默认聚合有意义反馈，必要时展开具体已读来源与查询结果；允许补充或停止。失败、未找到、未执行、不确定及正式交付分开，不编造百分比，不每个工具额外调用模型，不假设联网能力。沿用 AgentEvent、Presenter、会话与已有来源回查，避免第二事实源、Planner 或日志副本；协同 AU11/AU03，不重建任务。
- **对照参考**：Codex 官方长任务与 prompting guide https://developers.openai.com/blog/run-long-horizon-tasks-with-codex 及 https://developers.openai.com/cookbook/examples/codex/codex_prompting_guide 区分计划和简短进展；ChatGPT Deep Research https://help.openai.com/en/articles/10500283-deep-research-in-chatgpt 支持查看进度、执行中调整方向和来源；DeepSeek Harness https://deepseek.com/en/harness/ 及 https://github.com/DeepSeek-ai/DeepSeek-Harness/releases 提供轨迹检查与多步进展；Claude Code https://code.claude.com/docs/en/how-claude-code-works 及 https://code.claude.com/docs/en/desktop 支持工具结果、持续会话和运行中补充。后续具体桌面实际对照，不照搬开发者视图。当前B104仍 deferred，50/100章后据证据重新排期，不改代码、不启动专项测试或新库。

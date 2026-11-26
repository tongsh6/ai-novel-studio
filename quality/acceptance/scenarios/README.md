# quality/acceptance/scenarios/

> B41 CP1 起：本目录每个 yml 必须被 `../scenarios.yml` 的 `scenarios` 或 `drafts` 引用；标 **draft** 的文件只登记不执行、永不计 PASS（`drafts:` 为唯一受控注册表）。
单场景验收 manifest 目录。总表入口是 `../scenarios.yml`；本目录文件只描述验收标准、证据要求和 anti-hook 边界，不替代外部 driver。

## Files

| 文件 | 场景 |
|---|---|
| `b87-r01-request-cost.yml` | **draft（仅历史诊断/显式测量，不进入全局自动实模执行）**：按 B87 §38 原错误作品三轮及循环输入不再是业务验收或强制复跑前置。B87 R01 可重算请求成本，区分内容 UTF-8 / 稳定 JSON / 原始 HTTP 口径，System/Tools/Scope/History/Observation 互斥并记录 history/Writer 交叉维度；真实页面驱动 3/10/20 轮与事后 session/turn/pcall/prun 关联。冻结输入、实际批次、失败样本和验收状态仅见 [B87 §11](../../../tasks/slices/B87-model-interaction-request-projection.md#11-作者纠正后的目标一致性复核2026-11-13当前裁决)；注册不代表 PASS，测量完整不代签产品效果。 |
| `b71-authoring-pending.yml` | B71 CP4b 对话候选修订→作者采纳/放弃→恢复→新请求（**active/nightly；确定性 provider 原生批次 pending-08 已 77/77 PASS（2026-11-03），不代签实模**）：三 run 独立、两稿并存、Why 持久 replay/0 调用、采纳/放弃 0 Provider 与精确 receipt/唯一 CONFIRMED 事实、重启同 work/session 恢复、新请求真实 ACCEPTED/DISCARDED refs 与 judgment-only 权限；确定性 provider 不代签实模 |
| `b71-authoring-planning.yml` | B71 CP4b 独立计划→重规划→角色与世界设定双候选的原生 durable 验收；校验请求前缀、原生结果、版本/预算、Why与零canon写入；确定性接线不代签实模 |
| `b71-authoring-profiles.yml` | B71 CP4b 角色设计与前序判断共享 canonical transcript（真实 Tauri durable run；原生调用/应用校验/严格前缀/作者安全文案；确定性 provider 不代签实模） |
| `vs00g-trigger-c.yml` | VS00G 触发 C（**active/nightly**：真实 R5 提议；未关闭与关闭后跨扫描去重；原生恢复；活跃 finding 重绑；第二作品显式盘点；零新卡片/状态表/验收 hook） |
| `b27-natural-author-intent.yml` | B27 自然语言意图→创作效果映射（**草案**：manifest+driver 方案就绪，未注册 driver） |
| `b27-prompt-lifecycle-consistency.yml` | B27 统一任务语义真实工作台生命周期一致性（**active/nightly**：slice_verify 机制批次已 PASS，含 writer/evaluator 候选、待采纳、显式采纳、章摘要/trace、刷新恢复与下一轮持久事实；真实模型语义归 CP4 §6.1 矩阵） |
| `b34-author-intent-corpus-fixtures.yml` | B34 真实作者意图确定性 fixture（**draft**：progress_query/work_setup/discussion/world_foreshadow 边界/delegation-noise；slice_verify + application/agent tests；不注册真实模型 nightly） |
| `b31-author-reply-run-binding.yml` | B31 作者补充输入与待回复任务稳定绑定（**active/nightly**：slice_verify 确定性 provider 下的多 awaiting run 归属/显式问题 author_choice/目标可见/JoinRestore 稳定序；真实模型语义不在本场景） |
| `b28-whole-chapter-revision.yml` | B28 整章修订/排版范围/同章采纳（**active/nightly**：slice_verify 确定性 provider 下的章级目标+全章覆盖账、format_only 归一等价、content 只改指定处、replace_scope 同章替代/旧稿 superseded/刷新幂等、同名章澄清阻断、缺 ref 零写入；真实模型语义归 CP4） |
| `b47-c07-character-freshness.yml` | B47-C07 角色修订持久层整体 fingerprint（**active/nightly**）：真实页面 stale 作品「保存到作品」→ stale_base 拒绝且 characters 零写；fresh 作品成功仅改 narrative_role→PROTAGONIST；证据含 action_result/turn_result/seed.log/只读 DB 前后快照。 |
| `b47-canon-freshness.yml` | B47 持久 canon freshness（**active/nightly**）：stale/conflict/fresh 三作品真实页面矩阵——候选基线来自持久 canon 版本，stale（基线过期）与 conflict（未覆盖片段）在决策前 fail_with_recovery 零写入，fresh 对照正常采纳（旧稿 SUPERSEDED、新稿 ACCEPTED、mutation+1、阅读投影更新）；证据含 action_result/turn_result 回执、seed.log、只读 DB 前后快照。 |
| `b30-chapter-renumber-roundtrip.yml` | B30 章节重编号 roundtrip（**active/nightly**：维护意图→可审阅 old→new 映射→保存到作品→两阶段原子 seq 重编号；交换/密集重排/重复确认幂等；刷新 TOC/按章阅读消费新 seq；负例可解释拒绝零写入；卷蓝图仅 Volume/混排 type_mismatch） |
| `b30-volume-blueprint-kind-boundary.yml` | B30 卷蓝图/卷章类型边界（**active/nightly**：真实页面规划卷章+规划下一卷采纳后蓝图只存 volumes.blueprint、Chapter 只含真实章节/不占 seq；seed harness 非法混排 type_mismatch 零行） |
| `b29-existing-character-role-revision.yml` | B29 已有角色叙事身份修订（**active/nightly**：真实输入唯一别名指定主角→revise_character_profile+character_ref→候选 ENSEMBLE_POV→PROTAGONIST→保存→同 character_id 原子更新/角色数不变/其它主角保留/正文 hash 不变/receipt committed_changes；同名 ask 零写入；讨论零候选；刷新 roster/「谁是主角」多主角全列；放弃/跨作品/重复采纳负例） |
| `au01-empty-message-guard.yml` | 空消息不会创建聊天 turn |
| `au01-frame-validation-friendly-error.yml` | frame 校验失败时作者友好提示 |
| `au01-ordinary-chat-two-turn-roundtrip.yml` | 普通聊天两轮真实工作台闭环 |
| `au01-turnresult-recorder-ui-consistency.yml` | TurnResult、recorder 与恢复 UI 一致 |
| `ua01-agent-bounded-roster-to-character-design.yml` | 复合角色任务启动 bounded AgentRun 并产出待采纳角色草稿 |
| `agent-bounded-roster-to-character-design.yml` | AgentRun 角色阵容 Observation 传递到角色设计 |
| `agent-step-regate.yml` | 每个 AgentStep 重新经过 Orchestrator gate |
| `agent-no-multistep-plan-bypass.yml` | AgentRun 不把多步计划作为 ToolRequest 批量旁路执行 |
| `agent-event-author-safe.yml` | AgentEvent 只暴露作者安全摘要和引用 |
| `agent-channel-fast-ack.yml` | Channel 快速返回 bounded run_id 后异步广播结果 |
| `agent-interrupt-safe-point.yml` | AgentRun pause 在协作式 safe point 停止 |
| `agent-cancel-target-binding.yml` | AgentRun cancel 绑定 active run_id 并协作式取消 |
| `agent-steer-replan.yml` | AgentRun 主输入 steer 绑定 active run_id 并广播重规划状态 |
| `agent-natural-language-steer.yml` | 运行中主输入框自然语言 steering 绑定 active AgentRun |
| `agent-awaiting-author-steer-resume.yml` | 等待作者补充后由真实任务输入恢复同一 AgentRun，且不重复旧确认提示 |
| `agent-awaiting-author-input-required.yml` | awaiting_author 必填补充：无裸继续、空输入禁发、刷新后 steer 消息与停等提示各恢复一次（DS03） |
| `agent-bounded-refresh-live-resume.yml` | 刷新后活 runtime 重连同一 bounded run，继续按钮原地恢复且不产生第二个 run（DS03） |
| `agent-dead-bounded-run-expiry.yml` | 后端重启后失活 bounded run 诚实降级为「原任务已失效」，只能预填 goal 重新发起新 run（DS03） |
| `agent-loop-budget-limit.yml` | AgentRun 受作者预算限制停止等待作者 |
| `agent-no-progress-stop.yml` | AgentRun 重复无进展时停止等待作者 |
| `agent-plan-exhausted-awaiting-reason.yml` | 判断循环只读计划耗尽停等：页面可见结构理由（计划/已完成/目标产出尚未完成/已核对/下一步）、刷新不丢、回复语义、补充后同一 run 恢复完成（B23 CP5） |
| `agent-archive-read-during-run.yml` | AgentRun 运行中作品档案仍可读取 |
| `agent-tentative-boundary.yml` | Agent 产物保持 tentative，不自动采纳或写主档案 |
| `agent-revision-orchestrator-boundary.yml` | 修订候选动作重新经过 Orchestrator 后再执行 |
| `quality-revision-action-run-anchoring.yml` | 质量修订动作的稳定回执、来源工作回合、同 run 控制与刷新重连 |
| `agent-replay-no-provider.yml` | Agent/修订 replay policy 不重新调用 provider |
| `agent-work-isolation.yml` | 源作品 AgentRun 迟到输出不污染切换后的目标作品 |
| `agent-provider-call-budget.yml` | AgentRun step/tool/provider 调用预算可追踪 |
| `agent-durable-resume-long-run-task.yml` | Durable AgentRun 关联 LongRunTask 并可恢复（CP5，active/nightly） |
| `agent-provider-execution-stream-unified.yml` | 普通对话 ProviderExecution facts 投影为 developer telemetry，并证明 `author_reasoning` chunk 逐段驱动 46§9 reasoning UI 增长；developer 侧可见 request_prepared / request_dispatched / provider_chunk / response_received 中间进展（CP4D/CP5/CP6，active/nightly） |
| `agent-provider-execution-activity-restored.yml` | ProviderExecution activity 在 session 恢复时保持 AgentRun summary-only，作者展开同一 assistant 工作详情后通过 scoped AgentRun activity API 异步恢复 developer telemetry 与 ProviderRun usage/event/output summary；断言 ProviderRun 事件序列、输出摘要和 no-provider-recall 边界在展开后可见（CP6，active/nightly） |
| `agent-session-transcript-lazy-page.yml` | 长 session 恢复时 transcript 首屏只取最新页，作者点击“加载更早对话”后按 cursor 异步取回旧消息；旧 assistant 的“工作详情”仍通过 scoped AgentRun activity API 原地展开 ProviderRun replay，且加载旧页/展开详情都不重新调用 provider（CP6，active/nightly） |
| `agent-provider-execution-error-author-safe.yml` | 普通对话 ProviderExecution error facts 投影为 developer telemetry（CP6，nightly active） |
| `agent-provider-cancel-honest-boundary.yml` | Provider cancel 通过统一 ProviderExecution 取消（CP6，nightly active） |
| `agent-readonly-batch-profile.yml` | AgentRun 只读 batch profile 可并行读取且不写作品事实（CP6，nightly active） |
| `agent-prose-drafting-with-quality.yml` | AgentRun 正文草稿 Profile 复用正文质量复核链路 |
| `p1-prose-companion-artifacts.yml` | 一次正文生成产出正文与四类待采纳伴生要素，并验证选择性采纳 |
| `wr01-chapter-mission-before-prose.yml` | 正文写作前由模型推导本章使命（依据 ref 机器核验）并进入执行简报与推理区（WR01） |
| `wr01-chapter-mission-author-decision.yml` | 本章使命落章计划（暂定）→ 档案大纲 tab 作者改写 → 下次写作 0 调用直接采用作者版（WR01b） |
| `wr02-planning-mission-before-outline.yml` | 大纲起草前由模型推导本轮规划使命（依据 ref 机器核验）并进入规划 prompt（WR02） |
| `ca03-carry-registry-observability.yml` | 创作调用携带三分日志（carried/gated/empty）与携带登记表一致（CA03） |
| `ca04-carry-gap-closure.yml` | 拍板放行的三条新携带各有真实数据源时 carried：正文+全书进度/规划+作品事实与风格/世界观+阵容（CA04） |
| `wr01c-planning-mission-decision.yml` | 规划使命暂定落作品→档案工作级块作者改写→下轮规划 0 调用直取→why 弹窗结构化使命区块（WR01c） |
| `d1-character-vacuum-to-named-roster.yml` | 角色真空→真空守则取名指令→伴生角色 seed 采纳建档→次轮阵容进写作、守则切换（D1 CP2） |
| `d3-summary-lazy-repair.yml` | 摘要异步失败不阻采纳→读取侧惰性补做→补做摘要回流后续写作 prompt（D3） |
| `d4-planner-transient-retry.yml` | 计划起草首调瞬态失败→单次原样重试成功→retry 事件留痕、run 正常完成（D4） |
| `d6-purpose-model-routing.yml` | 按用途分模型：writer 覆盖仅命中写作调用、其余跟随全局、按用途设置区真实可见（D6） |
| `agent-conversation-turn.yml` | 普通对话输入统一进入 AgentRun（判断纪元 reply 直通；机械准备 1 步 + 判断① 1 次 auto 调用） |
| `agentic-loop-plan-replan-reasoning.yml` | ADR-0023 D6 短计划耗尽后判断②续行修订计划并继续完成（判断纪元 prose 基座） |
| `agentic-loop-no-deviation-direct.yml` | 判断纪元无偏离直通：判断① reply、2 步/2 调用、不消费 replan |
| `agent-plan-native-tool-calling-protocol.yml` | ADR-0023 CP4 AgentPlan 原生 tool calling（判断纪元 prose 基座 + activity API + native names） |
| `agentic-loop-budget-deviation-replan.yml` | ADR-0023 D5 预算缺口 TurnResult 携带步骤选择；规划开销不计执行步，作者可勾选多个步骤，执行后恢复剩余计划并再次停等 |
| `agentic-loop-tool-failure-replan.yml` | ADR-0023 D1 工具失败后判断②续行停等作者（await 模式，无最终 TurnResult） |
| `agentic-loop-quality-deviation-replan.yml` | ADR-0023 D2 质量发现驱动判断②改进闭环（plan_revised→artifact_superseded→completed） |
| `agentic-loop-gate-deviation-replan.yml` | ADR-0023 D4 Orchestrator gate deny 后判断②续行停等作者（writer 未派发） |
| `agentic-loop-deterministic-gap-replan.yml` | ADR-0023 D7 确定性缺口后判断②续行停等作者（missing policy 阻断 writer） |
| `agent-plot-outline-with-context.yml` | AgentRun 章节大纲 Profile 生成待采纳大纲草稿 |
| `agent-world-building-with-context.yml` | AgentRun 世界设定 Profile 生成待采纳伏笔草稿 |
| `agent-world-building-style-rule-with-context.yml` | AgentRun 世界设定 Profile 生成待采纳写作规则草稿 |
| `agent-character-evolution-with-context.yml` | AgentRun 角色演化 Profile 生成待采纳角色记忆草稿 |
| `au02-candidate-adoption-bridge.yml` | 候选方向选择与采纳边界 |
| `au02-candidate-continuation.yml` | 候选方向继续讨论 |
| `au02-candidate-fallback-ui.yml` | 候选坏格式 fallback 仍渲染可用候选卡（**blocked 2026-10-27**：判断纪元候选帧只能由 propose_creative_directions 产生；坏/空候选在协议层安全失败或落为 casual_reply，到不了应用 fallback；见 `../known-gaps.md`） |
| `au02-candidate-multiturn-context.yml` | 候选方向继续讨论后的多轮上下文保持 |
| `au02-freeform-followup-after-candidate.yml` | 候选卡出现后仍可自由追问 |
| `au02-natural-exploration-no-slot-form.yml` | 模糊想法自然探索且不弹机械表单 |
| `au02-unadopted-candidate-no-reading-fact.yml` | 未采纳候选不进入阅读或作品事实 |
| `au03-archive-session-filter.yml` | 归档会话默认隐藏且可搜索回看 |
| `au03-branch-from-history.yml` | 从历史会话继续创建新分支会话 |
| `au03-context-source-ui.yml` | 上下文来源可见解释 |
| `au03-current-work-context-ssot.yml` | 最新作品背景与当前会话 transcript 分层 |
| `au03-long-session-compression.yml` | 长会话压缩上下文 |
| `au03-session-history-readonly.yml` | 历史会话只读回看 |
| `au03-session-new-active.yml` | 新建会话成为当前 ACTIVE，原 ACTIVE 转为只读历史 |
| `au07-behavior-trace-terminal-replay.yml` | Behavior terminal close/resolution refs 可回放 |
| `au07-partial-replay-ui.yml` | 旧 turn partial replay 诚实提示 |
| `au07-persisted-trace-query.yml` | 旧 turn 为什么入口通过持久 trace scoped replay 回查 |
| `au07-trace-query-scope-negative-matrix.yml` | trace 查询跨作品/会话负向矩阵 |
| `au07-tooltrace-registry-redacted-io.yml` | ToolTrace registry snapshot 与 redacted I/O |
| `au07-state-trace-adoption-replay.yml` | 采纳与阅读投影携带可回放 StateTrace |
| `au07-trace-why-entry.yml` | 工作台为什么入口与 author-safe trace 摘要 |
| `au08-volume-structured-planning.yml` | 分卷规划物化为多卷目录（档案大纲与阅读目录按卷分层；B11A 2026-10-22 两轮扩展：规划产出卷蓝图行→档案逐卷只读可见卷蓝图→get_toc 两卷 blueprint CONFIRMED/source_ref 绑定采纳 artifact、章归属不变→真实正文草稿 turn 的 writer prompt 恰一份「当前卷蓝图（设计态）」段（不串卷/不进草稿）且 writing_coordinate volume_ref == TOC 当前卷 id→CP5 卷级收束守则段（全书优先措辞）位于卷蓝图段后空行分隔仅 1 次、非默认分支不出现→CP3 档案「规划下一卷」真实按钮→机械 scope（next_seq=3/next_chapter_seq=13）→scoped 候选仅第三卷蓝图+3 章→采纳→三卷 TOC 5/7/3、章 seq 1..15、前两卷不变、planner prompt 机械范围段 5/5 且旧全书卷数指令 0 次） |
| `ua01-agent-run-failed-log-join.yml` | 最终 run_failed 的 wire/app-log/DB 三源关联（**active/nightly，2026-10-31 原生 8/8 PASS**；完整失败矩阵与独立 DecisionTrace 不在本场景关闭） |
| `au08-reading-projection-failure-recovery.yml` | 阅读投影读取失败与手动重试恢复（原生 driver/预注册已接线；未取得批次 PASS 前不得宣称闭环） |
| `au08-reading-return-context.yml` | 阅读返回工作台后保持同一 work/session 上下文 |
| `au08-reading-readonly-no-write.yml` | 阅读模式查看、导出和返回保持只读 |
| `au09-adopt-setting-recall.yml` | 档案伏笔规则采纳为可召回设定 |
| `au09-archive-stats-current.yml` | 作品档案概览统计读取当前作品真实事实 |
| `au09-au03-session-memory-layering.yml` | AU-03 会话与 AU-09 记忆来源分层 |
| `au09-character-dossier-roundtrip.yml` | 角色主档案采纳回写并进入后续上下文 |
| `au09-cross-work-memory-isolation.yml` | 跨作品记忆与档案隔离 |
| `au09-memory-create-recall.yml` | 作者创建确认记忆后进入对话召回 |
| `au09-memory-management-entry.yml` | 记忆管理入口与生命周期终态不召回 |
| `au09-memory-management-filter-matrix.yml` | 记忆管理筛选矩阵 |
| `au09-memory-trace-roundtrip.yml` | 记忆生命周期与引用追溯 |
| `au09-validity-window-recall.yml` | 章节有效期窗口过滤记忆召回 |
| `au04-confirm-before-execute.yml` | 高风险执行先确认并重新 gate |
| `au04-confirmation-tool-failure-recovery.yml` | 确认后工具失败可恢复且不生成待采纳草稿 |
| `au04-confirm-idempotency-ui.yml` | 高风险确认重复点击不重复执行 |
| `au04-stale-confirmation-ui.yml` | 旧确认在上下文推进后不能执行 |
| `au06-single-active-confirmation.yml` | 单一活跃 confirmation 只允许最新等待态执行；同时为 AU-03 A4 提供开放 behavior author-safe context ref 证据 |
| `au04-confirmation-ttl-ui.yml` | 过期确认不能执行 |
| `au04-disabled-confirmation-action-ui.yml` | 禁用确认动作不可提交 |
| `au04-history-confirmation-readonly.yml` | 历史确认只读不可执行 |
| `au04-cross-work-confirmation-guard.yml` | 跨作品切换后源作品确认不可执行 |
| `au04-latest-context-rebase-confirmation.yml` | 确认执行前作品变化会被重新组装进 re-gate |
| `au05-adoption-safety-freshness.yml` | 采纳安全与新鲜度 |
| `au05-canon-conflict-recovery.yml` | 正典冲突恢复 |
| `au05-conflict-cross-work-recovery.yml` | 跨作品冲突恢复 |
| `au05-discard-author-action.yml` | 放弃待采纳草稿不写入作品事实 |
| `au05-stale-conflict-cross-work-freshness.yml` | 过期候选跨作品新鲜度拒绝 |
| `au10-workbench-matrix-layout.yml` | 工作台 1280x800 基线矩阵 |
| `au10-workbench-recovery-cancel-waiting.yml` | 取消确认等待后工作台可继续 |
| `au10-workbench-recovery-disconnect-timeout.yml` | Provider 不可达后工作台可恢复 |
| `au10-workbench-recovery-provider-timeout.yml` | Provider 超时后工作台可恢复 |
| `au10-workbench-recovery-reconnect.yml` | WebSocket 断线重连后工作台可继续 |
| `au10-workbench-recovery-taskstate.yml` | 工作台 task_state 生命周期可见 |
| `au11-quality-diagnosis-message-envelope.yml` | AI 引导式创作质量诊断（**blocked：B40 CP1 重锚完成但 native 系统级 PASS 未闭环**；browser-surface 机制预验通过，真实模型语义归 B42，见 known-gaps） |
| `au11-missing-workstate-policy.yml` | AI 引导式创作缺 WorkState 不编造（**blocked：B40 CP1 重锚完成但 native PASS 未闭环**；browser-surface 机制预验通过，真实模型语义归 B42） |
| `au12-work-profile-overview.yml` | 作品档案立项概览只读视图 |
| `au12-profile-read-failure-degrade.yml` | 作品档案读取失败诚实降级与重试恢复 |
| `au12-correction-intent-roundtrip.yml` | 作品档案立项修订意图回到对话与采纳边界 |
| `au12-work-profile-status-isolation.yml` | 作品档案状态、空字段与跨作品隔离 |
| `au14-fact-inventory-roundtrip.yml` | 作品档案主动盘点与既有设定种子逐项采纳 |
| `au14-finding-inventory-arc-loop.yml` | 主角缺位 finding 绑定盘点，采纳主角后由下一章正文采纳开始弧光记账 |
| `au14-assumption-confirm-roundtrip.yml` | 盘点激活暂定主角，作者确认就地转正为唯一已确认角色 |
| `au14-assumption-provisional-injection.yml` | 激活假定计入主角在场判定并带【暂定】标注，否决后缺席守则回归 |
| `dogfood-runner.yml` | P1 长篇狗粮运行器 |
| `e2e-01-full-chain.yml` | E2E-01 端到端全链路聚合验收 |
| `e2e-01-readonly-tool-trace.yml` | E2E-01 只读工具调度与 trace 回查 |
| `e2e-01-replay-report.yml` | E2E-01 ReplayReport 六问结构化回放 |
| `e2e-01-channel-action-security.yml` | E2E-01 Channel action 来源与授权安全回归 |
| `p1-chapter-adoption-reading.yml` | 已采纳章节正文进入阅读投影 |
| `p1-chapter-draft-generation.yml` | 章节草稿生成闭环 |
| `p1-chapter-edit-then-accept.yml` | 修改后保存正文进入阅读投影 |
| `p1-chapter-expansion.yml` | 自然续写累积单章达标 |
| `p1-chapter-expansion-multichapter.yml` | 多章正文各归各章并可导航阅读 |
| `p1-chapter-overwrite-confirm.yml` | 覆盖已有章节必须确认并原位替换 |
| `p1-chapter-plan-minimum.yml` | 章节计划最小闭环 nightly |
| `p1-chapter-word-count-target.yml` | 作者目标字数进入正文生成链路 |
| `p1-export-minimum.yml` | 阅读投影导出全书 Markdown |
| `p1-plan-incremental.yml` | 增量章节规划追加新章且不改旧章 |
| `p1-prose-execution-brief.yml` | 正文生成携带场级执行简述 |
| `p1-prose-quality-adoption-boundary.yml` | 质量修订候选采纳边界 |
| `p1-prose-quality-evaluator-degrade.yml` | 质量评估降级诚实提示 |
| `p1-prose-quality-finding-roundtrip.yml` | 形式候选、修辞裁决与章节节奏真实页面往返 |
| `p1-prose-revision-candidate.yml` | 质量发现后按问题重写为修订候选 |
| `p1-word-count-audit.yml` | 阅读投影短章审计与 P1 进度 |
| `q3b-capability-gap-honest-reply.yml` | 存档意图无承接时诚实缺口回复与登记路径 |
| `q1b-live-archive-roundtrip.yml` | 真实模型多轮原文存档、采纳前后事实与刷新追问；禁止确定性替身 |
| `q3d-message-delivery-recovery.yml` | 外部丢回执、断线/刷新/重启后稳定身份与完成/失败/失活回执 |
| `q3d-long-session-adoption-state.yml` | 15 份候选跨 20 轮及 80 条窗口恢复、预算外查询、旧候选采纳与终态恢复 |
| `q3d-author-registration-guards.yml` | 原文来源缺失/越界/执行矛盾安全拒绝、刷新失败恢复、纠正后作者采纳 |
| `q3d-candidate-semantics.yml` | 仅记录与流程建议矛盾校验、旧方向权限撤销、正常创作讨论与产物三类操作 |
| `q1b-candidate-lifecycle.yml` | 对话修订/放弃、原稿与修订关系、重复登记与编辑后状态恢复 |
| `q1b-candidate-stale-modal.yml` | 两个真实视图之间的候选终态变化，旧编辑拒绝且保留作者输入 |
| `q1b-candidate-revision-adoption.yml` | 只讨论不执行、按上轮要求修订、显式采纳新稿，再以真实回执放弃原稿 |
| `q3d-message-outcome-roundtrip.yml` | 只读结果回填、跨轮原文、重复保护；DS02 旧小写采纳状态恢复与作者采纳 |
| `q3c-author-content-materialization.yml` | 作者内容字节直达待采纳候选并经作者采纳入档 |
| `su01-api-key-secret-redaction.yml` | API Key 配置流与 secret redaction |
| `su01-local-secret-file-roundtrip.yml` | 真实 Tauri WebView 本地密钥文件写读与脱敏 |
| `su01-lmstudio-disconnected-health.yml` | LM Studio 未启动时的模型断开态 |
| `su01-model-provider-switching.yml` | 模型供应商运行时切换 |
| `su01-provider-endpoint-validation.yml` | 供应商 endpoint URL 校验 |
| `su01-provider-health-model.yml` | 供应商健康状态与模型徽标 |
| `su01-provider-model-list-success.yml` | 供应商实时模型列表成功矩阵 |
| `su01-provider-splash-local.yml` | **active（driver 已注册，2026-11-12；真实批次证据待跑）**：本机 Splash provider 真实页面闭环（registry/可编辑端点/live 模型列表/连接/保存切换/真实 turn）；nightly/live，需本机 Splash 服务与已加载模型；未产出真实 Tauri 批次证据前不计 PASS |
| `su01-provider-strata-local.yml` | Strata App 统一推理后台 provider 真实页面闭环（registry/统一端点/模型列表/连接/保存切换/真实 turn） |
| `su01-provider-test-failure-ui.yml` | 模型测试连接失败反馈与恢复 |
| `su01-provider-vendor-matrix.yml` | 供应商矩阵扩展（OpenAI/Minimax/智谱/Kimi/Gemini）与认证方式区分 |
| `su02-artifact-projection-trace-isolation.yml` | 作品间 artifact / projection / trace 隔离 |
| `su02-empty-start-unnamed-work.yml` | 空工作区自动启动未命名作品 |
| `su02-work-lifecycle-management.yml` | 作品生命周期命名新增、改名与安全移出 |
| `su02-pending-result-work-isolation.yml` | 慢回复迟到结果按作品归属 |
| `su02-work-restart-recovery.yml` | 作品重启恢复与 stale lastOpened 降级 |
| `su02-work-switching.yml` | 运行时作品切换与 Channel 重连 |
| `su03-assistant-display-name.yml` | AI 显示名按作品隔离 |
| `vs00c-cp3-structured-context.yml` | VS-00C CP3 结构化章节上下文 |
| `vs00c-cp4-chapter-plan-structure.yml` | VS-00C CP4 结构化章方向 |
| `vs00c-cp5-reader-effect-brief.yml` | VS-00C CP5 读者效果与自报告 |
| `vs00c-cp0-missing-chapter-block.yml` | VS-00C CP0 缺失目标章阻断写作 |
| `vs10-observability-spine.yml` | 浏览器可观测性主链 |
| `judgment-explore-internal.yml` | 判断探索：已采纳正文事实检索与出处引用（待复跑，blocked） |
| `judgment-explore-chapter-plan.yml` | 判断探索：设计态章节计划检索与出处引用 |
| `judgment-explore-chapter-full-read.yml` | 判断探索：长章按 chapter_ref 分页完整读取 + 续读 footer 逐字复用 + 末页事实引用（B24 CP3） |
| `b71-first-consumer.yml` | B71：原生 assistant/tool 多轮请求、观察 refs/next_offset 回流与 Base 去重（复用长章页面链） |
| `b71-authoring-transcript.yml` | B71 CP4a：超时后同 run 续行，原生创作/质量调用与应用结果闭合、阶段工具投影、durable checkpoint 与作者安全文案 |
| `b71-authoring-revision.yml` | B71 质量发现卡片局部修订：真实档案章行→source 正文/质量 finding→author_action 新 bounded run→两次真实原生调用（首轮 arguments={} 产生 provider_response_invalid failed validation、次轮合法 local 修订）→原稿保留/范围外字节不变/Why 零调用；作品事实两段不变，source 阶段仅按 VS-00E §16.8 落暂定章使命并以逐章设计态见证单独核验，final 仅新增 receipt |
| `judgment-plan-multi-step.yml` | 判断①判复杂 → 模型自产多能力计划 → 多产物停待采纳（ADR-0025 CP4；B13b BB-12 注册） |
| `au13-arc-ledger-roundtrip.yml` | 弧光账自动更新、探索引用与后续正文投影 |
| `au13-review-adjudication-roundtrip.yml` | 审读报告逐项裁决 + 提前收官/卷级负债（R10/R11）正触发 |
| `au13-revise-prose-sibling.yml` | 全书审读 revise_prose 处置产出 sibling 修订候选、原稿保留 |
| `au10-workbench-render-stability.yml` | 工作台渲染稳定性与作品切换原子性 |
| `b17-writer-timeout-steer.yml` | writer timeout 真实原因呈现与 scoped steer 同 run 恢复 |

- [b26-author-question-roundtrip.yml](b26-author-question-roundtrip.yml)：B26 真实 Tauri 有选项/空选项/自由回复与刷新、原话和运行绑定回归。

- [b26-business-output-roundtrip.yml](b26-business-output-roundtrip.yml)：B26 原生方向、原文登记/去重/放弃/采纳、能力缺口与续行问题，外部系统 UI + wire/持久化对账。

- [judgment-plan-multi-step.yml](judgment-plan-multi-step.yml)（`native_protocol_matrix`）：B26 计划矩阵原生三路径（同批计划/另行起草/核对后修订）；外部驱动 `scripts/macos_cgevent_plan_matrix_driver.swift`，证据检查 `scripts/native_plan_evidence_check.mjs`；证据 `artifacts/slice-verify/judgment-plan-multi-step-tauri-native/summary.json`。

## B27 CP4 页面场景

- [b27-prompt-lifecycle-consistency.yml](b27-prompt-lifecycle-consistency.yml)（**已注册 active/nightly**）：B27 统一任务语义在真实工作台的生命周期一致性——判断.execute(prose)→计划→writer 草稿+独立 evaluator→待采纳（零自动采纳/零写入）→刷新恢复→作者显式采纳→trace/章摘要持久化→再刷新→下一轮按持久事实回答→判断/取证引用。外部 driver 为 `frontend/slice-verify/external-ui-driver.mjs`（`driveB27PromptLifecycleConsistency`），verifier 在 `frontend/slice-verify/native-tauri-verifier.mjs` 用真实 app JSONL 对账；入口 `bash scripts/quality_accept.sh b27-prompt-lifecycle-consistency --surface tauri`，机制 PASS 证据 `artifacts/slice-verify/b27-prompt-lifecycle-consistency-tauri/summary.json`。**声明边界**：机制/生命周期证据使用 slice_verify 确定性 provider；真实模型自然语言语义（含 M01/M05/M19/M20 顺序）归 B27 §6.1 20 例双臂矩阵，不由本场景替代。
- [b27-natural-author-intent.yml](b27-natural-author-intent.yml)：自然语言意图→创作效果（仅排版/方向/只聊/能力缺口/支持修订/版本）页面表达草案；未注册、无 PASS 证据。

## B31 页面场景

**B31 / Q3D 边界（2026-10-25 CP3 文档同步）**：显式问题/选项回复由 `agent-awaiting-author-*` 与 `b26-author-question-roundtrip` 场景承担；`q3d-message-delivery-recovery` 只验证 **steer 投递恢复**（丢回执/断线/刷新/重启后的稳定身份、目标版本只推进一次、完成/失败/失活回执），不验证显式问题回复语义。按 B31 §6.2 Q02，存在其他 run 的未答 open question 时普通主输入不 plain steer（按新请求 + 可见提示）；因此 Q3D 恢复步骤使用**无 open author_question 的 awaiting 形状**（plan-exhaust awaiting）驱动 steer。`q3d-message-delivery-recovery.yml` 本体由 B31 CP3 场景任务同步（task-44），本 README 仅登记口径。

- [b31-author-reply-run-binding.yml](b31-author-reply-run-binding.yml)（**已注册 active/nightly**）：B31 作者补充输入与待回复任务的稳定绑定——同会话两个 live awaiting_author run（B26 问题 run Q + 结构调整 plan-exhaust run S）下：Q open 时普通主输入按新请求（user_message 新 run）+ 可见提示，不 plain steer 到错误 run；两个 live-only run 歧义时可见提示 + 真实任务选择，点选后 steer 该 run 且 wire 带 `expected_goal_version`、ack 返回 `resolved_run_id`/`binding_source`；显式「回复此问题」仍 author_choice 绑定 Q；刷新/重连（JoinRestore 稳定序）后普通输入仍不串 run。driver `driveB31AuthorReplyRunBinding`，证据 `artifacts/slice-verify/b31-author-reply-run-binding-tauri/`。**边界**：确定性 provider 绑定/生命周期证据；真实模型自然语言语义质量归 B27 §6.1 矩阵。

## B28 页面场景

- [b28-whole-chapter-revision.yml](b28-whole-chapter-revision.yml)（**已注册 active/nightly**）：B28 整章修订/排版范围/同章采纳的真实工作台闭环——先经真实 UI 生成 `edit_then_accept` 同章两段 accepted 正文（初稿 2517 字符 + 零换行续写 1075 字符），再：
  - **T0a** 同名两章 + 作者仅给标题 → 产品澄清阻断（可见「多个标题/章节卡片/章序号」文案、零候选/零写入/不新建章/不跨章误绑，B28 Q01）；
  - **T0b** 唯一标题主作品生成候选带 `chapter:<uuid>` → `edit_then_accept` 同章绑定；
  - **T1** 「把已保存的第一章正文整理修订一下，只调整分段和排版，不要改字句。」→ 判断绑章目标、writer prompt 含两片段全文/顺序、候选顶层 `target_chapter_ref` + `modification_scope=format_only` + `adoption_effect{replace_scope,coverage complete,covered,expected_base_versions}` + `base_text`；冻结归一（行尾空白/换行形式/文末空行）后候选与整章源字节等价；「保存修订稿」→ replace_scope 同章替代（chapter_id/seq/章数不变、旧 draft SUPERSEDED 历史可查、阅读/刷新消费新值）；
  - **T2** 内容修订只改「二十五岁→三十岁」→ 候选仍覆盖全章、其余逐字、同章替代不新建；
  - **T3** 刷新/重复采纳幂等；**T4** 缺 accepted ref → 澄清阻断、零写入、不新建章。
  - **CP3 消费面（T5–T8）**：阅读/章节投影正文 hash == 新候选（冻结归一）、本章有效字数 == 正文有效字数（3127）、刷新重进一致；章摘要刷新/重建（当前 ACCEPTED 摘要 revision_base 指向新 draft、无 superseded 旧源引用）；下一轮追问真实主输入触发 prose_search（「三十岁」命中新正文、「二十五岁」未检索到），判断上下文/llm prompt 读新整章正文；旧 3 份 accepted 全部 SUPERSEDED 且历史内容可查、当前投影仅 1 条新整章稿；档案/阅读可见目标章与范围。
  driver `driveB28WholeChapterRevision`，verifier `findB28WholeChapterRevisionEvidence`（**48 checks** + measured，10 trials，证据 `artifacts/slice-verify/b28-whole-chapter-revision-tauri/`）。**边界**：确定性 provider 状态链/契约证据；真实模型原话/改述与排版质量归 CP4；format_only_violation 端到端负例暂由 CP1 单测+CP4 覆盖；产品当前无作者可点的独立正文搜索页面入口（检索证据经真实主输入→prose_search 工具链+DB 投影对账），档案大纲当前不渲染章摘要文本（摘要以 DB 当前 ACCEPTED 行+app 事件为证据）。

## B30 页面场景

- [b30-chapter-renumber-roundtrip.yml](b30-chapter-renumber-roundtrip.yml)（**已注册 active/nightly**）：真实 Tauri 页面验证既有章节结构维护闭环——seed 两卷（第二卷 3 章标题第11/12/13章但真实 seq 3/4/5，各带 accepted 正文/摘要）→ 真实输入「把第2卷章节编号理顺，内容不要动」→ judgment `maintain_chapter_structure` → 候选卡可见 old→new 映射（display_number_only/warnings）→「保存到作品」→ 两阶段原子 seq 更新（回执 committed_mapping/object_count/warnings）→ chapter_id 集合/章数/归卷/正文 hash/title 文本/摘要引用不变；随后点名两章对调、再次 dense 幂等、刷新后 TOC/按章阅读消费新 seq；负例（多卷未点名/越界第九卷/重复编号）澄清或作者可见拒绝、零写入、不回退大纲/新正文；卷蓝图/规划下一卷与 harness 混排 type_mismatch 同场景取证。driver `driveB30ChapterRenumberRoundtrip`，证据 `artifacts/slice-verify/b30-chapter-renumber-roundtrip-tauri/`（30 checks）。**边界**：确定性 provider 产品链证据；真实模型原话/改述意图由 CP4 单槽 model_behavior 证据分开报告，不替代本 PASS。
- [b30-volume-blueprint-kind-boundary.yml](b30-volume-blueprint-kind-boundary.yml)（**已注册 active/nightly**）：真实页面「规划卷章结构」→保存到大纲→关闭/重开档案→「规划下一卷」→保存到大纲；volumes 2→3、chapters 12→15，volumes.blueprint 每卷存在，Chapter 无「卷蓝图/蓝图」行/不占 seq；seed harness 通过持久层 outline 采纳「章块标题含卷蓝图」→ `{:error, :type_mismatch}` 整体回滚（章/卷 0 行）。driver `driveB30VolumeBlueprintKindBoundary`，证据 `artifacts/slice-verify/b30-volume-blueprint-kind-boundary-tauri/`（12 checks）。

## B29 页面场景

- [b29-existing-character-role-revision.yml](b29-existing-character-role-revision.yml)（**已注册 active/nightly**）：真实 Tauri 页面验证已有角色 narrative_role 修订闭环——seed 沈砚 ENSEMBLE_POV/别名老沈、顾青 PROTAGONIST、同名沈砚 MINOR/别名小沈、阿鸢 SUPPORTING + accepted 正文 → 「指定老沈为主角」→ judgment `revise_character_profile` + character_ref → 候选卡对象与 old→new（ENSEMBLE_POV→PROTAGONIST）→「保存到作品」→ 同 character_id 原子更新（receipt committed_changes/character_ref/old value/base+current fingerprint；角色数/ID/其它角色/正文 hash/记忆不变；顾青 PROTAGONIST 保留）→ 同名「指定沈砚为主角」ask_author 列候选零写入 → 讨论 reply 零候选 → 刷新/重开档案 roster 与「现在谁是主角？」返回「当前作品有 2 位主角（群像）：沈砚、顾青（以角色主档案为准）」→ 放弃候选原值不变、重复采纳幂等、跨作品零写入。driver `driveB29ExistingCharacterRoleRevision`，证据 `artifacts/slice-verify/b29-existing-character-role-revision-tauri/`（23 checks）。**边界**：确定性 provider 产品链；真实模型原话/改述与同名/讨论澄清由 CP4 `strata/iq3_s` 单槽 model_behavior 证据分开报告，不替代本 PASS。

## B70/B73 作者行为场景

- [author-behavior-corpus.yml](author-behavior-corpus.yml)：B70 冻结语料固定回放（active/pr-smoke/browser）。
- [author-behavior-explore.yml](author-behavior-explore.yml)：B70 切作品/发送 seeded 探索（active/nightly/browser）。
- [author-behavior-negative.yml](author-behavior-negative.yml)：B73 真实负控，逐 trap 记录状态构造、刺激到达与独立 oracle 判定（active/nightly/browser）。
- [author-behavior-actions.yml](author-behavior-actions.yml)：B73 候选动作生命周期与 seeded 探索，含重复采纳、多候选、stale、跨作品、离线重开、取消与编辑后采纳（active/nightly/browser）。
- [author-behavior-read-failure.yml](author-behavior-read-failure.yml)：B73 隔离库真实 chapters 读取失败，明确 unknown 且 HO6 实际判定（active/nightly/browser）。
- [author-behavior-real-llm-subset.yml](author-behavior-real-llm-subset.yml)：真实模型 holdout 预注册入口（blocked；未加载模型，不代签语义）。

## Retired（B40 判断纪元验收重锚，2026-10-27）

以下对象经 CP0 裁决正式退役（manifest 与 registry 条目已移除；历史失败证据只读保留在 `artifacts/`）：

| 退役对象 | 退役依据 | 替代证据 |
|---|---|---|
| `e2e-01-downgrade-real-page` | 判断纪元无 multi-step `%MicroPlan{}` 生产者，`action_scope` 降级静态不可达 | `agent-step-regate`（12 门 allow lineage + author-safe why，真实 Tauri）+ `gate_order_closure_test`（blocked 路径单测）；见 `../known-gaps.md` |
| `au07-gate-reason-why` | 同上；持久 replay summary 无 gate-blocking why 文本来源 | 同上 |
| `gap-wt04-non-exploration-frame-badges` | B26 起 `JudgmentProtocol.frame_type` 只产 3 值，`question_answer`/`meta_discussion` 无生产者 | `au01-ordinary-chat-two-turn-roundtrip` + `au01-turnresult-recorder-ui-consistency`（current-HEAD 复跑） |
| `agent-provider-streaming-progress` | `provider_progress_v1` profile/计划目录/预算已退役（B27 CP3c/F10） | `agent-provider-execution-stream-unified`、`agent-provider-execution-error-author-safe` |
| `au10-micro-plan-entry` | F14 legacy MicroPlan 入口语义已退役 | `pr-smoke-core-reply`（新增 pr-smoke 当前链）+ `p1-chapter-plan-minimum` / `judgment-plan-multi-step` 当前判断链计划证据 |
| `au01-garbage-json-recovery` | 判断纪元 provider 契约是「自然语言 content + 可选原生工具调用」，不再要求可解析的 JSON 结构；「乱码 JSON 降级」无当前生产者。协议损坏路径由 `au01-frame-validation-friendly-error`（非法 judgment action → 有界纠正 → S7 友好 fallback）与 `agent-provider-execution-error-author-safe` 覆盖 | `au01-frame-validation-friendly-error`（browser-surface 当前链复跑） |

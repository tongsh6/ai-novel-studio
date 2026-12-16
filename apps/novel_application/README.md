# NovelApplication

创作应用层负责编排作者输入、模型请求、工具执行和可恢复的会话。产品约定见[统一创作决策问答](../../docs/design/07-workbench-ui-contract.md#统一创作决策问答)。

## 逐题问答入口

- [AuthorQuestionTool](lib/novel_application/author_question_tool.ex) 绑定原要求、题干和实际可提交的答复，选稿沿用真实稿件身份。
- [QuestionWait](lib/novel_application/question_wait.ex) 管理等待、跳过和重开时的题目身份。
- [QuestionAnswers](lib/novel_application/question_answers.ex) 保存组内作答进度，答齐后按题目身份组装真实提交及可用的取舍来源。
- [AuthoringAgent](lib/novel_application/authoring_agent.ex) 串联作者回答、工具权限、事务和后续交付。

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `novel_application` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:novel_application, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/novel_application>.


## 测试索引

- [test/README.md](test/README.md)：novel_application 测试入口与共享夹具索引（含 R1 初始快照测试、`RequestIR` 断言约定）。

## 消息闭环索引（ADR-0027）

- [lib/novel_application/turn_interaction_service.ex](lib/novel_application/turn_interaction_service.ex)：ADR-0027 消息接收、receipt、运行结果记录与当前作者输入选择。
- [lib/novel_application/author_content_registration.ex](lib/novel_application/author_content_registration.ex)：作者原文登记的纯应用来源选择、合法性与已有物化规则；持久事务防重仍归 persistence 登记边界。
- [test/novel_application/turn_interaction_service_test.exs](test/novel_application/turn_interaction_service_test.exs)：消息幂等、失败发布边界与来源回归。
- 完整切片：`tasks/slices/Q3D-message-outcome-roundtrip.md`。

## B26 / B27 共享入口

- [authoring_task_policy.ex](lib/novel_application/authoring_task_policy.ex)：单调用共同任务、明确问题来源与持久回复链的实现/验证；契约见 UA-01 §2.2 与 VS-00D §11。
- [judgment_tool_contract.ex](lib/novel_application/judgment_tool_contract.ex)：固定判断工具 schema、合法组合和同源字段校验；立项修订枚举与字段值约束由此统一持有，JudgmentProtocol 负责协议编排与作者目标边界；契约见 UA-01 §2.2 与 VS-00D §11。
- [judgment_decision_tool_contract.ex](lib/novel_application/judgment_decision_tool_contract.ex)：完整判断动作分支、平面工具描述、示例和动作专属纠错；章修订复用既有 modification_scope 与 target_segment_ids，由 JudgmentProtocol 接收并交同源范围校验。工具目录单向组合，通用字段校验仍归 JudgmentToolContract，契约见 VS-00M §5.2.2、§6.2。
- [agent_plan_tool_contract.ex](lib/novel_application/agent_plan_tool_contract.ex)：单调用共同任务、明确问题来源与持久回复链的实现/验证；契约见 UA-01 §2.2 与 VS-00D §11。
- [author_question.ex](lib/novel_application/author_question.ex)：单调用共同任务、明确问题来源与持久回复链的实现/验证；契约见 UA-01 §2.2 与 VS-00D §11。
- [author_question_service.ex](lib/novel_application/author_question_service.ex)：单调用共同任务、明确问题来源与持久回复链的实现/验证；契约见 UA-01 §2.2 与 VS-00D §11。
- [author_question_roundtrip_test.exs](test/novel_application/author_question_roundtrip_test.exs)：单调用共同任务、明确问题来源与持久回复链的实现/验证；契约见 UA-01 §2.2 与 VS-00D §11。
- [judgment_tool_contract_test.exs](test/novel_application/judgment_tool_contract_test.exs)：判断 action 的独立接收矩阵；探索无重复目标、执行保留真实目标，跨分支字段与未知 action 拒绝，错误详情和纠错示例由同一契约派生。

## 按需求证与对象绑定（VS-00M §5.2.2、§6.2）

- [exploration_service.ex](lib/novel_application/exploration_service.ex)：唯一探索目录、读取编排与 Observation 包装；档案材料委托 WorkArchiveService，保留实际来源、版本、范围与省略事实。
- [work_archive_service.ex](lib/novel_application/work_archive_service.ex)：档案应用读边界；面板 DTO 与显式目录/详情有界查询复用既有持久端口，不生成 AgentObservation 或模型事实。
- [character_profile.ex](lib/novel_application/character_profile.ex)：已采纳人物的真实单对象/目录读与 canonical 详情绑定；所需字段、同作品身份与完整持久指纹在候选派发前再次核验，无伪版本或未观察基线替换。
- [chapter_revision_scope.ex](lib/novel_application/chapter_revision_scope.ex)：章修订提议的同源组合校验、当前作者之后的真实章页绑定，以及原候选 scope/effect 与 fresh 基线复核；Judgment 解释原话并提出范围，系统不再解析段号、字面替换或中文授权句式，读页证据不扩大选集。
- [chapter_read_evidence.ex](lib/novel_application/chapter_read_evidence.ex)：R05 唯一章读页证据 owner；当前作者后的目标段绑定与本次可见 fresh 完整基线分别取证，共用页/hash/版本/连续范围算法。真实消费者为 ChapterRevisionScope 与 PendingArtifactWorkflow，验证沿现 B28 和 chapter_revision_request 测试。
- [pending_artifact_workflow.ex](lib/novel_application/pending_artifact_workflow.ex)：消费已验证的判断范围与真实对象观察生成候选；章修订完整供应或复用 fresh accepted 基线，局部选集复核 hash/版本，再次修订沿原 scope 不扩大。最终采纳仍由既有事务再次核验基线。

## B47 canon freshness 决策编排

- [adoption_workflow.ex](lib/novel_application/adoption_workflow.ex)：采纳前从产品生成期 payload 抽取基线（B28 covered/expected_base_versions、B36 covered/base_versions、ADR-0029 source_hash、B29 base_fingerprint+旧值）→ 读持久 canon → `NovelDomain.CanonFreshness` 判定；持久化失败错误码分类；成功 receipt additive `canon_freshness` 前后版本。
- [adoption_boundary.ex](lib/novel_application/adoption_boundary.ex)：gate 顺序加入 contract→canon_freshness（先于 legacy 自报冲突/overwrite/高风险确认）；stale/conflict/missing/unavailable → `fail_with_recovery` 零写入。
- [集成测试](test/novel_application/b47_canon_freshness_adoption_test.exs)：stale/冲突零写入、TOCTOU 事务重 gate、重放幂等、覆盖确认重 gate、legacy 候选不误判；切片 `tasks/slices/B47-canon-freshness-and-conflict-detection.md` §8。

## B81 会话级 canonical 历史：请求派生、恢复与回查（ADR-0035 / VS-00L §16.8）

- [authoring_session_history.ex](lib/novel_application/authoring_session_history.ex)：每轮请求的会话历史组装边界（`fetch/1` 只在外 run 行存在时返回历史；`compose/2` 顺序 = application base 最前 → 会话已提交原序 → 本 run 段尾部；外 run 归属临时标记只属于请求视图）。
  `discussion_sources/2` 复用同一读快照与坐标解析，为摘要执行权准入提供真实持久来源；来源核验在 ProviderRunLog 的现有写事务内执行，未持久/活动/错绑原文不得派发。
- [transcript_compaction_summary.ex](lib/novel_application/transcript_compaction_summary.ex)：R03 单次摘要执行与恢复用例；稳定消息身份决定来源归属，完整冻结材料决定 coverage_key。沿现有 ProviderRun 准入/取消/私有输出恢复链执行；恢复原计划与原响应，不重发模型、不新建任务或第二来源存储。
- [agent_run_maintenance.ex](lib/novel_application/agent_run_maintenance.ex)：安全点维护编排；消费同源执行准入及已接收摘要恢复，取消/方向校验后经 CompactionRecord 原子提交；Task 生命周期仍由 AgentRunServer 持有，不建立第二循环。

- [authoring_transcript.ex](lib/novel_application/authoring_transcript.ex)：canonical transcript 结构 codec 与组装操作（消息/工具调用/观察/校验/候选/checkpoint 合并；`checkpoint_version/0` 为 transcript 结构版本）。
- [authoring_checkpoint.ex](lib/novel_application/authoring_checkpoint.ex)：会话段读写边界——`encode_segment_for_write/2`（JSON 真实形状 + 完整 IR 可回读 + 不可变身份校验）、`restore/2`（会话视图完整 IR 校验，段+历史 compose）、`append_checkpoint/2`（B81 CP3 跨 run 压缩）、`authoring_segment_ref` 引用；损坏/错绑/未知版本 fail-closed，不回退旧内嵌副本。
- [agent_run_history.ex](lib/novel_application/agent_run_history.ex)：work/session/turn 持久 run 身份的唯一解析边界；显式绑定、legacy parent/step、批量 row scope 与 scoped 批量读；显式畸形值 fail closed。
- [authoring_agent.ex](lib/novel_application/authoring_agent.ex)：当前唯一主 Agent；按作品/会话 Registry 键确定活跃所有者，同一 owner mailbox 供应真实状态与有序活动快照，发布实际提交及后续状态变化。旧独立运行事件查询/补拉已退役；交付边界见 [07 §2.6](../../docs/design/07-workbench-ui-contract.md#26-业务事实的交付与消费2026-12-07作者同意方案-c)。
- [work_session_service.ex](lib/novel_application/work_session_service.ex)：当前会话身份定位、权威讨论与采纳投影读取；实时活动不替代已提交记录。- [trace_replay_service.ex](lib/novel_application/trace_replay_service.ex)：现役 Trace/Replay 读口及整理记录作者安全摘要，保留原始证据身份，不以摘要替代原文。
- [session_message_read.ex](lib/novel_application/session_message_read.ex)：R03/B94 会话原始历史探索适配器；`session_message_search` 通过字面词或目录返回有界预览和真实 `read_request`，不授予原文 refs；`session_message_read` 按可信 work/session 与 run_id/run_sequence/offset 读取原文或公开结构化历史记录，保留来源、版本及全文指纹，历史只读不恢复旧权限。真实发现、读取与后继实际消费证据见 [B94](../../tasks/slices/B94-bounded-authoring-context.md)。
- [agent_run_server.ex](lib/novel_application/agent_run_server.ex)：状态机、受理、步骤与提交后发布；结果/问题/状态/整理统一使用现役运行及持久边界。
- [agent_run_persistence.ex](lib/novel_application/agent_run_persistence.ex)：AgentRun snapshot 的唯一投影/写入请求边界；run/step/author-safe event、私有 checkpoint 编码调用与 durable task header/progress/step 投影，定义 delivery/status/compaction/question 四种事件语义；checkpoint_version 的唯一所属点。
- [agent_run_startup.ex](lib/novel_application/agent_run_startup.ex)：B71 启动事实的单一生产点（VS-00L §16.14）；初始 run、`run_started` 事件、事件游标与空 stage_state 只构造一次，受理事务与执行 owner 共用同一份数据单元，普通启动/作者动作受理/已提交确认子 run 不再各自生成启动事件。
- [agent_run_service.ex](lib/novel_application/agent_run_service.ex)：离线恢复复用同一私有选择/校验，不自动执行 Provider；durable task 初始 header 引用同一 checkpoint_version。内部 `compact_transcript/1` 仅表达整理意图，经同一请求准备、复量、提交边界执行，不派发业务生成；当前无作者手动整理 Channel。
- [auto_maintenance_config.ex](lib/novel_application/auto_maintenance_config.ex)：请求前自动维护运维开关（`NOVEL_AUTO_MAINTENANCE_ENABLED`，生产默认开、test 默认关）；只解析布尔，不识别验收场景。关闭自动维护不取消物理容量硬界。
- [context_pressure.ex](lib/novel_application/context_pressure.ex)：B94 容量与维护策略唯一派生边界（VS-00L §20.2），消费当前准备请求的真实容量及计量事实，区分硬界、维护窗口、触发线和低目标；`NOVEL_CONTEXT_WINDOW_OVERRIDES` 仅覆盖应用维护窗口，旧 usage 不触发、不把未知冒充容量证明。
- [transcript_compaction.ex](lib/novel_application/transcript_compaction.ex)：确定性覆盖规划边界；保留当前工作回合、最近 K 项和合法来源保护，不调模型、不改写 transcript。
- [agent_run_maintenance.ex](lib/novel_application/agent_run_maintenance.ex)：B94 统一请求前维护编排，`ProviderActivityProjector` 在运行时绑定共享执行依赖，实际 Gateway/adapter 准备/复量后由当前 Server owner 原子提交。先恢复可核原响应或按压力确定性整理，必要时使用有界摘要；严格净收益、低目标、硬界、预算及取消/转向决定续行与停止；不额外启动业务 step，不恢复旧 usage 安全点。提交失败保留原文与原响应，未知执行不得重发。
- [prepared_maintenance_test.exs](test/novel_application/prepared_maintenance_test.exs)、[context_pressure_test.exs](test/novel_application/context_pressure_test.exs)：实际准备/发送体、压力、硬界与未知、跨 run、原文与当前回合保护、事务失败、连续维护、原响应恢复及取消的现役直接回归。
- [compaction_record.ex](lib/novel_application/compaction_record.ex)：压缩整理记录边界：构造 `checkpoint_created` 作者安全事件、与 checkpoint 同一边界先提交后发布、投影作者回执；事件与 checkpoint 同一提交；事件构造或持久化失败均不发布、不推进内存。
- [prepared_maintenance_test.exs](test/novel_application/prepared_maintenance_test.exs)、[authoring_checkpoint_test.exs](test/novel_application/authoring_checkpoint_test.exs)：真实整理记录、原子提交失败、原文及身份保护。独立跨进程恢复和真实桌面证据见 [B94](../../tasks/slices/B94-bounded-authoring-context.md)。
- [transcript_compaction_test.exs](test/novel_application/transcript_compaction_test.exs)：完整交换选择、未完成/重复结果/已覆盖排除、证据一致、作者可见回执无内部标识、空会话幂等、维护派生保留 K 项与当前工作回合。
- [agent_run_persistence_test.exs](test/novel_application/agent_run_persistence_test.exs)：delivery/status/compaction/question 四种 snapshot 请求语义与 durable task header 投影回归。
- [agent_run_runtime_test.exs](test/novel_application/agent_run_runtime_test.exs)：bounded 终局/失败留存、压缩回滚、v3 错 ref 不回退、v2 缺身份 partial 回归。
- [agent_run_history_binding_test.exs](test/novel_application/agent_run_history_binding_test.exs)：11 项 source/修订 child/旧数据/重载同源定位回归。
- [history_read_boundary_test.exs](test/novel_application/history_read_boundary_test.exs)：7 项真实持久负例（缺版本、task 身份、legacy scope、畸形显式绑定、批量 row 来源）。
- [agent_event_subscription_test.exs](test/novel_application/agent_event_subscription_test.exs)：验证作品/会话订阅隔离、work-wide 观察与订阅进程退出清理。
- [agent_run_subscription_lifecycle_test.exs](test/novel_application/agent_run_subscription_lifecycle_test.exs)：验证观察者退出不影响实际执行任务和已提交结果；不依赖已退役的事件回调接口。
- [agent_run_event_query_test.exs](test/novel_application/agent_run_event_query_test.exs)：7 项只读边界回归（since/author-only、dead run、跨 work/session 拒绝、nil session 语义、缺失/空 run_id 拒绝）；scope/since 由 Web 归一，应用内信任。
- [authoring_checkpoint_test.exs](test/novel_application/authoring_checkpoint_test.exs)：会话段读写/恢复/身份/版本/引用边界与不可回读拒绝；[authoring_session_history_test.exs](test/novel_application/authoring_session_history_test.exs)、[b81_cp2_session_derivation_test.exs](test/novel_application/b81_cp2_session_derivation_test.exs)、[b81_cp3_session_compaction_test.exs](test/novel_application/b81_cp3_session_compaction_test.exs)、[b81_cp4_session_replay_test.exs](test/novel_application/b81_cp4_session_replay_test.exs)：会话历史组装、请求派生、跨 run 压缩、会话回查与三类投影等价。
- [agent_run_result_commit_test.exs](test/novel_application/agent_run_result_commit_test.exs)：结果提交/发布时序、失败与取消事实保留、原文去重及替换回滚回归。
- [共享测试生命周期支持](test/support/README.md)：application 与 web 共用的 AgentRun 测试收尾，Sandbox owner 由各测试模块自行管理。
- [authoring_execution_refs_test.exs](test/novel_application/authoring_execution_refs_test.exs)：assistant 执行引用经 checkpoint/真实写入边界的 JSON 恢复；旧 v1 不回填、非法引用拒绝、三投影字节等价（VS-00L §16.9）。

## B71 判断失败私有历史（VS-00L §16.7–16.8）

- [judgment_protocol.ex](lib/novel_application/judgment_protocol.ex)：成功/终局拒绝/传输错误统一返回真实私有会话 `{:error, reason, state}`；终局拒绝先用既有 `correction_transcript/2` 闭合末次原生调用，调用数只记本次实际 delta；纯前置/0 调用错误仍保持裸 error。R1 起生产请求入口为 `request_for_production/2`（canonical IR + `RequestIR.prepare_request/2`），首次构造一次生成实际 scope（VS-00L §19.2），能力门归 Gateway 实际 route。
- [dialogue_planning_service.ex](lib/novel_application/dialogue_planning_service.ex)、[authoring_session.ex](lib/novel_application/agent_run_flows/authoring_session.ex)：判断/续行的生产消费者在协议失败、后置业务校验/派发/续行后处理失败时继承最新私有会话；inner 已带更新会话时不被较旧判断会话覆盖。
- [authoring_session.ex](lib/novel_application/agent_run_flows/authoring_session.ex)：`failure_state/1` 与 `inherit_failure/2` 复用既有 `transcript_state`/tuple3 carrier，不新增序列化副本；inner 的 flat/nested 私有会话先归并为唯一 flat canonical，显式 nil 不覆盖有效别名，两个非 nil 别名不一致时以固定安全 reason 拒绝，私有事实不进 reason/公开 TurnResult。
- [judgment_protocol_test.exs](test/novel_application/judgment_protocol_test.exs)：两次非法 pending ref 的终局拒绝保留 2 次实际调用、2 assistant+2 failed validation、原始参数/id 与 pcall/prun，且无第三次调用；混合校验/传输错误、全传输错误、0 调用前置错误与续行历史前缀回归。
- [authoring_session_test.exs](test/novel_application/authoring_session_test.exs)：失败 carrier 只带真实调用数/transcript，inner 更新会话优先、缺会话时继承；nested/flat 归并、显式 nil、其他 nested 字段保留与不一致载体拒绝回归。
- [authoring_session_provider_call_count_test.exs](test/novel_application/authoring_session_provider_call_count_test.exs)：仅按真实 `execution_counts.provider_calls` 归集消耗；覆盖 0/1/2 次、JSON 往返及缺失/非法形状，不以预算或工具名称推算调用数。

## B71 质量发现修订 fixture（VS-00E CP3 / VS-00L §16.7）

- [agent_run_prose_revision_flow_test.exs](test/novel_application/agent_run_prose_revision_flow_test.exs)：真实已受理质量动作进入 `judgment_loop_v1`，沿 `revise_pending_artifact` 与独立质量复核交付；原文精确范围外字节不变，原稿/修订各自 tentative。重试回执、真实预算不足与交付事务失败保留实际原生历史和费用。

## B71 作者动作原子受理（VS-00L §16.10）

- [author_action_admission.ex](lib/novel_application/author_action_admission.ex)：质量发现修订的作者动作受理边界；`prepare/2` 生成不可变 receipt 身份与完整动作语义摘要，`admit/2` 在拥有 run 的 `AgentRunServer.init/1` 内同一事务核验持久 source、插入 receipt、提交初始 run 与 `run_started`，成功后调用方才发布并继续。
- [agent_run_server.ex](lib/novel_application/agent_run_server.ex)：`author_action_admission` 显式 spec 入口；成功后才发布已提交事件，duplicate/conflict/DB 失败不留下候选 run，也不发启动事件。
- [agent_run_service.ex](lib/novel_application/agent_run_service.ex)：`start_author_action/3`；duplicate 映射回原 receipt/run 并附订阅，不把重复当启动失败更新原 run。`receipt_run_facts/3` 为用户消息 receipt 与作者动作 receipt 共用同一执行事实读取边界：live 状态优先；Registry 明确无进程且持久 bounded run 非终态时复用既有 runtime-lost 收口；超时/未知结果不宣布已死；缺失/错 scope 明确失败。
- [action_idempotency_service.ex](lib/novel_application/action_idempotency_service.ex)：当前版本 receipt 按完整动作语义、真实运行或已提交业务效果投影执行事实（含已提交 `turn_results`）。缺失/不支持的受理版本、缺失/错绑事实明确失败；历史原件可查但不得授权重放或重新执行。receipt 私有摘要不进入作者 payload。不维护 Channel 内存幂等账本或事后补写回执。
- [action_idempotency_ledger.ex](lib/novel_application/action_idempotency_ledger.ex)：仅提供持久动作身份、version 2 完整动作语义摘要（payload/target/behavior/candidate，排除每次重传的 `input_id`）及当前受理版本校验。
- [author_action_commit.ex](lib/novel_application/author_action_commit.ex)：确定性采纳、编辑采纳、放弃、方向选择及采纳确认唯一持久事务入口；新业务效果必须拥有真实持久化能力，提交后才发布结果。无库模拟动作不再由产品 Channel 执行。
- [workspace_channel_author_action_admission_test.exs](../novel_web/test/novel_web/channels/workspace_channel_author_action_admission_test.exs)：两个真实 `subscribe_and_join`/`push` Channel 进程并发同键、异语义冲突、receipt/run SQL 拒写（DB 无 run/event + topic 无 `run_started`）、终局/失败/运行丢失/迟到回执、来源与子结果分离、错 scope/过期/错 target、源权限不继承的真实 DB 回归。

## B71 Provider 执行事实有序提交（VS-00L §16.12）

- [provider_activity_projector.ex](lib/novel_application/provider_activity_projector.ex)：取消每事件后台 Task 与 test/prod 双路径；同一事件先由 `ProviderRunLog` 的单事务（SQLite 写意图先声明）提交 run/event/output，成功后才发布对应 stage 进展；持久失败只记安全诊断、不重发 Provider；保留取消 token、author narrative 与运行时禁用事实存储开关语义。
- [provider_activity_projector_test.exs](test/novel_application/provider_activity_projector_test.exs)：发布时 DB 已存在对应 run/event/output、冲突失败不发布且保留真实模型结果、author narrative 落库后发布、禁用开关回归。
- [TestAgenticLoopFixtures](test/support/agentic_loop_fixtures.exs) 提供每次实际 Provider 调用唯一身份；[TestProviderFactFixtures](test/support/provider_fact_fixtures.exs) 统一 `assert_provider_fact_pairs/1` 持久配对断言；[agent_run_judgment_plan_flow_test.exs](test/novel_application/agent_run_judgment_plan_flow_test.exs)、[agent_run_prose_drafting_flow_test.exs](test/novel_application/agent_run_prose_drafting_flow_test.exs) 不再复用固定 writer/continuation 身份，[dialogue_planning_service_test.exs](test/novel_application/dialogue_planning_service_test.exs) 明确持有 Sandbox 连接，事实写入不再以 OwnershipError 日志噪音代替真实持久验证。

## 问题登记与等待

- [QuestionInput](lib/novel_application/question_input.ex) 定义单题立即等待和分组登记的参数，只列出实际回执或已读档案支持的候选引用。
- [AuthorQuestionTool](lib/novel_application/author_question_tool.ex) 核实当前委托、候选原件和可选动作，创建真实问题。
- [QuestionWait](lib/novel_application/question_wait.ex) 按模型已收到的登记回执和仍未答的题目限定等待范围。答后意图同时用于单稿确认。
- [QuestionAnswers](lib/novel_application/question_answers.ex) 保留逐题暂存和期间主输入的实际顺序，收齐后交回原会话处理。

## B93 正文候选与实际材料

- [ProseInput](lib/novel_application/prose_input.ex) 根据本次模型请求实际提供的材料收窄正文工具的操作、位置和参数，执行时按同一声明核验。
- [ProseTool](lib/novel_application/prose_tool.ex) 组合创建和修订用例，核实当前位置、版本和材料资格。AgentTools 统一交付。
- [ProseCreationTool](lib/novel_application/prose_creation_tool.ex)：显式首稿目标及同候选结构或已交付共同预留的真实来源绑定。
- [CreativeMaterialBasis](lib/novel_application/creative_material_basis.ex)：实际请求中明确采用的文学材料及设定修订来源绑定。
- [CreativeMaterialBasisTest](test/novel_application/creative_material_basis_test.exs)：实际供应、材料版本、修订区间覆盖及现役候选资格的直接产品测试。

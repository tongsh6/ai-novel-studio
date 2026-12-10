# NovelPersistence

## R05 当前阅读审计

- [workspace_context.ex](lib/novel_persistence/workspace_context.ex)：在现有同次目录读取中保留 ReadingProjectionRepo 的真实 audit，由 DialogueContext 传递；不重建另一套计字或 accepted 选择规则。
- [workspace_context_reading_audit_test.exs](test/novel_persistence/workspace_context_reading_audit_test.exs)：独立真实 DB 的结构章、当前 accepted 草稿、旧版/候选/跨作品排除与真实空作品零审计。

**TODO: Add description**

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `novel_persistence` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:novel_persistence, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/novel_persistence>.


## 消息闭环索引（ADR-0027）

- [lib/novel_persistence/interaction_lifecycle.ex](lib/novel_persistence/interaction_lifecycle.ex)：复用 Interaction 的接收/结果幂等持久化及同会话状态投影。
- [test/novel_persistence/interaction_lifecycle_test.exs](test/novel_persistence/interaction_lifecycle_test.exs)：原文不可变、采纳状态与作用域回归。
- 完整切片：`tasks/slices/Q3D-message-outcome-roundtrip.md`。

## B26 / B27 共享入口

- [author_question_repo.ex](lib/novel_persistence/author_question_repo.ex)：单调用共同任务、明确问题来源与持久回复链的实现/验证；契约见 UA-01 §2.2 与 VS-00D §11。

- [author_content_registration.ex](lib/novel_persistence/author_content_registration.ex)：B26 结果提交事务内重验原文来源，重复登记返回已有对象事实。

## B44 持久化 adoption 转换边界

- [status_transition.ex](lib/novel_persistence/status_transition.ex)：持久化 changeset 的状态转换守卫，矩阵策略由调用方注入（adoption 走 `NovelDomain.AdoptionStatus`；维护类走 `NovelDomain.MaintenanceArtifactStatus`），非法转换 error、同态 no-op 合法。
- [chapter_summary_repo.ex](lib/novel_persistence/chapter_summary_repo.ex)：章摘要全部写路径经 ADR-0019 矩阵守卫；`supersede_prior_accepted/2` 逐行 changeset + 事务更新，无 `update_all` 绕过。
- [reconciliation_report_repo.ex](lib/novel_persistence/reconciliation_report_repo.ex)：审读报告维护类替换（新报告 SUPERSEDE 旧 TENTATIVE）逐行 changeset + 事务；`update_all` 已移除，stale 报告不可再裁决翻成 ACCEPTED。
- 完整切片：`tasks/slices/B44-persistence-transition-boundary.md`。

## B47 canon freshness 只读快照

- [adoption_repository.ex](lib/novel_persistence/adoption_repository.ex)：B47 只读 `canon_snapshot/2`——章正文版本/format digest 复用 `accepted_chapter_scopes/2`，角色 fingerprint 复用 `character_profile_context/2`（与采纳事务重校验同源）；不建表、不写模型，错误面 `target_missing|target_ambiguous|cross_work_scope|unsupported_canon_object`。
- [读取测试](test/novel_persistence/b47_canon_freshness_read_test.exs)：章/角色快照、缺失/歧义/跨作品错误面；实现切片 `tasks/slices/B47-canon-freshness-and-conflict-detection.md` §7。

## B81 会话级 canonical 创作历史（ADR-0035 / VS-00L §16.8）

- [authoring_session_integrity.ex](lib/novel_persistence/authoring_session_integrity.ex)：读写共享的纯身份/格式规则与快照完整性校验，绑定真实 run、段头、消息序号/首尾和角色；不执行查询、不产生第二历史源。由 `AuthoringSessionLog` 的段读写和 `AgentRunLog` 的 durable checkpoint header 写入校验共同消费，事务与回滚仍留在各自存储入口。

- [authoring_session_log.ex](lib/novel_persistence/authoring_session_log.ex)：唯一会话 canonical 存储边界——消息流 + run 执行段头；事务内读快照、追加（`run_sequence`/会话 `sequence` 接续）、前缀不可变校验、坏段/未知版本 fail-closed；`segment_format_version/0`、`task_checkpoint_version/0`、`header_data_keys/0` 为存储格式契约的单一来源。
- [schemas/authoring_session_message.ex](lib/novel_persistence/schemas/authoring_session_message.ex)：会话消息行（append-only；`session_id`+`sequence` 与 `run_id`+`run_sequence` 双唯一）。
- [schemas/authoring_run_segment.ex](lib/novel_persistence/schemas/authoring_run_segment.ex)：run 执行段头（身份五元组、格式版本、header data 键契约、消息数/首尾序号）。
- [migration 20261108000001](priv/repo/migrations/20261108000001_create_authoring_session_canonical.exs)：新建会话级 canonical 两表；旧 `agent_runs.authoring_transcript` 列按未发布原则退役（不迁移旧数据、零残留）。
- [agent_run_record.ex](lib/novel_persistence/schemas/agent_run_record.ex)：run 行只保留执行身份/状态，不再持有 canonical 历史列。
- [agent_run_log.ex](lib/novel_persistence/agent_run_log.ex)：`commit_snapshot/2` 同一事务提交 run/step/event/durable checkpoint/会话 canonical 段；写锁内按实际提交历史再校验，任一失败整笔回滚。
- [agent_run_authoring_transcript_test.exs](test/novel_persistence/agent_run_authoring_transcript_test.exs)：会话级前缀/身份/事务原子/段引用 fail-closed 回归；[authoring_session_log_test.exs](test/novel_persistence/authoring_session_log_test.exs)：跨 run 顺序、并发、幂等、未知版本、前缀冲突。

## B71 作者动作原子受理存储（VS-00L §16.10）

- [author_action_receipt_repo.ex](lib/novel_persistence/author_action_receipt_repo.ex)：新增 `insert_strict/2`；唯一冲突明确返回 `:duplicate`，不把异 payload 吞为成功，既有 `record/2` 兼容语义保留给非修订动作。
- [schemas/author_action_receipt.ex](lib/novel_persistence/schemas/author_action_receipt.ex)：允许受理方显式提供 receipt id，把不可变 receipt 身份与结果中的 run 绑定写入同一行。
- [work_session_repo.ex](lib/novel_persistence/work_session_repo.ex)：`assistant_entries_by_run/3` 按 work+session+已提交 `agent_run_id` 读取 run 的 child Interaction，不按 parent 猜最新 run。
- [author_action_receipt_repo_test.exs](test/novel_persistence/author_action_receipt_repo_test.exs)：既有 receipt 记录/回放语义回归。

## B71 Provider 执行事实有序提交（VS-00L §16.12）

- [migration 20261117000001](priv/repo/migrations/20261117000001_add_provider_operation_checkpoint.exs)：既有 ProviderRun 增加私有 `operation_checkpoint`，准入冻结计划、终态同事务保存收到的摘要原文；canonical 提交同事务清除。不新建执行状态或来源表，不进入安全活动投影，不回填未知历史原文。

- [provider_run_log.ex](lib/novel_persistence/provider_run_log.ex)：run/event/output 的唯一持久提交边界；进入 read-compare-write 事务即声明 SQLite 写意图（`mode: :immediate`），复用既有 `busy_timeout`，不靠 sleep/次数重试；同一事务提交整批事实，冲突/写入失败回滚，重复事实幂等，晚到早期事件按真实 identity/sequence 留存且不回滚终态或清空输出；错误与正常载荷在比较/写入前统一为作者安全 JSON 形态，失败返回安全 error。
- [provider_fact_merge.ex](lib/novel_persistence/provider_fact_merge.ex)：纯归并判据——同调用身份/归属不可换绑、生命周期只前进、终态不互换、event/output 内容冲突拒绝；无 I/O，由 `ProviderRunLog` 真实消费。

- [provider_fact_projection.ex](lib/novel_persistence/provider_fact_projection.ex)：Provider 执行契约与持久行的纯表示策略，统一作者安全 JSON、真实输出字节摘要及用量/活动读投影；不查询、不提交、不归并，不授予执行资格，由 `ProviderRunLog` 唯一消费。
- [provider_fact_projection_test.exs](test/novel_persistence/provider_fact_projection_test.exs)：递归隐私字段移除、atom/string JSON 等价和真实文本 digest 边界，避免把工具参数当模型正文。
- [provider_operation_admission_test.exs](test/novel_persistence/provider_operation_admission_test.exs)：真实 immediate 事务中的一次来源执行资格、并发/重分组、未知结果保留、写失败回滚及后续事实不能删除或改绑归属。
- [provider_run_log_test.exs](test/novel_persistence/provider_run_log_test.exs)：乱序终态保护、完全重复幂等、同序/同 id 冲突、run/call/work/session 换绑、失败/取消终态、正常取消推进、整批回滚，以及 atom/string 等价实际 JSON 重放、真冲突回滚、隐私字段不落库和真实 Ecto 连接回调写意图回归。

## B93 作品正文与结构写入

- [AdoptionRepository](lib/novel_persistence/adoption_repository.ex)：作者裁决与候选、操作回执的唯一事务 owner。
- [ProseRepository](lib/novel_persistence/prose_repository.ex)：在该事务内组合实际正文计划、结构、稿件版本与派生效果，不另开写事务。
- [WorkStructureRepo](lib/novel_persistence/work_structure_repo.ex)、[OutlineRepository](lib/novel_persistence/outline_repository.ex)：统一结构持久化与设计采纳。
- [ReadingProjectionRepo](lib/novel_persistence/reading_projection_repo.ex)：实际目录、正文及局部事实投影。

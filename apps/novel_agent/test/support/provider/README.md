# test/support/provider

仅 test-support 的确定性 provider 与请求材料解析；生产 runtime 不注册。

- [slice_verify_chapter_structure.ex](slice_verify_chapter_structure.ex)：B30 章节结构维护的确定性场景选择/映射，只读真实可见目录，复用 `NovelTest.TestProviderPrompt.archive_directory_entries/2`；真实替身响应分派仍由 SliceVerify 负责。

- [stub.ex](stub.ex)：`NovelAgent.Provider.Stub` 离线 fixture provider（由 `lib` 移入）。只读 canonical `role/provenance/blocks`；`capabilities/1` 只模拟测试链路需要的六项传输形态，`projection_target/1` 为 `chat_completions`，用于通过 Gateway 按实际 route 派生的能力门，不代表真实传输/实模证据。测试环境由 `config/test.exs` 的 `:extra_providers` 显式注册。
- [stub_chapter_summary.ex](stub_chapter_summary.ex)：stub 与 SliceVerify 共用的章摘要确定性四栏 fixture。
- [slice_verify.ex](slice_verify.ex)：Tauri/Channel slice 验证用的确定性 provider。请求日志只记录实际收到的请求：落盘前只裁剪 `message.provider_state/provider_session`，不修改原请求、不把重建文本写成实际请求。保留同次 Gateway 执行引用；自然对话 pending 修订只从“当前操作材料视图”读取当前 scope 目录与当前作者原话，consumer 与 helper 共用同一视图，不再把扁平历史交给 pending 目标选择。作者资料/候选处置由 `material_intent/1` 唯一分流（登记原文、修订/放弃候选、状态查询），优先于泛化“进度怎么样”章节匹配；状态回复只消费当前 Scope 的真实候选身份、标题、状态、修订关系与计数/覆盖，不重复正文。作品人物/章节判断通过实际 archive_read 观察；专业 planner 仍使用其独立选材后的章节事实。
- [slice_verify_pending_revision.ex](slice_verify_pending_revision.ex)：`NovelAgent.Test.Provider.SliceVerifyPendingRevision` 持有普通待采纳候选修订 fixture 的当前 Scope 任务识别与全文改名产物；`matches?/1`、`items/2` 由 SliceVerify 同序分派消费，原请求指纹、正文其余字节与输出结构保持。
- [slice_verify_quality_revision.ex](slice_verify_quality_revision.ex)：质量发现局部修订的当前 Scope 识别与确定性故障刺激，既有一次拒收及 B91 安全重发后两次不同拒收场景共用；根据同一 operation 的实际校验回执与物理 attempt 身份选择刺激，不参与生产运行或资源授权。
- [pending_dialogue_input.ex](pending_dialogue_input.ex)：判断候选材料的唯一规范化入口。只读最新原生 Scope 的 `context.interaction_state` 元数据与同 Scope 的 `operation.pending_artifact_targets` 许可；旧 Scope、自然语言段落、作者引用的 JSON 不升级为应用事实，不跨 Scope 补 `revision_of`，不读 DB。`candidate_state` 区分 `:parsed` / `:explicit_empty` / `:missing` / `:bad_format`；`material_state/1` 汇总实际 pending/resolved 身份、状态、标题、修订关系和独立计数/覆盖，缺材料保持未知，不以历史或章节统计补值。
- [wire_tool_facts.ex](wire_tool_facts.ex)：离线替身直接委托 canonical `NovelCommon.RequestIR.Tools` 查询 API，不解析旧 wire 格式。
- 这些模块只作为真实产品测试/验收的依赖替身，不另设自测。替身入口与 Gateway 一样仅接收 canonical RequestIR；测试直接消费确定性 Result 时复用 `SliceVerify.fixture_result/5`，不维护旧 complete/4、text/v1 日志或旧观察协议。当前内部文字材料视图仅服务既有场景刺激，不构成另一种请求协议。真实请求结构、作者原文、权限与候选行为由现有产品测试和真实场景直接验证。


`NovelTest.TestProviderPrompt`（离线替身请求材料读取）与 `NovelTest.TestRequestIR`
（canonical IR 测试夹具）已迁 `apps/novel_test/lib/novel_test/`：`visible_observations/1` 复用实际 Compaction 可见投影与原 Observation 叶，替身不从累计 refs 或文字反推已读；它们只依赖
`novel_common` 纯契约，跨 app 共享后由 `novel_test` app 承载；本目录只保留依赖
agent 运行时实现的确定性 provider 与材料解析。

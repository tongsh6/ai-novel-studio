# B71 · 后续承接、真实观察和残余核查

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### 2026-11-11 B81 交付后的完成度复核

复核以 `c168734f` 为基线。ADR-0033 与 ADR-0035 共用现有会话历史和 Request IR。Application 从会话派生当前请求，Gateway 按实际 route 派生能力事实，三类 adapter 分别消费纯投影，Orchestrator 持有执行权。作者处置和压缩分别沿既有 pending 与会话维护入口验证。按仓库引用核对，离线脚本只有自己的测试、索引和历史记录引用，与正式 runner 重复读取请求并另判 G1–G6。退役该入口及锁定其旧行为的测试，保留历史 artifacts 和正式场景判据。没有新增生产实体、协议版本、证据存储或兼容路径。

| 要求 | 本轮复核所得 | 剩余证据 |
|---|---|---|
| G1 首轮 | `b71-first-consumer-live-cp4b2-iq3s-01` 的原生报文与正式机制判据支持系统规则、独立 Base 与作者原话。 | Responses/Anthropic 另按各自 wire 核对。 |
| G2 观察后 | B81 `b81-interleave-tail-01`（该批主判据 mechanism=fail 8/11，C7/C8 缺证，**仅提供报文事实**；独立 G2 由 B82 `b82-g2-writer-refs-06` 页面+逐调用证据签署）的 `pcall_mwbj0872_2b → pcall_mwbj0cup_2m` 是同一 AgentRun 内相邻的 Provider starts。后一请求首次携带 `call_b17dfc3e3c1a4c46b913ed4e` 的成功观察。assistant 调用、外层 tool ID 与内层 call ID 一致，原生 payload 与同 run 的 canonical 第 26 条完全等值，携带章节引用、采纳稿 revision 2 和正文范围 1–6000。 | 该批以压缩交错续行为主。B82 仍需把观察与消费该材料的具体调用绑定，核对该次模型使用声明与 Base/Observation 边界。 |
| G3 校验失败后 | B81 `b81-interleaved-resume-07` 的 `pcall_mwb3a3k3_30 → pcall_mwb3a8r5_3a` 携带 `judgment_semantic_conflict`。B81 `b81-c5-c6-resume-02` 的 `pcall_mwb09bjp_dm → pcall_mwb09y9f_dz` 携带 `evaluator_invalid_json`。两个失败均首次以原生 tool 结果进入同一 run 的下一请求，与 canonical 同 call ID 的块等值，前后作者消息字节一致。 | B82 仍需以失败、有限修正、权限门和作者出口作为完整验收，并记录预算耗尽时的结果。 |
| G4 候选后 | iq3_s 批次支持候选实际出现、未采纳零写和追加历史。pending 专项覆盖候选与后续请求的关联。 | 正式复核继续核对同一候选的 pending refs、I1 和工具授权，候选工具名本身不能证明这些后果。 |
| G5 作者边界后 | `cp4b-pending-08-structure-clean` 的确定性 Tauri 判据 77/77，覆盖真实页面动作、采纳与放弃的回执、后续请求、恢复和零越权。 | B82 承接 ADR-0035 后的当前页面/实模取证，核对处置对象、新授权及旧调用是否越过边界。 |
| G6 压缩后 | `b81-c7-c8-03` 原生实模批次 C1–C11 通过。交错续行专项的 C5/C6 也通过，覆盖 checkpoint 与首个后续报文、原作者字节及未覆盖交换。 | 原批次发现的作者可见内部标识问题由 [B86](../B86-structured-model-materials-internal-ref-isolation.md) 承接，完整 B71 仍按 CP5 总审。 |
| R2 流式与三类 wire | 已有三 wire 的确定性机制与 Tauri 流式预览 7/7。Strata 真实请求提供流式 usage、TTFT 与缓存事实。 | 真实 writer 流式预览须从同一发送回合绑定 chunk、生成中 AX 和最终结果。Responses 与 Anthropic 的真实 body、流式终止和 usage 由 B82 另证。 |

证据对账复用 `authoring_request_facts.mjs`、`scenario_evidence.mjs` 与 B81 已有的 Provider start / canonical 数据源。三条对账在 `artifacts/b71-audit/2026-11-11-g2-g3-wire-canonical.jsonl`。历史 Strata `response.body` 保存 `event_stream`，因此旧 verifier 的 L5/L6 为缺证。此处验证了实际请求内的观察和校验回流，供应商原始 SSE 响应仍须按正式批次另证。L7 的调用级复验见下。

退役判据的反例可由历史实现复现。仅回放 `ask_author` 的通过校验就得到 G2 绿灯。失败的 observation 得到 G3 绿灯。作者原话包含 `resolved_adoptions` 与 `checkpoint` 就得到 G5/G6 绿灯。正式验收沿已有 native runner、请求事实解析、专用 revision/pending/压缩判据及 SQLite 读取路径继续推进。

### L7 自报与实际请求绑定（2026-11-11）

B71 实模验收与 B70 的 HO5 共用既有 L7。它按 canonical assistant 的 `provider_call_ref` 和 `provider_run_ref` 定位唯一请求，从这条请求的应用材料和成功观察核对该次模型自报。段头、决策 trace 与探索事件可供回查，缺少对应请求时判缺证。原生 tool 观察的结果必须绑定同一报文中在先且唯一的调用。生产协议、持久化和 UI 无新增实体。

只读复核 B81 两个已有 Tauri/Strata 批次。原报文均通过；从自报所在请求移除引用、保留其他调用中的同一引用时均失败；移除该请求记录时均报缺证；把引用只放回压缩省略说明或 scope 引用的作者原文时仍失败。前后证据分别在 `artifacts/b71-audit/2026-11-11-l7-before.jsonl` 与 `artifacts/b71-audit/2026-11-11-l7-after.jsonl`。这是历史调用的 L7 复核，独立 B82 G2 仍需把首次分页观察与消费同一材料的模型自报连成同一条链。

### R2 预览来源绑定（2026-11-11）

旧 verifier 会拼接 transport 的所有正文增量。将 `stream-preview-06` 隔离副本的 30 个增量帧改属外来 run 与 evaluator 后，它仍给出 7/7。现复用已有发送帧与 ACK，以 owning topic 和终局 run 限定 writer 正文增量，按 Provider run/call 分组，以组内事件序号重建正文前缀，再与 AX 采样核对。

原始确定性 Tauri 档案用新判据复核通过 9/9。外来 run、非 writer 与把同一正文拆进多次 Provider 调用的三个隔离反例均失败。对账见 `artifacts/b71-audit/2026-11-11-r2-preview-replay.jsonl`。真实模型仍需在同一作者操作中采集生成中 AX、writer SSE 对应的事件与终局。

### R2 流式工具响应进入逐调用日志（2026-11-11）

VS-00L §16.9 要求同次请求与响应可按已有 Provider run/call 引用对账。三类 wire 共用的 `SSEStream.Result` 已从 decoder 得到工具结果，成功日志此前只写 `event_stream`。现在同一条 `LLMLog` 记录的 `response.body` 以 `source: "sse_decoder"` 标识解码来源，直接保存同次交付的 `Result.tool_calls`，包括 decoder 保留的 `raw_arguments`。日志用途是核对工具身份与参数，正文、私有状态和原始流帧不进入该字段。

Chat Completions 和 Anthropic 的确定性 adapter 测试逐项核对日志与实际交付。独立临时探针以确定性 SSE 经真实 adapter、既有 JSONL 写入和 Node live 读取器，验证两条执行引用、状态、usage 和含空白的参数字节，结果见 `artifacts/b71-audit/2026-11-11-sse-jsonl-proof.json`。既有 `event_stream` 档案保持历史状态。正式判据仍须按执行引用把原生工具 ID 与 canonical ID 对账，并另行核对原始 SSE 帧与终止顺序。

同日验收读侧复用 `joinNativeCallEvidence`。已识别的 Chat wire 请求、数字 2xx 状态和 `source=sse_decoder` 工具结果进入同一套 Provider run/call 归属核验。原生 ID 缺省或重用时，按对应响应内位置及 canonical 的原生 ID 来源对账。SSE 的测量项明确为工具对账，确定性替身仍逐字核对正文。历史占位、错误来源及参数字节篡改均拒绝。确定性 SSE 经真实 adapter 和 JSONL 到 canonical 工具对账的复验见 `artifacts/b71-audit/2026-11-11-sse-canonical-join-proof.json`。

### 单次探索的观察身份（2026-11-11）

对照 B81 的实模单页和 B82 首批的歧义观察，运行时有 `AgentObservation`，原生 tool 结果保留底层章节来源，但缺对应观察身份。逐调用自报只能证明章节在本次请求中可见，无法据此判断用了哪一页。原始对照见 `artifacts/b71-audit/2026-11-11-g2-page-identity-source.jsonl`。

单次探索现从真实查询结果构造一次既有 `AgentObservation`。同一 `observation:<id>` 进入运行时和 canonical tool 的 `content.observation_ref`，底层章节仍由 `source_refs` 单独表达。既有 `observation_refs` 集合和验收读侧消费该身份。续页测试核对两页身份不同、后续请求携带原值，验收反例覆盖其他调用、普通正文与失败观察。三种原生 wire 的确定性投影均保留身份和独立章节来源，见 `artifacts/b71-audit/2026-11-11-page-observation-ref-wire-proof.json`。

### 计划内读取的观察与压缩证据（2026-11-11）

只读计划和单次探索共用观察构造与活动发出。每次实际读取产生一个既有 `AgentObservation`，同一计划内用执行序位区分身份。一次模型计划仍只产生一个原生聚合工具结果，按原顺序携带每个子观察的状态、身份、来源、版本、正文范围和续读信息。父结果保留整体状态与覆盖提示，逐页版本由各子观察保留。

会话压缩按父调用选择完整交换，再从子观察取来源和版本。`AuthoringTranscript` 从同一 canonical 结果取观察身份。压缩后原始交换仍可从会话历史回查。M17 的真实持久正文读取经确定性 Provider 验证两页在紧邻请求中使用同一父调用、不同观察身份，压缩回归覆盖两个独立版本。三种 wire 的确定性投影见 `artifacts/b71-audit/2026-11-11-planned-observation-wire-proof.json`。真实 Tauri 与实模聚合正例仍待取证，G2 余项见 [B82](../B82-b71-golden-slice-evidence.md)。

同轮直接续读回归使用现有 Tauri 工作台和外部 AX 驱动，确定性批次 `b71-first-consumer-tauri-native-planned-observation-reg-01` 通过 19/19。页面显示第 02 章末页范围与正文锚点，任务为「已完成」。输入控件就绪耗时 986 ms，ACK 等待 27 ms，等待账全部结束，隔离窗口进程已清理。该批覆盖直接续读的页面路径。证据见 `artifacts/slice-verify/b71-first-consumer-tauri-native-planned-observation-reg-01/summary.json`。

### 2026-12-06 必要性收敛：退役独立记忆详情泄漏验收机制

依据作者研发阶段保留方举证、整组默认退役的裁决，删除一次性 P0 整改产生的独立 `memory-detail` journey（driver/verifier 共 536 行）及其批次开关、准备/采集、验证、清理与索引接线。历史 `cp4b-memory-detail-ax3` 的 D1–D8 原始证据保持不变；当前真实记忆的读取权限、作者可见文案及治理行为不变，现役直接产品测试与已有作者可见扫描继续保留。未来实际界面复验直接使用真实产品入口，不恢复专属框架；原生记忆详情的当前实证尚未重取，不以历史证据或结构检查代签。R19 已明确要求保留的 answer-mode 独立同 run 问答不在本次退役范围。不建库、不创建工作树、不调用模型。

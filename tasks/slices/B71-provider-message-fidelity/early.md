# B71 · CP1 至 CP3 的原始记录

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### CP1 裁决与迁移记录（2026-10-31，作者选 A）

- 作者明确选择 **A**：按 B71 目标协议正式修订/supersede 现役协议，接受统一 AgentRun 原生多轮、tool_call/observation 回流与显式 compaction，不采用仅限现役 additive 的目标缩减，也不再延期。
- [ADR-0033](../../../docs/design/adr/ADR-0033-authoring-run-transcript-request-ir-v3.md) 已 Accepted 目标方向与迁移规则；ADR-0030 的最小 Base/证据闭环与 ADR-0031 的统一裁决/作者主权/真实来源等兼容原则必须逐项承接。
- **旧 ADR 状态边界**：ADR-0030/0031 在 CP1 替换 contract pack 和逐条迁移映射复核前仍为现役基线；复核通过后才转 Superseded。当前不是协议真空，也不是长期双轨。
- CP1 可交付：Request IR、消息/工具/观察/校验/候选/checkpoint 语义、三类 provider 投影与能力门槛、六类黄金请求、场景预注册，以及 B39/B01/B43/B45、UA-01、VS-00I 的逐条迁移映射。
- 仍未授权或完成：产品 schema/provider/application 实现、旧协议实际退役、真实页面与真实模型证据。CP1 只做契约与迁移文档，完成后另行复核。

### CP1 交付记录（2026-10-31）

- **替换契约**：[VS-00L Authoring Run Transcript / Request IR Contract Pack](../../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) Frozen——术语/不变量 I-ART-1..12、Transcript 消息类型（system/application_base/user/assistant/tool/checkpoint/author_exit）、tool call 与 observation/validation 的 call_id 绑定、Base/Observation/used refs 证据绑定、Request IR v1 结构与版本策略、消息/工具/观察/校验/候选/作者出口/checkpoint 语义规则、三类 provider 投影（Chat Completions / Anthropic Messages / Responses API）与能力门槛/显式有限模式/拒绝路由、缓存与 VS-00I 前缀稳定性承接、六类黄金请求 G1–G6 定义、验收分层与 enforcement_gaps。
- **逐条迁移映射**（VS-00L §8）：ADR-0030/0031 原则保留、旧实现形态退役/转换；UA-01 单调用共享入口转 run 内多轮（工具/终态语义保留）；VS-00I 重锚到每个投影的稳定前缀；VS-00K/VS-00H/VS-02/02A/04/06 保留并入 IR；B26 工具/终态保留、调用载体转换；B39 重锚至 B71 CP3 首个消费者；B01 来源列转 IR provenance（旧列迁移归 B01）；B43 统一裁决 producer 保留、输入 frame 从 IR 派生；B45 IR v1 版本策略承接；B27/B33 纠错改为 tool result 回流；giant prompt 组装与 `normalize_messages/1` 退役/转换。
- **场景与证据预注册**：`artifacts/model-contracts/b71-cp1/scenario-preregistration.json`——首个创作 AgentRun 场景、六类黄金请求真实 run 复跑、Strata/iq3_s 单槽串行与卸载核验、input120s/turn360s 等预算、2 批上限、机制/页面/模型行为分层。CP1 不执行真实 run。
- **索引同步**：`docs/design/contracts/README.md` 登记 VS-00L；ADR 索引/design README 已由作者 WIP 更新。
- **复核结论（2026-10-31，作者确认 A）**：CP1 六项交付（transcript/IR 与版本策略、消息/工具/观察/校验/候选/出口/checkpoint 语义、Base/Observation/used refs 绑定、三类投影与能力门槛、G1–G6、场景预注册 + 逐条迁移映射）全部覆盖；契约包内部链接有效。
- **旧 ADR 已转 Superseded**：ADR-0030/0031 状态行、design README、adr README 索引、00c、VS-00K/UA-01/VS-00I 迁移注记、contracts README 与 B39 重锚已同步；实现迁移仍归 CP2–CP4，旧证据只读保留。
- 本 CP 未修改产品 schema/provider/application，不声称 Request IR 已实现。

### CP2 实现记录（2026-10-31，部分完成）

- **IR v1**：`apps/novel_agent/lib/novel_agent/provider/request_ir.ex`——`RequestIR` struct（run/system/messages/tools/projection/refs/provider_session）、消息/块构造 helper、`validate/1` 数据边界校验（I-ART-4/5/6/7/9 可机械检查项：envelope、role/provenance、作者文本非空、call_id 唯一与关联、禁止 adopt/canon_write 工具、checkpoint covers/omissions、used_refs ⊆ base∪观察）与 `from_legacy/2` 迁移适配器（显式 `finite_mode: legacy_prompt`）。
- **三类投影**：`RequestIR.Projection`（统一入口 + 能力门槛：完整能力 → `{:ok, body}`；缺能力无声明 → `{:error, {:unsupported_capability, missing}}`；有 `finite_mode` → `{:finite_mode, body, meta}`）与 `ChatCompletions` / `AnthropicMessages` / `ResponsesAPI` 三个投影模块（author 字节独立、application_base/checkpoint provenance 标记、assistant tool_calls↔tool result call_id 关联、checkpoint 覆盖范围/省略显式、system/tools 稳定前缀）。
- **黄金请求 G1–G6**：`apps/novel_agent/test/novel_agent/provider/request_ir_test.exs` 16 tests（含 3 投影关键结构、能力门槛/有限模式、legacy、校验负例）；与本任务既有 provider 测试合计 31/31 通过。
- **未闭环（不代签）**：现有生产 adapter 仍消费 legacy prompt（`normalize_messages/1`），尚未消费 IR；真实只读观察与工具校验结果回流仍在旧执行链，CP2 要求的“adapter 接线/真实观察回流”未完成——归 CP2 收尾或 CP3 首个消费者一并接线；I-CACHE 重锚与 golden fixture 文件化待做。

### CP2 收尾进展（2026-10-31 续，adapter 桥）

- **消息规范化保真（I-ART-8）**：`NovelAgent.Provider.normalize_messages/1` 现在保留 `tool_calls` / `tool_call_id` / `name` / `reasoning_content`，非 binary content 原样透传；不再把原生工具字段降级为 `role + string content`。legacy prompt 行为不变（现有调用方无回归）。
- **adapter 桥**：`RequestIR.to_provider_prompt/2` 把 IR v1 投影为 provider-neutral structured prompt（messages 为 OpenAI wire 形状：system/application_base/user/assistant.tool_calls/tool；tools 保持 `Provider.tool_spec` 形状；带 `ir_version` 标记）。OpenAI-compatible / DeepSeek / LM Studio / Strata 等现有 adapter 可直接消费，无需重写请求体逻辑。
- **同源证据**：`normalize_messages(桥 prompt) == ChatCompletions.project(ir).messages`、`put_openai_tools(%{}, 桥 prompt).tools == ChatCompletions.project(ir).tools`（测试断言）；provider 目录 **249/249** 通过，全量 `mix test` 0 failures，credo 0、xref 无环、arch_check 通过。
- **未闭环（诚实登记）**：Anthropic adapter 主链仍走 legacy content 字符串结构（IR 的 Anthropic content-blocks 投影模块已就绪，adapter 尚未接 IR 多轮）；真实只读观察/工具校验结果回流（AgentRun/工具执行链）未接 IR；I-CACHE 重锚与 G1–G6 fixture 文件化留待 CP3 首个消费者一起做。CP2 仍不得标 done。

### CP2 收尾进展 2（2026-10-31，Anthropic adapter 接线）

- `NovelAgent.Provider.Anthropic` 对 IR v1 桥（`%{ir_version: ...}` prompt）新增 content-blocks 投影：assistant `tool_calls` → `tool_use`（id=call_id，arguments 解码为 input）、observation/validation → `tool_result`（tool_use_id 关联）、system 提出为稳定前缀（长 system 仍走 cache_control 规则）、相邻同 role 合并满足 Messages API 交替约束；legacy prompt 路径不变。
- 测试：`anthropic_test.exs` 新增 IR 桥 2 条（tool_use/tool_result/交替/system + legacy 不进入桥），14/14 通过。
- **仍未闭环（诚实登记）**：
  - 真实只读观察与工具校验结果回流（AgentRun/工具执行链 → transcript → 下一请求）未接 IR——这是 CP2 最后一项，也是 CP3 首个消费者的核心，需按 CP3 真实 Tauri 场景验收，不能以 adapter/单测代签；
  - I-CACHE 重锚（VS-00I I-CACHE-1 在 IR 投影上的测量）与 G1–G6 fixture 接真实 run 切片待 CP3；
  - 三类投影的纯函数与 adapter 桥均已有单测，但“完整 AgentRun 原生多轮”尚无真实 run 证据，不得宣称 CP2 done。

### CP2 收尾进展 3（2026-10-31，application 层 transcript 回流机制）

- 新增 `NovelApplication.AuthoringTranscript`：application 层按 VS-00L §3–§5 组装 transcript——`new/2`（application_base + 本轮作者原话，作者字节独立）、`append_assistant/3`（叙事 + 原生 tool_call）、`append_observation/3`（按 call_id 关联真实观察，status/refs/版本/覆盖/省略如实）、`append_validation/5`（校验失败作为 tool 原生结果回流，不追加 user 纠错）、`append_author_exit/3`、`append_checkpoint/6`（显式压缩）、`declare_used_refs/2`、`to_request_ir/2`（产出 RequestIR 并走 `validate/1`）。
- 边界：本模块不发起 provider 调用、不执行工具、不写库；生产主链接线归 CP3。
- 测试：`authoring_transcript_test.exs` 6 条——两轮观察回流按 call_id 进入下一请求、used_refs 越界拒绝（I-ART-9）、校验失败原生回流（I-ART-5）、application_base provenance（I-ART-3）、观察 status 如实（I-ART-4）、checkpoint/author_exit 无伪作者消息（I-ART-7）。
- **仍未闭环**：真实 run 的观察回流（真实探索服务/工具执行 → transcript → 下一 provider 请求）与页面/模型证据是 CP3 首个消费者范围；I-CACHE 重锚、G1–G6 fixture 接真实 run 待 CP3。CP2 不标 done。

### CP3a 确定性接线（2026-10-31）

- 状态：todo
- 来源与关系：2026-10-31 排期再平衡时从 CP3 拆出，作为 CP3 的执行 checkpoint；**不缩小 CP3 范围**，CP3 done 仍须 CP3a + CP3b 全部完成。
- 范围：以统一 AgentRun 接通首个创作消费者并完成生产接线——AgentRun/执行编排 → `AuthoringTranscript` → `RequestIR` → provider adapter 消费（替换 call-site 的 legacy prompt 组装）；真实只读观察与工具校验结果按 call_id 回流进下一请求；预算、权限、trace、持久化与恢复按既有契约接入。承接 CP2 残差：真实观察/校验回流生产接线、I-CACHE 重锚在 IR 投影上的测量、G1–G6 fixture 文件化。不形成第二控制环。
- 证据层：确定性 provider（`slice_verify`）在真实页面/原生窗口驱动，产出接线与状态证据；**不签真实模型语义**（归 CP3b 与 B42）。
- 边界：如接线需要新 schema/迁移或数据写入授权，先登记为子阻塞并回退作者授权，不自行扩权；不得用适配器或单测代替页面证据。
- Proof：外部自动化驱动当前真实入口（`bash scripts/tauri_slice_verify.sh <b71 场景>` 或等价原生驱动）；观察 call_id 绑定进入下一请求、used_refs 不越界、候选保持 tentative、采纳前零写入、replay 不调模型。
- 恢复入口：先让生产调用点消费 IR（`RequestIR.to_provider_prompt/2` 已有桥），再接 `AuthoringTranscript` 观察回流，最后补 trace/恢复与门禁。

### CP3b 实模窗口验收（2026-10-31）

- 状态：blocked
- 阻塞原因：真实 Tauri 原生窗口 + 真实模型单槽资源窗口与预算尚未授权（资源型等待，非决策阻塞，无待裁决选项）；场景预注册 `artifacts/model-contracts/b71-cp1/scenario-preregistration.json` 已就绪。
- 受影响 checkpoint：CP3 完成；B39 求证式创作的目标实现（重锚至 CP3/CP4）依赖本项；CP4 真实 Tauri 全链以其为前提。
- 解除条件：① CP3a 接线完成并能产生对应 run 切片；② 作者/指定运行者批准模型资源窗口与生成预算（单槽 Strata `iq3_s`，批次 ≤2，场景 900s，input 120s/turn 360s 等）；③ 场景在 quality manifest 登记，driver、证据目录与卸载核验就绪。
- 证据层：真实 Tauri 原生窗口 + 真实模型，按预注册复跑首个创作 AgentRun 全场景与 G1–G6 真实 run；证据面 `surface=tauri-native`，含 AX 截图/文本、wire 帧、app-log、llm-calls 请求字节、隔离 DB 前后快照、wait-stats/heartbeat。
- 未授权事项：未获窗口前不启动实模批次、不伪造 PASS、不以 CP1 预注册或 CP2 机制证据代签。

#### CP3a CP0 冻结记录（2026-10-31）

**生产调用点现状（盘点）**

- 首个创作消费者的 provider 请求由 `DialoguePlanningService.judgment_protocol_input/4`（`apps/novel_application/lib/novel_application/dialogue_planning_service.ex:1198`）组装 protocol_input（author_text/context_block/supplied refs/options），再由 `JudgmentProtocol.prompt/2`（`judgment_protocol.ex:328`）构造 **单条 user 大文档**：`%{messages: [%{role: "user", content: content(input, profile)}], tools: JudgmentToolContract.tools(profile), tool_choice: "auto"}`。
- 纠错重试在 `JudgmentProtocol` 内以 `%{prompt | messages: prompt.messages ++ [correction]}` 追加（290/304 行）；provider 适配层统一走 `NovelAgent.Provider.normalize_messages/1`（CP2 已保真 tool 字段）。
- 观察/工具结果目前**不在同一 provider 会话内回流**：execute 后由 `PendingArtifactWorkflow`/provider 工具链另行执行，下一轮判断重新组装 protocol_input（B27 §9 已修材料同源声明，但非原生多轮 tool 回流）。

**目标数据流（CP3a）**

`AgentRun/execution orchestration → NovelApplication.AuthoringTranscript（application_base + 作者原话 + 证据）→ RequestIR v1（tools/projection/refs）→ RequestIR.to_provider_prompt/2 → 现有 provider adapter`；观察/校验结果经 `append_observation/append_validation` 以 `call_id` 绑定进入下一真实请求；预算/权限/trace/持久化/恢复沿用既有 AgentRun 边界（不形成第二控制环）。

**分步（每步独立可验，不缩小 CP3 范围）**

| 步 | 内容 | 证据 |
|---|---|---|
| S1 | 让 `JudgmentProtocol.prompt/2` 的生产 call-site 消费 IR 桥：protocol_input → AuthoringTranscript → RequestIR → to_provider_prompt；先保持语义等价（协议约束/context_block 进入 application_base、作者原话独立 user、tools 不变） | 单测（prompt 结构/字节保真/tools 等价）+ 现有 judgment 测试回归 |
| S2 | 观察/校验回流：为判断 run 提供原生工具结果回流路径（复用 AuthoringTranscript.append_observation/append_validation + call_id），下一请求含观察 | 单测 + 确定性 fixture（真实探索服务观察进入下一请求） |
| S3 | 预算/权限/trace/持久化/恢复接线核对：复用既有 AgentRun 边界，不新增控制环 | 既有测试 + trace 断言 |
| S4 | 真实页面确定性场景：`tauri_slice_verify` 新增/登记 `b71-first-consumer`，`slice_verify` 确定性 provider 驱动，断言观察 call_id 进入下一请求、used_refs 不越界、候选 tentative、采纳前零写入、replay 不调模型 | 真实 Tauri 页面证据（surface=browser 如实，native 归 CP3b 判定）+ verdict |
| S5 | CP2 残差补齐：I-CACHE 在 IR 投影上的测量、G1–G6 fixture 文件化（接真实 run 切片） | 测量记录 + fixture 文件 |

**风险与兼容（CP0 已识别）**

- 单 user 大文档改为多消息/IR 后，`slice_verify` test-support provider 与既有字节断言可能依赖单条 user 消息；S1 需同步核对并对齐测试 provider（不改变产品语义）。
- `JudgmentProtocol` 纠错追加（`messages ++ [correction]`）需在 IR 消息序列下保持顺序与来源；不得变成伪 user 纠错（I-ART-5）。
- 作者原话独立消息后，B27 §9 的 `context_block`/supplied refs 同源断言需确认仍成立（内容不变，位置变化）。
- Anthropic adapter 走 IR 桥时已具备 content-blocks 投影（CP2）；OpenAI 系 adapter 已保真工具字段。
- 若 S2 需要新 schema/迁移或数据写入授权：登记子阻塞并回退作者，不自行扩权。

**验收与边界**

- 证据层：确定性 provider + 真实页面/原生窗口驱动；**不签真实模型语义**（CP3b/B42），I10 不代签。
- 预注册：复用 `artifacts/model-contracts/b71-cp1/scenario-preregistration.json` 的场景定义；S4 的确定性场景证据目录 `artifacts/slice-verify/b71-first-consumer-tauri/`。
- 恢复入口不变：先消费 IR（S1）→ 再接观察回流（S2）→ 最后补 trace/恢复与门禁（S3/S5）。

#### CP3a S1a 实施记录（2026-10-31）

- 新增 `JudgmentProtocol.prompt_ir/2`（旁路，不改变 `prompt/2` 生产路径）：把 protocol_input 经 `AuthoringTranscript` → `RequestIR` → `to_provider_prompt/2` 投影为 provider prompt；协议/上下文段落进入 application_base（作者输入段替换为「见独立 user 消息」占位），作者原话独立 user 消息且字节不变，tools 目录与 legacy 等价、tool_choice=auto。
- 测试（`judgment_protocol_test.exs` 新增 2 条）：IR v1 validate、工具目录 name 顺序等价、application_base 带 provenance + context_block、作者原话独立且不被 application_base 冒充（I-ART-2/3）、continuation profile 同样可用；文件 74/74、全量 `mix test` 0 failures、credo 0、compile -Werror、xref/arch 通过。
- **S1b 下一步**：把 `DialoguePlanningService`（`dialogue_planning_service.ex:1320`）的 `JudgmentProtocol.prompt(protocol_input)` 调用切到 `prompt_ir` 投影，同步核对 `slice_verify` test-support 解析与既有单 user 断言（合法契约断言随实现演进需保留语义覆盖，不放宽门禁）；随后做真实页面确定性场景（S4）。
- 边界：S1a 不改生产请求字节、不引入第二控制环；不签实模语义。

#### CP3a S1b 尝试与回退记录（2026-10-31）

- 尝试：把 `JudgmentProtocol.request/4` 的生产 prompt 从 `prompt/2` 切到 `prompt_for_production/2`（IR 投影优先，失败回退 legacy + `judgment.prompt_ir.error` 诊断）；`judgment_prompt_diagnostics` 与生产同源（拼接全部消息统计）。
- 回归结果（快速失败，未合并）：`AgentRunJudgmentPlanFlowTest` 4 例、`WorkspaceChannelTest` 2 例失败（收不到 `:plan_drafted` / AgentRun ack 消息）。root-cause：slice_verify 测试替身的判断规则（`judgment_author_input/1` 等）依赖 legacy prompt 的「## 作者输入」文本形态；IR 投影把作者原话拆为独立 user 消息、application_base 中该段为占位后，判断规则不再命中，flow 走错分支。
- 已做的安全适配（保留）：`slice_verify.prompt_text/1` 仅在 IR 形态（含 application_base provenance 消息）时把最后一条非 application_base 的 user 消息重拼为「## 作者输入」段；legacy prompt 行为不变（55/55、全量各 app 回归 0 failures）。修正了 test-support 模块属性的定义顺序（必须在首次引用前定义）。
- 回退决定：生产 `request/4` 与 diagnostics 恢复 legacy `prompt/2`（主链请求字节不变），避免在测试替身尚未 IR-aware、flow 测试未适配时合并半成品；`prompt_ir/2`、`prompt_for_production/2` 保留为**未接线**的 S1b 起点（有单测）。
- S1b 下一步（有明确计划）：①把 slice_verify 的判断规则改为 IR-aware（优先读结构化 messages 的最后作者 user 消息，而不是依赖拼接文本）；②同步 flow/白盒测试与 `judgment_prompt_diagnostics` 的文本统计口径；③再切换生产 `request/4` 并跑全量回归 + 真实页面确定性场景（S4）。

#### CP3a S1b 第二次尝试与预算耗尽（2026-10-31，停止盲试）

- 第二次尝试：在 slice_verify 文本适配基础上（IR 形态把最后非 application_base 的 user 消息重拼为「## 作者输入」，并删除 application_base 内占位作者段以免正则先命中），再次切换生产 `request/4` 到 IR 投影。结果：`AgentRunJudgmentPlanFlowTest` 仍 4 例失败（收不到 `plan_drafted`；mailbox 显示判断已发 `plan_request` 与 mechanical prep `evaluation_made`，但 plan draft 阶段未完成）。
- 预算：同一失败类型累计 2 次（达到 stop 线），已回退生产 request/diagnostics/b33 helper 到 legacy，主链测试恢复全绿；不再进行第三次盲试。
- 根因状态（未完全定位）：slice_verify 的判断规则仍依赖 legacy 单 user 文本形态；仅改 `prompt_text` 拼接不足，判断→plan draft 的事件链在 IR prompt 下出现偏差。建议下一步用**单测级结构化探针**（直接以 IR prompt 调 SliceVerify.complete 并断言 `plan_request/plan_draft` 事件与 payload），而不是继续在生产路径上试切。
- 保留：`prompt_ir/2`、`prompt_for_production/2`（未接线）、slice_verify 条件适配（legacy 行为不变）；全量各 app 测试 0 failures；`AgentRunRuntimeTest` 在全量并发下出现 1 次 flaky，单独复跑 2 次均 41/41 通过，登记为已知 flaky（非本次改动、单独调查）。
- 待作者选择（不擅自扩范围）：**A（推荐）**先做 slice_verify 判断 IR-aware 的单测级改造 + 结构化探针定位，完成后重新评估 S1b；**B** 暂缓 S1b，按 NEXT 候选推进（UA01-PROMPT T3 等）；**C** 授权更大范围改造（IR-aware 判断契约/新 flow），另行设计评审。

### CP3c 实施记录（2026-11-01）

- **按作者要求整体重构，不保留双轨**：首个判断消费者已从 `judgment_prompt_override` 迁移到唯一 `AuthoringTranscript`。初始 Base 只含角色规则与输出协议；版本、变更原因、source_refs 和当前权限/预算进入 `scope_update`。同一 turn 幂等，新作者 turn 独立追加，旧 body 不删、不改、不替换。
- **统一原生消息链**：模型响应、工具参数原文、Provider 私有推理引用、观察、validation_result 和 application_notice 都进入 canonical transcript。三种 Provider 投影共享 scope 与 provenance；工具 ID 只在 Provider 输入边界分配。单个 explore 原生回流；模型计划包含多次读取时聚合成真实观察，不伪造逐步模型调用。
- **G7/G8**：`AuthoringTranscript.checkpoint/1` / `restore/1` 是版本化 JSON 边界；durable checkpoint 保存 canonical transcript，进程终止后从数据库恢复相同投影与最新 scope，无 Provider 调用。离线事实恢复不等于 durable 自动重启执行，后者仍归 CP4。
- **确定性证据**：全量后端 **2510 tests / 0 failures**；G7 三种投影、探索分页/预算关闭、计划内联读取、作者新 turn、续行 application goal 不伪造 user、G8 数据库恢复均通过；I1/I2/I3、compile --warnings-as-errors、credo strict、xref、arch、前端 typecheck/lint/660 tests、frontend_audit 27、design_trace 19、quality manifest 226 scenarios 均通过。
- **真实页面分层**：`artifacts/slice-verify/b71-first-consumer-tauri/summary.json` 的浏览器驱动证据通过（两次 chapter_read、`next_offset=6000`、call_id、末页回复、零写入），但 `surface=browser`，不冒充原生。新增 `scripts/native_b71_{drive,evidence}.mjs` 与 `native_b71_batch.sh` 后，`artifacts/slice-verify/b71-first-consumer-tauri-native-cp3c-03/summary.json` 为 **surface=tauri / driver=ax-native-system-ui / 14 checks全过**：严格前缀、最新 scope 关闭、续读 query 与 footer 字节一致、call_id、末页可见回复、零生产写入均成立。
- **验收故障留痕**：`cp3c-01` 因 harness CLI 同步返回值误用 `.catch()` 失败，未进入产品操作；`cp3c-02` 用户旅程完成，证据脚本误选首页观察而未过，已修为分别核对首页 footer 与下一次真实 query，并仅复核原批次，未重复模型动作。失败目录只读保留。
- **门禁与边界**：统一静态扫描复跑成功，5 条 secret 命中均为既有 false_positive/accepted_risk；ADR-0032 缺少 `enforced_by` 是独立阻断，不在本 slice 修改。ub-tools 不支持 Elixir，不能作为后端质量门；本次 JS 验证明细的既有高复杂度不由本任务扩大重构。真实缓存收益未测量，不宣称优于既有请求；CP3b 实模资源窗口、完整 durable 恢复、CP4/CP5 仍未闭环。

# B71 · 审读与修订的接续

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### CP4a 开工冻结（2026-11-01）

- **范围**：creative/quality Request IR、原生 tentative/quality tool call、应用校验/物化回流、TurnExecutionService canonical 返回值、AgentRun 续行。其它规划 profile、显式压缩、自动重启执行和真实缓存收益归 CP4b，不写“范围外”，只记“下一 checkpoint/未闭环”。
- **七问**：①消费 VS-00L §14–15、G4 与既有 AuthoringTask/ToolRequest 契约；②保护同一 run 唯一事实源、严格前缀、tentative-first、作者主权与 I1/I2/I3；③切穿 `novel_agent` 的 Request IR/creative/quality adapters 与 `novel_application` 的 TurnExecutionService/flow，不修改 web/前端产品路径，不新增 schema；④首个消费者为 `ProseDraftingWithQuality`，其余 creative 消费者复用同一适配器；⑤原生请求/校验/候选/续行测试 + 全量回归 + 真实页面；⑥由外部自动化驱动真实 Tauri 候选页，产品验收感知为 **no**；⑦writer/evaluator 复用同一只读观察，不新增固定作品 packet。
- **实现纪律**：不让 agent 依赖 application transcript 模块；Request IR 是跨层契约，application 用 `AuthoringTranscript` 恢复。creative/quality 每次只调用一次 Provider，返回业务结果与内部会话数据；不得为同时取得候选和 transcript 重发请求。
- **迁移纪律**：旧 JSON 文本生成与 `user` 纠错仅作显式有限模式兼容，目标生产链使用原生调用与校验结果。CP4a 不单独宣称 B71 或 CP4 完成，CP3b 实模和 CP4b 后果独立验收。

### CP4a 实施与验证记录（2026-11-01，done）

- **统一原生创作与质量主链**：`CreativeProvider.Real` / `ProseQualityEvaluator` 使用 `submit_tentative_artifact` / `report_quality_findings` 原生调用；`TurnExecutionService` 返回 TurnResult、DecisionTrace、canonical transcript。旧 JSON 仅保留显式 `legacy_json_content` 有限模式，不作为 CP4a 证据。
- **阶段与工具边界**：Request IR 保留全部历史工具，当次 Provider 投影通过 `tool_names` 仅开放当前阶段工具，单工具阶段同名 `tool_choice` 强制绑定；续行 scope 同时携带角色/输出契约、目标、偏离、真实观察、版本与来源，避免复用历史 judgment 阶段。真实 Provider 调用在统一 step meta 中只计一次。
- **原生结果闭合**：创作响应之后由应用追加 `tentative_artifact_validated`，质量响应之后追加 `quality_findings_validated`；两者都是 tool 原生 validation_result，不表示作者采纳或 canon 写入。续行响应先进入本次执行快照，再由后续 writer/quality 统一落 checkpoint，不用事后 patch 覆盖新历史。
- **恢复与作者安全**：canonical Provider 参数统一 JSON 字符串键；versions/arguments/items 不与 transcript 结构字段混一恢复。checkpoint 新增应用结果字段，真实 run 的续行→writer→quality 及 validation_result 可经 JSON 恢复。作者可见消息继续使用自然语言和章节 display name，不透出 Request IR、provider_session、工具 code、call_id 或原始推理。
- **验收场景**：新增 `b71-authoring-transcript`，复用 `native_b71_{drive,evidence,batch}` 和真实 Tauri 输入/按钮，驱动 writer timeout → scoped retry → 同 run 候选；证据核验覆盖严格前缀、当前阶段工具、应用结果闭合、durable checkpoint、作者安全文案与未采纳前无正文写入。产品验收感知为 no。
- **局部与全量证据**：同种子全量后端 2516 tests / 0 failures；`mix compile --warnings-as-errors`、`mix credo --strict` 通过。I1 driver 已支持原生工具参数精确字节比较，I1/I2/I3 全部通过；quality manifest 227 scenarios / 2 drafts 通过。前端 typecheck/lint/test、frontend_audit、design_trace 已通过。xref/arch 通过。
- **真实页面闭环**：`artifacts/slice-verify/b71-authoring-transcript-tauri-native-cp4a-07/summary.json` 与最终驱动复验 `...cp4a-08/summary.json` 均为 `surface=tauri / driver=ax-native-system-ui / provider=slice_verify`，14/14。作者明确选择“可恢复的长任务”后，真实 durable run 完成 writer timeout → scoped retry → 同 run 候选；严格前缀、阶段工具、原生结果闭合、durable checkpoint、作者安全文案与未采纳前无正文写入全部成立。早期输入焦点、历史文本误判创作类型、bounded 无长期任务等失败只读保留，未冒充 PASS；`cp4a-06` 的 bounded 旅程只作补充，不替代 durable 证据。CP3b 实模、CP4b、真实缓存收益不代签。

### CP4a 门禁补充（2026-11-01）

- `pnpm tauri build` 成功，生成 `.app` 与 `AI Novel Studio_0.1.0_aarch64.dmg`；本机无 Apple 公证凭据，未声称已公证。
- 统一静态扫描 `bash scripts/ai_static_scan.sh --top 10`：18 passed / 2 failed / 0 skipped，本次改动文件 0 命中。5 个既有 gitleaks 项保持 false_positive/accepted_risk；另一任务 `artifacts/task-done/20261031T190849Z/manifest.json` 的 pending 未在本 slice 修改或代签，不宣称扫描全绿。
- ub-tools：新增 CP4a 驱动/证据函数已按 crapper 结果拆分；dryer 无可分析源文件；mutator 仅 scan（69+149 sites），无诚实的独立 JS mutation runner，未宣称 mutation 通过。临时 `.metrics/` 已清理。

### CP4b 开工冻结（2026-11-01）

- **CP4b-1 当前 checkpoint**：统一其它创作 profile 的 canonical 会话与失败恢复，完成显式压缩/恢复、旧 JSON 请求协议退役及真实 Tauri 创作页。CP4b-2 的实模行为、缓存/usage 和剩余 replay/Why 证据是下一 checkpoint，不把本 checkpoint 写成 CP4b 全量完成。
- **Contract**：消费 VS-00L §16、ADR-0033、UA-01 的 bounded/durable 语义、AuthoringTask/ToolRequest 和既有 DecisionTrace；新增 `AgentRunFlows.AuthoringSession` 唯一 application 会话边界，不新建数据库表或平行协议。
- **Invariant**：同一 run 唯一事实源，严格追加前缀；作者原话/artifact 字节、tentative-first、作者裁决、I1/I2/I3、N-NARR、真实预算与 replay 不调模型。压缩必须显式声明覆盖/来源/版本/省略，不能静默丢弃。
- **Boundary**：切穿 `novel_application` 的 flows/AgentRunServer/transcript/replay 与 `novel_agent` 的 RequestIR/creative/quality 投影；`novel_web/frontend` 仅消费 author-safe 投影，不让 agent 依赖 application transcript 模块，不新增 schema。
- **Consumer**：五类其它创作 flow 是首批消费者；显式压缩由后续 run 与 durable restore 消费；Replay/Why 沿用既有 trace 服务，不重放模型。
- **Proof**：五类 flow 的成功与失败 transcript、错误恢复、三类投影的压缩前后幂等、旧 JSON 不再形成独立请求、Replay/Why 来源边界、全量后端/I1/I2/I3/架构门禁，以及真实 Tauri 其它创作候选页。真实模型行为不以 stub 代签。
- **Acceptance Driver**：复用真实 Tauri 工作台与外部 AX/传输证据，驱动其它创作 profile 从自然输入到 tentative 候选，核对 run 内请求与 durable 恢复；产品验收感知为 no，不新增隐藏 DOM、slice env 或自动操作。
- **Exploration**：复用既有只读观察与 source refs，压缩保留 Base、作者原话、当前 scope 与未覆盖消息；摘要不能冒充未读事实。非要素物化的 profile 复用同样按需求证，不新增固定作品 packet。

### CP4b-1 实施顺序

1. 先用成功/失败用例固定五类 flow 的 transcript 与统一错误结果，再引入 `AuthoringSession` 并接线。
2. 用三类 Provider 的黄金请求固定显式压缩、恢复和幂等，再接 durable 真实状态。
3. 收敛 creative/quality 的旧独立 JSON prompt/纠错实现，保持显式有限模式仅限响应解析；接通 author-safe Replay/Why。
4. 以真实 Tauri 其它创作页、全量门禁与 CP4b-2 的未闭环边界收口，不把局部 checkpoint 写成 CP4b 全量完成。

### CP4b 系统性复核与重构（2026-11-01，进行中）

- **开工与保护**：继续消费 §16 的既有范围。核对当前分支与全部 WIP；基线快照保存于 `artifacts/b71-resume/20261101-133908/`。B77 设计 WIP 不纳入本轮修改。后端基线 2522 tests / 0 failures；原生角色页历史 `cp4b-07` 为 11/11，但不是以下新代码的复验证据。
- **压缩事实源**：先用失败测试复现任意 covers 删除同一历史、原文丢失、部分多调用折叠及损坏 checkpoint 崩溃，再重构为 canonical 消息永久追加 + `RequestIR.Compaction` 统一投影。精确 `covers.call_ids`、完整交换、refs/version、重叠与幂等均校验；旧 `turn_range` 只作历史说明。恢复时从消息重建 call_ids，不信任持久派生索引。
- **原生交换**：`NativeToolExchange` 收敛创作/评审；未知或多工具响应整体验证失败且逐 call 回流，有限重试与末次拒绝都完整留存。生产 `to_provider_prompt` 消费能力门；有限 JSON 必须事先声明。判断/续行也逐 call 闭合协议校验；计划内联读取仍由真实聚合观察绑定，协议有效不等于执行批准。
- **失败与持久化**：durable 压缩在数据库提交成功后才推进内存；真实 SQL 拒写/任务缺失测试保护不报假成功。五类 flow 共用 `AuthoringSession` 保留失败 transcript 与执行计数，正文 D1/D7 不再丢历史；工具预算来自派发边界，失败也累计前序 planner 消耗。旧 JSON 测试替身按原始 payload 迁移为原生工具响应，没有放宽协议。
- **Replay/Why**：按作品/会话/父轮次或已记录步骤关联 durable 历史，并核对 run 身份；缺失/损坏/错绑为 partial，引用无显示名时不暴露内部 ref。新增三条完整性红测先失败，修复后连同作者安全回归 13/13。
- **真实传输保真**：HTTP fixture 已复现参数原 JSON 被 adapter 丢弃、DeepSeek 私有回放字段不可达及用途模型只改日志不改 body。分别以 raw_arguments、来源绑定的 opaque provider_state、单一 execution_route 快照修复；默认/跨 Provider 或模型不回投私有状态。RunEnvelope 只存身份与目标，避免整个 AgentRun struct 进入 durable JSON；任意 validation.detail 与私有状态按 JSON payload 处理。
- **工具边界**：crapper/dryer/mutator 已实际调用，当前安装版不支持 Elixir（输出无可分析源），不能据此声称后端 CRAP/mutation 达标。TS 作者历史投影 dryer 无重复，选定两处边界 mutation 2/2 killed；无覆盖率报告，CRAP 为 N/A，既有 view 高复杂度仍需单列。前端 typecheck/lint/661 tests、设计追溯 19/19、manifest 228 scenarios 已通过。Tauri `.app`/DMG 已构建；无 Apple 公证凭据，不声称已公证。
- **验收诊断**：I3 3/3 通过；首次 I1 主链失败由更严格状态机揭示未闭合判断调用，未更改不变量判据。一个通用 Gateway 诊断探针被自动审批拒绝（无法确认真实 Provider/持久化副作用）；未执行该探针，改用已有测试中的确定性 provider 与测试日志定位。最终全量门禁与新代码原生页面复验仍待下述收口记录。
- **明确保留的计划内后果**：具体路由模型能力尚未与 IR 声明绑定；工具请求仍走 final-only，SSE parser 尚未累积工具参数，不能宣称原生工具流式已完成。Responses 目前仍只有纯投影证据。真实模型 CP3b/CP4b-2、实际能力矩阵、显式压缩的真实产品触发/页面证据、真实 usage/cache 与最终 CP5 不由本轮确定性证据代签；B71 保持 doing。

### CP4b 本轮验证与下一消费者（2026-11-01）

- **局部门禁**：全量后端最终复跑 2561 tests / 0 failures；新增原生故障注入边界测试所在文件 62/62。compile --warnings-as-errors、credo --strict、xref 无编译环、arch_check 通过；I3 3/3、I1 4/4、I2 3/3（3 对不相交）通过；I-CACHE 七个调用点全部 covered/enforced。I-CACHE 离线 fixture 已迁为原生工具响应，writer 动态边界按 VS-00L/VS-00I 重锚到独立作者消息，静态规则/schema/enforce 判据保留。
- **真实原生页面**：`b71-authoring-profiles-tauri-native-cp4b-fidelity-01` 为 11/11（含 Why 无 Provider 调用）；`b71-first-consumer-tauri-native-cp4b-fidelity-03` 为 14/14。正文恢复的 `...fidelity-04` 完成真实用户旅程，但旧核验把续行次数写死为一次而失败；`...fidelity-04-recheck` 用同批原始 wire/截图/DB 逐项比较调用 ID 和顺序，14/14，不重新操作产品。`evidence-recheck.json` 保存原批次与源文件哈希；原失败目录只读保留。
- **验收故障根因**：`...fidelity-02` 的替身故障注入用历史正文标记匹配当前续行，导致错误超时；新增红测 62 条中 4 失败后，只修 test/support 的当前工具 + 最新 scope 判断，62/62 通过。外部 driver 现在遇真实 run_failed 立即失败，避免误等 turn timeout。历史核验增加 3 条正反例，拒绝丢失/错序/伪造前序调用；没有放宽产品权限或内容因果不变量。
- **统一扫描**：首次 `bash scripts/ai_static_scan.sh --top 10` 为 18 passed / 2 failed，0 touched findings。前缀问题已闭合；剩余为 5 条既有 secret 处置项及旧 task completion manifest 过期。继续使用原 checker 的显式 manifest 参数，将本轮证据清单放在现有 `artifacts/b71-resume/`，不在禁止新增的 `artifacts/task-done/` 下建新体系；最终报告以 `artifacts/static-scan/{top10.md,report.json,disposition.md}` 为准。验证清单只证明当前树的检查与页面证据，不表示 B71 全量完成。

**消费者完整性复核发现以下计划内链路仍未迁移，不能以本轮绿色测试宣布 CP4b/CP5 done：**

| 下一步 | 当前事实与统一迁移要求 | 完成证据 |
|---|---|---|
| 独立计划起草与重规划 | `AgenticPlanDraftPlanner` 同时实现 draft/revise；judgment/prose/readonly flow 的独立调用仍用 giant user prompt 与文本重试，返回 meta 未带会话。inline plan 已迁移不覆盖 fallback/replan。必须共享 AuthoringSession/IR、原生 plan 校验与失败历史，删除另一套请求状态 | 首轮判断→独立计划→执行→重规划→durable/replay 的完整请求序列；失败重试不伪造 user；真实页面与预算不变 |
| 章节/规划使命 | `ChapterMissionService` 的独立 user 请求和 user 纠错未进入 canonical；保存使命字段不等于保存原生调用 | 使命原生调用/校验/来源进入同一 transcript，后续 writer 使用真实使命，恢复不重调模型 |
| 候选与已采纳内容修订 | `PendingArtifactWorkflow`、`ProseRevisionService` 仍调用丢 session 的 execute 外观，guard 纠错重构独立 request。必须沿作者新授权边界开启/保存新会话，同一修订内复用 IR 与原生失败回流 | 字节保留/目标范围/版本/采纳不变量、失败恢复、真实页面与 I1/I2/I3 |
| 确认入口与叙述退役 | `DialogueGateway` 的确认路径仍丢 TES 第三返回值；泛型无 artifact 成功分支可能调用独立 `Planner.narrate_tool_result`。先核实真实消费者，统一持久新授权会话，无法证明使用的旧入口退役 | 确认执行→trace/checkpoint→Why 可追溯；不能把旧 run 的权限复活；无消费者残留 |
| 实际能力、流式与压缩消费者 | 已统一实际路由，但 application 仍写 full_capabilities，tool SSE 未累积，Responses 无真实路由；显式压缩仍缺真实产品触发/页面证据 | 实际 route/model 能力快照 + 工具流/取消/usage 矩阵；压缩前后页面/恢复；按原预注册执行实模 G1–G8 |

下一实现继续属于原 CP4b 完整闭环：优先独立计划与使命，然后修订/确认与旧入口退役，最后能力/流式/压缩真实消费者及实模；不新增平行任务，不以这里的局部顺序缩小原范围。

### CP4b 独立计划与使命开工检查

- **Contract**：VS-00L §16.6，AgentPlan/ChapterMission 既有领域契约；统一 AuthoringOperation 构造与 NativeToolExchange 协议交换，保留 AuthoringSession 为状态读写边界。
- **Invariant**：作者原话/历史字节稳定、失败原生回流、实际预算、来源绑定、tentative 与逐步授权；应用目标不伪造 user，重试不产生第二业务控制环。
- **Boundary**：novel_agent 原生交换 + novel_application 计划/使命服务、flows、AgentRunServer；domain 规则、persistence schema、web 与前端产品路径不改。
- **Consumer**：JudgmentPlan/ProseDrafting/ReadonlyBatch 的独立计划与 replan，正文/大纲 flow 的使命步骤，以及紧随其后的真实创作调用与 durable 恢复。
- **Proof**：先写失败测试固定前序历史、错误回流、0/1/2 调用数、领域规则与 JSON 恢复；验证规划 meta 在执行前进入下一 step，终局/失败不丢历史。随后全量门禁与原生场景，实模行为继续单列。
- **Acceptance Driver**：复用外部原生 B71 驱动与现有计划场景，核对请求、wire、截图、DB checkpoint 的完整序列；产品验收感知为 no。缺少独立 replan 页面路径时保留缺口，不能以共享 helper 验过代签。
- **Exploration**：复用既有计划索引/真实观察与 ChapterMissionInputs 来源；只在当前操作 scope 暴露相同材料，不新增默认知识 packet，后续消费同一证据 refs。

### CP4b 独立计划与使命实现及原生复核（2026-11-01，未闭环）

- **实现**：独立 draft/revise、chapter/planning mission 已共用 `RequestIR.Operation` / `AuthoringOperation` / `NativeToolExchange`。阶段切换携带该角色完整规则；计划传输重试与结构纠正共用实际调用预算；成功、失败、终局与预算停止保留 canonical。修复终局 replan 丢失版本/meta，以及离线 provider 用历史工具误判当前阶段的问题。上表两项旧入口问题已进入此实现检查点，不再作为未动工项。
- **局部与全量证据**：`artifacts/b71-resume/planning-backend-full.log` 为 2611 tests / 0 failures；compile warnings-as-errors、credo、xref、arch 均通过。I3 3/3、I1 4/4、I2 三输入三对不相交；`planning-icache-final.log` 七个调用点全部 covered/enforced。I-CACHE 的 draft/revision 动态边界按 VS-00I 正式重锚至 scope_update；章节材料仍须存在于两个请求，未删规则换取通过。安装的 ub 工具不支持 Elixir，不能把 no-source 输出记成 CRAP/mutation 通过。
- **原生批次实况**：`b71-authoring-planning-tauri-native-cp4b-planning-01` 的外部 AX 驱动退出 0，真实页面完成判断→独立起草→重规划→两次创作→Why；核验退出 1，失败为 `planning_stage_tools` 与 `no_production_write`。前者实际请求为 bridge 的具名字符串，而核验器仅接受 OpenAI 对象；后者全表计数相同，但 `memory_items` 完整行 hash 改变。未取得字段级前后证据前，不能直接归因为无害召回统计。原批次保持只读，不改写成 PASS；串行命令后续的 mission 批次未启动。
- **下一修复边界**：外部核验须识别实际中立/投影工具选择且严格绑定当前工具。作品内容、治理状态与版本必须完整保护；若记录召回计数/时间变化，须与真实引用日志逐项对账，不能简单排除整张记忆表或忽略未知变化。补全快照后重新驱动真实页面，才可证明未发生隐式采纳。
- **下一消费者设计约束**：对话修订已经处于当前作者输入创建的真实 run，应继承本 run 的判断/观察；卡片确认与按质量发现修订是新的作者动作，须重新授权并建立真实运行归属，不能继承旧 run 的执行权限。统一应用结果闭合与失败会话返回，避免各消费者复制私有 validation/retry。协议纠错与修订范围纠错必须共用实际调用预算，禁止嵌套两次重试形成四次调用。修订领域规则、目标/版本及采纳字节不变量维持原约束。
- **入口审计与修复**：`Toolbox.execute_with_session/2` 的注册表/grant 预检失败曾直接返回 `ToolResult`，与声明的 `{ToolResult, session}` 不一致。DeepSeek worker 用公开入口红例固定后，把 Toolbox 内部收敛为单一元组管线，Toolbox/AuthorizedToolExecutor 旧 execute 外观只投影结果；leader 读实现并复跑 55 项聚焦测试通过。`DialoguePlanningService.pending_artifact_step` 当前覆盖 `stage_state` 的缺口仍待修订消费者迁移处理，不能混记为已修复。
- **记忆字段审计结论**：`worker-memory-audit.md/json` 记录两次真实 recall UPDATE 与两条引用日志；leader 独立复算确认，仅将最终行 `reference_count` 还原为 0、`last_referenced_at` 还原为 null，即精确命中 start 完整行 hash，其余字段未变。这是从最终行和种子默认值验证出的历史状态，不是直接 before 行快照。依据 AU-09 既有引用统计语义，新验收分别检查 canon 全字段不变与引用统计有日志支撑，不修改生产代码以抑制真实统计，也不重写旧批次的失败事实。
- **当前代码复验**：Toolbox 重构后 `artifacts/b71-resume/current-backend-full.log` 为 2620 tests / 0 failures，compile/credo/xref/arch、I1/I2/I3 均通过；前端 typecheck/lint/661 tests、design_trace 通过；完整 `frontend_audit` 首次打包子步骤失败产生两条警告，串行复跑 `current-frontend-audit-recheck.log` 为 27 pass / 0 warn / 0 fail；`current-tauri-build.log` 的 app/DMG 构建通过，临时签名、未公证。字段级快照原生复验与统一扫描见后，局部门禁不替代页面验收。
- **快照核验自身验收**：新增 versioned canon/reference 快照后，leader 红例揭示旧引用日志未知列被白名单丢弃；已退回 worker 修正为全列保留，SQLite capture 与纯比较均有负例。leader 复跑 69 项 Node 测试与 229 scenarios / 2 drafts manifest 通过。纯模块真实 LCOV 下 CRAP 最高 9.0；mutation 实际 144 项、140 killed、4 项排序比较器变异在当前 Node 运行时不可区分（非跨引擎的形式等价证明），保留原工具 exit 3 和处置证据；Dryer 不支持 mjs，不写 PASS。
- **原生 planning-02 未通过**：实际 UI 已走到 Why，final capture 因 `memory_reference_logs[0].id` 解码失败退出 1。真实 SQLite 在 TEXT 列保存 16 字节 UUID，而临时 DB 测试只模拟 BLOB，`node:sqlite` 文本解码丢失原字节。此为证据读取边界缺口；要求先补 TEXT 列二进制 UUID 红例，再由 SQLite 无损投影已知 UUID 字段，保留其它所有列。原失败目录保持失败，未给本批补造 final/summary。
- **原生复验通过**：worker 补齐真实 TEXT + `CAST(? AS TEXT)` 的非法 UTF-8/NUL UUID 红例后，在 SQLite 读取边界无损投影五个已知 UUID 字段，`SELECT *` 仍保留全部未知列，纯 canon 判据未变；leader 复跑 69 项 Node 验收通过。`b71-authoring-planning-tauri-native-cp4b-planning-03/summary.json` 为真实 AX/Tauri **19/19**：判断→独立起草→重规划→两个 writer 共 5 次请求、plan_version=2/replans=1、durable 同源历史、两类 tentative、Why 无模型调用；9 张 canon 表内容不变，引用计数 +2 与两条新日志逐项相符。`b71-authoring-transcript-tauri-native-cp4b-mission-01/summary.json` 为 **16/16**，独立计划与章节使命的原生调用/校验进入后续 writer，正文失败续行、质量与 durable 历史闭合。两批均为确定性 `slice_verify`，不代签实模或全 B71 完成。
- **统一扫描处置**：执行 `TASK_DONE_MANIFEST=artifacts/b71-resume/current-gate/manifest.json bash scripts/ai_static_scan.sh --top 10`，汇总退出 0；原始 checks 为 19 pass / 1 gitleaks fail。Top10 实际 5 项，touched=0、blocking=0：B65 示例 nonce、B63 历史 spec 标识、E2E spec 标识、Pencil 元数据按既有台账为 false_positive；另一分支历史 company-console 凭证为既有 accepted_risk。未改处置台账、未重写历史；后者轮换/历史清理仍归凭证所有者与原分支维护。详见 `artifacts/static-scan/{top10.md,disposition.md,report.json}`，不得表述成扫描零发现。本轮修复的是会话执行边界和核验缺口，没有新增扫描命中需要豁免。
- **整体状态**：当前仅为 CP4b 计划内检查点；修订/确认、实际模型能力、工具流式、显式压缩产品消费者、实模与 CP5 仍未闭环。新的 leader/DeepSeek worker 分工已启用，worker 负责限定修改与测试，leader 负责设计及证据验收。

### CP4b 修订/确认真实入口审计（下一检查点，尚未实现）

- `artifacts/b71-resume/worker-action-entry-audit.md` 的静态证据已由 leader 对照真实 Channel、flow、service 入口复核：`revise_from_findings` 在 Channel 先校验动作，再创建新的 `prose_revision_from_findings_v1` run；权限与预算来自新 profile，不继承源 run。当前缺口是 `ProseRevisionService` 没有接收这个真实 run/snapshot，执行外观丢 session、flow 固定记一次 Provider 调用，失败也不带更新会话。迁移应接通已有运行，不能再创建嵌套 run。
- 工具 `confirm_before_execute`（非采纳确认）仍同步执行 Gateway→TES，使用源 frame/turn id，丢弃第三返回值；Gateway 写 trace 时还未传真实 session。此入口需要明确的新作者动作运行归属与结果持久链，不能仅把 transcript 放进作者可见 TurnResult，或复活源 run 权限。采纳确认仍走 AdoptionWorkflow，不得混入此重构。
- 保留的现役约束：receipt lookup 先于 stale 校验；同 key 同 payload 回放、异 payload 拒绝；新 run 仍逐步经过 Orchestrator；源候选与修订候选并存，修订不自动采纳、不自动追加质量循环。`source_turn_ref`、action input/receipt、目标 artifact/finding refs 与实际执行 turn 必须可互相追溯。
- 持久化差异必须显式验收：修订 run 结果已通过 InteractionLifecycle 先持久后广播；工具确认目前是广播后 best-effort 写 Interaction，而且复用源 turn。一般 bounded run 也不能被测试擅自提升成 durable 来证明 canonical 可回查；需在后续设计明确 bounded 历史留存与 durable 执行恢复的边界。现有 durable-only AuthoringReplay 不可代签 bounded 修订恢复。
- 下一实现先冻结统一应用结果校验/会话保存及共享重试预算，再迁移对话修订、质量修订、工具确认。外部场景复用 `quality-revision-action-run-anchoring` / `p1-prose-revision-candidate` 并补实际请求历史与持久证据；原生验收前不标完成。此顺序服务原 CP4b，不减少其完整范围。

### CP4b 修订消费者开工检查

- **Contract**：VS-00L §16.7、既有 AuthoringTask/ToolResult 与 ADR-0020 修订不自动采纳契约。内部纯校验回调不进入数据/持久协议；共享 NativeToolExchange 唯一重试预算与 AuthoringSession 结果保存边界。
- **Invariant**：原作者/assistant/tool 字节与顺序保留；修订范围失败进入原 call 的失败结果；协议与应用纠错合计最多两次调用且受剩余预算限制；失败历史与实际计数不丢失；原候选保留、修订仍 tentative、无隐式采纳。
- **Boundary**：先改 novel_agent 的交换/creative adapter 与 novel_application 的 PendingArtifactWorkflow、ProseRevisionService、对应 flows/TES。domain 修订规则、采纳写库与前端产品代码保持现役语义；后续确认和 bounded 留存所需的 web/persistence 边界属于同一完整闭环的下一检查点，不能提前标完成。
- **Consumer**：真实对话候选/已采纳内容修订，以及 Channel 已建立的 prose_revision_from_findings run；不是另起 demo 或测试专用执行入口。
- **Proof**：公开工具入口验证协议错误→应用拒绝、应用拒绝→协议错误均只发生两次调用；每次 call 有原生结果，纠错不新增 user，不触发第二 Toolbox 派发。应用测试验证实际 run/IR、章节与候选范围、0/1/2 预算、失败/终局会话、来源版本与既有采纳字节不变量；然后全量门禁与 I1/I2/I3。
- **Acceptance Driver**：复用真实 Tauri 的 pending revision / quality-revision-action-run-anchoring 场景，外部 AX 输入或点击作者动作，核对请求、持久事实与可见候选；产品验收感知为 no。未覆盖的确认及 bounded 历史消费者继续列缺口；实模行为仍单列。
- **Exploration**：修订材料来自已经解析的真实目标/来源/版本与当前 run 观察；保持既有探索可达和 used_context_refs 约束，不添加默认知识 packet。纯校验回调不物化作品要素，拒绝结果不变成新事实。

### CP4b 修订交换审查与工具队列等待（2026-11-01）

- agent 侧首轮已接入原生应用校验和两次共享预算；worker 的 105 项聚焦测试由 leader 复跑通过。但审查尚未接受：非函数 validator 被直接忽略，正常 tool-result 回流丢失独有 `feedback.message`，失败分支重复重试决策，实际工具派发计数还需在派发点记录。leader 的纯本地注入探针 `artifacts/b71-resume/leader-revision-boundary-probe.exs/.log` 已复现前两项，退出 1；不涉及真实模型或作品写入。
- 返修和共享会话红测试已按同步派活规则提交，尚未执行。`dsh_status` 显示 bridge v2.1.0 为 active=2、running=0、queued=2；源码 `runDispatch` 只在 `wait=false` 注册 release，导致先前同步任务完成后槽位未归还。此为工具队列故障，不能记作 worker 正在实现或已完成。
- leader 已准备项目外桥的最小补丁及隔离 VM 红绿证据：`artifacts/b71-resume/bridge-review/sync-slot-release.patch`、`verification.log`，覆盖同步、异步、幂等复用、等待超时、队列唤醒与启动失败。真实 `/Users/loong/scripts/dsh-mcp/server.mjs` 未修改；按本机策略等待用户授权修复或自行修复/重连。不得重复派发绕过队列，也不自行扩大到全局工具维护。
- 应用消费者尚未接线，本检查点未闭环。两个待派任务幂等键分别为 `b71-revision-native-validation-review-fix-v1`、`b71-revision-session-red-tests-v1`；恢复后先核验真实队列/进程状态，再沿已有任务继续，不盲目重启。
- **恢复记录**：用户已授权备份并修复桥，原文件保存于 `/Users/loong/backup-manifest/config/dsh-mcp-server.mjs.bak-20261101-183220`；实际补丁与语法/VM 红绿验证见 `artifacts/b71-resume/bridge-review/{applied.json,applied-verification.log}`。用户随后重连 MCP；leader 核验修复后哈希 `1485305b…898ec2038`，桥 active/running/queued 全为 0。两个待派幂等键在持久 job 元数据中均无记录，预期产物不存在，旧调用属于失效 host generation，确认此前未启动后才沿原幂等键恢复请求。已完成的首轮实现/只读审计未重派；agent 返修独占 Mix，另一任务仅写 application 测试，不运行。

### CP4b 修订边界实施与审查（进行中）

- **agent 返修已复核**：leader 复跑 113 项聚焦测试通过；独立探针确认非法 validator 返回 error 且 Provider=0，独有纠正指引确实进入下一原生请求。重试决定已收敛，实际工具派发计数由 adapter 边界记录。两个真实同步 worker 完成后 dsh_status 回到 0/2、运行/排队均 0，桥的槽位释放获得运行验证。
- **共享会话边界已接线**：AuthoringSession 提供当前响应与 pending call 交集闭合、实际计数投影和真实 run/IR 请求绑定，AuthoringOperation 与 TES 已复用。leader 发现并退回修正 Domain/Common 同名 ToolRequest 错配及坏 IR 静默回退；正确消费 Common 契约后专项/真实消费者复跑 71 项通过。Pending 的新测试已先取得 23 tests/5 failures，5 项均为缺少 run/6，旧 18 项保持通过。
- **Pending 首轮未接受**：worker 报告 65 项聚焦、89 项关键 flow 回归通过，但实现通过本地 checkpoint 往返、过滤新增 scope/application_notice/checkpoint 和 fixture 预归一掩盖共享恢复差异，违背追加式历史。另有 runtime snapshot 覆盖新鲜 WorkSession 投影、把 stage_state 放进 TurnResult 的边界混用。不能以这些绿色结果标检查点完成；相关局部补偿必须删除。
- **根因实证**：`leader-canonical-recovery-probe.exs` / `leader-canonical-recovery-red.log` 使用正常 producer 的 fresh observation：结构化 refs 可恢复但三方投影中的当前 Chat 投影字节不同；字符串 refs 在 checkpoint restore 被拒绝。修复回到共享 IR/transcript/projection，要求三投影稳定、保留字符串和 raw arguments；业务 workflow 不负责历史规范化。
- **当前分工**：一个 worker 修共享恢复并独占 Mix；另一个只补 Pending 边界红测试，覆盖最后真实请求与返回 canonical 的完整前缀、无私有状态 TurnResult、新鲜只读状态不可被旧 snapshot 重开放。质量修订测试也在既有入口准备；任何 UI/实模/持久化后果未验证前仍按未闭环处理。

### CP4b 修订机制与作者出口收口（2026-11-02，局部验证完成）

- **共享恢复**：JSON 值在共享 producer/projection/restore 边界规范，opaque content/coverage 不再因键名被递归误解释；string/map refs 均能恢复，伪 ref 与越界 used_refs 继续拒绝。三种 Provider 投影覆盖 fresh/restore 严格等价，raw_arguments 与作者/正文字符串不重编码。leader 的两个独立红探针已转绿，并复跑 39 项核心/会话测试通过。
- **Pending 修订**：已删除 workflow 的历史过滤、局部 checkpoint 往返和 fixture 预归一。runtime snapshot 只供当前 run 历史；新读取的 WorkSession 投影独占只读与目标可用性，查询失败拒绝，旧投影不回退授权。内部状态只返回外层 flow 结果，不进入 TurnResult。leader 复跑 Pending/B28/Planning/真实 run 接线 68 项通过；新鲜度、完整请求前缀、schema→guard 两次上限及 private DTO 断言均成立。
- **质量发现修订**：真实 flow 接入 execute_revision/6 的 run/snapshot，四步机械流程保持；成功/失败留存同一 canonical 与实际 0/1/2 次 Provider 消耗。旧 /5 与 /6 共用单一执行/组装/trace 管线；flow 仅返回本步 delta，revision_result 只存 finalize 必需的 TurnResult。预算上限与 execution_counts 分开。/5、revise/3 有限外观仍待随确认入口统一退役，不作为已完成的真实运行入口。
- **作者出口**：恢复事件不再带 checkpoint_data，Channel 的 task DTO 只投影公开进度/状态/refs，旧持久事件同样剥离 private checkpoint；HTTP Provider activity 历史出口也补齐该边界，并保留 bool/null 与普通文本语义。DB 和内部恢复仍保留完整 canonical；未清空历史以换取测试通过。相关 service/controller/Channel 真实持久负例均通过。
- **全量局部验证**：`revision-private-backend-final.log` 为 **2694 tests / 0 failures**，compile warnings-as-errors、credo 通过；xref/arch、I3 3/3、I1 4/4、I2 3 cases/3 pairs、I-CACHE 七点 covered/enforced 已通过。前端 typecheck/lint/**661 tests** 通过；`revision-frontend-audit.log` 为 27 pass / 0 warn / 0 fail（含 Tauri 构建），设计追溯 19 pass。最终扫描 UI 门禁按 pending 记录；这些局部证据不替代新修订 UI 或实模。
- **验收登记纠偏**：既有 p1-prose-revision-candidate manifest 对齐真实四步机械流程、0 plan_drafted、正常场景 1 tool/1 Provider；错误的模型计划/2 次调用判据已移除。协议纠错两次的 B71 证据单列；原始历史结果不改写，manifest 229 scenarios / 2 drafts 校验通过。
- **原生 UI 仍待**：已有 AX B71 driver 尚未点击质量修订；规范 seed 只落大纲，必须由真实页面生成正文/发现再触发作者动作。Source/action/receipt/run/child turn 要联合关联，LLM JSONL 不能只靠 turn_id 区分源草稿与修订。旧原生 19/19、16/16 是此前检查点证据，不能代签这些新修订入口。
- **下一必做后果**：bounded canonical 目前仅在内存，缺私有持久载体；普通 step 的 run/events/checkpoint 跨表 best-effort，且发布时点需复核；AuthoringReplay 按 parent 最新 run 会混淆 source 与质量 child，turn_rev_* 需用持久 TurnResult 的真实 run_id 绑定。详见 `worker-bounded-transcript-persistence-inventory.md`。随后完成工具确认、实际能力/流式/压缩产品消费者、实模与 CP5；B71 继续 doing，不缩小原范围。
- **最终扫描未放行**：执行 `TASK_DONE_MANIFEST=artifacts/b71-resume/revision-gate/manifest.json bash scripts/ai_static_scan.sh --top 10`，退出 1；18 checks pass / 2 fail。Top10 实际 6 项：既有 gitleaks 4 项 false_positive、1 项 accepted_risk（处置台账未改），新增流程项为“修订 UI evidence required but not verified”，保持 pending/blocking=1；touched findings=0。未借用旧原生 summary、未标为风险接受或关闭。修复方向是补新修订原生场景及其计划内持久化证据，完成后重新生成 verified manifest 并复扫。详见 `artifacts/static-scan/{top10.md,disposition.md,report.json}` 与 `revision-static-scan.log`。

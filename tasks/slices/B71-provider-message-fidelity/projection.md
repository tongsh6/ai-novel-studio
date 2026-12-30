# B71 · 实际路由、原生输入与投影

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### 统一接续与源头重构（2026-11-04，当前）

- **作者补充原则（Accepted）**：项目尚未发布，不要求历史版本兼容；现役消费者迁移完成后，删除退役分支、适配外观和只保护退役行为的测试。历史证据保留只读，不等于运行时代码必须能读所有旧格式；不删除作者数据。架构与设计冲突先回到元原则、实际来源和官方行业资料裁定，不追加兜底形成双轨。UI 使用现有 Pencil 原型作为参考。
- **已独立验收的源头修正**：执行 Task 与订阅者都产生 DOWN，原通用订阅者分支抢先吞掉 Task 退出；恢复按 `current_task_ref` 的分派顺序，真实 kill Task 后进入失败，订阅者退出不影响执行。历史事件补拉从 Web 直读 Persistence 改为 Application 的 `AgentRunEventQuery`，Web 只解析 wire/投影作者安全字段。scope/since 由入口解析后内部信任，不重复 normalize；外部 run_id 和持久归属仍在读取边界判定。
- **该单元七问**：Contract = 既有 AgentEvent、`agent_events_since` 与 VS-00L §16.12–16.14；Invariant = monitor 按实际 owner 分派、历史只读/作用域归属、Web 不越层；Boundary = application/web（不改 domain/agent/persistence 行为）；Consumer = WorkspaceChannel 补拉和现役执行 owner；Proof = 真实 Task/订阅者退出、应用查询、真实 Channel，leader 独立 64+8 tests/0 failures，日志 `artifacts/b71-resume/integration-20261104/target-tests.log`；Acceptance Driver = 既有外部 Tauri 确认场景补当前源码事件证明，产品验收感知逻辑 no；Exploration = 不物化作品知识、不改模型输入。
- **下一项架构决策**：canonical IR 保持 provider-neutral；Gateway 解析实际 provider/model/purpose/route_hint 的唯一配置快照，在同一边界派生能力、选择原生投影并交给 adapter。撤销 RequestIR 内默认 Gateway 查询，以及执行时再次比对/补救构造侧 route 的双轨。Responses 直接消费自己的原生 items；工具调用原参数、call_id、Provider 私有回放材料不经 Chat 形态绕行。先完成真实消费者清单与契约修订，再分可验证单元实施。
- **当前验证**：全量后端 3079/0、I1/I2/I3、dev/test 强制零警告编译、xref/arch 通过（`artifacts/b71-resume/integration-full-20261104/`）；随后机械清理两处 Credo alias 建议及两个无消费者测试残留，22 项目标测试与 Channel 单测通过、Credo 无问题。前端 typecheck/lint/483 项测试通过，设计追溯 25/0，Tauri app+dmg 构建通过。记忆证据脚本补真实进程/端口观察后独立 16/16（0 skipped），四类显示名改读 SSOT，原正则拼接删除；mutation 76 killed/8 等价存活/0 uncovered，未加抑制。统一扫描和新 C12 原生页面证据仍待收口；完整 B71 继续 doing。


### 原生投影与流式链路的消费审计（2026-11-04）

- 消费清单：`artifacts/b71-resume/projection-consumer-inventory-20261104.md/json`（leader 已抽查 Gateway、NativeToolExchange、四类 adapter 与真实调用方）。三种 projector 中当前只有 ChatCompletions 有生产调用；另外两种不能用 golden 通过冒充生产贯通。`provider_projection_target` 与 `capability_profile` prompt 字段无生产读取者；运行时仅比较构造时写入的 route 身份。
- **新增源头事实**：OpenAI-compatible/DeepSeek/LMStudio/Anthropic 在 `tool_call_prompt?` 为 true 时强制走非流式。现役判断 `tool_choice=auto`、写作具名工具都落到此分支；已有 SSE tool-call 测试用 `tool_choice=none` 触发流式，只能证明 decoder，不能证明实际工具调用链。当前正文预览提取器位于非流式结果的分块物化处，不能据此声称真实 token 已到页面。后续需让工具选择与交付模式分别表达，按实际 SSE 推进状态。
- **R1 统一请求边界**：保留完整 canonical IR 到 Gateway；实际 provider/model/purpose/route_hint 只解析一次，能力与投影消费同一 state。IR 构造不查询配置，删除默认 route 元数据及下游身份二次补救。三类 adapter 各消费原生投影；系统身份、工具集合/选择、原始参数与私有回放材料在此边界不丢失。只用于旧投影测试的 prompt helper 随消费者迁移删除；设定盘点、章摘要和工具结果叙述三个仍在运行的文本消费者必须显式迁移，不能因旧形态直接删功能。
- **R2 同一流式生命周期**：工具调用不再隐式选择非流式。统一 existing HTTP cancellation/deadline/silence 生命周期，协议 decoder 分别累积 Chat/Anthropic/Responses 原始事件；工具参数在结束前只作增量事实，完成后归一；保留 call_id 与 raw_arguments。Responses item_id 与 call_id 分属不同用途，不混用。私有 reasoning 按真实 provider/model 绑定回放，不展示给作者。正文预览只来自实际正文数据，不能展示被截断/错误解码的转义内容冒充正文。
- **实施七问**：Contract = ADR-0033、VS-00L §6/§16.5/§19 与 ProviderRun/Event/Output；Invariant = canonical 唯一事实、实际 route 单源、原文/工具关联/usage/取消不丢失；Boundary = agent 投影/传输与 application 现役请求构造，domain/persistence 授权不变；Consumer = judgment、writer、evaluator、planner/mission 及三个文本消费者；Proof = 各真实 Gateway→HTTP 形状、按用途选模型、auto/具名工具流式分片/取消、私有回放、G1–G8 与全量/invariants；Acceptance Driver = 当前 Tauri 创作/确认场景外部驱动，捕获实际请求/SSE/页面/持久结果，产品验收感知 no；Exploration = 保留最小 Base、同批探索、下一实际请求观察与 used refs 绑定，不靠新增 packet 补漏。
- R1/R2 为既有 CP4b 的执行单元，不缩小原范围。交接/查询/证据质量单元已收口；R1 请求边界迁移按 VS-00L §19.1 开始，R2 尚未实现，均不标完成。

### R1 实际路由与原生输入迁移（2026-11-04，实现已落地、待独立验证）

- 基线 `107f3b99` 已推送，工作区在开工时干净；最终 Node 1090/1090、开工 `mix compile` exit 0。此前后端/不变量/静态扫描与原生缺口按后文保留，不把旧结果当成新实现验证。
- 设计按 VS-00L §19.1：`prepare_request` 返回 canonical IR，Gateway 按本次实际 route 判断能力，adapter 直接投影原生协议。删除默认 route 查询、双身份比对、Chat 中间层和测试专用 prompt 文本读取逻辑；后者随 Stub 移到 test/support，通过测试配置显式注册。真实直接文本调用仍需后续迁移，不能捏造 AgentRun。
- 分工：core `b8bd3a4e/c41e0224` 已局部交付；application/test-support 首阶段 `b137e722` 因重复工具逻辑和虚构 canonical 形状被取消，`d0ef67da` 交付了源码迁移、未执行测试。脚本 `2dff27f2/4b2effc8` 已完成接线与规则对账，并撤回了未经批准的共享历史样本。`8a577eb1` 初始快照源修复、`d6c4a968` 清理测试消费者并恢复必要的 Stub 模拟能力声明、`79f1957d` 迁移 Node 原生证据读侧。**上述改动均已并回当前工作区（未提交）；worker 局部报告不构成实现验证，leader 最终复核与 R1 后全量门禁尚未执行。**
- 补充消费者事实：`scripts/scenario_invariants/run_icache_prefix.exs` 使用 draft/revision/mission prompt helper 与 `Provider.prompt_text`。旧审计“仅测试-facing”不代表无人消费；helper 退役后此 driver 必须沿真实生产调用捕获 IR/实际投影，保持原案例、门槛与判据。不得删门禁、放宽判据或用测试包装层恢复旧桥。
- 证据读侧也属于本次真实消费者：`authoring_call_evidence` 当前要求 fixture 的 `provider_prompt/v1`，多个原生判据从 `messages.content/tool_calls` 读取；fixture 收到 IR 后须如实记录真实版本/来源，读侧按该格式解析。不能将重建的 Chat body 冒充 fixture 实际收到的请求，也不能靠旧 fixture 测试继续通过代签新格式。leader 源码审查留在 `artifacts/b71-resume/r1-leader-review-20261104/in-progress.json`，尚非完成证据。
- 其余冻结/探针脚本也需随 R1 核对：`scripts/b27_case_freeze.exs` 仍按 legacy prompt 形状读取捕获结果；本次仅把 `prompt_builder` 元数据改为 `request_for_production/2`，历史快照 JSON 按证据只读保留。R1 后其 `--check`/重冻路径尚未验证，属验收资产迁移缺口（B71 后续处理），不能以旧快照 PASS 代签 R1。**2026-11-06 作者裁决：已退役删除冻结器脚本，历史快照只读保留；需要时按 R1 形态重建（见 B27 任务文档）。**
- 当前 Pencil MCP `get_app_state` 返回 Transport closed，未读写 `.pen` 文件。原生系统提示仍等待作者处理，不绕过电脑控制工具对系统应用的限制。R1 不新增 UI 感知验收逻辑；Stub 相关前端退役分支与后续 R1/R2、G6/CP5 仍需逐项收口。
- **已独立复现的新证据**：真实路由/原生 body 新回归 10/10；纯投影 probe 另发现合法 system 角色在 Anthropic 被降为 user，`c41e0224` 已修并交付 305+7 项局部绿，leader 后续复核。真实 I-CACHE 独立输入失败：shared=16332、boundary=18379，日志 `artifacts/b71-resume/r1-leader-review-20261104/icache-actual-production.log`。旧 `prompt/2` 是不同顺序的 giant prompt helper，不是当前生产入口；不以共享历史替换样本。**初始快照已按 VS-00L §19.2 实现**：`JudgmentProtocol.transcript_for_production/2` 一次生成实际 scope，经 `AuthoringTranscript.new(initial_scope:)` 按 `application_base → initial scope_update → user` 构造；新增 `apps/novel_application/test/novel_application/judgment_initial_snapshot_test.exs` 与 `apps/novel_agent/test/novel_agent/provider/native_boundary_r1_test.exs`（均在工作区、未提交、未运行）。真实 I-CACHE 独立输入的重测证据尚未记录，不得用旧红例或共享历史样本代签通过。
- **初始快照单元七问**：Contract = VS-00L §19.2、VS-00I §4.2 与既有 I-ART-2/10/13/14；Invariant = 首次快照按稳定 Base/实际 scope/作者原话建立，已有历史只追加且字节不变；Boundary = application 的 JudgmentProtocol / AuthoringTranscript，不改 domain/persistence/adapter 投影顺序；Consumer = 首个真实判断请求及其后续恢复；Proof = 原 I-CACHE 独立输入红例、Gateway 捕获/三类投影、原作者与来源、重复构造幂等、续行严格前缀和 JSON 恢复一致；Acceptance Driver = 既有真实 Tauri 创作/确认链，产品验收感知 no；Exploration = 仅重置首次组装职责，不增加或复制材料/packet，观察与 used refs 原绑定保持。


- **2026-11-04/05 R1 收口（实现 + 确定性门禁；已提交，不代签页面/实模）**：统一请求边界本轮完成并独立验证——
  - `RequestIR.prepare_request/2` 只选本次工具与 `tool_choice`；Gateway 按实际 route 单次解析并派生能力；Chat/Anthropic/Responses 三类 adapter 直接消费原生投影（Responses function_call 只认 `call_id`，`item.id` 不再冒充工具身份）。
  - 三个直接文本消费者（章摘要 `ChapterSummaryGenerator`、设定盘点 `FactInventoryService`、工具结果叙述 `Planner.narrate_tool_result/3`）经 `RequestIR.text_operation/1` 迁移（真实操作 profile + `application_base`，不伪造 run/session 或作者消息）。
  - 删除：`to_provider_prompt/2`、`Provider.normalize_messages/2`、`SystemIdentity.inject/1`、`put_openai_tools/2`、adapter/Gateway legacy prompt 分支、`finite_mode legacy_prompt/legacy_json_content` 万能覆盖、IR `provider_session`、IR `system.identity_ref` 假标签；`Real`/`ProseQualityEvaluator` 不可达的纯文本 JSON fallback 一并删除。
  - 身份真源：IR `system.identity_ref == SystemIdentity.identity_ref()`；transcript/checkpoint 只持久化 run 级规则（instructions/run_role），旧检查点恢复不再因身份版本变化失败。
  - 门禁（独立测试库）：后端全量 **3085 tests / 0 failures**（9 app；e2e 1/0）、`compile --warnings-as-errors` dev/test 0、`credo --strict` no issues、`xref` 无环、`arch_check` 通过、`module-size` 通过、**I1 4/4、I2 3 pairs / 0 violations、I3 3/3、N-NARR PASS、I-CACHE 4/4 行 covered+enforced**；前端 typecheck/lint/**486 tests**/audit/design-trace 全绿；统一静态扫描 **19 passed / 2 failed**（唯一两项为如实登记项：gitleaks 6 项既有处置；UI 改动需新 Tauri 页面证据而原生批次受 macOS 系统提示阻塞 → task-done manifest pending，不伪造）。
  - 未获证（不得代签）：真实模型语义/缓存/usage、R1 后真实 Tauri 页面证据、Responses SSE（R2）、G6、CP5。

### 多窗口事件分发的真实重复复现（2026-11-04，待源头重构）

- `artifacts/b71-resume/event-delivery-source-probe-20261104/` 的公共服务与两个真实 Channel 探针证明：同 caller 启动 default sink 后重连，持久 `event_id` 只一份但接收两次；重复 attach 的 monitor 数为 0→1→2→3，sink map 始终仅一项。初版双 Channel 只证明 topic 重复广播；leader 指正后，新 `transport_probe.exs` 删除 forwarder 的 topic 订阅，实收 Phoenix.Socket.Message：同一事件 A/B 两个 transport 各 2 份、Broadcast 计数 0（`result-transport.json`）。这是 Channel→NoopSerializer→transport_pid 证据，不是生产网络或 GUI 证据。探针退出后测试事务行数归零，未改产品或旧批次。
- **根因**：runtime 同时向 default 和 dynamic sinks 发布；每个 Channel 又向整个 workspace broadcast，形成两次扩散。不是前端去重不足，不以丢弃相同 event_id、增加去重缓存或捕获异常遮盖。
- **源头方案**：应用层持有单一按 work/session 分发的事件订阅边界；Channel 只在 join 时订阅一次，将收到的 run 事件/该事件派生的快照和结果 push 到自身连接。运行 owner 只发布一次，不持有窗口回调或 subscriber monitor。删除 default/dynamic 两套 sink、attach/reconnect 中的窗口注册和相应退役测试；重连只恢复事实，订阅生命周期归 Channel 进程，进程退出自动清理。沿实际 scope 保留 work-wide 与 session 订阅，不靠消息时间或文本猜归属。
- **七问**：Contract = AgentEvent/运行事实提交、既有多窗口与重连语义；Invariant = 每个订阅连接每事件一份、一个窗口退出不影响运行和其它窗口、scope 不跨作品/会话；Boundary = application 事件发布与 Web 消费，domain/agent/持久化事实不变；Consumer = 当前 WorkspaceChannel；Proof = 将上述两个真实复现转为回归，加跨 scope、订阅者退出、首事件/重连快照与最终结果测试；Acceptance Driver = 真实 Tauri 确认与重连场景，C12 实时同源判据，产品验收感知 no；Exploration = 不涉及作品知识新增或模型供给变化。
- **实施中**：首阶段 worker `af4b3a9e` 已做出新分发路径，同一双 transport 探针各收 1 份（旧路径各 2 份）；leader 因测试门面不符合退役原则而停止该作业，保留其中间证据。`408d61e8` 已删除 TestAgentRunService 门面并完成真实服务/push 消费迁移，完整后端 3085/0；旧不变量 driver 还在用退役 callback，leader 终止长等待后由 `0f102c21` 完成真实订阅迁移，I3 Layer-A/B、I1、I2、N-NARR 全通过且无 owner timeout。最终证据为 `scoped-events-final-20261104/` 与 `invariant-event-consumers-20261104/`。`517d00a9` 修复 Task DOWN 被吞的独立问题，不据此关闭整项多窗口语义。最终统一扫描与原生回归在新结构上执行，再推进 R1/R2。


### 确认验收职责重构（2026-11-04，局部验收完成、原生未闭环）

- C12 实时启动事件判据先由现役确认 evaluator 接入，31 项正反例通过；leader 又移除无依据的 tool_started 数量上限、DB 重复主键/null 行保护。多个合法工具启动按各自 event_id/sequence 验证，不补造事件。
- 独立质量门发现不能继续拼接：`evaluateConfirmation` 已有 CC457/CRAP6830.6，新 `childLiveStartupEvents` CC25/CRAP25.4。日志 `artifacts/b71-resume/integration-20261104/confirmation-evidence-crapper.log`。该失败如实保留，不能以测试通过或拆几个无语义包装函数代替结构收敛。
- 首阶段 `b92f1387` 已按作者动作事实、执行与字节因果、外部观察/清理、实时事件四类实际职责拆分；leader 发现缺测被转为0的反例后停止该作业。`7e07b522` 已完成纯 evaluator/外部 I/O 分离及计数语义修正；`775a9e90` 又把来源唯一收敛到持久 Interaction，wire 只作可选摘要一致性核对；主模块只负责读取/组装/报告。沿真实 wire/DB/checkpoint 一次组装事实，各判据不重复兜底；所有模块都有现役 consumer 和 README 索引。不改产品输入/原生驱动，不改 C1–C12 判据，不回写旧批次。阶段证据 `artifacts/b71-resume/confirmation-evidence-refactor-20261104/`，最终报告 `artifacts/b71-resume/confirmation-evidence-final-20261104/`。
- 本单是既有 §16.14 的外部证据工程，不新增产品能力；Invariant 为来源精确、缺证据不通过、结果不由模型目录或时间关系推断；Consumer 为现役原生确认批次；Proof 为既有/新增行为用例、旧新完整结果对账和质量门；Acceptance Driver 仍为真实 Tauri 确认/拒绝入口；产品验收感知 no；Exploration 不适用（只读证据，不提供模型作品知识）。
- 应用/Web 事件订阅与 Node 判据均已完成实现及独立局部验收，按 `05340350` / `44062abe` 分开提交；驱动失败收口与依赖修正另为 `01461fce`。源码未因原生启动失败被放宽，当前 UI 证据继续 pending；未完成项不签 done。

- **R1/R2 输出侧复核补充**：原始审计 `artifacts/b71-resume/native-output-fidelity-audit-20261104.md/json`，leader裁定 `leader-native-output-audit-review-20261104.json`。需连同 Result/IR 的有序块、停止原因、私有状态与真实工具流式一起设计，正文预览目前仅 Stub/test 伪分块可达。审计中“Anthropic input仍为字符串”被前置 parse_arguments 调用链证伪，不修不存在的问题；无非法UTF-8 producer证据不加防御；usage已有独立ProviderRun事实，不为了IR形式完整制造第二真源；Execution.result_fn有真实消费者，不当作历史兼容一刀切删除。

- **验收重构的独立反例与修复**：leader 用完整 evaluator 复现 `duplicate.delta={}` / 缺 `llm_calls` 的 delta、`restore.restart_delta={}` 被判 C5/C10=true。源头是通用 field 把缺字段变 null 后再 Number(null)=0；已保存 `artifacts/b71-resume/confirmation-evidence-refactor-20261104/leader-incomplete-observations.json`。已去除缺测→0强制转换，完整 evaluator 独立复验中缺字段/null/空对象均为 C5/C10=false，只有四个实测数字0才通过（`confirmation-evidence-final-20261104/leader-incomplete-observations-after.json`）。有效七场景和两份历史真实批次计算结果保持；57项目标回归通过，C1相关7个mutation全部被杀，原isDefined伪等价已随多来源选择代码退役。后续10项合成完整批次测试经公开verify入口真实读写临时SQLite与报告，9个原未覆盖I/O mutation全部覆盖（8 killed、1合法输入下等价）；不以合成批次代签真实页面。


### 2026-11-04 当前整合验证与原生启动受阻

- **独立验证**：leader 新库运行 app 68 + Web 19 = 87 项全部通过（`artifacts/b71-resume/leader-scoped-final-20261104/tests.log`）；完整后端 3085/0；I1 4/4、I2 3 pairs disjoint、I3 A/B 各3/3、N-NARR通过。四个driver仅迁移事件订阅/收集，102个非接线函数、规则hash、case/阈值/timeout保持不变，不属于修改规则绕过门禁。
- **脚本**：全脚本串行 1077/1077、0 skipped。首次3项失败由 revision 正例仍写退役 Why 文案引起，已直接消费前端 `TRACE` copy 真源，未改扫描器或泄漏负例。运行时测试兼容门面已删除，只有真实订阅者观察辅助。
- **代码清理**：14 个 Elixir 文件仅格式化，去位置 AST 全部相同；全仓格式检查通过。已提交 checkpoint `517d00a9`、`5a967e58`、`95346e15`、`3beeafd7`、`07ae81bf`、`07285ded`；事件总线、确认证据与驱动修复已分别提交为 `05340350`、`44062abe`、`01461fce`；所有提交都明确保留当前 UI 未闭环状态。
- **原生 01**：`cp4b-scoped-confirm-01` 在创建应用前被 Vite 5769 占用拦截，0输入/0Provider。实际原生路径嵌入前端，从不启动 Vite；已从启动依赖源头将此检查限定到需要 Vite 的 dev 路径，未添加忽略开关或退出码豁免。旧目录保留。
- **原生 02**：`cp4b-scoped-confirm-02` 已构建并启动真实隔离 app，但激活失败：`activation_unconfirmed`，前台为 `com.apple.UserNotificationCenter`；ax_trusted/post_access 均为 true。用户消息、ProviderRun、AgentRun 均为0；cleanup remaining=[]、4657/4661/5779已释放，生产源码指纹未变。原始 driver 输入事件先报激活失败，监督器125秒后记 `driver_idle_timeout`，两种事实均保留，来源复核 `leader-scoped-final-20261104/native-02-independent-review.json`。
- **外部阻塞**：电脑控制工具明确禁止访问 UserNotificationCenter，未读到提示内容、不猜测类型、不绕过；已请作者手动查看并处理，等待状态回复。原生 C1–C12 与当前最终源码页面验收仍未闭环，不复用历史 PASS。
- **驱动源头修复**：六个 B71 journey 统一通过 `NativeScenarioHarness.runJourney`，失败立即复用现有被动 fail 取证并保留原始 reason，避免只打印异常后等待监督器 idle timeout。确认计数读取也删除 SQL 错误→0 的伪造兜底；不改变输入归属门槛、超时或重试。17项目标/76项相关测试通过，leader独立复验通过；`native-failure-boundary-20261104/` 保存红绿与范围。
- 以上为真实过程与局部证据，完整B71继续doing；后续仍是当前原生闭环、R1/R2原生请求/输出/流式完整性、G6实模压缩后请求与CP5。


### 2026-11-04 统一扫描闭环与当前恢复入口

- 命令：`bash scripts/ai_static_scan.sh --top 10`（本次以 `MIX_ENV=test` 和独立 `NOVEL_TEST_DB_DIR` 运行；dev `mix compile --warnings-as-errors` 另行通过）。原报告副本：`artifacts/b71-resume/leader-scoped-final-20261104/static-scan/results/`。
- 结果：21 项，19 passed / 2 failed；7 个 Top findings（不足10项），blocking=1。已修掉本轮早期 Credo alias、NEXT 非标准第四节和记忆详情动态正则/重复映射问题；Semgrep、编译、xref、arch、全部五类不变量、前端检查等通过。
- 剩余6条 gitleaks：5条既有 false_positive（确认测试历史fixture、B65握手nonce、B63文档、E10 spec ID、Pencil fileToken）+1条既有 accepted_risk（ProjectGod历史线）；不重写历史、不关闭扫描器、不新增抑制。唯一 pending/blocking 是真实 UI evidence 未 verified，原因见原生02系统提示阻挡；未把本地绿或历史PASS冒充当前页面证明。
- 原生输入前置恢复：先等作者处理系统提示；当前 `UserNotificationCenter` 内容不可由电脑控制工具访问，禁止换渠道绕过。收到状态后再检查本批真实启动资源，另开预注册新目录；旧01/02、原始错误、零调用与清理证据不回写。新驱动已即时保留原始失败，不再靠延长等待或重试遮盖。
- 当前业务源码与验收重构可 review；B71保持doing。后续 R1/R2 的三条非IR现役操作 owner/source 清单由只读作业 `87dd58b8-0792-4c84-9f55-effb98cdc512` 汇总至 `artifacts/b71-resume/r1-operation-ownership-audit-20261104.md/json`，用于判断真实AgentRun与后台派生操作边界，不伪造run_id或作者原话。

- **批次 I/O 最后补证**：`confirmation-batch-io-tests-20261104/` 的10项新测试由leader独立复验通过；57项纯判据与相关脚本合计153项通过。正例实际生成并回读summary/checks/ws frames；缺实时child启动、缺日志/截图/快照/DB表等反例不能写PASS。OS进程/端口边界明确mock，未启动GUI；当前系统提示阻挡仍未解决。源码全脚本1080/1080（补测前完整集合）及新增10项分别已验证，当前UI仍pending。

### Anthropic 相邻 role 客户端合并退役（2026-11-06 作者裁决 A）

- **裁决**：作者 2026-11-06 明确选择 **A**——删除客户端 `merge_adjacent_roles/1`，恢复三投影统一严格前缀；不采用「保留合并 + 契约登记例外」。
- **依据**：官方 Create a Message 文档明确 "Consecutive `user` or `assistant` turns in your request will be combined into a single turn"；客户端合并不是 API 硬约束。原合并由 B71 CP2（`3ff43467`）基于对「模型训练于交替 turn」的过度解读所加，属迁移期保守预处理而非 provider 验证结论。
- **实现**：`AnthropicMessages.project/2` 改为 1:1 投影并删除 `merge_adjacent_roles/1`；`request_ir_test` 的 G7 对三投影统一使用严格前缀断言，并新增「连续 user 保留独立条目 + 作者独立消息字节不变 + 追加 scope 为新条目」专项测试；`anthropic_test` 与 `native_boundary_r1_test` 的合并形态断言改为 1:1 形态；VS-00L §6.2 登记「客户端不合并相邻 role」。
- **验证**：`mix compile --warnings-as-errors`、全量后端测试、credo/xref/arch/module-size、`mix format`；不变量 I3/I1/I2/N-NARR/I-CACHE 复跑。真实 Anthropic 请求的服务端合并/缓存行为仍为**待实模验证**（当前无凭证窗口，不代签）。
- **未闭环**：I-CACHE driver 的固定序列化仍只度量 Chat Completions 投影；Anthropic/Responses 的严格前缀由 G7 投影测试覆盖，I-CACHE 多投影扩展随 R2/实模验收处理。

### 有限模式持久事实（2026-11-06 作者裁决 D）

- **裁决**：作者 2026-11-06 选择 **D**——有限模式写入 `ProviderRun.metadata.finite_mode`，并新增 `provider_runs.finite_mode_name` 可查询独立列；验收读侧报告受限模式。**不**扩展 `DecisionTrace`。
- **依据**：VS-00L §6.4「有限模式必须写入 IR `projection.finite_mode`、trace 与验收报告；不得用有限模式冒充 CP3–CP4 的完整场景」。此前 `finite_mode` 只存在于 IR 私有内容与内存判门，`ProviderRun.metadata` 只写 `system_identity_ref`/`tool_constancy`，验收读侧不读该事实。
- **实现**：Gateway 把 `ir.projection.finite_mode` 传入执行 ctx；`AdapterExecution.run_metadata/1` 在非 nil 时写入 `finite_mode`（完整模式不写键）；`ProviderRunLog` 提取 `finite_mode_name` 列（迁移 `20261106000001`，可空 + 索引）并落 `metadata.finite_mode`；`safe_value/1` 保留 boolean（修复 `false → "false"` 失真）；`authoring_call_evidence` 返回 `finite_modes.restricted`/`complete_count` 报告（**不改变既有 PASS 判据**）。
- **验证**：新增 persistence 2 例（落列 + metadata + boolean 保真 / 无有限模式不写列）、agent 1 例（Gateway IR → run.metadata，完整模式不写键）、Node 读侧 2 例；`mix compile --warnings-as-errors`、全量后端、credo/xref/arch/module-size/format、I1/I2/I3/N-NARR/I-CACHE 复跑。
- **边界**：`ProviderEvent` 事件层暂不加入该字段（`started` 事件 `visibility=:author`，加字段或插事件会改变作者可见事件面与序列）；「完整模式 = PASS 必要条件」未启用，待后续批次单独裁决、旧证据不回溯。

### system 规则/版本落地（2026-11-06 作者裁决 A）

- **裁决**：作者 2026-11-06 选择 **A**——角色规则/输出协议进入 canonical `IR.system.instructions`，`application_base` 只留应用数据声明；`constitution_version`/`output_protocol_version` 结构化落地。`output_schema_ref` 暂无统一真源，保留字段不写入。
- **实现**：`RequestIR.system_envelope/1` 扩展 `instructions`/`constitution_version`/`output_protocol_version`；投影 `system_text/1` 渲染「身份 + 版本行 + 规则」；`RequestIR.application_base_text/0` 提供统一应用声明；判断（`JudgmentProtocol`）、使命/计划（`AuthoringOperation` spec `system_versions`）、创作/评审（`Operation` 路径）与三个文本消费者（章摘要/设定盘点/工具结果叙述）均把规则移入 system；`AuthoringTranscript` 持久化 run 级规则与版本字段（不持久化身份）。
- **验证**：agent 522/0、application 1349/0；编译/credo/xref/arch/module-size/format、I1/I2/I3/N-NARR/I-CACHE 复跑。
- **边界**：真实模型行为（规则位置对遵循度/缓存收益的影响）未做对照实验，不代签；`output_schema_ref` 待有统一 schema 真源时再落地。

### 依赖图下沉与测试 helper 迁移（裁决 4 C，2026-11-06 已实施）

- **目标**：把 `RequestIR`/Provider 纯契约下沉到 `novel_common`，使 `novel_test` 可承载跨 app 通用测试 helper（`TestRequestIR`/`TestProviderPrompt`），消除 `novel_agent/test/support` 被 application 测试跨 app 引用。
- **现状（2026-11-06 分析）**：`NovelAgent.Provider.RequestIR` 77 文件引用、`Projection` 31、`SystemIdentity` 13、`CapabilityProfile` 5、`Compaction` 3；`novel_test` 当前依赖 `novel_agent`（`ProviderHelpers` 无消费者，可删）；`TestRequestIR`/`TestProviderPrompt` 跨 app 引用约 145 处（agent 自身测试 100 处 + application 45 处）。
- **阶段（每阶段独立 commit + 全量门禁）**：
  1. 下沉 `RequestIR` 族（`RequestIR`、`SystemEnvelope`、`Projection` + 三 projector、`Compaction`、`SystemIdentity`、`CapabilityProfile`）到 `novel_common`；全仓引用改名；全量测试。
  2. `novel_test` 去掉 `novel_agent` 依赖（删除无消费者的 `ProviderHelpers`）；`novel_agent`/`novel_application`/`novel_web` 测试依赖 `novel_test`；迁移 `TestRequestIR`/`TestProviderPrompt` 到 `novel_test` 并更新引用；`SliceVerify`/`Stub` 等 agent 行为替身保留（依赖 agent 内部实现，不迁）。
  3. `scripts/arch_check.exs`/AGENTS 架构表更新、README/索引登记、最终门禁。
- **验收**：application/web 测试不再直接引用 `novel_agent/test/support`（SliceVerify 等行为替身除外）；全量测试与全部门禁绿；`novel_test` 仍不依赖生产代码之外的 app（生产依赖保持 `novel_agent` 不反向依赖 `novel_test`）。
- **状态（2026-11-06 首轮实施；2026-11-07 按作者 A1 裁决定稿）**：**done**。
  1. **首轮（按架构审核先修正两处边界）**：`Projection`/`CapabilityProfile` 先留 `novel_agent`、`Operation` 补下沉、投影改名 `NovelAgent.Provider.Projection`；提交 `29464e60`/`e6c97020`/`3e64e3b1`/`8628411d`，并清理既有严格门禁红（`b125989c`）、登记文档（`7af7c904`）。
  2. **A1 定稿（2026-11-07 作者裁决：按裁决 4 C 原计划恢复统一归属）**：`Projection`（+`ChatCompletions`/`AnthropicMessages`/`ResponsesAPI`）与 `CapabilityProfile` 一并下沉 `novel_common`（`NovelCommon.RequestIR.Projection*`、`NovelCommon.CapabilityProfile`）；`RequestIR.rejection_message/1` 回迁 canonical IR；投影断言测试迁 `novel_common/test`；执行边界只保留实际路由选择、传输发送与运行时监督。ADR-0033 §6、VS-00L §17/§19/§16.15、AGENTS/guardrails/README 已同步修订。提交 `776e3641`。
- **提交（可 review 粒度）**：`29464e60` 工具查询/拒绝文案归位与 `json_value` 单一实现；`e6c97020` RequestIR 契约族下沉 + 测试迁移 + module-size 基线；`3e64e3b1` novel_test 去 agent 依赖与 helper 迁移；`8628411d` arch_check 四类边界规则 + 白名单 + 索引；`b125989c` 既有严格门禁修复；`7af7c904` 文档登记；`776e3641` A1 补充下沉（投影与能力事实入 common）。
- **验收**：application/web 测试不再引用 agent test/support 的请求契约 helper（仅白名单内 `Stub`/`SliceVerify`）；`novel_test` 只依赖 `novel_common`；`NovelAgent.Provider.Projection`/`NovelAgent.Provider.CapabilityProfile`/旧 `RequestIR.Projection` 命名空间全仓 0 引用；wire 与持久化字段未变；全量门禁与不变量见最终报告。真实模型、真实页面、R2/SSE、G6 与 CP5 不代签。

### R2 CP0 盘点（2026-11-07，下一步主线）

- **Contract**：VS-00L §6.3（Responses 投影矩阵）、§16.15（SSE 工具调用无损/Responses 传输）、§17 状态表「Responses SSE 仍开放」；R2 语义冻结于本文档 §「R2 同一流式生命周期」（工具调用不再隐式选择非流式；三 wire decoder 分别累积原始事件；工具参数结束前只作增量事实、完成后归一；保留 call_id/raw_arguments；Respondes item_id 与 call_id 分属不同用途；私有 reasoning 按 provider/model 绑定回放、不展示作者；正文预览只来自真实正文数据）。
- **现状盘点（只读）**：`openai_compatible.ex` 的 Responses wire 只有真实非流式传输——`responses_request_body/3` 显式 `stream: false`（:443-449）、`execute_responses/6` 走非流式超时（:330-345）、`capabilities/2` 中 `streaming: wire_api == :chat_completions`（:195）；`openai_compatible_stream.ex` 已有 Chat SSE 解析与 tool_calls delta 累积（:318 起），可作为 Responses 事件累积的参考实现；`openai_responses_wire_test.exs:249` 现有「Responses wire 的 streaming 能力如实为 false」反例，R2 需改为正例并保留非流式/缺能力拒绝反例；`config/` 无生产 `wire_api` 配置（默认 chat_completions），翻正 streaming 只影响显式配置 responses 的 route；I-CACHE driver 目前只度量 `projection_target(state)`（默认 chat），需扩展三投影。
- **分解（建议）**：
  1. **R2-1 契约/判据冻结**：Responses SSE 事件→ProviderEvent/text delta/tool delta/usage/finish 映射；`streaming: true` 的翻正条件与门禁判据；「item_id ≠ call_id」的绑定规则与反例。
  2. **R2-2 Responses SSE 实现**：`stream: true` 请求；解析 `response.output_text.delta`、`response.function_call_arguments.delta/.done`、`response.output_item.added/.done`、`response.completed`、error 事件；工具参数增量保留原字节、完成时归一；usage 取 completed 事件；与 Chat/Anthropic 共用同一 AdapterExecution 事件流。
  3. **R2-3 流式生命周期统一**：三 wire 共用 HTTP cancellation/deadline/silence 语义；终止事件、错误分类、取消路径不伪造成功。
  4. **R2-4 能力与路由**：Responses route 声明的 streaming 翻正并通过完整 AgentRun 能力门；旧「Responses SSE 未实现时拒绝路由」反例迁移为「adapter 未声明时拒绝」；finite_mode 语义不变。
  5. **R2-5 I-CACHE 多投影**：driver 覆盖 Chat/Anthropic/Responses 三投影的严格前缀（含工具参数原字节），保留既有 Chat 判据不放松。
  6. **R2-6 证据分层**：确定性单测/集成测试 + 全量门禁；真实模型/真实页面另证，不代签 CP4b-2/CP5。
- **Boundary**：改动限于 `novel_agent`（openai_compatible stream 分支、AdapterExecution/Gateway 事件）与 `scripts/scenario_invariants`（I-CACHE 扩展）；common 的 IR/投影契约不变（Responses 投影已存在，stream 字段由 adapter 决定）；不新增产品验收感知逻辑（Acceptance Driver 仍为既有真实 Tauri 场景）。
- **风险**：Responses SSE 真实事件名/顺序需以官方文档为准（实现前用 web 查证并记录来源）；离线实现需 fake SSE 帧契约测试，避免「假流式」（final-only 伪装）；翻正能力声明前必须保证 decoder 对截断/错误帧 fail-closed。
- **待作者裁决**：① R2 done 判据为「确定性机制 + 门禁通过」还是必须等实模窗口；② I-CACHE 是否扩展为三投影强制门禁；③ R2 后 responses wire 是否允许生产默认启用（当前无默认，建议保持显式配置）；④ 真实流式正文预览 UI 是否纳入 R2（建议独立后续项，不缩小 R2 但也不在本批伪造页面证据）。

### R2 实施记录（2026-11-07，确定性机制层完成）

- **范围**：§R2 CP0 六步全部落地——统一流式生命周期 + Responses SSE + 工具调用不再隐式非流式 + 能力翻正 + I-CACHE 三投影 + 证据分层。**不代签**实模、真实页面流式正文预览、G6、CP5。
- **实现落点（`novel_agent` 执行边界）**：
  - `NovelAgent.Provider.SSEStream`：三 wire 共用的流式骨架——取消（token 取消即 halt + `materialize_cancelled`）、最长 wire 静默窗口、显式配置的总时长兜底、SSE 帧分割/data 提取/JSON 失败标记、ProviderEvent chunk 与作者叙事增量、终止物化分流；`SSEStream.Result` 承载成功/失败判定与错误分类/超时诊断/日志。
  - `SSEStream.ChatDecoder` / `AnthropicDecoder` / `ResponsesDecoder`：各 wire 原始事件累积。Chat/Anthropic 由既有实现迁移（行为不变，含工具 index/partial_json 累积与 usage）；Responses 新增（output_text delta、function_call_arguments delta/done、output_item added/done、completed/incomplete/failed/error）。
  - `NovelAgent.Provider.ResponsesWire`：Responses output 单一解析（非流式与流式共用）——正文只取 `message.content[].output_text`；工具身份只认 `call_id`（`item.id` 是 provider 私有输出标识，不混用）；`raw_arguments` 保原字节；usage 取 `input_tokens/output_tokens` 与 cached 明细。
  - `ResponsesStream`（Responses SSE 入口）；`OpenAICompatibleStream`/`AnthropicStream` 收敛为 decoder 绑定薄封装（不再各自复制生命周期）。
  - `openai_compatible.ex`：`execute/5` 的 Responses wire 改 `stream: true`（`responses_request_body/4` 参数化；`complete/4` 保留 final-only 非流式）；`capabilities/2` 对 Chat/Responses 均声明 `streaming: true`。
  - 工具调用统一流式：删除 `OpenAICompatible`/`DeepSeek`/`LMStudio`/`Anthropic` 的 `execute_tool_call` 非流式分支；工具参数在流内只作增量事实，结束时归一为 canonical `Result.tool_calls`（call_id/raw_arguments）。
  - 私有推理：Chat decoder 累积供应商私有 `reasoning_content` 增量，DeepSeek adapter 经 `provider_state_fun` 绑定成 provider_state（仅同 provider/model 回放）；正文与作者可见事件不携带。
- **关键判据**：Responses 流必须以 `response.completed`/`response.incomplete` 正常终止，缺失即 `:parse` fail-closed（截断流不得把半截增量冒充完整响应）；`response.failed`/`error` 不产生成功结果；三 wire 的取消/静默/总时长/错误分类语义统一；`item_id` 与 `call_id` 不混用。
- **证据（确定性层）**：`novel_agent` 498/0（新增 `responses_stream_test.exs` 7 例覆盖 failed/截断/incomplete/工具增量/取消/chunk；更新 `native_boundary_r1_test`/`strata_test`/`anthropic_test`/`lm_studio_test`/`deep_seek_test`/`gateway_test`/`openai_responses_wire_test` 为 SSE 语义）；`mix compile --warnings-as-errors`、credo `--strict` no issues、format、xref 无环、arch_check、module-size 通过；I3 4/4、I1 4/4、I2 3 pairs/0 violations、N-NARR PASS、I-CACHE 全 enforce=true（新增三投影行：chat 18420/29704、anthropic 18482/23517、responses 18532/23649，均覆盖 L0–L2 边界；CI `run_icache_prefix.exs` step 已自动强制）；全量后端/前端回归见最终报告。
- **边界**：改动限于 `novel_agent`（传输/流式解析/能力声明）与 `scripts/scenario_invariants`（I-CACHE 扩展）；canonical IR、三投影字节、ProviderRun 持久字段与作者可见面均无变化；未新增产品验收感知逻辑。
- **未闭环/待裁决**：① R2 done 判据——本轮按「确定性机制 + 全量门禁 + 不变量」收口，实模窗口（真实 Responses 流事件顺序/usage/失败重试）另证；② I-CACHE 三投影已随既有 CI step enforce，是否升级为 `mix check` 本地强制待作者裁决；③ 生产默认 wire 保持显式配置（本轮未把 responses 设为默认）；④ 真实流式正文预览 UI 仍在 R2 之外（建议独立后续项，本轮不伪造页面证据）。

### R2 后续 checkpoint：真实流式正文预览 UI（2026-11-07 作者裁决 B：纳入 R2）

- **背景**：R2 机制层已让三 wire 产出真实正文增量事件（`ProviderEvent` chunk，来源为 decoder 的 text delta），但前端流式正文预览尚未实现。作者 2026-11-07 裁决把该 UI 纳入 R2 后续 checkpoint，即 R2 的「正文预览只来自真实正文数据」要求在页面层闭环。
- **范围（本 checkpoint 冻结，开工前须逐项核对）**：
  1. **消费通路**：确认前端已有/需要真实事件通路（Channel 推送 ProviderEvent 或等价现有投影）；禁止新建平行旁路或让产品感知验收。
  2. **展示边界**：预览字节只来自真实正文增量（Chat/Anthropic/Responses 的 text delta chunk）；工具参数增量、私有 reasoning、provider 原始事件不进入作者可见预览；取消/错误/截断（Responses 缺 completed）时预览不得冒充成功正文。
  3. **一致性**：预览内容与最终 `Result.content`/TurnResult 正文的差异须可解释（流内增量 vs done 事实），不得拼接/转义改写字节（I1/I3 同源约束）。
  4. **页面证据**：外部自动化驱动真实页面（Tauri 窗口）+ 显式注入的流式 test-support provider 或真实模型窗口；证据含页面截图、事件序列、最终 Result 一致性。
- **依赖**：R2-6 页面层窗口；若用 test-support 流式替身，必须经测试/脚本显式注入（遵守场景化验收红线），不得注册进生产 runtime。
- **状态（2026-11-07，机制层 + 确定性页面证据闭环）**：**done（确定性层）**。
  - **机制层**：盘点发现前端渲染（`agentRunProseStream`）、后端投影（`ProviderActivityProjector` author 可见 chunk）、非流式提取（`AuthorProseStream`）已存在；R2 真缺口有两处：①统一流式路径 `SSEStream` 不产出 `author_content_delta`；②**写作类 provider 的真实输出是 `submit_tentative_artifact` 工具调用，正文在 arguments JSON 的 body 字段**——工具参数增量从未接入 `AuthorProseStream`。修复：三 wire decoder 新增 `tool_arguments_delta`（Chat tool_calls arguments 分片 / Anthropic `input_json_delta` / Responses `function_call_arguments.delta`）；`SSEStream` 仅在 `content_visibility: :author` 时把工具参数增量与正文增量喂 `AuthorProseStream`，只把提取出的正文作为作者可见 chunk（content_length/accumulated 为正文口径，不携带协议字节/工具参数）；非 author 用途不提取、不投影。`stream_prose_preview_test.exs` 8 例覆盖三 wire 的 content 形态与工具形态（含工具调用归一保留 `raw_arguments`、非 author 不泄漏）。
  - **确定性页面证据（2026-11-07）**：新增 test-support `NovelAgent.Test.Provider.StreamingSliceVerify`（仅页面批次脚本显式注册，不进生产 registry），把确定性 fixture 结果经**真实 OpenAI-compatible SSE** 发送（写作工具调用 arguments 分片 + 逐片延迟），驱动真实 Tauri 窗口。批次 `artifacts/slice-verify/b71-authoring-transcript-tauri-native-stream-preview-06`（`B71_PROVIDER=streaming_slice_verify B71_SLICE=b71-authoring-transcript`）**PASS**：真实窗口生成中 AX 采样到「正文生成中」「生成中，尚未保存为候选。」与真实正文片段「灵气账单」，预览不泄漏 `submit_tentative_artifact`/`item_id`；writer run 产生 30 条 `author_content_delta` chunk 事件；最终 turn_result 完成；verifier 7/7 checks、driver/runner 双 0。
  - **证据边界**：`surface=tauri-native`、`driver=ax-native-system-ui`、`provider=streaming_slice_verify`（确定性替身）；真实模型流式行为、Responses/Anthropic 实模与 I10 文学质量**不代签**，见 summary `not_signed`。页面窗口中的章节样书来自 seed 确定性填充（见下方 seed 说明），不是产品生成内容。

<a id="bug-038"></a>

### BUG-038：本地模型私有推理混入作者可见正文（2026-12-30，待溯源）

- G1/G2/CP1 实窗批次，开发库独立合成作品《落潮邮局》，实际 Splash `local/Q5-PLE8` / Chat Completions SSE。三个 canonical assistant 文本块出现 `<thinking>`，其中至少一处未闭合；最终中文答复前的英文推理已进入作者界面与会话持久文本。遵循 UA-01 / VS-00L 的私有推理不进入作者可见面契约，必须区分正常中文答复和私有推理通道；不复录推理原文。
- 排查既往中文思维链实验：12-27 实验记录称临时环境已回收、正式插件配置未改；12-25/26/28/30 各抽样三个实际小说请求，均为同一 Splash 路由、`local/Q5-PLE8`、temperature 0.7、reasoning_effort none、max_tokens 32000、stream true，无实验 prefix 或中文推理指令。百章作品 12-24 至 12-28 日 778 个已持久化助手文本块无该标记。当前 /v1/models 仍为同一模型；缺少引擎历史模板快照，不能断言引擎配置完全相同，也不能据此归因于实验残留。未更改现场配置。
- 现有 ChatDecoder 以供应商 reasoning_content 字段累积私有推理；本次推理混入普通 text。下一步核原始 SSE 字段、Splash 模板/适配器协议与投影链路的变化，分辨上游通道错误与应用防护缺口。不能以英文比例或字符串命中替代协议语义，也不能先展示再清洗；作者正文内合法标记应保持完整。原始开发诊断证据按现行保留原则管理，不新增全量记录。中文推理偏好为独立研究方向，不等同作者可见投影修复。
- 状态：已确认真实桌面缺陷，先登记，不在本次 CP1 实窗批次临时打补丁。

**20:57–21:04 作者要求 DeepSeek Flash 真机对照与原始流证据。** 同一独立合成作品《落潮邮局》，通过真实桌面模型设置切换 DeepSeek（`deepseek-v4-flash`），连接测试通过；普通作者同一问句「你觉得这本书开头应该怎样写？先聊聊思路，不写正文，也不用改设定。」两轮对照。Flash 三次请求均 HTTP 200，thinking.type=disabled、temperature 0.7、max_tokens 16000，总模型执行 7.760s，最终 1305 字符、1072 汉字、0 英文字符、无 thinking 标签。恢复 Splash（端点 127.0.0.1:8000/v1、local/Q5-PLE8），同问句三次请求均 200，reasoning_effort=none、temperature 0.7、max_tokens 32000，总模型执行 57.500s，最终 2271 字符、645 汉字、1191 英文字母，含 thinking 开标记。两轮为实际同书重复问答、不是隔离同上下文盲测；只对该投影异常作判断，不以长度和耗时认定文学能力。

- 原始 SSE 定点复核：退出本次自有开发桌面，直接向 Splash localhost 原样重放合成作品的实际最终请求（只读本地日志，不执行返回的工具调用、不写业务库、不保存响应原文）。13:03:44Z 原请求的重放一次正常，HTTP 200，delta.content 1469字符/1209汉字/0英文字母，无 reasoning_content、无标签；12:47:33.113Z 首轮异常原请求重放复现，HTTP 200，delta.content 1859字符、37汉字、1428英文字母，1 个 thinking 开标记、0 个闭标记，tool_calls 增量后 finish_reason=tool_calls，无独立 reasoning_content。证明模型服务上游已经把疑似推理混入普通正文通道且会波动，不是应用把正确 reasoning_content 字段误拼接；仍需确认 Splash 模型模板及协议如何提供稳定分离，并审查应用端不泄漏约束及合法正文保护，不能直接用词表匹配修补。未复录推理原文。
- 完成后已恢复原 Splash provider、端点与模型，后续真实请求证实相同 reasoning_effort/temperature/max_tokens；本次 launcher 已退出、4657/5768 回收、Splash 8000 保持，开发库完整性 OK、FK 0、原书100章、合成书无正文。未改变代码或持久模型模板，不因上游异常而撤销应用责任。

**21:07–21:18 BUG-038 源头复核及适配方案逆向审查。** 实际 Splash App 1.9.1 (1785)；已加载 local/Q5-PLE8，模型本地 manifest family Qwen3.8-Flash-Next（qwen4_exp），模型声明 low/medium/xhigh，server reasoning_switch true、未强制 effort。安装的 server/chat_templates.py 把 none 转成 enable_thinking=false，原生 tokenizer / Jinja 仅认 <think>/</think>（248068/248069），并非实际异常的 <thinking>/</thinking>。通过服务正式 /apply-template 对真实首轮合成请求复核：none、额外显式 enable_thinking=false、thinking_token_budget=0 渲染哈希完全相同，均为正确的闭合原生 think 块；enabled low 渲染开放块。首个异常请求的输入无非标准标记，后续请求历史反复携带了已污染的 assistant content，存在上下文反馈效应，不能用旧历史反复重放作为独立模型采样。

- 固定 seed=143/314，当前本地同一未污染的首请求对照：disabled 2 次均为有效原生工具调用，无独立推理，正文分别 0/27 字符，未复现别名；enabled low 2 次均为原生工具调用，独立 reasoning_content 分别 10683/7144 字符、正文 0、无非标准标记，耗时 35.7/18.5s 对比 0.3/3.2s。小样本仅证明 native channel 正常且启思考有代价，不证明永久消除上游异常。
- 官方同类 [Issue #1300](https://github.com/incoai/splash/issues/1300) 仍开放，Qwen4 35B 在工具密集长会话中内部计划进入 content 且历史重复强化；模型和版本/模式不同，不能直接当作相同缺陷或确认引擎根因。[#867](https://github.com/incoai/splash/issues/867)、[#887](https://github.com/incoai/splash/issues/887) 已由 [PR #910](https://github.com/incoai/splash/pull/910) /1.7.5 修复，官方明确使用控制 token ID 而不是解码后的字符串识别边界，以保留字面标签；[#978](https://github.com/incoai/splash/issues/978) 对思考中止引入 strict-thinking，并不是本案关闭思考却输出普通字面标签的修复。1.9.2/1.9.3 发布说明未找到此案明确修复，不直接升级共享本地引擎。
- **工程裁决：不接受字符串推断作为长期适配方案。** 试做 Splash 专属前导封套流式隔离（3 个直接测试、47 项相关通过），但依据官方 #910 反例及项目正文保真原则，普通文本 <thinking> 没有原生协议权威，应用层无法可靠区分作者要求的同样字面文本和模型私有推理。已撤回本轮原型及专属测试，不留下平行解析器/补丁；恢复现有统一 ChatDecoder，严格编译及原 44 项测试再次通过。
- **已核实可用的源头缓解**：不改 Splash 性能/模板/全局 Prompt，在真实 novel_agent Splash.execute 原生产入口用临时 state 设置 thinking enabled、reasoning_effort low 和普通合成作者问句（不写开发库、不执行工具、不启动 UI）。实际 request 发送 local/Q5-PLE8、stream true、low；真实 SSE 原生 reasoning_content 336 字符、content 808 字符，无异常标记；最终 canonical content 和作者可见流均与原始 content 精确一致（808 字符），推理不进入作者投影。现有应用机制有效。若选择启用低思考，于当前项目设置切换现有开关，并新会话验证，避免带入旧污染。源头缺陷未修复，正常关闭思考并不总安全；任何永久配置选择需权衡耗时与质量，未改变原现场、未改源/模板。继续追踪 #1300 和官方针对该模型非原生标签的修复；不要把本次缓解说成通用解决，也不新增自制语义解析规则。

**2026-12-30 21:21–21:48 作者裁决与升级复验。** 作者明确同意 Splash 升级及本地小说创作使用最高思考强度。经官方应用更新器由 1.9.1 build1785 更新至 1.9.3 build1820，Developer ID Jian Chen Team469L22547Q 一致，codesign --verify --deep --strict 通过。原模型 local/Q5-PLE8 与端口 8000 正常恢复，/health ok、/ready ready，/v1/models 仍报告 low/medium/xhigh，默认 xhigh。仅将小说应用既有 dev profile 的 Splash thinking=enabled、reasoning_effort=xhigh 用户偏好原路径持久化，未修改模型文件、Splash 全局设置或生产代码。

- 真实 Tauri 新会话验收：复用既有独立合成作品《落潮邮局》，通过原生 AX 新建会话并发送与前次一致的普通作者问句，不创作正文也不修改设定。新会话首请求 6 条消息、无旧 thinking 字面污染；3 次真实请求均 local/Q5-PLE8 努力 xhigh、HTTP 200，耗时 8482/10822/20572ms（共39.876s）。最终 canonical 作者回复 1001 字符、834 汉字、0 拉丁字母、无非标准标签；真实作者界面 AX 同样无 <thinking> 或 <think>。不把此轮创作问答代签 G1 全部跨会话业务验证。
- 升级后的原始 SSE 同请求、同 seed=143 对照，直接重放前次 12:47:33.113Z 异常合成请求（历史已有污染，不作为干净模型对照；不执行工具、不写库、不保存推理）：none 状态 HTTP200，reasoning_content 0 字符，content 3064 字符，其中 1790 英文字母、1 个非标准开标记，finish stop，22.1s；xhigh 状态 HTTP200，reasoning_content 7520 字符、content 0 字符、无标记混入，42 个原生 tool_calls 增量，finish tool_calls，32.0s。证明版本升级本身未消除本次源头异常，已有协议下启原生思考是已验证缓解，不保证所有任务、模型都不会泄露；不引入文本猜测补丁。
- 本次结论：保留 1.9.3 + Q5-PLE8 + xhigh 作为作者指定的当前开发/创作配置；BUG-038 上游根因继续跟踪 #1300。退出本次自有小说 launcher，4657/5768 关闭、8000 保持；dev 库 quick_check ok、FK 0、原作品100章、合成作品无正文变化。未新增库/工作树/本地打包，不推送。

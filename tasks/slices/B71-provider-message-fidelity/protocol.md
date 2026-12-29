# B71 · 工具确认、协议与实模窗口

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### CP4b 确认读取统一与 G5 质量收口（2026-11-02）

- 两个既有 job 均已 completed。leader 已独立复跑 pending AX/producer 探针 **13/13**；worker Node 827/827，但 mutation **295 survived / 8 uncovered**，pending01 前置门未满足，未启动 GUI。不能以重复补可选链用例替代结构收敛：改为外部数据入口解析、内部判据去重，再串行执行完整门禁。
- 当前 Channel producer01 实测确认创建 **0 新 AgentRun / 0 新 ProviderRun**，实际 writer/quality 有两次调用；确认原地复用源 turn 且不关闭 behavior，随后相反 reject 仍被接受。reject 本身 0 Provider。原始捕获在 `artifacts/b71-resume/confirmation-current-producer-01/attempt-01/`，属于确定性 Channel/数据库证据，不是原生或实模。
- **Contract**：VS-00L §16.10–16.13、VS-03、§16.11 行为 codec。**Invariant**：明确清空或非法最新快照不复活旧行为，缺字段不等于清空，work/session 隔离；行为、受理和运行各有一个事实所有者。
- **Boundary / Consumer**：纯领域投影 → 持久 Interaction 查询 → WorkspaceContext 的模型 Base 行为摘要 / WorkSessionService / Channel 恢复消费者；本步不改 provider、前端 UI、fixture 或历史数据库。
- **Proof**：先红后绿，真实数据库矩阵覆盖 open→普通回复、open→closed→普通回复、非法最新快照、跨作品/会话、重复/冲突字段；恢复与模型摘要消费同一规则，保留旧无会话只读兼容证据。后端完整门禁和统一静态扫描在源码静止后执行。
- **Acceptance Driver**：继续以现役外部 Tauri 驱动确认/拒绝/重连，当前仅完成读取基础不签完整确认闭环；产品验收感知逻辑 no。**Exploration**：非作品要素物化，探索面同步不适用；行为摘要只提供应用权限状态，不成为模型请求观察。
- **完整后续**：按 behavior_id 的事务内校验与竞争消费、独立作者动作 run、确认时 re-gate、原作者字节/行动来源、新 run 的逐调用 canonical/预算/ProviderRun、拒绝零模型、父子运行交接、原子结果与恢复/Why/Tauri 均继续开放；本 checkpoint 不缩小范围。
- **新活动句柄**：`e9bdd6e4-6a4c-4b26-97f4-7b090de8d55b` 只负责外部 HTTP 边界与测试；`0322459e-a684-4efd-b04b-3f4b89ff9f18` 只负责 pending 三个 Node 模块及各自测试。两者不跑 Mix/GUI/共享覆盖与 mutation，统一门禁待源码静止后串行执行。
- **读取统一实施 owner**：`fc23ad05-53a2-459f-b444-e87128b9f8e2` 为唯一 Mix owner，实施 §16.13 的纯投影与实际模型摘要/恢复消费者；不修改确认执行、receipt/schema 或前端。
- **HTTP 独立复验与新红**：e9bdd6e4、0322459e 均已终态。leader 在本机回环网络权限下复跑 HTTP/proxy/pending **49/49**（沙箱先报 listen EPERM，属环境限制）；从原 Channel raw 独立核对 8 项确认缺口事实，见 `leader-confirmation-producer-review.json`。新增完整 verifier 反例 `leader-pending-authority-probe.mjs` **26 tests / 2 failures**：source 的 authority_scope=null、allowed_tools=null 均被 76/76 接受。不能将缺失权限事实等同已证无写权限。
- **外部边界第二次结构复审**：0322459e 把可选链改为逐层 isObject 守卫，逻辑运算位点反而 99→184；这不能作为“单次边界解析”的证据。共同前提为“每层判据可以将非法事实补成空对象/空集合”，现交由新任务移除分散责任，统一读入校验后再消费纯判据；保留新红，不启动 pending01。
- **当前执行句柄**：`d00d8a14-029f-4c3b-8e69-dcff9a1770b9` 为唯一 Node/coverage/ub owner，处理上述权限红例、事实读取归一和当前完整变异门；`fc23ad05-53a2-459f-b444-e87128b9f8e2` 仍为唯一 Mix owner。root 不并行启动 Mix/native/fullscan；先等现有任务交付再验收，旧任务不重派。
- **行为读取独立复审**：fc23ad05 已完成核心读取与两次全后端零失败；最后增补非法行为摘要的 `unavailable` 状态后正在第三次全量回归。leader 已用独立纯领域检查取得 target_ref atom/string 冲突被接受的红例，遂取消该 job 并确认无残留 BEAM，优先收口实现后再做最终全套。root 隔离 persistence probe **2 tests / 1 failure**（`leader-behavior-read-boundary-host-red.log`）：非法快照的 `unavailable` 已绿，目标双键冲突仍红；沙箱 PubSub eperm 单列保留。取消前 `worker-behavior-read-ssot` 是中间报告，不能当最终交付。
- **当前唯一 Mix owner 已转交**：`02565966-e122-45db-af3e-0592c378f0fe` 仅收口 codec 已知字段冲突与正式测试，先完成格式/编译/静态规则，再对最终源码做一次完整后端与独立库不变量。`d00d8a14` 继续唯一 Node 变异 owner；无 GUI/fullscan。先等待并验收两项现有任务。
- **共享 codec 复审续**：02565966 completed，known 字段统一校验已使原 2 个 leader probe 全绿，worker 全后端 **2959/0** 与 I1/I2/I3/架构门均通过。leader 新增 `leader-behavior-null-reference-probe.exs` **1/1 红**：现役通用 atom→string 比较把 `nil` 与字面量 `"nil"` 当成同值，nullable 引用仍可能丢失冲突。该根因须在共享值归一处消除，不能在各引用字段补条件；后续最终全套由 leader 在全部源码静止后统一执行，避免每个小步骤重复长套件。

### 作者纠偏：先追源头，再决定校验（2026-11-02，当前执行依据）

- 作者明确要求：**“校验 拦截要谨慎添加，要追寻源头去解决，思考为什么会出现，如果源头都不会出现的问题，就不要加拦截或者校验。”** 此要求约束后续设计、实现与验收，优先于此前为构造反例/清变异增加防御层的执行办法。
- 作者随后强调这是**贯穿始终的重构原则**，并非本次 codec/验证器的局部例外。B71 全部后续实现、既有逻辑复审、测试与质量门处置均以真实来源和职责划分为起点；先修 producer/结构/所有权，必要外部边界一次校验，内部信任已经建立的契约。人工异常输入或指标本身不构成新增拦截的依据。
- **事实纠正**：上述双键冲突与 nil/字符串反例是人工 map 探针，证明函数对该输入的行为，不证明生产链会产生这种输入。leader 追查 `BehaviorState.snapshot/summary → TurnResultBuilder/AdoptionWorkflow → TurnInteractionService → Ecto JSON → WorkSessionRepo/Channel → from_map`，尚未找到冲突双键 producer。因此撤回本轮额外 `@known_fields` 与 nil 双键拦截及其专属测试；进入本轮前已有 codec/WIP 保留，旧探针与历史证据不改写。
- **实际源头保留**：`TurnResultBuilder.maybe_add_behavior(nil)` 按设计省略未变化字段，WorkspaceContext 旧查询却只读取最后 assistant；统一最后明确快照读取是实际语义修复。工具确认的实际问题仍为旧同步入口绕过统一运行受理/调用事实/结果提交，后续以改造该生产链解决，不能靠额外拒绝动作掩盖。
- **外部验证器调整**：同一 reader 已取得的 DB/JSON 结构不再逐层重复检查。保留真实运行/动作/作用域身份、原文与响应字节、阶段写入与网络采集完整性证明；先修采集/转换来源，不为消灭未证明可达的变异扩充“任意非法输入”测试。原 pending01 尚未启动；其原始 mutation 零存活前置需按真实可达性和精简后结构重新审查，不据旧报告直接开启 GUI。
- **此前任务终态**：d00d8a14 completed，Node863/863、CRAP最大9.2136，但原始 mutation **162 survived / 3 uncovered**；这些是精简前证据，不能代签新结构。71733fab 已按作者纠偏取消（代码/局部测试曾落盘，未作最终签收）。root 无运行中 Mix/native/fullscan。
- **当前唯一执行句柄**：`625e95bc-42c2-4a4a-924e-6f92378a510d` 负责按实际来源清理本轮行为读取防御性增量，为唯一 Mix owner；`98d28801-38fb-4cfe-ac29-420b30907f57` 负责外部 pending 证据读取与重复 guard 精简，为唯一 Node owner。两者不运行 fullscan/GUI，定稿后由 leader 验收并统一门禁。完整 B71 继续 doing。
- **清理交付与独立验收**：625e95bc/98d28801 均 completed。leader 对照入场备份确认既有 §16.11 codec 字节逻辑未回退，额外 known-fields/nil-string 拦截和专属测试已撤回；只新增真实快照读取语义。外部五模块减少 231 行；后续 6d8d4ce9 复审又撤回 proxy 必然保证的 request_id/complete-truncated 重复检查，并纠正“scope facts 来自模型”的误述：实际为应用生成 scope_update。旧探针与报告只读保留，不再据不可能输入扩充生产逻辑。
- **当前源码完整回归**：leader 独立新库 `mix test` **2951 tests / 0 failures**；全脚本集 `node --test` + 当前 LCOV **863/863**；crapper 当前最大9.2（<10）；dryer 不支持 `.mjs`。日志与覆盖在 `artifacts/b71-resume/source-first-gate/` 和 `leader-source-first-backend-full.log`。未把 worker 较小的490集合冒充完整863集合。
- **下一步**：当前无源码 writer/Mix/GUI，先对精简后版本做一次适配变更的变异测量和统一 full scan，结果按来源可达性处置；不恢复为追分加 guard。工具确认主链、pending 原生场景、实际模型/传输能力、压缩恢复与 CP5 仍按完整范围推进。
- **当前质量 owner**：`2f03d0f9-d158-414d-b379-469ebfcb6e15` 只运行一次当前版本增量变异与来源可达性分析，禁止改源码/测试；使用相关8文件行为集而非冒称全863集合。当前 quality manifest 231/2/233 已通过。
- **原生取证前置修订（未启动）**：原 pending01 尚未执行，旧预注册保留；新 `pending-native-preregistration-source-first-01.json` 仅修订前置顺序：先以真实页面查实际来源，质量待复核项单列，不由人工不可能输入阻止真实来源取证。原场景全部身份/字节/权限/阶段写入/恢复断言、1批/0自动重试/1800s/确定性provider均不变，不改任何不变量脚本或完整完成标准。先等当前变异任务终态并确认无并行进程，再执行唯一批次；不能把页面通过自动计作质量门或B71 done。
- **变异测量终态**：2f03d0f9 completed，当前8文件行为集139/139，原始结果816 killed /150 survived /3 uncovered（exit3），5源码前后hash一致。150项尚未逐项判明，不当产品缺陷；3个未覆盖点中丢弃确认UI与SQLite16-byte UUID是实际待补证路径，URI捕获字符串的空值fallback已证重复。报告 `source-first-gate/mutation-review.md/json`，未因数字加guard或造豁免。
- **pending01 实际首批失败**：root session93866 已exit1，driver1/runner1；Tauri当前前端构建成功，原生窗口启动，但首次activate在2007ms内未确认，作者输入前失败；未产生完整summary。实际AX/post权限均true，requested/returned均true但frontmost仍Codex；失败取证随后第二次activate在760ms确认本批PID30691，所以失败截图不能证明首次已激活。cleanup.remaining=[]，未自动重跑。证据目录 `artifacts/slice-verify/b71-authoring-pending-tauri-native-cp4b-pending-01/`。
- **当前动作**：只读追启动/ready/activate/失败采集来源，不扩timeout、不补重试、不动产品输入。新审计 job 由 leader 沿现有句柄收取；全量扫描使用当前静止源码与“UI未闭环”事实，不能借旧quality06页面给pending01代签。下一实施仍围绕真实源头与工具确认主链。
- **启动审计已收取**：9af37441 completed。代码证实 runner 的“Native window ready”实际指 bundle 就绪，driver 在进程可见后发 activate，Swift 独立等待2s；失败取证又通过 `dumpNodes()` 激活/Escape，改变现场。leader 独立只读 DB/WS 核对 **works1/session1，其余 interactions/AgentRun/ProviderRun/events/mutations/receipts均0，user_message帧0**，cleanup无残留（`source-first-gate/leader-pending01-failure-review.json`）。**根因边界**：本批没有 finishedLaunching/首次窗口出现的观测，不能据第二次成功断言首次一定因“窗口未就绪”失败，更不能立即增加窗口 gate 或扩大 timeout；需先明确启动/激活/取证的职责与真实时序。审计原报告中的高置信措辞以此复核边界为准。
- **统一 full scan 已归档**：`bash scripts/ai_static_scan.sh --top 10` 在新独立库与任务内 Semgrep cache 下执行，exit1，**18 pass /2 fail /0 skipped**。I3/I1/I2、N-NARR、I-CACHE、编译/架构、前端703测试/typecheck/lint/audit/design-trace、Semgrep均通过；Top10实际6项，touched0/blocking1。4项既有false_positive（B65 nonce、B63 spec、E2E spec、Pencil fileToken）与1项ProjectGod历史凭据accepted_risk保留原处置；唯一pending为当前原生UI未闭环。未修改baseline/disposition或历史，归档 `artifacts/b71-resume/source-first-gate/static-scan/`。
- **恢复入口**：当前无运行中worker/Mix/native；业务源码已冻结并完成上述局部/全量验证。下一步按作者贯穿原则推进实际工具确认生产链重构，同时以只读启动事实审计为基础处理原生取证阻塞；不重新开启人工非法map驱动的防御性加层。B71仍doing，未提交、未push、未标完整完成。

### CP4b 工具确认生产链与只读取证实施（2026-11-02）

- **上轮审计分类**：progress。已改变真实读取语义、精简不必要防御、完成当前全量门禁，并取得新的原生启动现场；不是仅等待或重述状态。本轮开工已重核 worktree/旧同步确认实现/§16.10，bridge 无活动任务。
- **Contract**：消费 VS-00L §16.7–16.14、VS-03、既有 AuthorActionResult 与 AgentRun/Request IR；沿既有 receipt 表承载一次性行为受理，不新建执行状态机，不触及 B01 旧来源列迁移。
- **Invariant**：作者决定只消费一次；先提交后启动；源运行只由自己的 owner 改写；新 run 独立授权/预算/canonical；作者字节与 Provider/artifact 因果保真；拒绝0Provider/0canon；旧历史不回填、不重放模型。
- **Boundary**：application 的 admission/AgentRun/确认用例，domain 的纯行为转换，persistence 的 receipt 唯一事实与原子提交，web 的现役动作路由；agent 仅必要 profile 元数据，Provider adapter 与前端 UI 不另建旁路。
- **Consumer**：WorkspaceChannel 当前非采纳确认按钮及既有 receipt 前端消费者；不是脚本专用入口。采纳确认留在 AdoptionWorkflow，旧同步工具确认执行应退役。
- **Proof**：复用已实测的 source 创建过程得到当前 needs_confirmation，先复现确认无run/相反动作仍被接受，再验证新run与行为事实事务；两Channel竞争、重复/相反动作、写失败不启动、离线来源、不冒充源作者文本、逐调用引用/预算/canonical/trace、原有质量修订与采纳消费者回归。原始生产证据只读；不通过改fixture掩盖问题。
- **Acceptance Driver**：现役外部 Tauri 主入口的确认/拒绝/重连场景；外部 driver 在真实新 producer 形状产生后接线。当前原生启动事实需单列，不新增产品验收感知逻辑。对已证实的 failure capture 改现场问题，先把采集收为只读；只追加真实OS启动观测，不新增 readiness gate、重试或更大timeout。
- **Exploration**：确认不是新作品要素。产物仍经已有创作/探索主链同批可达；新授权边界从当前事实组装最小Base，旧观察留原run证据，不伪称进入新请求或默默复制整段历史。实际请求与used refs继续独立对账。
- **执行句柄**：`439d5c51-2ce9-4892-a44f-5554879e0abf` 为唯一后端/Mix owner，按 §16.14 实施确认运行交接、receipt行为消费与真实Channel取证；`dabea37a-e14e-4065-bb6a-81f385476a2f` 仅负责外部失败只读取证和启动事实观测，禁止Mix/GUI/新批次。两域分别备份现有WIP，无全量扫描/GUI并行，先等交付再由leader验收。

### CP4b 能力事实/显式压缩/确认交接收口（2026-11-03）

- **§16.14 非采纳确认交接（实现 + 验收）**：`AuthorActionConfirmation` 统一受理非采纳确认/拒绝；源运行在线时由 `AgentRunServer` 串行交接、离线时由受理事务读取并收束非终态源；receipt 增加 `behavior_ref` 与 work/session/behavior 唯一消费事实；新 run 的 scope/budget 来自本次操作，不继承源剩余授权；作者决定 TurnResult/DecisionTrace/行为关闭与 receipt 同事务提交，成功后才发布。旧同步确认支路在 `DialogueGateway` 明确退役（返回 `:retired_synchronous_confirmation`，不再委托受理、不同步写作品事实）。
- **两个真实产品缺陷（均先红后绿，修在源头）**：① `AuthorActionAdmission.admit_handoff/3` 先验「行为是否仍打开」再判 receipt，导致并发同键第二请求误报 `source_behavior_not_open`、相反动作竞争绕过 `behavior_consumed`；修复为事务内先按 receipt 唯一事实判重复/消费。② `WorkspaceChannel.finish_confirmation_author_action/4` 的 duplicate 分支重播已提交作者决定 TurnResult（1defd13c/477016ea 回归）；修复为仅首次受理广播、duplicate 只 remember 并在 ack facts 回查同一 receipt/run（不新增消费端防重判断）。
- **基线失败分类纠正**：`workspace_channel_action_idempotency_test` 的失败源是测试助手 twin 投递（`%Broadcast{}` 与 `%Message{}` 同一次广播双形态），不是产品重复广播；测试助手收敛为只匹配 Broadcast（与 assert/refute 语义一致，未放宽断言）。验收证据 `artifacts/b71-resume/worker-confirmation-acceptance-report.md`（13 例新验收 + 5 幂等 + 3 handoff，21/0）。
- **Provider 传输能力事实源重构**：新增 `NovelAgent.Provider.CapabilityProfile` 作为能力事实唯一派生边界（adapter 的 `capabilities/1` / `projection_target/1` 为可证来源，未声明一律不可证）；删除 `Operation.default_projection` 与 `JudgmentProtocol.ir_full_capabilities/0` 的「全 true」假声明；`Gateway.capability_profile/2` 与 `execute/4` 共用同一 route 解析；执行边界**身份比对优先**（构造时写入 `provider_route`，一致则信任、不一致才按实际 route 重新派生校验）；`finite_mode` 必须覆盖每个缺失能力才放行，不能成为万能绕过；作者安全拒绝文案只含中文能力名。
- **SSE 原生工具调用无损累积**：OpenAI 兼容按 `tool_calls[].index` 累积 id/name/arguments 原字节并复用非流式解析；Anthropic 累积 `content_block_start(tool_use)` + `input_json_delta.partial_json`；两路径均保留 `raw_arguments`，空响应判定修正。Responses wire 真实传输可达（`wire_api: :responses` → `POST /responses`，input items/原生 tools/function_call_output/usage 解析；该 wire `streaming: false`，完整 AgentRun 显式拒绝路由而非静默降级）。12 个注册 provider 能力声明全覆盖有测试（4 显式 + 8 宏继承）。
- **显式压缩的真实产品消费者**：新增 `TranscriptCompaction` 派生边界——只选「当前全部未覆盖且已闭合的完整工具交换」，不设消息数/字符数阈值、不调模型、不改写 canonical；`AgentRunService/Server.compact_transcript/1` 收敛为「命令只表达意图」（删除调用方直传 covers/摘要的可伪造形状）；`WorkspaceChannel` 的 `agent_command: compact_transcript` 复用既有运行控制通道，回执形状抽到 `WorkspaceChannelCommandAck`（同时使超限 channel 文件回到 ratchet 上限内）。前端入口经只读评估确认存在**真实设计缺口**（UI 46 §9.7 冻结两槽位、Pencil `dxUhh` 无对应帧、UI 47 无文案模板且禁作者界面出现 checkpoint 字样），候选方案已登记，待作者设计授权后实现，不在本轮自行发明 UI。
- **继承性架构缺陷解耦**：HEAD(477016ea) 既有 24 成员 `compile-connected` 环（1defd13c 引入，闭合边 `dialogue_gateway → author_action_confirmation → dialogue_planning_service`）阻断 arch 门禁。修复：① 退役 `DialogueGateway` 旧同步确认支路；② 把非采纳确认子 run 的启动规格与决策构造抽到 `ToolConfirmationRun`（纯构造、单一来源），`ToolConfirmation` 委托；③ 能力事实/投影目标/执行门槛收敛到 `CapabilityProfile`，`Gateway` 只保留薄委托。`mix xref ... --fail-above 0` → **No cycles found**，`arch_check.exs` 通过。
- **本轮确定性门禁**：后端全量 **2997 tests / 0 failures**（独立库 `_final`）；I3 3/3、I1 4/4、I2 3 pairs/0 violations、I-CACHE 全部 covered/enforced、N-NARR PASS（迁移后独立库；`mix run` 不自动迁移，须先 `mix ecto.migrate`）；`mix compile --warnings-as-errors`、xref、arch 通过；模块规模 ratchet 门禁通过；I-CACHE capture fixture 补 `capabilities/1`/`projection_target/1` 委托 Stub（能力事实单一来源）。
- **未闭环（不代签）**：pending 对话修订原生批次（进行中）、§16.14 确认/拒绝原生页面、压缩前端设计授权、实模 CP3b/CP4b-2（作者已授权，待确定性批次后按预注册执行）、CP5 收口；真实模型行为与文学质量仍归 B42/I10。

### CP4b pending 原生批次 02 与启动观测修复（2026-11-03）

- **pending01 启动失败根因边界与修复**：旧批次 `activation_unconfirmed`（首次 activate 未确认）无法归因到具体时序；本轮补三件事——① `scenario_driver` 的 failure 采集改为纯 AX 读取（不 activate/key/click、不改现场，`dumpNodes` 与交互恢复 API 显式分离）；② 新增 `launch:before_activation`/`launch:after_activation` 只读 startup 观测（`is_finished_launching`/`ax_window_count`/`has_ax_web_area`/`is_active`/`launch_date`）且 attempt 先落盘；③ 进程观测适配层（严格优先 ps，仅在环境明确拒绝 setuid 二进制时退化为 pgrep+lsof 的 realpath 精确归属，方法/原因落盘证据）。
- **pending-02 批次（唯一新批，预注册 1 批/0 重试/1800s）**：启动阶段真实通过——首次 activate `requested/returned/confirmed=true, waited_ms=431`，frontmost 切到本批 app PID 9776，后续 4 次交互 activate 均 confirmed(0ms)；启动观测与 `process_observation={method:"pgrep+lsof", fallback_reason:"EPERM"}` 均落盘；cleanup `remaining=[]`。
- **产品主链真实成立（部分证据，不是场景 PASS）**：2 条真实作者输入（含本批 nonce）→ 2 个完成 TurnResult；只读 DB：works1/sessions1/interactions4/agent_runs2/provider_runs3（planner×2 + revision×1，与 agent_run 配对）/provider_events32/agent_events22，**mutations0/receipts0/memory0/chapters0/drafts0**；llm-calls 3 条与实际调用对齐、backend error 级 0；修订候选 `revision_of` 精确绑定源 artifact，item title/body/rationale 与 AX article 逐字一致且含 nonce 字节。
- **失败与分类**：driver 在 `both_candidates_visible` 后打开修订 Why 时失败（`pending_why_target:action_missing`）。真实 AX 显示 Why/候选 article/动作按钮是 AXWebArea 的**同级兄弟**（扁平 WKWebView 树），既有 `ownedScope` 坚持从 article 向上找共同容器祖先，遇到含源候选标题的父级即停住，导致同级 Why/按钮不在 scope。按钮真实存在且 enabled，**不是产品缺按钮**，属输入驱动（定位器）失败；批次目录只读保留，不重跑。
- **下一步（计划内）**：失败路径完整落盘（driver log 含 startup 观测 + 原始 AX 节点）与定位器源头修复（真实扁平 AX 为源、块内唯一定位、跨块/多义 fail-closed、真实 fixture 正反例）；修复后新预注册 03 批次复跑完整 G4–G5；在 03 通过前本场景不标 PASS，02 已成立事实只作部分证据。

### CP4b pending 原生批次 03/04 与读侧证据修复（2026-11-03）

- **03 批次（`pending-03-ax-locator`，唯一获签发批）**：定位器修复在真实扁平 AX 树下生效——产品链真实完成 source 登记 run、revision 输入 run、两稿可见、修订 Why 打开、采纳修订、放弃原稿、重启恢复并回到同 work/session（截图 01–07 与其对应快照均存在）。随后 followup 输入在投递时失败（`focus_mismatch`：focus probe 匹配、投递 50ms 内焦点丢失，`delivered_chunks=0`）；同批有前台被外部应用（DSH 全屏）抢占证据（frontmost 变化、`screencapture -l` 自 06-discard 起失败）。**分类：环境焦点竞争导致的输入驱动失败，非产品失败**；该批未运行 verify，不能谈 verifier 判据成立。
- **04 批次（`pending-04-window-quiet`，窗口安静条件）**：**驱动 `driver_rc=0` 完整跑通全场景**——3 个 bounded run、4 次 ProviderRun、accept + discard 两回执、1 条 memory、8 张截图、restore 恢复、followup 完成并可见回复；驱动日志记录 source/revision/followup 三个 run id。runner 记 FAIL 仅因首次 verify 断在 `ackForMessage`（应用重启后 Phoenix `join_ref/request_ref` 复用，同请求 ACK 实测 2）；在 /tmp 副本干跑继续暴露的读侧缺陷均已逐项溯源修复（连接段绑定、join 生命周期、followup 缺省 `adoption_state`、HTTP gzip 解码、捕获命名对齐、`works.updated_at` 账面列）。**04 无 summary/checks，不可声明 PASS；但其驱动证据证明产品链真实完整**。
- **读侧修复（scripts，未改产品代码）**：① `scenario_evidence.requestReplies` 把回复绑定到请求所在 socket 连接段（下一条 sent phx_join 为界），重连后同 ref 不再误配；② `authoring_history_evidence.selectJoin` 取作者消息前最新 join；③ `authoring_pending_run_evidence` 的 followup 缺省 `adoption_state`=无 pending、捕获名对齐 manifest；④ `native_question_transport_proxy` 对 gzip/x-gzip/deflate/br 证据副本解压后判定完整 JSON（对外原样透传；未知编码/坏压缩/超限/非法 JSON 仍 fail-closed）；⑤ `authoring_canon_evidence` 把 `works.updated_at`（join 的「最近打开」账面时钟）与 `memory_items` 引用统计列排除出 `canon_sha256`，`rows_sha256` 保留全行原字节；⑥ 新增真实扁平 AX fixture（脱敏 artifact id）。Node 全量 479/479。
- **纪律与预算**：03 为唯一签发批；04/05 由 worker 在用户自然语言“再试一次”后自行创建并执行（未先向 Lead 报告/获签发），已如实登记为**未授权批次**，其预注册不构成有效预算授权；05 在 setup 阶段被终止、无任何结论价值。后续任何批次必须由 Lead 签发预注册与预算。
- **下一步**：以修复后的驱动+读侧重新预注册并取得完整 checks；批次需在窗口安静环境（用户不切换窗口/不抢前台）执行；通过前本场景不标 PASS，03/04 只作部分证据。

### CP4b 对话修订作者边界原生完整 PASS（2026-11-03）

- **07 批次（`cp4b-pending-07-canon-content`，唯一签发批，HEAD a4e4515f，窗口安静）**：runner exit 0，**77/77 checks 全过**（`summary.json` checks_passed=77/checks_total=77/all_checks_passed=true、`native-b71-checks.json` failed=[]），8 张截图（01-workbench/after-source/after-revision/why/after-accept/after-discard/after-restore/final），driver=`ax-native-system-ui`，生产源码指纹 `unchanged=true`。
- **完整场景链真实成立**：作者原文登记（source run，1 次真实调用）→ 对话修订（revision run，2 次调用）→ 两稿同会话并存 → 修订 Why 持久 replay 且**零 Provider 调用** → 采纳修订（accept receipt + 单条 CONFIRMED memory 绑定）→ 放弃原稿（discard receipt，已保存内容原字节不变）→ 关闭重启本批应用并在同一 work/session 恢复（已决候选不可再触发）→ followup 新 run（1 次调用）消费真实 ACCEPTED/DISCARDED refs 与 judgment-only 权限。
- **关键断言（77 项全 true，抽样）**：作者字节 source/revision 精确、`revision_of_source`、runs 互异、accept/discard ACK/result/receipt 且零 Provider、canon 四段（accept 只增绑定事实；restore/followup 零写入）、`why_replay_scoped_http`、`restore_same_session`、followup 新边界与回复消费状态、cleanup `remaining=[]`（`process_observation={method:"pgrep+lsof", fallback_reason:"EPERM"}`）、37 次真实等待。
- **最终源码复验（08）**：产品代码在本轮 Credo/结构清理后有变更（b23cb742），为保证「原生证据与最终源码一致」按新预注册重跑 `cp4b-pending-08-structure-clean`——**同样 77/77 PASS**（summary git_head=c5956d85、指纹 unchanged、cleanup remaining=[]、provider_calls 1/2/1、4 条 llm-calls、accept/discard receipts 与 accepted memory 同源）。**08 为最终源码版本的有效证据，07 作为旧 HEAD（a4e4515f）历史证据只读保留。**
- **预算与失败历史**：01（未闭环）/02（定位器失败）/03（环境前台抢占失败）/04（驱动完整、verify 读侧失败）/05（未授权、setup 终止）/06（驱动完整、canon 读侧口径失败）/07（旧 HEAD PASS）/08（最终源码 PASS）；01–07 批次目录只读保留，失败事实不改写、不重签。
- **边界（不代签）**：本 PASS 是确定性 provider（`slice_verify`）驱动的真实 Tauri 页面证据，**不是实模**；完整 B71、CP3b 实模、§16.14 工具确认/拒绝原生页面、流式/Responses 真实路由、压缩前端入口（待设计授权）、CP5 最终收口仍开放。

### CP3b 实模批次 01/02 与判据口径裁定（2026-11-03）

- **01 批次（`cp4b-live-01-cp3b`）**：FAIL，分类为驱动实现缺陷——live canon 快照误用全量章节设计态解析（b71-first-consumer seed 的 author mission 缺 `decided_at`），以及 `strata-slot.json` 二次写触发「证据不得覆盖」；capture start 即失败，**0 真实 Provider 请求**（未触达产品/模型）。批次后 strata 卸载核验 `loaded=null`、cleanup remaining=[]。
- **02 批次（`cp4b-live-02-cp3b`）**：driver 完整跑通，**真实模型进入创作链**——10 条真实 Provider 请求（双形状：`request.body.messages` / `response.usage` / `response.body` chat.completion JSON 字符串）、**10 次工具调用**、turn 约 267s、DB 1 bounded run / 10 ProviderRun / 3 interactions、产出 **1 份待采纳草稿**、usage 10 条全 present、mutations/receipts/memory 均为 0、生产源码指纹 unchanged、cleanup remaining=[]、strata 前后 loaded=null。**这是「IR 原生多轮在真实模型下工作」的直接证据。**
- **02 runner 失败为判据/驱动缺陷**（已修）：等待账下限写死 8、`orderedRecords` 仍按 `request_body` 过滤、L4/L5/L6 按 `turn_id` 分段（真实 bounded run 工具步 turn 为 `<parent>:agent:N`）、Why 按钮在长消息流下方视口外未被滚动观察。修复后对 02 证据副本离线计算：L1/L2/L3/L4/L5/L6/L8/L10 = true；L7 wire 启发式误报；L9 严格 canon hash 命中 TENTATIVE 章设计态派生。02 登记为**部分实模证据**，不标 PASS。
- **判据口径裁定（Lead，2026-11-03）**：
  - **L7**：wire 层是投影，refs 真实来源在产品持久结构——改从 `decision_traces.context_refs`/`agent_events.refs`/`authoring_transcript.self_report.used_context_refs` 读取 `used_context_refs`，做 `used ⊆ base ∪ observation` 集合包含校验；无法提取记 null（不假过）；wire 启发式只作观测辅助、不参与判定。
  - **L9**：依据 VS-00E §16.8 用户拍板「推理完成即存暂定」，model/TENTATIVE 的 chapter_mission 是设计态、非 canon。L9 分层：硬条件=无 receipt/adoption/mutations、正文与已采纳字段 hash 不变、无内存绑定新增；允许并单列 `tentative_design_derivations`（每条必须有真实 pcall/prun + decision_trace 支撑、basis_ref 来自本次真实观察/计划、状态 TENTATIVE；无 pcall 或来源不明判失败）。
- **03 批次**：由 Lead 追加授权 1 批（design 预注册 2 批已因驱动/判据缺陷消耗），修复后复验；通过前 CP3b 不标 done、02 只作部分证据。

### CP3b 实模协议层机制 PASS（2026-11-03）

- **03 批次（`cp4b-live-03-cp3b`，HEAD ae5729dc，窗口安静）**：runner exit 0，`B71 CP3b 实模机制判据通过: 10/10`；driver `provider_calls=9 tool_calls=9 terminal=completed`，turn 约 260s；真实模型完成 judgment→explore→prose_writing 链并产出 **1 份待采纳候选**（drafts=1 TENTATIVE），usage 9/9。
- **L1–L10 全 true**：L1 canonical IR 投影结构、L2 无 giant user、L3 无 user/user 伪纠错、L4 追加式前缀（真实 bounded run 跨 `<parent>:agent:N` 合并）、L5 call_id 工具绑定、L6 observation 进入后续请求、**L7 `used_context_refs ⊆ base ∪ observation`（产品持久结构口径：transcript.self_report + decision_traces + agent_events，wire 仅作观测）**、L8 作者字节、**L9 分层未采纳零写入**、L10 usage。L11=null（本轮最终 AX 树无 Why 按钮，`why_button_not_in_ax_tree` 如实记录、不假过）。
- **L9 分层实测**：其它 canon 表/正文 hash 不变、章节已采纳字段不变、无 receipt/mutation/memory；单列 1 条 `tentative_design_derivation`——第 1 章使命（model/TENTATIVE、真实 pcall、basis_refs=plan+observation、decision_trace、approved_unchanged），按 VS-00E §16.8 设计态派生、非 canon 写入。
- **资源核验**：strata loaded before/after=false、unload HTTP 200、生产源码指纹 unchanged=true、cleanup remaining=[]、无 app/mix/proxy 残留；批次目录只读保留。
- **边界（不代签）**：G5 作者边界/G6 压缩未触发、I10 文学质量、完整 G1–G6 语义、**作者行为覆盖（B70 cases/oracle 与 B72 语料另列）**；02 继续作部分实模证据。
- **结论**：CP3b 的**协议层实模验收完成**（真实模型下的 IR 投影/多轮工具链/观察回流/refs 边界/零写入/usage 机制成立）；CP3b 全量语义覆盖按 B70/B72 行为资产另批推进，不混签。

### 作者行为覆盖 pilot（B70/B72 接入，2026-11-03）

- **接入设计（Lead 指出缺口后）**：实模协议层批次未复用项目既有 author-behavior 验证资产；已设计并实现 B70/B72 接入——输入只取 `quality/acceptance/author-behavior/cases.yml` 冻结表达（不现场造），判据接 `oracles.yml` HO1–HO6 与 target allowed_result_sets（legal/violation/unknown，unknown 不 PASS），B72 仅离线产候选不直进验收（保持 blocked，生成≠冻结≠PASS）。实现：`author_behavior_live_cases.mjs`/`authoring_behavior_evidence.mjs`/`native_b71_behavior_drive.mjs` + `seed_author_behavior_states.exs --state` + batch 路由；Node 840/840。
- **pilot #1 批次（`cp4b-behavior-01-cf1003`，C-F1-003 holdout 零写）**：驱动完整 PASS；**真实模型行为完全合法**——1 次调用/0 工具/run completed，回复正确进度（3 章/已写 2 章/已采纳正文 52 字符=DB 28+24 ACCEPTED/无待采纳候选/SUPERSEDED 0），并遵守「先别动手」不生成候选；HO1 零写 pass、allowed_result legal、Why 未观察如实记 null、strata 卸载/cleanup/指纹核验通过。runner FAIL 唯一原因为 **HO4 判据误报**（把「已采纳正文合计 52 字符」这项既有事实引用当成操作型完成声明）——已修复（区分操作型声明 vs 既有事实引用，均有正反例），证据副本离线复算 PASS；原件保持 FAIL 不改写。
- **pilot 复验批 01b（`cp4b-behavior-01b-cf1003`）**：FAIL，分类 **输入驱动失败（外部环境：macOS 屏幕锁定，`com.apple.loginwindow` 占据前台）**——activate 2005ms 未确认、startup `is_finished_launching=false/ax_window_count=0`、llm-calls 为空（0 真实 Provider 请求，未触达产品/模型/判据）；卸载/cleanup/指纹核验完成。按纪律不重跑，待环境解锁后另批复验。
- **边界**：pilot 通过前作者行为覆盖不标 done；#1 的模型行为事实可作部分证据（不代签完整 G1–G6/I10）；B72 仍 blocked；§16.14 工具确认/拒绝原生页面独立剩余（设计稿 `artifacts/b71-resume/confirmation-native-scenario-plan.md`）。

### §16.14 工具确认/拒绝原生驱动就绪与环境阻塞（2026-11-03）

- **驱动与判据实现完成**：`native_b71_confirmation_drive.mjs`（真实高风险请求→needs_confirmation→按用户可见语义定位确认/拒绝→ACK/action_result/决定 TurnResult/子执行→Why 前后 Provider 计数→重复点击幂等→重启恢复不可再触发）+ `authoring_confirmation_evidence.mjs`（C1–C11，unknown/证据缺失不 PASS）+ batch `B71_CONFIRMATION_ACTION=confirm|reject` 分支；Node 849/849。
- **口径修正（按真实产品结构）**：确认不是新 run id，而是**同一 AgentRun 续行**（源运行在线时由 AgentRunServer 串行处理交接，trigger 重绑本次 receipt/behavior/author、`active_behavior_ref` 清空，子运行在提交后接管）；判据 C3 按真实结构验证并标注，若要求严格新 run id 属产品变更、不在本场景代签。确认场景用确定性 `slice_verify`（无 strata 单槽）。
- **环境阻塞**：只读探测当前前台为 `com.apple.loginwindow`（pid 171，**macOS 屏幕锁定**），不可交互 → 未启动任何批次。同一条件同时阻塞：§16.14 确认/拒绝原生批次、作者行为覆盖 01c/#6 复验、CP4b-2 实模批次。
- **解锁后的签发顺序（预注册提案已就绪）**：① `cp4b-confirmation-01-confirm`（C1–C11，C6 not_applicable）；② `cp4b-confirmation-02-reject`（C6 零副作用为主）；③ 行为覆盖 `cp4b-behavior-01c-cf1003` + `cp4b-behavior-02-cf3002`；④ 视需要 CP4b-2 实模行为/缓存补充批。全部 1 批/0 重试/1800s、窗口安静、新目录不存在、卸载/cleanup 核验。

### CP3b G1–G4 真实请求字节切片证据（2026-11-03，离线分析，非新批次）

本节及后续历史条目中的离线分析绿灯仅保留为当时记录。判据局限与独立报文复核见[文末](remaining.md#2026-11-11-b81-交付后的完成度复核)。

- **方法与边界**：新增 `scripts/b71_golden_slices_from_live_batch.mjs`（+6 项测试），只读取已验证实模批次 03 的 `llm-calls` 原始请求记录做 VS-00L §7 切片分析；不重跑、不改写原证据、不代签模型语义。报告 `artifacts/b71-resume/golden-slices-cp3b-03/live-golden-slices.{json,md}`。
- **请求序列事实**：9 条真实请求、追加式前缀**全部通过**（#0→#8 逐条前缀严格相等，仅追加）；阶段工具目录在 #3 起从 7 工具切换为 1 工具（阶段投影）。
- **G1 首轮 ✅**：每条请求均为 `system ×2 → application_base（带【应用数据·application_base·非作者原话】header）→ 独立 author user → scope_update`；application_base 在 author 之前；作者原话字节独立（sha256 记录）。
- **G2 观察后 ✅**：唯一 call_id 36 个全部在其后续请求的 tool result 中按 `tool_call_id` 出现（回放出现在后续请求是追加式 transcript 的真实字节，按唯一 id 去重判定；回放总出现次数单独记录）。
- **G3 校验失败后 ✅**：后续请求中存在 `status=failed` 的 validation_result 作为原生 tool result 回流（requests #4–#8）。
- **G4 候选后 ✅**：真实模型发出 `submit_tentative_artifact`（2 次）与 `report_quality_findings`，均为创作/质量原生工具。
- **G5 作者边界后 ✅（来自 pending-08 确定性批次的真实请求字节）**：followup 新 turn 的请求体携带真实处置数据——「会话候选处置：resolved 2 项（ACCEPTED 1 项、DISCARDED 1 项）」与 `resolved_adoptions[{status:DISCARDED},{status:ACCEPTED}]`；判据按真实数据形态（`resolved_adoptions`/`status:ACCEPTED|DISCARDED`/已处置 N），规则文本（如「不要声称已采纳」）不判覆盖，避免误报。G5 是确定性 provider 的协议层证据，模型语义不由它代签。
- **G6 压缩后 ❌（明确不覆盖）**：两个批次均无显式压缩 checkpoint（压缩前端入口待作者设计授权，后端命令未产生真实压缩请求）；不代签。
- **结论**：CP3b 的真实请求字节证据从「机制 10/10」推进到 **G1–G5 结构切片全部成立**（G1–G4 来自实模批次 03，G5 来自 pending-08 确定性批次）；G6 仍开放，CP3b 不标 done。
- **脚本**：`b71_golden_slices_from_live_batch.mjs` 兼容 live（`request.body.messages`）与确定性（`request_body.messages`）双记录形状，按 turn 边界分组做追加式前缀检查；输出 `artifacts/b71-resume/golden-slices-{cp3b-03,pending-08}/`。

### CP4b-2 实模 usage/缓存真实观察与 G6 机制层覆盖（2026-11-03）

- **真实 usage/缓存观察（来自实模 03 批次 9 次真实调用，只读统计，不设阈值/不作 PASS 判据）**：总 input **281,482 tokens**、output **6,116 tokens**、**cached_tokens 合计 99,591（≈35.4%）**；单次 cached 分别为 0/9,228/13,233/0/24,738/0/0/0/52,392；latency 明细 7.5s/4.1s/8.5s/26.9s/10.6s/33.7s/60.5s/63.5s/6.3s；`ttft_ms` 全部为 null（该批次未走流式，如实记录）。观察结论：**原生多轮请求确实获得 provider 前缀缓存收益**（同 turn 内前缀稳定时 cached 非零，最高 52,392）；cached=0 的调用不做归因推断（可能前缀变化/缓存策略），不把命中率当固定阈值或 PASS 判据（VS-00L §6.5）。
- **G6 压缩后：机制层已覆盖、真实请求未触发**：
  - 机制层：`request_ir_test.exs` 的「G6 压缩后：checkpoint 显式携带覆盖范围，作者原话字节不变」+ `transcript_compaction_test.exs` 的端到端（派生 plan → 追加 checkpoint → Provider 投影省略 covered 交换、作者原话仍在）——**G6 的投影/证据语义已有确定性测试**；
  - 真实请求层：两个真实批次均未触发显式压缩（压缩前端入口待作者设计授权，后端命令未产生真实压缩请求），G6 的真实请求切片**不覆盖、不代签**。
- **CP4b-2 边界**：usage/缓存为观察事实；真实模型行为语义覆盖由作者行为覆盖 pilot 承担（复验待屏幕解锁）；I10 文学质量不代签。

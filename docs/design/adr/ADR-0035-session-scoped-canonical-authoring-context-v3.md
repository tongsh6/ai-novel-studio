# ADR-0035：会话级 canonical 创作上下文——对话是工作面，run 是执行单元

- 状态：**Accepted（2026-11-08，作者批准；实施待承重 slice 分阶段落地）**
- 日期：2026-11-08
- 来源文档：
  - `../00-vision-and-engineering-roadmap.md` §2.1（Agent 系统的核心：会话结构）、§2.4（最小供给/按需求证/证据闭环）
  - `../notes/2026-11-08-session-level-product-deviation.md`（产品级偏差诊断，本 ADR 的输入；notes 不授权实现）
  - `../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md` §16.1/§16.6/§16.12/§18/第 100/222 行
  - ADR-0033（Authoring Run Transcript / Request IR；本 ADR 细化其实现边界，不取代其契约族）
  - `tasks/slices/B71-provider-message-fidelity.md`（G6 与实模证据真源）
- 影响范围：AgentRun / AuthoringSession / JudgmentProtocol / Request IR / TranscriptCompaction / 持久化与恢复 / 三类 Provider 投影 / Trace / Replay / 验收分层

## 背景

产品级偏差诊断（2026-11-08）确认：B71 G6 长期不可取证不是压缩小功能问题，而是**会话结构在运行时缺失**——

- 每个 turn 是一个独立 `AgentRun`，新 run 由 `new_transcript/4` 从 `application_base` + 当前作者输入 + 当前 scope 重建，**不继承会话历史**；canonical transcript 持久化在 run 级私有列；
- 同 session 多 run 的真实批次（A3，6 runs）中，每个 run 的 transcript 只含本 run 的作者消息，跨轮指代（"刚才读到的线索"）没有会话事实可用；
- 压缩机制按"长会话/更早作者回合"设计（VS-00L 第 100/222 行），但输入是 run 级 transcript 且只整理"更早作者回合" → 实模/确定性批次全部 0 checkpoint；G6 没有对象；
- 会话历史只以旧装配链 `:session_transcript` 材料类型与 Interaction 展示流存在，B71 主链不消费。

同时确认与外部工具（Codex/Claude Code）的**同构性**：

- **对话是工作面**，不是过程记录：作者与 AI 共同工作的上下文载体（意图、判断、承诺、观察、压力）；
- **事实材料经工具读取**：外部工具读代码仓库/文件；我们读应用内作品信息（章节/角色/设定/采纳状态/版本）——同构；
- 真实差异只在产品契约层：结构化作品事实 + 采纳门 + 版本/证据链 + 作者安全。

因此修复方向不是发明新会话模型，而是把成熟范式（session 工作面连续 + 压缩投影 + 工具读取事实）对齐进来，并保留我们的产品契约。

## 决策范围

本 ADR 冻结会话与 run 的职责边界、上下文派生与压缩作用域：

1. **session 是创作上下文的主体。** 同一 session 的 canonical authoring transcript 承载跨 turn 连续的运行历史（作者回合、assistant 工具调用、观察/校验结果、tentative 候选、作者裁决、checkpoint、应用通知与当前 scope），是"这个会话到目前为止发生了什么"的单一事实源；同 session 内的每次 `AgentRun` 是该历史中的一个执行段，`run_id` 作为其身份与追溯引用。
2. **run 是执行单元，不是上下文边界。** 有界/持久执行、预算、step、恢复、取消、失败与运行事件仍以 run 为单元记录与追溯；但 run 不拥有独立于会话的上下文事实，新 run 不重置上下文。
3. **每轮请求由会话派生。** 每轮 Provider 请求是从会话 canonical 历史派生的投影：正常为完整会话历史 + 当前作者输入 + 当前 scope + 按工具目录按需取得的观察；窗口压力越线时，以显式 checkpoint 投影替代**更早的**已完成历史，保留最近 K 项已完成交换，作者原话、当前 scope 与未覆盖消息保持原序。
4. **压缩的作用域是会话历史。** 压缩选择会话历史中更早的合法材料（工具组按 call_id，旧 Scope/纯讨论按真实消息坐标；现行细则见下方 R03 修订与 VS-00L §16.2.1），checkpoint 记录 `covers.call_ids`/`source_refs`/`versions`/`omissions`/`summary` 以及**覆盖的 turn 范围**；canonical 消息永久追加保留、不删改；同批幂等；失败静默、下一安全点重试；未完成/未闭合交换不得进入压缩范围。
5. **压缩是上下文管理机制，不是附属功能。** 它使"长会话历史连续 + 窗口可控"同时成立；"压缩后历史连续进入后续请求"是机制后果，不是每轮必经步骤（正常情况历史完整进入，越线才投影）。
6. **事实材料按需读取。** 作品档案与应用内作品信息由统一只读工具目录按需求证（元原则 §2.4），不预装全集；观察的 refs/版本与证据绑定进入后续请求（含跨 turn）；"最小供给"约束事实材料供给，**不约束会话连续性**。
7. **保留 ADR-0033 契约族不变。** Request IR、三类 Provider wire 投影、能力事实单一派生、作者主权（无 adopt/canon_write）、tentative-first、I1/I2/I3/N-NARR 不变量、作者字节与 artifact 因果、显式 checkpoint 语义均不改变；本 ADR 只调整"事实源的作用域与 run/session 职责"。
8. **审计/回查以会话为对象。** Why/Replay 与作者历史从"会话 canonical + run 引用"派生，不依赖展示流猜测；作者可见面保持无技术词、失败静默、幂等恢复。
9. **旧语义处置（未发布前提，不做兼容）。** run 级私有 transcript 列、旧 `:session_transcript` 材料类型与旧装配链在落地 slice 中迁移/删除；历史证据只读保留在 artifacts，不做产品内兼容层。
10. **不做隐式压缩。** 不按消息数/字符数静默丢弃；压缩只经显式 checkpoint（§18 自动维护/未来显式入口），且必须满足第 4 条全部约束。

## R03 覆盖与讨论连续性的修订（2026-11-15）

本次依据作者对 B87 的设计/实现授权及 AGENTS 已有的目标优先原则修订决策 3/4 的 tool-only 限制；不是追改 2026-11-08/11 的历史批准。会话仍为唯一事实源，run 仍为执行/预算/取消单位。现行覆盖结构、消息身份、模型派生摘要、未解义务、原文探索、单次维护调用、来源 hash、原子提交和恢复规则统一见 [VS-00L §16.2.1](../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#1621-r03-覆盖契约与纯讨论摘要2026-11-15-工程裁决)。

完整目标同时包括旧 Scope 和早期纯讨论正文的合法整理；仅保留全部讨论并去 Scope 不能签 R03。全部作者原话、当前范围、未答问题及未完成承诺仍可用，摘要不取得 canon/授权身份。新只读原文入口消费原 AuthoringSessionLog；不建摘要表、第二历史、第二 Agent loop。新增纯校验/单次摘要用例/读取适配模块必须有查重和实际消费者，设计允许职责拆出，不以模块数代替结构正确。

实施与目标验收仅由 [B87 §14](../../../tasks/slices/B87-model-interaction-request-projection.md#14-r03-目标判据存在性审核与实施记录2026-11-15asiashanghai) 维护；原 B81 的历史 PASS 不代签当前 R03。

## 2026-12-05 有界上下文前向裁决

作者确认方案 B（本次局部优化/有界供给/另建长期记忆三案中的 B，与 2026-11-08 备选 B 非同一选择）。保持决策1/2的会话 canonical 与 run 执行单元，不恢复 run 私有历史；修订决策3/4/5/6/7/8/10及下文非目标中与供给/触发/永久来源占用冲突的策略。完整历史永久保存，当前上下文按实际请求容量有界派生；当前任务、作者原话、未闭合责任及来源资格保护与回查先于容量。较早作者消息/旧 checkpoint 不要求每次随 wire，但必须有合法供给、可发现与读取路径；不足时明确停等不静默删除。确定性整理优先、必要摘要、同源收益与有限停止；原响应恢复、物理执行审计、取消/并发保护不降级，不把一次物理执行占用等同材料永远不能合法整理。资格与供给、三 wire、作者采纳与权限边界保持。

依据：R19 实际 G6 11个 checkpoint 后业务 input16382→59381（32K维护预算，非模型实际容量），第16轮真实持久化失败但无新摘要，原随机串行门停止。应证明有界治理而非压缩次数或特定模型调用。详细契约 [VS-00L §20](../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#20-有界会话工作上下文2026-12-05作者确认方案-b前向重构契约) 为唯一真源，VS-00M §13 交互衔接，[B94](../../../tasks/slices/B94-bounded-authoring-context.md) 执行/证据。原决策按当时事实保留，本次未实现、不标 PASS。


## 2026-12-06 工作集供给结构裁决

作者在审查 CP3b 的逐项裁剪倾向后批准按方案 B 的目标结构继续研发。保持 2026-12-05 决策，不再以完整历史默认装配、发现膨胀后补充删除规则作为实施路线。**历史事实、当前有效状态与实际模型工作集是三个不同职责，不是三套持久状态。** 会话 canonical 永久保留；当前权限、目标、预算、作品事实与未解除责任由既有权威 owner 提供；按当前操作主动构建必要底座及有界工作集，模型通过现有只读探索按需求证。RequestIR 只描述本次实际采用的模型请求，Provider 投影只负责传输表达；执行/恢复只追加真实事实，不以缩减请求覆盖历史。容量治理仍使用 CP1/CP2 同源计量、准入及必要摘要机制，不替代供给选择。

dev-03 原请求 45891 token；两次局部优化仅在真实原件反事实计量降至 38081，原生失败不变。局部收益不证明目标结构成立。先在真实判断与原生工具交换的共享执行边界完成历史/请求分离、保护及来源消费者迁移，再退役字段比较式裁剪；不为已提交实现保留兼容轨。自由文本跨轮责任尚不能证明全部由现有 owner 表达，不得自动宣告完成或移除其必要原文；核实责任归属前保守供应/明确停等，不创建通用承诺库。完整实施及原 CP2/4/5、R19 未闭合义务见 B94。

本次详细契约只在 [VS-00L §20.8](../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#208-统一工作集供给结构2026-12-06) 维护；VS-00M §13 只衔接交互语义。原 ADR 决策与历史证据不改写。此裁决冻结目标职责与迁移方向，不代表生产实现或验收完成。

## 2026-12-06 会话级工作窗口生命周期复核

作者按统一主 Agent、UA-01 §6.1 与 B91 的 N 轮 N 步设计重新核定 B94，确认上下文整理归 **Session**，不是归持续运行的 AgentRun。Session 是连续创作上下文及整理作用域；Run 管目标/权限/预算及执行，Round/逻辑模型 Step/Attempt 保持原职责。整理作用域与执行归属分开：Run 内请求前是现有触发方式，不是领域所有权；两个 Run 之间、恢复后或真实显式整理也可有合法触发，但不要求空闲自动整理、不虚构创作 Run/作者输入/预算。无合法执行与提交 owner 不冒充已整理。现 run-bound 持久入口尚需核定，不能声称已支持无活动 Run 的独立提交。

采纳会话派生连续工作窗口方案 A：复用唯一 canonical、有效 checkpoint、真实新增材料和当前有效状态，普通调用延续窗口，合法整理改变表示而非原文或执行身份。正常供给与维护候选共用同一窗口/保护语义；不从完整历史重复选择已经退出供给的材料，不无限累加旧整理表达，不让应用按作者意图猜创作相关性。完整历史重放可用于派生，性能有实际证据才考虑可丢弃的局部增量缓存（方案 B）；不采用第二持久工作窗口（方案 C）。先以实际准备体测量 100/500 轮历史规模基线，定位承重材料，再收敛 R2/R3；保留 R1、真实计量/恢复与原文回查成果。业务责任是保护约束，缺证保留原话，不将全面状态治理纳入 B94。

本裁决前向细化并取代上方 2026-12-06 供给结构中以单请求/Run 为上下文管理中心的含义。唯一详细契约仍为 [VS-00L §20.8](../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#208-统一工作集供给结构2026-12-06)，执行证据与未签义务见 B94。原 FAIL 与历史决策不改写；设计通过不等于实现、原生或容量验收。

**2026-12-06 最新任务范围裁决**：作者明确将长历史合法退出与有界工作窗口独立立项 [B95](../../../tasks/slices/B95-long-history-bounded-supply.md)，从 B94 迁出尚未闭合的旧作者原话安全替代、100/500规模目标及该新机制真实消费验收。B94 继续完成已有机制与原 G6 的剩余完整责任，R19 仍依该 DoD，B95 独立排期且不反向阻塞二者。此为任务范围调整，§20.3/20.7/20.8 的保护、原文、真实来源与有界目标不变；未授权任何自动删除策略、不把旧缺口当完成。

## 2026-12-06 正常历史增长与技术兼容再裁决

作者确认：真实作者输入及交互是连续会话材料，未整理的作者原话默认随窗口自然保留。正常供给治理只消除结构性重复，不按消息年龄、Run 终态、token 数或历史轮数裁去真实材料。确有实际维护触发时才考虑合法替代，并保持作者字节、有效意图、未解责任及真实回查；应用软维护目标不是物理上限或产品通过的无条件数字门槛。已合法提交的整理仍沿窗口演进。详细判据归 VS-00L §20.3/20.4/20.8。

作者同时要求退役摘要 v1/v2 的运行时兼容。新旧均只允许当前 v3 生产、验证和恢复，不为历史技术格式保留解释分支。原历史验收与作者创作原件必须保留；已存在的旧派生整理若影响实际继续使用，须按事实制定一次性数据处置方案，不能偷偷跳过失效 checkpoint 或改写真实 Provider 原响应，不授权删库、迁移或覆盖作者数据。旧版本明确不支持，不能把无法解释的历史当成空历史。本裁决前向替代旧历史兼容承诺，原事实证据不变。

## 非目标

- 不改变工具事实读取与只读探索语义（仍按需求证，不预装全集）。
- 不改变采纳门/确认交接/作者主权边界。
- 不引入隐式压缩或"每轮最小上下文"（后者会使压缩失去对象，与第 3/5 条矛盾）。
- 不改变作者可见面安全要求、失败静默、幂等恢复。
- 不把诊断报告当作实现授权；本 ADR 已 Accepted，实施授权按承重 slice 任务文档（B81）。

## 考虑过的方案

- **方案 A（采纳）：会话级 canonical 创作上下文。** session 承载跨 turn 连续历史；run 为执行单元；压缩作用于会话历史；每轮请求由会话派生；事实材料经工具读取。解决跨轮连续性、D8 类风险、压缩/G6 可达性、审计对象缺失。
- **方案 B（不采纳，仅记录）：保留 run 级 canonical + 显式会话摘要材料进入请求。** 能缓解连续性，但压缩仍无对象、G6 仍不可达，且形成"展示流摘要 vs 事实源"双轨缝合。
- **方案 C（不采纳）：重新定义产品为单轮执行器。** 与愿景 §2.1 的"会话结构是核心"冲突，除非作者重新裁决愿景。

## 最终决策

采纳方案 A（2026-11-08 作者批准 → Accepted）。

## 决策理由

1. **愿景对齐**：§2.1 明确会话结构是产品核心，作者诉求跨 turn 存续（D8 判例）；§2.4 要求观察证据进入后续请求、复用统一 AgentRun 的观察/恢复/留痕——二者都要求 session 级连续上下文。
2. **同构性**：对话是工作面、事实材料经工具读取，与外部成熟工具同构；对齐范式比自造模型更可靠。
3. **缺陷闭环**：诊断报告的 P0-1（跨轮上下文断裂）、P0-2（会话级事实源缺失）与 P1-1（压缩/G6 不可达）在本方案下被直接消除，而不是被打补丁掩盖。
4. **证据分层**：G6 可在真实多轮会话中自然取证（修复前失败=缺陷证据），不再需要构造异常路径或专用 fixture。

## Contract 影响

- VS-00L §16.1「单一 canonical 会话边界」、§16.6「已有会话保留全部消息」、§16.12（transcript 持久化身份/恢复）需按本 ADR 的 session/run 职责修订落地说明；第 100 行「长会话 checkpoint 压缩」与第 222 行 G6（长会话 + checkpoint）语义保持不变，补齐"覆盖 turn 范围"的落地。
- §18 自动维护：触发仍为安全点 + 上下文压力，但作用域为会话历史（跨 turn），不再受"更早作者回合"限制（后者是实现自加约束，契约未要求）。
- ADR-0033 决策 1/7（AgentRun 为事实源、显式压缩）**原则不变**，批准后同步补充"canonical 历史作用域 = 会话；run 为执行段"的落地边界说明，并在其变更记录登记。
- 作者可见面无技术词、失败静默、幂等、canonical 不删改等既有条款不变。

## Umbrella 边界影响

- `novel_application`：`AgentRunServer`/`AuthoringSession`/`JudgmentProtocol`/`TranscriptCompaction` 的上下文与压缩作用域调整；`new_transcript` 不再重置上下文，改为从会话历史派生。
- `novel_persistence`：会话级 canonical transcript 的存储、身份、恢复与追加校验（取代/扩展 run 级私有列）；迁移与恢复幂等。
- `novel_common`：Request IR/Compaction 契约族保持；可能新增"会话派生上下文"所需的纯契约（不引入 I/O）。
- `novel_agent`：三类投影不按 run/session 变化，投影输入仍来自 Request IR；能力事实单一派生不变。
- `novel_web`：TurnResult/历史回查与 canonical 会话对齐；作者可见面无验收感知逻辑。
- `novel_test`/`novel_e2e`：夹具与验收从会话作用域构造，不再依赖 run 级异常路径。
- `novel_telemetry`：不变。

## UI / Trace / Replay 影响

- 作者消息流与 canonical 会话历史对齐（展示不再独立于事实源）；细条/展开/回查以会话 canonical + checkpoint 为准。
- Replay/Why 以"会话 canonical + run 引用"定位，保持默认不调模型、不返回私有推理。
- 前端不新增验收专用逻辑；外部自动化仍以真实页面多轮操作取证。

## 垂直切面证明（验收）

按 B71 验收分层执行，不代签：
1. **机制层**：会话历史派生请求、窗口压力投影、covers/turn 范围、保留最近 K、未完成不压缩、幂等恢复、三类投影一致。
2. **页面层（真实 Tauri 页面 + 外部自动化）**：真实作者多轮会话（跨 turn 连续）→ 自然触发压缩 → 作者可见细条/展开 → 压缩后真实请求携带正确会话事实（G6 判据）；修复前失败=缺陷证据，修复后通过=闭环。
3. **模型行为层**：实模多轮会话的压缩触发与上下文连续性；真实模型行为不代签、不与机制证据混报。

## 迁移与兼容

- 项目未发布：不做历史兼容；旧 run 级 transcript 私有列与旧 `:session_transcript` 材料在落地 slice 中迁移或删除；只读历史证据保留在 `artifacts/`。
- 分阶段承重 slice（批准后按项目节奏）：
  1. 会话级 canonical 历史（存储/身份/恢复/追加校验）；
  2. 每轮请求由会话派生（完整历史 → 窗口压力投影）；
  3. 压缩作用域与触发（会话历史、安全点/压力）、作者可见面与回查；
  4. 三类投影/恢复幂等 + 审计/回查；
  5. 真实页面多轮会话验收 + G6 取证；
  6. 旧语义退役与清理（保持 clean）。

## 后续工作

- 本 ADR 已 **Accepted**；实施按承重 slice 分阶段落地（B81 CP1–CP6）。
- 未实现前不代签、不把本文当已交付；诊断报告与本文不构成实现授权。

## enforced_by

- `docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md`
- `docs/design/adr/ADR-0033-authoring-run-transcript-request-ir-v3.md`
- `tasks/slices/B71-provider-message-fidelity.md`
- `docs/design/notes/2026-11-08-session-level-product-deviation.md`
- `tasks/slices/B81-session-canonical-authoring-history.md`

## enforcement_gaps

- 实现层由 [B81](../../../tasks/slices/B81-session-canonical-authoring-history.md) CP1–CP6 承接（决策/条款 → CP 的逐条映射见 B81 §7.4）。**2026-11-11 复核：CP1–CP6 全部 done**（实现/证证据见 B81 §7/§12）；已知缺口（C9 内部标识泄漏由 B86 跟踪、G6-1/G6-6 无 runner 机械断言、读取规模边界）见 B81 §9。
  - **2026-11-08 CP1 已落地**（决策 1/2/9 的事实源与旧列退役部分）：`NovelPersistence.AuthoringSessionLog`（唯一会话 canonical 存储边界；`authoring_session_messages` + `authoring_run_segments`）、`NovelApplication.AuthoringCheckpoint`（会话段读写、身份/版本/可回读校验）、`AgentRunLog.commit_snapshot/2`（单事务追加 canonical 段，`mode: :immediate`）、`AgentRunPersistence.snapshot/4`（`authoring_segment` 投影）、`AgentRunService` 恢复路径与 `AuthoringReplay` 回查迁移；run 级 `agent_runs.authoring_transcript` 列按未发布原则退役。CP1 行为不变（请求仍由 run 内结构派生），CP2 起才改变请求派生；验证见 B81 §8.1.6/§11。
- 生产已接入会话级存储、请求视图与跨 run 压缩；交错顺序、压缩后真实请求、重启与故障恢复证据见 [B81 §12](../../../tasks/slices/B81-session-canonical-authoring-history.md#12-2026-11-11-完成度复核)。
- 旧 `:session_transcript` 材料类型与旧装配链的退役范围需在 B81 CP6 中逐项核对消费者；压缩的**作者可见显式入口**仍待作者产品设计授权（B81 §7.4 已显式登记为未授权项，ADR-0035 不改变该边界）。

## R03 持久写入的纯校验归属

`AuthoringSessionIntegrity` 统一承载 canonical 段及 durable checkpoint header 的纯结构、版本和运行身份规则；`AgentRunLog` 只编排真实任务/段查询、写事务和失败回滚。将原 `validate_new_checkpoint_header!` 的既有判据迁入该纯规则 owner，原错误码、判定顺序、允许省略 header 的状态更新和 v2 拒绝均保持，不新增校验器或第二入口。现役消费者仍是 `AgentRunLog.commit_snapshot/2`，由原 durable 写入/回滚测试验证，不通过提高规模基线或缩减规则满足门禁。

## 变更记录

- 2026-11-08：草案创建（Proposed）。输入为产品级偏差诊断 `docs/design/notes/2026-11-08-session-level-product-deviation.md` 与作者对同构性/工作面的纠正。
- 2026-11-08：**作者批准 → Accepted**。同步修订 VS-00L 落地说明（§16.1/§16.16/§17/§18，Frozen 判据不变）与 ADR-0033（§11 作用域落地边界）；后续按承重 slice 分阶段实现，未实现前不代签。
- 2026-11-08：登记实现承接任务 B81（CP1–CP6）与契约/ADR 实现目标映射（B81 §7.4）；enforced_by 增补 B81。
- 2026-11-08：状态表述一致性修正（Proposed 残留 → Accepted 口径；不改决策内容）；修正 VS-00L 行号引用（第 100/222 行）与 B81 相对链接；按 §Contract 影响补 VS-00L §16.6/§16.12 落地说明（Frozen 判据不变）。

# VS-00F 五本账与三态对账（M3 主 slice）

- 状态：**todo（2026-12-09，恢复长篇审读与作者裁决的产品任务）**。本任务负责回答作品原先怎么计划、已采纳正文实际写了什么、承诺兑现到了哪里。下一步见[长篇审读与裁决](#长篇审读与裁决)。[ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 已取代五种账本状态机及独立对账子系统的架构决策。
- 类型：Domain Ledger Slice（领域层，M3 阶段主任务）
- 启动日期：2026-07-21
- 所属契约：`docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md`
- 上游：`08-novel-element-model.md`（§10 授权冻结/§11.2 立项指令）、`domain/25`（提炼钩子信封）、`VS-00C`（CP2 四栏摘要 + CP4 章计划 = 提炼数据基础，均已闭环）、`VS-04`/ADR-0010（采纳边界）
- 领域拉动：M2 达标跑 Q5 实证（要角/题材随扩章批漂移，`tasks/NEXT.md` 2026-07-21 缺陷账）——07-19 复盘"机制层只在被领域要素拉动时才动"的正向案例

## 长篇审读与裁决

大纲说主角会守约，正文却已写出他违约。两份材料都可以是真的，偏离也可能是作者写到这里才发现的好转折。项目要让作者看到具体出处后选择改大纲、改正文、接受偏离或忽略误报。仅检索出两段话，仍把识别差异和作决定的全部工作留给作者。人物弧光、冲突、读者与角色分别知道什么、情绪变化、对读者的承诺，都是可能跨章累积的审读内容。[小说要素 §4.5、§5](../../docs/design/08-novel-element-model.md#5-三态与对账) · [AU-13 作者场景](../../docs/design/acceptance/author/AU-13-ledgers-and-reconciliation.md#1-我能做什么)

在[同书连续创作](VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)中，按产出标准每 10–20 章检查一次，作者也可主动发起。选一条能对照大纲与已采纳段落的承诺，指出截至目标章的兑现程度和证据范围。作者选择保留有意偏离，后续审读应尊重该决定。选择修订时先提交可审阅的候选，采纳前原稿不变。材料不足时说明已查范围。首例可通过同一创作伙伴按需阅读完成，若在真实书稿上反复漏掉重要偏离或作者无法追查来源，再评估哪一维需要专门维护。[愿景 §2.4](../../docs/design/00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板) · [产出标准 §4.4](../../docs/product/novel-output-milestones.md#44-连续性标准)

前向适配沿 [VS-00F 的统一主 Agent 审读路径](../../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md#统一主-agent-下的审读路径)。实际取材、意见、裁决和后继修订分别绑定其真实来源，优先复用会话交付、档案读取及采纳事务。

下列 CP0–CP4 是原五账实现及其历史验收记录。

---

## 0. CP 序列（契约 §7）

| CP | 范围 | M2 验收靶 | 状态 |
|---|---|---|---|
| CP0 | 契约冻结（rev2）+ ADR-0026 + 同批文档修订（25 §5/§8.1、ADR-0018 白名单、00c 回填、schemas 登记、ui/43 §5、AU-13 立档；ADR-0024 修订按拍板④留 CP2+ 按需） | — | **done**（2026-07-21） |
| CP1 | 弧光账最小闭环（信封落地 + arc 提炼/漂移规则 + 自动通过 + archive_read(ledgers) + writer 投影段） | 凌渊 STALLED 被账面暴露 | **done**（2026-07-21：后端 + M2 重放 PASS + 真实 Tauri `au13-arc-ledger-roundtrip` 首轮 PASS） |
| CP2 | 承诺账 + 信息账 + 全量对账报告首版 + 裁决 roundtrip。最小实现步（checkpoint 不缩验收范围）：**CP2a** 两账对象化+增量提炼扩展（genre 承诺条目锚定词来自作品档案自身、正文/摘要前指扫描→LEAKED 条目）+ 对账规则纯函数（R1 弧光停滞/R2 无设计接管/R3 genre 承诺偏移/R4 前指泄露）+ M2 重放实证；**CP2b** reconciliation_report_artifact 物化（TENTATIVE/单活跃/SUPERSEDE 链）+ 章数节拍触发（默认 10，简版；profile 化按契约 §7 归 CP4）+ 作者可见面（ledgers 探索面附最新报告）；**CP2c-1** 裁决服务核心（四处置/裁决态转移/报告记账/双保险）；**CP2c-2** 作者入口（裁决面入册 ADR-0024 或档案页 correction intent）+ revise_* 生成联动（VS-00E §8）+ SC-AU13-B1/B2 场景 | 题材漂移产出 BROKEN 候选；"第60章前指"泄露被报告（CP2a 重放即测）；SC-AU13-B1/B2（CP2c） | **CP2a done**（2026-07-21：重放 PASS——承诺账立账/前指 LEAKED/扫描 5 偏离[3 停滞+genre BROKEN 候选+前指泄露]；证据 artifacts/ledger-replay/m2-replay-cp2a-2026-07-21.txt）；**CP2b done**（2026-07-21：重放 PASS——报告 TENTATIVE 物化 5 偏离、latest 可读、探索面附报告；节拍=seq 整除 10 触发；证据 artifacts/ledger-replay/m2-replay-cp2b-2026-07-21.txt）；**CP2c-1 done**（2026-07-21：LedgerAdjudicationService 四处置+域层 @adjudication_targets 双保险+报告全裁决转 ACCEPTED；M2 报告真实裁决重放 PASS——凌渊 accept_drift→DRIFTED、前指 dismiss、二跑扫描不再重复报警[偏离 5→4，契约"同类信号不再报警"实证]；证据 artifacts/ledger-replay/m2-replay-cp2c1-2026-07-21.txt。**登记**：dismiss 的 Experience Engine 收编——33 尚无运行时代码[07-21 盘点]，现落 ledger.dismiss.done 结构化证据日志作 runtime evidence，Engine 落地时收编本日志族，不发明第二套回路）；**CP2c-2 并入 CP4**（作者裁决入口按拍板④=档案页起步，档案页 Ledgers 模块本就在 CP4——入口+revise 生成联动+SC-AU13-B1/B2 随面板批一体交付，避免发明第二套入口） |
| CP3 | 冲突账（主线条目+设计角色驱动推进：推进/高潮/转折章采纳即主线推进，ACTIVE⇄DORMANT 机械）+ 情绪曲线账（intended=plan_direction.emotion vs realized=摘要情绪栏，二元词重叠判 MATCHED/DEVIATED/UNPLANNED——M2 实测 54/15/6）+ 探索面聚合呈现 | 主线停滞/情绪偏差可查 | **done**（2026-07-21：重放 PASS——情绪曲线 54 MATCHED/15 DEVIATED/6 UNPLANNED 与离线测量一致、主线 ACTIVE last_advanced=74、探索面聚合呈现；证据 artifacts/ledger-replay/m2-replay-cp3-2026-07-21.txt） |
| CP4 | 最小实现步：**CP4a** 规划消费账面（plot_outline 注入五账规划摘要+延续性要求，progress_state 同通道；prose 文案随迁 app 侧）；**CP4b→并入 CP4c**（2026-07-21 承重裁决：profile 化的第一真实消费者=显式发起入口，入口在面板批——无 consumer 不先建 profile）；**CP4c** Ledgers 面板+作者裁决入口[原 CP2c-2]+revise 生成联动+SC-AU13-B1/B2/C1（前端批） | 下次百章狗粮：漂移 30 章内被拦截 | **CP4a done**（2026-07-21：投影渲染单测 2 项+plot_outline flow 注入 ledger_reader；产品级效果随下次狗粮清算）；**CP4c-1 done**（2026-07-22：①用户拍板创作语境命名——用户可见「脉络/审读」，内部契约名不动（ui43 §5.0.1 映射表+Pencil 原型 43§5-9-threads-panel [uyZGw]，基准=当前真实面板+整合红线：审读行并概览/进度态不复制对象列表/处置复用既有动作链）；②后端 LedgerViewService+channel get_ledger_threads/get_review_report+author_action adjudicate_finding 专属 clause（面板作者动作，幂等走 receipt；revise_* 返回 follow_up 由前端回对话流发修订意图）+repo 非 UUID 守卫；③前端「脉络」tab（五脉进度行+审读报告卡逐项四处置+概览审读行+待处置角标+底部发起全书审读）+**对话区限最大列宽修复**（用户反馈：面板收起时左右消息拉满全宽）；④用户可见字串全链改名（探索面/模型侧 digest/driver 断言）。验证：后端 1245+前端 396 测试 0 失败、I1/I2/I3、xref/arch、快扫触碰清零、真实 Tauri au13 复跑 PASS。**CP4c-2 done**（2026-07-22：`ledger_reconciliation_v1` AgentRun profile 落地——flow 镜像 readonly_batch 只读纪律（模型只起草计划两段式 ×2，规则判定与报告物化全程机械=reconcile 步调 CP2b materialize，恰一 tentative 报告走 repo；turn 文案 app 侧事实口径引导「脉络」页，失败诚实失败）；登记 AgentTaskProfileRegistry+规划器步目录+budget+stub/slice_verify 计划 clause；channel `start_full_review` 作者动作起 run 异步于 turn 主链；面板「发起全书审读」按钮改发该动作（其余 tab 仍意图发起）。runtime 测试 2 项（恰一次物化/诚实失败）+channel wire 测试+全门绿+au13 复跑 PASS）。**CP4c-3 done**（2026-07-22：SC-AU13-B1+C1 并场景 `au13-review-adjudication-roundtrip` 首轮链路即通——面板只读视图（五脉+停滞 chip+诚实空报告+只读提示）→显式发起真实 ledger_reconciliation_v1 run→报告 4 偏离→四处置各一例（accept_drift 即时已处置/dismiss 进 ledger.dismiss.done 证据日志/revise_design+revise_prose correction intent 走真实 user_message）→全处置后报告转 ACCEPTED、活跃报告诚实清空；SC-AU13-B2 场景 `au13-revise-prose-sibling`——revise_prose 处置→改写意图（产品文案带"改写…正文草稿…保留原稿"）→判断纪元 CP4 严格裁决下直接产 tentative sibling 修订候选（采纳边界保护，无需确认卡）→阅读投影仍显 seed 原稿（原稿保留实证）。两场景真实 Tauri PASS。顺带修 slice_verify 判定优先级：创作动词（改写/重写/续写/正文草稿）压过查账词（审读/脉络），否则修订意图被误判探索）。**余项**：收起态 rail 待处置计数（小件，登记 NEXT B 项）；定期化 LongRunTask 关联（ADR-0021 A20，随定期化需求）。**顺带 A/B 实锤既有 driver 债**：au12-correction-intent-roundtrip 在 pre-CA01 基线即失败（判断纪元 slice_verify 判 direct_reply，与 p1-chapter-draft-generation 同族，07-06 迁移债），非本批回归 |

---

## 1. CP1 开工检查（承重六问，契约冻结后生效）

- **Contract**：`NovelDomain.LedgerEntry`（契约 §2 信封 + arc payload/状态机，status UPPER_SNAKE）、`hook.UPDATE_LEDGERS`（25 §5 UPDATE_ 族扩员）、`ledger_update_artifact`（25 §8.1 维护家族，复用公共信封字段）、自动通过=系统发起 TENTATIVE→ACCEPTED（ADR-0019 INV-1 合规，LOW 风险门槛）、投影认领 VS-00C §3.0 `progress_state_packet` 槽；schemas 登记 `foundation/ledger_entry.json`+`enums/ledger.json`（x-adr/x-source，入 README 索引与 codegen）。
- **Invariant**：契约 §5 I-L1（证据锚定）/ I-L2（采纳边界，权威账面只经采纳变更）/ I-L3（探索可达同批）/ I-L4（漂移规则确定性）；既有 I1/I2/I3 场景不变量不破。
- **Boundary**：novel_domain（纯 struct + 漂移规则纯函数）；novel_persistence（ledger_entries 表 + repository）；novel_application（提炼编排 + 对账服务 + archive_read 面扩展 + writer 投影段）；novel_web（账面查询经既有 Channel 入口）。**不改**：judgment 协议、AgentRun 主链、采纳通道本体（复用 author_action）。
- **Consumer**：第一消费者=writer 上下文组装（出场角色弧光条目进 prose 简报）；第二=判断循环探索翼 `archive_read(ledgers)`；第三=对账报告的作者裁决动作。
- **Proof**：域层纯函数单测（状态机/漂移规则）+ 提炼编排测试（stub）+ **M2 75 章书重放验证**（狗粮库 `tmp/dogfood-db/` 现存 101,421 字真实数据：对其跑增量提炼+全量对账，断言凌渊条目 stalled、无设计接管线被报告——真实素材优于合成 fixture）+ I-L1/L2/L3 机器断言。
- **Acceptance Driver**：外部自动化驱动真实工作台：采纳一章正文 → 账面更新候选出现 → 作者采纳 → 档案/探索可查该账目 → 下一章写作简报含相关弧光条目（网络帧+UI 断言）；产品代码零验收感知。

---

## 3. CP1 实施记录（2026-07-21）

**已落地（后端全链）**：`NovelDomain.LedgerEntry`（信封+I-L1 构造校验+弧光机械规则
纯函数）；`ledger_entries` 表+`LedgerRepository`（upsert 走 TENTATIVE→ACCEPTED
两步仪式守 ADR-0019 INV-1，I-L1 持久化双兜底）；`LedgerMaintenance`（确定性
提炼=摘要人物栏 roster 名/别名匹配、停滞窗口锚定采纳章 seq、失败容忍、
ledger.update.* 业务日志）挂在章摘要维护后同任务串行；`archive_read` 第 9 面
`ledgers`；`progress_state` 投影走 tool_input→CreativeRequest→real.ex 段
（含"不得在正文引用状态词/章号"反泄漏约束——Q2/Q3 修向的首个落点）。

**验证**：单测 12 项（域 5/维护 4/仓储 3）+ 全量 1221 测试 0 失败 + xref/arch +
I1/I2/I3 + 静态扫描触碰文件 0。**M2 75 章书重放 PASS**（`scripts/
vs00f_ledger_replay.exs` 对狗粮库副本重放 69 章摘要）：凌渊 STALLED@25、
凌云 STALLED@52、沈墨 STALLED@47、林浩/柳烟/沈逸 ON_TRACK@75、韩晟零出场
零条目（不凭空记账）——**机器账面完整复现人工 Q5 审计**；I-L3 实证（facet
同源可查 6 条）。证据：`artifacts/ledger-replay/m2-replay-2026-07-21.txt`。

**实施中的契约微调（数据驱动，登记备案）**：弧光状态机 `ON_TRACK ⇄ STALLED`
为机械双向（出场解除停滞条件属记账事实，非漂移裁决；DRIFTED/RESUMED 仍
裁决专属）——契约 §2.2 单向箭头据此放宽，域模块注释为准。

**SC-AU13-A1 已闭环（2026-07-21，真实 Tauri 首轮 PASS）**：场景
`au13-arc-ledger-roundtrip`——采纳第1章（桩正文织入 roster 角色林岚，复刻
真实模型带 roster 即用之的行为）→ `ledger.update.done sighted=1` → 账面
问句判断走探索面 archive_read(ledgers)，回复逐字引用真实账目「弧光账·林岚：
ON_TRACK，最近出场第1章」且页面可见 → 第2章写作请求携带账面投影
（`context.progress_state.done entry_count=1`）。九事件链全齐 + evidence/
behavior 双 handler。证据：`artifacts/slice-verify/au13-arc-ledger-roundtrip-
tauri/summary.json`。配套 test-support：slice_verify 四栏摘要 clause（正文
首行归人物栏）+ opening_body roster 织入 + 探索路由 账面→archive_read
(query=ledgers)。

**剩余登记（CP1 已 done，随后续 CP/债务批处理）**：
- StateTrace 留痕（契约 §3.2）：账面权威变更暂只有业务日志，与章摘要维护同病（先例本就缺 StateTrace），随维护 trace 债一并补（不阻 CP1）。
- M2 重放的 roster 为测试夹具注入（狗粮 seed 无角色采纳），生产 roster 来自
  角色采纳链路——不影响规则验证，登记素材边界。
- 阈值校准：8 章在 M2 书上表现合理（三个消失角色全中、零误报），维持默认。

## 2. 决策记录

| 日期 | 事项 | 状态 |
|---|---|---|
| 2026-07-21 | 契约 Proposed：LedgerEntry 统一信封（非五表）、两级对账节拍、处置四枚举、CP1 选弧光账 | 被 rev2 取代 |
| 2026-07-21 | **rev2（用户要求全树先例排查后重写）**：三个并行代理扫全部 142 份设计文档产先例映射（契约 §9 复用 vs 新造总表）。主要修正：投影改认领 VS-00C §3.0 progress_state_packet 既有槽（撤回 execution_brief 塞入方案）；两 artifact 归 25 §8.1 维护家族并与 continuity_warning_artifact 切分；自动通过定义为系统发起 TENTATIVE→ACCEPTED（ADR-0019 INV-1）并首次契约化 25 §9.3 policy；revise_prose 复用 VS-00E §8 修订机械；dismiss 接 Experience Engine（33）与 feedback_patch 切割；裁决面认领 ADR-0024 入册纪律；status 枚举改 UPPER_SNAKE；修正"08 §4.4"失效引用（正确出处=产品里程碑 §4.4）；新画质量门 vs 账本对账分工表（31 §6 五处重叠首次画线）；验收开新 AU-13 家族。开放问题 5 项见契约 §8 | 待用户拍板冻结 |

## 维护 StateTrace 后续 checkpoint

- 状态：**todo（维护及裁决的持久留痕）**。作者需能在重开后查到谁改了什么、基于哪版材料、改前改后结果如何。11 月 13 日作者要求最小持久记录，只有现有持久事实无法承载时才考虑新实体。随 [B67](B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 取一个系统维护样本，随裁决取一个作者动作样本。核对成功变更、重复操作及回滚的真实后果，回看时不重发模型请求或再次写入。记录是否能解释变化由本小节验，当前事实是否正确由业务任务验。先核最少须持久保留的事实，旧五账专用表与独立回放栈继续按 ADR-0037 退役。[追溯设计 §10–11](../../docs/design/06-memory-context-and-trace.md#10-statetrace-与-memorytrace)

以下为此前 CP 的设计、决策及盘点原始记录。
- 来源：本文件 CP1 剩余登记、[VS-00F 契约 §3.2](../../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md#32-增量更新的自动通过首次契约化-25-93-policy)、[全量对账 B05/E10](../2026-10-27-design-to-execution-reconciliation.md#42-契约adr-与-schema)。权威账面每次真实变更须有 StateTrace；业务日志或面板可读不能替代权威变化回放。
- 下一步：从章摘要/账面维护及作者裁决的实际入口盘点变更、事务结果、现有 StateTrace producer/存储/读取方，确定哪些已有记录、哪些只有业务日志，再冻结同源追踪与失败矩阵。该盘点不修改旧记录、不预建第二 trace 系统。
- 完整后果：覆盖系统发起与作者发起两类合法权威变更，真实前后状态、来源与作品/会话/turn 关联可追溯；失败/回滚不产生虚假权威 diff，重复请求不重复变更；既有 Replay/Why 消费保存的事实，回放无 provider 调用与生产写入。章摘要维护的同源缺口若仍存在，须明确同批修复或具体承接，不能只补一处日志便关闭维护 trace 债。
- 证明：局部转换/回滚/幂等/引用隔离测试，加外部真实工作台触发维护或裁决→持久 StateTrace→作者可见回放的场景证据；脚本直接写 trace 或只读日志不算产品闭环。实施前补齐该 checkpoint 的七问与具体 driver；产品代码不增加验收感知逻辑。
- 依赖与边界：复用已有 StateTrace、采纳矩阵与真实回放入口；B43 的统一裁决及 B45 的必要契约按消费者协同，本项不替它们产生 decision 或全量整理 schema。五账其余 schema 先核真实 wire consumer；R2/design_ref、定期 durable 对账和 dismiss/Experience Engine 仍按原条件，不因本项入队自动开启。

### CP0 盘点（2026-10-31）

| 变更来源 | 真实写入 | 现有 trace | 可回放性 | 缺口 |
|---|---|---|---|---|
| 作者采纳/覆盖/编辑（AdoptionWorkflow） | adoption writer 持久化 + TurnResult `adoption_state.resolved`/`projection_refs` | `state_trace_refs` 嵌入 TurnResult，`trace_status: :summary_level`；ref 为 `state_trace:<turn>` 合成串 | Why/Replay 读取 TurnResult 内 refs；无独立 StateTrace 行可查询 | 前后状态、mutation receipt 只有摘要；跨进程/重放只能靠 TurnResult 保存副本 |
| 系统账面维护（LedgerMaintenance） | `ledger_entries` upsert（弧光/关系/信息/承诺/情绪） | **无 StateTrace**；仅 `ledger.update.*` 业务日志（ADR-0018），失败降级为 `{:degraded, reason}` | 不能按 trace 回放前后值/来源；业务日志不能替代权威变化回放 | 需要同源 trace 或明确“维护变更不承诺逐条 trace”的边界 |
| 作者裁决（审读/consolidate） | ledger 更新 + review report | 通过 adoption/turn trace 部分关联；维护派生变更仍走 LedgerMaintenance | 部分 | 同上 |
| 章摘要维护 | draft/summary 持久化 | 摘要 revision_base/source_ref 在维护输入与账 source_ref；无 state trace | 部分 | 摘要变更本身无前后 trace |

**关键事实**
- 现有 `state_trace_refs` 是 **summary-level 嵌入引用**，不是持久 StateTrace 实体；`trace_status: :summary_level` 已在代码中显式承认。
- `LedgerMaintenance.run/2` 所有 bookkeeping 走 repo upsert，异常降级业务日志；没有 trace producer、没有 before/after、没有 trace 查询入口。
- 因此本 checkpoint 不是“补一节日志”可关闭；需要先冻结最小可持久 trace 契约（或明确 maintenance 不承诺 trace 的条件），再决定是否新增存储实体/迁移。B67 负责派生账正确性，不能代替 trace。

**CP1 待冻结（建议）**
1. 是否为 maintenance 引入**最小持久 trace**（work/chapter/turn 关联、before/after 摘要或 diff、source refs、mutation receipt、idempotency key）；优先复用现有持久形态，只有不可替代才新建实体。
2. 系统发起 vs 作者发起两类变更的来源/授权字段、失败/回滚矩阵（失败不产生虚假 diff，重复不重复变更）。
3. Replay/Why 消费：只读已保存 trace，无 provider/生产写入；缺 trace 诚实 partial，不用业务日志伪装。
4. 与 B43/B45/B67 的边界：不生成平行 decision、不整理全量 schema、不接管派生账正确性。

**未被本记录完成**：任何实现、schema、迁移、页面或 rollout；本轮仅只读盘点。需作者/ADR owner 对“新增持久 StateTrace vs 明确不承诺 maintenance 逐条 trace”做裁决后进入 CP1。

### 2026-11-13 作者选 A：最小持久 StateTrace

- **决策**：作者选择 A——为 maintenance 引入最小持久 StateTrace 实体，不采用“不承诺逐条 trace”的边界豁免，不延期。
- **最小字段（冻结前确认）**：work/chapter/turn 关联、before/after（摘要或 diff）、source refs、mutation receipt、idempotency key；优先复用现有持久形态，只有不可替代才新建实体。
- **实施前**：冻结 schema/迁移设计（与 B45 协同），补齐 CP1 七问与真实 driver；覆盖系统发起 vs 作者发起两类变更、失败/回滚矩阵（失败不产生虚假 diff、重复不重复变更）。
- **消费**：Replay/Why 只读已保存 trace，无 provider/生产写入；缺 trace 诚实 partial，不用业务日志伪装。
- **边界**：不生成平行 decision、不整理全量 schema；B67 仍负责派生账正确性。
- **下一步**：先冻结 schema/迁移设计并获作者授权，再实施；未授权前不改表。

## B06 分账契约与真实消费 checkpoint

- 状态：**done（2026-10-31 CP0–CP2 完成：三账枚举/DTO schema/safeParse/历史空账正反例 + 真实 Tauri 脉络与审读裁决回归 PASS；读取失败页面外部诱发仍为登记残差）**。
- 来源：[VS-00F §2/§7](../../docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md#2-对象模型ledgerentry-统一信封-分账-payload)、[全量对账 B06](../2026-10-27-design-to-execution-reconciliation.md#42-契约adr-与-schema) 要求分账状态与 payload 的 schema/codegen 承接；不是重新创造五账领域。
- 只读事实：`LedgerEntry` 仍在 Elixir 中分别声明 promise/conflict/emotion 状态；`ledger_entry.json` 的 status/payload 仍为宽泛 string/object。真实消费链已存在：`LedgerViewService.threads/1` → Channel `get_ledger_threads` → `socket.ts` 的手写 `LedgerThreadEntry`/类型断言 → `StructurePanel` 脉络面板。生成的 `LedgerEntrySchema` 与实际投影字段不同，不能将领域信封直接强套到 wire，也不能以存在生成物代替实际校验。
- 下一步：逐账核对现役领域值、更新/读取 producer、持久形状、面板 DTO、探索/规划消费者与历史空值；形成“字段/状态—契约真源—生成物—校验点—真实消费者”矩阵。先判定哪些约束已冻结且有消费者、哪些属于合法局部投影或尚待契约澄清，再决定最小 schema/codegen/适配范围；本次不冻结新字段、状态或阈值。
- 完整后果：沿既有五账语义补齐实际所需的分账契约、同源生成和必要运行时校验，覆盖合法值、跨账错用状态/载荷、缺失/无效数据、历史读取与空账；读取失败不得伪装成成功空账，投影不能获得领域写入权。生成类型须由真实接收/消费点使用，不能只增加 JSON 文件或让领域和 UI 各维护一份枚举。
- 证明：schema/codegen 与实际 wire 的正反例、领域/投影兼容和历史数据测试，加外部真实工作台五账查看及原审读/裁决回归，证明面板继续消费真实来源且无额外权威写入；模型侧若消费受影响字段，同批核对实际请求与观察来源，不靠专用 packet 补漏。实现前补齐七问与具体 driver，局部类型检查不代签完整消费链。
- 归属与依赖：VS-00F 负责五账对象与真实消费者范围，[B45](B45-schema-legacy-governance.md) 协同 schema/生成/opaque/历史兼容纪律；维护 StateTrace 仍由上节负责。本项不冻结 R2/design_ref、不启动 durable/dismiss/Experience Engine，不把“契约缺口”解释成现有全部账面数据均非法。

- 2026-10-30 首批 schema 排期：按 [B45 §7](B45-schema-legacy-governance.md#7-字段与消费者映射交付2026-10-30-纳入队列) 交付本链字段/状态的 producer、转换、真实校验、consumer 与历史兼容映射及具体修改清单；映射不是实际接线完成，不改变本 checkpoint 的完整验收范围。

### B06 CP0 盘点（2026-10-31）

| 账 | 领域状态（`LedgerEntry`） | 现役 payload 键 | producer/更新路径 | 持久/历史 | 面板 DTO 消费 |
|---|---|---|---|---|---|
| arc | ON_TRACK/STALLED/DRIFTED/RESUMED/COMPLETED/RETIRED（机械 only ON_TRACK/STALLED） | last_seen_chapter/last_seen_seq/presence_note | LedgerMaintenance 采纳后记账 + B67 recompute | ledger_entries payload map；旧记录缺 seq/chapter 按读取 | `thread_entry` Map.take → socket 手写 `LedgerThreadEntry` → StructurePanel |
| conflict | ACTIVE/DORMANT/REVIVED/ABSORBED/ABANDONED/RESOLVED（机械 ACTIVE/DORMANT） | line_kind/last_advanced_chapter/last_advanced_seq | record_main_conflict + dormancy/recompute | 同上 | 同上 |
| information | HIDDEN/PARTIALLY_REVEALED/REVEALED/LEAKED | fact/planned_reveal/planned_reveal_seq | plan info 建账 + 前指泄露 + 释放 | 同上；`ledger_information_payload.json` 生成但无真实校验 consumer | 同上 |
| promise | OPEN/PROGRESSING/FULFILLED/BROKEN/RELEASED | promise_kind/content（genre 种子） | ensure_genre_promise；裁决转移 | 同上 | 同上 |
| emotion_curve | MATCHED/DEVIATED/UNPLANNED | intended/realized/seq | record_emotion_curve 每采纳章一条 | 同上 | 按状态计数显示 |

**面板 DTO 现状**：`LedgerViewService.threads/1` 输出 `id/ledger/subject_label/subject_ref/status/payload/source_refs/last_event_chapter`；前端 `socket.ts` 手写 `LedgerThreadEntry`/`LedgerThreads`，无运行时 schema/safeParse；`payload` 为 `Record<string,unknown>`，status 为 string；与 `ledger_entry.json` 领域信封不同（不是 `entry_id/work_ref/design_ref/revision`）。

**缺口/冻结项（CP1 前置）**：
1. conflict/promise/emotion_curve 没有独立 enum JSON（仅 arc/information/ledger 有）；领域硬编码状态集，生成物缺三账状态词表。
2. 面板 DTO 无 schema/生成类型/运行时校验，跨账错用 status/payload 不会被页面校验发现。
3. `ledger_entry.status` 仍是宽泛 string，payload open；信息 payload schema 无消费者。
4. 读取失败与合法空账需区分：当前 `threads/1` DB 异常会冒出而非诚实空；Channel 未在校验失败时给出明确处置。
5. 历史空值/旧 payload 读取需测试；投影不能获得写入权（只读 Map.take）。

**CP1 最小范围（拟）**：补 conflict/promise/emotion_curve enum JSON 或明确由领域生成治理；新增面板 DTO schema（ledger enum + status string + payload open/opaque）并生成前端类型，`get_ledger_threads` 接收处 safeParse（告警容错，不静默改数据）；空账/读取失败/历史缺字段正反例；真实 Tauri 脉络面板查看与审读/裁决回归。

- 未完成：面板 DTO schema/codegen/safeParse、三账 enum 词表、真实页面回归；本记录不冻结新 payload 字段/阈值。

### B06 CP1 实施记录（2026-10-31）

- 新增 enum SSOT：`foundation/enums/conflict_ledger_status.json`（ACTIVE/DORMANT/REVIVED/ABSORBED/ABANDONED/RESOLVED）、`promise_ledger_status.json`（OPEN/PROGRESSING/FULFILLED/BROKEN/RELEASED）、`emotion_curve_status.json`（MATCHED/DEVIATED/UNPLANNED）；`mix codegen.enums` 生成 Foundation 模块，`--check` in sync。
- 新增面板 DTO schema：`foundation/ledger_thread_entry.json`（id/ledger 枚举/subject_label/status/payload/source_refs/last_event，additionalProperties=false）与 `foundation/ledger_threads.json`（五账分组，合法空账=五个空数组，additionalProperties=false），共 44 份 schema；`pnpm codegen:schemas` 生成前端类型。
- 前端：`LedgerThreadEntry/LedgerThreads` 改为 generated 类型；新增 `ledgerThreadsWire.parseLedgerThreads`，schema 校验失败 **显式抛错**（不伪装空账），合法空账/历史缺 optional 字段/合法条目通过；`get_ledger_threads` 接收处使用。
- 测试：合法空账、合法条目、历史条目缺 payload/source_refs、未知 ledger 显式失败、缺分组/非对象失败；frontend 652/652、typecheck/lint 通过；后端枚举全量 mix 1048/0。
- 未完成：CP2 真实 Tauri 工作台五账查看 + 原审读/裁决回归；读取失败在页面显式错误态的证据；模型消费未涉及。

### B06 CP2 真实页面证据（2026-10-31）

- `au12-character-identity-merge` 真实 Tauri 窗口 PASS：打开档案→脉络 tab 显示五条脉络，`arc_ledger_unified_to_single_subject`、`merge_performed_no_adoption_or_content_write` 等断言通过；证据 `artifacts/slice-verify/au12-character-identity-merge-tauri/`。该场景直接触发 `channel.get_ledger_threads.done` 与面板读取，证明 DTO schema/前端解析不阻断真实消费。
- `au13-review-adjudication-roundtrip` 真实 Tauri 窗口 PASS：五账只读面板 + 8 findings 全处置（accept_drift/dismiss/revise_design/revise_prose），审读/裁决回归通过；证据 `artifacts/slice-verify/au13-review-adjudication-roundtrip-tauri/`。
- 合法空账：审读场景覆盖空 report/五账 readonly 视图；非法 DTO/未知 ledger 由 `parseLedgerThreads` 单测显式失败，不伪装空账。
- 残差：读取失败页面显式错误态未被外部故障注入驱动（代码路径为 reject → StructurePanel archiveError，单测覆盖 schema 失败）；模型侧未消费该面板 DTO，未伪造模型证据。
- 门禁：frontend 652/652、typecheck/lint；backend mix 1048/0、enum codegen in sync；两个真实页面场景 PASS。




## 2026-10-30 章节修订派生账面的承接

旧章修订、贡献删除、乱序/过期维护导致当前派生账面不一致的范围由 [B67](B67-revision-aware-ledger-maintenance.md) 唯一承接；本任务的维护 StateTrace 与 B06 契约继续负责各自范围。trace 可追溯、schema 可解析都不能代签派生值正确，也不以新任务取消本任务历史或条件项。

## Experience 条件余项转交（2026-10-30）

原 dismiss 日志在 Engine 出现后的经验收编转由 [B68](B68-experience-rule-governance.md) 承接其证据/提炼/审阅/规则生命周期，本任务只负责自身审读事件真实且可追溯；当前仍不启动 Experience Engine，也不将日志留痕写成经验闭环已完成。

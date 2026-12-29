# VS-00F 五本账与三态对账（M3 主 slice）

- 状态：**todo（2026-12-09，恢复长篇审读与作者裁决的产品任务）**。本任务负责回答作品原先怎么计划、已采纳正文实际写了什么、承诺兑现到了哪里。下一步见[长篇审读与裁决](#长篇审读与裁决)。[ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 已取代五种账本状态机及独立对账子系统的架构决策。
- 类型：Domain Ledger Slice（领域层，M3 阶段主任务）
- 启动日期：2026-07-21
- 所属契约：`docs/design/contracts/VS-00F-five-ledgers-three-state-contract-pack.md`
- 上游：`08-novel-element-model.md`（§10 授权冻结/§11.2 立项指令）、`domain/25`（提炼钩子信封）、`VS-00C`（CP2 四栏摘要 + CP4 章计划 = 提炼数据基础，均已闭环）、`VS-04`/ADR-0010（采纳边界）
- 领域拉动：M2 达标跑 Q5 实证（要角/题材随扩章批漂移，`tasks/NEXT.md` 2026-07-21 缺陷账）——07-19 复盘"机制层只在被领域要素拉动时才动"的正向案例


## 分文档入口

[全部子文档](VS-00F-five-ledgers-three-state/README.md) · [当前排期](../NEXT.md)

按本次操作打开下表中的原文。各步的进度、反例及验收记录随对应子文档维护，整体状态、共同约束和剩余范围仍归本任务。

**执行步骤**

- <a id="growth-review-delivery"></a><a id="growth-implementation-scope"></a><a id="suspense-review"></a><a id="whole-book-review-hook"></a>[成长、关系与伏笔的阶段审读](VS-00F-five-ledgers-three-state/growth.md)
- <a id="timeline-reading-review"></a><a id="knowledge-review"></a><a id="scene-language-review"></a>[时间、知情、节奏与语言效果](VS-00F-five-ledgers-three-state/perspective.md)

**协同核查与共用要求**

- <a id="whole-book-navigation"></a>[正常接续中的全书方向](VS-00F-five-ledgers-three-state/navigation.md)

**原阶段记录与证据**

- [原 CP 交付与决策记录](VS-00F-five-ledgers-three-state/ledger-history.md)
- <a id="维护-statetrace-后续-checkpoint"></a><a id="b06-分账契约与真实消费-checkpoint"></a>[后续维护、真实消费与余项](VS-00F-five-ledgers-three-state/trace-history.md)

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

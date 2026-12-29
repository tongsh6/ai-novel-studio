# VS-00F · 原 CP 交付与决策记录

[总任务](../VS-00F-five-ledgers-three-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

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

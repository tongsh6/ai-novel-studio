# Screen to Doc Map

> 状态：功能画板已修订 / PNG 评审包已导出
>
> 角色：在 `novel-studio.pen` 创建 screen 后，记录每个 screen 与 UI 文档、ADR 来源的对应关系。

---

| Screen frame name (ID) | UI 文档章节 | 关键 contract 来源 | 状态 |
| --- | --- | --- | --- |
| `41§3-main-workbench` (ZOwOi) | `docs/design/ui/41-workbench-layout.md` §3 | `43-structure-panel.md` §4 / `07-workbench-ui-contract.md` / VS-05 / `ADR-0015` TurnResultViewModel | 已同步 U3：保留原布局，默认恢复/单步选择与唯一主输入行；PNG 已更新 |
| `41§6.3-next-volume-prepared` (HagPb) | UI41 §6.3/§6.5、UI43 §5.0.7 | 07 §2.5 U3-B4/C/E、VS-00J | 已同步：真实下一卷范围、可编辑新目标、显式运行恢复及单步选择；PNG 已导出 |
| `41§6.3-finding-revision-prepared` (d2MFrG) | UI41 §6.3/§6.5、UI43 §5.9 | 07 §2.5 U3-B3、VS-00G | 已同步：真实裁决来源、解除来源与主动发送；PNG 已导出 |
| `41§6.3-protected-draft` (qis9H) | UI41 §6.3/§6.5 | 07 §2.5 U3-B2/B3/B4 | 已同步：已有作者草稿、原发送方式保留；PNG 已导出 |
| `41§3.1-candidate-discussion-collapsed` (oFt1j) | `docs/design/ui/41-workbench-layout.md` §4.2 | `07-workbench-ui-contract.md` §8 / AU-02 / VS-05 | ✅ 已新增：候选继续讨论成功后的单行折叠摘要与展开入口；布局检查通过 |
| `42§4-adoption-card-states` (PZAVY) | `docs/design/ui/42-card-system.md` §4 | `07-workbench-ui-contract.md` / VS-04 / VS-05 | ✅ 已修订：候选选择 / 修改 / 继续讨论文案对齐；已导出 PNG |
| `43§5-structure-panel-expanded` (ATnmR) | `docs/design/ui/43-structure-panel.md` §5 | `domain/34-novel-element-field-priority.md` / VS-04 | 已同步 U3：真实大纲/规划使命及下一卷准备入口；PNG 已更新 |
| `43§5.2-边写边查` (aPNQT) | UI43 §5.2、UI41 §6 | 07 §2.5–2.6、VS-00G | 评审稿，未发输入与人物详情并存 |
| `43§5.2-查人物与原文` (wxnp9) | UI43 §5.2 | VS-00C、VS-00G | 统一列表已确认，人物详情与原文定位评审稿 |
| `43§5.2-人物小传与经历` (YuHsU) | UI43 §5.2、UI42 §4 | 08 §5、VS-04、VS-00G | 评审稿，已定小传、书中经历和 AI 解读分开呈现 |
| `43§5.2-补查与手改` (kJJGD) | UI43 §5.2 | VS-00G、VS-00C §5.3、VS-04 | 评审稿，主动补查与直接保存分责，写入资格待 B101 核定 |
| `43§5-9-threads-panel` (uyZGw) | UI43 §5.9 | 07 §2.5 U3-B3、VS-00G | 已同步：审读裁决、修订回执与准备修订入口；PNG 已导出 |
| `44§3-reading-mode-stale` (hEGz0) | `docs/design/ui/44-reading-mode.md` §3 | `domain/27-reading-projection.md` / `ADR-0016` | ✅ 已导出 PNG |
| `45§2-work-seed-guided-flow` (6NI2I) | `docs/design/ui/45-guided-conversation-flows.md` §4.1 | `domain/24-novel-intent-catalog.md` / `03-capability-toolbox-contract.md` | ✅ 已修订：探索式方向候选已体现；已导出 PNG |
| `45§3-new-volume-chapter-flow` (sEYft) | `docs/design/ui/45-guided-conversation-flows.md` §4.2 | `domain/24-novel-intent-catalog.md` / `05-turn-behavior-and-state-model.md` | ✅ 已修订：探索式推进方向候选已体现；已导出 PNG |
| `45§4-long-run-confirmation` (NJnuz) | `docs/design/ui/45-guided-conversation-flows.md` §4 | `07-workbench-ui-contract.md` / `quality/32-human-approval-policy.md` | ✅ 已修订：confirmation request 语义对齐；已导出 PNG |
| `46§6-checkpoint-feedback` (feymL) | `docs/design/ui/46-state-and-feedback.md` §6 | VS-03 / VS-05 / `quality/31-novel-quality-gates.md` | ✅ 已修订：checkpoint 文案本地化；已导出 PNG |
| `46§7-inline-interaction-states` (xIVE9) | `docs/design/ui/46-state-and-feedback.md` §7 | `07-workbench-ui-contract.md` / VS-05 AvailableAction roundtrip | ✅ 已修订：按钮交互后的即时反馈；已导出 PNG |
| `46§9-agentic-loop-reasoning-flow` (DM8gx) | `docs/design/ui/46-state-and-feedback.md` §9 + `docs/design/notes/2026-07-01-agentic-loop-reasoning-stream-ui.md` | ADR-0022 Proposed：AgentPlan / plan_revised / author-safe reasoning + JSON tail / explore·act·evaluate | 🧭 UI 先行探索已回填正式章节：叙事措辞归模型、结构骨架归 app（浅色左橙边条=模型逐字输出，标签/状态/版本=app 骨架）；五态：探索中 / 执行中(进度条替代逐片段刷屏) / 受阻等待作者(author actions) / 重规划(v1→v2 hero) / 完成态(计划回顾)，含探索·评估·重规划推理流 + 遥测降级为开发者视图。ADR 仍为 Proposed |
| `46§9.7-agent-run-control-dock` (dxUhh) | `docs/design/ui/46-state-and-feedback.md` §9.7 | UA-01 AgentRun state / `agent_command pause/resume/cancel/steer`；不新增状态或命令 | active run 的状态、控制和调整输入合并为 880px 居中的一体化工作卡；运行中仅「发送调整」为主操作；终止任务独立并二次确认 |
| `46§9.8-quality-revision-ready` (AH4WW) / `running` (EYiyl) / `paused` (hRFxB) | `docs/design/ui/46-state-and-feedback.md` §9.8 | VS-00E / ADR-0020 / `TurnResult.quality_review` / `revise_from_findings` | ✅ 已修订：finding 展示原句、位置、判断理由、影响范围与置信度；主动作按 local scope 命名，运行/暂停叙事明确只修改命中句段 |
| `46§9.9-transcript-compaction-inline` (fjkkm) | `docs/design/ui/46-state-and-feedback.md` §9.9（已落地） | VS-00L §16.2 / §16.4（B71 显式压缩）；`artifacts/b71-resume/compaction-ux-design-v2.md` §4.1/§4.2 | 🆕 Draft 新增（2026-11-03）：消息流内单行整理细条「较早的 N 项创作过程已整理」，无按钮/无百分比/无技术词；**PNG 待导出**（本机无 Pencil 导出链路） |
| `46§9.9-transcript-compaction-expanded` (AYpEe) | `docs/design/ui/46-state-and-feedback.md` §9.9（已落地） | VS-00L §16.2 / §16.4（B71 显式压缩）；`artifacts/b71-resume/compaction-ux-design-v2.md` §4.1/§4.2 | 🆕 Draft 新增（2026-11-03）：整理细条展开态（原因 / 原文保留 / 来源显示名 / 查看完整记录），内联面板；**PNG 待导出** |

备注：PDF 批量导出在当前 Pencil MCP 链路中超时，本轮静态评审以 `exports/png/` 的单屏 PNG 为准。
备注（2026-11-03 B71 压缩整理）：`46§9.9-*` 两帧为 Draft 级新增（pen 节点已落地、可被 Pencil 打开编辑/导出）；本机无 Pencil.app / Pencil MCP 导出链路，PNG 未导出，导出后需回填 `exports/png/README.md` 与本表状态。`46§9-agentic-loop-reasoning-flow`（DM8gx）同步加入整理细条位置，高度 2230→2290。


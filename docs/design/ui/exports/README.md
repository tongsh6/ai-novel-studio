# 设计导出文件

> 状态：PNG 评审包已导出

这里存放 `novel-studio.pen` 的静态导出物，以便快速预览设计效果。

## PNG 评审包

当前 screen 已导出到 `png/`：

| 文件 | Screen frame | 用途 |
| --- | --- | --- |
| `png/ZOwOi.png` | `41§3-main-workbench` | 默认工作台及未选恢复/单步按钮（2026-12-03 更新） |
| `png/HagPb.png` | `41§6.3-next-volume-prepared` | 下一卷目标准备与两项执行选择选中态 |
| `png/d2MFrG.png` | `41§6.3-finding-revision-prepared` | 审读裁决来源与修订输入准备 |
| `png/qis9H.png` | `41§6.3-protected-draft` | 保护已有作者草稿及原输入方式 |
| `png/PZAVY.png` | `42§4-adoption-card-states` | 待采纳产物与采纳动作 |
| `png/ATnmR.png` | `43§5-structure-panel-expanded` | 展开态与下一卷准备入口（2026-12-03 更新） |
| [png/aPNQT.png](png/aPNQT.png) | `43§5.2-边写边查` | 《雾渡》对话、未发输入和人物详情 |
| [png/wxnp9.png](png/wxnp9.png) | `43§5.2-查人物与原文` | 统一人物列表、沈砚的经历与原文定位 |
| [png/YuHsU.png](png/YuHsU.png) | `43§5.2-人物小传与经历` | 人物详情区分已定小传、书中经历和 AI 解读 |
| [png/kJJGD.png](png/kJJGD.png) | `43§5.2-补查与手改` | 补查、旧章改动与作者编辑 |
| `png/uyZGw.png` | `43§5-9-threads-panel` | 脉络审读与修订回执 |
| `png/hEGz0.png` | `44§3-reading-mode-stale` | 阅读模式与过期投影提示 |
| `png/6NI2I.png` | `45§2-work-seed-guided-flow` | 立项引导流 |
| `png/sEYft.png` | `45§3-new-volume-chapter-flow` | 新卷 / 新章规划流 |
| `png/NJnuz.png` | `45§4-long-run-confirmation` | 长跑启动前确认 |
| `png/feymL.png` | `46§6-checkpoint-feedback` | 长跑暂停 / checkpoint 反馈 |
| `png/xIVE9.png` | `46§7-inline-interaction-states` | 按钮交互后的即时反馈 |
| `png/kg4wN.png` | `46§8-agent-run-dialogue-flow-v4`（已删除，历史留档） | 历史评审图：非卡片式对话流早期稿；对应 frame 已于 2026-07-01 从 `novel-studio.pen` 删除，改由探索态 `46§9-agentic-loop-reasoning-flow` 替代 |

备注：`46§8-agent-run-dialogue-flow-v4` 已于 2026-07-01 从 `novel-studio.pen` 删除（改由探索态 `46§9-agentic-loop-reasoning-flow` 替代，见 ADR-0022 Proposed 与 `../../notes/2026-07-01-agentic-loop-reasoning-stream-ui.md`）；`png/kg4wN.png` 仅作历史留档，不再是当前视觉依据。

## 待导出（2026-11-03）

`46§9.9-transcript-compaction-inline`（fjkkm）、`46§9.9-transcript-compaction-expanded`（AYpEe）与改后的 `46§9-agentic-loop-reasoning-flow`（DM8gx）已在 `.pen` 中落地为 Draft；当时 Pencil 导出链路缺失，PNG 待导出；2026-12-03 链路已恢复，本轮只更新 U3 相关六屏，未代签其他历史导出差额。详见 [png/README.md](png/README.md)。

## PDF 评审包

PDF 批量导出当前在 Pencil MCP 中超时，暂未作为冻结交付物。评审以 `png/` 下单屏 PNG 为准。

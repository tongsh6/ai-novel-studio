# Screen to Doc Map

> 状态：已按 2026-12-19 核心空间骨架方案收敛（33 帧 → 4 帧）
>
> 角色：记录 [`../novel-studio.pen`](../novel-studio.pen) 中 4 个现役核心空间骨架画板与 UI 文档、契约来源的对应关系。

---

| Screen frame (`ID`) | 尺寸 | UI 文档章节 | 关键契约来源 | 说明 |
| --- | --- | --- | --- | --- |
| `41§3-workbench-default` (`WBd01`) | `1280 × 800` | [`41-workbench-layout.md`](../41-workbench-layout.md) §3 / §6、[`42-card-system.md`](../42-card-system.md)、[`46-state-and-feedback.md`](../46-state-and-feedback.md) §9.7、[`48-design-system-and-tokens.md`](../48-design-system-and-tokens.md) §5 | [`07-workbench-ui-contract.md`](../../07-workbench-ui-contract.md) §2.5–§2.6、[`ADR-0037`](../../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) | 主工作台默认态：右侧档案默认折叠，`52px` 暖纸顶栏、`740px` 对话流（含单行原稿交付回执条）、`840px` 底部统一创作决策问答卡与常驻主输入坞 |
| `41§3-workbench-with-archive` (`aPNQT`) | `1280 × 800` | [`41-workbench-layout.md`](../41-workbench-layout.md) §3、[`43-structure-panel.md`](../43-structure-panel.md) §4–§5.2、[`48-design-system-and-tokens.md`](../48-design-system-and-tokens.md) §5 | [`07-workbench-ui-contract.md`](../../07-workbench-ui-contract.md) §2.5–§2.6、`VS-00G` | 主工作台与右侧 `368px` 五标签作品档案抽屉（`概览 / 目录 / 人物 / 设定与伏笔 / 创作决策`）并排展开态；已导出 [`../exports/png/aPNQT.png`](../exports/png/aPNQT.png) |
| `43§5-archive-panels` (`wxnp9`) | `1224 × 862` | [`43-structure-panel.md`](../43-structure-panel.md) §4–§5.2 | `VS-00C`、`VS-00G`、`VS-04`、[`ADR-0040`](../../adr/ADR-0040-character-passages-and-drafts.md) | 作品档案侧栏三栏代表骨架：统一人物名录与检索、四层人物详情（作者已定小传 / AI 整理经历 / 原文查找 / AI 解读）、原文段落定位 |
| `44§3-reading-mode` (`hEGz0`) | `1280 × 800` | [`44-reading-mode.md`](../44-reading-mode.md) §3–§4、[`48-design-system-and-tokens.md`](../48-design-system-and-tokens.md) §5 | `domain/27-reading-projection.md`、`VS-04`、[`ADR-0016`](../../adr/ADR-0016-projection-hint-ui-v3.md) | 沉浸阅读模式：`52px` 阅读顶栏、非 `FRESH` 投影提示横幅、左侧 `272px` 卷章目录侧栏、右侧 `700px` 宋体正式成稿阅读画布 |

---

## 已退役画板说明

早期多子系统阶段的 29 个历史/局部画板（含长跑启动确认与 checkpoint 暂停、五本账脉络审读与修订准备、质量局部修订四态、独立待采纳收件箱卡片、以及已由 [`48-design-system-and-tokens.md`](../48-design-system-and-tokens.md) 规范直接覆盖的弹窗/细条微变体）已于 2026-12-19 按项目必要性收敛原则统一清理。产品界面的正式视觉交付与验收以当前源码构建的真实 Tauri 窗口截图为准。

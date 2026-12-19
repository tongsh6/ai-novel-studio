# UI Design Workspace

> 状态：现行基线（2026-12-19 核心画板收敛）
>
> 角色：集中承载当前 UI 设计文档、核心空间骨架 Pencil 原型、静态参考图与追溯材料。

---

## 1. 目录定位

本目录是当前唯一 UI 设计工作区。

它负责承载：

- `40`–`48` UI 设计与设计系统/视觉令牌（Design System & Tokens）文档
- `novel-studio.pen` 核心空间骨架原型（仅承载主工作台、作品档案与阅读模式核心布局骨架）
- `exports/png/` 按需导出的核心画面静态参考图
- `traceability/` 核心骨架画板与 UI 文档章节的对应说明

它不负责：

- 新增 Foundation / Domain contract
- 新增 intent、状态、card type、action type 或对象语义
- 替代 `../README.md`、`../07-workbench-ui-contract.md` 或当前 ADR / contract pack

如果 UI 设计发现新语义需求，必须回到 `../README.md` §6 的 ADR 流程。

**现行设计资格与真源裁决（作者 2026-11-29 / 2026-12-08 / 2026-12-19 明确）**：
1. UI 文档、Token 规范、原型与追溯材料随当前有效领域/交互契约（[ADR-0037](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 统一单主 Agent 与 [07 §2.5–§2.6](../07-workbench-ui-contract.md)）同步演进，不因旧页面或旧验收存在而保留已退役交互。
2. **主真源与验收闭环**：本目录下的 UI 设计文档（`40`–`48`，其中 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) 为视觉令牌与基础 UI 原语唯一真源）是前端实现的**主设计真源**；界面改动的正式交付与视觉审查以**当前源码构建的真实 Tauri 窗口截图**为准；[`novel-studio.pen`](novel-studio.pen) 已删清早期长跑/脉络/质量修订/独立待采纳卡等历史画板，仅保留 **4 个 `1280×800` 暖纸规范核心空间骨架画板**，局部组件状态、弹窗与细条均由 `48` 文档与真实桌面窗口直接承载。

---

## 2. 目录结构

```text
docs/design/ui/
  README.md

  40-ui-overview.md
  41-workbench-layout.md
  42-card-system.md
  43-structure-panel.md
  44-reading-mode.md
  45-guided-conversation-flows.md
  46-state-and-feedback.md
  47-ui-copy-guidelines.md
  48-design-system-and-tokens.md

  pre-implementation-checklist.md
  novel-studio.pen

  exports/
    README.md
    png/
      README.md
      aPNQT.png

  traceability/
    README.md
    screen-to-doc-map.md
```

---

## 3. 文档与原型协作顺序

```text
40-ui-overview
  -> 41..47 空间与交互契约
  -> 48-design-system-and-tokens（视觉令牌与基础原语唯一真源）
  -> novel-studio.pen（仅当三大核心空间发生信息架构或主布局调整时按需同步）
```

---

## 4. Pencil 核心空间骨架清单（`novel-studio.pen`）

`docs/design/ui/novel-studio.pen` 仅维护以下 4 个核心空间骨架画板（变量集统一对齐 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) 暖纸色板）：

1. `41§3-workbench-default`（`WBd01`，`1280×800`）：主工作台默认态（右侧档案折叠、单行原稿交付回执、底部统一创作决策问答卡与常驻主输入坞）
2. `41§3-workbench-with-archive`（`aPNQT`，`1280×800`）：主工作台与右侧 `368px` 五标签作品档案抽屉并排展开态
3. `43§5-archive-panels`（`wxnp9`，`1224×862`）：作品档案侧栏代表态（统一人物名录、四层档案详情、原文定位三栏骨架对照）
4. `44§3-reading-mode`（`hEGz0`，`1280×800`）：沉浸阅读模式（`52px` 顶栏、投影状态横幅、`272px` 卷章目录侧栏、`700px` 正式正文阅读画布）

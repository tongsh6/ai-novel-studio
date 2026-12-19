# UI Traceability

> 状态：现行（2026-12-19 核心空间骨架收敛后）
>
> 角色：记录 `novel-studio.pen` 中保留的 4 个核心空间骨架画板与 UI 设计文档、领域/交互契约的对应关系。

---

## 1. 文件

- [`screen-to-doc-map.md`](screen-to-doc-map.md)：4 个核心空间骨架画板对应的 UI 文档章节与契约来源。
- [`../exports/png/`](../exports/png/README.md)：按需保留的静态参考导出图（正式视觉验收以真实 Tauri 桌面窗口截图为准）。

---

## 2. 边界说明

局部控件原语、弹窗（模型设置、导出、作品资料编辑）与行内提示细条（如上下文整理记录）均以 [`../48-design-system-and-tokens.md`](../48-design-system-and-tokens.md) 及对应 UI 文档章节为直接设计真源，不再在 `novel-studio.pen` 中重复维护独立局部画板。

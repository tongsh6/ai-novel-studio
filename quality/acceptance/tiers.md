# Acceptance Tiers（分类标签）

| Tier | Surface | 用途 |
|---|---|---|
| `pr-smoke` | tauri | 桌面原生最小核心高价值路径快速回归 |
| `nightly` | tauri | 真实 Tauri 窗口外部系统级驱动的用户路径 |
| `known-gap` | tauri | 已登记但当前不可作为 gate 执行的桌面场景 |
| `release` | tauri | deterministic provider release candidate 结果层（机制证据） |
| `release-real-llm` | tauri | 真实模型 provider 结果层（模型行为证据 + 机制证据） |

## PR Smoke

PR smoke 不把所有 Tauri 场景塞进 blocking job，只用于防止 manifest 漏登记并保护最小真实桌面核心路径（`pr-smoke-core-reply`）。浏览器/Chromium 场景已全部退役。

Tauri PR smoke scenario gate 是否 blocking 由当前 CI 配置决定；已知失败场景不得保留在 `pr-smoke` 中。

## Nightly（分类标签）

`nightly` 标识原有桌面原生用户路径。定时 workflow 与通用 tier 批量执行器均已退役；按实际任务和资源授权直接选择场景 ID。

## Release：现役义务与执行入口

当前 `release` 与 `release-real-llm` 均无登记场景；旧三项 blocked 专属入口已退役，实模义务仍归 B27/B39/B70/B42。分类标签不触发调度，未执行或缺证不算 PASS。实际任务按现役原生入口、冻结输入和资源批准执行；历史原始证据与旧报告只读保留。

- `release` 只证明确定性机制；`release-real-llm` 的模型语义需真实请求和响应正文、关键场景至少两次独立重复、保留措辞、实际模型及参数、完整失败分母与独立审阅。确定性替身、HTTP 200 或单次局部证据不代签。
- 运行前仍明确 B42 §12 的 Base、观察、后续真实请求链接、来源元数据、自报 used refs、准备判断、恢复、replay 等适用证据义务；必需证据缺失不算通过，合法零探索不误报缺失，未执行不等于不适用。越界、过期、错误来源或真实运行失败不能被汇总掩盖。
- 按现役 B71/B33 等适格原生场景的真实原件与核验结果作判断；B39 AU15 的独立真实前置、求证及语义缺证仍开放。旧专属入口与二次报告退役，不复活旧 CLI，不另建报告平台。
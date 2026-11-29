# 外部自动化驱动真实页面的场景化验收

> 状态：试行
>
> 目的：让 slice 验收证明真实产品链路，而不是证明脚本和产品里的验收钩子互相配合。

## 1. 定义

场景化验收必须由产品之外的自动化脚本驱动真实页面完成。

标准链路是：

```text
外部脚本
→ 打开当前真实产品入口
→ 像用户一样输入、点击、切换、确认或采纳
→ 真实 socket/API 请求
→ web/channel/controller
→ application/domain/agent/persistence
→ TurnResult / task_state / projection / trace
→ 前端可见反馈
→ 外部脚本收集截图、日志、网络帧、持久化证据
```

“真实页面”指用户实际进入的桌面产品入口（真实 Tauri 2 应用窗口/WebView 与桌面 bridge，例如 `App.tsx -> WorkspaceChat`）。旁路 demo、Storybook、孤立组件、脚本专用页面，或用独立浏览器/Chromium 操作 Vite 页面都不算正式产品验收。

“外部脚本”指在产品进程外通过系统级可访问性与事件（macOS AX / CGEvent 等外部原生 harness）驱动真实 Tauri 窗口的自动化脚本。脚本可以启动桌面包与后端服务、操作原生窗口 UI、观察 WebSocket 帧、截图、读取日志和检查持久化结果，但不得要求产品代码识别验收场景。

场景的操作、目标与通过条件均使用作者能感知的语义。作者输入取自然语言，脚本按可见章名、章序、角色名、正文与控件选择目标，按页面可见反馈判断结果。内部编号、引用、草稿版本和运行标识留在应用内部。网络帧、日志与库表可单独用于诊断和技术对账，不能用来替作者选目标、推动步骤或签页面验收。菜单或页面走不通时记录实际失败。

## 2. 红线

生产代码不得为了验收而新增以下能力：

- 读取验收专用 env、slice id、URL query、localStorage、sessionStorage 或配置开关来改变行为。
- 内置自动输入、自动点击、自动切换、自动采纳、自动展开、自动上报 UI 状态。
- 添加验收专用 DOM hook、隐藏 metadata、`data-testid`、slice 专用 `data-*`。
- 添加验收专用 Channel/API 事件，例如只给脚本回传页面内部状态的事件。
- 在生产 runtime 注册验收 provider、fake provider、script provider。
- 把测试替身、脚本 fixture、seed fixture 放入生产 app 的默认启动路径。

这些都属于嵌入式验收钩子：产品被改造成会配合验收，而不是被真实使用方式验收。

## 3. 允许项

以下情况允许，但必须能说明真实产品语义：

- 真实用户可见的文案、按钮、label、placeholder、aria role。
- 真实可访问性属性，例如 `aria-label`、`aria-describedby`。
- 服务样式、布局、组件状态或真实业务语义的 `data-*`。
- 真实产品需要的 debug/trace/audit 输出，且它们不是为了某个验收 slice 单独存在。
- test/support、脚本目录、外部 harness 内的 fixture/provider/driver。

判断标准不是字符串，而是边界和意图。产品代码里出现 `verify`、`data-*`、`test` 等词本身不违规；只有当它们服务验收脚本、且用户或产品运行语义不需要时，才违规。

## 4. 开工模板

每个 slice 开始编码前必须写清：

```md
## 开工检查

- Contract:
- Invariant:
- Boundary:
- Consumer:
- Proof:
- Acceptance Driver:
```

`Acceptance Driver` 必须回答：

- 外部脚本入口是什么？例如 `bash scripts/quality_accept.sh <slice-id> --surface tauri` 或 `bash scripts/tauri_slice_verify.sh <slice-id>`。
- 脚本打开哪个真实桌面入口（真实 Tauri 窗口）？
- 脚本使用哪些用户可见操作？
- 脚本收集哪些外部证据？例如原生窗口截图、AX 快照、WebSocket 帧、日志、数据库状态。
- 产品代码是否新增验收感知逻辑？默认必须为 no；如果不是 no，必须证明它是真实产品能力。

## 5. Driver 写法

优先策略：

- 通过外部系统级可访问性树（AX role、标题、可见按钮文案、页面可见文本）定位与操作真实 Tauri 窗口控件。
- 通过真实窗口的控件、可见文本和截图证明作者场景结果。需要对账技术机制时，另行读取网络帧、日志和持久化结果。
- 把产物写入 `artifacts/slice-verify/<slice-id>-tauri*/`。
- 失败时也保存截图、原始 AX 与已捕获帧，方便复盘。

避免策略：

- 不使用浏览器/Headless Chromium 操作独立 Vite 页面代签桌面产品验收。
- 不依赖 `data-testid`、slice 专用 `data-*` 或隐藏 DOM metadata。
- 不从脚本直接 push Channel payload 来替代用户操作。
- 不按内部 ID 选择目标或改库促成操作。例如作品菜单不可达时不得修改“最近打开”时间再重启来代替选择。
- 不让产品代码上报“验收完成”状态。
- 不给产品页面加只服务脚本的按钮、状态文本或快捷入口。

共享原生驱动骨架见 `scripts/lib/native_ui/scenario_driver.mjs`（`NativeScenarioHarness`）。

### 5.1 观察与输入的责任边界

窗口/AX/历史恢复等待必须只读取事实。窗口未出现、AX 暂不可得或谓词未满足，不构成发送 Escape、点击、切换焦点或重启的授权；等待超时须保留失败，不以输入改变被测现场。正常点击/输入前需要激活目标时，必须由具体动作显式调用现有输入边界；关闭菜单/对话框也须来自场景中可见控件和明确动作，不能由通用观察方法猜测。

原生启动与重启的纯观察对照可以定位故障，但未复现不等于修复。只修复已独立证明的职责缺陷，不能以脚本局部绿灯、一次恢复成功或增加重试替代原故障的因果证据及完整 slice 验收。

**已出现窗口的可见性丢失**：同一绑定 PID/代次曾实际读到工作台窗口后，若同一目标的 WindowServer 普通窗口明确全部不在屏幕上，外部等待应按 `owned_native_surface_not_onscreen` 结束并保留原始事实，不能误记为模型/业务超时，也不能自动抢前台、切桌面或重发模型。首次启动、显式换代后尚未观察到窗口、AX 读取错误、不同身份或可见性字段未知，均不能据此裁决。AX 树存在不等于屏幕可见（最小化后仍可读到完整 AX）；可见性来自完整窗口集合与屏幕窗口集合的同 PID 编号对账，可选 flag 缺失不得推断 false，任一读取缺失或两次集合明显不一致时保持未知。单次快照只证明表面不可得；具体是全屏桌面切换、隐藏还是其它原因，必须另有系统转换证据。仅采集本批目标的窗口编号、层级、尺寸和可见性，不采集其它窗口标题/内容。

### 5.2 单次真实运行的进展等待（2026-11-26，R17 §36.2）

单次、已冻结资源的实模验收可以在预注册声明 `run_wait_policy: "run_progress_v1"`。原 budget 的 turn_timeout_ms 在此明确为最长无有效进展窗口，scenario_seconds 仍由原 owned 根执行强制限制（含启动、输入、复核和 cleanup），不因事件、重连、重规划或重新等待而重置。监督账另有自 ready_at 派生的本地总截止作为兜底，不替代或延长更早的根截止。未声明的历史/固定等待保持原时间语义；非运行等待（点击、输入、ACK、读取、恢复等）保持分型绝对预算。

运行等待须由真实 user_message 与其唯一成功 ACK 绑定 turn/run/work/session/topic/goal.version。外部监督只从同次原始 WS 接收事实认定进展：新递增序列的实质阶段/工具/候选/停等事件，或同一真实 ProviderCall 的新增长正文 chunk；不认健康心跳、重复/过期/错 scope/错 run、泛 progress、重复快照、发送方向或旧事件重放。每个新进展必须在既有截止之前观察到，且以原事件时间（不以晚到重放时间）刷新静默截止；所有时间比较仍服从根上限。进展只说明执行活动，不证明有益文学进展、业务成功或安全；完成仍由原 AX、真实父 run 终态、交付、原始来源/持久与 Why/Replay 等场景判据决定。

复用 `native_ui_wait.mjs` 的分型账及 `live_run_wait.mjs` 的真实运行身份；驱动和监督对同一原始 transport、同一等待身份使用同一时间裁决。完成账保留原总耗时、有效进展序列、最大静默和是否越过原 360 秒等性能事实，独立从原始 WS 重新核验，不由成功终局倒推。若确无进展或达到总时限，按不同原因终止并保留失败。不得由产品代码感知此策略，不改变模型、Provider、生产预算、授权或原验收判据。

## 6. Review Checklist

审查 slice 验收时逐项确认：

- 外部脚本是否打开真实产品入口，而不是旁路页面？
- 脚本是否通过用户可见语义定位和操作 UI？
- 产品代码是否没有新增验收专用 env、slice id、DOM hook、Channel/API 事件或 provider 注册？
- 作者场景能否在缺少应用内部编号、网络帧和数据库查询的情况下完成选目标、操作及页面判定？
- **引用历史证据时必须先核对 `summary.surface` / `driver` / `provider`**：目录名（如 `-tauri`）
  不代表真实页面来源——历史目录中存在 `surface=browser`、`driver=外部 UI` 的混合情况；
  「真实页面验收」只能引用 `surface=native-tauri`（或当轮真实 Tauri 驱动）的产物，
  确定性 provider 产物必须标为确定性证据、不得升格为真实模型证据。
- 局部测试是否被标为局部证据，而不是替代场景化验收？
- 如果未闭环，是否明确写出缺入口、缺事件、缺状态投影或缺自动化能力？

## 7. 落地节奏

当前先通过文档、模板和 code review 落地，不先做 CI 门禁。

如果后续连续出现同类问题，再把稳定规则固化为本地扫描或 CI。但扫描只能做辅助提醒，不能代替人工判断真实产品语义。

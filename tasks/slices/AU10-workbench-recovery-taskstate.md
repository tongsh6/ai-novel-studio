# AU10 Workbench Recovery TaskState / 工作台恢复态 task_state

- 状态：**todo（恢复实际导出失败与终态的独立核对）**。执行入口见[导出完整性与失败](#导出完整性与失败)。
- 历史登记：checkpoint closed
- 类型：UI Contract Slice / Acceptance Slice
- 启动日期：2026-06-17
- 来源：`tasks/NEXT.md` Order 26；`docs/design/acceptance/author/AU-10-workbench-ui.md` SC-AU10-D2 / AU10-GAP-07 / AU10-GAP-11。

## 导出完整性与失败

**四层落实与验收**　一次导出多章正式书稿，另验取消选择、空作品和真实读写失败。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 作者从桌面操作，文件内容取正式原文，无需模型润色。 | 没有自动补写缺失章节，试稿、确认题和对话不进入文件。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 通过现有导出入口选目录并执行，不新增模型导出工具。 | 预览或界面点击不能代表文件已写成，作者能辨认取消与失败。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 按同一作品的正式章节、场次顺序及内容版本组装。 | 与[阅读](AU08-file-level-closure.md)及[统计](P1-word-count-audit.md)逐章对照，不混入其他书或尚未采用的版本。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 分别核读取、写文件和完成通知。真实读取失败不能按空章报全书成功。 | 失败后可重新操作，取消不报成功，最终文件可打开且顺序完整。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　从真实工作台选目录，回读实际文件逐章比较。记录失败及重试前后的文件结果，不能只看任务栏状态。

沿 useBookExport 的原生选目录、WorkspaceChannel 的 export_work、ExportService、ReadingProjectionService 及 ExportDocument 核一份包含多章的正式稿。用户取消选择、空作品和读写失败须能分清。当前逐章读取错误分支会将该章映射为空列表，文件操作也可能抛错。若发生真实读取或写出错误，沿已有 reply/错误状态传回，不能把残缺 Markdown 报为完整导出。先核作者可达的输出失败与重试，保留成功文件、目录和正文逐章一致的判据。旧长任务日志和专用失败事件不作实施前提。

## 1. 用户 / 系统目标

作者通过真实工作台触发可见产品动作时，顶部任务状态必须消费正式 `task_state` 事件，能区分 RUNNING / CHECKPOINT / COMPLETED / FAILED，而不是只在 store 或局部测试里存在。

本 checkpoint 先闭环 `task_state` 生命周期：复用现有真实「导出全书」按钮作为可见同步长任务入口，后端通过 `LongRunTaskLog` 记录并广播生命周期，前端状态条显示完成态。断线重连、LLM 超时/取消等待和完整后台 LongRunner streaming 仍是 AU-10 recovery 后续缺口，不在本 checkpoint 内假装完成。

## 2. 开工检查

- Contract: `TaskPhase` / `Status`、`LongRunTaskLog`、`TaskRunner.track/3`、`WorkspaceChannel task_state`、`WorkspaceChat longRun`。
- Invariant: `task_state` 必须来自正式 Channel 事件；后台任务 RUNNING / CHECKPOINT / FAILED / COMPLETED 时，真实首屏不得仍显示“无任务”。
- Boundary: 本 checkpoint 涉及 `novel_application`、`novel_persistence`、`novel_web`、`frontend` 和 `scripts/tauri_slice_verify.sh`；不改 provider runtime、不改 persistence schema、不新增验收感知开关。
- Consumer: `WorkspaceChat` 顶部任务状态条；外部 Tauri driver 验证真实 UI 可见状态。
- Proof: Channel 回归、前端 runtime/verifier 测试、`bash scripts/tauri_slice_verify.sh au10-workbench-recovery-taskstate`。
- Acceptance Driver: `frontend/slice-verify/external-ui-driver.mjs` 通过真实页面生成并采纳正文，进入阅读模式点击“导出全书”，观察 websocket `task_state` frame 和返回工作台后的“任务完成”；产品代码不读取 slice id/env/query/localStorage。

## 3. 涉及范围

| App / Area | 是否涉及 | 说明 |
|---|---|---|
| novel_foundation | no | 复用既有 `TaskPhase` / `Status` enum。 |
| novel_domain | no | 不新增领域对象。 |
| novel_agent | no | 不改 provider / agent runtime。 |
| novel_application | yes | `TaskRunner.track/3` 包裹同步产品动作生命周期。 |
| novel_persistence | yes | `LongRunTaskLog.fail/2` 与 failed changeset。 |
| novel_web | yes | `export_work` 广播正式 `task_state`。 |
| frontend | yes | `WorkspaceChat` 显示 completed 状态；Tauri driver/verifier 新增 slice。 |
| docs/design | yes | 完成后同步 AU-10 acceptance 状态。 |
| quality | no | 不新增质量运行规则。 |

## 4. 任务清单

| # | 任务 | Status | 备注 |
|---|---|---|---|
| T1 | 持久化/application 层补正式 FAILED 与同步生命周期封装 | done | `LongRunTaskLog.fail/2`、`TaskRunner.track/3`。 |
| T2 | `WorkspaceChannel.export_work` 广播 task_state | done | 成功 RUNNING/CHECKPOINT/COMPLETED，失败 FAILED。 |
| T3 | 前端保留 completed 可见状态 | done | `longRun.status=completed` + 文案。 |
| T4 | 新增 AU10 taskstate Tauri driver/verifier | done | 点击真实“导出全书”。 |
| T5 | 同步 NEXT / acceptance / ledger | done | 标明后续断线/超时/完整 LongRunner 仍未闭环。 |

## 5. 验证

- [x] 外部自动化驱动真实页面的场景化验收：`bash scripts/tauri_slice_verify.sh au10-workbench-recovery-taskstate`（证据：`artifacts/slice-verify/au10-workbench-recovery-taskstate-tauri/summary.json`）
- [x] 后端 / Channel / 前端局部验证：`workspace_channel_task_state_test.exs` 覆盖 COMPLETED / FAILED；`workspaceRuntimeState.test.ts` 和 native verifier 测试覆盖 completed 状态。
- [x] `bash scripts/quality_manifest_check.sh`（通过；保留既有 manifest warning，其中本 slice 尚无 quality acceptance manifest）
- [x] `bash scripts/check_design_trace.sh`
- [x] `bash scripts/ai_static_scan.sh --top 10`（复扫后无 pending/blocking；仅剩历史 gitleaks `accepted_risk`）

## 6. 决策日志

- 2026-06-17 — 本 checkpoint 不新增“验收按钮”，选择现有真实“导出全书”按钮作为可见任务状态入口；FAILED 由同一 Channel handler 的真实错误分支覆盖，避免前端伪造失败态。
- 2026-06-17 — checkpoint closed：Tauri driver 证明真实工作台点击“导出全书”后收到 RUNNING / CHECKPOINT / COMPLETED websocket `task_state` 并返回工作台显示“任务完成”；Channel 回归证明导出失败时广播 FAILED。断线重连、LLM 超时/取消等待和完整异步 LongRunner streaming 推进到后续 AU-10 recovery checkpoint。

## 7. 试行反馈

- `TaskRunner` 之前只有 async demo runner，未提供可包裹真实同步产品动作的生命周期入口；本 checkpoint 增加 `track/3` 作为过渡。完整后台 LongRunner streaming 仍需后续单独收敛。

## FAILED 任务状态真实页面补验

- 状态：**blocked（2026-10-31 CP0 盘点 done：失败 producer 存在，但真实页面无确定性触发入口；需 fixture/故障注入或原生目录选择替身）**。
- 来源：本任务目标及 [AU-10 SC-AU10-D2](../../docs/design/acceptance/author/AU-10-workbench-ui.md)。当前 `quality/acceptance/scenarios/au10-workbench-recovery-taskstate.yml` 只声明成功三态，不能替代 FAILED 的真实页面闭环。
- 下一步：核对现役导出/TaskRunner.track 失败来源、Channel task_state 与前端错误/重试表现，设计可重复的外部故障与恢复输入；先区分 handler 异常、路径/文件失败和用户取消的真实语义，不新增验收专用失败开关。
- 完整后果：从真实导出入口触发失败，首屏显示真实失败原因且不报导出成功；故障解除后新请求可成功，旧失败记录与新执行身份不混用。异常/取消零意外正文写入、不遗留半成品冒充完整导出，重复提交不重复不可逆副作用。
- Proof/Boundary：既有 task_state 契约、application/export、web、前端状态消费及外部文件/进程故障驱动；局部 Channel 证据加真实原生页面/文件输出对账。完整批量 LongRunner 仍归 B52 的触发条件，不能因本项补验重新开启批量任务。

### FAILED CP0 盘点（2026-10-31）

- 失败 producer：
  - `ExportService.export/2`：空作品返回 `{:error, :nothing_to_export}`；`write_export!/3` 用 `File.mkdir_p!/File.write!`，目录/权限/IO 失败会 raise，由 `TaskRunner.track` 收敛为 FAILED。
  - Channel `export_work`：on_error 广播 FAILED task_state；成功链路 RUNNING→CHECKPOINT→COMPLETED 已有 channel 测试。
- 前端：`ReadingMode.handleExport` catch push 错误显示 `exportError`，dialog 显示失败标题/原因，不显示成功；`exportBook` 监听 task_state 进度；`exportError` 后 dialog 可关闭/重新导出（实现上重试路径存在，未页面验证）。
- 输出完整性：先渲染完整 markdown 再 `File.write!` 写目标文件；失败 raise 时不返回成功路径；旧失败/新请求没有显式执行身份字段（task_id 由 TaskRunner 生成）。
- **真实页面入口缺口**：
  1. 空作品在阅读模式 `hasContent=false`，导出按钮不渲染，无法从真实 UI 触发 `nothing_to_export`；
  2. 文件/目录失败需要原生目录选择器返回不可写目录；外部自动化无法控制 Tauri 原生对话框，也没有按 slice 注入 `export_work` 文件写失败的代理；
  3. 直接 push socket/改 DB 不是页面闭环；不新增验收专用失败开关。
- 结论：失败 producer 与前端错误投影存在，但缺少可重复的真实页面故障入口；CP0 登记阻塞。解除条件=原生目录选择可注入/通用 export 文件失败 fixture（产品外 harness），或作者接受以 Channel+文件系统故障证据作为局部替代并明确不等同页面闭环。


<a id="bug-032"></a>

- [x] **BUG-032** 导出文件或目录写入失败可能中断 Channel 而不是返回失败。2026-12-24 第五周期发现，经作者21:05明确 Clean 只退役旧架构、21:08要求研发缺陷登记后留本任务正常研发阶段处理。源码核定：ExportService.export 的 File.mkdir_p!/File.write! 在 do_export 内抛异常，WorkspaceChannel.export_work 仅匹配 {:ok,...}/{:error,...}，真实目录冲突或权限/空间错误没有正常业务失败边界。后续复用现有 export_result、Channel 回执及进度反馈，使用本次独占临时目录的真实文件/目录冲突核验返回失败、正常连接继续、既有正式正文及已有文件不受异常影响；未执行真实故障，不宣称已修。按 AU10 现有导出完整性及失败恢复承接。

2026-12-24 22:13 研发主线恢复：ExportService 以同目录唯一独占临时文件完整写出/关闭后才发布最终文件；创建目录、写入或发布失败由既有 Channel error reply 返回稳定原因，前端显示可重试的作者文案并解除等待，正常文件名/重复导出行为保持。真实同一 Channel 中依次复现普通文件占用目录、目标路径为目录、成功读取原章和再次导出：两次失败均明确返回 export_write_failed，不崩连接，不破坏既有文件和冲突目录，失败暂存文件已回收，成功重试保持原文件名及正文。定向 ExportService 3/3、WorkspaceChannel 5/5、socket 26/26与 TypeScript 通过。使用现有空 Dev Sandbox 未新增库；本机未另启桌面应用、未实测磁盘写满或 Windows 发布，不替 AU10 完整验收签收。本缺陷限域修复完成。

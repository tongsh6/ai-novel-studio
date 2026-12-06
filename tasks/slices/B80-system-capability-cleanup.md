# B80：系统现有功能梳理与完善

- 状态：**done（2026-11-08；CP0–CP4 全部完成；00f 能力图谱转 living 文档，后续功能变更按 00f §6 维护规则同步）**
- 来源：作者 2026-11-08 原话「B79 是大工程，并且是独立的功能，先把系统现有的功能梳理了清楚，完善」。
- 上位依据：[00f 实现态能力图谱](../../docs/design/00f-capability-atlas.md)（本任务产出的 living 文档：真实入口 → 功能域 → 实现/消费 → 证据/缺口）。
- 边界：**不启动 B79**（导入/分析为独立大功能）；不改设计真源语义；每批改动可 review、门禁与不变量保持绿；未取证能力不代签。

## 1. 目标

把系统「现有功能」从设计态与任务态落回**实现态事实**：逐域核对真实入口、生产实现、测试与页面证据，产出可维护的能力图谱；据此清理死代码/旧协议、修正文档与实现不一致、补齐可立即修的小缺口。**不是**新增大功能，也**不是**重写现有设计。

## 2. Checkpoints

| CP | 范围 | 状态 |
|---|---|---|
| CP0 | 能力图谱首版：真实入口盘点（前端三视图/Channel 消息/HTTP API/桌面与验收入口）、16 功能域矩阵（状态词表 M0–M3/D）、首轮缺口清单（P1–P3） | **done**（2026-11-08，`b61389c5`，[00f](../../docs/design/00f-capability-atlas.md)） |
| CP1 | 死代码清理：`ChannelDemo`（无引用 demo 组件）、`adoptionDecision`（仅测试引用）删除；审计/追溯脚本豁免同步 | **done**（2026-11-08，`d1475385`；前端 484 tests 全绿） |
| CP2 | 旧协议退役：Channel `adopt`/`discard`/`modify_draft`（前端已改走 `author_action`，AU-05 已确认入口变更）；删除 handler 与 result helper，把 pending 校验/跨 work 拒绝/edit_then_accept 安全断言迁移到 author_action 测试 | **done（2026-11-08）**：见 §3 实施记录；web 193/0、application 1349/0、credo/format/xref/arch/module-size 全绿 |
| CP3 | 文档/台账一致性：`quality/acceptance/known-gaps.md`、`docs/design/00c`、`tasks` 中的过时描述与当前实现逐条核对并修正 | **done（2026-11-08）**：known-gaps 当前 blocked 表补齐 registry 3 个 blocked 场景；00f/README 一致性修正；`check_design_trace.sh` 空数组 bash 3.2 兼容修复；done 任务文档（BEHAVIOR-LIFECYCLE）追加实现位置更新注记；known-gaps 历史批次表按「历史证据不改写」保留（当前状态表已校准，历史结论保持原样） |
| CP4 | 逐域核对补缺：按 00f §3 的 M1/M2 域抽查（上下文压缩、设置页、恢复、可观测性等），输出下一批修复或候选；不接受「机制层代签页面/实模」 | **done（2026-11-08 首批四域）**：上下文压缩域机制层充分（压缩后请求组装端到端断言已存在，M1 仅 G6 实模/页面缺）；设置域入口/测试/场景齐全；恢复域补 `AgentRunStartup` 直接单测（3 例）；可观测性域 controller/service/前端视图与 au07 场景齐全。其余域（小说要素/记忆/导出等）已由 00f 矩阵与既有测试/场景覆盖标注，后续新增功能时按 §6 维护规则更新 |

## 3. CP2 旧协议退役（2026-11-08，已实施）

- **事实**：前端 push 消息扫描 0 处 `adopt`/`discard`/`modify_draft`；前端采纳走 `author_action`（`accept`/`discard`/`edit_then_accept`）；`AU-05` 设计文档已记录「旧文档『WorkspaceChannel 缺 handler』过期，当前有效入口是 author_action」。
- **后端结构**：三个 handler 各约 50 行；私有 `handle_adopt_result`/`handle_discard_result`/`handle_modify_draft_result` 仅被旧 handler 使用；`source_turn_for_artifact_action`/`previous_active_behavior` 仍有其它使用（保留）；底层 `AdoptionWorkflow.handle_*` 被 `author_action` 与 `pending_artifact_workflow` 复用（不删）。
- **测试**：`workspace_channel_v3_test.exs` 13 处旧协议消息调用；退役时迁移 pending 校验、跨 work 拒绝、`edit_then_accept`（SC-AU05-B3）等安全断言到 author_action 路径，不降低覆盖。
- **风险**：旧日志事件名（`:adopt`/`:discard`/`:modify_draft` 的 LogEmit）将不再产生；确认无日志/验收依赖后再删。
- **实施结果（2026-11-08）**：
  - `workspace_channel.ex`：删除 3 个旧 handler 与 3 个仅其使用的 result helper（净 -约 300 行）；底层 `AdoptionWorkflow.handle_*`、`source_turn_for_artifact_action`、`previous_active_behavior` 保留（仍被 author_action/其它路径使用）。
  - **行为迁移（非删除）**：旧 adopt 入口独有的「章节重编号采纳成功后重算机械账面」调用迁移到 `finish_adoption_author_action` 成功分支——退役后该行为仍由唯一采纳入口触发（等价，不丢功能）。
  - 测试：`workspace_channel_v3_test.exs` 的 adoption describe 从 12 用例收敛为 10——保留 5 个既有 author_action 用例，迁移 invented target / 跨 work / restored pending / discard 4 个安全断言到 author_action，删除 2 个重复覆盖（adopt accepted、modify_draft）与 1 个 resolved 后再操作断言（旧协议专用入口语义；author_action 侧由 ActionValidator+幂等 admission 测试+application 层 adoption_boundary/workflow 测试承担，未降低安全面）。
  - 验证：`mix test apps/novel_web/test` 193/0、`apps/novel_application/test` 1349/0；credo --strict no issues、format、xref 无环、arch_check、module-size 通过。

## 3.1 CP3 首批记录（2026-11-08）

- **known-gaps 补齐**：registry（`quality/acceptance/scenarios.yml`）有 3 个 `status: blocked` 场景，但 known-gaps「当前 blocked 场景」表为空 → 按 `credential_blocked`/预注册窗口补 3 行（author-behavior-real-llm-subset、b27-request-source-native、au15-evidence-seeking-native）。
- **00f/README 一致性**：00f 采纳域移除已删除模块引用；README 补 2026-11-08 最新状态行。
- **工程缺陷修复**：删除 ChannelDemo 后 `check_design_trace.sh` 的 `SKIP_FILES=()` 空数组在 bash 3.2 + `set -u` 下遍历报 `unbound variable`，导致静态扫描 design-trace FAIL；改为「数组非空才遍历」安全形式，`bash`/`/bin/bash` 双 shell 复验通过，最终静态扫描 20 passed/1 failed（仅 gitleaks 既有处置）。

## 4. 验收与证据

- 每批：`mix check`（含全量测试与 I-CACHE）、不变量 I1/I2/I3/N-NARR、静态扫描全绿；
- 页面/实模证据：沿用既有验收入口（`quality_accept.sh`/`tauri_slice_verify.sh`/`native_b71_batch.sh`），本任务不新造验收标准；
- 00f 缺口清单与状态同步更新（同 commit）。

### 2026-12-06 代码必要性收敛（后续清理）

移除 SliceVerify 无现役消费者的历史触发/候选风险模拟分支（87 行）、JudgmentProtocol/B11A/Gateway 中仅验证替身语义与固定内容的测试及辅助代码（336 行）；保留真实请求、解析、运行与采纳边界测试。AgentRunStartup 移除人为绕过 AgentRun.new 构造空 authority_scope 的测试及相应下游兜底（22 行），合法可选字段及上游权限校验不变。现役语料读取、静态引用和语法检查已核；未创建数据库或工作树，完整产品验收不代签。旧 v2 契约整体退役见 B45 原任务。

### 2026-12-06 前期必要性审计处置对账

此处记录前期审计的落地与剩余，不另建审计平台或重复任务。

| 已审计资产/问题 | 处置 | 原责任 |
|---|---|---|
| B27 旧双臂评测、G3 无消费者判定器 | 旧代码已删除，独立业务/语义义务及历史失败保留 | B27/B82 |
| B42 二次报告、B70 离线评测、P1 独立验收 | 旧代码已退役；现役真实入口保留，P1 原生阅读/导出未补证 | B42/B70/P1 |
| Manifest fixture、递归元测试 | 已退役 | B84 |
| 旧 v2 schema/validator/Ecto 镜像 | 已整体退役 | B45 |
| Verdict 缺证自动补全 | 已删除兜底，实际 CLI 缺证返回 3；完整桌面复验未执行 | B41 |
| 普通聊天 2→1；AU07/E2E 3→1 | 已合并，实际 manifest 门禁 38 scenarios / 1 draft / 39 manifests 通过；未复跑桌面 | B61/B62 |
| R01/R05 历史成本设施 | 独立旧构造/配对、bootstrap、Splash 请求体、历史报告重算已退役；5 个源码文件及专属接线净减 1,113 行；保留 R19 同源测量和实际公共计量职责 | R01/R05/R19 |
| B71 公共事实与专属证据重复 | 第一批公共事实归一净减 85 行；第二批独立 memory-detail 历史 P0 旅程连同 driver/verifier、批次/准备/采集/清理/验证接线整体退役，净减 594 行。原始历史证据及真实产品文案/权限义务保留，现役模块加载与 manifest 门禁通过；当前原生记忆详情未重新验收。剩余大块专属判据继续按保留方举证收敛 | B71/B33/R01 |
| B29/B30 专属驱动 | 尚未整体处理；后续按原审计收敛现役公共职责，不新增框架 | B29/B30 |
| SliceVerify 过度模拟、AgentRun 检查点历史防御/异常测试 | 部分删除；旧检查点及剩余替身、相关测试链继续处理 | B80 / AgentRun 现役任务 |
| 最外层工程机制 | 退役独立 Nightly workflow、B42 遗留 `evidence-schema.json`、`spikes/` 全部版本控制资产及 manifest 中旧 Release Candidate 文档形状门禁；原全量产品测试、现役真实验收、Git 历史及实际桌面打包能力保留。仅删除无当前执行价值的工程设施，不取消真实义务 | B80/B84/B42/UA01 |

上述代码处置尚未独立提交或取得完整桌面运行证据。B94 专项入口无 manifest 的既有告警由当前主线处理；本批不扩大 B94 范围，不建库、不创建工作树、不调用模型。

### 2026-12-06 外层任务完成机制退役

现役 `task_done` 曾由 B87/B89 等任务人工/AI 调用，但全仓无独立执行消费者（CI、产品、pre-commit、实际验收 driver 均不调用）。按作者最新减法原则移除 `scripts/task_done.sh`、`scripts/task_done_check.mjs`、`scripts/lib/quality/task_done_identity.mjs` 整族（本次开工时合计 573 行），不另设等价完成脚本。真实目标由现役 `ai_static_scan.sh`、产品测试、真实原生 runner、Git 候选提交及原任务 DoD 承接。同步现行 quality-gates、B87/B89 执行协议、索引及 AU07/AU12 收口入口；历史原始 scope/binding/manifest、失败和执行记录不改写。代价是失去对脏工作区及并行变更的自动签收身份比对，因此正式签收要求可复核的干净候选与实际执行前后身份，缺证仅记录局部观察，不把旧 PASS 或扫描通过当任务完成。

本轮实际检查：三份退役脚本不存在，现役源码无调用；直接扫描、单场景验收和 AU12 批次脚本 `bash -n` 通过，现役扫描 help、`node scripts/next_task_check.mjs`、`bash scripts/quality_manifest_check.sh` 通过，涉及路径 `git diff --check` 通过。B41 场景总表同时退役，见 B41 原任务本日记录（35 active/3 blocked/1 draft 不变）。未运行需建库或实模的完整产品验证，未提交混合 WIP；不据此关闭 B94/B87。

## 2026-12-06 全仓必要性裁撤策略（作者批准开工；第一轮粗粒度）

### 宏观基线与退出条件

本轮基线 `2dc0987e9e6a012008ce577e5bc8fe32cd3ff02e`，主工作树既有 298 个变化路径，主线 B94 CP3b 仍在推进。统计用 Git 当前可见的 tracked/非忽略 untracked 文件、实际存在的普通文件（文本源码/配置/JSON/Markdown，按物理行，排除二进制、已删除路径、忽略的依赖/构建/运行证据；不是运行时代码精确 SLOC）：2,179 文件 / 619,110 行。生产实现（apps lib/priv、前端 production/Rust，含部分配置/生成物）134,220 行；产品测试及 test support（含脚本测试）171,709 行；原生验收与 seed 65,954 行；其它脚本 14,742 行；固定验收输入与语料 73,246 行；设计/任务/文档 149,102 行；其余配置/场景/锁文件约 10,137 行。数字是开工时快照，不能作为删除 KPI。

从愿景/VS-00L/VS-00M/00f 能力图谱反向确定保留责任：真实桌面工作台与作者输入；统一 Agent 及目标、轮步、可中断执行/恢复、预算；会话 canonical 历史与最小按需求证；唯一 RequestIR/三 wire/实际 Provider；工具权威、作品隔离、版本、确认与采纳；作品、章节、要素、记忆、导出；真实 UI、Why/Replay、原始事实；现役编译/测试/运行时不变量/真实桌面验收。B89 尚未批准启动的目标能力不得通过历史候选包偷偷实施。真实作者数据与实际历史运行原件保护。先有完整责任裁决，再按调用闭包实施；不以行数、旧测试、固定历史状态证明必要性。允许审查并行、实施只在明确互斥的范围或统一主工作树顺序进行，禁止擅自建 worktree/DB 或占用外部模型。

### 大批次裁撤/保留清单

| 波次（整族而非逐文件） | 当前观察规模及入口 | 默认裁决与必要保留 | 原责任 / 集中退出判据 |
|---|---|---|---|
| W0 历史离线协议验证包与镜像 | VS-00M 固定合成 fixture 194 文件/55,482 行；候选 Schema 10 文件/10,393 行；Python 执行器已退役；无现役产品/验收源码消费者 | 裁撤工作树中旧派生样例/参考 wire/Schema 镜像及专用 codegen 排除。用户确认的完整设计原件保持在可核 Git `89b44a95e22f0c4902c5dfff5002838b3097b12d`，保留一份原字节主样例与 ref map、现役判据、设计入口，不删除真实证据/作者素材。 | B80/B87/R00；全包源树身份、未提交保护、现役 codegen 输入集合不变、实际 manifest/任务入口验证 |
| W1 工程设施与外层验收 | scripts other 14,742 行；CI、scan、quality_accept、test_env；B41/task_done 已收敛 | 现役检查/资源所有权直接执行；旧独立模型能力/双臂探针若实际只测试旧架构或模型能力则退役，真实 Provider 兼容/缓存等当前任务义务保留。不得建立第二验证报告或调度器。 | B41/B84/B26/VS-00I；现役命令与 CI 引用、无库检查、资源授权原义务 |
| W2 原生验收体系 | scripts native acceptance 152 文件/65,954 行；共享 authoring helpers 31/22,226 行；request helpers 8/4,551；B71/B29/B30 等独立入口 | 以作者旅程和真实业务义务为单位，先合并 B71/B33/R01/R19 共享 capture/identity/事实，B29/B30、AU 系列按原能力重锚；优先删除历史矩阵、专用副本、重复证据摘要，不按文件大小删除必要 driver；共享 Tauri AX/CGEvent、真实 transport、原始日志/DB 事实、资源 owner 保留。 | B71/B33/B29/B30/R19；按实际当前场景集中直接验收；B94 现役 driver 不被跨会话覆盖 |
| W3 产品测试与夹具 | application test 203/89,114；agent test 47/25,357（SliceVerify 5,859）；web test 34/12,526；其余测试及前端测试约 44,712 | 从真实业务不变量映射覆盖责任，整族删除只测替身、退役协议、重复层间测试、不可达内部非法状态；同一义务归最合适 owner，保留真实权限、采纳、恢复、来源及字节/版本约束。旧语料 B27/B70 中真实现役实模输入与作者确认素材继续保留。 | B84/现役产品任务；先核独立预期，再批量测试归并，执行适用产品测试与五组运行时不变量 |
| W4 作者消费→产品实现 | application production 135/56,069；frontend production 107/23,919；persistence production 107/15,652；domain/common/agent/web 等 | 先作者可见入口/投影与消费，后统一 Agent/计划、上下文与探索、候选/采纳/版本、Provider/协议与存储，整族删除无消费者及重复事实源；从机制保证不变量。保留明确作者能力，不能从无引用静态扫描直接判死动态入口。 | B87/B94/B91/B78/各真实能力 owner；每域按独立行为与消费者链验收，完整产品义务不缩小 |

执行规则：每波先核真实 owner/依赖和保留对象，只有存在争议或真实风险才深入文件。无独立价值的整族不逐函数审计。范围跨文件可一次实施；采用 Git 差异核对可归属提交，合并改动后统一执行阶段适用门禁。当前已有并行 WIP，不擅自 stage/commit 别人改动；正式干净候选及数据库相关/真实桌面/实模验证在合法资源与协作边界内集中完成。退出标准是系统概念及实际维护义务减少、保留行为有证据，不是代码删除比例；缺证不得签收。

### W0 实施事实（局部验证通过，未提交混合 WIP）

整体移出 200 个历史文件：旧 fixture 194→4（190 删除，保留主样例、原引用映射和两级导航）；候选 Schema 10→0（九 JSON 与索引）。固定 Git 原交付提交 `89b44a95e22f0c4902c5dfff5002838b3097b12d` 可达且是当前 HEAD 祖先，两个原树 `40b54f86944d8325df4d34a575faff679de1c2e4` / `faa06b8269b7e14d01d16f0cb6a88403b9f6974c` 完整可读；原删除文件合计 64,623 物理行（主要历史合成数据与候选 schema，非生产代码减量）。主样例、ref map 与原提交字节完全相等。移除前端 codegen 专属 `model-interaction/` 排除；保留有效 `author_visible/` 排除和其他现有变更。同步规范、归档入口、历史矩阵导航，100 条正反例的场景判据不删，实际完整业务验证归原任务。保留 B27/B70/天龙现役语料与所有真实运行原件。实际检查：前端 codegen Node 语法通过，现役选入 41 个 schema（被移除目录原本全部排除，未改变有效输入集合）；Manifest 38/1/39、NEXT 检查、相关 Git diff whitespace 检查通过；产品/验收源码无旧目录引用。未执行会改写生成文件的完整 codegen、全产品测试、桌面或实模，无新数据库/工作树，无独立提交；正式验证缺口保留。

### W2 责任域批量实施边界（下一大波，不是逐文件待办）

现役原生入口列表可直接读取 42 个实现场景及 1 个能力探针；Manifest 35 active、3 blocked、1 draft，另有 R17/R01/B94 等任务直接入口，不能以登记或数量代替实际验收。共享代码按源文件名静态引用计数（不是执行覆盖率）：`scenario_evidence` 52、`driver` 41、`scenario_driver` 31、`authoring_request_facts` 25、`authoring_capture_evidence` 20、`authoring_call_evidence` 19。保留这些实际公共事实/驱动入口的职责，而非默认保留每行实现。按以下整体责任闭包收敛：

| 整体子族 | 统一保留对象 | 裁撤方向与约束 |
|---|---|---|
| 原生运行底座 | 真实 Tauri 外部操作、runner、resource owner、AX、WS/HTTP、实际等待/进程收尾、原始截图日志 | 不再建设测试专用编排层；归并重复批次起停和证据身份，保留实际授权/故障边界 |
| B71/B33/R08 创作、候选、质量、计划、恢复 | 实际 author input/action、统一请求/调用/历史 facts、run/版本/采纳 join、可见结果 | authoring 31 文件/22,226 行先整族核所有入口，合并重复 IO/capture/投影和重复二次报告；业务断言只在独立义务 owner，纯未消费分支退役。与 B94 共用 auto_maintenance 文件需协调，不覆盖主线 WIP |
| R01/R19 成本与保真 | 实际请求、usage/cache、必要作品材料和来源、R19 当前义务 | request 8 文件/4,551 行；移除已退役独立历史测量变体、复制式 evidence 汇总，保留当前受控成本实验及必要真实观察。不得因历史 R01 draft 缺席删除 R19 共享证据 |
| B29/B30 角色和章节 | 真实角色候选/采纳、结构与顺序、作者操作、同作品版本与负例 | 两族 root driver/evidence 共 5,248 行；收敛重复原生动作及独立采集，不为场景 ID 复制整个系统。角色/章节的不同业务判据保留 |
| AU 系列与 B70/B27 独立实模 | 权限/交付/恢复、真实可见动作、未签语义义务与固定输入 | 同义旅程/旧判定器整族收敛；实际未证的 B27/B70 等不能因框架退役自动变 PASS；当前真实数据、来源与用户主权不变量保留 |

W1 中现存独立 Provider probe 不能仅凭没有 CI 机器调用就删：已发现 tool_call_compliance 源自真实 DeepSeek thinking×tool_choice 400，VS-00I 缓存探针也有独立现役事实。只在替代直接产品验证已核明时退役重复探针，不继续为独立模型能力构建评分/夜间全矩阵。下一轮从 W1/W2 公共入口和完整 authoring 责任族合并决策开始，禁止每处理一个小函数就结束会话。

### W2 第一整族：确定性原生执行编排与失锚场景退役（2026-12-06）

基线 `29191d845cb447557bbf5cc83b02b35e185f20e2`，开工已有 502 个变化路径。删除 D5、AU08、AU12、Q1c、UA01-LOG、VS00G 六套 `native_*_batch.sh`；它们重复启动 runner、轮询 ready、启动外部 driver、等待双退出码及二次状态报告，现役 `tauri_slice_verify.sh` 已管理相同 driver/进程/证据，六套真实 verifier 均独立核 `summary.all_checks_passed` 并在失败时非零退出。无现役业务判定代码读取旧批次 state 或五份专用 preregistration 副本。直接使用现 `quality_accept.sh` 和唯一标签，VS00G 原冻结 600 秒总预算通过现有 `test_env.mjs run --timeout-ms 600000` 调用，历史批次次数及判据保留。未另建 batch 框架。

同时确认 B26 旧 business-output、B28 旧整章确定性矩阵只有旧人工 CUA verifier，现 runner 无 managed driver；B26 还要求现已实现的 B29 角色身份修改为能力缺口。退役这两套 manifest、旧 verifier、B28 独用 seed 及注册/分派；与前期已退役的 B28-SCOPE 分开核实。无 managed driver 的任务专属外部执行必须显式指定，避免无 driver 等待。B26/B28 原任务及 ADR-0019 分别记录现役承接者与待补真实页面义务，不改变产品实现/有效业务测试或历史证据。11 个文件整族移除（约 1,225 物理行），场景集合 35 active→33 active、3 blocked、1 draft 不变。R01/R19/B94 当前成本、维护、恢复、实模预注册与共享证据仍有直接消费者，尤其旧 G6 串行替代尚待 B94 CP5 独立同源证据，不能在本轮整文件盲删。

局部真实验证：两个退休 ID 直接运行均在资源准入前返回 64；现役 Manifest 36 scenarios / 1 draft / 37 manifests 通过，列表 33 active/3 blocked；六族现役 driver/verifier Node 语法、两个 shell 入口语法、NEXT、涉及路径 diff 检查通过。ADR 检查初次发现显式 pending 被误解析、B45 退役 embedded schema 的两条旧引用；按原 pending 合同及现役 schema/采纳仓储测试修正（不恢复旧镜像），复验 33/33 Accepted ADR、347 refs、41 pending 通过。只读检查与无库作用域均完成，未执行六族真实 Tauri、全产品测试或实模；无新建库/工作树，不关闭 B94/B87，不提交混合 WIP。下一实施范围仍是 W2 的共享 authoring/证据族与实际唯一消费者，冻结保留义务后整族处置，禁止按行数或单文件大小裁撤。

### W2 第二整族：原生证据/结果协议（2026-12-06）

开工 HEAD `29191d84`、已有 517 变化路径，期间主线独立推进至 `94359878`。跨 authoring、AU07、AU11、B40 等现役证据族移除无消费的 `native-ws-frames.json`（保留原始 WS 存在性断言）、`native-b71-checks.json`、`behavior-verdict.json` 及 answer-mode 自建 Verdict，真实判据明细并入原生 summary（使命/R05/确认的原材料与来源/判据保持），不缩小业务检查。共同 summary 不再重复旧聚合器的 assertions 镜像；统一现役原生摘要 surface=tauri。历史文件/原始证据不改写。

同步删除通用 Verdict 整族三文件（998 物理行原资产），原必要证据检查归入现役 manifest CLI，详见 B41 当日本节；不新增文件/框架/元测试。真实 runner 失败、必需证据缺失、错误场景/非 Tauri summary 以及真实模型未独立审读均不能经通用入口 PASS。直接执行空证据负例 exit67（0/5）、历史原生 smoke 缺 ui_state exit67（4/5）、历史 browser exit67（3/5），不伪造证据，不重写旧结果；七个实际入口模块加载、Manifest（36/1/37、33 active/3 blocked）、NEXT、Node/bash 语法及 diff 检查通过。未执行真实桌面、完整产品回归、模型调用，无新增 DB/worktree，不签 B94/B87，不提交混合 WIP。W2 后续仍以完整作者旅程及独立证据责任族为单位（尤其真实 B71/B33/R05/R19），不重复造判定器；B94 旧 G6 依赖待 CP5 独立验证后裁撤。

### W2 第三整族：旧真实模型专属验收入口（2026-12-06）

开工 `94359878e3e9743a8faa032d69c3297e8bdd7433`、已有 524 个变化路径。跨 B71/B33/R05/R19/B94 的真实消费者核定：B33 仍供 R18 实际创作采纳与 R19 来源边界；R05 当前材料与 C9/G2、R19 成本/保真有独立义务；B94 正按 CP3-R1–R5 重构供给，原 G6 只在 CP5 独立现役证据建立后退役。不得按文件名前缀整体删除仍被现役任务消费的共享原生能力。

退役 B27 旧 M1/M2 专属 batch/driver/verifier/seed/manifest、B39 AU15 旧 Strata A0/A1/A2/D6-A 独立 batch/driver/verifier/seed/manifest/sidecar/CLI，以及 B70 旧 Strata holdout 预注册生成器/helper/manifest。共删除 15 文件、3,408 物理行（不含 runner 分派及文档的净变化）。删除三条 runner 注册、启动、verify、seed 分派，不留兼容入口、不新建替代执行器。B70 现役 batch/capture 明确拒绝 Strata behavior，使用已登记 Splash+b71-first-consumer。B27/B39 原材料供给、真实 D6-A 创作采纳、逐调用 observation/used refs、合法零探索、真实原话/字节、模型语义/独立复核仍按原任务核定，保留实际产品测试及现 B71/B33/R18/B94 入口；后续正式验证需重新冻结适格前态及自然输入，不能凭共享入口存在或其它案例成功代签。原 AU15 D6-A 第二章未完成、A1/A2 缺证、B27 CP4 M02/M18 质量残余、B70 holdout 未覆盖及旧分母全部保留；同步 B27/B39/B70/B42、ADR-0030、当前质量索引。历史证据、用户确认素材和生产代码不改动。

实际检查：三条退役 ID 均在资源准入前返回 64；Manifest 33 scenarios/1 draft/34 manifests，33 active、0 blocked（仅登记计数，非业务全绿）；B71/B33/B29/B94 四个现役模块成功加载；两个 shell 入口语法、NEXT、33/33 Accepted ADR（347 refs、41 pending）、涉及路径 diff 检查通过，执行源码无旧路径引用。未执行产品测试、真实桌面或模型；无新增数据库、工作树或混合提交。W2 下一步先核原生 authoring/answer-mode 等是否与更新后的真实作者旅程重复、是否仍有不可替代判据，再整族裁撤；对 B94 当前依赖保持有界保留，不因追求减量扩大主线风险。

### W3 第一整族：替身语义、历史守卫及重复 Prompt 测试（2026-12-06）

W2 已裁撤明确无独立价值的外层机制和旧入口，尚存真实 authoring/恢复/来源与 B94 CP5 依赖的验收职责，暂不继续局部磨 W2，不把未签收义务视为完成。转入 W3，初始产品测试及支撑 479 文件/171,888 物理行（Application 203/89,130；Agent 47/25,357；Persistence 52/15,030；Frontend 59/14,040；Web 34/12,526；Common 19/7,100；Domain 49/6,824；其余 16/1,881）。开工本轮 HEAD 94359878，已有 551 个变化路径；B94 CP3-R1 主线有并行修改，不据全仓差异归属本轮。

W3-A：删除 B34 专属替身语义测试、CP3c 已退役模块永久黑名单、SystemIdentity 源码词面扫描、叙事 CSS 字面测试四完整文件，混合 creative_artifact/decision_surface_card_contract/ModelContextWindowSettings 仅删源码扫描或 CSS 固定实现断言，保留真实候选/卡片/权限/设置行为。CI 移除叙事 CSS 测试调用；保留实际资源所有权测试。B34 旧模型实验和冻结语料、现役真实自然输入/讨论/候选/采纳义务不变。SliceVerify 仍有实际原生场景消费者（例如 B71 pending 后继查询），不随专属替身测试盲删。W3-A 精确涉及测试路径减量 312 行。

W3-B：同一判断策略不在策略 getter 与真实出站请求重复固定中文文案；authoring_task_policy_test 保留目录确定性顺序、已登记称谓和权限拒绝实际行为，删除重复文案/固定版本断言。real_creative_role_task_test 将大纲/角色创建及修订归入一组实际任务类型/结构/材料核验，保留角色演化独立类型、无效事件与响应拒收、实际修订原字节和范围；整章/局部/仅换行三范围共用结构与有序版本/原话校验，不重复历史模板全文。real_task_prompt_test 保留实际投影工具 schema、必要映射/可选 rationale 和 used refs 结构，不重复说明性文案。当前 W3-B 三文件相对开工版本删除 283 行、新增 46 行，净减 237。A+B 涉及测试路径合计删除 595、新增 46，净减 549；不包含其他并行变更。

实际无库验证：W3-A 相关 Elixir 解析、CI YAML、退役路径引用、Manifest 33/1/34、NEXT、33/33 Accepted ADR 通过；前端实际 vitest 设置组件 12/12。W3-B 目标文件 mix format 检查通过；Agent 子 app 独立 mix test --no-start 因 umbrella runtime 配置引用 Application.AutoMaintenanceConfig 未加载而未进入断言，改用根项目 mix test --no-start 两个实际测试文件 22/22；根项目 mix run --no-start 直接加载既有 ExUnit Application 三文件及其已有 fixture 模块 24/24。未启动 Repo/模型、未建库、未创建 worktree；无全后端集成/真实桌面验收，不提交混合 WIP。W3-A/B 只记上述局部证据，非全部测试质量已核定。

W3-C 继续按整个不变量族裁决：已核 R08 response_validation，Common 负责结构/身份/投影，Agent NativeToolExchange 负责执行回执，Application JudgmentProtocol 仍有实际 invoke/重试、错误归类、transcript 返回/恢复路径，SessionMessageRead 另有持久回查职责，不能凭测试名称近似删整文件。后续先核低层真实 owner、上层独立边界及实际可达反例；上层只保留证明连接/业务差异的最小真实场景，纯重复矩阵由最适合 owner 承担，避免为了行数削弱权限、版本、事务、恢复和来源。W3-C 尚未实施删除。W3-D/E 以真实可达风险和现役 fixture 消费者为依据，未启动。

### W3-C 第一责任族：确认接管、作者动作及结果协议（2026-12-06）

基线 94359878、已有 556 变化路径。核采纳事务/版本/真实来源、作者动作受理/幂等/确认、TurnResult 投影、前端 wire 和 UI 消费的真实 owner。Persistence 事务与 Application 授权、Web 真实消息/ACK/重连、Frontend 解析及操作绑定分别保留独立判据；未按名称近似删除 B28/B47、事务回滚或并发/幂等、跨作用域等真实测试，也不碰 B94 R1 请求供给。

前端：退役 `schemas.test.ts` 与 `turn_result_candidates.test.ts` 两完整文件（414 行）。旧生成 LedgerEntry 仅测试引用，无当前生产直接消费者；实际账面 wire 保留其现役测试。候选数组测试只验证自己构造的对象、未执行页面。将原有效候选/卡片/采纳七态/投影/自由回答绑定/未知或缺失字段检查集中到现役 `turnResultWire.test.ts` 的真实 validate 与 parse 入口，覆盖漂移 issue 和原 payload 保留；该入口告警后透传，不假称拒绝 payload 或授予权限。保留真实 candidateSelection、authorActionReceipt/Submission、组件及 Tauri 业务行为义务。

Web：两套非采纳确认接管测试前态、setup、授权来源、等待辅助及成功/重复路径高度重复。删除完整 `workspace_channel_confirmation_handoff_test.exs`（614 行）；将其独立的异 owner/跨作品拒绝与回滚、Application 启动及 tool_started 在首响应前真实持久化、Channel 唯一投递及序列核对三案归入 `workspace_channel_confirmation_acceptance_test.exs`，复用既有 seed/setup/join/await helpers。确认 child profile/完成状态/行为关闭、拒绝后反向确认必须因已消费而拒绝与零重复副作用并入既有对应测试；原重复成功及重复确认由既有真实竞态、回执重放、身份/作者原话判据承担。两文件 20 测试→单文件 17 测试，非将 17 例视为已运行；不新增 test helper 模块或生产代码。当前五个测试路径精确删除 1,048 行、新增 486 行，净减 562；三完整文件退役。文档及任务索引同步。

实际无库检查：前端五文件 65/65（TurnResult 16、ledger 5、candidateSelection 4、authorActionReceipt 24、authorActionSubmission 16）；目标 prettier 与 eslint 通过。Web 归并后 Elixir 解析、mix format、根项目 MIX_ENV=test mix run --no-start 编译加载实际 test module 成功，ExUnit autorun=false，检查 Repo 未启动。17 个需要实际 Sandbox 的 Web 测试未运行；不代签确认事务/事件时序、全后端或真实桌面。无新 DB、worktree 或模型调用，不提交混合 WIP。下一批 W3-C 以候选采纳/章节范围/版本事务及跨层重复的完整义务族为裁决单位，必要时推进 W3-D/E 对不再适用的历史防御及 fixture 进行整族清理。

### W3-D/E 第一责任族：测试 Provider 的历史请求兼容（2026-12-06）

基线 94359878、开工 577 变化路径。核全部 test-support 模块的实际引用：WorkspaceChat harness 仍被 editing/historyRecovery 消费，SliceVerify/Stub 及共享 fixture 均有现役产品测试/原生验收消费者，不以扩展名扫描误判为无人使用。生产 Gateway 唯一输入为 canonical RequestIR；全部明确的旧 SliceVerify.complete 直接调用均在实际 IR 测试中，Stub.complete 无调用者。原 test-support 仍同时维护旧 complete/4、非 IR 工具目录/choice、text/v1 日志、文字探索观察段回退和无用候选 scope 归一字段。按现役唯一输入删除这些机制，execute/5 与 fixture_result/5 只接收 RequestIR，实际产品测试迁入已有 fixture_result/5；删除 agent_run_judgment_plan_flow 中只验证替身自身标记选择的用例。内部材料文字视图及仍被现役场景消费的意图刺激暂保留，TestProviderPrompt 的真实 wire 检查职责不变。不变更生产 Provider、作者数据、原始日志和 B94 当前实现。

六个代码/测试文件相对本轮开工净减 192 物理行（含格式整理），无新增文件/兼容框架。本轮尚未将大型替身整族重构完成。生产 action receipt、BehaviorState、MemoryLog 等历史持久读取兼容仍有实际存储/作者数据保护风险，未以“无发布”假设旧数据不存在；后续需以真实生产写入 owner、存储契约及可保留数据的迁移策略先定边界，而非直接删除兼容测试。

实际无库验证：MIX_ENV=test mix compile --warnings-as-errors 增量编译通过，六目标文件解析与 mix format --check-formatted 通过，退休入口/arity 无剩余源码调用。仅启动 :novel_agent 及其依赖，实际执行既有 Gateway 三例（统一执行流、工具结果作者叙述、结构化创作候选）3/3 通过，前后确认 Repo 未启动。两份修改的 Application 集成测试模块在根项目 mix run --no-start、ExUnit autorun=false 成功编译加载，未执行其 DB 断言。不签真实桌面、全产品回归及 B94/B87，无新增 DB/worktree、外部模型调用或混合提交。后续 W3-D/E 应以真实废弃机制及其依赖闭包为单位，不再为了删几十行在同一必要替身内部无限抠细节。

### W4 第一责任族：作者动作的第二执行通道、临时状态及历史回执（2026-12-06）

基线 94359878，开工已有 585 个变化路径，保护 B94 CP3-R1 并行迁移。项目画像为未发布研发阶段，内部无兼容承诺，作者内容必须保留。实际 producer/consumer 核查：dev/prod 均开启真实 persistence；短动作已有 AuthorActionCommit，工具确认及质量修订已有 AuthorActionAdmission，预算与报告裁决已有真实回执 owner。原 WorkspaceChannel 仍为无持久化测试保留采纳/编辑/放弃/方向/采纳确认的第二执行路径，并维护内存幂等账本、current_turn_id/active_behavior 镜像、缓存 source 查找、执行后 best-effort 回执写入。这些状态在真实持久事务之外不能作为授权事实。

整族删除 Channel 非持久动作分流、缓存授权、当前行为/轮次镜像、内存账本及其 lookup/record/key helper、ActionIdempotencyService.record 事后写回执、payload-only digest 和 legacy 受理/回放分支。当前短动作经 AuthorActionCommit，持久写端口不可用时明确失败而非模拟成功；实际回执 lookup 不因测试配置关闭，缺失/不支持的受理版本不能授权重放或重执行。保留现有真实语义摘要、DB 唯一约束、事务内来源/权限/业务效果/回执验证、AgentRun 运行与实际投影、只读候选继续讨论及其会话结果缓存。AuthorQuestionRepo 独立回复事务仍实际使用 AuthorActionReceiptRepo.record，故保留该仓储入口。历史原始记录与作者内容不改写、不删除、不猜测其存在量；旧版本动作被重传时返回明确错误。这是当前运行边界前向收敛，不是历史数据迁移。未处理 BehaviorState codec、其余全局 persistence 注入或 B94 供给机制（DialogueGateway 其余直接调用路径已于 W4 第二批整族退役，见下节）。

测试同步删除旧 socket 模拟采纳/方向矩阵、内存幂等账本测试和无消费者的行为镜像自证；真实持久化 adoption/confirmation/direction commit 的独立正负例保留。既有 v3 测试改为实际持久会话中仅缓存候选/方向不得授权；旧回执缺版本测试改为明确拒绝且原记录不变、不新增 run；重传使用实际 receipt，保留真实并发竞态测试，不再通过关闭持久化来制造 precheck miss。五个生产代码模块（不计仓储文档注释）净减约 528 行，六份测试文件相对本轮开工净减 925 行（其中 confirmation_acceptance 相对开工 1350 行净减 4，不能把上一轮归并重复计入）。本批净减约 1453 行，不新增文件、机制或兼容层。

验证：开发及测试环境增量 mix compile --warnings-as-errors 通过；现役 ActionRoundtrip 24/24 实际无启动执行通过，五个受影响 Web 测试模块仅在 ExUnit autorun=false、Repo 未启动状态编译加载；修复旧 socket 变量的编译警告。正式持久动作的集成与桌面效果未实际执行，不代签验收。无新增数据库、worktree、实模调用或混合提交。下一批 W4 审查同样从现役持久化 owner 与实际作者消费出发，优先彻底退役独立旧执行/状态镜像族；保护真实读写、失败恢复和历史证据，不回到逐测试字面量清理。

### W4 第二批：DialogueGateway 退役与执行/持久化职责统一（2026-12-06）

**代码层已落地**：`NovelApplication.DialogueGateway` 整模块删除（165 行），与 B94 请求供给主链同提交 `32e26fb1`（"退役 DialogueGateway、NovelDomain ToolRequest/ToolResult 及无现役消费者的守卫与替身"）。核对职责迁移：对话执行入口统一为 `DialoguePlanningService.plan_agent_run/1..3` + AgentRun 生命周期（`WorkspaceChannel` 仅路由）；结果持久化统一为 `TurnInteractionService.persist_trace/4`、`record_result/4`、`trace_to_attrs/3`，经 `InteractionLifecycle` 归一 jsonable、状态与回执；同步删除 `dialogue_gateway_test.exs`（176 行）。全仓现役源码零 `DialogueGateway` 引用，`MIX_ENV=test mix compile --warnings-as-errors` 通过。保留真实业务边界：`confirm_before_execute` 只是动作类型字符串、由 `AuthorActionConfirmation` → `AuthorActionCommit`/`AuthorActionDecision` 受理；`DialogueFrame.validate/1`、`TurnExecutionService` 工具执行、`AuthorQuestionRepo` 回复事务不变。

**外层收口（本批实际执行）**：删除实现后同步修正验收与运维文档中指向已删模块/测试的证据引用，避免把已退役测试当作现役"当前证据"：
- `quality/invariants/README.md`：I3 主链入口由 `DialogueGateway.handle_input` 改为现役 `WorkspaceChannel → DialoguePlanningService → AgentRun`。
- 验收文档 13 份：AU-01/02/03/04/05/06/07/09/12、SU-02/03、acceptance README、E2E-01、model-interaction-coverage。逐处把"当前证据"中的 `dialogue_gateway_test.exs`、`v3_full_chain_test.exs`、`dialogue_gateway_real_loop_test.exs`、`planner_real_llm_test.exs`、`creative_exploration_loop_test.exs`、`slice_verify_test.exs`、`native-tauri-verifier.test.mjs`、`WorkspaceChat.availableActions.test.tsx` 替换为已核实的现役承担者（`dialogue_planning_service_test.exs`、`turn_interaction_service_test.exs`、`trace_replay_service_test.exs`、`planner_provider_failure_message_test.exs`、`au03_context_turn_matrix_test.exs`、`workspace_context_test.exs`、`candidateActionGroups.test.ts`、`UICards.candidateArtifactActions.test.tsx`、`traceSummaryView.test.ts`、`assistantDisplayName.test.ts`）；无可证明替代处明确标注"已退役、不再构成现役证据"；删除会直接失败的 `mix test`/`pnpm test` 命令及不存在的 `novel_e2e` 应用路径；`Planner.parse_json_retry/3` 等已删符号同步清理。
- 历史保留：`docs/design/adr/`、`docs/design/contracts/`、`docs/project-ledger.md`、`docs/product/user-journeys.md` 中的 `DialogueGateway` 历史决策/交付记录不改写；E2E-01 头部新增 2026-12-06 证据锚点，统一声明已退役应用与测试仅作历史记录。

**验证边界**：本轮只做文档/证据一致性收口，未改产品实现。实际执行：验收文档失效引用盘点（`_test.exs`/`.test.mjs`/`.test.ts` 三类）复跑，剩余命中均为显式"已退役"标注或被头部统一声明覆盖；涉及路径 `git diff --check` 通过。**未执行**：数据库集成测试与桌面原生验收——`config/test.exs` 要求外层 `test_env` 显式分配 `NOVEL_DB_PATH`，且工作树存在并行执行者在 `author_question` 链路的未提交改动（`author_question_repo.ex`、`author_question_service.ex`、`dialogue_planning_service.ex`、`turn_interaction_service.ex` 等），当前不构成干净候选。上述由后续干净候选单独承担，不据此宣称 W4 第二批验收通过。本轮无新增数据库、工作树或外部模型调用，未触碰、未 stage 并行执行者的改动。

### 2026-12-06 文档与实现一致性：schema codegen 章节收口

`docs/design/tech-stack/09-schema-codegen.md` §6「Contract test」声明了两个 CI 必跑测试（`schema_consistency_test.exs`、`schema.test.ts`），实际全仓不存在；现役一致性与跨端字段约束由 codegen 漂移检查直接保证（`mix codegen.enums --check`、`pnpm codegen:schemas` + `git diff src/generated`，见 `.github/workflows/ci.yml`）。按「不再为已由生成机制保证的约束建第二层验证」删除契约测试示例，§7 改为现役 CI 实况，§8 演化纪律与 §9 历史 TBD 同步标注。验证：章节表格列数、涉及路径 `git diff --check` 通过，CI 中确无 schema contract test 任务。

### W4 第三批候选：测试专用 persistence 注入族（已盘点，被并行 WIP 阻塞）

盘点结论：产品代码有一套只可能在 test 配置下触发的执行路径，构成「为测试方便保留额外路径」的残余：

- `config/dev.exs` / `config/prod.exs` 均为 `inject_real_persistence: true`，`config/test.exs` 为 `false`；`NovelApplication.inject_persistence?/0` 与 `WorkspaceChannel.real_persistence_enabled?/0` 读取同一开关。
- 25 个 `NovelApplication.persistence_*` 注入函数在开关为 false 时返回 nil；`TurnInteractionService.call(nil, :receive, attrs)` 会**伪造成功回执**（`source_turn_ref: attrs.turn_id`），其余操作返回 `{:ok, :not_configured}` 静默成功——真实环境不可达，只在测试关闭注入时可达。
- 影响面：17 个测试文件使用 `Application.put_env(:novel_web, :persistence, ...)`。

裁撤方向（整族，不拆）：删除开关与 nil 分支，产品恒用真实 persistence；测试改为真实 Sandbox 持久化，删除「未配置即成功」语义。前置条件：需在干净候选上实施并可跑数据库测试；当前 `novel_application.ex`、`turn_interaction_service.ex` 正被并行执行者的 `author_question` 链路改动占用，本批不动。

同期核实保留项：`BehaviorState.from_map/1` 的 legacy lifecycle/resolution 兼容读的是已持久化历史 `turn_result`（`adoption_confirmation` 从 source turn 的 `behavior_state.active` 恢复），有真实作者数据消费者，按数据保护红线保留；`MemoryLog` 是现役 transcript 核心；`AuthorActionReceiptRepo` 已无 legacy/compat 分支。

跨任务发现（不在 B80 实施）：`docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md` 仍写「测试归现 `native_b33_evidence.test.mjs`」，该文件已随退役递归测试删除，属 B87 现役契约，由 B87 责任域修正。全仓 `native-tauri-verifier.test.mjs` 等历史引用集中在 `tasks/slices/*`、`docs/project-ledger.md` 等历史任务与台账，按历史证据不改写。

### 2026-12-06 W4 验收前置核查：干净候选被暂停会话 WIP 阻塞

为取得 W4 第二批（DialogueGateway 退役）的验收基线，先验证工作树中暂停会话的 `author_question` WIP 是否可提交。使用现役 `scripts/lib/test_env.sh` 的 `novel_test_db_prepare` 在授权临时库中实际运行三个受影响文件：

- 命令：`bash -c 'source scripts/lib/test_env.sh && novel_test_db_prepare --quiet && MIX_ENV=test mix test author_question_roundtrip_test.exs turn_interaction_service_test.exs b81_cp2_session_derivation_test.exs'`
- 结果：**50 tests / 1 failure**（run `860f1a7678355c4e`，证据 `artifacts/w4-wip-verify-20261206-3/`，`scope_removed=true`、`database_claims=1`，临时库及其 sidecar 已回收）。

唯一失败是暂停会话**新增**的断言「准备之后的采纳处置由同一当前状态供应给实际判断与目标目录」（`turn_interaction_service_test.exs:135-150`）：测试期望判断阶段消费最新持久化的 `pending_adoptions`（new-artifact）与已处置项，实际仍返回准备阶段快照（old-artifact）。核对 `dialogue_planning_service.ex` 的 `judgment_scope/2` 与 `TurnInteractionService.context_payload/2`，二者均从准备阶段 `context.interaction_state` 派生，没有从持久化重读 adoption 状态的实现；`InteractionLifecycle` 也没有 adoption 读取操作。属**测试先行、实现未做**。

该缺口属 B94 有界上下文供给语义，不是 B80 裁撤范围；且其自然实现路径会新增一个 `persistence_*` 注入函数（与 W4 第三批要裁撤的 `inject_persistence?` 族方向相反）。因此：暂停会话 WIP 不可提交，工作树不构成 W4 验收所需的干净候选，W4 第二批数据库集成与桌面原生验收继续挂账。本轮未修改该 WIP 的任何文件、未 stage/提交，未在干净基线外制造验收证据。

### 2026-12-06 大族普查结论：便宜删除阶段已结束

在 W4 验收被暂停会话 WIP 阻塞后，按「扇出优先」重新普查可整族裁撤对象，用确定性判据逐项验证，结论如下。

| 判据 | 扫描范围 | 结果 |
|---|---|---|
| 零外部引用生产模块 | 全部 `apps/*/lib`（全限定名+短名双匹配，排除 Mirage） | 仅 12 个 `NovelFoundation.Enums.*` 枚举，且其中 11 个有 JSON SSOT、1 个（`projection_refresh_status`）连 SSOT 都没有；后端零引用、前端 generated 零消费 |
| 孤儿验收入口 | 47 个 `scripts/native_*.mjs` 对 34 个现役场景 + 脚本/文档引用 | 0 个孤儿；每个入口至少 1 处真实引用 |
| 纯自证测试（不触及任何生产模块） | 全部 `*_test.exs` | 0 个 |
| evidence 模块重复 | 15 个 `authoring_*_evidence.mjs` | 251 个导出函数几乎无重名，各有独立业务判据，非复制粘贴 |
| 重复层间测试 | 全仓测试标题归一化比对 | 20 组跨文件重复；最大族为 provider conformance 矩阵（Splash/Strata 约 300 行结构重复，Anthropic/DeepSeek/LM Studio 同类），可收敛约 1,000 行 |
| 同一事实多权威来源 | 采纳状态写入/读取链 | 单一读取 owner `WorkSessionRepo.adoption_state` + `InteractionLifecycle` 归一，结构已收敛 |
| 巨型模块职责 | `agent_run_server` 3684、`turn_execution_service` 3402、`adoption_repository` 2900、`adoption_workflow` 2840、`workspace_channel` 2569、`dialogue_planning_service` 2547、`pending_artifact_workflow` 2516 | 属 B78 登记的存量职责债务，受 B87 R17 约束，非 B80 可直接删除对象 |

**结论**：B80 已完成的大族收敛后，剩余项都不再是「明确冗余、删了就有确定收益」的对象。当前剩余可收敛项分三类：

1. **需设计授权**：12 个零引用枚举镜像（删 `docs/design/schemas/foundation/enums/*.json` 或改 codegen 范围，涉及设计 SSOT）。
2. **需测试重构**：provider conformance 矩阵合并（约 1,000 行，属 W3「同一义务归最合适 owner」方向，需真实跑测试验证）。
3. **受主线约束**：B78 巨型模块职责债务（B87 R17 后）。

这意味着继续在 B80 内寻找「大族」的边际收益已经很低；更有价值的推进是：完成已删机制的验收闭环（W4）、或取得上面第 1/2 类之一的授权。本轮只做只读普查与结论登记，未改产品代码、未删测试、未新建数据库或工作树。

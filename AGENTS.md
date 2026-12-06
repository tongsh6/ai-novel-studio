# AI 编码行为约束

本项目是 Elixir/Phoenix Umbrella + TypeScript/React 前端项目。以下规则适用于所有在此项目中工作的 AI 编码助手。

## 最高优先级工程约束：Git 工作树（作者 2026-12-02 明确）

**默认且优先在当前主工作树完成研发、测试与验收。未经项目维护者（作者）事前明确同意，禁止新建任何附加 Git 工作树；经授权创建的工作树，用完必须及时清理。** 本规则是项目级硬约束，不是可随任务调整的工程偏好。普通任务授权（包括“继续推进”“开工”“完成整个批次”）不包含创建工作树的权限。

- **事前授权**：确有必要时，先说明当前主工作树不能满足的实际原因、拟创建的工作树数量、基线与用途、预期使用范围和清理条件，获得作者明确同意后才可创建。未授权或授权范围不清晰时，继续使用主工作树；确实无法推进则如实说明阻塞，不擅自创建。不得借助子 Agent、工具（含 WebCodex 的 worktree 模式）、脚本或自动化间接创建以绕过授权；detached HEAD、临时验证目录中的 Git 工作树同样适用。
- **使用结束即收口**：工作树完成其授权用途、任务取消或不再需要时，立即核查运行依赖、未提交修改及未合入提交。将仍有实际价值且符合当前设计的改动验证后整合至当前主线；已合入的重复内容和已替代的实现直接退役。按既有证据规则保留必要历史验收原件及最小可重建依据，再通过 Git 正常移除工作树并核对剩余清单。禁止以长期归档、等待下一批任务或后续统一清理替代本次收口，也不得盲目合并、强制删除未核实内容、丢弃有效工作或真实作者数据。
- **任务结束检查**：每次涉及工作树的任务或交接结束前执行 `git worktree list`，确认本任务创建且已无用途的工作树均已移除。若因有效未整合改动、运行任务或必要证据依赖确实无法安全清理，明确报告具体路径、阻塞原因与清理条件；该工作树的清理义务仍未完成，不得静默遗留或宣称已清理。

本规则适用于所有 AI 编码助手、协作者、子 Agent 和工具，优先于下文任务流程、并行策略、验收安排及工具默认行为。唯一例外是作者针对具体创建行为作出的明确授权；授权创建不免除清理义务。

## 最高优先级工程约束：数据库与数据最小化（作者 2026-12-05 明确）

**非必要不创建数据；任何 AI 研发、测试、验收、诊断或工程自动化需要创建数据库时，必须先取得项目维护者（作者）的明确同意。** 与 Git 工作树约束同级，优先于任务、工具默认行为、验收和提交门禁。普通“开工”“继续”“做完批次”、以往模型调用授权、测试通过要求均不构成建库授权。

- **单一常驻开发库（作者最新裁决 2026-12-05）**：正常研发只保留一个现有常用开发库（当前配置 `priv/ai_novel_studio_dev.db`）。历史测试、验收、诊断数据库及其工作副本不常驻、不因报告引用或未来可能复跑而保留；任务结束必须回收。确需跨次保留的特殊测试库须另获作者明确同意，不能由 AI 自定例外。作者真实作品库、不可替代的作者数据、借用库及非项目工具缓存不属于研发测试库，不擅自删除或合并。旧验收依赖已回收的库时登记为需重锚/重新授权，不自动建库、不伪造验收。
- **先查重、再申请**：先核已有数据库/只读资料、当前 schema、归属、复用可行性和事务隔离能力；优先纯验证、现有合适的只读材料或授权库内可回滚事务。确需新库，说明不能复用的具体原因、用途、数量上限、准确路径或受限目录、数据来源、隔离方式、保留理由与退出清理条件；经作者事前明确同意后在授权范围内创建。未经授权的间接、自动、隐式建库同样禁止，包括 SQLite 自动打开缺失文件、临时/内存库、测试/CI/子 Agent/原生验收、复制、快照、恢复到新库、重建已存在的库等；未授权或新增次数超范围时停止该动作并说明阻塞。不能通过复制作者库、自动重试或设环境变量自授权限。
- **创建即承担完整生命周期，默认释放**：授权创建不等于授权保留。合成测试/验收数据库及其工作副本是消耗性资源，每个新增库必须有明确 owner/用途；完成、失败、取消或用途终止后，先停止该 owner 的写入并关闭连接，再立即回收主库及同源 WAL/SHM/journal。例外保留须有明确的当前消费者、不可替代的证据用途及释放条件；历史报告曾引用、旧批次 PASS/FAIL、归档目录存在均不构成无限保留理由。禁止将整库复制、移动到历史目录或压缩归档作为清理完成；报告、原始传输/日志、截图等有效证据与消耗性数据库分开管理。无需独立数据库的诊断不执行可能建库的命令；需建库才能验证的门禁如实标 blocked，不能降级或伪造通过。
- **历史清理与作者数据红线**：以实际资源归属/批次统一清理可确认的废弃合成测试库，不要求逐库证明无价值；举证责任在继续保留方，不在清理方。只检查足以划定所有权、排除在用与现役不可替代依赖的事实。保护真实作者数据、借用库、必要原始证据，以及可能包含真实数据的未知归属库；不按全仓扩展名盲删、不因单纯历史文档/报告提及就保留。清理不创建备份库；确需新备份仍须作者批准。记录批次范围、例外及实际删除数量，复查存量；不把重复审计变成资源永不释放的理由。
- **作用范围**：此为项目推进和 AI/工具执行的硬约束，不新增产品运行时的验收感知逻辑，不干预作者本人主动的正常作品业务操作。现有工程执行仍按 [quality-gates §2.5](docs/engineering/quality-gates.md#25-测试环境作用域与-fixture-生命周期2026-11-13-设计) 收口；任何工具和协作者都不得绕过本规则。

## 最高优先级工程约束：禁止测试的测试（作者 2026-12-06 明确）

**测试必须直接验证真实产品行为、产品运行契约或具有独立非测试用途的工程能力；禁止测试的测试代码，禁止套娃式测试。** 与数据库及 Git 工作树约束同级，优先于测试覆盖率、既有门禁、任务完成和工具默认行为。

- 禁止以测试脚本、验收 driver/oracle/verifier、测试夹具、Mock/Stub、专用测试适配器、测试编排或证据判定器本身为被测目标建立第二层测试；不得为其再生成合成验收批次、数据库、模拟报告或第三层验证。不得通过改名、移动路径或称为“工程契约”保留没有独立非测试消费者的元测试。
- 一层直接验证仍必需：产品单元/集成/真实桌面验收及现有独立系统不变量直接验证产品。使用 Stub、Mock、fixture 作为输入/依赖替身不等于测试替身；对同时承载实际产品运行或非测试研发能力的模块，按真实职责直接验证，不扩大为其测试支撑的自测。
- 测试与验收工具的可信度来自简单设计、独立的业务预期、源码 Review、实际执行记录及原始证据交叉核对，而非递归测试套件。资源保护、真实行为不变量与缺证阻断不因删除元测试而减弱；不得让删除测试变成业务缺陷的销账方式。
- 发现既有套娃测试，核清真实目标和消费者后直接删除其专属测试、夹具、重复模拟数据、运行注册、门禁命令及现役文档引用；仍承担真实业务验证的素材和执行入口继续复用。混合文件保留直接产品义务，删除对测试替身自身的断言。历史真实证据与作者内容保持不变。禁止新建“检查测试的测试是否删除”的测试或框架。
- 执行者必须能解释每个保留的测试所直接保护的真实能力；没有独立被测目标的测试不属于项目资产，不为它保留数据库或增加基础设施。此原则适用于全项目、所有 AI、协作者、CI 与子 Agent。

## 最高优先级工程约束：禁止过度假设与过度防御（作者 2026-12-06 明确）

**只为当前项目真实可达、具有实际工程价值的行为与故障设计实现、校验和测试。仅在逻辑上可以想象、实际运行几乎不可达且无现实风险依据的情形，不应保留对应防御代码和测试。** 与禁止测试的测试、数据库及 Git 工作树约束同级。

- 以现役 producer/consumer、输入边界、类型/状态不变量、依赖真实行为和项目运行形态证明可达性；不能只凭“理论可能”、随意构造内部非法状态、Mock 破坏已有契约、历史接口或未来假想需求证明必要性。未知不等于不可达，也不自动要求增加防御。
- 优先从责任边界、数据结构、唯一所有者、状态转换及已有约束保证正确性。已在权威边界保证的内部不变量，不在每层重复校验、兜底、修补或兼容；不为假设错误增加异常分支、重试、恢复协议、特殊状态或测试矩阵。
- 新增或保留非正常路径须有实际调用、真实故障机制或可信影响依据；结合发生可能性、后果、复杂度、维护成本判断。真实外部不可信输入、并发/取消/超时、进程异常退出、数据完整性、安全权限及作者数据保护等可达且有实质后果的边界不因低频而删除。不能因难复现、当前测试失败或缺证就宣称不可达。
- 核实冗余或不可达后，同步删除防御实现、专属测试、fixture、注册和现役文档；不只删测试留废代码，不用新框架或大规模人为注入故障验证已被结构排除的情况。保留独立业务判据与真实风险边界，不以测试数量、覆盖率或删除行数驱动重构。
- 适用于全项目所有研发和验收活动；以整体架构与当前主线为先，按实际影响的责任模块收口，不无边界逐个假想异常钻研。
- **研发阶段代码必要性收敛（作者 2026-12-06 明确）**：从外到里、从大到小、从消费者到提供者，优先退役整套无现役价值的机制。明确冗余直接删除；未能说明当前必要性的代码资产默认退役，举证责任在保留方，不要求逐项证明绝对无用。保留已确认产品能力及其真实风险/安全/数据完整性义务，保护作者数据与有效历史证据；不以删掉测试、缺证或不可逆数据破坏冒充能力完成。需要恢复时按当前设计最小实现，不复活历史兼容体系。

## Project Operating Context

工程设计、实现、重构、数据、兼容和发布任务开始前，必须读取唯一项目画像：

Profile: `docs/engineering/project-operating-profile.yaml`

AIEF v1 normative specification: https://github.com/tongsh6/ai-engineering-framework/blob/main/docs/standards/patterns/project-operating-context.md
AIEF v1 JSON Schema: https://github.com/tongsh6/ai-engineering-framework/blob/main/docs/standards/schemas/project-profile.schema.json

本项目遵循 AIEF Project Operating Context v1 契约，但项目画像位置服从本仓库既有 SSOT；禁止为了使用默认路径而新建平行的 `context/` 目录。

本仓库采用既有 SSOT 下的手动接入，不运行 `aief-init retrofit`：该命令会创建默认 `context/INDEX.md` 与 `context/` 目录，违反本仓库的文档结构约束。

使用规则：
1. 区分 confirmed、proposed、unknown、stale；不得把 unknown 当作 none。
2. 生命周期只提供默认策略；真实作者内容、已确认承诺和系统不变量优先。
3. 不得自行修改人工确认字段；发现画像可能过期时提出证据和待确认建议。
4. 任务级调整必须限定在当前任务，不得反向修改项目画像。
5. 本项目的实体查重、作者内容保护、比例适度工程和文档 SSOT 约束必须参与工程决策。

项目画像是项目级身份、生命周期和责任事实的唯一来源；任务进度仍由 tasks/ 维护，技术结构仍由 docs/design/ 与仓库代码维护。

---

## git
### commit message 规范
使用中文 message，使用以下格式：
<type>: <subject>
- feat: 新增功能
- fix: 修复 bug
- docs: 仅文档变更
- style: 代码格式（不影响功能，例如空格、分号等）
- refactor: 代码重构（既不是新增功能，也不是修复 bug）
- perf: 性能优化
- test: 添加或修改测试
- chore: 其他修改（构建过程或辅助工具的变动）

## 场景化验收红线

承重 slice 的验收标准是：**由外部自动化驱动真实桌面产品的场景化验收**。当前桌面阶段以真实 Tauri 窗口/WebView、系统 UI 驱动和实际桌面 bridge 为准（见正式界面验收规则）；必须站在产品之外，像用户一样操作当前真实入口。浏览器、组件及离线测试只承担独立的快速反馈或机制证明，不代签正式桌面义务。

产品代码不得为了验收而感知、识别或配合验收场景：

- 禁止在 `frontend/src`、`apps/*/lib` 等生产路径中读取验收专用 env、slice id、URL query、localStorage 或其它开关来改变产品行为。
- 禁止在生产 UI 中内置自动输入、自动点击、自动切换、自动采纳、自动上报 UI 状态等验收逻辑。
- 禁止为了验收添加产品不可见的 DOM hook、隐藏 metadata、`data-testid`、slice 专用 `data-*`、验收专用 Channel/API 事件。
- 禁止把验收 provider、fake provider、script provider 注册进生产 app/runtime。验收替身只能位于 test/support、脚本或外部 harness，并通过测试/脚本环境显式注入。
- 外部自动化应优先使用用户可见语义：role、label、placeholder、按钮文案、页面可见文本，以及网络帧、日志、截图、持久化结果等外部证据。

这不是字符串黑名单。真实产品语义可以出现 `verify`、`data-*`、状态字段或测试相关词，但必须能说明它服务真实用户、真实产品状态或可访问性/样式/组件语义，而不是服务验收脚本。判断标准是行为边界和意图，不是简单命名。

详细规则和模板见 [docs/engineering/scenario-acceptance.md](docs/engineering/scenario-acceptance.md)。

---

## 架构约束

### Umbrella 依赖方向（编译期强制，违反即编译失败）

```
novel_web → {novel_application, novel_common, novel_domain, novel_foundation, novel_telemetry}
novel_application → {novel_agent, novel_domain, novel_persistence, novel_common, novel_foundation, novel_telemetry}
novel_agent → {novel_common, novel_foundation, novel_telemetry}
novel_persistence → {novel_domain, novel_common, novel_foundation, novel_telemetry}
novel_domain → novel_foundation
novel_common → novel_foundation
novel_telemetry → novel_foundation

# novel_web 只消费 novel_common 纯契约与 domain/foundation 纯值类型（AgentEvent、
# AuthorActionInput/BehaviorState/VolumeScope、ID）；不引用 persistence/agent 内部。
# 测试支撑（仅 :test 环境，不进生产 release）
novel_agent / novel_application / novel_web ──(only: :test)──> novel_test → novel_common
```

- novel_foundation 不能依赖任何其他 umbrella app
- novel_common 只能依赖 novel_foundation；不得引用其他生产 app 或测试 helper（跨 app 纯契约/规则层）；不得包含文件 I/O、异步写出或运行状态（日志运行时在 novel_telemetry，ADR-0034）
- novel_telemetry 只能依赖 novel_foundation；不得引用任何业务 app（agent/application/domain/persistence/web）或 Ecto/Repo/Phoenix/GenServer；只承载可观测性运行时副作用
- novel_domain 不能依赖 novel_agent / novel_persistence / novel_web / novel_common
- novel_agent 不能依赖 novel_domain / novel_application；它消费 `novel_common` 的 Provider 纯契约族（含三类 wire 投影与能力事实派生），负责实际路由选择、传输执行与运行时监督（VS-00L §19，2026-11-07 裁决 4 C/A1）
- novel_persistence 不能依赖 novel_agent / novel_application / novel_web
- novel_web 不能依赖 novel_persistence / novel_agent 内部实现；可直接消费 novel_common 纯契约（`mix.exs` 显式声明）
- novel_test 只能依赖 novel_common（纯契约），仅 test 环境；生产 lib 不得引用 `NovelTest.*`
- 跨 app 测试引用 novel_agent test/support 行为替身（`Stub`/`SliceVerify`）只能命中 `scripts/arch_check.exs` 白名单，禁止扩散

### 各 app 职责边界

| App | 允许 | 禁止 |
|-----|------|------|
| novel_foundation | 纯函数工具、Result/Error 类型、ID 生成 | GenServer、Supervisor、Registry、Ecto、业务概念 |
| novel_domain | 纯 struct + 纯函数、领域规则、领域事件 | GenServer、Repo、Ecto、Phoenix、任何 I/O |
| novel_agent | Agent 运行时、Provider Gateway、监督树、Registry、实际路由选择与传输执行、adapter 运行 | 引用 NovelDomain / NovelApplication；复制 common 已固化的 provider 契约/投影/能力派生逻辑 |
| novel_application | 用例编排、上下文组装、Prompt 构建、领域注册 | 引用 NovelWeb |
| novel_persistence | Ecto Repo、DB Schema、Migration、Repository | 引用 NovelWeb / NovelApplication / NovelAgent |
| novel_web | HTTP Router、Controller、Channel、JSON 序列化 | 直接调用 Repo、直接写 Ecto.Query、直接引用 novel_persistence / NovelAgent 内部 |
| novel_common | 跨 app 纯契约/纯规则/纯函数：DTO、校验、canonical Request IR 契约族（`NovelCommon.RequestIR`，含三类 Provider wire 投影与能力事实派生）、身份事实、规则文本、作者可见文本形状 | GenServer/Supervisor/Registry/Ecto/Phoenix/HTTP/文件 I/O、运行状态、引用其他生产 app（日志运行时在 novel_telemetry） |
| novel_telemetry | 可观测性运行时：业务日志 JSONL 写出/脱敏、LLM 调用日志、Logger metadata 关联、日志文件日滚动（ADR-0034） | 引用任何业务 app、Ecto/Repo/Phoenix、GenServer/Supervisor/Registry、业务概念 |
| novel_test | 跨 app 测试 helper（请求材料读取、canonical IR 夹具），只依赖 novel_common，仅 test 环境 | 被生产 lib 引用、依赖生产运行时 app、注册运行时 provider |

---

## 编码规范

维度化编码规范见 [docs/coding-standards/index.md](docs/coding-standards/index.md)。新增或调整规范维度只需修改该目录下的文件，无需修改本文件。|

### 开始前必须做

1. 阅读目标 app 的 `mix.exs` 了解依赖关系
2. 阅读同目录已有模块，了解现有代码风格
3. 运行 `mix compile` 确认当前状态可编译

### 完成后必须做

**后端**：
1. `mix compile --warnings-as-errors` — 零警告
2. `mix test` — 全部通过
3. `mix xref graph --format cycles --label compile-connected --fail-above 0` — 无循环
4. `mix run scripts/arch_check.exs` — 架构边界正常
5. 为新模块写测试

**前端**：
6. `cd frontend && pnpm typecheck && pnpm lint && pnpm test` — 零错误
7. `bash scripts/frontend_audit.sh` — 依赖与技术栈合规
8. `bash scripts/check_design_trace.sh` — 组件可追溯到设计文档

**提交说明**：
9. 说明：修改了什么、为什么这样改、影响范围、验证方式

### AI 静态扫描闭环

每次 AI 完成功能实现后，必须执行统一扫描入口：

```bash
bash scripts/ai_static_scan.sh --top 10
```

AI 必须基于 `artifacts/static-scan/top10.md` 和 `artifacts/static-scan/report.json` 完成闭环：

1. 优先修复 P0/P1 问题，以及本次改动文件中的 P2 问题
2. 无法安全修复的问题必须说明原因、影响范围和后续处理建议
3. 修复后必须复跑 `bash scripts/ai_static_scan.sh --top 10`
4. 最终汇报必须包含：执行命令、已修复问题、剩余 Top 10、处置状态、验证结果
5. 按 [模块边界 §3.2](docs/coding-standards/03-module-boundaries.md) 审查本次实际涉及的职责边界与已纳入任务的存量债务，在原任务记录具体职责、变更理由、真实依赖/消费者、证据与处理决定。不维护独立规模扫描、基线或豁免体系；真实职责问题不能借工具退役自动结案。

扫描报告只维护 `artifacts/static-scan/report.json`（全量机器报告）与 `artifacts/static-scan/top10.md`（Top N 问题及处置）。长期处置来自 `reports/static-scan/dispositions.json`；不再维护空置 finding baseline 或第二份处置视图。

快速本地验证可使用：

```bash
bash scripts/ai_static_scan.sh --top 10 --quick
```

### 场景化验收不变量（机器强制）

[场景化验收红线](#场景化验收红线)的可机器验证版本见 [docs/engineering/scenario-invariants.md](docs/engineering/scenario-invariants.md)，落地为三条 0/1 不变量，**全部已落地、CI 强制**：

- **I3 种子贯通**：用户输入中的随机标识符必须出现在最终 user-facing artifact 内容字段（抓 hardcoded 创作内容）
- **I1 因果绑定**：artifact item 的 title/body/rationale 必须精确字节相等于 Provider 调用响应中同 item_id 的字段，或合法作者消息字节（Q3C 作者内容物化）；产品代码不得伪造、修补、补齐或合并这些字节
- **I2 输入差异**：N 个语义独立输入产出的 artifact item_id 集合两两不相交（抓按输入分支预制 hardcoded）

完成涉及主链 / 工具 / TurnResult / artifact 的任何改动后，必须执行：

```bash
MIX_ENV=test mix run scripts/scenario_invariants/run_i3_nonce.exs
MIX_ENV=test mix run scripts/scenario_invariants/run_i1_causal.exs
MIX_ENV=test mix run scripts/scenario_invariants/run_i2_variation.exs
```

任一 driver 退出码非 0 → 改动不可提交。**禁止使用 `--no-verify`、注释 disable directive、修改不变量规则脚本等方式绕过**。

唯一允许的豁免路径：在 `docs/engineering/scenario-invariants.md` 增加 Exceptions 节明确登记 + PR 审核通过。

违规修复方向由 driver 报告 `artifacts/scenario-invariants/{i1,i2,i3}.md` 给出，AI 必须按其中 "修复方向" 字段处理，不允许自行发明绕路。

CI 在 `.github/workflows/ci.yml` 已加三条 step（I3 / I1 / I2），PR 触发后强制运行。三条形成捕获网：单一伪造手段最多绕过其中一条，要全部绕过的复杂度已等价于实现一个真实 LLM。

---

## 前端约束

### 桌面优先（Desktop-First）

本项目是 **Tauri 2 桌面应用**，不是浏览器 Web 应用。阶段 2 才会切到 B/S。

- **开发命令**：使用 `pnpm tauri dev` 启动，不是 `pnpm dev`。Tauri dev 会启动 Vite + 原生窗口。
- **环境检测**：所有涉及 URL/端点的代码必须通过 `frontend/src/lib/env.ts` 的 `isTauri` 判断，不允许假设运行在浏览器。
- **Tauri API 必须使用**：文件系统访问、系统通知、窗口管理必须使用 `@tauri-apps/api`，不允许使用浏览器 API 替代。
- **禁止浏览器专用 API**：不允许直接使用 `window.location.*`、`document.title`、`navigator.*`（除非通过 `env.ts` 的平台抽象层）。
- **Tauri 配置必须与 spec 一致**：`tauri.conf.json` 的窗口大小（1280×800）、identifier（`com.ai-novel-studio.app`）、CSP、sidecar 配置必须与 `docs/design/tech-stack/05-desktop.md` 一致。
- **CI 必须验证 Tauri 构建**：`pnpm tauri build` 必须成功。
- **正式界面验收以当前产品形态为准（作者 2026-11-29 明确）**：当前桌面阶段以真实 Tauri 应用窗口/WebView、实际桌面 bridge（含 Rust/Outbox、文件、窗口与进程生命周期）及真实后端为主。启动了 Tauri 但实际操作独立 Chromium/Vite 页面，不是桌面原生验收；以实际 surface/driver/运行事实判断，不以命令名、manifest 标签或构建成功代替。浏览器/组件/离线验证仅承担确有独立价值的快速反馈或机制证明，不设重复的全量浏览器产品验收，不以浏览器 PASS 代签桌面义务。随 B87 逐项复用现原生入口和证据机制，清理已替代或无独立职责的浏览器驱动、过时原生流程及其登记/断言；不另建验收框架，不删有效业务判据或历史真实证据。原生执行受阻应如实标记，不静默降级。

参考：`docs/design/tech-stack/05-desktop.md`（Tauri 2 + Mix Release sidecar 完整方案）

### UI 设计驱动（Design-Driven）

UI 实现必须严格遵循 `docs/design/ui/` 中的设计文档和 Pencil 原型。

- **写 UI 代码前**：必须先查看对应的 Pencil 原型 screen frame（`docs/design/ui/novel-studio.pen`）和设计文档章节。
- **UI/UX 修改完成后向作者展示截图（作者 2026-12-03 明确）**：每个可 review 的 UI/UX 改动检查点均须在当次交付汇报中直接展示变更后的关键界面截图（必要时附改前/改后对照和关键交互状态），让作者无需另行索取或自行打开仓库查找。修改 Pencil 原型时使用 Pencil 实际渲染截图，修改产品界面或交互时使用当前源码构建的真实 Tauri 窗口截图；两者均改则分别展示并注明来源。交互变化须覆盖受影响的实际可见状态，而非仅截静态默认页。复用现有原生验收截图与 artifacts 路径，截图绑定当前改动/证据，不新建独立验收框架，不用浏览器模拟图或生成效果图冒充实际实现。截图或原生运行受阻时说明具体原因和未验证范围；截图用于作者 review，不替代真实交互及业务验收，不要求为每次细小中间编辑单独出图或额外等待作者确认。
- **组件必须可追溯**：每个组件文件头部必须有注释，标注对应的设计文档章节和原型 screen frame ID。格式：
  ```
  // Design: docs/design/ui/42-card-system.md §3
  // Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
  ```
- **卡片类型必须来自当前 UI contract**：`card_type` 必须使用 `docs/design/07-workbench-ui-contract.md` §4 与 `docs/design/contracts/VS-05-ui-roundtrip-contract-pack.md` §4 的当前集合，不允许前端自行发明新卡片类型。
- **文案必须集中管理**：所有用户可见文案必须放在 `frontend/src/lib/copy.ts`，不允许在组件中硬编码。参考 `docs/design/ui/47-ui-copy-guidelines.md`。
- **禁止内联样式**：不允许 `style={{...}}`，使用 Tailwind CSS 4 或 CSS Modules（优先 Tailwind）。
- **设计 token 必须对齐**：颜色、间距、字体必须与 `docs/design/ui/40-ui-overview.md` 中的设计 token 一致。

### 前端技术栈（强制）

以下技术栈由 `docs/design/tech-stack/04-frontend.md` 锁定，不允许自行替换：

| 类别 | 强制使用 | 禁止使用 |
|------|---------|----------|
| 样式 | Tailwind CSS 4 | styled-components, CSS-in-JS |
| UI 原语 | Radix UI (headless) | 裸写 div/button 实现 Dialog/Tabs/Tooltip |
| Server state | TanStack Query | 在 React state 中持有 server 数据拷贝 |
| UI state | Zustand | Redux, Jotai |
| 表单 | React Hook Form + Zod resolver | 裸写 form state |
| 图标 | Lucide | 其他图标库 |
| Schema | Zod 4 + codegen | 手写 TypeScript type |

- **依赖检查**：`scripts/frontend_audit.sh` 会检查 `package.json` 是否包含所有强制依赖，作为 pre-commit hook 和 CI 门禁。
- **禁止引入非 spec 库**：未经 ADR 流程，不允许安装 spec 之外的状态管理/样式/UI 库。

---

## 设计原则

- **判断依据与顺序（作者 2026-11-13 明确）**：愿景 → 元原则 → 设计 → 任务规划 → 代码实现；测试用于验证是否达到目标。现有实现、数据库状态和已有测试只证明现状，不自动成为正确性的标准；Frozen/Accepted 标记也不能代替与上层目标的一致性审查。
- **假设前提必须求证，方案必须符合项目实际（作者 2026-11-28 明确）**：需求分析、风险判断、设计、实现、重构、任务规划与验收中的承重假设，必须先核对其成立前提及在本项目中的适用性。以已确认的项目画像（产品形态、阶段、部署边界、使用对象与承诺）、愿景/业务目标、真实产品入口与消费者、实际运行链路/数据状态为依据，说明场景如何触发、影响什么、为何值得当前处理，并给出可定位的证据。严格区分已核实事实、明确需求/不变量、合理但待验证的推断和未来假设；不得凭空引入使用场景、风险、约束或演进需求，也不得把测试可构造的输入、接口理论可调用、技术上可能发生等同于实际产品可达场景或必须实现的需求。未核实不等于不存在：未知的关键前提先调查或向作者确认；对当前已成立的不变量及有明确可达因果链的风险（尤其真实作者数据、安全与不可逆效果），即使尚未发生事故也应按影响采取相称措施。前提不成立或当前无必要的方案不得进入实现/验收；若现有机制已满足真实目标，保留或收口，优先消除多余业务步骤及其衍生复杂性，而不是为假设叠加机制。涉及已确认设计/任务范围的调整，先核对上层目标、按责任层更新设计/规划并取得必要确认，不得借此缩小真实义务。证据和判断粒度与风险相称，不新增形式化流程或为假设专建基础设施。
- **先定义目标判据，再审实现**：从作者可观察效果与系统不变量写出独立的预期、反例和证据要求，再核对设计/计划/代码。复用前的查重只证明“已经存在”，还必须证明“符合目标、职责合理且确有当前消费者”。发现偏差先修订责任层的设计/规划，再实现与验证；不得为保留现状或使测试通过而改小目标。
- **测试不能自证**：期望值不得仅从被测实现或其派生结果反推。回归测试只保护符合目标的既有行为；不符合目标的实现与专属测试应一起重构/退役。单测数量、覆盖率、变异分数和扫描绿灯都是证据，不能替代目标达成判断。
- **主线闭环与验收资产同步演进（作者 2026-11-29 明确）**：当前主线的设计目标及真实关联缺陷、依赖、消费者和验收问题一并解决，原任务归属只用于定位责任，不作为推迟主线必要工作的理由；无实际依赖的独立功能不扩大。测试/fixture/driver/manifest 必须与当前契约、真实生产入口和消费者同步；对已替代、失效、重复且不承担独立不变量的资产及时删除并清理注册/索引/引用，保留有效业务判据与真实历史证据，按现有合适入口迁移仍有效的义务。不为旧测试、旧驱动或历史兼容维持已退役产品结构，不以删除未通过测试或登记替代为真实义务销账。
- **问题发现、登记与闭环（作者 2026-12-02 确认）**：按 [tasks/README.md 问题登记与闭环](tasks/README.md#问题登记与闭环) 执行；发现时核证/查重/明确唯一责任落点，主线必要问题当前闭环，独立问题明确承接，阶段收尾及任务关闭前核对未解决项。不留仅在会话中的待办，不另建平行问题台账。
- **界面与系统结构同步演进（作者 2026-11-29 补充）**：界面不是后端完成后的独立装饰层，而是当前产品契约的真实消费者。主线重构须同步核定现行 UI 设计、真实入口、状态/动作/消息/反馈及恢复投影、文案与页面验收；依愿景和当前有效契约独立判断，既不盲从旧 UI，也不把最新代码自动当成正确设计。已失效的交互流程、旧状态映射、重复控件、无真实生产者或消费者的卡片/分支、历史兼容代码及专属测试/driver/manifest 应同步重构或删除，清理实际引用；仍有业务价值的作者操作和证据必须由现行机制承接。以作者可观察的真实行为验证纵向链路，不靠截图、旧按钮存在性或固定文案代替结果，不为本轮扩大无关视觉改版或另建平行状态模型。

- **YAGNI**：只加当前需要的代码，不提前设计未来可能需要的抽象
- **KISS**：优先简单直接的方案，不引入不必要的间接层
- **测试优先保护核心**：业务规则必须有测试，IO/边界层可适度放宽
- **最小改动**：只改任务要求的范围，不做无关重构
- **求证式创作**：遵循“最小供给 + 模型按需求证 + 证据闭环”；新增作品知识不得默认靠固定 prompt packet 补漏，须优先评估通用探索与证据绑定能力（[00 §2.4](docs/design/00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板)）

---

## 承重竖切面（试行）

项目初期的目标是建立可持续发展的承重结构。功能开发默认按**承重竖切面**组织，而不是按 DB / API / UI / Agent 等横向层单独交付。

承重竖切面规则见 [docs/engineering/vertical-slice.md](docs/engineering/vertical-slice.md)。执行层任务放在 [tasks/slices/](tasks/slices/)。

### 开始编码前必须回答

任何开发任务开始编码前，AI 必须先说明：

1. **Contract**：本 slice 固化或消费哪个契约、schema、ADR、状态字段？
2. **Invariant**：本 slice 保护哪个系统不变量？
3. **Boundary**：本 slice 切穿哪些真实 app 边界？哪些 app 明确不应修改？
4. **Consumer**：第一个真实消费者是谁？Channel、Frontend、Application test、Projection builder 或其他？
5. **Proof**：用什么测试或命令证明链路和不变量成立？涉及作品知识进入模型时，如何区分 Base 与模型请求观察、证明观察进入后续真实请求及使用引用未越界？声称自主求证时，真实模型行为证据是什么（stub 只能证明接线）？
6. **Acceptance Driver**：由哪个外部自动化脚本驱动真实页面完成场景化验收？产品代码是否新增任何验收感知逻辑（默认必须为 no；若不是 no，必须说明它为何是真实产品能力而非验收钩子）？
7. **Exploration**：本 slice 物化的要素/数据，AI 经探索面（判断循环内部翼工具目录）如何同批可达（`docs/design/08-novel-element-model.md` §8 探索面同步律）？最小 Base、信息缺口发现、观察回流与 used_context_refs 绑定如何成立？能否用未配置专用 packet 的要素复用？非要素物化或不涉及模型作品知识获取的 slice 可答"不适用"并说明理由。

如果这 7 项答不上来，先补 slice 设计，不要编码。

### Slice 完成标准：外部自动化驱动真实页面

每完成一个 slice，都必须能由外部自动化驱动真实页面完成场景化验收，这是承重竖切面的核心价值。后端测试、组件测试、API helper 测试只能作为局部证据，不能单独证明 slice 完成。

- 默认页面入口是当前真实产品入口（例如 `App.tsx -> WorkspaceChat` / Tauri 工作台），不是旁路 demo 组件、Storybook、孤立组件或脚本专用页面。
- Proof 必须说明外部脚本如何触发这条链路：点击、输入、切换、确认、采纳或查看状态。
- 场景化验收必须像用户一样操作 UI，并穿过真实主链：Frontend 用户操作 → socket/API 请求 → web/channel/controller → application 编排 → domain/agent/persistence → TurnResult/task_state/projection/trace → 前端可见反馈。
- 不算完成验收：直接调用后端模块、直接 push Channel payload、只测 socket helper、只测组件 render、只用 mock 文档描述、让产品代码内置自动化或上报验收状态。
- 正式自动化复用现有 Tauri 原生验收入口；人工 walkthrough 可以作为临时证据，长期沉淀为 `scripts/quality_accept.sh <slice-id> --surface tauri` 对应的可重复场景，或现有 `scripts/tauri_slice_verify.sh <slice-id>` 原生驱动，并输出截图/日志/网络帧到 `artifacts/slice-verify/` 下的独立批次目录。接手时运行 `bash scripts/tauri_slice_verify.sh --list` 核对现役原生场景，不恢复已退役的浏览器入口。
- 如果当前 slice 因基础设施限制暂时无法由外部自动化驱动真实页面验收，必须标记为“未闭环”，说明缺哪个入口、事件、状态投影或 UI 自动化，而不能写 done。
- 每个 slice 的最终汇报必须区分：外部自动化驱动真实页面的验收、后端/Channel/组件局部验证、尚未闭环的缺口。

### 最小实现步不能缩小 slice 范围

允许把一个承重 slice 拆成多个最小实现步，但最小实现步只能作为执行 checkpoint，不能替代 AU/SU/GAP 文档中的完整验收范围。

- 最小实现步必须引用既有规划、acceptance 文档、GAP 编号或 slice 任务清单，不能由 AI 现场发明范围。
- 必须说明该 checkpoint 属于哪个完整闭环，以及距离完整闭环还缺哪些计划内后果。
- 未覆盖 persistence、trace、projection、UI 验证等规划内后果时，不能写“本次不做/范围外”；只能写“下一 checkpoint”或“未闭环缺口”。
- 只接 handler/helper/service、只跑局部测试、只证明 happy path 的 checkpoint 不能标 slice done。
- 最小实现步的目的只是降低一次改动风险，不是降低验收标准。

### 本项目默认承重主链

```text
Turn 输入
→ intent / policy / capability 判定
→ turn phase/status 状态推进
→ application 编排
→ agent / domain / persistence 边界调用
→ TurnResult / TurnResultViewModel 输出
→ ui_card / action / adoption / projection 消费
→ memory / audit / replay 留痕
```

slice 可以只覆盖其中一段连续链路，但必须形成可执行闭环，并且至少有一个真实消费者。

### 禁止任务形态

- 只建表、schema、migration
- 只写 controller/channel
- 只搭 UI 壳
- 只加 provider/repository/service 抽象
- 只创建未来会用的模块
- 只实现 happy path 但没有状态、契约、不变量测试

每个新增模块、函数、字段、组件都必须能回答：

- 属于哪个 slice？
- 服务哪个 contract？
- 保护哪个 invariant？
- 被哪个 consumer 调用？

---

## 项目知识结构（SSOT）与禁止自建

本项目的文档、任务、证据已有唯一体系。**任何 AI 或外部工具进入本项目，必须把产物落到下表既有位置，禁止自建平行体系。** 这是入场即生效的硬约束，违反即视为引入孤岛。

### 唯一落点表

| 你要落的东西 | 唯一位置 | 入口/规则 |
|---|---|---|
| 设计、运行时、状态、UI 设计 | `docs/design/` | `docs/design/README.md`（当前唯一设计真源，禁止新建版本化目录） |
| ADR（冻结决策） | `docs/design/adr/` | 当前唯一 ADR 目录 |
| Contract pack / spec | `docs/design/contracts/` | 契约冻结前文档 |
| JSON Schema / enum SSOT | `docs/design/schemas/` | codegen 源 |
| 验收设计 | `docs/design/acceptance/` | 场景化验收 |
| 技术栈 | `docs/design/tech-stack/` | — |
| 工程实践规则 | `docs/engineering/` | vertical-slice、scenario-invariants 等 |
| 项目画像、生命周期与责任约束 | `docs/engineering/project-operating-profile.yaml` | 工程决策前必须读取；遵循 AIEF Project Operating Context v1 |
| 讨论备忘 / 运行经验（不授权实现） | `docs/design/notes/` | 唯一 notes 落点 |
| 任务、计划、进度、决策日志、恢复指引 | `tasks/` | `tasks/README.md`；开工前必读 `tasks/NEXT.md` |
| 承重竖切面任务 | `tasks/slices/` | slice 开工检查与验证 |
| 质量**运行体系**（gates / invariants / acceptance manifest / scenarios） | `quality/` | `quality/README.md`；被 `scripts/quality_*.sh`、`scenario_invariants` 消费 |
| 长期处置台账（如 static-scan baseline / disposition） | `reports/` | `reports/static-scan/`；被静态扫描闭环引用 |
| 技术选型**可复跑验证代码**（独立 mix spike） | `spikes/` | 被 `docs/design/tech-stack/verification/` 引用；不参与产品 umbrella build |
| 产品体验**人工走查报告**（real LLM + GUI 自动化截图 + 观感） | `walkthroughs/<date>/` | `walkthroughs/README.md`；走查发现须按 `docs/project-ledger.md` §规则登记 |
| 运行/验收/扫描/狗粮**证据产物** | `artifacts/`（已 gitignore） | 只放机器产出的证据，不放设计或任务文档 |
| 作者本人想法 / 手记 | `notes/`（顶层） | 作者私人笔记，非 AI 工作产物，AI 不在此落任何东西 |

> 角色辨析（看名字易混，实为不同层）：`docs/design/quality/` = 质量门禁**设计**；`quality/` = 质量**运行体系**；`artifacts/` = 单次运行**证据**；`reports/` = 跨次**处置台账**。四者不是重复，不要互相合并或复制。

**任务状态与排期分权**：原任务文档是执行状态/checkpoint/阻塞的唯一真源；`tasks/NEXT.md` 只保留当前任务、后续候选和阻塞引用。checkpoint 不要求向旅程/台账重复写状态；旅程仅随体验覆盖改变更新，事实台账仅记历史交付与证据。具体规则和迁移入口见 `tasks/README.md`。

### 禁止事项

- **禁止新建平行的 plans / specs / notes / tasks / docs 目录或工具专属知识树。** 已知反例：`.sisyphus/`、`docs/superpowers/`、顶层 `notes/`、顶层 `quality/`、`artifacts/task-done/` 属历史孤岛，待收编，不得新增同类。
- 带入外部 AI 工具（其自带 plan/spec/memory 约定）时，必须把其产物重定向到上表既有位置，不得让工具在仓库根或 docs 下另起目录。
- 设计引用一律用 `docs/design/...`；不得引用已删除的 `docs/design-v2/` `docs/design-v3/` 旧路径。
- 临时/运行产物（`*.sqlite3`、`/tmp`、`/log`、`/cover`、`/artifacts/**`）已由 `.gitignore` 覆盖，不要提交，也不要在别处复制一份。

新增任何文档前，先在上表找到它该去的唯一位置；找不到对应类别，说明它可能不该存在，先问，不要自创目录。

### 目录可达性规则（防孤岛的机器可检查标准）

孤岛 = **从 `AGENTS.md` 出发、沿引用链 AI 索引不到的文件**。一个文件再有价值，若 AI 进项目后走不到它，就等于不存在，于是 AI 重新造一份——这是"每个 AI 自搞一套"的根因。

强制标准：

1. **每个被承认的目录必须有自己的 `README.md`（或 `index.md`）作为索引节点**，即使父级已提及该目录。无索引节点的目录视为不可达。
2. 索引节点必须**逐个列出本目录的文件/子目录并说明角色**，不能是空壳——要让进入该目录的 AI 知道读什么、主次如何。
3. 可达链：`AGENTS.md` → 上表目录 → 该目录 `README` → README 列出的文件。**任一跳断（目录无 README，或 README 漏列某文件），下游即孤岛。**
4. 新增文件时，必须同步把它登记进所在目录的 `README`；新增目录时，必须同时建该目录的 `README` 并从父级链入。

例外：`*/deps/`、`node_modules/`、构建产物等第三方/生成目录不适用本规则。

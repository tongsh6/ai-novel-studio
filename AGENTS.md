# AI 编码行为约束

本项目是 Elixir/Phoenix Umbrella + TypeScript/React 前端项目。以下规则适用于所有在此项目中工作的 AI 编码助手。

## 最高优先级工程约束：Git 工作树（作者 2026-12-02 明确）

**默认且优先在当前主工作树完成研发、测试与验收。未经项目维护者（作者）事前明确同意，禁止新建任何附加 Git 工作树；经授权创建的工作树，用完必须及时清理。** 本规则是项目级硬约束，不是可随任务调整的工程偏好。普通任务授权（包括“继续推进”“开工”“完成整个批次”）不包含创建工作树的权限。

- **事前授权**：确有必要时，先说明当前主工作树不能满足的实际原因、拟创建的工作树数量、基线与用途、预期使用范围和清理条件，获得作者明确同意后才可创建。未授权或授权范围不清晰时，继续使用主工作树；确实无法推进则如实说明阻塞，不擅自创建。不得借助子 Agent、工具（含 WebCodex 的 worktree 模式）、脚本或自动化间接创建以绕过授权；detached HEAD、临时验证目录中的 Git 工作树同样适用。
- **使用结束即收口**：工作树完成其授权用途、任务取消或不再需要时，立即核查运行依赖、未提交修改及未合入提交。将仍有实际价值且符合当前设计的改动验证后整合至当前主线；已合入的重复内容和已替代的实现直接退役。把有效改动纳入 Git，必要结论写入原任务；不另存源码副本/patch/manifest。然后通过 Git 正常移除工作树并核对剩余清单。禁止以长期归档、等待下一批任务或后续统一清理替代本次收口，也不得盲目合并、强制删除未核实内容、丢弃有效工作或真实作者数据。
- **任务结束检查**：每次涉及工作树的任务或交接结束前执行 `git worktree list`，确认本任务创建且已无用途的工作树均已移除。若因有效未整合改动、运行任务或必要证据依赖确实无法安全清理，明确报告具体路径、阻塞原因与清理条件；该工作树的清理义务仍未完成，不得静默遗留或宣称已清理。

本规则适用于所有 AI 编码助手、协作者、子 Agent 和工具，优先于下文任务流程、并行策略、验收安排及工具默认行为。唯一例外是作者针对具体创建行为作出的明确授权；授权创建不免除清理义务。

## 最高优先级工程约束：数据库与数据最小化（作者 2026-12-05 明确）

**非必要不创建数据；任何 AI 研发、测试、验收、诊断或工程自动化需要创建数据库时，必须先取得项目维护者（作者）的明确同意。** 与 Git 工作树约束同级，优先于任务、工具默认行为、验收和提交门禁。普通“开工”“继续”“做完批次”、以往模型调用授权、测试通过要求均不构成建库授权。

- **单一常驻开发库（作者最新裁决 2026-12-05，2026-12-31 随项目更名原位改名为 `priv/mozhou_dev.db`）**：正常研发只保留一个现有常用开发库（当前配置 `priv/mozhou_dev.db`）。历史测试、验收、诊断数据库及其工作副本不常驻、不因报告引用或未来可能复跑而保留；任务结束必须回收。确需跨次保留的特殊测试库须另获作者明确同意，不能由 AI 自定例外。作者真实作品库、不可替代的作者数据、借用库及非项目工具缓存不属于研发测试库，不擅自删除或合并。旧验收依赖已回收的库时登记为需重锚/重新授权，不自动建库、不伪造验收。
- **先查重、再申请**：先核已有数据库/只读资料、当前 schema、归属、复用可行性和事务隔离能力；优先纯验证、现有合适的只读材料或授权库内可回滚事务。确需新库，说明不能复用的具体原因、用途、数量上限、准确路径或受限目录、数据来源、隔离方式、保留理由与退出清理条件；经作者事前明确同意后在授权范围内创建。未经授权的间接、自动、隐式建库同样禁止，包括 SQLite 自动打开缺失文件、临时/内存库、测试/CI/子 Agent/原生验收、复制、快照、恢复到新库、重建已存在的库等；未授权或新增次数超范围时停止该动作并说明阻塞。不能通过复制作者库、自动重试或设环境变量自授权限。
- **创建即承担完整生命周期，默认释放**：授权创建不等于授权保留。合成测试/验收数据库及其工作副本是消耗性资源，每个新增库必须有明确 owner/用途；完成、失败、取消或用途终止后，先停止该 owner 的写入并关闭连接，再立即回收主库及同源 WAL/SHM/journal。例外保留须有明确的当前消费者、不可替代的证据用途及释放条件；历史报告曾引用、旧批次 PASS/FAIL、归档目录存在均不构成无限保留理由。禁止将整库复制、移动到历史目录或压缩归档作为清理完成；报告、原始传输/日志、截图等有效证据与消耗性数据库分开管理。无需独立数据库的诊断不执行可能建库的命令；需建库才能验证的门禁如实标 blocked，不能降级或伪造通过。
- **历史清理与作者数据红线**：以实际资源归属/批次统一清理可确认的废弃合成测试库，不要求逐库证明无价值；举证责任在继续保留方，不在清理方。只检查足以划定所有权、排除在用与现役不可替代依赖的事实。保护真实作者数据、借用库、必要原始证据，以及可能包含真实数据的未知归属库；不按全仓扩展名盲删、不因单纯历史文档/报告提及就保留。清理不创建备份库；确需新备份仍须作者批准。记录批次范围、例外及实际删除数量，复查存量；不把重复审计变成资源永不释放的理由。
- **研发阶段过时会话清理（作者 2026-12-10 明确）**：不符合最新有效产品逻辑的历史会话不形成兼容承诺。按作者授权可移除已核定的过时会话及其独占运行/诊断记录，而不是保留历史解析、转换和专属测试。先核归属、在用状态、跨会话及作品/候选来源依赖；保护作品、正式资产、不可替代的作者原文与必要证据。按完整会话边界清理，不截断现役消息链，不随意删除作品，不新增备份库或自动破坏性迁移。原历史实测证据保留，不冒称已删除会话仍可复跑。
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
- **研发阶段代码必要性收敛（作者 2026-12-06 明确）**：从外到里、从大到小、从消费者到提供者，优先退役整套无现役价值的机制。明确冗余直接删除；未能说明当前必要性的代码资产默认退役，举证责任在保留方，不要求逐项证明绝对无用。保留已确认产品能力及其真实风险/安全/数据完整性义务，保护作者数据与有效历史证据；不以删掉测试、缺证或不可逆数据破坏冒充能力完成。需要恢复时按当前设计最小实现，不复活历史兼容体系。**作者 2026-12-10 澄清：减少行数只是可能的附带效果，不是治理核心目标或成果判据；以真实产品价值、职责唯一性、有效业务保障和长期维护成本为裁决依据，必要时允许增加代码或测试。**

## 每轮任务资源收尾（2026-12-11 作者要求）

**AI 本轮自行启动的研发、测试、验收服务和执行作业，默认必须在本轮回复结束前停止并完成实际资源回收。** 业务验收成功、任务暂停、失败、取消或作业状态已停止，均不能替代资源收尾；不得把关闭、重复资源盘点或无关重启留给下一轮。

- 启动前确认实际 owner、作用域、已有资源及释放入口；本轮启动的进程、子进程组、监听端口、临时启动配置及连接由本轮负责。不影响作者自用或借用的服务（例如 Splash）、常驻开发库及其正常数据，不以名称或陈旧 PID 盲目停止资源。
- 交付前停止本轮派发，等待本轮必要写入与证据采集结束，按现有正常停止入口关闭本轮启动的应用/作业，核对实际子进程、监听端口、连接和临时配置已收口。仅工具返回 stopped/terminal 不构成退出证明；已确认归属的遗留资源继续由本轮回收。不能安全完成时在本轮明确具体阻塞和剩余资源，不签收已释放。
- 只有作者明确要求跨轮保持运行，或明确授权跨轮持续执行的任务，才允许保留本轮拥有的运行资源；记录真实 owner、作业/进程身份、用途、继续入口及释放条件于现有任务 checkpoint。下一轮只核查必要变化并继续有效状态，不重做已验证工作，不重复启动。未经授权不以长时间作业、后台 shell 或未来可能验收为由留置服务。
- **所有临时文件、构建产物与验收资源同样适用复用/回收（2026-12-24 作者明确）**：先核现有同源码/配置/用途的有效构建、依赖、测试数据与运行 owner，能复用不重复创建；有端口或资源占用且归属未证实则停止，不擅自终止、换端口另起或复用错误实例。确需隔离才创建最小专属 scratch，记明确 owner 与退出条件；成功、失败、取消后都须回收本次专属副本、构建包、依赖副本、配置、临时导出/日志等可重建物。不得把完整 checkout、整个项目或既有 artifacts 递归复制进 artifacts。普通验收在原任务记必要结论与 Git 基线；真实必要机器证据按任务归属进入 artifacts，不默认保留 patch/manifest、整个应用包或缓存。无需保留的可重建物不得因历史路径引用而永久归档；真实作者数据与未知归属仍须安全核定。
- **应用运行日志与任务证据分离（作者 2026-12-24 20:29 明确）**：应用启动运行留下的正常日志按运行环境及应用日志策略管理，与研发任务生命周期无关；`artifacts/` 才是任务证据。现阶段不设计日志治理或自动清理，研发尾声再核定。历史运行日志可按作者明确裁决集中删除，不默认归档，不把历史日志当作当前状态证据。
- **作者 2026-12-24 已明确整目录移除历史 artifacts**：历史证据路径只是当时记录，不再代表可访问原件；不得自动重建 artifacts 来补齐旧引用，不得再默认长期积累历史验收。普通工程验证将必要结论和 Git 基线写回原任务。作者随后明确保留 artifacts 机制，以任务生命周期为界：需要证据时用 `python3 scripts/resources.py open <原任务文档>`，同任务跨轮复用；任务关闭时在原任务记明必要原件及后续用途，调用 `finish <原任务文档> [--keep 相对文件 ...]`，其余归属资源立即回收。运行环境与证据分离，不以整个环境代替证据。
- 沿用 [quality-gates §2.5.5](docs/engineering/quality-gates.md#255-退出证据与异常) 的现有资源契约与 owner，不另建资源登记系统。真实运行入口的退出缺陷沿原工程责任处理，人工回收不等于机制已修复。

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
# AuthorActionInput、ID）；不引用 persistence/agent 内部。
# 测试支撑（仅 :test 环境，不进生产 release）
novel_agent/test/support → novel_common；application/web 仅测试环境借用已登记的 provider Stub
```

- novel_foundation 不能依赖任何其他 umbrella app
- novel_common 只能依赖 novel_foundation；不得引用其他生产 app 或测试 helper（跨 app 纯契约/规则层）；不得包含文件 I/O、异步写出或运行状态（日志运行时在 novel_telemetry，ADR-0034）
- novel_telemetry 只能依赖 novel_foundation；不得引用任何业务 app（agent/application/domain/persistence/web）或 Ecto/Repo/Phoenix/GenServer；只承载可观测性运行时副作用
- novel_domain 不能依赖 novel_agent / novel_persistence / novel_web / novel_common
- novel_agent 不能依赖 novel_domain / novel_application；它消费 `novel_common` 的 Provider 纯契约族（含三类 wire 投影与能力事实派生），负责实际路由选择、传输执行与运行时监督（VS-00L §19，2026-11-07 裁决 4 C/A1）
- novel_persistence 不能依赖 novel_agent / novel_application / novel_web
- novel_web 不能依赖 novel_persistence / novel_agent 内部实现；可直接消费 novel_common 纯契约（`mix.exs` 显式声明）
- 测试支撑跟随实际消费者，单一 App 使用的夹具归该 App 的 test/support；生产 lib 不得引用测试支撑。
- 跨 app 测试仅可借用 scripts/arch_check.exs 白名单中的实际 Provider Stub，禁止扩散。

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
2. `mix format --check-formatted` — 格式一致
3. `mix xref graph --format cycles --label compile-connected --fail-above 0` — 无循环
4. `mix run --no-start scripts/arch_check.exs` — 架构边界正常
5. `mix test`（根目录默认借用已存在的 dev，Sandbox 回滚。仅真实独立提交等需临时库时逐次授权，通过 `NOVEL_DB_PATH` 传入，用完即回收）— 全部通过
6. 对新增或改变的真实业务判据及独立风险，优先更新现有直接产品测试；不按模块、函数或修复次数强制新增测试。

**前端**：
7. `cd frontend && pnpm format:check && pnpm typecheck && pnpm lint && pnpm test -- --run`（或 `cd frontend && pnpm check`）— 零错误

**提交说明**：
8. 说明：修改了什么、为什么这样改、影响范围、验证方式

### 职责边界与核心业务不变量

- 按 [模块边界 §3.2](docs/coding-standards/03-module-boundaries.md) 审查本次实际涉及的职责边界与存量债务，不在外层维护独立的静态扫描聚合器、规模基线或递归自测体系。
- 核心创作与因果不变量（作者输入真实贯通、产物字段来自真实 Provider 或合法作者原文、独立输入不共享伪造产物）由直接产品测试与源码审查保证，不再维护独立的 `scripts/scenario_invariants/` 驱动脚本。

---

## 前端约束

### 桌面优先（Desktop-First）

本项目是 **Tauri 2 桌面应用**，不是浏览器 Web 应用。阶段 2 才会切到 B/S。

- **开发命令**：从根目录使用 `bash scripts/dev.sh` 启动统一开发入口（Phoenix + Tauri dev + Vite），不直接用 `pnpm dev` 或另建后端/构建目录。
- **环境检测**：所有涉及 URL/端点的代码必须通过 `frontend/src/lib/env.ts` 的 `isTauri` 判断，不允许假设运行在浏览器。
- **Tauri API 必须使用**：文件系统访问、系统通知、窗口管理必须使用 `@tauri-apps/api`，不允许使用浏览器 API 替代。
- **禁止浏览器专用 API**：不允许直接使用 `window.location.*`、`document.title`、`navigator.*`（除非通过 `env.ts` 的平台抽象层）。
- **Tauri 配置必须与 spec 一致**：`tauri.conf.json` 的窗口大小（1280×800）、identifier（`com.mozhou.app`）、CSP、sidecar 配置必须与 `docs/design/tech-stack/05-desktop.md` 一致。
- **正常构建产物与缓存允许保留（作者 2026-12-24 明确）**：按现役构建真实用途和重复运行的净增长判定，不给 target 设武断大小上限，不为减少空间而牺牲开发或将每轮清理 target 变为常规动作。Rust 常规 profile 保留应用行表调试、关闭依赖完整调试信息及历史增量对象缓存，继续复用 Cargo 未变化依赖。仅明确异常历史污染且作者批准时一次性原路径清理重建。
- **本地构建目录准入**：根 `_build` 仅 dev/test/prod，Rust 目标仅现有 `frontend/src-tauri/target`；未授权不得另建根 target、废弃 spike、旧 sidecar 复制或本地 release cache。现有 `scripts/resources.py check` 在开发启动和提交前检查；不得把异常目录自动改名归档。
- **正式打包仅 CI 正式版本 Tag**：普通本地研发、测试、真实桌面验收走 `scripts/dev.sh`；不在本地运行正式打包。仅安装/打包专项下载 CI 正式 Tag 产物，核验发布校验和，任务结束回收；当前 Tauri beforeBuildCommand 调用现有 sidecar 构建准入，无手动 CI 打包。
- **正式界面验收以当前产品形态为准（作者 2026-11-29 明确）**：当前桌面阶段以真实 Tauri 应用窗口/WebView、实际桌面 bridge（含 Rust/Outbox、文件、窗口与进程生命周期）及真实后端为主。启动了 Tauri 但实际操作独立 Chromium/Vite 页面，不是桌面原生验收；以实际 surface/driver/运行事实判断，不以命令名、manifest 标签或构建成功代替。浏览器/组件/离线验证仅承担确有独立价值的快速反馈或机制证明，不设重复的全量浏览器产品验收，不以浏览器 PASS 代签桌面义务。随 B87 逐项复用现原生入口和证据机制，清理已替代或无独立职责的浏览器驱动、过时原生流程及其登记/断言；不另建验收框架，不删有效业务判据或历史真实证据。原生执行受阻应如实标记，不静默降级。

参考：`docs/design/tech-stack/05-desktop.md`（Tauri 2 + Mix Release sidecar 完整方案）

### UI 设计驱动（Design-Driven）

UI 实现遵循 `docs/design/ui/`（`40`–`48`）设计体系；视觉令牌与基础原语以 [`docs/design/ui/48-design-system-and-tokens.md`](docs/design/ui/48-design-system-and-tokens.md) 为唯一真源（2026-12-08 作者确认）。

- **设计真源与原型策略（2026-12-08 明确）**：写 UI 代码前必须先查阅对应的 `docs/design/ui/` 文档章节与 `48-design-system-and-tokens.md` Token/原语规范；`docs/design/ui/novel-studio.pen` 仅在核心画面发生信息架构或关键布局变更时按需查看与同步更新，基础原语和常规样式收敛以设计文档与真实 Tauri 窗口渲染为准。
- **UI/UX 修改完成后向作者展示截图（作者 2026-12-03 明确）**：每个可 review 的 UI/UX 改动检查点均须在当次交付汇报中直接展示变更后的关键界面截图（必要时附改前/改后对照和关键交互状态），让作者无需另行索取或自行打开仓库查找。修改 Pencil 原型时使用 Pencil 实际渲染截图，修改产品界面或交互时使用当前源码构建的真实 Tauri 窗口截图；两者均改则分别展示并注明来源。交互变化须覆盖受影响的实际可见状态，而非仅截静态默认页。复用现有原生验收截图与 artifacts 路径，截图绑定当前改动/证据，不新建独立验收框架，不用浏览器模拟图或生成效果图冒充实际实现。截图或原生运行受阻时说明具体原因和未验证范围；截图用于作者 review，不替代真实交互及业务验收，不要求为每次细小中间编辑单独出图或额外等待作者确认。
- **组件必须可追溯**：每个组件文件头部必须有注释，标注对应的设计文档章节（业务画面存在对应原型帧时一并标注，基础 UI 原语指向 `48-design-system-and-tokens.md`）。格式：
  ```ts
  // Design: docs/design/ui/41-workbench-layout.md §3, 48-design-system-and-tokens.md §5
  // Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
  ```
- **交付记录、问答和动作必须来自当前 UI contract**：无独立候选卡/候选库存（即使只读也不保留该交互）。原对话交付和共享阅读仅展示真实原件、版本、出处及结果；创作写入资格只来自当前 `author_question` 的权威选项效果或明确原话的授权与真实回执。正式作品直接维护保持其独立合法入口。不得新增或恢复交付级 `available_actions`、独立采纳业务路径或候选库存查询。见 [07 §2.5](docs/design/07-workbench-ui-contract.md#统一创作决策问答)、[VS-04 定稿](docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)、UA-01。
- **文案必须集中管理**：所有用户可见文案必须放在 `frontend/src/lib/copy.ts`，不允许在组件 JSX 中散落硬编码中文或暴露内部英文枚举。参考 `docs/design/ui/47-ui-copy-guidelines.md`。
- **样式与原语纪律**：使用 **Design Tokens（`styles/tokens.css` CSS 变量）+ 组件自有 CSS Modules**；禁止内联 `style={{...}}`、禁止在组件 CSS 硬编码裸色值、**禁止跨组件寄生导入其他业务组件的 `.module.css`**；通用交互原语统一复用 `frontend/src/components/ui/`。

### 前端技术栈（强制）

以下技术栈由 [`docs/design/tech-stack/04-frontend.md`](docs/design/tech-stack/04-frontend.md) 与 [`docs/coding-standards/07-frontend.md`](docs/coding-standards/07-frontend.md) 锁定，不允许自行替换：

| 类别 | 强制使用 | 禁止使用 |
|------|---------|----------|
| 样式 | Design Tokens (CSS 变量) + CSS Modules | Tailwind 混用、styled-components、CSS-in-JS、跨组件 CSS 寄生 |
| UI 原语 | `components/ui/`（基于 Radix UI headless 封装） | 业务组件裸拼 Dialog/Tabs Portal 或裸写 div 假弹窗 |
| Server state | TanStack Query（遵循 07 §2.6 方案 C） | 在 React state 或全局 store 中持有服务端业务数据副本 |
| UI state | Zustand（跨空间最小导航/连接）+ 局部 state | Redux, Jotai |
| 图标 | Lucide (`lucide-react`) | 其他图标库 |
| Schema & 类型 | Zod 4（`frontend/src/lib/schemas.ts`）+ strict TS | `any`、在业务组件重复手写未校验 wire 断言 |

- **禁止引入非 spec 库**：未经 ADR 流程，不允许安装 spec 之外的状态管理/样式/UI 库。

---

## 设计原则

- **设计先行，一问一答（作者 2026-12-14 明确）**：本项目的设计讨论一次只提出一个需要作者决定的问题，说明场景、建议和影响，等作者回答后再推进下一题。区分已定结论和未决问题，单题回答只确认该项。相关设计经作者确认定稿后，才进入实现阶段，包括编写实现代码、改动测试和按新设计验收。设计期间可只读核对现状、整理已有证据并记录设计决策。

- **判断依据与顺序（作者 2026-11-13 明确）**：愿景 → 元原则 → 设计 → 任务规划 → 代码实现；测试用于验证是否达到目标。现有实现、数据库状态和已有测试只证明现状，不自动成为正确性的标准；Frozen/Accepted 标记也不能代替与上层目标的一致性审查。
- **[对象身份、引用、版本与授权](docs/design/00-vision-and-engineering-roadmap.md#identity-and-references)（作者 2026-12-31 确认）。** 设计和审查时先说明要认的是哪一项、哪一版、哪次操作，还是要判断内容本身。沿真实引用和状态核实归属、授权与结果，保留有业务意义的内容判断。
- **[以小说创作效果决定设计取舍](docs/design/00-vision-and-engineering-roadmap.md#authoring-value)（作者 2026-12-27 确认）。** 资料、工具、上下文和执行流程都从实际创作场景出发。说明现有自然语言、原件和能力能否满足，需要哪些应用保障，以及增加或保留这项设计能改善哪一处成稿、避免哪种错误或减少哪项作者负担。对已定稿设计同样适用。
- **[以持续协作达成创作意图](docs/design/00-vision-and-engineering-roadmap.md#iterative-authoring)（作者 2026-12-21 确认）。** 设计和验收要看作者读稿、提出反馈或改变主意后，主创能否接着推进作品。区分创作取舍与被迫返工。查清偏差来自模型还是应用，避免用强制选章或固定追问代替主创判断。每轮的事实、授权和数据保护仍须独立核实。 作者 2026-12-25 补充：应用建设面向创作伙伴的语义协作，不按 ERP 录入思路将逐字入档作为通常要求；具体边界及验收遵循同一愿景 §2.7。
- **假设前提必须求证，方案必须符合项目实际（作者 2026-11-28 明确）**：需求分析、风险判断、设计、实现、重构、任务规划与验收中的承重假设，必须先核对其成立前提及在本项目中的适用性。以已确认的项目画像（产品形态、阶段、部署边界、使用对象与承诺）、愿景/业务目标、真实产品入口与消费者、实际运行链路/数据状态为依据，说明场景如何触发、影响什么、为何值得当前处理，并给出可定位的证据。严格区分已核实事实、明确需求/不变量、合理但待验证的推断和未来假设；不得凭空引入使用场景、风险、约束或演进需求，也不得把测试可构造的输入、接口理论可调用、技术上可能发生等同于实际产品可达场景或必须实现的需求。未核实不等于不存在：未知的关键前提先调查或向作者确认；对当前已成立的不变量及有明确可达因果链的风险（尤其真实作者数据、安全与不可逆效果），即使尚未发生事故也应按影响采取相称措施。前提不成立或当前无必要的方案不得进入实现/验收；若现有机制已满足真实目标，保留或收口，优先消除多余业务步骤及其衍生复杂性，而不是为假设叠加机制。涉及已确认设计/任务范围的调整，先核对上层目标、按责任层更新设计/规划并取得必要确认，不得借此缩小真实义务。证据和判断粒度与风险相称，不新增形式化流程或为假设专建基础设施。
- **当前研发验证阶段的优先级（作者 2026-12-11 明确）**：主力使用本地模型进行开发验证，目的是完善应用端的创作能力、交互、事实/材料供给、作者裁决、持续产出及恢复链路；本阶段不以模型理解力评估、模型选型或 Token 消耗优化为专项研发目标。模型输出失误是核查线索，不自动等于应用缺陷；按实际请求、已有能力、确定性边界与作者可观察结果核定应用责任，不针对单个模型的理解偏差堆叠提示、规则或补偿机制。先证明应用能够持续稳定产出合格小说（有效场景、连续性及实际作者裁决，非字数/Token 指标），再在真实质量基线上优化 Token 消耗。保留真实计量作为证据，但不以消耗高低、缓存命中或时延数字推动当前主线改造。已证实影响作者意图、事实正确性、权限、数据完整性、实际可持续创作/恢复的应用缺陷仍沿原责任处理；既有硬容量、预算、安全边界及合法历史回查机制保持，不为延期优化放宽保护或人为截断历史。该阶段取舍不改变项目长期能力目标，后续阶段由作者核定。
- **先定义目标判据，再审实现**：从作者可观察效果与系统不变量写出独立的预期、反例和证据要求，再核对设计/计划/代码。复用前的查重只证明“已经存在”，还必须证明“符合目标、职责合理且确有当前消费者”。发现偏差先修订责任层的设计/规划，再实现与验证；不得为保留现状或使测试通过而改小目标。
- **测试不能自证**：期望值不得仅从被测实现或其派生结果反推。回归测试只保护符合目标的既有行为；不符合目标的实现与专属测试应一起重构/退役。单测数量、覆盖率、变异分数和扫描绿灯都是证据，不能替代目标达成判断。
- **研发阶段的主线取舍（作者 2026-12-16 明确）**。优先按已确认的设计实现能力，在真实产品中跑通核心流程。设计或架构本身有缺陷、职责冲突或实现破坏关键边界时，先在责任层解决。实际阻断主流程、越权写入或损害作者数据的问题优先处理。核心流程可用时，允许带着已知 Bug 推进，包括同一功能内的局部缺陷。按 [Bug 跟踪](tasks/README.md#bug-跟踪) 登记影响和复验条件，未清零不阻止下一步。保留失败和未验事实，推进不代表相关验收已通过。
- **主线闭环与验收资产同步演进**。随主线解决实现当前设计所必需的依赖、消费者和验收问题，原任务归属只用于定位责任。测试/fixture/driver/manifest 必须与当前契约、真实生产入口和消费者同步；对已替代、失效、重复且不承担独立不变量的资产及时删除并清理注册/索引/引用，保留有效业务判据与真实历史证据，按现有合适入口迁移仍有效的义务。不为旧测试、旧驱动或历史兼容维持已退役产品结构，不以删除未通过测试或登记替代为真实义务销账。
- **问题发现、登记与闭环（作者 2026-12-02 确认）**：按 [tasks/README.md 问题登记与闭环](tasks/README.md#问题登记与闭环) 执行；发现时核证/查重/明确唯一责任落点，主线必要问题当前闭环，独立问题明确承接，阶段收尾及任务关闭前核对未解决项。不留仅在会话中的待办，不另建平行问题台账。
- **界面与系统结构同步演进（作者 2026-11-29 补充）**：界面不是后端完成后的独立装饰层，而是当前产品契约的真实消费者。主线重构须同步核定现行 UI 设计、真实入口、状态/动作/消息/反馈及恢复投影、文案与页面验收；依愿景和当前有效契约独立判断，既不盲从旧 UI，也不把最新代码自动当成正确设计。已失效的交互流程、旧状态映射、重复控件、无真实生产者或消费者的卡片/分支、历史兼容代码及专属测试/driver/manifest 应同步重构或删除，清理实际引用；仍有业务价值的作者操作和证据必须由现行机制承接。以作者可观察的真实行为验证纵向链路，不靠截图、旧按钮存在性或固定文案代替结果，不为本轮扩大无关视觉改版或另建平行状态模型。

- **YAGNI**：只加当前需要的代码，不提前设计未来可能需要的抽象
- **KISS**：优先简单直接的方案，不引入不必要的间接层
- **测试优先保护核心**：业务规则必须有测试，IO/边界层可适度放宽
- **最小改动**：只改任务要求的范围，不做无关重构
- **有效场景优先（作者 2026-12-10 明确）**：文学创作以实际叙事表达与读者体验为目的，字数随场景自然形成，只作度量，不作系统默认硬门槛，也不替换成场次数量 KPI。作者显式篇幅要求与独立工程容量目标按各自职责处理；设计、实现、任务和验收遵循 [00 §2.5](docs/design/00-vision-and-engineering-roadmap.md#25-文学创作元原则有效场景优先篇幅自然形成2026-12-10-作者裁决)。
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
- Proof 必须说明外部脚本如何触发这条链路：点击、输入、切换、确认写入或查看状态。
- 场景化验收必须像用户一样操作 UI，并穿过真实主链：Frontend 用户操作 → socket/API 请求 → web/channel/controller → application 编排 → domain/agent/persistence → TurnResult/task_state/projection/trace → 前端可见反馈。
- 不算完成验收：直接调用后端模块、直接 push Channel payload、只测 socket helper、只测组件 render、只用 mock 文档描述、让产品代码内置自动化或上报验收状态。
- 正式桌面验收直接针对当前真实 Tauri 窗口执行人工走查或按需外部操作，不再维护全套历史工单专属的 `quality_accept.sh` / `tauri_slice_verify.sh` 驱动与 manifest 体系。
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
| 实际 Schema / enum 边界 | `apps/novel_foundation/lib/novel_foundation/enums.ex`、`apps/novel_persistence/lib/novel_persistence/schemas/` 与 migration、`apps/novel_common/lib/novel_common/request_ir/`、`apps/novel_application/lib/novel_application/agent_tools.ex`、`frontend/src/lib/schemas.ts` | 分工对应实际生产者/消费者；共享语义以现行设计契约为准，旧静态 JSON Schema/codegen 已退役（ADR-0037），不得恢复旧体系或把各层结构强行合一 |
| 验收设计 | `docs/design/acceptance/` | 场景化验收 |
| 技术栈 | `docs/design/tech-stack/` | — |
| 工程实践规则 | `docs/engineering/` | vertical-slice、scenario-invariants 等 |
| 项目画像、生命周期与责任约束 | `docs/engineering/project-operating-profile.yaml` | 工程决策前必须读取；遵循 AIEF Project Operating Context v1 |
| 讨论备忘 / 运行经验（不授权实现） | `docs/design/notes/` | 唯一 notes 落点 |
| 任务、计划、进度、决策日志、恢复指引 | `tasks/` | `tasks/README.md`；开工前必读 `tasks/NEXT.md` |
| 承重竖切面任务 | `tasks/slices/` | slice 开工检查与验证 |
| 产品体验**人工走查报告**（real LLM + GUI 自动化截图 + 观感） | `walkthroughs/<date>/` | `walkthroughs/README.md`；走查发现须按 `docs/project-ledger.md` §规则登记 |
| 运行/验收/扫描/狗粮**证据产物** | 原任务中的必要结论；`artifacts/<原任务文档文件名>`（按需） | 仅机器证据；任务生命周期结束按现有资源入口回收，必要保留项写明后续用途 |
| 作者本人想法 / 手记 | `notes/`（顶层） | 作者私人笔记，非 AI 工作产物，AI 不在此落任何东西 |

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

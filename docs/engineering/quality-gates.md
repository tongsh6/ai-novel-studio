# v3 质量门禁护栏

> 状态：试行护栏（2026-05-08）
>
> 角色：定义 v3 从设计进入实现时必须通过的质量门禁。本文不替代 `AGENTS.md`、`docs/coding-standards/` 或 v2 小说质量门禁；它把这些已有规则按 v3 的实现顺序收口。

---

## 1. 门禁分层

v3 的质量门禁分三层：

| 层级 | 目的 | 主要来源 |
|---|---|---|
| 工程门禁 | 代码能编译、边界没破、测试通过、真实问题闭环 | `AGENTS.md`、现役 CI/lefthook、`scripts/arch_check.exs`、`docs/coding-standards/` |
| slice 门禁 | 每个承重竖切面有契约、不变量、边界、消费者、证明 | `docs/engineering/vertical-slice.md`、`tasks/slices/v3/DAG.md` |
| 小说质量门禁 | AI 产出的创作材料能被检查、警告、确认、采纳或阻断 | `docs/design/quality/31-novel-quality-gates.md`、`docs/design/quality/32-human-approval-policy.md`、v3 contract packs |

这三层不能互相替代：

- 工程检查通过，不等于创作语义正确。
- 小说质量判断存在，不等于代码边界合格。
- UI 看起来能用，不等于 slice 不变量成立。

---

## 2. 工程门禁

### 2.1 通用后端门禁

所有涉及 Elixir 后端的实现计划，必须列出并执行：

```bash
mix compile --warnings-as-errors
mix format --check-formatted
mix run --no-start scripts/arch_check.exs
```

仓库根目录的 mix test 默认借用已有开发库，具体边界见下方数据库复用裁决。只有独立提交、迁移等确需另一物理库的验证才另取授权。

要求：

1. 编译零警告。
2. 测试全通过。
3. `arch_check` 统一调用 `mix check.cycles`，也可单独执行后者。根目录对全部 umbrella 应用执行 `mix xref graph --format cycles --fail-above 0`，包含编译、导出及运行时调用，不按应用或依赖类型过滤，发现任何环即失败。
4. `arch_check` 无架构违规。
5. 直接测试保护当前核心业务判据与独立风险。新增模块本身不构成新增测试理由；优先复用或调整现有判据，不为实现结构逐模块配套测试。

如果本地环境导致命令无法完成，例如数据库未启动，最终汇报必须写明：

- 哪条命令失败。
- 失败原因是否是环境问题。
- 哪些子命令已经通过。
- 还需要谁在什么环境复跑。

### 2.2 通用前端门禁

所有涉及 frontend 的实现计划，必须列出并执行：

```bash
cd frontend && pnpm format:check && pnpm typecheck && pnpm lint && pnpm test && pnpm build
```

（可使用等效组合命令 `cd frontend && pnpm check && pnpm build`。）

要求：

1. 不手写 schema 类型，类型来自 Zod / codegen。
2. 不使用内联样式。
3. 用户可见文案集中管理。
4. 组件文件头部有设计文档和原型追溯。
5. Tauri-first 约束不破坏：不直接使用浏览器专用 API 替代 Tauri API。

### 2.3 直接工程检查与问题闭环（2026-12-08，收敛后）

按 ADR-0037 和 2103d862/c48d706d 的实际退役裁决，旧集中静态扫描、前端审计/追溯脚本和批量验收驱动均不再是执行入口。不恢复退役资产或再造包装检查器。运行事实以 `scripts/README.md`、`.github/workflows/ci.yml`、`lefthook.yml` 与实际产品测试为准；原质量要求、不变量、证据保留及失败阻断仍有效。

- 本地 pre-commit 仅检查 staged diff；它不建库，也不代表完整门禁。
- 无库检查直接执行 §2.1 编译/格式/xref/架构、§2.2 前端检查、git diff --check 及受影响的纯测试，按实际消费者直接审查工程和设计约束。
- 完整后端产品测试在明确批准且准备完毕的同一数据库 owner 内执行；不以旧扫描报告或历史 PASS 替代当前真实事务、运行、采纳、材料与来源等必要不变量。缺授权时标 blocked，不擅自创建数据库。
- 桌面 Rust 变更按实际影响运行 `cargo test --locked`；场景化验收按当前 Tauri 真实窗口与实际模型/业务事实直接取证。
- CI/Release 静态检查与数据库相关验证分别报告，数据库相关验证未经具体批准不得自动建库。CI 通过不代签文学/实模/原生验收。


**验证层级（作者 2026-12-06 最高原则）**：遵循 AGENTS.md「禁止测试的测试」。产品与独立非测试工程能力直接验证；验收 driver、证据核验器、测试编排、夹具及替身不另设自测套件。CI 直接执行真实质量检查及产品测试，不在前面递归执行检查器自测。保留真实场景、系统不变量、资源准入、原始证据和失败阻断；测试工具通过设计 Review 与真实执行事实核定。移除套娃测试后不得新增另一层替代框架或为它申请数据库。

**实际可达性与适度防御（作者 2026-12-06 最高原则）**：验证从真实调用关系、系统不变量及可信故障出发，拒绝仅由假设性 Mock、手工破坏内部契约或无消费者旧路径制造的边界矩阵。优先在权威输入/资源/状态边界一次保证，再由内部依赖其契约；无现实风险依据的重复 guard 和其专属测试一起退役。外部输入、真实并发与失败、资源所有权、作者内容与安全完整性保护不因低频而削弱。清理必须按实际消费者与影响，不以覆盖率、代码行数或测试能否通过替代设计判断。

**测试资产增量必要性（2026-12-10）**：新增或修改测试之前，先核当前能力、不变量、实际故障和现役测试消费者；优先更新已有直接产品判据，而非为每个修复另加一套场景。只有独立可观察结果或不同责任边界的真实风险，才保留额外用例；同一语义不在 domain/application/persistence/web/frontend 各层重复搭建完整流程。跨层集成仍负责实际契约、事务、并发/生命周期和端到端消费的独立风险，不以低层纯测试代替。遵循[模块边界 §3.2.6](../coding-standards/03-module-boundaries.md#326-app-内业务模块化组件化与组合优先2026-12-09-作者确认)，通过实际生产组件及其必要组合验证业务事实，不为每个组件自动创建测试。优先复用现有薄夹具和直接生产入口；夹具跟随当前消费者，失去消费者即退役，不新增测试 DSL、测试注册表或专用覆盖率/行数门禁。任务收尾直接 Review 测试 diff，说明新增判据为何不能由现有测试承担、废弃资产及保留边界；不设测试数量、覆盖率、行数、删除比例或规模基线，不要求维持历史覆盖量。规模只作为诊断线索；减少行数是可能的附带效果，不是治理核心目标或签收判据。不以净减行数作为主要成果，不以删除有效业务断言换取低数量；以真实职责、必要风险保护与维护成本判断，允许必要代码和测试增加。

闭环规则：先处理真实 P0/P1 与影响本次目标的问题；同批核定其余已确认缺陷的责任、影响、必要性和处置。不为假想需求新增检查体系；修复后复跑受影响的实际产品/工程检查。未通过的实际门禁记录失败命令、证据、阻塞与下一步，不使用旧 Top 10 扫描报告作为现役状态源。历史扫描原件保留当时证据，不再要求产出已退役格式。

### 2.3.1 任务完成范围与实测身份（2026-12-06 减法收敛）

直接使用 Git、现役工程检查和真实原生 driver 的原始证据收口，任务状态只由原任务及其完整 DoD 裁决。不再维护独立任务完成编排、源码快照协议、执行绑定 JSON 或派生签收 manifest。原任务记录不是新验收框架。

- **开工**：在原任务记录分支、完整 HEAD、已有 WIP、目标与实际判据；用 Git 基线至候选的 diff 核对跨提交变更、共享依赖和实际影响，不把既有 WIP 冒充本次成果。缺失的历史基线不事后追造。
- **正式实测**：以可回溯的干净 Git 候选提交为正式验证基线，执行前后核 `git rev-parse HEAD` 和 `git status --porcelain`，记录实际 SHA、命令、退出码及本次明确的证据路径。期间源码变化、并行 WIP 或无法证明同源时，只记录局部观察、保留缺证；重新核定候选后再验证，不把 clean 本身当作通过。后续仅回填任务事实的文档提交注明受测 SHA，不能把未受测产品变更混入。
- **直接验证**：执行 §2.1/§2.2/§2.3 现役直接检查，在获具体资源批准的唯一 owner 内执行适用数据库产品测试。按真实影响操作当前 Tauri 产品窗口，核对实际界面、真实业务事实、截图、传输与必要持久化/模型证据；不由路径分类猜测义务。无库专项结果不代签完整门禁。
- **证据复核**：读取本次原始日志与实际执行结果，明确同源身份、实际场景与 scoped/full、运行前置、失败及未覆盖义务；按必要性在运行结束保留原件到既有任务证据位置。复用旧证据须已有实际同源事实；核对相关产品、driver、配置、锁文件及实际运行依赖，无证据的生成产物或外部环境不能由 Git SHA 代签。不手补成功、伪造时间或借旁任务报告，不跟随外部秘密文件。
- **签收**：真实失败、资源未批准、身份/证据不明或完整判据未覆盖均不得 PASS。原任务记录实际命令与原件、状态、阻塞和恢复条件；工程通过不代签真实桌面、模型行为或整个 B87/R19。现有历史 scope、binding、manifest 与失败原件保留为当时事实，不转换为新通过结果，不保留旧执行器。


### 2.4 文档变更门禁

只改文档时，至少执行：

```bash
git diff --check
rg -n "TO""DO|TB""D|占位""符|下一步需要冻""结|仍未进入 Pro""posed" docs tasks
rg -n "VS-00"" 至 VS-06|VS-01"" 至 VS-06|VS-00 / VS-00A / VS-00B / VS-01"" 至 VS-06" docs/design tasks/slices/v3
```

如果新增工程文档，还必须确认：

1. `docs/engineering/README.md` 已接入。
2. 相关 v3 阅读地图已接入。
3. 新文档没有重写已有规则，而是引用已有来源。

---

### 2.5 测试环境作用域与 fixture 生命周期（2026-11-13 设计）

本节是全项目测试环境的统一设计，实施与证据以 [B84](../../tasks/slices/B84-web-slow-tests-and-arch-debt.md) 为准。**设计已形成不等于入口已经改造。** 目标是消除没有必要的环境重建，同时保留用例独立性和完整验收；不是仅在退出时补一次删除，也不是引入新的测试框架。

#### 2.5.1 现役归属与统一边界

继续使用 ExUnit/Ecto SQL Sandbox、Node `node:test`、Vitest、Rust 内置测试以及已有外部页面驱动。`mix test`、`pnpm test`、CI、质量检查、场景批次和变异测试遵循同一生命周期契约；各框架仍负责发现用例、执行断言和报告结果。

作用域参数仅由测试支撑、测试配置和外部驱动消费；不得让生产路径读取case/slice标志、注册验收替身或感知自动化。真实页面仍由外部驱动用户可见入口。

已有实现的归属如下，迁移必须先复用再收敛，不另起服务或配置树：

| 现有 owner | 继续承担的职责 | 需要补齐的边界 |
|---|---|---|
| 实际获批测试运行 owner、`config/test.exs`、`NovelPersistence.TestDatabaseResource` | 唯一明确授权 DB 的前置、路径准入、迁移、退出回收 | 不为纯测试建库，不恢复旧 test_env 脚本；记录 owner、资源及关闭证据 |
| 根 `mix.exs`、各 app `test_helper.exs`、`NovelPersistence.DataCase` | 后端入口、事务与测试进程隔离 | 初始化归运行/worker，Case 只拿事务和所需数据；子进程先结束，Sandbox owner 后退出 |
| 现有框架 hooks 与各域实际业务 fixture helper | Node 测试上下文绑定、领域合成数据 | 把已有机制提取为薄适配，迁移重复实现；不从测试文件导入而触发额外测试，不造 fixture DSL |
| `frontend/vite.config.ts`、现有 Vitest hooks | 前端测试集合与 mock/store/timer 状态隔离 | 公共只读前置与每例状态复位分开，不为普通组件/纯函数测试启动后端或 Tauri |
| `scripts/lib/process_tree.sh`、真实桌面运行 owner | 子孙进程/进程组及原生实例归属 | 复用精确归属，不能仅凭同名进程或陈旧 PID 清理；把退出失败交回上层结果 |
| 按需外部操作真实 Tauri 窗口 | 真实桌面场景与原始证据 | 当前运行 owner 持有实际资源，外部操作借用；保留失败与恢复材料，不恢复旧批量验收脚本 |
| 现役探针及受监督原生批次入口 | 探针参数、构建路径与真实 Provider 调度 | 接入同一作用域；共享的作者模型服务是借用资源，退出不得停止或改配置 |
| 本文、现役产品测试/CI 与任务原卡 | 检查集合、分层与证据要求 | 直接记录实际检查、资源要求及未覆盖义务；不再建立 gate/manifest 框架或另一套状态 |

测试夹具归实际消费者的 test/support，不单独保留只有一个消费者的测试 App。数据库生命周期继续归 persistence 的测试支撑；跨语言统一的是责任和协议，不是把所有实现堆进一个模块。

#### 2.5.2 作用域与所有权

| 作用域 | 初始化内容 | 可共享内容 | 必须隔离的内容 | 退出责任 |
|---|---|---|---|---|
| 一次验证运行（invocation） | 选定的验证集合、资源需求、运行身份、scratch/证据位置、预算 | 同一运行中已准备的不可变基准和构建产物 | 与其他并行验证运行的目录、端口、可变状态 | 最外层入口；子入口借用时不得结束父作用域 |
| fixture 规格（运行内） | schema/迁移 + 合成种子 + 相关配置决定的不可变模板 | 相同规格的只读数据；相同源码/配置的构建缓存 | 不同 schema/种子/配置的基准；真实作者源不可改写 | 模板由运行 owner 持有，不由每个 case 重新生成 |
| worker/框架进程 | 实际需要的 DB 连接/分区、server/browser、局部配置 | 只读模板与代码构建产物 | SQLite 写入者、Application env、Registry、mock、store、计时器、端口 | worker owner；终止其活动后才释放底层资源 |
| case/独立场景 | 最小数据差异、事务、必要的可写副本或浏览器上下文 | 已声明的只读基准 | 本例会修改的状态；独立场景的应用状态 | 框架 hooks/RAII；异常时外层 owner 兜底 |

Suite 是组织用例和依赖的边界，不能仅凭 `beforeAll/setup_all` 的名字把它当成整次运行。变异工具每次重启 Node 子进程时，子进程内的 `beforeAll` 仍会重复执行；昂贵的不可变基准必须由**变异外层运行**准备并向子进程提供。

**2026-12-15 作者确认开发库复用。** 根目录普通 mix test 未指定 NOVEL_DB_PATH 时只借用现有 dev。先核迁移版本，启动时使用手动所有权的单连接 Sandbox，每个用例退出回滚。真实业务事务在回滚外层中使用保存点，覆盖失败撤销、重放和竞争结果，不证明独立物理提交。明确提供已授权临时资源时保留原独立事务判据。无效路径不降级，缺库或版本不符不创建、不迁移。普通桌面仍走 scripts/dev.sh 的固定开发库，按独立合成作品、会话和 run 隔离。测试模式的普通 run、迁移命令不自动获得 dev，CI 和发布保留显式资源要求。

独立性不等于从零建库。后端优先使用现有开发库内可回滚事务；普通真实桌面场景优先借用同一开发库、按独立合成作品/会话及实际 run 隔离，而不是因跨进程写入一律建库（作者 2026-12-06 裁决，先在 B94 落地）。借用库的数据库角色、固定物理路径与生命周期不变；外层 owner 只管理本次进程与非数据库证据，不迁移、重置、复制或回收借用库，不读取其它作品正文作为验收证据。失败的前态物化回滚；用明确作品身份收口，不按标题猜测删除。一个多轮 UI 场景的各步共享该场景状态，不能在每轮之间重置；只有数据库迁移、文件损坏、恢复等确有独立物理资源必要且不能复用的验证才另行申请建库。此裁决优先于下文历史批次对独立数据库的默认假设，不扩展任何新库授权。

**作者 2026-12-05 最高级裁决：数据库创建事前审批。** 本节所有“申请”“初始化一次”“工作副本”“恢复”均受 [AGENTS.md 数据库与数据最小化](../../AGENTS.md#最高优先级工程约束数据库与数据最小化作者-2026-12-05-明确) 约束。先确认真正资源需求及现有库复用、事务隔离；任何新库（含临时/内存/复制/快照/自动创建）须先取得作者对具体数量上限、路径范围、用途、来源、生命周期的明确许可。普通开工、全量 gate、既有 CI 或模型授权不替代审批；执行入口在许可缺失时不得创建，需建库的未验证项如实阻塞。创建后的必要原始证据与可重建临时状态分别管理，不因批次失败默认永久保留整库；核 owner 退出、实际依赖和证据价值后回收废弃库及同源辅助文件，不作整库归档替代。既有 B84 是本治理义务的唯一任务落点，优先复用现 test_env、persistence 测试支撑、native runner 与证据 owner；不得新造数据库池、审批服务或用 AI 自填值冒充作者授权。

**保留责任倒置纠正（2026-12-05 作者质疑历史库累积）**：已结束的合成测试/验收数据库默认回收；只有明确的当前消费者、不可替代的证据价值或作者授权的持续用途才保留，并记录释放条件。历史结果、截图、日志、原始传输及历史 manifest 可以保留，不据其曾引用路径自动延长整库寿命。历史治理以已知 owner/合成来源/批次终结/现役依赖边界批量处置，不逐库重复证明无价值；作者、借用和未知真实数据风险优先保护。不得重造数据库以核查数据库，不将清理误作验收签收。

**单一常驻开发库（作者 2026-12-05 最新裁决）**：研发常驻数据库以现有 dev 配置为唯一入口；历史测试/验收/实验工作库全部退出，不以既有证据或未完成的未来复跑要求为由继续常驻。跨次保留特殊测试库仅限作者事前另行明确批准。真实作者数据与借用资源不属于测试库，保护不变。数据库回收后历史报告仍如实记录，依赖旧 DB 的验证需按现契约重锚并取得必要授权，不自动补建数据库或代签旧证据。

**原生批次所有权（2026-12-06）**：一个获批准的外层 `test_env` run 持有完整批次，而不是只持有 Tauri runner。批次编排、driver、runner、sidecar 与必要子进程在该边界内运行；长时间执行使用前台终端或现有执行工具的受监督 Job，不能在批次内重新启动独立 session、nohup 或另建 PID/lock 管理协议。进度与证据仍由各自场景事实和 B37 typed wait 记录，停止与回收由实际 owner 承担。历史 detached 批次的日志/终止记录仅供只读证据核查，不再作为执行入口。

**宿主异常退出与回收（2026-12-06）**：已批准 DB run 的外层 owner 使用既有原生 supervisor，先登记再放行，Unix 依据实际直接父子身份判断宿主退出并收口 owned group，Windows 采用 Job（实机补证延期）。DB run 开始前显式构建现有 process_owner_cli，普通 Unix 无库检查保持轻量。正常/异常退出只有实际 drain 与资源句柄事实一致才允许收口；宿主强杀后由既有 reaper 核回执。只有借用时通过实际 Unix 祖先及同组关系绑定的嵌套 lease，才可在对应 supervisor 已退出且 drain 有效、借用进程已结束后由恢复流程判定结束；外部/未核身份、未登记启动窗口和缺失回执保持 fail-closed。无新后台清理服务，不声称任意脱离进程都已回收。

**冻结基线与独立运行状态（2026-12-06）**：fixture 为可重复数据构造；已分配、checkpointed 且稳定的同 run 基线只读冻结，记录唯一物理路径/字节 SHA 和业务事实，不为冻结、预检、JSON 反例分配数据库。独立可写批次才通过既有分配/复制 owner 创建必要副本，实际初始字节须等于冻结签名；不同 schema 的同源实验以可核实逻辑素材与业务前态比较。R01 已迁移该契约，无 full/work 镜像兼容入口；历史证据保持只读。真实 IO 仍需具体批准和实证。

#### 2.5.3 初始化与 fixture 复用

1. 先选择要证明的契约及测试集合，再计算其资源需求。纯判定/序列化/分类测试的业务 fixture 不创建 DB、server、浏览器、原生窗口或 Provider；代码加载和报告写出不冒充业务 fixture。
2. 最外层入口创建运行作用域，嵌套检查继承同一身份。没有父作用域的直接框架入口也必须在**入口层**完成申请；禁止让 case 自行补建全局环境。Shell、BEAM、Node、Rust 适配只负责接入各自框架，不复制另一套 fixture 选择策略。
3. 同一运行、同一 fixture 规格只成功初始化一次。规格由实际 schema/迁移、builder/seed 和影响数据的配置确定；未提交源码也要纳入指纹，不能只用 HEAD。默认只在本次运行内复用，不先设计跨日数据库缓存。
4. 初始化失败不能发布半成品模板；并发需求由一个 owner 完成初始化，其余等待同一结果。只有确需该资源的测试集合才触发初始化。
5. 模板封存后只读。消费者拿到数据/路径及租用范围，不能修改模板；需要写的 case 使用事务或受控工作副本。复用前核对规格和内容，不把旧数据“存在”当成“可复用”。
6. 统一资源契约已实施的入口使用 `NOVEL_DB_PATH`、既有 run owner 及实际场景绑定；构建路径、测试 profile 仍由各自 owner 负责。路径配置不等于授权或所有权，旧目录派生与 reset 入口不再保留。外部传入路径默认是借用资源，不能因位于系统临时目录而获得删除权限。

真实Provider缓存及外部服务状态不因本地scope自动隔离。实验须声明并发/参数与已观察的外部状态，不能把配置期望写成运行观察，也不能擅自重启作者服务或清缓存来获得“干净环境”。

新增运行元数据只限现有入口实际需要的运行身份、owner/进程身份、规范路径、fixture 指纹和保留类别；附着于现有运行上下文/证据。它不是新的产品 `AgentRun`、数据库表、全局资源服务或平行任务台账。具体字段与薄适配须在 B84 实施 checkpoint 再逐项对账现有载体。

#### 2.5.4 验证集合与变异粒度

纯规则、IO 边界、跨 app 集成、真实页面、真实模型是不同证明层。纯规则已存在独立 owner 时，变异测试使用能判别该规则的纯测试；IO 编排只验证真实的读写/缺证/失败传播边界。不能为一个纯分支变异执行整组数据库构造和完整桌面流程。

测试与真实消费者的对应关系优先沿已有模块/邻接测试/导入关系维护；不能仅用相似文件名猜测，也不能重复建立一份不断漂移的全仓用例清单。混合测试文件先按职责迁移到已有测试族，保留原证明义务；不要通过过滤名字、跳过用例或降低门槛制造高分。所选集合为空或未命中预期测试，视为选择错误。

完整回归与主链场景仍按原门禁执行，但属于独立阶段，不嵌入每个变异点。复跑理由必须对应源码/依赖/fixture/配置变化、真实失败或尚未证明的契约；已验证且依赖未变的结果不重复生成。变异存活按真实 producer/consumer 值域审查，不制造不可达输入，也不增加无消费者兼容分支。

当变异目标本身改变文件或数据库时，必要的可变状态重置仍然存在；目标是避免重复生成**不可变基础环境**，不是牺牲隔离让所有变异共用被污染的库。创建次数与资源峰值应与测试的真实依赖相符。

#### 2.5.5 退出、证据与异常

资源按用途区分，不能统一做“失败就保留整个目录”或“退出就删 artifacts”：

| 类别 | 处理 |
|---|---|
| 借用的作者数据、服务、profile、外部目录 | 只释放本运行的连接/租用；不删除、不停止、不改全局设置 |
| 运行内不可变模板及 case scratch | 不作正式证据时由所属 owner 回收；不能遗留在共享系统临时目录中 |
| 构建缓存 | 继续按现有构建工具管理，按指纹复用；不当成业务状态共享 |
| 原始场景/模型证据 | 按已登记批次保留，失败样本不覆盖；真实作品源和必要 DB 证据不能当合成测试残留删除 |
| 变异/单测诊断 | 保留源码/fixture 标识、变异、命令、结果与必要的小反例；预期的 killed 不意味着保留每个完整临时库 |
| latest 汇总/索引 | 可按既有 SSOT 规则重算，不能据汇总覆盖或丢掉必要原始证据 |

正常退出与可捕获异常均按同一顺序收口：停止派发 → 结束本作用域的任务/订阅/计时器 → 关闭页面、socket、server 与 DB 连接 → 回滚/复位 case 状态 → 归档必要证据 → 回收拥有的可变资源和 scratch → 写明退出结果。后端须先等拥有的 AgentRun/后台写入退出，再停止 Sandbox owner；不能靠全局遍历等待其他用例的任务，也不能超时后返回成功。

超时/取消由作用域外的父 owner 终止并回收其子进程，复用 `process_tree.sh` 和原生精确归属机制；不能按全局进程名清理。SIGKILL/宿主崩溃无法保证同进程 hook 执行，下一次入口只在**已登记的测试运行命名空间**检查遗留 owner 和身份，再处置可证明已失去 owner 的 scratch；不扫描整个 `/private/var/folders` 按前缀盲删。身份或归属不明时保留并报错。

断言失败、产品/模型行为失败、基础设施失败和退出失败必须区分。ENOSPC、运行环境不可用或清理未完成不能计作有效 mutation killed，也不能因为某个退出码被吞掉而签 PASS；保留原始失败及附加退出失败，停止依赖该环境的后续执行。

#### 2.5.6 实施验收，不以“清理后盘够用”代替

- 对纯规则集合，业务 DB/服务/GUI/Provider 初始化数为 0。
- 同一验证运行内，相同 fixture 规格的基础初始化数为 1；增加纯变异点不能增加基础库构造次数。必要的可写副本/事务重置单列，解释为何需要，不能混成“又初始化一次”。
- 并行 worker 不串库、端口或全局配置；两个修改同名对象的 case 仍独立。只读模板前后指纹不变。
- 正常、断言失败、初始化失败、超时、取消及子进程被杀均有受控验收；已退出作用域没有未归属的临时目录、子进程或监听端口。宿主被杀的恢复路径另验，不能假称同步回收。
- 连续两次相同有界验证，初始化次数符合相同依赖关系，退出后无净增加的 owned scratch；先测峰值再确定资源预算，不拍脑袋调大并发或磁盘配额。
- 必要原始证据与借用资源保持不变；基础设施失败不变成有效通过或有效击杀。
- 全部原有业务/隔离/失败矩阵与受影响的真实页面场景保留。只证明生命周期机制不能代签模型语义或整项 B84 完成。

#### 2.5.7 文件素材与真实运行（2026-12-06 最高原则后的现行设计）

旧验收器自测的通用 fixture 物化、缓存及工作副本管理 API 已无现役消费者并退役，不重新设计同类机制。真实产品测试优先现有框架的普通数据素材与事务隔离；真实原生场景复用已有业务素材、统一资源 owner 与必要的实际运行库。冻结已分配的 checkpointed 只读基线只记录实际事实，不因预检生成 DB。需独立旧 schema、可变业务状态或不同版本时，先说明实际不可复用的原因，再按作者具体批准分配必要资源。没有批准则阻塞，不以历史 fixture、人工构造的不可达故障或重复验证触发建库。

SQLite WAL 只读连接也可能产生辅助文件；保留已经观察到的真实风险（旧实测见 `artifacts/b84-test-system/20261114/a2-node-fixtures/sqlite-readonly-probe.json`）。不得把主文件 hash 不变等同无写入，不改变作者库 journal 模式，不用 immutable 冒充安全快照。原自测体系的历史事实留在原任务，不再成为现行设计或门禁。


#### 2.5.8 后端用例的运行资源退出（B84 A3，2026-11-14）

Sandbox事务仍由既有 `NovelPersistence.DataCase` 创建/回滚，不给每个流程case重新建库。实际创建bounded run的Application测试在服务成功返回后、业务断言前，经现有 `TestAgentRunCleanup` 登记run的实际PID；登记绑定该次分配的进程身份，不以退出时整个Supervisor的新增集合推断归属。登记的ExUnit退出回调晚于Sandbox初始化注册，先释放run，再由DataCase停止owner。测试改变Application env时，恢复回调须在创建run之前登记，使run先退出再恢复依赖环境。不得把借用的其他run登记为拥有。

释放先经现有run command请求取消派发，再仅对登记的run同步状态并等待其在途step/提交到达安全点，最后通过实际 `AgentRunSupervisor` 结束该run。首稿直接停止run/task虽使残留归零，却在两个真实流程中打断了仍在进行的DB操作，因此不能把“全部进程已死”作为唯一退出判据。安全点同时核对该run的 `current_task?` 和其所属task，不能只看到task退出就推断server已完成结果提交。超时须记失败，继续强制收口本作用域剩余资源，不能带着活任务进入Sandbox释放，也不能在停止操作阻塞超过期限后因列表已空而返回成功。

从现有step/background Task.Supervisor中按 `$callers` 链识别属于登记PID的任务。扫描任务身份不等于等待或清理全局任务：没有该归属链的任务不得等待、停止或计入busy。嵌套任务沿同一调用来源归属，生产者停止后复查仍存活的本作用域子任务；不调用其他run的state，不把全局空闲或固定两次空扫描当作因果证明。run已退出时仍使用此前捕获的PID处理派生任务，不能因为Registry条目消失就把孤儿任务漏掉。正常、断言失败与已退出run采用同一释放路径，退出失败必须暴露。

首批消费者是10个Application流程测试模块；复用既有cleanup模块和ExUnit `on_exit`，不新建进程注册框架、全局测试服务或生产测试开关。Channel快照任务的caller是Channel，须按其真实创建入口另行接入；未迁移的现役调用者仍由原入口承接，不能称本条已覆盖全部后端。完整A3仍包括这些调用者、其余DataCase/env/direct Mix入口与Rust。

当前ExUnit在用例已失败时保留原失败、忽略附加的on_exit异常（[1.19.5 runner源码](https://github.com/elixir-lang/elixir/blob/v1.19.5/lib/ex_unit/lib/ex_unit/runner.ex) 的 `exec_on_exit`）。因此同一cleanup helper只在登记的on_exit边界记录退出异常到既有Logger，再带原始类型/原因/栈重抛；不修改框架、不新建退出台账，也不把清理失败转换为成功。双故障证据必须同时含原断言失败和退出失败，以及实际资源收口结果。

#### 2.5.9 Channel测试的调用者资源归属（B84 A3，2026-11-14）

Phoenix.ChannelTest已将Channel放入ExUnit的测试Supervisor并链接到用例进程；继续由该原生机制关闭Channel，不再建立平行ChannelCase、transport代理或资源注册服务。真实Channel的异步状态快照由 `BackgroundTaskSupervisor` 执行，其 `$callers` 归属于Channel PID，不能把它当作run PID的子任务。现有 `TestAgentRunCleanup` 增加 `register_task_caller(pid)` / `release_task_caller(pid, timeout)`，在成功join后登记实际Channel PID；退出时先确认这个已拥有的caller退出，再复用同一任务归属/停止/超时/错误保留逻辑收口其派生任务。当前消费者仅为已审核的测试Channel，不向无任务的纯case预先分配环境。caller未按期限退出时须保留失败并收口已登记资源；不停止未登记的其他Channel或任务。

所有真实runtime启动仍使用既有 `register_run`，在首次成功ACK、start返回或实际child结果取得身份后立即登记，故意杀owner的场景在杀之前捕获PID。持久source记录、历史 `runtime_live:false` 回执、拒绝确认产生的非runtime记录不登记；确认/拒绝竞态按实际胜出的动作判定，不能以“Registry存在就随便收”隐藏身份错误。不能从退出时的全局新增集合、work/session碰巧相同或事件到达时间推断资源归属。

迁移涵盖当前16个Channel测试模块：既有8个全局等待消费者，以及其余实际join/runtime消费者。继续用DataCase获得事务，保留原业务/失败/并发断言。检查阻塞型fixture的退出出口：例如steer测试用 `receive :never` 永久阻塞的step，必须改为可由用例释放的显式latch，并在取得task PID后立即登记释放兜底；不能靠降低测试覆盖、增大超时或把强制结束当正常成功。全部当前消费者接入后删除 `await_quiescent` 及其全局遍历，不留无消费者旧入口。

恢复Application配置必须命中原app/key并保留原有presence和值；恢复与目录清理的注册顺序必须使owned运行先退出。测试Logger module level同样按先前状态恢复。只读日志和导出case使用必要的进程/case独立叶子，不复制整套环境或改全局TMPDIR。本条不授权改变生产Channel、模型协议或真实作者内容。

#### 2.5.10 日志写出责任的源头收口（B84 A3，2026-11-14）

`LogEmit`未受监督的异步writer不属于application的两个Task.Supervisor；恢复env或增加caller清理不能结束已捕获旧目录的writer。按 [ADR-0034的B84补充](../design/adr/ADR-0034-observability-runtime-app-v3.md)，复用现有写出函数，由调用者同步完成本地写出或记录失败，去除每条日志额外创建的Task。退出机制不增加全Process.list扫描或测试专用writer开关。

验证从独立期望出发：启用时调用返回即可读到完整JSONL行，生产者结束后没有独立writer继续创建目录；禁用时不创建文件环境；文件路径被普通文件占用等真实IO失败只留下诊断、不破坏业务调用；原事件/level/关联键/本地日滚动与既有reader仍成立。不以固定sleep或静默轮询失败当作完成，不把`:ok`解释为fsync落盘保证。测试使用已有foundation身份生成和必要的独立叶子，并按原app/key/presence恢复配置。

字段语义：`event`/`level`/`timestamp` 由相位推导，调用方不得覆盖；`outcome` 是业务结果字段，允许调用方显式指定（`plan_draft`/`judgment` 的 `output_validation` 依赖 `rejected`/`retry` 表达done相位的业务结果），未指定时按phase推导。测试期望以真实消费者为准，不把过时注释当作契约。

---

## 3. slice 门禁

### 3.1 开工五问

每个 v3 slice 进入实现计划前，必须回答：

| 问题 | 必须达到的硬度 |
|---|---|
| Contract | 引用具体 ADR、contract pack、schema、状态字段或 TurnResult 结构 |
| Invariant | 指向 `docs/design/00c-state-and-contract-atlas.md` 的全局不变量 |
| Boundary | 列出会切过哪些 app，以及哪些 app 明确不应修改 |
| Consumer | 写出第一个真实消费者，不能只写“未来会用” |
| Proof | 写出测试或命令，不能只写人工检查 |

这五问来自 `docs/engineering/vertical-slice.md`，v3 不另起一套。

### 3.2 v3 首批 slice 验收重点

| Slice | 第一质量目标 | 不合格信号 |
|---|---|---|
| VS-00 | reply-only 也有 DialogueFrame / TurnResult / trace | 普通回复绕过 frame 或 trace |
| VS-00A | 模糊想法自然探索，不自动表单化 | “缺字段”直接打开 slot 表单 |
| VS-00B | 回应受当前小说上下文约束 | 无上下文时编造作品事实 |
| VS-01 | MicroPlan 不能批准自己 | Planner 输出被直接执行 |
| VS-02 | 工具有 request / result / trace | 工具调用无来源、无回放依据 |
| VS-02A | AI 能产出小说草稿，但默认待采纳 | 草稿被说成正式角色、正式大纲或正文 |
| VS-03 | clarification / confirmation 有生命周期 | 前端 modal 关闭就当后端状态结束 |
| VS-04 | 选择候选不等于采纳 | choose_candidate 直接写 production state |
| VS-05 | UI 只能提交系统给出的 action | 前端发明 action_type |
| VS-06 | trace summary 脱敏，replay 不重调 provider | 回放时重新调用 LLM 补历史 |

### 3.3 禁止交付形态

以下内容不能单独作为 v3 slice 完成：

- 只建表、schema、migration。
- 只写 controller / channel。
- 只搭 UI 壳。
- 只加 provider、repository、service 抽象。
- 只创建未来会用的模块。
- 只有 happy path，没有拒绝、降级、确认、采纳或 trace 证明。

---

## 4. 小说质量门禁复用

v3 不重新发明小说质量体系。v2 已经定义了小说层质量门禁，v3 只做两件事：

1. 把质量判断接入 Dialogue-first 主链。
2. 分阶段引入，不把完整质量体系塞进首批 slice。

### 4.1 可复用的 v2 质量门目录

| 质量门 | v3 用途 |
|---|---|
| 设定冲突 | 检查草稿是否违反已采纳世界观 |
| 人物逻辑 | 检查角色动机、行为、关系是否可信 |
| 时间线与状态 | 检查事件顺序、伤势、地点、能力状态 |
| 伏笔 | 检查新伏笔、回收、误用 |
| 信息越界 | 检查角色或读者是否过早知道信息 |
| 节奏 | 检查章节推进、情绪密度、信息密度 |
| 爽点 | 检查压抑、铺垫、兑现是否成立 |
| Hook | 检查章节尾继续阅读动力 |
| 战力膨胀 | 检查能力、资源、代价是否失衡 |
| 网文留存 | 检查黄金三章、付费点、连续追读动机 |

来源：`docs/design/quality/31-novel-quality-gates.md`。

### 4.2 v3 首批只接入最小质量证明

首批 v3 slice 不要求完整运行全部小说质量门。首批只要求：

| 场景 | 最小质量证明 |
|---|---|
| VS-00A 自然探索 | 不能把模糊想法强行表单化；候选方向必须可继续讨论 |
| VS-00B 上下文回应 | 不编造当前作品事实；引用上下文要可追溯 |
| VS-02A 创作草稿 | 草稿标为待采纳；来源、上下文和工具结果可追溯 |
| VS-04 采纳边界 | 未经选择和采纳，不写正式作品事实 |
| VS-06 回放 | 解释草稿来源时不重新调用 provider |

完整小说质量门禁应在后续 creative quality slice 中逐步进入，不能抢在 v3 主链稳定前铺开。

### 4.3 质量发现不能直接改状态

复用 v2 的关键原则：

```text
quality finding
→ policy decision
→ warn / retry / confirm / block / adoption review
→ TurnResult / AvailableAction
```

质量发现不能直接：

- 修改草稿。
- 采纳作品事实。
- 关闭 behavior。
- 刷新阅读投影。
- 替作者选择候选。

---

## 5. 人工确认与采纳门禁

v3 继续复用 v2 的作者主导原则：

| 动作 | v3 默认处理 |
|---|---|
| 生成候选方向 | 可以自动，但必须标为候选 |
| 生成角色 / 剧情 / 大纲 / 片段草稿 | 可以自动，但默认待采纳 |
| 写入正式设定 | 必须进入采纳边界 |
| 修改已影响下游的核心设定 | 必须确认或 checkpoint |
| 启动高预算长任务 | 必须确认 |
| 批量采纳或生产写入 | 必须确认、trace、audit |

来源：

- `docs/design/quality/32-human-approval-policy.md`
- `docs/design/foundation/10-security-and-budget.md`
- `docs/design/adr/ADR-0010-state-adoption-boundary-v3.md`

---

## 6. trace / replay 门禁

v3 每条主链都必须能回答：

1. 作者输入是什么。
2. 使用了哪些上下文。
3. 形成了什么 `DialogueFrame`。
4. 是否提出了 `MicroPlan`。
5. 执行裁决是什么。
6. 是否调用了工具。
7. 产生了哪些草稿、候选、等待态或采纳结果。
8. 为什么这些结果可以展示给作者。
9. 回放时是否没有重新调用 provider。

最低要求：

| 对象 | 必须留痕 |
|---|---|
| `DialogueFrame` | frame 类型、目标、依据 |
| `MicroPlan` | 建议动作、风险提示、是否只放行下一步 |
| `OrchestratorDecision` | decision type、first blocking gate、reason |
| `ToolRequest` / `ToolResult` | 工具名、输入摘要、输出摘要、来源 |
| `TentativeArtifactSet` | 草稿来源、上下文引用、待采纳状态 |
| `BehaviorState` | open / close / resolution |
| `AdoptionDecision` | 候选来源、作者动作、采纳结果 |
| `TraceSummaryView` | 作者可见摘要必须脱敏 |
| `ReplayReport` | 开发可见回放不得重调 provider |

来源：

- `docs/design/foundation/09-observability-and-audit.md`
- `docs/design/06-memory-context-and-trace.md`
- `docs/design/adr/ADR-0013-decision-trace-v3.md`
- `docs/design/adr/ADR-0017-replay-report-v3.md`

### 6.1 求证式创作的附加证据门（2026-10-27，VS-00K Proposed）

涉及作品求证的 slice，除上述问题外还必须回答：

1. 初始 Base 实际包含什么，模型何时发现信息缺口并提出查询；Base 已足够时是否允许不探索。
2. 查询实际返回什么 Observation，其来源、权威性、版本、覆盖和结果分类是什么。
3. 哪次后续 provider 请求真实包含了该观察或安全投影；只有工具日志不得判定证据闭环。
4. `used_context_refs` 是否全部属于本次可见 Base refs ∪ 实际观察 refs；未返回是否记 unknown，越界 ref 如何处置。
5. 缺口最终如何结束：继续求证、replan、降级、询问作者或预算耗尽；不得伪装 goal_satisfied。
6. 恢复与 replay 是否从持久观察重建，而非依赖旧 prompt 或重调 provider。

最低新增留痕（由对应 CP 逐步实现，未实现前不得宣称现有场景已覆盖）：

| 对象 | 必须留痕 |
|---|---|
| Requested Observation | model request / query、source refs、work/authority/source revision、coverage、freshness、outcome |
| Evidence Consumption | observation_ref → later provider_call_ref 的输入投影与版本 |
| Evidence Usage | used_context_refs、unbound refs、unknown、对应 provider call 与处置 |
| Preparation / Gap | ready / continue / replan / degrade / ask_author / budget_exhausted 的真实原因与结果 |

来源增加：

- `docs/design/contracts/VS-00K-evidence-seeking-authoring-contract-pack.md`
- `docs/design/acceptance/author/AU-15-evidence-seeking-authoring.md`

---

## 7. 复用 v2 实现经验的验收要求

v3 implementation plan 如果复用或改造 v2 已实现代码，必须额外说明：

| 检查 | 通过标准 |
|---|---|
| 旧 proof 是否仍有效 | 能指出旧测试或旧 slice 证明了什么，不能只说“之前跑通过” |
| v3 语义是否补齐 | 新 proof 覆盖 DialogueFrame、MicroPlan、OrchestratorDecision、DecisionTrace 中相关对象 |
| 旧 Router-first 是否被剥离 | 没有把 Router / intent 当成 v3 第一认知节点 |
| 旧 TurnResult 是否升级 | UI 出口能消费 v3 TurnResultViewModel / TraceSummaryView |
| 旧 tentative / adoption 是否守住 | AI 草稿、ToolResult、candidate 不会直接变成正式事实 |
| 旧代码边界是否仍合规 | 通过 `mix xref` 和 `scripts/arch_check.exs` 验证 |

优先复用的不是旧代码形状，而是旧 slice 的证明习惯：

1. 端到端闭环优先。
2. 每个状态变化都有测试。
3. UI action 回到后端重新校验。
4. tentative 和 adopted 明确分开。
5. trace / audit 不靠普通日志猜。

---

## 8. 实现计划验收模板

每个 v3 implementation plan 的验收段必须包含：

```md
## 验收门禁

### 工程门禁
- [ ] mix compile --warnings-as-errors
- [ ] mix format --check-formatted
- [ ] `mix run --no-start scripts/arch_check.exs` 覆盖完整依赖图和分层边界
- [ ] 根目录运行 mix test 覆盖八 app，记录所用资源与事务边界。实际独立提交另用获批临时库验证。
- [ ] git diff --check 与直接核查现役工程/设计边界

### 前端门禁（若涉及 frontend）
- [ ] cd frontend && pnpm typecheck && pnpm lint && pnpm test && pnpm build
- [ ] 直接核组件、文案、样式、设计追溯和 Tauri-first 约束；真实界面改动按 AGENTS.md 验收

### slice 门禁
- [ ] Contract 已引用 ADR / contract pack / schema
- [ ] Invariant 已指向 00c 全局不变量
- [ ] Boundary 已列出涉及和禁止修改的 app
- [ ] Consumer 是真实消费者
- [ ] Proof 已写成测试或命令

### v3 愿景门禁
- [ ] 作者面对 AI 创作伙伴，不退回 Router-first / slot-first
- [ ] AI 产物默认待采纳
- [ ] 正式作品事实必须经过采纳边界
- [ ] trace / replay 能解释为什么这样做

### 复用门禁
- [ ] 已引用 AGENTS.md / engineering / coding standards
- [ ] 已说明复用了哪些 v2 设计
- [ ] 已说明复用了哪些 v2 已实现 slice / 代码经验
- [ ] 已说明哪些 v2 设计不能直接搬用
```

如果某条命令因为环境无法运行，不能勾选，只能在实现计划或最终汇报里说明阻塞原因。

---

## 9. 自审清单

评审 v3 质量时按以下顺序：

1. **先看最终愿景**：有没有把作者重新放到 AI 创作伙伴面前。
2. **再看 v3 设计**：有没有经过 DialogueFrame、MicroPlan、OrchestratorDecision、TurnResult、DecisionTrace。
3. **再看复用**：有没有复用 v2 的质量、审批、安全、审计经验，以及现有工程脚本。
4. **最后看命令**：有没有真实运行能证明的检查。

如果 1 不成立，即使 4 全绿，也不合格。

如果 4 不成立，即使设计讲得通，也不能宣称实现完成。

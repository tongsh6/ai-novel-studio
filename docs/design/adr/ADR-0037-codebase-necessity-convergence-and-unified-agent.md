# ADR-0037：代码必要性收敛与统一单主 Agent 架构（2026-11-29 ~ 2026-12-07 全程记录）

- **状态**：Accepted（2026-12-07，基于作者 2026-11-29 至 2026-12-07 连续工程裁决与 Wave 1–5 批准实施）
- **取代（Supersedes）**：
  - Gen 1 / Gen 2 多层代理编排与旧协议栈：`ADR-0001`（DialogueFrame）、`ADR-0002`（MicroPlan）、`ADR-0003`（Planner Authority）、`ADR-0004`（OrchestratorDecision）、`ADR-0005`（Execution Gate Order）、`ADR-0006`（Turn Phase/Status）、`ADR-0007`（NextAction）、`ADR-0008`（BehaviorState）、`ADR-0009`（Confirmation Binding）、`ADR-0011`（Toolbox Registry）、`ADR-0012`（Tool Request/Result）、`ADR-0015`（TurnResult ViewModel）、`ADR-0016`（Projection Hint）、`ADR-0022`/`ADR-0023`/`ADR-0025`（多阶段计划与判断协议循环）、`ADR-0031`（旧主链语义收窄）。
  - 独立多轨审计/回放与未证重型业务子系统：`ADR-0013`（DecisionTrace）、`ADR-0014`（Trace Redaction）、`ADR-0017`（Replay Report）、`ADR-0020`（Prose Quality Finding/Revision）、`ADR-0024`（Decision Surface Registry / codegen 漂移体系）、`ADR-0026`（五本账与三态对账）、`ADR-0028`（卷蓝图/开新卷专职协议）、`ADR-0029`（独立正文排版分析）。
- **延续并保留（Retains & Realizes）**：
  - `ADR-0010`（唯一作者采纳门禁 Tentative-First）、`ADR-0018`/`ADR-0034`（业务日志 JSONL 与 `novel_telemetry` 可观测性边界）、`ADR-0019`（采纳状态转换矩阵）、`ADR-0033`/`ADR-0035`（会话级 canonical `AuthoringSessionLog` + `RequestIR` 三 wire 投影与显式有界压缩）、`ADR-0036`（流式 Markdown 展示）。

---

## 1. 背景与前因：为何代码一度膨胀至 63.4 万行

截至 **2026-11-30 绝对峰值（`389c9ce0~1`）**，本仓库不含 `artifacts/` 历史证据与包锁文件的代码/测试/工程契约设施已达 **633,974 行（2,156 个文件）**；若计入设计/任务文档则全仓非 `artifacts/` 文本高达 **836,713 行**。

按「**愿景 → 元原则 → 设计契约 → 实现 → 验收证据**」逐层溯源，失控膨胀来自三个叠加的结构性病因：

1. **外层验收、契约快照与“测试的测试”远大于产品本体（峰值 49.6 万行，占比 78.2%）**
   - 峰值时外层工程/验收/契约设施（`scripts/`、`quality/`、`docs/design/contracts/model-interaction/`、`docs/design/schemas/`、浏览器验收套件、离线评分与双语言 codegen）高达 **322,580 行**，测试代码高达 **173,371 行**，两者合计是产品生产代码（138,023 行）的 **3.6 倍**。
   - 为验证产品而建设的验收 driver、verifier、oracle、fixture 与质量扫描体系自身又长出了第二层/第三层“测试的测试”（递归自测），形成极高维护税。
2. **三代 Agent 架构在同一代码库内叠层堆积，新代落地但旧代未退役**
   - **Gen 1（2026-05 起）**：`DialogueFrame` / `MicroPlan` / `ExecutionOrchestrator` / `GateOrder` / `BehaviorState` / `ContextAssembler` / `Toolbox` / `DecisionTrace` / `LongRunTask`。
   - **Gen 2（2026-07 ~ 10）**：在 Gen 1 外包出 `AgentRunServer`（2,988 行）、`TurnExecutionService`（3,331 行）、`DialoguePlanningService`（2,505 行）、`JudgmentProtocol`（2,139 行）、`AdoptionWorkflow`（2,804 行）、`PendingArtifactWorkflow`（2,513 行），并将单轮请求拆给多路 LLM（主判断 + `CreativeProvider.Real` + `ProseQualityEvaluator` + 叙事复述）。
   - **Gen 3（2026-11 ~ 12）**：引入 Codex 同构的会话级 canonical 历史（`AuthoringSessionLog` + `NovelCommon.RequestIR` 三 wire 投影 + 显式压缩），却仍保留 Gen 1/Gen 2 全套壳层作为上层编排。
3. **研发早期为假想场景提前铺设大批未经证实的独立重型子系统**
   - 在核心长篇写作主链尚未完成真实长书验证前，已提前建设并维护了五本账/三态对账（`Ledger*`/`Reconciliation*`）、设定盘点与工作假定（`FactInventory*`/`Assumption*`）、写前/规划使命与场级执行简述（`ChapterMission*`/`PlanningMission*`/`ProseExecutionBrief*`）、卷蓝图专职协议、独立正文质量评审与排版分析、独立记忆治理后端/页面（`MemoriesController`/`MemoryManagement*`）以及独立多轨审计与 Why/Replay 回放栈。
   - 这些子系统同步把前端 [WorkspaceChat.tsx](../../../frontend/src/components/WorkspaceChat.tsx)（峰值 6,047 行）、[StructurePanel.tsx](../../../frontend/src/components/StructurePanel.tsx)（峰值 2,392 行）和 [copy.ts](../../../frontend/src/lib/copy.ts)（峰值 1,364 行）推成巨型文件。

---

## 2. 治理立规与收敛原则（2026-11-29 ~ 2026-12-06）

面对上述失衡以及 2026-12-05 G6 实模故障暴露出的数据库/测试资源失控，作者陆续确立了四条同级最高工程约束（已固化于 [AGENTS.md](../../../AGENTS.md)）与十条收敛原则：

- **四条最高工程约束**：
  1. **桌面原生优先（2026-11-29 `a06bf51a`）**：正式界面验收以真实 Tauri 窗口为准，不维护重复的全量浏览器验收体系。
  2. **Git 工作树最小化（2026-12-02 `a14cd0f6`）**：默认主工作树开发，未经事前授权不新建工作树，用完即收口。
  3. **数据库与数据最小化（2026-12-05/06 `accde257`）**：仅保留唯一常驻开发库 `priv/ai_novel_studio_dev.db`，任何测试/诊断库须事前授权、用完即连同 WAL/SHM 回收；严禁触碰作者真实数据与历史 `artifacts/`。
  4. **禁止测试的测试 & 禁止过度假设/过度防御 + 代码必要性收敛（2026-12-06 `63c83f27` / `accde257`）**：删除递归元测试；未能说明当前必要性的代码资产默认退役，举证责任在保留方。
- **十条执行原则**：从外到里（工程设施 → 验收 → 产品测试 → 产品实现）、从大到小（优先裁撤整个机制族）、从消费者到提供者、从机制到实现、超级激进、保留方举证、禁止过度假设、禁止过度防御、禁止测试的测试、不留历史包袱。
- **分析顺序**：`愿景 → 元原则 → 设计契约 → 实现 → 验收证据`。

---

## 3. 全程规模演变（可复现 Git 节点实测）

> 统计口径（`git ls-tree` + `git cat-file --batch` 直接实测，排除 `artifacts/` 历史证据与 `pnpm-lock.yaml`/`Cargo.lock`/`mix.lock`/二进制资产）：
> - **Code+T+I**：`apps/` + `frontend/src/` + `frontend/src-tauri/` + `scripts/` + `config/` + `quality/` + `docs/design/contracts/` + `docs/design/schemas/` + `tools/` 中的代码、测试与契约/配置/迁移文件。
> - **Prod**：`apps/*/lib/*.ex` + `frontend/src/` 非测试文件 + `frontend/src-tauri/src/*.rs`。
> - **Test**：`apps/*/test/*` + `frontend/src/` 测试与夹具文件。
> - **Inf/Acc**：外层脚本、验收资产、配置、SQLite migrations、契约快照与 schema 定义。
> - **AllNonArt**：全仓除 `artifacts/`、锁文件与二进制外的所有跟踪文本行（含全部设计文档/ADR/tasks）。

| 节点 Commit | 日期 | 文件数 | Code+T+I（行） | Prod（行） | Test（行） | Inf/Acc（行） | AllNonArt（行） | 阶段说明 |
|---|---|---:|---:|---:|---:|---:|---:|---|
| `389c9ce0~1` | 2026-11-30 | 2,156 | **633,974** | 138,023 | 173,371 | 322,580 | **836,713** | 绝对峰值（清理空壳与浏览器验收前） |
| `2c34c706` | 2026-11-30 | 1,895 | 605,116 | 138,014 | 171,381 | 295,721 | 715,128 | 序幕 1：移除整套浏览器验收体系（-119,831 行） |
| `d51dab73` | 2026-11-30 | 1,887 | 604,118 | 136,884 | 171,467 | 295,767 | 714,149 | 序幕 1 续：移除前端浏览器兼容分支与独立记忆页 |
| `4476f23e` | 2026-12-04 | 1,886 | 608,170 | 132,055 | 174,529 | 301,586 | 718,440 | 序幕 2：各专职执行链向主 Agent 初收口 |
| `1a294f28` | 2026-12-05 | 1,890 | **611,082** | 133,414 | 176,226 | 301,442 | 721,535 | B94 实施基线（系统性 5 轮大收敛起点） |
| `1a4f2417` | 2026-12-06 | 1,731 | 529,420 | 134,100 | 171,149 | 224,171 | 639,803 | 第 1 轮：数据库生命周期收口 + 退役递归测试 |
| `d48af6ad` | 2026-12-06 | 1,439 | 435,264 | 133,375 | 170,859 | 131,030 | 544,466 | 第 2 轮：退役黄金契约、离线评分与 v2 兼容 |
| `85e60040` | 2026-12-06 | 804 | 238,135 | 132,656 | 70,568 | 34,911 | 343,550 | 第 3 轮：退役验收驱动/质量运行体系 + 前后端测试收敛 |
| `92f1132a` | 2026-12-07 | 767 | **228,709** | 125,802 | 68,023 | 34,884 | 334,258 | 第 4 轮：产品内层初刀（旧纪元/child-run/门禁收敛） |
| `6ca95232` | 2026-12-07 | 667 | 203,866 | 125,093 | 68,023 | 10,750 | 308,824 | 第 5 轮 Wave 1：退役静态契约快照与双端 codegen |
| `e16f0584` | 2026-12-07 | 369 | 79,151 | 49,166 | 19,228 | 10,757 | 184,065 | 第 5 轮 Wave 2–3：退役未证业务/审计 + 单主 Agent 重构 |
| `b8bcd659` | 2026-12-07 | 342 | 60,457 | 35,104 | 14,596 | 10,757 | 165,371 | 第 5 轮 Wave 4：前端工作台与档案面板解臃 |
| `ace966e8` | 2026-12-07 | **342** | **60,451** | **35,105** | **14,596** | **10,750** | **165,294** | 第 5 轮 Wave 5 + Channel ref 修复（当前最终态） |

**累计净结果（对比 `389c9ce0~1` 峰值）**：
- `Code+T+I`：**633,974 → 60,451 行（-573,523 行，-90.5%）**，文件数 **2,156 → 342（-84.1%）**。
- `Prod`：**138,023 → 35,105 行（-74.6%）**；`Test`：**173,371 → 14,596 行（-91.6%）**；`Inf/Acc`：**322,580 → 10,750 行（-96.7%）**。
- `AllNonArt`：**836,713 → 165,294 行（-671,419 行，-80.2%）**。

---

## 4. 全程演变过程详录

### 序幕（2026-11-29 ~ 2026-12-04，`389c9ce0` → `4476f23e`）：单轨桌面化与专职链初收口
- **动作**：移除空壳应用与过时脚手架（`389c9ce0`）、整批移除浏览器验收体系（`2c34c706`，332 文件 **-119,831 行**）与前端浏览器兼容分支/独立记忆页（`d51dab73`）；随后把普通档案查询、质量发现修订、世界设定、角色演化、大纲、正文、独立计划执行器等专职链陆续并入主 Agent 链路（`6fbda7de`、`207f6d5a`、`f462dcff`、`b9b5c79c`、`1bfce190`、`f772629f`、`e45ad1d6`、`4476f23e`）。
- **局限**：由于旧底座（Gen1/Gen2 编排栈、外层验收与递归测试、黄金契约、未证重型业务子系统）仍完整保留，加上同期 B94 有界上下文实现增量，整体 `Code+T+I` 于 2026-12-05 反弹回 **611,082 行**。

### 第 1 轮（2026-12-06，`accde257` → `1a4f2417`）：立规、数据库收口与退役递归测试
- **关键提交**：`accde257`（确立数据库最小化与适度验证原则）、`84671597`（分离提交门禁与有状态验收）、`dc1e6262`（统一数据库资源与工程生命周期）、`63c83f27`（退役递归测试并收敛质量门禁，188 文件 **-81,619 行**）。
- **结果**：`Code+T+I` 从 611,082 降至 **529,420 行**（-81,662 行），首次切断“测试的测试”自我繁殖。

### 第 2 轮（2026-12-06，`08ec90a0` → `d48af6ad`）：退役黄金契约、离线评分与旧协议兼容
- **关键提交**：`08ec90a0`（退役 ExCoveralls）、`e54e38b8`（退役 TurnResult v2 枚举兼容与 schema 漂移体系，-1,683 行）、`00f7f8d9`（退役模型交互黄金契约与离线校验体系，222 文件 **-74,846 行**）、`8fa406a2`（退役 FTS spike）、`d48af6ad`（退役离线评分与批量验收入口，126 文件 **-19,325 行**）。
- **结果**：`Code+T+I` 从 529,420 降至 **435,264 行**（-94,156 行）。

### 第 3 轮（2026-12-06，`a9d63a58` → `85e60040`）：退役验收驱动/质量运行体系并收敛前后端冗余测试
- **关键提交**：`a713b7cb`（后端测试收敛至现役义务，273 文件 **-91,319 行**）、`59e10491`（前端测试收敛至独立行为判据，39 文件 **-7,214 行**）、`2103d862`（退役验收驱动与质量运行体系资产，301 文件 **-98,396 行**）、`c48d706d`（收敛 CI 与本地门禁）、`85e60040`（同步台账与锚点）。
- **结果**：`Code+T+I` 从 435,264 骤降至 **238,135 行**（**-197,129 行**），外层验收/质量运行体系基本清空，但生产代码仍有 **132,656 行**。

### 第 4 轮（2026-12-06 ~ 12-07，`b2bc8922` → `92f1132a`）：产品内层第一刀（旧纪元与局部机制清理）
- **关键提交**：`b2bc8922`（退役测试注入分流，产品恒用真实持久化）、`c66fd26d`（退役旧 Replay 族）、`d23d888b`（退役旧执行纪元 domain 实体）、`070a9d06`（退役 CreativeProvider 与 ToolAdapterRegistry）、`a1d9a3be`（门禁收敛为 5 道真实运行门禁并退役计划纪元边界）、`317819df`（退役 TaskRunner）、`dbdf7766`（退役 text_analysis 与 character_roster）、`c0ed28c1` + `9dbfcba5`（确认统一走短事务并退役 child-run 交接、暂停/恢复与预算步裁决，-5,953 行）。
- **结果**：`Code+T+I` 降至 **228,709 行**（Prod 125,802 行）。此时作者再次审视全局，指出“**二十多万行代码仍然不正常**”，决定按「愿景 → 元原则 → 设计契约 → 实现 → 验收证据」彻底清拆三代叠层与未证重型业务子系统。

### 第 5 轮（2026-12-07，`6ca95232` → `ace966e8`，Wave 1–5）：架构彻底收敛为统一单主 Agent
经作者明确拍板（批准 Wave 1–5 全量推进、默认退役全部未证重型业务/审计子系统、授权单一临时隔离测试库 `/tmp/ai_novel_studio_reduce_test.db` 用完即回收），分 5 波原子落地：

- **Wave 1（`6ca95232`，-25,434 净行）**：退役 `docs/design/contracts/model-interaction/`（21,860 行，0 代码消费者）、`docs/design/schemas/`（2,366 行）、Mix/Node 双端 codegen 管线及 `frontend/src/generated/`（32 文件），改为极简手写边界（`enums.ex`、`schemas.ts`、`displayNames.ts`）。
- **Wave 2–3（`e16f0584`，349 文件，-124,759 净行）**：
  - 彻底退役五本账/三态对账、设定盘点/工作假定、写前/规划使命、场级执行简述、独立正文质量评审与排版分析、治理记忆管理、独立多轨审计与 Why/Replay/LongRunTask，以及 Gen1/Gen2 全部多层代理编排模块（`apps/novel_application/lib` 由 120 文件 50,866 行收敛至 14 文件 3,198 行）。
  - 以统一单主 Agent 原生循环替代：`AuthoringAgent` + `AgentTools`（只读探索 `read_archive`/`read_chapter`/`search_prose` + 暂定提案 `propose_*`/`register_author_content` + `ask_author`，严禁向模型暴露任何写 canon 工具）+ `SessionHistory`（直接复用 `NovelCommon.RequestIR` 三 wire 投影与显式有界压缩）+ `AdoptionService`（唯一原子采纳门禁）+ 异步失败容忍的 `ChapterSummaryMaintenance`。
  - 完整保留多供应商/SSE 传输层（`NovelAgent.Provider.Gateway` 及其全部适配器）、`NovelTelemetry` JSONL 日志与全部 44 个既有 SQLite migrations。
- **Wave 4（`b8bcd659`，42 文件，-18,694 净行）**：删除 28 个已退役前端模块与冗余测试；将 `WorkspaceChat.tsx`（6,047→614 行）、`StructurePanel.tsx`（2,392→264 行）、`UICards.tsx`（591→175 行）、`copy.ts`（1,364→120 行）、`socket.ts`、`sessions.ts` 同步解臃。
- **Wave 5 + 修复（`ac17dc74`、`ace966e8`）**：清理 `scripts/arch_check.exs` 废弃标记与多余测试依赖、修正 `StructurePanel` 订阅 store channel 消除 render 期 ref 访问、同步 [00f-capability-atlas.md](../00f-capability-atlas.md) 与 [NEXT.md](../../../tasks/NEXT.md)。

---

## 5. 收敛后的唯一核心产品边界

| 能力域 | 保留的权威实现 | 严格不变量 |
|---|---|---|
| 统一主 Agent 循环 | `NovelApplication.AuthoringAgent`、`AgentTools`、`SessionHistory`、`NovelCommon.RequestIR` | 单主 Agent 原生工具循环；上下文仅默认供给最小可信底座，其余按需只读探索 |
| 唯一采纳门禁 | `NovelApplication.AdoptionService`、`NovelPersistence.AdoptionRepository`、`InteractionRepo` | 模型无任何写 canon 工具；仅作者 `accept`/`edit_then_accept` 经原子事务入库，`discard` 零写入 |
| 按需只读探索与检索 | `WorkArchiveService`、`WorkArchiveRepo`、`ReadingProjectionService`、`ProseSearchRepo` | 强制 `work_id` 隔离；只读已采纳作品事实 |
| 章摘要维护 | `ChapterSummaryMaintenance`、`ChapterSummaryRepo` | 正文采纳后异步触发、失败容忍，遵循 `AdoptionStatus` 转换矩阵 |
| 阅读与导出 | `ReadingMode.tsx`、`ExportService`、`NovelDomain.ExportDocument` | 仅暴露已采纳正文，未采纳草稿永不进入阅读与导出 |
| 作品/会话/模型网关 | `WorkService`、`WorkSessionService`、`NovelAgent.Provider.Gateway`、`NovelTelemetry`、Tauri 桌面外壳 | 44 个 SQLite migration 与既有作者数据库 100% 兼容 |

---

## 6. enforced_by 与 enforcement_gaps（验证基线与诚实边界）

### enforced_by（机制层已验证，2026-12-07）
- 后端：`mix compile --warnings-as-errors`（0 警告）、`mix format --check-formatted`（通过）、`mix xref graph --format cycles --label compile-connected --fail-above 0`（0 循环）、`mix run --no-start scripts/arch_check.exs`（通过）、8 个 umbrella app 测试 **409/409 通过**。
- 前端：`tsc -b --noEmit`（0 错误）、`eslint .`（0 错误 0 警告）、`vitest run`（**11 文件 80/80 通过**）、`vite build`（成功构建）。
- 资源与数据保护：授权临时测试库 `/tmp/ai_novel_studio_reduce_test.db` 及同源 WAL/SHM 已回收清零；常驻开发库 `priv/ai_novel_studio_dev.db` 与 `artifacts/` 历史证据原样未动；仅存在主工作树。

### enforcement_gaps（尚未验证，不以机制层代签）
1. **真实 Tauri 桌面窗口与 UI 截图验收**：收敛后的 [WorkspaceChat.tsx](../../../frontend/src/components/WorkspaceChat.tsx)、[StructurePanel.tsx](../../../frontend/src/components/StructurePanel.tsx)、[UICards.tsx](../../../frontend/src/components/UICards.tsx) 与 sidecar 打包（`pnpm tauri build`）尚未在真实 Tauri 原生窗口中运行取证与截图交付。
2. **真实模型（LLM）端到端行为验收**：收敛后的统一单主 Agent 原生工具循环、按需探索、采纳后章摘要维护与会话压缩尚未在真实模型（本地 Splash/LM Studio 或云端供应商）上重新定锚验证；原 B87/R19 等历史验收结论不代签收敛后架构。

## 7. 2026-12-23 前向裁决：五本账及自动对账暂时退役

作者确认：五本账与自动对账是暂时退役的能力，以后按实际创作需要决定是否启用。历史 ADR-0026、VS-00F 的设计依据及真实 75 章创作反例保留；不得把未启用等同于长篇连续性问题已解决，也不要求当前恢复旧表写入、旧自动维护或独立 Agent 编排。现行正文、人物、伏笔、作者取舍、章工作设计与作品审阅机制优先复用；需要恢复时从真实缺口与整体架构重新核定，旧实现仅作为参考，不构成兼容承诺。`ledger_entries`、`reconciliation_reports` 暂不纳入本次物理退役范围。

**同日 20:48–20:53 最新裁决。** 作者明确研发阶段 Dev/Stage 可删除重建；不为历史数据库形态维持兼容。已退役实现不代表未来不再启用能力，尤其 Memory。以 [实现态能力图谱 §4](../00f-capability-atlas.md#4-2026-12-23-现役职责与暂退能力) 维护当前责任、暂退能力与恢复条件；未来功能从届时实际缺口和现架构审查复用，不预留废弃接口、枚举、空表或测试。先完成现行实现和活跃入口文档收敛，然后统一干净 schema 基线，包含五本账、自动对账及其他暂退实体不进入当前新库。旧表及真实历史的数据实际处置与本机资源重建另核归属、保护作者原件并取得明确执行授权；不以当前代码改动启动自动迁移。此裁决替代本节前段关于暂留历史表作为未来结构的理解，不否认原能力设计价值。

**同日 21:26 现役数据库基线实现。** 50条历史迁移由 Git 留存，当前唯一 `20261223000002` 初始化空库，16个 Ecto 实体与 FTS/水位（18张业务逻辑表），保留现役位置约束、同书外键、原件与正式版本。canonical、RequestIR 及 Interaction 统一 `work_id`，不再保留双作品身份；日志按真实 work/session/turn/run/provider call 归属。旧16表不进入新库，包括暂退五本账、自动对账、旧记忆引用、决策与执行追踪。未来能力依据仍保留。空库建成、非空拒绝不改变结构、691项回归及限域原生交互验证通过，真实 Dev/Stage 未动。见[任务记录](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#p1-clean-schema-20261223)。

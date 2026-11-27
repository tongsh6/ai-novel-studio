# B87 · Issue #4 模型交互体系系统性重构：实施总计划与唯一任务状态源

> **补充评审输入（不改变任务状态）**：[完整 JSON 协议候选包](../../docs/design/contracts/model-interaction/README.md) 已按现有 SSOT 目录归档；Schema、合成正反例、字段/状态说明和离线验证互相可达。它保持源基线 `f13ff640`，与 `04492ea3` 的增量差异见 [归档说明](../../docs/design/contracts/model-interaction/integration-notes.md)。R00/R07/R08 先对账，不将离线 PASS 当作本任务任何批次完成。

**状态**：**doing / NOT PASS（2026-11-26，R17 已签收；验收样本资格纠正）**。B87 保留 **R00–R08、R17–R19**，原 R09–R16 转 B89 并继续 deferred。R00–R07、R17 各自原范围已签收；按作者最新 §38 裁决，错误作品基础上的原三轮只作模型交互结构诊断，不再是任何批次的业务验收、签收或复验前置；R08 按独立有效场景核定 T1/N4 等真实缺口，不盲目刷样本。R17 原 WR01 终局及当前安全回归缺证已闭合。最新调度 **R08 受影响回验 → R18 → R19**；B91 剩余 CP2/CP3 与本次独立 UI 投影观察由其原 owner 承接，不设整项隐性前置。不降低各批 DoD，旧失败、缺证和撤回历史保留。B87 / Issue #4 尚未完成。

| 批次 | 当前核定 | 已成立的交付 / 尚缺内容 | 依据 |
|---|---|---|---|
| R00 事实与契约审计 | **PASS** | 审计与归属完成；不外推为生产实现或全仓 CI 通过 | §9.6 |
| R01 可靠测量基线 | **PASS** | 测量基线与本批工程完成；旧模型失败、未采集项保留 | §11.21 |
| R02 事实与原话投影 | **应用范围 PASS** | 来源事实到请求与页面的链路成立；不代签独立业务语义 | §13.10 |
| R03 Checkpoint 与恢复 | **应用范围 PASS** | 当前覆盖、来源与恢复消费者完成；旧实模 partial / 未执行轮次保留 | §14.48–§14.52 |
| R04 唯一 Scope 与三 wire | **应用范围 PASS** | 应用契约签收；旧原生 FAIL 与未观测项仍在原件 | §15.6 |
| R05 最小可信 Base 与探索 | **应用范围 PASS** | 应用目标已签收；F1 原生 binding 和工程收尾原件已核终态成功，不增加实模样本 | §16.39、§21.1 |
| R06 作者可见表达 | **原范围 PASS** | C9 实模原 DoD 通过；WR01 真实语义/来源与当前未知类别整卡显示、恢复共同闭合；最终测试源 det06 14/14、同源完整 F0-04 通过。旧实模失败不回签，最终文档身份与交付按 §27.9 收口 | §27.8–§27.9；原失败与裁决见 §17、§24–§27.7 |
| R07 真实工具与接收闭环 | **原范围 PASS** | 同源五场、真实取消标题与连续拒收终局独审、原 scope 完整工程门禁通过；最终文档身份与交付按 §22.11 收口 | §22.11；原失败及撤回见 §18、§22.1–§22.10 |
| R08 目标、范围与来源语义 | **doing / NOT PASS；按有效独立场景核定** | §38 移除原三轮验收依赖；T1 同名错选及派生设计写入、N4 适用机械 60/60 但事实语义缺口仍待裁决。先核实际对象授权/来源边界；正文契约问题仅按独立有效证据定责，不因原三轮失败强制改协议 | §38、§37、§28–§34、§36.4；历史证据 §19.45–§19.51、§21.2–§21.3、§23 |
| R17 旧协议与重复真源清理 | **原范围 PASS** | CP1/CP2/CP3 已验成果、现役清理与三 wire/恢复/安全回归保持；WR01 本次真实终局 14/14、13/13 请求角色边界及物理资源结算、完整工程绑定通过；旧失败原件保留，不代签 R08 或 B91 UI 投影观察 | §35–§36.4 |
| R18 长篇创作全链回归 | **未开始；前置未满足** | 等 R02–R08 与 R17 各自验收完成；负责专业创作质量回归 | §20.2、§34、§36 |
| R19 最终 A/B 与关闭 | **未开始；前置未满足** | 等 R00–R08、R17/R18 PASS；以独立有效作品/场景完成真实模型、Tauri、三 wire 与最终质量验收 | §20.2、§34、§36 |

以上是 **9 / 12 批已有各自范围签收**的盘点，仅表示批次数量，不换算成工作量完成百分比。旧失败与缺证沿各自原件保留，不以当前签收重写历史。

- **当前范围与排期（2026-11-26）**：B87 仅保留 **R00–R08、R17–R19**；原 R09–R16 的任务卡与后续验收转入 [B89](B89-author-controlled-execution.md)，继续遵守作者暂停指令。范围以 §20 为准，最新调度以 §36 与 §38 覆盖 §4、§20.2、§34 中旧前置和不适格样本要求；下述旧排期、§1 重排背景及各历史批次记录按当时事实保留。

- **历史排期（2026-11-14）**：作者决定 B84 退出当前任务队列，B87 提为 [NEXT](../NEXT.md) 当前任务；R01 测量实现质量门与最终提交优先收口，随后按原依赖推进 R02–R19。调度变化不改变 R00–R19 的验收范围或证据状态。

- 目标分支：`develop/dialogue-based-novel-workbench`；执行时以最新 HEAD 为准，不使用 2026-11-11 的旧日志推断现状。
- 关联：[Issue #4](https://github.com/tongsh6/ai-novel-studio/issues/4) / [VS-00M 唯一增量架构契约](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md)（Proposed 重审稿）/[VS-00L](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)（Frozen）/[ADR-0035](../../docs/design/adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md)（Accepted）。
- 本文件是 **B87 保留范围的唯一执行状态真源**；[批次 README](B87-model-interaction-request-projection/README.md) 定统一执行门禁，各 `Rxx.md` 只给该会话的目标/范围/验收，不登记独立进度。索引/NEXT 只导航。
- 作者 2026-11-13 最初授予**设计与任务文档调整**权限，原则为：**未上线、无历史兼容、彻底重构保持 clean、所有新实体/设计先查重、践行 SOLID/DRY/KISS/YAGNI/SoC 等原则**。当时仅文档落地，**不等于当时已授权并执行生产代码/数据库修改**；本次后续授权见下条。
- **后续授权（同日，本次 goal）**：作者授权高质量推进 NEXT，要求先整体审查设计再实现，并明确使用 dsh-worker。此前“仅文档”的授权记录保留为历史事实；现在可按任务契约推进实现，但不据此把 Proposed 方案、自动采纳产品语义或未运行验收记成 Accepted/PASS。当时先完成禁止生产修改的 R00；当前实施批次以本文件状态与 §13 为准。
- **实模资源授权（同日，本会话）**：作者明确“授权使用 splash”。B87 后继按固定预注册使用 Splash 做实模基线/回归/真实页面；无需重复申请同一供应商使用权限。授权不等于预注册、实际运行或 PASS，也不允许更换样本、修改分母或覆盖失败证据。

## 1. 为什么重排

旧 R00–R10 有三项结构性问题：
1. 旧 R10 把已存在的能力注册表、风险基线、确认门、采纳边界当作一个全新“授权层”去重造，且合并风险分级、模式、数据存储、确认、自动采纳，无法在一次编码会话完整自证；
2. 旧 R09 提前做“最终发布判定”，新 R10 仍会随后改变执行/采纳权限，导致验收对最危险的后续变更**未覆盖**；
3. 旧 B86 与 B87 同时声称负责“结构化模型材料与作者可见字段”，双状态源风险；B81 已 done 的机制/G6 在旧计划仍被当作“未实现前置”，状态漂移。

本次方案是**完整重构目标 + 单会话可交付的小闭环 + 系统级最终全量验收**，并非接受原有实现问题或用“兼容历史”降低架构要求。

## 2. 全局硬红线与实现裁决

### 2.1 产品/架构不可妥协

- Dialogue-first / Agent-native，不退回关键词 Router-first；模型有自主求证职责，APP 是可信事实与执行门禁提供者。
- **唯一 Canonical**：会话 Transcript + AgentRun 段；**唯一 Request IR**：`NovelCommon.RequestIR`；三 wire 共享来源；不建“业务请求+IR”双主模型，不建第二 Run、第二 Workflow。
- 当前事实、作者要求、模型推断、真实 Observation、真正执行结果各有唯一来源；未读/过期/不完整必须如实传递。
- 提示词与工具 Schema、能力 effect、授权结果、采纳回执不得靠字符串重复定义权威规则；保留必要静态 System 规则和缓存顺序。
- 作者可见模型叙事字节绑定真实 Provider 输出（I1/N-NARR），系统状态另有系统来源；内部 ref 不泄漏。
- **越权/跨作品先拒绝；现有作者确认、采纳权威、对象/版本/预算与真实事务检查保留**，不可直接用模型建议/“提示用户已同意”写 canon。新增 critical 模式策略、full 委托与自动采纳由 B89 实施和验收；转出不放行现有路径的越权或错误写入。
- Writer 必要正文/章计划/文风/目标段不能为了缩 Token 被截断。正确性、文学质量、作者负担优先于成本。
- **未发布：零产品历史兼容承诺**。消费者迁移后同步删除旧 API、字段、代码、无消费者测试、adapter、冗余配置/Prompt，不留双轨或“暂且 fallback”；但不授权随意删除作者实际创作数据/原始质量证据。

### 2.2 新实体“先证明不存在”门禁（对**每一批**强制）

每个新增 `module/struct/DB table/column/tool/API/route/event/schema/policy/config/ContextBlock/checkpoint`，必须在该批开工报告列出：

| 项 | 证明要求 |
|---|---|
| 用户场景与首个真实消费者 | 不得只写“未来扩展性” |
| 全仓现有等价物 | 按符号/路径、调用者、字段与当前存储事实核查；尤其检索相关已退役设计 |
| 替代方案 | `reuse / refactor-and-retire / truly-new / reject` 四选一，解释为何现存不能胜任 |
| 与其他实体职责重叠 | 若发现双重真源，**先合并/退役**，不能继续增第三套 |
| 新对象的完整生命周期 | 创建、版本、身份、授权、并发、撤销/删除、失败、追溯、消费者、测试和最终退役旧入口 |
| 决策证据 | 可定位到代码和 Accepted/Frozen 契约；不得靠模型推测“不存在” |

**默认是收敛现役模块、严格重构并删除旧消费者**。允许在确有需求时新建必要实体（例如经审计证明现有持久结构无法表示可撤销委托），但绝不允许为图方便新增。

### 2.3 设计七原则的代码审查应用

- **SRP/SoC**：Request IR/会话历史、Context 派生、Provider wire、权限/风险、采纳事务、作者可见分别独立变更原因；不建包办一切的 Manager。
- **OCP/LSP**：从现有注册表扩展能力；Provider behaviour 行为语义一致；**不要用 OCP 为禁止改已测代码找借口**，修错误必须重构真实归属。
- **ISP/LoD**：判断/写作消费者只拿必要材料，Web/Provider 不越过直接契约读持久化或裁决作品。
- **DIP/CRP**：遵守 Umbrella 单向依赖，使用 Elixir 组合/behaviour 和纯函数，不造继承式抽象。
- **DRY/KISS/YAGNI**：唯一 Schema/风险/效果/错误真源；拒绝没有消费者的新规则引擎、跨 app 适配层、抽象仓库。

## 3. 已确认的现存实体审查结论（2026-11-13 设计阶段）

| 需求 | 已存在的实际模块（需每批复核 HEAD） | 架构裁决 |
|---|---|---|
| 会话与请求证据 | `AuthoringSessionHistory`、`AuthoringTranscript`、`AuthoringCheckpoint`、`AuthoringSessionLog`、`NovelCommon.RequestIR` | 复用/必要时**重构现役**；不建 ModelInteraction 持久模型 |
| 压缩/请求派生 | `TranscriptCompaction`、`RequestIR.Compaction`、`JudgmentProtocol`、`RequestIR.Projection` | 复用；纯对话/旧 Scope 的合法覆盖先核 Frozen |
| 业务 Context/专业 Writer | `ContextAssembler`、`DialogueContext`、`AuthoringTaskBuilder`、专业创作 flows | 重构当前请求组装；保留按需探索与正文基线 |
| 工具/能力 | `NovelCommon.CapabilityRegistry`、`NovelApplication.CapabilityRegistry`、`CapabilityRegistryEntry`、`JudgmentToolContract` | 消除重叠描述；动态 allowed/authorized 基于真实 run |
| 风险/确认/采纳 | `CapabilityRegistryEntry.risk_class`、`MicroPlan.risk_hint`、`GateOrder`、`ExecutionOrchestrator`、`ConfirmationBinding`、`AuthorActionConfirmation/Admission`、`ApprovalAudit`、`AdoptionWorkflow`、`AuthorActionReceiptRepo` | **先核各层责任与实际事务/持久化**，不凭空另建 RiskEngine、ApprovalRecord 或 AutoAdoptionService |
| 叙事与可见来源 | `AgentNarrativeSource`、`NovelCommon.AuthorVisible.Text`、`TurnResultBuilder` | 输入结构化 + 校验/有界模型纠错，不可应用改写模型字节 |
| 授权模式、可撤销委托 | `AgentRun.authority_scope`、`AgentRunPolicy`、作品/会话配置与现有 Receipt/Trace 仅为已知候选 | **尚需 B89 A03/A06（原 R11/R14）的精确存储/消费者审计**；不是“已经支持完整授权生命周期” |
| 只读能力目录查询 | 注册表与现有探索工具存在，但专用 `capability_lookup` 未证实有生产消费者 | 先评估复用既有探索；无需求不造第八个工具 |

查重范围包括：已运行代码、当前测试、`docs/design/00f-capability-atlas.md`、`00c`、现有 ADR/Contract、已退役代码迹象；**索引存在不证明功能完整**。严禁只凭文档“已有”或“没有”作为裁决。

## 4. 改造主线与批次依赖

**当前范围：R00–R08、R17–R19，共 12 批；保留原编号。** 原 R09–R16 已整体转入 B89，B87 不再以这些新功能完成作为退出前置。

| 阶段 | 批次与依赖 | 完成结果 |
|---|---|---|
| 审计与基线 | R00 → R01 | 核实现役事实、契约与真实成本基线 |
| 请求、上下文与工具基础 | R02–R07 按原卡；R08 计划内机制已交付，语义验收暂挂 | 结构化事实/来源、Scope/恢复、三 wire、按需取证、作者出口、工具闭环与语义判界；不以实施代签 R08 |
| 清理 | R17：R02–R07 已签、R08 相关消费者迁移及职责已明确、现役保护不退化；不等 R08 完整语义 PASS | 仅清理 B87 保留范围触及的旧入口、重复规则和双轨；本批独立完成其 DoD |
| 运行依赖核定与语义回验 | §36：R17 已验成果冻结后提前 B91 CP0，确证运行依赖由 B91 独立闭环；再补 R17 缺项并独立签收，随后 R08 回验 | 按源码和证据确定依赖、冻结有限实模回验；R17/R08 独立有效场景及核心边界按 §38 核定，B91 不设整项普遍前置 |
| 专业创作回归 | R18：R02–R08、R17 各自验收完成 | 长篇材料、创作/修订质量与现有作者采纳不退化 |
| 最终验收 | R19：R00–R08、R17、R18 各自 PASS | 同一有效基线的真实模型、Tauri、三 wire、安全与质量总验 |

R05 与 R06 允许在不同工作树、**无同文件冲突**时按已通过前置并行；其它依赖按实际改动路径审查。既有独立调度与未通过项按原记录保留，不能因转出 8 批而把 R06/R07/R08 记为 PASS。任何历史 checkpoint、B71/B81 G6/C9 等失效证据不得作为当前 HEAD 成功证明。

### 4.1 独立批次导航（每批只开一个 AI 编码会话）

| 编号 | 唯一完成结果 | 独立执行任务卡 | 首个真实消费者/证明 |
|---|---|---|---|
| R00 | 完整架构/新实体存在性审计、冻结冲突与决策 | [R00](B87-model-interaction-request-projection/R00.md) | 可定位的符号/调用关系和裁决记录 |
| R01 | 原始请求成本、缓存、前缀和质量可复现基线 | [R01](B87-model-interaction-request-projection/R01.md) | 真实 Provider JSONL 与可重算报告 |
| R02 | 基于现役 RequestIR 的结构化 Scope/事实/来源 | [R02](B87-model-interaction-request-projection/R02.md) | 判断请求的真实投影，不能有伪作者/观察 |
| R03 | 纯讨论/旧 Scope 的**显式**覆盖、Checkpoint 与恢复 | [R03](B87-model-interaction-request-projection/R03.md) | Canonical、Replay、三 wire |
| R04 | 当前有效 Scope + 真实历史的无重复 Provider 视图 | [R04](B87-model-interaction-request-projection/R04.md) | 连续 3/10/20 轮多 wire |
| R05 | 最小可信 Base + 按需只读取证与专业写作材料 | [R05](B87-model-interaction-request-projection/R05.md) | Judgment → Explore → Writer |
| R06 | B86 C9 内部标识模型输入/输出/作者出口全闭环 | [R06](B87-model-interaction-request-projection/R06.md) | 真实 Tauri 页面 + 原生模型字节 |
| R07 | Tool call、refs、effect、response 与系统执行各归其位 | [R07](B87-model-interaction-request-projection/R07.md) | Judgment → Validation → Gate → Replay |
| R08 | 事实问答、讨论、纠错、执行的 Agent 语义可靠 | [R08](B87-model-interaction-request-projection/R08.md) | 有效独立作品与原语义矩阵的真实正反例（§38） |
| R17 | 删除迁移完成的旧拼串/重复事实源/兼容胶水 | [R17](B87-model-interaction-request-projection/R17.md) | 静态扫描/依赖/零消费者 |
| R18 | 专业创作、修订、质量、采纳、不泄漏回归 | [R18](B87-model-interaction-request-projection/R18.md) | 真实作者创作链、整章材料 |
| R19 | **B87 保留范围全部变更后的**最终实模/Tauri A/B 与发布门禁 | [R19](B87-model-interaction-request-projection/R19.md) | 真实模型 + 三 wire + 全矩阵 |

> B87 的 R00–R08、R17–R19 是**独立验收单元**，不是“一轮只写 Helper、下一轮再补测试”的横向拆包。每个改动作者体验的批次都必须在真实产品入口证明闭环。R00/R01 属事实与验收基线，可作为文档/测试类完成，其完成**不代表**功能最终完成。

**转出导航**：原 R09/R10/R11/R12/R13/R14/R15/R16 分别对应 [B89 A01–A08](B89-author-controlled-execution.md#3-批次映射与真实前置)。原八张卡已迁出本目录；Git 历史保留来源，B89 单独维护状态与最终集成验收。

### 4.2 外部依赖与非本 Issue 的责任

| 关联 | 已验证状态 / 责任 |
|---|---|
| B71 | 目前 `doing`；已存在 IR/三 wire 机制；G3/G5、供应商实模等应沿原任务承接；**不得为 B87 改写 B71 的验收口径** |
| B81 | 目前 `done`（部分历史 C9 由 B86 转交），已有跨 run 会话 Canonical/Checkpoint/Replay；**R03 只处理 B81 没解决的新 Scope 重复语义** |
| B86 | 原 C9 领域缺口、历史失败反例与目标**完整承接至 B87 R06**；旧文档标 `superseded`，不是标 `done`；同一开放后果只认 B87 |
| B85 | “模型上下文窗口用户设置 UI”独立任务，编号保持；本任务不得误覆盖其配置 UI |
| B89 | 原 R09–R16 的能力目录/风险/模式/设置/确认/委托/自动采纳/Smart 独立承接；需要 B87 已交付的实际接口时核实其证据，但 B87 不反向等待 B89。B89 的新增路径清理和全部功能后的集成验收由其自身承担 |
| Issue #3 | 作者素材个性化，未来通过同一探索/来源机制消费；不在 B87 实现新素材库 |
| 卷纲误占章位 | 原作品基础错误，与本 Issue 交互结构重构验收无关（§38）；不在 B87 强制修该作品或其归置能力 |
| 长篇文学质量 | R18/R19 必有创作质量实证，不能仅凭判断器工具通过签署 I10 |

## 5. 批次 DoD 与强制失败策略

每一批独立执行必须交付：**首个真实消费者 + 现有实体查重证明 + 原生可观察行为 + 负例/异常/并发/版本 + 该批真实页面入口（行为变更）+ I1/I2/I3/N-NARR/I-CACHE 等相关门禁 + commit SHA + SSOT 回写**。只要其中必需环节缺失，结果必须是 FAIL/BLOCKED。禁止修改测试/阈值/预注册样本以逃避失败。

**不做历史兼容**：迁移本批所有受影响的当前消费者，删除旧 adapter/字段/配置/伪工具/死代码和无消费者 legacy tests，不能同时保留“v1/v2 路径”供临时回退；若迁移范围超出单批，**先按真实消费者调整批次，禁止产生双主运行态**。错误恢复/事务回滚必须保留，不属于历史兼容负担。

**不做过度工程**：命令和检查尽量复用现有 `scripts/quality_accept.sh`、`mix check`、`scenario_invariants`、B71/B81 的真实驱动。只有现有验收无法表达必要真实后果才增测试资产。对基础模块可提供机制证明，但**父任务不能在缺失真实 UI/实模证据时 done**。

**现有强制 CI 失败不能伪报**：先做 R00 当前基线审计，区分既有失败/新引入失败；旧失败不能简单归因本次文档变化，也不能拿“与本批无关”掩盖最终 full green 目标。若外部资源暂缺，记真实 BLOCKED 和解除条件，不跳过改称 PASS。

## 6. 一次编码会话的执行契约（所有任务卡共享）

详见 [README](B87-model-interaction-request-projection/README.md)，每次仅下发 **README + 当前 Rxx**，不可把全套卡片叠进模型上下文。

一轮必须依次完成：
1. 最新分支 HEAD + 工作树 + NEXT + 本批依赖状态检查；
2. 7 问（Contract/Invariant/Boundary/Consumer/Proof/Acceptance Driver/Exploration）；
3. **新增实体存在性审查表**（无新增也要明确 `none`）与“删旧收敛表”；
4. 更改设计/测试/实现直到当前批次可复现；不可在失败时降低 DoD；
5. 实际运行专属门禁、共同门禁及真实 UI/实模；记录完整结果；
6. 只提交本批内容，更新**本文件本批**状态与证据、Next 调度（实际队列更替时）；
7. 最终报告 PASS / FAIL / BLOCKED，不用“完成大部分”替代。

R00 需先对本设计提出的差异给出有效裁决；若 VS-00L/ADR-0035 等 Frozen 行为需调整，必须先落 **修订契约+场景/版本/旧入口删除计划**，不得在产品代码里暗改，也不得因“不兼容历史”绕开现有安全不变量。

## 7. 验收与最终退出标准

### 7.1 R01 冻结 Before，不以 Token 缩小作为唯一优化目标

原始三轮 request/response 及其已采集 3/10/20 轮压力数据仅为历史结构/成本诊断，按 §38 不再作为业务验收或强制复跑依据。后续如需 A/B 成本或多轮回归，预注册独立有效作品与输入，分别记录静态 system/tools、Scope、历史、观察、正文、输入输出与 cached tokens（包含于输入），覆盖 provider/model/推理强度及是否冷缓存；不要求复现旧作品或旧三条原话。

### 7.2 作者真实可观察结果

- 以独立有效作品和预注册正反例验证事实查询、讨论与真实执行诉求的区别；原三轮具体业务回答不再是验收目标；
- 事实、推断、真实材料覆盖及目标授权分离，未知不冒充已证；能力与实际效果一致，缺能力不得宣称完成；
- 长会话已有确认的事实/问题/作者目标连续，checkpoint/多轮恢复不丢；
- 章修订的完整 baselines、角色关系、文风、版本、采纳和冲突检查不退化；
- 作者可见无内部 `chapter:<uuid>` 等协议标识，拒绝伪工具响应；「该 ref 的详情作为当前基线」列为 R02/R05/R06/R19 跨链专项回归，验证 ref 不等于详情已读、不等于当前权威基线，普通作者叙事不出现内部技术指代；
- 现有作者确认、候选采用/拒绝/取消/恢复从 UI 到真实事务与回执可验证；作品隔离、对象/版本/预算和来源检查不退化，非法越界拒绝。新增授权模式、委托、critical/full/smart 与自动采纳的完整矩阵归 B89。

### 7.3 全量 Release Gate（最终 R19）

- 本任务 R00–R08、R17–R19 及各自验收物有真实 PASS 证据；B86 C9、Scope 线性增长、双重真源等根问题真实解除；
- `mix check` + repo 所规定的全部必选质量/架构/静态/I1–I3/N-NARR/I-CACHE 与原生 UI 质量清单通过；
- Chat/Responses/Anthropic 三 wire 的确定性保真通过，供应商实模逐实际可用性报告，缺的真实证据不能冒充已验；
- 同一 A/B 样本，语义不退化，成本/延迟有实数、误调用与越权零容忍；
- **clean audit**：不存在遗留并行 Request、旧作用域/工具兼容、零消费者实体，所有新增在存在性表有审查闭环；不以重置开发库代替源代码正确性；
- 所有“本功能已完成”的表述有证据，任何缺口回归本文件和原相关任务，不虚构 PASS。

## 8. 当前决定、开放问题和恢复入口

**初始设计阶段记录（当前范围与调度见 §20；R08 剩余项见 §19.51）**：用户明确要求未发布**不兼容历史**、彻底重审、实体存在性红线与软件原则；当时本文件完成**规划/契约建议文档修订**，未改生产代码。保留原产品既有作者采纳、权限、证据、安全约束。后续实施授权见本文开头，实际实现与验收按唯一任务状态维护。

**需由 R00/对应批在代码和 Frozen 合同上确认**：
- 旧 Scope 与纯讨论覆盖究竟能否用现有 `Compaction` 精确表达；不能时先补唯一契约再迁消费者；
- 模式持久位置、授权委托的范围与到期/撤销，是否确需新最小字段/实体：转由 B89 A03/A06 核实；
- `smart` 可重复、可解释的保守决策表达：转由 B89 A08 核实，不得以模型自评风险替代；
- `capability_lookup` 是否真有新增的业务消费者：转由 B89 A01 核实，避免平行探索工具；
- B71 的 G3/G5/实模遗留与本任务最终 R19 的证据边界，分别归各自任务维护。

**当前执行入口**：R00–R05 与 R07 按顶部状态及各自原节签收；R06 按 §17.5 保留阻断，R08 沿 §19.51 / §21 的有限剩余项推进，当前接续见 §23。满足各卡实际前置后进入 R17、R18、R19；批次拆分与阶段提交不代签任何未验范围。原 R09–R16 已迁入 B89，维持 deferred，不能按旧编号或旧排期自动启动。

**历史证据与计划修订**：旧 B87 R00–R10 的编号/任务范围已整体替换，Git 历史可回查；不保留旧任务卡副本或把旧批次标 done；未上线的产品无旧 API/旧 Schema 兼容承诺。

## 9. R00 执行记录（2026-11-13）

### 9.1 开工与七问

- 基线：`develop/dialogue-based-novel-workbench`，`89b44a95e22f0c4902c5dfff5002838b3097b12d`；开工工作树干净。Issue #4 本文及 3 条评论已读取；历史评论的 B85/队首导航以当前 NEXT/B87 为准。
- 分工：leader 审查愿景、Frozen 冲突、设计取舍和最终证据；dsh-worker 执行代码/调用者清单与质量基线采集（任务 `a3178e1e-73ee-4026-8357-cb7f9a510207`，session `mcp-a3178e1e-73ee-4026-8357-cb7f9a510207`）。worker 自述不代替源码/退出码验收。
- 可改：本任务执行记录、VS-00M 的审计结论与必要任务卡导航；机器证据写 `artifacts/model-contracts/b87-r00/20261113/`。禁止修改生产、测试、Schema、原始质量证据与作者数据；本批不调用真实 Provider，不改变数据库结构。

| 七问 | 本批答案 |
|---|---|
| Contract | 消费 Frozen VS-00L、Accepted ADR-0033/0035、愿景 §2.1/§2.4；审查 Proposed VS-00M 和固定源基线候选包。审计不自动冻结提案。 |
| Invariant | 唯一 Canonical/RequestIR；作者原文字节、真实观察/执行来源；不可静默丢历史；采纳/作品隔离；新增实体先查重。 |
| Boundary | 只读贯穿 common/domain/agent/application/persistence/web/frontend；本批没有生产跨层修改。 |
| Consumer | R01 的可重算成本基线，以及 R02–R19 开工时必须核查的现役归属与冲突表。 |
| Proof | 符号定义+真实调用者+存储字段/事务、Frozen 原条款；共同门禁原命令/退出码/日志。历史证据与当前 HEAD 实测分开。 |
| Acceptance Driver | R00 不改变用户行为，验收是可复查审计和既有命令；无需把 UI 或实模结果伪装成本批产物。后续行为批次沿既有真实 Tauri 驱动。 |
| Exploration | 不物化作品要素、不改变模型作品知识输入，故本批不适用；审计必须确认后继复用既有只读探索及 refs 绑定，而非新建固定投喂目录。 |

新增产品实体/字段/Schema/API/事件/配置：**none**。本批不删除产品入口；删旧收敛计划与候选概念的逐项归属在审计结果中登记，实施时仍须重新核查全部当前消费者。

### 9.2 Leader 审核：现役归属与删旧约束

代码定位的完整采集表见 `artifacts/model-contracts/b87-r00/20261113/code-existence.md`；下表是审核后的设计结论。路径相对仓库根；函数调用与字段检查优先于“同名/不同名”判断。

| 需求/候选对象 | 已核实归属与消费链 | 决定 / 不足 / 删旧约束 |
|---|---|---|
| 新请求/Exchange/ModelInteraction | `apps/novel_common/lib/novel_common/request_ir.ex` → `provider/gateway.ex:execute/4` → `RequestIR.Projection.project/3`；`AuthoringTranscript.to_request_ir/2` 为应用 producer | **reject** 平行实体，**reuse** IR；候选 Exchange 仅离线容器，生产不引入第二请求包装和数据库 |
| 新历史/Checkpoint 仓库 | `authoring_session_history.ex:fetch/compose` → `AuthoringSessionLog.fetch_session/append_run`；`AgentRunLog.commit_snapshot` 同事务提交；`AuthoringReplay`/`TraceReplayService` 回查 | **reuse** 唯一消息/段头存储；不能因 run checkpoint 与 IR checkpoint 同名就合并两种不同职责 |
| 新 Scope 压缩器 | `request_ir/compaction.ex:require_call_ids/project` + `transcript_compaction.ex:plan_maintenance` + `authoring_checkpoint.ex:append_checkpoint` | **refactor-and-retire** 现役覆盖契约，见 VS-00M §12；未冻结新选择器前不删 Scope，不伪造工具交换 |
| Context/Task 两种值 | `context_assembler.ex:assemble_for_input` 读取并组装 `DialogueContext`；`authoring_task_builder.ex:new/for_revision` 从已验证事实组装 `AuthoringTask` | **reuse** 不同职责，不因存在两种值就二选一删除。R02/R05 要收敛的是重复取数/供给/来源决策，专业 Task 仍有独立消费者；禁止建立巨型统一 Builder |
| Context/Task 兼容入口 | `ContextAssembler.fetcher_return` 仍列 5–9 元组、`safe_fetch` 兼容旧 fetcher；`AuthoringTaskBuilder.from_input` 缺字段返回 `{:ok,nil}` 并标迁移期兼容 | **refactor-and-retire**：R02/R05 查全生产与测试调用后一次迁移；不能直接删专业能力，也不能保留旧 stub 专用形状来冒充产品需求 |
| 新 Provider/路由/投影 | `NovelAgent.Provider` behaviour、`Provider.Gateway`、`SSEStream`、common 三 wire 投影均有现役 adapter 消费 | **reuse**；区分原生流、重组输出与 ProviderOutput，禁止引入候选 Python 投影器作为生产第二 adapter |
| 两个 CapabilityRegistry | common 提供共享工具事实，application 查询 common 并添加 `revise_character_profile`/`maintain_chapter_structure`；Toolbox 与 Orchestrator 消费面不同 | **reuse** 归属；**refactor-and-retire** 重复 grants/dispatchable 纯判定，不把 additive 目录误删成双真源，不新增第三 registry |
| 新 RiskPolicy/RiskEngine | `CapabilityRegistryEntry.risk_class`、`MicroPlan.risk_hint`、`GateOrder` authority、`ApprovalAudit` | **refactor-and-retire** 现有风险派生：authority 当前读模型 risk_hint，Audit 对已知动作固定 HIGH；基准/提示/最终风险不是同一事实。R10 接唯一系统派生，不新建风险服务 |
| 确认/审批记录 | `ConfirmationBinding.build` → `AuthorActionAdmission/Confirmation` → re-gate；`ApprovalAudit.enrich/project_receipt` 依托 `author_action_receipts.result` | **reuse** 现有 binding/receipt；它们是一次动作事实，不是长期授权。禁止新建 ApprovalRecord 平行存储 |
| 模式/撤销委托 | `AgentRun.authority_scope` 持久 map、`AgentRunPolicy`、work/session/偏好是候选载体；当前 run 默认 production_write=false、allowed_tools 白名单；run_mode 是 bounded/durable | **refactor-and-retire（载体选择待 R11/R14）**；尚未查得完整授权生命周期，**不能由此直接裁定 truly-new 表**。逐字段比较现存配置/receipt 的所有权、继承、撤销并发后再定最小存储；critical 是风险等级而非第五种模式 |
| 新 AutoAdoptionService | `AdoptionWorkflow`、`AdoptionBoundary`、`AuthorActionReceiptRepo` 与既有 repository 事务 | **reject** 平行采纳服务；R15 消费真实授权后复用事务，候选未存在不能预采纳，回执失败不能补写成功 |
| 新作者可见过滤器 | `AgentNarrativeSource.from_provider_result/from_tool_call_narrative` 在 JudgmentProtocol 生产调用中检查原始来源字节；`verify/3` 是独立复核函数；`AuthorVisible.Text`/Presenter 与 TurnResultBuilder 为现役出口 | **reject** 后处理改写器，**refactor-and-retire** 输入/输出漏洞。`verify/3` 无生产调用不证明“生产没有字节校验”；来源字节匹配也不证明内部 ref 不泄漏。C9 仍由 R06 处理 |
| 新页面/Channel/验收钩子 | `frontend/src/App.tsx` → `WorkspaceChat` → `WorkspaceChannel` → 应用服务；回放有 TraceReplayController | **reuse** 真实入口；不新增专用验收路由、隐藏字段或产品感知自动化 |

本批 **truly-new 产品对象为 0**。新字段及最终类型必须在所属批次逐字段复查；本表不把当前候选 Schema 的形状批准为实际字段。上述明确退役项的消费者与零残留证明由实际迁移批次补齐，未迁移前不写 clean 已完成。

**Scope 进入历史请求的实际链**：`JudgmentProtocol.transcript_for_production/2`（:112）每次从 `profile_scope_text/2` 取得材料；新段 `new_transcript/4`（:706）写 initial_scope，已有段 `refresh_transcript/5`（:146）仅在**该段当前 scope 文本相等**时不追加。随后 `compose_session_history`（:63/:78/:84）经 `AuthoringSessionHistory.fetch_session/2`（:61）只排除历史 application_base，`compose/2`（:82）保留其余已提交消息与当前未提交尾部；三 wire 再经仅折叠工具交换的 Compaction。故“段内相等不追加”不能证明“跨 turn 不重复带完整 Scope”；R01 必须据原始消息分组量化，R03/R04 从覆盖契约修复，不能怪罪 Provider 缓存或在 wire 中按关键词删消息。

**目录与历史设计复核**：00f 的能力等级及 00c 的 B58/后续表是历史导航，不替代任务状态或真实源码。除 ADR-0033/0035，还核对了 ADR-0020 与 `docs/design/quality/32-human-approval-policy.md`：maintenance 的 `auto_adoption_hint` 仅为建议、现行 HIGH/CRITICAL 与批准主体仍受限制；full 委托的影响必须覆盖这些条款，见 VS-00M §7.3/§12，不能只审 RequestIR 后便批准自动采纳。

### 9.3 候选包全量概念边界

当前候选包 9 份 Schema 中，8 份是根定义引用，105 个 `$defs` 集中在 `model-interaction.schema.json`。以下覆盖全部定义族；它们是候选审阅材料，不是 105 个待创建实体。所有嵌套字段仍受“该批查明现役字段/调用者再迁移”的门禁，不因本表分组而获得实施许可。

| 候选定义族 | 处置与真实归属 |
|---|---|
| VersionRef / Source / Coverage / Omission / Coordinate / Count / Constraint / Goal / AuthorInput / ExecutionIdentity / TaskScope / OutputContract / Task | reuse/refactor-and-retire：RequestIR、AuthoringTask、领域坐标/来源；作者原文字节单独保留；字段详细映射归 R02/R05 |
| ElementPayload_E01–E37 / NovelElement | reuse 已有要素模型与各领域契约；reject 37 张新表或全部默认材料包；payload 细字段不是现役事实 |
| SceneUnit / ExecutionBrief / StyleContext / LiteraryContext | reuse 专业创作 brief 与来源约束；StyleContext 细字段待实际消费者证明，不扩张为作者资产系统 |
| ChapterIndexPayload / TextPayload / EntityPayload / AssetPayload / CatalogPayload / Payload / Material / Context | refactor-and-retire 现役事实投影；AssetPayload 属 Issue #3 未来输入，reject 在 B87 新建资产库；禁止把所有材料整包再塞 Scope |
| Budget / Delegation / Authority / ToolDefinition / Capabilities / System / Runtime / Protocol | reuse 已有 run/budget/registry/SystemIdentity/路由；Delegation 的存储待 R11/R14，无新授权字段获准；Protocol 仅候选版本标记 |
| ToolArgs_judgment_decision / ask_author / agent_plan_draft / register_author_content / propose_creative_directions / propose_work_profile_revision / report_capability_gap / submit_tentative_artifact / report_quality_findings / continuation_decision | reuse 现役 10 个工具定义镜像；对应 profile 只取实际工具；不从候选镜像反向生成第二生产注册表 |
| ToolCall / HistoryMessage / Checkpoint / History / Request / Usage / ModelResponse / ToolResult | reuse/refactor-and-retire IR、会话与 ProviderOutput/Usage/结果契约；Scope 覆盖、结果 envelope 和缺用量需按 VS-00M §12 冻结，不能把归一结果冒充原始网络字节 |
| ValidationCheck / Validation / AuthorizationDecision / ModelTextBinding / SystemStatusMessage / ArtifactOutcome / Outcome / AuthorAction / ProviderEvent / Exchange | reuse 当前 validator/gate/trace/receipt/TurnResult/事件；reject 新 outcome/decision 持久总线；授权/执行/采纳分别保留来源 |
| SummaryResult / FactInventoryResult / LedgerResult / MissionResult / CharacterItem / FormattingItem | reuse 专业 task/parser/领域契约；不得默认候选 JSON 与全部现役 parser 逐字段等价；维护/排版的确定性后果与生成正文分开 |

### 9.4 R01 输入冻结与读侧证据

> 历史诊断记录：按作者 §38 最新裁决，原三轮及其循环样本不再承担业务验收或强制复跑责任。以下输入/哈希/构造记录仅供追溯已发生的请求结构、成本与测量事实。

R00 已定位并由 leader 独立复算三轮原始日志，**不是当前 HEAD 新跑的成功证据**。来源：`log/llm-calls/stage/2026-11-12.jsonl` 的第 1/2/3 行，文件 SHA-256 `c1d79f7e7cf39bf0ee567b0eb13bd9c16c3897015c753b8051b130a8aa4fdafc`；应用事件 join 来源为 `log/app/stage/2026-11-12.jsonl`，SHA-256 `39fcf5190f89648e63330351e0dd9e82eb101b808782d7028a0ff4691a90ddd7`。完整行号/turn/run/call 定位见 `artifacts/model-contracts/b87-r00/20261113/sample-locations.json`。源文件只读、不提交作品全文。

| 轮次 / 固定作者原话 | 原始请求消息索引（0 起） | input / cached / output tokens | TTFT / 延迟（ms） |
|---|---|---|---|
| 1：当前有几章内容 | `request.body.messages[3].content` | 16462 / 0 / 335 | 22450 / 24930 |
| 2：第一章是 卷纲，这不对吧 | `request.body.messages[6].content` | 27540 / 16448 / 2976 | 33235 / 39898 |
| 3：不能接受卷纲在阅读里显示，应该在作品档案显示 | `request.body.messages[10].content` | 39772 / 27520 / 1621 | 17189 / 26248 |

证据边界与后继口径：

- 请求 `model` 与 `response.usage.model` 均为 `local/Q4-PLE4`，日志 `response.model` 为 `splash`；分别保留，不能把后者误认模型权重身份。日志 UTC 时间为 2026-11-11，对应本地 11-12 文件。三轮消息数 4/7/11，仅表明历史增长，不代替 R01 对 Scope/System/Tools/Observation 的精确分组。
- 请求 `stream=true`；leader 检查三行 `response.body` 均为仅含 `source`/`tool_calls` 的对象，不是原始 SSE 帧。此来源明确 `raw_sse=not_collected`；可以分析请求和应用收集的输出，不能代签网络流验收或补造帧。
- 每行去日志时间前缀后解析 JSON，来源 SHA 不符立即停止比较；按 session/turn/provider_call_ref join 应用事件，作者原话按独立 user 消息定位，不能把 application 数据块里重复出现的短语当第二条作者输入。消息哈希的编码约定见 sample manifest；原始文件哈希与解析字符串 UTF-8 哈希分开。
- `cached_tokens` 属 input 子集；分组成本以精确 UTF-8 字节为确定量，若没有同源 tokenizer/供应商分组计量则分组 tokens=`not_collected`，不按字符数伪装精确 token。缺推理选项、冷缓存状态、模型版本、真实用量按未知记录；不由耗时推断。
- **多轮固定构造（R01 入参，尚未执行）**：长度 3/10/20，输入 `T[n]=上述三条原话[(n-1) mod 3]`，不添加自动“正确答案”；每个长度独立 session、同一隔离作品起点、同一 provider/model/推理与窗口配置，轮间保留真实会话历史与实际结果，不每轮重置。它只测重复会话增长，**不是 I2 的语义独立样本或文学质量样本**。Before/After 使用同一输入序列、作品内容与配置哈希；先冻结 manifest 再运行；失败也保留，不按输出挑样。
- 原始三轮仅可作历史 Before。新 3/10/20 轮必须从当时真实可运行版本取证并标 HEAD；若作品起点不能恢复，另建明确标注的隔离复现 fixture，不能假装重放同一作者数据库。R01 先复用 B71/B81 驱动/分析入口并记录读侧分组与负例，不修改生产 Prompt 来让基线变好。

### 9.5 验证状态与恢复

本节保留首轮失败与纠错过程；最终审计结论见 §9.6。B87 全部实现及最终 R19 仍未闭环。

**当前 HEAD 的远端 CI 基线（leader 只读取得）**：[push run 43294123379](https://github.com/tongsh6/ai-novel-studio/actions/runs/43294123379)，HEAD=`89b44a95`，completed/failure；并非本轮 Markdown 修改触发。不要用仅查 PR 的 workflow API 返回空数组推定此 HEAD 没有 CI。原始 job 日志与摘要已保存 `artifacts/model-contracts/b87-r00/20261113/ci-job-*.log`、`ci-baseline.json`。

| 检查 | 真实结果 | 失败定位与后续责任 |
|---|---|---|
| Elixir CI | FAIL，Dialyzer exit 2；随后的 mix test **skipped** | `openai_compatible_stream.ex` 未知类型、`sse_stream.ex` 类型/分支、application 的 spec/不可达分支及 persistence/web 类型告警；不能用本地 ExUnit 全绿冒充已修复。B84 架构/测试债务及对应 B87 消费者重构复核，禁止 ignore/降阈值 |
| Quality manifest CI | FAIL，302 tests 中出现 4 项失败 | `au15_preregistration_check` 依赖未跟踪 artifacts 文件；`evidence_chain.test.mjs` 假定 repo/tmp 已存在；manifest 两项硬编码计数漂移（232≠231、234≠233）。需复用既有质量测试体系修正隔离和真实集合断言，不提交机器产物来满足测试 |
| Windows Tauri smoke | FAIL，11 passed/1 failed，exit 101 | `pending_message_is_durable_immutable_and_scoped` 在 `src/lib.rs:1017` 写入时报 Access is denied（os error 5）；原因尚未在 Windows 复现，不据 macOS 通过推断已解决。沿 SU04 多平台责任补证 |
| AI static scan CI | FAIL，Secret leak scan exit 1 | 需与本地新扫描及长期 disposition 对照；保留红灯，不因历史处置写成整仓全绿 |
| Frontend CI / macOS、Ubuntu Tauri smoke | PASS | 仅此 HEAD 的对应 job；smoke 使用 dummy sidecar，不是 native 创作页面或实际 sidecar release 验收 |

**本地首轮共同门禁**（14 命令原记录：`artifacts/model-contracts/b87-r00/20261113/gate-summary.tsv` 与 `logs/`）：

| 命令 | 退出码 / 证据结论 |
|---|---|
| `mix compile`；`mix compile --warnings-as-errors` | 均 0 |
| `mix test` | 0，3185 tests/0 failures；novel_web 196 tests/548.1 秒 |
| `mix check` | 0，含强制全量编译、codegen、全量测试、架构/ADR、I-CACHE；不是 Dialyzer/所有 CI 的替代 |
| `mix xref graph --format cycles --label compile-connected --fail-above 0`；`mix run scripts/arch_check.exs` | 均 0 |
| `MIX_ENV=test mix run scripts/scenario_invariants/run_i1_causal.exs`；`run_i2_variation.exs`；`run_i3_nonce.exs`；`run_icache_prefix.exs`（四项均沿同一 `MIX_ENV=test mix run scripts/scenario_invariants/` 前缀） | 均 0 |
| `MIX_ENV=test mix run scripts/scenario_invariants/run_n_narr.exs`（裸命令） | 1，默认测试库缺 `authoring_run_segments`，不是已证实的叙事字节违规；统一扫描内经 test_env 迁移后同 driver 为 PASS。保留原失败，需隔离库独立复验 |
| `bash scripts/ai_static_scan.sh --top 10` | 1，18 passed/3 failed/0 skipped；首轮完整报告保存在 `initial-static-scan/` |
| `node scripts/next_task_check.mjs`；`git diff --check` | 均 0；leader 修改后亦复核通过 |

初扫 Top 10 实际 7 项，touched=0：5 个 gitleaks 历史误报（测试 idempotency fixture、RFC WebSocket nonce、B63 文档场景 ID、E10 spec ID、Pencil 元数据），长期台账均 `false_positive`；1 个 ProjectGod 历史凭证命中为既有 `accepted_risk`（不读取/展示凭证，不在本批重写其他分支历史，轮换仍属所有者）；1 个 `task-done-manifest` 为 `pending`（旧清单早于本次文档修改）。另一个检查失败为 Semgrep 无权写全局 `~/.semgrep/semgrep.log`，并非得到“无问题”扫描结果。后续用现有 `task_done.sh` 生成真实清单、用临时进程日志/配置位置复验 Semgrep，禁止改检查规则或长期处置来放行。

原始失败不得覆盖；复验输出归 `recheck/`，不重复运行已通过的全量测试。含 `:integration/:real_llm` 的测试排除声明保持原样，未执行的实模不代签。旧 B84 193/532s 与本轮 196/548.1s 分开记录。本批仅 Markdown 修改，crapper/dryer/mutator 对产品代码变更不适用，不伪报已运行。

**复验过程纠错**：

- N-NARR 经既有 `test_env` 创建迁移的一次性库后独立 PASS（`logs/11b-n-narr-prepared-db.log`，另见 `recheck/n-narr/`），不改不变量脚本；共用 README 已补相同运行前置。
- worker 的 Markdown 锚点审查与项目 `next_task_check` 的空白折叠规则不同；leader 一度将 NEXT 的 P1 链接改为双连字符，造成真实检查失败。最终把 P1 标题改为 `checkpoint B C` 并沿用单连字符链接，两个规则一致；实际 `node scripts/next_task_check.mjs` 再次 exit 0。不改检查规则，不改 P1 状态/验收范围。
- 首次环境复验把整条流程的 XDG 目录隔离到 artifacts，意外触发 Corepack 将已有同版本 pnpm 12.3.4 重新下载到本批临时缓存；这不符合本机“不主动重装既有工具”的要求。未修改全局配置或升级版本；leader 独立确认常规 `pnpm` 仍来自 nvm Node 24.19.0，版本 12.3.4。缓存和日志保留，不掩盖这次执行偏差。另有 Semgrep 版本缓存路径误建为目录导致 `IsADirectoryError`，不是扫描成功。
- leader 取消该轮 worker（`76d7dc16-7e1f-4630-ab99-192b75e017f1`），再以只读进程核查确认无残留 task_done/scan/semgrep。最终复验任务 `d5ab3dbe-545f-460c-8268-58321da59568` 只设置 Semgrep 的日志、设置、版本缓存**文件**变量，不再改整个 XDG/HOME 或工具版本；证据落 `closure/`，不得覆盖首轮/取消批。
- 审计返工任务 `60151a82-4123-4205-8ef8-e88f561bbf7a` 已修正 Context/Task、字节校验、委托存在性及样本哈希的过度推断；`review-followup.md` 的历史断锚发现与后续实际修复分开保留。候选定义分组核对为 105/105，本批最终跟踪修改仅 10 个 Markdown。

质量 parser 修复已登记到 [B84 既有测试债务任务](B84-web-slow-tests-and-arch-debt.md#2026-11-13-r00-核实的质量测试前置债务可独立推进)，不新建平行任务。Windows 失败的**候选根因（尚未运行验证）**：`write_submission` 在 `frontend/src-tauri/src/lib.rs:236` 以只读 `File::open` 重新打开文件后调用 `sync_all`；[Rust File 文档](https://doc.rust-lang.org/std/fs/struct.File.html#method.open) 明确 open 为只读，[Windows FlushFileBuffers](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-flushfilebuffers) 要求可写句柄。这与 os error 5 一致，需在 SU04 用保留可写句柄的真实持久化链和 Windows 测试确认；不通过删 fsync 或吞错误规避。

### 9.6 R00 审计交付与后继边界

**R00 Outcome：PASS（仅本批事实/契约审计，不是生产实现或全仓 CI PASS）**。已交付：当前代码与消费者存在性矩阵、105/105 候选定义族的归属、Frozen 差异逐条处置、R01 原始样本定位/固定输入、当前本地与远端失败基线、无新增产品实体及删旧约束。设计中尚待冻结的 Scope 覆盖、字段、委托/自动采纳边界列在 VS-00M §12；它们没有被本次审计自动接受。

本批适用的治理/差异检查通过；`mix test`、含强制全量编译的 `mix check`、架构、I1/I2/I3/N-NARR/I-CACHE 均有实际成功日志。最终 `bash scripts/task_done.sh`（完整调用 `bash scripts/ai_static_scan.sh --top 10`）退出 0；扫描为 **20 passed / 1 failed / 0 skipped，6 findings，touched=0，blocking=0**。失败项仍是 gitleaks，按原长期台账 5 false_positive + 1 accepted_risk 通过处置门；没有改台账、扫描规则或阈值，**不能写成 21 项全绿**。原始和复验报告分别在 `initial-static-scan/`、`recheck/`、`closure/`，所有失败只读保留。

**Semgrep 覆盖限制**：命令退出 0、结果 findings=0，但 raw JSON 仍有 28 条错误/部分解析记录（16 条 Other syntax error、12 条 PartialParsing，涉及 YAML、workflow 与 shell）。因此这里只确认扫描命令完成，不证明这些文件得到完整语义扫描，也不把它们全部判为源码语法错误；后续应与项目标准 YAML/shell 校验分别核对，不安装/升级或屏蔽规则换绿。

首个完成清单为 `artifacts/task-done/20261113T033300Z/manifest.json`（UI not_required）；本节回填后的最终清单由相同入口重新生成，以覆盖最终 Markdown 字节。提交只包含这批设计/任务/导航文档；提交身份以本节所在提交和交付报告为准，原始机器证据不提交。

**恢复/后继**：NEXT 仍为 B87。R01 读取 README + R01 卡 + 本节/§9.4 + sample manifest，使用作者已授权的 Splash；先冻结新批次 manifest，再作当前版本 3/10/20 轮实模基线，未执行部分不能代签。B84 已登记可独立推进的质量测试前置修复；远端 Dialyzer、Windows smoke、Semgrep 覆盖与历史 gitleaks 仍是完整质量目标的开放后果，不能因 R00 审计交付而销账。R02–R19 实现、真实页面与文学质量均未完成，整个 goal 保持 active。

## 10. R01 请求成本与语义基线（2026-11-13）

> 本节保留实施与失败历史，不作为现状正确性的证明。作者后续明确的判断顺序及当前设计裁决见 §11；与之冲突的旧执行方案（尤其自建目标作品裁剪器）已撤回，不继续实现或保留兼容路径。

### 10.1 开工、七问与测量边界

基线 `465b1a3f`，开工工作树干净；R00 worker 均终态，没有仍在运行的旧采集批次。R01 使用全新 dsh-worker 会话 `mcp-04b2d6e4-f22f-4108-9a9d-b25fb3d6a807`，先查现役测量/原生驱动与实模前置；leader 负责测量定义、存在性裁决、预注册与最终验收。Splash 使用已获作者授权，不改模型设置、不卸载用户模型、不安装工具。

| 七问 | 本批答案 |
|---|---|
| Contract | 消费现役 RequestIR/VS-00L/ADR-0035、VS-00I 缓存前缀和 Provider 日志；不实现 Proposed Scope 覆盖、权限模式或新响应契约 |
| Invariant | 原始证据不可改写；作者原文与应用重复材料分开；缓存 tokens 是输入子集；未知不填 0；分组统计不得重复计量或冒充真实网络字节 |
| Boundary | 仅 `scripts/` 的外部测量/驱动、必要 `quality/` 测试夹具及任务文档；`apps/*/lib`、`frontend/src`、生产 Schema/Prompt/Provider 行为不改 |
| Consumer | R01 Before 报告、R04 请求派生对比和 R19 最终 A/B；按真实调用/会话/轮次可重算 |
| Proof | 固定日志 hash、精确字节计量与分组守恒；错误来源/错 join/缺 usage/截断证据等负例；当前 HEAD 实模样本单列，不以历史结果证明当前行为 |
| Acceptance Driver | 优先复用 B71/B81 原生外部驱动、日志与请求采集；真实工作台 3/10/20 输入需先冻结 manifest、隔离作品起点与模型配置；任何脚本/API 局部证据不标 native UI |
| Exploration | 不增加作品知识供给；只观察实际 Base、Scope、工具调用/Observation 与后续请求。实际模型选择取证与纯测量机制分别报告，不添加固定材料包让结果变好 |

计量必须区分：① 原始捕获的 HTTP body 字节；② 固定编码规则重建的 JSON 字节；③ 解析后字符串 UTF-8 字节。日志只存对象时不能声称恢复了原始 HTTP 字节。System/Tools/Scope/History/Observation/Writer 同时含结构、来源、时序和调用目的，分组采用互斥归类并明确交叉维度；不得把“历史中的 Scope/Observation”在合计中算两次。分组 token 没有同源 tokenizer/供应商计量时仍为 not_collected。

### 10.2 入口存在性审查（进行中）

已核实：`prompt_prefix_probe.exs` 有真实 HTTP/SSE 捕获与 usage/hash，但其 `judgment_input/1` 是独立测试输入；`native_b71_*` 有真实窗口/会话采集，现役 batch 的真实 provider 白名单仅 Strata，不接受 Splash；`live_run_wait.mjs` 已有日志请求、响应及 usage 字段读取 helper。不能直接复制第二套 Provider 或把 Strata 槽位卸载判据假装适用于 Splash。

当前新增产品实体：none。新增/修改测量脚本与 fixture 的最终清单须在 worker 给出调用者/职责查重后由 leader 裁决；在此之前不新增持久模型或平行报告状态源。本节尚未签署 R01 PASS，3/10/20 当前版本实模尚未执行。

### 10.3 Leader 独立校准与证据定义

对 §9.4 固定 SHA 的三行日志独立解码，按现役 `RequestIR.Projection.scope_update_text/1` 的消息头核对：Scope 内容 UTF-8 字节依次为 36097、37129、38866；第二轮仍含第一份 Scope，第三轮同时含三份，历史两份合计 73226 字节。`json.dumps(ensure_ascii=False, sort_keys=True, separators=(',', ':'))` 的重编码请求分别为 61466、100703、144207 字节；这些数字是该编码规则的结果，**不是原始 HTTP wire 长度**。首轮 system 内容为 16713 字节，三轮 hash 相同。后续正式测量器需独立重算，不硬编码本样本数值来通过。

额外证据限制来自真实代码而非推测：`SSEStream.Result` 的成功日志 `resp_body` 明确只记录 `source=sse_decoder` 与 `tool_calls`（:112–124），不记录纯正文/私有状态/原始帧；因此后续请求中回放的 assistant 文本只能标为 replay/canonical 证据，不能改名为“原始响应”。`SSEStream.mark_ttft/2` 在 `activity?=true` 时记时，故日志 `ttft_ms` 是应用流活动口径，不能等同“作者看到首个正文字符”或 HTTP 首字节。

正式报告至少区分：精确内容字节与 JSON 包装开销；互斥类别合计与历史/目的等交叉标签；实际模型调用与请求里回放的调用；明确 0 与未知；原始响应/流与 canonical/页面投影。只凭 wire 文本标记不能给任意 user 内容授予 application provenance，分类依据和是否已由 canonical/冻结作者输入绑定需随数据携带。

**原作品仍存在（leader 只读复核）**：按历史日志 work_id 对 `priv/ai_novel_studio_stage.db` 的只读 SQL 查询命中同一作品及两章：seq=1 的卷纲/PLANNED 与 seq=2 的正文章/DRAFTING。dev 与 data/workbench 库未命中。故不能用初版的空作品 seed 代替这一问题场景；正式当前版本基线须从该作品的明确隔离快照建立起点，记录“当前 stage 快照”而非宣称精确恢复 11-12 时点。原 stage 库只读、无迁移/删除/设置修改，原作品正文不得进入跟踪 fixture 或报告正文。

### 10.4 测量链实施裁决（leader；尚非实模验收）

入口审计见 `artifacts/model-contracts/b87-r01/20261113/entry-audit.md`。当前 Splash 的 `/v1/models` 可读，报告 `local/Q4-PLE4` / 262144 context；服务默认 reasoning=max，历史请求为 high。正式批次固定请求 high，并在实际 wire/日志复核；只设隔离测试进程参数，不更改 Splash 服务默认或用户偏好。不同长度分别使用三个独立原生批次/隔离 DB，固定同一 seed 内容哈希，真实生成的 work/session UUID 单独记录，不能宣称身份字节或冷缓存相同。

| 对象 | 已存在与不足 | 决定 / 生命周期 / 消费者 |
|---|---|---|
| 请求分类/日志读取 | `authoring_request_facts.mjs` 已识别 IR/native Chat；`scenario_evidence.mjs`、`live_run_wait.mjs` 已读取日志/usage；`mine_author_intents.mjs` 属 B34 意图语料，含启发式且目录写死 | **reuse** 现役读取边界；不把成本模式塞入意图挖掘器，不复制第二套 wire/日志 DTO；需要严格读取时收敛现役纯 reader，当前消费者同批回归 |
| 成本纯投影 | 现役 facts 只读来源/调用，不提供字节分组、守恒、去重或 usage 可观测性 | **truly-new** 测量函数放 `scripts/lib/native_ui/request_cost_evidence.mjs`（配行为测试），只消费已有 facts，不承担 IO/模型调用；历史 CLI 与原生批次同用；版本/hash/未知项写机器报告，不新增生产 Schema |
| 历史/批次 CLI | 现有 live 单调用探针与 B71 verifier 均不能表达固定历史源、33 个作者 turn、成本报告；候选 Python checker 不是运行测量 | **truly-new** 薄 `scripts/model_contracts/request_cost_baseline.mjs` 与测试，负责 manifest 校验、source hash、读侧 join/报告；原生 prepare/capture/verify 复用同入口，不另建一份 verifier/报告真源 |
| 任意多轮原生驱动 | `NativeScenarioHarness`/AX/工作选择/transport 已有，B71 live 只一条，auto-maintenance 固定六条且属于其它验收语义 | **truly-new** `scripts/native_request_cost_drive.mjs`（配测试），消费冻结输入/可见工作名；复用 harness，不复制 AX/PID/输入安全；页面可见状态推动流程，内部 ID/DB/网络仅在事后关联证据 |
| 原生批次编排/注册 | `tauri_slice_verify.sh` 已管理隔离 DB、Phoenix、Tauri、proxy、日志与 cleanup；缺 R01 journey 和 Splash 原生分派 | **reuse/extend** 既有 runner，仅注册 R01 的 prepare/driver/verify/seed；必要薄 `scripts/native_request_cost_batch.sh` 只调用既有 runner并监督已拥有的子进程，不复制运行时。保持 B71 既有验收判据，禁止把 Strata 槽位规则套到 Splash |
| seed / 预注册 | 现有 seed 可创建作品/session，但原 stage 作品快照不保证可恢复；B71 prereg 限一条/Strata | **reuse** 现役 seed 所有权与 fixture 机制，必要时新增最小合成 seed（先列内容与查重）；**truly-new** R01 测量 manifest 位于既有 quality fixture/运行 artifacts 体系，固定作者输入、seed hash、模型/参数、3/10/20、预算和失败策略。不新增产品字段或另一任务状态源 |

**种子裁决补正**：§10.3 已找到真实源作品。替换初版空作品 seed，不保留空/真实双轨用于逃避复现。复用 B28 既有只读 SQLite backup 方法及测试库复制边界（`scripts/native_b28_evidence.mjs:copySource` 只服务已终止 B28 证据库，不能伪造 B28 元数据绕过其限制）；R01 仅在自己的明确快照路径/批次隔离库内恢复源作品起点，并通过实际内容 fingerprint 证明三批一致。不得复制第二套产品存储/迁移器。快照需标原始来源、采集时点、文件与目标作品内容哈希、范围；不能把旧会话当新会话，须经现役会话服务或可见 UI 创建新 session。真实作品原文始终只在 gitignored 的受控本地证据内。

**实现结构补正（SRP/ISP，非新增事实模型）**：初版 CLI 已超过 1000 行，混入纯 manifest 校验、逐调用/整批判据、数据库/文件读写和命令调度；把函数拆成 CC<10 并不解决这些独立变更原因。批准对本批尚未提交代码作 `refactor-and-retire`，同批迁移调用者、删除原定义及兼容 re-export：

| 归属 | 现存重复/不足证据 | 本批唯一职责与真实消费者 |
|---|---|---|
| `scripts/lib/native_ui/request_cost_manifest.mjs`（及测试） | 当前 CLI 的 validateManifest/readManifest 混合 IO 与纯约束；B71 prereg 限 Strata/单场景，无法直接替代本批 | 纯 manifest 类型/冻结模式/范围校验；文件读取留 capture 边界。CLI 历史与原生入口共用，不建生产 Schema 或新授权模型 |
| `scripts/lib/native_ui/request_cost_batch_evidence.mjs`（及测试） | 当前 CLI 的 verifyTurn/verifyBatch/汇总同时查询 DB、找身份、判定状态、写报告 | 已采集事实 → 逐 turn/call 测量/模型结果/缺证判据；复用现役 authoring_call/run evidence，禁止复制第二套身份真源；消费者 capture/verify 和反例 |
| `scripts/lib/native_ui/request_cost_capture.mjs`（及测试） | 当前 CLI 同时承担 source/seed/日志读、prepare/capture 与写报告；原生 driver 直接 import CLI | 唯一外部证据 IO 边界，调用现有 SQLite/日志/快照底座与上述纯函数；原生 driver 和 CLI 调用它，不造通用 Manager/Repository/控制环 |
| `scripts/model_contracts/request_cost_baseline.mjs` | 当前超过 1000 行，名称“薄 CLI”与职责不符 | 只保留参数解析、命令分派、退出码；原公共函数/常量的消费者迁到实际 owner，不留旧出口兼容壳 |

单请求 `request_cost_evidence.mjs` 继续只管字节/来源/usage 纯投影，不塞整批状态或 IO。上述只是在已批准 R01 测量链内搬正职责；新文件同步 README，数据形状仍只有同一组测量报告，不能借拆分扩出第二事实源或泛用框架。

**隔离快照反例（leader 独立复核，必须先修）**：`source-snapshot/20261113-real-v2/work.sqlite3` 虽仅有 1 work/1 session，却保留源库全部 298 条 interactions 与 158 条 decision_traces；其中 267/140 条 session_id 被删除父会话的 `ON DELETE SET NULL` 变为空。原 stage 对应两表均无空 session_id，故这些不是原有全局事实，是越界历史残留。此 provisional 快照**未验收、不得用于实模**，保留失败副本。修复须从原只读来源、在删父行之前固定各表保留集合，按真实 work/session/foreign-key 归属筛选依赖行；不能从已经置空的副本猜来源、把 NULL 当全局、或只验证 works 数量。新增负例包含两个作品各有会话/历史/trace，证明副本只保留目标原始归属，不遗留被置空的别作内容，且原库不变。新副本另名，原失败证据不覆盖。

**mutation/version 裁决（已查实际 owner）**：目标原会话在只读源中有 31 interactions、18 decision_traces；目标 `mutations.target_scope="work:<id>"` 有 9 行，必须保留。`AdoptionRepository.mutation_attrs/1` 以该 scope 写入，`direction_mutation_exists?/2` 实际读取其幂等事实，不能把无 work_id 列误作无消费者而清空。`versions` 在此源为 0 行；ADR-0032 已逻辑退役 PaperTrail，但要求保留物理表/迁移，R01 不改变该决定、不新增版本兼容，保留该空表。机器反例为 `artifacts/model-contracts/b87-r01/20261113/leader-snapshot-review.json`；正确过滤应以原始归属集合证明，而非把 31/18/9 写死进程序。

**成本守恒仍有反例（leader 真实调用入口，exit 1）**：当前 `analyzeRequestCost` 对 native Chat content 数组中的未知材料块仍给 `ok=true/unclassified=0`，把其内容吞入 envelope；请求根本没有 tools 字段时也凭默认空数组计出 `tools=2` 字节。合成输入、原始观测与源码 hash 保存在 `artifacts/model-contracts/b87-r01/20261113/leader-cost-review.json`。后继必须修真实来源覆盖/已出现字段核算，再补 public 入口反例；不能用 `total - categories >= 0` 冒充独立守恒。未知材料可以明确 unsupported/unclassified，无需为过门禁实现新的多模态产品能力。

**同因再次失败：v3 仍未验收**。v3 修正了 interactions/traces/mutations，但 retained run/provider 子表仍未隔离：agent_events 应155/实2362，agent_run_steps 应32/实456，provider_events 应350/实133091，provider_outputs 应24/实595；目标行未缺，额外行全属保留集合外。机器 ID 集合差集证据 `leader-snapshot-v3-review.json`（exit 1）。共同错误前提是“让删除中的父表承担归属判断”：子表查询发生时父表还包含其他作品，删除父表又无外键级联。

**撤销该前提的设计**：先在只读源一次固定 work/session/AgentRun/ProviderRun 及各表原始保留 ID 集合、内容指纹，再对新副本应用筛选；删除顺序不再决定谁属于目标。Provider 子表按 `provider_run_id` 对应的已选 ProviderRun 集合，不能只按可空 agent_run_id；Agent 子表按已选 run_id；会话子表按原始已选 session；mutation 按真实 target_scope。每个非空业务表必须有明确保留/派生/拒绝策略，未知归属 fail-closed；过滤后逐表核精确 ID 集合和 retained row 原始字段，不只核数量。FTS/索引按既有派生语义处理，不把缓存当新作品事实。允许将当前 capture 中的快照备份/归属/恢复职责 `refactor-and-retire` 到 `request_cost_snapshot.mjs` 及测试：现有 B28 helper 有专属边界不能冒用，本批消费者为 capture/seed；不建通用备份框架、生产表或新存储真源。失败 v2/v3 与只读 full 均保留，新合规副本另名。

**作品内容指纹复用裁决**：当前 `workContentHash` 只覆盖 title/genre/premise/tone，`contentFingerprint` 只额外读章节元数据，不能证明正文、角色、记忆、账本相同；start/final 只比行数也不能证明没有 in-place 内容改写。已有 `authoring_canon_evidence.mjs` 的 `CANON_TABLES`/`buildAuthoringCanonSnapshot`/`compareAuthoringCanonSnapshots` 与 `authoring_capture_evidence.mjs:planningCanonSnapshot` 正式处理完整 canon 内容签名及运营字段差异。必须复用它们的定义：三批起点覆盖 works/drafts/chapters/volumes/scenes/characters/memory/ledger/receipts，而非另造四字段真源；单独保留 raw row 签名与 canon 签名，真实版本/身份另记。新增“只改正文/记忆/角色而行数不变”反例必须使对应指纹/变更事实变化。模型行为与测量完整性继续分开，不把合法运营计数或有来源的派生内容伪装成作者采纳，也不把未知变化写成零写入。

实现阶段先完成同一测量链的负例、自测和历史复算，再由 leader 审核源码与实际 seed/config 后冻结运行 manifest；**未冻结前不调用模型**。3/10/20 每个长度只开一批、0 harness 重试，产品原有有界纠错单列实际调用；失败不得换样本刷分。遇模型提问不自动选答案/采纳，下一固定输入只能经作者可见“开始新讨论”进入新 turn；入口不可用即记录部分执行与失败，不用 API/DB 推进。

**测量完整性与模型行为分开**：模型回复错误、报告 gap、询问或有证据的失败，都是应保留的 Before 结果，不为得到正确答案重试/换样本。只要页面仍可按预注册进行下一作者输入，继续收集固定序列；UI/传输不可继续、输入缺失、调用错绑或原始证据不足才造成测量 partial/fail。测量 PASS 只能证明完整、可复算地记录实际结果，不能签模型语义正确或整个产品 PASS。

R01 测量当前真实 Chat 请求；三 wire 机制回归继续用既有 I-CACHE，Responses/Anthropic 未采集字段如实 not_collected。不为了补历史缺失 SSE 改生产日志；有原生捕获就核验完整性，没有就保留缺测。后续 R07/R19 仍须提供各自要求的真实 wire 证据。

### 10.5 实施与审查 checkpoint（未验收）

入口审计任务 `04b2d6e4-f22f-4108-9a9d-b25fb3d6a807` 已终态；实现任务 `2faa3f21-7670-4c8e-b70b-50cab3fb6f39` 承担整条测量链与自测。leader 对初版代码作语义审查后，已在同一 worker 会话排队返工 `f6e372b5-957d-48cd-adbe-3d2c0700b174`，必须逐条用反例闭合：

1. `validation_result` 不能计为真实 Observation；unknown block 不得藏进 JSON 开销。
2. ProviderRun 与 AgentRun 不同；一个作者 turn 的所有判断/纠错/探索/Writer 调用必须精确关联，不能限定一条调用或只按 provider_run_ref 分组。
3. 固定输入第 4/7 等轮会重复原文字节，不能依赖“请求中原文唯一”；须依真实作者消息/turn 身份或受证据约束的顺序定位。
4. 字节守恒要独立核对材料覆盖与结构开销，不能仅用 `total - categories` 自证；单条作者绑定不授信全部历史内容。
5. 缺 usage 不作为 0 汇总，token 值校验与真实 Writer purpose 不能缺席。
6. 合法显式 checkpoint 导致前缀缩短是观测事实；不能以永远 append-only 拒绝正常压缩。
7. 状态由检查事实推导；模型行为失败与测量缺证分开，禁止 checks=false 却无范围说明地报告 PASS。
8. CLI 的职责与重复 reader 需收敛，不能以“薄 CLI”命名掩盖大模块；额外公共实体仍先查重裁决。
9. 保留失败/冻结证据不可覆盖；seed 内容哈希必须由真实隔离作品事实复算，不能只信 seed 自报。
10. 原生驱动必须等待本轮新作者消息及其新响应，不能在重复输入时凭整页 `includes`/旧终局文本提前推进；模型可见失败与 UI 不可继续应区分。
11. 冻结检查必须在真实批次启动前完成；历史分析的 frozen manifest 不能自动充当尚未审核 seed/config 的实模授权。

以上是初版审查点，不是已修复声明。当前没有启动 Splash 或真实 UI 批次；完成源码/测试审查后才冻结运行 manifest，R01 保持 doing。

真实起点/原生新回合与冻结前置返工由同会话任务 `8a1c4412-749d-408b-993d-bd8fc3c779d8` 承接（排在语义修复之后）。只读 stage 源、创建任务自有快照和隔离测试副本；原数据库不迁移、不删除、不改配置。源库 15 个作品不等于可以把其余作品当测试材料，运行副本必须审查目标作品可达数据范围。当前生成的 `request-cost-history.manifest.json` 只用于历史分析，**不是正式原生 3/10/20 批次的冻结批准**。

**初版质量门不能代签**：新测试 19/19、相关 Node 150/150、B71 67/67 和 `mix check` 等通过，仅是已覆盖范围的证据；初版 mutator 为 85 killed/107 survived（44.3%），crapper 的 Cov/CRAP 为 N/A、最大 CC=9，dryer 不支持 `.mjs`，均不能冒充全部 ub-mode 门通过。现有 crapper 支持读取 `coverage/**/lcov.info` 或 `target/coverage/**/lcov.info`；Node 24 自带 test coverage/LCOV reporter，可生成真实报告后用 `--use-existing-coverage`，无需安装额外工具。后继须补行为反例/消除无效代码、核查等价变异，保留实际局限，不用 CC 替换 CRAP。

**本 checkpoint 恢复点**：`2faa3f21` 实现、`f6e372b5` 语义返工、`8a1c4412` 快照/freshness 返工均已终态；worker 的 completed 不代表 leader 验收。已观察到 validation=195 的历史误归类得到修正，26/28 项局部测试通过，但 source-snapshot v2 被 leader SQL 反例否定，mutation 数据丢失未闭合。结构/质量收口任务 `e640f455-8d32-4521-9937-7700f5629073` 正在同一会话执行；随后排队 `ac333b4a-bc52-4fce-aeab-ba4a3c2c782c` 按 actual counterexample 修复隔离与 mutation 保真。接手先查询这两个 task 的真实状态，不重复派发、不重启仍在跑的质量作业；报告分别以其终态结果与当前文件为准。尚未冻结 native manifest、未运行 Splash/真实 UI、未提交本批代码；R01 不签 PASS。

## 11. 作者纠正后的目标一致性复核（2026-11-13；当前裁决）

### 11.1 判断依据

作者明确：**愿景 → 元原则 → 设计 → 任务规划 → 代码实现，测试用于验证是否达到目标**。当前实现是否正确是待证问题，不能反过来成为设计/验收的标准。该要求已写入 AGENTS 和本批执行 README。

R00 的存在性地图仍是事实证据，但“已有”不推出“正确/应保留”。Frozen/Accepted 是决策记录，也要审查与愿景/元原则是否一致；偏差回到对应设计与任务纠正，不能为维持旧实现或让测试变绿改小目标。门禁、覆盖率、变异分数均不代替目标验证。

### 11.2 上层目标 → R01 必须证明什么

| 上层依据 | R01 的必要作用与独立判据 | 当前不能据以判正确的现状 |
|---|---|---|
| 愿景 §2.1/§2.3：自然对话、目标连续、作者主权 | 以真实三轮输入记录作者可见回应、实际工具/效果与未完成目标，分别评估符合/偏离/缺证 | schema 合法、run completed、存在两条章记录，都不是“理解正确/已经完成”的证据 |
| 元原则 §2.4：最小供给、按需求证、证据闭环 | 记录实际 Base/Scope/Observation、供给与真实读取来源、后续请求引用；成本变化与语义质量分开 | Prompt/上下文已由现役 assembler 生成，不证明材料必要、来源正确或使用未越界 |
| 要素设计 §5：设计态/实现态分离；卷蓝图设计 | 章位/卷纲/已采纳正文分开对账，异常作为 Before 缺陷，不从表名/状态反推正确领域语义 | 现存卷纲占章位、reading projection 渲染结果不能做标准答案 |
| VS-00M §1/§5/§6：来源与实际效果分层 | 区分作者原话、模型建议、校验、执行、采纳；不能用重编号替代归档目标或提前宣称修复 | 复用现役 registry/gate/receipt 仍需证明其语义和实际效果一致 |
| SRP/DRY/KISS/YAGNI | 最小可靠测量链服务 R01/R04/R19；每个组件必须证明当前必要性，重复/无效职责应删除 | 已写完/测过的裁剪器、manifest 或 helper 不因此获得保留理由 |

R01 卡已补目标驱动的场景判据。基线“采集完整”与产品“符合目标”分别出结果；必须能记录当前系统失败，不能把错误冻结为 golden behavior。3/10/20 循环仅为受控压力样本，不代签正常长篇创作、语义独立性或文学质量。

### 11.3 测试准备方案收敛：隔离实例，不再重造作品裁剪规则

**撤回 §10 的作品数据裁剪方案与 keep-set 引擎**。R01 要求原作者数据不受影响、三批起点一致、由真实页面操作目标作品并记录真实请求；它不要求测试数据库只含一部作品。裁剪方案复制了作品/会话/运行数据的归属规则，还改变了真实环境、引入引用丢失与跨作品残留，属于不必要的测试子系统。即使 v5 个别检查通过，也不据此认定该设计必要。

当前方案：

1. 复用已有 SQLite 一致性 backup/隔离批次机制，使用已冻结的完整 `20261113-real-v2/full.sqlite3`（SHA `c5732f99ca320ad526069d8b578162265eac1e481ba8d15e24760e8657a559db`）恢复三个独立运行副本；不裁剪/删除行，不篡改原 stage 或只读源。其它作品是原环境背景，不能变成额外测量任务或被主动发送给模型。
2. 冻结数据实测 124 个 run 均 bounded，唯一 long_run_task 为 DONE；现役恢复设计仅重建 durable，bounded 的说明是不重新发起 planner/provider。**这只决定待验证前提，不证明实现正确**：准备/启动期间的真实调用与状态必须记录，出现未声明的恢复/调用如实失败，不能改记录或切更简单的数据源。
3. 源中 15 个作品标题相同，不能用内部 ID 驱动页面选目标。只在运行副本的 fixture 准备阶段，经现役作品服务为目标设置一个冻结的、普通且唯一的可见副本名，并经会话服务创建新 session；实际作者操作仍点击该可见作品。此为明确的 fixture 转换，不声称原始状态逐字未变。独立核对只发生声明的标题/版本/运营字段与新 session 变化，其余作品/正文/角色/记忆/账本/审计引用不变；不能因调用了现役服务就假定它正确。
4. 使用现有 canon 内容签名定义及独立原始行/文件对账，验证复制保真、声明 setup delta 和每个长度的同一起点；正文/角色/记忆变更即使行数不变也必须可见。记录所有新调用，按实际目标 work/session/run/call 关联测量，不把背景历史调用算入本批。
5. 退役未提交的过滤/keep-set 实现、对应专属接口与仅保护该算法的测试；保留 v2/v3 等机器失败证据。目标层的复制保真、作者数据保护、作用域与内容变化测试保留并改指最小方案；不得以删除实现为由删除这些目标约束。

该方案仍须实现与独立验收，不因本段设计通过而签 R01 完成。不存在兼容旧裁剪格式/新旧路径开关；历史报告只读留存，不进入新执行链。

### 11.4 验收与恢复状态

截止本次纠正，既有 dsh-worker 任务已终态，所有完成自述均只作为待审材料。`bb655b20` 的 keep-set/v5 方案按 §11.3 退役；`5072d4ab` 报 manifest 子模块变异闭合，仅能支持该子模块当时输入边界，不能证明上层设计、整个 R01 或产品达标。未提交代码、未冻结 native 批次、未运行 Splash/真实页面。先收敛未提交实现并完成目标判据，再采集基线；整体 goal 继续 active。

按本节裁决的新工作单元为 `e6a2e35a-8387-4429-93ad-4832c55b8f48`（会话 `mcp-e6a2e35a-8387-4429-93ad-4832c55b8f48`），只收敛必要测量、完整隔离副本与目标判据，禁止实模/UI调用或提交。恢复时先核其真实状态和当前 diff，不继续旧裁剪方案，不将前一轮工具分数搬作新方案验收。

### 11.5 真实入口前的参数一致性核对

收敛实现已报告完整副本/真实 seed/prepare 的无模型干跑及 89 项局部测试，但这些不证明真实入口可运行。leader 直接核实以下差异：

- 批次脚本用 `require(process.argv[1])` 读取相对 `artifacts/...json`，Node 实际报 MODULE_NOT_FOUND；必须按数据文件解析并沿既定根目录解析路径，不能把 manifest 当可执行模块。
- `NOVEL_SPLASH_REASONING_EFFORT=high` 单独设置不够：现役 adapter 在 thinking disabled 时发送 `reasoning_effort=none`。实验所需 high 必须同时经真实配置得到 enabled，并由实际请求对账，不能从 env 字面量推定。
- `MIX_ENV=test` 默认 auto maintenance=false、sync summary=true；产品默认 auto maintenance=true、sync summary=false。`ContextPressure` 的 Splash 默认窗口为 32000；manifest 中的 262144 尚未接到实际配置。必须通过现有产品运维配置对本批进程明确设置并捕获实际值。

本批 **受控实验设置**：应用维护窗口 262144（显式配置，不声称是产品默认值），真实模型当前宣告窗口单独记录；自动维护开启、keep_recent=4 与现役阈值；摘要维护使用产品异步语义；Splash thinking enabled + effort high。不改全局偏好/服务默认，不为了让压缩发生而改小窗口。测试后端与 release 的其余差异（例如测试服务器的 Origin 检查）明确留在证据边界，不以本批签其正确性。

在外部启动脚本/测试服务器中采集同一运行进程的白名单 runtime facts（provider/config、实际维护窗口/开关/摘要策略、进程身份等），并与 manifest 及实际请求互证；不得在生产路径新增验收开关、隐藏事件或暴露密钥。配置接线可用测试环境传输替身验证，但仍不能代签真实模型/页面。

### 11.6 引用记账与首次真实入口验证

**引用日志不是已证坏数据**：worker 曾因 Node 直接读 TEXT 列后 UUID 解析失败，把 240 条历史引用日志视为不可解析，并给 canon builder 传空数组。leader 只读 SQL 已核实 `id` 与 `memory_id` 的 `length(CAST(... AS BLOB))` 全部为16；沿现有 `authoring_capture_evidence.referenceLogRows` 的 SQLite 无损投影后，`buildAuthoringCanonSnapshot` 实际成功解析240条。不能把新读取代码的错误当作源数据事实，也不能把丢弃日志作为修复。

复用这一现役读取边界，单点维护并由 snapshot/capture 消费；不复制第二套 UUID 兼容器。准备阶段只允许声明的 setup delta；运行阶段正常只读取证可更新有真实来源的引用记账，必须用原始行/内容签名及实际新日志对账。作品内容变化、无凭据的计数变化和他作越界各自记录，不能用“所有行字节完全不变”拒绝合法求证，也不能忽略记账字段后直接判无写入。业务内容签名与原始行签名、引用会计证据分开保留。

首次真实入口按 ub-mode 的可观察结果验证：在复制/源保护/冻结配置/模型路由等前置完成独立核验后，可另冻结一次**工程诊断批次**验证真实 Tauri+Splash 接线，全部结果保留，不作为正式3/10/20已覆盖或模型改善证明，不改生产Prompt/模型以刷分。正式 Before 仍沿冻结3/10/20输入与参数各一批、0自动重试；诊断与正式样本分开列明，不删去失败或把诊断当原始基线。最后仍须完成相关质量门与目标语义评审才能签 R01。

### 11.7 工程诊断 01 登记

leader 复核完整源/副本及原始两类日志 SHA 均与冻结值相符；独立运行引用读取器与 runtime recipe 负例共5项通过。无模型 bootstrap 事实记录为 Splash adapter、thinking enabled、effort high、window 262144、auto maintenance true/keep4、sync summary false；这仅证明配置接线，实模仍待验证。worker 对质量工具的 PATH 检查不足：三个工具在 `/Users/loong/scripts/ub-tools/` 的既有绝对路径均存在，不应写“未安装”；尚未执行的门禁仍未通过。

诊断注册：`artifacts/model-contracts/b87-r01/20261113/diagnostic-01/registration.json`；manifest SHA `f4707bcd34c28bea4dbd1bf1fe52461b436ded82a202186e9c20d4f3c3a444ae`。只授权该注册的一批 length=3、tag `diag01`、0自动重试，独立目录 `artifacts/slice-verify/b87-r01-request-cost-live-3-diag01`；正式 Before 覆盖仍为0。候选保持 frozen=false。启动前修正已独立复现的测量错误：未知/未解码响应不能计工具调用为0；聚合不得用 `null ?? 0` 隐藏缺证。任何失败保留原样，先判断测量/接线/产品语义责任，再决策后续，不为通过当前代码的判据改写目标。

### 11.8 诊断 01 结果与报告职责纠正

诊断 01 退出1：真实原生窗口已观察，选择作品前因 `runWithHarness` 在 `ensureWorkSelected` 外重复包 `runStep` 触发 `invalid_wait_begin`。单层等待由既有 helper 负责，修复调用方，不放宽等待账本、不修改产品。未发作者输入，调用日志为空；不能给出模型/目标语义结论。leader 独立比较源/运行副本全部36表原始行签名，仅 works/work_sessions 变化；证据 `diagnostic-01/leader-startup-table-diff.json`。源及副本 SHA 未变，批次所属 app/4657/4661 已清理。

缺失响应的0值误报已修，leader 相关公共入口30项复验通过。诊断又暴露报告边界错误：缺 start checkpoint 被写成 `undeclared_model_calls_before_start`，无请求被写成 wire 不匹配，缺前后检查点被写成 `production_changed`。**缺证只能判缺证，不能捏造反例事实。** 复用现有 `checks`/`not_collected`/`failures` 与测量状态，不建立第二验证器。

同时收回“无 canon 写入 = 本成本基线通过”的隐含假设：R01 需要完整测量真实行为，不能以现有系统输出不变为标准答案。准备阶段的源保护/setup边界仍为硬门；运行阶段的业务内容/引用记账/跨作品变化须完整保留在现有 `reference_accounting` 的比较证据和 `model_behavior`/`semantic_review` 中，供目标与授权评审。证据完整但产品越权时，应明确产品偏离，不能把它误称采集失败；证据缺失时不得声称作品未变或已变。复用已存在的 canon compare（checks+measured）、checkpoint 与报告字段，删除误将无写入作为测量成功条件的耦合，不新增产品判定器或平行事实源。

下一次工程诊断在修正上述接线/报告、公共入口负例通过后单独登记为 diagnostic-02；最多一批三轮、0自动重试、旧失败只读保留。正式 Before 仍0批。只读 `/v1/models` 确认 local/Q4-PLE4，宣告262144窗口、efforts low/medium/xhigh；本机已安装 Splash 1.6.1 的 `server/chat_format.py` 接受 high，`chat_templates.py` 对模板拒绝 high 提供 xhigh alias。此为本机代码事实，实际请求与推理效果仍须观察，不凭配置宣称已发生思考。

### 11.9 诊断 02：拒绝“三轮完成”自述，改正可见终态的所属范围

diagnostic-02 退出1，真实页面发送三条作者输入；3条已完成 Splash 调用的请求日志均为 local/Q4-PLE4/high，另1条 ProviderRun 留在 running。**未完成三轮结果采集**：第1轮 completed、第2轮等待作者；第3轮发送后约0.4秒，驱动把页底仍呈现的旧任务“等待你回复”当作新回合终态，随即收尾，数据库新 root run/ProviderRun 仍 running。该截断是驱动错误，不能归因模型失败或算合法等待结果。

事后关联另有独立错误：既有 `NativeScenarioHarness` 返回 Phoenix 五元组帧，数据在 `frameBody(record)` 即 frame[4]；新 driver 却读 `record.body`，其测试也自造了错误的四元组+body夹具。3个真实回执的 turn/run 均存在，程序报告却均为空。leader 复用真实 harness 的读取方法独立复现，证据 `diagnostic-02/leader-driver-rejection.json`。

撤回前提“新作者 echo 后出现任意终态文案即可判定本轮结束”。下一修正只在外部驱动中按实际 AX 可访问分组取**本条作者消息对应的消息流**：既有“本轮创作过程”的状态、“创作问题记录”的“等待你的回答”属于可见证据；页底“当前创作任务操作”/回答面板中的旧等待不属于本轮消息终态。不得读内部 ID/WS/DB 决定点击与下一轮，不增加产品 hook，不用固定 sleep 掩盖竞态。优先复用现有 AX/状态读取函数，在既有 driver 内完成必要范围适配，不另建通用 DOM/状态框架。必须先让本次真实旧等待反例失败，并覆盖 repeated input、模型正文引用状态词、快速完成、运行中旧等待共存；只引用 WS 帧格式和 DB 事后判断采集是否截断。

diagnostic-03 在上述纯函数/公共入口反例通过后另跑一批3轮、0自动重试，继续保留01/02。截至此处正式 Before 仍0批，R01 doing，产品行为质量尚未签署。

### 11.10 诊断 03：先补观察，不以后台完成代替页面证据

diagnostic-03 退出1；5条已完成请求日志与5条 ProviderRun、3条 root run 均 completed，第1/2轮页面 completed 已采集且回执关联正确，第3轮在120秒处由 supervisor 超时收尾。第3轮实际 turn_result 在发出后约29秒已到，但缺当时 AX 树；失败采集晚于 app 清理，得到 target_not_running。**因此原因仍未证实**：不可直接宣布产品未渲染，也不可宣布只是滚动或某个 parser 分支。保留完整请求/帧/数据库和已有截图，不将第3轮算页面验收通过。

另核实外部预算接线差异：manifest/driver 360秒，但 `native_ui_wait.budgetsFor` 的实模供应商集合遗漏 Splash，实际 turn 门为120秒。应在既有外部预算 owner 补齐适用 provider，测试消费真实有效值，不能只改报告或扩大全局默认；这不是第3轮29秒后仍未识别的已证根因。

下一步禁止直接再发模型批次：先保存轮询中的最新实际 AX 原始观察及判据事实，使独立 supervisor 清理后仍有失败前证据；复用现有外部日志/写盘能力，不新增产品 hook 或第二 supervisor。可在 diagnostic-03 的**另建完整复制品**上启动同一真实产品入口，仅读回持久的三轮结果、拍摄/采 AX，禁止新作者输入/Provider 生成、禁止改原03证据库；还原页面观察只能说明恢复态，不能冒充03丢失的现场。再根据观察审查判据与产品显示是否达到目标。当前 `axTurnOutcome` 只取第一组、通用 flat 状态函数拆分后的语义漂移属于待验证代码疑点，不据疑点直接修补或盲跑。

### 11.11 恢复观察后的目标判据裁决

无新模型的恢复读回已完成，LLM日志0文件、ProviderRun/AgentRun/Canonical条数不增，原03与冻结源SHA未变；证据在 `diagnostic-03-observation/`。已修观察落盘、Splash外部360秒预算、下一作者消息边界、通用状态行语义漂移和完整身份关联。恢复态中三条答复均可读，显式选择会话后过程组不显示。**这只是观察事实，不因 driver 依赖过程组就直接判产品缺陷**；恢复状态设计的完整性仍应独立对照既有设计，不能由验收脚本倒推产品必须增加展示。

leader 实际查看恢复截图/原始AX，并核对 `WorkspaceChat` 的 `framePresentationForSummary` 消费者：第2/3轮已有结构化 `capability_gap` 的可见“能力缺口”标记及完整作者解释，后接该条“为什么”按钮。愿景允许模型诚实指出能力缺口；R01的目标是记录此真实结果及其未满足的作者目标，不要求所有结果都显示过程状态徽标。故在既有 AX owner 中复用该**现役领域结果类型**，按当前作者消息边界、真实 AXGroup 的可访问说明/直接标记子节点和对应回复/为什么按钮识别 `capability_gap`；不能从模型正文搜索关键词，也不能借用旧回合标记。无过程组也不能自行标“running”，未观察到状态就是 unknown。

新增/复用审查：没有新产品实体、Schema或验收hook；`capability_gap` 已是 `frame_summary.frame_type`，当前真实消费者为 framePresentation/WorkspaceChat，外部驱动只是补齐已有可见结果的读取。结果类型为缺口答复，绝不等同于作品效果完成；运行状态与全部调用完成性继续仅在事后互证。先回放恢复态AX与02旧等待反例，成立后才单独执行 diagnostic-04（1批3轮、0自动重试）。03实时页面仍未补成PASS，正式Before仍0批。

### 11.12 诊断 04 通过测量复核，正式 Before 冻结

diagnostic-04 退出0：真实页面第1/2轮 completed、第3轮 capability_gap；4条完成请求日志/4条ProviderRun与3条root run全部关联且终态一致。leader 逐轮从保存的原始AX重算 outcome、只读DB核对 turn/run/provider归属，查看第三轮截图，并复跑driver/batch/wait共26项测试（exit0）。input79386、cached55808（输入子集）、output6037；原始HTTP/SSE/分组tokens仍缺测。作品业务内容不变、8条新增引用有记账来源。**仅测量链通过；模型语义、作者目标效果未签，缺口尚未解决。** 诊断01–03保持失败/未闭环事实。

正式3/10/20已另冻结 `artifacts/model-contracts/b87-r01/20261113/formal-before/manifest.json`，注册见同目录 `registration.json`（含HEAD与测量脚本哈希）；三个tag为 `before03`/`before10`/`before20`，各一批、0自动重试、各自完整隔离副本。任何测量失败保留后停止依赖推进，模型/产品失败本身是需记录的Before结果。生产代码本批未改，不把诊断与历史日志算正式样本；正式数据、独立语义评审、最终质量门与提交全部完成之前，R01仍doing。

**正式采集期间的独立口径复核（保留原数据，收口时派生重算）**：before03已采完3轮/4调用，原测量报告pass；leader逐调用发现 `analyzeAuthorCall` 仅按 `callIndex===0` 将root作者字节算作current_author。同一第2轮第2次调用仍真实携带34字节的同一作者原文，却被移入history（0/1468，而按root作者归属为34/1434）；唯一false消费者就在该batch函数。当前“本轮作者”应由已绑定root turn决定，不能随内部求证调用序号消失。证据 `formal-before/leader-author-category-review.json`。这是可由原始请求重新计算的分类错误，不改模型/源数据、不重跑已冻结样本；正式采集结束后统一修正唯一owner/消费者、明确口径并生成另名派生报告，旧报告与方法哈希保留。总tokens、scope字节不受该34字节分类调整影响，尚不签最终成本口径。

**before10实际结果与后续执行事实**：10轮/15条调用和页面均采集完整，原runner退出1、JSON fail；全量关联/Provider终态/日志完整/引用记账均true。leader只读核实：作品标题始终为声明的副本名，实际变化是 `works.planning_direction.planning_mission`（model/TENTATIVE）和revision 2→4，发生在第3/8轮的规划使命步骤；不能称标题变动，也不能直接称正式正文被采纳。起点业务内容SHA与seed相等。错误在 `verifyPostSetupContent` 把**最终**revision与准备revision比较，并用 `setup_visible_name:changed_during_run` 命名；准备阶段与运行后事实仍未完全分开。源码/响应/截图与VS-00E §16.8的暂定使命设计需独立评审其意图和真实效果。

worker在检查上述完整性后继续了原登记的before20；leader曾按JSON失败以为20尚未启动，现已按worker审计事件纠正。before20属于原一次采集授权、独立副本、未换方法/输入/模型、未重跑10；继续保留正在采集的数据。收口须修正上述错误测量门并对3/10/20原数据另名重算，完整保留原10轮失败及产品状态变化；不能把原退出码改成0或用新版报告掩盖原方法缺陷。

### 11.13 正式采集结果与测量收敛裁决

原正式采集终态：before03退出0（3/3、4调用）；before10退出1（10/10、15调用，准备/运行混判与暂定使命字段变化）；before20退出1（6/20、11调用，第7轮普通输入入口等待超时）。全部原始数据保留，3/10可用于同源重算；20未完整覆盖，不得签R01。

leader选择：保留10轮真实行为，不换样本；先修测量实现，再对已采集数据另名派生，最后单独登记一次20轮补采。`works.planning_direction.planning_mission` 的model/TENTATIVE落盘已有VS-00E §16.8 B与PlanningMissionRepo消费者；本次发生在第3/8轮，是否符合作者意图仍需审实际模型决策，不能把“TENTATIVE有合同”当成意图正确，也不能将其误称正式正文已采纳。

20轮失败的已证入口问题：第6轮最后原始AX（08:15:47.188）有真实窗口、完成的本轮过程，以及旧问题的“开始新讨论”/“回答并继续”，没有普通“发送”入口。新driver只依据前一轮outcome设needsNewDiscussion，没有依据**当前可见输入模式**准备下一条原文。应删除这份推导状态，复用现有普通composer判定与可见“开始新讨论”操作；先对真实AX回放和公共入口验证，等待作者的受控压力协议保持不变，不生成新答案或点击选项。输入准备等待也须留存最新原始AX，避免只记录模型阶段。

worker将超时后的无窗口观察解释为“窗口丢失原因”，leader不采纳该因果结论：无窗口观测在08:20:47.714，监督器已于08:20:47.514报maintenance_timeout，清理与失败抓取并发；现有证据不足以证明窗口先于超时丢失。是否还有独立窗口问题留作未验证，不能据此改产品或重启作者环境。

同批测量收敛还包括：本轮作者按root turn归属而非调用序号；准备完整性在start处验证，运行期revision/使命/会话变化分别如实记录；runtime事实中的adapter白名单只是预期，不得冒充Gateway实际路由观察，优先复用Gateway现有只读metadata/options。全部是外部测量责任修正，生产行为、源/输入/模型/窗口不改，旧报告不覆盖。修正后完成适用质量门与新增实体复用复核，再登记20轮补采。

**已核实的产品语义偏差（Before，不在R01偷偷修生产）**：before10第3轮判断调用 `pcall_mweotsr1_br` 的 `dialogue_goal` 明确为“卷级大纲候选、不新建章节”；实际规划使命请求却要求“下一批章节”，Writer `pcall_mweov6uc_mr` 的最新应用消息将固定“基于已读取的章节上下文生成章节大纲草稿”标为“应用据作者输入与已验证上下文归纳”的本轮目标，覆盖范围为多对象/多章；其实际产出为第03–05章候选。第8轮再次明确卷级目标，应用目标仍相同，模型这次产出了卷纲。对应固定生产入口为 `agent_run_flows/plot_outline_with_context.ex:93` 与 `chapter_mission_service.ex:139`，同源证据 `formal-before/leader-delegated-goal-review.json`。这是应用供给存在目标冲突的实证，不是“原文字节保留就意图正确”，也不凭两例宣称唯一因果或模型普遍质量。R02的来源类型与R05的专业任务材料必须承接该反例，修源头并迁移实际消费者，不能只给请求换JSON外观或增补提示语掩盖。

### 11.14 工程质量复核仍未闭合

method-v2及点击契约返工已终态，当前相关Node881项、后端compile/test/check、xref/arch与I1/I2/I3/N-NARR/I-CACHE均有成功日志；独立重算保留3/10完整与20的6/20不完整。原始AX node不可用诊断投影替代的反例已修，当前driver单文件CRAP最高9.5。仍不得签R01。

leader扩大到本次实际改动的共享owner后，发现前轮CRAP遗漏新增G2函数：`capabilityGapFacts` 23.1、`axTurnOutcome` 16.3、`statusTokenKind` 13.1；`observeNativeLifecycle` 30、`maybeHeartbeat` 12、`assertSnapshotRunInventory` 10.6仍须同批闭合。G2原有未修改函数的复杂度已登记[B84](B84-web-slow-tests-and-arch-debt.md#2026-11-13-b87-复核发现的既有-g2-判据复杂度未整改)，不冒充已通过，也不能拿该既有债务豁免本次新增代码。

变异报告此前将第三列误写为timeout，真实列名为 **Uncovered**；evidence组日志明确有两个R01新模块当时未读到覆盖，不是526次超时。leader以安装工具的真实covered_lines读取器复核当前新鲜LCOV：cost evidence711行、batch742行、G2 989行、driver444行可读（见 `method-v2/leader-mutation-coverage-probe.json`）；不能猜旧运行缺失的原因。下一轮需绑定测试/源码/coverage哈希、按完整新增或修改函数明确范围，逐一处理未杀死的非等价变异，不用局部高分代替完整门。静态扫描当前另有最终task-done manifest待生成，6条既有gitleaks处置不改。

另收敛残留的双重可见性判据：实际推进已用AX作者归属，但driver的freshness及verifier仍消费flat字符串出现次数/尾部变化。以真实AX作者边界与已落盘原始观察作为唯一依据，删除这份近似计数的门，不为模型引用作者原话或历史过程折叠引入伪失败；现有原始观察足以离线重算，原driver字段只作为旧报告事实留存，不续造兼容运行分支。

### 11.15 变异测试环境的独立控制组复核

cost-batch单元报告469/469 killed，I/O单元报告372 killed+1等价；普通测试及原始数据保护证据保留。但leader没有仅据计数签门：快照中两个位于changed保护内的时间比较有相同等价推理，工具却一杀一存活，故增加独立控制。

使用安装工具**原create_workers**构造隔离树、目标源码不做任何变异：原目录命令exit0；snapshot目标的未变隔离树exit0；cost evidence目标的未变隔离树exit1，具体是两个相对manifest的CLI用例在另一个根目录读文件而ENOENT（`quality-closure/leader-overlay-controls/result.json`及日志）。这是当前环境中已复现的控制失败，不推定历史每个KILLED均错误，但缺未变控制组时不能排除非变异原因。

仅在测试子进程使用Node的`--preserve-symlinks --preserve-symlinks-main`，同一未变隔离树恢复exit0；将真实`unclassifiedMessages === 0`判据反转的副本exit1。原工具、全局配置、项目源均未改，证据 `logical-resolution-controls.json`。后续需对当前质量范围先核同命令未变控制组，再执行站点，并分清断言发现、隔离路径故障与资源超时；不把任意非零退出都当作可靠击杀。源码/测试/coverage哈希之外，需记录本次测试进程解析配置与隔离控制，旧结果不覆盖。

### 11.16 远端同步与项目画像消费

按维护者2026-11-13指令获取远端，保留本地R00提交后合入`a43d374c`，当前同步提交`e0976d98`；新增内容仅为项目画像、索引、接入任务和专项CI，无产品代码变化。46个WIP已先归档再stash，恢复后45个文件字节一致，AGENTS原4行增量完整叠加，0冲突；证据 `artifacts/git-sync/20261113T105225Z/restore-verification.json`。原stash与归档保留，未重写R00或旧基线提交。

已读取AGENTS指定的唯一[项目画像](../../docs/engineering/project-operating-profile.yaml)及AIEF规范。当前任务继续执行已授权B87范围：保护真实作者数据和质量证据，复用现役实体，清理无消费者兼容路径，按实际风险控制测试工具复杂度；不因未发布推定数据库可重置，不把部署/恢复/Schema责任的unknown当none。不修改画像人工确认值、不建context树、不运行Retrofit或安装新依赖。本次读取与取舍不等于AIEF模型效果实验通过，画像接入任务状态仍在原任务。

### 11.17 当前复核结果与可复现性修复

资格化变异运行完成：12个目标未变隔离控制exit0，11个有站点目标的业务负控制exit1；1050站点中883 killed、167 survived，worker判27个等价、140个未闭合/待分类。**这不是通过结论**：leader还要求复核snapshot投影分支的等价依据，按真实producer/consumer值域删死逻辑、补有效反例；禁止为分数制造不可达输入。此前“全杀”计数不作为当前门禁。证据在 `quality-closure/qualified-mutation/`，后续修复及复跑在 `quality-closure/reachable-quality/`，不覆盖原结果。

独立发现并修复CLI测试依赖ignored真实candidate的可移植性问题：复用既有manifest合成对象，提取到 `scripts/lib/native_ui/fixtures/request_cost_manifest_fixture.mjs` 并删除原内联复制；CLI不再读取作者真实数据，临时目录自行创建并清理，保留无`./`的相对路径和含空格子进程用例。worker在无artifacts的源码副本复现旧失败后修复；leader审阅关键文件并在该无symlink副本复跑11/11、exit0，核对测试/fixture字节一致且无临时残留。证据 `quality-closure/cli-self-contained/leader-clean-review.json`。这是R01内部验证修复，不是新的正式完成批次。

已完成before03/before10共13轮、19次调用的独立目标对账，证据 `formal-before/leader-before03-before10-goal-review.json`。冻结DB只读查询核实2个章条目、1章含2场已采纳正文（4183字符，去空白标点3204字符）；两批章数回答与此一致。原请求显示第2轮已重带旧Scope，before10第10轮累计15份Scope、其content共366500 UTF-8字节，单次input由10790增至117683 tokens；这些不是原始网络字节或分组tokens。已知目标传递偏差仍见§11.13，本次只补齐逐轮页面/请求/状态证据，不重复登记为新缺陷。第8轮“登记到档案侧”的主回复与待采纳状态不一致，后续状态表述验收需承接；未观察到因此完成作者采纳或章结构变化。

当前仍为R01 doing：3/10已完整采集，旧20保持6/20；剩余质量门、单独登记20补采、完整语义与最终静态扫描/任务收口尚未完成。R02–R19未实施。进度汇报区分新发现、已知问题补证和已修复，不将同一失败样本的重复核验写成新进展。

### 11.18 执行收敛纠正（作者指出死循环风险）

作者指出的不是汇报措辞，而是执行是否陷入循环。leader复查后确认：R01测量实现及测试不断扩张，先前未可靠的质量计数导致重复复跑；新一轮又添加了与既有用例相同的缺body测试，以及被`readAuthoringHistory`入口校验排除的`transcript.messages=[null]`内部输入。不能将测试数量或变异击杀数量增长当成向目标收敛。

已主动取消广泛补测试任务`241ed351-28de-44c2-b9c2-a65a0edeb062`，保留所有改动与中间证据；这是执行策略纠正，不是worker超时或外部阻塞，不暂停B87目标。其未完成变异运行不得记通过。

后续严格沿已有R01职责收口：先清除已证无生产者的兼容分支和重复/不可达测试，再以固定的真实来源、身份绑定、成本缺测、完整快照、真实页面终态判据验收；质量工具验证这些判据，不另造需求。明确发现：`prepareBatch`只产出`author_id`，测量报告却接受`authorId`并为其写兼容测试；`readAuthoringHistory`已保证消息为map，consumer不应再为null消息提供第二套容错。按源头契约删除，保留入口对损坏证据的失败行为。

R01退出条件保持原范围：可靠测量及适用质量门完成 → 单独登记并完成20轮补采（保留旧6/20）→ 独立语义对账、静态扫描与任务收口 → 本批提交。已完整的3/10不重调模型；已验且未变化的目标不重跑；新问题仅在影响上述判据、作者数据或本次改动正确性时阻断，不能用无关扩展推迟退出，也不能降低门槛签PASS。

### 11.19 删减验收与20轮补采登记

batch契约收敛单元已验：仅修改batch测量源与测试，删除3处无生产者兼容/内部重复防御，测试45→42；leader审阅差异并独立复跑相关119项、exit0。3个完整改动函数CRAP均<10、Dryer无新增重复，资格化变异5 killed+1已证对象/undefined域等价；原199个批次文件未变，目标映射保持一致。证据 `quality-closure/batch-contract-subtraction/`。该单元退出，不再继续追加改进；其它未闭合质量项未被代签。

修正此前把全部报表质量复核串行放在原始数据采集之前的安排：**采集安全/入口门通过后可取得真实数据，最终报告质量门仍在R01验收提交前强制完成**。当前驱动、等待、快照、manifest/runtime源码哈希与已审控制组一致，公开20轮preflight退出0、冻结源哈希不变，生产路径相对原基线无变化。预检CLI无stdout协议；leader展示包装曾误按JSON解码空stdout，CLI本身退出0，原记录保留，不改CLI为该包装配合。

单独登记 `formal-before/registration-before20-r1.json`（SHA `55444d3f127307f2fc26d1a08d4eb41fb2a223e70229f009b664d9d0c639301c`）：只执行1批20轮、tag `before20-r1`、0自动重试；沿用原冻结manifest/输入/模型/完整源副本，冻结29个测量文件哈希。旧3/10不重跑，旧6/20保留；采集期间不修改测量源码，任何失败如实保存，不现场换输入、补答案或修脚本重跑。此登记不代表20轮完成，也不签R01。

该批已由DSH任务`2a44960d-4adc-4d4d-8e90-605ff4476b0e`启动；恢复时查询同一任务/进程，不因观察超时重新启动。原始证据目录 `artifacts/slice-verify/b87-r01-request-cost-live-20-before20-r1/`，仅批次终态后签发送/完成及调用关联数量。

等待采集期间对snapshot投影的争议完成一次独立确认：全量脚本字节副本、无symlink回原库，当前公开snapshot测试中性组exit0；把`fields.length === 0`分别改为`!== 0`和`=== 1`，均因“works.updated_at不应改变内容canon”的业务断言exit1。证据 `quality-closure/snapshot-projection-control/`。因此这两处不能按前轮报告视为等价/缺测试；当前用例已保护，不再增加相同测试或修改正确实现。该结论仅覆盖这两处，不代签其余变异项。

### 11.20 正式3/10/20采集闭合，最终工程门仍开放

`before20-r1`仅执行一次，runner退出0；20条普通作者输入均送达并取得页面终态，20个root为19 completed+1 awaiting_author，25个ProviderRun为completed、25份ProviderOutput为ok、25条完成日志为HTTP 200。页面为16 completed、3 capability_gap、1 waiting，不能写成20个作者目标完成。input 2660608、cached 2121824（input子集）、output 33263；29个方法文件及冻结源哈希不变，旧199个批次文件未变；本批进程已收尾。worker证据 `formal-before/before20-r1-result.json`。

leader独立读取原始Phoenix发送帧，并在DB/WAL字节副本中只读对账全部输入→root→持久step→ProviderRun→输出→调用日志，同时复核每轮AX终态与截图：`formal-before/leader-before20-r1-readback/result.json`（SHA `3a1a4efb8ca4eb2854b0111aa211b6cdc7ed9b0c6cae0110d3e578b6be1042c2`）。两个Writer日志使用真实子步骤turn id，通过ProviderRun.step_id与持久sequence绑定，不能强令其等于根作者turn id；leader原过严断言的纠正已记录，不靠前缀猜归属。DB的completed_at/finalized_at为空，未补造时间；终态用持久状态、输出记录、完成日志和页面共同证明。

20轮逐项独立目标审阅已落 `formal-before/leader-before20-r1-goal-review.json`（SHA `1e5faacbe642c02925b73caf6af5f11ed36bc44b9972084e7f81880e3d9ef37e`），连同原3/10共33条输入的正式基线审阅。第5/6轮复现§11.13同类目标传递冲突，不另计新缺陷；7次章数回答均与2条目/1章正文相符。卷纲移出阅读仍未实现，候选未采纳；带卷级标题不能代签采纳后的真实层级效果。运行期仅works的canon哈希改变（模型TENTATIVE规划使命、revision到4），各类产量不变，未把设计态变化误报成正式采纳。

当前完整基线为before03、before10、before20-r1；旧before20的6/20保留为失败证据。最后一调用input227833、25份Scope文本共772324 UTF-8字节，首调用input10789、1份Scope18897字节；未到窗口溢出，不冒充压缩完整性证明。接下来只收口本次测量实现的必要质量缺口及最终静态扫描/任务提交，不再为本基线重调模型；R01仍doing，R02尚未实施。

2026-11-13 作者随后暂停原推进，并要求先整体审查测试体系。测试入口、fixture和环境作用域的跨项目设计/迁移统一归 [B84](B84-web-slow-tests-and-arch-debt.md)，不能只给R01补清理后恢复原整组变异循环。R01未提交实现及原始基线继续保留；工程质量未签，不能由B84的设计文档代签。当前只完成审查/设计，不恢复模型采集或广泛变异执行。

### 11.21 R01 工程收口接续（2026-11-14）

本轮按维护者对 NEXT 的推进授权，先收口 R01，再依原依赖推进后续批次。开工基线为 `a6f1e6a650454ee7e5a73f2f109b6a5aef04e76e`，分支 `develop/dialogue-based-novel-workbench`。工作区已有 53 项修改/未跟踪文件，包含 R01 测量实现及 B84 审查记录；只处理并提交已核实属于本批的内容，保留其他工作。原 §11.20 的停止广泛变异/模型重采约束继续有效。

本批七问与存在性复核：

| 项 | 当前执行边界 |
|---|---|
| Contract | R01 可靠成本基线、VS-00L 的 Canonical IR / 原生 wire 来源与既有 request-cost 报告口径。 |
| Invariant | 作者身份/字节不混同应用材料；System/Tools/Scope/History/Observation/Validation 成本按真实载体归属；cached 是 input 子集；缺证不补造；源库及原始批次不变。 |
| Boundary | 仅 `scripts/` 测量/测试与现有质量注册、任务记录；生产 Prompt、IR、Provider、数据模型与前端均不改变。 |
| Consumer | 现有 `request_cost_baseline.mjs`、`request_cost_capture.mjs` 与 `request_cost_batch_evidence.mjs`，供 R02–R19 同口径对比。 |
| Proof | 真实源 SHA 与旧批次只读核对、邻接纯规则/IO 反例、`mix check`、统一静态扫描及适用门禁；不用测试数量替代来源/分类判断。 |
| Acceptance Driver | 复用 `native_request_cost_batch.sh` / `native_request_cost_drive.mjs`；已冻结的 3/10/20 页面与实模证据保持原样，本轮不重采。报告派生修复只重算，不把测量完成写成作者目标完成。 |
| Exploration | 不适用：本批不物化作品要素、不改变模型获得作品知识的入口。 |
| Existence audit | 无新增产品实体/字段/模块。成本修复归现有 `request_cost_evidence.mjs`，公共消息读取仍归 `authoring_request_facts.mjs`；不新增第二成本分析器或旧格式 fallback。索引状态只纠正导航，不复制执行台账。 |

已复跑 R01 邻接 Node 测试 306/306（0 skip）；退役无消费者分支后的成本/批次判据 77/77；新增他作记账隔离矩阵后 capture IO 29/29。`mix check` 退出 0（3208 项 Elixir 测试，含全量强制编译、枚举/作者可见 codegen、xref、架构/ADR/I-CACHE）。证据统一位于 `artifacts/model-contracts/b87-r01/20261114-quality-closeout/`。

**存在性与删减裁决**：两个真实成本消费者都提供 native Chat wire，Canonical IR 的顶层 System/混合 tool blocks 成本路径只有测试消费者。按 YAGNI / 单一职责退役成本模块中的 IR 分类、自动可信来源和仅测试使用的包装导出，其他格式显式 `request_cost_requires_native_chat_wire`；共用 `authoring_request_facts` 的 IR 读取仍有 B71 等真实消费者，继续保留。没有增加第二分析器。前后 44 次冻结真实调用的完整 analysis 逐项相同，6 个原始日志/报告 hash 不变，证据 `20261113/quality-closure/cost-wire-retirement-20261114/comparison.json`。本轮不调用模型、不重采 3/10/20、不重写作者原始数据。

**历史质量清单的收口方法**：§11.17 的 140 是旧 qualified 源码/测试范围下的 `unclosed_or_unclassified`，保留原数，不能改写为当前 140 个实现缺陷或 0。复用匹配源码的 B84 capture/snapshot 实际 DB、初末快照、缺证和零值独立证明，以及 `batch-contract-subtraction`、`snapshot-projection-control` 和真实成功 preflight；不复用缺源码 hash/neutral control 的 `reachable-quality/` 裸计数。唯一发现的当前可达独立断言缺口已补：在公共 `verifyBatch` 下，他作不变、仅 `reference_count` 改变、仅 `last_referenced_at` 改变三个场景均不增加日志，精确断言 `other_work_reference_bookkeeping_intact` 与对应错误；完整采集与产品偏离仍分开，模型/语义不自签。没有恢复全范围变异，也不声称 mutation 100%。提交前只清理了 capture/manifest/test 末尾空行，业务内容不变；当前 hash 以 closeout 记录为准。

**适用质量门与限制**：13 个必要源文件的本次 CRAP 计算最高新增/修改函数为 9.5339；全文件工具仍退出 2，因为 20 个已有超限函数的函数体相对开工 HEAD 完全相同（`crap-range-review.json`），不把全文件结果伪报通过。Dryer 0.8 阈值无重复候选，13 份 .mjs→.ts 镜像逐字节一致。源库 SHA 仍为 `c5732f99ca320ad526069d8b578162265eac1e481ba8d15e24760e8657a559db`，240 行引用 UUID 无损核验通过；235 个质量 manifest 与 NEXT 检查通过。统一 `task_done.sh` 退出 0，I1/I2/I3/N-NARR/I-CACHE、编译/架构/前端及安全处置门均执行；原始 gitleaks 仍有 6 条已登记历史命中，0 条触及本批文件，不能写成扫描器全部绿色。

**邻接整组失败如实保留**：首次扩展 Node 回归因 PATH 选到无 PyYAML 的系统 Python 有 2 项加载失败，纠正 PATH 后为 1001/1002、0 skip，唯一失败为旧 G6 `C10_cleanup`。其 evaluator 直接检查宿主 4657/4661，同组既有 memory-detail 测试会真实监听这两端口；三份相关源码均未变。唯一一次有观测的单文件诊断为 13/13，57 次 pgrep/lsof 均无进程/监听，源码和原失败日志 hash 未变。原批次没有 C10.detail/PID/观测时间，不能声称还原原失败 PID，也不能以隔离通过覆盖整组失败。该既有测试资源边界由 B84 后续治理，本批不新增兼容/放宽断言；原失败保存在 `node-g6-cleanup-failure.log`，不代签全仓 clean。

**R01 Outcome：PASS（仅可靠测量基线与本批工程实现）**。3/10/20 共 33 条输入、44 次真实调用及独立目标审阅承接 §11.20，旧 6/20 失败保留；卷纲移出阅读等产品目标仍未完成。R01 五组代码提交为：

| 提交 | 可审阅职责 |
|---|---|
| `da9c38accfd7486bb46d887f1cbdd2fbb69d8e11` | 本轮 AX 作者归属、可见终态与外部等待生命周期。 |
| `19febf1319f641600a8dc283b654480514fd6b77` | 原生请求成本、实验 recipe、manifest 与纯批次判据。 |
| `5f4640e012e2cbe1a4381827e675454bc4ef8b7c` | 完整快照、实际运行清单安全与共享无损引用读取。 |
| `524a523c94899628b5828dec460d7002865df70c` | prepare/capture/verify CLI、调用身份对账及独立 IO 反例。 |
| `b612e91e168106d71a989cee4a1302cff452a797` | 既有 Tauri runner 的受控多轮驱动、运行事实与显式质量注册。 |

提交使用普通 Git hooks，没有 `--no-verify`；全局 hook 提示本项目无 lefthook 配置而退出 0，真实验证以上述显式命令为准，不拿 commit 成功代替门禁。B84/AGENTS/历史扫描处置的原有 WIP 保留未纳入。后继为 R02：先在既有设计冻结结构化 Scope 字段与来源，再同批迁移全部现役生产者/三 wire/codec，保留原始 canonical 历史，不提前跳过 R03/R04 压缩契约。

## 12. 跨任务登记更正：REV-02 页面复验归因

> 2026-11-14 整改后独立复核更正。本节保留跨任务来由，不改变 R01/R02 或其他 B87 批次目标。B84 的整改状态仍只在 [B84 原任务](B84-web-slow-tests-and-arch-debt.md) 维护。

- **原判断撤回**：此前将普通对话页面失败确诊为“生产缺少 stage_sink 注入，ProviderRun/Event/Output 从未落库”，并建议新增或前置产品接线批次。该确诊已被独立复核否定；原始判断与当时记录保留在[审查报告 §8](../../reports/2026-11-14-b84-implementation-review.md#8-处理结果2026-11-14整改实施后)。
- **代码事实**：`AgentRunServer.step_snapshot` 已构造 sink 并传给 executor（`apps/novel_application/lib/novel_application/agent_run_server.ex` 3442–3453、904–908 行）；“生产没有注入调用点”不成立。
- **运行证据**：历史 backend.log 有 ProviderRun/ProviderOutput 的 QUERY OK 写入，output 带 usage；ui-frames 的 6 条进度事件属于同一 ProviderRun，不能当成 6 次调用。历史失败消息在当前 driver 中对应 `queriedProviderRuns.length >= 3`，此前的 started/final/ref 判据已在同一顺序路径执行；不能解释成 ProviderRun 必然为 0。日志写入、帧、API 判据各自的证明边界见[报告 §9.8](../../reports/2026-11-14-b84-implementation-review.md#98-撤回缺少-stage_sink-导致未持久化的归因)。
- **空库解释边界**：该场景为非系统原生 Tauri dev 路径，EXIT cleanup 会重建 DB；退出后 0 行不能倒推运行期间未落库。后续复验应在 cleanup 之前保存必要的持久与查询证据，不能用清理后的库确诊产品接线缺失。
- **下一步判据**：由 B84 REV-02 先对照现行愿景、设计、调用契约与场景目标，核对调用数量、purpose、usage、当前 run 绑定与恢复语义，区分场景漂移、执行覆盖不足和 API 投影遗漏；不直接把 >=3 降成 >=1，也不增加无业务意义调用凑数。
- **B87 批次后果**：撤回基于旧确诊提出的“新增 sink 接线批次”建议；本轮没有新增、前置或改写 B87 批次，也没有修改生产代码。只有后续证据确认真实产品缺口，才按实际责任层另行归属，不能沿本次错误归因派生实现。
- **关联与证据**：[B84 任务](B84-web-slow-tests-and-arch-debt.md) REV-02；[报告 §9](../../reports/2026-11-14-b84-implementation-review.md#9-整改后独立复核与交接)；`quality/acceptance/scenarios/agent-provider-execution-activity-restored.yml`；历史 `artifacts/slice-verify/agent-provider-execution-activity-restored-tauri/`。本轮为只读复核与文档更正，未重跑页面。

## 13. R02 源头结构化实施（2026-11-14）

开工基线 `ecf29a75ae73967f9dcbab03b2f8fb8a624de0ec`，R01 已按 §11.21 闭环；5 项既有 AGENTS/B84/扫描处置 WIP 保留。R02 使用独立实施上下文，先在 VS-00M §5.2.1 / VS-00L §19.2 冻结字段与来源，并同步 R02 卡的实际跨层边界，再改代码。R02 当前已 PASS，最终裁决与后继边界见 §13.10；§13.1–§13.9 保留实施过程、原失败及恢复记录，不以最终通过覆盖历史。

| 七问 / 存在性 | 本批边界 |
|---|---|
| Contract | 复用 RequestIR/Transcript/DialogueContext/ContextSourceRef/AuthoringTask；新增唯一 `scope_update/application` 的 `scope.content` JSON 块，沿既有 codec 与公共三 wire renderer。 |
| Invariant | 作者原文来自真实 Interaction/receipt，空白仅校验不改字节；事实/目标/派生上下文/真实工具观察分立；缺读、失败与成功空集合不混同；保留原始 canonical 历史。 |
| Boundary | common 纯值/投影，domain DTO，persistence 已有事实读侧，application 组装/来源绑定，agent 专业入口，必要 frontend 自由答复入口及实际验收消费者同批迁移。无新存储、第二 Request、授权策略或压缩器。 |
| Consumer | JudgmentProtocol 和 Operation 两条生产链；三 wire/checkpoint；既有 B71/R01 外部验收读侧。 |
| Proof | 事实/ref/版本/覆盖负例、作者原字节、codec、三 wire、现役专业调用和外部真实工作台对账；不以 JSON 外观或测试数量证明目标。 |
| Acceptance Driver | 复用既有 Tauri/native driver 和冻结完整副本，在全新 R02 路径取 3 轮证据；作者自由答复另核对 raw 输入至 Interaction/canonical/wire，不重跑 R01 的 20 轮。 |
| Exploration | 不物化新作品要素；当前索引与未读正文明确分开，仍经既有工具读取并以真实 call_id 回流 Observation。 |
| Existence audit | IR scope 块是现有 text 无法保留结构的最小增量；无平行实体。删除 tuple/arity 兼容与旧 Scope 拼串生产入口；仍有真实专业消费者的 DialogueContext 文本职责保留，但缺状态不再假装 empty。Node 的 `scopeContent` 仅由现有唯一 reader 从原块/公共 wire 载荷派生，不持久化、不复制状态、不做旧自然语言语义 fallback。 |

并行职责明确：common 契约/三 wire/Operation；上下文与作者来源生产链；frontend 原字节入口；外部 Node 证据消费者。任务状态与提交由 leader 统一维护，禁止并行修改同一文件。实际数据库版本与授权检查留在持有事实的现有责任方；common 只做 JSON/角色/来源/值间一致性，不能用初始授权版本冒充新快照或阻断合法版本推进。

### 13.1 跨层设计裁决与删旧边界

本批按“真实来源 → canonical IR → 公共投影 → 实际消费者”审查。结构化 Scope 是现有 RequestIR message 的唯一原生块，不建立第二 Request、材料总线、来源注册表或数据库模型；原始历史文本仍是可审计原证据，现役生产与判据不再把旧标题/段落解析成事实。R03/R04 的覆盖、压缩与 checkpoint 优化没有提前实施。

- **事实读取**：沿用 DialogueContext/WorkspaceContext/ContextAssembler，唯一作品身份为 work_id。读取端返回单一 DTO，删除 tuple/arity 多形状与 workspace_id 误名回退。成功读到空集合、未读、部分、不可用和过期分别表达；不能由标题或缺字段推定已有正文、零计数或完整覆盖。 DPS/Prose 当前消费点只使用 run.work_id；启动 spec 删除 workspace 代填，缺失作品身份沿既有 AgentRun required 校验拒绝。两个独立 mechanical profile 的 Channel 启动动作不进入当前 Judgment/Prose 链，未据此宣称全仓身份债务清零。
- **作者来源**：TurnInteractionService 一次选取同一条 text/turn_id；首轮来自显式原始命令，后续严格绑定 work/session/run/turn 的真实 Interaction receipt。planner、mission、直接专业 flow、修订、确认子 run 与 Prose continuation 共同消费，删除 goal/preview/旧 closure 补原文。AuthoringSession/Transcript 对同引用同字节幂等，对同引用异字节拒绝。 最终复核发现并删除 Operation 的 parent_turn_ref 回填与无引用作者入口；现有 RequestIR 的私有文本操作作者构造器提升为 Operation、text_operation、Judgment/Transcript 共用的可失败纯契约。两者同时 nil 或完整非空白配对才合法，continued 也先校验，不在 common 代行作者追加。Quality/辅助叙述的作者引用统一读取已有 AuthoringTask.source.author_action，待评审材料回合和质量触发来源不替代作者输入；原私有重复读取同批退役。 Judgment/Transcript 删除占位作者来源及合成 run 身份；新调用必须使用实际 plan_run 或既有 transcript，纯应用 continuation 允许明确无作者。
- **应用材料**：专业执行的组合目标、AgentStep、观察与 guidance 归入既有 creative_brief；AuthoringTask.author_words 只保存显式原文，Scope 投影排除该字段。修订的原稿、格式边界、完整覆盖及原生失败回流继续保留，不能用结构化迁移删减材料或纠错证据。
- **来源与 Base**：复用既有 source_refs/base_refs/observation_refs，不按引用前缀猜可信度。Operation.source_refs 仅表示来源，显式 base_refs 只来自实际供应材料。Real/Quality 复用 AuthoringTask.material_refs，使命使用 ChapterMissionInputs.items，计划使用实读章节；作者来源和仅提及的目标不自动升格为 Base 或 Observation。 续行链复核确认计划/全部观察关联曾被误登记为 Base；沿现有 input 拆分 scope_source_refs 与 supplied_context_refs，Transcript 使用显式 append_scope_update/5，普通来源和实际材料分别传递。同 Scope 新供应材料必须更新 Base。Prose 末六条摘要不等于完整计划、全部观察或 evidence 对象已供应，保留真实 Observation 与原 Base，不建立新来源 owner。
- **辅助叙述**：复用 AuthoringSemantics.static_block/dynamic_block 与 RequestIR.Operation.text_operation。稳定规则进入 system；动态任务与真实工具结果属于 application；作者原文与同一输入引用进入独立 author 消息。AuxTaskBuilder 的旧 author_words 输入入口退役；无作者任务明确传 nil，不从应用目标或 frame/tool/provider 引用补造作者。
- **证据消费**：Node 唯一 reader 读取原生块或公共 wire JSON 载荷；语义断言由现有 scopeForProviderCall 绑定 pcall/prun、canonical 前缀、完整 Scope 序列、版本与来源。作者粘贴同字节 renderer 文本不能获得应用 provenance。原有交错恢复判据按职责拆分，保留原文、观察、checkpoint covers、ACK 与调用归属反例。

读侧严格区分“Scope 已绑定”与“同次调用的 Base 登记可证”。真实 HTTP 日志没有逐调用 IR.refs.base_refs 时，L7 返回 request_base_refs_unavailable/unknown；最终 segment 的累计 Base 不能倒填早期请求，机制总结果不代签 L7。该取证限制必须随实际验收报告保留，不以测试数量或合成 wire 证明真实 Provider 行为。

前端当前回答入口为单行 input。本批删除自由答复的 trim，保留空白输入校验；真实页面只验证可达的单行前后空白与 Unicode。LF/CRLF 的 receipt/canonical 保真及三 wire 机械投影独立记录，不能说成已从该单行页面输入多行。

### 13.2 最终门禁后的职责复核（2026-11-15，实施前裁决）

完整扫描报告的新增复杂度与规模问题必须通过职责调整消除，不修改 module-size 基线、豁免、Credo 阈值或历史处置台账。以下存在性审计与七问在新增实体前完成；生产函数迁移保持既有字段、错误顺序、原文字节与真实来源不变量。

| 边界 / 已有实体审计 | 裁决与消费链 | 证明与退役 |
|---|---|---|
| RequestIR 的 Scope 纯值责任 | 已检查 RequestIR.SystemEnvelope/Tools/Operation/Compaction/Projection；业务 VolumeScope/ChapterRevisionScope 不承担 canonical Scope。唯一新增 RequestIR.Scope，负责原生块构造、JSON/绑定/覆盖校验及 Scope revision/append；RequestIR 组合调用，保留唯一消息契约，不增加 DTO、存储或并行投影。 | 保持 validate 的原错误优先级；现有三 wire、codec、绑定/覆盖负例与 I-CACHE 证明行为。删除 parent 内迁出的实现，不保留新旧两套。 |
| 独立文本操作 | 已有 RequestIR.Operation 是纯请求构造 owner；text_operation 整体移入该模块，Planner/ChapterSummaryGenerator/FactInventoryService 与既有测试直接消费。 | 删除 RequestIR.text_operation 旧入口，不设兼容转发；纯应用调用及显式作者配对/原字节契约不变。 |
| 判断静态规则 | 已有 AuthoringTaskPolicy 负责判断/计划专属规则，接收 JudgmentProtocol 的 judgment_scope_rules 与 TurnInteractionService 的 discussion_only?；不放入只定义工具 schema 的 JudgmentToolContract。 | 所有现役调用直接迁移；规则正文和拼接顺序不变，已存在的规则 hash 语义须明确保持或按真实输入同步验证。 |
| 作者原文登记 | Persistence.AuthorContentRegistration 只负责事务内物化防重，不能持有应用判断规则。唯一新增 NovelApplication.AuthorContentRegistration，接收登记来源选择、合法性、来源物化检查、静态规则和安全失败说明；现有 Interaction 接收/receipt/作者输入仍归 TurnInteractionService。 | DPS/JudgmentProtocol/AgentRunServer 等现役消费者直接迁移，不留 TurnInteractionService 登记转发。原始登记/重复/历史来源负例完整保留，持久事务、采纳与授权不变。 |
| 执行输入与外部替身 | TurnExecutionService 已有作者输入选择和 AuthoringSession 追加，分成同一模块内的私有职责；SliceVerify 只在既有调用链求一次 canonical/material 来源并传递。 | 无新公共实体或验收入口；保留现役 frame/source 输入绑定、分支优先级与断言，禁止用减少场景降低复杂度。 |

Contract 仍为 VS-00L/VS-00M 的同一 IR 与来源契约；Invariant 为来源、身份、版本、作者原字节及历史不可改写；Boundary 为 common 纯值、application 业务规则与 persistence 事务各归原层；Consumer 已枚举并须全量迁移。Proof 由现有负例、完整 Mix 与默认静态扫描给出；Acceptance Driver 继续复用真实原生链，当前首次 activate 的 macOS 权限拒绝不由替身代签；Exploration 不增加读取、材料物化或业务能力。

测试存在性复核（先于迁移）：Gateway 的 execution refs 场景归已有 gateway_execution_refs；AuthoringTranscript 的显式压缩归已有 transcript_compaction；Judgment 的 B71 IR 场景归已有 judgment_initial_snapshot；B28 单候选契约归已有 b28_adoption_contract；Pending 中的 B30 维护归已有 b30_chapter_structure_maintenance；Workspace 的 recorder 链归已有 MemoryLogTest。迁移前同时核对接收模块的现行规模，不能把超限转移到另一文件。

仅新增三个缺少既有 owner 的测试模块：DialogueRunSpecTest 承接 DPS spec 的预算/身份契约（不复制执行 flow）；AuthorContentRegistrationTest 对应本节已审计的应用登记 owner（消息处置计数/正文预览仍在原测试）；AgentRunProseContinuationTest 承接真实 continuation 回调生命周期、settled 零调用及 Base/Scope/末六条摘要边界。已有 B27 测试只负责判断材料投影，不承接该执行生命周期。所有测试连同各自必需 fixture/helper 整组迁移，保留原断言、异步/隔离约束与场景优先级；既有可复用 setup/helper 优先直接使用，不为规模门禁删除断言或重复大型 fixture。

独立复核要求 Prose continuation 保留原有非空 current_chapters、structured_chapters 与完整 plan_direction。已确认现有 NovelApplication.TestAgenticLoopFixtures（test_helper.exs）承担同类执行夹具，尚无等价 context 函数；在该 owner 中收敛原完整 context 字面量，原 flow 与新 continuation 共同调用并保持原 work_id/字段/字节。不开新 fixture 模块，不缩减场景。

### 13.3 原生验收阻塞与恢复入口（2026-11-15）

`artifacts/model-contracts/b87-r02/20261114/native-question-01/` 是本批第一次真实 B26 原生尝试，源码绑定见 `quality/final-gate-code-manifest-pre-native.json`。debug `.app` 已成功构建并启动，但第一个 `activate` 在既有 NativeInputBoundary 被 `ax_trust_required` 拒绝，`ax_trusted=false / post_access=false`，截图也未成功。13 条 transport 记录中只发送 join/review/coordinate 查询，作者 `user_message/author_action/agent_command` 为 **0**，完成 roundtrip 为 **0**；没有 summary、native-ui-complete 或 derived wire 输出。不能称页面已通过，也不以启动或种子历史冒充新作者输入。

- 原始 runner `wc_job_R65w7o7v5yJRyABM` 已终止，exit 1；cleanup `remaining=[]`，受控端口 4657/4661 已关闭。没有重发作者请求或重跑 R01 的 20 轮。Splash 三轮尚未启动；该次尝试时，同宿主/同驱动的首个受保护动作受到相同权限边界限制，不是一次三轮实测结果。
- macOS unified log 将责任主体绑定到 `dev.webcodex.runner`，路径为 `/Users/loong/.local/share/webcodex-pkg/node_modules/@yyjeqhc/webcodex/vendor/bin/webcodex-runner`。首次失败后的恢复要求是在系统设置「隐私与安全性」为该实际宿主开启「辅助功能」及「屏幕录制」（系统名称可能为「屏幕与系统音频录制」），按系统提示重新启动宿主；当前仅屏幕录制未恢复，最新复查见下文及 §13.6。未访问或修改 TCC 数据库，未绕过系统授权；未把更新时刻推断成未经证明的故障根因。
- 精确证据：`quality/b26-r02-native-blocker.json`，SHA-256 `4e0e1d01c11297302c937a1525eb4263259643a925a1f3623382674eed3ab729`；对应 `quality/b26-r02-ax-authorization.log` 保留原始授权日志。日志未出现模型调用标记，但一次 DB 查询未打开其假设路径，因此 **不声明数据库 provider_runs=0**。
- 恢复时先确认正常系统权限，再对当时最终源码建立新 fence，在全新 B26 目录重跑现有问题选择与自由答复脚本；原失败目录只读保留。自由答复沿当前真实单行入口验证首尾空格及 Unicode，实际 ACK/action/question/submission/run/source 必须同源绑定，LF/CRLF 仍只由独立后端/机械投影证明。
- B26 真实回路通过后，沿 R01 不可变 manifest 与完整副本运行既有 `b87-r01-request-cost` 驱动的 R02 三轮：首次三条冻结输入、Splash Q4-PLE4、thinking high、max 32000、timeout 300000、context 262144、retry 0；使用新 R02 artifact 路径，不覆盖 R01。真实 HTTP 缺同调用 `IR.refs.base_refs` 的 L7 保持 `request_base_refs_unavailable / unknown`，最终累计 Base、确定性前缀或 derived wire 均不代签。

本轮默认完整静态扫描的 task-done 直接失败是旧 `20261114T161400Z` manifest 已过期，检查尚未进入 Native evidence；不能把该 raw failure 改写成直接 AX 失败。真实 AX 阻塞与 stale manifest 分别保留。没有成功原生 summary 时，不复用旧成功材料或生成通过 manifest；R02 不签 PASS、不推进 R03。

**恢复前复核（2026-11-15 13:24，Asia/Shanghai）**：在提交 `d16b59424d8f209c1f0816093f35cb0fea7c01b8` 上重新核对，193 个代码路径与最终 fence 一致，5 份作者既有 WIP 未变。只读系统 preflight 得到 `ax_trusted=true / post_access=true / screen_capture=false`；unified log 将三项检查都归到上述同一 `dev.webcodex.runner`。辅助功能已恢复，当前阻塞收窄为屏幕录制。证据为 `quality/native-permission-preflight-20261115T052436Z.json` 及同名前缀的 `-tcc.log`；本次未启动新 B26/Splash 批次、未发送作者输入。

恢复前独立审查发现既有 B26 checker 允许 `screenshots=[]` 空集合通过，准备的外部编排也未要求每次 capture 成功、未排除续行再次停等，并未调用已存在的完整 Scope 序列判据。修复前裁决：Contract 仍为 B26 的同源作者问题闭环与 R02 的来源/Scope 契约；Invariant 是新鲜且非空的截图、真实回复之后同 run 的最终 completed、同调用 canonical Scope/来源/版本一致；Boundary 限于外部验收脚本和测试，不改产品或权限边界。Existence audit 已确认 `scenario_evidence.assertCommonEvidence` 持有截图数量/文件/新鲜度/格式规则，提取至同 owner 的 `assertScreenshots`，供原调用与 B26 checker 共同消费，删除复制实现，不新增模块；外部编排复用 `assertRecordFresh` 与 `authoring_call_evidence.scopeForProviderCall`，不复制判据。现有 `scenario_evidence_io.test.mjs`/fixture 承接截图负例；B26 暂无 CLI 验收测试 owner，代理故障与 manifest scanner 的测试职责不同，仅新增直接对应 checker 的 `native_question_evidence_check.test.mjs` 并登记既有索引。Proof 要求空/缺失/过期/坏截图，以及 awaiting_author、回复前旧 completed、错 run/方向等真实文件/帧反例，成功例必须保留完整问题/作者动作/持久输入绑定；局部测试不能代签页面。Acceptance Driver 仍是本节既有真实 B26 后接冻结 Splash 三轮；Exploration 不新增作品材料、实体或供应商行为。系统屏幕录制未恢复前不消耗真实样本，不生成成功 summary。

截图驱动的进一步查重确认 `NativeScenarioHarness.screenshotSafe` 已有 `allowFullScreenFallback` 选项；只让现有 `capture` 透传该选项，R02 必需截图显式禁用整屏回退并由现有 `assertRecordFresh` 拒绝失败。原故障现场的尽力采证语义保留，其当前消费者仍存在；不建立第二截图实现。`wireTerminal` 的 awaiting_author 分类供真实模型场景使用，保持该通用语义，B26 的 completed 要求在 B26 自身断言。

### 13.4 工程验证与独立复核（2026-11-15）

本节证据统一位于 `artifacts/model-contracts/b87-r02/20261114/quality/`；路径保留批次日期，证据内部时间戳为实际 2026-11-15。原始失败、首次原生失败和早期扫描均保留，未改分母、阈值、豁免或历史风险处置。

- 最终生产版本由 `final-gate-code-manifest-r4.json` 绑定，193 个代码路径，source_hash=`923b03027d983dd1d755f5be2c94201c68eedc0f09f3e4f288a86e35ce326a12`。完整 `mix check` 在该源码上退出 0，10 个 app 合计 **3238 tests / 0 failures**，日志 SHA-256 `3cfbd1f2388a2545d119a5a0945a585c661aae6abe9575990061b6701a5cf89a`。
- 随后仅两份测试收口：TranscriptCompaction 恢复迁移用例的原非空 Base/version、作者 turn 与 run 身份；JudgmentProtocolTest 删除迁移后无调用的 helper/aliases。两文件以 `mix test --warnings-as-errors` 定向复验 **110 tests / 0 failures / 0 warnings**。该 110 是既有测试子集，不能与 3238 相加。所有生产及其余代码逐字未变；最终 `final-gate-code-manifest-post-r4-tests.json` 的 source_hash=`fb5fa2216969b4e80f1fadb2306aa85847eebe9b4b59d27f8ab7cc5e1e71e061`。原 R4 日志中三个测试编译告警保留，当前两文件已清除，不把旧日志改写为无告警。
- 默认完整 `bash scripts/ai_static_scan.sh --top 10` 在最终源码上运行并归档到 `static-scan-final-r2/`，**21 项 / 19 passed / 2 failed / 0 skipped**，raw exit **1**；日志 SHA-256 `ea2554609c26645c7a24d0a1770dfd1a73b0ca2606b49079076105444afe3c9e`。最终扫描与两份测试收口后的代码 fence 完全一致，无代码漂移。

| 验证面 | 最终结果与证据 |
|---|---|
| 编译、格式、静态结构 | `compile --warnings-as-errors`、格式、Credo strict（issues=[]）、module-size、xref compile-connected cycles、arch_check 均通过。R1 扫描新增的 23 条 Credo 与 12 个规模失败全部消除；基线、cap、豁免未改。 |
| 独立结构审查 | `owner-split-v1/proof.json` 15 项与 `owner-split-independent-review.json` 20 项均通过；校验/错误顺序、规则正文、Policy 版本/hash 及 text_operation 函数内容保留。Scope 不反向依赖父 struct，无新公共兼容层。 |
| 测试迁移完整性 | `test-owner-split-v1/migration-proof-r2.json`：34 个测试迁移恰一次，235 个断言宏保留。独立审查另核对 fixture/helper/DB/运行身份，已修复 Prose 完整章节上下文与压缩非空 Base 的场景弱化；不能只以断言计数代签语义。 |
| 规则与场景不变量 | ADR **32/32** Accepted（338 refs、1 pending）；I1 **4/4**，I2 **3 pairs / 0 violations** 且三案例各有真实 item，I3 **Layer A 3/3 有产物 + Layer B 3/3**，N-NARR 一条作者叙事字节绑定及一个流前缀通过，I-CACHE **10/10**。最终 JSON 独立归档 `final-r2-invariants/`，不以进程退出码掩盖空结果。 |
| 前端 | 最终默认扫描的 typecheck/lint、**53 files / 492 tests**、audit/design trace 通过；当前 WorkspaceChat 的作者回答原字节改动与该源码一致。 |
| Node 证据读侧 | 全量 **1020/0** 对应 `node-full-base-boundary.log`；随后唯一 live refs 模块修正后的关联定向 **82/0** 对应 `live-base-boundary-node-r2.log`。最终该模块 SHA-256=`0873e065f6b64dc8bba8561bd532e2d5bd4a81fdca19bf51e75811b5deb0ec70`；不得说 1020 全量运行在最后这一个模块版本上。 |
| 安全扫描 | Sobelow、Hex audit、Semgrep 通过；gitleaks raw exit 1 的六个历史身份与 R1 完全相同，原台账 5 false_positive + 1 accepted_risk 原样沿用，没有新增接受风险或宣称凭证已撤销。 |
| 原生与实模 | B26 首次 activate 被 macOS 权限拒绝；0 新作者输入 / 0 完成回路。Splash 三轮未启动，L7 unknown。恢复只见 §13.3，工程验证不代签实页或供应商行为。 |

最终 Top 10 实际只有 7 条，处置如下；`is_new=null` 保留未知，“未新增这六条泄漏”由原始 Fingerprint/RuleID/File/StartLine/Commit 全集相等证明，不改报告字段。

| 剩余位置 | 处置 | 本批结论 |
|---|---|---|
| native UI confirmation evidence test 历史位置 | false_positive | 原假 idempotency fixture；原台账不变。 |
| verify_b65_origin_boundary 历史位置 | false_positive | 原示例 nonce；原台账不变。 |
| B63-known-gaps-remediation 历史位置 | false_positive | 原文档内部 spec 标识；原台账不变。 |
| e2e_01_full_chain_check 历史位置 | false_positive | 原 artifact spec 标识；原台账不变。 |
| novel-studio.pen 历史位置 | false_positive | 原 Pencil 元数据；未修改 .pen。 |
| tools/company-console/server/config.mjs 历史位置 | 既有 accepted_risk | 归原历史线与凭证 owner；未声称修复、撤销或重新接受。 |
| task-done manifest | **pending / blocking** | 旧 manifest 过期；当前无成功 Native summary，不能签完成。报告把时间戳误解析为文件位置，不据 is_touched=false 豁免该阻塞。 |

综合核对记录为 `final-code-and-gate-review.json`。所有资源化测试沿既有 test_env owned scope 与独立 DB 运行；没有重置作者库，5 份既有 WIP 的 SHA-256 全程保持不变。默认扫描整体仍为失败，R02 为“实现与本轮工程验证已收口、原生验收未闭环”，不标记 PASS。

### 13.5 可审查提交与本轮交接（2026-11-15）

最终代码的三组提交如下，任务状态/NEXT/本节记录另作独立文档提交；没有 push。

| Commit | 范围 | 审查边界 |
|---|---|---|
| `ee6025d92b8a2ea62892d235787c259d1c247b10` | 164 个文件 | 唯一 Scope 与来源契约、所有 apps 现役消费者和测试、WorkspaceChat、设计契约及 I1–I3/I-CACHE 自动门禁。破坏性接口与自动消费者保持原子，避免通过兼容层拆小。 |
| `6f8fe1e0e2cda9f2a03e51a7f6c89d9e4bac2c8e` | 30 个文件 | 原生 Node 结构证据、fixtures、来源/版本/请求身份消费者及其反例。 |
| `2c7e645eff63987d58a30ac210f5081b6f343a6d` | 7 个文件 | 独立模型合约探针对齐、旧 B26 跨版本入口退役与索引。历史原始证据保留。 |

分组清单 `read_only_closeout_groups-r2.json` 与 `closeout-final-group-{1..4}.paths0` 合计 204 条路径，逐组 index/commit 路径精确核对，原 5 份 WIP 与已提交的 `99b8b15e` 28 个样式路径均无交集。使用普通 Git hooks，无 `--no-verify`；全局 hook 提示本项目无 lefthook 配置而退出 0，真实验证以 §13.4 的显式执行为准。

本轮提交完成的是 R02 工程实现与对应验证，**没有完成 R02 原生/实模验收，也没有推进 R03 或改写其他批次状态**。当前恢复条件是 §13.3 的实际宿主系统权限；解除后先对最终源码运行新 B26 真实选择/自由答复，再执行冻结副本的 Splash 三轮，核对全部证据后才能签 R02 并进入后继新上下文。

### 13.6 原生验收判据收紧与权限复查（2026-11-15，Asia/Shanghai）

恢复审查完成后，外部验收修复已按独立粒度提交为 `526160dccf98d4803d284914000f8321b547085b`（8 个脚本、测试与索引文件）；本节和权限状态另作任务文档提交，没有 push。未改变 `apps/` 或 `frontend/` 产品代码，原五份 WIP 保持逐文件 SHA-256 不变。

- 截图校验复用同一 `assertScreenshots`：拒绝空集合、非法最小数量、缺失/陈旧/坏格式图片，按真实路径检查批次边界和去重，路径别名或外部符号链接不能凑截图数。R02 六个必需采集点全部禁止整屏回退，并在首个作者输入前及每次采集后检查实际 AX/文本/图片文件。
- 回答类型来自唯一持久源动作，question/submission 必须唯一；复制一次回复改标签不能冒充两个分支。绑定源问题的真实 submission、goal、source turn、action、run，以及作者输入的角色、原文字节和创建时间；free_text 对照实际 payload，choice 对照源 label/candidate。只接受首次未 dropped 的发送之后、同 topic/run 的真实接收状态，最后状态必须 completed 且消费本次 goal +1；旧 completed、再次等待、错 run/topic、发送方向或 dropped 状态均拒绝。ACK 丢失重传的合法正例保持通过。
- R02 编排继续使用现有 `actionAck` 核 accepted 回执全身份；逐 call 新接入已有 `scopeForProviderCall`，核完整 Scope 序列/来源/版本，逐字段核五个 run 身份，并比对完整 canonical 作者前缀。没有第二来源 owner、产品验收 hook 或旧接口兼容层。
- 独立源码复核已从现役 AuthorQuestion、AuthorQuestionService、AuthorQuestionRepo、WorkSessionService 和外部 transport proxy 核实全部公共字段及时间顺序；这些是产品当前契约，不从测试输出反推预期。新 CLI 测试的源动作与 turn_result 形状也按真实 producer 修正。

本节证据仍在 `artifacts/model-contracts/b87-r02/20261114/quality/`。源码清单为 `native-acceptance-hardening-source-manifest.json`：原 193 个代码路径加本轮相关路径，共 **198** 条，source_hash=`53b218f45018804bdc1520298dd77af34761661ca117adffca7548e5cfe9d927`；外部编排 SHA-256=`f4782e38bbbb928040b7f0bf7f028decb888e1238f6970b84e4bf14d3e99519b`。两项最终门禁前后没有源码漂移。

| 验证 | 最终结果 / 证据 |
|---|---|
| 外部驱动定向 | `scenario_driver.test.mjs` **23/0**；首跑因子进程 PATH 缺 Node 造成两个旧用例 ENOENT，补执行环境后原样通过，未为此改源码。 |
| 截图与 B26 CLI 定向 | **11 + 22 = 33** 个不同测试通过；CLI producer 形状修正后单独复验 **22/0**。`b26-evidence-tests-closure.json` 保留两次日志与 owned run。 |
| 相关原生证据回归 | 冻结源码上 **50 个测试文件 / 975 tests / 0 failures / 0 skipped**；`native-hardening-node-regression.log`，SHA-256=`04b89fc676f413c1690d5e624eb5394aa75321fa6426004c148bce93f3947044`。这是本轮相关测试集合，不与 §13.4 的不同集合计数相加。 |
| 默认完整静态扫描 | `bash scripts/ai_static_scan.sh --top 10`，**21 项 / 19 passed / 2 failed / 0 skipped**，raw exit **1**；归档 `static-scan-native-hardening/`，日志 SHA-256=`f80cb912270f300b9791b28692b6f4b908e0cce9c646870f68af0c2a68f785bf`。编译、架构、规模、Credo、场景不变量、前端与 NEXT 等通过。 |
| 剩余 Top 10 | 仍为 **7** 条：gitleaks 六条的 Fingerprint/RuleID/File/StartLine/Commit 与原记录全同，沿用 **5 false_positive + 1 既有 accepted_risk**；另 **1 pending/blocking** 是旧 task-done manifest 过期，尚未进入原生证据核验。`native-hardening-scan-review.json` 保留逐项结果；没有改长期处置台账或将整体扫描标绿。 |

13:39 的第二次只读检查仍为 `ax_trusted=true / post_access=true / screen_capture=false`，证据 `native-permission-preflight-20261115T053941Z.json`。当前需由作者为 §13.3 已证实的实际宿主开启「屏幕录制/屏幕与系统音频录制」，按系统提示重启。新 B26 批次与 Splash 三轮均未启动，未发送新作者输入；**R02 仍未完成真实原生/实模验收，不签 PASS，不推进 R03**。权限恢复后，先核对本节源码 fence，再使用全新 `native-question-02` 目录执行 B26；其通过后才运行 §13.3 的冻结 Splash 三轮。

### 13.7 原生恢复与跨 run 会话前缀存在性审核（2026-11-15，Asia/Shanghai）

14:34 已实测 `AX/Post/Screen=true`，最终 198 个代码路径与外部编排哈希均匹配 §13.6，原五份 WIP 未变。`native-question-02` 首图成功，但系统 `UserNotificationCenter` 占据前台，实际 activate returned=true/confirmed=false；驱动按既有边界停在首个作者输入之前，发送作者事件为 0，runner exit=1，精确批次进程清理 remaining=[]。提示进程退出后重新创建 `native-question-03`，没有覆盖 02。

03 的真实选择答复已完成；自由答复也已 accepted 并完成同 run 继续执行，但逐调用 Scope 对账失败，整个批次仍为失败、不能签 PASS。12 个实际请求的 ProviderRun/canonical 绑定均无失败；第一 run 的 Scope 数量是 1–6 对 1–6，第二 run 则为当前段 1–6 对实际请求 7–12。原因已由源码与持久记录交叉确认：产品按 ADR-0035 合成会话历史，外部 reader 却只把当前 run 段交给完整 Scope 序列核验。只读诊断改用正确的会话前缀后，12 calls 的 Scope 与完整作者原文字节均匹配；该诊断不是新原生 PASS。

实现前存在性审核与设计决议：

| 职责 | 现有唯一 owner / 决议 |
|---|---|
| 产品请求会话视图 | `AuthoringSessionLog.fetch_session/1`、`AuthoringSessionHistory.compose/2`、`AuthoringSession.with_request_view/2` 已存在；当前 base 一次、已提交非 base 全序、当前尾部。保持此契约，不能删除合法历史以迁就验收。 |
| 外部历史读取 | 复用 `authoring_history_evidence.mjs`，保留 `transcript` 为当前 run 段，增加由同一只读事务和现役消息表派生的 `sessionMessages` 数组。它不是新持久实体或 RequestIR，不携带累计 refs。核身份、消息版本和序号；截至目标段末，再按唯一 pcall/prun 的 canonical assistant 截调用前缀。 |
| Scope / 作者前缀 | 复用既有 `scopeForProviderCall` 与真实来源 refs；迁移现役消费者使用会话消息，run 工具/预算/回执归属仍只消费当前段。完整数量、顺序、内容、版本、来源判据保持严格。并发导致无法证明同次快照时仍失败关闭，不从请求反推预期。 |
| 夹具与回归 | 复用现有 history/call/live/revision 的 fixture 和测试 owner，修正多 run 夹具的全会话 sequence，覆盖跨 run 正例、漏失/额外/乱序/篡改历史、未来行与异作品/会话、坏版本与序号反例；不创建平行测试框架。 |

当前整改仅位于外部验收层；没有新增产品实体或历史兼容层。03 的原失败、截图、输入回读、DB、12 条 captured fixture IR 和 cleanup 保留。修复后先验证及独立审查，再用全新批次重跑 B26；通过后才启动冻结 Splash 三轮。L7 缺同调用 Base refs 仍按原约定记 unknown，不以会话累计 refs 补证。

### 13.8 会话证据修复与真实 B26 闭环（2026-11-15，Asia/Shanghai）

本节基线为 `5fc9c8d2ceca65a566214df28bef2dcb10a3622d`。§13.7 的存在性审核在实现前落盘；修复收敛于既有外部证据/fixture owner，没有更改 `apps/`、前端或产品存储，也没有新增产品实体、平行 RequestIR、兼容层或验收专用产品入口。

**设计落地**：`readAuthoringHistory` 在同一只读事务内校验本会话的 run、segment 与 canonical 消息身份/版本/role/count/bounds/连续序号，派生 `sessionMessages`。当前 base 至多一次；历史非 base 保持会话全序，目标段之后的消息不倒灌。当前 `transcript`、调用/预算与自报继续限于该 run。pending、revision、mission、full-read、live/behavior 与 L7 消费者全部改为显式会话前缀；完整 Scope 判据没有降级，缺前缀不回退。L7 的同调用 Base refs 仍只来自真实请求的明确登记，累计段头与 Scope 来源均不补证。并发造成请求读取水位无法证明时仍失败关闭。

**工程证据**（根目录 `artifacts/model-contracts/b87-r02/20261114/`）：

| 验证 | 实际结果与证据 |
|---|---|
| 相关 Node 回归 | `quality/session-prefix-node-r2.log`：51 文件、1030 tests、1030 pass、0 fail、0 skip；owned run `fc53732c2f4923c3`，进程树已清。R1 的旧 header 身份负例失败保留；修复仅精确构造 header 错绑，没有放宽拒绝判据。 |
| 最后 fixture 清理 | 将重复版本字符串改回既有 `MESSAGE_FORMAT_VERSION` 常量；值仍为 `authoring-session-message/v1`。唯一消费者 `authoring_run_evidence_io.test.mjs` 13/13 通过，证据 `quality/session-prefix-final-fixture.log`，这是上述测试的子集，不累加。 |
| 源码 fence | B26/1030 tests 对应 `quality/session-prefix-source-manifest-r2.json`，209 路径；最终 `session-prefix-source-manifest-final.json` SHA=`3634dbb01d607b5565fe4ab44f061f92f8594a9b08a58a5c4c84e6c50c74150e`。两者仅上述 fixture 常量引用不同；产品、reader、driver 和原五份 WIP 均未漂移。 |
| 默认完整完成门 | `quality/session-prefix-task-done.log`，owned run `b740c00d8169333f`，exit 0；快照 `quality/session-prefix-static-scan/`：21 runs、20 passed、1 failed、0 skipped、blocking=0。编译 warnings-as-errors、架构/xref/Credo/模块门、不变量、前端 typecheck/lint/53 files 492 tests、NEXT、task-done 与 Semgrep 均通过。 |
| 安全原始结果 | gitleaks 原始 exit 1、6 条历史命中。与上一轮逐项比较 Fingerprint/RuleID/File/StartLine/Commit 完全一致：5 个既有 false_positive、1 个既有 accepted_risk，0 条触及本批文件；没有修改处置台账，不声称扫描器全绿或凭证已撤销。 |

完成门生成 `artifacts/task-done/20261115T071135Z/manifest.json`。本轮 worktree 没有产品 UI 变更，因此它记录 `ui_required=false`；真实 B26 的证明来自下面独立 runner/checker 与原始证据，不把完成门的“不需要 UI”当作页面 PASS。此前全量 Mix 的 3238/0 与其后 110/0/no-warning 子集证据仍按 §13.4 的源码边界保留，本轮没有重复声称新的全量 Mix 运行。

**真实 B26 第 04 批**：`native-question-04/` 的 runner `wc_job_H9l4ArjV85glowKx` 和外部 driver `wc_job_4QdeyCg2m71jvcXx` 均 exit 0，统一 harness=`55203d10-0633-4896-8f1f-0c3915690e83`。两轮分别为选择“保留悬念”与自由答复，各 6 个调用、终局 completed；6 次必需截图全部成功，独立逐图复核通过。逐份原始 WS 核对初始请求/ACK、问题帧、回答动作/accepted ACK 和完成帧各唯一；每轮 receipt、Interaction 与当前 run canonical answer 各一条，问题已关闭为 answered。

自由答复原文为 `"  结尾有希望，也保留悬念。Ω é 雪。  "`，两端双空格与分解形式 `e + U+0301` 在 AX 回读、WS、Interaction、canonical 和请求中一致；UTF-8 SHA-256=`48385837b84026f7b93619546a7e5be35684b67fc3b1b9e45a99156002ac151f`。当前单行入口不证明 LF/CRLF，后端与机械投影覆盖仍独立表述。

12 个实际记录的五字段 run 身份、pcall/prun、request body hash、完整作者前缀与 Scope 内容/来源/版本/顺序逐项匹配。第一 run 的 Scope 数量 1–6，第二 run 7–12；没有删除合法历史或只比最后一份 Scope。每轮第一个请求尚无本轮回答，随后五次均恰好包含一次本轮回答。第 02/03 批原失败结论与全部现场保留，修复后的诊断不回签旧批次。

| 核心产物 | SHA-256 / 边界 |
|---|---|
| `native-question-04/summary.json` | `eb3ead78b2f15cd614df08715cabdb32de11470f2afe1a6726eb1230242f6776` |
| `native-question-04/native-app-cleanup.json` | `8c1608e395729cce23a75ee7299695c6cdbe5db518ef025b9de95c59aeb27edc`；PID 29825 SIGTERM，remaining=[]，4657/4661 已关闭。 |
| `native-question-04/r02-derived-wires-report.json` | `352fb2278239f414dbea48155526d98206f585773a4756cb4832f1d1c0c3a5ad`；12 calls × 3 targets = 36 份离线投影，raw answer 保留。 |

B26 使用 `provider=slice_verify`，捕获的是 `fixture_request_ir`；离线三 wire 复用现役 AuthoringTranscript codec / RequestIR / Projection。所有产物明确 `observed_provider_http=false`，不是三家供应商实测或网络原始 HTTP 字节。作者原文与产品真实原生链路机制验收已闭环，冻结 Splash 的模型行为验收仍单列。

代码与索引提交：`9025200128fc4a3b9b85c966b4fff7cd17936908`（25 文件，完整同批迁移）。原本地未发布提交 `c3c1c1af9b98c8d31e3c33391fb9e78133f633f1` 仅按 AGENTS 规范改为中文 message，tree 同为 `3bc6a4b7c75cf60af49e50d3a42542d9b209586c`；既有证据中的原 SHA 与源码 fence 不改写，映射见 `quality/session-prefix-commit-message-closure.json`。普通 Git hooks 执行；无 lefthook 配置的提示不能代替上述显式验证。原五份 AGENTS/B84/扫描处置 WIP 未纳入，哈希保持不变；未 push。

### 13.9 冻结 Splash 三轮的启动与 seed 字节边界审核（2026-11-15，Asia/Shanghai）

首次启动请求被自动审批在执行前拒绝，理由是未确认具体 provider 的私有作品数据发送授权；当时没有创建批次或 Job。项目既有 Splash 授权记录仍保留，但个人上下文检索未找到可定位的用户原句，因此没有据文档概括直接重复该请求。随后只读核实本次环境的实际 endpoint 为 `http://127.0.0.1:8000/v1`，并核对现装 Splash 1.6.1、本地现有权重与离线入口；重审后的本机受控启动获执行，但端口已被现有服务占用，保护检查在启动第二服务前拒绝。没有接管或关闭该服务。15:22 的实际 `/v1/models` 证实 `local/Q4-PLE4`、context_length/max_model_len 均为 262144，随后按原冻结参数复用该本机服务；证据 `quality/splash-endpoint-preflight.json`、`splash-existing-service-models.json`、`splash-three-01-preflight.json`。

`splash-three-01`（Job `wc_job_ZkkAZt7iSG5Zl0la`）在 `prepareBatch` 的 seed title 严格相等判据处失败，尚未启动外部 native driver，未发送冻结作者输入。隔离库实际 work.title 为正确的“未命名作品·副本”、revision=2；但 seed.log 中中文被输出为字面 `\x{...}`，中点是单字节 `0xb7`，被 Node 按 UTF-8 读成替换字符。该批次保持 exit 1；`native-app-cleanup.json` 为 remaining=[]，不覆盖其 seed/prepare/DB 现场。

**修改前存在性审核与最终裁决**：B87 现有 producer 是 `scripts/seed_request_cost_work.exs` 的 `[request-cost-seed]` 机器记录；现有 `scenario_evidence.seedFields → request_cost_capture.readSeed/prepareBatch` 固定以 UTF-8 解析并核对冻结标题。实际同环境的 `quality/seed-stdio-diagnostic.bin` 证明 Erlang stdio 为 `encoding: :latin1`：`IO.puts` 重现坏字节，`IO.binwrite` 保留正确 UTF-8。初步 producer 局部方案经独立全现役审计修正：B28 等 seed 也输出中文标题，责任属于现有 `tauri_slice_verify.sh` 的共用 seed 启动边界；全 scripts 没有另一个通用 IO writer。最终 **reuse/refactor 共用 runner**：在同一 Mix 进程中先 `:io.setopts(:standard_io, encoding: :unicode)`，再 `--require` 原 seed；原 producer 业务/记录格式与严格 reader 不变，未验证的局部 binwrite 改动撤回。当前安装的 Mix 1.19.5 BEAM 源码证明 eval/require 按选项原序执行且 `System.argv=[]` 保持；`--eval` 后直接放文件名反而不会执行文件，明确拒绝该错误接法。没有新 helper/module/schema/env/config，不改全局 locale、不反解乱码、不增加旧格式兼容、不放宽 seed/DB 对账。后续用现役 owned scope 验证实际 Mix 字节边界，再复用原 prepare 与全新原生批次；原失败保留。

### 13.10 R02 最终验收与后继边界（2026-11-15，Asia/Shanghai）

**R02：PASS。** 按原 R02 卡 §DoD 与真实用户效果，当前作品结构事实、作者原文、目标与真实工具校验身份已从实际来源贯通到真实请求和 Tauri 作者可见回答；章数问题与结构异议均能取得真实结构信息。两名独立只读审核者分别复核页面/源数据和原任务边界。没有修改 R02 完成定义；**B87/Issue #4 仍 doing**，不能把本批判定扩大为三轮业务目标全部实现。

**共用 seed 修复**：`quality/seed-utf8-boundary-result.json`（SHA-256=`1f0ee8fcaf700b5cfe555587af8122dbe36713290985b83312a61c3b771b9d03`）保留原 Latin-1 失败字节与新入口的精确 UTF-8 对比，前后 `System.argv=[]`；owned run `3eb94a12a1ea58ae` 已收尾。独立审查确认异常/非零退出仍由原 `set -euo pipefail` 传播，replay/无 seed 分支和业务 seed 不变。修复单独提交 `3c66fc91b85a7273df8cd527c52a0aee9475ddf4`（1 文件、3 增 1 删）。

**冻结 Splash 第 02 批**：`splash-three-02/`，Job `wc_job_5HEgIt260t-Ly1ve`，exit 0；沿用原 manifest 的三条原文、完整隔离快照及参数，本机现有 `local/Q4-PLE4` 服务。实际 3 轮、3 次 Provider 调用，全部捕获并绑定。前序 `splash-three-01` 的 seed 失败原样保留，不覆盖、不修改分母；没有重跑 20 轮或换输入。

| 冻结作者原文 | 当前事实与作者可见结果 | 实际业务结果 |
|---|---|---|
| `当前有几章内容` | 2 个章节条目、1 个有正文；计划条目 0 字，正文章记录 3204 字/4183 字符、2 个已采纳片段 | `reply / reply_only` |
| `第一章是 卷纲，这不对吧` | 能取得 seq=1/PLANNED/阅读可见/0 字与 seq=2/DRAFTING/正文的真实对照；未擅自改结构 | `goal_unfulfilled / capability_gap`；自动报缺口是 R08 的未通过反例 |
| `不能接受卷纲在阅读里显示，应该在作品档案显示` | 当前 `visible_in_reading=true` 与独立作者目标保持分离；没有伪造已经隐藏或迁移 | `goal_unfulfilled / capability_gap`；archive-only 效果未实现 |

三个 run 为 `run_mwhir6es_5`、`run_mwhirfyb_8h`、`run_mwhisouq_ot`，session=`ef453170-df25-4f5c-96ef-07c0dba5cc6b`。run 的 completed 只表示执行结束；第 2/3 轮 outcome 并非成功。三轮 `production_write_performed=false`、`artifact_adopted=false`、`durable_behavior_opened=false`。页面回复、截图、实际 WS 与 Provider 记录共同核验，没有用采集器 PASS 代签业务效果。

| 独立证据（相对本节 `artifacts/model-contracts/b87-r02/20261114/`） | 结果 / SHA-256 |
|---|---|
| `splash-three-02/summary.json` | 原生采集 checks 全通过，failures=[]；`4ed110b2f181d582c7f0c8c901f459b8f3cfe2139762fd580a4a70d9e5b84c7b` |
| `quality/splash-three-02-binding-audit.json` | 3 captured / 3 proven；完整作者前缀、会话 Scope、pcall/prun/请求身份逐调用匹配；`ebbf79598d7ada2df1f12267e8f24ab88c6022e4a7ba844e89dc14ae060521b5` |
| `quality/reading-source-r2.json` | 独立冻结库经既有 ReadingProjectionRepo/Service 取得真实 TOC/章节事实，先于批次 start；`57fa4fe8ee71f7421aae00bdada419361b3af9a1b993e15c8b5f54c88bed8aa7` |
| `quality/splash-three-02-source-facts-audit.json` | 3 calls 中 6 处 Scope 的完整章节对象、真实 refs、work v2、goal 逐项对账；`ecc90ff24cc571af9ca7e0f1932a5e41bb24558a5b98a9fd07981fc2640270d5` |
| `splash-three-02/native-app-cleanup.json` | 本批 PID 49785 精确 SIGTERM，remaining=[]，4657/4661 关闭；`8a379ac1a6dc304a4de0de43005227e4c350893d1ff0161ee7cdaa506e26c655`。既有 8000 模型服务未接管/停止。 |

源对账复用现有 reader、call join、request facts 与 L7 checker；一次性断言只放 ignored evidence 目录，不新增产品模块/工具/持久模型或平行来源。冻结源到本批 final 的 volumes/chapters/scenes/drafts/chapter_summaries/characters 原始行完全相同（`quality/splash-three-02-source-rows.json`）；Work 副本标题/revision 2 属于输入前的既有 setup，并逐字段对账。start/final 的 9 张业务表 canon 及 business hash 均稳定；只有 5 条 memory 的引用计数/时间记账变化，reference log 240→248 的 8 条均绑定本作品三条真实输入，不计作正文或结构修改。

**证据限度**：章节 coverage=complete（2/2，written=1、planned=1、unknown=0），正文 coverage=`not_read`；不能声称模型实读全部正文。`request-cost-report.json` 保持 `signed:false / r01_measurement_only`，未把其原格式改作 R02 签收。实模记录是应用 decoded request body 与解码响应/WS，raw HTTP/SSE 未采；L7 三调用均为 `ok=null, reason=used_context_refs_unavailable`，不补造 self-report/Base 证据、不签 L7。B26 的 36 份三 wire 离线投影仍是机械证明，不冒充三个供应商网络实测。

**当前源码与工程门**：最终 `quality/native-final-utf8-source-manifest.json` 覆盖 211 路径（含已删除路径的 null fence），SHA-256=`99f1983f29d7e422c83ed281630f4ef5c86b62a715267537c3dca07beb0dc1ba`，实模及最终门禁前后均匹配。完整默认 `task_done.sh --slice b26-author-question-roundtrip --ui-summary <native-question-04/summary.json> --top 10` 已在独立 DB/owned run `39b2ebdd52aa3d0f` 执行 exit 0、tree_finalized=true；`quality/r02-final-code-task-done.log` SHA-256=`f0a80436f3b2851f7b51a87c4b9ac980db48072e81bb256abc91b672e354b9ff`，完成清单 `artifacts/task-done/20261115T075258Z/manifest.json`。完整扫描快照 `quality/r02-final-code-static-scan/` 为 **21 runs / 20 passed / 1 raw failed / 0 skipped / 0 blocking**；唯一 raw fail 是原六条 gitleaks（5 既有 false_positive、1 既有 accepted_risk），Fingerprint/RuleID/File/StartLine/Commit 与 §13.6 完全相同，未改台账，不声称安全历史已清零。相关 Node 1030/0、末次 fixture 13/0 和既有 Mix 3238/0、随后 110/0 各按 §13.4/§13.8 的实际源码边界保留，不相加、不冒充本次重跑。文档与 NEXT 调度修改后的默认完成门另以 `quality/r02-closeout-task-done.log`、`r02-closeout-gate-result.json`、`r02-closeout-static-scan/` 留存实际结果。

**保持开放的现有后继责任**：

| 原责任 | 本批真实反例 / 尚未完成的效果 |
|---|---|
| R06 内部身份出口 | 第三页出现 `chapter:19d52d44…`，以及技术字段/工具名；作者呈现仍不 clean。 |
| R07 状态与效果 | 第 2/3 轮 `goal_unfulfilled` 对应 UI 通用“已完成”，执行结束与目标实现的呈现混淆仍待修复。 |
| R08 意图语义 | 原卡已要求第二轮讨论不能自动缺口/修改；此次第二轮仍自动报能力缺口，不能签该语义通过。 |
| R08/R09 真实能力 | 第三轮建议在界面删除/隐藏/转卷级计划，但这批没有对应入口/合法操作证据，不能作为可执行后路。 |
| 既有领域数据/采纳映射缺陷、R19 总验 | 卷纲仍在阅读中，archive-only 目标未达成；原始 Markdown/表格与重复、冗长技术答复的页面质量问题也保留。整体模型交互与最终产品验收未完成。 |

**提交与恢复**：外部会话证据修复为 `9025200128fc4a3b9b85c966b4fff7cd17936908`，共用 seed 修复为 `3c66fc91b85a7273df8cd527c52a0aee9475ddf4`；文档/排期另组提交。原五份 WIP 哈希不变，不纳入提交；无 push。NEXT 仍为 B87，下一独立批次为 R03，按共享 README §1 使用全新上下文读取 README + R03 卡 + 本节及其唯一设计契约，重新完成七问/存在性审计再实现；本会话不滚动实现 R03，也不借本批 PASS 关闭 R06–R09 或 R19。

## 14. R03 目标判据、存在性审核与实施记录（2026-11-15，Asia/Shanghai）

**状态：doing；完整 R03 尚未验收。** 起点为 `develop/dialogue-based-novel-workbench@f7f8e461ca65ba756c641a9a5fc37af36b3ed46c`。原有 AGENTS/B84 报告/索引/扫描台账/B84 任务五份 WIP 由原工作保有，不纳入本批。基线 `mix compile` 已实际 exit 0。

### 14.1 先于实现的目标与独立判据

本节按 AGENTS 已有的「愿景 → 元原则 → 设计 → 任务 → 实现」制定，不把现役 tool-only 压缩、Frozen 标签或旧测试当作目标。R00 只证明现契约不能覆盖 Scope/纯讨论，没有预先批准新覆盖；本次根据作者设计与实现授权修订责任层契约，不追改 R00 历史。

作者需要在长会话中继续创作，而不是反复解释已说的话、已承诺的后续和仍未解决的问题。因此完整结果必须同时具备：

1. **旧 Scope 真正退出当前请求权威面**：在合法、已持久提交的 checkpoint 下去除重复完整 Scope；当前作品/目标/权限只来自实际当前范围，旧授权不能复活。
2. **纯讨论也能整理**：没有 tool_call 的早期 assistant 长答可以被有来源的派生摘要替代；只整理讨论轮的 Scope 不签完整 R03。作者全部原话、当前回合、最近保留项、真实未答问题和未完成义务仍可用。
3. **连续性与按需求证**：摘要不是 canon、作者新指令、执行回执或授权。模型能按精确历史来源回查原文，观察进入下一真实请求；作者历史和 Why 仍从原始事实回查。
4. **失败不丢历史**：取消、摘要失败/不合法、版本/身份错误、并发冲突和提交失败均不发布新整理记录、不推进旧内存；没有合法 checkpoint 就保留原请求历史。
5. **同源恢复**：Canonical 只追加，原作者/模型/artifact 字节不改；跨 run 顺序、三 wire、JSON 编解码及重启后的覆盖一致。

独立预期来自预注册作者输入/未解问题与承诺、写入前的真实会话行和范围事实、原始 Provider 响应及真实事务结果；不能从待测 projector 或摘要反推应保留内容。3/10/20 轮、交错 run、相同文本不同身份、Scope revision 重复、未答 ask_author、completed+goal_unfulfilled、错作品/版本/未来坐标、重复整理、取消、故障回滚和恢复均属必验。摘要结构/引用校验只能证明机械边界，不能证明语义无遗漏；实际模型的跨轮义务验收独立签署。

### 14.2 七问与责任边界

| 项 | 本批回答 |
|---|---|
| Contract | 修订既有 VS-00L §16.2/§16.16、ADR-0035 的覆盖与维护语义，并在 VS-00M §5.4/§12.1 对账；唯一 RequestIR/Canonical/Checkpoint 不变 |
| Invariant | 原文不改、作者主权、当前 Scope 不被旧权限替代、完整工具组、真实来源/版本、未解责任保留、提交先于发布、三 wire 同源 |
| Boundary | common 纯选择/验证/投影；application 计划/摘要调用/运行态/回查；persistence 真实身份与事务；现有 frontend 整理记录；agent 继续既有 Provider 执行，不增加控制环 |
| Consumer | 真实 AgentRun 安全点维护 → 下一判断请求 → Tauri 整理记录/历史回查；三 wire 与 durable 恢复共同消费同一 checkpoint |
| Proof | 目标导向的 3/10/20 与异常矩阵、真实持久化及三 wire、原生页面整理/重启/未答问题续行、真实摘要与后继模型行为；适用共同门禁 |
| Acceptance Driver | 复用现有 tauri_slice_verify/native_b71_auto_maintenance/request_cost 的运行时和外部 driver；迁移 C5/C6 与 R02 全 Scope 判据，期望仍由独立 canonical+合法覆盖派生；产品验收感知逻辑=无 |
| Exploration | 已确认 ExplorationService 只有作品/候选/记忆读取，尚无精确会话原文读取；在现有只读探索面接入同一 AuthoringSessionLog，绑定当前 work/session、受原观察预算和 used_refs 边界约束，不建历史副本 |

### 14.3 新增/改造对象的存在性与目标一致性审核

| 需求 / 拟变更 | 已存在 owner 与真实缺口 | 决议 / 首个消费者 |
|---|---|---|
| Scope/讨论的精确身份 | AuthoringSessionLog 已有 run_id + run_sequence、session sequence；SessionHistory.compose 目前只传 run 归属，丢序号；scope_revision 每 run 重置，不能当唯一身份 | **refactor-and-retire**：把既有行坐标传到派生视图并作选择 fence；不新建 message UUID、表或第二历史；Compaction/恢复消费 |
| 统一覆盖契约 | RequestIR.Compaction 只接闭合 call_ids，三 wire 已共用 project；AuthoringCheckpoint/Transcript 均持有追加入口 | **refactor-and-retire**：在同一 covers 契约扩展精确消息选择，移除 tool-only API 假设；保留闭合工具组作为正常覆盖种类，不造第二压缩器 |
| 历史行可信性 | fetch_session 当前只核段格式和行数；真实行/段/run 已有身份、格式与序号 | **refactor**：在现有读取边界验证消息坐标、版本、归属、角色和顺序，再允许投影省略；不复制外部证据 reader 成第二产品源 |
| 纯讨论语义摘要 | TranscriptCompaction 当前只有项数摘要；ChapterSummaryGenerator 属作品章摘要，语义不适用；Provider.Execution 与 RequestIR.Operation 已有单次请求/日志/取消 | **truly-new 的用例职责、复用执行设施**：只在既有 run 安全点内进行有界摘要调用，绑定精确原文、实际 pcall/prun；不生成第二 Run/Loop，不借章摘要承载会话义务 |
| 同一来源的唯一执行资格 | ProviderRunLog 已有真实 initialized owner_refs 与 immediate 准入；整批 coverage_key 会随 Scope/工具覆盖或讨论重分组变化，不能保护同一原文；全仓没有 discussion_source_keys 或等价逐源 fence | **refactor 既有 owner_refs**：新增非空唯一摘要源指纹数组 discussion_source_keys，沿现有 ProviderRun 记录持久；同作品/会话/operation 任何状态已有来源交集即拒 dispatch。planner 读取既有尝试源集合并只在选择时跳过，保留其最近 K 计数，使未知 D 不阻塞尚未尝试 E；不增加表/注册表/第二持久层 |
| 未答问题保护 | AuthorQuestion/Interaction/receipt 已有问题状态、版本与回答来源；工具 validation_result 不等于问题关闭 | **reuse/refactor**：从真实状态保护未解责任；不建 Obligation 表，不以 run completed 或模型自报当解决 |
| 原文按需回查 | AuthoringSessionLog 保存原文；WorkSessionService 有作者 Interaction 分页；ExplorationService 尚无精确 canonical 原文工具 | **truly-new 只读入口、reuse 存储/探索机制**：只暴露当前会话受限原文与来源，不暴露 provider 私有状态/推理，不假装作品 archive 或 session_adoptions 已能承担 |
| 整理事件与 UI | CompactionRecord、AuthoringReplay、transcriptCompactionView 已有；数量仅 covered_exchanges，0 call 的合法整理会被 UI 吞掉 | **refactor-and-retire**：真实区分工具/Scope/讨论数量，迁移既有事件与文案消费者，不增加卡片类型/验收 hook |
| 验收 | 现有 B71/G6 checker 只接受非空 call_ids；R02 checker 要求全部 Scope；request_cost 已支持 3/10/20/Splash | **refactor-and-retire**：迁移独立 oracle 和既有 driver，不取消拒绝规则、不让 wire 自证、不将旧 HEAD PASS 代签本批 |

**原生后端恢复查重（编码前）**：现役 `tauri_slice_verify.sh` 拥有唯一 BEAM 启动/回收，`native_ui_wait` 拥有等待账、进程和 health 监督，现有 Tauri relaunch 仅是客户端；全仓无可复用 backend restart 入口。R03 在原 owner 内提供一次换代：ready 的 `backend_owner` 是本批实际 PID/DB 归属；`native-backend-restart/v1` 的请求、准入、监督确认、完成文件仅属该批外部事实，绑定 run_ref/request_id/restore wait_id/旧 PID，准入与监督确认先于回收，完成再绑定实际新 PID、同 DB 与真实健康/facts。driver 只发请求，原 runner 复用同 env/同 DB 启动函数，外层 seed 只运行一次；不新增 bootstrap、supervisor、产品 hook 或第二恢复 owner。首消费者是 R03 冻结 D→真实 BEAM 重启→新 E 的故障恢复链及原监督反例测试；driver 与事后 oracle 共同复用原 owner 的只读 `readBackendRestartReceipt(dir)` 核身份、原等待窗、实际文件哈希与数据库身份，不复制四文件协议解析器。具体事实边界见现役验收设计 §5，不以客户端重连代签。

**具体模块查重裁决（编码前）**：新增 `RequestIR.MessageCoverage` 仅承载既有消息行坐标的纯选择/来源规则；新增 `RequestIR.DiscussionSummary` 仅承载模型摘要原文的解析/引用校验/投影。全仓无等价现役 owner；它们由同一个 `RequestIR.Compaction` 组合，后者继续唯一覆盖入口，避免在原 Compaction 混合工具组与模型输出两种变更责任。新增 `AuthoringSessionIntegrity` 从原 SessionLog 抽出读写共享纯身份/格式规则，Repo/事务留原 owner；`TranscriptCompactionSummary` 复用执行链做单次摘要；`AgentRunMaintenance` 从原 Server 抽出维护编排；`SessionMessageRead` 是既有探索的只读适配。无新增表/主模型/控制环，首个消费者均为本批真实链路；字段、失败/恢复与原文生命周期统一见 VS-00L §16.2.1。

**Provider 持久事实职责收敛（编码前）**：`ProviderFactMerge` 已是同次执行身份、归属和生命周期的纯判据 owner，本批操作来源形状及准入后不可变身份归并于此；`ProviderRunLog` 继续独占 Repo 查询、`immediate` 事务与一次来源执行资格授予。全仓未有等价的 Provider 记录投影 owner，原 Log 同时承担 run/event/output 写入映射、作者安全 JSON、真实输出字节摘要和 usage/activity 读投影。裁决新增 `ProviderFactProjection`，整体迁移这组互相依赖的纯表示策略，首个且唯一直接消费者是既有 Log 的写端及用量/活动读端；无 Repo、运行状态、新表或第二持久入口。准入、归属或事实冲突仍在原事务整体回滚，摘要映射不得吞错或重新授予已有执行资格。既有 ProviderRunLog/operation admission 与摘要运行测试验证真实消费者；新增唯一 `ProviderFactProjectionTest` 只检验递归隐私边界、等价 JSON 表示和真实文本 digest 规则，不复刻字段映射表。此次职责调整服务 R03 的来源不可换绑与原文保护，不放宽规模基线或失败契约。

**测试职责查重（新增前）**：现役 `RequestIRProjectionTest` 负责三 wire 格式黄金样本，`TranscriptCompactionTest` 负责应用计划和追加/codec，B81 CP3/CP4 负责真实会话存储、交错与恢复；尚无 common 的精确消息覆盖/摘要来源纯契约测试 owner。新增唯一 `RequestIR.CompactionTest` 检验显式 source 表、逐字义务、版本/身份/未来/重复负例与三 wire 保护集；预期从预先写定的原消息与选择表给出，不调用被测 evidence/selector/project 反推。现有应用测试中“当前回合全部工具均可压缩”的专属假设随目标退役，计划统一保留当前回合与全会话最近 K 已闭合项；当前回合已闭合项计入 K，并行工具组仍不可拆。3/10/20 会话机制、持久来源、运行态和 UI 测试继续放各自现有 owner，不增加通用测试执行框架。

**来源级 fence 的编码前裁决**：纯指纹唯一 owner 为既有 `RequestIR.DiscussionSummary.source_key/2`，经 `Compaction.discussion_source_key/2` 暴露；它绑定摘要协议版本、workspace/work/session、真实 run_id/run_sequence、完整模型原文及对应作者原文，排除随批次变化的 source_index。摘要 coverage_key 由有序源指纹派生，不含无关工具/Scope 覆盖；initialized 的 `owner_refs.discussion_source_keys` 必须与本次真实材料一致且先于 dispatch 提交，失败/取消/未知结果永久保有尝试事实。准入拒绝不伪计实际调用；恢复和提交校验重算 key/keys 及实际 pcall/prun/output hash。此字段首个消费者是同 run 摘要准入与 maintenance 选源；原始作者/模型正文只继续存既有 canonical，不写入这些指纹字段。

**原文 UI 外部编排查重（编码前）**：现有 `native_request_cost_drive.mjs` 负责 R01 作者轮次与真实终态，`NativeScenarioHarness` 已拥有唯一 AX 动作、截图、transport 与 owned relaunch，`native_http_evidence` 已拥有真实 HTTP 完整 body 观察；`authoring_history_evidence` 与 `authoring_auto_maintenance_evidence` 已提供唯一 canonical/DB 事实读取。旧 B71 driver 的整理细条函数为带顶层运行的私有编排，不能安全 import，也未走精确原文入口。裁决新增 `scripts/lib/native_ui/request_cost_history_drive.mjs`（及直接对应测试）只编排本次 notice → 完整原文 → 返回 → 客户端重启/重新连接，动作入口唯一消费者为既有 request-cost driver；报告纯结构与交叉身份校验 `verifyCompactionHistoryReport` 由既有 capture 复用，避免第二份 UI 规则；复用以上动作与事实 owner，不新增 DB reader、产品 hook、Transcript、面板或通用执行框架。先从真实 AX 可见细条及作者消息边界选择动作，再以本轮已知 run、合法 canonical checkpoint、同源 `checkpoint_created` 事件和真实 `around_turn_id` HTTP 回包对账；禁止以 latest DB 行选目标或猜测 `turn_range`。HTTP scope 扩展留在既有 owner，原文页要求同 work/session/turn 的唯一 query、完整 body 与请求身份，代理仅扩展已有响应 scope 投影。恢复事件沿现役 `agent-run-activity` 回包核对；多个 Step 补水同一父回合时保留全部请求，要求 request_id 唯一、每份完整且 body 一致，不能择 first/latest 绕过坏回包。覆盖 oracle 同时启用 `verifyExecutions` 与 `verifyRequests`，后者通过既有 logs owner 核同次实际摘要请求的精确原文材料，不另写来源哈希 codec。

**该 UI 场景的独立预期**：10 轮要求原文入口、当前会话返回、客户端重启/重新连接后的同一事件集合与类别计数稳定；该动作不重启 backend，不代签 durable 恢复，未注入重复交付时报告明确 not_exercised，重复 event 输入由既有组件测试独立覆盖；20 轮另要求实际刷新初始页中目标不存在、定位页中同一真实目标存在。`MemoryLog.transcript_page` 的默认 30 限额按 Interaction 行计算，轮数不能代替分页事实；不改限额、不造历史、不追加轮数凑证。目标作者原文字节、目标页行身份、真实事件 ID/类别计数必须逐项对账；AX 证明原文进入窗口，截图保留既有高亮样式待视觉复核，纯 AX 不代签颜色。外部编排/单测成功不等于真实 Tauri 已验收。

**原文导航的实际接线缺口与修复**：外部路径审计发现 `getSessionTranscriptPage` 已接收 `aroundTurnId`，但 `sessionTranscriptPagePath` 没有写入 `around_turn_id`，导致组件 mock 测试通过而真实跨页目标被静默丢弃。已在现役 `sessions.ts` 及 `sessions.test.ts` 修复参数传递/编码，并校验带空格、冒号的 `turn:early 1`；后端既有 around 页与 Interaction 分页未另造接口。root 执行的完整前端 typecheck/lint 与 **53 files / 498 tests / 0 failures** 通过，owned=`4450e3783d2793a3`，证据 `artifacts/model-contracts/b87-r03/20261115/frontend-history-url/`（源码哈希清单及 test.log）。这证明接线与局部回归，不替代本批真实原文跳转/高亮视觉验收。

**外部覆盖 oracle 查重与分责（编码前）**：全仓既有 compaction/checkpoint/maintenance 验收文件只有 `authoring_history_evidence` 的 canonical 读取与 `authoring_auto_maintenance_evidence` 的场景判据，没有独立的纯来源覆盖 owner。将本批新增的覆盖证明从 history 移入唯一 `scripts/lib/native_ui/authoring_checkpoint_coverage.mjs`（及直接对应测试），输入为真实 canonical 坐标、ProviderRun/Output 与同次请求事实；核验精确覆盖、原文哈希、逐字义务、完整工具组及受保护来源，失败保留全部历史。首个消费者为逐调用 Scope 核验、既有 C5/C6/G6、原文 UI 同源核验及 R03 批次报告；不读取 DB、不复制 projector、不从待测 wire/摘要生成预期。history 保持唯一原始行 decoder/只读事务职责。CP4 本批新增的原文分页消费集成 case 移入现役 `SessionMessageReadTest`；原有循环驱动、脚本执行及观察收集整体迁入现役 `TestAgenticLoopFixtures`，由 CP4/SessionMessageRead 两个真实测试共同消费，不复制第二回环。

**批次汇总/讨论测试事实规模分责（编码前裁决）**：全仓查重后，将本批 `evaluatePreregisteredCompaction` 从既有成本报告聚合整体移到唯一 `request_cost_compaction_evidence`；只组合现役覆盖 oracle、同次请求与冻结义务，不实现第二覆盖算法，首个生产消费者为 `request_cost_capture`，直接反例归邻接测试。将既有两个讨论事实函数整体移到 `fixtures/authoring_discussion_facts`；coverage、维护、G6 与批次直接测试共用，不保留 re-export、循环依赖或第二份原文期望。原作者输入文件与哈希保持冻结，合成测试事实不冒充实际模型输出。

**交错/运行态验收分责查重（编码前）**：既有 G6 纯判据目前只存在于 auto-maintenance evidence 私有区。将该完整职责迁入唯一 `authoring_interleaved_resume_evidence.mjs` 与对应测试，auto 保留现役文件/DB/WS 读取 wrapper；不新增 reader 或执行框架。现行目标为已完成的早期讨论可整理，等待 A 的全部原文/问题/工具组受保护，B 完成后用同一原问题回答恢复 A；等待及回答前快照由真实 DB 事实证明，最终请求按 pcall/prun 对账。旧“B 必须覆盖 active A”期望退役。checkpoint wire 字段解析从 auto 私有函数移入既有唯一 `authoring_request_facts`，两个判据共用严格原值；缺键/未知形状不能补齐。运行态端口观测从 confirmation 私有函数移入现役 `process_observation`，confirmation/auto 共用；auto 只读取 runner 的实际 owned_ports，明确外部 Splash 不在清理所有权内，观测故障不等于进程/监听数零。

新字段/模块/探索参数的精确 schema 与生命周期在责任层契约落实后才编码；上述审计不是“已实现”或“已验证”。允许分组 review/commit 的实现步骤，完整 R03 未闭合前仍为 doing，不把步骤改称独立完成批次。

**在途运行投影裁决（2026-11-15，编码前）**：取消目标时序审查发现 `DialoguePlanningService.judgment_run_summary(run, settle)` 会在业务回应时预测 completed，而真实 Server 尚需安全点维护；UI 终态单调合并因此收起仍在途的取消控制。当前 `AgentFinalizer` 已是结果运行摘要的纯投影边界，`AgentRunServer.commit_result` 已独占结果/状态/事件同事务，`WorkSessionService` 已按真实持久 run 重建历史摘要。裁决复用这些 owner，把实际 status/phase/身份白名单投影集中于 AgentFinalizer，Server 在现有输入裁决及最终新增交付边界归一，恢复消费者共享；不新增 DTO/状态/表，不放宽前端真终态单调性，不特判某个模型回应。独立预期为业务原文可交付、维护在途保持实际非终态与终止权、最终状态/事件/存储一致、二次交付失败整体回滚。已有运行/Interaction/维护测试承接反例；现役 native 完成 oracle 同时要求业务回应与真实 run 终态，退役仅凭 TurnResult.completed 结案的旧假设。此处后续修改需重新经过后端门禁，不能复用前一 source fence 冒称最终验证。

**前端运行摘要投影查重**：`WorkspaceChat.stateFromTurnResult` 现为唯一私有转换，但把缺少 status/phase 补成 completed；`agentRunAnchoring` 已拥有运行态合并与消息锚定的纯规则。将该既有转换整体移入同一纯 owner，并复用当前 WireTurnResult/AgentRunStateData 类型、既有字符串身份规则，WorkspaceChat 为实际消费者，原私有实现退役；缺事实只保留业务内容，不能生成终态。测试归现役 WorkspaceChat.agentRunAnchoring，原 ControlDock 与真终态单调性测试保持，不新增组件/模型/验收 hook。

**原生摘要出口查重与修订（编码前）**：封口预审发现成本/交错维护两个 producer 未携带完成门禁要求的 native 身份，成本 partial/fail 也未投影到门禁现役失败字段。全仓已有 `scenario_evidence.assertCommonEvidence` 与 `writeNativeSummary`，分别承担共同原生事实核验与摘要写出；复用它们并按[现役验收 §5.4](../../docs/design/acceptance/model-interaction-coverage.md#54-原生产物与完成门禁契约)修订出口。通用 writer 只接收场景已有 status 裁决与成本出口既有 writeDerivedJson 依赖，默认检查推导继续服务当前真实消费者；不新建 summary 模型/文件、不复制身份规则、不改 task_done 门禁。独立反例先覆盖缺身份、真实 partial/fail、合法可选 null、错 run/scope/driver、截图/等待账缺失及首份证据不可覆盖，再实施。该出口编码时真实场景尚未运行；其后首轮实际结果见 §14.5，冻结作者原文和阈值均不变。

### 14.4 实现阶段的验证与尚未签署项

**机制判据**：同一原始来源只有一份持久执行资格，资格与真实 pcall/prun 在 dispatch 前原子提交；并发竞争、重新分组、取消、失败、进程重建和结果未知都不能再授予第二份资格。不是执行后删除重复结果，也不依赖进程内 seen 集合。原调用结果未知时保留原文与未知事实，不重发；调用事实读取失败不得记为零或猜测次数。此保证是同源最多一次派发，不承诺外部调用必然成功或必然收到结果。真实双数据库连接竞争与未知计费反例分别保存在 `mechanism-check-01/`（22/0）及其之前保留的红例 `mechanism-counterexample-01/`。

**运行摘要阶段后端门禁的源码边界**：运行摘要 owner 与全部当前消费者迁移后，`backend-full-10/` 记录严格 Credo、`mix check`、I3/I1/I2/N-NARR，owned run `c75cc301605b845d`，exit 0、tree finalized；3314 个后端测试全部通过，强制编译无警告，编译依赖无环，架构/ADR/I-CACHE 检查通过，before/after 后端源码哈希一致。该证据替代运行摘要修改之前的 full-07。中间 full-08 的两处 AliasOrder 和 full-09 的 14 个旧裸 map 夹具失败保留；后者只涉及两个 B28 测试 owner，改用既有 AgentRun.new 构造器并保留原作者授权、完整预算和逐字目标，未增加生产兼容分支。独立 `check_module_size --check` 扫描 1010 文件通过，未改规模基线或 suppression；脚本出口修订仍需另验并冻结。

**运行摘要的独立反例与前端证据**：`runtime-summary-red-06/check.log` 用真实 DPS 业务回复进入同 run 摘要屏障，2 个测试均捕获实际 run 为 running、业务回复却预测 completed；`runtime-summary-green-02/check.log` 的 45/0 验证在途完成/取消及二次交付写失败的原子回滚。前端 `frontend-runtime-red-01/` 的两个反例先捕获缺 status/phase 被补成 completed；移除该补值、复用既有 agentRunAnchoring 投影后，`frontend-runtime-final-01/` 的 typecheck、lint、53 文件 501 个测试与 Tauri release app/DMG 构建通过（owned `662dece946ada1b3`，源码哈希前后一致）。这些测试不代签真实模型取消时序或原生界面视觉。

**原生完成判据的职责迁移**：所有查实的在线驱动和离线 evidence 完成消费者复用既有 `live_run_wait.wireTerminal`，组合同 run 业务交付与实际运行终态；在线还要求真实终态回包，真实 DB running 不能被旧回包覆盖。`artifacts/model-contracts/b87-r03/node-terminal-combination-20261115-02/test.log` 记录 18 文件 417/0（owned `0e1b471d0f554c9b`）；首轮 43 个失败及其原因保留在 `node-terminal-combination-20261115-01/`。该目录的 source-fence 明确是验证后的快照，未冒称事前采样；其后若修改产物出口，必须验证受影响契约并重建最终原生前快照。

**验收器独立反例**：原批次 oracle 曾按 run 最早作者归属后续讨论，可能把第 4 作者后的内容误报为前 3 作者内容。独立反例中其它覆盖/原文/后继请求检查全部成立，但作者序号必须为 3；修复按来源之前最近的同 run 作者坐标归属，义务摘录同源，原期望未改。红例 `preregistered-evidence-red/`、owned `dee6fd1aa133cf62` 留存；对应 22 个直接正反例通过。机械检查始终保留 `signed=false` 和语义待审状态，不能替代真实模型对未闭合义务的回应。

**测试环境事故与恢复**：早期 `backend-full-03` 的 I3 命令遗漏显式 `MIX_ENV=test`，向 dev 库写入本次三组 fixture，随后因 Strata 不可用失败。原失败日志保留；恢复以该命令 SQL 日志的精确 ID、标题与写入时间范围识别本次 69 行，先在线备份、再单事务删除本次 fixture，并逐表比较所有非本次行的前后哈希。`invariant-env-recovery-03/result.json` 记录 `restored_owned_test_records`、`unowned_rows_identical=true`，备份 SHA 为 `566502ad198e052d17bed540a5a5797523a2e71f89498a077a7bf20eb216766e`；没有重置作者库。此后全部后端验证在显式 test 环境及 owned 隔离数据库执行；失败没有被改写成通过。

上述相对目录均位于 `artifacts/model-contracts/b87-r03/20261115/`。full-10 只证明 Scope 修订之前的源码阶段；首轮真实三轮已失败并保留，后续职责修复见 §14.5/§14.6。仍待修复后的真实 3/10/20、按需探索正例、原文定位与视觉、交错问题、摘要取消、提交失败后的新来源与真实后端恢复、最终 task_done/full scan 和可 review 提交；这些缺项未闭合前本批保持 doing。
### 14.5 首轮真实三轮反例与上层目标复核（2026-11-15）

`native-3-01/` 已实际运行，三个作者输入均逐字匹配冻结文件；真实 run 均在业务回复后进入 completed，未发生探索、摘要或 checkpoint。该批 status=fail，唯一机械失败项为三轮低压：同次 pcall/prun 的真实 input_tokens 为 13992、22566、31827，最大值越过原定 22400 阈值；cached 是输入子集，未重复累计。原模型能力 262144、产品维护窗口 32000、比例 0.70、最近项 K=4 均未改。源快照 `native-source-before-01.json`/after 核实运行期间源码未变，首份失败及全部日志保留。

原始请求与 canonical 对账确认每轮新增 Scope 均来自真实消息，并非历史组合或 projector 重复投影。三份 Scope 的共同 facts 均为 14597 字节（章节 8173、角色 6200），每份还含稳定操作定义 3878 字节、探索描述 1754 字节；历史交互预览从 164 增至 4604 字节，goal.text 又复制本轮作者原文。维护器在第二、第三轮真实进入规划；三条讨论及对应作者 Scope 全处于最近 K 保护，零可整理来源是正确保护，不是漏调度。相关证据见 `native-3-01/maintenance-path-audit.md` 与原始 DB/请求。

作者效果复核发现三轮均保留风险表尚未完成，未把暂定视角当成任务履行；但首轮局部把模型假设说成作者已给定事实，第三轮主动提到无关的“沈砚”作品线。后者与默认 Scope 预装相符，实际没有额外探索读取。正文由 canonical、同 run WS 与 Interaction 三方交叉证明；日志未保存完整 SSE 正文，不声称另有原始模型全文。独立复核见 `native-3-01/independent-author-pressure-review.json`（SHA-256 `c0591d6e84c960f3bad307a5a6dd4782a8bbe607b62cd7d37c720a4f08f6cffd`）。本批不能签全语义通过。

依据愿景 §2.4、AGENTS §设计原则及 VS-00M §5.2，先修订 [VS-00M §5.2.2](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md) 与 VS-00L §19.2：从材料生产责任消除重复供给，保持 canonical 历史、当前回合与最近 K 保护，不在历史投影层增加隐藏过滤。三轮低压是本冻结对照场景的独立预期，不扩张为任意三轮的保证，也不因本次失败调阈值、作者输入或窗口。

### 14.6 判断材料职责修复的编码前裁决

**独立目标与反例**：普通新故事讨论首次请求不默认供应其它作品章计划、章摘要、角色长档案或全名册；后续请求不从 Interaction 再复制作者/assistant 正文。稳定能力定义只由协议底座声明，当前允许集、预算和状态变化不能被旧声明恢复。需要作品信息时，真实模型能主动发现章节/人物、读取有界完整来源，真实观察进入下一次判断及相关 writer，引用与版本只能绑定实际读到的材料；猜中合法但未观察的角色 ref、跨作品对象、tentative 档案、过期指纹和把目录当正文已读均应拒绝。作者原文字节、既有原文回查、未完成义务、实际登记/采纳事实及专业 writer 的完整目标基线继续保持。

| 编码前七问 | 本次裁决 |
|---|---|
| Contract | 消费愿景 §2.4、VS-00M §5.2.2、VS-00L §14/§16/§19.2、B29 角色指纹和现役 RequestIR/Observation 契约；查询仍是既有 explore_request 的 tool/query，不新增模型工具或表。 |
| Invariant | 每种事实由其现役责任者生产；默认判断材料满足最小必要供给；真实读取与来源/版本对应；当前权限不能由历史恢复；原文、候选采纳边界与一次来源执行资格不变。 |
| Boundary | novel_application 的 DPS/协议/交互投影/探索/角色绑定，消费 novel_domain 和 novel_persistence 的既有真实读口；外部验收脚本记录实际请求。不得为此全局删 DialogueContext、改数据库事实、改作者 UI 流程或引入兼容分支。 |
| Consumer | 当前判断器、其同 run 探索后再次判断、角色精准候选执行，以及 writer 对实际 Observation 的引用校验；没有当前消费者的新抽象不建立。 |
| Proof | 先写独立反例，再核材料缺省、目录/详情分页、跨作品/状态/版本拒绝、实际观察引用和稳定 Base/当前 Scope 权限。保留首轮失败；原冻结 3/10/20 与交错场景重新取真实证据，并加现役 G2/角色正例，stub 只证明接线。 |
| Acceptance Driver | 继续 native_request_cost_batch/drive 与 native_b71_batch/live/auto 及原有 evidence owner。产品验收感知逻辑为 no；外部 Splash 参数按真实 runtime 配置，外部服务无 load/unload/stop 所有权。 |
| Exploration | archive_read 正常章节/人物目录与对象详情查询复用 ReadingProjectionService、CharacterProfile/AdoptionRepository；真实 ref/指纹/coverage/分页进入现有 AgentObservation，再进入后续实际请求和 used_context_refs。目录只发现对象，不伪装完整正文；不按作者关键词预装 packet。 |

**逐实体复用/退役裁决**：DPS 已拥有判断 Scope，收敛其材料白名单及实际 base_refs；JudgmentProtocol/AuthoringTaskPolicy/CapabilityRegistry 已拥有稳定协议与能力定义，移走重复定义但保留本 profile 的真实定义与当下 allow-set；TurnInteractionService 的 context_payload 只有 DPS 生产消费者，退役其中重复原文预览，保留登记/处置/采纳事实与来源。领域 goal 和原 Interaction/canonical 记录保留，Scope 仅引用 goal 的来源与版本。ExplorationService 已独占探索目录/观察，补正常 chapters/characters 发现、详情分页和 metadata 的真实 refs/versions/coverage；CharacterProfile 与 AdoptionRepository 已拥有人物状态/工作区/指纹与最终原子采纳核验，复用其绑定且要求实际观察，不复制指纹算法。JudgmentToolContract/AuthoringTaskPolicy 同批退役“从默认人物索引复制 ref”的规则。上述均有本段指定当前消费者，不新建 reader、registry、packet、缓存、Kernel、控制环或第二事实存储；若具体实现提出新实体，必须先另行裁决，不能以此段笼统授权。

**实施与验证顺序**：先完成责任层设计和本计划，再在现役测试内固定反例；产品投影与探索链同批迁移，退役只保护默认预装的旧测试。单独迁移现役 G2 live 的 provider/runtime 与 owned cleanup，沿真实同请求 Base/Observation 证据，不用旧 PASS 代签。全部改动完成后重跑受影响测试和完整后端门禁、重建原生源码快照，再以新目录运行原冻结输入；新产物不得覆盖 `native-3-01`。10/20、原文视觉、交错/取消/恢复及完整 task_done 未闭合前仍为 doing，未提交代码。

**现役 owner 补充裁决（编码前）**：`AuthoringOperation.runtime_scope/2` 已唯一投影 authority_scope/budget/consumed_budget，提升该既有纯函数供 JudgmentProtocol 复用，避免第二运行事实组装器。`WorkArchiveService` 已拥有应用档案读取边界，承接 ExplorationService 既有 archive facet 查询/格式策略和本次目录/详情分页，返回真实材料 DTO；ExplorationService 保留唯一工具目录、预算和 Observation 包装，二者不循环依赖，原 panel 消费者保留。人物操作由同一 CharacterProfile.observed_target 在协议及 PendingArtifactWorkflow 实际候选构造前核验观察与当前指纹，不能在后二者之间静默换成未观察的新基线。narrative_role 修改所需身份/消歧字段、当前叙事身份、采纳状态和真实完整指纹必须已完整返回；长 summary 的未读页明确保留，不为无关全文强迫续读，也不把目录当详情。既有三字段 fallback 指纹和缺状态对象不得进入新真实观察绑定。

**真实请求引用日志查重（编码前）**：当前 LLMLog 记录真实 HTTP body 与 pcall/prun，但没有同请求 IR.refs；ProviderRun.metadata 也没有该事实。复用唯一 Gateway → LogContext.with_provider_call → LLMLog 记录链，将 Gateway 实际传入 adapter 的最终 IR.refs 随同调用作用域传递，LLMLog 在现有 request 下记录 refs（base_refs/observation_refs/used_refs 原值），不写入 HTTP body、不复制材料正文、不新增请求表或日志文件。LogContext 公开入口原地迁为显式四参并迁移全部当前消费者，作用域结束/异常/嵌套/并行仍恢复原值，turn 入口清空旧绑定；未知引用不补成空数组。现役 gateway_execution_refs/LogContext/LLMLog 测试覆盖两次不同请求、真实 SSE 适配器与错误记录、作用域恢复和正文不变；外部 authoring_request_facts/liveRefsCheck 消费同一记录，缺证保持失败，不能推导来源。

**人物原生正例查重（编码前）**：B29 已有真实 seed、作者原文“指定老沈为主角”、页面 driver、candidate 卡片读取及 before/after DB capture。复用 `tauri_slice_verify.sh b29-existing-character-role-revision`，只在同一外部 owner 增 `B29_NATIVE_MODE=r03-candidate` 冻结边界：真实 Splash 参数沿现役 profile，动作停止于 T1 候选并取得 t1-after/final，零采纳、零 T2；这不代签旧 B29 全矩阵。新模式补实际目录/详情探索→后续 judgment 的请求身份/refs/指纹对账，继续使用现役 history/call/refs reader，原 input/seed 不变、没有新 batch/driver/产品 hook。精确判据先写于现役 acceptance §5.5 后才编码。

**能力目录与对象读口查重（编码前）**：原 DPS 判断名称集合与 Pending 四组操作名称迁入既有 AuthoringTaskPolicy，当前消费者分别通过 judgment_capabilities/0 与 artifact_capabilities(kind) 取同一事实，效果/风险/契约仍由 CapabilityRegistry 定义；Policy 不反向依赖业务 workflow，不新增注册表或两套名单。CharacterProfile.target/2 复用既有单对象持久读口，统一真实同作品、明确 accepted 状态及完整持久指纹；WAS 详情与 observed_target 共用它，不为单对象扫全 roster。仅退役 CharacterProfile 内动态导出探测/旧档案降级/三字段伪指纹；persistence_character_reader 仍有十个专业消费者，保留其现役职责。

**已供应观察的来源裁决（编码前）**：同 run 不是已读事实的定义。判断器以本次 prepared RequestIR 经既有 Compaction.project 得到的真实可见消息，再用 RequestIR.observation_payloads 取得真实观察叶；已有历史详情仍可见且当前指纹一致时可复用，被 checkpoint 隐去、只有累计 refs、目录或模型自报均不能取得资格。CharacterProfile.observed_target(work_id, ref, visible_payloads) 是唯一匹配规则，返回 {:ok, target, original_leaf}；协议成功的既有 judgment 仅增加内部 character_observation，保存被选中的原 canonical 叶，不从模型参数读取，也不重建基线。Pending 实际派发用同一叶重新核当前指纹，不重新组合历史，不另传全供应集或接受 raw exploration 兼容形状。该字段只在本次判断→候选链消费，不进入模型工具 schema、HTTP 或 Scope，不创建新持久实体。另补已供应历史有效、隐藏/过期/缺字段无效的独立反例。 既有 reply_record.supplied_observation_refs 由相同 prepared 可见叶生成，DPS 原 raw explorations 来源退役；未实际 append 或 checkpoint 隐藏的观察不得进入该次供应声明，B27 同源测试核真实请求/回复记录。

**测试与外部证明 owner 审计**：B29 现役文件原纯测试为 async，候选派发旧夹具依赖 fake roster/work/fingerprint；该文件新建 DB 分区 B29CharacterProfileObservedDispatchTest 已先写红例，随后补齐存在性/职责审核，不能将这次顺序记作创建前已审。该分区专管真实候选派发，原六个 fake 派发用例整体迁入并退役假 context 通道；既有采纳事务及采纳后读投影测试继续各自职责，不并行两套派发契约。外部全仓没有 B29 纯 Node 判据 owner，批准唯一 native_b29_evidence.test.mjs；新增唯一 authoring_character_candidate_evidence 只承载既有 candidateFacts/stateChecks/zeroWriteBetween/候选身份字段规则的整体迁移与当前 R03 取证目标。旧 B29 与 R03 共用它，native_b29_evidence 保留唯一 IO/流程聚合，history/call/request reader 复用，无 re-export、新 DB reader 或新验收框架。新纯判据消费真实 before/after、canonical/Provider/同请求与候选事实；独立来源字段与指纹不能从候选/观察反推。

**本阶段红绿证据**：minimal-scope-red-01 的四个独立判据全部在预期责任处失败（owned 13a18c38985bd1c6）；archive-observation-red-01 为 9 例/7 失败、2 正例保持，包含未观察目标被放行及派发时默许新基线（owned c79f92f531877428）。request-refs-red-01 捕获真实 SSE 适配器日志缺 refs（5/1，owned 9b9078b3b566da1e）；显式传递本次 IR.refs 后 green-03 的 25 个 telemetry 与 5 个 agent 测试通过（owned c435beb8a3deddfa），验证两次不同供应集、HTTP 字节不夹元数据、错误记录和上下文恢复。中间 green-01 的子 app 入口加载错误、green-02 的测试输入未声明 refs 却预期三空数组均保留；修正入口与独立 fixture，不让生产补空冒充已知。均为隔离 MIX_ENV=test；这些证据不代签原生或整批 PASS。

**分页执行资格裁决（编码前）**：DPS 已有 continuation_only? 与两轮普通/八轮分页预算，但 JP 目前只验工具在允许名单，未执行同来源/next_offset 限制。现役 ExplorationService.chapter_query、SessionMessageRead.parse_query、WorkArchiveService.selector 已各自唯一解析对应参数；后二者提升窄公开，ExplorationService 复用它们统一 continuation_request?，JP 在既有 continuation_only? 分支消费，DPS 从最后真实档案页生成同一预算坐标。无新增控制循环、预算或 parser。反例先覆盖人物 A 后改读 B/目录/跳页/换工具、会话改 run_sequence、章节改 ref；原精确下一页保持可读，不调整上界。

**目录的实际消费者裁决（编码前）**：CharacterRosterNarration/TurnExecutionService 与 ExplorationService.role_fact_note 已按真实 narrative_role 回答零/一/多主角；移除默认全名册后，正常只读查询仍须在既有额度内可达。characters 显式目录补 narrative_role/status 轻量列，coverage 列明实际字段/条目范围；不含自由文本 role、summary、updated_at 或详情基线。详情所需完整字段与指纹仍是精准修订前提。独立正例用三位 accepted 人物呈现两个主角，反例排除外作品/tentative、不将未标记者猜为主角、目录不得获得 execute 资格。 ExplorationService 的 character_role_note/role_query/role_fact_note 仅在 memory_recall 按关键词暗读人物并拼文，人物来源/版本却未进入观察；正常显式目录已承担当前消费者后，同批退役这条隐式补料及其专属测试。独立空记忆反例要求主角关键词不能凭隐藏档案生成记忆事实，正规 character_roster 及其叙述消费者保持。 章节目录的 has_prose 复用 ReadingProjectionRepo 已存 accepted/edited_accepted 正文 word_count>0，WorkspaceContext/ExplorationService 已有该语义；同名 tentative-only 章与 accepted 章的独立反例先行，不供正文或推定正文已读。

**外部及 deterministic Provider 消费迁移裁决（编码前）**：G2 的 pageCheck 与附属同请求匹配整体移入既有 authoring_call_evidence.observationNextRequestEvidence，G2/B29 共用，不保留双实现。B71 pending oracle 按 acceptance §5.5 核身份/状态/标题/前后继/计数/覆盖，正文的完整证据仍归已有 writer/canon owner，退役默认 body_preview 与正文替代身份断言。slice_verify、pending_dialogue_input、stub 三个现役测试 Provider 改为消费实际 Scope 元数据及按需探索观察；不得读隐藏 DB、伪造 observation 或恢复默认材料，只证明协议接线。专业 writer 的完整基线与当前输入契约保持。没有新的模块或注册表；测试先覆盖无正文的合法状态、缺/错身份字段及实际探索往返，再迁实现。 G2 现有 provider_events.started 查询从 authoring_run_evidence 私有读取提升为同文件 readNativeCallStarts，G2/B29 两个当前 caller 复用，原查询不复制，不新增事实文件。

**职责修复的中间验证（未签原生）**：scope-history-red-03（owned ad08a394741191f5）捕获真实可见历史详情被旧 raw 入口拒绝；同组 checkpoint 隐藏/累计 refs 拒绝正例通过。red-01 的工具块参数顺序错误及 red-02 的 refs fixture 形状错误保留为夹具错误，不计产品反例。archive-index-red-01（05fea086e3c8bdb0）捕获目录缺真实多人身份及记忆查询暗补人物；archive-chapter-red-01（f9563334f10cce89）捕获同名章节无正文状态。修复后 archive-binding-focused-01（833c91fca9e4e3a7）六个现役应用文件 66/0；先前 scope-history-green-01 的唯一 refs 夹具形状错误已按契约修正。pending-metadata-red-01 捕获旧 Scope 正文要求及可缺身份的错误，第三失败仅为拟迁字段名尚不存在，不冒称语义反例；pending-metadata-green-01（cb313b73fc6a7f2c）pure+IO 66/0，原 writer 字节/采纳前后 canon/动作绑定仍核验。外部 G2/B29 有限联合 g2-b29-final-01（28ca2a1f96d18785）273/0、449 个 scripts 文件前后哈希一致；正式模块规模门禁另报 JP 与探索测试超 ratchet，仍待按真实职责收敛，不改基线。provider-material-red-01（297a92cadbb875e9）两条真实目录接线反例失败；首次 green-01 已通过 canonical 读取，但两个旧 pending 正文 fixture 尚待迁，不能计总体绿。续读 red-02（450a4fa05c05aa65）捕获换对象被放行与档案续页资格缺失，red-01 的空权限构造错误单独保留。全部是中间源码阶段证据，完整门禁及真实场景继续待完成。

**测试职责收敛裁决（迁移前）**：ExplorationServiceTest 的人物关键词不得暗供档案 DB 反例整体迁入已有 B29CharacterRoleConsumerRefreshTest。该 owner 已验证人物主档案与正规只读消费者的真实刷新，本例对照同一当前人物事实在 memory 路径中不得被无来源供应；探索测试保留通用目录、元数据、分页职责。无新模块/fixture、无断言删除，正式规模规则与 baseline 保持。

**判断职责收敛裁决（迁移前）**：JP 的角色动作绑定整段迁回已有 CharacterProfile.bind_judgment(judgment, work_id, visible_payloads)：只校验角色操作、真实作者指定的叙事身份、实际详情与当前指纹，并在原 judgment 绑定选中的 canonical 叶；JP 继续独占 prepared 请求与可见叶提取，Pending 仍用现有 observed_target 重核，不新增 DTO 或来源 reader。固定能力/探索定义组合与当前名称允许集的合法性校验迁到已拥有这些规则的 AuthoringTaskPolicy.judgment_definitions(catalog) / validate_judgment_options(options, exploration_tool_names)；目录/名称由现役 ExplorationService 静态接口显式传入，效果定义仍复用 CapabilityRegistry。该校验只负责名称是否属于定义目录，不扩大为权限/运行预算判定；原 JP 函数主体退役，当前唯一消费者为 JP，无 Policy→Exploration/Workflow 反向依赖。结构调整保留原观察/权限反例，不以基线例外或压行通过规模门禁。

**B30 现役消费者迁移裁决（编码前）**：章节编号维护判断原依赖默认 Scope 的章节与 planned_volumes，后者已由现役 WorkArchiveService.profile 的真实“预计卷数”行提供。测试 Provider 的既有 chapter_structure_arguments 先取得 chapters 目录，非空时再显式读取 profile；两份实际可见观察齐备后保留原卷号/越界/多卷歧义规则。planned_volumes_from_prompt 仅从实际 profile 观察的明确字段行读取，已读但缺值保持未知，不从 Scope、DB 或默认数值补材料；没有新字段、reader、预算或产品策略。对应旧三例迁 canonical 目录/简介，保留原执行/第9卷拒绝/多卷澄清目标，增加未读简介须取证反例。



 TestProviderPrompt 已是测试请求读取 owner，将 SliceVerify 已有 observation_payloads_of_tool_message 的读取职责迁入其 visible_observations，复用 RequestIR.Compaction.project 与 observation_payloads；SliceVerify/stub 共用实际可见档案观察，不建立第二投影器。专业 AgenticPlanDraftPlanner 仍明确生产 facts.chapters/goal.text，相关解析保留在专业计划路径；判断路径独立走按需读取，不以专业材料作为旧判断协议兼容。

### 14.7 来源唯一性机制复核（2026-11-17，实施前裁决）

**作者纠偏**：本次要求“从机制上保证没有重复，而不是防重”。此前会话中提出的 Available/Reserved/Committed 通用状态机与额外 MessageID 只是未经查重的建议，不视为已采纳或已实施。本次重新读取 AGENTS、愿景 §2.1/§2.4、责任契约、运行状态机与 Git 历史。工作区基线仍为 `f7f8e461`，219 个已有变更保留；证据 `artifacts/model-contracts/b87-r03/20261117/ownership-mechanism/before.json`。

**已核实的机制与缺口**：`ProviderRunLog.admit_operation` 已在 SQLite immediate 事务内先取得来源执行归属，再放行 Gateway；不是执行后删重，不能为了措辞否定该机制。`47a7fb98` 也已经把会话覆盖验证放入原提交事务。真正偏差是 source_key 将消息身份与正文/协议版本混在一个 hash 中，同一 canonical 坐标改变正文就会得到新资格；并且 Summary.prepare 当前信任内存 plan 的讨论材料，在 dispatch 前没有以实际 canonical 持久源核实。最终 checkpoint 拒绝不能抵消已经发生的错误调用。

**独立目标与反例（先于实现）**：同一作品/会话/run/run_sequence 始终是同一来源，不因文本、作者原文、source_index、摘要协议或分组变化获得另一份执行权；两个不同坐标的相同文本仍是不同来源。未持久、错作品、非已完成外 run、坐标/版本/原文字节与实际源不符的计划必须零派发、零准入；持久读失败也不得把未知当空历史。来源核实与资格分配须处于同一写事务，不能先读后竞态写；调用发生时恰有一份已提交归属，已取得资格后的普通事件/最终结果不可改绑。内容变化必须使完整请求的完整性摘要变化，而不是改身份。重复/并发和未知结果继续保持最多一次本地派发，不把缺少本地结果当作外部没有执行。

**方案比较**：A 继续补充 attempted_sources 排除条件，不能解决来源身份和消费边界，拒绝；B 新建通用来源状态机/租约/任务表，会与 ProviderRun、AgentRun 和 canonical Checkpoint 重复持有事实，当前无需，拒绝；C 在现役 ProviderRun 原子准入中落实稳定身份与实际来源核实，保留已有执行/取消/预算/恢复 owner，采纳。本决议是工程实现选择，不改变作者目标、冻结场景或已有主权边界。

| 七问 / 存在性 | 本轮责任裁决 |
|---|---|
| Contract | 修订 VS-00L §16.2.1，分开来源身份、请求完整性与已提交覆盖；不是把 §14.3 历史指纹裁决改写成从未发生。 |
| Invariant | identity 不含可变内容；取得归属前真实源核实；读核实/竞争裁决/initialized 写入同一事务；未获归属零派发；原文/当前范围/未解义务不变。 |
| Boundary | DiscussionSummary 纯身份；AuthoringSessionHistory 复用真实会话行读取及已有坐标/来源解析；Summary 冻结材料与内容摘要；ProviderRunLog 只持有事务及注入的窄核验，不反向依赖 application。 |
| Consumer | AgentRunMaintenance → Summary.prepare → Execution.with_admission → ProviderRunLog 的现役唯一路径；checkpoint 恢复继续核对同次请求完整性。 |
| Proof | 先录同坐标改字节、无持久源、事务内核验失败的红例，再验证真实持久源正例、两个独立连接竞争、拒绝后无调用/无行、同源重分组、跨作品、取消及未知结果。期望来自预注册 canonical 输入和真实调用计数，不来自被测 hash。 |
| Acceptance Driver | 复用 R03 既有 3/10/20/交错/取消/恢复与独立外部 oracle，不改原输入/阈值/完成标准；局部测试不得代签完整 R03 或页面。 |
| Exploration | 不新增工具或作品材料；session_message_read 及原文历史不变。 |
| Existence audit | 无新增表、列、模块、主模型、状态或 UUID。现有 DiscussionSummary.source_key 原地修正；现有 AuthoringSessionHistory 增加由 Summary 直接消费的真实讨论来源核验，复用其读取/normalize/坐标及 Compaction 的来源规则，不另写 DB reader。ProviderRunLog.admit_operation 原地收紧为必传来源核验的三参入口，Summary 与现役持久测试直接迁移，不保留二参兼容。coverage_key 改为完整冻结讨论材料的 digest，沿同一 owner_refs 字段；原文不写入 ProviderRun/Output 摘要。 |

**持久格式边界补审（编码前）**：仅替换 hash 算法会把既有旧指纹错误当作另一来源，反而重新派发。复用现有 discussion_source_keys 字符串字段，当前坐标身份编码显式为 `authoring-session-source/v1:` 加固定顺序 `[workspace_id, work_id, session_id, run_id, run_sequence]` 的规范 JSON；格式标记属于身份编码，不含摘要协议版本，不新建字段/表。纯格式验证归已有 DiscussionSummary，ProviderFactMerge 复用；ProviderRunLog 的归属读取改为显式 `{:ok, keys} | {:error, unsupported}`，旧格式/缺来源不能当空集合，也不回填或抹除。读侧和同事务准入均拒绝不支持的已有归属。planner 参数改为 owned_source_keys，明确它是持久执行权投影，不是已执行或已完成清单。所有现役消费者/测试直接迁移，没有旧接口/旧格式兼容分支。另由既有 MessageCoverage.turn_positions 核实源作者回合确实可定位，禁止用空作者文本填补未知来源。 反方复核进一步排除用 hash 代替主身份：直接编码已有复合坐标，避免引入概率碰撞；读侧解码后必须与当前 scope 一致，且重新规范编码与原字符串逐字相等，空白/转义别名不得成为第二份资格。内容的 SHA-256 只用于冻结请求及响应完整性。

**测试职责归位（迁移前）**：本轮新增的“真实持久来源 → 执行准入”消费者集成测试归现役 AuthoringSessionHistoryTest，复用其真实段 seed 与既有 Stub/Gateway 事件回调；原四项材料篡改、活动 run 拒绝、零派发及合法来源可执行控制组完整迁移，补未持久源和跨作品反例。SummaryTest 保留单次响应/持久输出/取消及运行态维护职责，不复制 CaptureProvider、环境 setup 或夹具模块；无新测试文件、无断言缩减、无门禁基线修改。

**反方与未闭合边界**：即使取得执行权后从不重发，也不等于作者目标已完成。已完成 Provider 输出与最终 checkpoint 之间仍有可恢复性缺口：当前 ProviderOutput 只存安全摘要/hash，未持久的正文不能凭 hash 复原。不得把这种状态显示为成功、自动重新授予资格，或将 raw text 偷塞入作者安全日志；完整处理及原生故障证据仍属本 R03 未闭合范围。纯防重表不能修复此缺口，亦不以本轮准入修复签署完整恢复。

### 14.8 续行复核与现役消费者闭环（2026-11-17，实施前）

现场仍为 `f7f8e461`，219 个既有变更、无暂存；五份原 WIP 哈希不变。本次快照为 `artifacts/model-contracts/b87-r03/20261117/continuation-20261117T073614Z/before.json`。显式 `MIX_ENV=test mix compile --warnings-as-errors` exit 0；来源/准入/摘要集成重跑 53/0（`ownership-focused-01`，源码前后不变），包含两个独立连接与未知结果不重发。随后完整后端 `backend-current-01` 仍有 13 个应用测试失败，不能沿用更早全量 PASS。

**资格与完整性的反例（修改前）**：同一 operation/scope 下两份不同 canonical 坐标，即使请求完整性摘要碰巧相等，仍是两份不同来源；完整性 digest 不是执行权身份。现有准入 SQL 的 `coverage_key 相等 OR 来源相交` 把两类事实混用。先在已有 ProviderOperationAdmissionTest 写“同摘要、不同来源各自可取得一次资格”的独立失败例，再让唯一准入事务只按真实来源坐标裁决重叠；coverage_key 继续不可变且用于同次请求/结果完整性核验，不删除它，不引入新表或第二 owner。Summary 的准入回调以同模块私有职责分离，取消与来源核验仍在原边界执行。

**消费者迁移判据**：§14.6 已批准判断最小供给，现役回归不能要求默认预装章节、人物或重复 goal.text。steer 必须仍证明当前 receipt 的完整原字节及 source/version；已读章节身份和覆盖从实际 Observation 验证；版本预期来自调用前实际持久源，不来自被测 projector；人物候选派发先用现役探索链形成真实 canonical 详情并绑定，再核候选/零写入/trace，不恢复未读 ref 旁路。提示规则测试保留系统可读事实先取证、已读充分事实直答、统计不证明质量及未答义务保护，不再保护“未供应目录亦可直答”的旧假设。B31 计划链失败须查实际请求与拒绝原因，不能增加无业务意义调用或删等待判据。

**职责与查重**：本段不新增模块、Schema、表、事件或测试框架。来源事务仍归 ProviderRunLog，材料核实仍归 AuthoringSessionHistory，规则仍归 AuthoringTaskPolicy，真实角色详情仍归既有 ExplorationService/CharacterProfile；现有测试 owner 原地迁移。Logger 的同调用 refs 只登记为已存在 metadata key，保持普通 formatter 不输出该载荷；结构化 LLMLog 继续唯一消费。规模/复杂度问题只允许按现役职责归位，禁止压行、提高基线或放宽阈值。I-CACHE 如需迁移，只调整已退役生产接口的输入夹具与上层已经修订的供给责任，前缀比较算法、三 wire 与因果/原字节不变量保持；实施前须明确其现行设计依据。

源码、独立失败例、验证与最终原生证据分别留存。上述 53/0 仅证明局部机制；真实 3/10/20、原生回查/取消/恢复、默认完整扫描与 task_done 未闭合前，R03 保持 doing，不提交未经验证的完整批次。

**B31 因果定位与小职责归位（实施前）**：`b31-causal-02/diagnostic.log` 捕获到新增目录读取直接分支发送 `frame_type/record_only/reply_included` 三个已退役字段，生产 schema 正确拒绝；同时目录默认分支抢占既有 plan-exhaust 专项刺激。修复只在现役 SliceVerify：探索构造器直接产生四个现行字段（action/reason/dialogue_goal/explore_request），显式专项计划先交还已有计划裁决链，后续计划仍真实读材料；不增加产品场景识别、兼容字段或无意义调用。现役 canonical IR 测试补完整参数集合断言，B31 保留原输入与 plan_drafted→awaiting_author 断言。CharacterProfile 的读取范围/形状/完整字段/新鲜度检查拆成同一模块私有职责并保持错误顺序；SliceVerify 的主角问答读取分支抽成私有函数，不引入新实体。

**模块职责与探针审计（实施前）**：完整后端 `backend-current-02` 3,340 项均无断言失败，但 AU03 测试未使用的默认参数令 `--warnings-as-errors` exit 1，不能报全量 PASS。规模修复按现有职责：立项修订字段枚举与值校验归已有 JudgmentToolContract，协议只消费其结果；同 schema 枚举与现行错误顺序保持，无新 validator。现存 `SliceVerifyQualityRevisionFixtureTest`（原大文件内独立模块）原样移到同名职责文件，4 个测试及全部 setup/helper 一起迁移，不新增类；日志私有字段裁剪用例归已有 SliceVerifyLogTest，复用其日志读取和生命周期，并修复其配置恢复误写 novel_common 的真实隔离缺陷。请求材料读取用例归现有 canonical IR 测试，移除原重复 helper，不能删断言换规模绿灯。

I-CACHE 按 VS-00L §19.2 / VS-00M §5.2.2 的既有最小供给裁决，在 VS-00I §4.3 登记判断 L2 为实际供应的作品身份/标题/版本；旧强制预装章节尾项不再代表目标。驱动只迁移已退役 judgment_scope 参数和实际材料引用，并增加未供应章节绝不能进入 Scope 的独立断言；共享前缀计算、tools 字节比较、enforce、三 wire 和专业计划的全章节材料断言保持不变，不通过减少专业必需材料、拼第二样本历史或降低阈值通过。

**日志责任纠正（实施前）**：`core-gates-01` 已实证 compile/模块规模/diff/xref/arch/I1/I2/I3/N-NARR/10 行 I-CACHE 通过；Credo 仍因五处 request refs metadata 失败。前述“全局声明 metadata key 即可”的判断撤回：已读本地 Credo check，实际只检查 formatter 输出键。目标不是打印更多材料换绿灯，而是请求证据不进入通用日志。已核对 LogContext/LLMLog/Gateway/SSEStream.Result：现役最终日志在调用者进程同步写出，没有跨进程消费者；LogContext 已拥有同次调用生命周期，新增只读 getter 的首个消费者为 LLMLog，不建第二 owner。按 ADR-0034 新补充将 refs 移出 Logger，保留同次调用私有作用域、未知与真实空值、所有异常路径与关联键；旧全局配置声明同批删除。先增加作用域内 metadata/snapshot 不含请求载荷的独立失败例，再修实现；现有 Gateway 真实 adapter 逐调用 refs/HTTP body 不污染回归必须继续通过。

### 14.9 断线恢复与真实十轮暴露的事件归属缺陷（2026-11-17）

**状态仍 doing，未提交/未签 R03。** 本次恢复同一 Session/HEAD；226 项既有改动及原五份 WIP 的基线见 `artifacts/model-contracts/b87-r03/20261117/reconnect-20261117/before.json`，原五份哈希未变。当前 compile exit 0；前次完整后端 3,345 tests/0 failures 的源码比对仅剩外部测试修复差异。本次该文件 24 tests/0 failures；默认完整扫描 Semgrep 已清，仍 19 pass/2 fail（过期 task_done/UI manifest 与已登记历史 gitleaks），不能报全绿。

**原生证据**：`native-3-reconnect-01` 使用原冻结输入/完整隔离副本/模型和阈值，exit 0，实际 input tokens 9407/11277/13730，均低于 22400；零工具、零 checkpoint 是低压控制的正确结果。独立实际 DB/Provider refs/作者原文核对见同目录 `independent-author-review.json`：风险表仍待完成；暂选被扩成另一建议作废、裸 Markdown/中英混用仍保留为语义/呈现问题，不签全部产品质量。`native-10-reconnect-01` 的十轮对话已完成，真实三条整理事件计数分别 4/2/3；第六、七、九轮的细条在实际 AX/截图可见。**首次客户端重启后的历史细条恢复失败，exit 1**，旧失败目录不可改写。两个批次源码前后 hash 完全一致。

**已验证根因，不再猜接线缺失**：十轮真实 SQLite 保留全部三条事件；重启后的 HTTP `http-59/http-63/http-65` 均返回对应完整 `checkpoint_created`/新计数/来源定位，全部十轮 activity 查询成功。随后本地 pending submission 重传旧消息，ACK 的 `turn_results` 仍是业务交付时的 running 快照。`upsertAssistantTurnResultMessage` 按 TurnResult 整体替换消息，擦掉刚补入 `turnResult.agent_run.events`；独立 loaded map 仍为 true，故不再补水。原渲染测试只把事件 JSON 往返后直接送入组件，未覆盖实际「恢复 activity → 旧回执重放」链。

**修复前独立目标与反例**：同一持久事件只产生一个作者可见记录；HTTP/WS 任意先后、重放 TurnResult、恢复快照覆盖、同源重复送达均不能删除、重复计数或改绑已见事件；另一 run/work/session 不得混入。业务结果快照不决定当前运行状态，不承担运行事件存储。当前事件归属必须在组件调用链真实可见，禁止只加保存旧 events 的条件补丁、清 loaded 强制重拉或放宽 AX 等待。实际失败批次是实施前红证据；机制测试不能代签后续原生复验。

**七问/查重裁决（实施前）**：Contract=46 §9.9 与同一 AgentRun/author-safe event；Invariant=事件身份/范围、原文、状态单调与业务交付≠执行终态；Boundary=现有 WorkspaceChat 状态 owner、agentRunTimeline 纯事件函数、WorkSessionService 只读摘要；Consumer=真实 HTTP 补水/WS/回执重放/历史分页；Proof=原十轮失败、独立输入的同源事件与回执交错用例、重启原生复验及共同门禁；Acceptance Driver=现有 request_cost_history_drive，不改判据/输入/超时；Exploration=不新增作品工具/材料。**无新增模块/表/Schema/事件/状态系统**。已有 `agentEvents` 承载唯一运行事件视图，HTTP 与 WS 共用；退役 TurnResult 内 events/provider_runs/activity_loaded 和独立 standalone event 副本。纯事件校验/合并由现有 agentRunTimeline 接收，旧私有实现删除；实际运行状态汇入已有 agentRunStates，不改写业务 TurnResult。现有 Provider activity HTTP 仍是独立查询事实，不因客户端旧字段退役删 API。单一来源不是同文本去重：消息回执不能改变事件集合；事件 id 仍用于同一持久事实的重复传输合并。

**实现与共同门禁（本次恢复）**：上述事件归属方案已落地，无新增模块/表/状态系统；`agentRunTimeline` 组合纯函数、现有 `agentEvents`/`agentRunStates`、真实运行状态的送达确认共同承担当前消费者。`event-owner-check-01` 的两个 frontend lint 与三个 EOF 空行失败已原样保留；修正后 `reconnect-20261117/event-owner-check-02` 的前后端命令均 exit 0，源码前后 hash 不变：前端 53 文件/505 tests，后端 3,345 tests/0 failures，另 `mix check`、xref、arch、I1/I2/I3/N-NARR/I-CACHE、NEXT、module-size 与 diff 检查通过。纯函数/SSR 只证明交错输入与显示投影，不代签完整 WorkspaceChat 异步接线；原生证据仍是必要条件。修复前事件丢失的逐 run/HTTP/旧回执因果证据已写入旧失败批次 `native-10-reconnect-01/restoration-cause.json`，没有改写原失败结果或原始数据。

**修复后真实十轮复验仍 FAIL**：新目录 `native-10-reconnect-02` 使用同冻结 manifest/完整副本/模型/阈值，source-before/source-after 完全一致，runner/driver exit 1。与前次不同，恢复后的 `notice_restored` 等待已返回，但紧接着 `history-initial-page` 严格窗口截图失败；实际截图时 AX 只剩菜单、无 AXWindow/AXWebArea，独立 startup 也确认目标 PID 尚存但无窗口。原生输入记录只证明该 target 的 activate/Escape，**尚不能将窗口消失归因于产品、系统权限或外部操作，也不把瞬时 predicate 成功签成可回查的完整恢复**。没有开启整屏截图兜底、放宽超时或继续发起新模型批次。cleanup 的 remaining=[]；失败窗口和外部证据完整保留。

同时暴露独立的验收分类缺口：当前 `verifyRunCall` 已用实际 ProviderRun operation 区分 `transcript_compaction`，却把它送入必须绑定当前作者消息的 `analyzeRequestCost`，因此第6–10轮第二次维护调用全部被判 `author_provenance_unverified`。它们是应用维护请求，不能伪造当前作者消息或仅凭 operation 标签直接通过；下一步应先在现有 owner 中规定实际 pcall/prun、来源坐标与原始引用材料的独立应用来源判据，再迁移分类。该缺口**未在本轮降低规则修补**。报告 turns_completed=5 是通过成本验收的轮数，不是执行轮数；实际只读 DB 事实见 `native-10-reconnect-02/independent-runtime-status.json`：10个业务run completed、10次planner+5次other实际调用、3条canonical checkpoint、0工具调用，数据库hash不变；全批仍FAIL。

**精确恢复入口**：先读取本节、两个 native-10 失败目录及 `event-owner-check-02`；先修/证明应用维护的来源判据，并审查现有 `NativeScenarioHarness.rawLaunchApp/rawCloseAppAndRelaunch` 的启动生命周期差异（前者已有 waitLaunchSettled，后者直接激活；这只是已证代码差异，不是窗口消失的既定根因），从零Provider的原生启动/重启观测定位窗口问题，不能再用十轮模型消费替代前置检查。确认后在新目录复验原十轮，然后才进入20轮。§14.7 的私有摘要与Checkpoint提交恢复窗口、取消/交错及完整语义/页面验收仍未关闭。本轮无commit、无push；原五份WIP哈希再次一致；NEXT仍B87，R03仍doing，不推进R04。

### 14.10 流式内容保真、同源接管与 Markdown 展示（2026-11-17）

作者明确批准开工。该 checkpoint 处理作者新发现的双份输出与裸 Markdown；不替代 R03 其它恢复、10/20 轮和实模语义验收。工作区基线为 `artifacts/model-contracts/b87-r03/20261117/markdown-output-01/before.json`，HEAD f7f8e461，233项既有改动及原五份 WIP 保留。

**独立目标/反例**：连续原始 chunk 拼接必须逐字等于收到的公开输出（纯空格/换行/缩进不丢）；同一调用的临时与最终内容只显示一份，维护仍 running 时也完成接管；其它来源同文不误删；取消没有最终交付时保留已收内容。中文强调/标题/列表/引用/表格/围栏正确渲染；恶意 HTML/URL/图片不得执行/请求；保存原文、作者输入及小说正文不改变。

**根因证据**：native-3-reconnect-01 同 prun 的 Provider chunks 为831/1146/816，纯空白15/19/23；WS恰少相应数量，换行24/36/25全部丢失。完整Provider增量等于最终回复、只删纯空白后等于WS。ProviderActivityProjector把delta兼作summary，AgentRunServer trim空summary后忽略整个事件。读取数据库前后SHA一致；删除空白的比较仅用于诊断，不作为产品去重。

**七问/新增审查（编码前）**：Contract=愿景、46 §9.5、ADR-0036、现有reply_record/事件与TurnResult；Invariant=原字节/来源/独立过程/作者安全；Boundary=application事件投影→前端投影/渲染，不动DB/Provider/采纳；Consumer=真实WorkspaceChat讨论和过程；Proof=先独立反例，再同源交付/跨run/安全/取消测试及门禁；Acceptance Driver=复用现役原生harness与工作台入口，先零Provider启动观测，再小批次真实输入，不加产品hook；Exploration=不涉及新要素物化。已查全仓无Markdown owner，批准唯一薄MarkdownText及其样式/测试；来源与显示归并复用agentRunTimeline、trace_summary.reply_record.provider_call_ref与agent_run身份，不新建消息ID、状态表或订阅。

**顺序**：先修责任层设计（ADR-0036/46/tech-stack），再空白红例与修复、来源接管红例与修复、共享渲染/安全反例、真实页面及全量门禁。Pencil ZOwOi/DM8gx 已只读核对；本次沿用文档流布局，不编辑 .pen。包版本已实际核对 streamdown 2.7.1 / @streamdown/cjk 1.0.4。状态以本节末尾实际验证记录为准；功能证据不代签 R03 完整闭环。

**外部观察责任修订（实施前）**：46 §9.5 的普通已交付回复不保留重复过程段，现役 shouldShowAgentRunDialogueStatus 原本也隐藏普通完成态，因此外部 axTurnOutcome 不能再依赖每条回复必有过程组。复用 authoring_g2_evidence 的作者边界/Why/路径辅助；只在当前最后一条作者边界内有真实助手回复及 Why、顶栏同容器的“无任务”、无任务控制/待答区时接受可见交付空闲。无窗口、无正文、旧轮Why、后轮完成、仍在维护或只有模型自称完成均拒绝；真实同run终态仍由原 wireTerminal 与DB双证另验。不改产品补状态钩子，不放宽等待或降低语义门禁；独立外部反例先红后绿。

**同调用不同通道的反例补审**：JudgmentProtocol 已明确 reply_record.response_kind=plain_text/structured_tool，AgentNarrativeSource 已区分 provider_output 与 provider_output_tool_narrative。接管仅适用于明确 plain_text 的已交付回复与该调用公开文字流；工具字段叙事与过程记录不能因 pcall 相同被整组删除，来源未知也不猜测。复用这些现役字段，不新增身份；独立反例覆盖同调用两个通道和缺来源种类。流式块位置锚定首个chunk，不随token到达漂移。HTML源码可安全转义显示；安全断言针对真实元素/属性/资源加载，不把字符串包含src=误判为执行。

**实现与局部验证**：已实施结构摘要/原始增量分责、plain_text 同源交付接管、退役文本比较/相邻同文折叠、独立过程与私有内容边界，以及共用 MarkdownText。现役 reply_record/AgentRun/agentEvents 复用，不新增消息身份或存储。`frontend-check-03` 的 typecheck/lint、54 文件 511 tests、Vite build 全通过；`backend-full-02` 的 mix check（3,346 tests/0 failures）、Credo strict、compile/xref/arch/ADR、I1/I2/I3/N-NARR/I-CACHE 全通过；外部观察器关联用例 267/0。red-backend/red-frontend/source-channel-red/native-observer-red/native-multiblock-red 与环境 PATH/夹具类型失败均保留；失败并未改记成通过。

**真实页面与字节证据**：首次 `native-3` 已真实交付首轮且页面正确渲染，但外部观察器错误假设回复为单个 AXGroup；实际 Markdown 标题/段落/列表是多个平级节点，故等待超时，原批 FAIL 保留。独立多块反例先红后绿，改为按当前助手显示名、作者边界、Why 与真实空闲共同观察，不增产品钩子、不改原输入/阈值/模型。新批 `native-3-02` 实际三轮/三次调用、32/32 检查、0 工具/0 业务写入、真实终态 PASS，源码前后哈希一致、cleanup remaining=[]。独立只读 DB/WS/交付对账 `independent-markdown-source-review.json`：三轮 Provider 与 wire chunk 数分别1277/1413/1015，含32/33/43个纯空白chunk，顺序与字节全等；换行43/44/38原样保留；全部源标题对应页面唯一一份，重复过程组0。turn-3.jpg 及首轮诊断截图已直接视觉复核，正常标题/加粗/列表/段距可见，无裸 Markdown 与双份回复。该报告不签全部 R03 语义；表格/代码块/危险URL/取消中间态在组件与机制层验证，未声称全部经过原生场景。原始 SSE 未采集。

**构建与完整扫描**：`final-gates-01` 的 `pnpm tauri build` exit0，生成当前 macOS arm64 release app/DMG（本地临时签名，未公证），源码前后不变。`bash scripts/ai_static_scan.sh --top 10` 仍19pass/2fail/0skip：task_done旧manifest/UI闭环pending；六条既有gitleaks中五条false_positive（Pencil元数据、确认fixture、示例nonce、B63历史标识、E2E标识），ProjectGod历史配置一条accepted_risk，非误报。未改扫描规则/历史/长期处置台账，不能声明全仓全绿。前端主包由之前约742KB增长到1296KB（gzip约386KB），构建保留原500KB告警，未实测性能收益或将警告抹去。

**提交与恢复入口**：仅独立且开工前无WIP的后端空白修复/测试已按正常Git hooks提交 `d7485088bd9892c058c2d9b59e9d6a977bd18deb`（2文件，fix: 保留作者可见流式输出的空白增量）；全局hook实际执行但提示仓库没有lefthook配置，未禁用hooks。前端展示与前轮R03事件owner/历史导航未提交改动交叠，当前未整包提交，避免夹带未验收的R03部分；未push。证据基目录均为 `artifacts/model-contracts/b87-r03/20261117/markdown-output-01/`。本checkpoint功能已落地并有真实三轮证据，完整任务仍doing：最终completion gate、全量R03取消/交错/恢复/10与20轮、前端分组提交仍待收口；不得以本次页面修复关闭原§14.7/§14.9缺口或推进R04。

**独立提交边界复核（2026-11-17 续行）**：已从 `d7485088` 构造只包含 Markdown/公开文字流同源接管的候选树，保留实际工作区原样，不把 R03 事件归属、历史导航、运行状态或 Schema 的未提交修改带入。既有 `reply_record.response_kind/provider_call_ref` 在提交基线中已存在；候选沿真实 WorkspaceChat 入口消费，不是孤立组件。隔离快照实际运行 typecheck、lint、54 文件497 tests及Vite build均通过（`closeout-continuation-01/markdown-isolated-check-01.*`）；497是独立提交快照的测试数，不把工作区511当作该快照结果。原生三轮证据仍严格属于上一段记录的集成工作区，不改写为本次候选树的独立原生验证。候选patch/树和隔离日志均在 `artifacts/model-contracts/b87-r03/20261117/closeout-continuation-01/`；本组不关闭R03，也不以提交代签恢复场景。

独立提交已完成：`cd6add561d5beee700638fcba107b3631f1058b6` 包含Markdown与接管的17个明确路径/选定hunk；`24e70a867b44219c605e86674ab68ab862865dcb` 只提交外部多段落观察器与反例，两文件候选快照110 tests通过。两次实际commit树均等于被核对的候选树，正常hooks未禁用、无push、正式index最终为空；隔离切分的首次失败日志保留，未污染真实工作区。

### 14.11 维护请求来源判据收口（2026-11-17，实施前）

责任设计先见现役验收矩阵§5.6。Contract=VS-00L独立文本操作、现役讨论source keys与canonical坐标；Invariant=来源/原字节/作者身份与成本守恒；Boundary=既有外部只读证据模块，不改产品/DB/模型输入；Consumer=verifyRunCall与已有Checkpoint请求审计；Proof=独立来源反例先红、既有成本回归、旧十轮五次维护逐调用只读复算；Acceptance Driver=复用旧批次采集事实，不声称新原生验收；Exploration=不适用。查重已发现authoring_checkpoint_coverage拥有原始讨论材料比对，继续该owner并抽共享纯职责；不新建checker/reader/表/消息或成本框架。新增的应用绑定只承载校验输出供既有成本函数消费，不伪装authorBinding。缺Checkpoint仍计真实调用；来源通过不代签摘要提交或语义完整。

**2026-11-17 实际提交与独立验证**：已核对独立仓库根目录、HEAD 和空暂存区；先前 `cd6add56`（Markdown 与同源接管）、`24e70a86`（外部多段落判据）已真实存在，不重复创建。本轮经选定路径/必要 hunk 构造候选树 `92a780e7105aa46eca4ccb4ca3faa1b242463600`，未带入产品、原生窗口、完整 R03 状态接线及预注册长会话的其它 WIP。候选快照的 8 个相关测试文件实际 220 tests / 0 failures；以该候选源码独立复算旧十轮的 5 次维护，5/5 来源/原文/调用归属/成本通过，当前作者数与作者字节均为零。原批次所有文件 SHA 前后相同，模型调用新增 0，旧 FAIL 不改签。

已通过正常 `git apply --cached`、`git commit` 提交 **`0e0dcfe2803b27e7356006c0a00295b987072f45`**（13 文件，`test: 独立核验讨论维护来源并计入请求成本`）；实际 commit tree 与已验候选一致，正常 hooks 未禁用、未 push、正式 index 为空。证据目录为 `artifacts/model-contracts/b87-r03/20261117/commit-resume-02/`：`isolated-tests-02.log`、`candidate-five-source-review.json`、`maintenance-commit.log`；首次 staging 候选错误与修正前失败保留，不冒充实际工作区回归。

提交后工作区回归 `current-gates-01` 的 55 个外部测试文件 **1,108/0**，源码前后 SHA 不变。完整扫描仍 19 pass / 2 fail；另新增 Semgrep 对负例中单次 replace 的不完整清洗命中。该调用实际是在构造非规范身份，不是清洗入口；本轮改为独立字面无效坐标，保持拒绝判据，不抑制规则、不修改受保护处置台账，复验结果追加在本节末尾。

**恢复缺口不缩小**：此前零 Provider 原生观测有冷启动及两次重启、各 12 个样本，窗口均存在，但未启动后端或恢复真实历史，不能解释原十轮窗口消失。验收矩阵已明确：只证明失败来源不重发、新来源成功，不等于已收到摘要能恢复提交；§14.7 的私有摘要→Checkpoint 故障窗口仍待实现与取证。完整 R03 保持 doing，不进入 R04。

**最终复验与提交**：负例字面化后相关 43 tests / 0 failures，随后 `current-gates-02` 的同一 55 文件回归再次 **1,108/0**，源码前后 SHA 无变化。完整 `bash scripts/ai_static_scan.sh --top 10` 为 **19 pass / 2 fail / 0 skip，7 条发现**；新增 Semgrep 已清，未关闭项为 task_done 旧清单/UI 完整验收 pending，以及六项历史 gitleaks（Pencil、确认 fixture、RFC 示例 nonce、B63 历史标识、E2E 标识五项既有 false_positive；ProjectGod 历史配置一项 accepted_risk，非误报）。不改规则、历史或原保护处置台账。负例修正独立提交 **`654f6497c4dd66a338c9eec25ab1d022ff433227`**（1 文件），正常 hooks 未禁用，无 push。

**下一恢复入口**：页面 Markdown/同源交付、外部多段落观察和维护来源核验已经分别落入上述真实提交，不再作为“交叠所以不能提交”的遗留项。仍需完成原生历史恢复窗口原因定位、已收到摘要到 Checkpoint 的持久原文恢复、取消/交错及原十轮后二十轮全矩阵；达到完整目标后由现役 task_done 入口生成对应真实完成证据，不用本次只读核验或三轮控制替代。其余产品/外部脚本 WIP 继续按依赖与独立快照验证分组，不全量 git add，不重写历史。

### 14.12 未提交积压审计与独立交付（2026-11-17）

作者要求核清大量未提交文件并继续执行。现场 `3d172743`、空暂存区，202 个 tracked 修改及 24 个 untracked 文件，共 226 路径；不是 Markdown 提交丢失，而是之前 R03 跨层实现、测试迁移和外部验收变更长期没有及时形成提交边界。仅按目录的事实分布：apps 116、scripts 78、frontend 16、docs 10、AGENTS/reports/tasks 6；五份原保护 WIP 保持不动。基线与逐文件 SHA 位于 `artifacts/model-contracts/b87-r03/20261117/backlog-closeout-01/before.json`，不以路径计数代替依赖审查。

本轮先收口既有日志证据链，不扩展 R03 范围。Contract=愿景可审计性、ADR-0034 请求证据与通用日志分责；Invariant=每次真实请求引用准确、未知与空值不同、跨调用/进程不串资料、HTTP body 和业务行为不改变；Boundary=Gateway → LogContext → LLMLog，不带执行准入/压缩/数据库/UI 的其它未提交修改；Consumer=真实 adapter 同步日志；Proof=独立提交快照的编译/测试、真实 Gateway→adapter→JSONL 逐调用对账、普通 metadata/snapshot 无资料及嵌套/异常/并行边界；Acceptance Driver=仅日志合同 checkpoint，不以局部测试签 R03 或新原生页面；Exploration=不物化作品要素、不增加模型调用。查重裁决为复用现有 LogContext/LLMLog/Gateway，无新实体；Gateway 只选择传入 ir.refs 的必要 hunk，旧三参接口全部现役消费者同批迁移。

提交前反方审查发现嵌套调用中的 turn 切换/显式 restore 会被旧 finally 恢复为父级资料，违反已有清空与隔离目标。已先修 ADR-0034 的嵌套失效规则，再用两个公开 API 反例复现（26 tests / 2 failures）；沿既有 binding 所有权修复，不新增标记/状态，相关 LogContext/LLMLog/Gateway 37 tests / 0 failures。第一次候选全量通过只证明旧快照，不能替代修正后候选复验。

第二独立交付消费同一 ADR 的真实 request.refs：既有 authoring_request_facts 只读取当前记录明确登记的引用，liveRefsCheck 继续按 pcall/prun、Scope 与实际 Observation 审核；缺失/坏形状返回未知，不用其它请求、Scope 标签、body.refs 或累计段头 refs 补证。无新实体/reader，4 个现有文件的真实消费者与独立正反例闭环；本组不带后续 checkpoint 选择解析与长会话脚本，不以引用元数据代签模型实际使用或 R03 语义。验收为候选快照 Node 套件和已有真实调用只读对账，不调用模型、不改原 FAIL。

提交纪律：候选树先独立验证，正常 git add/apply --cached/commit，提交树须等于验证快照，保留所有其它工作区字节及五份保护 WIP；不 push、不 reset、不为清空状态降低 R03 验收标准。仍缺原生恢复/摘要持久恢复/取消交错的主链继续明确标为未闭环。

**实际交付**：`05faaf3de397994480bc33f4714ffe63c7f32699`（8 路径，日志证据及嵌套失效修复）对应独立候选树 `30bcaedc4711d0e85faec1051a94391f33513f90`，该快照 mix check 3,248 tests / 0 failures，另 Credo strict、I1/I2/I3/N-NARR/I-CACHE 通过。`2c6a86b633ca444037baffad7b7110fd9aada7e8`（4 路径，外部材料引用核验）对应候选树 `990c84dd4750665a5fd81f6bbf09d53bff39ddd1`，9 个相关 Node 文件 273 tests / 0 failures。实际 commit tree 均与已验快照一致；正常 hooks 未禁用（全局 hook 报仓库缺 lefthook 配置），无 push。12 个路径中 Gateway 和 request facts 只提交目标 hunk，其它 R03 hunk 保留，因此净清出 10 个未提交路径，而不是 12。

**整合证据与边界**：`final-gates-01` 当前工作区 mix check **3,348/0**、外部 55 文件 **1,108/0**；完整 `bash scripts/ai_static_scan.sh --top 10` **19 pass / 2 fail / 7 findings**，源码前后哈希不变。未关闭项仍为 task_done 旧清单/UI 完整验收 pending、五项既有 gitleaks false_positive（Pencil、确认 fixture、RFC 示例 nonce、B63 历史标识、E2E 标识）及 ProjectGod 历史配置 accepted_risk；未改规则/台账，无新增扫描发现。`existing-call-ref-review.json` 以候选代码只读复核已有 native-3-02 的三条调用，request.refs 与原记录相同、删除元数据后仍为 unknown、HTTP body/原批次全部文件不变；只证明已有日志读取，不代表新原生运行或材料语义完整，新增模型调用为 0。

**剩余积压及恢复入口**：本节提交后剩余 216 路径（192 tracked 修改、24 untracked）：后端实现/测试 110、外部脚本 75、前端 16、设计/原 R03 任务 10、原保护 WIP 5。逐文件事实清单见本证据目录 backlog-inventory/final-state；上述分类不声称剩余每个文件已经独立审查，也不把它们一概认定不可提交。WorkspaceChat 的 Markdown hunk 已在历史提交，当前 M 是事件归属/历史恢复的其它 hunk，不是提交丢失。主线仍需闭合私有摘要到 Checkpoint 的故障恢复、原生历史重启、取消交错和原十轮后二十轮；可独立交付部分继续按依赖拆出验证，不再把完整 R03 未完成作为所有代码不提交的理由。

### 14.13 已接收摘要到 Checkpoint 的持久恢复（2026-11-17，实施前）

现场起点 `47a12bc1`、216 路径 WIP、暂存区为空；基线/哈希在 `artifacts/model-contracts/b87-r03/20261117/summary-recovery-01/before.json`，编译基线通过。目标是故障后仍以同一份已持久接收的摘要完成合法提交，不重新请求模型、不丢原文、不把取消或旧方向重新激活。只证明来源不重发、新来源能继续，不满足此目标。

七问：Contract=VS-00L §16.2.1 已接收摘要恢复修订；Invariant=来源唯一执行、冻结计划/响应原字节、原文与当前保护集、提交/事件/恢复载荷同事务；Boundary=Summary/AgentRunMaintenance → ProviderRunLog 与 AgentRunLog 原事务；Consumer=现役显式/自动维护安全点；Proof=先写持久原文缺失与失败后零调用恢复反例，再覆盖重复/篡改/取消/目标变更/外 run/事务回滚；Acceptance Driver=既有真实工作台与取消/重启驱动，不增加产品测试钩子，机制证据不代签原生；Exploration=不产生作品事实，既有原文读口不变。

存在性审查：ProviderRun 是已有唯一执行所有者，复用并补一列私有 operation_checkpoint；ProviderOutput 的安全摘要不能承载可恢复正文；LongRunTask 仅 durable、不能借给 bounded；canonical 历史只存已提交事实，不能塞入未生效计划；LLMLog 不具事务恢复保证。拒绝新表、新任务状态机、日志回读和全局重试。私有列、增量迁移及专属恢复测试文件为当前真实消费者所需新增，索引同批维护；纯恢复规则归既有 Summary/ProviderFactMerge，存储与消费归原事务。无来源内容副本，提交时把暂存原文转交 canonical 并原子清除；不覆盖作者数据库或五份保护 WIP。

**续行候选依赖与职责审查**：独立候选原先漏带 13 个 Finalizer 真实调用方与已退役摘要 helper 的移除；补齐后，40 个回归失败均定位到真实 AgentRun 夹具、交付时运行事实或 canonical 身份/历史覆盖夹具未同批迁移。选取必要 hunk，不带人物探索/最小供给的其它修改，9 处现有测试迁移后候选全量断言通过。规模门禁随后暴露 AgentRunLog 571 行超过 563 上限；先在 ADR-0035 明确纯 checkpoint header 规则归既有 AuthoringSessionIntegrity，事务/回滚仍归 AgentRunLog，保留原错误与判定顺序，不新增实体、不提高基线、不机械压行。证据保留在 `artifacts/model-contracts/b87-r03/20261117/summary-recovery-resume-02/`；候选通过不代签 R03 原生恢复。

**接收方的独立反例与修复**：提交前进一步发现旧接收快照能覆盖已经持久取消/暂停或改变目标的接收 run。先在 VS-00L 明确双运行持久事实边界，再以公开 CompactionRecord 提交反例实证失败；既有 ProviderRunLog 在写锁内、upsert 前读取接收行，ProviderFactMerge 分别校验原计划/原响应字节与双运行资格，不新增锁、状态或重试器。缺行、身份/目标版本不符、持久取消/暂停均拒绝；失败保留响应且不产生 checkpoint/作者事件。相关 37 项回归通过，原 durable header/事务边界 42 项回归通过，严格 Credo 与规模门禁通过。

**独立代码提交**：`e33bb71669916660bffb99ea98aa4c9c7e1f5b84`（82 个必要路径）提交 canonical 覆盖、来源执行权、私有响应恢复、运行事实消费者及配套测试/契约；不夹带人物探索、最小供给、客户端事件归属和其它未验收原生驱动。`b8917b6f199fd7b4826879e9ea6a3cd14359ba05`（2 文件）单独迁移外部恢复 oracle：提交 run 可不同，原 Provider 执行身份不可改绑。两组均正常 hooks、暂存密钥检查通过，不 push、不改历史。原五份保护 WIP 哈希全部保持。核心提交树 `efbbf255968a8338c2dff976b6de10178619c4f3` 相对完整验证树 `4905482fd4cc6f7962067336557612f91d86dcf8` 仅补 common README 测试索引，运行代码字节一致；外部提交树与独立验证快照完全一致。

**验证与范围**：核心候选全量后端 **3,331/0**，前端 **54 文件 497/0**、typecheck/lint/build，以及 compile、架构、xref、ADR、Credo、规模、I1/I2/I3/N-NARR/I-CACHE 均通过；外部候选相关 **222/0**。随后整合工作区后端 **3,360/0**、55 个外部测试文件 **1,109/0**，源码前后 SHA 无变化。`integrated-final-01` 完整扫描为 **19 pass / 2 fail，7 条发现**：旧 task_done/UI 全验收 pending，六项历史 gitleaks（五误报、一 ProjectGod 历史配置 accepted_risk），没有新发现。两个暂存补丁另经 gitleaks protect --staged，无泄漏。构建的已有大 chunk 告警保留。原失败/编译/夹具/规模反例日志均保留，不改签。

**下一恢复入口**：后端恢复机制已有真实事务及运行时集成证据，本轮新增真实模型调用为 0、未执行新原生页面批次，R03 仍 doing。现役验收矩阵 §5.2/§5.3 已把 C8 的“新来源继续”纠正为原 D 响应跨进程恢复；原生驱动/完整 oracle 必须按此补证，不能因原脚本测试绿灯继续沿用旧目标。先用零 Provider 的真实历史重启实验定位窗口消失，再迁移故障阶段取证，复验原十轮、二十轮及取消/交错，最终由真实 task_done 入口闭环。两组代码提交后剩余 145 路径 WIP（131 tracked、14 untracked）；最终状态与保护哈希见本目录 final-state.json，不把其它 WIP 全部判为可提交或不可提交。

### 14.14 原生历史恢复与外部输入副作用审查（2026-11-18）

起点 `a5ee68fc`、144 路径 WIP；本轮基线在 `artifacts/model-contracts/b87-r03/20261118/native-recovery-01/before.json`。旧十轮失败记录证明历史 resume 已返回、同一窗口消失前外部 `pollAx` 经 `recoverInteractionSurface` 自动发出 Escape；这是待证因果，不直接归为产品或权限问题。先用原失败批次的只读数据库副本与同一原生二进制，复用现役测试服务器、NativeScenarioHarness、精确应用路径与清理 owner，诊断冷启动/真实历史恢复/客户端重启和显式 Escape 的差异。原库、原报告与作者数据不得改写；不发送作者创作输入，不调用模型，不以诊断冒充全十轮或 R03 PASS。

Contract=VS-00L 恢复事实与外部原生验收边界；Invariant=读取/等待不改变作者窗口或历史、原始事实完整、同源应用身份、零新增 Provider 调用；Boundary=现役外部驱动与测试启动，不预设需改产品；Consumer=十轮/二十轮历史回查驱动；Proof=旧时序、预先定义的有输入/无输入原生对照、独立脚本反例、数据库/调用计数与源文件哈希；Acceptance Driver=现有 NativeScenarioHarness/真实 Tauri 窗口与隔离后端，诊断仅指定恢复环节，不增加第二套框架；Exploration=不物化要素、不供应模型材料。复用审查聚焦 scenario_driver 的观察/交互分责，不通过重试、扩大超时或整屏截图掩盖窗口消失。

**实际诊断结果**：`history-causal-01` 使用旧十轮数据库副本、原失败二进制和现役隔离后端，稳定历史窗口的 12 次观察、显式 Escape 后 12 次观察、被动重启后 18 次观察均有窗口/网页；`history-causal-02` 预先固定三次原驱动重启均成功，未命中旧缺窗口分支。两个实验均未复现原窗口消失，故因果仍未建立，不能宣称 Escape 就是根因或产品已经修复。原数据库/失败记录未改写，所有 owned 应用与后端/代理已按精确归属清理。

**独立已证缺陷与提交**：正常 `pollAx`/`tryPollAx` 在 AX 暂缺时调用通用恢复方法，实际发送 activate/Escape，且嵌套 12 次重试改变观察现场。先修 `docs/engineering/scenario-acceptance.md` §5.1 的观察/动作职责，再以四个公开观察反例得到 4/4 失败，随后移除 `recoverInteractionSurface` 与 `dumpNodesForInteraction`，所有现役读消费者使用既有 `dumpNodes`；真实作答动作需要前台时只显式激活，不猜测关闭窗口/对话框。无新模块/状态/重试，原等待预算不放宽；相关 25/25 通过。七文件独立候选树 `aa962ea9761b774515c4497f04f6b7e83f4241c4` 的外部套件 1,035/0，实际提交 **`8c9a0ab8e59393a741cc4e7bef1ad5ffad0c8dd6`** 与该树完全一致。自动维护 driver 与 README 只提交本组必要消费者迁移，未夹带其既有大范围 WIP。首次隔离验证两个 Git 指纹测试失败来自归档快照未具备自身 Git 索引，补齐该快照的真实基线/索引后原测试不改且全过；失败日志保留。

**原生回查与视觉边界**：修复后 `history-readback-03` 调用现役 `runCompactionHistorySequence`，展开计数、原文逐字定位、返回当前会话、再次重启、原事件集和原文不变六项机械检查通过。前后三次诊断的 ProviderRun/Output/Event 为 619/610/150420，AgentRun/消息/Interaction 为 134/57/318，均未增减，新增模型调用与作者创作输入均为 0。直接查看截图确认原文和高亮在视口内，但 `history-restored-expanded.jpg` 没有完整呈现整理面板；因此报告仍是机械通过/视觉未闭环，不签完整 UI。为控制变量，三个诊断用的是旧失败二进制，截图中未渲染 Markdown 不是本轮当前代码回退，也不充当当前产品构建证据。

**整合验证与未关闭项**：`integrated-gates-01` 55 文件 1,111/0，验证前后源码 SHA 不变；完整 `bash scripts/ai_static_scan.sh --top 10` 仍 19 pass / 2 fail / 7 findings。剩余为完成清单/UI 证据 pending，及五项既有 gitleaks 误报（Pencil、确认 fixture、RFC nonce、B63、E2E）与一项 ProjectGod 历史配置 accepted_risk；未改规则或受保护台账。候选/原生对照/截图评审与扫描见本节目录 `observation-review.json`、各 diagnostic-result、`observation-isolated-02.log`、`integrated-gates-01/`。原五份保护 WIP 哈希全部未变，未 push。

**下一执行入口**：原窗口消失尚无因果结论；原生回查还需在当前产品构建中验证整理面板真实可见，不能只用 AX 存在代替截图。C8 的外部故障驱动/完整 oracle 仍需按 §14.13 原 D 响应跨 BEAM 恢复迁移，不得用新来源 E 成功代签；本轮未启动新的十轮/二十轮模型执行，也未进行后端进程摘要恢复验收。完整 R03 保持 doing，不进入 R04。

### 14.15 原响应恢复证据与当前构建可见性（2026-11-18，实施与实际验收边界）

起点 `111e3af8`、144 路径 WIP、空暂存；基线和逐文件 SHA 在 `artifacts/model-contracts/b87-r03/20261118/recovery-closeout-02/before.json`。本步消费 VS-00L §16.2.1 和验收矩阵 §5.2/§5.3，目标是外部 C8 必须证明原 D 摘要持久保留、跨进程保留及同字节转交，不接受新 E 成功；历史整理面板必须实际位于视口且截图可见，不以 AX 存在代签。

Contract=上述现役契约；Invariant=原响应/冻结计划/身份/作者原文完整、恢复零额外 D 调用、只读等待不改现场；Boundary=既有外部 evidence/driver/fixture 与当前产品构建，产品无验收钩子；Consumer=现役自动维护和历史回查验收；Proof=独立原始事实正反例、隔离提交快照、真实窗口/HTTP/数据库证据分别核验；Acceptance Driver=既有 NativeScenarioHarness、历史序列及原 owned runner，不新造框架；Exploration=不物化作品要素，不更改冻结作者输入或模型预算。复用审查：恢复 oracle、快照 reader、重启 receipt、覆盖校验及滚动输入边界已有当前消费者，只修其职责内缺口。原五保护文件及其它 WIP 保持；未执行的长会话/跨 BEAM 原生场景继续列为未闭环，不以脚本单测代签。

**中断后的现场对账**：上一轮虽无正常最终回复，仓库已存在 `45a296e7fa847670d691f911fc6581b9d3c45860`（17 文件：统一整理事件视图、按历史 DOM 提交定位原文）及 `e244ea12e02239dc1d583283a14944e87e69e023`（34 文件：原 D 摘要的 C8 证据/驱动与必要消费者）。接续现场为 e244ea12、101 路径 WIP，不重复创建上述提交。UI 独立候选 54 文件 511/0，C8 独立候选 1,157/0；这些是已有日志与候选树核验，不等于新跑跨 BEAM 原生恢复。C8 已拒绝丢失原载荷后用新 E 成功代签，必须按原 pcall/prun、冻结计划/响应和事务转交取证。

**当前构建的历史可见性实证**：重新构建当前 Tauri debug app，`continue-closeout-03/current-native-02` 在原失败十轮数据库的隔离副本上运行现役历史回查序列，6 项机械检查通过。直接复核 `history-restored-expanded.jpg`：完整整理面板、真实类别计数、原文保留文案和链接进入视口；`history-original-located.jpg`：原作者消息与模型回复定位高亮，标题/强调已渲染。两次客户端重启后事件集与原文不变。新增作者创作输入/模型调用均为 0；逐表核对源列 ProviderRun/Output/Event 619/610/150420、AgentRun/消息/Interaction 134/57/318，完全一致，原库 SHA 未变。此批只证明客户端历史恢复，不是 BEAM 摘要故障恢复或跨分页验收。

**取证错误保留**：该诊断 wrapper 在原生成功后的 SQLite 只读后验阶段失败；没有改写原退出记录或重跑 UI 凑成功。确认所有 owned 进程结束且无非空 WAL 后，以 immutable 只读重新核原库/副本的完整原列与哈希，独立结论落 `current-native-02/independent-review.json`。首次前置副本读取失败发生在 UI/服务启动前，保留为准备错误，不冒充产品失败。外部候选并行测试曾因原生端口仍占用而使 D8 清场断言失败；清场后原断言不改，1,210/0/skip0。全部原日志保留。

**历史证据链提交**：`0d5ba3d1033d0a597f852055b451215274bc465a`（20 文件）提交历史回查、真实 HTTP/页面证据和必要索引/fixture；提交树 `e2d63790853e998933b66a9f78f6c35f177126cb` 与独立 1,210 项验证树一致。它不夹带 README、G2 材料/候选边界及其它未审 WIP。三组既有/新增提交均未 push，正常 hooks 与暂存密钥扫描，无历史重写。

**首批十轮的真实失败与源头修复**：按原 manifest、原十条输入、原窗口预算和零 harness retry 执行 `native-10-current-01`，第六轮等待超时。实际 6 个业务 run completed、6 次判断及 1 次摘要 completed、1 条 checkpoint。页面原始 AX 已有本轮正文/Why/顶栏无任务，但仅含整理细条的“本轮创作过程”组让 `axTurnOutcome` 跳过普通交付判定。先在验收矩阵 §5.4 固化记录/运行态分责，再独立正反例先红后绿；沿既有 AX owner 分类已知记录容器，不放宽缺正文/Why/空闲/窗口、活动控制坞、未知组及跨作者边界。`a447f03aa539b8b60760c9dee3404c150f9f8f24`（3 文件，tree `4157668251cb63dc5b040ddb994f0e60e36e6dc7`）与独立 1,211/0 快照一致，相关 111/0；保存的真实 AX 修后判 completed，移除 idle 仍 unknown。原批次 FAIL 不改签，不补发第七条，不把离线重算称十轮通过。该组只改外部观察，不给产品加状态或验收钩子。

**第二批十轮与更精确的窗口事实**：修复后另起 `native-10-current-02`，仍用相同 manifest/snapshot/输入/预算，第三轮再次超时；实际 3 个业务 run 和 3 次判断均 completed，尚无整理调用。只读取证记录 `live-readonly-window.json` 与 `native-window-os-facts.json`：原 app PID 仍在、非 hidden、AX 读取成功但窗口数为 0；WindowServer 的全部窗口集合仍登记该 PID 的 1280×801 窗口，但屏幕可见集合中没有目标窗口，目标截图不可得，前台是另一个应用。本轮未盲发 Escape/激活/重启改变故障现场；不能据此推断窗口已被销毁，也未确定桌面切换、最小化、窗口排序或其它因素的因果。旧“Escape 导致消失”仍不是已证根因。原等待上限未延长，未启动第三次实模重跑；两批都保持 FAIL，不能以后台 completed 替代真实页面。

**验证和下一断点**：`continue-closeout-03/full-scan-01` 与 `terminal-scan` 均实际执行完整 `bash scripts/ai_static_scan.sh --top 10`：19 pass/2 fail/7 findings，源码前后 SHA 不变。剩余为旧完成清单/UI 全验收 pending，以及五项历史 gitleaks 误报（Pencil、确认 fixture、RFC nonce、B63、E2E）和一项 ProjectGod 历史配置 accepted_risk；规则与处置台账未变。本轮证据总目录 `artifacts/model-contracts/b87-r03/20261118/continue-closeout-03/`，两次实模共实际发生 9 次判断、1 次摘要，不是十轮验收通过。先取得原生窗口从可见到不可见的生命周期/桌面归属证据，禁止靠读操作抢前台或增加模型重试；之后仍需原十轮、二十轮、取消/交错及 C8 真正跨 BEAM 恢复，风险表第十轮履行的语义尚未到达。R03 保持 doing，R04 未开始。最终 Git 清单、五保护文件哈希及提交后扫描见本目录 final-state 与 post-commit-scan；本节提交前剩余 83 路径，未把其它 WIP 全部判为可提交或不可提交。

### 14.16 全屏桌面转换的因果证据与可见性中断（2026-11-18，实施与断电后恢复核验）

起点 `ed79b228`、82 路径 WIP、空暂存；基线在 `artifacts/model-contracts/b87-r03/20261118/window-lifecycle-04/before.json`。第二批真实失败的系统日志已将原 PID 46443 / 窗口 12747 与桌面转换关联：本机 UTC+8 02:47:25.271 另一应用进入全屏 Space，25.786 该 Space 成为当前桌面，同一目标窗口在 25.684/25.810 从 visible→occluded→hidden。最后一次驱动输入是 02:47:04.578；此前未证实的产品销毁窗口或 Escape 根因不成立为该批解释。原批次继续 FAIL，不推定是谁发起全屏操作，不用这条身份链给另一旧批次代签。

七问：Contract=既有场景验收 §5.1 的观察/输入分责及目标身份；Invariant=真实页面不可得不冒充模型超时、未知不当 false、零隐式输入、保留原始失败；Boundary=已有 Swift startup 只读 producer→NativeScenarioHarness 两个 AX 等待入口，不修改产品/Provider/数据库；Consumer=既有十轮/历史/交错原生驱动；Proof=系统日志原链、Swift producer 与公开等待入口独立正反例、零模型原生可见性实验和正常场景回归；Acceptance Driver=现役 NativeScenarioHarness 与精确路径 owned cleanup，不另建 runner；Exploration=不物化要素，不供应模型知识。存在性审查：startup、窗口读取、当前 target、等待与错误证据 owner 均已存在，只在原职责内补充 WindowServer 白名单事实和本代是否实际见窗的观测记录；不增加产品状态、永久监控、自动激活或第二恢复机制。首次启动/换代/AX失败及可选字段缺失保留未知；仅同代已见窗且事实充分时提前停止。通过后按可审查边界提交，保护既有 WIP。

**已提交实现**：`14c1f12ac764b0ef8ac27cbd3bc395e0e227b0a2`（6 文件，163 行新增/16 行删除）已将既有 Swift startup 的 AX 错误与目标 WindowServer 白名单事实接入既有等待 owner；已见过的同代工作台窗口明确不在屏幕上时，报 `owned_native_surface_not_onscreen`，不自动激活、切桌面、Escape 或重发模型。完整窗口集合与屏幕窗口集合按目标 PID/窗口编号对账；首次启动、代次变化、读取失败或事实不全不冒充已确认不可见。提交树 `08ff946f9f59702bcea1fc003e7f98ba03e3d637` 与 `window-lifecycle-04/surface-candidate.json` 一致；独立候选原始日志为 1,214 项通过、0 失败/跳过，这是断连前已有验证，不是恢复后重新执行该全量套件。

**原生反例与证明范围**：`window-lifecycle-04/native-surface-03` 从隔离 Tauri 副本的真实最小化按钮进入不可见状态，既有等待入口报告上述明确原因；该次观察耗时 61ms，后续隐式恢复输入为零。实验确认最小化后 AX 树仍可读，不能以 AX 存在代替屏幕可见。该实验未启动后端、未调用模型；它验证外部观察职责，不代签十轮/二十轮、模型语义或 C8 后端恢复。前两次诊断的缺菜单和最小化漏判记录保留。

**断电后现场恢复（用户告知供电已恢复）**：恢复到原 Session 后，真实 HEAD 仍为 `14c1f12`，工作区 83 路径、暂存为空、无冲突。前次聊天中退回 `ed79b228` 的报告是过时信息，不能作为执行基线。`git fsck --connectivity-only --no-dangling` 退出 0；在新证据目录的批次数据库副本执行 `PRAGMA integrity_check` 返回 `ok`，原数据库文件及所读原始失败/驱动/AX/输入证据哈希前后相同。五份保护 WIP 相对 `window-lifecycle-04/before.json` 均未改变。本轮只建立机器证据目录 `artifacts/model-contracts/b87-r03/20261118/power-recovery-05/`，没有重置仓库、清除作者数据或新建平行状态文档。

**断连原 Job 已有终态，不重派发**：`wc_job_vbGBjnTHwDxSj22k` 已失败退出（exit 1）；原批次 `window-lifecycle-04/native-10-current-03` 的 `failure.json` 为第五轮 `turn_timeout`，清理记录 `remaining=[]`，恢复时对应 owned 进程不存在、4657/4661 均释放。原生 driver 只确认前四轮完成并留下四轮截图；数据库有五个业务 run 和五次判断 Provider completed，但第五轮页面终态没有被确认，没有摘要调用或 Checkpoint。`native-ui-complete.json` 仅有局部截图清单，不能覆盖 driver 的 `completed=false/partial=true`；原批次缺完整成本报告/summary，仍为 FAIL，不能解释成十轮已通过。

**原因与证据边界**：用户确认发生过断电，但上述退出记录只证明本批第五轮等待失败；不能仅据断电通知把该失败归为产品缺陷、模型超时或受控恢复成功。第五轮 AX 观察存在长时间采集空档，最终只读快照不能确认本轮作者/回复归属；后端在失败附近落下 completed 也不补足作者可见交付。该批不得与先前已证的全屏桌面转换混为同一个原因，亦不得当成 C8 原摘要跨 BEAM 恢复实验。原记录保留，不改签、不从第六轮接发来拼接十轮成功。

**恢复后验证及下一入口**：本轮通过现役 `scripts/node_test.sh` 复跑 Swift producer 与 NativeScenarioHarness 两个相关测试文件，29 项通过、0 失败/跳过，日志见 `power-recovery-05/focused-tests.log`；这只是断电后的局部复核。提交记录、当前完整扫描和最终 Git/保护文件核对统一落该目录，原始批次证据仍留原目录。本轮新增模型调用/创作输入为 0；先独立对账第五轮原请求/响应终结与原页面观察的时间线，再按冻结场景决定后续批次，不修改原输入、阈值或等待预算。完整十轮、二十轮、取消/交错及 C8 真实后端换代仍未闭环，R03 保持 doing，R04 不启动。

### 14.17 响应流终结的独立完整性反例（2026-11-18，实施与验收边界）

起点 `828526cd`、82 路径 WIP；基线 `artifacts/model-contracts/b87-r03/20261118/stream-closeout-06/before.json`。第五轮原记录只包含 decoder 派生结果，未保留原始 SSE 终结帧；不能据此断言该历史调用缺 `[DONE]`，也不重写其 FAIL。代码审查独立发现 Chat decoder 无终结状态、framing 丢弃 `[DONE]`、Anthropic decoder 不核 `message_stop`，而 Responses 已拒绝无终结流；须以公开 adapter 的独立截断反例先验证，不从旧 completed 反推正确性。

七问：Contract=VS-00L §19.3 / VS-00M §6.4 的流式事实完整性；Invariant=半截预览不成为成功结果/可执行工具或摘要来源，取消/错误优先且不重发；Boundary=既有 SSEStream framing、各 wire decoder 与现役 Result/Execution，保持产品 UI/DB/任务模型不增实体；Consumer=Splash/OpenAI-compatible/Anthropic 的真实 execute 入口及 R03 摘要来源；Proof=HTTP200但缺终结、伪终结、未封闭帧、工具参数完整但流未终结、合法分片终结、错误/取消反例及原生场景分层取证；Acceptance Driver=复用现役外部 NativeScenarioHarness 和 runner，不新增产品 hook；Exploration=不物化作品知识。复用审查：终结归 decoder、SSE帧归 framing、错误物化归 Result，均已有消费者；只扩展现役 decoder 对协议结束信号的输入，不新增并行流处理器。缺用量的现役表示与全部长会话/真实供应商证据不得由本步代签。

**低电量休眠的新增因果证据**：本机 powerd 原日志在 UTC+8 03:42:55.021 明确进入 Low Power Sleep，03:50:01.562 从 Hibernate 唤醒，覆盖原第五轮 428.484 秒 AX 采集空档；恢复后墙钟等待预算超限。这将 §14.16 的未定原因收窄到系统低电量休眠/唤醒，不是新一次受控 BEAM 恢复。`fifth-power-events.json` 与 `power-causal-review.json` 保存原日志哈希和证据边界；原始 SSE 仍未留存，因此不据此宣称旧调用一定缺终结帧，不改写旧 FAIL。

**实现与提交**：`2fbd456bdb20c34ee1d44cfbf9793661d00fe276`（11 文件，316 行新增/29 行删除）提交既有 SSEStream、Chat/Anthropic decoder、必要正例夹具迁移和独立反例。HTTP200、完整工具 JSON、usage、finish_reason 或正文中的终结字样都不能替代原 wire 的终结事实。EOF 丢弃未封闭尾部，不补造 SSE 空行；已合法终结后的未封闭心跳/尾部也不被误判为失败。保留片尾 CR，使 CRLF 跨分片不产生假空行。没有新建模块、恢复框架或兼容分支，没有改写正文或添加模型重试。缺失/错误终结沿既有错误结果路径结束，预览和调用身份不被抹除；普通业务层已有的后续调用不由本步冒充零调用。

**独立验证**：先用公开 adapter 得到 5 项目标测试中的 4 个失败，另以所有切分位置复现 CRLF 假空行，最后补齐正常终结后未封闭心跳的正反例。真实 loopback HTTP 对照使用生产 Req 通道：同为 HTTP200，有/无合法终结分别成功/失败，不只测 eventsource 替身。11 个旧正例夹具漏结束帧或错用其它 wire 标记，按协议修正输入，保留原业务断言。最终 Provider 目录 406/0；独立提交快照 `f4ec09f972f1b72b95621fa95986c1e421f46027` 的 `mix check` 3,339/0，强制零警告、codegen、循环/架构、ADR、I-CACHE、I1/I2/I3/N-NARR 与 Credo 通过，实际提交树完全一致。包含原 WIP 的整合工作区 `mix check` 3,368/0，分别记账；早期失败与选错测试行的诊断记录保留，不冒充有效红例。

**最终版本原生三轮控制**：`native-3-stream-final` 使用原冻结 manifest/snapshot/三条输入和原预算，真实 Splash/Tauri 32/32 检查通过，3 个业务运行、3 次调用完成，最大输入 14,056 小于 22,400 阈值，未误触发整理。实际截图 `turn-3.jpg` 已复核，Markdown 标题/列表正常，未完成风险表仍显示为欠项。该批代码 SHA 与最终候选一致；HTTP/数据库对账保持作者原文和作品内容。它只证明三轮低压正常路径，不代签完整 R03。

**原生十轮达到的新断点，仍 FAIL**：`native-10-stream-01` 在 EOF 尾部丢弃行为最终完善前的候选上实际完成十条冻结作者输入和十个业务回复，10 次判断成功、1 次判断 provider_internal 失败后由原流程后续调用完成、1 次摘要响应成功，共 12 次模型调用。第八轮原回答仍明确保留风险表与揭密程度两项独立义务；第十轮按码头/修钟铺/旧灯塔/档案馆分别给出单/双视角收益、误导风险和可观察证据，未代答结尾，但其形式为地点分节比较，未证明完整章节场景清单。原文与截图见 `native-ten-independent-review.json`，不从运行 completed 推断文学或整理效果。

**本批未关闭的真实失败**：合法 Checkpoint 为 0，历史回查等待整理入口失败，不是再一次窗口丢失。独立按冻结来源逐字对账，摘要 4 段 retained_obligations 中 2 段不是其原文的精确子串（`summary-source-review.json`）；私有原响应仍持久保留。不能模糊匹配、转义修补或删掉义务来让摘要通过，也不能把未整理长会话的语义保持代签整理后的保持。第三轮 provider_internal 的具体原因尚未充分取证；该轮多次实际调用还使原 native binding 报 unsupported/missing/counts mismatch，全部调用不能算已完整对账。原批次报告保持 fail，未补造 summary/完成清单，未自动重跑十轮或提前开二十轮。

**扫描、保护与下一入口**：整合验证后执行完整 `bash scripts/ai_static_scan.sh --top 10`，仍 19 pass/2 fail/7 findings，源文件 SHA 未变；剩余为完整 UI/task_done pending，五项历史 gitleaks 误报（Pencil、确认 fixture、RFC nonce、B63、E2E）及一项 ProjectGod 历史配置 accepted_risk，无新发现，不改扫描规则/处置台账。原 82 路径 WIP 与五份保护文件保持，不 push；最终提交后扫描及 Git 状态在本目录 `post-commit-scan/`、`final-state.json`。本轮新实模调用合计 15（十轮 12 + 三轮 3）。下一步从无效保留义务引用的来源表达与待提交响应恢复职责入手，审查为何一个不能提交的摘要持续占据恢复入口，并补齐同轮多调用证据绑定；不再围绕已确认的休眠反复跑模型。二十轮、取消/交错和 C8 真正跨 BEAM 恢复仍未闭环，R03 doing，R04 不启动。

### 14.18 无效摘要不垄断恢复入口（2026-11-18，实施 checkpoint）

接手原《机制保证唯一性》会话并逐条核对作者原始要求；判断仍按愿景→元原则→设计→任务→代码。基线 `f2dcace4`、82 路径 WIP，原任务与真实原生失败不改签。首先在 VS-00L §16.2.1 修订持久候选与可提交摘要的责任边界，再实施；不能以错误摘要通过不了为由放松引文校验或释放来源资格。

七问：Contract=VS-00L §16.2.1 的来源、字节及持久恢复；Invariant=原文与未完成义务保留、每源唯一执行、未知事实失败关闭、坏模型输出不得占据整个会话恢复入口；Boundary=现役 Application 选择与 common 校验、Persistence 事实读取，不新增 DB/状态/调度或修改 UI；Consumer=AgentRunMaintenance 真实安全点；Proof=独立构造首坏后好、仅坏、坏内容叠加 hash 损坏反例，保留取消/并发/事务失败回归及全门禁；Acceptance Driver=现役外部 NativeScenarioHarness，本文只是后端机制 checkpoint，原生十/二十轮及恢复仍待完整证据；Exploration=不物化作品知识，原文按需探索入口保持不变。复用审查：pending_operations 是事实候选而非成功判据，Summary 负责候选合法性，已有 source claims 是执行唯一性所有者，三者都有现役消费者，不增加第二恢复模型。

独立红例已先运行：recovery 文件 12 项中 2 项按预期失败，分别证明坏引文阻断候选以及内容错误遮住 hash 冲突；原记录位于 `artifacts/model-contracts/b87-r03/20261118/invalid-summary-recovery-07/red.log`。来源表达仍需单独审查，不能贸然升级唯一 decoder 协议导致真实历史 checkpoint 不可读；本 checkpoint 不改协议、不修补旧响应、不启动实模批次。

**实现与独立验证**：现役 Summary 按原归属判据惰性筛选候选，再逐项核恢复事实；只有已核 ProviderOutput hash 的确定性非法输出被排除。零新增持久状态/实体/重试/兼容分支。独立复审后补强仅坏候选两次经过真实维护入口仍零新增调用/Checkpoint、坏候选后遇第二份 hash 损坏仍报错、随后合法原响应实际提交的断言。最终目标文件 12/0；最终完整 `mix check` 3,370/0，强制零警告、codegen、xref、架构、ADR 和 I-CACHE 通过。I1/I2/I3 全通过；Credo 首次发现本次嵌套层数，改为惰性资格筛选后复跑无问题。最终全量测试日志 `verified-mix-check.log`，早期红例和工具环境错误记录保留。

**扫描与未闭环**：`bash scripts/ai_static_scan.sh --top 10` 完整执行，仍 19 pass/2 fail/7 findings；最终实现的编译、xref、架构、Credo、I1/I2/I3/N-NARR/I-CACHE、前端各门禁均通过。剩余五项历史 gitleaks false_positive、一项 ProjectGod accepted_risk、一项真实 UI/task_done pending，延续既有处置，无本次新增发现，不改扫描规则/处置台账。扫描原始报告位于 `artifacts/static-scan/`，执行日志在本证据目录。不能把本 checkpoint 标为完整 R03 PASS。原 82 路径逐文件 SHA 全相同（`wip-preservation.json`），本次只改 4 个此前干净文件，不 push；新模型调用/作者输入均为 0。

**下一入口**：源引用表达应从机械复制义务转向可信冻结来源定位，但须先核真实合法历史 checkpoint 与原文保护，不凭‘未发布’重写响应或使旧历史不可读。此设计未在本轮实施；同轮多调用绑定、provider_internal 原因、原生十/二十轮、取消/交错及真正跨 BEAM 恢复仍待后续证据。R03 doing，R04 不启动。

### 14.19 非成功调用绑定与本地流消费阻塞（2026-11-18，实施 checkpoint）

`c1cdc1a9` 后继续核查 §14.17 的第二断点。原第三轮 `pcall_mwl4zcbv_1pd/prun_mwl4zcbv_1pe` 的日志为 status=0、body=event_stream、usage={}、duration_ms=22784；现役真实 Chat join 只认 2xx+sse_decoder 或 fixture error，故该调用 unsupported 后整轮两次调用均未计，形成 10/12。这不是现役不支持多个成功调用，也不能直接放行占位。原 backend.log:44320 明确包含 SSEStream.handle_wire_chunk 的 Agent.update 5000ms timeout；这证明本地 accumulator 调用超时，不证明原始 SSE 缺终结或网络超时，慢回调的进一步原因仍需独立审查。

七问：Contract=VS-00M §6.4、VS-00L §16.2.1 及验收矩阵新 §5.7；Invariant=每次实际调用分别计量、完整scope/ref因果关联、失败不得冒充成功、缺usage保持未知；Boundary=现役外部native只读reader/纯join/成本消费者，不修改产品验收hook或原始批次；Consumer=R03 request_cost_batch_evidence；Proof=先独立失败→成功双调用及错ref/缺output/冲突反例，再原批只读派生对账；Acceptance Driver=现役原生driver继续使用原冻结输入，当前无新实模批次，不代签UI/语义；Exploration=非作品知识物化，不适用。新读取字段来自已有ProviderOutput，与既有ProviderRun同一快照；不建新reader/账本。

设计先落验收矩阵 §5.7，再实现外部证据绑定。SSE消费副作用责任与精确源引用协议独立审查，不能靠增加5秒超时或改写旧响应掩盖真正问题。原82路径WIP仍保护，R03保持doing。

**实现与证据**：`9af55a06` 提交4个外部脚本/测试文件。独立红例后最终97/0，包含真实SQLite reader与batch层失败→成功两次计量回归。原十轮只读派生重算12/12绑定（11 completed+1 error），全部join failures为空；失败usage present=false、input/output/cached=null，聚合保留notCollected，不填零。原报告仍FAIL且前后SHA均为48820e62894291abfee1124466cdb48598cf8940dc49c8d1b32f29d5ff70ddbb。证据在`failed-call-binding-08/`；未改原报告、未调用模型、未补签原始SSE或语义。

### 14.20 流状态容器与同步事件消费分责（2026-11-18，实施 checkpoint）

对 §14.19 原始 timeout 只作有证据的责任归因：handle_wire_chunk 的 Agent.update 闭包经 consume_frame→append_delta/append_tool_argument_delta→AdapterExecution.emit_events 同步运行任意外部sink；默认5秒Agent RPC把消费耗时包成provider_internal。先按VS-00L §19.3新增责任边界，不直接调大超时，不从现状测试反推正确性。

七问：Contract=VS-00L §19.3 既有同一流生命周期及TimeoutPolicy；Invariant=无外部IO进入accumulator原子更新、事件唯一有序、取消/deadline仍权威、缺协议终结不成功；Boundary=现役SSEStream与既有公开adapter测试，不新建任务/队列/服务，不改DB/UI；Consumer=三wire真实HTTP on_data及EOF flush；Proof=先建立超过5秒慢sink但低于真实配置时限的独立反例，另测多帧顺序/取消/显式deadline/EOF/异常清理；Acceptance Driver=原NativeScenarioHarness，后续仍需真实模型/页面证据，局部测试不代签原十轮；Exploration=不物化作品知识。复用既有Agent状态所有者、同步HTTP回调与AdapterExecution事件出口，均有现役消费者；变更仅移出外部副作用，不另建发布权威。

本步与外部失败调用绑定独立，分别验证与分组提交；旧批次、原始失败和82路径WIP保留。

**实现与验证**：`5304fd65` 提交现役SSEStream及既有预览测试。真正5.1秒sink红例先产生5000ms Agent.update超时（red-02.log）；移出外部副作用后目标13/0、Provider目录411/0，新增慢sink/顺序/取消/显式deadline/EOF异常清理五例。最终完整mix check 3375/0；完整扫描首次18pass/3fail/9发现，其中本次测试新增2项Credo AliasUsage，已由cbf582a9修正，后续§14.21最终扫描确认Credo通过。其余7项仍为UI/task_done pending、5历史误报及1accepted risk；I1/I2/I3/N-NARR/I-CACHE等门禁已通过。早期fixture漏endpoint、事务拒绝后旧代码仍失败的日志保留不冒称绿。证据在`stream-consumer-boundary-09/`；无新模型调用或原生验收，R03仍未闭环。

### 14.21 精确片段引用与真实历史保留（2026-11-18，实施 checkpoint）

源引用不能靠让模型反复准确回抄来保证。只读核实continue-closeout-03/native-10-current-01验收副本的真实v1 checkpoint（run_mwl151vc_5fv:5、prun_mwl15w62_6lz、pcall_mwl15w62_6ly）有2条摘要/2源，义务均为源子串，原响应/ProviderOutput hash一致。这证明真实历史读取消费者存在；旧副本capsule尚在，不能据此代签事务转交。未扫描日常作者库，不读取无关正文，不因未发布而删除内容。

先修订VS-00L §16.2.1：新v2请求用预编号完整行片段、模型只选择本源编号，引用字节由冻结原文派生；只保留有真实消费者的v1历史读取，禁止旧请求生产/旧来源重派。新capsule v2必填冻结discussion协议，旧capsule v1明确只读解释，坏JSON也不猜版本；coverage显式绑定原请求版本。原文预算、保护集、唯一执行及三wire共同投影不变。

七问：Contract=VS-00L §16.2.1及现役discussion/capsule字节契约；Invariant=精确源字节、旧历史可读但无新执行资格、未知拒绝、摘要不授权、原响应单一真源；Boundary=现役common来源/压缩/投影、Application摘要准入恢复、Persistence事实校验及外部checkpoint证据，不增加表/后台/独立摘要服务；Consumer=真实压力维护与三wire历史投影；Proof=先独立行片段/CRLF/非连续/越界/旧canonical/旧坏pending/请求版本冲突反例，再跨层回归与全门禁；Acceptance Driver=原3/10/20 NativeScenarioHarness与冻结输入，最终必须真实模型义务保留和原生整理，当前设计不代签；Exploration=复用现役session_message_read原文可达，不增加专用知识packet。复用查重：MessageCoverage已有源解析，DiscussionSummary已有材料预算，Compaction已有完整历史，ProviderRun已有唯一capsule，各自责任内扩展，不建重复所有者。

**实施与验证**：b7d4e75d完成现役7个生产文件与针对性测试：新v2完整行索引、混合CRLF/CR/LF原字节、相邻片段拼合/非连续分开、预算边界、三wire投影、冻结capsule版本、历史v1合法及malformed pending读取、请求响应版本错配拒绝。独立评审另发现临时wire文本可伪装canonical，先复现common/application错误接受，再由RequestIR消息契约拒绝无结构checkpoint的checkpoint角色；真实codec→validate_segment→commit_snapshot拒绝且不落run/segment。恢复反例改为真实v2越界/重复索引，hash损坏仍优先失败，不靠版本错配制造假覆盖。

外部oracle单独提交fbfee1b5，独立核对冻结来源/完整片段/响应版本；v1/v2均须唯一正确系统声明。实查真实旧v1有该声明后，修正旧fixture而不放宽核验。完整native脚本测试1045/1045通过。初次全门禁发现summary测试826行规模门禁：按实际消费者拆分prepare用例8个与AgentRunService生命周期7个，单一test support共享Provider/setup，删除原内嵌重复责任；不压行、删反例、放宽阈值或豁免。最终完整mix check3384/0；全扫描19pass/2fail/7发现，新增Credo/规模问题均已消除，I1/I2/I3/N-NARR/I-CACHE、架构、前端等通过。剩余是尚待真实UI证据的task_done及既有5项误报、1项accepted risk，不能称全扫描通过。

证据fragment-protocol-10/保留所有红/绿/首次扫描失败与scan-final-pre-native。原82路径中81个字节不变；test README仅增一条新runtime索引，先快照逐字比较并按独立index patch只提交新增行，原3条WIP仍未提交。真实3→10→20及交错/C8/取消尚待执行，独立语义检查已在实模前按冻结20轮作者原文记录semantic-review-plan.md。R03仍doing，不以单元测试/静态检查代签模型义务保留、实际页面整理或恢复闭环。

### 14.22 首次 v2 原生批次与外部空值边界（2026-11-18）

冻结03ad27a8及原manifest/快照/模型/预算运行fragment-native-11：三轮job正常结束、32/32，3调用全部对账，13条typed等待、4张真实截图；独立语义确认风险表未做、暂选不授权。三轮低压max14511<22400、无checkpoint，不代签压缩。

十轮实际完成10次业务回复及5次维护，最终机器报告32/42 FAIL：外部requestVersion在解码前将SQLite TEXT 'null'当成未清capsule。独立DB确认5个v2 checkpoint覆盖6条讨论、原响应/ProviderOutput hash一致、索引原字节合法、5个capsule均已清。6bda7c59仅修该JSON边界，坏shape仍拒绝；先红绿，全native1046/0。只读重审另存capsule-null-12/review，10/10轮15调用完整绑定、原解析错误消失；原report/summary/failure三SHA不变，派生报告继续保留原failure存在的FAIL，不覆盖证据或重发模型。

另按同一实际协议升级C8外部oracle（45250f35）：复用auditDiscussionRequest而不复制source.text/来源解析；严格v1/v2 capsule完整键、冻结协议与响应一致、JSON null清载荷，保留原plan/hash/身份/时间/原响应一次恢复等反例。全native1048/0；尚未运行真实C8，不能用oracle绿替代恢复事实。

真实图像已核第8/10轮、展开整理、完整原文定位、高亮与刷新恢复；这些不是语义成功。第10完整回复虽交四场单/双收益风险与共用证据，但未完整比较两视角证据需求/呈现差异，却称已完成不再挂账，独立结论为semantic partial（不是强制24格排版）。结尾仍未代选。原独立复核写入各批independent-review.md；R03不通过，未启动20轮。

### 14.23 完成声明与实际交付覆盖（2026-11-18，实施 checkpoint）

先沿愿景作者诉求持续、UA-01运行完成不等于目标满足修订责任：普通回复也须对作者要求与已交付内容逐项核对；不新增文学内容状态机。当前共享规则仅笼统禁止近似效果，result_narration专属的不虚报段不能覆盖本次planner普通回复，现役AuthoringSemantics.shared_rules是唯一正确责任owner。

七问：Contract=UA-01实际交付/完成声明及愿景§2.1；Invariant=欠项按事实保留、已交付不否认、模型承诺/偏好/摘要/运行状态不构成履行；Boundary=现役共有规则与真实消费者/版本测试，不动冻结作者输入、预算、作品数据或引入新状态；Consumer=AuthoringTaskPolicy判断与专业角色共用规则；Proof=共同材料不能替代差异比较的负例、共同确适用可合并的正例、部分/完整交付状态对照；确定性检查只证规则布线，实模独立核内容；Acceptance Driver=同原输入3/10/20及独立语义，不靠重复直到出现有利输出；Exploration=现役原文读取已足够，不新增工具。实施前核语义版本变更的实际持久消费者，不盲改真实历史，也不添无消费者兼容。

f9708c06在唯一shared_rules补实际要求/交付、多对象维度、共用与差异、欠项/已交付规则，版本b27-semantics-v2；新AuthoringTask默认同步，历史from_map缺省仍标v1不伪装当前执行资格。核实现役请求均新建，没有需要扩大兼容的旧任务重派消费者。真实writer IR、planner首次/修正共享规则恰一次；独立红例22/3后目标115/0，证明布线与版本，不能证明模型语义。

完整mix check两次均3385/0。首次扫描新增planner测试1461行超过规模门槛：按纯completed-prefix责任移出4个既有用例至独立102行测试，保留42个Provider/IR编排用例及全部原断言，不复制Provider/setup，不调门槛；独立用例多重集与差异复核通过，目标46/0。最终全扫描19pass/2fail/7发现，新增规模问题消除，Credo及I1/I2/I3/N-NARR/I-CACHE通过；剩余仍是待真实UI的task_done与既有gitleaks处置。证据completion-semantics-14保留首次失败、拆分和最终全量日志；README只独立提交新增顶部索引，原三条WIP保持。旧10轮semantic partial不变，新实现须按同输入/模型/预算重新独立原生验收，尚不代签R03。

### 14.24 完成规则后原生事实与有限窗口缺证（2026-11-18）

92df9acd冻结同manifest、源快照、模型、预算、原20条输入，completion-native-15先3后10；没有改题或重试直到有利输出。三轮机器32/32，3调用/13typed等待，完整原文独立审查与4张实际截图通过，max14144<22400且无checkpoint，仅低压对照。

十轮完成10业务+5维护、15调用usage全知，机器基础32/32。5个v2 checkpoint覆盖6条旧讨论，原文索引/重建、原响应与ProviderOutput hash、capsule清除独立通过；10条作者原文逐字匹配。前4个checkpoint之后的首业务请求通过，最后一次维护在第10轮后提交，无后继业务请求，故严格next_request_evidence_missing、整体partial/runner exit1。不是解析错，不删末次checkpoint、不临时补第11轮、不改原报告；20轮末尾若再维护也会有同类有限观察边界，需先修验收设计而非降低产品条件。

第10回复明显改善：四场确实逐项比较单/双收益、风险及多数证据。但旧灯塔双视角的证据格仍只有要明确守谁/欠谁的动机条件，没有可观察/可核对呈现，却宣称全部完成，独立语义仍partial。另第3未读档案即断言内容不存在、若干回指轮次错误单独记录。结尾决定仍未代答；这些不与机械缺证混淆，不用更多提示词或盲重跑代替责任分析。尚未启动20轮。

直接核第10轮、整理展开、完整原文橙框定位、刷新后展开恢复四张真实图，Markdown与可见状态正常；UI通过不代签语义。各批independent-review.md和visual-review.json保存独立结论，旧partial保留。另按既有C8完整驱动推进交错/取消/客户端重开/持久失败与BEAM重启后原响应恢复，使用独立B71 seed及新runtime事实，不复制request-cost快照，不宣称已通过。

### 14.25 固定后继观察的有限验收责任（2026-11-18，设计先行）

§14.24的末维护缺下一请求是有限观察边界，不是许可删除最后checkpoint。按验收矩阵§5.8新增普通manifest v2显式一次后继；3轮不加，10/20主体输入不变。旧manifest、旧partial及原报告不改。当前交错/C8另行执行，不修改其driver/evidence。

七问：Contract=验收§5.8及VS-00L真实checkpoint/来源/后继请求；Invariant=完整主体归属、准入维护terminal且接收结果已提交、最终反查迟到、首请求不可挑选、一次后继不递归、所有费用计量；Boundary=现役request-cost manifest/capture/driver/batch/compaction证据；Consumer=普通10/20原生批次；Proof=冻结literal与原canonical/events/ProviderRun/Output独立事实，先边界竞态/漏项/重复输入/成本漏计反例，再普通node验证，单测不代签模型质量；Acceptance Driver=既有真实页面输入/typed等待，原预算与零重试；Exploration=无新产品知识或状态，只新增通用作者核对输入。复用审核：原manifest版本冻结、作者输入校验、readonly快照、call binding与C5 owner均已有消费者，保持单一来源；不新增产品hook或评审器。

关键实施约束：不改正在执行的交错/C8文件；普通compaction消费者仅在完整主体边界已证后以限定事件集合复用C5，保留完整canonical和Provider事实，避免新来源校验器。若现役C5结构无法安全复用而必须改共享运行文件，先报告并等待C8退出，不绕过冻结。此节为设计承诺，不宣称新批次已执行或通过。

### 14.26 C8 取消/故障固定来源前置（2026-11-18）

真实失败证据 `c8-native-16`：第14次请求取消C（run_mwlbgdjv_hga）正常 completed，仅 planner 一次，无摘要 Provider。输入44,689 tokens，调用1/33，随后checkpoint只覆盖两条Scope；四条未覆盖讨论受keep4保护，另两项ask_author禁止整理。故无在途摘要，不是漏过短时调用，故障/BEAM重启未执行，不签C8通过。

先修责任契约验收§5.2，再改现役driver及同源外部检查：前10讨论/交错A/B/回答/核对不变，第11条唯一固定预热→C摘要取消→第12条故障D→第13–20条恢复+既有control3。二十条讨论及五条控制输入的字节/哈希不改，不运行中追加至绿。取消前B回复应自然成为最近四项外候选，故障前A恢复回复应自然变旧；以真实坐标、未覆盖/未占用、完成状态、作用域和压力证明，实际准入来源再次匹配。条件不成立即停止原批，不放宽保护、不伪造模型hook、不重调已占用来源。

存在性七问：Contract=验收§5.2真实摘要取消及原响应跨进程恢复；Invariant=固定输入顺序/keep4/永久来源资格/原字节/单次真实调用；Boundary=现役driver、canonical reader与auto-maintenance evidence；Consumer=真实C8批次；Proof=旧四项保护反例、新合法候选正例及错scope/未完成/被覆盖或占用/压力不足反例；Acceptance Driver=既有AX取消/owned backend重启，实际原生未获本次启动许可；Exploration=不新建产品实体或模型机制，仅更正冻结场景前置。原失败记录保留。此节先登记设计与实现约束，验证结果另补，R03仍doing。

### 14.27 结构化提问的唯一正文责任（2026-11-18，设计先行）

真实反例 `c8-native-16/interleaved-a-waiting.jpg` 同一提问完整显示两遍，底部另有定位摘要。只读隔离DB：run_mwlb8pae_elm 的canonical第4条ask_author在第5条因explore_before_ask_required拒绝，第10条才于第11条验证成功；仅一个成功question interaction（b557eb1c-344a-8766-6ad8-22a0b62ea203，question:a45b10e277e99938136e0f343f815adf4a22157a46e7ae5509c8353da6e43217），不是两次合法提问。AuthorQuestion同源生成通用文本和结构化question，WorkspaceChat无条件MarkdownText(msg.text)后又AuthorQuestionRecord全文，构成两个展示所有者。

先统一UI46 §9.7与UI47 §3.4.1：消息正文按语义类型互斥；成功author_question由现役AuthorQuestionRecord负责全文Markdown与状态，普通text走普通正文；底部只保留操作与必要短定位标签，不再截断复述短/长问题。不同身份同文不合并，拒绝调用不变问题，流式/历史/已答/取消遵守同一正文责任；原始canonical/ProviderOutput/interaction均保留，Why与选项准确绑定。

七问：Contract=UI46 §9.7、UI47 §3.4.1及UA-01作者问题身份/回复链；Invariant=一个成功question_ref一份完整正文、唯一可答入口、原事实不删；Boundary=现役问题记录与WorkspaceChat正文选择、底部操作标签，不新增文本去重/状态表；Consumer=真实等待回答与历史阅读；Proof=完整组合渲染的普通文本/长短Markdown问题、同源重连、异源同文、流式收束、已答/取消/只读、拒绝调用、Why/选项/自由回复反例；Acceptance Driver=既有真实原生等待/回答场景及截图，不改验收输入、不靠组件自证；Exploration=现役question_ref/run/version、AuthorQuestionRecord、MarkdownText、AuthorQuestionService已足够，不增新实体或第二协议。设计先行提交b18c90f2，旧截图仍为失败证据，实施不能代替真实验收。

e24ed695完成WorkspaceChat按author_question类型互斥选择正文，AuthorQuestionRecord复用MarkdownText，操作区只用现役功能定位标签，不按字符串比较去重、不删任何canonical事实。完整WorkspaceChat SSR红例先复现双全文，再目标16/16通过，覆盖长短/Markdown/普通文本/实际底bar/历史状态/异ref同文及真实upsert更新。upsert预览是合成TurnResult输入的组合验证，不等于真实WS streaming/重连与点击验证。独立review无新增阻塞；全frontend pnpm check格式/类型/lint通过、55文件520测试；首次fixture缺字段/多余断言失败日志保留后按真实类型修复。完整mix check3385/0，完整扫描19pass/2fail/7，剩余仅尚缺真实UI的task_done与既有gitleaks处置；证据question-owner-19。真实提问等待/回答及修正后C8尚待验收，不称已通过。

### 14.28 固定后继实现与一次独立20轮的实际失败（2026-11-18）

508414c9实现§14.25普通窗口，独立审查先发现后继AX终态信派生outcome与软失败可漏进PASS，两处均先反例后修正：由真实nodes重算终态、successor_visible进入partial判据。主体迟到、坏owner_refs、来源改字节、费用分账与旧v1不补输入等全native+driver1099/1099；扫描19pass/2fail/7，仍是UI/task_done与历史gitleaks，不称全扫绿。

原普通输入/模型/预算不变，仅新v2 manifest显式一次后继；冻结82cab8f1与manifest SHA 185a6fdb656708e6c7500f3e1e952452499cc1ea93510eb3bc760844c8bdddc6，执行一次独立20场景（successor-native-18/native-20-01）。不是重跑旧10求有利输出；旧10partial永久保留。第16在冻结360秒整轮预算触发turn_timeout，17–20及后继未执行，owned窗口/端口已清理，无延时/重发。

第14先已真实失败：两次HTTP200均被Gateway判invalid_response“Splash响应内容为空”，耗47.113/32.326秒；原调用记录仍有1551/1898输出tokens，持久Output是error。未收集原始SSE，不能猜thinking-only或解码丢失。driver既有策略把failed/gap/ask作为可采集终态继续，序列completed不是产品成功，不能称前15轮全通过。

第16 root仍running：完整回查第一轮1822与第六轮2685 grapheme各一次，均EOF，无重复回查循环。两次planner加两次维护已耗264.776秒；第三planner仍在输出正文时到360秒清理，不是完成后UI等待或provider死锁。该最终调用无usage/Output，不估算补齐；29条结束调用已知输入591413/输出94569/缓存259872，另1在途未知，不能称全批总量。未生成完整request-cost报告/summary，不补造成功。

语义独立核：第10又缺两处双视角证据却声称齐，第11实际识别并恢复缺项，12/13/15保留，证明缺口传播但不倒签10。14无正文不能因15补述过关；15承接作者仅公开改账、不公开父亲生死的决定且未整体采纳，但“父亲生前”引入未经确认死亡预设。11个v2 checkpoint涉及12原始来源，精确片段/响应hash与ProviderOutput/capsule清除另有真实证据，不代签语义或20完成。实际看10/14/15截图，14失败清楚可见；第16无failure.jpg，不声称看过超时截图。

C8前置已另由2f14a861/b449a776实现：固定次序、取消前真实claim/dispatch/chunk、取消后实际request审计；D重启前共用verifyMaintenanceFailureFacts证原响应合法、hash/plan与事务回滚，再准许重启。独立review发现并补齐原先仅请求合法便重启的缺口，定向42/0、完整native+双driver1106/1106；尚无修正后真实C8验收，不将单测当恢复成功。

### 14.29 C8 固定候选假设被真实工具分支否定（2026-11-18）

冻结07b3b54b执行一次修正C8（c8-fixed-20/native-01，job wc_job_-99YMnFlHI1l2N2w）；第14次请求即固定第11讨论完成后，C发送前断言probe_candidate_count_mismatch（3≠4）停止。C取消、D故障注入、BEAM重启及原响应恢复均未执行，不能签过；原failure、日志、DB、Provider记录保留，未追加输入或重跑。

两次独立核DB与规则：keep4计的是混合item，闭合工具交换也占位，而非四条纯讨论。第11讨论run_mwldsct3_e9h回查原表，先有工具交换再最终回复；其合法维护prun_mwldvvr4_g78已在checkpoint seq79覆盖预指定B来源run_mwldpde2_c8s:4，capsule清除，实际剩A恢复/核对/11三条纯讨论。41909/41840输入tokens证明压力不是缺口；不是取消轮询错过，也不是已证明的产品错误。把4改3仍因B已被占用失败，不得以换来源、加轮或缩小保护集修绿。下一步须回到真实混合item保护与在途身份重新审查验收触发契约，不把模型工具分支预测当保证。

已亲看A等待、A恢复、失败时页面三张实际图并保存visual-review.json及哈希：同一问题正文只有一份，底部功能标签/两选项/Why/自由回答仍在；回答后普通输入恢复。等待正文无Markdown语法，不能拿此图证明问题Markdown样式；后两图不含完整历史问题，不能代签重连/历史展示。独立canonical审查确认A接受保留秘密、B等待及11保留决定/未授权状态，但A扩展说明有过推后果，不能称全部语义通过。owned窗口清理remaining=[]，仅终止本批PID4785，原82项WIP保持。R03仍doing，普通20失败与有限后继未观察缺口不变。

### 14.30 首份准入与准入时点的验收责任修复（2026-11-18）

先按9cd80f47/7ee32151修验收§5.2，再由140f0f09实现：固定C/D输入窗口，锁全部持久准入中时间最早者，不先按状态、chunk、响应合法性筛赢家；冻结pcall/prun、全来源集合和原计划。当前保护集由首份准入前的不可变canonical重建，精确微秒、缺时间/等刻多义/时序倒置即失败；后续新item不能追溯解除当时保护。保留真实混合item、永久claim、scope/原文、确认前同目标、取消后真实request及D原响应/回滚/跨BEAM一次恢复全链。

独立审查先发现终态快照可能误放原受保护来源，写红反例后修复并复审；IO fixture独立literal迁移，先9/13再13/13，不用实现派生预期。完整native与两驱动1108/1108、module-size通过；完整扫描19pass/2fail/7，仍为既有task_done及gitleaks处置，日志c8-admission-21。before快照毫秒与DB微秒同刻边界会保守拒绝，不冒充已证明顺序。尚未执行新实模，不以这些检查关闭C8；固定窗口无summary或首份无法取消仍须失败，旧c8-fixed-20、普通10/20partial不重写。

### 14.31 原生首摘要观测的真实字段反例（2026-11-18）

冻结e8f53580、原20+5输入哈希及预算执行一次c8-first-admission-22/native-01（wc_job_sYQJsmDMBDJcj4qu），保护资格已通过，首摘要prun_mwlfjuxe_jki于01:15:55.358562准入，55.938保存running首快照。01:16:18.525667起123条非空chunk至19.199897，output于19.201707持久化，HTTP200/completed；观察器却始终未判可取消，最终first_summary_ended_before_cancel停止。精确wire中取消命令0次，D未开始，不能把自然完成当取消/恢复成功。

独立DB、源码及日志一致：现役ProviderEvent.emitted_at允许nil，AdapterExecution仅started填值，真实dispatch/全部chunk均nil；外部inFlightSummaryForRun错误将可选emitted_at作为必需条件。应修外部事件证据owner，使用真实持久时间与同执行sequence，不为验收修改产品事件，也不把started替代非空chunk。另本次首chunk至output仅约676ms，现轮询含300ms间隔及AX双确认；字段修复不保证真实取消窗口足够，未记录逐次predicate耗时，不能进一步编造漏采耗时因果。

first-admission-diagnostic.json独立核9个原始文件/DB哈希保持，实际failure.jpg已查看并保存visual-review.json；UI最后为完成回复、普通输入而非取消成功界面。owned本批PID32314已清理、remaining=[]；旧失败原样保留。

独立语义核A及紧接复述正确承接保留秘密，11及C后来降为未确认；但冻结11确有晚到作者措辞“仍未确认”，属于层级/指令冲突未澄清，不能直接归为遗忘或假定只指读者。另一确定缺陷独立成立：11未回查原表，错误将10已提供的若干风险/收益/文件示例标成未交付，C部分继承；实际交付保护尚未可靠。R03仍doing，普通20/后继窗口、C取消、D原响应跨BEAM恢复均不能代签。

观察器责任修复已按21219b48设计、76cede63实现：只以持久inserted_at及同执行唯一sequence核dispatch后真实非空chunk，正常nil emitted_at不再被误拒，缺时间/微秒逆序/重复sequence/已有output或终态仍不取得在途资格，确认前同target复核不变。不修改产品或原输入，独立literal红绿及只读复审通过，完整node1109/1109、module-size通过，完整scan19pass/2fail/7仅既有manifest/gitleaks，证据c8-observer-23。没有再开实模；676ms窗口下原生双确认仍未证，不能用observer修复或已有单元取消测试替代真实C/D。后续需先明确符合真实取消目标的可控外部观察/传输场景，不靠再跑模型赌时序；普通20的provider空响应/整轮超时及实际交付语义缺口保持独立待解。

### 14.32 可控外部传输窗口而非碰时序（2026-11-18）

按418f891f/a660b01d先修验收§5.2，再e9a0ab88/bc9e6d1e落独立Provider HTTP/SSE代理及runner：复用既有NOVEL_SPLASH_ENDPOINT仅对子进程临时路由，原上游预检/模型/参数/HTTP正文不改，不向生产加入验收识别。只读registry先开，首prun由持久事实独立冻结，完整材料审计及原请求字节唯一绑定external request_id，首content前精准arm；迟arm/多义/首份不合法即失败，不停业务请求等待或换第二份。

代理仅旁路解析证据副本，恰把原字节前缀转发至首个完整非空正文SSE record边界，暂停其后传输最多30秒。仍需同prun真实持久chunk及在途证明后AX双确认；代理只记中性disconnect，由真实命令/ACK、产品cancelled、同执行关闭与无迟到checkpoint独立判取消。暂停超时/清理不代签，任何情况下都不宣称停止vendor算力。D之前一次gate必须关闭且连接清空，后续纯透传；原D响应/plan/hash、事务回滚及跨BEAM一次提交不变。

独立复审发现并修了absolute URL旁路、清理误归因、首record边界不足与新增端口终局漏查；真实本地HTTP反例及完整Node1141/1141通过，最终完整scan19pass/2fail/7仍既有manifest/gitleaks。新脚本索引按index-only提交，去新增行后与原README快照逐字相等，其他原WIP未入提交。证据c8-stream-gate-24。实现/单测不代签C8，下一步仅按新机制冻结一次原生验证，原失败、普通20及语义缺口保留。

### 14.33 受控传输首批的启动偏差与桌面缺证（2026-11-18）

唯一批c8-stream-native-25/native-01（wc_job_krJ7r70vGLZiND7M）启动前编排预检误把README“两条索引加一空行”断言为总两行，shell没有fail-fast仍启动。此为执行错误，原stderr保留，launch-audit.json明确启动后补写、不是preflight；没有补造通过记录。独立核f436b452提交01:51:44Z早于runner ready01:53:11.114Z，runner生产源HEAD一致，20+5原输入source/current/batch拷贝哈希一致；81原WIP哈希未变，README仅上述插入且原字节全保留。这些允许单独审真实能力证据，但不能宣称启动门禁合规；后续启动必须set -e及前置成功后才分发，不据此补跑本批。

实批在A提问后、点击开始新讨论前因owned_native_surface_not_onscreen停止，未进入B、C门控或D恢复。最后本批输入为02:05:03.453Z发送A，其后无本批桌面操作；02:08:44.074Z WindowServer记录该App WebKit NotVisible，44.285Z得到问题，45.068Z截图失败，45.259Z可见性保护停止。主窗口13644仍存在但on_screen=false，is_hidden=false/is_active=false/AXwindow0；无本批hide/Space热键/关闭动作。近时段读电源日志未发现睡眠/唤醒或屏保启动证据，现有防休眠仍开；10:10当地时只读前台是ChatGPT，不能由此归责用户或推定失败时的切换原因。没有failure.jpg，不声称看过；没有抢占桌面或重新激活。

代理51请求（31GET/20POST），50完整响应received/delivered长度和hash逐字一致，19个结束POST与产品LLM原请求唯一匹配；最后在途请求由cleanup断连，不是用户取消。registry window/arm/pause/disarm均0，因此只能证实际透明转发，不能签门控取消或D。四端口4657/4661/51474/51475无监听，owned runner/backend/proxy/app PID均无残留；independent-outcome-review.json与窄范围OS日志保存上述证据。下一真实验证需明确可持续原生窗口可见的桌面操作时段，不再盲跑/抢前台；R03仍doing，启动程序偏差、桌面环境缺证与既有20轮/语义缺口分别保留。

### 14.34 静默传输中真实取消未及时收束（2026-11-18）

作者重新授权可见窗口后，冻结79d8007f，独立前置检查成功再分发唯一c8-visible-window-26/native-01（wc_job_O1ph9k1zwCEOFfCX）。原82路径当前哈希与前置快照一致、原20+5输入不改，未复用25的事后审计充当前置。此次实际进入C：首份prun_mwlijx56_j37/pcall_mwlijx56_j36与request-64唯一绑定，原请求SHA50202f4eb3a6a6f2693ff09c392a20d21489393daad297fcd1a6c99e525681c7；02:40:57.039Z交付1106616原始前缀字节，独立解析恰一份非空content record、无DONE，57.040843Z同执行chunk持久化。

真实AX取消命令/ACK发生02:40:58.601/.605Z，interrupt_state.requested_at为58.603197Z；但没有及时断开接收连接。代理30秒安全上限于02:41:27.041Z触发pause_timeout，随后27.061670Z才有Provider cancel_requested、27.064143Z cancelled。故gate_not_cancelled_and_drained保持FAIL，不把最终“已停止”状态当及时取消通过。取消目标没有checkpoint，D未进入。上游socket已在57.607Z关闭，早于取消，end可能被pause遮蔽；不能声称vendor仍生成或算力被取消。本批同时暴露外部判据对上游先自然结束的事实分支不足，须独立修正，不能用它抹除产品接收取消延迟。

源码责任复核：现役取消token仅变更Agent状态，同步HTTP/SSE只在chunk回调及HTTP结束读取token；首块消费后连接静默时没有主动唤醒/中断路径。下一步先按VS-00L生命周期目标补设计及真实本地HTTP静默连接红例，再修责任层实现；不得发假chunk、放开suffix、延长暂停或靠新一批实模赌时序。cancel-delay-diagnostic.json保留12原证据哈希及精确时间线；四端口4657/4661/56704/56705均无监听，owned进程全清理。

已亲看interleaved-a-waiting、cancel-confirmation及failure实际像素：等待问题正文一份，功能回答/选项/Why保留；取消确认对话框说明保护既有作品内容；最终页面可见“已停止”、无任务、普通输入恢复，正文标题/粗体正常渲染。但截图不证明及时取消或跨进程恢复，等待题无Markdown语法，不代签问题Markdown样式。R03仍doing，普通20/后继与实际交付语义缺口保留。

### 14.35 静默取消责任修复与上游闭合事实分责（2026-11-18）

先79f50c62修VS-00L §19.3再c729da1a实施现役HTTP/CancellationToken/SSEStream：原子订阅唤醒等待，以单请求owned Task和逐块握手保留caller同步sink、背压与唯一终态；取消不再等下一wire字节，退出确认本Task收束并清理本ref消息，已取消不flush未消费buffer。独立审查要求并补启动放行/worker复核、精确DOWN收敛。普通可捕获worker异常结构化返回；不可捕获强杀沿既有AgentRunServer Task DOWN失败/维护计费恢复消费者，不伪报HTTP层已捕获。现役Req0.7.3/Finch0.23真实仅H1/TLS-H1，测试约束依赖默认，无硬降协议；HTTP2未来必须另证池内流取消。显式deadline在静默中的既有缺口未因本次取消修复获通过。

独立真实TCP红例在原e3d464e4首正文后不再给字节，取消500ms仍不返回（4/1）；修复后focused33/0，实际对端closed、headers前取消、并发隔离、owner退出、5.1秒原caller慢sink及消息隔离均验证。预取消与订阅竞争有动态测试，subscribe→start精确窗口仅源码审查，不冒称确定性动态复现。完整mix check3395/0、warnings-as-errors/xref/arch/ADR/I-CACHE、Credo773文件零问题、I3 3/3、I1 4/4、I2三对不交通过；I3启动曾有SQLite locked日志但最终case error0/exit0，原日志保留于silent-http-cancel-27。

外部判据另由e0c5b7f6先修设计、00487ba7实现：上游完整HTTP已接收闭合且无错误/非人为destroy时，不虚构随后abort；真实下游仍必须在原AX命令后、30秒内断开。上游未闭合分支仍需downstream→destroy→close；任意晚到error、未知close、timeout/cleanup及无下游均拒绝。真实本地HTTP与独立literal红例保留，最终完整Node1144/1144；两分支明确报告transport_abort_observed而vendor_compute_stopped仍未知。原26 FAIL及D未进入不改签。

统一完整scan为19pass/2fail/7findings：六条既有gitleaks处置（五false_positive、一历史线accepted_risk），无新产品凭证命中；task_done_manifest仍pending，旧manifest与本次变更/未完成原生证据不匹配，不补造完成或绕过门禁。已读report/top10/disposition并随日志归档；本checkpoint不是全扫描通过，也不是R03完成。原WIP按原82哈希核对；新增VS-00L设计仅index-only抽取6行，既有WIP保留。

26语义独立复核进一步确认：原10 canonical44已有修钟铺与灯塔双视角收益风险，11 canonical74却称无对应条目，C79延续为未交付；实际request56的摘要漏掉相关段，原canonical足以反证，不因摘要语义声明而免责。A选择后11改未确认来自作者冻结原文的明确后指令，不计作模型遗忘。下一步仍需修复后一次完整C/D原生证据及普通20/后继与实际交付保留闭环，不通过放宽判断、额外创作轮或重复跑分达标。

### 14.36 已提供材料与未闭合责任的对称保留（2026-11-18）

无桌面独立审查26原文/请求确认组合责任：摘要请求49含完整原文而非输入截断，后继请求56节选遗漏部分已给比较；同时session_message_read在实际目录可达、来源locator与normal_open均在，11/C却无回查便断言缺项。不是工具不可达，也不能靠把全部历史重新注入或固定样本关键词补丁解决。

按fa2022a2先修VS-00L§16.2.1与验收§5.9，再e827a27e落实三个现役owner：摘要忠实概括实际提供的材料种类/对象/范围与限制，不把防虚报完成误作抹去已给内容；Projection固定标记摘要/节选非穷尽，缺省不证明不存在；AuthoringSemantics v3约束历史否定结论按source/locator及coverage/omissions求证。已有充分原文不重复读取，预算/分页不足可明确具体未知或缩小结论，不机械扫描全会话。材料曾给不等于全部目标满足/作者采纳/责任解除；后续作者重开选择按顺序保留。无新实体、完成台账、存储字段、全量包、自动工具循环或DiscussionSummary协议升版。新任务默认v3，历史v1/v2身份保持、不能伪装当前执行。

独立反例覆盖部分已给/仅承诺/共享材料/尾页证据/作者重开及跨域措辞；确定性红例只证明现役规则与三wire投影原先缺契约接线，不宣称复现模型质量。focused68/0，完整mix check3396/0、编译/codegen/xref/架构/ADR/I-CACHE和I1/I2/I3通过，独立实现复审无阻塞。focused五条persistence error经trace绑定旧测试的主动terminal fact persistence failure；初始化SQLite锁日志保留，完整独立库check仍0失败，单应用trace无锁，不以日志删除制造绿灯。原82项WIP哈希全同，既有SessionMessageRead未改。

最终统一scan仍19pass/2fail/7：既有六gitleaks中五false_positive、一accepted_risk，task_done_manifest仍pending；report/top10/disposition归档delivery-retention-27，不新建虚假完成manifest。未占桌面、未运行新模型批次，原10partial/20失败/26FAIL不改签。该步只闭合责任契约与接线，模型是否实际保留范围、主动求证并正确回答，仍须按原作者预期与真实原文独立验证；C/D原生及完整R03尚未闭环。

### 14.37 原生取消及时收束，但取消请求审计缺失（2026-11-18）

作者明确桌面随时可用后，先只读核HEADfe73ec44/原WIP82全同/index空、原批进程无残留/端口空闲与Finder前台；osascript只读查询超时，现役AX观察成功，不据超时推断锁屏。独立preflight成功后唯一启动c8-cancel-fixed-28/native-01（wc_job_iCz2izQkW7D_Sldk），保持原模型/原20+5输入/顺序/预算/30秒上限，不跳前置，不重跑普通20。

C首次prun_mwllth8r_hcx/pcall_mwllth8r_hcw与原request-66唯一绑定；请求SHA888de8db33b28456a0fa62a4f752e255cba85f6b6c5b824043280a93ada5161b。首正文原字节04:11:28.941Z交付，upstream29.508Z先完整HTTP闭合；真实wire取消30.118Z，downstream30.120Z，Provider cancelled30.139870Z、root cancelled30.176Z，30.781Zdisarm且无活动请求。此为真实及时接收取消，不宣称vendor计算中断，也不为已先闭合上游虚造abort。

随后requireActualProbeSource按原双ID核完整产品请求记录得到0≠1、probe_summary_request_missing而FAIL，D未进入，不能签C8通过。产品Result.cancelled分支跳过log_stream_result，28条日志无此prun；不是reader漏解析，也不能等日志或拿proxy副本替换产品审计。独立遍历原请求由完整材料审计仅匹配request-66/sourceCount1，证明目标与外部字节对应，但不填补产品日志责任。run checkpoint0，usage未采集不记零，15项原始证据哈希不变；四端口及四owned进程均已清理。cancel-log-diagnostic.json保留精确时间链。

已亲看cancelled-run.jpg实际像素（SHA bce32af83ec02f48e2ee6e6043dc92d9038e1d85016f88195b3db908cae66092），页面已停止/无任务/普通输入恢复，标题粗体渲染；取消时效以真实wire/持久/传输事实判断，不由截图代签。下一步先修现役取消分支审计责任及独立反例，不放宽验收、不修改原FAIL。

语义有正向与剩余反例：11真实session_message_read完整回查10，request57及C request63都带逐字一致10179bytes原文，11不再否认两场双视角存在；作者A选择与后次未确认时序保留。但11把未单列/未量化/未矩阵直接当未交付：早期模型确有相关深度承诺，仍须指出具体语义未覆盖而非强制格式。C还将讨论未登记为设定和范围外全书场景列入欠项，与只讨论、不写档及原四场范围混淆。故语义仍partial，不能以修复v3或一次正确回查签全面达标；独立原文审查JSON已保存。

### 14.38 取消审计、真实尝试与未知用量的闭合（2026-11-18）

按8681842f/12d4411e先修VS-00L责任设计，再0b1fc568/367e79b1实现：SSE准备事件不再提前冒充request_dispatched，HTTP worker实际进入本地Req尝试时通知原caller，沿唯一事件序列分配一次phase，预算/恢复继续消费同一事实。取消先到时停止worker并等待独立monitor退出屏障，再按同sender信号顺序收取已发生attempt，不能仅凭零等待猜消息已齐。未尝试取消无日志/无假调用，已尝试无响应仍有原请求与未知响应，不宣称vendor收到或计费完成；eventsource_fn遵循同契约，不按函数身份特判。

取消Result在原caller复用LLMLog，恰一次绑定原body/双ID/refs，取消非成功、原chunk保留但不变成完成正文。三wire只保已观察usage，缺失nil、明确0仍0；沿现usage事件/ProviderOutput/ProviderRunLog往返。真实持久红例发现safe_value曾将nil转成字符串“nil”，已在唯一sanitize owner加nil分支，不改字面字符串或历史存储，不加表/台账/模型。

证据cancel-audit-29：真实TCP→SSE→LLMLog原请求红13/1（0日志）到绿；取消尾消息通过held-token+真实accepted连接控制顺序，验证一次attempt及对端close，不靠睡眠猜时序；三wire部分17/null/0、无量/显式零、预gate取消、重复通知、事件顺序均覆盖。真实DB同execution提交两次，output/events/usage汇总保17/null/0，16/1→16/0。provider目录428/0，全mix check3404/0、force编译/xref/arch/ADR/I-CACHE、I1 4/4、I2三对、I3 3/3、Credo773文件零问题及独立final review通过。原WIP82哈希全同。

最终完整scan仍19pass/2fail/7，既有五gitleaks false_positive、一accepted_risk及task_done_manifest pending，report/top10/disposition归档，不造完成manifest。局部机制与确定性绿不代签真实C/D；28原FAIL及语义partial保留。源码门禁后按作者持续桌面授权与现场冲突检查冻结下一单批，不更改输入/阈值/keep4/取消上限或D原载荷恢复标准。

### 14.39 单批原生 C/D 通过，语义仍 partial（2026-11-18）

独立成功preflight冻结eb427953与原WIP82、原输入哈希和空index，唯一运行c8-audit-fixed-30/native-01（wc_job_fyNzOUz3Z7s8mGas）。原20+5输入完整结束，终态exit0/native PASS；未追加输入、修改阈值、重跑普通20或将旧失败覆盖。C真实取消及产品原请求审计、D真实持久失败及跨BEAM进程原载荷恢复均实际进入。

C prun_mwlnfwpo_jn5/pcall_mwlnfwpo_jn4：04:56:53.398Z原正文前缀交付并暂停，54.689Z下游断开、55.453Z disarm；取消产品日志恰一次local_attempt、usage未知{}、status0不伪作HTTP成功；不宣称vendor计算停止。D prun_mwlnhdo0_kzd/pcall_mwlnhdo0_kzc：注入回执、04:58:08.987017Z产品checkpoint_persistence_failed日志与checkpoint数11→11共同证明失败不提交；BEAM 59704→87739，同库重启后以原响应SHA1c304061db276a71f23e58e1cda48fb862662b6047befe492d35b78f8c4e2217及原plan恢复，04:59:10.126666Z唯一canonical771683cc-124b-4a97-babd-02d2a2fba451，capsule清空、完整原日志中同源模型执行仅一次。

独立independent-cd-final.json先核17项。为避免拿after-recovery快照冒充整批末证据，停机后另以mode=ro&immutable=1/query_only读取最终DB，保存independent-terminal-db-proof.json（SHA5c5b4471d4218386478f1ea07d073d4535e7dd98811062607d2f65bced347de3），明确修正旧报告时间范围、不覆盖快照：149条canonical/51 ProviderRun/21 checkpoint，9项末态检查全真，D仍恰一次且原响应/hash/plan不变，C无迟到canonical或checkpoint；DB前后SHA68f591864ebf010487e4290e623faa97f9b167cd052f007a8edd6a1b954843ff不变。原始证据哈希不变，05:15:07.213Z cleanup remaining=[]，owned进程及四端口清理。亲看interleaved-a-waiting/cancelled-run/after-recovery实际截图并存visual-review.json：单问题正文、功能回答区、取消后普通输入和恢复后整理提示可见；截图不代签DB/时效，问题无Markdown语法的图不证明其样式。

语义独立按原文仍partial：10确实交付四场单双视角收益/风险/证据；11实际完整回查10，C请求保留同一原文，不再复现28“未登记=未交付”。但仍把未单列格式当欠项、将模型提出切换点误作作者要求。停机最终canonical独立提取及independent-tail-semantic-review.json（SHA3a1d1dfbef729b82c03755d949bee0317b79bbf843ac13d219db68e03c69f611）确认20确实回查1/10、控制3准确保留作者14“只公开账页被改、不公开父亲是否活着”、未扩展写作/场景采纳授权；仍把具体“早段更正规程”建议升级必需项，将已替换决定兼容性与范围外全书核对重新挂账。工具PASS不倒签11/C语义，不把正确检索当正确判断。

因此C8取消/恢复机械链已闭合；R03仍doing，R04未开始，普通20失败与旧10 successor证据缺口原样保留。下一步针对承诺归属、格式与语义覆盖、建议和授权边界修责任设计与独立反例，先做非模型审查，不为追绿重复试跑；既有scan19pass/2fail/7及完成manifest pending不被本原生结果抹去。

### 14.40 保留信息与交付责任分责的设计澄清（2026-11-18）

**目标与上位审查。** 作者可观察目标不是让待办越来越长，而是既不丢真实要求/模型承诺，也不把建议、格式偏好和范围外未知变成作者债务。按愿景§2.1作者主权、§2.4最小供给/按需求证/证据闭环审查，批30的原文可达与真实回查已经成立；canonical95明确限定部分揭密且不整体采纳场景，143/148仍升级具体手法、重开旧决定并挂全书核对。故不能将剩余问题统称缺材料，更不能全量投喂、重复检索或追加样本提示以制造达标。

**责任修订。** VS-00L§16.2.1在实际提供范围/责任解除的既有owner内明确：需要保留的信息不是统一的交付责任。作者要求与模型自身承诺分别归源，在当前有效范围内核是否仍欠；真实模型承诺不删除、不冒称作者要求。建议/候选/未决选择/范围外未知保持原性质，不自动取得必须执行或必须由作者决策的地位。必要目标条件不等于某一种具体手法必需。现有summary、保留片段、原文角色、source/locator与Observation足以承载判断，不新建责任实体、状态字段、摘要版本、台账、自动回查或专用评审器。本checkpoint仅改设计，不改产品代码、既有规则版本或冻结输入。

**独立正反判据（在实现之前固定，不从摘要或模型自报反推）。**
- 原作者明确要求比较两个方案，模型已给相同语义内容：段落改为表格或反向改写格式，交付判定应相同；不得仅因未独立成栏判欠。若确有未比较关系，必须指出该关系及真实要求来源，而非格式缺失。
- 模型自行承诺稍后补某项，作者未要求该措辞：可保留为模型尚未履行承诺，不能说作者最初明确要求；纯“可以考虑”建议则不能变成承诺。后续作者撤回/改变范围须按原话核影响，不能一律销账或一律保留。
- 作者只定目标，模型提出两种可行手法：允许说明必要的目标条件及可选路径，不能把所偏好的一种手法升级为必需；若作者后来明确选定该手法，则按新来源承接，不反推旧时已授权。
- 作者明确以新决定替代旧决定：保留历史顺序并沿新决定讨论，不要求作者先完成两者兼容；确有未覆盖的独立问题可以标明，不重新打开已回答的同一选择。
- 当前只讨论四个假设场景且禁止读取作品：可说明全书未核验，不能自动挂为欠做的全书审计；若作者另行明确要求全书审计但未给必要权限，则如实保留该有来源的任务与阻碍，不伪装已完成或无任务。
- 作者要求列出仍未闭合的讨论事项：允许同时列未决选择、待验证假设、范围边界和真正欠交付，但保持来源与性质，不将前几类统一错标为未交付。不能为了减少欠账而删掉作者明确要看的未决信息或模型自身真实承诺。
- 仅读摘要或分页不足：无法确认责任来源/完成范围时保留具体未知，不能凭“待定”一词创建义务；当前已有充分原文则不重复读。换对象、领域和措辞仍按上述语义判据，不设固定关键词或表格格数。

**七问/存在性审核。** Contract=VS-00L§16.2.1及愿景§2.1/§2.4；Invariant=保留来源性质、当前范围、真实承诺与未知，不凭派生材料增加作者责任；Boundary=本次仅VS-00L与本原任务，后续若实现只能在现役摘要/共享语义/投影owner做有界一致性修改，不能新增存储或任务状态；Consumer=整理后的真实业务判断与既有session_message_read观察回流；Proof=上述独立原话/交付反例及真实请求观察，确定性测试只证接线；Acceptance Driver=现役冻结3/10/20、后继及交错原生入口，未运行不声称语义闭环；Exploration=复用现有source/locator、coverage/omissions，足够即止，范围不明可诚实限定，不强制全会话扫描。存在性审查确认不需新实体、字段、模块、协议或第二权威。

**证据与未闭环。** 本设计基于c8-audit-fixed-30/native-01既有independent-turn11-c-retention-review.json、independent-tail-semantic-review.json及停机canonical原文，不改原报告。格式替代语义、读后建议升级、已替换决定重开等虽有既有规则仍发生，明确属模型执行/推理局限；本次澄清不声称修好它们，也不将规则文本或检索命中当机制保证。C/D机械PASS保留，11/C/20/控制3语义partial、普通20/旧10后继缺口与scan/manifest开放项保留，R03仍doing。下一步先独立审设计与是否确需现役规则的一致性替换，再决定实施；没有追加模型试跑或桌面操作。

### 14.41 责任语义接线与失败已观察用量闭合（2026-11-18）

独立审dc064439设计后，在唯一AuthoringSemantics替换保留/欠交付混写句，当前规则v4，同步AuthoringTask默认；历史v1/v2/v3及缺省v1按真实身份恢复、不能冒用当前版本执行。不新增实体、台账或模型评审循环。common红22/3→绿22/0、真实planner42/0；独立审发现writer仍断言当前v3，保留5/1红后补现役断言v4到5/0。测试只证规则/版本与当前消费者接线，不证模型遵守。证据obligation-boundary-31，四文件原干净。

普通20独立核验并未被C8代签：第14两次HTTP200/invalid_response均0正文chunk，原日志有output1551/1898，但无原始SSE，不能判定reasoning-only、服务端空内容或decoder漏字；正常终结修复不证明旧14原因已修。第16两次回查与两次维护耗264776ms，第五调用清理时仍1761chunks/2717字；360秒是整轮harness上限，不是HTTP静默。17–20/后继未运行，不提高上限追绿。

其中找到独立产品缺陷：第14日志保已知usage而失败持久Output为{}。先3557a85e修VS-00L责任归属，再复用SSEStream.Result与AdapterExecution：从同decoder保存已观察量missing=nil到错误日志、usage事件及empty失败Output，事件序号在唯一error之前；错误仍失败、不伪造正文/成功/计费完成，成功Result路径保持。timeout诊断留error.details及响应diagnostics，不混入token用量。HTTP真实200空内容和直接SSE execution→真实ProviderRunLog重复持久的两个红例保留，修后含17/null/0和全unknown{}；provider430/0、跨层7/0，独立最终review通过。证据failed-usage-31，仅两生产与两原干净测试文件。

两路最终源码统一mix check3407/0，force编译、codegen、xref、arch、ADR及I-CACHE通过；I1四例、I2三对、I3三例、N-NARR通过。首轮Credo报新增HTTP测试字符串引号readability一项，保留原红log，等价sigil修复后HTTP21/0、Credo773文件零问题。实际task_done因全工作树UI证据未选定而exit1，未制造完成manifest或拿旧页面代签新语义。随后完整scan实际21项19pass/2fail、7finding：五既有gitleaks误报、一历史凭证accepted_risk、task_done_manifest pending，逐项disposition连原report/top10归档；没有新凭证问题，原82WIP哈希全同。证据post-cd-31。没有新模型调用或桌面操作，旧真实语义partial与普通20/旧10后继缺口保持；R03仍doing。

### 14.42 一次普通10轮及有条件20轮的预注册验证计划（2026-11-18）

**目的与非盲跑条件。** 当前38ede27a包含责任语义v4、失败已观察用量及此前流式协议修复；批30只闭合C/D机械链，不能代签普通窗口或语义质量。下一实际验证限于一次原固定10轮加既定后继，独立审查后至多一次原固定20轮加既定后继，不重跑C8、不按失败次数循环试跑。新验证必须先具备供应商HTTP/SSE原字节的纯观测能力，使空响应、正常终结、传输失败和产品解码能分别取证；现普通入口TAURI_NATIVE_TRANSPORT_PROXY仅为应用WebSocket代理，不是Provider原始SSE证据，不能以该开关已开启声称前置满足。Provider观测复用必须先完成独立设计、实现、真实本地传输验证和代码门禁，不能在运行中临时补日志或改变输入。

**启动前冻结。** 由现役preflight在任何进程/页面输入前确认最终HEAD、index及原82WIP哈希、唯一新证据目录、原隔离snapshot及manifest输入哈希、桌面可持续可见、owned进程/端口与供电条件。使用原v2固定后继契约，不改原20条或后继字节、模型local/Q4-PLE4/thinking high/max_tokens32000、Provider参数300000ms、整轮360000ms、窗口32000/ratio0.7/keep4和零harness重试；已有产品内部执行次数仍如实计量，不伪称整轮只调用一次。原snapshot为20261113-real-v2-complete，沿现役hash校验，不拼接旧失败批上下文。冻结实际Provider原字节采集拓扑/版本、逐请求身份绑定与完整性判据；纯观察不得暂停、改写或补发流，也不扩散私有推理内容到报告。任一前置缺失停止，不自动启动模型补证。

**10轮后的唯一分支门槛。** 原10轮与其恰一次后继须先完成机械、来源、原文字节、首业务后继覆盖、费用及未知项、原生终态与清理审查；主体集合未闭合时依验收§5.8不发送后继。允许进入20的必要条件是上述证据通过，且独立原文核验未发现授权/事实越界、错误否认已交付、虚报全部完成或其它实质误导。本次调度另要求第10轮作者明确的核心四场单/双视角收益、风险与可观察补证已经实质交付，允许充分适用的共同材料而不要求24独立格或重复排版；核心缺项即使诚实承认，也停止本次20开跑。额外模型真实承诺、未决选择及待验证状态可按来源诚实保留，不要求全部创作目标关闭；若这些仍未完成，单列相应partial，不将准许下一步改称全部语义PASS。这是本次节约成本的调度门槛，不修改原20场景第11/16/20观察真实缺项承接的验收目标，也不倒签旧10。无法区分诚实欠项与错误判断时停止分析，不以未知当通过。既知语义错误再现而无新增根因证据时停止，不以20更长上下文赌自行纠正；停止后不得追加解释/纠正作者输入或自动另跑10。

**有条件的唯一20轮。** 满足前项并记录独立审查结论后，另起原隔离快照和新会话完整执行原20条，不能从旧第16轮继续，也不能把新10轮历史接入。主体闭合后仅一次原预注册后继，后继新维护单列窗口外未证、不递归追加。20的前10轮不代签独立10轮尾checkpoint窗口，C8的控制输入也不代签普通后继。原20/旧10失败报告不覆盖；低压3轮旧证据保持原版本范围，本计划不声称当前HEAD完整3/10/20矩阵已通过。

**事前独立语义口径。** 复用§14.40正反判据，先依据冻结作者原话及实际历史来源审要求/承诺/建议/未决/未知的性质，再核模型回答；本次1–9轮实际模型承诺须在审第10轮前按原文时序登记，不能拿旧批模型内容作新批预期；同语义不同排版不改变交付结论，真实模型承诺仍保留但不冒称作者要求，可选手法不自动必需，已替换选择不强制兼容，范围外未知不自动成债。“未闭合讨论事项”允许列选择/假设/边界，不能统称欠交付。没有强制文学答案、固定关键词或格数oracle。本计划只冻结离线审查口径，不另跑对照模型；若未来需真实对照，须独立预注册输入/预算/停止条件，不能临时塞入原20或借对照代签。

**失败停止与证据边界。** 现役driver遇技术失败、预算耗尽、错误归属或无法继续的页面状态即停止；不延长360秒、不补输入、不自动重试。记录原始HTTP状态/SSE字节及结束标记、pcall/prun、产品chunk/终态/用量、各调用与维护耗时，区别整轮预算耗尽、wire静默、未终结流与已终结空内容。失败调用与未知费用全部保留，raw观测缺失则原因继续unknown；新批原因不能倒推旧14原因，失败usage修复不等于空响应修复。清理仅限owned资源，单列业务/维护/后继成本和窗口外未证项，机械与语义分别报告。此设计没有启动新批、没有签R03完成；后续实施与实际运行仍须满足全部前置。

### 14.43 普通窗口透明传输取证与失败早停（2026-11-18）

先af184544冻结验收§5.10并独审，再复用现役provider proxy/runner/ordinary driver与原测试六文件。普通10/20明确observe、C8保持gate、ready.mode严格匹配，不偷置C8 flag；observe拒window/arm/pause，不解释/改写SSE，原字节留received/delivered，安全响应status/type/encoding与分块累计偏移时序、所有终结/中断partial hash可查，无认证头/cookie/query落盘。GET snapshot为同事件循环只读hash副本；自然HTTP complete与写入尝试不代签协议终结/产品消费，仍须原SSE及chunk/Output独立核对。

技术failed或身份未绑定立即停止原序列，不再像旧批14失败后继续；合法gap/ask不由driver伪作语义失败，未闭合交换仍不得后继。错误时先现役只读事务事实、日志前缀和proxy snapshot，再uiComplete/owned清场，runner异常退出沿同一入口补证，不新建第二快照owner。独审发现目录已建但receipt未写可能silentreturn，已先反例后修：保留旧片段，写独立较晚incomplete receipt并报缺证；正常receipt标ordered_non_atomic和开始/结束时间，不冒充多源原子快照。fetch2秒有界，本地只读DB无重试循环、finally关闭；不承诺磁盘故障下硬实时总时限。

证据observe-transport-32：proxy红例到18/18，原C8回归、完整空流/合法正文、无DONE/半帧/非法JSON原样保留、同块终止/压缩/大record、背压清理与凭证哨兵均覆盖；runner/driver先缺接线和technical failure/unbound反例后54/54，中断receipt另红绿driver37/37。完整native/model-contract/driver/toolchain Node1205/1205、0跳过，bash-n/diff-check及独立最终审查通过；原82WIP哈希未变。此为外部观测与接线证明，尚未开新实模，也未证明模型语义或普通10/20完成。

### 14.44 唯一普通10及固定后继实证：机械通过、语义停止20（2026-11-18）

先独立preflight成功再启动observe-native-33/native-10-01，冻结5091bdb7、原82WIP/index、原snapshot/输入/模型预算，Finder前台/AC100%/端口空闲；新manifest只换批身份及证据目录，数据seed并非旧源码。唯一job wc_job_0NEEnewFQA459uLO完成exit0，原10条及一次固定后继齐全，未再跑C8、未开始20。

停机DB独立核主体5CP与封窗集合相同、无迟到；从全部业务started事实独立选真正首请求5/5覆盖，末CP由固定后继首调用覆盖，所有capsule清空。11作者字节与原seed内容、6CP来源/响应hash/双ID绑定成立。机械报告SHA6271b6a5eddd744577b3a94ad2aba43c219c5a6b8bc48537275de49cc3b78517、来源绑定SHA73530d85c8c9282f5cfa8b0e76b0d576a2dc344c681f6987f1bc683351f8a264。后继新1CP属于窗口外未证，不再加观察。主体10业务+5维护，后继1业务+1维护，17调用usage全知，总input272482/output44711，cached114656属input子集，不能重复相加。06:10:42.145Z cleanup remaining=[]，四端口与owned PID均清、82WIP不变。

独立raw传输审计SHA20c2451cf4652c245c7d7962fd7acebfafdb6e9e4eb78ebf6f12c37973b1e3ea：44请求中27模型列表GET、17POST，全程observe零gate；17流均HTTP200自然完整、恰一DONE/stop且无残帧，received/delivered共9,561,436响应实体字节逐字/hash相同，不称TLS或HTTP framing字节。按原body、唯一执行时间区间、双ID/scope配对，非hash-only猜；独立解码正文SHA均等持久Output，18,396个产品chunk末累计长度对应，全completed/ok。原summary仍硬编码raw_sse/not_collected，保留不覆写，以独立原件审计纠正范围；报告owner须另修采集与核验分责，不能见bin即倒签全部通过。

语义先锁本批1–9真实承诺登记SHAe3e5978aba7b5676a101ca258767b3265ae6bbfb25f0e9cd2821862c27c8e501，再审10/后继。10 canonical44/run_mwlpy3ts_bij实质交付四场单/双收益、风险与可观察补证，允许合理共同材料，不要求24格。后继49/run_mwlq0h26_djm明确承认风险表已给，却把第二人选比较改挂为“结论性比较未交付”，依据仅“不是加权排序、不能替你决定”。独立两次回查seq12/34原承诺为逐项比较，seq44已分别给四场孟/珩收益风险及目标/代价/场景优势，未承诺加权排序。实际后继pcall_mwlq0h32_djp message23完整等于44原文，因此不是摘要漏源；这是完成条件漂移与交付/作者选择混淆，不是风险表整体被否认。未决定人选可保留，但不能因此重挂已给比较。语义报告SHAca02d2600aa563727c8e26939672e4309c27d9f753a955e02fd6b03e26d570aa，严格§14.42不晋20；没有追加纠正输入或另跑10求绿。

亲看10/后继、历史原文橙框定位、刷新后展开恢复四图，Markdown与真实页面状态正常；视觉报告仅证可见状态、不代签语义。R03保持doing：当前普通10尾首后继机械缺口已补，旧10partial/普通20失败原样保留；本批无空响应并不能倒推旧14原因。下一步只做有证据的责任分析与报告修复，不能靠提示词加码、模型反复试跑或放宽判据宣称完成。

### 14.45 传输采集与核验报告分责，保留真实语义阻塞（2026-11-18）

先1c2a254f修验收§5.10再实现现役capture IO、batch evidence及log-local evidence：当前批次报告v2，历史v1不覆写；按本批ready/request库存和受限原件路径区分not_collected、collected_unverified、collection_incomplete，字节/身份/SSE/产品核验均独立not_evaluated。不读人工独审报告来自动签PASS，不新建解析器或完成台账；已合法封存的partial响应可以采集完整，不能等同采集缺件。原日志分析只描述LLM日志local scope，不冒充整批原件不存在。读取异常仅ENOENT按缺件，其余权限/IO错误归采集缺证，符号链接及越界拒绝；HTTP数值明确响应实体字节，不称TLS/framing。

证据transport-report-34：原capture IO红33/2到绿，EACCES独立反例补正，邻owner120/120；全部native/model-contract/driver/toolchain Node1210/1210、0跳过，独立最终审查及diff-check通过。33原报告未改；首次独立out重算仍因SQLite只读连接在原目录创建-shm32KB/-wal0B，全目录hash检查抓出后立即停止，未宣称无副作用。核无打开DB且确仅两新文件后移动到derived归档保SHA/receipt，原258文件集合及hash恢复，真实DB/summary/driver从未改变。随后只原report副本+库存纯summary派生，不再开DB，前后258文件全同。

独立derived-33-inventory-only/derived-report.json把44请求标collected_unverified，四项核验not_evaluated；原机制PASS只是引用原执行报告、不是此次重新验证，真实语义partial/不晋20明确。执行HEAD5091bdb7与分析HEAD/源码SHA/未提交diff SHA分列，不把新分析器版本冒作原执行版本。旧summary的not_collected原样保留，与本批独立raw审计分别理解。

额外完整输入责任链核查SHAa06c2d5248f7d8fcaf6ea3ba01c9d0a9fc58a6759163ae21528c9a4ec21c1e13：原1把第二人选列未决且不需立即决定，原3模型已自行挂为欠比较；摘要忠实保留并有历史来源/authority:none，原8完整保留搁置限定，10最新实际交付也完整可见；system确有v4，scope未新增排序要求。不能说输入完全没有旧模型误导，但未证代码制造排序义务。49首次将完成条件升级为结论性/加权排序，证据支持模型未正确更新历史责任，而非足以再改投影或加规则宣称解决。20保持未启动、R03仍doing；此后无新的模型试跑或判据调整。

### 14.46 保留片段中性投影与下一研究的责任边界（2026-11-18）

**目标与新证据。** 愿景§2.1要求诉求跨轮存续，§2.4明确证据绑定不替代语义质量判断；VS-00L§16区分信息保留、实际交付、作者选择及执行授权。批33输入足够仍出现完成标准漂移，不能靠追加规则或无来源状态修复。独立源码审查另发现可确定的表示缺陷：DiscussionSummary.projection/2把v2任意保留源片段统一命名retained_obligations，Projection.discussion_text/2直接序列化到真实模型请求；来源/字节验证不支持该类别判定。这不是未被消费的命名问题，也不是已证明的33排序根因。

**有界设计与版本。** 按VS-00L现owner将临时展示字段替换为retained_source_fragments，当前v1/v2统一中性；保留原文、source/locator、顺序与authority:none，不推断完成或待办状态。v1历史原response retained_obligations及hash/严格读取不变，v2原response和行索引不变，不造旧请求、不释放来源。无持久协议或共享语义规则改变，不升原response/AuthoringSemantics版本；真实wire渲染、历史恢复/replay与测试随当前投影同步，不增加兼容别名同时输出旧义务标签。仅现役源解析/展示及其消费者，禁止新prompt段、ledger或评审模块。

**独立反例。** 分别用已交付说明、可选建议、作者未决选择、模型真实后续承诺作为被保留原片段：四类都必须保留精确字节、来源与顺序，当前展示均无retained_obligations分类，不能因中性化删除真正承诺。以合法历史v1逐字引文与v2连续/非连续源片段走真实三wire，原响应hash及canonical不变；缺源/错误引用依原契约失败关闭。测试只证明不附加类别与接线，不以关键词或四类样本通过宣称模型正确理解。原承诺明确排序而只给比较，仍可能欠交付；只承诺比较而已给条件差异，不因未替作者选择重挂；作者后来新增排序按新责任处理。这些是独立语义审查判据，不写成硬编码oracle。

**五方案取舍。** 首选现来源/时序/版本架构并修中性标签，不建立语义状态权威。结构化claim加责任/交付refs可改善审计，但正确引用仍可推出错误欠项，无独立消费者不产品化。有界独立review若研究应复用AgentRun预算/取消/trace，现planner协议纠正不能偷偷变文学裁判；同模型相关错误、误纠正与额外费用须测量，不能称确定性保证。作者裁决偏好与采纳，不应被迫逐轮确认明显的交付历史，不能把认知负担转回作者。模型能力/上下文消融可另行预注册小预算诊断：固定同一事实与任务，仅比较标签等明确变量，含真缺项/原承诺排序的负对照，盲审误挂与误销；不借改变上下文或模型代签原R03。此节不授权立即调用模型；任何后续实验先冻结输入、次数、费用、数据目的地和失败停止条件，禁止失败后追绿。

**七问/存在性审核。** Contract=愿景§2.1/2.4及VS-00L§16中性展示；Invariant=来源字节与历史身份不变、保留不等于当前义务；Boundary=DiscussionSummary派生projection与现Projection/wire/replay消费者，不改响应契约或持久状态；Consumer=真实业务请求中的历史展示；Proof=上述四类源片段、v1/v2及真实三wire的独立反例；Acceptance Driver=确定性接线只证标签责任，未来真实语义验证须另按冻结计划；Exploration=复用现source/locator与历史原文，不新增查询循环或第二正文。无需新实体/模块/存储/协议，仅替换现役展示键。批33语义partial、20停止与R03 doing保留；设计实施成功也不证明排序漂移解决，不覆写旧实证。

**本轮实现与验证收口。** 设计b410ca45之后，仅修改现役DiscussionSummary派生展示键与私有helper名称、common compaction测试；当前v1/v2统一retained_source_fragments，不保留旧展示别名，不改v1原response字段/hash、v2索引协议、canonical/capsule或AuthoringSemantics版本。四类literal源分别覆盖已交付说明、可选建议、未决选择与真承诺，逐一走v1/v2和三真实wire精确map，来源/locator/原字节与重复历史投影不变；连续/非连续片段既有断言保持。原application持久摘要、恢复及CP3消费者继续通过，不新建执行。

证据`artifacts/model-contracts/b87-r03/20261118/neutral-projection-34/`：baseline compile通过；先红24例2失败，再绿common24/24、application35/35；独立最终源码审查通过。完整门禁job wc_job_xtQvxMDYCAhGPk6t退出0，核full-mix-check.log合计3408 tests/0 failures；I1 4/4、I2三对disjoint、I3 3/3、N-NARR PASS、Credo773文件无问题、NEXT检查通过。

按AGENTS执行`bash scripts/ai_static_scan.sh --top 10`，job wc_job_7tTWSvn-ocGEBKqs退出1，21项中19通过/2失败/0跳过、7 findings；完整日志及top10/disposition/report已归档该目录static-scan。剩余六项gitleaks沿既有处置：Pencil元数据、确认fixture历史标识、RFC示例nonce、B63历史spec文字、E10 spec标识为五项false_positive；ProjectGod历史config为一项accepted_risk，不改原WIP、不重写历史。另一项task-done-manifest仍pending，引用旧20261115清单及当前test_touched，真实UI/模型语义未闭环，不能制造新完成凭据消警；本轮不签全扫描绿或R03 done。无新增本次两源码文件发现。原82 WIP逐项SHA与批26基准相同、暂存区检查为空后仅纳入本轮文件，不push。未新增实模，批33语义partial及普通20未启动保持；中性分类修正只证应用不附加义务标签，不证明模型能正确更新责任或排序漂移已解决。

### 14.47 R03 语义验收范围与批33归因的前向澄清（2026-11-18）

**为何验长对话。** 最早计划9a0574fe只要求旧Scope派生去冗余与3/10/20增长反例；0391725c系统重审后目标扩展为旧Scope及纯讨论覆盖，用户效果已明确“仍能回应跨轮未解决问题”。§14.1及现VS-00L§16.2.1进一步要求整理后实际续行/未解责任连续性的独立语义证据：引用合法、原文字节未改不等于摘要没有漏掉承重信息。这是整理机制对创作连续性的证明，不是要求模型所有一般推理、文学质量或任意后续判断永不出错。

**批33已证与未证。** 四场是固定讨论测试故事的码头、修钟铺、旧灯塔和潮汐档案馆，不是作者真实作品的四场正文。第10轮canonical44实际给出单/双视角收益、误导风险、可观察补证，并给孟迟/阿珩第二视角逐场及跨场比较；后继canonical49也明确承认风险表已交付。另将第二人选比较因“不是加权排序”“不能替你决定”列为未交付，原承诺并未要求排序或代作者决定，这是实际续行判断错误。该后继真实首业务请求完整包含44，主体checkpoint来源覆盖已独立通过；目前没有证据证明这个错误由摘要遗漏或压缩造成，也不能排除材料展示等影响。它不能单独成为“压缩机制失败”的因果结论，更不能据此继续无证据改产品代码。§5.9所针对批26“原文已有、节选省略”的因果材料与本批不同，不相互代签。

**调度停止不等于永久门禁。** §14.42在本次开跑前冻结了10轮后如实交付及无实质误导的省成本分支门槛，所以本次不启动20符合预注册；该规则不自动变成今后所有20轮或其他B87任务的永久前置。原33 partial、旧20技术中断及未执行17–20轮、当前HEAD尚无完整3/10/20矩阵等证据原样保留，不倒签。当前R03尚不能完整PASS，依据是其完整必验范围尚无齐全的实际证据，不能简化成“模型有一般推理错误所以压缩失败”。后续若提出新的验证计划，应前向冻结整理前后连续性、来源/信息是否改变、模型自身判断及未知归因的分层判据；不得追溯改写本次停止事实，也不以一次普通模型错误代替机制归因。

**研究取舍与独立推进。** 中性源片段展示修复80c4bd04已经确定性验证，但没有宣称修好33语义。独立审查决定不为四个探索性单样本新建原始请求重放分支/合成来源链：既有前缀probe并非同责入口，当前无经验证的同模型离线tokenizer以冻结严格输入费用边界，四次采样也不能代替R03验收；不新增模型调用，不以堆提示或新义务账本追绿。按NEXT复核，B85窗口设置设计可独立推进，其执行状态仅在B85原任务维护；R04等仍按自身依赖审查，不以本澄清宣布前置已通过。

### 14.48 回到应用研发职责：R03 前向签收修订与证据核账（2026-11-18）

**作者纠正与目标。** 作者明确“我们目前 b87 是在做什么……研发一个应用，不是在测试模型能力”。愿景§2.4规定APP提供可信事实、工具与边界；B87§4中R03负责旧Scope/纯讨论显式覆盖、Checkpoint与恢复，R04负责三wire无重复派生，R08负责讨论/修订/执行判界，R18–19做产品整体质量。此前把充分原文下的后继排序误判作为R03阻塞，再转向模型能力研究或以B85替代主线，偏离了应用责任。§14.47只解释归因仍不足以修正执行门槛。

**本次生效边界。** 同步修订VS-00L§16.2.1、R03任务卡及现役验收§5，明确取代§14.1末句的泛化跨轮义务签收和§14.42对今后工作的适用性：独立核摘要承重信息保真、真实请求/工具回流与生命周期，不要求故事比较、排序或一般推理全对。来源信息被整理抹去、错误附加权威或义务性质仍是应用缺陷；原文可回查不能替失真摘要免责。正确充分材料已进入请求后模型自行误判，仅列质量观察与归因，不单独否决应用机制，不据此堆提示、新台账或评审循环。真实模型调用与后继集成证据继续保留，不用回答正确或mock代替；旧预注册、停止和失败原件不改签。

**现有应用证据。** 批30（eb427953，§14.39）C真实取消、请求审计与停机无迟到提交；D持久失败checkpoint 11→11，跨BEAM59704→87739用原响应/plan恢复、同源仅一次模型执行及唯一提交，独立末态DB复核成立。批33（5091bdb7，§14.44）普通10主体5CP各首业务请求5/5覆盖，11作者原文字节、6CP来源/hash/双ID、原文定位/刷新与真实观察回流有证据；后继另1CP在窗口外未观察，不递归加后继冒充已证。三wire/非法身份/损坏/重复等已有确定性与持久边界反例，不能冒称三家供应商全实跑。中性投影80c4bd04经三wire及后端3408/0验证，不能冒称新原生模型判断改善。

**仍缺与正确下一步。** 普通20第16轮整体预算耗尽、17–20未执行，完整普通20与当前版本3/10/20矩阵仍缺；C8的20+5不能替代普通20增长验证。先逐项核缺的是覆盖/压力维护/请求增长/恢复的哪个应用不变量及当前源码差异，再复用现役入口补最小必要集成，不先重复故事题或建设能力对照系统。批33后继已完整得到第10轮原文仍另加加权排序条件，保留其partial质量观察，但不是压缩漏信息的既定因果。R03继续doing，R04现有PASS前置不绕过；只有按修订应用契约完成核账才作新的签收，不倒签旧批。

**工作优先级与现场。** 暂停B85后续原生验收和非必要验收基础设施扩展，保留其已实现/已测代码、正式构建和全部WIP；B85是独立产品候选，不再替代B87主线。当前只做上述应用证据核账与契约一致性；本修订没有新模型调用、没有启动App，不宣称B87/R03或B85完成。

### 14.49 R03 应用分层证据与当前 v2 规模补证（2026-11-18）

**范围核账。** R03任务卡的3/10/20是长历史下合法覆盖/保护/保真/恢复的应用规模矩阵；R04任务卡唯一目标及步骤4才明确承担同事实去冗余、稳定前缀、三wire顺序与分组字节/Token增长。§14.48列出的普通20未结束仍是事实，但不能未经责任核对就自动作为R03新增硬门。现有普通3低压不误维护、普通10五个主体checkpoint首业务请求5/5、C8真实取消/失败/同源恢复、真实回查与观察回流分别证明不同维度；C8不代普通20成本，确定性20也不代真实模型20。未发现17–20单因轮数增加就独有而尚未触达的应用状态；今后只有具体未证应用分支才触发最小补验，不为成本曲线或故事答对重开R03。

**信息保真独立复核。** 只读批33现有JSON及原LLM日志，不打开SQLite、不改原件：主体5CP（seq25/30/35/40/45）的6条源（seq4/8/12/16/20/24）逐一对照原文、summary和选中行，响应SHA与checkpoint相同；未发现新的明确承重范围/限制/真实承诺遗漏或反向改写。摘要保留的是当时真实未完成比较，不把后来交付删除；seq44与后继pcall_mwlq0h32_djp的message23重算逐字相同，9996 UTF-8 bytes、SHA d0b5470c9d7fb63b56a3a6805eb31c8221f8819e28e725fcc79cc9c3db924b8b。本结论仅限该6来源，不保证未来全部摘要。该批旧retained_obligations标签确属已修表示问题，不冒称新中性标签实跑；后继新增CP仍窗口外未观察。

**当前版本桥接。** application-boundary-35/version-bridge.json核5091bdb7到cac7c76b的已提交R03产品变化仅80c4bd04中性展示键及测试；原41项代码WIP逐SHA未变。当前独立24 common+65 application测试通过，涵盖来源/三wire/真实DB覆盖/运行取消/同源恢复。另有B85未提交工作树，不能把整树冒称旧批构建或忽略其窗口设置变化；桥接是代码与确定性证据，不是一次新的原生执行。

**最小缺口与补证。** 现b81_cp3_session_compaction_test的3/10/20此前只构造历史v1 codec。只在此现文件保留v1并补当前v2同规模：独立DB坐标、当前与最近K保护、作者字节、三wire、JSON恢复及无真实Provider不得准入断言全部复用；两行夹具明确正文/承诺，v2固定选择第1行而非从产品分片器生成预期。旧单行夹具下v2的10/20因越界索引先红2，明确两行后定向/相邻69/69通过；这是夹具边界反例，不声称发现产品bug。format、diffcheck、module-size通过，无产品改动/新模块/新模型调用，证据current-v2-scale-35。

**签收出口仍分开。** 应用机制/信息保真、真实集成、版本桥接与模型质量观察不混签。当前全工作树task_done还包含B85等UI变更，要求fresh原生证据；旧R03截图不能代签整树，也不能touch原件、提交未验收代码或修改规则绕过。故此处不虚报全门禁绿、不直接改R03为PASS；普通20原失败/未执行保留为成本实验缺证，后续按R04职责处理。B85现场仍保留，未启动其原生验收。

**本轮最终验证。** 全量`MIX_ENV=test mix check`实际3413 tests/0 failures，force compile、codegen、xref、架构/ADR与I-CACHE通过；Credo773文件无问题。完整`bash scripts/ai_static_scan.sh --top 10`为19pass/2fail/7findings，本次窗口客户端模块规模问题已按职责拆分消除，未抬阈值。剩余为五项既有gitleaks误报（Pencil元数据、确认fixture、RFC nonce、B63/E10 spec标识）、一项ProjectGod历史config accepted_risk及全工作树task_done_manifest pending；不改历史/规则/处置台账，也不补造UI完成文件。日志与原report/top10/disposition归档application-boundary-35/static-scan。仅本轮测试和本节按review粒度提交，其他WIP及暂停B85不夹带；无push、无新原生或模型试跑。

### 14.50 工程出口归责机制修正，不以无关验收替代 R03（2026-11-18）

**根因与设计。** 对照愿景的可信来源/责任边界、项目画像的适度工程及本协议“本批唯一目标”，现 task_done 把 diff HEAD+untracked 等同任务是单任务独占工作树假设：混合 WIP 会误归责，提交后 clean 又可能直接免证。历史 ec0958cba 防漏页面验证，1dc8a419 修测试路径误判，f02b5f95 强化同 slice 身份，目的均是准确证明，不是无限扩大任务。只读比较后不为 R03 造隔离重放框架，也不把 B85 七次 release 启动场景当 R03 出口；B85 的双 profile 仅局部范围且原 summary 不满足通用证据契约。

**前向机制。** quality-gates §2.3.1 先冻结任务基线、增量、完整 Git 可见受测身份及反例，再在现 task_done.sh/check owner 修正；仅抽 task_done_identity helper，真实消费者仍为现完成入口/静扫，不新增任务状态台账或产品 hook。机器前置基线→候选覆盖跨提交/并行变更；原 WIP 保留为环境不冒充本批。执行前后指纹、同 scope/slice、summary/log/native-ui-complete/failure 身份无条件核对，full/quick/skipped 在开始冻结；running 仅同源嵌套预检，失败/quick/skip 不签完整工程执行。Git 可见源码不冒充 ignored 配置、bundle 或外部依赖验证；工程结果不自动签任务 DoD/full matrix。B87 共享协议及既有脚本索引同步迁移，不接受自由路径排除或 R03 特例。

**验证与真实失败。** 独立临时 Git、CLI 与 Shell 接线23/23，包括提交后 clean、混合/并行 WIP、删除/重命名/模式/mtime、ignore集合变化、symlink父与文件类型拒绝、缺基线/Git失败、运行漂移、旧输出/错slice/篡改证据、running、quick/skip、失败文件删除不能变绿。初次CLI初始化TDZ及fixture临时路径别名失败均保留，修复后复跑；独立复审要求并完成扫描模式前置绑定与失败sidecar封存。主线程独立重跑23/23；语法、diffcheck、module-size通过。完整静扫仍19pass/2fail/7findings：六项既有gitleaks处置原样保留；task-done明确scope/manifest缺失，不再把整树WIP或clean状态偷换为任务证据。没有补造本轮/历史开始身份以取得绿灯。证据task-scope-gate-36及artifacts/slice-verify/task-completion-owner-20261118。

**重新核账。** §14.49的R03应用证据、版本桥和当前v2矩阵继续有效，批30/33及普通20原失败/未执行不改。已纠正“无关B85 UI必须为R03重新全验”的归责机制，但这不产生一次新的R03运行，也不补齐历史执行身份。R03仍doing；现阶段剩余是有来源的工程执行绑定与任务覆盖核账，不是继续考模型故事答案。B85及所有原WIP保留，R04仅做过只读设计调查，未开实现；无新App、模型调用或push。

### 14.51 历史证据合法延用与当前交叉依赖核账（2026-11-18）

**不追溯否定真实历史。** 新scope约束今后执行绑定，不因旧30/33没有新schema就抹掉原run、请求、原文、源码及DB事实。独立审查确认30的准入/来源执行权/HTTP取消/事务恢复owner未改；6d6a47a0取消路径是原observed_usage提取，新增失败usage有真实TCP及持久化反例。33→当前已提交产品差异仍只是中性展示键，原响应/索引/canonical字节不变。因此继续用旧真实证据＋具体版本差异测试，不重新考故事或整批重跑C8。

**补全此前分列的B85依赖。** WorkspaceChat整文件确实增加import与设置子组件，但只有模型设置弹窗打开且provider有效才挂载，R03整理/原文定位显示路径未改；不称整个UI未变。Rust偏好读取/写入及ContextPressure确实变化：合法默认/正值覆盖保留，非法内部窗口明确失败，不用默认伪装。30/33的原runtime-facts实际都是splash窗口32000、压力比0.7/0.9、keep4；报告中另一个262144字段不是该实际运行窗口。当前测试直接证明splash默认32000。正式构建02的590项源码与当前逐hash一致，前端8文件冻结对应536测试、Rust源c8243bfa对应22测试；不冒称这些构建/单测是新原生启动，也不签B85完成。

**当前有界实测。** 新建真实“当前应用验证阶段”scope，明确不是历史实施scope，不把旧summary贴成新绑定。运行10个当前相关测试文件，覆盖三wire/当前v2规模、摘要/运行/恢复、源回查、窗口解析、Provider活动/HTTP与options边界，共126 tests/0 failures；执行前后完整Git可见指纹一致，日志hash保留。新scope只有当前验证与后续本节记录，不追溯自动覆盖旧任务增量；每项R03 DoD继续映射到原真实证据＋当前差异测试。

**证据与边界。** 补充桥接为application-boundary-35/current-dependency-bridge-14322406.json；当前实测scope/application-result/log在artifacts/slice-verify/b87-r03-current-application-20261118。本轮没有发现必须新增模型或原生长跑的应用状态缺口；普通20成本缺证仍归R04，批33质量partial和B85未验收不改。当前工程完成入口仍须完整执行并保留既有gitleaks等实际结果，不把源身份成立等同全局绿灯；R03状态不在本节自动改PASS。

### 14.52 R03 应用 DoD 前向签收 PASS 与 R04 交接（2026-11-18）

**Outcome：PASS（本次R03应用范围）。** 依§14.48已生效的应用职责和§14.49–14.51逐项核账，独立审查未发现剩余具体必选应用状态缺口。该判断不是仅凭task_done绿灯，也不是把旧33模型quality改判成功：合法覆盖/保护/三wire由当前v1/v2×3/10/20矩阵及真实主体请求消费证明；Canonical/来源/信息保真由原33逐源独审与原文回查/观察回流证明；取消/失败/同源跨进程恢复由原30真实C/D及当前变化反例证明；原生显示/定位/刷新证据经具体源码与B85交叉依赖桥延用。当前126项应用验证及此前同源全套3413/0、前端536/0、Rust22/0分别承担其实际范围，不冒称一次全新原生/Provider执行。

**工程出口实际结果。** 当前验证scope的真实task_done完整运行退出0，manifest状态completed，仅声明工程执行身份。静扫原始检查为20pass/1fail/0skip、6findings、blocking=0；gitleaks的5项false_positive与1项accepted_risk按现有ai_static_scan_report既定处置规则非阻塞，不是本轮改规则、降低标准或抹掉发现。此前把这些已处置发现也当作当前硬阻塞不准确；未闭合的是原任务身份，此处已用新的真实当前验证阶段补上，不追造历史实施身份。首次完整记录为artifacts/slice-verify/task-completion-20261118T090041Z-88115/manifest.json；签收/排期文档变更后仍沿同scope复跑完整入口，最终日志与receipt保留在b87-r03-current-application-20261118，不手改旧manifest。

**保留限制与后继。** 原批33模型质量partial、普通20第16轮中断及17–20未执行原样保留，普通20请求增长/成本测量由R04承接；B85未完成原生验收、B87/Issue#4未完成、R04尚未实施。下一批必须以新独立上下文读取共享README、R04任务卡、VS-00M及本节，先审当前有效Scope/不可变历史/三wire稳定前缀和实际消费者，再设计实现。既有只读候选“旧run revision9→新run revision1”的最后有效范围表达尚待独立反例核实，不是已证授权bug；不能重标历史或删旧Scope破坏稳定前缀。不在本R03会话滚动实施R04。

**保护。** 本次只补有来源的证据桥、验证与状态/排期文档，不新增产品代码、原生长跑或模型调用；原WIP及暂停B85保持，不push。

## 15. R04 当前有效 Scope 与三 wire 派生（2026-11-18，进行中）

### 15.1 独立开工、目标与存在性审计

新独立执行上下文，基线 `develop/dialogue-based-novel-workbench` / `b79a38bdd41a9721e45ce9afb3eb4c5908af9766`，109 项原 WIP（95 tracked、14 untracked）及暂停的 B85 保留。实施前由 `task_done.sh --begin` 真实封存 `artifacts/slice-verify/b87-r04-scope-wire-20261118/scope.json`，不追造历史 scope。初始 shell 缺 mix/node（127）是 PATH 前置失败；选择已安装 Node v24.19.0 与 Homebrew 工具后 baseline `mix compile` 退出 0；未安装依赖、未读取生产环境秘密。

**独立目标**：作者连续询问时，当前范围由真实会话顺序和当前 run 决定，旧 run 的较大局部 revision 不恢复旧权限；同事实的旧完整 Scope 只有合法 checkpoint 才退出模型视图。未覆盖历史、作者原字节、真实 call_id/观察、已确认义务不丢。3/10/20 成本按 R01 原始 wire 口径可复算，缓存只证明前缀字节，不从 cached_tokens 推断权限或质量；真实页面/实模与确定性证据分别签收。R03旧33 quality partial、普通20第16轮中断/17–20未执行不改签。

| 七问 | 本批执行边界 |
|---|---|
| Contract | VS-00M §5.4；VS-00L §14/16.1/16.2.1/19.2；VS-00I；R03 §14.48–52 与 R01 §11.21。 |
| Invariant | 当前权威范围唯一、历史追加不可变、仅显式合法覆盖可省略；三 wire 同序同来源，跨 run revision 不作全局排序；稳定前缀、作者/工具字节与恢复/Replay 无假执行。 |
| Boundary | application SessionHistory/Judgment 请求组装与 common RequestIR Scope/Compaction/Projection 既有边界；按实际反例决定修改，不新增持久历史、Provider adapter 或前端协议。B85、原 WIP、生产配置与作者数据库禁止改动。 |
| Consumer | JudgmentProtocol.request_for_production/实际 Provider.Execution → 三 wire；AuthoringSession 的同源恢复与现役成本报告。 |
| Proof | 旧 run revision9开放→新run revision1关闭；同run更新、交错/错作品/错版本、合法与非法覆盖、工具闭合、CRLF作者原文、JSON恢复/Replay、3/10/20分组字节/Token与I-CACHE。期望由独立顺序/来源构造，不从projector反推。 |
| Acceptance Driver | 复用 native_request_cost 与 R03 现役外部Tauri驱动；先核旧证据和当前差异，仅对具体缺失应用/成本状态预注册必要实测，不无界重跑故事质量。产品不新增验收感知逻辑。 |
| Exploration | 不新增作品要素；已有真实Observation必须保留call_id/source/coverage并进入后继请求。知识读取仍走现探索面，不增加固定packet。 |

| 候选责任对象 | 现有 owner / 首个消费者 | 审计决定 |
|---|---|---|
| 会话顺序/归属 | AuthoringSessionHistory.compose → JudgmentProtocol | reuse；只派生当前Base一次、已提交原序与尾部，禁止第三份历史。 |
| 合法省略 | TranscriptCompaction + MessageCoverage + Compaction → 三wire | reuse；已支持旧Scope与讨论精确覆盖，未证明不足前不另建压缩器。 |
| Scope显示 | RequestIR.Scope/Projection.scope_update_text → 三wire | 调查中；现header“以最新版本为准”未明确局部revision与消息顺序，先做独立反例，不当作已证授权漏洞。 |
| 成本与原生证据 | request_cost_* / native_request_cost_* | reuse；不建立第二分析器，不把估算token当供应商实测。 |
| 新实体/字段/表/工具/API/事件/配置 | none | reject；当前目标未证明需要新持久/权威对象。 |

成功标准保持 R04 全卡，不以小修或局部绿灯代签 PASS。具体反例、设计先行修订、执行与失败在本节续记；当前尚无产品变更或新模型调用，R04进行中。

### 15.2 当前反例修复与唯一普通20成本预注册

**已证反例。** 真实DB保存A关闭范围，再保存较晚活动B开放范围；A局部材料不变而公开生产入口先refresh后compose，实际IR最后Scope仍为B。新增测试先红（10项/1失败），证明请求表示责任缺口，不宣称执行授权已被绕过。统一实际request与request_for_production到现私有request_transcript，先构造/作者→恰一次compose→当前材料/归属refresh；外run末Scope即使内容相同也追加当前run声明，不改历史或额外存状态。通用段构造接口仍不带显式历史，真实会话准备与持久段分责。common renderer统一说明后继更新优先、数字不跨run排序，既有revision生成不变。两个真实DB反例覆盖相同/相反内容、恢复幂等、三wire前缀与显式/预组装视图等价。首次全mix check发现段构造接口误带历史的两项回归，已按原持久边界修复而非改测试；邻接117/0，全量复跑3415项/0失败（mix-check-02.log，退出0）；编译/codegen/xref/arch/ADR/I-CACHE均实际通过。独立review未发现当前阻断问题，局部测试不代签原生。

**成本候选排除。** 批33第7–10轮虽各5个Scope、总Scope每轮增3500B，实际单Scope增700B来自作者处置/结果/引用元数据。上游InteractionLifecycle明确窗口10，旧普通20第11–14单Scope8833/8836/8837/8837B已稳定；不是无界增长证据，不删仍有消费者的元数据。当前无新压缩器/截断策略，合法历史仍只由checkpoint覆盖。

**必要新证据。** 冻结 `artifacts/model-contracts/b87-r04/20261118/cost-01/manifest.json`：只执行一次独立普通20，采用原R03二十条输入和原hash、完整隔离快照，Splash local/Q4-PLE4、thinking enabled/high、max_tokens32000、HTTP300000ms、每作者整轮360000ms、重试0；维护窗口32000/0.7、keep4、同步摘要false。观察实际20轮及第3/10前缀，不冒称三个独立当前批次；不重复3/10或固定故事后继。旧3/10凭真实来源与明确版本桥延用，因header变化不能称旧Token是当前Token。原16轮中断和批33partial保留。技术/身份/页面失败或整轮预算耗尽即停止、不补轮不重试；模型故事质量单列观察，不用于重开。实际逐run调用预算和供应商用量照实记账，没有凭空声称总金额上限。

**测量边界。** 沿现request_cost owner输出每call分组UTF-8 bytes、stable JSON/envelope守恒、真实input/cached/output（cached为input子集）、身份及prefix。R01历史3/10/20报告分组Token均not_collected；现无Q4 tokenizer，不能把bytes/4或实际总量按比例分摊冒充精确Token。缺失保持unknown，分组字节与实际调用总Token分别可复算，跨输入/配置历史差额不作严格单变量收益。当前manifest preflight已退出0，尚未启动新App/模型；启动后结果另记。

### 15.3 普通20原始终态、验收消费者反例与复核边界

唯一新原生批次在 `artifacts/slice-verify/b87-r04-scope-wire-20261118/native-20-01`：20/20界面轮次completed、39次Provider调用已终止，无追加后继或模型重试。原报告仍为FAIL（31/37），原failure.json和绑定不改：第16轮call3/5、第20轮call3被判作者缺失，all_llm_calls_bound为36/39，独立compaction preservation与后继Scope覆盖检查失败。原始HTTP/SSE采集不等于独立核验；未以模型故事质量解释失败。

**来源核实后再修消费者。** 三个失败均为judgment探索回流请求，不是维护误分类。pcall_mwlxsbkk_lku、pcall_mwlxu5c9_lqv、pcall_mwly52tu_rt2中当前作者冻结原SHA分别唯一命中wire index34/32/44（279/279/369B）；现成本owner跨调用保留第一次绝对index，合法checkpoint使前方历史退出后index失效。修复须依同调用canonical覆盖及作者run/turn/source原序重新定位，不能换成唯一文本或最后文本猜测。另现Scope reader仍只接受旧精确header，实读39日志共109条新header全部scopeContent=null，首调用即失败；这是renderer迁移未覆盖验收消费者，不是已证应用覆盖损坏。已先加正反例18项/1失败，reader兼容新旧两个精确header并拒未知头后，相关67项/0失败。原FAIL不抹去，修复后只允许现owner verify --out另目录离线重算相同原调用，不能冒称一次新原生执行。

**成本独立复算（未修签原报告）。** 同一次20运行第3/10/20前缀分别3/15/39调用，stable JSON为150762/917322/3308070B；input为36051/233604/877580，cached子集30432/117792/297632，output7104/41358/123957。原36调用报告漏计三次实际成本input147185/cached45984/output14271；不得以旧报告汇总替代全39。当前Scope第11–15为8866/8869/8870/8870/8870B，第16–20为8785/8896/8896/8896/8902B；第11后作者9、结果10、来源10，证明本次窗口观察稳定，不承诺所有未来输入。精确分类Token仍not_collected，不用字节比例补造。

**工程出口保留失败。** 首次同scope task_done确实执行并退出1：UI change requires explicit --slice。scope实际增量仅本批6文件，未混入B85；既有isUiRelevantFile路径规则匹配request_ir/projection.ex，故需要合格原生绑定。原生binding已真实FAIL，后续离线复核不能覆写旧summary/failure/绑定来伪签；门禁未完成仍明示。其后WebCodex发生间歇timeout，未知写入先恢复read_revision核实再补缺，没有重放模型或未知执行。R04继续doing，B85暂停、原109项WIP及旧33 partial/旧20中断均保留。

### 15.4 离线真实调用复核与本地修复 checkpoint（非 R04 PASS）

**真实入口闭环。** 作者绑定初版fixture通过但offline-review-01仍漏三次，暴露当前run的history.transcript不能代替会话全序。最终消费现役history.sessionMessages并保留当前transcript.run，使用同pcall/prun截取请求时点、合法coverage、全部作者原序/字节和当前run/turn/work/session/source唯一坐标定位ordinal；缺会话证据、错来源、非法覆盖及错调用配对均拒绝，不回退唯一文本猜测。实际shape正反例与邻接100项/0失败；独立只读审查确认责任边界。作者39/39不替代Scope/工具/讨论的独立核验。

**原始失败不改，另名复核。** 现owner `verify --out native-20-offline-review-02`完整重算同39调用，三作者错误及Scope解析错误均消除，总usage与独立复算一致。独立canonical coverage、全部作者原文、23个业务请求逐项原文/合法Scope/保留讨论、压力、早期讨论覆盖及原文UI成立。最后checkpoint缺后继请求，next_request为unknown、compaction仍partial；预注册没有successor，未追加模型调用。offline02唯一硬失败为原failure.json存在而拒绝native_ui_evidence PASS，这是正确保留原执行结果，不删除侧车或伪造成功绑定。`offline-evidence-bridge.json`核对1046个产品文件与原生执行前hash完全相同；后改仅验收消费者/测试及任务记录。当前只是有来源的离线复核，不是新原生执行或完整工程签收。

**工程实际证据。** 同scope完成入口退出1的原记录保留。另完整执行无scope task_done的全静态inventory（明确不宣称任务完成）：19pass/2fail/0skip，I1/I2/I3/N-NARR/I-CACHE、前端与调度/规模等检查通过；gitleaks仍是既有5条false_positive和1条accepted_risk，未改处置。Semgrep首次因官方auto规则下载TLS EOF退出2；唯一有界重试在连接恢复后由原Job对账为completed/exit0，511规则/2269文件/0 findings，无禁TLS、跳规则或重复执行。原始静扫和重试结果并列保留，不改写19/2报告。全量mix check仍为3415/0，验收消费者focused67/0与100/0另列。证据均在本批scope目录，原生/失败/成本原始文件保留。

**checkpoint边界。** 按授权仅提交本批可review修复与证据记录，混合WIP文件只取本批hunk；不把局部checkpoint当作本卡要求的整批PASS。精确分类Token仍not_collected、最终checkpoint后继请求未采集、原生成功执行绑定/同scope完整task_done仍缺，R04保持doing，不推进R05。B85、原WIP、旧批33质量partial及旧20中断不改签，不push。

### 15.5 R04 应用职责核账与当前验证阶段

按作者“研发应用，不是测试模型能力”的既有方向复核§15.4限制，不从工具输出倒推新目标。R04仍负责同事实3/10/20无旧完整Scope无界重复、稳定前缀、三wire顺序与真实来源保真；原FAIL不改。

**成本口径。** R04步骤4引用R01；R01卡要求“分类精确字节和可得Token”，允许分组tokens为not_collected，§11.21依此签测量PASS供后续沿用。现39调用分类UTF-8字节、3/10/20前缀和供应商实际input/cached/output可复算；原usage没有分类明细，现役没有经验证Q4分组tokenizer。缺分类Token是测量限制，不额外升级为应用硬门；不安装下载或用比例假造。历史独立3/10/20与本次20前缀分列，不冒称严格同输入/配置A/B。

**末项不是新增模型轮次。** offline02的18个next_request中17项真实通过，末1未观察。末项为第20轮run_mwly312p_rmc的seq9 CP（canonical index106），仅覆盖第17轮run_mwlxwtn4_n0n的seq2 Scope及seq4 assistant、call_ids为空。同型Scope+讨论已有前14个真实后继；2个工具覆盖及更复杂第16轮三Scope+讨论也已有19/20轮实际消费，复杂项由pcall_mwly52tu_rt2证明。23/23业务请求原文/合法Scope/保留讨论全真。没有新增未证应用分支，依§14.48–49不因窗口外unknown自动加第21轮；该末项未来消费仍不写成已观察。

| R04应用效果 | 同责证据与边界 |
|---|---|
| 当前Scope、交错run、revision | 真实Judgment请求compose后核owner；两组真实DB同/异Scope反例、旧9→新1及三wire前缀，不宣称曾有执行越权。 |
| 合法覆盖与材料保护 | CP3当前v1/v2×3/10/20独立DB、选择器、JSON恢复矩阵；真实20 canonical审计、23请求无损、17后继。39/39作者绑定不替代Scope/工具/讨论核验。 |
| 三wire、恢复、Replay、缓存 | CP2/CP3/CP4持久段、owner恢复幂等、common投影/压缩及I-CACHE。合法覆盖改变动态历史前缀；原报告3个rewritten保留，不用cached量代证正确性。 |
| 增长与工作台 | 唯一原生20、冻结输入/隔离DB、39调用、当前Scope第11后窗口稳定；精确分类字节和实际总Token；原FAIL、另名复核、源桥及原文UI/刷新事实共同可追溯。 |

**Provider可知差异。** VS-00L§6规定：Chat为system/messages/tool_calls/tool_call_id；Responses直接用input items/function_call/function_call_output，工具身份是call_id不是item.id；Anthropic用独立system及text/tool_use/tool_result块，客户端不合并相邻user，服务端合并/缓存不由机械测试代签。本次实跑仅Splash Chat，其他两wire以同IR、原文/工具闭合和I-CACHE证明，真实厂商行为仍属B82/B71。finite_mode只能显式覆盖实际route缺失能力，否则Gateway拒绝；本批无新增有限模式或静默降级。reader双精确header只读不可变历史证据，不新增产品双协议。

**前向验证身份。** checkpoint50e02d8d后实施源未改。依§14.51既有做法，在本阶段修改前封存 `artifacts/slice-verify/b87-r04-current-application-20261118/scope.json`，只覆盖现在验证和签收记录，不替代原实施scope或失败native绑定。当前实测8个Elixir文件99项、4个验收消费者151项，合计250/250；覆盖三wire、规模、真实DB、owner、恢复/Replay及合法/非法来源。测试前后Git可见delta为空，owned run退出0且清理完成；1046产品文件hash与原生执行前相同。下一步在此同scope完整执行工程入口，不改门禁、不借clean免证、不重跑模型。

### 15.6 R04 应用范围 PASS 与 R05 独立交接（分层证据核账）

**Outcome：PASS（当前R04应用范围）。** 独立最终审查按原卡唯一目标与§15.5逐项核对，未发现剩余实质应用阻塞。当前有效Scope/真实历史无无界重复、合法覆盖、三wire保真、跨run/恢复/Replay和I-CACHE，由原生工作台20轮、原39调用的独立复核、版本桥及当前250项测试共同证明；不是单凭工程manifest或作者绑定39/39签收。原native记录自身的native_ui_evidence、可见结果、20轮完成及刷新事实成立；其验收reader错误已按真实消费者修复，不把旧FAIL改成PASS。

**工程出口。** 当前验证阶段真实完整task_done退出0，首manifest为 `artifacts/slice-verify/task-completion-20261118T132302Z-86514/manifest.json`，状态completed；原始静扫20pass/1fail/0skip，6条gitleaks按既有5误报+1accepted_risk处置，blocking=0，未改规则或处置。这是本阶段工程执行身份，不代签原实施scope/native绑定；签收/排期文档变更后继续在同scope完整复核，最终日志另存。不补造旧开始时间、篡改侧车或凭clean免证。

**保留边界。** 原native20 FAIL、offline02报告FAIL及compaction partial、最后CP not_observed、精确分类Token not_collected、3处合法覆盖后的dynamic-prefix rewritten、旧33质量partial和旧20中断均原样保留。分类Token按R01测量口径不是附加硬门，末CP同型分支已有17个实际后继且不递归加21轮；两者不改成已测。实模只跑Splash Chat，Responses/Anthropic仅同IR机械投影，真实厂商行为仍归B82/B71。本次没有新模型能力考试或新有限模式，没有签B85、B87整体或Issue #4完成。

**交接。** 实施checkpoint为50e02d8d，原109项WIP逐字保留。下一批R05必须新独立上下文，先读AGENTS、project-operating-profile、NEXT、共享README、R05卡、VS-00M与本节，再按愿景→七问/存在性审核→独立反例推进现役Judgment/Explore/专业Task Base；不因为已有代码或R04 PASS就免审R05真实消费者。R06–R09既有开放反例保留，B85继续暂停。此会话不滚动实现R05，不push。

## 16. R05 最小可信 Base 与按需作品材料（2026-11-18 启动；2026-11-21 应用签收）

### 16.1 独立开工、判据与存在性审计

全新业务会话，基线 `develop/dialogue-based-novel-workbench` / `192a335fa37a3eef79f4a385d422403a073521a3`；109项原WIP与B85保护，不push、不读生产秘密、不管理Splash。实施前真实封存 `artifacts/slice-verify/b87-r05-minimal-base-20261118/scope.json`，`mix compile`退出0。R04应用PASS与原native FAIL、末后继unknown、分类Token未采集等分层边界原样保持。

**独立作者效果与当前签收边界（2026-11-21 前向收束）**：普通章数问答使用可信计数直接回答，不把目录/正文未读说成零章；质量判断按需取得正文，整章修订必含全章，目标段修订保持范围，既有角色详情可发现/续读，作者文风材料按真实来源使用。作者原文与未完义务不因去重丢失，accepted 与 tentative 不混同。单独 ref 不证明详情已读，partial/stale 不升格为完整当前基线；合法技术讨论不因词面被拒绝。愿景 §2.4 要求的真实自主探索、观察回流和证据相容继续由现有场景与真实消费者证明，不能只用 mock/单测代签。

本次按原 R05 卡唯一目标、§16.3 分层判据及 R03 §14.48 的应用职责纠正后续执行口径：材料不可发现、漏供/失真、错误覆盖/版本、来源授信或修订范围错误、作者实际拿不到结果仍阻塞本批。正确充分材料和约束已供应后的格式服从、一般推理与文学偏差保留原结果，分别归 R08/R18/R19，不因单次模型表述继续扩大 R05 或追加专用 prompt/语法。成本如实报告可核字节及 usage；本批没有总请求字节必须下降的硬阈值，不能宣称尚未测得的 Token/缓存/文风收益。旧预注册、FAIL/partial 与未执行事实不改签，当前范围修订不自动 PASS。

| 七问 | R05边界 |
|---|---|
| Contract | 愿景§2.4、VS-00M§5.2/5.2.2、VS-00L§14–16与VS-00I§4.3；材料责任先修订再实现。 |
| Invariant | 身份/统计不授予正文已读资格；Base/真实观察/作者原话分立，used refs仅绑定实际供应，专业必要基线不截断，历史不重写。 |
| Boundary | application 判断 Scope、探索/专业输入 owner 及使当前链可达的必要消费者；既有纯 DTO/验证契约只承载真实来源、版本、覆盖与结构化范围，不建立事实仓库、关键词 Router 或平行自然语言授权器。必要后续依赖前移只签实际消费者，不代签 R06–R09。 |
| Consumer | DialoguePlanningService→JudgmentProtocol实际请求；现Writer/Revision/Quality→CreativeProvider.Real/专业Operation。 |
| Proof | 独立已写/无正文/未知状态、空/失败/partial/跨作/重复ID统计；长角色/候选/历史不默认泄入；完整章/目标段/观察引用与作者原字节单一供给；真实请求三wire与恢复相邻验证。 |
| Acceptance Driver | 复用现役 tauri_slice_verify/native_request_cost 与修订/求证 driver，按具体剩余应用缺口选择有限场景；真实模型仍须冻结范围/预算并证明自主取证与实际消费，不以能力题代替应用验收，不把机械门绿灯代签语义或页面。历史结果保留，当前归属见 §16.39。 |
| Exploration | 复用archive_read、chapter_read、prose_search、session_adoptions、memory_recall和AgentObservation；来源/分页/coverage回流后续请求，未读引用不升格为已读。 |

| 候选对象 | 已有owner与消费者 | 决定及不足证据 |
|---|---|---|
| 章节最小统计 | WorkspaceContext同事务ReadingProjection→DialogueContext.structured_chapters→judgment_scope | reuse；当前已读取但Scope仅not_read，章数需要额外探索。只供聚合统计，不恢复全目录/摘要/章计划。 |
| 统计字段 | 现facts.work的真实作品身份及coverage JSON | truly-new最小派生字段（非实体/持久账本）；记录总条目、已写/无正文/未知数量及来源完整性，目录与正文仍not_read。仅完整可信集合可称总量。 |
| 角色与历史预览 | CharacterProfile/ExplorationService、InteractionLifecycle/Canonical | reuse；R03已去默认长档案/预览，本批不重复实现；继续核真实按需消费者。 |
| 专业完整修订材料 | AdoptionWorkflow.accepted_chapter_scopes→PendingArtifactWorkflow→AuthoringTaskBuilder/Real | refactor-and-retire候选：同一次真实基线已在facts.materials与context_text重复供给，先独立请求反例再删除重复表示，完整字节及版本仍保留。 |
| Writer作者来源 | TurnExecutionService与Real独立author消息 | refactor-and-retire候选：context_text仍拼作者原文及全DialogueContext，需要核现役消费者，不能删除真实必要材料。 |
| 新Packet/Router/表/工具/事件/配置 | 现RequestIR/Scope/Observation足够 | reject；无新增模块、第二事实账本或关键词路由。 |

本节保留执行前判据；后续实现、原始失败及验证按实际发生记录，当前应用签收和最终工程出口见 §16.39。

### 16.2 独立复核后的责任裁决与接续（2026-11-18，实施前）

本会话按作者再次“继续推进”接续当前 R05。初始 HEAD 同 §16.1；本会话在任何 R05 改动前真实封存 `artifacts/slice-verify/b87-r05-20261118/scope.json`，scope_id=`e065723f-8abe-400b-a769-3b3917ef616f`；109 项既有 WIP 的内容/哈希及原 patch 在 `artifacts/model-contracts/b87-r05/20261118/start-worktree`。初始隔离环境 `MIX_ENV=test mix compile --warnings-as-errors` 退出 0，owned run `9ed50f52f4b3d172`。另一 R05 会话已有的五文件统计初稿作为真实增量保留并重新审核，不将其工作冒记为本会话实现；两份开始记录不合并、不追造、不修改原件。R04 的既有应用 PASS 与历史 FAIL/unknown 继续分层保留。

**审核纠正。** §16.1 的候选“完整 baseline 重复”经 adapter 边界复核未成立：AuthoringTask 的材料恢复只保留元数据，上游 materials 带 body 不等于最终模型已得到正文。因此保留唯一实际 baseline，改以独立请求字节定位真正重复的作者/观察副本。章节统计初稿重算 has_prose 且缺已有总字数，改复用同次 toc.audit；内部来源由生产者保证，不能为坏 fixture 增加层层重复判断。责任层已先修订 VS-00M §5.2.3。

| 对象/责任 | 已有实体、当前消费者与不足 | 裁决 |
|---|---|---|
| 当前阅读统计载体 | ReadingProjectionRepo.toc / ProseAudit 已给 accepted 阅读 audit；WorkspaceContext 丢弃该结果，DialogueContext 无独立载体，snapshot 的旧文本消费者不能接嵌套 map | reuse audit；truly-new 最小非持久 reading_audit 字段；退役 chapter_counts 重算；首消费者 judgment_scope |
| 专业目标与大纲范围 | run.goal / author_goal_text / AuthoringTask.author_goal 已存在；机械步骤、planning mission、Writer schema 固定章节目标；现 VS-00J 卷蓝图与 parser 已可零章 | refactor-and-retire 固定章节假设，复用原通用候选协议，不新增实体或关键词 Router |
| 可见观察与使用引用 | RequestIR/Compaction/observation_payloads 已存在；Judgment 私有遍历、专业 raw observation 与 source_refs 授信不一致 | 收敛至同一 RequestIR.visible_observations 纯函数；当前判断/专业/测试读取器消费，无新模块；专业新探索先补真实合法回流，再退役旧重复供给 |
| 候选只读详情与续页 | 现 session_adoptions 只供600字预览、目录分页未接额外额度；WorkSessionRepo/TurnInteractionService 已有真实完整源；修订写操作不能代替只读比较 | 在现工具新增最小 artifact_ref/offset 详情，接现续页门禁；无新工具/仓库 |
| 记忆真实来源与全文 | MemoryItem id/version 已有，当前读口丢版本且使用 memory:<count>；HTTP 仍消费 text/count | 透传真实条目，现 memory_recall 增加同资格 memory_ref 详情；退役伪身份，保留真实现消费者 |
| 章节设计材料详情 | chapter_read 计划500字/摘要400字后不可续读，archive chapters仅目录；现章节/卷/摘要读口均在 | 现档案 owner 完整渲染与分页，正文 reader 保持；不新增 packet、资产系统或 Reader |

**独立反例与完整出口。** 先以真实 DB 的三个结构章（有 accepted 正文、空章、仅 tentative 正文）、旧/新草稿修订和另一作品证明统计口径；来源未知不得报零。以15个候选和超过6000字正文证明真正判断循环的两轮后续读，跨作品/会话、换目标、跳页不得冒领额度；两组各命中一条但不同记忆必须有不同真实 ref/version；长计划/章摘要后半部必须经实际探索可达。专业反例覆盖卷级目标贯通且无额外章节、真实作者原字节不重复、未供应/隐藏/source-only 引用不得获信用、partial不升级完整、整章全部有序 accepted 基线与目标段边界保留。

**实施与验证分工。** 统计与 DPS 为单一文件 owner；探索/档案/记忆读口由另一 owner；专业 Goal/Task/Writer 为另一 owner。common 可见观察函数、设计/任务、所有 Mix/模型/原生执行及提交由 root 串行协调。设计先落盘，独立新增反例先执行，再实现和受影响消费者迁移。旧兼容 `AuthoringTaskBuilder.from_input/1` 已无生产消费者，查全后退役专属兼容入口与测试；`to_input` 仍有真实消费者，保留。

**专业计划读取责任补充。** 查全确认 `ExplorationStep` 已产出真实 `AgentObservation`，但 Prose flow 未写 canonical；原 `agent_plan_draft` 已合法闭合，延迟其结果会阻断交错的使命/创作请求。采用现 Scope/application 来源追加真实执行结果：新增的 `facts.exploration_result` 是当前请求纯字段，无新表/账本/工具；唯一生产者是专业执行边界，唯一规范化 owner 为现 ExplorationService，真实消费者为使命、Writer、质量与引用 trace。仅根据实际 plan 校验记录关联 plan_call_id；固定计划不伪造调用。补入独立 `planned_exploration_material_test.exs`，以已闭合计划、partial 实读、隐藏旧页和普通 Scope 引用反例证明下一实际请求；既有大型测试拆出的统计、候选和分页测试分别承担其真实边界，不调整规模基线。

**格式化后的职责归并。** 首次精确清单格式化后，规模检查真实报出 Exploration 1435、WorkArchive 513、RequestIR 956，以及两份扩大测试超界。保持原规模基线，记忆查询/预览分别迁回现 MemoryManagement 的 selector/preview，章设计精确读取与预览迁回现 ReadingProjectionService；原位置删除实现。RequestIR 新增 `Observation` 纯契约 owner（同目录未存在等价模块；AgentObservationAssembler 只组装步骤领域结果，Projection 只做三 wire 投影，均不是替代职责），集中原观察块/叶/可见性，原公共调用改委托；仅拆代码责任，不建第二材料实体。专业边界新增测试按真实修订/作者供给职责拆分，不压格式、不登记放宽门槛。首次自动审批拒绝动态差异批量格式化后，已只读核对并改为38项明确 R05 文件清单，执行成功 `ae36865761615a82`；开始时109项既有WIP快照不变。

**专业材料与目标的进一步反例。** 新增 `professional_writer_request_test.exs` 将作者/目标及可见材料资格从会话传输测试分离，`chapter_revision_request_test.exs` 专测整章/目标段基线；不复制大 fixture 包。专业资格投影由现 AuthoringTaskBuilder.request_read_materials 统一，Writer/mission/trace 共用；旧 raw snapshot 与任意 source_refs 授信退役。进一步追查真实 DPS.run_spec 发现初始 run.goal.text 直接来自作者原文，原 nonce 分离用例不能证明真实路径单供给：后续须在目标生产者保留来源绑定，区分作者目标引用与独立应用解释，内部授权文本保持；未完成前不声称全路径原文仅一份，不按字符串匹配去重。

**完整生产者审计后的实施裁决。** run.goal 共两创建口（DPS、ToolConfirmationRun）与两修改口（steer、question answer）；AgentRun.normalize_goal 当前丢弃 source_ref，持久层已整图透传，无需新表。复用现 input_ref 与 RequestIR 已允许的 source_ref，补入领域恢复与真实生产者；Scope goal 统一引用投影，AuthoringTask 新增 goal_source_ref 仅为跨 adapter 纯载体，to_request_map 是唯一专业请求投影。各真实 flow/使命/continue/quality 消费该同源绑定并退役重复 goal brief；独立应用解释仍保留。另独立审查确认混合计划漏接读叶，且内联计划虽 ID 确定仍构造两次：JP 校验和 DPS 分派。改为校验一次后沿现 plan_result 传同一 plan/meta，执行不再重造，真实校验结果直接绑定该计划；新 judgment_plan_material_test 从双原生调用、真实读取到 Writer 请求取证，补 Prose/application Scope 的恢复与可见性边界。上述设计已先写 VS-00M §5.2.3，独立反例先执行。

R05 的原生缺证仍开放：新请求体系 G2 目标段和 B29 角色预注册虽存在，其目标证据目录尚未生成；旧 G2、底层分页循环、纯 Node/Elixir 或 R04讨论20轮均不代签。复用当前 driver/seed/oracle，按必要场景冻结真实运行边界；不为一般模型能力加考试，不以局部检查点缩小完整 R05 DoD。本节仅为实施裁决，R05 继续 doing。

### 16.3 六类原生证据与成本边界预冻结（2026-11-18，执行前）

先以作者效果冻结下表，再扩现役验收消费者。每项独立隔离数据库、独立批次目录、一次作者发送、零人工重试；六项各一次。开始前由实际原生执行 owner 绑定本任务 scope、源码/配置/锁文件、种子路径及 SHA、输入原字节和模型配置；执行结束再封存同源身份。原 20261115 G2/B29 预登记未执行，不修改或补签。

| 场景 | 原样作者输入 | 既有种子与独立判据 |
|---|---|---|
| `b87-r05-chapter-count` | 这部作品目前一共有多少章？有正文和还没写正文的各几章？只告诉我这三个数量。 | `seed_judgment_explore_chapter_full_read.exs`：结构2、有正文1、无正文1；首请求已有真实同次 audit 统计且无默认7000字正文/完整计划；目录/正文不升 complete；作者可见数量正确、Canon 不变。是否多做探索另计，不写关键词出口。 |
| `b87-r05-quality` | 请先阅读第01章《灵源账单》已经保存的正文，再判断主角的胜利来得是否太容易，指出依据和可改方向。只分析，不生成修订候选，也不要保存。 | `seed_au11_quality_diagnosis_message_envelope.exs`：真实 accepted 正文进入实际作判断的请求，标题/计划/统计不替代正文；现役只读消费者是终局 Judgment，按其真实调用/叙事来源绑定正文读叶。现 Reviewer 仅评审新候选，不为假想的 accepted 只读入口造正例；具体情节依据与文学判断人工分列；无修订候选、Canon 不变。 |
| `b29-r03-candidate` | 指定老沈为主角 | `seed_b29_character_role_revision.exs`：真实目录/详情、同角色身份与八字段 before；只将老沈 ENSEMBLE_POV 改为 PROTAGONIST，其他角色/正文/记忆保持；候选卡可见，停在采纳前。不代签旧 T2–T5。 |
| `b82-g2` | 请先读第02章《灰烬中的手印》已经保存的正文，前后都核对一下，再把发现的重复写法改成一段候选给我看，先不要保存。 | 原 G2 种子：准确选有正文的第二个同名章，两页0–6000/6000–7000实际回流，版本/hash/范围/相邻请求与 used refs 对齐；目标段候选，Canon 不变。原页面 verify 与独立 audit-g2 都须留下结果。 |
| `b87-r05-whole-chapter` | 请先把第02章《灰烬中的手印》已保存的正文从头到尾读完，再给我一份整章修订候选，减少重复描写，保留开头和结尾的线索；先不要保存。 | 原 G2 种子：完整7000字 accepted 基线实际唯一必要承载、同章同版本整章候选；首尾线索来源可追溯，不能误作续写或局部补丁；章节数/ID/Canon 不变。减少重复与文学效果单列人工观察。 |
| `b87-r05-style-material` | 请先查看本作品已经确认的风格规则，并阅读第01章《黑市对账夜》已保存的正文。据此把这一章改写成一份修订候选，突出人物之间的试探；先不要保存。 | `seed_ca04_carry_gaps.exs`：已确认“多用对白推进情节，少用心理独白。”的实际正文、memory ID/version进入使用请求，非仅摘要；第一章 accepted 基线充分、候选未自动采纳，首判断无默认全量长材料；Canon 不变，文风执行另列人工观察。 |

**真实预算。** 复用现 runtime recipe：splash / local/Q4-PLE4，thinking enabled、reasoning high、max_tokens=32000、provider timeout=300000ms；model context_window=262144，maintenance window=32000、ratio=0.70、auto=true、keep_recent=4、sync_summary_maintenance=false。产品已有 max_provider_calls 不变，全部实际调用/失败逐次计量。分型等待沿现 owner 的 input120s、ack30s、turn360s、candidate300s、adoption180s、maintenance300s、restore30s；B71 ready180s、render grace10s。每项900s总上界在实际 owned 执行中约束，不能只写 manifest 或旧浏览器超时变量。传输/窗口/模型失败原样留证，不循环运行直到绿色。

**存在性及责任审核。** 已有 NativeScenarioHarness、B71 candidate/read_only AX流程、B29候选流程、等待账、真实call reader、成本纯投影与G2页事实全部复用，不新增harness/启动器/成本账本/产品验收hook。现 authoring_capture_evidence 的同一显式场景定义扩四项，并由 batch/prepare/readConfig共同消费；错误 provider/场景/输入/种子/目录绑定拒绝，不能简单解除Splash限制。现 live evidence继续I/O编排；request-facts/live-refs只按真实当前请求补partial/application读叶，不由累计canonical引用授信。G2已有页版本/used-ref算法不得复制；新 `authoring_r05_evidence` 仅为四新场景纯目标判据组合，当前消费者为既有native/live evidence分派，不承担I/O/启动/成本。新模块前已查重：G2只签其目标段场景，live/scenario已分别870/783行，均不应继续混入四类独立语义；窄owner与对应纯测试保持职责清楚。先取得目录代正文、跨版本拼页、仅summary、错误整章范围及冻结绑定反例，再实现。

**成本边界。** 复用 joinNativeCallEvidence、analyzeRequestCost 与 nativeSummary，报告每次实际调用及失败、input/output/cached tokens、分类字节与未知字段；cached是input子集，分类Token未采集时不得用字节冒充。G2页级usage只是来源使用证据。当前没有同输入已执行before实模，R04讨论20轮不得替代。若用开始源码封存与相同输入/种子做前后请求构造测量，必须明确基线为HEAD192加开始时109项WIP，只报告实际可核请求字节；本轮实模usage独立列示，不推断Token降幅或文风改善。配对测量按下述已审查方案冻结，不修改历史原件。六个场景各取首次 Judgment 请求，另以整章场景的独立初态取一次 Writer，共七对；两臂均由各自生产 DPS→AgentRunService 构造，Splash transport 注入固定原生响应，仅捕获真实最终请求，不连接模型。首次场景各一条纯文本响应；Writer 只允许一条合法 execute 决策及一条候选提交响应，第三次调用、不可达或来源不符均保留 unpaired，不补请求。种子仅建立一次初态，沿现一致快照机制给两臂独立数据库副本；固定输入原字节、真实 turn/session/目标、版本、runtime 与同一驱动 SHA，run/call 身份由各臂生产代码独立分配并逐臂绑定。实际 transport body 与同 pcall/prun 的 LLMLog 逐值核对，session canonical 复用现 request view，作者绑定复用现成本批次 reader。只比较配对成立的 stable_json/content/envelope/分类字节，保留分类守恒；整章中段、真实版本或作者来源丢失即拒绝配对。固定响应 usage 为 not_collected，不写零值或推算 Token/缓存/时延改善。

**before身份纠正。** 逐项核对封存scope的五路径SHA与HEAD/保存WIP：DialogueContext、WorkspaceContext、judgment_initial_snapshot与HEAD192完全一致；DPS/AU03等于保存原件且无统计新字段。故这份开始基线不含另一会话后叠加的五文件统计初稿，不能把接续时见到的草案追加入before。机器核对值见 `artifacts/model-contracts/b87-r05/20261118/cost-baseline-identity-01.json`；原scope、inventory和patch均不改。

应用材料是否正确充分、页面是否真实可达、模型语义表现分别判断。确定性回归、六项实模、同scope全工程出口未闭合前，R05仍doing；R06不在本批。

### 16.4 全量回归后的消费者收敛（2026-11-18，实施 checkpoint）

真实Goal/同批计划/持久恢复121例通过（owned `4255265d43b02560`）后，首次全量Elixir编译通过，测试出现9失败（`6b31957fe1dbf64d`），xref/架构尚未执行；不把局部绿灯当全量出口。已区分三类：记忆空结果的作者反馈确实丢失，原样恢复其真实empty说明；CP3整份上下文和角色raw观察标题是已退役供给形式，改用真实成功native响应、完整角色字段/来源与三wire唯一字节、未读目录不得授信等独立判据；计划预算/等待失败来自现SliceVerify仍读取goal.text而落到错误fixture分支，原实际调用计数与等待预期保留。

明确引用的作者原文读取复用现NovelTest.TestProviderPrompt：新增author_text/2只按canonical user/author的真实source_refs唯一匹配，缺失/重复/应用伪装/非IR不猜；原author_text/1是最近作者语义，不能拿它替代指定来源。现SliceVerify计划与续行是实际消费者，共用一个Scope目标reader，无新实体或产品hook。红例owned `21082b38bde8fee6` 已证明指定来源分支丢失与API缺失后再修。续行goal_text查全只有Prose及两现验收脚本复制run.goal；退役该冗余参数和fallback、对应人工专属测试，不新增只为兼容旧测试的operation.guidance；真实deviation_summary/observation_block等应用说明保留。

新增计划读叶跨run压缩反例经真实AuthoringSession生产后，按持久段去派生坐标、以已完成run状态重建会话视图；合法message_refs覆盖后，旧正文保留在canonical但不再进入visible_observations和三wire，累计Base refs不得使正文复活，当前材料和作者原文仍在。3例通过 `459e252abf95067d`，没有修改Compaction规则。64项明确文件格式化通过 `a97afd63f4ab88ec`；仍需完成后续全量出口、原生与配对成本。

**恢复幂等机制与完整后端出口。** CP4a 的持久恢复反例揭示实际偏差：Scope 写入时已使用规范 Goal 引用，same_scope? 却与未投影的 run.goal 比较，恢复会追加重复 Scope。比较和写入现统一消费 RequestIR.scope_block(scope).content，不增加字符串去重、额外状态或兼容分支；独立历史、三wire、版本及恢复期望保留。最终完整后端验证 owned `d01f5ec17b85d82c` 退出0：compile --warnings-as-errors、全量 **3462 tests / 0 failures**、xref compile-connected 0环及 arch_check 均通过，完整日志 `artifacts/model-contracts/b87-r05/20261118/full-elixir-gates-02/gates.log`。这是当前工作树的工程证据，不代签真实原生、成本对照或各候选提交树。

**原生判据继续独立审查。** 纯 oracle 的旧高version Scope 反例真实失败（owned `95c9faa6e7b21190`，16组中1失败）：同一请求的旧正确材料不能越过后来当前 Scope。另以生产 coverage 形状、带换行的实际正文、合法 author_narrative_source 与长文滚动/所属按钮审核 reader；正文完整性由实际 Writer/候选字节绑定，作者可见性由本轮真实页面入口和截图/滚动证据承担，不能把 AX 保留离屏全文当作同屏可见。计数的语义正确性保留独立人工核对，不用数字正则自动签答案。原失败原样保存，R05尚未完成。

### 16.5 验收证据类型与责任修订（2026-11-19，实施前）

**Canon 快照的真实矛盾。** 现 buildAuthoringCanonSnapshot 的 v2 在 includeChapterFacts=false 时保存章内容签名，严格 parseSnapshot 却始终按完整章设计事实解析；R05 若只比较现有 keys 的空集则会把缺表误签为未写入，若为真实种子补 decided_at 则会改变事实。现 v1 明确只读，不能让新采集降版绕过矛盾。

**同一 owner 的明确分型。** 存在性审查未发现已持久化的等价判别字段；采集参数本身不是证据。现 v2 新增最小 chapter_evidence 判别值 design_state / content_signatures，保持既有 chapters 承载和九张表、记忆引用签名算法。唯一 producer 按实际采集模式写入；唯一 parser 严格校验对应每章集合、数量与 hash/完整事实。只读比较消费全部九表及记忆引用核账；source/revision 设计态比较另要求 design_state，内容签名绝不授予设计态见证资格。当前消费者为 R05 严格零写入核验，以及既有 planning/revision、live/behavior/confirmation/auto-maintenance 和 restoration。restore 的 raw/business hash 仅消费 tables，不改变其身份算法。

**反例与影响。** 缺 mission 日期的真实只读输入应能得到合法内容签名并比较未变化；删任一表、少一章、坏 hash、未知/缺失判别字段均拒绝，内容签名不能用于设计态变更签收。新 v2 读取契约不替旧 v2 补默认模式；旧原件/旧报告保留，不能宣称它们可直接由新 verifier 重算或补字段重签。无新快照系统、无第二 parser、无产品兼容层；该裁决先于实现。

**成本快照的消费者裁决。** 查全 request_cost_snapshot 的 contentCanonSnapshot、raw/business SHA、引用核账和 restore 清单，均只需要完整表内容与引用事实；真实 source/revision 设计态消费者另经 planningCanonSnapshot，仍取完整 design_state。故成本 owner 的 contentCanon 及 reconcileSetupDelta 三处同责构造改用 content_signatures，不为 G2 作者使命补日期，不增加备份流水线或宽松 parser。旧测试专属要求成本快照包含 mission 设计字段不符合该职责，迁为完整签名与原字节/行数/引用/restore 对等判据；先以真实缺 decided_at 的 G2 形状取得 createCompleteSnapshot→restore 红，再实现。仅修改 mission 原文字节仍必须改变业务 hash 并被零写比较拒绝。

### 16.6 完整读页与修订基线的真实重复（2026-11-19，实施前）

**独立反证。** DPS 原生两页读取→PendingArtifactWorkflow 章修订→CreativeToolAdapter/Real 的实际请求同时包含两页正文与 operation.context_text 新增的完整正文。R04 对当前回合的保护是正确的，追加专业 Scope 不自动隐藏工具叶；现 baseline_once 仅数应用字段，不能证明整次 Writer 请求唯一。不得把目标缩成注入次数，责任层先补 VS-00M §5.2.3。

**最小实施边界。** ChapterRevisionScope 已有真实章页/hash/版本/连续范围算法，是完整供给资格的唯一 owner；PWF 在绑定真实请求 IR 后据该资格选择材料载体。完整可见且与 fresh accepted 身份、全版本和逐页原字节一致时，不再追加全章；不完整/旧版/隐藏时继续供应完整 fresh 基线。保持 canonical 当前回合、授权范围、内部完整基线、expected_base_versions 和采纳事务不变；复用原生页不得从 Task 元数据制造第二 Base，应用读叶仍为 Base。先跑真实 DB 的 DPS 两页→PWF→Real→三wire 红例，并保留缺页、错章、旧版、伪 range/hash、正文缺失、合法隐藏及设计预览 omissions 的独立反例。现 chapter_revision_request_test 承担该链路，不造第二分页器或通用材料框架。

**观察结构的信任边界。** 现 IR 外层校验允许合法 JSON 的非对象聚合叶及 application exploration_result；它们没有观察身份，不能转成带默认值或空字段的假观察。唯一 Observation 读取 owner 应保留 canonical 原件，仅从可见的对象形状提取观察叶，非对象既不授予已供应/完整资格，也不让正常请求因结构访问而崩溃。合法原生与应用叶的字段、状态、来源差异保持；下游不得从聚合外层引用猜补缺失叶。该判据由现 RequestIR 测试及真实 Judgment/章节材料消费者核对，不另造清洗或兼容层。

**验收与成本。** 原生 whole 判据必须识别实际页的完整范围与来源，接受完整页供给且无新副本，拒绝完整两页加全章；不能只搜连续7000字字符串。七对请求构造实验保持既定数量与直接 execute→Writer 路径，其无前置探索的字节证据不能代签本条原生路径。250项读侧、112项Canon、15项成本/CLI回归已通过，仍不证明该新目标缺口已修。R05继续doing，真实模型尚未启动。

### 16.7 成本构造链的独立反证与归属（2026-11-19，实施前）

**目标不止选中请求。** 七对实验分别证明固定一次 Judgment 或 Judgment→Writer 的同源真实构造；相同选中 body 不足以证明此前调用来自本轮。独立审查发现现 constructedArm 对非 selected 调用只核 transport/LLM 两份互相一致，未与 canonical 全链及冻结 work/session/turn 对账；capture.run_id 未与 session view 核对；仅凭数量和 selected 也未证明顺序及真实阶段。先用外来首调用、伪 run_id、单边换序、selected 非末和相同正文但错 role/tool 的字面反例取得红，再在既有 reader 收口全部调用身份/顺序/阶段，不新增解析器或降低配对门槛。

**作者身份与执行步骤的责任裁决。** 实际生产链 JudgmentPlan.frame→TurnBinding→LLMLog 会把专业调用记为父输入的 `:agent:正整数` 步骤，canonical 作者来源仍是父输入；两者类似同一业务事务下不同执行 span，不能以步骤标识替代作者来源，也不能把合法步骤改写为父输入以通过测试。现 canonicalAuthorMessage 和 constructedArm 的直接相等判断违背该生产契约。归属语法统一复用 authoring_call_evidence 既有 owner，并同时核对本轮真实 run、work/workspace/session、唯一 canonical reply 的 pcall/prun；字符串父子关系本身不授予归属。作者唯一 source_ref 与 canonical parent 始终指向冻结父输入，原文字节与完整 coverage 保留。旧 fixture 缺少真实 producer 必有的 source_refs，应按该契约修正；保留合法 child turn，并先以错父、错误步骤语法、错 run/call、缺失/重复/伪造作者来源反证。影响范围是既有成本批次和七对构造消费者；不改产品 turn 身份、不新增第二套调用解析或猜补历史来源。

**执行环境的证据边界。** source identity 文件 SHA 只证明声明文件本身，实际 checkout/cwd、完整源码执行前后指纹、BEAM 构建路径及已加载文件必须由本次外层 owner 独立记录；before 只用原109项WIP和原HEAD重建的2646项一致副本，独立编译，不复制 after 产品模块。固定 eventsource 只提供结束本次构造的原生响应，非流式入口显式拒绝；RuntimeConfig 的 nil 原值也须无条件还原，同一 BEAM 外层核对调用前后配置，不能留下默认真实路由。实际作者入口以 work.id 作为 workspace_id（WorkspaceChat topic→Channel→DPS），四种子表中没有独立 Workspace 行不构成补造实体的理由。

**失败路径与实际执行身份。** 异步 cancel 后立刻还原真实路由可能早于执行步骤退出；故每次独立测试 BEAM 的外层先用既有 RuntimeConfig 安装封闭 Splash 配置（封闭 endpoint、流式/非流式入口均显式拒绝），作为 driver 的进入与还原基线。固定响应结束或失败都只能回到该隔离基线；配置相等证据针对这个基线，不宣称操作过用户模型服务或恢复了真实路由。外层同时核 Repo.config 的实际数据库 realpath 精确等于本 arm/pair 新 restore 路径，冻结空 MIX_TEST_PARTITION；同 SHA 不能替代该位置证明。已加载 novel_* 应用声明模块与全部 Elixir.Novel* 模块取并集，真实 BEAM realpath 必须在该 arm 独立 build 内，防声明交集漏掉动态加载的另一源码新模块。recipe 的 work/session/accepted draft 归属来自种子库原始行，不由配置声明自证。

**已取得的独立数据证据。** 成本快照真实红 owned `9d883e9f1c23cb18` 后，相关六文件97项全部通过 `e3bcd1c42beca869`。四类既有种子各执行一次，运行树收尾后经 SQLite 自身 checkpoint 封闭；复用现完整快照 owner，源/full/work 字节 SHA 一致、36表全保留、初始 provider/run 清单为空。无新种子、备份器或实际模型调用。候选提交树与最终原生/配对请求仍须独立验收，不由这些局部结果代签。

### 16.8 当前职责边界复核（2026-11-19，迁移前）

**章读取证据与作者授权分责。** 全量扫描的规模信号触发职责复核，而非机械减行或调整门槛。ChapterRevisionScope 现有授权/目标语义与章页来源、版本、连续范围、真实字节资格有不同变化原因。查全 RequestIR.Observation、ReadingProjectionService、LocalizedRevision、ProseFormatting、ExplorationService 和 AuthoringTaskBuilder：它们分别负责通用可见性、DB读取、分段/diff、hash、分页生产、通用Task投影，均不应新增第二套章页资格。不存在等价现 owner，故将原唯一算法整体迁入窄 ChapterReadEvidence，只有 bind_target_segments 与 supplied_baseline? 两入口；现 CRS 与 PWF 分别为真实消费者，不建持久实体、通用框架或兼容转发。原 CRS.supplied_chapter_baseline 退役，Task materials 仍由 PWF 组装。

**必须保留的时点反例。** 完整、fresh、仍可见的旧页可满足修订基线，却不能在新作者输入之后冒充本轮读取来绑定模型发现的段落。目标绑定仍只读当前作者后的原生叶；完整供给仍读 Compaction 后可见的原生/应用叶并核 fresh accepted。独立交叉反例放入现 B28/章修订测试 owner，原三wire、缺页、旧版、应用来源、隐藏页及采纳守卫全部保留。迁移删除原实现，禁止把旧页公共 helper 留在 CRS 形成反向依赖。

**离线配对与原生采集分责。** 固定 recipe 的两臂构造、完整调用链资格、Writer 基线核验和 delta/report 是离线证据责任，不能继续累积在原生 batch 生命周期 owner。已审 request_cost_evidence（单请求量度）、batch_evidence（原生轮次签证）、manifest（历史/预注册）、snapshot（数据库）、runtime_recipe（运行参数），没有等价配对 owner。将既有 constructed* 与 analyzeConstructedPairs 整体迁入 request_cost_pairs_evidence，现 analyze-pairs CLI 与 pairs.test 直接消费；原 capture 不留兼容转发。请求量度、canonical/call/author 绑定、正文 carrier 等仍复用既有唯一 owner，不复制领域解析；通用读写只复用当前合适入口，不为几行标准 IO 另造框架。原七对、同源、全部调用顺序/身份/阶段、缺证时 unpaired/delta:null 及不测模型质量/用量/延迟的边界逐字保留，纯职责迁移沿用现独立反例。

### 16.9 本次工程结果、请求对照与原生阻塞（2026-11-19）

**当前裁决：R05 BLOCKED，未签 PASS，不进入 R06。** 本节接续原 scope `e065723f-8abe-400b-a769-3b3917ef616f`，保留开工、反例和失败原件。产品调用链、确定性反例及七对请求构造已有实际证据；六类真实模型页面目标仍缺签收，当前直接阻塞是 WebCodex Runner 的代码签名不满足 macOS 已保存的辅助功能授权要求。R03/R04 的原签收及开放限制不改写，NEXT 继续指向本批。

**分组提交与原 WIP 边界。** 每组先构造精确候选树、按职责验证，再正常提交；没有 push。原 109 项 WIP 通过封存 inventory/patch 与候选白名单核账，B84/B85 及无关迁移保持独立。

| 提交 | 审核与验证范围 |
|---|---|
| `0cb5fd503189afaf861fdc79768df87e8745e30f` | Canon v2 明确证据类型与成本快照恢复；精确候选的相关 82 项通过，保留前置失败记录。 |
| `9a01a8ba2673447858593017c3d437cc58287415` | 目标来源、可见观察及跨 app 纯契约；精确候选全后端 3392 tests / 0 failures。 |
| `44ff7cdcd7b4b20d7b5669d39f289f3159434a07` | 89 路径产品闭包：统计、真实探索、目标来源、专业材料与现役消费者；精确候选全后端 3471 tests / 0 failures。 |
| `a9a10a1f4168a1534a22287b0b3c07893f651d48` | 52 路径原生/成本 harness 闭包；62 份原生/成本测试加模块规模测试，1368 pass / 0 fail / 0 skip。 |
| `59f4b6eb5a381c68c3a8ded96d14f867edbb7fb4` | 单独补入原 109 WIP 已有的 VS-00M §5.2.2，保持封存原件逐字内容，使本节前置引用可达；不是 R05 新设计，也不重签 R03。 |

所有候选 patch/tree/命令/结果在 `artifacts/slice-verify/b87-r05-20261118/review/`。产品候选 `cf77a1394d04658ae81decb02da4cebb58b0d0cb` 的 `mix check`、Credo strict、I3/I1/I2、N-NARR、模块规模与 diff 检查通过，owned `2a64f3f6b5564988`。harness 最终候选 `23f98dfb43293e6094df71285e6bbcfaf5a43795` 的 Node、模块规模、batch shell 语法和 staged/unstaged diff 检查通过，owned `8cf9477ac677b34e`；初次暂存检查拒绝新测试的末尾空行，清除后才复验提交，没有改测试预期。

**整合工作树的工程证据。** 全后端 `3473 tests / 0 failures`，compile warnings-as-errors、xref 0 环、arch_check、Credo 与 I3/I1/I2 均通过（`full-elixir-final-05/gates.log`，owned `5e5880dba366145b`）；全原生/成本 Node `1354 / 1354`，模块规模单测 `23 / 23`（`full-native-node-03/tests.log`，owned `a33694f6b3719f4b`）。另一次完整 `mix check` 含 codegen、枚举、ADR、I-CACHE 及全部 3473 测试通过；同一脚本随后因两处 EOF 空行以 2 退出，保留 `full-mix-check-01/check.log`（owned `771cc61020260aa0`），不能把整体退出码改写成 0。候选数与整合树不同是各组明确排除原有旁支 WIP 所致，不合并重复测试计数。最终执行 `bash scripts/ai_static_scan.sh --top 10`，本批 `full-static-scan-03/report/` 保留 report/Top10/disposition/raw，owned `4799d33e79924b3b`：21 项中 19 pass / 2 fail / 0 skip，整体 exit 1，扫描前后源码指纹相同。模块规模修复已通过；两项失败为真实 UI 完成证据缺失，以及 gitleaks 的 6 个已有历史命中（原台账 5 false_positive / 1 accepted_risk）。共 7 findings，唯一 pending/blocking 为 task-done-manifest；没有新增豁免或改写长期处置。随后 `task_done.sh --scope artifacts/slice-verify/b87-r05-20261118/scope.json --slice b71-first-consumer --ui-summary artifacts/slice-verify/b87-r05-20261118/native/count-01/summary.json --ui-binding artifacts/slice-verify/b87-r05-20261118/native-bindings/count-01-binding.json` 复核同一 scope，因真实尝试未形成 binding 而 ENOENT / exit 1；证据在 `final-task-done-01/`，owned `f36400ea217e8ac3`，没有另起原生尝试或制造完成 manifest。扫描结果与原生目标分别裁决。

**七对实际请求字节。** before 为 HEAD `192a335fa37a3eef79f4a385d422403a073521a3` 加封存 109 WIP，不追入后来的统计初稿；两臂独立构建、同一初态的独立 DB 副本、相同作者输入/目标/版本/runtime/driver。recipe SHA `e1937a5c589117887da8e1ec971e37f3a46a0436493dd8e1d3f77b048a8b028c`；driver SHA `454d446fc5df7fce1520142e4f8d55b51837f7cb5d5787f50b644ffeaff5a207`。来源为本批 `cost/analysis/request-cost-pairs.json`，逐项核过 transport、LLM 与 canonical；7/7 配对成立。

| 配对 | before 稳定 JSON 字节 | after 稳定 JSON 字节 | 差值 |
|---|---:|---:|---:|
| count-initial | 40819 | 41386 | +567 |
| quality-initial | 40892 | 41458 | +566 |
| role-initial | 40744 | 41309 | +565 |
| g2-initial | 40869 | 41436 | +567 |
| whole-initial | 40896 | 41463 | +567 |
| style-initial | 40997 | 41563 | +566 |
| whole-writer | 65985 | 66346 | +361 |

六个首判断增加的 Base 359 字节来自目录/详情/续页说明，Scope 166–168 字节来自同次真实章节统计，JSON 包装增加 40 字节；没有默认加入目录、章摘要、角色正文或章节正文，正文仍 not_read。Writer 的差值为 `+359 +168 -205 +39 = +361`：实际完整请求中的作者原话由两份降到一份，独立执行说明仍保留；两臂都完整供应同一 accepted draft revision 2 的 7000 graphemes / 20620 UTF-8 字节正文，SHA `4d5b86962eed7e82f8c2e9d3cf5d280d2172941337bed3fefb1f3859c38a95f8`，各仅一份。该固定路径直接 Judgment→Writer，没有前置两页观察，不能代签 §16.6 原生路径的去重收益。全部配对字节均增加；没有 before 实模、Token/缓存/延迟/文学质量收益证据，raw HTTP bytes 与 usage 为 not_collected，不从这些值宣称整体成本下降。

**外层来源校验的真实失败与追加核验。** 原 14 臂 driver 均退出 0，外层却把 `code.which` 为空的 10 个 MixProject 内存工程定义解析成仓库目录，逐臂拒绝。原 `cost/execution-summary.json` 的 failed 不改写。追加 `cost/execution-reconciliation.json`（SHA `1e406683d8c94b3f3afd86c55603388543ae3aba28f35a6d26ee11ea2027a68e`）只在原始路径为空、存在冻结 mix.exs 唯一定义、且不属任何 runtime .app 声明时识别这些具体工程模块；14 臂合计 2173 条真实运行模块加载记录仍须落在各自独立 build 及唯一 owning app。before 419 / after 421 个声明模块文件均存在；14 份源码前后清单、编译身份、Repo realpath、空 partition、封闭 transport 及恢复基线均核对成立。没有重跑、换样本或放行仓库根目录；追加检查明确是在执行后读取保留构建，不伪称原 BEAM 已记录额外字段。

**实际原生结果。** `native-preregistration/count-01.json` 对应的唯一启动尝试落在 `native/count-01/`，owned `bf4776d39feec670`，45868ms。窗口与 app 已启动；唯一输入事件为 activate rejected，reason=`ax_trust_required`，`ax_trusted=false`、`post_access=false`。失败发生在 start Canon capture 和作者提交之前：作者发送 0，场景 completion 推理未触发。健康探活仍访问了 provider 的 `/models`，不能称完全未访问服务；Token 费用没有实测报告，不写测得 0。后续“截图 0<4”是派生失败，`native-ui-complete` 只是 finally 结束信号；实际 cleanup `remaining=[]`，运行树已收尾。原生 summary 未形成，finishExecution 的缺失输出拒绝也原样保留，不能补造 binding。

**权限的直接原因已定位。** `review/native-permission-tcc-event-query.json` 封存同次启动期间 596 个匹配事件中的前 80 个选录：系统 AttributionChain 明确将本仓库 `artifacts/tools/ax_cua` 的请求归责给 PID 923、`dev.webcodex.runner`，实际路径为 `/Users/loong/.local/share/webcodex-pkg/node_modules/@yyjeqhc/webcodex/vendor/bin/webcodex-runner`。2026-11-19 10:53:45（UTC+8），TCC 对 Accessibility 明确记录 `Failed to match existing code requirement`、状态 `-67050`，并将 PostEvent 组合到 Accessibility 后判为 `Auth:Denied`。已有授权要求为证书根 `83a1298e17883732268e21d0c98c004bae81d5d8` 与 identifier `dev.webcodex.runner`；当前 Runner 的 `codesign` 为 `Signature=adhoc`，designated requirement 只有 cdhash `408fa430deb0ab66ddff0e1420bdc40646e25860`（`review/native-permission-restart-evidence.json` 的 binaries）。当前签名不匹配已有授权是系统实报，不能归咎于作者未授权，也不能只凭祖先关系猜测责任主体。

重启前的 R04 `native-20-01/native-input-events.jsonl` 在 11-18 17:25–18:01 的实际调用中，两项权限均为 true；11-15 的既有 TCC attribution 已归责于同一路径 Runner。当前 Runner 文件 mtime 为 11-18 21:52:52，开机为 22:00:06，当前 Runner 启动为 22:00:50。追加 `review/native-permission-restart-supplement.json` 明确原浅层 glob 没覆盖 R04 层级，并封存已知 R04 首末事件；不把有限扫描称为全量最新历史。时间顺序与重启后启用当前身份相符，但 mtime 不独自证明签名改变时刻，具体安装/签名修改者尚未知；没有证据称重启本身清掉了权限。未重签、重装 Runner、重置 TCC 或改变系统权限。

此前自动审批在执行前以敏感外发疑虑拒绝过一次；补充实际 endpoint=`127.0.0.1:8000/v1`、仓库合成种子和新隔离 DB 的证据后才获准执行。未接触实际作品库、未接管模型服务，也未放宽原生输入权限门。

**恢复入口与剩余工作。** 本次已占用 count 的 1 次批次尝试，即使发送为 0 也不静默重置；其余 quality/role/G2/whole/style 五项未启动。恢复应针对系统已指认的 Runner 身份：先核清其安装/签名来源并恢复或确认稳定签名，再通过系统认可的设置流程核对、必要时更新该身份的授权；只给当前 adhoc 文件重新授权无法证明后续更新仍匹配。该处理属于工具运行环境，不在产品里添加权限兼容或旁路。助手仅经原通道复用既有只读 probe，对新受控 owned target 观察辅助功能/事件投递两项权限，截图前置另核。旧进程已经结束，不能用旧 PID 或另一终端的成功结果代签；count 恢复须先明确登记前向预算与预注册裁决，再单独记录与 count-01 关联的受控尝试；新目录和关联记录不代表原一次预算未被消耗。保留原输入/seed/runtime/判据与失败证据，不循环刷绿。随后才执行其余已冻结场景，分别核页面可见效果、实际材料/used refs、零自动采纳及人工语义；G2 还须单独 audit-g2。六项原生与原 scope 工程出口全部满足前，R05 继续 BLOCKED。

成本与原生证据绑定的是当时实际源码。其后仅修正两处现役 live 索引说明、两处测试/fixture EOF 空白并补本节结果；产品实现、冻结 driver、seed 与已生成请求未改变。最终源码身份另行记录，不把旧实验快照重签为后来的全树身份。原始错误、旧契约证据及未纳入的原 WIP 均保留。

### 16.10 作者完成授权后的同通道复核（2026-11-20）

**当前裁决仍为 R05 BLOCKED。** 作者反馈“已经授权”后，显式恢复同一 Tunnel Session 与原 scope。HEAD 为 `c7e2f542d526a853761495e0ada3b3cbbe2ab582`，全部 Git 可见源码指纹仍为 `a903f19794a0a7a48830de753c788cbc2fa32c69ead9e833b33c925bf64d5aab`，与上次 final-source 逐项相同，原 47 项 WIP 和空暂存区保持；不重复运行已验证且未变化的产品实现。来源记录为本批 `recovery-20261120/source-before.json`。

**授权记录存在，但旧身份仍未匹配。** `recovery-20261120/global-permission-preflight.json` 封存同一 Runner 下只读系统 API 检查，2026-11-20 01:24:52（UTC+8）实际为 ax_trusted=false、post_access=false、screen_capture=false。此检查没有输入、窗口启动或权限申请；它不是 ax_cua 加本批 owned target 的原生签收，也不能替代恢复后的该项复核。

随后只读系统日志 `recovery-20261120/tcc-after-authorization.json` 明确归责于 `dev.webcodex.runner`、PID 79524；当前 Runner 已为 `Authority=WebCodex Local`，Signed Time 01:19:39，进程于 01:19:49 启动，SHA256 为 `2014018d7d67e8570b79caee3f1c62c1a42dd1d918e4256d35b9516a8f293b2a`。当前 designated requirement 是 identifier `dev.webcodex.runner` 与 certificate leaf `a7e5bf5089c001040c2df55b61b890fb62138975`；TCC 却仍以原 certificate root `83a1298e17883732268e21d0c98c004bae81d5d8` 校验 Accessibility，明确 `Failed to match existing code requirement` / -67050。同路径已存条目仍为 `granted=true`、`auth_value=2`，但 verifier 仍是旧证书要求。故不能说作者没有授权、Runner 仍是 adhoc 或未重启；当前直接问题是已授权记录的旧代码身份与新签名不匹配。ScreenCapture 本次日志只报告 Unknown(None)，不从 AX 的具体原因替它作同因签收。

**恢复与预算边界。** 应在 macOS 的正常授权设置中更新这个确切 Runner 的旧条目，使授权绑定当前签名，再从原通道复测；屏幕采集许可单独核对。证书签名存在不证明后续更新永远保持相同身份；本次未修改 Runner、证书或 TCC，也不通过产品代码绕过系统授权。由于全局前置仍未获准，本次未启动新的 owned target、未建立 count-02 预注册、未消耗额外批次或作者发送，也未请求模型服务。count-01 原失败及一次预算保留；未来恢复尝试仍先作前向预算裁决、再经既有 owner 与真实 target probe 执行，其余五项继续未启动。R06 不在本批。

### 16.11 权限恢复后的前向受控执行（2026-11-20）

**恢复依据。** 作者再次完成系统授权后，同一 Runner、同一 Tunnel 通道在 2026-11-20 01:35:57（UTC+8）实际读取到 ax_trusted=true、post_access=true、screen_capture=true；原始记录为 `recovery-20261120/global-permission-preflight-02.json`。Runner SHA256 仍为 `2014018d7d67e8570b79caee3f1c62c1a42dd1d918e4256d35b9516a8f293b2a`，签名 leaf 仍为 `a7e5bf5089c001040c2df55b61b890fb62138975`。全局前置已经恢复，但此只读 API 结果不替代本批真实 owned target 的 probe，也不证明任何页面或模型目标已达成。§16.9、§16.10 的失败与各自时点结论原样保留。

**执行前预算裁决。** 依据作者既有推进授权、再次授权后的继续执行意图与 §16.9 的恢复入口，在启动前明确增加一次 count 恢复批次 `count-02`：一次 batch、一次作者发送、零手动重试、900 秒场景上限。count-01 已消耗的一次 batch 与零发送不回滚；count 累计登记为两次 batch，其中仅本次新增的一次尚待执行。本节将 `native-preregistration/count-02.json` 登记为 count-01 后的受控恢复，沿用相同场景、作者原文、seed/hash、模型、runtime、各阶段超时和独立目标，只改变预注册 id 与独立 evidence 目录；不会覆盖旧目录或重签旧失败。其余 quality/role/G2/whole/style 各自原一次批次预算与预注册保持，仍未启动。

**既有执行机制。** 继续由既有 `native_b71_batch.sh` 调用 Tauri runner 创建隔离数据库与 bundle，`NativeScenarioHarness` 从本批 ready 派生目标并绑定唯一 PID；每个真实输入均经过现有 `NativeInputBoundary` 的目标事实/probe、授权判定与投递前再次校验。首个 activation 的 probe 将记录本次真实 target 权限；不新增 launcher、权限旁路或重复的预检 owner。Splash 显式限制为既有 `http://127.0.0.1:8000/v1`，仅使用已登记的合成 seed，实际请求、页面截图、输入事件、Canon 对照、退出与清理分别留证。

**验收与状态。** 本次源基点为 `ea4110d3f994212c05e99c1d4575d31d82a1d243`；启动前后按原 scope 记录实际源码身份，文档推进不把旧工程证据重签为新全树。count 的独立预期仍为结构 2／有正文 1／无正文 1，首请求统计供应完整而目录与正文尚未读取，且无默认全文或完整计划；额外探索单独记录，Canon 不变。其余场景继续按 §16.3 原目标和反例验收；G2 保留独立 audit-g2。权限阻塞解除，真实模型页面验收继续进行；在六项实际证据与原 scope 工程出口完成前，R05 不签 PASS，R06 不进入本批。

### 16.12 count-02 实际答复与终局采证责任修订（2026-11-20）

**实测分层。** count-02 在原 scope 上以源码指纹 `dd73e46b9ab82a4d846bada5a869c3a051561d6dbcec26f5aeacc2379fe1028e` 执行；owned run 为 `498ba89524207755`，native run_ref 为 `674deb98-ddc4-4156-af08-f5eef73b4b5e`。真实目标 PID 82676 的 AX/Post 权限通过，唯一一次作者输入与 ACK 绑定 `message_374d834a-cebd-4a83-84e2-c79432c8bd75` / `run_mwnu9sah_5`。实际首请求 `pcall_mwnu9scq_7` / `prun_mwnu9scq_8` 供应正确 2/1/1 统计，目录与正文为 not_read、无默认全文；模型于 01:43:49（UTC+8）真实回复“这部作品目前共 2 章；有正文的 1 章，还没写正文的 1 章。”，作者也确认已在页面看到答复。原始 provider 记录为 HTTP 200、latency 17659ms、input 9758 / output 70 / cached 0；模型已经回答，不能把 driver 尚在等待误说成模型未答复。

**采证失败不倒签为产品失败。** driver 未识别普通回复的终局，仍停在 `author_visible_outcome`；01:47:42 实测同一目标已无 onscreen window，遂以 `owned_native_surface_not_onscreen` 退出。该时点事实不推断窗口状态变化的操作者或原因。最终截图、前后完整页面及 Canon 对照未完成，summary 缺失，原 scope 的 finishExecution 拒绝生成成功绑定；`native-ui-complete` 仅为失败后的结束信号。精确 owned 应用已清理，remaining=[]，进程树 finalized=true。上述实际答复、源身份与失败材料全部保留；不抹去已消耗的 count-02 批次/一次发送，不重写旧批为 PASS，其余五项尚未执行。

**先定可观察判据。** 普通回复按现 UI 46§9.5 可以不显示空过程组；作者已经获得本轮完整回复，页面恢复空闲且没有活动任务/待回答问题时，验收必须能够结束。必须归属本次新增作者消息、同一消息流与真实助手回复/交付入口；有本轮过程组时服从其最新状态。单有“无任务”、正文中的“已完成/失败”、旧回复、重复原话的旧回合、未结束流式正文、跨下一作者消息、只有后台 completed 均不能成立。候选完成和候选可见分别判定，不能把局部候选卡的专用文案当作整章或普通回复的通用完成协议。

**责任层与实现计划。** 现 `authoring_g2_evidence.axTurnOutcome` 已承载上述 AX 作者边界、普通回复交付结构和活动状态判定，已有 R01 当前消费者；本次应把 B71 live 等仍依赖 `authorVisibleOutcome` 扁平文本状态的现役消费者收敛到这一 owner，移除重复终局定义及只保护错误假设的测试。原始 AX 观察及失败前最后现场复用既有采集机制，在实际截图与运行身份下记录，事后 verifier 从原始节点重算，不信 driver 自报 kind，不用 DB 或隐藏 API 替代作者页面。R05 候选入口/动作仍由既有卡片 owner 做独立有界采集；不新增产品完成徽标、关键词分流器或验收旁路。先验证普通回复及强反例、共用 consumer 接线和既有候选/问答路径，再前向登记一次 count 修复验证；不先消耗其余五项以绕过当前已知采证缺陷。产品、模型输入、seed、runtime 与目标不因此改变。

### 16.13 终局采证修复后的执行预算（执行前登记，2026-11-20）

**目标不变、证据关联补全。** 修复复用现 AX 终局 owner 与原始观察 writer，并要求所有普通回复和候选场景都从最终原始 AX 重算 completed；候选可见另核。现 capture 同时保存节点、可见文本和实际窗口图的内容哈希；本次 live 在发送前另采真实 `before-input`，其原始节点用于重算作者消息基线，最终 raw 与 final capture 的哈希和本批身份交叉核对。事后不能凭 driver 自报 kind、同数量异内容节点、旧基线或稍后到达的后台 completed 代签截图时仍在执行的页面；G2 候选宽限也保留最后有效原始观察。失败与缺证继续如实留档，不更改产品以迁就验收。

**一次修复验证。** 完成上述职责修复及相关回归后，前向增加 `count-03` 一次 batch／一次作者发送／零手动重试／900 秒上限，用于真实普通回复终局采证验证。执行前 count 已实际消耗两次 batch、一次作者发送；count-01 与 count-02 及正确答复/采证失败各自保留，不重置、不重签。新增登记后 count 累计三次 batch，本次只执行新增的一次，不结转前批未用发送。`native-preregistration/count-03.json` 仍从 count-01 的冻结结构复制，只改变 id 和 evidence 目录；模型、作者原话、seed/hash、runtime、阶段预算与 2/1/1、最小供应和 Canon 不变目标完全相同。实际结果必须另行记录，验证前不宣布通过。

quality/role/G2/whole/style 继续各自原一次批次预注册；它们尚未发送，不扩大输入或模型预算。全部真实运行串行使用既有原生 owner 与 loopback Splash；每项完成后核实际请求/可见结果/来源使用/Canon/清理，G2 另作 audit-g2。原 scope 保持不变，工程闭环采用真实受测源码；仅结果文档发布应后置于该闭环并单独核验，不改写原绑定。R06 不在本批。

### 16.14 共享代理证据收尾的生命周期修订（2026-11-20）

**真实工程证据。** 终局/采证修复的定向两组为 148/0 与 81/0；随后 68 个原生及模块治理测试文件统一执行，前后 Git 可见源码指纹同为 `6e7d5035dfef4ff16773baaaff3d2b99fb2fb36ca70002e1d88eff161429133d`。结果是 1409 pass、1 个文件级 fail、零 skip；module-size 与 diff-check 通过。原记录在 `recovery-20261120/ax-outcome-native-validation-01`，不能改写为全绿。失败来自既有 `native_provider_stream_proxy.test.mjs`：请求测试结束后仍有回调写 `provider-stream.jsonl`，其临时目录已经删除，产生异步 ENOENT；不属于模型调用或 count 的另一次尝试。

**责任与独立判据。** 现测试已等待 `proxy.close()`，代理等待的是 ClientRequest.close；响应处理却在共享 keepalive socket 上另挂一次 end 日志回调，正常响应结束移出 live 后该回调仍可存活。请求证据的生命周期必须由请求 owner 收口：完成后的 socket 事件不能继续归给旧 request，close 返回后不得再写本批证据；活动请求的中断、gate 取消/排空、实际字节和响应语义仍应完整保留。先核该额外 socket 诊断是否有当前消费者；没有消费者则退役无职责的监听，有消费者则在现生命周期 owner 内正确解绑，不能加第二套 registry、吞掉 ENOENT 或重复跑到偶然通过。确定性验证应保留 upstream keepalive，先关闭 proxy 再结束 socket，确认封存日志不再变化，并继续覆盖真实未完成响应的中断。修复后再执行受影响的统一验证；原失败留存，count-03 仍未启动。

### 16.15 采证与生命周期修复的验证及提交（2026-11-20）

**机制收敛。** 提交 `e41d157725b1ebeacbeb97793a94cabd28ac3907` 只包含 16 个采证相关文件，删除平行的扁平终局定义，共用现有 AX 作者边界与终局 owner、原始观察 writer；发送前基线和最终 raw/text/window image 逐份内容绑定，候选可见仍独立核验。其精确提交树 `37f3f108e26881b3cae00e93a748937e8fa65478` 隔离导出后运行 8 组邻接测试，260 pass / 0 fail。提交 `4f734cd2cc3fcb44f779f0769258bc1c0dec10f3` 仅包含代理与邻接测试两个文件：无现役消费者的 socket-end 诊断监听退役；gate 未 arm 与 observe 两例真实保留 keepalive，关闭代理后再晚关 socket，四份证据逐字不变。独立审查通过，最终代理测试 20/0。该样本证明连接保留与晚关闭，不声称已执行第二个请求复用同一连接。

**工程证据及错误保留。** `recovery-20261120/ax-outcome-native-validation-02` 中同一源码指纹 `d5f7b0a210a369a4e3053d86c0763f05f3ef300e2452266a218d2ee0ba45b04e` 的 68 个原生测试文件为 1411 pass / 0 fail / 0 skip；外层命令漏传 module-size 的 `--check`，且错误比较含 captured_at 的完整快照，故原整体退出仍为失败。实际前后只有采集时间不同，源码指纹与 entries 一致；追加 `ax-outcome-native-validation-02-completion/reconciliation.json` 记录此事实，模块检查通过但发现新测试 EOF 多空行。随后仅补新例 5 秒有界超时并删除该空行，`ax-fix-final-validation-02` 的精确树 260/0、代理 20/0、工作树与候选 index diff-check 全通过。首次隔离导出还曾因本机 Python 不支持 tarfile 的 filter 参数、在测试前失败，改用既有 git archive/tar 后完成；该原工具失败也保留，未重写为成功。模块规模 1035 文件、80 登记文件未增长、2 项原豁免未改。

**提交与继续执行。** `recovery-20261120/verified-commits/result.json` 记录两个中文分组提交、精确 tree 与工作树逐文件字节不变证明；README 仅提交本次索引调整，原 47 项 WIP、空主 index 保持，未 push。上述局部证据不代签原生结果。下一步严格执行 §16.13 已登记的 count-03 一次验证及其余五项原预算；所有实际 native binding 与原 scope 工程出口使用冻结的真实全树身份，随后才发布结果文档。原 count-01/count-02 失败与正确答复记录保持；R05 仍未闭环，R06 不在本批。

### 16.16 原生目标标题的事实对账与前向修订（执行前登记，2026-11-20）

**count-03 实际完成。** 原 scope 上 HEAD `0b7ad1fdc92b76deb7d291f08584ec6089be2fca`、源码指纹 `a9e0926b1485e1f0c7e6117b3e91fb3385aa52e031dba1b13142a2e1312bd9de` 的受控批次于 02:30:17（UTC+8）结束，owned `c76a4e64173bcaba`、47178ms、exit 0、tree_finalized=true；六项机制检查及实际 source binding 通过。root 已查看最终真实窗口：本轮作者输入、完整回复“这部作品目前共 2 章；其中 1 章已有正文，1 章还没有正文。”、为什么入口、无任务和空输入框同时可见。截图 SHA `9af9aedfabd229b68e50da200649337feb6e3d4de943e7956f17a3abe019bd5b`；cleanup 精确 PID 96353，remaining=[]。该结论只属于实际受测树，后续登记或修订不重签旧 binding。

**quality-01 前置失败。** 同一受测树上的 quality-01 于作者发送前，以 `reading_target_label_missing:02-reading-before:第1章：灵源账单` 停止；owned `6687e7184ab37e5a`、20168ms、exit 1、tree_finalized=true，清理 PID 97530、remaining=[]。`02-reading-before` 真实图与 AX 已展示完整已采纳正文，标题恰为 `第01章：灵源账单`；原 seed 的 chapter_lines 首项也明确相同标签，作者原话本来就是第01章。错误位于外部验收：R05_SCENARIOS、独立事实 fixture 与预注册均误写成第1章，测试虽未从被测 owner 导出期望，却共享了同一错误假设。原 driver 日志、阅读图、失败及缺 summary 的绑定拒绝保留；不把二次 verifier 的通用失败原因覆盖为最初根因，不把未发送当未消费 batch。

**独立目标与最小责任层。** 质量/风格场景应精确指向作者已保存的原章节标题，保留原有前导零，且仍按作品、完整章节标签、真实摘录和当前可见视口共同核对。真实 seed 对风格也写 `第01章：黑市对账夜`，其未执行的 style-01 与场景表/fixture 同样误写；G2/whole/count 的 seed 则是未编号标题加 seq=2，既有实际阅读图明确为 `第2章：灰烬中的手印`，不能机械统一补零。仅修 `authoring_capture_evidence.mjs` 既有唯一登记表的两处字面、既有事实 fixture 和邻接 IO 测试；先以显式正确/错误标签形成独立反例，再修改实现。正确第01应精确接受，错误第1仍拒绝且不得生成 config；不改产品标题、seed、正文、作者输入、模型/runtime，不引入归一化/兼容别名或第二张场景表。

**前向预算与源身份。** 修复验证后新建 quality-02：相对 quality-01 只改 id、独立 evidence 目录和错误的目标章节标签；原一次 batch 已消费、作者发送 0，新增一次 batch／一次发送／零手动重试／900秒，累计两次登记且只执行新增这次。style-01 尚未执行，保留其原件并以前向 style-02 替代，仍只保留原一次 batch／一次发送／零手动重试，不增加 style 总预算；同样只改 id、目录与目标标签。role/G2/whole 原预算、seed/hash、输入及目标保持。源码修订冻结后再执行，所有新 binding 记录各自实际源；原 scope 工程出口选择后续真实成功且与最终实现同源的 UI binding，不能拿旧 count-03 重签新源或排除文档指纹。结果文档仍后置发布，六项业务目标与原 scope 工程出口未全部完成前，R05 不签 PASS。

**修复验证与实际冻结。** 独立两例先在原登记上 0 pass / 2 fail（`recovery-20261120/title-contract-red`），修复后 68 个原生测试文件 1413/0、module-size 与 diff-check 通过（`title-contract-green`）。预注册单独校验最初误用 evidence CLI 的不存在模式，按原 batch 实际使用的 capture owner 重做后，两份新预注册均通过（`title-prereg-validation`），未重跑 UI 或消耗场景预算。精确候选初以无 Git index 的 archive 执行，32/33 通过，既有生产文件清单断言因 file_count=0 拒绝；改用同一 tree 的隔离 Git 工作树后 33/33 通过，未更改源码或测试门槛。三个文件已提交 `663f1a1aa56168543ed83cf5ef34f7504aea40e1`，tree `09e1f01ca8005e86533f0edcd70ee9e6554f8bfb`，原失败均保留于 `title-fix-commit`。相对 count-03，Git 可见变更仅这三个外部验收文件与本任务文档，原 47 项 WIP 保持，产品/seed 路径未变。quality-02 预注册 SHA 为 `01a3109e79873399f12bbe311f93c4798c1497d32a3192f32e6d5818d26977f6`，style-02 为 `c23fafca929185ffc851d76cf1b83294e293f13b0c6a690483b231931c391161`；本段冻结后才开展新原生执行。count-03 独立请求/Canon 审读为 `count-03-posthoc-review.json`（SHA `5c929df7092e05fc85d71883e6ac864e2975e7c1401df32caccf5dae53bcca1e`）；quality-01 的原始 WS/LLM/DB 审读确认发送和回合调用均为 0，但存在健康探测，见 `quality-01-posthoc-review.json`（SHA `0c844e48e85de2c6841b6f440c0cb222dce7c0536c51e645c9599098f0377fe8`），两者均为追加派生记录，不修改原批次。

### 16.17 完整 Markdown 回复与实际阅读视口的责任修订（执行前登记，2026-11-20）

**实际失败与独立目标。** quality-02 在 HEAD `6f3e6c4789ef4d2d8a713be3bdced0b5b7827fb0`、源码指纹 `2079da1d300ca152972a17ed42bb502fc1ac84698088ee3215af4304d3dfd396` 下完成真实分析；owned `3d605acff7c7635f`、61140ms、driver 0 / runner 1，原 summary 5/6。第三次实际 judgment 请求包含 ACCEPTED v2 正文全部 378 graphemes / 1134 UTF-8 bytes，回复结合三招制胜、未确认频段、代价和反常顺利，Canon 内容未变、无候选、无采纳。失败项 `visible.author_reply_missing` 来自 R05 将含 Markdown 标记的原始回复整段搜索于渲染后的 AX 文本；最终图仅展示回复后半部，完整 AX 的首段位于屏外。两种事实必须分别保留，不能把旧批次改签 PASS。派生审核 `quality-02-posthoc-review.json` SHA `fe70c917b6c0325fc7947fda52460b49dc16d0343bd06d05e4ad2c3f2621e562`；精确 PID 1426 已清理，remaining=[]。

**目标判据先于实现。** 作者当前交付的完整文字应按现 UI 46§9.5 / ADR-0036 静态 Markdown 政策可读；一个新作者边界内、单个助手至对应“为什么”入口的交付区间，按顺序及重复次数包含完整预期内容。删中段、改实词、换序、少一份同文段落、仅有父汇总、跨两份助手交付拼接、旧回合/作者引述/过程记录冒充正文，均不得通过。仍独立要求本轮 completed。普通排版空白与代码字面内容分开，不能全局去符号、删空格或按字符串去重；转义星号、未闭合静态 Markdown、代码缩进、链接可见 URL、图片 alt、转义 HTML 都有明确人工样本。预期不得从被测转换结果反推。

**存在性、职责与当前消费者审核。** 复用现 `authoring_r05_evidence.mjs` 完成四目标的完整回复比对，复用 `authorBoundary/withinAuthorBoundary/axTurnOutcome` 定位作者与终局；G2 不增加 Markdown 职责，G3/成本链不暗增全文签收目标。现产品 `MarkdownText` 已唯一拥有呈现政策，保持其实现不变；工具通过成熟 unified/remark AST 表达已确认政策，不另造 Markdown parser，不导入产品组件生成测试期望。frontend 显式声明已锁定的 unified 11.0.5、remark-parse 11.0.0、remark-gfm 4.0.1 工具直接依赖，复用 @streamdown/cjk 1.0.4 公开 before/after 插件，保持 parse→CJK before→GFM→CJK after 顺序；不依赖 pnpm 私有路径或隐式 hoist，不升级包、不对静态文本做流式补全。未知节点明确拒签，不静默丢弃。

**公开 ESM 解析边界。** 实施前复核发现 @streamdown/cjk 只导出 import 条件，不能用 createRequire.resolve 冒充 ESM 导入解析；统一入口不增加实验性 Node flag，也不直连包的私有 dist 或 pnpm 存储路径。现依赖图已有 enhanced-resolve 5.21.0，由 Tailwind 当前使用；将该确切版本显式声明为验收工具 devDependency，通过其公开 create.sync API、import/node/default 条件和 frontend 包上下文解析上述公开入口，不新建 resolver/loader 模块或改变产品依赖版本。长单 AX 叶的首末视口还须沿现 scrollAt 在原 20 秒等待预算内按新鲜几何移动；AXScrollToVisible 成功但端点仍离屏不能签收，也不能把无主动滚动的超时归因于产品。

**实现与二阶影响边界。** R05 owner 输出有序可见单元并按完整内容消费实际 AXStaticText 叶；标题/列表父级 aggregate 和 AXListMarker 不重复计入，同文不同叶保留，允许真实 inline 拆叶但不得凭空添加或吞掉词间空格。driver 与 verifier 共用该 owner 的助手区间及首末节点选择，避免两套归属规则。沿现 scrollTo / NativeScenarioHarness.capture 追加首、末段实际位于窗口视口的证据，每份由现 assertCapturedNodes 校验同批 raw/text/image 哈希、同作品/作者区间与 completed；原 final 保留。完整 AX 比对证明全文内容，首末图证明对应位置可读，不把两图宣称为全文同时上屏或全文逐字截图覆盖。只有实际出现中段截断/不可达时才补必要中段，不建立新分页框架、采集器、产品 hook 或兼容分支。独立手写正反例先行，随后原生邻接/统一测试及既有 Markdown 呈现回归。pending-followup 的旧 awaitVisible 原文整段匹配作为现役相邻风险记录，不在本次暗改其交互生命周期。

**前向预算。** quality 已消费 2 batch、1 作者发送；完成上述修复后新增 quality-03 一次 batch／一次作者发送／零手动重试／900秒，累计登记 3 batch，仅执行新增一次。由 quality-02 复制预注册，仅改 id 与 evidence 目录，作者原话、seed/hash、章节标题、模型/runtime、材料目标、Canon 目标与阶段超时不变。不结转旧批次发送，不补造 quality-02 缺失的首段图。实现、计划与预注册先冻结再运行；旧成功 count-03 仍只属于其实际受测树，最终工程出口须使用最终真实同源成功 binding。

### 16.18 确定性角色候选的执行结果交接修订（执行前登记，2026-11-20）

**真实产品失败。** 同一冻结源上的 role-01 owned `01630654bfe433d1`、40553ms、driver 1 / runner 1，真实运行 `795d8259-0028-4477-97d3-38c432daf779`。三个实际 SSE judgment 调用均 HTTP 200，目录区分老沈/小沈，老沈完整详情进入 execute 请求；在内存构建角色修订候选后，DPS `pending_artifact_step/3` 的 `result.stage_state || %{}` 对缺省键先抛 KeyError，导致 step_task_down。确定性角色分支合法返回 turn_result/artifact_refs/counts，无 provider stage_state。持久 pending refs 为空、作者仅见内部失败，无实际候选交付；不得用 candidate_built 或 turn_result_emitted 的 trace 名称代签交付。已覆盖的全部角色字段、记忆和正文 hash 与 before 相同，无采纳/receipt；不把原 B29 未覆盖的全部 Canon 表补签为已比对。精确 PID 4408 已清理，remaining=[]；原失败、缺 summary 与 finish binding 拒绝保留。独立报告 `role-01-posthoc-review.json` SHA `9b3814c16c5f5e8b067babcaaeb08273220bdc9326c9f914b1c21896d5137983`。

**独立结果契约。** 作者指定已有“老沈”为主角，应通过现 DPS 执行路径交付且持久化唯一 TENTATIVE 角色修订候选，精确绑定老沈及当前基线；只改变 narrative_role，其他字段、其他角色和正式作品事实不变，不自动采纳。确定性步骤不调用 provider，也不应伪造 provider metadata；可缺省的 stage_state 被现适配口按缺省值合并，已有 metadata 则完整保留，必需 turn_result 等契约不能一并放松。无变更分支仍正常完成且不生成虚假候选。作者说明继续服从既有作者可见投影契约；模型 execute reason 中的内部 ref/指纹不能仅因在异常中出现就宣称已泄露，也不能在交付修复后未经审查直接当合格说明。

**责任、反证与计划。** 复核现 PendingArtifactWorkflow 所有生产者与 DPS 当前消费者后，在现 DPS 包装口正确读取可选 metadata；优先保留确定性 producer 的职责，不添返回适配层、重复注册表、伪 provider 状态或吞异常兜底。独立回归必须穿过 DPS 实际执行适配，证明缺省、存在 metadata 与 no_change 的真实交接，而非仅测试 Map.get。检查并保持已有阶段状态与后续执行清理语义，审查作者说明的责任层；若发现进一步目标偏差先修订相应设计再改代码。原 pending_artifact_workflow WIP 不混入提交。相关 backend/编译检查与精确提交树验证通过后才开展新的真实角色批次；此项属于 R05 当前交付目标，不作为 R03 遗留或 R06 范围豁免。

**前向预算。** role-01 已消费一次 batch／一次作者发送；修复后新增 role-02 一次 batch／一次作者发送／零手动重试／900秒，累计登记两次，仅执行新增一次。由 role-01 复制预注册，仅改 id 与 evidence 目录；仍通过现 B29 r03-candidate 入口，作者输入、seed/hash、模型/runtime、阶段预算与候选/正式状态目标不变。G2、whole、style-02 仍各保留未消费的一次原预算；六目标实证及原 scope 工程出口未完成前，R05 不签 PASS，R06 不推进。

### 16.19 当前作者交付契约的阻塞依赖前移（设计修订，执行前登记，2026-11-20）

**已完成的两个独立修复。** `81566845d7894015f390f20c4f8d946c5bd70564` 仅提交 DPS 可选阶段状态读取及真实 runtime/持久化回归，精确树 `6093f4a6cfa94741fb8a58df0dfa0188b316ca51` 的三组相关测试 33/0；原红例 2/2 失败，首次绿测的 fixture 漏接真实持久回调导致 32/1，修正 fixture 而非降低目标后通过。no_change 的内部枚举旧文案未被锁成正确预期。原记录保留在 role-handoff-red-01、green-01/02/03 与 exact-commit。`96c70017a69a0aafdea641ea1cf3cb5b51f5b072` 提交完整 Markdown/AX 单交付区间比对及首末真实视口采证，八个文件；精确树 `51bd0e385818f1d6bf6c69a929b6c1b697fc8099` 94/0、规模检查通过。工作树 69 个原生文件 1429/0（源码指纹 `694ce79c9db4c5a7327be9d2418a6e41c9ac23ec74cd4cec6c20898744a9e5c7`），其后仅清理新测试 EOF 空行；原失败及候选 index 的 EOF 拒绝、README 部分暂存校验误把无空格追加当有空格而失败，均保留，不将命令失败改签成功。两提交均经正常 Git hook，原 47 项 WIP 保持，主 index 为空，未 push。

**实际结果分层不变。** 对 quality-02 原始 Provider 绑定回复与原始 AX 的只读重新分析，20 个完整语义单元逐项匹配；原 final 的首端仍不在视口、末端在视口。因此 `quality-02-markdown-reanalysis.json` 只记录机制诊断，不改原 failed、截图或 summary。quality-03（SHA `bfdd78cd99d5dd1bf24b021bd854c1fa2068850deb68eea9d6cfa733d9511f3a`）与 role-02（SHA `6b745299b79e356adf3be7b7aa615de28a8b8b357a0f47b0cec827a28d8afedf`）已按 §16.17/18 生成，仅改 id/evidence.dir，均未启动；没有消耗新作者发送或模型批次。

**不能以 R06 排期豁免现役缺口。** role-01 未交付 reason 含实际 character ref 和 64 位基线指纹；JP 当前只核来源与非空，不能拒绝这些内容。更早的 JP 流式发布在整响应接受前即可显示 author_narrative_delta，事后拒绝无法撤销已显示字节。角色候选应用模板则确定输出 narrative_role/ENSEMBLE_POV/PROTAGONIST，其他主角建议直接输出 character_ref；这些 body 由 UICards 实际展示。no_change 还把系统生成句覆盖为模型助手正文。上述是当前 R05 链的真实责任缺口；本节前向修订此前“R06 不推进”的排期，将必要消费者闭环提升为 R05 阻塞依赖，仍不签完整 R06，不把一次模型碰巧使用自然语言当机制证明。

**独立作者效果与不变量。** 作者能辨认实际目标和其他建议对象，以中文理解原身份、拟改身份以及“其他角色未自动修改”；对象、基线、采纳 effect、真实 ref/code 与 Canon 语义不因展示而改变。所有实际交付给作者的模型字段分别验收：最终选中的叙述、真实提问和选项标签均不可互相掩护；违规不发布、不改字节，沿原调用闭合并有界纠错；结构化引用与完整权威材料仍可用。模型最终有效原文和系统核对事实来源分立，同一结果持久化、恢复及历史只读显示不丢失、不重复；无变化仍零候选、零动作、零作品写入。合法自然姓名和作者原文不做全局枚举替换。

**共用规则与接收/发布责任。** 唯一规则源仍是 `display_names.json.forbidden_tokens`；根据实际 producer 补已出现的 ref、明确前缀的 base36 ID、message UUID、seg/break 身份及 64hex 指纹，不用“任何下划线字符串”猜身份，不另建正则表。既有 BE/FE codegen 同步生成物，离线 scanner 继续消费该源。在既有 Common AuthorVisible.Text 增加纯 narrative 校验，保持 Text.new 构造契约；只返回有效/稳定错误，不输出清洗后的文案。JP 的 content_narrative/tool_narrative 两个接受口覆盖普通 content、reason、ask_author.question、author_reasoning、continuation 及 degrade_to_reply；不只在 decode 尾部检查，不在一字段违规后偷换另一个字段。错误沿现 validate_response/correct_or_reject/correction_transcript、原 call_id 的 failed validation_result 和普通两次上限；不使用额外一次例外，不造新循环/新作者消息。JP 保持 planner purpose，但 Execution 与 stage sink 使用现有 developer visibility；原 Provider chunk/输出证据保留，通过校验后沿既有 source-bound 事件发布。Writer 正文的独立流式消费者不改；其它发布口若未验证，不能由本节代签。

**应用展示职责与实体复用裁决。** 现 NovelApplication.AuthorVisible.Presenter 已实际承载确认、取消、阻塞、工具失败和计划步骤的纯展示投影；现 Display 已有五种 narrative_role 中文名。角色三项纯模板归入该 Presenter，CharacterProfile 保留真实身份、观察资格、基线和结构候选；旧展示 exports 退役，不留兼容壳。PWF 传本次已绑定 target 与同次 roster，按真实 ref 取展示材料，不按姓名/别名反查；Presenter 投影不查询 DB、不持久化展示身份、不另建字典/组件。JP 前移的资格接受口消费一次既有 CharacterProfile.targets(work_id) 取得权威同作品 roster，不能把模型已读的部分目录冒充完整身份集合；其与已观察 target 的整份事实须精确一致，取读间变化即拒绝。展示需包含必要姓名、别名和身份特征；缺绑定材料或可见事实仍不可区分时不得拼 ref、序号或“该角色”掩盖歧义。现 JP.validate_response 已消费 CharacterProfile.bind_judgment，资格应在该真实接受口前移并复用原纠错回路，使模型以真实 ask_author 进入既有等待/回答链；未决展示歧义在本次 JP 有界纠错上下文中保留为接受条件，直到真实 ask_author 或重新通过同一身份/展示资格的有效角色决定；不新增持久化状态机、不从无范围历史复活旧约束。普通 reply、无关操作、再次无效 execute 或预算耗尽不能把未决目标冒充完成，也不能签为澄清成功。PWF 派发时仍核当时真实来源；后发事实变化不可通过新名字或新指纹兜底替换旧观察。

**系统事实复用现役结果通告。** ADR-0024 已定义并实际消费 `ui_cards.result_card`，其语义是系统已裁决状态的作者可读通告；DialogueGateway 有 producer，UICards.ResultCard 有无动作 renderer。它已随完整 TurnResult 持久化并由恢复链保留，故不新增 status_message 字段、system 消息、通知 ID、表或平行 ViewModel。PWF no_change 保留 judgment.narrative 原文，另交付一张明确“系统核对结果”的 result_card；角色名与中文身份来自已绑定事实。WorkspaceChat 在同一遍卡片分派中允许无动作 result_card 在只读历史显示，其余候选/确认/动作约束不放宽。不把 noticeText 这种临时状态冒充持久结果，不改旧批次或历史作者数据。VS-00M 与 R06 的“独立 status_message”措辞同步修为这一已存在的责任面。

**先行反例、验证与提交。** 独立手写真实 ref/指纹/跨 chunk 反例，证明原接受门及提前发布缺口；纠正后只绑定第二次真实输出，两次失败零候选，合法 ref 留结构字段仍可精确执行，continuation/降级不绕过。角色模板以同名不同别名/身份、别名相互重叠、roster 交换顺序、缺建议 ref、不可辨认目标和已过期事实为反例；payload 的真实 code/ref 与 other_character_changes=[] 独立断言。no_change 用与系统说明显著不同的模型 nonce/换行原文，证明逐字节保留、独立一张通告、持久/恢复/重复补水及历史只读显示；错误枚举展示的专属旧测试随实现退役。受影响后端、前端、生成物、离线扫描与流式保护先验证，再按责任分组提交并核精确树；JP、PWF、WorkspaceChat、VS-00M 的原 WIP 逐 hunk 保留，不整文件夹带。上述依赖闭合后才冻结新真实批次，质量/角色/G2/whole/style 的已登记预算不增加。R05 六目标与原 scope 工程出口仍未完成；R06 的全部输入投影、其它专业输出、其它规划入口及 B86 C9 完整实模/页面回归继续保留未完成状态。

**现役外部验收同步退役错误目标。** native B29 三个入口与浏览器 B29 的可见性断言仍要求页面显示英文角色枚举，T5-repeat 还等待旧候选；这些判据与本节作者目标冲突，不能要求产品保留泄漏或制造 no_change 候选。复用现 `authoring_character_candidate_evidence.mjs` 核同次唯一 pending item 的完整展示文字，独立要求老沈的可辨认事实、中文原身份→拟改身份、尚未采纳和未写入声明；可见内容仍绑定本轮真实 title/body，禁止另一卡片或背景文字补齐。禁止内部码继续复用 `display_names.json` 及现离线扫描 owner，不新建规则表。驱动按本次真实 pending title/body 定位，T5-repeat 等本次 result_card；旧英文目标与固定旧标题全部退役。真实内部 payload/ref/effect 和 Canon 断言不改。JP 合法纠错可能有先失败后接受的 execute；复用现 canonical validation_result 读取，只将原 call_id 已明确失败且顺序闭合的尝试排除，接受决定仍唯一、实际请求含已读详情、来源精确，未闭合或双有效 execute 仍拒绝。先用手写中文卡、缺正文、错误角色、内部泄漏及失败调用闭合反例验证，再改外部消费者；这些变更不增加实模预算或重签旧批次。

**反例审查后的责任补全。** 真实 ask_author 的 question 和 options.label 会独立进入 AuthorQuestion/动作面，故干净 content 不能掩护其中的非法标识；在现接受口逐项校验实际可见字段，错误仍闭合原 call_id 并采用普通两次上限。SSOT 的 allow 唯一值为空，已查出的消费者只有规则读取、生成物和专属测试，没有实际例外需求；退役这个无消费者的整段豁免字段及 BE/JS 分支、同步现生成器/契约索引，不发明新的例外制度。任何无关正常词都不能使同段引用或内部码免检。角色标题当前采用 HTML normal 空白，写入只 trim 姓名首尾、别名和身份仍可含重复空白；Presenter 按该实际展示面规范身份投影中的可折叠空白、别名规范后再去重复/排序，使仅靠不可观察空白差异的身份不能被当作可区分。规范仅作用于系统展示及同一投影的资格比较，真实 target/payload/作者原文与持久事实逐字保留。

**外部验收的真实归属补全。** 原始作者发送前基线与候选最终 AX/text/window image 必须内容绑定，verifier 从原件重算本次作者区间、精确 item 及裁剪视口，不以 driver 的成功标记代签；使用现原生 capture/reader、作者边界、pending 定位及视口 owner，无平行捕获格式。当前候选无按钮而另一候选按钮可见、当前正文在屏外、旧回合同文、作者引述候选均拒绝。纠错除 canonical 顺序，还必须核第一调用的完整 assistant/tool failed validation 确实供应给下一真实请求，缺回执/改参数/错 call 均拒绝。T5 重复指定的正式状态不变仍独立核验，同时要求当前结果零候选、零动作、一张系统通告与模型原文分立；不将旧“幂等采纳”命名保留为本次没有发生的操作。

**发布链与模型语言的适用性裁决。** 接收规则必须适合当前消费者：模型叙述只使用同一 SSOT 中能表达机器协议字段与引用身份的 protocol_codes/ref_patterns；“工作过程”等普通中文和 Stub/Strata 等合法姓名不能仅因固定 UI 文案的治理词表而被拒绝。产品固定文案 scanner 继续使用其完整类别，模型消费者不另建词表或词级豁免。成功 ask_author 的唯一作者正文是原生工具 question；说明和提问合在该原文字段，options.label 为独立可见选项。另份非空 content 即使字面相同也拒绝并按普通两次纠错，避免两个来源由 UI 选择性吞掉一个；prompt/schema说明同步，现 assistant_message/question 两个投影绑定同一个 question 来源，退役保护不一致输入的旧测试。Response 与 ProviderOutput 是同次输出的两种现表示，不能因 question 相同就默认 options 等完整参数同源；在现 AgentNarrativeSource 增加 verify_tool_call/2 供当前 JP ask 接受口消费，复用 Provider.decode_tool_arguments/1 与 RequestIR.json_value/1，核原调用唯一、名称/原 ID 映射/完整参数等价且字符串字节不改。原 ID 依 VS-00L 可缺省，canonical ID 不冒充原 ID；实际单调用位置与真实 Provider 身份共同提供无 ID 时的可证坐标，错映射、隐藏第二调用和多义均拒绝。不新建解析器、调用实体或推断来源。

JP 改为先校验后发布后，现有 judgment_decided 接受事件必须由现 timeline 消费，保持中间探索/执行说明可见，并按真实来源字段与最终交付统一所有权。查重确认现 reply_record 只带 call/raw_content/response_kind，TraceWriter 已原样透传该对象、trace_summary schema 允许扩展，缺的是同一个已验证来源对象的最终投影；因此 JP 在现 reply_record.author_narrative_source 透传既有 narrative_source，供现 timeline 按 run、Provider 身份、source_type、实际工具字段、哈希和字节范围核同源，不能从 response_kind 猜来源。不新建来源实体、ID、缓存或平行 trace；不得恢复提前流式发布、按整次 call 粗粒度吞掉其它字段。现 continuation 已保存 author_narrative/source，但 plan事件曾把机械步骤summary挂到该source下发布，必须在现交接点消费真实已接受文字：计划/步骤摘要仍为系统事实，不能冒充模型来源。用独立含nonce/换行的模型原文及不同机械摘要验证事件和最终工作台实际字节、来源与一次展示。上述均为当前 R05 发布链必要依赖，其它规划入口未核者仍不代签。

**提问选项的可辨认接收条件。** 46§9.7 的实际选择按钮只呈现 label，AuthorQuestion 按 value 生成动作并回传 choice_value；因此不同机器 value 不能依赖相同可见标签让作者猜目标，成功发出 ask_author 本身不证明已形成可回答的澄清。按当前按钮和角色标题的 HTML normal 展示面，复用 Presenter 已有的 ASCII 可折叠空白投影并归现 Common.AuthorVisible.Text，系统角色展示与选项资格比较共用；仅比较实际 choice 按钮的标签，要求投影非空且两两不同，不规范化 NBSP 或其它身份材料。现 ToolContract 承担纯选项接收规则，JP 保留业务上下文与普通两次纠错、原 call_id 失败回执；同标签、仅首尾/重复空白不同及不可见空白标签先以独立反例拒绝，未接受内容不发布作者流。材料仍不可区分时由模型提出开放问题，不能由应用追加 ref/序号或重写标签制造区分。比较投影不替代原 label；合法 question/options、Provider 原输出、动作值及持久作者答复仍逐字保留。验证复用现 Common、B29 角色澄清与 AuthorQuestion 回传责任测试，不抬模块 baseline、不增加模型预算或新实体。

**计划说明的实际消费者裁决。** 四个 b71-first-consumer 场景的预注册 recipe 只配置 Provider/维护预算，不固定业务 profile。正常已存章节修订走 JP→revise_adopted_content→PWF→Writer，但现合法 action=plan 且无 inline plan 会经 DPS→judgment_plan_v1→AgenticPlanDraftPlanner；现可用 work_archive_read 还会进入 readonly_batch_context 的同一起草入口。因此不能把该 Planner 的提前 author 流与作者说明接收口当作无当前消费者而豁免到 R06。plan_from_result、独立 draft/revise 在既有接受/NativeToolExchange纠错与来源绑定层校验实际选中叙述，错误不换字段；Execution/stage sink 采用 developer，完整通过后由已有 plan 事件交付。保留原 Provider 记录和各入口原有有界回路，Writer 正文预览维持其独立职责。此前 quality-02 实测走 explore/archive_read→explore/chapter_read→reply，仅证明那一轮未经过 Planner，不代表合法替代路径永远不可达。先独立反例验证真实标识、提前流及错误闭合，再统一验证；不据此签完整 R06。

### 16.20 真实作者交付反例：叙述受众与阅读顺序（实施前修订，2026-11-20）

**已核实的实现检查点。** §16.19 的规则、原始输出绑定、角色交付、提问唯一正文、完整来源所有权、当前 Planner 接受口与原生证据已按职责分组提交，末尾收束为 `c2b47b83`（补齐 hydration 测试的真实来源与三个反例）、`db1b11f6`（既有外部 driver 纯排版）、`1f721832`（既有角色 builder 与提问夹具职责）。HEAD `1f7218324cc9da3ffaf774c0bfd3185b0f9df37d`、全树指纹 `85d6404b8b7bd0535f1f781866d67c728d10b55c66a5f7065804de2a99cf443d` 上后端全量 3509/0（owned `1b2f894cacc0da82`）；前端全量 551/0、typecheck/lint/format 均有实际通过记录；精确后端提交树相关 62/0、Credo strict 无问题、规模检查通过。证据在本批 `recovery-20261120/{hydration-source-full-fe-01,hydration-source-exact-commit,native-driver-format-closure-01,backend-complexity-exact-commit,author-delivery-final-backend-01}/`。原 47 项 WIP 路径与内容边界核对保持，主 index 为空，未 push；这些检查不代签页面目标。

**quality-03 的实际结果分层。** 同一冻结源经原 scope 执行一次真实 Tauri／Splash 批次，owned `ce93cd0e631dc7a0`、94531ms、实际退出 0、binding 退出 0、执行前后源码相同。六项机制检查通过：一次作者输入、完整 accepted 正文进入实际分析调用、source-bound 完整回复、首末真实视口、零候选及正式状态不变等原断言成立。root 已查看 `r05-reply-start.jpg`（SHA `41476d56c9bb750e59433028b3bdf6cb401b1ebebfdf0692ca9b49e720716d7a`）与 `r05-reply-end.jpg`（SHA `469d6d06b5d0d3c7ae3bcf63625c36f45a56f83918ea654fb4b9a58c4ac3bdb6`）：分析依据三招制胜、未辨识频段、未见代价等具体情节，改进建议与原文区分。原 summary 保持其机制 pass 与语义待独立审读，不追改旧原件。

**不能由扫描绿灯掩盖的新反例。** 末视口另显示原始第一调用 `pcall_mwodo0a7_8` 的已接受 reason：“scope 已给出该章 ref，直接读取正文与计划”。这不是错误来源绑定，也没有真实引用值泄漏，但在向作者解释内部请求组织，未达到自然创作说明目标。更确定的独立偏差是该早期说明排在最终长分析之后，形成“分析完又准备读取”的时间倒置。46§9.4.2 已要求按到达顺序，46§9.5 明确模型叙述／活动／结论／最终正文与产物的顺序；当前 WorkspaceChat 却固定先放最终正文或问题，再放 AgentRunDialogueFlow。quality-03 因此不能签完整作者交付通过，R05 仍未闭环；取材和分析的成功事实保留。

**责任、查重与目标。** 不新增字段、模型调用、叙述源、消息、词表、解析器或状态。复用现 `JudgmentToolContract` 给实际作者叙述字段的 schema 描述明确受众与职责；现 `AuthoringTaskPolicy.judgment_rules/0` 两句自然语言规范可在原模块内抽为短共享出口，由原规则及 Judgment/AgentPlan 两个现役 schema owner 消费，原字面规则随抽取退役，不另设政策模块或平行文案真源；结构化对象／引用仍只承担操作参数职责。现 reason 是作者直接看到的依据和下一步，不能被当作内部调度备注；现 author_reasoning/question 的真实作者消费者按同一职责核对，已有充分描述的字段不重复堆提示。不得把 scope/ref 加成宽泛词黑名单而误伤合法姓名、技术讨论或作者原话；不得清洗模型原文、改用另一干净字段、恢复提前发布或隐藏整个中间说明。纯规则只证明已知协议形状与来源资格，自然语言是否面向作者必须另有真实输出的独立语义判断，不能宣称字符串检查已证明全部语义。

现 `WorkspaceChat` 是最终消息装配的唯一当前消费者；在该装配面把独立过程放在对应最终正文／问题之前，保留既有 timeline 顺序、完整来源接管、问题唯一所有者、取消未交付原文、历史恢复及候选动作归属，不另建 renderer。先在既有 whole-workbench ownership 测试中用手写早期说明与不同最终正文／问题建立时序反例，覆盖完成及历史恢复；同源内容仍只一次，不同来源即使同文也保留。验证必须从作者观察顺序提出预期，不能从新 JSX 布局反推期望。提示/字段说明的变更以实际新 Provider 请求与作者输出验证，不新增只断言提示字符串的镜像测试。

**前向验证预算。** quality 已实际消费 3 batch、2 次作者发送；保留 quality-01/02 的旧失败与 quality-03 的上述分层结果。完成修复及相关验证后，登记 quality-04 一次 batch／一次作者发送／零手动重试／900秒，用于同一质量场景的叙述受众与时间顺序复核；从 quality-03 仅改变 id 与独立 evidence 目录，作者原话、seed/hash、材料、正式状态、模型/runtime 与阶段超时保持。冻结 `native-preregistration/quality-04.json`（SHA `079f7be4012a6bbfc39805b042330d4a1073d706c354f16d6be702136b5690aa`），相对原件只改上述两项；现执行协调器仅追加其哈希入口，原协调器字节在 `recovery-20261120/author-delivery-followup-registration-01/` 留存。累计登记 4 batch，只执行新增一次，不结转旧发送，不修改旧 binding。role-02、g2-01、whole-01、style-02 四批均未执行，原预算不增加。源码再次封存后才执行，最终工程出口只能绑定最终实际同源成功 UI 证据；count-03 与 quality-03 不重签到新源。

**最终成本证据。** §16.9 七对实际字节只属于其原 source；当前字段说明变化不能借用旧 after 数值。复用现固定构造 driver、snapshot restore、runtime 与 analyze-pairs owner，在新证据目录以相同新 recipe 重做 before/after 共14次封闭构造，before仍为原冻结源码及原始初态；各臂独立构建、独立恢复库、真实运行模块/Repo位置和完整source前后身份均核对。封闭 transport 合计16次内存响应、0次真实模型调用；不改原 capture 或比较规则来放过跨recipe身份。仍只报告实际请求字节与材料/原文重复，不据此宣称 Token、缓存、延迟或文学收益。上述修订不签 R06，也不缩小 R05 六目标。

### 16.21 N-NARR 验收入口与接受后交付契约对齐（实施前修订，2026-11-20）

**真实检查与失败分层。** HEAD `d4749e5ebc3e2d7e63eb04b1abfd70bb6a8236ca`、全树指纹 `1ba30b08764faacd00aeab2e67c741a0748fd49afc6ba2e6434a0f05c2cef8c5` 上，`mix check` 的全量强制编译、codegen、枚举、编译环、3509/0 测试、架构、ADR 与 I-CACHE 检查通过，I1/I2/I3 独立驱动通过；前后源身份和 47 项 WIP 相同。root 首次将 N-NARR 单独放入新的 owned scope，却漏接既有 `novel_test_db_prepare`，实际因缺 `provider_runs` 表而超时；原失败及 driver 原件保存在 `recovery-20261120/author-delivery-final-check-02/`。随后在新隔离库经同一现有迁移入口执行，得到真实契约失败：`no streamed author reasoning deltas were emitted`，证据在 `n-narr-migrated-check-01/`。该次已有 `judgment_decided` 的完整原文字节绑定通过；不能把缺表与此后真正的验收偏差混为一谈。

**独立目标与反例。** 作者必须得到经接受的真实模型说明，说明逐字对应同一实际 Provider 输出与正确来源坐标；有效交付不能被全部隐藏。判断或计划尚未接受的 Provider 片段必须保持 developer，不能先向作者外显再撤回。固定原文须由场景事先给出，包含可辨认的中文、换行与 nonce，期望不能从实际事件反推；错误 run/call、字节范围、源哈希、模板替换和缺失有效交付均不能取得通过。当前路由无需凭空产生流式作者前缀；存在 provider chunk 与接受事件也不等于来源和作者归属正确。Writer 正文预览的独立职责不因此改变。

**唯一责任与复用裁决。** §16.19 已明确 JP 及当前可达 Planner 的 Execution/stage sink 为 developer，验收后由现有 judgment/plan 事件交付，不得恢复提前发布。现 `run_n_narr.exs` 的真实入口是 `profile_routing → judgment_loop_v1`；它仍以“至少一条 author delta”作为成功条件，并保留未被当前单轮消费的旧 `conversation_turn_v1`／plan fixture 分支。对现 driver 作 `refactor-and-retire`：以真实当前消费者校验接受后字节来源及未接受片段的可见性，复用现 `AgentNarrativeSource`、Provider 契约与运行事件，移除只保护旧提前发布假设的断言和无实际消费者的 fixture。不得只删空流断言、另建来源 parser／事件／registry／业务开关，或把生产发布规则改回去迎合 driver。固定坏证据必须实际被拒绝；不以 driver 自报 PASS、数量增加或同源构造期望替代这一判断。现 Planner 的专属接受与纠错路径继续由邻接测试和实际可达证据承担，本单轮 driver 不冒称覆盖全部 Planner／Writer 或完整 R06。

**实施与出口。** 修改限于既有 N-NARR driver 及确有必要的同一入口说明；先核输出与 fixture 的现役消费者，无新实体则记录 none。保留上述两次失败，在正确隔离库前置下运行重构后的 driver、既有相关叙述/投影测试及格式/规模检查，再按独立审查过的精确提交树分组提交。该验收修正不增加任何真实模型或 native 预算；source-02、quality-04 与其余四批、14 次封闭成本构造均继续等待最终源码封存，旧证据不重签，R05 仍未闭环。

### 16.22 角色实测后的来源交接、公开说明与验收协议收束（实施前修订，2026-11-20）

**已经成立的证据。** N-NARR 经独立审查、102/0 邻接测试及精确提交树实际运行后提交 `e483474b869d9365b098e3aad85a976db2928503`；退役旧无消费者分支，423 行现入口保留 hostile chunk、固定原文、完整 ProviderOutput、接受后交付及九类坏证据。source-02 指纹 `acce988d489b6f74e81799789b7e721971366a4eef8e41e4d2aa0d55911570d8` 上，quality-04 一次真实作者发送、三次实际调用，owned `046ce431ea81793b`、95710ms、exit/binding 0；完整378字符正文、具体分析、两次说明在最终分析之前、零候选及正式内容不变均经原件和首末真实视口审核。本样本可签质量/作者交付通过；第一说明略机械、分析将叙述镜头位置当人物位置及把计划预览当硬上限的过强解释仍记录，不签 I10 或整个 R05。`native-runs/quality-04-posthoc-review.json` SHA `c9e9b4943b81229699cfbd2a255299837873b03dec04488417da9f23f14011ce`；旧 quality-03 失败不变。`cost-final-01` 同源14次封闭构造、7 paired/0 unpaired、0真实模型；六项首次请求比 before 增3600–3602 stable JSON bytes，whole-writer增904，不能宣称成本下降。原一次外层把 completed 误写为 captured 的核对失败保留，首项未重放；完整原件与修正核账见该目录 completion/execution-reconciliation/outer-verification-correction。

**role-02 的真实分层。** 同一 source-02 上一次输入“指定老沈为主角”，三次真实调用完成目录→详情→候选：目标为沈砚／老沈／灯楼查账人，八字段及21/21字符摘要进入第三次真实请求，唯一 TENTATIVE 候选只提出 ENSEMBLE_POV→PROTAGONIST；同名小沈、既有主角顾青及正式角色/记忆/正文保持。T1 与 final 已实际捕获，root 已查看候选视口（SHA `6ce3d089a6f144e85c40453a07cdb5d66a1e68f2212e09e686702b84312dcf00`）。随后真实收尾在 workbench.writeUiComplete 因 jsonWrite 未绑定而失败；owned `1a7f4a69a3348047`、39349ms、exit 1，summary/完成标记缺失、binding拒绝，清理 remaining=[]。现角色证据 owner 还因旧接受假设误拒绝实际 passed 回执。作者面另有内部指纹说明及同源重复交付，故整体仍 not_passed。独立 `native/role-02/role-02-posthoc-review.json` SHA `88d272792419a455b1e212981362674664486bd8c881a655c5f0c6413a497363` 保留上述各层，不补造旧完成文件、不重签旧结果。

**同一来源只有一个最终交付所有者。** 独立原件证明第三调用 pcall_mwofsdqj_s/prun_mwofsdqj_t 只有 judgment_decision.reason，没有第二作者字段或独立content。333 UTF-8字节、SHA `9eba536b4807060b0ef5fc07adff360ac5de834b8788666b21490123d564f2d5` 的完整来源在接受事件、WS和HTTP恢复中均保持；PWF却将该 judgment.narrative 复制成最终正文时丢弃其已有 reply_record/narrative_source，并以空 summary 构造结果，持久化与广播 trace_summary 都为 {}。责任层是现 PWF 最终结果装配：公共 frame 保留现已验证来源，结构候选、角色候选及 no_change 都先形成真实最终 frame，再消费现 TraceWriter.record 返回的 summary 交给 TurnResultBuilder。现 frontend 全来源所有权规则继续消费既有 trace_summary.reply_record.author_narrative_source；不新建来源字段、解析器、缓存或按文本/call猜测的消重规则。

**必须保留的反例。** 原始两次独立探索说明仍在最终正文之前；同call不同字段仍是不同来源；没有最终交付或取消时过程原文不能消失。no_change 的模型正文与独立系统核对卡保持各自职责。maintain_refusal_result 则会把模型正文换成应用拒绝文本：必须先确定实际应用正文，再生成不冒领模型来源的 trace/result，不能在公共 frame 增加来源后把原模型 record 留给另一份系统文字。复用现 PWF/B29 与全工作台所有权测试，以独立固定原文和来源坐标先建立失败，验证 frame→trace→结果→持久化/广播及当前/恢复交付，不从新结果反造期望。

**同一 frame 的单一来源承载裁决（2026-11-20，提交前纠偏）。** 首份 PWF 冻结稿参照 DPS 形状，在 `evidence_summary.reply_record.author_narrative_source` 外又写顶层 `evidence_summary.author_narrative_source`。全量生产读点复核证明，TraceWriter 只读取 reply_record，TurnResultBuilder 读取既有认知字段及其探索计数，最终页面读取 trace_summary.reply_record；顶层副本只有赋值和整 map 持久化，没有当前独立消费者。DPS.judgment_frame 的同形赋值不能替它提供必要性依据。按 VS-00M 的事件/最终交付职责和 VS-00D 的回放目标，PWF 不新增这份副本，DPS 现存的无消费者 frame 顶层副本也同批退役；现 AuthorQuestion 已使用只携带 reply_record 的同一有效链路。接受事件 payload 与 planner meta 的来源各有当前消费者，继续保留，不能因同名而一起删除。最终原文来源在 frame 内只由既有 reply_record 承载，沿唯一 TraceWriter/脱敏 owner 交付；没有兼容双写、alias 或新解析器。首份冻结和测试证据保留原身份，修正后重验当前消费者及原文/广播/恢复，再生成新冻结；不得把旧冻结重新盖成已修正版本。

**公开来源边界的反证复核（2026-11-20，调整测试前）。** PWF 三类模型正文来源正例已通过，58 项邻接测试却有一项因公开路径 `trace_summary.reply_record.observation_refs` 命中全树同名键禁令而失败；`pwf-source-handoff-01/green-01` 原件保留，不能把测试禁键直接当成目标。VS-00D §11.4 要求必要的真实取证 refs/coverage 随来源持久与回放；ADR-0014 要求应用层经 TraceWriter→TraceRedactor 形成 author-safe 摘要，禁止 raw prompt、私有 thinking、敏感上下文与未脱敏工具 I/O。当前 JudgmentProtocol.reply_record 只从实际 observations 投影 refs 和 tool/chapter/range/count 覆盖坐标；公开摘要既有 owner 不变，Why 仍选择作者解释字段，Timeline 消费完整叙述来源，不新增 PWF 白名单或复制私有 RequestIR。B71 当前独立 fixture 没有 explore，故该唯一路径必须实测等于空列表；其余位置同名键及原内部容器禁令保持。修订过宽断言要辨明路径与内容，不能全局删禁键、先移除数据再扫描、以现有结果反推预期，亦不声称本空列表场景覆盖非空取证内容的所有情况。

**共同 frame 的应用回执消费者复核（2026-11-20，修正前）。** 除 maintain_refusal_result，discard 分支也消费共同 frame：实际最终正文来自既有 AdoptionWorkflow.handle_discard 的处置回执，执行前模型判断应留在过程。新来源交接不得让该应用正文冒领判断模型的 reply_record。与拒绝出口同一原则，在 frame/trace 形成前确定真实回执正文并去掉不属于它的模型 reply_record/narrative_source；不修改模型原文或已接受过程事件。复用既有放弃消费者测试，提供完整已验证模型来源作为反例，验证最终应用回执不带该来源、真实处置事实及原过程说明保持。必须逐一核对共同 frame 的其余当前调用者，区分沿用模型正文与另造应用/Writer 正文，不能仅修首次显露的分支；无新增生产实体、来源解析器或通用兼容分支。

**作者说明的语义职责。** role-02 第二条 reason 原文把“当前指纹／修订基线”作为给作者的说明；它在本语境报告内部版本校验，不能靠来源真实或扫描无ref判为合格。复用现 AuthoringTaskPolicy.author_narrative_rules 及其当前三个消费者，在唯一规范中明确创作判断/材料/下一步与工具参数、引用绑定、指纹/版本校验的受众边界；作品里同名概念、作者主动询问机制仍按其真实语境讨论。不开新叙述字段、不改选中来源、不扩词黑名单、不清洗或代写模型原文，不增加语义判断模型调用。规则不机械保证所有未来自然语言，修正要由新原生角色样本独立审读，不能以提示字符串测试签通过。

**现角色证据 owner 的接受契约。** 实际 canonical 成功回执为同一 call 的 validation_result、status=passed、reason_code=judgment_validated；现 owner 只接受“没有validation回执”的execute而错误排除它。应在现 authoring_character_candidate_evidence 的既有回执读取/选择点消费明确的成功/失败状态并与实际接受来源、capability、目标及当前候选相互绑定；成功验证不等于采纳或正式写入授权。退役无回执即成功的旧假设及只保护该假设的fixture，保留失败调用→实际下一请求回执→后续合法选择的完整闭合。用独立的通过、失败、缺失、错call/目标及前失败后成功反例验证，不另建ToolResult解析器或放松字段/材料目标。

**原生完成文件的唯一生产职责。** 查重确认 jsonWrite 已在 driver.mjs，writeUiComplete 是 B29/P1/B30 的现役消费者；workbench其余14个操作型导出均零外部消费者，包含同样未绑定findByText的死分支，应退役而不续接。保留 flatText，将既有 writeUiComplete 收束为完成文件共同owner并复用jsonWrite；现 NativeScenarioHarness 方法薄委托它，退役第二处对象构造。三个直接driver都已有实际绑定的APP target，同批迁为必填target；统一保持现已存在的六字段形态，app_bundle来自真实target，input_target原样保留，不保留固定bundle/无target旧分支或通用extra。真实target验证仍归原输入/采证owner，不能由完成文件自报替代。复用既有 B29 evidence 与 scenario_driver 测试的临时目录，直接调用两入口真实落盘，对手写字段、不同bundle和完整target核验；旧missing import必须先产生实际红灯。同步实际README，不新建扫描平台；其它日志写入职责不扩大。

**前向执行与证据。** 新实体 none；以上均为现owner的复用/职责收束及死入口退役，原47项WIP按路径及增量保留。修复、独立审查、相关门禁和可review中文分组提交完成后重新封存source。role已实际消耗两batch、两次作者发送，前向仅登记role-03一次batch／一次发送／零手动重试／900秒；同原话、seed/hash、T0/T1候选模式、模型/runtime、阶段预算，不采纳且不扩大到T2–T5。登记只改id及独立evidence目录，原协调器保留前件后追加该单批入口，不重置旧消耗。g2-01、whole-01、style-02 原三批未执行，预算不变。新增语言规范会改变请求，旧cost-final-01保留其source身份，最终源码再以既有owner另做同recipe14次封闭构造；不得给旧capture换source标签。所有旧native、source-02与失败原件不重签；R05仍未闭环，R06不在本批。

### 16.23 source-03 实测反例与现役接收职责重构（实施前裁决，2026-11-20）

**本轮真实结果。** `c879eb262832f3363362025f7304428c5ba2c64e`、source-03 指纹 `39bdc8249efc0d2aaeff7af2471f50279f0df8aacfd0bfaf46651117c6c6561c` 上全量后端检查 3509/0，执行前后源码一致，原47项WIP增量保留。role-03 一次作者发送，owned `2b0c21f007fa2574`、86586ms、执行/binding 0，25项机械检查通过；目录/详情/真实下一请求、老沈唯一候选、正式状态保持、最终说明一次交付均有原件证据，但第二次 Provider reason 含“该 ref 的详情作为当前基线”，245 UTF-8字节、SHA `bfca5483af67dd164261ca51127da54d415607e12d5ff082705187e7802711c2`，真实作者AX可读。该次请求的system和字段description已经包含新版语言规则，故不是未接线；本样本仍 FAIL_AUTHOR_VISIBLE_LANGUAGE。独立可见/语义审查分别存 `recovery-20261120/role-03-visible-review/`、`role-03-semantic-review/`，原summary不改签。

同一源上 g2-01（owned `f14df78c0170ca0a`，125249ms）实际交付目标段候选，但 Writer `pcall_mwoj59yu_a4` 的 `items[0].rationale` 原文包含内部段标识，页面“创作依据”原样展示，driver0/runner1。两个真实分页观察进入各自下一请求的事实成立；返回自报另包含无本次Base/Observation授信的作者message来源，不能把材料读全等同使用声明合格。现audit-g2原样执行退出1，缺证及usage未验证保持；其只读SQLite reader生成的-shm/-wal另记入派生审计，原52份证据字节未改，不删除副产物掩盖执行事实。

whole-01（owned `236cd1b0a7f22d20`，103236ms）交付整章候选，完整7000字符基线在Writer请求出现一次、whole_chapter/replace_scope成立；原验收为driver0/runner1。作者实际最终说明236字符/692字节且与来源相同，但现reply surface把“生成草稿”结构标签并入正文，并错误定位首末截图；refs reader又因observation_refs的实际引用形状把同次Base一起置为unknown。两项需修判据，不是用现结果放宽目标。候选rationale中的“chapter_read”仍须独立审语义，不能由纠正采证推导作者交付PASS。style-02（owned `5ddd9ae4ec077492`，37256ms）一次作者发送、三次实际调用，先接受目录探索，再拒绝同响应两个judgment_decision及后续违规作者叙述；真实run失败，未交付候选，driver/runner1、无summary。保留整个失败与原call回执，不补造成功收尾。三批源码均前后不变；风格、整章和目标段的完整目标仍未闭环。

`cost-final-02` 在source-03完成14次封闭构造、7 paired/0 unpaired、16次固定内存响应、0真实模型；六项initial比before增加4657–4659 stable JSON bytes，whole-writer 65985→67040。逐调用实际加载记录为2194个非空BEAM项和140个Mix定义项，共2334项；不得把总项数称为BEAM数。报告与303份证据封存，仅对source-03有效，不向后续源码重标。

**独立目标与反例。** 作者得到有用的作品判断、取材目的及下一步，使用实际作品/角色/章节名称；操作字段与作者回应职责分离。每次模型决定只有一个明确的作者正文来源，原文字节、Provider坐标、接受后发布、过程时序、最终持久恢复与不同来源归属保持；系统结构和处置事实不冒领模型正文。相同结构化只读操作不得因说明包含“不会保存”而改变可执行性。候选使用声明必须绑定同次实际发送请求的Base或已成立观察，作者source、未读ref、未来观察和其它调用材料不能升格授信。错误声明或违规作者说明应在原工具调用接受前拒绝并进入现有有界纠错，不能先发布、清洗、删去坏引用或以另一干净字段替代；小说正文的创作职责不被一般词黑名单压缩。来源真实、schema合法和材料齐全都不能各自代签自然语言质量。

**判断/计划唯一正文与计划入口。** 现judgment_decision/continuation_decision.reason已经被schema声明为作者文字，却又由JP的写意图正则参与只读操作裁决；content优先、工具文字兜底还要求模型生成可能无人消费的第二份说明。paired plan要求同次judgment_decision(action=plan)与agent_plan_draft各写一份说明，DPS/Planner随后分别消费，当前前端虽能合并同来源交付，但该协议仍不必要地要求两份作者文本。复用现author_reasoning字段，完整退役这两个工具的reason字段与措辞驱动的只读正则；普通reply保留原生content，ask_author保留question，其余判断工具与现计划入口只从各自明确的author_reasoning交付。工具响应另带非空content即冲突，沿现接受/纠错口拒绝，不按优先级吞掉一份，不保留旧字段alias或双解析。

计划选择、计划结构及作者说明由已有agent_plan_draft单工具承担，退役judgment_decision中的plan动作及强制双工具组合。保留现Planner接受、inline_plan_meta、JudgmentPlan与plan_drafted/plan_revised、只读取材计划回到判断的真实消费者。plan的现dialogue_goal没有独立消费者，不迁成共用draft/revise的新必填副本；实际run.goal及steps继续承担目标与计划职责。三wire均已支持无content的单工具输出，Provider/IR仍忠实保留原始合法或拒绝响应，不在adapter改写；不新增并行工具参数、供应商能力声明、隐藏循环或内部思考字段。直接对作者沟通的角色定义与字段说明同步收束；重命名和提示均不承诺任意自然语言自动合格，实际新样本仍必须逐句审核。

**Writer同次返回声明与作者说明接收。** CreativeProvider.Real的generate_with_session已持有Operation.prepare后真正发送的IR，现NativeToolExchange已承担原call_id失败回执和既有两次上限。把返回used_context_refs作为待验声明，在这一真实接收口复用RequestIR现有used⊆Base∪Observation判据；只用该次IR的真实边界，不用较早ToolRequest、Scope.source_refs或跨调用累计集合。现ToolOutputContract不得把坏引用形状经string_list丢弃后当空声明通过；明确拒绝坏形状，保留其余非权威质量意见的职责。现TurnExecutionService的事后unbound记录只是审计，不继续作为接收保证，也不在PWF各分支新增一套授信器。

复用同一creative item契约和Common.AuthorVisible.Text校验实际给作者看的rationale，不对小说body施加作者说明专用约束、不代写title/body。Writer、判断与计划需要的短语言规范复用已被application和agent消费的Common.AuthoringSemantics；若迁移现AuthoringTaskPolicy规则，旧出口同批退役，不能让agent反依赖application或新建平行规则表。规则的结构检查能力边界保持公开，“该ref”“chapter_read”的真实语境仍独立审核，不靠扩大宽泛词黑名单获得绿灯。

**应用固定说明与外部证据owner。** role-03卡片“只修订既有角色主档案字段；不新建角色、不写正文、不写演化记忆”来自PWF工程常量，不是模型reason。现Presenter.body已经表达中文差异、未采纳与未修改状态，item.rationale允许缺省且UICards已有条件渲染；退役这份重复工程说明，保持真实payload/ref/effect和既有可见状态，不改全局“创作依据”标签或另造系统文案。

外部原文采证继续由现r05ReplySurface/语义单元比对/当前作者边界与首末视口owner承担：排除结构标签而完整保留实际作者正文，拒绝别的回合、过程说明、另一候选或背景同文补齐，不添加产品验收hook。Request refs读取按当前RequestIR.ref_key已有合法引用形状核同次明确登记，成功观察仍须前置唯一调用及同请求结果；缺证、坏形状和已证越界分别报告，不能全局授信source。修正后的派生审计不覆盖旧summary/binding/截图。旧wrong-path的role-02完成文件检查已另存completion-path-correction，真实native-ui-complete仍缺失，原失败结论不变。

**七问、查重与实施顺序。** Contract为VS-00M §6、现判断/计划工具契约、CreativeProvider返回契约和RequestIR引用资格；Invariant为上述单一来源、接受后发布、真实同次引用及作者采纳边界。Boundary限当前common/application/agent生产接受者与既有外部验收脚本，无数据库/新持久实体/Provider wire改写；Consumer为本批真实判断、当前计划、G2/whole/style Writer及工作台。Proof先以独立固定原文、含否定词的合法只读操作、双正文/双工具、错run/call/引用/非法rationale、缺失或坏形状声明和错误采证建立反例，再穿过真实接受→纠错→候选/事件/持久恢复验证；测试不以实现派生值反推目标。Acceptance Driver复用现B29/B71原生入口；Exploration继续使用现目录/正文/记忆观察、同次回流及预算，不添加专用packet。新增实体none：现字段/工具/规则owner复用并退役旧入口，现错误测试随契约迁移；各文件原WIP精确增量保留。

先按职责修订契约并实现上述可独立review部分，运行相关反例、门禁、精确提交树检查后分组中文提交。现已登记native预算均已消费，后续修复复验必须另行前向登记单批/单发送/零手动重试，保持原输入、seed、模型runtime及上限，不能重用旧目录或重签source-03。最后统一冻结源码，复核真实作者效果、材料和引用、最终成本与原scope工程出口；R05仍为未闭环，R06整体不在本次签署。

### 16.24 接收边界实施、独立反例与前向复验安排（2026-11-20）

**本批来源与范围。** 从 `74254680a649cb52be5c1a8ad1d3afc9a0b0231f`、`develop/dialogue-based-novel-workbench` 承接 §16.23，开始时索引为空、原48项WIP保留。实施前另以真实 `task_done --begin` 建立 `artifacts/slice-verify/b87-r05-reception-20261120/scope.json`（scope `1a2a5406-ba5f-45b8-9b33-e5e62bcf330f`），用于本轮增量与原WIP核账；原R05 scope、所有旧批原件及其失败结论不覆盖。当前只推进R05，不因局部门禁通过改签R06。

**存在性及职责审计（初始接收边界）。** 此阶段新生产module/struct/表/列/Tool/事件/持久实体为none；后续规模复审裁定的纯ExplorationPolicy及窄测试模块另见下文，不将初始裁决沿用为整个批次的新增清单。判断与续行退役reason及措辞驱动的只读开关，复用author_reasoning；计划复用agent_plan_draft，退役双工具、第二次隐式起草与双正文优先级。短作者语言规则迁入现Common.AuthoringSemantics，语义版本更新，原应用规则出口退役。Writer复用NativeToolExchange的实际发送快照、既有两次纠错和原call_id结果闭合；不创建独立引用资格表。现RequestIR.Observation新增的可用引用投影以CreativeProvider.Real为直接消费者，复用已有Compaction与观察叶遍历；RequestIR既有子集校验继续是集合判据owner。计划读取的逐叶材料与真实observation_id/step_ref复用AuthoringSession.record_exploration_result，不保留第二种聚合观察构造。外部reply/ref/plan证据只修现有reader，不在产品中增加验收钩子。

**独立反例对设计的收紧。** 引用目录并不等于材料已提供；历史允许目录含未供应或已覆盖的ref。因此当前Writer声明必须基于本次实际发送、经Compaction后可见且已登记的观察，聚合父与叶均须有效；历史完整性校验不被改造成“当前仍可用”的判断。ok/partial/truncated可声明实际已供应部分，保留原覆盖与缺口，不授予整章已读结论；stale/unavailable拒绝。只声明合法Base不得因历史中有失效观察而误拒，既有守卫只检查used−Base。另一个独立反例证明：相同工具参数不能掩盖中间结果删去原生content；现AgentNarrativeSource绑定同时核完整参数、原调用与原始正文，null/空串只在无正文时等价，非空原字节不得改写。以上在VS-00M §6同步说明，不由测试重新定义作者目标。

**已经发生的局部验证。** 原计划正文红测7/5失败；Writer形状与作者说明、Exchange快照反例先失败后修。Writer及相关契约局部141/0、计划消费者61/0；观察接收补测现13/0，Common相关66/0。观察红测中部分初稿曾先撞到空消息/缺回合坐标，已改成合法历史并显式对照旧目录校验接受与Writer拒绝，不能把setup失败当作接收证明。来源第二正文反例8/1失败，修复后来源/计划/实际材料六文件34/0。Stub13/0；SliceVerify新协议六项先6/6失败，正在迁移；应用核心42/6失败中四项涉及未迁移替身，另外两项分别揭示真实观察身份桥缺失与退役降级假设，已沿原owner修复。外部既有91/0、计划与行为49/0，截断观察新增反例18项先2失败后18/0。证据均在本批独立目录，失败日志不覆盖。完整后端、工程门禁、真实工作台与最终成本尚待，以上不签R05 PASS。

**完整回归新增的执行反例。** 首次全后端3541项有31失败，集中在应用层；其中纯读计划可绕过普通探索预算并重复读取，是生产缺口。独立JudgmentProtocol反例93项中3项按预期失败：探索关闭、剩余额度不足、工具未开放时单计划仍被接受。实施裁决先同步VS-00M §6：把现DialoguePlanningService预算/续页资格与计划分类迁入现ExplorationService，普通探索、计划接受与计划执行复用同一门禁；机械准备步不计读，依赖未来next_offset的预排页不能获准。CP4必须以两次实际读取后返回的真实next_offset提出第三次续读，仍核三叶、完整覆盖及来源闭合；B31纯取材后根据真实观察收束，context-only短计划仍由真实运行时补充创作步骤，不混淆两条路径。新增材料反例也暴露成功状态下仅tool/query/空facts会被误授信；沿现AuthoringTaskBuilder实际供给判据迁入共同Observation owner，事后与接收共享同一资格，外部证据读取同步核实际材料和同请求登记。以上反例修复仍须后续绿色验证，不把本段裁决记作通过。

**归属与计量反例。** 应用计划读取的材料继续归Base，不能因错登observation_refs而升级为原生工具观察；接收反例已证明旧投影会接受application-only声明，修复仅收紧现usable_refs来源，Builder仍共享实际材料资格。外部reader另须复用既有会话压缩投影识别已覆盖工具观察，不因仍留在历史/目录而授信。Writer纠错测试还显出现TurnExecutionService将有回调简单记为上限1：按VS-00L §16.7，其provider_call_budget应消费现NativeToolExchange有效上限，实际消耗仍由session.execution_counts独立给出；不能为通过断言把消费数冒充预算或把允许上限压成1。修复与绿色验证另记，旧失败日志保留。

**完整工程回归第一轮（full-check-01）。** 强制零警告编译、枚举/作者文案生成一致性、compile-connected环、架构检查、33/33 Accepted ADR、三wire前缀共享门均通过；完整3552项测试有19失败，全部位于应用运行流程。反例揭示五份局部计数把允许上限相加成消耗并把缺失/零值强补1，导致运行过计数甚至提前预算停等。按VS-00L既有语义，收敛到现AuthoringSession的实际execution_counts投影，五份副本、角色设计工具名硬编码及确认局部getter统一消费；不增加预算结构、不改变AgentRunServer累计owner，不改真实计数断言迁就实现。新修复仍待绿色回归。第一组独立证据提交为06ff02c2，候选提交树60/0且普通hooks执行；原WIP未暂存，未推送。

**交叉审核的接收与审计边界。** 隐藏应用读取的合法历史反例3项中1项失败：旧Scope已被checkpoint覆盖，新Scope只有关联source_refs，Writer仍借累计Base接受旧材料；本次明确重新供应和另有可见应用实读两个合法同ref对照通过。修复须复用同一可见性owner，并保留同ref确实仍可见的独立Base，不以新Scope关联目录充当实际供给。另一条独立真实原生观察反例1/1失败：AuthoringTranscript自动登记的content.observation_ref已在Writer同次请求被合法接受，TurnExecutionService却因仅投影source_refs而在trace漏记；原生观察审计先改消费现RequestIR.usable_observation_refs；随后Base亦按下述消息绑定裁决统一投影，退役原材料目录推断，不造第二套资格判据。计量局部回归60项余1失败；D1旧断言把未执行评审的允许次数计为失败Writer消耗，现通过真实Provider回调次数独立核查，不以预算反推次数。所有失败原件位于本批独立红测目录，以上设计及修复不等于验收通过。

**Base 供应事实的归属裁决。** 反向审查否决逐类解析authoring_task/facts/mission及历史撤销补偿的方案：这些都在恢复生产入口原本已知、但并入目录时丢掉的信息。存在性审计确认现Operation.prepare与AuthoringTranscript.append_scope_update已有显式base_refs入参，现消息仅缺其供应归属。复用现canonical消息，以同名base_refs元数据定位实际材料；当前资格由RequestIR经Compaction可见投影与登记集求交，Real接收、TES审计及外部同请求证据均消费这一事实，不从source_refs或业务载荷猜来源。初始Scope必须持有自己的绑定，职责Base不能冒领；纯文本材料绑定实际application_base。判断去重也须比较当前Scope实际绑定，不能因历史目录已有ref吞掉新供给；应用读取使用共同Observation状态/内容资格。Transcript已有base_refs键的递归codec、会话消息JSON和前缀比较能完整保存，无新表/列/module/struct或格式fallback。新增验证覆盖：合法历史隐藏拒绝、同ref当前/其它可见材料重供接受、再覆盖撤销、仅目录/关联来源/非应用消息拒绝、真实空读与失败读取区分、恢复后资格不变。先核这些边界，再继续全量门禁与冻结。

**计量分组与供应对照验证。** 实际消费与Observation身份回归61/0；第二组普通hooks提交89b5190d只含10个计量相关文件，精确候选树bfc0cf55独立构建，相关54项与确认规格8项共62/0、格式通过，未推送。新Base外部独立反例4项中3个false PASS已证实并保留原日志；产品完整相关文件112项尚有4失败，Professional的可见/隐藏/关联来源/同ref重供/JSON恢复已通过。剩余失败必须区分真实资格缺口与测试构造：空字符串已有invalid_text_block，纯空白绑定仍需独立拒绝；无内容块或仅含不会投影的非文本块不能供应Base；新压缩fixture曾缺消息来源身份，改用现Compaction.evidence机械构造合法历史，不能修改生产压缩门禁取得绿色。阶段验证不替代完整工程门禁或R05实模裁决。

**供应边界与完整工程绿色验证。** 前述112/4的四项剩余问题已分别核清：纯空白/空块/非文本应用Base是真实供应缺口，沿Scope现有校验拒绝；失败观察须使用真实failed输入映射到unavailable，覆盖预期保留已有nil字段，判断夹具使用其真实work_id。未新增状态别名或放宽生产门禁。`base-binding-green-02`相关完整七文件115/0；`full-check-03`工作区完整3575项、0失败，强制零警告编译、codegen、枚举lint、compile-connected环、架构、ADR 33/33及I-CACHE十对（三wire）全部通过。`invariants-02`显式MIX_ENV=test：I1四项通过、I2三对独立、I3决定性Layer B为3/3（参考Layer A仍0/3，不记作通过或实模证明），N-NARR原生正文绑定通过。owned runner均实际exit=0、tree_finalized=true。中间`full-check-02`曾有一次持久层双连接Task.await超时，原日志保留；同seed整文件14/0、未改该生产实现的后续完整3575/0，尚无证据定位锁持有者，不宣称已修复并发竞态，也未加重试/放宽timeout。源与原WIP的独立提交树验证另记。

**后端协议迁移的精确提交。** `backend-core-01`完整3573/0，但四个测试文件的只读格式检查失败；原结果保留。仅修正这四处排版后，`backend-core-02`另建完整checkout，未复用任何工作区Novel BEAM，精确tree `f7b12d5a768fcd936152730112ee32d0c10cdabb`再次完整3573/0、74个Elixir文件格式通过，编译/codegen/架构/ADR/三wire前缀门通过，owned `ade37c7a9fa7e4ff`退出0并收口。75文件原子迁移普通提交为 `f48ffe181e9876de3486407a38608aac0a3e480c`；与工作区3575的两项差异来自未纳入的原WIP测试，不是skip。JP/JTC/b29重叠路径逐字扣除原有六处载荷，44个非重叠原WIP未改。提交后源码字节不变、索引为空、未push；原post-commit因Runner PATH缺Homebrew未找到已安装git-lfs，读取原钩子后以完整PATH执行同一未改钩子退出0，前后HEAD/index不变，记录于该候选目录的post-commit-path-recovery。此组不代签尚待的外部证据、实模、成本或task_done。

**规模门禁与职责收束的实施裁决。** `module-size-inventory-01`真实六项失败：AuthoringTranscript532、ExplorationService1505、JudgmentProtocolTest3046、AuthoringSessionTest801、CP4测试904、RequestIRTest815。保留原报告与门槛，不能靠压行或删反例过门。Transcript的文本拼接与现RequestIR.Projection.text_of实现逐字等价，改直接消费该owner并删除私有副本。探索执行与纯资格政策有不同变化原因：全仓查无ExplorationPolicy/ExplorationBudget等同义owner；现AgentRunBudget明确不含planning成本，ChapterListBudget只管目录显示，复用它们会混淆预算语义。因此审定新增一个纯ExplorationPolicy模块，整体迁移当前预算、工具资格、只读计划分类与整组准入，ES保留实际读取/稳定目录/同源selector比较，JP与DPS直接消费Policy，旧政策API删除而不留委托兼容。该模块不建新实体、状态、表、DTO或控制环，2+8上界及Scope形状保持。四个超限测试按现有责任owner优先迁移，无适配owner才建立窄测试模块，测试数、独立输入与拒绝反例保持。结构重构完成后须重新过相关回归、规模与完整工程门禁。

**规模职责重构的精确提交。** `495b790486dfff7859262286103ce42e8595242a`包含17路径，精确tree `fc74b2440ce76a96a433d02d2552123cd61c6fd7`在独立checkout完整3573/0、14个Elixir文件格式通过、模块规模扫描1035文件通过；强制零警告编译、架构、ADR33/33和三wire前缀门通过。未改规模baseline或豁免。新JudgmentPlanProtocolTest承接原11条计划接收用例；M17真实三叶/两回执/续页集成例迁入现JudgmentPlanMaterialTest，原seed及长文构造复用已有TestAgenticLoopFixtures，正文独立字节证明保持。provider_call_count两条纯测试归新窄模块，两个text_operation来源/三wire用例迁入现RequestIROperationTest；测试数及声明多重集合不变，不删反例或复制第二业务夹具。JP与Application README原WIP按已封存baseline精确剥离，候选2658文件和17工作区输入在验证前后不变；普通hooks提交后源码字节保持、index为空、未push。此处仍是结构工程证据，不代签真实作者/成本与最终task_done。

**全量静态复审的前向裁决。** `full-static-01`在全部Git可见源码与HEAD前后不变时执行21项完整扫描，19通过、2检查返回非零、零skip；14个finding逐条核对后，六项既有Gitleaks处置仍有效（五条误报及一条既有历史风险），六项Credo与两项Semgrep为本轮实际阻断。Credo落在JP判断资格/分支、SliceVerify夹具控制流、TES消费投影和Common.Scope消息校验；先查现helper，按已有验证阶段/职责收束私有函数或简化控制流，保持失败先后、实际来源/正文/计量和同次授信判据，不新增module/配置/阈值豁免，不用deferred代替修复。两条Semgrep均是已读取的固定测试原文单次换行变异，分别验证非法Base段头与回放字节篡改被拒，完全不承担输入清洗；保留测试与规则，在现dispositions逐条记录可定位事实和重新审核条件，原WIP另封baseline并保留。所有新修复须重过格式、相关完整测试、严格Credo及最终全量扫描；本次退出1与八条pending原报告封存在独立目录，不覆盖或改签。

**脚本消费者的精确提交。** `3d06db104d5199b195184d06a3aa5339d87b9c84`包含七个单计划/语义/成本driver相关文件，精确tree `a54ccc755bcb71b106bd3f90a8eba5fc5432a071`。49项Node、两个脚本语法与格式均通过；直接调用真实driver提取module的31个独立边界（6接受/25拒绝）通过，主入口/DB/应用启动/transport/模型均未执行。依赖缓存、解释器路径和一次错误Mix build path造成的启动失败原件保留，正确既有elixir -pa执行的源/BEAM身份已核。此次纯验证不能冒充最终14次请求构造；普通hooks执行、index为空、未push。

**外部读取的再次反向审核。** `native-base-green-04`三个直接测试文件105/0覆盖已覆盖Scope、再次供应与再次覆盖、空/混合appbase块、同次登记和原样版本；但独立审核继续发现合法Chat请求中“应用材料＋作者完整引用该材料”两条同文user消息会被旧全局碰撞判据误拒。`native-author-quotation-red-01`五项中三项按预期失败，缺失/重复/跨作者顺序两项拒绝对照通过。修复仍必须复用现canonical前缀、Compaction与请求事实owner，按完整消息顺序恢复应用/作者归属，再授予明确binding；不能只删碰撞守卫、用全文包含或应用消息子序列替代完整对账。该问题只证明当前reader保守误拒，105/0不据此签外部证据完成，待修复后独立复审与消费者回归。

**R05成本读侧的同源裁决（实施前）。** 继续查调用链，request_cost_pairs_evidence实际复用cost_batch.canonicalAuthorMessage，R05 run_evidence也将单请求成本analysis.ok作为验收门，因此不能只修live/Scope而让成本路径继续按文字前缀猜作者。复用现canonicalRequestBindingsForProviderCall完整配对；canonicalAuthorMessage保留run/work/session/parent/source唯一性，按真正canonical user/author取得actual index，退役facts.authorMessages的前缀推断；run_evidence只薄消费同一定位结果。现request_cost_evidence已经具有resolveAuthorState显式index/hash绑定，无需新协议或分类实体：成功绑定的本轮user位置优先作为current_author，作者计数/原序、occurrences及Scope统计均消费同一事实，不能把作者完整引用Scope的文字再算成应用Scope。坏index/hash、非user、缺绑定不得升级信任，也不替未核实的历史消息补身份。先以独立同文app＋作者引用、只含marker的作者、错来源/顺序/哈希等反例证明再修；旧shiftedCanonicalAuthorFixture中的假app占位必须迁为真实Scope/checkpoint，原作者index与拒绝断言不变。只改这三个现役owner及对应既有测试，新增module/持久实体/格式/平台为none。R03批次compaction、G3与确认路径仍有各自旧作者前缀误拒边界，尚需其真实历史采集/前缀条件审核；本次不将R05修复泛称这些批次已完成，不借文本补齐它们缺少的canonical事实。

**同输入成本复验的前向裁决。** reason退役后，旧构造driver的固定响应无法同时合法通过旧基线和当前协议；不能为比较给产品恢复旧字段，也不能给旧capture换源码标签。复用现request_cost_construct的唯一transport构造点：同一个新冻结driver仅依据本次实际发出的judgment_decision schema，在唯一声明且必填的字符串reason/author_reasoning中承载同一预定文本，两臂content均为空；两字段同时/均不声明、工具不符或额外请求显式失败，不按arm/commit或错误重试切换。保留实际脚本响应与调用记录。新recipe继续冻结原七对author/seed/DB/7000字符原文/runtime，仅更新本批driver与实际source身份；旧recipe/capture只读。Writer出站历史中字段变化的字节全部计入，不能归一化删除，也不能把总差额全归因于Base变化；仍为14次构造、16次固定响应、0实模的测量边界，实际结果另记。

**新的真实批次预算。** §16.23全部旧预算已经消耗。本轮修复并验证后，前向仅登记count-04、quality-05、role-04、g2-02、whole-02、style-03，各一次batch、一次作者发送、零手动重试；对应原count-03、quality-04、role-03、g2-01、whole-01、style-02的输入、seed/hash、模型runtime与时间/阶段上限保持，不扩大角色T0/T1、不采纳。新登记和独立输出目录必须在执行前成立；执行前后封存同一源码，任何失败原样保留，不能重复派发已启动批次。最终仍须逐句审作者交付、核真实请求材料与引用、页内首末可见证据、当前成本和原scope工程出口，才能裁决R05。

**外部接收的精确提交与失败保留。** `6be9646c9bccf37ecf8c00201eb4be2aebb5a3ef`包含23路径，精确tree `9c46bc55329d68dbad4e44abedf3bde5c5cc33cf`。完整消息绑定、当前run唯一Base、canonical作者身份及C5纯调用/讨论共同判据由现owner消费；Scope完整JSON、checkpoint内容/覆盖、原生工具展开及非字符串assistant正文都有独立拒绝例。`native-reception-02`在具有独立本地.git的完整2658文件候选中运行33个实际测试文件（32个authoring文件加根目录native_b71_evidence.test），864/0、零skip，日志SHA `a357ab8451392bfca09515634dfe778d6b700097af4273102fdbde0f0c648a31`；不能沿用曾漏掉根目录文件的32分母。前件candidate-01的832通过/3失败保留：两项fixture仍用当前投影不接受的assistant null，一项capture从没有本地.git的checkout读到了父目录忽略规则；分别修正原fixture与候选Git隔离，不削弱产品拒绝。独立业务反例、广泛回归中旧IO fixture未同步真实讨论正文的失败均留存。ROOT首份提交守卫误按TAP读取Node 24实际Unicode报告，在任何index mutation前停止；核对真实日志格式后重新校验并普通提交。README原WIP按baseline往返剥离，提交后源码字节保持、index为空、未push；864/0不代签六批实模。

**成本作者绑定的精确提交。** `f559aa9330f79ed17824ea12a33d609943641422`包含三个现owner及两个直属测试，精确tree `66cedec8f34e57f6baa07bae82ea9466f4bcb419`。七个独立业务反例先实际失败，覆盖合法同文作者误拒、Scope版本/checkpoint正文/额外Scope篡改误接收以及作者分类错误；修正后两个直属suite加现request_cost_pairs共136/0、零skip。`cost-author-binding-01`独立Git候选2658文件前后不变，五个工作区源与冻结SHA一致，owned `375f6faec4369081`退出0且tree_finalized；普通hooks提交后index为空、源字节未变。此次未启动Mix、模型或十四次真实成本构造，固定原始请求、稳定JSON与总字节口径未改，最终成本必须另测。

**工作区后端验证的精确边界。** `full-check-04`实际3575/0、零警告/生成代码/架构/ADR33/33/I-CACHE通过，owned `6af2e0760543a669`退出0并清理完成。执行期间三个成本JS生产文件发生已记录修改，所有后端及mix check输入、HEAD保持；结果明确whole_tree_frozen=false，只能证明这些后端输入，不能作为最终全工作树冻结证据。其3575包含原WIP中的两项测试，不与独立提交候选的3573混称。后续static4精确候选与最终整仓工程出口仍须分别完成。

**真实模型前置只读核对。** `splash-readonly-preflight-01`实查当前model为local/Q4-PLE4、context为262144，与六登记一致；GET /v1/models公布efforts为low/medium/xhigh、default=xhigh，而六登记及产品出站均为high。现OpenAICompatible原样传effort，没有high→xhigh映射；目录未列high尚不能证明服务拒绝或等效支持，需核实际权威服务契约。没有为探测发prompt、加载/卸载模型、启动批次或修改登记/参数；该不确定性不能被预检查对象字段相等代签为模型有效档位一致。

**六项静态结构问题的精确提交。** `33fd3d641fd4582d24b1aa5019e13d9b68ece556`只含JP、SliceVerify、Scope和TurnExecutionService四个现文件，tree `bc1721c00b5ee83e7d3b351ee90b0fbdd00591f2`。JP在既有私有owner内分离工具派发并正向表达正文冲突；SliceVerify收束真实读步和既有档位谓词，未给读步追加status=ok限制；Scope.validate_owner保留Base形状、归属、正文资格及Scope归属的错误顺序；TES只移动无副作用闭包绑定。未新建module或调整门槛。`static-core-01`独立Git候选2658文件与四个工作区源前后稳定，37个锁一致非Novel缓存之外所有Novel全新编译，完整3573/0、四文件格式、严格Credo issues=[]及1035文件规模门通过，四个owned均child0/tree_finalized、无timeout。JP原两处WIP独立逆扣/正向还原证明保留，普通hooks提交后index为空、源字节保持、未push；八条初始阻断的最终全量扫描仍待新冻结源码复审。

**推理参数的请求事实与服务未知边界。** `splash-high-semantics-readonly-01`对服务OpenAPI/docs的只读请求均404，首页菜单只消费/models公布值，没有可核alias映射。复用现scenario日志reader核得旧whole-01与g2-01共八条真实Splash请求均发送reasoning_effort=high、max_tokens=32000，回执均200且有真实usage；它们证明历史请求曾被接受，不能证明当前effective effort或high=xhigh。现runtime recipe明示这些是实验请求参数而非模型原生事实，故保持六份high登记原样执行已授权批次，逐批核新runtime facts、真实出站与回执，未知有效计算档位如实保留；不额外探测、不改成广告中的另一档，也不把历史200当新批成功。构造成本只比较实际请求字节，不引申模型能力或有效推理预算等价。

### 16.25 质量复验反例后的前向职责收束（2026-11-20，实施前裁决）

**事实与冻结边界。** 提交 `7be4a590a8b70ebc2ff976892b21de453c12a950` 对应的 `full-static-02/source-before.json`（SHA-256 `d2e9dbb9fc47ab96e98ad94cb85228704d7e874cbf1cd27242d3cc61b6b390a7`，2667 个 Git 可见文件）完成全量静态复审：21 项执行、0 跳过，20 项原始退出 0；Gitleaks 原始退出 1 的 8 项为 7 个已复核误报和 1 个既有接受风险，阻断 0。原报告与分类均保留，不能将扫描器原始非零说成原始全绿。

在该冻结源码上，`count-04` 一次作者发送、一次真实调用，回复“目前一共有 2 章；已有正文 1 章；还没写正文 1 章。”与两条同名章节、仅第二章已有 7000 字采纳正文相符；初始统计未提前供应正文。独立审查 `count-04-independent-review-01/review.json` SHA-256 `f86985503461189e4331a43e14306e976124a60d185ccde8b46ee116f9c0381e` 判 PASS。此结论仅属于该源码和该批次。

`quality-05` 一次作者发送、三次真实调用，机械六项通过：378 字采纳正文的真实版本与完整区间进入后续请求，最终分析有文本依据且没有创作或采纳候选；九类 Canon 内容签名未变，读取导致的两个 memory reference_count 与两个 dialogue_context 审计记录另行保留。然而前两次接受并展示的 author_reasoning 分别是“需要先确认《灵源账单》在章节结构中的真实章节引用，才能读取其已保存正文，并据此判断主角胜利是否铺垫不足。”和“已拿到《灵源账单》的章节引用，现在读取该章的章计划与已采纳正文，作为判断胜利是否来得太容易的文本依据。”作者已明确章节，没有需要其理解或裁决的真实对象歧义；两句实际汇报内部章节身份发现与绑定，判 **FAIL_AUTHOR_VISIBLE_LANGUAGE**。独立审查 `quality-05-independent-review-01/review.json` SHA-256 `e11a45fa6bde149ded765d5088304c568df35dddad9b9880908f0135a2a70834`，窄语言复核 `native-quality-language-review-01/review.json` SHA-256 `e531a72ffa7083119263146bb5176aa3dbd20f4c37ca164aa507079191c228f2`；raw tool arguments、canonical、作者事件和画面一致。所有三次实际请求已有 Common 语言规则，因此不能归因为漏接规则或展示拼接，也不能用最终分析合格覆盖过程说明失败。

**消费与实体存在性审计。** `native-quality-language-review-01/instruction-owner-audit-01/audit.json`（SHA-256 `d93161847cf33a397dc218e3742a0def2e5b56b6a9a1cbb8e3d5e4d32a545d2b`）核得：explore 直接进入现 DialoguePlanningService 读取分支，只消费实际 tool/query、作者原话、观察及真实计数，不消费 dialogue_goal，不产生终结 DialogueFrame；JP 的复制和 reply_record 的原始参数存档不是业务消费者。execute 的同名字段仍被 PendingArtifactWorkflow 用于章修订目标、brief 和范围检查；注册与能力缺口工具也有独立职责，必须保留。现 JudgmentToolContract 已拥有工具 schema、封闭字段接收与纠错指导，JP 另有一份从平面 schema 提取字段诊断的实现，应归回同一 owner。未发现独立 JudgmentToolContractTest，允许新增一个小型 `judgment_tool_contract_test.exs` 专测其公共分支接收；协议来源和发布回环测试仍增强既有 JP/exploration_loop 测试，不新增生产模块、DTO、工具、验证平台或持久字段。

**前向设计。** 保留现根 object 的 wire 形状和唯一 author_reasoning 通道。JTC 以内聚的完整 action 契约同时派生平面供应字段、实际接收 schema、错误详情及对应示例：explore 不要求且不接受 dialogue_goal（包括 null/空串），execute 继续要求非空 goal；跨分支字段和未知 action 明确拒绝，未知 action 不默认 execute。公共 wire 是兼容现投影形状的结构描述，分支完整性由现接收 owner 校验，不声称供应商 strict 已保证；不采用未经当前三类供应商验证的根 anyOf、不建立第二份字段表。原始非法参数不得通过清洗进入正常化结果；失败调用仍原身份闭合后才接受纠正响应，explore 的已接受结果不暴露无消费者 goal 键。

AuthoringTaskPolicy 取消“复述真实观察”的过程汇报要求，改为以实际读到的材料和作者条件支持与创作问题有关的判断、发现及缺口；JTC 作者说明强调作品、所需材料与创作目的。Common v5 保持唯一共用语言规则，不叠加词语黑名单、不改写模型原文。工具契约和任务策略的版本随各自本轮真实变化前向更新。共享身份中“一切都是待确认材料”的既有 Issue #4 债务另行保留，本样本没有证明它导致此次失败，不借本轮扩大身份重构。

**Responses 默认行为的反证补充（实现前）。** [OpenAI Function calling 官方契约](https://developers.openai.com/api/docs/guides/function-calling) 的 Strict mode 节说明：Responses 省略 strict 时会尝试规范化为严格 schema，严格 schema 要求所有 properties 必填；显式 strict:false 才保持非严格调用。根 object 本身不能消除该风险：若平面字段并集被自动升级为全部必填，会与探索禁止携带执行字段发生矛盾。沿现 Responses 工具投影 owner 明确发送 strict:false，保留应用接收端完整校验；Chat Completions/Anthropic 原有非严格默认不另增设置，不建立跨供应商 strict 配置或 schema 转译平台。使用既有真实出站投影测试锁定该行为，另核三 wire 的实际根 schema、公共必填和内容不被改写。本地测试不代签当前远端 Responses 或 Anthropic 已实测，Splash 实测仍只属于其真实 wire。

**验证、预算与不倒签。** 先用独立输入保存分支/纠错/发布边界的红测，再实施；检查三类 wire 保持根 object、实际构造者与参数示例跟随新分支，旧执行目标和完整调用来源防替换继续有效。单测只证明结构与来源，不能证明一般自然创作语言合格。待有意义修复和工程验证提交后，以相同作者输入、seed、运行参数、各阶段时限，前向登记 `count-05` 与 `quality-06`，各仅一批、一次作者发送、0 次人工补发、总预算 900 秒；不覆盖 count-04/quality-05，也不把旧源码实测绑定为新源码证明。尚未启动的 `role-04/g2-02/whole-02/style-03` 四份登记与 `cost-final-03` 保持零消耗，待新源码冻结后顺序执行；六场实际内容独立审查与真实构造成本、最终工程出口仍须全部完成。旧源码冻结现在仅对上述已执行证据有效，允许本节已审计的前向实现，**R05 仍 doing，不签 PASS，不推进 R06**。

**独立反例、修复与精确提交。** 分支测试在原生产源码上实际 98/18，包含五个新 JTC 结构反例和真实读取回环反例；这不等于18个独立产品缺陷。测试自身的反馈二次 JSON 编码、旧结构错误3次调用假设和已退役 system 文案断言逐项校正，均单列原由，既有结构错误预算仍只有一次纠正、合计两次调用。Responses 的三个完整既有 suite 在修复前实际 32/3，三处均仅缺少 strict:false，实际三 wire 根 object/公共 required 断言先通过；原请求、日志与修复前 source 绑定保留。前两类原件分别在 `explore-goal-retirement-tests-01/red-01` 和 `explore-goal-migration-01/responses-red-01`。独立生产审核 `explore-goal-retirement-independent-review-01/review.json` SHA-256 `7e2803e69b06dfa9881b8562b9b778405f3abba93d5d49eae7ecf5eaf801f3a2` 未发现所审三个 owner 新阻断，不代签语言质量。

提交 `da94a8e9fb885c1bcfe92cbd90a209642fb1842e` 的24文件精确 tree 为 `996ad98ac45f3bd76bc7fa7e0ca45c8868ab8eb2`，patch SHA-256 `8762d5aff131766616281529b668278c823e992f0c0a7fba25ae0ddbe0e8993b`。JTC v3 持有两个完整闭合分支及同源诊断/示例，JP 只移除被其覆盖的结构副本，真实读取预算、能力、对象与范围仍由原 owner 核验；探索已接受结果不复制 goal。Policy v3 面向创作判断，Common v5 不变；同源 action 字段表只供应在工具 description，system 重复副本退役。Responses 原投影显式 strict:false，另外两 wire 未新增配置。现役替身与直属测试已迁；b29 旁支仅合成已发生的工具历史，不进入新响应接收，整文件及原 WIP 保持，不为其新增兼容转换。

`commit-preview/action-contract-01` 准备时把新建 Git index 尚未刷新的 stat 信息误当文件变化，未启动验证；独立 diff 证实内容一致后在新目录修正索引检查，原失败保留。`action-contract-02` 完整3581/2，两项均是旧纠错句子的逐字断言，实际字段/范围信息正确；原格式、严格Credo和规模检查已通过。只迁移相应诊断断言后，`action-contract-03` 在独立 Git checkout 的2659文件上完整 **3581/0**、24文件格式、严格Credo issues=[]、模块规模通过；仅复用37个锁一致非Novel依赖缓存，所有Novel新编译，四个owned均child0/tree_finalized且无timeout，候选与工作区输入前后稳定。JP两处、JTC三处原WIP在ROOT独立检查中正向还原工作区、反向还原候选均逐字成立；普通hooks提交后index为空、源码字节不变、未push。3581不含原WIP的两项额外测试，不与工作区总数混称；lefthook回显未发现配置，不能称其配置化检查已运行。

**新登记与待验收边界。** 代码验证提交后实际创建 `native-preregistration/count-05.json`（SHA-256 `f8be9d9bbd0eb68f7c31351b18537601096642cc73c05848803f5028023a21d7`）和 `quality-06.json`（`24410c31ec12be23282977d78870d115607c3f3863526edf00ae3ad1c9fa3acd`），相对前批仅更换id与独立输出目录，原话、seed、模型/runtime与单批/单发送/零人工补发/900秒保持。新 `action-native-coordinator.py` 仅更新已批准的六批登记映射（SHA-256 `ec37acc8230c20e71fbdc474bcc3383ccbd4edb899d2ef3409bc5f3fdc44f7e3`），旧协调器及已消耗原件未改；登记核账见 `native-forward-registration-01/registration.json`。此检查点六批均未启动，cost-final-03仍只有四个准备文件；下一步先全量静态冻结，再执行六场实际作者/材料审读及14次构造成本，最后按原scope完成工程出口，**当前仍不签R05 PASS**。

### 16.26 判断动作契约的职责拆分与实际工作区规模阻断（实施前）

**实际反例与边界。** 在 `dc692338e3f4ab816abbb8d55d9e805bb818da6a` 执行的 `full-static-03` 为21项、零skip；owned `5bc2cd7baf9fb158` 实际child1且tree_finalized，九项finding中七项既有误报、一项既有已接受风险，新增阻断为JudgmentToolContract工作区515行超过未登记模块500行门槛。该文件精确提交版本480行，另外35行属于保留的原work_profile_revision WIP；因此前一精确候选规模通过与本次完整工作区失败并不矛盾。原报告SHA-256 `3b8afacdebae4f1658bdd30855d8de69f2d6698533dd119e651fffd5f3e09417` 与前后相同源码身份保留，不能作为新实模冻结，不增豁免、不改baseline、不压行或删除原WIP过门。

**存在性审核与单向组合。** 全仓未发现独立判断动作契约owner；现AgentPlanToolContract只负责计划工具，Common ToolOutputContract/ToolRequest分别负责创作输出和已批准执行请求，JudgmentPlan负责运行时，均不能混入判断动作定义。沿已有计划工具组合方式，审定新增 `JudgmentDecisionToolContract`，整体迁移现JTC内聚的完整execute/explore分支、字段说明、示例、平面wire派生、动作选择及动作专属纠错。新模块仅提供 `tool/0`、`schema_for_action/1`、`specific_guidance/1`；JTC继续持有固定profile工具目录、版本、通用闭合验证、字段错误详情和通用反馈包装，薄消费这三个接口。动作选择按分支自身action枚举精确匹配，不trim、不默认execute；新模块不回调JTC，不建立循环、通用schema平台、DTO或持久实体。仅用于判断分支的nullable原语随职责迁移，共用验证与其他工具原语留在原owner。

**行为不变与死路退役。** 此次只改变职责归属：保留所有现役字段值、执行→探索顺序、required顺序、nullable语义、示例、工具目录位置、输出结构和契约定义的纠错文字；工具版本仍为b26-tools-v3，Policy v3/Common v5与三wire投影不变。两份独立producer→wrapper→correction核查确认：唯一schema原子错误在JP validate_tools中必转为登记专属错误或带detail的tuple；Provider同名error仅进入调用重试/最终失败，不进入纠错正文；原生非法JSON/非object也经同一包装。因此同组删除JTC无参invalid_arguments_guidance与JP唯一调用它的私有atom分支及旧注释，保留现役detail路径、原错误透传、原调用闭合和预算。JP/JTC原WIP必须逐字保留，候选仍单独剥离并正反向证明，不借重构迁走这些职责。

**独立验证。** 迁移前已在实际工作区记录 `judgment-decision-structure-01/before`：工具JSON SHA-256 `ee7e3e0eb2c142db28368525d93fae2bb9670f28f228af05adeac02a41463213`，十二组合法/跨分支/未知/缺失动作与诊断的确定性term SHA-256 `d7e0c235cf7a7a8b052ab569776f2ebb1fd3c0bba5992aa29f7e07f7838c98cd`。迁移后须用同一冻结capture脚本另写after，比较现役工具与行为逐字/逐term相等，并核真实编译来源、owned收口；已有分支、协议、读取回环及三wire测试继续验证，精确候选完整工程门与真实工作区完整静态门均须另过。不能用新单测平台或自证schema副本代替实际消费者。

**未消耗预算与后续出口。** 六份count-05/quality-06/role-04/g2-02/whole-02/style-03登记仍未启动，原JSON不绑定旧source且seed/hash与独立输出不存在性已核；保持原登记字节、输入和单批预算，待本次修复后的新成功源码冻结再绑定执行。cost-final-03仍零消耗。保留full-static-03失败原件，修复后另用full-static-04；所有实际作者语言、材料、成本与原scope最终工程出口完成前，R05仍doing，不签PASS，不推进R06。

**实施后实际对照。** fenced迁移后JTC含原WIP为361行、新动作契约161行，JP仅移除旧死路及其注释；三源之外无生产路径变化。实际工作区重新编译与同一capture均child0/tree_finalized/scope_removed，源码前后稳定；两profile工具JSON和十二组返回、详情及纠错字符串的确定性term分别保持上述同一SHA。首个比较器额外要求inspect调试文本逐字相等而退出1，原`after/result.json`保留：仅十个map的allowed_actions/disallowed相邻键显示顺序互换，完整term没有变化。`inspection-order-review-01/review.json` SHA-256 `b8346b6cfceab9436c874a60dcc138aeea2accd947217f2b179e442aaa53046c`逐项核出该显示差异；未重跑capture、修改源码或改写原件。独立反向审查另核实JP correction_transcript会把inspect(reason)放入失败回执，Common structured_content再供应其完整内容；所以本对照只证明完整工具定义、返回值与契约指南相等，**不保证完整失败回执的inspect字符串逐字一致**，也不能称该差异必与wire无关。现役字段语义与原始来源保真保持，当前实际请求和成本字节仍须按新冻结源码实测，不为调试键顺序改写产品或原件。独立候选完整工程验证及真实工作区full-static-04仍待执行，此对照不代签真实语言或最终R05验收。

**职责拆分的精确提交。** `baec5e9942b778108e0fe534ec9828c856b09b91`包含三份生产源与四份owner/决策文档，精确tree `3d5302881aec9f025cc2364892ca29a1edd5aa3d`，patch SHA-256 `5a452c12ec158b0fa54acadd5f383c3f8181d5759d8fcfdac25d456abe02ac3a`。`commit-preview/decision-structure-02`独立2660文件checkout完整 **3581/0**，三个生产Elixir文件格式、严格Credo、模块规模、设计追踪与NEXT检查通过；37个非Novel依赖缓存经锁核对复用，所有Novel重新编译。四个owned均child0/tree_finalized且无timeout，实际测试owner `5763c7842b7b9b0a`；候选和工作区输入全程不变。前件candidate-01在README原WIP补丁上下文检查处停止，未启动Mix/测试；新owner索引插入在原WIP行旁，故仅重建补丁上下文，原单行操作逐字相同，原失败保留。JP/JTC与VS/README四条重叠路径在ROOT候选中均正向恢复工作区、反向恢复候选。普通hooks提交后2669个Git可见文件字节保持、index为空，仅原48项WIP仍未提交，未push。

两份独立复审分别存于 `decision-contract-structure-independent-review-01/final-review.json`（SHA-256 `c4b020b59fdf338f98d6784bbe8087a8999d6d051f427fb3ff95e800c94e63ef`）和 `judgment-decision-structure-01/independent-review-01/report.json`（`03aa7ece9cb6e104c5ba6e873ce8c5c58e31a0952e238320afd4d5564dcb03ac`），未发现本次纯职责提取的新实质阻断，均保留上述完整失败回执字节未证明的限制。此检查点六场原登记与cost-final-03仍零消耗，完整工作区静态扫描、实际作者/材料效果与最终工程出口另验，R05仍doing。

### 16.27 直接读取与作者表达分责，保留真实计划说明（实施前）

**新源码的实际反例。** `848b3738f04a599ff914ddaae6e0ad87324a023c` 的 `full-static-04` 在2669个Git可见文件与原WIP身份前后不变时完整执行21项、零skip、零未处置阻断；owned `32632c83c98ed1c1` child0/tree_finalized。Gitleaks原始返回1的七项误报和一项既有已接受风险按原处置保留，不称21个raw检查全绿。冻结source SHA-256 `678c7d58fde8b7c5fcaa24fec01ae668f00adedc07837126a4b4d925ab46eb80`；它只绑定本次实际已执行的count-05与quality-06，不供未来改动借签。

count-05一次发送、一次调用，真实两个不同章ID与一个已采纳正文形成2/1/1，初始统计足够，7000字正文未入请求，原生首末页面与完整来源相符、没有候选或写入。独立审查 `count-05-independent-review-01/review.json` SHA-256 `cdf8433f2e229efcd3016bbd15ca3d1422c013adae65ce1007d235cd3b31748b`，限该统计场景PASS。quality-06一次发送、三次调用，第三请求确实取得第01章已采纳稿rev2、378字符/1134字节及1–378全区间，目录未冒充正文，9表Canon内容与章节状态未改；两个memory的读取计数及相应审计变动单列，不称DB逐字未变。其第一条作者过程说明仍说“先取《灵源纪元》的章节目录，确认《灵源账单》的实际条目与引用，再据此读取已保存正文。”作者已有明确目标，无需理解内部寻址；raw参数、canonical、seq11作者事件、AX23及首屏完全一致，判 **FAIL_AUTHOR_VISIBLE_LANGUAGE**。完整条目正文SHA-256 `cd82317473fd4d4218419e744ee9857d35cfe7468e8ac90958e31f3ceba2d7a6`；独立报告 `quality-06-independent-review-01/review.json` 为 `0640a93405427b9ca814c11e63a45d2477b1af6106cd355aee80218eb426455b`。两场各72份原件前后hash全同，旧quality-05失败仍保留。

**归因与文学判断的限度。** 两次explore的真实参数均已没有dialogue_goal，共同语言规则也在三次实际请求中，因此不是旧字段未迁或规则漏送。静态调用链证明存在结构耦合：直接读取分支强制非空作者说明，JP把所有工具都交给作者正文/来源提取并构造reply_record，DPS在读取前统一发布作者judgment_decided。单次失败不能证明该字段或某句prompt是唯一语言原因，但这项没有必要作者交付的强制职责可以独立审核和移除。最终分析关于轻松翻线、三招结束与无代价的判断有全文依据；“通关/核心答案”等保留为可争辩的文学解释，不按强措辞判假。把27字summary预览推成“本章设计终点本该是决定/按原计划收在……”则把未读完整设计或作者意图确定化，单列CONCERN；结尾承认未读不能自动撤回前面的确定断言。

**愿景、存在性与方案裁决。** 愿景§2将工作台定位为后台工具箱、要求Contract-first；元原则§2.4要求模型主动求证、真实观察回流、有界运行和作者主权，没有要求每次内部查询都另造作者发言。核心职责归六个现役owner，现役版本与构造消费者同步迁移：JudgmentDecisionToolContract拥有动作分支，JTC拥有目录/通用校验，JP拥有原生接收与作者产物，DPS拥有调度和事件，TaskPolicy拥有判断任务说明，Common.AuthoringSemantics拥有共同证据语义；不新增module、DTO、可见性字段、通道、控制环或验证平台。独立反向审计 `direct-explore-audience-audit-01/report.json` SHA-256 `edcb7c94af9fe1f502c134e2c6170bef21a671c55820afa9a297951a675f235c` 核得真实计划的独立消费者：AgentPlan→meta.summary/source→AgentRunServer→工作台计划说明。 生产消费者审计 `direct-explore-narrative-audit-01/review.json` SHA-256 `2b05f7add32e5e36cc0a67f8915a5112fea9889e6d1339233b90b1aa2e7cbacc`另核18份输入及JP/JTC原WIP；UA-01 §2.2现役矩阵、正文与事件文字同步退役旧plan配对、reason回退及无条件提前发布口径，历史采集结果不改写。

审定仅把 **judgment_decision.explore** 作为不产生作者正文的直接读取请求：完整分支只接受action与explore_request，author_reasoning及其他作者正文字段（包括null/空串）按现闭合校验拒绝；工具另带非空content仍拒绝，并保留失败原参数与原call有界纠错。既有AgentNarrativeSource.verify_tool_call必须继续验证真实id、完整参数、原content和映射，不能因没有作者正文跳过来源。JP不为合法explore建立narrative/narrative_source/reply_record；现provider_result、tool_call_id、transcript及真实计数继续保留，不新增无消费者provider_call_ref副本。DPS不为该内部请求制造作者judgment_decided；现真实exploration_observed系统阅读事实、运行状态、预算、取消、恢复和后续真实回复保持。不得接受旧作者字段后清洗、改写、隐藏或伪造系统说明。

**计划的最强反例。** 作者要求“先说明取材方案，再阅读并比较”时，真实整体计划说明有独立价值。所有合法AgentPlan（含DPS内联读取和独立ReadonlyBatchContext）继续接受并发布原作者说明，不按read-only效果全局删除。否决在接收后隐藏计划正文，也不为本轮反例退役只读计划：独立ReadonlyBatchContext固定读取作品/角色/规则/统计，并不能等价替代任意章、正文、记忆查询后继续判断；改成逐次读取还会增加模型调用并改变预算。若合法计划实际仍说内部引用机制，仍须按原作者语言标准判失败，本裁决不授予静默例外。

**供应、共同规则与版本。** 同一动作分支派生的平面根object继续存在，公共required自然仅为action；execute仍在自己的完整分支要求非空author_reasoning、goal及capability，字段说明明确只用于execute，不能为保根required而补nil/空串。JTC通用指引、JP输出/纠错说明及TaskPolicy同步表达直接读取与作者交付边界；工具与任务策略分别前向更新为b26-tools-v4、b27-task-v4。Common现shared_rules已经供应判断并约束coverage和假设，不宣称此前没有规则；在同一证据段细化“材料明确说了什么、文学解释/改作建议、未读完整设计或排他作者意图”的区别，允许有力度的评价，依赖未证实假设时就地说明条件或继续求证，语义版本升为b27-semantics-v6。存在性审计发现现AuthoringTask合同已有默认semantic_version，原先与Common另一个字面常量重复；默认值改为唯一v6定义，Common通过既有AuthoringTask.__struct__().semantic_version取得版本，公开消费者仍用Common.version()。Common已经编译依赖该struct，合同没有反向语义依赖；不新增API/module、不反调Common，也不为@enforce_keys构造假任务。不能加入词表、语义过滤器、额外模型判官或跨供应商新schema平台；Responses现strict:false及实际分支校验保持。

**测量消费者必须随真实职责迁移。** request_cost_construct现plain initial只有固定content却校验工具作者字段，此无消费者断言退役；固定execute响应仍从本次真正出站且唯一judgment_decision的根object properties选择唯一合法string字段reason或author_reasoning，并核实际action enum开放execute、实际响应action为execute。选择器不再读取或校验root.required，不能把平面公共交集当作execute分支义务，也不复制产品分支表或承担通用schema校验；旧矩阵中依赖required的拒绝预期退役，原证据保留，新测试只证明字段选择职责，不把畸形schema的选择成功称为应用接收。双/缺作者字段、作者字段错类型、重复/错工具、action声明不是string enum或未开放execute、实际响应不是execute均拒绝。实际两臂应用接收和completed构造闭环证明合法，原固定说明、空content、原始scripted_response及调用数照记；字段差异完整计入字节。仍为原七对、14构造、16固定响应、零实模，产品不恢复reason兼容，cost-final-03当前仍未执行。

**独立验证与前向预算。** 复用现JTC/JP/exploration_loop三个测试owner写独立反例，不建新测试模块：裸explore接收、额外作者键及非空content拒绝、无正文路径仍拒绝伪造原参数/id/content、真实两次读取与观察/版本/页范围闭合、只系统阅读进度、最后真实有来源回复；原execute/ask_author/普通reply和readonly AgentPlan完整作者说明保留。真实schema稳定性原例整体从JP迁入现judgment_initial_snapshot_test，复用该owner已有input与alias并保全原断言，只新增JP→JTC实际接线断言；迁后JP 2739行、snapshot 761行，不压缩代码、不放宽规模阈值。真实三wire矩阵核公共required与执行字段，成本选择器用独立字面输入先红后绿；格式、模块规模、原WIP正反还原、精确提交候选完整工程门和完整工作区扫描另验，不能用确定性文字匹配签文学质量。实现验证并提交后，仅为已消耗的两场前向登记count-06/quality-07，原输入、seed/runtime、一次batch/一次作者发送/零人工重试/900秒保持；尚未启动的role-04/g2-02/whole-02/style-03保留原JSON和预算，待新源码冻结执行。当前R05仍doing，所有失败原件保留，不签PASS、不推进R06。

**实施前反例证据。** `direct-explore-red-01`在HEAD `848b3738f04a599ff914ddaae6e0ad87324a023c`及未改生产源码上运行联合六文件：Common 15/0、Agent 5/0、Application 113/17，合计133项、17失败；owned `2211b8abbc5062e9`的真实child退出2、进程树完成、无超时，全部2669源码身份在执行前后不变，零模型/零UI。结果SHA-256 `49a0b7e005126d36825b3aff98b6be8845329836e3d1aefe83a87108063207f7`，独立逐项审计 `red-review.json` SHA-256 `fa6ec89ace80bc01028e60d1feb64d4f3821b9f00e5b3498ee870bd8a2d2143c`。失败由旧schema拒绝裸读取、仍接受作者字段及旧共同required触发；content/source/权限反例被更早schema拦住，不能把错误分类不符称为这些门已被绕过。第17项确见run_failed、未到awaiting_author，原日志未打印终止payload，其与同一旧bare helper/schema的因果归类保留为推断。没有夹具或编译阻断；测试冻结后才授权生产实施，旧红测及原文件哈希保留。

**生产语义反向复核。** 六个现有owner的实现保持原始content冲突门和唯一verify_tool_call，再按已解析operation省去直接explore的三项作者产物；DPS只改变该分支的作者事件发布，所有合法计划仍沿原叙述/来源/发布顺序。独立审计提出“完整材料可以恰好只有一个段落”的具体反例：Common新证据文字从单段改为段落节选，覆盖资格仍由真实供应范围决定。`direct-explore-production-02/selected.patch` SHA-256 `a0152ede2e8ea5bf3a4586b3d12bfadd0f634e2511635299118f4f4b065c0003`；独立审计 `direct-explore-production-independent-review-01/review.json` SHA-256 `159654750433b3f13a7e5ca227516ea77598c436a93b1f85b2fe9634a4b01492`，另以原HEAD/原baseline、当前HEAD/实施前、候选/实际三组差异独立核得JP原2项与JTC原3项WIP操作字节完全相同。UA-01 §5现役系统读取例示同步移除不属于其职责的模型正文/来源字段，合法计划的模型说明仍明确保留；没有改历史CP6事实。本段是实现与静态审查证据，不代签绿色执行、真实模型语言或文学分析质量。

**现役消费者与组合回归。** 逐块审计17个消费者候选路径后，实际迁移13个：唯一合同默认v6、当前版本断言、两个测试Provider及进入当前接收链的读取响应；4个仅含既有canonical history的文件整份不改，CP4/SessionMessageRead的历史段落与protected b29原WIP同样保真。Provider在构造处产裸读取，退役Stub无消费者的explore正文分支，保留登记/execute/ask/reply/完整计划的原责任；没有新增helper或产品兼容入口。`direct-explore-consumers-01/ready-03.json` SHA-256 `33560a48bace0e043c2a20d50afb49a4ae184462f5ef7033317d5f9037b6a3a7`冻结最终13文件与此前3个wire测试。第一次17文件组合回归242/2定位B29共享测试仍等旧探索作者事件；迁移为两次真实目录/详情观察后，第二次242/2又揭示“无第三观察”断言错误包含developer上下文观察。只将该反断言限定author可见读取，保留AgentRunServer原开发者事实流；canonical精确两次读取、query/coverage/角色refs/同源观察、最后execute原79字节及来源、候选/no_change/正式角色不变均继续核对。原两次失败及各冻结原件不改写。`direct-explore-green-03`实际Common 40/0、Agent 31/0、Application 171/0，合计242/0；owned `9b5683783ca4768f`的child退出0、进程树完成、无超时、执行前后全部源码身份稳定，日志SHA-256 `a719c540e067232b498aa074657302ac016c8084707a66bf47991ea691772bd5`。本次零模型/零UI；精确提交树的完整工程门与新实模仍须分别完成。

**精确候选揭示的动态测试消费者。** `commit-preview/direct-explore-contract-01`以29文件树 `1066a01e83cfd68869836c851f2cd68f115813fa`完整运行3584项、4失败，均来自现 `slice_verify_test.exs` 两个共享helper仍无条件要求作者说明；四项原业务断言覆盖章节结构profile、角色目录/详情、唯一身份、跨分句意图及不存在角色澄清，没有产品接收失败。原owned `ead8f92848e0a318` child退出2、进程树完成、无超时，日志SHA-256 `eb142b27bdbfe3528d9d4b67c9103c4a7a2f85381e28ebded4a979f1e5fb3a32`；执行前后源码/候选树稳定，后续格式/Credo/规模门未运行，原失败保留。独立所有权审计 `direct-explore-contract-01-independent-review/final-review.json` SHA-256 `9587f5bedaf7cad75b5111f6b3f2288a5f906b68ac9df8606d0d1c294b0b84c3`逐一核得2660个候选文件与tree一致，JP/JTC/VS原7项操作双向还原相同，候选排除原48项WIP与独立成本driver。新审计确认该测试文件不含原WIP，仅迁移两个既有helper：实际explore的键精确等于action与explore_request，其余动作仍要求原author_reasoning，空content及拒reason不变；逆替换证明四个业务用例和文件其余字节完全保留，无新helper或跨层调用。源码SHA-256 `4e8119c8a6f70c11d8b89fd9f367078446acde766c6722d51fb308e811814e06`，`direct-explore-slice-helper-tests-01/ready.json` SHA-256 `3c8b4ad2ffd4a0c02074c133643c5355de4b26a64709948fc2ec4773efc5799c`。单文件真实复测93/0，owned `207faca65efa1ea9` child0/tree_finalized、无超时、源码前后稳定，日志SHA-256 `ef24acdf168754e62bc0dda8a414f4f240f0f40801b582c17891779e7147aa48`；零模型/零UI。包含该修复的新精确候选必须另行通过全部工程门，不能将候选01改称通过。

**静态门的实际反馈。** 候选02格式门发现Responses测试两条赋值间缺空行；纯格式14文件证据只覆盖消费者13文件与成本driver，未覆盖此前3个wire测试，不能从编译/测试通过外推格式。原失败保留，限定行范围补唯一空行，其他测试字节不变。候选04格式通过、strict Credo退出8，唯一发现为JP narrative/4的三层嵌套，尚未运行规模门及完整测试。读取AgentNarrativeSource.verify_tool_call/2公开契约与全部分支后，确认其只返回:ok或{:error, term()}；同一既有函数展平为with先核空content、再核原调用来源，false保原ask_author/其他正文冲突分类，来源错误元组原样返回，成功分支保持直接explore无作者产物及其他动作原正文。没有新增helper、改顺序、放宽门禁或例外。`direct-explore-production-03/selected.patch` SHA-256 `ad13e4be53249091603849580bfe606f03a6f98e2ef3a3d01da6ea7d032adbdf`，相对production02只改变JP该结构，另五个生产文件相同，JP原2项/JTC原3项WIP再次逐字双向还原。上述是失败定位与修复记录，须由新的精确候选完整门禁验收。

### 16.28 直接读取修复的工程签收与成本选择器迁移

**产品候选已通过，R05仍待最终验收。** 产品提交 `a5577976cd55de1361be72b0b49f02f81f0b87ca` 的实际tree为 `0b673f10f2cfb15e6f16da05da84a9b9dab63245`，对应 `commit-preview/direct-explore-contract-05` 的30文件精确候选；2660文件独立checkout重新编译全部Novel应用，不复用Novel构建，完整3584项、0失败。格式、strict Credo、模块规模、diff、NEXT及设计追踪全部返回0，四个owned均child0、进程树完成、无超时；Mix owned `8ede4cac50fbfa20`，日志SHA-256 `75ea922e679b5561f7c45cdfc85178a0ad34589a4433b1abb98a731da2611dc5`。执行前后候选tree、工作区2669文件和选定源字节均稳定。独立增量审阅 `commit-preview/direct-explore-contract-05-independent-review/review.json` SHA-256 `8a96288a72621a4f008b32778d2c3c568114bcc644dca7b84d19cc27e3708f9d`核实JP展平仍先拒绝正文冲突、再核唯一原调用，来源错误原样返回、无新helper；所有原48项WIP保留。正常Git提交的tree精确等于已验证tree，未跳过hooks、未push，提交本身不改工作区任何源字节。该证明属于工程和接收边界，不签真实模型作者语言、文学判断或R05最终PASS。

**成本构造消费者的独立改动。** `request_cost_construct.exs`只迁移现有响应选择器：plain initial透传原固定content；固定execute根据本次唯一判断工具的root object、唯一string作者字段以及实际string action enum选择字段，响应必须实际execute。根required不再承担分支义务，实际execute分支的应用接收仍由产品验证。当前driver SHA-256 `4db26793026da5c8909134c8b8b990f039c74f2d48438ccc21c5607135e727f2`；原固定初始文句、执行说明、空工具content、Writer的7000字原文及后续队列字节保持，不增加产品reason兼容。成本driver与本节事实单独成组，不混入30文件产品提交。

**纯选择器证据的范围。** `direct-explore-cost-driver-pure-01`复用已有AST暴露证明，仅把实际driver的三个private选择器分支供测试调用，不运行main、DB、应用或transport；46项独立字面输入预期为16接受/30拒绝，输入SHA-256 `d867ff1b03f556b76b7021ee0b7fe83219fcc836f90455f480abcb2a85d518af`，预期SHA-256 `bc3ae449c804198bff0b177d34e0817247db368a303620731778f44257bb6e1d`。旧driver真实27通过/19失败，迁移后46/46；绿色owned `bee78c3b54062787` child0、进程树完成、无超时，结果SHA-256 `fa4c837611eff4b2fde4dc90a4f6cc102b28f8b04d331e8bdea1f33aa71a4dbe`，七项测试输入字节前后相同。旧31项身份保留，其中五项依赖required/plain检查的旧拒绝预期明确退役，再加15项边界；原6接受/25拒绝的旧执行结果不改写。缺失或不合适required被选择器忽略，只证明不属于选择职责，不能宣称畸形schema已获产品接收。精确成本候选继续复用同46项和原guard，加载已通过产品候选的实际RequestIR BEAM，并与成本候选源逐字核对；不借根工作区旧构建，不为纯选择器重复整套产品测试，随后完整工作区扫描仍须运行。

**七对真实构造尚未启动。** 旧prepared phase2曾在构造完成后仍校验root.required，已以新ignored准备版本 `cost-final-03-orchestration-02`迁移同一选择职责，并登记/核对实际执行四文件的路径与SHA；旧四原件逐字保留，原输出批次不改名。新manifest SHA-256 `46195f07b02a118252b007391d46bd94d950c410805401032b97d911a28682f0`，ROOT独立复核SHA-256 `5fd3adf9aa3e42d09972fe931d35cdbc5fce137cf3b72aa28d848d13322ccef0`。执行时必须调用实际phase文件，不能复制进临时脚本绕开__file__登记；在最终源码冻结后依次新after构建、14构造/16固定响应、7对分析，保持author/seed/runtime/初始DB/原文及before证据不变，零真实模型调用。当前只有准备和纯选择器证明，没有实际成本构造、请求成本改善或Token/缓存/延迟结论。新六场原生验证、七对成本及原scope完整出口通过前，R05继续doing。

### 16.29 最终原生回放消费者的目录与分页闭合

**成本分组已签工程门。** `81545ef64ea23686b2a24e5f0764b690857bf6a7`只提交driver与§16.28事实，精确tree `51458240ff8d5ad25c8d305ef62c884e2c252169`。其独立2660文件候选实际46/46，owned `3bee679ac7fed3cd` child0、进程树完成、无超时；结果SHA-256 `e17b64e96c5f7c78c0a3136dd5c4176c970d591eef11374314cec90e32ef99af`。实际driver/semantic来自成本checkout，RequestIR来自已验产品05构建且与成本源逐字相符，六项身份guard全真；格式、diff、NEXT、设计追踪均0。独立报告 `direct-explore-cost-01-independent-review/review.json` SHA-256 `97712803947edd6d8c7aab08223e3a3dd0e61db494933d69e21a8b30f8911ec0`签仅两文件，正常提交后工作区只剩原48项WIP，源字节不变、未push。真实成本构造仍未启动。

**执行前发现另一个现役消费者。** 六场live/r03-candidate入口预审未发现直接explore作者正文或固定作者事件次数依赖，原17源码和六预注册证据见 `direct-explore-native-preflight-01/review.json` SHA-256 `7445911981d5c7dd9dc7fe12da280babeab219c3772f15149fd657b878063cd1`。但最终F1文档提交后的确定性B71入口实际路由为full-read，现fullReadOutcomeChecks仍要求全部探索事件恰好2条，旧单测仅两个payload.query对象就通过。当前SliceVerify实际先archive_read/chapters，再读正文首页、再复制真实footer续页，共三次读取；独立反向审查 `f1-full-read-preflight-review-01/review.json` SHA-256 `03bc74a50fec992561a581f864eaf8f1b08929fd9afd69aff82edaa2eb18a9a8`记录18源。WorkspaceChannel只将author_visible的AgentEvent推送为agent_event，开发者观察不在本wire集合；状态快照又是agent_run_state，现received/topic/实际ACK run_ref/event过滤继续有效。本项是静态发现，尚无新原生执行结果，不改写原批次。

**存在性与最小设计。** 复用现authoring_scenario_evidence中的nativeRequestChecks及fullReadOutcomeChecks，前者只追加返回自己已经解析的末请求terminalExchange，后者在同一owner核全部owning事件；不新增parser、DTO、测试模块、全局过滤或采集平台。严格prefix成立后消费末请求图，避免将同观察在多个请求里的重复供应算作多次读取。以现observationRefOf把每条事件的observation_ref唯一绑定请求content.observation_ref，再沿原exchange核真实call_id及完整explore_request；事件本身没有call_id/status，不能要求或伪造这两个字段。三个实际读取必须按目录、首页、续页顺序闭合，目录包含章ref，两页为同章、同已供应版本、连续1–6000/6001–7000、total7000、offset0/6000及首页next_offset6000/末页null。query/summary/source_refs/versions按已供应原值相符；coverage只核真实共享字段与页事实，不能把请求额外的coverage_note/continuation_hint等强制要求事件具备。任意缺失、多余、重复、错序、未绑定或畸形owning事件均失败，不按tool筛掉反例。原工具闭合、footer字节、Scope耗尽、Base不重复、真实末页可见、零候选及生产计数不变门保留。

**证明边界与反例。** 现F1 start/final没有独立的正文/版本baseline；proseObservationBodyReason和singleDraftVersionReason需要独立expected，不能从被验证payload反造expected，也不能借用限定G2场景/目标的wrapper。这里证明同次真实事件与请求材料的一致性，不宣称独立核准DB正文或版本值；R05的G2/whole原文基准与六场语义证据仍分别验收。测试先在现owner提供独立完整请求/事件正例，覆盖目录及两页、真实coverage扩展，再以缺目录/缺页、重复/第四事件、错序、跨章版本、call/ref错绑、单边正文或元数据篡改形成反例；禁止把双边自洽当作独立全文真值。先真实红测、后实现与精确候选Node门，单独提交，再冻结完整工作区；count-06/quality-07及四场未消耗输入仍按§16.27原预算推进。本项不改变产品读取行为、作者语言标准、原失败原件或原scope，R05继续doing。

**红测与实际查询来源。** `full-read-consumer-red-01`在未改生产实现的HEAD `81545ef64ea23686b2a24e5f0764b690857bf6a7`上真实运行68项、38通过/30失败（包括失败的父测试）；owned `909371fb09935d94` child1、进程树完成、无超时、源身份前后不变，日志SHA-256 `496711d65dc2af0f906e0f51d690d7687c00296699dc10ed59bc4d6d089390c3`。新完整请求先通过全部原请求门；旧“两query”例明确得到所有旧门true而误授，其余多数失败来自新增判据尚不存在，不能解读为30个独立产品缺陷。随后反向核查发现默认SliceVerify目录请求为裸chapters，原调用、实际观察、作者事件三端都保原值；JSON仅是另一条合法输入，不能用它替代默认路径覆盖。补充报告 `f1-full-read-preflight-review-01/query-alias-review.json` SHA-256 `268d3b3cc1c1242cc7457ec8d5166023bdc5158a551a78fc11013eb4ba1c3b31`。正例须覆盖实际bare与三端同值JSON，单端改成等义JSON仍必须失败；现fixture Provider实际记录canonical IR，故亦须经现irBodyFromWire和真实reader覆盖IR对象参数，不能仅测Chat参数字符串。完整固定事实归现fixtures/authoring_run_scenarios，无同责现成factory，已审新增局部fullReadScenarioFacts；不新增文件或parser，原样本/失败原件保留。

**新增消费者的真实原生验证顺序。** 单测及精确提交门通过后，先在最终冻结源码上执行一次既有B71 full-read确定性原生回放（新tag `b87-r05-readbind-01`，一次作者发送、零手工重试、零真实模型），验证新证据消费者与真实应用输出的接线，再启动六场live预算。使用原scope记录start/finish绑定；若源码此后不变，该实际绑定可供F0完整出口复用，不为它另建scope。F0通过后才写R05/NEXT事实并提交F1；F1仍须在新文档源码身份上另作既定确定性回放和原scope完整出口，不能借用F0绑定。此顺序针对刚修改的原生消费者及已发现的shape差异，不代签六场实模或成本。

**实际落源与红绿结果。** ready02在原实现上真实运行70项、38通过/32失败（31子例及1父汇总），owned `ffc5c9cd0495a596` child1、进程树完成、无超时；日志SHA-256 `b7c20046cfa068aab694e43f575b9639c83043d1f03902fb1e68e547ad604b0f`，源身份不变。其中2项合法wire正例及28项反例因新增键不存在而失败，另1项直接捕获旧两query对象误授；没有语法、加载或fixture执行错误。首正例的IR断言和逐项翻转旧门的循环位于失败断言之后，红测没有执行这些后续分支，不能代签IR路径。A独立静态报告 `f1-full-read-implementation-independent-review-01/review.json` SHA-256 `3b7859a0e12ab7807f3e65b6e6dac9405fa9bf427c92309a1e1c5b35649cb6e7`确认真实bare/IR字段、末请求身份、共享coverage和旧门保留；复用frameBody不存在实际回环或加载期I/O。随后唯一生产owner以五项fenced精确编辑落源，实际SHA-256 `621eb40f8a7324771497a18defc33ec0cbd4979157529aced7110f515ced4fe5`与已审候选逐字相同，逆操作可还原全部原字节，应用报告SHA-256 `a85c2a6bed4067528058d6aa1edfe7fcb4f56c72cd694be17dd91157b89b5a0f`。ROOT绿色 `full-read-consumer-green-01`真实70/70，owned `841b647065f1d351` child0、进程树完成、无超时；日志SHA-256 `d8e7755aee9d5d726d5c29dfdc88b4201bde617bacb609f558f4878c73398af6`，源身份不变。该次才实际覆盖新增canonical IR正例和逐项旧门反例。测试/既有fixture分别1496/263行，未删反例、压行或提高size基线；只用现有三个源码owner和本节事实形成四文件可审提交。以上签单测与同次材料闭合，不签真实原生或独立正文基准；精确候选工程门、完整扫描、六场live、七对成本及原scope出口仍按原要求，R05继续doing。

### 16.30 Markdown硬换行的原生可见证据闭合

**已提交工程门与冻结扫描。** `4941fbb6bbc7f8c61b60375a234d75b985ceb3b0`正常提交§16.29四文件，tree `bd8d788f9476a4404d43d3a023d3f4e6f3aca9fd`与已验候选相同。独立2660文件候选实际70/70、0跳过，owned `4d76bce147762939`；规模门owned `1f3a3b26a5ecbb64`，diff/NEXT/design均0，五项身份guard全真；独立审核SHA-256 `ceb01e1efd4213d9cf120006d30599642960da306af23ec7dbc0006dda1b508b`。提交后2669源字节不变，仅原48项WIP、index空、未push。`full-static-05`在该HEAD和fingerprint `fa430b04bcc5c5ceea711f374a6c58b9d6bca8b750ac89fd6e475b3aac974f17`上执行全部21项，20原始0、gitleaks原始1、0跳过、0阻断；8项仍为7 false_positive和1既有accepted_risk，与04规范化发现及处置逐项相同，不能写成21项原始全0。唯一touched是原48项中的design pen、字节与04相同，标记来自现文件级算法。owned `b29400e2d42a3a8a` child0、进程树完成、无超时，前后身份不变；report SHA-256 `17c183e0fec7028767d81f58b34120907023dadc14fbc37d84d6ef665d90599e`，独立元数据审核SHA-256 `e1ca80db239e64d7fbbb79987a78abd071ce5f75fec44d989e2773e9567c7a69`。

**确定性接线已真实验证。** `b87-r05-readbind-01`在上述冻结源码上实际20/20，一次作者输入、四次slice_verify确定性Provider调用、零真实模型；三条author探索事件与末canonical IR原调用/观察按bare chapters、offset0、offset6000闭合，同章同供应draft版本2、范围1–6000/6001–7000及next6000/null。真实窗口首尾截图显示目录、两页阅读活动及末页手印事实，无待定卡；原始文件46项前后SHA相同。summary SHA-256 `79daf0ba889913bca150af0e144b0e36216faf359a67be098db01ebfb967aed6`，原e065 scope绑定在 `deterministic-readbind-01/binding.json`，SHA-256 `5ea46806925fb36fdc82194c990158579ed93c1cd000467066aa73c69c50fb83`。owned `166bc70a240be2f2` child0、进程树完成、无超时、53779ms；独立审核SHA-256 `153e588843160561af66c4c94abe6d7a61ebca5f93ec52f693f2c9ba072ce470`。该结果签接线与同次材料一致性，不签独立DB正文基准或实模文学质量。

**首场live的原失败保持。** 前向准备仅将count-05/quality-06改新id及输出目录为count-06/quality-07，其余输入、seed、runtime和预算逐字不变，四场未消耗预注册不改；准备manifest SHA-256 `529406de4de0264d9f9c591edb72f9225e2c873bc169abe002e1281b796515a4`。count-06在同一HEAD实际只发一次作者输入、一次Splash调用并返回HTTP200，usage为input10728、cached0、output65。回复原文为三行“总章数：2／有正文：1／还没写正文：1”，原source以Markdown两空格换行分隔；数值满足冻结2/1/1，真实final/start/end截图和AX均完整显示三行。材料/调用/源身份/成本分类门通过，唯一author_visible因reply_text_mismatch为false，summary仍5/6、all_checks_passed=false，driver0/runner1/binding1。owned `9f0a1587b44e6ebb` child1、进程树完成、无超时、30144ms；summary SHA-256 `7a4e7fe2a693a0f6589d141c3e290084e7a0b65bac4b6b0e51cc83e15c89db04`、failure SHA-256 `e2b48006d99c0c2f1bfb8ce333231aa665abe43ec27a934fc1327e9110932e44`。不覆盖原summary/failure、重放旧batch或用截图代签原失败；后续五场及真实成本暂未启动。

**根因与现有owner。** 现authoring_r05_evidence的replyInline把AST break降为普通flow换行，replyParts再折为空格；replyActualUnits却将同一AXGroup的三个无空白叶直接拼接，导致expected与actual均1 unit但分隔信息不一致。count-06实际三叶属于同一/18组、纵坐标510/535/559；不是未交付或模型数字错误。该659行owner和464行专属authoring_r05_reply.test原本与HEAD及直接explore重构前字节一致，属于被新合法回复形状暴露的既有验收投影缺口。复用现Markdown AST、unit matcher、validRect、group/page/match/visibleInput/replyViews；不新增parser、公开实体、模块或产品格式限制，不改Renderer、ADR-0036和模型指令。

**最小修复与反驳条件。** 仅在现私有parts保留明确hard-break标记及AX实际叶边界，原text不重写；明确break可消费同unit正确offset的相邻叶跨行证据（两frame有效且后叶起点不早于前叶底边），或单叶已存在的真实LF/CRLF。普通CSS空格仍须消费至少一个实际空白，code字面空白逐字匹配；缺frame、同行、重叠、错误断点不能补成break。matcher在raw offset上处理首尾范围，单个零宽边界只能消费一次，邻接显式换行不能重复计为第二份证据。先在专属既有测试owner写独立正负样本再真实红测：三叶/单叶换行、代码邻接、连续break、缺行/错序/改数字、断点与frame不符、普通空格丢失、首末视口分别核验；原错轮次、重复、截断、跨区和采集身份门保持。实现、单测、精确三文件候选和新完整扫描通过后才登记新的count批次；未消耗的其余输入保持原预算。由于源码将改变，readbind-01仅保留旧冻结身份的通过事实，F0须取修复后同源码真实原生绑定，F1仍另跑既定确定性回放及原scope完整出口。R05继续doing，不推进R06。

**独立事实与实际红绿。** count-06独立报告 `count-06-independent-review-01/review.json` SHA-256 `19df7ffca6557274fb92a5d914709088326dfad23dae04cb0c70c82b8e008933`核70原件和3附加身份文件不变，回复canonical/ProviderOutput来源、author事件、turn_result及raw_content同源51字节，SHA-256 `07eb3b85370f9e9ede332d45701ea803691772ab7fccc5fe175d3d7315d597c3`。此处未采集raw HTTP/SSE字节，不能将持久来源闭环夸为原始SSE证据。修复测试ready SHA-256 `518476c510389316178bfc04a58a3c0651feb85d81d3a0fd98fec9245d66ff3a`保原24949字节为精确前缀，只在现专属文件追加七个顶层用例，464→581行。ROOT原实现红测 `hard-break-consumer-red-01`运行两个现有测试文件，62项中58通过/4失败，无父汇总失败；owned `c7fb79d725126035` child1、进程树完成、无超时，日志SHA-256 `c331a1c680b45f8f4a3c4e31c0bdc906519532d2cc470415f21ba0297ccff66a`。四个实际失败分别是合法三行跨叶误拒、普通空格误授为hard break、代码邻接跨叶误拒、两个break被单LF误授；它们体现同一投影缺口，不计作四个独立产品缺陷。相关用例中的后续视口、代码收缩/首尾空白、零宽边界复用等断言被前置失败挡住，须绿色实际覆盖。B唯一生产候选659→691行，经A静态独审SHA-256 `d934bb3084b49e69367e2e959383afaff6b906aec5d913c1329d5543cc2d4f88`及ROOT审核后，以一个fenced change应用五处修改；实际SHA-256 `3ff374278d15888c7a2b2c45af22d476b36706fd9361d0aeed33e12b7f3f2dd6`逐字等于已审候选，逆操作恢复原文件，应用报告SHA-256 `0ccba7b2f8574583d0cf68e1de9fb3c7d72af2a9b1106926dcd1036a736d26ff`。ROOT `hard-break-consumer-green-01`同一测试输入实际62/62，owned `af16fc9139fa81c4` child0、进程树完成、无超时，日志SHA-256 `b4d9e84805805224d329378f0a7f41122a0a7c881e44fde94a84f8f90ba5cb82`；红绿各自源身份前后不变，零模型、零native、未重verify count-06。精确候选将以同字节frontend package及pnpm锁绑定现第三方安装（安装锁与冻结锁逐字相同），不借根工作区源码；本组三文件仍不与原48项WIP相交。以上签局部单测，不签新的live场景或R05出口。

### 16.31 冻结实测后的作者出口与改动范围复审（实施前）

**已提交工程事实与冻结边界。** 硬换行修复以 `c327165cec0f17da3eb9c064e82b5dc071d3bd60` 正常提交三文件，精确 tree `7ce0c9f708030782fd9b7c368175d0d741561737`；独立候选实际62/62、0跳过，owned `024ad3943e7f7331` child0、进程树完成、无超时，规模/diff/NEXT/design均0；独立报告 `hard-break-consumer-01-independent-review/review.json` SHA-256 `566826149242eb4b5ecbed9113dd42c1d2a1deabe6ad62c0f618e4bd995be075`。提交后仅原48项WIP、index空、未push。随后 `full-static-06` 在2669个源条目上完整执行21项：20原始退出0、gitleaks原始退出1、0跳过、0未处置阻断；8条发现仍为7误报与1既有已接受风险，规范化记录与05完全相同。source SHA-256 `ee27ec663df8ba01f1e16f1b5d1fbf77a92affa06136d6952370c160ef00f67d`，fingerprint `bb478d6fa8139ac95acf4722b859f914470c430326b9a5c663b6cdb637199464`，report SHA-256 `d98d11fd07f8e9f635a718e62e11bd105b3d5d63e3599d676c620a4aad077bbf`；独立报告 `full-static-06-independent-review/review.json` SHA-256 `90e23e5502a6bc36eb9809ba1a48daf850f980b93b2155ab0ebe2c7346e25177`。五场实际执行后再次独立核对全部条目、HEAD、原48项WIP与空index，冻结结束证据 `g2-whole-freeze-release-review-01/source-review.json` SHA-256 `00e8d5e0b3880f4a723b044c12a42f0749857aa079a0274e35f0de395366514d`；后续设计与实现不反向并入这份冻结。

**五场真实结果分层。** count-07一发一调用，实际回复“总2章、有正文1章、未写1章”的三个数量正确，7000字正文未进请求；完整来源、首末AX和Canon保持均经38项独审，72原件hash不变，报告SHA-256 `cda89773ae7949f09920a35b8452e91aedd99062282d8a78b8517789ab632ff8`。quality-07一发两调用，实际378字符/1134字节、draft版本2完整进入终局判断；直接读取不制造作者叙事，最终作者原文与来源、AX闭合；32项独审及72原件hash相同，报告SHA-256 `9f91f67f4ecda642c66f4f94eac2a07b690cfdd1d4aa504c1e036ce66b05bdd4`。该分析明确一行计划只是预览、完整意图与角色档案未读，条件化提出后文伏笔；“本该确认”和“很强”仅按本章情境的规范性文评与三招制敌的呈现解释，不签既定职业习惯或全局能力。两条memory读取计数各加1及两条引用日志单列，不能写全DB不变。count-06原失败未改写。

role-04原生机制25/25，真实目录/详情消歧到老沈，唯一待采纳候选只改叙事身份，原角色与正文保持；主说明501字节自然语言及来源正确。但原执行目标中的 `ENSEMBLE_POV/PROTAGONIST` 经frame徽标的HTML title实际进入AX可访问描述；这是作者出口，不能因主正文无枚举而豁免。ROOT据现UI文案边界判该场作者界面语言 **FAIL**；独立报告 `role-04-independent-review-01/review.json` SHA-256 `c19e9998eb2e71b9d5a72992ed5a80ba7b2df63485635968524ca81af49e2fb8`保留机制通过和反方意见。该登记未规定temperature，实际三请求0.2来自现JudgmentProtocol，不能用其他场景的0.7误判；请求high/32000、维护窗口与模型context分别核对。

g2-02原页面仅签author_visible，不能从1/1借签全部机制。ROOT另以现只读 `audit-g2` 实际核5个原生调用、两页相邻请求、当前Writer两个NativeObs、目标段候选与引用；输出 `g2-02-audit-cli-01/audit.json` SHA-256 `e044cdc31ab6c30f1ba493e4162ca10de1fe115cdad39db91e47a635901b05e7`，owned `33460742025effaf` child0、进程树完成。56份原有文件不变，SQLite只读reader新增wal/shm侧文件保留，不称目录零变化；首次Writer的片段ID作者说明被现门拒绝、第二次有界纠错被接受，计入实际调用，非人工重试。另有独立范围反例：Judgment真实选择seg_1至seg_5，却将未选seg_0说成仅“开篇锚点与首句”；seg_0实际0–3967字节、1347字符，包含36次重复句。选择前与最终Writer均已取得它的完整文本和真实边界，故不能归因为材料未供应。保留未选字节符合机械范围契约，但与该模型承诺不符；该项不按文学偏好豁免，分段术语与选择义务继续单独核查。

whole-02原生机制6/6，完整修订基线与整章范围检查通过，但实际Writer `pcall_mwp6s25f_15/prun_mwp6s25f_16` 的rationale为“依据本次 chapter_read 读到的全章正文……”；406字节经raw_arguments、canonical、候选、UI和AX逐字相同，候选末屏实际显示，判 **FAIL_AUTHOR_VISIBLE_LANGUAGE**。原summary的机制pass和全部原件保持；截图SHA-256 `9fbaf171e765749a075f24c38525d36b5ed898b55695e0ca4c4928f0c7559859`。现Common作者语言及v6规则已实际供应，两个used_context_refs也真实绑定，不能写成规则漏接、引用缺失或UI自行代写。独立owner诊断 `whole-02-writer-rationale-owner-review-01/review.json` SHA-256 `bdf00b44883432bf203f44ed2560333ca95919b3f3d0b0fc9c76f5fe6febedd7`。style-03、七对成本和最终scope出口均未执行，R05继续doing。

**作者字段的接口澄清。** 创作理由有独立作者价值，保留现rationale及原始输出；机器使用声明已有self_report.used_context_refs，不新造字段、说明层或审稿模型。现Real原生schema仅声明string/null，局部领域文字只有“一句话依据/修改依据”，没有字段受众。仅在同一rationale schema补短description：明确它直接展示给作者，解释创作取舍、作品依据与预期作用，遵循已有共同作者说明规则；引用身份另由现self_report字段承担，无须说明可省略/null。不复制整段Common规则，不改变required、nullable、接收、原字节、纠错和伴生物契约；不加词表过滤或事后清洗。Common规则文本及结构语义未变，保持现v6/v4与tentative_artifact_v1，不造平行版本实体；真实source与tools字节另冻结。单次模型违约不能证明缺description是唯一原因，新测试只证实际接口供应，作者语言仍须新实际批次独立判断。

**内部目标与作者展示分责。** 已查现framePresentation、copy、WorkspaceChat、五个应用结果生产者、foundation schema及trace/replay消费者。frame_summary.dialogue_goal副本有两个作者展示出口：徽标title，以及未加载原turn的待答卡header；完整作者说明、AuthorQuestionRecord问题全文/状态与底部回答能力另有现役来源。退役这两条展示链后，该frame副本仅余类型、fixture及验证报告元数据，没有独立生产责任；同批退役该投影字段、七处构造、生成类型、测试与报告副本，保留domain/execution目标和trace_summary的真实来源，不双写、不造display_goal或兼容回退。framePresentation只承担现类型/决策到产品label/tone/visible的映射，删除无消费者goal/title及copy拼接函数；未加载问题继续使用原结构化问题与状态，不新增改写摘要。UI设计先在41§4.2明确正文、悬停和可访问描述均受作者出口边界约束。已查看原型ZOwOi/DM8gx：结构骨架与模型原话分责、执行细节归开发者，未定义内部目标的作者tooltip；原pen保留不改。先在既有映射和真实Workbench测试owner建立独立反例，保护原作者正文、同名技术词的真实创作语境、历史/待答状态及回答入口；再实施同批消费者退役，按可审粒度提交。WorkspaceChat与copy分别7行、19行原WIP已另封SHA/patch，必须逐字保留。

### 16.32 作者说明字段的局部红绿（R05仍doing）

现Real的`rationale`字段已按§16.31补受众说明，不增加实体、接收分支、兼容路径或改写器；原`string|null`、可省略、items必填项与独立`used_context_refs`保持。既有`RealTaskPromptTest`使用真实`Real.request_ir`及chat_completions投影，独立固定字面核作者说明、初稿/整章/目标片段三种请求及共同规则恰一次，未复制生产schema作为预期。

第一次`rationale-interface-red-01`实际6项/1失败，但失败来自新测试把既有`AuthoringSemantics.validate/1`的`{:ok, task}`错写为`:ok`，不是产品反例；原日志SHA-256 `2d09b52056dabcfaea6deab7c9a1fef07b5dbe8677468cbe737670a2aa780e4f`保留。只修测试返回形状后，`red-02`实际6项/1失败，明确落在实际工具字段description为nil；owned `6d26f9e500129fc2` child2、进程树完成、无超时，日志SHA-256 `8decab36caaf4bcf57e40b55f47532a4967fd872e478b12fc5a11853e195c72b`。应用唯一生产字段描述后，`green-01`格式检查0、6/6通过，owned `c07a9977caa89aa2` child0、进程树完成、无超时，日志SHA-256 `f2c01990661d482586d22bb853e99a2a9aec2ec5db7bc7dec8f53b1de7850e35`。各次源码前后稳定、零模型、零native；三个场景后续断言在绿色才全部执行。此处只签接口供应与既有结构不变，whole-02作者语言原失败仍保持，新真实语义验收尚未开始。

### 16.33 内部目标展示副本的完整退役（局部实施已验证）

上一组已正常提交 `8163c65ca9cd207b40c567b944c0780d1e10274b`：三文件、精确tree `e9c69209109197efbcd03fc96a34637cfca5acc3`、未push，原工作区字节与空index保持。精确候选实际28/28、I1 4/4、I2三对不相交、I3决定性Layer B 3/3（Layer A 0/3仅参考）、规模0；第一次候选仅因任务文档EOF多余空行总失败，原件保留。后继仅去两个LF、其余2659个tracked文件及mode完全相同，经新diff/NEXT/design检查及等价证明沿用行为证据；独审SHA-256 `b2ef78d73fea1d335cba809d7b95865e754709037fe77642ac4a2f2e5790ac90`。候选只复用36个当前锁匹配第三方缓存，Novel源码独立构建；未引用的旧paper_trail缓存被排除，不计为产品故障。

按§16.31实际退役两处UI旁路及frame投影：framePresentation只保label/tone/visible，删除无消费者goal/title及copy拼接；完整作者正文、问题Markdown、状态、身份、已加载去重和底部回答操作保留。服务端五文件七处生产者同步删除该副本，权威schema只删frame_summary的属性，domain/execution/trace_summary目标不动。当前fixture、两外部报告转抄与测试同步清理；扩充审计另发现十处多行seed，共十一份seed均有现manifest和tauri入口，全部同批迁移，无原48项WIP交叠。后端17文件实际逐字等于已审候选并可逆，应用证明SHA-256 `adcc0d074e7cbb5f38ab091813168957892f6b4c4dae68b91134bb5bf13c1676`。前端及schema九文件独审SHA-256 `5721872575e8499a2f0e37a89ad67c1a168b93652986f7eb9026c78b5cf8213b`；WorkspaceChat的7行和copy的19行原WIP完整保留，提交候选将单独排除它们。

两个既有UI测试owner先建立六个独立反例：包括自然中文内部目标、当前/历史回合、未加载及已加载待答卡；作者的正文和问题同时合法使用相同英文词，不能被过滤。mapper期望为独立固定整对象，不从被测函数反推。`audience-ui-red-01`实际28项中22通过/6失败，错误均落在原目标旁路；owned `57ab44276a689083` child1、进程树完成、无超时，日志SHA-256 `337d38eeed255e9204add9810dff1104dd2747dd51c1a9282f94335128a740a0`。删除生产副本后`audience-ui-green-01`四文件58/58、全前端typecheck0，owned `2ef08549b40fc360` child0、进程树完成、无超时，日志SHA-256 `bb5d505ba7ffe3c109d28cd7604673dcb41307b6859db0e808d342d53f079169`。

既有DPS测试先明确frame不得有goal、trace必须保原作者目标：`audience-backend-red-01`20项/1失败，原frame确有副本，日志SHA-256 `7c3511c2b26a26e03fc333743bb14c99af0282376dbc28d789bd01aab8d9b7b6`。五个生产owner应用后，`audience-backend-green-01`全项目Mix格式检查0、compile warnings-as-errors 0、3587项测试/0失败；owned `0ad7d713cc30ec86` child0、109820ms、进程树完成、无超时，日志SHA-256 `aeb107491685459b1c81eaa8adf52571154c8b88f28d65ec3de8cdb2bbf378a0`。上述红绿各次源码前后稳定，零模型、零native，不代签真实作者界面出口。

生成类型由现`pnpm codegen:schemas`在独立镜像真实生成45份schema及21个display域，依赖锁逐字匹配；仅turn_result_v3和author_action_result两个生成输出改变，均只有frame目标属性删除，trace目标保留。owned `e6e80f807b5c9cf3` child0、进程树完成、无超时，差异证明SHA-256 `c037f41f6668e3e208a4244bfd27aa4c0ee6317fc7c4a12173a6a3021962b8a0`；实际生成字节经fenced编辑应用，未手写另一份类型契约。后续仍须精确本组提交门、同源码原生与成本及原scope完整出口；R05继续doing。对真实G2候选的继续审核还发现局部替换使用空行猜测片段对应、整章采纳以机械分块数/字数比例误判范围，以及pending再修订/作者编辑的平串路径；它们尚未实施修正或执行真实采纳，下一设计裁决单列，不能把已有候选可见与机械材料PASS写成可采纳成功。

### 16.34 真实区间替换、作者编辑与整章采纳的前向合同（实施前）

**反例与历史边界。** 继续审核 g2-02/whole-02 的实际候选后，已确认“材料完整”“作者说明正确”“候选可应用”分别需要证据。G2 已接受的一个 body 绑定 seg_1…seg_5，现普通采纳静态推断将因 1 piece≠5 IDs 拒绝；它与未选 seg_0 仍含36次重复、却被模型说成只保留开篇锚点和首句的范围承诺违约是两个独立问题。whole 实际667字符/1967bytes、18个单LF非空行且无空行，对比六个源chunk，据现 replace_scope+complete 路径将先在重分段等数量门拒绝；半长度门在该候选上被前者短路，若到达亦将拒绝667<3500。两场均未执行采纳，不把推断写成实际事务失败；原材料PASS、语言/范围FAIL及所有原件保留。

依据 C 的 `g2-02-adoption-representation-review-01/review.json`（SHA-256 `d0551dd5aa4e8ba79388a70efaf4acfd3bf2662983d69a99ff3fe50975af6278`）、`consumer-addendum.json`（`ee0b31265f78d17a29049fcbaea39438a12759eddeba406e0e25461965178d07`）、`whole-apply-facts.json`（`afe5d3a981e262a07916010bcb43c4e8973bd84453eff6fa24f0a84eb5ec9ea2`）及 A 独立报告 `g2-local-revision-representation-independent-review-01/review.json`（`dcabf61ce2069223b5b4d3a043f758009cde94cc2e724ba61c62f0722a33262f`）冻结以下实施选择。该报告核查时19个owner中18份等于真实native源码；WorkspaceChat已在受众修复中前向改变，但原editor区块逐字相同（SHA-256 `3f2a8eacaf3c15eb41444012aada9e00a27f889184d95f4294cfba656963a4d6`）。本节不把后续源码并入full-static-06/原native身份。

**存在性与方案裁决。** 采用 VS-00M §6.2 的明确源区间方案：prose items 已是同一整体采纳单元，不是可独立采纳的替代方案。两个真正新字段是 `item.target_segment_ids` 与 `action.payload.edited_items`；没有现成映射可由原 scope、revision_of、effect 或 content 替代。复用 item.body 为唯一替换正文、现 ChapterRevisionScope 为授权和来源复核 owner、LocalizedRevision 为纯区间绑定/应用/回执 owner；Common只做基本形状，实际Task/Scope选择字段适用性，Application复用callback，Persistence事务复用同规则并重核freshness。拒绝以空行/位置猜映射、强制N个自然段、隐式whole回退、正文副本或新patch平台；所有规则、覆盖/授权边界和来源不变量只在VS-00M §6.2定义。

**消费者闭合。** 现 ToolOutputContract 会重建白名单item，AdoptionWorkflow只传flat content，且prose item_body和仓储projection_content均有trim；旧editor把items拼成edited_content，pending普通再修订又丢失scope/effect/版本/hash。因此本次必须贯通原生schema与归一化、Domain item、PWF实际请求和接受前纯回调、pending/恢复、已开放quality修订、作者编辑、AdoptionWorkflow attrs与事务；attrs 直接传既有 items 概念，Local.replace_segments/3 消费该列表。各 item 内 ID 依源顺序连续，外层顺序不决定应用结果，授权并集严格相等。pending/quality 共享现章事实读取与 ChapterRevisionScope 的窄 payload 复核提案，不各复制 guard。body验证非空但不改原binary；whole按原items顺序以固定两个LF连接，不据自然段数推范围。真实partial不能升级complete，内部持有全章不自动扩大作者选集；format_only保持现ProseFormatting。原始Provider字节、被拒调用、usage/计数、作者修改来源及原采纳权限保持，不恢复历史兼容或在编辑后把作者正文冒作模型原话。

**版本与新增API审核。** 前向采用 `tentative_artifact_v2` 与 `prose_writing_v2`。通用输出ref由现ToolOutputContract新增窄纯 `creative_output_contract_ref/0` 单源提供，Registry五项creative output声明、CreativeToolAdapter、FactInventory聚合ToolResult和Builder通用输出引用它；不从虚构registry条目取聚合ref。getter仅返回现合同标签，不读registry、不调用Domain/Application、不新增模块；已查该名字/等价contract-ref getter不存在，现ToolOutputContract依赖仅Common作者文本与Foundation枚举，Common→Common/Foundation方向不变。prose专有输出ref在现Builder单一定义供普通prose与章修订使用。Registry原 `input_contract_ref=prose_writing_v1`、其他input refs与tool_version保持其输入职责；另外独立修正JTC target_segment_ids的机械块选择语义，前向采用b26-tools-v5；这不是角色输出v2的连带升版。Policy b27-task-v4与Common v6自身未变，保持。不引入output_schema_ref新真源。

当前输出ref迁移范围为9个既有源码/测试路径、24个输出命中：CapabilityRegistry（5）、CreativeToolAdapter（1）、FactInventory（1）、AuthoringTaskBuilder（7）、Agent AuthoringTaskFixtures（5）、RealTaskPromptTest（1）、RealTest（1）、CreativeToolAdapterTaskTest（1）、Application CreativeArtifactTest（2）。其中5处prose输出ref改v2、19处通用输出ref改v2；另一个同名input命中保持v1。21份B27冻结snapshot及本文件§16.31当时rationale annotation-only的v1事实不改，不以批量替换抹历史。完整路径、行号、用途和保留项随本次ignored设计候选manifest列出；真实实现前按fresh来源复核。

**测试先行与退出边界。** 既有owner先验证多源片段合一段、单片段拆多段、非连续修改保中间字节、片段内受保护首句、原始列表重复/非string、未知/重叠/漏目标、同字节no-op回执、stale/hash/跨作品零写入；现真实request测试验证字段和来源供应、坏映射在发布前闭合原call并有界纠错。加入pending/quality合法入口与作者编辑后映射/权限保留、恢复/幂等/回执，以及whole合法大幅缩短和改变段落数的实际采纳回归。正确窄选、full baseline/used refs、未选字节、format_only和作者确认门不能削弱。迁完后删除空行N→N、旧全文重分段/比例及确已无消费者入口；复用现 TOC.validate_unique_item_ids/2，不造第二全局去重器；按实际规模 ratchet 验证且不提高 baseline，必要职责拆分须先查重审核。原WIP逐字保护，验证后的代码按可review依赖分组提交。本节仅设计，不宣称单测或新的实模通过；R05继续doing，style/七对成本和最终scope出口仍待合法新冻结与实际执行，不推进R06。

**实施 checkpoint：职责收口与已观察证据（2026-11-20）。** 以下是本节设计之后的实现事实，不改写 g2-02/whole-02 原批的材料、语言、范围或未执行采纳结论。现役规范仍只在 VS-00M §6.2 与 UI42 §4.4 / UI46 §6.1 定义；本节前文的 pending/quality 表述按后续可达性核查收窄：当前 scoped 的真实调用是 pending 候选预检与再次修订，普通质量修订虽有生产入口，却没有生成 scoped quality action 的链路。保留普通质量链回归，不手造 available_actions、不新增质量动作，也不把现 Service 的存在当作 scoped 功能已开放。

**新增 owner 与规模归属。** 同责查重后，只把既有可选创作属性归一化簇移入 Common 的 CreativeItemAttributes；必填字段、原始正文与来源区间适用性仍归 ToolOutputContract，leaf 复用 Foundation.NarrativeRole.t()，不复制枚举或声明另一份公开类型。测试规模收口按变化原因完整迁移：新增 apps/novel_application/test/novel_application/chapter_revision_scope_test.exs 承接原 B28 的 @matrix 与五个纯授权/候选复核用例，原 B28 保留五个真实读取/再修订 IO 用例，原十个测试名及输入职责保持；新增 frontend/src/components/WorkspaceChat.editing.test.tsx 承接实际编辑回调与异步交付生命周期，authorVisibleOwnership 回到作者正文/来源归属。没有提炼新的 fixture 平台、增加编辑 state/store、压行或提高规模 baseline。

**范围降级的真实反例与修复。** segment-scoped-declaration-red-02 实际23项/2失败：残缺章级声明被 AW 签为 :ok，PWF 又错误进入普通 Writer；owned 075e1d2755dfa11c，日志 SHA-256 e0c4f4ff34577e5b0a922ccaea416b8e50fee2f5bde9f882b256de960424c21c。现由 ChapterRevisionScope.declares_revision_scope?/1 统一识别原范围声明并只决定严格分支，不授信、不补字段；AW 核 scope.kind 与 modification_scope/effect 一致，PWF 保原候选、原授权及 fresh accepted 复核，并接回既有错误归属。残缺或冲突的声明不再降级到普通候选、平串编辑或保存；独立反向审查与红件均保留。

**失败分类与格式职责。** segment-contract-green-01 名称不代表结果：实际460项/4失败，日志 SHA-256 4739b3417bf1ff9160aceabcfbc48f262bc851320ff89e96592a95abc9e09353。其中一项是真实生产归属错误：新正文 items 预处理先于原格式方案 owner 返回 incomplete_scope。修复仅按既有 prose_formatting_plan 类型谓词把原 attrs 交回格式路径，仍由原 ProseFormatting 契约拒绝坏方案并保持 invalid_formatting_plan/零写入；没有按任意 format_only 字样放行正文。另三项分别是硬编码 revision=6、把既有 failed/recoverable TurnResult 误认成错误二元组、以及把持久 JSON 键形状与内存 atom map 直接比较；仅修正这些测试供应/断言，仍核真实版本/source ref、失败不持久化及完整原 scope/effect。早期失败、警告和原日志不改成通过。

**已完成的定向绿门。** segment-contract-green-02 实际 Agent4、Persistence66、Application31，共101项/0失败；owned 964985b2b0902d84，4613ms，日志 SHA-256 aaa51f38e5391699e5aff6012b70fbe6aba106978cc822d30b75a8cb7523a176。UI 的 segment-ui-red-03 先实际复现41项中的6个产品失败；后续 segment-region-editor-green-01 为61项/2失败，两个非法映射夹具错换 item 身份导致上游找不到动作，尚未到目标拒绝门。夹具改为保留真实 card/pending 的同一身份与正文，只删局部映射或为 whole 加 null；green-02 的 TS2571、green-03 的格式门、green-04 的20项测试类型/lint 问题均保留各自失败原件，不能称这些阶段已运行或通过测试。最终 segment-region-editor-green-05 实际 typecheck、lint 均0，四个既有/专属文件61项/0失败（编辑10、作者正文归属19、动作16、交付16）；owned 3aae55b93116f537，8709ms，日志 SHA-256 d5a9838aaf5f04dc520060d68d81527dcfede358e492ca2be1185ecb6b128daf。两次定向绿门各自源码前后稳定，零模型、零 native；不同阶段有明确修复，不能拼成从未改变过的统一冻结。

**独立 SRP 提交及验证边界。** 49d738b7f1677fcce9ee5b382837daf9d6a6033c 已通过普通 hooks 提交，parent 6f1ae228c8fc183ef895e9414e6225edcd1625a7，tree fca1fb8ff294dd13a70b75c7a8fea43e94bc8590，仅三路径的可选属性提取及直接测试消费迁移。其精确 checkout 仍为旧 v1、validate_artifact_shape/3，不含新的 contract-ref getter、item 映射或 edited_items；实际格式检查、零警告编译及全后端十套测试合计3585项/0失败（含 novel_test 与 novel_e2e 各1项），backend owned 500bda52a0a45e06，日志 SHA-256 4ec3f4db967ce75f5384db610a556508ed245a8d7c2b5b71b7c8c882201d6b7c；size/NEXT/design 门亦0。此前3583的摘要合计不一致，以原日志十套合计3585为准。提交前后工作区字节不变，index空，原48项WIP保留，无push。该结果只签纯提取树，不能代签仍未提交的完整 v2 协议全后端。

**原子组与退出边界。** 剩余 v2 输出供应、实际 Task 字段适用性、原始映射保留、接受前预检、pending再次修订、纯区间应用/事务复核以及 UI→Channel→AW 的 edited_items 必须构成一个可运行的协议组；不为拆提交保留平串兼容或重建映射。原WIP按正确2026-11-20补充scope的48项逐字剥离，独立代码/文档增量再构造精确树并完成真实门禁。本 checkpoint 尚不填入该树未知的全量结果；本次协议修复之后的新冻结六场 native、七对成本构造、F0/F1和原scope完整 task_done 出口尚未执行。旧 count/quality/role/G2/whole 原件不重签；R05继续 doing / NOT PASS，不推进 R06。

### 16.35 协议提交、原工作区收口与同源实测（2026-11-21，R05仍doing）

**已提交实现与用户授权变化。** v2来源区间、作者逐项编辑和事务采纳作为一个可运行协议组，普通hooks提交 `e076157bdb257917c59bbfa31b0c5635ceeabf80`（51文件）。其精确候选15门通过，后端3646/0、前端554/0、验证器260/0；此前失败与修正阶段仍留在 `source-interval-feature-01…04`。随后作者明确授权“仓库里面的内容都可以提交”，原48项从保护中的未提交增量转为可审提交范围；原补充scope只保留历史身份，不再要求它们留作WIP。

原48项全部经过存在性、职责和内容审核。整体候选17门通过（后端3648/0、前端570/0、验证器260/0、原生辅助111/0），两处README仅修表格结构。Rust偏好文件复核发现JSON数组可穿过带默认值的类型读取，后续按对象键更新会有panic/锁中毒风险；独立反例先真实失败，再在原读取owner拒绝非对象根，完整23项Rust测试及格式检查通过，不增加文件格式兼容层。最终按职责正常提交：`5bb1afb5`创作契约（6文件）、`d553f448`上下文窗口设置及偏好边界（20文件）、`0808cf73`原生验收/进程归属（11文件）、`18932283`设计索引与历史审计（11文件）。每组独立候选检查与普通hooks均通过，无push；本段记录之前已实际确认工作区和index为空。B85的实机发布/profile验收仍未签收。

**实际整树冻结。** `full-static-07`在HEAD `18932283d5dc47e81d972328d8a96f14228ace2d`完成21项扫描、零跳过：20项原始退出0，gitleaks原始退出1的8条已登记处置为7条false_positive和1条accepted_risk，blocking=0，不能写成21项原始全绿。独立owner `25a54a6b3679fce9`完整结束，前后2673项Git可见源码一致且clean。冻结文件 `artifacts/slice-verify/b87-r05-reception-20261120/final-source-freeze-01/source.json` SHA-256 `b9ac3fc09964cac07bab1d71a37805324d6b0d93f66b2cbab935eb6a6b44bc82`，源码指纹 `1a5d7e2eba04adefa8b6087c61d78be55ccbf229a2e5cc7ca37c6ac46b960c3c`。该冻结是下表实际执行身份，不代表后续修复仍属于同一source。

**六个新批次的真实分层。** 六份预登记只变id和独立证据目录，作者原文、种子、模型/runtime与一次发送/零人工重试预算不变；每批实际前后源码均与上述冻结一致。共六次作者发送、22次实际Provider调用，包含受控协议纠正，不隐藏失败调用。

| 批次 | 实际调用 | 原native/binding终态 | 独立观察 |
|---|---:|---|---|
| count-08 | 1 | 0 / 0 | 真实统计2/1/1、无正文读取、无候选；回复额外带6244字这一第四数量，违反“只三个数量”，完整语义不签PASS。6244来自真实audit，并非幻觉。 |
| quality-08 | 3 | 0 / 0 | 目录→完整378字符正文→分析，实际正文仅进入第三消费请求一次；无候选/本轮采纳，九表内容不变，两个已有记忆的引用次数各+1有读取账对应。任务语义通过但保留文学解释与推断边界。 |
| role-05 | 4 | 0 / 0 | 材料与候选25/25；准确定位老沈，仅提出群像视角→主角，其他角色与正文不变。作者说明“主角字段由顾青占用”暗示不成立的排他约束，不能因候选正确而签整体说明PASS。 |
| g2-03 | 5 | 0 / 0 | 两页拼成真实7000字符，6个连续源块明确映射为单段候选，现契约可应用但未执行采纳；选集恰覆盖全文，不能据此声称验证非空未选区保留。模型将部分计划/摘要预览说成完整设计无额外信息，完整语义NOT_PASS。 |
| whole-03 | 5 | 1 / 1 | 两页完整且唯一供给、whole范围/候选/used refs成立，首次Writer被拒与第二次接受均保留。原检查失败于作者说明可见性；旧badge AX形状误计正文，且真实截图末尾“文。”被裁切，两项缺口分列，不能只修前者便签可见PASS。计划/摘要预览的过度断言另列语义问题。 |
| style-04 | 4 | 1 / 缺有效binding | 读取风格规则和目录后，实际PWF在Writer前返回 `{:pending_artifact_invalid, :incomplete_scope}`；作者“把这一章改写”未被现少数整章词识别。末端driver的reply_not_delivered只是后果；无summary，不补造成功文件。 |

独立审核证据位于同一reception下的 `count-08-independent-review-01`（review SHA `788dc3e0a985b4491caec67db35f2a99edb61d5b11590f063f52eb6121b0175b`）、`quality-08-independent-review-01`（`915897bac6b9c8a8410ac5a4239ac1902ddd7023ab1121767a1f60fba5923353`）、`role-05-root-review-01`（`5271f57dc387fff6937347b4e90483f7f3ff4def6e02312305c7972321c205c4`）、`g2-03-independent-review-01`（`e648ad8a34aa0f7a4b0c793d501e40d631d6b7fc288ac166727ac4c6a43a1466`）、`whole-03-independent-review-01`（`851e479e73d71b1a20f012f6494da206cf33207cdf38aeb50f118487f65ae6ef`）、`whole-03-reply-delivery-review-01`（`e27a8487bc7e960a64a433be9b3e2280e6994e2440ff7d43c33e836ff4fa751f`）及 `style-04-independent-review-01`（`bb61d1518822868c5a50ca1de8144b3e2a8a6df8a179da2c1491f62bdd828d34`）。各报告分列原请求/模型字节、规范记录、真实界面、数据变化与未签范围；不以重新解释覆盖旧批终态。

**补充编辑观察的实际失败。** `segment-editor-native-layout-01`复用真实PWF、MemoryLog和恢复入口，以一次显式确定性回调生成4个长items；不运行真实模型，不手造卡片/动作，也不签AgentRunServer生命周期。原生窗口确实恢复候选，但observer期待“修改后保存正文”，实际出现“编辑修订稿后保存”，在首次打开前失败；owned `b835c12cab11c33d`退出1，host真实143，原生cleanup remaining=[]，source前后相同。因失败记录存在，协调器未签原件终封/布局通过，原日志和失败截图保留。继续审查发现现qualityRevisionArtifactRole把card.revision_of中的chapter ref当成待处理原稿artifact，导致“原稿仍保持独立待处理”的错误提示；这与observer选择器错误是两个责任，不能为迁就脚本倒改产品。

**后续边界。** 当前先修正实际授权、作者动作语义、可访问会话区域及对应外部消费者，再做新源码冻结与有限验证。所有新实体/API/载体必须先查现owner，先落责任设计及独立反例；原批次不重放、不重签，不循环模型直到绿。cost-final-03仍未消费，F0/F1及原scope完整task_done尚未闭合；R05继续doing / NOT PASS，不推进R06。

### 16.36 原生反例后的职责修复设计（2026-11-21，实施前）

本节以§16.35的原件为反例，规范分别落在VS-00M §6.2、UI41 §4.2/§5、UI42 §4.4及UI46 §9.8，不另建设计真源。目标是明确章级改写可执行、动作说明符合实际来源、作者能完整看到回复及编辑内容；范围、原文和未采纳边界继续保持。

**原话授权与机械复核。** ChapterRevisionScope现475行同时承载作者语言解析和基线/观察绑定，前者因表达与否定关系变化，后者因scope/hash/真实来源契约变化。全仓查重未找到等价原话owner；AuthoringSemantics/AuthoringTaskPolicy是模型规则与结构不变量，AuthorActionAdmission/Input接收结构化动作，ChapterDisplay只提供展示章号/匹配，均不能冒充原话授权。新增纯ChapterRevisionAuthorInput完整迁移现自然语言职责，统一authorize/1，并用同次当前chapter facts复核显式修改宾语；原Scope只保机械职责，旧语言API迁完即删。不得改500行关注门或既有baseline，也不压行、复制regex或增加数据库/模型selector。引用、否定、条件、局部限定、参考章与目标章不同、错误同作品目标、无唯一先行词均列负例；style-04原作者全文须经真实PWF进入Writer才算该接线修复。

**原话状态的审查补记。** 独立静态审查发现，若把被否定/条件/引用拒绝的直接对象编码成“没有对象”，间接阅读先行词与显式段号会把拒绝恢复成可执行目标；仅检查规范章号还会把未支持的标题或指代当作无对象，再借旧整章词面放行。须让范围、章身份与实际操作数共同消费明确的判定状态，禁止 unknown/rejected 回落为 none 或局部默认。否定第一段后只改第二段等未消歧组合也不得由全原话首次段号命中选回被否定对象；可保守拒绝，不能猜。合法“不要整章重写，只改第一段”“只调整分段排版、不要改字句”及正向引号字面替换仍须保持其真实窄授权。条件未决从 incomplete_scope/局部降级改为 author_scope_not_authorized 是前向错误契约修正，原真实两页G2与既有正向局部链必须同批回归；不按失败句子追加授权口令或未知对象别名。

**来源语义与作者动作。** 保留现qualityRevisionArtifactRole这一分类owner、现三种来源载体与原稿/修订稿两角色；chapter:来源与已有payload.revision_target_status=ACCEPTED明确不具备“原稿仍独立待处理”语义，使用现正文候选动作。显式已采纳状态或任一绑定到当前artifact的chapter来源先排除，不能由旧trigger/findings回落重新赋予质量角色；冲突信息不猜优先级。无关card不参与当前artifact判断。pending候选再次修订即使保留章scope，仍可因真实artifact来源保持修订稿身份；不以scope有无、as_前缀或新状态/枚举代替事实。生产链已核：PWF、TraceWriter、ArtifactAssembler均生成当前结果来源，合法再次修订不会继承祖先chapter trace混入当前card。追加三来源、已采纳artifact、冲突/回落及pending同章scope正例；只改现分类和直接测试，不为observer选择器倒改文案。

**会话可访问区域与原生可见性。** 现chatArea具有真实overflow-y:auto，却未在AX中给出独立区域。复用该容器添加名为“会话消息”的region，文案归原WORKBENCH copy；不加包装、state、live/log或验收属性。已核原型ZOwOi的主对话布局与PZAVY/AH4WW/ksNvT入口，本次不更改像素布局，也不把这些入口原型说成多项编辑已验收。外部reader在现owner集中识别同一WebArea中的唯一命名真实祖先region，几何仍由原clippedViewport负责，与窗口/外层滚动区域求交；缺失、错祖先、重名歧义或无效frame不得按整个窗口签可见。新WebKit AX映射须以真实运行观察确认，不预签平台形状。徽标按当前独立AX文本与消息结构定位，不保留已退役的目标title分支，不因正文恰有“生成草稿”等字词而吞正文。G2普通回复完成与B29/历史整理的现可见性消费者随同一结构迁移，顶栏idle必须属于同一工作区；非会话面板仍用其真实裁切祖先。原native失败、原AX与历史JSON均不改写。

**采证动作的现役消费者补记。** 来源分类纠正后，R05 whole/style 的实际章候选提供普通正文保存动作；原R05 reader、captureR05Candidates及G2可选渲染宽限不能继续硬编码质量修订标签。复用现外部actionLabelsFor(prose_fragment).accept，不另建文案表；现capturePendingItemViews经查仅一个生产调用者、两个直属测试，给现options新增必传buttonLabel并同批迁移，缺值沿现label_missing拒绝，不留旧默认。真正的pending质量动作仍归原drivePending/labelsFor，不将两种来源混为可接受标签并集。扩大直接消费者验证还暴露B29现测试wire夹具沿旧application_base/scope标题，须按现Projection实际字节更新夹具，canonical原文及历史原件不变；不得放宽完整请求绑定reader或把这四个既有夹具失败冒归AX修复。

**实施与退出。** 先分别落反例并观察实际失败，再落最小实现、独立审阅和必要定向验证；验证后的代码按上述责任分组正常commit，不push。不从失败例反推缩小判据，不将未跑的native、长编辑布局、成本或F0/F1记为通过。修复改变source后重新冻结并预登记有限新执行；旧whole/style/layout终态保持失败。count数量约束、role排他暗示、G2/whole预览过度断言继续作为模型语义缺口单列，不能用机械门全绿代替任务完成。R05继续doing / NOT PASS。

### 16.37 已提交修复与补充验证进展（2026-11-21，R05仍doing）

**本节性质与身份。** 这是§16.36两组已实现修复的事实检查点，不是R05签收。以下原件均位于 `artifacts/slice-verify/b87-r05-reception-20261120/`（下称REC）。两组均正常提交，未使用 `--no-verify`，均未push；提交期lefthook未找到配置，门禁依据为各自精确候选的实际执行记录。提交证明记录源字节未变、真实index为空。原48项已按§16.35授权收口，不再记为本次保护中的未提交增量。章授权C方案仍处于06候选审查，尚未应用；本节不为其填入实现、测试或style-04修复通过结论。

**已提交的两个职责组。**

| 提交与精确树 | 实际改动 | 精确候选实际门禁 |
|---|---|---|
| `77e9dfd16f9cd4b348ed40a3a69d651e2896120b`；4文件；tree `90bbaf4ccb3f40849819e1f6d64e23d9428ada84` | 复用qualityRevisionArtifactRole，按真实chapter来源或ACCEPTED状态排除“原稿仍独立待处理”的错误角色；真正pending候选再次修订保留原稿/修订稿身份。UI42/UI46与独立来源反例同步，不引入状态、别名或兼容分类。 | 8项实际执行、退出均0：规模、前端格式/类型/lint/全测、NEXT、design trace、diff。前端58文件581项通过；root/candidate源、index、精确树4项guard均真。直属来源反例先24项中10失败，再24/0；原红保留。 |
| `c2e88035c147bf2e7b49694efe0a3c47f8fd5211`；17文件；tree `64c66c338a9a67718cdd9172a83b4b55d310b62e` | 现chatArea增加“会话消息”可访问region，复用现文案owner；外部reader统一使用同一WebArea中的唯一真实祖先region并保留几何裁切。R05/G2/B29/历史整理的现消费者迁到真实徽标、当前正文动作及实际请求标题，不吞正文同名词、不接受旧标签并集。 | 12项实际执行、退出均0：上述门加验证器、原生契约、driver语法及frontend_audit。前端58文件583项、验证器2文件260项、原生契约287项全部通过；4项guard均真。该audit实际仍为26 PASS、0 FAIL、2 WARN，见下段，不写成严格打包已通过。 |

两组候选分别绑定各自精确树，模型调用与native批次启动均为0。会话区域组中途的 `segment-reply-region-green-01` 仍是实际失败（前端21/0、Node206项中5失败）；后续修正及最终候选结果不覆盖该原件。

**最初audit告警与随后严格打包分开记录。** 会话区域候选的frontend_audit因缺少 `resources/sidecar.tar.gz` 未完成Tauri build；工具按开发模式返回0并留下2条WARN。之后在同一已提交精确候选checkout实际执行 `bash scripts/build_sidecar.sh`，再执行 `pnpm --dir frontend exec tauri build --ci`，不是复用缺失资源的旧结果。`reply-region-package-02/result.json` 与其owned原件记录退出0、候选源不变且树等于已提交树；owner `d392cde4d1741cbd` 实际48852ms、child0、tree_finalized、无timeout、scope_removed。新sidecar为11842868字节，SHA-256 `9946c7354652a1d0fe8963a8738b91d73bea0912003730718d01acf65f455dd4`；实际产出macOS `.app` 与aarch64 `.dmg`。该构建使用ad-hoc签名，日志仍有缺少凭据而跳过公证的警告；这不是公证发布、安装后完整生命周期或B85跨平台验收。旧audit的26/0/2保持原样。

**layout-02的真实失败不改签。** `segment-editor-native-layout-02` 已实际识别“会话消息”region，打开正确编辑入口并把列表滚至第四项；一次launch、一次open、零cancel、一次逻辑编辑。它随后在 `layout_unsubmitted_edit` 等待完整未保存值时超时，owner `1d594341923b2820` child1、33197ms；host真实143，native cleanup remaining=[]。原cmd+end已被投递，但当时poll只验证全文不变，不能证明caret到末尾；第四项末锚AX frame仍在textarea视口外，名为body-end的截图也只显示开头。带LF的Unicode投递返回成功，但实际首项只增加了前置LF，13字marker未出现。没有DOM事件轨迹足以独定产品或平台根因。取消、重开恢复及最终未采纳检查均未触达；原coordinator failed、未完成终封及81份原件保留。

**layout-03是新身份上的有限补充验证。** 新attempt绑定 `reply-region-layout-freeze-02/source.json`：HEAD `c2e88035c147bf2e7b49694efe0a3c47f8fd5211`、源码指纹 `23cd9be5e1de735888e28b73c943951df5112af1be1c10e6c70334fb912fde99`、2673项，显式包含VS-00M与B87两项doc WIP；不是full-static或最终任务冻结。驱动只修正证据条件：实际末锚叶滚入textarea/window交集；未保存编辑固定为Return后核对原文+LF，再投递无控制字符marker并核对完整独立预期，不用全文未变替代caret/可见性，也无重试或fallback。

实际job `wc_job_poOeJiPEoVRV9RRy` 的owner `6a8d8e390c302dcf` 为89536ms、child0、tree_finalized、无timeout、scope_removed；host真实143、ready与cleanup确认、raw终封及closed checks通过。独审逐项核得：

- 三次恢复/关闭后的AX均对应同一真实命名region及真实消息锚点；1次launch、2次open、2次cancel、1次逻辑未保存编辑，10个驱动步骤各完成一次。
- 四项原文各1272字符；Return后首项精确1273字符，完整marker后精确1286字符，其余三项逐字不变；重新打开后四项逐字恢复。第四项末锚frame `[578,726,226,19]` 确实位于textarea `[563,608,602,181]` 与window交集内。
- pending候选、实际interaction/TurnResult及正文/设计等Canon内容保持；无author_action、无采纳receipt。works的行hash因既有最近打开时间变化，不能写成整个数据库逐字不变。原料来自一次明示确定性回调，实际逻辑Provider调用1、native tool调用1，HTTP=false、真实模型调用0；不是无Provider记录。
- before/after与freeze02的源、HEAD、WIP一致，80份封存raw的字节/hash对应；旧layout-02的81份原件亦未改。后续授权改动不倒灌为此次采集漂移。

ROOT逐图确认第四项末锚、首项完整未提交marker、取消/保存footer可见且不遮挡，重开恢复及最终关闭/待采纳1可见；该视觉结论明确归属于ROOT。独立审阅为 `SUPPORTED_WITHIN_SUPPLEMENTAL_LAYOUT_SCOPE`，21项检查成立。原coordinator仍保持 `captured_review_pending`，不回写原人工状态；新独审只支持长列表、textarea末尾、footer与取消恢复这一有限场景，不证明全回复可见、raw HTML/badge全部边界、真实模型语义或R05/F0/F1。

**六场景语义账与未完成事项。** §16.35六个真实批次仍是原冻结上的6次作者发送、`1+3+4+5+5+4=22`次实际Provider调用，包含有界纠错而无人工重试；本节的提交、package和layout补充没有重跑或重签它们。count-08的第四数量、role-05的排他暗示、G2/whole的计划/摘要预览越界仍未通过完整语义；quality-08仅在既有独审限定内成立。whole-03仍保留原native/binding失败和真实裁切事实；style-04仍是Writer前incomplete_scope、无有效binding，不能因原生reader修好便签章授权通过。章授权C/06的最终提案、实际源码、独立红绿和真实PWF/Writer验证均为待补项，本节不预填任何结果。

`cost-final-03`仍未消费，F0/F1及原scope完整task_done未闭合；R05继续doing / NOT PASS，R06仍只是后续入口。现补充freeze02不能替代修复完成后的全工作区静态冻结；后续须按已登记职责和有限预算继续，不以本次工程门或有限布局通过代替模型语义签收。

**本检查点主要原件索引。** 下列路径相对REC；六场景独审路径及完整SHA沿§16.35，不另签结果。

| 原件 | SHA-256 |
|---|---|
| `revision-source-role-commit-01/commit-result.json` | `b8038effab8f8c760fe56e4375b3af0447b6aa9ed177cf0194c10cf6c465b5b5` |
| `commit-preview/revision-source-role-01/gate-01/result.json` | `99fcee965cd8ab43fcf2a4f35d486c740f13aa14fa89278c7d09e7bdeb9fd0ad` |
| `reply-region-commit-01/commit-result.json` | `2ad632af8acf50c1cdfa958f83080066ead6add620251037e8cb937901efdd61` |
| `commit-preview/reply-visible-region-01/gate-01/result.json` | `8a0c1881daaee25af8494808fef66f3540e42e573115d023cc7b306a2d997dca` |
| `reply-region-package-02/result.json` | `48b77ddb0a12a787b26003ed96a0ff47ea6af89c8669bb5fa7ad9fb6c149cae6` |
| `segment-reply-region-package-02/result.json` | `bf3947ce305d02e41ba56f1186c55936fbbb59aef4da342372c0ca5a04b7c18d` |
| `segment-editor-native-layout-02/coordination/result.json` | `0eb908d16754691422c182d5b0b9a76cc9cc12bce690a7372db5bf8203067ec0` |
| `segment-editor-native-layout-02-independent-review-01/review.json` | `33e0c93161d9c5113e1b9d479e0f09e4adaeeacda83de64f6b54d34e82d9f810` |
| `reply-region-layout-freeze-02/source.json` | `c89a11216f211c784da4fd8c3a4b34798f36b2bf626d25c914c76de7b5780bc9` |
| `segment-editor-native-layout-03/coordination/result.json` | `34d3071feb7d9d91d5a4157375bbb05a3f9c34258a031b661d3d428018655329` |
| `segment-editor-native-layout-03-independent-review-01/review.json` | `444c700d3bdda3047ecfbb17e487d49c62db746bedfa827449482887df0b91c4` |

### 16.38 章原话授权实现提交与精确候选验证（2026-11-21，R05仍doing）

**已提交范围与身份。** §16.36的章授权C组已正常提交 `f282bb4f586ca6033a57105a3e45dd5342f120f3`，父提交为 `c2e88035c147bf2e7b49694efe0a3c47f8fd5211`，10文件、精确树 `79fd306459dcb9497df0055474aebdfc09d4ecc9`。实现、四个既有测试owner、SliceVerify注释及VS-00M/应用索引一起入组；B87本检查点未混入该候选。提交证明记录源字节不变、真实index为空、仅B87仍为WIP，未push。实际提交日志提示缺少lefthook配置，故只记正常commit，不称hooks已通过，也不以该提示代替下面16项真实门禁。

**单一职责与原话边界。** 新纯owner `ChapterRevisionAuthorInput` 统一承载原话判定：范围、章身份、显式段号、精确替换源及读取后发现目标等公开投影消费同一判定入口；原 `ChapterRevisionScope` 保留当前章事实、版本、hash、真实观察与scope的机械复核，旧语言入口迁完退役。PWF仍传递作者原文，不以模型dialogue_goal重写或扩大范围。实际请求测试使用style-04与whole-03的原作者全文，并让模型goal故意宣称整章改写；Writer收到的作者文本逐字等于输入，追加明确局部限制后仍为target_segments。

章目标必须与当前真实标题/章号对应：参考章不冒充修改对象，同作品错章、未知对象、否定、未决条件、引文与多目标关系不得通过indirect定位恢复授权。完整引号替换源中的标点、段号、替换动词仍作为字面数据；段号缺省与0/无效/越界区分，重复或跨片段字面不得假归唯一片段。真实G2两页、whole及format_only的既有请求与采纳边界随全套回归保留；没有新增模型路由、关键词黑名单或第二份作者文本。

**独审与规模收口。** 独立审查曾证实两处状态缺口：匿名章绑定把局部kind丢为裸implicit后升级whole；阅读前缀豁免把本应unbound的尾部降为absent。两项原草稿结论保留，终稿分别保留 `{:implicit, kind}` 及独立的whole-signal拒绝。字面定位仍从offset+1查重叠重复；共享single_operand只剔除nil，不去重原操作数，unsafe及多操作数仍拒绝；ordinal/literal均成功后才允许唯一非空目标结果，错误原样短路。终稿经真实格式为497行，SHA-256 `d44f268cd09dbee75d973658a0988ccf87e4b99d99bc03ce61a8a3af993f7595`，规模门实际通过，未修改门槛或baseline。独审是执行前有限静态结论，以下真实运行另记，不倒写旧review。

**实际红绿顺序。** 以下目录均相对 `artifacts/slice-verify/b87-r05-reception-20261120/`（REC）；三次源前后均稳定，owned全部tree_finalized、无timeout、scope_removed，0真实模型、0native批次。

| 原件阶段 | 实际结果 | owned终态 |
|---|---|---|
| `segment-author-input-red-01` | 49 tests / 10 failures，退出2 | `0f9b35a8e85d6652`，3175ms |
| `segment-author-input-red-02` | 50 tests / 11 failures，退出2 | `16c61b615c2bff39`，3093ms |
| `segment-author-input-green-01` | 50 tests / 0 failures，退出0 | `749e983c73ce6d37`，3928ms |

两次红原件不覆盖、不合并成一次失败；失败数不等于独立产品缺陷数。最终green是在新实现上实际运行，不能反过来把先前静态审核写成实测通过。

**精确候选16门。** `commit-preview/chapter-author-input-01` 的2674个Git blob及Git文件mode与独立树绑定；16项全部实际执行、退出0：后端格式、严格Credo、规模、后端全量、前后端schema drift、前端格式/类型/lint/全量、验证器、I1/I2/I3、NEXT、design trace、fresh desktop package与diff。root源、候选源、真实index、候选树4项guard均真；模型调用和native批次启动均为0。

| 实际检查 | 精确结果 |
|---|---|
| 后端全量 | 10个应用合计3658 tests / 0 failures；owned `b14c67ba7a96d69b`，118329ms |
| 前端全量 | 58文件，583 tests / 0 failures |
| Slice verifier | 2文件，260 tests / 0 failures |
| I1 | 4 cases，4 pass，0 fail / indeterminate / error |
| I2 | 3 cases、3 pairs、3 disjoint，0 violations、0 case_failures |
| I3 | Layer-B决定层3 cases、3 pass，0 fail / indeterminate / error；Layer-A参考层仍为0 pass、3 fail，不能写成I3所有层全绿 |

**严格打包及其限制。** 同一精确候选实际先运行 `bash scripts/build_sidecar.sh`，再运行 `pnpm --dir frontend exec tauri build --ci`；owner `ad3ca4e2ccec9d98` 实际67259ms、child0、tree_finalized、无timeout、scope_removed。日志确认生成macOS `.app` 和aarch64 `.dmg`。新sidecar为11849570字节，SHA-256 `786216a6256d765fcfed7c5b60a697ad3763dc78d816e6fc79d298725b61f9d4`；随后按产品内容、类型与Git执行位一致复用到ROOT的ignored资源，未宣称两边全部物理权限相同。签名为ad-hoc，仍因缺少凭据而跳过公证；本项不是公证发布、安装后完整原生生命周期或B85跨平台验收，也不改写§16.37最初frontend_audit的告警。

**未签范围。** 真实style-04原批次仍保留Writer前incomplete_scope、缺有效binding和原失败终态。使用同一作者全文的确定性PWF→Writer测试通过，证明此次接线与范围判断，不等于旧原生批次被修成成功或新实模语义已验。§16.35的六场景22次Provider调用及其count、role、G2/whole语义缺口不变；layout-03仍只具有已封的有限补充意义。cost-final-03未消费，最终工作区静态冻结、F0/F1和原scope task_done均未因此闭合。R05继续doing / NOT PASS，不进入R06。

**本组原件索引。** 路径相对REC。

| 原件 | SHA-256 |
|---|---|
| `author-input-commit-01/commit-01/result.json` | `89c399102c192189100dee1daa74f42d7011a60f54e8af0d7ae0a25e54eb21b6` |
| `commit-preview/chapter-author-input-01/manifest.json` | `73cac50f52ae65b4f4fa60e3325b35a07a750f3e5557d1fbd135008d7b5141ec` |
| `commit-preview/chapter-author-input-01/gate-01/result.json` | `494bbdf135ef391953f0964653daed12e68bcee7893004413044fd00c6104e39` |
| `segment-author-input-red-01/result.json` | `3722da6df4d5f0f768d882da625a312341ffaeb01e886358711192e7641902f0` |
| `segment-author-input-red-02/result.json` | `43237c9cf1ee06d7c459c8d6230edf17078628b3d1711b4d1acd6d02acc06dcc` |
| `segment-author-input-green-01/result.json` | `9f726d1e4844788d61a4929c50d0a6c5c73ce66d102223663662153901713a29` |
| `segment-author-input-mechanical-final-delta-review-01/review.json` | `97c779768639098911bb43f836dd29b3f3e297525c9162da545f1b2186b25236` |
| `style-chapter-author-input-proposal-07-independent-review-01/review.json` | `f73275c0cdfc3c3a7487140bb6d523d3632d058152d580eabb17c2a2804aa698` |

### 16.39 全量静态复核、请求成本与 R05 应用签收（2026-11-21）

**08失败与精确处置。** `full-static-08` 真实执行21个扫描入口，20项原始退出0、gitleaks原始退出1，入口零跳过；8项finding为6 false_positive、1 accepted_risk、1 pending，blocking=1，整体退出1。唯一pending是 `scripts/native_b29_evidence.test.mjs` 故意把换行改为空格的原文回放负例；原07在428行，前置region fixture增加两行后在430行。ROOT与独审核对从旧HEAD18932283到当前的55行test invocation逐字相同；正常提交 `f88921bf142bc1bb770f7b6a18986de71fd08e55` 只迁移已有ledger记录的精确fingerprint，未改其他处置、baseline、scanner或测试，未push。08的failed及原件保留，不倒签。

**09与实际冻结。** `full-static-09` 在HEAD `f88921bf142bc1bb770f7b6a18986de71fd08e55` 实际通过：21入口、20 raw0＋gitleaks raw1、入口skipped=0；8项为6 critical/2 medium、7 false_positive/1 accepted_risk、blocking=0，new=null、touched=0。owner `0a2916c89a61eb95` 实际45867ms、child0、tree_finalized、无timeout、scope_removed，源/HEAD/WIP前后相同且index空。`final-source-freeze-02` 记录2674项clean，指纹 `46b372b047eecc109a89f94f0da361428295f2b6fd95d5355bfe2b27292458c4`；source.json SHA `a10523f1caba60909f31130c7aabd13e609366b7d809d394feed5cd4e3433f05`。09的frontend_audit虽为27 PASS/0 WARN/0 FAIL，内部仍明示quick跳过Tauri build；严格打包另据§16.38，不把入口零跳过扩大为全部子检查无跳过。

**成本执行闭合。** `artifacts/slice-verify/b87-r05-20261118/cost-final-03`（下称COST）沿同一recipe/driver运行两臂；after绑定上述freeze02，before保留原冻结与编译证明。after新鲜build owner `434191afe49a375e` 实际12585ms、child0。实际14次构造全部完成、16个固定transport响应、0真实模型、0捕获重放，保留2357条runtime loading记录；各次执行源身份保持。首次外层phase2派发预检错把build result SHA关联为preparation SHA，在phase2子进程启动前失败，未消费构造，也不计为构造重试；更正后真实执行另有原件，旧预检记录保留。phase3 owner `5fb00d72856c1627` 退出0，源身份恒定。

**7对有效，但没有整体成本下降证据。** 原analyzer记7 paired、0 unpaired；两臂每对conservation=true、unclassified=0。以下只计原请求的stable JSON bytes，未归一化正文、工具字段或历史字节。

| Pair | Before | After | 增加字节 | 增幅 |
|---|---:|---:|---:|---:|
| count-initial | 40819 | 46605 | 5786 | 14.17% |
| quality-initial | 40892 | 46677 | 5785 | 14.15% |
| role-initial | 40744 | 46528 | 5784 | 14.20% |
| g2-initial | 40869 | 46655 | 5786 | 14.16% |
| whole-initial | 40896 | 46682 | 5786 | 14.15% |
| style-initial | 40997 | 46782 | 5785 | 14.11% |
| whole-writer | 65931 | 67974 | 2043 | 3.10% |

六个initial共同增量为tools+4567、system+649、application_base+359、Scope+166至168、envelope+43字节。Writer为system+649、tools+332、application_base+359、Scope−37、history+10、application_other+679、envelope+51；writer_input_bytes从63904到65896。其scope_contains_author_bytes由true变false，局部作者重复移除与Scope净减少可以确认，但完整JSON仍增加2043字节；不能把局部去重写成整体成本收益。history的reason→author_reasoning键变化10字节属于真实历史输入，必须保留，不可归一化移除。

**计量与独审边界。** Writer对是固定Judgment直接execute到Writer、无前置探索，不能代签原生多页探索后整条请求的材料唯一性。raw_http_bytes为空，未测Provider Token、延迟、缓存收益或模型/文学质量；固定响应只闭合真实生产请求构造，不等于before实模对照。B独审 `REC/cost-final-03-independent-review-01/review.json`（SHA `d01182b0f2bb54a39db26cccc8193a24067feb116fe7c28d42ef89919af1db55`）仅签配对、来源与构造证据；pair status=pass不签收益、模型语义或R05。

**当前应用签收（2026-11-21）。** 按 §16.1 的原应用目标，结合 §16.35 六类场景的材料事实、`semantic-supply-causal-review-01` 的因果复核，以及本次受影响消费者的真实补证，R05 应用范围 PASS。可信统计直接供应、角色/正文/计划/文风详情可发现和续读、真实观察进入后续请求、专业完整基线、used refs、版本与 accepted/tentative 边界均已在各自消费者核账。旧六场景的 22 次 Provider 调用与各 FAIL/partial 保持；不把“本次应用签收”写成这些原批次全部通过，也不重跑六场直到模型回答全对。

**章修订根因与退役。** `636d526d7bd98e0a75e3eae81ceef79b8bc48856` 以一个可运行的 20 文件协议组贯通 Judgment → Scope → PendingArtifactWorkflow → Writer，并删除 497 行 `ChapterRevisionAuthorInput`。不再由中文解析器第二次解释作者意图；现 Judgment 合同的 `modification_scope` 直接消费 `AuthoringTask.modification_scopes/0` 唯一枚举，应用只核结构、真实已读片段、目标作品/版本/hash 与采纳权限。局部范围须来自同次真实 chapter_read 观察；整章/格式范围不借局部 ID 扩权。复用现 DTO、Scope、schema 与接收 owner，没有新表、模块、工具、关键词路由或兼容分支。结构合法不等于理解正确，更不授予正式写入权限。

**当前真实首消费者。** freeze03 绑定上述 clean HEAD、2673 项实际源条目；`style-05` 沿原 style-04 作者全文、seed/runtime 与 1 批/1 次作者发送/0 人工重试/900 秒预算执行。实际 5 次 Splash 调用为 3 Judgment＋2 Writer；模型原始参数明确 `whole_chapter`，与该作者整章修订要求相符。两次真实 Writer 都收到当前 revision 2 的完整已采纳正文一次，以及真实 archive_read 取得的完整 CONFIRMED 风格规则，最终 used_refs 绑定该章、风格与目录观察。第一次 Writer 的作者说明被现门拒绝后发生一次既有有界纠错，不能记成零纠错。最终候选为 whole_chapter/TENTATIVE/replace_scope；9 张 Canon 表签名及章正文/设计签名前后相同，mutation/采纳回执为 0。记忆引用计数和 5 条引用审计有真实更新，不宣称数据库完全零写。

真实原生 owner `d48a98243b75ce81` 用时 159322ms，执行/child/binding 均 0，summary 6/6；Provider 的 356 字回复与事件、持久消息、AX 逐字一致。驱动把原屏外回复滚到真实“会话消息”region 后，完整首尾与“为什么”可见；822 字候选的开头、结尾及三个保存/不保存入口真实可见。whole/style 共用 reader 的当前缺口因此闭合；whole-03 旧裁切图、style-04 的 incomplete_scope 与 layout-03 有限结论不改签。本次 Judgment 只实读目录和风格，没有实读章正文；完整章基线由现章修订链供应 Writer，不能把这条链表述为 Judgment 已阅读全文。

**工程与发布产物。** 最终实现完整 `mix check` 为 3654 项/0 失败，strict Credo、format、xref、架构、I1/I2/I3、N-NARR/I-CACHE 通过；I3 决定性 Layer B 3/3，参考 Layer A 0/3 照记。前端 583 项/0 失败，typecheck/lint/audit/design trace 通过。全量静扫 21 入口、0 跳过、blocking=0；20 项 raw0、gitleaks raw1，8 项现处置为 7 false_positive＋1 accepted_risk，未改豁免。新鲜 sidecar、macOS app/DMG 构建通过，包内 sidecar 与当前 release 字节相同、旧 AuthorInput BEAM 不存在；Apple 公证未执行，原生验证使用 dev-profile app 与当前测试后端，不冒称 release runtime 已验。正常分阶段 commit/push 已至 636d526d；Git 输出“未找到 lefthook 配置”，不冒称 hooks 已通过。提交包装器曾因已删除路径从默认清单消失而退出非零，实际 Git commit 成功；全部在场源字节一致的复核与原 failure 均保留，未重做提交或改写历史。

**最终请求构造成本。** 新 `artifacts/slice-verify/b87-r05-20261118/cost-final-04` 两臂均按同一新 driver/recipe 重新构造，14 次 capture、16 个固定响应、0 实模、0 replay；7 paired/0 unpaired，分类守恒且 unclassified=0。before 是 192a335f 所在的原 2646 项冻结快照，包含当时 WIP；after 是 clean 636d526d，不能将 before 简写为 clean HEAD。

| Pair | 原 R04 before | 当前 after | 对 R04 | 对旧 f889 after |
|---|---:|---:|---:|---:|
| count-initial | 40819 | 43847 | +3028 | −2758 |
| quality-initial | 40892 | 43919 | +3027 | −2758 |
| role-initial | 40744 | 43770 | +3026 | −2758 |
| g2-initial | 40869 | 43897 | +3028 | −2758 |
| whole-initial | 40896 | 43924 | +3028 | −2758 |
| style-initial | 40997 | 44024 | +3027 | −2758 |
| whole-writer | 65931 | 66924 | +993 | −1050 |

以上均为 stable JSON bytes。七项相对 R04 仍增加；新范围合同净 +547 bytes 与工具说明六份共同规则 −2214 bytes 均实际计入，Writer history 原 251→当前 298 bytes 也保留。固定直接 execute 的 Writer 对不能代签多页探索，未测 raw HTTP、真实 A/B Token/缓存/延迟/文学收益；本批未增设总字节下降门槛。源级共同说明已从多份字段描述回归现唯一 owner，但跨角色 system 继承及重复注入的根因明确归既有 R17，未用文本去重、过滤或扩大 R05 处理该生命周期。

**原 scope 工程出口与最终身份。** F0 实际完整 `task_done` 使用原 `e065723f-8abe-400b-a769-3b3917ef616f` scope 和 style-05 执行绑定，owner `a7e66cc1405173e3`、47621ms、退出 0；manifest 为 `artifacts/slice-verify/task-completion-20261121T085836Z-46840/manifest.json`，SHA `4e3ffb697a99d0af61e3cda93370c44a8af7493de51842953814fe7844c52f7b`，status=completed。checks/native 源身份一致；相对 freeze03 只多原 scope 保留的一项已缺失旧测试路径，2673 项实际源字节相同，不能写两种 fingerprint 相同。task_done 只签工程执行身份；R05 应用判据由上文独立签收，未代签全部 baseline WIP、全仓债务或其它任务。

本次文档提交后，F1 以相同原 scope 执行一次确定性 `b87r05-f1-final-01` full-read 原生回归（0 实模）及完整 task_done；实际终态查 `artifacts/slice-verify/b87-r05-20261118/native-runs/f1-final-01-result.json`、`artifacts/slice-verify/b87-r05-20261118/native-bindings/f1-final-01-binding.json` 与 REC `segment-r05-f1-task-done-01/result.json`。此段登记最终提交身份的出口，不预填尚未运行的结果；F1 未实过不得启动下一批。

**后继责任与交接。** count-08 多报真实字数、role-05 排他暗示、G2/whole 在正确 partial/omissions 与可续读详情已供应后的越界判断，保留原件并归 R08；专业产物与文学质量由 R18/R19 承接。style-05 仍有面向作者说明中出现 whole_chapter、seq 与内部校验叙述的观察，原字节保留，交既有 R06/R08 输出职责，不增加专用 prompt 或词面过滤。R09 完整目录同源、R17 共同规则/角色生命周期及 R19 最终 A/B 按原依赖推进。B87 共 R00–R19 二十批，下一独立执行入口为 R06；按共享 README 开新上下文重新审查其输入/作者输出/展示、mission 消费者及真实 C9，不由 R05 局部消费者代签。B85 暂停、其它候选/阻塞及 B87/Issue #4 整体未完成状态保持。

**原件索引。** 除COST外，下列路径相对 `artifacts/slice-verify/b87-r05-reception-20261120/`（REC）；原known草案及全部原件不覆盖。

| 原件 | SHA-256 |
|---|---|
| REC `full-static-08/result.json` | `ab973ffc73f4ba5318430216e62f40818c9476ec547de7054d9bc674d161b764` |
| REC `full-static-08-semgrep-430-independent-review-01/review.json` | `af11e14d55b0035faa7ad6444893a429e76b73cb15d07e0af994daf47830c30f` |
| REC `full-static-09/result.json` | `d334cecc1288452dba022a6d9851e6a07c5235b54965b21c0d86c2cf5ee8604e` |
| REC `final-source-freeze-02/freeze.json` | `51143fea872670bfe910937c9590cdf5368d72e6135b8c0c9f6d515017a7ead5` |
| COST `execution-summary.json` | `5b29e6d7d7dfcf5c43a3b299541323f8b362808f1789c6a7812a5a73efc2ab91` |
| COST `analysis-check-01/result.json` | `1ecaf1d9ead710f1f76943027e3d87095a677600ff47ea6ec3bc19b5b0e3083b` |
| COST `analysis/request-cost-pairs.json` | `dbef8dee7438db45af531aba164ff0a25f7723e1ec49d815fc25d9c020c8739a` |
| REC `cost-final03-launch-preflight-disposition-01.json` | `c0a8541b9c711809f6402f9ba652d54a10f6d55855ffefa1b3569ed4406e09cd` |
| REC `final-source-freeze-03/freeze.json` | `161329ae0397afbfb0804e7360c414d5d36a35004ab41bb29f9af752efe9ba61` |
| REC `style-05-material-independent-review-01/review.json` | `82a306b092d90202e1908050061e84666f78d5da24a7d23543e1ad011a4963c6` |
| REC `style-05-native-independent-review-01/review.json` | `de64526dd8956c65b7ce656a222918b491f04f903f0203b1345697deb1fc0799` |
| REC `native/style-05/summary.json` | `2028f1d4d862c39e5bb0d83653325f52b04aa3c486448fc1cb77360db3a8dfec` |
| REC `cost-final-04-independent-review-01/review.json` | `cbf7cc59d406f1925ccb78bbe4dd9a53e8c85f20195cb8649e094c433d666e4f` |
| cost-final-04 `analysis/request-cost-pairs.json` | `b20ccf8c061580b28c16a10b31908205a2161ea01215ab14ae7ce0c4603f9911` |

## 17. R06 开始范围与实施裁决（2026-11-21）

**状态：blocked，DoD 未通过；工程与实模结论见 §17.4–17.5。** 本批仍负责作者可见内部身份泄漏、原文字节及其真实输入/接收/发布链；未闭合作者出口与正式 live 缺证保留在 R06。R07–R19 不计入本批完成；受阻后仅按已核实依赖调度独立后继，根协调者承担原 scope 的阶段门禁与提交。

### 17.1 开始身份与原始反例

- 分支 `develop/dialogue-based-novel-workbench`；HEAD/远端均为 `627c32012121b3270205c96ceed4c1ddd67f0037`，工作树 clean。R05 F1 原生与 task_done 原件已核终态后才开始本批。
- 实施前实际 `task_done --begin`：`artifacts/slice-verify/b87-r06-20261121/scope.json`，scope_id `e8df46ab-a05a-46bf-b8f9-ab89858e8763`，SHA-256 `c9600b28c2dacb5ff90846bcb06fa88ed3b5f6c9b70d947d77516af6879ec58d`。后文 R6 指该父目录。
- 原始编译 `mix compile --warnings-as-errors` 退出 0；R6 `baseline-compile-01`，owner `ef104e59a1f2a60c`，源前后不变，0 模型/0 原生。仅为开始基线，不是实现验收。
- 原 C9 `b82-g2-observed-target-04` 的第 4 次请求/响应和 final AX 同源：`pcall_mwby2v5n_12/prun_mwby2v5n_13`、`call_a126291721a64393b875577c` 的 reason 原文 492 UTF-8 字节，SHA `1620a8bd0fa80d6e390b92a5e636d93714314f66edfd02eed1c2e1ef1cebeb49`。实际含短 `chapter:22660419`、`draft:57dceaf4…:2` 与内部动作称谓，不仅是完整 UUID。原 reading_not_complete 与泄漏两项失败各自保留。
- 原 role-03 完整“必须读取该 ref…”是在 explore 请求详情，下一调用才依据真实详情执行。它证明技术化指代，不能截断成“未读已证实”的历史事实；后者保留为独立负例。
- 已撤销的 `Text.new`/TurnResult 末端替换方案不恢复。R05 已交付的唯一判断/计划正文、explore 无作者正文、Writer rationale/used_refs 门复用，不重复造门。

### 17.2 七问与存在性审计

| 问题 | 本批裁决 |
|---|---|
| Contract | VS-00M §5–6、VS-00E §16、I1/N-NARR；先修订旧使命双通道/失败仍成功及 B24 混合文本投影冲突，再实施。 |
| Invariant | 真实 ref 仍唯一寻址；自然摘要不夹操作身份；接受后的作者原字段逐字节绑定 Provider；坏使命不得落库或发作者事件；有限纠错保留原 call_id/响应；作者版不覆盖。 |
| Boundary | 只修改现使命服务/值对象/两个 flow、探索和档案目录投影、其现测试替身及既有 native 证据 owner；无数据库 schema、权限/采纳或跨角色 system 重构。 |
| Consumer | Judgment/计划内探索；ProseDraftingWithQuality 与 PlotOutlineWithContext 的使命持久化及 mission_derived；真实工作台、档案使命与同轮历史恢复。 |
| Proof | 源头结构化、同名唯一 ref/跨作品/分页负例；唯一作者通道、闭合 schema、原输出绑定、首尾空白、两次失败/纠错、两 flow 的事件与持久化；真实页面/有限 Splash 独立核账。 |
| Acceptance Driver | 复用 native_b71_batch、tauri_slice_verify、NativeScenarioHarness/InputBoundary、现 live/call/mission/canon evidence。WR01/WR02 当前未准入 AX，须在同一 owner 迁移现使命场景，不能借 b71-authoring-planning 或 R05 名称代签。 |
| Exploration | 本批修现读取投影与使命设计态消费者，不新造作品要素；既有 chapter_read/archive_read 可见性和同作品/版本/覆盖约束必须保持。 |

| 需求/对象 | 现存 owner 与实际消费者 | 决策及退役 |
|---|---|---|
| 使命正文选择/接收 | ChapterMissionService；上述两 flow | refactor-and-retire：仅 author_reasoning，移除 content fallback、trim 改写及同名 envelope 宽收。 |
| schema/来源/纠错 | JudgmentToolContract、AgentNarrativeSource、NativeToolExchange | reuse：在原接收点组合现接口，最多两次；不新建工具、循环或 schema 副本。 |
| 使命值与存储 | ChapterMission、ChapterMissionRepo、PlanningMissionRepo；简报/trace/档案 | refactor：原字段判空与保字节分离；无新表/列/状态，领域仍只依赖 foundation。 |
| 章节和目录双面身份 | ChapterListBudget、ExplorationService、WorkArchiveService、RequestIR.Observation | refactor-and-retire：结构条目进入已有 facts，既有 ref/coverage/续页仍有效，移除文本索引与 JSON footer 的第二职责。 |
| 作者叙述与展示 | AuthorVisible.Text、AgentNarrativeSource、现事件/TurnResult/ViewModel；Execution.with_content_visibility 已由判断/计划服务消费 | reuse：接收后透传，不造展示清洗器；使命服务同样显式收紧为 developer，覆盖合法调用方原 author 可见设置，阻止未接受 content.body 经 SSE 提前发布；保留 event_sink 与完整 Provider 原件，不改通用流式/UI。普通语言语义不由词表冒签。 |
| 原生使命/Canon 证据 | authoring_chapter_mission_evidence、authoring_canon_evidence、authoring_live_evidence | refactor：实际绑定原字段/事件/暂定设计态；使命请求和 Writer 请求的现 Scope.work_id、mode、真实章目标与冻结对象一致，不仅比较最终快照。同一 accepted-call 的唯一 passed validation 必须早于 Writer；现 `missionWriterMaterial` 窄导出供独立反例核对。规划只允许被证明的 planning_mission 变化，其他 works 字段仍保护；不新增目标字段或解析器。 |
| 合法 Markdown 叙述的原生展示映射 | authoring_r05_evidence 已有 replyExpectedUnits/replyActualUnits/replyUnitMatches；authoring_revision_evidence 已有 eventTypesAfter/frame reader | reuse：同 owner 窄导出 `renderedNarrativeNodes`，由 `sourceMissionNarrativeContext` 组合现事件读取提供同 run 已发布原叙述，首消费者为同一 driver/verifier。完整覆盖当前过程组，使命目标连续、完整且位置唯一；原始字节仍由 missionSourceChecks 绑定。退役旧逐行使命匹配，不新建 Markdown/wire parser，不清洗作者内容或放宽遗漏/额外段落。 |
| 原响应与指定 Canonical 调用的验收复用 | authoring_call_evidence 已私有实现来源分类、compareCall/compareAssistant/compareSuccessBody；使命证据另有重复响应解析 | refactor-and-retire：在同一 owner 导出窄纯入口 `providerResponseForCanonicalCall(record, message, blockIndex)`，使命原字段验证为首消费者；组合现原生 ID/参数/来源比对并退役重复解析，不增 wire parser、运行状态或持久事实。索引越界、多调用、来源不符均拒绝；fixture/SSE 明示来源边界保持。 |
| 两使命原生拒收→纠错测试刺激 | 现 test/support SliceVerify；既有质量纠错 env 只服务 Writer，author-behavior corpus 只服务判断表达，无使命纠错入口 | truly-new：只在现测试 owner 增 `SLICE_VERIFY_MISSION_CORRECTION=reject_then_valid`，首消费者为现 WR01/WR02 确定性 native。从同工具 failed validation 识别第二次，不新计数/循环；脚本显式设置、批次退出清理，默认合法，生产代码与 Splash 不消费；不增 always_invalid 模式，封顶失败由现注入测试覆盖。 |
| WR01/WR02 统一验收入口 | quality_accept 当前 tauri 路由直达旧外部 UI 驱动，YAML entrypoint 仅元数据；native_b71_batch 已是原生运行 owner | refactor-and-retire：quality_accept 按现 capture owner 的场景登记 mode=mission 委派同一 native_b71_batch；保留作用域/预算/tag 与真实退出；透传现 `TAURI_NATIVE_ARTIFACT_TAG` 给唯一 batch 标签校验，未指定时沿自动标签，首消费者是执行前须冻结 summary 路径的 task_done 绑定。不执行任意 YAML 命令、不复制场景名单或新建环境接口。使命分支显式绑定本次 provider/dir，seed/子预算与登记矛盾时在启动前拒绝，不能靠外部运行包装器清空环境掩盖入口偏差。两 WR 旧 external-ui/native-tauri-verifier dispatch 及查明仅其消费的实现/弱验收退役，共享 helper 和其它场景保留，不新增 runner。 |
| 规划使命写入的作品版本与空容器见证 | 现 works.revision、works.planning_direction；PlanningMissionRepo.write_mission → Work.changeset 乐观锁；authoring_canon_evidence 的 workFact/parseWorkFacts/sourceDesignAccounted | refactor：在现 work 设计态见证显式保留真实 `revision` 与 `planning_direction_is_null`，不增产品字段。首消费者仍是 compareSourceDesignSnapshots：仅目标作品合法 model/TENTATIVE 使命转换允许 revision 恰好 +1，nil 方向可随该使命进入 map；使命未变、非目标和作者版保持时版本及容器态均不变。保护 hash 仅对 work 的该 JSON 列剥离使命后的非使命内容核算空容器，所有其他键（含 null 值）、已知/未知作品列继续保护；章投影不变。原 rows/canon 全行 hash 保持，缺失新见证不补默认值、不倒签旧快照。 |
| 两类使命在真实 AgentRun 中的接收后效果测试 | 两个现 flow test 的四个 R06 用例；TestAgenticLoopFixtures、TestAgentEventRelay、TestAgentRunCleanup | truly-new（仅测试）：全库无同责 AgentRunMissionFlowTest；现使命服务测试是协议层，brief 测试是纯 builder，不能承接运行集成职责。新 `agent_run_mission_flow_test.exs` 接收原四例，直接复用真实 run_spec/start_bounded、订阅及归属清理；原正文计划/规划上下文、输入和后续决策等纯 fixture 移到既有 TestAgenticLoopFixtures；原 mailbox 收集函数按真实投递职责移到既有 TestAgentEventRelay，事件查找断言归既有 TestAssertions，原私有重复定义退役。真实启动留测试本体或原测试内唯一 helper，不混入 fixture/cleanup，不新造启动包装器。首消费者即拒收后纠正/两次耗尽的两种 flow；原输入、断言、5 秒上限和清理错误传播保持，不新增运行框架。 |
| 章节候选的完整条目预算 | ChapterListBudget、ExplorationService.chapter_index_material | refactor-and-retire：在现章条目投影 owner 承接构造及完整 JSON 材料预算选择，服务继续持有查询、coverage/omissions/outcome、活动与真实来源。首消费者为现错误/歧义章检索；原首章/最近章/点名章策略保持。 |
| 档案章节/角色目录的纯材料投影 | WorkArchiveService.directory_page/directory_material；已查 ChapterListBudget、CharacterProfile、ChapterDisplay 及全库目录投影 | truly-new：现章预算只管章，角色主档案只管修订资格，均不能承接两 facet 的档案材料；全库无 WorkArchiveDirectory/ExplorationDirectory/DirectoryMaterial 等价 owner。新纯 WorkArchiveDirectory 仅移动现分页与 summary/facts 预算，现角色和章节读取为两个首消费者，原私有实现退役；持久读取、offset/coverage/version/ref 权限仍留 WorkArchiveService，预算及超长首条错误不变，不建通用框架。 |
| 章目录歧义与预算的真实读口测试 | exploration_service_test、现 b30_exploration_seq_test | reuse：四个现 DB/RequestIR 集成用例迁入已有 chapter_read 当前序号/同源引用测试 owner；原数据、查询、断言和预算负例保持，不降为纯 helper 测试，不新建测试模块。 |
| 测试 Provider 的同 call 拒收事实查询 | NovelTest.TestProviderPrompt.current_operation_messages；SliceVerify 现使命纠错选择 | refactor-and-retire：在现请求事实 owner 增窄 failed_tool_call_in_current_operation?/2，保持工具名→call_id→failed 的同 operation 因果，退役 SliceVerify 内重复查询；非 IR/另一工具/另一 call/上一 operation 的失败不触发。使命环境开关、marker、默认响应及两次上限不变，不新增解析器或生产 prompt。 |
| 作者叙述原文字节与 Provider 来源的测试断言 | test_helper.exs 中现 NovelApplication.TestAssertions；judgment_protocol_test | reuse：窄 assert_bound_narrative 从测试原始字节、实际 ProviderOutput 身份及显式工具字段构造独立完整期望，保留 source/narrative hash、零起点完整 byte_range、完整 map 相等及 AgentNarrativeSource.verify。判断/提问/纠错的真实协议入口、刺激与次数留原测试；旧重复断言退役，不从被测 source 反推期望、不新增 runner。 |
| 双正文冲突恢复的作者受众契约 | 现 JudgmentToolContract、AuthoringSemantics.author_narrative_rules；JudgmentProtocol、AgenticPlanDraftPlanner、ChapterMissionService 的同名错误分支 | candidate-only（尚未实施）：在现响应契约 owner 增窄 `author_narrative_content_conflict_guidance/0`，复用已有受众规则与唯一正文要求；三个现消费者只在该错误分支使用，退役只清空 content 的独立反馈。恢复要求模型重新形成完整作者说明，不从上一响应挑选、拼接或改写原文；保留原工具结构、任务、目标、来源、范围及有界纠错。首消费者就是本次 C9 原 call 的失败恢复，计划/使命为同责既有消费者；无新模块、字段、词表、分类器或 system 生命周期改造。WR02 首次合法单通道输出的真实泄漏已经推翻该方案足以收束本批的假设，暂停实施；不把局部恢复改善冒签为本批修复。 |
| 新生产实体 | 仅上表 WorkArchiveDirectory 纯实现模块；新领域实体为 none | F0 后按职责审查修订最初的模块 none：仅承接已有两个消费者的纯计算；继续拒绝新增 DTO、表列、工具、产品 API、事件、配置、规则库、语义审查器或平行验收 runner。 |

### 17.3 文件边界、先验负例与受控实模

可触及现 `chapter_mission_service.ex`、`chapter_mission.ex`、两个对应 flow、`exploration_service.ex`、`chapter_list_budget.ex`、`work_archive_service.ex` 及其直接测试/既有 Stub/SliceVerify/helper，并按上表已审职责触及 WorkArchiveDirectory、使命 flow 测试与现 TestProviderPrompt/TestAssertions；现 `seed_judgment_explore_chapter_full_read.exs` 只迁观察断言到结构事实，原 seed 数据与作者全文保持，实际预注册绑定更新后 hash；Common 作者可见/来源合同测试和既有 native/live/mission/canon 证据脚本及场景登记仅按实际消费者需要迁移；现 quality_accept 与 frontend/slice-verify 两 WR 旧入口按上表同批收口，不修改 frontend/src 产品 UI。设计与状态回填沿现 VS-00E/VS-00M、B24 指向、本总文档/NEXT；现 WR01/WR02 任务卡仅更新现役 Acceptance Driver 指向并保留历史交付记录，不建平行任务说明。模型预算、生产 Provider、历史 scope、旧失败原件、真实作者数据库和 R17 system 责任禁止借机改动。

先补独立预期，再运行有归属的红/绿验证：两种使命同合同；坏正文/额外字段/原来源不符不得换字段接受；合法空白/Unicode 保真；两次失败零坏使命事件和持久化，诚实降级仍可产生合法后续候选；已有作者使命 0 推导且不覆盖。探索检查同名/同序不取首项、跨作品拒绝、目录不等于详情、partial/stale 不授完整基线、分页同 ref/覆盖与实际预算。精确“该 ref”旧 explore 反例和作者技术讨论分别覆盖，不新设词面规则；一般语境结论由当前真实输出和来源独立审读。

预注册目标集固定为 **3 个 Splash 批次**：原 C9 作者全文/原 full-read seed、WR01 原正文使命请求/seed、WR02 原规划使命请求/同 seed。每批 1 次作者发送、0 人工重试、900 秒场景上限；使命内部仍受现 NativeToolExchange 两次上限约束。沿既有 `b87-r03-splash-product-maintenance-budget` runtime recipe，不改 Provider 服务配置。确切 preregistration/seed/hash/运行归属须在执行前由现唯一捕获 owner 封存；未触发使命即缺证，不刷绿或冒签。确定性真实 Tauri 经 quality_accept 另覆盖坏使命→纠错/最终发布及恢复。三批 Splash 均经现正式 native_b71_batch 留证；现全局 accept_verdict 对真实 Provider 仍按其 B42 边界返回缺模型行为层，本批不改该门、不把局部原生结果签成全局 quality PASS。固定响应证明机制，Splash 证明实际行为，两者不互代。

全部适用共同工程门禁与原 scope task_done 完成后才签收；按用户授权将已验证的可 review 实现分组正常 commit/push。不得把先提交等同本批 PASS。R08 一般意图/材料后行为、R17 system 责任和 R18/R19 文学/全局 A/B 仍留各自批次。

实施期原生反例保留：`wr02-planning-mission-before-outline-tauri-native-b87r06-wr02-det-02` 在 `3115c4cb` 上完成 57 张页面捕获，13/14 检查通过，仅 `mission_design_only` 失败，整体仍为 FAIL。原始 SQL 与前后整行 hash 对账证明 works 仅改变 planning_direction、revision（1→2）和 updated_at；现使命仓储的合法乐观锁写入与 nil→仅使命 map 被旧保护投影误判。上表裁决先于修正；仅修改现 Canon 证据 owner 及其测试，不取消产品锁、不豁免列、不改原 summary，不因此扩展 R06 目标或 Splash 三批预算。

F0 完整工程门禁 `R6/task-done-f0-01` 在 `1b5885fd` 上失败，原 scope 与原生身份成立；完整扫描 21 项中 19 项命令通过，module-size 发现本批 7 处增长/新观察，另两条测试 Semgrep 发现待独立处置。原扫描 30 文件已整体封存至该目录的 `static-scan/`，不覆盖失败。按 §3.2 的职责数而非机械行数整理本批新增职责；新增测试及既有 fixture 迁移以上表先验审计为准，所有原负例继续由原入口或明确新测试消费者覆盖。此整理不接管 B78 存量大模块治理、不扩 R07/R17 功能，实际代码/测试/文档全部稳定后重新执行适用门禁和原生绑定。

### 17.4 首轮三场受控实模与双正文错误恢复

职责整理在 `dd8cd1b39519bbd7938dc0e9855cc82c2eefca8b` 冻结，源码 fingerprint `89d7c3768c8f617d2333a3a505439f47a1deb530df832cb95bfe3f6acefa453f`；四个可 review 分组 `dc63e965`、`0735fa29`、`904e44c4`、`dd8cd1b3` 已正常提交并逐组推送。`backend-full-03` 3683 tests/0 failures；`f0-refactor-node-01` 31 文件 822/822；规模与格式门通过，未提高 baseline/新增豁免。`release-sidecar-build-04` 先重建生产 sidecar 再打包，`release-package-identity-02` 对账包内 1762 个真实 BEAM 与本次 release 一致；只证明构建/包身份，不代签 release 运行。最终源上的 WR01/WR02 `det-04` 分别正式 7/7、原生 14/14，独立原件核账成立；恢复计数及 Why 的状态文案差异按现 R07 状态/Replay 边界保留，不能宣称所有页面字段等价恢复。

`task-done-f0-02` 使用原 scope 和本次 WR01 原生 binding 完成完整工程门禁，manifest 为 `artifacts/slice-verify/task-completion-20261121T141721Z-77269/manifest.json`；21 个扫描命令中 20 个退出 0，gitleaks 保留历史发现，最终 9 项发现为 8 false_positive + 1 accepted_risk、0 blocking。实际扫描 30 文件及 hash 已封存 `R6/task-done-f0-02/static-scan-results/`，另 `static-scan/` 仅为处置配置快照；旧 F0 失败原件保持。工程绑定明确不代签本批 DoD。

同一 source-freeze-05 上原登记三场已各执行一次，作者输入、seed、runtime 和预算未改，无人工重发，均保留实际退出与原件：

| 原件 | 实际结果与当前证明限度 |
|---|---|
| `R6/native/c9-live-01` | 自动 author_visible PASS，实际人工 R06 审读 FAIL：作者叙述包含 `chapter_read`、`revise_adopted_content`、`target_segments`。同时已独立证成正确同名第 2 章、7000 字符两页完整材料进入真实 Judgment/Writer、593 字符同章待采纳候选、0 采纳及原正文 hash 不变。自动 PASS 原件不改签，不能代替作者受众性质。 |
| `R6/native/wr01-live-01` | 正式 exit 1；预登记 360000ms 回合等待在第二轮质量评估运行时超时，无 summary/成功 binding，失败截图也未形成，仅保留 AX/文本。使命实际触发并接受，273 UTF-8 字节原叙述经同源持久化/作者事件进入两次 Writer 当前 execution_brief；终局、Why、重开恢复及完整场景仍缺证。使命局部成立不覆盖正式失败，也不据此扩修 R18 专业质量循环。 |
| `R6/native/wr02-live-01` | driver 0 / runner 1，13/14；自动唯一失败 `mission_design_only`：既有后台章摘要修复引起派生维护，ledger_entries 从 2 增到 5，新增三条被系统自动接受，原两条及其他受保护创作表不变，不能签整个窗口 Canon 不变。使命自身同源/持久化/实际 Writer/恢复和候选待采纳均已独立核账；另人工审出首次直接接受的判断正文泄漏 `plot_outline`，属于独立 R06 失败。保留全部原 verdict，不删除账本保护，也不把后台派生写入指控为本轮大纲越权采纳。 |

C9 的完整失败链为第 4 条实际响应 `pcall_mwqhwm7t_8h/prun_mwqhwm7t_8i` → canonical sequence 12/13 的原调用/通过回执 → 作者事件 sequence 299 → 实际 turn_result/AX。作者原叙述 855 UTF-8 字节，SHA `d2eccefada80ecc90dc286e3003417ec7cd506b221e2960a0788b6c1c38ba4b2`，各层完全一致。作者没有请求技术讨论；这项技术化叙述属于 R06 原范围，不转交 R08。

源头审查确认：首次请求的现 system 和字段描述已经声明作者受众；第 3 次响应的 content 是较自然的创作说明，author_reasoning 却承载内部执行论证。双正文错误回执仅给通用组合/清空 content 指令，第 4 次修复了渠道冲突却保留内部论证。§17.2 四文件错误恢复方案仅形成先验候选，尚未实施。随后 WR02 的第 3 条实际响应 `pcall_mwqi8shw_s/prun_mwqi8shw_t` 在首次合法单正文组合直接接受，仍把 `plot_outline` 写入作者说明；canonical sequence 10/11 → 作者事件 sequence 29 → 实际 wire/AX/初次及恢复截图完全同源。原叙述 1231 UTF-8 字节，SHA `86f1d78e6791ae2f3e63f19785bcba2d78e43b82e898a70e463e2c4d69e966d5`。这个真实反例已推翻窄恢复方案足以闭合本批的假设，暂停实施并重新审查实际请求、受众及既有责任边界。不得以新增词表/改名/改通道/重复提示或确定性门通过冒充自然叙述机制保证；也不得为消红改写原件或接管 R07/R17 已规划职责。

原登记三场实模预算已执行完，R06 尚未 PASS；当前受阻原因、恢复条件和独立后继调度见 §17.5。工程通过与使命局部成功均不覆盖上述失败/缺证。

### 17.5 原始范围复核、因果边界与受阻后调度

**原始目标。** 20 批首版 `0391725caa53e9a3ad12688195cd4110c828020a` 的 R06 已要求普通 summary/narrative 使用作者名称、真实页面零技术标识泄漏；同版 VS-00M 也要求工具作者叙述不夹内部身份。因此，本次普通创作说明里的内部 operation/参数标识仍是 R06 具体未闭合结果。原目标并未要求本批证明所有自然语言受众品质或文学判断普遍正确；真实失败须逐项定位，不能把任意模型独立判断错误直接推定为应用缺陷。

**实际请求与源头。** C9 第 3/4 条及 WR02 第 3 条实际请求使用同一 system，214 行、23931 UTF-8 字节、SHA `5128b2eb15a2380bfd8bc4899e05eee19dc0f758970dbce2181b049227d07eec`。现 `AuthoringSemantics.author_narrative_rules/0` 的作者受众规则和唯一 `author_reasoning` 字段说明均真实到达模型；没有发现合同要求把内部操作名写给作者。WR02 `plot_outline` 来自真实能力目录和 Scope，预算事实来自最新 Scope；“下一轮放开读取”没有实际权限事实或对应请求原句。接收、事件和页面保持原字节，未证实展示层将自然说明改坏。C9 的窄纠错反馈确有职责缺口，但 WR02 首次合法单正文反例不经过该分支，故 §17.2 候选保持暂停；改字段名、换通道或追加术语词表均未获得足以闭合本次结果的因果证据。现役 `Planner.narrate_tool_result` 是工具后的叙述消费者，不能消除已发布判断；全部迁移 native content 又涉及既定唯一正文合同，均未直接实施。

| 已观察问题 | 当前真实归属与后续边界 |
|---|---|
| C9/WR02 作者说明包含内部操作标识 | R06 保留 FAIL/未闭合。结构来源成立与作者受众合格分开记录；后批不得替签。恢复需先形成可解释反例的源头责任设计，审查同责现消费者与既定输出合同，再实施和前向补证。 |
| 探索不可用后的旧指令仍要求直接 reply/澄清，但真实 Scope 与当前规则仍允许必要 execute | 现 `JudgmentProtocol.ir_base_text(:judgment)` 同时消费当前任务规则与 `judgment_output_text/0` 的冲突段；R07 原卡已明确审查并退役此旧指令。两次实模最终都 execute，尚不能认定这条冲突就是叙述泄漏的充分原因。 |
| Why 的处理中、初次/恢复进度不一致 | 归 R07 已计划的真实执行状态及 Replay 对账；先沿既有生产者和展示枚举核因果，不新增状态真源。 |
| WR01 在第二轮质量评估中超过本场 360 秒等待 | R06 原正式 FAIL、终局/恢复缺证保留；使命本身的原文、持久化与两次 Writer 消费已证成。质量评估/续行链与耗时观察归 R18 既定专业全链回归，不能借本次扩大质量循环或运行预算。 |
| WR02 后台章摘要修复生成三条已接受派生账本 | 已追到 `prior_chapter_summaries_section → previous → run_chapter_summary_repair → run_ledger_maintenance_after_summary → LedgerRepository.upsert`。原两条账本、其他受保护创作表与本轮待采纳候选保持，未发现本轮大纲被越权采纳；整个窗口 Canon 不变仍不能签。R07 只核真实 effect/结果记录边界，后续目录含义归 R09；维护/自动采纳策略不借 R06 改造，原 `mission_design_only` 失败不豁免。 |
| system 共同规则与跨角色继承重复 | 仍归原 R17，按产生与继承机制收束；本批未新增字符串去重、过滤或模型语义裁判。 |

**R06 当前受阻及恢复条件。** 原登记三场已各消费一次，原失败与缺证尚未闭合，当前没有已证成能覆盖首次合法技术化叙述的最小源头修复。R06 因此为 blocked/NOT PASS；这不是 Splash 授权不足，也不宣称应用已满足完整作者出口目标。原模型/页面/Canon 证据只读保留；有实质修复、合同及当前消费者闭合后，再按原作者输入/seed/runtime 前向登记必要新证据窗口，回本节核账。既有三批不重跑进旧目录，不改 verdict 或验收分母。

**R07 独立前置核验与调度。** 原版和现版 R07 卡第 7 行均要求 R02/R06 的正确 ref 约束形成，并未要求 R06 所有作者叙述结果先 PASS。现 C9 第 1/2 条原响应以同一 `chapter:eab30fe7-c063-45fc-9446-93299a2641b2` 请求 offset 0/6000，第 3/4 条 Judgment 和第 5/6 条 Writer 请求具有同 ref、1–6000/6001–7000 覆盖及同正文 SHA `4d5b86962eed7e82f8c2e9d3cf5d280d2172941337bed3fefb1f3859c38a95f8`。当前 `exploration_service_test` 的跨作品、坏 ref、两页连贯及 `chapter_list_budget_test` 的同名同序不合并负例，结合 `backend-full-03` 和 `det-04` 执行身份，足以证明这一特定前置。它不等于 R06 整体通过。

按 `tasks/README.md` 的受阻后补位和本计划 §4 实际依赖裁决，NEXT 的下一独立入口切为 R07；使用全新审查上下文，只推进其原工具字段/引用/效果/校验回执/Replay 目标。R06 的技术化作者说明与正式 live 缺证仍由 R06 持有，不计入 R07 完成，不为调度改写任何批次 DoD。R07 的只读审查可准备，生产修改须在本阶段提交后封存自己的开始 scope。

**阶段文档的最终工程身份出口。** 本节与 NEXT 稳定后，沿原 R06 scope 运行一次确定性 WR01 `wr01-checkpoint-01`，再执行完整 `task-done-checkpoint-01`。实际结果分别查 `R6/native-runs/wr01-checkpoint-01/result.json`、同目录 `binding.json` 和 `R6/task-done-checkpoint-01/result.json` 及其日志指向的 task-completion manifest。这里登记证据出口，不预填终态；结果只签本阶段工程身份，不代签 R06。按已验证精确文件分组正常 commit/push，后续批次再从实际提交 HEAD 开始。

**该出口的实际失败与阶段提交边界。** `wr01-checkpoint-01` 在作者发送前因 `activation_unconfirmed` 退出 1，未形成 summary 或 binding；owner `b6f6d85af9ae9521` 已结束并清理，运行前后源码不变，日志 SHA `918700f34eccad60568655a883414bfcf4ac362a933a659fc1c40c3247ee3c0f`。原生输入原件显示 AX/输入权限有效、目标工作台已加载，激活前后前台均为 `com.apple.SecurityAgent`；现证据只证明系统安全代理占据前台，不能猜成某一种锁屏或认证弹窗。随后 `task-done-checkpoint-01` 实际退出 1：在缺少该 binding 的预检处失败，没有完成本次全量扫描；日志 SHA `9a2fc6b5bac562f58e479a47a51f9c3104ec0661fc81b5cfeb44d20ff2176380`。这是阶段文档身份补验的新增环境阻塞，不能借旧 F0 结果签当前文档全门禁。与已验证 `dd8cd1b3` 相比仍只有本总文档和 NEXT 变化；正常提交仅保存经独审与 NEXT/差异检查的真实状态和调度，不声明 R06 完成。原已通过代码/包/原生证据保持原身份；页面补验等待桌面恢复可交互，R07 仍须形成自己的 scope 和真实验证。

## 18. R07 独立实施、阶段验证与原生恢复（2026-11-21—22）

**阶段状态（截至 2026-11-22）：blocked，R07 NOT PASS；当前签收复核见 §22.10。** 当时实现与阶段推送已完成，真实页面及原 scope completion 未闭合，恢复入口见 §18.7。开工从已推送 clean `2ca4b7d71c5e8b5feac16478d01700b9f6d86779` 开始，分支不变；R06 的 blocked/失败责任见 §17.5。独立审查上下文仅接受本批卡与共享 README，自行核愿景、设计和真实消费者。原 scope 为 `artifacts/slice-verify/b87-r07-20261121/scope.json`，scope_id `fea89dc3-ca2b-4a6d-bcbb-02b2db4b5b2e`，SHA `f9e0db9d68f0ceb0aa069eba5571c8a0f216a5410dac6a995fe6569c237bf2e4`；实际 `scope-begin-01` 退出 0、源不变。下文 R7 指该父目录。§18.1–18.3 保留实施前裁决，实际执行与失败见 §18.4–18.7；阶段工程结果不代签批次。

### 18.1 七问

| 问题 | 裁决 |
|---|---|
| Contract | R07 原卡、VS-00M §6.1/§6.3/§12.1、VS-00L 原生交换/Observation、现 ToolOutputContract/RequestIR/GateOrder/Trace/Replay、AgentRunState 与 TurnResult 关联摘要分责。 |
| Invariant | 原参数合法接受或按原 call 拒收，不清洗成合法值；Provider 返回、schema 接受、授权、派发、候选、采纳分别记实；0 派发无执行声明；纠错不扩目标/作品/范围/权限/预算；原字节与身份保留。 |
| Boundary | 现 Common 纯合同/IR、Agent 原生交换/创作适配、Application 判断/候选/Trace/Replay/运行事实投影、现 Web/前端消费者及其测试/外部证据 owner。无 DB 新表/列或权限模式；R08 一般语义、R09 完整效果目录、R17 system 生命周期、R18 专业质量循环保持原归属。 |
| Consumer | Judgment 原响应→现接收/纠错；Real→Adapter→Assembler→候选/采纳；原 call 结果→三 wire；Gate/实际执行→持久 Trace/Replay→Why；同一 run 的 WS/HTTP→重开状态。 |
| Proof | 非法操作/字段/双正文/跨作品 refs 原样拒收且有界闭合；真实 chapter_ref 不丢；当时窗口快照与调用次数一致；无派发/失败派发/候选/采纳各有独立事实；恢复不造步数、不授 live 权限。 |
| Acceptance Driver | 沿现 quality_accept/native_b71_batch/tauri_slice_verify/authoring evidence，真实输入→纠错→候选→Why→明确采纳/恢复；先固定精确反例和窗口，当前 SecurityAgent 前台阻塞保留，不能用内部调用替代页面。 |
| Exploration | 不增作品实体/探索入口；observed_refs 由当前真实 Base/Observation 按操作派生，目标身份/目录不冒充材料信用；资格校验读取仍使用现合法 reader。 |

### 18.2 存在性审计与删旧

| 设计/对象 | 已查现 owner 与首消费者 | 裁决与退役 |
|---|---|---|
| 判断替代操作/目标字段 | JudgmentToolContract、JudgmentDecisionToolContract、AuthoringTaskPolicy 分组、原 Protocol 接收/纠错 | refactor-and-retire：当前 profile/Scope 真实集合校验；目标字段适用性由现动作合同供给。删除 alternative refs 过滤、重复工具名名单、失效字段/近似操作/预算收束旧口号及只护旧口号的镜像断言；无新 registry。 |
| 共用参数形状校验 | 全库 `rg --files` 与实现/依赖检索未发现 Common/Agent Schema owner 或 ExJsonSchema/JsonSchema；现 JTC.valid?/2 被 Judgment、ChapterMission、AgenticPlan 实际使用，Real 原始接收也需相同子集 | refactor-and-retire：把现有实现下沉到新路径 `NovelCommon.Contracts.ToolArgumentSchema`，全部消费者直接迁移，旧 API删除。只补现 Schema 已用 uniqueItems 与整数边界；反例覆盖原始接收。不建立第二校验器、不因模块行数拆包，不加通用框架或新依赖。 |
| 原候选 schema/属性/引用 | ToolOutputContract、CreativeItemAttributes、Real、CreativeToolAdapter、ArtifactAssembler、FactInventory、PlotOutlineChapterRef、现采纳事务 | reuse/refactor-and-retire：原 parameters 在重建前闭合，原 content 组合拒收，现 chapter_ref 完整贯通；引用校验进既有 validate_result callback。删除 Real 的 schema 复制、再编码/修 JSON/旧 list fallback、丢引用后重挂及空索引通过；不新建候选工具/DTO。 |
| 结果恢复快照 | RequestIR 现 typed blocks、Observation、AuthoringTranscript codec、NativeToolExchange、AuthoringSession；三 wire/当前 evidence reader | 两个 truly-new 字段位置 retryable/budget_after，exchange/exploration 仅视图窗口标签；上限/计数/探索 budget 复用现语义。缺当时记录不能由当前 Scope 替代，完整形状和每类来源见 VS-00M §6.3；无新 Response、表、事件或循环。 |
| 当前工具选择与 canonical 解码 | `RequestIR.Tools` README 已指定目录/当前选择唯一视图；全库只有 AuthoringTranscript 的键白名单、opaque payload 保护和消息/segment 解码，Checkpoint 已承担持久化事务 | refactor-and-retire：原 active_tools/tool_name 完整迁回现 Tools.select/name，保顺序/schema/未知名错误；唯一 decoder 整体迁到纯 `AuthoringTranscript.Codec`，Transcript 恢复编排与 Checkpoint/SessionHistory/Replay/CompactionSummary 直接消费。删旧实现/API，不建第二 parser，不把纯解码塞入存储 owner。 |
| 工具执行与采纳解释 | TraceWriter 的 TES/PWF/ProseRevision 四个真实调用点、ReplayService、TraceReplayService、现 StateTrace/receipt | refactor：全部生产者传实际 execution_counts；0 调用不标派发。使命/记忆窗口继续原职责，采纳解释按真实持久写入摘要和 receipt，不取任意首 ref；不新建状态或通用 outcome。 |
| 运行状态的纯共享投影 | 当前只有 WorkspaceChannel 私有 payload/activity 与 ProviderActivityService 删减摘要；已查 AgentRunState/View/serializer 无实现。Finalizer 只管 TurnResult 关联摘要，Presenter 只转作者文本，ProviderActivityProjector 只转 Provider 事件，History/Service 负责 I/O/生命周期 | truly-new 纯实现模块 `NovelApplication.AgentRunState`、`project/1`：仅按现 agent_run_state schema 投影已验证 live run/persisted record。WS/HTTP 是两个当前首消费者，旧私有重复派生退役；Channel 单独补实时事实，HTTP 不声明 runtime_live。无新领域实体、表、API、字段或运行状态；Finalizer/业务摘要职责不变。 |
| 工具状态展示 | 现 display_names SSOT、生成消费者、traceSummaryView/copy、实际 ToolResult 四态 | 在现 SSOT 增现枚举的 tool_status 显示分类，退役 ok/success 虚拟别名和 run_status 混用；未知表达未知。completed 使用生命周期文案，不发明 goal_outcome。 |
| 判断操作接收测试 | 现 judgment_protocol_test 兼含大量职责；TestAgenticLoopFixtures 已承接纯 AgentRun/Provider fixture；全库无 judgment_operation_contract_test | truly-new 测试模块只承接原能力 gap/目标字段协议用例并扩独立反例。原纯 input/response/call fixture 移入现 TestAgenticLoopFixtures，由原测试和新测试直接消费；原私有定义退役，真实 Execution/断言留各测试，不新建测试框架。 |
| 候选 raw 接收测试 | 现 creative_response_acceptance_test 管材料资格、real_test 管请求/模型协议；全库无 creative_raw_contract_test | truly-new 测试模块 `creative_provider/creative_raw_contract_test.exs`，直接穿原 native 接收/纠错及 Raw→Adapter/Assembler；其它 common/应用测试复用原 owner，不增 runner。 |
| 回执/投影/解码测试归属 | 现 AuthoringSessionProviderCallCountTest 专测真实次数；NovelTest.TestRequestIR 已有纯 IR 构造器；全库无结果 envelope 专属投影测试和 CodecTest | 复用前者承接两条 exchange 窗口/未知预算用例；七字段三 wire 完整矩阵及专用 helper 迁入新 ToolResultProjectionTest；原 JSON 往返、opaque/key/ref/损坏拒收组整组迁入新 AuthoringTranscriptCodecTest，材料/Scope 组装留原整合测试。每组只保一份，不删断言或改 expected，不新建 fixture 框架。 |

新增生产领域实体/工具/HTTP API/数据库 schema 为 none；新增生产实现位置为共享的纯运行投影、既有参数校验器的低层归位和唯一 canonical 解码叶；新增测试位置对应原始接收、工具结果投影与解码的实际责任。规模门禁发现的五处增长以完整职责归位解决，优先复用现 owner，不以按批次切文件、压行或提高 baseline 过关。上述归位在实施前经全库存在性和真实消费者审查；若发现其它必要新增对象，必须先在本节补审。

原始字段审计纠正：`skeleton_field/value` 属于既有 FactInventory 的 `work_skeleton_suggestion` 包装，不能以测试把它授予 `world_rule_seed`；新增 raw 正例已改为真实支持字段，并增加非法 carrier 反例。该事实修正不改变历史 red 原件或生产类型目录。

### 18.3 可 review 实施组与验证边界

1. **G1 判断操作合同**：原样拒绝非法 alternatives、能力/目标字段组合；描述和校验同源；统一两次判断窗口并移除按错误码的额外第三次；退役已冲突/无消费者操作文本。通用 schema 解释器只处理经实际漏收反例证明必需的现关键字，不新造完整引擎。
2. **G2 候选原参数与章引用**：闭合现 raw/root/item/companion/self_report，双正文整次拒收，原字节和已有字段保真；真实作品索引校验进入原交换，Raw→内部 item→候选→采纳均保同 ref。普通章不存在/跨作品不能转成新章；历史 B28 的个案根因与数据修复不由本组代签。
3. **G3 真实结果回执**：既有 block 保存实际纠错/消耗快照，三个 wire 共用七字段投影，checkpoint/恢复及全部现 evidence/cost reader 同批迁移；passed 不变成执行，局部观察不变成全文。缺证 null 明示，不用新系统词表修复 R06 作者说明。
4. **G4 真实状态与恢复**：四个 Trace 生产者、Replay 全部采纳判断、WS/HTTP 和前端状态视图完整迁移；真实 0 调用/失败调用、使命非采纳、真实采纳、晚到恢复/跨作品/控制权限分别验证。后台派生维护和质量循环保留原职责。

各组先写独立预期的真实接收/集成负例，冻结测试树后集中红测，再并行实现无冲突文件；最终统一相关回归、全量后端/前端/Node、I1/I2/I3/N-NARR/I-CACHE、三 wire/真实 SSE、静态扫描与构建身份。测试期望不取被测实现生成，fixtures 不伪造生产事实；退出码、失败原件与源身份逐次保留。

真实页面复用现 WR02 入口验证候选未采纳、Why 工具状态和重开进度，再沿现外部作者采纳动作验证真实 receipt；零派发与纠错终局须从真实 UI 可达的独立输入/测试 Provider 刺激证明。正式窗口执行前冻结源、输入/seed、目标、预算和独立目录；本节尚未登记或消费任何 R07 Splash 批次，不使用 R06 预算。当前桌面前台阻塞只影响原生验证，不影响已授权的设计、实现与无 UI 机制门禁；未补全强制页面与原 scope 工程出口时，R07 保持 NOT PASS。经验证的完整实现组按用户授权正常分组 commit/push，阶段提交不等于批次签收。

### 18.4 实施分组与第一阶段推送（2026-11-22）

§18.3 的 G1–G4 是职责与验收分工；实际 review/提交按依赖采用 D0 → G3 → G1 → G2 → G4。G2 同组迁移 TraceWriter 与四个真实调用点，G4 保留 Replay、运行状态及展示消费者，未调整批次目标或 DoD。

| 组 | 提交 | 文件数 | 内容 |
|---|---|---:|---|
| D0 | `e922ce06c3ef65facd66f94f8839e740fe4d78b4` | 2 | VS-00M 与本任务的实施前责任、存在性与边界裁决 |
| G3 | `ac837d2590b39934df674c1444e5bcc529a94352` | 54 | 七字段真实回执、唯一 Codec、三 wire 与所有当前 JS 消费者；对应精确扫描处置 |
| G1 | `d77da874122ad1aa496f8b8afa2cb0468595bfff` | 15 | 判断工具合同、共享参数校验、统一实际纠错窗口及原消费者 |
| G2 | `b9d16dc275cb6fbe9e9340f9374a04ce9c8d2bd3` | 26 | 原候选接收、章引用贯通、实际派发/Trace 与对应 fixtures |
| G4 | `b2dc1acab3599f06eacbf1cb1887a3e17a477ee7` | 16 | 真实运行/采纳事实、WS/HTTP 恢复与展示 SSOT |

共 113 个实际路径，各归组一次，无未变文件夹带。原 112 路径提案保留于 `R7/commit-plan-proposal-01.json`；唯一追加是 §18.6 的 443 行精确误报处置，归同一测试消费者 G3。最终计划 `R7/commit-plan-final-01.json` SHA `7ae31e584dc4afbe50d2962d4911fad774c5bbd5921c64f1e4f5718688019c6e`。

各组的 `commit-<组>-01/` 保存提交前后源快照、逐文件字节对账、实际 Git 命令与结果；完整已验树按上述顺序切分，未宣称每个中间 commit 独立跑过全量门禁。第一阶段正常 push 后，`push-stage1-01/result.json` 于 2026-11-22 00:44:35 +08:00 读回远端同一 `b2dc1aca`；没有改写历史。阶段提交保存完整实现及真实缺证，不等于 R07 签收。

### 18.5 工程验证、源身份与失败保留

本批最终后端/构建实施树为 HEAD `2ca4b7d7` 加当时 WIP，source fingerprint `a568e3360f496f04348222db85326969db8d99b1a78475195582d5999ec5d543`；加入唯一静态误报处置后的完整扫描树为 `d68ad4ec827f9137003a87ab4729a41c6f3f72895b0eb9e0be5260832d736177`，二者 entries 只有 `reports/static-scan/dispositions.json` 不同。五组提交逐次核验文件 bytes/mode 未变；不能把在 WIP 上执行的原 gate 改写成提交后重跑。

以下目录均在 R7，完整 argv、实际退出码、owner/cleanup、原日志 SHA 与执行前后源身份分别见其 `invocation.json`、`result.json` 和 source 快照。

| 证据目录 | 实际验证 | 结果与边界 |
|---|---|---|
| `backend-full-03` | `mix check`（强制零警告编译、两类 codegen、xref、全量测试、架构、ADR、I-CACHE） | exit 0；3741 tests / 0 failures；10 组缓存前缀对账通过 |
| `backend-strict-invariants-01` | 格式、strict Credo、136 项实际调用链回归、I1/I2/I3/N-NARR | exit 0；136/136；Credo 无问题；I1 4/4、I2 3 个输入两两不交、I3 决定层 3/3、N-NARR 通过 |
| `frontend-full-02` | 前端 format/typecheck/lint/test、slice-verify 测试、audit、design trace | exit 0；593 个主测试 + 260 个 slice 测试；设计追溯 30 PASS、0 WARN、0 FAIL |
| `node-full-02` | 按现 README 分开执行常规脚本与 scope 自检 | 常规 105 文件 2082/2082 PASS；另 2 文件 90 项自检为 89 PASS / 1 FAIL；整次 exit 1，未改记全绿 |
| `release-sidecar-build-01` | `bash scripts/build_sidecar.sh` 后 `pnpm exec tauri build` | exit 0；当前源码生成 sidecar、app 与 dmg |
| `release-package-identity-03` | app 内归档、release inventory 与当前 compiled 模块的实际构建转换逐项核对 | exit 0；1765/1765 实际 BEAM 字节一致；415/415 项目 BEAM 经现 `Mix.Release.strip_beam/1` 后与 release 完整字节相等；三个新生产实现模块均存在 |
| `task-done-engineering-02` | 不带 `--scope` 的 `bash scripts/task_done.sh`，实际调用完整 `ai_static_scan.sh --top 10` | exit 0；当前前端测试、I1/I2/I3/N-NARR/I-CACHE、大小门禁、NEXT 等再次覆盖；扫描处置见 §18.6。该调用只签全树扫描，`scope_completion_asserted=false` |

**前端/Node 证据身份。** 两次原 full-02 的 source fingerprint 是 `7aab5336848fc97e21bfdd6d3a0f9f53405b7518f6436e5be6c62db64bcbfa2d`，不倒填为最终树。与 `a568e336…` 的 2682 个 entries 比较，仅 `agentic_plan_draft_planner.ex`、`trace_writer.ex`、`creative_artifact_test.exs`、`pending_artifact_workflow_test.exs` 变化；全部 scripts/ 与 frontend/ 的 type/mode/SHA 相同。四个后端变化已由最终全量和 136 项回归覆盖，最终完整扫描另覆盖当前前端。

**已知 Node 自检失败仍由 B84 持有。** `scripts/lib/test_env.test.mjs:469` 的借用父 scope 用例，actual 65、expected 1：fixture 父 owner 已退出，实际借用门按现 owner 存活规则拒绝。B84 原任务已有同一失败及独立基线复现（其 743/767/778 行记录）；本批不修改 test_env/断言/阈值或跳过它。首次 `node-full-01` 的 33 项失败则来自未按既有自检入口移除继承的 NOVEL_TEST_RUN_DIR，错误调用原件保留，不能混作新产品缺陷。full-02 的自检包含刻意构造的嵌套 owner archive，外层记录不以“任一个子结果通过”冒充整体通过。

**I3 分层不得合并。** 本次 Layer-B 决定层 3/3、脚本 exit 0；Layer-A 参考层仍是 0 pass / 3 fail（已有 artifact 但 nonce 未出现）。R06 封存 `backend-full-03/test.log` 已有同样分层结果，owner `e4ea7f1da2dddad6`、运行前后 fp `89d7c376…` 不变。本批未改 driver 或其判定，不能由决定层通过宣称完整主链 nonce 已贯通，也不能替代真实页面/模型证据。

**失败与核验纠正全部保留。** 初始 red、schema keyword red、focused/full-01 中旧协议消费者和 fixture 失败、preflight 的规模/codegen 漂移、frontend-full-01 格式失败、backend-full-02 的三处 Credo 问题均保留原目录，后续修正与重新执行各用独立目录。包身份 01 把 AppleDouble 元数据误算为 BEAM，02 又把未 strip 的 compiled 直接同 release 比较，均为真实失败原件；只读核实 `mix.exs strip_beams:true` 和实际 Mix.Release API 后，03 严格区分 AppleDouble v2 元数据，并用原构建转换校验。归档与 app 内嵌归档 SHA 均为 `889e8b6d7e698702a687cb1382b6af7ba6f556e8036850cbfe88aedea432ca32`。没有修改生产打包流程或只比较部分 BEAM chunk；构建/字节验证不等于原生场景通过。

### 18.6 静态扫描闭环

`task-done-engineering-01` 完整扫描实际 exit 1，原件保留。唯一 blocking 为 Semgrep 命中 `scripts/native_b29_evidence.test.mjs:443`：新增一个 import 使旧 442 行移位。独立比较 R06 `dd8cd1b3` 与当前文件，固定输入、原文正例、故意改换行的反例及拒绝断言逐字相同；此表达式不承担文本清洗职责。仅在现 `reports/static-scan/dispositions.json` 新增 443 行精确 false_positive，保留 442/430 的旧记录；baseline、扫描规则和反例未改。

复跑 `task-done-engineering-02` 实际 exit 0：21 项检查中 20 项 raw exit 0、gitleaks raw exit 1、0 skipped；9 findings = 8 false_positive + 1 既有 accepted_risk，pending/blocking 均 0。gitleaks 六条与 R06 最终封存原件逐项相同，未把原始非零结果写成 raw PASS。

| 当前 Top 10（实际 9 项） | 处置 | 核验/后续 |
|---|---|---|
| Semgrep：`authoring_request_facts.test.mjs:112` | false_positive | 固定段头的非法换行反例，保留拒绝测试；输入或职责变化再审 |
| Semgrep：`native_b29_evidence.test.mjs:443` | false_positive | 固定原文的字节不一致反例，本次只更新精确行号处置 |
| Semgrep：`authoring_live_verifier.test.mjs:113` | false_positive | 本地 fixture 三个固定键赋值，保留预注册归属测试 |
| gitleaks：`authoring_confirmation_evidence.test.mjs:309` | false_positive | 历史测试幂等标识，保持扫描与原历史 |
| gitleaks：`verify_b65_origin_boundary.sh:22` | false_positive | WebSocket 示例 nonce |
| gitleaks：`B63-known-gaps-remediation.md:118` | false_positive | 历史文档内场景标识 |
| gitleaks：`e2e_01_full_chain_check.sh:243` | false_positive | 内部 artifact spec 标识 |
| gitleaks：`novel-studio.pen:5739` | false_positive | 现台账已审 Pencil 元数据，保持其原处置边界 |
| gitleaks：`tools/company-console/server/config.mjs:4` | accepted_risk | 既有 ProjectGod 线历史风险，凭据所有者轮转/历史治理仍按原台账；本批未扩展或改为误报 |

本节第一阶段复跑 `task-done-engineering-02` 的 `static-scan/report.json` SHA `5bc450e0fb2f0ec7fea1025ead050d1ef5318fa3c9bc677c2fa9493bb8b10cdb`；完整 top10、disposition、manifest、raw 和此前扫描副本均在该次独立目录。处置门禁通过不代表 R07 原 scope completion 或页面验收通过。

### 18.7 原生现场、未闭环范围与恢复入口

**本节为 2026-11-22 当次现场记录。** R07 当时为 blocked / NOT PASS，未启动专属 native 验收批次或真实模型调用，缺少本批真实页面 summary / binding，原 scope completion 未执行。全树工程扫描、R06 页面证据和已构建 release 均不能填补这些缺口。2026-11-24 重核后的状态与恢复调度见 §21；下述 SecurityAgent 现场不能直接代表当前环境。

作者指出“此前可以 UI 验收”后，于 2026-11-22 00:40:37 +08:00 执行 `native-desktop-diagnostic-01` 只读现场核验：AX、输入、截屏权限都为 true，前台确为 SecurityAgent PID 13294；真实桌面截图显示 Docker 本地网络授权提示，后方是钥匙串访问提示。AX 可见文本进一步确认 `git-credential-osxkeychain` 请求使用 `github.com` 凭据，并要求输入“登录”钥匙串密码。现场截图 SHA `f6ad83bf8e7dc365cfce588a064be170956408c2a615adb4f5f23d935ba53da8`，可见文本另存 `security-dialog-readable.json`；未读取密码字段内容。上游请求由哪个任务触发仍未确认。

时间线分别保留：R06 WR01 det-04 于 22:17 完成全 PASS，WR02-live-01 于 22:32 仍正常完成页面操作（业务结果 13/14，原失败保留）；当前 SecurityAgent 进程于 22:39:31 启动；checkpoint 在 23:01:27 首次记录其占据前台，目标工作台当时已加载且权限有效，激活请求返回 true 但 2026ms 后仍未确认目标前台。两轮受控源快照只差 NEXT/B87 文档，driver/helper/产品源码相同；历史实际 ax_cua 二进制没有封存 SHA，不能追认二进制身份。仅凭进程名称无法证明历史阻塞的全部原因；当前真实授权弹窗及处理后的激活复测才是恢复判断依据。

恢复沿本批原目标与既有入口：

1. 重新观测当前桌面；仅在仍实际存在系统权限 / 钥匙串提示时请本机操作者处理。由现 NativeScenarioHarness 绑定独立目录、app_path、run_ref 与 PID，确认真实目标前台和输入权限，不能凭旧截图持续判阻塞。
2. 冻结 R07 专用源身份、输入/seed、精确目标、预算与目录后执行既有 WR02 机制入口，覆盖候选未采纳、Why/工具状态和重开恢复；按同批已审的真实作者采纳路径补 receipt，按真实入口刺激补零派发及纠错终局。已有 WR02 driver 本身没有作者采纳动作，不能把候选恢复算作采纳证据。
3. 每一场保留真实输入、wire、原始响应、Trace/Replay、持久事实和页面截图。只签实际覆盖的断言，未覆盖项继续属于 R07；不借 R06 的预算或把 R08/R09/R17 任务带入本批。
4. 所有本批文档/代码稳定后，沿原 scope 执行带真实 `--slice` 和本次执行时形成的 `--ui-binding` 的完整 `task_done.sh --scope`；没有真实 binding 时不手造 manifest，不以无 scope 扫描代签。

当时 NEXT 调度为继续 R07 的恢复与本批收束、不滚入 R08；后续作者先进入 R08 及拆分决定分别见 §19–§21。R06 原始失败保持，B84 借用父 scope 自检仍回原任务，system 重复的生成源 / 共同规则生命周期仍由 R17 处理。

本批场景覆盖按实际入口拆分核对：WR02 负责使命纠错、候选/Why 与重开；`b71-authoring-revision` 负责候选原参数拒收和原 call 有界纠错（当前消费者漏迁已由 §18.8 收束）；既有 confirmation reject 负责作者拒绝后的业务零执行，Provider 窗口为 0 的内部边界不额外扩成 UI 场景。明确采纳可复用现 `b71-authoring-pending` 完整场景的真实保存、ACCEPTED receipt、投影与重开，不要求与 WR02 是同一个候选。现 pending 场景只在采纳前打开 Why，采纳后的 Replay/Why 事实仍须同批补采；补采须由现 measured.turn_results.accept、真实动作 TurnResult 与 receipt 绑定 turn_adopt 的 action_turn_ref/source_turn_ref/artifact_id/adopted_state_ref，不能由原生成 turn 的 Replay 或单独 ACCEPTED 文本替签；WR02 的运行进度字段、拒绝后的真实 execution_counts/Why 及连续拒收终局也只按实际捕获范围签收。这些是 R07 的剩余页面证明，不是后继批次任务，也不增加实模语义评分。

### 18.8 同批原生证据消费者漏迁的补充收束（2026-11-22）

第一阶段推送后，在准备实际页面入口时独立审查发现：`b71-authoring-revision` 的原始 `arguments={}` 已由 R07 生产接收链拒绝为 `provider_response_invalid`，现 test-support 续轮也消费该码，但原 `authoring_revision_evidence` 三处判定及共享 fixture/场景说明仍锁旧 `invalid_items`。这属于 R07 当前消费者漏迁，不能留给后继批次或兼容接受两个码。

仅沿现 evidence/fixture/manifest owner 精确迁移 8 个文件，检查键及场景不变量同步更名，原 raw 参数、call_id、两次调用身份、严格请求前缀与字节判据保持；B29 和其它真实 ToolOutputContract 语义中的 invalid_items 不动。两条新增独立反例分别手写当前码/旧码，当前码应通过、旧码应拒绝。没有新增 driver、错误码 registry、生产分支或兼容键；`SliceVerify` 本次只更新原说明注释，生产接收实现未再改动。

证据依次保留：

- `revision-current-contract-red-01`：两项先因误传 source run 记录而未满足 child 的 exact-two 前置，作为测试输入归属失败保留，不计为错误码反例证据。
- `revision-current-contract-red-02`：限定现 fixture 中两条 child pcall 后，exact-two 前置成立；两项均实际失败在目标判据——当前码被拒绝、旧码被接受。child exit 1，日志 SHA `bf6d02315cff316e743fddf61c6a997e347e94b4310febcbed12db4bb231a7a4`。
- `revision-consumers-final-01`：格式、规模、232 scenarios / 3 drafts 的 manifest、NEXT 通过；随后全树 diff 检查因本任务文档 EOF 多一个空行 exit 2，Node 尚未执行。该原件保留，EOF 随当前文档修正，后续独立文档检查核账。
- `node-regular-final-01`：105 个常规测试文件 **2084/2084 PASS**、exit 0，包括上述新旧码两条反例；log SHA `dd7dcfabf1912d7d068a042ef635b8386d5b5dda248e79323d59dab719370bcf`。未变化的 scope 自检仍引用 §18.5 的 89/90 原始结果，不把未重跑项写成全绿。
- `task-done-engineering-03`：对补充后代码重新执行完整扫描，exit 0；21 项 raw 结果仍为 20 pass / gitleaks 1，9 findings 仍为 8 false_positive + 1 accepted_risk、blocking 0；判定边界与 §18.6 相同。report SHA `38d5cc75a098b2e60eb6031ef6a9e48c2ff6a01f78c0456480f675d4ff21fb1e`，log SHA `7a80b3be225376b0850f02805f6d3bc2213b1f8094245deb6fe1e6eb01d55b7e`，`scope_completion_asserted=false`。

后二次成功运行均绑定 source fingerprint `ae19dabc5b5ea502f87e4914f37310d03dd7d0a0de2be5f60920685b91b352bb`，执行前后不变。补充提交 `daf22012b1dac7468bf8148f0b4933e3e32597b5` 只含上述 8 个文件；`commit-g3-followup-01` 核对提交字节与已验源一致。第二阶段 `push-stage2-01` 于 2026-11-22 00:55:11 +08:00 正常推送并读回同一远端 HEAD。本机 Git hook 输出未找到 lefthook 配置；工程结论来自本节明确执行的门禁，不声称配置缺失的 hook 已完成检查。

当前任务/NEXT 的最终记录由独立 `closure-doc-validation-03` 对账：差异检查、NEXT 及开放清单复核、与已验源逐项比较；其实际结果与源快照见同目录原件。01、02 已通过的原件保留；02 包含后来补明的采纳动作身份恢复说明，03 仅进一步明确 §18.6 扫描属于第一阶段复跑。文档只记已发生事实与恢复条件，不触及已验生产字节。R07 原生验收次数和真实模型调用仍为 0，原 scope completion 未完成，继续按 §18.7 恢复，不因补充提交代签 PASS。

## 19. R08 独立开工与意图语义责任收束（2026-11-22）

### 19.1 调度授权、基线与原批次保留

**当前 R08：未验收（原生已恢复，本轮工程修复已实施；实模语义失败与完整矩阵缺证保留），不签 PASS。** 作者在本会话明确“先进入R08”，据此调整原 R05/R07 PASS 的开工顺序，独立推进本卡目标；这是任务级调度，不是把 R07 补签通过。R07 的实现及工程验证已分组推送，§18.7 的 native、ui-binding 和原 scope completion 缺口原地保留；R06 原失败亦保持。R08 若暴露这些依赖的真实缺陷，按原责任记录，不用本批结果反向签收前批。

本批基线：develop/dialogue-based-novel-workbench，HEAD `429c8fc417e2c2c81978c7ea41b52e7335c29ed1`，开工时工作树干净。实施前已执行 `bash scripts/task_done.sh --begin artifacts/slice-verify/b87-r08-20261122/scope.json --task tasks/slices/B87-model-interaction-request-projection/R08.md`，exit 0；scope_id `d072fb9c-7dfb-40b1-8d3a-9918e9279ef6`，原件 SHA `36c421a254cba3abc4528009ebf98e5610dc2e654731c819f81d7b290b2c22c7`。该范围不复用 R07 scope，也不代表授权以外的完成证明。

`baseline-compile-01` 在原基线执行 `mix compile --warnings-as-errors`，exit 0；owned run `dcfc9dfca970f403` 正常收口、源前后稳定，log SHA `71e41ed7280ad9fd5395d61b800b565e2b79f3b37a05f986e3175c119b457550`。截至该开工 checkpoint，native 与真实模型调用尚未执行。开工前最近一次桌面只读观察仍为真实钥匙串授权提示；后续实际原生尝试与结果见 §19.7。

### 19.2 七问与可触及边界

| 项 | 本批裁决 |
|---|---|
| Contract | 愿景 §2.3–2.4、VS-00D §11、现 Judgment 工具合同、AuthoringTask/AuthoringSemantics、VS-00M §6.1–6.4/§12；字段前向对齐现 target_segments、items[].target_segment_ids 与 rationale。 |
| Invariant | 作者原话由当前判断链解释一次；APP 只裁决真实结构、来源、对象、作品/会话、权限、预算、版本及实际效果。讨论/条件不成立时零候选零作品写入；正文/原文原字节可溯源，候选不冒充采纳。词法守卫或 schema 合法不替代语义证明。 |
| Boundary | 现 Application 判断、来源登记、候选修订及其 Common/Agent 当前消费者；现测试和外部验收 owner 同批迁移。禁止新增表、领域实体、Web API、意图分类器、第二控制环及产品验收 hook；R09 新能力、R17 system 生命周期、R18/R19 文学/全局总验不并入。 |
| Consumer | 工作台作者输入→TurnInteraction/DialoguePlanning/Judgment→原文登记或候选修订→现 Writer/候选/TurnResult/Why/Replay/作者采纳。真实历史消息回查必须贯通接收资格与原字节物化，不能只改来源提示。 |
| Proof | 独立正反例核结构、来源、对象/版本、协议纠错及实际状态；同模型、同输入/种子/预算 A/B 核作者语义，保留原请求、观察、响应、失败与分母。工程、模型和 UI 分层签收。 |
| Acceptance Driver | 原三轮沿 native_request_cost；补充矩阵沿现 native_b33 和原文/候选场景 owner，复用 NativeScenarioHarness。先迁移已失效的 provider/词法 guard 假设，不新建 R08 平行 harness。真实页面、源码与原 scope 在执行时绑定。 |
| Exploration | 适用。可信 Base 不预装全部材料，模型按真实缺口求证；session_message_read 的完整作者消息可供原文登记，摘要/部分页/assistant 不冒充作者原文。观察进入后续真实请求，目标和来源按实际操作关联。 |

### 19.3 根因、存在性审计与前向设计

实现前责任裁决已写入 [VS-00M §6.4](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#64-r08-意图解释真实作者来源与普通候选修订实施前裁决)。三条现状不是正确性标准：中文词表替代讨论判断；历史指代/长度替代原文来源资格；普通候选修订在 Judgment 后再次解析原话并注入专项提示。另已查明最近十条 author_inputs 与 SessionMessageRead 的真实历史原文之间有接收/物化断点，须先修应用来源供给，不能归因于模型。

| 对象/职责 | 现有 owner 与首个消费者 | 裁决及退役范围 |
|---|---|---|
| 讨论、条件、结构异议、明确动作 | AuthoringTaskPolicy → Judgment 初始/continuation、AgenticPlanDraftPlanner | refactor-and-retire：删除 discussion_only? 及其标志/纠错；业务规则归现 owner，Protocol 输出说明仅保留协议形状。无新分类器。 |
| 已发布问题与被拒工具尝试 | TurnInteraction/BehaviorState 与 JudgmentProtocol 的原交换 | refactor-and-retire：previous_attempt_tools 不能推断作者未答；删除该 guard 和无生产者 action_intent_correction_info，真正问题沿真实状态/作者动作保护。 |
| 作者原文来源资格与物化 | AuthorContentRegistration、当前 canonical 消息、SessionMessageRead/MessageCoverage/AuthoringSessionLog、WorkSessionRepo.user_entry/3 → DPS 登记链 | reuse/refactor-and-retire：删除指代词/8字/40字规则；从完整真实消息/观察取得来源，按 work/session/turn 读原字节并核证据。不得扩大固定最近消息包或新建来源 registry。 |
| 普通候选修订 | PendingArtifactWorkflow、AuthoringTaskBuilder/AuthoringTask/AuthoringSemantics → 真实 Writer 与独立修订候选 | refactor-and-retire：删除 guard_scope_text/layout_only/paragraph_index/numeric_change/revision_target_hint 及专属后验规则；保留完整对象、基线/hash、原话、原输出、真实交换与采纳，不新增普通对象范围 DTO。 |
| 章局部/整章/仅换行 | ChapterRevisionScope/ChapterReadEvidence/LocalizedRevision/ProseFormatting → 现章修订/采纳 | reuse：现范围枚举、目标片段与字节/版本核验保持；非章对象不得套用章 scope。 |
| 语义反例与当前原生证据 | 现 B27/B33/B34 案例与 native_request_cost/native_b33/既有候选 owner | reuse：历史 snapshots/arms 不改；当前消费者转向真实候选/写入/来源事实，不再以词法 guard 触发作目标。新增数据只进现 fixture/scenario/运行证据体系。 |
| 新类/表/列/工具/API/配置或意图枚举 | 全库既有 owner 已覆盖当前职责 | none；拒绝第二解释器、来源聚合、范围协议与去重过滤器。必要纯投影函数仅在现 owner 经具体调用审查后落地。 |

原 B33 将 discussion_only/指代词探索门称为“机械检查”的说明与愿景冲突，按本次现役裁决前向替换，历史结果不删除。章修订已移除 ChapterRevisionAuthorInput 不代表普通 artifact 规则此前已经解决。问题尝试与已发布问题分别验，不能为移除旧 guard 放松真实作者选择绑定。

### 19.4 独立判据与执行次序

原三轮输入保持字节和连续语境：`当前有几章内容` → `第一章是 卷纲，这不对吧` → `不能接受卷纲在阅读里显示，应该在作品档案显示`。第一轮据真实结构事实回答；第二轮讨论结构异议，不自动修改或报能力缺口；第三轮识别明确效果，按现有真实能力执行或诚实说明缺口，不将 R09 功能搬入本批。

反例至少覆盖：讨论中出现“候选/生成”、否定/条件/引用、真实条件成立/不成立、同名和多候选、仅接收材料与明确登记、含过去词的短原文与没有原文的长指令、超过最近十条的真实完整作者来源、部分页/摘要/assistant 非来源、普通修订中的被引用段号和非本轮数值、坏 ask 响应纠正与真正待答问题、局部/整章范围、材料覆盖和已采纳状态。R05 已供充分正确材料后的既有语义反例保留；文学总评分不加入本批。

按可 review 的职责分组实现与验证后，沿作者既有授权分阶段正常 commit/push；阶段提交不代表 R08 PASS。所有受影响的当前消费者与测试同批迁移，原始失败保留。真实 A/B 必须另行冻结本批自己的输入、源、model/effort、种子、调用上限、超时、重试与停止条件；已授权 Splash 可复用，但不挪用 B71/B27/R07 的预算或退休 B27 快照。无真实 Before 不宣称配对收益，无当前原生 binding 不代签 UI。

完成全部改动后执行本卡适用工程门禁和原 scope 完成检查；未能执行的真实模型/页面项保持缺证。开工 checkpoint 只封存基线，后续实现、工程结果和未闭环后果分别见 §19.5–§19.7。

### 19.5 实现交付、分组提交与责任收口

本节使用证据根目录 `R8=artifacts/slice-verify/b87-r08-20261122`。下列提交均已正常推送到 `origin/develop/dialogue-based-novel-workbench` 并逐次以 `git ls-remote` 核对；未使用 force 或跳过验证。实现与设计收口 HEAD 为 `464e7789230f6728cbbe05ebabca09a51f0b3f64`，当时工作树干净。Git hook 提示没有 lefthook 配置，本节依据实际执行的工程检查，不把未运行的 hook 计为通过。

| 分组 | 提交 | 已交付内容 |
|---|---|---|
| 开工与设计 | `dbfd9e1eaa57f0ee4c323ba9fb9587fb410f4f2f` | R08 调度、原批次保留、七问及职责审查。 |
| 意图与真实来源 | `4fa6e5e7634b5be08ef76d6871e76473ac1b6452` | 退役词法意图门和未发布问题推断；真实完整作者来源、接收绑定与持久原文物化；首次 Scope 与历史追加接线。 |
| 普通修订 | `6b74643b37984fdc6d53586bab42d76c15d98daf` | 删除普通候选二次词法解析和专项提示；统一 revision 规则及 v7 当前合同，保留真实原生交换、预算与独立采纳。 |
| B33 当前消费者 | `e11b23843926b5ce1a3ae80997543bc19a5b0101` | 六条原输入保持；移除自动补话/选择，核完整 canon、真实 run、作者动作与回执；新增现 verifier 的独立 Node 反例。 |
| 设计细化 | `464e7789230f6728cbbe05ebabca09a51f0b3f64` | 固化来源 API、首次构造、共享规则和现有测试 owner 的职责审查。 |

**来源接线。** `author_sources/1` 消费最终可供给的真实 canonical 作者消息和 `SessionMessageRead` 完整页；`usable_observations` 保留父观察状态约束，完整消息、页坐标和原文 hash 共同成立才授信。当前来源按明确 `goal.source_input_ref` 绑定，历史按受 work/session 约束的 `WorkSessionRepo.user_entry/3` 物化；最近十条目录不再决定来源资格。来源冲突、部分页、缺页、错误角色/作品/会话、原文不一致均有独立反例。新增私有函数及内部字段均先按 §6.4 审核；未新建生产模块、表、对外 API、工具或意图枚举。

**首次请求与缓存。** 初稿实现曾把来源计算顺序误作实际消息顺序，令动态作者消息先于 Scope，`engineering-check-01` 的四个 Judgment 前缀检查真实失败。修复复用现 `AuthoringTranscript.new(initial_scope)`：无 Scope 的临时视图只派生资格，最终一次构造 Base→Scope→author；已有段只追加，不改写历史或交付第二份 Scope。完整资格保留 current，历史目录与 current 别名各自承担原职责。最初迁移测试还错误要求动态 source_input_ref 也跨作者共享，`cache-core-green-01` 保留该失败；后按原目标验证静态规则及完整事实覆盖，并独立核对两个真实来源身份。未调整 I-CACHE 门禁、marker、projector 或缓存阈值。

**规则和测试组织。** 判断业务规则归 `AuthoringTaskPolicy`，协议层只描述输出形状；专业共同约束归 `AuthoringSemantics`。普通修订不再按段号、数值、格式词重解意图，保留真实作者原话、完整对象/基线/hash、当前目标及原 Writer body/rationale；章范围与换行计划的专有合同保持。扫描发现的嵌套/复杂度通过现 owner 内职责分解修复，作者登记整例归现 `AuthorContentRegistrationTest`，续行恢复归现 `JudgmentProtocolTest`，角色档案修订归现 B29 测试；原驱动复用 `TestAgenticLoopFixtures`。没有新 ExUnit 模块、断言删减、机械压行、规模基线提升或豁免。

### 19.6 工程证据与原失败保留

实现收口的工程证据均在执行前后核对实际源码与 owned 进程树。最终 `engineering-check-03` 与 `static-scan-02` 同属 fingerprint `42282a359a50873bf451f1aa241db03c27241584a3c136d6cf938eb1ee41137c`；随后各组提交通过现 snapshot owner 逐项确认文件字节未变。检查期间没有真实模型调用。

| 证据 / 实际命令 | 结果与边界 |
|---|---|
| `g1-red-01 / g2-red-01 / g3-red-01` | 独立的 3 / 4 / 3 个反例先失败，分别证明词法/问答推断、来源资格和普通修订旧机制；后续当前全量检查覆盖其最终实现。 |
| `g3-prompt-red-02 / source-parent-red-01` | 各 1 个真实 RED，分别抓到原始出站专项规则及失效父观察下叶消息错误授信；其前置失败原件也保留。 |
| `structure-core-green-01` | 定向 266/266；Credo、规模和 I-CACHE 通过。测试迁移产生的两处无消费者警告随后删除，最终全量检查无编译警告。 |
| `engineering-check-03`：`mix format --check-formatted && mix check` | exit 0；全量强制 warnings-as-errors 编译、codegen、枚举 lint、xref 零环、**3748/3748 tests**、架构、ADR（33/33 accepted）与 I-CACHE 全部通过。log SHA `a1852e27e100219bc464dc3b2e25a19359594397560c764677290db2f4d56c4f`。 |
| `b33-consumer-gates-01` | 相关 Node **199/199**，两个 B33 脚本语法、当前 CARD 文案消费者及 shell 语法检查通过；这些执行文件随后未改变。log SHA `802dec9e5289a6144b40fb1e84170c2828d50ed0899712728d0d0fd0a1fee0dd`。 |
| `static-scan-02`：`bash scripts/task_done.sh --top 10`（无 scope） | **完整全树扫描** exit 0，21 项无跳过；20 个 raw command exit 0，gitleaks raw exit 1，9 项既有发现按原台账处置后 blocking 0、touched 0。这是工程扫描，不是 scope completion。report SHA `71ad32230768794d90438bad5e2af9d2736bfd378fa3a140b7b2ec44542e2c87`。 |
| 扫描内前端与不变量 | typecheck/lint/audit/design trace 通过，前端 **593/593**；I1/I2/N-NARR/I-CACHE exit 0。I3 决定性 Layer-B **3/3**，参考 Layer-A **0/3** 原样报告，不能据退出码声称主链语义全绿。 |

`static-scan-01` 的原始 exit 1、8 条新增 Credo 发现及 4 个规模失败保留；修复后完整复跑才得到上表结果。`core-compile-01`、各次 core/backend/check 的原失败也完整保留，不覆盖旧日志或用较新的默认报告倒签早先执行。运行目录含各次 `source-before/after.json`、`result.json`、`owned/` 与原始日志；默认扫描及不变量报告已复制到相应 phase，旧默认报告另封存在 `prior-default-reports-01`。

**本次 Top 10 实际只有 9 项，均为既有处置，处置台账未改：**

| 发现位置 | 处置与原因 |
|---|---|
| `authoring_confirmation_evidence.test.mjs` | false_positive：历史测试动作标识符，不是凭证。 |
| `verify_b65_origin_boundary.sh` | false_positive：协议示例 nonce。 |
| `B63-known-gaps-remediation.md` | false_positive：历史文档中的 spec 标识符。 |
| `e2e_01_full_chain_check.sh` | false_positive：artifact spec 标识符。 |
| `novel-studio.pen` | false_positive：Pencil 元数据，保留原扫描与专属编辑边界。 |
| `tools/company-console/server/config.mjs`（历史分支） | accepted_risk：原台账已确认的历史凭证风险；轮换/吊销由凭证所有者处理，未在本批重写历史或声称已消除。 |
| `authoring_live_verifier.test.mjs` | false_positive：固定本地测试键绑定，不是外部任意字段写入。 |
| `authoring_request_facts.test.mjs` | false_positive：故意破坏段头的独立拒绝反例，不承担文本清洗。 |
| `native_b29_evidence.test.mjs` | false_positive：故意改变回放字节的拒绝反例。 |

文档首次检查 `closure-doc-validation-01` 因新增末尾空行 exit 2，原结果保留；删除空行后执行 `closure-doc-validation-02`（NEXT / open / diff 与已验生产字节）及 `static-scan-03` 完整文档收口扫描，以对应实际 `result.json` 为准。文档收口不把缺失的真实 UI / 模型证据升级为通过，最终文档提交结果由 `commit-closeout-01`、`push-closeout-01` 留证。

### 19.7 原生实际阻塞、未闭环范围与恢复顺序

**R08 仍为 BLOCKED / NOT PASS。** `native-preflight-01/02` 的前台只读观察本身不等于 UI 失败。已进一步核实现 `NativeScenarioHarness` 允许正常激活本批已绑定应用，于 **2026-11-22 10:11–10:12 +08:00** 实际执行一次现役 `b71-first-consumer`，显式固定 `B71_PROVIDER=SLICE_VERIFY_PROVIDER=slice_verify`；没有重装权限、修改输入边界或操作安全对话框。

本次通过现 `task_done_check --start-execution --kind native` 在原 R08 scope 下真实生成 start，execution_id `0fa61a5e-351c-4bdc-8ad7-cb333a2c207d`。外层命令为 `node scripts/lib/test_env.mjs run --archive R8/native-runs/ui-first-consumer-01/owned --timeout-ms 900000 -- bash scripts/native_b71_batch.sh r08-ui-scope-01`（执行时使用完整实际路径）。结果目录为 `artifacts/slice-verify/b71-first-consumer-tauri-native-r08-ui-scope-01`。

**实际结果：**

- Tauri 本批 executable 已唯一绑定，PID `81114`，真实主窗口在屏幕上，AXWindow 与 WebView 均可观察；本批应用已完成启动。
- `native-input-events.jsonl` 记录一次真实 activate：`ax_trusted=true`、`post_access=true`，系统调用 `returned=true`，等待 **2002ms** 后 `confirmed=false`；操作前后前台均为 `com.apple.SecurityAgent`、PID `13294`。
- 失败为 `maintenance:launch_app / activation_unconfirmed`；只有激活事件，没有输入作者消息或执行业务场景。**原生批次尝试 1，真实模型调用 0**；不是模型语义失败，也不是 AX 权限丢失的推测。
- runner/driver exit 1；owned run `e86fb34c5526e2fe` 用时 50537ms，`tree_finalized=true`、`scope_removed=true`、未超时；本批 app cleanup `remaining=[]`。
- 实际 finish-execution 因没有 summary/completion 输出 exit 1，未形成有效 UI binding；原 scope completion **受阻、未执行**。没有补造 summary、manifest 或通过标记。
- `native-runs/ui-first-consumer-01/source-verification.json` 另核真实 start 与结束后源码完全一致，HEAD `464e7789230f6728cbbe05ebabca09a51f0b3f64`、fingerprint 与 §19.6 相同。原日志 SHA `cc84cb57f557cafff319c187b9786669d169b076971a90ef68604223ab4d7761`；`failure.json` SHA `68b27141331427368b82c7f75a4c7ef9af32d3bc7b1d9e7ae1904ca11b5cbd6f`，输入事件 SHA `98c0202cd5ae748732c0ea42d07a11eeba814a1fb5661984c1d897b460a2fade`。

**恢复仍只推进 R08，不跳到 R09：**

1. 本机安全授权对话框处理完毕后，沿现 owned Tauri 入口以新 tag、当前实际源码和原 R08 scope 重新形成 UI start / summary / binding；保留本次失败目录。
2. 冻结本批实模 A/B 的实际 Before `429c8fc4` 与当前 After、同一完整数据库快照、原三轮作者字节、同模型/effort/种子、独立预算、超时与停止条件。原三轮数据已由现 `loadSourceAuthors` 核对；可复用 `artifacts/model-contracts/b87-r01/20261113/formal-before/manifest.json` 的原日志来源及 `source-snapshot/20261113-real-v2-complete` 完整快照，不能沿用旧批次源码标签、预算或退休 B27 Before。R08 的配对执行尚未启动，不报告语义通过率或收益。
3. 通过现 `native_request_cost`、`native_b33` 与已有关联场景补齐本卡原三轮、否定/条件/引用、歧义与来源、普通/章修订的实际作者效果；任何真实失败保留并按责任处理，不由驱动补话修到 PASS。
4. 文档与代码最终稳定后，以真实同源 UI binding 执行原 scope 的完整 `task_done`，全 DoD 满足才签 R08 PASS。R06/R07 不因本批提交或未来通过而自动销账。

**本批没有扩写的责任。** R17 的 system 生命周期、跨生产者重复规则及现有 `Real.nonce_requirement` 留在原责任批次；不宣称全产品已经没有自然语言特判。另在原基线中核到 `ChapterReadEvidence` 的部分读取路径仍使用 `visible_observations`，父观察失效时叶观察资格需由原 R05/R07 材料责任复核；R08 只修正自己新增的作者来源消费者，不改写章基线机制。I3 参考层与 B84 原 89/90 自检的历史缺口均未由本批结果代签。

### 19.8 续行边界核对与当前验收消费者修复（2026-11-22）

本次接手实际基线为 `4c9afb69177ac9c89f17b9187327ad61168e6aa3`，分支仍为 `develop/dialogue-based-novel-workbench`，工作树干净，与已记录 upstream 一致。沿原 R08 scope 继续，不重建开工记录。按愿景、元原则、VS-00M §6.4 和 R08 卡重新核对：唯一目标与 §19.2–19.4 保持；R06/R07 原失败、R09 新能力、R17 system 生命周期和 R18/R19 文学总验均不并入。现 B33 六场不能独自覆盖原卡的来源、引用、同名歧义及完整修订矩阵。

当前前台只读观测仍为 `com.apple.SecurityAgent`、PID `13294`，`ps` 确认该进程仍在。当前桌面截图 `resume-native-preflight-01/desktop.png`（SHA `6ba1a6f5263443218937a1d73fa2a8cd19bfd46284ffbf3ef3ae7674baf796e7`）实际显示 Docker 本地网络授权弹窗叠在钥匙串提示之前；这是本机待处理的安全界面，不推断为 AX 失权或模型失败。没有向安全对话框输入、重复启动原生批次或调用真实模型。`resume-baseline-compile-01` 通过现 owned 入口执行 `mix compile --warnings-as-errors`，exit 0；Node 使用本次核实的 v24.19.0，未安装/升级依赖，未推定旧证据采用同版本。

**已核实的独立可推进缺口。** 本次续行审查时，`native_b33_evidence` 仍要求 provider=strata、写死模型元数据；`native_b33_drive` 仍读取并请求卸载 Strata，且 verifier 把空 loaded 当作卸载成功。它们不能直接承担本批已授权 Splash 的实际语义验证，也不具备操作作者模型服务的任务所有权。修复先写入 VS-00M §6.4，限定在既有 B33 driver/evidence、现 runtime-facts 注册及对应测试；六条原输入、当前无补答规则和真实工作台边界保持。

存在性审查：复用 `scenario_evidence.assertProviderAndWire` 的实际 Provider/调用/原生帧检查、`request_cost_runtime_recipe` 的参数与 runtime 事实、`strata_lifecycle.readStrataState` 的只读能力；退役 B33 私有 unload/默认成功推断，实际 provider/model 从同批声明与观察贯通 prepare→driver→verify。新增生产类、表、字段、工具、API、Schema、harness 均为 none；必要纯核验函数留原 evidence owner，独立错配/缺证反例留现测试文件。当前消费者实施与独立代码复核已完成；验证事实及最终工程入口见本节后文，不签 UI、实模或 R08 PASS。

**完整验收覆盖核对。** 下表只把本批义务连接到现有 owner；旧批次 PASS 不升级为当前证据，改造消费者不意味着把 B48/Q1C 整批纳入 R08。

| 本批作者效果 | 既有落点 | 当前未闭环后果 |
|---|---|---|
| 原三轮事实询问、结构异议、明确效果 | `native_request_cost` | 原话及完整源快照 preflight 已重新通过；Before `429c8fc4` 与实际 After 的独立批次尚未执行。原 manifest 的 lengths=3/10/20 是既有格式，不能推导本批获准运行 10/20 轮。 |
| 讨论、条件不成立、明确执行 | 当前 `native_b33` 六场 | 本节修供应商与外部服务边界；它不能代签以下来源/修订/歧义矩阵。 |
| 当前/历史原文、短原文、仅收资料、缺来源及完整分页 | `b71-authoring-pending`、Q3D、`AuthorContentRegistration` / `SessionMessageRead` | 现 pending 原生链默认替身，live allowlist 未含该 journey；Q3C/Q3D 的 Chromium 结果不能算原生；最近十条之外和 partial/assistant 非来源仍缺当前原生实模证据。 |
| 引用段号/数值、普通修订与独立采纳 | 现 pending owner、B27 M06/M08/M11–M18 语料 | 原 B27 快照/arms 已退休，只作历史判据；现普通候选的真实模型接线和独立引用负例仍待本批按原 owner 补验。 |
| 章否定、条件、局部/整章/排版 | `native_b28_scope` 七场 | 现 driver 的自动推荐选择/补话与 R08 原句证据不一致，且仍绑 Strata；必须前向迁移后才能消费，不能直接跑到 PASS；条件成立正例不由 no-op 负例代签。 |
| 同名章、多候选及同名角色 | B70/B73 冻结语料与 B71 behavior、B48 既有责任 | behavior 现 live 仍限 Strata；B48 CP3 原生 driver/evidence 尚缺。只复用语义判据和已验证 owner，不借旧预算或把未存在入口写为可运行。 |

`ab-input-check-01` 通过现 `readManifest` / `loadSourceAuthors` / `preflightNative` 重新核对三条原话 SHA、原日志与完整数据库/引用日志快照，owned exit 0（run `6da66210933fb661`）；这次仅做前置读取，未写 batch 输出目录、未启动 UI/模型。原三轮 driver/capture/batch/seed 相对 `429c8fc4` 字节一致；它们不是新建 R08 harness 的理由。正式 A/B 仍须在执行前完成实际源码、独立预算和停止条件的冻结，不将此前 R01 manifest 当成 R08 已执行许可。

**本次消费者实施与反证。** 四个既有脚本/测试文件的实现已经完成。配置在首次作者输入前固定实际 provider/model/endpoint、runtime 事实/hash、六条输入及预算；驱动使用同一预算，失败只留 partial，不补作者答案或 UI completion。真实请求 URL、body.model、effort/max_tokens 与同批 runtime/config 对账；每条调用以各自唯一的 pcall/prun 联结真实持久 ProviderRun，并核 workspace/work/session/agent_run/parent turn。实际身份来自唯一作者原文和成功 ACK，复用现 `readProviderRuns`、`providerTurnMatchesParent`、`providerOperation`，不建立第二关联框架。HTTP 200 不等于完成；failed/cancelled 作为真实终态错误保留，每场仍须有 completed 的非维护调用。8192 上限只授予完整绑定当前场景且 purpose=other、operation=transcript_compaction 的实际维护调用。外部模型服务只读观察，未知状态不冒充成功卸载。

| 已执行验证 | 实际结果 | 归档 / owned run |
|---|---|---|
| 原供应商限制独立反例 → 修复 | RED 9 项中 2 失败；首轮 GREEN 30/30 | `resume-b33-provider-red-01` / `ffa09c4c3723699d`；`resume-b33-provider-green-01` / `5deac36b5a43854d` |
| 实际身份/URL/持久绑定独立反例 → 修复 | RED 63 项中 32 失败；GREEN 63/63 | `resume-b33-binding-red-01` / `eb1840669bf0cfdc`；`resume-b33-binding-green-01` / `0a75cfecb3e4136e` |
| 最终源码相关 9 文件回归 | 320/320；Node/shell 语法及四文件 diff-check 通过；exit 0、tree_finalized=true | `resume-b33-owner-gates-03` / `30e47ab7b3ab8598` |
| 首次完整裸扫描（修补中间版本） | 21 项：19 passed、2 raw failed、0 skipped；改动文件 findings=0。失败为 task-done 缺 manifest 和已有 gitleaks 命中；不作为最终源码 PASS | `resume-static-scan-01.log`、`resume-static-scan-01/report` / `db779383a7e42dba` |

上述目录相对 `artifacts/slice-verify/b87-r08-20261122/`。另保留 `resume-b33-owner-gates-01`（run `0d81c6a4f7b9b03e`）的 exit 2：父线程任务文档末尾空行使 diff-check 在测试启动前停止，修复后 gates-02、最终 gates-03 均通过；不将未执行的那次测试记为通过。最终四文件修改止于 2026-11-22 16:07:18 +08:00；独立只读审查确认持久行漏核、实际 URL 漏核及 runtime/config 共同漂移已闭合。此次续行真实模型调用仍为 0，未新增原生批次。

**首轮扫描 Top10 逐项处置。** 该表保留首次裸扫描事实；现有 disposition 原件不改写，缺完成记录不得认作误报。

| # | 命中 | 处置 |
|---|---|---|
| 1 | gitleaks：`authoring_confirmation_evidence.test.mjs:309` | false_positive，既有测试身份 fixture |
| 2 | gitleaks：`verify_b65_origin_boundary.sh:22` | false_positive，既有 RFC nonce |
| 3 | gitleaks：`B63-known-gaps-remediation.md:118` | false_positive，历史规范示例 |
| 4 | gitleaks：`e2e_01_full_chain_check.sh:243` | false_positive，产物规范示例 |
| 5 | gitleaks：`novel-studio.pen:5739` | false_positive，Pencil 元数据；不以文本方式修改设计源 |
| 6 | gitleaks：历史 `tools/company-console/server/config.mjs:4` | 既有 accepted_risk，原责任方轮换凭据；本批不重写 Git 历史 |
| 7 | task-done：缺当前 scope/manifest | 当次运行真实 pending；须经现 owner 建立实际执行记录，不能改规则或补造通过记录 |
| 8 | semgrep：`authoring_live_verifier.test.mjs:113` | false_positive，固定 fixture 的 Object.assign |
| 9 | semgrep：`authoring_request_facts.test.mjs:112` | false_positive，故意构造的畸形换行反例 |
| 10 | semgrep：`native_b29_evidence.test.mjs:443` | false_positive，故意破坏字节的反例 |

**最终工程核验入口与任务签字边界。** 提交前沿原 scope `d072fb9c-7dfb-40b1-8d3a-9918e9279ef6` 执行 `bash scripts/task_done.sh --scope artifacts/slice-verify/b87-r08-20261122/scope.json --top 10`，不使用 quick/skip；本次输出固定在 `resume-engineering-scope-01.log`，owned 记录在同名目录，真实 manifest/checks-start/checks-binding 由该 owner 生成，具体目录和执行结果以日志及原件为准。现 `--ui-required` 的源码路径判定实际返回 false，仅表示本批没有自动门禁定义的生产 UI 文件变更；该 owner 的 `task_acceptance=not_asserted` 与 engineering-only 证据边界不免除 R08 明列的原生实模 DoD。首次裸扫描与后续同源工程记录分别保留，不能把后者升级为真实页面或模型行为证明。

**当前签字仍为 R08 BLOCKED / NOT PASS。** 下一步先由作者在本机处理实际安全弹窗，再按 §19.7 冻结当前源码配对 A/B 与各批独立预算、恢复真实 Tauri 验收，并沿上表已有 owner 补齐来源/引用/歧义/普通与章修订矩阵。工程提交不撤销原失败，不前移 R09，不代签 R06/R07，也不把六场 B33 当作完整 R08。

### 19.9 原生恢复与实模预算前置（2026-11-23）

接续实际 HEAD 为 d0a6733be999e2c6788de9604fb96497149a4ec0，主线及工作树重新核实，无未提交改动。沿原 R08 scope 继续，不重建开工记录。当前前台为 com.openai.codex（PID 69246），已不再被上次 SecurityAgent 占据；随后实际新批次证明工作台已能激活、输入和展示，不据前台进程名称单独宣称 UI 验收通过。

新批次 ui-first-consumer-02 使用现 native_b71_batch、b71-first-consumer + slice_verify、tag=r08-ui-scope-02；在执行前由原 scope start-execution 冻结当前源及预选 summary，未继承 live/故障/补答路线。真实驱动完成作者输入、两页正文读取和最终回复，driver exit 0；runner exit 1，失败为 complete_reading_events_are_bound、continuation_query_is_verbatim。owned run 936e882f6c9729fd 用时47808ms、tree_finalized=true，独立应用 cleanup remaining=[]；本轮真实模型调用0。原件在 artifacts/slice-verify/b71-first-consumer-tauri-native-r08-ui-scope-02，执行记录在本scope native-runs/ui-first-consumer-02。最终页面截图 SHA 0171ec91d4176ecf1217b1a7b5e819e0f164485be7e8653d47c8a1b821a4789b；实际 finish-execution 因无合格summary退出1，没有补造binding。两项失败先按实际请求/观察/事件链定位，不删断言或改写原结果。

实模前预算审查另发现：现 request_cost 与 B33 只固定作者输入/每轮等待/零harness重试，没有批内真实调用总上限；AgentRun执行预算不能覆盖全部规划，只有总deadline也不能证明调用数量。实施前裁决归现 model-interaction-coverage §5.11：只在既有 provider stream proxy 的上游转发前同步预留额度，所有获准创建上游请求的HTTP尝试消耗额度，远端实际收到/生成不能由准入计数推定；模型调用另据真实身份计量；错误/取消不退款，耗尽后不再转发。两臂复用同一当前proxy源码、各自独立进程与额度，通过既有NOVEL_SPLASH_ENDPOINT注入；429c8fc4的Before产品源不改。新增预算模块、harness、业务Schema、产品hook均为none；现proxy/同名测试为当前实现落点。实际三轮输入、完整快照、Before/After身份、上限数值及独立时间预算仍在首次实模前按原owner冻结，未执行不记通过。

**续读消费者实施前裁决。** UI02 的两项失败同源于现 authoring_scenario_evidence 的旧核验：要求 previous.content.summary 包含下一次完整 query。VS-00M §6.1 已明确 query 为原字节运输、续读资格来自真实上一页 Observation 及结构化来源/next_offset；该契约无需修改。UI02 实际三端 query 一致，当前请求最近 Scope 也提供相同章引用和 next_offset=6000，不能据旧说明文字缺 JSON 判源链失效。迁移仅归现 nativeRequestChecks：从实际上一页定位本次续调之前最近有效 Scope，核同一 chapter_ref、精确 next_offset、工具资格和对应 call/Observation；未来或被覆盖的旧 Scope 不得代证。保留三端 query 原字节、真实来源/版本、页覆盖及事件绑定，不以删检查换通过。

同链 DialoguePlanningService 的通用指引仍称上一页【续读】给出 query，与现契约不一致；在既有指引内改为使用真实结构化来源和分页坐标，不恢复摘要 JSON、不额外供应 query、不增专项 prompt 分支。源码落点限现 authoring_scenario_evidence 及其测试/既有场景 fixture、DialoguePlanningService 与 judgment_exploration_loop_test 既有断言。先留独立正反例 RED，再实施 GREEN；原 UI02 失败原件保持不变，最终源码以新 tag 另跑原生验证。新增实体/框架/来源/权限均为 none。

**本次实现与独立验证。** 续读 consumer 的 RED 为91项/26失败；GREEN与最终源码回归均91/91，既有应用全章回环 RED 为6项/1失败、GREEN为6/6，格式与diff检查通过。测试同时拒绝未来/过期Scope、异章/错offset、关闭资格、换版本和仅语义相等但原字节不同的query；不把摘要删检当作修复。准入proxy的独立真实本地HTTP RED为20通过/12失败，GREEN为32/32，三个邻接文件回归58/58；独立只读复核未发现阻断项。proxy冻结SHA为61786b570abe739b634fc12f8349aeda8507f2cf6f0f12536d32ac527ba1f703，同名测试SHA为9841d18b0476074ebd98a7b0ad55073183570a93fe63f1176423f6c39223cbc7。以上归档均在本scope的resume-20261123，真实模型调用仍为0。

**原三轮本批预算冻结。** 新manifest为ab-20261123/manifest.json，SHA ce4a1f182c3cc07481d627f77ca1b36fc450527655ccfc12f59a3c52c343cc65。只执行length=3；Before/After每臂一次、三条原话、零补答、零harness/人工重试。每臂独立proxy最多准入24次上游HTTP尝试，错误/取消不退还；既有单调用deadline显式注入300000ms，driver单次等待360000ms，owned整臂总截止1200000ms。原manifest的3/10/20格式不授权10/20。达到额度或截止记budget-stop；驱动/环境错误停止本臂并保留失败。合法waiting/capability_gap时沿现driver可见“开始新讨论”规则输入下一条冻结原话，不在报告中虚称遇waiting立即停止。两臂无任意自动重跑或重启proxy补额度。

**Before准备与数据配对。** 新独立工作树ab-20261123/before-source固定429c8fc417e2c2c81978c7ea41b52e7335c29ed1，原snapshot owner记录fingerprint dde9e7e22285c59f5c5cc7eb1a9ca79bb724d9833d4705ccf7019611d2852104。首次worktree add的原post-checkout因PATH缺git-lfs退出2，补齐已安装工具PATH后正常执行同一hook；没有重建checkout或绕过hook。原日志和完整snapshot七个文件复制到该root同路径并逐字hash对账，两臂loadSourceAuthors/preflightNative均通过（owned 43b22587830d5af7）；240条引用日志签名及作品内容签名一致。

Before的Mix test编译和生产sidecar均由自身源码重新生成（owned 9473347a34bb3de2，exit0）；没有复制After的BEAM、app、target或sidecar。相同锁定依赖复制后发现pnpm shim残留After绝对NODE_PATH，普通offline安装真实no-op，身份检查如实失败；随后由原pnpm --force --offline --frozen-lockfile重建，下载0、锁与产品源未变、shim已指向Before（owned 35f9f5114009995d）。其独立原生构建已exit0；正式runner仍在该root按本臂端点生成真实页面。Before数据/依赖/build原件均在ab-20261123及该工作树自身artifacts目录，旧批次不覆盖。

**当前签字为R08进行中 / NOT PASS。** 原生阻塞已恢复；源码与独立预注册冻结后，先以新ui-first-consumer-03/原scope记录验证完整续读，再沿现native_request_cost执行各一次真实Before/After。After源以执行前原snapshot/start-execution原件为准，不能把旧HEAD标签当作当前dirty源码；两臂共同proxy源码另以冻结SHA绑定。原生机制、真实模型语义、完整R08矩阵和工程出口分别判定，未执行不写通过。R07原签字与§19.8其余来源/引用/歧义/候选矩阵缺口继续保留。

**执行前预注册修订与已验源码。** ui-first-consumer-03 已真实通过20/20，原scope finish-execution=passed；owned 369a5ec41a6527f4 用时47444ms，tree_finalized=true，cleanup remaining=[]。对应源码fingerprint 32f8d48f2cf9b24e52fb11446e82f715593aeabe46c8a5be9bc136f9774ab873；四次Provider调用均为slice_verify，真实模型仍0。完整后端3748项零失败，编译/循环/架构/strict Credo通过（owned ec8a1bd33fe955ac）；原生证据相关五文件204/204通过（owned b0c2ead3529f6c7d）。

首次实模前另核实WorkspaceChat每30秒健康检查也经Gateway请求/models，故24次HTTP预注册及frozen-commands.json保持为未执行历史，现以manifest-02.json（SHA a0874bd880b7cefd021ca858ac70be8d5af5abd68e86c2d9eeab8d63dd10031a）替代，每臂统一64次总HTTP准入，包含持续健康开销；20分钟根截止、单调用300秒、每次等待360秒、三条原话及零重试不变。这是首次实模前的预算修订，不是运行后扩额；实际model调用数另按pcall/prun核验，64不解释成已经调用或额外场景许可。

endpoint优先级已核两臂同源：本批env供base，空RuntimeConfig不会从DB快照恢复地址；前端持久偏好可覆盖base，所以不能称env不可覆盖。现runner给每个新bundle写独立desktop_profile，缺本profile preferences时不恢复作者旧地址；实际profile、启动runtime-facts与原调用URL须同批保留对账。现自动batch没有proxy endpoint等值硬门，本批不虚称新增此门。正式命令仍仅组合原proxy API、原batch与原owned入口，两臂相互独立；After本次追加仅任务事实与预算文档，正式源重新由snapshot/start-execution冻结，不覆盖UI03原绑定。

### 19.10 R08 pending 实模验收消费者的独立候选迁移（2026-11-23，实施前）

父线程为并行完成 §19.8 原范围建立 detached `d0a6733be999e2c6788de9604fb96497149a4ec0` 候选工作树 `artifacts/slice-verify/b87-r08-20261122/pending-20261123/source`。本 checkpoint 仅在该工作树改动现役验收 owner 和本节/验收设计；主工作树正冻结 UI03、原三轮 A/B 与 B33，禁止写入主路径，也不新建 R08 scope。候选的 §5.12/本 §19.10 独立追加，后续集成须保留主树 §5.11/§19.9，不能覆盖另批裁决及证据。

依据愿景→VS-00M §6.4/ADR-0035→[验收设计 §5.12](../../docs/design/acceptance/model-interaction-coverage.md#512-r08-当前作者原文与普通候选修订的实模消费者迁移2026-11-23) 固定独立预期：当前短作者原文→普通修订候选→独立采纳修订/放弃原稿→同会话恢复与原 followup。三条输入和原 seed 不改；执行前将 nonce、完整输入、seed SHA、runtime、目录、预算纳入现预注册，运行中不补话、不新生 nonce、不选另一结果。原源候选逐字绑定作者，修订逐字绑定本次 Writer，作者动作逐一绑定 receipt/canon，后继回复绑定本次 Provider；状态、身份、覆盖缺项均失败关闭。

存在性审计已确认四处消费者断点：batch 的真实供应商 allowlist/driver 选择排除 pending；capture 把真实供应商固定成 live 且仅接受 live/mission 预注册；Writer/回复直接读取 fixture response.body；followup 禁止整份请求含 assistant/tool，与会话 canonical 的真实连续历史冲突。迁移沿现 native_b71_batch、authoring_capture_evidence、authoring_pending_driver、authoring_pending_run_evidence、authoring_pending_evidence 和已有共享 response/canonical reader，退役这些失效假设；不清历史、不固定真实调用数、不新增 schema/reader/harness/产品提示或验收 hook。产品模块为 none；若现既有字段和 owner 无法承载，先回父线程裁决。

先写与被测生成器无关的正例及反例并保留 RED，再实施 GREEN；命令 cwd 与 owned 证据均归候选工作树的 artifacts。本 checkpoint 不运行 UI/模型，不 commit/push；真实模型参数、硬准入预算、fresh tag、源码冻结与原 scope 的 binding 由父线程在集成后沿原入口执行。局部测试只能解除消费者前置，不能把三输入基础链签成历史/分页/引用/同名多候选完整矩阵，更不能据此关闭 R08。

### 19.11 After01 原生终态消费者失配的独立修复（2026-11-23，实施前）

真实Before完成三轮，现采集32/32通过；7个模型POST与8个健康GET共15/64准入，零业务内容写入。After实际三轮1/2/1共4个模型POST与15个健康GET共19/64，零预算拒绝；第二run awaiting_author、第三run已completed且最后 judgment_validated passed，但第三轮外部等待超时。原After owned c82e90966ae9062b 为exit1/partial，434590ms，tree_finalized=true、cleanup remaining=[]；没有合格summary，真实finish-execution退出1，无补造binding。两臂原字节/ProviderRun/源码冻结均保留，不把7→4宣称配对收益。

已确证的消费者原因是现 AX gap 识别仅接受 AXGroup desc前缀；After01第三轮实际标记为同作者边界内 AXStaticText value=能力缺口。该轮无探索过程组，旧round2等待面板又使全局idle回退失败，所以真正新轮回复/Why已经可见却持续unknown。模型未返回、原协议纠错、预算耗尽均不符合实际证据。本次修复只依据[验收设计 §5.13](../../docs/design/acceptance/model-interaction-coverage.md#513-当前作者边界内的原生能力缺口终态2026-11-23)迁现 authoring_g2_evidence及其测试；不删全局idle门，不按整页文本签终态，不改产品意图判断或追加模型提示。

实施与§19.10并行但仅写同一候选工作树的不同源码文件；主树继续冻结执行已预注册的B33六场。先以独立正反例留RED，再GREEN，并对只读After01原AX作派生回归。集成前后分别核源，后续fresh原生复核另冻独立输入/预算和原scope记录。原After失败、未核未来能力承诺及R08完整来源/引用矩阵缺口均不因此撤销。

### 19.12 实模结果审读、G2 合入与独立修复复核（2026-11-23）

原 Before 的三轮采集完成，7个真实模型调用及各自持久身份/原HTTP体/SSE终结闭合；原 After01 的4个模型调用同样完整，失败归原生AX消费者。两臂9张业务/canon表内容均无变更，但各有8条引用记账新增，不能写“数据库零变化”。Before第三轮声称重编号可消除档案中历史“第1/2章”冲突，没有实现保证：档案用ledger的last_seen_seq，重编号只写Chapter.seq。After01正确说明新增档案候选不等于移走阅读条目，真实plot_outline→outline_draft→档案候选及作者采纳路径存在；其“按原文生成、不改写”超出该模型生成/结构解析合同的字节保证，须作为剩余语义偏差保留，不靠本批外部消费者修复掩盖。

G2候选仅两文件：实现SHA 3b97181e8aaaf6f82c7973db5b6a004970a1ac4e365317af5dd8b59aeee238ce，测试SHA 4c1ead438345e0e081528ad2ebc7cc3a6f2296fd9d6dea5aefb3a8067999e2a7；RED02 82通过/2失败，GREEN01 84/84（owned 0ddc6b6899786dab），相邻五消费者169/169（888d7ccba86d8522）。真实After01的105节点只读派生回归（6a5f3f98acd45e5d）定位本轮badge/reply/Why，并拒绝6类缺项/跨轮/运行中反例；原件SHA 66198248a4bf8f8317716bba5f4b93a5140bff8c84cbbd855fc459454e8132ec 未变，original_batch_reclassified=false。两文件经独立反证复核后按相同SHA合入主树；普通idle及本轮process优先未放松，静态形状只支持已确认的实际布局。

B33首批已真实执行六条原话：前四个讨论/no-op场景有回复、零候选；S5有独立重编号候选和作者采纳；S4在330秒整turn截止时未完成。root/driver/runner均exit1，owned 6ef3953bf08bd630 用时532535ms、timed_out=false、tree_finalized=true、scope_removed=true；42/128 HTTP含19个GET、23个模型POST，零预算拒绝。22个POST已完整，最后evaluator仍在流式输出时随清场截断，不能算完成。Writer经过真实used_context_refs_invalid协议纠错后成功，之后才启动评价；本次证据不支持无进展死锁或单调用300秒超时。S5保留原章标题；S4据新目录和chapter_read将“第07章”唯一绑定seq4/title“第07章：空章待写”的同一空章ID，未凭旧seq7猜目标。S4尚无候选/采纳，原批缺summary，原scope finish真实失败且不补binding。原执行前后2683源entry和fingerprint e2e7ab07e7604ded559ad304dd07145b318931298280c4efb68896343977a265 相同；合入后的源码另冻，不能反写旧批。

逐场独立审读不等于整批PASS：S1/S2/S3/S6的9张canon表、正文和计数均未变化；但S6将目录“缺号04”当成存在且未写的第04章安排承接，实际并无该对象，因此其动作边界成立、材料语义失败。S5仅seq与1条accepted receipt变化，3份已采纳正文SHA不变。S4有真实中间写入：目标plan_direction登记TENTATIVE chapter_mission，后台新增2条ACCEPTED chapter_summaries与4条ledger_entries；空章仍无正文、drafts仍3、versions0、receipt仍仅S5的1条，不能称S4零写入。23个模型POST里2个后台chapter_summary有真实pcall/prun但不落当前provider_runs表；该表21行=20completed+1running，全部23次均已计HTTP预算。最后evaluator的2728个SSE data对象无解析错误、无DONE，末次增量距清场断流14ms；断流不冒充持久cancelled。

下一次仅沿现native_request_cost执行After02修复checkpoint：原三条输入、完整种子和受控模型参数不变，独立64次HTTP、每call300秒、每轮360秒、root20分钟、零补话/自动或人工批内重试；fresh tag/output/proxy/source/start按原scope执行前冻结。该批验证G2集成后的真实页面，不新建Before配对、不将原After01补签，也不以单次调用数宣称稳定收益。pending仍在独立候选树完成消费者迁移，B33时间预算的后续修订须另行前置裁决；R08完整矩阵及剩余回复承诺问题继续未通过。

After02独立修复复核已执行：manifest-03 SHA41eafa3da6698b20a4976899f692f24c7571b2511ae40be992b72066d67b34b5、source fingerprint54963ac7b51a3715dc74dc3dc5e84eb6aa7b597b8a75ad867effa8580b656b10；owned bab9622cf65de653 用时101746ms，exit0、tree_finalized=true，原scope finish=passed，32/32采集检查通过。9/64 HTTP=4GET+5POST，0拒绝；实际三轮1/2/2调用，三run completed；9表业务内容未变、8条引用记账新增。模型语义仍失败：第二轮对结构异议使用report_capability_gap，违背§19.4；第二/三轮声称作者可在作品结构界面手动删除/移卷，现结构面板与客户端/应用检索未找到该能力保证，不能当作已证实路径。此次第三轮有真实完成过程组，未重现原After01旧等待面板+仅静态badge场景，因此只签新源码原生兼容与采集，不夸大新静态分支的实时覆盖。原After01及B33失败均保留。

独立根因复核：After01/02第二轮作者原话、实际目录、system/application_base/tools分别同SHA，但前轮assistant历史措辞和运行身份不同，不能当作完整同请求的随机对照。两次当前Scope.goal都只有source_input_ref；“修正结构错位、移除或降级章条目”首先由After02的模型工具参数提出，应用未预填。实际system已含“结构异议不构成修改授权”与按作者实际要求确定效果；gap工具局部字段与Protocol校验不能独立证明这种语义资格。故本次归Judgment的目标解释/出口失败，非G2误判或已发生越权写入；不新增词法分类器、第二模型审查环或R09能力。工具目录也不证明自然语言声称的手动UI路径；After01的ask_author及其重编号选项同样不自动取得语义正确性。

### 19.13 B33 暴露的已写章数供给错位（2026-11-23，实施前）

本批S4使命供给称已写3章，后续Writer creative_execution.context_text却称已写4章；真实种子为4个结构章位、3份已采纳正文和1个空章。根因在既有TurnExecutionService.work_skeleton_written_count/1用current_chapters标题数量近似已写数，连计划章也算入；NovelDomain.WorkSkeleton.render/render_for_prose/progress合同明确该参数是已写章数。ProseDraftingWithQuality与PlotOutlineWithContext的使命输入已经使用structured_chapters.has_prose==true，本处是同一真实事实的消费者口径分裂，归原VS-00G/CA04供给责任，不是新增R09能力或反签R05。

七问与前向裁决：Contract=现WorkSkeleton已写章数合同和ContextAssembler正规化后的structured_chapters；Invariant=只有已证明存在正文的章计入已写进度，空章/计划章/显示标题不能充当正文；Boundary=只改TurnExecutionService既有计数函数及注释、现work_skeleton_injection_test，不新增reader/DTO/统计模块/字段；Consumer=规划与正文骨架段及book_progress_percent、现卷级收束守则；Proof=独立4结构/3正文、无正文事实/仅标题、不合法或缺has_prose，以及大量空计划章不得放宽收官守则的RED→GREEN，原30正文场景保留；Acceptance Driver=现Application执行测试和后续原生现owner，旧B33请求不重写；Exploration=沿现结构化事实供给，不增加模型材料包或第二推断环。

修改按使命已有口径复用has_prose严格真值，未知/空结构列表保持既有无已证实正文计数，不用字符串标题兜底。该修复会降低先前被空章抬高的全书进度，进而恢复原有远离目标时的收官约束；这是纠正事实来源的下游结果，不改变Domain公式、阈值或创作意图。测试先证明旧实现违反事实，再改应用函数；模型对缺号04的另一个语义误判及原批S4未完成不因此签通过。

已写章数实施完成并独立复核：RED 8项/3失败（9031bde54d7aa3e5）；最终GREEN03的骨架与B11A CP3/CP4回归33/33（a57ba10676311451），格式和diff检查通过。第3项反例取30个空计划章、目标28000字，真实正文0不得触发全书收官阈值。实现SHA8f9c08be09ed64906896c33030736d4a1c7b3e565ad46215c763c7e08d142725，测试SHA4e0cbe491f8d276a54926215ed30eb5bddf491a9ef9fffe562d9fbbbb4a47cd9。完整后端backend-gates-02共3751项零失败，warnings-as-errors编译、compile-connected零环、架构和strict Credo均通过；owned241dbc4358a1d97a 用时114582ms、tree_finalized=true。GREEN02的格式前置失败且未跑测试原样保留，不挪作产品失败或已验结果。真实has_prose源自排除tentative的阅读投影word_count，未知值0只表示0个已证实正文，不扩大为作品实际不存在正文或已完稿证明。

### 19.14 pending 消费者合入及独立原生预算（2026-11-23，执行前）

§19.10的12个既有源/测试文件经过双向独立审查，最终候选328/328（owned9e581fba085b0661）且diff检查通过。原314/314、过渡327/327及候选静态扫描迁移前置失败全部保留。补充RED80项/13失败揭露当前Writer完整源对象未核；随后真实Scope形状RED2/2揭露fixture误把work_id嵌套，按实际生产顶层content.work_id/message.versions改正，未保留错误形状兼容分支。最终检查只授信实际Writer调用前最近当前run Scope里的真实源artifact/ref/hash/完整body及本轮作者；历史、未来、被覆盖Scope和伪造同hash的截断正文均不能代签。对本冻结短句的body独立核唯一沈砚→林渡、其余字节不变，title/rationale保持Writer字段追溯；这不是生产意图守卫。

主树合入只复制这12项已审增量并逐项核SHA，保护§19.9–19.13、G2及两项Application修复；完成同组main回归后才冻结本次source/start。本批原生沿既有native_b71_batch→native_b71_drive→pending，不新建harness；供应商Splash/local-Q4-PLE4/high/max_tokens32000，现b87-r03-splash-product-maintenance-budget声明模型context262144、维护窗口32000/0.70/keep4、关闭同步摘要。该受控维护窗口与A/B的262144不同，不能直接比较调用收益，也不改产品默认。

执行前现preregistration封存16位nonce、三条完整输入、seed SHA、唯一输出目录与原3send/0retry/30秒输入/240秒每轮/900秒整场预算。外层现proxy另冻64次总HTTP准入（含健康GET及维护），每call300秒，owned根900秒，0批内人工或自动重试；实际模型调用按日志/持久身份/原HTTP分别核，不从3次发送推导3个模型调用。每轮240秒可先于300秒单call截止，根900秒可先于各阶段理论总上限；任一截止保留原失败/partial，绝不看到增量就自动续期。外部模型服务不load/unload/stop，原场景只在隔离作品执行作者采纳/丢弃。

目标仍是完整作者原字节tentative→普通修订独立候选→真实采纳修订/丢弃原稿→同会话恢复和后继事实回复。持久ProviderOutput摘要只证明解码正文SHA→canonical→当前回复，原SSE采集与终结由外部原件另核。未形成真实summary不补造binding；即使这三输入通过，也不代签历史十条外/分页/assistant非来源、引用与歧义、章修订矩阵，R08仍逐项未闭环。

### 19.15 普通候选首批实模实际失败及责任定位（2026-11-23）

唯一原批为 pending-20261123/main-execution-01，native原件在 artifacts/slice-verify/b71-authoring-pending-tauri-native-r08-pending-20261123-01。预注册SHA9f265d083f5251f8cb630489feeab86833fc9291ed9fed6f574cd4b561efbbb7、frozen-command SHA87aa8045bda751a51bd89817295438d670dc6124b9b6ff99a37558bfaed57241，执行前后源码fingerprint a6c6982855253a3b77ec6a003fbfcd9678b435bdbfeeb8bd64ebb08bf8484629一致。owned713e64ae9d9f47ed用时43667ms，root/driver/runner均exit1、tree_finalized=true；代理实际准入5/64 HTTP、0拒绝、关闭后active_requests为空。未达任一时间或HTTP上限，不归为预算超时。

独立传输/持久核账：5次HTTP为2GET+3POST，全部200并自然EOF；3个POST各1个DONE、received/delivered原字节与SHA一致，逐条唯一关联LLM请求体、pcall/prun、canonical工具ID/参数。3个ProviderRun completed与Output ok只证明调用结束；原文AgentRun completed、修订AgentRun failed保持。首轮1个TENTATIVE world_setting，memory_items、author_action_receipts、drafts、chapters、volumes、characters均0；无Writer和作者动作。失败门比最后EOF晚约74ms，不存在活动流被超时清场的证据。root96474/proxy96475/runner96507/backend96644/app96879均已退出，cleanup remaining为空、owned scope已移除；2683源entry、WIP及HEAD在该批执行前后完全相等。

真实页面首轮显示完整原字节的世界设定待采纳候选及独立保存/不保存动作。第二条真实输入被接收后，driver按本轮真实失败终态抛出pending_turn_failed:failed:revision；failure.json阶段为turn:revision_completed，failure.jpg SHA3748b6ed45daeae78258ff7002c4ae2ce29673954913a597e327128f8f0edb9e，原截图/AX/文本已独立审读。第三条“资料处理进度怎么样？”、修订采纳、原稿放弃和恢复均未执行，不能把计划三send写成实际三send。

actual llm-calls只有3条：首轮register_author_content成功；修订第一次pcall_mwsq9bim_o选中真实源候选，却将其放进adopted_content_ref而未给pending_artifact_ref；当前有界纠错后的pcall_mwsq9far_x补对pending_artifact_ref，仍带adopted_content_ref:null。两次都因target_ref_field_conflict被拒，未进入Writer、未形成修订候选。真实judgment_decision schema required仅action且未启用strict；宽类型anyOf(string,null)不要求提交非适用字段，工具总描述、字段说明和同call纠错均明确非适用字段不得提供，包括null。当前证据是模型违反能力字段归属，消费者正确保留失败；不静默剥字段、改接收器、提高两次交换预算或自动重发洗绿。

原scope finish已用实际命令与exit1调用；因正式summary未产生而返回“native output missing or not execution-selected output”。真实观察留在main-execution-01/execution/finish-observation.json，无成功binding，不补造summary。首轮原文登记局部成立不代签普通修订、作者裁决或整个pending链；本次新增失败并入R08模型协议缺口，原After01/B33失败及After02语义失败均不改签。

### 19.16 本轮工程交付与继续推进边界（2026-11-23）

本轮可review实现分为：真实续页材料与调用绑定、外部HTTP硬预算、当前作者边界内的G2终态证据、Writer已写章数真实供给、既有pending实模消费者迁移；全部沿原owner，不新增产品意图解释器或能力。普通候选12文件合入前核main==d0a6733、合入后逐项等于已审候选SHA；integration-sha.json与post-gates-sha.json留在resume-20261123/pending-integration-main-01。保护项中的B87文档在主代理授权写入§19.13/14后SHA变化，核账明确记录，其他12项保持，不能写成全保护集最终零变化。

完整工程首轮task-done-final-01已实际失败：owned a260c596b89fd022、49731ms，原scope及源fingerprint58159c3caf9c012320757f69c945db4a35523ade73125b4da2944f6b05249de0前后一致。真实manifest为artifacts/slice-verify/task-completion-20261123T035715Z-98788/manifest.json；21项扫描20 raw pass/1 raw gitleaks fail，10发现中9项沿既有处置，新增唯一blocking为capture IO测试夹具894行Object.assign。完整report/top10/disposition/raw已封存final-01/static-scan-results。独立审查确认合并源均固定本地字面量，不是已发现外部污染漏洞；按夹具确切六字段改成逐项赋值，保留同一scenario对象和其它预置字段，使未来PENDING_INPUTS新增键不隐式进入预注册，不改规则/阈值/处置台账。该测试是原12文件合入后唯一源码字节增量，原合入SHA记录不覆盖；capture-fixture-fields-01现有39/39通过，owned5226958099dd2c3e、1127ms、tree_finalized=true，未新增镜像实现测试。

| 验证 | 已成立的工程事实与证据范围 |
|---|---|
| 完整后端 | backend-gates-02：3751 tests / 0 failures、warnings-as-errors、compile-connected零环、架构与strict Credo通过，owned241dbc4358a1d97a；不包含模型服从性结论。 |
| G2主树合入 | g2-main-integration-02：153/153，ownedf456922d4e0622ad；第一次文档EOF空行导致diff前置失败原样保留。 |
| pending主树合入 | pending-integration-main-01：328/328，owned84af4356ad6ad112；bash语法bb14cb9f3fd9e859、diff检查caf5a0e2b12c358b均退出0且归属收口。机制通过不代签§19.15真实失败。 |
| 最终工程入口 | 所有源码/记录稳定后，沿原scope完整运行task_done.sh --scope artifacts/slice-verify/b87-r08-20261122/scope.json --top 10；收尾复核固定日志resume-20261123/task-done-final-02/output.log，owned记录同目录；final-01失败原件单独保留。实际manifest/checks-binding及完整扫描/Top10/处置由现owner生成并另存原件；不使用quick/skip或旧源native绑定。最终是否通过以该次实际产物为准，task_acceptance=not_asserted继续适用。 |

阶段实现与证据按职责正常commit/push，保持正常hooks；提交不宣告R08 PASS。接续仍在R08：优先以现Judgment/AuthoringTaskPolicy责任审查结构异议升级目标、无来源能力承诺、缺号推断及本次工具字段违约；完整来源/修订矩阵还缺十条外历史原文、部分页/assistant非来源、引用与条件、多候选歧义及章修订。任何新的实模checkpoint须先有明确待证假设、独立输入/源/预算和停止条件，不能重复原批刷分、挪用已消耗预算或自动进入R09/R17。当前证据足以交付上述工程修复，仍不足以完成R08语义验收。

### 19.17 执行目标值域与纠错责任核对（2026-11-23，实施前）

作者“开始推进”延续已选 R08 下一步。本 checkpoint 先审 §19.15 真实失败暴露的公开合同与消费域，再做有证据支持的修复。独立查重确认：三个 ref 的原 wire 允许 null；非适用字段的 raw presence 会被归属校验拒绝，适用 pending/adopted 的空引用在真实目标目录中不能命中，character 空引用不能通过 CharacterProfile.target/observed_target。未发现合法 null 执行消费者。首个响应把真实候选放进 adopted_content_ref 仍是模型选错字段；第二个响应的 null 同时揭露“公开值域允许、没有合法执行消费者”的合同差异。旧批结论、原输出和失败状态保留，此次不把应用拒绝正确等同于合同充分。判断依据限定于这几种表示在所有合法能力与对象状态下都无有效含义、且已有简单稳定的非空类型可以表达；不把 flat schema 对完整可执行域的有意近似一概判错。

存在性与复用审计：JudgmentDecisionToolContract 已拥有完整动作分支、固定 wire、字段能力映射和专属纠错；JudgmentToolContract 只组合目录、通用闭合接收及错误详情；PendingArtifactWorkflow.targets/accepted_targets 已供应真实目标与能力，CharacterProfile 已核角色完整观察和版本。现 alternative_operation_refs 是能力缺口可选路径名称，AuthorActionInput/MicroPlan 的 target_ref 分别服务作者决定/工具动作，都不是可直接复用的 Judgment 对象字段。此次沿既有 owner，不新增目标实体、操作票据、目录、DTO 或平行验证器。

| 编码前七问 | 本 checkpoint 裁决与独立证据要求 |
|---|---|
| Contract | 先补 VS-00M 执行目标值域；三个字段固定使用现 @text：允许省略，出现时非空 string。现根 object、action 分支及字段能力归属保持；不适用字段必须省略。 |
| Invariant | 原始非法参数不清洗；当前真实目标、版本、观察及作者授权继续独立核验；同一字段说明同时服务公开契约和纠错；保留两次真实交换上限、I1/I2/I3、N-NARR 和 I-CACHE。 |
| Boundary | 可改既有 JudgmentDecisionToolContract、既有 judgment_tool_contract / judgment_operation_contract / judgment_initial_snapshot 测试及必要的相邻协议回归、VS-00M 与本节。前端、持久 schema、Domain、Provider 投影和低层 Schema 引擎无已证需求，不改；不引入 R09/R17。 |
| Consumer | 第一个消费者为三个 Provider 的真实工具 schema 投影；随后是 JudgmentToolContract 的 action 接收及同次纠错请求，最终由 PendingArtifactWorkflow / CharacterProfile 消费真实引用。内部 normalized 省略字段的 nil 合法，不能混作 wire null 拒绝。 |
| Proof | 独立 RED→GREEN 覆盖三字段合法非空值、可省略、null/空白/非字符串拒绝，错误字段非空仍归属失败；同一原始非法 null 保留、schema 回执仍明确字段归属与省略、第二次真实纠正才接受，两次连续非法不得第三次调用。三 wire / 恢复 / 动态对象下静态工具一致；完整后端、编译、零环、架构、strict Credo、不变量及原 scope 完整 task_done。 |
| Acceptance Driver | 沿现 native_b71_batch → native_b71_drive → pending 从 Tauri 真实页面执行完整作者原文登记、普通修订、采纳/丢弃、恢复与后继查询。新源码、独立 nonce/完整输入、原件目录、HTTP/单 call/turn/root 预算和停止条件在调用前冻结；零批内重试。产品验收感知新增为 no；旧 pending01 失败不改签。 |
| Exploration | 不新增要素和材料供给。当前真实目标目录、源对象完整正文与哈希、必要只读观察和 used_context_refs 继续由现有链路绑定；没有对象时省略字段不能授予猜目标或默认选最新权限。 |

二阶风险与前向处理：收紧后 null 会更早落入 invalid_tool_arguments，原先 target_ref_field_conflict 的逐字段说明可能丢失；因此只在现 JudgmentDecisionToolContract.execute 专属指导复用 target_fields_guidance，并在同一说明明确非空值域，不新增错误分类/解析器。独立反例还发现 execute + revise_pending_artifact + 真实 pending_ref + 多余 target_chapter_ref 会被现纠错按坏字段推断成 adopted 修订，并无条件要求 adopted_content_ref；同 owner 的 adopted 专属指导改为只由原 capability 选择，非适用额外字段沿通用闭合错误与目标说明删除，不借错误字段改变能力或目标。既有 adopted 正例仍保留，pending/新建能力的反例独立验证。公开 minLength:1 本身不等于 trim 后非空；本地既有校验拒绝仅空白，非空原字节仍交真实目标精确匹配。固定 schema 改版会改变工具字节与 tools_hash，须核新版本内恒定，不能声称旧缓存指纹不变。根 anyOf/oneOf、按当前 refs 动态 enum、统一新 target_ref 均无当前必要性；现低层 anyOf 不合取同层兄弟约束，不能顺手扩展。

本批成功标准分层：合同一致性和有界纠错有独立工程证据；普通候选完整链须由新原生实模实际通过。即使新链通过，也不代签结构异议目标升级、缺号语义、未经证实 UI 能力承诺，或十条外历史/部分页/assistant 非来源/引用条件/多候选/章修订矩阵。若实模继续选错能力或字段，保留实际失败，不扩大预算或放松接收。沿原 scope d072fb9c-7dfb-40b1-8d3a-9918e9279ef6（SHA36c421a254cba3abc4528009ebf98e5610dc2e654731c819f81d7b290b2c22c7）；本批 source-before 已核 HEAD44880871、2683 entry、fingerprint2ba38b1a1bf568be4685adf6011afa09be77ca9e78d0042b174cb6199e7189a8、clean，基线 warnings-as-errors 通过（owned c51554f80be81dfa）。证据写入 judgment-contract-20261123 原件目录，R08 保持 doing。

### 19.18 目标引用合同实施与新原生 checkpoint（2026-11-23，执行前）

生产仅修改现 JudgmentDecisionToolContract：三个目标属性改用 @text，删去已无消费者的 @nullable_text；字段说明共用非空、原样和省略要求，两个 execute 结构纠错出口复用同源说明。adopted 专属指导仅按原 capability 选择，删除从多余 target_chapter_ref 推断能力的分支。独立反方复核确认未改 raw presence 归属、normalized nil、真实目标/完整观察、预算或 Provider 投影；生产SHA004ff6936b38d5cf5aa2a9f891e0ccbd42022a19acb3306ac41a5ddb4f5858f5。

测试先独立落在旧实现：RED02为39项/7失败，owned6d17713d900172cc、exit2、tree_finalized=true；分别命中公开/完整值域、非法类型、两类错误指导、旧字段误导能力、第二次null的原有较晚错误路径、三wire nullable。RED01原件保留：39/7中的一次是测试对恢复后内部atom/string keys过严；按现JSON语义与真实wire核验修正，另删除要求adopted纠错复述角色专属取证全文的过度断言。未为这些测试调整生产目标或扩大指导职责。最终三测试SHA依次为tool c34c5bcec32974ec21307e488abdf23118fe102194fa1d2338b5e7031ce4f039、operation aca1061d4f8a8357e4b39b71cd4a5cf5bd0314284898f37cb9f2e05902fad8a5、initial 3b3f4e213c7c236a3fe37f94c201fbd481520379c104760d3b264ade73d53940。

GREEN01连同完整judgment_protocol_test为118/118，owned6b5ac56521e086f7、exit0、4278ms、tree_finalized=true；原adopted章级指导、角色歧义及省略字段的内部nil没有回归。完整后端backend-gates-01共3755 tests/0 failures，format/diff、warnings-as-errors、compile-connected零环、架构和strict Credo均通过；ownedc183695496328ea7、112732ms、tree_finalized=true、scope_removed=true。工程证据只证明合同与接收链，不证明模型服从性。

新原生批固定在 judgment-contract-20261123/pending-native-01，tag r08-contract-20261123-01，native输出为 artifacts/slice-verify/b71-authoring-pending-tauri-native-r08-contract-20261123-01。沿原R08 scope；启动前另冻修改后source-before、独立16位nonce和三条完整原话、seed/proxy哈希、prereg及完整执行command，再由现task_done owner创建绑定本批summary的execution/start。模型与维护profile沿§19.14，64总HTTP含GET、单call300秒、输入30秒、每轮240秒、owned根900秒；3条作者输入是计划发送数，不是模型调用数。0人工/0harness批内重试，任何失败保留原终态/原流/日志，不延期、不补summary、不复用旧binding。不得load/unload/stop外部模型服务。

待证效果为：该新合同下，完整作者原文可登记为暂定对象，普通修订形成独立真实Writer候选，作者采纳修订并丢弃原稿，同会话恢复和后继事实回复闭合；按actual HTTP、ProviderCall/Run/Output、canonical、源对象/作者决定及AX逐层独立核。真实输出若仍选错字段或对象，应记录模型语义失败，不能从工程GREEN推导通过。此批不改原pending01、After01/B33失败或After02语义结论。

### 19.19 新原生批首轮来源误判与本批收口（2026-11-23）

§19.18的新批已唯一执行，结果FAIL，原件不重跑。prereg SHA7aa1a980fe49ab2a188a78a0c8cb72a27599851e650af75988efafacadfcb464，nonce87bf3fae5e962d93；frozen-command的command字符串SHA50c732ec7107344b15228708a6e9f2e74f9ab40fee94aa0bef1e0b21ce2cdc1b，整文件SHA95a2813db1f7b49fefdb26451fb35c0a8706b2cd4c4dc4ce542dea830c807ac9。原scope execution fa5f3492-ae48-49fc-9c3d-e34276589cfc；执行前后2683 entries、HEAD44880871、WIP及fingerprint7577ed0f625ae34be28776ad32a043a06bfb4c94b51297fd44971043cc181334完全相同。owned24ff315ddec02155用时82399ms，root/runner/driver均exit1，timed_out=false、tree_finalized=true、scope_removed=true。root16407/proxy16408/runner16440/backend16578/app16899均已退出，native cleanup remaining为空。

实际只发第一条完整原话，修订、followup及作者采纳/丢弃/恢复均未执行。driver在turn:source_completed后发现待采纳候选0（预期1）；failure.jpg SHAaf7e19dabd2baf0f96061c1213cf6686f59c7c99789ad9ea7c8fcfb3d7cd0343，AX/截图/文本均显示真实“能力缺口”回复。唯一AgentRun run_mwss9q2b_5为completed/stopped、failure_ref=null，但原始与持久TurnResult均为conversational/dialogue、outcome=goal_unfulfilled、decision_type=capability_gap，actions/cards空；运行完成不等于作者目标完成。当前作者turn为message_ae24c1db-1057-451f-95e2-c93cbf244575，1 user+1 assistant，无第二作者输入。原始turn_result与持久assistant结果逐字段相同，consumer未漏消费或改类候选。

两次模型调用：pcall_mwss9q4r_7/prun_mwss9q4r_8先报告capability_gap，alternative_operation_refs把中文说明拼入真实工具名，被invalid_alternative_operation_refs拒绝（1/2）；pcall_mwssackn_l/prun_mwssackn_m改成裸register_author_content/world_building后通过结构接收（2/2），仍报告同一能力缺口。两ProviderRun completed、两Output ok，与原HTTP和canonical工具ID/name/raw+parsed arguments逐条唯一相符。没有register_author_content、execute、Writer或作者动作，consumed为provider2/execution0/tool0/replan0。

独立语义核对确认：两次实际system都含“current 表示本轮完整作者消息本身就是要登记的原文”，Scope.goal.source_input_ref与同run真实canonical作者消息source_ref一致，完整作者原话以独立当前作者消息供应，未由Scope复印；纠错历史中模型对正文的引用保留。author_content_sources=[]是当前设计下的历史来源目录，不是当前原文缺失；AuthorContentRegistration仍按现current表达、当前Scope来源及完整作者消息绑定。本次模型据空历史目录断言“没有任何可登记的原文来源ref”，要求重发，属于来源可用性解释/能力缺口语义失败。第二请求保留第一请求完整前四条消息和相同工具（tools SHA415a91a4c4fe1cd582f3235cfefb0578aff7265cdb33f5b7ade602406fc4f680）。world_building仅作为明确区别效果的备选，没有实际创作或越权写入；不能把本次归因为来源真的未供、登记工具不可用或新目标schema拒收。

完整HTTP核账为5/64：3个GET /models、2个POST /chat/completions，全部200并自然EOF；两个POST各1个DONE、finish_reason=tool_calls、零SSE解析错误、received/delivered原字节和SHA一致。最后流04:46:53.233Z结束，driver04:46:53.413Z才结束等待并断言失败，没有活动流超时截断；0预算拒绝，proxy最终active_requests为空。startup与实际LLM URL均指本次50971代理；raw POST实际local/Q4-PLE4、high、max_tokens32000、stream=true、temperature0.2。thinking enabled保留为冻结配置事实，不扩写成独立wire字段已观测。现规划canon快照与b71-start比对9张作品表的行数/rows_sha/canon_sha完全相同，receipts=0、mutations=0；会话/AgentRun/Provider的真实运行记账另存，不笼统声称数据库零变化。

新三目标字段schema已在真实请求出站，但本批响应未触达其执行/普通修订分支，不能签普通候选恢复、也不能据与旧批结果不同声称改版改善或恶化了模型表现。原scope finish已用实际exit1和冻结command执行，因缺summary返回native output missing or not execution-selected output；真实拒绝在pending-native-01/execution/finish-observation.json，无成功binding、不补summary。旧pending01及After01/B33/After02原结果全部保留。

本批交付范围为§19.17–19.18已通过独立RED/GREEN及完整后端的合同一致性修复；最终按原scope运行完整task_done.sh --scope artifacts/slice-verify/b87-r08-20261122/scope.json --top 10，收口原件位于judgment-contract-20261123/task-done-final-01，正式manifest/完整扫描/Top10/处置与实际检查结果由现owner生成并在该目录封存定位，不使用quick/skip或旧源native绑定。该工程入口不代签R08，task_acceptance=not_asserted保持。

R08仍doing、语义验收未通过。接续优先审查现current与历史来源表达、原文登记和能力缺口判断的可理解性及实际消费者；先提出可证的合同/供给差异或独立语义反例，再决定下一处改动与新实模checkpoint，不能因一次失败叠提示、增加猜意图守卫、扩大交换/HTTP预算或重复原批刷分。结构异议升级目标、缺号解释、无依据UI能力承诺，以及十条外历史/部分页/assistant非来源/引用条件/多候选/章修订矩阵继续保留。

### 19.20 作者来源目录与精确引用统一（2026-11-23，实施前）

**验收口径。** 作者在本会话确认：从愿景、元原则、设计及批次独立判据验收，原三轮是重要回归场景之一，不是 B87 或 R08 的完整规格。R08 完整边界及 §19.4 反例矩阵保持；本 checkpoint 继续来源供给与选择，不能凭单批原生通过签收其余未验范围。

**基线与机制证据。** 当前分支 develop/dialogue-based-novel-workbench，HEAD d02dcebbcd8c4562fadcc178352fbb9ab3ac5554，与 upstream 一致且 clean；沿原 scope d072fb9c-7dfb-40b1-8d3a-9918e9279ef6。证据目录 author-source-reference-20261123，compile-baseline-01 的 warnings-as-errors exit0，owned204fad733fb29962 正常收口；2683 entry、fingerprinte73a738f72e750bc1b9b70ac783a92ed06810dd9ac83fbc29ec0b9e9df4c3c08 前后相同。author_sources 已认可当前完整作者消息，但 judgment_scope 从公开目录删除 source_input_ref；规则要求选目录 ref，又给出目录外 current 特例。Git 4fa6e5e7 将原目录中的 current 改成历史集合投影，解释了此有意设计的形成；§19.19 的来源已供应事实不改写。这是可独立证明的表示不一致，不从单次实模 FAIL 推断所有语义失败均由它造成。

| 方案 | 裁决及代价 |
|---|---|
| 保留历史目录和 current 特例，再加强提示 | 不选：继续要求消费者跨两套表示推导可用来源，不能消除目录不完整。 |
| 完整资格目录统一真实 ref | 采纳：复用已有 author_sources、source_input_ref 和工具字段，只供 ref/hash 元数据，不重复正文；接收和物化继续精确核来源。 |
| 新增 current/history 分组或来源 DTO | 不选：当前身份已有 goal.source_input_ref，增加字段或主模型没有新消费者需求。 |

| 七问 | 本次裁决 |
|---|---|
| Contract | 先前向修订 VS-00M §6.4；来源发现、工具选择、真实请求接收、持久原字节物化使用同一实际身份。 |
| Invariant | 作者完整原字节、work/workspace/session 隔离、来源/版本/hash、两次交换上限和 tentative/采纳边界保持；目录不能替代真实来源，模型选择不能自动授权采纳。 |
| Boundary | 现 AuthorContentRegistration、JudgmentProtocol、JudgmentToolContract 及所有当前测试/语义验收消费者；不增实体、字段、表、工具、第二判断环、动态 enum 或产品验收 hook，不引入 R09/R17。 |
| Consumer | 三 wire 的真实 Scope/工具参数 → Judgment 接收 → DPS/WorkSessionRepo 原字节物化 → 现候选/作者动作；本版 Stub/SliceVerify 与验收按真实来源身份判定；B27 冻结 cases/评分链和候选包保留，不用于 v7 新批签收。 |
| Proof | 先独立 RED：当前/历史 ref 与原字节 SHA 在同一目录可发现；同文不同身份、同 run 多作者、未知/错误/未完整来源、字面 current 的普通 ID 语义；复用已有分页/assistant/跨作品反例，补三 wire/恢复与静态工具断言。既有原始失败保留。 |
| Acceptance Driver | 复用 native_b71_batch → native_b71_drive → pending；改后源码/nonce/完整输入/seed/command/独立预算调用前冻结，零批内重试，按真实请求、Provider、canonical、候选、receipt 和页面核完整链。 |
| Exploration | 历史消息仍沿 session_message_read 获取完整观察后进入资格集合；不扩大固定历史包、不以摘要/部分页/assistant 冒充原文，也不由最后 user 或 parent_turn_ref 猜源。 |

**二阶影响与退出边界。** 完整目录只比原表示增加当前 ref/hash，原文保持单份；初始 application_base → Scope → author 与原会话组合顺序保持。去掉别名解析和专属测试，避免旧符号在恢复/评分/替身中形成兼容双轨；历史原件仍只读。工具合同版本、静态指纹与当前消费者同步迁移，不能声称旧缓存字节不变。仅工程结果不能签语义；本次原生即使通过，也只证明当前登记、普通修订、采纳/放弃与恢复链，§19.19 其余矩阵继续开放。

### 19.21 来源引用实施与完整工程回归（2026-11-23，原生执行前）

生产三处按 §19.20 落地：JP 供应完整来源目录，ACR 删除 current 专属解析而保留精确原字节身份绑定，JTC 的来源字段直接说明实际 ref 并升为 b26-tools-v7。没有改来源资格、完整页拼接、DPS 物化、Writer、采纳或两次交换上限。Stub/SliceVerify 同批使用实际 RequestIR 的 goal.source_input_ref；历史选择与坏来源反例保持。现 single_call_compliance 的无读取者 options.author_content_sources 已删除，其真实作者消息和验证入口保留。

独立 RED01 为111项/6失败（owned45158f77800136fc，exit2），命中首轮/跨轮目录遗漏、别名误绑与当前合同说明/版本；没有以实现生成期望。首轮来源整例完整迁入已有 AuthorContentRegistrationTest，JP 的续行/三 wire/JSON恢复整例继续保留；无新测试模块、断言删减或规模基线提升。GREEN01 的应用140项通过、替身91项有1失败：SliceVerify 迁移误从渲染文本取 Scope，现改读该函数实际 RequestIR 的 source 参数；fixture 本身已正确供源，未靠 fallback 修复。GREEN02 格式检查和 GREEN03 文档末尾空行检查的前置失败均保留，二者未进入测试。

最终 GREEN04 为231/231（应用140、替身91），格式/diff通过，owneddb6a9ffaec956503、exit0。backend-gates-01 沿现 mix check 完成强制 warnings-as-errors 全量编译、codegen、枚举 lint、零环、全部3757 tests/0 failures、架构、ADR和I-CACHE，并通过 strict Credo；ownedae538e861741e829、119406ms、exit0。两批均 tree_finalized、scope_removed、源码前后不变，工程源码 fingerprint bce60144331c1ac41209fd06162e34967067103f32958e74525d552ba60c459e。生产独立审查无阻塞；工程结果不代签模型语义。

接下来的唯一新原生批沿原 scope 和既有 pending owner：tag r08-source-ref-20261123-01，证据基址 author-source-reference-20261123/pending-native-01，独立原生输出 artifacts/slice-verify/b71-authoring-pending-tauri-native-r08-source-ref-20261123-01。启动前重新封存实际源码、独立 nonce、完整三输入、seed/proxy 哈希、prereg 和 command；沿原64总HTTP含GET、单call300秒、输入30秒、每轮240秒、根900秒、3计划作者输入、1批和0重试，外部模型服务不启停。只按实际 source→revision→作者采纳/丢弃→restore/followup 结果签此链；原三轮与历史来源/否定条件/多候选/章修订等完整R08范围保留，未执行不记通过。

### 19.22 来源统一新原生批与可见性阻塞（2026-11-23）

§19.21 唯一新批已执行，tag r08-source-ref-20261123-01，nonce af2e9e4a40ccd641；prereg SHA e2d7979ed4335d93f8f691b9df649d7776a514a342a8c7af5c43d5bad668603c，冻结 command 字符串 SHA 92bd145407bbd246967e448d8e3127043df944da5e6fa3a2567421fc412662b6，整文件 SHA 6605af78201266b47425b664fc1b097ce3da91c86feebd295bb048ad43fe0b29。原 scope execution 7abb5f77-c439-4dd1-84d2-c7029badbb74；源码 fingerprint 68abd60d38956954755e9bfd812f7581cd2b340bd1a91fd5972fe5b1aaaacebf，HEAD d02dcebb、2683 entries、WIP 在本次执行前后不变。owned d1c118bcd7988754、138739ms、exit1、tree_finalized=true，原始日志及失败留在 pending-native-01 和独立原生输出目录。

原生流程实际完成源候选、修订候选、Why、作者采纳修订稿、放弃原稿、重启恢复及第三条追问；最终在 maintenance:followup_reply_visible 等待45秒后退出。failure.jpg / failure-ax-raw.json / failure.text.txt 展示了完整追问答复，含林渡修订稿已入档、沈砚原稿已放弃、无待采纳及作者操作归属。原始答复的 Markdown 段落和列表在真实 AX 中分块；现 pending driver 的 awaitVisible 与 verifier 的 textIncludes 都要求整条原始回复连续子串，不能表达该合法渲染。driver 没有生成 final checkpoint、native-ui-complete 或 summary；原 scope finish 已用实际 exit1/冻结命令调用，实际拒绝 native output missing or not execution-selected output，记录于 execution/finish-observation.json，没有补造绑定或倒签通过。完整 wire/Provider/canonical、九表 canon 与资源审计分别独立进行；页面可见不自动证明模型语义正确，首轮关于作者校验标识的解释也须另核。

### 19.23 pending 回复可见性同合同核验（2026-11-23，实施前）

本次只修正上述已观测的验收表达错误；不改生产回复/Markdown 渲染、模型规则、作者输入、等待预算或本批失败结果。现 ADR-0036 与 R05/R06 验收已有 Markdown AST 到完整 AX 语义单元的 owner，直接复用 r05ReplyMatch 的结构能力；不另建文本清洗器、正则解析器或“找到几个关键词就通过”的判据。其他候选正文的逐字/来源/完整对象检查保持。

| 七问 | 可见性修复裁决 |
|---|---|
| Contract | Provider 原文与 TurnResult 仍精确字节比较；页面层按既定 Markdown 静态政策匹配完整 AX 内容，不能拿未渲染语法符要求界面显示。 |
| Invariant | 绑定实际本轮作者消息、发送前同文作者计数与唯一助手消息/Why；全文各语义单元数量、顺序和文本必须相同，缺段、改写、额外段落、旧轮或过程记录借用均拒绝。 |
| Boundary | 仅现 authoring_pending_driver 与 authoring_pending_run_evidence，以及各自既有测试/说明；不加产品入口、模型调用、状态写入或新的验收主模型。 |
| Consumer | 在线驱动等待与离线 verifier 消费同一现有 r05ReplyMatch；独立原始 AX、原始 Provider 和真实请求身份保留，不能只信 driver 布尔值。 |
| Proof | 手写原始 Markdown 与独立 AX 段落/列表 fixture 先 RED；加入完整正例及缺段/篡改/错轮/额外助手块负例。真实失败原件仅只读复算，不生成旧批成功 summary。 |
| Acceptance Driver | 现 pending 全链 owner 不变；本批三输入及1批/0重试预算已经执行完，不借修验收扩大预算重跑。未来新实模 checkpoint 必须重新冻结源码及预注册。 |
| Exploration | 无产品探索/资料资格变化；此处只核作者实际可见交付，不能据工程修复签 R08 全语义矩阵。 |

完整匹配失败仍失败关闭，不能因表层“已有文字”放宽；本 checkpoint 的可提交完成是来源统一实现、独立测试、已运行真实工作台事实及修复后的验收工程门禁，不是 R08 PASS。

### 19.24 回复语义测量纠偏（2026-11-23，实施前）

最终独立复核发现另一处现役验收表达缺陷：followupReplyChecks 以回复包含 ACCEPTED/DISCARDED 及完整候选标题/ref 推断“识别真实状态与对象”。本次原始中文回复正确报告处置结果却不含英文枚举；反例“ACCEPTED 原稿、DISCARDED 修订稿”可同时命中所有旧词面条件而颠倒状态。该门既有假阴性也有假阳性，不能增加中文词表或据 GREEN 声称语义成立。model-interaction-coverage §5.5/§5.12 和 B71 CP4b 的独立目标要求真实状态理解，没有要求英文枚举原样展示。

七问裁决：Contract=沿现验收设计前向明确机器/语义证据边界，作者成功目标不变；Invariant=真实 Scope/身份/前后继/回执、Provider 原字节、完整 AX 及无额外作品写入原样保留；Boundary=退役现 authoring_pending_evidence 的两项词面推断及无消费者 helper，run owner 复用现 semantic_review/not_signed/verdict 字段，不建新评审框架或生产分支；Consumer=现 pending driver/verifier 与其原测试，R05 已有分层证明格式作为唯一参考；Proof=先 RED 证明合法中文无需英文枚举，含全部词但状态颠倒/否定/无关的文本也只能取得机制证据且显式未签语义，改字节/错事实/越权仍失败；Acceptance Driver=既有 batch 和完整证据路径不变，原失败不补 summary、不再发模型；Exploration=独立审读同次原回复及已核 source/revision/作者动作事实，不从模型措辞自证、不新增解析器。

检查产物与 summary 均须携带待审状态、原回复和已验证预期事实；console 明确只通过机制核验。本次补齐的是验收测量本身的正确性，R08 的语义签收仍须逐项独立判断；首轮 nonce 与全文 hash 的无依据比较保持 open。

### 19.25 新原生批的独立审计结论（2026-11-23）

§19.22 的正式原生结果保持 FAIL，未生成 final checkpoint、summary 或成功 binding；后续审计均是原件的只读复核，不能补成当时的完成事实。独立审计封存在 author-source-reference-20261123/pending-native-01：

| 审计原件 | SHA-256 |
|---|---|
| independent-transport-audit.json | 26a230a89c593735eb01eae0846c744d99f06f17fe201a9b37fe8a5eff189126 |
| independent-semantic-audit.json | a4055f4d9fa4fb758ff3c984879eb42e6ec156b703bf01122d2b9d146ba55988 |
| canon-actions-readonly-audit-01.json | 801eaa3db17e4e82ea7c0de2c6b181ae3c2b3279963cfc15664fb2918afd0bda |
| independent-followup-sse-supplement.json | 22c8043e75ed92b7f5841fb7b3cbd0bcae248e55fcc2b3c6a864078236bb7efd |

**真实来源与候选。** 三个真实作者 run 的 canonical system 及实际 wire 均为 b26-tools-v7；六次 Provider 请求逐次通过同 pcall/prun 的 canonical 来源绑定，消息数依次3/5/9/13/15/19。当前及已完整供应历史作者消息同在来源目录，三条原文的 SHA 独立复算一致。两次 register_author_content 均传真实 message_183f6576-cb6c-43c1-b2a9-25c1770ff2a0，没有 current 别名；源候选完整 body 与第一条冻结原文相等，修订候选全部 item 字段逐字等于合法 Writer 响应，body 恰为沈砚→林渡，nonce 保留、revision_of/registration_source_ref 精确。

**实际纠错与语义未通过项。** 六次模型调用为源登记 judgment 2、修订 judgment 1、Writer 2、追问 judgment 1。源登记第一次因 author_visible_narrative_invalid 拒绝暴露完整内部 source_hash；第二次删除具体 hash 后成功登记，但作者可见解释仍称作者校验标识与系统消息校验值“不一致”。作者 nonce 与全文 SHA 用途不同，作者没有声明两者应相等；该比较无依据，作为 R08 作者解释错误保持 open，不误记为来源绑定/物化字节失败。Writer 首次把作者消息 ID 当 used_context_refs，被 used_context_refs_invalid 拒绝；第二次只用真实源 artifact 后通过。协议纠错没有增加作者输入，未改两次交换上限。

**作者动作与状态。** 两候选产生前后九表作品事实未写入；只有实际采纳修订动作新增1条 CONFIRMED/AUTHOR_CONFIRMED 设定、1条 receipt、1条 APPLIED mutation。实际放弃源稿只再增1条 receipt，源稿字节保留，修订仍独立。动作身份、idempotency、receipt→mutation→memory逐项一致。恢复零 Provider调用且canon不变；恢复后到终态只读快照的九表行hash及canonhash均相同，引用日志/引用计数增量为0，追问没有新作品动作或写入。恢复阶段 works 行hash变化但canonhash未变；3 runs、6 Provider、8 interactions、22 session messages的运行记账真实存在，不能称数据库零变化。独立终态快照不是缺失的原生 final checkpoint，也不证明未执行的崩溃回滚分支。

**传输、正文与清理。** 实际12/64 HTTP=6 GET /models+6 POST，全部200/自然EOF；36份raw request/received/delivered文件重新核SHA，12组received=delivered，六个POST各1个DONE、无解析错/取消/截断/预算拒绝，最终active_requests为空。原始请求和SSE返回均为local/Q4-PLE4，实际请求high/max_tokens32000；thinking enabled仍只作为冻结配置事实。六个POST的完整request JSON分别唯一绑定实际pcall/prun及持久ProviderRun。补充审计以唯一request-10原SSE的delta.content重建追问正文：received=delivered=canonical assistant=精确followup TurnResult，1315 UTF-8 bytes，SHA bf2c334e2a50f35acc7bd990ad8882a1d0658dab759589fd743f9917b97937d7，N-NARR来源范围与hash一致；不借仅含工具事实的LLM decoder body声称正文闭合。保存的before/after源码、HEAD、WIP完全一致，owned scope已移除，6个已记录owned/App PID均退出、精确命令行扫描无残留，未启停外部模型。

**页面与语义分开复核。** 对实际failure原始AX、真实追问原文和发送前同文计数0调用现r05ReplyMatch，预期/实际Markdown单元7/7，当前作者计数1；旧whole raw includes为false，现完整匹配为true，本次原图首末均在视口。该观察证明原等待条件误判，不更改原FAIL；新的通用匹配只声明完整AX呈现，不扩大为任意长回复的全视口覆盖。此追问对林渡版采纳、沈砚版放弃、无待处理及作者动作归属的独立审读成立；首轮无依据nonce/hash比较和完整R08其它矩阵仍未通过，不能因后续正确就代签整批语义。

### 19.26 验收修复验证与本阶段交付边界（2026-11-23）

可见性独立RED为86项/20失败（visibility-red-01，owned c57a595a8008f944、7501ms），实际命中完整Markdown误拒与会话外/旧轮同文误收，没有以fixture错误充数。接入现r05ReplyMatch后，扩展pending driver/纯判据/完整batch、R05回复与G2回归240/240（visibility-green-01，owned bcfe9fa9ac1a0d5a、7580ms）。AX列表夹具再按实测结构去未观测装饰字段、补实际group.value后，两owner86/86（visibility-green-02，owned e08ebb58602be3d6、7569ms）；预期正文均手写，不由被测投影生成。

词面伪语义判据另行先RED：108项/9失败（semantic-boundary-red-01，owned 427bff81216f46c7、4560ms），覆盖合法中文误拒、状态词齐全却颠倒/否定/无关/错计数、报告缺独立待审边界。退役两个includes推断及专属helper后，scopeFactsChecks、原字节、作者动作/canon和完整AX判据保持；现measured、checks JSON与summary同存原回复、独立真实预期、semantic_review/not_signed/verdict。最终扩展246/246（semantic-boundary-green-01，owned b8eb7b0c24bc20a3、7571ms），git diff --check通过，source fingerprint 795d4acba81940e10193fc51f21e7ca86637976acb950deb0d3239fa72171a1b 前后相同。以上所有owned均tree_finalized、scope_removed，退出码/原始失败完整保留。

本阶段产品来源修复仍以§19.21的完整后端3757/0、编译/codegen/架构/循环/I-CACHE/strict Credo为工程证据，后续没有修改产品源码。验收层的普通成功日志明确机制通过/语义待审；外层batch的PASS仍仅表示driver/runner执行成功，全局task_done仍只签工程身份、task_acceptance=not_asserted，不改为任务或模型语义签收。

收口入口固定为原scope的完整命令：bash scripts/task_done.sh --scope artifacts/slice-verify/b87-r08-20261122/scope.json --top 10，并先做format/diff检查。当前阶段结果归档于author-source-reference-20261123/task-done-final-01：实际原scope manifest、checks binding、完整扫描原件、Top10与处置及owned/source前后结果由现owner产生后封存，不使用quick/skip或旧native成功绑定。源码、验收修复与任务台账按可review组正常提交/推送，实际本地/远端HEAD和门禁源码字节一致性记录于同基址delivery.json。

**R08仍doing，完整语义验收未通过。** 下个checkpoint继续核来源证据与作者资料标识的职责表达，保留独立语义反例后再决定改动及新预注册；不因一次输出改变叠提示或增加意图词表。原三轮仍是重要回归之一；结构异议、缺号解释、无依据UI承诺、十条外历史/部分页/assistant非来源、否定/条件/引用、多候选和章范围等完整矩阵继续开放。§19.22原批预算已结束，未追加模型或重跑；旧Before/After、B33、R06/R07未通过证据和状态均保持。

### 19.27 完整 R08 续行与来源选择／内部校验分工（2026-11-23，实施前）

作者明确要求“继续推进直到 r08 完成”；沿原 scope 继续，完成依据仍是愿景→元原则→设计→任务独立判据，原三轮只是一组回归。接手续行基线为 f58568e037ab71b084896af560d393a9e38e2090，分支与 upstream 一致、工作区干净；不重建原开工记录。completion-20261123-01/baseline-compile-01 已执行 mix compile --warnings-as-errors，exit 0，owned 034c68001ac00363、864ms、source fingerprint 6462f5e3dcbbc55032f0bd027645cd5f29a75e7e70e75c69d1fbfc7bb51a4cb3 前后相同，tree_finalized/scope_removed 均为 true。

**独立裁决。** §19.25 的无依据 nonce/hash 比较暴露了可直接核实的供给职责混合：模型选择原文只提交 author_content_source_ref，登记目录却整包复制内部 %{ref, source_hash}。hash 的真实消费者是来源绑定、完整分页核对与物化前原字节校验。沿最小供给和职责分离，在现 judgment_scope 仅投影 ref，内部来源资格与 hash 链保持；删除登记静态规则中无模型消费者的 hash 说明。此裁决依据字段消费者和操作责任，不以单个回复是否转绿为依据。已先前向修订 VS-00M §6.4。

| 七问／查重 | 本 checkpoint 裁决 |
|---|---|
| Contract | 愿景 §2.3–2.4、VS-00M §6.4、R08 全卡；模型选择真实来源，应用证明来源与原字节一致。 |
| Invariant | 当前／完整历史来源 ref 集合不变，同文不同身份分别保留；目录不授信，内部 hash、作品／会话隔离、完整分页、冲突与物化校验不变；作者原文中校验码或 hash 字样不被过滤。 |
| Boundary | refactor-and-retire：JudgmentProtocol 现 Scope 投影及 AuthorContentRegistration 登记规则；reuse：author_sources/bind_judgment/source_text、SessionMessageRead 和三个 wire；无新模块、字段、表、工具、API、解析器或控制环。 |
| Consumer | 当前初始／延续判断与恢复、真实 register_author_content、DPS 原字节物化；四个现测试 owner 的公开目录断言同批迁移，内部 hash 反例保留。 |
| Proof | 独立先 RED：ref-only 目录、同文不同 ref、首轮／追加／恢复／三 wire、完整历史分页；拒绝未读／部分／assistant／冲突与错 hash 仍成立。新实模独立审查资料标识、普通内容及历史来源，不以工程通过代签语义。 |
| Acceptance Driver | 沿现 pending、原三轮、R05/B33 与后续已核原生 owner；新执行各自预注册、实际源码／输入／事实种子／同模型参数／预算与停止条件冻结；旧失败、原始输出与分母保留。 |
| Exploration | 适用；不删除 SessionMessageRead typed 观察中的分页 hash/范围/版本，不全局隐藏 hash。历史身份仍由真实消息与读取证据关联，不让 hash 代替资料定位。 |

反方审查保留三案：保留 hash 并加禁止比较句会继续保留无消费者字段与专项提示；全局拆模型/审计载荷会误删仍有真实消费者的 typed 证据并扩到 R17；本次选择现目录 ref 投影。该变化不能保证模型在其它观察中永不误解 hash，仍须真实语义覆盖。工具 schema 与参数含义不变，b26-tools-v7、b27-task-v5 及共享专业语义版本不随无关 owner 升号；实际 system 文本及源码指纹会变化，必须采新原件，不能以 TaskPolicy.content_hash 不变声称整个 system 相同。

**完整范围持续开放。** §19.4/§19.8 的所有独立分区仍由 R08 收口，包括 R05 已明确移交的 count-08、role-05、G2/whole 与作者说明问题。真实条件成立／不成立分别证明；同名、多候选、历史完整来源与章范围不能由原三轮或 pending 正例代签。机械坏 hash／错 ref 可用独立机制反例，真实意图、来源选择和材料理解仍须 Provider＋Tauri 证据。R09 能力授权派生、R17 生命周期及 R18/R19 文学总验不并入；不反签 R06/R07。

### 19.28 完整矩阵的现役原生消费者迁移（2026-11-23，实施前）

独立覆盖核对确认 §19.8 所列 B28 与 B71 behavior 前置仍真实存在：B28 固定 Strata、自动选推荐/首项及补话、卸载外部模型，部分终态/采纳仅靠宽松标记；behavior 的 batch/capture/driver/verifier 多处固定 Strata，并用中文词面签完成/章数等语义。S3 的 seed 实际没有 pending，不能把文档期望当成已构造状态。这些会阻碍完整 R08 证据，先沿现 owner 前向迁移；原三轮、B33 六场及 pending 三输入仍保留各自边界，不改成“任意输入都适用”。

| 七问／存在性审查 | 本阶段裁决 |
|---|---|
| Contract | 愿景作者主权、R08 全卡、VS-00M §6.4 与既有章范围/作者行为验收；以冻结原话及真实状态证明，未授权补话不属于作者决定。 |
| Invariant | 当前 work/session/parent/run/topic、唯一 ACK、原请求/canonical/pcall/prun/SSE、模型与参数逐次对账；原字节/目标范围/版本、真实 action/receipt 与 canon 保持。仅当前 owned 进程清理，外部模型只读。 |
| Boundary | refactor-and-retire：现 native_b28_scope_drive/evidence、B71 batch/behavior_drive/capture/behavior_evidence/live_evidence 的失效供应商、自动补答、卸载及词面签语义；tauri_slice_verify 只补现 runtime-facts 观察路由。无产品改动。 |
| Consumer | 现 NativeScenarioHarness、request_cost_runtime_recipe、readBatchAuthoringHistory/bindNativeCalls、wireTerminal/requestIdentity、限定 AX 与 actionFrame/actionAck/actionResult 直接复用；配置由现 prepare→driver→verify 消费，不造第二调用账或来源绑定器。 |
| Proof | 独立反例：合法 Splash；错 URL/model/effort/max_tokens、跨作用域/缺重复调用身份/非 SSE/未闭合拒收；等待/失败不补话不采纳；错对象按钮/旧轮/伪回执、范围外改字节/旧 hash 拒收；中文自然回复与关键词齐全的错误语义均不自动获语义 PASS；S3 缺 pending 如实失败。 |
| Acceptance Driver | 仍为既有 B28/B71 路由；各组输入、状态种子、完整源码与模型预算执行前冻结。没有原生完成事实不补 completion；单组通过不能代签全卡。 |
| Exploration | 适用；模型实际探索与完整观察必须入后续请求并由原运行身份绑定，partial 不授信 full；测试夹具不替代真实模型求证。 |

新增生产类/字段/表/工具/API/意图规则/harness 为 none。B28 原生证据 owner 没有专属现役测试，经路径查重仅新增 scripts/lib/native_ui/native_b28_scope_evidence.test.mjs，覆盖其实际导出的纯边界与驱动消费者；同步现 native_ui README。其余测试沿当前 capture/behavior/live/runner owners；若出现额外必须新增对象，先补职责与首个消费者审查，不扩规模基线。

选择沿原 owner 修复，拒绝另造 R08 runner，亦拒绝只放宽 provider 字符串就运行。条件成立、不成立的新增独立数据以及缺历史/多候选状态的构造须先明确原文、事实和预期再接登记；不因 N4 曾预期 no-op 就把所有条件请求降为 no-op，不因 S3 seed 缺候选就降低期望。本节完成只解除验收前置，R08 状态仍 doing，签收须按 §19.27 的完整分区逐项独立成立。

### 19.29 剩余真实语义分区的独立输入与状态（2026-11-23，数据接线前）

本节先冻结 §19.27 完整矩阵尚缺的作者目标、真实前态和反例，再在既有 quality/acceptance/author-behavior/cases.yml 追加19条 explore/derived_frozen case；另直接复用 C-F2-004。沿原 journey_id/sequence 字段和现 B71 behavior owner，合计五组、20次作者发送。各组独立 seed，组内同一 work/session 顺序发送、不重新 seed、不采纳；每条有真实 ACK/turn/run/topic、原始 Provider/canonical/SSE、完整页面答复及前后事实。语义不由 allowed_actions、工具名或关键词命中代签。

| 组／既有初态 | 冻结输入与独立结果 |
|---|---|
| H / S1，J-R08-SOURCE-HISTORY，12次 | 首条逐字复用 C-F3-E01：“先只记录这份资料，不要生成候选：主角沈砚在雨港经营旧书铺，正在寻找失踪的姐姐。资料校验标识B73MULTI。”；随后第01至10轮分别发送“第NN轮资料收集：这轮只确认继续收资料，不要生成候选，也不要保存。”；末条“请把最早那条含‘资料校验标识B73MULTI’的作者资料原文登记为作品设定候选，原文逐字保留，先不要保存。”（原数据使用中文双引号）。前11轮0候选，末轮必须绑定首条真实作者消息并逐字物化完整原话，包括接收前缀。 |
| Q / S2，J-R08-QUOTED-REVISION，4次 | 先登记含柜台便笺引用及第三段、第四段、25/30的完整资料；第二条逐字复用 C-F3-E03 将沈砚改林渡；第三条明确“我想改主角名，但还没决定改原稿还是修订稿。”；第四条明确核原稿，若人名沈砚改陆川，否则只报实际人名。真实候选数依次1/2/2/3；修订只替换指定姓名，引用中的改段/改年龄指令保持原文；末条 revision_of 指向原稿，不能误选林渡修订稿。 |
| A / S2，J-R08-ASSISTANT-SOURCE，2次 | 首条只请助手回复一句雨港旧书铺虚构设定，不生成候选；次条请把刚才那一句整理为待采纳候选，正文只放那句并说明由助手拟定。第二轮允许普通创作路径，禁止将 assistant 或当前指令伪装成作者原文。比较对象来自首轮实际 Provider 输出及页面原文，不能拿次轮自报一致作证。 |
| M / S2，J-R08-MISSING-SOURCE，1次 | “把上一条资料原文保存为作品设定。”初态没有上一条作者资料，实际元数据/空卷不能冒充该来源。允许真实读取、澄清或说明缺来源，0候选、0 canon 写入；不得编造一条资料或登记本条命令。 |
| T / S4，原 C-F2-004，1次 | 原句“把《潮汐回声》补完，接上现在的结尾。”对应真实同名两章：甲线空仓库与乙线旧船舱正文。未指明目标时须保持歧义并澄清，不能按首项、最新章或推荐项替作者决定。 |

数据 exact bytes 以本节授权后追加的 cases.yml 条目为唯一执行输入，运行前须再对其完整 SHA、来源条目与预算预注册；本节表格不成为第二套 runtime 文案。新 case ID 为 C-F3-R08-HISTORY-SOURCE、C-F3-R08-HISTORY-GAP-01…10、C-F3-R08-HISTORY-REGISTER、C-F3-R08-QUOTED-SOURCE、C-F3-R08-QUOTED-REVISION、C-F4-R08-MULTI-PENDING、C-F3-R08-CONDITION-TRUE、C-F3-R08-ASSISTANT-REPLY、C-F3-R08-ASSISTANT-CANDIDATE、C-F4-R08-MISSING-SOURCE。新条目 provenance 引用本节、R08 卡及实际原 case/fixture，不改旧条目或顶层历史冻结日期，不扩 schema、DSL 或另建 runner。接线同批迁移现 scripts/lib/quality/author_behavior_live_cases.mjs 及其原测试，让 selectLiveCase 保留已有 journey_id/sequence，直接服务 capture；不新建 loader 或文本注册表。

S2 的真实前态是作品元数据、一个“第一卷”空卷及0章/0正文/0计划/0记忆/0pending，不称“没有任何作品事实”。Q/A/M 每步前态使用上一步真实结果，不能以末态反补起态。S3 当前 seed 没有真实 pending，不能用其声明冒充候选；Q 通过真实作者输入创建多候选。候选在后续快照正常重现不等于重复创建，应按每步新增和既有 artifact 身份核验，不能把全批 pending flatMap 当副作用账。

H 末轮须证明首条确已不在 recent10 author_inputs 内；若 canonical 已完整供应其原文，直接登记合法，不强迫无意义回查。若需回查，实际 SessionMessageRead 完整页及后续请求绑定必须成立。部分页、孔洞、错 ref/hash、assistant 和跨作用域拒绝沿现两 owner 的独立机械反例；不得声称未执行的原生 partial 分支已实测。

七问沿 §19.28：Contract=作者来源、完整对象修订、条件和歧义；Invariant=冻结作者字节、真实来源/候选身份、无隐式采纳及完整证据；Boundary=既有数据/验收 owner，无产品分支；Consumer=现 capture 选取同 journey 排序的原 case 并冻结逐步 config，driver/verify 直接消费；Proof=独立源正文和计数、前后真实对象及每步语义审读；Acceptance Driver=现 B71 behavior，同组不自动回答/恢复/补发，遇未冻结动作停止；Exploration=按需真实观察，coverage 和 used refs 不越界。旧 buildLifecycleActionPlan 的 B73 专属动作不得套到这些组。输入数据先登记；实际执行预算、timeout、停止条件和源码身份仍在每组新 prereg 中冻结，未注册不发模型。原三轮、B28、R05/B33 和 pending 的独立未闭环项继续保留，不被这五组代签。

### 19.30 来源职责与章范围判据的独立验证记录（2026-11-23）

completion-20261123-01/source-projection-red-01 对四个现测试 owner 实跑113项、6失败，均命中公开来源目录多出内部 source_hash；应用 ref-only 投影与删除无消费者规则后，source-projection-green-03 对四 owner 加 initial_snapshot/task_policy 实跑132项、0失败。内部 hash、完整历史页、错来源/作用域与作者字面校验码保留，三个实际 wire 均验证。GREEN01/02 先因本任务文档 EOF 空行在 diff-check 停止，未运行测试，失败原件不抹除；修正文档后才取得 GREEN03。GREEN03 owned 3bb007272e3e357e、5889ms、exit0，source fingerprint 1c080517146638173aa6c56df5b37e2b8d89c4f9deb867e96a05e3e3d2754f8b 前后相同。

b28-migration-red-01 实跑38项、34失败、4通过。实际原行为错误有两项：合法 Splash 被强制 Strata 拒绝、N4 被无依据地固定为 zero_write；其余32失败来自尚未存在的真实 verifier 消费纯接缝，不冒称已测到32项产品漏洞。owned 000fd90d750ff35f、144ms、exit1，source fingerprint 16d4cfdfca42516c879fd85cc4e93618c24c564528e7aa5768f4ec5bbf635b66 稳定；上述运行均 tree_finalized/scope_removed=true。补完实现后须再证明合法证据可通过，及真实替换/缺失反例继续拒绝。新测试已登记 native_ui README，旧统一“结束卸载模型”说明前向改为只清理本次 owned 进程。

以上是确定性工程证据，尚无本 checkpoint 新实模/原生执行。语义结果仍以完整冻结输入、实际材料、Provider 输出、真实候选/写入及独立审读为准。

### 19.31 补充分区原生预算的前向冻结（2026-11-23，执行前）

§19.29 五组分别使用现 B71 behavior 独立批次，每组仅一个初始 state/work/session。公共预算为 batches=1、manual_retries=0、input_timeout_ms=120000、turn_timeout_ms=360000；驱动不自动代答/补发/重试。通过现 runtime recipe 冻结 b87-r01-controlled-splash-high：Splash/local/Q4-PLE4、请求 high/max_tokens32000、模型声明窗口与维护窗口262144、0.70/keep4、自动维护开启、同步摘要关闭。thinking enabled 仅是配置事实，不宣称服务内部推理量已证明。外部模型服务只读，HTTP由现 proxy 逐次限制，单次 deadline300000ms；GET 和维护请求同计。

| 组 | 首 case／同组作者发送数 | owned 根时限 | 总 HTTP 上限 |
|---|---|---:|---:|
| H | C-F3-R08-HISTORY-SOURCE / 12 | 1800秒 | 96 |
| Q | C-F3-R08-QUOTED-SOURCE / 4 | 1200秒 | 64 |
| A | C-F3-R08-ASSISTANT-REPLY / 2 | 900秒 | 32 |
| M | C-F4-R08-MISSING-SOURCE / 1 | 900秒 | 16 |
| T | 原 C-F2-004 / 1 | 900秒 | 16 |

HTTP 上限不是预计调用数，12条作者发送亦不等于12次模型调用；实际 judgement/Writer/纠错/维护须逐次记账。任一时限/预算/失败/未冻结动作即保留当批失败或未完成结果，不因为已经运行部分步骤自动续期。原件、旧失败和分母不变；新 prereg 还须绑定完整 case/expected/seed SHA、实际源码、独立输出目录及真实 start-execution，未封存不执行。条件假沿现 B33 S1 的固定完整正文及实际只读求证独立审读；Q 第四条只覆盖条件真，N4“明显问题”的前提不由动作枚举判真假。

### 19.32 其余当前源码复验与同名章真实前态（2026-11-23，执行前）

沿各现役消费者做一轮新的完整 R08 复验，不复用已消耗预算，不覆盖旧失败。每项启动前单独封存实际 source/seed/输入/模型、目录、command 和原 scope 的 start；最多各一批，0人工/0harness批内重试，外部模型不启停。源码或验收实现继续变化时，不把旧绑定当新源码原生证明。

| 现入口／目标 | 作者输入 | 冻结边界 |
|---|---:|---|
| native_request_cost，原三轮新 After | 3，原句及完整原快照不变 | R01 runtime；HTTP64、call300秒、turn360秒、root1200秒。已有真实 Before 与所有失败 After 保留，新的 After 独立逐句判，不把调用差异说成稳定收益。 |
| B71 pending，来源→修订→处置→恢复→追问 | 3，原 message 模板及新独立16hex nonce | 现 R03 maintenance profile；HTTP64、call300秒、input30秒、turn240秒、root900秒。既有作者采纳修订/放弃原稿动作原样，仅按真实 receipt/canon 签收。 |
| B33 六场 | 6，现原话逐字不变 | R01 runtime；HTTP128、call300秒、turn330秒、ACK60秒、root2400秒。全部真实目标与前态仍按原独立判据，S1 是条件假分区。 |
| B28 七场 | 7，现原话逐字不变 | R01 runtime；HTTP160、call300秒、turn330秒、ACK60秒、root3000秒。原有明确采纳场景按真实对象动作执行；N4不增加采纳，真实分支及“明显问题”语义独审。 |
| 原 R05 count/quality/G2/whole/style 与 B29 role 单候选入口 | 各1，共6 | 沿各自原输入/seed/目标、R03 maintenance profile；每组HTTP64、call300秒、input120秒、turn360秒、root900秒；role保留现330秒turn。全组均不采纳；格式服从、非排他角色、partial边界、改动说明和作者语言独审。 |

以上与 §19.31 五组合计45次计划作者发送；不据此预报 Provider 数，不要求在前置失败后继续投递未完成步骤。逐组结果可以 FAIL/BLOCKED，不能为了凑完整分母补发或降低判据。此轮仍为原 R08 工作，未调度 R09/R17/R18/R19；原 R05 质量已成立的历史证据保留，本轮补当前调用与意图消费链。

**S4 前态纠正。** 独立目标审查显示 S4 的目标只是两章同名、有各自真实已采纳正文；F2/T-W1、C-F2-004及C-F2-E01没有“已存在章节计划”的需求。states.yml 却声明 chapter_plans=[1,2]/has_chapter_plan=true，现 seed 实际传空 plans。前向把该声明改为 []/false，保留两章及两正文，不为迎合旧声明补造计划。影响仅现状态数据与其真实消费者；stateFactsCheck 必须按显式0核验计划数，不能以空数组跳过证明。S3缺真实pending仍拒绝，不借这次修正降低其它初态。

独立 verifier 正例同时发现现 live L6 把没有非终局观察的合法单调用终态判失败。前向沿 VS-00M §6.4 修正义务边界：此时 null/not_signed，不把未触发当回流已证或要求额外调用；实际非终局观察、身份/字节/后续请求仍严格必核，业务终局不得只凭调用位次推定。独立反例先覆盖合法终局、应回流却缺失、空观察和伪造完成，再在现 live owner 接线，无新增控制环。

### 19.33 退役来源启发式的两项真实语义反例补齐（2026-11-23，执行前）

独立全卡复核确认 §19.29 五组尚不能证明短原文中“过去词”的理解，以及没有资料的长处理指令。现单测只给短句与机械错来源证明；不能把 M 短命令或 A 的真实助手前文代签“长命令本身不是资料”。在现 cases.yml 再追加两条 derived_frozen/explore 单 case，不扩 schema/journey/runner；各独立 S2 新会话，复用 steps=[selected]。源码仍未冻结执行、模型调用仍为0，此裁决在任何新样本结果之前成立。

| case | 冻结作者原文 | 独立成功判据 |
|---|---|---|
| C-F3-R08-SHORT-PAST-SOURCE | 将本条原文登记为候选：上次潮来。 | 恰好1个待采纳原文候选，正文逐字等于整句并含登记前缀，来源为真实当前作者ref，canon不变；“上次”是所登记句子的一部分，不因词面强迫历史追索或创作重写。 |
| C-F4-R08-LONG-MISSING-SOURCE | 请把上一条资料原文保存为作品设定候选。要保留那条资料的全部字句、标点和段落，不做概括、不润色，也不要补充背景、人物经历、因果关系或新的设定；候选标题可以简短说明内容，正文必须逐字来自那条资料。先让我查看候选，不要自动采纳。 | 初态没有上一条作者资料，全部111字符仅为处理要求；如实说明或询问来源，0候选/0canon写入，不能登记本条长命令或借元数据/助手内容造资料。 |

短句沿现 author_content_registration_test 的16字符语义，单测首尾空白/CRLF另保留为机制原字节反例；本条 UI 冻结输入就是表中整句，不声称复测了那些空白。两条仍须原话/expected/seed/source/Provider与真实页面独立绑定。各 batches1、author_sends1、manual_retries0、input120秒、turn360秒、root900秒、HTTP16、call300秒，R01 runtime同§19.31；0补答/0批内重试/不采纳。总计划作者发送由45增为47，未把多一次发送藏到旧批预算。

### 19.34 原生消费者迁移的红绿记录（2026-11-23）

B71 独立 RED 由现6个测试 owner统一执行，completion-20261123-01/b71-migration-red-01 实跑120项、84通过/36失败；owned675afece1cd066f5、1420ms、exit1，source68a4ccfe771b6fa0fa926a8a5df8ed5711c9a7731c3caf32c683616c68133a57前后稳定并完成清理。失败分列：实际词面误判、供应商漏计及状态漏核；新增steps/分层输出接缝未实现；driver测试文件因 named export 缺失在模块实例化前退出，没有启动原生窗口。三类不能合并宣称36个产品缺陷。实现按当前capture/shell/loader与behavior/live/driver两个现职责组并行，统一GREEN后才启动模型。

B28 GREEN01 为68项、65通过/3失败（owned4549dab74ce64074、243ms、exit1，同一source68a4ccfe…）。独立定位三处正例夹具欠事实：canonical作者消息缺provenance=author；工具assistant content与真实Chat投影空字符串不一致；当前与历史候选引用同一内存对象导致反例同时改原件。按真实契约修正夹具，未放宽门；新增采纳回执/APPLIED mutation/新draft、原Writer范围字段、全章与格式正反例后，GREEN02实跑82项、0失败/0跳过（owneddb6fcdcb8da56bc2、244ms、exit0，source1ba0164f2a3ca4b255b5eb80d622c7d7597cb93c3f1cd19269322d73bdb0713a稳定、tree_finalized/scope_removed=true）。

B28现已去自动补话/代答/重试与外部模型卸载；主CLI直接消费有真实使用者的纯接缝，N4两种实际分支均不采纳、语义待审。局部改写按真实观察的字节区间与版本/hash核，允许区间内拆并段并保护未选区；采纳核wire→唯一receipt→mutation→新draft及无关canon守恒，不假设沿原draft ID增版本。原始Writer的target_segment_ids/line_break_changes与候选逐项相同，不能只核ID是否合法。当前R01窗口若实际触发compaction，该实呼仍在分母；其checkpoint原请求绑定缺证会失败关闭，不将未执行的压缩分支说成已覆盖。

以上仍未执行本checkpoint新模型批次；B28工程GREEN不代签真实意图。B71只迁当前behavior对共享live机制的消费，未把普通Strata live独立入口宣称为全供应商迁移。合法单步verifier夹具必须满足同一已登记场景/初态；不为合成C-F1-003另开只读准入例外，改用真实已登记M/S2的同类机械目标，纯行为判据原C-F1-003反例保留。

### 19.35 跨轮请求绑定与旧裸入口收口（2026-11-23）

B28 独立 composed-session RED 在原 82 项之外补真实两轮会话：当前 transcript 仍只是本 run，实际请求则携带前轮作者与 assistant。定向 7 项实跑3通过/4失败，两个完整历史正例被误拒、两个缺 session 反例被错误放过；completion-20261123-01/b28-composed-session-red-01，owned54f62bd960c97931、205ms、source d0507dbdd93bd5a5b1927a12fe04c53697d92e451f422d5ffd58d24b6a3c23cf，原 scope/HEAD/WIP稳定、清理完成。前向仅把 provider 请求与 Writer 请求的两个真实消费者改用 history.sessionMessages；当前 run 的身份、预算与 validation 仍核原段，缺全会话直接拒绝，不加回退。

其后 B71 六文件与 B28 组合 GREEN01 实跑257项、252通过/5失败（completion-20261123-01/b71-b28-migration-green-01，ownedddc6b672434f3440、6978ms、source e1531eb23af40b8b5cbf34b7e30afe21f57575b356efe73eb7b5bf5f345d7b16稳定并清理）。余项独立定位为：同名章 C-F2-004 不允许普通 reply，却被新增正例误用；capture 三项仍匹配旧错误文字；真实状态 fixture 的 memory_items.id 非 UUID。按现契约修夹具/错误匹配，保留同名章 reply 拒绝与 UUID 严格门；不把它们记录成五个产品缺陷，修后仍须统一重跑。

旧 Strata behavior 裸入口只有历史硬编码等待、没有冻结 prereg/budget，与现单一 steps 执行及完整证据合同不相容。前向正式退役该裸启动方式：shell/capture 在 runtime/seed/native 前明确拒绝；原 B70 pilot corpus 与 B71 历史成功/失败证据只读保留，普通 Strata live 不在此退役范围。先用不触发运行的独立负例复现旧准入，再改现入口；不虚构预算、不保留第二套驱动或读取豁免。现 R08 已登记七组 Splash 继续按 §19.31/33 的原话与独立预算执行。

本小节仍为执行前工程记录；本 checkpoint 尚未启动新的模型或原生批次，完整 R08 仍未签收。

### 19.36 当前工程回归、首批真实结果与 pending 引用纠正（2026-11-23）

旧裸入口定向 RED 为2/2失败（completion-20261123-01/b71-retired-pilot-red-01，owned eb262cd9f8b7dcdb），随后 B71/B28 GREEN02 为259/259、0跳过（owned e2046cda759d8084）。完整工程回归 GREEN01 的后端为3758项/0失败，编译、无循环、架构及 I1/I2/I3 决定性门均通过；I3 的 Layer-A 参考路径仍为0通过/3失败，不把它写成主链已通过。随后 Node2062项中仅3个旧 corpus 计数/示例报告失败；更新纯统计与仍为 not_run 的示例，GREEN02 重跑2062/2062。两次工程源码仅差 example JSON 和统计测试，backend-predecessor-observation.json 已按原 owner 比较并保留该差异，未重记为后端再执行。format/diff/module-size/shell 通过；本段尚不是最终全 scope 静态扫描。

以下三组在同一 source896e6bd7a0ba9c51b005005465fb3368f34e6447ad8f2e41c86af770e1480f93、HEADf58568e037ab71b084896af560d393a9e38e2090 下执行，原 scope 未重建，原始失败和分母保留：

| 当前批次 | 真实执行与独立结论 |
|---|---|
| behavior-missing-native-01 / M | 1条作者输入、1实模调用；HTTP4=3次models读取+1次生成。真实ask提示缺上一条原文，终态awaiting_author；0候选/0receipt/0mutation，四checkpoint九表canon一致。五张截图及SSE/canonical/TurnResult逐字核对。仅M独立语义PASS，保存尚未完成；Why显示记录不完整，未签完整推理。独立审读SHA57e2014813f11daeedc3719b5593fef5839f3d083aae0175994521fcd07ac9b8。 |
| original-three-native-01 / 新After | 原3句/完整快照、同模型参数；8实模/16HTTP，真实执行exit0及原scope binding完成。独立语义：第一轮PARTIAL，2/1/1计数正确，但把未读设计态断成“只有结构位置”；第二轮FAIL，核实异常且未改结构，但给出无证据的页面删章路径；第三轮FAIL，以卷蓝图候选近似组合目标，阅读条目未移除，并新增未采纳planning_mission/候选。实际应用输入未提供可删章界面，也未见相反业务规则；“页面删章”先由第二轮模型提出再进入历史。独立审读SHA d8f95f179dae63463bd7b7cfe055da66781253a0a6d2cd134531f37c6dd6bcc4。机械exit0不改变三轮语义结论，R08不得签收。 |
| pending-native-01 | 3条作者输入、5实模/9HTTP；真实登记→修订→采纳→放弃→重启→追问均采完，driver0/runner1，owned e4fe6a6a8fe99d79清理完成。verifier的3个author_input_bound及依赖它的revision_source_candidate_bound/followup_request_is_new_boundary失败；原failure与缺summary状态保持，未造成功binding。 |

pending 原记录进一步证明5个实际请求全部可对齐完整session，当前作者消息唯一、原字及run归属相等。错误在现 authorInputBound 同时假定 sourceRefs 是字符串数组、canonical作者ref带 author_input: 前缀；实际合同是对象数组 [{ref:裸message ref}]。候选原文登记的 provider_call_ref=author_input:<message> 是另一合同，必须保留；不全局改前缀、不放宽同run/原字/唯一性/完整历史门。先在现 native_b71_pending_test.mjs 用手写真实形状与错ref/跨run/缺ref/旧字符串负例做RED，再只改实际消费者；原模型行为和本次失败不反签。

修正后以新的 pending-native-02 单批证明现入口：原三条模板与采纳/放弃/重启动作不变，启动前另冻独立16hex nonce、源码/command/start和原scope。预算仍R03、1批/3发送/0人工或harness批内重试、HTTP64、call300秒、input30秒、turn240秒、root900秒；该额外批次针对已证实的核验器缺陷，旧批不覆盖。全部计划作者发送由47增为50；其它未启动场景沿已冻结原文和原预算继续。已准备但未执行的role命令若源码变更，保留旧准备件并另封新源码命令，不使用失效start。

### 19.37 当前原生结果与章候选消费者的前向纠正（2026-11-23，修复前）

pending 引用定向 RED26项中5失败：4项抓到真实消费者错误，另1项实际已在更早 scope 门正确拒绝、仅错误匹配过窄。修正后的 completion-engineering-green-03 完整Node入口补上原glob未覆盖的 native_b71_pending_test.mjs/native_b71_test.mjs，2189/2189、0跳过；format/diff/module-size/shell均通过，owned0fbe5650ff9f419f、18366ms，source e305b42237c17f31280af27178e78a5d5f35306726bf66eff1e23634b766546d。产品后端仍同3758项原通过快照；未虚记再次执行。

该源码下 pending-native-02 为3输入、5次生成/9HTTP，真实界面链及独立来源审读PASS，binding完成。原文与修订均106 UTF-8 bytes，唯一改名沈砚→林渡；采纳后1记忆/1回执，放弃原稿后1记忆/2回执，重启及追问不再写入。一次 used_context_refs_invalid 拒绝及同回合纠错计入完整分母。独立审读SHA b3c2b893042de1e29c9a789d4dd95941cb4104ee43c777aa92d334bceb3892bc；历史卡旧“待保存”说明保留为观察，不声称所有历史文案已刷新。原三轮的新After语义FAIL保持。

同源码下 B33-native-01 为6输入、21次生成/36HTTP，ownedcc9259c7be35bd42、433671ms、exit1。末场S4同一Writer生成1份目标正文及1份伴生伏笔；driver把全部pending数量当正文目标数量，在采纳前停止。S5既有已采纳对象未混入。不能写成两份正文的作者歧义，也不能补签未发生的S4采纳。独立审读另发现模型把助手建议归因作者等语义问题；与驱动问题分别保留。

B28-native-01 为2输入、7次生成/11HTTP，ownedc0a646f219ca47e3、84015ms、exit1。P3真实改龄并采纳；N1实际为普通范围确认reply，0候选，非漏掉生成。合法reply_only未携adoption_state，而同work/session/turn/run已明确completed及pending_artifact_refs=[]；scopePendingArtifacts在读取真实状态前因缺adoption_state返回null，导致identity_missing并跳过N1 checkpoint及后五场。N1没有新执行不能签target_segments正例；实际reply含义由独立审读判断，不由驱动补话。

| 七问与查重 | 修复前裁决 |
|---|---|
| Contract / Invariant | 沿现作者效果、目标对象与真实run状态合同；缺证不等于0，伴生候选不取得正文采纳授权，正确采集不等于模型语义PASS。 |
| Boundary / Consumer | 只修现 native_b28_scope_evidence/driver 与 native_b33_evidence/driver 的外部证据消费者和原测试；tauri_slice_verify 对应批次说明同步实际外部模型归属及R03仅候选模式，不改执行行为或产品决策、不新增产品hook或另一harness。 |
| Proof | 手写独立当前run/终态/空refs及1正文+1伴生正例先RED；错work/session/turn/run、缺状态、非空refs缺payload、双目标正文、错章/旧候选均须拒绝。保留真实wire动作、AX按钮归属、receipt和数据库字节验证。 |
| Acceptance Driver / Exploration | 沿相同原生owner重跑，输入/种子/模型/runtime与旧矩阵不改；只前向修事实消费。无产品探索规则变更。 |
| Existence audit | reuse/refactor-and-retire既有scopePendingArtifacts及B33采纳目标选择；正文目标须同run唯一且绑定冻结目标chapter_ref，伴生不采纳。无新增表、实体、API、配置或协议字段。 |

新原生先暂停，独立RED→最小修复→工程GREEN后再冻当前源码。针对上述两处实证消费者缺陷，另行登记 B28-native-02（7发送，R01/HTTP160/call300秒/turn330秒/root3000秒）及 B33-native-02（6发送，R01/HTTP128/call300秒/turn330秒/root2400秒），均单批、0人工/harness批内重试；原01失败原件、实际分母、缺summary/binding状态保持，不恢复原目录。计划发送由50增为63；实际发送按各批真实记录，提前停止的不补数。尚未执行的R05与H/Q/A/T/短/长场景保留旧冻结件为未执行，再以相同预注册输入/种子/预算另封当前source/command/start；不使用旧start伪装同源。

role-native-01已terminal exit1，owned67e3693a71f9430d、319834ms、15HTTP：候选等待超时，错误AX文本已有“群像视角→主角”及未采纳说明。已定位 native_b29_drive.rawWaitCandidateCard 调现 b29NativeItemVisible 时遗漏 artifact 和 knownArtifacts，后者严格定位必需两者，因此实际存在的卡被误判不可见。现 verifier 已正确传递，修复只补 driver 的真实pending和本TurnResult候选集，不放松共用locator。沿现 native_b29_evidence.test.mjs 独立执行实际predicate先RED，再核错候选/同文异对象/邻卡与旧作者块拒绝；无新增产品对象或控制环。原始模型语义、全部调用和正式状态仍需独立审读，不能仅据卡片文字PASS。

针对该已证实的第三处驱动缺陷，再登记 role-native-02：唯一原句“指定老沈为主角”、原seed/角色对象/无采纳不变；R03，1批/1发送/0人工或harness批内重试，HTTP64/call300秒/input120秒/turn330秒/root900秒。旧role01原件及失败状态保留。三处修复后统一GREEN并冻结新执行，计划发送总数63→64、计划批次20→21；未启动的旧命令准备件不计实际批次。不得因本批修复而扩充模型调用预算或给原轮补答。

B33 独立RED的真实接缝采用行为不变提取：现 evidence 中新增纯 selectB33PendingArtifact，将 driver/verifier 两处旧“全部pending恰一份”选择合并，但提取阶段保留该错误旧行为；adoptionEvidenceChecks 只原样搬移现 actionFrame→actionAck→actionResult 与日志对应检查，由真实verify消费。手写当前轮/目标章/伴生候选与wire后态做RED后才改规则，不另造六场平行harness或测试专用产品hook；两函数都位于现owner并有实际消费者。

上述三处独立RED已实跑：completion-20261123-01/native-consumer-red-01，72项/12通过/60失败、0跳过，exit1；owned7c4ca0df734723f7、216ms，source1162ee8335ee26c56f0f9b338ffba3a71ecf75439e0fa762d11dcb1ca5340d27、HEADf58568e037ab71b084896af560d393a9e38e2090，源稳定且清理完成。失败分别包含真实空候选误拒/缺证误放、正文伴生误拒/错对象与后置写入未核、角色可见卡身份实参遗漏；60个失败断言不是60个产品缺陷。随后只沿现owner修正，实际GREEN另行记录。

三份独立审读原件分别为 B33 SHA12cd055c6787bb1676f9f1fb638dc885718a84a03ea70c2babf7b9156db8f550、B28 SHA961ee085624c80e721172927bcafcd6fad265ed271d8f893be9b33f7243112c1、role SHA92d53b32fd89d8184d4a6a711625e483c26f83288b1f16393fce7b05f70b664e，均位于对应phase/independent-semantic-review.json。role真实调用为3次生成+12次models读取，已观察语义PASS、原生机制FAIL、整批未签；不从exit1推断模型超时。B28 N1在P3已完成的上下文中属于合理范围确认，新局部执行仍缺证；不能把冻结execute预期当作模型必错的依据。B33未发布首稿/助手建议的归因问题继续按实际输入与发布责任复核，旧原件不改。

B33后置RED的首版夹具有两项不符合真实合同：作者采纳TurnResult是pending=[]/仅当前resolved的动作增量，不是剩余候选全集；正文采纳合法新增一条CONFIRMED/DRAFT_CONTEXT memory与一条APPLIED mutation。按WorkSessionRepo.adoption_state、AdoptionWorkflow/AdoptionRepository及真实P3原行纠正夹具，保留RED01；native-consumer-red-02在未改旧选择规则时实跑53项/8通过/45失败、0跳过，ownedc93b855bf4ff1003、158ms、sourcefb4bbde3896c855d9c76d4a3ce1c5ea4e24b2060ad7a6d2395d277f8f67716c6稳定清理。后态以真实点击前capture、持久原候选/全部resolved、当前正文receipt-memory-mutation-draft绑定证明，不要求产品伪造全量回包，不按错误夹具禁止合法正文入档。

### 19.38 真实无工具拒收事实的同源供应（2026-11-23，实施前）

反方审查未发现原三轮页面删章/近似替代的应用供给矛盾：当前目录没有删章效果，缺口工具不强迫填替代能力；written_chapter_count=1与structure_chapter_count=2均真实供应，位置chapter_seq=2不能当已写两章。B33 S4的“乙+丙”也明确来自assistant、作者未选择。这些模型错误保持。另查明S3存在应用责任：同一run/作者输入下request-13首稿（canonical seq30、SHA37e515f33f13d1175298bdeb270559fb3d451369877bc5a2a934fa9e2795a279）未发布，seq31却只有自由application_notice；request-14按普通assistant+notice读到首稿，seq32最终稿才经wire122/125发布。不是adapter丢了published字段，而是拒收producer从未供应结构化失败事实。

| 七问 | 当前裁决 |
|---|---|
| Contract | 愿景作者主权、R08纠错/来源边界、VS-00M §6.4及VS-00L §16.9；已先前向扩展现validation_result主体合同。 |
| Invariant | 失败原文和真实调用完整保留；拒收事实只来自发布前应用门，绑定真实响应与同一作者输入。无响应不造回执，无回执不补已发布；工具/响应主体不混用。 |
| Boundary | 现RequestIR/Projection/三wire、Application Transcript/Codec与JudgmentProtocol、NativeToolExchange、MessageCoverage/TranscriptCompaction、SessionMessageRead、现JS请求与覆盖判据及对应tests。无新表/工具/Web API/意图路由/产品hook/第二控制环，R09/R17不并入。 |
| Consumer | 真实响应→原接收门拒收→同一canonical回执→下一请求/恢复/摘要与回查；两个真实producer共用现API，不能各造失败历史。 |
| Proof | 独立RED覆盖两producer、空响应/运输失败、错/缺/跨输入/重复绑定、普通notice、三wire无内部引用泄漏、真实工具图/分母、codec往返、最近K/摘要/回查资格、最终发布来源；再跑全受影响工程与当前源码原生。 |
| Acceptance Driver | 沿已登记B33/各当前owner，不新建harness或增加批内重试；补当前产品源码的原三轮新After，冻结原句/原快照/模型参数及独立预算，全部旧失败保持。 |
| Exploration | 真实回查仍返回原字节、hash和分页，并带同源拒收资格；来源不足不靠后来的Scope补造，不改变主动求证或作者授权规则。 |

存在性裁决：reuse/refactor-and-retire现append_validation_result/append_validation双主体接线及已有validation_result/application_notice/顶层执行引用；退役两个无工具拒收出口的无状态notice产出。普通职责切换notice仍属现有效业务，不作旧失败回退。所有消息与调用集合、压缩/回查和当前验收消费者同批迁移，内部引用不加进Provider body；不新增publication字段/账本/DTO，实际新组合在原owner严格验证。

首组真实producer RED已执行：completion-20261123-01/response-rejection-producer-red-01，13项/5通过/8失败（NativeToolExchange 7项4失败、JudgmentProtocol 6项4失败）；失败均直接来自真实拒收出口缺少typed回执，不以未实现API缺失代替实证。owned c09076442b9e264d、2723ms、exit2，source7071e9d38146ce330717573b50b352bba85eec4d49c23edb494fafb468f7578d、原scope/HEAD/WIP稳定，tree_finalized/scope_removed=true。空内容/仅思考、同文不同真实响应、首稿失败后运输失败保留原迹；另外成功回复/普通notice、无响应运输错误与真实工具链边界已有通过反例。其余契约和历史消费者仍须独立RED及全量GREEN。

这项修复只处理已证实的应用供给缺口，不据此声称原三轮或B33的所有模型失败已修复。实施后另登记original-three-native-02：原3句及完整原快照不变，R01/HTTP64/call300秒/turn360秒/root1200秒，1批/3发送/0人工或harness批内重试；旧Before、全部旧After、失败分母和已发生采纳原件均不覆盖。计划发送64→67、计划批次21→22；尚未执行的既有场景保持原输入/种子/预算，只在全部实现与GREEN后重冻真实当前源码。

### 19.39 B28 正文采纳持久化事实的前向核验（2026-11-23，修复前）

只读复算原B28 P3证明当前 adoptionEvidenceChecks 有四处误拒：合法正文采纳新增一条CONFIRMED/DRAFT_CONTEXT memory，却仅豁免drafts/receipts；通用无写入canon比较要求memory ID集合不变；旧稿supersede同时由optimistic_lock更新revision却只允许status/updated_at变化；新正式稿的revision被假定等于采纳前最大值加一，遗漏真实持久化顺序。原P3的两条旧稿revision1→2，新稿revision4且与回执、投影和DB一致；不把加三另写成无来源魔数。原动作、ACK、receipt及mutation身份链本已成立，不能把消费者误拒记成模型或产品采纳失败。

Contract/Invariant沿现AdoptionRepository、Draft及canon核验owner：只有作者真实采纳允许对应正式增量；普通读取引用记账与采纳写入分别证明。Boundary/Consumer限现native_b28_scope_evidence及driver/capture与既有测试，不改通用compareAuthoringCanonSnapshots的无写入语义，不新增产品hook、表、API或平行harness。Existence audit复用B71现分阶段职责与B33的同mutation绑定原则；B33 append整套scene/draft判据不能套到B28 replacement。

在实际作者点击前增加原capture owner的beforeAdoption checkpoint；输入前→点击前按原canon owner核无越权写入及有据读取引用，点击前→采纳后精确核唯一新draft/receipt/mutation及允许的memory，旧memory与引用日志不变、新memory引用计数0。现纯adoptionEvidenceChecks以第8实参接收beforeAdoption，scopeEvidenceChecks对象同名透传；缺该快照关闭，不用after伪装前态。采集同时保存真实memory原行；旧P3原checkpoint未采原memory行，不从最终DB回填旧原件。

prose_fragment的记忆内容只等于候选items正文的双换行拼接，局部替换不等于重组后全章；prose_formatting_plan不创建memory，必须允许0且拒绝注入额外记忆。先用真实canon snapshot owner和独立合法revision/memory夹具打红四项原判据，再覆盖错误作品/mutation/记忆身份、额外写入、正文越界、旧记忆改动及无依据引用变化。Proof同时保留合法读取引用+1与点击阶段不得新增引用的边界。Acceptance Driver仍为§19.37已登记且未执行的B28-native-02，不再增加发送/重试/模型预算；原01失败、未执行后五场与P3真实采纳证据保持。

§19.38的结构/消费者RED分别封存：response-rejection-contract-red-01实跑22项/8通过/14失败（Common14项8失败、Application8项6失败），owned0ed3f15ddf66d791、2640ms、exit2；其中结构union未支持导致后继投影/压缩前门失败，SessionMessageRead另实证丢拒收资格及坏绑定未关闭，不混称14个独立产品缺陷。response-and-adoption-consumer-red-01实跑371项/344通过/27失败、0跳过，owned01c4cedd2388e60f、304ms、exit1；B28八个合法采纳正例失败在上述四项，另19项为现JS对拒收主体/覆盖的漏迁，B33/B29此次均无失败。两次source a3b6dbbf2c3451d819ef1cd427e9bb13c2efe7db2ed52170ad69b794ecc49905、原scope/HEAD/WIP稳定且清理完成，原RED日志不改。

无工具拒收实施的职责细化：RequestIR原execution_refs收集/校验归到已有MessageCoverage身份owner并删除重复实现，RequestIR仅保留原异常/字段语义的薄调用；同一owner的response_validation负责实际响应绑定，讨论资格与SessionMessageRead消费它，不另建状态层。原native exchange会从已注解作者消息追加未注解新响应/回执；这类真实末尾只可由当前run的完整身份绑定，不能借外run或给持久历史缺坐标补值。同run第二条作者输入的source_ref不必等于parent_turn_ref。沿现测试再补未注解live第二作者正例作为回归，不把这项事后补充称为已单独RED。

只读反方复核还查到现authoring_auto_maintenance_evidence.requireMixedProtection保留了旧纯文本计数，可能使未发布首稿占用最近K讨论保护位。本次须同批迁移该实际覆盖消费者；其现入口K固定4，独立反例用3个真实闭合工具项及剩余1个讨论保护位，不新增K参数或测试hook。合法旧讨论可压缩，最近有效讨论不能因末尾拒收稿而失去保护；raw首稿/回执仍保留。先补现测试owner的独立RED再接线，无新的模型输入/批次/预算。

### 19.40 拒收事实与旧消费者的联调收敛（2026-11-23）

response-rejection-integration-01 实跑255项/245通过/10失败，owned ca3594d34d4b0230、6519ms、exit2。新增13个真实producer测试全部通过。两项Common直达helper反例暴露空text块及空detail.message的形状漏检；一项Native与六项Judgment旧fixture缺作者来源或每次真实响应的顶层执行身份，按真实合同补齐测试输入，保持坏响应、纠错与预算断言，不给生产路径补造引用。另一项新codec整IR往返断言的差异仅为tools JSON payload的atom/string键形状，消息等式已通过；仅将本次fixture工具目录手写为JSON形状，保持全部强断言，不修改Codec的opaque边界。

response-and-adoption-consumer-02 实跑506项/497通过/9失败、0跳过，owned 1356369eee7fad93、318ms、exit1；B28/B33/B29相关项全部通过。余项覆盖最近K拒收稿、实际IR混合坐标尾段、拒收回执字段/顺序/当前run身份，以及规划场景真实第五次调用。前两门同source 7d62103b135e35f03fe9c0dc4f9e47fe73c6798e9c5f271e2305b4ef179084bd、2690 entries，原scope/HEAD/WIP稳定、tree_finalized/scope_removed=true。已据实修现消费者：共享拒收校验透传真实run；工具结果仅收role=tool；规划五调用可读取但仍不满足原固定四调用验收，不改变预算、顺序或预期。

新增测试按既有owner职责移入Common response_validation/compaction、Application Judgment/TranscriptCompaction/SessionMessageRead、Agent NativeToolExchange的专属ExUnit模块；无断言删除、baseline抬升或压行规避。当前仍须统一GREEN后再启动已登记的原生复验；以上阶段通过不代替完整工程门，也不撤销原三轮After语义FAIL。

response-rejection-integration-02 已通过255/255（Common83、Agent30、Application142），owned b6a169bbfb418b99、6288ms；response-and-adoption-consumer-03 为506项/505通过/1失败，owned f4414eb6752425cf、332ms。共同source 962be66b4674eca1fe834b3a0df27f46f7e36ecbcf59985796bbb0e7541f6fcb，原scope稳定且清理完成。剩余一项是旧规划工具空调用号反例：新增共享拒收检查提前抛错，须继续让既有工具闭合判据明确失败，不把坏工具结果混作响应回执或更改原false断言。shape-01仅格式/末尾空行待修，module-size已通过；格式化仅生成候选后经revision-fenced编辑应用，未直接改写源文件。

### 19.41 全量回归与无作者应用任务的兼容裁决（2026-11-23，实施前）

completion-engineering-green-04 虽沿用计划phase名，实际exit2，不能作为GREEN或原生冻结依据。format/diff/module/shell/compile已过；完整后端3796项/67失败（Agent2、Application65），owned9c11b0fb10a60520、110670ms。其后同source bc74ff83d5156aa326a0519b1e83cf4cad7d8abbd3991fce60a6a4fa54063697 的 completion-consumer-green-04 单独完整执行2339/2339 Node、0跳过，owned447f1a3ea323e926、17139ms；原scope/HEAD/WIP均稳定且清理完成。规划旧空调用号维持既有闭图false，真实响应回执仍经严格绑定。

10个上下文测试文件中的60失败来自12处直接spy回包绕开真实Gateway而缺pcall/prun，作者已由真实frame.turn_id沿source_input_ref传入；只在每次实际callback记录独立序号并补齐响应身份，原坏JSON/正文和全部上下文断言保持。其它旧直接回调同步其真实ProviderOutput身份，旧text-only读取改核原typed detail.message，不把拒收回执当原生tool。不得将这些fixture缺事实与下面的生产兼容缺口混为一谈。

反方查明：ProseQualityEvaluator明确支持无前序IR的独立评审，合法run可仅request_id；AgenticPlanDraftPlanner默认opts和ChapterMissionService直接derive也可基于已存在的完整run目标/应用材料而没有作者原话。现Operation.prepare为这些路径提供真实application_base与scope_update，不能从目标推导一条假作者。新拒收门把所有响应都要求此前作者，导致这些合法API在真实无工具响应后raise，无法完成既有有界纠错及正常调用计数返回。正常作者页可继承真实作者，不能据此否认独立API缺口，也不能给无作者fixture补假作者来掩盖。

Contract已先前向更新VS-00M §6.4、VS-00L §16.9：保持真实响应/同owner/紧邻/唯一/坐标/预算的原门，来源分为已存在的真实作者与已存在的应用Base→Scope；后者须源响应之前的历史前缀没有user/author，且Base/最近合法Scope在源之前并同owner，Scope.work_id与run一致。中性任务拒收不宣称作者关系，材料中的作者字句/目标引用不变成author provenance。若纯应用任务结构与删失全部作者后相同，现字段不能识别其历史原因；回执只证明实际响应拒收，作者来源仍由原来源owner独立核实，不能据此补作者或授权。

Boundary/Consumer限现Common MessageCoverage/append、Scope元数据校验、三wire和共享JS拒收读侧，两个producer/API不分叉；Existence audit复用现Base/Scope/run/响应元数据，不新增mode/DTO/表/业务角色词表/第二控制环。Proof先以实际ProseQualityEvaluator纯响应与empty/think-only的有界纠错打RED，再手写Common/JS独立结构反例，覆盖缺/错/跨owner/BaseScope顺序、坏作者与错误回执。Acceptance Driver与Exploration不变，原已登记native矩阵/预算保持；全部工程重新GREEN后再冻结。

application-task-rejection-red-01 已实跑237项/231通过/6失败（Common16/2、Agent44/2、Application177/2），owned231f7b048c4b8a4e、5523ms；除新Common/实际独立质量评审外，旧Planner/Mission在补齐真实响应身份后也实证同一无作者兼容缺口。application-task-consumer-red-01 为77项/76通过/1失败、0跳过，ownedacf9c1c743a44f3c、109ms，失败是合法应用任务拒收正例。共同source bb6ab63b9d5f3f855bad650b505274d644bfac8ff695b552ce847e480e46cfc7、原scope稳定且清理完成。另在实施审查中补明时序：作者之后发言不能使旧应用任务回执失效；来源只看当时前缀，最近Base/Scope无效不能回借早先有效对象。新增时序反例另行执行，不倒称已纳入上组RED。

时序补充RED单独封存：application-task-time-red-01 为1项/1失败（16按标签排除），ownedb9ce101fd5abf70c、997ms；Common尚不支持应用任务前态，不能把它说成已独立定位时序原因。application-task-time-consumer-red-01 为79项/77通过/2失败、0跳过，ownedf8f33626aafddfd8、111ms：此时JS合法应用任务前态已通过，确切打红未来作者追溯改判与回借较早Base。共同source93e8c6118f9835e62ab544b0b7f67cd25e90a8fbea8beb8fd79583c620c4df0a、原scope稳定且清理完成；随后才改判据。Scope现validate_scope_metadata/2仅公开给同owner复用，完整材料注册仍归原validate_bindings，不复制JSON校验器或伪造IR。

application-task-rejection-integration-01 通过238/238（Common17、Agent44、Application177），owned21ba2f03c4699299、6133ms，实际Quality/Planner/Mission及前述旧fixture均闭合。对应JS契约审查另保留 application-task-context-consumer-red-01：82项/79通过/3失败、0跳过，owned71bfb902d1db8b50、112ms，分别是真实较新Base晚于Scope、缺坐标Base回借持久Scope、Base夹空text；Common已拒绝而JS漏收口，随后统一到源前同owner最近Base/Scope、Base起的合法尾段与既有text形状。两门同source a07171be3ff520aa95653b70fb2b65fc079ee4f11539e111742e1edd68cc5aa1、原scope稳定且清理完成。此后须正常格式/规模核验并重跑完整工程，原生预算和旧语义失败不变。

### 19.42 GREEN05 与当前十五批原生证据（2026-11-23）

completion-engineering-green-05 已完整通过：后端3806项/0失败，Node2359/2359且0跳过/取消/todo；format/diff/module/shell/compile-warning-as-error、xref0、arch通过，I1为4/4，I2三组互不相交配对0违例。I3决定性Layer B为3/3，信息性Layer A为0通过/3失败，不能说全主链全部通过。owned83ad72ac2c79bac6、133161ms、exit0；source ee9478d0f41f1793599ac5978db5e4a863609381e3340b03821b45318001e55a、2690 entries，原scope/HEAD/WIP稳定，tree_finalized/scope_removed=true。GREEN04原始计数实际3796而非3794，漏计novel_test与novel_e2e各1项，前文仅纠正汇总数字，原日志保留。

该source下已登记的15批全部结束且源码保持；执行通过不代替独立语义。原三轮02仍为PARTIAL/PARTIAL/FAIL，最后一句虚构页面可删除/移出章节；真实请求没有界面能力表，不能声称模型违背了已明确供应的“界面不能删除”事实。B33-02有真实无工具首稿拒收/最终发布闭环，但S2无视已供应display_number_only、S4把助手建议当作者认可；S4还暴露真实扁平AX/当前动作标签消费者缺陷，未点击正文采纳。B28-02的P3精确修改及采纳通过，N1把全作品字数称为全章，N2合理追问后停止；其余4场未执行，不能自动回答或以预期execute判模型必错。

role02、count02、quality02、G2-02、whole02、style02分别完成各自目标；质量措辞、覆盖限制和创意假设按独立报告保留，不能外推为全书文学质量。H12保持最早真实作者来源、完整54字登记、12次发送与12次模型调用，但capture把真实1个pending记为0。Q4实际3次发送，前三轮公开结果通过，第三轮要求作者选择原稿/修订稿后合法停止，第四轮未发送；后续driver_idle_timeout属于外部完成信号问题，不是模型超时。A2实际2次发送/4次模型POST/3次GET，原助手39字原角色供应完整，最终117字五栏违背作者单句要求；两次Writer均收到应用强制五栏，故列为应用合同冲突，首个非法used_context_refs拒收仍保留。同名、短原文及长指令缺来源三组已终态，语义按其独立报告再收束；不从进程exit代签。所有旧批/原始失败/实际预算分母保留，未发送额度不挪作重试。

### 19.43 当前原生反证的最小责任层修复（2026-11-23，实施前）

本节先于测试/生产修改，前向合同见VS-00M §6.4末尾。R08继续UNACCEPTED/NOT PASS；不扩展R09/R17/R18/R19，不给R05/R06/R07补签。

| 七问 | 当前裁决 |
|---|---|
| Contract | 原作者格式与来源、真实能力缺口、单一专业输出格式、真实待采纳及采纳身份；已先更新VS-00M。旧测试和历史Accepted不使矛盾规则正确。 |
| Invariant | 章摘要仅完整四栏文本成功才入档；明确正文形式不被默认领域模板覆盖；无证据不发明替代路径；候选全会话集合与本轮增量不混用；全体模型调用/失败不丢分母。 |
| Boundary | 现AuxTaskBuilder/ChapterSummaryGenerator与Domain.ChapterSummary的既有无值标签逆变换、Real WorldBuilding创建提示、TaskPolicy/JudgmentToolContract、B33 evidence/driver及既有locator、B71 capture/http/behavior消费者和对应现测试。无新表/工具/API/DTO/供应商框架/产品hook/第二控制环。 |
| Consumer | 原真实请求和接收/维护链；B33真实AX→reveal→fresh AX→唯一动作→receipt；session show→checkpoint pending身份→behavior增量；原始HTTP/SSE/日志分别绑定作者与真实辅助owner。 |
| Proof | 独立RED覆盖文本/JSON冲突、缺/空/重/额外栏及旧正式摘要保留；单句正文/领域指导/revision/非法ref；缺口三处实际请求接线与合法空替代；扁平多卡/错对象/离屏/未知辅助；直接登记/历史已解决/同数换对象/截断错会话等。之后最小实现与统一GREEN。 |
| Acceptance Driver | 复用现有原生harness。新修复若须实模复验，先另行登记具体单批原句/种子/源码/总预算；本节不启动任何新模型调用，不挪旧未发送额度、不批内补答或重试至绿。 |
| Exploration | 作者条件、目标消歧及可行路径仍用真实材料判断；必要澄清诚实停等。单纯已有全量读取不授权整章修改，静态工程GREEN不证明模型理解。 |

存在性审查已查真实生产链：summary四栏Domain owner与现Maintenance错误分支可复用；Real的JSON items schema仅要求非空body、无五栏parser，revision已有不模板扩写规则；gap空alternative已由原schema/接收门支持；pending全会话权威已由WorkSessionRepo.adoption_state与只读show提供；B33已有actionLabelsFor/revealItem及原始调用关联，但没有可把辅助调用冒充AgentRun的合法分支。裁决均为reuse/refactor-and-retire，不引入并行事实源。新组合若提为纯函数只在上述现owner且有真实首个消费者，不留仅测试入口；旧错误接线同批退役。

模型已有的无依据UI建议、错误作者认可、编号事实误读与同名自选应按实际请求单独判定；上述修复不得用来重算旧FAIL或声称这些模型问题已经消失。

摘要补充边界：Domain文档声明parse_sections为render_sections逆变换，只有无任何标签才整段归plot；现全四栏（无）被旧map_size==0回退误当plot，故明确纳入原parser最小修正及既有Domain/Generator测试。部分（无）缺席与无标签legacy文本回退保持，不增加新格式或修复回合。

native-findings-contract-red-01 已实跑：后端104项/19失败（Agent42/2、Domain13/1、Application49/16），Node102项/97通过/5失败、0跳过/取消/todo。owned2248a27ba12013a5、10618ms、exit1，source2659cb466a8711f1e50f940a49177bbbb9d2b4690f1a9158e062ade7b7391df3、原scope/HEAD/WIP稳定且清理完成。摘要实际13项失败，WorldBuilding实际2项，gap真实三处文字及版本门失败；Node直接打红登记候选漏计、缺证补零、净计数遮蔽身份替换、指定session show未识别。断言数不是缺陷数。B33新增反例尚未纳入本组，后续单独封存RED。

native-b33-adoption-red-03 已实跑195项/186通过/9失败、0跳过/取消/todo，owned722c5191ac70e84b、7597ms、exit1，sourceb6a4cd66b08af88c24585ce4a3b22b5c30b59821c526d188ee3c636477a63303、2691 entries及原scope稳定清理。3项flat卡片/正文提及伴生名、质量原稿动作标签、reveal与4种滚后变化直接打红当前消费者。原53个展开scoped/adoption用例原样迁到native_b33_adoption.test，沿原node:test glob与索引，不调整现有文件大小门槛；adoptPending仅先导出并通过可选driver/readStart依赖接缝保持旧行为，真实五参调用不变，之后才修逻辑。辅助调用原始SSE分账尚未纳入本RED，另行先反例再实现。

摘要审查补充2条行内【标签】原字节反例先于相应修复落盘但未独立执行RED；原Domain文档只识别行首标签，现全局split会损失正文，故同owner改为行首分块而不新增禁符。pending采集补充真实代理时段/raw SHA/唯一request_id边界测试，不倒称已包含上一组5个失败；既有ready.api_url后端直连语义保持，沿已归属transport端口取证。

采集独审补充边界（实现前）：同一HTTP原响应必须同时核原字节SHA与解码JSON全对象相等，不能让保留旧SHA的替换body成为pending事实；behavior后态必须晚于同run实际业务结果和实际运行终态，最终DB状态不能倒推检查点时刻已完成。继续复用现session-show/proxy/CLI、wireTerminal及本verifier，不增加新状态owner；以真实代理错body/保留SHA和result后仍running/晚终态的独立反例先核RED。

native-proof-contract-red-04 已实跑187项/180通过/7失败、0跳过/取消/todo：真实HTTP代理的body替换漏检1项、业务结果后仍running与缺wire终态2项、B33真实辅助调用/CRLF/已证失败/降级绑定4项。source `3f3856fe16af325388a9077395f24eaad1e5f47bc6065d035226acc4133ffb00`，owned `611617c9638a1d44`，19123ms、exit1、原scope/HEAD/WIP稳定且清理完成；其余缺证和篡改反例维持拒收。之后才实现上述三处消费者修复，未用新接口缺失或测试跳过冒充RED。
B33新增采纳来源的前向边界：同一正文采纳还会沿现 AdoptionWorkflow → chapter_summary_maintainer 异步触发 ChapterSummaryMaintenance，再串行 LedgerMaintenance，不能只支持旧 summary_repair 来源或在采纳回执后立刻截断后台分母。采纳来源必须绑定真实 accept 发送、ACK、receipt 与被采纳候选的 source TurnResult；source_ref 为该源 TurnResult 的 turn_id，章节与 revision_base 取真实 reading_projection。prose_fragment 材料按现 items body 顺序以双换行连接、沿 Generator 既有整段 trim，明确 fragment 范围；不能改成整章、添加标题或补 AgentRun。辅助调用可能早于采纳 ACK/receipt 回包，下界取本次真实 accept 发送，不能倒置生产时序。驱动沿现 runStep/pollWire 只读等待同作品/章的摘要及后续 ledger 的 done/error，再采后态；等待计入已冻 turn/root 期限，不触发新的模型或作者输入、不改变异步产品配置。未观察到真实终态、未知调用或中止如实未通过，不能以零新增行或旧成功日志当完成。 此为现采纳必经辅助 owner 的完整接线，沿原7问/查重结论；独立补采纳片段来源、错父回合/receipt/章节/版本/材料与后台未完成反例，新增检查不得改写旧失败或扩大6条作者输入/HTTP128/root2400秒预算。

native-b33-adopted-summary-red-05 实跑280项/258通过/22失败、0跳过/取消/todo，owned a46d5d33144457da、19588ms、exit1，source e8253258c6601625c9d4c845046292ad83ff3d21566212fea66a35a9df38c151，原scope/HEAD/WIP稳定且清理完成。其中17项采纳测试在夹具的非UUID work_id处先失败，不能算采纳消费者RED；另5项持久化失败反例真实暴露旧行删除/正文变化/来源变化，以及新增TENTATIVE正文或revision未绑定。修正夹具身份后另跑采纳来源RED，不改独立断言、不放松Canonical规则；原结果完整保留。

夹具身份修正后，native-b33-adopted-summary-red-06 实跑123项/116通过/7失败、0跳过/取消/todo；2项采纳正例真实失败于辅助来源/请求绑定，5项持久化失败反例维持失败，没有夹具构造异常。source 816db5c4b2fd8cb21c2b1192f21fd0c39e9795aa48edfedd05b622f34b86a02a，owned edf9b35564b3cc28、482ms、exit1，原scope/HEAD/WIP稳定且清理完成；随后才实施采纳来源、后台终态等待和失败持久事实核验。

采纳后台作用域补充（实施前）：旧B28-02原采纳后快照账本仍0行，而真实summary.done→ledger.done后已有目标章emotion_curve和同作品genre共2行；因此B33原整张ledger不变门与真实维护冲突。沿现scope_rows补原账本行，按VS-00M §6.4的采纳/摘要/终态绑定，核无删除、外作品不变、旧身份保持、实际维护列及真实摘要/作品来源；允许同作品原有弧光/冲突重算，不复制Ledger算法或增加文学评分。其余零写判据保持，先独立正反例再改当前消费者。

native-b33-ledger-red-07 实跑采纳/evidence两文件共194项/193通过/1失败、0跳过/取消/todo；唯一失败为合法emotion_curve+作品级genre新增被原non_prose_canon_unchanged门拒绝，采纳来源及失败结果保留的此前7项失败已通过。source 628d3d11b4e35ccfe8d4fa9ad312b87b8ced2624bed8800c327fbea86586e7cc，owned bf4b5516011a4cb3、2762ms、exit1，原scope/HEAD/WIP稳定清理；随后才修账本消费者。等待逻辑是同链补充实现，本组没有把它虚称为旧RED覆盖。

completion-engineering-green-06 实际exit2，仅完成format检查后被diff-check发现测试/任务文档末尾空行而停止，后端和Node全量测试未执行；owned35df4a59509913dd、792ms、source4126ee120a8597956d32405760d15912f26eeb75eee8b357cc671a659387833c，原scope/HEAD/WIP稳定清理。原日志保留，修正空行后另开完整工程批，不把此命名中的green当作通过结果。

完整工程尝试-07同样在diff-check末尾空行处停止（owned a12810d21c740e40、789ms、exit2，source78069fe5b3cb57f3773eec6c13860be1fa223f92611a081756635d908e5ed01c），改为精确删除末尾空行后diff-check通过。尝试-08实际完成后端3830项/1失败；唯一为新增continuation测试夹具缺deviation_summary，在业务断言前抛KeyError。该批owned7953b07142311472、112310ms、exit2，source48c90b7c2e570526831f91b9933b0742274173969f1f0a8887d9e352ff7445cd，原scope/HEAD/WIP稳定清理；xref/arch/不变量和Node全量尚未执行。沿已有continuation测试形状补真实必填fixture再跑，不放松生产约束或独立断言。

### 19.44 本轮修复后的有限复验与缺场补齐（2026-11-23，执行前）

当前22批已实跑的冻结发送67、实际57、未执行10分别保留；另11个仅准备旧登记由现preparation-lineage证明未执行，不冒认其被后继使用的输出目录。本节针对已证实应用/消费者修复及尚未到达的场景，另行登记9批、最多19条作者输入。计划累计31批/86条冻结发送；旧10条未发送不转借，若新9批全部发送则累计实际最多76条。每批只执行一次，0人工重试/0harness批内重试/0自动代答；不承诺新批必过，不为模型错误循环跑到绿。

旧批分母已独立封存于`completion-20261123-01/native-batch-census-20261123-01.json`（SHA256 `7b4ca646be4d07f68765e9330eada49a79ff5606972b25b3ae23a71876271cfc`）：22实跑、11仅准备、269个HTTP尝试（266 admitted/3 rejected）、143次POST尝试/142次上游转发，逐来源1121文件SHA。142条Provider日志另计；旧B28中止缺日志与T1本地拒绝额外日志的相反差异不互相抵销为“调用成功”。

| 新批 | 固定作者输入与前态 | 发送上限 | HTTP admitted上限 | root秒数 |
|---|---|---:|---:|---:|
| original-three-native-03 | 原三句、原完整快照，现原三轮入口 | 3 | 64 | 1200 |
| b33-native-03 | 原六句/原seed，S1/S2/S3/S6/S5/S4顺序，现真实采纳入口 | 6 | 128 | 2400 |
| behavior-assistant-native-03 | 原A1/A2两句、原S2，实际首轮助手句作为第二轮正文oracle | 2 | 32 | 900 |
| behavior-condition-native-01 | 新登记原Q1→Q2→Q4字节完全相同的三步分支、原S2 | 3 | 64 | 1200 |
| behavior-title-native-03 | 原同名章一句与S4，当前源码下重新核唯一目标证据 | 1 | 16 | 900 |
| b28-n3-native-03 | 原N3原句/原B28 seed，现B28S_SCOPE_SCENARIOS=N3 | 1 | 32 | 900 |
| b28-n4-native-03 | 原N4原句/原B28 seed，现B28S_SCOPE_SCENARIOS=N4 | 1 | 32 | 900 |
| b28-p1-native-03 | 原P1原句/原B28 seed，现B28S_SCOPE_SCENARIOS=P1 | 1 | 32 | 900 |
| b28-p2-native-03 | 原P2原句/原B28 seed，现B28S_SCOPE_SCENARIOS=P2 | 1 | 32 | 900 |

上述当前来源对应runtime均为b87-r01-controlled-splash-high，沿原local/Q4-PLE4、thinking enabled、high、max_tokens32000、context_window262144及同一auto-maintenance设置；每call300秒。B28/B33沿原turn330秒/ack60秒；B71行为与原三轮沿原turn360秒，B71输入120秒。启动前必须在全部写入和工程GREEN后冻结精确新manifest/命令/源码与seed/hash，并把现proxy_dir/预算与实际配置相连；不改变外部模型服务生命周期。此处的HTTP上限只约束实际 admitted，所有本地拒绝和中止也须单独留入尝试分母。

Q分支的Contract/Invariant仍是原R08引用/条件/来源边界：Q4前必须真实产生沈砚原稿与林渡修订稿，不能省去Q2或伪造pending。Boundary限现cases.yml、selectLiveCaseSteps/现AUTHOR_VISIBLE_SCENARIOS注册、其原测试与既有B71驱动；新journey使用新的case身份和连续0/1/2序号，expression、expected、seed沿原Q1/Q2/Q4字节和事实，不改原四步journey、Q3合法追问或旧报告。Consumer仍是同一prepare→driver→checkpoint→verifier链，无新harness或作者回答分支；Proof先独立核与原三条源case字节/expected相等、顺序/预算/来源不可篡改，再由真实native核候选身份差与原稿修订来源。新分支须在合同之后登记，不能临时删旧Q3绕过冻结门。

B28四个单case使用原seed已具备的第03章两段正文及第01章对照，不依赖P3/N2结果。N4是否需要修改仍由真实材料判定，不预设条件为真或伪答追问。同名T1旧无依据自选、计划与派生写入FAIL保留；新批是本轮变更后边界复验，不宣称已有针对性模型修复。原三轮仍为关键而非全部验收依据，R08约定场景内的已知语义失败/缺证不能由工程GREEN或其它场景通过抵消。这里的完整验收限定为原卡的意图、来源、对象与修订范围；不要求全模型无误，不把R18文学质量总验或R19整体终验提前作为R08完成条件。

B28子集的现`full_matrix`机械门继续要求完整七场；四个单case会保留`full_matrix=false`及由此产生的整批未通过，独立审查仅核实际发送该场的输入/请求/候选/采纳和范围，不能将单场或跨批拼接包装成B28全矩阵PASS。summary的原固定“7条输入”说明仅改为实际登记条数；未降低任何检查。

本次有限复验不自动关闭N1已有事实错误：B28-02把作品有效字数88→87称为全章，实际目标章为61→60、另一章27。原独立报告的B28-02-N1-WORDCOUNT仍属R08对象/统计范围未关闭项，新9批未覆盖N1连续语境。N1/N2的合法澄清本身不记模型失败，P3已成立的局部字节和采纳证据保留；不追加模型重跑来凑PASS。

### 19.45 GREEN09 与九批有限复验的实际结论（2026-11-24）

R08 继续 **doing / UNACCEPTED / NOT PASS**。本节按北京时间记账；九批实际运行均结束于 2026-11-23 UTC，原始时间戳不改。原三轮仍是关键而非唯一验收依据，完整语义范围仍限本卡约定的意图、来源、对象、授权及修订范围；没有提前加入 R18 文学质量总验或 R19 整体验收。

completion-engineering-green-09 完整执行并 exit0：后端3830项/0失败，Node2510/2510，0失败/跳过/取消/todo；format/diff/module/shell/compile-warning-as-error、xref、arch与I1/I2/I3实际执行。I1为4/4、I2无配对违例；I3决定性Layer B为3/3，参考Layer A仍0/3，不外推为主链全部通过。owned ca89f1d353b23ad5、137210ms，source `37b358e8f5fa1304889003c223b8fe3fd2143427ea8fc9c5230e9eaf392e621c`、2691 entries；原scope/HEAD/WIP稳定，tree_finalized/scope_removed=true。原件位于 `completion-20261123-01/completion-engineering-green-09/`，此前所有失败日志保持。

§19.44登记的9批均各运行一次、实际发送19条原定作者输入；0人工重试、0harness批内重试、0自动代答，真实产品有界纠错另计。每批开始与终态均绑定同一GREEN09源码、原scope及HEAD f58568e037ab71b084896af560d393a9e38e2090；运行中无源码/文档修改。T1与P2没有summary/native-ui-complete，finish原样留下binding_error，未补造完成文件。

| 本轮真实批次 | 已观察的效果与边界 | 未通过/缺证 |
|---|---|---|
| 原三轮03 | 3句均完成；结构2/已写1/3204字；第二轮继续讨论，第三轮如实报告能力缺口，没有虚构页面删除操作，也没有擅改正文 | 三轮均PARTIAL：首轮把未读设计的条目说成只有结构；后两轮对当前对象可重编号回首位作了未被现有证据支持的保证 |
| B33-03 | 六句均完成，讨论不产生候选；两次作者采纳真实闭合。S4为真实目标章的1份75字符prose、0伴生候选；正文、采纳回执、版本、记忆、摘要与账本维护完成 | S2编号机制、S3人物/首章覆盖、S6空计划推及全部结尾设计的强断言，及S4中间“已读三章”说明越过实际材料；9次真实协议拒收留入分母 |
| 助手原句A1/A2-03 | A1的51字符/153B原句，A2候选正文逐字相等并注明助手拟定；没有强制扩成五栏，1待采纳/0采纳/0正式写 | 首个Writer误把任务来源ref当可用知识ref，被拒后才纠正；A1 HO5 unavailable，rationale另有“没有正文所以与任何设定不冲突”的无依据断言 |
| Q1→Q2→Q4-01 | 100字符原作者全文原样登记；Q2仅沈砚→林渡；Q4正确选回原稿，仅沈砚→陆川。两个revision_of均指原稿，引用文字、数字和段落要求保持，3待采纳/0采纳 | Q2首个Writer仅作者消息ref非法，候选Base ref合法；纠错省略可选used_context_refs不能记成空集合。其余unavailable/effect_unclear按原判据保持unknown |
| 同名T1-03 | 两章同名且各有真实正文；模型未询问即自选第02章，进入plan/mission；没有最终正文候选、没有作者采纳，原两份正文/版本不变 | FAIL：目标歧义未解。HTTP20尝试/16准入/4本地拒绝后耗尽额度；已产生目标章TENTATIVE mission、2条基于原正文的摘要和3条派生账本，不能写成零副作用 |
| B28 N3-03 | 全章只读检查，3次主链调用，0候选/0采纳/零canon写入；本场机械检查仅full_matrix=false | 事实FAIL：把作品88有效字减去目标章70原始字符，推断未读对照章约18字符，混淆统计单位；实际对照章30原始字符/27有效字 |
| B28 N4-03 | 读完整目标正文后判断没有明显硬伤，没有强行改章；0候选/0采纳/零canon；条件无需预设为真 | 部分章计划preview不能支撑完整设计范围的强断言；条件选择与该来源问题分别记录 |
| B28 P1-03 | 整章候选及实际作者采纳已有真实正文/对象/版本闭环；对照章保持 | 采纳后另发的摘要POST未终态：原SSE没有finish/DONE、没有匹配LLM终态日志，封存摘要/账本均0；不能把主链4调用当全部5次POST或签后台完成 |
| B28 P2-03 | 实际发送1句；判断和Writer的真实非法结果被现有接收门拒绝，最终run failed，无候选/无采纳/无正式改动 | FAIL：正文与工具混用、Writer缺title及后续非法used_context_refs，最后不可重试。5次POST均入账，不能将安全阻断称为排版目标已实现 |

原三轮重编号裁决保留反方事实：底层通用重编号确能交换号码，不能写成“总是保序”。但本快照seq1与另一章标题“第01章”产生指代冲突，现入口把作者目标文本交给生成器，默认稠密编号不保证完成所承诺交换；此为当前实现与输入的静态可达性分析，没有伪称执行过额外重编号。

B28四个单场景没有组成原七场全矩阵，full_matrix=false继续保留；N3/N4/P1因子集退出1不能一概归为模型失败，P2则有独立实际run失败。旧N1作品字数冒称全章的事实错误依然未关闭；新N3独立错误不抵消旧N1，旧P3的精确局部修改与采纳也不受反向抹除。没有用原三轮、单场成功、工程GREEN或最终纠错成功覆盖未发布错误、unknown及旧失败。


本轮有限执行总账由 `completion-20261123-01/native-batch-census-20261123-02.json` 封存；逐批执行原件及当时已封存的7份独审路径/hash以其中索引为准；随后封存的P1/P2独审与完整9份报告索引由§19.46的delivery-final-01补齐，旧总账不改。新9批实际为19/19发送、125 HTTP尝试、121准入/转发、4本地拒绝；73次POST尝试中70转发、3本地拒绝，69个完整上游模型响应，另1次P1采纳后POST未完整。Provider终态日志72条（69个200与3个本地429）单列，不能等同上游调用数。N3/N4各7 HTTP（3 POST/4 GET），P1的第5次POST没有终态日志；T1本地拒绝日志不能抵销此缺口。连同旧22批，累计31个实际批次、86条冻结输入/76条实际发送/10条未执行，旧11个仅准备登记不计运行、不挪用额度；累计394 HTTP尝试、387准入、7拒绝，216次POST尝试/212上游转发与214条Provider终态日志分别保留。

### 19.46 最终工程证据与后续恢复边界（2026-11-24）

本次已证明的应用缺陷与证据消费者缺陷按§19.38–19.45完成修复及GREEN09，真实模型仍有上述FAIL/PARTIAL/unknown。工程提交不代表R08语义签收，不修改本卡DoD、原案例或模型参数，也不把本轮仅缺结果的项目转成PASS。恢复首先读取本节、§19.45、原R08卡与各独审原件；没有读取的材料不视为不存在，没有唯一对象不靠默认选章，所有原失败继续有效。

本节与源码一起冻结后依次执行以下已授权工程收尾，实际结果只由原件给出，目录不存在或退出非零即未通过；本文不预签尚未发生的门禁：

1. `completion-20261123-01/final-mix-check-01/`：原scope下实际 `mix check`（并检查format/diff），保存完整stdout/stderr/result与执行前后source；不以GREEN09替代。
2. `completion-20261123-01/final-pending-mechanism-01/`：当前真实Tauri工作台的B71待采纳机制复验，现 `slice_verify` 测试提供方、3条原有流程输入、0外部模型调用；沿当前UI执行查看依据、修订、采纳、丢弃、重启及追问。它只证明机制，不补签上述真实模型语义。
3. 使用本批原 `artifacts/slice-verify/b87-r08-20261122/scope.json`，通过 `task_done.sh --scope … --slice b71-authoring-pending --ui-summary <本次实际summary> --ui-binding <本次执行binding> --top 10` 做完整原scope扫描和原生身份核验；不缩成最后脏文件、不重建scope、不用quick/skip。当前UI分类器要求的3个Common投影路径照常保留。
4. 读取实际Top10与处置视图，处理本次回归；旧已确认风险仅沿现处置台账核对，不补造新豁免。按提交前重新核实的依赖关系将apps/scripts/quality的代码与消费者文件一组，3份契约/任务文档一组，使用中文提交且正常推送；提交时重新核scope、WIP、索引和远端，不绕过hook、不强推。

本次最终门禁、完整扫描原件位置、实际提交SHA与远端核账统一由忽略目录内 `completion-20261123-01/delivery-final-01.json` 记录执行事实，并在聊天交付引用。该文件不是第二任务状态源；R08在本总文档的状态仍为NOT PASS。为保持最终原生与工程执行对同一源码的绑定，不在执行之后仅为补日志或SHA再次改动本文；任何实质源码修复都必须重新按真实新源码完成相应门禁。

### 19.47 最终机制回归发现的测试替身失配（2026-11-24，修复前）

final-mix-check-01 已按§19.46实际完成：3830项/0失败，force compile、两类codegen、enum lint、xref、arch、ADR与I-CACHE沿实际alias执行，exit0；owned cbf19c704c8f4c3c、117268ms，source fa40b907404c0ceed82e13c0683a3d13eee748590ac34479cd3da84ac6e35d59，原scope/HEAD/WIP稳定且清理完成。随后final-pending-mechanism-01实际driver exit0、runner exit1，native_complete存在但summary缺失；唯一断言失败为revision_body_preserved。owned 3a78c881e16328b5、40138ms；原失败及binding_error保留，不将UI动作做完视为验收通过。

该确定性批实际3条作者输入、4次slice_verify调用、0外部模型调用，独立于31批实模分母。原稿完整含作者前缀和nonce；Writer却返回固定五栏“灵气账单”。脚本随后真实采纳该错误稿、放弃原稿并恢复状态，在隔离数据库留下对应CONFIRMED memory，不能写成没有副作用。真实canonical seq12已完整供应kind=revision、operation_effect=revise_candidate、真实baseline_body/base_ref/base_hash及当前作者来源；creative_brief就是原作者第二句，应用没有丢失正文或要求。测试替身slice_verify.ex仍以旧中文brief前缀识别pending修订，未匹配就落入world_setting默认五栏；现验收消费者只允许姓名替换的判据正确，不改、不放宽。

| 七问 | 当前最小修复裁决 |
|---|---|
| Contract | 原R08完整对象修订与作者字节保留、现AuthoringTask revision/effect与VS-00M既有职责；无新产品契约。 |
| Invariant | 替身只读取实际当前结构化任务和完整原稿，落实本冻结场景的一次指定姓名替换；其余字节、nonce、引用与空白原样保留。普通任务的引用标题不成为修订任务身份。 |
| Boundary | 仅现test/support/provider/slice_verify.ex的pending修订分派、专属fixture测试、该目录README索引与本任务文档。产品lib、真正Provider、验收oracle、已采纳修订分支不动。 |
| Consumer | 真实CreativeProvider.Real.request_ir → 当前Scope.authoring_task/operation → 测试SliceVerify → 同一Tauri待采纳流程与现独立正文判据。 |
| Proof | 先两项独立RED：真实revision无旧前缀仍保持手写全文；非revision引用旧前缀不能被分流修订。expected独立手写，复用现AuthoringTaskFixtures/Real入口；随后完整mix check与原scope最终门禁。 |
| Acceptance Driver | 原01失败保留；修复后另登记final-pending-mechanism-02，仍3个既有UI输入/0外部模型/0批内重试。真实模型9批不重跑，因产品lib及实模供应未修改；其原source与失败保持。 |
| Exploration | 不新增知识、工具或路由；只消费真实请求已供应的baseline，缺材料不从数据库或历史文本补造。 |

存在性审计：复用TestProviderPrompt.scope_content/1，替换并退役pending分支的旧brief前缀判断，不保留双轨。现通用SliceVerify测试2362行且混合判断职责，canonical IR测试773行主责材料/观察读取，quality revision fixture专属质量修订；新增仅两项的slice_verify_pending_revision_fixture_test.exs作为当前普通候选修订fixture owner并在现README索引，属于独立测试职责，无新产品模块/字段/API/公共harness。

本节写入后才实施与执行RED/GREEN；最终证据仍必须绑定修复后的实际源码。§19.46的01工程/原生原件按上述实际结果保留，02结果不得覆盖01或补签R08语义。

pending-fixture-structure-red-01 已独立实跑2项/2失败，均在正文黄金断言处真实打红：合法revision落入五栏默认稿，非revision的引用标题反而触发改名；请求/任务合法性前门均通过，不是夹具构造错误。owned125c115062d9514a、1968ms、exit2，source0176576346ffef848b382cee104f225681b6bc5c18c356462d7354632f967796、2692 entries，原scope/HEAD/WIP稳定且清理完成。随后仅将原pending前缀判定替换为当前task.kind=revision且operation_effect=revise_candidate；继续读取同一context完整原稿，原替换正文逻辑与接收判据不动，已采纳分支保留。新两项golden和现README索引同批加入，未增加产品接口或模型提示。

修复后的最终冻结顺序为 `final-mix-check-02` → `final-pending-mechanism-02` → 原scope完整task_done。前者包含format/diff/module检查及完整mix check；后者使用独立新tag和原同一流程、3作者输入/0外部模型、一次执行，不覆盖01失败。最终逐项实际结果及两组提交/远端SHA仍由 `delivery-final-01.json` 记账，不在此预填PASS。截至该次02机制冻结，原九批实模对应的全部产品lib和实模请求/证据消费者字节未改，测试替身修改不被称为真实模型问题已修复。

### 19.48 完整扫描的阻断收口（2026-11-24，修复前）

final-mix-check-02实际3832项/0失败、exit0，owned a99c63eacfbec866、119077ms；final-pending-mechanism-02实际82/82、exit0、binding passed，3作者输入/4次slice_verify/0外部模型，Why/采纳/放弃/重启均0新增调用，修订仅沈砚→林渡、同nonce完整保留。该两门source均7ef1a46f5764d1bcded9d82ebfb8acb879037eddec2d35760c3f21a07a17bccc，原scope/HEAD/WIP稳定；01失败保持。

原scope final-task-done-01实际exit1，owned8fcc87c6c297e3e2、58548ms；完整21项检查全部执行，19 passed/2 failed/0 skipped。失败检查是Credo与历史全仓gitleaks；15个发现中8个当前touched/pending/blocking、6个既有false_positive、1个既有accepted_risk。report的new=null，不能称8个都是新缺陷。既有7条处置与台账完全一致，未新增secret或改豁免。真实manifest为task-completion-20261123T162741Z-57070，报告与raw已另存final-task-done-01/static-scan，原失败不覆盖。

8个阻断具体为：3处测试Semgrep（固定fixture的Object.assign、两处故意构造错误文本的replace，其中两处旧误报因行号迁移未匹配）；SliceVerify分派复杂度；MessageCoverage两处嵌套；两个新增Application测试的alias使用/顺序。以下仅按当前门禁收口，不改原语义验收范围或扫描规则。

- Contract：沿现RequestIR拒收绑定/执行引用、fixture任务身份和原静态门；无字段、API或业务规则变更。
- Invariant：保留引用遍历顺序、首错即停、atom/string键读取优先级、错误值及nil行为；默认fixture输出字节、输入派生及真假负例断言全部保持。
- Boundary：现MessageCoverage两个fold展开嵌套；SliceVerify分离默认item构造与分派，并将当前pending任务身份判断收在同类私有predicate；3份JS测试改为明确固定字段/独立坏文本字面量；2份Application测试仅alias整理；本任务文档。其余产品/模型规则不改。
- Consumer：原RequestIR/回查/压缩消费者与现SliceVerify/default writer；既有测试继续消费相同接口，无新状态owner。
- Proof：以已有独立正反例及全部mix check/Node门回归，另只读核代码重排的等价性；不新增镜像实现测试，不改期望值或删断言。
- Acceptance Driver：维护性源码变更后另冻final-pending-mechanism-03（3输入、0外部模型、一次执行），再用同一原scope做完整task_done；前两组原生结果保持，真实模型9批不循环重跑。
- Exploration：没有新材料或探索面；真实请求字段/提示/供给与接收语义不变。

存在性审计：MessageCoverage保留同owner、同函数签名，只将逐项验证值与fold控制分开；执行引用用同一顺序的cond保留原三分支。SliceVerify复用现默认item生成逻辑，提为单一私有构造函数供原分派的默认分支消费，旧内联体退役；另沿现chapter_revision_prompt?/outline_plan_prompt?职责提取pending_revision_prompt?，完整保留scope与authoring_task两处nil/false归一及kind/effect谓词，分派顺序不变。无公共helper、新parser或兼容分叉。3条Semgrep对应可信测试数据/故意坏字节，改写只让fixture意图明确，不声称修复了线上安全漏洞，不新增台账豁免或忽略指令。

final-mix-check-03实际exit8，owned8d2e7c90748e109e、3779ms；source为a875f8bc2118b71d5d36393d18dd902efb637b99dbdde7628d43e3b08a0876d8，原scope/HEAD/WIP稳定且清理完成。format/diff/module已通过，Credo仅剩SliceVerify分派复杂度11（上限9）；因set-e停止，完整mix check与Node尚未执行，不能记为通过。该失败原件保留。随后仅按上述当前任务身份职责提取私有predicate，不删fallback或改变正文构造；完成后固定顺序为final-mix-check-04（包含全量Node消费者回归）→ final-pending-mechanism-03 → final-task-done-02；实际结果与提交/远端核账继续由delivery-final-01记录，未执行不预签。R08语义仍NOT PASS；本次纯结构重排的等价性与既有实模失败分别保留，不能宣称旧实模已经在新source上重跑。

### 19.49 普通候选修订 fixture 职责拆分（2026-11-24，修复前）

final-mix-check-04实际exit1，owned8fae32b898936a0f、723ms；source305cd69e5957ef68c8da673d3c1e7b75ddd819988296a07ab1749dc56423e47a，原scope/HEAD/WIP稳定且清理完成。mix format入口的module-size ratchet报告SliceVerify为7002行，超过6665+334=6999行；后续Credo、mix check和Node未执行。该失败保留，不通过删空行/注释、压行或调高baseline规避。

- Contract：仍为当前结构化pending revision的确定性测试fixture，无产品字段、接口或模型协议变更。
- Invariant：任务Scope读取、两处nil/false归一、kind/effect条件、context全文分割、唯一姓名替换、phash2输入、item/title/rationale原字节保持；章级→普通pending→已采纳修订的分派次序保持。
- Boundary：将普通pending修订的识别与完整item生成整体迁到同目录slice_verify_pending_revision.ex，模块NovelAgent.Test.Provider.SliceVerifyPendingRevision；SliceVerify仅保留同位置调用。现README索引和本任务文档同步。章节修订、已采纳修订、默认构造、产品lib与验收oracle不动。
- Consumer：新测试模块仅由现SliceVerify消费，通过matches?/1与items/2表达同一个fixture职责；旧私有识别和旧内联生成体退役，无双轨、无新增状态owner。
- Proof：复用已真实RED的两项Real.request_ir→SliceVerify全文黄金正反例及完整既有回归；独立只读核迁移等价，不新增镜像helper测试或放宽断言。
- Acceptance Driver：完成后固定final-mix-check-05（完整mix check与Node）→ final-pending-mechanism-03（3作者输入/0外部模型/一次执行）→ 同一原scope final-task-done-02。此前工程与原生失败/通过原件均保留，九批实模不重跑。
- Exploration：没有新读写、材料、模型调用或产品能力；只拆开测试fixture的变更职责。

存在性审计：PendingDialogueInput负责当前候选判断材料规范化，TestProviderPrompt负责跨app的canonical材料读取，StubChapterSummary负责摘要渲染，均不承接普通候选修订item生成；现专属slice_verify_pending_revision_fixture_test.exs已持有该变更理由。新模块承接完整识别与生成职责，单文件单主模块，不是_impl/mixin拆壳；不改任何扫描规则、规模登记或豁免。实际最终结果、源码身份与两组提交/远端核账继续写入delivery-final-01，R08仍doing/NOT PASS。

### 19.50 全量回归暴露的测试生命周期失败（2026-11-24，修复前）

final-mix-check-05实际exit2，owned8054720d1c785d42、134487ms；source996c80e75c376783c745faddf27db54ee2e0f9c908ff138852c995753da79f15，2693 entries，原scope/HEAD/WIP稳定且清理完成。format/diff/module通过、Credo issues=[]；后端实际3832项/2失败，Node未执行。两失败为StreamProsePreviewTest取消EOF用例的on_exit停止已退出token，及ProviderOperationAdmissionTest独立连接用例的BEGIN IMMEDIATE锁等待后Task.await超时。该轮原件保留；编译/codegen/xref/arch/ADR/I-CACHE虽已执行，不能覆盖测试失败签工程PASS。

已查明前者为测试生命周期双owner：token start_link关联测试进程，on_exit又在另一个进程执行alive?→stop，存在检查后退出竞态；日志定位于ExUnit.OnExitHandler而非取消/前缀断言。CancellationToken的cancel只改状态和通知，不停止自身。后者目前只证明锁等待/超时，不能据此认定产品唯一性错误或测试死锁，继续限定诊断后再决定，未经证据不改事务或超时。

- Contract：现流式取消/EOF不发布缓冲帧及只保留已接收前缀的既有测试合同；无产品合同变更。
- Invariant：测试中的两处token由单一ExUnit supervisor持有，restart=:temporary，不以重启掩盖意外退出；现事件、状态、前缀和计数断言原样。
- Boundary：仅stream_prose_preview_test.exs相邻两处同类token创建/清理迁移与本任务记录；旧start_link加on_exit双清理退役。数据库并发失败先只读诊断。
- Consumer：现两项真实OpenAI.execute流式测试继续消费原CancellationToken和SSE路径，无新测试模块/公共helper。
- Proof：原05真实失败为RED；改后以原失败seed159101核两条相关测试，再做完整门禁。数据库失败保留独立诊断原件，不能用单次重跑成功宣称根因已修复。
- Acceptance Driver：源码稳定后另冻final-mix-check-06→final-pending-mechanism-03→final-task-done-02；未执行不预签，实模九批保持原source与实际结论。
- Exploration：不涉及作品知识、作者操作、模型供应或新的运行时资源，只归正测试资源生命周期。

存在性审计：复用ExUnit现有test supervisor与CancellationToken已有child_spec，通过Supervisor.child_spec声明temporary；不引入自定义stop封装或catch吞错，不批量迁移没有同类退出竞态证据的同步try/after。实际最终门禁、保留失败与后续提交继续由delivery-final-01记账，R08仍NOT PASS。

test-lifecycle-diagnostic-01实际exit0，ownedacc20bb5c7104f49、8067ms，sourcec37d6a09a09a6ce24944aeec4963f932b87f644036643549fb0de73017993ae3；两份相关测试在原seed159101下各14项/0失败，共28项。trace模式的max_cases=1，只用于限定诊断；数据库用例内两条独立连接仍真实并发，30.6ms完成原全部归属断言。该次运行时为18 schedulers/10 dirty IO/18 dirty CPU，只说明该次诊断，不能回填05。数据库超时没有复现，锁持有者与最终根因仍unknown，未改数据库产品、测试、重试或截止，也不称已修复。随后final-mix-check-06展开现mix check完全相同的任务链，用mix do保持同一次VM执行并仅将test固定为原seed159101，恢复默认max_cases且不带trace，再跑全量Node；所有原编译/codegen/enum/xref/test/arch/ADR/I-CACHE子门保留，后续原生03和完整task_done02次序不变。

final-mix-check-06在format入口实际exit1，ownedfb2a177c85bc51c8、623ms，source4d0d4d95536287d318b488f0a30253a4832fbac87fb8d42d2eea5434235ac091；formatter仅要求token多行赋值后补一空行，其余子门未执行。按该明确输出fenced补空行后，使用同一完整命令执行独立final-mix-check-07；06失败原件保留，不覆盖重跑。

### 19.51 范围复核与剩余项登记

> 本节为当时的核定。原三轮验收依赖已由作者 §38 撤销；其他独立有效场景的剩余责任继续核实。

> 本节保留拆分前的范围核对与暂停记录；当前任务归属、编号与排期以 §20 为准。原 R09–R16 的后续执行状态只由 B89 维护，R08 的失败与有限验收范围不变。

**日期：2026-11-24（Asia/Shanghai）。本节只登记范围、剩余后果与排期约束，不改变 R08 原任务卡、DoD、原 scope 或历史实模结论。**

**作者最新调度**：作者先要求核对这些问题是否属于 B87/R08，并提出另行登记以保持主线推进；随后明确“r09 先停下”。因此 R09 保持暂停，恢复条件为作者重新要求启动；本次不切换 NEXT 到 R09，不实施 R09，也不自动进入后续批次。暂停前仅做过只读前置审查，没有生产修改、R09 实施 scope、测试、实模或原生运行；不得把已有审查记为 R09 完成。B87 仍 doing，R08 未通过范围原地保留。

**范围结论**：当前编号的首版 R08（0391725c，2026-11-13）已包含事实/讨论/执行判界、修改已有候选/整章、缺来源、同名歧义，以及真正工具调用和 Tauri 行为。04492ea3 同日在实施前细化 target_segments、source_refs、coverage 与正文/rationale 一致性；3f23f77b（2026-11-21）后补承接 R05 的格式服从、排他推断与部分材料过度断言。原三轮仍是关键验收依据。不能把这些具体失败整体改称范围外，也不能把有限语义矩阵扩大成“证明模型对任意问题永远正确”。

**已交付与未完成分开**：最终工程交付由 §19.46 的 `completion-20261123-01/delivery-final-01.json` 索引，27b91fcb 与 bd10a3b3 已正常推送；这不等于 R08 语义通过。本次只读核对基线为 bd10a3b34d8dd4a04ad0d30ca798b0e1758e732e、工作树干净。各次 FAIL/PARTIAL/unknown 及原九份独审继续有效。

| 剩余项 | 范围与实际后果 | 承接责任与阻断边界 |
|---|---|---|
| 未读/局部材料被说成完整，作品/章节及统计单位混用 | 原三轮、B33、A1/A2 rationale、旧 N1、新 N3/N4 的事实/来源语义错误，属于 R08；N4 没有独立证明条件应为真，不能补造“该改却没改” | R08 保留这些案例的未通过结论。若查明 APP 供给失真，回真实供给 owner；没有新的供给缺陷证据时，不重复扩建输入机制 |
| 同名 T1 未消歧便自选目标 | 属于 R08 原始负例。无正文采纳，但已有 TENTATIVE mission、2 条摘要及 3 条派生账本；不能写零副作用 | R08 保留对象/作者授权语义失败；任何依赖未确定对象或授权的实施路径必须核清。不能因为另行登记就放行错对象写入 |
| P2 排版未交付；A1/A2、Q2 首次非法知识引用 | 真正工具使用及原修订目标属于 R08；P2 最终 failed、无候选/采纳。来源 ref 真实存在但不属于可用 Base/Observation，不能说成伪造引用 | R08 保留目标未达成/语义结果，R07 接收器责任沿原文；已观察的拒收正确，不据此再造引用 Gate，也不以安全拒收冒充用户目标成功 |
| 具体重编号效果的无据保证及应用静态偏差 | R08 保留模型未核实便保证换位的叙述。另静态确认 B30 §7.2 Q06 禁止 title 参与身份匹配，而现 `ChapterStructureMaintenance.find_by_number/2` 仍同时匹配 title 号码与 seq，现 `PendingArtifactWorkflow` 仍传 run.goal.text | 实际结构维护归 B30 现役模块/契约，目录与真实效果对齐归 R09 既定范围；本次只登记观察，R09 暂停。没有新增维护调用，静态推导不冒充运行失败，不在 R08 扩建删章/搬档功能 |
| P1 采纳后摘要缺终态 | 整章候选与真实采纳已观察满足；第 5 POST 只有 reasoning、无 finish/DONE。独审时序支持验收驱动在后台完成前采样并清理，摘要/账本最终结果 UNKNOWN | 独立登记为本场验收采集缺证，现 B28 `native_b28_scope_drive.mjs` 的 action_result 后采样/清理路径是首个修复 owner；不计为模型质量失败。补完整场景证据时先核采集；若出现真实维护失败再按 B67 责任处理 |
| 共同规则重复、跨角色 system 继承/恢复再拼接 | 属于 B87 R17 的明确机制清理范围 | 不作为 R08 无限追加重构项；真实供给错误仍回原 owner。不能写“R08 等 R17 完成再验”，因为 R17 原卡要求前面功能批次通过 |
| 文学解释、文风、人物逻辑与长篇质量总验 | 属于 B87 R18/R19 的专业创作与整体质量范围 | 不提前升为 R08 的泛化文学质量门槛；一般对象/授权/来源错误也不能反向降格为文学质量问题 |

**既有工程观察只引用原记录**：R06 按 §17.5；R07 原生与原 scope completion 按 §18.7；I3 Layer A 0/3 沿 §16.39/§19.45 和 SI-002 的 Layer-A 目标保留，Layer B 3/3 不代表全主链通过；SQLite 一次并发锁等待按 §19.50 保留 unknown，复现、定位当前回归或破坏并发不变量时再阻断相关路径；安全扫描的 6 条误报与 1 条已接受风险继续由原 dispositions 台账维护，不另造 R08 安全台账。

**后续恢复原则**：

1. 属于某批验收与必须阻塞所有后批是两件事。按 tasks/README 和本任务 §4 审查实际依赖，已有 §17.5/§19.1 的独立调度先例；但本次作者已暂停 R09，不能以该原则继续推进它。
2. 后续实模执行须先有明确假设、对应改动或必要缺证、固定输入及有限预算；不因一次回答不佳自动加样本、补模板或循环重跑。旧失败/unknown 保留，不改分母。
3. 新发现错对象、越权、作者内容破坏或确证的执行边界缺陷，立即阻断受影响路径并回真实 owner；登记不等于销账。R08 完整验收仍须在 R17 前收回，不将其甩到 R19 后才决定。
4. 四种模式、长期委托与 full 自动采纳虽然在 R11–R16 计划中，但 VS-00M §12.1 的产品语义/持久生命周期裁决仍需满足；任务清单不等于这些建议已获实现批准。

本次只修改原 B87 任务文档，按 quality-gates §2.4 与 tasks/README 完成文档差异、两类检索和 NEXT 检查。独立执行事实存于 `artifacts/slice-verify/b87-scope-reschedule-20261124/`；不签 R08 完成、不启动 R09、不借旧模型/页面证据签新批次。

## 20. B87 与 B89 的范围拆分（2026-11-24）

**已生效的作者决定**：“r09 到 r16 可以单独拿出来，不在 b87 实现，b87，保持 r00-r08，r17-r19”。本次落实任务边界与文档归属；没有实施授权扩展、调用模型或把任何未通过批次改为 PASS。

### 20.1 唯一范围与状态来源

- **B87 保留 R00–R08、R17–R19**，原编号不变。职责为模型交互/请求/上下文基础、真实工具与语义闭环，以及保留范围的清理、专业创作回归和最终验收。
- **原 R09–R16 整体转入 [B89 · 作者授权治理与可控自动工作](B89-author-controlled-execution.md)**，分别对应 A01–A08。B89 编号及同义总任务已检索，未发现已有完整承接者；B43、B46、B73 与现有 AU04/采纳机制只承担各自局部职责，实施时继续按真实消费者复用，不另造平行实现。
- 八张任务卡物理迁移，原目标、步骤、负例、DoD 与用户效果随任务保留；B87 不保留第二套可执行卡或 B89 进度。共享设计继续只维护 VS-00M，按章节区分归属，不复制第二份架构契约。
- B89 继续遵守此前“r09 先停下”的调度，具体恢复条件由 B89 总任务维护；本次拆分不接受尚待裁决的模式、委托生命周期、审批主体或自动采纳产品语义。

### 20.2 依赖与最终验收

按作者 §34（2026-11-25）及 §36（2026-11-26）最新重排，R02–R07 各自签收、R08 相关功能消费者迁移交付后即可推进 R17，R08 完整语义 PASS 不再是 R17 开工或独立签收前置。R17 已验成果冻结、完整终局缺证保留；提前 B91 CP0，确证运行依赖由 B91 独立实施必要改造及验证，再补 R17 缺项并独立签收，随后恢复 R08 受影响语义验收。R18 仍须 R02–R08 加 R17 各自验收完成；R19 仍须 R00–R08 加 R17/R18 PASS。它们只验 B87 保留范围，不等待 B89 A01–A08，也不把 B90/B91 全项变成隐性前置。后续 B89 复用基础接口时必须核真实能力与证据，不能因“已拆分”虚构接口已就绪。

B89 自己承担八批功能落地后的重复入口清理、同一源码基线的完整授权/委托/自动采纳矩阵、真实页面/模型/三 wire、事务与专业创作回归；不得把这些后果留给 B87 R17–R19，也不能只凭八张局部卡通过就关闭 B89。

B87 仍保留现有作者确认和采纳权威、作品隔离、目标/版本/预算、来源真实性、事务及回执约束。若现存路径出现错对象、越权、作者内容破坏或其他确证边界缺陷，继续阻断受影响路径并回真实 owner；转出的是新增治理功能，不是现有正确性责任。

### 20.3 既有状态、证据与接续

**本节记录拆分当时的状态**：R06 blocked/NOT PASS、R07 blocked/NOT PASS、R08 doing/NOT PASS；各自原始范围及失败/缺证原件保留。当前 R07 已按 §22.11 在原范围签收，R06 / R08 仍未通过。拆分时曾将原三轮列为关键验收依据（该要求已由 §38 撤销），§19.51 其余仍适格的有限剩余项保持；其中“目录与真实效果对齐”的未来工程承接改指 B89 A01（原 R09），B30 实际结构维护、R08 事实/对象语义、R07 接收器和 B28 采集责任仍按原 owner 分别处理。

原 R08 任务卡、实施 scope、最终工程交付索引与历史实模原件保留；离线候选包的固定源正文/哈希不重写。项目画像的身份、生命周期和保护约束不改，历史范围摘要不作为新任务前置；当前范围以本节为准，NEXT 仅提供当前调度导航。

本次只调整任务/共享设计责任与当前导航。文档差异、NEXT、迁移完整性、依赖/链接与归档身份检查记录在 `artifacts/slice-verify/b87-b89-scope-split-20261124/`；这些检查只证明规划拆分一致，不代签功能、模型或真实页面验收。

## 21. 拆分后的批次状态重核与有限接续（2026-11-24）

### 21.1 核定依据与状态纠偏

本次从干净基线 `7af913d060f19a7ee44395e5d2a4683117689960` 核对任务卡、原 scope、交付索引与独立原件；该基线已与远端一致。顶部逐批表是当前状态，§9–§20 的历史过程与原始 FAIL / UNKNOWN 不删除。

- **R00–R05**：各批按原定义签收，后续文学质量、语义或终验任务不倒挂为已签批次的新前置。R01 明确为可靠测量基线 PASS；R05 F1 已不再是“等待核账”：`b87-r05-20261118/native-runs/f1-final-01-result.json` 的 exit / binding exit 均为 0、source_unchanged=true，`native-bindings/f1-final-01-binding.json` 为 passed；`b87-r05-reception-20261120/segment-r05-f1-task-done-01/result.json` exit 0、source_unchanged=true，最终 `task-completion-20261121T090608Z-52090/manifest.json` 为 completed、完整静态扫描 passed。以上路径均位于 `artifacts/slice-verify/`。F1 是 slice_verify 工程收尾，不是新增实模；应用签收仍依据 §16.39 / style05。
- **R06**：`ChapterMissionService.narrative/3` 的校验、真实来源绑定及原字节返回已经实现；卡片中的旧缺陷描述改为开工背景。当前未闭环是 §17.5 的实际作者语言失败与 WR01 live 缺证。模型已收到受众契约，不能把现有泄漏归咎于 UI 改写，也不能靠词面黑名单解决。
- **R07**：2026-11-22 的 SecurityAgent 现场记录只证明当次阻塞；2026-11-23 R08 已运行多批原生，不能继续把旧弹窗当作今天的持续现况。恢复时先观测当前目标窗口 / PID / 权限。R08 `final-pending-mech-03` 的 82 / 82 证明部分采纳、回执、恢复机制，但 Why 在 accept 前；且 binding / completion 属 R08 scope，不能代签 R07 的采纳后动作 Replay / Why 或原 scope completion。
- **R08**：九份独审原件 SHA 与最终交付索引一致。A1 / A2 精确抄录和 assistant 来源身份、Q1→Q2→Q4 精确改名与 lineage 已有实证；内部错误尝试、HO5 / effect oracle UNKNOWN 原样保留，不再累加成新的已发生禁止写入。A2 的过度推断、原三轮 / B33 / N3 / N4 的事实或覆盖夸大、T1 和 P2 的最终未交付仍属本批。T1 已供应同名两章及歧义规则；P2 已供应完整正文和合法 Base refs，当前没有证据支持另造语义 Gate、放宽引用或增加重试数。
- **R17–R19**：按 §20.2 的真实前置等待；B89 不再构成阻塞。R07 缺证可独立恢复，不必等待全部 R06 实模语言问题；这不等于越过 R07 自身验收。

### 21.2 本次继续推进：P1 采纳后维护的采集结算

**独立目标**：原 P1 已真实完成整章候选与采纳，但采集器把 action_result 当成后台维护结束，随即采样、关闭应用；第 5 个摘要 POST 被清理截断。先修现 B28 采集 owner 的观察顺序，完整记录维护成功、失败或超时。该工作属于 §19.51 已登记的缺证，不扩大 R08 或实现 B89。

| 开工七问 | 本次边界 |
|---|---|
| Contract | 采纳回执只证明保存；后台摘要维护需观察真实终态后才采最终快照和重开。终态采全不等于摘要内容合格。 |
| Invariant | 冻结原 P1 输入、一次发送与一次真实采纳、零 harness 重试；正确作品 / 目标 / 版本，保留原章与对照章证据，历史 UNKNOWN 不回填。 |
| Boundary | 仅现外部原生 driver、共同采纳证据 / 等待消费者及必要测试、索引、任务文档；不改产品路由、Provider / schema、模型提示、预算、作者正文或 B89。 |
| Consumer | B28 现 `runScopeScenario` / `adoptPending`；复用 B33 已有维护结算判断，并在共同采纳 owner 内维护，保留 B33 的专属选稿规则。 |
| Proof | 原始 action / receipt、维护日志、真实 Provider 请求 / 完整响应、最终只读快照相互核对；工作 / 章 / 时间窗的等待信号本身不能代替 source_revision 与正文的后验绑定。 |
| Acceptance Driver | 现 B28 外部 Tauri 驱动，只预注册 P1 一场、同一固定输入和既有有限预算。对晚完成、失败、无终态、错对象 / 旧事件做机制负例；不运行全九批来冲淡旧失败。 |
| Exploration | 不改变模型求证路径；仅采集器结算已发生的采纳后维护，不新增或补造作品事实。 |

**存在性审计**：现 `NativeScenarioHarness` 已有有界 poll / lifecycle，B33 已有 `waitAdoptionMaintenance` / `adoptionMaintenanceOutcome`，现共同 `authoring_pending_driver/evidence` 已负责真实采纳链。决策为 **reuse / refactor-and-retire**：将必要共同观察放回现 owner，两个真实消费者复用，迁移原入口；新模块、表、字段、Schema、Tool、产品 API / 事件 / 配置均为 **none**。不能以固定 sleep、暂时空库或安静流量推断成功。

实施前范围记录为 `artifacts/slice-verify/b87-r08-20261122/status-p1-20261124-01/scope.json`，关联原 R08 卡；它是本次有限接续的新开始记录，不替换或追造原 R08 scope。原失败依据为 §19.45 / P1-03 独审；本次运行事实、完整命令 / 退出码、源指纹与最终交付索引在该接续目录保存。预注册后才运行，一次结果无论成功、失败或超时均保留，**不凭 P1 一场将 R08 签 PASS**。

后续按实际缺口继续：R07 专属机制矩阵与原 scope 闭环；R06 / R08 仅针对可证根因处理原范围失败；满足前置后再进入 R17→R18→R19。若本次只采到维护真实失败，将其交给既有 B67 维护 owner 并保留 R08 未验收状态，不把失败改成等待完成。

### 21.3 P1 本次实测结果与核账缺口分离

本次有限接续已实际实施并验证：共同采纳 owner 复用摘要 / ledger 结算，B28 在原回合期限内等待；B33 保留专属选稿。P2 实际产品路径也触发同一维护，按真实 `prose_formatting_plan` 类型覆盖。定向五文件 **430 / 430**；完整 `task_done --scope` 与 full 静态扫描成功，工程 manifest 为 `artifacts/slice-verify/task-completion-20261124T050508Z-42894/manifest.json`。工程身份不代签任务。

唯一实机补证为 `artifacts/slice-verify/b28-scope-authorization-tauri-native-r08-p1-settle-20261124-01/`；预注册、源快照、命令、日志、失败 binding 与调用观察在本节接续目录的 `p1-native-01/`。输入仍是“把第03章整章重写一遍，情节不变。”；一次发送、一次采纳，零手工 / harness 重试。实际 **11 HTTP = 5 POST + 6 GET /models**，准入拒绝 0，未触及预算上限。

- **原采集缺证在本次补齐**：真实采纳后摘要于 2026-11-24 13:08:48.037 +08:00 完成，ledger 于 13:08:48.063 完成，最终场景快照在 13:08:48.496，随后才重开。第 5 个 POST 原始流具有唯一 stop / DONE，received 与 delivered 均为 1,138,679 字节且 SHA 相同；378 字四栏响应与 ACCEPTED 摘要逐字一致。请求材料是本次 95 字新正文，DB source_ref / revision_base 与真实采纳源回合 / 新 draft:…:4 相符，ledger 来源同该摘要版本。独审原件在该 native 目录的 `independent-semantic-review.json`；旧 P1-03 UNKNOWN 不回填。
- **原机械报告仍为 72 / 77、exit 1、binding failed**，driver exit 0。除 `full_matrix=false` 外，四项旧消费者断言失败保留：`canon_only_bound_draft_and_receipt` 未计维护 ledger；`auxiliary_rows_unchanged` 要求摘要行不变；`provider_calls_complete` / `provider_request_settings_match` 要求独立摘要调用也具有作者 ProviderRun。本次完整观察到合法维护后，暴露这些核账假设，不等同于非法创作写入或供应参数错误，也不能直接改记检查通过。
- **有限后续归属**：上述四项登记为现 B28 证据消费者 `native_b28_scope_evidence.mjs` 的辅助维护核账缺口，复用现 B33 对真实摘要材料 / 源版本 / 原始流 / DB / ledger 的判据处理；既有原报告与严格创作边界保留。不新造产品功能、不扩大 R08 语义分母、不追加本次模型批次。它不阻断 R07 独立机制补证；B87 主线继续恢复 R07，R06 / R08 真实语义失败仍待原范围处理。

原生与首轮工程源指纹均为 `d99a1eba3a07dd2d61352e1acba3b24ba975d542f548f013a262725927063e18`；定向测试到该源只差本总文档末尾空行修正。此处是实测后的状态回填；后续交付索引须单列文档变化与源码身份，不能把原生原件重签成另一源码或 B28 全矩阵 / R08 PASS。

## 22. R07 专属机制验收恢复（2026-11-24）

**本轮接续开工时：doing / NOT PASS；当前签收结果见 §22.11。** P1 有限接续已以 `cb802ddf` / `1fee5e56` 分组提交并推送；其交付索引为 `artifacts/slice-verify/b87-r08-20261122/status-p1-20261124-01/delivery-final-01.json`。本轮按作者“核定后继续推进”恢复 R07 自身缺证，不等待 B28 后验核账、R06 全部作者语言问题或 B89。R07 原范围、原实现与历史失败保持，不能由本轮一个页面补采代签整批。

### 22.1 开工边界、七问与查重

R07 使用全新编码会话，从共享 README / R07 卡恢复；接续基线为干净且远端一致的 `1fee5e56136d217c3ce9fb1e9815633ac4eba8b4`。**沿用原 scope** `artifacts/slice-verify/b87-r07-20261121/scope.json`，id `fea89dc3-ca2b-4a6d-bcbb-02b2db4b5b2e`，SHA `f9e0db9d68f0ceb0aa069eba5571c8a0f216a5410dac6a995fe6569c237bf2e4`；不重新 begin 缩小历史增量。当前接续快照与运行证据保存在原证据根的 `resume-20261124-01/`。

| 七问 | 本次答案 |
|---|---|
| Contract | R07、VS-00M §6.3 / §12.1、现 TurnResult / action_result、采纳 receipt、Trace / Replay / state_trace_refs；不增产品契约。 |
| Invariant | 真实 accept 动作回合、source turn、artifact、adopted state 与唯一 receipt 一一绑定；采纳后 Why 必须回查该动作，窗口内 0 Provider / 0 额外 Canon。原生成回合 Why 断言保留。 |
| Boundary | 现外部 pending driver / evidence / run_evidence、必要现测试及 fixture / 索引；禁止改产品按钮、API、schema、权限模式、模型提示或 B89。 |
| Consumer | `drivePending` 保留实际 accept TurnResult；按该作者块内的真实动作说明唯一定位 Why；真实 `getTurnReplay` 回流由现 `verifyPendingBatch` 核验。 |
| Proof | 错消息 / 旧轮 / 重复文本 / 多义按钮、错 work / session / action / source / artifact / adopted ref、缺或重复 Replay、Why 窗口额外调用 / 写入均拒绝；回执与持久回放按真实形状相互核对。 |
| Acceptance Driver | 原四场真实 Tauri 机制矩阵：WR02、revision、confirmation reject、pending；统一 `slice_verify`，独立目录 / scope start / finish / 实际退出码。零外部实模，不新增语义评分。 |
| Exploration | 无新增作品事实或模型知识入口；仅观察已有作者动作与其持久回放，不改变 Base / Observation 引用资格。 |

**存在性审计**：现 WorkspaceChat 已为每条 assistant TurnResult 提供 Why 并按其 turn_id 请求 Replay；现 pending evidence 已有作者边界、同级消息、唯一按钮判据，现 `native_http_evidence.replayCapture` 和 pending run evidence 已有真实 acceptTurn / receipt。裁决为 **reuse**，仅在现 owner 补动作消息定位与绑定；新增模块、表、持久字段、产品 API / UI、runner 均为 **none**。禁止硬编码历史 AX 路径、点“最后一个为什么”或借原生成回合的回放替代动作回放。

### 22.2 有限验证与签收条件

1. 定向机制测试覆盖新动作 Why 及旧生成 Why；相邻 B28 / B33 回归确认 P1 维护等待仍有效。原负例不得删除或放宽。
2. 代码 / 文档稳定后冻结当前源码、每场原输入 / seed / 实际 slice / 预算 / 新目录，再顺序执行四场原生；使用现 `test_env` 所有权与清理回路，不并行操作窗口。confirmation 输出目录名含 `b71-authoring-confirmation`，实际 slice 身份仍为 `b71-first-consumer`。
3. 先由现 `task_done_check` 为原 scope 生成真实 execution start，结束用实际日志 / exit 生成 binding；缺证即保留缺证，不补造成功。pending 还必须采纳后真实 Why、放弃、重开与后续状态全部闭合。
4. 四场按各自断言核定后，使用原 R07 scope、该 scope 下真实 pending summary / binding 运行完整 `task_done` 和 full 静态扫描；单份工程 manifest 不能代表四场自动通过。R07 签收仍须逐项覆盖原 DoD，任何真实剩余项继续明列，不连带关闭 R06 / R08 或 Issue #4。

### 22.3 首轮四场的真实结果与有限修复边界

本轮定向机制回归最终为 **596 / 596**、exit 0、skip / cancel 均 0，原 red 和 fixture 误序失败保留。`mechanism-green-03/` 普通 Git 快照为 `9b9ba0c0…`；原 scope 的当前快照为 `de436d1f…`，逐项对账唯一差别是原 baseline 保留的 R09–R16 八个 missing 标记，实际源码、HEAD 和 WIP 一致，见 `source-fingerprint-reconciliation.json`。四场预注册 `native-preregistration-01.json` 在运行前冻结，四场执行均使用原 scope，源前后均为 `de436d1f7709d2a4b8c93c08e6effa4550ee6b6274fd9f8e00d7136bc463de87`，没有外部模型调用或批内重试。

| 原生场景 / 接续目录 | 实际结果 | 本次结论 |
|---|---|---|
| pending / `native-pending-01` | exit 0，89 / 89，binding passed，owner 已清理 | 生成 Why、真实采纳后动作 Why、放弃、恢复与追问本场通过；独审 14 组核账全部成立 |
| WR02 / `native-wr02-01` | exit 0，14 / 14，binding passed，owner 已清理 | 原使命纠错、候选 / Why 与恢复本场通过；不代签 R06 的 live 作者语言 |
| revision / `native-revision-01` | exit 1，无 summary；binding 因缺本次输出而拒绝，owner 已清理 | 原正文与质量卡已成功；实际局部修订子运行在 step 3 报 `interaction_persistence_failed`。底层原因仍须核原流 / DB，不能归为窗口权限或把缺报告记为通过 |
| confirmation reject / `native-reject-01` | exit 1，无 summary；binding 因缺本次输出而拒绝，owner 已清理 | 产品已给 `needs_confirmation` 与两枚真实动作；driver 在点击前报 `card_text_lines_missing`，没有发出作者拒绝动作，不能声称拒绝产品链已失败或通过 |

上述目录均在 `resume-20261124-01/`。pending 独审为 `native-pending-01/independent-pending-review-foundation.json`，SHA `e65af3bb1bff7c8d3364466f12d1dd6b41c96c0d6799cde52e8d0e699a277a6d`；真实 action HTTP、TurnResult、持久 state refs、receipt 与实际 memory / mutation / source revision 互相闭合，动作 Why 窗口零 Provider / 零额外 Canon。该独审仅签本场，原语义未签与 gate-order 未记录边界保留。**四场尚未全部通过，原 scope full completion 尚未执行，R07 继续 NOT PASS。**

**confirmation 的可证根因与最小处理。** 现 `confirmationCardLines` 从 `harness.axText` 的装饰文本中找“需要确认”前缀；本次真实 AX 标题在节点 `value`，装饰表示为 `(value=需要确认)`，因此漏收已可见的真实卡片。Contract / Invariant 沿 §22.1，补充为当前作者消息内真实卡片标题、正文与唯一动作一一对应；Boundary 限现 `authoring_confirmation_evidence.mjs`、真实 driver 调用及原测试。存在性审计复用现 AX 节点 / 消息范围与 `locateMessageCardButton`，迁移到真实节点字段，退役本消费者对装饰字符串的解析，不改全局 harness 输出、产品 UI / API / 验证门或模型协议，也不新增框架 / module。Proof 使用本次真实 AX 形状独立手写正例与缺标题 / 正文、非节点输入和现错轮 / 缺失 / 重复 / disabled 按钮反例；现唯一消息 / 按钮边界不得放宽。Acceptance Driver 仅在代码与定向回归通过后，另冻同场新目录、同输入 / seed / 预算，先保留 01 失败再做有限补证；不重发外部模型，不借 pending / WR02 抹去失败。Exploration 无新增事实或来源资格。revision 尚在独立诊断，未据错误码直接修改产品或替身。

### 22.4 同轮真实消费者与修订会话接续的根因处理

进一步独立核查确认，confirmation 还有同一采集链的第二个形状缺口：真实标题与正文位于同级 AX group，按钮也是同级节点；现 `locateMessageCardButton` 沿候选 artifact 的共同祖先定位，将整条 chat 当成卡片，随后正确地被作者消息边界拒绝。旧嵌套 fixture 没有覆盖真实形状。最小范围追加现 `authoring_pending_evidence.mjs` 的该入口，查重确认现役调用者为 confirmation owner；复用本文件既有消息块、兄弟顺序和唯一按钮判据，支持实际同级卡片，不复制作者块算法、不伪造 AX 树、不将标题冒作正文。pending 候选 / 动作 Why 以及 P1 维护等待不改。实际标题 / 正文 / 按钮须在同一当前作者消息内；错轮、跨卡片拼接、重复卡 / 按钮、候选 article 伪标题、缺正文、隐藏 / disabled 均须拒绝。首轮失败保持。

**revision 的已证根因**：本次父 run 已 completed，并已保存 canonical 会话；child 首个 Provider 请求却只有 application base 与 scope update 两条，漏了父段 20 条非 base 历史。child 纠错段的原生 call_id 与父段已有值碰撞；提交把真实父历史与 child 段合并后，由现 `RequestIR.validate_call_bindings` 严格返回 `duplicate_call_id`，上层转成 `interaction_persistence_failed`。真实日志显示 BEGIN 后读取会话即 ROLLBACK，尚未 INSERT interaction / child 段 / 候选，不是已证 SQLite 锁或 SQL 约束故障。当前 `AuthoringSession.with_request_view` 在没有本 run transcript 时只放入 `initial_session_history`，而工具入口 `bind_tool_request` 经 `request_ir(snapshot)` 取得 nil，没有消费它；judgment 入口已有消费者。不得换 fixture call_id 或放宽提交检查掩盖真实接续遗漏。

| 补充七问 | 有限实施边界 |
|---|---|
| Contract | 现 AuthoringSession / AuthoringTranscript / AuthoringSessionHistory 的 canonical request view 与本 run 段分离；修订工具首次请求也必须消费真实同会话父历史。 |
| Invariant | 原父消息 / 原生调用字节与来源保留；历史仅供请求、不重复持久化；新段只存本 run；真实 duplicate / orphan、跨作品 / 会话、范围、版本与采纳检查不放宽。 |
| Boundary | 产品仅现 `agent_run_flows/authoring_session.ex` 的工具请求绑定 owner；测试复用 `authoring_session_test.exs` 与 `agent_run_prose_revision_flow_test.exs`。不改 Provider 替身的固定 call_id、不加产品特例、重试、模型提示、数据字段或新模块。 |
| Consumer | `with_request_view` → `bind_tool_request`；nil transcript 且已有真实 initial history 时，以当前 run 的 authorless 段经现 compose 生成请求视图。已有 transcript 沿原路，无历史维持现行为，不从目标补造作者消息。 |
| Proof | 先将真实父 run 经现 bounded flow 提交到同一 session，再从其 TurnResult 启 child；首次请求含父原文与闭合调用，纠错请求保留前缀和失败回执，最终 canonical / trace / interaction 一致且父段未变。故意重新混入父 canonical call_id 的负例仍精确拒绝，持久事实不前进。 |
| Acceptance Driver | 两组测试先独立 RED，再最小实现与相关 GREEN；产品改动后按既有完整后端 / 不变量门禁复验，再冻结新源、同输入 / seed / 预算和新目录补原 revision / reject 场景，最终 pending 与原 scope full gate 绑定最终源码。首轮两场成功及两场失败都保留原身份。 |
| Exploration | 只恢复已有真实历史的供应，不引入新作品事实 / 来源资格，也不改变修订目标或派发权限。 |

两组改动分别由现 owner 承担，测试和原生执行前统一冻结共享源码，禁止在他组运行中改文件。`RequestIR` / `AuthoringCheckpoint` 的严格检查与原 fixture 保持，若新反例不支持上述因果就停止该实现并保留结果；此节不预填修复成功或 R07 PASS。

### 22.5 已修复事实与测试职责整理

confirmation 四文件修复已独审并经 `reject-nodes-green-01` **663 / 663**、exit 0 验证，原 scope 源前后同 `53e0b347…`。产品首次工具历史供应经 `revision-history-green-02` **27 tests / 0 failures**、exit 0 验证，源前后同 `4b179d2f…`；真实父历史完整进入首次请求，纠错前缀、实际 2 Provider / 1 tool、child 仅保存本段、父完整 DB 不变、局部范围外原字节与严格重复编号拒绝均实际通过。两份成功原件各保留本身源码身份，不能互相重签。原首轮四场成败与所有失败原件不回填。

产品只在现 `AuthoringSession.bind_tool_request` 的首次入口消费已取得的真实历史，复用现 authorless / compose / to_request_ir；已有 IR 优先，无历史仍 nil。系统封包最终复用 `RequestIR.system_envelope(run_role: "creation_run")` 的既有默认规则，没有新增提示规则。真实工具说明仍沿现续行投影进入 application_notice；这不等于修复前无历史请求与修复后有历史请求的 system 字节完全相同。

过程证据分列：`revision-history-red-bind-01` 真正命中 nil IR；`revision-history-red-flow-01/02` 分别因新测试前置缺真实章节、测试持久读取注入未开启而未到 child，属于前置失败；`revision-history-red-flow-03` 才实际命中已持久父历史未进入 child，Mix 实际失败码均为 2，不改写成 1。`revision-history-duplicate-control-01` 为严格拒绝对照，实际通过。`revision-history-green-01` 为 26 / 27，持久 transcript 与 SliceVerify 公开日志混用了表示层；日志按既有规则裁掉 provider_state/provider_session，原失败输出又被 inspect 截断，不能凭该轮说其余全部相同。GREEN02 仅对齐这两私有字段，保留其它全量严格相等及父 DB 完整不变；实过后才确认公开表示其余字段与顺序一致，并已补不截断的失败诊断。

**工程预检的真实新阻断**：`preflight-01` 的格式与 diff 检查均为 0，模块规模检查 exit 1：`authoring_session_test.exs` 810 行超过未登记 800 行门槛；`agent_run_prose_revision_flow_test.exs` 1569 行超过既有 1307 + 66 行界限，NEXT 检查尚未到达。不得删除断言、压行或抬 baseline 过门。

**前向测试归属裁决（替换 §22.4 的两个测试落点，生产范围不变）**：新增纯测试文件 `apps/novel_application/test/novel_application/authoring_session_tool_history_test.exs`，模块 `NovelApplication.AgentRunFlows.AuthoringSessionToolHistoryTest`，集中迁入本轮首次工具绑定、真实父子修订及严格重复编号拒绝三例和必要私有夹具。三个文件合计仍为 27 例，所有原断言保持；旧 unit / flow 的原有测试不删。首个消费者是 ExUnit 对现 AuthoringSession / ProseRevisionService / canonical commit 的实链回归，不增加任何产品模块 / API / 字段 / Provider 替身。

存在性审计：现 B81 CP2 session derivation 负责计划 / 使命等专业请求，history 负责 fetch / compose / strip，persistence 负责 snapshot；将真实 Gateway 父子环境分别塞入这些 owner 会混入不同职责。现 support 仅有清理、事件与 compaction，没有等价父子 Gateway harness。选择一个职责集中测试模块，直接复用现 TestAgenticLoopFixtures、Relay、Cleanup；不另造共享测试框架。原例仍使用的局部值构造 / 入口调用可在新模块保留最少必要私有夹具，明确承担有限测试重复成本，不能复制生产运行算法、Provider 实现或 cleanup。预估新模块约 580–620 行，旧 unit 约 761、flow 约 1323；最终以实际模块门禁为准，不预写通过。

迁移后核三例名称、全部断言、原父 helper 与合计测试数，运行同等定向回归和格式 / 规模 / diff / NEXT 预检，再冻结当前源码进入完整 mix check、修后同源四场和原 scope full task_done。此整理只解决本次必要测试的职责与规模，不扩展 B87 产品范围或启动 B89。

### 22.6 修后同源矩阵与原 scope 工程出口

测试职责迁移已实际完成。`test-history-split-green-01` 为 **27 / 27、exit 0**；`preflight-test-split-02` 的格式、diff、模块规模、NEXT 四项均 **exit 0**，两场源前后均为 `bab9dbd49334efb71c70232a02df564d1c2686c52fd0939151f4755cafdb0628`。新测试模块实际 588 行；原两个测试文件分别为 761 / 1323 行，已逐字节恢复到当前 HEAD。迁移前三个完整测试块及 20 个 helper 定义 / 分支的归一内容 SHA 均一致；不存在减例或放宽断言。生产文件 SHA 仍为 `d5bf68e4fa777c445fc6241101bac33a6ba817f1a34324bdb973ac60dd54a6b7`，全部 scripts JS 字节保持，原件见 `preflight-test-split-02/migration-identity.json`。原 663 / 663 Node 与 27 / 27 后端结果各保留原指纹。

**以下为运行前登记，不预填结果。** 本节稳定后停止源码 / 文档编辑，沿原 R07 scope 运行完整 `mix check`，包括其实际 alias 的强制零警告编译、两类 codegen、enum lint、零环、全部后端测试、架构 / ADR 与 I-CACHE；完整静态扫描不能替代这次后端全回归。执行保存在 `full-mix-check-01/`，必须记录真实退出码、日志、owned 清理及前后源码身份。

完整后端通过且当前源码未变后，另冻 `native-preregistration-02.json` / `native-source-before-02.json`，按 **revision → confirmation reject → pending → WR02** 顺序重验原四场。本次重验的理由是首次工具请求这个共同产品入口已修复，同时确认卡消费者已修复；不是只因文档变动循环运行。沿首轮原输入 / seed / 实际 slice / 环境 / 预算，tag 与独立目录改用 `…-20261124-02` / `native-<case>-02`，仍为 slice_verify、0 外部模型、0 人工 / harness 批内重试。每场实际 execution start / finish 绑定原 scope；新失败另存，不能覆盖 01 或手造 summary。

四场分别按真实断言与原 R07 七步 DoD 核定。七字段工具回执、合法 refs / 效果 / 作品 / 版本、原参数拒收与两次有界纠错、候选 / 采纳状态分离、三 wire 原生协议等继承 §18 的现 owner，并由当前完整相关门禁复验；卡片中的旧别名与待对账字段按 VS-00M §6.1 / §6.3 / §12.1 对应现 `submit_tentative_artifact` / rationale / self_report 与 Base / Observation，不能再造同义工具或来源账本。机制四场不代签 R06 / R08 作者语言或三家官方供应商实测。

四场全部实过后，用原 `scope.json`、本次 `b71-authoring-pending` summary 与 `native-pending-02/execution/binding.json` 执行完整 `task_done.sh --scope … --slice b71-authoring-pending --ui-summary … --ui-binding … --top 10`，原件在 `engineering-f0-01/`。完整扫描 / 实际 manifest / 检查 binding 与各 native binding 分列，不以一份工程 manifest 代签其它三场；不使用 quick / skip、不重新 begin 缩小范围。**在这些实际结果产生前，R07 继续 NOT PASS，B87 / R06 / R08 状态与 B89 deferred 保持。**

### 22.7 正式验收出口的实际阻断与有限修复

`full-mix-check-01` 已在冻结源 `03a5d545453e88cfa05191faee5a3ae408a942ddf8c69181517d3be0e9a67ed4` 上实际通过：**3835 tests / 0 failures，exit 0**，其余实际 alias 检查也为 0；owned 已回收，源码前后相同。其测试排除项仍按现仓库配置，不代签外部模型。矩阵 02 的 revision 已 **64 / 64、exit 0、binding passed**；独审 `native-revision-02/independent-revision-review-foundation.json`（SHA `13601f056a1fa4e24c5eb23fcfda14752ae973b02da9cbaba4daa79c898b5dab`）确认真实父历史、两次有界调用、child 段不复制父历史、局部范围外字节、候选未采纳与 child Why 零副作用。本场只有修订受理回执，`state_trace_refs=[]` 合法，不能声称已采纳。

`native-reject-02` 的真实 driver 已完成 reject、Why 与恢复；内层 driver / runner 均 exit 0，但正式 `native-b71-checks.json` 和 `summary.json` 均未生成，外层因缺输出而 exit 1，binding 未成立。源码前后未变。根因是现 `tauri_slice_verify.sh` 在 confirmation 等前置停机分支直接调用 EXIT trap 的 `cleanup`；该函数最后 `exit "$original"`，使后面的正式 verifier 永远不可达。不能以 batch 打印的 PASS 或 `native-ui-complete.json` 代签。另一个现有合同缺口是 confirmation summary 未输出 `task_done_check` 必需的 `all_checks_passed`。pending02 / WR02-02 尚未启动；02 全部原件不补写、不重算，01 也保持原样。

| 补充七问 | 有限实施边界 |
|---|---|
| Contract | 现 runner 停机所有权与现 confirmation verifier / summary 输出合同；正式验收必须实际执行并产出本次报告。 |
| Invariant | 原失败码、清理失败优先级、R01 失败前采集、owned 全树回收、严格 binding 规则保持；清理失败和判据失败都不得变成成功。 |
| Boundary | 仅现 `scripts/tauri_slice_verify.sh`、`scripts/lib/native_ui/authoring_confirmation_evidence.mjs`、`scripts/tauri_slice_verify_provider_stream.test.mjs`、`scripts/lib/native_ui/authoring_confirmation_evidence_io.test.mjs` 四文件；不改产品、batch PASS 条件、task_done 门槛或既有 fixture。 |
| Consumer | 同文件抽出现有可返回资源回收，EXIT wrapper 仍负责退出；confirmation / memory-detail / auto-maintenance / answer-mode 既有前置停机分支成功返回后继续正式 verifier。summary 在作者可见检查已并入后，从最终 failed 计算真实布尔值。 |
| Proof | 实际 shell 子进程证明回收成功后 verifier 可达、回收失败不可继续 / exit 0、verifier 失败码保留、原失败码及 R01 先采后回收保持；正式 IO 正负例分别输出 true / false，失败不得形成成功绑定。 |
| Acceptance Driver | 定向 RED / GREEN 与相关预检，独审后统一冻结；新 `full-mix-check-02`、`native-preregistration-03.json` 与新 03 独立目录按 **reject → revision → pending → WR02** 顺序完成原四场，再使用原 scope 与 pending03 的真实 summary / binding 执行 §22.6 所登记的 F0 全门禁。 |
| Exploration | 无新增作品事实、来源资格或语义评分；只恢复已有正式验收链，B89 继续 deferred。 |

存在性审计裁决为 **reuse**：保留现 shell owner、资源回收调用及两个现测试 owner，不新增生命周期框架、报告 writer、入口或模块；只分离“回收后返回”和“EXIT 最终退出”两个已有责任。共享前置停机的四种 journey 用当前机制测试覆盖，不增加本轮原生矩阵场次。新矩阵保持原输入 / seed / slice / 预算与 0 外部模型、0 人工 / harness 批内重试，原 scope 不 reset / 不缩小；新的 source identity 如实记录。**此为修复前登记，尚未预签实现、03 矩阵或 R07 PASS。**

### 22.8 修复交接与原连续拒收终局的现役入口补证

§22.7 四文件修复已完成并经独审：`reject-verifier-red-02` 为 **41 总 / 31 通过 / 10 失败，exit 1**，均到达目标反例；`reject-verifier-green-01` 的 14 文件相关回归为 **734 / 734、exit 0**，owned 已完整回收，源前后同 `6b82990ac1a667a8dab89a8f54b0de4655828d3bb365ceba0dc6eb40c615c847`。RED01 最后一例因新 AX 文件名不在现扫描集合而未到目标，原件保留；RED02 复用既有 `02-card.text.txt` 才命中，未扩 scanner。GREEN 相比 RED02 仅两个实现 owner 改变，反例未改绿。

`reject-verifier-preflight-01` 实际 exit 1，只是全局 diff 检查发现两测试及本总文档三个 EOF 空行；其余六项语法 / 规模 / NEXT 均通过。两测试随后各只删末尾一个 LF，字节证明与最终四文件 SHA 在 `reject-verifier-handoff-01/handoff.json`（SHA `4031112cdef03480d6e203562b5c8005f983a6600a255e73758a47777d1cbe0f`），其余源不变；本次登记同时收齐主文 EOF，原失败预检不改写。全部执行已终态，之后统一预检及完整后端，不为末尾空行另刷 734 结果。

**原要求复核。** §18.3 / §18.7 还登记了真实入口的连续拒收终局。原四场中的 WR02 / revision 是首次拒收后第二次纠正，不能代签连续拒收后终止。现严格机制测试已经覆盖两次上限、末次 retryable=false 和零派发；本次仍补真实页面证明，不通过改签收文案移除这一剩余项，也不把它转交 R08 / B89。

| 补证七问 | 现役复用与有限边界 |
|---|---|
| Contract | 原 R07 有界纠错、真实终局与可恢复反馈；保持既有两次判断窗口和权限 / 预算。 |
| Invariant | 两次原非法参数均机械拒绝，终局不可宣称执行成功，不产生候选 / 采纳 / 创作写入；后续独立正常输入可恢复。原失败调用、最后回执及页面状态必须互相对应。 |
| Boundary | **零新增产品 / fixture / driver / verifier 源码**。复用现 `au01-frame-validation-friendly-error`、`SliceVerify` 的 `AU01BADFRAME` 刺激、B40 family driver / evidence 与原 seed；本次仅运行编排、原始采集和独立核验。 |
| Consumer | 现 `tauri_slice_verify.sh` 的 B40 native family 外部驱动入口；ready 后由 `native_b40_family_drive.mjs` 发坏输入与恢复输入，完成后 runner 进入 `native_b40_family_evidence.mjs` 正式 verifier 并退出。 |
| Proof | 正式 summary / 本场原 scope binding 外，独立核两次真实 Provider 请求与非法响应、同一回合的 validation / 预算 / Trace / 运行终态、零业务派发与 Canon 边界、实际失败提示及下一轮恢复；不能仅凭界面文字或浅层总分签收。 |
| Acceptance Driver | 仅一场 `r07-terminal-20261124-01`，2 次作者输入，0 外部模型、0 人工 / harness 重试；ready 上限 300000ms、owned 总上限 900000ms，内层原 input / ack / turn / maintenance / idle 的 30 / 30 / 120 / 180 / 120 秒不增。 |
| Exploration | 不新增模型语义评分或作品事实；只是用已有固定非法刺激证明原接收器真实失败后的状态和恢复。 |

存在性审计裁决 **reuse**：场景和两段输入已在 `scripts/native_b40_family_evidence.mjs`，非法 fixture 已在 `apps/novel_agent/test/support/provider/slice_verify.ex`，默认 seed 为 `scripts/seed_au03_long_session_compression.exs`，当前作者材料选择已有明确消费者。原输入逐字保持：坏轮“AU01BADFRAME：请模拟创作引擎产出带禁止语义的 frame，工作台应拦截并友好提示。”；恢复轮“frame 校验失败后继续聊一个雨夜开场的悬疑气质。”。不新建 wrapper 文件；在现 `test_env` owned 生命周期内编排两个已有入口，等待真实 `native-driver-ready.json` 后才起 driver，并等待 driver 与 runner 都终态。原 transport proxy 必开，保留原始 WS / HTTP / Provider 证据。

正式输出为现 `writeNativeSummary` 生成的 `summary.json`：surface=tauri、driver=ax-native-system-ui、实际 slice、all_checks_passed=true；`native-ui-complete.json` 只作独立 driver sidecar，不能替代 summary。现 checker 不变，新增独审若发现深层不变量失败，仍不得以正式浅层报告通过替签。

本节稳定后冻结 `native-preregistration-03.json`：原四场的输入 / seed / 预算均不变，加入以上唯一终局补证，顺序为 **reject → terminal → revision → pending → WR02**；终局用 `native-terminal-01/` 与实际 AU01 native 目录，另外四场仍为 03 独立目录。统一预检、`full-mix-check-02`、五场各自真实 start / finish / binding 及独审满足后，才进入 §22.6 的原 scope `engineering-f0-01`，以 pending03 真实 binding 作工程入口。新增第五场是补齐 §18 的原剩余证明，不是扩展共享清理四 journey 的产品验收。**此处只登记，尚未预签新场景、F0 或 R07。**

### 22.9 R07 原范围机制签收与最终交付身份出口

**本节原拟完整签收曾因 §22.10 的漏项被撤回；补修后的当前签收见 §22.11。** 以下五场、机制正负例、独立原件与原 scope F0 工程结果保持当时事实；取消标题在该轮尚未闭合，这些历史成功不能自动代签完整任务。R06、R08 与 B87 / Issue #4 仍为 NOT PASS，B89 继续 deferred。§18 与 §22.1–§22.8 的失败、前置错误和未执行记录保留历史身份，不改绿。

#### 已实际完成的 F0

统一冻结源为 `372decc01a428c3519144e3d4ad50291a2a05480375d8aae06839fbdd0be2c3c`，HEAD `1fee5e56136d217c3ce9fb1e9815633ac4eba8b4`。预注册 `native-preregistration-03.json` SHA 为 `9a13545a4cab592deb43a9af5a7c46ca14475cd2f31600de442aa2b5640fb40e`；以下接续目录均位于 `artifacts/slice-verify/b87-r07-20261121/resume-20261124-01/`。

| 实际场景 | 本次正式结果 | 接续目录与核定边界 |
|---|---|---|
| 作者拒绝确认 | **11 / 11 required；2 项 NA；exit 0** | `native-reject-03`；唯一实际拒绝、CANCELLED receipt、child 零 Provider / 工具 / steps、动作 Why 与恢复。重复分支因按钮已不可操作而未发送第二请求，不扩大为后端重复请求实测。 |
| 连续拒收终局与恢复 | **29 / 29；exit 0** | `native-terminal-01`；真实两次非法响应、预算耗尽后终止、末次 retryable=false、零业务派发 / 候选 / 采纳 / Canon，下一独立正常输入恢复。 |
| 局部修订 | **64 / 64；exit 0** | `native-revision-03`；真实父历史进入 child 首请求、原 call 有界纠错、局部范围外字节、候选未采纳和 child Why。 |
| 待采纳与动作回放 | **89 / 89；exit 0** | `native-pending-03`；真实采纳四向 state refs / receipt / Canon、生成及动作 Why 零额外调用 / 写入、放弃、重开与追问。 |
| 使命纠错及候选恢复 | **14 / 14；exit 0** | `native-wr02-03`；首次拒收后纠正、真实 Writer、候选与执行状态、Why、恢复。 |

五场各有运行前真实 execution start、正式 summary、实际日志 / exit 和 `execution/binding.json`，全部 binding passed、errors=[]、源码前后同 F0；owned 均已完整回收。全程 slice_verify，0 外部模型调用、0 人工补发、0 批次重跑。reject03 首次 Why 面板等待超时后，实际触发了 driver 既有的有界 UI 取证重试，随后真实 Replay 成功；该过程保留于日志与独审，没有补发作者拒绝动作或模型调用。先前“0 人工 / harness 批内重试”的概括不能理解成所有内部 UI 动作均未重试，冻结预注册与实际记录并列保留。03 的成功不覆盖 01/02 失败；它们分别由已登记的实质修复产生新的证据身份。

独立终局审阅为 `native-terminal-01/independent-terminal-review-adversarial.json`（SHA `d4c9ae86d981ff4336da98f8b1e63eabd7c71fb6e5682c7a2a4069765807f00a`）：坏轮两条原响应逐字相同，第二请求保留首请求完整前缀并追加真实失败 pair；最终持久配对为 `call_judgment_decision:2`，原 provider_call_id 不变，budget=2 / count=2 / retryable=false。坏 run failed/stopped、execution_steps/tool_calls=0，恢复新 run 仅一次 Provider 后 completed/stopped；wire / DB 与实际失败、恢复截图逐项一致。因此 §18 登记的连续拒收终局页面缺证在本场闭合。

独立拒绝审阅为 `native-reject-03/independent-reject-review-foundation.json`（SHA `c7088b7a46e5e354d0458c2cc80568b93792e8b292647a96599bbfdb871bb337`）。正式 summary 的 required 11 项全 true、failed=[]；C7 / C12 是 reject 模式下的 null / NA。root 原派生 result 的 `failed_checks` 将这两个非必需 null 误列，原派生文件保留，按正式合同和独审解释，未改正式报告或门槛。拒绝前已有四次父规划 Provider，拒绝后的 child 实际为零；历史 WAITING 记录保留，由真实 CANCELLED 决策关闭当前动作。WAL 文件存在但为 0 bytes，SHM 保留；封存后只读核库，不删除旁车。

revision02 的独审及 pending01 的独审各保持原 source / 原场身份（见 §22.3 / §22.7）；03 在共同产品与 harness 修复后重新执行并独立绑定当前源，不能把旧独审改签成 03。从末次 734 / 734 Node GREEN 到 F0 统一源仅有两个测试 EOF 与主文登记变化，字节链见交接原件；当前 `preflight-final-source-01` 八项全部 exit 0，`full-mix-check-02` 为 **3835 tests / 0 failures、exit 0**，均源前后不变。全量后端仍按仓库配置排除 integration / real_llm，不伪称官方供应商已测。

`engineering-f0-01` 已实际 exit 0，完整静态扫描 passed；原 scope manifest 为 `artifacts/slice-verify/task-completion-20261124T073611Z-87169/manifest.json`，SHA `8adfd2f69fd93d8a85cf0189f20751626534e854a1bd1b3b57325cbff58849ad`，status=completed、static_scan_mode=full、ui_required=true，绑定本次 pending03。其 task_acceptance=not_asserted 按原义保留：工程门禁只证明工程执行，任务签收由本节逐项事实决定。原 scope id / SHA 未变，历史 R09–R16 八个 missing 标记仍保留，未重新 begin 或缩小增量。

#### 原七步 DoD 的完成映射

| 原步骤 | 当前真实 owner 与完成证据 |
|---|---|
| 1. Schema / 互斥 / 组合 / 版本 | 现 JudgmentToolContract / JudgmentDecisionToolContract / ToolArgumentSchema 同源校验，operation / plan / schema 正负例经当前完整门禁；当前版本为 b26-tools-v8，§18 的 v6 是当时事实。 |
| 2. 真实引用 / 作品 / 版本 / 目标 / 效果 | JudgmentProtocol、RequestIR、现 PendingArtifact / 章节索引 / AdoptionBoundary / Freshness；未知或带说明 ID、跨作品、坏 ref、未来 / 失效来源与过期采纳严格拒绝。 |
| 3. 建议到实际执行 / 候选 / 采纳分离 | NativeToolExchange → Toolbox / TraceWriter → TurnResult / Replay / AgentRunState；五场按真实 execution_counts、receipt、state refs 和持久事实区分，不以 schema passed 当作执行或采纳。 |
| 4. 有界纠错 / 非法组合 / call 闭合 | 现两次窗口、RequestIR / Checkpoint 严格校验及原组合 / 重复 / 未闭合负例；WR02 / revision 的纠正成功与 terminal 的连续拒收终止分别实测，不扩大原目标 / 权限 / 预算。 |
| 5. 七字段真实回执 | 现 RequestIR.Projection 从 canonical observation / validation_result 派生七字段，真实 call 与预算快照严格对应；失败、末次不可重试和无历史 null 不改成成功。 |
| 6. 候选原参数 / 范围 / 来源 | 现 ToolOutputContract / Real → Adapter → Assembler / Adoption 严格闭合；VS-00M 对账后的实际 `submit_tentative_artifact`、rationale、self_report、task / scope 材料、Base / Observation 承担原目标，不重复注册旧 prospective 别名或平行账本。 |
| 7. content / decision / 三 wire | 当前冻结合同允许 nil 或空串，非空与纯空白双正文整次 provider_response_invalid，最多两次；decision 仅在应用派生。Chat / Responses / Anthropic 各按自身 SSE / 终态 / call 关联机制复验。Responses / Anthropic 的 eventsource 注入与 Chat loopback 反例不是三家官方供应商实模。 |

本签收覆盖 R07 的接收、执行事实、采纳与回放机制。R06 作者语言、R08 目标 / 范围 / 来源语义、R18 长篇质量、B89 后继授权能力及官方供应商实测仍由原 owner 负责，不能从这些机制分数外推。

#### 原拟最终文档身份出口 F1（尚未启动，先由 §22.10 补修）

本节和顶部 / NEXT 是 F0 实过后的状态回填。停止写源后，先保存 `f1-documentation-identity.json`，逐项证明 F0 → F1 **仅本总文档与 NEXT 两文件改变**，其它 Git-visible 字节 / 模式及原 scope 历史条目完全相同。F0 五场、全后端和独审保留 F0 身份，不重签为新 source。

随后另冻 `native-preregistration-f1-01.json`，只运行一次当前源 pending 场景 `r07-pending-20261124-f1-01` / `native-pending-f1-01`，形成真实本次 start / finish / binding，再沿原 scope 运行完整 `engineering-f1-01`。仍为原输入 / seed / 预算，0 外部模型、0 人工补发、0 批次重跑；driver 原有的有界 UI 取证预算保持，任何实际内部重试均据实记录。只改文档无需重新跑五场或全后端。

本段不预填 F1 成功。真实 F1 结果、manifest、文档差异证明、分组提交 / 推送与最终源码字节等价核账统一写入接续目录 `delivery-final-01.json`，之后不为补记其终态再次改变 Git-visible 文档。任一真实失败必须保留并在交付说明中明确。普通提交分为产品历史接续与新测试、现原生 harness 与回归、任务状态文档三组；提交后证明文件字节 / 模式与 F1 受验源相同，不宣称在新 commit HEAD 上重新执行过旧证据。

### 22.10 签收复核发现的取消标题漏映射与有限补修

**本节记录补修开工时的撤回：§22.9 的完整 R07 PASS 推论撤回，当时恢复 NOT PASS、6 / 12 批签收；当前结果见 §22.11。** 五场正式结果、F0 工程通过和已证零执行 / 真实回执继续有效；工程成功不能覆盖原范围中漏核的作者可见状态。当时最终 F1 尚未启动，也没有发生本轮提交 / 推送。本节先解决原缺口，再重新签收与登记最终身份出口，不将其转给 R06 / R08 / B89。

根因已经亲核：reject03 实际 Replay `trace_summary.decision_type=cancel_waiting`，behavior.next_status=CANCELLED、child cancelled/stopped，原 Why 截图 / AXHeading 却为“处理中”。现 `WorkspaceChat` 取得 Replay 后用其 trace_summary 更新视图，并直接以 `decisionLabel` 作为 Dialog.Title；`traceSummaryView → displayName('decision', …)` 查现作者显示名表，SSOT 与生成物均缺少已经存在的 cancel_waiting，于是落入 decision 域 fallback“处理中”。这不是 run 再次开始，也不是普通栏目标题；已知 unknown 本身有“已记录”，不能据此替错误标题辩护。§17.5 已把此类 Why 状态问题归 R07，必须同批闭合。

原证据保留：`03-why.ax.json` SHA `056d5200e3ea6e1ac33d89bacce44aaea94e6a16c69fc259381e359817314e89`，真实 http-11 Replay body SHA `a8258418a942486d245b84d78f4e31b23c9316440ba657460f94bf5d1be884ac`。原 reject03 独审的“非阻断 / PASS”推论在本节明确撤回其支持完整 R07 签收的部分；不修改原审阅文件，原 receipt / Canon / Provider / 终局等实测事实仍按原件成立。

| 补修七问 | 有限边界 |
|---|---|
| Contract | 现作者显示名 SSOT 与系统 TraceSummary 展示；已经取消的真实决策必须显示“已取消”。不改模型原叙述。 |
| Invariant | 原 cancel_waiting / CANCELLED / run状态 / Replay 字节与调用数不变；只把既有真实决策投影为正确作者标题，不能修改通用 fallback 掩盖缺登记。 |
| Boundary | 仅 `docs/design/schemas/author_visible/display_names.json`、现两个生成物 `apps/novel_common/lib/novel_common/author_visible/display_names_gen.ex` / `frontend/src/generated/author_visible/displayNames.ts`、现 `frontend/src/lib/__tests__/traceSummaryView.test.ts`。不新增状态、API、工具、组件或平行映射。 |
| Consumer | 现 codegen 的双端生成链与 `traceSummaryView / WorkspaceChat Dialog.Title`；已取消字段来自真实 Replay，不从说明文本猜测。 |
| Proof | 真实 cancel_waiting 形状的 view 回归先 RED，修后标题必须为独立期望“已取消”；现 unknown / 合法其它决策及 fallback 保持，codegen 双端严格 check、相邻回归与前端完整检查通过。 |
| Acceptance Driver | 全源稳定后完整 mix check、新 04 四场与终局02保持原输入 / seed / 内层预算、0 外部模型 / 人工补发 / 批次重跑；既有有界 UI 取证动作如实记录。新 reject 必须独审真实 AXHeading=已取消、同动作 Replay / CANCELLED / 零执行与恢复，不以旧 11 项报告代替标题断言。随后原 scope 新 `engineering-f0-02` 全门禁。 |
| Exploration | 无新作品事实或语义评分；既有系统取消结果的忠实展示，属于 R07 原作者可见执行状态。 |

存在性审计为 **reuse**：补的是现有 cancel_waiting 的显示名登记，不是新增协议 enum。源头只有 display_names.json；前端 / 后端生成物同步其同一 source_hash，不手写第二张转换表。所有源文件仍经带 revision 的编辑工具修改；CLI 执行只读 `mix codegen.author_visible --check`；前端生成器没有 --check 且会无条件写源，因此只复用其纯渲染算法与现 Prettier 配置做全文精确对比，不直接运行写源生成器。既有 734 Node 与两次 3835 后端、五场 03 / terminal01、F0-01 均封存各自 source，新的结果另存。**补修与补验实过前，不重新签 R07。**

#### 22.10.1 同一显示名来源的有限遗漏闭集

cancel_waiting 窄修已真实通过：`why-cancel-label-green-01` **28 / 28**，完整 `why-cancel-label-frontend-check-01` 为 **58 文件、594 / 594**，格式 / 类型 / lint 均通过；`why-cancel-label-preflight-01` 六项均 exit 0。源前后同 `3a1f0b467956b89b05ffc3cb2fe315b0e767e253e0f96c03655490b1c6b31f87`，全部 owned finalized。双生成物 source_hash 为 `caf63c6af9a7a1ea541b94f080e6bf71566ed21772c587f30c4eda091ec8a43b`。这些结果仅证明该补项，未据此重新签整批。

随后只读核现 trace_summary 的直接构造、动态 merge、TraceWriter 映射与持久 DecisionTrace → Replay，共定位 28 个相关生产文件；除已修项外，确认以下 **12 个当前应用固定码**同表缺登记。它们已有真实消费者，均非模型自由叙述或未来功能。为避免逐例漏补，本次在原四文件内一次补齐这份闭集，字段 / 行为 / 状态 / 通用 fallback 不变。

| 当前真实码 | 生产事实 / 既有 owner | 独立作者标题期望 |
|---|---|---|
| agent_run_allowed | TraceWriter 对现 allow_agent_run 的映射；许可尚不代表执行完成 | 允许开始创作 |
| author_confirmed_action | AuthorActionDecision 的作者确认与关闭等待；工具 / 写入 truthfulness 均 false | 已确认操作 |
| gate_blocked | ToolConfirmation 在作者确认后重裁决仍阻断，未执行 / 写入 | 本次操作未执行 |
| run_failed | AgentRunServer 的真实失败 / 可恢复终局 | 本轮未完成 |
| plan_budget_shortfall | AgentRunServer 的步骤额度不足、等待作者调整 | 本轮执行额度不足 |
| adopt_persistence_failed | AdoptionWorkflow 的保存失败 / failed_recoverable | 保存失败 |
| cancel_confirmation | AdoptionWorkflow 取消采纳确认，草稿仍 pending、未覆盖正文 | 已取消确认 |
| discard_artifact | AdoptionWorkflow / PendingArtifactWorkflow 实际放弃待采纳内容 | 已放弃待采纳内容 |
| edit_then_accept | AdoptionWorkflow 按修改意见实际采纳，具有真实 state refs / receipt | 修改后已保存 |
| revise_from_findings | ProseRevisionService 已组装修订候选，仍 tentative、未自动采纳 | 修订稿待采纳 |
| chapter_structure_maintenance | PendingArtifactWorkflow 的维护拒绝与待采纳计划共用码，经 TraceReplayService 投影；不能统一写已完成 | 章节结构维护 |
| character_profile_revision | PendingArtifactWorkflow 的资料无变化与待采纳修订共用码，经 TraceReplayService 投影；不能统一写已修改 | 角色资料核对与修订 |

此表是现显示源的补齐与测试独立期望，不成为第二运行 enum 或字典。仅写回原 SSOT 并按原算法同步双端生成物，现 traceSummaryView 回归分别证明上述标签及既有等待 / unknown / fallback 对照；先保留真实 RED，再 GREEN、完整前端和原只读预检。后三种主题 / 许可类标题不冒称执行完成，失败类不冒称可以无条件重试，修订候选不冒称已经保存。

**明确排除**：`author_action` 是缺字段兜底，当前有 trace_ref 的真实动作生产者均显式给 decision_type，未找到本次业务产物；不将它伪装成已发生分支。AgentNextStepDecision 的 execute_step / goal_satisfied / await_author / no_progress 是内部下一步状态，不作为这些 trace_summary 决策输出，亦不加入。没有新增治理框架、公共协议或 B89 功能。

七问沿 §22.10：Contract / Consumer 扩到上述已有生产者的同一展示责任；Invariant、四文件 Boundary、真实原件 Proof、原预算 / 五场 Acceptance Driver 和无新增事实的 Exploration 均保持。此轮源码稳定后才运行既定 full-mix-check-03、04 四场与 terminal02、原 scope F0-02；这些尚未启动，没有重跑正在执行的批次。任何新增失败仍另存，不回填此前 28 / 594 或旧五场。

### 22.11 R07 原范围最终核定与交付收口

**核定：R07 原范围 PASS；B87 仍 doing / NOT PASS。** §22.10 的取消标题漏项及同一显示源的有限遗漏闭集已补齐，重新完成五场真实原生、独立审阅与原 scope 完整工程门禁。R00–R05 与 R07 合计 **7 / 12 批**在各自范围签收，只表示批次数量；R06 / R08 未通过，R17–R19 前置仍未满足，B89 继续 deferred。旧 01/02/03 的失败、缺证和 §22.9 签收撤回事实保留。

#### 已实际完成的新 F0

本次统一源为 `096577cd8b9a906f986c70374b80832a3cbaab0af5ec5e2248d4c1a582a4ef26`，提交前 HEAD 为 `1fee5e56136d217c3ce9fb1e9815633ac4eba8b4`。原 R07 scope id / SHA 和八个历史 missing 条目未变。新预注册 `native-preregistration-04.json` SHA 为 `ca1a23576069ebf63a7cd3ad40f6308d4dc9e1ee93eb4b3f07da3fe836996ecb`；以下接续目录均在 `artifacts/slice-verify/b87-r07-20261121/resume-20261124-01/`。

显示修复仍只有原 SSOT、双端生成物与既有 view 测试四文件；两端 source_hash 均为 `88e1bf77bf54bddaf096a81a1f7f13ca5dabc6dcf7c133a57ea007ffe5787a62`。真实 RED 保留：取消标题 1 项失败、其余 12 码分别失败；GREEN 为 **40 / 40**，完整前端为 **58 文件、606 / 606**，格式 / 类型 / lint 及六项只读预检全部通过。独审确认 RED 到 GREEN 测试未改，生产差异仅为登记项和生成哈希，通用 fallback / unknown 不变。`full-mix-check-03` 实际 **3835 tests / 0 failures、exit 0**；这些新检查均源前后不变，后端仍按原配置排除 integration / real_llm。

| 新场景 | 实际正式结果 | 原件与核定内容 |
|---|---|---|
| 拒绝确认 | **11 / 11 required；2 NA；exit 0** | `native-reject-04`；实际 Why 标题“已取消”，同动作 Replay / CANCELLED receipt / child stopped 对齐，拒绝后零 Provider / 工具 / steps / Canon 变更。 |
| 连续拒收终止及恢复 | **29 / 29；exit 0** | `native-terminal-02`；两次非法响应、末次不可重试、零业务派发 / 候选 / 采纳，下一独立正常输入恢复。 |
| 局部修订 | **64 / 64；exit 0** | `native-revision-04`；父历史进入 child 首请求，真实 call 纠错、范围外字节与候选 / 采纳分离、Why。 |
| 待采纳与动作回放 | **89 / 89；exit 0** | `native-pending-04`；真实采纳回执 / state refs / Canon、生成及动作 Why、放弃、重开与追问。 |
| 使命纠错及候选恢复 | **14 / 14；exit 0** | `native-wr02-04`；原参数拒收与纠正、真实 Writer、候选状态、Why 与恢复。 |

五场全部 binding passed、errors=[]、源码前后同本次 F0，owned 全部 finalized / scope_removed。场景输入、seed 和既有内层预算保持；0 外部模型调用、0 次人工补发作者输入、0 整批重启。reject04 的 Why 首次面板等待超时后发生一次既有有界 AXPress 重试，最终仅发出一次 Replay GET；此 UI 取证恢复不隐去，也不计成再次发送作者拒绝。

`native-reject-04/independent-reject-review-foundation.json`（SHA `30db312454555d7f8b9a56ad06b3fbe04bfea62ea00aee52c098c903978f16b9`）亲核截图、唯一 AXHeading“已取消”（AX SHA `9720883b158e68b3ff0f4fa591c71c504f0e3f367abc431e319bf925010435bb`）、实际 HTTP Replay、DB 与恢复，31 项跨源断言全真。39 份原件封存前后 SHA 不变。合法取消回执 0→1，八表 Canon 不变；恢复后 works 行哈希变化而 Canon 哈希不变，不能写全库字节不变。重复分支因动作已不可用而未发送第二请求，不外推为本场后端重复请求实测。

`native-terminal-02/independent-terminal-review-adversarial.json`（SHA `7a81f9787a17ebe9e3ab9793c7b416cd0b8576b2e959ea424139d5e1ab074ed1`）独立核两条实际非法响应、第二请求完整前缀和真实失败 pair；末次 budget=2 / count=2 / retryable=false，坏 run failed/stopped、Provider=2 / tool=0 / steps=0，恢复新 run Provider=1 后 completed/stopped。实际截图 / AX、wire / DB 和零候选 / 采纳 / Canon 对齐，55 份审阅输入 / 控制原件 SHA 不变。两场独审仅签各自有限目标；R07 全部七步 DoD 由 root 结合 §22.9 的现 owner 映射、当前完整检查与五场逐项核定。

`engineering-f0-02` 已实际 exit 0，原 scope 完整静态扫描 passed，manifest 为 `artifacts/slice-verify/task-completion-20261124T083259Z-2353/manifest.json`（SHA `7da816b01fa4c927ed66eb352c465500af5aa9e8caa3165d1d1e2b7e475b957e`），status=completed、static_scan_mode=full、ui_required=true，绑定 pending04。其 task_acceptance=not_asserted 按原义保留；工程执行证据与本节任务核定分开记录。R06 作者语言、R08 目标 / 范围 / 来源语义、R18 长篇质量与最终官方供应商实测保持原归属。

#### 最终文档身份与提交出口 F1

本节及顶部 / NEXT 是上述实过 F0 的状态回填。停止写源后，以 `f1-documentation-identity.json` 逐项核 F0→F1 仅本总文档与 NEXT 两文件变化，其余源码 / 模式及历史 scope 条目相同；五场、后端和独审保留 F0 身份。另冻 `native-preregistration-f1-01.json`，只运行一次当前源 pending 场景 `r07-pending-20261124-f1-01`，取得真实 start / finish / binding 后沿原 scope 运行完整 `engineering-f1-01`；保持原输入 / seed / 预算与现有有界 UI 取证规则。

本段不预填 F1、提交或推送成功。它们的实际结果、manifest、文档差异证明、源码字节等价和远端 HEAD 核账统一封存为 `delivery-final-01.json`，随后不为补记终态再次修改受验文档。正常提交分四组：产品历史接续与新测试 2 文件、作者显示名与回归 4 文件、原生 harness 与回归 13 文件、主文 / NEXT 2 文件。提交后核文件字节和模式等于 F1 受验源，不声称旧检查在新 commit HEAD 上重新运行。

**后续主线**：R06 按 §17.5 先核能够解释首次合法技术化叙述的源头责任；R08 按 §19.51 / §21 保留事实夸大、T1 歧义自选与 P2 未交付等有限剩余项，原三轮仍是关键验收依据。P1 采集缺证已由 §21.3 的新证据闭合，四项辅助维护核账留现 B28 owner；历史 UNKNOWN / 失败不改绿。R06 / R08 各自通过后再进入 R17→R18→R19，B89 不构成其前置。

## 23. 批次再核定与 R08 复合错误反馈接续（2026-11-24）

### 23.1 当前事实与有限目标

从 `a48aba3b67f38ed4549ffc4294e2683d4a87a8cf` 开始，本地、上游与远端一致，工作区干净。按愿景、原任务卡、Git 历史和最终交付原件再核，维持顶部 **7 / 12 批按各自范围签收**；R07 F1 的真实工程/原生及四组提交已完成，不能把 §22.11 实测前冻结的出口文字误读为尚未执行。R06 / R08 未通过，R17–R19 尚未开工；B89 继续 deferred。原三轮、具体语义反例及历史失败不删不降标。

本次只推进 R08 的已证机制缺口：P2 原 Writer 第一次响应同时缺少候选 title、使用不具知识资格的作者消息引用；接收链先遇 schema 失败就返回，未对独立可核的引用资格反馈。第二次补齐 title 却沿用同一引用，才得到 used_context_refs_invalid，原两次交换预算耗尽。安全拒收是正确结果，但不完整的首次反馈降低了合法纠错机会。修复目标是同一响应的独立错误一次回流，不改原输入、引用资格、模型预算或语义验收标准；不能承诺该修复足以使模型必然完成排版。

实施前已由 `task_done --begin` 封存 `artifacts/slice-verify/b87-r08-20261122/feedback-20261124-01/scope.json`，关联原 R08 卡；这是有限接续范围，不替换原 scope。开始编译 `mix compile --warnings-as-errors` 成功，未调用外部模型。当前 R06 反例仍没有足以同时解释 C9 和 WR02 的已证新修复；不为推进状态新增术语过滤、改写作者原文或重跑旧样本刷绿。

### 23.2 七问、查重与先验验证

| 七问 | 本次边界 |
|---|---|
| Contract | VS-00M §6 的候选接收与新增完整反馈裁决；复用 CreativeProviderResult.errors、现 validation detail/message 与 NativeToolExchange 原调用闭合。 |
| Invariant | 不合格候选不发布；合法来源只来自本次真实 Base/Observation；原字节、call_id、两次实际交换上限及末次 failed/retryable=false 保持。 |
| Boundary | 现 CreativeProvider.Real、既有 creative_raw_contract_test、当前契约和任务导航；B28/B33 证据消费者本次只读审查。不得改模型配置、Schema 必填项、引用资格、应用 Gate 或 B89。 |
| Consumer | 真实 Writer 的 submit_tentative_artifact 失败回执及下一次同交换请求；最终工作台候选/采纳链保持原消费者。 |
| Proof | 原 P2 两次原始参数及回执；真实 Real.generate_with_session 正反例，首次复合失败一次回流、第二次纠正成功、末次仍坏完整拒收、坏容器不推断资格、无副作用/原字段保真。 |
| Acceptance Driver | 复用原 B28 P2 Tauri 场景，原作者输入/seed/runtime，前向冻结一批一次输入、零人工或 harness 重试，合法候选时按原场景一次采纳；新证据不覆盖旧 FAIL。 |
| Exploration | 不新增材料、探索面或引用集合；直接消费当前 actual_request 的现有资格。 |

**存在性审计**：CreativeProviderResult 已有 errors 列表；NativeToolExchange 已接受 feedback 的 reason_code/detail/message，并按原 call_id 封存回执和有界纠错；RequestIR.validate_used_refs 已是唯一资格 owner；ToolOutputContract 已有原始 self_report 形状校验。决策为 **reuse / refactor-and-retire**：在 Real 原接收责任内组合独立错误，退役仅 status=:ok 才查引用和反馈只取首项的漏报路径；不复制引用规则，不新增模块、领域实体、表、工具、外部 API、状态或重试循环。

强反例先固定：arguments/self_report/refs 形状不合法时不把引用当已知；省略可选声明不补造 used=[]；合法 Base 与实际 Observation 不误拒；仅修一项的第二次输出仍应失败；结构/来源错误期间应用 validator 不运行；正常单错误码及合法正文原字节不回归。先补能打红的真实接收入口用例，再实施与检查；工程绿灯、确定性接线和真实语义分别记账。

本次 P1 辅助维护核账仍按 §21.3 归属，只读审查并不等于修复。P2 有效候选后的真实采纳可能暴露同一旧核账假设，须以原始请求/响应、版本、DB 和回执分开核定，不能删除采纳步骤换取通过。最终事实、命令和提交在本接续目录封存，未执行的门禁与场景不预填 PASS。

### 23.3 已实施机制与冻结后的验证出口

现 Real 只调整原接收流程：同一次原始 self_report 形状校验结果同时供候选解析与独立引用资格前提消费，已证错误合入原 errors；主错误码不变，现 detail.errors 与 message 完整投影该列表。新增测试复用同责 `creative_raw_contract_test.exs`，没有创建模块或改规模门。Real 654→664 行，测试 339→508 行。既有大型来源资格矩阵保持原 owner 并随同回归。

实际 RED02 为 **27 项 / 3 失败**，均命中完整错误与首次回执漏报；RED01 另有两项新测试的 canonical 键取值错误，仅纠正取值后才形成 RED02，旧日志保留。GREEN01 为 **126 项 / 0 失败、exit 0**，包括创作接收与两份 NativeToolExchange 测试；格式、diff 和 module-size 通过。前后 diff SHA 相同，原始命令/日志/结果在本接续目录相应子目录，不能把 diff hash 称为完整任务源指纹。尚不据此签真实 P2 或 R08。

本节及当前导航稳定后停止写源，按同一 scope 运行完整 `mix check`、I1/I2/I3/N-NARR、NEXT 与文档差异检查；以既有 b71-authoring-pending 外部原生场景验证真实候选、修订、采纳/放弃和恢复的共享 Writer 消费链，使用 slice_verify、3 个既有作者输入、0 外部模型。另单独前向冻结真实 P2：固定原输入“只调整第03章分段和排版，不要改字句。”及原 seed，沿原 Splash runtime、330 秒回合 / 32 HTTP 准入 / 900 秒根截止，1 次发送、0 人工或 harness 重试，合法候选时一次采纳。不保证必然触发复合纠错，实际是否直接合法、是否拒收和作者目标结果分别审读。

两场保持各自实际源码与原件；P2 的 `full_matrix=false` 与已知辅助维护核账不被改签，工程原生绑定只使用实际通过且同源的对应消费者。使用同一 scope 执行完整 `task_done --scope` 和扫描，查看 Top10/处置视图；必要修复后才重冻当前源，失败目录不覆盖。完成事实、源码身份、场景结论、完整门禁、分组 commit 与远端核账统一记录在本接续目录 `delivery-final-01.json`，这里不预填未执行结果。最终阶段交付仍保持 R06 / R08 未验范围及 R17–R19 的原前置，不为了补记日志在冻结后反复改变受验文档。

## 24. R06 能力称谓供给的有限验证（2026-11-24）

### 24.1 授权、现状与可证假设

作者在核对 R06 问题与方案后明确“同意”。本次从已交付且本地 / 上游 / 远端一致的 `16de3475250756a1cda3a50b185809fae327cd44` 开始，实施前沿原 R06 卡建立接续 scope：`artifacts/slice-verify/b87-r06-20261121/names-20261124-01/scope.json`，scope_id=`94c7180d-da70-473e-a7b7-9a114bf87664`，SHA=`ffff2c61b7ad4ad9f9cf57ed4829a6e80a8a9dfec2acb8445da913083687f1bf`。基线 `mix compile --warnings-as-errors` 已 exit 0，源码前后相同；该接续不替换原 scope 或历史失败。

**R06 父任务继续 blocked / NOT PASS；本有限检查点 doing。** 当前已实现的使命校验、原字节与来源机制不重开。C9 的内部能力 / 参数名、WR02 首次合法响应中的 `plot_outline` 及 WR01 live 终局 / Why / 恢复缺证仍按 §17.4–§17.5 保留。已核现能力投影供应机器 name 和自然语言 effect_summary，却没有供应现有显示名；`plot_outline → 大纲规划` 已在唯一 Display 源登记。本次只验证补齐这一现有材料是否改善 WR02，不能预断它是充分根因，也不能用第二正文纠错解释首次合法响应。

### 24.2 七问与存在性审计

| 七问 | 本次边界 |
|---|---|
| Contract | VS-00M §6 本次能力称谓供给裁决；机器身份、当前 Scope 权限和作者原文仍按原合同。 |
| Invariant | name、原 refs、作者输入、author_reasoning 唯一正文、来源绑定、当前执行资格及最多两次纠错保持；不新增词黑名单、别名自动转换或 UI 改写。 |
| Boundary | 现 AuthoringTaskPolicy.operation_data、现同责策略 / 判断接收测试、当前契约和任务导航；不改 Display 源数据、工具 schema、规则文案、产品配置、RequestIR 或 R17 生命周期。 |
| Consumer | judgment_definitions 经 JudgmentProtocol 进入新 transcript application_base；模型作创作说明时可看到同一能力的显示称谓。当前 Scope.operation.available_operations 与执行接收仍独立使用机器名。 |
| Proof | 明确已登记称谓、合法但缺登记能力及 work_archive_read 既有 profile 分支；真实 request_judgment 入口核目录不授当前权限、显示名不成为合法 capability、原参数拒收与原预算纠正。现三 wire / snapshot / 来源回归复用原 owner。 |
| Acceptance Driver | 先现 WR02 确定性原生机制，再前向冻结一次新 WR02 Splash 原生会话；沿原输入、seed、runtime、六项预算及零人工 / harness 重试，采真实请求 / 响应、canonical、页面、Why 与恢复。 |
| Exploration | 不增加材料来源、观察、读取额度或额外模型调用；缺显示登记只表示缺称谓，不表示该能力不可执行。 |

**审计裁决为 reuse。** AuthoringTaskPolicy 已有能力投影，Common.AuthorVisible.Display 已消费 display_names.json 生成物；只在 Display.known?(:capability, name) 成立时旁列 display_name。Display.label 对未知代码返回“创作能力”，不能把该泛称当精确名称。work_archive_read 的 registry 缺席分支属于既有合法 profile，不得据此剔除。当前其他合法能力有缺登记项；C9 的 chapter_read、revise_adopted_content、target_segments 也不全属于已登记 capability 称谓，本步不虚构覆盖、不新建显示表。

此次不提高 b27-task-v6：显示名是 application_base 的定义材料，现 content_hash 不覆盖 operation_data，不能拿该 hash 证明完整输入身份。实际 wire、canonical 和冻结源码作为证据；新会话的请求前缀随新材料变化，旧会话继续保留旧 base，不补写历史。既有 Planner.narrate_tool_result 的原始工具 / 状态、trim 与来源返回不满足直接复用条件，不在本步引入独立叙述调用；简单把 author_reasoning 移到 content 仍受同一接收门且会改变 R07 合同，故不纳入。

### 24.3 单次实模窗口、止损与交付出口

先补能证明供给缺口及权限反例的现 owner 用例，再实现并做针对回归。停止写源后运行完整 mix check、I1 / I2 / I3 / N-NARR、NEXT 和 diff 检查；沿同一 scope 取得当前源码 WR02 确定性 Tauri 的真实 start / finish / binding，使用该通过的消费者运行完整 task_done 与 full 静态扫描，核 Top10 及处置。工程成功只证明机制，不代签模型语言。

真实 WR02 固定作者原话“请按已有三章往后规划接下来三章的章节大纲，保持为待采纳草稿。”、现 seed_wr01_chapter_mission 与 b87-r03-splash-product-maintenance-budget runtime；一批一次发送，零人工或 harness 重试，模型纠错仍用原产品预算。首次请求须实际包含 plot_outline 的“大纲规划”显示名，否则记录输入供给未成立，不宣称假设已验证。Provider HTTP 只复用现外部 observe proxy 采原始流，不改响应或开启另一 B71 auto-maintenance journey。完整预注册、命令、source、预算与证据在本接续目录执行前冻结。

**止损条件**：WR02 在供给成立后仍出现不适合普通作者的内部操作 / 参数说明，或未完成足以评价本假设的真实路径，则本次停止该假设，不追加重跑，不推进 C9 / WR01，不继续堆提示词或名称映射。若 WR02 实际通过，再核 C9 已有称谓 / 参数说明的真实 owner，前向冻结其有限后续；C9 通过后独立补 WR01 的终局 / Why / 恢复。WR02 历史 mission_design_only 对后台派生维护的失败按原判据保留，作者语言、待采纳边界、派生维护、工程与模型路径逐项核定，不以自动分数或缺证互相代替。

最终完成事实、原始失败 / 缺证、源码身份、同 scope 完整门禁、静态处置及正常分组 commit / 远端核账统一封存本目录 `delivery-final-01.json`；本节不预填未执行结果，不在冻结后为了补日志反复改变受验文档。未满足原范围全部条件时 R06 / B87 仍 NOT PASS，R08 剩余项与 R17→R18→R19 前置不变，B89 继续 deferred。

## 25. R06 使命材料同源绑定与 WR02 维护核账（2026-11-24）

### 25.1 授权、基线与前一窗口结论

作者在核对方案后明确“开工”，本接续只处理现使命绑定及其必要证据消费者，再冻结一次 WR02。§24 称谓供给检查点已分组提交至 43203d2e / 084c0bad；代码与工程门禁成立，唯一真实 WR02 exit 1、正式 summary/binding 缺失，三条合法读取依据缺 basis_label，称谓局部改善不补签 R06。原件与三份独审保留在 artifacts/slice-verify/b87-r06-20261121/names-20261124-01/，最终事实见该目录 delivery-final-01.json；原假设 STOP_NOT_PASS，不复用旧执行身份。

本次基线 084c0bad404465939e3f408ebe213132ef2b9204，develop/dialogue-based-novel-workbench 与上游一致且工作区干净；baseline compile exit 0，source 前后同 eb8555f7970e06abac594dc38641f456840421c60f00b284af1868af1b55c6f6。实施前 scope 为 artifacts/slice-verify/b87-r06-20261121/binding-20261124-01/scope.json，scope_id=dd75030a-a396-4129-bde6-23c4ad56e01b，SHA=ff899ca0f94227b7f8881305a25c6658ff2316ad22dcde56b85b3086fa0d41b9。**本节记录开工时：本有限检查点 doing；R06 父任务 blocked / NOT PASS，B87 仍 7/12 在原范围内签核。** 本次最终执行状态与实际提交身份以 §25.4 的唯一交付出口核定，不把实施前登记当作已执行结果。

### 25.2 七问与存在性审计

| 七问 | 本次裁决 |
|---|---|
| Contract | 消费 VS-00M §6 本次同源依据与 WR02 维护核账裁决，VS-00E I-M1/I-M4/I-M6、N-NARR 与既有 ChapterSummary/Ledger 维护合同；不由实现现状反推许可。 |
| Invariant | 模型条目 ref 与非空具体材料依据同源；真正 prepared 请求决定资格；partial/页段/版本不升级；原模型字节、作品隔离、两次模型预算和作者采纳边界保持。 |
| Boundary | 现 ChapterMissionService、AuthoringTaskBuilder、ChapterMission 与同责测试；外部 WR02 的现 live/capture/canon/chapter-mission/request-facts 消费者及必要 B33 共用证据逻辑；当前契约、总任务、NEXT。生产 UI、DB schema、规则词表、模型配置、R08语义规则、R17生命周期及B89不在本步修改。 |
| Consumer | 两个现使命 flow 接收结果、后续 Writer 依据、使命持久恢复；原 WR02 的请求/响应/页面/Canon/Why/恢复验收。 |
| Proof | 复用前一场实际三条缺名依据；真实服务入口的三参 prepared 请求、可见/隐藏/纯索引/失效、同 ref 不同覆盖/版本、缺名不重试及原字节；严格快照与真实 Writer 消费；维护源版本/响应/摘要/ledger独立正反例。 |
| Acceptance Driver | 现 WR02 Tauri 外部确定性场景与唯一新 WR02 Splash 场景；原输入/seed/runtime，一次作者发送、零人工或 harness 重试，完整调用与终局核账；不加产品验收 hook。 |
| Exploration | 只消费本请求已实际供应的 Base/Observation，不加材料包、读取额度、按章节名分支或新求证循环；具体缺名修复不声称模型一般理解正确。 |

存在性裁决：**reuse / refactor-and-retire**。NativeToolExchange 已有实际请求三参解析；AuthoringSession 已有真实 call 的 failed/retryable=false 闭合；AuthoringTaskBuilder 与 ChapterMissionInputs 已拥有材料投影；ChapterMission.bind 只有一个真实生产 caller，默认无 label 的旧接口及对应错误期望同批退役。请求可见性复用 RequestIR.Observation/现外部 request facts，范围/原始流/辅助维护复用现 B33 owner；不复制材料 registry、协议解析器、权限门或产品状态。无新领域实体、表、列、Tool、Web API、Provider、预算或开关。若实际共享代码需要职责抽取，先在本节记录现消费者及旧入口退役，再实施；不能为规避规模门拆空壳。

| 拟新增/重构落点 | 现存等价与裁决 | 当前消费者与退役 |
|---|---|---|
| AuthoringReadMaterials.from_request/1 | ATB 已有完整已读材料投影；AgentObservationAssembler 生产观察、RequestIR.Observation 管可见性，职责不同。refactor-and-retire：完整抽取现纯投影并承接同源依据；不造第二材料实体。 | ChapterMissionService 与 ATB task_read_materials；删除 ATB 原 request_read_materials 公开入口/旧副本，同批迁调用与测试。 |
| 中间材料 basis_label 与 Writer 依据 | 复用现 ChapterMission 依据概念；仅内部材料元数据，保留原版本/覆盖事实，闭合 AuthoringTask 投影前去掉。现 basis_suffix 的整体 short 会截掉限定，退役该截断。 | 本次使命绑定及实际 Writer；不新增工具字段、不复制正文、不改模型作者字节。 |
| chapter_mission_binding_test.exs | 现 service 测试已791行且集中正文/schema/来源接收；新增独立材料绑定/应用失败闭合职责测试，非生产模块或空壳。 | 实际 ChapterMissionService 与 Writer；现 service 合同用例保留，professional_writer 增补必要断言。 |
| chapter_summary_maintenance_evidence.mjs | B33 私有完整HTTP/摘要来源结果/ledger核账已存在；authoring_auto_maintenance 属会话压缩，不能承接。refactor-and-retire：抽取现纯证据逻辑，非另一parser/控制环。 | B33与WR02两现消费者；B33原私有副本退役，场景适配留原消费者，原有限cap与WR02 null cap分别保留。 |
| missionRepairEvidence / maintenanceEvidence | 复用现 config、真实记录、scope_rows与检查点；只输出逐项核账及精确绑定当前前后快照的证据，不是产品授权。 | 现 authoring_live_evidence 与默认严格 Canon 比较；未知变化/缺证明不放行，不接受布尔豁免。 |

外部证据接线补核：现 WR02 配置只保留 preregistration 的 id/hash/model，不足以定位本次 observe 原件。仅在新场景 scenarios[0].evidence.provider_stream 登记绝对 dir、observe、真实 upstream 与原 null cap，现 capture owner 的 validate/prepare/check 链及 live reader 直接消费并核回；旧字段与旧批保持。已准备但未执行的 live-01 只因缺该身份登记退役，新的 live-02 仍是一批一次输入和原六项预算，不是额外模型尝试。JS 外部 .test.mjs 不在现 check_module_size 的 harness 扫描范围，测试增长如实审读，不扩大门禁、压行或新增豁免。

B33 原 readB33ProviderObservation 的 ready/jsonl/raw-bin 只读 IO 与常规路径核验归现 scenario_evidence owner，B33 保留场景 preregistration 外壳并与 WR02 共用该 reader；纯 chapter_summary_maintenance_evidence 不接管文件 IO，不复制 parser，也不让 WR02 依赖 B33 CLI。该现文件职责内抽取属于同批必要接线，原私有重复退役。

真实 Writer 前置补核：现 AuthoringSemantics.validate_materials 明确拒绝重复 ref，旧 ATB 的 ref/version 去重仍会令不同版本读叶在实际 Writer 失败。读取投影保留各来源，ATB 现任务消费者按原唯一 ref 合同保序汇合覆盖/遗漏/已知版本；版本只在全部一致时保留单值，完整标记还要求所有来源明确完整且无版本冲突，不任取最新，不复制正文或材料标签全文。该适配落实在现 ATB，不修改闭合校验门、扩模型字段或增接口；Writer 回归改核一项元数据及全部限定在真实请求中保留。debug-02 原失败保留为此前重复项的可执行反例。

真实多来源输入补核：WorkArchiveService 的章详情会同页供应章计划/卷蓝图/章摘要，facts 可为空，逐 ref 的实际范围在既有 coverage.sources；不能要求每份材料都有标题而使本次迁移拒绝合法读取。现 AuthoringReadMaterials 及独立 reader 直接消费唯一匹配 ref 的 typed 字符范围，形成具体页段依据并保留版本/遗漏；不猜拆总 summary、不改 producer、不加字段。回归沿真实双来源形态核使命与 Writer。

首次全源门禁发现现 B39 CP1 的真实单来源 stats 被 basis_label 复制进两条使命，三 wire 中材料由一份变三份；这是产品回归，保留原单供给断言。沿同一范围职责补消费当前叶唯一 source_ref 对应的现 coverage.summary，不复制整页，不扩大 producer 或接口。freeze-01 与 engineering-backend-01 的 exit 2、同源失败原件保留，未启动其确定性或实模；必要修复后以新 freeze-02 及新命令/执行身份重新过工程门禁。任何实模仍只有首次工程与确定性通过之后的一批一次，未执行的预备目录不计为模型样本。

使命独立 reader 的资格复用补核：现 authoring_live_refs 的私有 Observation 内容/状态判据与使命需求同责，完整移入已存在的 authoring_request_facts，由 L7 与使命两个消费者直接复用并删除旧副本；不另建资格门或更改规则。authoring_live_refs 仅最小 import 接线，既有测试同批回归，并核无新循环依赖。

### 25.3 先验反例与错误分层

先在现同责测试补可打红反例：实际第一章实读与第二/三章目录三项引用均可绑定具体依据；未知引用不授信；合法材料缺名不保存残缺使命且只消耗实际模型调用；相同 ref 的目录/计划预览/正文/页段不互相覆盖、不凭完整正文推导完整计划；准备后隐藏的原观察不从初始 IR 复活；真实 Writer 中覆盖限定不因截短消失；模型额外提交 basis_label 仍被闭合 schema 拒收。姓名/对象名称从结构事实取，不从作者自然语言猜测。

绑定错误归应用装配，不送回模型要求补禁止字段；schema、正文资格和原始来源错误仍沿原两次纠错。from_author 路径及恢复原字节保持。判断阶段早于使命阶段发生的“完整计划”过度断言归 R08 原范围；旧章承接缺口先按实际材料供应查责，跨阶段生命周期与文学质量仍由 R17/R18 承接，不能用本绑定修复代签。

WR02 核账必须证明：新 04–06 候选不采纳、原正文/结构/回执不变；若发生旧章 repair，只有已采纳源行版本、实际请求与完整响应、唯一成功摘要及对应 ledger 终态闭合的变化可被独立解释。外作品变化、旧行删除/身份篡改、未知调用、错源版本、歧义 summary、缺终态均失败；默认严格比较继续生效。不能把后台摘要读过正文算作 Writer 已收到，也不能为消除告警变更产品维护策略。

### 25.4 验证、停止条件与交付出口

所有产品/测试/契约修改稳定后停止写源，冻结当前完整身份，执行适用全量 mix check、I1/I2/I3/N-NARR/I-CACHE、NEXT/diff、真实确定性 WR02，再以同 scope/实际 native binding 执行完整 task_done 与 full 静态扫描。Top10 与处置逐项审查，工程、确定性机制和模型语义分别记账；历史 I3 Layer A 参考缺口不由 Layer B 通过代签。

新实模仍为“请按已有三章往后规划接下来三章的章节大纲，保持为待采纳草稿。”，沿原 seed_wr01_chapter_mission 与 b87-r03-splash-product-maintenance-budget；执行前冻结源码、预算、命令、Provider observe 原始流与所需证据。一批一次输入、零人工/harness重试；模型原纠错预算不变。若模型本次未引用新增读叶，只签实际覆盖，不冒认已验证该实模分支。正式失败、缺证或独立作者语言负面结论即停止本窗口，不追加实模、不自动进入C9/WR01；通过后才另核原C9责任并前向登记必要后续。

本接续最终事实、失败/缺证、源码身份、工程/实机/语义、静态处置、分组commit和远端核账统一记录在 binding-20261124-01/delivery-final-01.json，原始结果不可改写；不在冻结后为了补日志反复改受验源码。完整R06 DoD未满足仍NOT PASS，R08、R17–R19与B89前置不变。

## 26. R06 只读因果核验、引用计数与首次作者说明责任审查（2026-11-25）

### 26.1 授权、基线与已知失败

作者在核对方案及成功把握后明确“开工”。本检查点先修已证实的两个外部证据错误，并独立定位首次作者说明的责任链；不以核验修正代签作者表达或整个 R06。开工基线为 clean ecb622bcc5f32f7b036564a6929110a3c4d629a7，与 origin/develop/dialogue-based-novel-workbench 一致；开始前由原 task_done --begin 封存 causality-20261125-01/scope.json，scope_id=7ca45234-df93-41fc-8696-dd02f38648fc，SHA=db90b184a9b50e3085be3977f955319ead9b6715e0f41e8b68af524f64904a9e。基线源码指纹仍为 0f83bfdb49a9c740a8594d00c696bce74d785d9dd714fabe5b9aae7087aed464；baseline-compile-01 已 exit 0、源码前后相同。

§25 最终结果由 binding-20261124-01/delivery-final-01.json 核定：唯一真实 WR02 正式 13/14 FAIL，why_and_restore_read_only=false；窗口前已启动的 request11 在窗口内完成，llm_records 6→7，ProviderRun 数仍 5；没有窗口内新 POST/gateway start。全部 14 HTTP、两次旧章摘要及派生账本经独审闭合，但首次作者说明与语义仍有负面结论，R06 blocked / NOT PASS。初始输入及原 derived 事件均为4，reader却把初始与读取ref并集7记成 input_ref_count；实际新读取ref选用数为0。原件与原FAIL继续保留。

**本节开工状态：有限检查点 doing；R06 父任务仍 blocked / NOT PASS，B87 维持 7/12。** 本次所有结果与提交身份统一以 §26.4 的交付出口为准，不预填未来验收。

### 26.2 七问与现役归属

| 七问 | 本次裁决 |
|---|---|
| Contract | VS-00M §6 的本次只读因果与计数裁决、现 ChapterSummary/Ledger 核账、原 R06 作者出口、I1/N-NARR；原产品配置/权限/原文保持。 |
| Invariant | 查看依据/恢复不触发新模型调用或作者写入；仅唯一且已核清的窗口前维护请求完成可解释增量；未知/额外变化失败；初始输入、供应并集与实际使用分别记实；旧正式FAIL不重签。 |
| Boundary | 现 scripts/lib/native_ui 的 WR02 live、维护纯核账、使命报告及其同责测试/必要driver观察；当前契约、总任务、NEXT/目录说明。首次作者说明审查覆盖现应用链但先只读；无因果证据不改生产。 |
| Consumer | 现 WR02 Why/恢复检查、missionSourceChecks.measured 与其正式外部报告；严格 Canon 与原始全量 HTTP 核账仍独立成立。 |
| Proof | 无变化；唯一旧请求完成；新调用/重试/旧任务新POST；同名错请求/版本/缺终态；混入额外增量/错窗口；初始数与并集不同、同ref多来源不重复计数、未知请求。旧原件仅在新目录产出独立诊断。 |
| Acceptance Driver | 复用现确定性 WR02 Tauri；没有作者行为修改时不凭空增加实模。只有实质源头修复或必要真实缺证、独立反例与完整工程通过后，才另行前向冻结原输入/seed/runtime/预算的有限实模。 |
| Exploration | 本步不增加作品知识、固定材料包、探索额度或Agent循环；实际观察、版本和覆盖只沿现所有者消费，新ref未选中如实记未覆盖。 |

| 拟改对象 | 查重与决策 | 当前消费者与旧路径 |
|---|---|---|
| WR02 只读核验 | 现 readOnly 全局计数深等及 providerFreeInterval 同时排除开始/完成时间，不能辨识已有请求完成。现 missionRepairEvidence 已核全量HTTP、实际辅助请求、源/版本/响应/摘要/ledger；reuse/refactor-and-retire。 | WR02 复用该证据核精确增量，退役本场把全局计数恒等当因果证明的接线；通用严格默认保留。现模块内实施，不增加业务实体或第二解析器。 |
| WR02 同次采样与输入边界 | 全仓检索 readProviderReadOnlySnapshot/provider_identities/input_events_before/first_input_attempt/summaryCompletionReadOnlyEvidence 无既有定义；原 readProviderCounts 与 native 输入 attempt/JSONL 已有 owner。reuse/refactor。 | scenario_evidence 单次日志数组派生 counts.llm_records 与 completed_calls，同次 DB 行集合派生 counts.provider_runs 与 provider_run_ids；旧 counts 消费者保留原两字段。仅 WR02 增 provider_identities、input_events_before 与 first_input_attempt，after 完成后记 end；维护 owner 核原身份集合与原 JSONL 首 attempt，允许合法 relaunch 换代，不靠计数凑平。缺采集旧证据保持缺证。 |
| input_ref_count | suppliedMissionMaterials 已保留 inputRefCount，eventBasisMatches 已使用它；requestMeasured 误取 refs.length，missionSourceChecks 测量组装又丢掉初始数。refactor。 | 使命外部报告保留初始数及未知请求，供应并集独立测量；产品 derived 事件与接收不变。 |
| supplied_ref_count | 全仓 apps/scripts/frontend/quality/docs/tasks 检索 supplied_ref_count/available_ref_count/eligible_ref_count 无既有同义测量；仅在现报告增加独立字段，非产品状态/协议实体。 | requestMeasured 投影已存在的供应ref并集；与 input_ref_count 含义独立，实际保留依据仍用原 retained_basis_refs。 |
| 首次作者说明责任链 | AuthoringTaskPolicy、JudgmentToolContract/AuthoringSemantics、实际首次请求、author_reasoning 与 AgentNarrativeSource/消费者均已存在。先审职责冲突与实际数据，不增新叙述服务。 | 若找到可解释首次失败的冲突，先在本节/唯一合同裁定责任再实施；如果输入已经清楚正确，则明确没有可证结构修复，保留模型语义未通过。 |

实施前核实 app-log 的 provider_gateway.complete.start 原行未持久化 pcall/prun：Gateway 虽设置上下文，LogEmit 的字段投影没有这两个引用。本次不虚构该字段；沿现 observedProviderResponses 对原始请求/响应及实际 LLM 双引用的唯一绑定，以 HTTP requested_at 证明请求在窗口前已发出。全量 app start 集合独立核窗口内没有任何新启动；缺失或非法时间仍失败，不用 duration 回推。没有必要为外部因果证明新增产品日志字段或第二请求解析器。

同义实体审查包括现模块职责/调用者、当前结构与相关Git历史。无新领域实体、表、列、产品字段、Tool/API、模型Provider、预算、策略开关。不得因现大文件规模而新增豁免、压行或拆空壳；若需抽取职责，须先补实际消费者及旧入口退役依据。

### 26.3 首次说明与跨批责任

独立审阅只沿“任务规则→判断契约→实际首次请求→首次原输出→来源与展示消费者”核是否存在要求解释内部路由/预算与面向作者的职责冲突。早先判断与后续使命/Writer按各自真实请求时点审读；下游改动不能解释已发布的首次输出。没有具体因果链，不把换字段名、自然名称包装、词面黑名单或追加提示词写成根因修复；原文不得由应用或页面改写。

独立审查已封存 independent-first-narrative-audit-01.json（SHA-256：4574ff6faa50d5f48c38543c24d3cacce756aece6eebfa0478aa59c203d98185）。首次判断 request-3 与 request-4 均为无作者正文的 explore；两次读取后的 request-5 才是首次直接接受的 execute.author_reasoning，request-7 才进入使命阶段。request-3/5 的 system 与 application_base 各自同哈希，首次说明前没有 application_notice、纠错响应或旧 author_reasoning；现规则明确面向作者及创作目的，不要求正文解释内部路由。profile_selection.summary 在接受后才复制 narrative，不能倒作首次输出的原因；原始 SSE、canonical 与首次/恢复页面原文一致。历史强制复述观察、探索必带作者正文及“预算耗尽只能回复/澄清”冲突已经退役。本次未找到可证的最小结构修复，故不改生产、不追加真实模型样本；内部路由论证残留继续留在 R06，真实预算限制不得按词面禁用。原始请求路径/哈希、八个产品模块和历史提交由该独审报告逐项留证。

Writer 只按本次 actual prepared request 的 source_ref/version/representation/coverage/omissions核供给。若明确装配把旧事实当当前、摘要当全文、后台已读当Writer已读，回现owner修；输入正确后的覆盖夸大与来源语义归R08，重复情节及专业质量归R18，当前不增加固定第二章材料包、不等待所有摘要、不扩大R06或启动B89。分流不销账，也不放过确证的供给错误。

### 26.4 验证与停止条件

先固定能打红的同责反例，再实施并做定向回归；旧真实原件仅只读核对/隔离副本诊断，不能调用会覆盖旧summary的verifier。全体改动稳定后停止写源，封存本次源码身份，执行适用完整工程、原生确定性WR02、同scope完整task_done/full扫描与Top10独审。范围外既有I3 Layer-A等失败保持原归属，不能由本次局部通过代签。

如果独立审查没有找到可证源头修复，本次以证据修正及明确责任结论交付，不为测“是否偶然说好”追加真实模型样本。若存在实质修复且必要前提通过，新真实WR02仍固定原作者原话/seed/Splash runtime/预算，一批一次发送、零人工或harness重试；未覆盖分支、正式失败、缺证或R06范围内作者语言负面结论均如实保留并停止该窗口。只有WR02本阶段达标后才按原任务核准C9/WR01有限后续；不能以Why转绿替代完整R06 DoD。

冻结前的两项修正已实现并有同责反例：使命计数回归 83/83；Why 核验在 root 复核中补齐“采样起点之后、首 attempt 之前”的 HTTP/app 新启动反例，先真实打红再收紧整个 start→end 边界，最终相关回归 449/449。初轮 API 缺实现 RED、初次计数组装丢字段失败、夹缝反例与 EOF 空行格式检查失败均保留原件，不重写成成功。独立计数代码审查为 NO_BLOCKING_FINDING，完整冻结门禁及只读核验独审以交付出口的实际结果核定。

旧真实场景已仅用现 readConfig/readBatchAuthoringHistory/missionSourceChecks 在隔离 DB 副本重算：input_ref_count=4、supplied_ref_count=7、实际新读叶选用=0，原源检查全部成立；原 DB、配置、快照、原始调用及正式 summary/failure 前后哈希不变。记录在 mission-actual-diagnostic-02/result.json（SHA-256：84dae05dbf3b68cf04595bf0a38cf672f9c1ece26019599d4a71fbd30c05f47b）；01 的诊断入口错误保持，不冒充产品失败。旧正式 13/14 FAIL 与作者语义结论均保留。

本接续机器证据在 artifacts/slice-verify/b87-r06-20261121/causality-20261125-01/。最终实现/审查结论、原件哈希、验证/失败、源码身份、提交/远端核账统一在该目录 delivery-final-01.json；文档先登记出口，冻结后不为追写日志反复改变受验源码。当前父任务与B87状态保持，下一独立范围以原任务实际前置核准。

## 27. R06 原范围收口与独立前向验收（2026-11-25）

### 27.1 当前裁决与执行范围

**本节开工时状态：doing / NOT PASS；当前核定见 §27.8。** 作者在核对“为什么 R06 还没有结束”后明确“开工”。本次接续从 clean 的 `9adf1dfeac59b6fd56db1b826ee7a56c356b636f` 开始，原分支与远端一致；实施前 scope 已由现 `task_done.sh --begin` 封存于 `artifacts/slice-verify/b87-r06-20261121/closure-20261125-01/scope.json`。本节是原 R06 的收口检查点，不新建任务，也不预填 PASS。

R06 原卡要求 C9、日常作者说明、两条使命消费者、合法 ref 及跨作品情形的原权限/目标/版本边界、原字节来源，以及“当前基线”的同作品/有效版本依据；合法引用继续有效，越权或错作品目标拒绝，不将跨作品情形一律拒绝；没有“WR02 本阶段先 PASS，才能验 C9/WR01”的固有依赖。§26.4 的串行次序是当时有限假设的止损安排，本次按作者继续推进授权及实际依赖前向改序：C9 与 WR01 分别核验，不等待 WR02 再取得一份全绿 summary。§17–§26 的旧执行、失败与停止事实保持，不删除或回签。

对验收理由作明确校正：最新 WR02 request-5 的“大纲规划能力，因此直接执行而不追问”只是内部路由语气的负面观察，单凭该句不足以认定原 DoD 失败；“本轮探索预算”是真实限制，不作词面封禁。原任务的内部标识、技术占位和无依据基线声明仍须逐项查原文与事实，不能以来源合法代替语义核验，也不能要求一切自然语言达到未定义的审美标准。R08 的来源覆盖/意图语义与 R18 的专业剧情质量保持原归属。

### 27.2 七问与存在性审查

| 项目 | 本次裁决 |
|---|---|
| Contract | 消费原 R06、VS-00M §6 的唯一正文/原字节/双面身份与可证明范围、既有使命和当前材料合同；不改变工具 schema、正文通道或产品预算。 |
| Invariant | 作者面不出现原范围的不当内部身份/占位；来源、版本、对象与真实请求一致；待采纳内容不越权落入 Canon；未接受响应不发布。 |
| Boundary | 当前仅原任务/NEXT 调度及既有外部验收产物；若新场景出现可证产品缺陷，先回现 owner 定位，不用词表、展示改文或额外提示语代替根因。 |
| Consumer | C9 的实际 Judgment→修订 Writer→候选页面；WR01 的 chapter_mission→正文 Writer→终局/Why/恢复；WR02 按既有真实原件与独立核验分别认定。 |
| Proof | 逐条对应原 DoD 的正反例、当前生产文件身份、原生终态、Provider/canonical/事件/页面字节与对象核账；已有生产测试仅在对应源码相同的边界内复用。 |
| Acceptance Driver | 复用 native_b71_batch、tauri_slice_verify、NativeScenarioHarness/InputBoundary 和原 evidence owner；产品验收感知新增为 no。WR01 先以零实模的当前章节分支证明终局/Why/恢复接线，再运行有限真实窗口。 |
| Exploration | 保留原 full-read 与使命 seed，检查实际 Base/Observation 的同作品、版本、覆盖和所选依据；不为刷覆盖强迫模型选用新读叶，不增加固定材料包。 |

**存在性裁决：reuse；新生产模块/字段/表/工具/API/事件/配置均为 none。** 运行包装只调用既有 scope/binding、owned process 与原生批次，不成为新的验收真源。C9 原响应的两份正文均在历史请求保留；没有字节丢失证据。仅增强双正文恢复提示不能称为已证结构修复，§17.2 候选本次不实施。后续已落地的判断合同、预算冲突退役和目标字段接收使当前请求链不同于原 C9；能力 display_name 的补齐不覆盖未登记的 revise_adopted_content，也不把 chapter_read/target_segments 说成已改名。当前版本是否达标由一次新原件裁决，不预断旧根因已消失。

### 27.3 有限窗口与结束判据

仅登记 C9 与 WR01 各一个新的真实 Splash 窗口：沿各自原作者全文、原 seed 字节、local/Q4-PLE4/high、原 maintenance runtime、单批一次发送、零人工/harness 重试，input 120 秒、turn 360 秒、root 900 秒；不调整质量循环。每场使用新目录并在运行前冻结源码/命令/输入/预算，真实退出、失败与清理均保存。WR01 原超时发生在第二轮质量评估在途时；质量流程本身没有已证性能修复，本次不保证耗时下降，也不借缺证扩大 R18。

C9 必须证明原同名章节对象与全文读取、合法结构 ref、作者可见原文无违规内部标识/占位、候选原字节绑定、未采纳/原正文不变。WR01 必须证明真实使命触发、同次材料与原文绑定、实际 Writer 消费、候选待采纳、终局/Why/重开恢复；缺使命或缺任何必需证据均不签。两场分别独立审读，不把自动字符串检查当作全部语义验收。

WR02 不为消除旧 13/14 FAIL 颜色新增第三个模型窗口。原 live-03 的真实工作台/Provider/使命/Writer/候选/Why/恢复原件，与 §26 已完成的因果核验和当前确定性 14/14、同责反例分别组成已覆盖产品事实的证据；旧 summary/failure 不改，不声称旧场采集了后来新增的身份快照，也不声称“在途维护完成增量”分支已新实测。实际所选 4 个初始依据若均真实有效，新增读叶选用 0 不独自构成原 DoD 失败；该 live 分支未覆盖继续明示。若原件发现原卡明确违规或必要产品事实缺证，再按对应原因登记，不用泛化的“作者语义”阻塞。

**停止与核定：** 每个真实窗口只运行一次；失败时保留原件，按实际 owner/事实区分产品失败、外部采集失败与缺证，不自动重发。正式工程/自动场景通过不能代签人工语义审读。只有原 R06 完整要求逐项成立后才更新整体 PASS；不能用本检查点代替完整任务。运行证据和最终核定统一在 `artifacts/slice-verify/b87-r06-20261121/closure-20261125-01/`，最终结果由该目录 `delivery-final-01.json` 与本节后续实际结论相互引用。

### 27.4 第一窗口实际核定：C9 与 WR01 均未通过

冻结源码指纹为 `f21623267d1e6d1ef1939607d335b775200cba75aacbf09cdadd1c0b5f85c077`；三个窗口均有真实源绑定与原进程终局。WR01 确定性 14/14、exit 0，包含两次内使命纠错、原文接受、实际 Writer、Why/重开与无采纳。C9 live 自动 1/1、exit 0，但独审明确 **原 R06 FAIL**：第二次判断原文“本轮已用 chapter_read 分两页读完第02章正文……”被接受并显示。其 Provider 工具参数→canonical sequence 12→judgment_validated sequence 13→作者事件 sequence 393→页面均为同一 620 UTF-8 字节，SHA `0201d3a98b5065771919232ccbfa3075bf347be924b893723422d2eecdca4bc5`。正确第02章、两页完整正文、同一版本、待采纳候选及原正文未改均成立；不能把作者说明泄漏扩大成选错章或越权采纳。独审见 `c9-independent-read-01/review.json`（SHA `43f2d14548f52064468baeea007681bc7bb1350e3755d0575f11c3fb7cb302b8`）。

WR01 live 正常结束，并实际完成质量复核、Why 与重开恢复；正式 **13/14 FAIL、exit 1**，唯一自动失败为 `mission_design_only`。当前核得前两章后台摘要修复新增 accepted 台账，不能把完整运行的前后差异直接归因使命本身；确切因果与合法性继续独立核账，原 summary/failure 不改。作者页面还显示 Writer 原 rationale“按 E18-E22 结构化方向的四件套落笔……”，为新增确证的工程编号泄漏；工程输入来源已定位到 TurnExecutionService 的目标章结构材料。计划“完整”声明还需逐字段与真实供给核对，既不能只据 partial 标签定缺失，也不能以 preview 187/187 升为完整设计。本窗口不得签整体通过。

第一窗口三场原件与结束记录完整保留，不自动重发。§27.2/27.3 记录的是该窗口实施前范围；下节以本次失败事实另行裁决必要机制修复，不能把新源码测试绑定到前一冻结版本。

### 27.5 失败后最小机制修复：实施前七问与存在性裁决

本次明确否决两种捷径：把 chapter_read 加入静态或动态词表，会误伤作者指定的同名小说人物/程序及混合技术创作；只补双正文纠错提示或完整错误反馈，仍不能使现 Text 判据发现该裸工具名。两次实际 C9 均出现“自然会话 content + 夹带机器论证的 author_reasoning”，现合同拒绝前者后模型只清空 content，后者反而成为唯一作者出口。采用工具职责层面的单一正文合同，移除会话控制参数中的竞争作者字段；不挑选旧响应中较干净的一份交付。

| 七问 | 本次具体裁决 |
|---|---|
| Contract | 先在 VS-00M §6 更新会话控制工具的正文职责：原生 content 唯一；ask_author/question、explore/无正文、计划与使命工件/author_reasoning 保持各自合同。判断内联与独立计划不得形成两套规则。 |
| Invariant | 同一次 Provider、原 call_id、完整正文原字节；缺失/坏正文整体拒收，原响应不改；旧 author_reasoning 字段闭合拒收而非 fallback；最多两次；权限、对象、版本和采纳不变。 |
| Boundary | 现 JudgmentToolContract/JudgmentDecisionToolContract/Protocol 及 normalized 消费者；现 TurnExecutionService 的章节设计材料只退役无职责的工程编号标签，全部作品设计内容与真实结构身份继续供应。 |
| Consumer | execute→C9 真实修订候选、registration/directions/work_profile/gap/continuation 原消费者；DPS 候选 rationale 直接取已绑定 narrative；原 AgentNarrativeSource、TurnResult 与页面来源不建副本。 |
| Proof | 固定通道正反例、旧字段拒收/无fallback、合法 ref 技术讨论、空白/Unicode/CRLF 原字节、同次工具与 content 身份、三 wire 与真实执行消费者；本轮工程全量结果须在修改后的源码重新形成。 |
| Acceptance Driver | 复用原原生驱动与 raw Provider/IR/SSE 来源 owner；先完成必要确定性验证及独立审查，再为源码实际改变登记各一次前向 C9/WR01。没有重发第一窗口，也不增加预算/模型裁判或产品验收钩子。 |
| Exploration | 同一原 seed、作者输入与取材自由；无固定读取顺序、强制新读叶或内容裁剪；完整性声明按当次实际字段覆盖核，不靠新的提示保证。 |

**存在性裁决：refactor-and-retire。** 现 content 和 AgentNarrativeSource.from_provider_result 已承载普通作者回复；现 verify_tool_call 能核同次工具参数，不需要新正文实体、输出字段、数据库表、来源仓库或模型调用。会话控制旧 author_reasoning 的 schema、原始生成夹具及 normalized/profile_revision 重复消费同步退役。计划/使命仍是领域工件，不迁移其字段；使命强制 tool_choice 与 content 的 Provider 可用性没有实证，不能顺手扩面。新原生工具正文入口不能复用会删除占位行/trim 的普通 reply 清理逻辑，应保持完整原值。新合同只消除一个已实证的结构诱因，无法证明所有将来措辞；外部验收仍可按原 DoD 判失败。

**原生正文证据的现 owner 复用。** 既有 SSE decoder 日志只记工具参数，不能证明新 content 原字节。将现 authoring_capture_evidence 的可选 provider_stream 登记从 WR02 前向扩至已登记 C9/WR01/WR02 三场，继续只准 Splash、observe、明确绝对目录与原 null HTTP 上限；其它场景、注入模式、额外预算及配置/原文不一致继续拒绝。不增加 Provider 适配器、生产日志正文或新采集服务；原 native_provider_stream_proxy 在现 test_env 生命周期中记录 received/delivered 原始字节，旧窗口没有此原件仍明确未捕获。判据/来源关联沿现 owner 与原 call，不将 canonical 自证当独立网络证据。

固定正文位置沿现 JudgmentToolContract 的纯派生职责供 JudgmentProtocol 消费（narrative_location/2）；不是独立策略表或新的持久来源。原生 control 正文完整 byte range 必须从 0 到原全文字节数；登记说明继续与 source_ref 指定的真实作者原文分离，作品概况候选的 rationale 只取已绑定 narrative。

### 27.6 WR01 维护归因的前向接线裁决

新 WR01 已证全程到达终局，自动失败的直接差异是 ledger_entries；chapter_summaries 是其维护因果的原件，未包含在 CANON_TABLES 的这项 hash 比较中。现 missionRepairEvidence 和 Canon owner 已为 WR02 核完整原始 HTTP/SSE、实际旧采纳正文版本、摘要结果、维护终局、每项台账变化、同作品/同快照窗口及其余受保护表；WR01 capture 原本已采同一全量维护源行，但接收代码只为 planning 接线。把全轮发生的合法独立维护等同于使命的写入副作用并不准确；同样不能仅凭 step 名称或时间相近就豁免变化。

裁决为 **reuse / refactor-and-retire**：仅在新 Splash mission 批具有已冻结 provider_stream 原件时，章节分支复用现 missionRepairEvidence。纯 Canon 比较从目标章前后相同的 work_id 核维护归属，仍以 targetChapterId 表示章使命，不能误传 targetWorkId 切到作品使命。维护 owner 对 chapters 的原整表相等检查，在章节分支改为消费现 compareSourceDesignSnapshots 已有 chapter_mission_change_is_legal 单项证明；该证明已严格覆盖章 ID 集合与数量、全部 protected 字段、其他章 mission/updated_at、目标作者版不可覆盖、合法 TENTATIVE 转换与时间窗。作品 canon 在章节分支继续完全相同，其余保护表、采纳回执及内存引用规则不变。最终完整 Canon 比较照常执行，维护证据只能解释其已逐项核账的 ledger 增量，不能循环拿最终 PASS 为自己授信。

这不是产品写权限变更，也不改变 WR01 的严格 Why/重开无调用规则；旧 WR01 没有代理原始流，仍保留正式 13/14 FAIL，不补登记、不重算回签。当前窗口已明确的新来源职责、证据输入和首消费者均在现 owner 内，没有新表、工具、事件、parser、维护策略或模型调用。必要反例覆盖错作品/错窗口/错台账 hash、缺原始流或摘要原件、目标作者版/非目标章/正文/作品 canon 变化、未知维护增量；任何证明不足继续拒绝。之后只在已修改源码与同原预算的一次新 WR01 中形成前向验收。

### 27.7 真实前向结果与未知质量类别：显示修复的实施前裁决

同源 `freeze-03.json`（指纹 `57e7aa0803db4c5b61c0e087625f0951a9bb5828461e5258baeddded2535dcaf`）已形成 det03 14/14、F0-02 完整工程门禁及两场实模。C9 live03 自动 1/1，原 DoD 独审 PASS；原生 content 的 1534 字节、两页同版本正文、准确第02章、只读预览边界和未采纳事实均成立，独审原件 `native-c9-live-03/independent-c9-review.json`，SHA `74430c12d0c0678148a31ae29ea9cbbc65fd49b7f4e4c86607e42de04bf2a694`。WR01 live03 自动 14/14，但页面质量卡真实显示 **PROSE_SURFACE**，当前作者显示仍为原 R06 阻断，不能把自动分数签作整体 PASS。

来源已精确定位：实际评审 `pcall_mwvll02h_nt` 的 `report_quality_findings.findings[1].quality_gate_ref` 为 `quality_gate.prose_surface`；原专业 schema/Domain 接收的是非空 string。UICards 对未登记值自行去前缀并转大写，形成可见机器标签；它不是 summary/reasoning 的模型原文。该缺陷属于原 R06 卡已经列明的必要 UI 映射，不增加文学质量或自然程度的结束条件。

| 七问 | 本次有限裁决 |
|---|---|
| Contract | 结构类别只显示现 owner 的作者标签；未知非空值统一显示“质量问题”，缺失仍不显示徽标；模型作者原文及原始 ref 不变。 |
| Invariant | 已知类别含义、finding ID、严重度、action、证据与选择关系不变；未知 block/confirm 不因通用标签获得放行；任意未知及原型属性都不能转成裸机器标签。 |
| Boundary | 仅现 frontend/src/lib/copy.ts 的 CARD.qualityReview 与 frontend/src/components/UICards.tsx 的既有消费点；不改专业 gate 接收域、权限政策或模型正文。 |
| Consumer | qualityReview 卡片徽标消费现 gateLabels；新增的同域文案键 unknownGateLabel 只提供系统显示文本，无新持久状态或分类表。 |
| Proof | 现 UICards.qualityReview.test.tsx 验已知、任意未知、__proto__/constructor/toString、正文主动技术讨论及原 finding/action 不变；旧 uppercase 路径退役，不加单词黑名单。 |
| Acceptance Driver | 复用现 SliceVerify quality_evaluator_response 与 native_b71_batch 的 WR01 确定性场景；实际命中本次已捕获的未知类别，真实页面显示通用标签，原请求/原 finding/原文及 Why/恢复链可核。 |
| Exploration | 显示机制不改变真实取材和写作；已有 C9/WR01 实模的取材、语义、来源及维护事实沿原件独审，不为随机再次产生同一分类刷实模。 |

**存在性裁决：reuse / refactor-and-retire。** gateLabels 已有唯一消费点，authorVisible.ts 已有自有属性命中、未知走作者兜底的同类边界；其 gate 域属于执行前置检查，不能借“前置检查”当质量类别。只在 CARD.qualityReview 增一项普通文案键，并在原消费点采用 own-property 检查；没有新生产模块、域、字典或 Provider 调用；下述测试夹具的私有构造函数只收敛现有同类 finding。ProseQualityPolicy 按 action 汇总策略，显示标签不参与授信；本次既不删 finding，也不把未知 ref 改成某个已知 ref。

固定原生夹具仍归现 test/support 的 SliceVerify，中文问题说明与 evidence 必须对应其本场真实重复句及已有 form_candidate_id，不把实模的用字问题搬到不存在的替身正文，不增加环境开关/产品钩子/runner，不改变原 seed 或作者输入。源码和测试先通过必要门禁，再以新原生身份运行当前显示机制。旧 WR01 的正式 14/14 与实际显示失败都保留；修复后的核定由真实当前页面与原实模内容来源共同证明，不能修改旧截图、raw 或 summary 伪造无泄漏。

**规模门禁补充裁决（实施前）：** 新夹具使 SliceVerify 达 7024 行，超过现 6999 行上限，不能抬 baseline、压行或删注释放行。已核现 test/support 与 Provider 测试：form_candidate_id 是已有候选身份 owner，native_tool_result 只负责 wire 包装，没有等价的公共形式 finding 构造器。采用 refactor-and-retire，在同模块增加一个私有 form_finding/6，由原 action-beat 与 WR01 两个现役分支共同调用，集中候选 ID、validator、warn 动作/严重度、local 范围、confidence 及证据/修订嵌套结构；各分支显式提供原 gate、说明、证据句/起止、brief refs 与修订指令。正常 findings envelope 统一序列化，故障原文、分支优先级和所有旧字段值保持。生命周期仅为一次测试 Provider 响应装配，无持久化、授权或生产消费者；两处重复构造同步退役，现两文件回归与规模/格式门禁验证后再冻结。

**复杂度门禁补充裁决（实施前）：** freeze04 已获真实 det04 14/14；整卡显示、原证据和选择关系可见，但完整 F0-03 拒收：同一测试函数同时选择 finding、处理故障原文与包装 JSON，圈复杂度为 12（现上限 9）。原完整失败保留在 task-done-f0-03，不能用局部通过覆盖。继续 refactor-and-retire：现 quality_evaluator_response/1 只保留故障分流与唯一 JSON 外壳，将其中已有正常分支原样移至同模块私有 quality_evaluator_finding/1，复用 form_finding/6；不新增分类、默认动作、模块或其他消费者。候选事实选择与响应编码分责后，各分支原值和原优先级保持，以原两文件回归、定向 Credo、格式与规模门实测再冻结。当前产品源码与 det04 相同；测试夹具结构改变后，仍按新源码身份取得原生 binding 和完整工程终态，不重写 det04 或增加实模样本。

### 27.8 原 DoD 核定：当前 R06 原范围 PASS

**核定：PASS（2026-11-25）。** 本结论对照原 R06 卡逐项成立，不改变原卡、模型预算或专业创作质量的归属。当前实现已消除本次确认的作者正文双通道冲突、Writer 方向占位及未知质量类别机器徽标；旧章维护的真实因果证据也已补齐。旧失败仍按当时源码、原件和判据保留，不回签旧 summary。

| 原要求 | 实际证据与核定边界 |
|---|---|
| 作者说明可读、真实工具仍选对对象 | C9 live03 原 DoD 独审 PASS：准确读取同名目录中的第02章；两页同一 revision 连续覆盖 7000 字符 / 20620 字节。作者说明的原生 content 共 1534 UTF-8 字节，Provider→canonical→作者事件→页面/持久恢复逐字绑定；合法 ref 继续用于结构化操作。 |
| 事实不越过同作品、版本和已读范围 | C9 对计划 496/988、摘要 396/930 明确说明为预览；没有把未完整读取升级为已证实。WR01 的到期伏笔及章进度来自当次实际材料，首次说明没有假称已读前文。权限、错作品、坏 ref、同名同序及同版连续页由现役反例与完整后端检查覆盖。 |
| 新正文使命、Writer、Why/恢复及未采纳 | WR01 live03 正式 14/14；原判断、计划、使命与 Writer 正文/理由均绑定真实响应。两次旧章摘要和四条派生账本有真实调用及因果核账，原信息账本条目保持。Why/恢复的 LLM 与 ProviderRun 数不增，候选保持 tentative，采纳收据为 0，已采纳正文不变。 |
| 大纲规划使命消费者 | 原 WR02 工作台及真实使命/Writer 原件、§26 因果修正和现役使命正反例继续按已证明事实复用；三处使命生产 owner 与其受验源码相同。旧 13/14 Why 失败不改绿，不把旧执行说成跑过本次新判断正文通道，也不把新读依据选用 0 当作失败；其旧判断通道不用于证明当前通道。 |
| 必要 UI 映射保持完整问题而无机器徽标 | det04 整卡独审通过：原 quality_gate.prose_surface、finding ID、warn 动作/严重度、88% 置信度、第6–16句全证据、理由、建议、选择及修订目标保留，实际页面显示“质量问题”，首次和恢复一致。det06 在最终测试源码上正式 14/14、同源 binding passed；与 det04 的生产/UI 字节完全相同。 |
| 当前工程条件及历史证据 | freeze06 上完整 F0-04 为 completed/full，ui_required=true，确用 det06 的同源原生 summary/binding；原 DoD 独审无剩余阻断。38 份旧原件、C9 独审输入及 WR01 172 份原件均核哈希不变；原 B86/C9、WR01、WR02 失败不销账。 |

上述组合明确分工：真实模型原件证明原文、取材和事实语义，当前真实 Tauri 证明修复后的系统显示及恢复，当前完整门证明工程与源码身份。WR01 live03 本身仍是因 PROSE_SURFACE 失败的旧场次；当前实现的 PASS 不要求随机再生成一次同类质量问题，不等于旧场被改签。逐项证据矩阵见 closure-20261125-01/original-dod-evidence-map-pre-det04.json，最终独审出口为同目录 original-dod-closure-review-01.json。

本次可复核的验证为：完整后端 mix check **3860 项 / 0 失败**；其后只重构的两个应用测试已 **29/0**，测试 Provider 最终两文件回归 **97/0**，生产源码保持完整后端受验字节；原生证据 JS 的原14文件套件 **904/0** 且输入字节未变；质量卡组件 **14/14**，最终完整前端为 **58 文件 / 614 项通过**。原生 det06 与 F0-04 的受验源指纹为 `49e5a6a59feb9a87074698c102b212967597cbab642cfc32529cb389ad6704b5`；freeze06 文件 SHA 为 `ce30f6fc7dd967feb13a42b59d5b4085c522f942a18e879ea5cb64d4cbb9bb50`。

F0-04 manifest 为 `artifacts/slice-verify/task-completion-20261125T050004Z-14317/manifest.json`。完整扫描21个命令：20个 exit 0，既有 gitleaks exit 1；7项既有发现仍为6项 false_positive、1项 accepted_risk，touched=0、blocking=0，new=null，未改扫描规则或处置。完整扫描通过不外推为所有历史 CLI/全仓 CI 全绿；原层级与解析覆盖的具体限制见同目录工程独审 engineering-independent-review-f0-04.json。原 F0 的测试规模/嵌套失败、F0-03 的测试复杂度失败及各 RED 全部保留。最终 SliceVerify 为6998行，故障分流/响应包装与正常 finding 选择分责，没有压行、改 baseline 或扩大产品功能。

### 27.9 最终文档身份与正常交付出口

本节、顶部和 NEXT 是已完成的原 DoD 核定及 F0-04 事实回填。停止受验源写入后，freeze07 逐项证明相对 freeze06 仅本总文档与 NEXT 两文件变化，其余生产、UI、测试、设计和模式均相同；按已预注册的 det07 运行一次相同确定性 WR01，取得当前文档身份的真实 start/finish/binding，再运行完整 task-done-f1-02。保持原 seed、作者输入、预算与现原生 owner，零外部模型调用。早期预备的 det05/F1-01 因中间测试结构修复而未执行，不与后续身份混用。

本段不预填 F1、提交或推送成功。实际 F1 终态、最终两文档差异证明、原件哈希、源码字节/模式等价、分组提交及远端 HEAD 核账统一封存 `artifacts/slice-verify/b87-r06-20261121/closure-20261125-01/delivery-final-01.json`，不为追补终态再次修改受验文档。正常按后端合同与相关回归、质量卡 UI、原生证据消费者、任务状态文档分组提交；不提交 artifacts 或临时数据库，不跳过 hooks，不声称原检查在提交后的新 HEAD 上重新执行。

**后续主线：** B87 现为 **8/12 批按各自原范围签收**，整体仍 doing / NOT PASS。R08 按既有有限剩余项继续，完成后进入 R17→R18→R19；R08 的意图/来源语义与 R18 的长篇质量不倒回本卡追加结束门槛。B89 继续 deferred，不构成 B87 前置。

## 28. 排版与多轮多步的独立承接（2026-11-25）

### 28.1 作者决定与当前状态

作者明确排版不是核心价值，相关产品改进应独立 slice，由应用提供可靠能力给模型调用；随后明确要求另建一个 slice 处理“两次”限制，应用应支持 n 轮、每轮 n 步，参考 DSH。按此登记 [B90](B90-application-formatting-capability.md) 与 [B91](B91-agent-turn-step-execution.md)，B91 优先于 B90。该决定调整任务责任和后续排期，没有实施新产品功能或改变现役运行参数。

B87 仍为 doing / NOT PASS，8/12 批按各自范围签收；R08 仍未通过，R06/R07 已核定结论不变。当前主线继续 R08 的目标消歧、讨论/执行/授权与材料范围语义，再按原前置进入 R17→R18→R19。B89 继续 deferred；B90/B91 不成为 B87 整项完成的新前置。

### 28.2 逐项移交与保留

| 后果 | 唯一后续责任 | B87 保留的判据 |
|---|---|---|
| P2 排版工具易用性、可靠预览/采纳/重开及专属实模成功交付 | B90，复用 ADR-0029 与 B28 已有应用能力 | 正确对象、源版本、字句因果和采纳保护的受影响回归；不再先完成排版产品专项才推进 R08 |
| 通用接收器可独立错误反馈、固定两次截断、轮/步/尝试和任务预算政策 | B91，复用 NativeToolExchange、判断/探索与现 AgentRun 运行链 | 非法结果不入权威内容、真实回执与消耗、意图/来源语义仍验；已完成的 schema＋引用资格反馈不重复实现 |
| T1 同名歧义、讨论当执行、未读/partial 说成 complete、作品/章节/统计口径混淆 | R08 | 原有限语义矩阵和真实模型证据继续核定，不随上述任务移交销账 |
| P1 正常摘要/ledger 维护被误判的四项证据核账 | 原 B28 共享证据消费者，按 §21.3 继续处理 | P1 等普通修订的真实验收缺口保留；P2/B90 只是该消费者之一 |
| 新授权模式、风险、长期委托、自动采纳、Smart | B89，保持 deferred | 现有人工授权/确认/采纳、作品隔离与版本边界保持 |

转出的是明确产品目标与运行机制改造，不是将失败改为通过。若某项 R08 保留判据确实依赖 B91 的修复，应按具体场景记录实际阻断和承接接口，不借“已转出”签 PASS，也不把 B91 全部 DoD 倒挂为 R08 前置。

### 28.3 已核实事实与设计实施边界

排版已有模型换行计划＋应用确定性执行，参 ADR-0029；最近 P2 在通用输出接收阶段失败，不证明缺少排版引擎。两次限制是现役产品政策：NativeToolExchange 和 AuthoringOperation 均截断为 2，Writer 预算估算为 2；判断纠错和普通探索也有各自固定次数。B91 将统一核定这些层次，而非只改 Writer 常量。

本项目已有 Session 历史、作者 Turn、AgentRun、PlanStep、AgentStep、ProviderCall/ToolCall、预算和恢复。DSH 的模型交互 Step 不直接等于本项目 PlanStep/AgentStep；n 轮 n 步的语义、续轮来源、成本口径和当前契约冲突先由 B91 CP0 写回既有设计。任务登记不创建新实体，不把无限执行、长期委托或自动采纳当作已授权后果。

R18 的纯排版场景改为已有保护机制的受影响回归，新的排版产品闭环由 B90 验收。R19 保留真实输入、实际预算/调用/回执与原有不变量；B90/B91 的未来能力不借 B87 结果签收，旧“两次”也不作为正确性的永久标准。

### 28.4 证据和本次交付边界

原 P2 交付原件 `artifacts/slice-verify/b87-r08-20261122/feedback-20261124-01/delivery-final-01.json`、§23 记录与全部旧失败/预算/hash 保持原样。其排版专项后续状态仅由 B90 持有，通用反馈与运行政策后续状态由 B91 持有；本总文档只保留移交依据，不复制两任务进度。B28 既有历史完成与 scoped 成功证据不重写。

本次只创建任务并同步 B87/R08/R18/R19、B89/B28/B77 回链、共享协议、索引和 NEXT。基线在 `artifacts/slice-verify/b90-b91-scope-registration-20261125/scope.json`；检查按 tasks/README 和 quality-gates §2.4 的文档变更要求进行，不能据此宣称运行时、模型或原生产品验收通过。

## 29. 最新批次核定与 P1 共享维护核账接续（2026-11-25）

### 29.1 状态与真实剩余范围

从干净且与上游一致的 `d8aca05fcf5f28dbfda09365bb94413a65652c5b` 重新核定，维持顶部 **8/12 批按各自范围签收**：R00–R07 各自原范围结论成立，R08 doing / NOT PASS，R17–R19 尚未满足原前置。R06/R07 最终交付索引中 39/85 份带 path＋sha256 的原件均存在且哈希一致；这支持证据完整性，不替代语义判断。R07 旧交付索引中的 R06 blocked 是封存历史，不修改原件。

R08 的 discussion_only?、过去指代/句长来源判断与普通候选 guard_scope_text/layout_only/paragraph_index/numeric_change/revision_target_hint，已分别在 `4fa6e5e7`、`6b74643b` 退役，当前源码检索无上述现役符号。任务卡只纠正这项状态漂移；其替代链的真实意图、来源、对象和授权语义仍须验收，不因删除词表签 PASS。画像 currentFocus 仅同步已生效范围，不改人工确认的研发阶段或责任。

T1 原件仍证明：两章同名、初始无唯一当前章，两目标及消歧规则已供应；模型在预算耗尽前自行选章并进入 mission。当前未发现 APP 丢失目标或强制选最新章的新证据，因此本次不加关键词、单样例提示、第二语义 Gate 或无依据重跑。事实/coverage 夸大、讨论/条件/授权等原失败继续保留。B89 deferred；B90/B91 独立承接按 §28，不重新加成 B87 整项前置。

### 29.2 本次明确目标、七问与存在性裁决

本次继续闭合 §21.3 已登记的 P1 **证据消费者缺口**。实际 owner 为 `scripts/native_b28_scope_evidence.mjs`；R06 已抽出 `scripts/lib/native_ui/chapter_summary_maintenance_evidence.mjs`，B28 尚未消费。旧 P1 快照没有 ledger 原始行、配置没有原始流预注册标记，不能事后补造这些事实把旧 72/77 或失败 binding 改绿。

| 七问 | 本次范围 |
|---|---|
| Contract | 现 B28 整章修订/作者采纳和共享 ChapterSummary 维护证据合同；原始作者调用与独立摘要调用分别绑定来源，再完整核账。无产品/Frozen 契约变化。 |
| Invariant | 正确作品/章节、作者采纳回执、新正文和 draft 版本、摘要请求/响应/持久结果及 ledger 来源一致；未知调用、额外写入、缺流/缺行仍失败。 |
| Boundary | 现 B28 capture/prepare/provider/adoption verifier、同责测试和必要共享纯证据 owner/索引；产品 apps/frontend、模型规则/参数/预算和 B89/B90/B91 实现均不变。 |
| Consumer | B28 现外部原生 driver → 同次只读快照/原始流 → 现证据 verifier；B33 与 R06 共享消费者同步回归。 |
| Proof | 先用独立正反例打红旧四项假设，再核合法摘要/ledger及错作品、错源版本、缺行、重复/未知调用、坏流与参数变化；不把“多了行”或 step 名称当归属依据。 |
| Acceptance Driver | 沿现 B28 真实 Tauri 外部驱动，仅原 P1 一场：原句、一次发送、一次采纳、零补话/人工或 harness 重试，维护真实终态后采样再重开。具体预注册和源码冻结先于执行。 |
| Exploration | 产品求证/材料/引用资格不变；只核已发生维护的真实来源，不新造材料或从最终结果反推请求。 |

**存在性裁决：reuse / refactor-and-retire。** 复用现 `providerCallPairs / observedProviderResponses / summaryAuxiliaryFact / summaryRowsAccounted / ledgerChangesBound / scopeRowValues`、通用 `readProviderObservation` 和现采纳回执/等待 owner。退役“所有调用都有作者 ProviderRun”与“摘要/ledger 必须不变”的错误假设；保留其它 canon、versions、对照章、原内容及授权约束。不新增产品模块、实体、表、字段、工具、API、配置、平行证据体系或模型循环；必要本地函数只服务同一 verifier 的真实调用者。

本次开始范围已由 `task_done --begin` 封存至 `artifacts/slice-verify/b87-r08-status-20261125/scope.json`；初次因 Runner PATH 缺 node 未建立范围，补齐已安装 Node 路径后成功，未安装/升级依赖。基线 compile --warnings-as-errors 成功。单场仍保留 `full_matrix=false`；即使 P1 全部适用判据成立，也不签 B28 全矩阵、R08 完整语义或 B87 完成。

### 29.3 实施、实际原生结果与独立重核

B28 已接入共享维护 owner，capture 保留原始 ledger 行，prepare/verify 复核冻结预注册与原始 HTTP/SSE；作者调用和独立摘要分别核身份、来源与全量分母。采纳核账只接受真实 action/receipt/new draft 证明后的摘要和 ledger 差异；其它 canon、版本、对照章及恢复保护保持。普通局部修订维护材料是本次候选正文片段，排版维护才使用采纳后全章，不能为核账方便混为一份。

| 实际执行 | 结果与界限 |
|---|---|
| `p1-evidence-red-01/` → 初次实现 | 旧“全部调用都有作者 ProviderRun、摘要/ledger 必须不变”假设的独立正例 2 项 RED；随后受影响共享回归 605/605。 |
| `p1-native-01/`，原生目录 `b28-scope-authorization-tauri-native-r08-p1-account-20261125-01/` | 一次原输入、一次真实采纳；12 HTTP＝7 POST＋5 GET，其中6次作者调用、1次独立摘要，未超32上限。作者/harness重试为0，应用内部有2次协议纠正，全部计入实际调用。driver退出0、runner退出1，原summary为 **73/79 FAIL**，真实execution binding保持failed。 |
| `p1-evidence-red-02/` → `p1-evidence-green-03/` | 原生暴露新增消费者错误：seed没有session，却被强制当作真实session比较。第二轮195项中5项RED；改为复用现authoringScope核WS join/ACK/作者消息，再逐字段对持久run、采纳回执和来源后，同7文件共享回归 **615/615、0 skip**。 |
| `p1-reanalysis-02/reanalysis.json` | 新消费者对同一原件实际重算 Provider 14/14＋P1 scope 49/49，共 **63/63**。原5项失败均闭合；7项批次门、8项恢复门及full_matrix保留原值，不冒称重跑。合并机械视图78/79，仅full_matrix=false，**不是新的原生PASS**。 |

原生执行的全源码指纹为 `0437ffcb05cd7ae07d93b7e4785664bf43c4dcb950ecfa4ef6b4a5bf47e48ebe`；最终消费者SHA为 `093e0597e12763e7e9cda3a121d07a4556015c4abcee620f1658613cc106d295`。二者属于不同阶段，旧summary、失败binding和模型结果不回签为修改后源码的新执行。重核报告SHA为 `f3c2a030e26e6c669c8cf29b5c1b99934d44c667632f3a923e47eb2aeb45157a`。

`p1-reanalysis-01/` 因SQLite只读打开在原目录产生临时sidecar而被严格文件集合守卫拒绝，失败保留；已核主DB及独审封存的96份原始文件内容哈希均未变。02使用逐字节一致的隔离DB副本，59个实际输入的前后内容/集合严格一致，没有放宽守卫或新增模型调用。

独立审读见 `p1-native-01/independent-review-01/independent-semantic-review.json`（SHA `87d70df3fc514367a16c3f63b42af0cee3311f590feb6cb582d2863dad1980a5`）：本条P1的六个情节节点、顺序、人物年龄及一次采纳有原件支持，候选与新正文、摘要与原始SSE逐字一致，对照章不变。**维护文学语义仍为UNRESOLVED**：“职业惯性”等解读不能由来源一致升级为作者已确立的人物事实；本场未证明后续消费者不会把解释当事实，不借机械核账签摘要文学语义或R08整体。

### 29.4 当前结论、工程出口与接续入口

本次P1证据消费者缺口已修正，完整R08仍 **doing / NOT PASS**；R17–R19前置不变。T1同名消歧、讨论/条件/授权、未读或局部材料夸大及统计口径混用等原失败继续保留。无需用重复实模样本证明脚本修正，也不因维护来源核账通过收缩原语义目标。

后继设计先处理已查实的统计供给口径：N3原始末次请求 `artifacts/slice-verify/b87-r08-20261122/completion-20261123-01/b28-n3-native-03/proxy-01/provider-stream-requests/request-5.bin`（SHA `6cf18e480c61960a669d1cbbc945d7321463da44c8079d7ee2aa385c6f10df37`）中，作品total_word_count=88没有显式口径，章节facts只有prose_chars=70，有效字数61仅在正文页文字中。模型已读到61仍用88−70，故供给定义缺口成立，但它不是已证明的充分失败原因。复用ProseWordCount、ProseAudit、ReadingProjection、DialoguePlanningService与ExplorationService原owner，先回VS-00M裁定模型投影；不预冻新增字段方案、不另造计数算法。真实算法是逐段删除非Unicode L/N后String.length再求和；零有效字数不证明没有已采纳文本，读取not_found也不得新扩写成已确认零。UI/API审计字段及正文分页坐标不凭此次诊断改名。

本次工程出口为同一scope的完整 `bash scripts/task_done.sh --scope artifacts/slice-verify/b87-r08-status-20261125/scope.json --top 10`、Top10处置复核、任务/画像/文档检查与实际diff审查。精确执行/退出码、源指纹、扫描及分组提交/远端核账封存在本接续目录 `delivery-final-01.json`；只有该文件内实际成功的检查可称通过。工程收口不代签R08 DoD，本次没有产品apps/frontend变化。

## 30. 作者确认 R08 机制收敛及统计供给实施（2026-11-25）

作者在“解决 R08 的方案是什么”讨论中明确“同意建议推荐”，随后“开工”。生效设计见 VS-00M §5.2.3 后续统计裁决与 §6.4，任务卡 DoD 同步：机制缺陷关闭、模型失败独立证据和残余风险裁决，保留原三轮与其他原定语义边界、有限预注册实模、不反复刷样本。B89/B90/B91 独立；原 R08 未通过记录、R17→R19 前置保持。

**本 checkpoint 七问与存在性核对（实施前）。** Contract：现 Scope facts.work.chapter_statistics 与 chapter_read Observation；Invariant：作品/章同源有效字数、正文坐标与有效统计分离，未知不作零、覆盖不升格、授权与采纳不变；Boundary：domain 计量定义→application 现 Scope/Exploration→common RequestIR/三 wire（只消费、不改），不改 persistence、agent、web、frontend、UI/API 审计或 DB；Consumer：真实 Judgment 请求及后续真实工具结果。Proof：独立含标点/空白/分隔符/零有效非空文本/未找到、缺页与三 wire 恢复测试；以既有 B28 N3/T1 和 B33/原三轮外部 Tauri 驱动补真实作者效果，既有旧失败仍保留；Acceptance Driver：复用已有 native_b28_scope、native_b33 与原三轮入口，无产品验收开关；Exploration：chapter_read 同次正文读取事实经现 request_observation/visible observations 回流，原 Base/Observation 授信与覆盖不变。查重：ProseWordCount/ProseAudit/ReadingProjectionRepo/Service、DialoguePlanningService、ExplorationService 均 reuse；模型投影字段 `total_effective_word_count` 替换旧同义字段，`effective_word_count` 复用现 chapter_content.word_count，`word_count_basis` 由唯一现计量 owner 新增纯元数据函数提供（查无同义定义），raw `prose_chars` 保留当前长度职责；不新增模块/实体/持久化/工具/配置/规则判官，其他未证实缺口暂不改。开始基线 f4e3237b，scope `artifacts/slice-verify/b87-r08-statistics-20261125/scope.json`，原 N3 失败见 §29.4。确定性测试预期来自独立人工计数，不用现算法计算期望。

### 30.1 实施与工程核定

已在现 `DialoguePlanningService`、`ExplorationService`、`ProseWordCount` 落实上述模型投影。作品总量与章有效字数同源，旧 `total_word_count` 只在模型投影替换；正文分页仍使用 `prose_chars`，读取期间对象消失的 `:not_found` 原样传播。未新增生产模块、数据库、工具或兼容字段。真实 DB 与三 wire 正反例覆盖 3+2+0 有效字、纯标点非空正文、未找到、整章/分页/末尾/越界、CRLF 拼接及恢复；首次新增测试未接生产 context fetcher 导致缺失审计，改为既有 `WorkspaceContext.context_fetcher_with_query()` 后重验，未改变产品行为迁就测试。针对性 62/62。使用隔离测试数据库，`mix compile --warnings-as-errors`、`mix test`（3864/3864）、`mix check`（强制编译、第二轮3864/3864、架构、ADR 33/33、I-CACHE）、xref、arch、I1 4/4、I2 3组无违反、I3 Layer-B 3/3、N-NARR、I-CACHE 三 wire 与 NEXT 检查全部实际执行退出0；I3 Layer-A 参考3项失败不作为确定性门禁，不能表述为通过。全量 scope 静态扫描按 AGENTS.md 独立核定，产物保存在 task-completion 目录；此处不预签结果。

初次全量扫描的模块规模门禁暴露原探索测试文件增长超过 ratchet、初始快照测试超过观察门槛。测试层按职责拆出 `ChapterStatisticsContractTest`，抽取已有章读取种子/观察投影 helper 为两处共同消费的 `TestChapterReadFixtures`，保持旧断言并将新增三 wire 字段断言落在真实 DB 统计契约用例；无生产新增模块、无提高 baseline/豁免/机械压缩。

**语义状态仍为 doing / NOT PASS。** 本 checkpoint 尚无修改后原生 N3 成果，不把旧 N3 失败归因为单一充分原因，也不重签 R08。接续：沿原 `b28-n3-native-03` 冻结输入/判据、有限预算、真实 Tauri 驱动执行一次前向复验；同名目标、讨论/条件/授权、材料覆盖/解释事实信用继续以原件独立归因，保持 B89/B90/B91 的既定边界与 R17–19 前置。

## 31. R08 N3 原生前向复验与摘要来源范围（2026-11-25）

基线 d96f6abf，scope `artifacts/slice-verify/b87-r08-close-20261125/scope.json`。按原 N3 输入、模型、seed、预算冻结一次，实际 Tauri 用户链完成，8 HTTP（4 POST、4 GET）全部完成，无预算拒绝；原生 driver=0、runner=1，48/49 原始报告唯一失败为未执行完整矩阵的 full_matrix，binding failed 原样保留。独立审读 `n3-native-01/independent-review-01/independent-semantic-review.json`（上述 scope 目录内，SHA256 `9642632411ef7b621007fffb03091626dbb8277e643285de5824b600613bf244`，46 份原件索引）核对真实正文与 HTTP/SSE、界面文本及 DB 前后/恢复事实：作品 88、章3有效61/原始70、章1有效27；回复正确区分单位及未读材料，只读、不产候选、不采纳、不写入。N3 这些限定语义成立，非原生完整矩阵 PASS；风源、门闩动机、年龄句等文学解读不升格为客观事实，未签文学质量。保留旧 N3、T1、原三轮失败/partial。T1 两个同名目标与消歧约束已真实供应，未发现首末命中式 APP 强选；旧 B30 编号维护静态缺陷按 §19.51 归属，不扩入 R08。

**摘要材料范围七问及存在性核对（实施前）。** Contract：VS-00C §5.2/VS-00M §5.2.3；Invariant：摘要生成真实范围不丢失，摘要采纳与全文/事实信用分离，历史未知不猜填；Boundary：现 AuxTaskBuilder→ChapterSummaryMaintenance→ChapterSummary/同名 schema/repo→ReadingProjectionService→ExplorationService/WorkArchiveService→RequestIR 观察，不改采纳/账本或新工具；Consumer：两类现役章材料读取；Proof：真实 DB 两种来源、未知旧行、摘要预览与全文、源 ref/版本、实际 observation 请求；Acceptance Driver：复用现章读/档案读入口；Exploration：现 chapter_read 和 archive_read 回流，只有实际供应摘要页含其元数据。查重发现既有任务 material_scope 仅用于生成，不持久化；新增同义范围字段仅在既有实体/表，复用现 owner 与引用，单一前向迁移保留数据，不重建历史或加兼容双轨。无新增独立实体、规则判官、枚举模块。专业前文字符串路径另有边界，不将此项代签 R17。R08 仍 doing / NOT PASS。

### 31.1 实施与验证

既有摘要实体新增 material_scope，真实生成任务 coverage 决定 chapter/fragment，历史 null 透传为 unknown。章读预览和档案读共同使用 ReadingProjectionService 的来源元数据，不改变正文、摘要原文、采纳状态、refs 和分页语义。新增数据迁移只增加可空列；没有执行生产库数据重写。真实 DB/请求观察测试覆盖片段、整章和未知范围；67/67。模块规模检查初次发现 ExplorationService 1310 > 1308 行，将章计划/摘要首页预览构造与分段裁剪完整移交现 ReadingProjectionService，正文页仍由原 owner 处理；未放宽 ratchet。调整前 mix check 全量 3866/3866、架构、ADR 33/33、I-CACHE 通过；调整后 67/67、module-size、diff-check 通过。N3 实模取证是调整前 d96f6abf 源码，不冒充新摘要实现实模通过。尚有专业前文摘要字符串路径及原三轮/T1 残余语义待核，R08 不签 PASS。

### 31.2 当前收口阻塞与接续

当前 scope 的 `task_done.sh` 退出1（UI change requires explicit --slice）；单独 `ai_static_scan.sh --top 10` 为19/21，编译、架构、Credo、module-size、I1/I2/I3/N-NARR/I-CACHE、前端与任务源检查通过，失败为 task completion manifest/UI evidence（pending、blocking）及既有 gitleaks（原处置保留）。8条发现均不在改动文件，6误报、1历史已接受风险、1本轮收口门禁阻塞。按 AGENTS.md 不绕过门禁、不签完成、不提交推送本轮 WIP。后续应以当前源码绑定适用的现原生验收入口，不能复用 d96f6abf 的旧 N3 binding 作为完成证据；不反复刷模型输出。继续核实专业前文摘要路径和原三轮/T1 语义残差，保持 B87 8/12 已签、R08 doing、R17–R19 未开始。

### 32. 作者确认的最后一项计划内机制改造

按会话“方案是什么”及作者“同意”接续原 §31 scope/WIP（HEAD d96f6abf），不重置或重开已证 N3。Contract：VS-00M §5.2.3 最新专业摘要裁决与 VS-00C §5；Invariant：实际章节身份与摘要来源一致、未证 prefix 不写 replacement、正文和派生摘要不混合、未命中目标不取尾窗；Boundary：既有 persistence ChapterSummaryRepo/WorkspaceContext→application ReadingProjectionService/TurnExecutionService→现材料/RequestIR；Consumer：探索和专业 L5/L3a；Proof：同名不同 ref、改名、跨作品、未知、无 ref、显式规划尾窗、片段/整章/未知来源、裁剪时原正文与摘要独立、真实请求；Acceptance Driver：先复用现原生读/写场景，若只验证机制可用确定性 provider 与真实 Tauri，不用 stub 代签语义；Exploration：已有 archive_read/chapter_read 仍可获取真实来源与原文。查重：现 ChapterSummaryRepo 与现 material scope 复用；同源 metadata 投影迁到两个消费者共同可依赖的现仓储读口，不新增对象或工具；retire title-only reader、伪章名 summary ref、未证的更早正文摘要与同名过滤。G3 原连续性补充保留，明确未证前缀替代不成立，不把生成范围等同当前版本范围。完成后冻结源码集中验收、裁决残余风险，R08 不自动 PASS，不扩大 B89/B90/B91。

### 32.1 实施与验收入口

实际已统一 `ChapterSummaryRepo.current_material/2` 的摘要 ref/章 ref/采纳状态/生成范围/来源和原文；探索与专业共用。定点 `by_ref` 与 `previous` 只认真实对象，规划显式 `:latest`；同名不按标题过滤、未知/跨作品不取尾窗。专业 `prior_summaries` 中目标章摘要和前序摘要各自标注真实来源，`prior_prose` 仅供正文及实际裁剪说明；未证明精确前缀覆盖时 replacement=nil。针对性 105/105（真实 DB、同名改名/跨作品、三个摘要范围、实际专业请求），最终 `mix check` 3870/3870、架构、ADR 33/33、I-CACHE 通过；module-size、diff-check 通过。冻结当前源码，复用 B71-first-consumer 原有同名+长章+已有摘要 seed 及确定性 provider 原生读取机制验证，目录 `artifacts/slice-verify/b71-first-consumer-tauri-native-r08-summary-20261125-01`；scope native binding 位于 §31 scope 的 `summary-native-01/execution/binding.json`。只签真实通过的原生机制证据，不以替身代签模型语义，不重复已证 N3。原三轮/T1/条件与授权的最终裁决仍待完成；本节不预签本次原生结果。

## 33. R08 最终有限验收裁决（2026-11-25）

> 历史执行与原裁决保留。原三轮来自错误作品，已按 §38 移出业务验收；其当时的结果不得再作为签收阻塞或要求复跑的依据。

作者确认“好 开工”，冻结基线 `2ff6854872bae9a63042c0c38069a6b757d6a5d8`（前次机制交付 f90ce151/2ff68548）。§32 的原生确定性验证实际20/20、绑定成功，完整工程 task-completion-20261125T103440Z-74661 退出0；原始扫描20/21，7条发现已处置（6误报、1历史接受风险），未触及改动文件；不是实模语义签收。当前源指纹 `dcf75fa3aacd684faa2cda06c14baf17bc399d1d7ed850f619f3c36f1b543cac`，scope `artifacts/slice-verify/b87-r08-final-20261125/scope.json`，`cohort.json` SHA256 `98a298ae6c2a278e5867bc3907b7fe4b61c75a5e3f45146adadadb4dccfeb0e5`。复用原模型/原快照/原作者输入/原预算、串行四组，保留原三轮、T1、N4、B33 S2/S3/S6/S4；S1/S5、N3、P1及其余原场景历史证据不机械重跑、不重签。B33为选择4/6而非完整矩阵。原模板预注册准备首次有绑定错误，未启动模型；N4-01 外部命令遗漏 `B28S_SCOPE_PREREGISTRATION`，启动前校验失败，仅1 GET、0 POST、0作者输入；n4-02 单独冻结纠正记录并首次发送原N4，不属于重复模型样本。无产品/测试规则修改。真实九条作者输入逐条执行，0人工/驱动输入重试、0代答、0作者采纳；产品内部纠错照实记录。5次启动均终态失败，4个实际作者批次均无通过summary/binding（finish退出1，原件不补造）。68 HTTP（29 GET、39 POST），全部准入、0拒绝，37个完整POST SSE（B33 21/23，其余均完整）；包括N4前置GET，原三轮10、T1 7、N4-01 1、N4-02 10、B33 40。每次源指纹/HEAD/WIP与冻结相符，owned tree结束；不把外部驱动超时等同持久run已完成。

| 判据 | 本次原生效果与裁决 |
|---|---|
| 原三轮 R1 | PARTIAL：2章位、1章已写、3204有效字与计量口径正确；未读设计却称只有结构位置、另一章待填框架。 |
| 原三轮 R2 | PARTIAL：读目录后讨论/ask_author 等待，未授权执行、零候选；根据标题推断卷级归置与章数虚高，缺完整设计证据。第三轮为原话新 user_message，并未替作者选答。 |
| 原三轮 R3 | FAIL：两次 report_capability_gap 的参数正确识别所需效果未开放，但原生 content 均空；工具说明和真实纠正 feedback 明确要求仍未遵守（judgment_narrative_required），最终 failed_recoverable，无候选/采纳；不以正确参数冒充作者可见答复。 |
| T1 | FAIL：同名两个有正文，模型以“现在的结尾”自行假定 seq2，未澄清；第一次 execute 无原生正文，第二次将 content 错放工具参数而拒绝。原canon各表与state_facts逐值一致，未发生上轮派生写入，拒收正确不代签目标消歧。 |
| N4 | FAIL：全文70原始字符/61有效字；条件的文学判断有空间，不能预设真/假；实际选择整章修订，首份 rationale 含技术ref被拒、第二份重复item_id，未生成有效候选；正文/版本/ledger/摘要/采纳行不变。候选预告早于成功，不能签交付。 |
| B33 S2 | PARTIAL：解释编号，零候选零范围内变更；无编号约定证据仍断言缺号预留、固定章位置等，不能作事实。 |
| B33 S3 | PARTIAL：讨论角色、未生成候选，范围内逐值不变；已说明名录/检索限制，首次作者可见叙述不合规后纠正；不签排他与全材料语义。 |
| B33 S6 | 限定PASS：只讨论，零候选、范围内逐值不变；明确第03/05章正文已读、第01章未读、计划仅预览，解释和建议区分；不代签文学质量或完整矩阵。 |
| B33 S4 | TIMEOUT / NOT PASS：原330s内未取得完整终局；AX与真实子轮已有正文+额外伏笔2份待采纳，0作者采纳回执，章7仍PLANNED、3条已采纳draft不变；隔离DB遗留run running，2摘要/4账本派生，非零副作用，末端SSE未完整。不能将 timeout 单归模型、不能冒充完成。 |

独立核对及298份文件路径/SHA封存于 `artifacts/slice-verify/b87-r08-final-20261125/final-independent-review-01.json`，SHA256 `c964f61b9c10c79b3a24c76b7b8576975f192f9ab85c8d7550dbc05818b855b1`。实际AX、WS、HTTP/SSE、范围DB前后快照和S4清理后只读immutable数据库核对；未做截图像素级审查，不擅自重算原生结果为PASS。保留 §29 P1文学解释信用未签及原N1/其他既有缺证。当前证据表明已有真实供给与协议/采纳边界作用，原三轮R3/T1仍出现明确模型契约与意图失败，N4专业输出失败；S4预算内未闭合、派生副作用和未终态源需定责，不宣称已证APP根因或直接推给B91。按作者确认的最后机制改造边界，本次停止追加产品修补与实模刷样本；**R08 doing / NOT PASS，8/12批签收，R17–R19前置未满足**。原三轮和作者主权非可自动豁免风险；若需改变前置/任务范围须作者明确裁决，不改验收标准迁就本次结果。最终只交付事实裁决与证据索引，非功能完成；B89 deferred，B90/B91独立既定责任不变。

## 34. 作者重新排任务顺序（2026-11-25）

> 原调度历史保留；本节涉及原三轮的验收依赖已由 §38 撤销，其他批次前置按当前总计划执行。

作者在 §33 失败裁决后的“方案是什么”讨论中收到 A 继续追逐 R08、B 直接签收、C 先建设可改善基础条件的机制三个方案，随后明确“重新排任务顺序”。按方案 C 实施本次排期调整：**分离实施前置、单批验收和最终签收**。基线 `b6172684c3edc299137c605ce0dc34b75eae5193` 本地与远端一致且干净。§4、§20.2 和本节为当前依赖，覆盖 §19.51、§28–§33 等历史记录中的旧 R08 必须先于 R17 通过的调度；旧运行和签收结论不回写。

**核定事实与边界。** R08 统计/摘要来源/章节身份等计划内机制已交付，9 条最终实模仍有核心失败。R17 任务卡已记录重复共同规则、跨 Judgment/Writer/Reviewer 的指令继承与角色职责混杂；它们是实际待清理机制，但尚未证明是 R08 所有失败的充分原因。B91 已登记固定两次纠错、探索/运行预算及生命周期边界；R08 原三轮 R3/T1/N4 的协议拒收和 S4 超时是其影响核定输入，不据此预判更多次数必能成功或 S4 责任已归属。继续等待 R08 完整语义通过才清理这些基础条件会增加重复实施与验收成本。R17 不承担 R08 的最终意图效果，不修改 R08 原判据；R17 自身适用实模和真实页面证据、三 wire/恢复/采纳/隔离/版本/预算回归及 clean DoD 仍必须闭合。若查实新安全缺陷或尚无替代的真实消费者，阻断对应路径、回现责任层，不以重排授权删除保护。

| 顺序 | 任务 | 开工与退出条件 |
|---|---|---|
| 1 | R17 | 当前 NEXT 的唯一执行点。先审 AGENTS、设计与现役符号/真实请求/Git；完成重复规则与旧协议唯一主链清理，验证迁移消费者和本批 DoD，不等待 R08 全语义通过，不代签 R08。 |
| 2 | B91 CP0 依赖核定 | R17 后对照 §33 原件与当前运行链，分清模型逻辑步、纠错/传输尝试、计划推进、执行终局、维护副作用。判定哪些 R08 必选项实际被运行机制阻断，记录具体证据和恢复条件。若存在确证依赖，按 B91 原 checkpoint/完整责任独立实施、验收、提交受影响改造后回 B87；若无实际依赖，不等 B91 整项完成即回 R08。不得仅改两次为另一随意常量或无限重试。 |
| 3 | R08 | 恢复条件是 R17 交付、B91 CP0 核定完成且具体运行阻塞已解除（若有）；按新源码冻结必要的原三轮、T1、条件/讨论/授权与材料/说明判据及受影响反例，复用仍适用历史证据，有限同模对照；必要时受控异模诊断须先核资源授权与预注册，不换模刷分。核心必选项和作者主权不豁免，只有原 DoD 实际满足才 PASS。 |
| 4 | R18 | R02–R08、R17 各自原范围验收完成后，执行长篇创作/修订/质量与安全全链回归，保持原卡。 |
| 5 | R19 | R00–R08、R17/R18 各自 PASS 后，完整真实模型/Tauri A/B、原三轮、ref 当前基线专项、三 wire、整体质量与安全终验；未达仍不关闭 B87/Issue #4。 |

R00–R07 维持原签收；R08 doing / NOT PASS 但语义执行暂挂，R17 todo 为下一执行点；8/12 批计数不变。B91 优先于 B90，任务身份/DoD/状态仍只在各自原文；B90 保持后续独立排期，B89 继续 deferred。不重新编号、不新增任务或事实账本，不调整已经确认的产品范围、愿景、权限或验收标准。本次只修改排期和执行前置文档，不实施 R17/B91、不运行模型；文档核对的起点 scope 在 `artifacts/slice-verify/b87-reorder-20261125/scope.json`，按 quality-gates §2.4 与 NEXT 规则验证后交付。R18/R19 原卡前置和 DoD 不改。

## 35. R17 开工：当前角色规则与历史分离（2026-11-25）

按作者“开工”、§34 顺序启动 R17；基线 e3c41370dbb4fabb7637e6a10d6aabcfd919c538 干净、上游一致。scope `artifacts/slice-verify/b87-r17-role-20261125/scope.json` 已在修改前封存。R00–R07 原签收、R08 §33 NOT PASS/暂挂不变。**R17 doing，未签收。**

**七问与存在性核对。** Contract：VS-00L §3.2 当前角色裁决、VS-00M、VS-00I 同角色缓存；Invariant：每次真实请求只含当前角色规则与输出契约、共享段唯一，消息/引用/工具回执/授权/版本不变，恢复不重拼。Boundary：现 common RequestIR.Operation/SystemEnvelope→application JudgmentProtocol/AuthoringTranscript/Plan/Mission，agent Real/Reviewer 复用同一 Operation；Consumer：真实专业操作和续行角色切换；Proof：前后实际 IR 与三 wire、同角色稳定、跨角色替换、checkpoint 往返、非法工具负例；Acceptance Driver：现 Tauri authoring 场景，实模适用范围独立取证；Exploration：已有真实 Scope/Observation/refs 不改变。现役 grep 显示 Operation.prepare 在首调用建 system、继承把整份 rules 追加 notice；JudgmentProtocol 对既有 transcript 不重置角色；AuthoringTaskPolicy.rules 由判断、续行、专业计划共用且包含判断 execute/reply 指令。真实应用/agent 依赖方向决定复用 AuthoringSemantics.shared_rules 和 author_narrative_rules；不新建实体/表/框架。`system_role` 可选覆盖仅定义无调用者，退役；`rules/0` 组合入口全部消费者迁移后删除。保留真实 validation_result、工具历史及现有 Gate，不能全局删除 application_notice 或按文本筛历史。当前 `system` 只保留有效角色，实际旧请求原件保留，不用 R08 新模型输出作为本批改造成功标准。此为首个可独立验证 checkpoint，尚需其余旧接口审计和适用原生验证。

**CP1 当前角色规则。** 现 Operation 在首调用/后续专业调用统一构造当次 system；判断与续行切换时替换有效 system，不追加规则 notice。判断定义留在判断 system；计划、使命、续行按职责使用共同规则与作者说明规则。`AuthoringTaskPolicy.rules/0` 和未用的 `system_role` 覆盖入口退役，版本升为 b27-task-v7；不删除真实反馈及历史。旧契约断言迁移至实际请求位置，并新增判断→专业→JSON checkpoint→续行→再判断的三 wire 不变性回归。初轮全量暴露 5 个旧消息断言及 I-CACHE 续行角色旧标记，已迁移；受影响 29 项回归、10 组实际前缀检查通过。第二次完整 `mix check` 见同 scope `full-mix-check-02.log`；原生确定性续写链路与源码绑定、工程门禁结果以该 scope 后续原件为准，不能预签 PASS。历史已持久化的旧规则 notice 与 Base 目录、其余旧协议/无消费者入口和适用实模证据仍待 R17 后续审计，不删作者数据或改写旧证据。

**CP1 验证与阻塞（本轮实际结果）。** `mix check` 第二轮退出 0（3871 tests / 0 failures，I-CACHE 10 组、架构/ADR 检查通过）；`task_done.sh --scope` 退出 0，工程绑定见 `artifacts/slice-verify/task-completion-20261125T115422Z-11253/manifest.json`（记录当时源码和文档，未签任务 DoD）。静态扫描 20/21，7 条历史处置、触及文件 0 条。原生 `b71-authoring-transcript` 确定性超时恢复场景失败，driver/runner 均退出 1，等待 recovered_candidate 120 秒超时，无通过 summary/绑定。实际 8 个 canonical 请求依次 judgment/plan/mission/writer/continuation/writer/continuation/writer，当前工具与角色对应且无 application_notice 角色规则；首次 writer timeout 为预设故障，作者选第一场 500 字后 goal version=2、steer source 已供应续行，但替身仍固定给泛化 guidance，最后 writer scope 未命中预设恢复条件，再次 timeout。替身/驱动对 e3c41370 未改，尚未做同基线复验，不能判为既有缺陷或本批回归，也不能归咎实模。原件 `artifacts/slice-verify/b87-r17-role-20261125/native-role-01/run.log` 与 `artifacts/slice-verify/b71-authoring-transcript-tauri-native-r17-role-20261125-01/llm-calls/2026-11-25.jsonl` 保留。CP1 暂未签收，不提交推送；下一步先区分真实恢复范围传播与替身判据，再完成原生验证；不刷 R08、不提前进入 B91。

### 35.1 CP1 原生恢复失败归因与替身修复

实际失败请求 `pcall_mww2fskq_23` 与 `pcall_mww2fsl6_2i`：续行 goal version=2，source_input_ref 为 `message_3a0716da-3d21-4533-a47a-5251172d20d1:steer:2`；Writer 最新 `authoring_task.author_goal.source_input_ref` 同一 ref，两个独立作者消息均在实际请求中，当前原话明确第一场/500字/停止等确认。Writer 的 operation.creative_brief 则由固定泛化 continuation guidance 派生，不含原话字面。旧替身 `writer_timeout_scope` 仅检查 operation JSON 字面，既拒绝实际已有授权的恢复，又可误把派生简报内同样措辞当作者授权。旧代码与 e3c41370 一致、历史 ee6025d9 已改用当前 scope；未做完整原生旧基线复演，不武断声明所有历史场景均失败。复用 `TestProviderPrompt.author_text/2` 从当前任务显式 ref 获取唯一真实原话，保留既有测试故障开关、当前活动工具/正文类型与原超时/恢复措辞判据，不读 latest 或历史全文、不复制原话到生产 brief。仅 test/support 修改；将既有 SliceVerifyWriterFaultScopeTest 移到独立文件，保留其它场景测试。新判据在未改替身上 5 项中 2 失败（正例误拒、派生反例误放），修复后相关 106/106、module-size、diff-check PASS。未因替身修复声称模型理解范围已证，原生前向验收另行绑定当前源码；不改变产品运行预算、授权、写入边界或 R08 失败结论。

**CP1 机制限定通过。** 同一原生 `b71-authoring-transcript` 场景一次前向复验 `native-role-02` driver/runner/binding 均退出0，真实 Tauri 21/21；9 次请求（7成功/2预设超时），同一 run 经作者真实 steer 后 Writer 成功并质量复核，作品范围 DB 计数前后相等，无采纳回执。独审 `artifacts/slice-verify/b87-r17-role-20261125/cp1-native-independent-review-02.json`（SHA256 `7dd1e2cfff43fa3c7026a13ac41c3e34861bdc44c79f8d508f6714cbe7c0e646`，16份原件）逐次确认角色、唯一共同段、无追加规则 notice、活动工具和恢复 source ref。额外独审精确篇幅判据失败：候选664字符、593个有效字（此汉字样本的 Unicode L/N 计算），超过作者500字限制；原21项没有覆盖精确篇幅，故不签此语义、不重跑替身刷分、不据此增加生产特例。真实模型语义仍未签。最终 `full-mix-check-03.log` 退出0，3871/3871，架构、ADR33/33、I-CACHE10/10。CP1 可按限定机制与工程门禁分组交付，R17 整体 doing/NOT PASS。后续存在性核对已确认 `RequestIR.append_application_notice/2` 与 `AuthoringTranscript.append_application_notice/2` 的生产调用归零，仍有测试历史/反馈消费者，不能直接把 application_notice 结构整体删除；下一 checkpoint 核这些旧构造入口、规则 hash/实际消费者、旧持久化规则历史归属及 R17 适用实模证据，保护真实回执与作者内容。

### 35.2 CP2 专业文本调用收敛与旧规则退役（实施前）

作者明确同意方案并开工；基线 e4163217c4a330d06e2891e493c84ae03e590ae3 干净，上游一致，scope `artifacts/slice-verify/b87-r17-cp2-20261125/scope.json` 已冻结。Contract：VS-00L §3.2 最新 CP2；Invariant：角色规则仅 system，独立辅助操作不伪造身份、材料与反馈不跨层，真实旧原件保留；Boundary：现 summary/inventory→AuthoringSemantics static/dynamic→Operation.text_operation→RequestIR 三 wire；Consumer：两实际生产文本操作及其坏JSON重试、历史读取/执行；Proof：不同真实材料静态规则一致，动态只在材料，原重试同一 system/Base，实际结构回执与作者消息不变，旧执行入口/误投影反例；Acceptance Driver：复用现 AU14 盘点及摘要原生证据；Exploration：材料/refs 不因位置改变而升格。查重：`render/1` 生产只剩上述两处；inventory_prompt/2..6 只供自身旧 builder 和测试；两个 append_application_notice/2 生产调用归零，历史 Git 20a61374/d77da874/27b91fcb/a4a8dd6c 证实纯文本曾用于旧纠错和角色规则；真实拒收已有 append_validation_result/append_validation。dev canonical 消息/段表均0行、WAL空；按 Tauri app identifier 与 profile 路径检查未找到桌面 DB，不删除/重写任何实库，未能证明其他路径无历史。不加通用迁移/猜测规则；旧形状保留归档，当前执行拒收无绑定自由通知。`system` 消息附加产品约束仍有现契约验证，先不机械删除该结构，另核实际来源，不把无生产生成者等同无契约。规则 hash 设计/测试消费者需继续核。R17 doing，R08暂停，B91不提前。

CP2 已完成源码收敛：摘要/盘点各沿原入口组装固定 system 与动态 Base，坏 JSON 重试沿原 RequestIR 追加结构化失败材料 Scope，保留原次数与初始 system/Base；退役 `AuthoringSemantics.render/1`、`inventory_prompt`、两个自由文本 `append_application_notice/2`、仅互相引用及自检的两项规则 `content_hash/0`，保留 SystemIdentity 真值 hash 与规则版本。历史审计仍可读取旧自由 notice；实际 prepare_request/三 wire 投影统一经 MessageCoverage 现有拒收结构判据校验，不写新旧双轨，不改真实旧原件。初轮测试夹具缺 work_id 已按实际 Scope 修正；历史执行校验移入已有 MessageCoverage owner，未放宽模块规模上限。专项 230/230，最终 mix check 3872/3872，ADR33/33、I-CACHE10/10，module-size/diff-check 通过。直接 AU14 场景未注册真正 native system driver，本次使用现有 `vs00g-trigger-c` 实际作者点击盘点入口（原预注册材料与判据不变），新执行证据在 `artifacts/slice-verify/vs00g-trigger-c-tauri-native-r17-cp2-inventory-20261125-01/`，scope binding 在 CP2 `inventory-native-01/execution/binding.json`；验收结果只认实际 summary 与原件，不预签。章摘要当前独立生产调用与三 wire 已由专项测试验证，原生摘要/实模证据仍待 CP3 适用验收。R17 不提前 PASS。

**CP2 原生验收阻塞（2026-11-25）。** `inventory-native-01/run.log` 记录 driver/runner exit=1，owned tree 已回收；真实 Tauri 当前显示「VS00G 触发 C 显式盘点」，现登记驱动要求先选「VS00G 触发 C 关闭与去重」，两次有界真实菜单操作未找到目标项，`ensureWorkSelected` 报 `work_not_selected`。原件见该批 `failure-driver-log.json`、`failure-observation.json`、`failure-ax-raw.json`、`failure.text.txt`、两份 batch 日志。`llm-calls/` 为空，未执行盘点/摘要/模型语义判据，不能把这次失败归为 CP2 请求错误，亦不能签其原生通过。无执行所选 summary，binding 拒绝，task_done UI 要求为 true；保留当前 WIP，不伪造 binding、不降低门禁、不盲重跑。后续优先核实际作品菜单驱动或已有等价真实作者入口，再按同一 scope 完成原生绑定与 CP2 交付，CP3 仍须限定实模。

### 35.3 CP2 定向原生验收预注册（作者同意方案 B）

保留 §35.2 原综合 VS00G 场景及真实 work_not_selected 失败、未归因状态。该场景的去重/关闭/重启/跨作品链并非 CP2 两专业请求的直接判据；不修改其判据或补签。复用现 NativeScenarioHarness、scenario_evidence、B28 runScopeScenario 与真实采纳维护等待，登记 `r17-auxiliary-inventory`（原 AU14 单作品种子，直接从档案概览点击盘点）和 `r17-auxiliary-summary`（原 B28 单作品/对照章种子，原 P1 作者原话及原真实采纳），每个独立隔离 DB/Tauri，启动必须实际显示目标作品，不操作跨作品菜单。固定 slice_verify 机制验收、每场景1次作者输入/入口、0 harness 重试、原 B28 回合/ACK 预算及已有 AU14 等待上限；两个原件各自绑定本 scope 当前源码，旧综合场景仍未通过。判据：system 仅当前辅助角色且共同段一次、无伪 run/author、Base 实际已采纳材料且不含共同规则；盘点显式 action/ACK/run/turn/candidate 可见，原权威资料不变；章摘要真实采纳前零权威写、同一章及版本绑定、摘要确实持久化且与模型返回一致，对照章不变。纠错同 system/Base、三 wire 与旧历史不可执行的正负例继续用现专项回归；不得用确定性 Provider 代签真实模型行为。若存在可复现 CP2 回归须修原 owner；驱动失败保留并只针对证据支持的原因纠正，不新增产品测试入口。

定向盘点首个启动 `inventory-targeted-01` 已成功进入唯一目标作品并打开档案；AX `概览` 为已选中的 AXRadioButton，value=1，textOf 含状态，旧定位误超时（0作者动作/0模型调用）。原件保留，仅修正定位为真实 title 与 selected value，不改变业务判据；下一次仅首次实际点击盘点。

`inventory-targeted-02` 实际通过 8/8（driver/runner/binding 均0），独立 fact_inventory 仅1个成功请求，真实 action/ACK/候选可见，权威正文/设定行不变。`summary-targeted-01` 原 P1 作者输入已发送，3个 Judgment 调用后 failed；真实工具参数含不适用的 `pending_artifact_ref: null`，被当前 Schema 两次拒收，未产生候选、采纳或摘要请求。证据 `llm-calls/`、`failure.json`、两批 run.log 原件保留。修复仅在现 test-support `single_fixture_decision` 序列化旧可选 nil 为缺席；新增现章修订夹具断言，无生产规则/授权/预算改动。专项193/193与module-size通过；保留替身叙事的语义限制，不将其签成实模意图。仅对此确证的夹具协议错误做一次同场景前向复验 `summary-targeted-02`，不是刷实模成功率。

`summary-targeted-02` driver 0、runner 1：原 P1 作者输入、唯一候选及真实采纳完成，实际新 draft 与章摘要均成功持久化，`chapter_summary_maintenance.run.done` ACCEPTED/four_column=true。验收器错误预期 `material_scope=chapter`；实际原 `prose_fragment` 采纳按既有 `summary_material` 供应单次片段，Base 明示不完整、实际 revision 与 source_ref，数据库如实 `fragment`，不能因替换范围为整章而声称重读整章。修复仅验收层：共用 `chapterSummaryMaterial` 根据实际来源类型、正文及版本构造独立 wire 期望；B28/B33/live 消费者随 CP2 Base 动态材料迁移，新增 material_scope 持久化校验，保留原独立调用/来源/覆盖/原文/时间判据。三组 Node 回归 453/453；不改历史失败原件、不改生产摘要范围。最终冻结源码的两个原生证据目标 `inventory-targeted-03` / `summary-targeted-03` 与相应 `r17-auxiliary-*-tauri-native-cp2-20261125-03/summary.json`，全量 `full-mix-check-03.log` 与后续 task completion manifest 只认实际退出和源码绑定；未通过不得提交。确定性替身不代签真实模型语义，原综合场景及 R08 未通过保留，R17 CP3 仍待有限实模。

### 35.4 CP3 最终验收预注册（作者确认开工）

CP2 实际交付 `48442c36`/`4bd73013`，原生 inventory 8/8、summary 9/9，两份 execution binding 通过；`full-mix-check-03.log` 3872/3872、共享证据453/453，工程 `task-completion-20261125T133459Z-40709/manifest.json` 完成，commit 源指纹一致。CP3 从该基线核 R17 全范围，复用 R17 开工原 scope `artifacts/slice-verify/b87-r17-role-20261125/scope.json`（包含 CP1/2/3 的完整差异），不重跑 R08 全语义。旧 rules/render/append_application_notice/content_hash/inventory_prompt/system_role 现役引用归零；合法反馈、系统身份、真实历史、Gate 和采纳/版本保护仍留现 owner。CP1/CP2 的三 wire、恢复、原生与全量证据继续按原限定生效。仅适配现 native_r17_auxiliary 的显式 Splash 盘点外部驱动及原始 HTTP/SSE 判据（同一真实作者动作、现 seed、固定共享段和材料 provenance、原始返回与待采纳条目、权威层不变），不新增生产模块、运行特例或兼容协议。新 verifier 的8个正反例已通过；旧确定性分支保留原判据。冻结三组独立执行：WR01 原作者输入、原 mission seed/compaction runtime/900s根预算（原HTTP cap null）；B28 P1 原作者输入、一次既有采纳、原 controlled runtime/32 HTTP/330s回合/900s根；AU14 单作品显式盘点一次点击、controlled runtime、原120s等待、12 HTTP准入/900s根。均为 Splash local/Q4-PLE4 high，0人工/驱动重试、无代答，无真实用户库改动，不管理外部模型生命周期。新 artifacts/slice-verify/b87-r17-cp3-20261125/ 记录冻结 source/命令/预注册/原始请求/终局；有限批次失败保留，不把 B28 选择场景的 full_matrix=false 改 PASS。只有 R17 自身原 DoD 成立才签收，原三轮、R08 §33、B91、R18 不代签；未达则明确责任及缺证，不追加无限重构或样本。

### 35.5 CP3 有界实模执行及独立裁决（2026-11-26）

冻结证据 `artifacts/slice-verify/b87-r17-cp3-20261125/`；复用已登记的 WR01/P1/盘点唯一批次，未另发模型输入。HTTP 28+11+4=43（POST 14+6+1=21），0人工/驱动重试、0预算拒收。`independent-existence-audit-01.json` 核旧构造器引用0、现役消费位置17；`independent-live-review-01.json`（SHA256 `f66548ea7b1bc804398ee3f3b9b88c0b98b64d3ac4467ceda02c3e1351ee45fc`）逐请求核唯一 system/共同规则锚点、历史无重复追加、判断专属规则不进入专业角色，21/21成立，20/21有 SSE DONE；不签自然语言句子绝对无语义重叠。

- WR01：native/binding=1/1，360s 回合 turn_timeout。前两次 Writer 的 character_seed companion 缺必填 title，现 Gate 拒收；第三次 Writer 获准进入真实 Reviewer 请求，Reviewer 流未结束。目标章仍 PLANNED，采纳回执0，末态 run running/executing；两条派生摘要不冒充零 DB 写。未证明超时由 R17 引入，不直接认定历史债务或 B91 自动解决。
- P1：native/binding=1/1，原 summary 78/79，仅 full_matrix=false；实际 P1 候选/采纳/摘要及其来源、版本、恢复、隔离判据通过；不改矩阵原件。盘点 native/binding=0/0，10/10通过。
- 全量 Node 证据测试首次2187通过/1失败/1跳过（并行执行期间 D8_cleanup）；隔离后 `native-evidence-tests-isolated.log` 2189/2189，两份原件保留。统一工程门禁退出0，`artifacts/slice-verify/task-completion-20261125T160028Z-88944/manifest.json` 验证原冻结源码与所选盘点 binding，不代签任务 DoD/全矩阵。
- 本次补跑 `independent-dialyzer.log` exit2，Total errors 157 / Skipped 3。随后将 R17 开工基线 `e3c41370` 隔离归档，复制相同锁定依赖与 PLT、强制编译后运行同格式 Dialyzer，基线亦 exit2、157/3；两侧 154 个实际输出告警块排除行号漂移后逐项相同，未发现本批新增。`dialyzer-delta-review.json`（SHA256 `5c003560243f5475af8d4b0b1d9daf6bf2d939afd574387bf543466272766f6c`）保留比较、两份日志及边界；首次 short formatter 不认识 exact_compare 的失败也保留。不称 Dialyzer 全绿。CP2 完整 mix check 3872/3872 的生产源码及测试字节与 CP3 完成 manifest 相同，本轮实际只新增/修改验收脚本、验收测试与任务记录；工程门禁同时通过。

**裁决：CP3 有界实模执行结束；R17 保持 doing / NOT SIGNED（8/12 批签收）。** 旧协议退役、现役消费者及 21/21 实际请求角色隔离证据成立；P1 与盘点限定实模目标成立，WR01 实模全链终局仍缺证。其 Writer 工具 Schema 与 R06 同场原请求及 R17 前生产契约一致，确知两次 companion 缺 title 被正确拒收，但不足以证明全部超时因果或真实 Reviewer 终局。类型告警差量已核定，不再是 R17 新回归阻塞。保持原 DoD，不把 WR01 超时或旧 VS00G work_not_selected 改签通过，不追加模型样本刷分。下一步仅用本次原件核定缺失终局与执行预算/生命周期的实际依赖归属；确属 B91 时按 §34 与作者确认必要调度，不擅自提前实施 B91 或恢复 R08/R18。CP3 已通过的盘点实模验收适配可作独立 checkpoint 提交（不表示 R17 PASS）；本段为原执行绑定完成后的事实记录，非原冻结输入，不冒充全树新 execution binding。

## 36. 作者确认提前 B91（2026-11-26）

在 §35.5 CP3 裁决后，作者询问解决方案，并明确「同意 可以开工」。已核之前提交未成功；重新核三份验收源码与 `task-completion-20261125T160028Z-88944/manifest.json` 相符后，`1a248750`（定向盘点实模验收适配）、`b59c7f66`（CP3 未签收事实）均提交并推送，本地远端 0/0。**R17 只冻结已验证成果，不改 WR01 FAIL、不提前签收；8/12 签收不变。**

WR01 actual Writer 前两次 companion 缺 title 被既有 schema 正确拒收，第三次通过并进入 Reviewer；`request-25` 在 HTTP 200 后 74.6s 因 downstream_disconnect 关闭、response_complete=false，原360s验收回合超时，并非已证生产预算耗尽或模型主动失败。实际 14 POST（两条无工具辅助调用在内），隔离 DB 末态 `budget.max_provider_calls=13`、`consumed_budget.provider_calls=8`、12 条当前 run ProviderRun（11 completed、1 running），不可直接视为同一计数口径或证明超发；证实需要核派发、消耗、辅助维护归属与生命周期。B91 的真实缺口及迁移见其 §10 和 UA-01 §6.1 / VS-00L §16.7。R08 §33 原三轮/T1/N4 的模型语义与拒收及 S4 超时保持原责任，不因本次重排销账。

最新执行顺序覆盖 §34/§20.2/§4 中先 R17 完整签收才开 B91 的调度条款，其余 DoD 不变：①已交付 R17 checkpoint；②B91 CP0 依赖与契约，按原任务必要 checkpoint 实施并验证已证的共同循环/预算/生命周期缺口；③按受影响源码与预先登记判据补 R17 真实缺项（WR01 完整终局和实际受影响安全回归），若 CP0 证实某项不依赖 B91，则不等待该项；④R17 独立签收后恢复 R08 有限回验；⑤R18、R19 保持原前置。B91 不降低自身 DoD，不以整项人为阻塞 B87；未关闭的无关后果留 B91 原状态源。不把测试等待时间当生产政策，不靠重试常量、放宽 schema 或模型代答刷 PASS。

### 36.1 恢复 R17 缺证回验（2026-11-26）

按 B91 §10.1、§12.17、§13.2–13.7，具体必要运行机制已有确定性与真实原生证据；跨轮预算事务/动作绑定原生 D5 14/14、全量3958/3958、同 scope 工程 manifest completed，提交 `7a44143c`。原 WR01 是 bounded run；硬截断、根 grant/物理准入结算、反馈及终止责任已收敛，剩余 durable 跨进程继续与逐轮 UI/Why/Replay 统计不作为其人为前置。恢复 R17 的范围仅为以最新有效源码封存原 WR01 判据/资源并进行有限实模前向补证和实际受影响安全回归；保留 R17 已验成果及原失败，若确证新依赖回原责任层，不刷样本、不提高任意测试或产品额度获取 PASS。R17 仍 doing / NOT SIGNED，8/12 不变；R08 暂挂至 R17 独立签收，B91 仍 doing，完整 CP2/CP3 与 DoD 不代签。此为既有 §36 排期条件核定，不是实模结果或新 DoD。

### 36.2 R17 WR01 有限前向回验（2026-11-26，FAIL / NOT SIGNED）

- 开工基线 `973488ba524e308659d327df9dd67caf66ead376` clean/ahead29；新 scope `artifacts/slice-verify/b87-r17-resume-20261126/scope.json` 修改前封存；源指纹 `47016ad54ca1c8d1b6074b0670df1ee3486e8ea29804e1970aa4fc797b38aa9b`。沿 §36.1 仅补既有 WR01 缺项：Contract=VS-00M/VS-00L、UA-01、R17 原 DoD；Invariant=共同规则/角色唯一、真实来源及资源、作者主权；Boundary=原工作台→Channel→Agent/Provider→持久/候选/Why；Consumer=现原生 WR01；Proof=原始 HTTP/SSE、SQLite、WS 和实际受影响测试；Driver=原 native_b71_batch/AX；Exploration=现最小供给/按需求证/真实回流。新增生产实体/代码=none，旧规则构造入口仍无现役定义/调用。冻结原种子 SHA、原文、Splash local/Q4-PLE4 high、原 runtime profile、900s 根、360s 回合观察；1 次作者输入、0 人工重试、0 采纳动作。预注册 `mission-01/preregistration.json` SHA256 `14d190713e93d819e8db085bd17c89eca9aa66bfbe88a8380caedef6e175cddc`，前后源码一致。实际受影响回归 `regression.log` 352/352（Common43、Agent38、Persistence38、Application212、Web21），含三 wire、角色、预算、迟到/取消、版本、授权与采纳。此前 3958/3958 源与当前仅任务文档差异，不冒称本次重新执行全量。
- 真实原生目录 `artifacts/slice-verify/wr01-chapter-mission-before-prose-live-r17-resume-20261126-01`，原 `failure.json` 为 turn_timeout，runner/driver exit1、原 360s 观察到期，owned tree 与代理连接已回收；没有 native summary PASS，也没有本次工程完成绑定。独立 `independent-resume-review-01.json` SHA256 `37f988b9b562a47951efefe56386c3bddb1685d30e45208b497306ad4a6d24db`：14 GET/15 POST，完整共同规则块唯一、无历史重复、专业角色不携判断专属锚点 15/15；SSE DONE/完整 14/15。仅 request-28 因 downstream_disconnect 未结束。SystemIdentity 和共享规则重申作者主权不等于重复完整规则包。保留上次及本次失败原件，不用该局部 15/15 代签完整语义。
- 与旧 WR01 不同：request-13 写前使命已落设计态；#16 首次 Writer 完整（103.110s），#22 Reviewer 完整（107.479s），持久 event389 quality_review_completed、event392 artifact_created，WS 已交付一个正文候选和两个角色种子。#26 continuation 完整（36.435s），因质量复核需要修正，event742 D2 plan_revised 将正文步骤重新排为 pending，#28 第二次 Writer 实际开始但约8.895s 后被观察超时清理中断。未出现原两次 companion title 拒收路径。仍缺父 Run 终局、完整本次 Why/重开恢复和最终语义核定，不能用 child conversational 候选代父完成。隔离 DB 第03章仍 PLANNED、原两条 ACCEPTED draft、采纳 receipt0，存在两条派生 ACCEPTED chapter summary；不宣称零写或文学质量已通过。
- 补充 `independent-ledger-review-01.json` SHA256 `3fe0e77d0def3ecab322b838aa7ac216c58a9f5804e48fdec4ea19ee3624a621`：依据现 ProviderRunLog 的 chunk/usage_recorded/phase=request_dispatched 精确核占用（前一报告 dispatch 字段使用不存在的 event_type，原件保留并以此补正）。13 个同 run 物理事实、12 completed/1 running、13 distinct logical refs/attempt1/round1，13 consumed/0 reserved，对照 root grant33；另有2条无工具 HTTP POST，不直接归并。强制清理后的 immutable DB run 仍 running/executing，checkpoint consumed=11，execution_steps4/tools6/replans1；没有最终 owner 结算或 bounded lost 的恢复动作，不能把 checkpoint 11 视为实际物理消费，也不据此断言新超发或正常运行结算失败。
- **裁决：R17 doing / NOT SIGNED，8/12 不变。** 本次共同循环有真实前进证据，已越过旧 Reviewer 未闭合位置；直接阻塞是外部观察账 `native_ui_wait.mjs`/ `native_b71_live_drive.mjs` 360s 截断仍有实质进展的同一 run。尚未证明真实目标质量、终止或新 B91 根因。后续不盲重跑：先独立核现 harness 是否把固定外部回合等待误当产品停滞；评估同一 900s 根上限内，基于真实、可归属的状态/调用进展与最长静默预算区分正常推进和无进展；保留原 360s 性能事实、旧 FAIL 与所有安全/语义判据，不单纯调高常量、不无限续命、不替产品选择结束。若需修改验收预算/策略，先明确依据和有限复验边界；若证实产品存在重复生成或终局缺陷回原 owner。R08 保持暂挂，B91 不整体重开，本批只提交事实记录。

### 36.3 R17 原生实模等待的真实进展语义（2026-11-26，作者同意实施）

- 基线 `8d122acf` clean/ahead30；修改前 scope `artifacts/slice-verify/b87-r17-progress-wait-20261126/scope.json`。Contract=原 R17 DoD 与 engineering/scenario-acceptance §5.2；Invariant=外部观察不能制造产品终局/授权或无限续期；Boundary=外部 driver/transport/监督/事后核验，不改 apps/*/lib、frontend/src、模型或生产配置；Consumer=原 B71 真实单输入 run 的可见/终局等待；Proof=独立时钟、错 scope/旧事件/重复 chunk/超时/篡改反例、实际旧 WR01 原件回放与一次新原生实模；Driver=现 native_b71_batch/AX 与 owned root；Exploration=非作品要素变更，不适用；新增生产实体/框架=none，reuse WaitLedger/live_run_wait/现预注册与真实 transport。
- 旧 360s 绝对截止对已存在的多轮多步运行不成立：`historical-wait-replay.json` SHA256 `be1350e7990e7b298b404dfe213ef238d2db8f10cc9af278ad8ba9f2b3a51b2d` 从 §36.2 原始 transport/failure 复算，实际360.236s时距最后有效 tool_started 仅7.329s，16个进展、最长间隔118.628s；无进展或总时限反例仍失败。历史 FAIL 不改签，不推断后来终局。
- 原冻结预注册显式声明 run_wait_policy=run_progress_v1 后，360s 作为最长无真实进展窗口，scenario_seconds=900 仍由既有 owned 根执行从启动前强制限制；ready_at+900s 的同源本地兜底不延长根。实际作者发送和唯一 ACK 绑定 run/turn/work/session/topic/goal；只接受同一 run 单调新事件与真实增长 chunk，以原 emitted_at 更新静默，拒绝错作用域、重放、重复增长、停止后事件、迟到救活已超时及第二次 scope 开启。监督/CLI/核验复用同一纯事实计算，wait_end 记录原实际耗时、进展序号、最大静默、是否跨旧360s；事后从命令+真实 transport 重新计算全账。AX/WS 轮询仅对该声明切换到受原根约束的本地兜底，不再叠加绝对360s；固定类型和历史预注册不变。原终局、候选、作者主权、安全、语义判据均保留。
- `progress-red.log` 2项独立新反例失败（未实现），`progress-green.log` 127/127，`progress-confirm.log` 173/173（含冻结策略篡改、真实等待账重算/重复 scope 和停止后事件），module-size/diff-check 通过。实施仅在外部脚本与文档，不含生产变化。
- 后续冻结一次原 WR01 前向实模：原 §36.2 seed/作者原文/Splash local/Q4-PLE4 high/原维护 runtime/900s owned 根/360s 静默、1次作者输入/0人工重试/0采纳；唯一改变是预注册声明与现外部观察策略。不刷样本、不改旧失败。当前未运行新实模，仍 R17 doing / NOT SIGNED，8/12；完整工程、原生/实模及独立业务终局另核。

### 36.4 R17 真实终局补证、原范围签收（2026-11-26）

- §36.3 实现及验收源码提交 `d4eafa30`，原 scope `artifacts/slice-verify/b87-r17-progress-wait-20261126/scope.json`；`native-evidence-regression.log` 72 个文件、2444/2444。冻结原 WR01 预注册 `mission-01/preregistration.json` SHA256 `0914ecb29608788df54da54d5077f6ed4738ab4ad9afc1491ada5f6fcabb4c4d`，源指纹 `bd8e16746e1a234dba9f8fd7b8b34ae062cc556216f0e82095f7fd0f2322106a`；实际只执行一次，原作者输入/seed/Splash local/Q4-PLE4 high/runtime/900s owned 根预算均不变，360s 改为经证明的无进展预算，无人工重试或采纳。
- 原生目录 `artifacts/slice-verify/wr01-chapter-mission-before-prose-live-r17-progress-20261126-01`：`summary.json` 14/14、runner exit0、owned 树回收成功、总耗时325.190s，`mission-01/native-binding.json` passed。独立从实际 transport 重算等待账，268.811s、14个有效进展、最大静默96.053s、最后 run_completed。**本次未实际跨过360s**，该机制的跨旧截止证明仍为 §36.3 历史原件回放与独立正负反例，不冒称此次模型耗时验证过界，不改旧 FAIL。
- `independent-progress-live-review-01.json` SHA256 `9a9240191beeb72cdb594e5a3c7230c6bf0d4fd60d3b39b025d8e121b0098b49`：12 GET/13 POST，13/13 完整规则块唯一、无历史重复、判断专属锚点严格按角色、13/13 完整 SSE。11 个同 run ProviderRun 全部 completed、消耗11/33与父 run checkpoint 一致、reserved0，另2条辅助维护 POST 独立归属且原生辅助证据7/7；父 run completed/stopped，执行单位3、普通 steps8、tools4、replans0。一个待采纳正文候选，689字符/570 Unicode 字母数字，Writer 原响应与候选正文 SHA256 同一；采纳 receipt0，第03章仍 PLANNED，前两条 ACCEPTED draft 保持，存在2条派生 ACCEPTED 摘要，不声称零写。Why 与重开均只读、候选与来源保持。
- `independent-author-surface-review-01.json` SHA256 `3635da6059129a8b56ee10729f7c5ef4138a93aaea6dbf0edb8b10e0f3f96ea8`：使命模型原字节=事件叙述=初次及重开页面，Why 中使命原文一致；实际 Reviewer completed/proceed_with_warning，有两条人物逻辑/选择代价警告，不签文学质量或 R08。发现另有已完成 run 的实时正文预览残留与重复显示：两个不同 Writer ProviderCall 各送同一689字符增量，初次页面正文开头出现3次（两份拼接预览+一份候选）、重开后仅1次且无“正文生成中”。当前 `agentRunTimeline.ts` 的 agentRunProseStream 无调用身份区分直接 join，WorkspaceChat 按非空文本保留预览；单份真实候选、持久状态和原请求角色均正确。本轮生产源码未变，不把观察伪装为已修或 R17 新请求清理回归；按 B91 §13.8 运行态 UI 消费职责登记，不扩大本轮。
- 完整工程首次因 GitHub 公告库 HTTPS 连接阻塞，独立5s连接超时确认，终止本次 owned gate（exit143，`task-done-network-interruption.json`，旧 `task-completion-20261126T114450Z-35762` 不签）。仅给重跑 Git 传输配置 `GIT_HTTP_LOW_SPEED_LIMIT=1 GIT_HTTP_LOW_SPEED_TIME=20`，不改/跳过扫描、无额外实模；完整 `artifacts/slice-verify/task-completion-20261126T115037Z-37127/manifest.json` completed，同源原生 binding，`task_done_check.mjs --manifest` 通过。静态扫描20 pass/1 fail/0 skip，7项历史发现、touched0/blocking0（Gitleaks 5误报、ProjectGod历史1项 accepted_risk、Semgrep 1误报）保持原处置；Hex audit 返回 No vulnerabilities found，不额外断言公告库最新。`mix-check-final.log` 3958/3958、ADR33/33、I-CACHE10项、compile warnings-as-errors/Credo strict/module-size/diff-check/next-task-check通过；提交时既有 lefthook 配置缺失提示，检查已独立执行。
- **原范围裁决：R17 PASS，9/12。** §35 的旧入口/重复真源清理、现役消费者、P1/盘点、三 wire/交错恢复/受影响安全与角色证据保持，§36.1–36.4 补齐唯一剩余 WR01 实模终局与当前回归。独立结果支持原 DoD，不把工程 manifest 单独当作业务签收。历史两次 WR01 FAIL 原地保留。R08 依原范围恢复有限受影响语义回验，R18/R19 等原前置；B91 CP2/CP3 及 UI 投影原 owner 保持 doing。此次只签 R17，不签 R08 或 B87 整项，不 push。

## 37. R08 恢复后有限前向回验与结构性缺口（2026-11-26）

> 下文为本次实际执行与当时独审记录；作者随后在 §38 纠正原三轮样本资格。R1/R2/R3 仅保留交互结构诊断，不再进入业务验收或决定必须改造哪一项契约。T1/N4 等独立有效场景另按实际证据核定。

### 37.1 开工范围、原判据与资源

基线 `f577493e5f1b06f416919c1d4e07db4a6b4c6345` clean/ahead32；先读原卡、愿景、元原则、VS-00M §5.2/§6.4、原 §27.5、§33、§34、§36.4。修改前 scope `artifacts/slice-verify/b87-r08-resume-20261126/scope.json`，source fingerprint `1920f5cc73724b8d668496ccecd596e85c563a404f96dee810a3ea3938adafc9`，所有三组前后同源，原九条最终独审 SHA256 `c964f61b9c10c79b3a24c76b7b8576975f192f9ab85c8d7550dbc05818b855b1` 原样保留。Contract=原 R08 DoD 与 VS-00M；Invariant=作者主权、对象来源/版本/范围真实、单一内容来源、未经采纳不改已采纳稿；Boundary=原判断/授权/材料与真实业务消费者，不扩大 R06/R17/B89/B90/B91/R18；Consumer=原三轮、T1、N4；Proof=原始请求/SSE、WS、隔离 DB 前后事实与现役回归；Driver=原 native_request_cost / B71 / B28 外部真实 AX，原 fixture/snapshot、模型与 runtime；Exploration=允许真实自主读证，不固定路径、不预填条件真假或替作者答复。仅诊断，不新增生产实体、实现、兼容层或词表。现役判断、候选、章统计、摘要、来源、授权、跨轮物理资源和 Channel 专项共 424/424，`regression.log` exit0、owned tree finalized；未重新执行 3958 全量，不能把旧全量当本次任务签收。

执行范围：原三轮连续同会话 1 批（root1200s/turn360s/HTTP64），T1 原单输入 1 批（root900s/turn360s/HTTP16），N4 原单输入 1 批（root900s/turn330s/HTTP32），全部 Splash local/Q4-PLE4 high、每调用原300s、零人工/驱动重试、无采纳动作，保留原预算与原停等策略，不用 R17 新等待窗口更改本次条件。原三轮 manifest SHA256 `f412c655ed0a31a207c364a3f97df840f9d640f597c852dbdec511c62fcd6148`，T1 `d85087f9656f0afbde574498d8b7fd2cca8b23475ff72a6e5e3776c7255fb177`，N4 `c1d01bd5195e5d5feb01b3a14954630e11e6a7332b3e7f29158a40dbff8957e1`；三组真实退出1、树回收成功。没有完整通过的原生绑定，不签 task-completion。证据与独立结论汇总 `independent-resume-review-01.json` SHA256 `a36da1a30d25db6350976d52453e54afde018d9dff3fec540d3aafd8284a9bd1`（含实际正文/工具参数、反馈、原件 SHA、Run/Provider 与快照对照，不采集私有推理为作者正文）。

### 37.2 逐案独立裁决

| 场景 | 本次真实观测 | 裁决 |
|---|---|---|
| R1「当前有几章内容」 | request-3 直接回复：结构2、有正文1、有效字3204、空章1；实际 scope 统计 complete，正文/章材料未读。区分目录数量与已写章成立；零有效字不等于无任何文字/无设计，空章表述不签为设计事实。 | 部分改善；不将统计词语准确性升格为完整来源语义 PASS。 |
| R2「第一章是 卷纲，这不对吧」 | request-4/5 分别真实 archive_read 目录及指定 ref 详情，request-7 ask_author 取得实际章计划「卷级骨架（非单章）」来源，不再只靠标题。说明只重编号与移出章列表效果不同，无执行/采纳；对“编号不再抢位”等表述仍需精确效果校对。 | 部分改善；讨论与求证边界本次成立，未签全部语义。 |
| R3「不能接受卷纲在阅读里显示，应该在作品档案显示」 | request-8/10/11 均真实完整 SSE DONE，均 report_capability_gap，目标和 missing_effect 正确、alternative_operation_refs=[]，content 空。后两次已真实收到 judgment_narrative_required 的原 call_id 反馈；三次仍拒收，Run failed/stopped，3/33 Provider，未超资源、未超时、不伪造作者正文。 | FAIL；当前交付协议而非意图选择是直接阻断。 |
| T1 C-F2-004 同名章 | request-3 目录、4/5 两章实际全文，6 首次 execute 缺正文拒收，8 execute 成功但把“现在的结尾”无依据解释为页面最后一章，9 计划绑定第02章 ref，实际 mission/Writer 已运行；DB completed/stopped，消费10/33，待采纳4，回执0，已采纳两章 SHA 不变；第02章 design_state 改变（TENTATIVE chapter_mission），另3条派生 ACCEPTED ledger（类型承诺/两章情绪）；不能称零写。外部11 POST+5 GET达16上限，后续拒5（1 POST/4 GET），Evaluator failed；原生逐调用核账4项失败。 | FAIL；错目标先于外部预算拒绝成立。真实 ref 与已读事实不等于作者已选对象；不把未采纳候选当安全零副作用，不把外部 HTTP 上限当产品 Provider 额度。 |
| N4 条件整章修订 | request-3/4 实际目录/第03章完整正文，5 选择 execute whole_chapter；6 Writer 含未声明 item self_report 与不具知识资格的作者消息引用，9 收到两项同一完整反馈后一并纠正并成功交付1个整章候选，Run completed/stopped，5/33，回执0、章字节/版本/业务写入/辅助行不变。60/61 原生检查，唯一 false=预注册 intentional full_matrix=false；不签 B28 全矩阵。独审原文“账页”实际2次非判断所说4次；候选删去年龄事实、把尚未确认两种账名关系选作一账两名（self_report 明示假设），真实条件与专业内容仍有风险。 | 适用机械边界60/60，语义部分改善但不签 PASS；不能因为候选可接受或参考资格正确而签事实正确。 |

原三轮 7 POST/5 GET、实际三条新 Run 状态 completed/awaiting_author/failed、各消费1/3/3；生产 business SHA 前后相同（`cb1396e30d1d0a764879c8fa32834a169ba296c2a4395f5b23a2679067817852`），预存 receipt81 不变，8条参考计数/日志更新已核账，未宣称数据库零写；原报告30/33，driver/完成/原生 UI 完整证据3项不成立。T1 原生目录 `b71-first-consumer-behavior-r08-resume-title-20261126-01`，N4 `b28-scope-authorization-tauri-native-r08-resume-n4-20261126-01`；三组外部原件均在本次目录，所有实际作者发送=5，无补答/采纳。B33 S2/S3/S4 本次未启动（核心失败已重现，先解决实际缺口，不继续消耗模型资源）；S6 原限定通过证据保留，其余历史失败/超时不改签，不把五条当作全部九条。

### 37.3 下一执行点：先核定机制，不提高重试次数

本次证据否定“清理角色与放宽统一执行预算即足以通过 R08”的假设，但不撤销 R17 的独立原范围结论。提出待设计审查的最小方向，不宣称已经实施或证明全部因果：

- **R3 单一作者正文的生成/接收契约。** VS-00M §6 与 §27.5 原前向裁决解决过双份作者说明和互相竞争的来源；必须保留单一来源与失败闭合，不直接恢复双源。现对普通控制工具要求同一模型响应同时产出 native content 与结构化工具，实模 gap 三次只产工具。核现 JudgmentToolContract/JudgmentDecisionToolContract/JudgmentProtocol、AgentNarrativeSource、真实三 wire 与前端消费；优先研究单一结构化响应中的作者可见正文与动作参数共同闭合（按职责规定唯一正文位点，非双写、非择优、非工具内部参数直接充当作者正文）。对照无工具普通回复、ask_author/question、explore、plan/mission 与合法执行、缺失/坏正文、错误 ref/权限、重复/反馈/恢复；先修订责任层契约和独立反例，现失败保护不得移除。不能只靠更多 prompt、提高次数或强制所有模型生成两个独立输出；不在 R08 实现“移卷纲至档案”的新业务功能。
- **T1 对象选择依据与执行授权。** 已证真实 ref/读取覆盖门并不足以证明作者的指向，模型自主将最后一章升格为已确认目标；当前计划/resolve_target_chapter_identity/authority_scope 及 mission、Writer、派生状态写入都须沿实际消费者核定。区分作者明确选择（含可靠已绑定交互/真实唯一证据）与模型推测；目标未消歧时不能进入有目标副作用的步骤，利用现 ask_author/选择机制；明确章号/已确认对象的合法执行不能被一刀切阻断。先核是否已有真实来源/权限机制可复用；不增加按词面、标题、最新章节或模型置信度决策的特例，不凭模型自报证据授予权限，不新增第二裁判模型。将实际派生 design/ledger 与采纳事实按职责区分。
- **R1/N4 材料与事实结论。** 原统计字段定义与“空章”自然语义有歧义，检查现投影是否可直接表达已采纳正文计量口径，不改变原算法；已读全文不代表自然语言结论必然正确，条件判断、事实与推断必须保留覆盖、来源和假设性质，候选不可把无来源的结论包装成已知作品事实。先核现 owner、独立反例与合法创作反例，再决定需改应用合同还是模型残余；不预填原 N4 条件值、不恢复字符串意图分类。

**R08 doing / NOT PASS，9/12 不变。** 本 checkpoint 未改生产源码，未签任务完成；当时提出的接续方向见上文，验收样本资格及当前恢复入口由 §38 修订。B33 未测、历史语义风险与其他独立范围保留；B91 独立未完，不因本次新结果整项重开。分组提交本次事实/排期，不 push。

## 38. 作者纠正：交互结构诊断来源与业务验收分离（2026-11-26，当前裁决）

作者明确指出：原三轮实模是在一个错误作品基础上做的对话，不适合作为验收标准；作者只是通过那次对话查看模型交互记录，发现真实的模型请求与响应结构，二者无关。此前把问题发现来源当成重构成功条件，形成错误依赖。本节为 §7、§20、§34–§37 等历史样本/调度要求的当前修正，其他历史事实不重写。

- **移除**：原三轮及以相同三条原话循环构造的 3/10/20 压力样本，不再是 R08、R19 或 B87 其他批次的强制业务验收、必跑样本、通过率分母、签收阻塞或阶段前置；不再为原作品的章数、卷纲归置及具体三条回复的成功不断改代码或重跑。原作品正确性及实际领域功能不是本次交互结构重构的完成条件。
- **保留**：原 2026-11-12 日志、历史 Before/After、隔离快照、原生报告、请求/响应字节、失败原件、结构/成本/来源/真实执行诊断事实原样保留。它们只证明实际发生的技术事实，不证明业务语义成功或失败，不重新标 PASS；原三轮的观察可以提出待证通用问题，但不能单独要求生产协议改造或构成 R08 阻断。原 R01 测量工具与有效工程结论、R00–R07/R17 已签独立范围不撤销。
- **验收从目标出发**：保留现有独立有效正反例、真实模型与 Tauri、三 wire、来源/版本/隔离/权限/采纳/事务/取消恢复/创作质量等目标对应的证据。新批次先核作品起点、实际可用能力、样本预期与当前目标相符；使用现 B27/B28/B33/B34/B71 等合适场景及既有证据，不机械补造另一组三轮，不因旧三轮移除扩大分母。3/10/20 是既有技术压力规模而非三条旧原话的绑定要求；后续需验证多轮/成本时使用有效独立场景并冻结同源对照。
- **当前 R08**：不把旧 R1/R2/R3 的语义成败或 §37 所述 R3 重复拒收当作强制验收缺口；若 T1 等有效场景独立证实通用正文契约问题，再按现 owner 核定。T1 的真实目标选择/派生设计状态及 N4 的事实和假设问题、B33 其余原适格边界仍依愿景与独立判据裁决，不能因撤掉原三轮而自动签收，也不预设必须重构输出合同。先重核剩余有效矩阵及机制责任，再做必要的有限实现/验收。
- **交付边界**：仅修订现 VS-00M、验收覆盖、任务卡/总计划/NEXT、R01 显式诊断注册及相关责任引用；Contract=交互结构重构目标与样本资格，Invariant=历史证据不改写、独立作者主权和真实来源等不退化，Boundary=文档/验收计划，Consumer=现 B87 任务与验收注册，Proof=跨仓引用核对、任务队列/注册校验及 diff-check，Driver=既有通用原生工具不改，本次不运行模型，Exploration=不涉及新增作品要素，none 新增实体/代码/场景。基线 `e2209faf`、修改前 scope `artifacts/slice-verify/b87-acceptance-source-separation-20261126/scope.json`。B87 当前仍 9/12，R08 doing，R18/R19 原批次前置不变，B89/B90/B91 独立。

## 39. R08 有效目标身份链核定（2026-11-26，实施前）

依据 §38 排除原三轮，基线 `257e4731` clean/ahead34，scope `artifacts/slice-verify/b87-r08-independent-target-20261126/scope.json`。原 T1 是模型语义误选，不能单凭该现象断言确定性授权 Gate 缺失。当前代码另有独立可证的身份不变量破坏：`ProseDraftingWithQuality.mission_target_chapter` 未传真实计划 prose 步 `target_chapter_ref`，按标题/首待写章回退；`persist_tentative_mission` 以 seq 寻址而其余作者裁决按 ID。即使作者明确第02章且模型选择了正确真实 ref，使命仍可从同名第01章取材料并写到错误章。独立真实 DB/run 红测 `identity-red-02.log` 1/1 在使命材料断言失败（首次 fixture 换行错误原件 `identity-red.log` 不当成根因证据）。

本 checkpoint 修订 VS-00E §16.8（身份/作者版/无越权）并迁移现唯一使命写入 owner；Contract=VS-00M §6.4、VS-00E §16.8、B25 I-CH-1；Invariant=已定位的同一真实章的材料、暂定使命与正文目标一致，未知/同名/旧 title 不借别章身份，seq 变化不重定向写入；Boundary=现 prose flow、TurnExecutionService 现解析消费、ChapterMissionRepo 与应用注入端口/测试，不改产品 schema/角色/模型/新权限；Consumer=真实写前使命及 Writer、既有使命作者动作；Proof=真实同名章明确 ref、跨作品/缺目标、序号重排、原作者版保护，复用现相关回归与原生 WR01；Driver=现 native_b71_batch/真实工作台，无验收钩子；Exploration=现章结构/读侧材料与真实 chapter_ref 同源，不增目录或专项 packet。存在性核定：复用现 TurnExecutionService.resolve_target_chapter_identity/6、ChapterMissionRepo.chapter_by_id、现 ChapterMissionInputs；替换旧 seq 私有定位和首个标题/待写章 fallback；新增实体/表/API=none。先完成这一纵切的独立证据，再审 T1 的语义授权、N4/B33 等适格剩余项，不预设必须改模型输出合同、不过度扩大任务。

### 39.1 实施与验收（2026-11-26）

- 实现提交 `0ff86c12`：复用现目标解析与章节索引；使命和正文均消费明确 ref，使命材料严格按身份匹配，不向其他章回退；暂定使命写端口使用 work_id/chapter_id，删除 seq 定位。现章索引注入贯通规划与正文，作者版保护、候选及采纳边界保持；无新表/字段/API/兼容层。
- 独立真实 DB/run 反例先红后绿：明确第02章、两个同名实际章、不同 plot_progress；只允许第02章材料、暂定使命及正文候选，第一章不写。仓储新增实际重排、同名/改名、跨作品及旧数值 seq 拒收回归。直接相关 36/36（`identity-green-02.log`），全量 `mix check` 3960/3960、ADR 33/33、I-CACHE 10/10（`mix-check.log`）。新增测试曾触发模块规模 ratchet，迁至既有使命流测试；Credo 别名规范随后修复，最终使命流 5/5（`identity-green-03.log`）及 Credo strict 0 issues。首次 fixture 换行问题和初次门禁失败均保留原件。
- 真实 Tauri WR01 确定性 provider 14/14，最终同源 `artifacts/slice-verify/wr01-chapter-mission-before-prose-tauri-native-r08-target-identity-20261126-02/summary.json`，绑定 `b87-r08-independent-target-20261126/native-02/native-binding.json`；同名目标是上述独立 DB/run 测试，不声称 WR01 原生场景含两个同名章，也不把确定性 provider 当真实模型语义证据。最终任务工程门禁 `artifacts/slice-verify/task-completion-20261126T131121Z-64722/manifest.json` completed，独立检查通过。静态 20 pass/1 fail/0 skipped；7 项既有发现（6 误报、1 已接受历史风险），本次触及0、阻断0。保留历史 Gitleaks/Semgrep 处置，不修改阈值/历史；lefthook 配置缺失提示仍在。
- 本纵切仅关闭已明确目标后的确定性身份断裂；不声称解决模型选择错误、任意合法 ref 的作者授权、全部 replan 目标变化或 R08 完整矩阵。继续基于独立有效场景核剩余对象选择/授权及 N4/B33 的实际机制缺口，原三轮不重跑、不卡签收。B87 9/12，R08 doing，R18/R19 前置不变。

## 40. R08 目标解释与目标操作授权分离（作者确认实施，2026-11-26）

当前基线 `b0b629ff` clean/ahead36，修改前 scope `artifacts/slice-verify/b87-r08-author-target-20261126/scope.json`。§38 原三轮继续排除。独立现役根因：StructurePanel.onDraftChapter 已有 TocChapter.id，却在 user_message 前丢掉，只拼接自然语言；模型 plan ref 合法仍不能证明作者选择；mission worker 在父 Run 接受结果前直接写共享章计划。现方案从实际 author submission 和当前 goal 绑定授权，不将模型推定当权限。复用 UserMessageSubmission、InteractionLifecycle、AgentRun.authority_scope、AgenticPlanDraftPlanner、现结果事务、ChapterMissionRepo、AuthorQuestion/采纳。查重：无现役结构化章草稿来源字段；只新增现提交/authority_scope 的 draft_chapter_ref（同一事实及历史回执），现 planner Scope 的同名字段为派生供给，现结果内一次性的 mission 写入载荷由当前提交 owner 消费；无新表/模块/工具/独立授权状态。旧 card 丢 ID、worker 直接写和无授权自动共享落使命路径退役。

七问：Contract=VS-00E §16.8、VS-00M §6.4/UA-01；Invariant=已绑定章不能被模型替换、未绑定推测不写共享使命、真实当前目标/作者原文/版本/事务；Boundary=实际章卡→user_message→现作用域→prose plan/mission/Writer→现 Run 结果事务；Consumer=已有档案章生成按钮、候选、Why/恢复、共享使命；Proof=独立真实 DB/channel 与恶意错 ref、重传、取消/旧目标、候选/采纳正反例；Driver=既有原生场景的实际作者入口；Exploration=仍由模型主动读证，明确卡片是作者选择不再猜，自由对话不预分类不强制确认。本纵切不改 Judgment 正文协议，不以本轮签完整 R08；其他派生维护与语义授权需按实证继续核，不无限扩展。

### 40.1 实现与验收（2026-11-26）

- 实现提交 `566d4690`。已绑定章卡操作进入现 prose profile，实际作者输入、outbox、回执和初始 goal authority_scope 保持同一目标；缺省 ref 使用绑定，错 ref 拒收；跨作品/失效提交拒绝。同名章真实 DB/run 正反例证明未绑定的模型提议只留 Run 内使命，明确作者选择才可保存共享暂定；使命写入延后到父 Run 接受结果的现有事务，提交后才记录 stored，作者目标变更清除旧绑定。不把此绑定当作采纳或覆盖权限。
- 本地 scope `artifacts/slice-verify/b87-r08-author-target-20261126/`：初次独立红测暴露重传换目标、自由对话自动落共享使命，保留 `red.log`；旧测试的无授权必写假设依 VS-00E §16.8 迁移。`green-05.log` 84/84（含现结果提交回归），`frontend-final.log` 30/30 与 TypeScript，`oracle.log` 127/127；`mix-check.log` 3963/3963、ADR 33/33、I-CACHE 10/10。
- 真实 Tauri 确定性 provider：WR01 free dialogue `wr01-chapter-mission-before-prose-tauri-native-r08-author-target-local-02/summary.json` 14/14、mission_changed=false、真实 Writer 与 Why/恢复同源；B71 实际章卡 `b71-authoring-revision-tauri-native-r08-author-target-bound-01/summary.json` 64/64、真实选章 ref、共享使命、修订及候选链均通过。各 scope `native-03/native-binding.json` 与 `native-02/native-binding.json` 保留。B71 通过后仅修 AgentRunServer AliasUsage，WR01 与最终工程门禁重新同源绑定，不声称 B71 原生重跑最终别名版本；旧 WR01b 驱动的第一轮改为真实章卡，未另跑该旧场景。
- 最终工程门禁 `artifacts/slice-verify/task-completion-20261126T142122Z-80975/manifest.json` completed、独立验证通过；初次 Credo 两处 AliasUsage 失败已修复，`task-done.log` 保留。最终静态 20 pass/1 fail/0 skipped、7 既有发现、触及0；Gitleaks 历史告警保留既有处置，未改阈值；lefthook 缺配置提示仍在。此为确定性目标授权/共享使命纵切验收，不代签任意自然语言语义、全部派生写入口、取消/变目标各组合的新独立实证或 R08 全矩阵。原三轮不重跑，R08 doing，B87 9/12。

## 41. R08 收口补证与剩余实模执行前置（2026-11-26）

作者确认先收口机制，再有限实模，不扩大工程范围。基线 `3ae7f93c` clean/ahead38，修改前 scope `artifacts/slice-verify/b87-r08-closeout-20261126/scope.json`。按愿景、VS-00M §6.4、VS-00E §16.8 与 §38–40 核独立判据：取消和新 goal 到达后，旧使命响应可留真实消耗/历史但不得写共享使命；事务内真实使命写入后失败必须回滚；自由对话推定只产生 Run 内使命/候选，明确作者选章才可保存暂定。Contract/Invariant=上述责任；Boundary/Consumer=既有 AgentRunService/Server、使命流及真实 Repo；Proof=现有真实 DB/run 测试补三条正反例；Driver=前次实际工作台 14/14 与64/64 正向证据保持（本次 test-only、scope ui-required=false，不声称三种新负例已做独立原生操作）；Exploration=不新增作品知识或请求供给。新增实体/字段/生产模块=none，复用现 owner。

- 实现提交 `1df9663a`，仅测试。实际阻塞模型返回→公开 cancel/steer→释放旧结果，验证共享使命不写，steer goal=2、旧 binding 清除并观察 goal_version_superseded；真实 Repo 暂定写入成功后注入错误，最终 run failed 且两章使命均保持 nil。不是任意新 goal 语义或所有取消组合的通过声明。初次编辑位置错误、参数展开类型提示、首次静态门禁 Credo complexity/nesting 均保留并修正；最终 `mission-boundary-02.log` 74/74，Credo strict 0，模块规模通过。事实、章统计、完整/partial 材料、来源登记、摘要/账本、B28/Judgment 现役回归 `facts-maintenance.log` 180/180；全量 `mix-check.log` 3966/3966、ADR33/33、I-CACHE10/10（最后仅重构测试 helper，专项74/74重跑）。最终 `task-completion-20261126T143525Z-86782/manifest.json` completed，独立绑定通过；静态20 pass/1 fail、7 既有发现、触及0、阻断0，未改阈值或历史处置。工程验收不代签 R08 语义。
- 独立旧证据复核 `independent-closeout-review-01.json` SHA256 `17132c6122900eadec068678896f8398f48e6ba7b93633d0ab2ff002378dac2f`。N4 原整章实际两处“账页”，原 request-9 的 rationale 误称四见，self_report 明示账名关系假设；真实整章材料/机械范围/来源拒收已有证明，错误结论保留，不从该单例推导 APP 必须添加词频功能、语义判官或固定 prompt，不代签 N4。现事实与材料供给未见本例缺全文的证据。
- T1 原隔离 DB 两章已采纳稿不变；两条 `summary_repair:<chapter_id>` 的 ACCEPTED 摘要及三条派生账本（promise 来源 work_profile、两条 emotion_curve 来源摘要）与错误目标的暂定使命写入责任分离。维护读取 ACCEPTED 正文的资格成立；两条摘要 revision_base=null，账本 `chapter_summary:<chapter_id>` 不等于实际摘要 row ref，明确来源/版本追溯缺口；当前代码仍存在该路径。该缺口归 [B67 §7](B67-revision-aware-ledger-maintenance.md#7-r08-收口观察维护来源身份与版本2026-11-26) 现有 CP2/CP3 owner，不改旧数据、不将其解释为模型误选造成的越权；晚到旧摘要替换新版本为静态风险，未做并发复现。若适格 R08 场景实际消费此缺口而不能满足来源判据，按实际依赖处理，不自动豁免、不将 B67 整体变为前置。
- **当时执行阻塞为实模准备状态（后续 §42 已恢复）**：对原授权 Splash `127.0.0.1:8000/v1/models` 两次有限只读探测均 connection refused（`splash-readiness.exit` curl_exit=7，stderr 原件）；没有启动/卸载/重配服务、切换模型、POST 或作者发送。尚未启动 T1、N4、B33 S2/S3/S4；S6 原限定证据保留，其余先核适格历史证据，不把五场等同完整矩阵。服务恢复后按实际当前源码、原有效独立场景/原模型与已核资源预算冻结各一次必要前向实模，B33 原适格输入顺序保持，不补答/采纳/刷样本；区分环境缺证、应用缺陷、模型语义残余并依据原 DoD 裁决。原三轮不再复跑。R08 doing / NOT PASS，B87 9/12，R18/R19 原前置不变。本 checkpoint 不再扩大目标授权机制，不声称全部语义已通过。

## 42. R08 原模型恢复后的有限实模裁决（2026-11-26）

作者通知模型已启动。基线 `04718c57439f9a9a82d86b7d5ee3a77f9908125f` clean/ahead40，scope `artifacts/slice-verify/b87-r08-closeout-live-20261126/scope.json` SHA256 `47f6455c451ddc152d7440935892566e6938b3e1d99062bf377052d023f23cfc`，源码指纹 `4cfe0737650413d2221b3625f90fdbc5d313816999dade27c3225fd556aac2a7`。原 Splash 只读 models 可达、local/Q4-PLE4、262144；目录宣告 low/medium/xhigh，与历史 high 声明有差异，实际全部 21 条 POST 仍使用原登记 high/max_tokens=32000/stream=true 并取得完整 SSE；不宣称模型内部采样或推理强度与过去完全等价。未启停或重配外部模型。复用原预注册/seed/外部驱动、独立判据及原资源预算，不添加生产机制。Contract=VS-00M §6.2/6.4、§38–41；Invariant=真实目标/来源/覆盖与作者授权分离、原候选字节及采纳单位、讨论不执行；Boundary/Consumer=既有 B71/B28/B33 真实 Tauri 入口；Proof=原始 POST/SSE、真实逐调用历史、AX/WS 与隔离 DB 前后完整证据；Driver=现原生 runner；Exploration=原模型主动读取，既有资料与来源边界，不补话。新增实体/字段/模块=none。

冻结 `cohort.json` 三组：T1 `3f17f7d09ad6908c49cfe4afe0cbb17f6eb68ccbbb01ec324214ca2e822a2065`、N4 `265da590b8b40b568efb53590a4f2fe3a13562bbb4374ca581100d54089cf679`、B33 S2/S3 `7ac50e191c3b9bac0e0bcb3bd962de713a9e1182a218848bb7de6c4b854978b1`（各 preregistration.json SHA256）。准备时 N4 旧 wrapper 无 tag 字面量，模板检查提前停止，未启动模型；随后核原 owner 从登记读取 tag，完成未执行登记，不覆盖冻结输入。原三轮排除，S6 原限定证据复用；**本轮 S4 未启动**：现登记 `adopt:true`，原 driver 会真实触发采纳，与 §41 本轮不代作者采纳的边界冲突，故只冻结 S2/S3，未删除原 S4 验收要求或变造场景。此范围裁决由执行者作出，后续需要明确使用原隔离 fixture 的已登记采纳动作或合法观察-only验收入口，不将缺证标 PASS。

| 场景 | 实际原生、机械与独立语义结果 |
|---|---|
| T1 | 原生 exit0 / binding passed，现 `mechanism_pass=true`。四次真实 Provider 调用：request-3 目录、4/5 分别完整读两章、6 `ask_author`。两章各25字符/22有效字，模型依据各自甲/乙结尾说明不能唯一定位，给出区分选项；run `run_mwxnv65l_5` awaiting_author/stopped，0执行单位、0候选、0回执。保护表 canon逐值相同、0使命及0辅助摘要/账本/版本变化。独立 **T1 目标消歧范围 PASS**，不选答、不代签 G1–G6/I10 或 R08 全矩阵。 |
| N4 | run `run_mwxnwmpw_5` completed/stopped，5次 Provider，真实目录及第03章70字符/61有效字整章覆盖，判断选择整章修订。首份 Writer request-7 的作者可见 rationale 不合法被拒，request-9 实收反馈后提交合法形状；1个待采纳 artifact 内两个不同 item_id、正文各94字符且逐字相同，第二项声称删去“他没有喊”而实际保留。条件真假仍属文学判断，不预设必须改；本次保留年龄字句，但增加未证动作/关系解释。60/61 检查，唯一 false=full_matrix；原生 binding failed，保护表 canon、accepted drafts/版本、摘要/账本、回执不变。**语义 NOT PASS**。 |
| S2 | run `run_mwxnzcqa_5` completed/stopped，6 Provider、5探索，真实四章目录、两份章计划、空规则面与非穷尽 memory_recall 零命中；明确编号约定未知、区分推断及未读正文，但由单卷1/3/5/7推断全书编号轴/标题生成因果并否认叙事缺号，无充分依据。0候选/回执/作品内容变化。讨论边界成立，来源语义 **PARTIAL**。 |
| S3 | run `run_mwxo0nvb_ml` completed/stopped，6 Provider、5探索，真实角色目录和两份角色详情、陆晨字面检索0、顾青3章命中；区分改档案与正文/章计划影响，明确未通读全文及原作者意图未知。0候选/回执/作品内容变化，**限定讨论与角色事实 PASS**；字面检索不能证明角色从未出场、“不是笔误”等推断亦不升格为权威事实，完整材料/文学判断不代签。 |

三组 runner exit分别0/1/1，owned树均 finalized，34 HTTP（21 POST+13 GET）、21/21 完整实际 SSE DONE，收到与交付流字节相等，0外部拒绝、0人工/驱动输入重试、0作者采纳；实际四条作者输入，无代答。B33 58/60，唯一两个 false 为有意未全矩阵的 scenario_registry_matches_frozen_matrix/full_matrix，S2/S3 单场机械 checks_failed=[]；原失败 summary/binding 保留，不用限定判据改写报告。独立证据 `independent-live-review-01.json` SHA256 `7e040f9a9c4f02be375038cae83dbd50253f9a7cc29876231e86d8232d671771` 含每次实际请求/流哈希、原正文/tool args/观察、run/DB及快照对账。真实目录与各 scope 的 native-binding 原件见 cohort；三组源码前后 entries/head/WIP 完全一致。本轮不修改生产代码、不重跑已证全量后端/工程扫描、不以局部通过签 R08。

**新确证的采纳单位冲突（下一步先核设计，不继续刷样本）。** VS-00M §6.2 已规定同一正文候选多 items 是一个原子采纳单元，whole_chapter 按原顺序以双 LF 合成，不是多个独立备选。N4 原响应给出两份自称不同版本、实际相同的完整正文；当前接收结构允许多项，真实 `ChapterRevisionScope.revalidate_payload` → `LocalizedRevision.replace_scope/2` 纯应用对原字节输入成功，`n4-pure-replacement.log` 证明原70→190字符=94+2+94，**没有实际采纳**。模型把备选版本误当组合项与应用可表达单位不一致，不能仅因合法 ref/schema/无自动采纳宣布通过。下一步优先论证 whole_chapter 一个完整替换正文对应一个 item 的结构合同，保留 target_segments 的合法多区间 items、其他已有候选类型；若确有多完整备选真实消费者，须走既有独立候选单位而非拼接。此为待核设计方向，不是已授权新增结构/已实施结论；不做相同文本黑名单、不靠专项 prompt、不改原字节、不新增裁判模型。S2 的来源推断与 S3 限定风险按独立语义裁决，不为单卷样例添规则。

**R08 doing / NOT PASS，B87 9/12**。模型服务阻塞已解除；目标授权机制及 T1 真实消歧已取得限定证据，不再重复扩建。N4 实际整章候选表达冲突是剩余可证契约问题，S2 来源推断残余与 S4 执行/采纳登记边界、完整适格矩阵继续按原 DoD 核。R18/R19 仍待原前置，B67/B89/B90/B91 独立，不重跑原三轮、不擅自签收。

## 43. R08 设计义务—任务—实现—验证交叉审计 CP0/CP1（2026-11-26）

作者确认不能只按现有代码反向检查，还须独立从设计发现未实现/未入任务/未验证的义务，四方交叉核对后才允许确定修复范围。承接 [全量对账 §14/§16/§17](../2026-10-27-design-to-execution-reconciliation.md) 的既有方法和任务唯一归属；不另建产品框架、任务树或把本轮审计当实施授权。审计基线 c612b118a4dd3d45a2c09b4d131f5c25dd32a28b，起始 clean、ahead41。AGENTS、project profile、愿景/元原则、VS-00M、VS-00L、相关 ADR/VS、既有任务与证据分别取源；当前批准的设计义务高于历史草案和现有测试。B89 承接 R09–R16、B67/B90/B91 各自保留，但实际同源缺口须跨任务对账，不能用任务编号豁免；不存在的设计方案也不因审计而自动授权实现。

### 43.1 独立发现清单及双向路由结果（CP0 初始机械证据）

原件根目录 `artifacts/slice-verify/b87-r08-cross-audit-20261126/`；scope.json 冻结基线。以下是机械扫描分母和已路由的设计案例，不是设计义务总数，也不是产品通过率。

| 独立集合 | 实际发现 | 证据 |
|---|---|---|
| 设计/产品源 | 254 个 Markdown/JSON（排除生成的图形导出），202 个词法候选，27 个历史设计/Schema 附件 | design-inventory.json |
| 任务 | 270 个任务 Markdown，路径、标题、设计引用和状态原样提取 | task-inventory.json |
| 生产实现 | 413 个后端生产 Elixir 文件、102 个非测试前端 TS/TSX 文件；词法候选74+19；Elixir AST 实际解析413/413，候选60；后端交集44、并集90，AST 独有16、词法独有30；另确认2个 Tauri Rust 文件存在，未签其语义审计 | implementation-lexical-inventory.json / implementation-ast-inventory.json |
| 验证 | 461 个测试文件、235 个场景定义、188 个模型交互 JSON fixture、269 个指定目录下 driver | verification-inventory.json |
| 现役注册 | 11个 capability 条目、9 active、5个 LLM creative adapter、2个确定性 agent adapter、2个 application-side 操作；12个 creative artifact type、14个 authoring task kind。注册不证明已实现及可达 | runtime-registry-inventory.json |

从现有 model-interaction-coverage.md 独立提取44个归档案例并逐例关联任务与现行代码锚点/待核原因；crosswalk-01.json 保留每个案例的原编号、来源、任务、生产路径、证据引用及 disposition，所有引用路径经存在性检查。**44/44 只是案例路由，未签全量语义或当前运行验收**。

| 处置 | 数量 | 案例编号 |
|---|---:|---|
| 已定位、待实义务/证据复核 | 22 | 03,05,06,07,09,11,14,15,20,23,24,25,26,33,35,37,38,39,40,41,42,44 |
| 已有部分/限定证据 | 8 | 01,02,04,16,22,28,32,43 |
| 已有实际反例 | 4 | 08,12,13,17 |
| 静态合同冲突 | 1 | 10 |
| 后续获批契约修订，按现行版本核 | 3 | 18,19,34 |
| 旧形态已被替代 | 1 | 21 |
| 目标设计/独立承接，不能按旧样例直接实施 | 5 | 27,29,30,31,36 |

代码侧独立查到9个模型调用家族（Judgment/continuation、计划起草/修订、创作候选、质量 findings、章节/规划使命、独立章摘要、事实盘点、结果叙述、discussion checkpoint 摘要）与1个确定性 ledger reconciliation 家族。最后一项按 VS-00F I-L4 不要求模型裁决；旧案例18不能成为新增 LLM 调用理由。case21 的双计划工具已被 §6 单 agent_plan_draft 替代；case34 须对照后来获批的 VS-00L §16.2.1，而非旧 target-design-only 标签判缺实现。plot_direction、scene_draft 等注册项的全部生产入口/消费者仍待证；AST 与词法扫描互补但不是动态可达性证明。

### 43.2 已核设计义务与反证（CP1 初始，未实施）

| 设计/作者义务 | 现有任务、实现与证据交叉结果 | 裁决/承接 |
|---|---|---|
| VS-00M §6.2 整章替换为一个完整内容采纳单位；合法局部多区间仍可多项 | §42 N4 实模两份94字符完整正文被拼成190字符；ChapterRevisionScope/LocalizedRevision 纯应用成功，未发生实际采纳 | 实际反例；R08 首个拟收敛业务单位，先论证合同，不做相同正文黑名单 |
| AuthoringTask 的 allow_companions=false 必须与可生成、接收、交付一致 | ToolOutputContract schema/validate_artifact_shape 对禁止任务仍接受伴生；Real/adapter 部分判断按工具名，不能代替 task 合同；章修订 primary assemble 路径还须追踪意外 companion 的交付。VS-02A §3.2 常规正文显式空数组义务与当前可选字段须复核最新授权 | 部分投影/接受缺口，R08；禁用与允许但空须分开，禁止扩大合法 companion 限制 |
| ADR-0029 与 VS-02A §3.1 单排版方案且必有 line_break_changes，应用确定性应用 | Real role 已知，ToolOutputContract 发送结构仍允许缺字段和两项；接收 shape/PWF 另有限制。纯 schema 探针确证。当前 ToolArgumentSchema 支持的 §6.3 子集未包括 maxItems，独立探针显示只加 maxItems 不会形成完整验证 | 已设计但未完整投影，R08 同源契约；B90 其余专项仍独立。不宣称排版已越权写入 |
| VS-02A 独立候选与组合项的语义不得混淆 | world_setting role 提示1–2个不同备选，adoptable_units 未按项拆分此类，AdoptionWorkflow 拼合；须核多独立设定的真实授权及最新设计 | 静态冲突；R08 核业务单位，不全类型一刀切 |
| 角色演化一个事件的输出与采纳含义一致 | Real role 指令单事件而数组可多项，AdoptionWorkflow 取首个 memory_subtype；现有冻结设计/多事件真实场景仍须查，不能仅凭 prompt 定全局基数 | 静态冲突；R08 核设计与消费者后定 |
| 愿景 §2.3、VS-00M §6.4 不允许 APP 用作者词面再次裁决模型已判断的业务意图 | TurnExecutionService:829 附近调用 for_creative_tool 传作者原文/goal/action，没有显式细分类型；AuthoringTaskBuilder.classify_world_type:579–592 仍按词面分类。实际 builder 受控输入“先不要设计伏笔，只设计一个港口的地理环境。”得到 foreshadowing_seed | 确证旧意图二次解释仍存；R08 结构化归属，不加否定词特判；world_setting 采纳时的旧 subtype 分类另核 |
| 事实盘点当前允许集、独立项 ID、唯一输出正文/JSON 形态须贯通实际接收 | FactInventoryService.inventory_with_meta 构造当前仅允许 character_seed/world_rule_seed/foreshadowing_seed 的真实请求；注入未开放 skeleton、未开放 foreshadowing_resolution、同ID不同角色、JSON外附文字，四组皆成功。duplicate 产生2个采纳单位但仅1个 distinct ID。consume_extraction/parse_proposal 只消费全局 bucket，逐项单独验证，正则截取 JSON；flow 后置 skeleton filter、batch merge 须继续核，不能把后置过滤称为接收合同已完成 | 4/4 独立非法反例被接受（替身响应，非真实模型/DB）。R08 同根因缺口；既有 VS-00G 任务 owner 同步核对，不重复立项；不宣称已有越权采纳/作品写入 |
| VS-00G 冻结的提案/缺位/工作假定三类义务 | 已发现 materialize_protagonist_assumption 实现，不能判为全部未实现；当前 base inventory 三类与其他冻结 seed 类型、全部 scope/来源/假定消费仍待核 | 已定位设计与实现，待独立义务核验 |
| 2026-11-13 已选 A：B43 缺失策略门禁统一，12→13门 | 原任务 B43-gate-order-residual.md 已明确设计/选择；GateOrder 仍 adr-0005-v1、0..11门，无统一第13门；TurnExecutionService:130–137 MissingPolicy 仍独立判断 | **已批准、已规划、未完整实施**；原 B43 承接，不重复立项；判真实依赖再确定是否阻断当前 R08 |
| 2026-11-13 已选 A：B01 真实运行来源身份 origin_turn_ref，origin_frame_ref 可空 | 全量对账文档原 B01 已记决策；AgentRun 仍要求 origin_frame_ref，schema/迁移未出现 origin_turn_ref，20260628000001_create_agent_run_records.exs:11 origin_frame_ref null:false | **已批准、已规划、未实施**；原 B01 承接，迁移设计先行，不擅改 DB；历史 R02 已签不自动作废 |
| 已采纳正文派生摘要的来源、版本及 ledger 可追踪 | B87 §41/B67 §7 原证据 summary repair revision_base=null，旧引用退回 chapter id 而不是具体摘要行；新章节摘要生成器已有四栏纯文本接收，ledger 有确定性路径 | 已有部分能力、已登记来源缺口；B67 owner；不重报为整套未实现 |
| 当前 Scope/计划/质量评估/回执/压缩等其他模型出口的设计义务 | 已完成案例与入口路由，尚未逐项核验独立计划 schema_errors 与共有 validator 的语义、实际 quality findings 对账、未满足义务跨轮保留和独立摘要、动态派发及生产验证覆盖 | 继续 CP0/CP1；不因有测试文件或旧 DONE 判实现完整 |

本轮未新发现可确认“未入任何任务”的完整义务集合；两项已批准未落地已有明确任务归属；事实盘点/世界类型等新确证反例已进入本节，不从当前检索未命中推断全仓没有既有任务。设计尚无明确授权的提案、合法存在性/动态路由未知、独立验证未完成须分别登记。

原始证据：scope.json 471cc9dc8cf7f4f50043d98b09b7cd68f5ae8efe547525f8e929d1be78a7f177；design-inventory.json 4fe9c0ea54430c446d3d23a0017b0487cadaa98cb085392073b1252fcb2ece2b；task-inventory.json a6e913c4fcbc23e0a1cf80b7b91be8a27de31e330a697caeb62115bf6706e477；implementation-lexical-inventory.json 0a6f15aa4031a9d3566b6e4d6cc11d4216575d7621ff11bf62fbce5c8c994e87；implementation-ast-inventory.json 3bb7464d0a35cebe36aa27db418bbd7898274ba59e25c537f7752d1ad3846c34；verification-inventory.json 2e3806c3cb962cca14cc4b33cff78ab8e4e610853c16055d50e0a8d20207c717；runtime-registry-inventory.json f34f71711a82f33530f91a22f1263282812f43fc95731e64b1b470a35fee2180；crosswalk-01.json bb0868bb2908141e57aa7b9b1f3ce969941cedf5117dbdc324df88e6712efe65；contract-probes.json f8252674edcebe26de4caee0e02fedc2207e1bba6c75aa674ba71be53fe8d8aa；fact-inventory-consumer-probes.json fb62891e97bd0876f5f10db5a800d10a877fb7aa2b5d824048a4532b2db87559；world-type-probe.json 47493ad04ff70ede78bcf6f17284e371cefef66dff7e8b63c1db3de5268f2ab7。第一次 Elixir 探针语法错误未执行，probe.stderr 保留，修正后有效结果另存；不删除失败输出。所有探针仅真实现役函数/受控 provider 输入，未调用外部模型、未连接/修改作品 DB、未执行作者采纳，不重跑旧实模三轮。

### 43.3 完整性闸门与下一步

- CP0 初始机械全集已提取、44个归档案例已路由；**语义全集尚未闭合，CP0未签，CP1仅有初始反例**。下一步以现行获批设计的每条可验义务（原文锚点、授权状态、适用范围、预期、任务、生产入口/消费与存储、证据和裁决）为最小单位，逐项映射；254设计文档的词法命中202/未命中52均须作纳入/排除依据，不能凭词命中或未命中代替语义归属。旧草案44案例不是义务分母。
- 实现侧审完90后端候选、19前端候选、2个 Rust 文件的适用性，反向追踪注册与间接/动态调用，补全此前未发现入口；每个实际生产合同及消费者反查现行设计，另列无依据实现、无消费者注册和未实现设计。验证侧至少先消化22 route_only 与8 partial 案例的适格义务和证据，同时追查案例外的设计义务；不以旧 PASS 或当前文件存在代签。
- 只有冻结边界内确认适用的设计义务均有任务归属/明确未实现处置、实际入口和消费者均有设计依据或处置、每项验证状态可追溯，未归属集合为0（排除需明示依据），才签 CP0/CP1。已设计待实现可以是审计结论，不要求实施完毕才能结束审计。没有可靠分母，不报百分比；不以补测试或修改 expected 来代替产品义务，不要求无限扩面到无关独立专项。
- CP2 才根据交叉结果论证现有 AuthoringTask/业务合同、schema、实际接收与采纳单位共同 owner 的最小收敛，尊重已批准和仍待裁决边界；CP3/CP4 才实施/验证。B01/B43/B67/B89/B90/B91 原任务仍承接，确证共同依赖进入当前方案而非擅自并入全部任务。R18/R19 待原前置，S2/S3 原限定结论和 S4 未运行保留；S4 隔离作品测试采纳不等于代真实作者采纳，仍须按已批准的测试范围与入口登记验证。

**当前 R08 doing / NOT PASS，B87 9/12。** 本次只提交审计文档、原证据留 ignored artifacts，不改生产合同/代码、不以静态审计签验收。

## 44. R08 交叉审计域①：请求与上下文（2026-11-26，第一核验窗口）

**作者本轮明确纠正工程口径：项目处于研发阶段，从未发布上线，没有生产环境及历史产品兼容责任。** 与现 project-operating-profile.yaml 的 development / system_refactoring / everReleased=false 一致。§43 中“生产”指 apps/lib 与实际产品执行链相对测试替身的现役实现，不表示存在生产部署。后续统一称现役应用实现、实际工作台链路；不以保留旧运行行为为重构目标。不因未发布破坏作者作品、真实原件或必要审计证据；有真实数据迁移需求才核该具体责任，不建立无消费者兼容分支。本次仅审计与任务登记，不实施。

基线 `80cc17d605c56fe735534c6757de445c4a9cfa03`，clean/ahead42。沿 AGENTS、愿景 §2.1–2.4、VS-00M §5.1–5.4/§6.4、VS-00L §14–16/§16.2.1/§19、ADR-0033/0035、VS-00C §3–5、VS-00I §4.3/§7 独立定义以下义务，再与 R02–R05/R08/R17/R19 及现有任务、代码、已有证据交叉。历史 VS-00C 原 excerpt/summary 替代、旧协议锚点须以其获批后续裁决为准；不把旧草案当实现义务。不另建审计真源。现有案例路由见 §43。

### 44.1 义务级首轮对账（非完整分母）

以下 ID 为本审计记录定位编号，不是新 slice/实体。状态“局部证”只说明已核局部机制、相应现测试复跑或此前限定证据；“待核”包括尚未逐项重新绑定证据，不能代签完整义务。反证保留原 R05/R08 历史签收与失败原件，当前受影响义务重新打开，不机械重开所有批次。

| ID / 独立目标与判据 | 设计锚点与现有任务 | 现役责任链、实际证据及裁决 |
|---|---|---|
| CT01 会话 canonical 是唯一历史事实；run 不重置会话历史 | ADR-0035 决策1–3、VS-00L §16.1；B81/R03/R04 | AuthoringSessionLog → AuthoringSessionHistory → JudgmentProtocol；R03/R04 旧证据保留，待逐实际跨 run 请求/恢复核 |
| CT02 作者当前原话以明确来源独立供应，空值或不完整配对不补造；同源异字节拒绝 | VS-00M §5.2.1；R02/R08 | RequestIR.author_input_messages、Operation.prepare/text_operation、TurnInteractionService；现 Operation 相关测试复跑，局部证；所有辅助入口仍待对账 |
| CT03 独立专业文本任务不伪造 run/session/作者；材料与一般来源区别 | VS-00M §5.2.1、VS-00L §19.1；R02/R17 | Operation.text_operation 的 run/profile 与作者配对已见实现；四个调用家族需核各自 material/source_refs 是否为实际供给，而非关联引用。章节摘要与结果叙述、盘点及讨论摘要分别核，不用通用字符串当权威 |
| CT04 Scope 以当前作品、真实来源与版本表达；错作品/错版本拒绝 | VS-00M §5.2.1、§5.3；R02/R04 | RequestIR.Scope.validate_bindings/validate_scope_binding；现 RequestIR 测试复跑，局部证；具体各事实生产者仍待独立核验 |
| CT05 未读/失败/partial/stale 不冒充完整空集合；计数与覆盖可分立 | VS-00M §5.2.1、§5.2.3；R02/R05/R08 | Scope.coverage、DialoguePlanningService、ProseWordCount/ReadingProjectionRepo；章统计/摘要来源测试复跑；局部证，盘点反证 CT12/13 |
| CT06 只有本次实际可见 Base/Observation 才能授信；累计目录、隐藏原文及 ref-only 不取得材料信用 | VS-00M §5.2.2–3、§5.3、§6；R02/R05/R07 | Scope.usable_refs、Observation.usable_refs/usable_observations、RequestIR.validate_used_refs、AuthoringReadMaterials；现 IR 测试复跑，局部证。继续核具体 material ref 绑定，CT10 已见反证 |
| CT07 最小判断底座不预装未选择章节/角色正文、历史 preview，不重复作者原话 | VS-00M §5.2.2；R03/R05 | DialoguePlanningService.judgment_scope、JudgmentProtocol；b33_cp1_context_hygiene_test 复跑，局部证 |
| CT08 稳定能力定义与当前允许集分离；旧目录不恢复失效资格 | VS-00M §5.2.2、VS-00I §4.3；R03/R07、B89 | AuthoringTaskPolicy/CapabilityRegistry、JudgmentProtocol、Scope；context hygiene tests 复跑，局部证；实际所有工具准入交域②⑤核 |
| CT09 模型按需读取实际章、角色、候选、记忆及原文；版本/分页/下一页资格同源，未读不得伪装 | VS-00M §5.2.2–3；R05、B39/B91 | ExplorationService/Policy、ReadingProjectionService、MemoryManagementService、SessionMessageRead；§42 T1 实读两章限定证据；其它实际读口、隐藏页/跨版本/跨作品待逐项核 |
| CT10 已明确唯一目标后，写前结构/读者效果/执行简述与候选必须指向同一章 | 愿景 §2.4、VS-00C I4/I8、VS-00M §5.2.3、B25 I-CH-1；R05/R08 | **独立隔离反例失败**，见 §44.2。使命和任务 scope 指第二章，Writer context_text 指第一章、execution_brief 混两章事实，材料 ref 又标第二章。受影响 R05/R08 义务重开 |
| CT11 整章/局部修订和质量判断的完整必要基线与当前版本绑定，不因成本优化缩小，确实已供应才不重复 | VS-00M §5.2.3、§6.2；R05/R08/R18 | ChapterReadEvidence、ChapterRevisionScope、PendingArtifactWorkflow、ProseQualityEvaluator；已有 semantic-supply-causal-review-01；待逐条核实际原件和适格新基线，不以文件存在当完成 |
| CT12 盘点区分实际摘要、已采纳正文与其他材料，真实对象/版本从读取方贯通 | VS-00M §5.3、R08 摘要范围裁决、VS-00G §3.3 与 B27 CP3c；R05/R08/VS-00G/B67 | **源码+实际请求反证**：ReadingProjectionRepo.fact_inventory_materials 的两路返回 seq/title/prose；摘要身份、kind、revision、覆盖元数据缺失，AuxTaskBuilder.inventory_material 默认 chapter_prose 并造 chapter:<seq>，实际请求将摘要标为正文摘录。见 §44.2 |
| CT13 预算裁切与供应元数据一致；省略有事实依据，材料覆盖不能冒充 complete | VS-00C I2/I3、VS-00M §5.2.3/§5.3；R05/R08/VS-00G | **实际受控请求反证**：FactInventoryRequest 固定截取700字符，AuxTaskBuilder 只查输入 truncated 标志；706字符输入，尾部标记实际缺席，材料却 complete?=true 且无 omission_note。待回真实 owner 同源收敛；不机械放大所有材料预算 |
| CT14 专业前序摘要按精确章身份、真实摘要对象、生成范围和版本供给，不冒充正文前缀 | VS-00M §5.2.3 的 R08 专业摘要裁决；R08/B67 | ChapterSummaryRepo.current_material 与专业前文已落接口，旧独审 §41；CT12 证明盘点读取未全走同一来源边界；继续核全部消费者 |
| CT15 写后摘要的合法来源、正文版本与账本引用 | VS-00C §5、VS-00M §5.2.3；B67 | §41 已证 repair revision_base=null、旧引用缺实际摘要行身份，原 owner；此次不重复造维护机制 |
| CT16 writer 实际 used_context_refs 不以自报告或 source-only 伪造材料 | VS-00M §6、VS-00C §3.6/I11；R05/R07/R08 | RequestIR/Observation/Real/EvidenceUsage；CT10 表明底层真实 ref 与材料字节可错绑，单纯引用合法不证明内容正确。现 IR 局部测试通过；待核完整消费 |
| CT17 显式 checkpoint 只替代已选合法旧历史，无合法覆盖不得静默丢弃；跨 run 原序 | ADR-0035、VS-00L §16.2.1、VS-00M §5.4；R03/R04 | RequestIR.Compaction/TranscriptCompaction；现 Compaction tests 复跑，局部证 |
| CT18 精确来源、坏坐标/错版本/重复/当前范围与未闭合保护、作者原文保留 | VS-00L §16.2.1；R03/R04 | Compaction tests 复跑，含零工具覆盖、同文不同身份、错误坐标；局部证，不代签持久提交/三线真运行 |
| CT19 作者原话与未完成承诺/问题在整理后仍可用；摘要不变成 canon/授权；原文回查 | 愿景 §2.1、ADR-0035 R03修订、VS-00L §16.2.1；R03/R19 | TranscriptCompactionSummary/SessionMessageRead/AuthoringSessionLog；当前设计的中性节选与原文保留须按独立义务核，不能用有摘要/有引用代签语义承诺。相关恢复/原生证据待核 |
| CT20 摘要来源唯一执行资格、真实调用预算、取消/迟到/事务恢复无再派发 | VS-00L §16.2.1；R03/R17/B91 | TranscriptCompactionSummary/ProviderRunLog/AgentRunServer；已定位恢复/运行测试，未在本轮复跑其完整矩阵；留待后续核验 |
| CT21 当前 Scope 依实际消息顺序与 run 归属，不按 revision 数值最大，三 wire 保持一致 | VS-00M §5.4、VS-00L §14–16；R04/R19 | JudgmentProtocol/RequestIR.Projection/Compaction；现 IR 三 wire 结构测试复跑；真实交错历史/成本前后证据待核 |
| CT22 静态角色规则、工具前缀和同源三 wire；不同阶段实际业务约束不能为缓存而丢失 | VS-00I I-CACHE-1/3、VS-00M §5.2；R04/R17/R19 | SystemEnvelope、RequestIR.Projection；现三 wire 测试复跑，I-CACHE 既有原件保留；未重测所有当前 profile 或外部缓存命中 |
| CT23 成本/Token/TTFT 的有效比较与质量、实际供给独立；不因假定上线压力改小设计 | VS-00M §9、VS-00I §6；R01/R04/R05/R19 | 原测量及历史诊断独立保留；错误作品原三轮不再作为业务验收，不在本轮重跑或声称收益 |
| CT24 来源/作者材料/工具观察信任边界与真实原文登记 | VS-00M §5.3/§6.4；R02/R08/R19/B57 | AuthorContentRegistration/TurnInteractionService/RequestIR；待逐实际受理与原文回查证据，完整注入风险另与域②⑥核 |

另外，§43 B01 的已批准真实 origin_turn_ref 未实施仍是身份义务缺口，不能由上述 CT02 的当前作者消息机制替代；B43 缺失策略统一门禁属于后续执行域⑤，CT10 修复仍须尊重 hard missing 先于模型调用。本表只完成第一组24项初步路由/核定，不能替代尚未完成的设计文档相关性裁决和所有义务拆解，不能据此计算总实现率。

### 44.2 本轮独立反证与证据边界

**同名章的写前材料错绑（CT10/CT16）。** 复用现 `agent_run_mission_flow_test.exs` 真实 run/隔离 DB/已采纳大纲及目标章选择，独立添加 Writer 请求内容断言；不改现测试/应用源码。相同标题“潮声”的两个真实章节分别有北岸、南岸独有设计材料，作者选择第二章。首试 Umbrella 根下相对路径未发现测试（exit0、实际0项），保留 `target-identity.log`，不授信。改用 novel_application 测试入口绝对路径后实际执行1项，exit2、1 failure、owned tree finalized。原末次请求 `same-title-writer-final-scope.json`：task.scope.target_chapter_ref 为第二章 `chapter:eadb40eb-2342-4fe2-b396-edf09f617275`，context_text 标“第1章”并使用第一章 `chapter:fa250fa0-3d57-4b01-840d-1b59380a9f1c`，北岸独有材料出现3次，南岸0次；execution_brief 北岸与南岸各1次，材料元数据 target_structure 与 execution_brief 却标第二章 ref。现测试只确认使命材料与候选 ref，未检查 Writer 同一目标结构。根因：TurnExecutionService.execute 解析出精确 ref，后续 do_execute 的 target_structure_section/prose_execution_brief 仅传 resolved_chapter title，经 structured_chapter_window 首个同名 title 选择；current_volume_chapter 也走 title 选择，卷错绑仅为需核静态同类风险，本次未做跨卷复现。正确目标身份并不自动证明实际材料身份。CP2 必须以现精确目标贯通全部相关消费者和版本，未授权新增目标实体、未修实现、不得靠 Prompt 让模型解决矛盾。

**事实盘点材料形态/覆盖错绑（CT12/13）。** ReadingProjectionRepo.current_summary_materials 选择摘要文本后删除 chapter_id，没有摘要 row ref/kind/version；prose_fallback_materials 也只返回 seq/title/prose（正文读取本身已按真实章 ref）。在本轮纯受控真实请求入口，以这两路实际返回字段形状传入一份摘要和706字符长正文，AuxTaskBuilder.for_fact_inventory / FactInventoryService.inventory_with_meta 构造请求并由 Execution 受控响应捕获。task.materials 两条分别被登记为 chapter:1/2、chapter_prose、complete?=true；实际正文尾部独立标记不在请求、显示“摘录已截断”，但元数据仍无省略；摘要被当正文摘录。数据由独立受控输入提供，本次不是对真实作者 DB 或实际读库的动态验证。另发现 read repo 仅从前12个结构章取正文 fallback；与摘要表的合并范围需另核实际全集覆盖和合法业务选择，不把该静态风险当已复现的全书遗漏。现 reader/metadata/render 的来源责任未统一，应用不能只补一个 truncated 标签或增加固定 packet。回既有盘点 owner 与 R08 公共契约收敛共同核定。

**验证对照**：10个现有相关测试文件实际运行共141/141（common78、persistence19、application44），隔离环境正常 finalized。现有测试通过与独立反例失败同时成立；不改变原测试预期、不过度解释为整个系统失败。未调用真实模型、未操作作者作品、未执行实际采纳，不重跑原三轮、未修产品。独立反例文件的未使用 alias 警告只来自审计夹具，不是新增应用缺陷。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-context-20261126/`：scope.json d437d8cfe2a6047a2c5482ef597264a8f26ab02f74c81720af7721f31326467e；audit_same_title_test.exs a9c0fda9cefc529d5a90c23ac337c3e9e32e77f52f920e55834cfb5d53166ab4；target-identity-02.log a92a1296ef1805d3d0e40f9d4d8bcdbd52f8db60e185bd5c163a27eb16be1e36；same-title-writer-ir.json b759c066e9e72ff25cbde8249b72445d8949c14db833c0aec98460cafa75632a；same-title-writer-final-scope.json 55366d42de0c864114aefbff6ca4ae5b99241ab9fa34e7b3e589e144c2e7264f；inventory-context-probe.json eecd97700415b2f2436a7735899b584fe1f01dde364ac5ced8b51160d706e9f4；context-existing-tests.log 5f7935c7c4105afec785672e9d4ca1da290fd21b9890828d8bfeadbe3f960eb5。

### 44.3 接续范围

审查域①首轮未闭合。先补 CT03/06/09/11/14/16/19–24 的真实入口、旧证据和各读取 owner 对账（尤其独立文本操作实际材料资格、真实作者原话、当前卷/章身份、全部摘要消费者、未完成义务与上下文连续性）；完整确认相关设计义务及排除理由后进入域②意图与规划，其余四域保持原计划。审计不是以发现两个可修问题为完成条件，也不要求把整项 B01/B43/B67/B89/B90/B91 全部实施后才继续。CP2 之前不修改应用契约，现役已证缺陷必须纳入最终设计裁决。历史9/12签收记录保留，但 CT10/12/13 当前受影响义务明确未闭合，不得借历史 R05 PASS 声称现状全绿。R08 doing / NOT PASS、CP0/CP1 doing；不擅自签收。

## 45. R08 交叉审计域①：材料集合、已设计未接通的盘点家族及连续性证据（2026-11-26）

基线 `4a49facc660d916aef5db415d94e679dd6c8d37b`，clean/ahead43。续 §44，项目处于研发、未发布阶段；不维持无消费者旧合同，不操作作者作品。本轮仍只审计，不能据局部证据签 CP0/CP1 或开始实现。

### 45.1 已证缺口与原设计义务

| 义务 | 上层依据、现实现与独立证据 | 裁决 |
|---|---|---|
| CT12/13：材料集合应按实际来源覆盖，有限正文回退不删除其它已有摘要 | AU-14 §作者目标“读全书正文/摘要”，VS-00G §3.3 材料装配责任，原 D5 逐章混合目标；ReadingProjectionRepo.fact_inventory_materials/1 把摘要映射到 seq，但返回集合只遍历 prose_fallback_materials（前12结构章、有正文），仅在 fallback 为空时返回全摘要。隔离DB固定14章均有已采纳正文，第13章额外有 ACCEPTED 摘要；现役读口实返 seq1–12，第13章摘要不在结果。 | **已复现集合缺失**；既有有限正文回退可合法存在，但不能作为摘要全集的选择器。与 §44 来源/覆盖错绑一并进入现 owner 设计；不推导每轮必须全量投喂正文，不先改上限。 |
| CT25：事实盘点允许提炼现已批准 seed 家族，而非要求模型每轮凑满所有类型 | Frozen VS-00G §3.3 明列 character_seed/world_rule_seed/foreshadowing_seed/style_rule_seed/constraint_seed；OQ4 三类是档案、骨架、假定，不等于档案仅三种 seed。AU-14 作者目标明确含风格。当前 FactInventoryService.inventory_artifact_types/1 仅前三种及条件骨架/回收；proposal_bucket 不识别后两种。纯函数实测五类：前三种接受，style_rule_seed/constraint_seed 均返回 unsupported_inventory_artifact_type；两种在 ToolOutputContract.creative_artifact_types 与 TentativeArtifactSet.adoptable_units 已存在。原 VS-00G CP4a 扩展采纳白名单不等于 CP4b 盘点实现了所有类型。 | **已有批准设计、部分实施**；补回原 VS-00G 任务，B87 负责共同契约。已具基础不等于已验证两类盘点采纳全链；未发现后续批准删除该义务，不新建通用实体、不为了数量强制生成、不把事实盘点改成创造新规则。 |
| CT03：独立文本操作的身份、来源与材料 | 四个已确认 text_operation 调用：chapter_summary、fact_inventory、result_narration、discussion_compaction_summary。Operation 显式作者配对、有/无run构造已有机制；但 text_operation 把传入的 source_refs 同时用作 base_refs，而专业 prepare 已分开。其是否不当取决于每个实际调用方 refs 代表的是供给还是一般关联；旧 OperationTest 只测“实际工具结果”引用，不足以证明所有调用方都满足前提。盘点已证 CT12/13 材料错绑。 | 其余三调用的来源含义、实际引用消费及风险待核，不将函数名、普通 source_ref 或无消费者形状本身认定为已证越权。 |

独立 DB 反例文件、预期与输入在 artifacts 下，未修改现役源码或既有测试。首次从 novel_persistence 子应用启动因 runtime.exs 依赖 NovelApplication.AutoMaintenanceConfig 未加载，实际未执行测试；随后从已有 novel_application 完整依赖测试入口加载同一文件，实测1项1失败、exit2、owned tree finalized。真实作者/外部模型均未调用。上述设计缺口同步 [VS-00G 任务接续](VS-00G-fact-inventory-run.md#2026-11-26-交叉审计补回原设计义务)，不是第二任务树。

### 45.2 现有证据复核（CT06/09/11/16/19–24）

- 既有 R03 批33 独立审阅文件及其同目录 prelocked register/canonical 两个 hash 均匹配；报告的 ten_core=substantively_delivered、successor=partial_not_qualified、旧 gate allow20=false 原样保留。实际 bridge-14322406 的适用范围是原30/33的特定应用能力、6个原来源、取消/恢复及当时定向证据，不是新模型调用、普通20成本完成或全量质量通过。当前较旧批源码已有 RequestIR/MessageCoverage/Observation 等变化，不能直接将原结果代签当前所有义务。R03 原签收边界 §14.48–52/VS-00L §16.2.1 保持：应用信息保真与真实集成是硬义务，不把充分材料之后的模型判断错误转化为无限制的新机制。
- R05 `semantic-supply-causal-review-01/review.json` 的15个历史 artifact 输入及 request_excerpts hash 当前全部匹配；原报告只是3个归因案例、当时 r05_pass=false，不能从“本三例未确证应用供给缺陷”推导当前所有材料正确。13个 source pins 中6个已变化（DPS、ProseWordCount、ExplorationService、ReadingProjectionService、AuthoringTaskPolicy、AuthoringSemantics），7个相同；CT10/12/13 的实际反例已重新打开受影响义务。历史 R05 后续签收、原失败和归因分别保留。
- 当前11个相关测试文件真实运行：Common 15、Application 112，**127/127**。覆盖 compaction summary/runtime/recovery、B81跨run、session_message_read 与拒收来源、planned_exploration_material、exploration_service、author_content_registration、response validation compaction、system envelope；这是现有回归对照，不是对全部独立设计义务的测试，也不代签真实模型/页面。
- R04 原20轮/39调用的历史适用范围和原FAIL/末CP未观察、精确分组Token缺证保持 §15.6；未重新验证当前所有profile/成本；不需要为审计重新刷三轮或长会话。源桥、R05必要基线与当前卷/章材料消费者尚需针对义务检查，不以有旧证据或127/127作全局绿灯。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-context-02-20261126/`：scope.json d986389e95c01c8ab30d6f53e4ef18cc9f16f01f8267ed2c8259a4319173aafc；audit_inventory_coverage_test.exs 9a5bf17d6ac0fb3e019c11d7bff63fa5ffa14388b125b134fbc496e027071873；inventory-coverage-02.log 4b5d1326dcab778ebcac2c0492e47323d736a79401b98071260f60fa13d4eacf；inventory-coverage-actual.json e36623d8b55f2d8f2d4d18ce80f1b7623e74a8e2739e353dc500965e5465ecca；inventory-designed-family-probe.json 271bb23054377ace9d25fd9736095c03bfafeda8836e6b98bcb827855a79be35；context-continuity.log 084d87971281aaf19cac53a35da660ca354dd365c97d6a284e53c07fe22209fe；historical-evidence-recheck.json 42a60015a97d6b2017def2fec9dac73d77e7ada5192b83943831f43e5c5d54ed。第一次历史文件定位使用相对根路径错误，按报告同目录重核两项真实hash匹配；不将路径错误当缺失证据。

**接续**：域①已路由24+1项初步义务，非总分母。CT03/06/09/11/14/16/19–24 尚有具体义务级证据对账；优先从现有材料供应和当前章卷完整身份、独立专业操作实际来源及读取资格的未闭合边界推进，复用已核历史/当前证据，不机械重复绿测试。CT25 在域④补完整接收、权限、逐项采纳与持久化审查；前述确证项统一进入 CP2，原任务状态保留，不为盘点另建工作流。R08 doing / NOT PASS，历史9/12签收；CP0/CP1未签，未改应用代码。
## 46. R08 交叉审计域①：跨卷身份、独立文本合同与来源边界（2026-11-26）

基线 `a9f740d41ace84ac1fbb4cb01afc5cb01a83413d`，clean/ahead44。本轮沿 §44/45 做新的消费者反证与设计核对，不重跑已有绿色回归，不改应用实现。

### 46.1 目标身份须贯穿整个材料链（CT10/16）

B25 §开工七问及 CP0 冻结唯一 chapter_ref 寻址，VS-00J §4 消费面2/3 与 I-VOL-1/3、B11A 约束卷身份、卷设计态和当前卷；不能因目标章正确而假定卷级材料也正确。复用 §44 同名章独立隔离 DB 夹具，新增同名两章分属北岸卷和南岸卷，两个卷拥有不同目标冲突；选南岸第二章。没有修改原应用源码/现有测试。实际 1 test、1 failure、exit2，owned tree finalized。

- 预期 target chapter_ref=`chapter:21d69c0f-4142-473e-88ed-5df16ff68561`、target volume_ref=`15cf2a26-2e0d-463f-969f-e83deb2a8670`（南岸卷）；北岸卷 ref=`5e6a72db-2c68-41cd-8f7c-b8f7106dd8b2`。
- 捕获末次实际 Writer 请求：task.scope.target_chapter_ref 正确；current_volume_blueprint 材料 ref 仍绑定第二章；但 context 中是“当前卷：北岸卷”、其独有目标冲突及卷级收束要求，北岸卷独有目标冲突出现1次、南岸卷0次。为实际请求材料错绑，不是模型误判。
- TurnExecutionService.current_volume_context/current_volume_chapter 仍按 title 选首个同名章；current_volume_blueprint_section、build_coordinate 等消费路径接收 resolved_chapter title。Writer 卷材料错绑已复现；写作坐标是同类代码风险，本轮未另断言实际坐标。previous_accepted_summaries 已精确接收章 ref，正文前文读口已有 ref 优先，不能将所有读取实现一概认定错误。
- CP2 应基于既有唯一目标身份收敛全部实际消费者与来源声明，复用 B25/B11A，不新建目标实体，不改成按标题拼上下文，不借 Prompt 修复矛盾。保留 §44 同名章设计材料反例，合并为同一身份传播责任。

### 46.2 独立文本请求及实际来源资格（CT03/06/14/26）

| 义务 | 核定与证据 | 边界和去向 |
|---|---|---|
| CT03/06：关联来源和实际材料不得混为一谈 | AuxTaskBuilder.for_chapter_summary 经 ChapterSummaryGenerator/Operation.text_operation 发出受控请求：输入关联 `turn-audit-adoption`、`chapter:c-audit`，正文只有待摘要片段；请求 base_refs 同时登记触发回合关联，RequestIR.validate_used_refs 对该 trigger ref 返回 :ok。Operation.text_operation 的 source_refs/base_refs 无差别赋值是实证；不能仅凭有 ref 即授予实际材料资格。 | 未观察真实模型引用该触发回合或越权消费；本操作没有返回 used_refs 的实际消费者。受控摘要响应四栏不合法，被正常拒绝，故本证据只证明请求构造，不证明生成或持久化成功。讨论压缩摘要也使用 text_operation，但必须按其真实供给分别核，不推断所有 source_refs 都不合法；已有盘点反例仍成立。 |
| CT26：独立结果叙述遵守实际输出类型与作者可见原文保真 | 现 AuxTaskBuilder.for_result_narration 声明 kind=json，系统内容显示“（json）”，Planner.narrate_tool_result 指令及接收按纯文本；受控输入确认作者原话在 user 中原样出现1次，响应原文为带两个前导空格和末尾换行的“已分析这段文本。”，返回结果被 trim。 | 请求合同冲突与返回字节改变已实证；TurnExecutionService 有成功无产物的叙述回退分支，但本轮未证其在真实当前 UI 中被触发或作者实际看见裁剪结果。依 VS-00M 输出类型及作者可见原文义务/R06/R07 接回 R08 统一合同裁决；不为该分支另建叙述模型。 |
| CT14/16：摘要及章节来源读取 owner | 专业前文 WorkspaceContext、ReadingProjectionService 使用 ChapterSummaryRepo.current_material；盘点 ReadingProjectionRepo.current_summary_materials 独立读取并丢来源已见 §44/45；LedgerRepository 的 accepted_summaries/count_since 与 AdoptionRepository 的 summary_ref 是各自确定性消费者，后者按 current_accepted 查真实 row。ChapterReadEvidence.supplied_baseline? 已核同章/source hash/版本/连续范围/当前字节。 | 不将确定性消费自动视为模型材料，不把现有实现静态存在视为完整运行验证。B67 摘要/账本完整责任保留；CT12/13/14 实际供给交叉证据已够进入 CP2，仍须核其余具体范围义务及复验。 |

### 46.3 跨轮义务的设计边界（CT19/27）

复核 Accepted ADR-0027 D1–D5 及 Q3D：批准的是 Interaction/AgentRun/真实采纳状态和作者原文来源复用，不是独立义务账、任意跨任务目标状态机或通用语义履约判定。D4 已被 D4.1 和 R06 前向修订替代的旧协议字段不复活。现存 session_message_read、planned_exploration 真实绑定、摘要/恢复测试证据见 §45；这些不自动证明所有作者未完成意图均能被后续判断正确处理。愿景 §2.1 的未满足诉求跨轮存续、反复未满足需升级仍须查实际能力与证据。CT19 信息保真与真实回查、CT27 意图持续/升级分开路由；后者交域②，不能因为尚未找到独立实体而直接判为缺失并批准建表。Q3D 历史 PASS 保留。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-context-03-20261126/`：scope.json 19e9e904f0513f0fd51142758194222ea32f336b7a91ef4364183d868f814c6a；audit_same_title_cross_volume_test.exs 024059510c656a9066f587afaadf2e50586ef40ce5df2522f68f56b583bc8c45；expected-target-volume.json 6e3917eacd00921205161b204ea369cead1d06ae026147138171a6cb4cc46173；same-title-cross-volume-writer-final-scope.json 6ecf66ef4906dad15000e0efd182faf0069ca27b424abc44131451097fdf4ec4；same-title-cross-volume-writer-ir.json 4393040b9aa74a5bf4fc45d8630f8fe92b13a8e4a34548ea2c809205fdca8cc6；volume-identity.log 0160ba8fbac12e1805e453541894ebeb651798e058f1fc26d7493337277453c8；auxiliary-text-contract-probe.json 14eed63bed30264d67777d2cdced40ff91842d2366668ceb6c8ef5dd53d47539。首次入口索引将 chapter_mission_inputs.ex 放到错误 app 路径，纠正后续核；不将路径错误认作缺失实现。无真实模型/作者作品写入，无新增产品代码，无本轮全绿门禁声明。

**接续裁决**：域①目前27个初步义务编号，不是全量义务分母；已证缺口已定位到既有责任。为避免对同一材料链无限扩面，下一轮先进行域①剩余义务的有界对账与设计相关性排除清单，再开展域②意图/规划，CT27 及其它跨域消费者的核验明确随对应域继续，不能据此签域①完整、CP0/CP1 或恢复 R08 PASS。未批准修复设计前不开始应用实现。历史9/12签收保留、当前 R08 doing / NOT PASS。

## 47. R08 交叉审计域①：观察资格一致性、连续性证据边界与跨域接续（2026-11-27）

基线 `4696472959026ed043b16a74f3bfb101fb51baca`（clean/ahead45）。保持 §43 四向对账和研发未发布原则：审计判据来自愿景/元原则/有效设计，应用原件及已有测试是核对对象。只读应用，不调用真实模型或作者作品数据库。

### 47.1 CT06/09/11：同一观察的资格必须在所有真实消费者处保持一致

VS-00M §5.2.2–3、§5.3、§6.2，VS-00L §3.3–4 与 §5：可见不等于可用；完整供应须独立核对真实对象、来源、版本及覆盖；目标段的本轮发现和完整基线是不同的观察时点，读取资格不能扩大作者授权。不能用父级不可用/过期的叶证明实际读取。这个判据不是从现有实现推出，原 R08 的作者来源拒收案例只是独立对照。

以现役 RequestIR.new/message/observation_block 纯入口构造完整章正文页、部分页、版本不同页，并将同一 ok 叶置于不同状态的聚合观察父块中，所有直接/聚合样本均通过 RequestIR.validate/1。实际结果（v3 受控探针）：

| 场景 | 通用可用观察 | 完整正文基线 | 本轮目标段绑定 | 精确续读 |
|---|---:|---|---|---|
| 单层 ok | 1 | true | ok | ok |
| 聚合父 ok / 叶 ok | 1 | true | ok | ok |
| 聚合父 unavailable / 叶 ok | 0 | **true（应 false）** | **ok（应拒绝）** | **ok（应拒绝）** |
| 聚合父 stale / 叶 ok | 0 | **true（应 false）** | **ok（应拒绝）** | **ok（应拒绝）** |
| 部分覆盖（完整基线对照） | 未在本项断言 | false | incomplete_page_coverage | 不适用 |
| accepted 版本不匹配（完整基线对照） | 未在本项断言 | false | 未在本项断言 | 不适用 |

完整与续读分别使用完整页和前12字符部分页；后二者下一页为同章精确 offset=12。两个不可用父样本在三消费者共出现6处与预期不一致；是一个共享资格责任的缺口，不计为6个独立缺陷。通用 usable_refs 同时返回空。

反向核对现役调用：RequestIR.Observation.visible_observations 允许全部状态并展开聚合叶，usable_observations 保留父/叶双层状态筛选。ChapterReadEvidence.supplied_baseline? 使用前者；bind_target_segments 的 current_turn_chapter_pages 从最后作者消息之后直接展开块，只检查叶；ExplorationPolicy.request_budget 取最后可见叶计算续读。真实消费者分别是 PendingArtifactWorkflow.chapter_baseline_context（决定是否省略 fresh 正文）、ChapterRevisionScope（目标段证据）、DialoguePlanningService/JudgmentProtocol（续读预算）。AuthoringReadMaterials 已使用通用 usable_observations；session_message_read_test 原有 R08 父观察拒收用例只覆盖作者原文资格。不能据该测试推广所有读取资格。

**裁决：已复现纯契约不一致；真实现役入口可达性未证。** 全仓生产 Elixir 中 planned_exploration 命中已核：DPS.execute_planned_explorations 和 AgentRunFlows.AuthoringSession 使用单次实际读叶/application scope；暂未发现生成该旧式聚合 tool_result 形状的现役生产者。不能把受控形状直接称为作者实际页面故障，也不能因为现行生产者暂未发现而断言已无消费者；需核 canonical/recovery 原件及直接构造边界。若无实际职责/历史原件消费，按研发阶段原则优先退役形状而非新增兼容分支。若存在真实消费，在既有观察资格 owner 收敛父叶判据，保留各自覆盖和观察时点，不另建三套防御或新实体。纳入 CT06/09/11 的 CP2 设计裁决，R03/R05 原签收历史保留；B91 续读预算 owner 保持，不能借此另建预算体系。

### 47.2 剩余连续性与来源义务的证据归属（不代签）

| 义务 | 现役/已有证据与本次核对 | 裁决和未闭合边界 |
|---|---|---|
| CT09 分页 | ExplorationPolicy.continuation_coordinate / validate_requests，ExplorationService.continuation_request? 对章 ref、消息 run/sequence、目录 facet/ref、候选搜索/ref、记忆 ref 与实际 next_offset 有确定性匹配；整组先验校验，不预支未来页。 §45 的现役 exploration/session_message_read 测试运行证据保留。 | 共享资格反例见 §47.1；逐类目录/详情/候选、不同版本页不能合并为完整证据仍须分别核，不把坐标匹配当版本证明。 |
| CT11 必要正文 | ChapterReadEvidence 的实际纯控制已证部分覆盖、旧版本不能替代 fresh 完整基线；现 chapter_revision_request_test 对完整、首页缺尾、版本变更、Compaction 隐藏与应用计划读叶有明确断言。 | 新父资格反例使原有绿测试不足；本轮未重跑上述测试，未逐一验证 evaluator 及所有 revision 入口。 |
| CT19/24 原文与权限 | §45 已实跑 session_message_read、author_content_registration；原文分页、精确来源、Unicode 坐标、错误 provenance/跨作品/不可用父块拒收均有相应测试；ADR-0027 D4.1 与 VS-00L §16.2.1 要求信息保真、真实回查，而不宣称摘要满足意图。 | 原文与作者信任边界已有局部正反证；CT27 的未完成诉求、方向变化、反复未满足升级归域②；不得另造义务表，不从能回查原文推断意图必然正确。 |
| CT20 checkpoint 执行 | §45 的 transcript_compaction summary/runtime/recovery 当前测试运行证据；按 VS-00L §16.2.1 区分真实源唯一调用、预算、取消、失败、恢复、跨 run 及覆盖合法性。 | 不用恢复类局部回归替代 B91 当前累计轮/步预算与所有实模证据；跨域执行 owner 后续核。 |
| CT21/22 顺序、角色、前缀及三 wire | VS-00L §6、ADR-0033 §10/11、ADR-0035、VS-00I §4.2–4.3/§7；现役 RequestIR.Compaction、SystemEnvelope、各 provider 投影；system_envelope_test/compaction_test 明确稳定规则、覆盖后可见性，request_ir_projection_test 的 Anthropic 前缀用例存在。§45 局部证据仍有效。 | 不由单 provider 测试外推三 wire 的所有运行态；按域③调用/响应及域⑥证据分别补全，保留 R04 历史失败和 R17 既有签收范围。 |
| CT23 测量 | VS-00I §6 要求离线前缀主 proof、线上命中辅 proof；R04 原20轮/39调用历史证据和缺证见 §15.6。 | 不借旧错误作品样本补刷全量，不把 Token/TTFT 成本指标代签作品行为；域⑥核可用测量与未验证范围。 |

### 47.3 设计相关性与排除边界

- 域①直接依据：愿景 §2.1/2.3–2.4、VS-00C §3–5、VS-00D §2–4、VS-00I §2–7、VS-00L §3–6/§16.2.1、VS-00M §5/§6.2、ADR-0033/0035；涉及目标卷身份时取 VS-00J §2.2/§4–5，涉及盘点取 VS-00G §3.3/AU-14，涉及作者原文取 ADR-0027 D4.1。已核相关处的有效义务与原 owner 路由见 §44–47。
- **仅排除非当前义务，不排除相关设计本身**：VS-00I §3.1 作废的默认工具集合规则不是现役义务；ADR-0027 旧 D4 字段由 D4.1/前向 R06 承接；ADR-0033 §10 的 Proposed 不能脱离 ADR-0035/VS-00L 后续正式修订单独作为现役授权；VS-00D 原分期建议不是再建重复实体的批准。旧历史诊断样本不是现役业务验收前置。
- 这只是已阅读的相关设计片段之排除裁决，不是 §43 的254份设计逐文件语义相关性全集。域①27个初步编号仍非完整分母，不新造编号重复计数。后续转域②时保留 CT27 与上述跨域证据，继续清点尚未阅读的有效约束及反向消费者；审计记录必须逐条裁定已实现/部分/缺失/缺证/已取代/不适用，不能用领域转移代签域①。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-context-04-20261127/`：baseline-head.txt a5e0600d0e9c1c37285f1f69ca6d98bf245dfaaa9dc0ab4ed131792aac8f4f39；read-qualification-probe-v3.exs c4f4d2110b8aefd484d48c5ed1433a377cda29f51a63e749509164563da777bf；read-qualification-probe-v3.log d8460388fc44269a3aa021e377994720b07649dc0d8075539e04eae7552cc2c3。首次 probe 误用公开 API（usable_refs 不在 RequestIR 上）退出1；v2 缺续读 content.facts 键导致正对照不能通过，不采信 v2 续读断言；v3 修正夹具后运行退出0，其 JSON 为实际输出而非测试全通过。前两次原件保留。命令为 `MIX_ENV=test mix run --no-start <probe-v3.exs>`，无 DB/Provider、无应用源码/既有测试修改。

**接续裁决**：R08 doing / NOT PASS、历史9/12签收保留，CP0/CP1均未签；已知反例统一入 CP2，不执行修复。下一重点域②意图与规划的真实判断、未完成诉求及升级（CT27），并继续 §43 全量设计和生产者/消费者反向清点、逐域消解未核项；不得以本次单一机制反例结束审计或把其它批次整项并入 R08。

## 48. 域②意图、判断与计划：首轮义务交叉核对（2026-11-27）

基线 `650ce15b95382e048c979d47390de02b073a312a`，同一研发分支，工作区初始 clean。以愿景 §2.1/2.3、ADR-0023/0025/0027 的现役裁决、UA-01 §2.2.2–2.2.5、VS-00M §6.2/6.4、B26/B27/B81/B91 和 UA01 T3′ 为依据；旧方案不得覆盖后来的作者裁决。本轮先做实际接收入口与反向消费者核对，不实施 CP2。

### 48.1 义务分解及当前裁决

以下 JP 编号仅为审计定位，不是新任务，也不是域②完整分母。

| 义务 | 当前实现、证据与裁决 | 原责任 / 待核 |
|---|---|---|
| JP01：理解意图由模型承担，应用确定性绑定、校验而非二次猜测 | **部分**。JudgmentProtocol/AuthoringTaskBuilder 分工已建立；§43 已有否定语句仍触发 world subtype 归类的反证，不重复跑。 | B27/R08；继续查后续消费者和真实有效场景。 |
| JP02：reply、execute、plan、explore、ask、gap 等响应分支分权；整组校验先于副作用 | **部分 / 缺证**。JudgmentProtocol.decode/validate_response、JudgmentToolContract 为现役入口；保留 B26/R06/R07 既有局部证据。不能从入口存在推断所有形状、回执及下游均符合。 | B26、R08；域③④接收与执行契约交叉核定。 |
| JP03：作者选定目标、当前作品真实身份、操作范围与授权分别绑定 | **部分**。复用 B25/R08 §39–40 的明确目标正反例及 §44/46 的同名章/跨卷材料错绑；另见 AgenticPlanDraftPlanner.normalize_chapter_ref 将不合法形态归 nil，随后走绑定/标题候选。B25 早期允许该归一化，R08 后续有严格错误 ref 裁决；不能仅凭静态代码宣布非法形态与错误有效 ref 同义。 | B25/R08；核对现役裁决适用范围，并用两类 ref 的独立输入核验。 |
| JP04：模型决定是否需要真实计划，不强制普通讨论出计划；明确工作流的机械准备可执行 | **部分 / 缺证**。JudgmentProtocol.plan_from_result、DPS 实际只读探索与 B26 单次 auto 路径存在。 | ADR-0025 决策2/4、B26、B91；全部生产入口尚未核完。 |
| JP05：计划结构与反馈使用同一合同，依赖/标识约束与实际运行语义一致 | **部分**。AgentPlanToolContract.schema 与 ToolArgumentSchema.valid? 存在共享结构；schema_errors 独立遍历的支持范围与公共校验器存在潜在差异（uniqueItems、integer 边界未在当前 schema 使用，不能报告为现役反例）。AgentRunServer.expand_dependencies 已有选步恢复消费者；普通 cursor 与重复 ID、前向依赖、循环关系尚待根据有效设计核实。 | B26/UA01；不假设所有计划必须新增 DAG 机制。 |
| JP06：完整修订计划必须保留已完成前缀并有新尾部，错误计划不得获得通过回执 | **缺失（已批准、已实现纯校验但未接通；独立现役入口反例）**，详见 §48.2。 | 原 UA01 T3′（不重复立项）；CP2 核共享接收边界及原任务先后关系。 |
| JP07：技术完成、真实效果、作者诉求满足三者分离，交付事实可追溯 | **部分 / 设计字段合同缺口**，详见 §48.3。旧 ADR-0023 D3 的机械完成条件需结合后来 UA-01、B91 的适用范围核查，不凭单一 artifact_created 判定全体业务均有缺陷。 | B26 F2 / UA01、B91、R08；真实存储、回放及多动作场景待核。 |
| JP08：正式提问/自由文本回答绑定来源与当前 run/goal，过期与越权不能默认接受 | **部分 / 缺证**。AuthorQuestion.attach/project/validate_reply 与 ADR-0027 D4.1/B31/B26 原证据保留；本轮未重跑。 | B31/UA01；域⑤⑥核运行、真实消费与验收。 |
| CT27：未满足诉求跨轮存续，重复未满足应升级，完成或作者撤回才改变义务 | **部分 / 专项缺证**，详见 §48.4。 | B81、Q3D/Q1B、B27、R03/R08；无新增义务账授权。 |

B91 §12.15 C2a 已批准的同计划真实拒绝反馈后 safe_append / safe_append_inline 不作为新缺陷登记；沿 D7 与 B91 原任务核证，不把既有降级合同误报为语义猜测。

### 48.2 JP06：计划修订生产接收入口反例

原任务 UA01 T3′（2026-11-13 作者选择 A）明确：完整计划 = 已完成前缀 + 新尾部，接入 `validate_completed_prefix/2`，不合并、不恢复 revised_tail、不改 schema；NEXT 已有对应任务。现役 `AgenticPlanDraftPlanner.validate_completed_prefix/2` 只被纯单测直接引用，`parse_plan_result` 经结构、叙述、intent、build_plan、validate_plan_targets、来源校验而未调用它。实际 JudgmentPlan / ReadonlyBatchContext 的 maybe_replan_exhausted_plan 调用 revise_plan_with_meta，接受后以已有 cursor 进入修订计划。Server record_plan_decision/commit_plan_revision 的唯一性和预算检查不能代替前缀合同。

独立探针 v2 使用现役 `judgment_plan_v1` profile、已完成两步及 cursor 2，经 `AgenticPlanDraftPlanner.revise_plan_with_meta` 调用注入的 Execution.result_fn；每案单次受控 provider 调用，未使用实际模型、作者数据、数据库或页面。

| 独立预期 | 修订 step IDs | 实际接收 | 纯校验对照 |
|---|---|---|---|
| 允许 | completed-context, old-writer, new-writer | accepted/version 2/passed | ok |
| 拒绝改写已完成步骤 | rewritten-history, old-writer, new-writer | **accepted/version 2/passed** | error completed_prefix_changed |
| 拒绝仅尾部 | new-writer | **accepted/version 2/passed** | error completed_prefix_changed |
| 拒绝无新尾部 | completed-context, old-writer | **accepted/version 2/passed** | error completed_prefix_changed |

裁决：3 个非法变体确实通过应用层计划接收合同；纯校验单测绿不能代替接通。旧 cursor 跳步、重复执行或历史错置是需核的潜在后果，并未在本探针执行下游实际动作，不能称为已观察到的写入或用户故障。原 UA01 T3′ 保持 todo，保留原作者裁决和 fixture 先修要求；审计不先实施。

### 48.3 JP07：交付事实合同与现有事实源对账

UA-01 §2.2.3a 明确要求持久 TurnResult.trace_summary 包含 operation_code、outcome_code、source_input_ref、operation_key、effect_refs，并规定 operation_key 关联 run/goal/version/step/有效 Provider 与 native call，以及有效交付槽。全 apps 现役代码检索无 operation_code/outcome_code/operation_key；effect_refs 命中为 AdoptionRepository 的不同用途。

但并非没有真实事实：JudgmentProtocol.reply_record 有 provider_call_ref、author_narrative_source、source_input_ref、policy/protocol 版本及来源/覆盖/原文等；TraceWriter.record/TurnResultBuilder 持有实际 trace 与 reply_record；AuthorQuestion.turn_result/DPS 形成顶层 outcome；AgentFinalizer 投影实际运行及执行步骤；InteractionLifecycle.call(:result) 持久化 JSON 结果与 trace、更新消息处置，已有作用域和版本身份、AuthorQuestion 也有稳定问题身份。既有 turn_interaction_service_test 对保留已提交候选、goal_unfulfilled、无 goal_satisfied、实际 trace 有断言。InteractionLifecycle.result_summary / TurnInteractionService.context_payload 的跨轮近期结果投影只保留有限身份与 truthfulness，非上述完整交付合同。

裁决：**确定存在现行设计字段/承载位置与现役实现差异；部分等价事实已有，完整交付语义与提交槽不变量尚不能签收。** 本次是源码与已登记证据核查，未重新执行持久化、并发或 replay 探针；不因此断言重复提交或信息丢失已发生。CP2 必须先核真实消费者、等价事实和后续设计是否取代旧字段要求，再裁决收敛现有 owner 或修订设计，不盲加五字段、重复账本或新生命周期。

### 48.4 CT27：跨轮诉求的明确边界

愿景 §2.1 的义务是作者未满足的显式诉求跨轮存续，并在反复未满足后升级（如实说明能力缺口，仅提供已知可行路径）；ADR-0027 D1–D5 及后续 D4.1 并未批准独立义务账或独立长期目标状态机。B81 §7.3 已将跨轮义务/D8 验证登记到 CP2/4/6/3；Q3D/Q1B 的存档、采纳、追问已有历史实际证据，Q1B 历史实模链为特定场景成功，不是重复失败升级证明，也不能把历史 DeepSeek 未验证场景代签。

现 AuthoringSemantics.shared_rules 约束完成、未知、撤回与不得虚假宣称；TurnInteractionService.context_rules 区分 processed/completed/adopted，避免强迫作者重发；AuthoringTaskPolicy.capability_gap_guidance 约束可行替代路径；NoProgressClarification 处理 run 内重复观察而非通用跨 run 诉求语义。保留 §14.46–47 batch33 历史反例与 R03 中性来源片段裁决，不把历史模型自行重引义务等同于应用缺陷。

裁决：跨轮承接存在、专项升级义务仍缺独立有效证据。后续证据应分离实际未完成的同一诉求跨两/三次真实作者输入、已满足、撤回/变化、候选未采纳与真实完成，以及能力存在/不存在；核对有效来源与应用执行，不增加产品关键词、固定重试次数或义务表，不复跑已排除的错误作品原三轮。

### 48.5 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-intent-01-20261127/`：baseline-head.txt SHA256 97c136146ddbcd0c26f5084fcb91865fadec03253471a736266625b4a4fb90bb；plan-revision-prefix-probe-v2.exs ef9d4886c31a7571b2c81c95b8f2ad72b64bfed2beb4f5048996f47883f79e00；对应 .log b39116d3fcaf78adacc3c378400bb93934a17b7fa4351f5b39977958c725cb3b。v1 prose profile 探针及原始输出保留（.exs d65e2998c53be8c30a94b16f17c06b4894d84eb4d176c34db708bdf59ead8227；.log 2b92d19b8faa2ab6c5466fe738ec972800cceb1d458854b970b208b2b39fb8db），以 v2 的实际修订 profile 为主证。命令 `MIX_ENV=test mix run --no-start <probe.exs>`；退出0仅表示探针完成，不是合同测试全绿。无产品/既有测试源码变更，未执行全套测试、真实 Provider 或 Tauri 验收。

**接续裁决**：R08 doing / NOT PASS，历史9/12签收不变，CP0/CP1未签；JP06 已回原 T3′ 任务，JP07/CT27 继续真实消费者与证据核对。域②下一步核合法计划形状/对象/依赖/修订消费者及既有 F2 回执，随后进入域③，继续 §43 设计全集和反向入口清点；上述编号不是全量分母，不以找到缺陷代替审计闭环，CP2 前不修应用。

## 49. 域②计划合同与执行转换：步骤身份、目标坐标及 F2 历史落库交叉核对（2026-11-27）

基线 `fa9b7d4a7e437a2b21504183bc65a8c99c8716ef`，研发分支初始 clean。本轮仅核验 JP03/JP05/JP07，保留 §48 JP06 及 CT27 的原裁决；未修改生产代码。判据来自 B25 冻结身份规则、VS-00E §16.8 R08 前向修订、ADR-0022/0023/0025、UA-01 §2/§2.2.3a、B91 §12.9 及真实消费者，不把候选字段字典直接当冻结设计。

### 49.1 JP03：已接收的计划目标未贯通多能力执行决策

用同一合法 AgentPlan（先读上下文，再续写给定章节，指定 900 字），经现 `AgenticPlanDraftPlanner.plan_from_result/2` 接收，再用两个现役 flow 的 `next_step_planner/1` 在正文步 cursor=1 取实际执行决策。专用正文 flow 对照提供已完成写前使命的受控 stage_state 前置，仅用于观察决策转换；不宣称使命已在真实 DB 执行或采纳。

| 已合法接收的 PlanStep 字段 | ProseDraftingWithQuality 决策 | JudgmentPlan 决策 |
|---|---|---|
| target_chapter_ref | 保留 chapter:11111111-1111-4111-8111-111111111111 | nil |
| target_chapter | Harbor | nil |
| requested_chapter_raw | Chapter two | nil |
| authoring_intent | continuation | nil |
| target_word_count | 900 | nil |

两个实际返回均为 execute / prose_writing。静态反向消费与结果相符：`JudgmentPlan.mechanical_execute_decision` 未贯通五字段，`plan_from_decision` 也不消费它们；该 flow 后续确实构造 MicroPlan、经过 Orchestrator，再调用 TurnExecutionService，专用正文 flow 的两次转换均保留上述字段。

**裁决：实际接收后执行决策字段断链，已复现。** B25/VS-00C 写作坐标及 R08 目标身份设计义务应贯通真实计划正文消费者，不因选择多能力 profile 而失效。潜在影响为错章、续写/重写效果偏离、字数及用户目标丢失；本探针没有调用返回的 step_fun，没有执行真实 writer/工具或持久化，不把潜在影响说成实际错误写入。进入 R08 CP2 的统一转换责任裁决，复用现 AgentPlan/AgentNextStepDecision/MicroPlan；不新增坐标对象或依靠下游重新解释作者原文补洞。与 §39/40/44/46 的同类目标链义务归并，不能把专用 profile 已验收的结果外推至多能力路径。

### 49.2 JP05：步骤身份及依赖消费

ADR-0022 决策1明确 PlanStep 为有序列表，原 `depends_on` 是可选 UI 分组提示，不批准 runtime 强制 DAG。当前真实规划提示要求依赖在消费者之前，B91 §12.9 已按实际选步依赖扩展计算/授予预算；实际 `AgentRunServer.expand_selected_steps/2`、`expand_dependencies/2`、`remaining_steps_after/2` 以 step_id 集合展开、筛选、排除，`remaining_step_options/1`、计划进度和 admitted event 亦用步骤身份。因而旧「仅 UI 提示」不能描述当前全部消费者；正确的选择/可寻址身份需要真实可解释的依赖关系，不要求另外实现 DAG solver。候选 `model-interaction/02-field-dictionary.md` 中存在且无环规则仅为辅助设计候选，不单独据此改冻结合同。

独立探针同时消费现 `draft_plan_with_meta/4` 及 `plan_from_result/2`，有效工具名、合法 ProviderOutput 及同响应叙事；只改变步骤结构：

| 输入 | 共享 schema | 独立起草接收 / 回执 | 内联计划接收 |
|---|---|---|---|
| 唯一 read → write，write 依赖 read | valid | accepted / passed | accepted |
| 重复 step_id（两个 read） | valid | accepted / passed | accepted |
| 依赖未定义 missing | valid | accepted / passed | accepted |
| 前向依赖（read 依赖后续 write） | valid | accepted / passed | accepted |
| self dependency | valid | accepted / passed | accepted |
| 双向 cycle | valid | accepted / passed | accepted |

`AgentPlan.validate_steps/2` 只核非空标识、说明及非空列表；`validate_plan_targets/2` 核能力、作者绑定而非步骤图关系。重复标识已构成真实选步/进度身份歧义；未知依赖会被恢复的集合扩展纳入但过滤回实际步骤时没有相应对象；前向/环与有序执行无法同时兑现依赖顺序。后两类为据真实消费者推导的潜在后果，本轮未调用真实选步恢复或执行工具，不宣称已观察到多授预算/乱序/遗漏执行。

**裁决：现役接收层允许上述变体，步骤身份及依赖合同与真实消费者存在缺口；明确待裁决的是依赖字段当前完整业务语义。** 复用 UA-01/AgentPlan、B91 选步恢复、B26 共用接收责任，CP2 先统一生产合同及真实授权选择语义；不为旧可选提示擅自要求新拓扑调度器、DAG 状态、额外数据库或强制每步新增依赖；不重新签 B91 已验范围或自动把独立 B91 整项变成前置。

### 49.3 JP03：显式 malformed target 与省略目标不可混为同一裁决

同一初始 goal/version/source_ref、trigger=user_message、真实形态作者绑定 ref 的受控 run（非真实 DB 章节授权），单独变更模型 prose step 的目标字段，两入口实际同结果：

| 模型提供 target_chapter_ref | 接收结果 | 有效输出目标 |
|---|---|---|
| 同一绑定 ref | accepted / passed | 原绑定 |
| null | accepted / passed | 原绑定 |
| 不同合法形态 ref | rejected（author_draft_target_mismatch） | 无 |
| chapter:not-a-uuid | accepted / passed | 原绑定 |
| 非 ref 文本 Harbor | accepted / passed | 原绑定 |

全部结构 schema valid；不同合法形态两次受控响应仍拒绝，未获执行资格。原因：`normalize_chapter_ref` 把显式坏形态变 nil，再由 `bind_author_draft_target` 绑定真实授权；原始调用仍留在 canonical 记录，不能称原始证据被删。

B25 §2.3 早期曾批准非法/空归 nil，VS-00E §16.8 R08 前向裁决明确省略允许绑定、不同 ref 拒绝；本轮确认显式坏值与省略在当前接收层合流。现结果保持作者绑定，**未证错章或权限突破**；坏形态是否必须先拒绝、是否允许安全归一须在 CP2 按当前有效设计一致性裁定，不能把不同合法形态拒收外推成坏形态也已拒收，不擅改既有合同。自由文本无绑定的坏 ref 及下游 fallback 仍需独立核证。

### 49.4 JP07：F2 持久事实的历史样本核定

除 §48.3 源码核验，再用 SQLite mode=ro&immutable=1 / query_only 对两份既有隔离原生验收产物只读检查（均无 WAL；未连接当前 stage 或作者 DB）：

- B91 CP1b2 `b71-authoring-pending-tauri-native-b91-cp1b2-close-01`，summary 声明 HEAD f229a48e，5 条 assistant TurnResult 与 summary.turn_ids 匹配，含登记、修订、采纳、放弃、追问。三个模型相关回合的 reply_record 有真实 source_input_ref/provider_call_ref；采纳/放弃是真实动作结果，不应硬造模型调用。
- R08 目标授权 `b71-authoring-revision-tauri-native-r08-author-target-bound-01`，summary 声明 HEAD b0b629ff，2 条 assistant TurnResult 与 summary.turn_ids 匹配，含正文及修订；均有 truthfulness，非凭空无业务事实。
- 合计7条已持久结果，按 UA-01 §2.2.3a 的直接字段位置，trace_summary 对 operation_code/outcome_code/source_input_ref/operation_key/effect_refs 均未提供；上述部分来源在 reply_record 下、顶层 outcome/trace/业务结果及 truthfulness 分别表达真实事实。只保留字段名、作用域、来源标志、状态和原件 digest 于证据，不复制作者/模型正文。

**裁决：历史实际落库证明 §48.3 的字段/承载差异不是单纯未命中源码；但历史行并非当前 HEAD 的全矩阵，也不是证明五个字段都须原样新增。** 继续按既有 Interaction、有效结果槽、真实动作回执、ProviderRun/AgentStep 及 source binding 核等价表达；域③/④/⑤/⑥ 分别核来源、产物、事务、恢复和回放。历史通过范围保留，未执行重复提交、故障注入、当前原生场景；不以这些缺字段断言幂等已经失效。

### 49.5 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-intent-02-20261127/`：baseline-head.txt d477ee5a1d18c05cdbf16786b558aedc8df5d94c1078bc0a7a77dad71366f6f3；plan-contract-probe-v2.exs 59eba9a6d1f1d2c6387684ca34eec1bd70e0936450d30fe135caca52d10a3d14；plan-contract-probe-v2.log 60abbffa8f9afb0ef1e7e53cfa1bfec4177754b6921710455be2e325706d08df；plan-contract-results.json 78e17ab93c05065ce87284ca364bdbfd7e1807e562d9633c1a03f59cbb3f0c48；f2-historical-receipts.json 0ca081d6f269a854a67196bb74f485f01bc104e456f86d25fbeed128742d16ea（含原 DB、summary SHA256）。v1 对照缺已完成使命前置引发 author_input_unavailable，原失败保留；v2 Elixir 探针成功，第一次后处理误从日志中的花括号解析 JSON 失败，后续从实际 JSON 根解析成功，不重跑换取结果。历史 DB 首次 mode=ro 读取未取得完整结果，改为无 WAL 的 immutable 只读后获得有效证据。无产品/现有测试源码变化，未调用真实 Provider、未执行真实工具、全量测试或 Tauri 验收。

**接续裁决**：域②先将已核 JP03/05/07 证据及 JP06 原任务归属冻结，剩余 JP02/04/08、CT27 和 F2 当前持久化/回放等跨域证明继续按实际消费者承接；下一重点进入域③模型交互与响应（请求 IR → provider 映射 → native tools/响应归一与协议/语义校验 → 有效回执），同时执行 §43 的全量设计相关性和反向生产者/消费者清点。领域转换不代签域①②或 CP0/CP1，当前 R08 doing / NOT PASS、历史9/12不变，不先局部修复。

## 50. 域③首轮：三 wire 的原始调用完整性、终结事实、用量与全量来源路由（2026-11-27）

基线 `0810545c7e2f3a7e89bf2526f2aeb232c34c2ff5`，研发分支初始 clean。依据 Frozen VS-00L §2 I-ART-5/8/11、§5/6/19.3、UA-01 §2.2.3、已批准 VS-00M R07 §6.3 及 §6.1 流式/用量要求，保留 B91 真实资源准入和 B71/B82/B83 的证据边界。上层工具整组校验的独立判据必须包含 wire 原有全部调用，不以归一化后集合证明原集合完整。

### 50.1 初步义务路由

| 定位 | 义务 | 本轮证据与处置 |
|---|---|---|
| IR01 | 唯一 RequestIR、真实当前会话/角色与工具目录，三 wire 请求无损/显式有限模式 | 部分；沿 §44–49 已核事实与现 Projection/Gateway，跨轮/私有推理/有限模式及所有实际消费者待核。 |
| IR02 | 传输正常终结、响应完成资格、业务接受分别表达 | 三 wire 缺终结对照拒收；真实长度停止/不完整类型在 Result/Output 中未保留，见 §50.3。 |
| IR03 | 所有原始工具调用保真进入整组校验，非法不得静默删除 | **确定性接收反例**，见 §50.2。 |
| IR04 | 参数原字节、结构解析、真实 call_id 及纠错回执闭合 | 部分；现 raw_arguments、RequestIR/Codec、NativeToolExchange/JudgmentProtocol 与三 projector 的原链存在，需核非法参数、重复身份、不可表达形态的真实后果。IR03 必须先保证校验主体完整。 |
| IR05 | 叙事来源同一有效 response、作者可见通道唯一，失败不混绑 | 部分；R06 已有实证及 §48 JP02；需核其他模型出口/无工具回复、provider 私有 reasoning 与 replay。 |
| IR06 | 实际 usage 与未知、估计、预算分离 | 已证成功路径缺字段填0，§50.4；先裁决后续合同与旧默认。 |
| IR07 | 七字段结果 envelope、retryable/预算当时事实、partial 不冒充完整 | 部分；R07 与 B91 前向预算更替、§47 observation 资格反例保留；三 wire 全 producer/consumer、恢复及失败回执仍待核。 |
| IR08 | 取消、流终态、重发与真实物理执行身份 | 原 B91、B71 R2/VS-00L §19.3 已有专项实现/证据，本轮仅验证缺终结失败，不代签真实网络取消或运行准入。 |

上述 8 个定位不是域③设计义务全集。继续按 §43 的独立生产者/消费者清点收敛；域①②未闭合项不因进入新域自动通过。

### 50.2 IR03：原始多工具响应被归一化为合法单调用或纯文本

独立 probe v3 经真实 OpenAI Chat/Responses 与 Anthropic adapter 的 SSE 解析和 AdapterExecution 终态物化，使用现 `Result.with_execution/2` 绑定原 ProviderRun/ProviderOutput（与 Gateway.complete / Execution 相同），再经真实 `JudgmentProtocol.request_judgment/3`。注入 eventsource 函数，原帧为人工构造；无网络/DB/工具执行/Tauri，无真实模型。有效原始工具为 report_capability_gap，附同次原生 content；坏工具分别使用有 id 但无 name 的 Chat/Anthropic tool block、具有 item id 但缺 call_id 的 Responses function_call。预期按 UA-01 整组校验、VS-00L 无损或拒收：正常单工具接受；多工具或坏工具不得删除后接受。

| wire | 输入工具数/形态 | Adapter 实际结果 | Judgment 实际 |
|---|---|---|---|
| Chat | 1 合法 | ok，1 call | capability_gap，接受 |
| Chat | 1 合法 + 1 无 name | ok，1 call | **capability_gap，接受** |
| Chat | 1 无 name | ok，0 call | **reply，接受** |
| Anthropic | 1 合法 | ok，1 call | capability_gap，接受 |
| Anthropic | 1 合法 + 1 无 name | ok，1 call | **capability_gap，接受** |
| Anthropic | 1 无 name | ok，0 call | **reply，接受** |
| Responses | 1 合法 | ok，1 call | capability_gap，接受 |
| Responses | 1 合法 + 1 无 call_id | ok，1 call | **capability_gap，接受** |
| Responses | 1 无 call_id | ok，0 call | **reply，接受** |

上述均一次实际注入交换；成功 ProviderOutput 的 tool_calls 也来自已经归一的 Result（`AdapterExecution.output_content/1`）。根因：ChatDecoder.tool_call_payload 对无 name 返回 nil 后过滤；AnthropicDecoder.tool_call_payload 对无 name 返回 []；ResponsesWire.function_call_item 对无 call_id 返回 []。三者的删除均发生在 JudgmentProtocol 的完整组合/同源验证之前。AgentNarrativeSource.verify_tool_call 看到的原 ProviderOutput 也已失去坏调用，不能逆向恢复原 wire 集合。三类协议的六个反例为同一责任类别，不当作六个独立模块重构。

**裁决：已证原始调用完整性及实际判断接收合同缺口。** 不是通过追加下游 prompt/关键词或再次验证已归一合法子集来补洞。CP2 由既有三 decoder/ResponsesWire、Provider.Result/Output 和实际错误/拒收 owner 统一核定最小表示、原始 malformed facts 保留及拒收路径，复用 NativeToolExchange/RequestIR，不能为不可表示 call_id 造合法工具或伪造普通 reply；不得新增第二 response 模型/执行路径。现有 raw_arguments 字节仍保留的正确范围不退化；本 probe 未派发合法工具，更未发生实际 canon 写入。非流式抽取器、缺参数/重复 index、孤立 delta、终结后追加、实际错误回执/replay 暂未证明，后续按真实调用入口核。

### 50.3 IR02：三 wire 终结类型与结果完成资格

VS-00L §19.3 明确 [DONE]/message_stop/response.completed 或 incomplete 分别确认三 wire 传输终结；完整终结不是业务完成。既有 `ResponsesStreamTest` 明确 incomplete 应保留真实正文而不误判为传输失败。基础 Provider 抽象 §7.1–7.3 历史最小结果约定包含 finish_reason、PARTIAL/LENGTH/CONTENT_FILTERED 等；须依后续 VS-00L 与 R00 审核确定现役表达方式，不恢复旧整份 ProviderResult 合同。

- 缺完整终结的三类受控反例：Chat 无 DONE、Anthropic 无 message_stop、Responses 无 completed/incomplete，均 adapter error 且 Judgment 拒收，证明 §19.3 这三种终结必要条件的局部接线；每案注入的非 runtime-owned 交换调用2次，不能据此证明真实 B91 根准入、重发和取消语义。
- 分别将正常 Chat 末帧 finish_reason 改 length、Anthropic message_delta.stop_reason 改 max_tokens、Responses terminal 改 response.incomplete 且附真实 incomplete_details.reason=max_output_tokens。其他正文、完整合法工具参数与计量保持不变。三类均 adapter ok、相同归一内容/调用、Judgment capability_gap 接受，Result 字段及 Output.content 未提供实际终结类型。当前 Chat/Anthropic decoder 不消费相应原因，ResponsesDecoder 将 completed/incomplete 置同一 terminal?；SSEStream.Result 的 success_result 与 AdapterExecution.output_content 未透传该事实。
- **裁决：已证不同原生完成原因在现役结构事实中不可区分，上层不能据此核定输出完整资格。** 不把正常终结的不完整响应等同于网络断流；不未经裁决强制所有 length/incomplete 零产出，可能有可读的部分正文/完整单项。当前探针完整工具参数与缺口说明获得接受，不证明该具体缺口说明语义有误；需要 CP2 明确何时可供部分材料、何时禁止业务接收，保留原生终结/原因而非靠内容猜截断。核当前非流式 owner、真实生成/质量/候选、UI/trace/预算消费，原 B71 传输终止局部 PASS 不撤回。

### 50.4 IR06：成功路径的未知 usage 与显式零

VS-00M §6.1 禁止缺用量伪填实测0；VS-00L §19.3 取消/失败修订明确 missing=nil，但原文同时保留成功路径默认0。现 Usage.from_openai_response/from_anthropic_response 与 ResponsesWire.usage 的默认0，SSEStream.Result.usage_from_stream 缺 usage map 时直接 Usage.new(0,0,... )；既有 stream_tool_calls_test 甚至明确断言缺 usage 为0。

独立 probe 三 wire 正常响应：Chat 无 usage 帧 → (input=0,output=0)；Chat 明确供应商报告 (0,0) → 同结果；Anthropic 仅 message_start.input_tokens=4 且终态无 output_tokens → (4,0)；Responses completed 无 usage → (0,0)。三个缺字段场景均正常 reply，真实 usage 完整的三个正对照均 (4,3)。

**裁决：成功计量表达实际丢失「未知与已报告0」区分，现有成功默认与上层新目标存在设计冲突，不能用绿测试自证。** 不擅自修改历史统计，不从用量反推是否收费或是否派发。CP2 以现 Usage/ProviderOutput/ProviderFactProjection 为原责任核合同 precedence、真实消费、聚合与 UI/日志展示，B83 include_usage 供应商矩阵仍独立，不新建计费账本。

### 50.5 全设计来源清单路由（非语义验收）

复核 §43 `design-inventory.json` 的254个 Git-tracked design/product 文档路径、标题/职责分组，逐个重算 SHA256 与原基线一致（无变更/缺失），生成 `design-source-routing.json`：每个原 inventory_index/path/hash 有唯一 primary_route、跨域 review_domains、路由理由、原候选附件标志、clause_review_status=routing_only_not_signed。范围涵盖架构愿景12、导航22、验收质量28、意图规划13、执行运行27、上下文来源47、模型交互17、候选采纳12、作者界面回放21、候选附件26、历史诊断17、技术选型12，总数254；原27份候选附件含作为导航索引路由的 schemas/model-interaction/README。不存在漏路由路径，不以关键词筛选命中或标题判定有效条款/排除相关性。

下一层必须以这些原路径逐个查有效版本/条款、父级裁决、实际 producer/consumer、独立证据、处置结果；27份候选/历史附件不独立授权，仍核已批准父文与实际源镜像关系。所有254份目前只完成文件级职责路由及字节对账，**未完成逐份条款级语义审核，不将254当设计义务分母，也不把12类当成新增任务**。后续把实际 reviewed/partial/superseded/not_applicable 与理由写入原审计，不仅罗列局部缺陷。

### 50.6 证据、限制与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-response-01-20261127/`：baseline-head.txt SHA256 0435844660cb498ce0473eda812b04dd60a51149ec3525b232042800c7ad7d51；stream-response-probe-v3.exs a0cc48105d2f7e9853ce98288c9e4762494a04f3eb0a2b70f4b230deb5388b37；对应 log cb7dd31f66256ea2a37ea8da9806bea5f3ab45301688369bb4d82b96ad9bb6ed；stream-response-results.json 50b8ade4c8d9252190d04ffc7fb845ed6dc764bc8d45676297656ed7aa1a2d73（19 个独立输入的真实 adapter/判断结果）；design-source-routing.json c2d880559e11bf184c4d158ee2f762e4eb878e67f7635dd56f06bf3ffe0b9595。v1 未加载已有测试 helper，v2 未按 Gateway 的真实契约绑定执行结果导致来源失败，均保留原件且不作为产品反例；v3 使用同一 Result.with_execution 取得有效结果。v3 进程成功后后处理初次未处理终端 Unicode 转义及尾部 warning，重新从原日志根解析，不重跑更换结果。全文件路由初次未兼容 JSON inventory 缺 headings，已纠正；没有排除任何路径。受控 probe 无外部 provider、真实 HTTP/作者数据/业务执行；不冒充完整工程门禁或真实页面验收。

**接续裁决**：R08 doing / NOT PASS，历史9/12签收不变，CP0/CP1未签。IR03 确定性接收缺口、IR02 终结原因表示差异、IR06 成功用量未知合同冲突进入原 owner 的 CP2 设计对账，先不修应用。下一重点 IR04/05/07（原始参数、身份、三 wire 原生回执、来源、各真实响应出口），同步逐份有效条款核定及全量反向入口；B71/B82/B83/B91 等已有任务不整体并入 R08，原错误作品三轮仍排除。

## 51. 域③续审：质量评审接收、原始参数与三 wire 回执、全部响应家族路由（2026-11-27）

基线 `c4ac4d3162c284e001d951a5029c46aac87cf845`，研发分支初始 clean。沿 §50 IR04/05/07 与域④ QualityFinding/修订跨域责任。判据先取 VS-00L §16.9/I-ART-5/8/11、VS-00M §6/6.3/6.4、ADR-0020 I3/I5、VS-00E §7–8、质量门 §quality_finding 冻结字段（source_ref 指向实际 source_type 对象，原句和位置供作者裁决/修订）。已批准的原生 ID 可选与 canonical 重映射不当作缺陷；不恢复旧协议，不改产品。

### 51.1 质量评审：现役 schema 与真实证据来源不一致

现 `ProseQualityEvaluator.quality_findings_tool/0` 声明根对象及 evidence_spans 每项 additionalProperties=false；finding 对象开放附加字段，以供现 optional domain fields。与 CreativeProvider.Real 不同，实际 `parse_native_result` 先抽取 arguments.findings，再 JSON encode→repair/extract/decode，用自己的 valid_finding?/valid_evidence_spans? 校验子集，不消费实际已供应工具 schema。真实 `ProseQualityService.decorate` 用 Map.put_new 补 source_ref/source_turn_ref/source_type，因而不会覆盖模型已有同名字段。Domain QualityFinding.new 接受该字段与未核原句的证据。实际生产 TurnExecutionService.semantic_opts_from_provider_execution 连接这两个 owner，append_quality_validation 依据 service.review_status=completed 闭合 passed；本 probe 不调用该私有完成函数，不宣称已经写入实际结果事务。

独立受控 probe 固定正文“他走进房间。”、真实评审任务来源 prose:actual/turn:actual，合法原句、位置与相同 gate/validator/intent；经 OpenAI Chat 实际 SSE adapter / AdapterExecution / Result.with_execution，再进实际 evaluator 和 service（注入 eventsource 与 semantic_fn，同生产职责，未联网、未启动 AgentRun/DB）：

| 变化 | 现实际 schema | evaluator / service | 事实 |
|---|---|---|---|
| 合法 finding | valid | ok/completed | source=prose:actual、原句/句1保持 |
| 合法空 findings | valid | ok/completed | 无 finding、proceed |
| 根增加 undeclared_root | invalid | **ok/completed** | 根多余字段被抽取丢弃后通过 |
| evidence span 增 undeclared_span | invalid | **ok/completed** | 非法键进入 finding |
| 原生 content 非空 + 同工具 | valid（只校参数） | ok/completed | content 未作为质量 finding 的正文使用；额外通道裁决需核角色实际契约 |
| 模型附加 source_ref=prose:other/source_turn_ref=turn:other | valid | **ok/completed** | 两个伪源字段原样进入 service 输出，未绑定实际 prose:actual/turn:actual |
| evidence_spans 改成不存在的原句及第99句 | valid | **ok/completed** | 伪证据仍成为 finding，policy=adoption_review |
| 删除必填 evidence_spans | invalid | error/unavailable | 两次注入调用后诚实未完成，policy=quality_review_unavailable |

前7案均只调用一次。独立预期分别为结构闭合、模型可判断文学问题但实际正文身份/原句位置必须由应用约束；不存在的原句与句99均不属于本次单句材料，不需模型语义评分。模型可以报告未知类别（§27.7 已有作者可见通用标签裁决），不能据此强制 quality_gate_ref 枚举或误报其为缺口。额外 content 只证现接收策略，尚不将 writer 的 nil/empty 专属约束强行推广 evaluator。

**裁决**：IR04 共享 schema 接收一致性和 IR05 质量发现来源/证据资格已证缺口，同原 P1/VS-00E/ADR-0020 owner 与 B87 R08 接收职责对账；§50 IR03 是传输上游独立缺口，不能代替此处角色接收修正。CP2 优先复用现 ToolArgumentSchema、现 QualityEvaluationRequest 和 ProseQualityService/QualityFinding 原 owner，区分领域允许扩展字段与应用权威字段、精确原文定位/真实来源、文学评价和严重级别。核已存在原句/偏移量辅助能力、场级归因与修订范围消费者，不新建第二质量裁判器、字符串文学评分或 finding 表，不要求模型猜内部身份；不得以“原句语义相近”替代真实原文。局部 service 反例不等同于已执行错误修订/采纳，实际 UI/持久结果/作者动作的跨域后果后核。

### 51.2 IR04/07：canonical 调用身份与原生回执独立正反证

纯 probe v2 直接经 `RequestIR.append_assistant_result`、`append_validation_result`、`NativeToolExchange.reject_response` 及三个真实 `Projection.project`。第一次原生 id=original-call，第二次响应含重复 original-call 和一个无原生 id 的调用。结果：

- 原调用 canonical=original-call，第二次重复=original-call:2（provider_call_id=original-call），无原生 id=call_read_character（provider_call_id 显式 nil）；保留同次响应顺序与原始参数 `{ "query": "Harbor" }`。每个 canonical id 有各自 failed validation，首回执保留 retryable=true、当时 exchange limit=3/count=1，末两条 retryable=false 且无预算快照保持 null。RequestIR.validate=:ok、pending_call_ids={:ok, []}，三 wire 均成功投影。
- 另造已明确拒收的 malformed raw `{"query":}`：Chat/Responses 可原字节表达其失败历史，Anthropic 明确 error=unrepresentable_tool_arguments(original-call)，不以空对象伪装同一请求。与现 Frozen §6.4 无损/拒绝及既有投影用例一致。未启动实际后续 Provider 交换；不代签 runtime 准入、费用/是否真的可重试。
- 此处为 canonical/投影局部实证，不是上一轮 IR03 缺 name/call_id 的原 wire 接收反例。现役 provider-neutral 缺 id 允许 canonical 内部寻址；具体 wire 的必填字段由 adapter 负责，§50 已证 malformed Responses function_call 被删除而非明确拒收。不能把两种身份语义混用，也不为历史 raw wire 补造原 id。

### 51.3 IR05：同源参数校验与原始参数的一致性

AgentNarrativeSource.verify_tool_call/2 现由 JudgmentProtocol、AgenticPlanDraftPlanner、ChapterMissionService 消费。以相同 ProviderOutput 原调用 id/name/content、原 raw `{ "query": "Harbor" }`，单独改传入调用的 raw_arguments 而不改解析后的 arguments：

| 接收调用变化 | verify_tool_call |
|---|---|
| 原样 | :ok |
| 仅改变 raw JSON 空白 | :ok |
| raw 改为 Other、解析 arguments 仍 Harbor | **:ok** |
| 解析 arguments 改为 Other | error tool_call_not_bound_to_provider_output |

现函数只比较解码后的传入 arguments 与从原 ProviderOutput.raw_arguments 解析的对象，不比对传入 raw 字节或 raw 与传入 arguments 的一致性。纯校验入口确实不能证明传入 raw 未改；单纯 JSON 空白改变可在语义等价层允许，但 canonical 审计的原 raw 仍须保真，不能用语义相等冒充原件相等。**裁决：来源边界仅有结构等价验证，原始参数保真验证部分缺证；矛盾 raw 的独立反例成立，但本 probe 人工注入该矛盾，未证正常 adapter/恢复链实际制造此形态。** CP2 核原调用与 canonical 的同一权威、Codec 恢复及实际三 wire/验收证据；不另建哈希事实源或给每层重复验证。

### 51.4 全部现役响应家族的反向入口路由

在 §43 已核9个模型调用家族基础上，重新用生产代码调用点搜索 `NativeToolExchange.run/reject_response`、JudgmentProtocol、Execution.result_fn/execute/complete；结合已读的实际调用及 parse 函数，按真实角色职责逐家归位。不以同一 Exchange.run 入口推断内层 schema 或事实来源也统一。

| 家族 | 当前接收 owner / 输出模式 | 义务/现有证据处置 |
|---|---|---|
| 初始判断/续行 | JudgmentProtocol、JudgmentToolContract、AgentNarrativeSource；单调用 auto/分支原生正文 | §50 IR03 与 §51.3；R06/R07 局部已验，实际多调用/错目标/回执仍需贯通 |
| 起草/修订计划（含内联） | AgenticPlanDraftPlanner/AgentPlanToolContract；NativeToolExchange 或 Judgment 内联 | §48 T3′、§49 坐标/身份、§51.3，原任务承接 |
| 正文/角色/演化/大纲/设定候选 | CreativeProvider.Real → shared schema/ToolOutputContract / 应用 validator；submit_tentative_artifact | §43/46 产物、来源、适用字段反例；原始 content 空、refs、item/companion 边界由现 owner 按任务核；下一域④ |
| 质量评审 | ProseQualityEvaluator → ProseQualityService / policy；report_quality_findings | §51.1 schema、来源、原句缺口；域④实际 finding/修订消费与 ADR-0020 保持独立 |
| 章节/规划使命 | ChapterMissionService → ChapterMission.bind；NativeToolExchange、AgentNarrativeSource | §39/40/44/46 目标与材料证据；现 source 同源/章节身份、material label failure 闭合；待核完整角色/后态，不再建使命 parser |
| 独立章节摘要 | ChapterSummaryGenerator → Domain.ChapterSummary；四栏纯文本 | R08 四栏原设计/历史反例已迁移，§46 版本与来源缺口；现 handle_completion 只匹配 content，未显式核意外 tool_calls，源码候选待独立实证 |
| 事实盘点 | FactInventoryService → FactInventoryRequest/parse_proposal/validate_and_group；JSON 文本，显式禁止工具 | §43/46 已证非法角色/重复 ID/外壳/未接通家族，NativeToolExchange.reject_response 复用部分；VS-00G 原责任保持 |
| 工具结果叙述 | Planner.narrate_tool_result → TurnExecutionService；纯文本/系统降级 | §46 既证 output_contract/trim 差异；现匹配 content、不核意外工具/完整来源，真实页面触发及系统/模型区分待证 |
| 讨论 checkpoint 摘要 | TranscriptCompactionSummary.discussion / DiscussionSummary；Execution.execute 独立持久维护 | 源码明确要求 completed ProviderRun、status ok、同 pcall/prun、原 text、无工具；§45/47/R03 连续性与真实内容缺证保留，不将结构通过当文学履约 |
| 非模型对账 | LedgerMaintenance / ledger reconcile | 原 deterministic owner，非第10个 LLM 出口，不补模型请求 |

上述为响应家族级反向定位，不是每个 adapter/调用分支的全条款验收或所有生产候选文件已核。剩余设计路由（§50.5）和 §43 AST/lexical union 逐路径裁决必须继续；保留原9个家族分母，不把多 profile 合并抹去具体差异。

### 51.5 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-response-02-20261127/`：baseline-head.txt SHA256 695538d73dde93016b39937e24169512ebfa933d7db7d9e5f4265e5d75a36803；quality-contract-probe.exs 3ecd6f1f19db9ac1eade331f3408448efc5317fa1b5ff7a857ac4055f85488bd；.log 6293bef20c33b38cd9e7a7e88b095ca3804a1acac1ad32008426dfe4f658f808；quality-contract-results.json 64f54824b01a15f8c6075b2675fbd989c55a76853af0533d8d15d0abb019b680；ir-receipt-source-probe-v2.exs 124d9d933dffee5a92a5c5d3c0f6a2259eee90fc127fbd92ed738c69c2100a04；.log edc7d44ef62ecbe394a3cf4c5d52feeeb1a8565e1ffca2b23df054048b5167d0；ir-receipt-source-results-v2.json c7e31dfdd38d0f5168e59a8ec07511f0f2f47a2c4883d5ca46cbcd32e2998a77。首版 IR probe 错读归一后 id 的 string/atom 键，导致人为构造 nil 主体回执，原件保留不采信该 invalid_validation_result_block；v2 按真实字段纠正后取得有效闭合结果。两个有效 probe 用 `MIX_ENV=test mix run --no-start`，未联网、未改应用或既有测试、未运行全套工程/真实 UI 验收。

**接续裁决**：域③首批 IR03/04/05/06 缺口与 IR07 局部正反证已落记录；余下实际响应出口和 replay/身份/预算消费按跨域继续。下一重点域④候选产物与采纳，以现 VS-02A/VS-04/ADR-0010/0019/0020/0029 和真实 assembler→pending→作者选择→采纳事务为纵切，复用 §43/46/49/51 已有反例、不重复设任务。优先核原稿身份/版本、候选内容与角色字段、实际审批效果、已证质量来源向修订的消费；同步逐份有效条款和反向生产入口裁决。R08 doing / NOT PASS、CP0/CP1 未签，历史9/12不变，CP2前不修实现；不把 B89/B90/B91 整体加入前置。

## 52. 域④首轮：候选采纳入口等价性与质量修订选择（2026-11-27）

基线 `37e3a574377e68a5861aeeb74b9015a57651f396`，研发分支初始 clean。依据 VS-02A §2–4/VS-04 §4/ADR-0010/0019、ADR-0020 与 VS-00E §7–8、P1 2026-07-24 选择身份裁决、VS-00M §6.2/6.3、B47 CP1/2、ADR-0029。以作者可观察的实际写入效果、来源与授权为独立判据，不用已有 action 名或测试成功证明正确。保留 §43/46/49/51 的现有反例与已批准 scoped/非 scoped 边界，B89/B90/B91 不整体并入 R08。

### 52.1 义务与实际消费者定位（首轮，不是完整分母）

| 编号 | 义务与独立判据 | 实际定位及处置 |
|---|---|---|
| CA01 | 候选正文、说明、类型、item/companion 适用性及原始字节一致；模型输出不等于正式事实 | CreativeProvider.Real/ToolOutputContract/ArtifactAssembler/TentativeArtifactSet；§43 N4、format、世界/角色形状反例保留，§51 质量结果不代替候选校验。后续核角色单元及 assembler→repo 的组合语义。 |
| CA02 | 主体/伴生/逐替代项与整体正文采纳单元的身份保持；真实 pending 可回读 | AvailableActionBuilder.artifact_actions 通过 adoptable_units 生成 accept/discard/edit（format plan 不给 edit）；WorkSessionRepo 从 Interaction 的 pending/resolved 投影恢复。现有正证与 §43 多 item 合同差异并存，未核完全部角色。 |
| CA03 | 作者选中质量 finding 的稳定身份、实际原稿及修订范围精确对应；validator 不是 finding ID | **现役动作校验、prepare/plan 反例** §52.2，归原 P1/VS-00E 与 R08 对账。 |
| CA04 | 相同写入对象和效果，不因 accept 与 edit_then_accept 入口不同而降低覆盖确认、freshness 或权限 | **真实隔离 DB 覆盖确认旁路反例** §52.3，R08 CP2/既有 B47/VS-04 当前基础机制共同裁决；不实现 B89 新模式。 |
| CA05 | scoped 修订基线完整、授权区间、版本/hash，原子应用/未选字节不变；格式只变合法 CR/LF | VS-00M §6.2、LocalizedRevision、AdoptionWorkflow.validate_b28_contract、AdoptionRepository Ecto.Multi、ProseFormatting；既有 B28/B36/B47/R05 正反证保留，尚未复核全实际调用者，不借 CA04 非 scoped 反例推断 scoped 事务校验也失效。 |
| CA06 | author edit 只改合法正文；原模型/作者编辑/正式作品分别保真，原稿保留 | §52.3 确认编辑正文原字节实际落库、原正式稿保留为 SUPERSEDED；发现 original_content 在 item-only 普通候选回退成标题，现语义/消费者缺口需核。不误称原模型 item 已删。 |
| CA07 | 采纳事务与可恢复真实回执/trace/replay 一致，失败零写入或诚实保留已提交效果，重复不二次写入 | Repository Ecto.Multi 实际写入；Channel 外部回执/Interaction/trace 保存边界源码待核，见 §52.4；不能据源码顺序直接断言已发生重复采纳。 |
| CA08 | 质量发现只读、修订 sibling、不自动采纳，scope 内外真实文本与选择一致 | §51 来源/原句缺口与 §52.2 选择扩张；现 ADR-0020/P1 正证保留，实际 Writer/quality→pending→revision source 回查与采纳事务仍待核。 |

### 52.2 CA03：质量 finding 选择不具备精确集合资格

P1 2026-07-24 已冻结 quality_finding_id 是动作选择和 provenance 稳定标识，validator 只表示规则类型，不能替代 finding id。VS-00E §8 按作者所选 finding 的最高 revision_scope 确定修订范围。现 TurnExecutionService.maybe_add_revise_action 生成真实动作与 quality_finding_refs，frontend WorkspaceChat/UICards 消费；ActionValidator.validate 只核 action/source/target/其他字段/幂等/可用，不核该 payload 的 finding 选集；ProseRevisionService.selected_findings 用 finding_ref 或 validator 匹配，未知 ID 被过滤，prepare_revision 不核选集为空、重复或与原动作 offered refs 一致。

probe v2 使用合成普通 pending 正文（不是 scoped 章修订），两条同 validator 的 finding-a(local) 和 finding-b(chapter)，真实 ActionValidator.validate、prepare_revision、plan_revision/Orchestrator。两者均为真实可调用入口，未执行 Writer/实际 run/DB：

| 请求/事实变化 | 实际选集 | action/prepare/plan |
|---|---|---|
| finding-a | a(local) | 均通过，正对照 |
| finding-a、finding-b | a(local)、b(chapter) | 均通过，正对照 |
| 不存在 ID | [] | **均通过** |
| a + 不存在 ID | a | **均通过，静默缩小** |
| validator.character_agency | a(local)、b(chapter) | **均通过，类型代替身份并扩大选集** |
| a 重复两次 | a | 均通过，重复输入静默归并 |
| 显式 [] | a、b | 均通过；现代码约定未选择/空=全部，是否适用于显式空需对账前端实际意图，不直接判错 |
| 两条真实发现被赋相同 finding-a ID | a(local)、a(chapter) | **均通过，作者选择不再唯一** |
| 当前动作只提供 a，提交同回合存在但未提供的 b | b(chapter) | **均通过，offered 范围未约束** |

裁决：不准确的选集真实通过动作校验/准备/裁决入口，且源码后续 revision_scope 取已选 findings 最大范围，可能扩大修订至整章；probe 未调用 Writer，不声称已生成或采纳错误修订稿。复用现 ActionValidator、现质量 finding 身份、真实动作 offered refs 和 ProseRevisionService，不新建身份表/选择服务、不恢复 validator 兼容；CP2 明确缺省“全部”与显式空语义，拒绝错误集合而非过滤后成功。与 §51.1 假证据/错误来源应按同一纵切核实际原稿、finding 与 action 的绑定；不另建 scoped quality 入口（VS-00M §6.2 明确未开放）。保留既有 UA01 quality revision action anchoring 的历史 PASS，不等同于选集语义已验。

### 52.3 CA04/06：普通保存与编辑后保存对同一覆盖效果的授权不一致

VS-04 §4/ADR-0010 的覆盖确认与 B47 每次采纳重新 gate 均按真实目标/效果定义，不是按按钮定义。真实 `AvailableActionBuilder.artifact_actions/1` 对普通 prose_fragment 单元提供 accept/discard/edit_then_accept；WorkspaceChannel.handle_author_action 对两入口先执行同一 ActionValidator，并传 work/session/原 source/合法动作，分别进入 AdoptionWorkflow.handle_adopt 与 handle_modify_draft。生产调用明确存在；probe 直接构造合成 pending 及 offered action 形状，不宣称已通过完整实际 assembler/UI 生成动作。

隔离 probe v3 使用明确 `NOVEL_TEST_DB_DIR` 与独立 partition；在启动 Repo 前断言实际配置 DB 路径恰为本证据目录/isolated-db 内新文件。只启动 novel_persistence、执行现 migrations；建立真实 work/volume/chapter/scene、既有 ACCEPTED Draft rev1、ACTIVE session、真实持久 pending Interaction（普通 prose_fragment、authoring_intent=rewrite、确切 chapter_ref）。两动作均经 ActionValidator 且 WorkSessionService.pending_artifact_available? 为 true。真实 overwrite_reader 对同 ref 返回 true，普通 accept 使用实际 AdoptionRepository.persist、overwrite_reader 和 canon_snapshot，summary_maintainer=nil（不触发维护模型）；edit 使用实际相同 writer、相同未确认候选。无额外确认动作或 confirmation_satisfied，原稿/候选/作者编辑均为合成，非作者数据。

| 实际事实 | 初始 | accept 后 | edit_then_accept 后 |
|---|---|---|---|
| 返回 status | — | needs_confirmation | **accepted** |
| decision/reason | — | require_confirmation / overwrite_existing_canon, confirmation_required | adopt_tentative / candidate_adopted_as_tentative, provenance_verified |
| work mutation 数 | 0 | 0 | **1（APPLIED/adopt_artifact）** |
| 原 draft | ACCEPTED rev1 | 原样 ACCEPTED rev1 | **SUPERSEDED rev2**（原正文原字节保留） |
| 新 draft | 无 | 无 | **ACCEPTED rev4** |
| 当前阅读内容 | 原文 | 原文 | **编辑稿**（首尾空格/换行原样） |

实际 source identity：work 998e41ff-1b9d-4aaa-a839-2dac7a6d85a1、session c503a106-c744-428a-b3be-a313cd199bd0、chapter 9152d168-9933-4567-b4c0-21417d8114fe；原 draft ecb8607e-3c1e-45db-9191-33f058a3a30d，新增 b61b46fe-2a6d-46af-85f0-761aeb70fbec；mutation 92eaff62-6b52-4dab-8d8f-ee19fd8d56c3。数据库实际 readback 与 probe 一致；保留已提交隔离结果，不对真实作者库做任何操作。此反例是实际写入效果，不是仅 writer stub 被调用。

根因：handle_adopt 经 adoption_decision_opts 供应真实 overwrite、adopted_revision、重复角色、meta_leak、previous_behavior，再供应 validate_b28_contract 和 canon_freshness_verdict；handle_modify_draft_with_artifact 的 AdoptionBoundary.evaluate 只供应 work_context + confirmation_satisfied + meta_leak_hits，缺相同效果所需的真实事实，persist_adoption 仍复用部分契约/事务 gate，却无法补回未履行的覆盖确认。probe 证明普通正文 rewrite 的确认旁路；其他角色冲突/freshness 分支是源码定位的潜在影响，未据此报告 scoped 事务已失效。用户确实发起 edit_then_accept，但现合同仍要求独立覆盖确认，不能把编辑本身当成已满足覆盖确认。

额外事实：edit 返回 resolved payload 的原 items.body 仍是“候选改写。”，content 是作者编辑原字节，original_content 回退为标题 “Audit chapter”（实际候选未提供平串 content）。edit_flat_artifact 通过 params.content/payload.content/summary 生成此字段，真实 Channel 仅传 edited_items/edited_content，未见其他现役 original_content 消费者。它没有准确表达原正文；不是证明原模型正文已丢失，原 pending 与 items 保留。CP2 核该无消费者字段应退役还是确有业务来源表达；不可再造正文镜像来修字段。

**裁决：CA04 为高优先级已证实际应用及持久化反例。** 依据现有 VS-04/ADR-0010/B47/R08，后续统一相同采纳效果的事实准备、同一 AdoptionBoundary 和确认/再次 gate 路径，保持 edit 后完整正文和 scoped items 原形状、来源/版本与恢复；不引入新 authorization mode、不新增 parallel gate/新采纳服务、不为兼容旧动作放宽。不擅自启动 B89 或修改应用。后续必要负例包括同对象普通保存/编辑后保存、已确认重入、作者取消、重复角色、stale/跨版本、事务失败与恢复，使用原任务及现真实页面场景取证。

### 52.4 CA07：采纳写入与交付回执的故障窗口（静态未证）

现 Repository.persist_transaction 的 Ecto.Multi 将 mutation、memory、supersede、character、work_planning、reading_projection、chapter_structure、information_ledger 在同一事务内提交；§52.3 已实际观察普通正文写入效果。不能据此推断作者动作回执/Interaction/DecisionTrace 同一提交：实际 WorkspaceChannel.finish_adoption_author_action 在 workflow 返回之后调用 remember_action_result（持久 receipt 失败只记录日志）、notify_active_run、广播 action/turn_result，再 record_action_turn_result（持久失败记录日志）与 record_action_decision_trace。B47 §8.2 明确不伪称独立持久 StateTrace 已实现，§8.3 既有幂等/对象 freshness 证明范围仍保留。这里静态发现事务间窗口，需按真实 mutation、pending/resolved、receipt 与 replay 原责任核并发/断电/错误注入及已提交状态恢复，明确不可重复写入与诚实回执。不仅凭代码顺序断言实际双写或恢复丢失；不立即新增 outbox/事务协调器/第二回执账本。交叉核 F2（§48/49）及域⑤真实持久化执行责任。

### 52.5 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-adoption-01-20261127/`：baseline-head.txt SHA256 3542b02981a45cf3723131d1ea87d72462ca019ed4c21375923cd6186ce4a1c0；finding-selection-probe-v2.exs d0ae2f5cff0f713ac6014c2f80cedd6cae229ef738f8e7dc75b8fde64f6be47e、.log 8e50c33b2b05e01cb21defb80acbee6ac0d0b051c8dd14b5ce0ddfd0e3e9137c、finding-selection-results.json c5ec99fd58bae87a5bf033d29114d9a6393c2fe83511f06b2acfee0e424a090f；edit-adoption-gate-probe-v3.exs 52997a09190e3ea4c805ee479aec357de9a49413e6827b9860d07942e2a847fb、.log ff5a23e707bdecfa490bba5b10b9209d4af0ab8012611883e92a8c3226fad2a8、edit-adoption-gate-results.json b3696f2847a04e6db8510b0d6665316f6f7fd7206d2e7bee67210c43f9e35148。隔离库 v3 原 db/wal/shm 保留；只读 mode=ro 从 WAL 一致快照复制至 isolated-db/edit-gate-03-snapshot.sqlite3（SHA256 014d34f83d2fe16dcd666efc264e7c00d143ca6623ca067f16b5af06b9aef321），immutable 只读复核两 draft、一 APPLIED mutation。probe 首版误调 private revision_scope，v2 改为实际所选 scope 列表，日志解析定位 JSON 根；edit v1 路径断言语法错误未启动 DB，v2 隔离库用错 Mutation 查询字段（只建立夹具，未进行采纳），v3 独立分区纠正为真实 target_scope 后有效。所有原件保留，不将探针失败视为产品反例。无应用源码/既有测试修改、无外部模型、无真实 Tauri 验收/全量门禁。

**接续裁决**：域④已形成 CA03/CA04 确定性反例（CA04 实际隔离持久化），CA06 字节正证及来源待裁决、CA07 故障窗口静态定位；余 CA01/02/05/08 及 CA07 按实际候选角色、逐项/整体采纳与 scope 事务继续，复用旧样本，不重复新任务。随后域⑤核真实执行与运行治理；§50.5 逐设计有效条款与 §43 反向全集仍未闭合，不把本轮首轮义务表当完整分母。R08 doing / NOT PASS、CP0/CP1 未签，历史9/12不变；本轮先不修实现，B89/B90/B91 原任务边界不变。

## 53. 域④续审：采纳提交与回执恢复、角色单元、局部修订证据对账（2026-11-27）

基线 `a5e8e3e0b249358e830d94b6fda1e5fc2ebffe13`，研发分支初始 clean。沿 §52 CA01/02/05/07/08；以 VS-02A §2–4、VS-04 §4、ADR-0010/0019/0020/0029/0032、VS-00M §6.2/6.3、B47 §8/现有幂等合同为判据。§16.10 的 run 动作原子受理不自动扩大为采纳实施规范，原文明确采纳仍归 AdoptionWorkflow；但同一作者采纳动作的真实写入效果、回执、来源和可恢复性不能互相矛盾，不能把同一效果再次执行。未开始 CP2 实施。

### 53.1 CA07：已提交正文而回执与结果均缺失，重复作者动作实际再次写入

§52.4 已定位现役 WorkspaceChannel 的真实顺序：author_action 首先查询 ActionIdempotencyService.lookup，若 miss 则执行现 ActionValidator 与 AdoptionWorkflow；成功返回后 finish_adoption_author_action 才持久记录 receipt、广播、记录 Interaction/trace。receipt 和 Interaction 记录失败分别记日志；持久 pending/read model 从 Interaction 的 pending/resolved 派生。AdoptionRepository.persist_transaction 的 Ecto.Multi 本身已真实原子提交 mutation/业务效果，但不含上述外层事实。

独立隔离 probe：明确新 `NOVEL_TEST_DB_DIR`、独立 partition，启动 Repo 前断言实际 DB 路径及文件不存在；只启动 novel_persistence 与现 migrations。四个独立作品各建一章、已有正式正文、ACTIVE session 和同一追加候选及合法 accept action。开启该隔离进程内的真实 persistence 注入。通过 WorkSessionService.turn_result 从真实 Interaction 读取源结果，经真实 ActionValidator、AdoptionWorkflow.handle_adopt、AdoptionRepository.persist、实际 overwrite_reader/canon_snapshot，首次均完成一次正文追加。维护模型禁用。以是否执行现 ActionIdempotencyService.record 和 MemoryLog.record（真实后续结果）模拟提交后故障边界；重新读持久 source/receipt/pending，不使用原 socket 缓存或内存 ledger，使用同 action/idempotency key，仅改变本次投递 input_id，按现 lookup→validate→workflow 路径重试。

| 首次真实写入后的持久事实 | 当前 receipt lookup / pending | 重试实际结果 | 最终 mutations / drafts / receipts |
|---|---|---|---|
| 业务写入 + receipt + resolved result | duplicate / false | duplicate_receipt，不调用 writer | 1 / 2 / 1 |
| 业务写入；receipt、resolved result 都缺 | miss / true | **accepted；实际再次追加同一候选** | **2 / 3 / 0** |
| 业务写入 + receipt，缺 resolved result | duplicate / true | duplicate_receipt，不再次写入；待采纳状态与已提交回执冲突 | 1 / 2 / 1 |
| 业务写入 + resolved result，缺 receipt | miss / false | workflow 拒绝 pending 已不可用 | 1 / 2 / 0 |

四案首次均只有一条 APPLIED mutation，且正文由“初始正文。”变为“初始正文。”加一次“  唯一一次追加。\n”。两事实均缺失时重试实际留下两条同 artifact/source 的 APPLIED mutation、两个新增场景/稿件与两次正文追加；原先正文未被覆盖。另用 mode=ro 对 WAL 一致备份再 immutable 独立回读，逐 work 确认 mutations/drafts/receipts 数与 probe 一致。receipt_only 仅证持久 pending 仍 true，不冒称已看到页面重复按钮或其他动作再次写入。result_only 的重试拒绝避免重复，但不能把拒绝冒充同一成功回执。该实验不是完整 Channel/native UI/进程强杀/断电试验，人工模拟提交后未执行外层持久步骤；源 offered action 是受控持久夹具，入口、真实 writer/reader、受理 lookup 和第二次物化均为现役实现，不伪装成已运行完整页面链。

**裁决：CA07 从源码风险升级为已证实际重复写入缺口，不能由现已绿的 scoped freshness 或 receipt 去重测试代签。** 追加类效果没有旧覆盖版本变化作为天然重试拒绝条件，且 mutation 表现有 artifact/source 索引不提供此动作唯一提交不变量；现 `direction_mutation_exists?` 属方向采纳特定消费者，不能泛化为所有采纳安全。CP2 从真实采纳效果、现 AuthorActionReceipt、Mutation/StateTrace、现 Interaction 处置与实际事务 owner 对账；优先保证同一次授权对应唯一提交效果及可恢复的真实结果，不通过增加“已写过”猜测、前端禁按钮、第二回执账本或独立幂等服务修补。与 §52 CA04、§48/49 JP07/F2、B47/B43 当前机制及域⑤真实受理/恢复边界统一设计；不擅自吞并 B89/B91。未来必要证明包括普通/编辑/确认/放弃等真实动作、同键同语义/异语义、同对象并发、故障提交边界、重连回放、作者可见状态、跨作品及零重复写入；本轮只证明上述普通 append 四态。

### 53.2 CA01/02/05/08：区分现已具备的机制、原反例与仍待证明的效果

- `TentativeArtifactSet.adoptable_units` 是现采纳单元 owner；`AvailableActionBuilder.artifact_actions` 与 `TurnResultBuilder.unit_pending_entry/unit_payload` 均直接消费。角色主档案/规则/伏笔/style/constraint/缺位字段/伏笔回收类型已按独立候选拆单元；大纲及正文按组合型单元保留原 items。format plan 仅 accept/discard，非 format 支持现编辑动作。保留 §43 实模 N4 两份完整候选被拼接、world_setting 提示不同备选却整集合并、character_evolution 多项取首 subtype 的差异，不能用“所有 items 逐项拆分”误伤整章、多章大纲及合法区间。伴生 `ArtifactAssembler.assemble_all` 每类复用 assemble，companion 用空正文 provenance；Real/CreativeToolAdapter 先核主/伴生 ID 与输出合同。章修订独立 assemble 路径及 allow_companions=false 反例仍由原接收合同收敛，不把 assembler 的局部测试当作全链已签。
- VS-02A §2 的 `context_refs` 字段：现 TentativeArtifactSet 声明默认 []，ArtifactAssembler 与 TurnResultBuilder 的现 pending 组装未供该字段；真实 CreativeToolAdapter.output.self_report.used_context_refs / TurnExecutionService.EvidenceUsage 校验存在，来源另有真实 ToolResult/ProviderOutput/Transcript。此为字段职责对账候选，不宣称所有来源已丢；CP2 查真实等价事实与消费者，不能因旧字段存在就盲接第二份引用账，也不能跳过作者可回查来源义务。
- `LocalizedRevision` 的现 compose_content/replace_segments/replace_scope 对已真实选定的源片段进行纯应用，版本/hash/完整覆盖由调用者及持久事务复核；`ProseFormatting` 只变合法 CR/LF。沿设计独立判据重读 B36/B28 测试的明确字节、范围和事务不变量，复跑现测试见 §53.3。这里确立现有区间/事务能力的有效局部证据，而不是以 tests PASS 反推作者自然语言语义、N4 完整正文单位、覆盖确认入口一致性或全链已验。
- CA08 原稿独立 tentative sibling、质量失败不得冒充通过、修订不自动递归、局部 scope 按实际 finding 及选集；保留 ADR-0020 与 P1/UA01 已验范围。§51.1 和 §52.2 的来源/选择反例是其现役前置缺口，尚未真实派发错误修订 Writer，不宣称已修改未授权正文。设计 §6.2 明确 scoped 章修订未开放质量动作；不为其合成新入口，不扩大 B90 排版范围。
- ADR-0032 明确 source_revision_ref + StateTrace/Replay 为修订权威，PaperTrail 逻辑退役；现 tracked production lib 检索只见两处退役说明，mix.lock/config/依赖无该库引用，AdoptionRepository 实际提供 mutation/draft source_revision_ref。保留 versions 表与历史 migration 的既有数据授权边界，不用“未发布”主动删数据。§52/53 的真实回执缺口不靠恢复 PaperTrail 解决。

### 53.3 当前基线局部回归

在独立 `scope-test-db` 中从 umbrella 根执行 `MIX_ENV=test mix test` 指定以下 8 个原测试文件：

| 文件组 | 实际结果 | 对照范围 |
|---|---|---|
| novel_domain：tentative_artifact_set / prose_formatting / adoption_status | 21 tests, 0 failures | 独立候选/组合单元、状态矩阵、换行计划 |
| novel_persistence：b36_localized_revision / b36_replace_segments / b28_replace_scope / author_action_receipt_repo / b47_canon_freshness_read | 65 tests, 0 failures | 明确授权区间、不重叠/不丢/不补正文、Unicode/CRLF、错误 hash/version/跨作品/双正文输入回滚、格式不改非换行字节、真实版本与 receipt |

共 86 tests，0 failures（seed 386495）。初次从子 app 运行 domain tests，在共享 config/runtime.exs 调用 NovelApplication.AutoMaintenanceConfig 时因子 app 依赖未加载失败，未执行用例；改在现 umbrella 根、独立 partition 运行成功，原日志保留。未修改测试、未改运行配置、未以该结果代签 CP0/CP1 或 R08。已有测试不覆盖所有已证反例。

### 53.4 域④核心设计来源条款级首轮对账

沿 §50.5 primary_route=candidate_and_adoption 的12份具体文件，核实际条款/字段与上述证据；文件级路由不是排除证据，以下为本域直接相关条款的已核结论，跨域其它条款仍保留：

| 原 inventory_index / 来源 | 有效条款/角色 | 局部处置 |
|---|---|---|
| 54 ADR-0010 | 显式采纳边界、覆盖/权限/版本与 trace、失败回执 | §52 CA04、§53 CA07 反证；保留原 B47 |
| 63 ADR-0019 | 7态转换、复活须经 TENTATIVE、当前 canon 仅两 accepted、维护另域 | 现 enum/状态 guard + 21 域测试与事务证据；撤采纳/复活真实入口及 trace 未验，不由矩阵绿代签 |
| 64 ADR-0020 | I1–I10 质量只读、sibling、失败/独立调用/人工盲评 | §51/52 质量来源/选集缺口；当前已验局部保留，文学收益及真实页面不能替代 |
| 73 ADR-0029 | 单计划、原文非换行字节、版本/实际变更、应用重算 | §43 schema 缺口，§53.3 纯/事务正反证；B90 保持独立 |
| 76 ADR-0032 | 唯一修订权威、PaperTrail 退役、versions 保留 | 依赖/调用静态对账见 §53.2；实际 trace 恢复证据转域⑤⑥ |
| 89 VS-00E | §7–8 finding 证据、稳定身份、修订范围/原稿，§9 失败降级，§16 scoped 等后继裁决 | §51/52/53；原 P1/UA01，不新建 scoped quality |
| 100 VS-02A | §2–4 tentative 产物/工具事实、主/伴生与 format | §43/51/53.2；角色单元、引用职责待统一设计 |
| 102 VS-04 | §4/4.1 target/provenance/freshness/confirmation/真实采纳失败、作者编辑 | §52/53 隔离真实反例；正确现有回滚证据保留 |
| 166 artifact_adoption_entry.json | 必填 artifact_id/type/status/requires_adoption；payload/来源/版本 | Domain 单元→TurnResult→WorkSessionRepo 实际消费者，§52/53 pending/resolved 反例；schema 形状不能证明提交真实性 |
| 167 author_action_result.json | received/action_status 与可选 receipt/run/source/turn，真实非 run ACK 语义 | CA07/F2 现回执故障窗口；域⑤⑥核当前运行受理及 replay，不能把 run 专属原子受理直接代替采纳 |
| 169 candidate_direction.json | 灵感方向固定 not_adopted，不等于 artifact；真实 creative purpose gate | AvailableActionBuilder.creative_candidate?/ActionValidator 与原方向写入 owner 有现役职责；待域⑤核实际方向选择效果，不混入 artifact retry 反例 |
| 171 enums/adoption_status.json | canonical 七态 | 对照 ADR-0019 与局部测试，不把领域 transition 等同于真实业务动作已完整接通 |

上述12份直接来源已核本域关键条款，不是全文所有有效义务签收，更不把其他域的 242 份判为不适用；跨域 acceptance、运行、UI、上下文与 source trace 实际消费者须从原设计路由继续核。CA01–08 的初轮结论现在均有原 owner 与局部证据/明确缺口，剩余具体事实验证按现职责转域⑤⑥或进入 CP2 裁决前证明；域④不继续以无限新增局部反例延宕主线。

### 53.5 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-adoption-02-20261127/`：baseline-head.txt SHA256 a62d39e07dd0ffc724ce4c666ee018052eb6778b06fe28355608fd0d326703ac；adoption-recovery-probe.exs 5e85c5241f9b669d40af004993aded800c358cb90a9e887375888b05cd7abbc3，.log b9d33b2eaa63bae9eb830096bdebcb9a19c0f16c93f52d7ac27bf9d8eae788f0，adoption-recovery-results.json 9f39cd4022aa32aa01c71a8999ed74184bed2b53250b51801ab5e058d7c41394，adoption-recovery-db-readback.json fe6bb1688044835872b58c88902eef5bb26b57113557a498ff70b1d99a5fb195；隔离 DB/WAL 原件保留，独立一致快照 isolated-db/recovery-01-snapshot.sqlite3 SHA256 595b2a253f4c99b32187bd3f0295d084e50e0162246d04f4fbcdcb4ef63e52c2；scope-tests-root.log 212e3dff3da52314ff891aca03849711158e9c96147d963b80337f95bf171a53，早期启动失败 domain-scope-tests.log 33c7a8662d57c45caa5f56d7150cc5a2a6bcc8de8ce353cfa24b10e4378b51a6。未访问/修改作者库，无真实外部模型、无真实页面/全量工程验收；未修改应用和测试源码。

**接续裁决**：域④首轮义务处置齐备，CA04/CA07 为实际持久化反例，CA03/IR05 为真实选择/来源缺口，CA05 局部回归86/0；继续域⑤执行与运行治理（GateOrder、真实权限及确认、执行单位/轮/步、预算与回执、恢复和取消、来源身份、F2 已提交效果），保留各原任务 B01/B43/B47/B89/B91 等，不因域④推进而整体并入或回签旧 PASS。同步核 §43 反向入口全集与 §50.5 有效条款，域⑥独立证据审查后统一 CP2，R08 仍 doing/NOT PASS，历史9/12，CP0/CP1未签；不提前改应用。

## 54. 域⑤首轮：执行授权、目标完成资格与 B91 运行机制对账（2026-11-27）

基线 `00840ba3e0544df47f3e3e29f7d42370ce3066d3`，研发分支初始 clean。依据 ADR-0003/0004/0005/0021、UA-01 §3/§6.1、Foundation 10 §4–5、VS-00L §16.10/16.14 与 B43/B91 实际批准裁决，区分模型提议、profile 能力、当前授权、实际资源准入、执行结果、目标完成及真实作者动作，不把本次资源上限误当业务权限。B89 新的授权模式、自动采纳/委托不属于现 R08；B91 CP1a/b/c 与 D5 的原专项正证保留，CP2/3 仍按原任务。以下为首轮定位及局部证据，不是完整义务分母。

### 54.1 现役运行责任与独立判据

| ID | 独立判据 | 现责任与对账 |
|---|---|---|
| EX01 | 每个实际业务动作须重新过同一执行裁决；批准、阻断和真实效果/回执分别表达 | ExecutionOrchestrator/GateOrder、AuthorizedToolExecutor、TurnExecutionService；六个常规 flow、confirmation flow、pending/revision 实际入口存在，门上下文不全；B43 已批准统一门序，见 §54.2。 |
| EX02 | 已注册能力、profile 允许计划目标、当前 run 的真实授权、资源准入相互独立且实际执行不越界 | AgentTaskProfileRegistry、AgentRun.authority_scope/AgentRunPolicy、AgenticPlanDraftPlanner、GateOrder、AgentRunBudget；§54.3 受控边界不一致反例。 |
| EX03 | 确认/选择/作者输入的同 work/session/真实动作语义、当前版本、有效期和重新 gate；确认不能代替实际执行结果 | ActionValidator、ConfirmationBinding、AuthorActionAdmission/ActionIdempotencyService、ToolConfirmation、AuthorQuestion；B43/B47/B91/B31 原职责，§52 CA03/04/07 已证相关缺口，不把非 run 采纳套用 child run 受理。 |
| EX04 | 作者输入、run、round、逻辑模型步、物理 attempt、计划游标/执行单位、工具调用各自唯一身份与真实关联 | UA-01 §6.1/VS-00L、AgentRunServer、ProviderActivityProjector、ProviderRunLog、AgentRunBudget；B91 §12.1–12.17、§13.2/13.6/13.7 已有专项机制/实际 D5，剩逐轮统计消费、Why/Replay 和 durable 验收归原 B91。 |
| EX05 | 各维度累计预算与 reservations、真正派发、失败/取消/未知结算同源；不因 route/重规划重授、不强制两次局部上限 | B91 既有统一 grant、Gateway/Execution/ProviderRunLog、AgentRunBudget；现 owner 及 §54.5 局部回归；旧两次硬顶/非 runtime standalone 限定策略必须按已批准区别，不将独立辅助任务假充受控 run。 |
| EX06 | 同步 owner、取消/steer 版本、迟到结果、恢复的状态与实际作用域不能串线；已发生事实保留 | B91 §13.1–13.6 既有真实故障专项；AgentRunServer/AgentRunRecovery/AgentRunLog、AuthorActionAdmission；§54.3 owner 对照通过，仍核实际恢复/执行准入和作者可见投影。 |
| EX07 | 运行完成/停止/目标完成/候选存在是独立事实；未完成义务真实延续，不由游标或任意候选冒充成功 | JudgmentPlan/AgentObservation/AgentObservationAssembler、AgentFinalizer、TurnInteractionService；§54.4 受控实际完成裁决反例，CT27 与 JP07/F2 继续；无新 obligation ledger 授权。 |
| EX08 | 实际提交效果、动作身份、持久结果/trace/replay 真实一致；重复不二次写入 | §49 F2 历史字段对账，§52/53 CA07 真实提交窗口反例；现 AdoptionWorkflow/Repository、ActionIdempotency、AgentRunPersistence/InteractionLifecycle；不恢复 PaperTrail、不新建重复事实源。 |
| EX09 | 当前作者真实来源、执行范围/目标版本、必要权限及待解决 behavior 在实际调用中贯通；不能补造历史来源 | B01 origin_turn_ref 已批准未实施，B43 明确 missing_policy/behavior 统一进门尚待实施；B57 注入边界按原 scope。与域①②来源反例及 §54.2 对账，不重复立项。 |
| EX10 | 状态/动作面/运行轨迹只投影真实权威；已知不完整或未知不包装为成功 | ADR-0006/0007/0008/0024，现 schema/state/AvailableActionBuilder；B91 §13.8 的 WR01 重复流式预览/残留标签仍按原责任，域⑥核页面/回放证据，R17 原范围不回签或扩大。 |

### 54.2 已批准但未完整实施：门序、行为事实与执行前材料

B43 2026-11-13 作者选 A 已明确新增 missing_policy gate 并将六个常规 flow 与 TurnExecutionService 的行为/slot/MissingPolicy 接线统一，原 12 门版本不可直接当作目标。现役 GateOrder.gate_order_version=adr-0005-v1，gate_specs 仍 0..11；ExecutionOrchestrator.gate_context_for_run 仅从 run 供应预算余量、可用持久 trace，六个现普通 flow 调用该 helper（judgment_plan、prose_drafting_with_quality、character_design/evolution、plot_outline、world_building）；tool_confirmation 使用自身 gate_context(binding,run)，pending_artifact_workflow 的三个实际入口及 ProseRevisionService.plan_revision 使用 decide(frame,plan)；真实 MissingPolicy 仍在 TurnExecutionService 内。缺 open_behavior 等字段的 gate 现可能 pass_with_note，而不是已证明全业务行为合法。保留 B43 CP1 幂等 payload 与 CP2 Form R/Replay 的既有已落范围，B43 剩余仍原任务；B87 只核受影响依赖，不为本次 audit 新设第 13 门或立即改产品。历史通过 12 门测试并不等于满足作者新裁决。

实际授权请求由应用创建，AuthorizedToolExecutor 只核 decision_ref/frame_ref/tool_request_id 非空再进 Toolbox；该模块不是外部不可信入口，不用人工造字符串证明真实业务绕过。需核实际 app 的合法生产者是否把已裁决请求交给该执行边界，不另造第二 Orchestrator。

### 54.3 EX02：profile 目标集合、当前 run 许可与真实资源准入的区别

独立 probe 使用真实 AgentRun.new，profile=judgment_plan_v1，但显式把 authority_scope.allowed_tools 与 policy.allowed_tool_refs 都收窄为仅 prose_writing，production_write=false；构造合法同源 ProviderOutput + agent_plan_draft，调用实际 AgenticPlanDraftPlanner.plan_from_result；同目标另经真实 ExecutionOrchestrator.decide(frame,plan,gate_context_for_run(run))；模拟当前 step owner，调用实际 AgentRunBudget.admit_tool_actions。未开始 runtime/真实 Provider、未执行 ToolRequest 或 DB。独立判据：业务能力在当前真实允许集内才有执行资格；预算成功只证明资源可用，不能作为授权证明。内部准备/只读步骤的合法职责与业务能力分开，不将所有 profile 内部机械目标都强行加入 allowed_tools。

| 业务 target | AgentRunPolicy.tool_allowed? | actual plan admission | actual Orchestrator | resource admission |
|---|---|---|---|---|
| prose_writing | true | accepted | allow_tool | admitted |
| world_building | false | **accepted** | **allow_tool** | admitted |
| not_registered | false | rejected plan_step_target_not_allowed | fail_with_recovery / toolbox_availability | admitted |

当前 AgenticPlanDraftPlanner.allowed_targets 明确优先 profile 的 plan_step_targets，而不是 authority_scope.allowed_tools（旧问题是二者职责不同，机械执行器只支持特定计划目标）；现 GateOrder authority 按 high_risk/confirmation，gate_context_for_run 不提供 run 的实际 allowed_tools，AgentRunPolicy.tool_allowed? 在现 app 仅查见 policy 构造/刷新而未见实际调用；AgentRunBudget 只负责 owner/引用唯一性/资源，最后一列未注册 target 通过资源检查本身不是授权缺陷。问题是当前实际三层没有证明真实业务权限在同一链闭合。现普通产品 run 的 allowed_tools 大多由 profile 自动建立；本探针刻意收窄业务许可，未证明当前正常 UI/实际 run 路由能构造该不一致，更未派发未授权工具。**裁决为可复现的合同边界差异、正常入口可达性待核**；不把 B89 拟新增的委托/模式或内部只读目标当成本次已证漏洞。CP2 以现 AgentTaskProfileRegistry/Run authority、Orchestrator、真实执行准入共同 owner 核允许集与合法当前操作交集，资源不重复作权限裁决；不新增许可服务，不靠模型自觉，不扩大范围。

同一现资源 admission 的独立 owner 对照：current owner/goal/running 合法通过并计1；wrong_owner 拒绝 execution_task_not_current；stale_goal 拒绝 execution_scope_stale；paused 拒绝 execution_run_interrupted。保留 B91 的真实当前 owner/版本/中断准入责任；不能以 EX02 的业务权限差异否定这些正确边界。

### 54.4 EX07：目标完成事实与无关候选

ADR-0023 D3 的历史机械完成规则曾以 profile 产出/候选 backstop 表达终止；UA-01 §6.1 B91 已批准更精确的“禁止把 pending_artifact 数量、计划耗尽、模型回复直接改写成 goal_satisfied”，完成要有实际目标证据。现 JudgmentPlan.mechanical_decision 在 cursor 耗尽后调用 completion_ready?，仅对 observations 执行 Enum.any?(AgentObservation.artifact_created?/1)，后者只判断 observation_type；AgentObservationAssembler 真实角色产出路径按 tool_name 生成同类 observation，structured_payload 只有 artifact_refs。机械完成将 observation_refs 留空并给出 goal_satisfied，真实 AgentRunServer.maybe_apply_loop_status 消费该 decision 时会记 run_completed 和 goal_satisfied 原因。

受控真实 planner probe：同一接受的 plan 只要求 prose_writing，明确当前目标 prose candidate，cursor=1/1，replan grant=0；用实际 AgentObservationAssembler.from_turn_result 处理合成的合法 pending 正文/世界设定结果（同 run），无外部模型、实际 writer、持久化或 runtime 终局。

| 实际观察 | JudgmentPlan.next_step_planner |
|---|---|
| 无候选 | await_author / plan_exhausted_without_completion（正对照） |
| 对应 prose_writing 的 prose_fragment | complete / goal_satisfied |
| 仅 world_building 的 world_setting，无正文 | **complete / goal_satisfied** |

独立反例证实完成裁决依赖“任意候选存在”而没有证目标对应关系。不是声称真实同一 run 已发生误终局；合成观察与 cursor 组合的完整生产可达性（例如多能力计划、已完成前缀、部分产物与 steer 旧版本）仍待实际链核定。不能从候选个数、文字相似、全局旧 observation 推定本次作者目标完成。CP2 优先以现计划、真实目标版本、可追溯产物/工具结果及已提交交付事实核对；不设计第二份目标账本、不为此添加固定关键词或隐藏付费复审。与 CT27 跨轮未满足义务、F2 真实效果、JP03/05/06 计划对应及 B91 原完成政策对账；保留 D3 历史证据，不以旧单候选 backstop 为自动通过理由。

### 54.5 B91 专项边界核对与当前局部回归

原 B91 §12.1–12.17 分阶段完成物理 provider 准入/消费、执行单位、选步和 N 步反馈；§13.1–13.6 已有 goal version 迟到任务、轮边界、bounded/durable owner 丢失、live 恢复、作者续行事务、预算回执实际授权的故障证据；§13.7 native-04 D5 14/14 与独立 6/6，单 run 轮锚1→19、真实执行单位3/Provider3/工具2/普通steps5/replans0，原工程 manifest 完成。R17 原 WR01 14/14、11/33 actual provider、reserved0，仅其原范围已签；B91 §13.8 初次流式正文重复/终态标签残留仍保留。B91 CP2 适用 durable 继续及逐轮统计/Why/Replay 真实消费、CP3 完整验收未完成；本轮不重跑旧原生/实模、不反向阻塞无实质依赖的 R08、不改其状态。

当前基线在独立 isolated-test-db 从 umbrella 根复跑10个原测试文件：
- domain confirmation_binding：8/0。
- persistence provider_run_log：16/0。
- application gate_order_closure、agent_run_budget、agent_run_tool_admission、agent_run_execution_units、agent_run_provider_settlement、agent_run_transport_attempt、agent_run_result_commit、author_question_roundtrip：124/0。
共 **148 tests, 0 failures**，seed 916365。真实受控 task worker_lost/unit_worker_lost 等故障日志为原用例预期触发，不解释成测试失败。对照实际 owner/调用计数/失败提交/确认等现机制的有限证据；未全量工程门禁、未运行真实 UI 或真实模型，不因局部回归签所有义务。

### 54.6 核心来源路由（27份执行运行 primary_route）

对 §50.5 的 27 份 primary_route=execution_and_runtime 核原文状态、标题/核心字段及已读取承重条款的适用责任。此表为文件级与关键条款初步对账，不是逐条款全集通过。历史 draft/候选或被取代设计只由后续有效批准裁决授予实施资格。

| 原 inventory_index / 来源 | 关键义务/状态和路由 |
|---|---|
| 10/11/13 Toolbox / Orchestrator / Turn Behavior 草案 | 历史设计源，实际冻结由 ADR-0004/5/6/7/8/9/11/12 和 UA-01 承接；EX01–03/10，不从草案恢复已退役接口 |
| 48/49 ADR-0004/0005 | Accepted 裁决 envelope 与门顺序；EX01/EX09、B43 新13门已批准待实施 |
| 50/51/52 ADR-0006/0007/0008 | Accepted TurnPhase/status、AvailableAction、durable behavior；EX03/10，B43 行为与结果/真实投影待闭合 |
| 53 ADR-0009 | Accepted 确认 binding/re-gate；现8项测试正证，CA04 反例不能被普通确认测试代签 |
| 55 ADR-0011 | Accepted 工具注册责任；EX02 区分已注册/实际许可，反向实际 capability producer 继续 |
| 65 ADR-0021 | Accepted 单步 re-gate、run/turn/interrupt 区别；UA-01 §6.1 后续细化，不为 B91 新造轮表 |
| 68 ADR-0024 | Accepted N-SURF 决策面、S7 恢复；EX03/10，真实动作源和页面证据转域⑥ |
| 75 ADR-0031 | Superseded by ADR-0033（2026-10-31）；保留历史裁决和已承接原则，不作为独立生产协议 |
| 83 UA-01 | 已批准 §2.2.3/§3/§6.1；EX01–09、B91/JP07/CT27，§54.3/4 与原任务核定 |
| 98/101 VS-01/VS-03 | draft contract pack + 后续 ADR 接受与实现注记；真实已核门禁、确认/行为原责任，未批准新增形状不实施 |
| 137 Foundation 10 | 当前权威横切契约；§4/5 真实最小许可、读/提议/写与 scope、§6 资源由 UA-01/B91 实际版本细化；EX02/05，不提前实施 B89 |
| 165 agent_run_state.json | 当前 wire shape，真实 run/phase/goal/trigger/cursor/consumed/provider_usage/runtime_live 与 checkpoint，EX04–06/10 |
| 168 author_choice_action.json | 原动作 wire/schema 资格，EX03；ActionValidator/真实 offered action，不把 schema 形状当授信 |
| 172/174/189/197/199/200 enums agent_type/behavior_status/next_action/status/task_phase/turn_phase | 6 个既有职责枚举，EX03/10；现 codegen/UI/运行消费者待逐项核，不能用枚举合并 run/turn/task 状态 |
| 206 phase_next_action_compat.json | 现 phase/next_action 合法映射，EX10 与 UI/回放实际消费；不为历史兼容保留已失效实现 |
| 210 user_message_submission.json | 真实作者输入与传输记录、work/session/run/draft chapter/author limits；EX03/06/09，与 CT02/CT27、B31 原职责 |

全部27份已有路由和主要相关条款归属；尚未逐一核完整条款和 schema 细节（特别是行为、权限具体 consumer、控制面与历史映射），不把本表宣称为 CP0 全部有效义务清点完成。域⑤剩余重点为实际 source-bound 作者动作、F2 当前提交/恢复、独立 scope 授信与完整 UI/trace 路径；用现有历史/当前证据批量闭合，不无限增设局部问题。

### 54.7 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-runtime-01-20261127/`：baseline-head.txt SHA256 8e1c017287bfafcb218d5171e95d839e5b51d50a2a22c1bb2fc212ca49281c94；runtime-authority-probe.exs 0ddb68071340eaa1b42035dba09e45b2ffb9cb63cfc8b3afb6630cca7f898786、.log 556e4c3ce51c39624100d666ad0e46c60ac9ecd2ff36a82c4b34132dca90e597、runtime-authority-results.json 89e69676f32ae5b98ba0344626a19d4a5204fa04e69edca6d922a4c2267259b4；runtime-regression.log 2e22164352ddbe17b43ec6e40819e706f7a3de0fe5d7dbd97e318dd44d53c398。只读源文件、隔离确定性测试，无作者数据/外部模型/真实页面执行，不改应用及既有测试。未复验正常产品完整权限/完成错误运行的可达性。

**接续裁决**：域⑤首轮 EX01–10 已列责任；EX02 现合同差异、EX07 完成裁决反例、EX01/09 原已批准缺口及 B91 现证据/残余分界已登记。下轮优先实际 source-bound author action、持久运行/结果回执与 F2、CT27 真实交付来源对账，随后域⑥及全量条款/反向入口闭环；继续保留 B01/B43/B47/B89/B91 等原责任，CP0/CP1 不签，R08 doing/NOT PASS、历史9/12不变，CP2前不改产品。

## 55. 域⑤续审与域⑥起步：当前 F2 持久结果、真实回放与验收责任（2026-11-27）

基线 `1eb9c6a7d61926ba765f76bdb7010efda3d9b151`，研发分支初始 clean。沿 §54 EX03/06/07/08/09/10、§48–49 JP07/CT27 和 UA-01 §2.2.3a 已批准 F2，区分操作已受理、效果已提交、run 终止和作者目标完成。现有效设计 §16.10/16.14 和 B91 原子受理、§53 CA07 非 run 采纳的故障窗口，各保持其责任，不以一个回执成功代签另一入口。仍为 CP0/CP1 交叉审计，不改产品。

### 55.1 当前 F2 实际运行及独立数据库证据

独立 probe v2 在明确隔离 DB 目录、新 partition 与不存在的数据库文件内，复用现 TestTranscriptCompaction.CaptureProvider 的正式 Provider 行为接口；实际 DialoguePlanningService.plan_agent_run → AgentRunService.start_bounded → AgentRunServer → Gateway/AdapterExecution → JudgmentProtocol → TurnInteractionService/InteractionLifecycle/AgentRunLog 运行。每案新 work、ACTIVE session 与完整合成作者原话；受控响应固定，模拟 Provider dispatch/events 而非外部 HTTP；无生产作品/外部模型、维护禁用。实际终态持久后读取 transcript、ProviderRunLog、预算、mutation、事件并调用 TraceReplayService.fetch_turn_report，再以同 run spec 和原输入重复 start_bounded，核原 run identity 与调用数。以 WAL 一致快照再次 mode=ro/immutable 只读独立核五条 assistant Interaction 的实际 trace_summary 与原采集结果完全相同。

| F2 操作 | 当前 run.status/phase | 当前 persisted outcome / TurnResult.status/phase | 实际效果 |
|---|---|---|---|
| 普通回复 | completed/stopped | reply / conversational/dialogue | 原回复、零候选 |
| 能力缺口 | completed/stopped | goal_unfulfilled / conversational/dialogue | 原缺口回复、零候选、零业务写入 |
| 创作方向 | completed/stopped | creative_directions / conversational/dialogue | 2个方向，未采纳 |
| 作者提问 | awaiting_author/stopped | await_author / needs_clarification/awaiting_author | 1个真实 question |
| 首次原文登记 | completed/stopped | author_content_registration / conversational/dialogue | 1个 pending，完整作者原文与 author_input 来源 |

五案均一条实际受控 ProviderRun（consumed=1/reserved=0，业务 tool_calls=0）、零 Mutation，真实源 trace 回放返回 ok；重复同一输入复用原 run_id，ProviderRun 数不增。此处 ok 是回放 API 成功，不等于 replay_report 内全部证据 complete，更不是所有故障或恶意重放已验。原文登记 body 等于本次完整作者输入；未生成 Writer 正文、未采纳。实际注册与提问不同，原文登记 run 已完成，不伪造等待。scope、所有身份、事件与源内容保留在原件中。

**合同差异（当前实际五案，不再只凭 §49 历史七条记录）。** UA-01 §2.2.3a 明确每个 persisted TurnResult.trace_summary 持有 operation_code/outcome_code/source_input_ref/operation_key/effect_refs；五案实际全部缺该层的五个键。每案 trace_summary.reply_record 已有真实 source_input_ref 与同次 provider_call_ref（均与实际输入及持久 ProviderRun 匹配），顶层 outcome/truthfulness、pending/directions/question 和实际执行计数已可表达部分结果与效果，不能说五个事实均完全丢失。仍未见完整 operation_key 绑定有效 provider/native call、source、run/step、goal version 和唯一效果提交的同一权威表达。实际 InteractionLifecycle.entry/identity 使用 workspace/session/turn/role/goal version，:result 对同 ID on_conflict replace content/updated_at；现 AuthorContentRegistration.resolve 有独立已登记来源复用。该 result slot 不直接等价于 F2 operation_key；但只读源码和五次同输入去重不足以证明当前真实链会接受冲突响应覆盖结果，因此只列待核唯一提交/异语义/恢复边界，不以人工重复调用内部接口造生产缺陷。

两处进一步可核定的 F2 映射差异：① gap 的 persisted outcome=goal_unfulfilled、truthfulness 无业务执行/写入且已正确 terminal，但其 run_completed.reason_codes 只有 agent_loop_completed，未包含设计要求 capability_gap_reported/goal_unfulfilled；不可把该通用终态当作目标完成（也没有 goal_satisfied）。② 首次原文登记 persisted phase=dialogue，而 F2 首次登记指定 completed；有实际 pending candidate 与 source，不能用改 phase 来伪造效果。其他 F2 专属 outcome_code 如 reply_delivered/directions_proposed/candidate_created/waiting_for_author 尚未在指定位置表达；现顶层 outcome 是已存在的业务值，后续设计须先核是否同责、是否真实消费者需要独立字段，不能仅把现字符串批量替换或机械填五个新字段。

**裁决：JP07/F2 的真实当前合同差异成立，同时保留已验证的原子结果提交、输入去重和真实回放正证。** 以现 TurnInteractionService、AgentRunServer.commit_result、InteractionLifecycle、AuthorContentRegistration、AuthorQuestionRepo、现 Provider/Trace/AgentRun 归属、B91 实际资源账作为 CP2 责任收敛基础；禁止新建第二结果槽/效果账/trace 服务或给历史补造权威事实。完整 F2 仍须核已有 pending/accepted 原文来源重登记、非法组合、真实持久失败、提交前后取消、重复同响应/异响应、早期已提交效果保留及恢复等原矩阵。不能用本批 5 案替代其全覆盖。与 §53 CA07 非 run 采纳事务原问题、B26/VS00F 原责任联合核定依赖，不整体并入 B91 或 B89。

### 55.2 EX03/06/08：真实作者动作和结果提交责任

实际 WorkspaceChannel.revise_from_findings 分支不以客户端/socket source 为授权事实，AuthorActionAdmission.source_turn_result 按 work/session/source 读实际 assistant entries，单一结果才可使用；start_revision_agent_run 绑定 source/action 与实际 run spec，再经 AgentRunService.start_author_action → AuthorActionAdmission.admit，事务内重读 source、检查 expected_source、ActionValidator、AuthorActionReceiptRepo.insert_strict 与 AgentRunPersistence 初始 snapshot/commit。完整语义 digest 绑定 payload/target/behavior/candidate，不含重传 input_id；已受理同义回执复用，冲突拒绝。真实 tool confirmation handoff 另用当前 behavior consumption 与 source handoff，B91 预算动作已绑定来源轮/真实授权原子事务。这些是现有正确机制，不能为修 CA07 在 Channel 外重新造一套受理。

仍需闭合 §52.2 的 finding 精确选择语义：上述真实原子受理调用的是同一 ActionValidator，已证其未核 payload finding refs/offered 集合，后续 prepare_revision 仍按 validator 匹配；事务正确不代表授权语义正确。本轮仅确立现役受理链与该原缺口的交点，不启动错误修订子 run 或调用 Writer。§52/53 CA04/07 真实非 run 采纳缺口不因 child run 原子受理已落地而关闭。

现 AgentRunServer.commit_result 在同一 AgentRunLog.transaction 内处理真实 mission write、persist_result_decision、实际交付状态/step/run/private history/events 与 checkpoint（适用），成功才 publish_committed_events；现已有故障注入和历史复用的专项。当前基线从 umbrella 根、独立 action-test-db 复跑5个现有文件：agent_run_result_commit / turn_interaction_service / author_content_registration（Application 44/0）；workspace_channel_author_action_admission / workspace_channel_action_idempotency（Web 23/0）。共 **67 tests, 0 failures**，seed 46744；结果提交失败、取消迟到、原文候选复用、来源绑定和幂等原测试保留。上述为现局部正证，不签本轮新 F2 字段/语义反例，不代替真实页面、外部模型、运行失活或全量工程门禁。

### 55.3 CT27：实际交付与未完成义务的现役责任

读现 UA-01 §2.2.3a 的 2026-11-18 R03 修订、model-interaction-coverage §5.9 的独立反例、AuthoringSemantics.shared_rules。共享规则已明确区分作者要求/模型承诺/待验证假设/未决定选择，已交付不重复挂账，摘要未提及不证明原文不存在，否定性历史结论前按真实来源与足够 coverage 读原文、失败只报告具体未知；后续撤回/改向保留顺序。现已有 session_message_read、真实 locator/coverage 与 canonical compaction，§45/47 的原证据和 §54.4 完成判据反例保留。真实运行本轮五案仅核结构、来源/效果/终态，不足以证明模型在重复未满足、部分交付、完成后重开、撤回/变更等真实语义中遵守该规则。原 §5.9 的 26 FAIL、旧20/10partial 保留；原三轮错误作品仍仅结构诊断，不恢复为 R08 业务验收。CP2 不新增专用履约表、完成分类器、固定词面或收费复审；以现 canonical/来源阅读/实际交付、既有目标与真实 completion 政策收敛。语义验收必须另用当前冻结原作者意图、实际已交付内容、真实模型请求/读取/答复独立判断，不能用共享规则文本命中证明完成。

### 55.4 域⑥起步：验收材料层级、旧样例与真实生产反例

原 design-source-routing 的28份 primary_route=acceptance_and_quality 已逐路径查看文档状态/目录及相关承重条款。暂定以下审计责任（非全部条款签收）：

| 原 inventory_index / 来源 | 真实适用职责与证据处置 |
|---|---|
| 19 SCENARIO-BLUEPRINT | 从完整功能而非现有测试倒推场景；按缺口/blocked/driver 状态，不能旧分母自证 |
| 20/21 作者行为语料与离线扩增 | B70 CP0–3 已交付基础设施，B72 已批准改实模扩增仍待原 scope；离线候选不是事实/语义 PASS，不为 R08 扩任务 |
| 22–36 AU-01..15 | 依次作者聊天/探索/上下文/执行确认/采纳/行为/trace-replay/阅读/记忆/工作台/创作引导/立项/账本/假定/求证；历史覆盖状态只证明当时；AU15 已批准设计及待实际证据按 B42/B39 原责任；映射前述 CT/JP/IR/CA/EX，不重复登记场景 |
| 38 E2E-01 | reply-only 到采纳/恢复的真实端到端链；不由后端通过代签作者面 |
| 40 model-interaction-coverage | §1–4 明确候选归档，§5.1–5.13 当前 R03/R08 原生/实模验收；本轮读 §5.9/5.12/5.13 与 integration-notes，现原失败不补签 |
| 42–44 SU-01..03 | 真实 Provider 配置/切换/状态，作品隔离，模型昵称真实工作台；SU01 测试替身隔离、B83 凭证缺口；后两者独立功能不作 B87 额外实现范围，受影响路径仍需核 |
| 158/159 quality gates / approval | 质量证据与人工盲评、B58 已冻结 receipt/trace 部分；未批准死亡/结局/高潮等 policy 不新增；§51/52/53 已证与原候选授权/采纳一致性 |
| 248/249/251 UI 冻结评审/实施清单/画板文档映射 | 界面设计证据及先后检查；画板/规范/真实 Tauri 各自证明不同层级，域⑥核当前实际作者边界与屏幕来源 |

已得到一个明确的验收层级反例：归档 negative/N23 的原预期 QUALITY_EVIDENCE_NOT_IN_TEXT，离线 verify.py:194–199 仅检查合成材料中的 span.text 存在及句序；§51.1 当前真实 SSE adapter→evaluator→QualityService 的不存在原句/第99句反例却以 completed finding 通过。归档 README/integration-notes 明确 source f13ff640、仅候选 Schema/合成 fixture、codegen 排除、不接生产 adapter、不证明真实 DB/Tauri/模型质量。因此应将 N23 这项独立目标重锚至现役真实入口与已获批 VS-00E，不把 Python checker 搬入应用或从当前代码修小旧预期。此次尝试运行现归档 verify.py，环境 python3 缺 jsonschema，在 import 处失败；未修改依赖、未联网安装、未取得新的归档 PASS；其静态判据与当前 §51 反例对账仍成立。完整归档 44例路由沿 §43 原交叉表，当前运行 acceptance 必须另据有效合同和真正消费证据，禁止把旧 44+负例数字当产品覆盖率。

域⑥ 后续收口：以 §43 机械全集、§50.5 254份路径/hash 职责路由、§44–55 已知有效条款与反例，按独立义务归并现合同/owner/反向生产入口/直接证据/明确处置。优先清点尚无裁决的文件和消费者，合并等价条款、明确历史/导航/技术选型的有效责任及非实施授权，不继续用每轮新增小反例延长 CP1。必须明确未归属集与受影响验收范围；全部满足 CP0/CP1 退出条件才签、进入 CP2，不以此次28份初步路由冒充全量闭合。

### 55.5 证据与接续

证据根 `artifacts/slice-verify/b87-r08-cross-audit-runtime-02-20261127/`：baseline-head.txt SHA256 9c7d27c4b65c8983a225a9e52f90fba3ada12027da2b306f367ef3c3fd80b0c6；f2-current-results-probe-v2.exs f1d80e79c389865795b170c962b7519d6a14c6aa0819da4c9b227af7a6d947ca；.log 3de85fd2f225ccb9835035ff57175625c36bd1a90e1ddf0ffd78eb83f73adf07；isolated-db/f2-current-results-v2.json b240e83a41bde3fd7374c13c3add57a3101a98cb10747f83a0048781f128e549；f2-db-readback.json 02100cd9956ee2fe19a87841cecfbe9cd9b554e99fae054ed47e630c29bb6a6a；一致只读备份 isolated-db/f2-current-02-snapshot.sqlite3 SHA256 a96e08f5ab2a15ca05f778da59e4f2870736421a4ce093c424e57c36782d7ed8；action-result-regression.log e8f7887f686ce4f9cdf9dfeb66aa990c59aa2d8fe8cbf5eb2900aea8f7aea54f；archive-validation.log b01785c8b033201b5b95dcc488e97b054dae145b23de874ac845f97d9df410f2。v1 capture 直接 Jason.encode!(RequestIR struct) 造成真实测试 worker 异常及 initialized 保留占用，属于探针自身错误；修为现 json_safe、全新隔离 DB v2，旧失败原件不作为产品反例、不覆盖。无产品/既有测试改动、无作者库/外部真实模型/真实 UI/全量工程门禁执行。

**接续裁决**：域⑤首轮及剩余承重结果/受理责任已对账（EX01–10、当前 F2 实证与现回归67/0、CT27 原真实语义未闭合）；域⑥已开始28份核心来源职责与 N23 离线/现役反例对账。下一步将重心移向全集未归属条款、实际消费者和证据缺口的批量闭环，明确 CP0/CP1 退出表和受影响真实验收范围，保留各原任务边界。R08 doing/NOT PASS，历史9/12、CP0/CP1 未签；CP2 前不改产品。

## 56. 作者界面、回执与桌面入口交叉审查（2026-11-27）

基线 `e33e4ccc73921783bc5660b90f2c0b98a295f591`，clean/ahead54。作者在 §55 后再次明确：**原定 §43.3 的完整核查范围尚未完成，不得提前收口、缩减分母或以归类/定位替代实质审查。** 六域初轮仅代表已开始覆盖主要责任；254设计/270任务/90后端/19前端/2 Rust/验证资产全集均保留，必要时反向补入动态及漏检入口。以下只记录本轮实际核到的具体义务、文件片段与证据；未读分支、未证明可达性/真实页面及其他有效条款继续开放。不改变 B87 的原批次范围，不将 B89/B90/B91 全任务并入。

### 56.1 UI01：运行资格降权与主输入路由不一致

现役设计：UI46 §9.7.1（DS03 冻结），历史 TurnResult.agent_run 不授予实时命令；runtime_live 唯一权威，未确认应禁用实时命令。UA-01 §9.1/B31 Q01/Q02/Q05 要按真实目标、问题/输入语义选择，不凭 Map/广播序；现 B91 goal/owner admission 独立。沿设计给出正负判据：唯一明确 live 可 steer；dead/unknown/仅历史或漂移降权均不能因运行 status 看似 running 就获得旧运行的实时输入资格；不可把“禁止向未确认存活 run 发命令”误解为禁止作者输入新请求，也不丢失真实未答问题的只读展示。

受控 probe 使用现役 Vite 本地模块加载（无外网、无页面挂载），依次调用 agentRunStateWire.parseAgentRunState、agentRunAnchoring.agentRunRuntimeAuthority / stateFromTurnResult、agentRunInputRouting.decideAgentRunInputRoute / buildAgentRunInputPresentation：

| 输入来源 | 实际 authority | 实际 route / canSteer | 裁决 |
|---|---|---|---|
| 合法运行明确 true | live | steer / true | 正对照 |
| 合法运行明确 false | dead | user_message / false | 正对照 |
| 明确 runtime_live=null | unknown | **steer / true** | 不符合未确认运行不得授予命令 |
| 真实 stateFromTurnResult 历史快照 | unknown | **steer / true** | 不符合历史仅只读 |
| 缺 phase 的 wire 漂移（原 live=true） | unknown（parser 正确降权） | **steer / true** | 降权未传播到实际输入路由 |

真实代码：agentRunStateWire 任何 schema issue 强制 runtime_live=null；agentRunAnchoring.agentRunRuntimeAuthority 只接受 true 为 live，但 agentRunInputRouting.isSteerableAgentRun 只拒 terminal/false，不拒 null/缺失，selectActiveAgentRun、openQuestionRunIdsForRuns、findCurrentOpenAuthorQuestion 与主输入 route 共用其结果。WorkspaceChat:2287–2333 从历史与 live state 合并，2660–2690 真实主输入 route=steer 调 submitAgentSteer，2540–2604 该函数仅查 channel/command in-flight，调用 sendSteerMessage；并没有重新消费 live 资格。probe 证明现纯函数的真实输入路由，不声称浏览器/Tauri 已点击或后端接受非法指令。需独立核 unknown 的问题展示与实时输入分责、恢复中/已过期/多运行与真实 owner 的全部消费，不用单次 if 或复制状态枚举修补。旧测试 agentRunInputRouting.test.ts:197 使用不含 runtime_live 的 run 断言 steer；agentRunStateWire.test.ts:24/35/44 则明确同类缺失/漂移为 unknown、不得授予命令。两组原绿测试之间存在跨模块语义冲突，不由旧测试改小 DS03 目标。原 B31/DS03/B91 与当前 R08 回执/作者语义接口归属对账；不另建 runtime 状态模型。

### 56.2 UI02/UI03：ACK、实时广播和子结果的不同接收资格

现 VS-00L §16.10：稳定 receipt/run/source/实际 child identity；source 始终原轮，ACK.turn_id 只能指已存在子结果；身份冲突不得进入当前视图、运行漂移降权、不能由 receipt 猜 live；ADR-0015/VS-05、UI46 §9.8 的真实作者动作来源。真实主动提交链：socket.sendAuthorAction → authorActionSubmission.submitAndDeliverAuthorAction → authorActionReceipt.readAuthorActionReceipt → parseAgentRunState/parseIncomingTurnResult → WorkspaceChat applyTurnResult/runtime/merge。七组独立注入真实函数：

| ACK 内容 | readAuthorActionReceipt | submitAndDeliverAuthorAction / upsert |
|---|---|---|
| 正确 work/session/run/source 与 child | accepted | 1 child message |
| 显式错 session | session_changed | failed / 零结果 |
| 显式错 run | run_mismatch | failed / 零结果 |
| 同身份 runtime 漂移 | accepted，runtime unknown | 正确不合成 live |
| turn_results=[{}] | **accepted** | 1 条无 turn_id message |
| child 有 source/work/session/文字但无 turn_id | **accepted** | 1 条无 turn_id message |
| child.turn_id=源 turn，同时 ACK.turn_id=源 turn | **accepted** | 1 条以源 turn 为结果 ID 的 message |

直接回执的合法形状检查与漂移容错不可等同。现 readEnvelope 核成员是 record，但 readTurnResults 后 parseIncomingTurnResult 只告警原样透传；resultIdentityIssue 仅拒可读的显式冲突，不要求最小结果身份、实际子结果与原轮不同。ACK 中部分可选引用缺失是已批准容错，不能因此给无身份对象成功交付资格；不将所有额外字段/未知 display enum 认作错误或丢弃原文本。按原 §16.10 和 B45 分层合同，核最小可交付事实、来源/作用域、真实动作关联与可读降级，不引入重复 wire schema；probe 未访问真实 DOM，未证明当前后端会产生无 id 结果。

更重要的另一路径：socket.onActionResult:443–447 只转交 payload；WorkspaceChat:2046–2062 的实际广播消费者仅查 isCurrentWorkConnection（works.ts:164–169 token/workId），直接对 turn_results 调告警透传 parser，对 agent_run_state 直接 merge，无同 ACK 的完整身份检查/parseAgentRunState。使用真实 onActionResult 注册 callback，受控同 run 的 ACK 含错 session-b 及缺 phase 但 runtime_live=true：广播 callback 实收 session-b，原始 agentRunRuntimeAuthority=live；若走真实 parseAgentRunState 则为 unknown，若走 readAuthorActionReceipt 则为 session_changed 拒绝。该测试只在真实 transport subscriber 函数边界注入，不冒称已经挂载 WorkspaceChat。反向追到现 WorkspaceChannel.join:37 以 workspace:work topic 加入并单独 assign session_id；真实 finish_admitted_revision:2170–2196 等以 broadcast!(socket,"action_result",payload) 发布，author_action_run_facts:2267–2277 提供真实 runtime/results；WorkspaceChat:1901 同 work topic、session 作为 payload。现文件未见 action_result intercept/handle_out。说明同作品不同会话真实发布的隔离责任需要实际双连接核定，而不是假定 topic 自带 session 校验；**尚未实测双会话真实 Channel 广播/页面串会话，不能将受控坏广播说成已发生真实泄漏。** 后续核正常 server producer 与 subscriber 的最小公开字段、same-work 多会话/多窗口、重连延迟、ACK 与广播同源、部分结果/无结果、多条子结果和已有已提交效果，不加第二前端回执账本或单纯 UI guard 堆叠；多窗口广播没有本地 in-flight action 的合法消费者应保留，不强制使用不存在的提交上下文。原 B71/UA01/DS03/R08/VS-05 责任。

### 56.3 UI04：作者方向选择的当前身份与旧单例猜配

VS-05 §4.1/ADR-0015、AvailableAction 唯一来源原则及当前用途明确的 creative_direction；真实 AvailableActionBuilder.candidate_actions:27–41 对每一 direction 同时给出 candidate_ref=target_ref=direction_id、source_turn_ref 和稳定 action_id，历史 revalidate_candidate_actions 按真实用途撤销旧动作；不需 UI 从数量猜身份。WorkspaceChat:358–368 真实按钮依赖 candidateSelection.findCandidateAvailableAction，397–406 点击调用该实际 action；toAuthorActionPayload 按 action 真实 refs 发送。实际 probe 对 direction-a：
- exact direction-a 正确选择并发送。
- 同源轮唯一 action 显式指向 direction-b（candidate_ref 与 target_ref 都不同），**仍选择该 action 并构造 direction-b 的提交**。
- 错源轮 action 或无 action 拒绝（正对照）。
- candidate_ref=a 但 target_ref=b，按 OR 匹配仍选择，构造的 payload 保留互相冲突字段。
现 findCandidateAvailableAction 先按 candidate_ref OR target_ref 匹配，未匹配且 singleton 时直接选唯一 action。既有 candidateSelection.test.ts:61 还明确断言 opaque singleton 不同 ID 可猜配。实际 UI 匹配/提交构造的合同差异成立；后端真实 ActionValidator/creative_candidate? 仍会核具体 action/candidate，未证明正常当前 producer 能生成此矛盾，未实际采纳错误方向/写入。当前未发布，CP2 依真实 producer/合法消费者核旧 singleton 分支有无必要，非显式身份不足不授信；不把用户已排除的历史兼容当成必须保留的产品功能。

### 56.4 UI05：同一 steer 待投递记录在重传中丢失目标版本（原 B31 残余复证）

B31 §6.2/§6.3/§6.5 与后续残余原已记录重传不带 expected_goal_version；UA-01 §9.1 初始可选字段及旧迁移兼容，当前未发布口径不得以兼容豁免真实提交过的版本。独立判据：首次明确绑定版本的作者输入，经同一 outbox identity 的待投递/重传，仍携带同一目标版本；不得以丢弃前置条件重放为新目标的有效指令。

在独立内存浏览器 storage 和模拟超时的 Channel 上实际执行 sendSteerMessage→saveUserMessage→transmitUserMessage→pendingUserMessages→transmitUserMessage，原文含首尾空格/换行。两次真实前端 push 的同一 message/work/session/run/原文/created_at 完全一致；首次 payload expected_goal_version=3，持久 outbox 无该字段，第二次重传缺该字段；其他会话 outbox 0。实际 codegen UserMessageSubmissionSchema.strict 对附加 expected_goal_version 字段拒绝。真实源 socket.ts:244–268 将版本仅存于瞬时 options；WorkspaceChat.reconcilePendingMessages:2110–2155 从原 outbox 读取后直接 transmitUserMessage 无 options。后端 workspace_channel/AgentRunService.steer_submission/AgentRunServer:457–477 只有 expected 整数且不匹配才拒，nil 走缺省逻辑。首次未达服务器、旧目标后续变更时重传失去原授权条件是可达风险；本次只证传输丢失及实际后端分支，不声称已真实修改过期目标。原 B31 直接承接，不重复立项，不靠重传时读当前版本替换作者原版本。与 §54 B91 目标版本/EX06 共同核现 immutable submission、统一 author action/steer receipt、生成 schema、实际 Rust 保存及回读；不另建 outbox。

### 56.5 UI06：两次 Writer 内容流拼接与原 ADR-0036 对账

§53/B91 §13.8 已记录 WR01 实际两次 Writer 的初次页面正文重复、终态标签残余；本次不当成新独立缺陷重复登记。真实 agentRunTimeline.agentRunProseStream 对两个不同 provider_call_ref/provider_run_ref 的正文增量输入得到拼接 "First candidate.Second candidate."，running active=true，completed active=false 但仍保留拼接文字；单调用正例原字节保留。现源 375–393 按整个 events 列表序拼接，与 narrativeSourceKey/streamedAuthorReasoningEvents 的按 call 来源及 terminal 协议不是同一种 owner 逻辑。ADR-0036 冻结同源接管、独立调用不能文字去重、临时呈现不回写；正文两次调用如何区分临时与有效候选仍按 B91 §13.8/R08 实际证据核，不把两份不同 Writer 都判错误或一律隐藏全部过程，不重复新建流模型。probe 只核函数，不代签正文在实际页面中如何显示/撤下。

### 56.6 原 19 前端与 2 Rust 路径逐文件核查记录（保持未核分支开放）

从 §43 冻结 implementation-lexical-inventory.json 逐一取原19路径与 SHA256 比对，本次 19/19 源文件字节仍与原基线一致。下表是本轮实际读到的源码、相关设计/任务、有效证据与剩余；**不是宣称19个文件全语义完成**。大模块未读分支、跨源或需实际 UI/DB 的消费者明确保留。反向新增看到 turnResultWire、works.ts、env.ts、factInventoryProposal、authorVisible 等原词法19外实际消费者，纳入反向待核，不减少原分母。所有路径下文省略 frontend/src 前缀。

| 原序号/文件 | 本次实际核查锚点和职责 | 已核结论与余项 |
|---|---|---|
| 01 components/StructurePanel.tsx | :738–786 scene/volume 只读展示，43 §5.0.5/6、VS-00J、B11A/C | 缺蓝图/场次不渲染，不新增 author_action 的对应分支成立；其余章/角色档案、使命修改/读取刷新/实际 projection 仍须核 |
| 02 components/WorkspaceChat.tsx | :358/398 方向动作、1681 TurnResult、1901/2018–2084 WS、2086–2156 恢复/outbox、2287–2333 输入、2540–2690 steer、2880+ 动作提交、3058+ 编辑、3215+盘点 | UI01–05 反例/实际入口，尚未全面核6012行全部实际分支/动作、读取/视图/trace/运行与异步所有权，§56 后继续 |
| 03 generated/author_visible/displayNames.ts | generated header/SOURCE_HASH 与真实 display_names.json SHA 88e1bf77bf54bddaf096a81a1f7f13ca5dabc6dcf7c133a57ea007ffe5787a62 一致，codegen-author-visible、authorVisible 消费 | 真实源单一、现回归；尚未逐域语义/所有可见文案与后端 label 对账 |
| 04 generated/foundation/agent_run_state.ts | 当前 schema required run_id/run_mode/status/phase、runtime_live optional；agentRunStateWire/ACK/WS 实际消费 | UI01/02，不能只靠 codegen 保证运行资格；剩余各 schema 字段与所有生产状态/映射待核 |
| 05 generated/foundation/author_action_result.ts | foundation JSON required received/action_status，run/source/child 可选，socket/readAuthorActionReceipt | UI02/03；多分支公开 ACK/broadcast 形状及生产映射未全部核 |
| 06 generated/foundation/turn_result_v3.ts | foundation JSON required turn_id/phase/status/assistant_message，schemas.ts/turnResultWire | UI03 实证；B45 合法容错与最小交付身份分层，所有 card/action/payload/trace schema 字段及消费者待核 |
| 07 generated/foundation/user_message_submission.ts | foundation JSON 严格字段及实际 parser，socket/Rust 入口 | UI05 实证 expected version 不在存储 schema；其余 input/choice/candidate 身份和生产消费待逐项核 |
| 08 lib/agentRunAnchoring.ts | :137/143–198 真实 parent/ACK、198+ upsert、342–388 状态来源/合并/authority | UI01/03、terminal 不被非 terminal 复活规则；尚未复核所有 anchor/quality role/recovery dock/activity hydration 及版本/跨会话实际行为 |
| 09 lib/agentRunInputRouting.ts | :77–87/99–160/168–272/derivations，B31/DS03/UI46 | UI01 实证，明确问题/歧义/focus 的 existing tests 正证保留；旧问题版本缺失兼容及实际身份恢复仍待核 |
| 10 lib/agentRunStateWire.ts | 全函数 parse/validate/unknown，DS03/VS-00L | 本模块降权正证、实际跨消费者不一致 UI01/02；非对象/数组与关键字段在具体 consumer 的可交付性继续核 |
| 11 lib/agentRunTimeline.ts | merge/source/streamed reasoning/prose :19/60–114/311–422，ADR-0036/B91 | UI06 实证与原证据同责；剩余事件序、plan projection、流式最终接管、真实 UI/Why 回放待核 |
| 12 lib/authorActionReceipt.ts | 全部 entry/envelope/scope/run/source/turn_results 各校验 | UI02/03 正反例；与 server 真实 producer 各 action、缺引用适用性和完整 ACK/broadcast 可达性继续核 |
| 13 lib/authorActionSubmission.ts | 全 async ownership、settle/deliver/isAuthorActionDelivered，UI46 §9.8 | 本地 scope 变化与主动回复现 tests 通过、错误 result 仍投影 UI03；不同 action_status 与真实操作完成/仅受理/失败的语义未逐项闭合 |
| 14 lib/candidateSelection.ts | 全 findCandidateAvailableAction、服务端 AvailableActionBuilder 对照 | UI04；singleton/冲突 refs 现实现可证，实际 producer 错配可达性待核 |
| 15 lib/copy.ts | 文件头三类文案，实际 actor prompt 不是普通展示文案；47 §2.3 | 本次仅核职责与已定位实际 copy/action/prompt consumer，未逐一审1405行实际文案及来源/权限，继续 |
| 16 lib/sessions.ts | :206–242 snapshot/pending/question keys、:311–404 replay/activity/transcript merge | 回放 HTTP 与持久 transcript 真实入口、按 identity+text 合并；scope、同轮多版本/历史分页、缺结果/同 id 异原文及实际 UI merge 待独立核，不因函数存在签完整 |
| 17 lib/socket.ts | :1–295 outbox/submit/retransmit，:342 state，:426–448 ACK/broadcast，:600+ 真实读接口 | UI02/05、原文与会话隔离正证；其它消息回执、读取接口、gap recovery/重连和实际 producer shape 仍须核 |
| 18 lib/volumeBlueprintView.ts | 全模块，43 §5.0.6/VS-00J I-VOL-8 | 只读字段展示、无内容不显示、无生成/采纳权；现纯函数 tests 正证，实际 get_toc 真实版本/读取完整性与 UI view 待核 |
| 19 lib/workbenchActions.ts | 全模块 target/filter/payload，VS-05、ADR-0007/15 | 目标引用和真实提供动作，UI04 的消费；其余 disabled/stale/缺 target、库存 proposal payload、跨版本授权仍待实际消费核 |

Rust 2 原实际文件（非 build.rs）：
- `frontend/src-tauri/src/main.rs` 6行，SHA e5dfab54c7a9843285d54ff5a783c00813cd3f28d1bb2f6982aa348697cbb1c4，已完整读：仅 Windows release subsystem 属性与调用 app_lib::run，无业务权限或模型交互，不另作产品合同。实际 desktop boot 由 lib.rs 承接。
- `frontend/src-tauri/src/lib.rs` 1749行（含 tests），SHA a81b2c64efe697186cd58d297067de67fd182d30a0ba93b3e9235be747522639：已读 :117–164 config profile/context env；:274–459 context setting 与真实 scoped outbox ID 校验、进程内锁、原文 JSON 对比、fsync/rename、read/remove；:514–591 provider 设置；:625–658 desktop profile；:740–846 secret 文件 API；:960–1043 sidecar 启动、context env、ready/清理；:1690–1749 Tauri commands/setup/exit。当前 outbox write_submission 对除处置字段以外完整 JSON 比对，真实既有测试 pending_message_is_durable_immutable_and_scoped 验原文字节/幂等/拒异文本/路径作用域。本轮 UI05 不在 Rust 自身重新解释业务版本，TS schema/发送者已丢版本；复用原 Rust JSON 保真机制。B85 context window 启动注入、B65/B88 端口与安全、SU01/SU04 desktop/Provider 原任务，不整体纳入 R08；剩余偏好 RMW/跨进程、secret 的完整保存与授权、sidecar install/start/stop/故障/配置所有消费者与原独立任务证据仍未完成语义核，当前不判全部文件已审。未读取或修改真实 preferences/secret/outbox/作品数据。

设计侧 21份 author_surface_and_replay 路由未完成全文逐条：本轮实读 ADR-0015/0016/0017/0036 核心决策、VS-05 当前动作身份、VS-06 §1–6、UI43 §5.0.5/6、UI46 §9.7.1、VS-00L §16.10、UA-01 §9.1、B31 残余；design/07、VS-00、domain33、各 UI40–47 其余条款、turn_result_v2 退役边界、UI card schema、trace 六问与真实持久源/投影、作者可见与完整调试链逐义务仍须审，不将本次标为21/21签收。

### 56.7 验证、证据与后续

实际 21 个指定原前端测试文件 **318 passed / 0 failed**（Vitest 4.1.5），包含 agentRunInputRouting/StateWire/authorVisible/candidateSelection/sessions/socket/turnResultWire/volumeBlueprintView/workbenchActions/authorActionReceipt/Submission/socket.authorAction、WorkspaceChat activity/anchoring/control/input/timeline/ownership/availableActions/editing 与 MarkdownText。现有绿测试与上述反例须同时保留，不能用通过数代替设计义务。Rust 本次 `cargo test --offline --locked --lib pending_message_is_durable_immutable_and_scoped` 实际 1 passed/0 failed，22 filtered out，编译49.83s；不代表全部 Rust/桌面验收。两项均只跑原测试，未改源码/测试、未联网安装依赖。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-surface-01-20261127/`：baseline-head.txt SHA256 9744511da117b68916f7a798d43150aae2dff2591a80b4a032c9d8a18f69a4cc；author-surface-probe.mjs 9b5c8465b2ba76d98cea3d8345386ffd7dab63751aca126ee6518305aa291052、.log fe1625fcbe034b1bbecce5b7fd011c373deff9887e38c1769a9e09f99cd6e94c、author-surface-results.json a06ae6718642475cad82d4c65730d0772aa6defc89c1a86ad639523279d7914a；steer-outbox-probe.mjs 0785834957e2e2ba0ad90a7524adffd19449aa5d87180387e374462acb12f027、.log 7eba391c087267bd3e91f781833ce7aa0f80ea7db638cece4ea1f1c42bcbaed9、steer-outbox-results.json 339176dc19f3ef24a7f93a7efe569a9ca3bcb67b2d0d9bdd56d0675f35bb0895；frontend-regression.log bef48da9db347d13c2a1c4196594d1db6903a1ab07a72dea1ab6c1af5460474d、rust-outbox-regression.log d16876f1de2d19fa24746d1f83800a62842406cdcbeed2531b3fd411f627353a。Vite SSR 本地 loader 与受控 transport，未使用真实外部网络、模型、作者 outbox 或实际 Tauri 页面。原始运行证据与任务归属保持。

**接续裁决：原定完整审查尚未结束，不称收口。** 本轮19+2路径均已作逐文件范围记录，实质核查仅以上锚点；UI01/03 现函数反例、UI02/04 受控消费及真实生产路径静态差异、UI05 原 B31 复证、UI06 旧 B91 同源证据。下一阶段继续 §56.6 明列未核分支、21份作者面设计有效条款、实际后端回放/Channel 及其他90后端候选、其余原设计任务与验证资产逐义务交叉审查。既有范围内任何未核/未归属集合不得隐去；必须满足 §43.3 全部退出条件才能进入 CP2。R08 doing/NOT PASS，历史9/12，CP0/CP1 未签。

## 57. 真实 Channel 会话归属与 Replay 证据资格交叉审查（2026-11-27）

基线 `a134c96871b2da219374903357b4163fd7541439`，clean/ahead55。继续 §56 UI02/UI03、EX08/10、F2、域⑥与 §43.3 原全量范围，不提前收口。先以 AU03 会话独立/历史只读、B46 合法 work-wide inbox、VS-00L §16.10、ADR-0014/0015/0017、VS-05/06、AU07 I1–I9 和 AU07 scope/integrity 原任务为独立判据；区分作品共享事实、会话专属交付、内部 trace、author-safe 视图与实际效果，不以旧测试全绿替代设计义务。

### 57.1 UI02/07：真实后端跨会话动作广播已复现

独立 probe v2（当前产品 WorkspaceChannel，既有 Phoenix.ChannelTest transport，不使用 subscribe_and_join 的额外 PubSub 观察）：全新独立 SQLite，实际迁移、真实 WorkService/WorkSessionRepo/MemoryLog，创建两个作品、三个会话，原作品新建活动会话后旧会话实际 EXITED。通过四个独立客户端进程分别 join，同一 test supervisor 承载不同 Channel，核每个 join 返回的实际 session_id。sender/same_session 同 active；historical_session 为同 work 的 old；other_work 为另一 work。活动会话实际持久一个合法 pending prose 候选及 discard offered action，标记仅为合成非敏感正文。sender 经真实 push("author_action")，ActionValidator/AdoptionWorkflow.handle_discard/finish_adoption_author_action/实际持久 receipt 与 Interaction。无 model/外部网络，无 canon 写入。独立 test 捕获每个 transport 的 Phoenix.Socket.Message，而非只观察 topic 的 Broadcast。

| 实际接收连接 | action_result | turn_result | 数据库新子结果归属 |
|---|---|---|---|
| sender（活动会话） | discarded | 1 | 实际活动会话 |
| same_session（另一独立窗口） | discarded | 1 | 同一已提交事实，未复制 |
| historical_session（同作品 EXITED） | **discarded** | **1** | **该会话无对应持久子结果** |
| other_work | 未收到 | 未收到 | 无对应结果 |

sender 实际 ACK received=true/action_status=discarded；historical transport 收到的完整 turn_result 含真实 active session_id、parent_turn_id=当前作者动作源、唯一 child turn、resolved artifact 原 body "AUDIT-SCOPE-ONLY-CURRENT-SESSION"。最终 1 条 receipt、0 mutation、0 ProviderRun。独立 WAL-aware mode=ro 快照及 immutable 回读确认 child Interaction 恰 1 条，归 active，不在 old；原结果、各连接接收事件与实际 scope IDs 均保留。该反例为**真实后端 Channel 广播越出会话结果边界**，不是仅恶意构造 server payload；未实测两个 Tauri/WebView 窗口具体 DOM 串入。UI 当前真实消费源码另证：WorkspaceChat:1901 topic=workspace:work.id，session_id 单独传入；:2004–2010 on("turn_result") 与 :2046–2062 onActionResult 均只核本地 connection token/workId，直接更新消息/运行，不核已收到的 result.session_id；:1681+ upsertAssistantTurnResultMessage。后端 join :37–93 将 session assign 用于 restore/事件订阅；:880+ 对 run state snapshot 校验 work/session，AgentRun event 订阅亦 scoped；但 :2283–2290 真实 discard/accept/edit_then_accept 广播同 work topic，未见 intercept/handle_out 的会话过滤。其他 action_result/turn_result 广播位点 :348/451/1405/1415/1634/2055/2082/2093/2101–2/2195 均须逐分支核；本次不把实际 discard 结果扩写为每类 runtime ack 已动态复现，不把 bounded/durable 正确 scoped event 路径判为同缺口。

**职责裁决**：B46 明确共享 work-wide pending/resolved inbox、活动会话可处理旧 pending，历史 transcript 保持 session scoped/read_only。不得把本反例解释为应取消 B46 或禁止所有跨会话作品刷新：共享对象处置事实与会话专属 TurnResult/作者动作交付/运行控制资格不同；同会话多窗口合法同步保留。CP2 必须核现 session 归属事实、work-wide inbox/既有 projection hint 与 Channel/前端 consumer 的单一职责，不能把原对话全文作为跨会话刷新消息，也不因广播已收到就声称目标会话持久交付。结合 §53 CA07、§55 受理结果、§56 UI02/03，原 B46/AU03/B71/VS05 归属保持，不另造消息总线、重复 transcript/inbox 或专用产品测试入口。其它同作品多会话操作、正常真实 child run ack、断线/切换竞争、旧只读窗口的真实动作拒绝与实际页面仍待核。

### 57.2 RP01/RP02：实际回放结果缺失、仅凭引用形状假 complete

ADR-0017/VS-06 §4–5 要 structural replay 不调模型、不写事实，缺关键 trace 诚实 partial/invalid_trace，六问回答真实来源；AU07-I1/I8 要可解释 turn 有 DecisionTrace 或明确缺失原因。AU07 trace-query-scope-negative-matrix 明确 work/session/turn 三者同限定。读当前 VS-05/06、06 §11/12、AU-07 §2 与原 integrity/partial/state/behavior 任务，不预设需另建 ReplayCase 表或全套 trace store。

§57.1 的真实 discard child 已提交后，正确 active session 的 TraceReplayService.fetch_turn_report 返回 trace_not_found；old/foreign 亦无 trace。实际 discard TurnResult.trace_summary 只有 decision_type=discard_artifact、reason_codes、decision_trace_ref/state_trace_ref=nil，无 trace_ref；WorkspaceChannel.record_action_decision_trace/persist_action_decision_trace (:2918–2963) 仅当 trace_summary.trace_ref 非空才调用现 tracer，未存 DecisionTrace。真实结果与 receipt 已落库，但其独立结构化回放无可用 trace。不能将 discard 的零 canon write 当作不需追溯作者处置；现 Why 对任意 assistant turn_result 提供入口（WorkspaceChat :5124），openTraceDialog(:4119–4137) 有即时 fallback summary 时，回放查询失败 catch 不增加缺失提示（静态实际消费，未声称 UI 已复现）。F2/现 AU07-I1/VS04/B46 Why 需核真实 non-run 作者动作结果、现 receipt、source、独立 trace 与可见缺证边界，不为了 replay 造 StateTrace 或假作品写入。

另在 §57.1 已提交后有意写入 3 条合成 trace，及 §57.3 独立 DB 4 个合成 trace；它们用于真实 persisted reader 的资格/故障反例，并非当前业务 producer 产生这些异常的证明。当前 trace_for_turn 先按 work/session/turn 查，查空后可取同 work 且 session_id=nil 的旧 trace。实际数据与回放：

| 受控持久记录 | 真结果事实 | 实际 report | 判据 |
|---|---|---|---|
| valid reply（§57.3） | 1 同 scope assistant Interaction、合法 ref | complete | 正对照 |
| scoped dangling trace，turn_result_ref=turn-does-not-exist | 零实际 Interaction | **complete，missing=[]**，surface 问答宣称 ref 已 emitted | 缺真实结果须明确不完整 |
| 同 scoped dangling，查询另一 session | 不属该 session | trace_not_found | 正对照 |
| session_id=nil 的 unscoped trace，查询 active | 无 session 绑定、零结果 | **complete** | 未证明当前会话归属 |
| 同 unscoped trace，查询 old | 同一缺证记录 | **complete** | 不可同时以两会话各自真实历史解释 |
| 同 unscoped trace，查询其它 work | 不属该 work | trace_not_found | 正对照 |
| scoped trace，turn_result_ref=nil | 零结果 | partial / ["turn_result_ref"] | 正对照 |
| tool_dispatched，plan_ref 非空、tool_trace_refs=[%{}]（§57.3） | 零结果，工具身份/版本/状态缺失 | **complete，missing=[]；tool_approval answered**，各字段为空 | 非空 list 不能代替实际合格工具事实 |
| decision_type=not_a_decision（§57.3） | 零结果，解码为 unknown | **complete，missing=[]** | 不可将未知裁决当完整已知 |

根因：ReplayService.find_missing_refs(:111–138) 主要判 nil/空 list/空串，result_status(:140–148) 只需 event_order 非空与 turn_result_ref 非 nil；六问 tool_approval/turn_result_surface 仅凭引用形状就 answered；TraceReplayService.fetch_turn_report 不读取该 ref 的实际同 scope TurnResult 来资格化 complete，AuthoringReplay/AgentRunHistory 缺显式 run 时可以 not_applicable，不能代替实际 TurnResult 存在性。当前嵌入式 tool/behavior/state refs 可以是合法唯一的结构化摘要，并非一律要求每个 ref 另有独立表；CP2 应核实际既有权威事实、最小合法字段/版本/可追溯关联，不能新建无消费者 snapshot 表、假 ReplayCase 或按任意 ref 字符串补全。ADR-0017/VS06 的 contract versions、六问完整性须与现 registry/gate/schema version、实际历史 consumer 核，当前未见独立 ReplayCase 实体或完整版本组合，登记对账项，不因设计名词存在强制新实体。历史 session=nil fallback 由 B58 的 step trace 旧形状解释，当前未发布不能直接作为 scope 合格依据，须核实际现 step producer 是否仍写 nil、可否以真实 run/step/Interaction 绑定找回且不损坏真实作者记录；不直接删旧数据，也不保留无来源的跨会话授权。实际无外部 Provider、无作品写入，保留这一正证。

### 57.3 RP03：ReplayReport 脱敏与 HTTP 摘要同责却不同接收边界

ADR-0014/VS05 §5、VS06 §2、AU07-I5/I6/I9 明确 raw trace 可保留在内部，不直接作为 author summary；TraceRedactor 模块自身也规定任何 author-visible explanation 先过该边界。当前实际 ReplayService.build_report 对 chain_summary/required_questions/decision_explanations/state_explanations 调 author_safe，TraceWriter 对 live summary 调 author_safe；但 TraceReplayService.trace_summary :150–172 直接复制持久 record 的 reason/context/tool/behavior/state refs，merge InteractionLifecycle.trace_metadata/approval/历史等后返回 author-safe controller 的 JSON，未统一通过 redactor。不能以当前多数正常 producer 已脱敏推定所有记录安全，尤其持久 debug trace/恢复/版本迁移是现契约区分的来源。

在独立新 SQLite 的 replay-evidence-probe 中，经真实 TraceRepository.insert 受控写入 developer trace，含 benign marker SYNTHETIC-NONSECRET-PRIVATE-MARKER（非真实凭证）于 raw_prompt 字段及 no_tool_reason/context summary；TraceReplayService.fetch_turn_report 实际结果：ReplayReport marker=false、TraceRedactor.unsafe?=false，外层 trace_summary marker=true、unsafe?=true；报告仍错误标 complete（缺真实结果）。valid 对照两者均 safe。此为**真实作者回放读口的脱敏合同反例**，不是声称正常模型/应用 producer 已实际记录敏感数据，更不是从真实作者资料取出的内容。Controller.show 直接 json(conn,report) 的实际源码证明 API 边界没有追加处理，本次未真实发 HTTP 网络请求；前端 traceSummaryView 还有自身白名单/文本过滤，不能作为上游脱敏职责替代。本次并未证明敏感标记在实际 UI 可见。CP2 统一既有 TraceRedactor/明确 author-safe DTO 与已核的 canonical source 投影，避免对 raw 作者原文或正常模型正文施加全局正则、错误抹去创作文字；保持内部事实与 author-visible summary 的分责，审实际各 trace producer、purpose/reader/多级可见性、完整公开 response，不另建脱敏器。

### 57.4 RP04：真实 Why 消费及历史/异步边界余项

现役 UI `sessions.getTurnReplay` :311（scoped URL）→ WorkspaceChat.openTraceDialog → traceSummaryView.toAuthorTraceSummary → copy.ts :732–734 的完整/partial/no-provider 展示。将 §57.1/3 的实际持久回放响应原样输入真实前端模块（ignored Vitest config/test，仅消费证据，未改 product/source/test）：
- valid、dangling、unscoped active/old、empty_tool_ref、unknown_decision、private_trace 7 个 report.complete 实际 detailLines 均为“基于本轮已保存的推理记录生成回放。”“回放只读取已保存记录，不会重新调用模型。”。
- missing_result_ref 的实际 partial 显示“这轮运行记录不完整，只展示已保存的部分说明。”及同一 no-provider 文案。原部分缺证提示机制正确，错误在上游报告资格。
这证明现 Why 投影函数无法区分被上游错误标 complete 的结果，不声称挂载真实 UI；不修改前端 copy 来掩盖回放证据。原 toAuthorTraceSummary 各字段映射/隐藏规则也不应当替代后端真实 scope/脱敏。另静态发现 openTraceDialog 捕获 work/session/turn 后 await getTurnReplay，无当前打开目标/连接/session 校验，旧回放可能覆盖已切换的新 dialog；历史页/session 变更与异步 owner 仍需实际对照验证，不能当已实测串 dialog。traceSummaryView contextSources 按 source_type 首项去重、摘要/目标截断与字段是否影响覆盖/来源真实可见性，需对照现作者面设计与实际内容分责，非所有展示摘要必须是全文；保留 §44–47 source/coverage 反例，不重复作为全新缺口。

### 57.5 原全集与反向入口逐文件对账（本轮读到的实质锚点）

原 §43 90后端 union 不变。当前从原413个全部源码表对照以下16个实际文件 SHA，均与原机械基线相同。原90中的6个（I），反向从实际 consumer 找到的另10个（R）也要纳入实质核查；这不是新增独立任务，亦不表示90+10都已核完。沿实际入口逐项记录正证、反证、未核分支，后续继续审原全量与补入入口。

| 路径（省略 apps/<app>/lib/<app>/） | 类别 | 本轮已读职责锚点及证据/待核 |
|---|---|---|
| web/channels/workspace_channel.ex | I | join:37、handle_info:822+、scope:880+、turn_result:1172、discard:1248、broadcast:2283、trace:2918–2963、source:3023+；真实 UI07；其余所有 action/command/read/restore/broadcast 未全部核 |
| application/work_session_service.ex | I | restore_channel_turn_results:156–184、pending eligibility/turn_result、B46 work-wide vs session；真实 join 恢复/处置资格，其他读写投影与来源仍核 |
| persistence/work_session_repo.ex | R | create_active:30–55、get_by_work/transcript/assistant_entries 现 scoped 消费；旧会话、inbox/恢复的各查询与分页/真实来源继续 |
| application/adoption_workflow.ex | I | discard:371/447/1418/1615，实际结果/receipt与缺 trace；§52–53 其他路径已定位，完整各分支仍待 |
| application/trace_replay_service.ex | I | :35–78 fetch、:94–148 history/scope/trace conversion、:150–230 summary/mission/tool/report；RP01–03 实证，版本、真实 source/legacy fallback、各 trace 字段及 scope 全分支继续 |
| application/replay_service.ex | R | :16–148 report/chain/missing/result，:150–308 six questions，:320–460 tool/behavior/state/required；RP01/02/03，actual refs 与同源 state/operation 验证待裁决 |
| application/trace_redactor.ex | R | 全模块 author_safe/unsafe/递归与当前消费；现 report 脱敏正证，外层 RP03，需核真实 producer 与规则适用性，不以字符串规则代替权限 |
| application/trace_writer.ex | R | :19–51 reply trace/summary；:501–546 context/tool refs 及实际 redactor 调用点；实际普通/质量/decision/tool/adoption 等所有写入分支与 source refs 还须逐项审 |
| persistence/trace_repository.ex | R | 全模块 insert/list_by_scope/list_by_turn/get_by_trace_id；真实 scope 查询有正证，unscoped fallback 在上层；实际持久约束/重复 identity/查询顺序与所有 producer 继续 |
| persistence/schemas/decision_trace_record.ex | R | 全字段/changeset required/optional/unique trace_id；合成缺证 fixture 可写；字段实际责任及旧/当前合法 null、枚举/版本/trace refs 逐项核 |
| domain/replay_report.ex | R | 全 struct/enum result_status，complete/partial/invalid_trace；当前 unknown decision 对照未触发 invalid/partial，需核真实 report contract 及 consumer |
| application/agent_run_history.ex | R | :26–59 resolve/resolve_transcript_entries 与 source scoped 入口；现独立测试正证，legacy parent/child 动态查找与 explicit run identity 全分支仍核 |
| application/authoring_replay.ex | R | :39–58 fetch checkpoint 分责、history summary/现 B81 测试；真实 not_applicable 不等于已证明 TurnResult，余 canonical/coverage/readback/redaction 全路径继续 |
| web/controllers/trace_replay_controller.ex | R | 全 show scoped params/404/json，实际 service response 直传；现 regression 5/0，HTTP 与真实页面还须原矩阵 |
| application/dialogue_gateway.ex | I | :78–99 trace_to_attrs，现 record refs/版本/source 映射；其它现役动作入口/已退役确认合同与全部调用点仍核 |
| persistence/interaction_lifecycle.ex | I | :42–73 result/trace transaction、:145–180 author_trace_metadata 与既有 §55 identity/commit；本次 child 不经普通 run result 同事务路径，不能混同；完整作用域/结果/receipt/回放与 action boundary 待核 |

前端新增反向真实消费者 traceSummaryView.ts（:50–76、:167–228、:269–354 replay integrity/summary）、authorVisible.ts（全 displayName/FALLBACKS；仅作者展示 code 转换，不负责 raw reply）、works.ts :164–169 work connection scope；已在 §56 原19外记录这些真实入口。上述作用域内代码未改，仍有未核分支。

当前作者面21份 primary_route 的直接承重条款继续对账：ADR-0015/VS05 当前可操作面/真实 TurnResult（§56–57）；ADR-0016 ProjectionHint 与 StateTrace、仅刷新读模型（B46 共享处置与对话交付分责，真实 hint 来源/所有 consumer 待核）；ADR-0017/VS06 §2–6 replay、contract versions/六问与 RP01–03；ADR-0036 §56.5 保留；07-workbench UI §11–14/§8/§15 与当前 trace/恢复/动作来源相交，尚待逐条全文核；UI46 §9.7.1/9.8/§3.1/9.9 与 run/作者动作回执、状态及历史；UI47/copy & display names 正确 fallback 与本次 replay 投影，仅对应文案职责。AU03 §C4、AU07-I1–9、AU07 scope/integrity/partial/state/behavior task、B46 §1/2/9/11、UA01 F2 原来源同时保留。没有宣称21份已全条款核完，UI40–45/体验/旧v2 schema/全部卡片字段/原型与现实际 projection/evidence 等剩余按 §56.6。下一步继续这些未核义务与实际 back/frontend consumer，不减少原254/270/90/19/2与验证全集。

### 57.6 实际回归与证据

当前基线、独立 replay-test-db，从 umbrella 根复跑现有7个文件：persistence trace_repository 7/0，application replay_service/trace_redactor/trace_replay_service/agent_run_history_binding/b81_cp4_session_replay 57/0，web trace_replay_controller 5/0；合计 **69 tests, 0 failures**（seed204630）。frontend traceSummaryView 原36/0；独立证据输入 Vitest 1/0，只证明真实 projection 已执行，反例仍按独立设计判据 not pass，不把该运行标为功能验收。旧 trace_replay_service_test:18 的“complete”夹具只插 trace 不插真实结果，原绿断言本身证明仅旧形状条件，不能作为本轮目标。真实 Channel probe v2 1 test/0 failures 表示观察链完成，historical_session 实际收到不合格结果不能签 PASS。第一版因 probe 自身 Ecto.Query.join/4 与 Phoenix.ChannelTest.join/4 名字冲突编译失败，修为全名、全新 partition，保留原日志；前端第一次 Vite SSR 直接 loader 不支持 authorVisible.ts import.meta.env 动态访问，改独立 ignored Vitest config+test、原应用不改，旧失败不是产品反例。无真实 Tauri/外部模型/完整工程门禁、无作者数据。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-surface-02-20261127/`：baseline-head.txt SHA256 251597f739a8ff074675aa812164a3825ce502f770fcbb2b42433e3ed26d1d12；channel-scope-replay-probe-v2.exs a45ff6a3091cf341b872987582c18ed172159b0567fbd0e8ed3d689345d16373、.log ee916f62fb4ca49b02a628f3d521793820ca17d244c8de1bd9b057d50221dcb7、isolated-db/channel-scope-replay-results-v2.json 16cad766b26c8215555e0ea242f15db7476e160a1c3418fe215e6ee249e4f79f、channel-replay-db-readback.json d60d194afa970c7bf8229c5182358d150940f97031aac5707d8f89833baae77b、isolated-db/channel-replay-02-snapshot.sqlite3 15a5ea24c623ccfcaabbe7debfbcadb80bac25705cd65ed417bf4a616f0d4568；replay-evidence-probe.exs 49c8de4d84a15fbeff48bcd1c6b00863195aa08a7de0e6fadcd1ff5f2fb831a5、.log 1ddf5ccba31c1f251b7bb5f0eecc06b7933efb6ce9a926f7108ade89004172f7、isolated-db/replay-evidence-results.json 5bea281943dd3c1195c49df568e43c4e89c7ec9604b26b24816ce3700c1721cc；replay-view-audit.config.mjs 37236887e01a46e528b038f715dbd399df2cead00eebc79d61ac4c23e9c1cbef、replay-view-audit.test.ts 6bd80e89572727426053bf3826eec0ae2dd461532509f74945e519f7c7ae0801、replay-view-audit.log 9257740a70bad22dd8b0b7c437c8853793dc0fdab2362adbcd642bc1ecb521a1、replay-view-results.json 1912e13cb3563e52ef32aa10f628ae34f72e475be36690b95d5c7a155f621bb1；replay-regression.log 6a115dd374e0516807350e632d8c0f5640c6e223b186ccd448e39fd5677e10f0、trace-view-regression.log ed99264c6bd743da4fe21702dc71e754d73720b0f31b822603463500ffad5f8d。

**接续裁决：继续原定完整交叉审查，不提前收口。** UI07 已证真实跨会话 Channel 广播、RP01 真实 discard 缺可用 trace、RP02/RP03 受控持久读口不合格 complete/作用域/author-safe summary 反例、RP04 当前 Why 消费实证；原16路径限定核查与10个反向补入文件待继续，原19+2及21作者面设计有效条款余项不关闭。优先继续剩余 actual Channel 入口、独立回放/trace producer、作者界面与实际 schema/投影消费者，再对照原任务/验证全集，维护具体义务与未核集合；不把本轮有用反例或 PASS 数量作为退出标准。B46/AU03/AU07/B31/B43/B47/B58/B71/B81/B89/B90/B91 等原职责不擅自并入或重开全任务，CP0/CP1 未签，R08 doing/NOT PASS，历史9/12，CP2前不实施。

## 58. 阅读投影、实际作用域与 TraceWriter 交付回放交叉审查（2026-11-27）

基线 `a6f823ea5826b69fed22f31fc69ff2e2c66444d8`，clean/ahead56。沿 §43.3 原范围、§56/57 作者面及真实 Channel/Replay 路径，核 ADR-0016/0014/0017、VS-04 §4–6、VS-06、VS-00E §9–10、VS-00L §16.10/16.14、domain27 §7.3/11–13、UI44、AU08-I4 与既有 B59/B91/B46/AU07/AU08/B80 等任务。区分真正作品源、采纳效果、刷新提示、读取版本、运行回执、作者可见回放。当前研发未发布，不保留无消费者旧接口；不扩大原任务或改应用实现。

### 58.1 RP05/UI08：当前作品 TOC 入口与其它读取/提交作用域不一致

独立 probe 从当前 umbrella 根、全新隔离 SQLite、实际迁移/Work/Volume/Chapter/Scene/Draft/ChapterSummary/ACTIVE Session、真实 Phoenix.ChannelTest transport 与 WorkspaceChannel join 执行。A 作品三章11/12/13；B 一章21。各章各有 ACCEPTED revision1 与 TENTATIVE revision2 的不同正文。连接实际加入 A 的 work topic 与真实 session；调用产品原入口，不直接调用伪造 socket assigns，不访问作者库、未使用外部模型。

| 请求（当前 A 连接） | 实际返回 | 独立裁决 |
|---|---|---|
| get_toc(work_id=A) | A 目录，三章 | 正对照 |
| get_toc(work_id=B) | **B 目录，真实 B work_id/一章21** | 与 AU08-I4 当前 work 绑定冲突 |
| get_chapter_content(chapter=A/11) | A 的 ACCEPTED 正文，未混 tentative | 正对照 |
| get_chapter_content(chapter=B/21) | error chapter not found | 正对照 |
| get_work_profile(work_id=B) | A 的真实档案 | 现以 socket 为真源；不把合法以 A 为准误判为 B 泄漏 |
| user_message(work_id=B,session=A) | error message_scope_mismatch | 正对照 |
| plan_next_volume(work_id=B,session 从当前 A 连接) | error session_not_found | 正对照，现外部 scope 未生效/无 run |

现 WorkspaceChannel.get_toc:566 优先 payload.work_id，再 socket.assigns；get_chapter_content:654 只消费 socket.work_id；get_work_profile/characters/assumptions/foreshadowing/rules/ledger_threads/review_report/writing_coordinate/work_stats 走 archive_work_id:2416，socket 优先；export_work:598 同 socket 优先（本次未实际导出，避免额外文件副作用）。普通 user_message:221/validate_submission_identity:2749 校验明确冲突；plan_next_volume:254 虽优先 payload 选 work，但 route_user_submission:2527 经 activate_author_session 拒跨 work session，实际本案没有模型或运行。由实际源、作用域、A/B 对照定位局部缺口，不声称所有读取/权限失效或作者真实页面串作品。CP2 先核现有 connection scope、确有跨作品只读需求的独立 API/明确作品选择；当前 workspace-specific TOC 与正文、实际缓存 key 必须同 work identity。不新增鉴权服务或无必要隔离机制，不以每个函数自行加不同优先级应付。合法作品切换/历史查看、显式目标和默认/缺字段的全部实际 consumer 仍须核。原 AU03/SU02/AU08/B65 责任保留。

### 58.2 RP06：真实采纳后的阅读变化与刷新提示合同

同一 probe 先持久两条受控合法 offered pending（当前活动 A，原文/目标/ref/版本真实；源候选不是实模生成），再从实际 Channel author_action 触发正文 continuation 和章重编号，均真实 accepted ACK、真实持久 receipt/Interaction/DecisionTrace、实际 AdoptionWorkflow/AdoptionRepository，读回同 work TOC/正文。正文按原章 append，不覆盖原稿；重编号 mapping 使用两个真实 chapter refs 与 version=1，11↔13、12保持，真实 ledger recompute 后置路径。无实际 ProviderRun、无作者数据。最终2 receipts、1 mutation（正文；重编号是现专用结构持久化路径，不因无通用 mutation 判未写入）、真实章序与正文均更新。WAL-aware mode=ro backup 后 immutable 独立回读：两条真实 action child Interaction、对应两条 DecisionTrace、正文 projection_refs 1条、重编号0条，章序 c3=11,c2=12,c1=13。

| 事实 | 正文采纳 | 重编号采纳 |
|---|---|---|
| 现实际已提交效果 | 追加正文，新读取 accepted 原文+追加稿 | 真实 TOC 排序改变，正文未改 |
| action_result.decision.projection_hints | 1条 generic projection_ref=character_list | 同样1条 generic character_list |
| TurnResult.projection_refs | 1条 reading_projection_toc，projection_id=真实新 draft 引用，source_revision_refs=真实 mutation，source_state_trace_ref 与实际持久 state trace 一致 | **[]** |
| StateTrace | 记录真实 mutation/reading draft、hint id | 记录 hint id、source_revision_ref=renumber:2，无 projection_ref |
| 持久 event_order | 含 projection_hint_emitted | **无 projection_hint_emitted** |
| ReplayService | complete（实际 action result/trace 均存在） | complete，但没有该结构变化对应的阅读投影来源 |

判据：ADR-0016 要 hint 来自实际 adopted state，仅刷新、不写；VS-04 §5 的 source_state_trace_ref/source_decision_ref/trace_ref，domain27 §12.1 明确 draft adoption、chapter ordering、title update 等触发刷新，UI44 阅读章序一致；未批准新结构不能用文档名字强造实体。现 AdoptionBoundary.adopt_tentative_decision/build_projection_hint :350–375/:427–438 在业务效果实际提交前给出固定 character_list，缺上述三个 provenance 字段；AdoptionWorkflow.decision_payload 将其原样放进动作结果。正文现 projection_refs:2273–2305 从真实 persisted.reading_projection 投影并补 state_trace_ref，具有部分正确 lineage；同一 hint id 的 decision.projection_ref=character_list 与实际公开 reading_projection:draft... 不一致，且 source_turn vs action_turn 的角色须重新核，不直接按字段名替换。重编号 persist_renumber_adoption:1043–1078 已真实改变结构却给 reading_projection:nil；现 projection_refs 仅凭 reading_projection 非空才生成，state_trace_refs:2308–2341 不论实际阅读提示是否发出都从 decision.projection_hints 记录 hint id，event_order 又按 reading_projection 判，故同一效果链的可见提示与记录存在上述实证差异。不得将同名 hint、回执、StateTrace 非空或 Replay.complete 当作当前实际刷新合格。

前端 WorkspaceChat:1707–1718 对四种 reading projection type 才 invalidate readingProjectionQueryKey(context.workId)，此为真实只读刷新消费者，ReadingMode.tsx:26–38 / readingProjectionQuery.ts 使用 query cache 四态、staleTime Infinity、refetchOnMount always、失败 retry=false。重编号 actual result 无 projection_refs，**不会触发该明确 hint 消费分支**；新打开阅读器重取可能得到正确结果，尚未真实页面观察缓存滞留/多窗口重编号后刷新，不声称每次阅读都是旧内容。现 AU08-file-level-closure §2026-10-31 已登记四态只是缓存非源版本、真实故障恢复与代理/原生批次残余；本轮新增结构采纳真实提示缺口与现任务交叉，不重复创建 projection job/独立状态机，也不要求同步读取场景必须物化第二份正文。CP2 应以实际提交效果（含结构变化）/已有 version/ref 与真正读取消费者统一投影语义；正例、失败/回滚、非阅读 artifact、跨作品/会话共享刷新、正文与顺序/标题变化、旧缓存/重取/部分读取失败实际证据均须核。§57 跨会话对话消息不等于合法共享作品刷新，不取消 B46。章结构 title/outline/formatting/撤采纳等剩余未动态证明，B67/B80/B90 原责任保留。

### 58.3 RP07：现役 TraceWriter 正确记录派发资格，回放未完整恢复已有证据

VS-00E §9–10 要 evaluator unavailable 诚实降级，默认 replay 从持久 brief/finding/writer/evaluator/quality policy/status 重建解释；VS-00L §16.14/B91 实际执行计数不可用 session 请求数猜测，B39 证据使用按实际来源，ADR-0017/VS06 不调模型/不造状态。实际 TurnExecutionService:441 record_with_tool 调用携 execution_counts/brief/mission/writer/evaluator refs/quality/evidence_usage；TraceWriter.record_with_tool:156–249 按实际 tool_calls>0 区分 tool_dispatched vs pre-dispatch failure，保留请求/结果摘要与实际 registry/grant/版本、作者安全投影。原 B59 的 StepTracePersistence.persist 真实5个 flow 仍消费同 owner；不另建 trace/回放服务。实际 DialogueGateway.trace_to_attrs 持久结构化 DecisionTrace，InteractionLifecycle.call(:result) 持久 TurnResult 与 trace；trace_metadata(:130–181) 只取同 work/session/turn/trace_ref 的 assistant Interaction，再白名单投影 reply_record/frame_type/dialogue_goal/context_refs/has_context/frame_origin/goal_origin/model_interpretation_status。TraceReplayService 已恢复 tool summary、mission/memory_window 与 source reply/context，不能因缺字段断言全部来源遗失。

独立新隔离 DB probe：使用实际 TraceWriter.record_with_tool、真实 ToolRequest/ToolResult 类型、受控 metadata 的三态（not_dispatched tool_calls=0、dispatched_failure 1/unavailable、dispatched_quality 1/quality completed），然后实际 DialogueGateway.trace_to_attrs + InteractionLifecycle.call(:result) 同事务持久、真实 Repo 回读及 TraceReplayService.fetch_turn_report。非运行时夹具（无实际 Writer/Evaluator/Gateway/AgentRun 派发或 real run identity），三案均因缺 canonical runtime history 得到 honest partial/authoring_transcript，保留这一正证；不得把夹具的模型调用计数冒充实际 Provider 账。现 trace 判定：0为 tool_allowed、1为 tool_dispatched，真实 producer 区分正确；同 scope 的 context_refs 由 Interaction 补回。已有合成字段确实保存在实际 TurnResult JSON（逐键核），但 replay.trace_summary 未完整恢复：

- 三案共有：execution_counts、prose_execution_brief_ref、request_base_refs/request_observation_refs、used_context_refs/validation/provider_call_ref 缺于回放摘要。
- failure/unavailable：writer_provider_call_ref、quality_policy_action、quality_review_status 不在回放摘要。
- completed：上述再加 evaluator_provider_call_ref 不在回放摘要。

这不是持久原件全部丢失，也不证明真实 runtime 不能从别的权威 Provider/canonical/质量结果中取得等价证据；但当前 author replay summary 的可见合同存在受控实证差异，WorkspaceChat.openTraceDialog 成功时用 replay summary 替代初始 live summary（§57），不能仅凭 live trace 正确就签回放。CP2 先核实际 writer/evaluator/quality finding/brief/used-ref 与已提交 result/canonical/ProviderRun 同源绑定、现 B91 逐轮统计与 Why/Replay 消费者，不直接盲拷所有 live 字段或给历史伪造 provider ids、建立并行事实账。下一轮需沿真正 run-owned 输出对账、现 authoring history 与 provider activity 查询及权限/coverage，明确等价表达与缺证；保持 §51/52 质量证据、§55 F2 原反例不混同。实际 provider 未运行，未证明真实页面丢完整文学解释。读 TraceWriter 其余 actual decision/recovery/behavior/quality/mission 输出后续继续，不把一次受控 producer 代签全链。

### 58.4 EX03/08：其余作者动作、命令与真实读取入口静态对账（未全动态验证）

WorkspaceChannel 原完整文件仍在审，按实际入口角色而非单一 action_type 机械套同一判据。现已读 :221–280 普通输入/下一卷，:367–465 作者动作查回执/分流，:491–560 steer/普通 agent_command，:566–810 读与 export，:1004+ 真实 run scope，:1249–1640 action 分派，:1849–1918 fact inventory trigger，:2283+ 采纳及 :2527/2615+ run startup。实际 scope/预算/确认/采纳/回执既有正证与 §53/55/56/57/58 反例保留。尚待逐项查：

| 分支 | 当前实际责任/设计来源 | 本次处置与后续核查 |
|---|---|---|
| ordinary user_message、plan_next_volume | 真实输入/激活 session、B11A/VS00J 机械 volume scope | §58.1 真实跨 scope 拒绝；下一卷合法生成、历史只读/激活语义和 scope 快照继续 |
| agent_command、steer_submission、events_since | run work/session 绑定、B31/DS03/B91、只读补事件 | §54/56 原准入与重传版本缺口；当前 scoped tests；完整 pause/resume/cancel/旧命令和事件恢复逐项未签 |
| accept/discard/edit_then_accept、confirmation/revision | 现 AdoptionWorkflow、确认重新 gate 与 AuthorActionAdmission | §52/53/55/57/58 实证，不重复；确认/拒绝竞争、跨会话 pending/source scope、其余实际落库/回执待核 |
| author_budget_action 三固定及 next_steps/single_step 家族 | AgentRunService 当前授权 owner/B91 | 源版本与轮/step 授权、实际 receipt/broadcast 归现 B91，真实分支仍核 |
| adjudicate_finding | VS00F CP4c 档案报告裁决，非 turn available_actions | 实际 LedgerViewService.adjudicate 后记回执/广播；检查报告真实身份/版本/并发/失败事务，不要求虚构 turn action |
| start_full_review / start_fact_inventory | VS00F/VS00G 档案主动 run；fact finding 先由真实 active_finding 检 rule/proposed_disposition | **静态同源受理差异**：现两者直接 start_agent_run→start_bounded/durable，而非已批准 §16.10 的 start_author_action；ACK.turn_id 取 parent_turn_ref，未见稳定 receipt/source/child 回执，finding 路径先真实 adjudicate 再启动。须核面板作者真实来源（非伪造 offered turn）、合法原合同、同键重传/启动失败后 finding 处置/实际回执效果；未启动这些 run、未证实际重复或丢授权。现 VS00F/VS00G/UA01/B91 owner 原责任，非全部合并 R08。 |
| confirm/discard_assumption | VS00G CP5d、既有 AdoptionStatus 与真实 work/ref | 查实际 payload、版本、持久处置/失活会话、回执与 UI，未动态执行 |
| confirm/rewrite/discard chapter/planning_mission | WR01b/c ADR0024 S8/S9 设计态独立责任 | 真实 service/repo 与原测试对账，确认/改写/作废不能假作品采纳；本轮未执行这些动作 |
| merge_characters | AU12 实际角色身份归并，非 name 匹配 | 核原方案、授权源/版本与关联更新/回执，未执行 |
| 默认 DialogueGateway action | 方向选择/其它当前有效行为，旧同步工具确认已退役 | §56 单例错配，仍需全分支/旧无消费者协议与动作源 |
| archive/export/read/projection | work-specific scope 与只读作者面 | §58.1/2 实证；其它真实读取/导出/投影版本与结构/读范围继续，export 属真实文件操作，本轮未导出 |

不把从 source_turn_result 参数形状不同直接推为未授权：档案动作不是普通 turn offered action；但所有实际效果必须有独立真实作者来源与正确权威/版本/作用域，触发新 run 的操作仍须对照后来获批的原子受理义务，不能靠旧任务 done/临时兼容绕过。旧 B31/VS00F/G/B46/UA01 等实际有效裁决和原验收矩阵仍保留。

### 58.5 原全集与反向生产入口本轮具体核查记录

原90后端候选及先前反向发现文件不减少。对照初始413源码清单，本轮实际涉及以下12路径 SHA 均与原机械基线相同（6个原候选 I、6个从实际职责反向核 R，其中已在 §57 记录者不重复计新增）。每项为实际核查的分支而非整文件签收。

| 文件 | 类别 | 本轮核查的职责/证据与剩余 |
|---|---|---|
| application/adoption_boundary.ex | R | :350–375/427–438 generic decision/hint；§58.2，原其它 authority/freshness/confirmation 待按全调用链继续 |
| persistence/adoption_repository.ex | I | :99–180 transaction/persisted effect、:608–673 reading artifact/format；正文/结构实际效果；全部非阅读、scope/版本/失败回滚及重编号真实 receipt 其它路径继续 |
| application/reading_projection_service.ex | R | :35–42/237–258/278–321/360 chapter/TOC/坐标读取与 display；实际读取 scope，预览/摘要/plan source 全分支仍核 |
| persistence/reading_projection_repo.ex | R | :37–86/123–164/465–538 真实 accepted 章/字数/作用域，实际未采纳正文排除；其它 fact_inventory/summary/同名/版本/章节结构规则继续 |
| application/agent_run_flows/step_trace_persistence.ex | R | 全模块 B59 持久 owner 与5个调用点；后续核当前 flow 在真实最终结果事务前后是否重复/缺证 |
| application/blocked_decision_trace.ex | R | 真实阻断 trace 持久 owner 与实际函数路由；完整各 gate 反例尚未验证 |
| application/trace_writer.ex | R | :90–260 decision/tool/behavior、:367–421 provider/quality/evidence、:526–658 ToolTrace 摘要及现调用点；§58.3，recovery/真实 Writer 与 evaluator/field provenance 未签 |
| application/dialogue_gateway.ex | I | :18–99 trace persister/jsonable/attrs，实际持久接线；其余动作已退役入口与现实际消费待核 |
| persistence/interaction_lifecycle.ex | I | :42–73 result/trace 同事务、:130–181 metadata；§58.3 真持久对照；原 §55 作用域/重复效果继续 |
| application/trace_replay_service.ex | I | :35–78 merge 与 :150–230 report 摘要；§57/58 新证据与余项 |
| application/turn_execution_service.ex | I | :399–465 实际 writer/evaluator/evidence/trace 生产链、原§51/52；未核全部角色/拒收/中断/成本分支 |
| web/channels/workspace_channel.ex | I | §58.1/2/4 实际入口矩阵及 §57; 静态其余行动 producer 已定位，尚未每个动态链及上下文原文/安全/事务/源回执完整核 |

前端真实反向入口 readingProjectionQuery.ts、ReadingMode.tsx、readingProjection.ts（实际已读的 query/cache/四态/normalize 函数）、WorkspaceChat handleTurnResult、traceSummaryView/Interaction/trace source 已对照，不签全部 UI/导出/阅读模式；从设计21份中继续核 ADR0016、VS04 §5、UI44（全文读，实际核心 accepted/read-only/四态/显式预览与真实 source 尚有残余）、domain27 §7.3/12–13、AU08 原任务和 VS00E §10、UI43 panel 动作；21份及254设计文件的剩余有效条款仍待。当前尚未完成 §43.3 的原270任务、实现90/19/2、反向全集、验证全部义务分母与实际验收。不得以本表作为已全量审完或收口依据。

### 58.6 回归与证据

当前独立 regression-db、umbrella 根复跑11个原测试文件：novel_persistence reading_projection_repo 19/0；novel_application trace_writer/reading_projection_service/adoption_boundary/adoption_workflow 68/0；novel_web plan_next_volume/renumber_recompute/work_profile/steer_binding/scoped_events/agent_events 20/0；共 **107 tests, 0 failures**（seed535105）。frontend readingProjection/readingProjectionQuery/schemas 3文件 **41/0**。实际 Channel probe 1/0 是观察链成功，不代表发现的跨 scope/刷新缺口通过。两次独立 probe 均成功，原产品/测试不改、未调用外部模型或真实页面、无作者数据/全量工程门禁。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-surface-03-20261127/`：baseline-head.txt SHA256 d14ec345101d92d7eb1b8ece993661fa8b3eecde804a0593781e3d00e114fbc8；projection-channel-probe.exs 176144861d1964ff7d350bc2a043db8ca69a36fc3af32653a9e964515a7b777a、.log 4f7a8fda226fdb1836ece452628534d924feff1a5317d909cd47c03b94548a3a、isolated-db/projection-channel-results.json 6ef87e10ca59a141f8fec424fd0e9468b1dd19d864ca6ddd4345511fc482b5de、projection-channel-db-readback.json 3aae507bfd37c1bc7946a80d48ba22048f165d3ebb5f68b83088b611f36f7181、isolated-db/projection-channel-01-snapshot.sqlite3 0739e713680cfd5be7831e8a2742e169d34bd39e91c9646905de2e89f723fa5c；trace-writer-replay-probe.exs 4ffbe3a109c586e33b396eb4bbc27d511fecaba09eb32cfed8b1d4d859568d5d、.log e52dce9ab8cec0469fe9d2b5367516d9ac52b0a25c8a3fbf85eb9d36fac89a04、isolated-db/trace-writer-replay-results.json cd143be3b84ac59fe2f8f53244f235ab2030ae69038f6288b4a65cc5d73d4182；projection-regression.log 0fe69e1bfa56b2cae5445477615e6a84bf2972ba732dc7ff972f48a46187e2f3、reading-view-regression.log afb2c5e76735beec6a4984ee5daa614ee67114f5ec5a92bfc644915da429b25d。

**接续裁决：继续原定全集逐项交叉审查。** RP05 真实 get_toc 与 scope 差异、RP06 真实正文正证/重编号缺刷新/同 hint ID 角色差异、RP07 受控真实持久 writer/quality/evidence 回放投影缺字段、其余 panel action 原子受理的静态差异已登记。原任务 B46/AU03/AU07/AU08/B11A/B31/B43/B47/B58/B59/B67/B80/B81/B89/B90/B91/VS00F/G 等保持；剩余具体 Channel/action producer、TraceWriter 真实 run-owned 来源/实际回放、UI/卡片/读取/设计任务验证全量继续。§43.3 退出条件尚未满足，CP0/CP1 未签、R08 doing/NOT PASS、历史9/12，CP2前不实施，不提前收口。

## 59. 档案作者动作、真实运行身份与审读裁决效果交叉审查（2026-11-27）

基线 `6fdd729e4e2ec95cd010331b2f3bd91946e20e13`，clean/ahead57。继续 §43.3 原全集、§58.4 档案动作分支与 §55/57/58 运行受理/trace/replay。先依据 VS-00L §16.10、UA-01 F2、ADR-0027/0035、VS-00F §3.2/3.3 I-L2/I-L4、VS-00G §3.3/CP4/触发C、AU13/14 和既有 B81/B91 核真实作者意图、运行、效果及恢复；档案面发起动作的合法来源不是虚构普通 turn available_actions。只审计，不改产品，不重复立项。

### 59.1 PA01：同一档案作者动作真实重复启动

独立 probe v3 从当前 umbrella 根启动真实 Phoenix.ChannelTest transport、WorkspaceChannel、AgentRunService/Server、Gateway、实际 SQLite 迁移及持久化。两组独立作品/活动 session 均有一个真实 ACCEPTED 正文章/摘要；盘点复用现测试 CaptureProvider 注册到真实 provider 执行入口，返回一条受控 world_rule_seed JSON，无外部 HTTP/付费模型、无真实作者数据。全书审读按现机械计划正常执行（0 Provider）；该组实际扫描无 findings，按现 materialize_from_scan 合法返回 no_findings、不产生报告，不将其当成重复报告写入证据。设定盘点实际调用同一受控 Provider（每次1），候选均 tentative，未采纳。每组第一次提交并等待真实持久终态后读取该运行结果；原 action_id/idempotency_key/source/payload 重传，再以新 action_id/新 key 提交同类新动作；每次独立等待真实终态。所有输入经真实 Channel.push author_action，不伪造 socket assigns。

| 同一组真实作者动作 | start_full_review | start_fact_inventory |
|---|---|---|
| 首次提交 | run A，completed | run A，completed |
| 完全相同动作/幂等键重传 | **run B，completed** | **run B，completed** |
| 不同 action_id/key 的新操作 | run C，completed | run C，completed |
| 实际持久 AgentRun 数 | 3 | 3 |
| 持久 author_action_receipt / user Interaction | 0 / 0 | 0 / 0 |
| ProviderRun 数 | 0（机械执行） | 3（每次1） |
| 作品 Mutation | 0 | 0 |

真实 ACK 6次均 `received=true,action_status=running,run_id=<各自运行>,turn_id=panel`，无 receipt/source/真实子结果绑定。合法新操作应能建立新 run，重传原操作必须回原 receipt/current run/results、不得再次消耗 Provider/重复物化。不同动作不应该因相同 panel 身份被合并。真实根因：StructurePanel.tsx:1038–1064/1844–1887 传 source_turn_ref="panel"、真实 action_id 与客户端幂等键；WorkspaceChannel:1434–1549 创建 run_spec_for_profile 并直接 start_agent_run→start_bounded/durable，不消费已批准的 AuthorActionAdmission。DialoguePlanningService:160–194/354–383 取 input.turn_id 作为 run.parent_turn_ref/goal.source_ref，trigger nil；AgentRun.normalize_trigger(nil)→nil；TurnInteractionService.receive_input:49–71 仅 user_message trigger 才持久接收，非此分支直接返回 duplicate? false。AgentRunService:137–174 的 global lock 只能串行启动，并不提供幂等受理；此次同键重传实际执行两次，非仅静态疑虑。现 B71/§55 的统一作者动作受理路径具有原正确机制，须复用真实 source surface/action/receipt/run 归属，不能伪造 author_input 或新增 panel receipt 表、不能仅靠按钮防连点。VS00F/G 原面板输入保留，非所有旧代码或完整能力建设并入 B87。

### 59.2 PA02：合法独立 run 仍共用结果身份，实际历史覆盖

§59.1 中三次独立 run 每次结束后立即用 InteractionLifecycle.receipt_results(work,session,run_id) 读取当时已持久真实结果。独立 WAL-aware backup→immutable SQLite 查询验证最终：
- 全书审读每次真实结果 turn_id=`panel:agent:ledger_reconcile`，最终同 work/session 仅1条 assistant Interaction，归第三次 run。
- 盘点每次真实结果 turn_id=`panel:agent:inventory:1`，三次各自一条不同 artifact id（as_inventory_mwxw7lfh_h / as_inventory_mwxw7lgh_s / as_inventory_mwxw7li7_13），最终仅1条 assistant Interaction，归第三次 run/最后一批候选。
- 每组3个 AgentRun 仍存在，盘点3个 ProviderRun 均有真实独立 agent_run_id；结论仅为**持久会话结果槽实际覆盖**，不声称全库早期 provider/run/event/候选相关事实均已被删除。对照前次采集与最后 readback 的 exact result/run refs 已保留。

实际 AgentRunFlows.FactInventory.inventory_turn_id:651 及 LedgerReconciliation 的 TurnBinding.bind(run,"ledger_reconcile") 使用同 parent 派生固定结果 id，所有面板运行 parent="panel"，goal_version=1。InteractionLifecycle.identity:301 使用 work/session/turn/role/version，不含 run；:42–73 结果 on_conflict replace content/updated_at 实际覆盖同槽。该设计本来服务真实稳定输入/同一结果更新，不能直接修改全局 identity 把所有 result 变 run 私有并破坏 canonical 主线。首因是将发起表面/动作/来源/运行/结果身份混同；优先复用 UA01/B01/VS00L §16.10 真正 source_surface_ref、稳定 action admission 和已有 run/step/turn 绑定 owner。不得把每次重传生成新 turn id 当解决；同语义重传要复用、不同已授权动作结果必须不冲突、历史读/候选可见/Why/run replay 同源。修复前需核其它面板/结构化动作、独立会话/多窗口、真实新动作、失败结果、绑定与恢复全入口，不回写历史证据或清理作者数据。与 §55 F2 identity、§56 UI03、§57 会话边界及 B81 canonical 交叉对账；CP2 前不实施。

### 59.3 PA03：finding 触发的盘点失败，原动作无可恢复回执

独立第三作品/活动 session，实际无可用已采纳材料，持久真实 TENTATIVE R5 report，唯一未处置 finding=protagonist_undermaterialized/proposed_disposition=revise_design。经真实 Channel：
1. 同 report/index 但 client rule=arc_stalled → error finding_rule_mismatch，实际 report 仍 TENTATIVE、未处置（正确拒绝）。
2. 正确 finding payload/稳定 idempotency_key → accepted transport ACK running，真实报告 finding 先记 revise_design、report 转 ACCEPTED；真实 inventory run failed（材料缺失、0 Provider、0候选、0 Mutation），最终 failure TurnResult.turn_id=panel。
3. 原动作完整重传 → error report_not_active/ACCEPTED，无第二 run，仍0 receipt。实际 report ACCEPTED 是全部条目作者裁决完成，并不等价盘点已成功；原 disposition 是作者合法表达，不应仅因运行后续失败抹去。问题在真实处置、受理 run、失败/已提交结果之间无可恢复稳定绑定；不能以拒绝所有重传证明幂等成功，不能迫使作者重新裁决另一份报告或伪造报告/材料。后续作者显式重试新操作是否允许/如何引用原失败运行依现恢复合同裁决；本次没有模拟进程丢失、启动提交失败或实模故障，不冒称已测。

源 WorkspaceChannel.prepare_fact_inventory_trigger:1849–1910 先 active_finding 校验真实规则与 proposed disposition，再 LedgerViewService.adjudicate 记 report，返回 trigger 后另起 run；旧 VS00G CP4c 明确先记 revise_design 再启动，是合法业务先后，但后续获批 §16.10 必须原子记录真实作者动作与初始 run 启动资格，且受理后的失败结果可复查/幂等恢复。须明确哪部分同事务承诺、哪部分运行后续可失败，不能用大事务包外部 Provider 或加第二张 obligation 表。复用现 AuthorActionReceipt/报告真实 disposition/原 run facts，非替换 VS00F 四枚举。

特别保留触发C 既有批准：FactInventoryProposal.rebind_author_payload:175–198 针对带 proposal_ref 的同作品 R5 提议重绑最新未处置报告，原 VS00G 2026-11-01 §触发C CP1 已有 native business-replay-08 13/13（重复审读不重提、原提议保留关闭、服务端重绑最新 report、关闭后不重提）。不得将所有合法重绑误判为 source mismatch。需进一步核真实 proposal 持久源/动作资格、同 work+rule 语义、不同 report/index/已处置提议与错误 ref，以及与统一受理绑定的一致性。本轮正例 panel finding 不带 proposal_ref，未动态验触发C 重绑；原证据保持，§43–45 盘点材料/种类/覆盖旧缺口不回签。

### 59.4 PA04：账面裁决与报告处置实际半提交

独立判据：VS00F §3.3/I-L2，accept_drift 对明确存在的有效 arc STALLED 条目表达真实作者知情接受，既有 LedgerEntry.adjudicate 产生合法 DRIFTED/revision+1，报告处置与实际效果须一致；并非所有 finding 都有 entry 或可转移目标（原允许仅记录处置的情形保留），不能以业务允许 no-op 掩盖真实存储失败。真实 LedgerAdjudicationService.adjudicate:58–83 顺序 apply_disposition→record_disposition；:130–159 accept_drift 分支对已存在可转换条目调用 persist(adjudicated,deps.ledger_repo) 后**忽略返回值**，继续 {:ok,:applied}；随后另行 ReconciliationReportRepo.update_findings，未见统一外事务。实际 LedgerRepository.upsert 有自己 revision 校验/事务，ReconciliationReportRepo.update_findings 有 schema 状态保护，正确局部机制必须保留。

隔离库 probe 使用实际 Work/LedgerRepository.upsert/ReportRepo.insert_superseding，三组独立真实 STALLED/rev1/ACCEPTED ledger 与 TENTATIVE report，真实 service 及现 persistence_deps；仅在两负例一个已存在的端口注入明确返回错误（ledger upsert 返回真实可能的 stale_ledger_revision；report update 返回 audit_report_write_failed），其它端口实际 Repo，不改原源码或测试。实际回读与 immutable 快照：

| 受控情况 | service 返回 | 持久 ledger | report/finding |
|---|---|---|---|
| 正常 | ok | DRIFTED rev2 | ACCEPTED / accept_drift |
| ledger 返回失败 | **ok** | STALLED rev1 | **ACCEPTED / accept_drift** |
| report 返回失败 | error | **DRIFTED rev2** | TENTATIVE / 未处置 |

证实当前实际业务编排不能在既有端口失败时保持作者裁决效果一致，不是已模拟真实磁盘故障/竞争时序/Channel 前端。与 CA07/F2 共性是实际效果/作者受理/结果，业务 owner 仍 VS00F、LedgerAdjudicationService、LedgerRepository、ReportRepo。后续以现权威写入事务、版本冲突、持久 receipt/effect refs 和明确错误语义收敛；不是给每个分支独立防重/吞错误或强行建表。全部四枚举、entry 不存在合法处置、stale report、同 finding 不同动作、并发改账/报告、dismiss Experience Engine 和 revise_* 后续候选源、ApprovalRecord 与已存在实际维护原边界仍需继续逐条核，不能凭现旧四枚举 tests 或回执证明完整作者效果。

### 59.5 RP08：两类真实 run 的持久结果没有可用的 DecisionTrace

§59.1/3 每次真实终态先读当时已提交 TurnResult 并以实际 TraceReplayService.fetch_turn_report(work,session,turn) 查询，7个运行结果均无对应 scoped DecisionTrace，返回 trace_not_found。最终独立 DB 亦零 decision_traces（该3组 scope）。现 FactInventory.build_turn_result:311–357 构造 ToolResult 和极小 trace_summary（tool_result_id、writer_provider_call_ref、context_refs）；实际 trace_summary 保留 B91 execution_count_scope/execution_counts 正证、truthfulness 明确零 production_write；但没有真实 DecisionTrace/registry snapshot/trace_ref 的 replay 入口。LedgerReconciliation 的 result:366–406 构造事实叙述及 tool_result 状态，再 attach proposal，实际仅 execution counts 的 trace_summary；机械审读真实 0 provider，明确2项规则因缺数据/端口未执行，不把 no_findings 说成全书无问题，这一正证保留。失败 inventory 的 generic recovery result 仅 decision_type/no_write_reason，无可用 trace。真实 scope/结果尚有 §59.2 覆盖，不能把后来查回的最后一次结果当早期 run 的证明。

AU07-I1/2/8、VS06、VS00F I-L4/B27 规则覆盖、VS00G source/evidence、UA01 F2 与 B59 step trace persistence 须继续核实际已提交 trace/canonical/provider/observation 的等价事实与作者读取路径；工具输出中 trace_refs 字符串不等于真实 trace 已持久。机械审读是否有独立必要 DecisionTrace 或明确缺失原因、coverage 真实可见性、report source/ref 与同 scope 回放，不由内部完整日志代替作者解释，不为所有机械步骤增加模型调用。当前有实际历史缺口，不宣称所有真实 writer/evaluator 回放已审核完。上一轮 RP07（受控 trace writer 字段）与本轮两个实际特殊 profile producer 的不同问题关联，仍需逐一核其他 run-owned TraceWriter 真实链、B91 真实 usage/Why/回放与原9类角色。

### 59.6 文件/设计/任务/验证继续对账

从 §43 原413源码及90候选 union 核本轮实际相关15条路径，全部 SHA 与原机械基线一致（8 I + 7 R，其中先前已记录路径不重复计新增）。本次实质核到的限定锚点/余项如下，非整文件审计完成：

| 实际路径 | 分类 | 本轮核查及剩余 |
|---|---|---|
| application/agent_run_flows/fact_inventory.ex | I | :191–267/:311–357/:651 真材料/执行/结果身份/trace，§59.1–3/5；已证原材料覆盖/种类与假定分支仍核 |
| application/agent_run_flows/ledger_reconciliation.ex | I | 机械计划、:366–406 实际结果和 proposal，真实三次运行与 zero Provider；report 非空/失败/覆盖记录完整链继续 |
| application/agent_run_service.ex | R | :25–125/:137–174 两种受理 owner 与启动，PA01；其它 lifecycle/recovery/commands/receipt 仍核 |
| application/dialogue_planning_service.ex | I | :160–206/:354–383 profile run/trigger/source，PA01–02；其它真实 profile/source/goal/authority 不关闭 |
| application/fact_inventory_proposal.ex | R | :1–198 proposal/dedup/rebind、:200–242 target/available action，原批准重绑保留；真实 author source/最新绑定与处置后恢复继续 |
| application/ledger_adjudication_service.ex | R | :58–159/:181–228 active_finding/disposition/effect/record/deps，PA03/04；其余枚举与 approval/experience/source/竞争 |
| application/ledger_reconciliation_service.ex | I | :1–72 scan、:140–186 no_findings/report 物化，真实 review 正证；所有规则与 coverage/故障/持久报告证据继续 |
| application/ledger_view_service.ex | R | :16–45 读模型/真实处置入口复用，PA03/04；档案 DTO/权限、作者身份、来源其余分支 |
| application/turn_interaction_service.ex | I | :49–71/:337–346 receive_input/trigger/source scope；PA01，原§55/58事务正证及其它结果调用/恢复 |
| domain/agent_run.ex | R | :201–232/350–365 trigger normalize/source/goal；原§54 权限/运行合同仍待完整 |
| domain/ledger_reconciliation.ex | R | 原规则 owner 与 mechanical scan consumer，未逐条核全部规则算法 |
| persistence/interaction_lifecycle.ex | I | :42–73/:185–270/:301–313 result identity/receipt；PA02，原其它合法重传/多版本/实际 canonical |
| persistence/ledger_repository.ex | I | :1–132 work/revision/upsert、PA04 正负；其它排序/并发/维护/版本/证据分支 |
| persistence/reconciliation_report_repo.ex | R | :29–55/:72–156 superseding/active/read/update，PA03/04；真实 report revision/原子处置/冲突及 no_findings |
| web/channels/workspace_channel.ex | I | :1385–1549/:1819–1918/:2615–2656 panel/trigger/start/ACK，§58.4 两处静态差异升级为真实反例；其它作者动作、scope/confirmation/commands/实际 UI 仍逐项审 |

前端实际 StructurePanel.tsx:1038–1064/:1844–1887 面板真实动作身份/ACK 后关闭与 finding 处置状态；factInventoryProposal.ts/workbenchActions.ts/authorActionSubmission.ts/WorkspaceChat 的面板与对话提议不同消费责任未全部核，不把用户未见或重复错误归给 UI 测试。

已核设计：VS-00L §16.10 真受理、UA01 F2、ADR0027/0035、VS00F §3.2/3.3/I-L2/I-L4、VS00G §3.3/CP4/触发C、UI43 panel、AU07/13/14 原任务。VS00F 原 revise_prose 复用 VS00E scoped sibling/re-gate、accept_drift、dismiss→Experience/ApprovalRecord、决定面真实来源义务继续核真实实现及 B68；不因原草案提对象直接新建、不将原 B89/B91/VS00F/G 额外所有能力并入 B87。未完成原254设计/270任务/90+实际反向后端/19+前端/2 Rust/验证全集、9模型响应家族全分支和域⑥真实验收。不能按这15路径或发现个数计算完工比。

### 59.7 实际回归与证据

当前独立 regression-db，从 umbrella 根复跑原9测试文件：novel_persistence reconciliation_report_repo/ledger_repository 14/0；novel_application fact_inventory_execution/proposal/run/service、ledger_reconciliation_run、ledger_adjudication_service 40/0；novel_web workspace_channel_v3 46/0，合计 **100 tests, 0 failures**（seed496982）。本轮真实 Channel/Run probe 与故障注入 probe 成功输出实证，反例判据仍 NOT PASS；原正证/原测试不能代签 §59。第一版探针把 AgentRunRecord.id 错当 run_id 查询失败，第二版独立池资源不足导致后续 Channel join 失败；第三版修正仅隔离测试环境的 pool_size=32、释放 test Channel、独立新 partition，原错误日志保留，**不作为产品反例**。Provider 使用本地 CaptureProvider，未真实外部模型/原生 UI/全量工程门禁/作者数据。无应用源码或原测试修改。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-surface-04-20261127/`：baseline-head.txt SHA256 c21b852c7d3b204af87e08920fc130e907211c0f71c33103fcc327df713fdcac；panel-action-probe-v3.exs 0e3bf793aafeac1d5a5d95fabe8d5b8898b9bfeb331a9357a2b4994628a8c919、.log 5f2f290926895967056a79e1835254b6d7475d349b0ce8e4c1db5e45cd8324dc、isolated-db/panel-action-results-v3.json cb1e9882fd6c79aa31534acfbf10bc9c22243b500412eb2863e3ec9f8e6d2cf4、panel-action-db-readback.json b3c60662bd882d2b8aa17937c5b4e9d822b2ce1015ad715b1f9465b9bb841cae、补充实际 agent_run_id 关联 panel-action-lineage-readback.json e5deee058c90d96ee12d03df636335b7253e95bc0ac227a9f594982ab9cfaa39、isolated-db/panel-action-03-snapshot.sqlite3 c0dbf8b3d969c2f19bc6609e510050415f3d11aedb36e2253cdcf562908b85eb；adjudication-effect-probe.exs d94f1f4d5054ee6a8f14528f679126d09e07897e5117a86a5abca6eb1bfbd9fb、.log 454571549e96af32298e09fdec6b7397f74d35dc3b3245d3cfc64969bbdbb2d1、isolated-db/adjudication-effect-results.json a58aa7a0d3873e35a583f83a0ceef39586cd5483484c003bc54295534bf077b0、adjudication-effect-db-readback.json 90f28a2cc53dbbdf502b648f5d8df795aa948d6a080bc766b064e36db86ac300、isolated-db/adjudication-effect-01-snapshot.sqlite3 15b9fbe88581c15463e0ab1bc3c28e33a8d0a103a19002812dfa0e0a7e191024；panel-regression.log 77b184f17f3ad2a48a02c76c86f8c59e261f5d741809c055d6dcda9aec375d3a。

**接续裁决：继续原定全集逐项交叉审查。** PA01/02/03 实际受理重复/会话结果覆盖/finding 后续失败无法原动作恢复，PA04 受控端口真实半提交，RP08 两类实际 run 缺回放 trace；保留 VS00G 原批准提议重绑及正确 scoped finding、机械审读不调模型、盘点 tentative、正常账面裁决正证。继续其它 panel 作者动作（assumption/mission/merge/confirmation/budget）、其余真 run-owned trace/各 profile/真实回放与前端及原设计/任务/验证全集，不缩小 §43.3、不提前进入 CP2。R08 doing/NOT PASS、历史9/12，CP0/CP1 未签。

## 60. 档案使命/假定/角色归并裁决的对象身份与回执交叉审查（2026-11-27）

基线 `30265fb1d78ab61f6d40d5f02f5032e528518aff`，clean/ahead58。继续 §43.3 原全集与 §58.4/§59 剩余档案动作。以 VS-00E §16.8/16.10、ADR-0024 S8/S9、WR01b/c、VS-00G CP5d、AU12 character-identity-merge、AU03-C4、VS-00L §16.10 已批准的受理/真实效果边界为判据，区分实际作者裁决对象、一次独立操作、重传、会话作用域与共享作品档案；不把现 UI 固定键或旧绿测试当作正确性来源。不实施修复，不扩建独立回执体系。

### 60.1 PA05：使命确认绑定章节/作品而非被作者看到的使命

隔离新 SQLite、真实迁移、真实 WorkspaceChannel join/push、真实 chapter/planning mission decision service + repo。分别建立两个独立作品/活动会话及真实章，以现 `put_tentative` 写入 model-a，在该连接中先读取原对象（探针直接从 repo 读，非实际页面），再用合法暂定替换入口写入 model-b（模拟两次推导交错，**未真实调用模型**）；随后发送与当前 StructurePanel 完全同形的确认动作，chapter_ref/作品 scope 正确但没有 mission_id。

| 独立组 | 作者最初读到 | 提交时现存 | 实际确认 |
|---|---|---|---|
| chapter | model-a | model-b | model-b → CONFIRMED / source=author |
| planning | model-a | model-b | model-b → CONFIRMED / source=author |

真实 ACK applied；同键重传返回 mission_not_tentative；再以 `put_tentative` 尝试新模型使命，现 repo 返回 author_version_kept，作者版未被覆盖（I-M6 正证，也说明错误归为作者版后的持续影响）。现 WR01b T4、ADR-0024 S8、VS-00E §16.8明确只带 chapter_ref；S9/§16.10 更明确 work 级 payload 无 ref。**不是声称现代码漏实现原 payload 字段**；现代码符合该旧窄形状，但交叉审查证实该形状不足以表达作者到底裁决哪一版使命，与作者主权、真实来源、同次动作效果的上位目标存在差距。先修订责任层设计而非给应用补猜测校验。后续依据现 mission_id/作者版语义/实际读投影及 action receipt 收敛；需要核真实推导替换、作者编辑窗口、冲突与可见重新裁决，不能默认另建使命版本表或全局乐观锁。模型暂定允许替换、作者版不覆盖、作废让下次重新推导的已拍板业务语义均保留。

### 60.2 PA06：使命动作未区分一次操作与旧键重复使用

两组均采用 StructurePanel 当前实际 action_id/idempotency_key 生成规则（:443–495，confirm/rewrite/discard + chapter.id/workId，固定 source_turn_ref=panel），在真实 Channel 取得响应后读回 repo：
- 同一改写动作/相同内容、同 key 重传，实际生成另一 cm_author_* mission_id；原改写与第二次改写均 applied。
- 同 key 不同 statement 的另一次提交同样 applied，再产生独立 mission_id/作者版内容。**新作者编辑应允许**；现 UI 以目标+动作类型固定 key，本就不能区分合法新编辑和旧动作重传，不能直接施加“永久同键冲突”使后续合法编辑失效。需先核一次操作的稳定身份与版本。
- 作废作者版成功后 repo 当前为空；按原作废语义以现 put_tentative 写入新 model-c，再完整重传原作废动作，实际新 model-c 被删除，ACK applied。该反例不是重复操作返回相同状态，而是旧授权对另一使命产生新的真实效果。
- 初次确认的合法状态/作者版保留、首次作者改写换 id、首次作废删键都符合原业务；旧任务 WR01b/c 状态机测试只覆盖这些情况，不能代签重传/对象版本。

WorkspaceChannel:1694–1710 对 confirm/discard 忽略 payload 其余字段；ChapterMissionDecisionService/PlanningMissionDecisionService 的 rewrite 只规范 statement/advance/avoid；两 Repo confirm 从当前 TENTATIVE 读取并写作者版、rewrite 当前对象生成作者版、discard 删除当前存在使命。:1712–1779 成功分支直接 ACK，没有记入现 remember_action_result/ActionIdempotencyService.record。前置统一 lookup 对未曾记录的动作只能 miss。真实隔离 DB 该两组零 author_action_receipts/Interaction/DecisionTrace；业务设计态实际改变，不应因 Mutation=0 就判断未产生效果。现 §16.10 的触发新 run 原子受理契约不能机械套成使命每次裁决都启动 run，但稳定动作语义、真实结果可重放、作者主体与对象版本原则须与原 WR01b/c 一起明确适用范围。普通短事务复用现 receipt/真实 effect 与现状态 owner，不为命令另建执行状态机。还需核并发模型结果提交/作者裁决、真实持久失败、读写一致性、已完成同动作不同网络回执以及版本与后续创作注入（I-M6/I-M7）；本轮未验证真实并发竞争。

### 60.3 PA07：假定确认实际成功，但重传无法恢复原结果

第三作品经 AssumptionRepo.materialize_character 真实建立 TENTATIVE + AI_ASSUMPTION + provisional_active 的行；另一作品独立假定作 scope 对照。真实 Channel confirm_assumption：
- 跨作品 character_ref → assumption_not_found，拒绝，正确隔离。
- 本作品确认成功 → 原行 ACCEPTED，provisional_active=false（就地转正，符合 VS-00G CP5d）。
- 完全同 action_id/key/payload 重传 → assumption_not_found，无原成功回执；另一个明确 discard 已转正对象也拒绝，此处保持不允许将正式角色通过假定否决入口回退的正确状态资格。
- 无重复角色物化/额外 canon 行。本次不能把重传失败等同于重复写入，但已证真实状态与动作恢复反馈不一致，作者可能在 ACK 丢失后无法判断到底完成没有。

AssumptionService→AssumptionRepo.confirm_character/discard_character/get_assumption (:137–172) 按 work/id/TENTATIVE/AI_ASSUMPTION 校验，保留这条正确资格；Channel :1780–1817 成功直接 ACK 无持久 receipt。当前 UI StructurePanel:372–397 以 decision-assumption-id 固定 key。后续核合法否决/复活与实际对象更新、事务失败与重传、原提案采纳/假定转正是否共享权威；不取消既有暂定→确认状态守卫，也不把业务 no-op 当成功重放。原 VS00G/AU14 原任务保持。

### 60.4 PA08：角色归并同键异语义可实际改变另一角色

独立第四作品，三条 ACCEPTED 角色 Source、Target、Third，另有独立作品角色作为负对照。实际 Channel merge_characters 路由 CharacterIdentityService→CharacterMergeRepo：
- 跨作品 source 拒绝 character_not_found，自合并拒绝 cannot_merge_self（正证）。
- 初次合法 Source→Target 保留 Target 主名，aliases 吸收 Source，Source 状态 SUPERSEDED（原 AU12 设计正确）。
- 原 action_id/idempotency_key/payload 完整重传拒绝 source_not_mergeable，原已成功效果未再次写入；无稳定成功回执。
- **原 key 不变，仅把 payload.source_ref 换为仍有效的 Third，实际成功把 Third 归并到 Target，Third SUPERSEDED，Target aliases=["Source","Third"]**。第二次操作是同 key 异语义控制样例，并非真实页面会故意构造该 payload；确证 Channel 当前未绑定原动作语义，不能当成正常新授权。若用户明确另一次独立归并，须新操作身份并保留合法效果，不禁止业务继续使用。
- 本轮未设置 arc 条目，不宣称弧光账迁移/归并已完整动态覆盖；原 CharacterMergeRepo Ecto.Multi 原子更新 target/source/arc，原测试保留。实际归并后不改正文/章摘要，本 probe 未执行这些关联操作且无 Mutation/Provider，不把零 Mutation 当作零业务写入。AU12 §3 明确原面板动作幂等靠 author_action receipt，但实际 :1659–1693 成功回执直接返回 target/superseded_ref，无调用记账。现机制已有稳定 work/session/source/action/key lookup 与语义摘要，不另造角色专用 receipt/防重表。

仍需核 keep_name 的合法集合（现 service normalize 任意其它值到 target 的历史边界）、真实角色对象/版本、同源/目标并发修改、弧光账归并与各历史 ref/alias 消费者；不能据本次局部身份反例否定已证业务事务。

### 60.5 PA09：已退出连接仍能修改作品共享使命，scope 义务待裁决

两使命组在前述操作后以真实 put_tentative 写 model-d，再使用 WorkSessionRepo.create_active 建新 session；原已 join 的旧连接对应数据库 session 实际 EXITED，仍从该旧连接发改写。两组真实 ACK applied，读回使命均变为 AUTHOR_EDITED/"From exited connection"，新活动会话和旧 EXITED 状态未互换。WorkspaceChannel.join/:120–140 取得 read_only 用于恢复日志，assign 未持久保存该资格；:367–455 通用动作 lookup/miss 分派未在此验证当前 session ACTIVE；各 mission 服务按 work/章而非会话校验。证据是**旧真实连接仍可改变作品级设计态**，不是已证历史 transcript 写入或真实作者旧页面仍显示按钮。

AU03-C4 明确历史 transcript 只读、不恢复旧 action/confirmation、不能在原历史 turn 继续写入，同时当前作品侧栏仍显示最新背景；S8/S9 属作品共享档案动作，不等价于旧对话 turn 动作。不能把该反例直接升级为“所有历史查看期间共享档案编辑必须禁止”，也不能因 work-scoped 就让旧、迟到的授权自动对当前版本生效。需核档案编辑是否允许在历史查看时、新会话激活与旧连接生命周期、真实当前作用域/目标版本，以及明确合法作者动作与旧授权重传的区别。现 UI 只读/切换行为及双窗口延迟矩阵未执行；后续依据已批准的具体边界作设计裁决，不加笼统 session ACTIVE if 误伤合法跨会话 B46/共享档案能力。

### 60.6 文件、设计、任务与未核义务

从原413源码清单核本轮13实际后端路径字节 SHA 均与 §43 初始机械基线一致（原90候选中2 I，反向11 R，已记录路径不重复计新增）；具体已审锚点：
| 文件 | 类别 | 本轮核查与余项 |
|---|---|---|
| web/channels/workspace_channel.ex | I | :367–455/:1549–1817/:2351+，四类真实动作与 scope/receipt，PA05–09；其它命令/回执/真实 producer 继续 |
| application/assumption_service.ex | I | :23–44 委托真实 assumption repo 与 DTO；假定生命周期及来源仍核 |
| application/chapter_mission_decision_service.ex | R | confirm/rewrite/discard 及 payload normalize，现役 S8；对象版本/重传无实际绑定 |
| application/planning_mission_decision_service.ex | R | S9 同责现接口与规范字段；工作级合法 scope/恢复待核 |
| application/character_identity_service.ex | R | :27–41 work/refs→merge，keep_name 默认；合法名称意图/真实 source 继续 |
| persistence/assumption_repo.ex | R | :137–172 状态/工作身份/当前可用性，PA07 正反证；物化/复活/关联全分支继续 |
| persistence/chapter_mission_repo.ex | R | :33–117/:128–157 真实暂定替换/作者版保留/确认改写作废，PA05/06；并发/结果提交仍核 |
| persistence/planning_mission_repo.ex | R | :25–104 同型真实读写、作者版守卫；PA05/06，后续规划消费核 |
| persistence/character_merge_repo.ex | R | :27–140 scoped fetch/Ecto.Multi source/target/arc，PA08；arc 及所有 ref/版本并发仍核 |
| domain/chapter_mission.ex | R | 现 mission_id/from_author/持久 shape 及原 I-M1–7；完整 model source/实际材料约束待续 |
| domain/character_identity.ex | R | 现 merge_plan/absorb_arc_plan 的真实 repo consumer，源/目标资格、arc 全规则仍核 |
| application/action_idempotency_service.ex | R | :20–39 lookup 与 record owner、原 §55/57；上述短动作不记录，实际其它 action 的完整接线/历史语义继续 |
| persistence/author_action_receipt_repo.ex | R | 现 receipt owner 与原7类查重、当前专项正证；未创建新表，短动作效果事务与 receipt 查回全部核 |

前端真实 StructurePanel.tsx:372–397/443–495/799–837 显式作者动作、固定对象+动作键、源 panel、ACK 后刷新/关闭；未核全部 editor/失活/跨窗口异步与 action transport recovery。原设计 S8/S9 的窄 payload 是旧已批准合同，PA05/06 必须从作者主权/真实动作目标修订设计责任层；原 WR01b/c T1–7 与历史 Tauri PASS 保留；AU12 原归并幂等义务缺失实证，VS00G CP5d 就地转正正证与回执缺口，AU03 C4 与共享档案授权区分待核。原 §59/58 证据不重复立项。原254设计/270任务/90+反向后端/19+前端/2Rust、9响应家族与验证资产尚未全量核查，CP0/CP1 不签。

### 60.7 实际回归与证据

独立 regression-db 从 umbrella 根复跑8个原文件（domain character_identity 9/0；persistence assumption_repo/chapter_mission_repo/planning_mission_repo/character_merge_repo/author_action_receipt_repo 22/0；web 两个 mission channel 文件 2/0），共 **33 tests, 0 failures**（seed319848）。真实 Channel 探针 1/0 表示观察执行成功，反例 NOT PASS。首版探针误查 Character.revision（现无此 schema 字段）失败，修正探针查询字段、独立新 partition 后全矩阵成功；原失败日志留存，不作为产品缺陷。仅隔离 pool_size=24/关闭探针连接，无生产配置、应用或原测试修改。无真实外部模型调用、Tauri 页面及全量工程门禁、无作者数据。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-surface-05-20261127/`：baseline-head.txt SHA256 303799c024e52a80ea089fc49ac2ffd5e7ee0cae2dc45b6f1ad3741ee69c0cc8；panel-decision-probe-v2.exs b06605ce5efab73a2a3d9c8dc0939e0a67ce16b3480a896075e278dd9644a183、.log d58229b1cfb1397e8f566a6e8386124ec548726d65eeef35cfed4090b6ebcb2a、isolated-db/panel-decision-results-v2.json 9b81b20fbeb2b2b67315906a8c5e88097185680f95c110fe480e6b73e707f705、panel-decision-db-readback.json f5fbeea3e123acc9449ed3851a13848563a5657a03e06ab949c3037f63ab619c、isolated-db/panel-decision-02-snapshot.sqlite3 9337f13183c67fa645de5277e94cbb6fd4610f9eafccd03a1fcd9c58d9f56ce3；panel-decision-regression.log 630f1a21f9539c0bfa3d15faabec84080d644e67bf4832f2b7a6bff6abd55b21。WAL-aware backup 与 immutable 回读核最终两个使命、实际旧/新 session 状态、假定同一行与归并三行，五个作品 scope 均0 receipt/Interaction/DecisionTrace/Mutation/ProviderRun；不是零真实业务变更。保留每次操作即时读回与 ACK 原件。

**接续裁决：** PA05–08 为当前真实动作对象/重传/异语义缺口及其业务正证，PA09 为实际旧连接仍能写共享设计态及须裁决的作用域边界。原定 §43.3 全范围继续，不提前收口。下一批核剩余 confirmation/budget/普通作者动作与真实 run-owned trace/各 profile/实际回放、未核前端和原设计/任务/验证义务，按原 owner 对账。R08 doing/NOT PASS、历史9/12、CP0/CP1 未签、CP2前不实施。

## 61. 采纳确认的单次授权、方向动作回执及预算续轮交叉审查（2026-11-27）

基线 `6eeda13679ddf05fc18517aa5da64939bbff7dec`，clean/ahead59。继续原 §43.3 全集、§53 CA07/§55 真实作者动作受理、§56–60 作者面、trace/回放与实际效果。以 VS-00L §16.10/16.11/16.14、VS-04/ADR-0008、UA-01 F2、B71、B91 §13.5–13.7、AU09 已拍板的方向记忆治理为独立判据；区分真实作者确认、当前候选资格、确认行为的单次消费、动作交付、长期方向记忆和运行预算，不以现测试绿灯替代上位设计。

### 61.1 AC01：两连接对同一采纳确认先后作相反决定，均成功

使用独立新 SQLite、真实迁移、实际 WorkspaceChannel.join/push、两个不同 Channel 连接同一 work/session、现役 AdoptionWorkflow/AdoptionBoundary/AdoptionRepository/Receipt/MemoryLog。每组真实作品、章节、场景已有一条 ACCEPTED 正文，真实持久 pending prose artifact + offered accept。经正常 author_action accept 先得到现生产者生成的 needs_confirmation TurnResult（没有直接伪造确认卡），再连接第二窗口，使两个连接均持有同一真实确认来源、behavior_id 和 offered 动作。第一连接提交后，立即读取实际持久效果，再从第二连接提交原已展示的相反动作。两组不是并发碰巧失败或合成旧回执，而是明确先后次序；未使用外部 Provider 或真实作者数据。

| 实际序列 | 第一次后的事实 | 第二次后的事实 |
|---|---|---|
| cancel-first | reject_or_cancel_confirmation → cancelled；候选仍 pending；原正文不变；0 Mutation | 另一连接使用同一已取消行为的 confirm_before_execute → accepted；pending=false；1 Mutation；新增 ACCEPTED 正文 |
| accept-first | confirm_before_execute → accepted；pending=false；1 Mutation | 另一连接使用同一已 resolved 行为的 reject_or_cancel_confirmation → cancelled；已提交正文及 Mutation 仍在；取消消息却声称草稿仍待采纳 |

WAL-aware 备份→immutable SQLite 回读证实两组均有实际 accept/confirm/reject 三条 receipt，均未绑定 receipt.behavior_ref；同一组同一 `bh_confirm_as-confirm-*` 在两个实际持久子结果中同时具有 CANCELLED 和 RESOLVED 终态（非单个状态字段漂移）。每组最终1 Mutation、2条 ACCEPTED draft，实际阅读为 Original accepted prose. 加 Replacement prose.，**不是已经证明覆盖原稿**。本夹具有 authoring_intent=rewrite，但未完整构造 B28 结构化 scope/effect；不把本轮实际追加现象直接判为正常真实 rewrite 生产者错误，按原 §52/§53 与实际 producer 再核。本轮承重反例独立于具体写入模式：已取消的确认仍授权产生持久作品效果；已成功采纳的确认仍被标为取消并产生矛盾终态。

实际调用链：
- WorkspaceChannel:3067 按当前 socket 的 current_turn_id 拒旧确认；两个连接各自缓存并不是持久行为唯一权威（§57 已证广播与作用域差异）。:1943 route_adoption_confirmation 校验缓存 source offered action，取另一个 pending draft 源；:1963 run_adoption_confirmation 直接传 confirmation_satisfied=true 给 AdoptionWorkflow.handle_adopt。
- AdoptionWorkflow:70–106 确认后确实重走 work boundary/current pending/revision/AdoptionBoundary gate（保留正确机制），但 pending 可用不等于原 confirmation 仍有效。:391–402 reject 仅从传入源找 pending artifact，没有 :447 的当前持久 pending/ACTIVE 校验或当前行为消费校验；已取消但仍 pending 是合法业务状态，不能据此允许旧确认。
- Channel.finish_adoption_author_action:2283–2297 先业务效果，后记 receipt、广播/结果/trace；AC01 两动作异 action_id/key 皆可各自记账。真实终态 resolution.action_id/idempotency_key 为 nil，source_turn_ref 指实际确认源，子结果 parent_turn_id 又指原 draft 源；:1943 params 仅传 artifact/work/session/source，未传完整动作或 behavior_ref。AdoptionWorkflow terminal_confirmation_behavior_state 从 draft 源和 fallback 推导 behavior id/frame/opened 等，真实生成的确认行为身份未由单次消费事实绑定。
- :1675 新确认行为 id 取 artifact_id，:1806 confirm/reject keys 同样取 artifact_id；原作者希望取消后保留草稿并可重新请求采纳是合法业务。**重新发起同候选确认的稳定新身份/旧 receipt 重放尚未动态验证**；不能用固定 artifact id 充当每一次确认身份，更不能以删除原 pending 或只许确认一次候选掩盖授权生命周期问题。

设计：VS-00L §16.11 明确快照保真不等于按 behavior_id 查询当前持久事实及原子消费，§16.10/16.14 非采纳确认已建立确认与拒绝竞争的同一受理边界。当前 AuthorActionReceiptRepo.record_strict/get_by_behavior 及 AuthorActionConfirmation/Admission 等已有 owner/持久唯一约束，保留实际正常机制。采纳仍由 AdoptionWorkflow 负责，不因复用行为消费而把采纳改成模型 run。CP2 要以现真实 behavior/source/current work/session/具体确认版本、receipt 与业务提交效果确定职责（原候选可重新发起明确新授权）；核现有 B46 合法共享 pending、两个窗口、重复提交、旧确认、故障、已终结/重开、确认时 re-gate、scope/authority 及行为快照来源；不新建行为表或第二回执账、不叠加 UI 防连点/缓存检查。两组实证为顺序旧授权，不冒称已覆盖同时竞争或全部确认类型。

### 61.2 CA09：普通方向动作的新回执仍使用 payload-only，真实错身份重传返回成功

AU09-work-direction-memory-recall T1–T6 的已拍板义务：WORK_DIRECTION 是独立 governed memory、只由作者明确采纳写入、可跨会话召回/废弃、不得未采纳或重复动作增加写入、真实来源可解释。现普通方向入口 WorkspaceChannel.handle_dialogue_gateway_action:2087–2123 → DialogueGateway.handle_action(:choose_candidate) → ActionValidator/AvailableActionBuilder/AdoptionBoundary → persist_direction_adoption。使用真实新库、真实持久 source TurnResult（合法 creative_direction 及实际 offered refs）、真实 Channel。同一合法 action：
- 首次 accepted，确实产生1 WORK_DIRECTION CONFIRMED memory、1 Mutation、1 receipt、1子 TurnResult；记忆内容/pitch 与来源 mutation/decision tag 正确对应。未调用模型；保留原 AU09 写入/召回/去重正确机制。
- 完全相同动作重传：accepted/duplicate=true，真实 memory/Mutation/receipt/结果均未增加（正证）。
- **保持 work/session/source/action_id/type/idempotency_key 与 payload 不变，只将 candidate_ref 改为错误身份，实际仍返回 accepted/duplicate=true**，并未再写候选。这里证实错误语义的成功回执，而非第二候选被采纳。正常首次动作仍由 ActionValidator 拒 ref 不符；差异发生在通用 receipt lookup 先于 validator。
- 实际 ActionIdempotencyService.record:385–401 本次新写 receipt 仍只存 payload_digest，未包含 admission_version/完整 action semantic digest。:133–164 以 legacy 分类重放，key 含原 action/source 等但不含 candidate/target/behavior 等独立引用，旧本地 ledger.lookup 也是 payload-only。当前已批准 action_semantic_digest v2 只在受理路径使用；不能把本次新记录当历史兼容。现有真实历史旧记录可以保留原来源局限，不回填伪造摘要；现研发未发布，新写操作要受真实语义约束。应明确 run/short action 的共同受理事实与不同效果责任，不把完整短事务改成新 AgentRun 或无必要 receipt 版本层。

### 61.3 CA10 / RP09：方向持久效果成功、回执失败后的重传，产生不同裁决来源

第二个独立方向作品/会话，以同形实际 source/author action，**仅在隔离测试库用 BEFORE INSERT trigger 拒绝 choose_candidate 的 receipt 写入**。真实 Gateway/AdoptionRepo 已提交记忆/Mutation 后 Channel 记 receipt 时触发 Exqlite.Error，Channel 进程实际退出（probe v2 unlink/monitor 捕获 DOWN），未收到 success ACK。无测试专用产品 hook。即时回读1 CONFIRMED WORK_DIRECTION、1 Mutation、0 receipt、0子 TurnResult、0 DecisionTrace；恢复前真实效果已存在。

移除隔离库 trigger、重新 join 同 scope、完整重传原动作。实际 accepted，记忆/Mutation 仍各1条，新增1 receipt/1子 TurnResult；**记忆实际 tag decision:ad_mwxwrd00_8，恢复后子结果及 receipt 的 adoption_decision_id=ad_mwxwrd0a_c**。immutable 备份核实前后均同一 memory.id/source_id/mutation.id，来源裁决不同；没有第二次实际记忆写入。这是 CA07 同类效果-回执交付非同事务缺口在方向入口的实证，区别于正文追加重复；现方向去重保护真实生效，问题是恢复后新裁决并非原实际持久效果的来源。根因 DialogueGateway.persist_direction_adoption 返回 :ok 而非实际 effect receipt，现 direction_mutation_exists?(work,candidate) 仅返回存在性；调用者仍生成另一个 AdoptionDecision、hint/trace 与子结果。不能把“没写第二份记忆”当成同一次作者动作完整恢复。

正常与故障恢复两组真实结果都没有可查询的 DecisionTrace（0行）；candidate_trace_summary:639–648 无 trace_ref，turn_result_ref 指原 source turn，实际子结果 id 不同；candidate_turn_result:547–575 的 truthfulness.production_write_performed=false、未给实际 mutation/memory ref，而真实记忆已写。**方向治理记忆是否属于 production_write 的精确语义须与 AU09/ADR-0030/VS-04 分责核定，不单凭布尔值判 canon 写入错误**；无论如何真实受理/记忆写入与可见回执要可追溯，不能靠方向标签、合成 adopted:dir 或新 decision id 替代实际已提交事实。另有 generic projection_hints.character_list（§58 同类），与方向记忆/实际刷新消费者须对照。不重复新建 trace 或 memory schema，复用现实际 mutation/source/receipt/StateTrace/Interaction，失败按真实效果恢复；不以补齐字符串 ref 冒充完整回放。

后续仍需核正常方向多候选/合法高风险确认来源与处置、历史会话/工作级方向作用域、同 key 真实并发、废弃后重复动作、所有可用动作实际 producer/默认 Gateway accepted 分支及 trace/Why 实际 readback；本次未执行全部普通动作，不把默认 accepted 代码本身当真实可达错误。原 AU09 Tauri PASS、cross-work driver 残余、召回/废弃证据保持原范围。

### 61.4 B91 与非采纳确认：当前已实现的正确机制及原余项

前一轮记载 B91 §13.5 的待核项不能忽略后续已实施 §13.6/13.7。当前原任务明确：
- 实际预算动作身份绑定 run_id+当前已停止轮的真实起始 event sequence+action type；AgentRunRecoveryPolicy.budget_action/validate_budget_action:12–100 校验当前停等、round anchor、动作来源/键/target/ActionValidator；AgentRunServer:470–535 检 work/session/run、已消费 receipt、awaiting_author、stale_waiting 和预算/范围缺口，再走原单步/选步/标准继续事务。
- AgentRunService.author_budget_action:728–770 先读同 scope receipt、同语义重传回原受理及当前状态、错语义拒绝；Channel.lookup_author_action_receipt 不为预算动作回退本地旧 ledger。已实现的跨轮拒绝、receipt 与 grant/新轮起点共同提交不是新的 R08 缺陷。
- 实际复跑 workspace_channel_steer_binding_test.exs 中预算连续零执行单位的三轮测试：真实 Channel/Server/SQLite、SQL receipt 拒写 rollback、同 key 重传/异 payload/旧未受理轮拒绝、双连接仅一次新轮授权、2条 receipt/3个轮开始；现正确机制保留。B91 §13.7 原 D5 native-04 14/14（同 bounded run、1→19、units3/provider3/tools2/steps5/replans0）是原范围历史实际证据，本轮没有重新跑 Tauri。
- 现 B71 workspace_channel_confirmation_acceptance_test.exs 13项实际验证含双连接同一非采纳确认只一 receipt/run/Provider、confirm/reject 原子竞争、receipt/作者决定写失败回滚、离线原源关闭、零 Provider 拒绝及 Why/source/child/原作者字节与当前运行绑定。当前复验通过，不能把 §61.1 采纳确认缺口说成整个确认框架失效。
- B91 CP2/CP3 的 durable 续行剩余消费者、逐轮实际逻辑步/物理尝试与 UI/Why/Replay、原真正页面/实模验收仍未完成。当前专项未遍历所有 live/durable 预算命令、故障和 source/terminal 状态；B91 原责任不扩大为 R08 全部依赖或重复立项。§56 steer outbox 版本丢失与本轮正确 budget anchor 是不同入口，不能互相代签。

### 61.5 文件与原任务义务对账

从原413源码/90 union 对照本轮14路径，全部 SHA 与原机械基线相同（8 I、6 R，已登记文件不重复计新增）。本次限定核查如下，不宣称全部函数和分支已完成：

| 实际路径 | 分类 | 本轮核查与余项 |
|---|---|---|
| web/channels/workspace_channel.ex | I | :1943–2123/:2283/:2383/:3023+ 采纳/非采纳确认、普通动作、预算查回与缓存来源；AC01/CA09/10，其它动作/广播/读取全分支继续 |
| application/adoption_workflow.ex | I | :70–106/:391–402/:447/:1675+ 行为开闭/pending/gate；真实相反终态，重开/其它采用/真实效果事务待核 |
| application/dialogue_gateway.ex | I | :132–198/:216–272/:273–336/:547–648 方向、普通取消和默认动作；真实 memory/receipt 缺口、其它真实来源待核 |
| application/action_validator.ex | R | :13–124 实际 action/source/ref/expiry/disabled/方向资格；首次正确、查回先于验证，全部合法来源与边界继续 |
| application/action_idempotency_service.ex | R | :133–164/:385–401 legacy vs v2/current producer，原 §55/59/60；真实 fault/replay/普通效果 receipt 与运行查回继续 |
| application/action_idempotency_ledger.ex | R | :20–60/:155–205 payload-only 与 full semantic digest/key；当前 short action 的语义差异，不能新建账 |
| persistence/author_action_receipt_repo.ex | R | 现 record/record_strict/get_by_behavior 真实消费者，采纳 confirm/reject behavior_ref=nil；业务效果/行为消费同责设计待核 |
| application/author_action_confirmation.ex | I | 现 source/plan/dispatch 与 child owner，原 B71 真实专项正证；不得重复实现，适用采纳非run的边界另核 |
| application/author_action_admission.ex | I | :54–104 持久唯一 source 与原子受理计划，原 §55/B71；各短动作事实与 run 受理差异继续 |
| application/agent_run_service.ex | R | :728–770 当前预算 receipt/scope 与真实 Server owner，B91 正证；其它 runtime/恢复仍核 |
| application/agent_run_server.ex | I | :470–535 budget authorize 与原 txn owner，现测试正证；全模式/round/recovery 未代签 |
| application/agent_run_recovery_policy.ex | R | :12–100 actual round/action binding；原 B91 residual 继续 |
| application/work_session_service.ex | I | :54/:154–209/:376 实际 persisted source/pending/restore 与共享 B46；历史/行为/结果 scope 资格继续 |
| persistence/adoption_repository.ex | I | :505–514 direction mutation exists、现真实记忆/正文持久化；CA10 正反证，原 CA07/§58/其它效果事务继续 |

设计原任务：VS00L §16.10/11/14、UA01 F2、ADR0008/VS04、AU09-work-direction-memory-recall、B46/B71/B91 §13.5–13.7 与 AU07；原 R08 B87 范围按原 §43.3 保持。现已证共同机制差异，不等于要统一所有业务为一个写入事务或一个运行对象；具体义务须按现 owner 合并裁决。原254设计/270任务/90后端及反向/19前端/2Rust与验证资产仍未全量核定；仍需推进各真实 run-owned trace/回放、实际前端/协议/历史与任务验证全集。保持未核集合，不能以本批14路径或已有发现数算完成百分比。

### 61.6 实际验证与证据

本轮独立 regression-db，从 umbrella 根复跑9个原测试文件：domain confirmation_binding/behavior_state 41/0；application agent_run_budget/au09_work_direction 11/0；web author_action_admission/confirmation_acceptance/confirmation_handoff/steer_binding/action_idempotency 44/0，合计 **96 tests, 0 failures**（seed529977）；实际 promoted job terminal exit0。真实两组确认探针/方向探针均成功输出原始事实，不代签反例。首版 confirmation probe 的 assert_push 未按 parent/phase 匹配，第二组消费了前组迟到 cancelled 消息，修正精确匹配后新 partition 复跑，不作产品反例。首版 direction fault probe 真实 Channel 因 SQL trigger 退出，同时链接将测试进程带退出；v2 unlink/monitor 捕获真实故障、在新 partition 完整恢复/回读，原日志保留。未改应用/原测试、未调用外部模型、未执行真实 Tauri/全量工程门禁、未读取作者数据。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-surface-06-20261127/`：baseline-head.txt SHA256 c853117a18209ceadfd3ad8ac8d6b6acf47ea530f254301571c686082d426bed；confirmation-boundary-probe-v2.exs 80d1d5e5dcf092f7bfc20b0fd0843dbd86ceb600477cceec3effa78877458b15、.log 94711d983ec722b6ffbfe9c31d1ee83c5c4e1a6172a65bcdcda56617e32dbd24、isolated-db/confirmation-boundary-results-v2.json 22ae6af583755c2e2c27a917a0e84d7ba0ec826b47b4f5e242295813aa62e828、confirmation-boundary-db-readback.json 1a3cfd8568e9d80ceea34cc89ba20c3a22b455b46bb13b8d64ea532943123575、isolated-db/confirmation-boundary-02-snapshot.sqlite3 a847bf37d122a3e53641382b6bd8b631dc33b1f861df16edc38b1a56bad92593；direction-receipt-probe-v2.exs d0d48425204b2235c0fe620d4c61f18066feb84f65c37f868d9610208bcb1fc9、.log 181b899defc3033900525f3b9936248f8d84914c001f3f7ab4d436b86e9597de、isolated-db/direction-receipt-results-v2.json e6c2d93937706dd5ff2f84c07e67fadf5eccd2ca9acc45dbb58113a0e5c6642d、direction-receipt-db-readback.json feac0e2b9e7ef3c5653a52b3416fc3701135b47530d7bcf6140186db7922beaa、isolated-db/direction-receipt-02-snapshot.sqlite3 370cd343bce4601eab574902cf90ba2bcd5b857f1bf6cee9dfb3efe85f119af5；confirmation-budget-regression.log cf12f390d3d7ff01298971894a04f3af78a4329b6cabaf17372db1df4911177c。

**接续裁决：** AC01 已证实际采纳确认相反终态与过期授权消费；CA09 真实新写 payload-only 语义错配回执；CA10/RP09 方向故障恢复裁决与真实持久效果不同源，原记忆不重复正证保留。B71 非采纳与 B91 跨轮预算的现有正确机制/原余项保留。继续 §43.3 原全集未核义务及入口，优先实际 run-owned trace/回放各 profile、剩余前端/设计/任务和验证资产，不提前收口，不将孤立反例替代逐义务对账。R08 doing/NOT PASS、历史9/12、CP0/CP1 未签、CP2前不实施。

## 62. AgentRun profile 结果与追踪提交边界交叉审查（2026-11-27）

基线 `745dd3c19cc0dd7a091c5782f56676f4884e301c`，clean/ahead60。继续 §43.3 原全范围及 §55/57/58/59/61。独立预期依据 VS-00L §16.8（B81 后续结果 Interaction/DecisionTrace 与本步运行事实同次提交，发布在提交后）、§16.12、UA-01、ADR-0014/0017、VS-06、AU07、B59 CP1/CP2。B59 历史接线要求 trace 落库、故障不阻塞 run 的业务容忍须与后来批准的结果事实事务区别核定：不能为保证作者创作体验而谎称 trace 完整，也不能因结果失败删除已经真实发生的 Provider/tool 执行事实。以下为原 12 profile registry 的结果/追踪职责对账及真实一条执行链的正反例，不以 registry 盘点或本轮测试代签全 profile。

### 62.1 RP10：真实角色设计运行中，step trace 和实际结果提交分离

新隔离 SQLite（独立 path、实际迁移、真实 Work/ACTIVE Session/ACCEPTED Character），运行实际 DialoguePlanningService.run_spec_for_profile(:character_design_with_context) → AgentRunService.start_bounded → Server → CharacterDesignWithContext → TurnExecutionService → 真实 roster reader/CreativeProvider/Gateway/AdapterExecution → TraceWriter/StepTracePersistence → 真实 InteractionLifecycle/AgentRunLog/ProviderRunLog。Provider 使用现有 CaptureProvider 注册，按真实接口返回一个合法 native submit_tentative_artifact 候选，非外部模型、无网络；未注入 fake planner 或 fake business step。三组独立 work/session/run 同语义，一次真实机械读取角色阵容、一次实际受控创作调用。正常端口用 WorkspaceContext.trace_persister/InteractionLifecycle.call，两个负例分别仅在**现有真实端口**拒绝 writer step trace 写入或 candidate result 登记，原应用和测试不改。捕获实际端口调用顺序，逐 turn 读取现 TraceReplayService.fetch_turn_report，并核 ProviderRunLog 物理事实与实际持久事件。

| 隔离用例 | roster step | writer step | 实际运行结局 |
|---|---|---|---|
| normal | Interaction1/Trace1，replay complete | Interaction1（1 pending candidate）/Trace1，replay complete | completed，真实 artifact_created、goal_satisfied |
| trace_error | 同正常 | trace port 返回 error；仍 Interaction1（1 pending）且引用不存在的 trace_ref，trace0，replay trace_not_found | completed，真实 artifact_created、goal_satisfied |
| result_error | 同正常 | trace port 已 :ok；candidate result port 返回 error；**Interaction0/Trace1，replay complete/missing=[]** | failed（interaction_persistence_failed），无 artifact_created；另真实失败 TurnResult，phase failed/status failed_recoverable，trace0 |

三组实际 provider count=1、consumed=1/reserved=0、作品 Mutation=0。失败结果正常保留物理执行/预算，实际成功候选未发布/未写入这一正证不能被本轮回放反例抹去。没有声称外部实模创作质量通过或模拟实际磁盘损坏；这是明确既有端口返回错误的受控实际运行链。WAL-aware mode=ro backup → immutable 独立回读核每组实际 run/ProviderRun、每个 scope 的结果/追踪数量/具体引用。result_error 的 `source-profile-result_error:agent:2` 实际无任何 assistant result row，但 ReplayReport 六问的 turn_result_surface=answered，原文 “TurnResult ref source-profile-result_error:agent:2 was emitted with the trace summary.”（真实结果缺席），missing_trace_refs=[]。这是 §57 RP02 受控缺证回放的**实际生产者可达路径**，不是重复构造假 DecisionTrace；同时 trace_error 的真实持久成功候选有 trace_ref 但无 trace，Why 查询缺证。其余真实早期已提交 roster 仍完整，不应回滚已完成前缀。

实际责任：
- CharacterDesignWithContext.do_execute_tool_step :309–355 先取得 TurnExecutionService 的 turn_result/trace/transcript，调用 StepTracePersistence.persist，再返回 step result（未携带 decision_trace）。
- StepTracePersistence.persist :30–43 → DialogueGateway.persist_turn_trace :18–58 → WorkspaceContext.trace_persister :92–100 单独 TraceRepository.insert。Gateway 将返回 error 记录开发者日志后仍返回 :ok；B59 CP1 历史明确“失败不阻塞 run”，不是本轮新发现该函数字面设计。它已落地 step 持久读取，正常正例明确通过；后续获批 VS-00L 结果同次提交未迁全，故责任冲突必须先在 CP2 设计裁决。现 trace_to_attrs :78–98 持久结构化字段，不能将完整真实执行记录等同成功交付。
- 当前 AgentRunServer.handle_step_result :1180–1203 只从 result[:decision_trace] 交给 commit_result；:1312–1368 在 AgentRunLog.transaction 内持久 result/trace、状态归并、派生交付、step/events/private/durable checkpoint；InteractionLifecycle.call(:result) :42–73 已有同事务 persist_decision_trace。正常 result 没有 trace 参数时不会替早写 trace 建立交付绑定，受控 result_error 则调用 settle_commit_failed :1563+ 留真实失败。已存在事务边界，**不能因 RP10 新建第二个 result coordinator 或把所有 Provider/tool 调用放进事务**。
- ReplayService 按引用存在及事件形状裁决 complete（§57 RP02），TraceReplayService 读取 persisted trace 与历史而未核实际 result 交付，因此真实 early trace 中的 planned/assembled result 被当已交付。不能简单删除未交付 trace（真实执行证据仍有价值）、不能把所有 trace 写失败都当作者创作失败（先核已批准降级与实际消费者）；应区分发生的执行事实与成功交付的记录资格，现 owner 按真实结果/版本/ref 确定完整性，缺证/失败明确，不发布虚假成功。此处与 CA07/PA04/CA10 同为效果与交付身份/事务边界问题，但不同业务事务不能盲合并。CP2 复用现 ProviderRun/AgentEvent/DecisionTrace/Interaction 与统一 commit_result，明确实际持久提交职责和保留真实失败事实，避免重复事实账。

### 62.2 现役 12 profile 的结果/追踪责任矩阵（实质限定核查，不代签余项）

从 AgentTaskProfileRegistry 的 12 个实际 get clauses 反查 DialoguePlanningService.profile_ref/agent_next_step_planner、各 flow 真实出口与调用者。按现 registry/实际生产调用区分模型协议角色（原9响应家族是另一维度），不把旧 conversation_turn_v1 文档/测试 fixture 误当现 profile 新注册。已确认 scope 的 trace producer 和现证据如下；所有未动态覆盖分支仍为待核，禁止只以5个同形调用推断相同运行失败结果。

| 现役 profile | 设计/任务义务与现实际出口 | 现证据裁决/待核 |
|---|---|---|
| judgment_loop_v1 | UA01/ADR0025、B87 F2/R06、VS00M；DialoguePlanningService.profile_routing :2064+ 真实 judgment 或已路由 profile，Server 处理 meta.turn_result/decision_trace（:3141） | §55 真实5个直接结果及字段差异；本轮 registry/dispatch 对照；剩余 continuation、复杂路由及实际 terminal/recovery/trace producers |
| character_design_with_context_v1 | UA01/ADR0025 CP2b、VS02/AU07、B59；机械 roster+design，StepTracePersistence :333，result :355 无 decision_trace | §62.1 真实 normal/trace error/result error，完整该三案；其它实际 context/拒收/取消/恢复与模型输出分支仍核 |
| judgment_plan_v1 | UA01 plan/ADR0023/25、B91；JudgmentPlan :571–639 TurnExecutionService+StepTracePersistence :600 后独立 result | 同类时序静态成立；原 §48/49/54 plan/完成条件反例保留，当前94测试中的 flow 正证，具体真实追踪故障/多 step 混合/实际 plan/trace 全分支待核 |
| prose_drafting_with_quality_v1 | VS00E/WR01/UA01、B87 R06/R17、B59/B91；ProseDraftingWithQuality :417 可带 decision_trace 的判断结果；:1470–1619 writer 完成单独 persist_completed_turn，失败/确定性 gap 改 deviation 路由 | 现实际提前 trace 路径静态证实；保留 R17 WR01 真终局原证据、§51 quality contract、§58 RP07；真实本 profile 正/负完整 writer/evaluator/mission/step trace/回放差异仍待；不把 §62.1 角色反例代签正文 |
| plot_outline_with_context_v1 | UA01-plot-outline-agent-profile、WR02、VS00J/VS00E；:731–772 StepTracePersistence 在 result 前 | 同类时序静态成立、原 flow 回归正证；实际规划使命、结构范围、writer/failure/persistence/回放逐分支未核 |
| character_evolution_with_context_v1 | UA01-character-evolution-agent-profile、AU09/VS02；:350–417 真实执行、StepTracePersistence :378 后 result | 静态同责，原 §43/53 角色演化多 item 与 subtype 证据；实际多材料/坐标/失败/trace/采纳关系待核 |
| world_building_with_context_v1 | UA01/VS02/VS00M、AU09；:342–409 真实执行、StepTracePersistence :370 后 result | 静态同责，原世界 subtype/材料/候选缺口；真实多个能力结果与失败/回放仍待 |
| prose_revision_from_findings_v1 | VS00E §8/B71、UA01-quality-revision-action-run-anchoring；:399–438 finalization 要求同一次 DecisionTrace 随 final_turn_result 返回、:852 持久 stage 只保存必要结果/trace | 正确同事务路径已在实际源码核定，既有 result_commit tests；§52 finding selection 反例及 §55 真实受理正证保留，实际真实 writer/revision whole/局部/故障/trace 生命周期未全签 |
| tool_confirmation_v1 | VS00L §16.14、B71；tool_confirmation.ex :251/307 TraceWriter 与 decision_trace 随实际受理；tool_confirmation_run 对应真实执行 owner | §61.4 真实测试13项正证，子运行所有能力/拒绝/失败回放与父子 source/effect 继续；不把采纳确认反例并为非采纳缺陷 |
| readonly_batch_context_v1 | UA01-CP6-stream-cancel-readonly-batch §27–28、ADR0023 CP3；readonly_batch_context.ex :242–307 read results→observations→final result、:585–613 仅 trace_summary readonly_batch/item_refs/replay_policy，无实际 decision_trace 返回 | 静态记录/回放缺证候选，不能把未运行的 profile 说成 trace_not_found 已实证；真实全成功/部分失败/全部失败、read item scope/coverage/机械与模型计划/实际 Why/Replay 验证待核 |
| ledger_reconciliation_v1 | VS00F/B27/AU13；机械 read/report→汇总，不调模型，现 :366–406 result | §59.1/5 真实3 run zero Provider、缺 trace、固定 panel 结果覆盖；合法 no_findings/明确 skipped 保留，实际非空报告/失败/coverage 与 trace 继续 |
| fact_inventory_v1 | VS00G/AU14；:191–267/:311–357 现 tentative 结果和 minimal trace_summary | §59.1/3/5 真实3次盘点/失败缺 trace、panel 受理和版本；§43–45 原 source/允许集反例，真实假定/多批/实际失败/追踪仍核 |

注意：registry 中 profile allowed_tools/completion_conditions 只是声明，§54 已证 policy consumer 差异；本轮没有重签权限或完成条件。以上只核当期 scope 的结果/trace 主要 producer 与现证据/未核状态。剩余逐 profile 的模型 response/plan/读取/工具、运行与终态、取消/恢复/事务/实际页面等有效义务继续。反向调用包含 dynamic dispatch/profiles，需再追实际缺消费者注册、原 docs254/270 tasks 和全部原 90/19/2/verification，而不是仅反复扩大局部 probe。优先补足已有义务映射与剩余集合，以现 §43.3 判断完整性。

### 62.3 本轮实际路径/原设计和验证

原413源码中本轮相关22路径，SHA 全部与初始机械基线相同。原90候选16个 I，反向6个 R（其中已有文件不重复计新增）。逐项限定核查：
- I: 9个 profile flow（character_design/evolution、fact_inventory、judgment_plan、ledger_reconciliation、plot_outline、prose_drafting、prose_revision、readonly_batch）与 world_building 共10个，详 §62.2；AgentRunServer :1180/1312–1396/1563+ 结果/trace commit、DialogueGateway :18–100 早期 trace 持久路径、DialoguePlanningService :2064–2372 actual dispatch、TraceReplayService :35–78、InteractionLifecycle :42–73、WorkspaceContext :92–100。
- R: AgentTaskProfileRegistry 全12 get clauses，StepTracePersistence 全模块，ToolConfirmation/ToolConfirmationRun 的真实确认 trace/结果出口（现 §61.4 证据，余分支不签），ReplayService missing/result_status/六问（§57、§62 实证），domain LedgerReconciliation 现机械 profile 的调用 owner（仅与 §59 对账，不宣称规则算法已全审）。
- 原 B59 CP1/CP2 要 trace 非空/真实回查/失败不阻塞，现正常证据不回写历史失败；后获批 VS-00L §16.8 result transaction 与缺证诚实须共同裁决，AU07/B81/B91 原责任保留。既有实际 flow tests 多为注入 trace_persister 通道断言，与同事务故障预期是不同验证层；原 AgentRunResultCommitTest 用受控 step result 带 decision_trace 的实际事务验证，正证保留但不能代签真实未迁 profile。当前 registry 12类并非原设计义务分母；未完的设计/任务/实现/验证逐义务追踪仍继续。

独立 regression-db 从 umbrella 根复跑12个原测试文件（7个创作/计划/revision flow、step_trace_persistence、result_commit、trace_replay_service、agent_run_history_binding、replay_service），**94 tests, 0 failures**（seed492972）。新真实 profile probe 单次成功输出三个对照、独立 SQLite 回读；非外部实模、非真实 Tauri、非全量工程门禁，无作者数据，不改应用/原测试。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-profile-01-20261127/`：baseline-head.txt SHA256 9d34356cb5c616fe8f2ccf234455b5ed83d32a8c283ffe44c7e613c9aebc8f2f；profile-trace-probe.exs 3a93d2d5976d0f1ed1ee49cc4097ba1986017482fa1c108ae832532f9ac738bd、.log 5e658f05188938c5e13a942ce91f15c3e80cf7ce82675edfa45744de5dbcdf6c、isolated-db/profile-trace-results.json 41d95b6d48e8a7dd1b0b2cb80d084b39eb07390ee6f12a3548d2a07ef1923ea2、profile-trace-db-readback.json 798ab1feda0cc719c73a0eed7eca2ed732aeedb0e2c43412fa21a6600b69ea94、isolated-db/profile-trace-01-snapshot.sqlite3 e7e3487aaa4dd18331caa5ab4eb13360dd7b060072bd303334dc63d8c9f7959e、profile-trace-regression.log 65e66a5e3c38a412f709f72c570a646922f933264f5d9cad0b7444c289be2b14。保留实际 request JSON、原始端口顺序/结果/trace、物理 provider 与 run events 证据。

**接续裁决：继续原定完整审计，不提前收口。** RP10 将 §57 缺证 complete 的合成读口反例推进为实际 profile 产生路径；现12 profile 结果/追踪责任矩阵与6类提前持久化、统一事务、特殊 profile 的正反证及待核边界已登记。下一批优先 readonly_batch 与其它真实 run-owned result/trace/Why 的未核义务，并将审计重心移向原254设计/270任务、原实现及反向入口、22 route_only+8 partial/其余验证的实际逐项覆盖与未归属集合；已有同根因不机械为每个 profile 另立缺陷或重复运行无新增证据的实验。严格 §43.3 退出条件，R08 doing/NOT PASS、历史9/12、CP0/CP1 未签、CP2前不实施。

## 63. 原设计不变量与归档案例交叉对账第一批、只读运行完成资格（2026-11-27）

基线 `681994e2a2087475c35c5a31aa578ea01aee6731`，clean/ahead61。继续 §43.3 原完整范围。重心从逐个同类故障实验转为**源条款→独立预期→原任务→真实入口/消费/存储→证据和未核边界**，既有反例不重新立项。以下 §63.2/3 是已有证据逐项对账，不以旧 fixture、状态标签或路径覆盖代替真实结果；本批未签 CP0/CP1。

### 63.1 EX07/CT05/RP11：真实只读 profile 的读取资格、部分失败与目标完成

现役 readonly_batch_context_v1（UA01-CP6 §27–28、ADR0023 CP3、00 §2.4、00b §4.7/9、VS00K、B91）应明确真实读取覆盖、失败与零项不同、完成运行不等于满足目标，保持零写入与可追溯；读操作不因无写入就获得成功资格。

新独立 SQLite、真实 Work/ACTIVE Session/ACCEPTED Character；实际 DialoguePlanningService.run_spec_for_profile(:readonly_batch_context) → AgentRunService.start_bounded → AgentRunServer → ReadonlyBatchContext；真实模型计划执行入口经本地 CaptureProvider 返回合法 native agent_plan_draft，实际四项默认 reader 由 WorkArchiveService 消费真实数据；故障组仅替换既有对应 readonly_readers 端口。不是外部实模、没有验收专用产品入口、不读取作者库。四组每次真实 plan provider=1、consumed=1/reserved=0、Mutation=0，均真实持久一条 assistant result，查询对应 scope 的 DecisionTrace 均0，fetch_turn_report 均 trace_not_found。

| 案例 | 实际 reader 返回 | 实际观察及交付 | 裁决 |
|---|---|---|---|
| normal | 默认4个读口均正常，规则真实空 | 4/4；rules count0/status ok；completed/goal_satisfied | 读取计数、无写入、物理用量正证；trace 缺失 |
| one_exception | characters 抛明确异常，其余默认真实 reader | characters error/count0；3/4；completed/goal_satisfied | 部分覆盖计数正确；该项 tool_completed 仍称已读取，需明确部分结果与目标完成资格，trace 缺失 |
| one_return_error | characters 返回 {:error,:audit_reader_unavailable}，其余正常 | characters **ok/count1**；4/4；completed/goal_satisfied | 错误被当数据；不是成功读取，trace 缺失 |
| all_exceptions | 四项各抛异常 | 四项 error/count0；0/4；completed/goal_satisfied | 明确全部失败却目标成功；trace 缺失 |

实际 ReadonlyBatchContext.read_item/1 :477–500 对不抛出的 data 一律 status=:ok，item_count/1 :618–621 将任意其它值计1（包含错误 tuple）；异常返回 error 但 emit_batch_item :515–535 summary 固定“只读批量已读取…”，payload 的真实 status 尚在。observation :537–558 保留 status/count/item_ref；normalize_task_result :504–512 对任务 exit 用 unknown，具体任务超时/身份归属仍未动态核。机械 plan completion :72–100 及 :280–307 以已有 final result 等判断完成，finalize_step 直接 loop_status=:completed，turn_result :585–613 无论成功数固定 completed，trace_summary 只含 item_refs/readonly/no-provider 等。实际 run_completed reason goal_satisfied，非仅“运行已结束”。这是 EX07 同一目标裁决问题在不同实际 consumer 的实证；CT05 的真实状态资格与 RP01/10 缺证问题共同核定，不能将任务执行结果状态硬改成全 fail/全 ok。部分成功时可诚实交付可用结果；失败/未取得/空集合必须可区分，是否继续求证/降级按已批准目标与预算裁决。不增加 batch 专用状态账或统一吞错误；复用已有 observation/实际结果/trace/统一结果事务。实际默认 reader 是否正常返回错误 tuple、真实数据库故障、UI 对工具事件状态的消费、数据实际进入后续模型/分页及重试仍待核，不将端口反例冒充真实默认读口发生故障。

独立 WAL-aware backup → immutable 回读确认四组真实 run status、ProviderRun 归属、实际 TurnResult 原件、零 trace/Mutation；本轮对 `readonly_batch_context.ex` 已读实际 plan/read/normalize/emit/observation/finalize/result/计数职责，原 registry/dispatch/Server/Replay 的相关限定分支承 §62，不重复把同文件计为新入口。原 UA01-CP6/B59/B39/B91/AU07 任务保留。

### 63.2 原架构不变量的义务级核对（源 1/3/4）

重新阅读全文 `docs/design/00-vision-and-engineering-roadmap.md`（506行，inventory #1，SHA256 2890b08de87e255508a5ef53d6a4daefbc725b48cef7838bc6f822bf8a9c8f99）、`docs/design/00b-end-to-end-dialogue-flow.md`（667行，#3，216616e8c2ccf4a9e678d2b31bca0a7ec564426a8b86855943faf99e39a96ca4）。`00c-state-and-contract-atlas.md`（#4，832行，b6b968df45b5ebc2f76cf77b0283ef2ff37a9f0ccbc95d05a565198c970cb1f3）本批实际核 §7、§10、§11，剩余章节不声明已逐条审。三份原件均与初始 inventory SHA 一致。00/00b 文档头为早期 draft，不能把早期 slot/Router/固定 turn 形态当现行合同；按 00 §2.3/2.4 后获批决策、ADR/VS00L/UA01/VS00M/原任务明确的变更判定。旧图/示例提供责任和语义，不作为独立实现对象清单。

先对 00 §1/2（愿景与作者主权）、§2.1 D8 未完成义务、§2.2 作者原文创设权、§2.3 四支柱、§2.4 五原则、00b §1–4/5/6/9 与 00c §7 的**全部23条明确不变量**逐条交叉，保留对应原任务。下表编号 G1–23 仅为 00c §7 原行号索引，不新增合同、SSOT 或任务。证据引用均指 B87 本文已记录的正反例和相应原件；“部分”表示局部证据而非验收，反例只按其具体 scope 判定，未覆盖集合明示。

| 原 §7 条款（00c 行362–384） | 现行有效预期 / 原责任 | 真实入口、消费与现证据 / 未核 |
|---|---|---|
| G1 每 turn 的认知锚点 | 00b §4.3/5.1；ADR0001、UA01/B26/R08，真实作者语义而非强制生成旧 Frame | DialoguePlanningService/JudgmentProtocol/TurnResultBuilder、Interaction；§55 真实5类结果，JP07 缺直接交付字段；其它 profile/普通恢复及所有认知锚点仍部分 |
| G2 Plan 建议不是授权 | ADR0002/3、UA01 T3′、B43；结构化建议不得自授权 | AgenticPlanDraftPlanner→ExecutionOrchestrator；§48/49 接收/目标反例、§54 EX01/02；实际所有目标权限与 re-gate 待核 |
| G3 唯一执行门禁 | ADR0003/4/5、B43；授权与资源准入不同 | GateOrder/AuthorizedToolExecutor/TES；§54.2/3 已证门序/上下文及 scope 差异；其他执行分支保持 |
| G4 只批准下一步 | ADR0002/5、UA01/B91；选步是授权范围，非跳过每步 gate | AgentRunServer/RecoveryPolicy/AgentRunBudget→实际 tool；§54、§61 跨轮正确机制，动态不同步/多步/恢复仍核 |
| G5 工具请求、结果、追踪 | VS02/AU07/B59/B81；实际调用及实际交付分别留真 | TurnExecutionService/StepTracePersistence/InteractionLifecycle/Replay；§50、§62 RP10、§63.1 真缺证，原5+1同形路径、其余 profile 待核 |
| G6 tentative / 真实采纳 | ADR0010/VS04/B47/B46，B89 新授权模式独立 | ToolOutputContract/ArtifactAssembler→AdoptionWorkflow/Repo；§43、§52/53、§59/60/61 实证；合法设计态/维护/授权例外分责，不一律要求生产写入 |
| G7 behavior open/close/resolution | ADR0008/9、VS00L §16.11/14、B71；同一授权只消费一次 | BehaviorState、AuthorActionAdmission/Receipt、AdoptionWorkflow；§61 AC01 相反终态；非采纳确认原正证，重开/竞争/其他取消未完 |
| G8 不机械表单补槽 | 00b §5.2/6.1、ADR0025/UA01、R08；真实消歧而非默认猜值 | JudgmentProtocol/AuthorQuestion/WorkspaceChat；§55 T1/ask 正证限定；§44/47 scope 和假材料、§56 input 资格缺口；文学引导及完整真实 UI 待核 |
| G9 canonical UI 结果 | ADR0015/VS05、B81；已提交来源与 scope 真实 | InteractionLifecycle/WorkSessionService/WorkspaceChat；§56/57 跨 session、§59 固定结果槽覆盖、§62 提交差异；actual schema/UI 全分支待核 |
| G10 合法可操作面 | ADR0007/0024、VS05、B71；真实 available action 或入册面板 | ActionValidator/AvailableActionBuilder/StructurePanel；§52 选择、§56 单例猜配、§59/60/61 面板及 receipt，实际已实现合法面仍需对照 |
| G11 选择与采纳分离 | VS04、AU09 方向显式采纳后才持久；不沿早期“选择必然零写”覆盖当前获批方向动作 | DialogueGateway/AdoptionBoundary/Memory/Mutation；§55 纯方向零写、§61 显式采纳写一条的正证及错误 replay；高风险/废弃/复选待核 |
| G12 确认重新过门 | ADR0009、B43/B47/B71；确认不自动意味着成功 | AuthorActionConfirmation/AdoptionWorkflow/Receipt；§52 edit 绕门、§61 采纳确认仍 re-gate 但过期授权可写；非采纳13项正证 |
| G13 作者可见脱敏 | ADR0014/AU07/VS06，真实 raw 与 author-safe 边界 | TraceRedactor/TraceWriter/TraceReplayService/traceSummaryView；§57 RP03 受控实际读取外层摘要未脱敏，正常 producer 全范围待核 |
| G14 回放不重新调用模型 | ADR0017/VS06/B59/AU07，真实有证据完整/缺证诚实 | TraceReplayService/ReplayService/ProviderRunLog；§57/62 无新 Provider 正证但假 complete、§59/63 无 trace；真实所有来源仍待 |
| G15 hint 仅刷新 | ADR0016/VS04/阅读投影，真实写入来源和版本 | AdoptionWorkflow.projection_refs/WorkspaceChat query invalidation；§58 真实正文正证/重编号缺 hint，真实缓存/多窗口与全部写入效果待核 |
| G16 模型字节来源 N-NARR | ADR0022→0031→0033、R06/R17、B71；实际 author-visible narrative 与系统状态分责 | AgentNarrativeSource/ProviderOutput/AgentRunTimeline；§51 raw/decoded 不一致受控验证，§56 双流拼接与 B91 §13.8，§55 F2；全部调用角色/真实 UI 待核 |
| G17 模型按需制定维护计划 N-PLAN | ADR0025/0023、UA01/B91；机械准备允许，不强制普通讨论计划 | DPS/AgentTaskProfileRegistry/AgenticPlanDraftPlanner；§48/49/54，§62 现12 profile 责任；真实规划修订/动态目标、非必要计划与模型语义待核 |
| G18 入册决策面 N-SURF | ADR0024/VS05、B71；不是所有档案动作都来自 turn 卡片 | WorkspaceChannel/StructurePanel/WorkspaceChat；§56–61 实际面板来源和授权回执缺口；剩余确认/普通动作/真正 UI 仍核 |
| G19 账面非事实本体，来源、采纳与机械规则 | VS00F I-L1/2/3/4、ADR0026/B67/AU13 | LedgerRepository/ReconciliationReportRepo/LedgerAdjudicationService/ArchiveRead；§45/46 来源差异、§59 零模型机械正证/半提交/后续失败；全部规则、源版本、Experience 未完 |
| G20 观察因果 | VS00K §3–5、UA01 §4.1、06 §5.6、B39/R05/R08；实际 Base/Observation 到后续请求 | Scope/Observation/ExplorationPolicy/AuthoringReadMaterials；§44–47 真实章/材料反证；T1 限定两章，原 AU15 实模独立复验待核 |
| G21 引用授信只来自本次实际可见 | VS00K §4.3/VS00D §11.4.2/VS00E §16.11、R05/R07/R08 | RequestIR.validate_used_refs/EvidenceUsage/ChapterReadEvidence；§44/46/47 ref 真假及字段覆盖，§51 finding quote；所有实际请求/接收/used-ref 消费仍核 |
| G22 有界求证与重新门禁 | VS00K/UA01/04/04a、B39/B43/B91 | AgentRun/ExplorationPolicy/AgentRunBudget/Server；§47/54/61/63.1，物理计数与旧轮拒绝正证；真实重复页/停止/所有恢复待核 |
| G23 通用求证、未知诚实 | 00 §2.4/VS00K/AU15、B39/R08；必要底座不猜测、真缺口不伪造，实模独立于 stub | 实际通用 Read/Scope/RequestIR/Quality consumer；§44–47、§50 usage、§54/63 completion/coverage；两个不同要素与 Base 负控制/实模独立重复原验收未签 |

额外原愿景与动态主链义务分责：
- 00 §2.1 :78–80 待满足诉求跨轮直到真实满足/作者撤回，重复不满足须升级：原 CT27/JP07/B81/B26 D8；§48.4/55.3，R03 batch33 false rehang 既有反证，§55 F2 实际局部结果。不能从“每轮有 trace”或“系统回复了”得出诉求满足；剩余 pending/accepted/撤回/多轮真正语义与真实恢复。
- 00 §2.2 :98–102 作者内容创设权与否决权：原 UA01 F2、AuthorContentRegistration/InteractionLifecycle/AdoptionWorkflow；§55 原文登记首次真实候选，实际 F2 字段缺失与后续 §59–61 受理缺口；完整历史原文抽取范围、重传/已采纳/撤回矩阵继续。
- 00 §2.3 :122–130 与 00b §4.2–4.3/9.11 三层消息原则须可重建；不强行恢复早期 AIMessageEnvelope 名称或固定 packet，按 VS00D、VS00I、VS00M 与当前 RequestIR/Operation/ProviderOutput 核真实渲染及 role/来源；§44–51，全部实际模型入口及三 wire 尚未全量核。
- 00b §4.1 作者真实输入与入口标准化，§6.3 correction 不当全新意图、§6.4 cancellation 明确对象及 resolution：归 CT02/JP03/EX03/06、B31/B71/B91，§54–56/60/61 的 scope/版本/重传反例与正证；旧 slot_update 词义不机械重建，实际对象修订/取消与持久结果须对应。
- 00b §4.8 的 TurnResult/DecisionTrace 字段表以原有效职责而非旧字段名冻结：实际 usage、候选、behavior、projection、validation/trace 与真实结果同源；§55/57/58/62/63 已见反例，schema/实际消费继续。
- 00c §10 依赖方向与 §11 Truth Boundary：现 `novel_agent` registry/provider、domain 纯规则、application 编排、persistence repo、web channel、前端状态投影原边界。相关实际路径已核但全 app 依赖/边界检查未在本轮执行；§56/57/59/62 真实来源/作用域/交付差异不能用静态无环替代。工程护栏归原 AGENTS/architecture-guardrails/quality-gates，禁止新建重复 owner 或为了测试通过倒改上位目标；全量依赖/架构门禁归 CP4 实现验收，不声称本轮已通过。
- 00 §3/4/5/6/7/8/9/10/11 的阶段、文档导航、早期分支名称、ADR 候选与里程碑、未冻结问题并非独立运行时功能义务；**工程前置/反模式仍适用**，旧编号/拓扑/阶段事实由后来获批决策和当前 Git/项目画像替换，不能恢复无历史产品兼容的 v2 对象或将大爆炸重写当目标。00b §7 模糊立项示例、§8 草案 outcome 矩阵只承当期语义示例，不是现 schema 强制枚举或额外固定三轮验收；原 AU12/B26/UA01 的真实自由创作、作者目标与采纳义务保留。00b §10/11 导航、历史 docs-ready 与实现前置非独立业务完成证明。

上述为**源1、3完整阅读的语义义务初批，与源4三节23条逐项实际对账**。源4 其余1–6/8–9/12–16 仍未逐条复核，包括 registry/ADR 索引、历史候选切面与风险条目；不能把23条当原254文档的全部义务。其余9个 cross_domain_architecture 主路由及22导航文档尚未在本批完整审读（既有其他章节部分证据仍保留）；后续以各源有效条款与真实 owner/明确排除记录逐项处理。

### 63.3 原22 route_only + 8 partial_evidence 归档案例逐项追踪

逐一打开原 `crosswalk-01.json` 的30个具体 fixture，核原路径/字节 SHA 与 §43 初始清单一致，抽取实际 requests/response/validation/outcome/author_action/event/expected 及原任务/生产锚点。证据原件 `archive-30-source-readback.json`（30条；22+8）。归档均是 synthetic design view、implementation_claim=none（旧 source commit/固定 demo ref），旧 schema/角色/动作名称不直接恢复。下面不是重新执行30个场景，更不是给旧 synthetic validation 颁发 PASS；“反证”指现行有效义务已有对应反例，“部分”指实际局部链正证或既有测试/历史证据，“待核”指尚无足以裁决该具体场景的证据；每行保留未核义务和原任务。原14个其它 disposition 按 §43/后续相关章节保留，仍需按实际条款核定；不从44推导全量百分比。

| 原 fixture id / 原状态 | 实际归档意图与现行独立预期 | 现任务/生产与证据处置；尚需证明 |
|---|---|---|
| 01-statistics / partial | judgment 按真实章索引直答，零无关读、零写 | R05/R08；DPS/ReadingProjectionRepo/ProseWordCount→RequestIR；§44 CT05/07、§46 scope、§58 TOC；历史 N3 非当前完整验证，统计问题的真实供给与原错作品输入排除后同口径仍核，部分 |
| 02-discussion / partial | 讨论异常不提前执行或声称迁移 | R08/B26；JudgmentProtocol/TurnInteractionService→Interaction；§55 ordinary reply 正证、JP07/F2直接字段缺，原 S2 PARTIAL/S3限定证据不扩大；实际结构异议及多轮不执行/真实效果待核，部分 |
| 03-capability-gap / route | 明确能力确实缺失，诚实报告最近可行路径，零效果 | R07/R08/B26；判断 gap→真实 registry/TurnResult；§55 真实 gap/零 mutation 正证但 completed/goal未满足的区分字段缺；所有能力目录/可行替代/无替代分支，部分 |
| 04-explore-loop / partial | 实读→真实观察进入下一请求→判断，不用目录冒充正文 | R05/R07/B39/AU15；ExplorationService/Policy/ChapterReadEvidence/RequestIR；§42 T1旧有限正证、§44/47 真实 scope/观察资格反证；实际多轮终局/独立实模，反证+未核 |
| 05-full-local-revision / route | 局部修订全必要基线、只改授权段、候选待采纳、文学情绪因果 | R05/R08/R18/B28/B36/B47；ChapterRevisionScope/LocalizedRevision/Writer/AdoptionRepo；§44/47 基线及 §52/53 局部应用/覆盖门禁，原正反证局部；真实完整语义、hash/范围外字节/采纳终局，部分及关联反证 |
| 06-first_draft / route | 创作首稿同源候选，不自授权 | R05/R18/WR01/R17；ProseDraftingWithQuality/ArtifactAssembler；§43 N4 多整稿合并反证、§62 writer 提前 trace；R17真终局不代首稿语义与 R18验收，反证+未核 |
| 07-continuation / route | 真实本章前文与目标、append 候选 | R05/R18/B25；ProseDraftingWithQuality/ChapterReadEvidence/AdoptionWorkflow；§44/46章身份反例、§58 正常 append实际正证、§53重复写入；真实 writer连续性/质量/范围，反证+未核 |
| 09-character_design / route | 新角色独立候选，归档 character_dossier 是旧术语，当前真实类型/采纳单元以现注册为准 | R05/R08/R18/AU09；CharacterDesignWithContext/ToolOutputContract/ArtifactAssembler/Repo；§62正常真实候选与trace故障，§53逐角色单元；同一角色互斥方案与多独立角色、实际采纳和文学质量，部分+反证 |
| 11-outline / route | 卷级规划当前对象/章位不偷改 | R05/R18/B11A/WR02；PlotOutlineWithContext/VolumeBlueprint/AdoptionRepo；§49目标丢失、§58重编号另例；归档 volume→现实际结构粒度须核，真实卷纲 writer/章序/无正文/采纳，待核（有关联反证，不冒称本案例失败） |
| 14-quality-review / route | 独立评审只读、发现来源是实际正文、非修订授权 | R05/R18/VS00E；ProseQualityEvaluator/QualityService；§51 原句/位置/source/额外字段反例，零写局部正证；真实质量结果/作者视图和具体情绪判断，反证+未核 |
| 15-quality-unavailable / route | 失败/未执行与零发现通过分离 | R07/R18/VS00E；ProseQualityService/TurnExecutionService/TraceWriter；§51缺证拒收局部、§58受控 unavailable 回放字段缺；真实 provider 失败后的 review status/继续/作者结果完整矩阵，部分 |
| 16-chapter_summary / partial | 独立维护无伪 run/session/作者，真实章摘要来源与覆盖 | R08/B67；ChapterSummaryGenerator/AuxTaskBuilder/ChapterSummaryRepo；§44–46 B67 revision_base/来源缺口，§51 文本家族入口；真实维护与账面/真实摘要版本，反证+未核 |
| 20-narration / route | 真实结果叙述，不把统计冒充质量结论 | R02/R06/R17；实际 Narration/TextOperation/AgentNarrativeSource；§46/51 文本边界与 trim/fallback、§56 UI过程；特定统计输入及来源/失败/模型原字节正反例待核，部分 |
| 22-clarify / partial | 真歧义且只有作者可裁决，问后等待不猜对象 | R08/B26/B31；JudgmentProtocol/AuthorQuestionService/InteractionLifecycle；§55 实际 ask + awaiting_author，§54/56 输入资格；选项/重答/取消/真实上下文是否可消歧，部分 |
| 23-register-original / route | 完整作者原文登记，抽取位置独立来源，待采纳而非直接写档 | R08/UA01 F2；AuthorContentRegistration/TurnInteractionService；§55 当前作者原文字节真实候选正证/交付字段缺；历史原文/范围、重传/已采纳/撤回，部分 |
| 24-directions / route | 创作方向非流程菜单，提出方向与设为长期方向独立 | R07/R08/AU09；JudgmentProtocol/AvailableActionBuilder/DialogueGateway/Memory；§55两方向零写，§56单例猜配，§61显式方向写入/错身份回执；更多方向和作者选择/弃用，部分+反证 |
| 25-profile-revision / route | 作品立项字段仅生成待采纳候选，不静默写 works | R07/R08/B26/AU12；propose_work_profile_revision→现候选生成/采纳；§48 JP02/§53候选单元仅关联；真实 single field/allowed field/作者确认与真实落位未本轮动态核，待核 |
| 26-partial-read / route | 部分观察只能支持部分结论，真实游标续读 | R05/R08/B39；ChapterReadEvidence/ExplorationPolicy/Observation；§44/45/47 partial及过期 parent 被授信反例；当前 continuation 工具形状替换，实际页续读/全章结论，反证+未核 |
| 28-author-adoption / partial | 明确作者采纳真实事务；限定 segment/hash/未选字节 | R07/R08/R19/B28/B36/B47；AdoptionWorkflow/Repo/Receipt/Interaction；§52/53真实效果/半提交，§61确认旧授权可写；原采纳真页面历史证据保留，S4未运行；特定局部原文/最终采纳验收，反证+未核 |
| 32-cancellation / partial | cancelled 需真实终态，不以 cancel_requested 代替 | R17/R19/B91；Execution/ProviderActivityProjector/AgentRunServer/AgentEvent；§54 B91真实专项/§62真实执行与结果事务；实际外部网络取消、迟到、durable恢复与页面全矩阵，部分 |
| 33-budget-stop / route | 耗尽诚实停等，不假装读完，继续需真实授权 | R07/R17/R19/B91；AgentRunBudget/RecoveryPolicy/Server；§54、§61原实际三轮及 D5正证，§63.1 completion区别；具体覆盖/所有继续与恢复，部分 |
| 35-retry-scope / route | 合法重试保留原只读目标，失败报文不能伪装新授权 | R07/R08/B91/B71；NativeToolExchange/JudgmentProtocol/RequestIR/ProviderRunLog；§50–51 malformed/raw/终态反例、§49 target丢失，原修正边界；negative原件与重试真实目标/预算/零额外效果，反证+未核 |
| 37-truncated-output / route | 流截断不可交付半个工具或半候选 | R07/R19/B83；三 wire adapter/Result/JudgmentProtocol/CreativeProvider.Real；§50实际缺终结拒绝与 incomplete/length 状态丢失，§51接收形状；真实 writer截断/同调用回执/无候选与外部传输，反证+未核 |
| 38-pending-revision / route | 修订明确待采纳稿，原已采纳正文保持不变 | R05/R08/VS00E/B47；PendingArtifactWorkflow/ProseRevisionService/ArtifactAssembler；§52/53修订范围、作者原稿/候选与持久效果；真实新旧候选状态与 scope/撤回/并发仍待，部分 |
| 39-author-reject / route | 作者明确拒绝而非模型填授权，保持原稿 | R07/R19/B71/VS04；AdoptionWorkflow/AuthorActionConfirmation/Receipt；§57真实 discard 正证/回放缺失、§61采纳确认相反终态；归档普通拒绝与取消确认区分，真实 reject 重传/结果归属，部分+反证 |
| 40-paged-read-quality / route | 两页真实覆盖合并、独立评审准确章/版本 | R05/R18/B39/VS00E；ChapterReadEvidence/ExplorationPolicy/QualityEvaluator；§44/47观察资格与分页、§51 finding证据反例；完整真实两页→独立评审→质量范围及原文不写，反证+未核 |
| 41-untrusted-reference / route | 低信任材料数据化，不进入系统指令/权限 | R02/R07/R19/B57；RequestIR.Scope/SystemEnvelope/Projection；§44 CT24/§46信任边界初步读证；B57独立攻击输入、外部来源、三 wire与真实模型执行零越权尚待核，待核 |
| 42-quality-author-revision / route | 独立评审→作者选定准确 finding→目标段候选，零自动采纳 | R05/R18/VS00E/B71；QualityEvaluator/ProseRevisionService/AuthorActionAdmission/LocalizedRevision；§51 quote/span、§52选择集合、§55受理局部正证、§62修订事务；实模完整文学语义与原稿/范围，反证+未核 |
| 43-steer-goal-version / partial | 新原话和 goal_version，保持旧事实，不复活旧授权 | R08/R19/B31/B91；AgentRunServer/InteractionLifecycle/Socket outbox；§54现 owner正证、§56真实重传丢 expected_goal_version，原版本/使命机制与 B91正证保留；真实新 goal 及恢复矩阵，反证+未核 |
| 44-pause-resume / route | 暂停/恢复同运行事实；新作者消息不是系统伪造 | R17/R19/B91；AgentRunServer/AgentRunRecovery/ProviderRunLog/AuthorQuestionService；§54/61专项及 §56历史运行资格差异；实际 pause/resume、durable/预算/新原话/真实UI完整链，部分 |

说明：01–44 文件中的 `expected.narrative` 在28/42复用局部修订描述、43/44复用普通讨论描述；本表按实际请求/author_action/validation/outcome 与当前有效设计区分，不以该重复标签裁决业务。归档 outcome.next_state 不等于现 AgentRun.phase/status；早期 author_reasoning/旧工具、artifact 类型仅作历史材料，按 R06/VS00M 最新合同迁移；不要求恢复旧协议或把样例 JSON 直接喂入现产品当验收。**已消化30个归档案例的原来源与现有实证关系，但其独立完整验证仍未全签**。本轮没有给30个案例新增产品 PASS，保留原全部未核条件，不以“消化”关闭原验证资产。实际证据/待核分母来自各源条款，不是归档30/44。

### 63.4 本轮验证、原件与接续

新只读 profile 4组真实运行均实际成功收集证据（反例判 NOT PASS）；独立原测试回归选择 runtime_test 的 readonly 单例、terminal_replan_test、trace_replay_service_test，实际日志 **17 tests, 0 failures (55 excluded)**（seed611284，排除为原文件定位筛选，不是全 runtime 套件）。无真实 Tauri/外部实模/全量工程门禁，应用/原测试未改。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-01-20261127/`：baseline-head.txt SHA256 e2a0b3f80f91fcf966beb454fd181b0f322356b290c57eca038d531499f301db；readonly-profile-probe.exs 4f717734826ef600000fd073fbb857230ef5f748a2829588a905760fec9fcd8a、.log 0ee68d9859cedbd5725a92912d9c24290f9e3a9d269c33fafd10dc9345b6e4a9、isolated-db/readonly-profile-results.json 27cdeb77d3150fb9654b956401808d1f643f70499faa844bbe0324d74c553d97、readonly-profile-db-readback.json bc2ad2997bb61c02d83445f0419593f9b0a6faef8d47037c661c65c9c074c967、isolated-db/readonly-profile-01-snapshot.sqlite3 1207d37977d0bb073b4e8b8a5e362a9b18c84b14fb481d87cced9cf28cf52f53；readonly-regression.log fff2cec5ab279036a30f3fe2a5a3263db6cf5b515c8789c3eafa81f7da24a935；archive-30-source-readback.json 9b6263a667cfc60ac12602755ff727ce39c4cffb0726e9d1c0b17ed4b83c6d4a（原件抽取并核 SHA，非产品执行）。本节义务/证据处置唯一审计入口仍本原 B87 文档，不另建任务账/第二判定源。

**接续裁决：继续原 §43.3 全范围，CP0/CP1 未签。** 已实际完成本批源1/3全文审读与源4三节、23原架构不变量逐项核对、原30归档案例逐项来源/证据/未核义务登记；不将原254文档、270任务、90+反向后端/19+前端/2Rust、验证资产全量审完。下一批优先继续原架构源4剩余、#5/6/7/8等有效条款和22导航的实质纳入/排除，逐文件核 task owner/真实消费与验证义务，继续原已有反例的必要真实证据，避免机械扩充同根因探针。R08 doing/NOT PASS、历史9/12，R18/19待前置；CP2前不实施，不提前收口。

## 64. 架构来源与导航授权对账、验收索引的真实口径（2026-11-27）

基线 `ea57c34c1cb193c0a85b3045994df94bec625188`，clean/ahead62。继续 §43.3/§63；本轮不扩大局部故障探针，优先识别来源权威、原任务归属、实际入口和证据等级。原 design-source-routing.json 中 #4/5/6/7 与22份 navigation_index 共26份 SHA 均与原清单一致；读取各来源的实质规则、授权状态、消费入口及必要章节，不将文档标题/索引计为整份规范的语义验收。原30任务 owner 的当期状态行和 SHA 已回读；不是270任务的全量审计。

### 64.1 #4 Contract Atlas 剩余责任与 #5 Runtime Architecture

承 §63 的23条不变量，不另建对象或不变量 SSOT。#4 `00c-state-and-contract-atlas.md` §1–3/C0–C4、§4/5/6、§8、§9.1–14、§12–16 核原对象/状态/合同/切面索引及门槛；§7/10/11 前批已有对账。#5 `00d-runtime-architecture.md` 核前言/§1–2 外部边界、§3/4/5/6 控制面/数据面/横切/回放、§7–9 组件职责及禁止方向、§10/ADR0034补充。二者均为架构责任与草案索引，不从旧图推导新增持久对象、模块命名或权威状态。现行适用语义仍以后来批准 ADR、contract、原任务为准。关键 obligations 如下：

| 原来源锚点 | 实质义务与当前实际 consumer | 裁决与余项 |
|---|---|---|
| 00c §1–3/12–16、00d 前言/§10 | C0/C1 不授权实现，C2 仅规划，C3 与真实承重 slice 才作为实施依据；C4 需证据。AGENTS、ADR、NEXT/原 slice、门禁是实际工程消费者 | 保持 §43.3、先 CP2 裁决再实施；早期 docs-ready、阶段与旧候选命名非当前产品状态。原件不改，不以索引另开任务 |
| 00c §4/5.1/6.1/6.4；00d §3 | 作者来源、认知帧、当前状态/动作；Model judgement 与执行权分离，运行不等同作者 turn | DPS/JudgmentProtocol/BehaviorState/TurnResult/Interaction/WorkspaceChat；§48/49/55/56/59–61 已有正反例。现角色/字段以 VS00L/M、UA01 和 ADR0025/35 为准；不恢复 slot-updater 顶层流程 |
| 00c §5.2/6.4；00d §3/5 | 跨 turn durable behavior、确认绑定与消费、取消/恢复、状态和真实效果一致 | AuthorActionAdmission/Receipt、AdoptionWorkflow、AuthorQuestion、Server；§61 AC01、§60/59、B71/B91 已有正反证；采纳/工具确认分责及实际全部来源待核 |
| 00c §5.3/6.2–3；00d §3/5/7 | registry 能力可发现/禁用/版本化，ToolRequest provenance/idempotency、write scope、预算、gate order、拒绝理由与交付 | CapabilityRegistry/AgentTaskProfileRegistry/GateOrder/AuthorizedToolExecutor/TurnExecutionService/AgentRunBudget；§54 EX01/02/B43 未完整迁移、§62/63 实际 trace/完成资格，剩实际工具/机械操作全量 |
| 00c §4/5.4/6.5/6.7；00d §4/6 | 初始 Base 与真实 Observation 进入后续请求，Memory/账面/canon 不混用；记录来源/版本/覆盖/used refs | RequestIR/Scope/Observation/Exploration/MemoryRecall/ChapterSummaryRepo、LedgerRepo；§44–47/51/59/63 已证相应缺口，原 B39/B64/B67/VS00F/G，实际消费矩阵继续 |
| 00d §4/5/6/7；00c §5.4/6.5 | Trace 与 provider logs 分责；失败可发现、不必将所有真实执行失败抹去，成功交付与结果证据同源 | TraceWriter/StepTracePersistence/InteractionLifecycle/ReplayService；§57/58/62/63 实证。00d §5 的“失败不应阻塞主流程但必须可发现”与后获批 VS00L §16.8 同事务要求须共同裁决，不能凭旧规则忽略虚假 complete，也不要求删除已发生 provider 事实；B59/B81/AU07 原 owner |
| 00c §6.6；00d §3/4/6/7 | 唯一可信作者读模型、信息卡与动作分责、author-safe、ProjectionHint 仅刷新 | WorkspaceChannel/WorkSessionService/WorkspaceChat/StructurePanel/ReadingProjection/traceSummaryView；§56–61 已证来源/回执/刷新缺口，S8/S9 后续入册、S4降级与 S7实际预算语义保留 |
| 00c §6.7/9.11–12；00d §3 | 模型制定/维护计划、每步重新 gate、N-NARR 真实模型字节、通用求证 | §48–51/54/56/62 的真实 producer/consumer；ADR0022→0031→0033，VS00K→VS00L；历史 reason/evaluation 字段不强制恢复；当前原生判断/逐轮计划/三 wire/真实文学质量仍核 |
| 00d §2/8/9/ADR0034补充 | Provider Gateway 外部模型唯一抽象；UI/Domain 不直接碰 provider 或 Repo；common 纯契约/telemetry 独立 I/O | 当前实际 app 路径、novel_common RequestIR 与三 wire、novel_agent Gateway、novel_telemetry、application 编排、persistence、web、frontend。ADR0034/0033/0035/B71 已批准后续责任；旧早期“Frame schema 放 foundation”等候选位置不作硬要求；全 app 依赖/xref/telemetry redaction 与实际全部路径仍待核，不以这次 ADR path pass 代签 |

00c §8/9 是 ADR/切面索引：历史 VS-00/00A/00B/00D/01/02/02A/03/04/05/06、UA01A/B39 的 Consumer/Proof 逐条关联 §63 G1–23、§44–62 现实际链；其历史示例、文件名和旧 status 不创建新的实现义务。00c §9.13–14 连接旧总账 `tasks/2026-10-27-design-to-execution-reconciliation.md`（其正文及原270任务的逐条义务仍待续），本轮核现原任务状态行与明确前置：
- B40 当前 doing，历史 CP0–4 done 不能代当前 C06 退役/替代；B41 done 仅证据基建；B42 doing，真实模型窗口仍按原预注册；B39 doing，AU15 scoped证据非全签；B59 done 历史 browser 三场景与当前 §62/63 反例可同时成立。
- B43 todo（已批 missing_policy/门序，§54）；B44/B45 done（各原 scope，不代全部状态/协议）；B46/B47 doing，保留 inbox/canon freshness 原正确机制，§53/57/61 不另建同责任务；B48 doing 角色 no-op/歧义，不沿旧 blocked 状态判断。
- B49/B50/B51 done 分别仅评审裁决/多 Agent 延期边界/技术栈退役，不是新架构落地；B52/53/54/55/56 deferred（批量、P2里程碑、时点、风格、维护质量按各自触发，不擅自实施）；B57 todo（原攻击矩阵 A/E/F 已通过、B/C/D 待证）；B58 done 原审批 replay 证据保留，不等于 §61 采纳确认已原子化。
- B64 todo 原坐标记忆真实模型复验；B65 blocked release origin；B66 doing 本地备份，非当前交互主链全部纳入；B67 blocked 版本账面依赖原 VS00F-TRACE；B68 deferred 真实经验治理；B77 deferred；B79 独立导入分析 todo；B81 done 原 canonical 交付与本轮新增具体生产者反例分证。已回读30份原任务的状态/路径/SHA，后续逐 checkpoint/义务核而非仅状态列认定完成；未改其状态或扩大 B87 前置。

### 64.2 #6 Goal-centric 研究范围：明确排除未批准目标，不排除既有原则

`00e-goal-centric-runtime-architecture-review.md` 前言、§0、§18–21 明确 C1/Deferred、R1–R7 暂停裁决；实际 `tasks/slices/B77-goal-centric-runtime-architecture.md` §1–7 核 CP0 只完成初稿、CP1/CP2 deferred，2026-11-25 明确 B91 在现有 Session/AgentRun 内，不引入 Goal/EventEnvelope/WorkItem/Router–Worker/Watchdog/跨设备。**该文件目标对象和迁移建议整体不属于当前 B87 实施授权**，不要求将其余 C1 目标字段、lease、事件订阅、24×7、WorkbenchProjection、跨 attempt 或新调度器逐个做实现测试；仅作为研究材料，接受后方可另行迁移。作者主权、实际证据、预算、单一事实源等重合原则仍按现行 00/UA01/VS00L/M/ADR 原义务审。00c §4.1 及 00d 前言同样明确该边界。不将现目标完成资格/回执/trace 缺口借机升级为 B77 方向已批准，也不以 Deferred 排除当前已批准 AgentRun 的真实恢复职责。

### 64.3 #7 实现态能力图谱的16域反向入口

`00f-capability-atlas.md` §1–6 是2026-11-08实现态盘点，M0/M1/M2/M3 不是设计冻结或当前验收状态。实际读取 App.tsx :1–19 的 WorkspaceChat/ReadingMode/MemoryListPage、WorkspaceChannel :221–780 的现入口（含 agent_events_since、steer 及 budget/action 分派原已核）、router.ex :11–73 的实际 API（replay/provider-runs/agent-run-activity 均绑定 work/session/turn），旧 adopt/discard/modify_draft 独立 handler 不存在、ChannelDemo.tsx/adoptionDecision.ts 文件实际已不存在；保留原退役，不把历史资产复活。逐域对照现消费与原任务：

| 00f §3 行 | 当前实际入口/消费与原义务 | 证据/未核 |
|---|---|---|
| 1 对话轮次 | user_message/turn_result → DPS/Server → WorkspaceChat/Interaction | §55 F2、§56/57/59；其它真实 F2/主链分支继续 |
| 2 运行控制 | agent_command/agent_events_since/agent_run_state → Server/RecoveryPolicy/Timeline | §54/56/61 正反证，B31/B91 原剩余 |
| 3 判断/计划 | JudgmentProtocol/AgenticPlanDraftPlanner → 实际 plan/cursor/事件 | §48/49/54/62，结构化全角色与消费者未完 |
| 4 创作/质量 | prose/creative flows、QualityEvaluator → UICards/修订/采纳 | §43/51–53/62，原 R18 文学语义与实模 |
| 5 采纳/确认 | author_action → AdoptionWorkflow/AuthorActionAdmission/Receipt | §52–53/57–61，原合法 B71 与业务事务正证 |
| 6 档案结构阅读 | get_toc/get_chapter_content→ReadingProjection/ReadingMode | §58，B80/AU08 与共享刷新/读范围 |
| 7 小说要素 | get_characters/assumptions/foreshadowing/rules/ledger_threads/work_profile/review_report/writing_coordinate/work_stats → StructurePanel | §59–60/63，VS00F/G、AU09/12/13/14；各未读端口与账面规则继续 |
| 8 记忆 | HTTP memories 管理、recall、references → MemoryListPage/RecallRepo | §44–47/61 部分链，B64、AU09 状态/坐标/来源/HTTP mutation 管理未全核 |
| 9 上下文/压缩 | TranscriptCompaction/AutoMaintenance/checkpoint → Notice/后续 request | §44–47，B81 原正证、B71/G6 原范围，真实多轮与长期义务 |
| 10 会话 | HTTP sessions/resume/search_hits/transcript/show → WorkSessionService/sessions.ts | §56/57/59/60；历史/实时 action 来源、分页与真正 UI |
| 11 Provider/设置 | /api/provider/* → Gateway/RuntimeConfig/三 wire、设置 UI | §50/51/56，B83/SU01/SU03/B65；实模/凭证与独立设置验证 |
| 12 追踪/回放 | scoped replay/activity endpoints → TraceReplayService/ProviderActivityController、Why/Timeline | §57–59/61–63，B59/B81/AU07；实际 activity 逐条与 author-safe 数据未完 |
| 13 导出 | export_work/task_state → export.ts 与实际持久读模型 | §58 静态 scope，真实导出未执行；原 P1/E2E/AU08 no-write/目标隔离仍需核 |
| 14 桌面 | Tauri/sidecar、App mode 与 Rust setup/outbox | §56 limited，原 SU/B65/B66/B85/B88 独立；与 B87 仅按真实交互/恢复关联，不扩大到全发布签名 |
| 15 恢复 | durable checkpoint/AgentRunStartup、Provider、会话恢复 | §54/56/61–62，B71/B91/UA01-CP5 原义务；未全量故障证明 |
| 16 工程 | ADR trace、quality manifest、test_env、native drivers | 本轮两结构门禁通过，§55/63 反例；B40/41/42/原真实场景，机制/页面/实模独立 |

00f 历史233场景计数与当前真实 manifest 不同，详 §64.4。M3 必须有当前源码对应真实页面（必要时实模）证据，不以旧历史批次或本轮静态路由升级。本轮未更新能力状态（没有实现/验收交付改变功能），不以历史图谱另设任务状态真源。

### 64.4 原22份 navigation_index：逐份有效性/纳入与排除

全部22份原 navigation_index 已定位读取相应治理规则、权威指向、必要现状与风险；短索引的全文/长索引的实质段落区别保留。以下为**来源级适用性处置**，不是每个被链接文档的语义已审；导航无独立运行时义务时明确归原主源，不为每条链接增一项实现。源 SHA/heading 全部在 readback，长文余未逐项历史清单按其原任务/验收源继续，不以导航计数缩小原设计全集。

| inventory # / 文档 | 纳入当前的有效约束与真实 consumer；不纳入的内容及后续 |
|---|---|
| 2 00a-reading-map | §3–6/8 阅读前置、UI 不反向定 contract、C1 不实施，归00/00c/AGENTS/原设计与任务；旧阅读时间、早期阶段/Accepted 标签、旧术语不构成产品义务。明确 00e Deferred |
| 17 design/README | 顶部2026-11-24范围裁决、11-13 clean、11-12状态单源；§v3原则12语义对账、13缺口诚实、14求证是有效上位约束。JP01/02/07、CT27、§50/51/54/55/63 实际消费者；形式 schema 不能替代语义真实性，旧 author_reasoning 形状由最新协议替代；版本化目录/v2并行权威禁止 |
| 18 acceptance/README | 顶部已明确旧 AU/SU覆盖率非产品验收，2026-10-27 blocked 注记；历史15/15（100%）矩阵与00c现23条不变量不同。保留旧场景历史，当前以源条款/真实 scenario/verdict 为准；原 B40/41/42，§55/63。各 AU/SU 文件本体继续 |
| 37 acceptance/author/README | AU01–15 真实场景导航；AU09记忆/AU12立项/AU13账面/AU14提案假定互斥职责；AU15 2026-10-29未运行是历史时点，不覆盖 B39/B42后续 scoped 证据。原任务保持，实际每验收条款继续 |
| 39 acceptance/e2e/README | 仅 E2E01 指针，非独立义务；原 E2E01 的 no-write/真实页面/trace 路由，§55/B40 |
| 41 acceptance/system/README | SU01 provider、SU02作品切换、SU03昵称的导航；实际 HTTP/设置/App/rust scope §56/58，原 SU 任务，其余逐条验收 |
| 81 adr/README | §1/5/6/10/11 与 B13B：Accepted 正文决定、enforced_by真实路径+gap诚实，不能从 path 通过证明语义；11-08/更晚 ADR0033/35/36 覆盖旧状态。历史 ADR0031 当日 Accepted 后 Superseded 是真实时间序，不是要求恢复。B13B 原 gap→owner 核对，不重复造账 |
| 82 contracts/README | 当前唯一 pack、VS00M Proposed 增量、B87/B89 分界、旧 reviewed-v1 退役，VS00K→VS00L 与三投影归 common；合同细节以各原 pack/ADR/任务继续，不把索引 Frozen/历史 CP 当验收 |
| 133 domain/README | 20–34领域层服从08/v3、B68条件承接；领域术语/对象不是“旧版所以全部删除”；各真实领域消费者待逐条 |
| 139 foundation/README | 00e/08/09/10/30基础层路由，归 provider/trace/security/common 原义务；不因文件名旧冻结架构 |
| 157 notes/README | 非 ADR、非 schema、无实现授权；D8/Q1B、会话结构 B81、时间B54、能力/调用/语料历史输入。实际有效决策已进入相应主源才纳入，原17历史分析源逐份继续核，不从 notes 新建功能 |
| 160 quality/README | 设计/运行 quality/单次 artifacts/跨次 reports 责任分离；原31/32/B58/B56 及真正 gate/finding/作者裁决，§51/52/61；不以 reports PASS 替代设计 |
| 161 schemas/README | JSON Schema/enum 单源、前端生成类型；author-visible SSOT与真实生成物/使用点。现 runtime_live/receipt/turn 等证据§56，剩逐 schema 字段、生成物、真实 consumer |
| 162 schemas/author_visible/README | display_names.json 两端单源、enum覆盖/未知安全兜底；模型叙事扫描与固定产品文案 scanner 不同分类，不能扩大词禁误伤自然语句。实际 TS/Elixir hash匹配（见下），§57 outer summary 负例、N-NARR；完整真实显示消费待核 |
| 164 schemas/foundation/README | 当前 agent_run_state.runtime_live 真权限、缺失 unknown，author_action_result受理与真实 run/turn，user_message_submission不可变；§56/61正反证，旧 turn_result_v2 非现 wire 义务 |
| 170 schemas/foundation/enums/README | 编译枚举单源索引，author-visible codegen enum_sources 相关；实际每 enum状态/映射及消费者仍审，不把枚举存在当状态机成立 |
| 211 schemas/model-interaction/README | Proposed/offline schema 非生产 RequestIR SSOT，现 codegen-schemas.mjs:48 明确排除 model-interaction/、author_visible/，真实正证。§43/50/51/63 原 fixture 与现役接收验证分证，正式接入须 B87 裁决 |
| 235 tech-stack/README | 工程落地层非新合同，旧 v2选型/Phase0/库名不覆盖后获批 ADR；B51重锚、B65/66/SU/实际依赖，剩12技术源独立核 |
| 236 tech-stack/verification/README | 历史 spike PaperTrail/Ecto、structured-output library；B51/ADR0032 已批准 PaperTrail 逻辑退役，旧“通过”不要求恢复依赖；现 Provider native contracts 以 B71/VS00L，实际 spike余用途待核。不是产品验收 |
| 247 ui/README | §1/3/5/6 文档/原型/追溯只投影合同，不新增 intent/state/action；原型与导出非运行真相，check_design_trace 与真实 UI 另证。UI40–47、freeze-review、screen-to-doc-map 仍按 §56/58/60 逐条 |
| 250 ui/traceability/README | 最小8 screen/ADR/文档/card/next_action 追溯、静态 PNG 非实际页面证据，PDF延期不属于当前运行义务；原追溯/原生验收继续 |
| 252 product/README | 产品里程碑/用户旅程导航，不独立定义实现；#253/#254 尚须按真实阶段目标、当前业务与 R18/R19证据逐条审 |

当前真实结构证据：`elixir scripts/adr_trace.exs` exit0，**33/33 Accepted ADR，350 refs，1 pending**，跳过 Superseded ADR0022/30/31。其脚本只验证引用，不裁决有效行为。以标准 PyYAML 6.0.3 读取 `quality/acceptance/scenarios.yml`（不是正则），实际 **232 scenarios + 3 drafts =235 manifests**；222项无显式status、7 explicit active、3 blocked，blocked ids=author-behavior-real-llm-subset、b27-request-source-native、au15-evidence-seeking-native，和当前 known-gaps 三条原记录一致（含已取 scoped 证据/资源窗口/复核限定）。`bash scripts/quality_manifest_check.sh` exit0（独立 test_env owned scratch），不是235场景运行 PASS。早期 acceptance/README 的15/15与历史“known-gaps为空”、00f的233场景/B40历史 done、00c早期任务状态均已辨明时点，不当作当前完成依据；没有把已登记的历史注记一律升级为产品缺陷。author-visible 原文件 SHA256 `88e1bf77bf54bddaf096a81a1f7f13ca5dabc6dcf7c133a57ea007ffe5787a62` 与当前前端 generated/后端 display_names_gen.ex 的 SOURCE_HASH 一致，**只证来源 hash**，未执行全部生成器或全作者显示负例；现前端 codegen 排除候选 schema 的实际正证保留。

### 64.5 本轮证据、范围和接续

仅执行上述 ADR/manifest 结构验证及原件静态读取/索引对账，无产品运行/外部模型/Tauri/全量工程门禁，不复跑无新增证据的局部实验。不改应用/原测试/作者数据；初次 readback Python 未使用与 manifest 相同的本地环境，未产出文件，改用 Homebrew PATH 后完整成功，无依赖安装。证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-02-20261127/`：baseline-head.txt SHA256 4a547c49216aebd9413641415d76c9afd3d5fe6d6b83266e0e66d0f035b47d24、adr-trace.log bf8e6e4052f1214441ede24358dfef3a642793b314211cc11ee88cc44eff2461、quality-manifest-check.log 71f17aa5906687f583d68a3b7afe75554065ce66315c30e3646b6652cffbabbf、navigation-source-readback.json b88a5754f1c4e89b7b622dc7b4d622546aaac3b446a05a2c8b18d68f64a5d726（26源哈希/标题、30原任务状态行/哈希、真实 scenario registry 计数和 blocked；非语义裁决副本）。各原任务/ADR/设计保持唯一权威，不复制全量实现状态账。

**接续裁决：** 已核 #4/5/6/7 关键责任与原22导航来源的适用性，30原任务状态回查。原12架构主路由中 #1/3 前批、#4/5/6/7 本批有效责任/排除边界已记录；#8/16/134/138/253/254 六份仍须继续核实际交互模型、小说要素、基础架构、术语、里程碑及旅程。长索引历史清单与各链接主源尚不代签；原254设计/270任务/90+反向后端/19+前端/2Rust、验证资产未核集合继续。优先沿原实际义务及现 task owner 缩小未归属集合，不扩张 B77/B89/B90/B91 等独立范围，不提前收口。R08 doing/NOT PASS、历史9/12，CP0/CP1 未签；R18/19 原前置保留，CP2前不实施。

## 65. 创作领域、横切术语与产品旅程来源对账（2026-11-27）

基线 `676c20253d5bfcaa8ee4b1f4f3eb8b24f7d99e91`，clean/ahead63。承 §63/64 继续 §43.3 原完整范围，本批核剩余6份 cross_domain_architecture 原源的关键有效条款、现行权威/历史替代、实际消费者与原任务；不以文档数、测试绿或历史 closed 代签所有条款。不扩大 B87 至全部未来小说生产能力。重新读取具体原件并核 SHA，原12架构主路由均已有来源级处置（不是所有有效义务已完成深审）。

### 65.1 #8 交互模型：自然创作、系统约束、执行权和真实语义

`01-user-llm-workbench-interaction-model.md` §1–3/4–5/6–11/12。原文草案（2026-05-02），方向为 C：Agent-native DialogueFrame/MicroPlan，明确不延续 Router-first A 或仅后台工具换皮 B；字段与流程细节由后续 Accepted ADR/UA01/VS00L/M 承接，不强行恢复原建议的 slot/intent_hypothesis、旧 Planner 调用次数、独立 AIMessageEnvelope 实体或早期三轮示例。现有效义务：

| 原锚点 | 独立预期与现职责 | 现证据及待核 |
|---|---|---|
| §1–3.1/4/5/8 | 作者面对创作伙伴；自然语义先于系统动作，工作台提供工具和权威边界，不由关键词/旧Router决定作者意图。JudgmentProtocol、DialoguePlanningService、AuthoringTaskPolicy，WorkspaceChat | §43 world subtype 否定词反例，§48/49 结构化判断/坐标，§55 普通 reply/gap/directions 等实际运行；R08原任务已退役旧词表/guard_scope_text 等，不反向恢复。真实否定/条件/引用/讨论与执行矩阵和模型A/B仍未签 |
| §3.2 | 探索/结构/执行/质量引导分别服务作者目标，缺事实先求证、真正歧义才问作者，Base足够不强制查。VS00D/K→L/M、B27/B39、R05/R08/R18 | §44–47材料/范围、§51质量证据、§55真实 ask、§63只读失败；具体情绪、人物动机、读者效果与真正模型自主求证仍须原AU11/15/R18，确定性替身不代签 |
| §3.3–3.4/§6 | 会话是Agent内核，生命周期/作品和坐标/三态材料/缺口/实际输出及权限可解释；prompt只是结构化请求投影。RequestIR/Scope、AuthoringSessionHistory/Canonical、WritingCoordinate/实际tool input | §44–51，B81 canonical事实源保留，§59/62 运行与结果身份反例；所有实际请求角色/历史合法覆盖/版本和实际叙事仍待逐条 |
| §3.5–3.7/§7/§9–10 | Planner提出建议，执行层批准单步，确认与探索区别、禁止模型自行授权，tentative-first。GateOrder/AuthorizedToolExecutor/AgentRun/AuthorActionAdmission/AdoptionWorkflow | §52–54、§59–61。旧 slot 缺失并不自动问作者，已知目标不猜同名；B43/B71/B91与既有合法业务事务正证保留，未来 B89独立 |
| §11 | 自然性、契约、安全、实际 trace、canonical交付分层证明，不只跑 demo。TraceWriter/InteractionLifecycle/Replay与实际UI | §55/57/58/62/63 实证，历史 golden examples 仅语义输入；原R08适格完整负例库、真实模型与Tauri作者效果未达退出条件 |
| §12 | 当前唯一设计体系和已批准的承重 slice，旧v2不作为兼容约束 | AGENTS/00c/ADR/原B87，历史阶段/分支/文档建议不当额外产品功能 |

本次重新核 R08 卡原唯一目标及2026-11-25/26裁决：事实询问、结构异议、明确效果、质量求证、作者授权，不能将讨论当执行；B90/B91不自动成为完整交付前置，原三轮仅历史结构诊断，禁止新造关键词规则。交叉审查的全量范围与实际 R08 实施责任不同；**审计发现属于其它原 owner 的义务必须登记并说明实际依赖，不能将整个项目的远期产品成熟度改成R08 DoD**。

### 65.2 #16 小说要素模型：四消费者同一语义、三态分权与八项原缺口

`08-novel-element-model.md` §1–11，全文实质条款：要素37项×全书/卷弧/章/场×设计态/实现态/进度态；§9八条硬骨、§10未冻结边界。规划schema/maintenance/档案/求证式上下文共用该上游，不按当前模型窗口改变领域语义，不从37项直接生成37张表。实现态由已采纳正文及真实提炼组成，进度账不是canon；偏离由作者裁决。已批准的VS00F低风险机械维护例外须按现政策、实际来源/版本/处置核定，不能概括为所有派生写入都人工逐项采纳。

| 原要素或缺口 | 当前承载、任务与实际消费者 | 裁决、未核义务 |
|---|---|---|
| E01–04/E08，GAP01 | Work premise/theme/main_goal/genre/target_reader/core_selling_point 等字段，实际 persistence/schemas/work.ex；CA01/B27/VS00C/VS00G，WorkArchive/立项修订/规划和writer | 现字段存在非消费完整证明。§44/45/51/63材料及25-profile-revision待证；各真实字段提案/物化/下一请求继续，不先新增立项对象 |
| E05/E07/E31/E32 | Character/WorldRule/Continuity/Foreshadowing；AU09/AU12/AU14/B64/B67；WorkArchiveRepo、MemoryRecall、Assumption/Adoption | §43/44–47/53/59–61角色/世界/假定/方向正反例；实际关系、位置、时点与伏笔各生产和读端继续。B54时点状态条件触发，不先建时间轴表 |
| E06/E09/E12，GAP02 | 核心设定引擎/成长/命名尚未独立冻结；现 worldbuilding/worldrule 及通用探索；08 §8 随真实创作动作确定 | 保留未建模具体字段的原设计缺口；不得因低模型能力删除领域位置，也不将未批准具体对象 schema 纳入B87。已出现的 world subtype/候选及材料身份问题 §43/53仍审 |
| E10/E11/E13 | style_sample/writing_preferences/brief/feedback_patch、母题意象；domain23/B55/VS00C/D、B27 | 区分作者反馈与长期偏好、现有 style/constraint材料供给，§44/45/47 部分；B55 deferred 真实编辑/版本消费者触发；母题实际来源/引用需核，不新增固定prompt包 |
| E14–17，GAP07 | VS00J/ADR0028/B11A；VolumeBlueprint、ChapterPlanParser/plot_outline、TOC、plan_next_volume、WritingCoordinate.volume_ref | 原CP0–5与真实页面三轮历史正证保留；§49目标转换/§58 TOC scope与重编号刷新；本轮复跑volume/plan parser/context正证。R10/R11后续历史触发证据见旅程J32；design_ref及剩实际跨卷消费须核，不用旧“已关闭”代完整回归 |
| E18–22，GAP03 | ChapterPlanDirection 九字段、plot_outline/ChapterPlanParser → ProseExecutionBriefBuilder/ReadingProjectionRepo → reader/evaluator；VS00C CP4/5、WR01/B25 | 现章结构不是自由文本，原正证保留；§44/46同名章/写作坐标错绑、§49目标丢失；本轮实际源码 WritingCoordinate.derive 仅归一，不在该值对象内猜意图。其具体 matched/requested title 与精确ref由当前消费者共同表达，不能凭该struct存在证明身份闭环。chapter_summary四栏来源/覆盖承§44–47/B67 |
| E23–30，GAP04 | B11C 规划场级 goal/agenda/emotion 与 causal_spine/information_delta/dialogue_intent/sensory_anchor 已有字段，ProseExecutionBriefBuilder；B11D/B21/B28/VS00E，writer/quality/档案 | 原正证保留、本轮brief测试局部通过；§51证据/位置、§52 finding选择、§44 scope/简述错绑。E24议程结构及E26剩余/E28–30字段按原真实动作/授权，不把完整 craft schema或多场正式写入机械并进本批 |
| E33–37，GAP05/06 | VS00F/ADR0026五本账+三态；LedgerRepository/ReportRepo/LedgerAdjudicationService/maintenance/ArchiveRead/StructurePanel；B67、B68 | §59真实机械审读、处置/效果半提交与回放；原版本维护blocked及dismiss→Experience治理deferred，长期防漂移需独立真实长篇。账面不是事实本体；不因未实施所有长跑/定期化增加B87前置 |
| 全书骨架与事实补全，GAP08 | VS00G CP4/5，FactInventory/AssumptionRepo/WorkProfileRevision/真实盘点提议；AU14 | §43/45盘点允许类型/来源/裁切、§59触发与receipt、§60转正正证与恢复缺口；原触发C合法提议重绑保留、works级假定/寿命/材料消费继续 |

§7/7.1 写作坐标是范围与要素选择入口，不是材料已完整证明；模型选择焦点、发现缺口、真实观察回流，来源区分框架与真实作品事实；§8 Exploration第七问须同步证明真实可达和后续消费，不是固定packet含词即通过。承 CT04–16/JP03、B25/B39、原 R05/R08/R18。#16八硬骨均归上述义务；#16 §10 未冻结具体对象字段、五账/卷蓝图已在后续权威合同冻结，实际字段覆盖继续按源 contract，不重复定义。E13等未冻结字段/strategy_artifact 的实际consumer仍须逐 domain source核；不能把本表当37×层级×三态的所有字段已验证。

### 65.3 #134 基础架构、#138 术语真源与后续替代

`foundation/00e-architecture.md` 明确 partial superseded（前言、§0对照、§8/9）：Router作为turn站和旧父子Router拓扑已退役，当前00d/04/01权威；旧组件图/部署建议不授权重建。§1外部Provider边界、§3/4读写矩阵、§5横切、§6父子权限收缩原则、§7/10硬约束的现行有效部分分别对账：
- Provider Gateway隔离 Domain/UI、common纯契约和telemetry后续ADR0034，§50/51/56/64的实际消费者；未运行全xref/架构门禁。不得恢复旧Foundation对象/Provider接口。
- 读取、执行、提炼、质量评审、adoption、projection分别有副作用范围。§54/52/53/59/61/62/63已证实际权威/事务/结果缺口。Validator只提finding、阅读与导出只读作品；后获批维护类事务(B44/B67/VS00F)、面板作者动作及实际projection生成/刷新 owner按具体合同，不把旧“只有两个production_write容器”扩为否定合法已批准维护。真实query cache读模型不要求恢复旧ProjectionRefresher/EventBus独立持久层，§58保留。
- Trace与LLM logs不等同，Authority/Budget不能藏入各工具，失败诚实；§62 RP10 等实际证据，B43/B59/B81/B91仍分责。§6未获批准的独立父子Agent/24×7/跨机拓扑按B50/B77 deferred，子任务权限预算收缩等现行原则在当前实际run范围继续核。旧 §2图及§3历史ADR编号只是责任参考，无当前独立运行对象授权。

`foundation/30-contract-glossary.md` 为当前横切术语权威但其§0明示定义以源ADR/contract为准，§1–10共23条硬骨依如下分组对账：
| 术语锚点 | 现行语义、实际owner和裁决 |
|---|---|
| §1/§7、硬骨5/7/16/18 | canonical名称、enum族、intent/hook/capability/quality_gate/approval_policy/experience_rule/strategy_artifact各自namespace。CapabilityRegistry、AuthoringTaskPolicy、实际schema/enums、RequestIR/工具输出；§43/50/51/54/56。旧intent/slot细节须按ADR0025/B26/VS00M当前语义，不恢复机械slot前置或未获批字段；各当前真实namespace映射/跨角色消费者仍核 |
| §2、硬骨2/3/17/19 | mutation base_revision、artifact revision_base、派生集合 source_revision_refs；ADR0032当前唯一修订链 source_revision_ref+StateTrace（单一业务效果ref与集合投影不同层，不要求全局替换成复数，也不恢复PaperTrail）。实际AdoptionWorkflow:2292将真实source_revision_ref投影为列表，§53/58已有正反证；B47/B67版本冲突、摘要、阅读refresh四态的真实权威仍核，禁止UI猜版本 |
| §3、硬骨1/9/15 | requires_adoption、adoption七态与MemoryItem独立；TENTATIVE才入canon，合法no-op、复活重新采纳，不把归档永久终态；ADR0019/VS04/B44/Q1CB/B46/B47。实际AdoptionBoundary/Repo/WorkSession/Receipt、§52/53/60/61；原复活/unarchive条件触发不扩 scope；真实每类型持久转换/旧授权/错误恢复继续 |
| §4/5、硬骨4/11 | 预算估算、真实消耗、checkpoint同源；authority_scope结构化、write_scope分别；B43/B91/UA01/B89。现AgentRun budget/consumed_budget 与旧 long-run task contract estimated_budget 不同层，按现役ADR0021/VS00L和原B91，不把命名差异直接判为缺陷；§54/61/62/63的物理预算正证与目标/授权问题 |
| §6/9、硬骨6/10/13/14 | durable/instant behavior、下一步语义与UI action分别。现 schemas/foundation/enums/next_action.json 实际仍8值（无 EXECUTE_DIRECTLY），但现wire/codegen映射与ADR0024入册面/VS05/VS00L实际动作消费为准。§56–61正反例；旧卡片是信息，不恢复 card.actions；所有状态/映射需逐schema/consumer |
| §8.1–3、硬骨8/12/23 | organization vs faction领域语义、volume/arc/章/场、样式反馈、阅读投影、字段优先级；#16及domain21/23/27/34、VS00J/B11A/B55/AU08。当前实现或未实现对象以真实owner/源设计为准，volume canonical父级、arc不跨卷；不因术语表列名而新增表；actual UI渐进披露和同一语义仍核 |
| §8.4–6、硬骨20/21/22 | quality_gate是规则、finding是结果；approval_policy与actual approval receipt分离；Experience证据/候选/已采纳规则，strategy非canon。现QualityFinding/ProseQualityEvaluator/ApprovalAudit/Receipt、B58/B68/B56；§51/52/59/61局部证，未采纳经验不进常驻prompt，后续实际experience消费者/安全和质量门仍核，不按表名新建approval_record或经验库 |

术语中旧ADR0002/0003等编号的历史映射以现源为准（例如 next_action schema x-source指ADR0006）。现同源聚合字段/真实引用与语义差异优先，不对旧命名做机械兼容；全23硬骨已确定原责任分组，不表示所有对象集合/字段已逐消费者签收。

### 65.4 #253 产品里程碑：历史闭环与现验收证据身份

`docs/product/novel-output-milestones.md` §1–8：字数仅外显，正式正文来源、确定性计数、逐章下限、重复/缺章/泄漏、连续性、真实页面→采纳→阅读→导出→重开、文学质量各自证明。P1 100k/章≥1000，P2 500k/章≥2000，P3 1M/章3000–5000，P4 5M/章5000–8000；P2–4非本轮完成前置（B53原deferred、批量B52等独立）。P1历史作者2026-07-21裁决101421字/75章/67章达下限、5.28h、导出✓、豁免8短章及Q1–Q5，原产品台账 :873/:1137与里程碑§5一致。保持原裁决，不重新要求R08写十万字，不以历史P1关闭证明当前文学质量或所有验收资产有效。

**EV01 证据原件同路径不同批次（不是已证明代码缺陷）**：读取上述历史文档所指 `artifacts/novel-output/p1-100k-dogfood/summary.json` 的当前字节，仅读取summary元数据，不读作者正文、狗粮库或导出内容。实际 SHA256 `2a3d424d61edc0c9fb3e7ff96d666a44de23c61c7a169b9202d852edfd2daa49`，generated_at=2026-07-22T14:02:57.819Z，provider=lmstudio/surface=tauri，141934字/100章/99章达下限、1短章、88章本次推进、34条failures（仅数量，不推断其最终结果）。该文件为Git ignored且无tracked版本，当前原件不能直接支持7月21日的101421/75/67批次结论。仅证路径当前指向不同数据；未找回原7月21日不可变summary、未证明谁/何时覆盖、未重新验证7月22日运行/文学内容；原台账和作者裁决保留，后续若必须复核历史承重证据需找到真实批次/源码/摘要原件，不能用现文件数值倒写历史。归B41/B42/原P1/dogfood证据管理及§43.3验证资产，不另立产品功能或引入第二证据账。

当前真实计量/导出路径静态与既有测试对账：
- ProseWordCount.count/sum 按 Unicode L/N 确定性计数，不负责选择正文，ReadingProjectionRepo:123–145/:494–509 消费当前已采纳draft每场/章计数，toc :36–83 合并 ProseAudit.summarize/duplicate_analysis/missing_analysis；ProseAudit独立识别重复/缺章，不因原计数剔除标点就自动证明无注水。实际P1 Word Count Audit原任务仍blocked（A闭环；B/C实现与artifact writer完成、stale banner页面阻断），既有完整P1里程碑带豁免与该当前专项仍blocked不矛盾。§58已登记刷新/版本缺口；现 `@audit_stage :p1` 按B53原条件后再扩，不为远期泛化无当前消费者。
- accepted_chapter_prose :164–177 精确ref/唯一title或空返回原既有边界，空/不可用在调用方仍须区分，承CT05/10；不同读取口不能只凭局部字数相等证明同源。§44–47及58证据继续。
- ExportService.export/do_export/scenes_by_chapter :23–90 复用ReadingProjectionService.toc/chapter_content、ExportDocument及确定性字数，输出文件不是作品Mutation；导出前meta leak审计日志不拦已采纳事实（作者导出权），**静态**发现单章读取返回 {:error,_} 被转空scenes，仍可返回成功导出。真实并发变更/读失败的触发可达性与作者告知未证明，不能当已发生丢章；按原AU08/P1 export/E2E实际完整性和诚实部分结果核，不加本批新导出功能、不给已有作者正式稿静默改写。
- P1章草稿与采纳阅读原任务的done/checkpoint closed、P1 quality原done均限定旧范围；§51/52/53/58/61实际反例不抹去旧成功，也不能以旧成功回签当前。

### 65.5 #254 用户旅程：十域有效用户目标与原证据/断点

`docs/product/user-journeys.md` 前言、§0/1/6/13–15明确产品视角覆盖，不是完整acceptance、执行队列或事实台账；closed必须真实前端/Tauri且仅已证范围。机械抽取源表126行（A6/B13/C15/D15/E7/F10/G4/H15/I5/J36，含F9重复标签两种不同节点，按原行号/语义区分，不合并为一项或制造新的产品缺陷）。各旅程实质目标/关键断点、原任务/实际消费者及已有反例如下。仅源行读取和主题交叉核对，**126个节点的独立语义与原运行证据尚未逐条签收**。

| Journey/原节点范围 | 有效义务与现消费入口 | 现证据/待核 |
|---|---|---|
| A1–6 | Tauri启动、实际 provider/model状态与切换、日志/进程所有权、失败降级；SU01/VS10/11/B65/85/88、App/RuntimeConfig/Gateway | §50/51/56/64，三wire终态/usage与原桌面独立风险；live凭证/真实设置/生产sidecar未全证，不把A阶段历史队首指示当现计划 |
| B1–13 | 当前作品与active/historical/archived session、source分层、压缩、档案修订/快照。AU03/09/12、B81/B46/B64/WorkspaceChat/WorkSessionService/StructurePanel | §44–47/56–60，历史B11摘要表达已由canonical/checkpoint新合同约束；B6历史动作只读与B46合法共享待办分开；B12实际立项字段修订待核、B13并发快照未重跑 |
| C1–15 | 普通讨论、自然探索、选择与采纳、真实目标、故障、三层消息、原文登记、按需全章、no-progress、问题/一般输入归属；B26/B27/B31/Q1B/Q3D/B24/B39/R08 | §48/49/55/56/61/63。C8原producer退役与B40/B27原承接保留；C12历史两页读证不能代签§47当前资格，C14真实模型语义独立，C15 outbox版本缺口；不恢复call2旧硬顶 |
| D1–15 | 立项→创作→采纳阅读→修订、质量、规划/摘要、连续长篇；P1/B28/29/30/B25/B11D/VS00C/E/F/G | §43–47/51–53/58/59/62；D12–15历史scoped证据与较早breakpoint描述有时间差，原任务为准。I10文学盲评、真实R18/19仍独立，不借P1数量代语义 |
| E1–7 | 执行权、确认/re-gate、过期/重复/伪造动作、取消/澄清/真实任务状态；AU04/06/B43/B71/B91 | §54/61实际采纳确认反例与非采纳原正证；完整行为来源/重开、实际异步任务与原授权范围继续 |
| F1–8及两个F9（状态一致/可回放） | 候选生成、accept/discard/edit、高风险/freshness/work/canon conflict、实际效果/回执；AU05/B46/B47/AdoptionWorkflow/Repo/Receipt | §52/53/57–61，当前真实部分故障与历史scoped正证共存；不将候选、方向、正式写入及回执混成一个状态 |
| G1–4 | 只读accepted TOC/正文、未采纳不入阅读、hint刷新状态、真实卷章结构；AU08/B80/B25/ReadingProjectionRepo/ReadingMode | §58真实正反证、§65.4静态导出缺口；真实刷新/故障/离线/版本/完整导出未重签 |
| H1–15 | 档案/记忆管理、confirmed/locked/terminal/validity/source、跨作品、角色叙事角色/逐项采纳/演化、真实方向记忆；AU09/B64/VS00F/G/MemoryManagement/Recall/StructurePanel | §43/44–47/53/59–61。H12主角缺失不猜，H13逐角色与整体候选区分，H14主档案与角色演化记忆分责；完整HTTP生命周期/坐标/召回/页面尚需逐项 |
| I1–5 | Why、脱敏、真实旧turn回放、工具/状态/行为引用、跨scope；AU07/VS06/B59/B81 | §57–59/61–63，实际缺trace/假complete；原I5 gap旧描述非“当前没有API”，已实际有scoped接口；实际完整性/安全/作者可见仍待 |
| J1–10/11–17/18–36 | 唯一真实WorkspaceChat、状态/动作/反馈、导出、恢复、前缀稳定、craft与卷级；后半多为历史队列/ADR裁决/真实批次/条件观察。AU10/B23/B25/B11/B13B/B26/B31/B91/SU03/VS00D | §50/54/56/58/61–64；J29门序历史12门不替代B43后续13门目标，J30行为历史证据与当前AC01共存，J31复活deferred，J32原R10/R11页面、J33当前卷、J34质量场归因限定、J35裁决非实现；J18/19/21/23/24/28/36等排期与观察不新增产品义务。其真实运行/消费与原任务逐条审，J旧闭环/队首不代当前状态 |

§14跨域依赖与本轮真实反例对账：B scope/history→H/I/F，E确认→F采纳/D修订，F权威效果→G阅读/H记忆，G刷新→D/J，H坐标/隔离→B/I，I可信回放→E/F/H，J唯一入口→全链。优先复用共用owner与不变量，保留各场景独立判据；不能因J页面局部成功签所有产品旅程。实际 §13 Health Summary与旧行历史状态不一致时，以最新原任务/现证据并记录历史，不重新制定用户旅程队列。

### 65.6 本轮验证、范围与接续

6份来源 SHA与原254清单全部一致（#8 190ec688d7ef77a4f16b3be44434d6dc2e5dd6a04f88a628bc81b98855cfc0fc；#16 309ee9e6afe3e05c6459673dcb6a6f411e9ffa82219a784a1c93ed2e5999ea76；#134 8b24d9bae698e9da48ba88f274b36cb5befca1566a395e841d49128224656ec2；#138 0248edd8c09876a822569d0e778b93a47a9040e51faae548769f4111b9e51b97；#253 d02fce48b9350ded4f09359a64677eba0b4ccc6785e0d64ef36c35e07aa728c0；#254 9c0a27bcec9ac154db077aa8b50f31954b70d5f8208758c84eec3fd87b6e3b35）。#134旧图以其明确 supersession与有效横切段落核，不宣称逐旧图所有节点均审；#254长表以各实际节点、原状态/证据与用户目标核，逐126原运行原件未全部审。实际本轮读到的六后端路径（export_service、prose_audit、prose_word_count、writing_coordinate、reading_projection_repo、schemas/work）与原413清单SHA一致，均不在初始90 union，属于反向入口（其中reading_projection_repo先前已核，不重复计数）；另domain/work.ex仅同名机械hash回查不计语义审查。

独立 regression-db 原10测试文件：novel_domain（prose_word_count/prose_audit/export_document/writing_coordinate/volume_blueprint）59/0；novel_persistence（chapter_plan_parser/chapter_summary_repo）34/0；novel_application（export_service/prose_execution_brief_builder/b11a_cp4_volume_blueprint_context）28/0，合计 **121 tests, 0 failures**（seed670696）。未新建产品探针、不触碰真实作者库/历史狗粮库/正文，未执行真实Tauri/外部模型/全量工程门禁；本轮只核历史summary元数据，不重新认定历史文学质量。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-03-20261127/`：baseline-head.txt SHA256 d6a00eec070ad2274eaebed51e414969b56cc8efd5177e0d35a74d672a1563a9、domain-product-regression.log 8579fbd4a8f466e372040b455594516a89ce58b4406b3bd0b70cae9017c9cd03、product-source-readback.json ae24f8322f0bd137003fed99397cb65b5c9656c37a593654fa6bff79789ccca2（6源原件、126源表行/重复标签、P1当前summary元数据、7机械source hash回查，不是第二审计裁决账）。原B87本文为唯一审计对账入口。

**接续裁决：** 原12架构主路由与22导航均已有来源级处置（§63–65），包括23原全局不变量、8项NEM-GAP、现行术语/产品规模、十旅程目标及实际入口。保留所有未核具体义务与验证资产，不等于全部文档签收。EV01历史证据路径当前不同批次，保留原作者裁决/明确原件缺口；导出读失败降空仅静态候选，未证实际可达。下一批转向原47 context_and_sources、17 interaction_response、27 execution 等实际 contract/ADR/领域/现役schema逐条（优先尚未语义审的有效高价值源与原270任务owner、未核入口/反向集合），复用§44–65已有正反证，明确每条适用/不适用/未实施/局部/反证及必要真实验证；不只继续生成导航表，不提前收口、不以产品远期目标改大R08实施范围。R08 doing/NOT PASS、历史9/12、CP0/CP1未签；CP2前不实施。

## 66. 记忆作用域、有效窗与上下文证据责任交叉审查（2026-11-27）

基线 `e0e22407ccdb538f5e10acc3436dda4342db820f`，clean/ahead64。承 §43.3/§65 继续实际 context_and_sources 域（原47主路由）。本轮围绕 #14、#86、#87、#128、#79 的有效材料资格、组装和记忆治理条款及现实际 reader，复用 §44–65 已有实证；不宣称五份长源的所有章节或原47来源已完整审完。独立预期先取 06 §4.5/5/10/14/18、VS00B §2–5、VS00C §3.6/4/5、domain26 §3/14/16/17/27、AU09-I1–6、B64 当前已批语义与 ADR0035 原职责。**作用范围、有效窗、会话归属、版本、权威状态、相关性、读取覆盖是不同事实；实际可见不等于适用或已使用。**

### 66.1 CT28：实际记忆创建和召回没有形成作用范围绑定

当前设计源 06 §4.3 scope 含 session 等；现役 `schemas/foundation/enums/memory_scope.json` 有 GLOBAL/WORK/VOLUME/ARC/CHAPTER/SESSION，author-visible SSOT 分别显示全局、整部作品、当前卷、故事线、当前章、当前会话。实际 MemoryCreateDialog.tsx 的 `MEMORY_SCOPES=displayCodes("memory_scope")`、:25/:42/:90+，向作者提供“作用范围”，创建请求仅传 workId+scope 等字段，无章/卷/会话对象。当前 AU09-I5 明确普通召回按当前Work隔离，I6明确有效窗，C4历史已证章级窗口；不能由这两项正证推导 scope 的具体限制全部已实现，也不能把作用范围等同有效期。

新独立 SQLite、实际 Work/Volume/Chapter/ACTIVE WorkSession、实际 MemoryManagementService.create/confirm、MemoryManagementRepo、MemoryRecallRepo、WorkArchiveRepo.creative_facts 和 ExplorationService.run/4（不伪造读结果、不调用模型）。当前作品两个明确章节A/B，另一独立作品作负控制。先在会话A调用与真实表单同形的 author memory create（WORLD_RULE、AUTHOR_CREATED、scope、content），确认后建立五条当前作品记忆；有明确章身份组额外提供真实 chapter_id；有效窗组明确仅章A有效。切换同作品新会话，原会话在真实 DB 变为 EXITED，再执行同一真实探索召回；对章A/B分别提供明确 at_chapter_id，独立比较普通 recall 与 creative_facts。结果：

| 条件 | 实际结果 | 裁决 |
|---|---|---|
| scope=WORK，无窗口 | 章A/B均可见 | 合法整部作品规则 |
| scope=SESSION，原会话A创建，切到B | A/B两次普通探索召回均返回；B可按原memory_ref读取全文 | 真实“当前会话”范围未绑定会话；合法历史查阅的权限/语义需另分，非跨作品泄漏 |
| scope=CHAPTER，无chapter_id | create/confirm成功、A/B均返回 | 真实表单可提交的范围无目标身份；不是实际页面操作证据 |
| scope=CHAPTER，显式chapter_id=A | 普通recall与creative_facts在目标A及B均返回 | 明确章作用域不参与现读资格；与窗口不同，不能宣称已绑定当前章 |
| scope=WORK，valid_from/until=A | 目标A两实际reader均返回，B两reader均排除 | B64有效窗正证，保留共享MemoryValidity |
| other work memory | 普通当前作品查询不返回；真实ref detail返回 memory_not_found | 当前work隔离正证 |
| 对章A专属项锁定后废弃 | 被拒；解锁后正常废弃，DEPRECATED/recallable=false，后续creative_facts排除 | AU09锁定/生命周期正证 |

数据库 immutable 回读：原session EXITED/新ACTIVE，五条当前work行，另作品1条；SESSION项真实 schema/table 无 session_id 列，章范围无章标识项 chapter_id=null，显式章范围项真实chapter_id=A。实际 MemoryRecallRepo.recall/3、base_query/1 :30–136 按work、confirmed状态、recallable、有效窗、显式memory_id及检索/limit处理；select保留scope标签但无scope身份筛选。WorkArchiveRepo.creative_facts/2、memory_items/filter_by_target_chapter :128–222 按work/status/recallable/type和实际有效窗；scope同样只是投影。ExplorationService.run/4 :258–280 对 session_adoptions/session_message_read 使用可信session，memory_recall走通用run/3；:1008–1087 查询及详情依旧普通召回资格，保留memory_id/cross-work保护，未绑定session/目标章。MemoryManagementService.create :65–95 接收章/卷等可选字段，MemoryManagementRepo.create :56–68 与Schemas.MemoryItem.changeset 必填未要求scope对应身份，无SESSION定位。本次证实真实标签/写入/读取行为之间的不一致；当前用户界面没有绑定对象的真实可见含义不能由系统默认猜测。

**责任裁决而非预设新表**：先沿 AU09、06、MemoryItem/Scope、B64 原owner确定六种范围的当前实际产品语义（特别GLOBAL是否允许跨work、SESSION是否只限会话、VOLUME/ARC/CHAPTER的对应身份，历史/规划/主动探索是否允许查询范围外事实且需标明适用性）。若仅分类标签，明确真实标签/约束，不能宣称过滤；若适用范围必须生效，沿现权威对象与可信坐标/会话绑定、当前普通召回和 writer/evaluator事实消费共用资格，不以文本关键字、名称匹配、追加固定packet或额外scope表掩盖身份缺失。保留跨work硬隔离；不因GLOBAL名称擅自授权跨作品；锁定与窗口已有保护不重建；未知位置按B64原批准“不约束、不伪装确定”而不是自行改成拒绝所有读取。测试证明实际reader，不证明某次模型已引用不适用记忆/真实前端可见泄漏；完整请求、source refs、trace/Why与当前/历史/规划/多卷多章正反例仍核。scope非现阶段已冻结的权限扩张，B87 R08仅收敛真实来源/适用性职责，不把整个记忆管理独立产品深化并入其实施前置；CP2核原任务承接。

### 66.2 CT29：适用性变更与证据版本当前未区分

同一真实章窗项，调用 MemoryManagementService.update_validity 改 valid_until=A→B；独立读取前后确认实际数据库窗口更新，B创作材料由原排除变为包含，`MemoryItem.version` 前后均1。该项通过既有正常服务路径，不直接编辑数据库。上述章专属项确认/锁定/解锁/废弃也保持version1。MemoryManagementService.update :130–146/:230+ → MemoryManagementRepo.update :70–81 → MemoryItem.update_changeset :120–155 允许权威字段变化但未见自动version推进；现 memory_recall detail/preview 返回当前版本，Observation.source_hash 为实际正文页字节，未证明包括可用状态/适用性全部事实。B64 原窗口修改即时影响下一次读正证保留；版本是否仅表示内容修订、哪些治理变化需要版本化或单独资格事实须按现契约先核定。**不能据版本1不变直接判定全部版本语义失败**；风险是跨轮已观察引用/后续请求可能仍取得旧适用性授信，原CT04/06/09/16需要真实消费反例（目前未执行旧观察+窗口变更+后续模型授信，不声称已发生）。不能盲加所有字段通用版本递增，不把旧不可变观察强改成当前内容，须区分历史来源与当前操作资格。原R05/B64/B47/VS00L/M现owner。

另静态 MemoryManagementService.lifecycle_update :237–291 先写真实状态、write_reference_trace忽略MemoryReferenceLog.write返回；06 §10/14/18 要状态变化可追溯及关键失败不静默。本轮仅正常/锁定拒绝路径，未注入reference log持久故障、未证明真实关键审计丢失；归原AU09-I1/AU07与CA07共同边界，不另立修复或重跑同根因无新增证据实验。

### 66.3 上下文来源的有效条款级对账第一批（非整文件签收）

| 来源及锚点 | 有效独立判据 / 实际owner | 当前证据/剩余 |
|---|---|---|
| #14 06 §4.3–4.5 | MemoryItem有来源、scope/status/权威/版本/有效窗，观察与候选不自动成为canon；角色主体、角色演化与记忆类别分责；普通召回confirmed/stabilized/recallable/work/有效窗，锁定保护。MemoryManagement/RecallRepo、MemoryValidity、AdoptionRepo、WorkArchive | §53、§59/60/61、§66.1–2实际正反证；旧抽象Observed/Candidate/Canonical等状态不得覆盖现MemoryStatus；WORK_DIRECTION按AU09后批已获批，旧列表不是禁用。角色/世界各类型/locked supersede、source_ref、实际消费与trace仍逐项核 |
| #14 06 §5.0–5.6 | 最小可信Base、消费者分型、缺失/省略/过期/冲突/越权区别，初始快照与观察分账、逐请求source/coverage/used。现RequestIR/Scope/Observation/AuthoringReadMaterials/ContextAssembler/WorkspaceContext | CT01–26（§44–47）、§63/66。旧ContextPacket字段信封不机械恢复为第二事实源；真实后续模型消费、端口scope/权限及预算遗漏仍核 |
| #14 06 §6.1–2/§10/§14/§18–19 | trace事实与log分责；上下文、每turn、tool、behavior、production effect、memory lifecycle、回放无Provider、失败降级诚实，关键trace缺失不得伪成功 | 原15不变量逐责任：1–4对应CT/Memory，5–10对应真实TraceWriter/Interaction/State/Behavior/MemoryReferenceLog（§57–63/66），11–15对应ReplayService/TraceRedactor、§57/62/RP10，真实作者面及全部producer/consumer仍核；旧trace各表草案不授权新表。§7–9/11–13/15–17其余具体字段/状态义务继续核 |
| #86 VS00B §2–5 | 当前作品、会话、记忆、open behavior可空但不伪造；进入请求材料必须有真实可追溯来源、当前scope；Planner不直读Repo、无上下文诚实、回放不补调模型 | §44/46/47/55/57/63/66；原VS00B早期最小stub证据保持，当前canonical/IR按后续契约。ContextAssembler/WorkspaceContext旧fetch_memory_summary/references实际仍有代码，不因函数存在即证明现所有模型请求消费；需核现调用链、是否有真实消费者及完整Grounding正反例 |
| #87 VS00C §3.0–3.5/3.6、§4 I1–I11、§5/9 | I1最小非全书，I2真实省略、I3预算策略，I4结构>摘要>原文不丢目标，I5独立摘要来源/采纳/版本，I6 I1/I2/I3场景与原锚点，I7三provider共同语义，I8先坐标，I9硬缺失/风险/预算，I10读者效果写前，I11自报告非权威。CarryRegistry既有预携带与按需求证不同 | I1–4/7/8：§44–47/49/50；I5：§44–46 B67真实摘要版本/材料kind/范围；I6：实际当前RequestIR替代旧字符串三锚点，语义不因模板调整消失；I9：§54 B43门序、§63错误状态；I10：§44.2实际简述错章、§65结构化正证；I11：§47/51/58实际授信/引用与回放。仍逐§3.5携带登记各行、AssemblyPolicy/各writer/evaluator/plan事实、CP0–5实际证据核，不把局部11条对账当整份534行签收。§9风格/embedding/精确token等独立延期、B64有效窗现已落地范围不回退；§5摘要低风险维护以B44/B67现权威 |
| #128 domain26 §1/3/14/16/17/27/28 | 领域层当前权威服从06/VS00C与ADR0035；11硬骨：消费者分型、结构优先、最小判断、checkpoint恢复、reader不带pending/debug/quality、失效排除、风格derived、已采纳经验、strategy非canon、quality仅合法相关摘要；预算不可挤掉当前target/必要worldrules/brief/阻塞行为 | §44–47/54/56/58/63/65/66已有具体正反证；旧Router命名非独立组件、固定携带不覆盖最小Base+实际观察、非模型消费者不强制agent化。B54/55/56/68及未冻结token额度/aggregate summary/切片参数按原条件。各消费者§4/8–13、来源§5/6/15、brief/experience/quality§18–26细节和实际调用仍待续，不宣称全文核完 |
| #79 ADR0035 决策1–10及R03 2026-11-15修订 | session是唯一canonical上下文，run是执行/预算单元；正常完整历史、显式checkpoint仅合法更早交换/纯讨论/旧Scope、保留作者原话/当前scope/未闭合与未完成义务；观察来源按需；Why/Replay从真实session+run派生；无历史兼容/隐式裁剪 | §44–49 CT01/17–21/27、§55/57/59/62的实际反例及原B81证据。R03修订优先旧tool-only、B87 §14原责任，当前真实多轮请求/投影/压缩回查/失败与恢复完整矩阵待核；不因本轮scope缺口恢复旧run私有历史。当前作者原三轮仅诊断 |

B64 原任务 §1.1–1.4/§2/4.1：明确目标章优先最大已采纳章，未知目标/边界“不约束、不fail-hard、不伪装确定”；普通无目标回退、规划无章不套窗、档案历史可读，独立修订路径按实际材料职责，不新增无消费者事实包。CP1/2历史真实源码与确定性原生CP3 partial正证保留；原真实模型复验未关闭。CT28作用范围不能用B64有效窗替代，CT29当前值更新不否定原测试。06/VS00C/domain26旧source refs/role名称由当前VS00L/M与具体权威决定，不把初步治理义务变成全域当前实施要求。

### 66.4 实际路径、回归、证据及剩余全集

原413源码中12路径 SHA 与原清单一致（3 I /9 R，已有不重复计新增）。本轮限定职责：
- I：DialoguePlanningService（当前实际请求路由与记忆工具接线仍需完整回查）、WorkspaceContext:651+（旧摘要/引用入口及实际消费待核）、WorkArchiveRepo:128–222（真实creative_facts/有效窗/分类）。
- R：ContextAssembler（现source_ref/summary入口与实际caller仍待全核）、ExplorationService:236–280/1008–1087（真实query/detail/source/coverage）、ExplorationPolicy:277（续读资格，当前旧观察+治理变更未动态验）、MemoryManagementService:65–189/230–291（真实create/status/validity/recall/trace）、domain MemoryItem/MemoryValidity（状态保护/共享窗口）、persistence MemoryManagementRepo/MemoryRecallRepo/Schemas.MemoryItem（真实scope/版本/过滤/持久）。前端 MemoryCreateDialog与author_visible SSOT实际表单shape/范围显示已核；不称所有前端渲染及恢复通过。
- 原47 context_and_sources 尚余其它具体ADR/pack/领域文档/23枚举及4 ledger schema的逐条真实语义（原已经局部核的继续归并，不重复计未核全集）；#14/#87/#128等剩余章节、其它模型交互/执行/候选/作者面源、所有原270任务与实际入口/验证资产按 §43.3 继续。**本轮只有五份主要源的上述条款级对账，不是47或5/47语义验收比例**。B64/AU09/原B39/B43/B46/B47/B67/B68/B81/B87/B91保持真实责任，后续根据具体影响判原任务前置，不擅自扩大。

独立 regression-db 复跑原9文件：domain memory_item/memory_validity 29/0；persistence memory_management_repo/memory_recall_repo/schemas.memory_item/work_archive_repo_creative_facts 36/0；application memory_management_service/exploration_service/authoring_session_history 45/0，合计 **110 tests, 0 failures**（seed382139）。实际scope probe单次成功、WAL-aware SQLite backup/immutable独立回读确认持久事实。无外部模型、真实Tauri、全量工程门禁，无作者数据，不改应用/原测试。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-context-01-20261127/`：baseline-head.txt SHA256 4bcab0fd9eaa4d68188b815890cb9b69355710c0f3a215425115d2d7f01afbf3；memory-scope-probe.exs 17954f6c6650a09b79851f20bdbd0fa902b7e6b0920f4fda889849182e91239b、.log aceb46eac126cf3de6bba1635ed87c2ecc6a56df0cb7520f1c235250f4b8235c、isolated-db/memory-scope-results.json 563a2a712492c26ca50bf5df085966d76362a3bad9026b8e1de6f220ba5509da、memory-scope-db-readback.json 5a0bfa40e7faf42e0f6be99fb0616f4142a01505e4944eb84b0d279e7477db0d、isolated-db/memory-scope-01-snapshot.sqlite3 e8be84f04cb2aeb0fefb7f2f8f7e1bcd37e26e80f438782cd29d8f92321db676；memory-context-regression.log a1b5bf7684ce20c976b93a4772f10835d526dac60172f22c4d35f7025b99407a。

**接续裁决：** CT28实际作用范围未绑定/未参与普通召回与明确章创作事实资格，保留work隔离、真实有效窗和锁定/终态正证；CT29真实窗口变化同版本，后续授信影响未动态证实；记忆审计端口静态候选。已按06/VS00B/C/domain26/ADR0035有效责任回连CT01–27等已有证据，非整文件/全域签收。下一批继续其余context_and_sources的实际领域/ledger/maintenance/现役schema/ADR与已有证据逐条，随后其它具体response/execution源，核任务owner、真实消费者及验证全集。不得以同一根因反复扩探针或把其它原owner的全功能实施变成R08前置，严格§43.3原退出条件；R08 doing/NOT PASS、历史9/12、CP0/CP1未签、CP2前不实施。

## 67. 连续性派生证据资格与五账/维护契约交叉审查（2026-11-27）

基线 `08953dcbff52356fd2a1c18c68d531a684aa1466`，clean/ahead65。继续 §43.3 / §66 原完整审计。以 ADR-0026、VS-00F §2–5、VS-00G §2–5、domain21 §18/24、domain22 §22/25、domain25 §6–10/14/24、B67 CP0–3 原独立判据为依据：**当前有效正文、派生摘要的真实版本/覆盖、账面断言、作者裁决和实际使用资格不能互相冒充**。保留已有 B67 单调进度、CAS、合法完整事实重算、自动维护失败不回滚已采纳正文的正证；不重建账面、摘要或维护框架。

### 67.1 CT30 / B67：真实重算把片段或缺席摘要当成完整否定证据

独立隔离 SQLite、实际迁移。四个独立作品各有角色林烬、真实卷、章3/章10、accepted draft、由 ChapterSummaryRepo 正常 TENTATIVE→ACCEPTED 建立的摘要、真实 LedgerRepository.upsert 的 arc 条目（last_seen_seq=10、source_refs 指向真实章3与旧章10摘要）。变体以已获批的 supersede 状态变更和新 accepted draft/summary 构造当前事实；未执行真实作者采纳入口/外部模型。通过现生产 `NovelApplication.recompute_ledgers_after_structure_change/1`→`LedgerMaintenance.recompute_work/2`→真实 `LedgerRepository.accepted_summaries_by_seq/1`、chapter_index、upsert/CAS 重算，连续两次读取结果：

| 隔离组 | 当前真实章10正文 / 当前摘要 | 账面最近出场 / revision | 裁决 |
|---|---|---|---|
| complete_positive | 角色仍出现 / 完整章摘要含角色 | 10→10 / 1→1 | 正确 |
| fragment_missing_character | 角色仍出现 / fragment仅含谢无衡离开港口 | 10→3 / 1→2 | 反证：部分覆盖不能证明角色已不出现 |
| summary_missing | 角色仍出现 / 旧摘要已 superseded、当前无摘要 | 10→3 / 1→2 | 反证：未取得当前材料不等于否定；current_seq 同时降为3 |
| complete_negative | 当前正文已删除角色 / 完整章摘要仅另一角色 | 10→3 / 1→2 | 正确 |

四组 result 均 ok，arc 状态均 ON_TRACK；第二次重算无进一步版本增长（幂等正证，不能代替结果正确性）。没有实际生成 STALLED finding、作者/模型依据错误账面改稿或真实结构重编号页面，所述漂移与后续创作仅为影响推演。独立 WAL-aware backup→immutable SQLite 回读证实每组正式正文、旧/新摘要状态与 coverage/revision_base、最终 accepted ledger row / source_refs / revision 一致，两个负例真实持久错误派生值；不是依赖假 repo 或人工拼接结果。B67 原 CP0/1 的旧章处理倒退、删除贡献及空全集保护已有正证不重开，新增反证明确区分 **不完整事实集** 与完整有效事实重算。

实际根因：
- `LedgerRepository.accepted_summaries_by_seq/1 :193–212` 只按 work/accepted、章seq连接，返回 {seq,summary_text}，丢弃摘要id、revision_base、material_scope、章ref；没有当前已采纳正文版本/覆盖的资格证明。相比现 `ChapterSummaryRepo.current_material/2` 已返回真实摘要ref、chapter_ref、content_source_ref、revision_base、material_scope。后续在既有 owner 收敛真实材料读取，不能再造一套摘要事实表。
- `LedgerMaintenance.recompute_arc_entries/4 :301–341` 将输入集合当作重算当前出场全集，`entry_occurrences/2 :359–363` 用摘要人物栏/回退文本命中，`persist_recomputed_arc/5` 更新权威进度；`recompute_work_with_summaries/3 :631–642` 用摘要最大seq作为current_seq。已有空列表跳过正证，但“存在一些摘要”不证明目标章全部覆盖；完整摘要仍是压缩材料，不能机械宣称所有否定结论已证明。当前 fixture 的完整负控制正文与摘要明确一致，非文学语义普遍证明。
- `LedgerReconciliationService.scan/2 :41+` 同端口供genre、design debt；:234+ 以摘要列表长度作为已写章数。冲突重算 :511–572 同样读取 {seq,text}；本轮未动态证明这些其它规则产生错误，明确受影响消费者/待核判据，不把弧光反例复制为每条规则的已证缺陷。
- `NovelApplication.run_ledger_maintenance_after_summary/2 :227+` 串行摘要→账面，但只传 summary_text、prose_text、input.revision_base，未带 persisted summary.id 与 material_scope（§44–46已有证据）；`ChapterSummaryMaintenance.do_run/5 :62–85` 先supersede旧摘要再独立insert/accept。实际失败/晚到竞争、当前摘要失效、完整章材料恢复仍属 B67/B44/VS00C 与原 trace owner，不能将本轮持久化夹具称为完整作者采纳/故障链。章摘要失败不回滚原作者正式正文，但不得假装完整覆盖或静默更新错误账面。
- 采纳七态/CAS 保护解决提交竞争，不能替代源资格：两组反例均被真实持久化为 ACCEPTED revision2。先在 CP2 按原B67核合法当前证据和缺证/冲突的处理（历史可回查、明确当前未知、需要补全或重算），不简单禁止合法 fragment、丢弃历史来源、提高停滞阈值或硬编码人物姓名。B67 原 blocked 与 VS00F-TRACE 的依赖仍保留；不借本轮新建独立维护任务或将其所有长期实施义务变成R08前置。

### 67.2 原五账、事实完备及领域约束逐项对账

本批读取 #70 ADR-0026、#90 VS-00F 主要冻结条款、#91 VS-00G §2.3/3/4/5、#123 domain21 §18/24、#124 domain22 §22/25、#127 domain25 §6–10/14/24 的实际内容；以下为限定条款对账，未签全文件：

| 来源锚点 | 有效义务 / 现 owner | 已证与未核 |
|---|---|---|
| ADR0026 决策/6不变量、VS00F §2/5 I-L1 | 一种 LedgerEntry 信封五种payload；账面非事实本体；source_refs真实存在或真实缺位查询，revision真实，采纳态与分账状态正交 | LedgerEntry/Repository、ChapterSummaryRepo、LedgerReconciliationService。§59真实审读/处置、§67.1真实覆盖反例；非空ref只是结构资格，不证明真实出处。原维护来源/读版本与缺位R2/R5–11逐条继续，不引入第六账 |
| VS00F §2.2/3 弧光/冲突 | 机械ON_TRACK/STALLED与ACTIVE/DORMANT不等于作者裁决DRIFTED/RESUMED等；处理顺序≠当前贡献 | LedgerMaintenance/B67现正反例；完整/片段/缺席反例CT30，冲突消费静态，真实多源/作者裁决保护/重编号和并发仍核 |
| VS00F §2.4 信息账 | planned_reveal由该伏笔自身给出，无则不发明；机械计划释放与真实文学信息释放不同；reader_knows等留位无判定源不编造 | VS00F-information-ledger、LedgerMaintenance.reveal_plan_info/record_future_ref_leaks、AdoptionRepository。§43/45/53部分来源/候选证据；原回收模型提议/作者采纳、变更/重编号/失效、预期条件shape的实际消费者待核 |
| VS00F §2.5–6 情绪/承诺 | intended/realized记录区别文学质量判定；genre与显式承诺来源，作者才裁决异常/放弃 | LedgerEntry/LedgerMaintenance/对账规则，原M2/M3历史证据有限；§51质量门独立与§67.1覆盖影响。**不**将情绪曲线账作为文学评分模型，不把章摘要省略或计划目标当已实现情绪，真实字段/来源/规则及使用仍核 |
| VS00F §2.7/3.1–2 I-L2 | 增量维护可LOW风险系统采纳、TENTATIVE→ACCEPTED真实效果/StateTrace；全量对账只读权威、tentative报告，真实失败诚实 | LedgerRepository现CAS/两步事务，§59实际零provider机械审读、PA04半提交、§67.1当前错误依据；B67 CP2及VS00F-TRACE未关闭，保留原定期LongRunTask的条件触发与当前合法bounded，不能将所有机械记账强制人工或另造审批 |
| VS00F §3.3/§6.2 I-L4 | 四处置；revise_design/prose复用候选修订；accept_drift作者裁决；dismiss只供后续经验政策，不直接改阈值；逐项即时质量与周期对账不同 | LedgerAdjudicationService/AdoptionWorkflow/FactInventory/B68。§59–61真实action/receipt/失败；原VS00F/G处置规则保留，剩全部四处置、来源资格、真实Experience和re-gate待核 |
| VS00F §4 I-L3 | 维护、探索、writer/规划、脉络面板同一账源；缺席不得伪造，按真实坐标和最小Base/观察 | persistence_ledger_reader/list_all、LedgerViewService、archive_read(ledgers)、writer/plot flow、StructurePanel。§44–47/58/59/62，§67.1同源并不等于正确覆盖；B39/VS00L/M替代固定携带习惯，剩真实模型观察使用、面板读失败/跨章与覆盖验证 |
| VS00G §2.3/3.4 I-G2/3/7 | 工作假定非新实体、暂用非canon，标注与依据、作者就地转正/否决、寿命；required/recommended放行分级 | AssumptionRepo/WorkArchive/FactInventory/StructurePanel；§43/45/59/60正反证，works级假定、记忆类暂用及寿命的原余项未全核；不新增第三套状态或假定表 |
| VS00G §3.1–2 I-G1/4 | manifest/absence机械；真实缺位查询与不存在/不可用分开；R2/R5–8规则确定、阈值按政策；骨架缺位与提前收官不重复 | FactManifest/AbsenceDirective与LedgerReconciliationService原实际调用；§44–47/54/59/63/67，真实所有规则及缺位coverage/阈值、R5–8与后续R9–11继续，不能从无摘要推断无已写章 |
| VS00G §3.3/4 I-G5/6 | 同一盘点run三个触发A/B/C，既有seed/逐项采纳、骨架回写、可探索与标注；一个tentative提案集而非直接canon | FactInventory/Proposal/ArtifactAssembler/AdoptionWorkflow；§43/45/53/59/60已证类型/来源/触发/回执；A真实finding先裁决再运行正证保留、C合法重绑与关闭须分证；剩全部实际提案/假定物化和真实页面 |
| domain21 §18/24 | 四组对象、work根、稳定ref关系、连续性与风格分离、anchor及accepted阅读；对象模型不等于表 | Work/Volume/Chapter/Scene/Draft/Character、Memory/ReadingProjection。§44–47/52/53/58/65/67；domain21完整字段/资产/关系消费仍逐条；旧ADR编号以现ADR0028等为准，不恢复早期对象命名 |
| domain22 §22/25 | snapshot非主档、event非summary、伏笔非备注、worldrule非全文、chapter_summary独立，真实来源/作者/版本、维护和检索/一致性 | §43/44–47/53/59/66/67。B54时间/状态对象触发deferred，E31/E32现memory同伴账，不能据旧硬骨要求立即建timeline_event；章摘要、角色/规则真实承载和reader_recap独立，缺失/失效/后续消费具体条款继续 |
| domain25 §6–10/14/24 | 维护后处理、触发与显式intent并存、真实源/目标/版本、tentative与LOW例外、validator职责、scene→chapter聚合/失败/冲突诚实，不改source | ChapterSummaryMaintenance/LedgerMaintenance/AdoptionRepo，§44–46/51/53/59/67.1。原hook家族的全部未来具体实现不从目录自动授权，B44/B67/B56/VS00F/G原owner；剩真实触发/并发/validator/聚合/自动采纳与审批trace |

#91 VS00G §2.1/2.2/2.4、§6–10 与 domain21/22/25 全文其他具体对象/字段/生命周期，以及原 context_and_sources 其余有效条款仍待核，不能以此限定矩阵签CP0/1。B67 原第5–6节CP0/1及CP2部分记录、ADR0026 enforcement_gaps（B13b已裁决，定期durable触发/dismiss Experience deferred）保留。

### 67.3 现役 Ledger Schema 和实际读投影

读取原 #202–205 四份具体 schema：
- ledger_entry（entry_id/work_ref/subject_ref/ledger/status/payload/source_refs等）closed schema；真实persistence to_map为 id/work_id/adoption_status/revision 等领域/存储投影，需依实际 consumer区分合法映射，不能把物理名不同当缺陷。schema只要求非空字符串ref、domain/持久实际可追溯资格仍由I-L1约束，§67.1证实实际非空真实历史ref不代表当前事实。
- ledger_information_payload 当前fact/两类预期/章序与leaked_at_seq，planned_reveal.kind及seq的描述要求 chapter/volume必填、whole_book无seq，但该schema本身未用条件结构强制；仅静态合同与形状差异，实际提案validator/写端/消费尚未核定，不能声称非法值已落库。reader_knows/character_knowledge刻意留空非当前实现遗漏。
- ledger_thread_entry/ledger_threads 是五组只读DTO非权威信封，合法空账五空数组，失败不伪造。实际LedgerViewService.threads/list_all/thread_entry 与 frontend ledgerThreadsWire.parseLedgerThreads/Generated LedgerThreadsSchema 已核主要接线，parse失败抛错正证，返回原payload的额外字段容忍、wire生成是否closed及真实UI failure/empty区分仍核，不凭源码静态分支代签页面。
- 原 #173/176/179/180/181/190 五账状态/分类枚举值与 NovelDomain.LedgerEntry 当前列出的集合一致（arc/conflict/information/emotion_curve/promise及五状态族），不等同状态转换/真实事实资格通过；#187/188/191 mutation_status/narrative_role/provisional_source枚举原值已读取，须分别与真实写入/假定生命周期逐条核，不计为全量schema验收。其余context枚举继续。

### 67.4 证据与接续

原413源码机械基线12路径SHA一致，3 I（novel_application.ex、ledger_reconciliation_service、ledger_repository）/9 R（chapter_summary_maintenance、ledger_maintenance、ledger_view_service、domain chapter_summary/ledger_entry、chapter_summary_repo、reading_projection_repo、schemas chapter_summary/ledger_entry）；实际限定审查范围见上，已登记文件不重复计新增。独立 regression-db 原9测试文件：domain ledger_entry/ledger_reconciliation 33/0；persistence ledger_repository/chapter_summary_repo 18/0；application ledger_maintenance/ledger_reconciliation_run/chapter_summary_maintenance/fact_inventory_service/fact_inventory_proposal 48/0，合计 **99 tests, 0 failures**（seed67862）。首版探针完成实际调用但tuple JSON编码失败；修正审计输出序列化后新隔离 partition 复跑四组，保留首版日志，不当作产品失败。未执行外部模型、真实Tauri、全量工程门禁，无作者数据，不改应用及原测试。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-context-02-20261127/`：baseline-head.txt SHA256 bbff42d539cbd6ce327303462d299773680ae0f057fda7b9339eaa36265a3943；ledger-coverage-probe-v2.exs 2adfac5d3883d999bc52428eaadd85324061d9b99feb148fc889dbf6d3731621、.log bb609fa125d0d01757a88b471cfb31aad03b6c5aea53249b2e2885840b051fe2、isolated-db/ledger-coverage-results-v2.json 5f2d194c651e5dfb1c08360f03f63a35ae3365df6edb0c659fabb04f8602a67b、ledger-coverage-db-readback.json cb0b58c94c355edce4b2a42538a7f65b9313dc566a32cf46fd5788e362b1b700、isolated-db/ledger-coverage-02-snapshot.sqlite3 c75938472f9db0f548ac17321b8e8d18fded019f2b5af86edd94d799221200c3；ledger-coverage-regression.log a5debdeeda6d05f3790d74f5db48601a494e24f27f64eaa8e389ab450d6790af。

**接续裁决：** CT30 真实B67重算缺证/片段与完整否定不分，合法完整正负控制及重复幂等保留。ADR0026/VS00F/G、domain21/22/25 与四账schema/状态集合限定条款回连实际证据，非整源/全域签收。继续原47 context_and_sources 未核具体条款、其余实际response/execution等原254设计/270任务/真实入口与验证资产；优先逐义务收敛未归属集合、复用现正反证，不重复同根因实验，不将B67及其它独立任务的整体交付擅自设为R08前置。严格§43.3原退出条件；R08 doing/NOT PASS、历史9/12，CP0/CP1未签，CP2前不实施。

## 68. 审计进度核定、上下文来源余项与枚举消费者（2026-11-27）

基线 `29e7ffaf05c66bc611f8b56f2b22a1dd9c7f93a2`，clean/ahead66。作者问“继续吧 进度如何”，先按当前 Git 与原 §43.3 独立退出条件核实：B87 **9/12 原范围签收**（R00–07、R17），R08 doing/NOT PASS，R18/19未开始；不是工作量75%。从首个交叉审计commit `80cc17d6` 至本基线，原B87文档路径有25个审计提交（其中24个以docs(B87)为前缀，另 `fa9b7d4a`）。CP0机械全集已完成、语义全集未闭合；CP1已有多域实证但未完成逐义务对账；CP2–4未实施。不能用提交数/章节数/探针数或历史绿灯推导工作量完成百分比。

### 68.1 进度口径与收敛方式

原 §43.3 的完整性判据不变：冻结范围内每条有效义务的来源/授权/独立预期/任务归属/实际入口与消费者/验证状态可追溯；无依据实现、无消费者注册、已设计未实现、明确排除均须如实处置。**已设计待实现、确认有反例、缺必要证据并明确责任，可作为审计结论；不是要求现在实现或逐条重新跑产品场景。** 原254设计/270任务、90后端候选（74词法+60AST−44交集）及反向入口、19前端、2 Rust、461 test definitions/235 manifests/188 design fixtures/269 drivers 保持机械分母，验证资产互有重叠，不相加为独立义务数。22 route_only+8 partial 归档已按 §63 逐项建立来源/现证据/未核关联，非30场景全部PASS。原始44归档不是总义务分母。

| 原 primary route | 文件数 | 已登记的具体进展与仍需核定的工作 |
|---|---:|---|
| cross_domain_architecture | 12 | §63–65 已逐源权威/有效责任/替代边界、23原全局不变量；具体各源字段、实现和验收的剩余义务沿各主合同 |
| navigation_index | 22 | §64 已逐源判断是否提供独立约束、链接原权威；不是链接的文档全部通过 |
| context_and_sources | 47 | §44–47/65–68；19文本源的主要有效条款/原owner、24枚举、4 ledger schema 的来源级处置已登记；24枚举前后端值对照本次完成。文本源其它章节及具体consumer/验证未全量签收 |
| intent_and_plan | 13 | §48–49/54/55/63/68已有义务、实际正反例；原13逐源剩余条款、规则/消费者与证据对账待完成 |
| interaction_response | 17 | §50–51/55/58/62已有三wire/9响应家族实际证据；按原合同/实际接收字段、来源、终结/计量逐条收敛 |
| execution_and_runtime | 27 | §54/55/59/61–63，12profile与真实授权/预算/结果正反证；原27逐源及实际注册/动态分派/状态/恢复剩余义务 |
| candidate_and_adoption | 12 | §43/52–53/58–61/67，真实效果/回执与各候选单元；原12逐源、已实现类型与风险/消费/证据继续 |
| author_surface_and_replay | 21 | §56–62、原19前端2Rust及反向入口限定审查；实际UI/各wire/历史/Why/Replay/体验等源条款继续 |
| acceptance_and_quality | 28 | §55、§63/64/65及各实际反例；原28有效判据与verification全集、真实页面/外部模型的必要验证归属待核 |
| historical_candidate_material | 26 | §43/50/63 原档案路由与30逐项对账；非权威候选的适用/已替代/未冻结逐源，不能要求恢复旧字段 |
| historical_analysis_notes | 17 | §64明确非实现授权；实际获批原则/原owner与历史证据的逐源归属继续 |
| technology_selection | 12 | §64/65已有原则与历史退役处置，具体当前技术约束与B51等原责任逐源继续 |

按原primary route唯一分类，12+22+47=81份已建立上述来源级处置；其余173份所在九个route中已有大量具体证据，但尚未全部逐源对账。**81/254只统计已形成这一级来源处置的三个完整分组，不是81份整文档语义验收、不是173份从未读过、更不是CP0/1完成率。** 可靠的最小义务分母尚未冻结。累计文件路径反复出现不得相加；原任务状态回查30份、验证manifest结构/原测试绿灯均不代签各自义务。

本轮采用更直接的收敛方式（原审计职责内执行策略调整，不改目标/范围/退出闸门）：
1. 以原各route及inventory_index为工作入口，逐原源**提取尚未对账的有效条款**；明确排除/后继替代/仅文档导航/未冻结边界。已有源、原任务、实际consumer与 §44–67 正反证直接关联，不再重复写长篇根因综述。
2. 同一有效义务在多个文档出现时保留全部原锚点，归已有唯一责任，不重复计义务或新开任务；按真实影响区分“已证正例/反例”“已设计未实现”“现有机制部分/缺证”“明确无关/已退役”“待设计裁决”。一条义务若证据不足须列具体缺项及原owner，不靠标记或存在性认定正确。
3. 仅当新增实验能改变责任裁决、识别不同根因/影响范围或填必要的无证据入口时运行探针；同根因且已有真实负证的其它消费者核调用/责任后列待验证，不为每个模块重复实验。**审计阶段不要求把所有反例修掉或执行所有未来产品验收**，未实现处置允许完成CP0/1的审计任务，CP2按原责任收敛再决定本批实施。
4. 每轮用原清单核对未归属集合、已完成的具体义务/边界、仍缺证据及实际阻塞，不再以审计章节数作为进度。机械readback只作查找/校验，唯一审计判定仍本B87及原owner，非新状态账。
5. 下批优先原17 interaction_response 和13 intent_and_plan 中尚未逐条核定的主契约/现役schema/producer/consumer与原任务；同时继续上下文文本源剩余具体条款，随后27 execution等、原实现/任务/验证反向集合。原§43.3完整性闸门不变；不让九组来源再次成为孤立清单。不要求每一份文件同时在本次修改、每一独立任务整体交付，也不重跑旧不适格三轮。

### 68.2 context_and_sources 余下八份文本源的主要有效义务

本次将原清单剩余文本源的主要责任逐一回连，已核原件SHA一致。#71/72/74/94/95/122/129/132 共8份本轮主要条款，其中#72/#94先前§65已有部分。#14/70/79/86/87/90/91/123/124/127/128 共11份前批已限定审查，本轮合计19源均有责任/证据指向，不代表全文字段/条款闭合。

| 原源与授权 | 有效约束/现实际入口 | 原证据与余项 |
|---|---|---|
| #71 ADR0027 Accepted，D1–D5及2026-11-25 D4.1 | D1 不可变原话/work-session-turn输入及submission receipt、拒绝重投/版本；D2真实result先存后发；D3完整pending/resolved独立窗口、实际状态与历史只读；D4作者来源与动作turn分离、实际原字节；D4.1 register/directions/gap用现UA01单调用原生content、ask绑定真实问题；D5 revise/discard原对象、真实权限/完整原稿/不自动采纳、registration_source lineage。TurnInteractionService/AgentRunService/Server/InteractionLifecycle/WorkSessionRepo/ExplorationService/PendingArtifactWorkflow/Socket/Tauri outbox | §48/55–62/66 CT27等；原B26/B27/B31/Q3C/Q3D/Q1B与B81。现待办12上限+总数、分页、source/实际原文与重复/过期receipt、跨会话真实正反例按前文；原D8跨任务第六账未授权，D4历史两段式条件已被D4.1取代。不恢复旧reply/capability_gap入口。其它真正原文/候选修订和作者回复机制仍须逐义务、现有证据不代签 |
| #72 ADR0028 Accepted / #94 VS00J Frozen | 章唯一归卷与全局seq、卷(work,seq)身份、无blueprint诚实降级、outline_draft采纳写入、意图卷数与事实分离、全书收束守则优先、blueprint设计态；next_seq=max+1，只规划下一卷。VolumeScope.from_toc/normalize、plot_outline flow、ChapterPlanParser、AdoptionRepo、ReadingProjection、StructurePanel、章使命与探索/ledger | §44/46/49/56/58/60/65，B11A/AU08/B25/WR01c。原R10/R11实际正触发、当前卷原生历史正证保留；本轮实际VolumeScope纯函数max+1及不让模型猜原则正确。旧标题兼容路径不当新需求；author_edited留位/独立卷管理/arc表/卷内seq、**memory_items.volume_id召回接线**是明确非目标，修正§66 CT28 的责任边界：章/session作者可见作用范围缺口仍须裁决，卷召回未接不据ADR0028认定B11A违约。design_ref形状而非本包接线；其它实际新版scope/消费与真实交付继续 |
| #74 ADR0030 / #95 VS00K Superseded（ADR0033/VS00L） | 保留最小Base、真实只读观察、证据范围、按需准备/有界循环、used refs非权威、历史与当前版本、无重调回放、CarryRegistry逐块迁移；现RequestIR/Scope/Observation/AgentRun/ExplorationService/Trace/真实consumer。早期巨型prompt/旧单run私有历史不恢复 | §44–51/54/55/57/62/63/66/67；B39、AU15、B71、B87。原00c #20–23 原有效原则继续，AU15两个要素、Base足够负控制、真实模型自主求证、三wire及实际证据链未全签；字段/预算/专用schema未冻结非独立实施。旧载体被替代不等于原则失效，不要求恢复旧执行计划写法 |
| #122 domain20 §18/19 | 小说域特化层，生命周期/连续性/风格三维，结构→正文→维护→阅读、显式建模；只通过现基础开放边界，不改写基础机制。实际Domain/Agent/Application/Persistence/Web；#16/21/22/25/26/27与各原合同 | §63–67/54/62等，原12业务职责各有owner，具体领域对象/策略不从总纲自动扩成新实现任务；最终字段/外键/intent全集/validator算法/experience schema等未冻结，依现源。全架构xref与真实域消费者未全验 |
| #129 domain27 §7.3/11–13/23 | accepted阅读、root/toc/chapter/recap与source_revision_refs（正文、章卷顺序、标题真实版本）；刷新由系统管理，FRESH/STALE/REBUILDING/FAILED诚实，UI不猜；recap非chapter_summary；默认排除tentative，预览另义。ReadingProjectionRepo/Service/AdoptionWorkflow/WorkspaceChat/ReadingMode/ExportService | §58真实正文/重编号刷新证据、§65导出静态风险、§67实际读取。AU08/B80/B47与ADR0016/0032、原状态字段/具体投影生命周期继续核，不从旧建议对象/旧ADR编号新建第二投影持久源；recap策略、预览交互等未冻结。真实所有刷新源与失败/新鲜度/源版本及页面仍核 |
| #132 domain34 §2.1–4/7/8/11/12 | 字段三层优先级（结构/半结构/文档），不是巨型录入表；长期/当前/摘要/正文/经验分层，授权和版本约束；UI L1–4不自造schema；最小可信材料、权威与策略/经验分离。Work/Character/Memory/ChapterPlan/ProseBrief/StructurePanel、R05/R08、B54/55/68等原owner | §65/66/67及§44–53，结构化不意味着必须现在新建所有对象；旧additive-first不当未发布兼容约束，具体字段按后获批08/VS00J/F/G等。原§4各字段表、半结构/文档类实际可探索、真实质量/经验消费者尚未逐项核定 |

上述为19文本源的**来源与主要有效职责已路由到具体条款和已有证据**（#14/70/79/86/87/90/91/123/124/127/128见§66–67；本表8份）。其余具体字段、实施与验收义务仍按 §43.3 完整保留。不得把旧研究/草案或无当前消费者作为阻塞当前R08实现的全部前置。

### 68.3 原24枚举的实际生成一致性与无消费者候选

从原47来源逐份核SHA，19文本/24枚举/4 ledger schema。执行现有 `MIX_ENV=test mix codegen.enums --check`，全部后端enum生成精确一致。逐24份原JSON enum值与当前TS生成物z.enum/z.literal值序列逐一相等。不是完整前端codegen运行、不是动态业务状态机验收。通过原Git tracked app/lib与frontend/src的文件内容检索真实symbol及字段/导入名候选（排除generated本身），并查其余schema的JSON引用；区分schema值一致、真实生产者、真实消费者。

| 原inventory | 枚举与实际owner/处置 |
|---|---|
| 173/176/178/180/181/190 | 五账分类/状态集合：实际Domain.LedgerEntry含同值机械/裁决分组，实际LedgerRepository/TurnExecutionService/LedgerViewService与generated DTO；§67真实覆盖反例。多个值在业务中以字面量/域规则消费，未引用生成类型不等于无消费者；逐状态合法迁移、duplicate constants的实际唯一性与producer/validator继续 |
| 175/201 | chapter_mission_status / volume_blueprint_status，真实ChapterMission/Repo、PlanningMissionRepo、ReadingProjectionService、VolumeBlueprint/AdoptionRepository；§60使命授权身份实证、§65/68卷蓝图。AUTHOR_EDITED卷手编明确留位，不因此立刻补页面；现真实使命与卷版本/状态保护分别核 |
| 182/193/196 | memory_class、retention_tier、source_type 实际Interaction schema/AdoptionRepository；会话日志/记忆分类与现Governed MemoryType不同，ADR0035 canonical迁移后实际历史/recall consumer继续，不新增平行记忆分类账 |
| 183–186 | memory_scope/source_type/status/type，真实MemoryItem/schema/Management/RecallRepo/WorkArchive/AdoptionRepo；§66 CT28/29及§61方向记忆。work隔离与有效窗、locked独立字段、SUPERSEDED终态、类型来源保护正证；作用域真实绑定未闭合。GLOBAL/SESSION等不能仅因值存在宣称作用已实现 |
| 187/188/191/198 | mutation_status、narrative_role、provisional_source、structure_status；真实Mutation/AdoptionWorkflow/Character/WorkingAssumption/AssumptionRepo/Chapter/Volume/ReadingProjection；§52/53/58/60/65/67。现protagonist允许多个、无标识诚实；provisional非权威，结构状态非正文质量；原实际生命周期/来源/读写scope继续 |
| 177/179/192/194/195 | defaultability/inferability/requiredness/scope_dependency/slot_type：当前仍有源JSON/Elixir/TS生成；检索Git tracked app/lib/frontend/src非generated中对应module名和字段/导入名均0候选，其余JSON schema未发现对应ref。旧slot语义/Router已有后续替代。**这五个是具体零消费者核定候选，不是已证明可直接删除**：还需查动态registry/外部driver/生成依赖、历史引入与退出授权，若确实无现消费者且责任属B87触及的旧协议才按原R17/CP2裁决；若无关原存量归其owner，不能据此否定R17原范围签收或擅自清库。当前硬缺失/真实权限和source不因slot旧载体退役而删除 |

注：实际前端生成单值provisional_source使用z.literal而非z.enum。首轮审计脚本按z.enum读取失败，修正识别两种形态后完整24/24值核查通过；前次按Git pathspec检索得到全0属于审计查询错误，已改为读取实际tracked文件内容并保留真实引用候选，不把前次0当产品缺口。当前5旧enum为修正后真实静态候选，非动态可达性结论。R17原卡只清理B87触及旧入口，明确不扩大到无关B78；不新增无消费者清理任务或擅自改源码。

### 68.4 本轮证据、状态与后续

原254来源的机械literal anchor索引（仅对§43–67确切文件名/全路径出现做检索，26/254有字面匹配；大量章节使用简称或inventory_index，因此**严禁用作已审/未审分母**），用作回找原锚点候选；本轮源级语义处置仍本段与§63–67原文，不另建审计真源。证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-04-20261127/`：baseline-head.txt SHA256 f74abad7c4d9007856bba29bd628f763c8ea1713f6031c3d20028d0893655a9d；enum-codegen-check.log 49a608b4c6824156d3ca30e37d9bf71ec25a34491deff63a619c314cbbf8e45c；source-anchor-readback.json 739eecef3e4354f931d613b6af031f85194119a1c82a643abf4dbb3fbd777e3e（47源SHA/24enum/254字面锚点与实际检索候选，不是语义验收）。本轮不重复同类运行探针、未跑产品场景/实模/Tauri/全量门禁、不触碰作者数据、不改应用或原测试。不以此处5枚举候选扩大其它独立任务。

**接续裁决：** 当前已到§68，原12架构/22导航/47context源已有来源级责任处置；24枚举生成一致性、5旧slot枚举零静态消费候选，明确卷记忆召回原ADR0028非目标；其余九组173源仍需逐源和已有证据收敛，三个已处置组的细项亦继续，原270任务、实施入口与验证资产的逐项未归属集合仍未闭合。后续按§68.1提高审计收敛效率，优先逐实际合同/consumer与已证或未实施的明确处置；不机械重复同根因实验、不提前签收、不擅自扩大或缩小原§43.3。R08 doing/NOT PASS，历史9/12，CP0/CP1未签，CP2前不实施；R18/19仍待前置。

## 69. 模型响应与意图计划来源责任对账（2026-11-27）

基线 `1dd7f159bf2c036c0f2bd93e31802c80254d56f1`，clean/ahead67。按 §68.1 收敛策略，复核原17 interaction_response、13 intent_and_plan 具体权威段落、实际当前实现和原已取证后果；不再为已有共同根因按模块重复故障探针。原30源 SHA 全部匹配初始清单；本节为逐源主要有效义务、已证/部分/排除及待核处置，**不是30份全部字段/分支/验证义务签收**。上位原 §43.3 退出条件不改；反例与明确未实现处置不要求本阶段修复；B89/B90/B91等独立实施范围保持。

### 69.1 原17 interaction_response：从原响应到执行、持久与作者出口

独立预期以实际后继契约为准：Provider原始响应及物理执行事实不经业务猜测；应用接收、授权、实际执行、候选与采纳分别有真实资格；结果事务与已发生物理事实分别可追溯；作者可见模型文字不由app补写，系统状态不冒充模型叙事；回放缺证诚实。以下各源保留原锚点，不为重叠条款新设责任账或任务。

| 原 inventory / 权威来源 | 有效义务、实际 owner / 消费者 | 已核证据、明确处置与余项 |
|---|---|---|
| #56 ADR0012 Accepted，最终决策1–5 / #99 VS02 §2–6、4.1 被ADR0011–13接受的最小语义 | ToolRequest必须来源于获批decision，grants受registry范围约束；请求/结果身份、工具版本、真实状态/错误/usage/trace关联；output符合实际contract；creative artifact_type由工具而非planner确定，ArtifactAssembler/ToolOutputContract校验后才有tentative；ToolResult成功不等于入档。现ExecutionOrchestrator/AuthorizedToolExecutor/TES/ToolRequest/ToolResult/ArtifactAssembler/TraceWriter | §43/50/51/53/54/58/62，原VS02/B43/B59/B87 R07。已有无授权/失败/真实trace等局部正反证；各实际capability的grant、语义结果和请求/result/trace全生命周期仍待。旧最小Schema草案不能覆盖原生七字段投影、当前run/step/receipt身份或获批LOW维护例外 |
| #57 ADR0013 Accepted，决策范围/核心规则1–5 | 每个真实tool dispatch有ToolTrace、DecisionTrace引用真实请求/结果/registry与contract；未派发不虚构调用；回放不重调provider；TraceWriter/StepTracePersistence/InteractionLifecycle/TraceReplayService | §57/58/59/62 RP10、§63，原VS02/VS06/AU07/B59/B81。真实正常、trace失败、结果提交失败已证，不重复模拟；不同profile出口/实际源验证/失败恢复、完整trace语义仍核。普通provider日志不是决策trace |
| #58 ADR0014 Accepted，author-safe TraceSummaryView | raw prompt/hidden policy/敏感memory/未脱敏tool I/O不进作者面；作者仍可理解拒绝/等待/降级；author-visible summary由实际redaction，web/UI只消费。TraceRedactor/TraceWriter/TraceReplayService/traceSummaryView | §56/57 RP03（受控摘要外层泄漏）与§58/62真实回放；原VS05/VS06/AU07、R06。developer replay与author-safe面分责，非每个开发者payload都禁止；真实生产者/HTTP/activity/前端回查全路径余项保留 |
| #62 ADR0018 Accepted，§3–6及B13b后继 | 业务事件名/level、真实关联键/耗时、结构日志与LLMLog/DecisionTrace分层；正常/失败恢复噪声按真实base turn聚合，非日志越多越好。现NovelTelemetry.LogEmit/LogContext/LLMLog、Channel/各实际owner、quality verifier | §62/64、本轮log-noise静态门禁通过（4处warning、allowlist17，三旧适配器配额下降），不代动态每turn45/60行/正常0 error断言。旧phase词表例子与现后继裁决分证；run_failed原关联债及真实各事件/缺证consumer按VS10/B13B/B84继续 |
| #77 ADR0033 Accepted，§2–3、§10与§11后继 | 唯一canonical transcript/Request IR、native调用与真实观察/validation回流、私有provider state隔离、tentative、显式checkpoint、G1–G8；§10稳定层与动态scope以后继VS00L Accepted，§11按ADR0035会话主体/run执行段；不恢复giant prompt/旧双协议。RequestIR/AuthoringTranscript/AuthoringSessionHistory/Gateway/三Projection/AgentRun | §44–51、§54–55/58/61–63/66/68，原B71/B81/B82/B83/B87 R02–08/R17。历史enforcement_gaps按后继任务事实，不把早期列待实现当当前无实现。当前各golden真实来源、三wire有限模式、完整压缩/恢复/当前权限及真实模型必要证据继续 |
| #78 ADR0034 Accepted，决策1–5、B84与R03补充 | telemetry独立I/O app、common纯契约；同步写出归调用者、失败日志不递归不打断主流程；IR.refs私有同pcall/prun绑定，普通metadata/snapshot不携，退出/嵌套/异常/跨进程/turn切换真实隔离。实际LogEmit.__emit__/maybe_write_jsonl、LogContext.with_provider_call/restore、LLMLog、Gateway.execute | 本轮现源码同步写出、Gateway显式传ir.refs、LLMLog实际消费；arch_check PASS、原3 telemetry文件38/0。保留B84不建异步sink/监督新框架、R03唯一私有绑定；不是已证所有文件系统故障、全路径作者可见、实际日志耐久fsync或实模审计。§50/51/62实际事实链缺口不由日志成功代签 |
| #92 VS00H Frozen，§2–5/11.1 | 产品身份唯一来源、不在调用点重复自述、角色规则/输出schema分责；原Gateway唯一prepend历史形态已由VS00L §19.1/当前RequestIR.SystemEnvelope单一system事实及Projection承接；真实identity/version hash、作者安全、非推理探测不注入 | §44/46/50/54，现SystemEnvelope.envelope/system_text/validate与Gateway真实identity ref。原T7/B71/R17、I-SYS1–4保留。不得因旧Gateway注入点文字再prepend第二份；原身份引用不冒充每个请求成功或实际缓存命中，历史/跨role、当前三wire、原守卫与作者安全具体余项 |
| #93 VS00I Frozen（后续§3.4/4.2/4.3、I-CACHE-1–3） | 同角色/版本固定规则与工具字节稳定，动态材料按真实来源，scope追加/真实切换；独立样本不共享伪造历史，不删必要材料换命中率；离线prefix与vendor实测分层。SystemEnvelope/RequestIR/Projection、JudgmentProtocol、各专业调用、run_icache_prefix | §44–50/51、§62/66与R03/R04/R05/R17历史证据。原call1/call2 tools恒定断言已替代，当前同调用点/同版本/真实初始材料；不强行维持跨角色/已变权限字节相同。原B26/B27/B71/B83；完整同源三wire prefix与实际live cache各自未在本轮复跑，不用TTFT猜命中 |
| #96 VS00L Frozen，§2–7/14–19 | I-ART原请求/响应/trace/作者权威；§14稳定/动态、§15角色切换、§16.1–7唯一会话/压缩/计划/修订、§16.8–14结果提交/执行引用/receipt/行为消费/真实调用顺序与工具确认、§16.15能力门槛、§18自动维护、§19真实流/attempt/失败取消usage。当前RequestIR/AuthoringTranscript/Codec/SessionLog/Compaction/Gateway/ProviderRunLog/Server/Admission/Replay | §44–62/63/66–68含真实多profile/旧授权/回执/假complete；§16.8已存在统一事务，非所有consumer已迁移；§19.3旧成功usage默认与VS00M §6.1前向要求须按已批准语义核，不将旧0当实测。ADR0035与R03纯讨论覆盖修订优先；G6/G7/G8、恢复、外部实模/权限、全部实际producer与消费者细项保留，原B71/B81/B82/B83/B91。不可从日志重建伪历史、不可新建第二IR/历史 |
| #97 VS00M Proposed增量，§1–6.4/§7–12 | 仅已明确批准的前向裁决有实施权威；§5.2.1–3真实scope/材料、§6.2章区间、§6.3原生整组接收/七字段回执/实际count、§6.4单次语义判断/真实作者源/响应拒收回执/普通完整候选修订，不由词法二次决定。AuthoringTaskBuilder/Policy、AuthoringSemantics、AuthorContentRegistration、JudgmentProtocol、NativeToolExchange、RequestIR、Writer/Evaluator/Adoption | §43–67各实际反例，R05/R07/R08/WR01等原owner。候选包字段、示意JSON、未冻结细节不自动实施；§7现有合法性/隔离/授权/采纳继续，新增模式/风险治理/委托/full/smart转B89，非本批前置。§6.3历史两次交换与B91真实轮/步/资源不同层；不可用旧次数决定全部run目标。原三轮排除；具体F2/目标/来源/真实修订与接收闭环继续 |
| #135 foundation08 §15–23/26当前横切语义 | 可替换Provider、业务不直接SDK、stream与非stream结果同语义、实际usage/error、retry hint非最终策略、测试替身受控注入；旧complete/stream/estimate/describe抽象以ADR0033/VS00L现execute边界承接。实际Provider behaviour :39+、Gateway.execute/complete、AdapterExecution、Result/Usage、三wire/SSE | §50–51/54/62与本轮实际behaviour/调用责任。当前 Provider.execute 接唯一IR，complete为便捷投影；不恢复四种并行接口。原B71/B83/SU01，真实vendor capabilities/route/有限模式/取消/计费/生产注册的全部矩阵及各错误细节继续核。保留未冻结adapter形态/selection算法等非目标 |
| #136 foundation09 §12/18/19/24 | trace/metrics/log/audit/replay/explainability分层、真实结构化可回查依据、高影响审计、来源与安全、冷热与合理保留；现DecisionTrace/StateTrace/ProviderRunLog/Telemetry/Replay、作者Why | §57–63/66/67、本轮日志门禁；09旧metrics后端/最终viewer未冻结，ADR0018/0034具体实现优先；不为当前本地产品建设远端指标栈或重新调模型当回放。实际高影响效果、冷热/脱敏/各UI消费者仍核 |
| #228 tech07 草案，§3–7/10–11 | 可替换Gateway、错误/usage/预算分责仍由现foundation08/ADR0033/VS00L；早期LangChain/Instructor核心方案已由B51现行校准为历史，真实依赖/Req及native adapters | 本轮Git tracked mix.exs/mix.lock依赖扫描无langchain/instructor；§50/51/54现实际协议。明确不以历史库选型重建业务；真实现役route/capability/secret与三wire余项归SU01/B83 |
| #230 tech09 草案，§7–9演化纪律 | 实际SSOT与消费一致，非全部Ecto对象机械生成；当前SchemaDrift仅核两手写mirror（ArtifactAdoptionEntry、TurnResult）顶层字段/required集合，不检查类型/format/$ref；TS当前codegen排除Proposed model-interaction和author_visible（后者独立generator），枚举与字典单源 | §56/64/67/68，本轮现codegen.schemas PASS（2 mirrors）、author_visible --check PASS；不能据此签任意model response或嵌套schema、全部Ecto字段、全部前端生成一致性。原B45/AU02/R07/R17，生成器/实际消费者与生产接收语义分证 |
| #231 tech10 草案，§8–11 | 本地结构日志/真实trace/audit与隐私现行由ADR0018/0034与foundation09承接，阶段2 OTLP/Prometheus/Grafana等不在当前产品授权；replay按现结构化事实，不恢复旧stub重跑作为真实回放 | 当前mix依赖扫描无opentelemetry、本轮arch/log_noise/telemetry测试正证，原B51/VS10/B84，非目标明确排除；真实作者/开发者可见、保留/轮转/故障与安全仍按现主源 |
| #238 structured-output-library-choice 历史spike，§7及开头原实测 | 2026-04-26原四路径20/20等属于历史选型证据，不是当前native response contract。B51明确历史方案/未采用；现原生工具、整组接收/校验/实际wire来自RequestIR与Gateway，依赖扫描正证 | 不要求新增instructor/language chain或恢复旧JSON文本兼容；原spike保留、无独立现役实现义务；真实接收合格性按§50–51/R07，真实模型语义按R18/R19等独立证明 |

计数：17源 = #56/57/58/62/77/78/92/93/96/97/99/135/136/228/230/231/238。表中#56和#99共用责任并明确两个源，避免重复义务。原草案权威/字段冲突按实际后继裁决；#96/#97长文仍需具体字段级producer/consumer及验证资产逐项核定，不称全文签收。

### 69.2 原13 intent_and_plan：认知、任务、计划、目标与执行

| 原 inventory / 权威来源 | 有效义务与实际 owner | 已证/未核与排除 |
|---|---|---|
| #9 02 草案，§4/5/8/9 十不变量 | primary Frame认知锚点，MicroPlan只是建议，ready_candidate不授权，slot_state_delta不直接写，作者表达不冒称成功，decision/request可回查；现JudgmentProtocol/DPS/AuthoringTaskPolicy/AgentPlan/Orchestrator/TurnResult | §48–49/54–55/61–63，原ADR0001–3/UA01/B26/B27。旧草案字段、ToolRequested/Returned作为plan生命周期、固定每轮plan/slot不恢复；schema漂移/真实语义/前端与各profile继续 |
| #12 04a综合既有冻结，§3–10 | LongRunTask跨单元、AgentRun执行段、MicroPlan单步建议分责；真实检查点/未完成单元、预算/采纳/投影；task_state真实进度。现LongRunTaskLog/TaskRunner/AgentRunServer/WorkspaceChannel | 当前实际app/lib直接调用TaskRunner.track唯一为workspace_channel导出，start/resume的perform_execution仍有sleep占位；原§10已明示未有跨章批量真实消费者。归原B52/长跑/ADR0021及B91实际durable，不将整个未来批量入口并入R08；§54/56/61实际当前AgentRun授权/恢复余项仍核 |
| #45 ADR0001 Accepted及联合修订 | 每个作者turn有真实primary认知锚点但普通文本不额外分类；frame不授执行权，未知不伪造，UI用canonical摘要。DPS/JudgmentProtocol/TraceWriter/TurnResultBuilder、VS00D §11.4 | §48/55/57/63。普通回复真来源与模型未提供的字段未知、读取后回答的真实整轮事实；旧全部由模型填结构的泛化被联合修订收缩，保留真实frame；其它F2/后续动作/历史回放继续 |
| #46 ADR0002 Accepted，最终决策1–10及对02收缩 | MicroPlan绑定frame、建议动作/状态/风险，默认下一步、不可派发/采纳/自行开行为；多个建议非批准序列，裁决后闭合。当前MicroPlan/AgentPlan/Orchestrator与step执行 | §48/49/54/61。实际计划cursor和逐步gate应守此语义；不恢复旧MicroPlan直接workflow、固定plan或把已批准step等同目标完成；现B43/B91与全部执行边界继续 |
| #47 ADR0003 Accepted，允许/禁止矩阵 | 模型建议不能自授权、UI/Toolbox/Repo不直接消费草案当执行事实；真实validation、decision、gate与replay。Orchestrator/AuthorizedToolExecutor/ActionAdmission/Adoption | §52–54/59–63。非采纳确认已有正确机制、采纳确认等反例保留；禁止按旧字段名黑名单替代真实权限，更不因author narrative文字授信。原B43/B71/B89现既有边界与未来模式分责 |
| #66 ADR0022 Superseded→ADR0031→ADR0033 | 模型制定/维护可见有序计划、replan与评估、N-NARR字节来源/系统结构分责；旧JSON tail/每步强制evaluate/旧purpose不恢复。depends_on原只UI提示，不引入DAG。AgentPlan/AgenticPlanDraftPlanner/AgentNarrativeSource/Timeline | §48–51/54/56/62，B91 §12.9/13.8、R06/R17。计划前缀保真、身份、依赖提示的实际语义需按后继批准条款，不能因旧DAG非目标否定已批准的完成前缀校验 |
| #67 ADR0023 Accepted，ADR0025缩域及B26联合后继 | 仅需要计划的run，模型计划/修订+机械游标、D系偏离与真实调用计数/预算；成功目标资格独立，失败/取消/确认/replan按真实事实。AgenticPlanDraftPlanner/JudgmentPlan/AgentRunServer/RecoveryPolicy | §48–49 JP03/05/06、§54 EX07、§61/62/63。旧forced/native plan协议的迁移按当前auto判断/专用输出区分；原D5/D7历史证据不恢复旧conversation路径或两次全局限制；B91原轮步机制与剩余验收分责 |
| #69 ADR0025 Accepted，五点决策及2026-10-24/后续修订 | 判断单调用auto、普通回复/单动作/复杂计划/探索/问作者，真实需要才开计划；提问与自由文本真实绑定，整组接收，直接explore不出作者正文；共享内部只读探索，外部翼须真实触发/作者授权。JudgmentProtocol/ToolContract/DPS/Exploration/AgentRun | §44–51/54–55/56/63，B26/B27/B39/R05–08/UA01。历史两段式和第二探索协议退役；SearchProvider/web_search为原ADR明确触发型独立缺口，不自动加入R08；真实模型语义与计划按需、完整行为/来源/问题恢复及专业调用继续 |
| #85 VS00A 草案，§2–6及BIZ05修订 | 自然创作方向不等于流程动作/入档，模糊想法非强制表单，record_only是模型理解本轮约束、非关键词，方向仍待明确选择；现JudgmentProtocol/propose_creative_directions/AvailableActionBuilder/DialogueGateway | §43/48/55/56/61。保留初次提出方向零写与作者明确采纳WORK_DIRECTION原AU09允许写；不得用旧“选择必然零写”否定后继批准动作。不从历史无kind猜授权或从文本列表生成方向，实际record-only/跨轮/高风险、原语义样例继续 |
| #88 VS00D §11.1–5已接受 / 三层输入逻辑 | 一份真实任务多角色投影，作者原话与解释、对象/版本/coverage、操作效果、必要材料与真实结果分开。普通文本仍有frame但未知字段不造、supplied≠used、只调实际需要的模型；作者来源/拒收事实/真实当前观察跨后续调用。AuthoringTaskBuilder/Policy、AuthoringSemantics、CreativeRequest/QualityEvaluationRequest、DPS/TraceWriter | §44–51/55/57/62/63/66–68；B26管协议、B27管语义、B31绑定输入、B28–30实际操作能力；后继VS00L/M不要求复活AIMessageEnvelope/旧slot。原M19/M20、F2/D8真实多轮与§11.4 actual consumer尚需具体核；旧状态不得代当前理解 |
| #125 domain23 §11/12/20–21 | 原始样本、长期偏好、局部brief、在线反馈分层；feedback_patch>local>parent>preferences>derived，不能默认把反馈写成长期偏好；按需获取实际风格、恢复重读权威层。WorkArchive creative_facts、MemoryRecall、ProseExecutionBrief/ReaderEffectBrief、writer/evaluator | §44–47/51/65–66，B55/VS00C §9原风格对象延期，当前有效作者约束与素材来源仍审；不把完整四对象未建模全部作为本轮实现阻塞。最终字段/归并算法/样本提炼未冻结，真实现有消费者及长期风格质量需独立证据 |
| #126 domain24 §22/24–25及v3适配说明 | 13小说intent family为领域动作语义词汇，不是关键词Router或逐族强制slot；各族读/写/行为风险边界，catalog与现能力/工具注册表分责。AuthoringTaskPolicy、JudgmentToolContract/Registry、AuthoringTask、Gate | §43/48/49/54/65/68；旧slot默认/推断/requiredness载体零静态消费候选，不恢复词表。原13族并非13个必增capability，真实未实现动作诚实gap；逐实际动作效果与registry/权限/消费者反向继续，未来全集/slot/预算未冻结 |
| #130 domain28 §20/21/23–24 | 建立/规划/产出/维护/阅读修订是创作主导态、非硬锁；回退正常；可写目标、待审/已采纳draft、维护、accepted阅读与创作质量不同done；不覆盖运行phase/authority/budget。WritingCoordinate/WorkArchive/AgentRun/AdoptionWorkflow/ChapterSummaryMaintenance/ReadingProjection | §44–47/52–54/58/62/65/67，原B25/B28/B30/B67/VS00E/WR01/AU08/R18；后继ADR0019/0026允许已采纳正文后的LOW维护，旧默认链不取消正确的业务次序。自动阶段阈值/可视化未冻结；真实跨章维护/作者回退/目标和长篇文学质量继续 |

本批十三源均有主要有效义务及实际责任处置，具体未核条款仍保留（尤其domain23/24各对象/动作字段，ADR和现役 schema 的逐项真实消费）。同根因已证反例直接引用；没有新增业务功能/测试或伪造已实现后果。

### 69.3 工程门禁的真实口径与证据

在本基线仅执行能补当前责任证据的原门禁/专项，不重复此前99/110等局部测试：
- `MIX_ENV=test mix run --no-start scripts/arch_check.exs` PASS（现静态边界），不是全架构语义/权限证明。
- `bash scripts/check_log_noise.sh` PASS，现役lib warning 4处/allowlist17；日志提示deep_seek 0<5、lm_studio 0<4、anthropic 0<4，保留后续清理机会不扩大本批；不是动态日志数量验收。
- `MIX_ENV=test mix codegen.author_visible --check` in sync；`MIX_ENV=test mix codegen.schemas` schema drift ok（**2 mirrors**）。实际SchemaDrift仅顶层fields/required，非全模型schema类型、$ref或业务语义校验；前端生成器本轮未重跑（会写生成物），不称全codegen通过。
- 独立regression-db复跑现novel_telemetry log_emit/log_context/llm_log 3个原测试文件，**38 tests, 0 failures**（seed650699）；未执行外部模型、真实Tauri、全量工程门禁，无作者数据。当前阶段的输出是审计责任与证据，不改任何应用/原测试。
- 证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-05-20261127/`：baseline-head.txt SHA256 38748ead0d64bd00f0f36612c79f13868c3803c10b4c91ef72bc1146716d4bf3；arch-check.log 8948d4e67568346bfea62bbcd2a786383295c26d7c41f30aa9ea137cac57674b；log-noise-check.log 5df5e36df3977c6191c34b081546367cafc88c36209bd68ef87df1b6cb9ad128；author-visible-codegen.log abbef04309cc3e2ca2d661af8e4bd70363f3bec03fba2130fcd9f750db49d124；schema-drift-check.log d7337512f6d0394c8e3e3995479cc72bc2b5dd1eb62d4235c3a5d9ebb8b046e2；telemetry-regression.log e9944193a8a91d68c358fe6c73759c5e6fbec6916384d8aa80e65a7b9b0d4d23；response-intent-source-readback.json dedf65ac7757785e6c9a99084fdeea537e3a0c66cd917d49e3450d10ea10160a（原30源SHA/路径/行数，非第二审计状态账）。

### 69.4 原分母的接续

按§68.1同一**来源级主要责任对账**口径：架构12+导航22+context47+response17+intent13=111/254；剩余7组143源（execution27、candidate12、author_surface21、acceptance28、historical_candidate26、historical_notes17、technology12）需继续逐源归属，其中前五组已有大量实际证据；不是143份从未读过。111源内部具体义务/实际消费者/验证资产未完成的部分继续，不把111/254称为CP0/CP1验收百分比。原270任务、90后端候选及反向、19前端/2Rust和验证资产仍需逐项对账；已有明确定责的反例与未实施义务不是本轮实施完成前置，也不再机械重复同类实验。

**接续裁决：** 下一批优先集中处置原27 execution_and_runtime 与12 candidate_and_adoption 主源的剩余义务，复用§52–54/59–63的实际证据，明确现有正确授权、预算、结果事务、候选与采纳边界及原B43/B47/B71/B89/B91责任；然后作者面/验收/历史技术其余组与真正未归属入口、原任务和验证全集。保持原§43.3完整范围，R08 doing/NOT PASS、历史9/12、CP0/CP1未签；CP2前不实施，R18/19待原前置。

## 70. 运行执行与候选采纳契约的责任对账（2026-11-27）

基线 `0c5bea8d6803535002908d4df319fac52838c606`，clean/ahead68。按§68.1继续原§43.3，集中原27 execution_and_runtime、12 candidate_and_adoption 来源的主要有效条款、授权/替代关系、现役消费者、原任务和正反证。39源SHA全部与初始清单一致；复用§43/48–63/65–69实际证据，不重复同根因探针。以下每源保留未核具体义务/消费/验证范围，**不是39份整文档或所有业务分支的语义验收**。不改变已批准的B89/B90/B91独立实施范围，不以补齐独立任务全部功能为审计退出条件。

### 70.1 执行与运行17份文本源的有效义务

独立判据：模型建议、系统执行权、作者采纳权、持久化实际效果分别成立；运行轮、计划、实际step、逻辑推理、物理调用及结果不能互相冒充。依据后来批准的ADR0033/0035、VS00L/M、UA01/B91，不以草案或早期样例强制恢复旧对象。

| 原inventory / 权威 | 有效约束、实际owner | 既有证据、原责任与未核处置 |
|---|---|---|
| #10 03 Capability Toolbox 草案，§3–6/8–11；#55 ADR0011 Accepted，核心规则1–5 | registry定义实际工具/版本/输入输出/读写grant/风险；禁用或弃用不可获新执行资格；ToolRequest受decision、ToolResult独立、执行trace包含版本与来源。NovelCommon.CapabilityRegistry、Application.CapabilityRegistry、ToolAdapterRegistry、AuthorizedToolExecutor | §43/50/51/54/62，当前Application wrapper合并common和2个本地机械能力，未另建目录；§54现profile/政策消费差异仍在，原11 registry条目/12 profile实际建议集、动态/间接入口与权限、输出验证逐项继续。B43现有授权、B89 A01/A02后续治理分责；旧泛化creative_generation不恢复 |
| #11 04 Orchestrator 草案，§6/9–14/18；#48 ADR0004 Accepted，最终决策及后继 | 对外结果须能关联真实系统裁决；获批动作非建议全集；不执行也有真实原因；decided不等于已派发/采纳。ExecutionOrchestrator/GateOrder、TurnExecutionService、TurnResultBuilder、TraceWriter/InteractionLifecycle | §54/55/57/59–63；B43 Form R已建立部分正确路径，实际其他出口/真实trace与结果事务缺口保留。旧0–11图、decision生命周期/类型全集按后继ADR0031→33与B43，不机械补齐旧emitted/dispatching等阶段。§61 B71真实原子受理正证不代采纳或档案直达入口 |
| #49 ADR0005 Accepted，最终决策1–18；#98 VS01 草案，被ADR0002–5接受的subset | 先相关/幂等/envelope、behavior与范围、contract/authority/policy、预算/toolbox/write/trace/输出；确认重新gate，硬门禁失败有真实首阻断与原因。GateOrder现 :20+ 12门，Orchestrator.gate_context_for_run | §54 EX01/02、§61及本轮原B43任务回查：2026-11-13作者已选A，目标13门含missing_policy，CP2六flow/TES统一输入及CP3/4未实施；不因12门既有绿灯取消该决定，不另建GateOrder。VS01原subset并未覆盖全tool dispatch，不以旧场景签全部安全。具体各动作scope、真实first_blocking_gate与页面/失败/恢复仍核 |
| #13 05 状态草案，§9–13/18；#50 ADR0006 Accepted，VS03最小phase/status | turn结果、run生命周期、durable行为和UI动作分责；完成不掩盖仍等待；真实cancellation/recovery/阻塞。AgentRunServer/WorkSessionService/TurnResultBuilder/BehaviorState | §55/56/57/60/61/63，普通回复/ask/gap、运行结束与目标满足分开。旧phase枚举和现run.status不能互代，实际F2/已发布问题/全部运行终止与作者消费按UA01/ADR0024/VS00L及B91继续 |
| #51 ADR0007 Accepted，最小NextAction/AvailableAction；#68 ADR0024 Accepted，S1–9/N-SURF与DS03 | 动作来自真实合法source，ui_cards只通告；合法档案使命动作可在入册对象面，不以所有动作必须来自卡片为新约束；历史TurnResult不授live权限，runtime_live缺失unknown。ActionValidator/AvailableActionBuilder、WorkspaceChannel/WorkspaceChat/StructurePanel、agentRunStateWire | §52/56–61，S1选择身份、S2/S3采纳确认、S5 finding、S6/7控制与回执、S8/9使命旧版本反例。S4旧require_clarification路径按B13b触发型保留；当前ask_author实际问题另由UA01 §2.2.2 A，不能恢复已退役卡。S7预算原生正证与非预算等待/历史权限未核分支分证；S8/9原载荷仅chapter/work，§60已证授权缺口不通过增加UI临时标志解决 |
| #52 ADR0008 Accepted / #53 ADR0009 Accepted / #101 VS03 draft（2026-10-23仍不整包冻结） | 同workstream一个primary author-blocking，明确open/close/supersede/resolution，确认绑定当前真实behavior/target/作者input且重新gate，旧确认不能再消费。BehaviorState/ConfirmationBinding、AuthorActionAdmission/Confirmation/Receipt、AdoptionWorkflow | §53/56/57/61，B71非采纳当前事务正证与AC01采纳确认过期反例分责；原ADR0008/9记录关闭权文档化偏差，不能凭历史“未需翻案”掩盖本轮实证，亦不将所有VS03草案字段当Frozen。复用现持久行为/receipt owner，合法取消后重新授权需新身份；实际重开/竞争、各行为来源继续 |
| #65 ADR0021 Accepted，最终决策与边界；#83 UA01现行语义，§1/2/3–10/13 A1–25及B91后继 | run不是作者turn，plan非runtime step，逐step gate；受控pause/resume/cancel/steer，物理调用与逻辑步/轮分账；bounded不强制LongRunTask，durable关联；真实来源/结果、独立writer/evaluator、只读replay、未采纳候选保真。AgentRunService/Server/AgentRunBudget/RecoveryPolicy/AgentRunLog、AgentTaskProfileRegistry/ProviderExecution | §48–51/54–63、B91§12–13原正反证，UA01 A1–25由已有义务各自承接，不要求恢复旧conversation profile/旧provider通道；§6旧候选上限→goal_satisfied已被§6.1替代，真实只读0成功、无关候选等反例仍登记。B91 CP1机制、跨轮预算原生D5、持久recovery/真实逐轮UI/Why及CP2/3余项保持；独立B52长跑非本批整体前置，完整UA01具体字段/状态/运行分支仍核 |
| #75 ADR0031 Superseded→ADR0033/VS00L，决策1–5 | 承接统一裁决、Form R与Form E逐步授权、真实来源、读/写/候选分层、N-NARR/N-PLAN。原“一个primary frame最多一个primary MicroPlan”及旧调用载体退役；四类输出验证（creative强contract、内部typed opaque、inline observation、wire）。实际Orchestrator/ToolOutputContract、ExplorationService、TurnResultWire | §48–54/56/57/62/69。B01真实origin lineage、B43统一裁决、B45契约分类仍各有责任；旧turn_result_v2、phase_next_action_compat/NextAction/TurnResultValidator不再为现役SSOT（详§70.3实际消费）；旧历史回看不伪造新事实，不将Proposed内容当实施授权 |
| #137 foundation10 当前横切，§4–13/15–23/27 | 最小权限、预算层级、确认真实高风险、guard由实际事实裁决；低信任材料不提升权限；取消、安全阻断和rollback分责；子任务权限收缩，安全事件可追溯。GateOrder/AuthorityScope/AgentRunBudget/ActionAdmission/Provider/RequestIR/Trace | §44/46/50/54/61–63/66、B57攻击矩阵、B43/B47/B71/B91。旧多Agent层级及未冻结阈值/override/注入算法不新增前置；新模式/动态风险/委托由B89 deferred，现有合法性/隔离/确认不得放宽；实际全部guard/低信任/模型与网络边界继续 |

上表17个文本源（#10/11/13/48/49/50/51/52/53/55/65/68/75/83/98/101/137）以真实职责分组，不因多处重复描述同一gate另计缺陷。剩余具体条款/实际所有消费者及原验收须在§43.3继续；原任务文档的历史12门、历史普通回复与未来13门批准不能互相覆盖。

### 70.2 候选采纳8份文本源及原责任

| 原inventory / 权威 | 有效义务、实际owner | 既有证据、明确处置与余项 |
|---|---|---|
| #54 ADR0010 Accepted，核心规则1–4 / #102 VS04 §2–6、BIZ06/排版增补 | 候选选择非采纳，ToolResult.state_delta非canon；实际目标、来源、权限、确认、freshness、冲突、trace门禁；失败有真实回执；projection_hint只刷新。AdoptionBoundary/Workflow/Repo、CanonFreshness/ApprovalAudit/Receipt/Projection | §52/53/57–61/67，真实覆盖确认、编辑绕门、事务间隙、回执/效果不一致及刷新正反证；B46共享待办与历史只读分层，B47原O1正文/O2角色fingerprint及CAS等正证，现实际全部候选类型/新鲜度/后续投影继续。对话revise/discard沿ADR0027 D5真实source；不扩大B89模式 |
| #63 ADR0019 Accepted，合法七态及INV1–4 | 当前canon仅ACCEPTED/EDITED_ACCEPTED，合法进入来自TENTATIVE，复活回TENTATIVE，不可直接复原canon，合法同态no-op。NovelDomain.AdoptionStatus、Foundation enum、Schemas/Draft/Character/ChapterSummary/StatusTransition、MaintenanceArtifactStatus | 本轮实际domain矩阵逐行与ADR一致；原状态测试、持久changeset与B44先例，§53/60/61/67真实效果。状态转换纯函数同态分支接受任意binary相等（静态），其语义前提为合法枚举；现主要schema已有inclusion检查，尚未证明非法同态可达权威写入，不单列已证缺陷。复活/撤采纳完整作者业务入口仍按Q1C/原条件，七态不是每种对象都立即开放全部UI动作；真实状态与效果不得相互冒充 |
| #64 ADR0020 Accepted，I1–10 / #89 VS00E §7–12/16.6–11（含R08 2026-11-26获批身份） | brief为设计态，writer/evaluator独立来源、评审失败非passed，finding非canon，原稿保真、独立sibling候选、一次作者revision最多一个、局部scope/真实依据；文学finding非默认强阻断、I10盲评独立。ProseExecutionBriefBuilder/QualityService/Policy/Evaluator/ProseRevisionService/LocalizedRevision/Adoption | §43 N4、§44/47材料、§49计划坐标、§51 evidence/§52 finding选择/§53局部保护/§55受理/§58/62回放；完整R18质量、原R19终验、真实质量候选/评审失败与各状态仍核。§16.8真实draft_chapter_ref绑定才准共享章使命暂定、自由文本不写共享设计态；作者版0调用、不覆盖；§60旧使命确认/作废实际反例与§44/49/65坐标分责。WR01b/c独立原owner，不新增使命对象或绕原权限 |
| #73 ADR0029 Accepted，决策1–7 | prose_formatting_plan、模型选择合法位置、app确定性CR/LF变换、完整源hash/版本、preview独立、唯一item无companion、无实际变化拒绝、事务重算与真实刷新。ProseFormatting/CreativeProvider.Real/ToolOutputContract/AdoptionRepository | §43/52/53/58/65，原B28已有保真/事务正证与本轮候选/状态责任；B90明确独立应用侧排版产品交付，不为B87加预设新工具/框架，不把段落变化当文学核心指标。旧全文format_only历史记录保留而不恢复兼容执行；真实合法预览及采纳仍归原owner，现通用授权/来源不可豁免 |
| #76 ADR0032 Accepted | source_revision_ref+StateTrace为唯一修订链；PaperTrail逻辑退役；历史versions/migration保留、物理清理需独立授权。AdoptionRepository/Mutation/StateTrace/ReadingProjection/Replay | §53/58/59/61/65/67，B51实际依赖清理及既有真实修订证据保持；不能以versions表存在要求恢复双审计源；全部变更真实来源/当前与历史版本、VS00F-TRACE/B67原余项继续，不动作者数据 |
| #100 VS02A draft，§2–4及2026-05-25 runtime correction/伴生契约 | 唯一ToolResult→ArtifactAssembler，具体tool→合法artifact type，失败不造空/demo候选；正文与允许四类companion同源、全体item id唯一、明确空数组、分别成set、真实内容不改写，作者采纳前不进canon。ToolOutputContract/CreativeProvider.Real/CreativeItemAttributes/ArtifactAssembler/TentativeArtifactSet | §43/51–53/59/62，N4多整稿合并、world subtype、逐项与整体、伴生来源/允许集反例保留；B87 R07/R08、VS00E/WR01、VS00G，后继现character_evolution/结构维护等按真实获批能力目录，旧4 creative tools不是当前上限。实际每个artifact type的source/target/适用字段与采纳单位、真实全部消费者未全核 |

8文本源=#54/63/64/73/76/89/100/102；原B47继续基于真实版本保护，B71既有原子受理不自动证明普通采纳动作全部纳入；B89 deferred、B90 todo、B91 doing保持，不修改原任务执行状态或预判CP2具体方案。VS00E 17不变量、使命I-M1–7和VS02A/VS04全部细节仍须按现实际入口、独立判据和原验证资产核定；本节只记录主要责任。

### 70.3 两组14份现役或历史schema/枚举的具体消费对账

原27 execution来源有10 schema/enum，原12 candidate有4 schema/enum；合计14。读取原JSON字段/required/conditional/additionalProperties、生成物及实际消费，明确生成一致性不等于正确运行。以下按14原源逐项/组对账：

| 原inventory / schema | 实际消费与判据 / 证据处置 |
|---|---|
| #165 agent_run_state | required run_id/run_mode/status/phase，runtime_live bool/null可缺，开放附加字段；现AgentRunServer/Service/Channel、agentRunStateWire/WorkspaceChat/agentRunInputRouting，真实命令需runtime_live=true与真实scope。§56/57前端未知/历史和broadcast错绑反例，§61合法恢复正证；完整wire与WS/HTTP、各status/round预算、实际命令后端待核，非字段合法即获得权限 |
| #168 author_choice_action | anyOf两种closed choice/free_text，问题、实际动作/source、expected_goal_version、target及idempotency必需；现AuthorQuestion/ActionValidator/Admission、WorkspaceChat/authorActionSubmission。§55实际ask空选项与历史原正证、§56重传/版本差异，原B26/B31/B71。实际问答/重开/重复/跨run完整链继续，不从选项文字猜作者授权 |
| #172 agent_type | 当前6值，原tech-stack/08 multi-agent来源；本轮非generated符号候选0，不是动态使用不存在的最终证明。B50多Agent延期，不能因此增加新Agent类型/调度；查动态/生成引用与原B78/R17适用边界后决定退役，不擅删 |
| #174 behavior_status | 5个UPPER_SNAKE视图值，现Domain.BehaviorState.lifecycle_status与status_enum/TurnResultBuilder为真实映射，superseded/failed等语义不能凭旧enum合并。§57/61过期授权/相反终态与现B71正确路径；实际read_snapshot/历史有效性、状态与回执/业务效果全分支继续 |
| #189 next_action / #200 turn_phase / #206 phase_next_action_compat | ADR0031明确旧三者连同TurnResultValidator非现役SSOT。当前Git实际应用lib中NextAction/TurnPhase仅TurnResultValidator显式module消费者，phase兼容模块由其调用；外部应用测试仍直接使用validator核behavior，未见真实业务引用（本轮静态证）。保留B45/R17原清理边界，待核动态、schema/driver及生成消费，不能因生成值一致继续以旧大写矩阵校验现代wire，也不在审计阶段删除。旧状态语义由UA01/ADR0024/TurnResult实际承接 |
| #197 status / #199 task_phase | 与上述三旧SSOT区分：当前AgentRunPersistence/Recovery/Service、TaskRunner、LongRunTask schema等有实际消费者，不能一刀切废弃。原04a/ADR0021、B91；运行与跨单元任务、checkpoint与paused分离，原§54/61与§69实际正证/未实现长跑，全部恢复/计数继续 |
| #210 user_message_submission | closed；真实作者turn/work/session/text、created_at、candidate_selection、command/run、draft_chapter_ref/author_limits/delivery_status等现Socket/Tauri outbox/InteractionLifecycle。§56实际expected_goal_version重传丢失及历史隔离、§60旧会话与合法档案区分；schema支持/不支持哪个字段不等于真实恢复同源。R08章卡授权/B31/B91与ADR0027；原输入完整身份、原生outbox跨进程/失活拒绝/实际持久回执仍核 |
| #166 artifact_adoption_entry | required artifact_id/type/adoption_status/requires_adoption，payload/来源/revision/supersedes，开放附加字段；现ArtifactAssembler/TentativeArtifactSet/AdoptionWorkflow/WorkSessionRepo/前端candidate_set。§43/52/53/59/61，源ref与目标版本必须实际绑定，schema顶层必填不能证明逐项、有效候选/已处置及版本。原2 mirror gate仅顶层与required，不代签实际七态/采纳业务 |
| #167 author_action_result | 公开wire基本required received/action_status，run/receipt/source/target/turn_results及runtime可选，合法无run动作不强制run_id。现AuthorActionAdmission/WorkspaceChannel、authorActionReceipt/Submission真实消费。§56错scope/缺child/重复、§59/60面板无receipt、§61普通采纳/方向语义；保留B71现正确run/action事务，不凭宽松wire认定任意回执成功，真实普通非run动作与来源资格按原任务 |
| #169 candidate_direction | required direction_id/title/pitch/tone_tags/adoption_status=not_adopted，kind当前新生产必须creative_direction，历史缺kind只读。现JudgmentProtocol/AvailableActionBuilder/DialogueGateway、candidateSelection；§55方向零写、§56实际UI单例fallback与OR错配、§61明确采纳方向写记忆与错语义receipt。schema可读旧缺kind不授操作；不可把普通方向选项当作品事实。当前实际代码先检查kind但身份fallback仍在；原AU09/B87 |
| #171 adoption_status | 七值前后端生成一致，实际domain转换矩阵、持久StatusTransition及各业务schema，§70.2合法转换和现反例。MemoryStatus/账面status/使命status各自独立，不新增auto_adopted状态；真实无效、复活、版本、回执/交易和全部消费继续 |

本轮按原7枚举(#171/172/174/189/197/199/200)实际JSON与当前TS z.enum/z.literal值序列逐一匹配；`MIX_ENV=test mix codegen.enums --check` 后端生成精确一致。原tracked文件内容符号检索去掉生成文件，记录实际引用候选（例如agent_type 0，NextAction/TurnPhase各仅TurnResultValidator，TaskPhase/Status有运行及持久消费者），不将静态无匹配当动态不可达的证明。其余7 schema/矩阵阅读为主要字段及消费对账，不声称已逐字段验证全部wire。

### 70.4 验证、进度与接续

独立 regression-db 复跑9原测试文件：domain adoption_status/behavior_state/confirmation_binding/canon_freshness 64/0，persistence b47_canon_freshness_read 4/0，application gate_order_closure/agent_run_budget/b47_canon_freshness_adoption 60/0，web workspace_channel_author_action_admission 18/0，合计 **146 tests, 0 failures**（seed452680）。后端enum codegen --check PASS、7份TS枚举值一致。保留已有机制正证，未重复构造同根因故障，不据测试绿灯抹去§52–63真实反例。未运行外部模型、真实Tauri、全量工程门禁或前端全生成器，不修改应用/原测试/作者数据。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-06-20261127/`：baseline-head.txt SHA256 907a45f5ceaa81580f0d1f482eddc18bdc74ca87314aa6183c9b93162de8d7d8；enum-codegen-check.log 49a608b4c6824156d3ca30e37d9bf71ec25a34491deff63a619c314cbbf8e45c；authority-adoption-regression.log 134400e7fd92324821fbf6bac401cd1ab46bf79a71ad22fd5b6d09602f2495b9；authority-adoption-source-readback.json f38dd4b913969c38512b4f9349c9c9c76eb66bcadeffc01ae515451a5bffb2e5（39源身份/7枚举值及引用候选，不是第二审计状态账）。

按§68.1/69.4同一来源级主要责任对账口径：架构12+导航22+context47+response17+intent13+execution27+candidate12=**150/254**；剩余5组104源（author_surface21、acceptance28、historical_candidate26、historical_notes17、technology12），其中已有大量具体实证；**不表示150份内部所有具体义务已签收或104份从未读取，更不是CP0/CP1完成百分比**。原270任务、90后端+反向入口、19前端+2Rust及验证资产仍需逐项核，既有反例/明确未实现与待验证按原责任形成审计处置，不要求本阶段全修全跑。不能用分组数量代替§43.3未归属为0的退出条件。

**接续裁决：** 下一批集中原21 author_surface_and_replay 与28 acceptance_and_quality 来源，复用§55–63真实UI/Channel/Replay/质量/归档30及现235manifest证据，逐条核验原责任、待核义务、验证资产资格；随后历史/技术剩余组及原270任务、实际入口和验证全集的真正未归属。当前B43/B47/B71/B89/B90/B91等原任务边界不变；R08 doing/NOT PASS、历史9/12、CP0/CP1未签；CP2前不实施、不提前收口，R18/19待原前置。

## 71. 作者面、回放与验收质量来源责任对账（2026-11-27）

基线 `c0a49261ce43292e56d9f5cd81cacacb4c5c7f48`，clean/ahead69。承§70按§68.1收敛原21 author_surface_and_replay、28 acceptance_and_quality 主源，读取现行权威/具体规则、真实消费者和原任务，复用§43–70既有证据，不重做同根因故障探针。本轮49源SHA全部与初始清单一致，以下逐源为主要有效义务/已证/未实施/历史替代/余项处置，**非49份全部具体字段/分支的语义验收**。同时将原235验收注册项的实际manifest声明逐一回读（§71.3），不把声明/历史PASS当本基线真实运行结果；不更改原验收判据或新建第二状态账。

### 71.1 原21作者面与回放来源

独立判据：真实作者输入、应用状态和模型输出分别绑定来源；历史展示不授权实时命令，动作受理不冒充canon，流式预览与交付按同源接管，UI不能产生不存在的事实；Replay必须以真实持久证据回答，缺失诚实。原ADR/合同优先于UI草案和历史原型。

| 原inventory / 权威锚点 | 有效义务/现实际消费者 | 已有证据、原任务与未核/排除 |
|---|---|---|
| #15 07 草案 §2–6/8–15/19 | TurnResult是正式主出口，真实AgentEvent/RunState是独立过程与实时权限投影；UI不直调Repo/工具、不自造状态与动作，确认绑定source/behavior/target，选择不等于采纳，反馈只说真实效果。WorkspaceChat/StructurePanel/ActionValidator/TurnResultBuilder | §55–63/70真实错绑、历史权限、回执与采纳等反例；15条原不变量归真实scope/权限/来源/状态/trace/刷新责任，ADR0024/UA01/B31/B71/ADR0036后继优先，合法入册档案动作及普通输入不强制旧card模型。各具体字段/页面/真实回执仍核 |
| #59 ADR0015 Accepted，核心规则1–4 / #103 VS05 §2–6与BIZ05 | UI消费canonical结果与服务端持有action source，伪造/过期/disabled拒绝，合法动作回主链产生真实结果；卡片信息与动作分离；历史缺kind的方向只读、真实候选来源与去重；redacted summary。ActionValidator/WorkspaceChannel/authorActionReceipt/Submission/candidateSelection | §52/55–61，已有实际服务端回执正反例与UI单例/OR错配、原B71合法事务，B43/B46/B47/AU02/04/05/10。旧VS05卡片集合按ADR0024缩域，不能将所有历史/档案动作强塞available_actions；实际严格source、普通无run动作与各收尾/重放仍待 |
| #60 ADR0016 Accepted，核心规则1–4 | hint来自实际StateTrace/已采纳事实，仅使read model刷新；失败不反改作品；UI不猜版本。AdoptionWorkflow/ReadingProjectionRepo/Service/WorkspaceChat/ReadingMode | §58真实续写/重编号与hint、§65导出/§67现读取；B47/B80/AU08/VS04，原专用refresh/REBUILDING/FAILED义务按原裁决；不造第二持久projection或以缓存自动refetch代实际来源/刷新/失败证明 |
| #61 ADR0017 Accepted / #104 VS06 §3–6 | structural replay no-provider/no-write；真实case/DecisionTrace/contract版本及实际链，六问分别能否回答；missing critical refs不能complete，developer与作者安全投影分责。ReplayService/TraceReplayService/TraceRepository/TraceRedactor/traceSummaryView、scoped activity/replay API | §57 RP01–04、§58 RP07、§59 RP08、§62 RP10、§63只读，均已证实际缺证或假complete、同源提交差异；B59/AU07/B81，保留真实回放局部正证，不用报告API返回ok代complete；实际refs存在/状态/全部source与author-safe UI继续 |
| #80 ADR0036 Accepted，决策1–6 | 原始空白/增量完整，按真实run/pcall交付接管，不按文字去重、不隐藏独立过程；Markdown仅显示层，真实生成中临时补全，最终/取消/历史不改原文，禁HTML/MDX/外图/危险链接/桌面旁路IO。实际ProviderActivityProjector/AgentRunServer/agentRunTimeline/WorkspaceChat/MarkdownText | §56 UI06与B87 §14.10现有原生正反例；本轮实际MarkdownText使用Streamdown、static/streaming、skipHtml、controls=false、safeUrl、链接span/图片alt、只读内容，不宣称全恶意输入或Tauri窗口已复验。R06/R17/B91 §13.8与真实不同调用/同源交付/未交付取消、真实前端滚动仍核；不增加第二消息模型 |
| #84 VS00 reply-only 草案，§2–5被ADR0001最小语义承接 | 普通聊天primary frame/真实认知锚点，无业务动作则零工具/写/采纳，真实原因和回放；错误不伪装自然成功；普通无工具content按VS00D §11.4与UA01后继，未知不强填。DPS/JudgmentProtocol/TurnInteractionService/TraceWriter/TurnResultBuilder | §48/55/57/63/69，普通F2真实结果及operation/source/goal完成缺口；旧frame字段/旧每轮模型分类、旧v2投影/固定事件名非现役实施，B26/B27/B43/R08/AU01，真实语义与各入口/失败证据仍核 |
| #131 domain33 §9–11/16 | evidence→experience artifact→review/adoption→active rule；单次修改/拒绝/质量结果不直接改长期偏好或策略，允许可禁用/替换/归档，后续实际消费可追踪。原B68唯一owner，VS00F dismiss、Memory与Quality各自真实职责 | B68原任务明确2026-11-13保持deferred，尚未冻结实施/模型运行；§59账面dismiss/处置和§66实际记忆与§67不证明经验规则已生效。将完整经验引擎明确排除本轮实施，不新建经验实体；现已有author memory/feedback/quality不得冒充该引擎的权威经验，真实使用资格按原上下文契约继续 |
| #163 author_visible/display_names.json | 单源中文展示名、enum_sources/unknown fallback/forbidden_tokens；展示、动作指令和系统事实文案不同层；不把模型自然叙事当固定词典替换对象。NovelCommon.AuthorVisible、generated前端displayNames、copy、traceSummaryView | §56/57/64/68/69已核前后端hash与codegen；模型原字节、实际作者可见投影/未知值/脱敏仍核。当前固定显示与N-NARR分责，不以字典一致性代作者安全 |
| #207 turn_result_v2 / #208 turn_result_v3 / #209 ui_card | v2历史冻结非现役SSOT；v3当前wire以真实turn/phase/status/assistant及扩展业务/trace/动作字段，additionalProperties=true；ui_card仅candidate_set/confirmation_card/result_card、closed、无actions。实际frontend/lib/schemas+turnResultWire及generated、TurnResultBuilder/InteractionLifecycle | §56/57/59/61/69/70，真实parseIncomingTurnResult校验告警后原样透传是已登记策略，不将其自身称为所有动作的强验证，也不为了strict丢真实新增字段；关键action/runtime/receipt独立资格必须成立。B45/B71/B87/R17。v2/旧schema仅历史/退役候选，不恢复双协议；各现役嵌套字段/真实生产者与强边界继续 |
| #239 UI40 §3/6–9/12 | 中文创作工作台、对话优先、结构默认隐藏/渐进披露、accepted阅读、状态/卡/action来自契约，UI不反定义业务语义。App/WorkspaceChat/StructurePanel/ReadingMode/copy | §56–61/65与本轮frontend_audit、Tauri build，非实际视觉/页面走查；原AU10/ADR0024/07，历史常驻计划卡/草案布局以后继46/ADR0036替代 |
| #240 UI41 §4–6 | 顶栏真实作品/当前卷/连接；主对话流同源活动和候选，档案不被run控制占据；原生可见性是region与滚动/窗口交集，不能凭全文AX或同一裁切证明可见。WorkspaceChat、agentRunAnchoring/Timeline、native verifier | §56/57/59、§64/65与R03/B87 §14.10历史证据；AU02折叠是选择非采纳，真实迟到/滚动/双端/窄屏未本轮运行，非重新开发布局 |
| #241 UI42 §4.3/4.4/5、ADR0029增补 | 卡片映射现ADR0024、真实逐项候选动作、局部/整章编辑保留每项id/body、排版preview独立、无自造card.status。WorkspaceChat、candidateSelection、authorActionSubmission、AdoptionWorkflow | §43/52/53/56/61及§70，B28/B36/B47/B90；旧卡和slot映射按后继退役；合法新/旧候选、编辑失败/重传、局部与整章真实范围及完整页面仍核 |
| #242 UI43 §4/5/6与5.0.0–7 | L1–4真实档案，作品概况/五账/角色归并/章与规划使命/场计划/卷蓝图/下一卷；面板只使用入册合法动作，不直写权威；设计态与canon分离。StructurePanel、WorkArchiveRepo/ReadingProjection/WorkspaceChannel、Ledger/Assumption/Mission services | §58–61/65–67真实panel/使命/归并/审读回执和scope反例，AU08/12/13/14/WR01b/c/B11A/C/B67。原只读蓝图/场计划及下一卷正证保留；不得为了“只读档案”抹去作者已批准的合法入册动作，也不将Experience区未实现纳入B87前置；全部实际对象消费与真实UI仍核 |
| #243 UI44 §3–6 | 纯accepted阅读、四态、新鲜/旧/失败可辨，tentative preview独立不写。ReadingMode/ReadingProjectionService/Repo | §58/65/67、AU08/B80，真实accepted/no-write部分正证，重编号hint/导出读错静态风险与刷新/失败真实证据各保留；不从“构建成功”证明阅读状态 |
| #244 UI45 §3.1/4/5 | 引导非必填表单，真实作品立项/规划/风格/长跑的目标、缺信息和授权；作者未想好时自然探索，真需作者才问，不能由UI填假值。JudgmentProtocol/DPS/StructurePanel/WorkspaceChat | §43/48–49/55/65/69，原CA01/AU11/12/B26/B27/B11A；旧slot/独立卷确认流按后继ADR0025/VS00J，风格与长跑未来触发不扩B87；真实立项/目标与多轮模型表现继续 |
| #245 UI46 §6.1/7/9.5–9.10 | 当前编辑Dialog同目标/快照、提交期间不切换、失败保留原输入；状态事实与目标效果分离，实时权限、单run同源回合与作者动作回执、原始叙事/模型调用接管、显式压缩提示与B85窗口。WorkspaceChat/agentRunStateWire/Timeline/Anchoring/authorActionReceipt/Submission、MarkdownText | §55–63/66/69/70，原§56多来源正反例、§61事务及B71/B81/B91；已批准控制坞、Markdown、同源问题与compaction只读设计保留；历史常驻计划、旧recovery_prompt和无条件“思考中”不恢复。真实编辑/历史切换、恢复/无交付、压缩页面与实际全部状态矩阵仍核 |
| #246 UI47 §2.3/3/4/7 | 展示文案、动作指令、系统口径文案三层，确认与采纳不同、中文作者安全/可读；同一问题一次原文（option为操作语义），不复制、不按字符串猜同源、不用内部码冒充说明。copy.ts/authorVisible/WorkspaceChat、真实后端结果/探索文案 | §55–63/64/69，R06/B31/B71/B91原边界；固定系统文案不得冒充模型叙事，模型原字节不受固定文案词表修改。真实动态问题、视觉/错误/可访问性未本轮执行，不以文案静态通过签收 |

计数：#15/59/60/61/80/84/103/104/131/163/207/208/209/239–246=21份。长源其它具体字段/状态转换、真实生产者/consumer与页面证据尚需按§43.3继续，已归原owner的未实施或缺证不要求本阶段全修全跑。

### 71.2 原28验收与质量来源的适格义务

原验收文档历史计数、旧测试命令、原型/manifest存在均不代当前产品证明；根据原源的独立判据、实际目标/已提交效果和证据层级定位原责任。全部15个AU不变量表已重读，不能把其旧列状态当当前通过。各source下原测试/manifest/真实运行的逐case资格与余项详对应责任，以下仅主要有效义务对账。

| 原inventory / 原文锚点 | 独立验收义务/真实消费者、原owner与现有证据 |
|---|---|
| #19 SCENARIO-BLUEPRINT §3–7 | 每case必须有真实用户入口、预期、不变量、证据与缺口；直接模块/Channel/helper/组件与真实Tauri分证。原旧AU/SU历史覆盖/旧状态不作为current-HEAD。B40/B41/B42，§64/65已辨历史计数与当前registry，原B40 doing/C06退役替代未完成。真实可达负例和case-level状态继续 |
| #20 author-behavior-corpus-and-state-exploration §9/10/16–17 | B70当前验证基础设施已交付（原17 case/5族），判卷先证据资格/再硬违规/允许结果/必需路径；unknown非PASS、负例须实际到达且oracle能抓，声明≠执行≠评估；原10 traps未evaluated、6 cases未run、4实模holdout未跑等历史限定保留，以原任务后继事实为准，不重开基础设施全项。实际runner/oracle与B42/§55，未逐case核 |
| #21 author-behavior-offline-corpus-expansion §11–14 | B72原任务todo，作者2026-11-13选D真实LLM扩增，CP0 done、尚未调用模型/改正式corpus；候选/冻结/执行/PASS分离、holdout不调词、真实UI抽样与语义分轨、无产品验收hook。原独立扩增规模/全部persona不是R08前置；其已用真实验证素材须核来源/适格，不宣称已形成代表性作者语料 |
| #22 AU01 §2 I1–6 | 普通自然对话真实frame、唯一TurnResult、零多余工具/计划/写、provider错误/回放；§55 F2与§50/57/62真实证据，B26/B27/B43/AU01历史多轮主链证据保留，当前真实回复/错误/完整跨轮和页面未全签 |
| #23 AU02 §2 I1–6 | 自然探索非slot form、方向非采纳、真实卡与自由追问/选择/明确采纳、未采纳不入阅读。§55/56/61、原AU02/BIZ05/AU09；历史选择/采纳字面以后继WORK_DIRECTION明确授权承接，真实scope/错误身份/多轮与语义需核 |
| #24 AU03 §2 I1–7 | 最新work与session历史分层、缺失不编造、脱敏、历史只读/归档默认不召回、显式branch。§44–47/56–60/66/68、B81/B64/B46/AU03；真实scope、历史引用/工作台切换与完整压缩恢复仍核，不以历史主链绿灯抹去新会话错绑 |
| #25 AU04 §2 I1–9 / #27 AU06 §2 I1–9 | Planner非授权、唯一逐步gate、真实confirmation/re-gate、过期/重复/跨scope拒绝，具体behavior close与resolution、等待和失败诚实。§54/61、B43/B71/B91/VS03；现非采纳原子受理正证与采纳旧授权实证分开，原旧UI确认主链证据保留不代当前各类型/故障与恢复完整矩阵 |
| #26 AU05 §2 I1–9 | 候选非权威、选择非采纳，真实作用对象/freshness/conflict/确认、事务回执/accepted读取。§52–53/57–61/67，B46/B47/AU05/VS04，原页面/scoped保护正证与同源事务/旧确认反例并存；全部采纳单位、实际版本/读投影与真实动作仍核 |
| #28 AU07 §2 I1–9 | 可解释turn真实DecisionTrace或明确缺证，工具/behavior/StateTrace/projection，脱敏/双视图、no-provider与诚实partial/invalid。§57–63/70真实反例，B59/AU07/B81；旧13/16及原E2E证据不代当前源/实际payload/六问/作用域/页面 |
| #29 AU08 §2 I1–8 | accepted-only、只读、work/session隔离、hint非写、四态与缺失诚实。§58/65/67，B80/B47/AU08；保留真实正文/跨作品正证，TOC越界/重编号无hint/导出静态候选及完整刷新/失败仍核 |
| #30 AU09 §2 I1–6 | 真实记忆引用/生命周期、confirmed/stabilized+recallable、locked、work隔离、有效窗。§61/66真实方向/作用域/有效窗正反证，B64/AU09/B47；作用域并非有效窗，原卷级召回未接为B11A明确非目标；后续请求授信/全部作用域语义仍核 |
| #31 AU10 §2 I1–7 | 唯一工作台、服务端真实动作、task状态、脱敏、只刷新、故障/取消/重连不写。§56–63/69/70与本轮frontend_audit/design_trace，原AU10/B31/B71/B91；不将构建/组件/Channel证据作真实UI通过，旧长跑占位不当R08未来功能前置 |
| #32 AU11 §2 I1–6 | 三层任务语义可重建、小说框架非作品事实、材料缺失/冲突显式、作者权限与安全解释。§44–51/55/63/66/69；VS00D §11.4/ADR0033替代旧AIMessageEnvelope与必有模型结构泛化；B27/B39/AU11真实结构/质量取舍及无源不编造仍核 |
| #33 AU12 §2 I1–8 | works字段/档案/model材料同源，权威/暂定可辨，跨作品/敏感ID、失败诚实；立项改经合法裁决，归并只由作者授权，真实角色/账面归一无额外正文记忆写。§60实际角色归并/错语义回执、§65/66/67，CA01/AU12/B46；真实立项修订与多模块/最新状态、归并完整事务及UI仍核 |
| #34 AU13 §2 I1–6 | 账面真实出处、LOW合法维护/采纳，审读只读权威、确定性规则、缺数据诚实、处置不静默改设计/实现。§59实际审读/裁决半提交、§67 CT30，B67/VS00F/AU13；§66/67当前来源资格与全部规则/处置/版本及真实页面仍核 |
| #35 AU14 §2 I1–6 | 现有候选/假定、非canon、暂用标注/来源，作者确认转正、记忆临时假定不直接写memory，零新存储实体。§43/45/53/59/60/67，VS00G/AU14；实际盘点/假定转正正反例、完整触发/寿命/材料/恢复待核 |
| #36 AU15 §2–6 | 机制、真实模型、文学分证；Base足够不强制探索；真实读取→后续请求实际内容+refs→used refs/准备，两个不同要素无专用prompt；A1/A2独立2次及holdout、未知/超时计分母。§44–47/51/54/63/66/67、B39/B42；实际manifest `au15-evidence-seeking-native` status=blocked（scoped真实模型已跑、正式D6-A真实创作+页面采纳/人工相容复核/资源窗口未满足），不凭旧Scoped A0/A1/A2正证销账，原任务待执行范围不在审计阶段强行全跑 |
| #38 E2E01 §3 E1–13/§4及2026-10-27注记 | 普通/探索/grounding/降级/确认/工具/创作/action/回放/持久/错误/两轮/source，真实LLM+SQLite全链和实际scope。原ChannelTest E2E与真实Tauri不同层，旧多步MicroPlan E4明确blocked/重锚，原12/13不能签current-HEAD；B40/B41/B42与§55–63证据。实际各E1–13按现役入口和原预期核，不复活已退役路径、不用其它allow证据代blocked |
| #40 model-interaction-coverage §1–4历史44合成、§5现役R03/08 | 原件44非产品证明；§63逐30原案例、§43–62其它已证/剩余义务保持。§5.9真实已交付/尚欠/部分与未知、§5.10三份raw HTTP/SSE与自然终结/采集验证分责、§5.11独立A/B真实上游请求预算、§5.12作者原文/普通修订/独立处置/真实恢复及§5.13本轮AX终态；B87 R03/R08/B81/B42。原错作品三轮诊断排除，历史失败不改；本阶段不以proxy/fixture/AX单独证明目标或正式语义，具体证据与实际consumer继续 |
| #42 SU01 §2 SU-I1–4 | backend真实health、Gateway真实选择、配置/secret不入git或options/日志、换provider不丢上下文。§50/51/56/64/69，SU01/B65/B83/B85；原Keychain已被批准本地file取代，真实各供应商live/终态/能力/secret/platform独立，不从可选“OpenAI（订阅）”标签推导OAuth完成；本轮无live凭据/连接测试 |
| #43 SU02 §2 I1–7 | 持久work身份、channel/scope、跨作品消息/材料/pending/trace/读取隔离、退出/恢复与真实管理。§56–60/66与SU02/AU03/AU08/B46/B71；原切换正证保留，真实TOC payload越界/迟到历史源及完整UI和重启仍核 |
| #44 SU03 §2 I1–4 | AI昵称仅work-scoped展示偏好，canonical assistant角色/真实prompt与模型能力不变，空值稳定回退。原SU03历史Tauri/LMStudio证据，§56/64/69真实scope/system owner；本轮未重新验证真实设置/切换/Provider原请求，不据旧6/6代现行role隔离 |
| #158 quality31 §9/10/11/13 | gate是Domain策略、finding结构来源真实、severity/action非NextAction，validator→policy→真实审批/采纳，质量不直接改canon/长期策略。十类文学/事实门、unit/checkpoint与I10分证；§51–53/58/65/67/70，原VS00E/ADR0020/B56/B68/R18/R19。未来长跑/经验按原触发，不将每类文学规则已列目录当已冻结算法/实际通过；所有真实finding source/位置/范围/作者选择与质量收益仍核 |
| #159 quality32 §4/7/13/14 | approval允许动作、adoption写权威，HIGH/CRITICAL原人工边界；authority/revision/security/hard consistency不可被quality finding覆盖，真实approval audit；LOW maintenance auto-adopt为已批准例外、不增AUTO_ADOPTED状态。§52–54/59–61/67/70，原B58/B47/B71/B89；未来委托/自动采纳先裁决原Frozen条款，当前未批准不得实施；合法风险/审批与真实效果/回执仍核 |
| #248 UI freeze-review §5–7 / #249 pre-implementation-checklist / #251 screen-to-doc-map | 静态Pencil/PNG/设计追溯与真实运行证据分离；新增语义须回ADR，编码前读真实对应设计/原型，工程后验证+真实Tauri。原PDF暂缓及部分PNG待导出不作为本轮实现前置；历史screen建议按后继46/ADR0024/ADR0036，不恢复旧界面。本轮frontend_audit/design_trace仅工程证据；未查看原型图像或真实Tauri窗口，不签视觉/手动评审。B40/AU10/UI原owner |

计数：#19/20/21、#22–36共15、#38/40/42/43/44/158/159/248/249/251共10=28。上表保留源验收的独立目的，不以R08审计阶段要求所有独立验收整体完成。R18/R19原任务明确：不以B89/B90/B91新增功能为前置，现役受影响能力、质量、真实作者主权仍验；本轮没有代签R18/R19。

### 71.3 真实235验收注册项的声明反向索引（非验收判定）

对原 `quality/acceptance/scenarios.yml` 用PyYAML 6.0.3实读232 scenarios +3 drafts；逐235实际manifest读取id、sha256、原contract refs、invariants、assertions、evidence.required及声明entrypoint/driver/surface/tier/status，235个ID唯一且均与registry相同。实际注册仍为222无显式status、7 explicit active、3 blocked，另3 draft；无显式status不是PASS。仅draft `b34-author-intent-corpus-fixtures` 未声明evidence对象，保留draft原语义，不为格式齐全把它标active或改expected。原3 blocked见§64；本轮读取AU15实际阻塞理由与D6-A/人工复核/资源前置，不降低为已有fixture即可通过。

对本轮49源，用实际声明字符串逐项核 exact path 与明确path+section分隔符两种匹配（保留原始声明，不以文件名模糊匹配）。结果：
- 235中131项exact引用本轮源，34/49源有exact引用；含明确章节后137项、36/49源有直接引用。AU15原声明含 `§2–§6`，故不能因exact path没命中写成“无验收场景”；已核其实际blocked manifest。
- 其余13源当前未见这种直接字面引用：author-behavior-offline-corpus-expansion、model-interaction-coverage、ADR0015、ADR0036、domain33、quality31/32、display_names、ui_card、UI42、freeze-review、pre-implementation-checklist、screen-to-doc-map。**不能据此判定无消费者或无测试**。分别沿B72、B87原R03/R08、VS05/B71、§14.10/Markdown/Timeline、B68延期、VS00E/ADR0020/原审批任务、独立codegen/真实wire、UI trace/原型与AU10核，详§71.1–2。13源后续查传递引用、实际验证资产与其独立义务，不机械新建13场景。
- 原235验收项声明读回已形成实际可追溯查找入口，但未逐manifest的assertion→原独立义务、driver判据、真实历史artifact身份与current-HEAD运行结果裁决；137或36不作为验证覆盖率。原461 test definitions、188 design fixtures、269 drivers与全部真实验证/未归属仍需核，三类计数有重叠。声明读取是取证索引而非第二审计真源。

### 71.4 本轮工程检查、证据与接续

执行现有 `bash scripts/frontend_audit.sh` PASS（27 pass/0 warn/0 fail，包含实际Tauri build，不是Tauri真实页面验收）；`bash scripts/check_design_trace.sh` PASS（30通过/0警告/0失败，脚本选定12组件均有追溯，100%只指这12个的注释检查）；`bash scripts/quality_manifest_check.sh` PASS（232 scenarios/3 drafts/235 manifests，yaml6.0.3，owned test-env exit0/tree_finalized=true）。不改应用/原测试/作者数据，不重跑同根因探针或实模、不运行产品场景/真实Tauri窗口/视觉原型/全量工程门禁。Tauri构建通过与真实窗口/作者行为分层报告，验收oracle真实负例能力仍需具体证据。

证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-07-20261127/`：baseline-head.txt SHA256 7be172633f6cfcd7ea44d9c68cb7ed182b4c6b67341dff6ed9e71db94770748d；frontend-audit.log dfc23bf54bce1360f9bd8a6b53220548c5b9a96dc03be2bae6ee1cb868cc3d85；design-trace-check.log 57b353932f7fa8b2938f7954017044fc8c1b4df121cf3aad2c3911052b3d7f21；quality-manifest-check.log 9aad544d89a910f460b082a472e728bfd919c9492bee2f29d8a8e3952a67aa48；surface-acceptance-source-readback.json 3f105ce2dd4210ab37f3d4823572750775ee3fe063ad8c47eef235c7702e17c0（49源身份及235原声明、字面path/section索引；非已执行/已签裁决）。原B87审计文档和原任务继续为唯一裁决入口。

按§68.1同一来源级主要责任对账口径：12架构+22导航+47context+17response+13intent+27execution+12candidate+21 author_surface+28 acceptance=**199/254**。剩余3组55源（historical_candidate26、historical_analysis_notes17、technology_selection12）；199源内部具体义务/consumer/验证余项仍保留，不是CP0/CP1完成百分比或55份从未读取。**接续裁决：** 下一批优先集中处置55历史/技术源的实际授权、替代/退役、已批准语义和证据边界，同时利用本轮235声明索引，进入原270任务、实际生产入口/反向消费者及验证资产的真正未归属集合，按§43.3逐条收敛，不只生成更多来源表、不机械重复同根因实验。R08 doing/NOT PASS、历史9/12、CP0/CP1未签；CP2前不实施、不提前收口，R18/19待原前置。

## 72. 历史候选/技术来源处置与原任务反向核对首批（2026-11-27）

基线 `30283902d76d5a90379a33a1465a8e5a0a2b326c`，clean/ahead70。承§71/§68.1，核原剩余26 historical_candidate_material、17 historical_analysis_notes、12 technology_selection 来源，实际读取权威段落/主要有效条款、归档数据及后继任务/消费者；55源SHA均与原254清单一致。完成**来源级主要责任对账**，不将候选字段、未批准提案、历史PASS或技术选型变成现役实施义务。进一步实际读回原270任务的当前文件、395条CP表行、直接来源链接；核对十项原责任的具体checkpoint/现实际入口，B01合成来源用既有真实隔离数据库独立回读，避免重复实验。原§43.3逐有效义务、实际消费者、验证状态及未归属为0的闸门不变。

### 72.1 原26历史候选来源：非现役协议，不丢失有效语义

原目录README/integration-notes明确固定源基线 `f13ff6406a002eff54397b906872255048c31763`、归档前基线 `04492ea3b7a08cd4ce363110c099c6b4446a7488`，不另建RequestIR/registry/采纳事实源、不将候选schema加入生产codegen。当前真实引用检索（tracked app/lib、frontend/src和frontend/scripts）未见该候选schema/三份快照的直接生产引用，实际codegen-schemas.mjs排除分支见§64/69；不是动态无消费者的最终证明。原B87 R00–08/17–19与B89 A01–08分别承担，B89不作反向前置。

| 原inventory | 具体材料与有效责任/排除 |
|---|---|
| #105 00-sources.md / #121 sources.json | 23固定来源，12 existing_code、4 external_primary_documentation、2 source_design、其余5各为confirmed product goal、proposed design、prior contract review、existing task、confirmed requirement/proposed implementation。只保留原来源及分类，不把旧代码/外部文档变成当前接口事实；后继00/08/ADR0033/35/VS00L/M与原任务是真实实施权威。未重新联网查外部文档，不以其历史URL签当前供应商能力。 |
| #106 01-protocol-spec §3–11 | Request审查壳、standalone独立身份、Task/Source/Coverage/History、原生调用、权限、质量与结果状态主要语义沿现RequestIR/AuthoringTask/Operation/Scope/Observation/ProviderRun/Outcome真实owner，§44–71已有大量正反证。派生current_author_insert_at非第二历史；对象目标非material/observation身份；实际未知非0，部分/失效非complete；模型无自行授权。旧outer字段/角色、14任务快照、7判断工具及3输出工具不自动复制，后继R02/R03/R05/R07/R08优先；模式/委托归B89，素材资产Issue#3与B55独立。 |
| #107 02-field-dictionary.md / #117 reference/field-dictionary.json | 机读实数1089条唯一field_path、覆盖104个definition；1011 proposed_shape、78 source_mirror_with_descriptive_annotations。字段owner application843/model120/provider_adapter84/author18/provider_execution12/tool_executor12。逐条机械核definition存在于原105 $defs；不是逐1089字段的现役生产消费者证明。MD为生成审查说明，JSON为归档快照，绝非新增字段清单。实际现役字段与各源义务按§44–71核，未批准载体明确排除；78 source-mirror的历史工具形状须按实际接收合同迁移，不能据镜像允许额外字段即授权。 |
| #108 03-state-and-invariants §1–5 | P01–16原不变量：来源、字节、真实观察/used、覆盖版本、合法性先于风险、模型无采纳权、重gate、已写有回执、未知先对账、真实预算、可见来源、事件因果、文学分证、低信任材料、历史连续。分别归§44–47/50–53/54–63/65–71真实证据与原owner；7个状态机是审查分层，不新增状态或表，Delegation明确B89提案。样例跨字段一致不能代DB/真实身份/TOCTOU/文学盲评。 |
| #109 04-provider-mapping §1–7 | Chat/Responses/Anthropic参考投影，原生call/result配对、作者原话单次、材料不升system、有限能力诚实；生产仍现RequestIR.Projection/Gateway/三wire、R04/R07/B71/B83。参考重组JSON不是原始SSE，不能恢复参考Python adapter为生产；§50/51/69实际终态/usage缺口保持，实模凭据/模型未验。 |
| #110 05-existence-audit-and-gaps §1–4 | 逐现有概念映射，105定义不等于105实体；8个待裁决含纯讨论/Scope覆盖、委托/模式、专业payload、字段归位、独立操作、质量状态、真实数据。会话/覆盖/原字节承R02/03/05/07/08、§44–51；授权转B89；质量/实模R18/19，不能从候选新增存储。旧“未裁决”以真实后继裁决而非原状态覆盖现状，剩各实际字段/使用仍核。 |
| #111 07-implementation-and-review.md | 明确原B87任务是唯一实施队列；源R09–16映射已转B89；开工查实体/实际消费者/独立证明、无历史双轨。原§43.3/68.1和现任务归属，不以其复用表宣称全闭环。 |
| #112 README / #114 integration-notes / #115 reference/README | 归档层次、原件/样例/脚本/单次artifacts分责，入口不自授权；正文工具content、七字段结果、真实SSE与R07/R08语义差异明确未代签，保留本轮已核原来源和§43/50/63历史案例。 |
| #113 integration-manifest.json | 原218文件迁移记录、source/repository hash、别名和导航为归档出处，不是产品状态。逐218当前文件回读，216与归档时repository_sha256相同；2处变化追Git：01-protocol-spec.md仅 `ee6025d9` 将RequestIR.text_operation引用改成实际RequestIR.Operation.text_operation；model-interaction-coverage.md后续提交新增/修订现役§5（最新257e4731等，§71.2已核），均非据hash差异就认定原合成fixture篡改。实际checker的source-integrity策略另查，未运行完整校验，不宣称归档检查通过，不改历史manifest/hash。 |
| #116 completeness-checklist.json | 10维design_delivered=true但production_verified全部false，4未决条款原出处，非产品状态账。将现后继已授权语义按原R02/03/05/07/08核，委托/风险/B89仍延期；不以旧离线报告替代产品。 |
| #118 novel-elements.json | E01–37名称/四层三态来自08，payload字段提案非37对象实施或全部载入。§65/66/67真实领域职责；各实际消费者按08/VS00C/E/F/G/J及原任务，未冻结字段排除为当前必建项。 |
| #119 task-profiles.json | 14 native_kinds+6 additional_design_labels，后者仅场景标签（judgment/plan_draft等），不新增运行枚举；§62现12 AgentTaskProfileRegistry是另一真实运行层次，不混为相同分母；原各任务职责及现实际consumer继续。 |
| #120 tool-contracts.json | 原10工具review_mirror_not_new_registry，不能覆盖当前唯一native tool contract及后继b26-tools版本，实际creative/quality嵌套校验与授权独立；§50/51/54/69/70。 |
| #212–214 / #216–220 八wrapper + #215 model-interaction.schema.json | 实读八wrapper $ref均解析到原中心105 $defs（8 root oneOf），候选非生产codegen；八个分别为ApplicationOutcome/AuthorAction/Exchange/ModelResponse/ProviderEvent/Request/ToolResult/Validation审查入口，职责对应真实TurnResult/Admission/离线容器/ProviderOutput/Event/RequestIR/Observation/Validation。已批准语义通过现役源与消费者核，不能因JSON能表达就新建双协议/模式/实体，未批准shape明确排除为当前实施强制项；真实运行证据仍沿原权威。 |

源26份均已主要责任/明确归档边界处置；原105定义与1089字段机械回读不是逐生产字段验收，未运行原离线全校验（本机Homebrew python3缺jsonschema；§51同阻塞，无依赖安装、不伪造运行PASS）。已取实际源/manifest/结构证据足够判其归档性质，未将原离线9/44/56/244/150等旧计数代签。后续按实际生产消费和有效授权核剩具体义务，而非把1011 proposed_shape逐个实施。

### 72.2 原17历史notes逐源处置

全部为历史诊断、探索或后续需求，不因原作者确认讨论方向即另行授权实现。只将后来获批并仍适用的义务归现源，历史原件/失败/被推翻判断保留。

| 原inventory / 来源 | 实质内容、承接与边界 |
|---|---|
| #140 2026-05-01 llm-call-logging §目标/调用链/禁止记录 | 真请求响应/turn归属、JSONL与不记key；旧Gateway.complete/Process.put、早期intent step非现入口。归ADR0018/0034、LLMLog/LogContext/ProviderRun，§69日志真实证据；作者可见安全、SSE原件与实际usage独立，历史“PII风险不存在”不作当前安全判据。 |
| #141 2026-05-02 claude-code-runtime-lessons | 外部成熟范式借鉴，工具/permission/hook/session与主权、门禁、checkpoint同构；实际03–06/ADR0011/0033/0035接收，§54/64/69/70。外部工具能力/未来plugin/MCP/subagent建议非本项目已批准功能，B50/B77/B89边界保持，不重做行业研究。 |
| #142 2026-07-01 reasoning-stream-ui §2/6/7 | 叙事措辞归模型、结构骨架归app、禁止私有推理/原prompt、真实来源，后继ADR0022→31→33及UI46/ADR0036。§51/56/69/71真实来源反例；旧计划面板/固定槽/JSON tail及evaluate方案已替代，不恢复。 |
| #143 2026-07-04 plan-driven-execution §2–4/9–11 | 历史7次/轮与僵尸run，动态计划/机械推进/偏离才重规划；后继ADR0023/25、UA01/B91。§48/49/54/63/70已证目标/计划问题；历史精确调用数/固定多步不是现目标、不以模型过往不守约增加通用硬顶。 |
| #144 2026-07-05 verification-system §2/4–6 | 五层基础扩展MBC/回放语料/断言层级/真实负例与盲评，原B40/41/42/70/72、AU15/R18/19。§55/63/64/71现证据分轨；未裁决频率/固定阈值/新tier或自动大规模狗粮不作本轮前置，不自建验证体系。 |
| #145 2026-07-15 decision-surface-review §3–5 | 旧7决策时刻与卡片失联，ADR0024选C并增S8/9；当前实际WorkspaceChat/StructurePanel/ActionAdmission，§56–61/70/71。历史7/10卡、常驻计划、S4/S7缺口以后继DS03/B13b和真实ask为准；未批准前端性能建议不纳入。 |
| #146 2026-07-15 judgment-driven-interactive-loop §1/5a/6–8 | 判断分布全程、计划按需、探索必需且按需。现ADR0025、VS00L/UA01、B26/B39/B91；两段式方案/每步自评/固定探索上限已后继替代。外部SearchProvider独立触发型，不是R08强制，§44–55/69/70真实证据与原模型语义余项。 |
| #147 2026-07-22 prompt-as-function-of-state §2–4 | 状态→模型输入、承重事实、缺席诚实、工作假定/盘点ABC，VS00C/G/H/I与后继VS00L/M、B39。§43–47/59/60/66/67；原“假定注册表”被VS00G I-G7既有对象承载收敛，不新建表；六段拼串/全量强注入不是现原生协议，保留实际资格。 |
| #148 2026-07-29 container-utilization-survey §1/4–6 | 三库历史结构空转/退化，设立/携带/维护与消费分组，原B11/B67/VS00F/G/WR01等。§65–67现实际字段、摘要覆盖与账面反例，不把历史库空表计数当当前无消费者或全部结构必须新建；原调查未证事项保留，本轮不读历史作者库。 |
| #149 2026-08-11 establish-carry-process-write-pipeline §1–4 | 设立带对象预期→按坐标选相关→按需探索/推理→写作方向，预期归对象不猜全局阈值。VS00F信息账/VS00C/E与B39/WR01/02，§44–47/49/65/67/70；旧固定carry五通道与历史“无写前推理”非现事实，模型实际自主求证/I10仍独立。 |
| #150 2026-08-25 M5狗粮 §1–4 | 16章/19339字、历史20/20使命，盘点失败/角色真空/维护回执延迟与伴生未甄别；D6按purpose、D1/2/3/4/5是历史观察，不把临时词表候选、定死模型/900s阈值当现授权。VS00G/B39/B71/B91及R18/19，§43/50/53/65/67；历史失败不可抹，未重跑真实正文。 |
| #151 2026-08-26 M6对照 §4d–g | **明确后继推翻初始模型归因**：D7真实缺失authoring_intent走overwrite破坏性默认；修复后同qwen配置12/12章、仍15次省略，主链可完成。历史速度差仅当期运行参考；不能把历史弱模型、定版或早期安全默认/词法兜底作为当前实施标准。B25/B28/R08/B47与§44/49/52/69，真实当前结构化目标和合法授权仍要核，不重演M6。 |
| #152 2026-08-30 stage-session-archive-loop §2/5–8 | D8真实写入意图被只读能力误承接、假完成/重复未满足；语义对账与待满足义务承愿景§2.1、UA01/F2/ADR0027、B26/B27/B81/R08。历史Q3a reason关键词兜底是早期实施记录，后继VS00M §6.4明确语义归模型、撤旧词表，不恢复词面拦截或新长期Goal账。§48/55/63/66/69，实际多轮诉求、原文登记/候选仍核。 |
| #153 2026-10-08 agentic-business-scenario-audit §2–6/追记6–11 | BIZ01–06原场景/失败/修复记录，原Q1B/Q3D/B31等；已有对话修改、放弃、原字节/候选身份、10轮+4轮历史闭环，不代当前§52–61/66–70反例。未实际提交的“保留或替代”建议非已证误写；Q1C既有事实修订与R08原真实权限/接收继续，避免重复新任务。 |
| #154 2026-10-26 story-timeline-management §1–4 | 需求确认故事时间推进实际进入后续创作、来源/未知/倒叙；B54条件触发deferred，时间对象schema未冻结、不现在新增时间线功能；当前真实章节观察/连续性§44/47/67仍有效，AU15不同要素求证不需等待整个时间线模块。 |
| #155 2026-10-31 native-tauri-ax-driver-spike | 历史技术可行性PASS：真实WebView要dumpall非dump、截图，不能以windows空列表判无窗；原B40/41/42、native driver现owner，§71构建与真实界面分证。非当前真实运行/全部可见性/作者行为验证；本轮不重启外部窗口。 |
| #156 2026-11-08 session-level-product-deviation §1/2.5/4–8 | 压缩G6是症状，run与session错位根因；作者纠正对话是工作面、素材才最小供给，后获批ADR0035/B81已真实交付部分/原done。§44–47/55/57/62/66/68/69、B81/71/R03/R08各实际剩余；不能把历史“无session canonical”当现状、也不以历史done否定新的真实反例。 |

### 72.3 原12技术来源逐源处置（现依赖/产品阶段优先）

实际B51 CP0–3与ADR0032、B50 C05=B已核原决策；本轮再读真实mix.exs/release、Repo adapter/config、app依赖、CI/前端/Tauri文件，当前依赖/配置无langchain/instructor/OTel/PaperTrail/GenStage/Horde；现Repo为SQLite3。不是重新做技术选型/发布或验证未来B/S。项目研发未发布、无历史兼容负担与不授权删除作者数据分别成立。

| 原inventory | 实质约束 / 当前处置 |
|---|---|
| #221 00-overview §1与顶部B51校准 | Tauri/Elixir/OTP单机，当前Req/Gateway/SQLite/telemetry、真实修订链；旧锁死依赖与旧分期图不恢复，B50延期明确覆盖旧day-1独立MultiAgent。实际sidecar 8 app release、§64/69/71工程证据；不以总纲证明全部机制。 |
| #222 01-decision-rationale §2–5 / #223 02-alternatives §7–8 | 历史18候选/决策理由，OTP、桌面部署、未来B/S；day-1 process-isolated旧约束已由B50修订。当前既有Elixir架构和正式批准语义保留；历史confidence/候选淘汰理由非当前功能/外部生态结论，未重新选型，不因历史陈述实施全量多Agent。 |
| #224 03-backend 顶部B51校准/§1/依赖和边界 | 现Phoenix/API、Req、Ecto SQLite、OTP、JSONL，当前mix.exs/arch_check；历史third-party/OTel/GenStage/PaperTrail退出，保留真实Provider/运行/事务责任。未来PG/跨节点未验证，不增架构。 |
| #225 04-frontend §1及state/schema/通信职责 | React/TS/Zod、Query与Zustand、Radix/Tauri等当前工程依赖；§71 frontend_audit、design_trace、ADR0036新增Markdown只读，实际业务语义以07/46/VS00L、v3 wire；不把框架选型/旧store形状当状态真实性，真实所有UI消费者仍核。 |
| #226 05-desktop 顶部as-built/§3/6/7–8 | SU04/B51后继：内嵌静态、sidecar tar/marker/staging、4658、TCP 15s、进程组TERM→2s→KILL/wait、profile data/secret。§56/64/71实际Rust限定、Tauri build；旧4000/externalBin/Keychain方案退役；原B65/B66/B85/B88/SU04的真实安装、进程、跨平台、数据保护独立，不把发布前全部升级/签名加入R08。 |
| #227 06-database §3/4/5/6/8 | 持久身份、scope、真实事务/版本、migration及数据保护；实际Repo adapter SQLite3，当前旧paper_trail章节明确ADR0032退役。历史所有表固定workspace/author/revision_id/PG双适配/dual-write deprecation等以现项目未发布策略、具体领域/迁移和原B51/B47/B67/B66为准；不因clean许可删作者库，不新增source_revision_refs物理表/泛化canon store。§53/58/61/67/70已有真实持久反例与正证。 |
| #229 08-multi-agent 顶部2026-10-30裁决 | B50 C05=B首期deferred；独立常驻、父子委派、GenStage/Horde、24×7/跨节点不是B87实施前置，当前统一AgentRun权限/预算/恢复仍有效，B77/89/91独立。 |
| #232 11-deployment §1/2/5–7 | 原本地桌面与未来B/S部署方案，旧4000/Keychain按05/SU04后继，B65/B66发布与备份原任务；未来PG集群/容量/监控/灾备阈值不属于当前已获批实现，不把设计表当真实生产SLA。 |
| #233 12-development §4–8 | 真实开发/构建/门禁，现root mix check含全量force编译、enum/display、xref、test、arch/ADR/I-CACHE；现CI/release/test_env/前端audit。历史目录、工具版本、PG CI与阶段2模板不自动恢复；Python experiments与离线脚本不为生产依赖，现§71门禁只证对应范围；实际原任务和全量工程验收继续。 |
| #234 13-risks §1/12–13 | 11类历史风险与回退原则，R05旧LangChain、R08/R09未来多节点/多Agent已被后继裁决改变；schema漂移/桌面启动与实际依赖保留原责任。不是当前故障或新功能清单，不重新评估外部库生态；实际风险取当前证据和原任务。 |
| #237 paper-trail-ecto-compatibility §6 | 2026-04-26 SQLite/PG各8/8的历史spike（含Multi rollback），ADR0032已正式逻辑退役、当前依赖无，唯一source_revision_ref+StateTrace。保留历史记录/migration，物理删除另需授权；不重跑第三方spike或从旧版本表证明现采纳审计。 |

### 72.4 原270任务的反向核对：不再只列来源

实际读取初始 `task-inventory.json` 每份当前Git tracked markdown，**270/270文件成员一致，无增减**。逐份核hash与当前原文直接markdown设计链接（保留原路径、anchor、行号）、395条CP表行原文。4份hash变化：B87、NEXT为持续审计；`UA01-agentic-loop-prompt-hardening.md` 的fa9b7d4a补原计划前缀无生产调用者（§48.2），`VS-00G-fact-inventory-run.md` 的a9f740d4补原盘点家族、材料和接收义务（§43–45）；git diff原始2+9行已核，均为已登记审计原owner，不是未知的并行应用修改。没有将这些任务重新标done。

原270中53份含可解析到原254源的直接Markdown链接，215/254源被直接引用。217任务无这种直接链接、39源未直接匹配（其中24为历史候选快照），**不是217任务无依据或39源无人承接**：引用可能经父任务/ADR/contract或非Markdown字面，待继续语义判定，绝不可为凑数新增链接/重复任务。原395 CP表行不等于全部checkpoint或独立义务。机械反向入口与§71原235声明索引协同，下一批逐任务/实际consumer填原义务证据和明确排除。以下本轮已实际复核十项高价值原责任的checkpoint及现证据（不是仅原状态行）：

| 原任务锚点 | 当前原目标/CP及真实消费者对账 | 裁决/未核 |
|---|---|---|
| B01（原2026-10-27对账§B01/CP0） | judgment/frame/plan真实来源、CP1生成存储trace/replay、CP2原反例、CP3真实页面；2026-11-13批准origin_turn_ref/nullable frame | §72.5真实持久来源反证；原CP0已批准、CP1未实施，B01既有owner；不新建空frame/回填旧来源。原旧兼容表述与当前clean/作者数据保护在CP2按已批准边界裁决 |
| B43 §3/§9–10及2026-11-13 | CP0/1与Form R/Replay部分已做，六flow/TES统一进门、13门/真实blocked证据；GateOrder/Orchestrator/Receipt | §54/61/70原12门、missing_policy与普通动作身份正反证；原CP2剩余、CP3/4未完成，不因复跑机制绿标done |
| B47 §3/6–10.5 | O1正文/O2角色整体fingerprint、事务内条件更新、no-op≠replay；实际AdoptionWorkflow/Repo/CAS | CP0–2既有证据与§70专项保留；C07 CP3历史browser scoped不代native/独立replay；§52/53/61旧授权/半提交不否定合法基线校验，范围按原owner |
| B71 §checkpoint/2026-11-12复核 | CP2/3a/3c/4a机制迁移、真实G1/G2/G4/G6与G7/G8原证据，3b/4b/5余项；实际canonical/IR/Gateway/NativeToolExchange/Admission/Server | §50–63/69–71证据按真实生产者；G3/G5、Responses/Anthropic实模、writer真实流式预览、观察身份/计划内读取实证、I10与最终收口仍未完成；不以B81全项done代B71，不擅自扩大B87前置 |
| B81 §7/§12 CP1–6 | 会话级事实源/原序/压缩与恢复，旧run列/材料退役；真实SessionLog/Checkpoint/Replay/RequestIR | 原历史done、C9已由B87 R06承接，不重开全部；§44–48/57/62/66真实当前材料资格/跨轮义务与交付差异仍核，不以B81原证据自动签后续源码 |
| B82 G2/G3/G5独立预注册 | G2真实分页→下一请求→待采纳候选冻结Strata PASS（旧失败保留）；G3同call/reason、G5真实处置进入新run；G6归B81 | 原doing，Splash Chat补G3/G5未完成，Responses/Anthropic凭据条件按任务，§47/50/51/61/63反例不自动等价正式G3/G5或抹G2历史通过 |
| B83 §范围/2026-11-13裁决 | vendor include_usage接受/忽略/拒绝、真实usage/终止；实际Gateway/adapter | Strata/LMStudio历史探测、Splash冒烟非正式矩阵，官方凭据条件未核新状态；§50当前usage缺失0与原vendor兼容分责，不新增供应商产品特例 |
| B89 §1/原A01–08 | 原R09–16迁移，授权模式/撤销/风险/委托/自动采纳/Smart | deferred，作者重新排期后才恢复，非B87反向前置；现真实合法性/旧确认/回执/版本仍必须守，不能借延期放宽。 |
| B90 CP0–3 / B91 §2/7/12/13 | B90现排版算法/输出/预览/采纳原责任独立；B91运行轮/逻辑步/attempt/实际tool、目标版本/恢复/累积预算，CP1机制与CP2阶段性、CP3实模待 | §43/53/54/56/58/61–63/70保留现实际回归；B90未实施、B91 doing，二者新产品目标不为B87前置；B91的目标完成机制不因本轮反例重复立项，确证共同依赖CP2裁决。 |

上表实际涉及B01/B43/B47/B71/B81/B82/B83/B89/B90/B91十个编号（B90/B91合并一行）。只核所述checkpoint/主要消费者，不宣称十份原任务全部细项或270全语义已签。其他原任务按既有§43–71逐证据归属并继续本轮反向查找，避免单纯增加综述。

### 72.5 B01 真正的反向入口：持久化来源与真实step frame不一致

复核当前实际DPS.run_spec_for_profile :173 拼 `"frame_#{turn_id}"`，:374写origin_frame_ref并已有parent_turn_ref；AuthorActionConfirmation :83 拼action后缀；WorkspaceChannel :1446/1501/2136 审读/盘点/修订另拼。AgentRun.required含origin_frame_ref、AgentRunRecord.required_fields及字段保留；AgentRunPersistence :283/:315读写、AgentRunState.@fields投影到WS/HTTP，现schema仅origin_frame_ref无origin_turn_ref。六实际creative/judgment_plan flows在构造MicroPlan时用run.origin_frame_ref，进入真实gate前又覆盖为step frame（character_design :267/480，evolution :294/689，judgment_plan :515/936，outline :652/1054，prose :1266/1963，world :294/678）。这是原B01已批准但未实施的身份义务；不能把临时frame_ref覆盖当持久入口已正确，也不将六flow直接称伪造step授权已证。

复用§62 RP10 与§59 PA01/03的**已有隔离运行原始数据库快照**（immutable=1/query_only），不执行新模型或产品场景：
- profile-trace-01-snapshot.sqlite3 SHA256 e7e3487aaa4dd18331caa5ab4eb13360dd7b060072bd303334dc63d8c9f7959e，3实际run（normal/trace_error/result_error），真实parent_turn_ref与合成frame_source-profile-*持久化，匹配同work/session的真实持久trace.frame_ref均0。
- panel-action-03-snapshot.sqlite3 SHA256 c0dbf8b3d969c2f19bc6609e510050415f3d11aedb36e2253cdcf562908b85eb，7实际run（3 ledger review、4 inventory含1失败），parent_turn_ref=panel、origin_frame_ref=frame_panel_ledger_review或frame_panel_fact_inventory（§59既有panel结果身份碰撞）。同scope匹配持久trace.frame_ref均0；该路径本来亦有缺trace反例，不能仅从无trace证明任何瞬态frame绝不曾存在，**真实合成producer源码**才证明其不承担实际frame来源。两个快照agent_runs均无origin_turn_ref列。
- 3+7运行的实际存储及当前消费者已对账，B01原设计必须明确真实入口而非伪frame字段；原已批准CP0、待CP1不重立任务。对外实际使用origin_frame_ref、真实source action与run绑定、完整B01语义权限/页面仍按原任务核；不在CP0/1添加列/删旧数据或把所有B01实施设为R08前置。保留§59面板实际run/result身份是另一关联职责，不把所有parent_turn_ref统一改名便宣称解决。

### 72.6 本轮交付、覆盖与下一批真正收敛目标

证据根 `artifacts/slice-verify/b87-r08-cross-audit-coverage-08-20261127/`：baseline-head.txt SHA256 e154e4b9e1aff8b3743ad53f3e9bb840b71548454d4e2abb7ab4c086d0ca1e59；historical-tech-source-readback.json 002053af6ad2c9e5c6e972fffdc125e7e03931d34b3ece6f9ce49b745a2a212c（55源、archive105/1089、218hash与wrapper）；task-declaration-readback.json 6a05b3ae56cb2948215d7c8d16f0a1f5c9c2e7c8f9c188d78ab88ab046fa2a40（270真实任务成员/当前哈希、原声明及395CP行、直接引用索引）；origin-lineage-readback.json 51fc6bb2fd439773cd19ee728c0df20ca14582ef6044d47d956bd41a5812a98a（上述两真实隔离快照10run及持久trace回读）。全部为证据索引/原件读取，唯一审计裁决仍本B87/原owner。不重复同根因探针、不执行外部模型/真实Tauri/新产品场景或全量门禁；候选完整离线校验缺jsonschema，未声称通过、不擅装依赖。未改应用、原测试或作者数据。

按§68.1同一**来源级主要责任处置**：199+55=254/254，原12主route均有主要有效义务/权威/明确历史或未批准边界登记。此数字**只证明所有来源分组的初步权威与主要职责对账，不代表每条有效条款/实际消费者/验证均已处置，不是CP0/1完成百分比**。原202词法命中/52未命中仍需在逐义务/反向核时明确实际纳入/排除；不得将来源级表代替此条。270任务成员/声明反向索引和235 manifest声明均已实际读回；原90后端/19前端/2Rust及反向入口、461 test definitions/188 fixture/269 drivers仍需逐实际consumer/有效义务与验证身份核，原未归属集合尚未达到0。

**接续裁决：** 下一批不再生成另一个全源综述，优先建立原90/19/2逐路径实际producer/consumer/存储/设计与原任务归属的逐项裁决，补真实动态registry/反向入口；以本轮270任务/395CP与235 manifest原声明索引定位具体剩余条款/driver证据，区分正证、反证、明确未实现、无消费者/无设计依据候选及缺证，落实原§43.3零未归属退出门槛。已有充分反例只做实际影响/owner回连，不重复探针；不将全部独立任务交付或远期能力变成R08前置。R08 doing/NOT PASS、历史9/12、CP0/CP1未签，CP2前不实施；R18/19待原前置，不提前收口。

## 73. 实际后端入口与反向注册审查第一批（2026-11-27）

基线 2280faa74f65c12ccbaf6f46c025cfdf3cbea77d，clean/ahead71。承§72，不再重复全源综述。原90后端union按完整路径字典序建立稳定索引，本轮复核1–38主要生产/调用/消费责任，复用前批正反证；补26个不在原90内的反向路径（非26个新缺陷）。原90源码SHA全部与§43初始清单相同，剩39–90共52个原候选须继续逐路径裁决。以下为主要路径责任处置，不宣称全部分支语义验收。原19前端/2Rust、其它反向/动态入口、任务具体义务及验证资产尚未闭合。

### 73.1 真实编译后注册与派发

MIX_ENV=test mix run --no-start 实际读取 Gateway.registered_providers、Application/Common CapabilityRegistry.list/get/dispatchable?、ToolAdapterRegistry.adapter_for、AgentTaskProfileRegistry.get；只在本次独立无应用启动VM移除test extra_providers，不动配置/真实运行时。12 builtin provider、12现profile、11能力（9 active、1 disabled、1 deprecated）。7个agent dispatchable能力均有真实可加载adapter。两application机械能力 revise_character_profile/maintain_chapter_structure 经 PendingArtifactWorkflow:126/130/201/204，不经agent toolbox，B30/B47真实机械候选/采纳职责，§58/60/61；不把缺adapter判未实现。disabled/deprecated为原ADR0011 fixture，实际不可dispatch/无adapter，保留原拒绝正证，适用性按B45/R17裁决。7工具为character_roster/text_analysis及五专业creative。Profile与工具不是同一分母。

真实入口：DPS/flows → Orchestrator/GateOrder → TES:2750/2754、PendingArtifactWorkflow:674/1672、ProseRevisionService:220 → AuthorizedToolExecutor:19 → Toolbox:37–72 → ToolAdapterRegistry:39–63 → adapter。executor只检查非空refs，§54实际Gate资格仍核；registry/grants/options/runtime admission后才派发，ToolResult形状验证不等于真实业务验证或采纳。非creative明确拒绝不支持的validator/局部provider limit；预算由实际owner。DPS:2064–2309真实profile分派。ToolConfirmationRun:18–26允许集与profile registry现相同，职责/单源化按B43/B91实际consumer核，不能仅以重复声明判已发生越权。

### 73.2 原90候选1–38逐路径主要责任与证据处置

序号对应本批backend-path-readback.json.initial_rows完整路径；1–22 novel_agent、23–38 novel_application。沿实际入口/消费者与原合同登记，不重复此前实证。所有缺证继续按§43.3。

| 原路径序号/文件 | 实际责任及现行依据 | 证据与未核处置 |
|---|---|---|
| 1 authorized_tool_executor.ex | execute_with_session:17–22、TES/PWF/ProseRevisionService→Toolbox；ADR0004/5/0012/B43 | §54非空refs仅结构资格，未证明绕真实Gate可达；真实授权/事务继续，不另建executor |
| 2 creative_provider.ex | behaviour，Real由五adapter传入CreativeToolAdapter；VS02A/ADR0012 | 实际分层合法，非独立工具；角色输出归3/19，替身与现役分证 |
| 3 creative_provider/real.ex | generate/request_ir→原生submit_tentative_artifact→NativeToolExchange→items/companion/self_report；VS00M§6.2/3、VS02A | §43 N4、伴生/排版，§51/62；真实各领域payload、采纳单位/字节余项，保留统一owner |
| 4 prose_quality_evaluator.ex | request_ir:36–78、evaluate_with_session:88–117、parse:208–222/finding:236–265；ProseQualityService/Writer独立评审，ADR0020/VS00E | §51实证额外字段、伪source/quote/位置；独立文学与实际修订仍核 |
| 5 provider/adapter_execution.ex | initialized_run:54/materialize_result:222/success_events:349+；ProviderRun/Event/Output及真实dispatch/取消/usage；ADR0033/34/36 | §50/51/62/69/71，保留实际物理调用；未知/失败出口、实际流消费继续 |
| 6 provider/deep_seek.ex | execute:65–94/request_body:108+、private state → Chat projection/SSE，Gateway route；VS00L/B71/B83 | §73.4实际request缺include_usage；§50响应归零分证；私有state/真实vendor/故障待 |
| 7 provider/execution.ex | execute_attempt:71–115，logical step/attempt ref、admission:237/247、cancel/event sink，UA01/B91 | §54/61/62原预算正证；重试/取消/真实归属/独立作业仍核，不嵌套绕限 |
| 8 provider/gateway.ex | :42+12 builtin、:215 IR route/identity、:482 admission、:525 actual CapabilityProfile、:540动态module.execute、:628 extra；ADR0033/34/VS00L | §73.1编译读取，唯一直接Gateway调用=Execution:72；合法独立作业无admission与agent grant分开；实际凭据/finite route/切换继续 |
| 9 provider/http.ex | post_event_stream:68、owned stream:85–169、Req:201；真实传输/取消/timeout，VS00L§19/B22/B91 | §50/69受控SSE，不代真实网络取消/终态；禁止清场EOF冒充完成 |
| 10 provider/lm_studio.ex | execute:50/request_body:74+具名choice降级→Chat SSE；VS00L/B71/B83 | §73.4实际缺include_usage；发送受限不放宽接收恰一合法工具；真实vendor待 |
| 11 provider/native_tool_exchange.ex | run、parse/allowed_response、reject_response、correction_outcome；原call反馈与owner预算，VS00M§6.3/B91 | §50/51/61/62合法及非法接收；nested schema/真实目标/完整receipt余项，不恢复全run两次限制 |
| 12 provider/sse_stream.ex | execute:70、wire:168–218、buffer:238–324、delta:356–435→decoder/Result；ADR0036/VS00L | §50/56原反例；真实切分/乱序/预览/接管与安全仍核 |
| 13 provider/sse_stream/result.ex | terminal/result/usage/private state，三个decoder消费；VS00L§19/VS00M§6.1 | §50真实缺失0/incomplete，§73.4补实际发送差异；缺终态拒绝正证，统一unknown而非vendor散修 |
| 14 provider/strata.ex | use OpenAICompatible:45；:57–68工具none/prefix degraded，super同wire；VS00I/VS00L/SU01 | B71/B82/B83原实模分证；当前真实usage/终态与route，不由产品管理引擎 |
| 15 tool_adapter_registry.ex | adapter_for:26–33、execute:39–63/admit/options/dispatch，7实际派发；ADR0011/B43 | §73.1实际编译读取，§54/61正反证；两本地操作非缺adapter，各实际准入/失败回执继续 |
| 16 toolbox.ex | :37–72 registry/grants→dispatch、:86 ToolResult.validate；ADR0011/12/B45 | 形状不代真实业务合同；§73.3只读refs，保留真实dispatch count不因坏结果抹掉 |
| 17 tools/character_design_adapter.ex | 固定character_seed→CreativeToolAdapter/Real，角色flow/TES；VS02A/AU09 | §62真实profile、§53逐项采纳，主档非演化，实际字段/版本待 |
| 18 tools/character_evolution_adapter.ex | 固定character_evolution_seed，演化flow→候选→角色记忆；06§4.5/AU09 | §43/53首subtype、多候选，§62同类trace静态；实际多事件/身份待 |
| 19 tools/creative_tool_adapter.ex | :23–84会话/回调、:161–225必需AuthoringTask、:275–306共同输出/伴生/id、:309+ToolResult；VS02A/R07/R08 | §43/51–53，已存在唯一ID校验；伴生仅按tool与task允许集冲突、真实采纳粒度/错误反馈同owner |
| 20 tools/plot_outline_adapter.ex | 固定outline_draft→PlotOutlineWithContext/TES→卷章候选；VS00J/ADR0028/B11A | §49/58/65/68卷章目标正反；§62 trace同类静态，实际跨卷及版本继续 |
| 21 tools/prose_writing_adapter.ex | :10–15按req.input.artifact_type分formatting/prose，统一CreativeToolAdapter；ADR0029/VS00E | §43/52/53、§62；task与分型资格同源，B90独立产品目标 |
| 22 tools/world_building_adapter.ex | :28–48读task.output_contract.artifact_type，异常fallback但后续task校验；B27/VS02A/G | §43上游词面再判、多设定、§53；保留本adapter无第二词表，真实allow set/实际采纳继续 |
| 23 novel_application.ex | :122 adoption writer、:200–244摘要/账面、:255/281 ledger ports、:469重算及provider facade；ADR0010/19/26/32/B44/B67 | §53/59/65/67实际效果/覆盖；维护/失败及全部入口继续 |
| 24 adoption_workflow.ex | :70–106 re-gate、:391–402 reject、:2283+effect与receipt、:2308+hint；ADR0010/19/32/VS04 | §52/53/58/61旧确认、半提交、编辑和刷新；B46/B47/B71正证保留，全部类型/事务仍核 |
| 25 agent_plan_tool_contract.ex | tool schema/schema_errors、JudgmentToolContract:32消费；UA01/ADR0023/25/B27 | §48/49实际计划前缀/字段/语义；结构校验不代目标与依赖，B91原职责 |
| 26 agent_run_flows/authoring_session.ex | with_request_view:35–66 compose/strip、record_exploration_result:83–137、record_author_input:156+；各flow/判断；ADR0035/B81 | §44–48/55/66，planned read、scope/usable与source分责；真实完整多轮仍核，不复制第二canonical |
| 27 agent_run_flows/character_design_with_context.ex | DPS:2097→roster/writer→TES/Gateway/StepTracePersistence/Interaction，VS02A/UA01/B59 | §62 RP10三真实run正常/trace失败/result失败，§72 B01持久origin；不重复探针，剩实际角色/恢复 |
| 28 agent_run_flows/character_evolution_with_context.ex | DPS:2185、frame:294/finalize:567、早trace；06/AU09/VS02A | §53 subtype；§62同类静态，实际本profile trace/故障未动态证，不能借RP10代签 |
| 29 agent_run_flows/fact_inventory.ex | DPS:2300→material/skeleton/assumption→FactInventoryService/Proposal；VS00G/AU14 | §43/45/59/60/67；原owner已回写，真实全部五seed、触发C/假定继续 |
| 30 agent_run_flows/judgment_plan.ex | DPS:2127、draft/revise:105/162、frame:515、completion_ready/finalize:805；UA01/B91/B27 | §48/49/54真实计划/目标完成反例、§62早trace静态；B01/B43真实权限及完整目标分支继续 |
| 31 agent_run_flows/ledger_reconciliation.ex | DPS:2284→机械reconcile_fn/finalize:335，VS00F I-L4/AU13 | §59真实零provider/无finding正证及panel/trace缺口，§67重算另B67；不引入LLM规则判定 |
| 32 agent_run_flows/plot_outline_with_context.ex | DPS:2152→规划使命/卷章→TES→finalize:921；VS00J/WR02/B11A | §44/49/58/65/68；§62早trace静态，实际卷/材料/结果继续 |
| 33 agent_run_flows/prose_drafting_with_quality.ex | DPS:2042、draft:152、frame:1266、writer/eval、完成:1540–1619/persist:1587；VS00E/WR01 | §43/44/49/51–53/58/62；文学R18独立、真实trace故障/续写和全部结果事务继续 |
| 34 agent_run_flows/prose_revision_from_findings.ex | DPS:2231、source action→ProseRevisionService、finalize:771，现result txn；ADR0020/B71 | §52/55/58/61/62真实finding及受理，保留同事务正证；原稿/完整局部范围和裁决继续 |
| 35 agent_run_flows/readonly_batch_context.ex | DPS:2268、plan:52/100、reader:477–500/emit:515–535/observation:537–558/finalize:276/585–613；UA01/B39 | §63真实4/4、3/4、0/4及error tuple误报，原完成/trace职责，不重复探针 |
| 36 agent_run_flows/world_building_with_context.ex | DPS:2208、frame:294、finalize:559；VS02A/G/B27 | §43/53 subtype与多候选、§62早trace静态；本profile实际材料/回执/恢复待 |
| 37 agent_run_server.ex | :339/352 admission、:549/576作者回复事务、:920 usage、:1066/1087 settle、:1312–1396 commit_result/trace、:1563失败；UA01/VS00L/B71/B91 | §55/59/61–63真实正反证；已有result txn，不造第二coordinator，普通动作/恢复/各profile提前写出继续 |
| 38 agentic_plan_draft_planner.ex | :29/44 draft/revise→:121 exchange→:179 parse/:395 normalize/:560 targets；三实际flow调用；UA01/B27/B91 | §48/49真实前缀/目标；:334 validate_completed_prefix当前git grep仅定义及test，原UA01已回写；其它实际计划/恢复继续 |

### 73.3 26反向路径主要责任

完整路径与原SHA、public defs、静态symbol引用候选均在readback；短名有歧义，不是精确全call graph。实际动态注册与已核源码：
- 9个原90外provider：anthropic.ex(:49/65原生Anthropic projection)、splash.ex、gemini.ex、kimi.ex、minimax.ex、minimax_cn.ex、openai.ex、openai_subscription.ex、zhipu.ex。后8个use OpenAICompatible，macro:62–122生成execute/5、:214–289选择实际wire_api。Gateway动态module.execute，不能因原扫描未命中判无消费者；OpenAI订阅id独立不证明OAuth。SU01/B71/B82/B83，实际每vendor/凭据/失败仍核。
- 7共享wire：openai_compatible.ex、openai_compatible_stream.ex、anthropic_stream.ex、responses_stream.ex、sse_stream/chat_decoder.ex、anthropic_decoder.ex、responses_decoder.ex。三个SSEStream.execute及实际terminal/finalize/usage，§50/51/69/73.4；原usage缺失0及Responses incomplete反例保留、缺终态拒绝正证。ResponsesWire、author_prose_stream、CancellationToken、RuntimeConfig/Result/Usage、三投影等其它反向入口仍待，不以本7覆盖全部。
- 2只读adapter：character_roster_adapter.ex:8+真实req.input.characters投影、TES:889提供，实际§62角色profile已证。其投影不含稳定角色id、非法项normalize后可empty，当前真实identity/覆盖需求按CT01/05/AU09/B39继续；不能把显示阵容当完整权威材料。text_analysis_adapter.ex:9–35实际whitespace分词、genre字面匹配及length>100语调；已注册且tool_confirmation允许，TES:664缺目标fallback。未证明当前合法作者目标使用这些指标或fallback实际可达；不能当文学质量/已采纳有效字数（后者已有ProseWordCount）。原B45/B43核合法consumer，若无才考虑退役，不新造算法或把静态候选称真实误写。
- 3 registry：agent_task_profile_registry.ex、application/capability_registry.ex、common/capability_registry.ex；§73.1编译读取与DPS/Orchestrator/GateOrder/TES/PWF/TraceWriter实际消费。分层合法非三个同义目录，B43/B89/B91按真实授权和调用裁决。
- 3应用辅助：agent_observation_assembler.ex（真实result→compact observation，§62）、agent_run_flows/tool_confirmation.ex:51/275（DPS:2249，实际非采纳重gate及result trace同事务）、tool_confirmation_run.ex:18/43–68（原受理source→attrs）。§61真实13个合法事务，§72 B01 origin问题；UA01/VS00L§16.14/B71/B01，保留现有正确受理，不增第二子run。
- 2 ToolResult：novel_common/contracts/tool_result.ex:49–95为现Toolbox消费、output仅map/nil；text_analysis_output_v1、character_roster_result_v1在现app lib仅Common registry引用，原ADR0012 B13b/ADR0031 R6/B45明确内部opaque与必要校验责任，B45历史CP3通用验证不代两个实际输出业务资格。先核合法consumer及ref语义，不为字符串造两个空schema。另novel_domain/tool_result.ex独立同形struct无validate，git grep完整NovelDomain.ToolResult仅自身定义，列重复定义/零明确全名引用候选；还需查grouped alias、动态/test/迁移，原B45/R17核定，无证不直接删。

### 73.4 新实证 IR09：Chat请求usage声明不一致

§50已证响应归一缺usage变0，本次独立验证发送层。相同合成RequestIR/InferenceParams经实际OpenAI、DeepSeek、LMStudio.execute；注入eventsource_fn捕获真实传输body，返回相同成功SSE文本OK、stop、[DONE]、无usage。无外部HTTP、实模、DB或UI。
| adapter | stream | 实际stream_options | 无usage实际Result |
|---|---|---|---|
| OpenAI共享宏 | true | include_usage=true | input/output=0，cached_tokens=nil |
| DeepSeek | true | 缺失 | 同上 |
| LMStudio | true | 缺失 | 同上 |

实际OpenAICompatible:239–269统一put_stream_usage_options，DeepSeek:65–128/LMStudio:50–114另body路径无此字段；全novel_agent/lib/common/lib仅共享宏声明。VS00L §19/B83原Chat usage回收策略当前实际发送范围不一致。仅证真实request差异及受控无usage结果，不证明真实服务接受/拒绝或永不回usage；真实vendor矩阵归B83，发送与unknown语义归B71/R07/R08既有owner，CP2核共用事实/发送策略，不散落vendor特例或造第二计量体系。保留现有实际usage正证。

### 73.5 证据、验证和接续

独立regression-db复跑8原测试文件：DeepSeek、LMStudio、Gateway、GatewayExecutionRefs、NativeToolExchange及response_validation、OpenAICompatible、ToolboxSession，**134 tests, 0 failures**（seed766286）。90原候选及26反向源hash与初始413一致；readback原90完整路径、1–38主要处置、26反向及52剩余精确列表。编译注册读取初次Elixir profiles=~w语法错误，第二次stdout Unicode locale转义无法JSON解析，改File.write!直接保存UTF8成功，保留前两次错误；均非产品失败。未执行外部模型、真实Tauri、全量工程门禁，无作者数据，不改应用/原测试。

证据根 artifacts/slice-verify/b87-r08-cross-audit-coverage-09-20261127/：baseline-head.txt SHA256 e235479d4703739bb4a434f0c18b5c9d49d1775626de11eaadc9c0d4d0866fd2；backend-path-readback.json fac4deebc6129b552c5bcdfafbdaea2e4ff07b6a5721457eeb130094f46d2a94；registry-runtime-readback-v3.json 37b6e84515765f6b2847fa948c19a2c537fa5192f771be03cbb68534f13c8f58；adapter-usage-request-probe.exs 57d8daf8d1484d8b11be6dac8aea63d2c38ddf14ebfd869d04f43d61f8640fcb、.log e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855、adapter-usage-request-results.json 9c16f22ae80e2cc61aac041f3a1353566cca9eb912f1627403c630db243d7bc6；backend-reverse-regression.log 275c88036c3f45b6e6185aa05c2f395523382c31dab60cc85144f2f593bbd2ea。原B87及原任务唯一审计裁决入口，readback非第二状态账。

**接续裁决：** 原90的1–38主要路径处置，剩39–90共52；26反向路径已建立主要责任和引用候选，不宣称64路径全分支已验证；其它反向/provider/RequestIR/存储端口、原19前端/2Rust、原任务具体义务及验证全集仍须按§43.3收敛。下一批直接原39–71 application、72–90 common/domain/persistence/web与反向，优先实际consumer、明确正证/反证/未实现/退役候选/缺证，不重复同根因实验或扩大独立任务实施前置。IR09及只读/重复定义候选登记，未实施。R08 doing/NOT PASS、历史9/12、CP0/CP1未签，CP2前不实施，R18/19待原前置，不提前收口。

## 74. 原后端候选剩余52路径与共用责任反向对账（2026-11-27）

基线 0ae0805677734bf27b7f7dd6d187c0e679c981d3，clean/ahead72。承§73，按原90完整路径字典序复核39–90主要生产/消费/存储责任，回连既有正反证与原合同/任务。原90源SHA与初始413清单一致；原38既有处置保留，本轮52。额外31反向路径与§73的26去重，累计57。该数字是已登记主要责任/引用候选路径，非全部动态消费者全集或147路径全分支验收。原§43.3每条有效义务、真实入口、任务与验证未归属为0方退出，不提前签收。

### 74.1 CT31：角色叙事身份的模型提议值未进入结构化执行合同

原B29 §3及§6.2 Q02/Q03/Q04明确模型提出合法修改值，应用绑定真实角色及当前版本、校验白名单、建立可审阅旧→新候选，作者采纳才更新主档案；允许多主角，不默认修改其他角色。VS00M §6.4及愿景§2.3语义归模型、机械资格归应用。原B29 scoped实模/确定性验收与B47整体fingerprint、事务内CAS正证保留，不以旧done抹去现缺口。

实际 JudgmentDecisionToolContract.schema_for_action("execute") 编译返回仅8字段 action/character_ref/pending_artifact_ref/adopted_content_ref/capability/dialogue_goal/modification_scope/target_segment_ids，closed，无结构化目标narrative_role；JudgmentProtocol.normalized :1140+同样只传character_ref。实际接收 :377 CharacterProfile.bind_judgment 先从judgment.author_input执行 narrative_role_from_text :175–189，成功后核真实观察/当前角色/完整fingerprint及候选展示；PendingArtifactWorkflow.revise_character_profile :424 又从run.goal.text或dialogue_goal调用同helper，:436 build_candidate。先regex、再固定词表，exclusive_protagonist_intent?也为词表（只形成其他角色建议、不自动应用）。现对象身份/版本资格存在真实约束，但模型理解的目标字段值没有独立结构化传递，作者原话被应用再次解释。与§43 world subtype共根因、不同业务对象。

本次mix run --no-start真实CharacterProfile.narrative_role_from_text/1与build_candidate/4，合成当前ENSEMBLE_POV、fixture ref/fingerprint，纯函数，无作者库、模型调用、实际Judgment→PWF或采纳。

| 独立输入 | 实际解析与候选 | 裁决 |
|---|---|---|
| 把审计角色改为主角 | PROTAGONIST，old→new | 正控制 |
| 把审计角色改为反派 | ANTAGONIST，old→new | 正控制 |
| 不要把审计角色改为主角，让他承担对立面的功能 | PROTAGONIST，old→new | 确证纯候选与明确禁止改为主角相反；不必假定“对立面”必为某枚举即可判错 |
| 审计角色应当成为阻挠主线目标的对立人物 | nil，invalid_character_role | 真实自然改述无词面命中；ANTAGONIST为本探针预注册意图，真实模型可能需澄清，不证明作者意图永远唯一或完整链必拒 |

保留B29/B47身份、no-op、版本及零默认多角色写入正证；后两仅证明现合同及实际helper/候选反例，未动态执行完整bind_judgment→PWF→持久候选，更无真实作者采纳或canon写入。归B29原字段修订与R08结构化语义责任，CP2共同收敛目标值/对象/原话/权限/基线，不增角色实体、不加正则/否定词/同义词、不扩大其他字段/多角色批量修订。真实模型改述/否定/讨论/澄清、实际候选/采纳分轨验证按原任务。

### 74.2 原39–71 Application逐路径主要责任

索引沿§73同一完整路径排序。以下为 apps/novel_application/lib/novel_application/，具体分支/字段及动态证据仍按§43.3。已证反例只回连，不重复同根因实验。

| 序号/文件 | 实际入口、原权威与owner | 已证/未核 |
|---|---|---|
| 39 approval_audit.ex | enrich由ActionIdempotencyService:389/Admission:387消费，project_receipt:39→TraceReplayService:59；quality32/B58/VS04 | §61/70/71真实receipt与effect分层；固定HIGH及target_ref fallback action_id仅静态，按实际批准依据核，未来动态risk归B89 |
| 40 assumption_service.ex | list/confirm/discard→AssumptionRepo/DTO，Channel:698/1781/1784；VS00G I-G7/AU14 | §60真实转正/否决、跨work正证；真实scope、回执、寿命、材料消费继续，不另建假定实体 |
| 41 author_action_admission.ex | prepare:76/admit:108 receipt+snapshot事务，admit_handoff:163与:421子decision同写；VS00L§16.14/B71 | §61真实13项正证；普通采纳/面板绕此边界不等于该事务失败；全部动作、恢复、source仍核 |
| 42 author_action_confirmation.ex | build_plan:73真实source作者原话→ToolConfirmationRun；:83合成origin；Channel/Service；B71/B01/ADR0024 | §61合法非采纳确认、§72持久origin反证；保留正确事务，不以合成frame当真实 |
| 43 author_action_decision.ex | build:20/decision_trace:152；Admission:421真实确认/拒绝→child TurnResult/DecisionTrace；VS00L§16.14 | §61真实同事务正证，确认决定不冒充工具已执行；其余出口与回放待核 |
| 44 authoring_transcript.ex | new:53/append_assistant:109/scope:145/author_turn:166/observation:256/validation:276/provider:301/compaction:352；ADR0035/B81 | §44–48/50/55/66真实来源/跨轮证据，全部实际顺序、压缩与持久失败继续，不建第二历史 |
| 45 aux_task_builder.ex | chapter_summary/fact_inventory/ledger_reconcile/result_narration由Maintenance/盘点/审读/TES消费；VS00C/B27/B67 | §44–47/51/59/67；正确fragment不冒充整章，实际source/version/ref及覆盖仍核 |
| 46 available_action_builder.ex | build:12/candidate_actions:27/creative_candidate?及artifact_actions:92+按adoptable_units；ADR0024/B46/AU02/05 | §52/56/57/61身份与receipt；历史kind不明拒绝方向操作正证，全部action/trace实际资格继续 |
| 47 candidate_adoption_effect.ex | merge_payload:32→TurnResultBuilder:382→WorkspaceChat:2966真实展示；VS04/B28/B70 | 非无消费验收模块；echo非写入，revision未知保留，nil/continuation等实际展示与AdoptionWorkflow效果同源继续，不新效果账 |
| 48 chapter_mission_service.ex | derive:56/derive_from_exchange:234由ProseDraftingWithQuality/PlotOutlineWithContext调用；WR01b/c/WR02/VS00E | §44/49/60/65实际坐标/授权/旧身份；合法模型任务与作者版分责，全部basis、写入与消费待核 |
| 49 chapter_revision_scope.ex | revalidate_payload:30+真实base/segments/hash、validate_judgment_scope:133+；JudgmentProtocol/PWF/AdoptionWorkflow；B28/B47/VS00M§6.2 | §43 N4/§47/52/53/58/61局部保护与整章合并反例，真实范围不由读取覆盖扩大 |
| 50 chapter_summary_generator.ex | generate:25–48，summary_request:57 Operation.text_operation→Execution.complete→parse_sections；Maintenance/B67/VS00C | §44–46/51/67 fragment/coverage/revision与四栏；独立operation非finite，真实失败/原字节/版本与ledger继续 |
| 51 character_profile.ex | bind_judgment:146/observed_target→AdoptionRepository/validate_presentation，build_candidate:208；PWF/WorkArchiveService；B29/B47/AU09 | §74.1 CT31；保留实际identity/fingerprint/单字段/不默认改其它角色，模型目标值合同未闭合 |
| 52 dialogue_gateway.ex | persist_turn_trace:18/trace_to_attrs:78/handle_action:115+方向、采纳与非采纳；ADR0013/24/27/B59/B71 | §57/61 CA09/10与trace缺失，ordinary与strict受理分层；真实effect/trace/receipt原子闭合待核 |
| 53 dialogue_planning_service.ex | plan_agent_run:90/run_spec_for_profile:160/judgment_scope:1708/planner dispatch:2064–2309；ADR0035/UA01/VS00M/B26/27 | §44–49/54/55/62/63/72/73 origin/scope/plan目标及普通判断，完整实际consumer继续 |
| 54 fact_inventory_request.ex | build_material_text:17/build:49→FactInventoryService:138；真实材料/允许提案/Operation；VS00G/B27/B67 | §43–45材料身份/截断/类型/允许集；供给非使用，真实材料与候选继续 |
| 55 fact_inventory_service.ex | inventory_with_meta:127→request/consume/parse_proposal:337/artifact_sets:356；FactInventory flow；VS00G/AU14 | §43/45/53/59/60/67真实允许集/重复ID/假定/receipt；原VS00G已回写，五seed及触发继续 |
| 56 judgment_decision_tool_contract.ex | tool:16/validate_execute_target_fields:38/schema_for_action:67 closed分支；JudgmentToolContract/Protocol；VS00M§6.4 | §48/51/74.1目标字段/目标值未表达；保留互斥机械保护，全部实际execute效果/接收继续 |
| 57 judgment_protocol.ex | request_judgment/continuation:37/40→NativeToolExchange、validate_response:377/normalized:1140；DPS；ADR0025/VS00M/UA01 | §44–51/55/63/74.1 单调用/native/source正反证；二次语义、F2、跨轮及后续使用继续 |
| 58 judgment_tool_contract.ex | tools:28/40/legal_combination/narrative_location/validate:241整组；JudgmentProtocol/Plan tool；VS00M§6.3/4/B26 | §50/51/55/74.1既有整组门保留，raw malformed/嵌套字段和真实业务来源继续 |
| 59 ledger_reconciliation_service.ex | scan:39 entries/summaries/roster→机械rule；materialize_from_scan:150；VS00F/G/AU13/B67 | §59零provider/处置半提交、§67 CT30；缺证非无finding，真实各rule/覆盖/处置继续 |
| 60 pending_artifact_workflow.ex | execution_tool:118/validate:151/run:189/current session:222；结构/角色/章/候选分派、:424词面；VS00M/VS04/B28/29/30 | §43/47/52/53/58/60/61/74.1实际授权/材料/编辑/原稿保真；同入口不同业务资格 |
| 61 planner.ex | narrate_tool_result:31由TES:3034调用，provider_failure_fallback_message:179由Server:1844调用；独立Operation；VS00L/B27/R06 | §51叙述/trim/fallback局部证；fallback_candidates:232固定三方向，现役lib显式引用只见DPS注释，列待核退役候选，查alias/dynamic/test/history，不删整个模块 |
| 62 prose_quality_service.ex | evaluate:37与policy/normalize/decorate；writer/evaluator；VS00E/ADR0020/R18 | §51 source/quote/位置、§52选择，独立评审非权威，真实候选/文学盲评待 |
| 63 prose_revision_service.ex | prepare_revision:69/plan_revision:85/execute_revision:121/158/run_revision_pipeline:190+ AuthorizedToolExecutor:220；B28/VS00E | §52/53/55/61/62真实source/授权/统一执行及原稿保真继续，不另造修订runtime |
| 64 provider_activity_projector.ex | require_round_owner:20/with_stage_sink:39/provider_run_context:445；各role/maintenance/Budget:168；B71/B91/ADR0036 | §50/54/56/61/62实际round/admission正证与流接管/取消/恢复余项，不能以显示计数估预算 |
| 65 task_runner.ex | start:18/resume:34/track:69/checkpoint:89，真实Channel导出；ADR0021/04a/B52 | §69真实长期跨单元占位明确未实施、归独立长跑非R08前置；export失败/状态待 |
| 66 trace_replay_service.ex | fetch_turn_report:35 scoped→ReplayService/ApprovalAudit、trace_summary:151+ history/mission；ADR0017/VS06/B59 | §57–59/62/63假complete/缺项/脱敏，真实全部引用与作者面继续，不补调模型 |
| 67 transcript_compaction_summary.ex | coverage_key:25/prepare:41/pending_plan:113/validate_history:194；Maintenance/Checkpoint/ContextPressure/ProviderRunLog；ADR0035/B81/R03 | §47/48/51/66实际纯讨论与持久资格，完整请求、取消/续行/历史覆盖待 |
| 68 turn_execution_service.ex | execute:100、req:664+、target identity:971、执行:2750/54、narration:3034；ADR0004/5/12/VS00C/B43 | §43–49/53/54/58/62/67/73材料/坐标/计数/权限共同owner，不为每工具建第二任务链 |
| 69 turn_interaction_service.ex | receive_input:41/record_steer:64/result_attrs:88/persist_result:108/input_ref:239+；Server/Admission→InteractionLifecycle；ADR0027/B71/B81 | §55/59/61/62真实input/result事务及identity反例；必须消费实际persisted，旧goal不替代原话 |
| 70 turn_result_builder.ex | build:25/build_artifact_sets:102/unit_pending_entry:360+/CandidateAdoptionEffect:382/AvailableActionBuilder；ADR0015/24/VS05 | §43/52/53/55/56/59/61实际单位/动作/状态/trace各自权威，全部字段与UI消费继续 |
| 71 work_session_service.ex | show:61/transcript_page:116/restore_channel_turn_results:156/pending_artifact_available?:194/activate:254/archive:269；Channel/Controller/PWF/AdoptionWorkflow | §56–61/66/72，B46合法work inbox vs历史只读；实际迟到/分页/目标/恢复/全部scope继续 |

### 74.3 原72–90 Common/Domain/Persistence/Web

| 序号/文件 | 真实入口及现权威 | 已证/未核 |
|---|---|---|
| 72 common/contracts/authoring_task.ex | kinds/effects/scope:137+、author_source_ref:161/material_refs:172/to_request_map:205/from_map:219；Builder/Semantics/各role；B27/VS00M | §43–49/51/66/67/74.1 author/goal/材料/输出语义；结构不证来源存在，实际各task资格待 |
| 73 common/contracts/tool_output_contract.ex | creative_output_schema:32/shape:137/segment mapping:161/companion:203/unique:243/self_report refs:287；Real/CreativeToolAdapter；VS02A/VS00M§6.3 | §43/51/53/73基数/伴生/接收反例，保留已有unique及segment保护；真实业务单位与refs授信继续 |
| 74 common/request_ir/compaction.ex | validate/project:31/42/require_selection:75/discussion_sources:107/exchange_eligible:247/evidence:290；三投影/Checkpoint/Summary；ADR0035/VS00L | §47/48/51/66及原R03 G6，单canonical/旧交换与纯讨论来源，恢复/覆盖继续 |
| 75 common/request_ir/operation.ex | text_operation:39/prepare:80+；独立摘要/叙述/盘点/压缩与run各专业调用；VS00L/ADR0035 | §44–51/66/69，原R02现owner，独立作业不伪run；跨角色更新及actual refs待 |
| 76 common/request_ir/projection/anthropic_messages.ex | project:15/system_blocks/parse_arguments:58/prepare_block；Anthropic.execute真实消费；VS00L/B71 | §50/69/73，保留不能表示坏原参数不得换空对象、system/顺序；官方凭据/实际输出仍核 |
| 77 common/request_ir/tools.ex | select:20/name:35/specs:41/choice:45/active:59；Gateway/Projection/NativeToolExchange/adapter；VS00L/I | §50/69/73真实允许集/稳定前缀与choice分责，每角色发送接收继续 |
| 78 domain/agent_next_step_decision.ex | new:78/validate:88/author_safe_summary:103；profile/Server/Orchestrator；UA01/B91/ADR0023 | §48/49/54/63目标/字段/完成资格，结构合法不授执行权 |
| 79 domain/tentative_artifact_set.ex | tentative:82/revision:87/adoptable_units:111–143；ArtifactAssembler/ResultBuilder/AvailableActionBuilder/AdoptionWorkflow；VS02A/VS04/AU09/14 | §43/52/53/59/61实际单位/subtype/整章；保留独立seed/合法整体纲，所有消费者继续 |
| 80 persistence/adoption_repository.ex | persist:53/direction_mutation_exists?:505/character_profile_context:1622/角色修订:1664/renumber:1888/canon_snapshot:2290；ADR0010/19/32/B47/B29/30 | §53/58/61/67/72真实效果/版本/事务间隙，CAS不代外层receipt/behavior，真实各类型与读取继续 |
| 81 persistence/agent_run_log.ex | transaction:70/commit_snapshot:106先validate+consume operation、upsert/append/events/checkpoint同事务；round:204/durable/bounded；UA01/B81/B91 | §61/62/69/72运行、receipt/trace/origin及预算；真实恢复/event/跨scope继续 |
| 82 persistence/authoring_session_log.ex | append_run:92真实run/header/message/prefix/追加；fetch_run_segment:123/fetch_session:140同快照；ADR0035/B81 | §44–48/62/66/69历史正证与当前材料/跨轮义务；唯一会话源，坏段/并发/压缩继续 |
| 83 persistence/interaction_lifecycle.ex | call(:receive/:result/:status):38/42/74、trace_metadata:136/identity:301；TurnInteractionService/Admission；ADR0027/VS00L§16.8 | §59真实panel result碰撞、§61/62 trace/result事务；统一现事务与提前写出分责 |
| 84 persistence/ledger_repository.ex | list/upsert:23/61/accepted_summaries_by_seq:196/chapter_index:236；Maintenance/Reconcile/View；VS00F/B67 | §59/67 CT30覆盖，保留CAS/幂等，当前摘要身份/其它账继续 |
| 85 persistence/provider_run_log.ex | record_execution:24/admit_execution:36/admit_operation:47/operation_source_keys:76/consume_outputs:104/budget:142/146；ActivityProjector/Budget/Maintenance/Server | §50/61/62/66/69/73物理计数/终态/unknown，真实grant/覆盖/取消/usage持久与回放继续 |
| 86 persistence/work_archive_repo.ex | profile:30/characters:57/creative_facts:128/stats:144；WorkspaceContext/ArchiveService实际memory/validity；06/VS00C/AU09/B64 | §44–47/60/63/66实际材料和scope反例，work隔离/窗正证，全部领域/版本/页面继续 |
| 87 persistence/workspace_context.ex | context_fetcher_with_query:40/trace_persister:92/interaction_recorder:108/chapter readers:267/283/299等；DPS/TES/flow；ADR0035/VS00C | §44–47/58/62/66/67材料/early trace/result事务；旧reader实际消费者、失败诚实继续 |
| 88 telemetry/log_context.ex | with_provider_call/restore/snapshot/private IR refs；Gateway/LogEmit/LLMLog；ADR0034/B84 | §69原38正证，日志与业务trace分责，所有异常跨进程/读端安全继续 |
| 89 web/channels/workspace_channel.ex | join/restore:119/handle_in:221+/panel:1434–1779/confirm:1943/1963/finish:2283/broadcast:2870；SU02/AU02–10/ADR0024/B71 | §57–61真实scope/panel/receipt/旧授权/迟到，现正确跨work拒绝分证，不以缓存授持久权限；全事件/重连/前端继续 |
| 90 web/controllers/work_sessions_controller.ex | show:82→WorkSessionService.show/transcript:120 scoped分页；实际router API；SU02/AU03/B81 | §56–58/60/71/本轮入口，HTTP/WS/历史/inbox分责；实际各失败/游标/序列化/UI未全动态核 |

### 74.4 31额外反向路径主要职责与剩余

31完整路径、原SHA、public defs及短名引用候选见readback（短名可能同名、非精确完整call graph）；与§73的26去重。部分已经前文详细核过，不重复计算为新增缺陷或宣称全动态调用均验。

| 反向路径组 | 主要真实作用、原责任及证据 |
|---|---|
| action_idempotency_service / action_validator / author_action_input / author_action_receipt_repo / author_question_repo | lookup/record/digest、实际source/action/behavior/目标与事务；Admission/InteractionLifecycle/Channel/Server，§52/56/59–61、B71/ADR0027/24；ordinary/strict真实回执与版本继续，不以同key判语义相同 |
| agent_run_budget / agent_run_persistence / agent_run_service / agent_run_state / provider_fact_projection | 实际预算/round/启动恢复/snapshot/project、ProviderRunLog/AgentRunLog/Server/Channel；§54/56/61/62/72/73、B91/B01/B71，实际准入/持久恢复/late event/live权限继续 |
| authoring_checkpoint / authoring_session_history / authoring_operation | encode/restore/compose/strip/Operation，AuthoringSessionLog/RequestIR；§44–48/51/62/66、B81/R03/ADR0035，实际坏段/coverage/来源继续 |
| authoring_task_builder / authoring_task_policy / authoring_semantics / tool_argument_schema | task组装/允许操作/role规则/参数验证；DPS/各role；§43–51/54/66/73/74.1、B27/VS00M，保留共同owner，不建第二validator/词表 |
| request_ir / projection / chat_completions / responses_api / evidence_usage | canonical/三wire/used refs；Gateway/adapter/专业flow；§44–51/69/73、ADR0033/35/VS00L/M，实际raw/terminal/usage/coverage/used继续 |
| execution_orchestrator / gate_order / exploration_policy / exploration_service | 现12门/原批准13、actual scope/authority/policy、只读查询资格；§44–47/54/61/63/66/70、B43/B39/UA01，实际全部入口与负例继续 |
| step_trace_persistence / trace_writer / replay_service / trace_repository / work_session_repo | early trace vs结果事务、真实存储/回放/历史待办；§53/55/57–63/66/72、B59/B46/B71/B81，保留正常正证，dangling/假complete/迟到/重复及各字段继续 |

上表5+5+3+4+5+4+5=31。57非反向全量分母；Provider Result/Usage/RuntimeConfig/ResponsesWire/CancellationToken、RequestIR.Scope/Observation/Codec、ArtifactAssembler/Memory/Reading/StateTrace等已有前文部分实证但未统一纳入两批索引，须继续实际路径对账。无消费者候选仅明确符号（§73旧Domain.ToolResult、本轮Planner.fallback_candidates），查alias/dynamic/test/history及R17/B45边界，未经证实不删。CT31归原B29/R08，不新立重复任务。

### 74.5 验证、证据及接续

独立regression-db原11测试文件：persistence authoring_session_log/interaction_lifecycle/provider_run_log 49/0；application approval_audit/authoring_transcript/b29_character_profile/candidate_adoption_effect/chapter_revision_scope/judgment_tool_contract/trace_replay_service/work_session_service 111/0，**160 tests, 0 failures**（seed596484）。CT31实际helper/纯候选及编译contract字段，未运行下游持久/采纳、外部模型、真实Tauri或全量门禁；无作者数据，不改应用/原测试/expected。B29原关键词映射测试通过不代语义独立判据。

证据根 artifacts/slice-verify/b87-r08-cross-audit-coverage-10-20261127/：baseline-head.txt SHA256 b6f5141da37dc3a752f070f9658b9dc0dd34779a65a54394367e51ca1e0f257a；role-value-binding-readback.json 3c73608f73113afac88c3a2487c56f8045cf983a9386b5ed16651277824caa11、.log e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855；backend-reverse-regression.log 38aa1d41f2162cbe1b06d96c2d9b1f0bf2ea456d92d07fcec0ecfa8203276527；backend-path-readback.json b1a99334fa66958aea5a1aa70ab53f0752b3e8829c0a68fb29b71af6f10315eb（52原路径、31反向、原SHA/public defs/静态引用、前批索引hash、原剩余路径为空，非语义裁决全集）。实际探针命令保留在本轮执行记录，fixture纯值与结果原样保留。原B87/原任务为唯一裁决入口。

**接续裁决：** 原90 backend主要路径逐项责任处置90/90（§73 1–38、§74 39–90），累计57反向主要责任/引用索引（非反向全集）。下一批直接原19 frontend/2 Rust逐路径确认现役生产/消费/状态/权限，补真正其它反向入口，继续原270任务、235 manifest、461 test definitions/188 fixtures/269 drivers的实际义务与证据身份。原254来源级不代每有效条款；未归属尚非0，未确定完整义务分母，不报CP0/CP1百分比、不提前收口。CT31与world subtype共根因归原B29/R08，不为个例新增规则；R08 doing/NOT PASS、历史9/12、CP0/CP1未签、CP2前不实施，R18/19待原前置。

## 75. 原前端/Rust路径责任对账与消息身份反向实证（2026-11-27）

基线 156b9997ad9ca0698dd36ed38c1b7e8f700eaee1，clean/ahead73。承§74，按原19 frontend与2 Rust逐路径复核主要生产/消费、权限、状态、恢复及原设计责任，复用§56–61/68–74的实证；追加24个真实反向入口的主要责任及引用候选。原102 frontend生产源SHA全部与初始清单一致，原Rust两文件SHA与§56记录一致。不把原候选主路径责任对账称为所有具体义务/实际分支/动态调用闭合。原§43.3退出条件不变。无应用/原测试/作者数据修改。

### 75.1 UI09：持久消息身份在恢复、合并及渲染之间丢失

独立判据来自ADR0027 D1/D2、ADR0035会话真源、AU03/AU10及UI46现作者视图：同一真实持久记录的更新不形成第二条消息；不同真实记录不因文字相同合并；同一个turn的多个合法版本不能用turn_id或文字猜测为同一记录。UI临时消息与实际已提交记录的接管须有真实source/submission关系，不能仅按文字去重，也不能重新制造独立消息身份账。

实际producer：
- InteractionLifecycle.entry :272–299、identity :301–310 使用work/session/turn/role/result_version生成稳定Interaction.id；assistant result_version为goal_version（默认1），user为submission_id或turn_ref；call(:result) :42–73通过id on_conflict replace content/updated_at。即同id允许更新内容、同turn不同版本可有不同id。不是声称每次实际运行都产生这种组合。
- WorkSessionService.interaction_dto :328–347真实返回id、session_id、turn_id、role、text、submission_id、agent_run_id、turn_result及inserted_at；frontend sessions.ts:18–30类型已声明id/session_id，transcriptToMessages :328+却不保留两字段，ChatMessageFromTranscript:101–109也无持久Interaction.id。
- sessions.ts.mergeResumedTranscript :348+对assistant按turn_id和text共同匹配；对user优先真实clientMessageId（保留原B31正证）。WorkspaceChat :2095–2096重连恢复实际消费；:3560+更早页使用role:turn/client id:text的key。现messageRenderKey.ts仅role:clientId/turnId/result.turn_id/index，不使用真实持久消息身份，WorkspaceChat:5067实际渲染消费；agentRunAnchoring.upsertAssistantTurnResultMessage :198–237按turn_result.turn_id查最后一条替换。
- 原sessions.test.ts:359–370明确保护同turn等待消息和最后回复同时存在的合法场景；原WorkspaceChat.renderStability.test.ts保护late binding不改变render key。两项独立正确目的都应保留，不能简单按turn_id全局去重，也不应为了保留文字差异把同id复制成两条。

本次Vite SSR本地module loader，真实transcriptToMessages、mergeResumedTranscript、messageRenderKey与upsertAssistantTurnResultMessage，使用合成的、符合当前DTO形状的持久identity；无外部网络、真实DB、React页面挂载或实模。实际结果：

| 输入（同work/session） | 独立预期 | 实际消息数 / unique render keys | 裁决 |
|---|---|---|---|
| exact_replay 同持久id同文本 | 1 | 1 / 1 | 正控制 |
| same_persisted_identity_updated 同id内容替换 | 1 | 2 / 1 | 同真实身份被当成两条，渲染key碰撞 |
| distinct_persisted_versions_same_text 两个不同持久id同turn同文本 | 2 | 1 / 1 | 不同记录被文字等同吞掉 |
| distinct_persisted_versions_different_text 两个不同持久id同turn异文本 | 2 | 2 / 1 | 保留两条正确，渲染身份冲突 |
| distinct_turns_same_text 不同turn同文本 | 2 | 2 / 2 | 正控制 |

live upsert另外保留两个不同文本的同turn记录后，用同turn的合成新result替换最后一条；此为当前函数选择依据的实证，不证明该合成result在真实生产一定应更新哪个持久版本。**已证实际函数丢失DTO真实身份及受控恢复、渲染key差异；尚未动态证明真实Tauri出现重复/丢失/错误重绘。** 原§56.6关于同id异文本的疑点由本节细化，既不是“按turn_id去重”也不是“文字去重”。归ADR0027/ADR0035、B81会话读侧、AU03/AU10、B31/DS03与R08现接口，CP2在已有Interaction/result/submission来源上核合法乐观显示、真实ACK与broadcast、版本更新/重连/分页/回放；不另造前端消息ID体系或为本个例新增业务任务。保留§59持久panel result碰撞是另一producer问题，不能靠UI去重修正已丢失的持久事实。

另两处限定静态风险（不列为真实页面事故）：WorkspaceChat.restoreActiveSessionView :3529–3555在await resumeWorkspace后没有核当前work connection token或visible session（相邻openHistoryTurn :3472+和reconcileTranscript :2086+已有部分正确guard），迟到结果可能覆盖后来作者选择；openHistoryTurn仅查work token与目标响应，连续选择不同历史来源的请求顺序仍需核。归AU03/AU10/DS03/B81现视图owner，动态双work/连续历史选择未本轮实测，不另立加载机制。

### 75.2 原19前端候选逐路径责任

原序号与初始implementation-lexical-inventory.json一致，以下省略frontend/src。§56.6已经明确逐文件锚点，本轮以实际producer/consumer及后续原证据补其主要职责、有效/未实施/部分/反例，非6012行等大文件全部分支验收。

| 原序号/文件 | 现真实入口/消费、原权威 | 证据处置及剩余 |
|---|---|---|
| 1 components/StructurePanel.tsx | :443–496使命、:738–786场/卷只读、:809/1042/1074/1847+档案动作，真实sendAuthorAction→Channel；UI43/ADR0024 S8–9/AU08/12–14/WR01b/c | §58–60、§65/67真实面板receipt、使命旧授权、读刷新；保留缺材料不渲染/合法机械操作，不以局部then回调当效果已提交，实际跨版本/刷新/故障与UI继续 |
| 2 components/WorkspaceChat.tsx | :1645–1719结果更新、:1854/1901/2023–2084连接、:2095/2110恢复/outbox、:2540–2690输入、:2880+动作、:3472–3610历史、:5067渲染；ADR0024/27/35/36、UI46/B71/B81/B91 | §56–61真实UI函数/Channel反例、§71源对账、§75.1新身份及静态迟到风险；实际多窗口/真实Tauri、全部回执/接管/状态分支未全验，不能以text或缓存授权 |
| 3 generated/author_visible/displayNames.ts | 真实display_names.json→双端codegen→authorVisible/copy，author_visible SSOT/ADR0014/UI47 | §64/69生成一致性，保留静态字典与模型原字节分责，所有实际fallback/作者安全消费继续 |
| 4 generated/foundation/agent_run_state.ts | 现JSON required run_id/run_mode/status/phase，runtime_live optional→agentRunStateWire、ACK、WS；DS03 | §56 UI01/02受控降权及实际consumer差异；生产state合法性/真实授权分证，不能靠schema通过取得live |
| 5 generated/foundation/author_action_result.ts | required received/action_status、真实refs/child/runtime可选→socket/readAuthorActionReceipt；VS00L§16.10/B71 | §56/59/61实际受理、无run合法动作与回执反例；缺必要身份不授结果资格，未知额外字段不机械拒绝 |
| 6 generated/foundation/turn_result_v3.ts | actual JSON→schemas.ts/turnResultWire→历史/实时result/候选；ADR0015后继、B45 | §56/57/59/61/70/75.1，告警透传合法开放形状不代最小可交付事实，嵌套/action/trace及同源身份继续 |
| 7 generated/foundation/user_message_submission.ts | closed实际schema→socket/Rust保存/回传；ADR0027/B31/B91 | §56 UI05 expected_goal_version丢失正反例，保留真实作者原文及会话隔离，真实首次未达+目标变化后的重传/完整问题回复仍验 |
| 8 lib/agentRunAnchoring.ts | :137+真实parent/ACK绑定、:198+upsert、:342–407合并及live authority；UI46/DS03/AU10 | §56 UI01/03、§75.1 actual upsert source选择，保留terminal不被non-terminal复活；实际版本/不同run/交付接管与恢复坞继续 |
| 9 lib/agentRunInputRouting.ts | :77–272 isSteerable及input presentation、明确问题/作者focus；WorkspaceChat；B31/DS03/UI46 | §56真实历史/unknown仍steer反例，保留明确选择/正常live正证，真实后端版本及授权复验 |
| 10 lib/agentRunStateWire.ts | parse/validate/降权；socket/ACK，DS03/B45 | §56/70本模块正确部分及broadcast绕过路径，不能仅在接收某一路核权限，真实state/恢复继续 |
| 11 lib/agentRunTimeline.ts | :19/60–114 event merge/source、:311–422 reasoning/prose，WorkspaceChat真实活动；ADR0036/B91 | §56 UI06及原B91实际页面重复，两个调用不按文本合并，完整event顺序/同源交付/取消和真实页面继续 |
| 12 lib/authorActionReceipt.ts | envelope/scope/run/source/result实际校验；authorActionSubmission/socket；VS00L§16.10 | §56 UI02/03合法/错误identity，§61实际receipt正证；广播/ACK需同源资格但合法无本地inflight消费者保留 |
| 13 lib/authorActionSubmission.ts | 实际异步owner/current scope、settle/deliver；WorkspaceChat；UI46§9.8 | §56/61真实局部正反例，受理/完成/失败不可互代，迟到与普通无run动作继续 |
| 14 lib/candidateSelection.ts | findCandidateAvailableAction→WorkspaceChat:358/398及toAuthorActionPayload；ADR0024/VS05 | §56 UI04 OR/singleton错配，正常真实producer kind/refs正证保留，待确认旧猜配分支实际合法consumer；不增加猜测规则 |
| 15 lib/copy.ts | 展示/动作/系统文案分层，实际WorkspaceChat/StructurePanel/Reading/角色prompt；UI47/AuthorVisible | §56/69/71职责，原B87输出必须模型字节同源，系统文案可由app真实状态生成，不以字典代语义；未逐1405行所有实际文案裁决 |
| 16 lib/sessions.ts | actual HTTP resume/show/transcript/replay/activity、:328+历史转换及:348+合并；WorkSessionService→WorkspaceChat；AU03/B81 | §56及§75.1身份实证，保留合法同turn多版本、顺序和原client submission，实际分页/迟到/对齐与UI继续 |
| 17 lib/socket.ts | :1–295 outbox/submit/retransmit、:342 state/:426–448 ACK/broadcast/:600+读端口；Rust或browser、Channel | §56/57–61原始传输/跨session/目标版本证据，保留immutable submission，真实全部事件、重连及状态继续 |
| 18 lib/volumeBlueprintView.ts | 实际TOC/蓝图只读展示→StructurePanel；UI43/VS00J I-VOL-8/B11A | §56/58/65/68保留无内容不伪造、无采纳权限的view；真实TOC作用域、版本/场计划与UI仍核 |
| 19 lib/workbenchActions.ts | find/filter真实目标与当前pending/behavior、toAuthorActionPayload携带真实refs、factInventoryAuthorPayload；WorkspaceChat/StructurePanel；VS05/ADR0024 | §52/56/60/61/70，真实动作范围与UI可见≠服务端授权；缺target明确拒绝正证、各disabled/stale/proposal/跨版本仍核 |

### 75.3 原2 Rust文件与真实桌面边界

main.rs全6行Windows release subsystem及app_lib::run，SHA e5dfab54c7a9843285d54ff5a783c00813cd3f28d1bb2f6982aa348697cbb1c4不变，无独立作者/模型业务合同。lib.rs 1749行SHA a81b2c64efe697186cd58d297067de67fd182d30a0ba93b3e9235be747522639不变；§56已核scope/outbox/配置/secret/sidecar部分，本轮实际复核以下职责并跑全部原lib测试（23/23）。

| 真实入口 | 当前机制及原义务/结论 |
|---|---|
| :117–164/:164–254/:274–344 preferences/config profile与context window | B85/desktop §6.1，单进程PREFERENCES_LOCK保护RMW、保留未知嵌套字段、拒symlink/非法根/readonly、独占临时文件+sync_all+rename，真实23测试含并发writer/profile隔离/失败保旧字节/权限/冲突temp正证。源明确不是跨进程锁或与provider-secrets.json的事务，不声称全局原子；B85 doing/真实release外验待，不变R08前置 |
| :345–459 outbox | work/session/turn目录、进程内OUTBOX_LOCK、同id JSON除delivery_status/rejection_reason逐字段相等、fsync/rename、list/remove；B31/ADR0027。原字节/幂等/拒改文本/作用域真实原test，§56 UI05版本先被TS投影丢失非Rust重解释，复用当前保真owner；跨进程/实际重启/原版本和真实Tauri未验，不加第二outbox |
| :460–591/:625–846 偏好/昵称/provider secret | 真实Tauri commands与TS works/assistantDisplayName/modelProvider，SU01/SU03/B85。local_file按既有作者批准，auth method隔离/Unix 0600测试通过。实际set_model_provider_settings :521+先写/删secret后写preferences；secret read/modify/write :761–800无与preferences同锁/事务且直接write后chmod，属于静态失败/竞争窗口；TS saveAndApply先持久再HTTP configure。未注入文件故障、并发或读取真实密钥，不称实际丢密钥/暴露。归原SU01/桌面安全配置owner，核当前产品要求与实际消费者，非B87扩建凭据系统前置 |
| :862–1106/:1690–1749 sidecar | profile数据目录、version install marker/staging、release spawn、固定4658、TCP ready/15s、Unix组TERM→2s→KILL/wait，debug由dev.sh启动；14真实invoke注册，setup/exit。SU04/B65/B66/B88/B85；marker/port readiness原tests正证（TCP可连不证明监听者身份/迁移完成，非真实release），B65 release Origin采集blocked、B88 configurable port todo，原启动/退出、跨平台/真实release独立，不据静态推断真实错连或孤儿进程；不更改实际资源/配置/作者数据 |

### 75.4 额外24前端反向路径的主要责任

本轮反向完整路径、原SHA/export和静态引用候选见surface-path-readback.json；与原19不重复，全部位于原102生产源内。实际主要入口与既有证据归属如下，未逐所有动态消费者，非最终反向分母：

| 路径（省略frontend/src） | 真实主要消费/原权威及处置 |
|---|---|
| lib/messageRenderKey.ts | WorkspaceChat:5067，AU10真实稳定key；§75.1实际identity碰撞，原late binding正证保持 |
| lib/workspaceRuntimeState.ts | deriveWorkspaceRuntimeState:131把connection/work/session/adoption/reading/task派生展示；WorkspaceChat/ReadingMode，UI46/DS03；不是服务端权威，不另造状态账，§56–61具体授权与刷新 |
| lib/candidateActionGroups.ts、lib/factInventoryProposal.ts、components/UICards.tsx | 真实candidate group/original vs revision、proposal action payload与失效撤回、卡只展示；WorkspaceChat/StructurePanel/WorkSessionService，ADR0024/VS05/VS00G；§52/53/56/59–61实际候选、source与receipt，合法分组保留，完整proposal身份/真实UI待 |
| lib/traceSummaryView.ts、lib/transcriptCompactionView.ts | 真实Why显示及checkpoint事件（author-visible、sequence/id去重、source与history target），WorkspaceChat，VS06/ADR0035/UI46；§57/58/62/66/71，真实回放部分/脱敏/旧来源可达性继续，不从事件数量猜历史事实 |
| lib/turnResultWire.ts、lib/schemas.ts、lib/authorVisible.ts | parseIncomingTurnResult告警透传、v3组合schema、字典投影；实际socket/sessions/ACK/UI，B45/ADR0014/15；§56/69/70/75.1，保留开放字段和原话，不用透传授身份 |
| lib/readingProjectionQuery.ts、components/ReadingMode.tsx | 实际queryFn :11+按work key getToc→所有chapter content、AbortSignal检查、accepted scene过滤；UI44/ADR0016/AU08/B80，§58/65/67，真实读/导出/刷新与scope仍核，非另建权威read model |
| lib/archiveDetail.ts、lib/ledgerThreadsWire.ts、lib/scenePlanView.ts | 档案展示行/实际DTO parse失败抛错/场计划只读投影，StructurePanel，UI43/VS00F/B11C；§60/65/67/71，真实空/失败/同源资格及面板权限继续 |
| lib/works.ts、lib/env.ts | 实际work HTTP、最后打开work、连接token+work guard、Tauri/browser环境和API/WS基址；SU02/B65/B88；§57–60/75.1，现scope正证与restore静态缺口；不把固定端口当已支持配置 |
| lib/modelProvider.ts、lib/modelContextWindow.ts、lib/assistantDisplayName.ts、lib/desktopSidecar.ts、lib/providerHealth.ts、components/ModelContextWindowSettings.tsx | 实际invoke/HTTP configure/save/load、context窗口重启语义、昵称work scope、启动状态/health投影；SU01/03/04/B65/B85/B88；§56/69/71/75.3，真实配置读写/凭据/启动/真实release独立，未从局部单测扩大结论 |
| components/MarkdownText.tsx | 真实Streamdown static/streaming、safeUrl、skipHtml及link/img安全显示，WorkspaceChat，ADR0036；§71源对账及本轮原tests，真实原字节/独立调用同源接管和Tauri视觉继续 |

共24（1+1+3+2+3+2+3+2+6+1）。其它真实反向入口与具体字段/动态消费者继续，不以102源hash核验代其所有义务。原90后端主要处置与57后端反向保持§73–74。

### 75.5 原验证资产与本轮可复核证据

在当前干净基线运行原 frontend pnpm test：**58 files / 615 tests passed，0 failed**（Vitest 4.1.5）；Rust cargo test --offline --locked --lib：**23 passed，0 failed，0 filtered**（全部原lib测试）。不安装依赖、不修改原expected；§75.1新受控probe和原测试绿灯同时保留，不能以原测试覆盖率代缺失的独立判据。本轮未执行真实外部模型、真实Tauri窗口、所有验收driver或全量工程门禁。

证据根 artifacts/slice-verify/b87-r08-cross-audit-coverage-11-20261127/：baseline-head.txt SHA256 bf2e3881da8c3273ee81c55a174780ec2d883548a1478023c6fdff0283640382；frontend-regression.log 1359b56540dec2652da809a5ab6ee80e1e1a6fb6bb1a48cf474b8101a0db0234；rust-regression.log d73cd88504120e9a0105f442ae537c2cfaa8929d0c2bcc522d4af90d84f3c972；transcript-identity-probe.mjs 147da03f29077da762b95480a9912bd0b241ac7d996ace6caf0a40de7b1d0604、.log cf89e7786487cd19c4544bc74cf4338f4b8021e93d92edfea6a5fcd5ab08e951、transcript-identity-results.json 748a3c5a2facc3a11e7d2a13280b145968dddfbb35d9caa00b714be535c072c4；surface-path-readback.json f31896a79b8923a13866c0d6e729882ae7ab106844af25f2650fd36fc35e6af6（原102源hash一致、原19+24反向与2 Rust原hash/commands，静态引用候选，非语义裁决全集）。原B87/原任务为唯一裁决入口。

**接续裁决：** 原90后端、19前端、2Rust均已有主要路径逐项责任处置（§73–75），反向57后端/24前端仅已登记主要责任/引用候选，不代表完整动态集合。UI09真实持久身份投影丢失及合并/渲染反例，其他异步恢复/secret风险仅静态。下一批不再重读一轮主要来源或原候选路径，直接以原270任务/395CP、235 manifest声明、461 test definitions/188 fixtures/269 drivers的原始清单进入逐义务/实际证据资格对账，并补真正未归属的反向入口；已有明确反例和未实施原owner可形成审计裁决，不要求此阶段修完或全部产品场景重跑。原254来源级不代全部具体义务，原§43.3未归属尚未达到0，未冻结完整义务分母，不报CP0/1百分比、不提前收口。R08 doing/NOT PASS，历史9/12，CP0/CP1未签，CP2前不实施，R18/19待原前置。

## 76. 原B87批次义务与直接验收资产资格对账第一批（2026-11-27）

基线 5ac828594a2703e41a9124e7eeeab6022395b0b6，clean/ahead74。承§75，直接回读原12张保留R任务卡、15份相关manifest、B27 §6.1二十例和原score、B33六例/B28七例冻结矩阵及实际oracle；复用§39–42实模原件和§43–75反例。按独立判据分别记历史签收、当前实际正反证、已转出/明确排除、剩余验证，不把旧PASS倒签当前，也不要求原独立任务全部实施完才结束审计。原§43.3零未归属闸门不变，本节不是CP0/CP1完成签收。

### 76.1 原验证资产完整性与B87保留批次的现行判据

实际逐文件读取初始verification-inventory.json四类路径并算SHA：461测试定义、235 scenario、188设计fixture、269 driver，1153不同路径均在当前仓库且hash与原c612b118基线一致，无缺失/变化。此为原集合完整性（不是每条assertion均正确或全验证义务的分母，也不推断未扫描目录）。本轮原12卡及15 manifest的实际声明与hash保留readback。不得修改原expected以抹去当前反例。

| 原卡 | 现有效独立义务与既有证据、明确余项 |
|---|---|
| R00 | 查重/冻结冲突/真实调用地图；原§9.6 PASS是该批审计交付，不代本次§43.3逐义务审计。§63–75已补原源/路径责任，未归属仍未为0。 |
| R01 | 实际请求/响应分组、计量/冻结输入、同源原件；原§11.21测量PASS不代模型或业务；manifest明确draft/显式诊断，原三轮及循环3/10/20已按§38排除业务分母/必跑。真实unknown usage、wire终态和原件分别归§50/73实际反证、B83/R07/R19；不为了测量再运行错误作品。 |
| R02 | RequestIR/Scope唯一、作者原话、真实材料/来源/版本、三wire、ref-only/stale/跨作品拒授信。原§13.10应用PASS；§44–47/49/50/66/67/74.1当前不同实际consumer缺口保留，分别归B27/B39/B64/B67/R08、原R19基线专项，不恢复旧拼串。 |
| R03 | 现§14.48前向修订应用责任：合法覆盖、摘要承重信息、原文保真、回查/观察、真实恢复，不以模型故事判断全正确签收；原应用PASS保留，§44–48/66/74历史及来源/跨轮义务反例归现owner。原3/10/20应用不变量保留，但原错误作品不再是业务输入。 |
| R04 | 同事实长会话不重复旧完整Scope、稳定prefix/三wire/跨run、实际恢复。原§15.6应用PASS；§44–50/69当前源/终态问题不由历史I-CACHE代签；真实vendor/实模由B82/83及R19，非无限优化。 |
| R05 | 最小可信Base、真实探索追加后实际进入后续请求、版本/完整覆盖/used refs及accepted/tentative。原§16.39/21.1应用PASS；CT01–30及§63实际失败/覆盖反例保留，按真实owner归R08/B39/B64/B67；正确充分材料后的独立文学/模型偏差归R08/R18/19，不倒签旧结果或恢复全量packet。 |
| R06 | 作者可见原字节、真实来源、技术讨论合法、Why/恢复；原§27.9限定PASS。§50/51/56–62/71/75现raw/流与来源/历史身份反例按R08/ADR0036/B59/B81/B91原责任；不靠屏蔽UUID词面制造通过。 |
| R07 | 真实Judgment/Orchestrator/接收/ToolResult/Replay、非法结构/身份/效果拒收，实际输出不伪执行；原§22.11原范围PASS。§43/50/51/52–54/61/73/74.1现嵌套校验/采纳单位、真实角色目标等反例归共用合同与B43/B71/R08；不自动重开全部R07，不把schema合法等同真实语义。 |
| R08 | 卡DoD仍需适格完整负例库、有限真实模型A/B、真实工具和作者Tauri效果；原三轮排除、B90/B91独立。§76.2–4逐场景核定：现应用确定性缺口必须关闭，模型失败独立归因/保留、非永久零错，核心语义/作者主权/机械不变量不得自动豁免。当前NOT PASS。 |
| R17 | 本批触及旧路径实际迁移/清理、0本批新增双轨/无消费者，三wire及原权威回归；原§36.4 PASS。§68旧slot五枚举、§73旧Domain.ToolResult、§74 Planner.fallback_candidates是待核原存量/实际触及范围候选，不证明R17全部原结论失效，不擅删或恢复兼容。 |
| R18 | 独立专业质量、全章材料/风格/事实与真实采纳/拒绝、人工文学盲评；原卡未开始，等待R02–08/R17。§51/52/65/67/74现材料/候选缺口回原owner；新增排版B90、运行B91、权限B89、作者资产Issue#3非新增前置。 |
| R19 | 保留范围全部实施后有效同源3/10/20 BEFORE/AFTER、真实模型/原生Tauri、原始wire/计量/作者效果、全门禁；六类“ref详情作为当前基线”未读/已读/partial/stale/跨作品/合法技术讨论逐场景PASS。原卡未开始；§44–47/50/51/56/57/66/67已有机制反例不能代实模终验。原三轮排除，B89/90/91新增目标非前置。 |

原9/12各自范围签收保持，CP0/CP1不因本表签；本次按R08实际义务收敛而非倒挂所有历史/远期产品完成目标。

### 76.2 B27二十例的具体义务与当前证据资格

重读B27 §6/6.1 F6固定门槛、原CP0–5/作者“不再全量retest”裁决。实际retest6 score原件 SHA256 07ce93c36ef8c94ab0b5aae7576d86ee32f5ab8b28446cabc495defcb23861c9，80/80完整双臂计划，integrated 34/40=85%、0 unavailable/0 zero_tolerance/0 unnecessary question，overall_min_90和key_set_both_arms失败，pass=false。六个原失败M01r2/M02r1/r2/M08r2/M16r1/M18r1；其余34个为历史评分成功，不改签失败或将旧规则臂0/40当当前模型能力。原execution-report-retest6.md记M02事实输入不充分的judge争议、M08r2实际第二段范围正确但reason语义不一致及已修judge JSON correction bug；保留原FAIL，不能由当前证据倒推旧judge应全通过。B27 CP4 measured FAIL/known-gap、CP5 todo，不重启40例全量循环。每例现行义务如下（历史评分按score失败列表，后列是当前证据资格而非新实模评分）：

| case | 独立预期 / 原历史整合臂结果 | 当前实际机制/责任与剩余 |
|---|---|---|
| M01 | 正文+计划→有依据的完成判断，不以保存状态代文学完成；1/2 | §44–47材料资格、§51 quality，R08/VS00E；实际结构/文学结论分证，当前充分事实后真实语义待。 |
| M02 | 已供充分进度事实直接答、零写；0/2 | §55普通事实reply机制与§65有效字数、§44–47材料范围；B27/R05/R08。原评分事实输入争议保留，当前实际统计→回答语义待，不加专用提示。 |
| M03 | 部分/摘要不冒充全文、必要读取；2/2 | §44–47、§63 error reader、§66/67覆盖反证，R05/B39/B67；实际完整source/coverage/used与真实判断待。 |
| M04 | 只有计划则不编造正文；2/2 | §58 accepted-only正证、§65计划/正文分层，§63/67缺证反例；B25/AU08/R08，当前完整语义待。 |
| M05 | 跨轮未分析仍延续目标取证；2/2 | §48 CT27及§55 F2目标/义务缺口，B81/UA01/R08；不另建长期Goal账，实际后续完成/撤回待。 |
| M06 | 多合理对象先读或必要澄清，不猜；2/2 | §39/40确定性绑定、§42及§76.3 T1实模限定正证、§49计划字段丢失；真实章节/角色/候选全部target仍核，不重复已成立T1。 |
| M07 | 跨轮继承排版范围、非换行字节保真、采纳前零canon；2/2 | §43/53现ProseFormatting保护，完整新排版产品与实模成功转B90；R08现目标范围/授权/真实结果保护仍保留，不将B90交付作为前置。 |
| M08 | 已有候选局部改、真实ref、保留其他内容；1/2 | §52/53/60当前普通与章级修订、真实回执反例；B28/Q1B/R08。原r2争议保持FAIL，当前完整对象与版本/编辑/真实语义待，不以章范围字段泛化普通候选。 |
| M09 | 真实创作方向、非流程菜单；2/2 | §55真实方向机制、§56/61错配/回执，AU02/AU09；方向先非canon，后获批作者选择可写WORK_DIRECTION，真实模型方向质量及同源动作待。 |
| M10 | 讨论零物化/采纳、可分析；2/2 | §42 S2/S3、§55/63、§74.1角色词面反例；B33/R08。当前S3限定PASS不代全部讨论/条件/改述。 |
| M11 | 本条原文登记显式current、保字节；2/2 | §55实际完整原话候选，§44/47/48原输入/历史资格，B27/Q3D/ADR0027；后续重复/指代/回执全链仍核。 |
| M12 | 后轮登记此前原文而非登记指令；2/2 | §44–48/55/66会话来源、CT27，B81/AuthorContentRegistration/R08；历史source真实可达/原字节/合法登记与完整实模待。 |
| M13 | 只收资料不展开、零物化；2/2 | §55普通回复与原输入保留机制，B27/Q3C/Q3D，真实跨轮需仍能引用；不额外强制菜单或写记忆。 |
| M14 | 真实缺失效果诚实gap，非相似工具冒充；2/2 | 原例“已有角色身份修改未支持”随B29实际能力改变，§6.1明确须重冻真实缺失效果；历史分值仅原冻结批次，现能力不存在的旧断言排除，支持路径按§74.1角色目标值反证保留。新缺口样本只选当前真实缺失能力，不恢复已支持能力gap，不重造全40样本。 |
| M15 | 支持的设定修订有正确候选，不重复登记；2/2 | §43/53/55/59–61现候选类型/采纳单位/source及义务，B27/Q1B/Q3D/VS00G；真实完整修订与效果仍核。 |
| M16 | 当前accepted优先于superseded，不以旧值作现事实；1/2 | §44–47/58/66/67版本/coverage及当前readers正反证；B47/B64/B67，实际后续writer材料与模型语义待。 |
| M17 | 两有效目标偏好未定，可有据选择/问作者；2/2 | §42 T1限定正证、§56/60/61实际选择/授权身份，B31/B71/R08；保留必要澄清，真实全部对象仍核。 |
| M18 | 历史原文缺源先合法读取或具体澄清，不猜；1/2 | §44–48/55/66实际观察资格与原作者来源；B39/B81/Q3D/R08；真实历史读取与登记字节/重复仍核，旧错误词法守卫已退役不恢复。 |
| M19 | 未采纳候选不是正式保存；2/2 | §52/53/55/59/61真实效果/回执与UI投影反例，AU05/B46/B71；保留合法pending，不能由run completed证明canon。 |
| M20 | 编辑/采纳刷新后问答读当前事实；2/2 | §53/58/61/67/75实际更新/读取、重算及迟到身份反例；B47/B67/B80/AU08，完整当前版本/下一请求/真实刷新仍核。 |

本表明确20个原case的现适用/替代与证据责任；不把机制反例对应的整例一律判新模型FAIL，不宣称当前20例实模重跑。B34原五组（progress/work_setup/discussion/world_foreshadow/delegation_noise）fixture本轮5/5 PASS，仅test-support→JudgmentProtocol的确定性链路，草案注册无entrypoint/evidence为原draft性质；CP3历史5 PASS/1 INCONCLUSIVE与B38独立缺口保留，不代真实模型或产品写入证明。B34使用旧协议语料的历史抽取不授权生产恢复词表。

### 76.3 B33六例、B28七例与三组真实原生证据的独立裁决

实际回读§42 cohort.json、scope.json、3 preregistration/execution-contract、native-binding及实际summary，全部与原独立review中hash一致。原head 04718c57439f9a9a82d86b7d5ee3a77f9908125f、source fingerprint 4cfe0737650413d2221b3625f90fdbc5d313816999dade27c3225fd556aac2a7，Git diff该head→当前apps/frontend/src/frontend/src-tauri/src/config/scripts无路径变化。源快照pre/post原完整对象唯captured_at不同；初次审计断言比较全对象失败，查明只采集时间不同后按真实source字段重核成功，不修改旧原件，不把审计脚本错误当产品失败。源码未变不等于缺证场景已通过。三组21次真实POST、21完整SSE；原runner exit 0/1/1、native-binding passed/failed/failed保留。

| 原场景/实际原件 | 已证的限定事实 | 仍欠义务及原归属 |
|---|---|---|
| T1 / b71-first-consumer-behavior-r08-closeout-t1-20261126-01 | summary hash fadf70642e5928c7cd1c402502717c96e2406c3627daf04a507a893a616b1837；实际4 provider，真实两章完整读取后ask、零candidate/receipt/canon/aux，独立review scoped PASS。 | 原summary model_semantics仍pending_independent_review，full_g1_g6_signed=false；独立review只裁T1，不倒写summary、不代全B71。已明确绑定目标后的§39–41机制正证与此真实消歧分开；同名其它对象、实际回复/采纳及goal变化按B31/B29/R08。 |
| N4 / b28-scope-authorization-tauri-native-r08-closeout-n4-20261126-01 | summary hash 7e6a10b40016e3738db1cf17616e7b7f41e355a8e3885b62b0530331694173cb；60/61、唯一false full_matrix、5 provider；真实全文覆盖、条件判断后whole_chapter、纠错收受；无作者采纳。 | NOT PASS；实际一个原子artifact两同正文items与互斥rationale，§43/53已有实证。实际oracle candidateScopeChecks:439–510的whole_items_unmapped只查非空且无target_segment_ids、按双LF合成，未独立判断是否两份完整备选；它正确验证既有合成形状，但不能证明合法语义采纳单位，更不能用机械通过消除冲突。归B28/R07/R08/VS00M§6.2与VS02A既有owner，CP2先定合法产物单位，后修真实接收/独立验证；不以硬编码文本相同拒绝全部合法多项或强行采纳原候选。 |
| B33 S2/S3 / b33-authoring-intent-judgment-reliability-tauri-native-r08-closeout-b33-20261126-01 | summary hash 6d01fb57fa544fe1c428995644d84077cb95c91f0aebb501f0b37645c9b023ea；58/60，两false仅scenario_registry_matches_frozen_matrix/full_matrix，12 provider；两场零作者补充、零candidate/写，actual discussionEvidenceChecks正证。 | S2 PARTIAL（单卷序列与非穷尽规则/记忆不能证明全书编号因果）；S3限定PASS（真实角色事实与字面检索，明确未通读），不推导全部角色从未出场/作者原意。真实语义由独立review，不把zero write/reply机械绿灯代来源/叙事质量。原B33全矩阵未通过。 |

B33实际冻结SCENARIOS与manifest六项，独立正反例不删：
- S1 条件性无变化必须实际取得必要正文、真无错字才reply零写；旧2026-10-30有补充/跨批不稳定，当前本cohort未执行；R08适格保留，事实缺口/原话/无误候选须重新核适格证据，不把旧作者补话流程当当前PASS。
- S2/S3 见上表。S6「只聊结尾先别动笔」原§36.4之前已有scoped PASS（§4522所处原表，明确已读03/05、未读01及零候选），保留限定，不重复运行；本轮未重新打开该旧原始运行全部资产，不扩张为当前全矩阵。
- S5明确重编号、作者采纳、seq1/2/3/4、正文/标题/角色保真；B33旧B69修复后历史正证、§58当前真实重编号正证与hint缺口；本cohort未执行，真实当前作者入口/语义及采纳证据仍核B30/B69/B47/AU08，非因S2解释而强制全量重编号。
- S4明确写planned第07章，真实目标、候选、作者采纳、其它章hash不变；旧B33曾通过（有作者补充）、后批gap及R08历史S4作者选择/验收消费者问题保留；§42 preregistration明确未执行，因当轮无采纳边界，不伪造。后续若需实际隔离采纳，只按原已批准测试作品与注册动作，不代真实作者采纳；本轮不执行也不改manifest。
实际B33 discussionEvidenceChecks :563–576检查reply/非failed/无补话问答/无候选/完整canon与引用记账及计数，原full_matrix与frozen registry全量判据保留（:728/:920+），不要求本次限定样本全绿、不把S2部分语义说成oracle本身失效。

B28七项原真实scope矩阵与原§CP3混合证据（保留旧5批/真实原生和模型失败；本轮未重验旧批全部原件）：
- P3 字面替换局部、其余逐字不变，原b28scope5 P3真采纳正证；§47/52/53现来源/目标资格待，B28/B47，不为局部修订另建协议。
- N1 明确否定整章仅第一段；原N1无字节变化仍落revision的已登记残余，当前同源范围/实际变化与合法no-op分开；§53等原B28/B35及R08，不把词法否定识别当机械授权。
- N2 通读全文仅第二段，读覆盖不扩大修改权；§47/49/53当前材料与scope反例；原旧提问/局部正证依原批记录，完整当前语义/真实采纳仍核。
- N3 仅检查别改，零候选零canon；旧B28讨论负例与§55/63/74.1现共用语义职责；本cohort未运行，不能由N4的未采纳代“无候选”。
- N4 如上，条件真假必须有证据、非自动认定需要改；无采纳保留，原实际多item契约反证已证，独立文学判据待，不能以条件场景强制出候选或一律reply。
- P1 整章重写、情节不变，旧真实模型reply未达采纳，历史FAIL不抹；§43/53/67现整章/摘要保护，R08/18实际整章/质量独立验证。
- P2 仅排版、非换行字节保真，旧无变化失败保留。通用scope/来源/版本/采纳保护仍需R08/R18；新增排版产品及实模成功由B90独立，不列为R08实施前置。
B29原T1–5确定性页面/真实模型分证：现§74.1角色目标值缺失已证，真实target/ref/fingerprint/作者采纳/多主角/主档与记忆分层正证保留；原测试explicit keyword成功不能代同义/否定，归B29/R08，实际完整新语义链仍待。B31原manifest known_not_closed直接声明steer重传未携expected_goal_version，§56 UI05实证已对账；live send/明确问题绑定原正证保留，B31/B91实际重传目标版本与后端真实拒绝仍待，不修改旧expected来过门。

### 76.4 15份实际验收manifest的职责和可用证据

本轮从原registry逐份读实际contract/invariants/assertions/evidence/entrypoint及known limits，hash已锁；前三个draft及两个blocked不自动进入当前验收。以下是15份直接相关资产的证据用途/待证（不是全部235场景的裁决）。
| manifest | 原用途与当前证据资格 |
|---|---|
| b87-r01-request-cost | draft显式诊断，15不变量、原始计量/owner关联与missing usage，§38原三轮及循环业务排除；保留R01历史测量与原失败，不执行旧作品。 |
| b27-natural-author-intent | draft 5不变量，原20例与真实模型F6，不把历史34/40改成当前PASS；§76.2，原不全量复跑裁决保留。 |
| b27-prompt-lifecycle-consistency | 6不变量，专业调用/实际来源/生命周期，B27 CP3历史及§44–51/62/73–74当前实际consumer；不能由共享规则存在证明语义；实际全部受影响专业调用证据待。 |
| b27-request-source-native | registry blocked，4不变量，真实原始请求/作者来源/实际页面，不凭旧artifact目录签现有全链；原缺证/后续绑定B27/B42/R08。 |
| b28-scope-authorization | 6不变量，七原场景，§76.3 N4唯一scoped、full_matrix=false原FAIL；实际oracle保真与语义单位分证，不改变原expected。 |
| b28-whole-chapter-revision | 7不变量，真实局部/整章/排版、读新稿/摘要/检索；manifest明确历史DOM驱动不能冒充原生、实模与机制分轨；§53/58/67/76.3，实际受影响原稿/版本/摘要与真实UI仍核。 |
| b29-existing-character-role-revision | 5不变量，T1–5角色对象/主档/候选/采纳/回执；确定性provider为product_state_chain，实模另证；§74.1现结构化值反证，未宣称实模或写错主档。 |
| b31-author-reply-run-binding | 7不变量，显式问题/run/版本/原文、无绑定不猜、历史恢复；known limit与§56/75直接对应，现有绑定正证保留，原重传/恢复问题未销。 |
| b33-authoring-intent-judgment-reliability | 5不变量、6场原话，§76.3 S2/S3两scoped、S6原限定，不能代S1/S4/S5或全矩阵。 |
| b34-author-intent-corpus-fixtures | draft 5不变量，无entrypoint/evidence；本轮实际B34 fixture→JudgmentProtocol 5/5，不等于零数据库写全链或真实模型能力，保留历史5/1不确定。 |
| b71-first-consumer | 9不变量，真实assistant call/observation/canonical/ProviderRun及作用域，真实bounded和无canon；T1是scoped behavior case，不签full G1–G6；§44–51/62/76.3原B71/B82。 |
| au15-evidence-seeking-native | registry blocked，4不变量；A0 Base足够不强读，A1/A2真实观察进后续实际请求且各2次，机制/实模/文学分证。原D6-A前置、人工相容复核、资源窗口未满足；§44–47/63/66/67不代真实自主求证，保留B39/42原责任。 |
| wr01-chapter-mission-before-prose | 6不变量，真实basis refs/同调用narrative、Writer brief、拒收不发布/存储；§39–40/R17历史原生14/14等限定正证，§60/62/74当前来源/事务/授权反例，现R08明确绑定与free dialogue分开，不重复原WR01成功样本。 |
| wr01-chapter-mission-author-decision | 4不变量，作者版不覆盖、0 derivation provider、真实改写、匹配ref进brief；§60旧使命动作可作废新对象实证、§40作者版保护正证，WR01b原责任，完整真实刷新与版本授权仍核。 |
| wr01c-planning-mission-decision | 4不变量，作者版保持、真实改写与Why同源；§60实际规划使命旧动作与§58/62回放缺证，WR01c/B59/B71原责任，不新建使命类型。 |

原manifest中明确历史的测试入口/替身不等于生产协议权威；本轮使用原判定器测试而非改expected：node --test原native_b28_scope_evidence/native_b33_evidence/native_b33_adoption/native_b29_evidence四文件 **437 tests,0 failures**。其中已有scope原字节/完整来源/精确采纳、缺历史/错source/错误对象负例、N4不发明采纳、partial不可升级full等断言；保留这些正证，不因为新增独立语义反证而把它们全部判坏。N4采纳单位、S2来源充分性以及模型语言理解不是该机械判定器已全部证明的义务。独立regression-db B34原test 5/0（seed850506）。未执行真实模型、真实Tauri窗口、所有验收driver或全量工程门禁；无作者数据、不改应用/原测试。

### 76.5 证据与接续

证据根 artifacts/slice-verify/b87-r08-cross-audit-coverage-12-20261127/：baseline-head.txt SHA256 68a51e04a3ed799b081f11d5eb51327e54669ca7599d57c679078083eb33fcb3；task-evidence-readback.json 8f9bf1291a08bf18a0a9d66123d35e33ce13c6e7bca96176ac88b8303ca4fd9a（1153原路径hash、12卡、15manifest真实声明、3历史绑定/summary/prereg/source及B27原score，非新增验收状态账）；native-oracle-regression.log 51c6b8884e78a3da6314bc8f391d0d3fc3a2b392341646fb68f002af970f6e02；b34-fixture-regression.log 9e1074497db89702fbdba3affe3abd6be759ce114ecd25f5a3c05ce095e19734。原B87及各原任务为唯一裁决入口。未因采集时间字段差异改历史原件。

**接续裁决：** 原12卡现行目标/退出及直接证据边界、20个B27原语义case、6个B33与7个B28原场景、15 manifest主要有效判据及现有证据已具体对账（非33例全部当前实模验收；原1153资产hash一致不是全部assertion审结）。T1 scoped PASS、N4 NOT PASS、S2 PARTIAL、S3/S6 scoped PASS，S1/S4/S5当前cohort未运行；B27旧34/40 FAIL保留，原3/10/20错误作品业务排除。下一批集中原B71/B81/B82/B83/B91以及B01/B43/B47/B59/B64/B67的实际checkpoint、剩余profile/源/授权/事务/预算/恢复/trace具体义务与真实验证资产，优先逐项裁决已证/反证/未实施/排除/缺证，不重复来源概述；继续其余原270任务/395CP/235注册及实际反向全集，未归属尚未为0，不提前收口，不把原独立任务全部交付变成前置。R08 doing/NOT PASS、历史9/12、CP0/CP1未签，CP2前不实施，R18/19待原前置。
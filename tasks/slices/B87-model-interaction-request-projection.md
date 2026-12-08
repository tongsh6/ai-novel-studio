# B87 · Issue #4 模型交互体系系统性重构

**状态：doing / NOT PASS（2026-12-08）**。本文件是 B87 唯一执行状态源；12 批中 11 批已按各自原范围签收，R19 尚未关闭。不把批次数当工作量百分比，不将限域签收解释为全部语义通过。

> **最新作者裁决（2026-12-08）**：历史版本配对 3/10/20 轮 A/B 测试退出 R19、B87 和 Issue #4 的关闭条件，不再恢复旧源码、等价前态、历史环境或隔离工作树，不转为延期任务，不标 PASS。历史原件与原失败保留。当前版本的真实多轮、上下文治理与同源计量、C9/ref、三 wire、作者权限、采纳、恢复、创作质量及原生桌面验收不退出。
>
> **作者收口裁决（2026-12-08）**：原 T7/T8 特定 EXITED 会话实体的再次续行退出 R19/B87/Issue #4 强制关闭条件，不标 PASS、不列延期任务、不为验收恢复历史激活功能。保留原始失败、授权精确修复及只读三 wire 证据；当前合法会话恢复、新会话隔离和真实后继创作判据不退出。剩余当前产品原生场景合并验收，不重复已证义务。

**当前入口**：[R19 执行卡](B87-model-interaction-request-projection/R19.md)；[NEXT](../NEXT.md) 只排期；[批次 README](B87-model-interaction-request-projection/README.md) 只维护共享执行协议。旧总文件完整历史见 [固定 Git 版本](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md)，不在活动计划累积执行日志。

## 1. 目标与设计真源

- 作者通过真实桌面对话完成查询、讨论、创作、修订及自主采纳，模型可按需探索并进行多步执行；应用交付可信材料、身份、权限与确定性动作，模型承担语义理解和创作。
- 唯一 canonical 会话历史与 RequestIR，三 wire 共享事实；当前事实、作者原话、历史观察、模型推断、实际执行及采纳各有明确来源。未读/partial/stale 不能冒充有效当前基线。
- 遵守 [愿景](../../docs/design/00-vision-and-engineering-roadmap.md)、[AGENTS.md](../../AGENTS.md)、[项目画像](../../docs/engineering/project-operating-profile.yaml)、[VS-00L](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)、[VS-00M](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md)、[ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)。收敛后实际实现为单主 Agent：AuthoringAgent、AgentTools、SessionHistory、RequestIR、AdoptionService；旧计划中的分层 flows、旧门禁和退役驱动不作为新实现义务。
- 不新增重复实体、平行状态、无真实消费者的抽象或历史兼容胶水；新设计先查重，作者数据和真实证据必须保护。先定义独立业务预期，再核当前实现；不靠改变断言、模型特例 prompt 或 UI 文本替换制造通过。
- 真实作者采纳、版本、作品隔离、目标范围、预算与失败恢复保持；不得用减少 Token 代替正确性或文学质量。当前窗口保留合法作者原话和未解责任，不为整理收益牺牲材料。
- 初始 JSON 候选评审输入见[退役前固定版本的模型交互候选包](https://github.com/tongsh6/ai-novel-studio/blob/92f1132a9afc53998c7ff1e45e522209078960b5/docs/design/contracts/model-interaction/README.md)（源基线 f13ff640，增量说明归该版本 integration-notes）；它不是现役协议或验收通过证据，不恢复已退役附件。

## 2. 批次状态与执行入口

| 批次 | 交付目标 | 状态 | 证据边界 | 历史定位 |
|---|---|---|---|---|
| [R00](B87-model-interaction-request-projection/R00.md) | 事实与契约审计 | PASS | 审计与归属完成；不外推生产实现。 | §9.6 |
| [R01](B87-model-interaction-request-projection/R01.md) | 可靠测量基线 | PASS | 测量工程完成；历史模型失败及缺失计量保留。 | §11.21 |
| [R02](B87-model-interaction-request-projection/R02.md) | 事实、作者原话与来源投影 | 应用范围 PASS | 来源至请求与页面链路；不代签独立业务语义。 | §13.10 |
| [R03](B87-model-interaction-request-projection/R03.md) | Checkpoint 与恢复 | 应用范围 PASS | 覆盖、原文与恢复消费者；历史实模 partial/缺证保留。 | §14.48–§14.52 |
| [R04](B87-model-interaction-request-projection/R04.md) | 唯一 Scope 与三 wire | 应用范围 PASS | 应用契约签收；历史原生 FAIL 和未观测项保留。 | §15.6 |
| [R05](B87-model-interaction-request-projection/R05.md) | 最小可信 Base 与按需探索 | 应用范围 PASS | F1 原生 binding 及工程收尾完成；不新增实模分母。 | §16.39、§21.1 |
| [R06](B87-model-interaction-request-projection/R06.md) | 作者可见表达 | 原范围 PASS | C9 原批及 WR01 原生、恢复证据已签；不代签当前 R19 C9。 | §27.8–§27.9 |
| [R07](B87-model-interaction-request-projection/R07.md) | 真实工具与接收闭环 | 原范围 PASS | 五场、取消与拒收终局独审；原工程门禁通过。 | §22.11 |
| [R08](B87-model-interaction-request-projection/R08.md) | 目标、范围与来源语义 | 应用范围 PASS（限域） | 作者 12-04 裁决；M02/M18 归 B27，Responses/Anthropic 实模缺证归 B82，旧失败/分母保留。 | R08 最终裁决 |
| [R17](B87-model-interaction-request-projection/R17.md) | 旧协议与重复真源清理 | 原范围 PASS | CP1–3、WR01 真实终局、恢复与工程绑定；不代签其他任务。 | §35–§36.4 |
| [R18](B87-model-interaction-request-projection/R18.md) | 长篇创作全链回归 | 应用范围 PASS（限域） | 作者 12-04 裁决；原长章/连续 native FAIL、文学收益及 I10 人工缺证保留。 | R18 最终裁决 |
| [R19](B87-model-interaction-request-projection/R19.md) | 当前最终实模、原生与质量门禁 | doing / NOT PASS | A/B 已退出；下列关闭条件尚未全部完成。 | 本文件 §3、R19 |

历史章节号均指向本文件底部固定旧版，不需重新读取全量旧日志。R19 的逐场景证据与未闭环事实由现 R19 执行卡记录，本表只维护批次级状态。

## 3. R19 当前关闭条件

当前以已收敛产品而非旧框架验收。B94 最新范围和 B96 已完成；方案 C 的真实 DB 与实际 Tauri/Splash 历史原文消费已通过；C9 精确局部机制取得真实模型/采纳/阅读/完整摘要独立正证。当前完整后端444/444（16ec3f30）；真实作者裁决反馈 CP4 PASS，CP5 4轮15次实模、跨会话真实采纳与当前会话旧观察退出/新事实正确答复已证，首次跨会话语义未完成及原生实际编辑/舍弃后模型消费缺证，PARTIAL；授权单库已回收。前端现役门禁已补齐（0a37d29f/d4dc497b，13文件93/93、typecheck/lint/build通过），ProviderSettingsDialog lint 修复、手动整理终态直接组件验证通过；弹窗实际生命周期原生补证待核，构建非阻断警告保留。ref 来源资格机制已获实际 SQLite 与7轮原生/Splash、14次模型调用证据，核心能力限域结案，历史作者表达 PARTIAL 保留。实际证据见 R19；Provider 请求/响应日志不冒充完整 HTTP/SSE 原始抓包。

| 必选义务 | 当前结论与下一步 |
|---|---|
| C9 局部修订（限域结案） | 2026-12-08 作者确认原7,000字重复样例退出强制验收，历史 FAIL 保留；现精确局部提案/真实普通采纳、未选字节与第二场版本、阅读及完整摘要通过，核心能力签收。修改后采纳原生缺证归当前整体采纳回归，不另开 C9 阻塞或延期任务；不恢复旧 B28-SCOPE，不宣称所有歧义语义通过。 |
| ref 六类（核心能力限域结案） | CP1–CP5 实际失效/重读、复用、同版分页与跨作品拒收获7轮真实证据，后端437/437；作者批准全局材料身份/称谓/内容/资格分离、Base与摘要来源修正，无库264/264。历史语义 PARTIAL/FAIL 保留，模型口误/技术称谓归真实创作质量；当前受影响DB集成归最终同源回归，不恢复旧叙事拒收及专用验收，不代签全部语义或原始HTTP/SSE。 |
| 原故障 T7/T8（特定实体续行退出） | 作者 2026-12-08 同意：原 EXITED 实体续行退出强制关闭条件，不标 PASS、不转延期。授权无效 checkpoint 精确修复、历史只读三 wire 6/6、原件及失败保留；现行合法恢复、新会话隔离与真实后继创作判据保持。不改 ACTIVE，不恢复历史激活入口。 |
| 手动整理与恢复 | 真实点击/净收益/唯一 checkpoint/重开/后继创作/旧现事实精确回查已证；重复整理 no_change/不追加 checkpoint 的数据库集成及成功/无变化/不可计量/运行中/只读的直接前端展示回归通过；仍缺真实 Tauri 终态与重复点击证据。无净收益/不可计量/运行中/中断不得虚假提交；保护原历史。 |
| 当前产品整体回归 | 复用有效 G6 与 B91 的实际共用证据，核当前连续多轮、真实三 wire、对象/版本/权限/预算、候选采纳/拒绝、编辑后采纳、真实作者裁决事实供给（CP4 444/444；CP5跨会话真实采纳、同会话裁决与旧观察实际wire已证；首次语义未完成、真实编辑后采纳/舍弃后模型消费缺证，PARTIAL），旧失效观察实际工作视图仅留历史凭证、事务、恢复/错误、流式及文学效果等独立义务；对源码变更做影响核定，不机械重跑已过场景。B91 独立完整验收不是本批通用前置。 |
| 最终工程与证据收口 | 已按现役 CI/lefthook/直接工程检查更新 quality-gates 的退役脚本引用，当前后端444/444、前端93/93及适用编译/架构/构建通过；仍核真实原生与模型场景、原始请求/响应、作者原文及计量，实际清理退役消费者，无双重真源。缺凭证不标供应商实模 PASS；必要缺口不代签 B87/Issue #4。 |

**优先顺序**：核剩余当前版本独立边界与最终核账。C9 与 ref 核心能力限域结案，原C9强制样例及旧ref语言拒收义务退出；保留有效判据和历史失败，不扩大为无限测试。历史跨版本 A/B 退出不影响当前产品自身的整理前后计量。

## 4. 范围、依赖与责任

- 保留 R00–R08、R17–R19；编号不压缩。B94 完整最新范围已 done，原 G6 对应证据归 R19 核最终源码。B96 完成，实际 UI 证据仍以当前真实桌面为准。
- B89、B90、B91、B92、B93、B95 各自独立，不能把其所有目标倒挂为 B87 前置，也不借 B87 结果签收其独立能力。
- B71/B81 为协议、canonical 基础；B82/B83 承接各自 Provider 实模、原始协议证据；R08 既有 B27 M02/M18 等转交、B82 未获凭证、R18 I10 人工质量义务仍按已确认范围保留，不重开已签批次或把缺证称 PASS。
- B85 模型窗口设置、B88 端口、B78 后端职责、B79 导入及 Issue #3 作者资产独立，不在本任务新增。B95 100/500 轮长期供给不是 R19 前置。
- 具体最新排期见 [NEXT](../NEXT.md)，真实依赖按现役实现和证据判断；本项目无历史兼容承诺，但禁止修改作者实际作品、未经明确授权建库或新建 worktree。

## 5. 最终验收及交付纪律

详见 [R19](B87-model-interaction-request-projection/R19.md)、[共享协议](B87-model-interaction-request-projection/README.md)、[quality-gates](../../docs/engineering/quality-gates.md) 和 [场景验收](../../docs/engineering/scenario-acceptance.md)。仅维护这些既有入口，不恢复 task_done/旧验收编排或新增专属框架。

- 按愿景 → 元原则 → 设计 → 任务 → 当前代码核对；独立定义目标/反例；检查新实体与现役消费者，实际淘汰无价值路径。必要实证未闭环不标 done。
- 原生 Tauri + 真实模型/真实工具/实际提交是作者可见验收，单测/替身是机制证据。对当前有效多轮场景冻结实际作品、输入、model/provider/effort、缓存、预算，核实际 Scope/历史/观察、input/cached/output（cached 为 input 子集）、TTFT/latency、误调用、引用、作者负担；不再运行跨版本配对 A/B。
- 真实请求和响应原件是独立审查对象，按 [VS-00M §6.1](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md) 追踪后续调用及作者效果；区分内部投影、Provider 实际请求/响应、传输、应用消费与原始 HTTP/SSE 证据。历史 §106 裁决可在固定旧版回查。
- 三 wire 确定性保真、适用工程门禁、无兼容债务与零越权；当前实模文学质量不能用计量或单次正确回答替代。按受影响范围复验；B87 的 11 批原范围签收不代签 R19。
- 保留历史 FAIL，退出/转交/缺证分别说明；不擅自改通过率分母。阶段提交不等于完成。仅当 §3 及 R19 当前有效 DoD 完整成立才关闭 B87/Issue #4。

## 6. 历史记录管理

2026-12-08 作者要求对总文件瘦身，原 8,483 行、2,097,531 字节历史正文退出活动任务计划。旧版完整原件已存在于远端分支的 Git 提交 **b73ae2c0961594c409bcb12e9fe060ec17f7ace4**，文件 blob **c884fdad1d7e87f301d182f1562656c7091c9a33**；[查看全部历史](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md)。不复制整份历史，不删除原始验收、作者数据、历史失败或各批任务卡。

需要原章节时使用固定版本（相对本地仓库亦可执行 `git show b73ae2c0:tasks/slices/B87-model-interaction-request-projection.md`）。历史内容只证明当时事实，不代表当前源码/任务状态。后续只更新本文件的当前状态/范围/决策/剩余责任；细节写回现有责任任务及必要证据文件，不在总文件追加逐轮日志或复制整份报告。

## 20. B87 与 B89 的范围拆分（2026-11-24）

作者已裁决 R09–R16 整体移交 [B89](B89-author-controlled-execution.md) A01–A08，B87 保留 R00–R08、R17–R19。旧范围与证据不改写；B89 暂缓、不反向阻塞 B87。见[历史 §20](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L3749)。

### 20.2 当前范围与依赖

以 §2–4、最新 R19 裁决和 NEXT 为准。原前置若已被后续作者裁决或实际架构收敛替代，不恢复历史实现；保留仍有效产品判据。

## 28. 排版与多轮多步的独立承接（2026-11-25）

[B90](B90-application-formatting-capability.md) 承接应用侧排版；[B91](B91-agent-turn-step-execution.md) 承接多轮多步、纠错预算与运行架构；各自独立验收，不成为 B87 隐性整项前置。B87 仍验证自己的实际运行和消费边界。见[历史 §28](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4384)。

## 34. 作者重新排任务顺序（2026-11-25）

历史裁决为先清理 R17，再按确证依赖推进 B91 CP0/R08，后 R18/R19。现 R17/R08/R18 已按原范围签收，当前仅 R19 做最终闭环；B91 独立并行。见[历史 §34](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4527)。

## 36. 作者确认提前 B91（2026-11-26）

先交付 R17 已验范围，具体运行阻塞由 B91 负责，不以整个 B91 或 R08 全语义作为 R17 普遍前置。原失败及缺证保留。当前顺序以 §3–4 和 NEXT 为准。[历史 §36](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4594)。

## 38. 作者纠正：交互结构诊断来源与业务验收分离（2026-11-26，当前裁决）

旧错误作品三轮及其循环压力输入只保留历史结构/成本诊断，不作为任何批次强制业务验收；不为诊断样本修改生产架构或补造新分母。2026-12-08 进一步退出 R19 历史版本配对 A/B；当前独立真实多轮、实际原件、当前产品计量与质量/安全判据仍有效。[历史 §38](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4663)。

## 历史章节定位

下列仅为仓库现有跨文档链接的历史导航，不是新的任务、状态、兼容运行机制或重复正文。未列章节仍在固定旧版全文可查。

<a name="9-r00-执行记录2026-11-13"></a>
- 9. R00 执行记录（2026-11-13）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L208)
<a name="94-r01-输入冻结与读侧证据"></a>
- 9.4 R01 输入冻结与读侧证据：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L270)
<a name="95-验证状态与恢复"></a>
- 9.5 验证状态与恢复：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L291)
<a name="12-跨任务登记更正rev-02-页面复验归因"></a>
- 12. 跨任务登记更正：REV-02 页面复验归因：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L683)
<a name="14-r03-目标判据存在性审核与实施记录2026-11-15asiashanghai"></a>
- 14. R03 目标判据、存在性审核与实施记录（2026-11-15，Asia/Shanghai）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L934)
<a name="1410-流式内容保真同源接管与-markdown-展示2026-11-17"></a>
- 14.10 流式内容保真、同源接管与 Markdown 展示（2026-11-17）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L1150)
<a name="17-r06-开始范围与实施裁决2026-11-21"></a>
- 17. R06 开始范围与实施裁决（2026-11-21）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L2595)
<a name="41-r08-收口补证与剩余实模执行前置2026-11-26"></a>
- 41. R08 收口补证与剩余实模执行前置（2026-11-26）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4699)
<a name="45-r08-交叉审计域1材料集合已设计未接通的盘点家族及连续性证据2026-11-26"></a>
- 45. R08 交叉审计域①：材料集合、已设计未接通的盘点家族及连续性证据（2026-11-26）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4840)
<a name="48-域②意图判断与计划首轮义务交叉核对2026-11-27"></a>
- 48. 域②意图、判断与计划首轮义务交叉核对（2026-11-27）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L4939)
<a name="104-cp3-s3-真实缺失事实进入第13道门及同源执行2026-11-27"></a>
- 104. CP3 S3 真实缺失事实进入第13道门及同源执行（2026-11-27）：[固定旧版原文](https://github.com/tongsh6/ai-novel-studio/blob/b73ae2c0961594c409bcb12e9fe060ec17f7ace4/tasks/slices/B87-model-interaction-request-projection.md#L8389)

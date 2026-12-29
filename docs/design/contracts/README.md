# Contracts — Contract Pack 索引

## VS-00M 配套审查材料

[VS-00M](VS-00M-model-interaction-request-response-contract-pack.md) 的历史附件 `model-interaction/` 于 `6ca95232` 退役；原字段字典、候选 Schema、合成样例与旧工具通过 Git `6ca95232^` 查阅。现役验证沿最新实际契约/入口执行，不将附件作为生产契约或 Frozen。下表旧 Frame/候选库存/Trace 等描述仅供历史追溯；是否仍适用以 [ADR-0037](../adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md) 及各契约最新裁决为准。

> 当前唯一 contract pack 目录。contract pack 是承重竖切面实现前的契约冻结文档，消费者：backend / application / domain / frontend contract 对齐。
>
> 不授权代码实现；实现须经对应 `tasks/slices/v3/` slice 与 ADR。

## 文档

| 文件 | 契约 |
|---|---|
| `VS-00-reply-only-contract-pack.md` | 纯回复主链（DialogueFrame + TurnResult + Trace） |
| `VS-00A-creative-exploration-contract-pack.md` | 创意探索候选方向回合 |
| `VS-00B-dialogue-context-grounding-contract-pack.md` | 带作品上下文回应（DialogueContext 最小来源） |
| `VS-00C-creative-context-assembly-contract-pack.md` | 创作上下文组装（分层 / 预算 profile / 省略可解释；上游 `../08-novel-element-model.md`） |
| [VS-00D-ai-guided-authoring-contract-pack.md](VS-00D-ai-guided-authoring-contract-pack.md) | §3 主创职责、[四层分工](VS-00D-ai-guided-authoring-contract-pack.md#longform-authoring-responsibilities)与[系统级指令定稿](VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions)。三层 Message 与 B27 共同语义见 §11。§11.4 与 ADR-0001 修订联合保留 primary frame，区分应用记录与未知模型判断。§11.4.1 核对共同输入载体，禁止额外分类调用，真实质量按 B27 §6.1。 |
| `VS-00E-prose-execution-quality-contract-pack.md` | 正文场级执行简述 + 独立质量评估 + 修订候选（ProseExecutionBriefV1 / QualityFinding / revise_from_findings；ADR-0020；CP0–CP3） |
| `VS-00F-five-ledgers-three-state-contract-pack.md` | 五本账（E33-E37）对象化 + 三态对账机制（LedgerEntry 信封 / 两级对账节拍 / 处置枚举；08 NEM-GAP-05/06；**Frozen**，M2 漂移实证拉动） |
- `VS-00G-fact-completeness-and-provisioning-contract-pack.md` — **Frozen / CP4b-2 core done, CP4 doing**：承重事实完备性与补全回路（承重事实清单 manifest/缺席守则/设计负债规则族/设定盘点/工作假定/全书骨架）；`fact_inventory_v1` 主动入口与选择性采纳核心链已通过真实 Tauri，当前沿 `tasks/slices/VS-00G-fact-inventory-run.md` 继续 finding 触发 A 与规划字段建议。CP5e 已有历史 Tauri 证据，当前 HEAD 复验与触发 C、works 级假定、记忆类富化未闭环。
| `VS-00H-system-identity-message-contract-pack.md` | 系统身份消息（**Frozen**，2026-10-21，CP1–CP3 已实现）：把 VS-00D §4.4 已规定但未落地的 SYSTEM 块具体化——身份文本唯一真源 / Provider Gateway 唯一注入点 / adapter role 渲染 / trace 只落 `system_identity_ref` 不落原文 / `Usage.cached_tokens` 可观测；不变量 I-SYS-1～4；承重入口 `tasks/slices/UA01-agentic-loop-prompt-hardening.md` T7 |
| [VS-00I-prompt-prefix-stability-contract-pack.md](VS-00I-prompt-prefix-stability-contract-pack.md) | 前缀基础 Frozen；B26/B27 静态 schema/动态事实边界、§7 I-CACHE-3 单调用语义与来源回归目标；旧 call1/none 断言仅历史。新守卫须实现复跑，不跳过或静默放宽门禁 |
| `VS-00J-volume-structure-and-blueprint-contract-pack.md` | 卷结构与卷级蓝图（**Frozen，2026-10-22，作者 B11① 开工授权按建议默认拍板，§9 四项可翻案**）：E14-E17 最小结构化槽（`volumes.blueprint` map 列）/ 卷身份 `(work_id,seq)` 与改名语义 / plot_outline 卷蓝图块产出 / 开新卷动作形态 A（复用 plot_outline + `volume_scope`）/ 6 个消费面 / 不变量 I-VOL-1～8 / 无蓝图退化等价；ADR-0028 Accepted 为决策记录（enforced_by 覆盖 CP0–CP5，长尾 gaps 登记）；承重入口 `tasks/slices/B11A-volume-blueprint.md`（**done，2026-10-22，CP0–CP5 全落 + 真实 Tauri au08 三轮扩展 PASS**） |
| [VS-00K-evidence-seeking-authoring-contract-pack.md](VS-00K-evidence-seeking-authoring-contract-pack.md) | 求证式创作（**Superseded，2026-10-31，替代者 VS-00L/ADR-0033；原 Accepted 记录保留**）：最小 Base / 模型请求观察 / 准备判断 / 证据使用；原则由 ADR-0033 §3 承接，契约载体迁移至 VS-00L；B39 重锚 B71 CP3/CP4，历史证据不删除 |
| [VS-00L-authoring-run-transcript-request-ir-contract-pack.md](VS-00L-authoring-run-transcript-request-ir-contract-pack.md) | 统一 AgentRun 原生多轮（**Frozen，2026-10-31，B71 CP1；ADR-0033 Accepted 目标方向的替换契约**）：Authoring Run Transcript / Request IR v1、消息/工具/观察/校验/候选/作者出口/checkpoint 语义、三类 provider 投影与能力门槛、六类黄金请求、逐条迁移映射；CP1 复核通过，旧 ADR-0030/0031 已转 Superseded；**CP2–CP4b 确定性实现与验收已完成（2026-11-03），实施状态与 enforcement_gaps 见 §17**；**2026-11-04 R1 请求边界/原生输入迁移已实现（已提交并通过确定性门禁，2026-11-04/05，见 §19）：实际路由单源、三投影原生消费、Stub 移出生产、`to_provider_prompt/2`/`from_legacy`/双身份比对删除**；**2026-11-06/2026-11-07 裁决 4 C（A1 定稿）：Request IR 契约族（含三类 wire 投影与能力事实派生）统一迁 `novel_common`，执行边界保留路由选择/传输/监督（见 §17 表末行）**；R2/Responses SSE、实模 CP3b、压缩前端设计授权与 CP5 收口仍开放 |
| [VS-00M-model-interaction-request-response-contract-pack.md](VS-00M-model-interaction-request-response-contract-pack.md) | **Proposed（2026-11-13 系统重审）**：基于现有 VS-00L/ADR-0035 的唯一 RequestIR/Canonical 主链做请求结构化投影、历史 Scope 合法覆盖、响应证据、能力/授权、作者可见字节与 clean 退役；应用软件设计原则、所有新实体先查重，**无历史兼容，不建第二事实源**。当前实施范围及各自唯一状态源：[B87 R00–R08、R17–R19](../../../tasks/slices/B87-model-interaction-request-projection.md)；原 R09–R16 的新增授权治理与可控自动工作转入 [B89 A01–A08](../../../tasks/slices/B89-author-controlled-execution.md)，明确重新排期后才恢复，不阻塞 B87。B86 C9 未解决缺口仍归 B87 R06。**已退役不符合现行结构的 reviewed-v1 示例 JSON**，不作为现役契约/实现输入。 |
| [UA-01-unified-agent-run-loop-contract-pack.md](UA-01-unified-agent-run-loop-contract-pack.md) | 统一 AgentRun 循环；§2.2 B26/B27 联合修订（2026-10-24 已接受，单调用共享入口已随 B26 CP2 实施）承接 J1–J4，含持久问题/空选项回复/身份与恢复、§2.2.3a 结果状态与重放、§2.2.8 现有承载/schema/消费者映射；QA/OUT 与页面证据见 B26 §14，文档不代表 B27 §6.1 语义验收 |
| `VS-01-execution-authority-contract-pack.md` | 执行权与降级确认 |
| `VS-02-tool-provenance-contract-pack.md` | 工具调用溯源（ToolRequest/Result/Trace） |
| `VS-02A-tentative-creative-artifact-contract-pack.md` | 试探性创作产物 |
| `VS-03-behavior-lifecycle-contract-pack.md` | 对话行为生命周期（ConfirmationBinding） |
| `VS-04-adoption-boundary-contract-pack.md` | 候选选择与采纳边界 |
| `VS-05-ui-roundtrip-contract-pack.md` | UI AvailableAction 往返 |
| `VS-06-replay-surface-contract-pack.md` | Trace 摘要与回放解释 |

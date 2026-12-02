# VS-00E — 正文场级执行简述与质量闭环 Contract Pack

> 状态：草案（2026-06-25）。
>
> 角色：冻结「章级方向 → 场级执行简述 → 正文生成 → 独立质量评估 → 修订候选 → 作者采纳」这条主链的契约与边界。
> 不授权代码实现；实现经 `tasks/slices/` 下 CP1–CP3 slice 与 ADR-0020。
>
> 上游：`../08-novel-element-model.md`（E18–E30 / NEM-GAP-04）、`VS-00C-creative-context-assembly-contract-pack.md`（创作上下文组装 + ReaderEffectBrief CP5）、`VS-00D-ai-guided-authoring-contract-pack.md`（CreativeDecisionPacket / brief / feedback_patch / 三层）、`../quality/31-novel-quality-gates.md`（Quality Gate 与 QualityFinding 设计）、`../domain/33-experience-engine.md`（E23–E30 场级 craft）。

---

## 0. 现状基线（以实际分支 `develop/dialogue-based-novel-workbench` 为准）

2026-06-25 CP0 冻结时已存在（代码）：

- `NovelDomain.ChapterPlanDirection`、`NovelDomain.ReaderEffectBrief`（章级读者效果，从 `ChapterPlanDirection` 投影）、`NovelDomain.WritingCoordinate`、`NovelDomain.MissingPolicyResult`、`NovelDomain.TentativeArtifactSet`。
- `NovelCommon.Contracts.CreativeRequest`：当时仅有 `request_id / tool_name / artifact_type / creative_brief / context_text / source_turn_ref / provider_hints`，尚未接入 `decision_packet` / `execution_brief`。
- `prose_writing` capability：read_scopes = `["author_text", "chapter_draft", "prose_style_guide"]`，write_scopes = `["prose_fragment", "scene_draft"]`，provider_dependency = `:llm_provider`。
- 正文链：`TurnExecutionService` → agent 侧授权工具执行边界 → `prose_writing_adapter` → `CreativeProvider.Real` → Provider Gateway。
- `CreativeOutputSelfReport`（writer 自报告，非权威）。

2026-06-28 当前实现事实：

- 已落地：`NovelDomain.ProseExecutionBrief`、`NovelDomain.QualityFinding`、`NovelApplication.CreativeDecisionPacketBuilder`、`NovelApplication.ProseExecutionBriefBuilder`、`NovelApplication.ProseQualityService`、`NovelApplication.ProseQualityPolicy`、`NovelAgent.ProseQualityEvaluator`、`QualityEvaluationRequest`、`QualityEvaluationResult`、`CreativeRequest.execution_brief`、`CreativeRequest.decision_packet`、`TurnResult.quality_review`、`QualityReviewCard`、`revise_from_findings`、`TentativeArtifactSet.revision_base/revision_reason/quality_finding_refs`。
- VS-00E 全部 4 个真实页面 Tauri 验收已闭环：`p1-prose-quality-finding-roundtrip`、`p1-prose-quality-evaluator-degrade`、`p1-prose-revision-candidate`、`p1-prose-quality-adoption-boundary`。
- `revise_from_findings` 当前链路为：作者 action → `ActionValidator` → revision `DialogueFrame` / 单动作 `MicroPlan` → `ExecutionOrchestrator.decide` → 带真实 `decision_ref` 的 `ToolRequest` → agent 侧授权执行边界 → `ArtifactAssembler` → sibling tentative revision `TurnResult`。修订 trace 默认 `replay_policy.recall_provider=false`。
- `trace_summary` 当前记录 `creative_decision_packet_ref`、`prose_execution_brief_ref`、`writer_provider_call_ref`、`evaluator_provider_call_ref`、`revision_provider_call_ref` 与 `provider_call_budget`，用于 replay 与 author-safe 解释；不把完整 prompt 或原始 provider payload 暴露给 UI。

剩余非自动化闭环：真实文学收益 I10 仍需人工盲评，不得用 fixture 或 deterministic validator 冒充。

---

## 1. `ProseExecutionBriefV1` 是什么

场级执行简述，是把**章级方向**展开为**逐场可执行的因果 + 情绪 + 信息 + 对话意图结构**的**设计态值对象**。它告诉正文 writer「这一章每一场要发生什么改变、由谁的目标和阻力驱动、读者与主角各自得知什么、情绪如何迁移」，但它**不是作品事实**，也**不是写后评价**。

最小结构（值对象，详见 §7.1 / ADR-0020）：

```yaml
brief_id: peb_xxx
brief_version: prose_execution_v1
anchor: { target_unit, chapter_ref, scene_ref, source_turn_ref }
chapter_context: { chapter_role, pacing_mode, reader_effect_ref }
scene_units:
  - unit_id, scene_mode,
    target_change: { type, description },          # 核心字段：场景必须改变关系/认知/目标/局势/承诺
    causal_spine: { goal, opposition_or_dilemma, turn, consequence },
    character_agendas: [ { character_ref, wants, hides } ],
    information_delta: { reader_learns, protagonist_learns, remains_hidden },
    emotion_transition: { start, pressures[], turn, end, residue },   # 状态迁移，非数字曲线
    dialogue_intent: { mode, surface_topic, hidden_conflict },        # subtext 仅按场景类型启用
    sensory_anchor: [ ... ]
source_refs: [ ... ]
created_at: iso8601
```

不变量：`target_change` 必填；允许 `target_change.type = deliberate_pause`（缓冲场，须说明功能）；`emotion_transition` 用状态词不用固定数字；`pressures` 可空但须有理由；不得要求所有场景都有反转/高潮；`dialogue_intent.mode=subtext` 仅按场景类型条件启用。

## 2. 它与 `ChapterPlanDirection` / `ReaderEffectBrief` / `brief` 的关系

```text
ChapterPlanDirection (章级 E18–E22：目标/情绪/伏笔/信息释放/钩子)
  └→ ReaderEffectBrief (章级读者效果目标，已存在；intended_emotion/tension_source/payoff/hook…)
        └→ ProseExecutionBriefV1 (场级展开 E23–E30：逐场 target_change/causal_spine/agendas/…)   ← 本 pack 新增
```

- `ReaderEffectBrief` 回答「本章要给读者什么效果」；`ProseExecutionBriefV1` 回答「为达到这效果，每一场具体怎么演」。前者是后者的 `chapter_context.reader_effect_ref` 输入。
- VS-00D 的 `brief`（active local brief）/ `feedback_patch` 是作者侧持续意图与反馈补丁，作为 `ProseExecutionBriefBuilder` 的输入之一，**不被** ProseExecutionBriefV1 取代。
- 三者都不是作品事实。

## 3. 它属于设计态还是作品事实

**设计态。** 与 `ReaderEffectBrief` 同级：是写前的执行设计，进入 trace 与 provider message，但**绝不**作为 authoritative story fact 写入作品事实库。采纳正文产生作品事实时，brief 仅作为 `brief_ref` 留痕，不被物化为正文事实。

## 4. 它如何进入 `CreativeDecisionPacket`

CP1 引入 `CreativeDecisionPacket`（代码态 plain map，由 `CreativeDecisionPacketBuilder` 组装），它聚合一次创作决策的输入：`coordinate / chapter_direction / reader_effect_brief / chapter / author_input / source_turn_ref`。`ProseExecutionBriefBuilder.build(packet)` 消费 packet 产出 `ProseExecutionBriefV1`。packet 不是作品事实，是一次 turn 的决策载体；当前进入 `ToolRequest.input["decision_packet"]` → `CreativeRequest.decision_packet`，trace 只记录 author-safe `creative_decision_packet_ref`。

## 5. 它如何进入 provider 可见 message

`CreativeRequest` 扩展（保持兼容，§8）新增 `decision_packet` 与 `execution_brief` 字段。`prose_writing_adapter` / `CreativeProvider.Real` 把 `execution_brief` 序列化进 provider message 的结构化区段，**追加在现有三锚点之后**，不破坏：

```text
用户创作简述：
上下文：
重要：
```

`execution_brief` 以可追踪的结构化段落进入 message（不得把全部场级信息塞进不可追踪的自由文案）。trace 记录 `brief_ref`，而非完整 prompt。

## 6. 正文生成后哪些 validator 被执行

正文产出后由独立 `ProseQualityService.evaluate/3` 运行，分三层：

- **确定性 finding（非 LLM，§11.1）**：高频身体反应模板、高频直接情绪标签、高频
  AI 套话、结构元标签误入正文等可由明确规则确认的问题。
- **局部形式候选（非 LLM，§11.1）**：连续窗口内的句首、完整标点骨架和长度接近度只
  召回 `form_candidates`，不得直接成为 `QualityFinding`，也不得把形式雷同命名为
  “节奏问题”。
- **语义 validator（独立 evaluator LLM，§11.2）**：
  1. 对 `form_candidates` 逐项区分机械重复与刻意排比/回环/咒语式重复，只有缺少强度、
     意义、视角或情绪递进的机械重复才输出 `validator.sentence_rhythm_uniformity`；
  2. 独立对照 `ChapterPlanDirection` / `ReaderEffectBrief` 的章功能、情节推进、情绪目标、
     信息释放和 hook，判断实际正文的事件密度、张力轨迹、细写/概述选择是否匹配，输出
     `validator.narrative_pacing_fit`；
  3. 继续执行 `scene_change` / `emotional_transition` / `character_agency` /
     `causal_progression` / `setup_turn_consequence` / `brief_alignment` /
     `emotion_expression_balance` / `dialogue_intent_fit` 等语义检查。

validator → quality gate 映射（**不为每个问题新建顶级 gate**；仅新增一个 `quality_gate.style_fit` 承载风格/句式两条 validator，其余挂现有 gate）：

| Quality Gate | Validator | 默认 action |
|---|---|---|
| `quality_gate.pacing`（已存在） | `validator.emotional_transition` | WARN |
| `quality_gate.pacing` | `validator.narrative_pacing_fit` | WARN / ADOPTION_REVIEW |
| `quality_gate.character_logic`（已存在） | `validator.character_agency` | ADOPTION_REVIEW |
| `quality_gate.character_logic` | `validator.reaction_earned` | WARN |
| `quality_gate.payoff_validity`（已存在） | `validator.setup_turn_consequence` | WARN |
| `quality_gate.style_fit`（**本 pack 新增**） | `validator.prose_pattern_repetition` | WARN |
| `quality_gate.style_fit` | `validator.sentence_rhythm_uniformity` | WARN |
| `quality_gate.style_fit` | `validator.emotion_expression_balance` | WARN |
| `quality_gate.knowledge_boundary`（已存在） | `validator.character_knowledge_boundary` | BLOCK / CONFIRM |

`quality_gate.style_fit` 已登记入 `../quality/31-novel-quality-gates.md §6`。

## 7. `QualityFinding` 如何投影到 TurnResult 和 UI

`ProseQualityService` 产出 `[QualityFinding]`（§7.3 / ADR-0020）。`ProseQualityPolicy.decide/1` 据其 severity/action 汇总出 `quality_policy`：

```text
无 finding                         → proceed
轻微模板化/节奏/铺垫               → proceed_with_warning
人物无动机/情绪突变/场景无变化     → adoption_review
高置信设定冲突/认知越界            → block 或 confirm
evaluator 失败                     → quality_review_unavailable
```

`TurnResultBuilder` 在 TurnResult 增加 `quality_review`（status + findings + policy_action /
review_status）。每个作者可见 finding 必须包含：

```text
quality_finding_id
quality_gate / validator / severity / action
summary / reasoning / confidence
evidence_spans[{text, sentence_start, sentence_end, start_offset?, end_offset?}]
impact_scope(local|paragraph|chapter)
revision_scope(local|paragraph|chapter)
brief_field_refs / suggested_revision / can_override
```

前端（§15）在正文草稿卡下展示 `QualityReviewCard`，至少显示原句、位置、判断理由、
影响范围和置信度，复用现有 available actions，**不新建平行 Card 状态机**，
**不提升 finding 严重级别**，**不隐藏原始正文**。`quality_finding_id` 是选择动作与
provenance 的稳定标识；`validator` 只表示规则类型，不能代替 finding id。

### 7.2 R08 评审原句与位置的责任边界（2026-11-30，作者确认）

`report_quality_findings` 原生请求消费本次 `QualityEvaluationRequest.prose_text` 的真实字节，评审对象及来源由应用已绑定任务确定。模型只提交语义判断和非空 `evidence_spans[{text}]`：每条原句必须逐字来自本次正文；不提交句段序号、字节偏移、source_ref 或正文候选身份。可选 `form_candidate_ref` 专指本次 `operation.form_candidates[].candidate_id`，不表示正文 artifact，不另设形式候选实体。普通文学发现无需该引用；形式候选关联只允许绑定在其实际供给的原文区间内。

`NovelCommon.ProseEvidence` 在模型接收边界从原句和已绑定的正文计算唯一匹配及句段/字节坐标，复用既有分句和区间规则；多次匹配且不能由合法形式候选区间消歧时拒收，要求引用更长的准确原文；无匹配、越区、虚构引用、模型自填坐标均拒收。应用内部 finding 沿用已有 `candidate_id`（仅形式候选关联）、完整定位及来源合同；内部已定位证据进入 `ProseQualityService` 仍按原严格位置及来源核验，不将模型未绑定原句与已定位应用事实混为同一输入。不修补正文、不放宽采纳/版本/修订范围，不改变 TurnResult/UI 的坐标字段。历史模型请求/响应不改写；新 wire 不保留旧模型坐标字段。

独立判据：真实 S4 的唯一原句应由应用生成精确坐标；重复字节需有真实区间或更长原句唯一定位；错误、缺失、越区与自造形式引用保持拒收。现役原生 B33/S4 验证真实候选、评估/提示与作者采纳；离线回放只证明接收机制，不代签模型文学判断或最终 UI。

## 7.3 B11D 补充：finding 的场级归因（2026-10-24）

在多场章（`chapters.plan_direction["scene_plans"]` 非空、brief 含 `scene_N` 单元）中，finding 允许携带
additive 的 `scene_index` / `scene_title`：来源只能是**执行简述 `scene_units.unit_id` 白名单**（finding 的
`brief_field_refs` 使用 `scene_N.<field>`），由应用层确定性归因；evaluator 自报场字段不采信、自造场 id
不归因（诚实缺席）。质量卡显示「场 · <场名>（第 N 场）」与「关联设计字段」，并明确「场级信息只约束修订
范围，修订候选仍是整章草稿」。该字段不改变 `impact_scope/revision_scope` 三值枚举，也不改变采纳边界；
多场正文（一次产出多 item → 多 scene）与「只替换单场」不在本契约范围（归 B28）。

## 8. 修订候选如何保持 tentative/adoption 边界

作者动作 `revise_from_findings`（§12）经既有 admission/receipt 事务进入主 Agent 的
`judgment_loop_v1`。新 bounded run 的 System 与主 Agent 一致；初始 goal v1 是应用目标，
Scope 以真实 receipt 表达作者动作，已有真实质量材料作为主动供应的 Base，不伪造读页 Observation。
每次交付前按当前持久候选重新核对原 receipt、所选 findings 与精确原字节范围；本轮只授予该候选的
`revise_pending_artifact` 及实际可用的辅助读/问/回复能力，不得扩大至其他候选或整章权限。

修订范围由每条所选 finding 的 `revision_scope` 及实际证据派生，再合并授权区间：

```text
local      → 只授权 evidence_spans 绑定的原字节区间
paragraph  → 只授权证据相交的原自然段正文
chapter    → 授权章范围，仍不得改变已确认作品事实
```

默认是 `local`；合法场归因的 finding 仍受实际场范围约束。仅无场归因的明确章级授权可授予
whole_candidate，其余通过既有 LocalizedRevision 生成授权区间和段 ID。模型直接返回与授权范围
绑定的映射替换，应用复用原重组，严格保留范围外原字节。不得因为实现方便把局部问题升级成整章重写。

产出一个完整的 **sibling tentative artifact**（新 artifact id），保留 `revision_base`、`revision_reason`
与 `quality_finding_refs`；采纳仍按完整候选生效，不宣称只替换单场。原稿独立保留，修订稿不自动
采纳、不自动进入阅读投影；两者各自走现有 adoption 七态。一次动作最多交付一个候选。独立质量复核
绑定新候选，反馈只读，不自动递归修订。作者 steer 后撤销旧动作范围，新目标使用真实输入。修订执行
须经现有 gate/ExecutionOrchestrator、预算及事务，不得伪造 `decision_ref` 或绕过授权调用 toolbox。
专用质量修订 Writer/profile 不再是现役执行链。

### 8.1 作者动作、回执与 AgentRun 的绑定

`revise_from_findings` 不创建第二条 `user_message`；历史作者原话仅来自真实会话。Channel 经既有
受理事务持久化 author-action receipt 并启动 bounded run，receipt 与 `AgentRun.trigger` 必须共享：

```text
receipt_id / action_id / action_type
source_turn_ref / source_surface_ref
target_artifact_ref / quality_finding_refs
```

重复提交同一 `idempotency_key` 必须返回同一 `receipt_id/run_id`，不得重跑 provider。来源 turn
保留原有身份；由 TurnBinding 为各修订 run 派生独立 step、失败及预算检查点身份，不能覆盖来源质量卡。
前端将 receipt 放回来源质量卡下方，把运行过程归入该动作的工作回合；固定控制坞只控制该 `run_id`，
不得复制模型叙事。bounded run 刷新后只允许重连仍存活的 Supervisor 并替换 event sink，不允许从
数据库重建或重放 provider；完成后的 TurnResult 继续携带 trigger，用于 transcript reload 后恢复
receipt/source 关系。保留幂等、Why/replay 及真实调用证据义务。

## 9. evaluator 失败如何降级

`ProseQualityService` evaluator 调用失败（连接/超时/二次非法 JSON）时返回 `quality_review_unavailable`：

- 原稿仍然显示、仍可被作者审阅与采纳；
- UI 显示「本次质量复核未完成」；
- **不得**生成空 finding 冒充 `passed`；
- **不得**自动调用修订；
- trace 记 `quality_review_status = unavailable` + 失败原因（脱敏）。

## 10. replay 如何处理 writer/evaluator 调用

replay **默认不重新调用**正文生成模型或质量评估模型（沿 VS-06 / ADR-0017 replay 不变量）。replay 从持久化的 `brief_ref / quality_finding_refs / writer_provider_call_ref / evaluator_provider_call_ref / quality_policy_action / quality_review_status` 重建解释，不产生新的 provider 调用、不产生新作品事实。

---

## 11. 冻结的新增 / 扩展对象（实现由 CP1–CP3 落地）

- Domain：`NovelDomain.ProseExecutionBrief`（§1/§7.1）、`NovelDomain.QualityFinding`（§7.3）；`TentativeArtifactSet` provenance 扩展（§8）。
- Common：`CreativeRequest` 扩展 `decision_packet` / `execution_brief` / `revision`（兼容，默认 nil）；新增 `QualityEvaluationRequest` / `QualityEvaluationResult`（**不复用** `CreativeOutputSelfReport` 作为权威结果）。
- Application：`CreativeDecisionPacketBuilder`、`ProseExecutionBriefBuilder`、`ProseQualityService`、`ProseQualityPolicy`。
- Agent：writer / evaluator 职责分离（`ProseWriter` / `ProseQualityEvaluator`），可复用 Provider Gateway 但用不同 request contract 与 prompt。
- Capability：`prose_writing` read_scopes 扩展至实际使用范围（§14）；质量 evaluator 通过独立 request/prompt 与独立 provider call 运行，不产作品事实、输出 QualityFinding、支持失败降级。
- Trace：新增事件 `creative_decision_packet_built / prose_execution_brief_built / prose_generated / prose_quality_evaluated / quality_policy_decided / revision_candidate_generated`。

## 12. 不变量（与 ADR-0020 一致）

```text
I1 原始正文永不被静默覆盖
I2 QualityFinding 不直接修改 artifact 或作品事实
I3 Evaluator 失败 ≠ 质量通过
I4 修订稿始终是新的 tentative artifact（独立 id）
I5 Writer 与 Evaluator 使用独立调用与 trace ref
I6 Replay 不重新调用 Writer 或 Evaluator
I7 文学类 finding 默认不硬阻断作者采纳（WARN / ADOPTION_REVIEW 为主）
I8 一次 revision action 最多生成一个候选
I9 前端不能自行提升 finding 的严重级别
I10 真实质量收益必须通过人工盲评验证（不得用 fixture 假装）
I11 同一 revision action receipt 最多绑定一个 run_id
I12 一个 action-triggered run 只渲染一个来源 assistant 工作回合
I13 bounded refresh 只重连存活 run，不重放 provider
I14 形式统计只召回候选，不直接成为文学质量结论
I15 刻意修辞不得仅因形式重复被判为机械问题
I16 章节节奏 finding 必须引用章功能/推进/情绪/信息等结构参照
I17 局部 finding 默认局部修订，范围升级必须来自 finding 的明确 scope
```

## 13. 兼容性红线

- 不破坏 `CreativeProvider.Real` 的三锚点：`用户创作简述：` / `上下文：` / `重要：`。
- `CreativeRequest` 新字段默认 nil，兼容现有 provider / stub / slice_verify。
- 不改变 adoption 七态；不新增平行 brief / ReaderEffectBrief / QualityFinding / adoption / trace 体系。
- 第一阶段不为情绪弧 / 张力曲线 / 潜台词图建独立 DB 表；不以固定数字张力曲线为硬契约；潜台词检查仅按场景类型条件启用。

## 14. 验收（CP1–CP3 注册到 `quality/acceptance/scenarios.yml`）

`p1-prose-execution-brief`（CP1）、`p1-prose-quality-finding-roundtrip` / `p1-prose-quality-evaluator-degrade`（CP2）、`p1-prose-revision-candidate` / `p1-prose-quality-adoption-boundary`（CP3）、`quality-revision-action-run-anchoring`（动作回执、单一工作回合、同 run 控制与刷新重连）、`p1-prose-quality-real-provider-sample`（真实 provider 仅收集盲评材料，不得自动断言「文学质量提升」）。质量基线 fixture 见 `quality/acceptance/fixtures/prose-quality/`（CP0 建立，§16 坏样本，确定性可复现，不依赖云端模型）。

其中 `p1-prose-quality-finding-roundtrip` 必须从真实正文入口连续覆盖三类语义边界：机械
重复候选被确认、刻意修辞候选被抑制、没有局部形式候选的章节功能/叙事密度错配被独立
识别；前两者分别证明形式召回与修辞裁决职责，第三者证明章节节奏不依赖形式统计。

## 15. checkpoint 边界

- **CP0（本 pack + ADR-0020 + 基线 fixture + ledger/NEXT）**：冻结对象与边界，建立可复现质量基线；2026-06-28 追加收敛 revision Orchestrator 边界、provider call refs / budget 与 decision_packet trace ref。
- **CP1（已闭环）**：`ProseExecutionBriefV1` 成为运行时对象，进入正文生成请求，trace 记 `prose_execution_brief_ref` / `creative_decision_packet_ref`（不新增情绪表）。
- **CP2（已闭环）**：独立 `ProseQualityService`，产 `QualityFinding`，evaluator 与 writer 分离，evaluator 失败诚实降级；writer/evaluator provider call ref 独立追踪。
- **CP3（已闭环）**：`revise_from_findings` 重新经过 Orchestrator，产 sibling tentative revision，原稿保留，修订稿独立采纳，revision replay 不重调 provider。
- 非目标（设计预留，不在 VS-00E 实现）：完整 E36 情绪曲线账 / E37 承诺账 / 自动永久 experience rule / 全量风格对象库 / 自动无限改写 / 多轮自主批量润色。

---

## 16. 写前推理：本章使命（`ChapterMissionV1`，2026-08-21 WR01）

> 立论：`notes/2026-08-11-establish-carry-process-write-pipeline.md` §2/§4（处理层真空）。
> 用户拍板（2026-08-21）：正文 run 新增模型步 / 本期不持久化、不预确认 / 失败降级继续写。

### 16.1 是什么

`ChapterMissionV1` 是写前推理步的输出值对象（`NovelDomain.ChapterMission`）：

```yaml
mission_id: cm_xxx
statement: 一两句话——这一章现在必须干什么（模型原话）
must_advance: [ { text, basis_ref, basis_label } ]   # 1..N，依据必须是材料里列名的 ref
must_avoid:   [ { text, basis_ref, basis_label } ]   # 0..N
dropped:      [ ... ]                                # 依据越界、被机械丢弃的条目（留痕）
confidence / provider_call_ref / degraded / degraded_reason
```

`statement`、`must_advance[].text`、`must_avoid[].text` 是模型原文字段；判空可检查空白，但接受、持久化、恢复及作者展示保留原始字节。`basis_ref` 留在结构身份面，`basis_label` 由实际材料派生，不接受模型另写标签。

它回答的是 §2 链条里缺失的一步：`ChapterPlanDirection`（设计态）与五本账/进度（进度态）
**对表之后**本章该推进什么。`ProseExecutionBriefV1` 仍回答「每一场怎么演」，使命进入其
`chapter_context["mission"]`，不改变 scene_units 结构。

### 16.2 机械半边与模型半边

- 携带选取（`NovelDomain.ChapterMissionInputs`，0 调用）：按写作坐标选材料并逐条列名
  `[ref]`——本章计划九字段+场次（`plan:<seq>:<field>`）、有预期的未回收伏笔按临近
  （`ledger:information:foreshadow_*`，无预期只计数）、后续章保密信息
  （`ledger:information:plan_info_*`）、弧光（STALLED 优先）、主线、题材承诺、最近三章
  情绪曲线、全书进度（`skeleton:progress`）、在场角色。不新设阈值（VS00F 刀④口径）。
- 模型推导（`NovelApplication.ChapterMissionService`）：以 native tool-call
  `chapter_mission` 返回 statement / must_advance / must_avoid / author_reasoning；失败复用现
  NativeToolExchange，最多两次调用，不另增纠错循环。
- 依据绑定（I-M1）：`basis_ref ∉ 材料 ref 集合` 的条目进 `dropped`，不进简报、不进 prompt。
- 接收与叙事绑定（I-M3，B87 R06 修订）：唯一作者说明为原工具参数 `author_reasoning`；
  `content` 只允许 nil/空串，非空（含仅空白）作为第二正文拒绝，不回退、不裁剪。
  既有闭合工具 schema、同次原 Provider 工具参数绑定及所有作者可见原字段的
  `AuthorVisible.Text` 资格均通过，才接受使命、落暂定并发布 `mission_derived`。
  违规按原 call_id 进入既有有界纠错；末次失败保留原响应/失败回执，不持久使命、不发布
  使命作者事件，沿 I-M4 诚实降级。旧同名 envelope 解包兼容同步退役。

### 16.3 运行形态（ADR-0023 N-PLAN 合规）

`chapter_mission` 是 `prose_drafting_with_quality_v1` 的 flow 内模型步（`kind: explore`，
`internal_observation_steps`），由模型排入计划；`prose_writing` 声明 D1 前置
`step_preconditions: %{"prose_writing" => [:chapter_mission]}`——模型漏排时 replan 改道，
不硬失败。作者显式一步预算（`max_steps: 1`）不声明前置。预算：正文 run `max_steps` 4→5、
`max_provider_calls` 5→6。

### 16.4 进简报与 provider message

`CreativeDecisionPacket["chapter_mission"]` → `ProseExecutionBriefBuilder` →
`chapter_context["mission"]`（不含 `dropped`）→ `ProseExecutionBrief.to_prompt_section/1`
在章行之后渲染：

```text
本章使命：<statement>
· 必须推进：<text>（依据：<basis_label>）
· 不得：<text>（依据：<basis_label>）
```

`brief_source` 取值新增：`"chapter_mission"`（在场）/ `"chapter_mission_degraded"`（推理
失败降级，简报不伪造使命）；未排步时不变。三锚点与既有段顺序不变（§13）。

### 16.5 留痕

- 业务日志 `chapter_mission.derived.done`（`turn_id/run_id/mission_ref/must_advance_count/
  must_avoid_count/dropped_unbound_count/basis_refs/input_ref_count/provider_call_ref/
  narrative_bound`）与 `chapter_mission.derived.error`（`reason`）；
- `prose_execution_brief.built.done` 增 `chapter_mission_ref`；
- `trace_summary.chapter_mission_ref`；
- AgentRun 事件 `mission_derived`（`author_narrative` + `author_narrative_source`）。

### 16.6 不变量

- I-M1 依据绑定：简报中每条使命条目的 `basis_ref` ∈ 本步材料 ref 集合。
- I-M2 设计态：使命不写 `chapters` / `memory_items` / `ledger_entries`；
  `production_write_performed=false`。
- I-M3 使命作者字段先通过接收资格，再按同次模型输出原字节持久/发布；不得 trim、改写或换源回退。结构依据引用保持可操作，原始失败证据完整保留。
- I-M4 降级不拦稿：推理失败/缺席时正文照常生成，`brief_source` 如实标注。
- I-M5 预期归对象，不设全局阈值。

### 16.7 一期边界（2026-08-21）

- 一期使命不持久化、作者无预确认/改写入口 → **§16.8 二期已落**。
- 只接正文路径；`plot_outline` 规划前推理另排。
- 携带层五通道的统一选取策略仍是独立刀，本节选取器只是首个样板。

### 16.8 二期：使命落章计划 + 作者裁决 + 探索可达（2026-08-22 WR01b）

> 用户拍板：裁决入口在档案「大纲与结构」逐章；作者版下次直接用、不再让模型推；
> 推理完成即存暂定。

- **持久位**：`chapters.plan_direction["chapter_mission"]`（与 `scene_plans` 同款，零新表零新列；
  `ChapterPlanDirection.chapter_mission` 透传，不参与 E18-E22 的 prompt_lines/summary）。形状 =
  `ChapterMission.persisted_map/1`（无 dropped/降级字段）+ `status` + `source` + `derived_at/decided_at`。
- **状态机** `ChapterMissionStatus`（`schemas/foundation/enums/chapter_mission_status.json`）：
  `TENTATIVE`（模型推导，作者未裁决）→ `CONFIRMED`（作者确认）；`AUTHOR_EDITED`（作者改写，
  换 mission_id、依据归作者）；作废 = 删键。`CONFIRMED / AUTHOR_EDITED` 为**作者版**。
- **写入规则（R08 作者目标授权，2026-11-26）**：自由对话中模型推定的章只形成 Run 内使命及待采纳候选，不以真实 ref 或模型解释授权作品共享设计态写入；作者由真实章节卡片发起生成正文草稿时，提交携带 `draft_chapter_ref`，应用校验当前作品中的真实章，沿同一作者输入回执绑定初始 goal 的 authority_scope。只有该绑定仍有效且实际使命属于该章，当前 Run owner 接收该步结果时才在既有结果事务内 `put_tentative`。作者版在场仍**不覆盖、不推导、0 调用**（I-M6），新暂定覆盖旧暂定。取消、被新 goal 取代、事务失败的结果不获得持久化资格。大纲重物化仍只补缺失的 E18-E22 并**带回既有使命**（`design_empty?` / `carry_mission`）。
- **作者裁决（ADR-0024 S8）**：`author_action` 三动作 `confirm_chapter_mission` /
  `rewrite_chapter_mission`（payload `statement` + `must_advance[]` + `must_avoid[]`）/
  `discard_chapter_mission`，payload `chapter_ref`=章 id；回执 `mission_status`。渲染责任=
  档案大纲 tab（43 §5.0.3）。
- **作者版进简报**：`to_prompt_lines` 标「本章使命（作者已定）」；业务日志
  `chapter_mission.derived.done` 增 `source: model|author`、`persisted`、`mission_status`；
  作者版不发 `mission_derived` 叙事事件（无模型原话可绑）。
- **探索可达**：`chapter_read` 的【计划】段增「本章使命：一句话（暂定/作者已确认/作者改写）；
  必须推进…；不得…」。
- **why 面板**：`trace_summary.chapter_mission_statement`（author-safe 文本）→「本章使命：…」。
- 不变量：I-M6 作者版不被覆盖；I-M7 使命仍是设计态（只进 plan_direction，
  `production_write_performed=false`，暂定写入与 AU-14 暂定设定同款）。

- **R08 目标身份收敛（B87 §39，2026-11-26）**：使命阶段与正文阶段消费同一计划 prose 步的 `target_chapter_ref`、目标标题、意图及真实作者输入，复用现目标章解析。真实 ref 优先；使命材料只从同作品当前上下文中精确匹配该 ref 的条目取得，不可因缺条目、同名、旧标题或未知 ref 回退到其他章。无 ref 的标题仅允许唯一匹配；没有确定既有章时按现 §16.6 仅作无目标章的材料/降级，不擅自选第一待写章或写入其他章。`ChapterMissionRepo.put_tentative/3` 改用与 confirm/rewrite/discard 同一个 work+chapter ID 端口，删除 seq 定位写入，不保留兼容；序号仅用于材料顺序/展示。原作者版保护、真实正文生成/采纳边界不变。本裁决只关闭已经选定目标后的确定性身份丢失，不把真实 ref 当作作者目标已消歧的证明，不强制新增确认步骤或改输出协议。

作者结构化提交的 draft_chapter_ref 仅表示本章生成草稿，不是正文采纳或覆盖授权，不是模型返回的 target_chapter_ref；应用用现 UserMessageSubmission/outbox/InteractionLifecycle 保证重传同一身份，改变目标的重复提交拒收。U3-D2：固定明确操作直接进入统一主 Agent（judgment_loop_v1），不强制旧正文专属计划；实际 Scope 提供作者绑定及当前使命或真实使命材料，按需原生 chapter_mission / chapter_read / prose_writing，复用现结果事务及质量复核。作者版使命直接复用，模型可省略重复目标；若给出不同 ref，接收拒绝而非猜测/换章。模型意图仍只提出候选，未绑定自由文本保留现判断/探索/ask_author/采纳；新作者 steer 使初始绑定失效，不把旧绑定转授新目标。此纵切不把语言语义正确性变成字符串判断，不新建全局授权系统，不禁合法摘要/账本维护（只按已采纳来源的维护职责另核），不代签全部 R08。

### 16.9 规划前推理：本轮规划使命（2026-08-24 WR02）

写前推理层的第三刀：把「先想一步」接到规划路径。复用 `ChapterMissionV1` 值对象与
I-M1（依据 ⊆ 材料，越界机器丢弃）/ I-M3（按 §16.2 同一原文字段接收与 source-bound）/ I-M4（失败降级继续）；
两类调用点独立登记（prompt 目录 SSOT）：

- **工具名 / 锚点**：`planning_mission` /「规划前推理器」（`ChapterMissionService`
  `kind: :planning`）；材料选取 `ChapterMissionInputs` `mode: :planning`——无目标章，
  新增「已规划待写的章」材料组（`plan:<seq>:summary`），保密清单不豁免任何章。
- **运行形态（D4-1b 普通入口）**：主 Agent 的 `judgment_decision.execute(plot_outline)` 只选择准备规划材料，在当前 run、goal version、System 内开放原生 `planning_mission`，接受并重验使命后开放原生 `plot_outline`。不预制 AgentPlan，不切换专用 Writer，不把准备结果当作候选。当前作者定版优先，无作者版才推导；材料无法核定不是技术降级。求证缺口与补充探索仍按 §16.11 处理。旧显式 AgentPlan 消费链仍有现役调用者，按 R08 D4-3 退役，不新增兼容轨道。
- **使命供给**：主 Agent 的 `operation.planning_mission` 是已接受且当前材料资格仍成立的结构化使命；实际 `plot_outline` 原生调用消费该使命。旧显式计划消费者仍使用共享 `CreativeRequest.planning_mission` 渲染段，随旧 Flow 退役。
- **留痕**：`planning_mission.derived.done|error` 业务日志（basis_refs/dropped_unbound_count/
  input_ref_count/provider_call_count/narrative_bound）；`mission_derived` 事件（推理区）；
  `trace_summary.planning_mission_ref` + `planning_mission_statement`（why 面板
  「本轮规划使命：…」）。
- **本期边界**：规划使命是轮级设计、随 run 消失，不持久化、无作者预裁决（落位设计
  等 M5 观察后再议）；大纲草稿仍走既有逐章采纳边界。

### 16.10 三期：使命可见性 + 规划使命裁决（2026-08-24 WR01c）

写前推理层第四刀，两半：

**A. why 面板完整使命（可见性）**

- `trace_summary` 新增结构化 payload：`chapter_mission` / `planning_mission`（author-safe：
  `statement` + `status` + `source` + `must_advance`/`must_avoid` 逐条 `{text, basis_label}`；
  不带 provider ref / dropped 细节）。一句话字段（`*_statement`）保留兼容。
- 持久位 = 既有 `state_trace_refs`（{:array,:map} 列，零 migration）：条目
  `{kind: "chapter_mission"|"planning_mission", ref, ...payload}`；replay
  （`TraceReplayService`）从同一条目重建 → **修复既有缺口**：why 弹窗 replay 加载成功后
  不再覆盖丢使命行，广播与 replay 同源。
- UI：why 弹窗独立使命区块（标签+状态+一句使命+逐条+依据标签，46 §9.2）；一句话行退役。

**B. 规划使命作者裁决（WR01b 模板照抄到 work 级）**

- 持久位：`works.planning_direction["planning_mission"]`（migration 加 map 列；与
  `chapters.plan_direction` 同构；状态机复用 `ChapterMissionStatus`，作废=删键）。
- `PlanningMissionRepo` 四动作（put_tentative 不覆盖作者版 I-M6 / confirm 只收暂定 /
  rewrite 换 id 归作者 / discard 删键）+ `get_mission` 直取入口；
  `PlanningMissionDecisionService` 用例层；channel author_action 三分支
  `confirm|rewrite|discard_planning_mission`（work 级，payload 无 ref，ADR-0024 S9）。
- 主 Agent 原生规划准备与尚未退役的显式计划消费者共用使命读取及事务 owner，先查作者版（`planning_mission_reader`）——
  CONFIRMED/AUTHOR_EDITED 直接用（**0 调用**，日志 `source=author`，prompt 渲染带
  「（作者已定）」后缀）；模型推导成功且当前运行接受该结果后，沿既有 AgentRun 结果提交事务落暂定（`planning_mission_writer`，提交后日志 `persisted=`）。与章使命共用事务 owner；取消、目标换代迟到结果或提交失败不写入/不遗留暂定使命，不能继续派发大纲。模型推导成功本身不代表已持久化。
- 投影：`get_toc` 顶层 `planning_direction`（档案「大纲与结构」顶部裁决块，43 §5.0.4）；
  `archive_read` profile facet 增「当前规划使命」行（探索面同步律）。
- 场景：`wr01c-planning-mission-decision`（规划 run 落暂定 → 档案块裁决 → 改写后再规划
  0 调用直取 → why 弹窗结构化区块）；`wr01-chapter-mission-before-prose` 复跑为行为回归。

### 16.11 求证式准备与证据闭环（2026-10-27，VS-00K Proposed）

WR01/WR02 已证明“模型能根据 APP 列出的材料推导并绑定依据”，但 `kind: explore`、使命步存在或 writer prompt 出现使命，都不能单独证明模型已按需求证。下一阶段的候选契约如下，未实现前不写入完成记录。

1. **准备判断先于最终使命**：模型先根据初始 Base 与实际观察判断是否还存在影响本轮创作的通用信息缺口。缺口进入既有 plan revision / 续行；证据足够才生成最终 ChapterMission / PlanningMission。不得为时间、物品等单独特定要素增加专用缺口分支。
2. **依据集合扩展而不放松**：I-M1 的机械半边从“本步机械预选材料 refs”扩展为“本次调用实际可见 Base refs ∪ 本 run 此前真实观察 refs”。越界依据仍 dropped，不允许因为来自模型自报就获得证据信用；未返回自报告时记 unknown，不从 supplied refs 推导 used refs。
3. **同一证据视图供三端消费**：writer、evaluator、revision 使用同一 run 的观察与版本/覆盖信息。事实类 QualityFinding 还需能指出支撑或冲突的作品证据；文学判断不强行要求旧来源，也不因 refs 齐全自动通过。
4. **写后缺口回到同一 run**：writer/evaluator/revision 返回证据不足时，只能在既有预算内补充探索、replan、诚实降级或等待作者，不得把它当成 quality passed，也不得以自动递归改稿替代作者裁决。
5. **I-M4 的适用边界**：技术推理失败可按既有策略降级，但不能把“应当求证却未求证”伪装成普通失败继续，也不能用降级文案宣称证据齐全。APP hard missing 与模型信息缺口分开，Orchestrator 不替模型改写求证计划。
   R08 §98 细化：已成功推导的模型使命在执行前须核当前输入投影与原实际观察资格（现成功回执承载证明）。事实变化或无法核实走缺失/等待作者，禁止带旧使命继续；作者当前定版优先，旧确认依据仅作历史说明。技术失败的已有 I-M4 降级不变。
6. **验收分轨**：确定性测试证明准备/观察/引用/预算与恢复；真实模型证明自然输入下会选择必要探索、观察进入后续 writer，并能处理 Base 已足够的对照（不强制每 run 探索）。I10 文学盲评独立，不与求证机制或实模行为互代。

完整跨契约方案见 `VS-00K-evidence-seeking-authoring-contract-pack.md`、ADR-0030、B39、AU-15。

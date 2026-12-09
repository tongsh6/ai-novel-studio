# UA01 Agentic Loop Prompt 设计收口（六方向）

- 状态：registered / 未开工；T1 为正确性回归修复优先
- 类型：AgentRun Loop Prompt/协议收口 Slice
- 登记日期：2026-07-05
- 来源：2026-07-05 Agentic Loop prompt 设计与实现 review（对话记录）；`docs/design/adr/ADR-0023-agentic-loop-plan-driven-execution-v3.md` CP4 后形态

## 计划调整的现行职责

作者应可修改下一步而不会重做已提交效果。由同一运行读取实际工具结果与作者动作，再重规划。公开叙事、工具观察和正式回执各有来源，私有推理不展示。旧 T3′ 完整计划复写和测试专用修订协议退出，剩余供应商实测按 B82/B83 原条件。

## 1. 背景

ADR-0023 CP4 后，loop 的模型调用收敛为五类：profile 路由（strict-JSON）、计划起草/修订（native tool call，`AgenticPlanDraftPlanner`）、writer、evaluator。review 确认骨架健康（schema 枚举约束、纠错重试、叙事/结构双通道、目录带 kind），但 CP4 快速迁移留下六个方向的问题：

1. **起草信息饥饿（正确性回归）**：起草 prompt（`agentic_plan_draft_planner.ex:290-320`）无作品章节列表、无意图判定规则；07-04 移植的「续写/重写/首稿」规则块（含 rewrite→risk_hint high）在迁移中丢失，target_chapter 无列表可精确复制，全靠 `resolve_target_chapter` 确定性兜底；rewrite 的计划层确认门被削弱。
2. **双通道假设未经真实 provider 检验**：强制 `tool_choice` + 非空 reasoning content（`require_reasoning`，`:513`）是非典型组合；OpenAI-compatible 模型常在强制 tool call 时返回空 content → live provider 上系统性烧重试或硬失败。当前证据全部来自 stub/slice_verify。
3. **修订协议历史完整性**：修订要求模型复写完整计划，「保留已完成前缀」只是提示词请求；`normalize_plan_step` 把全部步骤硬编码 `status: :pending`（`:219`），cursor 按位置索引——模型漏抄前缀即错位执行错误步骤，无按 step_id 对账。
4. **观察保真回退**：CP0 的 structured_payload 保真落在已退役的旧 planner；修订器 `observation_line`（`:676-684`）只渲染一行 summary，D2 质量偏离修订时模型看不到 finding 明细。
5. **N-NARR 计划面板缺口**：`PlanStep.description` 是作者可见模型叙事（ADR-0022 决策 1），但活在 tool arguments 里而 ProviderRunLog 刻意不存 arguments（仅 count/names）→ 计划面板叙事无法字节审计；N-NARR driver 只验 reasoning 前缀。
6. **一致性与工程细节**：路由是全链唯一无重试模型调用（`dialogue_planning_service.ex:415-424`）且仍 strict-JSON；step_catalog 三处真源（PlanDraftPlanner/旧 planner/AgentTaskProfileRegistry）；success_criteria 必填但运行时零消费；修订路径 `evaluation_of_last` 从模型判悄变为 app 盖章（`revision_meta` 硬编码）未在 contract 注明；prompt 动态段前置不利 KV/prefix cache（本地推理）；I3 回显指令常驻 writer prompt 有已知污染成本。

## 2. 边界（六问）

- **Contract**: ADR-0023 planner 协议（T3 修订 tool schema 变更需 `contracts/UA-01` 同步）；ADR-0022 N-NARR（T5 provenance 小扩展）；VS-00C 写作坐标语义（T1 在计划层恢复完整）；`evaluation_of_last` 语义注记（T6）。
- **Invariant**: N-NARR 延伸覆盖计划面板叙事（T5）；N-PLAN 不动；「rewrite 高风险须过确认门」（T1 恢复 risk_hint 引导）；「一次坏输出不灭 run」延伸到路由（T6）。
- **Boundary**: `novel_application`（prompt/planner/修订合并逻辑）＋ `novel_agent`（T2 双通道 provider 策略）＋ `novel_persistence`（T5 description 哈希持久化）＋ `scripts/scenario_invariants`（N-NARR driver 扩展）；不改 `novel_web` 协议与前端产品代码。
- **Consumer**: 全部 9 个 profile 的计划起草/修订调用；计划面板作者叙事；live LM Studio/DeepSeek 用户（T2）。
- **Proof**: focused planner/flow tests；既有真实 Tauri 场景复跑（起草含章节列表/意图字段断言）；T2 需 live LM Studio 单场景（与 ADR-0023 审计的 live tool calling 验证缺口**合并为同一次经用户批准的 live 验证**）；T5 需 N-NARR driver 计划面板断言。
- **Acceptance Driver**: 既有 `quality_accept` 场景 + `--provider lmstudio` live 变体；产品代码零验收感知。

## 3. 任务

| # | 任务 | 优先级 | 说明 |
|---|---|---|---|
| T1 | 起草/修订 prompt 补意图规则块＋章节列表注入 | P0（正确性回归） | 恢复 07-04 意图规则（none/continuation/rewrite + rewrite→risk_hint high）；章节列表从 `run_spec_for_profile` 已有的 `DialogueContext.current_chapters` 注入，零新读取；加严既有 prose Tauri 场景断言（plan step 携带正确坐标）。 |
| T2 | 双通道（content+forced tool call）live provider 兼容验证与策略 | **done（2026-07-05 拍板 A 并落地）** | adapter 能力整形（DeepSeek thinking 降级、LM Studio tool_choice→required）+ `author_reasoning` arguments 回退 + `provider_output_tool_narrative` 源绑定；live LM Studio 探针 pass_rate=1.0。T5 的 description 溯源基础已就位（运行时 output 携带 arguments），剩余为 driver 计划面板断言。 |
| T3 | 修订协议改「app 保留前缀＋模型只产尾部」 | P1 | tool schema 改 revised_tail＋可选废弃列表；app 按 step_id 确定性合并；contract pack 同步；消除 cursor 错位风险并省 token。 |
| T4 | 修订 prompt 观察保真移植 | P1 | 把 CP0 的紧凑 structured_payload 渲染（含 finding gate/severity/summary）移植进修订 prompt，字符预算随 AssemblyPolicy 档位。 |
| T5 | ~~PlanStep.description 溯源哈希＋N-NARR driver 计划面板断言~~ | **removed（2026-11-13 作者决定）** | 作者判断计划面板步骤描述不需要 provenance/测试，移除；历史设计只读保留，不实施、不阻塞 T3/T4。 |
| T6 | 一致性打包 + **前缀稳定性（`contracts/VS-00I`）** | P2 → 前缀部分 **P1** | 原项：路由迁 native tool call＋一次重试；step_catalog 收敛 AgentTaskProfileRegistry 单源；success_criteria 决定消费或 schema 降级可选；`evaluation_of_last` app 盖章语义注记进 contract pack；I3 回显指令作用域收窄评估。**前缀稳定性**（原"prompt 静态段前置"一句展开，依赖 T7 已完成的 L0）：按 VS-00I 五层模型 L0–L4 对各调用点重排与分块，只改排序不改语义；**L4 置尾与调用对工具恒定为硬规则**（2026-10-21 拍板）；厂商无关，adapter 只做断点 / 字段映射。分期 **CP-AB**（离线前缀共享度量 + 全厂商 TTFT + §5 矩阵待核实回填 + live 基线 + 工具恒定 + 续行调用对重排作首个对照 + 顺带修 VS-00H P1 activity 投影）→ CP-D 起草 / 修订 → CP-C 判断 call1 重排（**MBC A/B 硬门禁，失败即登记例外**）→ CP-E 厂商断点与基线复测 + I-CACHE-1 升 CI 阻断。**排期：Q1c 收口后首位、任何再碰 prompt 的工作之前。** VS-00I 已于 2026-10-21 冻结（§14 选项 1：call2 覆盖 call1 L0–L2 + I-CACHE-1 全绿 + 可达厂商 live 命中）。 |
| T7 | 系统身份消息层（`contracts/VS-00H`） | P1 | **CP1–CP3 实现完成（2026-10-21）**。VS-00D §4.4 SYSTEM 块首次落地：身份文本唯一真源模块 + `Gateway.execute/4` 唯一注入（幂等、首位、不设 opt-out）+ ProviderRun 事实携带 `system_identity_ref`（不落原文）；CP2 去 18 处调用点产品自称 + I-SYS-2 静态守卫；CP3 `Usage.cached_tokens` + adapter 映射 + Anthropic `cache_control`。Boundary：CP1 只改 `novel_agent`；CP2 仅改 application/agent 调用点文本；web/frontend/persistence schema 不动。Proof：gateway focused tests + 全量 `mix test` + 一条既有 slice_verify 场景复跑（Stub 捕获帧或 developer activity API 中 `system_identity_ref`）+ I1/I2/I3。分期与风险见 VS-00H §8/§9。 |

## 4. 验收

- [ ] T1：focused tests＋`agent-prose-drafting-with-quality` 等既有 Tauri 场景加严复跑（计划步坐标断言）
- [ ] T2：live LM Studio 单场景（经用户批准）＋策略落地后的 focused tests
- [ ] T3：修订合并 focused tests＋D6/steer Tauri 场景复跑＋contract pack 同步
- [ ] T4：D2 场景复跑（修订 prompt 含 finding 明细断言可经 developer 视图/trace 验证）
- [x] ~~T5：N-NARR driver 扩展后 `run_n_narr.exs` PASS 含计划面板断言~~（2026-11-13 作者移除，不实施）
- [ ] T6：逐项 focused tests；路由重试有单测
- [ ] T6 CP-AB：`run_icache_prefix.exs` 对续行调用对给出"改前≈L0 / 改后 call2≈call1 全长"可区分数字；I-CACHE-2 绿；MBC 不退化且 call1 在 `tool_choice: none` 下无工具调用倾向；TTFT 进 ProviderRun；VS-00I §5 矩阵"待核实"项回填；有凭据厂商各一条 `cached_tokens` / TTFT 基线落 `artifacts/`；activity API 可见 `system_identity_ref`（VS-00H P1 收口）
- [x] T6 CP-D：起草 / 修订 / 章节使命 prompt 按 L0–L4 重排（只改排序不改语义）；`run_id` 移至 L3 尾部；跨 run 共享前缀覆盖 L1（`run_icache_prefix.exs` 5 条 cross_run 全 `covered=true`，enforce 硬断言）；N-PLAN 回归绿（planner / drafting flow / mission focused tests）
- [x] T6 CP-C：判断 call1 连续两轮共享前缀覆盖 L0–L2（`1107/10022 (0.1105, uncovered)` → `2543/10051 (0.2530, covered)`，enforce 硬断言）；**MBC A/B pass_rate 不降**（stub / LM Studio `qwen3.8-flash-next@q2_k` / DeepSeek `deepseek-v4-pro` 均为 protocol 1.0、judgment 1.0，7/7）；I1/I2/I3 + N-NARR 绿；call1/call2 共享 L0–L2 前缀（conversation call_pair `525/6686 (0.0785)` → `2059/8175 (0.2519)`）
- [x] T6 CP-E（local/DeepSeek 范围，作者 2026-10-21 指定）：DeepSeek live `cached_tokens=2048/2057 (99.6%)`、TTFT 3755→3319ms；LM Studio 同 prompt TTFT 195,350→6,619ms（run1 含冷加载）；Strata 临时 IQ3 profile live `cached_tokens=2125/2132 (99.7%)`、TTFT 2059→65ms；I-CACHE-1 已登记 `scenario-invariants.md` §8 并升 CI + 静态扫描阻断；`judgment_call_pair_prod` 证明 call2 覆盖 call1 全部 L0–L2。**VS-00I 已按 §14 选项 1 改 Frozen（2026-10-21 作者裁决）**；Anthropic live/断点、其余厂商与 Strata Q2 live 复测为冻结后增量
- [x] T7 CP1：gateway focused tests（I-SYS-1 首位唯一 / 幂等 / Stub 兼容）＋全量 `mix test` 爆点逐条显式处理＋一条既有 slice_verify 对话场景复跑出 `system_identity_ref`＋I1/I2/I3
- [x] T7 CP2：18 处调用点产品自称清零＋I-SYS-2 静态守卫绿＋既有 MBC 探针 pass_rate 不退化（stub 1.0；live MBC 未测，见 VS-00H §11.1）
- [x] T7 CP3：`cached_tokens` 进 ProviderRun 与开发者视图；judgment call1/call2 前缀共享有实测数据（真实 vendor cache hit 未测，见 VS-00H §11.1）
- [x] 全量门禁：`mix compile --warnings-as-errors`、`mix test`、xref、arch_check、I1/I2/I3、N-NARR、静态扫描

## 5. 决策记录

- 2026-10-21 — **VS-00I 冻结（作者裁决 §14 选项 1）**：作者选定方案 1——冻结纪律修订为「call2 共享前缀覆盖 call1 的 L0–L2 全长（L4 按 §2.3 置尾、不参与）」，原「≈ call1 全长」表述作废；VS-00I 状态自 Proposed → **Frozen**。生效核对：① `judgment_call_pair_prod` `3927/10052`、boundary=3925、covered/enforce=true；② 已迁移调用点 I-CACHE-1 全绿（1 条 consecutive + 5 条 cross_run + 1 条 call_pair enforce），CI + 静态扫描阻断；③ 可达厂商 live 命中：DeepSeek `cached_tokens=2048/2057 (99.6%)`、Strata 临时 IQ3 profile `2125/2132 (99.7%)` / TTFT 2059→65ms。冻结后增量（不阻塞、不得借未覆盖厂商回退排序）：Anthropic live/断点分块、其余厂商凭据、Strata Q2 live 复测、桌面 stage profile provider 持久选择与 dogfood/stage 的 strata 支持；L4 前移仍须该调用点 MBC A/B。
- 2026-10-21 — **本地默认 provider 切换为 Strata（Q2_0）**：dev 默认由 LM Studio 改为 Strata（`NOVEL_PROVIDER_DEFAULT` 可覆盖，默认 `strata`；端点 `127.0.0.1:8081/v1`、模型 `qwen3.8-flash-next-q2_0`、thinking disabled 走顶层 `reasoning_effort`）。`model_contracts` 五个探针补齐 `strata` variant，`probe_run.sh` 导出 `NOVEL_STRATA_TIMEOUT_MS`，`prompt_prefix_live.exs` 支持 `strata` live 基线。**验证边界**：Strata Q2 服务（8081）当前未启动，只有 IQ3 profile（8082，模型 `qwen3.8-flash-next-iq3_s`）在跑；按用户选择先用 IQ3 临时 profile 跑证据：judgment MBC 7/7、tool-call compliance 2/2、prefix live `cached_tokens=2125/2132 (99.7%)` / TTFT 2059→65ms（报告 `artifacts/model-contracts/strata/*-iq3-temp.json`、`artifacts/model-contracts/prefix-live/strata-iq3-temp.md`）。Q2 的 live 基线等 8081 服务启动后同口径复测；上述 IQ3 数据只作临时 profile 证据，不作 Q2/冻结证据。LM Studio 配置保留为可切换 fallback，不删除。
- 2026-10-21 — **T6 CP-E（local/DeepSeek 范围）完成 + 冻结待裁决**：live 基线——DeepSeek `deepseek-v4-pro` 生产判断 call1 prompt（10,046 bytes / 2,057 tokens）连续两次 `cached_tokens=2048`（99.6%）、TTFT 3755→3319ms；LM Studio `qwen3.8-flash-next@q2_k` 同一 prompt 连续两次 TTFT 195,350→6,619ms（run1 冷加载，run2 单会话同 slot 前缀复用；无 cache 字段）。I-CACHE-1 登记进 `docs/engineering/scenario-invariants.md` §8，并接入 `ci.yml` 与 `ai_static_scan.sh`（critical）。`judgment_call_pair_prod` 覆盖 call1 全部 L0–L2（`3927/10052`，boundary 3925，enforce）。验收：`slice_verify au02-candidate-continuation` PASS；xref/arch/全量测试绿。**未做**：Anthropic live cache_read（无凭据）、Anthropic 断点分块（单 user message 无块边界契约）、其余厂商 live。**当时 VS-00I 保持 Proposed**：§9「call2≈call1 全长」与 §2.3 L4 置尾硬规则不可同时满足；§14 给出二选一冻结提案，待作者裁决（后续同日由作者裁决 §14 选项 1 改 Frozen，见上方冻结条目）。新增 `scripts/model_contracts/prompt_prefix_live.exs`（厂商 live 缓存/TTFT 基线探针）。
- 2026-10-21 — **T6 CP-C 完成**：判断 call1/call2 的 L1 公共前缀（角色句 + 能力目录）迁入 `JudgmentProtocol.judgment_l1_prefix/0`，两段 prompt 在 L1 之后先共享同一 `context_block`（L2/L3）再分叉；`DialoguePlanningService.judgment_context_block/2` 只保留 L2/L3，章节段拆为「稳定列表」（`ChapterListBudget.project(chapters, nil)`，不消费作者输入）与「作者点名章」（L3 补充，超窗时列出）。`ChapterListBudget.named_chapter_titles/2` 升为 `@doc false` 公开供拆段复用。MBC A/B（production 上下文形态，7 用例 × 1 run）：stub / LM Studio `qwen3.8-flash-next@q2_k` / DeepSeek `deepseek-v4-pro` 改前改后均 protocol=1.0、form=1.0、judgment=1.0（call2 首调 1.0、0 重试），**不退化**；诚实边界：7/7 存在天花板效应，本轮只能证明"未退化"，不是灵敏度测试。离线度量：`judgment_consecutive` `1107/10022 (0.1105)` → `2543/10051 (0.2530)` 且 `covered=true`（boundary 2505）；`conversation` call_pair `525/6686 (0.0785)` → `2059/8175 (0.2519)`。回归：I1 4/4、I2 3 pairs、I3 3+3、N-NARR PASS；全量 `mix test` 623+126/0。新增 2 条 CP-C 顺序/拆段单测。报告：`artifacts/scenario-invariants/icache-cp-c.md`、`artifacts/model-contracts/{stub,lmstudio,deepseek}/judgment-protocol-cp-c-{before,after}.json`。**失败路径未触发**（A/B 不降），无调用点登记例外。
- 2026-10-21 — **T6 CP-D 完成**：`AgenticPlanDraftPlanner` 的起草/修订 prompt 与 `ChapterMissionService.mission_prompt` 按 VS-00I §4 行重排——L1（调用点常量参数、计划/修订要求、能力目录）→ L2（作品章节）→ L3（作者目标、版本、`stage_state_keys`、`run_id`、触发原因、当前计划、观察）→ L4（输出契约置尾）。只重排、不删段、不改措辞；`run_id` 从首字段移到 L3 尾部。`prompt` 构造器改为 `@doc false` 公开，供 I-CACHE 度量与 MBC 探针共用生产真源（与 `JudgmentProtocol` 同范式）。度量：`run_icache_prefix.exs` 新增 `cross_run` 样本，5 个调用点（draft reasoning/structure、revision reasoning/structure、chapter mission）公共前缀均覆盖 L1 边界（如 draft_reasoning `2675/3654 (0.7321)`，boundary=2634；mission `1270/2782 (0.4565)`，boundary=1160），`enforce=true` 时脚本对覆盖做硬断言；报告 `artifacts/scenario-invariants/icache-cp-d.md`。补 3 条顺序回归测试（planner 起草、planner 修订、mission）。N-PLAN：planner/mission/drafting-flow/plot-outline focused tests 全绿。诚实边界：未做 CP-D 前的旧排序同口径数字（改动前无公开构造器可供度量），覆盖断言以绝对边界证明；live 质量 A/B 不在 CP-D 判据内。
- 2026-10-21 — **T6 CP-AB MBC/A3/A4**：`tool_call_compliance.exs stub` pass_rate=**1.0**（2/2）；`continuation_judgment.exs stub` protocol=1.0 / direction=0.5，为既有 stub 方向 fixture 不足，不作为 CP-AB 质量基线。LM Studio live 原始 usage 无 `cached_tokens`（仅 prompt/completion/total + reasoning_tokens）；短流式 TTFT=**1365ms** / latency=1366ms（token 计数 0，流式 usage 未返回）；`lms ps`：`qwen3.8-flash-next@q2_k` / context 262144 / parallel 3 / TTL 空。其他厂商 shell 无凭据，保持待核实。页面回归：`slice_verify.sh au02-candidate-continuation` PASS；`agentic-loop-gate-deviation-replan` 真实 Tauri PASS（修复续行合成步丢失 risk_hint 后，D4 gate deny → awaiting_author，writer 未派发）；`agentic-loop-budget-deviation-replan` 仍因既有 drift 未通过。
- 2026-10-21 — **T6 CP-AB B1/B2**：续行 call1 携带与 call2 相同 tools + `tool_choice: "none"`；`Provider.tool_call_prompt?/1` 改为以 tool_choice 判定，OpenAI/LM Studio 透传 `none`，Anthropic 省略 tools 并在 ProviderRun metadata 标记 `tool_constancy: :degraded`，Stub/SliceVerify 尊重 none。续行 prompt 按 L0+L1 重排（共同前缀：角色句 + 两种续行方式），未改规则语义。改后度量：`continuation call_pair 780/1940 (0.4021)`（改前 523/1683, 0.3108）；`conversation 525/6686 (0.0785)`；I-CACHE-2 tools 字节相等断言通过。MBC/live 工具倾向尚未跑。
- 2026-10-21 — **T6 CP-AB B3（VS-00H P1）**：`ProviderRunLog.usage_summary/2` 投影 `system_identity_ref`（从 run metadata 读，nil 省略）；activity API 测试断言 version/hash 可见且身份原文不进 payload。开发者 UI 显式展示仍未做。
- 2026-10-21 — **T6 CP-AB A2 TTFT**：`Usage.ttft_ms` 落地；OpenAI-compatible / Anthropic stream 在首个 text/tool delta 记录，非流式响应构造器以 `latency_ms` 回填；`Usage.to_map` 随 ProviderOutput 持久化并进入 activity usage。测试：`usage_test`、OpenAI/Anthropic stream 首 delta、`provider_activity_service_test`。未做真实厂商 live 基线（A3）。
- 2026-10-21 — **T6 CP-AB A1 基线**：新增 `scripts/scenario_invariants/run_icache_prefix.exs`，在 Gateway 边界捕获 identity 注入后的 structured prompt，用生产 `JudgmentProtocol` call1/call2 prompt builders 度量。改前数字：
  - `continuation call_pair: 523/1683 (0.3108)`
  - `conversation call_pair: 525/5282 (0.0994)`
  报告：`artifacts/scenario-invariants/icache-before.md`、`icache.md`。诚实边界：本步只覆盖两处判断调用点的 prompt builder → Gateway 帧，尚未驱动完整 AgentRun 偏离链；A2 TTFT、B1 工具恒定、B2 续行重排、B3 activity 投影、A3/A4 厂商/运行侧核实均未开工；本步无阈值断言（I-CACHE-1 按计划 CP-C 后升 CI 阻断）。
- 2026-10-21 — **T6 前缀稳定性三项拍板 + 排期**（用户确认）：① L4 置尾为硬规则，前移须先有该调用点 MBC A/B 数据；L4 不再新增静态段，新增静态内容默认进 L1。② 调用对工具恒定默认开启，CP-AB 数据只决定是否按 adapter 回退；MBC 须专门断言 call1 在 `tool_choice: none` 下无工具调用倾向。③ CP-A 与 CP-B 合并为 CP-AB（度量无"改后"样本不可信；A 单独落是"只建工具不消费"的禁止形态），顺序 AB → D → C → E，C 带明确失败路径。附带：VS-00H 评审 P1（activity 投影 `system_identity_ref`）并入 CP-AB；I-CACHE-1 先报告、CP-C 后升 CI 阻断；VS-00I 待 CP-AB 实证后再 Frozen；身份文本保持 v1 不与 T6 捆绑。**排期：不插队 Q1c，CP-AB 排 Q1c 收口后首位、任何再碰 prompt 的工作之前。**
- 2026-10-21 — **T6 前缀稳定性契约落档（设计先行，不开工）**：T7 落地后实测身份 171 字符之后立即分叉——跨调用点分叉于角色句、同调用点跨轮分叉于首个动态字段（判断 context_block 把静态能力目录排在会话摘要之后；起草第 2 行即 run_id）、调用对分叉于工具集差异（call1 无 tools / call2 有）。契约 `contracts/VS-00I`：五层稳定度 L0–L4（厂商无关）、六段骨架映射与冲突裁决（⑤⑥置尾不动，有判例的位置要求优先于缓存）、调用对工具恒定、逐调用点映射表、十厂商适配矩阵、离线前缀共享度量为主 proof。用户明确：目标不只 LM Studio，厂商差异只进矩阵。顺序 A → B → D → C → E，判断 call1 重排放最后且以 MBC A/B 为硬门禁。队首不变。
- 2026-10-21 — **T7 CP1–CP3 实现完成**：`NovelAgent.Provider.SystemIdentity` 成为身份文本唯一真源；`Gateway.execute/4` 注入且幂等；ProviderRun metadata 携带 `system_identity_ref`（不落原文）；18 处调用点去产品自称 + I-SYS-2 守卫；`Usage.cached_tokens` 与 Anthropic `cache_control` 落地。证据：`system_identity_test.exs`、gateway I-SYS-1/幂等/共享前缀、全量 `mix test` 1570/0、`slice_verify au02-candidate-continuation` PASS + 测试库 ProviderRun ref、I1/I2/I3 全绿、MBC stub 1.0。诚实边界：真实 vendor cache hit 未测；`system_identity_ref` 的开发者 UI 展示未做。
- 2026-10-21 — 登记 T7 系统身份消息层：用户指出全 app 与 LLM 交互缺统一产品身份前提；代码核查证实零 `role: "system"`、18 处调用点三种产品自称、VS-00D §4.4 SYSTEM 块从未落地。契约落 `contracts/VS-00H`（Proposed）。关键裁决：注入点选 Gateway 而非 application 层（judgment_protocol 6 处 `[message | rest]` 首消息假设 + novel_agent 内部调用点可达性）；身份文本禁含输出格式/语言/角色名；trace 只落 `system_identity_ref` 不落原文（`system_prompt` 已是敏感键）；缓存是顺带收益不是动机，先让 `cached_tokens` 可测再谈前缀优化。T6 "静态段前置"改为依赖 T7。本次只落文档，不改代码，不改队首（Q1c 仍为唯一 next）。
- 2026-07-05 — 六方向由 prompt review 产出并登记；T1 为正确性回归（CP4 迁移丢失意图规则），优先于其余项。T2 与 ADR-0023 审计的「live provider tool calling 未验证」缺口合并为同一次经批准的 live 验证，不单独触发重型验证。

- 2026-10-21 — **CP-AB 以 Proposed 边界关闭（Goal G-B20+AB）**：重新度量 continuation `780/1940 (0.4021)`、conversation `525/6686 (0.0785)`；厂商凭据 unset；D5 legacy superseded。VS-00I 不 Frozen；恢复条件见契约 §13。不再以 CP-AB 名义继续 prompt 改动。


## 6. T6 冻结后真实调用对增量（2026-10-23）

来源：作者本轮直接授权；完整契约/证据与后续缺口见 `VS-00I` §15。

| checkpoint | 状态 | 证据 / 边界 |
|---|---|---|
| 生产调用对探针、通道盘点、原始 HTTP/SSE 与自测 | done | `scripts/model_contracts/README.md`；5 条探针自测；真实 call1 说明经生产截断规则进入 call2，重试不掩盖 |
| 现有可用 Provider 基线 | done | verified-20261023：DeepSeek 三组 call2 均 384；Strata 三组 call2 均 0，同请求 2138/2145；LM 未加载、其余缺凭据均 blocked |
| 证据驱动 adapter 小修 | 局部完成 | Anthropic 原生 none 保留 tools、Strata 自有 execute 标记降级、非流式 TTFT 改未知；无公共业务层 Strata 特判 |
| 真实入口回归 | done | `su01-provider-strata-local` 真实 Tauri PASS，turn `message_a4c200c1-70f2-4a68-8c7d-cd4c506efea1`；不代表 Strata 缓存已修好 |
| 完整厂商缓存覆盖 | 未闭环 | Strata 服务端前缀/parking、Anthropic live 与断点分块、其余云端凭据、LM 已加载模型基线，见 VS-00I §15.3 |

开工七问：Contract=VS-00I/Provider execution/Usage；Invariant=工具选择语义、叙事绑定、
真实 usage、不混淆未知与零；Boundary=novel_agent 与脚本（novel_application 仅消费生产构造器，
无产品改动）；Consumer=生产判断两次调用及开发者 ProviderRun；Proof=探针/Provider 测试、全量后端、
xref/arch、I1/I2/I3/N-NARR/I-CACHE、静态扫描；Acceptance Driver=既有外部 Tauri driver，
产品验收感知=no；Exploration=不适用，本增量不物化小说要素。

安全边界：仅脚本内虚构样书发送到已有 Provider；既有桌面凭据只读装入当前 BEAM，
不写全局配置、不升级工具、不自动加载/切换本地模型。首次外部基线被自动审批以潜在作品
外发为由拒绝；生成 fixture-audit.json 证明无实际作品/会话后经复核允许。所有前序异常报告
保留，当前结论仅引用 verified 批。


### 最终验证与并行工作区边界

- 当前 HEAD（`bb977f52`）+ 仅本次 Provider/探针文件的隔离快照：`mix test` **1836/0**。
  快照基线与逐文件 SHA256：`artifacts/model-contracts/provider-cache-snapshot.json`；
  全量日志：`artifacts/model-contracts/provider-cache-snapshot-test.log`。
- 共享工作区首轮：**1844 tests / 1 failure**，来自另一个并行改动中的
  `NovelDomain.ConfirmationBindingTest`「reject answer is not a confirm」：domain 新增
  idempotency_key/trace_ref 必填，旧 reject 用例未补齐。该改动不属于本任务，未修改或掩盖；
  日志 `artifacts/model-contracts/provider-cache-full-test.log`。已有 unused 测试 helper 警告保留。
  随后并行任务以 `a1fc6ae8` 提交补齐 reject 用例，本任务未修改其代码；最新共享工作区
  全量 **1844/0**，日志 `artifacts/model-contracts/provider-cache-current-final-test.log`。
- `mix compile --warnings-as-errors`、xref 无环、arch、quality manifest、探针 5/0，
  I1/I2/I3/N-NARR/I-CACHE 均有独立日志。`pnpm typecheck` / `pnpm lint` 通过，未改前端产品代码。
- 最后真实 Tauri 复验 PASS（当前 summary turn 为上述 a4c200c1）；中间一次页面初始化超时，
  未改产品重跑恢复，失败日志保留在 `artifacts/model-contracts/provider-cache-tauri-timeout/`。
- 统一扫描命令 `bash scripts/ai_static_scan.sh --top 10`；首跑 manifest 过期，最终经
  `task_done.sh` 重新生成收尾证据后复跑，结果以 `artifacts/static-scan/{report.json,top10.md,disposition.md}`
  为准；两条既有 gitleaks disposition 不改，不修无关历史/不绕过门禁。

## T3-T5 当前语义审计与承接

**2026-12-09 按作者目标复核。** T3′ 要保护的是作者改变方向、恢复写作以后，已经完成的动作不会再执行。真实已提交的结果才能证明此前发生了什么，模型重新抄一遍计划即使完全一致，也不能证明那一步已经提交成功。依统一主 Agent 的按需规划原则，完整计划前缀校验及专用 fixture 维持 superseded，恢复、重规划与效果幂等由 [B91](B91-agent-turn-step-execution.md#1310-前后端业务事实交付与消费收敛) 验证。[愿景 §2.1](../../docs/design/00-vision-and-engineering-roadmap.md#21-agent-系统的核心会话结构) · [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)

- 状态：**blocked（2026-10-31 CP0 done；T4 finding 结构渲染+单测完成；D2 页面 driver 超时待 reanchor；T3 已按 2026-11-13 作者选 A 待实施；T5 已由作者 2026-11-13 移除，不再阻塞）**。
- 来源：本文件 §3 T3/T4/T5 与 [全量对账 E05](../2026-10-27-design-to-execution-reconciliation.md#45-其余任务)。旧任务表含七月协议假设，须先按当前 B26/B27 单调用主链及 [ADR-0031](../../docs/design/adr/ADR-0031-core-chain-semantics-narrowing-v3.md) 复核；ADR-0022 保留历史血缘，不恢复其已被替代的协议形态。
- 下一步：沿现役计划起草/修订 producer、完成前缀/cursor、finding 观察渲染、计划面板来源绑定与 N-NARR 证据逐项核对，记录已实现、需补接线和需修订的旧表述；现有工具/字段能满足的直接复用，不先冻结 `revised_tail` 等旧建议字段，也不恢复两段式调用。
- 完整后果：T3 保持真实已完成步骤与执行历史，修订不重放已完成副作用或错位 cursor；T4 保留 finding 的 gate/severity/summary、来源与覆盖信息，裁剪不得伪造完整观察；T5 已移除（作者 2026-11-13 决定计划面板步骤描述不需要 provenance/测试），不再要求该闭合。契约、实现、局部负例与外部真实页面分别取证，不能用一次 prompt 快照关闭整个范围。
- 依赖与边界：与 B43 的逐步裁决/执行、B45 的必要 schema、B39 的观察消费协同，职责仍由原任务负责，不另建规划器或 prompt 体系。T6 已完成的前缀治理、T7 身份注入不重做；live vendor/cache、developer 身份展示等原条件项不混入本次 T3–T5。若需实模验证，先提交具体样本/预算与资源安排，不因排入候选自动运行。

### T3-T5 CP0 现役核对（2026-10-31）

| 项 | 现役实现事实 | 结论/缺口 |
|---|---|---|
| T3 修订协议 | 现行单调用 `agent_plan_revision`，prompt 要求「输出完整修订后计划；已完成前缀保留，未完成追加/替换」；`revision_meta` 由 app 生成 plan_revision；无 `revised_tail`/废弃列表字段（旧七月建议已被 B26/B27 单调用取代）。 | 旧 revised_tail 不再适用；但「保留已完成前缀」目前靠 prompt + runtime cursor，**无确定性合并/前缀 hash 校验**；需补 focused 测试/必要时机械校验，不能只信模型。 |
| T4 finding 观察保真 | `observation_lines/1` 只渲染 `observation_id / observation_type: summary`，`take(-8)` 截断；finding gate/severity/summary/来源/覆盖在 structured_payload，不进修订 prompt。 | **真实缺口**：修订观察保真不足；需按 AssemblyPolicy 字符预算紧凑渲染 structured finding 字段，不能裁剪成伪造完整观察。 |
| T5 PlanStep.description 溯源 | 计划起草/修订有 `author_narrative_source`（author_reasoning 的 content/tool_arguments 源绑定）；`PlanStep.description` 未做 per-description hash，ProviderRunLog 不存 arguments 原文；N-NARR driver 只验 reasoning 前缀。 | **removed（2026-11-13 作者决定）**：计划面板步骤描述不需要 provenance/测试；不实施、不涉及 schema/迁移，不阻塞 T3/T4。 |
| 依赖/去重 | B43 裁决、B45 schema、B39 观察消费；T6 前缀/T7 身份已完成不重做。 | 边界确认。 |

**CP1 计划**：
1. T4 先做最小机械渲染（structured_payload 的 finding 字段 + 预算/截断标记），focused prompt 测试 + D2 场景复跑；
2. T3 补确定性前缀/cursor 测试；若证明需要机械合并再冻结契约，不恢复 revised_tail 字段；
3. ~~T5 provenance~~：2026-11-13 作者决定移除，不实施、不涉及 schema/迁移。
- 不调用真实模型；不恢复两段式调用；不改 ADR-0022 分类。

### T4 实施记录（2026-10-31）

- `quality_observation` 的 structured_payload 增加 `findings`（原只有 finding_count/policy_action），保留 gate/severity/summary 等结构事实。
- `AgenticPlanDraftPlanner.observation_line/1` 对含 findings 的观察追加：
  - 上/下限 5 条，summary 240 字；超限显式 `finding …(+N)`，不伪造完整观察；
  - 渲染 `finding [<gate>, severity=<severity>] <summary>`，summary-only 不再冒充完整 finding。
- 测试：`agentic_plan_draft_planner_test` 新增 7 findings → 5 条 + `…(+2)`，并断言 gate/severity/明细；39/0。
- 全量 backend **1056/0**（首次 AgentRunRuntime 既有 flake，单测复跑通过，登记非本次回归）。
- **未闭环**：T4 真实页面 D2 场景复跑一次超时（app log 有 plan_revised/artifact_superseded/run_completed，但 driver 未写出 ui-state；根因未定位，未据此宣称页面 PASS）；T3 完成前缀无机械 hash 校验（2026-11-13 作者选 A 待实施）；T5 已由作者 2026-11-13 移除，不再要求。
- 未调用真实模型；未改 schema/迁移。

### T4 页面复跑记录（2026-10-31）

- 运行 `agentic-loop-quality-deviation-replan` 一次：AgentRun 事件链出现 `plan_revised(agentic_deviation:D2)`、`artifact_superseded`、`run_completed`，但 native verifier 360s 内未读到 `slice_verify.ui_state.done`，driver 未写出 ui-state → 场景未 PASS。
- 按同因预算未重复盲跑；不把局部 prompt 测试/事件链当真实页面 PASS。D2 流程走的是判断②续行，不是 `AgenticPlanDraftPlanner.revision_prompt`，T4 finding 渲染的页面消费者尚未找到；需要先定位该 driver 超时根因，再选一个真正消费 revision_prompt 的页面入口。

### T3 前缀确定性（可独立推进，2026-10-31）

- 状态：**todo（作者 2026-11-13 选 A：维持完整计划契约，修正 slice_verify 修订 fixture 为真实形态后接入校验；功能契约与校验保持不变）**：`AgenticPlanDraftPlanner.enforce_completed_prefix/2` 与 4 条单测已实现（44/44），但接入 revision 构建链后改变「计划耗尽」既有契约（B31/B23 两个 flow 测试在 20s 内仍未进入 awaiting_author，而是继续执行探索步骤），属与 plan cursor/运行期步骤状态未协同；已回退生产接入，保留未接线纯函数与单测作为设计基础。
- 未接线实现：按 `run.completed_step_refs` 对应当前 plan 前缀校验身份字段；模型只产尾部时机械前置；空尾/仅重复前缀报 `:empty_revision_tail`。
- 回退证据：接入后 `AgentRunJudgmentPlanFlowTest` 2 例失败（延长到 20s 仍不达 awaiting_author），回退后 53/53 全绿、全量各 app 0 failures；未改断言、未放宽守卫（超时仅用于诊断，已恢复原值）。
- 下一步（T3′）：先与 plan cursor/运行期步骤状态协同设计（机械合并后 cursor 定位、已完成步骤是否重入 plan.steps、耗尽判定口径），再单测级验证接入，不重复盲接生产。
- 残余：确定性前缀校验未接入生产；T3 原 prompt 前缀稳定性快照对比未单独新增（既有 I-CACHE/VS-00I 覆盖）；T4 状态不变，T5 已于 2026-11-13 移除。

### 阻塞记录（2026-10-31）

- **T4 页面**：`agentic-loop-quality-deviation-replan` 复跑一次，事件链已到 `run_completed` 且存在最终 turn_result，但 driver 未写出 ui-state、verifier 未 PASS；未定位到产品错误（事件/预算正常），按同因预算停止，登记 driver/evidence reanchor。D2 流程不消费 `revision_prompt`，需另找真正消费入口。
- **T5 provenance**：**removed（2026-11-13 作者决定）**——计划面板步骤描述不需要 provenance/测试；A/B/C 选项作废，历史保留。
- **T3**：完成前缀只靠 prompt+cursor，无确定性校验；需补规划器测试/必要时机械合并，不恢复 revised_tail。
- 未裁决/未定位前不改 schema、不重复盲跑、不宣称页面 PASS。

#### T3′ 第二次尝试（校验模式）与暂停（2026-10-31）

- 实现（保留、未接线）：`AgenticPlanDraftPlanner.validate_completed_prefix/2`——只校验不合并：修订计划必须以已完成前缀（按 completed_step_refs 对应当前 plan 前缀的身份字段）开头且长度大于已完成数，否则 `{:error, :completed_prefix_changed}` 走既有结构纠错。4 条单测（planner 44/44）。
- 接入 revision 构建链后 `AgentRunJudgmentPlanFlowTest` 2 例失败（B23 plan-exhaustion fixture 的修订计划只有 1 步尾部、无完整前缀；B31 slice_verify 修订 packet 同样无前缀/新尾部）→ 校验触发结构纠错改变事件链，未达 awaiting_author。已回退接入，保留未接线校验函数与单测；回退后 52/52 全绿。
- 根因（契约问题，非实现 bug）：现行 prompt 要求“完整修订计划并保留已完成前缀”，而 B23/B31 的 test-support 修订 fixture 仍按“只给尾部”生成；两者不一致。是否允许“模型只产尾部”是产品契约选择，需作者裁决：
  - **A（推荐，最小）**：维持“完整修订计划”契约——适配 slice_verify 修订 fixture（返回前缀+尾部）并接入校验；真实模型按 prompt 给出完整计划。
  - **B**：支持“只产尾部”目标形态——需 plan cursor/运行期步骤状态协同设计（合并后 cursor 定位、已完成步骤重入、耗尽口径），范围较大。
  - **C**：登记 known-gap，不实施确定性前缀校验。
- 未代签：该选择不改变 T4/T5 状态；不新增 schema。

#### 2026-11-13 作者选 A：修正 fixture，保留契约与校验

- **原则**：功能/契约为主，测试 fixture 跟随。slice_verify 修订 fixture 只返回尾部，与「模型返回完整计划」的功能契约不一致，属 fixture 失真，不是功能缺陷。
- **决策**：维持 prompt 的完整修订计划契约；把 slice_verify 修订 fixture 修正为「已完成前缀 + 尾部」；接入 `validate_completed_prefix/2`（只校验不合并）；不恢复 revised_tail、不改 schema。
- **验收**：B23/B31 flow 测试恢复；planner 44/44；校验负例（缺前缀 / 空尾 / 仅重复前缀）保留。
- **边界**：本项不改变 T4/T5；真实模型行为仍归 B42/I10。

- **2026-11-27 B87/R08 §48.2 交叉核验（状态仍 todo）**：当前纯前缀校验无生产调用者。独立现役 judgment_plan_v1 修订接收探针：正对照通过，改写已完成前缀、仅尾部、无新尾部三非法输入均 accepted/version 2/passed，纯校验对照均拒绝。见 [B87 §48](B87-model-interaction-request-projection.md#48-域②意图判断与计划首轮义务交叉核对2026-11-27) 及 `artifacts/slice-verify/b87-r08-cross-audit-intent-01-20261127/plan-revision-prefix-probe-v2.log`。未运行下游执行，保持原作者选择 A 和原验收要求；不另建任务，不在 CP0/CP1 修实现。

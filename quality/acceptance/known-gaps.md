# Known Acceptance Gaps

> 2026-11-29 桌面原生一刀切收敛（B87 R08 主线）：依作者拍板，彻底退役移除浏览器/Headless Chromium 验收体系（`--surface browser`、`slice_verify`、`e2e_aggregate`、`dogfood_run`、`frontend/slice-verify/*` 及 189 个 Chromium 驱动旧 manifest），正式验收表仅保留真实 Tauri 窗口外部系统级驱动（`scripts/native_*` / `scripts/macos_cgevent_*.swift`）承接的 **43 个原生场景 + 1 个 draft**。下方早年历史段落中提及的 browser-surface / aggregate 记录仅作历史演进备查，不再代表现役入口。

> 2026-10-31 C06 执行更新：作者已选择退役 APP 固定补候选目标；`au02-candidate-fallback-ui` 已从 registry/manifest 移除并进入下方 retired 表，替代证据为有效候选链 `au02-candidate-continuation`、坏协议友好失败链 `au01-frame-validation-friendly-error` 及 JudgmentProtocol 有界纠错单测。唯一执行来源见 [B40 §13](../../tasks/slices/B40-judgment-era-acceptance-reanchor.md#13-候选失败策略裁决材料)。

本文件登记已经进入 manifest、但当前不能作为质量 gate 执行的场景。Known gap 不是通过状态，也不能进入 `pr-smoke`。

## 当前 blocked 场景（2026-10-27 B40 复核后）

> 本表只列 registry 中 `status: blocked` 且仍需 gate 的场景；已正式退役对象见下方 `retired` 表，不在此重复。B40 目标场景的逐份结论见 [B40](../../tasks/slices/B40-judgment-era-acceptance-reanchor.md) §7–§10。

| 场景 | 类型 | blocked 原因 | 触发 re-anchor |
|---|---|---|---|
| `author-behavior-real-llm-subset` | `credential_blocked` + 预注册窗口 | registry `status: blocked`：需要作者授权资源窗口 + B42 预注册/单槽卸载/model_behavior 证据链；未预注册不运行真实模型，stub 不代签语义 | 作者授权窗口 + B42 预注册后复跑；保持 release-real-llm gate 未启用 |
| `b27-request-source-native` | `credential_blocked` + 复跑窗口 | registry `status: blocked`：真实模型 scoped evidence 已 PASS（cp3c），复跑依赖 Strata 单槽资源窗口/预注册；语义仅覆盖本批 M1/M2，不进入 nightly | 单槽窗口 + 预注册后按 B27 文档复跑 |
| `au15-evidence-seeking-native` | `credential_blocked` + 人工复核 | registry `status: blocked`：scoped 机制/模型行为证据已执行（au15cp1a）；正式 A1/A2 须 D6-A setup（真实模型创作 + 外部页面采纳前置章节）与作者/指定评审语义裁决，复跑依赖单槽窗口/预注册 | D6-A setup + 单槽窗口 + 人工复核 |
| `b26-author-question-roundtrip` 扩展故障/作用域义务 | `reanchor_pending` | 当前主输入三种回答、空白、显式新讨论、多问题分页恢复及相互隔离，标准原生批次已 PASS；原扩展 author_choice 丢回执、跨 run/跨作品/只读历史负例需按当前真实机制核定，不把旧固定 provider 调用数当准则。 | B87 R08/Q3D 关联恢复及后续消息身份/结果范围收口，复用当前原生入口，不重复本次已通过核心。 |

登记批次：`tasks/slices/VS00D-G-GAP-RECONCILIATION.md`（2026-10-24）、B27 CP3c/CP3d-B 退役批次（2026-10-24）与 B40 复核批次（2026-10-27）；下一批开工前重扫差距台账时复核本表。

### 2026-12-05 B84 数据库资源契约迁移

历史测试库已按作者裁决清理。依赖旧 frozen full、历史 dogfood 或跨批次 SQLite 恢复的验证（包括 B87 R01 历史成本诊断及后续相关复核）不再具有可直接复跑的源库。旧报告继续作为历史事实；需要新的真实验证时按现役契约、统一素材及独立批准的 run 重新锚定，不从真实 stage/dev 隐式复制，不重新创建原历史库。DB 相关自动 CI 暂无已批准的无人值守资源授予通路，按 fail-closed 处理；本条不改变原 registry、业务验收义务或既有 verdict，不计 PASS。B84 CP4/CP5 继续开放。

2026-12-06 退役实施：旧 stage 启动/专用进程验收、B28 跨失败批次整库回放、B71 restored-pending 整库恢复、R01 固定历史 full 重建和一次性引用源核对入口已物理删除。保留 B28 原 48 项、B71 同一 run 的实际作者采纳/Why/恢复及 R01 完整副本一致性与业务测量义务；历史 supplemental 义务如仍适用须在当前同源原生场景重锚，不以退役代码冒充业务已验。三库专项实际通过且资源已回收，后续 CP4 删除回归以无库规则为证，不代签 SQLite IO、原生业务或 CI/提交门禁。


2026-12-06 本轮 B84 紧急治理实施交付收尾：上文 CP4/CP5 为历史阶段状态；旧 schema 迁移专项按作者裁决退役，原始 C5 4124/4125 保持不变。Mac release 隔离运行证明、Windows/Linux 实机及远端 CI 授权通道仍未验收，具体见 B84 最终收尾；R01/R19 业务义务不变。

## Gap 类型词表（B41 CP5）

`known-gaps` 与失败证据必须能区分根因类型，不能一律写 blocked：

| 类型 | 含义 | 处置方向 |
|---|---|---|
| `implementation_missing` | 目标能力尚未实现或已被架构演进取代 | 由承接 slice 实现，或正式退役 |
| `driver_stale` | 生产链已演进，验收 driver/manifest 仍等待旧事件/旧 profile | 重锚到当前生产链或退役（B40） |
| `evidence_missing` | 实现存在但缺独立真实页面/真实模型证据 | 补证据（B42/B40），不得用局部测试代替 |
| `retired` | 对象/链路已正式退役 | 从 manifest/registry 移除，不恢复旧对象 |
| `reanchor_pending` | 判断纪元/契约已变，等待重锚 | B40 统一重锚 |
| `credential_blocked` | 缺外部凭据/平台 | 只能 blocked，不能 PASS |

### 2026-10-27 B41 发现登记（不改 registry 状态，交接 B40/B42）

| 对象 | 类型 | 证据/原因 | 接手 |
|---|---|---|---|
| `vs10-observability-spine`（pr-smoke，active） | ~~`driver_stale` + `reanchor_pending`~~ → **B40 CP3 已重锚 PASS（browser-surface）** | key events 迁 judgment 链 + 父子 turn 关联修复；`artifacts/slice-verify/vs10-observability-spine/`（verdict pass，git_head d6bc69a4，summary surface=browser/driver=headless-chromium，非原生 PASS）。 | 已关闭（native 覆盖仍属汇总 gap） |
| `e2e-01-full-chain` E4 `e2e-01-downgrade-real-page` | ~~`implementation_missing` + `reanchor_pending`~~ → **B40 CP3 已 retired** | 判断纪元后无 multi-step MicroPlan 生产者，action_scope 阈值静态不可达（B13B D7）；B40 正式退役并重指 E4 替代证据 `agent-step-regate`。 | 已关闭（替代证据 = `agent-step-regate` 当前 PASS + `gate_order_closure_test` 单测） |
| E10 持久化闭环（e2e-01-full-chain 内） | `evidence_missing` | 无独立真实页面 artifact，只有局部 mix 证据；B41 CP3 按 evidence_missing 处理。 | AU-07 cross-reference 补真实页面证据；补前 aggregate 不 PASS |
| `b27-natural-author-intent` / `b34-author-intent-corpus-fixtures` | 原 draft → **retired（2026-11-29，B87 现役验收收敛）** | B27 草案以已实现的角色主档案身份修订为能力缺口，复合场景/入口未实现且结构过时；B34 草案重复描述现有 ExUnit fixture，无独立 driver。均删除 manifest/registry，不再等待旧入口。 | B27 原自然语言义务及五个 known-gap 保留，按现 B33/B28/B29/B71/Q1C 等真实消费者及当前契约重锚；B34 现有确定性测试保留，不代实模。历史测量不改签，未证义务不销账。 |
| 真实模型 pass verdict（所有 provider≠slice_verify） | `evidence_missing` | B41 CP4：真实 provider 的 pass 需 B42 模型行为证据；B41 不写 PASS verdict（读方 evidence_missing）。 | B42 CP1/CP2 |

### 2026-10-27 B40 CP1 重锚结果（AU11）

> **2026-10-28 B61 已关闭**：两条场景已补齐 native AX/CGEvent driver/evidence 并取得原生 PASS，registry 已 active；下方 browser-surface 预验记录只作过程历史。

| 场景 | 结果 | 证据 | 备注 |
|---|---|---|---|
| `au11-quality-diagnosis-message-envelope` | **blocked（B40 CP1 重锚完成，native PASS 未闭环）** | `artifacts/slice-verify/au11-quality-diagnosis-message-envelope-tauri/summary.json`（**browser-surface 机制预验**：surface=browser/driver=headless-chromium；verdict 已改写 status=skipped，reason=native_system_driver_missing，旧 pass 归档 `verdict-history/`） | native 系统级驱动未实现（TAURI_NATIVE_SYSTEM_DRIVER allowlist 不含）；不得用 browser 证据改 active。触发=实现 native AU11 driver + evidence checker + allowlist 注册后原生复跑 |
| `au11-missing-workstate-policy` | **blocked（B40 CP1 重锚完成，native PASS 未闭环）** | `artifacts/slice-verify/au11-missing-workstate-policy-tauri/summary.json`（browser-surface 机制预验；verdict status=skipped，reason=native_system_driver_missing） | 同左；覆盖如实（空 context_refs）+ 判断 prompt 0 章事实不编造 + 要求补材料的断言已重锚可复用 |


### 2026-10-27 B40 CP2 / native surface 结论（blocked 与 retired）

> **2026-10-28 B61 已关闭 AU07 三场景的 native 缺口**（原生 PASS，见下「B61 native 关闭」节）；下方 blocked 结论保留为历史。

| 对象 | 类型 | 原因 | 触发/替代 |
|---|---|---|---|
| `au07-tooltrace-registry-redacted-io` | blocked（`native_driver_missing` + `step_trace_not_persisted`） | ① native 系统级驱动未实现；② 判断纪元 AgentRun 内部只读步 DecisionTrace 未持久化（`do_execute_tool_step` 丢弃 trace；真实 run 按 step turn_id 查询 TraceRepository=0 条），ToolTrace registry/redacted I/O 无当前持久回查路径。ToolTrace 实现仍在。 | 实现 AgentRun step trace persistence + native driver 后重锚复跑；不得用历史 lmstudio summary / browser 机制预验代签。失败证据只读保留：`artifacts/slice-verify/au07-tooltrace-registry-redacted-io-tauri/`（`trace-query.json` count=0） |
| `e2e-01-readonly-tool-trace` / `e2e-01-replay-report` | blocked（同上） | 同一 step trace 持久化缺口 + native driver 未实现；原「纯只读 turn + 持久 ToolTrace 回查」无当前生产者 | 同上 |
| `e2e-01-downgrade-real-page` | **retired** | 判断纪元无 multi-step `%MicroPlan{}` 生产者，`action_scope` 降级静态不可达 | `agent-step-regate`（当前 12 门 allow 路径真实页面 + author-safe why）+ `gate_order_closure_test`（blocked 路径单测） |
| `au07-gate-reason-why` | **retired** | 同上；持久 replay summary 无 gate-blocking why 文本来源 | 同上 |
| `gap-wt04-non-exploration-frame-badges` | **retired** | B26（`5ce6261d`）起 `JudgmentProtocol.frame_type/1` 只产 `creative_exploration/capability_gap/casual_reply`，`question_answer/meta_discussion` 无生产者（前端 badge 文案残留但无消费者）。历史 07-24 证据早于该收窄，不能作为当前证据。 | `au01-ordinary-chat-two-turn-roundtrip`、`au01-turnresult-recorder-ui-consistency`（frame 展示一致性）current-HEAD browser-surface 复跑；B26 决策为语义收窄真源 |
| `agent-provider-streaming-progress` | **retired** | `provider_progress_v1` profile/计划目录/预算已退役（B27 CP3c/F10） | `agent-provider-execution-stream-unified`、`agent-provider-execution-error-author-safe` |
| `au10-micro-plan-entry` | **retired** | F14 legacy MicroPlan 入口语义已退役 | `pr-smoke-core-reply`（新增当前可执行 pr-smoke 场景，判断纪元普通回复链）+ `p1-chapter-plan-minimum`/`b71-authoring-planning` 规划链证据 |

| `au02-candidate-fallback-ui` | blocked（`implementation_missing`/契约演进） | 判断纪元候选帧只能由 `propose_creative_directions` 工具产生；坏/空候选 payload 在协议校验层安全失败或落为 `casual_reply`（候选被丢弃），到不了应用 `Planner.fallback_candidates`；应用兜底代码仍在但无当前可达生产者 | 触发=协议/产品裁决允许 creative_exploration 空候选进入应用兜底，或真实模型产出该路径；不得用旧帧纪元证据代签 |
| `au01-garbage-json-recovery` | **retired** | 判断纪元 provider 契约=自然语言 content+可选原生工具调用，不再要求可解析 JSON 结构；旧「乱码 JSON 降级」无当前生产者 | `au01-frame-validation-friendly-error`（协议损坏安全终局）+ `agent-provider-execution-error-author-safe` |
| `au02-candidate-fallback-ui` | **retired（B40-C06=A，2026-10-31）** | 作者裁决退役 APP 固定补候选目标；坏/空候选由 JudgmentProtocol 有界纠错，仍失败时作者可见安全终局，不伪造候选 | `au02-candidate-continuation`（有效候选继续对话 PASS）、`au01-frame-validation-friendly-error`（坏结构友好失败/恢复 PASS）、`judgment_protocol_test` 有界纠错重试矩阵 |

## 2026-10-27 B40 CP3 当前 PASS（browser-surface，如实标注）

> 下面场景为 current-HEAD 真跑 PASS（`tauri_slice_verify` 默认 Playwright→Vite，summary `surface=browser/driver=headless-chromium`，**不是原生系统级 PASS**）；真实模型语义归 B42。

| 场景 | verdict | git_head | 备注 |
|---|---|---|---|
| `au01-empty-message-guard` | pass | d6bc69a4 | driver 按当前产品「空输入禁用发送」重锚 |
| `au01-ordinary-chat-two-turn-roundtrip` | pass | d6bc69a4 | 判断纪元两轮 reply 链 |
| `au01-frame-validation-friendly-error` | pass | d6bc69a4 | S7 友好终局（不锁文案版本） |
| `au02-natural-exploration-no-slot-form` | pass | d6bc69a4 | judgment creative_exploration + 无工具/采纳卡 |
| `agent-step-regate` | pass | d6bc69a4 | E4 替代证据；12 门 allow lineage + author-safe why/gate 断言 |
| `pr-smoke-core-reply` | pass | d6bc69a4（F14 新增） | pr-smoke 当前可执行最小真实路径 |

**原生系统级覆盖现状（2026-10-28 B62 后）**：AU11×2 + AU07×3（B61）与 B40 CP3 家族 6 个 tauri 场景（B62：au01×3、pr-smoke-core-reply、au02-natural、agent-step-regate）已取得 `driver=ax-native-system-ui / surface=tauri` 原生 PASS，共 **11 个场景 native 覆盖**。`vs10-observability-spine` 注册 surface=browser（browser 场景）按设计保留 browser 证据；`tauri_slice_verify` 默认 driver 仍是外部 Playwright→Vite，Tauri 窗口仅启动——**其余 nightly 场景的 PASS 不得读作原生交互通过**（B40 §10.2 未复跑债务），native 覆盖按需逐场景补齐（同一 B61/B62 harness）。

### 2026-10-27 B42 证据分层发现（known-gap 候选登记）

| 对象 | 类型 | 证据/原因 | 处置/触发 |
|---|---|---|---|
| 历史原生/实模证据缺 B42 CP2 证据字段（`base_refs`、观察 `outcome/source_revision/coverage`、`preparation_outcome/stale_on_restore`） | `evidence_missing` | `artifacts/quality-accept/b42-cp1-cp3/evidence-chain-p1-chapter-draft-generation-native.json`、`evidence-chain-agentic-loop-plan-replan-reasoning.json`：旧 artifact 未记录这些字段，补写=伪造；只能 `binding=unknown/partial`，不得提升为模型行为 PASS | 后续真实模型 run 按 B42 CP2 字段落盘后再评估；旧证据保持只读 |
| 历史原生/实模证据缺 B42 CP1 模型行为判据元数据（`retention_wording{text,ref,tuned:false}`、独立 `attempts.json`、`params/actual_model` 来源） | `evidence_missing` | `artifacts/quality-accept/b42-cp1-cp3/`、p1 native artifact：无法从旧日志反推 | 新预注册批次补齐；在此之前 release-real-llm 只能 evidence_missing(67) |
| `release` / `release-real-llm` registry 为空、gate 未启用 | 有意未闭环 | `quality/acceptance/tiers.md`：不注册占位/blocked 假场景；`release` 首批候选待 B40 重锚 + release gate 启用；`release-real-llm` 首场景=AU-15（B42 CP4，依赖 ADR-0030 Accepted） | 作者接受 ADR-0030 后 CP4 预注册；否则保持空与 not_run |
| 真实 provider PASS 的模型行为判据 | `evidence_missing` | B41 CP4 + B42 CP1/K5：真实 provider runner 成功但缺 `model_behavior` 证据一律 evidence_missing(67)，不得写 PASS | B42 CP2/CP4 + 新预注册批次 |

### 2026-10-28 B61 native 关闭（5/5 原生 PASS，driver=ax-native-system-ui）

由 [B61](../../tasks/slices/B61-native-acceptance-driver-coverage.md) 在真实 Tauri 窗口上以 AX/CGEvent 外部驱动取得原生系统级 PASS；证据目录为既有期望路径（原 browser-surface 证据已只读保留为 `*-tauri-browser-surface-preserved-*`，调试失败批次 `*-native-dev*` 只读保留）：

| 场景 | native summary | 结果 |
|---|---|---|
| `au11-quality-diagnosis-message-envelope` | `artifacts/slice-verify/au11-quality-diagnosis-message-envelope-tauri/summary.json` | native PASS 42/42 checks |
| `au11-missing-workstate-policy` | `artifacts/slice-verify/au11-missing-workstate-policy-tauri/summary.json` | native PASS 41/41 checks |
| `au07-tooltrace-registry-redacted-io` | `artifacts/slice-verify/au07-tooltrace-registry-redacted-io-tauri/summary.json` | native PASS 29/29 checks · trace count=1 |
| `e2e-01-readonly-tool-trace` | `artifacts/slice-verify/e2e-01-readonly-tool-trace-tauri/summary.json` | native PASS 29/29 checks · trace count=1 |
| `e2e-01-replay-report` | `artifacts/slice-verify/e2e-01-replay-report-tauri/summary.json` | native PASS 29/29 checks · trace count=1 |

判据未削弱：AU11 覆盖 frame_type/decision_type/reply_record/回复字节=provider 输出/判断 prompt 真实作品事实（1 章/0 章）/author-safe why/无工具无采纳无写入；AU07 覆盖 orchestrator allow_tool + context.characters + toolbox roster 成功 + 持久 trace registry snapshot/合同 refs/grant summary/redacted IO/no-provider ReplayReport 六问/无生产写入。5 场景 registry 已由 Lead 按证据改 `active`；最终 HEAD 新鲜度复跑记录见各场景提交后批次。

### 2026-10-27 B59 修复复核（scoped PASS，browser-surface）

| 场景 | 结果 | 证据 |
|---|---|---|
| `au07-tooltrace-registry-redacted-io` | **scoped PASS**（browser-surface；native PASS 未闭环） | `artifacts/slice-verify/au07-tooltrace-registry-redacted-io-tauri/`：`trace-query.json` **count=1**（step turn_id=`message_…:agent:3`），tool_trace_refs 含 registry_snapshot/input+output contract_refs/grant_summary（write scopes 空）/io_redaction(input/output_payload_stored=false)；ReplayReport no-provider |
| `e2e-01-readonly-tool-trace` | **scoped PASS**（browser-surface） | summary：`TraceRepository.list_by_turn` 回查 tool trace ref、no adoption/write |
| `e2e-01-replay-report` | **scoped PASS**（browser-surface） | VS-06 六问 answered/not_applicable、`provider_called=false`、chain 含 frame/plan/decision/tool_trace/turn_result |

> 三个场景 registry 仍为 `blocked`（唯一原因 native driver 未实现）；B59 产品缺口已关闭，验收驱动缺口仍需独立批次。B40 记录的失败证据路径已被本次修复后 scoped PASS 覆盖（同一目录），历史失败结论保留在 B40 §9 与本文件历史段落。

### 2026-10-28 B62/B63 关闭记录

**B62（native 覆盖二批）**：B40 CP3 家族 6 个 tauri 场景取得原生 PASS（`driver=ax-native-system-ui / surface=tauri`，provider=slice_verify，证据 `artifacts/slice-verify/<scene>-tauri/summary.json` + verdict）：au01-ordinary-chat-two-turn-roundtrip 37/37、au01-empty-message-guard 33/33、au01-frame-validation-friendly-error 29/29、pr-smoke-core-reply 37/37、au02-natural-exploration-no-slot-form 30/30、agent-step-regate 38/38；原 browser-surface 证据只读保留为 `*-tauri-browser-surface-preserved-*`；`vs10` 因注册 surface=browser 移出 native 范围（browser 证据与声明面一致）。见 [B62](../../tasks/slices/B62-native-coverage-b40-family.md)。

**B63（known-gaps 清零）**：
- `judgment-explore-internal`：driver/verifier 零改动、current-HEAD 真实复跑 **PASS**（browser-surface 如实标注），registry 已按证据改 active；旧失败证据 `*-tauri-failed-20260720/` 只读保留。见 [B63](../../tasks/slices/B63-known-gaps-remediation.md) §5。
- E10 持久化闭环：以 B61 native 证据（`e2e-01-readonly-tool-trace-tauri` 的 `TraceRepository.list_by_turn` 查询 + `trace-query.json` 字段 + 同批 DB `event_order` 非空 + ReplayService `result_status=complete`）**关闭 evidence_missing**；E2E 聚合新增独立 spec `e10-persistence-roundtrip-tauri` 并如实注明整条 E2E-01 仍受其他 stale 行影响、不因此 PASS。见 B63 §6.1 与 E2E-01 §E10。
- R2（`for_quality_evaluation` source_ref↔turn_id 兜底原意）：**作者裁决项 open**（推荐 A 保持现状不回退），见 B63 §6.2 / B60 §8.2；R4（`accepted_chapter_scopes` `:not_found`）**保持登记**，触发条件与风险见 B63 §6.3。

### 交接说明

- **B40**：`vs10-observability-spine`、E4/au07-gate/B13B D7/D11 等重锚或退役；重锚后由 CP2/CP3 重新运行并在 verdict 写 `git_head` 才可 pass。
- **B42**：真实模型 verdict 的 `model_behavior` 层、`release-real-llm` tier 与 AU-15 见证；在 B42 落地前，真实 provider 运行不得把 HTTP 200/局部证据写成模型语义 PASS。
- B41 不因本表修改任何 active/blocked registry 状态（非目标），类型仅用于报告与后续任务承接。

### 2026-10-27 B40 交接给 Lead/B41 的残留（非 B40 修复范围）

| 残留 | 现象 | 处置建议 |
|---|---|---|
| ~~`accept_verdict.mjs` git_head 短/长 hash 不一致~~ **Lead 已修复（2026-10-27）** | verdict 曾写 `d6bc69a4`（`rev-parse --short`），聚合器用完整 hash 比较 → 新 verdict 判 stale。修复：`accept_verdict.mjs` 与 `quality_accept.sh` 改记录完整 hash；`e2e_status.mjs` 新增 `commitMatches` 兼容既有短哈希（≥7 位前缀，git 缩写语义），并补 `e2e_status.test.mjs` 回归。 | 已关闭；最终提交后在最终 HEAD 复跑聚合器即可让 fresh verdict 正确判 current（见 B40 §12） |
| 同族未复跑场景 | §B40 10.2 清单（p1/au02 余项/au03/au05/au07-trace-why/au09/au12/vs00c） | 下一批 driver/verifier 重锚 + nightly 复跑；历史证据不得代签 |
| E10 持久化闭环 | 无独立真实页面 artifact | AU-07 cross-reference 补证据；补前 aggregate 不会 PASS |

## 2026-10-29 B40 §10.2 重锚批次（current-HEAD 真跑）

> 本批 18 个同族场景在 current-HEAD 后逐场景真跑（`tauri_slice_verify` + external-ui-driver → 真实 Phoenix/前端；summary `surface=browser/driver=headless-chromium` 如实记录，不冒充 native）。逐场景命令、结果、原因与重锚映射见 [B40 §10.2 / §10.6](../../tasks/slices/B40-judgment-era-acceptance-reanchor.md)，日志 `artifacts/b40-reanchor/`。

| 对象 | 类型 | 原因 | 替代/交接 |
|---|---|---|---|
| `au05-adoption-safety-freshness` | **retired** | 判断纪元 `propose_creative_directions` 工具 schema 只含 `title/pitch/tone_tags`（`apps/novel_application/lib/novel_application/judgment_tool_contract.ex`），`CandidateDirection` 由 `judgment_candidates/2` 恒置 `risk_hint: :low`（`dialogue_planning_service.ex`）；「高风险候选→require_confirmation」**无当前可达生产者**（2026-10-29 current-HEAD 实跑只得到 risk_hint=low 候选）。属产品契约漂移，不是稳定可复验链。 | 采纳安全仍由 `au04-*` 确认链、`au05-stale-conflict-cross-work-freshness`（stale/freshness）、`p1-chapter-overwrite-confirm` 覆盖；若产品需要「候选方向风险分级→确认」，需新 slice 由作者裁决（B40 只做验收重锚，不新造产品风险分类）。证据：`artifacts/b40-reanchor/logs/au05-adoption-safety-freshness.log`、`artifacts/slice-verify/au05-adoption-safety-freshness-tauri/`（failure 保留只读）。 |
